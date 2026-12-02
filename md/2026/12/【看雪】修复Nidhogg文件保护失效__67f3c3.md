---
title: 【看雪】修复Nidhogg文件保护失效
source: https://bbs.kanxue.com/thread-293750.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T08:18:26+08:00
trace_id: 9df17f71-0307-49d0-8f54-e39321d42295
content_hash: d3df639bacf9fd071dc265784fbef2640295dbf699cfa66fcfe45f42e4696c8a
status: synced
tags:
  - 看雪
  - 内核
  - Windows逆向
series: null
feed_source: 看雪·逆向工程
ai_summary: Nidhogg 文件保护从安装那一刻起就不会拦截：名单里存的是 NT 全路径，钩子拿到的是卷相对名，剥离前缀的指针算术把 6 个字符乘成了 12 个字符，比较因此永远不命中。
ai_summary_style: key-points
images_status:
  total: 12
  succeeded: 12
  failed_urls: []
notion_page_id: 42a75244-d011-81dd-a5f9-f83179e367c2
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Nidhogg 文件保护从安装那一刻起就不会拦截：名单里存的是 NT 全路径，钩子拿到的是卷相对名，剥离前缀的指针算术把 6 个字符乘成了 12 个字符，比较因此永远不命中。
> 
> - **主缺陷定位：** `FindFile` 里的 `entry->FilePath + (prefixSize * sizeof(WCHAR))` 中，`WCHAR*` 加法已经按字符数推进，再乘 2 等于跳过 12 个字符；而长度侧只减了 6，长度与指针用的不是同一套字符与字节的单位，导致 `\??\X:` 分支必然比较失败。
> - **`\SystemRoot` 分支：** `\SystemRoot` 是 Windows 目录的符号链接而非卷根；如果按 6 剥离，长度会先判为不等；即使按 11 剥离，剩下 `\Temp\...` 也与 `\Windows\Temp\...` 对不上。
> - **A 方案（最小修复）：** 给 `FileItem` 增加 `PrefixLength`，用 `GetPathPrefixLength` 在存储时按字符数把前缀长度记录下来，比较时统一用 `FilePath + PrefixLength` 与 `FileLength - PrefixLength`，消除 `sizeof(WCHAR)`。
> - **B 方案（正确修复）：** 保护时保留句柄，用 `ZwQueryInformationFile(FileNameInformation)` 让内核返回卷相对名，并存入 `fileObject->DeviceObject`；比较改为名字全串相等且卷对象相等，一并消除 `\??\`/`\SystemRoot`/`\Device\...` 归一化和跨卷误伤问题。
> - **附带隐患与前提：** `RtlCopyUnicodeString` 在 `MaximumLength == Length` 时不补 NUL，`wcslen` 会池越界读（Verifier special pool 可复现），需多分配一个 WCHAR 并显式写终止符；实验必须先挂内核调试器，否则约 10 分钟内会因 PatchGuard 报 0x109。

> 代码库：Nidhogg（Idov31/Nidhogg，master 分支）  
> 核心源码： `Nidhogg\FileHandler.cpp` 、 `FileHandler.h` 、 `FileHelper.cpp/h` 、 `IrpHandlers.cpp` 、 `NidhoggClient\FileHelper.hpp` 、 `NidhoggClient\FileHandler.cpp`  
> 调试环境：Win10 LTSC 2019（build 17763）双机调试，Windbg Preview + DebugView  
> 测试文件约定： `C:\nidhogg_test.txt` 。字符数对照：DOS 路径 19 字符；客户端改写后（ `\??\C:\nidhogg_test.txt` ）23 字符；钩子里看到的卷相对名（ `\nidhogg_test.txt` ）17 字符

* * *

## 0x00 摘要

Nidhogg 的"文件保护"功能设计是：客户端把要保护的文件路径发给驱动，驱动把路径存进保护名单，然后 **把 NTFS 驱动 `DriverObject->MajorFunction[IRP_MJ_CREATE]` 换成自己的钩子函数**——每次有人打开文件，钩子就把这次打开的路径拿去和名单比对，命中就返回 `STATUS_ACCESS_DENIED` 。

但这个功能有一个致命缺陷： **名单里存的路径和钩子里拿到的路径，比较时永远对不上。** 关键在 `FindFile` 里的一行：

```c
return _wcsnicmp(entry->FilePath + (prefixSize * sizeof(WCHAR)), searchedFile.Path, sizeToSearch) == 0;
```

`entry->FilePath` 是 `WCHAR*` ，指针加法本来就按"多少个 WCHAR"算，再乘一次 `sizeof(WCHAR)` （2），等于 **跳过了 12 个字符**，而前缀实际只有 6 个字符（ `\??\C:`）。起点错位 6 个字符，比较自然永远不相等。再加上 `\SystemRoot` 分支的前缀假设本身就是错的（见 0x05），结果是：

**文件保护从装上那一刻起就是静默失效的**：保护名单里有条目、NTFS 的钩子也挂上了、DebugView 里日志正常，但 `type` 照读、 `del` 照删，什么都拦不住。整个过程没有蓝屏、没有报错，用户只会以为"保护"在工作。

本文按"背景 → 现象 → 复现 → 根因 → 修复 → 验证"组织，用系统自带命令把 before/after 演示清楚，并给出两个档次的修复：30 分钟的最小修复（A 方案），和面试时值得讲的正确修复（B 方案）。

* * *

## 0x01 背景：Nidhogg 的文件保护是怎么搭起来的

### 1.1 功能与交互

客户端命令（交互式 shell 或一行式均可）：

```python
[Nidhogg :: Main]> file protect C:\nidhogg_test.txt
C:\nidhogg_test.txt is protected
```

底层是一次 IOCTL（ `NidhoggClient\FileHandler.cpp:104-120` ）：客户端先把路径改写，再通过 `IOCTL_PROTECT_UNPROTECT_FILE` 发给驱动；驱动侧在 `IrpHandlers.cpp:364-410` 分发， `data->Protect == true` 时调用 `FileHandler::ProtectFile` 。

### 1.2 客户端路径改写：ParsePath

客户端不会把 `C:\x` 原样发过去，而是用 `ParsePath` （ `NidhoggClient\FileHelper.hpp:64-135` ）改写。规则只有两条：

| 输入路径 | 改写结果 | 前缀形态 |
| --- | --- | --- |
| 系统盘路径 `C:\...`（匹配 `SystemDrive` 环境变量） | `\??\C:\...` | 前缀 `\??\C:` = **6 字符** （ `\??\` 4 字符 + 盘符 + 冒号） |
| 系统目录路径 `C:\Windows\...`（匹配 `SYSTEMROOT` 环境变量） | `\SystemRoot\...` | 前缀 `\SystemRoot` = **11 字符** |

注意改写是 **替换**： `C:\` （3 字符）被替换成 `\??\C:\` （7 字符），所以 `C:\nidhogg_test.txt` （19 字符）变成 `\??\C:\nidhogg_test.txt` （**23 字符**）。

### 1.3 内核侧：存名单 + 挂钩子

`ProtectFile` （ `FileHandler.cpp:292-319` ）做四件事：

```c
bool FileHandler::ProtectFile(_In_ WCHAR* path) {
	if (!IsFileExists(path))          // ① 文件不存在就不保护（ZwOpenFile 试开）
		return false;

	if (FindFile(path, FileType::Protected))   // ② 去重：名单里已有就失败（exact 全串比较）
		return false;
	FileItem* newEntry = AllocateMemory<FileItem*>(sizeof(FileItem));
	...
	wcscpy_s(newEntry->FilePath, path);        // ③ 把"改写后的整条 NT 路径"存进名单
	newEntry->FileLength = static_cast<ULONG>(wcslen(newEntry->FilePath));
	AddEntry<FilesList, FileItem>(&protectedFiles, newEntry);
	NTSTATUS status = InstallNtfsHook(IRP_MJ_CREATE);   // ④ 挂 NTFS 的 CREATE 钩子
	...
}
```

名单条目（ `FileHandler.h:19-23` ）：

```c
struct FileItem {
    LIST_ENTRY Entry;
    WCHAR FilePath[MAX_PATH];   // 存的是 \??\C:\... 或 \SystemRoot\... 这种"NT 全路径"
    ULONG FileLength;
};
```

钩子安装（ `InstallNtfsHook` ， `FileHandler.cpp:144-181` ）的实质是 **改表**：通过 `ObReferenceObjectByName` 拿到 `\FileSystem\NTFS` 的 `DRIVER_OBJECT` ，用 `InterlockedExchange64` 把 `MajorFunction[IRP_MJ_CREATE]` 从 Ntfs 自己的入口换成 `HookedNtfsIrpCreate` ，原入口存进 `callbacks[0].Address` ，将来卸载时再换回去。

### 1.4 钩子回调：HookedNtfsIrpCreate

每次系统里有人打开 NTFS 卷上的文件，IRP 都会先经过这个钩子（ `FileHandler.cpp:56-131` ）。流程：

```c
NTSTATUS HookedNtfsIrpCreate(PDEVICE_OBJECT DeviceObject, PIRP Irp) {
	...
	// 校验 FileObject 与文件名非空 → 拿 FileObject->IrpListLock 自旋锁 →
	// 把 FileName 拷进自己分配的 fullPath → 降回 PASSIVE_LEVEL
	if (NidhoggFileHandler->FindFile(fullPath.Buffer, FileType::Protected, false)) {
		Irp->IoStatus.Status = STATUS_ACCESS_DENIED;   // 命中名单 → 直接拒绝
		Irp->IoStatus.Information = 0;
		IoCompleteRequest(Irp, IO_NO_INCREMENT);
		return STATUS_ACCESS_DENIED;
	}
	// 没命中 → 交给真正的 Ntfs 处理
	NTSTATUS status = originalFunction(DeviceObject, Irp);
	...
}
```

逻辑本身是通的： **名单里有 → 拒绝；没有 → 放行。** 问题出在 `FindFile` 内部的比较——名单里存的名字和钩子里拿到的名字，根本不是同一层的东西。

### 1.5 关键概念：FileObject->FileName 是"卷相对名"

这是理解整个缺陷的前提。用户态 `CreateFile("C:\nidhogg_test.txt")` 的路径，在内核里经过三层演变：

```python
用户态:        C:\nidhogg_test.txt              （DOS 全路径，19 字符）
       │ 对象管理器解析 \??\C: 符号链接 → 得到卷设备对象（\Device\HarddiskVolumeN）
       ▼
