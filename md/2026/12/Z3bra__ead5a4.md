---
title: Z3bra
source: https://z3bra.cat/posts/elysium-bootkit/
source_host: z3bra.cat
clip_date: 2026-12-18T10:47:25+08:00
trace_id: 65fa860f-1da8-44f4-b451-ec1b4c062c0e
content_hash: 79ec8c5811eaf3f7c9908f4d34d3bf8cabb10a000f22a05a64a931e0a801f830
status: synced
tags:
  - Windows逆向
  - 内核
series: null
feed_source: Z3bra·Bootkit/iOS内核逆向
ai_summary: 通过修改 winload.efi 中的证书校验与镜像校验逻辑，实现绕过 Boot 启动驱动的签名检查，并在这个基础上扩展出驱动劫持与模拟、内核后门以及驱动感染能力。
ai_summary_style: key-points
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 43a75244-d011-8136-8435-cfe229254bf7
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 通过修改 winload.efi 中的证书校验与镜像校验逻辑，实现绕过 Boot 启动驱动的签名检查，并在这个基础上扩展出驱动劫持与模拟、内核后门以及驱动感染能力。
> 
> - **校验绕过点：** `ImgpValidateImageHash` 负责把镜像证书与可信启动策略进行比对，因此可以把它 patch 掉；同一路径上的 `ImgpLoadPEImage` 只做镜像校验和，patch 后修改镜像不需要重新计算校验和。
> - **加载链：** Boot Start 驱动（Start=0）由 `OslLoadDrivers` 解析 SYSTEM 注册表后加载，加载时依次经过 `OslLoadImage`、`LdrpLoadImage`、`BlImgLoadPEImageEx`、`ImgpLoadPEImage`。
> - **关键模拟对象：** 微码更新库（`mcupdate_GenuineIntel.dll`、`mcupdate_AuthenticAMD.dll`）先于 ELAM 加载，接口简单；通过替换它的导出函数并模拟其行为，既能通过 ELAM 检测，又能获得代码执行机会；由于此时系统仍处于固件阶段，无法创建线程，所以先用 `PsSetLoadImageNotifyRoutine` 注册回调，等到 `smss.exe` 加载后再创建线程。
> - **内核后门：** 由于 `ntoskrnl.exe` 自身也通过 `OslLoadImage` 加载，因此可以 patch 内核；通过解析调试目录获取 PDB，并定位 `KiServiceTable` 来重定向 SSDT，例如把 `NtShutdownSystem` 的调用重定向到 `DbgPrint`。
> - **驱动感染与隐蔽：** 可以注入 RWX 段，并把原入口点藏进 `OptionalHeader.LoaderFlags`，以实现驱动感染；winload.efi 的修改不受 HVCI 与 Patch Guard 保护，这些修改在 `ExitBootServices` 之后随加载器卸载。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1826c334c8b095c8.jpg)

### Background

A couple of months ago, while reversing winload.efi, I got the idea to patch the boot driver certificate check so unsigned drivers could be loaded without being blocked. I started looking into whether this kind of bypass was even possible. At first, I only wanted to use it to load any driver I wanted, but it turned out this could be used for a lot more, which I’ll show next.

![img](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4a2cec9470b8efc5.png)

### Inside winload.efi: Code Integrity

Before we dive into how Code Integrity works in winload.efi, we first need to understand where the drivers are loaded from. Windows loads drivers in two main stages: winload.efi and ntoskrnl.exe. Here’s a simplified hierarchy of drivers based on their start type:

| Driver Type | Start Value | Loaded By | Notes |
| --- | --- | --- | --- |
| ELAM | 0 (special) | winload.efi | Loads **before boot-start drivers** |
| Boot Start | 0   | winload.efi | Critical for boot, must be signed |
| System Start | 1   | ntoskrnl.exe | Early kernel initialization |
| Auto-Start | 2   | I/O Manager / SCM | After kernel/user init |
| Demand / Manual | 3   | On request | Loaded when needed |
| Disabled | 4   | Never | Not loaded |

Understanding this hierarchy is important because it shows exactly where we can intervene in the driver loading process. In winload.efi, both Boot Start and ELAM drivers are loaded.

