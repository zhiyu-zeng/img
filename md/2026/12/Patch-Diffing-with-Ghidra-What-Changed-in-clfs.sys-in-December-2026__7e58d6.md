---
title: "Patch Diffing with Ghidra: What Changed in clfs.sys in December 2026"
source: https://reversea.me/index.php/patch-diffing-with-ghidra-what-changed-in-clfs-sys-in-december-2026/
source_host: reversea.me
clip_date: 2026-12-11T22:47:48+08:00
trace_id: 3085e8d6-6189-412e-b54b-34acaf2ee1c3
content_hash: 34c911ab1f4073585b0506f2768895f4d43f4b0809fadbe75049ca6416a8c525
status: synced
tags: []
series: null
feed_source: RME-DisCo·取证研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-817f-a9d0-ff8fb040a337
ioc:
  cves:
    - CVE-2026-128303
  cwes:
    - CWE-367
  hashes: []
  domains: []
  tools: []
  techniques: []
---

**TL;DR** Patch diffing compares a binary before and after a security update to find what the vendor fixed. In this post we go through the process with Ghidra and `ghidriff` on a real case: [CVE-2026-128303](https://nvd.nist.gov/vuln/detail/cve-2026-128303), the only Common Log File System (CLFS) vulnerability in Microsoft’s December 2026 Patch Tuesday. Microsoft describes it as a time-of-check time-of-use race condition and gives no further detail. The diff shows that the fix changes how the driver builds and opens the `.cnpf` patch files of CLFS logfile authentication: the path now comes from the container file that was actually opened, and a patch file that is itself a reparse point is rejected. That is the same code path abused by [SignDrop](https://github.com/MSNightmare/SignDrop), the CLFS zero-day published in November. We then tested the primitive behind SignDrop in a Windows 11 virtual machine before and after the update. Interested? Keep reading…

* * *

## What Patch Diffing Is and Why It Works

A security bulletin usually tells you the component, the impact, and a CWE, and little else. The fix itself is in the updated binary. If you obtain the binary before and after the update and compare them, the functions that changed tell you where to look for the vulnerable code. This is *patch diffing*, and it is a standard technique for vulnerability research, for writing detection rules, and for checking whether a fix really closes a known issue.

Two things make it practical on Windows:

-   Microsoft publishes debug symbols (PDB files) for most system binaries, so the decompiler shows real function names such as `CClfsAuthContainer::Create` instead of `FUN_14003e290`.
-   Each binary can be downloaded from the Microsoft symbol server if you know its timestamp and image size, and [Winbindex](https://winbindex.m417z.com/) keeps an index of those values for the files shipped in Windows updates.

The tool we use is [`ghidriff`](https://github.com/clearbluejar/ghidriff), a command-line diffing engine built on top of Ghidra. It imports both binaries, runs Ghidra’s analysis with symbols, matches functions between the two versions, and writes a Markdown report with the decompiled code of every added, deleted, and modified function. The same comparison can be done interactively with Ghidra’s Version Tracking, but a report that can be read and kept is easier to work with.

## Choosing a Target

The December 2026 Patch Tuesday fixed more than 1,300 vulnerabilities. For a first diff, a good target is a binary where only one CVE was fixed in the month, so that the changes are most likely related to it. CLFS met that condition: the only CLFS entry in the release is CVE-2026-128303, “Windows Common Log File System Driver Elevation of Privilege Vulnerability”. The [CVE record](https://www.cve.org/CVERecord?id=CVE-2026-128303) adds three facts:

-   CWE-367, time-of-check time-of-use (TOCTOU) race condition.
-   CVSS 7.0 (`AV:L/AC:H/PR:L/UI:N`), so a local attacker with a standard account.
-   Affected products: Windows 11 24H2, 25H2, and 26H2, fixed in build `10.0.26100.10248` (and its 26200 and 26300 equivalents).

There was another reason to look at CLFS. On November 10, 2026, a researcher published [SignDrop](https://github.com/MSNightmare/SignDrop), a working local privilege escalation exploit for `clfs.sys` with no CVE and no patch at the time. It abuses the `.cnpf` patch files that CLFS logfile authentication creates next to each log container. Microsoft’s December record does not mention SignDrop, so one of the questions for the diff was whether the fix touches that code.

## Getting the Binaries

Winbindex publishes, for each file, the list of updates that shipped it, with the PE timestamp and image size of each version. For `clfs.sys` on Windows 11:

| Update | Date | File version | SHA-256 (prefix) |
| --- | --- | --- | --- |
| KB5132061 | 2026-11-10 | 10.0.26100.9818 | `821c629190a7` |
| KB5132057 | 2026-11-19 | 10.0.26100.9818 | `821c629190a7` |
| KB5135566 | 2026-12-08 | 10.0.26100.10248 | `c2d3b3321fda` |

The late November update shipped the same file as the November Patch Tuesday, so the only change to compare is the December one. The symbol server URL is built from the timestamp (8 hexadecimal digits) followed by the image size (in hexadecimal):

```bash
https://msdl.microsoft.com/download/symbols/clfs.sys/F292AE738D000/clfs.sys     # 10.0.26100.9818
https://msdl.microsoft.com/download/symbols/clfs.sys/2C641F2F8E000/clfs.sys     # 10.0.26100.10248
```

Both downloads matched the SHA-256 values listed by Winbindex.

## Running the Diff

`ghidriff` needs a Ghidra installation and a Java runtime supported by it (yep, sorry for that). We used `ghidriff` 1.1.0 and Ghidra 12.1.4 with JDK 21 on macOS:

```bash
python3 -m venv .venv && .venv/bin/pip install ghidriff
export GHIDRA_INSTALL_DIR=~/ghidra_12.1.4_PUBLIC
.venv/bin/ghidriff bin/clfs.sys.9818 bin/clfs.sys.10248 -o diffs
```

By default, `ghidriff` downloads the PDB files from the Microsoft symbol server and uses the Version Tracking engine. The whole run, including the analysis of both binaries, took about four minutes. The summary:

|     | Functions |
| --- | --- |
| In the old binary (10.0.26100.9818) | 1,907 |
| In the new binary (10.0.26100.10248) | 1,919 |
| Matched pairs | 1,907 |
| Added | 11  |
| Deleted | 0   |
| Modified with code changes | 7   |
| Modified without code changes (references, addresses) | 17  |

The `ghidriff` report adds both binaries together and shows 3,826 functions in total, which can be confusing at first. Almost all matched pairs (1,893 of 1,907) came from symbol names, which is why public symbols matter so much. Another 12 were matched by identical instructions or bytes. `ghidriff` also runs Ghidra’s BSim correlator, which compares functions by features of their decompiled code, on whatever is still unmatched. Here it looked at about 250 functions on each side and accepted only one match, an exception handler inside `CClfsAuthContainer::Open`. The last pair was an implied match, discussed below. In a binary without symbols BSim would do much more of the work. Out of about 1,900 functions in each binary, only 18 need to be read: the 11 added and the 7 with code changes. The added ones are already informative:

-   `CClfsAuthContainer::CreatePatchFilePathFromContainerIdentity`
-   `CClfsContainer::OpenPatchFile`
-   `CClfsAuthContainer::CleanupPatchFileForRecovery`
-   `CClfsAuthContainer::RemoveContainerForRecovery`
-   `Feature_464976184__private_IsEnabledDeviceUsageNoInline` and its fallback
-   String helpers (`RtlUnicodeStringCopy` and two internal workers) and two compiler-generated cleanup blocks

There is also a new `CClfsAuthContainer::OpenInternal`, which holds the old body of `CClfsAuthContainer::Open` plus the new logic. `Open` is now a small wrapper around it.

The functional changes are in `CClfsAuthContainer` and `CClfsContainer`, the classes that implement logfile authentication and its `.cnpf` patch files, and in `CClfsBaseFilePersisted::LoadContainerQ`, which loads the containers of a log. Four of the seven functions with code changes matter: `CClfsAuthContainer::Create`, `CClfsAuthContainer::Open`, `CClfsContainer::Open`, and `LoadContainerQ`. The other three are a string helper (`RtlUnicodeStringCat`), the exception handler inside `Open`, and `RecoverContainer`, which is a wrong match.

One warning before reading the report. `ghidriff` did not list `OpenInternal` as added. It matched it to the old `CClfsAuthContainer::RecoverContainer` with a similarity of 11% and reported `RecoverContainer` as modified. The match did not come from comparing the code of the two functions. It is an implied match, deduced from the calls between functions that were already matched. That match is wrong: the two versions of `RecoverContainer` are identical apart from a tracing GUID, and `OpenInternal` corresponds to the old `Open`. When a function is split or moved, automatic matching can pair the wrong functions, so low-similarity matches should always be checked by hand.

## Change 1: Where the Patch File Path Comes From

Each authenticated container has a companion patch file whose name is the container path plus `.cnpf`. Before the update, `CClfsAuthContainer::Create` and `CClfsAuthContainer::Open` built that name from the container path received as a parameter, which is the path stored in the log:

```
// 10.0.26100.9818, CClfsAuthContainer::CreatePatchFilePath (unchanged in the update)
lVar3 = RtlUnicodeStringCat(param_2, param_1);                  // container path
lVar3 = RtlUnicodeStringCatString(param_2, L".cnpf");
```

After the update, both functions call the new `CreatePatchFilePathFromContainerIdentity` instead (when the feature flag discussed below is enabled). It takes the `FILE_OBJECT` of the container that was just opened, asks the object manager for its name, and only then appends `.cnpf`:

```
// 10.0.26100.10248, CClfsAuthContainer::CreatePatchFilePathFromContainerIdentity
p_Var2 = ExAllocatePool2(0x100, uVar3, 'fflC');
lVar1  = ObQueryNameString(param_1 /* container FILE_OBJECT */, p_Var2, uVar3, &local_res8);
...
lVar1  = RtlUnicodeStringCopy(&local_30, p_Var2);
lVar1  = CreatePatchFilePath(&local_30, param_2);               // name + ".cnpf"
```

`ObQueryNameString` returns the name of the file that was actually opened, after every symbolic link and mount point on the way has been resolved (something like `\Device\HarddiskVolume3\...\container`). The old code trusted the path string. The new code trusts the file it ended up with. If the path string and the real file can differ, for example because an object manager symbolic link in the path points somewhere else, or because that link changes between two operations, the old code could check one location and create the patch file in another. That is a classic time-of-check time-of-use pattern, which matches the CWE in the CVE record.

## Change 2: A Patch File Cannot Be a Reparse Point

The second change is in `CClfsContainer::Open`, the function that opens both containers and patch files with `IoCreateFileEx`. The new `CClfsContainer::OpenPatchFile` is a wrapper that sets bit `0x1000000` in a flags field of the container object, calls `Open`, and clears the bit afterwards. `Open` uses that bit in two places.

First, the `CreateOptions` argument. Reading the disassembly around the call (the decompiler only shows the first four arguments), the old version always passed `0x800e`:

```css
; 10.0.26100.9818
mov  dword ptr [rsp + 0x40], 0x800e        ; CreateOptions
call qword ptr [IoCreateFileEx]

; 10.0.26100.10248
mov  ecx, 0x800e
; (the next three instructions only run if Feature_464976184 is enabled)
test dword ptr [rdi + 0x4c], 0x1000000     ; opening a patch file?
mov  eax, 0x20804e
cmovne ecx, eax
mov  dword ptr [rsp + 0x40], ecx           ; CreateOptions
call qword ptr [IoCreateFileEx]
```

`0x800e` is `FILE_WRITE_THROUGH | FILE_SEQUENTIAL_ONLY | FILE_NO_INTERMEDIATE_BUFFERING | FILE_NO_COMPRESSION`. The patched value adds `FILE_NON_DIRECTORY_FILE` (`0x40`) and `FILE_OPEN_REPARSE_POINT` (`0x200000`). With the second flag, if the patch file itself is a reparse point (a junction or a symbolic link), the driver opens the reparse point instead of following it. Reparse points in the directories along the path are still followed, and object manager symbolic links are not reparse points at all. Those cases are what Change 1 addresses.

Second, after a successful open, the driver queries `FileBasicInformation` and rejects the file if it carries `FILE_ATTRIBUTE_REPARSE_POINT`:

```java
// 10.0.26100.10248, CClfsContainer::Open
if (Feature_464976184 enabled && (this->flags & 0x1000000)) {
    lVar2 = QueryInformation(this, &iosb, &basicInfo, 0x28, 4 /* FileBasicInformation */);
    if (lVar2 < 0) goto fail;
    if (basicInfo.FileAttributes & 0x400 /* FILE_ATTRIBUTE_REPARSE_POINT */) {
        lVar2 = 0xC000050B;              // STATUS_REPARSE_POINT_ENCOUNTERED
        goto fail;
    }
}
```

With the feature flag enabled, the two changes mean that an existing patch file must be a regular file when CLFS opens it. It cannot be a directory, and it cannot itself be a link that sends the driver somewhere else. Creating a missing patch file goes through a different function, which we come back to below.

## Change 3: A Recovery Path for Invalid Patch Files

The rest of the new code handles patch files that cannot be validated. In the new `OpenInternal`, if the patch file turns out to be invalid (status `STATUS_END_OF_FILE` or `STATUS_LOG_METADATA_CORRUPT`) while the log is being loaded, the driver checks the caller’s access to it with `CheckSecureAccess`, discards it in `CleanupPatchFileForRecovery`, and returns a new “recovered” result. When `CClfsBaseFilePersisted::LoadContainerQ` receives that result, it calls the new `RemoveContainerForRecovery` and continues through the path that creates the container again. Our reading is that this keeps a log usable when its patch file is empty or corrupt. Judging by the status codes, a patch file rejected as a reparse point does not take this path. We did not test this behavior.

## The Feature Flag

Every new branch is guarded by a call to `Feature_464976184__private_IsEnabledDeviceUsageNoInline`. This is a Windows Implementation Library (WIL) feature flag, the mechanism Microsoft uses to ship code that can be enabled or disabled per device and rolled back without a new binary. When the flag is off, the driver runs the old code paths: the patch file path is built from the string, and the patch file is opened with `0x800e`. The feature descriptor in the binary (feature ID 65188696) marks it as enabled by default, and on our patched test machine the cached state of the flag in kernel memory had the enabled bit set. Microsoft can still turn it off on a given device through its feature configuration, so it is worth checking on the machines you care about.

## Does This Fix SignDrop?

The [SignDrop write-up](https://github.com/MSNightmare/SignDrop) describes the bug like this:

-   A user can create a log and associate a second container with it, at a path of their choice.
-   When a log is opened, CLFS also opens the associated container, and if the container is empty it creates the `.cnpf` patch file, with the DACL of the original file.
-   Opening a log requires no special flags. By redirecting paths with object manager symbolic links, the exploit makes Microsoft Defender (running as SYSTEM) open the prepared log, so the patch file is created as SYSTEM at a location the user does not control.

The December changes act on that step. The patch file path is no longer taken from the path stored in the log but from the container that was really opened, and a patch file that is itself a reparse point is rejected. This is consistent with a fix for SignDrop, or for a closely related variant of it.

There are also reasons to be careful:

-   Microsoft’s record does not mention SignDrop and credits nobody, and the December release notes do not list CVE-2026-128303 among the publicly disclosed vulnerabilities. Microsoft usually marks a vulnerability that way when exploit code is already public.
-   SignDrop was tested on a Windows Server 2025 build, and Microsoft documents CLFS logfile authentication for Windows 11 26H1 as well. The CVE record only lists Windows 11 24H2, 25H2, and 26H2, and Winbindex shows that `clfs.sys` for 26H1 did not change in December.
-   `CClfsContainer::Create`, which creates the patch file when it does not exist, did not change. The new path is built from the resolved name of the container, but we have not checked whether the location where the file is finally created can still be redirected between the two operations.

So the diff tells us what Microsoft changed and that it targets the `.cnpf` creation path that SignDrop abuses. To find out whether that is enough to stop the primitive, we tested it.

## Testing It in a Virtual Machine

We used Windows 11 Pro 25H2, build 26200.8037 with `clfs.sys` 10.0.26100.7920, in a QEMU/KVM virtual machine with a standard user account and Microsoft Defender enabled. That driver is older than the November one we diffed (10.0.26100.9818), because it is the version in the installation image we had.

### First Obstacle: Logfile Authentication Was Off

On a clean install the registry value `HKLM\SYSTEM\CurrentControlSet\Services\CLFS\Authentication\Mode` was 3, which means that logfile authentication is disabled and CLFS does not create patch files. SignDrop checks for this: if no `.cnpf` file appears after it adds the container, it prints “This machine is not vulnerable.” and exits.

The reason is in `ClfsRegistryInitialize`. It calls `ClfsRegistryIsAuthenticationSupported`, which returns true only when another WIL feature flag, `Feature_CLFS_Signing` (feature ID 41184950), is enabled and the system is not running WinPE. When it returns false, the driver writes 3 to `Mode`. That flag is disabled by default in the November and December drivers and in the one we started with. Enabling it with ViVeTool or setting the authentication policy in the registry did not change anything, and `Mode` went back to 3 after every reboot.

In other words, on a machine where Microsoft has not turned on `Feature_CLFS_Signing`, SignDrop stops at that check, with or without the December update.

To test the fix we turned the feature on by hand. QEMU has a built-in GDB server, which lets us read and write the guest’s kernel memory from the host. We located `clfs.sys` in memory, checked that the bytes of `ClfsRegistryIsAuthenticationSupported` matched the binary, set the enabled bit in the cached state of `Feature_CLFS_Signing`, and then set `Mode` to 1 (learning mode). The driver reads `Mode` again every time a log is created or opened, so from that point on it used authentication. Creating a test log produced a `.cnpf` file next to the log and another next to its container. The change only lives in memory, and we saw Windows refresh the flag back to disabled at least once, so we applied it again before each test.

### SignDrop and Defender

SignDrop needs Defender, because it makes Defender open the prepared log as SYSTEM. We ran the published binary as the standard user on the unpatched driver. Defender stopped it about 30 seconds after launch, before it created any file in the target folder, with two behavior detections: `Behavior:Win32/SignDrop.Z!MTB` and `Behavior:Win32/Bluehammzer.Z!MTB`. A folder exclusion for the exploit did not prevent the detection.

### Testing the Primitive Without Defender

To test the driver rather than Defender, we wrote a small harness with the same steps as SignDrop for the part that involves CLFS:

1.  As the standard user, create a log in a temporary folder.
2.  Create two object manager symbolic links in `\BaseNamedObjects\Restricted`, one for the container and one for its `.cnpf` file, both pointing to the temporary folder.
3.  Add the container to the log through the first link. With authentication on, CLFS creates the `.cnpf` file in the temporary folder.
4.  Point the `.cnpf` link at a file in `C:\Windows\System32` instead.
5.  Open the log from a process running as SYSTEM (a scheduled task), which is the role Defender plays in SignDrop.

Defender flagged this harness as SignDrop too, so for this part we disabled its services in the offline registry of the virtual machine. Then we installed the December update. Windows Update offered KB5143579, an out-of-band cumulative update released on December 10 that includes the December security fixes. It installs the same `clfs.sys` we diffed, 10.0.26100.10248, with the same SHA-256. These are the results:

| Build | `clfs.sys` | `Feature_464976184` | File in `System32` after step 5 |
| --- | --- | --- | --- |
| 26200.8037 | 10.0.26100.7920 | not present | Created, owner SYSTEM, standard user has full control |
| 26200.10251 | 10.0.26100.10248 | enabled | Not created |
| 26200.10251 | 10.0.26100.10248 | disabled by hand | Created, owner SYSTEM, standard user has full control |

Before the update, the SYSTEM process creates a file in `System32` that the standard user can then write, which is the primitive SignDrop turns into code execution as SYSTEM. After the update, the SYSTEM process opens the log successfully but no file is created there. When we cleared the enabled bit of `Feature_464976184` in memory on the patched system, the file was created again. The last two rows run the same driver on the same system and differ only in that flag, so the behavior change comes from the code behind it. They do not tell us which of the changes behind the flag is the one that matters.

This result has limits. We tested one release of Windows 11 (25H2), before and after the update, with logfile authentication forced on through kernel memory. We ran the published SignDrop binary only on the unpatched driver, where Defender blocked it, and not against the patched one. We also did not test variants of the attack that race the creation of the patch file or use a reparse point instead of an object manager link.

## Takeaways

-   **Pick a binary with a single CVE in the month.** With CLFS in December 2026 there was only one candidate, so the functional changes were most likely related to it.
-   **Use public symbols.** 1,893 of the 1,907 matched pairs came from symbol names, and names like `CreatePatchFilePathFromContainerIdentity` explain the fix before reading any code.
-   **Read the added functions first.** Here they described the fix almost on their own.
-   **Check low-similarity matches.** The 11% match between `RecoverContainer` and `OpenInternal` was an implied match made by the tool from the call graph, not a change in the code.
-   **Go down to the disassembly when the decompiler hides arguments.** The key change (`0x800e` to `0x20804e` in `CreateOptions`) was not visible in the decompiled call to `IoCreateFileEx`.
-   **Look for feature flags.** A fix guarded by a WIL feature flag is only active when the flag is enabled, which matters for anyone assessing exposure.
-   **Separate what the diff shows from what it does not.** The diff shows what changed. Whether the change closes a given exploit has to be tested.
-   **Check whether the vulnerable feature is on at all.** Here a second feature flag decides whether CLFS uses patch files, and with it off the exploit does not work on either version.

* * *

*And that’s all, folks! If you want to reproduce the diff, everything you need is in the commands above: two binaries from the Microsoft symbol server, Ghidra, and `ghidriff`. If you repeat the test on other builds or find a variant that gets past the fix, we would like to hear about it, so [reach out to us](mailto:reverseame@unizar.es). Thanks for reading, and stay secure!*

* * *

## Declaration of Generative AI Technologies in the Writing Process

During the preparation of this post, the author used Claude (Claude Opus 5.5 model) to select the target, download the binaries, run the diff, analyze the decompiled code, set up and run the tests in the virtual machine, and improve readability and language. After using this tool, the author reviewed and edited the content as necessary and takes full responsibility for the content of this publication.