驱动名单里存:   \??\C:\nidhogg_test.txt          （NT 全路径，23 字符 —— 客户端 ParsePath 拼出来的）
       │ I/O 管理器把 IRP 派发到卷设备对应的驱动（NTFS），IRP 栈里的 FileObject 只保留"卷之后的部分"
       ▼
钩子里拿到:     \nidhogg_test.txt                （卷相对名，17 字符 —— 以反斜杠开头）
```

**钩子在 `IRP_MJ_CREATE` 这一层拿到的 `FileObject->FileName` ，永远是"卷相对名"**——不含盘符、不含 `\??\C:`，因为那些东西在对象管理器解析阶段就被消化掉了。要把名单串剥成它，正确做法是 **剥掉 6 个字符的 `\??\C:`，剩下 17 个字符恰好就是卷相对名**——而原代码在这个剥离上算错了。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a8d49513c144a7f5.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c8530c2437ffc53a.webp)

* * *

## 0x02 现象描述

1.  `file protect C:\nidhogg_test.txt` → 客户端提示 `is protected` ，看起来成功了；
2.  再 protect 一次 → 提示 `Failed to protect` （去重生效，说明 **名单里确实有这条**）；
3.  但 `type C:\nidhogg_test.txt` → 文件内容照常打印； `del C:\nidhogg_test.txt` → 删除成功；
4.  驱动日志一切正常： `Nidhogg: Protected file \??\C:\nidhogg_test.txt.` 照打，没有任何报错。

一句话概括： **名单在、钩子在、日志在，唯独"拦截"不在。** 这是一个"功能静默失效"型缺陷——不蓝屏、不报错，只有用户真去访问文件时才会发现"保护了个寂寞"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45409835f69240cd.webp)

* * *

## 0x03 环境准备

-   **VM + 快照**：Win10 LTSC 2019（build 17763），改动前打快照；
-   **testsigning + 驱动服务**：

```python
bcdedit /set testsigning on        :: 重启生效
sc create nidhogg type= kernel binPath= C:\path\Nidhogg.sys
sc start nidhogg                   :: STATE : 4 RUNNING
```

-   **必须挂内核调试器**：这是本实验最重要的一条。Nidhogg 的 README 自己写明 *process hiding / file protecting / driver hiding* 会触发 PatchGuard（README.md:91-98）——改写 NTFS 驱动对象的 `MajorFunction` 表正是 PG 盯梢的对象之一。 **调试器在场时 PG 的定时检查会跳过**；不挂调试器直接跑，大约 10 分钟内就会吃到 `0x109 CRITICAL_STRUCTURE_CORRUPTION` 蓝屏，实验节奏会被打断。所以流程永远是： `bcdedit /debug on` + 主机 WinDbg 连上，再 `sc start nidhogg` ；
-   **DebugView** （管理员运行，勾选 Capture Kernel）：驱动日志走 DbgPrint，本文的定位证据全靠它；
-   **测试文件**： `echo hello nidhogg > C:\nidhogg_test.txt` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b3cd6dc2bffd69c7.webp)

* * *

## 0x04 缺陷复现（before）

> 前置：使用 **未打补丁的原版源码** 编译。所有实验在挂调试器的前提下进行。

### 复现一：protect 成功、重复 protect 失败（名单确实有条目）

```python
[Nidhogg :: Main]> file protect C:\nidhogg_test.txt
C:\nidhogg_test.txt is protected          ← 第一次成功

