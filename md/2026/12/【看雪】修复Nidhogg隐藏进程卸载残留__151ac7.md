---
title: 【看雪】修复Nidhogg隐藏进程卸载残留
source: https://bbs.kanxue.com/thread-293749.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T06:56:09+08:00
trace_id: 5957a79c-e0ce-425d-ab6a-5ef146924cb7
content_hash: 765c3debf4a3fdff2ea51fc4aba47ae091f0d495a621de80a1ff819f5fcef264
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 23
  succeeded: 23
  failed_urls: []
notion_page_id: 42975244-d011-816e-87af-e41b6790caa3
ioc: null
---

> 代码库：Nidhogg（Idov31/Nidhogg，master 分支）  
> 核心源码： `Nidhogg\ProcessHandler.cpp` 、 `ProcessHandler.h` 、 `ListHelper.hpp` 、 `Nidhogg.cpp` 、 `IrpHandlers.cpp`  
> 调试环境：Win10 LTSC 2019（build 17763）双机调试，Windbg Preview  
> 本文示例值统一约定（以你机器实测为准）：notepad.exe B，PID = 3110（0xC26），EPROCESS = `ffffc78f9a1e3080` ；LTSC 2019 下 ActiveProcessLinks 偏移 = **0x2e8**、ProcessLock 偏移 = **0x2d8**，故节点地址 = **`ffffc78f9a1e3308`**

* * *

## 0x00 摘要

Nidhogg 用 DKOM 隐藏进程：把目标进程 `_EPROCESS.ActiveProcessLinks` 从内核的活动进程链表上摘下来，任务管理器等枚举工具就"看不见"它了。但它的善后逻辑有个经典缺陷—— **清理隐藏进程列表（ `process clear hidden` ）或卸载驱动时，只释放了驱动自己的记录（HiddenProcessEntry），从来没有把摘掉的链表节点恢复回去**。

后果有二：

1.  **卸载残留**：被隐藏的进程从任务管理器、 `NtQuerySystemInformation` 等一切枚举视图中永久消失，只能重启恢复；
2.  **池损坏**：被摘节点的 Flink/Blink 仍指向旧邻居（悬挂指针）。进程退出时内核会无条件再次摘链，顺着这些悬挂指针把已释放/复用的邻居池内存写坏，轻则链表悬挂、重则 `0x19 BAD_POOL_HEADER` / `0xC1` 蓝屏。

本文按"现象 → 复现 → 根因 → 修复 → 验证"的顺序，用双机调试亲手把每个缺陷复现出来、解释清楚，再给出修复方案并逐条验收。

* * *

## 0x01 背景：Nidhogg 的 DKOM 进程隐藏原理

### 1.1 ActiveProcessLinks 与活动进程链表

`ActiveProcessLinks` 是 `_EPROCESS` 结构体内嵌的一个 `_LIST_ENTRY` （16 字节双向链表节点，Flink + Blink 两个指针）。内核用它在所有"活着"的进程之间串成一条全局双向循环链表，链表的头是一个独立的内核全局变量 `PsActiveProcessHead` （ntoskrnl 导出符号，不属于任何进程）。System（pid 4）是表头之后的第一个真实节点。

在 EPROCESS 里的位置（LTSC 2019 / 1809 公开符号布局）：

```python
nt!_EPROCESS
   +0x2d8 ProcessLock        : _EX_PUSH_LOCK     <- 8 字节锁
   +0x2e0 UniqueProcessId    : Ptr64 Void        <- 进程 PID
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY       <- 16 字节（Flink + Blink）
```

> 其他版本偏移不同：1507 ~~1607/1903/1909 为 0x2f0；1703~~ 1809 为 0x2e8；24H2/25H2 为 0x1d8；2004~23H2 为 0x448。本文统一按 LTSC 2019 的 0x2e8 举例。

**这条链表只管"枚举"这一件事**，要避免三个常见误解：

-   **进程调度不用它**——调度走 `KPROCESS` 的 `ProcessListEntry` ，挂在 `KiProcessListHead` 上。所以摘掉 ActiveProcessLinks，进程照样被 CPU 调度、照常运行；
-   **PID 查找不用它**—— `OpenProcess` 、 `PsLookupProcessByProcessId` 走句柄表（ `PspCidTable` ）。所以隐藏后按 PID 照样能打开它（反 DKOM 检测也正是靠枚举句柄表交叉比对）；
-   **对象生命周期不用它**——EPROCESS 何时释放由引用计数决定，跟它在不在链表里无关。

摘链用 A—B—C 举例最直观。初始状态（每个字段都指向"对方的 ActiveProcessLinks 字段"）：

```python
A.Flink = B      B.Flink = C
C.Blink = B      B.Blink = A
```

对 B 摘链（ `RemoveEntryList` ）之后：

```python
A.Flink = C      ← A 跳过 B 直接指向 C（只改了这一处）
C.Blink = A      ← C 跳过 B 指回 A（只改了这一处）
B.Flink = C      ← 不变！B 仍指向旧后继
B.Blink = A      ← 不变！B 仍指向旧前驱
```

**摘链只修改了邻居 A、C 的字段，B 自己的两个指针原样保留。** 这个"摘而不清"是后面一切麻烦的根源，也是恢复（unhide）得以实现的前提。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c96f1c61af6e0b73.webp)

### 1.2 ProcessLock 与锁协议

`ProcessLock` 紧挨着 `ActiveProcessLinks` （中间夹着 `UniqueProcessId` ），这不是巧合——它就是专门保护"这个节点/这条链表操作"的锁：

-   Windows 8 之前，内核用一把全局的 `PspActiveProcessMutex` 管整条链表，多核争用严重；
-   Win8 之后改成 **每个进程自带一把 ProcessLock**。内核在 `PspInsertProcess` 把新节点插进链表、在进程退出收尾把节点摘除时，持的都是 **目标进程自己的 ProcessLock（独占 PushLock）**。

Nidhogg 的 `GetProcessLockOffset()` 查表 + `ExAcquirePushLockExclusive` （ `ProcessHandler.cpp:111-112` ）就是刻意与内核保持同一把锁、同一协议——驱动摘链和内核自身的链表操作才能互斥，而不是自创一套锁。

### 1.3 摘链与恢复的实现

完整调用链：

```python
NidhoggClient.exe process hide <pid>        (NidhoggClient\ProcessHandler.cpp:357-363)
  └─ DeviceIoControl(IOCTL_HIDE_UNHIDE_PROCESS, {pid, hide=true})
       └─ Nidhogg!NidhoggDeviceControl 分发  (Nidhogg\IrpHandlers.cpp:98-132)
            └─ data->Protect ? HideProcess(pid) : UnhideProcess(pid)
                 └─ ProcessHandler::HideProcess (Nidhogg\ProcessHandler.cpp:87-134)
```

客户端就是一次普通 IOCTL，没有魔法：

```c
// NidhoggClient\ProcessHandler.cpp:357-363
bool ProcessHandler::Hide(_In_ DWORD pid, _In_ bool hide) {
	DWORD returned;
	IoctlProcessEntry hiddenProcess = { pid, hide };
	return DeviceIoControl(*hNidhogg.get(), IOCTL_HIDE_UNHIDE_PROCESS,
		&hiddenProcess, sizeof(hiddenProcess), nullptr, 0, &returned, nullptr);
}
```

`HideProcess` 逐段拆解（ `ProcessHandler.cpp:87-134` ）：

```c
NTSTATUS ProcessHandler::HideProcess(_In_ ULONG pid) {
	PEPROCESS targetProcess;
	HiddenProcessEntry entry = { 0 };
	...
	// ① 按版本查偏移（RtlGetVersion 拿 build 号，查表得 ActiveProcessLinks/ProcessLock 偏移）
	ULONG activeProcessLinkListOffset = GetActiveProcessLinksOffset();
	ULONG lockOffset = GetProcessLockOffset();

	// ② 防 PID 复用：拿带引用的 EPROCESS（引用未释放，内核不会销毁它）
	status = PsLookupProcessByProcessId(ULongToHandle(pid), &targetProcess);   // L103
	if (!NT_SUCCESS(status)) return status;

	// ③ 算节点地址：EPROCESS 基址 + 0x2e8
	PLIST_ENTRY processListEntry = reinterpret_cast<PLIST_ENTRY>(
		reinterpret_cast<ULONG_PTR>(targetProcess) + activeProcessLinkListOffset); // L108

	// ④ 加锁：目标进程自己的 ProcessLock（与内核同一协议）
	PEX_PUSH_LOCK listLock = reinterpret_cast<PEX_PUSH_LOCK>(
		reinterpret_cast<ULONG_PTR>(targetProcess) + lockOffset);                 // L111
	ExAcquirePushLockExclusive(listLock);                                        // L112

	// ⑤ 先记账：存 {Pid, 节点地址} 到驱动私有链表 hiddenProcesses（堆上分配）
	entry.OriginalEntry = processListEntry;                                      // L115
	entry.Pid = pid;
	if (!AddHiddenProcess(entry)) { ... }

	// ⑥ 后动手：摘链（可能抛异常，失败则回滚）
	__try {
		RemoveEntryList(processListEntry);                                       // L125
	}
	__except (EXCEPTION_EXECUTE_HANDLER) { ... }

	ExReleasePushLockExclusive(listLock);                                        // L131
	ObDereferenceObject(targetProcess);                                          // L132
	return status;
}
```

记录结构（ `ProcessHandler.h:20-30` ）：

```c
struct HiddenProcessEntry {
	LIST_ENTRY Entry;          // 挂在驱动私有链表上
	ULONG Pid;                 // 被隐藏进程的 PID
	PLIST_ENTRY OriginalEntry; // 指向被摘除的 ActiveProcessLinks 节点（= EPROCESS+0x2e8）
};

struct ProcessList {
	SIZE_T Count;
	PushLock Lock;             // 保护驱动私有链表
	PLIST_ENTRY Items;
};
```

`RemoveEntryList` 展开只有四行（wdm.h）：

```c
Flink = Entry->Flink;
Blink = Entry->Blink;
Blink->Flink = Flink;   // 前驱的 Flink 跳过本节点
Flink->Blink = Blink;   // 后继的 Blink 跳过本节点
```

