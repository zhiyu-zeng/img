---
title: "Inside GetOfflineDeviceUniqueID: How Windows Derives Its Offline Device ID"
source: https://iretq.com/inside-getofflinedeviceuniqueid-how-windows-derives-its-offline-device-id/
source_host: iretq.com
clip_date: 2026-12-21T10:43:57+08:00
trace_id: 8aa6ac8e-ec44-4bea-99ba-e600b8ecd5e8
content_hash: 66876a25c993de8e344ef1fe75a61fff420ee08545c989e9d5913818f2881f10
status: synced
tags:
  - Windows逆向
  - 设备指纹
series: null
feed_source: iretq·Windows逆向
ai_summary: Windows 通过 `clipc!GetOfflineDeviceUniqueID` 经 RPC 调用 ClipSVC，用 SHA-256(salt‖硬件源) 生成 32 字节离线设备 ID。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43d75244-d011-8162-a87a-efc093e54e3d
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Windows 通过 `clipc!GetOfflineDeviceUniqueID` 经 RPC 调用 ClipSVC，用 SHA-256(salt‖硬件源) 生成 32 字节离线设备 ID。
> 
> - **调用链：** `clipc!GetOfflineDeviceUniqueID` 先用 proc 0 获取 ClipSVC 会话，再以 proc 2/cmd 13 发起命令，最后 proc 1 释放；RPC 端点为 `ClipServiceTransportEndpoint-00001`，服务以 PPL-Light 运行。
> - **派生算法：** ID = SHA-256(salt‖源数据)，默认按 TPM EK→UEFI 缓存 EK→UEFI 随机种子→注册表种子顺序探测，首个成功方法即用；实测仅实现方法 1/2/3/6。
> - **数据来源：** TPM EK 从 PCP 或 `\??\TPM`/TBS 读取并镜像到 UEFI `OfflineUniqueIDEKPub`；随机种子存于 UEFI `OfflineUniqueIDRandomSeed` 或 `HKLM\...\Services\TPM\ODUID\RandomSeed`，首次创建用互斥体 `OFFLINEDEVICEID-CREATERANDOMSEED`。
> - **CRC 缺陷：** `pCrcOk` 不可靠：方法 1 不写该输出；方法 2/3 仅空 salt 时可能匹配；方法 6 无 cookie 仍比较，几乎恒为 false；CRC 无密钥，可伪造。
> - **安全与消费方：** 结果无签名、不绑定挑战，不能当证明；`dmcmnutils!DMGetClientHardwareUID` 与 `Windows.System.Profile.SystemId` 使用它，后者以发布者 ID 为 salt，Xbox 走方法 5。

Windows exposes an undocumented function named `clipc!GetOfflineDeviceUniqueID` through `clipc.dll`, the Client Licensing Platform Client. The function returns a 32-byte, salt-scoped device identifier used by Windows licensing and device-identification components. Microsoft does not provide matching PDB symbols for `clipc.dll` and `clipsvc.dll`, so the internal function names, types, and prototypes shown below were reconstructed manually.

I began investigating the function after noticing that several commercial anti-cheat products call it alongside their existing hardware-identification routines. I wanted to determine exactly which machine-specific value Windows uses, where that value is stored, and how it is transformed into the final Offline Device ID.

This post follows the complete path from `clipc.dll` through its RPC interface into `clipsvc.dll`, reconstructs each supported retrieval method, identifies the Windows components that consume the result, and examines several broken behaviors in the function’s optional CRC outputs.  
  
Throughout this post, I will follow the natural order in which I reversed it—from the moment I opened it in IDA, through every rabbit hole along the way, and up until the end, where I will provide a summary. First, I will start by analyzing the simplified decompilation of the function itself from the `clipc.dll`:

```cpp
// clipc!GetOfflineDeviceUniqueID 

enum RETRIEVAL_METHOD {
    ODUID_DEFAULT = 0,
    ODUID_TPM_EK,                    // TPM public endorsement key
    ODUID_UEFI_VARIABLE_TPM,         // OfflineUniqueIDEKPub  UEFI variable
    ODUID_UEFI_VARIABLE_RANDOMSEED,  // OfflineUniqueIDRandomSeed UEFI variable
    ODUID_UEFI_DEV_LOCK_UNLOCK,      // no clipsvc impl (likely phone-only)
    ODUID_XBOX_CONSOLE_ID,           // unused here (Xbox takes another path)
    ODUID_REGISTRY_ENTRY             // HKLM\...\Services\TPM\ODUID\RandomSeed (RS2+)
};

HRESULT GetOfflineDeviceUniqueID(
    DWORD             cbSalt,          // [in]      salt length
    const BYTE*       pbSalt,          // [in]      salt bytes
    RETRIEVAL_METHOD* pDeviceIDType,   // [in,out]  requested method / method used
    DWORD*            pcbDeviceID,     // [in,out]  buffer size; must be >= 32
    BYTE*             pbDeviceID,      // [out]     the 32-byte SHA-256 device ID
    DWORD*            pCookie,       // [out,opt] extra field
    DWORD*            pCrcOk)       // [out,opt] extra field
{
    if (!pcbDeviceID || !pDeviceIDType)
        return E_INVALIDARG;

    if (*pcbDeviceID < 32) {
        *pcbDeviceID = 32;                                    // report required size
        return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER); // 0x8007007A
    }

    // AppContainer / low-IL callers may not pass an empty salt; and any
    // declared length must come with a real pointer. Enforced here, not in the service.
    if ((IsCurrentTokenAppContainer() || cbSalt) && (!pbSalt || !cbSalt))
        return E_INVALIDARG;

    unique_clipsvc_session ctx;                 // dtor -> ClipSvcRelease (proc 1)
    RETURN_IF_FAILED(ClipSvcAcquire(&ctx));     // proc 0

    // Request: three tag-4 blobs.
    ClipPropertyList in, out;
    RETURN_IF_FAILED(in.SetBlob(0, &cbSalt,       sizeof(DWORD)));  // salt length
    RETURN_IF_FAILED(in.SetBlob(1, pDeviceIDType, sizeof(DWORD)));  // requested method
    RETURN_IF_FAILED(in.SetBlob(2, pbSalt,        cbSalt));         // the salt

    RETURN_IF_FAILED(ClipSvcCall(ctx, /*cmd*/ 13, in, out));        // proc 2, cmd 13

    // Reply: five tag-4 blobs.
    const BYTE* hash = nullptr;
    DWORD cookie = 0, crc_ok = 0;
    RETURN_IF_FAILED(out.GetBlob   (0, pDeviceIDType, sizeof(DWORD)));  // method used
    RETURN_IF_FAILED(out.GetBlob   (1, pcbDeviceID,   sizeof(DWORD)));  // actual ID size
    RETURN_IF_FAILED(out.GetBlobPtr(2, &hash, *pcbDeviceID));           // the ID hash
    RETURN_IF_FAILED(out.GetBlob   (3, &cookie, sizeof(DWORD)));
    RETURN_IF_FAILED(out.GetBlob   (4, &crc_ok, sizeof(DWORD)));

    if (pCookie) *pCookie = cookie;
    if (pCrcOk) *pCrcOk = crc_ok;

    if (pbDeviceID) {
        if (*pcbDeviceID > 32)
            return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER);
        memcpy(pbDeviceID, hash, *pcbDeviceID);
    }
    return S_OK;   // ctx / in / out cleaned up by their destructors
}
```

**All snippets are cleaned x64 pseudocode reconstructed from decompiler output.**

