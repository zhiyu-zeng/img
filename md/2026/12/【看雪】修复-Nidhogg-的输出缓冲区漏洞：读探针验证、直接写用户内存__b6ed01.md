---
title: 【看雪】修复 Nidhogg 的输出缓冲区漏洞：读探针验证、直接写用户内存
source: https://bbs.kanxue.com/thread-293751.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T08:19:46+08:00
trace_id: 1e00524a-d203-4f7b-b06e-2167f003e8f3
content_hash: 23987067278a3485fd71c53a879a26d1eda1ba0274f4bffb44f9ef69a3dffb70
status: synced
tags:
  - 看雪
  - Windows逆向
  - 漏洞分析
series: null
feed_source: 看雪·逆向工程
ai_summary: Nidhogg 用来把查询结果写回用户缓冲区的 9 处代码，全部用 `IoReadAccess` 做探针，却随后直接写入用户虚拟地址（VA）；当输出缓冲区是只读页时，这一写操作会触发 0xBE 蓝屏。修复方法是把探针改为 `IoWriteAccess`，并改为通过 MDL 的系统映射写入。
ai_summary_style: key-points
images_status:
  total: 9
  succeeded: 9
  failed_urls: []
notion_page_id: 42a75244-d011-819f-a66a-c5ff808daf19
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Nidhogg 用来把查询结果写回用户缓冲区的 9 处代码，全部用 `IoReadAccess` 做探针，却随后直接写入用户虚拟地址（VA）；当输出缓冲区是只读页时，这一写操作会触发 0xBE 蓝屏。修复方法是把探针改为 `IoWriteAccess`，并改为通过 MDL 的系统映射写入。
> 
> - **根因：** `MmProbeAndLockPages` 的访问类型是一份“契约”；`IoReadAccess` 只验证“这块内存可读”，并且只锁定物理页，不会改变页的 R/W 权限。因此，只读页能够通过探针，随后的内核态写入就会触发没有 `__try` 接住的保护性缺页。
> - **触发方式：** 对 `IOCTL_LIST_PROCESSES (0x80002014)` 做两阶段调用：阶段一令 `Count=0` 以获取数量，阶段二传入 `PAGE_READONLY` 的输出数组。同一份 `MemoryGuard` 缺陷还出现在进程、线程、文件、注册表、凭据、网络共 9 个调用点（例如 `ProcessHandler.cpp:463/510`、`ThreadHandler.cpp:363/410` 等）。
> - **最小修复：** 给 `GuardMemory` 和构造函数增加 `LOCK_OPERATION access = IoReadAccess` 参数，9 个输出路径传入 `IoWriteAccess`；这样只读缓冲区会在探针阶段抛出异常，并被现有的 `__except` 接住，表现为 `valid=false`，最终 DeviceIoControl 返回 `GetLastError=31`，系统仍然存活。
> - **正确修复：** 用 `MmGetSystemAddressForMdlSafe(mdl, NormalPagePriority)` 获取系统映射，并写入该映射，而不是写用户 VA，从而彻底关闭 TOCTOU 窗口（用户可以在探针和写入之间执行 `VirtualProtect`/`VirtualFree`）。
> - **对比验证：** 修复前运行测试器必定蓝屏（bugcheck 0xBE）；修复后只有只读缓冲区失败，正常列表查询的回归结果一致；用 `verifier /standard` 压测约 20 轮，`!bugcheck` 为 0。注意结构体需要 x64 自然对齐 24 字节，不要用 `#pragma pack(1)`。

> 代码库：Nidhogg（Idov31/Nidhogg，master 分支）  
> 核心源码： `Nidhogg\MemoryAllocator.hpp` （MemoryGuard）、 `ProcessHandler.cpp` 、 `ThreadHandler.cpp` 、 `FileHandler.cpp` 、 `RegistryHandler.cpp` 、 `MemoryHandler.cpp` 、 `NetworkHandler.cpp` 、 `IrpHandlers.cpp` 、 `IoctlShared.h`  
> 调试环境：Win10 LTSC 2019（build 17763）VM + testsigning；本实验 **不碰 PatchGuard 盯防的结构**，可不挂内核调试器（挂着也无妨，抓 dump 更方便）  
> 关键常量： `IOCTL_LIST_PROCESSES = 0x80002014` ； `IoctlProcessList` 在 x64 下自然对齐 24 字节（ `Type` 4 + 填充 4 + `Count` 8 + `Processes` 8）

