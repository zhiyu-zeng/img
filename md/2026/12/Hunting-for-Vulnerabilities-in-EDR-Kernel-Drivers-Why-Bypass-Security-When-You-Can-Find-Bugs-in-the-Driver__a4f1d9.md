---
title: "Hunting for Vulnerabilities in EDR Kernel Drivers: Why Bypass Security When You Can Find Bugs in the Driver?"
source: https://whiteknightlabs.com/2026/12/11/hunting-for-vulnerabilities-in-edr-kernel-drivers-why-bypass-security-when-you-can-find-bugs-in-the-driver/
source_host: whiteknightlabs.com
clip_date: 2026-12-12T02:54:25+08:00
trace_id: 8a8bf5db-9ae3-4741-998e-8d18caae53db
content_hash: 2ea1bc94809f3c43ef7e419151fcc9bc9d399f9f2424d15dc5eb7881cf51ee50
status: synced
tags: []
series: null
feed_source: White Knight Labs·UEFI/红队
ai_summary: null
ai_summary_style: null
images_status:
  total: 17
  succeeded: 17
  failed_urls: []
notion_page_id: 43375244-d011-812b-bc06-f0cfe0490c61
ioc: null
---

When researchers encounter Endpoint Detection and Response (EDR) solutions, the common approach is often to explore detection bypasses, user-mode hook evasion, or techniques to interfere with security telemetry. However, there is another perspective worth exploring: Why try to bypass security software when you can examine the security of the software itself? EDR solutions, antivirus engines, and other endpoint security products rely heavily on kernel-mode drivers to interact with critical operating system components. Operating at Ring 0 gives these drivers highly privileged access, making their implementation an important area for security research.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/1-Attak-path-1024x572.png)

Attack path cycle

In this research, we will take a different approach by auditing the kernel-mode components of security products to identify potential vulnerabilities. We will use **Semgrep** to develop and apply custom rules that identify suspicious functions, unsafe coding patterns, and common implementation mistakes across driver code. However, static analysis is only the starting point. Each finding requires deeper investigation, tracing the relevant code paths, understanding the surrounding logic, and determining whether the identified weakness can lead to a genuine security impact. We will not develop fully weaponized exploits or build exploitation frameworks; instead, we will create minimal proof-of-concept (PoC) programs that use controlled test data, such as 0x41414141, to verify whether a suspected vulnerability is genuinely present and reproducible.

**Setting Up the Antivirus Research Environment**

Next, we will visit the official website of the antivirus vendor and download its security product. The selected antivirus solution offers a trial period of approximately 5–10 days, which is sufficient for setting up our research environment and examining its components.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8994c80c629a72e0.png)

AV/EDR kernel driver

Once the installation package is downloaded and installed, we will collect the kernel-mode drivers associated with the product and organize them in a dedicated directory for further analysis. Since these drivers are digitally signed by the vendor, we can also verify their signatures and publisher information before proceeding with static analysis and vulnerability research.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8bf2009078ad1493.png)

Signed driver

Since we are working with a recently updated driver version, our objective is to examine its current implementation for security weaknesses that may have been overlooked, including potential vulnerabilities that have not yet been publicly reported or addressed.

(**Note:** Vendor and driver names are anonymized for legal and responsible disclosure reasons.)

**What is a Windows Mini-Filter Driver?**

A mini-filter driver is a kernel-mode driver in Windows that allows developers to monitor and interact with file-system operations such as opening, reading, writing, and creating files. Windows provides the filter manager (FltMgr.sys) framework to simplify the development and management of these drivers.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/4-Mini-Filter-1024x576.png)

Mini-filter driver

Mini-filter drivers are commonly used in antivirus and Endpoint Detection and Response (EDR) products to monitor file activity, identify suspicious behavior, and help prevent potentially harmful operations. They operate alongside the Windows Filter Manager, which manages communication between file-system filter drivers and the Windows I/O system.

**Loading the Mini-Filter Driver Using OSR Loader**

Before analyzing the mini-filter driver, we first need to load it into the Windows kernel. For this purpose, we use **OSR Loader**, which provides a graphical interface for managing and loading Windows drivers. We select the **Mini-Filter** driver type, specify the driver file (`.sys`), and configure the filter altitude as `23000` for our lab environment.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f6bb6873a7295469.png)

