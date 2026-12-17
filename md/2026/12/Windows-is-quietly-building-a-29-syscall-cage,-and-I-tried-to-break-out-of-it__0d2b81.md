---
title: Windows is quietly building a 29 syscall cage, and I tried to break out of it
source: https://blog.himanshuanand.com/2026/12/windows-basic-process-trustedapp/
source_host: blog.himanshuanand.com
clip_date: 2026-12-17T10:44:01+08:00
trace_id: ceaba252-878e-4ccd-a31f-bc676fbf5c46
content_hash: 6ea472ac4009262340973eef07861c5cf65155ab41f960668d03c9d24026563e
status: synced
tags:
  - Windows逆向
  - 内核
series: null
feed_source: Himanshu Anand·内核/V8漏洞研究
ai_summary: Windows 正在试验一种只允许 29 个内核系统调用的 Basic Process 沙箱，但作者没能在测试中突破它；他得出的核心洞察是：关键问题在于 broker 交出了哪些句柄、授予了哪些权限。
ai_summary_style: key-points:weak
images_status:
  total: 14
  succeeded: 14
  failed_urls: []
notion_page_id: 43975244-d011-819b-83b2-ce09c71c3ab2
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> Windows 正在试验一种只允许 29 个内核系统调用的 Basic Process 沙箱，但作者没能在测试中突破它；他得出的核心洞察是：关键问题在于 broker 交出了哪些句柄、授予了哪些权限。
> 
> - **29 个调用的含义：** x64 预览版 29716.1001 的 `KiBasicServiceTable` 有 29 项（`NtBp*`，编号 0–28），其中 8 项用于等待与信号、7 项用于内存；没有“按路径打开文件”、访问注册表、创建进程或绘制窗口的入口。29 指可用请求的种类数，并不限制调用次数。
> - **能力来源：** 打开文件（`CreateFileW` 按名字）与读取文件（`ReadFile` 按句柄）被拆开，Basic 进程只能拿到 broker 传入的句柄；因此句柄的读写权限就决定了实际能力，更换权限无需更换调用表。
> - **表的选择与启动约束：** 内核创建进程时就会打上 Basic 标记，并据此选择服务表（新线程也继承该表）；启动时需由父进程逐个列出要继承的句柄，若笼统请求句柄继承会返回错误 87；DLL 由父进程准备为 image section 后传给子进程。
> - **Chromium 的 165 项差异：** 这只是用户态 API 列表，与内核系统调用不在同一层（API 可复用或多次触发 syscall，如 `GetLastError` 不进入内核）；该测试 README 明确说明它“不提供安全边界”。
> - **实测结论：** 60 万次请求、1.5 万次启动变体（946 次成功创建 Basic 子进程）均未发现逃逸；保留 AppContainer、低完整性、禁创建进程、CFG、禁动态代码等父进程限制；查询 `ProcessSubsystemInformation` 显示普通进程=0、Basic=2、`LsaIso.exe`=0，说明子系统号不等于隔离等级。
> - **TrustedApp 状态：** 第四子系统名，`tprtdll.dll` 为“Trusted App Runtime”，推测与 VBS/VTL1 trustlet 相关，但未观测到真实 type 3 进程，属未验证假设。

I went in looking for a way out of a Windows sandbox nd got stuck trying to print one line.

My little test program could ask Windows to write some text. I had forgotten to give it anywhere to write **to**.

![Will Poulter in We&rsquo;re the Millers: Wait, you guys are getting output?](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cea0823df52efa84.webp)

**TL;DR:** Windows is testing a way to run a program with just **29 kinds of requests** it can make to the kernel. One of those requests lets it read a file. None lets it pick a filename and open it. A more trusted program, called the **broker**, can open one file and pass it over with permission to read it.

That is **NtBasic**, also called Basic Process, nd my first attempt at printing had just given me a better explanation of it than a week of staring at function names. The idea behind this kind of sandbox is to limit the damage a program can do if something goes wrong inside it.

The other new name, **TrustedApp**, looks related to the way Windows protects sensitive work using virtualisation. I could run a Basic process in my lab, but I could not run a genuine TrustedApp.

I did not find a way out of the Basic sandbox in the tests below. I did find that asking *which file did the broker hand over, and with what rights?* told me a lot more about the sandbox than counting to 29.