* * *

## 0x00 摘要

Nidhogg 所有"把结果写回用户缓冲区"的路径（进程/线程/文件/注册表/网络/凭据的列表查询），统一走 `MemoryGuard` 做"探针 + 锁页"校验，然后 **绕过 MDL、直接通过用户态虚拟地址写**。问题出在探针的访问类型：

```cpp
MmProbeAndLockPages(this->mdl, mode, IoReadAccess);   // 只验证"可读"
...
processList->Processes[count] = item->Pid;            // 干的却是"写"
```

`IoReadAccess` 只承诺"这块内存可读、页已被锁住"， **不承诺可写**。用户传一个 `PAGE_READONLY` 的输出缓冲区，探针会成功（只读页当然可读），随后那次内核态写入在只读页上触发保护性缺页；这些写没有 `__try` 包着 → **直接蓝屏** （最典型 `0xBE ATTEMPTED_WRITE_TO_READONLY_MEMORY` ，0x1E/0x50 也可能，以实测 dump 为准）。

这不是"只有管理员才能触发"的鸡肋问题：客户端自己传一个只读映射、或并发 `VirtualProtect` ，同样会蓝屏——而且 **探针和实际访问之间的权限/映射变化，驱动完全控制不了**。修复方向是让"探针的访问类型"等于"实际的访问类型"：输出路径用 `IoWriteAccess` （只读页在探针阶段就会被拒、被现有 `__except` 干净接住，IOCTL 变成一次优雅的错误返回），并进一步用 MDL 的系统映射写，而不是写用户 VA。

* * *

## 0x01 背景：列表查询的输出路径与 MemoryGuard

### 1.1 两阶段 IOCTL 协议

以"列出受保护进程"为例。客户端分两步（ `NidhoggClient\ProcessHandler.cpp:430-459` ）：

```cpp
std::vector<DWORD> ProcessHandler::ListProcesses(_In_ ProcessType type) {
	IoctlProcessList result{};
	result.Type = type;

	// 阶段一：Count = 0，驱动只回填"需要几个 ULONG"
	if (!DeviceIoControl(*hNidhogg.get(), IOCTL_LIST_PROCESSES,
		&result, sizeof(result), &result, sizeof(result), &returned, nullptr))
		throw ProcessHandlerException("Failed to get process list count");

	if (result.Count > 0) {
		// 阶段二：按 Count 分配数组，驱动往里写 PID
		result.Processes = SafeAlloc<unsigned long*>(result.Count * sizeof(ULONG));
		if (!DeviceIoControl(*hNidhogg.get(), IOCTL_LIST_PROCESSES,
			&result, sizeof(result), &result, sizeof(result), &returned, nullptr)) {
			SafeFree(result.Processes);
			throw ProcessHandlerException("Failed to get process list");
		}
		...
	}
	return pids;
}
```

结构体定义（ `IoctlShared.h:232-236` ）：

```c
struct IoctlProcessList {
	ProcessType Type;
	SIZE_T Count;
	unsigned long* Processes;   // 用户态数组指针：内核直接往里写
};
```

注意：IOCTL 是 `METHOD_BUFFERED` ，所以 `Type` / `Count` 在 `SystemBuffer` （内核副本）里；但 **`Processes` 是结构体里嵌的裸用户指针**，指向客户端另外分配的数组。驱动第二阶段的写就落在这个数组上——这正是 `MemoryGuard` 要保护的对象。

驱动侧（ `IrpHandlers.cpp:183-217` ）分发到 `ListProtectedProcesses` （ `ProcessHandler.cpp:446-480` ）：