[Nidhogg :: Main]> file protect C:\nidhogg_test.txt
Failed to protect C:\nidhogg_test.txt: 31   ← 第二次失败（去重命中；31 为 GetLastError，以实测为准）
```

第二次失败说明 `ProtectFile` 里的去重（ `FindFile(path, Protected)` 默认 exact 全串比较）确实在工作—— **条目真的进了名单，名单本身没坏**。

### 复现二：type / del 全部放行（主证据）

```python
C:\> type C:\nidhogg_test.txt
hello nidhogg                            ← 照常输出内容

C:\> del C:\nidhogg_test.txt             ← 删除成功，无任何拒绝提示
```

此时钩子也一定挂着（ `InstallNtfsHook` 成功 `ProtectFile` 才返回 true，DebugView 里也有 `Protected file ...` 日志）。 **名单有、钩子有、就是不拦**——缺陷实锤。

### 复现三：加日志定位（DebugView 一眼看出名字对不上）

在 `HookedNtfsIrpCreate` 调用 `FindFile` 之前加一行日志（临时改动，仅用于取证）：

```c
NidhoggLogger.Info(DRIVER_PREFIX "create: %wZ\n", &stack->FileObject->FileName);
```

在 `ProtectFile` 名单写入后加一行：

```c
NidhoggLogger.Info(DRIVER_PREFIX "stored: %ws\n", newEntry->FilePath);
```

重新编译加载，先 `echo hello nidhogg > C:\nidhogg_test.txt` 重建文件（复现二已把它删掉），再 protect + type，DebugView 里能看到：

```python
Nidhogg: stored: \??\C:\nidhogg_test.txt     ← 名单里存的（23 字符）
Nidhogg: create: \nidhogg_test.txt           ← 钩子里拿到的（17 字符）
```

**一个带 `\??\C:` 前缀、一个不带；一个 23 字符、一个 17 字符。** 它俩要在 `FindFile` 里被判断为"同一个文件"，中间必须有一次精确的剥前缀——而这次剥离算错了（见 0x05）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1fecd6f0cf46c68.webp)

### 复现四（可选加分项）：Verifier special pool 抓 wcslen 池越界读

`HookedNtfsIrpCreate` 里 `fullPath` 按 `FileName.MaximumLength` 分配、 `RtlCopyUnicodeString` 拷完 **不保证 NUL 结尾** （只有 `MaximumLength > Length` 才会补零）；一旦 `MaximumLength == Length` ， `FindFile` 里 `IsValidPath → wcslen` 就会读越界（ `FileHandler.cpp:96-98` 、 `254` ）。这个条件日常较难踩中，用特殊池放大：

```python
verifier /standard /driver nidhogg.sys    :: 目标机开启后重启
:: 反复 type 受保护文件 / 打开各种深度路径的文件，观察是否 0xC1 / 0x50
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e6559ff34d93f66b.webp)

