---
title: How Forza Horizon 6 Breaks Your IDA
source: https://iretq.com/how-forza-horizon-6-breaks-your-ida/
source_host: iretq.com
clip_date: 2026-12-21T10:44:23+08:00
trace_id: d7d5438d-3dc1-45d4-a751-7aa92b51aab9
content_hash: 48faa3f416a99a3f8703479f8f08c250fded5623ca4ac615dae0e066649908e2
status: synced
tags: []
series: null
feed_source: iretq·Windows逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 9
  succeeded: 9
  failed_urls: []
notion_page_id: 43d75244-d011-81e0-b0c5-d82a5e161a51
ioc:
  cves: []
  cwes: []
  hashes:
    - b62b5ec1933b2d11a6b80941ae0d2b38c4a5aaefdd880e487453d178081d7b44
  domains: []
  tools: []
  techniques: []
---

Yesterday, I was playing some FH6 to take some break from my RE sessions, and to enjoy the relaxing Tokyo scenery. I also wanted some nostalgia by, finding the locations I visited in my Japan trip last month. But something was wrong with how this game interacted with my system. My IDA, which I use for my work extensively, remained running in the background but never displayed its main window, while the game was running. At first, I thought it had to be something broken with my Windows setup, or the infamous AMD drivers, messing up something classic, such as MPO.  
  
After hours of debugging graphics drivers related things, I finally decided to check up the call stack of the stuck IDA process, to see if it will point me to somewhere.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8caf1e5100c07e87.png)

Call stack of the stuck thread in ida.exe, during startup.

That's when I noticed, the issue was not related to graphics drivers! IDA was being blocked while waiting for an object. My curiosity was piqued at this point, and I decided to research about `ida.dll`, to see what logic performed the wait, and how the game interfered with it.  
  
I decided to ask about, the address `ida.dll!create_hit_counter+0x2B6` which resolved to RVA 0x39b876, (System Informer chose the nearest symbol to show in the stack, since we don't have a PDB). Here is its reconstructed logic:

```cpp
// Simplified logic — reconstructed from analysis, not decompiler output
HANDLE get_registry_lock(Context *ctx)
{
    if (ctx->registry_mutex == INVALID_HANDLE_VALUE)
        ctx->registry_mutex = CreateMutexA(NULL, FALSE, "$ IDA registry mutex $");

    if (ctx->lock_recursion == 0)
        WaitForSingleObject(ctx->registry_mutex, INFINITE);

    ctx->lock_recursion++;
    return ctx->registry_mutex;
}
```

What we notice here is, that this function, creates a mutex named `$ IDA registry mutex $` and performs WaitForSingleObject with `INFINITE` as second parameter. This is most likely for synchronizing and protecting registry when multiple IDA instances launch at the same time. The mutex is something that is supposed to be held for a very short amount of time. So, what exactly breaks?

That's when I wondered whether the game could take advantage of this unbounded wait. I found out, that the game creates both named objects as NT mutants with InitialOwner=TRUE, performs another zero-timeout recursive wait on each, marks their handles as protected from closing, and retains those handles. System Informer also shows the handles in the game’s handle table. While the game retains ownership, affected IDA instances block indefinitely when they attempt to acquire the same objects.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/61d744b590f2745e.png)

Handle table of forzahorizon6.exe, when it's running, Windows mutexes are called mutants as underlying object type.

Of course! Both handles are visible in the game’s handle table.

-   `$ IDA registry mutex $`
-   `$ IDA trusted_idbs`

This prevents affected IDA instances from completing startup while the game process retains ownership. In my tests, when IDA was already running before the game started, the game detected it and terminated itself several minutes later. I don't know why such an aggressive stance was taken against a mostly static reverse engineering tool, and what effectiveness it achieved, and why a racing game requires this kind of disruptive and interfering method. Interfering with a professional tool even when it is not attached to or interacting with the game process, sounds unacceptable to me, and there's a reason why it's such a rare method in the AC scene, especially at this scale.

The proper and more professional implementation would have been to check if IDA is attached to running game instance and used for debugging, and then taking action, such as terminating the game, or restricting your account, without interfering with other tools on users computers.

*Normally, I was going to end my blog post here, but I noticed game was still terminating itself when IDA was open, so I had to dive deeper into it* (look what you made me do!! I just wanted to drive some cars and relax after my trip:/ )

### Analysis of In-Game Protection

-   The game has a protector that encrypts most of the.text section, and steals entry bytes of some functions and replaces them with bytes that don't form a valid x86 instruction. Interception and handling of the STATUS_ILLEGAL_INSTRUCTION exceptions, is performed by hooking KiUserExceptionDispatcher. In my build, the game decided to replace the pointer Wow64PrepareForException in NTDLL, which intercepts the exceptions before they are dispatched to VEH/SEH.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f9e961ac356b8929.png)

ntdll!KiUserExceptionDispatcher

-   The protection does use manual system calls, without going through ntdll or any system libraries.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0ad97834f0ebe88f.png)