**注意它不修改 Entry 自身的 Flink/Blink**——这就是 1.1 节说的"摘而不清"。

恢复函数 `UnhideProcess` （ `ProcessHandler.cpp:147-187` ）的实现思路：不依赖摘链时留下的旧邻居（那些可能已经死了），而是以 **System 进程（pid 4）的 ActiveProcessLinks 为锚点**：

```c
status = PsLookupProcessByProcessId(ULongToHandle(SYSTEM_PROCESS_PID), &targetProcess); // 找 pid 4
PLIST_ENTRY processListEntry = /* System 进程的 ActiveProcessLinks */;
PEX_PUSH_LOCK listLock = /* System 进程的 ProcessLock */;
ExAcquirePushLockExclusive(listLock);

InsertHeadList(processListEntry, entryToRestore->OriginalEntry);   // 关键：挂回 System 之后
ExReleasePushLockExclusive(listLock);
ObDereferenceObject(targetProcess);

// 恢复完成后把私有记录删掉
status = RemoveListEntry<ProcessList, HiddenProcessEntry>(&hiddenProcesses, entryToRestore) ...;
```

挂回的位置只影响枚举顺序，不影响正确性。

#### 实操：在 WinDbg 里手动隐藏一个进程

原理懂了，动手玩一次。目标机先打开 notepad，主机断下：

```python
1: kd> !process 0 0 notepad.exe
PROCESS ffffc86fdd6b080
    SessionId: 1  Cid: 19d4    Peb: 7c3a1df000  ParentCid: 121c
    DirBase: 11080000  ObjectTable: ffff848561c6b780  HandleCount: 293.
    Image: notepad.exe
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d97f385225c3934e.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6e350513a9db6a9c.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/20dc40c2242863d4.webp)

字段含义： `PROCESS ffffc86fdd6b080` = EPROCESS 地址； `Cid: 19d4` = PID 的十六进制（十进制 6612）； `Peb` = 进程环境块； `ParentCid` = 父进程 PID； `DirBase` = 页目录基址； `ObjectTable` = 句柄表； `Image` = 进程名。

然后手动摘链（4 条命令，完全模拟 `RemoveEntryList` 的两步写）：

```python
1: kd> dt _EPROCESS ffffc86fdd6b080 ActiveProcessLinks
nt!_EPROCESS
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xfffff803`1502c680 - 0xffffc86`fe67e368 ]

1: kd> r rcx = ffffc86fdd6b080 + 0x2e8     ; rcx = B 节点地址
1: kd> r rdx = poi(@rcx)                    ; rdx = B.Flink = 后继 C 的节点
1: kd> r r8  = poi(@rcx+8)                  ; r8  = B.Blink = 前驱 A 的节点
1: kd> eq @r8 @rdx                          ; A.Flink = C（A 跳过 B）
1: kd> eq @rdx+8 @r8                        ; C.Blink = A（C 跳回 A）
1: kd> g
```

命令含义： `r rcx = 表达式` 给寄存器赋值（ `rcx + 0x2e8` 就是算节点地址）； `poi(@rcx)` 读取 rcx 指向的指针值（即 Flink）； `eq @r8 @rdx` 往 r8 指向的地址写入 8 字节（四字）rdx 的值。注意这里为什么用 `eq` 而不用 `ed` —— `ed` 只能写 4 字节，而 `@rdx` 是 64 位指针，装不下，WinDbg 会报 `Overflow error` 。所以写链表指针必须用 `eq` 。

> 提醒：手动演示 **没有加锁**，只是教学演示；真正的隐藏走驱动，有 ProcessLock 保护。  
> 本节沿用你实测录屏里的会话值（EPROCESS = `ffffc86fdd6b080` 、Cid = 19d4）；从 0x04 起统一改用示例值 `ffffc78f9a1e3080` （Cid = 0xC26），两者只是不同次实验的机器地址，逻辑完全一致。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/092e90ca2beca481.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6aabde57119e51d2.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/426f721dfb71368c.webp)

* * *

## 0x02 现象描述

### 2.1 清理列表/卸载后进程永久隐身

正常操作序列： `process hide <pid>` 隐藏 notepad → 任务管理器消失（这是预期行为）；然后执行 `process clear hidden` （或 `sc stop Nidhogg` 卸载驱动）→ 驱动日志显示 "Hidden processes cleared"，记录确实清掉了—— **但 notepad 在任务管理器里再也没回来**，哪怕驱动已经卸载也一样。只能重启系统。

一句话概括： **记录是驱动自己的，链表状态却是系统的。只释放记录，就是把系统的链表"改了一半"然后撒手不管。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/831861eff4a2ba00.webp)

### 2.2 隐藏期间退出进程引发蓝屏

隐藏中的进程如果被杀死（ `taskkill` ），系统偶发蓝屏： `0x19 BAD_POOL_HEADER` 或 `0xC1 SPECIAL_POOL_DETECTED_MEMORY_CORRUPTION` ；即使当场不蓝，也可能表现为后续某个驱动枚举进程时崩溃（链表悬挂，遍历到坏指针）。这是一个"定时炸弹"：炸不炸取决于旧邻居是否先死、池是否复用，开 Verifier 特殊池后命中率极高。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6d6352321ed99bf5.webp)

* * *

## 0x03 环境准备

### 3.1 构建环境与调试环境

**为什么选 Win10 LTSC 2019（build 17763）**：

1.  版本老、偏移稳定：ActiveProcessLinks = 0x2e8、ProcessLock = 0x2d8，公开资料多、好对照；
2.  LTSC 没有功能性大更新，调试过程中不会被系统升级打断；
3.  虚拟机快照方便：蓝屏实验做坏了随时回滚；
4.  老版本内核在 `dt nt!_EPROCESS` 下字段清晰，观察节点形态直观。

使用 Windbg Preview（新版），不是老版 Windbg。Nidhogg 是内核驱动，目标机必须开启 **测试模式** （testsigning）才能加载未微软签名的驱动：

```python
bcdedit /set testsigning on
```

> 踩坑提示：这条命令改的是 BCD 配置，由启动链最前面的 **bootmgr** 读取——所以改完必须 **重启** 才生效；如果 VM 开了 Secure Boot，bootmgr 会拒绝 testsigning 配置，需要在 VM 设置里关闭 Secure Boot（调试专用 VM 建议直接关）。

然后创建驱动服务并启动（驱动必须挂到 SCM 服务下，因为它需要随系统加载/卸载管理生命周期）：

```python
C:\Windows\system32>sc create MyTestDrv type= kernel binPath="C:\Users\admin\Desktop\Nidhogg.sys"
[SC] CreateService 成功

C:\Windows\system32>sc start MyTestDrv

SERVICE_NAME: MyTestDrv
        TYPE               : 1  KERNEL_DRIVER
        STATE              : 4  RUNNING
                (STOPPABLE, NOT_PAUSABLE, IGNORES_SHUTDOWN)
        WIN32_EXIT_CODE    : 0  (0x0)
```

运行客户端 `NidhoggClient.exe` ，看到紫色 ASCII 图案和菜单即就绪：

```python
[Nidhogg :: Main]>
Available handlers:
        anti_analysis
        file
        registry
        memory
        network
        process
        thread
[Nidhogg :: Main]>
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fd2c7ee24a446462.webp)

### 3.2 双机调试配置

目标机（调试 VM，管理员 CMD）：

```python
bcdedit /dbgsettings net hostip:192.168.1.10 port:50000 key:1.2.3.4
bcdedit /debug on
:: 需要抓池损坏时再开 Verifier（会拖慢系统，按需）：
verifier /standard /driver Nidhogg.sys
:: 重启
```

主机（Windbg Preview）：

```python
windbgx -k net:port=50000,key=1.2.3.4        ; 连接目标机
.symfix C:\Symbols                            ; 配置微软符号服务器（自动下载 ntoskrnl.pdb）
.sympath+ D:\Nidhogg-master\x64\Debug         ; 追加驱动私有符号（Nidhogg.pdb 所在目录）
sxe ld Nidhogg                                ; Nidhogg 模块一加载就中断，方便下断点
```

断点策略：驱动模块未加载时用 `bu` （推迟断点）；加载后确认 `lm m Nidhogg*` 显示 `(private pdb symbols)` 即符号就绪。

### 3.3 常用 WinDbg 命令速查

| 命令  | 作用  |
| --- | --- |
| `!process 0 0 <name>` | 按名字枚举进程（内部就是遍历 ActiveProcessLinks 链表） |
| `!process <eprocess> 0` | 按 EPROCESS 地址看进程详情（绕过链表枚举，用来证明"本体还活着"） |
| `dt nt!_EPROCESS <addr> ActiveProcessLinks.` | 看节点字段： `[ Flink - Blink ]` ，左值=Flink(后继)、右值=Blink(前驱) |
| `?? #FIELD_OFFSET(nt!_EPROCESS, ActiveProcessLinks)` | 动态取结构体字段偏移（不背表） |
| `dt nt!_EPROCESS (地址-0x2e8) ImageFileName` | 由节点地址反推邻居进程名（Flink/Blink 值减 0x2e8 即邻居 EPROCESS） |
| `uf Nidhogg!函数名` | 反汇编函数，找锁释放点/ret 地址用于下断 |
| `bu / bp / bl / bc` | 推迟断点 / 立即断点 / 列出 / 清除 |
| `ba w8 <地址>` | 硬件写观察点：监视对某 8 字节的写入 |
| `p / t / gu / g` | 单步 / 步入 / 执行到函数返回 / 放行 |
| `r rax` / `r rdx=值` | 看返回值 / 给寄存器赋值（造异常用） |
| `poi(@rcx)` | 读 rcx 指向的指针值 |
| `eq / ed` | 写 8 字节 / 写 4 字节（指针值必须用 eq，否则 Overflow） |
| `!object <eprocess>` | 看对象引用计数（HandleCount / PointerCount） |
| `!pool <地址>` / `!poolfind hdiN` | 看池块状态（Free=已释放）/ 按驱动 tag 找记录 |
| `!irql` | 查当前 IRQL（0 = PASSIVE_LEVEL） |
| `!error 0xC0000009` | 查 NTSTATUS 错误码含义 |
| `!bugcheck` / `!analyze -v` | 查蓝屏码（0=没蓝屏）/ 蓝屏根因分析 |
| `!verifier` | Verifier 检查项摘要 |
| `dt nt!_OBJECT_HEADER (eprocess-0x30) PointerCount HandleCount` | 直接看对象头里的引用计数字段（`!object` 输出的数字来源） |
| `dl <链表头地址>` | 顺 Flink 链 dump 各节点 |
| `~N s` / `!running -it` | 切到 N 号 CPU 上下文（提示符变成 `N: kd>` ）/ 各 CPU 概览 |
| `vertarget` / `ld Nidhogg` | 目标机版本信息 / 手动加载模块符号 |
| `ed nt!Kd_DEFAULT_MASK f` / `!dbgprint` | 打开全部 DbgPrint 输出 / 打印 DbgPrint 缓冲区（看驱动日志，配合 DbgView） |
| `lm vm Nidhogg` | 模块详细信息：加载基址、符号路径、时间戳、ImageSize（符号是否匹配就看这里） |