Boot-start drivers are loaded via OslLoadDrivers inside winload.efi, which parses the SYSTEM registry hive (HKLM\\SYSTEM\\CurrentControlSet\\Services) to enumerate all drivers marked with Start = 0. It then maps them into memory and prepares their loader data blocks.

Within OslLoadDrivers, the function OslLoadImage handles the actual image loading. Internally, it calls LdrpLoadImage, then BlImgLoadPEImageEx, and finally ImgpLoadPEImage.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/18c46315b9ac2081.png)

In ImgpLoadPEImage, the ImgpValidateImageHash function is called to check the image certificate against the trusted boot policy. By patching this function, we can skip certificate validation entirely.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7e0248b4a808f8fb.png)

In addition, function ImgpLoadPEImage performs a checksum validation to detect tampering. The exact logic can be seen in the ReactOS source code. Patching this lets us modify the binary without needing to recalculate the checksums.

Together, these two patches open up a wide range of possibilities, going far beyond just loading a custom driver.

### 1\. Loading Arbitrary Boot Drivers

As this was originally meant, this patch enables loading of drivers regardless of their signature status, including unsigned, test-signed, or expired drivers. The only requirement for the driver that it must start at Boot.

In theory, we can also load our own ELAM driver, but I have not tested that.

In the project example, I have created a batch script that will automatically create the driver service. The script sets the driver’s start type to BOOT_START, ensuring it loads during boot from winload.efi and bypasses certificate validation.

Once the script is executed, all you need to do is restart the system. After the reboot, the driver will be executed automatically.

### 2\. Boot Drivers Emulation

![img](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/84fff81d80bbd862.png)

Here comes the first capability that was not originally meant to exist.

We can replace any already existing boot-start driver with our crafted one. This allows us to hijack any core boot driver: tcpip.sys, disk.sys, ACPI.sys, and others.

Yes, we can hijack any system-critical boot driver, but the challenge is: how can we make the system continue to function without it?

My approach to this problem is Driver Emulation. Essentially, we emulate the behavior or functionality of the critical driver to keep the system “breathing.”

If the system relies on the driver’s exports, we can replicate them; if it relies on specific driver functionality, we can mimic that behavior as well.

#### Staying undetected from ELAM

Yes, we can hijack and emulate any boot-start driver, but this approach can potentially be detected by the ELAM (Early Launch Anti-Malware) driver.

ELAM is designed to check boot-start drivers for common malware signatures and is primarily used by AV software to detect malicious activity. While it should not touch our driver, as it is not a commonly known threat, in theory ELAM could notice our invalid certificate in a driver.

So, how can we counter this?

The ELAM driver itself is loaded before any boot-start driver, but there are core components that load even earlier. One such component is the Microcode Update Library, which I have chosen to target.

Here, the emulation technique is ideal because this driver exposes one simple interface that is used by the system and one exported variable. By emulating its behavior, we can mimic the original functionality and make the system believe that the update library is operating normally.

The system provides two versions of the microcode update library: one for AMD processors (mcupdate_AuthenticAMD.dll) and one for Intel processors (mcupdate_GenuineIntel.dll).

If we examine the entry of both drivers, we can see that they expose a very similar interface to the operating system:

![MC Intel](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6b7e2f8b8cce478d.png) ![MC AMD](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53da5dfd323522df.png)

From the perspective of system components, it doesn’t matter which CPU vendor is present; all they need is a consistent interface to perform microcode updates.

In the project example, I’m emulating this driver to achieve arbitrary code execution in a separate thread without breaking the system. I’m redirecting the interface structure functions to the success ROP gadgets, allowing the system to believe that the update functions are working as intended.

The most interesting part is figuring out how to achieve code execution at runtime. This library executes even before all boot-start drivers, just a few lines after the kernel image itself is loaded. When this library runs, we are still operating in a firmware context, where memory padding has not yet been allocated and the system is still using physical memory directly. At this point, the AP (Application Processor) cores have not even started, and we are running solely on the BSP (Bootstrap Processor) core. This means we can’t simply create a thread yet, since threading does not exist at this stage.

Another interesting detail is that this library’s entry point is executed three times during the boot process, with two of those calls coming from ntoskrnl.exe. In theory, we could hook into execution directly from DriverEntry, but I decided to take a different approach.

I came up with the idea of using one of the functions exposed by this interface to gain execution. I traced all of these calls to determine which ones are executed during the system boot process, how many times they run, and from where.