```c
bool ProcessHandler::ListProtectedProcesses(_Inout_ IoctlProcessList* processList) {
	...
	if (processList->Count != protectedProcesses.Count) {   // 阶段一：只回填 Count（写 SystemBuffer 副本）
		processList->Count = protectedProcesses.Count;
		return true;
	}
	// 阶段二：探针 + 锁页用户数组
	MemoryGuard guard(processList->Processes,
		static_cast<ULONG>(sizeof(ULONG) * protectedProcesses.Count), UserMode);   // L463
	if (!guard.IsValid())
		return false;

	while (...) {
		...
		if (item)
			processList->Processes[count] = item->Pid;      // L474：直接写用户 VA
		...
	}
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/36572d02281ec932.webp)

### 1.2 MemoryGuard 的实现

`MemoryAllocator.hpp:181-253` ，核心两个函数：

```cpp
_IRQL_requires_max_(APC_LEVEL)
bool MemoryGuard::GuardMemory(_In_ PVOID address, _In_ ULONG length, _In_ KPROCESSOR_MODE mode) {
	UnguardMemory();
	AutoLock locker(lock);
	this->mdl = nullptr;
	this->valid = false;

	if (length != 0 && address) {
		this->mdl = IoAllocateMdl(address, length, FALSE, FALSE, NULL);

		if (this->mdl) {
			__try {
				MmProbeAndLockPages(this->mdl, mode, IoReadAccess);   // ← 关键：只按"读"探针
				this->valid = true;
			}
			__except (EXCEPTION_EXECUTE_HANDLER) {
				IoFreeMdl(this->mdl);
				this->mdl = nullptr;
			}
		}
	}
	return this->valid;
}

_IRQL_requires_max_(APC_LEVEL)
void MemoryGuard::UnguardMemory() {
	AutoLock locker(this->lock);
	if (this->mdl) {
		if (this->valid) {
			MmUnlockPages(this->mdl);
			this->valid = false;
		}
		IoFreeMdl(this->mdl);
		this->mdl = nullptr;
	}
}
```

流程： `IoAllocateMdl` 建 MDL → `MmProbeAndLockPages(..., IoReadAccess)` 探针并锁页 → 成功后 `valid=true` ，析构时 `MmUnlockPages + IoFreeMdl` 。探针抛异常会被 `__except` 接住、返回 `false` —— **这套异常兜底本身是好的**，坏在"探针用什么权限"和"探针之后怎么访问"。

### 1.3 九个"探针验读、实际却写"的调用点

| 文件:行 | 守卫（探针） | 写入（写用户 VA） | 写什么 |
| --- | --- | --- | --- |
| `ProcessHandler.cpp:463` | `MemoryGuard guard(Processes, 4*Count, UserMode)` | `:474 Processes[count] = item->Pid` | PID 数组 |
| `ProcessHandler.cpp:510` | 同上（Hidden 列表） | `:521 Processes[count] = item->Pid` | PID 数组 |
| `ThreadHandler.cpp:363` | `MemoryGuard guard(Threads, 4*Count, UserMode)` | `:375 Threads[count] = item->Tid` | TID 数组 |
| `ThreadHandler.cpp:410` | 同上（Hidden 列表） | `:421 Threads[count] = item->Tid` | TID 数组 |
| `FileHandler.cpp:411` | `MemoryGuard listGuard(Files, 8*Count, UserMode)` | `:421-424` 逐项 `GuardMemory` + `wcscpy_s(Files[index], ...)` | 路径字符串 |
| `RegistryHandler.cpp:944` | `MemoryGuard listGuard(Items, sizeof(IoctlRegItem)*Count, UserMode)` | `:955` `Items[count].Type = ...`；`:959/:968` 逐项 `GuardMemory` + `wcscpy_s` | 注册表项/键名/值名 |
| `MemoryHandler.cpp:1160` | `MemoryGuard credentialGuard(credentialsSize, ...)` | `:1168-1170` `credentialsSize[i].xxx = ...` | 凭据尺寸数组 |
| `NetworkHandler.cpp:306` | `MemoryGuard guard(Ports, sizeof(IoctlHiddenPortEntry)*Count, UserMode)` | `:318-319` `Ports[count].Port/Remote = ...` | 端口数组 |

（ `FindFile` 里的 `MemoryGuard guard(path, sizeof(WCHAR), KernelMode)` 这类 **内核态读** 用法不受影响，保持 `IoReadAccess` 即可。）

### 1.4 关键概念：探针是一份"契约"

`MmProbeAndLockPages` 的第三个参数（ `IoReadAccess` / `IoWriteAccess` / `IoModifyAccess` ）告诉内核： **我接下来要按什么方式访问这块内存**。内核据此检查页面权限并锁页。所以：

-   `IoReadAccess` = "我承诺只读" → 内核只检查可读， **不检查可写**；
-   探针通过 ≠ 可写，锁页 ≠ 可写。锁页只是把物理页钉住（防换出/复用）， **不改变页的 R/W 权限位**。

Nidhogg 的错误本质是： **签了"只读"的契约，干了"写"的活。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/09d8314a42ccfb47.webp)

* * *

## 0x02 现象描述

正常使用永远不会触发——官方客户端永远分配 **可写** 缓冲区。但只要有一个"坏脾气"的调用者（恶意客户端、有 bug 的自研工具、或者并发 `VirtualProtect` 把缓冲区改成只读），现象立刻出现：

1.  发送 `IOCTL_LIST_PROCESSES` ，输出数组被 `VirtualProtect(PAGE_READONLY)` ；
2.  驱动侧探针成功（只读页可读），继续往下写；
3.  内核态写只读页 → 保护性缺页 → 无人接住 → **蓝屏**；
4.  崩溃点在驱动函数里，最典型的 bugcheck 是 `0xBE ATTEMPTED_WRITE_TO_READONLY_MEMORY` （0x1E/0x50 也可能，以实测 dump 为准）。

一句话： **一条用户态就能构造的 IOCTL，就能把内核打蓝屏——这就是"探针契约"被违反的代价。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed860885457648ea.webp)

* * *

## 0x03 环境准备

-   **VM + 快照**：Win10 LTSC 2019，改前打快照（before 会真蓝屏，打完记 dump 再回滚）；
-   **testsigning + 驱动服务**：

```python
bcdedit /set testsigning on        :: 重启生效
sc create nidhogg type= kernel binPath= C:\path\Nidhogg.sys
sc start nidhogg                   :: STATE : 4 RUNNING
```

-   **是否挂调试器**：本实验只走"列表查询"路径，不碰进程隐藏/文件保护这类被 PatchGuard 盯防的结构， **可以不挂**；但挂着 WinDbg 抓 dump 更方便，建议挂；
-   **测试器**：60 行 C++ 即可（源码如下），x64 Release 编译，注意结构体 **不要** `#pragma pack(1)` （驱动按自然对齐 24 字节校验 `outputSize` ，打包后 20 字节会被 `STATUS_INVALID_BUFFER_SIZE` 拒掉）。