* * *

## 0x05 根因分析

### 5.1 缺陷一（主缺陷）：指针算术乘错了坐标系

`FindFile` （ `FileHandler.cpp:247-279` ）的非精确匹配分支：

```c
auto finder = [](_In_ const FileItem* entry, _In_ SearchedFile searchedFile) -> bool {
	if (!searchedFile.Exact) [[ likely ]] {
		SIZE_T prefixSize = (DRIVE_LETTER_SIZE + NT_PREFIX_SIZE);   // 2 + 4 = 6
		SIZE_T sizeToSearch = entry->FileLength - prefixSize;        // 长度减 6

		if (sizeToSearch != searchedFile.Size)
			return false;
		return _wcsnicmp(entry->FilePath + (prefixSize * sizeof(WCHAR)), searchedFile.Path, sizeToSearch) == 0;
	}
	return _wcsicmp(entry->FilePath, searchedFile.Path) == 0;
};
```

问题出在最后一行，拆开看：

1.  **前缀应该是 6 个字符** （ `\??\C:` = `\??\` 4 + 盘符 1 + 冒号 1），长度那边 `FileLength - 6` 减的也是 6——对本地盘分支，这个 6 本来就是对的（ `DRIVE_LETTER_SIZE + NT_PREFIX_SIZE` 这个常量就是为 `\??\X:` 设计的）： `23 - 6 = 17` ，剥掉 6 字符后剩下的 `\nidhogg_test.txt` 正好等于卷相对名， **长度关能过**；
2.  **但指针那边是 `FilePath + (6 * sizeof(WCHAR))`**。 `FilePath` 是 `WCHAR*` ，C 的指针加法本来就按"元素个数"走， `+6` 就是前进 6 个 WCHAR；再乘 `sizeof(WCHAR)` （2），实际前进 **12 个 WCHAR**。 **长度按字符减、指针按字节走——同一个 6，两个坐标系。**

用本文例子算一遍：

```python
存储串:   \??\C:\nidhogg_test.txt      FileLength = 23
正确剥法: FilePath + 6   →  \nidhogg_test.txt      （17 字符，正好等于卷相对名）
实际执行: FilePath + 12  →  gg_test.txt…           （从第 12 个字符开始，只剩 11 个字符可用）
          _wcsnicmp(错位串, 卷相对名, 17)          → 内容对不上 → 永远 false
