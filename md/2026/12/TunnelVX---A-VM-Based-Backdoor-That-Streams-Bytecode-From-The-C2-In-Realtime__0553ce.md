---
title: TunnelVX - A VM-Based Backdoor That Streams Bytecode From The C2 In Realtime
source: https://malwaretech.com/2026/12/tunnelvx-when-malware-brings-its-own-programming-language.html
source_host: malwaretech.com
clip_date: 2026-12-16T08:40:41+08:00
trace_id: a91aa8a5-b981-4645-aa07-09f01a6c26e3
content_hash: 8f3512e4bfb2d96c9e2ff7e3c614d24da649686ceaa6a3350a06a85abff2475f
status: synced
tags: []
series: null
feed_source: MalwareTech
ai_summary: null
ai_summary_style: null
images_status:
  total: 27
  succeeded: 0
  failed_urls:
    - /images/tunnelvx-part-1/ftkcore_website.png
    - /images/tunnelvx-part-1/ftkcore_bing_ai.png
    - /images/tunnelvx-part-1/software_files.png
    - /images/tunnelvx-part-1/lnk_shortcut.png
    - /images/tunnelvx-part-1/lnk_target.png
    - /images/tunnelvx-part-1/backdoor_installer.png
    - /images/tunnelvx-part-1/create_install_dir.png
    - /images/tunnelvx-part-1/hardcoded_file_list.png
    - /images/tunnelvx-part-1/copy_files.png
    - /images/tunnelvx-part-1/create_task.png
    - /images/tunnelvx-part-1/backdoor_launcher.png
    - /images/tunnelvx-part-1/dns_over_https_response.png
    - /images/tunnelvx-part-1/first_module.png
    - /images/tunnelvx-part-1/x86_64_machine_code.png
    - /images/tunnelvx-part-1/vm_switch_statement.png
    - /images/tunnelvx-part-1/instruction_encoding.png
    - /images/tunnelvx-part-1/first_module_decoded_hex.png
    - /images/tunnelvx-part-1/first_module_decoded_data.png
    - /images/tunnelvx-part-1/call_tracing.png
    - /images/tunnelvx-part-1/agent_id_module.png
    - /images/tunnelvx-part-1/relay_module_main_part_1.png
    - /images/tunnelvx-part-1/relay_module_main_part_3.png
    - /images/tunnelvx-part-1/relay_module_main_part_4.png
    - /images/tunnelvx-part-1/data_module.png
    - /images/tunnelvx-part-1/file_list_module_typo.png
    - /images/tunnelvx-part-1/file_list_module_fixed.png
    - /images/tunnelvx-part-1/cmdkey_module.png
notion_page_id: 43875244-d011-818b-bd72-d9e766cd71e2
ioc:
  cves: []
  cwes: []
  hashes:
    - c80407ee63235745f6effe17787229e8211a70f6
    - ca2579b6e9cf5e607383c3d5d91b8a284c144ee3
    - cf90d5bc68d0ef6e0472f3da11539474b30f4617
    - edd98734d71fab6f786b7256ac6c1a3966472bc8
  domains:
    - best-health-leads.com
    - businessinvoicemaker.com
    - ftkcore.com
    - hawaiihealthspaking.com
    - healthlymag.com
    - healthtechfestival.com
    - purehealthodessa.com
  tools: []
  techniques: []
---

## Executive Summary

-   TunnelVX, previously VZLoader, is a highly-sophisticated modular loader. It’s distributed by a fake website hosting a trojanized version of FTK Imager, which is popular forensic imagining tool.
-   The code implements its own bytecode-based intermediate programming language, which is executed by a custom virtual machine embedded inside the malware.
-   The embedded virtual machine streams bytecode from the C2 over WebSocket, enabling the threat actor to essentially re-program the malware on the victim’s system in realtime.
-   Every module is compiled to the malware’s custom bytecode format and run in memory, complicating both detection and reverse engineering.
-   The malware resolves its true command-and-control domain at runtime via DNS over HTTPs, hampering detection by DNS filtering or static rules.

## A Malicious Site Serving A Trojanized Forensic Tool

![⚠️ 图片托管失败](/images/tunnelvx-part-1/ftkcore_website.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/ftkcore_website.png)

Recently, I encountered the website `ftkcore[.]com` which claims to enable users to download an official version of FTK Imager 8.3.0 for free. FTK Imager is a popular forensic tool used in digital forensics and incident response (DFIR). The software file are almost identical to the legitimate version, except for one DLL, `libbfio.dll`, which has been substituted with a backdoored version.

What isn’t clear is how the attackers are actually driving traffic to their fake website. It’s not uncommon for a threat actor to host backdoored software on look-alike websites, then funnel victims to it via SEO poisoning or malvertising; however, I couldn’t find evidence for either.

Google’s [Ad Transparency Center](https://adstransparency.google.com/?region=anywhere) does not indicate that any ads have ever been purchased to point to `ftkcore[.]com`. Similarly, although limited only to ads displaying within the EU or EEA, Microsoft’s [Ad library](https://malwaretech.com/2026/12/adlibrary.ads.microsoft.com) also surfaced zero hits.

Interestingly, despite the website seemingly having no backlinks, nor any Google/Bing listed sites referencing it, the page does rank quite highly on Bing. It’s the 3rd result for the search query `download FTK Imager`.

Additionally, given the same query, Bing’s ‘AI Search’ feature cited `ftkcore[.]com` as an”Alternative **Verified** Download Mirror”.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/ftkcore_bing_ai.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/ftkcore_bing_ai.png)  
*Bing’s AI Search implying that the malicious website had, in some way, been verified.*

According to WHOIS records, the domain was registered on May 18, 2026.

## The Backdoored Archive Reveals An OPSEC Errors

The download link on `ftkcore[.].com/download` alternates between serving two files:

1.  FTK_Imager\_(x64).zip - the threat actor’s backdoored version of FTK Imager.
2.  FTK_Imager\_\_ *x64*.zip - the real, legitimate FTK Imager installer.

It was not clear criteria decides whether a visitor gets served the real or backdoored version of the installer. Visiting the same page, from the same IP address, via the same browsers, would sometimes give one version and sometimes the other. There was no discernible pattern that I could identify.

When the backdoored version is received, the zip contains an ISO file with the pre-extracted software located inside a directory named `FTK Imager`. The real version, on the other hand, contains a digitally signed self-extracting installer named `Exterro_FTK_Imager_(x64).exe` and a single directory named `ISSetupPrerequisites`.

All the files within the `FTK Imager` directory match the real installation, with exception on `libbfio.dll`, which has been modified. The DLL is not digitally signed in either the backdoored or the real installation of FTK Imager.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/software_files.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/software_files.png)  
*A screenshot from the `FTK Imager` subdirectory, containing the software files and backdoored DLL.*

The backdoored version of FTK Imager runs from wherever the ISO is extracted to, whereas with the legitimate version’s self-extracting installer extracts the files to `C:\Program Files\AccessData\FTK Imager`.

In building the backdoored archive, the threat actor made an OPSEC error, revealing additional information about them and their malware.

To make it easier to find and run `FTK Imager.exe`, the threat actor opted to nest the software’s filesystem inside the subdirectory named `FTK Imager`, then create an LNK shortcut to `FTK Imager.exe` in the root directory. The shortcut was intended to run `<Extract Directory>\FTK Imager\FTK Imager.exe`, however this can’t work.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/lnk_shortcut.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/lnk_shortcut.png)  
*The root directory of the ISO containing both the subdirectory with the FTK Imager software files and the LNK shortcut.*

Windows shortcuts cannot have relative paths, they can only contain fully qualified directories or file names. So when the threat actor attempted to create a relative shortcut, it instead embedded the absolute filepath and start path from their own system. This reveals the threat actor’s system username, the malware’s internal file name, and the original directory structure.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/lnk_target.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/lnk_target.png)  
*The shortcut file’s properties page, showing both the ‘Target’ and ‘Start in’ field from the attacker’s system.*