`GetOfflineDeviceUniqueID` seems to be an RPC wrapper over `clipsvc.dll`, which returns a 32-byte result into `pbDeviceId`. It communicates with RPCs via `NdrClientCall3` to request to `clipsvc.dll`. So the actual implementation of where the data comes must be inside `clipsvc.dll`. The second argument of `NdrClientCall3` is the `nProcNum`, which identifies the operation to dispatch. From my reversing, it seems like for ClipSvc, 0 is for Acquire, 1 is for release, and procNum 2 seems to be a generic command channel. `ClipSvcCall` seems to pass another kind of Operation id as 5th argument, for `GetOfflineDeviceUniqueID`, it is 13. 4th argument passed to the `NdrClientCall3` is, the handle acquired.

```cpp
CLIENT_CALL_RETURN RPC_VAR_ENTRY NdrClientCall3(
  MIDL_STUBLESS_PROXY_INFO *pProxyInfo,
  unsigned long            nProcNum,
  void                     *pReturnValue,
  ...                      
);
```

Here is the brief reconstruction of `ClipSvcCall`:

```cpp
// clipc!ClipSvcCall  (reconstructed, diagnostics removed)
//
// The single RPC worker behind the Clip* APIs. Flattens the input property
// list into a byte blob, invokes ClipSVC proc 2 with a command id, and
// rebuilds the reply blob into an output property list.
//
//   handle  a1   : ClipSVC session from ClipSvcAcquire (proc 0)
//   cmd          : operation selector (e.g. 13 = offline device unique ID)
//   inlist       : request  ClipPropertyList (may be null -> empty)
//   outlist      : reply    ClipPropertyList (may be null -> discard reply)
//
// Wire form of proc 2:
//   Proc2([in] handle, [in] long cmd,
//         [in]  long cbIn,  [in,  size_is(cbIn)]   byte*  pIn,
//         [out] long* pcbOut,[out, size_is(,*pcbOut)] byte** ppOut)

HRESULT ClipSvcCall(CLIP_HANDLE handle, int cmd,
                    ClipPropertyList* inlist,
                    ClipPropertyList* outlist)
{
    unique_local_ptr pIn;                 // LocalFree on scope exit
    DWORD            cbIn = 0;

    if (inlist)
        RETURN_IF_FAILED(SerializeListToLocalBuffer(inlist, &pIn, &cbIn));

    // Hard cap on the marshalled request size.
    if (cbIn > 0x100000)                                       // 1 MiB
        return HRESULT_FROM_WIN32(ERROR_BUFFER_OVERFLOW);      // 0x8007006F

    unique_local_ptr pOut;                // [out] blob, allocated by the RPC stub
    DWORD            cbOut = 0;

    CLIENT_CALL_RETURN rpcResult =
        NdrClientCall3(&pProxyInfo, /*proc*/ 2, nullptr,
                       handle, cmd, cbIn, pIn.get(), &cbOut, &pOut);

    HRESULT hr = static_cast<HRESULT>(rpcResult.Simple);
    RETURN_IF_FAILED(hr);

    if (outlist)
        RETURN_IF_FAILED(DeserializeBufferToList(outlist, pOut.get(), cbOut));

    return S_OK;   // pIn / pOut freed by their destructors
}
```

Now we know where to look for inside ClipSVC! Procnum = 2, and operationId = 13.

### Analysis Inside ClipSVC

Looking at the `clipsvc.dll` RPC server registration path, it uses `RpcServerInterfaceGroupCreateW` to register the server, the RPC registration happens in `ServiceMain`.

```cpp
HRESULT RegisterClipRpcServer()
{
    // Endpoint ACL. The trailing (A;;GR;;;AC) grants All Application Packages
    // read access — this is what lets AppContainer/UWP callers in.
    PSECURITY_DESCRIPTOR sd = nullptr;
    if (!ConvertStringSecurityDescriptorToSecurityDescriptorW(
            L"D:(A;;GRGWGX;;;WD)(A;;GRGWGX;;;RC)(A;;GA;;;BA)(A;;GA;;;OW)(A;;GR;;;AC)",
            SDDL_REVISION_1, &sd, nullptr))
        return HRESULT_FROM_WIN32(GetLastError());

    RPC_INTERFACE_TEMPLATEW iface = {};
    iface.IfSpec             = &ClipRpcInterfaceSpec;              // MIDL server interface (the proc table)
    iface.IfCallback         = &ClipSvcRpcSecurityCallback;       // per-call security gate (PKT_PRIVACY)
    iface.Flags              = 33;
    iface.MaxCalls           = 1234;
    iface.Annotation         = L"CLIPSVC Default RPC Interface";
    iface.SecurityDescriptor = sd;

    RPC_ENDPOINT_TEMPLATEW ep = {};
    ep.ProtSeq             = L"ncalrpc";
    ep.Endpoint            = L"ClipServiceTransportEndpoint-00001";
    ep.SecurityDescriptor  = sd;
    ep.Backlog             = 100;

    RPC_INTERFACE_GROUP group = nullptr;
    RETURN_IF_FAILED(HRESULT_FROM_RPC(
        RpcServerInterfaceGroupCreateW(&iface, 1, &ep, 1,
                                       /*IdlePeriod*/ (ULONG)-1, nullptr, nullptr,
                                       &group)));

    RETURN_IF_FAILED(HRESULT_FROM_RPC(
        RpcServerInterfaceGroupActivate(group)));   // endpoint goes live here

    LocalFree(sd);
    return S_OK;
}
```

Following the global `ClipRpcInterfaceSpec` structure, at offset 0x50 we have `MIDL_SERVER_INFO` pointer, and at offset 0x8 of that, we have the manager function array.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8f7a0492a9b6d8df.png)

the function array for the server RPC dispatch. Last one (num = 3) jumps to the actual dispatch func, so it's essentially the same thing duplicated.

Inside `srv_ClipSvcDispatch`, we can see that the specific command id is dispatched to their final handlers using another lookup in the table `gCommandDispatchTable`. The table has 16 commands registered in total, with each element having the structure:

```cpp
typedef struct _CLIP_DISPATCH_ENTRY {
    PVOID  EncodedHandler;   // +0x00  EncodePointer'd; DecodePointer then call handler(ctx, &inObj, &outObj)
    DWORD  CommandId;        // +0x08  sentinel; must equal the array index (else E_UNEXPECTED 0x8000FFFF)
    DWORD  AuthMask;         // +0x0C  required-auth bitmask; 0 = no CheckCallerAuthorization gate
} CLIP_DISPATCH_ENTRY;       // sizeof == 0x10

CLIP_DISPATCH_ENTRY gCommandDispatchTable[16];   // qword_180103080
```

The final handlers for the commands seem to be encoded via `EncodePointer`. So they are decoded by `DecodePointer` before the dispatch resolves them. The table initialization is done at `DllMain`, with C++ runtime mechanism initterm, so it's safe to assume that the table is a freestanding global variable and has a constructor that does the encoding. `ClipSvcDispatchCommand`, which gets called from `srv_ClipSvcDispatch`, looks like this:

```cpp
// ClipSVC proc 2 — command dispatcher.
//   ctx=a1  cmd=a2  cbIn=a3  pIn=a4  pcbOut=a5  ppOut=a6
HRESULT ClipSvcDispatchCommand(CLIP_CTX* ctx, int cmd, DWORD cbIn, BYTE* pIn,
                               DWORD* pcbOut, BYTE** ppOut)
{
    // 1. session handle must carry the '4' tag stamped at acquire
    if (!ctx || ctx->tag != 4)
        return E_INVALIDARG;

    // 2. command id in range [0,16)
    if ((unsigned)cmd >= 0x10)
        return E_INVALIDARG;

    // 3. table slot's id must equal its own index
    if (gCommandDispatchTable[cmd].CommandId != cmd)
        return E_UNEXPECTED;

    // 4. optional per-command caller-auth gate (mask 0 = open)
    DWORD authMask = gCommandDispatchTable[cmd].AuthMask;
    if (authMask)
        RETURN_IF_FAILED(CheckCallerAuthorization(authMask));

    // 5. request size cap: 1 MiB
    if (cbIn > 0x100000)
        return HRESULT_FROM_WIN32(ERROR_BUFFER_OVERFLOW);

    // 6. audit-after-rearm lockdown: when set, only cmd 0/1/7/11 may run;
    //    1 and 11 become no-ops, everything else is blocked.
    int auditLock;
    RETURN_IF_FAILED(QueryAuditAfterRearmState(&auditLock));
    if (auditLock && cmd != 0) {
        switch (cmd) {
            case 1:
            case 11: return S_OK;        // no-op
            case 7:  break;              // allowed to run
            default: return 0xC04D0004;  // blocked
        }
    }

    // 7. deserialize input blob -> property list
    ClipPropertyList in = {0}, out = {0};
    RETURN_IF_FAILED(DeserializeInputToPropertyList(&in, pIn, cbIn));

    // 8. decode the obfuscated handler pointer and invoke it
    HANDLER fn = (HANDLER)DecodePointer(gCommandDispatchTable[cmd].EncodedHandler);
    RETURN_IF_FAILED(fn(ctx, &in, &out));

    // 9. serialize the reply property list back into (buffer, size)
    BYTE* outBuf = nullptr; DWORD outLen = 0;
    RETURN_IF_FAILED(SerializeOutputPropertyList(&out, &outBuf, &outLen));

    *pcbOut = outLen;
    *ppOut  = outBuf;   // ownership transferred to caller/RPC stub
    return S_OK;
    // in/out property lists released on scope exit
}
```

Our target function for `GetOfflineDeviceUniqueID` is at index 13 in the table. I named the function `ClipSvcHandlerCmd13`. Now finally, we have the implementation that ClipSvc uses.

```cpp
// cmd 13 server handler — GetOfflineDeviceUniqueID
HRESULT ClipSvcHandlerCmd13(CLIP_CTX* ctx, ClipPropertyList* in, ClipPropertyList* out)
{
    DWORD  saltLen = 0, method = 0, idSize = 32;
    PUCHAR salt = nullptr;
    BYTE   id[32];
    DWORD cookie;
    DWORD crcOk;  // not written by ComputeOfflineDeviceID for method 1

    // request: 3 blobs  (server tag = client index + 1)
    RETURN_IF_FAILED(InListGetDword     (in, 1, &saltLen));       // salt length
    RETURN_IF_FAILED(InListGetBlobFixed (in, 2, 4, &method));     // requested RETRIEVAL_METHOD
    RETURN_IF_FAILED(InListGetBlobAlloc (in, 3, saltLen, &salt)); // salt bytes

    idSize = 32;
    RETURN_IF_FAILED(ComputeOfflineDeviceID(saltLen, salt, &method,
                                            &idSize, id, &cookie, &crcOk));

    // reply: 5 blobs
    RETURN_IF_FAILED(OutListSetDword(out, 1, &method));     // method actually used
    RETURN_IF_FAILED(OutListSetDword(out, 2, &idSize));     // ID size (32)
    RETURN_IF_FAILED(OutListSetBlob (out, 3, idSize, id));  // 32-byte device ID
    RETURN_IF_FAILED(OutListSetDword(out, 4, &cookie));    // CRC32 cookie (0 for TPM EK)
    RETURN_IF_FAILED(OutListSetDword(out, 5, &crcOk));    // CRC-match flag
    return S_OK;
}
```

The computation of the DeviceID is done inside `ComputeOfflineDeviceID` function, which does the following:

```cpp
// sub_1800B450C
HRESULT ComputeOfflineDeviceID(ULONG saltLen, PUCHAR salt,
                               DWORD* pMethod, DWORD* pIdSize, BYTE id[32],
                               DWORD* pCookie, DWORD* pCrcOk)
{
    if (!pIdSize) return E_INVALIDARG;
    if (*pIdSize < 32) { *pIdSize = 32; return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER); }
    if (!id || !pMethod) return E_INVALIDARG;

    HRESULT hr;
    switch (*pMethod) {
        case 1: hr = DeriveID_TpmEk             (saltLen, salt, pIdSize, id, pCookie); break;
        case 2: hr = DeriveID_UefiEkPub         (saltLen, salt, pIdSize, id, pCookie); break;
        case 3: hr = DeriveID_UefiRandomSeed    (saltLen, salt, pIdSize, id, pCookie); break;
        case 6: hr = DeriveID_RegistryRandomSeed(saltLen, salt, pIdSize, id, pCookie); break;
        case 0: {                                   // DEFAULT: probe in priority order
            const struct { DWORD m; decltype(&DeriveID_TpmEk) fn; } order[] = {
                {1,&DeriveID_TpmEk}, {2,&DeriveID_UefiEkPub},
                {3,&DeriveID_UefiRandomSeed}, {6,&DeriveID_RegistryRandomSeed} };
            hr = E_FAIL;
            for (auto& e : order) {                 // size reset to 32 before each attempt
                *pIdSize = 32;
                if ((hr = e.fn(saltLen, salt, pIdSize, id, pCookie)) >= 0) { *pMethod = e.m; break; }
            }
            break;
        }
        default: return E_INVALIDARG;
    }
    if (hr < 0) return hr;

    // integrity cross-check for seed/UEFI methods; skipped for TPM EK (method 1)
    if (pCrcOk && *pIdSize == 32 && pCookie && *pMethod != 1)
        *pCrcOk = (RtlComputeCrc32(0, id, 32) == *pCookie);
    return hr;
}
```

We can make following observations:

-   If an input method is not specified (`pMethod` == 0), it will try starting from TPM, and all the other methods until one of them succeeds.
-   The `pCrcOk` output variable appears intended as a consistency signal, and could in theory be used for detecting a lazy attacked who doesn't update the CRC and only changes the values, but is broken across the implemented methods and is not a reliable tamper indicator.
-   Even though `RETRIEVAL_METHOD` referenced from my online research, contains 6 different methods, in my Windows 10 LTSC machine, I only saw 4 different methods implemented. (methods `ODUID_TPM_EK`, `ODUID_UEFI_VARIABLE_TPM`, `ODUID_UEFI_VARIABLE_RANDOMSEED` and `ODUID_REGISTRY_ENTRY`)

Now we will dive into each ID retrieval method, and find where they are retrieved from and their specific cookie locations.

### 1\. DeriveID_TpmEk

```cpp
// Method 1: ID = SHA-256( salt ∥ TPM_EK_public )
HRESULT DeriveID_TpmEk(ULONG saltLen, PUCHAR salt,
                       DWORD* pIdSize, BYTE id[32], DWORD* pCookie)
{
    BYTE  ekPub[256] = {};
    DWORD ekLen = 0;

    if (*pIdSize < 32) {
        *pIdSize = 32;
        return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER);
    }

    // The MiniNT registry key exists only inside Windows PE (recovery / install).
    // GetTpmEkPublic uses this to skip the PCP provider path, which isn't
    // available in that environment.
    HKEY hKey;
    BOOL inWinPE = !RegOpenKeyExW(
        HKEY_LOCAL_MACHINE,
        L"SYSTEM\\CurrentControlSet\\Control\\MiniNT",
        0, KEY_READ, &hKey);
    if (inWinPE)
        RegCloseKey(hKey);

    RETURN_IF_FAILED(GetTpmEkPublic(ekPub, &ekLen, inWinPE));

    if (!IsBufferNonZero(ekPub, ekLen))
        return TPM_E_NO_ENDORSEMENT;           // 0x80280023 — no usable EK

    RETURN_IF_FAILED(Sha256SaltThenData(saltLen, salt, ekLen, ekPub, id, pIdSize));

    *pIdSize = 32;
    if (pCookie)
        *pCookie = 0;   // TPM EK path stores no CRC cookie — the key itself is the root of trust
    return S_OK;
}
```