```cpp
// TestReadOnlyList.cpp —— x64 Release，管理员运行（先加载 Nidhogg）
#include <windows.h>
#include <cstdio>
#include <cstring>

// 与 IoctlShared.h 对齐：x64 自然对齐 24 字节
struct IoctlProcessList {
    unsigned long Type;        // 0 = Protected
    size_t Count;
    unsigned long* Processes;  // 用户态数组指针：内核直接往里写
};

// IOCTL_LIST_PROCESSES = CTL_CODE_COPY(0x8000, 0x805, METHOD_BUFFERED, FILE_ANY_ACCESS)
constexpr unsigned long IOCTL_LIST_PROCESSES = 0x80002014;

int main() {
    HANDLE h = CreateFileW(L"\\\\.\\Nidhogg", GENERIC_READ | GENERIC_WRITE, 0,
        nullptr, OPEN_EXISTING, 0, nullptr);
    if (h == INVALID_HANDLE_VALUE) {
        printf("[!] open \\\\.\\Nidhogg failed: %lu\n", GetLastError());
        return 1;
    }

    IoctlProcessList req = { 0, 0, nullptr };   // 阶段一：Type=Protected, Count=0
    DWORD returned = 0;

    if (!DeviceIoControl(h, IOCTL_LIST_PROCESSES, &req, sizeof(req),
        &req, sizeof(req), &returned, nullptr)) {
        printf("[!] phase1 failed: %lu\n", GetLastError());
        return 1;
    }
    printf("[*] phase1 ok, protected count = %zu\n", req.Count);
    if (req.Count == 0) {
        printf("[*] protected list is empty, run 'process protect <pid>' first\n");
        return 0;
    }

    // 阶段二：Count 个 ULONG 的输出数组，提交一页后置为只读
    unsigned long* arr = static_cast<unsigned long*>(VirtualAlloc(
        nullptr, req.Count * sizeof(unsigned long), MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE));
    if (!arr) {
        printf("[!] VirtualAlloc failed: %lu\n", GetLastError());
        return 1;
    }
    memset(arr, 0xCC, req.Count * sizeof(unsigned long));

    DWORD oldProtect = 0;
    if (!VirtualProtect(arr, req.Count * sizeof(unsigned long), PAGE_READONLY, &oldProtect)) {
        printf("[!] VirtualProtect failed: %lu\n", GetLastError());
        return 1;
    }
    printf("[*] output array is now PAGE_READONLY, sending phase2...\n");

    req.Processes = arr;
    if (DeviceIoControl(h, IOCTL_LIST_PROCESSES, &req, sizeof(req),
        &req, sizeof(req), &returned, nullptr)) {
        printf("[+] phase2 unexpectedly succeeded\n");
    } else {
        printf("[+] phase2 failed cleanly: %lu (system alive)\n", GetLastError());
    }
    return 0;
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/844d6c06428ffee9.webp)

* * *

## 0x04 缺陷复现（before）

> 前置： **未打补丁的原版驱动**。先让 protected 列表非空（ `process protect <pid>` ）。

### 复现一：基线——正常（可写）缓冲区查询成功

跑一个"不置只读"的测试器变体（或直接 `NidhoggClient.exe process list protected` ）：

```python
[Nidhogg :: Main]> process list protected
[+] Protected processes:
	3110