Manual syscall for api NtAllocateVirtualMemory == 8F674E5E100427A7

The syscall stubs used by the game work by searching the XXH3-64 hashes of the service names, after building a hash-table of all system call indexes with lazy init. After it's retrieved from a common lookup function, execution transfers to the syscall stub, which sets the index and performs the call.

-   Extensive protection against debugging exists, such as using NtSetInformationThread syscall with ThreadHideFromDebugger info class. Since it's done using manual system calls, interception is harder.

Now let's look into the function that creates and retains IDA's named mutants. Its decompilation can be simplified to this:

```cpp
void CreateIdaBlockingMutants()
{
    const wchar_t *names[] = {
        L"$ IDA registry mutex $",
        L"$ IDA trusted_idbs"
    };

    for (const wchar_t *name : names)
    {
        HANDLE h = CreateNamedMutant(
            name,
            /* InitialOwner = */ true
        );

        if (!h)
            continue;

        SetHandleInformation(
            h,
            HANDLE_FLAG_PROTECT_FROM_CLOSE,
            HANDLE_FLAG_PROTECT_FROM_CLOSE
        );

  
        WaitForSingleObject(h, 0);

        StoreHandle(h);
    }
}
```

-   The mutex names were not stored as plaintext. The protection decrypts them at runtime before creating the objects. The actual implementation ultimately invokes `NtCreateMutant` with `InitialOwner=TRUE`, marks each returned handle with `HANDLE_FLAG_PROTECT_FROM_CLOSE`, and retains the handles for the lifetime of the protection object. Some unrelated API-resolution and obfuscation logic has been omitted above, the game uses the lower level NtCreateMutant via a manual syscall, for creating the mutant.

### Report Codes

While reversing the protection, I found out a common reporting function, which, when certain events occur, is used to send data to server. Example captured packet codes and their *inferred* meanings are as follows:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/27652091b6fa0692.png)

SendTelemetryReport packet capture. We can see it reports a lot of ordinary things to the server

```cpp
// Prot_SendTelemetryReport
void SendTelemetryReport(
    wchar_t *report_code,     // e.g. "PMP", "CCT", "NFS", "RAD"
    wchar_t *detail_1,        // process path, window title, etc.
    wchar_t *detail_2,        // secondary detail (class name, etc.)
    int      flags,           // report category bitmask
    bool     deduplicate      // skip if identical report already queued
)
{
    UpdateObfuscatedTimerState();

    if (!IsWithinActiveWindow())
    {
        // Build report string with XOR-decoded delimiters
        wchar_t report[1024];
        BuildReportString(report, report_code, detail_1, detail_2);

        // Deduplicate against global report queue
        if (deduplicate && IsAlreadyQueued(report))
            return;

        // Allocate and queue for server transmission
        ReportRecord *rec = Alloc(368);
        rec->content = report;
        rec->flags = flags;
        QueueForTransmission(rec);
    }
}

```

I instrumented the reporting path to observe report data in flight. The instrumentation details are intentionally omitted. Here is an output that consists of in-flight packets captured:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/056648ef9bffceb9.png)

SendTelemetryReport packet capture. We can see it reports a lot of ordinary things to the server

### PE Version Metadata Blacklist