-   We can see that a specific registry key's existence is checked for detecting WinPE recovery environment, and `GetTpmEkPublic` behaves differently depending on that result.

```cpp
// Fetch the 256-byte RSA EK public modulus from the TPM.
// inWinPE suppresses the PCP (NCrypt) path, which isn't available offline.
HRESULT GetTpmEkPublic(BYTE ekPub[256], DWORD* pEkLen, BOOL inWinPE)
{
    HANDLE hTpm = nullptr;
    HRESULT hr = OpenTpmDevice(&hTpm);
    if (hr == HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND))
        return 0x8028400F;                     // no TPM present
    RETURN_IF_FAILED(hr);

    auto cleanup = wil::scope_exit([&] { NtClose(hTpm); });

    // Query TPM family: 1 = TPM 1.2, 2 = TPM 2.0
    struct { BYTE header[4]; DWORD family; } verInfo;
    DWORD verLen = sizeof(verInfo);
    RETURN_IF_FAILED(TpmDeviceIoControl(hTpm, 0x22C01C,
                                        nullptr, 0, &verInfo, &verLen));

    if (verInfo.family == 1) {
        // ── TPM 1.2 ──────────────────────────────────────────────
        bool ekRestricted = false;
        RETURN_IF_FAILED(Tpm12ReadEkRestrictedFlag(hTpm, &ekRestricted));

        if (ekRestricted) {
            if (inWinPE)
                return 0x80284025;             // PCP unavailable in PE
            RETURN_IF_FAILED(GetEkPubViaPcp(ekPub, pEkLen));
        } else {
            // Direct TPM_ReadPubek command
            BYTE resp[1024] = {};  DWORD respLen = sizeof(resp);
            RETURN_IF_FAILED(TpmSubmitCommand(hTpm, &readPubEkCmd12,
                                              0x1E, resp, &respLen));

            if (IsBufferAllZero(resp + 38, 256)) {
                // Modulus came back empty — try the alternate read path
                RETURN_IF_FAILED(Tpm12ReadEkPubAlt(hTpm, ekPub, pEkLen));
            } else {
                memcpy(ekPub, resp + 38, 256);
                *pEkLen = 256;
            }
        }
    }
    else if (verInfo.family == 2) {
        // ── TPM 2.0: prefer the PCP provider (except in PE) ──────
        bool gotEk = false;
        if (!inWinPE)
            gotEk = SUCCEEDED(GetEkPubViaPcp(ekPub, pEkLen));

        if (!gotEk) {
            // Fall back to raw TPM2_ReadPublic
            RETURN_IF_FAILED(Tpm20CacheEkCertNv(hTpm));

            BYTE resp[1024] = {};  DWORD respLen = sizeof(resp);
            RETURN_IF_FAILED(TpmSubmitCommand(hTpm, &readPubCmd20,
                                              0x163, resp, &respLen));

            if (_byteswap_ulong(*(DWORD*)(resp + 6)) != 0)
                return 0x80284025;             // TPM returned an error

            memcpy(ekPub, resp + 78, 256);
            *pEkLen = 256;

            // Flush the transient object we just loaded
            TpmSubmitCommand(hTpm, &flushContextCmd, 0xE, resp, &respLen);
        }
    }
    else {
        return HRESULT_FROM_WIN32(619);        // unsupported TPM family
    }

    // Mirror the EK public into a UEFI variable so the UEFI-based
    // retrieval path (method 2) can find it later without touching the TPM.
    PersistEkPubToUefi(ekPub, pEkLen);
    return S_OK;
}
```

-   TPM EK public retrieval is done by opening a handle to the device `\??\TPM`, whose commands are implemented by `tbs.sys`. The command submission happens with `NtDeviceIoControlFile` function.
-   `PersistEkPubToUefi` sets the retrieved TPM ekPub, using `SetFirmwareEnvironmentVariableExW`, into two variables `OfflineUniqueIDEKPub` and then the CRC32 of the hash of it using `RtlComputeCrc32` `OfflineUniqueIDEKPubCRC`. This will be later used in method 2 (`ODUID_UEFI_VARIABLE_TPM`)

### 2\. DeriveID_UefiEkPub

```cpp
// Method 2: ID = SHA-256( salt ∥ cached_EK_public )
// Reads the EK public key from a UEFI variable rather than talking to the TPM directly.
HRESULT DeriveID_UefiEkPub(ULONG saltLen, PUCHAR salt,
                           DWORD* pIdSize, BYTE id[32], DWORD* pCookie)
{
    if (!IsUefiFirmware())
        return HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED);   // legacy BIOS — no UEFI vars

    if (*pIdSize < 32) {
        *pIdSize = 32;
        return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER);
    }

    BYTE  ekPub[256] = {};
    DWORD crc = 0;

    // Both live under UEFI GUID {eaec226f-c9a3-477a-a826-ddc716cdc0e3}
    RETURN_IF_FAILED(ReadUefiVariablePair(
        L"OfflineUniqueIDEKPub",       // 256-byte cached EK modulus
        L"OfflineUniqueIDEKPubCRC",    // 4-byte CRC32 integrity cookie
        ekPub, sizeof(ekPub), &crc));

    if (!IsBufferNonZero(ekPub, sizeof(ekPub)))
        return 0x80284025;                                // variable exists but is empty

    RETURN_IF_FAILED(Sha256SaltThenData(saltLen, salt,
                                        sizeof(ekPub), ekPub, id, pIdSize));
    *pIdSize = 32;
    if (pCookie)
        *pCookie = crc;   // caller can cross-check via RtlComputeCrc32
    return S_OK;
}
```

-   `IsUefiFirmware` checks `SystemBootEnvironmentInformation` control class using `NtQuerySystemInformation`, and checks `FIRMWARE_TYPE` enumeration from the result being equal or bigger than `FirmwareTypeUefi` (2)
-   The most likely reason why this method exists on top of regular TPM method could be to still get the same EkPub when TPM is inaccessible, maybe in specific environments, where TPM driver is not loaded yet.
-   This method returns the stored CRC to the `OfflineUniqueIDEKPubCRC` variable, which the caller can validate.

### 3\. DeriveID_UefiRandomSeed