```

确认输出路径本身工作正常、列表非空——这保证复现二里"蓝屏"不是环境问题。

### 复现二：只读输出缓冲区 → 蓝屏（主证据）

目标机运行测试器：

```python
TestReadOnlyList.exe
[*] phase1 ok, protected count = 1
[*] output array is now PAGE_READONLY, sending phase2...
（随即蓝屏，控制台停在上行）
```

蓝屏后 `!analyze -v` 预期：

```python
ATTEMPTED_WRITE_TO_READONLY_MEMORY (be)
...
STACK_TEXT:
  ... Nidhogg!ProcessHandler::ListProtectedProcesses+0x...   ← 写 Processes[count] 那行
  ... Nidhogg!NidhoggDeviceControl ...
  ... nt!IofCallDriver ...
```

**判据**：探针（ `IoReadAccess` ）对只读页放行 → 驱动写 → 保护性缺页无人接 → 0xBE。这就是"读探针验证、直接写用户内存"的实锤。

### 复现三（顺带确认）：其余 8 个调用点同源

不用全部跑一遍（每个都要构造对应结构体），代码层面即可确认： `ThreadHandler.cpp:363/410` 、 `FileHandler.cpp:411` 、 `RegistryHandler.cpp:944` 、 `MemoryHandler.cpp:1160` 、 `NetworkHandler.cpp:306` 的守卫全部是 `MemoryGuard(..., UserMode)` → `IoReadAccess` ，随后都有对用户 VA 的写。同一份 `MemoryGuard` ，同一个病。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/77f3dd7b2136e987.webp)

* * *

## 0x05 根因分析

### 5.1 缺陷一：IoReadAccess 只承诺"可读"

`MmProbeAndLockPages` 的访问类型决定内核检查什么：

| 缓冲区状态 | `IoReadAccess` 探针 | `IoWriteAccess` 探针 | 驱动随后"写" |
| --- | --- | --- | --- |
| 可读写页 | ✅ 通过 | ✅ 通过 | ✅ 正常 |
| **只读页（PAGE_READONLY）** | ✅ **通过** （只读页当然可读） | ❌ 抛异常（写权限不足） | ❌ **保护性缺页 → 蓝屏** |
| 未映射/坏地址 | ❌ 抛异常 | ❌ 抛异常 | 到不了 |

表格里最扎眼的一格： **只读页能通过读探针**。驱动要干的是"写"，却让内核按"读"验——验的和尚念的经不是一本。

### 5.2 缺陷二：锁页 ≠ 可写，写完还走原 VA

`IoAllocateMdl + MmProbeAndLockPages` 锁定的是 **物理页**：防换出、防复用，但不改页的 R/W 位，也不保证"用户 VA 一直映射、一直可写"。而九个调用点在锁页之后，写的是 **用户 VA 本身**，不是 MDL 的系统映射：

```c
MemoryGuard guard(processList->Processes, ..., UserMode);   // MDL 建了、页锁了
...
processList->Processes[count] = item->Pid;                  // 却绕过 MDL，写原 VA
```

等于把"探针 + 锁页"这套设施建好之后， **访问时绕开它**——锁页换来的稳定性保证（写经由 MDL 的系统映射，与用户侧 VA 状态解耦）被白白丢掉了。

### 5.3 为什么当初没用 ProbeForWrite（顺带讲清 TOCTOU）

有人会问：直接 `ProbeForWrite` 不就行了？不行—— `ProbeForWrite` 只在"那一刻"检查权限， **检查与使用之间** 用户侧可以 `VirtualProtect` / `VirtualFree` （TOCTOU，time-of-check-to-time-of-use）。 `MmProbeAndLockPages` 锁页本来可以消灭这个窗口——前提是 **写完走 MDL 的系统映射**。Nidhogg 用对了上半场（探针+锁页），用错了下半场（写完走原 VA）：权限没验对（读 vs 写），锁页的收益也没吃到。

### 5.4 一句话总结根因

> **探针是一份契约：探什么权限，就只能干什么活。Nidhogg 签了 `IoReadAccess` （只读）的契约，干的却是写——只读缓冲区通过探针后，内核态写入在只读页上裸奔，没有任何 `__try` 接住，一条用户态 IOCTL 就把内核打蓝屏。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e9a5ed43ee0bac88.webp)

* * *

## 0x06 修复方案

### 6.1 修复策略

两条，按投入产出排序：

1.  **让探针类型 = 实际访问类型（最小修复）**： `MemoryGuard::GuardMemory` 增加 `LOCK_OPERATION access` 参数（默认 `IoReadAccess` ，保持现有读用法不变）；9 个输出路径调用点传 `IoWriteAccess` 。只读页在 **探针阶段** 就抛异常，被现成的 `__except` 接住 → `valid=false` → 调用点返回 `false` → IOCTL 干净失败（ `STATUS_UNSUCCESSFUL` ，客户端 `GetLastError=31` ），系统存活；
2.  **写走 MDL 系统映射（正确修复）**：探针锁页后，用 `MmGetSystemAddressForMdlSafe(mdl, NormalPagePriority)` 拿系统空间映射，写那个映射而不是用户 VA——权限、映射都与用户侧解耦，TOCTOU 窗口彻底关闭。这是"探针 + 锁页"的官方配套写法。

### 6.2 修改 MemoryGuard：增加访问类型参数

修复前（ `MemoryAllocator.hpp:204-227` ）：

```cpp
	_IRQL_requires_max_(APC_LEVEL)
	bool GuardMemory(_In_ PVOID address, _In_ ULONG length, _In_ KPROCESSOR_MODE mode) {
		...
		__try {
			MmProbeAndLockPages(this->mdl, mode, IoReadAccess);   // 永远按"读"探针
			this->valid = true;
		}
		__except (EXCEPTION_EXECUTE_HANDLER) { ... }
		...
	}