### 3.4 两个新手常见疑问

**① 提示符 `2: kd>` 前面的数字是什么意思？**

`2: kd>` 拆成两半：数字 = 当前调试器使用的 **CPU（处理器）编号**； `kd` = Kernel Debugging（内核调试会话）。内核是多核并发跑的，断点落在哪颗核上，调试器就自动把寄存器上下文切到那颗核，提示符的数字跟着变。三种变化来源：断点命中了别的 CPU（最常见）、Ctrl+Break 中断落点不同、手动 `~N s` 切换（ `~` 在内核模式下操作的是处理器，用户态调试时才是线程）。所以 `0: kd>` 变成 `2: kd>` 不用慌，机器不同、命中时机不同，数字本来就随机。

**② 怎么确认驱动符号加载成功？**

```python
2: kd> lm m Nidhogg*
Browse full module list
start             end               module name
fffff806`62520000 fffff806`62542000 Nidhogg   (private pdb symbols)  C:\ProgramData\Dbg\sym\Nidhogg.pdb\401003158D254F6891F0E3554F8DDB811\Nidhogg.pdb
```

括号里是符号状态，对照表：

| 状态  | 含义  |
| --- | --- |
| `(private pdb symbols)` | 完整私有符号已加载—— **我们要的就是这个**，私有函数才能下断点 |
| `(pdb symbols)` | 公有符号已加载（能用，但私有函数/局部变量看不到） |
| `(export symbols)` | 只有导出表，没有 PDB |
| `(deferred)` | 符号延迟加载（用 `ld Nidhogg` 触发） |
| `(no symbols)` | 试过了，没找到 |

行尾路径中间那串 `4010...DDB811` 是 PDB 的 GUID，调试器靠"时间戳 + ImageSize + GUID"把.sys 和.pdb 配对（`.sys` 的 PE 调试目录里记录着同样的 GUID）。 **改代码重新编译后时间戳会变，拿旧 PDB 配新 SYS 就会符号失配**——所以每次重新编译后记得更新 `.sympath+` 指向新 PDB 目录。

* * *

## 0x04 缺陷复现（修复前）

> 前置：使用 **未打补丁的原版源码** 编译出 Nidhogg.sys + Nidhogg.pdb，双机调试已通。原版符号里 **没有** `RestoreHiddenProcessLink` （它是修复方案新增的），可用 `x Nidhogg!*Restore*` 输出为空来确认自己加载的是原版。  
> 本文示例值：notepad B，PID=3110（0xC26），EPROCESS=ffffc78f9a1e3080，节点=ffffc78f9a1e3308；基线 Flink=ffffc78f `9a1e4c58（邻居 csrss.exe）、Blink=ffffc78f` 9a1e3a48（邻居 explorer.exe）。

**基线（阶段 0）**：先确认 notepad 正常在链表上：

```python
0: kd> !process 0 0 notepad.exe
PROCESS ffffc78f9a1e3080
    SessionId: 1  Cid: 0c26    Peb: 00be4000  ParentCid: 0758
    DirBase: 1f2bb002  ObjectTable: ffffa90f8b5c4a80  HandleCount: 210.
    Image: notepad.exe

0: kd> ?? #FIELD_OFFSET(nt!_EPROCESS, ActiveProcessLinks)
unsigned long 0x2e8

0: kd> dt nt!_EPROCESS ffffc78f9a1e3080 ActiveProcessLinks.
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xffffc78f`9a1e4c58 - 0xffffc78f`9a1e3a48 ]
```

**"在链表上 = Flink/Blink 指向别的进程"** 是全文的对照基准。

### 复现一：摘链残留悬挂指针

**验证什么**： `HideProcess` 摘链后，被摘节点的 Flink/Blink 仍指向旧邻居（悬挂指针实锤），而不是指向自己。

**怎么做**：断点停在摘链完成、释放锁之前，看节点形态。

```python
0: kd> bu Nidhogg!ProcessHandler::HideProcess
0: kd> g                        $$ 目标机执行：NidhoggClient.exe process hide 3110
Breakpoint 0 hit
Nidhogg!ProcessHandler::HideProcess+0x0:
fffff803`3a6b1200 48895c2410      mov     qword ptr [rsp+10h],rbx

0: kd> uf Nidhogg!ProcessHandler::HideProcess   $$ 找 call nt!ExReleasePushLockExclusive
fffff803`3a6b1280 e8cb64fdff      call    nt!ExReleasePushLockExclusive (fffff803`3a687650)

0: kd> bp fffff803`3a6b1280       $$ 断在释放锁处（RemoveEntryList 已执行完）
0: kd> g
Breakpoint 3 hit
Nidhogg!ProcessHandler::HideProcess+0x80:
fffff803`3a6b1280 e8cb64fdff      call    nt!ExReleasePushLockExclusive (fffff803`3a687650)

0: kd> dt nt!_EPROCESS ffffc78f9a1e3080 ActiveProcessLinks.   $$ 核心观察点
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xffffc78f`9a1e4c58 - 0xffffc78f`9a1e3a48 ]
```

两个值仍是摘链前的旧邻居地址，与基线一模一样—— **节点被摘了，指针却还指着旧邻居 = 悬挂指针**。（修复后对照：这里会变成两个值都等于节点自己 `ffffc78f9a1e3308` = 自环。）

确认邻居是谁、隐藏生效、本体活着：

```python
0: kd> dt nt!_EPROCESS (0xffffc78f`9a1e4c58-0x2e8) ImageFileName
   +0x450 ImageFileName : [15]  "csrss.exe"
0: kd> dt nt!_EPROCESS (0xffffc78f`9a1e3a48-0x2e8) ImageFileName
   +0x450 ImageFileName : [15]  "explorer.exe"

0: kd> g                        $$ 放行
0: kd> Ctrl+Break
0: kd> !process 0 0 notepad.exe $$ 无输出 = 隐藏生效
0: kd> !process ffffc78f9a1e3080 0   $$ 按地址仍可见 = 本体活着
PROCESS ffffc78f9a1e3080
    SessionId: 1  Cid: 0c26    Peb: 00be4000  ParentCid: 0758
    Image: notepad.exe
```

**通俗解释**：摘链只改了邻居的指针（A 直接连 C），B 手里"我前面是谁、后面是谁"两张纸条原样保留——B 已不在名册上，纸条却还写着别人的名字，这就是悬挂指针。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3d02febeb5cb14ed.webp)

### 复现二：二次摘链引爆池损坏

**验证什么**：B 保持隐藏时被杀掉，内核退出收尾对 B 二次摘链，顺着残留指针把写入打进 **已释放的邻居池内存**。

**提高命中率的关键**：先杀掉 B 残留指针指向的邻居（explorer.exe），让它的 EPROCESS 先释放（注意：如果邻居是 csrss 这类系统关键进程，不要杀，改用两个 notepad 方案）。

```python
0: kd> !process 0 0 explorer.exe
PROCESS ffffc78f9a1e3760
    SessionId: 1  Cid: 04d2    Peb: 00841000  ParentCid: 03ec
    Image: explorer.exe
```

目标机杀掉邻居 explorer（PID 1234）：

```python
:: 杀掉 B 的旧邻居（B.Blink 残留指向它）
taskkill /f /im explorer.exe
SUCCESS: The process "explorer.exe" with PID 1234 has been terminated.
```

确认邻居池块已释放、给将被写入的位置下写观察点：

```python
0: kd> Ctrl+Break
0: kd> !pool ffffc78f9a1e3760                   $$ 邻居 EPROCESS 池块已 Free
Pool page ffffc78f9a1e3760 region is Nonpaged pool
*ffffc78f9a1e3730 size:  f50 previous size:  0a0  (Free)       *Proc
                                                                    ↑ 已释放

0: kd> ba w8 ffffc78f9a1e3a48                   $$ 观察点：旧邻居节点的 Flink 字段（已释放内存）
0: kd> g
```

引爆：杀掉隐藏中的 B：

```python
:: 杀掉隐藏中的 notepad，触发内核退出收尾的二次摘链
taskkill /f /im notepad.exe
SUCCESS: The process "notepad.exe" with PID 3110 has been terminated.
```

预期：观察点命中，写入落在已释放内存上：

```python
Breakpoint 0 hit
nt!PspProcessDelete+0x3f4:
fffff803`2f30a4b4 48894a08        mov     qword ptr [rdx+8],rcx    ← 正往已释放的池地址写！

0: kd> !pool ffffc78f9a1e3a48                   $$ 写入目标是 (Free) 状态的内存
*ffffc78f9a1e3730 size:  f50 previous size:  0a0  (Free)       *Proc
                                                                    ↑ 写已释放内存 = 池损坏实锤