Kernel mini-filter driver loading by OSR loader

The altitude determines the mini-filter’s position in the file-system filter stack relative to other registered filters. Once the required settings are configured, we load the driver so that Windows Filter Manager can register and manage the mini-filter.

**Loading the Driver into IDA for Static Analysis**

Now that we have successfully loaded the driver, the next step is to open it in IDA Pro /GHIDRA and begin decompiling its code. I generally prefer starting with smaller drivers or components that we have already identified and loaded, as they are often easier to navigate, reverse engineer, and audit efficiently.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/6-laoding-Driver-and-ito-ida-1024x496.png)

Loading driver into IDA and decompiling it

User Ctrl F5 to decompile The Pseudocode This helps us understand the driver’s internal functionality without getting overwhelmed by a large codebase. We will examine the decompiled functions, identify interesting operations, and look for potentially vulnerable code paths that we can investigate further.

**Why Use Semgrep Instead of Manually Reviewing Every Function?**

Manually reviewing every function in a large kernel driver can be time-consuming, especially when dealing with thousands of lines of code. To make this process more efficient, I use Semgrep, a static analysis tool that allows us to search source code for potentially vulnerable coding patterns using custom rules. Instead of inspecting every function individually, we can define patterns that identify suspicious operations and narrow down the areas that require further investigation.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/7-Semgrep-Tool-1024x485.png)

SemGrep Tool

For this research, I installed Semgrep on Windows and developed custom rules targeting potentially unsafe memory operations and other vulnerable coding patterns. These rules help identify interesting code locations that can then be investigated through reverse engineering and manual analysis. You can find more info about this at [https://docs.semgrep.dev/introduction](https://docs.semgrep.dev/introduction).

**Applying Custom Semgrep Rules to Identify Vulnerable Code Patterns**

Rather than relying entirely on predefined static-analysis rules, we will apply custom Semgrep rules that I have developed based on different vulnerability classes. I currently have more than 150 custom rules covering various potentially dangerous coding patterns.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/297a1a938fcc02ed.png)

Sempgrep Simple Memmove Rule

Semgrep rule that searches for memmove() calls across C and C++ source files. The rule identifies locations where data is copied from a source buffer into a destination buffer and highlights them for further manual review. Pay particular attention to the copy-size argument, destination buffer capacity, and whether the input length is properly validated before the operation. This approach helps narrow down potentially interesting code paths during vulnerability research, although detecting a memmove() call alone does not establish a vulnerability.

**Scanning the Decompiled Code with Custom Semgrep Rules**

Now, we will navigate to the location where we have saved the complete decompiled pseudocode generated earlier. Once there, we will run our custom Semgrep rules against the available code to identify functions and specific lines that match our predefined vulnerability patterns. We will Use this command semgrep scan –config oobw.yaml Bxxxx.sys.c.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/9-Scanning-with-custom-rules-1-1024x472.png)

Scanning with custom rules of semgrep

The custom Semgrep rule identified **five** memmove() **call sites** in BkpDrv.sys.c, located at lines 411, 454, 539, 589, and 941. Each result highlights a memory-copy operation that deserves manual review, particularly regarding source length, destination capacity, and input validation. The findings at lines **539 and 589** are especially interesting because they involve copying user-supplied input using v4 as the copy length. These locations are worth investigating further to determine whether the driver performs an unchecked copy that could lead to an out-of-bounds write.

**Investigating the Identified Function in IDA Pro**

After running our custom Semgrep rules, we have identified an interesting code location that matches our memory-copy pattern. The function responsible for this operation is MessageNotifyCallback. We will now return to IDA Pro, locate this function, and examine its decompiled pseudocode in detail.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b0ce38249945404f.png)

Vulnerable function

Our focus will be on understanding how the function processes its input, how the loop advances the destination pointer, and how the memmove() operation handles the copied data. This is where we move from automated pattern detection to manual reverse engineering to determine whether the identified code contains an actual vulnerability.

**Understanding MessageNotifyCallback**