```cpp
// Method 3: ID = SHA-256( salt ∥ random_seed )
// The seed is a 32-byte random value persisted in UEFI NVRAM.
// Created on first use and reused from then on.
HRESULT DeriveID_UefiRandomSeed(ULONG saltLen, PUCHAR salt,
                                DWORD* pIdSize, BYTE id[32], DWORD* pCookie)
{
    if (*pIdSize < 32) {
        *pIdSize = 32;
        return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER);
    }
    if (!IsUefiFirmware())
        return HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED);

    BYTE  seed[32] = {};
    DWORD crc = 0;

    HRESULT hr = ReadUefiVariablePair(
        L"OfflineUniqueIDRandomSeed",
        L"OfflineUniqueIDRandomSeedCRC",
        seed, sizeof(seed), &crc);

    // If the variable simply doesn't exist yet, we need to create it.
    // ERROR_ENVVAR_NOT_FOUND (203 / 0xCB)
    if (FAILED(hr) && HRESULT_CODE(hr) == ERROR_ENVVAR_NOT_FOUND)
    {
        // Serialize seed creation across processes
        HANDLE hMutex = CreateMutexW(nullptr, FALSE,
                                     L"OFFLINEDEVICEID-CREATERANDOMSEED");
        if (!hMutex && GetLastError() == ERROR_ACCESS_DENIED)
            hMutex = OpenMutexW(SYNCHRONIZE, FALSE,
                                L"OFFLINEDEVICEID-CREATERANDOMSEED");
        if (!hMutex)
            return HRESULT_FROM_WIN32(GetLastError());

        auto cleanup = wil::scope_exit([&] {
            ReleaseMutex(hMutex);
            CloseHandle(hMutex);
        });

        DWORD wait = WaitForSingleObject(hMutex, 10000);
        if (wait == WAIT_TIMEOUT)
            return HRESULT_FROM_WIN32(ERROR_TIMEOUT);
        if (wait == WAIT_FAILED)
            return HRESULT_FROM_WIN32(GetLastError());

        // Double-check: another process may have created it while we waited
        hr = ReadUefiVariablePair(
            L"OfflineUniqueIDRandomSeed",
            L"OfflineUniqueIDRandomSeedCRC",
            seed, sizeof(seed), &crc);

        if (FAILED(hr) && HRESULT_CODE(hr) == ERROR_ENVVAR_NOT_FOUND) {
            RETURN_IF_FAILED(GenerateRandomSeed(seed));          // BCryptGenRandom, 32 bytes
            RETURN_IF_FAILED(PersistRandomSeedToUefi(seed));     // write seed + CRC to UEFI

            // Read it back to confirm persistence
            RETURN_IF_FAILED(ReadUefiVariablePair(
                L"OfflineUniqueIDRandomSeed",
                L"OfflineUniqueIDRandomSeedCRC",
                seed, sizeof(seed), &crc));
        }
        else if (FAILED(hr))
            return hr;
    }
    else if (FAILED(hr))
        return hr;

    RETURN_IF_FAILED(Sha256SaltThenData(saltLen, salt, sizeof(seed), seed, id, pIdSize));

    *pIdSize = 32;
    if (pCookie)
        *pCookie = crc;
    return S_OK;
}


// Generate 32 cryptographically random bytes.
HRESULT GenerateRandomSeed(BYTE seed[32])
{
    BCRYPT_ALG_HANDLE hRng = nullptr;
    RETURN_IF_FAILED(BCryptOpenAlgorithmProvider(&hRng, BCRYPT_RNG_ALGORITHM, nullptr, 0));
    auto cleanup = wil::scope_exit([&] { BCryptCloseAlgorithmProvider(hRng, 0); });

    RETURN_IF_FAILED(BCryptGenRandom(hRng, seed, 32, 0));
    return S_OK;
}


// Write OfflineUniqueIDRandomSeed (32 bytes) + its CRC32 to UEFI NVRAM.
// Attribute flags = 7 (NV | BS_ACCESS | RT_ACCESS).
HRESULT PersistRandomSeedToUefi(const BYTE seed[32])
{
    if (!IsUefiFirmware())
        return HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED);

    RETURN_IF_FAILED(AcquireSeSystemEnvironmentPrivilege());

    if (!SetFirmwareEnvironmentVariableExW(
            L"OfflineUniqueIDRandomSeed",
            L"{eaec226f-c9a3-477a-a826-ddc716cdc0e3}",
            (PVOID)seed, 32, 7))
        return HRESULT_FROM_WIN32(GetLastError());

    // CRC is computed over SHA-256(seed), not over the raw seed — same
    // scheme PersistEkPubToUefi uses: hash-then-CRC.
    BYTE hash[32];  DWORD hashLen = 32;
    RETURN_IF_FAILED(Sha256SaltThenData(0, nullptr, 32, seed, hash, &hashLen));

    DWORD crc = RtlComputeCrc32(0, hash, 32);
    if (!SetFirmwareEnvironmentVariableExW(
            L"OfflineUniqueIDRandomSeedCRC",
            L"{eaec226f-c9a3-477a-a826-ddc716cdc0e3}",
            &crc, 4, 7))
        return HRESULT_FROM_WIN32(GetLastError());

    return S_OK;
}
```

-   This method uses `OfflineUniqueIDRandomSeed` / `OfflineUniqueIDRandomSeedCRC` pair UEFI firmware environment variables.
-   If they are not set, a randomly generated one is set, protected with the global mutex named `OFFLINEDEVICEID-CREATERANDOMSEED` to prevent corruption in case two requests end up here simultaneously.

### 4\. DeriveID_RegistryRandomSeed

```cpp
// Method 6: ID = SHA-256( salt ∥ random_seed )
// Same concept as method 3, but the seed lives in the registry instead of UEFI NVRAM.
// Fallback for legacy-BIOS machines that have no UEFI variable store.
HRESULT DeriveID_RegistryRandomSeed(ULONG saltLen, PUCHAR salt,
                                    DWORD* pIdSize, BYTE id[32], DWORD* pCookie)
{
    if (*pIdSize < 32) {
        *pIdSize = 32;
        return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER);
    }

    BYTE seed[32] = {};

    HRESULT hr = ReadRegistryRandomSeed(seed);

    // ERROR_FILE_NOT_FOUND (2) — key/value doesn't exist yet
    if (FAILED(hr) && HRESULT_CODE(hr) == ERROR_FILE_NOT_FOUND)
    {
        HANDLE hMutex = CreateMutexW(nullptr, FALSE,
                                     L"OFFLINEDEVICEID-CREATERANDOMSEED");
        if (!hMutex && GetLastError() == ERROR_ACCESS_DENIED)
            hMutex = OpenMutexW(SYNCHRONIZE, FALSE,
                                L"OFFLINEDEVICEID-CREATERANDOMSEED");
        if (!hMutex)
            return HRESULT_FROM_WIN32(GetLastError());

        auto cleanup = wil::scope_exit([&] {
            ReleaseMutex(hMutex);
            CloseHandle(hMutex);
        });

        DWORD wait = WaitForSingleObject(hMutex, 10000);
        if (wait == WAIT_TIMEOUT)
            return HRESULT_FROM_WIN32(ERROR_TIMEOUT);
        if (wait == WAIT_FAILED)
            return HRESULT_FROM_WIN32(GetLastError());

        // Double-check after acquiring the lock
        hr = ReadRegistryRandomSeed(seed);

        if (FAILED(hr) && HRESULT_CODE(hr) == ERROR_FILE_NOT_FOUND) {
            RETURN_IF_FAILED(GenerateRandomSeed(seed));       // BCryptGenRandom, 32 bytes
            RETURN_IF_FAILED(PersistRandomSeedToRegistry(seed));
        }
        else if (FAILED(hr))
            return hr;
    }
    else if (FAILED(hr))
        return hr;

    RETURN_IF_FAILED(Sha256SaltThenData(saltLen, salt, sizeof(seed), seed, id, pIdSize));

    *pIdSize = 32;
    if (pCookie)
        *pCookie = 0;     // registry path stores no CRC — unlike UEFI methods
    return S_OK;
}

// Read the 32-byte seed from the registry.
// Path is resolved via RtlGetPersistedStateLocation, which typically yields:
//   HKLM\SYSTEM\CurrentControlSet\Services\TPM\ODUID\RandomSeed
HRESULT ReadRegistryRandomSeed(BYTE seed[32])
{
    WCHAR subKey[260] = {};
    DWORD subKeySize = sizeof(subKey);

    RETURN_IF_FAILED(RtlGetPersistedStateLocation(
        L"OfflineDeviceID", nullptr,
        L"System\\CurrentControlSet\\Services\\TPM\\ODUID",
        nullptr, subKey, sizeof(subKey), &subKeySize));

    HKEY hKey = nullptr;
    RETURN_IF_FAILED(HRESULT_FROM_WIN32(RegOpenKeyExW(HKEY_LOCAL_MACHINE, subKey,
                                   0, KEY_READ | KEY_WRITE, &hKey)));
    auto cleanup = wil::scope_exit([&] { RegCloseKey(hKey); });

    DWORD cbData = 32;
    return HRESULT_FROM_WIN32(RegQueryValueExW(hKey, L"RandomSeed", nullptr, nullptr, seed, &cbData));
}

// Create the registry key (if needed) and write the 32-byte seed.
// Value type is REG_NONE — raw binary, no type semantics.
HRESULT PersistRandomSeedToRegistry(const BYTE seed[32])
{
    WCHAR subKey[260] = {};
    DWORD subKeySize = sizeof(subKey);

    RETURN_IF_FAILED(RtlGetPersistedStateLocation(
        L"OfflineDeviceID", nullptr,
        L"System\\CurrentControlSet\\Services\\TPM\\ODUID",
        nullptr, subKey, sizeof(subKey), &subKeySize));

    HKEY hKey = nullptr;
    RETURN_IF_FAILED(HRESULT_FROM_WIN32(RegCreateKeyExW(HKEY_LOCAL_MACHINE, subKey,
                                     0, nullptr, 0, KEY_READ | KEY_WRITE,
                                     nullptr, &hKey, nullptr)));
    auto cleanup = wil::scope_exit([&] { RegCloseKey(hKey); });

    return HRESULT_FROM_WIN32(RegSetValueExW(hKey, L"RandomSeed", 0, REG_NONE, seed, 32));
}
```