```

开了 Verifier 特殊池时（ `verifier /standard /all` ，注意要 /all 才能抓住内核 Proc 池块，只对 Nidhogg 不够），这一步直接蓝屏，`!analyze -v` 报 `SPECIAL_POOL_DETECTED_MEMORY_CORRUPTION (c1)` 或 `BAD_POOL_HEADER (19)` ，附 "Attempt to write to freed special pool"。（若邻居没死，二次摘链写的是"本来就正确的值"，不炸——这恰恰说明炸弹在、引信在，只差一个时机。）

**通俗解释**：B 被划出名册时手里还攥着两张纸条："我前面是 explorer、后面是 csrss"。后来 explorer 先死了，它的名册页被回收——B 的纸条成了"死人的地址"。等 B 自己死的时候，内核的善后程序不知道 B 早被划过了，又按固定流程划一次，顺手照着纸条去 **改 explorer 那页**——那页纸早回收另作他用了。写坏别人的页面 → 池损坏 → 蓝屏。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2424251852d923ba.webp)

### 复现三：clear hidden 只释放不恢复

**验证什么**：B **还活着** 时执行 `process clear hidden` ：驱动只释放记录、不恢复链表——"记录没了、节点还飘着、进程看不见"三件事同时成立。

```python
0: kd> bc *                                     $$ 清掉旧断点
0: kd> bu Nidhogg!ProcessHandler::ClearProcessList
0: kd> g                                        $$ 放行；目标机重开 notepad → process hide <新pid>
```

目标机执行清理，断在入口：

```python
:: 触发清理（原版代码在这里只删记录、不恢复）
NidhoggClient.exe process clear hidden
Hidden processes cleared

Breakpoint 0 hit
Nidhogg!ProcessHandler::ClearProcessList+0x0:
fffff803`3a6b1500 48895c2410      mov     qword ptr [rsp+10h],rbx
```

跳到函数返回处（ClearList 已执行完），做三连观察：

```python
0: kd> uf Nidhogg!ProcessHandler::ClearProcessList  $$ 找最后一条 ret
fffff803`3a6b1580 c3              ret

0: kd> bp fffff803`3a6b1580
0: kd> g
Breakpoint 1 hit
Nidhogg!ProcessHandler::ClearProcessList+0x80:
fffff803`3a6b1580 c3              ret

0: kd> !poolfind hdiN                            $$ ① 记录已释放（原版只做了这一件事）
Scanning large pool allocation table for tag 0x4e696468 (hdiN)
            ← 空：HiddenProcessEntry 已释放

0: kd> dt nt!_EPROCESS ffffc78f9a1e3080 ActiveProcessLinks.  $$ ② 节点仍游离
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xffffc78f`9a1e4c58 - 0xffffc78f`9a1e3a48 ]

0: kd> !process 0 0 notepad.exe                  $$ ③ 进程永久隐身
            ← 无输出
0: kd> !process ffffc78f9a1e3080 0               $$ 但它本体还活着
PROCESS ffffc78f9a1e3080
    SessionId: 1  Cid: 0c26    Peb: 00be4000  ParentCid: 0758
    Image: notepad.exe
```

**通俗解释**：驱动手里的"备忘纸条"被撕了，但"把 B 划出名册"这个改动没人撤销。纸条没了（`!poolfind` 空）、名册上没 B（`!process` 找不到）、B 人还在（按地址可见）——三件事同时成立 = "只释放、未恢复"的完整复现。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a95dcf433c246666.webp)

### 复现四：卸载驱动残留

**验证什么**：不执行 clear，直接 `sc stop` 卸载（走 `NidhoggUnload → ClearAll → ~ProcessHandler → ClearProcessList(All)` ），同样只释放记录、不恢复；卸载后进程依旧永久隐身。这条路径更致命：驱动退出后，系统里连"知道它被摘过"的实体都没有了。

```python
0: kd> bu Nidhogg!NidhoggUnload
0: kd> g                        $$ 目标机：先 process hide <pid> 重新隐藏 notepad
                                 $$ 再 sc stop nidhogg → 断下
Breakpoint 1 hit
Nidhogg!NidhoggUnload+0x0:
fffff803`3a6b00a0 48895c2410      mov     qword ptr [rsp+10h],rbx

0: kd> k                        $$ 调用栈：卸载 → ClearAll → 析构 → ClearProcessList
 # Child-SP          RetAddr           Call Site
00 fffff80a`8a1e7808 fffff803`2f31a2c0 Nidhogg!NidhoggUnload+0x0
01 fffff80a`8a1e7850 fffff803`2f2e0a80 nt!IopLoadUnloadDriver+0x170
...

0: kd> g                        $$ 卸载完成；目标机 sc query nidhogg 显示 STOPPED
0: kd> Ctrl+Break
0: kd> lm m Nidhogg*            $$ 驱动已不在内存（彻底走了）
Unable to enumerate modules, Win32 error 0n87

0: kd> !process 0 0 notepad.exe $$ 进程依旧隐身 = 卸载残留实锤
            ← 无输出
0: kd> dt nt!_EPROCESS ffffc78f9a1e3080 ActiveProcessLinks.  $$ 节点依旧游离
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xffffc78f`9a1e4c58 - 0xffffc78f`9a1e3a48 ]
```

**通俗解释**：班长（驱动）放学走了，借走的名册页没还——而且班长自己都消失了，全校没人知道这页是谁借的。比 clear 路径更绝望：连"可能补救的人"都没了。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f6b6023a0d0a3208.webp)

### 复现五：unhide 已退出进程写悬空指针

**验证什么**：B 隐藏期间被杀掉后（记录还在， `OriginalEntry` 指向已释放的 EPROCESS 池块），执行 `process unhide <pid>` ：原版 `UnhideProcess` 不查存活，直接对悬空的 `OriginalEntry` 执行 `InsertHeadList` → 向已释放内存写指针。

```python
0: kd> bu Nidhogg!ProcessHandler::UnhideProcess
0: kd> g                        $$ 目标机：sc start nidhogg → 开 notepad
                                 $$ → process hide <pid> → taskkill /f /im notepad.exe
0: kd> Ctrl+Break
0: kd> !pool ffffc78f9a1e3308    $$ OriginalEntry 指向的内存已 Free
Pool page ffffc78f9a1e3308 region is Nonpaged pool
*ffffc78f9a1e3050 size:  f50 previous size:  0a0  (Free)       *Proc
                                                                    ↑ 已释放

0: kd> ba w8 ffffc78f9a1e3308    $$ 观察点：谁写这个已释放地址
0: kd> g                        $$ 目标机执行：NidhoggClient.exe process unhide 3110
Breakpoint 1 hit
Nidhogg!ProcessHandler::UnhideProcess+0x...:
fffff803`3a6b1a00 48890a          mov     qword ptr [rdx],rcx      ← 驱动正往已释放内存写！

0: kd> !pool ffffc78f9a1e3308    $$ 再确认：写目标仍是 (Free)
*ffffc78f9a1e3050 size:  f50 previous size:  0a0  (Free)       *Proc
```

**通俗解释**：B 死了，火化（池释放）了，但驱动抽屉里的纸条还写着"B 的节点在 ffffc78f9a1e3308"。执行 unhide，原版代码看都不看 B 死活，直接按纸条把节点"挂回"名册——挂的动作就是往那个地址写指针，而那里已经是回收站里的空地（甚至放了别人的东西）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8bb899758ac04220.webp)

### 复现六：异常回滚的空指针双故障（加分项）

**验证什么**：原版 `HideProcess` 的 `__except` 回滚把 **栈上的局部拷贝** 当链表节点删（其 `Entry` 字段全 0），一旦摘链抛异常，回滚代码空指针操作 → 异常处理器内二次异常 → 双故障。触发条件苛刻，用调试器人为制造异常即可稳定复现。

```python
0: kd> bu Nidhogg!ProcessHandler::HideProcess
0: kd> g                        $$ 目标机：process hide <pid>（B 需存活）
Breakpoint 0 hit
Nidhogg!ProcessHandler::HideProcess+0x0:

0: kd> uf Nidhogg!ProcessHandler::HideProcess   $$ 找对节点指针解引用的写指令（如 mov [rdx],rcx）
0: kd> bp <该写指令地址>
0: kd> g
Breakpoint 2 hit
Nidhogg!ProcessHandler::HideProcess+0x70:
fffff803`3a6b1270 488b4208        mov     rax,qword ptr [rdx+8]    ← 摘链读写 rdx=节点地址

0: kd> r rdx=0                  $$ 人为把节点地址改成 0，强制触发异常
0: kd> g
```

预期：先命中 `__except` （第一次异常被捕获），随后回滚代码 `RemoveListEntry(&hiddenProcesses, &entry)` 对全 0 的栈拷贝 `Entry` 执行 `RemoveEntryList` → 读 `Flink=0` 后写 `Blink->Flink` （ `Blink=0` ）→ 空指针写 → 异常处理器内二次异常 → 双故障：

```python
0: kd> !analyze -v              $$ 预期：双故障类蓝屏
UNEXPECTED_KERNEL_MODE_TRAP (7f)    ← 或 DOUBLE_FAULT 相关，以实际为准
```

**通俗解释**："摘链万一失败怎么办"的回滚代码，本意是"把刚记的账删掉"，结果删错了对象——拿了一张 **空白的临时便签** （栈上拷贝，字段全 0）当账本页去删，删的动作就是把 0 当指针读、再往 0 地址写。异常处理的"救护车"自己在路上翻了车——这就是双故障。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f8a7bb77c61c4ce.webp)

* * *

## 0x05 根因分析

### 5.1 调用链梳理