Before looking to Vulnerabline, we need to first understand that MessageNotifyCallback is a callback registered by a Windows Mini-Filter Driver to receive messages from user-mode applications through a filter manager communication port.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/11-Simple-Understanding-MessageNotifycallback-1024x683.png)

Simple Understanding MessageNotifyCallback

When an application sends a message using FilterSendMessage(), Filter Manager invokes this callback and provides the input buffer and its length. In this function, the driver examines the first DWORD of the input buffer to determine which command to process. Depending on the command, it initializes a destination buffer, examines a UTF-16 string, and performs additional processing.

**Exact vulnerability: Incorrect memmove() length causes a potential out-of-bounds write**

In Case 1, the driver first initializes the destination buffer string with 0x800 bytes using memset(). It then advances the InputBuffer pointer by one DWORD (4 bytes) to skip the command value and locate the UTF-16 payload.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3e39d44025069ae4.png)

Vulnerable line

The issue occurs when the driver calls memmove(&String, InputBuffer, v4). The variable v4 still holds the original \`InputBufferLength\`, which includes the four-byte command field. However, the source pointer has already advanced past those four bytes. As a result, the driver uses the original message length instead of the remaining payload length. This creates an incorrect copy-length calculation. The copy can read beyond the supplied input buffer and, if the actual destination object is limited to 0x800 bytes, can also write beyond its boundary. The UTF-16 scan and its subsequent length check do not correct this copy-size issue because the memmove() operation uses v4 directly.

**Tracing the Identified Memory-Copy Operation**

To understand how user-mode input reaches MessageNotifyCallback, we can trace where the callback is registered inside the driver’s initialization routine.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/12-tracing-x-refrence-1024x537.png)

Calling the X reference

The driver uses FltCreateCommunicationPort() to create a Filter Manager communication port. During this call, it registers three callback routines: ConnectNotifyCallback, DisconnectNotifyCallback, and MessageNotifyCallback. The third callback is particularly important because it handles messages received from user-mode applications.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5c8056876f9610d9.png)

Communication port registration and user-mode entry point

The MessageNotifyCallback function is supplied as the message-notification callback. When a user-mode application sends a message through the communication port using FilterSendMessage(), Filter Manager invokes this callback and passes the message buffer and its length.

For our analysis, this gives us a clear path to the vulnerable function. Rather than relying only on internal driver calls, we can use the documented user-mode Filter Manager API, `FilterConnectCommunicationPort()`, to establish a connection and `FilterSendMessage()` to supply a controlled input buffer. This allows us to investigate whether user-controlled message data reaches the incorrect `memmove()` length calculation in Case 1.

**Proof of Concept: Sending User-Controlled Data to the Vulnerable Callback**

To validate the vulnerable code path, we developed a small C++ proof of concept using the Windows Filter Manager user-mode API. The PoC first calls FilterConnectCommunicationPort() to establish a connection with the mini-filter’s communication port. After successfully connecting, it constructs a controlled input buffer containing a four-byte command value (`1`) followed by a UTF-16 test string. We then use FilterSendMessage() to send this buffer to the driver. This causes Filter Manager to invoke the registered MessageNotifyCallback, allowing us to reach the string-processing branch (Case 1).

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/14-poc-1024x745.png)

Small demo to validate it

For the test, the input buffer is initialized with a total length of 0x804 bytes. The first four bytes contain the command, while the remaining 0x800 bytes form the payload region. The purpose is to observe how the callback handles the user-controlled input length when it advances the input pointer past the command field but continues using the original length in memmove().

This PoC helps validate the callback’s input handling and the incorrect copy-length calculation identified during static analysis.

**Setting a Breakpoint at the Vulnerable memmove() Call**

Before executing the PoC, we inspect the instructions at `BkpDrv+0x17d5` using the WinDbg disassembly command `u`. This address identifies the `call` instruction that invokes the helper routine at `Bxxxx+0x1ed0`, which performs the memory-copy operation corresponding to the vulnerable memmove() call.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b97f34460d4e3acb.png)

Disassemble The vulnerable line in windbg

Our main objective is to observe the arguments passed to the memory-copy routine before it executes. Therefore, we set a breakpoint at Bxxxx+0x17d5. When the PoC triggers MessageNotifyCallback and execution reaches this instruction, we can inspect the destination address, source address, and copy length using the CPU registers. This allows us to verify whether the user-controlled message length reaches the vulnerable copy operation with the incorrect value.

**Runtime Validation Using WinDbg**

After setting the breakpoint at Bxxxx+0x17d5, we executed our PoC to send the crafted message through the Filter Manager communication port. The breakpoint was successfully triggered, confirming that our input reached the MessageNotifyCallback function and execution arrived at the memory-copy operation.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac7d914e9a8c96b0.png)

WinDbg runtime validation of the vulnerable copy operation

We then used the WinDbg r command to inspect the CPU registers and identify the arguments passed to the copy routine. The RCX register contained the destination address, while RDX pointed to our user-controlled input buffer. Most importantly, the R8 register contained 0x804, confirming that the driver was still using the original message length for the copy operation instead of the remaining payload length after skipping the four-byte command field.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8309769fd8bcf098.png)

Visual explanation

To verify the contents of the source buffer, we used `du @rdx`, which displayed our UTF-16 test string, **wrench.sysishere**. This confirmed that the crafted string was present at the source address when execution reached the vulnerable memmove() call. With these observations, we successfully demonstrated that our PoC could reach the Case 1 code path and deliver user-controlled data with the incorrect copy length. This validates the suspected length-handling flaw at runtime, although confirming an actual out-of-bounds write still requires establishing the destination object’s allocated size.

**Runtime Validation: Kernel Crash with Bugcheck 0xBE**

To further validate the suspected memory-handling issue, we increased the PoC message length to0x1804 bytes**.** During execution, the driver processed the message through its Filter Manager communication port and reached the vulnerable memory-copy operation. As identified during static analysis, the source pointer had already advanced by four bytes to skip the command header, while the original input length was still used as the copy size. This resulted in an incorrect length calculation, causing the copy routine to request more data than remained in the supplied input buffer.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/785332b484c55eea.png)

Changed size to 1804

Following this operation, the target system encountered a kernel bugcheck: 0xBE (ATTEMPTED_WRITE_TO_READONLY_MEMORY). The WinDbg analysis identified \`BXXXX.sys\` as the faulting driver, with the stack trace showing execution through FLTMGR!FltpFilterMessage and the driver’s callback path, including **BXXXX+0x17da** and **BXXX+0x20bc**. This demonstrates that the crafted message reached the driver’s message-processing routine and that processing it resulted in an attempted write to protected memory.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d9ff1800691a7d98.png)

Crash analysis of call stack

The crash resulted in a kernel bug check, and we observed the system display a Blue Screen of Death (BSOD). This provides runtime evidence of a serious memory-safety issue associated with the message-processing path. However, the exact relationship between the incorrect copy length and the attempted write should be confirmed through instruction-level analysis of the faulting code before attributing the entire crash to a specific out-of-bounds write.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cf56d7bee1c45889.png)

Blue screen of death

I would frame the conclusion around responsible vulnerability research, not weaponization. The key message is that studying an EDR’s internal code and validating unsafe memory-handling paths is more valuable than focusing only on bypass techniques.

**Finding Another Potential Memory Bug in the Same EDR/AV Product**

We have found another interesting memory-safety issue while researching the same EDR/AV product. As before, the objective here is not to weaponize a PoC, bypass security controls, or develop an exploit. We are simply exploring memory-handling bugs inside security products and understanding how these issues can be identified through static analysis and debugging. This time, I started with my own Semgrep rule, which searches for potentially unsafe uses of functions such as memmove. The rule generated several matches across the code, but one result caught my attention:

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/21-1024x637.png)

Semgrep rule scan result

When I examined this function in IDA, the destination appeared as word_22690. There was no immediately obvious information in the decompiled line explaining the actual buffer capacity or whether the copy length was properly validated.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/22-Vulnerbale-line-1024x659.png)

Finding the vulnerable line and function name

I then opened IDA to locate the suspicious line and identify the function containing it. We can see that the function is named MessageNotifyCallback. Interestingly, the decompiler displayed the destination as word_22690, but in the actual IDA disassembly, we can trace it as the destination address.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/23-1024x390.png)

Investigating the vulnerable function name

Sometimes, decompiler output uses automatically assigned variable names, so we need to verify how those references are used in the disassembly rather than relying on the displayed name alone.

**Identifying a Potential Kernel-Mode Out-of-Bounds Write in MessageNotifyCallback**

The potential bug is in the MessageNotifyCallback function, specifically in the command-5 processing branch. The driver receives InputBuffer and InputBufferLength from user mode, meaning the input data and its length are user-controlled. It then copies data from InputBuffer + 1 into the kernel-mode destination Dst using memmove.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/24-1024x629.png)

Unchecked user-controlled length in memmove

Although Dst is cleared using sizeof(Dst), the copy operation uses `v6`, which was assigned directly from InputBufferLength, without an apparent check to ensure that the requested copy length fits within the destination buffer. If a user-mode application supplies an input length larger than the destination capacity, the driver may write beyond the allocated buffer, resulting in a **potential kernel-mode out-of-bounds write****.**

**Cross-Referencing MessageNotifyCallback**

Next, we will use IDA’s X (cross-references) function to check where MessageNotifyCallback is referenced and how it is registered. Looking at the function itself, we have not identified any visible validation of the input length against the destination buffer’s capacity before the memmove operation.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/25-Xrefrence-1024x397.png)

X Reference of Function

When we press the X key on the function, IDA shows its cross-references. We can see that MessageNotifyCallback is referenced from the driver’s initialization path, just as we observed in the previous bug. This is the same registration pattern: the driver registers the callback so that it can receive messages from user mode through its communication port.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cad8a3453770a1e1.png)

FltCreateCommincation port caller

This helps us establish how the callback is connected to the driver’s execution flow. It does not, by itself, prove the vulnerability, but it gives us the registration context for the function we are investigating.

We have just demonstrated another example of how a simple Semgrep rule can help narrow down interesting locations in a large driver and guide further vulnerability research.

**Understanding the Command-5 Execution Path**

Before moving forward, we need to understand which condition leads us to the suspicious memmove operation. As we can see, the function first reads the command value from InputBuffer and stores it in v9. It then performs three consecutive subtraction operations, reducing the value by 1 each time.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/510ca488a472c1bc.png)

If condition here satisfaction

For our analysis, we are interested in command value 5. When the function receives this value, the calculations are:

1.  v9 = 5
2.  v10 = 5 – 1 = 4
3.  v11 = 4 – 1 = 3
4.  v12 = 3 – 1 = 2

Now we reach the final condition, if (v12 == 2). Since the calculated value is 2, the condition is satisfied, and execution enters this branch. This is the path we want to examine because it leads directly to the memset and memmove operations identified earlier. We can now focus our analysis on how the input length is handled in this specific command path.

**Preparing the Proof-of-Concept**

For this demonstration, we have prepared a small user-mode PoC that connects to the driver’s Filter Manager communication port and sends a message using command value 5. The input buffer is initialized with 0x41 (A) bytes, and the command value is copied into its first four bytes. The PoC also allocates an output buffer to receive any response from the driver.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/28-poc-1024x747.png)

PoC demo

The purpose of this demonstration is to examine how the driver processes the supplied input length. The suspicious code appears to clear a destination buffer of 0x800 bytes and then pass the original input length to memmove. We have prepared an oversized test input to investigate this mismatch, but we will use WinDbg breakpoints to inspect the execution path and the arguments passed to the memory-copy routine, rather than relying on a crash as proof.

**Setting Up WinDbg Without PDB Symbols**

In this case, we don’t have PDB symbols or additional debugging information available for the driver. Therefore, we will use its runtime base address as our starting point. We can identify the loaded module’s base address in WinDbg and use it to calculate the relevant function offsets. We will then rebase the driver in IDA, using that base address so that the addresses displayed in IDA match the runtime addresses in WinDbg.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/29-breakpoint-1024x365.png)

Rebasing the driver in IDA and preparing the WinDbg breakpoint

This makes it easier to correlate the disassembly with the live debugging session and set a breakpoint at the function we want to investigate. Our first objective is simply to confirm that execution reaches the suspected vulnerable function.

**Verifying the Breakpoint Hit**

Now we will run our PoC and observe the execution in WinDbg. If everything is configured correctly, the debugger should break at the address where we placed our breakpoint inside the suspected function. This confirms that our PoC successfully reaches the target function and that we are examining the intended execution path.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/30-verify-the-break-point-1024x385.png)

Verifying that the PoC reaches the target function in WinDbg

Hitting the breakpoint is our first validation step. It confirms that the callback is being executed. We can then inspect the relevant instructions and function arguments to understand how the driver handles the input buffer and its length.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/31-Breakpoint-sucessfuly-1024x160.png)

First breakpoint hit successfully

As we can see in the screenshot above our breakpoint has been hit successfully inside the suspected vulnerable function. This confirms that our PoC reaches the target function and that we are following the expected execution path. We can now move forward with examining the function arguments and the memory-copy operation.

**Setting a Breakpoint on the Suspected memmove Instruction**

At this stage, we have identified the suspicious memory-copy operation in IDA, but we still need to confirm that our PoC reaches this exact instruction during execution. To do that, we will use the address corresponding to the call instruction identified in the WinDbg disassembly: xxxxrotxx+0x2311.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/32-memoveBreakpoint-1024x333.png)

Mapping the memmove call in IDA to the WinDbg breakpoint at nxxxxx64+0x2311

As shown in IDA, this instruction corresponds to the call to the memory-copy helper (memmove). We use the module-relative offset 0x2311 because it identifies the instruction within the driver, regardless of where the driver is loaded in memory. We can therefore set a breakpoint at this location in WinDbg and check whether execution reaches it. If the breakpoint hits, we have confirmed that our PoC reaches the suspected copy operation.

**Successfully Reaching the memmove Call**

As we can see in the WinDbg output below, our breakpoint has been hit successfully at xxxxx+0x2311. This is the exact instruction we identified in IDA as the call to the memory-copy helper. This confirms that our PoC has reached the suspected memmove operation. We can now examine the arguments being passed to it.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/33-register-value-1024x307.png)

WinDbg register values at the memmove call breakpoint showing the destination, source, and copy length

Let’s understand the important register values:

|     |     |     |
| --- | --- | --- |
| Register | Value | Meaning |
| RCX | fffff8055acf2690 | Destination buffer |
| RDX | 000001d71321ed64 | Source buffer |
| R8  | 0x3000 | Copy length |
| RSI | 0x3000 | Original input length |
| RDI | 000001d71321ed60 | Original input buffer |
| R12 | fffff8055acf2690 | Destination buffer address |

The important observation here is that R8 contains 0x3000, which is the length passed to the memory-copy routine. Meanwhile, the earlier disassembly showed that the destination buffer was initialized with 0x800 bytes.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1859783d697e040a.png)

Explanation in a visual way

This gives us an important point to investigate: the copy length is larger than the size used to initialize the destination buffer.

**Observing the Kernel Crash During the Memory-Copy Operation**

Finally, we can observe that the test resulted in a kernel crash. WinDbg reports the bugcheck ATTEMPTED_WRITE_TO_READONLY_MEMORY (0xBE), indicating that the driver attempted to write to a read-only memory address.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/35-bsod-1024x414.png)

Blue Screen of Death (BSOD)

The most interesting part is the relationship between the destination address and the faulting address. At our breakpoint, we recorded the destination as fffff8055acf2690 and the copy length as 0x3000. The crash report identifies the attempted write address as fffff8055acf5688. The difference between these addresses is 0x2FF8, placing the faulting address near the end of the requested copy range. The stack also shows xxxxx64+0x2b9e as the faulting location, with xxxxx+0x2316 as the return address from the call at our breakpoint This is strong evidence that the memory-copy path encountered an invalid write while processing our input. Combined with the earlier observation that the destination was cleared using a length of 0x800, it supports our suspected out-of-bounds write.

**Bonus Research: A Kernel-Level BSOD in Email Protection Kernel Driver**

While analyzing this email-protection product, I manually investigated an additional kernel driver used by its protection mechanism. This is not a mini-filter driver, and during my analysis I identified a bug that can potentially result in a system crash (BSOD). This is not an exploit, nor am I claiming code execution or privilege escalation the impact is availability.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/36-bonous-research-1024x432.png)

Small attack path

Now imagine an organization running this AV with its email-protection component active: an attacker sends an email that reaches the vulnerable processing path, potentially causing the endpoint to crash or BSOD. If triggerable by a low-privileged user, this becomes an interesting attack surface to investigate. A security product designed to protect endpoints should not become a source of system instability itself. This was found through manual driver analysis, not fuzzing or an automated scanner.

**Double IRP Completion Bug**

An IRP (I/O Request Packet) is a data structure used by Windows to represent an I/O request sent to a driver. Once the driver finishes processing the request, it signals completion using IoCompleteRequest(). A double IRP completion bug occurs when a driver calls IoCompleteRequest() more than once on the same IRP, potentially resulting in memory corruption or a system crash (BSOD).

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/37-eamil-protection-1024x362.png)

Double IRP completion how two completion paths can crash the system

For example, one code path completes the IRP, but another code path also attempts to complete that same IRP. This violates the expected IRP lifecycle and can result in memory corruption, invalid state handling, or a kernel crash (BSOD). The important point is that the same IRP must not be completed twice.

**Analyzing the IRP Completion Path — What Happens When MasterIrp Is NULL?**

In this function, sub_140001FCC, the important assignment is MasterIrp = a2->AssociatedIrp.MasterIrp. The code then checks whether MasterIrp is valid. If it is NULL, the if (MasterIrp) block is skipped entirely, and execution continues to the final error-handling path.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/38-first-irp-1024x280.png)

First IRP competition

There, the driver sets a2->IoStatus.Status to 0xC0000001? Actually, the value -1073741823 is STATUS_INVALID_DEVICE_REQUEST (0xC000001F), then calls IofCompleteRequest(a2, 0) and returns that status. So **the NULL** MasterIrp **path reaches IRP completion.**

**Does this Prove a Double IRP Completion Bug?**

No. We can see one completion call in this function, but the other branches return without calling IofCompleteRequest.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/39-Xrefernce-1024x493.png)

X reference to first IRP completions

Next, I checked the cross-references to identify which routine calls this function. As shown in the image Above, sub_140001FCC is called by sub_140001950. This gives us the next point of investigation: understanding how the caller handles the IRP and whether it performs any additional completion operations.

**Tracing the Caller Identifying a Potential Double IRP Completion**

Next, I followed the execution into sub_140001950, where we can see that it calls sub_140001FCC(a1, a2) and receives its return status in DeviceObjectPointer. The interesting part is what happens afterward: regardless of whether the returned status is negative, execution eventually reaches LABEL_33.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/40-lab33-1024x220.png)

NEGATIVE STATUS GO TO LABEL_33

At this label, the caller updates a2->IoStatus.Status and calls IofCompleteRequest(a2, 0).

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/Double-irp-1024x318.png)

Double IRP competition

Now connect this with our previous analysis. When MasterIrp is NULL, sub_140001FCC already completes the IRP before returning. However, execution then continues in the caller and reaches LABEL_33, where IofCompleteRequest is called again on the same IRP. This results in a **double IRP completion**, potentially triggering a system crash (BSOD). The image below provides a simplified illustration of the double IRP completion issue, highlighting the two vulnerable functions involved and showing how the same IRP is completed twice.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e96d733a46660b1e.png)

Vulnerable double IRP bug

This reveals a potential double IRP completion path involving the same IRP (a2). The next step is to validate this execution path in kernel debugging and determine whether it can produce a reproducible BSOD.

**Proof of Concept Triggering the Driver Through User Mode**

To validate whether this issue is reachable from user mode, I wrote a small C++ PoC that communicates directly with the exxxx device using CreateFileW() and DeviceIoControl(). The interesting part is that the PoC opens the device with zero desired access and submits IOCTL 0x222000 with zero-length input and output buffers. This allows us to investigate whether the driver exposes the relevant request-processing path without requiring administrator-level access or a custom kernel component.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/43-poc-1024x741.png)

Proof of Concept

The important detail is that this test does not require loading another driver or executing kernel code. Windows creates an I/O request and forwards it to the target driver’s dispatch routine through DeviceIoControl(). If the device’s security descriptor permits an ordinary user’s handle to be opened, and the IOCTL is accepted through its FILE_ANY_ACCESS access setting, a standard user may be able to reach the vulnerable code path. Combined with our earlier static analysis, this gives us a way to investigate whether the same IRP reaches both IofCompleteRequest() calls.

**Runtime Validation Tracing Both IRP Completion Paths**

The next step is to validate the suspected double-completion path through live kernel debugging. Static analysis suggests that when MasterIrp is NULL, sub_140001FCC reaches its own IofCompleteRequest() call before returning to its caller. I want to verify that this behavior actually occurs at runtime rather than relying solely on the decompiled code.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/44-first-irp-dissable-1024x200.png)

Disassembly the same line first IRP

During debugging, I will observe the IRP completion point inside sub_140001FCC and the subsequent completion logic at LABEL_33 inside sub_140001950.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/45-sceond-irp-1024x186.png)

Disassembly the same line second IRP

The objective is to establish whether the request reaches both completion sites and whether they operate on the same IRP. Now, we will run our PoC with the Normal user and see whether he can hit the breakpoints.

**Runtime Verification Reaching the Completion Paths as a Standard User**

With the PoC running under a standard, non-administrator account (graphicdrivera\\vboxuser), I monitored the driver in WinDbg. As shown in the screenshot, execution hit the breakpoints placed at the relevant locations inside exxxxx, including the completion path in the internal routine and the subsequent caller-side path. This confirms that the request from user mode reaches the monitored code locations under the tested account, rather than requiring an elevated process simply to reach them.

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/46-hitting-breakpoint-1024x187.png)

Hitting the breakpoint

This is an important validation step because it moves the finding beyond the suspected vulnerability identified during static analysis. Observing the execution at runtime provides evidence that the suspected code path is reachable, while breakpoint hits confirm that the relevant code is being executed.

**BSOD Analysis MULTIPLE_IRP_COMPLETE_REQUESTS (0x44)**

This crash dump confirms that Windows encountered a double IRP completion. The bugcheck 0x44 – MULTIPLE_IRP_COMPLETE_REQUESTS specifically indicates that a driver attempted to complete an IRP that had already been completed

![](https://whiteknightlabs.com/wp-content/uploads/2026/12/47-bsod-1024x302.png)

BSOD

In this dump, Windows identifies xxxxx.sys in the failure stack, with the crash occurring through the I/O completion machinery. This matches the suspected issue we identified during static analysis: the inner routine completes the IRP, and the caller subsequently reaches another completion call for that same request.

This double IRP completion bug is not exploitable in the sense of code execution or privilege escalation, nor do I have control over the outcome beyond triggering the crash. But it demonstrates something I enjoy about manually researching EDR and AV products: sometimes, digging into the driver reveals a simple bug with high-severity impact: a low-privileged user can trigger a kernel crash, bringing the entire system down..

**Conclusion: Research the Vulnerability, Not Just the Bypass**

The purpose of this research was not to weaponize the vulnerability or develop a technique to bypass EDR protection. It was to understand how security products handle input internally, identify potentially unsafe code paths, and validate whether those implementation flaws can affect system stability. This is one way vulnerability research begins: tracing an input from its entry point, following the control flow, identifying the vulnerable line, understanding the underlying programming mistake, and validating the behavior through controlled testing. In this case, the investigation revealed incorrect input-length handling in a kernel-mode memory-copy operation, which resulted in a system crash during testing.

My message to security researchers is simple: Don’t just focus on bypassing EDR. Study its internals, investigate its code paths, and look for vulnerabilities that have not yet been discovered. Instead of only asking how to evade a security product, ask whether the product itself contains a security flaw. I have already reported this finding to the vendor’s EDR team. However, at the time of writing, I have not yet received a response from the vendor. I am sharing this research to demonstrate the vulnerability-research process and encourage more researchers to look beyond bypass techniques and focus on finding and responsibly reporting security vulnerabilities in defensive products.

Don’t just learn how to bypass EDR. Learn how to find the vulnerabilities inside it.
