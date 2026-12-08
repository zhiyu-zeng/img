---
title: 【微信】PhantomCtx：免杀新思路
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486036&idx=1&sn=4dcd1a38ccd1c8630ccac40b03cb2611&chksm=c59a21179d8683a1af52180ca525d581e8903ed843cd1162c8bf88eec81872487f19135f5b2d
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:31:59+08:00
trace_id: f4e669e7-cb7a-44ec-97e4-275edcd9ee86
content_hash: c7d43492dbc0c3127ca741fad31199c6bf3e50b92a14a555a01184eac167f2b9
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-8130-91aa-e9ca147129f0
ioc: null
---

> 原文标题： PhantomCtx: A New Approach to Activation Context Hijacking for EDR Evasion

## 引言

本文将深入介绍我为红队（Red Team）行动中简化 DLL 劫持而开发的新工具：\[PhantomCtx\] https://github.com/r3xmax/PhantomCtx。

## 什么是 PhantomCtx？

PhantomCtx 是一个把\[激活上下文\] https://learn.microsoft.com/en-us/windows/win32/sbscs/activation-contexts（Activation Context）劫持流程自动化的工具，目标是向绝大多数已签名的可执行文件（例如 Microsoft、Adobe、Mozilla 的程序）中加载任意 DLL。

这个加载器被定位为传统 \[DLL 劫持与侧加载\] https://unit42.paloaltonetworks.com/dll-hijacking-techniques/（DLL Hijacking and Sideloading）技术的现代替代方案：传统做法要么需要在目标系统上找到一个可被利用的已签名二进制文件，要么依赖 \[HijackLibs\] https://hijacklibs.net/ 这类页面上列出的、已知存在漏洞的微软二进制文件（而这些通常都在监控之下）；PhantomCtx 则不需要任何特定的、易受 DLL 劫持的二进制文件。

只要目标可执行文件通过导入地址表（IAT，Import Address Table）导入了 DLL——这几乎涵盖了系统上的每一个二进制文件——它就是 PhantomCtx 的有效目标。

下面我们仔细看看它在底层是如何工作的。

## 背景知识

在探究 DLL 内部机制时，我遇到了 Windows 加载器（Windows Loader）中一个众所周知且完全合法的机制，它多年来一直被利用：\[DLL 搜索顺序\] https://learn.microsoft.com/en-us/windows/win32/dlls/dynamic-link-library-search-order（DLL Search Order）。

简单来说，当程序在未指定绝对路径的情况下请求某个 DLL 时，Windows 加载器会按一套固定的查找顺序来解析它。这种情况可能出现在两类场景中：

• 通过导入地址表（IAT）加载

• 通过 `LoadLibrary` 加载且未指定绝对路径（例如 `LoadLibraryW("advapi32.dll")` ）

当加载器不知道 DLL 的完整路径、需要定位它时，会按以下步骤执行预定义的搜索：

1\. DLL 重定向（DLL Redirection）。

2\. API set。

3\. **SxS 清单重定向（SxS manifest redirection）。**

4\. 已加载模块列表。

5\. 已知 DLL（Known DLLs）。

6\. 进程的包依赖图。

7\. 应用程序加载时所在的文件夹。