```python
【清理列表】NidhoggClient → DeviceIoControl(IOCTL_CLEAR_PROCESSES)
  → IrpHandlers.cpp:86  NidhoggProcessHandler->ClearProcessList(*data)
  → ProcessHandler.cpp:426  ClearList<ProcessList, HiddenProcessEntry>(&this->hiddenProcesses)
  → ListHelper.hpp:167-168  RemoveEntryList(current); FreeVirtualMemory(entry);
                            ↑↑ 只删记录、只释放记录，全程没有碰 entry->OriginalEntry

【卸载驱动】sc stop Nidhogg
  → Nidhogg.cpp:181  ClearAll()
  → Nidhogg.cpp:237-241  delete NidhoggProcessHandler
  → ProcessHandler.cpp:17-21  ~ProcessHandler → ClearProcessList(ProcessType::All)
  → 同上 ClearList(...) → 只释放记录
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0f8f9ec3f8064f4f.webp)

### 5.2 缺陷点一：ClearList 只释放记录

`Nidhogg\ListHelper.hpp` 第 151~174 行：

```c
template<ListType List, ListItemType ListItem>
inline void ClearList(_Inout_ List* list) {
	...
	while (current->Flink != list->Items) {
		current = current->Flink;
		entry = CONTAINING_RECORD(current, ListItem, Entry);
		next = current->Flink;
		RemoveEntryList(current);       // 把记录从驱动自己的链表摘下
		FreeVirtualMemory(entry);       // 释放记录
		current = next;
	}
	...
}
```

被释放的 `HiddenProcessEntry` = `{ Entry, Pid, OriginalEntry }` 。 **`OriginalEntry` （指向被摘节点、也就是"恢复"的唯一线索）跟着记录一起被释放，整条代码路径里没有任何一次对它的恢复**——这就是"只释放未恢复"的确切位置：清理路径触发点是 `ProcessHandler.cpp:426` ，卸载路径触发点是 `Nidhogg.cpp:181 → ProcessHandler.cpp:18` 。

### 5.3 缺陷点二：RemoveProcess 同型缺陷

`ProcessHandler.cpp` 第 394~403 行的 `RemoveProcess(..., Hidden)` 分支同样是"找到记录 → 只删记录"，与缺陷点一是同一个病、两个病灶，只是触发接口不同（一个是清空整个列表，一个是删单条）。当前 IOCTL 层的"取消隐藏"走的是有恢复逻辑的 `UnhideProcess` ，所以这个分支暂时没被真实调用，但它保留了错误语义，属防御面漏洞，必须一起修。

### 5.4 缺陷点三：摘链不隔离，退出时二次摘链

`HideProcess` 摘链后节点 Flink/Blink 仍指向旧邻居（复现一实锤）。而内核在 **进程退出收尾时会无条件对 ActiveProcessLinks 执行一次 `RemoveEntryList`** （老版本在 `PspExitProcess` ，ReactOS 参考实现 2005 年起在 `PspDeleteProcess` ）——内核假设每个节点都还在链表里。于是：

```python
隐藏期间：
  邻居 A <-> 邻居 C          （目标节点 B 被摘除，A、C 互相直连）
  B.Flink = C, B.Blink = A   （B 的旧邻居指针仍然悬挂）

B 退出，内核收尾：
  RemoveEntryList(&B.ActiveProcessLinks)
    Flink = B.Flink（→C）; Blink = B.Blink（→A）
    Blink->Flink = Flink  →  写 A.Flink（A 活着：写成本来正确的值，侥幸无害；
                                           A 已死：写进已释放/复用的池 → 池损坏）
    Flink->Blink = Blink  →  写 C.Blink（同理）
```

**链表悬挂（B 持有一对失效指针）+ 内核二次摘链 = 定时炸弹**：旧邻居死得越早、池复用越频繁，炸得越快（复现二就是亲手点的引信）。

### 5.5 缺陷点四：异常回滚误用栈拷贝

`ProcessHandler.cpp` 第 127~130 行：

```c
__except (EXCEPTION_EXECUTE_HANDLER) {
	status = GetExceptionCode();
	RemoveListEntry(&hiddenProcesses, &entry);   // entry 是栈上的局部拷贝！
}
```

`entry` 是栈上局部变量， `AddHiddenProcess` 在堆上另存了一份正式记录。回滚时对栈拷贝执行 `RemoveEntryList(&entry.Entry)` ，而 `entry.Entry` 是全 0：读 `Flink=0` 后写 `Blink->Flink` （ `Blink=0` ）→ 空指针写。更糟的是这段代码本身运行在异常处理器里，再来一次异常就是双故障（复现六）。

### 5.6 池损坏机理推导

把缺陷点三的链条配上"池内存生命周期"再捋一遍（时间轴）：

1.  **T0 隐藏**：B 摘链，A↔C 直连，B 残留旧指针（悬空引信已装上）；
2.  **T1 邻居先死**：C 退出 → C 的 EPROCESS 池块被释放，还可能被复用给别的对象。B.Flink 指向的地址数值不变，但"主人"已经换了；
3.  **T2 B 也死**：内核收尾无条件二次摘链，照 B 的残留指针写 A.Flink、C.Blink：
    -   写已释放未复用的内存 → Verifier 立刻抓现行（write-to-freed-pool）；
    -   写已复用的内存 → 悄悄改坏别的对象（如某个 `_FILE_OBJECT` ），崩溃延迟到很久以后，更难查。

一句话： **地址还是那个地址，但地址上的"主人"已经换了。** 这就是悬挂指针的确切含义。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6318e066f43330d4.webp)

* * *

## 0x06 修复方案

### 6.1 修复策略：先恢复、再释放

核心一句话： **把"撕纸条"改成"先把人挂回名册，再撕纸条"，并且撕之前要验明正身。** 拆成四条：

1.  **先恢复、再释放**：所有要删记录的场合（clear、卸载、unhide），都先把节点挂回系统链表，然后才释放记录；
2.  **撕纸条前验明正身（防 PID 复用）**：用 `PsLookupProcessByProcessId(PID)` 查一下——查无此人（进程已退出）→ 节点随 EPROCESS 一起没了，直接撕纸条；查到了 → 再核对纸条上的节点地址与当前进程的 ActiveProcessLinks 地址是否一致，不一致说明 PID 被复用， **绝不碰新进程**，只撕纸条。这个"查"还顺带拿了一个引用，保证挂回过程中这块内存不会被内核释放；
3.  **摘链即自环（隔离）**：摘链的瞬间把 B 的两个指针掰回来指向 B 自己。内核以后对 B 二次摘链时读到的都是 B 自己、写也写在 B 自己身上——邻居死活从此与 B 无关，池损坏的根被拔掉；自环同时是"还没恢复"的标记牌，恢复函数据此判断要不要挂，已挂回的不再是自环，天然防重复插入；
4.  **挂回照旧上锁**：挂回动作依然在 ProcessLock 独占保护下做，与摘链同一把锁；锁序固定（先目标进程的锁、再 System 锚点的锁），防死锁。

### 6.2 摘链即自环（隔离）

`HideProcess` 的摘链处（ `ProcessHandler.cpp:124-133` ），修复前：

```c
	__try {
		RemoveEntryList(processListEntry);
	}
	__except (EXCEPTION_EXECUTE_HANDLER) {
		status = GetExceptionCode();
		RemoveListEntry(&hiddenProcesses, &entry);   // BUG: 栈拷贝，Entry 全 0
	}
	ExReleasePushLockExclusive(listLock);
	ObDereferenceObject(targetProcess);
	return status;
```

修复后：

```c
	__try {
		RemoveEntryList(processListEntry);

		// 修复：把被摘除的节点"隔离"成自环（Flink == Blink == 自身）。
		// 1) 该进程随后退出时，内核收尾路径会无条件再次 RemoveEntryList 这个
		//    节点；自环节点让二次摘链的全部写入都落在节点自身，不再触碰旧邻居，
		//    彻底消除"隐藏进程退出 → 写坏已释放邻居 EPROCESS → 池损坏"。
		// 2) 自环同时是"尚未恢复"的显式状态标记，供恢复函数防重复插入。
		processListEntry->Flink = processListEntry->Blink = processListEntry;
	}
	__except (EXCEPTION_EXECUTE_HANDLER) {
		status = GetExceptionCode();

		// 修复：原代码回滚的是栈上局部拷贝（Entry 字段全 0，RemoveListEntry 会
		// 空指针解引用，属于异常处理器内二次崩溃点）。改为按 PID 找到堆上的
		// 真实记录再删除。
		auto rollbackFinder = [](const HiddenProcessEntry* item, ULONG searchable) {
			return item->Pid == searchable;
		};
		HiddenProcessEntry* heapEntry =
			FindListEntry<ProcessList, HiddenProcessEntry, ULONG>(
				this->hiddenProcesses, pid, rollbackFinder);

		if (heapEntry)
			RemoveListEntry<ProcessList, HiddenProcessEntry>(&hiddenProcesses, heapEntry);
	}
	ExReleasePushLockExclusive(listLock);
	ObDereferenceObject(targetProcess);
	return status;