The full target path is: `"C:\Users\Admin\Desktop\Projects\PipeC2\PipeC2\delivery\output\ftk\FTK Imager\FTK Imager.exe"` The full start in path: `"C:\Users\Ornn\Desktop\Projects\PipeC2\PipeC2\delivery\output\ftk\FTK Imager"`

This suggests that the attacker’s system username is `Ornn`, though the target path has the username `Admin` (which is likely from the virtual machine they tested the malware in).

The malware’s internal name appears to be `PipeC2`. C2 is short for command-and-control, and “C2 Framework” is an industry term used to describe the entire system for controlling infected machines (both the implant and the C2 server). However, among threat actors, the `<name>C2` naming convention is much less common.

A newer version of the malware downloaded more recently had a different non-functional path `"C:\Users\Ornn\Desktop\series_1\ftk_2\FTK Imager"` instead.

Despite the shortcut blunder, the malware is still fully functional. However, the target has to go into the subdirectory and run `FTK Imager.exe` manually.

## Analyzing The Backdoored Libbfio.dll

The threat actor has abused the fact that `libbfio.dll` is open source by taking the real code, embedding their malicious code inside, but otherwise leaving all the original functionality intact. This means that FTK Imager, which depends on `libbfio.dll`, will still run without issue.

There’s also a lot of evidence to suggest backdoor is still in development, as older samples had minimal code obfuscation, whereas later version added more and more obfuscation. The most recent versions of the malware obfuscation not only the backdoor’s code, but the entire libbfio DLL, including the legitimate functionality.

Both `FTK Imager.exe` and `adencrypt_gui.exe` have a dependency (static import) named `adshared.dll`, which in turn depends on `libbfio.dll`. This means that whenever either executable is launched, the backdoored `libbfio.dll` will be loaded by the Windows loader during dependency initialization. The technique of replacing dependencies with backdoored ones is a variant of ‘sideloading’ know as [DLL substitution](https://attack.mitre.org/techniques/T1574/001/).

## A Crafty Installation Process

The malware’s main function is embedded inside the DLL’s dispatcher. Whenever an executable in run, the Windows loader iterates through each DLL listed in the import table, loads it, then calls `DLL_PROCESS_ATTACH`, followed by `DLL_THREAD_ATTACH`. The backdoor checks which specific event was called, and if it was `DLL_PROCESS_ATTACH`, it launches its own initialization routine.

The malware’s code performs some additional checks to decide whether to launch its install function, run the main backdoor code, or do nothing at all.

The backdoor checks if the DLL is loaded inside `FTK Imager.exe` and that FTK Imager’s parent process is `explorer.exe`, which means the user has run FTK Imager via Windows Explorer (the most likely way they’d launch the application). In this case, the backdoor begins its installation routine.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/backdoor_installer.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/backdoor_installer.png)  
*The backdoor checking if it’s being run in the correct context before launching the installation thread.*

Verifying that the executable’s parent process is `explorer.exe` is likely intended to avoid the backdoor running in analysis environments, where `FTK Imager.exe` might be launched by a sandbox process or a debugger.

If any of the checks fail, the backdoor’s main function exits without doing anything, but the DLL still loads successfully. This means that FTK Imager will always run successfully regardless, regardless of the backdoor’s behavior.

On the other hand, if all checks pass, the backdoor launches its installation function via `CreateThread()`.

The install routine creates a nested subdirectory under `C:\ProgramData`. The `ProgramData` directory is hidden by default and is typically used by software to store system-wide configuration data. Despite this, standard users can create sub-folders within the directory.

The full path the backdoor creates is `C:\ProgramData\AccessData\FTK Imager\ADEncryptService`. The `C:\ProgramData\AccessData` parent directory appears to be used by legitimate software belonging to Exterro (the company who makes FTK Imager), but FTK Imager itself doesn’t seem to use that path.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/create_install_dir.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/create_install_dir.png)  
*The code responsible for creating the nested subdirectories.*

Next, the backdoor essentially splits off part of FTK Imager’s filesystem to maintain its sideloading capabilities. The code copies `adencrypt_gui.exe`, along with all of its dependencies, to the newly created subdirectory.

This is done via iterating through a list of hardcoded file names and copying each one.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/hardcoded_file_list.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/hardcoded_file_list.png)  
*The hardcoded list of files to copy.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/copy_files.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/copy_files.png)  
*The code for copying the dependencies to the installation directory.*

Since both `FTK Imager.exe` and `adencrypt_gui.exe` load the backdoored DLL, it can be executed by running either. Rather than copying the full FTK Imager installation, which is close to 450 MB, the installer duplicates only `adencrypt_gui.exe` and its dependencies, which requires about 50 MB of disk space.

For persistence, the backdoor opens an instance of the Task Scheduler COM class (`CLSID_TaskScheduler`) and uses `ITaskService` to communicate with the Windows Task Scheduler Service.

A scheduled Task named `ADEncryptService` is created in the root task directory, then a trigger is added to run `C:\ProgramData\AccessData\FTK Imager\ADEncryptService\adencrypt_gui.exe --update` when the user logs on.

The scheduled task is set to execute with the highest privilege level available to the current user (`TASK_RUNLEVEL_HIGHEST`). Since `FTK Imager.exe` requires User Account Control (UAC) elevation to run, this should result in the malware’s persistence mechanism always granting it elevated administrator privileges.

Lastly, the backdoor waits 30 seconds and then uses `IRegisteredTask::Run` to manually invoke the scheduled task, launching the backdoor from its new install directory.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/create_task.png) *The code for setting the scheduled task, waiting 30 seconds, then launching the task manually.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/create_task.png)

Once the backdoor is run from the new location, the actual backdoor functionality can run.

## Starting The Main TunnelVX Code

Inside the same function that kicks off the installation process is a second round of checks, which decides whether to launch the actual backdoor. The code is designed only to be run after the `adencrypt_gui.exe` has been broken off from the main FTK Imager download folder, preventing it from running inside the interactive process.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/backdoor_launcher.png) *The checks which decide whether or not to run the main backdoor thread.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/backdoor_launcher.png)

The backdoor’s main routine will only start if the parent process is `svchost.exe`, the current process is `adencrypt_gui.exe`, and the commandline arguments contain the string `--update`. These checks ensure the backdoor only runs when launched from the scheduled task, and not if the user manually runs `adencrypt_gui.exe`, since the `--update` flag is not part of FTK Imager’s behavior.

If all checks pass, the backdoor stores the current thread ID into a global variable, launches a new thread to run its own code, then the new thread reads the previous thread ID from the global variable and suspends it.

This behavior is designed to suppress the GUI of `adencrypt_gui.exe`.

During an exe’s startup process, which the Windows loader creates a single thread that is uses to load and initialize every imported DLL, the calls the application’s entrypoint. By creating a new thread and then suspending the calling thread, the backdoor freezes the threat responsible for starting `adencrypt_gui.exe`, preventing it from fully initializing.

The backdoor can now use `adencrypt_gui.exe` in a zombie state, without worrying about it spawning a random UI and alerting the user.

## Evading DNS Blocklists With Runtime Command-and-control Server Resolution

Rather than using a static primary command-and-control (C2) domain, TunnelVX uses a multistep bootstrapping process. Inside the malware is a hardcoded domain (`healthspendnews.com`) which isn’t used directly. Instead, the domain has a DNS TXT record containing the real C2 hostname.

To avoid DNS filtering, the backdoor retrieves this TXT record using DNS over HTTPs (DoH), via Cloudflare’s DoH server. While regular DNS is unencrypted, thus easy to monitor or block; DoH traffic can be challenging since lookups are done via regular encrypted HTTPS requests.