-   This seems to follow the structure in `DeriveID_UefiRandomSeed` very closely, with only difference being the identifier being stored in registry instead of the UEFI environment variables.
-   This is most likely the last fallback for the legacy systems that don't have UEFI.
-   The use of `RtlGetPersistedStateLocation` looks interesting, which means, if the key `HKLM\SYSTEM\CurrentControlSet\Control\StateSeparation\RedirectionMap\Keys\OfflineDeviceID` exists, it could be used to override the location of the ODUID, with its TargetPath subkey.
-   This method also sets no CRC cookie — and unlike the TPM path, that omission isn't harmless. I'll come back to it in the next section.

### Summary of Retrieval Methods

| Method | Source | Storage location | Stored cookie | `pCrcOk` behavior |
| --- | --- | --- | --- | --- |
| 1 TPM_EK | TPM public EK | `\??\TPM` through PCP/TBS; mirrored to UEFI | None; method writes `pCookie = 0` | Comparison skipped; output may remain uninitialized |
| 2 UEFI_TPM | Cached TPM EK public value | UEFI `OfflineUniqueIDEKPub` | `CRC32(SHA-256(EKPub))` | Matches only for an empty salt; normally false for salted IDs |
| 3 UEFI_RANDOMSEED | 32-byte random seed | UEFI `OfflineUniqueIDRandomSeed` | `CRC32(SHA-256(seed))` | Matches only for an empty salt; normally false for salted IDs |
| 6 REGISTRY_ENTRY | 32-byte random seed | `HKLM\…\TPM\ODUID\RandomSeed` | None; method writes `pCookie = 0` | Still compared against zero; almost always false |

The UEFI variables use namespace `{eaec226f-c9a3-477a-a826-ddc716cdc0e3}`. Both UEFI cookies are calculated from an unsalted SHA-256 result, whereas `ComputeOfflineDeviceID` checks them against the potentially salted ID returned to the caller.

### Broken pCrcOk Semantics Across the Retrieval Methods

The two auxiliary outputs returned by command 13 appear to have been designed as a consistency check. The selected derivation method returns a stored CRC32 cookie through `pCookie`, after which `ComputeOfflineDeviceID` recomputes CRC32 over the final 32-byte device ID:

```c
if (pCrcOk && *pIdSize == 32 && pCookie && *pMethod != ODUID_TPM_EK)
    *pCrcOk = (RtlComputeCrc32(0, id, 32) == *pCookie);
```

In the analyzed build, this logic is broken differently for every implemented retrieval category.

### Methods 2 and 3: The Cookie Covers the Unsalted ID

`PersistEkPubToUefi` stores the following cookie:

```
OfflineUniqueIDEKPubCRC = CRC32(SHA-256(EK_public))
```

Similarly, `PersistRandomSeedToUefi` stores:

```
OfflineUniqueIDRandomSeedCRC = CRC32(SHA-256(random_seed))
```

Both persistence functions invoke `Sha256SaltThenData` with a zero-length salt. The cookies therefore describe the unsalted form of their respective IDs.

The normal retrieval functions do use the caller-provided salt:

```
method 2 ID = SHA-256(salt || EK_public)
method 3 ID = SHA-256(salt || random_seed)
```

The comparison performed by `ComputeOfflineDeviceID` consequently becomes:

```
CRC32(SHA-256(salt || source)) == CRC32(SHA-256(source))
```

When `saltLen == 0`, the two inputs are identical and the comparison should succeed as long as the stored UEFI pair is consistent.

When the caller supplies a nonempty salt, the two SHA-256 outputs differ. Their CRC32 values will therefore differ with overwhelming probability, causing `pCrcOk` to be set to `FALSE` on a completely unmodified system.

This is particularly notable for AppContainer and low-integrity callers. The client wrapper explicitly rejects an empty salt for those callers, meaning that methods 2 and 3 cannot normally reach the one case in which the stored cookie corresponds to the returned ID.

### Method 6: The CRC Check Runs Without a Valid Cookie

The registry-backed method stores no CRC cookie. `DeriveID_RegistryRandomSeed` instead writes zero to the output:

```c
if (pCookie)
    *pCookie = 0;
```

However, the final guard checks whether the `pCookie` pointer is non-null, not whether the cookie has a meaningful value:

```c
if (pCrcOk && *pIdSize == 32 && pCookie && *pMethod != ODUID_TPM_EK)
```

Command handler 13 always passes a valid pointer, so method 6 proceeds to evaluate:

```
CRC32(SHA-256(salt || registry_seed)) == 0
```

That expression will almost always be false. Unlike methods 2 and 3, using an empty salt does not fix this method: there is no stored cookie to compare against in the first place.

### Method 1: The Result Is Not Written at All

The TPM EK method is explicitly excluded from the CRC comparison:

```c
*pMethod != ODUID_TPM_EK
```

It writes zero to `pCookie`, but it does not write anything to `pCrcOk`.

In the decompiled command handler, the two outputs occupy the low and high DWORDs of the same uninitialized 64-bit stack variable:

```c
__int64 auxiliaryOutputs; // not visibly initialized

ComputeOfflineDeviceID(
    saltLen,
    salt,
    &method,
    &idSize,
    id,
    (DWORD*)&auxiliaryOutputs,
    (DWORD*)&auxiliaryOutputs + 1);
```

For method 1, the low DWORD is overwritten with zero, while the high DWORD is left untouched. The handler nevertheless serializes both DWORDs into output properties 4 and 5.

### Practical effect

The in-box callers examined later in this post pass null client-side pointers for both optional outputs. ClipSVC still calculates and serializes the fields, but `clipc!GetOfflineDeviceUniqueID` discards them after parsing the reply. The bugs therefore have no visible effect on those particular call paths.

Third-party consumers must not treat `pCrcOk` as a generic tamper indicator:

-   For method 1, it is undefined and may be uninitialized.
-   For methods 2 and 3, it is only potentially meaningful when the salt is empty.
-   For method 6, it has no meaningful interpretation because no cookie exists.