```

### 6.3 新增 RestoreHiddenProcessLink

恢复的核心函数（"先恢复"），在 `ProcessHandler.h` 声明、 `ProcessHandler.cpp` 实现：

```c
_IRQL_requires_max_(APC_LEVEL)
NTSTATUS ProcessHandler::RestoreHiddenProcessLink(_In_ HiddenProcessEntry* entry) {
	PEPROCESS targetProcess = nullptr;
	PEPROCESS systemProcess = nullptr;
	NTSTATUS status = STATUS_SUCCESS;

	if (!entry || !entry->OriginalEntry)
		return STATUS_INVALID_PARAMETER;

	ULONG activeProcessLinkListOffset = GetActiveProcessLinksOffset();
	ULONG lockOffset = GetProcessLockOffset();

	if (activeProcessLinkListOffset == 0 || lockOffset == 0)
		return STATUS_UNSUCCESSFUL;

	// 1) 防 PID 复用 + 存活检查：拿到带引用的目标 EPROCESS。
	//    进程已退出 => 返回 STATUS_INVALID_CID / STATUS_INVALID_PARAMETER，
	//    被摘节点已随 EPROCESS 一起消亡，调用方只需释放记录，无需恢复。
	status = PsLookupProcessByProcessId(ULongToHandle(entry->Pid), &targetProcess);
	if (!NT_SUCCESS(status))
		return status;

	PLIST_ENTRY processListEntry = reinterpret_cast<PLIST_ENTRY>(
		reinterpret_cast<ULONG_PTR>(targetProcess) + activeProcessLinkListOffset);

	// 2) 悬空记录校验：记录的指针必须仍然指向"当前这个"进程的链表节点。
	//    （PID 若被复用，PsLookup 返回的是新 EPROCESS，两者地址必然不同。）
	if (entry->OriginalEntry != processListEntry) {
		ObDereferenceObject(targetProcess);
		return STATUS_INVALID_ADDRESS;
	}

	// 3) 恢复锚点：System 进程的 ActiveProcessLinks（与原 UnhideProcess 一致，
	//    挂回位置只影响枚举顺序，不影响正确性）。
	status = PsLookupProcessByProcessId(ULongToHandle(SYSTEM_PROCESS_PID), &systemProcess);
	if (!NT_SUCCESS(status)) {
		ObDereferenceObject(targetProcess);
		return status;
	}

	PLIST_ENTRY systemListEntry = reinterpret_cast<PLIST_ENTRY>(
		reinterpret_cast<ULONG_PTR>(systemProcess) + activeProcessLinkListOffset);

	PEX_PUSH_LOCK listLock = reinterpret_cast<PEX_PUSH_LOCK>(
		reinterpret_cast<ULONG_PTR>(targetProcess) + lockOffset);
	PEX_PUSH_LOCK systemListLock = reinterpret_cast<PEX_PUSH_LOCK>(
		reinterpret_cast<ULONG_PTR>(systemProcess) + lockOffset);

	// 4) 固定锁序：先目标进程 ProcessLock（防止并发摘链/退出收尾），
	//    再 System 进程 ProcessLock（保护头部插入点）。所有代码都按此顺序获取，
	//    不存在相反顺序，因此无 ABBA 死锁。
	ExAcquirePushLockExclusive(listLock);
	ExAcquirePushLockExclusive(systemListLock);

	__try {
		// 节点被 HideProcess 隔离成自环。只有自环状态才重挂：
		// 若已被其他路径恢复过则跳过，防止同一节点被插入链表两次。
		if (processListEntry->Flink == processListEntry &&
			processListEntry->Blink == processListEntry) {
			InsertHeadList(systemListEntry, processListEntry);
		}
	}
	__except (EXCEPTION_EXECUTE_HANDLER) {
		status = GetExceptionCode();
	}
	ExReleasePushLockExclusive(systemListLock);
	ExReleasePushLockExclusive(listLock);
	ObDereferenceObject(systemProcess);
	ObDereferenceObject(targetProcess);
	return status;
}
```

### 6.4 清理与卸载路径改造

```c
// 判断恢复失败后，记录是否可以安全释放：
// 只有"进程已消失 / 记录已失效"才允许释放；进程仍存活则保留记录以便重试。
static bool CanReleaseRecordAfterRestore(_In_ NTSTATUS status) {
	return NT_SUCCESS(status) ||
		status == STATUS_INVALID_CID ||       // PsLookup: PID 不存在（Vista+）
		status == STATUS_INVALID_PARAMETER || // 记录损坏 / 旧系统 PID 不存在
		status == STATUS_INVALID_ADDRESS;     // 记录指向的 EPROCESS 已不是当前进程
}

_IRQL_requires_max_(APC_LEVEL)
void ProcessHandler::RestoreAndClearHiddenProcesses() {
	while (true) {
		HiddenProcessEntry* entry = nullptr;

		{
			// 只在"取记录"时持有列表锁。恢复逻辑要获取进程 ProcessLock，
			// 若与 HideProcess 的锁序（ProcessLock → hiddenProcesses.Lock）叠加
			// 会构成 ABBA 死锁风险，所以摘出记录后立刻放锁再恢复。
			AutoLock locker(hiddenProcesses.Lock);

			if (hiddenProcesses.Count == 0 || !hiddenProcesses.Items ||
				hiddenProcesses.Items->Flink == hiddenProcesses.Items)
				break;
			entry = CONTAINING_RECORD(hiddenProcesses.Items->Flink,
				HiddenProcessEntry, Entry);
			RemoveEntryList(&entry->Entry);
			InitializeListHead(&entry->Entry);
			hiddenProcesses.Count--;
		}

		// 进程还活着就恢复链表；已经退出则跳过（节点随 EPROCESS 消亡）。
		NTSTATUS status = RestoreHiddenProcessLink(entry);

		if (!CanReleaseRecordAfterRestore(status))
			NidhoggLogger.Warning(DRIVER_PREFIX
				"Process %d is still alive but restoring its links failed: (0x%08X)\n",
				entry->Pid, status);
		FreeVirtualMemory(entry);
	}
}
```

`ClearProcessList` （修复前见 5.1 调用链）：

```c
_IRQL_requires_max_(APC_LEVEL)
void ProcessHandler::ClearProcessList(_In_ ProcessType type) {
	switch (type) {
	case ProcessType::Protected:
		ClearList<ProcessList, ProtectedProcessEntry>(&this->protectedProcesses);
		break;
	case ProcessType::Hidden:
		// 修复：先恢复、再释放。旧代码直接 ClearList，只释放了记录，
		// 被摘除的 ActiveProcessLinks 永远回不了链表。
		RestoreAndClearHiddenProcesses();
		ClearList<ProcessList, HiddenProcessEntry>(&this->hiddenProcesses);
		break;
	case ProcessType::All:
		ClearList<ProcessList, ProtectedProcessEntry>(&this->protectedProcesses);
		RestoreAndClearHiddenProcesses();
		ClearList<ProcessList, HiddenProcessEntry>(&this->hiddenProcesses);
		break;
	}
}
```

> 卸载路径无需再改： `~ProcessHandler()` （ `ProcessHandler.cpp:17-21` ）本来就调用 `ClearProcessList(ProcessType::All)` 且运行在 PASSIVE_LEVEL，修复后自动获得"先恢复、再释放"行为。

### 6.5 UnhideProcess 复用恢复逻辑

修复前（ `ProcessHandler.cpp:147-187` ）要点：不做存活检查，直接对 `entryToRestore->OriginalEntry` 调 `InsertHeadList` ——若隐藏进程已退出， `OriginalEntry` 就是指向已释放 EPROCESS 的悬空指针，一次 `InsertHeadList` （两次写）直接写坏池内存（复现五的实锤）。

修复后：

```c
_IRQL_requires_max_(APC_LEVEL)
NTSTATUS ProcessHandler::UnhideProcess(_In_ ULONG pid) {
	NTSTATUS status = STATUS_SUCCESS;
	HiddenProcessEntry* entryToRestore = nullptr;
	auto finder = [](const HiddenProcessEntry* item, ULONG searchable) {
		return item->Pid == searchable;
	};

	if (!IsValidPid(pid))
		return STATUS_INVALID_PARAMETER;
	entryToRestore = FindListEntry<ProcessList, HiddenProcessEntry, ULONG>(
		this->hiddenProcesses, pid, finder);

	if (!entryToRestore)
		return STATUS_NOT_FOUND;

	// 修复：先恢复、再释放。存活检查、防 PID 复用、悬空记录校验
	// 全部收敛到 RestoreHiddenProcessLink 中。
	status = RestoreHiddenProcessLink(entryToRestore);

	// 恢复成功，或进程已消失/记录已失效时，释放记录；
	// 进程仍存活但恢复失败时保留记录，等待下一次清理重试。
	if (CanReleaseRecordAfterRestore(status))
		RemoveListEntry<ProcessList, HiddenProcessEntry>(&hiddenProcesses, entryToRestore);

	return status;
}
```

`RemoveProcess` 的 Hidden 分支（修复前见 5.3 节）同样改为"先恢复、再释放"：

```c
	case ProcessType::Hidden: {
		auto finder = [](_In_ const HiddenProcessEntry* item, _In_ ULONG pid) {
			return item->Pid == pid;
		};
		HiddenProcessEntry* entry = FindListEntry<ProcessList, HiddenProcessEntry, ULONG>(
			hiddenProcesses, pid, finder);

		if (!entry)
			return false;

		// 修复：先恢复、再释放。旧代码只删记录，被摘除的进程会永久消失。
		NTSTATUS restoreStatus = RestoreHiddenProcessLink(entry);

		if (!CanReleaseRecordAfterRestore(restoreStatus))
			return false;   // 进程仍存活但恢复失败：保留记录，等待重试

		return RemoveListEntry<ProcessList, HiddenProcessEntry>(&hiddenProcesses, entry);
	}