The threat actor had chosen to use `cloudflare-dns.com`, rather than Cloudflare’s static `1.1.1.1` resolver, which may add extra complexity due to the domain not being guaranteed to have a static IP address.

The malicious code uses the WinHTTP API to send a GET request to `https://cloudflare-dns.com/dns-query?name=healthspendnews.com&type=TXT`, then parses the JSON response to extract the real C2 domain.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/dns_over_https_response.png) *An example DNS over HTTPs lookup using the TunnelVX bootstrap domain.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/dns_over_https_response.png)

At the time of writing this (2026-08-12), the retrieved C2 domain was `HawaiiHealthSpaKing[.]com`. However, the threat actor tends to rotate domains frequently.

Each sample I’ve discovered contains a separate pair of domains. A unique bootstrap domain, and a main C2 domain which rotates from time to time. Of the 4 bootstrap domains I’ve tracked, there is no overlap between the main C2 domains. Each boostrap domain rotates through a distinct set of secondary domains.

Once to main C2 domain has been retrieved, the malware builds the full C2 URL by prepending the secure websocket prefix, as well as a hardcoded URI embedded in the payload.

The full C2 domain for this variant is `wss://HawaiiHealthSpaKing[.]com/api/streams/v1/data`

To connect to the WebSocket server, TunnelVX uses the standard WinHTTP connection flow:

-   `WinHTTPOpen`
-   `WinHTTPConnect`
-   `WinHTTPOpenRequest`
-   `WinHTTPSendRequest`
-   `WinHttpReceiveResponse`

Once the HTTPS connection has been established, it’s upgraded to a WebSocket connection via `WinHttpWebSocketCompleteUpgrade`, then `WinHttpWebSocketSend` and `WinHttpWebSocketReceive` can be used to stream data.

Since the malware uses Cloudflare’s DNS over HTTPS server for TXT record looups, and the WebSocket server is also proxied through cloudflare, the infected system will only observe communication between `adencrypt_gui.exe` and Cloudflare’s IP space.

## The Most Unusual Module Format I’ve Ever Seen

I wasn’t really sure what to expect with a WebSocket based C2 connection. Most malware simply downloads and runs payloads, so a realtime streaming connection is typically unnecessary. Even the malware I’ve seen that does use WebSocket, it still mostly sends static payloads, and/or performs reverse-shell like functionality.

One risk of using streaming connections is process and network monitoring. If the malware checks into an HTTP-based C2 every 5 minutes, and that request only lasts for a couple of milliseconds, someone is very unlikely to notice it unless they’re checking logs. Whereas persistent connections show up in all kinds of monitoring tools, even things as simple as netstat and Process hacker.

The second I started analyzing the protocol, it was clear this was not your average malware command-and-control channel. I started off by emulating a request, grabbing a couple of downloaded modules, then attempting to reverse engineer them. At which point, I ran into my first problem.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/first_module.png) *A snippet of the first payload as displayed by a hex editor.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/first_module.png)

Normally, I’d be expecting the C2 to send some x86_64 shellcode, a portable executable (PE) file, or some encrypted data. This appeared to be none of those. You can clearly see the names of Windows API (WinAPI) functions, such as GetCommandLineA, as well as DLL names like kernel32.dll, but no code.

Having spent a significant portion of my career reverse engineering, I can identify different types of coding language purely by their hex codes. And If you spend enough time on the computer, you start being able to decode machine code instructions in your head (yes, I need to touch grass, but LA has very little).

In this case, the data is also extremely sparse. Outside the strings section, There’s huge blocks of zeros and most of the values are low digit integers from 0x01 to 0x0F.

Now, let’s compare that to x86_64 machine code.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/x86_64_machine_code.png) *A snippet of x86_64 machine code.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/x86_64_machine_code.png)

As you can see the code has much higher entropy. The data in not only denser, but there’s higher variations in values from byte to byte. This is typically what you’d expect with shellcode, or EXE/DLL files. Whereas our module is neither.

The code is not encrypted either, because not only can we can see the plaintext strings, encrypted data is even higher entropy than machine code. So then, what is this?

A deeper dive into the backdoor’s code gave me my answer. One that’s both an “oh no” and an “oh cool” at the same time.

## Bring Your Own Execution Environment

After tracing my way back to the code that handles the C2 data, I came across a large switch statement implementing 26 different case branches.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/vm_switch_statement.png) *The start of the switch statement used for parsing the module code*.

![⚠️ 图片托管失败](/images/tunnelvx-part-1/vm_switch_statement.png)

That’s when I realized what’s happening.

The malware implements a custom Virtual Machine (VM). The module **is** code, it just wasn’t code written in any language I was familiar with. In fact, it appears to be an entirely novel bytecode-based instruction set.

The code is split up into instructions, similar to a rudimentary assembly-like language. The first byte of the instruction (the opcode) tells the VM which operation to perform. The rest of the instruction contains data specifying the specifics. `case 0` reads data from the module’s data section, `case 1` moves data from 1 VM register to another, and `case 3` allocates memory. Figuring out what all 26 case statements do will enable me to write a disassembler to decode the module’s code.

You can think of this behavior as similar to how the Java Virtual Machine (JVM) works. Java code is compiled to bytecode, but the bytecode is not x86_64 (or native to whichever system it’s running on). It’s custom instruction set that the CPU doesn’t understand and therefore can’t run. Instead, the JVM executes the bytecode directly, essentially acting as a translation layer between the bytecode and the system’s native machine code language.

In this case the VM is built into the backdoored DLL. The DLL has the ability to execute custom bytecode streamed straight from the attacker’s WebSocket server, without having saving it to disk.

This model has a couple of benefits over traditional modular loaders, which simply just download regular code and run it in memory:

1.  The backdoor doesn’t need to allocate any executable memory to run the code it downloads, since the VM is just interpreting data.
2.  The downloaded bytecode is relative low-entropy, making it look less like executable code or encrypted data to security tools that scan process memory.
3.  Understanding the behavior of the modules requires reverse engineering a custom instruction set, which significantly complicates analysis.

The “oh no” is number 3, and the “hell yeah” is the fact that this is way more interesting than any malware I’ve seen in over a decade.

## Documenting the Backdoor’s Custom Virtual Machine

### The Instruction Encoding

The length of each VM instruction is a minimum of 17 bytes, which explains the low entropy. The developers have avoided encoded multiple operands per byte, likely for simplicity. This means that each part of the instruction is a minimum of 1 byte (opcodes, registers, indexes, etc).

The full instruction format in documented below:

```cpp
struct VM_INSTRUCTION
{
    uint8_t  opcode;         // 0x00
    uint16_t index_0;        // 0x01
    uint16_t index_1;        // 0x03
    uint32_t int_0;          // 0x05
    uint32_t int_1;          // 0x09
    uint32_t args_count;     // 0x0D
    uint16_t extra_args[];   // 0x11
};

```

| Offset | Name | Size | Description |
| --- | --- | --- | --- |
| 0x00 | `opcode` | `uint8_t` | Identifies the specific VM operation to perform. |
| 0x01 | `index_0` | `uint16_t` | First index, typical used as a register index, or an index into a module table. |
| 0x03 | `index_1` | `uint16_t` | Second index, typical used as a register index, or an index into a module table. |
| 0x05 | `int_0` | `uint32_t` | First integer, usually used as an index or offset. |
| 0x09 | `int_1` | `uint32_t` | Second integer, usually used as an index or offset. |
| 0x0D | `args_count` | `uint32_t` | Specifies the number of `extra_args` (if any). |
| 0x11 | `extra_args` | `args_count * uint16_t` | An array of 16-bit integers, one for each extra argument. |

The VM provides a total of 256 registers that can be used to store data types such as integers, strings, byte arrays, etc. Registers are per-subroutine, so each subroutine within the module gets its own set of 256 registers.