The CRC itself is also unkeyed. Even in the empty-salt UEFI case where the comparison works as intended, a party capable of modifying both the persisted value and its CRC can trivially generate a matching pair.

### Security Considerations and Unverified Attack Surfaces

`GetOfflineDeviceUniqueID` provides a stable, salt-scoped identifier; it does not provide attestation. The result is not signed, bound to a challenge, or authenticated to the caller. A sufficiently privileged attacker can replace the result without reproducing the underlying TPM, UEFI, or registry source. An attacker who wants to intercept/spoof the results of this function, can use multiple methods, from user mode or kernel mode, some of them include:

1) Hooking the function `GetOfflineDeviceUniqueID` directly, via inline hook / IAT pointer swap or EAT hook. This would require identifying the caller and doing specific hook, rather than a global catch-all method.

2) Although there are a lot of attack vectors to the ClipSVC, the svchost.exe which hosts the ClipSVC is protected with PPL-Light, obviously on purpose – so direct modification to the server seems unlikely as an attack vector, unless the attacker has access to kernel mode/physical memory to tamper with the PPL. Replacing ClipSVC with a fake local RPC server is another possible interception boundary, but I did not test whether the service configuration, endpoint ownership, RPC security, or automatic service recovery makes this practical.

3) Furthermore, if an attacker wants to tamper with the values directly, for `DeriveID_TpmEk`, the driver dispatch table implementing the TPM methods could be swapped, and for other methods, changing the UEFI environment variables / registry variables could do the trick. This could be used to spoof the variables globally. The attacker should be careful to modify the cookies to avoid detection of the tampering.

### Bonus: Usage of GetOfflineDeviceUniqueID in Windows

For further understanding the context and how this function is used by Windows, I wrote a few python scripts that scan the Windows directory for PE files, and check whether they are interacting with `clipc.dll`, here are the results:

```text

[DELAY+STRING      ] C:\Windows\System32\ActivationVdev.dll
[DELAY+STRING      ] C:\Windows\System32\AppXDeploymentExtensions.onecore.dll
[IMPORT+STRING     ] C:\Windows\System32\AssignedAccessManager.dll
[DELAY+STRING      ] C:\Windows\System32\ClipUp.exe
[DELAY+STRING      ] C:\Windows\System32\clipwinrt.dll
[STRING-only       ] C:\Windows\System32\dcntel.dll
[DELAY+STRING      ] C:\Windows\System32\DmApiSetExtImplDesktop.dll
[STRING-only       ] C:\Windows\System32\dmcmnutils.dll
[IMPORT+STRING     ] C:\Windows\System32\EditionUpgradeHelper.dll
[IMPORT+STRING     ] C:\Windows\System32\LicenseManager.dll
[DELAY+STRING      ] C:\Windows\System32\LicensingCSP.dll
[IMPORT+STRING     ] C:\Windows\System32\licensingdiag.exe
[IMPORT+STRING     ] C:\Windows\System32\LicensingWinRT.dll
[DELAY+STRING      ] C:\Windows\System32\oemlicense.dll
[DELAY+STRING      ] C:\Windows\System32\SettingsHandlers_nt.dll
[IMPORT+STRING     ] C:\Windows\System32\sppobjs.dll
[IMPORT+STRING     ] C:\Windows\System32\sppwinob.dll
[IMPORT+STRING     ] C:\Windows\System32\Windows.System.Profile.SystemId.dll
[IMPORT+STRING     ] C:\Windows\System32\wlidsvc.dll
[DELAY+STRING      ] C:\Windows\System32\migration\ClipMigPlugin.dll
```

**Result labels:** `IMPORT+STRING` means the file imports `clipc.dll` and contains a matching string; `DELAY+STRING` means it delay-loads the DLL; `STRING-only` means the string was found and DLL was dynamically loaded with LoadLibrary (confirmed by manual analysis), rather than with PE IAT mechanism.

For specific usages of `GetOfflineDeviceUniqueID`, I did another search with a new python script.

```text

[STRING-only         ] C:\Windows\System32\dmcmnutils.dll
[IMPORT+STRING       ] C:\Windows\System32\Windows.System.Profile.SystemId.dll
```

### 1) dmcmnutils!GetOfflineHardwareUID

Turns out, the `dmcmnutils.dll` has a function, named `GetOfflineHardwareUID`, which wraps over the `clipc!GetOfflineDeviceUniqueID`. It dynamically resolves the function with LoadLibrary + GetProcAddress. An export inside the `dmcmnutils.dll`, called `DMGetClientHardwareUID`, wraps over `GetOfflineHardwareUID`.

```cpp
// dmcmnutils!GetOfflineHardwareUID
// Returns the 32-byte device ID as a 64-char hex wide string.
HRESULT GetOfflineHardwareUID(PWSTR* ppszDeviceID)
{
    HMODULE hClip = LoadLibraryW(L"clipc.dll");
    if (!hClip)
        return E_UNEXPECTED;
    auto freeLib = wil::scope_exit([&] { FreeLibrary(hClip); });

    auto pfn = (decltype(&GetOfflineDeviceUniqueID))
        GetProcAddress(hClip, "GetOfflineDeviceUniqueID");
    if (!pfn)
        return E_UNEXPECTED;

    // Static 16-byte salt baked into dmcmnutils.dll
    static const BYTE s_salt[16] = { /* unk_180059A10 */ };

    // 1) Size query: pass cbDeviceID=0, pbDeviceID=NULL
    int    method = 0;           // ODUID_DEFAULT — try all methods
    DWORD cbHash = 0;
    HRESULT hr = pfn(16, s_salt, &method, &cbHash, nullptr, nullptr, nullptr);
    if (hr == HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER))
        hr = S_OK;              // expected — cbHash is now 32
    RETURN_IF_FAILED(hr);

    // 2) Actual call
    BYTE* hash = (BYTE*)LocalAlloc(0, cbHash);
    RETURN_IF_NULL_ALLOC(hash);
    auto freeHash = wil::scope_exit([&] { LocalFree(hash); });

    RETURN_IF_FAILED(pfn(16, s_salt, &method, &cbHash, hash, nullptr, nullptr));
    //                                                       ↑        ↑
    //                                              pCookie=NULL  pCrcOk=NULL

    // 3) Hex-encode: 32 bytes → 64 wide chars + null terminator
    PWSTR hex = (PWSTR)LocalAlloc(0, (2 * cbHash + 1) * sizeof(WCHAR));
    RETURN_IF_NULL_ALLOC(hex);

    for (DWORD i = 0; i < cbHash; i++) {
        hex[2*i]     = L"0123456789ABCDEF"[hash[i] >> 4];
        hex[2*i + 1] = L"0123456789ABCDEF"[hash[i] & 0xF];
    }
    hex[2 * cbHash] = L'\0';

    *ppszDeviceID = hex;
    return S_OK;
}

// dmcmnutils!DMGetClientHardwareUID
// The top-level device identity resolver. Cascading fallback chain:
HRESULT DMGetClientHardwareUID(PWSTR* ppszID, int skipOfflineID)
{
    if (!ppszID)
        return E_INVALIDARG;

    HRESULT hr;

    // Priority 1: Offline Device Unique ID (unless explicitly skipped)
    if (!skipOfflineID) {
        hr = GetOfflineHardwareUID(ppszID);
        if (SUCCEEDED(hr)) return hr;
    }

    // Priority 2: Phone UID (Windows Phone / mobile devices)
    hr = GetPhoneUID(ppszID);
    if (SUCCEEDED(hr)) return hr;

    // Priority 3: MDM-assigned client ID
    hr = GetClientMDMID(ppszID);
    if (SUCCEEDED(hr)) return hr;

    // Priority 4: Last resort — random GUID, persisted for future calls
    GUID guid = {};
    RETURN_IF_FAILED(CoCreateGuid(&guid));

    PWSTR hex = (PWSTR)LocalAlloc(0, 0x44);    // 32 hex chars + null = 33 wchars
    if (!hex) return E_OUTOFMEMORY;

    // Hex-encode all 16 bytes of the GUID (as raw bytes, not formatted)
    BYTE* raw = (BYTE*)&guid;
    for (int i = 0; i < 16; i++) {
        hex[2*i]     = L"0123456789ABCDEF"[raw[i] >> 4];
        hex[2*i + 1] = L"0123456789ABCDEF"[raw[i] & 0xF];
    }
    hex[32] = L'\0';

    *ppszID = hex;
    return DMSetDeviceClientID(*ppszID);   // persist so next call returns the same ID
}
```