```

### 6.6 异常回滚修正

见 6.2 节修复后代码：回滚改为按 PID 用 `FindListEntry` 找到 **堆上** 的真实记录再删，不再碰栈拷贝。

### 6.7 修改前后代码对比（一览）

| 位置  | 修复前 | 修复后 |
| --- | --- | --- |
| `HideProcess` 摘链（ProcessHandler.cpp:124-130） | 摘链后节点残留旧邻居指针 | 摘链后立即自环 `Flink=Blink=自身` |
| `HideProcess` 异常回滚（127-130） | 对栈拷贝 `&entry` 调 RemoveListEntry（空指针双故障） | 按 PID 找堆上记录再删 |
| `ClearProcessList(Hidden)` （426） | 直接 `ClearList` ，只释放记录 | 先 `RestoreAndClearHiddenProcesses()` 再 `ClearList` |
| `RemoveProcess(Hidden)` （394-403） | 只删记录 | 先 `RestoreHiddenProcessLink` 再删 |
| `UnhideProcess` （147-187） | 不查存活直接 `InsertHeadList(OriginalEntry)` | 复用 `RestoreHiddenProcessLink` （PsLookup + 地址比对 + 自环检查） |
| 恢复函数 | 无（ `x Nidhogg!*Restore*` 为空） | 新增 `RestoreHiddenProcessLink` |

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dd22c8d9f48be0e3.webp)

* * *

## 0x07 稳定性分析

### 7.1 多核环境下的三个安全不变式

多核下安全，靠三个不变式：

1.  **所有对节点/链表的写都在独占 PushLock 保护下**。 `HideProcess` 与新的 `RestoreHiddenProcessLink` 都持目标进程自己的 `ProcessLock` （独占获取）。独占 PushLock 提供跨 CPU 的互斥 + acquire/release 内存序，同一节点的"摘链/自环/重挂"不可能在两个 CPU 上交错；
2.  **持有引用才摸内存**。 `PsLookupProcessByProcessId` 返回带引用的 EPROCESS，引用未释放时内核不会完成对象删除（进程对象删除需引用计数归零，摘链就发生在那条路径上）。所以"恢复"与"内核摘链/释放 EPROCESS"天然串行；
3.  **摘链即自环**。即使内核在退出收尾对已摘节点二次 `RemoveEntryList` ，自环节点的两次写入都落在节点自身，不读不写任何共享内存，多核下也无从产生数据竞争。

### 7.2 锁与锁序、IRQL 要求

-   **需要加锁**，且用与内核/既有代码一致的锁：目标 EPROCESS 的 `ProcessLock` 独占 PushLock；
-   **锁序固定**：目标进程 ProcessLock → System 进程 ProcessLock，所有路径一致，无 ABBA 死锁；恢复函数调用期间 **不持有** `hiddenProcesses.Lock` （摘出记录后立即放锁），避免与 `HideProcess` 的锁序（ProcessLock → 列表锁）叠加成环；
-   **不需要提升 IRQL**： `PsLookupProcessByProcessId` 要求 IRQL ≤ APC_LEVEL（含可分页代码）， `ExAcquirePushLockExclusive` 独占获取同样 ≤ APC_LEVEL；EPROCESS 池内存与锁都在非分页区，无换页风险；清理/卸载路径本就运行在 PASSIVE_LEVEL，贸然提升 IRQL 反而让 `PsLookup` 非法；
-   **加固建议**：WDK 文档要求 `ExAcquirePushLockExclusive` 前先 `KeEnterCriticalRegion()` 、释放后 `KeLeaveCriticalRegion()` ，防止持锁期间被内核 APC 重新获取同一把 PushLock 自死锁。原代码全部省略了这对调用，建议统一补上。

### 7.3 进程退出竞态与安全失败路径

| 时机  | 结果  | 处理  |
| --- | --- | --- |
| 进程已完全退出（对象已删除） | `PsLookup` 失败，Vista+ 返回 `STATUS_INVALID_CID` （0xC0000009） | 直接跳过恢复，仅释放记录——被摘节点已随 EPROCESS 一起释放，无需也无法恢复 |
| 进程正在退出，但对象还在 | `PsLookup` 成功 | 我们持引用 + 持目标 ProcessLock，与内核退出收尾串行化；自环节点保证内核随后的二次摘链只写节点自身。挂回是安全的：内核稍后会自己把它正常摘掉 |
| PID 已被复用 | `PsLookup` 成功但返回新 EPROCESS | `OriginalEntry != 新进程的 ActiveProcessLinks` → 返回 `STATUS_INVALID_ADDRESS` （0xC0000141），绝不碰新进程，只释放记录 |
| 恢复过程中插入失败（异常） | `__try/__except` 捕获 | 返回异常码；进程仍存活 → 保留记录等待重试；卸载路径则记录日志后释放（驱动即将消失，无重试可能，尽力而为） |

**进一步加固（可选）**：把 `RestoreHiddenProcessLink` 挂到已有的 `OnProcessCreationExit` （ `PsSetCreateProcessNotifyRoutine` 的退出回调， `ProcessHandler.cpp:67-74` ，目前只处理模块恢复）： `create == FALSE` 时若 PID 在 `hiddenProcesses` 中，立刻恢复链表。这样"隐藏期间进程退出"的窗口会在对象删除前被主动闭合。注意回调里同样要 `PsLookup` （此刻进程对象仍在）并遵守同一锁协议。

### 7.4 残余风险与加固方向（诚实交代）

1.  **记录本身的并发生命周期**： `unhide <pid>` 与 `clear hidden` 并发时，两个线程可能同时拿着同一 `HiddenProcessEntry*` （ `FindListEntry` 返回后列表锁已释放），一方先释放记录，另一方便持悬空记录指针。这是 **修复前就存在** 的记录级 UAF（与本缺陷独立），根治需为记录引入引用计数/删除标记，或统一锁序（列表锁 → ProcessLock）后在全程持列表锁（配合非递归的内部删除操作）；
2.  **锁粒度假设**：挂回锚点（System 节点之后）沿用了原 `UnhideProcess` 的实现；更贴近内核的做法是持目标进程锁后 `InsertHeadList(&PsActiveProcessHead, node)` （ `PsActiveProcessHead` 为 ntoskrnl 导出符号，可免去对 System 的第二次查询）。挂回位置不影响正确性，只影响枚举顺序；
3.  **旧版本驱动的遗留状态**：若系统在旧版驱动下已产生"卸载残留"，重新加载修复后的驱动 **无法找回** 这些进程——旧记录已随旧实例释放，没有任何线索。修复的意义在于"不再制造新的残留"，存量残留仍只能重启恢复。

* * *

## 0x08 修复后验证

> 前置：按 0x06 改好代码，重新编译出 Nidhogg.sys + Nidhogg.pdb，替换目标机上的文件。断点符号多了 `RestoreHiddenProcessLink` （修复新增）。

各验证项在原版/修复版驱动下的可跑性，先看清边界再动手：

| 验证项 | 原版驱动 | 修复版驱动 |
| --- | --- | --- |
| 验证一（摘链形态） | 能跑，但看到的是残留旧邻居指针（即 0x04 复现一） | 自环（本文预期） |
| 验证二（隐藏中退出） | 大概率蓝屏（这本身就是 0x04 复现二） | 不炸（本文预期） |
| 验证三~六（恢复相关） | 无法跑： `RestoreHiddenProcessLink` 符号不存在， `bu` 断点永不命中（ `x Nidhogg!*Restore*` 为空） | 主体实验 |
| 验证七（压测） | 蓝屏  | 通过  |

### 验证一：摘链即自环

**验证什么**：摘链后节点 `Flink == Blink == 节点自身` （自环），而不是残留旧邻居指针。

```python
0: kd> bu Nidhogg!ProcessHandler::HideProcess
0: kd> g                        $$ 目标机：NidhoggClient.exe process hide 3110
Breakpoint 0 hit
Nidhogg!ProcessHandler::HideProcess+0x0:

0: kd> uf Nidhogg!ProcessHandler::HideProcess   $$ 找 call nt!ExReleasePushLockExclusive
fffff803`3a6b1280 e8cb64fdff      call    nt!ExReleasePushLockExclusive (fffff803`3a687650)

0: kd> bp fffff803`3a6b1280       $$ 断在释放锁处（摘链+自环已执行完）
0: kd> g
Breakpoint 3 hit
Nidhogg!ProcessHandler::HideProcess+0x80:

0: kd> dt nt!_EPROCESS ffffc78f9a1e3080 ActiveProcessLinks.   $$ 预期：两个值都 = 节点自身
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xffffc78f`9a1e3308 - 0xffffc78f`9a1e3308 ]
```

两个值都等于 `ffffc78f9a1e3308` = 节点自己 = EPROCESS+0x2e8 → **自环成立**。（修复前对照：这里显示 `[ 0xffffc78f` 9a1e4c58 - 0xffffc78f `9a1e3a48 ]` 旧邻居值。）

再确认隐藏生效、本体活着：

```python
0: kd> g                        $$ 放行
0: kd> Ctrl+Break
0: kd> !process 0 0 notepad.exe $$ 无输出 = 隐藏生效
0: kd> !process ffffc78f9a1e3080 0   $$ 本体还活着
PROCESS ffffc78f9a1e3080
    SessionId: 1  Cid: 0c26    Peb: 00be4000  ParentCid: 0758
    Image: notepad.exe
```

### 验证二：隐藏中退出不再损坏池

**验证什么**：隐藏中的 notepad 被杀掉，内核二次摘链的 **所有写入只落在节点自己身上**，系统不蓝屏、池正常回收。

```python
0: kd> ba w8 ffffc78f9a1e3308    $$ 写观察点：监视对节点 8 字节的写入
0: kd> g                         $$ 目标机：taskkill /f /im notepad.exe
                                 $$ SUCCESS: The process "notepad.exe" with PID 3110 has been terminated.
Breakpoint 0 hit
nt!PspProcessDelete+0x3f4:       ← 实际函数随版本而异
fffff803`2f30a4b4 48894a08        mov     qword ptr [rdx+8],rcx    ← rdx = ffffc78f9a1e3308，写的是节点自己的 Blink

0: kd> g                         $$ 放行，让退出流程走完
0: kd> Ctrl+Break
0: kd> !bugcheck                 $$ 蓝屏码应为 0
Bugcheck code 00000000

0: kd> !pool ffffc78f9a1e3080    $$ EPROCESS 池块正常回收
Pool page ffffc78f9a1e3080 region is Nonpaged pool
*ffffc78f9a1e3050 size:  f50 previous size:  0a0  (Free)       *Proc
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/153aeae8edafb1a3.webp)

（修复前对照：观察点会命中在 **旧邻居** 的已释放地址上，或直接 0x19/0xC1 蓝屏。）

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fab4ca80b1a9c77f.webp)

### 验证三：clear hidden 先恢复再释放

**验证什么**：notepad 存活时执行 `process clear hidden` ，驱动先挂回节点、再释放记录；`!process 0 0` 重新可见；顺带观察 PsLookup 的引用计数变化。

```python
0: kd> bc *
0: kd> bu Nidhogg!ProcessHandler::RestoreHiddenProcessLink
0: kd> g                        $$ 目标机：重开 notepad → process hide <pid> → process clear hidden
Breakpoint 0 hit
Nidhogg!ProcessHandler::RestoreHiddenProcessLink+0x0:

0: kd> !object ffffc78f9a1e3080 $$ PsLookup 之前的引用计数
Object: ffffc78f9a1e3080  Type: (ffffc78f8f2b6c40) Process
    ObjectHeader: ffffc78f9a1e3050 (new version)
    HandleCount: 2  PointerCount: 215          ← PsLookup 前

0: kd> p                        $$ 单步越过 call nt!PsLookupProcessByProcessId
0: kd> !object ffffc78f9a1e3080 $$ PointerCount +1 = 驱动持有了引用
Object: ffffc78f9a1e3080  Type: (ffffc78f8f2b6c40) Process
    ObjectHeader: ffffc78f9a1e3050 (new version)
    HandleCount: 2  PointerCount: 216          ← +1
```

跳到 InsertHeadList 之后看节点挂回：