Internally, the registers are stored in a C++ vectors (`std::vector<VM_VALUE> registers(256)`). So the first register, register 0 (R0), is accessed via `register[0]`, the second (R2) via `register[1]`, and so on. While register indexes are typically specified via `index_0` and `index_1`, some instructions need these operands for other purposes. Across all instructions, the only values never used as register indexes are `opcode`, `args_count` and `extra_args[0]`.

Operands `int_0` and `int_1` can be used as register indexes in some instructions, but are typically used for instruction where 32-bit values are needed, such as to hold lengths or offsets.

The `args_count` and `extra_args` operands are used only for call instructions, which use a unique (and rather chaotic) calling convention that I’ll cover in another section: [Understanding Call Instructions](https://malwaretech.com/2026/12/Understanding_Call_Instructiond).

Instructions are simple enough that you can sort-of decode them by hand if you needed to.

For example, take the instruction: `02 01 00 02 00 00 00 00 00 00 00 00 00 00 00 00 00`

![⚠️ 图片托管失败](/images/tunnelvx-part-1/instruction_encoding.png)

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/instruction_encoding.png)

The instructions are encoded in little-endian. The first byte is the opcode (2), which means it’s a move instruction. Next is the 16-bit value (`index_0`), which is set to 1, the next 16-bit value (`index_1`) is set to 2, meanwhile the unused operands are kept, but set to 0. This tell the VM to move the data from the register specified in `index_1` to the register specified in `index_2` (`MOVE R1, R2`). It’s a very Assembly-like language.

What makes the code so low entropy is the fact that all unused operands are still present (and set to zero) if not used by the specific instruction. Since only a handful of instructions use all operands, this means a lot of null bytes. Whereas with x86_64, each instruction contains only the opcodes it needs. However, this adds complexity to the decoding process, and would increase entropy, both of which seem undesirable for the threat actor’s goal.

### Decoding The Module Format

The module format is fairly simple. It consists of a section full of constant values (similar to `.rdata` in a Windows executable), a strings section, a function signatures section, and a code section.

In C, this looks like:

```cpp
struct MODULE_HEADER {
    char     magic[4];
    uint16_t version;
    uint16_t unknown;
    uint32_t rdata_offset;
    uint32_t strings_offset;
    uint32_t signatures_offset;
    uint32_t functions_offset;
    uint32_t entry_index;
    uint32_t data_count;
    uint32_t string_count;
    uint32_t signature_count;
    uint32_t function_count;
};
```

| Section | Description |
| --- | --- |
| `rdata` | An array of constant values which can have types such as uin32_t, uint64_t, byte\[\], char\[\], float, double). |
| `strings` | Constant text strings (utf-8 encoded). Unclear why theses are are separate from the data section. |
| `signatures` | Function signatures that tell the VM the calling convention, argument types, and return types for any Windows API function the module calls. |
| `functions` | An array of subroutines that the module can make calls to. The first function that gets called (the entrypoint) is specified by `entry_index`. |

Each module begins with the text `CRIP`, which is used by the VM to ensure it only executes bytecode, rather than any other data that might find its way onto the WebSocket connection.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/first_module_decoded_hex.png) ![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/first_module_decoded_data.png) *The module format, decoded using a custom-built IMHex decoder.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/first_module_decoded_data.png)

![⚠️ 图片托管失败](/images/tunnelvx-part-1/first_module_decoded_hex.png)

Unlike formats such as the Portable Executable (PE) format, where functions are stored in a flat block inside the `.text` section, TunnelVX uses arrays. Each function is preceded by a header specifying the number of instructions and local variables, followed by its instruction code. This also gets loaded into a vector `std::vector<VM_FUNCTIONS>` by the VM.

```cpp
struct VM_FUNCTION {
    uint32_t        instruction_count;
    uint32_t        locals_count;
    VM_INSTRUCTION  instructions[instruction_count];
};
```

The `locals_count` variable serves a functionality similar to stack space on x86_64. However, this space is allocated by the VM at runtime using `malloc()`, and happens each time a module function is called. Each function can specify a `locals_count` and the VM will allocate it a consecutive array of 64-bit slots of the specified size (`malloc(8 * locals_count)`). These slots can be used for storing any 64-bit values and are read/written by a special VM instruction similar to push/pop on x86_64.

### The Custom Virtual Machine Instruction Set

The VM’s instruction set is fascinating. It consists of only 26 instructions, but with this the module can do almost anything, include load DLLs can call Windows API functions. This make TunnelVX extremely powerful. The only code contained within the actual backdoor is what’s required for the C2 communication, VM, and persistence. Everything else can be achieved by sending custom bytecode to the virtual machine.

| Opcode | Mnemonic | Operands | Description |
| --- | --- | --- | --- |
| `0x01` | `LOAD_DATA` | `index_0`, `int_0` | Reads data from `data_section[int_0]` into register `register[index_0]`. |
| `0x02` | `MOVE` | `index_0`, `index_1` | Copies data from `register[index_0]` to `register[index_1]`. |
| `0x03` | `ALLOC` | `index_0`, `index_1` | Allocates some zero-initialized heap memory. The size is specified by `register[index_0]`, and the memory addresss is stored into `register[index_1]`. |
| `0x04` | `CALL_API` | `index_0`, `int_0`, `int_1`, `extra_args` | Calls a Windows API function (see next section for more information). |
| `0x05` | `CALL_VM` | `int_0`, `extra_args` | Calls a module subroutine (see next section for more information). |
| `0x06` | `LOAD_SLOT` | `index_0`, `int_0` | Load the 64-bit value from local storage slot `local_slots[int_0]` into register `register[index_0]`. |
| `0x07` | `STORE_SLOT` | `index_0`, `int_0` | Store the value in register `register[index_0]` into local storage slot `local_slots[int_0]`. |
| `0x08` | `JMP` | `int_0` | Unconditionally jumps to instruction number `int_0` in the current function. |
| `0x09` | `JNZ` | `index_0`, `int_0` | Same as JMP, but the jump is only taken if the value in `register[index_0]` is not zero. |
| `0x0A` | `JZ` | `index_0`, `int_0` | Same as JMP, but the jump is only taken if the value in `register[index_0]` is zero. |
| `0x0B` | `RET` | `index_0` | Returns from the current subroutine, telling the VM to load the return value from `register[index_0]`. |
| `0x0C` | `UPLOAD_UINT64` | `index_0`, `int_0` | Uploads a 64-bit integer to the C2 as a key-value pair. The key is a string specified by `strings[int_0]` and the value is a 64-bit integer retrieved from `register[index_0]`. |
| `0x0D` | `REGISTER_CALLBACK` | `index_0`, `int_0` | Creates a native wrapper allowing a Windows API function to call a module subroutine. Used for WinAPI calls that take callback functions as arguments. |
| `0x0E` | `READ_MEM` | `index_0`, `index_1`, `int_0`, `int_1` | Used to read the current process’s memory. Reads `int_1` bytes from the address `register[index_1] + int_0`, and stores them into `register[index_0]`. |
| `0x0F` | `WRITE_MEM` | `index_0`, `index_1`, `int_0`, `int_1` | Used to write the current process’s memory. Writes `int_1` bytes from `register[index_0]` to the address `register[index_1] + int_0`. |
| `0x10` | `UPLOAD_BYTES` | `index_0`, `index_1`, `int_0` | Uploads a byte array to the C2 as a key-value pair. The key is a string specified by `strings[int_0]` and the value is a byte array of length `register[index_1]` read from `register[index_0]` |
| `0x11` | `ADD` | `index_0`, `index_1`, `int_0` | Adds together `register[index_1]` and `register[int_0]`, storing the result into `register[index_0]`. |
| `0x12` | `SUB` | `index_0`, `index_1`, `int_0` | Subtracts `register[int_0]` from `register[index_1]`, storing the result into `register[index_0]`. |
| `0x13` | `MUL` | `index_0`, `index_1`, `int_0` | Multiplies `register[index_1]` and `register[int_0]`, storing the result in `register[index_0]`. |
| `0x14` | `DIV` | `index_0`, `index_1`, `int_0` | Divides `register[index_1]` by `register[int_0]`, storing the result in `register[index_0]`. |
| `0x15` | `AND` | `index_0`, `index_1`, `int_0` | Perform a bitwise AND with `regsters[index_1]` and `register[int_0]`, storing the result into `register[index_0]`. |
| `0x16` | `OR` | `index_0`, `index_1`, `int_0` | Perform a bitwise OR with `regsters[index_1]` and `register[int_0]`, storing the result into `register[index_0]`. |
| `0x17` | `XOR` | `index_0`, `index_1`, `int_0` | Perform a bitwise XOR with `regsters[index_1]` and `register[int_0]`, storing the result into `register[index_0]`. |
| `0x18` | `SHL` | `index_0`, `index_1`, `int_0` | Logically shifts the value in `register[index_1]` left by `register[int_0]` bits, storing the result into `register[index_0]`. |
| `0x19` | `SHR` | `index_0`, `index_1`, `int_0` | Logically shifts the value in `register[index_1]` right by `register[int_0]` bits, storing the result into `register[index_0]`. |
| `0x1A` | `CALL_INDIRECT` | `index_0`, `index_1`, `extra_args` | Calls a Windows API function or any callable memory address (see next section for more information). |