Through this analysis, I identified two interface functions that are invoked by ntoskrnl.exe during boot. One of them, HalpMcUpdateExportData, is called directly by ntoskrnl.exe during its initialization phase.

![img](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91d33675784c9d7c.png)

As we can see, ntoskrnl.exe calls the exported function from our interface twice, but only if the first call returns STATUS_BUFFER_TOO_SMALL. Since we want to execute it only once, we’ll just return success.

The final problem before achieving runtime code execution is that we cannot simply create a thread even from this execution. At this point, we are still in the early initialization phase of ntoskrnl.exe, where thread-related structures are not yet fully initialized.

However, we can work around this by registering a load image notification callback using PsSetLoadImageNotifyRoutine. This callback will be triggered when the first process in the system (typically smss.exe) is loaded. From this point onward, it becomes safe to create a thread and continue execution.

You can see in the video how execution looks with the thread call stack:

### 3\. Kernel Binary Backdoor

![img](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91631bd9fd8eca57.png)

Here, I also reveal another capability that I hadn’t planned.

The bootkit is patching the OslLoadImage function to allow loading of unsigned and patched images. The interesting part is that ntoskrnl.exe itself is loaded through this function. That means we can not only patch the kernel but, in theory, also hijack, emulate, or even fake it.

In this case, since the kernel binary can be patched, I came up with an approach similar to what I used in the Insomnia bootkit. In Insomnia, we patched the SSDT to redirect syscall to our custom payload. Here, we take a slightly different approach: we can patch the SSDT to redirect a user-mode syscall to a different kernel function.

For example, we could make that a call to NtShutdownSystem from user-mode instead will execute MmCopyVirtualMemory. If you want to dive deeper into how the SSDT works, you can check out my Insomnia bootkit write-up, where I cover it in much more detail.

In this project example, I created a Python script that parses the PE file’s DIRECTORY_ENTRY_DEBUG to extract the PDB (Program Database) file information. The script then downloads the corresponding PDB file from Microsoft servers and retrieves the KiServiceTable symbol address.

At runtime, KiServiceTable contains the packed syscall function addresses, while in the raw file it only contains RVA offsets. The script patches a given syscall function to redirect it to another specified function. The only requirement is that both the original syscall and the target redirect function must be exported by the PE file. My script automatically gathers the RVAs from the exports, so both functions need to be exported for the patch to work.

And finally I made a simple PoC that shows the usage of redirected NtShutdownSystem to DbgPrint, which prints the message by executing NtShutdownSystem from user-mode.

### 4\. Kernel Driver Infection

![img](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a2a2620eb4e986fd.png)

Since we can not only hijack but also patch boot drivers, I came up with the idea of infecting them with a crafted image.

I implemented this by injecting custom image data as shellcode into a newly created section with RWX permissions, then updating the driver’s entry point to point to our image’s entry.

For this project, I built two components:

-   Infector (user-mode application) – infects a given legitimate driver with the payload.
    
-   Payload (kernel driver) – contains the actual infection execution that runs in the kernel.
    

The infector hides the driver’s original entry point inside the PE headers, specifically in OptionalHeader.LoaderFlags. At runtime, we retrieve this value and calling the original entry point to keep original driver execution.

This approach effectively lets us infect the kernel driver with a crafted image. This method can be applied to any boot-start driver to infect it in the same way.

You can see here in the video how it looks with callstack:

### Detection, HVCI, and Patch Guard

This bootkit targets only winload.efi, applying its patch early in the boot process. After ExitBootServices, the bootkit completely unloads, leaving no runtime traces in memory. At the point when winload.efi loads boot drivers, these drivers are merely loaded into memory but not executed, so they cannot detect the patch.

HVCI (Hypervisor-protected Code Integrity) enforces kernel-mode code integrity via CI.dll, but it does not monitor or protect winload.efi. This means that modifications to the bootloader can bypass HVCI checks entirely.

Patch Guard (Kernel Patch Protection) activates only after ntoskrnl.exe has been fully initialized. Since the bootkit patches winload.efi, it executes before Patch Guard is active, leaving the bootloader unprotected by this mechanism.

### End

Thank you for reading; I hope you learned something new!

The complete bootkit code and four examples is available on [GitHub](https://github.com/3a1/Elysium).
