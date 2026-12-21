---
title: Investigating Windows code tampering in ntdll.dll with Elastic Defend
source: https://www.elastic.co/security-labs/blog/ntdll-code-tampering-elastic-defend
source_host: www.elastic.co
clip_date: 2026-12-22T01:18:02+08:00
trace_id: fbd385b4-1c24-47f0-8e59-95d5f63917f8
content_hash: 3888dbe239bef288b6a6594d5f9e9f195fde7c3d8f775e214b890a10689ecf14
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 12
  succeeded: 12
  failed_urls: []
notion_page_id: 43d75244-d011-8179-bfbd-c1adcf96f506
ioc: null
---

Elastic Defend 9.7 adds telemetry that helps analysts investigate Windows code tampering by showing when a page protection request targets the executable `.text` section of `ntdll.dll`**.** In our own testing, we made code in that section writable and the function-specific alert stayed quiet. The new `process.Ext.api.metadata.target_section` field gives analysts section-level context that they can use alongside the requested protection and the calling process.

It’s no secret that malware is often designed to evade endpoint detection and response (EDR) products, such as Elastic Defend. There are a number of places where malware developers try to evade detection; some of those are at rest, such as evading file scans on disk, whereas others happen at runtime.

One very common runtime technique is to target `ntdll.dll`, the most critical Windows system library, which is loaded into all processes. By interfering with this dynamic link library (DLL), malware can alter some core defensive capabilities built into Windows that help EDR products monitor for signs of bad activity.

In this post, we introduce the layout of an executable program and why this matters for detecting NTDLL tampering. We also walk through how we probed the limits of our own detection logic, which has led to the introduction of the new telemetry.

## Portable Executable binary sections:.text,.data, and.rdata

To get started, we first need to understand a little about the internal layout of an executable binary. When a program is *compiled* (turned from high-level code that the programmer has written into machine code), the binary is generally organized into sections that contain code or data. Although the Windows documentation \[1\] explores this in significant detail, we cover only the required areas to introduce why we’re making this change in Elastic Defend.

When writing a computer program, we have different logical components to consider. In the following table, we show some of the primary considerations, along with the sections where they would ordinarily reside. (Compiler optimizations and other rules can add exceptions to these generalizations.)

**Description**

**Section**

The code we write that performs actions (Figure 2)

`.text`

Writable variables with static storage duration (Figure 4)

`.data`, `.bss`

Read-only initialized data (Figure 5)

`.rdata`

As an example, let's write a quick executable program in C that simply reads a name from standard input and then prints the data. For the sake of a demonstration, these programs were built with Microsoft Visual C++ (MSVC) optimizations off and in debug mode to avoid compiler optimizations, since these programs are very simple:

#include <stdint.h> #include <stdio.h> #include <string.h> static uint8_t input\[10\]; static const int numbers\[10\] = { 1,2,3,4,5,6,7,8,9,10 }; int main(void) { fputs("What is your name: ", stdout); fflush(stdout); if (fgets((char \*)input, sizeof(input), stdin) == NULL) { input\[0\] = '\\0'; } input\[strcspn((char \*)input, "\\r\\n")\] = '\\0'; printf("Hello, %s, the number at numbers\[5\] is: %d\\n", (char \*)input, numbers\[5\]); return 0; }

When we run this program, it asks the user for their name and then prints it back to the terminal, along with the stored number at index 5:

![The test program reads a name and prints a greeting with the stored value at index 5](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ffdab51796a84351.png)

If we open this program in a disassembler, such as IDA Pro, we find the `main()` function. The first thing we notice is that the code we wrote in C is here, in the binary section named`.text`, which IDA Pro shows in the UI:

![IDA Pro showing the compiled main function in the .text section of the PE binary](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/886eaba4e9aa89a9.png)

In the pseudocode for main, we see the input call and the output format string:

![IDA Pro pseudocode of main showing the fgets input call and the printf format string](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d030aba6868a27e.png)

Now that we have an idea of what goes into the`.text` section, let's look at the two other sections, starting with the`.data` section, which can hold data for our variables. (Other sections, such as `.bss`, can also apply here.) In this case, we look at the variable named `input` from the pseudocode, which holds the name read from standard input. This maps to our C variable `input`:

![IDA Pro showing the writable input buffer stored in the .data section of the PE binary](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b21820d0b54274f8.png)

And finally, we look in`.rdata`, where our array of `numbers` is stored (the C variable `numbers`):

![IDA Pro showing the read-only numbers array stored in the .rdata section of the PE binary](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/364123d2ae83c24f.png)

This is a simplification of a rather complex process, but for the purposes of this blog, we’ll refer only to the`.text` section (the executable code).