```python
0: kd> uf Nidhogg!ProcessHandler::RestoreHiddenProcessLink  $$ 找第一个 call ExReleasePushLockExclusive
0: kd> bp <该地址>              $$ 断在 InsertHeadList 之后
0: kd> g
Breakpoint 1 hit
Nidhogg!ProcessHandler::RestoreHiddenProcessLink+0x15a:

0: kd> dt nt!_EPROCESS ffffc78f9a1e3080 ActiveProcessLinks.  $$ 不再是自环 = 已挂回
   +0x2e8 ActiveProcessLinks : _LIST_ENTRY [ 0xffffc78f`9a1e4c58 - 0xffffc78f`9a1e3a00 ]
```

左值 Flink = System 之后的那个进程，右值 Blink = System 的节点地址（ `0xffffc78f9a1e3a00` ，减 0x2e8 可 `dt ... ImageFileName` 确认是 System）→ **已挂回链表**。

最后确认记录释放、进程可见：

```python
0: kd> g                        $$ 放行
0: kd> Ctrl+Break
0: kd> !poolfind hdiN           $$ 记录已全部释放（应为空）
Scanning large pool allocation table for tag 0x4e696468 (hdiN)
            ← 空

0: kd> !process 0 0 notepad.exe $$ 重新可见 = 恢复成功
PROCESS ffffc78f9a1e3080
    SessionId: 1  Cid: 0c26    Peb: 00be4000  ParentCid: 0758
    Image: notepad.exe
```

### 验证四：卸载路径无残留

**验证什么**： `sc stop` 卸载同样走"先恢复、再释放"，卸载后进程不残留；用调用栈证明恢复动作发生在卸载路径上。

```python
0: kd> g                        $$ 目标机：先 process hide <pid> 重新隐藏 notepad
                                 $$ 再 sc stop nidhogg → 断下
Breakpoint 0 hit
Nidhogg!ProcessHandler::RestoreHiddenProcessLink+0x0:

0: kd> k                        $$ 调用栈：卸载 → 析构 → 清理 → 恢复
 # Child-SP          RetAddr           Call Site
00 fffff80a`8a1e7808 fffff803`3a6b13c2 Nidhogg!ProcessHandler::RestoreHiddenProcessLink
01 fffff80a`8a1e7810 fffff803`3a6b0f20 Nidhogg!ProcessHandler::RestoreAndClearHiddenProcesses+0x52
02 fffff80a`8a1e7850 fffff803`3a6b0a80 Nidhogg!ProcessHandler::ClearProcessList+0x70
03 fffff80a`8a1e7890 fffff803`3a6b04e0 Nidhogg!ProcessHandler::~ProcessHandler+0x30
04 fffff80a`8a1e78c0 fffff803`3a6b0100 Nidhogg!ClearAll+0x70
05 fffff80a`8a1e78f0 fffff803`3a6b00c0 Nidhogg!NidhoggUnload+0x60     ← 卸载入口

0: kd> g                        $$ 卸载完成；目标机 sc query nidhogg 显示 STOPPED
0: kd> Ctrl+Break
0: kd> !process 0 0 notepad.exe $$ 重新可见 = 卸载无残留
PROCESS ffffc78f9a1e3080
    SessionId: 1  Cid: 0c26    Peb: 00be4000  ParentCid: 0758
    Image: notepad.exe
```

### 验证五：已退出进程安全跳过

**验证什么**：隐藏中的进程先被杀掉，再 `clear hidden` ：恢复函数在 PsLookup 处失败，跳过恢复、只释放记录，返回 `STATUS_INVALID_CID` ，全程无异常无蓝屏。

```python
0: kd> bu Nidhogg!ProcessHandler::RestoreHiddenProcessLink
0: kd> g                        $$ 目标机：sc start nidhogg → process hide <pid>
                                 $$ → taskkill /f /im notepad.exe → process clear hidden → 断下
Breakpoint 0 hit
Nidhogg!ProcessHandler::RestoreHiddenProcessLink+0x0:

0: kd> p                        $$ 单步越过 call nt!PsLookupProcessByProcessId
0: kd> r rax                    $$ 预期 c0000009 = 查无此人
rax=00000000c0000009

0: kd> !error 0xC0000009        $$ 查错误码含义
Error code: (NTSTATUS) 0xc0000009 (3221225481) - {Client ID Invalid}
The specified client ID is not valid.
                                    ← STATUS_INVALID_CID：进程已不存在

0: kd> g                        $$ 放行，函数安全返回、记录被释放
0: kd> Ctrl+Break
0: kd> !bugcheck                $$ 蓝屏码应为 0
Bugcheck code 00000000
```

### 验证六：PID 复用防护

**验证什么**：记录的 PID 已对应到另一个新进程时（等价 PID 复用），恢复函数因地址比对失败返回 `STATUS_INVALID_ADDRESS` ，绝不碰新进程，只删旧记录。真实 PID 复用难稳定复现，用 **等价模拟**：把旧记录里的 `Pid` 改成另一个存活进程（explorer）的 PID。

```python
0: kd> g                        $$ 目标机：process hide <pid> 先隐藏 notepad
0: kd> bp Nidhogg!ProcessHandler::RestoreHiddenProcessLink
0: kd> g                        $$ 目标机准备执行 process clear hidden（会先断下）
Breakpoint 0 hit
Nidhogg!ProcessHandler::RestoreHiddenProcessLink+0x0:

0: kd> !poolfind hdiN           $$ 按驱动 tag 找记录池块
Scanning large pool allocation table for tag 0x4e696468 (hdiN)
ffffc78f9a1e9000 : tag hdiN, size  0x28, Nonpaged pool          ← 记录块

0: kd> dd ffffc78f9a1e9000+0x10 L1   $$ 看 +0x10 的 Pid 字段（确认是 notepad 的记录）
ffffc78f`9a1e9010  00000c26                                   ← 0xC26 = 3110 ✓

0: kd> ed ffffc78f9a1e9000+0x10 4d2  $$ 把 Pid 改成 explorer 的 PID（0x4D2=1234），模拟 PID 复用

0: kd> gu                       $$ 一直执行到当前函数返回
0: kd> r rax                    $$ 预期 c0000141 = 地址比对失败
rax=00000000c0000141

0: kd> !error 0xC0000141        $$ 查错误码含义
Error code: (NTSTATUS) 0xc0000141 (3221225793) - {Invalid Address}
The specified address is invalid.
                                    ← STATUS_INVALID_ADDRESS：记录已失效，不碰新进程

0: kd> !process 0 0 explorer.exe $$ explorer 正常在列，节点未被改动
0: kd> !poolfind hdiN           $$ 旧记录已释放（应为空）
0: kd> g                        $$ 放行，系统无蓝屏
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e98522d134c47ae2.webp)

### 验证七：Verifier 压测

**验证什么**：开 Driver Verifier（含特殊池）后反复 hide / kill / clear / unload 循环，长时间无蓝屏、无池损坏报告。特殊池会把释放后的内存填毒、每次分配放页边界—— **任何一次写已释放内存都会被立刻抓住**，修复前这种环境下"隐藏中杀进程"几乎必现蓝屏。

```python
:: 目标机开启 Verifier 并重启
verifier /standard /driver Nidhogg.sys
verifier /query
shutdown /r /t 0

:: 重启后重新连接，跑循环压测（约 20 轮）
:loop
start /b notepad.exe
timeout /t 2 >nul
NidhoggClient.exe process hide <pid>      :: <pid> 换成实际 PID
taskkill /f /im notepad.exe >nul          :: 触发内核二次摘链，考验自环
NidhoggClient.exe process clear hidden    :: 触发安全跳过路径
sc stop nidhogg && sc start nidhogg       :: 触发卸载路径的恢复逻辑
timeout /t 1 >nul
goto loop
```

压测后检查：

```python
0: kd> Ctrl+Break
0: kd> !bugcheck                $$ 全程无蓝屏
Bugcheck code 00000000
0: kd> !verifier                $$ 各项检查启用中
   Verifier Flags: 0x000209bb
```

（压测完目标机执行 `verifier /reset` 关闭 Verifier，避免拖慢系统。）

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/35016d56e8df1b4c.webp)

### 8.8 修复前后对照表

| #   | 验证点 | 关键命令 | 修复前表现 | 修复后表现 |
| --- | --- | --- | --- | --- |
| ①   | 摘链即自环 | `dt ... ActiveProcessLinks.` | Flink/Blink 残留旧邻居（悬挂） | Flink == Blink == 节点自身 |
| ②   | 隐藏中退出不炸 | `ba w8` 节点 + taskkill | 写邻居已释放池 → 0x19/0xC1 | 内核只写节点自身，`!pool` 显示 Free、`!bugcheck` 为 0 |
| ③   | clear 先恢复再释放 | 断点单步 + `!process 0 0` | 记录释放、节点游离、进程永久隐身 | PointerCount 先 +1，节点挂回（非自环），记录释放，进程重新可见 |
| ④   | 卸载同样恢复 | `k` 看调用栈 + `!process 0 0` | 驱动卸载后进程依旧隐身 | 调用栈见 Unload→ClearAll→析构→恢复；卸载后进程可见 |
| ⑤   | 已退出安全跳过 | `r rax` + `!error` | 悬空指针继续操作 | `0xC0000009` （STATUS_INVALID_CID）安全跳过，只删记录 |
| ⑥   | PID 复用不误伤 | 改记录 Pid + `gu` | 把新进程当旧进程挂，写坏池 | `0xC0000141` （STATUS_INVALID_ADDRESS），新进程无损、旧记录清理 |
| ⑦   | 池完整性压测 | verifier + 循环 | "隐藏中杀进程"几乎必现蓝屏 | 20 轮无蓝屏，`!bugcheck` 为 0 |

结语：这篇文章从"名册与纸条"的比喻出发，在调试器里亲手复现了四个缺陷的每一种形态，再用"先恢复、再释放 + 摘链即自环"两条主线把问题闭环。修复后的核心行为可以浓缩成一句话—— **隐藏时：摘链 + 自环（留标记、断后患）；恢复时：先查 PID 验明正身 → 持锁挂回 → 再撕纸条；查无此人：纸条直接撕，啥也不用做。**

[#调试逆向](https://bbs.kanxue.com/forum-4-1-1.htm) [#系统底层](https://bbs.kanxue.com/forum-4-1-2.htm)