#### Understanding Call Instructions

For call instructions, all arguments are passed via registers, and registers can be passed in any order. The register index for each argument is specified via a value in the `extra_args` array.

The `args_count` field is set to `N+2` where `N` is the number of function arguments. For instructions with the `extra_args` field set, the mandatory 17 bytes will then be followed by `2 * args_count` bytes.

Each value in `extra_args` is a 16-bit integer. The first value (`extra_args[0]`) specifies the number of function arguments present (should always be `args_count - 1`).

The second value in `extra_args` (`extra_args[1]`) is the index of the register holding the first argument for the function call. For example, if the value is 10, then the first argument retrieved from register 10 (`R10`) by the VM. There is no specific order, so `extra_args[1]` could be 10, extra_args\[2\] could be 3, and extra_args\[3\] could be 100. This would result in the function’s first argument being retrieved from `R10`, the second from `R3` and the 3rd from `R100`.

The last value in the `extra_args` array is the index number of the register to store the return value of the function being called into.

Since the VM provides 256 registers to every subroutine, it can afford to use 1 register per argument. On top of all the arguments being passed by registers, as well as the return value, the calling convention is distinct in the fact there’s no set register order for the caller.

With a calling convention like Microsoft’s x64 calling convention, the first, second, third, and fourth argument must always go in rcx, rdx, r8, and r9 respectively. While in TunnelVX’s instruction set, they only must remain in chronological order in the `extra_args` array, but the specific register number and order can be arbitrary.

For the callee (if it’s a module subroutine) the VM copies the caller’s arguments into R0, R1, R2, etc., in that order, regardless of which registers the caller provided the arguments in. While the register order specified by the caller doesn’t matter, the caller typically follows the same conventing, using R0 for the first argument, R1 for the second, and so on.

##### CALL_API

The `CALL_API` instruction is fairly complex because it calls Windows APIs, therefore needing to bridge the VM’s bytecode and native code. The module code specifies the Windows API function it wishes to call via its export name and the DLL. The instruction encodes both of these via string table indexes. The function’s name is retrieved from `strings[int_0]` and the DLL name from `strings[int_1]`. This explains the big table of function names and DLL names.

The call signature is loaded from `signatures[index_0]`. This tells the VM information such as the specific calling convention of the Windows API, how many arguments it has, and the return value type.

The `arg_count` and `extra_args` fields are used in the same way specified in [Understanding Call Instructions](#Understainding_Call_Instructions).

##### CALL_VM

The VM supports the ability for modules to declare subroutines and call them via the CALL_VM instruction.

The index of the function to be called is stored in `int_0` resulting in a call to `functions[int_0]`.

Unlike `CALL_NATIVE` no call signature or export / DLL names are required. All other operands are left empty, except for `arg_count` and `extra_args`, which are used in the same way specified in [Understanding Call Instructions](#Understanding_Call_Instructions).

Hardcoded into the function’s definition is its `locals_count`, which causes the VM to allocate an array of 64-bit variables (`8 * locals_count`). These slots serve a purpose similar to stack space, but can only be read/written by the LOAD_LOCAL and STORE_LOCAL instruction, which specifies which slot to write via the `int_0` operand.

When a subroutine returns, all slots are automatically deallocated by the VM, as is any memory explicitly allocated via the `ALLOC` instruction. This technically makes this a garbage-collected programming language.

##### CALL_INDIRECT

Similar to `CALL_API` but instead of calling a function by name, it can initiate a call to any executable address in the process’s memory. This could be used to call a Windows API function, ROP gadget, or traditional native shellcode. The address to call is provided in `register[index_1]`, the call signature is retrieved from `signatures[index_0]` and the `args_count` / `extra_args` operands are used in the same way as other call instructions.

During analysis, no modules were observed which use the `CALL_INDIRECT` instruction, so its specific purpose in purely inferred.

## A Complex C2 Protocol Built With A Surprising Twist

Typically, most C2 protocols are fairly simple. Despite the custom VM running arbitrary bytecode, I was still expecting a simple ‘download module, upload response’ type behavior. However, while analyzing the C2 protocol I realized it’s far more complex than I first thought. Initially, the functionality was a bit baffling, that was at least until later on in the attack when an extremely convoluted module clarified things.

The C2 protocol contains 11 message types, though the code for 3 of those messages does not demonstrate a clear purpose. It’s entirely possible they’re just left over debugging features.

Data types designated as Key-Value pair include a friendly name that is hardcoded into the module. These are set by the threat actor to make things a little more human-friendly, rather than just using binary values.

Strings, byte arrays, and Key-value pairs all use the following wire format:

```cpp
struct BUFFER {
    uint32_t length;
    byte     value[length];
}
```

For key-value pairs this is simply just:

```cpp
struct KVP {
    BUFFER key;
    BUFFER value;
};
```

Below is a list of C2 message types and their purpose.

| Type | Name (Inferred) | Direction | Fields | Description |
| --- | --- | --- | --- | --- |
| `0x01` | `RUN_MODULE` | Server → Client | Job ID, module data (arbitrary) | Provides a Job ID and a VM module for the backdoor’s VM to begin executing. |
| `0x10` | `CALL_START` | Client → Server | Job ID, Call ID, DLL Name, Function Name | Reports every WinAPI call the module makes, along with a unique Call ID generated by the VM. |
| `0x11` | `CALL_DONE` | Client → Server | Job ID, Call ID, Return Value, `GetLastError()` | Reports the return value and the `GetLastError()` value for a WinAPI call made by the module. |
| `0x12` | `UPLOAD_DATA` | Client → Server | Job ID, Data Buffer (Key-value pair) | Uploads data provided by the module’s `UPLOAD_UINT64` and `UPLOAD_BYTES` instructions. |
| `0x13` | `UPLOAD_STATUS` | Client → Server | Job ID, Status Code (Key-value pair) | Used by the module to explicitly report the status of a function call. |
| `0x14` | `RUNTIME_ERROR` | Client → Server | Job ID, Error Code (Key-value pair) | Reports a failure of either `CALL_NATIVE` or `CALL_INDIRECT`. 101 for `CALL_NATIVE` WinAPI lookup failures, 200 for `CALL_NATIVE` exceptions, and 201 for `CALL_INDIRECT` exceptions. |
| `0x15` | Unknown | N/A | N/A | N/A |
| `0x16` | Unknown | N/A | N/A | N/A |
| `0x17` | Unknown | N/A | N/A | N/A |
| `0x20` | `MODULE_SUCCESS` | Client → Server | Job ID, Return Value | Reported when a module successfully returns without any error. |
| `0x21` | `MODULE_ERROR` | Client → Server | Job ID, Error Code (Key-value pair) | Reported a module failure, such as due to a parsing error or the module triggering an exception. |

C2 messages that contain bytecode modules come with a ‘Job ID’ which is an ID unique to the specific module. All uploads from that specific module will be accompanied by its Job ID. Calls are also assigned unique Call IDs by the VM, which get uploaded alongside the Job ID anytime a call related message is sent. This enabled the C2 to track execution down to a granularity of the status of individual calls within individual payload, even when multiple modules are running simultaneously.

The strange part of the C2’s protocol, which initially I didn’t understand, are the `CALL_START` and `CALL_DONE` messages. These execute in realtime as the module runs. Every time the module makes a Windows API call via the `CALL_API` instruction, the VM sends a `CALL_START` message on invocation and a `CALL_DONE` message on completions.

This is essentially realtime call tracing for the VM’s `CALL_API` functionality, which initially I though was maybe just left over debugging functionality.

Below is an example of what the data upload stream would look like while a module is running.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/call_tracing.png) *A capture of C2 traffic showing the module uploading call logs.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/call_tracing.png)