8\. 系统文件夹（ `C:\Windows\System32\` ）。

9\. 16 位系统文件夹（ `C:\Windows\System\` ）。

10\. Windows 文件夹（ `C:\Windows\` ）。

11\. 当前文件夹。

12\. PATH 环境变量中列出的目录。

在尝试劫持 API Set 路径失败之后（因为只能劫持 DLL 名字，而无法指定替代路径——加载器总是会从 `C:\Windows\System32` 加载它），我决定研究列表中的第三步： **SxS 清单重定向**。

在深入激活上下文劫持的利用细节之前，有必要先理解几个构成这次攻击基础的概念。

### SxS（Side-by-Side，并行）子系统

并行（SxS，Side-by-Side）子系统是 Windows 操作系统中的一个机制，用于安全管理共享库（DLL）和 COM 组件的版本控制。

它的主要目标是通过隔离执行来化解依赖冲突，让同一个库的多个版本能在同一系统上共存，并在不同进程、甚至同一进程内被同时加载。

这消除了 \[DLL 地狱\] https://en.wikipedia.org/wiki/DLL_hell（DLL Hell）问题：在那个年代，多个应用在安装时都会覆盖同一个系统级 DLL，因为它们各自需要某个特定版本，结果把所有依赖它的其他应用都搞坏了。

SxS 子系统的架构主要由两个要素构成：

1\. **程序集（Assemblies）**

2\. **清单（Manifests）**

### 1\. 程序集

程序集是 SxS 生态中版本管理和实现的基本逻辑单元。物理上，它由一个或多个文件（例如.dll、.tlb、.exe）组成，统一挂在一个唯一标识（identity）之下。

Windows 的全局程序集仓库位于 `%WINDIR%\WinSxS` 。

程序集的标识由一个严格的元组定义：

• **Name**：逻辑名称（例如 `Microsoft.Windows.Common-Controls` ）。

• **Version**：严格四段式版本号（例如 `6.0.0.0` ）。

• **ProcessorArchitecture**：目标架构（ `amd64` 、 `x86` 、 `msil` ）。

• **PublicKeyToken**：签名者公钥的哈希，用于保证完整性。

• **Language**：语言代码，中立程序集通常为 `*` 。

### 2\. 清单

清单是一个 XML 文档，声明程序集的标识、它包含的文件、对其他程序集的依赖，以及它导出的 COM 类。

清单可以通过两种方式提供：

• **内嵌（Embedded）**：作为类型为 RT_MANIFEST（ID 为 `24` ，十六进制 `0x18` ）的二进制资源，存放在可执行文件或 DLL 的.rsrc 段中。

• **外部（External）**：作为磁盘上的 `.manifest` 文件，放在可执行文件旁边。

一个 SxS 清单长这样：

```xml
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">

  <assemblyIdentity
    name="Microsoft.Windows.Common-Controls"
    version="6.0.0.0"
    type="win32"
    processorArchitecture="amd64"
    publicKeyToken="6595b64144ccf1df"
    language="en-us"/>

  <file name="comctl32.dll"/>