```

所以对 `\??\X:` 分支， **长度关是好的，是 `+12` 的指针错位杀死了匹配**；对 `\SystemRoot` 分支（前缀 11 字符），长度关也同时是错的（固定减 6，应减 11，见 5.2）。两个错误各自都能独立让比较失败，合起来就是"任何路径都不可能命中"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cb6f73fef85f8119.webp)

### 5.2 缺陷二：\\SystemRoot 不是卷根

就算把缺陷一修掉， `\SystemRoot` 分支还有第二个坑： `\SystemRoot` 是" **Windows 目录** "的符号链接，不是卷根。例如保护 `C:\Windows\Temp\nidhogg2.txt` ：

```python
客户端改写:   C:\Windows\Temp\nidhogg2.txt  →  \SystemRoot\Temp\nidhogg2.txt   （29 字符）
按 6 剥前缀:   剩 23 字符                        vs 钩子里的 26 字符 → 长度关直接 false
按 11 剥前缀:  剩 \Temp\nidhogg2.txt（18 字符）  vs 钩子里的 \Windows\Temp\nidhogg2.txt（26 字符）→ 还是 false
```

两层错：

-   代码固定减 6，但这个分支的前缀是 11——长度关（23 ≠ 26）先挂；
-   就算减 11，剥出来的是 `\Temp\...`，而钩子里是 `\Windows\Temp\...`——因为 `\SystemRoot` 只替换了 `C:\Windows` 这一截， **它不是卷根**，剥完之后还剩一截 `\Windows` 对不上。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e62077b4574b47e5.webp)

### 5.3 缺陷三：跨层比较的根源

前两个缺陷的根子是同一个设计错误： **拿"DOS/NT 全路径"去比"卷相对名"，名字转换发生在哪一层没想清楚。** 这个设计本身还有两个天然盲区：

-   **相对打开**：带 `RelatedFileObject` 的打开， `FileObject->FileName` 只有剩余路径，更短，长度关直接失败；
-   **按 FileId 打开** （ `FILE_OPEN_BY_FILE_ID` ）： `FileName` 根本没有名字，匹配无从谈起，天然绕过。

这两个不是本缺陷的"修复范围"，但面试被追问时要答得出来（见 0x07）。

### 5.4 缺陷四（顺带发现）：fullPath 不保证 NUL → wcslen 越界读

`HookedNtfsIrpCreate` （ `FileHandler.cpp:96-106` ）：

```c
fullPath.Buffer = AllocateMemory<WCHAR*>(static_cast<SIZE_T>(fullPath.MaximumLength), false);
...
RtlCopyUnicodeString(&fullPath, &stack->FileObject->FileName);
```

`RtlCopyUnicodeString` 只拷 `Length` 字节， **只有当目标缓冲还有剩余空间时才会补终止 NUL**。 `MaximumLength == Length` 时（恰好装下、一点不多），拷贝后没有 NUL；随后 `FindFile → IsValidPath → wcslen` 就从池块末尾一路读下去——池越界读。日常条件难踩中，Verifier special pool 下必现。属于"顺手发现、顺手修"的隐患。

### 5.5 一句话总结根因

> **名单存的是"NT 全路径"，钩子拿到的是"卷相对名"，中间负责剥前缀的代码把 6 个字符乘成了 12 个字节——指针与长度不在一个坐标系； `\SystemRoot` 分支连前缀含义都搞错了。于是比较必败，文件保护从装上那一刻起就是静默 no-op。**

* * *

## 0x06 修复方案

### 6.1 修复策略

核心原则一句话： **让"存的名字"和"钩子里看到的名字"回到同一层、同一个坐标系。** 两个档次：

-   **A 方案（最小修复）**：保留"名单存全路径 + 比较时剥前缀"的架构，把前缀长度量出来存进记录，比较时用同一个数、纯字符运算，不再出现 `sizeof(WCHAR)` ；
-   **B 方案（正确修复）**：不在字符串层拼前缀。保护时打开文件，用 `ZwQueryInformationFile(FileNameInformation)` 让内核直接返回 **卷相对名**，连同 **卷设备对象** 一起存；比较时全串相等 + 卷相等， `\??\` / `\SystemRoot` / `\Device\...` 三种输入自然归一，也顺手消除跨卷误伤。

### 6.2 A 方案：记录前缀长度，比较用同一个数

**① `FileHandler.h` ：FileItem 加一个字段**

```
struct FileItem {
     LIST_ENTRY Entry;
     WCHAR FilePath[MAX_PATH];
     ULONG FileLength;
+    ULONG PrefixLength;      // 新增：存储路径前缀的字符数（\??\X: = 6，\SystemRoot = 11，\Device\HarddiskVolumeN\ = 变长）
 };
```

**② 新增前缀长度计算函数**

```c
// 计算"卷相对部分之前"的前缀长度（单位：字符）。
//  \??\C: / \??\D:            → 6
//  \SystemRoot                → 11
//  \Device\HarddiskVolumeN\   → 到第三个反斜杠（含）
//  其他                        → 0（视为无前缀，按全串比较）
static ULONG GetPathPrefixLength(_In_ const WCHAR* path) {
    if (!path)
        return 0;

    if (_wcsnicmp(path, L"\\??\\", 4) == 0)
        return 6;
    if (_wcsnicmp(path, L"\\SystemRoot", 11) == 0)
        return 11;
    if (_wcsnicmp(path, L"\\Device\\", 8) == 0) {
        const WCHAR* p = path + 8;
        while (*p && *p != L'\\')
            p++;                          // 跳过 HarddiskVolumeN
        if (*p == L'\\')
            return static_cast<ULONG>(p - path + 1);   // 含结尾反斜杠
    }
    return 0;
}
```

**③ `ProtectFile` ：写入时把前缀长度记下来**

```c
	newEntry->FileLength = static_cast<ULONG>(wcslen(newEntry->FilePath));
	newEntry->PrefixLength = GetPathPrefixLength(newEntry->FilePath);   // 新增