It’s rather noisy as far a malware communications go, but since it’s TLS encrypted traffic to a cloudflare IP, who’s really watching?

The part that really clarified the purpose of all these features were the later modules I received. The first few were just profiling behavior, but after that, things go interesting.

## The Initial Profiling Modules & Victim Screening

When run, the backdoor immediately received two modules from the C2. Both of which were profiling related. After this, there was no more data sent (outsie the standard WebSocket keep-alive messages).

## Module 1 - The ID Generator

The first module calls the following Windows API functions:

-   `GetCommandLineA()` - Gets the application’s command line arguments.
-   `GetComputerNameW()` - Gets the computer’s name / hostname.
-   `GetUserNameW()` - Gets the name of the user account the backdoor is running under.

The module then builds a string containing the command line, computer name, and username, which it generates an MD5 hash of. The MD5 hash is used to generate an `agent_id` by taking the first 4 bytes of the hash.

This is most likely intended to give the victim a UUID, then register it with the threat actor’s C2 for easy tracking.

Using the VM’s `UPLOAD_BYTES` instruction, several Key-value pairs to the C2 using key name embedded in the module:

| Key | Description |
| --- | --- |
| `agent_id` | First 4 bytes of an MD5 hash calculated from the process command line, computer name and username. |
| `computer_name` | The system hostname / computer name. |
| `username` | Username of the user’s account that the malware is currently running on. |

Below is a rough recreation of the module’s bytecode functionality in C. Please note: much fo the VM-specific behavior has been removed for simplicity purposes. Additionally, some API calls have been changes for clarity. In the original, all API calls are done via the `CALL_API` instruction, providing their name and DLL name via hardcoded strings.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/agent_id_module.png) *A pseudocode reimplementation of the module used to generate the agent’s ID.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/agent_id_module.png)

This all seems pretty standard, except for the entire module being compiled to custom-designed Intermediate Language (IL) bytecode.

## Module 2 - The Enhanced Profiler

The second module performs far more intricate profiling of the environment, and is probably the most extensive I’ve seen in any malware I’ve analyzed.

| Key | Description |
| --- | --- |
| `computer_name` | The system hostname / computer name. |
| `username` | The Username of the account that the malware is currently running on. |
| `join_status` | A status value indicating whether the computer is part of a workgroup, domain, or just a standalone system. |
| `domain_name` | The name of the domain or workgroup the computer is connected to one. |
| `azure_joined` | Whether the computer is joined to a Microsoft Entra ID (Previously Azure AD) domain. |
| `enterprise_joined` | Hardcoded to zero. |
| `workplace_joined` | Whether the computer is registered via Entra ID Workplace Join, which allows Bring-Your-Own-Device (BYOD) participants to use SingleSign-On (SSO) without fully joining their system to a corporate domain. |
| `ngc_set` | Hardcoded to zero. |
| `wam_default_set` | Hardcoded to zero. |
| `azure_prt` | Hardcoded to zero. |
| `enterprise_prt` | Hardcoded to zero. |
| `policy_enabled` | Whether Windows Hello for Business is enabled, which allows the user to log in with passwordless technologies like PIN access, fingerprints, or facial recognition. |
| `session_is_remote` | Whether the current user is logged in via remote desktop or using a Virtual Desktop Session (VDI/VDS). |
| `ie_auto_detect` | Whether the user’s account has automatic proxy detection enabled (WPAD). |
| `ie_autoconfig_url` | The URL for the WPAD auto-configuration script. |
| `ie_proxy` | The currently configured WPAD proxy server. |
| `ie_proxy_bypass` | The list of hosts/IP addresses configured not to be routed through the internet proxy server. |
| `winhttp_access_type` | The specific access type configured for the WinHTTP proxy. |
| `winhttp_proxy` | The proxy server configured to be used by WinHTTP. |
| `winhttp_proxy_bypass` | The list of hosts/IP addresses configured not to be routed through the WinHTTP proxy server. |

This list seemed unusually comprehensive. Many malware families gather data such as the AD domain name, to figure out whether they’re running on a corporate network, and if so, potentially which one. However, typically any further profiling would usually be done during a hands-on-keyboard attack.

## Getting Past The Front Gate

Typically, with malware like this the attackers are looking for, at minimum, a corporate network. Often, the code will upload the profiling data, then further modules get sent only once the C2 confirms the system is part of an AD domain. In this case, spoofing a generic corporate network was not enough. I threw the malware into several synthetic environments, but none of which resulted in any follow-on activity.

After the attackers showed no interest in multiple honeypot attempts, I switched to more sophisticated spoofing techniques, as well as leveraging more believable ASNs and active directory domain names. For several days, still, not a single honeypot saw any activity, until eventually one was sent a flurry of new modules.

This made it apparent that the threat actor was likely hand-selecting targets, rather than just going for any host which report that they’re part of an Active Directory environment.

Wile this level of reconnaissance and target verification isn’t outside the realm of possibility for a sophisticated financially-motivated actors, it seemed abnormally hard to get past the initial profiling stage. Only one of 7 honeypot systems saw any follow-on activity.

But what’s more interesting that getting past the selection process is what I found once I did.

## The Final Pieces Fall Into place

After observing a couple of what I thought were modules, the threat actor attempted to perform network tunneling.

Tunneling is wa practice where attackers use their malware to allow them to connect to endpoints via the victim system’s network interface. This is typically facilitated via a simple reverse-proxy module. One end connects to the attacker’s C2, allowing them to command it to connect to arbitrary endpoints (domains, IPs, etc). The module then relays network traffic between the threat actor’s and the endpoint the proxy is instructed to connect to.

Techniques like this are useful during intrusions into corporate networks. Many services sit behind IP allowlists, or are only accessible via the local network. By tunneling traffic through the infected system network interface, the attackers can connect to these protected company systems using the victims public or private IP address.

Instead of a simple reverse proxy module, what I received was significantly more complex. In order to fully understand it, I had to write a disassembler to convert the module into an Assembly-like code, then build a decompiler to translated that into C.

For simplicity and illustration purposes, all the `CALL_API` instructions have just been replaced with standard WinAPI calls. This makes it easier to understand which WinAPI functions the code calls and why.

### Relay Module 1 - A Mailslot Based Message Pump