## How Windows protects executable code in the.text section

In our C program, above, we take some input from the user and store it in a variable that we call `input`. As we saw, this variable is an array of bytes stored in the`.data` section of the program, and we were freely able to write to the variable, since clearly it needs to store the input name of the user. If we run our program and use x64dbg \[2\] to view those sections of the binary, in the right-hand column, we see the page protections that the operating system has applied to each in turn. The`.data` section, in particular, is marked `RW`, meaning that executable code may read the content, as well as write to it freely:

![x64dbg memory map listing .text as ER and .data as RW page protections in the test program](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e843ed5c4c18232a.png)

You may have noticed that the`.text` section has a different set of permissions,`ER`, which is `execute` and `read`, meaning that the data that lives in those addresses may be executed by the CPU and read. If we try to write to the`.text` section, we get an access violation. We’re simply not allowed to do this when the page isn’t marked with the `write` flag.

### Changing page protections with VirtualProtect and VirtualProtectEx

Before we can write to the page, we need to change its protection. Windows provides two APIs for this: `VirtualProtect` \[3\] changes page protections in the calling process, and `VirtualProtectEx` \[4\] can do the same in another process. To make the page writable while keeping it executable, we set its protection to `PAGE_EXECUTE_READWRITE`.

Take, for example, this code that tries to overwrite the start of the function `someFunction` with the byte `0xC3`. Recall that code which we write in a program resides in the `.text` section and is protected as `execute` and `read` only:

#include <stdio.h> #include <stdint.h> #include <Windows.h> void someFunction(void) { printf("This is a function\\n"); return; } int main(void) { uint8_t retInstruction = 0xC3; memcpy(&someFunction, &retInstruction, 1); someFunction(); printf("Program finished!\\n"); return 0; }

When we run this, we get an `EXCEPTION_ACCESS_VIOLATION`, and the program crashes, as demonstrated:

![x64dbg reporting EXCEPTION\_ACCESS\_VIOLATION when writing to .text without calling VirtualProtect](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ccb6ad1b83dbebd.png)

This time, we call `VirtualProtect` on a one-byte range at the start of `someFunction`. Windows changes the protection of every page that the range touches. In this example, that’s one page, typically 4 KiB on x64.

Before we demonstrate this, we should ask why we’re patching the function with the byte value `0xC3`. In x86 CPUs, the instruction that’s represented by the `0xC3` byte is `ret`, which tells the CPU to return from the current function. If our code now runs without crashing, the first byte of `someFunction` will be executed, where the CPU will return from the function before it can print the string `“This is a function”`:

void someFunction(void) { printf("This is a function\\n"); return; } int main(void) { DWORD previous = 0; uint8_t retInstruction = 0xC3; VirtualProtect(&someFunction, sizeof(retInstruction), PAGE_EXECUTE_READWRITE, &previous); memcpy(&someFunction, &retInstruction, 1); someFunction(); printf("Program finished!\\n"); return 0; }

If we run this now, it prints only `“` `Program finished!``”`:

![Console output showing only Program finished after the patched function returns early](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/59fd056cd30b4ec2.png)

So, what exactly happened to this line of code `printf("This is a function\n")`? To zoom in on this, we run the program again in x64dbg and inspect this function before our program starts running:

![x64dbg disassembly of someFunction before patching, showing the printf call and the ret instruction](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eafac4cb7fbdebca.png)

We see the function entry in the red box, and the yellow box depicts the function’s internals (that is, calling the `printf` function). Finally, note the `ret` instruction, which corresponds to our `return` keyword in the C code we wrote. (The byte `C3` is in the column to the left of the `ret` instruction.)

So, if we set a breakpoint in our main function, after we’ve called `VirtualProtect` and after we’ve called `memcpy` to overwrite the start of `someFunction` with the instruction `0xC3`, and then reexamine the `someFunction` routine:

![x64dbg showing byte C3 decoded as ret at the first instruction of the patched someFunction](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/420606be12125341.png)

As you can see, we successfully wrote the byte that tells the CPU to return from the function to the start of the routine. And this explains why we never saw `“` `This is a function` `“` print to our console. The patched function returned before it reached `printf`.

## How malware tampers with ETW by patching ntdll.dll

Some EDR products change page protections to install hooks that let them inspect function arguments or log calls.

Malware can use the same technique to make a function return early, as we did in the example above. One place we see this is in attempts to interfere with Event Tracing for Windows \[5\] (ETW). ETW allows Windows components and applications to emit events that security products can collect. For example, an in-process domain name system (DNS) lookup can produce an event with details of the request.