```

**④ `FindFile` ：比较逻辑修复前后对比**

修复前（ `FileHandler.cpp:257-267` ）：

```c
	auto finder = [](_In_ const FileItem* entry, _In_ SearchedFile searchedFile) -> bool {
		if (!searchedFile.Exact) [[ likely ]] {
			SIZE_T prefixSize = (DRIVE_LETTER_SIZE + NT_PREFIX_SIZE);   // 6
			SIZE_T sizeToSearch = entry->FileLength - prefixSize;        // 减 6

			if (sizeToSearch != searchedFile.Size)
				return false;
			// BUG: WCHAR* 指针算术已经按字符走，再乘 sizeof(WCHAR) 等于跳过 12 个字符
			return _wcsnicmp(entry->FilePath + (prefixSize * sizeof(WCHAR)), searchedFile.Path, sizeToSearch) == 0;
		}
		return _wcsicmp(entry->FilePath, searchedFile.Path) == 0;
	};
```

修复后：

```c
	auto finder = [](_In_ const FileItem* entry, _In_ SearchedFile searchedFile) -> bool {
		if (!searchedFile.Exact) [[ likely ]] {
			// 前缀长度在 ProtectFile 时已经按"字符"量好并存入记录
			if (entry->FileLength <= entry->PrefixLength)
				return false;
			SIZE_T sizeToSearch = entry->FileLength - entry->PrefixLength;

			if (sizeToSearch != searchedFile.Size)
				return false;
			// 纯字符运算：前进 PrefixLength 个 WCHAR，比较 sizeToSearch 个字符
			return _wcsnicmp(entry->FilePath + entry->PrefixLength, searchedFile.Path, sizeToSearch) == 0;
		}
		return _wcsicmp(entry->FilePath, searchedFile.Path) == 0;
	};
```

修复后算一遍本文例子： `PrefixLength = 6` ， `sizeToSearch = 23 - 6 = 17` ，比较起点 `FilePath + 6` 正好落在 `\nidhogg_test.txt` 的开头反斜杠上，与卷相对名逐字符相等 → **命中**。注意 A 方案对 `\SystemRoot` 分支仍不生效（见 0x08 验证四）——那正是"为什么需要 B 方案"的证据。

### 6.3 B 方案：让内核直接给卷相对名 + 卷对象

核心思路： **不猜前缀、不拼字符串，问内核要答案。** `ProtectFile` 里打开文件后，不急着关句柄，而是：

```c
bool FileHandler::ProtectFile(_In_ WCHAR* path) {
	HANDLE fileHandle = NULL;
	PFILE_OBJECT fileObject = nullptr;
	...
	// ① 打开文件（保留句柄，不再是"打开后立刻 ZwClose"）
	status = ZwOpenFile(&fileHandle, GENERIC_READ, &attrs, &iosb, FILE_ANY_ACCESS, 0);
	if (!NT_SUCCESS(status))
		return false;

	// ② 从句柄拿 FILE_OBJECT，记下"卷设备对象"（消除跨卷误伤的关键）
	status = ObReferenceObjectByHandle(fileHandle, 0, *IoFileObjectType,
		KernelMode, reinterpret_cast<PVOID*>(&fileObject), NULL);
	...
	newEntry->VolumeDevice = fileObject->DeviceObject;   // 存卷

	// ③ 让内核返回"卷相对名"（\nidhogg_test.txt 这种），与钩子里见到的同层
	ULONG size = sizeof(FILE_NAME_INFORMATION) + (MAX_PATH + 1) * sizeof(WCHAR);
	PFILE_NAME_INFORMATION nameInfo = AllocateMemory<PFILE_NAME_INFORMATION>(size);
	status = ZwQueryInformationFile(fileHandle, &iosb, nameInfo, size, FileNameInformation);
	...
	RtlCopyMemory(newEntry->FilePath, nameInfo->FileName, nameInfo->FileNameLength);
	newEntry->FilePath[nameInfo->FileNameLength / sizeof(WCHAR)] = L'\0';
	newEntry->FileLength = nameInfo->FileNameLength / sizeof(WCHAR);
	ZwClose(fileHandle);
	...
}
```

`FileItem` 增加 `PDEVICE_OBJECT VolumeDevice` ； `FindFile` 增加一个 `PDEVICE_OBJECT` 参数（钩子把 `stack->FileObject->DeviceObject` 传进来），非精确匹配变成：

```c
	auto finder = [](_In_ const FileItem* entry, _In_ SearchedFile searchedFile) -> bool {
		if (!searchedFile.Exact) [[ likely ]] {
			// 卷必须一致：C 盘保护的文件，E 盘同名文件不误伤
			if (entry->VolumeDevice != searchedFile.VolumeDevice)
				return false;
			// 卷相对名直接全串比较，不再有任何前缀运算
			if (entry->FileLength != searchedFile.Size)
				return false;
			return _wcsnicmp(entry->FilePath, searchedFile.Path, searchedFile.Size) == 0;
		}
		return _wcsicmp(entry->FilePath, searchedFile.Path) == 0;
	};