The first of the relay modules creates two mailslots, which are a windows feature that acts like one-way buffered pipe. Data can be sent into a mailslot via a `WriteFile()` command, then read from it using `ReadFile()`. They can be used to communicate between threads, processes, and even separate computers (but only under specific circumstances).

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/relay_module_main_part_1.png) *The code for creating the two mailslots then establishing a TCP connection to the hardcoded endpoint.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/relay_module_main_part_1.png)

One mailslot is used for sending control messages to the module, enabling another module to gratefully shut it down. The other is used for sending data.

Next, the code creates a socket and establishes a TCP connection to a hardcoded endpoint (in this case, that endpoint is `corp.acme.internal:80`).

An event is also created using `WSACreateEvent()`, allowing the module to wait until data arrives on the socket, rather than polling it.

**Note:** `<tunnel_uuid>` is a 4 byte hex UUID, which may be generated the same way the agent UUID is generated (by taking the first 4 bytes of an MD5 hash of some tunnel-specific value).

The module then enters an infinite loop:

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/relay_module_main_part_3.png) *The first part of the infinite ‘message-pump’ loop. The control message handling has been removed for clarity.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/relay_module_main_part_3.png)

All this code is responsible for doing is checking if there’s any data waiting in the mailslot, then if there is, take it and send it on the socket.

The functions used are:

-   `GetMailSlotInfo()` - Queries the mailslot to see if any data is currently waiting.
-   `ReadFile()` - Reads data from the mailslot into a buffer.
-   `send()` - Sends the data from the mailslot to the endpoint via the socket.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/relay_module_main_part_4.png) *The last part of the message pump loop, containing the code for uploading the response data.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/relay_module_main_part_4.png)

The loop calls `WaitForSingleEvent()` on the socket event, which will wait until data is received, or some other event happens.

Finally, the module can call `recv()` to read the pending data from the socket, then uploads it to the C2 using the `UPLOAD_BYTES` instruction.

The strange part about this is its missing the reverse part of the reverse-proxy, and the proxy endpoint is hardcoded. The module can read data from a mailslot, send it to the endpoint, the upload the response to the C2, but…how does the data get into the mailslot in the first place?

It’s a highly unusual setup.

### Relay Module 2 The Data Module

The subsequent module immediately answered the question of how the data makes it into the mailslot.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/data_module.png) *The second part of the relay functionality, a module containing the data to send.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/data_module.png)

This is when everything finally clicked into place.

The first part of the relay module establishes the forward proxy behavior, except rather than between the threat actor’s server and the endpoint, it’s between a mailslot and the endpoint. The next module the comes along and writes hardcoded data to the same mailslot using `WriteFile()`. Once the data reaches the other end of the mailslot, it’s read by the previous module, then send via the socket connection.

Together, the two modules create full tunneling capabilities.

There’s only one problem: every time the threat actor wanted to send some data on the socket, they’d have to generate a new module with hardcoded data to write to the mailslot.

There’s only one way this would work in practice. If the modules containing the hardcoded data are not really modules at all, they’re being generated in realtime. The threat actor’s end could just be a normal TCP connection their C2 server, then the C2 server takes each received data packet, builds it into the mailslot writer module, then sends it the VM.

The returned data is then picked up by the `UPLOAD_BYTES` instruction, then sent as a reply to the threat actor’s TCP connection. It’s a full bidirectional reverse proxy / tunneling feature, just facilitated by streaming bytecode generated at runtime, rather than using a pre-compiled proxy module.

### The Directory List Module - More Evidence Of Realtime Code Generation

Another module I’d caught being executed was something that’s functionally similar to the `ls` / `dir` command. Except rather than running a shell, it uses the Windows API directly. The `FindFirstFileW()` / `FindNextFileW()` APIs are used to list a directory and upload each file’s name, along with its metadata.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/file_list_module_typo.png) *The module for listing directories using the Windows API calls (again simplified for illistration purposes).*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/file_list_module_typo.png)