```

修复后：

```cpp
	_IRQL_requires_max_(APC_LEVEL)
	bool GuardMemory(_In_ PVOID address, _In_ ULONG length, _In_ KPROCESSOR_MODE mode,
		_In_ LOCK_OPERATION access = IoReadAccess) {               // 新增：访问类型，默认保持读
		...
		__try {
			MmProbeAndLockPages(this->mdl, mode, access);          // 按实际访问类型探针
			this->valid = true;
		}
		__except (EXCEPTION_EXECUTE_HANDLER) { ... }
		...
	}
```

构造函数同步加默认参数：

```cpp
	MemoryGuard(_In_ PVOID address, _In_ ULONG length, _In_ KPROCESSOR_MODE mode,
		_In_ LOCK_OPERATION access = IoReadAccess) noexcept { ... GuardMemory(address, length, mode, access); }
```

### 6.3 九个输出调用点：传 IoWriteAccess

以 `ListProtectedProcesses` 为例，修复前后对比：

```diff
 	bool ProcessHandler::ListProtectedProcesses(_Inout_ IoctlProcessList* processList) {
 		...
-		MemoryGuard guard(processList->Processes,
-			static_cast<ULONG>(sizeof(ULONG) * protectedProcesses.Count), UserMode);
+		MemoryGuard guard(processList->Processes,
+			static_cast<ULONG>(sizeof(ULONG) * protectedProcesses.Count),
+			UserMode, IoWriteAccess);          // 输出路径：按"写"探针
 		if (!guard.IsValid())
 			return false;
 		...
```

其余 8 处同样： `ThreadHandler.cpp:363/410` 、 `FileHandler.cpp:411` （及逐项 `:421` 的 `GuardMemory` ）、 `RegistryHandler.cpp:944` （及逐项 `:957/:966` ）、 `MemoryHandler.cpp:1160` 、 `NetworkHandler.cpp:306` ——全部补上 `IoWriteAccess` 。内核态读用法（如 `FindFile` 的 `KernelMode` 守卫）不动。

效果链：只读缓冲区 → `MmProbeAndLockPages(..., IoWriteAccess)` 抛异常 → `__except` → `IoFreeMdl` → 返回 `false` → 调用点 `return false` → IOCTL 返回 `STATUS_UNSUCCESSFUL` → 客户端 `DeviceIoControl` 失败、 `GetLastError() = 31` （ERROR_GEN_FAILURE）→ **系统存活，蓝屏变报错**。

### 6.4 进阶：写走 MDL 系统映射

`MemoryGuard` 增加一个取映射的接口：

```cpp
	_IRQL_requires_max_(APC_LEVEL)
	PVOID GetSystemAddress() {
		AutoLock locker(this->lock);
		if (!this->valid || !this->mdl)
			return nullptr;
		return MmGetSystemAddressForMdlSafe(this->mdl, NormalPagePriority);
	}
```

输出路径改为经由映射写（示例：进程列表）：

```c
	MemoryGuard guard(processList->Processes,
		static_cast<ULONG>(sizeof(ULONG) * protectedProcesses.Count),
		UserMode, IoWriteAccess);
	unsigned long* mapped = static_cast<unsigned long*>(guard.GetSystemAddress());

	if (!mapped)
		return false;

	while (...) {
		...
		if (item)
			mapped[count] = item->Pid;        // 写系统映射，不再碰用户 VA
		...
	}
```

这样"探针类型 = 访问类型 = 写"三件事对齐： `IoWriteAccess` 保证可写，锁页保证物理页稳定，系统映射保证与用户侧 VA 状态解耦。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c6f3edd33c3fe03c.webp)

* * *

## 0x07 稳定性与安全追问

### 7.1 为什么 IoWriteAccess 探针能"干净失败"而不是换一种蓝屏？

`MmProbeAndLockPages` 对权限不足的内存 **主动抛异常**，而 `GuardMemory` 里现成的 `__try/__except` 会把异常转成 `valid=false` 的正常返回。所以修复只是"把异常的发生点提前到探针阶段、落进已有兜底里"——蓝屏的因（无人接的写缺页）被移除，剩下的都是老代码里已经处理好的路径。

### 7.2 锁页与 TOCTOU 的边界（追问防守点）

-   **锁页保证什么**：物理页被钉住，不会被换出/复用——"写的时候页突然没了"这一层风险被消除；
-   **锁页不保证什么**：不改变页权限（只读还是只读）、不保证用户 VA 的映射关系一成不变、也不覆盖解锁之后的访问；
-   所以"写完走原 VA"仍然给自己留了两个口子：权限口子（本文主缺陷）和映射口子（进阶修复关掉的）。

### 7.3 三个必被追问的问题

1.  **`MmProbeAndLockPages(..., IoReadAccess)` 保证了什么、没保证什么？**  
    期望答：按读权限探针 + 锁页 + 拿页引用； **不改变页的写权限**，也不覆盖解锁之后的访问。
2.  **为什么不直接 `ProbeForWrite` 就完事？**  
    期望答：探针和写之间有 TOCTOU，另一线程可以改保护/释放；锁页 + 通过 MDL 系统地址写才没有窗口。 `ProbeForWrite` 只适合"一次性小拷贝"式的快速校验，不适合"校验完还要持续写"的场景。
3.  **用户在你探针之后、写之前 `VirtualFree` 了这块内存会怎样？**  
    期望答：MDL 持有页引用，物理页不会被复用；但 VA 可能已无效，写 VA 会缺页——所以要用 `MmGetSystemAddressForMdlSafe` 的系统映射写，别写原 VA。

### 7.4 修复边界

只改 `MemoryGuard` 的参数与访问方式， **不动** 两阶段协议、列表锁、IRQL 约定（这些函数都运行在 `PASSIVE_LEVEL` ，探针/锁页完全合法）；对"读"语义的既有用法（内核态守卫、输入侧的 `MemoryAllocator::CopyData` ）保持默认参数不变，避免误伤。

* * *

## 0x08 修复后验证

> 前置：应用 0x06 的修复（先最小修复，再按需做系统映射版），重新编译加载；protected 列表保持非空。

### 验证一：只读缓冲区 → 干净失败（主验收）

目标机再跑测试器：

```python
TestReadOnlyList.exe
[*] phase1 ok, protected count = 1
[*] output array is now PAGE_READONLY, sending phase2...
[+] phase2 failed cleanly: 31 (system alive)
```

预期： `DeviceIoControl` 失败、 `GetLastError() = 31` （ `ERROR_GEN_FAILURE` ，对应 `STATUS_UNSUCCESSFUL` ）， **系统存活**。（修复前对照：同一输入直接 0xBE 蓝屏。）

### 验证二：可写缓冲区 → 功能回归

```python
[Nidhogg :: Main]> process list protected
[+] Protected processes:
	3110
```

预期：与修复前完全一致——说明"把探针换成 IoWriteAccess"没有把功能改死，只多拒了一种"本来就不该写"的输入。

### 验证三：其余输出路径回归

```python
[Nidhogg :: Main]> thread list protected       :: 线程列表
[Nidhogg :: Main]> file list protected         :: 文件列表
[Nidhogg :: Main]> registry list hidden        :: 注册表列表
[Nidhogg :: Main]> network list tcp            :: 端口列表
```

预期：各列表功能正常（有内容出内容，没内容出空），DebugView 无 `Failed to list ...` 之外的新错误。

### 验证四：Verifier 压测

```python
verifier /standard /driver nidhogg.sys    :: 目标机开启后重启
:: 循环：正常 list → 只读缓冲测试器 → 正常 list → 卸载重载，约 20 轮
```

预期：只读缓冲永远走"失败返回"路径，无蓝屏，`!bugcheck` 为 0；压测完 `verifier /reset` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/db0484c2cc0aa9f9.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/21b5925311225d15.webp)

### 修复前后对照表

| #   | 验证点 | 操作  | 修复前 | 修复后 |
| --- | --- | --- | --- | --- |
| ①   | 只读输出缓冲区 | 测试器 phase2（PAGE_READONLY） | 探针放行 → 写只读页 → 0xBE 蓝屏 | 探针即拒 → IOCTL 失败，GetLastError=31，系统存活 |
| ②   | 可写输出缓冲区 | `process list protected` | 正常输出 PID | 正常输出 PID（回归一致） |
| ③   | 其余输出路径 | thread/file/registry/network 各 list | 正常（但同源隐患在） | 正常，探针全部改为 IoWriteAccess |
| ④   | 读语义用法 | 内核态守卫（FindFile 等） | 正常  | 正常（默认参数保持不变） |
| ⑤   | 稳定性 | Verifier + 20 轮混合循环 | 只读缓冲必炸 | 无蓝屏，`!bugcheck` = 0 |