**Jump to:** [The cat photo](#handles) · [The 29 calls](#calls) · [Chromium](#chromium) · [My VM results](#lab) · [TrustedApp](#trustedapp) · [Defenders](#defenders) · [Credits and reading](#reading)

## The two DLLs that started this

On 6 November, [@XenoPanther spotted a new folder](https://x.com/XenoPanther/status/2118787839207092657) in an earlier Windows preview. Under `System32\BasicProcess` were two files called `ben.dll` and `bpdll.dll`. If you are wondering who Ben is, the file description says “Basic Environment”, which was a little disappointing.

[Yarden Shafir connected the two files to the kernel](https://x.com/yarden_shafir/status/2130809822446862349) and [pointed out the two subsystem names and the 29 calls](https://x.com/yarden_shafir/status/2130815660834070545). [vx-underground shared an early walkthrough](https://x.com/vxunderground/status/2130926199756964237), and [HeeChan Kim (@heegong123)](https://x.com/heegong123) of [TeamH4C](https://h4c.team/en/posts/115) traced a file read all the way from the program to the kernel. That last example is what made the design click for me.

My own work was on the x64 edition of [Windows 11 Insider Preview 29716.1001](https://learn.microsoft.com/en-us/windows-insider/release-notes/experimental-future-platforms/preview-build-29716-1001), released on 4 December 2026 in the Experimental (Future Platforms) channel. Microsoft used its release notes to talk about connecting PCs over USB4. You can see why it took somebody poking around in System32 to get this conversation going.

## How can you read a file you cannot open?

Suppose you pick `cat.jpg` in a photo app nd it needs a little helper program to make a thumbnail. The helper needs the bytes of that one picture. It has no business going through all 8,000 pictures in Downloads, even if, statistically speaking, those are also cats.

![Woman Yelling at a Cat: I need access to all 8,000 photos! Smudge replies: You get one cat.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b5ed43b5fa13e480.webp)

On Windows, opening a file and reading it are two separate jobs. You can see the distinction in the very first argument of two ordinary Windows functions:

-   [`CreateFileW`](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-createfilew) takes the **name** of a file, such as `C:\Pictures\cat.jpg`. Despite the name, it is also how you would open a file that already exists.
-   [`ReadFile`](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-readfile) takes a **handle**, a reference to something that is already open. The handle has to allow reading for the request to work.

If a librarian hands you a book, you can read the book without getting a set of keys to the library. A [Windows handle](https://learn.microsoft.com/en-us/windows/win32/sysinfo/handles-and-objects) is a bit more precise than that, because Windows can also keep you from scribbling in the margins.

In our imaginary photo app, the broker opens the picture for reading and gives the helper a handle. The helper can now read the picture, make the thumbnail in memory and send the result back through a pipe, which is just a channel between the two programs. It never needs to know where you keep your photos.

![A filename alone cannot be opened by a Basic process. A read-only handle lets it read the photo, while a read-write handle also allows changes.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e0699d6de23d1223.svg) *Same program, same 29 calls, three different answers depending on what the broker handed over.*

That was the mistake in my first program, except my missing handle was for [standard output](https://learn.microsoft.com/en-us/windows/console/getstdhandle), the place a console program normally sends its text. I was so used to Windows sorting that out for me that I had stopped thinking of it as a resource.

## Where the number 29 comes from

A **process** is a running instance of a program, and a **thread** is the part that actually executes its instructions. Most of your program runs in [user mode](https://learn.microsoft.com/en-us/windows-hardware/drivers/gettingstarted/user-mode-and-kernel-mode), where it can do an awful lot of useful work on its own. Resizing pixels that are already in memory, for instance, does not need a trip to the operating system for every pixel.

When the program needs Windows to do something on its behalf, such as fetching more data from a file, it can make a **system call**, or syscall. The **kernel** is the part of Windows on the receiving end. It uses a number to look up the requested service in a table.

What surprised me was that Windows had given Basic threads a different table altogether.

![Windows lists four subsystem values: Win32, WSL, NtBasic and TrustedApp. Only the last two are the subject of this preview investigation.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5cf6f7b27bef7b78.svg) *I took the four names from the preview’s kernel symbols. The WSL column describes the [original WSL 1 design](https://learn.microsoft.com/en-us/windows/wsl/compare-versions), and the TrustedApp column is still provisional.*

### Following one read

A DLL is a [library of code](https://learn.microsoft.com/en-us/windows/win32/dlls/about-dynamic-link-libraries) that a program can use. In an ordinary Windows app the familiar `ReadFile` function eventually goes through `ntdll.dll` to ask the kernel for data. In my Basic child, `bpdll.dll` supplied the runtime, the code that gets the program started and supports it while it runs. The broker could also provide `ben.dll`, which has its own version of `ReadFile`.

![The ordinary and Basic versions of ReadFile go through different libraries and different service tables before reaching shared file-reading code.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/13c72e62042bcd74.svg) *I like [TeamH4C’s comparison](https://h4c.team/en/posts/115) because you can follow the arrows from either side and end up at the same file read.*

If you like Windows internals, the name to remember is `KiBasicServiceTable`. In this build it has 29 entries, numbered 0 to 28, with names starting in `NtBp`. The ordinary service table has hundreds of entries, plus a separate set for the windowing and graphics side of Windows, known as `win32k`.

If “29 calls” sounds like a prepaid phone plan, you can put the stopwatch away. You can read a file a thousand times if the handle allows it. The number 29 counts the different things you can ask for, not how many turns you get.

![All 29 Basic services grouped into memory, threads, exceptions, timing, waiting, file operations and runtime support, with a separate list of unavailable operations.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1c777c96d1dbc171.svg) *If you are reading on a phone, [open the chart at full size](https://blog.himanshuanand.com/images/windows-basic-process/twenty-nine.svg) to zoom in on the names.*

Eight entries deal with waiting and signalling, and another seven deal with memory. That is over half the table gone before we have read a single byte of the cat. There are entries for reading, writing, flushing and closing, but none for opening a path, browsing the registry, starting another program or drawing a window.

### Who picks the table?

The kernel records that a process is Basic when it creates it. Threads in that process carry a corresponding mark, and the kernel checks the mark when deciding which service table to use. The two DLLs make the smaller set convenient to use, but the kernel makes the decision.

![The kernel checks the calling thread. Ordinary threads use the regular service tables, while Basic threads use the table with 29 entries.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e2efa979c50de9f3.svg) *My additional threads got the same restricted set as the first thread, which is what I would expect if the choice belongs to Windows.*

This matters because a missing button in an app tells you very little about what Windows will allow. Here the operation for opening a path is missing from the kernel’s menu for that thread.

## What the broker packs for the trip

There is a mildly annoying chicken and egg problem here. If your helper cannot open files, how does it load the libraries it needs to start? DLLs are files too, and the loader cannot exactly pop out to System32 for a few things it forgot.

The parent can ask Windows to prepare a library as an **image section**, a form of the file that Windows can map into a process’s memory. The child gets a list of the prepared libraries and their names. [pwn2nice’s write-up on the loader](https://pwn2nice.pages.dev/2026/12/12/brp-re.html) was particularly useful for understanding that handoff.

![The broker chooses libraries and handles, Windows prepares the child as Basic, and its runtime starts with the supplied resources.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/366c866cf43e7773.svg) *The runtime was always there in my tests, while the extra convenience library `ben.dll` was a choice at launch.*

In the VM I used a small launcher of my own with the usual Windows `CreateProcessW` interface and extra startup information. The [public startup attribute documentation](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-updateprocthreadattribute) explains how a parent can list the handles a child should inherit. The Basic-specific behaviour here comes from my preview tests and reading the Windows libraries.

When I asked for blanket [handle inheritance](https://learn.microsoft.com/en-us/windows/win32/sysinfo/handle-inheritance), Windows returned error 87, “The parameter is incorrect”. The same launcher worked once I listed the handles individually. I usually have some fairly unprintable opinions about error 87, but on this occasion I was quite happy to see it.

It also explains why you cannot just drop an arbitrary desktop application into this environment and expect it to work. [TeamH4C tried `cmd.exe`](https://h4c.team/en/posts/115) and saw it stop at startup because it could not find a library it needed.

## What a browser wants with all this

The clearest explanation I found was sitting in the [Chromium issue tracker](https://issues.chromium.org/issues/533049438). The proposal describes a sandbox with a “unique and dramatically limited set of Windows syscalls”, enough for a connection to a broker using [Mojo](https://chromium.googlesource.com/chromium/src/+/main/docs/mojo_and_services.md), Chromium’s system for passing messages between processes.

A browser has a particularly good reason to split the work this way. You want a tab to process a page somebody on the internet wrote, but you would probably like a say in which local files that page gets to read. Chromium already describes the roles of the [broker and the sandboxed process](https://chromium.googlesource.com/chromium/src/+/main/docs/design/sandbox.md) in its design notes.

### Hang on, why does Chromium list 165 functions?

I counted 165 names in [the November version of `basic_sandbox.def`](https://chromium.googlesource.com/chromium/src/+/d72a35a9ce7d99322567eadb9291962dbe7f46b2/sandbox/win/tests/basic_process/basic_sandbox.def). It is a perfectly reasonable number to get confused by when somebody has spent the last few minutes banging on about 29.

![Chromium lists 165 Windows API names for its compatibility test. The kernel lists 29 Basic system services. These are different layers, not competing counts.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/740bf2efac250ebe.svg) *An API is a function a programmer can call, and a syscall is a request that crosses into the kernel.*

For example, [`GetLastError`](https://learn.microsoft.com/en-us/windows/win32/api/errhandlingapi/nf-errhandlingapi-getlasterror) just tells the program the last error recorded for its thread. Reading a value the runtime already has does not need a dedicated kernel service. Other functions can share a service, and some functions need several trips into the kernel.

Stefan Smolen at Microsoft contributed an [echo service test](https://chromium-review.googlesource.com/c/chromium/src/+/8307274) and a [later update to the list](https://chromium-review.googlesource.com/c/chromium/src/+/8812721). The [test’s own README](https://chromium.googlesource.com/chromium/src/+/main/sandbox/win/tests/basic_process/README.md) is wonderfully blunt about the little compatibility layer it uses: “it does not provide a security boundary.”

The test helps answer whether a piece of Chromium can live on that diet. It does not tell us that your current Chrome or Edge tab is running as a Basic process.

## What happened in my VM

I used a Hyper-V virtual machine with Secure Boot and virtualisation-based security enabled. Where I could, I ran the same check in an ordinary process as well. That is how I could tell when Windows was treating a Basic process differently and when I had simply written a bad test.

On the subject of beautifully written tests, one of mine sat there waiting forever. I had given it a timeout, so naturally I had quite a few questions for the Windows team.

![Bike Fall: Writes a test with a timeout, passes it as the wrong argument, then blames Microsoft.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ec79cf235add2642.webp)

In my defence, the timeout was right there in the code. It just happened to be in the wrong argument.

I was embarrassingly happy to see `Basic child pid 3436 exited with 0x2b` in my launcher’s log.

I chose `0x2b` as the value my little program would return if all its checks passed, so do not go looking for it in the Windows manual. The parent could [read the exit code](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getexitcodeprocess) even when the child had nowhere to print, so in the end my version of “Hello, world” was the number 43.

![Results from the preview VM, including 600,000 random requests, 15,000 launch variations, and comparisons with existing Windows restrictions.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1d2b4aed4095542a.svg) *These are the runs I made on one x64 preview image, using my own launchers and test programs.*

Some numbers sound far more impressive than they deserve to. The 600,000 requests were spread across three runs, and varying the startup information 15,000 times did not give me 15,000 different working programs. In that batch, 946 launches produced a Basic child. I did not observe an escape in either set of tests.

I got more out of a handful of side-by-side comparisons:

-   **Graphics:** I compared the results for the `win32k` range with an ordinary process that had Microsoft’s [win32k restriction](https://learn.microsoft.com/en-us/windows/win32/api/winnt/ns-winnt-process_mitigation_system_call_disable_policy) enabled. The results matched across all 4,096 numbers I checked. That is a range of numbers, not a claim that Windows has 4,096 graphics functions.
-   **Existing restrictions:** When the parent ran in an [AppContainer](https://learn.microsoft.com/en-us/windows/win32/secauthz/appcontainer-isolation), the child stayed in that container. A parent running at low integrity produced a low-integrity child, and parents barred from starting another process could not start a Basic one either.
-   **Memory protections:** In my tests, Control Flow Guard rejected an invalid indirect call, and the policy against dynamic code stopped my program from turning writable memory into executable memory. [Microsoft’s exploit protection reference](https://learn.microsoft.com/en-us/defender-endpoint/exploit-protection-reference) explains what each setting is meant to do.

I also looked through 31,059 executable files in my Windows image for evidence of a built-in launcher and did not identify one. That tells you something about the copy of Windows I installed. It cannot tell you what every program on every Insider machine is doing.

## How much safer is the cat?

Fewer ways to ask the kernel for help are useful, particularly when the missing operations include opening files by name and dealing with windows and input. But if I told you that reducing a few hundred calls to 29 made the process some precise percentage safer, you would be well within your rights to take my calculator away.

Go back to our thumbnail maker and imagine two versions of the same app. One gives the helper read-only access to the original photo. The other gives it permission to write as well, even though the thumbnail is going to a different place. The kernel sees the same kind of process in both cases, but only one helper can spoil the original.

In my VM, changing the rights on the handles I gave a child changed what it could do without changing its syscall table. Windows still enforces [access rights](https://learn.microsoft.com/en-us/windows/win32/fileio/file-security-and-access-rights), and the broker still has to choose sensible ones. The same goes for jobs the broker agrees to do when the child sends it a message.

There is also plenty of familiar Windows code behind those 29 entries. The two versions of `ReadFile` eventually reach the same file-reading machinery. Counting the entrances tells you very little about how much code is on the other side.

![A thumbnail helper reads the selected photo and sends a small result back. The broker decides which file to open and where to save the finished thumbnail.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bec1fc1448a4c6ef.svg) *For this example I want the helper to be an excellent photographer and a terrible file manager.*

Restricting what a helper can do to its surroundings is a different job from protecting the helper’s own data from other programs. [Samuel Vespalec](https://vespalec.com/blog/outside-in/) and [Yarden Shafir](https://windows-internals.com/outside-in-protection-application-security-in-the-ai-era/) have written about the opposite direction, which Microsoft calls Outside In Protection.

When it comes to what Microsoft formally treats as a security boundary, I would go by the [Windows security servicing criteria](https://www.microsoft.com/en-us/msrc/windows-security-servicing-criteria). I could not find a separate entry for Basic Process when I checked in December 2026.

## TrustedApp and the danger of believing a filename

If calling something `TrustedApp` were enough to make it trustworthy, I would have a lot more confidence in `final_FINAL_v7.docx`.

The name Windows gives the fourth subsystem is `TrustedApp`, and the file description on `tprtdll.dll` is “Trusted App Runtime”. There is a plausible connection here to **virtualisation-based security**, or [VBS](https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/oem-vbs), but the reason I think so takes a little explaining.

With VBS, Windows uses the hypervisor to keep some memory and code isolated even from the ordinary Windows kernel. You will see the normal environment called **VTL0** and the more protected one called **VTL1**. [Credential Guard](https://learn.microsoft.com/en-us/windows/security/identity-protection/credential-guard/how-it-works) is a real example: an isolated process called `LsaIso.exe` helps protect sign-in secrets.

![Ordinary Windows and Basic processes are in VTL0. Known trustlets run in VTL1. The dotted TrustedApp box is a hypothesis, not an observed process.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/46a72a4733653f09.svg) *The dotted box is the part I could not verify, so please keep the dots if you borrow this drawing.*

Microsoft calls those special [Isolated User Mode processes](https://learn.microsoft.com/en-us/windows/win32/procthread/isolated-user-mode--ium--processes) **trustlets**. I found a trustlet type with the name `TrustedApp` in the preview’s kernel symbols. [Nico Thelen at Telekom Security](https://github.security.telekom.com/2026/12/syscalls-without-ntdll.html) also documented 26 small routines in the runtime whose service numbers line up with those in a library used by trustlets.

I could load the runtime in an ordinary test process, and a simple event check there behaved like an ordinary Windows operation. Seeing the DLL told me which library had loaded, but it did not tell me where the process was running.

### The three rows that made me keep the question mark

Windows has a [process information query](https://learn.microsoft.com/en-us/windows/win32/api/winternl/nf-winternl-ntqueryinformationprocess) that can return a process’s subsystem type. In the same VM, I asked for `ProcessSubsystemInformation` on three processes. My Basic test child was still suspended, so it had not even started running my code.

| Process | Type |
| --- | --- |
| Ordinary program | 0   |
| Basic child | 2   |
| `LsaIso.exe` | 0   |

The last row was the one that surprised me most. I knew `LsaIso.exe` was isolated, yet it reported the same subsystem value as my ordinary program. If I had used that number as a trust score, I would have put those two in the same bucket.

**The subsystem number and the isolation level answer different questions.** I still think TrustedApp is related to VBS, but I did not have a running type 3 process to interrogate. Calling every existing trustlet a TrustedApp would go well beyond what I saw.

## What I would want to know as a defender

The first question I got about all this was whether a Basic process could make itself invisible to endpoint detection and response software, or EDR. I saw process creation and thread activity in my lab. I did not run a product comparison, so I cannot turn that observation into a verdict about any particular EDR.

![A lab notebook separates the process and thread records observed in the VM, the reported subsystem type and the separate question of a product&rsquo;s alert decision.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5dcee072e90de609.svg) *A Windows event, a record collected by a security product and an alert on an analyst’s screen are three different things.*

For example, I saw thread starts and stops through [Event Tracing for Windows](https://learn.microsoft.com/en-us/windows/win32/etw/about-event-tracing), which is how Windows components publish events to listeners. [Process Monitor](https://learn.microsoft.com/en-us/sysinternals/downloads/procmon) sometimes showed me two start records for one thread. If I had counted the lines rather than matching the process and thread IDs, my test program would have looked twice as busy as it was.

For a new process on a preview machine, I would want the build number, the parent program, the child’s identity and a little context about the job it was doing. A photo app starting a thumbnail helper right after I pick a file tells me something I can check. A lonely number 2 in a log tells me considerably less.

[Elastic’s published detection rule](https://github.com/elastic/protections-artifacts/blob/main/behavior/rules/windows/defense_evasion_api_via_trusted_app_runtime_dll.toml) and [Telekom’s analysis](https://github.security.telekom.com/2026/12/syscalls-without-ntdll.html) give useful context for interpreting activity involving `tprtdll.dll`. Neither its friendly name nor its presence by itself settles what a program was doing.

## What I came away with

If you remember one thing from this post, think of the photo picker the next time an app asks for access to your entire library just to resize one picture. Windows is experimenting with a process that can do the resizing and has no direct way to go shopping for another file.

I like how little the helper needs to know about the rest of your computer. Whether that works well in practice depends on what the real application gives it, and my little lab launcher cannot answer that part for a production browser.

As for me, I have finally written a “Hello, world” that requires two processes and an explanation of Windows internals. I think I am ready to move on to printing a second line.

## Credits and further reading

If you want to follow the trail I did, these are the pieces I would start with:

-   **The discovery:** [XenoPanther’s folder listing](https://x.com/XenoPanther/status/2118787839207092657), [Yarden Shafir’s subsystem notes](https://x.com/yarden_shafir/status/2130815660834070545) and [vx-underground’s early summary](https://x.com/vxunderground/status/2130926199756964237) show how the picture came together.
-   **The Windows side:** [HeeChan Kim’s TeamH4C article](https://h4c.team/en/posts/115) has the call paths and the full table. [pwn2nice](https://pwn2nice.pages.dev/2026/12/12/brp-re.html) goes into how the loader gets its libraries.
-   **The browser side:** Start with [Windows basic sandbox](https://issues.chromium.org/issues/533049438), then compare [Stefan Smolen’s API list update](https://chromium-review.googlesource.com/c/chromium/src/+/8812721) with the [compatibility test’s README](https://chromium.googlesource.com/chromium/src/+/main/sandbox/win/tests/basic_process/README.md).
-   **The Trusted App Runtime:** Earlier work by [db (@whokilleddb)](https://x.com/whokilleddb/status/1960247056922026471), [ivancabrera02](https://github.com/ivancabrera02) and [noqs on romdump](https://romdump.net/t/132) predates this Windows build. [Nico Thelen’s article](https://github.security.telekom.com/2026/12/syscalls-without-ntdll.html) is where I would start for the wider history.
-   **The protected side of Windows:** Microsoft’s [Isolated User Mode overview](https://learn.microsoft.com/en-us/windows/win32/procthread/isolated-user-mode--ium--processes) and Alex Ionescu’s talk [Battle of the SKM and IUM](https://www.youtube.com/watch?v=LqaWIn4y26E) explain the architecture behind the purple box in the drawing.

If you have got a correction, [let me know on X](https://x.com/anand_himanshu), especially if you have seen a real TrustedApp and can finally help me lose that question mark.
