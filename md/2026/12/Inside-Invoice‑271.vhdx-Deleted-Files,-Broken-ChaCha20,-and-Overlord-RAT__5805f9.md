---
title: "Inside Invoice‑271.vhdx: Deleted Files, Broken ChaCha20, and Overlord RAT"
source: https://blog.rc4.io/blog/invoice-271
source_host: blog.rc4.io
clip_date: 2026-12-29T10:32:25+08:00
trace_id: be8ff07d-89e7-4f20-ad56-767f9e79ebff
content_hash: 1fe18511ca02d472fc3c358d21608c090e974b01a117f7e2ef16313edc8d3ed4
status: synced
tags: []
series: null
feed_source: arc4·恶意软件分析
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-813e-8c2e-e56e8c2a3bf0
ioc:
  cves:
    - CVE-2026-36425
  cwes: []
  hashes:
    - 094b799a3161dfb537a10077236bc8139aceef60324ccf5921fe0f3de38df1ed
    - 0a50d6eee8e170e16825a666baba12fd
    - 0b3b03b934ce944c2a1886ed83c6e383d40b3553c5815844034442accc45f720
    - 12bef446e2d58d415c8ab073f5c6a8100be7b8ee49729e88dcc3b64ec7a1906b
    - 21ee91c9b5320fdc3a6a6044d740101f05b963229d087ff34b31dc8ab24e4e1e
    - 3395af3f04a47d53dd764ebda19490cca896c84b90cd2ed02d4228236a59ebe3
    - 35ecd20047080ed40a8458c7d66cf7386d5439c4e026d0eb15e87b3fdb44479b
    - 478743c55d1aa47ef0a08d10fd1b229ee470072481ac4d442d21739081e840a6
    - 48a1d1ee93fa4b7495bcbb501f775c81db203ad86770e0ffacd939c241b84ada
    - 7ec74c583b165b3501867f4e481bcae3e0d0ce9ffa98f604797f76d9102e8249
    - 86afab7e3dba9633ff5c32ddebd0221b2ad1c3a539397fbb540220970335a76c
    - 8982b5c5902cf8eb521541d9c48a1cd7d5b49bf1f447a1f408acf84696042ed0
    - ac84e7759fa7ff72927b35b6d98caab9bcacf3fcd9fda80acdcc5736d0db2892
    - bfd3f1573a8fbd857ebfc56612f51698
    - c21ac27aa3de18c14627845eaf32813b
    - c881175f41996f38b7e7e63b92dd7dace9d055a8c5f39f001405021eb9ef415a
    - cbd55432177e481fcd94eab527ad8e0b15cd6798be8dab86a7cde4a04c8cbed6
    - d0084d5cc46b150628a97e3ff3d72b81
    - d22e2e1973cfbc0eafe2d1374f964f2c3da6c9f98a136791eefe1d8870f7c99f
    - d5e4d9a3e835fa679450145d6a7d94e36573a509317111904d9b3712c30d9066
    - fe359ffd1011516e984596c6077c89b86f91f354bb2549fbba3c71a91bf1b8c5
  domains: []
  tools: []
  techniques: []
---

## Overview

Open `Invoice-271.vhdx` in Explorer and you’ll find a single visible file, `Invoice 271.EXE` - a legitimately signed copy of Microsoft Word… sitting next to two hidden DLLs that hijack execution via DLL sideloading.

Look beneath the active file system and things get much more interesting. Unallocated NTFS clusters, Master File Table (MFT) record reuse, and the volume’s `$RECYCLE.BIN` preserve an earlier iteration of the same lure that the operator built, abandoned, and swapped out for Microsoft Word in less than 30 minutes on December 22, 2026. That earlier package abused a signed Adobe Acrobat launcher renamed `Invoice-271.pdf.exe` alongside a hidden `Acrobat.dll` - and in the rush to switch to Word, the operator accidentally dropped a shortcut pointing straight back to their own desktop into the Recycle Bin.

Even though the Acrobat and Word loader DLLs share no filenames, export tables, resource names, or file hashes, both were stamped out by the same polymorphic builder and unpack the exact same payload stack:

-   **Overlord RAT 3.2.1** - a Go remote access trojan that begins keylogging immediately on session startup and beacons via certificate-pinned WebSocket to `125[.]253[.]114[.]102:5173`, the same controller [documented by Italy’s CERT-AGID](https://cert-agid.gov.it/news/falsi-documenti-di-spedizione-veicolano-overlord-rat/) a day earlier in a shipping-themed campaign.
-   **A defense-evasion bundle** - a signed OPSWAT kernel driver paired with an encrypted kill list of 561 security and backup processes, giving the loader a bring-your-own-vulnerable-driver (BYOVD) path to kill endpoint protection.

As of December 24, 2026, VirusTotal still shows 0/70 detections on the outer VHDX and 0/69 on the bundled OPSWAT driver. Tear the wrapping paper off, though, and the story changes quickly: the Word loader (`AppvIsvSubsystems64.dll`) hits 14/70, the carved Acrobat loader hits 13/70, and the unpacked Overlord binary jumps to 26/70, while the C2 IP `125[.]253[.]114[.]102` is flagged by 6/92 vendors. Let’s dig into the disk image and both loaders.

## Disk forensics and deleted files

Listing the extracted NTFS partition with `7z` immediately shows the hidden sideloading setup - plus something much juicier sitting inside `$RECYCLE.BIN`:

```console
$ 7z l "1.Basic data partition.ntfs" | grep -vE '\[SYSTEM\]|System Volume'
   Date      Time    Attr         Size   Compressed  Name
------------------- ----- ------------ ------------  ------------------------
2026-12-22 22:34:40 ..H.A          932         4096  $RECYCLE.BIN/S-1-5-21-2488095777-2751514954-1983779775-1001/$RUCN4NC.lnk
2026-12-22 22:35:19 ..H.A           66           66  $RECYCLE.BIN/S-1-5-21-2488095777-2751514954-1983779775-1001/$IUCN4NC.lnk
2026-12-22 22:15:47 ..H.A     20283904     20287488  AppvIsvSubsystems64.dll
2026-12-22 22:31:28 ..H.A       124544       126976  vcruntime140.dll
2026-12-19 13:20:41 ....A      1557224      1560576  Invoice 271.EXE
2026-12-23 09:08:34 ..HSA          129          129  $RECYCLE.BIN/S-1-5-21-166304369-59083888-3082702900-1001/desktop.ini
```

### From Acrobat to Word

Walking the NTFS `$MFT`, `$LogFile` transaction records, and unallocated clusters lets us watch the build come together on December 22, 2026. After building the Overlord 3.2.1 payload at 9:51 PM UTC and compiling an Adobe Acrobat sideloading DLL ten minutes later, the operator formatted a fresh 113 MiB NTFS volume inside a Windows 10 22H2 VHDX at 10:07 PM UTC. They copied over a signed Adobe Acrobat launcher (`Invoice-271.exe`), `Acrobat.dll`, and `Adobe.Acrobat.Dependencies.manifest`, then renamed the executable to `Invoice-271.pdf.exe` three minutes later for the classic double-extension disguise.

For whatever reason, eight minutes later they compiled a second loader, `AppvIsvSubsystems64.dll`, targeting Microsoft Word instead. At 10:34 PM UTC, they wiped the Acrobat package off the volume. Because NTFS marks freed clusters as available without zeroing them, all three deleted files survived intact across 6,693 contiguous unallocated clusters. Windows immediately recycled their freed MFT slots - incrementing each record’s [sequence number](https://learn.microsoft.com/en-us/windows/win32/devnotes/mft-segment-reference) so the handover is easy to trace: record 42 went from `Invoice-271.pdf.exe` to `AppvIsvSubsystems64.dll`, record 43 went from the Adobe manifest to `vcruntime140.dll`, and record 38 went from `Acrobat.dll` to a Windows shortcut named `WINWORD - Lối tắt.lnk`.

### The Recycle Bin shortcut mistake

When swapping in Microsoft Word, the operator made a classic drag-and-drop slip: instead of copying `WINWORD.EXE` onto the mounted virtual drive `U:\`, they initially dropped a *shortcut* (`WINWORD - Lối tắt.lnk`, later renamed `Invoice 271.lnk`). Realizing a `.lnk` pointing at their own desktop would be ineffective at achieving their malicious goals, they deleted it at 10:35:19 PM UTC and copied the real `WINWORD.EXE` onto the disk 2.08 seconds later.

Because Windows routed the deleted shortcut straight into `$RECYCLE.BIN` as `$RUCN4NC.lnk` and `$IUCN4NC.lnk`, the VHDX quietly preserved tracking metadata from the build host - including a Shell Link [`TrackerDataBlock`](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-shllink/df8e3748-fba5-4524-968a-f72be06d71fc) (`MachineID`) and a UUID v1 MAC node whose OUI [`34:5A:60`](https://maclookup.app/macaddress/345a60) is registered to MSI:

Shortcut target

C:\\Users\\pc\\OneDrive\\Máy tính\\WINWORD.EXE

Vietnamese locale (`Máy tính` = Desktop)

Hostname

DESKTOP-M7HOLF3

Shell Link `TrackerDataBlock`

Volume serial

E48F-B7A0

Operator C: volume

SID

S-1-5-21-2488095777-2751514954-1983779775-1001

Recycle Bin & Word package owner

MAC

34:5A:60:7A:96:49

UUID v1 node (MSI OUI)

OS build

Microsoft Windows 10.0.19045.0

Windows 10 22H2

A second Recycle Bin folder for SID `S-1-5-21-166304369-59083888-3082702900-1001`, containing only `desktop.ini`, showed up at 9:08:34 AM UTC on December 23 - about 12 minutes before VirusTotal first saw the VHDX, likely from a recipient or sandbox mounting the image prior to submission.

Putting all of those timestamps together gives the full preparation sequence:

1.  9:51:06 PM
    
    Overlord build tag
    
    Shared Overlord 3.2.1 payload compiled
    
2.  10:01:16 PM +10m 10s
    
3.  10:07:29 PM +6m 13s
    
    NTFS `$Boot`, `$MFT`
    
    VHDX NTFS volume formatted as "New Volume"
    
4.  10:07:39 – 42 PM +10s
    
    NTFS `$LogFile`
    
    `Acrobat.dll`, Acrobat EXE, and Adobe manifest written to volume
    
5.  10:10:36 PM +2m 54s
    
    NTFS `$LogFile`
    
    `Invoice-271.exe` renamed to `Invoice-271.pdf.exe`
    
6.  10:15:47 PM +5m 11s
    
7.  10:34:31 – 34 PM +18m 44s
    
    NTFS metadata
    
    Acrobat package deleted (data left unallocated)
    
8.  10:34:40 – 55 PM +6s
    
    NTFS metadata
    
    `AppvIsvSubsystems64.dll`, `vcruntime140.dll`, and shortcut written; DLLs hidden
    
9.  10:35:19.217 PM +24.22s
    
    `$RECYCLE.BIN` (`$IUCN4NC.lnk`)
    
    `U:\Invoice 271.lnk` moved to Recycle Bin
    
10.  10:35:21.294 PM +2.08s
     
     NTFS `$MFT` (Record 48)
     
     `WINWORD.EXE` written and renamed to `Invoice 271.EXE`
     

## Dual sideloading and the GEK1 loader

### Execution hijack paths

In the abandoned Acrobat package, the signed Adobe launcher (`AcrobatExe.pdb`) resolves its own directory at startup, loads `Acrobat.dll`, and calls `AcroWinMainSandbox`. The carved `Acrobat.dll` exports `AcroWinMainSandbox` directly, taking over the process without ever opening a PDF.

In the final Word package, the signed 64-bit `WINWORD.EXE` (version 16.0.20625.20254) statically imports ordinal 1 from `AppVIsvSubsystems64.dll`. The hidden malicious DLL satisfies ordinal 1 via `APIExportForDetours` and spawns its loader thread from both `DllMain` and `APIExportForDetours` behind an atomic once-guard. A signed copy of `vcruntime140.dll` carrying a `ZoneId=3` alternate data stream sits hidden beside it so the loader doesn’t trip over missing VC++ 2022 runtimes on clean hosts.

One nice touch in `AppvIsvSubsystems64.dll` solves an obvious problem with sideloading Microsoft Word: copy a bare `WINWORD.EXE` out of its Office Click-to-Run folder and it normally fails initialization and terminates immediately. During `DllMain`, the DLL’s IAT-patching routine walks the host `WINWORD.EXE` import table and hooks `ExitProcess`, `exit`, and `_exit`. Intercepting those exit calls keeps the signed Word process alive long enough for the loader’s background thread to finish unpacking and launching Overlord.

### Polymorphic builder fingerprints

Comparing `Acrobat.dll` and `AppvIsvSubsystems64.dll` side by side shows how the builder randomizes each build. Both DLLs spoof the exact same Microsoft Edge version metadata - `msedge_elf.dll` 153.0.4234.32, oddly padded with trailing spaces - and share 296 of 302 decoded strings along with four plaintext internal API-resolver error strings (`no_table_row`, `module_load`, `api_decrypt`, and `export_missing`). Everything else rotates per build: 3.5 MiB of decoy Windows IIS/WCF XML schemas stuffed into `.rsrc` to dilute section entropy (two 1.5 MiB schemas and one 512 KiB schema), two random `Gx[0-9a-f]{14}` dummy exports, a `Global\Jv*` mutex, and a fresh 16-byte encryption key:

| Feature | `Acrobat.dll` | `AppvIsvSubsystems64.dll` |
| --- | --- | --- |
| Imphash | `bfd3f1573a8fbd857ebfc56612f51698` | `d0084d5cc46b150628a97e3ff3d72b81` |
| Dummy exports | `Gxdca7e14f676097`  <br>`Gxf2ec7eb11fb672` | `Gx9c4a98c08b91f8`  <br>`Gxc3259d0711998c` |
| Runtime mutex | `Global\JvACrZ00XN8uRS` | `Global\Jv8KrkgIDS2RGP` |
| Decoy XML (3.5 MiB) | `HTTPRUNTIMESCHEMA.XML`  <br>`WARMUPSCHEMA.XML`  <br>`NETNAMEDPIPEBINDINGSCHEMA.XML` | `APPLICATIONREQUESTROUTINGSCHEMA.XML`  <br>`BASICHTTPBINDINGSCHEMA.XML`  <br>`REWRITESCHEMA.XML` |
| 16-byte GEK1 key | `c21ac27aa3de18c14627845eaf32813b` | `0a50d6eee8e170e16825a666baba12fd` |

## Unpacking GEK1: broken ChaCha20

Each loader carries five encrypted blobs prefixed with the 4-byte magic `GEK1` - the parser also accepts `GEK2` and `GEK3` - followed by a 12-byte nonce and the raw ciphertext. Three sit in `.rsrc` as `RCDATA` resources under randomized names, and two sit inline in `.rdata`.

Looking at the decryption routine, you immediately spot the standard [RFC 8439](https://datatracker.ietf.org/doc/html/rfc8439) ChaCha20 sigma constant `"expand 32-byte k"`, 10 double-rounds, and a block counter starting at 0. Feed the recovered key and nonce into stock ChaCha20, though, and you get garbage. Turns out the operators made two custom tweaks to DJB’s elegant cipher:

1.  **Three-share XOR key & 16->32-byte expansion:** Each build splits its 16-byte base key across three contiguous 16-byte shares in `.rdata`, XORed together with a linear mask `(i * 0x2f + 0x3d) & 0xff`. Before setting up the ChaCha20 matrix, the loader expands that 16-byte base key into a 32-byte key by deriving the upper 16 bytes as `key16[i] ^ key16[(i + 5) % 16] ^ (0x5a ^ ((i * 13) & 0xff))`.
2.  **Altered diagonal quarter-rounds:** Standard RFC 8439 ChaCha20 runs diagonal quarter-rounds on `(0, 5, 10, 15)`, `(1, 6, 11, 12)`, `(2, 7, 8, 13)`, and `(3, 4, 9, 14)`. In this loader’s block function, the third and fourth diagonal quarter-rounds instead touch `(2, 7, 12, 13)` and `(3, 4, 13, 14)` - reusing words 12 and 13 instead of words 8 and 9. Whether deliberate or a copy-paste typo, it breaks standard decoders until you match those two indices.

With those two tweaks in place, a ~30-line Python script decrypts every GEK1 blob cleanly out of both `AppvIsvSubsystems64.dll` and `Acrobat.dll`:

```python
import struct

def _rotl32(v: int, c: int) -> int:
    return ((v << c) & 0xFFFFFFFF) | (v >> (32 - c))

def _qr(x: list[int], a: int, b: int, c: int, d: int) -> None:
    x[a] = (x[a] + x[b]) & 0xFFFFFFFF; x[d] = _rotl32(x[d] ^ x[a], 16)
    x[c] = (x[c] + x[d]) & 0xFFFFFFFF; x[b] = _rotl32(x[b] ^ x[c], 12)
    x[a] = (x[a] + x[b]) & 0xFFFFFFFF; x[d] = _rotl32(x[d] ^ x[a], 8)
    x[c] = (x[c] + x[d]) & 0xFFFFFFFF; x[b] = _rotl32(x[b] ^ x[c], 7)

def recover_gek1_key16(shares_48b: bytes) -> bytes:
    s_a, s_b, s_c = shares_48b[0:16], shares_48b[16:32], shares_48b[32:48]
    return bytes(s_a[i] ^ s_b[i] ^ s_c[i] ^ ((i * 0x2F + 0x3D) & 0xFF) for i in range(16))

def decrypt_gek1(key16: bytes, blob: bytes) -> bytes:
    assert blob[:4] in (b"GEK1", b"GEK2", b"GEK3")
    key32 = key16 + bytes(
        key16[i] ^ key16[(i + 5) % 16] ^ (0x5A ^ ((i * 13) & 0xFF)) for i in range(16)
    )
    nonce12, ct = blob[4:16], blob[16:]
    out = bytearray(len(ct))
    for ctr in range((len(ct) + 63) // 64):
        st = list(
            struct.unpack("<4I8I1I3I", b"expand 32-byte k" + key32 + struct.pack("<I", ctr) + nonce12)
        )
        w = st[:]
        for _ in range(10):
            # Standard column rounds
            _qr(w, 0, 4, 8, 12); _qr(w, 1, 5, 9, 13); _qr(w, 2, 6, 10, 14); _qr(w, 3, 7, 11, 15)
            # Non-standard diagonal rounds: QRs 3 & 4 touch w[12], w[13] instead of w[8], w[9]
            _qr(w, 0, 5, 10, 15); _qr(w, 1, 6, 11, 12); _qr(w, 2, 7, 12, 13); _qr(w, 3, 4, 13, 14)
        ks = struct.pack("<16I", *((w[i] + st[i]) & 0xFFFFFFFF for i in range(16)))
        chunk = ct[ctr * 64 : ctr * 64 + 64]
        out[ctr * 64 : ctr * 64 + len(chunk)] = bytes(a ^ b for a, b in zip(chunk, ks))
    return bytes(out)
```

Decrypting all five blobs confirms both loaders unpack the same three core artifacts plus two helper DLLs:

| Resource  <br>(Acrobat / Word) | Decoded artifact | Size | Role |
| --- | --- | --- | --- |
| `CACHE_PANEL.TMP`  <br>`CACHE_DATA.CFG` | Overlord RAT 3.2.1 | 14.1 MB | Final native Go RAT payload |
| `TRANSIENT.CACHE`  <br>`CACHE_FULL.DB` | `libwasys.sys` | 43.0 KB | Signed OPSWAT kernel driver (10.3.4206.0) |
| `FONT_VIEW.DB`  <br>`DEPLOY_CACHE.DAT` | KLT1 kill list | 26.4 KB | 561 security & backup process names (70 groups) |
| *(inline `.rdata`)* | `LabClrTripHost32.dll` | 127.0 KB | Custom x86 reflective.NET CLR host DLL |
| *(inline `.rdata`)* | `LabClrTripHost64.dll` | 161.3 KB | Custom x64 reflective.NET CLR host DLL |

### Embedded.NET CLR host DLLs

Despite the official-sounding names, `LabClrTripHost32.dll` and `LabClrTripHost64.dll` are not Windows or.NET runtime files - they are custom helper DLLs written by the loader author. Each exports three functions:

-   `ReflectiveLoader` - a classic reflective DLL loader that maps the helper DLL itself into memory without touching disk.
-   `LabClrRunPeFromMemory` - takes a packed buffer containing a 4-byte length, payload bytes, and an `LCd1` -tagged status struct. It initializes COM, loads the.NET v4.0.30319 runtime from `mscoree.dll` via `CLRCreateInstance`, `GetCLRMetaHost`, or `CorBindToRuntimeEx`, wraps the payload in a COM `SAFEARRAY`, and invokes a managed.NET assembly straight out of memory.
-   `LabClrTripDllMainProxy` - a proxy initialization entry point called after reflective mapping.

Before picking an execution path, the outer loader checks `IMAGE_DIRECTORY_ENTRY_COM_DESCRIPTOR` in the unpacked payload’s PE headers to see whether it is a managed.NET binary. Since Overlord RAT 3.2.1 is a *native* 64-bit Go executable, it skips `LabClrTripHost64.dll` completely and runs via the loader’s native execution path. Shipping both 32- and 64-bit CLR hosts anyway points to a reusable crypter built to wrap either.NET or native payloads from one template.

## OPSWAT BYOVD and the KLT1 kill list

Both loaders include a dedicated driver-deployment routine that verifies the unpacked PE is a native 64-bit kernel driver, drops it to disk - strings reference `cache_plus.sys` in the Word build and `cache_full.sys` in Acrobat - and registers it as a Windows kernel service (named `hijrah_configdat` in the Word build) under the mutex `Global\LabCoajaArdrvDriverLoad`.

Once the driver is running, the loader opens a `CreateFile` handle to `\\.\WasysControl` - the user-mode device symlink that `libwasys.sys` exposes via `\DosDevices\WasysControl` to accept `DeviceIoControl` requests. From there, it decrypts IOCTL code `0x22e00c` and walks running processes against the 561-entry KLT1 list, feeding each matching PID into `DeviceIoControl` for kernel-mode termination. It also runs dedicated follow-up kill passes targeting `MsMpEng.exe` and `AvastSvc.exe`, then fires PowerShell to disable Microsoft Defender’s Tamper Protection and real-time monitoring (`Set-MpPreference -DisableTamperProtection $true; Set-MpPreference -DisableRealtimeMonitoring $true`), polling `(Get-MpComputerStatus).IsTamperProtected` up to three times to confirm the kill took hold.

### Privileged IOCTLs in libwasys.sys

The bundled `libwasys.sys` (10.3.4206.0) is a signed OPSWAT kernel driver - the successor to OPSWAT’s legacy `ardrv.sys` driver addressed in [OPSWAT’s CVE-2026-36425 security update](https://www.opswat.com/blog/security-update-addressing-the-opswat-legacy-appremover-driver-and-cve-2026-36425) and [OESIS release notes](https://www.opswat.com/docs/mdsdk/release-notes/cve-2026-36425). Build 10.3.4206.0 predates OPSWAT’s hardened replacement (10.3.5429.0). The irony of a security vendor having a BYOVD is not lost on me…

VirusTotal Code Insight analysis of this exact binary confirms that `\DosDevices\WasysControl` - whose security descriptor grants access to Administrators, LocalService, and SYSTEM - exposes five privileged kernel IOCTLs:

`0x22e00c`

Arbitrary process termination

Kills any PID via `ZwTerminateJobObject`, bypassing tamper locks

`0x22e004`

Forced locked-file deletion

Zeroes `SectionObjectPointer` to delete running, locked binaries

`0x22e000`

Raw physical disk read

Direct reads via `\??\PhysicalDrive%d`

`0x22e008`

Arbitrary registry write

Modifies protected registry keys from kernel mode

`0x22e010` `0x22e014`

Arbitrary hardware port I/O

Executes privileged `in` and `out` instructions

### Inside the KLT1 kill list

The companion resource (`DEPLOY_CACHE.DAT` in the Word build, `FONT_VIEW.DB` in Acrobat) decrypts to a 26,415-byte binary table prefixed with `KLT1`:

```text
[4B Magic "KLT1"][4B Version = 1][4B Entry Count = 561]
Repeated 561 times:
  [2B wchar_len][UTF-16LE process image, e.g. "360AdvToolExecutor.exe"]
  [1B ascii_len][ASCII short/service name, e.g. "360AdvToolExecutor"]
  [1B vendor_len][ASCII vendor group tag, e.g. "360"]
```

Its 561 entries cover 70 security, EDR, and backup vendor groups, led by Windows Defender with 27 processes, McAfee with 24, K7 with 20, Avast with 19, and Sophos with 16. Enterprise EDRs including SentinelOne, Kaspersky, CrowdStrike, Elastic, Palo Alto, Cybereason, and Carbon Black are all represented alongside backup suites like Acronis and domestic Vietnamese AV vendors CMC and Bkav.

## Overlord RAT 3.2.1

The decoded 14.1 MB payload is a 64-bit Windows executable compiled with Go 1.26.2 (`overlord-client/cmd/agent`, built with `-tags builder_release`).

Version

3.2.1

Build ID

5aa19172-bcdf-4533-b560-f5e73d2d72f4

Mutex

Global\\Overlord-mN1yWctkk5VtjRpamlNsPAN4

C2 endpoint

125\[.\]253\[.\]114\[.\]102:5173

Beacon sleep: 0

WebSocket route

/api/clients/{client_id}/stream/ws?role=client

Auth token

B9hQuy*BY^yWs#b&eEQMsOsbB^OuK!yXzCuBpR4lSGV9@K%\*FaELjPkbQm#VvNpx

TLS SPKI pin

De5c1X2GC44aFoSoN7kjbMLLMltWZCRiJ2yeED/86oA=

SHA-256

### Capabilities and campaign overlap

Overlord connects over `wss://` to `125[.]253[.]114[.]102:5173`, validating the server’s SubjectPublicKeyInfo (SPKI) SHA-256 digest against its embedded pin before exchanging MessagePack frames. TLS-intercepting proxies that re-sign outbound sessions will break that pin check, turning aborted TLS handshakes to port 5173 into a handy network hunt signal.

On session startup, the agent profiles the host and privilege level and immediately calls `Keylogger.Start`. The compiled agent packages under `overlord-client/cmd/agent/` also support remote script execution, file search and transfer, dynamic plugin loading, network proxying, active-window tracking, hardware-accelerated H.264 desktop streaming via `mfH264Encoder`, and hidden backstage desktop interaction via `InitializebackstageDesktop`. Overlord’s own persistence toggle is switched off - along with remote C2 lists, Solana memo C2, public IP lookup, critical-process mode, and WebRTC transport - while the outer GEK1 loaders reference the user’s Startup folder, `Run` key, Windows `Load` registry value, and `%LOCALAPPDATA%\Microsoft\Teams`.

On December 21, 2026 - a day before `Invoice-271.vhdx` was assembled - Italy’s [CERT-AGID published an alert](https://cert-agid.gov.it/news/falsi-documenti-di-spedizione-veicolano-overlord-rat/) covering shipping-themed VHDX lures distributed via Google Sites that deployed Overlord RAT against the exact same C2, `125[.]253[.]114[.]102:5173`. CERT-AGID’s sample carried a smaller Overlord binary (9.8 MB vs. 14.1 MB here), pointing to reuse of the same backend across multiple lure themes.

## Detection

Hunting for this campaign comes down to four main signals:

-   **Sideloading from mounted volumes:** Look in Sysmon Event IDs 1 and 7 for `WINWORD.EXE` or `Acrobat.exe` renamed to invoice lures (`Invoice*.exe`, `*.pdf.exe`), launching from a mounted VHDX and loading an unsigned `AppvIsvSubsystems64.dll` or `Acrobat.dll` from the same folder.
-   **Network traffic:** Watch for outbound TCP connections to `125[.]253[.]114[.]102:5173` - especially from Word or Acrobat - along with TLS pin-failure aborts on port 5173 or WebSocket requests to `/api/clients/*/stream/ws?role=client`.
-   **BYOVD driver loads:** Alert on `libwasys.sys` (`12bef446e2d58d415c8ab073f5c6a8100be7b8ee49729e88dcc3b64ec7a1906b`) or drivers dropped as `cache_plus.sys` or `cache_full.sys`, and add `libwasys.sys` 10.3.4206.0 to WDAC/HVCI driver blocklists.
-   **Persistence and mutexes:** Check for new entries in `HKCU\...\Run`, `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Windows\Load`, the Startup folder, or `%LOCALAPPDATA%\Microsoft\Teams`, as well as mutexes matching `Global\Jv[A-Za-z0-9]{12}`, `Global\LabCoajaArdrvDriverLoad`, or `Global\Overlord-*`.

Since file hashes, resource names, and decoy XML schemas rotate on every build, the YARA rule below focuses on the strings and export pattern shared by both loaders. Tested with YARA-X against all extracted and carved files from `Invoice-271.vhdx`, it hits both `AppvIsvSubsystems64.dll` and `Acrobat.dll` with zero hits on the signed Microsoft and Adobe binaries:

```yara
import "pe"

rule MAL_Win64_Overlord_GEK1_Sideload_Loader {
    meta:
        description = "Detects polymorphic GEK1 DLL sideloading loaders (Word/Acrobat variants) delivering Overlord RAT"
        date = "2026-12-24"
        reference = "Invoice-271.vhdx analysis"
    strings:
        $mutex_prefix = "Global\\Jv" ascii
        $err1 = "no_table_row" ascii
        $err2 = "module_load" ascii
        $err3 = "api_decrypt" ascii
        $err4 = "export_missing" ascii
        $gek1 = "GEK1" ascii
        $gx_exp = /Gx[0-9a-f]{14}/ ascii
    condition:
        uint16(0) == 0x5A4D and
        pe.is_dll() and
        $mutex_prefix and
        all of ($err*) and
        #gek1 >= 3 and
        $gx_exp
}
```

## IoCs

IPv4

125\[.\]253\[.\]114\[.\]102:5173

**C2 endpoint** · Overlord RAT 3.2.1 controller

URL

wss://125\[.\]253\[.\]114\[.\]102:5173/api/clients/{client_id}/stream/ws?role=client

**WebSocket URI**

TLS pin

De5c1X2GC44aFoSoN7kjbMLLMltWZCRiJ2yeED/86oA=

**TLS SPKI SHA-256 pin**

Token

B9hQuy*BY^yWs#b&eEQMsOsbB^OuK!yXzCuBpR4lSGV9@K%\*FaELjPkbQm#VvNpx

**Agent auth token**

Mutex

Word Global\\Jv8KrkgIDS2RGP

Acrobat Global\\JvACrZ00XN8uRS

**Loader mutexes**

Mutex

Global\\LabCoajaArdrvDriverLoad

**Driver helper mutex**

Mutex

Global\\Overlord-mN1yWctkk5VtjRpamlNsPAN4

**Overlord agent mutex**

Device

\\\\.\\WasysControl

**OPSWAT BYOVD symlink** · Service `hijrah_configdat` (`cache_plus.sys` / `cache_full.sys`)

SHA-256

48a1d1ee93fa4b7495bcbb501f775c81db203ad86770e0ffacd939c241b84ada

**Submitted ZIP archive** · 34.5 MB

SHA-256

094b799a3161dfb537a10077236bc8139aceef60324ccf5921fe0f3de38df1ed

**Invoice-271.vhdx** · 138.4 MB

SHA-256

c881175f41996f38b7e7e63b92dd7dace9d055a8c5f39f001405021eb9ef415a

**AppvIsvSubsystems64.dll** · 20.3 MB; Word loader

Observed · Dec 22, 2026, 10:15:47 PM UTC

SHA-256

8982b5c5902cf8eb521541d9c48a1cd7d5b49bf1f447a1f408acf84696042ed0

**Acrobat.dll** · 20.3 MB; carved Acrobat loader

Observed · Dec 22, 2026, 10:01:16 PM UTC

SHA-256

86afab7e3dba9633ff5c32ddebd0221b2ad1c3a539397fbb540220970335a76c

**Overlord RAT 3.2.1** · 14.1 MB; unpacked payload

Observed · Dec 22, 2026, 9:51:06 PM UTC

SHA-256

35ecd20047080ed40a8458c7d66cf7386d5439c4e026d0eb15e87b3fdb44479b

**KLT1 kill list** · 26.4 KB; 561 process names

SHA-256

Word fe359ffd1011516e984596c6077c89b86f91f354bb2549fbba3c71a91bf1b8c5

Acrobat 7ec74c583b165b3501867f4e481bcae3e0d0ce9ffa98f604797f76d9102e8249

**LabClrTripHost32.dll** · 127.0 KB; x86 CLR host

SHA-256

Word 3395af3f04a47d53dd764ebda19490cca896c84b90cd2ed02d4228236a59ebe3

Acrobat d22e2e1973cfbc0eafe2d1374f964f2c3da6c9f98a136791eefe1d8870f7c99f

**LabClrTripHost64.dll** · 161.3 KB; x64 CLR host

These are legitimate vendor or forensic context files - do not hash-block them globally.

SHA-256

12bef446e2d58d415c8ab073f5c6a8100be7b8ee49729e88dcc3b64ec7a1906b

**libwasys.sys (10.3.4206.0)** · 43.0 KB; signed OPSWAT driver

SHA-256

21ee91c9b5320fdc3a6a6044d740101f05b963229d087ff34b31dc8ab24e4e1e

**Invoice 271.EXE (WINWORD.EXE)** · 1.56 MB; Microsoft Word 16.0.20625.20254

SHA-256

cbd55432177e481fcd94eab527ad8e0b15cd6798be8dab86a7cde4a04c8cbed6

**Invoice-271.pdf.exe (carved)** · 7.14 MB; Adobe Acrobat launcher

SHA-256

d5e4d9a3e835fa679450145d6a7d94e36573a509317111904d9b3712c30d9066

**vcruntime140.dll** · 124.5 KB; Microsoft runtime 14.44.35211.0

SHA-256

0b3b03b934ce944c2a1886ed83c6e383d40b3553c5815844034442accc45f720

**Adobe.Acrobat.Dependencies.manifest** · 2.6 KB; carved XML manifest

SHA-256

ac84e7759fa7ff72927b35b6d98caab9bcacf3fcd9fda80acdcc5736d0db2892

**$IUCN4NC.lnk** · 66 B; Recycle Bin deletion record

SHA-256

478743c55d1aa47ef0a08d10fd1b229ee470072481ac4d442d21739081e840a6

**$RUCN4NC.lnk** · 932 B; recycled shortcut to `WINWORD.EXE`

### Carved NTFS partition offsets

To reproduce recovery of the deleted Acrobat build from the extracted NTFS partition (`1.Basic data partition.ntfs`), carve contiguous unallocated clusters at [1](#fn:1):

| Carved file | Partition offset | Length (bytes) |
| --- | --- | --- |
| `Acrobat.dll` | `0x588000` | 20,266,496 |
| `Invoice-271.pdf.exe` | `0x18DD000` | 7,140,312 |
| `Adobe.Acrobat.Dependencies.manifest` | `0x1FAD000` | 2,609 |

1.  `7z` reports an unreplayed VHDX log covering a zero-filled allocation region; cluster boundaries, MFT file lengths, valid Authenticode digests, and decrypted GEK1 payloads independently verify all three carved files. [↩](#fnref:1 "return to article")