</assembly>
```

系统会根据程序集的属性，在 `C:\Windows\WinSxS` 下创建一个唯一命名的文件夹。文件夹名的构成如下：

```xml
<processorArchitecture>_<name>_<publicKeyToken>_<version>_<language>_<random-hash>
```

例如，对于上面的清单，所有资源都会放在下面这个文件夹里：

```xml
amd64_microsoft.windows.common-controls_6595b64144ccf1df_6.0.0.0_en-us_<random-hash>
```

那么，是谁告诉加载器正确的 DLL 路径在哪呢？这就是\*\*激活上下文（Activation Contexts）\*\*登场的地方。

### 激活上下文

在进程创建过程中，有一个基础步骤： **执行创建后的、Windows 子系统特定的进程初始化** （Perform post-creation, Windows subsystem-specific process initialization）。

在这一步，加载器会执行各种 Windows 子系统特定的操作，以完成进程初始化。简而言之，子步骤如下：

1\. 对 Windows 是否允许该可执行文件运行进行各种检查。

2\. 如果软件限制策略要求，会为新进程创建一个受限令牌。

3\. `CreateProcessInternalW` 调用一些内部函数（针对非保护进程），以获取 SxS 信息，例如清单文件和 DLL 重定向路径。

4\. 根据收集到的信息构造一条发给 Windows 子系统的消息，并发送给 Csrss。该消息包含以下信息：

• 路径名和 SxS 路径名

• **清单文件信息**

• DLL 重定向和.local 标志

• CSRSS 所需的其他子系统相关信息

Windows 子系统收到这条消息后，会执行包括解析和组织清单中信息在内的多项任务。

上一条消息中发送的所有清单信息，会被结构化并综合成名为 **激活上下文** 的数据结构。

激活上下文位于映射到所创建进程的\[虚拟地址空间\] https://learn.microsoft.com/en-us/windows/win32/memory/virtual-address-space（VAS，Virtual Address Space）的一块 **只读内存区域** 中。

为了确定它们所在的地址，加载器会按下列顺序引用 \[TEB\] https://www.vergiliusproject.com/kernels/x64/windows-10/22h2/\_TEB64 和 \[PEB\] https://www.vergiliusproject.com/kernels/x64/windows-10/22h2/\_PEB64 结构中的以下成员：

1\. `TEB.ActivationStack` ：保存着当前线程作用域的 **激活上下文栈** 所在内存区域的地址。当某个激活上下文处于 **激活** 状态（位于栈顶）时，它的 DLL 重定向仅对该线程生效。

2\. `PEB.ActivationContextData` ：保存着 **作用于进程内所有线程** 的激活上下文所在内存区域的地址。如果加载器在 `TEB.ActivationStack` 中没有找到有效重定向，就会回落到这个位置。

3\. `PEB.SystemDefaultActivationContextData` ：保存着 **系统级默认** 激活上下文所在内存区域的地址，该激活上下文由所有进程共享。这个区域在任何情况下都不会被修改。

在这三个位置中， `TEB.ActivationStack` 被排除作为主要攻击向量，原因有两点：它的作用域仅限于线程级；而且实际上，大多数已签名二进制文件不会在线程级激活任何激活上下文（这是我用 WinDbg 分析后得出的经验）。

`PEB.ActivationContextData` 相比上面那个位置有明显优势。通过劫持这个区域，我们可以确保：当 `TEB.ActivationStack` 中没有找到重定向时，加载器总会回落到 PEB。这一点在针对某个条目不存在于进程原始激活上下文中的 DLL 时尤其关键：由于在 TEB 中匹配不到，加载器总会去查 PEB，因此无论目标二进制文件是什么，这个向量都是可预测且可靠的。

在内部，一个激活上下文包含一个 **目录表** （ToC，Table of Contents），为多个区段建立索引。我们关心的区段是 **DLL 重定向区段** （由 `Id == 2` 标识）。

这个区段包含激活上下文中指定的 DLL 重定向。每个针对特定 DLL 的重定向都表示为一个 **条目（entry）**。

下面是其内部结构的简化示意图：

值得记住的是，DLL 重定向区段是 **在** 检查该 DLL 是否已加载到进程、或是否存在于磁盘上 **之前** 就被查询的；这正是激活上下文作为利用向量如此强大的原因。

看到这一切之后，我的假设是：

> *“如果构建一个包含 DLL 重定向的恶意激活上下文，注入到正在创建的进程中，并把前面提到的指针修改为指向我们的恶意激活上下文，我们就能重定向任何 DLL 的加载。”*

不过，在开始自己的研究之前，我先查了查是否已经有人发现了这个向量。确实有：我看到了 \[Kurosh Dabbagh\] https://github.com/Kudaes/Eclipse 的出色研究。

## 激活上下文劫持（研究第一部分）

顾名思义，激活上下文劫持就是把一个以 `SUSPENDED` （挂起）状态创建出来的进程的 **激活上下文劫持** 掉，这样当它恢复运行时，恶意激活上下文中指定的 DLL 加载会被重定向，从而把我们的自定义 DLL 载荷加载进进程。

实施这种攻击有多种方法。Kurosh 在他的加载器 `Eclipse` 中利用的攻击向量是这样的：

1\. 使用 `CreateActCtxW` 在本地 **创建** 一个恶意激活上下文，来源可以是外部 `.manifest` 文件，也可以是加载器自身内嵌的资源。

2\. 通过解引用 `CreateActCtxW` 返回的句柄，并用 `VirtualQuery` 查询其内存区域，定位到内部的激活上下文数据结构。

3\. 把激活上下文数据 **复制** 到一个本地缓冲区。

4\. 使用 `CreateProcessW` 以挂起模式 **创建** 目标进程。

5\. 使用 `NtAllocateVirtualMemory` 在远程进程中 **分配** 内存。

6\. 使用 `NtWriteVirtualMemory` 把恶意激活上下文数据 **写入** 已分配的内存。

7\. 使用 `NtWriteVirtualMemory` **覆盖** 挂起进程的 `PEB.ActivationContextData` ，使其指向注入的激活上下文。

8\. 使用 `ResumeThread` **恢复** 进程运行。

然而， `PhantomCtx` 处理激活上下文的方式有相当大的不同。我没有依赖 `CreateActCtxW` 来构建恶意激活上下文，而是决定让防御方更难仅凭加载器的行为判断其用途。

我研究的起点，是识别利用这项技术时可能遇到的各种场景，并想出一个有创意的攻击向量来分别应对它们：

> 所有情况都是针对 **目标程序的挂起进程** 的激活上下文来评估的。

1\. **没有有效的激活上下文** -> 从系统上已运行且拥有有效 DLL 重定向区段的进程中窃取激活上下文。

2\. **存在激活上下文，但其目录表（ToC）中没有 DLL 重定向区段（Id == 2）** -> 从系统上已运行且拥有有效 DLL 重定向区段的进程中窃取激活上下文。

> 情况 1 和情况 2 唯一的额外要求是：被窃取激活上下文的那个进程必须拥有一个 **有效的 DLL 重定向区段**。

3\. **有 DLL 重定向区段，但没有可用于劫持的感兴趣 DLL 条目** -> 从零开始手工构造一个新条目。

4\. **有 DLL 重定向区段，且存在可用于劫持的感兴趣 DLL 条目** -> 只修补该条目指向的路径。

上面这些方案在当时还只是假设，是时候动手干活了。

从远程进程窃取激活上下文这一步其实没有想象中复杂，因为它不需要深入理解内部结构或它们的运作方式，只需用 `NtReadVirtualMemory` 读取整块内存区域并复制到本地缓冲区即可。

不过，我花在研究、分析激活上下文内部结构（更具体地说，是那些构成 DLL 重定向区段的结构，以便 **手工构造条目**）上的时间可不是开玩笑的。

最终，我完整复现了整条攻击链：从远程进程窃取激活上下文、修补并手工修改内部结构，再把激活上下文注入目标程序的挂起进程。

因此， `PhantomCtx` 中 `spawn` 模块所利用的攻击向量是这样的：

1\. 使用 `NtReadVirtualMemory` 把激活上下文数据块从远程窃取进程 **复制** 到本地堆缓冲区。

2\. 对本地缓冲区 **重新分配**，腾出额外空间以容纳修改。

3\. 根据场景对数据块打补丁：要么用新路径 **修补** 已有的 DLL 重定向条目，要么 **构造** 一个全新条目并注入 DLL 重定向区段。

4\. 使用 `CreateProcessW` 以 **挂起模式** 创建目标进程。

5\. 使用 `NtAllocateVirtualMemory` 在远程进程中 **分配** 内存。

6\. 使用 `NtWriteVirtualMemory` 把恶意激活上下文数据 **写入** 已分配的内存。

7\. 使用 `NtWriteVirtualMemory` **覆盖** 挂起进程的 `PEB.ActivationContextData` ，使其指向注入的激活上下文。

8\. 使用 `ResumeThread` **恢复** 进程运行。

这项技术运行得非常完美：目标程序毫无问题地加载了自定义 DLL。一切都很顺利，直到我在 **一个启用了全部规则、装有 Elastic XDR 的 Windows 11 实验环境** 中测试它的行为，以评估它面对激进防御时的表现。

它被检测到了，触发了 `Critical` （严重）级别的告警。我也测试了 `Eclipse` 加载器，同样触发了这些告警。

我得出结论：检测是由目标程序挂起进程中激活上下文的劫持方式引起的。

我没料到这会引向研究的第二部分： **开发一种新的激活上下文劫持实现，能够规避激进的安全检测**。

## Elastic EDR 检测规则

运行这两个加载器时，共触发了三条 `Critical` 告警，全都与远程进程内存写入有关。

幸运的是，Elastic 的规则是公开的，可以在他们的 \[GitHub 仓库\] https://github.com/elastic/protections-artifacts/tree/main/behavior 中访问。这让分析 `PhantomCtx` 和 `Eclipse` 为什么会被检测到变得容易多了。

### 1\. 潜在的挂起进程代码注入（Potential Suspended Process Code Injection）

当 **以下所有** 条件同时满足时，这条规则会触发：

• 调用了 `WriteProcessMemory` 或底层函数（例如 `NtWriteVirtualMemory` ），且目标是远程进程（ `cross-process` ，跨进程行为）。

• 目标进程是 **以挂起状态创建的** （ `created_suspended == true` ）。

• 写入大小 **≥ 4,000 字节**。

• 调用栈中 **不存在** `CreateProcessW` ；这可以过滤掉正常进程创建过程中的合法写入。

• 调用栈中最后一个用户模块 **未签名或不受信任** （ `trusted == false` 或 `exists == false` ）。

为了规避这条规则，我的第一个想法是用节（section）把恶意激活上下文以只读方式映射到挂起进程中，使用 `NtCreateSection` 和 `NtMapViewOfSection` 。这样一来， `NtWriteVirtualMemory` 只用于覆盖 `PEB.ActivationContextData` 指针（仅 8 字节的写入），不再满足触发规则所需的 4,000 字节条件。

### 2\. 向受信任目标进程的远程内存写入（Remote Memory Write to Trusted Target Process）

当 **以下所有** 条件同时满足时，这条规则会触发：

• 调用了 `WriteProcessMemory` 或底层函数（例如 `NtWriteVirtualMemory` ），且目标是另一个远程进程（ `cross-process` ，即 `Target.process.executable != process.executable` ）。

• 目标进程的可执行文件位于 **受信任路径** （ `C:\Windows\*` 或 `C:\Program Files*` ）。

• 调用栈中最后一个用户模块 **没有受信任的代码签名** （ `trusted != true` ）。

• 调用栈摘要的 API 摘要中不包含 `Unknown` 。

• 在写入 `PEB` 、 `PEB32` 或 `ProcessStartupInfo` 区域时，调用栈中没有 `CreateProcessW` 。

• 调用栈中没有 `ntdll.dll!Ldr*` 系列函数。

• 最后一个用户模块不在受信任路径中（ `Program Files` 、 `Windows\WinSxS` 、系统 DLL）。

• 最后一个用户模块未被归类为 `Unknown` 、 `Undetermined` 或 `Kernel` 。

为了规避这条规则，我的想法是把前述规避手段与另一种做法结合起来：把一个已签名二进制文件复制到 `C:\Windows\*` 和 `C:\Program Files*` 之外的文件夹（不要求它易受 DLL 劫持），再对其实施同样的激活上下文劫持技术。由于打破了路径位置这个条件，就不会触发告警。

不过，这会显著降低攻击向量的灵活性和适用范围。

### 3\. 低信誉模块的远程进程内存写入（Remote Process Memory Write By Low Reputation Module）

当 **以下所有** 条件同时满足时，这条规则会触发：

• 调用了 `WriteProcessMemory` 或底层函数（例如 `NtWriteVirtualMemory` ），且目标是另一个远程进程（ `cross-process` ，即 `Target.process.executable != process.executable` ）。

• 调用栈中最后一个用户模块 **没有受信任的代码签名** （ `trusted != true` ）。

• 调用栈摘要的 API 摘要中不包含 `Unknown` 。

• 在写入 `PEB` 、 `PEB32` 或 `ProcessStartupInfo` 区域时，调用栈中没有 `CreateProcessW` 。

• 最后一个用户模块不在受信任路径中（ `Program Files` 、 `Windows\WinSxS` 、系统 DLL）。

• 最后一个用户模块未被归类为 `Unknown` 、 `Undetermined` 或 `Kernel` 。

• 端点启用了信誉检查（ `reputation = true` ）。

说实话：看到任何使用 `NtWriteVirtualMemory` 的、在 Elastic 云服务器中没有良好信誉记录的模块都会被标记出来，这挺吓人的。

这是目前最难规避的一条规则，因为任何 `NtWriteVirtualMemory` 的使用都会被检测到。这意味着我们连覆盖 `PEB.ActivationContextData` 指针来劫持激活上下文都做不到，而这恰恰是实施攻击的关键前提。

## 寻找新的规避思路（研究第二部分）

看到所有这些因使用 `NtWriteVirtualMemory` 而触发的检测，我决定为激活上下文劫持技术寻找一种更干净、更隐蔽的替代方案。

我们面临的条件是：

• `NtWriteVirtualMemory` 及其衍生函数受到严密监控，连覆盖 `PEB.ActivationContextData` 指针都做不到。

• 激活上下文所在的内存区域是只读的，因此直接修改其内容也行不通。

在复习我的 Windows 内部机制笔记时，我翻到了一条题为 `File Memory Mapping` （文件内存映射）的笔记。虽然它看起来不那么直接相关，但我停下来读了下面这段话：

就在这时，一个新假设击中了我：虽然这段话讲的是文件支撑的节（file-backed sections），但 **对普通内存块不也应该同样成立吗？**

既然激活上下文位于一块映射的只读区域中，那么下面的攻击向量就浮现在脑海中：

1\. 取消映射进程初始化期间为激活上下文创建的那块节的视图，使该内存区域变为无效。

2\. 创建一个节，把我们修改后的激活上下文缓冲区写进去。

3\. 将该节的一个只读视图映射到目标程序的挂起进程中，且地址严格落在原先那块区域被映射的同一地址上。

为了帮助厘清这个概念，我画了三张图，从高层次概览视图（View）对象和节（Section）对象是如何工作的：

这样，我们就把原来的激活上下文内存区域替换成了恶意的那个，而且地址正好是 `PEB.ActivationContextData` 已经指向的地址。

因此，我们不再需要 `NtWriteVirtualMemory` 或 `NtAllocateVirtualMemory` ；我们只是创建了一个节的只读视图，而这完全是合法行为。

此时，我决定把 `PhantomCtx` 中使用的整条攻击向量彻底重新实现，消除对远程内存写操作的一切依赖，并规避所有与跨进程内存写入相关的检测：

1\. 使用 `NtReadVirtualMemory` 把激活上下文数据块从远程窃取进程复制到本地堆缓冲区。

2\. 对本地缓冲区重新分配，腾出额外空间以容纳修改。

3\. 根据场景对数据块打补丁：要么用新路径修补已有的 DLL 重定向条目，要么构造一个全新条目并注入 DLL 重定向区段。

4\. 使用 `CreateProcessW` 以挂起模式创建目标进程。

5\. 使用 `NtReadVirtualMemory` 从挂起进程中读取 `PEB.ActivationContextData` 的地址。

6\. 使用 `NtCreateSection` 创建一个匿名的、由页文件支撑的节，并通过 `NtMapViewOfSection` 映射一个本地视图，把打过补丁的数据块复制进去。

7\. 使用 `NtUnmapViewOfSection` 从挂起进程中取消映射原来的激活上下文内存区域。

8\. 使用 `NtMapViewOfSection` 把恶意节重新映射到挂起进程中的同一地址，从而在不进行任何内存写操作的情况下，让 `PEB.ActivationContextData` 继续指向我们的恶意激活上下文。

9\. 使用 `ResumeThread` 恢复进程运行。

负责取消映射原始激活上下文区域并替换为修改后区域的函数代码如下（这正是之前被检测到的组件，现在已完全规避检测）：

```c
// Hijacks the memory region by unmapping the original Activation Context and mapping the patched one
NTSTATUS HijackActCtx(
    fnNtReadVirtualMemory         pNtReadVirtualMemory,
    fnNtCreateSection             pNtCreateSection,
    fnNtMapViewOfSection          pNtMapViewOfSection,
    fnNtUnmapViewOfSection        pNtUnmapViewOfSection,
    fnNtQueryInformationProcess   pNtQueryInformationProcess,
    HANDLE                        hProcess,
    void*                         actCtxBlob,
    SIZE_T                        actCtxSize
){
    NTSTATUS status;

    // Get PEB address of the target (suspended) process
    PROCESS_BASIC_INFORMATION pbi = { 0 };
    ULONG returnLength = 0;
    status = pNtQueryInformationProcess(hProcess, ProcessBasicInformation, &pbi, sizeof(pbi), &returnLength);
    if (!NT_SUCCESS(status)) {
        printf("[ERROR] NtQueryInformationProcess failed: 0x%08lX\n", status);
        return status;
    }

    // Read the pointer at PEB+0x2F8 (ActivationContextData) - this is the kernel-set address
    PVOID originalAddr = NULL;
    SIZE_T bytesRead = 0;
    status = pNtReadVirtualMemory(hProcess, (PVOID)((ULONG_PTR)pbi.PebBaseAddress + 0x2F8), &originalAddr, sizeof(PVOID), &bytesRead);
    if (!NT_SUCCESS(status)) {
        printf("[ERROR] NtReadVirtualMemory (PEB.ActivationContextData) failed: 0x%08lX\n", status);
        return status;
    }
    printf("[INFO] Original PEB.ActivationContextData = %p\n", originalAddr);

    // Create an anonymous page-file-backed section sized to our patched blob
    LARGE_INTEGER secSize;
    secSize.QuadPart = (LONGLONG)actCtxSize;
    HANDLE hSection = NULL;
    status = pNtCreateSection(&hSection, SECTION_ALL_ACCESS, NULL, &secSize, PAGE_READWRITE, SEC_COMMIT, NULL);
    if (!NT_SUCCESS(status)) {
        printf("[ERROR] NtCreateSection failed: 0x%08lX\n", status);
        return status;
    }

    // Map the section locally and copy the patched blob into it
    PVOID localView = NULL;
    SIZE_T localViewSize = 0;
    status = pNtMapViewOfSection(hSection, NtCurrentProcess(), &localView, 0, 0, NULL, &localViewSize, ViewUnmap, 0, PAGE_READWRITE);
    if (!NT_SUCCESS(status)) {
        printf("[ERROR] NtMapViewOfSection (local) failed: 0x%08lX\n", status);
        CloseHandle(hSection);
        return status;
    }
    memcpy(localView, actCtxBlob, actCtxSize);
    pNtUnmapViewOfSection(NtCurrentProcess(), localView);
    printf("[SUCCESS] Patched blob written to section (%zu bytes)\n", actCtxSize);

    // Unmap the original kernel-mapped ActivationContextData region
    status = pNtUnmapViewOfSection(hProcess, originalAddr);
    if (!NT_SUCCESS(status)) {
        printf("[ERROR] NtUnmapViewOfSection (original) failed: 0x%08lX\n", status);
        CloseHandle(hSection);
        return status;
    }
    printf("[SUCCESS] Original Activation Context region unmapped @ %p\n", originalAddr);

    // Remap our section at the exact same address - PEB pointer stays valid
    PVOID remoteBase = originalAddr;
    SIZE_T remoteViewSize = 0;
    status = pNtMapViewOfSection(hSection, hProcess, &remoteBase, 0, 0, NULL, &remoteViewSize, ViewUnmap, 0, PAGE_READWRITE);
    if (!NT_SUCCESS(status)) {
        printf("[ERROR] NtMapViewOfSection (remote) failed: 0x%08lX\n", status);
        CloseHandle(hSection);
        return status;
    }
    printf("[SUCCESS] Patched Activation Context mapped at %p (same address)\n", remoteBase);

    CloseHandle(hSection);
    return STATUS_SUCCESS;
}
```

最终， `PhantomCtx` 能够把目标已签名可执行文件导入地址表（IAT）中指定的任意 DLL 重定向到我们的载荷 DLL，同时在所有 Elastic XDR 规则下都保持不被检测。

在这个例子里，我用 `mpnotify.exe` 作为示例，重定向它 IAT 中指定的 `advapi32.dll` 库。载荷只是打开一个计算器，但你可以把它武器化成任意你想要的载荷。

如你所见，一条告警都没有触发。

## 为什么在你的行动中使用 PhantomCtx？

激活上下文劫持，尤其是 `PhantomCtx` 利用它的方式，相比\[进程镂空\] https://attack.mitre.org/techniques/T1055/012/（Process Hollowing）、\[进程注入\] https://attack.mitre.org/techniques/T1055/（Process Injection）、\[DLL 注入\] https://attack.mitre.org/techniques/T1055/001/（DLL Injection）或\[回调注入\] https://attack.mitre.org/techniques/T1055/005/（Callback Injection）等传统技术，具有显著优势：

1\. **不依赖高度被监控的函数**，例如 `NtAllocateVirtualMemory` 、 `NtWriteVirtualMemory` 或 `NtCreateThreadEx` 。

2\. **不在远程进程中分配权限为 `RWX` 或 `RX` 的内存**。没有安全方案会去怀疑一块只读、不可执行、只包含数据的内存区域。

3\. 相比传统 DLL 劫持和侧加载，是 **灵活得多** 的替代方案。无需在系统中寻找易受攻击的二进制文件：你几乎可以滥用任何通过 IAT 导入 DLL 的可执行文件，这覆盖了系统上绝大多数二进制文件。

4\. 对于同权限级别的进程， **无需管理员权限**。你可以从系统上任意用户账户加载载荷。

## 结论

本文中，我们了解了什么是激活上下文，以及如何隐蔽地替换它们，从而把 DLL 载荷加载进系统上几乎任意一个可执行文件。

通过这项研究，我想传达一个信息： `user-mode` （用户态）常常被 **低估**，仿佛 `kernel-mode` （内核态）因为更“复杂”，就始终是红队操作员更有回报的路径。

落到一台没有管理员权限的系统上是常有的事。而正是在这种场景下，你可以利用 `user-mode` ，滥用它自身的合法功能，在行动中推进你的目标。

如果要进一步了解 `PhantomCtx` 的用法并查看实际示例，请访问\[官方仓库\] https://github.com/r3xmax/PhantomCtx/。如果对这个工具有任何疑问，欢迎通过 \[LinkedIn\] https://www.linkedin.com/in/constantinoraulsoltan/ 联系我。

## 参考资料

衷心感谢所有分享知识、让这项研究得以实现的人：

• \[Kurosh Dabbagh 的激活上下文劫持 - Navaja 会议\] https://www.youtube.com/watch?v=qu4fXWKjabY

• \[激活上下文劫持 “Eclipse” 加载器\] https://github.com/Kudaes/Eclipse

• \[NtDoc\] https://ntdoc.m417z.com/

• \[ReactOS 源代码\] https://github.com/reactos/reactos

• \[Windows Internals 书籍\] https://learn.microsoft.com/en-us/sysinternals/resources/windows-internals