`ntdll.dll` exposes native Windows routines, including system call stubs that allow user-mode code to request services from the kernel. One of these routines, `NtTraceEvent`, is used to submit trace events. By patching it to return early, malware can suppress events that would normally pass through that routine. We observed this in [our research into TELEPUZ](https://www.elastic.co/security-labs/threat-command/telepuz-maas-malware-clickfix).

As part of malicious behavior protection, Elastic Defend can alert analysts when `VirtualProtect` events target specific functions, such as `NtTraceEvent`. We track page protection changes at certain functions as a signal for possible tampering. It was this premise which we set out to test against our own product.

In our test, making a protection change from a large offset from the function we wanted to tamper with made the function writable without triggering the alert that we expected. Why did the starting address matter if the same function became writable either way? We wanted the sensor to capture when a protection change made code in `ntdll.dll` ’s`.text` section writable, even when the function-specific alert stayed quiet.

## How to investigate Windows code tampering in ntdll.dll

Elastic Defend 9.7 adds telemetry for page protection changes that target the `.text` section of `ntdll.dll`. This sits alongside existing rules in Defend's rule engine, including NTDLL unhooking and NTDLL memory protection changes, and writes to these functions via WriteVirtualMemory.

### The process.Ext.api.metadata.target_section field

The sensor now records the target section (currently limited to `.text` only) in `process.Ext.api.metadata.target_section` on `VirtualProtect` and `VirtualProtectEx` events. You can use this field to build detections for changes that make executable code in `ntdll.dll` writable. Here, you can expect to find the value`.text` when that section is targeted.

This enrichment is enabled by default in the platform. You can disable it, if you wish, by writing the value `false` in your Advanced Policy setting: `windows.advanced.events.system_dll_enrichment`.

### Triaging a protection change in ntdll.dll's.text section

When a process makes part of `ntdll.dll` ’s `.text` section writable:

1.  Check which process requested the change.
    
2.  Rule out expected sources. Security software, network monitoring tools, and application compatibility components can do this legitimately.
    
3.  Where call stack information is available, check the calling module to help you decide whether the activity fits your environment.
    

To demonstrate this behavior, we used a controlled test that changed the protection of a memory range containing `NtTraceEvent`. The request began some distance before the function and covered a range that included it. This made the function’s code writable, allowing our test program to replace its first instruction with `ret`.

Windows splits memory into “pages” (typically 4 KiB). Like pages in a book contain the words of the author, memory pages contain data. When an address is supplied to a `VirtualProtect` API call, the operating system doesn’t just allow you to write to those bytes in isolation. Instead, it changes the permissions of the entire page which holds that function. The implication is that so long as we target the same page where `NtTraceEvent` is present, we can tamper with it. Even a protection change of 1 byte on the same page is enough to allow us to tamper with the function.

### Reproducing the test: Patching NtTraceEvent with ret

The following program reproduces our controlled test:

#include <stdint.h> #include <stdio.h> #include <Windows.h> int main(void) { HMODULE hMod = GetModuleHandleA("ntdll.dll"); if (NULL == hMod) { printf("Could not find module.\\n"); return 1; } FARPROC address = GetProcAddress(hMod, "NtTraceEvent"); if (NULL == address) { printf("Could not find address.\\n"); return 1; } const uint8_t retInstruction = 0xC3; DWORD previous = 0; FARPROC offsetTarget = ((uint8_t\*) address - 0x100); size_t distance = (size_t)address - (size_t)offsetTarget + sizeof(retInstruction) + 0x30; VirtualProtect(offsetTarget, distance, PAGE_EXECUTE_READWRITE, &previous); memcpy(address, &retInstruction, 1); // restore the original protection VirtualProtect(offsetTarget, distance, PAGE_EXECUTE_READ, &previous); printf("Patched NtTraceEvent with a ret!"); return 0; }

We verified the modification in x64dbg by pausing the program before it exited. The disassembly shows `ret` at the function’s entry point, confirming that the patch was applied:

![x64dbg showing byte C3 decoded as ret at the first instruction of NtTraceEvent in ntdll.dll](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e18dc3e8abbb4ff5.png)

And, with our new logic, even though the bypass means that we don’t specifically alert on the fact that `NtTraceEvent` was tampered with, we do now report the new `process.Ext.api.metadata.target_section : “.text”`, which analysts can check alongside the requested protection and calling process:

![Kibana VirtualProtect event with process.Ext.api.metadata.target\_section set to .text in Elastic Defend](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8924fb7da5535548.png)

We started by asking why the address where a protection change began mattered when the same function became writable either way. With Elastic Defend 9.7, analysts can see whether the `.text` section was targeted. This gives you a way to investigate the kind of change that prompted this research, even when the function-specific alert stays quiet.
