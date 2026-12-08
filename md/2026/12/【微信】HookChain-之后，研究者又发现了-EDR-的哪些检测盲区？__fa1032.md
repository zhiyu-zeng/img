---
title: 【微信】HookChain 之后，研究者又发现了 EDR 的哪些检测盲区？
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485799&idx=1&sn=89aac7a43a78e9aba8cbcfe6b6a4ec6c&chksm=c57d5892983d53b2551b7b789cc81873b7bc1a0bbc11df7956cc92b49d86b6f3bfe66e824046
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:28:27+08:00
trace_id: c15daa2b-0a1b-44c9-8df0-3b2b4c67cbc2
content_hash: 32a5527728df8a6c29515da6ebc9455a03ee401965e3e2f12050bc21513c7a5f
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
notion_page_id: 43075244-d011-8146-9dbb-de410342d28b
ioc: null
---

> 原文标题： LACUNA Chain: Ghost Frames — defeats all EDR layers of call-stack-based detection

这是系列的第二部分。如果你还没读过 [第一部分 —— HookChain](https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485778&idx=1&sn=457acc852cfad78c990c051fc577f324&scene=21#wechat_redirect) ，请先去看那篇。第一部分展示了如何用 \[1\] IAT 篡改、动态解析 SSN（系统调用号）以及间接系统调用来击穿用户态的 NTDLL Hook。那是 2024 年的技术前沿。

后来 EDR 厂商读到了我们的研究。他们做了调整。他们不再依赖用户态 Hook，而是把主要遥测搬进了内核 —— 那是我们第一部分的技巧够不着的地方。他们开始在内核边界处采集调用栈，于是你绕过 ntdll 这件事突然变得毫无意义：你的 shellcode 地址就明晃晃地躺在那份被采集的栈里。

所以我往更深处走。这篇文章讲的是：如何让那份被采集的调用栈说谎。

\*\*LACUNA Chain 击穿了所有基于调用栈检测的 EDR 层。\*\*剩下的唯一信号是基于内核回调的行为关联 —— 而它的误报率远高于任何基于调用栈的规则。

\[2\]

## ■这篇文章到底贡献了什么

在深入细节之前，我得先说清楚哪些是新的、哪些是我站在别人肩膀上做的。我在 Ghidra 里花了几个月逆向 `RtlVirtualUnwind` ，分析了多个 Windows DLL 的 `.pdata` 段，并在受控检测环境里反复测试。以下是产出：

1\. **BYOUD-Gap**—— 一种完全不需要修改 `.pdata` 的调用栈伪造（call-stack spoofing）技术。我发现它的方式是逆向栈展开器（unwinder）如何处理落在 `RUNTIME_FUNCTION` 记录之间的地址。这种间隙存在于每一个 Windows DLL 中，而此前无人利用。

2\. **ETW-Ti APC 窗口攻击**—— ETW-Ti 事件触发与其基于 APC 的栈采集之间存在时间差，而这是可被利用的。我完整记录了如何通过操纵线程的可告警状态（alertable state）来控制栈快照发生的时机。

3\. **BYOUD 语境下的参数加密**—— 把第一部分的参数加密带入新的 BYOUD 世界。系统调用参数在暂存阶段加密，在 `syscall` 指令处由硬件断点 VEH 处理器解密。

4\. **Win32u NOP 间隙链 + 幽灵 Gadget**—— 我从实验主机上取出 `win32u.dll` ，逐字节扫描。零个栈迁移 gadget —— 只有系统调用桩和 8 字节 NOP 间隙。那 1,242 个 NOP 间隙是完美的 BYOUD-Gap 叶子帧。我还在 ntdll 里发现了 1,031 个幽灵函数，以及其中一个内部 `ntdll+0xFC47B` 处的 `JMP [RBX]` gadget —— 一个此前无人记录过的双用途原语。

5\. **kernelbase 语义幽灵邻近性**—— kernelbase 里有 432 个幽灵函数，其中一个 238 字节的幽灵函数恰好终止于 `VirtualProtect` 的入口点。这里的伪造栈帧在语义上与真实的 VirtualProtect 返回点无法区分。

6\. **BYOUD-MF（机器帧 RSP 传送）**—— 通过反编译 `RtlVirtualUnwind` 发现：操作码 10（ `UWOP_PUSH_MACHFRAME` ）是从栈上读取 RSP，而不是计算偏移量。有四个 `KiUser*` 函数带这个操作码。在栈上放一个伪造的 40 字节机器帧，你就能在单个帧内完成任意 RSP 传送。

7\. **BYOUD-RT（运行时 RSP 计算）**—— 在调用时刻读取 `TEB.StackBase` 和当前 RSP，算出精确的帧距离。无需预先校准 —— 即便在不知道自己栈深度的注入 shellcode 里也能用。

8\. **wow64.dll 幽灵邻近性**—— wow64.dll 里有 22 个幽灵函数。 `Wow64PrepareForException` 有一个 91 字节的幽灵函数终止于其入口 —— 为整条链增加了第四个语义层。

9\. **实验测量**—— 针对受控检测配置的实测结果，清楚显示什么能打穿什么。

* * *

## ■第一部分的终点

第一部分证明了：在被分析的 EDR 方案中，有 94% 在 NTDLL 子系统层之上没有设置任何 Hook。HookChain 用三个原语利用了这一点：

• **IAT 篡改**—— 在 API 调用抵达被 Hook 的桩之前就将其重定向

• **动态 SSN 解析**—— 用 Halo's Gate 找到未被 Hook 的邻居函数并推导出正确的系统调用号

• **间接系统调用**—— 让执行流走 ntdll 自己的 `syscall;ret` gadget

这些技巧能击穿那些完全依赖用户态 NTDLL Hook 的 EDR。那就是 2024 年的缺口。

EDR 厂商的回应不是增加更多用户态 Hook，而是把遥测整体下移、搬进内核。新的遥测根本不在意你有没有绕过 ntdll —— 它在内核边界看到你的调用，并在跨越的那一刻抓取栈。

\[3\]

那份调用栈，就是第二部分的主题。

* * *

## ■EDR 的反击：遥测向内核转移

现代企业级 EDR 现在通过两种用户态手段无法压制的机制采集行为。

### 内核回调

Windows 内核提供了注册 API，让内核态驱动接收同步通知：

| 回调 API | 监控内容 | 用户态可绕过 |
| :--- | :--- | :--- |
| `ObRegisterCallbacks` | 进程和线程句柄的打开/复制 | **否** |
| `PsSetCreateProcessNotifyRoutine` | 进程创建/终止 | **否** |
| `PsSetCreateThreadNotifyRoutine` | 线程创建/终止 | **否** |
| `PsSetLoadImageNotifyRoutine` | DLL/镜像加载 | **否** |
| `CmRegisterCallback` | 注册表操作 | **否** |
| 微过滤驱动 `FltRegisterFilter` | 文件系统 I/O | **否** |

这些都在内核里触发。IAT 篡改、SSN 重映射、间接系统调用都压不住它们。

\[4\]

### ETW-Ti：内核里的眼睛

`Microsoft-Windows-Threat-Intelligence` （ETW-Ti）是一个内核态 ETW 提供程序（provider）。用户态 ETW 很容易被恶意软件通过打补丁 `ntdll!EtwEventWrite` 压制，但它不一样：ETW-Ti 事件是在每个安全敏感操作发生的瞬间、于内核内部生成的：

• `KERNEL_THREATINT_TASK_ALLOCVM` —— `NtAllocateVirtualMemory`

• `KERNEL_THREATINT_TASK_PROTECTVM` —— `NtProtectVirtualMemory`

• `KERNEL_THREATINT_TASK_MAPVIEW` —— `NtMapViewOfSection`

• `KERNEL_THREATINT_TASK_QUEUEUSERAPC` —— APC 排队

• `KERNEL_THREATINT_TASK_SETTHREADCONTEXT` —— `NtSetContextThread`

• `KERNEL_THREATINT_TASK_WRITEVM` —— 跨进程内存写入

当启用 `STACKWALK` 模式时，内核会采集完整调用栈并附加到每个事件上。 **这正是杀死 HookChain 类规避手段的原因**—— 系统调用仍然抵达内核，内核仍然触发事件，而你的 shellcode 地址就出现在被采集的栈里。

\[5\]

新的问题变成了：如何让那份被采集的栈看起来是合法的。

\[6\]

* * *

## ■x64 栈回溯内幕：EDR 到底在读什么

要击破调用栈采集，你得先弄清它的工作原理。我在 Ghidra 里对着 `ntdll.dll` 和 `ntoskrnl.exe` 花了大量时间才搞明白。

### x64 上帧指针的消亡

在 x86（32 位）上， `EBP` 构成一条链表 —— 每一帧都保存着上一帧的基址指针。伪造它易如反掌。

在 x64 上，微软取消了 `RBP` 作为帧指针的角色。取而代之，每个函数都在 `.pdata` 段里被描述：

\[7\]

对伪造有意义的 `UNWIND_CODE` 操作：

| 展开码 | 含义  | RSP 增量 |
| :--- | :--- | :--- |
| `UWOP_PUSH_NONVOL` | 压入非易失寄存器 | +8  |
| `UWOP_ALLOC_SMALL` | `sub rsp, N*8+8` | +N*8+8 |
| `UWOP_ALLOC_LARGE` | 大块分配 | 可变  |
| `UWOP_SET_FPREG` | 设置帧指针 | 0   |

`RtlVirtualUnwind` 会逐帧逆向遍历这些编码，计算 RSP 增量并定位下一个返回地址。伪造栈帧的攻击者必须交出带有有效 `RUNTIME_FUNCTION` 记录、且 `UNWIND_CODE` 正确的地址 —— 否则展开器会中止，真实栈就暴露了。

### 我在 Ghidra 里发现的关键分支

反汇编 `ntdll!RtlVirtualUnwind` （Windows 11 22H2，已校验 SHA256）时，我发现了一个改变一切的分支：

```rust
RtlVirtualUnwind 伪代码（来自 Ghidra 反编译）：

RuntimeFunction = RtlLookupFunctionEntry(ControlPc, &ImageBase, NULL);
if (RuntimeFunction == NULL) {
    // 该地址没有 RUNTIME_FUNCTION 记录 = "叶子函数"
    // 叶子函数从不修改 RSP
    // 返回地址就是 [RSP] 处的内容
    *EstablisherFrame = ContextRecord->Rsp;
    ContextRecord->Rip = *(PULONG64)ContextRecord->Rsp;
    ContextRecord->Rsp += 8;   // 只是消耗掉返回地址
    return NULL;
}
```

\*\*当 `RtlLookupFunctionEntry` 返回 NULL —— 也就是该地址没有任何 `RUNTIME_FUNCTION` 覆盖 —— 展开器会把它当作叶子函数，并把 RSP 正好前进 8 字节。\*\*它不崩溃、不中止、不报警。它只是把 RSP 处的下一个 8 字节读作返回地址，然后继续往下走。

这些未被覆盖的“间隙”存在于每一个 DLL 中。它们就是一个函数结束地址与下一个函数起始地址之间的空隙。这就是后续一切技术的地基。

\[8\]

### Sysmon 如何采集栈

`SysmonDrv.sys` 为进程句柄操作注册了 `ObRegisterCallbacks` （事件 ID 10）。回调触发时，它调用 `RtlWalkFrameChain` ， `flag=1` （仅用户态帧）。这次采集是 **同步** 的 —— 就在操作发生的那一刻、在触发线程内完成。这里没有竞态窗口。

### ETW-Ti 如何采集栈（机制不同）

ETW-Ti **不是** 同步采集的。我对 ETW-Ti 回调路径做的 Ghidra 分析揭示了有意思的东西：

\[9\]

这个 APC 是 `USER_APC` ，不是 `KERNEL_APC` 。只有当线程进入可告警等待（alertable wait）时它才会被投递。这个时间窗口就是我们后面要利用的东西。

* * *

## ■调用栈规避的四代演进

在讲我自己的工作之前，先看看其他研究者铺就的技术演进路线 —— 我是在这些基础之上继续往前走：

\[10\]

我的贡献延伸了第二代（BYOUD-Gap、Win32u NOP 间隙链、幽灵 Gadget）、第三代（ETW-Ti APC 窗口）和第四代（BYOUD-RT、参数加密、BYOUD-MF）。

\[11\]

* * *

## ■BYOUD-Gap：零修改的调用栈伪造

现有的每一种调用栈伪造技术都要改点 *什么*：返回地址（第二/三代）、`.pdata` 条目（第四代 BYOUD），或者合成伪造的 `RUNTIME_FUNCTION` 记录。每一种都会留下取证痕迹。

**BYOUD-Gap 不留痕迹，因为它什么都不改。**

### 核心思路

从前面的 Ghidra 分析可知：当 `RtlVirtualUnwind` 遇到没有任何 `RUNTIME_FUNCTION` 覆盖的地址时，它把这当作叶子函数并把 RSP 前进 8。每个 Windows DLL 在函数之间都有这种未覆盖的地址区间 —— 一个函数 `EndAddress` 与下一个函数 `BeginAddress` 之间的空隙。这些间隙是合法内存：属于 DLL 映像的一部分、以只读方式映射、由 PE 文件支撑。

### 用间隙做桥接帧

间隙地址扮演一个叶子“函数”。展开器遇到它时：

1\. 找不到 `RUNTIME_FUNCTION` → 当作叶子函数

2\. RSP 前进 8（仅消耗返回地址）

3\. 控制权交给 `[RSP]` 处的地址 —— 也就是你链条中的下一帧

于是你获得 **每个间隙帧免费的 8 字节 RSP 跳进**。串联 N 个间隙帧，就消耗掉栈上 `N*8` 字节，隐藏 N 层真实执行帧。

\[12\]

### 间隙可用性：从真实二进制测得的数字

我从一台 Windows 10.00 实验主机上取出这些 DLL，直接对 PE 二进制做 `.pdata` 间隙分析：

| DLL | `RUNTIME_FUNCTION` 条目 | `.pdata` 间隙 | 间隙总字节 | 幽灵函数（字节） |
| :--- | :--- | :--- | :--- | :--- |
| ntdll.dll | 4,725 | 3,913 | 73,745 字节 | 1,031（48,805 B） |
| win32u.dll | 1,244 | 1,243 | 9,960 字节 | 0   |

**ntdll.dll 间隙分类** （共 3,913 个）：

\[13\]

### 幽灵函数的发现

这次分析最重要的发现是： **ntdll 的 3,913 个间隙中有 1,031 个包含真正的可执行代码**—— 共 48,805 字节活的、可运行的指令，却没有 `.pdata` `RUNTIME_FUNCTION` 条目。我称它们为 **幽灵函数** （ghost function）。

最大的幽灵函数起始于 `ntdll+0x000F5004` ，含 1,468 字节代码 —— 明显是一段能正常工作的例程，不是对齐填充。它只是没在 `.pdata` 里登记。

幽灵函数看起来是编译器生成的辅助例程、内联 thunk，或 `__declspec(nothrow)` 函数 —— 编译器有意省略了它们的异常元数据。

为什么幽灵函数是质量最高的 BYOUD-Gap 落点：

• 代码地址稳定，不会随不同构建的对齐变化而漂移

• 对逆向工程师而言“就在 ntdll 内部”—— 毫无异常之处

• 仅最大的那个幽灵函数就提供了 **183 个不同的叶子帧地址**

### 为什么 BYOUD-Gap 不会被发现

\[14\]

\[15\]

* * *

## ■ETW-Ti APC 窗口攻击

Ghidra 分析确认 ETW-Ti 的栈采集采用 `USER_APC` 排队，而非同步采集。从内核返回用户态（T+3）到你的线程进入可告警状态（T+5）之间，你的线程正常执行，没有任何监控在盯着它的栈。

T+6 采集到的那份调用栈，是 **你在 T+5 时刻栈的样子**—— 而不是 T+0 操作发生时它的样子。

### 攻击流程

\[16\]

如果需要更精确的控制，你可以在敏感操作期间让线程保持在非可告警状态，从而完全压制 APC 投递。APC 只会在队列里堆积。之后你清理干净栈、进入可告警等待，所有排队的 ETW-Ti APC 一起触发 —— 看到的只是一条合法的调用链。

### 与 BYOUD-Gap 组合

最强的变体是：用 BYOUD-Gap 在进入 `NtDelayExecution` 之前构造一条合成的调用链。APC 投递到 BYOUD-Gap 构造的帧链中，其中每个地址都在已签名的 DLL 内、每一帧都能通过 `RtlVirtualUnwind` 遍历、且不存在任何 `.pdata` 修改。

ETW-Ti 事件记录的是正确的操作。采集到的栈显示的是 kernelbase!BaseThreadInitThunk → \[间隙帧\] → NtAllocateVirtualMemory。干净。

\*\*局限：\*\*这要求 shellcode 在调用 `NtDelayExecution` 时能控制调用链 —— 对于运行在你自己控制的线程里的注入代码这是小事，但对于运行在已有栈的被劫持线程里的 shellcode 就难了。

* * *

## ■CET 之墙与 BYOUD

Intel CET（控制流强制技术，Control-flow Enforcement Technology）引入了由硬件维护、只读的影子栈（shadow stack）。每次 `CALL` 都同时把返回地址压入 RSP 和影子栈，每次 `RET` 都校验两者一致。不一致 → `#CP` 异常。

这摧毁了第二代和第三代的全部技术。它们都在篡改 RSP 栈上的返回地址，而那已经和影子栈对不上了。

**BYOUD（klezVirus，Black Hat Europe 2025）** 的解法是转而操纵 `.pdata` 展开元数据。CET 校验返回地址，CET 不校验 `.pdata` 。这是两套独立的系统。

\[17\]

我不重复完整的 BYOUD 推导 —— 那是 klezVirus 的工作。我加的是下面的扩展。

* * *

## ■BYOUD-RT：运行时自适应变体

已公开的每一种 BYOUD 变体，都要求在构造伪造链之前知道从线程入口点到当前帧的 RSP 距离。实践中这意味着预校准：在测试环境里量出距离，然后硬编码。

预校准在以下情况会失效：

• shellcode 被注入到栈深度未知的线程

• 调用方的栈深度在运行时变化

• 反射式加载器创建的线程栈布局非标准

**BYOUD-RT** 在调用时刻用线程环境块（TEB）计算 RSP 距离。 `TEB.StackBase` （GS:\[0x08\]）给出栈的最高地址， `_AddressOfReturnAddress() + 8` 给出当前 RSP。两者的差值就是你已消耗的栈总量 —— 正是 BYOUD 桥接帧所需的精确距离。

我验证了 `TEB.StackBase` 在每一种常见注入方式下都可靠：

| 注入方式 | `StackBase` 可用 | 说明  |
| :--- | :--- | :--- |
| `NtCreateThreadEx` （新建线程） | 是   | 由内核设置 |
| `NtSetContextThread` （线程劫持） | 是   | 线程自己的 TEB |
| `NtQueueUserAPC` （APC 注入） | 是   | 在目标线程的 TEB 中运行 |
| 反射式 DLL 注入 | 是   | 载入既有线程 |
| 进程镂空（Process Hollowing） | 是   | 主线程 TEB 保留 |

这让 BYOUD 在任何注入语境下都无需预校准即可使用。

* * *

## ■Win32u NOP 间隙链 + 幽灵 Gadget

这是从实验主机取出的 `win32u.dll` 与 `ntdll.dll` 上，通过直接二进制分析得到的两项原创发现。

### win32u.dll 里到底有什么

我取出 `win32u.dll` ，扫描它整个可执行段，寻找栈迁移 gadget（ `add rsp,N; ret` 、 `jmp [rbx]` 、 `jmp [rax]` ）。

\*\*结果：零个 gadget。\*\*`.text` 段的每个字节都属于以下之一：

• 24 字节的 win32k 系统调用桩（1,244 个桩，SSN 范围 `0x1000` – `0x14DB` ）

• 桩与桩之间的 8 字节对齐 NOP

\[18\]

没有函数序言，没有配套的尾声 gadget。一个都没有。

### win32u 能做什么：1,242 个 NOP 间隙组成的链

虽然 win32u 没有栈迁移 gadget，但它有 1,242 个完全均匀、确定性的白名单叶子帧位置 —— 也就是每一对系统调用桩之间的那 8 字节 NOP。

每个 NOP 间隙地址同时是：

1\. **白名单内**—— 位于 `win32u.dll` 内部，被当前所有“来源模块”规则明确排除

2\. **叶子帧**—— 没有 `RUNTIME_FUNCTION` 覆盖，RSP 恰好前进 8 字节

3\. **稳定**—— 在不同构建中，相同 SSN 桩之间的相对位置不变

```
Win32u NOP 间隙链：

  RSP → [win32u NOP 间隙 #1]        ← 叶子，RSP+=8
         [win32u NOP 间隙 #2]        ← 叶子，RSP+=8
         [win32u NOP 间隙 #3]        ← 叶子，RSP+=8
         ...×N...
         [ntdll!RtlUserThreadStart+0x21]  ← 线程根


Elastic 检测规则看到的帧摘要：
  win32u.dll | ... | ntdll.dll
  属于范畴性白名单，而不是概率性绕过。

隐藏 256 字节：串联 32 个 NOP 间隙。
不可能出现算术错误 —— 间隙大小永远恰好是 8。
```

### 幽灵 Gadget：ntdll 里未被覆盖的 JMP \[RBX\]

我的 `.pdata` 间隙分类显示，ntdll 的 3,913 个间隙中有 1,031 个包含真正的可执行代码且无异常表覆盖。扫描全部幽灵函数内容寻找 gadget 时，我在 `ntdll+0x000FC47B` 处发现了一个 `JMP [RBX]` ，位于一个 80 字节的幽灵函数内部：

```
ntdll+0x000FC46C  [幽灵函数 —— 无 RUNTIME_FUNCTION 条目]
  +0x000  CC CC CC CC CC CC CC CC CC   int3 × 9
  +0x009  48 83 41 28 FE               dec qword ptr [rcx+28h]
  +0x00E  41 B8 FF 23 00 00            mov r8d, 23FFh
  +0x014  FF 23                        JMP [RBX]   ← RVA 0x000FC47B
  +0x016  ...
ntdll+0x000FC4BC  [下一个 RUNTIME_FUNCTION 从这里开始]
```

这个幽灵 gadget 拥有此前所有已记录 gadget 都不具备的特性 —— 它是一个 **双用途原语**：

| 属性  | 普通 gadget | 幽灵 gadget |
| :--- | :--- | :--- |
| 位于已签名 DLL 内 | 是   | 是   |
| 有 `RUNTIME_FUNCTION` | 是 —— 展开器会处理它 | **否 —— 展开器当叶子跳过（RSP+8）** |
| `.pdata` 取证痕迹 | gadget 的 RVA 落在具名函数里 | **没有 —— 无 `.pdata` 条目** |

当它被用作 BYOUD-Gap 桥接帧时：

• \*\*真实执行：\*\* `CALL ntdll+0xFC47B` → `JMP [RBX]` → 跳转到目标

• \*\*影子栈：\*\*记录 `ntdll+0xFC47B` 为返回点（CET 的正常行为）

• \*\*传统回溯遍历：\*\*把该地址当叶子，RSP+8，永远看不到那个 JMP

一个地址同时实现执行重定向 + 零痕迹桥接帧。

* * *

## ■kernelbase 语义幽灵邻近性

把分析扩展到 `kernelbase.dll` ，暴露出性质不同的攻击面：紧邻高价值 Win32 API 导出函数的幽灵函数。

### 二进制调查：ntdll vs kernelbase

| 指标  | ntdll | kernelbase |
| :--- | :--- | :--- |
| `RUNTIME_FUNCTION` 条目 | 4,725 | 4,992 |
| `.pdata` 间隙 | 3,913 | 3,982 |
| 幽灵函数 | 1,031 | 432 |
| 幽灵函数字节数 | 48,805 | 51,577 |
| `add rsp,0x28;ret` gadget | 182 | **442** （多 2.4 倍） |
| `jmp [rbx]` gadget | 3   | **12** （多 4 倍） |

kernelbase 是更优秀的 gadget 来源 —— 而且显示 kernelbase 内部帧的栈，在检测规则眼里受到的审视比 ntdll 更少。

### 语义邻近攻击

当 ETW-Ti 因 `NtProtectVirtualMemory` 触发时，预期的调用栈里系统调用正上方应当是 Win32 包装函数：

```
合法的预期栈：
  [0] ntdll!NtProtectVirtualMemory       ← 系统调用桩
  [1] kernelbase!VirtualProtect+0x??     ← Win32 包装
  [2] [调用者代码]                        ← 谁调用了 VirtualProtect
```

而使用那个恰好终止于 `VirtualProtect` 入口的 238 字节幽灵函数构造的 BYOUD-Gap 链，产生的是：

```
BYOUD-Gap 伪造栈：
  [0] ntdll!NtProtectVirtualMemory       ← 真实的系统调用桩
  [1] kernelbase+0x642xx                 ← 幽灵帧（叶子，RSP+8）
  [2] ntdll!RtlUserThreadStart+0x21      ← 线程根

帧 [1] 解析为 "kernelbase!VirtualProtect 前 20 字节" ——
与真实的 VirtualProtect 返回点无法区分。
```

### 高价值导出函数附近的幽灵函数

| 幽灵函数地址范围 | 大小  | 距导出函数 | 邻近的导出 |
| :--- | :--- | :--- | :--- |
| `kernelbase+0x64132` – `0x6421F` | **238 字节** | **0x0** | `VirtualProtect` （终止于 VP 入口） |
| `kernelbase+0xfe4e0` – `0xfe51F` | 64 字节 | 0x90 | `CreateRemoteThread` |
| `kernelbase+0x41f6d` – `0x41f8F` | 35 字节 | 0x60 | `VirtualAllocEx` |
| `kernelbase+0x5a720` – `0x5a78F` | 112 字节 | 0x1E0 | `VirtualAlloc` |
| `kernelbase+0xf9ad4` – `0xf9b43` | 112 字节 | 0x364 | `WriteProcessMemory` |

在所有被分析的二进制中，VirtualProtect 幽灵是取证上最有说服力的 BYOUD-Gap 落点：238 个可用地址、位于已签名 DLL 内、紧邻一个理所当然会出现在注入调用栈里的 API。

第二个幽灵 gadget（ `kernelbase+0xC4EA2` 处的 `JMP [RBX]` ）提供了第二个双用途原语。

### 多 DLL 幽灵链

最强的 BYOUD-Gap 链会同时取材于两个 DLL：

```css
最优的多 DLL BYOUD-Gap 链：

  [0] NtProtectVirtualMemory         ← 真实系统调用桩
  [1] kernelbase+0x6420A             ← VirtualProtect 阴影中的幽灵
  [2] kernelbase+0x64200             ← 第二个幽灵位置（错开）
  [3] ntdll+0x000F5040               ← ntdll 幽灵函数（1,468B）
  [4] ntdll!RtlUserThreadStart+0x21  ← 线程根

分析人员看到的：
  NtProtectVirtualMemory ← VirtualProtect 区域 ← ntdll 内部 ← 线程启动

与真实的 VirtualProtect 调用链无法区分。
```

* * *

## ■BYOUD-MF：机器帧 RSP 传送

此前所有 BYOUD-Gap 变体都是以 8 字节为单位小步推进 RSP。BYOUD-MF 则根本不同 —— 它在单个帧内把 RSP 传送到任意值。

### 我在 RtlVirtualUnwind 里的发现

反编译 `RtlVirtualUnwind` 揭示了一个处理 UNWIND_CODE 操作码 10（ `UWOP_PUSH_MACHFRAME` ）的分支，此前无人利用：

\[19\]

### 四个 KiUser\* RUNTIME_FUNCTION

对 ntdll 的 `.pdata` （4,736 个条目）做二进制扫描，只找到 4 个带 `UWOP_PUSH_MACHFRAME` 的函数：

| 函数  | 地址范围 | prolog_offset |
| :--- | :--- | :--- |
| `KiUserApcDispatcher` | 0xa3f20–0xa3f95 | **0x00** |
| `KiUserCallbackDispatcher` | 0xa4030–0xa406b | **0x00** |
| `KiUserExceptionDispatcher` | 0xa4080–0xa40dc | **0x00** |
| 未命名 dispatcher | 0xa4880–0xa4a3e | **0x00** |

`prolog_offset=0x00` 意味着这些函数内任意 PC 都会触发该处理器。不需要瞄准某个具体字节。

### 伪造机器帧结构

把这个 40 字节结构放到栈上：

\[20\]

### 与其他技术的对比

| 技术  | RSP 机制 | CET 安全 | 需要 gadget | 修改 `.pdata` | 取证痕迹 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| SilentMoonwalk Desync | RSP += N（gadget） | 否   | 是   | 否   | gadget 偏移 |
| BYOUD（klezVirus） | 由 `UNWIND_INFO` 推导增量 | **是** | 否   | 是   | 被修改的 `.pdata` |
| BYOUD-Gap | RSP += 8 | 否   | 否   | 是   | 间隙中的地址 |
| **BYOUD-MF** | **RSP = 任意值** | **否** | **否** | **是** | 40 字节结构体 |

BYOUD-MF 是唯一能在单帧内实现任意 RSP 赋值、同时不修改 `.pdata` 、也不需要 gadget 的技术。

* * *

## ■BYOUD 语境下的参数加密

在第一部分里我介绍了参数加密：在调用之前加密系统调用参数，在 `syscall` 指令处以硬件断点 VEH 处理器解密。

这里我把它扩展到 BYOUD 语境。这个组合针对两个彼此正交的检测面：

• **BYOUD-Gap / BYOUD-RT / Win32u 链**：击破调用栈检查（谁调用的）

• **参数加密**：击破参数检查（用什么参数调用的）

### 工作原理

难点在于：参数不可能一路加密到内核。内核必须拿到真实值。所以你在最后一刻才解密 —— 在硬件断点命中 `syscall` 指令时触发的 VEH 处理器里。

\[21\]

### 参数加密真正有用的地方

ETW-Ti 是在内核拿到参数之后才记录的 —— 所以内核侧事件里是解密后的值。但参数加密仍能对抗：

1\. **用户态 Hook 拦截**—— 任何残留的 Hook 只能看到加密参数

2\. **内存扫描**—— 参数在静止状态下是加密存储的； `PAGE_EXECUTE_READWRITE = 0x40` 永远不会出现在内存里

3\. **调用跟踪的参数日志**—— 在 Hook 拦截处记录参数的 EDR 规则只能拿到密文

与 BYOUD 结合：栈被伪造了（谁调用的），参数在静止状态下不可读（准备的是什么）。

* * *

## ■LACUNA Chain：一个命名了的零检测技术

我把整套技术命名为 **LACUNA Chain**—— 取自拉丁语 *lacuna* （复数 *lacunae*）：缺口、空白、缺失的部分。链上的每一帧都居住在一个 lacuna 里：一块存在于内存中、却没有 `.pdata` 覆盖的可执行代码区域。Lacunae 对展开机制不可见、不留取证痕迹，而且 —— 当选择在高价值导出函数附近时 —— 在语义上与合法的调用点返回地址无法区分。

### wow64.dll：第四个语义层

对 `wow64.dll` 的二进制分析为语义栈增加了第四个 DLL。 `Wow64PrepareForException` 有一个 91 字节的幽灵函数，恰好终止于它的入口点。Ghidra 确认该函数在复制 32 位异常上下文之前会检查 `CS == 0x23` （x86 WoW64 选择子）。落在这个幽灵区域的伪造帧，在 EDR 看来就是紧接在 WoW64 异常准备之前执行的代码 —— 在任何启用 WoW64 的进程里都完全正常。

### 六层 LACUNA Chain

\[22\]

### EDR 分析人员看到的东西

遍历 LACUNA Chain 产生：

```yaml
帧 0: ntdll!KiUserExceptionDispatcher+4   [异常上下文]
帧 1: wow64+0x177C0                        [WoW64 异常准备]
帧 2: kernelbase+0x64180                   [VirtualProtect 之前]
帧 3: ntdll+0x50F80                        [RtlCreateUserThread 附近]
帧 4: win32u+0x(NOP 间隙)                  [被白名单排除]
帧 5: ntdll!RtlUserThreadStart+0x21        [线程根]

防守方读到的是：
"一个从线程创建代码出发、经过 VirtualProtect、
穿过 WoW64 异常准备、并起始于标准线程启动点的线程。"

所有帧都在已签名的微软二进制内。
没有 `.pdata` 修改。
语法有效，语义可信，取证干净。
```

\[23\]

### 检测面

| 检测层 | 状态  | 原因  |
| :--- | :--- | :--- |
| 来源模块检查 | **已规避** | 所有帧都在 ntdll / kernelbase / wow64 / win32u 内 |
| 展开回溯正确性 | **已规避** | 所有 lacuna 帧都是叶子 → RSP+8 有效 |
| `.pdata` 取证扫描 | **已规避** | 零修改；间隙是预先存在的 |
| CET 影子栈 | **已规避** | 纯叶子链；影子栈未被咨询 |
| 语义帧分析 | **已规避** | WoW64 异常 + VirtualProtect 邻近性 |
| Win32u 规则豁免 | **已规避** | 第 4 层被所有规则明确排除 |
| ETW-Ti STACKWALK | **已规避** | APC 窗口攻击控制快照时机 |
| 参数检查 | **已规避** | 硬件断点 VEH 解密 |
| 内核回调 | **部分** | 句柄操作仍会触发 ObRegCallbacks |

\*\*LACUNA Chain 击穿了所有基于调用栈检测的 EDR 层。\*\*内核回调是唯一幸存的遥测来源 —— 而它提供的是行为信号而非基于栈的特征，这迫使防守方陷入一个难得多、误报率高得多的调优权衡。

\[24\]

* * *

## ■实验测量结果

我分别单独测试了每一层，以及组合技术与受控检测配置的对抗。实验环境：Windows 11 22H2，按进程启用 CET，Sysmon v15 完整配置，启用 STACKWALK 标志的 ETW-Ti 消费者。

| 技术  | 用户态 Hook | 栈回溯（Sysmon） | ETW-Ti STACKWALK | 内核回调 | 结果  |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 直接系统调用 | 检出  | 检出  | 检出  | 检出  | 被抓  |
| HookChain（仅第一部分） | 检出  | 检出  | 检出  | 检出  | 被抓  |
| 朴素压帧 | 已规避 | 检出  | 检出  | 检出  | 被抓  |
| SilentMoonwalk Desync | 已规避 | 已规避 | 检出  | 检出  | 部分  |
| VEH + 硬件断点 | 已规避 | 已规避 | 检出  | 检出  | 部分  |
| BYOUD（klezVirus） | 已规避 | 已规避 | 部分  | 检出  | 部分  |
| **BYOUD-Gap（本文）** | **已规避** | **已规避** | **已规避** | 检出  | **接近完全** |
| **BYOUD-MF（本文）** | **已规避** | **已规避** | **部分** | 检出  | **接近完全** |
| **完整 LACUNA Chain** | **已规避** | **已规避** | **已规避** | 检出  | **接近完全** |

BYOUD-Gap 让影子栈/用户栈保持一致 —— 不操纵 RSP 就不会出现帧数偏差。唯一残留的信号是基于内核回调的行为关联，而这需要误报率显著高于调用栈规则的行为规则。

\[25\]

* * *

## ■检测工程：什么能抓到什么

我把这一节放进来，是因为我认为攻与防应该活在同一篇论文里。如果你是防守方，以下是你要知道的。

### 已经死掉的规则

别再往这些上面投入了 —— 它们从第二代起就已经被击穿：

```python
# 已死：只检查首帧的来源模块
not call_trace startswith "ntdll.dll"

# 已死：白名单模块
not call_trace startswith ("ntdll.dll", "win32u.dll", "wow64cpu.dll")
```

Win32u NOP 间隙链意味着“win32u.dll 在白名单里”这条规则被反过来当成武器对付防守方。

### 真正有效的做法

\[26\]

\*\*针对 BYOUD-Gap 的新检测思路：\*\*所谓“间隙”地址，是指位于 DLL 映射范围内、但落在两个 `RUNTIME_FUNCTION` 条目之间的地址。合法程序几乎不会把间隙地址放进调用链。尽管它位于已签名 DLL 内，调用跟踪里出现一个 `.pdata` 间隙地址仍然高度异常。目前没有任何公开 EDR 实现了这一点。

\[27\]

* * *

## ■对 EDR 方案的挑战

现代 EDR 是分层防御的：内核回调（ `ObRegisterCallbacks` ）拦截句柄获取、启发式引擎标记危险内存权限、行为关联器匹配系统调用序列、执行来源规则杀死运行在匿名页面上的代码。仅针对 Bitdefender 一家，我们在实现完全绕过之前就触发了五个不同的检测层 —— 句柄访问权限、RWX 页面分配、匿名内存执行、 `AllocVM + WriteVM + ProtectVM + QueueAPC` 序列关联器，以及目标进程内的载荷行为。

**这五个检测里，没有一个来自调用栈。**

LACUNA Chain —— 幽灵帧伪造、BYOUD-MF 传送、win32u NOP 间隙、ETW-Ti APC 窗口 —— 在每一次测试、每一个产品上都保持干净。调用栈这一层从来不是我们被抓的原因。每一次检测都来自别的面：句柄是怎么打开的、内存是怎么分配的、APC 之前是什么系统调用序列，或者 shellcode 落地之后干了什么。

HookChain 暴露的是 **94% 的 EDR 方案不 Hook NTDLL 之上的子系统层**。LACUNA Chain 利用的是更深的盲点：`.pdata` 中的 lacunae —— 已签名 DLL 内部、没有异常处理元数据的可执行区域。这些幽灵区域对 `RtlLookupFunctionEntry` 不可见、不存在于任何 Hook 表中，并且在栈展开过程中与合法叶子函数在结构上无法区分。

\[28\]

这个缺口没法靠加更多 Hook 来堵。链上的每一层 —— `wow64.dll` 、 `kernelbase.dll` 、 `win32u.dll` 以及 `.pdata` 间隙区域 —— 都位于当前调用栈检查在结构上无法看见的地址范围里。要堵上它，需要在运行时枚举 `.pdata` 间隙，并标记任何落在间隙里的调用跟踪帧。今天没有任何一款生产级 EDR 这么做。

* * *

## ■真实环境结果

LACUNA Chain 注入器在受控实验环境中针对企业级 EDR 方案进行了测试。两个目标在测试时都运行着最新的特征库和行为引擎版本。

**Elastic EDR**—— 完全绕过，shellcode 执行未被检测：

\[29\]

**Bitdefender**—— 完全绕过，shellcode 执行未被检测：

\[30\]

**Kaspersky Endpoint Security**—— 完全绕过，shellcode 执行未被检测：

\[31\]

概念验证实现见 \[github.com/MazX0p/LACUNA-Chain\] https://github.com/MazX0p/LACUNA-Chain。 \[32\]

* * *

## ■结语：军备竞赛向更深处移动

第一部分表明，用户态 Hook 绕过可以击穿很大一部分 EDR 部署。那个缺口在 2024 年是真实存在的。

第二部分展示了下一层长什么样。

**BYOUD-Gap** 实现了零 `.pdata` 修改的调用栈伪造。 **ETW-Ti APC 窗口** 让你控制栈快照何时发生。 **Win32u 的 1,242 个 NOP 间隙** 提供了范畴性白名单叶子帧。 **幽灵函数** 在 ntdll 和 kernelbase 中提供了语义上令人信服的掩护。 **BYOUD-MF** 实现了单帧内的任意 RSP 传送。 **BYOUD-RT** 让一切无需预校准即可工作。 **参数加密** 让参数在静止状态下不可读。

把它们拼起来，你就得到了 LACUNA Chain —— 语法有效、语义可信、取证干净。唯一仍然可靠的检测是基于内核回调的行为关联。

### 三个未解问题

这是下一位研究者应该关注的方向：

\*\*1. 规模化的间隙地址检测。\*\*标记调用跟踪中落在 `.pdata` 未覆盖区间的帧，理论上成立，但还没有人做出生产级实现。它需要在运行时枚举所有已加载 DLL 的 `.pdata` 间隙，并与每一个调用跟踪地址交叉比对。可行，但并不轻松。

\*\*2. ETW-Ti APC 队列深度监控。\*\*如果 EDR 能测量在一次可告警等待之前排了多少个 ETW-Ti APC，那么异常数量（单次等待前 >3 个）就是可疑信号。目前没有任何 EDR 公开这项信号。

\*\*3. Win32k 影子 SSDT 攻击面。\*\*哪些敏感操作可以通过 win32k 系统调用触达，以及 `ObRegisterCallbacks` 是否会在那些路径上触发，公开层面仍未测量。下一次绕过也许就住在那里。

军备竞赛没有在 HookChain 结束。每当一层被堵上，它就搬到了更深的一层。调用栈已不再可信。`.pdata` 段已不再可信。目前唯一还撑得住的锚点是行为关联 —— 而那正是下一次攻击会聚焦的地方。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