The blacklist database for running processes is not hardcoded in the game binary. Instead, the server sends a dynamic set of XXH3-64 hashes which are loaded into an in-memory lookup table. The protection then enumerates running processes, reads their PE version information resource, hashes each metadata field individually, and checks each hash against the server-supplied set. The fields checked include, at minimum: FileDescription, CompanyName, ProductName, InternalName, and OriginalFilename. If any single fields hash is found in the servers table, the process is flagged. For IDA, detection happens if a running process, has a specific strings set in its version info, such as, file description, InternalName, or CompanyName field.

-   On top of IDA, processes such as EngHost.exe is also flagged, which belongs to WinDbg debugger, regardless of whether it's attached to game or not, just because it is running on your system, you get kicked from the game. Apparently, they didn't want even regular developers to be able to play their game.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a5287d97ff8512a2.png)

File details for original ida.exe, which contain identifiable information

```cpp
// Simplified pseudocode
void ProcessServerResponse(ServerMessage *msg)
{
    void *data = nullptr;
    size_t size = 0;

    // Field 6 supplies the early PMP fingerprint set.
    if (ExtractResponseField(msg, 6, &data, &size))
        PopulatePmpFingerprintSet(data, size);
}

void PopulatePmpFingerprintSet(void *data, size_t size)
{
    g_PmpFingerprintSet = CreateRBTree();

    auto hashes = static_cast<uint64_t *>(data);
    for (size_t i = 0; i < size / sizeof(uint64_t); ++i)
        RBTreeInsert(g_PmpFingerprintSet, hashes[i]);
}

```

When examining a process, the verifier calculates an XXH3-64 fingerprint over the UTF-16LE bytes of as many as twelve populated process-record fields and searches the field-6 tree for each result. Confirmed PE version-resource fields include:

-   CompanyName
-   ProductName
-   InternalName
-   OriginalFilename
-   FileDescription

Other checked fields include process-derived identifiers, including an IAT-derived value. A matching field causes the verifier to return 5. The calling process scanner compares the result with 5 and emits a PMP report with flags 0x1008000.

```cpp
// VerifyProcessRecord
int VerifyProcessRecord(const wchar_t *path, ProcessRecord *record)
{
    // The real verifier checks twelve fields in this path.
    const wchar_t *fields[] = {
        record->company_name,       
        record->file_description,   
        record->internal_name,      
        record->original_filename,  
        record->product_name,       
 
    };

    for (const wchar_t *field : fields)
    {
        if (!field)
            continue;

        uint64_t hash =
            XXH3_64(field, wcslen(field) * sizeof(wchar_t));

        if (RBTreeLookup(g_PmpFingerprintSet, hash))
            return 5;
    }

    // Other independent verification paths omitted.
    return 0;
}

```

And lastly, what happens in packet capture when it detects a blacklisted process:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8f77261fa1aafc30.png)

All analysis done on this game version. SHA256=B62B5EC1933B2D11A6B80941AE0D2B38C4A5AAEFDD880E487453D178081D7B44

We can observe that in r8 (3rd argument), the process name is concatenated with `|` to the blacklisted string that matched, in this case "Debug Engine Host Process".

### Conclusion

We now know why IDA fails to start while Forza Horizon 6 is running. The game's protection deliberately creates and retains ownership of the same named mutants used internally by IDA, causing affected IDA instances to wait indefinitely during startup.

We also know why starting IDA first doesn't solve the problem. The protection enumerates running processes and checks process metadata against a dynamically supplied set of fingerprints. In my testing, detecting IDA through this mechanism eventually led to the game's termination path.

What remains unclear to me is why such an intrusive design was considered necessary. There is no warning informing the user that an unsupported application has been detected, and the targeted application does not need to be attached to or otherwise interacting with the game.

I originally just wanted to relax and drive around Tokyo. Instead, I somehow spent the rest of the day reversing the game's protection. 😄

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/31ffc0e2fa3bb1fe.png)

All analysis done on this game version. SHA256=B62B5EC1933B2D11A6B80941AE0D2B38C4A5AAEFDD880E487453D178081D7B44

*All observations in this article were made on software running on my own system. This article documents observed behavior for technical analysis and commentary. It does not provide modified binaries, decryption keys, patches, bypass tools, or instructions for disabling the game's protections. Product names and trademarks belong to their respective owners. This article is not affiliated with or endorsed by Microsoft, Playground Games, or Hex-Rays.*