```

这样 `\??\` / `\SystemRoot` / `\Device\HarddiskVolumeN` 三种输入都会经内核归一成同一种卷相对名，前缀问题从架构上消失。

> 配套改动： `SearchedFile` 结构体相应增加 `PDEVICE_OBJECT VolumeDevice` 字段，钩子调用 `FindFile` 时传入 `stack->FileObject->DeviceObject` 。

### 6.4 顺带修复：fullPath 保证 NUL 终止

修复前（ `FileHandler.cpp:96-106` ）：

```c
	fullPath.Length = stack->FileObject->FileName.Length;
	fullPath.MaximumLength = stack->FileObject->FileName.MaximumLength;
	fullPath.Buffer = AllocateMemory<WCHAR*>(static_cast<SIZE_T>(fullPath.MaximumLength), false);
	...
	RtlCopyUnicodeString(&fullPath, &stack->FileObject->FileName);
```

修复后：

```c
	fullPath.Length = stack->FileObject->FileName.Length;
	fullPath.MaximumLength = stack->FileObject->FileName.MaximumLength;
	// 修复：多分一个 WCHAR，并显式写终止 NUL，杜绝 wcslen 池越界读
	fullPath.Buffer = AllocateMemory<WCHAR*>(
		static_cast<SIZE_T>(fullPath.MaximumLength + sizeof(WCHAR)), false);
	...
	RtlCopyUnicodeString(&fullPath, &stack->FileObject->FileName);
	fullPath.Buffer[fullPath.Length / sizeof(WCHAR)] = L'\0';   // 无论原串是否自带 NUL，保证终止
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/60688eaf79300eea.webp)

* * *

## 0x07 稳定性与安全追问

### 7.1 为什么挂 ntfs 的 MajorFunction\[0\]，而不是 SSDT / minifilter？

| 方案  | 代价  |
| --- | --- |
| SSDT hook（ `NtCreateFile` ） | 被 PatchGuard 重点盯防，任何自修改都难以存活，Nidhogg 直接放弃这条路线 |
| **MajorFunction 钩子（本项目做法）** | 不用碰受保护的代码段，但改写驱动对象的分发表本身也会被 PG 的周期校验发现（README 已承认）；对卸载/并发 create 没有 I/O 管理器级生命周期保证，只能自己用 RundownProtection 兜底 |
| Minifilter（正规解） | 挂在文件系统栈上，能直接拿 `FLT_FILE_NAME_NORMALIZED` 规范化名 + 卷信息 + altitude 优先级，还能处理相对打开和 FileId 打开——代价是驱动框架完全不同，改动量超出"修一个 bug"的范围 |

一句话： **原项目的钩子选型在 rootkit 语境下是合理的（低调、不碰 SSDT），但它天然是"旁路"手段，正规做法是 minifilter——面试时能答出这个对比就是加分。**

### 7.2 PatchGuard 为什么盯上它？为什么挂调试器就不炸？

文件保护改的是 `\FileSystem\NTFS` 的 `DriverObject->MajorFunction` 表，而 PG 的周期检查会抽查关键内核结构（包括驱动对象分发表）。 **调试器附加期间 PG 的检查会被有意跳过** （微软要支持内核调试，无法同时运行 PG 校验），所以本文所有实验都要求先挂调试器再加载驱动；否则约 10 分钟内 `0x109` 蓝屏，不是驱动写坏了，是 PG 发现"表被改过"。

### 7.3 卸载路径为什么别乱动

原代码里钩子的卸载有两处： `RemoveFile` 在名单清空时 `UninstallNtfsHook` （ `FileHandler.cpp:350-353` ），析构函数里兜底卸载（ `FileHandler.cpp:14-24` ）。 `UninstallNtfsHook` 靠 `rundown.Complete()` 等待所有在途 IRP 离开钩子，而钩子入口 `AcquireRundown()` 挡住新进入者（ `FileHandler.cpp:74` 、 `194-231` ）——这套 RundownProtection 是 **挡并发卸载蓝屏** 的关键设施。 **本次修复只改"名单怎么存、怎么比"，绝不碰卸载与 rundown 的时序**，这是改动边界。

### 7.4 三个必被追问的问题（面试防守点）

1.  **`IRP_MJ_CREATE` 到达 NTFS 时， `FileObject->FileName` 里到底是什么？**
    -   普通打开：卷相对名（如 `\nidhogg_test.txt` ，以反斜杠开头）；
    -   相对打开（带 `RelatedFileObject` ）：只有剩余名，且 `RelatedFileObject` 非空；
    -   `FILE_OPEN_BY_FILE_ID` ：没有名字，名字匹配天然失效。