Next, I searched the callers of dmcmnutils!DMGetClientHardwareUID.

```
[DELAY+STRING        ] C:\Windows\System32\dmenrollengine.dll  <- delay-load from DMCmnUtils.dll
[IMPORT+STRING       ] C:\Windows\System32\enterprisecsps.dll  <- from DMCmnUtils.dll
[DELAY+STRING        ] C:\Windows\System32\mdmregistration.dll  <- delay-load from DMCmnUtils.dll
```

### 2) Windows.System.Profile.SystemId!GetSystemId

```cpp
// Windows.System.Profile.SystemId.dll
//
// This is the WinRT API backing Windows.System.Profile.SystemIdentification.
// UWP/WinRT apps call GetSystemIdForPublisher() to get a per-publisher device ID.

// Maps the internal RETRIEVAL_METHOD to the public WinRT enum.
enum SystemIdentificationSource {
    None     = 0,
    Tpm      = 1,
    Uefi     = 2,
    Registry = 3,
};

HRESULT GetSystemId(const BYTE* salt, DWORD saltLen,
                    ISystemIdentificationInfo** ppInfo, bool getExchangeId)
{
    BYTE  id[32] = {};
    DWORD idSize = 32;
    int   method = 0;

    HRESULT hr;

    if (IsGetConsoleIdPresent()) {
        // ── Xbox path ───────────────────────────────────────
        BYTE consoleId[64] = {};  DWORD consoleIdLen = 64;
        RETURN_IF_FAILED(GetConsoleId(&consoleIdLen, consoleId, getExchangeId));
        RETURN_IF_FAILED(GenerateOfflineDeviceID(saltLen, salt,
                                                 consoleIdLen, consoleId, id, &idSize));
        method = 5;   // ODUID_XBOX_CONSOLE_ID
    }
    else {
        // ── Normal PC path ──────────────────────────────────
        hr = GetOfflineDeviceUniqueID(saltLen, salt, &method, &idSize,
                                      id, nullptr, nullptr);
    }

    // Map internal method → public WinRT enum
    SystemIdentificationSource source;
    if (hr == E_NOTIMPL) {
        source = None;   // no ID available at all
    } else if (FAILED(hr)) {
        return hr;
    } else {
        bool quirk1114137 = QuirkIsEnabled(1114137);

        switch (method) {
            case 1:
            case 5:
                source = Tpm;
                break;

            case 2:
            case 3:
            case 6:
                source = quirk1114137 ? Uefi : Registry;
                break;

            default:
                return E_UNEXPECTED;
        }
    }

    // Wrap into WinRT SystemIdentificationInfo object
    auto info = new SystemIdentificationInfoRuntimeClass();
    info->IdBuffer = CreateBufferFromByteArray(id, idSize);
    info->Source   = source;

    // Optional: fetch the "exchange" device ID (used by GetSystemIdForUser)
    if (getExchangeId)
        info->ExchangeId = GetExchangeDeviceUniqueID();

    return info->QueryInterface(IID_ISystemIdentificationInfo, ppInfo);
}

HRESULT SystemIdentificationStatics::GetSystemIdForPublisher(
    ISystemIdentificationInfo** ppInfo)
{
    if (!ppInfo)
        return E_INVALIDARG;

    // The salt = calling app's package publisher ID.
    // This means each publisher gets a different device ID from the same hardware,
    // preventing cross-publisher tracking.
    BYTE* publisherId = nullptr;  DWORD pubIdLen = 0;
    RETURN_IF_FAILED(GetPackagePublisherId(&publisherId, &pubIdLen));
    auto cleanup = wil::scope_exit([&] { CoTaskMemFree(publisherId); });

    return GetSystemId(publisherId, pubIdLen, ppInfo, /*getExchangeId*/ false);
}
```

-   `SystemIdentificationStatics::GetSystemIdForPublisher` is the exported function, which calls `GetSystemId`, that uses `GetOfflineDeviceUniqueID` for the case where `IsGetConsoleIdPresent()` returns false.
-   The salt is the calling app's package publisher ID, not a fixed constant.
-   The Xbox path is the only place `ODUID_XBOX_CONSOLE_ID` (method 5) shows up in practice — it calls `GetConsoleId` for the hardware-fused console identifier and then hashes it through `GenerateOfflineDeviceID` (same SHA-256(salt ∥ data) pattern), mapped to `SystemIdentificationSource::Tpm` since the console ID is hardware-rooted like a TPM EK.
-   The reason for quirk 1114137 is not identified in this analysis. It likely preserves behavior from before `SystemIdentificationSource::Registry` was introduced, but the code itself only proves the two mappings shown above.

The reader can continue reverse-engineering the callers to see in which contexts they are used, for me, the analysis is done at this point, since I mapped out exactly which backing value is selected and how the ID is derived and the underlying algorithms behind them, as well as function prototypes.

```sql
CALLER PROCESS
    clipc!GetOfflineDeviceUniqueID
        ├── ClipSvcAcquire ......... NdrClientCall3 proc 0  -> session handle
        ├── ClipSvcCall(cmd = 13) .. NdrClientCall3 proc 2  -> ncalrpc ─┐
        └── ClipSvcRelease ......... NdrClientCall3 proc 1              │
                    endpoint: ClipServiceTransportEndpoint-00001        │
                                                                        ▼
                          CLIPSVC  (svchost.exe, PPL-Light)

    srv_ClipSvcDispatch
        · validates the session and command ID
        · resolves gCommandDispatchTable[13]
        · fn = DecodePointer(table[13].EncodedHandler)
            │
            ▼
    ClipSvcHandlerCmd13
            │
            ▼
    ComputeOfflineDeviceID(method)

        method 0 = DEFAULT
        probe 1 → 2 → 3 → 6; first successful method wins

            ├─ 1  DeriveID_TpmEk
            │        source : TPM endorsement-key public value
            │        from   : PCP provider or raw \??\TPM / TBS path
            │
            ├─ 2  DeriveID_UefiEkPub
            │        source : cached TPM EK public value
            │        from   : UEFI variable OfflineUniqueIDEKPub
            │
            ├─ 3  DeriveID_UefiRandomSeed
            │        source : persistent 32-byte random seed
            │        from   : UEFI variable OfflineUniqueIDRandomSeed
            │
            └─ 6  DeriveID_RegistryRandomSeed
                     source : persistent 32-byte random seed
                     from   : HKLM\...\Services\TPM\ODUID\RandomSeed

            │
            ▼
    ID = SHA-256(salt || selected source)

            │
            ▼
    32-byte Offline Device ID returned through the RPC chain
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/af43268a763963f2.png)

All analysis done in Windows 10 IoT Enterprise LTSC, Version 21H2, Build 19044.7417