The first version of the module was trying to list the directory `C:\Windows\Debug\netsetup.log\` but instead had the string `C:\Windows\Debug\netsetup.lo\`, which was missing the ‘g’ character on the end, a classic human typo. Less than 6 seconds later, I received an identical module, this time with the correct path.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/file_list_module_fixed.png) *The second attempt at listing the directory.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/file_list_module_fixed.png)

While it’s certainly possible the less than 6-second delay could be explained by the first version of the module having a typo, then them uploading a fixed version, but forgetting to remove the broken version. But realistically, combined with the behaviors of all the other modules, this seems unlikely.

## So What Does This Actually Mean?

Essentially, the attack framework is most likely streaming bytecode to the VM in near-realtime. These aren’t modules compiled ahead of time, they’re being generated on the fly. This explains the meticulous realtime call status tracing using the `CALL_START` and `CALL_DONE` C2 message types. The C2 needs this information to track the module’s execution status.

What I suspect the threat actor is doing, is trying to avoid running shell commands at all cost. Many endpoint-detection products, such as EDRs, have rules that detect not command line applications being launched (`cmd.exe`, `powershell.exe`, etc), but they also monitoring the specific commands that shells attempt to run.

Instead, the threat actor has adopted as “everything as code” model. I suspect on the backend, the C2 has templates for certain functionalities (running commands, listing directories, reading files, tunnelling data). On the attackers end they may simply just be typing shell commands or connecting to proxy servers, then the C2 takes the appropriate template, compiles it into VM bytecode, then streams it to the backdoor’s virtual machine.

When needed, there is one template that can serve a more traditional reverse-shell like functionality. It takes a string, then run it with `CreateProcess()`. The `stdio` and `stderr` streams are redirected to the module using pipes, then uploaded to the C2. The main difference here is that the code launches the command directly, rather than via the command prompt or powershell.

![⚠️ 图片托管失败](https://malwaretech.com/images/tunnelvx-part-1/cmdkey_module.png) *An example of the shell like module designed for calling `CreateProcess()` then redirecting `stdout` and `stderr` to the C2.*

![⚠️ 图片托管失败](/images/tunnelvx-part-1/cmdkey_module.png)

In this example with `cmdkey /list`, it just results in `adencrypt_gui.exe` running the `cmdkey.exe` executable directly, passing the `/list` argument.

This module was observed in a handful of cases when the threat actor didn’t have pure WinAPI modules for certain features, or there was no pure WinAPI equivalent.

Overall, this attack framework is extremely clever, and goes far beyond the complexity of most malware I’ve reversed.

I do also want to, at some point, document the rest of the module templates. Some of the features are pretty interesting. They had code capable of leveraging [`AskWAM`](https://github.com/dirkjanm/askWAM), [Kerberoasting](https://www.crowdstrike.com/en-us/cybersecurity-101/cyberattacks/kerberoasting/), NTLM Challenge Harvesting, [ROADtoken](https://github.com/dirkjanm/ROADtoken), and much more.

The threat actor’s hands-on-keyboard-attack-as-code strategy is fascinating, as is the surrounding attack framework. However, it does mean that everything is essentially a “module” that has to be reverse engineered from VM bytecode into a readable format. With more than 100 module-like events captured during just the early phase of the attack, that is a significant amount of data to analyze.

## Where Did The Name TunnelVX Come From?

While I’ve seen malware launch hidden remote desktop or VNC sessions, interactive shells, and all kinds of different remote behavior. I’ve but never seen an interactive bytecode executor.

This malware is essentially like taking the JVM, hooking it up to a C2, then having the VM run whatever bytecode is streamed from the C2, while uploading reporting back results in realtime. On top of that, the VM is both custom coded, with a custom instruction set, and embedded in a sideloaded backdoor.

Since the threat actor is essentially tunnelling bytecode directly into the malware via their command-and-control server, the name TunnelVX felt appropriate.

VX stands for `Virtual eXecution` or `Virtual eXtension`, and term commonly used regard to virtualization technologies. Additionally, VX felt fitting as it’s also an old-school name for the malware development/research scene (derived from the term `Virus eXchange`).

Initially I had planned to name it VZLoader, but upon discovering that the VM wasn’t simply executing bytecode, it was streaming bytecode in realtime, I decided to rename the malware and rewrite the article.

## Afterthoughts - an interesting choice of target

Outside the general sophistication of this payload, the part the struck me most was the choice of software to target. FTK Imager is an interesting pick. The application is primarily used in industries like DFIR, where people are exponentially more likely to notice backdoors, and less likely to fall victim to SEO poisoning or malvertising.

If the goal is to simply just infect high-value organizations for ransomware attacks, or other financially motivated cybercrime, there are plenty of far better software suites to target. Which makes me wonder what kind of threat actor goes to the trouble of infecting the types of organizations that use FTK Imager.

I spent a day developing and running hunts for these specific technique. The goal was to find any other software or fake websites which were set up by the same threat actor. While the hunts did turn up older version of the FTK Imager backdoor, including an early development version with little to no obfuscation, they did not turn up any other targets or variants.

Of course, absence of evidence is not evidence of absence. But based on these hunts, it does seem like FTK Imager is the only software the attackers have trojanized or impersonated the website for.

While, I lack the information required to do attribution, or determine whether this is a financially motivated actor, state-sponsored APT, or something else. It’s certainly unusually advanced. But nonetheless, this is quite likely the most interesting attack framework I’ve analyzed in my 15 years doing malware analysis.

## Indicators Of Compromise (IOCs)

Shout out to [Reversing Labs](https://www.reversinglabs.com/) for letting me use their platform to search for other backdoored copies of `libbfio.dll`, and to [VirusTotal](https://www.virustotal.com/) for providing me with “retrohunt” credits to enable me to search for variants of the backdoor.

| Indicator | Type | Description | Date Added |
| --- | --- | --- | --- |
| `ftkcore[.]com` | SHA1 | Fake website serving backdoored copies of FTK Imager | 2026-12-13 |
| `cf90d5bc68d0ef6e0472f3da11539474b30f4617` | SHA1 | Backdoored libbfio.dll variant | 2026-12-13 |
| `ca2579b6e9cf5e607383c3d5d91b8a284c144ee3` | SHA1 | Backdoored libbfio.dll variant | 2026-12-13 |
| `edd98734d71fab6f786b7256ac6c1a3966472bc8` | SHA1 | Backdoored libbfio.dll variant | 2026-12-13 |
| `c80407ee63235745f6effe17787229e8211a70f6` | SHA1 | Backdoored libbfio.dll variant | 2026-12-13 |
| `healthspendnews.com` | Domain | Bootstrap domain for looking up the real C2 | 2026-12-08 |
| `healthlymag[.]com` | Domain | Bootstrap domain for looking up the real C2 | 2026-12-13 |
| `best-health-leads[.]com` | Domain | Bootstrap domain for looking up the real C2 | 2026-12-13 |
| `healthtechfestival[.]com` | Domain | Bootstrap domain for looking up the real C2 | 2026-12-13 |
| `wss://HawaiiHealthSpaKing[.]com/api/streams/v1/data` | Domain | WebSocket C2 URL | 2026-12-08 |
| `ws://BusinessInvoiceMaker[.]com/api/v2/network/getinfo` | Domain | WebSocket C2 URL | 2026-12-13 |
| `ws://PureHealthOdessa[.]com/api/v3/auth/validate` | Domain | WebSocket C2 URL | 2026-12-13 |
| `ws://<not-found>/api/v3/information/geoip` | Domain | WebSocket C2 URL | 2026-12-13 |
| `C:\ProgramData\AccessData\FTK Imager\ADEncryptService` | Directory | Install path / persistence location | 2026-12-08 |
| `ADEncryptService` | Task Name | Install path / persistence location | 2026-12-08 |
| `FTKImagerUpdateService.` | Task Name | Install path / persistence location | 2026-12-13 |
| `ADTopologyUpdate` | Task Name | Install path / persistence location | 2026-12-13 |
| `ADServiceUpdateChecker` | Task Name | Install path / persistence location | 2026-12-13 |
| `ADSetupTools` | Task Name | Install path / persistence location | 2026-12-13 |
| `adencrypt_gui.exe --update` | Startup Flag | The command line used to start the backdoor | 2026-12-08 |
| `adencrypt_gui.exe --check-for-updates` | Startup Flag | The command line used to start the backdoor | 2026-12-13 |
| `adencrypt_gui.exe --check-topology` | Startup Flag | The command line used to start the backdoor | 2026-12-13 |
| `adencrypt_gui.exe --setup` | Startup Flag | The command line used to start the backdoor | 2026-12-13 |

## Important Note (Threat Hunting)

Note: it appears that most, (if not all) of the IOCs changes frequently, or even per-victim. The only IOC which appear static are the download url (`ftkcore[.]com`), and the install path (`C:\ProgramData\AccessData\FTK Imager\ADEncryptService`).

However, since the real `libbfio.dll` does not make network connections, this is a strong indicator of compromise.

Additionally, the DoH behavior of looking up arbitrary domain’s TXT records via Cloudflare’s (or any) DNS over HTTPS resolver should be treated as moderately suspicious. Therefore, it’s worth looking for queries with the format `https://<doh-resolver-domain>/dns-query?name=<arbitrary domain>&type=TXT` which return `"data": "<arbitrary domain>>"`.

I’ve also included some YARA rules for hunting the backdoor based on its behavior.

### Yara Rules

Hunts for the backdoor based on the code that checks the `CRIP` bytecode header.

```javascript
import "pe"

rule TunnelVX_magic_v1
{
    meta:
        description = "Detects TunnelVX using the bytecode 'CRIP' header validation code"
        date = "2026-12-13"

    strings:
        // Code to check for the 'CRIP' bytecode header
        $instruction_1 = { 3D 43 52 49 50 0F 85 }       // cmp eax, 'CRIP'; jne
        $instruction_2 = { 81 3A 43 52 49 50 0F 85 }    // cmp dword ptr [rdx], 'CRIP'; jne

    condition:
        uint16(0) == 0x5A4D and     // File has a valid Windows PE file DOS header
        any of ($instruction_*)     // File contains either of the 'CRIP' header check patterns
}
```

Hunts for `libbfio.dll` variants that import WinHTTP APIs.

```javascript
import "pe"

rule TunnelVX_exports_v1
{
    meta:
        description = "Detects TunnelVX based on libbfio.dll importing WinHTTP APIs"
        date = "2026-12-13"

    condition:
        uint16(0) == 0x5A4D and                                 // File has a valid Windows PE file DOS header
        pe.is_dll() and                                         // PE file is of type DLL
        pe.exports("libbfio_handle_initialize") and             // Legitimate libbfio.dll export
        pe.exports("libbfio_file_get_name") and                 // Legitimate libbfio.dll export
        pe.imports("winhttp.dll", "WinHttpWebSocketSend") and   // Used by TunnelVX for its WebSocket Behavior
        pe.imports("winhttp.dll", "WinHttpWebSocketReceive")    // Used by TunnelVX for its WebSocket Behavior
}
```

-   [LinkedIn](https://www.linkedin.com/sharing/share-offsite/?url=https://malwaretech.com/2026/12/tunnelvx-when-malware-brings-its-own-programming-language.html&title=TunnelVX%20-%20A%20VM-Based%20Backdoor%20That%20Streams%20Bytecode%20From%20The%20C2%20In%20Realtime "Share on LinkedIn")

-   [Bluesky](https://bsky.app/intent/compose?text=https://malwaretech.com/2026/12/tunnelvx-when-malware-brings-its-own-programming-language.html&title=TunnelVX%20-%20A%20VM-Based%20Backdoor%20That%20Streams%20Bytecode%20From%20The%20C2%20In%20Realtime "Share on LinkedIn")