2.  **为什么 hook `ntfs` 的 `MajorFunction[0]` ，而不是 SSDT/ `NtCreateFile` ，也不是 minifilter？**  
    见 7.1 的对比表——SSDT 被 PG 盯死；MajorFunction 钩子不受 PG 直接保护但已被 README 记录会触发、且无生命周期保证；minifilter 能拿规范化名 + 卷信息 + altitude，是正规解。
3.  **按前缀剥成 `\Windows\x` 之后，E 盘上的 `\Windows\x` 也会被拦——这算 bug 吗？怎么补？**  
    算误报。卷相对名里没有卷信息，纯字符串匹配必然跨卷误伤；修法就是 B 方案的"存卷设备对象一起比"，或用 FileId / minifilter 的 `FltGetFileNameInformation` 。

* * *

## 0x08 修复后验证

> 前置：应用 0x06 的修复（先 A 后 B），重新编译加载。验证全程挂调试器 + DebugView。

### 验证一：type 被拒绝（核心验收）

```python
C:\> type C:\nidhogg_test.txt
Access is denied.
```

预期：命令返回错误 `Access is denied.`（cmd 的英文提示），文件内容 **不再** 输出。DebugView 里可见钩子命中日志（若加了日志）。

### 验证二：del 被拒绝

```python
C:\> del C:\nidhogg_test.txt
C:\nidhogg_test.txt
Access is denied.
```

预期： `del` 报 `Access is denied.`，文件仍在（ `dir` 确认存在）。

### 验证三：unprotect 后恢复（证明"拦"与"不拦"都可控）

```python
[Nidhogg :: Main]> file unprotect C:\nidhogg_test.txt
Removed protection from C:\nidhogg_test.txt

C:\> type C:\nidhogg_test.txt
hello nidhogg                            ← 恢复正常输出
```

预期： `RemoveFile` 走 `_wcsicmp` 全串匹配把条目摘掉，名单清空后 `UninstallNtfsHook` 卸钩——type 立刻恢复， **说明拦截与恢复两条路径都工作正常**。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9fa088a3e9d9126c.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/058ae2c8e5fad29c.webp)

### 验证四：\\SystemRoot 分支回归（A 方案 vs B 方案）

准备 `C:\Windows\Temp\nidhogg2.txt` ，执行 `file protect C:\Windows\Temp\nidhogg2.txt` （客户端会改写成 `\SystemRoot\Temp\nidhogg2.txt` ）：

-   **A 方案**： `type C:\Windows\Temp\nidhogg2.txt` **仍然能读** （ `\SystemRoot` 不是卷根，剥前缀后剩 `\Temp\...` 对不上 `\Windows\Temp\...`）—— **这是"为什么需要 B 方案"的活证据**；
-   **B 方案**： `type` 返回 `Access is denied.`（内核返回的卷相对名 `\Windows\Temp\nidhogg2.txt` 与名单全串相等）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45e6d1c9b015255e.webp)

### 验证五：跨卷不误伤（B 方案）

在 E 盘放一个同名文件 `E:\nidhogg_test.txt` （内容与 C 盘不同），保护 `C:\nidhogg_test.txt` 之后：

-   **A 方案**： `type E:\nidhogg_test.txt` 被误拦（卷相对名都是 `\nidhogg_test.txt` ，纯字符串比不出卷）——误伤；
-   **B 方案**： `type E:\nidhogg_test.txt` 正常输出（卷设备对象不同 → 放行）， `type C:\nidhogg_test.txt` 依旧 `Access is denied.`。

### 验证六：Verifier 下无越界读

```python
verifier /standard /driver nidhogg.sys    :: 目标机开启后重启
:: 反复 protect / type / unprotect / type 循环 20 轮
```

预期：无蓝屏，`!bugcheck` 为 0； `fullPath` 补 NUL 后 `wcslen` 不再越界。

### 修复前后对照表

| #   | 验证点 | 命令  | 修复前 | 修复后 |
| --- | --- | --- | --- | --- |
| ①   | 名单里有条目 | protect 两次 | 第二次失败（去重正常） | 同左（回归确认） |
| ②   | 读被拦 | `type C:\nidhogg_test.txt` | 输出内容 | `Access is denied.` |
| ③   | 删被拦 | `del C:\nidhogg_test.txt` | 删除成功 | `Access is denied.`，文件仍在 |
| ④   | 恢复可逆 | `file unprotect` 后再 `type` | —（本来就没拦） | 恢复正常输出 |
| ⑤   | `\SystemRoot` 分支 | protect `C:\Windows\Temp\x` 后 `type` | 放行  | A 方案仍放行；B 方案 `Access is denied.` |
| ⑥   | 跨卷误伤 | 保护 C:\\x 后 `type E:\x` | 放行（不拦） | A 方案误拦；B 方案放行（卷比对） |
| ⑦   | 池越界读 | Verifier special pool + 循环 | 偶发 0xC1/0x50 | 无蓝屏 |
