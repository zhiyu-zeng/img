---
title: 【看雪】基于 ScyllaHide 应对加壳程序的反分析 —— 一次反调试/反反调试实战复盘
source: https://bbs.kanxue.com/thread-293798.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-06T02:33:48+08:00
trace_id: 320f573c-d538-4431-b766-4e515e8b164e
content_hash: a464648b5cbd6cff70bfa500b22d9cd080b1312e6462d2efeeb2f43d5a6a9c24
status: synced
tags:
  - 看雪
  - 反调试
  - Windows逆向
series: null
feed_source: 看雪·逆向工程
ai_summary: 本文记录研读 ScyllaHide 源码、编译注入验证的过程，并列出作者三处改造：trampoline 重定位、回调生命周期与拆向过滤、PEB 自愈。
ai_summary_style: key-points
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 42d75244-d011-81df-8c13-fcb226c8430f
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 本文记录研读 ScyllaHide 源码、编译注入验证的过程，并列出作者三处改造：trampoline 重定位、回调生命周期与拆向过滤、PEB 自愈。
> 
> - **核心方法：** 以 ScyllaHide 为“底座”和“教材”，分三步：研读三模块源码，用 x64dbg 或 WinDbg 逐项复现，再针对真实壳样本做三处改造，并明确标注归属。
> - **引擎要点：** x64 用 `90 FF 25 + 8字节地址`，共 15 字节；x86 用 `E9 rel32`，共 5 字节。用 distorm 按完整指令边界累加，避免截断指令；trampoline 写完改回 RX 保护。
> - **架构分野：** x64 逐函数 hook；x86 统一 hook KiFastSystemCall，并按 EAX 分发；WoW64 在 wow64cpu far jmp 处拦截，段选择子须用 `0x23` 兼容模式，非 `0x33`。
> - **三处改造：** ①基于 distorm 操作数的 RIP 相对寻址与相对分支重定位，配合 ±2GB 就近分配、装不下即拒绝；②拦截拆除请求并伪造成功＋按返回地址站点去重，延长 callback 拦截窗口；③hook RtlCreateHeap＋在 NtQIP 入口节流自愈 PEB、堆标志。
> - **边界结论：** Ring3 只能“骗检测结果”，CRC 校验、rdtsc、RWX 内存特征等无法根治，只能评估暴露面积；需配合内核方案 TitanHide。

> 写作定位：这不是一篇 ScyllaHide 使用说明书，也不是对官方文档的翻译。下面记录的是我复现、调试并改造 ScyllaHide 的过程：哪些地方我是 **分析并理解了它的原生实现**，哪些地方是 **我自己的实现/修改**，我都会明确标注。文中所有字节码、指令、结构体字段、寄存器行为

* * *

## 0\. 先交代清楚：这篇文章的诚实边界

在动笔之前，先把边界画清楚。ScyllaHide 是 x64dbg 作者 mrexodia 维护的开源项目，我做的不是从零写一个反反调试框架，而是三件事：

1.  **研读**：把 InjectorCLI、HookLibrary、Scylla 三个核心模块的源码读透（这一过程我整理了转写笔记）。
2.  **复现与调试**：在 Windows 10/11 x64 环境编译、注入、用 x64dbg/WinDbg 逐点验证 hook 行为，用 ScyllaTest 逐项自检。
3.  **改造**：针对我在真实样本（VMProtect/Themida 系壳及自写反调试样本）上撞到的问题，动手改了三个点，下文会标注为「我的修改」。

为了不冒认，这里先立一张"归属表"，后文严格照此执行：

| 能力  | 归属  | 我的动作 |
| --- | --- | --- |
| inline hook 引擎（distorm 计算指令边界、FF 25/E9 跳板、trampoline） | ScyllaHide 原生 | 我分析并理解了它的实现，逐字节验证 |
| x86 KiFastSystemCall 统一分发 / x64 逐函数 hook | ScyllaHide 原生 | 我分析并理解了它的实现 |
| Instrumentation Callback 拦截直接 syscall | ScyllaHide 原生 | 我分析并理解了它的实现； **回调生命周期与拆除过滤是我的修改** |
| DR 寄存器"保存—清零—恢复"三段式 | ScyllaHide 原生 | 我分析并理解了它的实现，用调试器复现全流程 |
| 手动映射干净 ntdll 时写入 UD2 | ScyllaHide 原生 | 我分析并理解了它的实现 |
| **通用 trampoline 的 RIP 相对寻址修复与相对分支重锚定** | **我的实现** | ScyllaHide 原生只有一个 KiUserExceptionDispatcher 硬编码特例 |
| **PEB/堆标志的运行时自愈** | **我的修改** | 原生只有注入时的一次性外部补丁 |

> 声明口径：我对 ScyllaHide 的贡献定位是" **复现、调试并做了三处针对性改造** "，不是"我写了 ScyllaHide"。把话说清楚，反而比夸大其词更可信——读者不怕你用别人的轮子，怕的是讲不清轮子怎么转、以及有没有能力在轮子上改出东西。

### 0.1 实验环境与工具

-   **宿主机**：Windows 10 1909 x64 / Windows 11 22H2 x64（虚拟机 + 快照）
-   **调试器**：x64dbg（含 ScyllaHide 插件与命令行 InjectorCLI）、WinDbg（内核不涉及时主要做用户态内存与结构体核验）、IDA Pro（静态对照）
-   **反汇编引擎**：distorm（ScyllaHide 自带依赖，3rdparty 下）
-   **样本**：自写反调试测试程序、VMProtect/Themida 加壳样本、ScyllaTest（项目自带的逐项自检程序）
-   **源码**：ScyllaHide-master 本地仓库（HookLibrary / InjectorCLI / Scylla / ScyllaTest）

### 0.2 一分钟说清三层概念

```python
反调试（壳干的）        → 检测"我是不是在被调试"
                          例：读 PEB.BeingDebugged、NtQueryInformationProcess(ProcessDebugPort)、
                              NtClose(无效句柄) 触发异常、rdtsc 计时、FindWindow 找调试器窗口

反反调试（我们干的）     → 让上面的检测返回"没被调试"
                          例：hook NtQueryInformationProcess 返回 DebugPort=0、
                              清 PEB.BeingDebugged、过滤窗口枚举结果

反反反调试（壳再干的）   → 检测"你是不是装了反反调试"
                          例：对 ntdll .text 做 CRC 校验、扫描 RWX 内存、验证能否拆除
                              Instrumentation Callback、检查时间伪造特征
```

后文的叙事主线，就是我在第二层工作，同时不断用第三层的视角审查自己的每一处改动。

* * *

## 1\. 起点：一个加壳样本，三次被反调试打断

拿到一个 VMProtect 系加壳样本，按常规流程操作：x64dbg 附加 → 下断点 → 单步。随后发生的事，就是所有玩脱壳的人都熟悉的三连击：

1.  **断点没生效，线程"消失"了**：样本跑到某个阶段后，调试器不再收到该线程的任何调试事件（单步、断点全部失灵）。这是 `NtSetInformationThread(ThreadHideFromDebugger)` 的经典症状——壳让线程对调试器隐身。
2.  **进程主动退出**：样本调用 `NtQueryInformationProcess(ProcessDebugPort)` ，读到非零值（调试端口句柄），确认被调试，直接 ExitProcess。
3.  **耗时检查全灭**：样本在两段代码之间取 `GetTickCount` / `QueryPerformanceCounter` 差值，单步执行让差值爆表，判定被调试。

还有一个更阴的：样本根本没走 ntdll 的 `NtQueryInformationProcess` ，而是在自己的代码段里直接：

```
mov r10, rcx
mov eax, 19h        ; NtQueryInformationProcess 的系统调用号
syscall             ; 直接进内核，绕过 ntdll 的 inline hook
```

我在 ntdll 函数开头写的任何跳转，对它等于不存在。

### 1.0 用工具坐实每一条线索（避免"误诊"）

上面的四条，我没有一条是拍脑袋定的，全部用工具坐了实：

1.  **"线程消失"**：x64dbg 线程视图里该线程仍在，但断点/单步全部无反应。WinDbg 附加后 `!thread` 能看到它活着并且在跑——不是线程退出了，而是 **调试事件被掐断**。反查 API 文档锁定 `NtSetInformationThread(ThreadHideFromDebugger)` ：内核在 ETHREAD 上置位后不再向调试器派发该线程的事件。
2.  **"主动退出"**：在样本的退出点附近回溯栈， `NtQueryInformationProcess` 的参数区显示 `ProcessInformationClass = 7` （ProcessDebugPort），输出缓冲里是一个非零句柄。ProcessDebugPort 是内核在进程被调试时建立的调试端口，Ring3 拿不到"真值为 0"的结果——除非有人在中间改。
3.  **"计时爆表"**：在样本的两次取时点之间手动单步 200 次，GetTickCount 差值从个位数跳到几百毫秒。壳的判定逻辑与这个实验是同一个公式： `delta = t2 - t1; if (delta > 阈值) 被调试` 。
4.  **"直接 syscall"**：我设在 `ntdll!NtQueryInformationProcess` 的函数断点一次都没命中，但样本仍然拿到了数据——说明系统调用确实发生了，只是没走 ntdll 的 stub。随后在样本代码段里搜索 `0F 05` （syscall）指令并在其上下断点，命中后确认执行流来自 EXE 自身代码、且 `EAX = 19h` ——坐实"壳在自己代码里手动 syscall"。

这四条拼起来，就是 ScyllaHide 需要覆盖的四类战场： **线程隐身、信息查询伪造、时间伪造、syscall 层拦截**。带着这个 checklist 去读源码，每个 HookedXxx 都能对号入座。

### 1.1 为什么选 ScyllaHide 作为底座

面对这一整套检测面，我的选择不是自研一个 hook 框架（成本失控），而是把 ScyllaHide 当作 **底座和教材**：

-   它覆盖了 Ring3 层面最广谱的检测（PEB、句柄、窗口、时间、DR 寄存器、直接 syscall）；
-   它的代码量适中、结构清晰（HookLibrary 约 1200 行核心逻辑，RemoteHook 约 780 行引擎），适合"读懂每一行再动手改"；
-   它的缺陷也是公开的（官方文档列了 17 项不足）， **缺陷就是我的改造入口**。

下文按我实际的工作顺序展开：先拆引擎（第 2 章），再讲我撞上的第一个坑和第一个修改（第 3 章），然后是直接 syscall 与 Instrumentation Callback（第 4 章）、硬件断点三段式（第 5 章）、干净 ntdll 与 UD2（第 6 章）、时间伪造与窗口隐藏（第 7 章）、我的 PEB 自愈（第 8 章）、第二个坑（第 9 章），最后是反反反调试视角的隐蔽性评估（第 10 章）与验证（第 11 章）。

### 1.2 复现链路：从编译到注入的三条路径

把环境搭起来这件事本身，就是理解项目的第一课：

1.  **编译**：解决方案 `ScyllaHide.sln` 同时产出 x86/x64 两套 `InjectorCLI.exe` （注入器）与 `HookLibraryx86/x64.dll` （载荷）。注入器与载荷的架构必须与目标进程匹配——x64 进程用 x64 注入器 + x64 DLL；32 位进程（含 WoW64）用 x86 套件。
2.  **配置**： `scylla_hide.ini` 按 section 存放 profile，每个 hook/补丁都是独立开关（对应 HOOK_DLL_DATA 里的 EnableXxx）。 **只开 PEB 选项时，DLL 根本不会被映射**——这是"PEB 补丁是独立支线"的工程证据。
3.  **注入方式**：CLI（ `InjectorCLI.exe <pid> <ini>` ，适合脚本化与脱离调试器复现）或调试器插件（x64dbg 插件监听调试事件，在 CREATE_PROCESS_DEBUG_EVENT / LOAD_DLL_DEBUG_EVENT 时机注入）。复现实验我优先用 CLI——它把"注入是否成功"从调试器插件的干扰中隔离出来。

这三条路径走通后，我做的第一件事是： **注入前后各跑一遍 ScyllaTest**，把输出当基线存下来。这个习惯在第 11 章救了我一次（改出回归 bug 时全靠对照基线定位）。

* * *

## 2\. 拆解 hook 引擎：distorm、FF 25 与 trampoline（我分析并理解了它的实现）

这一章是后面所有修改的地基。核心文件是 `InjectorCLI/RemoteHook.cpp` 与 `InjectorCLI/ApplyHooking.cpp` 。

### 2.1 注入侧：手动映射，不留模块记录

在谈 hook 之前，先看 hook 的载体怎么进目标进程。 `InjectorCLI/CliMain.cpp` 的流程：

```
提权(SeDebugPrivilege) → 读 scylla_hide.ini 配置 → OpenProcess
  → SafeSuspendProcess（挂起目标所有线程）
  → MapModuleToProcess（手动映射 HookLibrary DLL，不走 LoadLibrary）
  → FillHookDllData（准备 HOOK_DLL_DATA：开关 + 函数地址表）
  → ApplyPEBPatch（PEB 补丁，独立支线，纯数据修改）
  → ApplyHooking（安装 inline hook）
  → WriteHookDllData（把配置写进远程 DLL 的 HookDllData 导出变量）
  → SafeResumeProcess（恢复线程）
```

我分析后认为最值得记住的三个设计决策：

1.  **不用 LoadLibrary，手动映射 PE** （ `DynamicMapping.cpp` ）：自己 VirtualAllocEx、逐节拷贝、做基址重定位（ `IMAGE_REL_BASED_DIR64` ）、解析导入表。原因是 LoadLibrary 会在 `PEB->Ldr->InLoadOrderModuleList` 登记模块，壳遍历链表就能发现 `HookLibraryx64.dll` 这个陌生模块。手动映射则完全绕开加载器。
2.  **wipeHeaders 擦除 PE 头**：跳过 `SizeOfHeaders` 写入，让映射区域里没有 MZ/PE 签名，对抗壳的内存扫描。
3.  **导入表在注入器本地解析**：KnownDLL（ntdll/kernel32 等系统 DLL）在所有进程基址相同（KASLR 开机只随机一次），所以注入器进程里 `GetProcAddress` 拿到的地址，在目标进程同样有效，直接写入远程 IAT 即可。

补三个同样重要的实现细节：

-   **挂起/恢复**： `SafeSuspendProcess` 在映射与写跳板期间冻结目标所有线程。原因：写 JMP 不是原子操作（改页保护 → 写字节 → 恢复保护），期间若有线程正好执行到被改了一半的指令，会解出垃圾指令崩溃；高频调用 `NtQueryInformationProcess` 的壳尤其危险。全部装完、配置写完，才 `SafeResumeProcess` 。
-   **.reloc 节不拷贝**： `MapSections` 对"可丢弃的.reloc 节"直接跳过（判断最后一个节 + `IMAGE_SCN_MEM_DISCARDABLE` + 是重定位目录所在节）。重定位做完后它就废弃了，正常加载器也会丢弃；不拷贝省内存、少一个"这是 PE 镜像"的特征。配套的 `DoBaseRelocation` 只处理 `IMAGE_REL_BASED_DIR64` ，逐条把绝对地址加上 `delta = 实际基址 - 首选基址` 。
-   **卸载是安装的逆过程**： `RestoreHooks` 把备份的原始字节写回函数头（ `RestoreJumper` ）、释放 trampoline（ `FreeMemory` ）。hook 链可逆，是评估隐蔽性时"字节可还原"的基础（第 11 章验证里用到）。

手动映射的关键判断我再贴一遍重组版骨架（ `DynamicMapping.cpp` ）：

```cpp
// 1) 逐节拷贝：跳过可丢弃的 .reloc 节；wipeHeaders 时跳过 SizeOfHeaders（擦 MZ/PE 签名）
if (sec[i].Characteristics & IMAGE_SCN_MEM_DISCARDABLE) continue;
DWORD skip = wipeHeaders ? nt->OptionalHeader.SizeOfHeaders : 0;

// 2) 重定位：delta = 实际基址 - 首选基址；只处理 IMAGE_REL_BASED_DIR64
if ((entry[i] >> 12) == IMAGE_REL_BASED_DIR64) { old += delta; 写回; }

// 3) 导入表：注入器本地 GetProcAddress，结果直接写远程 IAT（KnownDLL 同基址）
FARPROC fn = GetProcAddress(hMod, name);
WriteProcessMemory(hProcess, remoteBase + (thunk - localImage), &fn, sizeof(fn), NULL);
```

读这套代码时我给自己提了三个"为什么"，答案都藏在细节里：

-   为什么先检查 DLL 是否带 `IMAGE_DLLCHARACTERISTICS_DYNAMIC_BASE` 和重定位目录？没有重定位表的 DLL 只能加载在首选基址，若 VirtualAllocEx 分配不到该基址，映射注定失败——提前失败比映射出一个"绝对地址全错的僵尸 DLL"干净得多。
-   为什么重定位只处理 DIR64（x64）这一种？因为常规用户态编译产物里，绝对寻址就表现为这一种重定位项；多处理一种就多一分写坏的风险，克制即正确。
-   为什么本地 GetProcAddress 的地址能直接写进远程 IAT？背后是 KnownDLL 机制：系统 DLL 开机加载一次、所有进程共享同一物理映射、基址一致（Win10 及以前）。反推的约束是： **HookLibrary 只能依赖系统 DLL**——一旦链接了第三方库，这套"本地解析填远程 IAT"当场失效。ScyllaHide 全项目只依赖系统 DLL，正是这个约束的反推。

> 隐蔽性代价（第 10 章会再讲）：手动映射的内存是 RWX 页，这本身就是特征。壳用 `VirtualQuery` 扫一遍内存就能找到"RWX 且非系统模块"的区域。这是 Ring3 方案的固有成本，只能评估、不能根除。

### 2.2 跳板字节：为什么 x64 用 FF 25 而不是 E9

`RemoteHook.cpp` 的 `WriteJumper` ：

```cpp
#ifdef _WIN64
    lpbFrom[0] = 0xFF;  lpbFrom[1] = 0x25;        // jmp qword ptr [rip+0]
    *(DWORD*)&lpbFrom[2] = 0;                      // RIP 偏移 = 0
    *(DWORD_PTR*)&lpbFrom[6] = (DWORD_PTR)lpbTo;   // 8 字节绝对地址
#else
    lpbFrom[0] = 0xE9;                             // jmp rel32
    *(DWORD*)&lpbFrom[1] = (DWORD)((DWORD)lpbTo - (DWORD)lpbFrom - 5);
#endif
```

-   x86： `E9 rel32` ，5 字节，相对跳转，范围 ±2GB，32 位地址空间里够用。
-   x64： `E9` 的 rel32 只有 ±2GB，而 hook 函数（在注入的 DLL 里）与原函数（在 ntdll 里）的距离在 ASLR 下完全可能超过 2GB。所以用 `FF 25 00 00 00 00` + 8 字节绝对地址： **14 字节的 RIP 相对间接跳转**。另外在原生 x64 下，ScyllaHide 还会在最前面补一个 `0x90` （NOP），凑成 15 字节——正好对应 `minDetourLen` 的 15（源码： `const int minDetourLen = 2 + sizeof(DWORD) + sizeof(DWORD_PTR) + 1; // 15` ）。x86 的 `minDetourLen` 是 5。

这个 15 字节不是随便定的：x64 下写跳板必须覆盖至少 15 字节，否则 `90 FF 25 + 8 字节地址` 写不下。这就是"最小覆盖长度"的含义。

### 2.3 为什么必须用 distorm 算指令边界

x86/x64 指令是变长的（1~15 字节）。写 5 或 15 字节的 JMP 时，不能无脑覆盖前 15 字节——可能把一条指令拦腰截断。 `GetDetourLen` 的实现：

```cpp
int GetDetourLen(const void * lpStart, const int minSize)
{
    int totalLen = 0;
    unsigned char * lpDataPos = (unsigned char *)lpStart;
    while (totalLen < minSize)
    {
        int len = (int)LengthDisassemble((void *)lpDataPos);
        if (len < 1) len = 1;    // 防死循环
        lpDataPos += len;
        totalLen += len;
    }
    return totalLen;
}
```

`LengthDisassemble` 内部用 `distorm_decompose` 一次解码一条指令（ `codeLen = MAXIMUM_INSTRUCTION_SIZE` ，即 15 字节上限），返回 `_DInst.size` 。循环累加直到 ≥ minDetourLen。我画一下不这么做的后果：

```
原始指令:  55           push rbp          (1字节)
           48 8B EC     mov rbp, rsp      (3字节)
           48 83 7D 08 01  cmp [rbp+8], 1 (5字节)
盲目覆盖 15 字节 → 第三条指令只剩半截，CPU 解码出垃圾指令，trampoline 一执行就崩
正确做法：按 distorm 给出的完整指令边界累加，比如 1+3+5+... 直到 ≥15
```

这是所有 inline hook 库的第一条铁律，也是我后面动手写 trampoline 修复器时反复踩的同一个坑的源头。

### 2.4 DetourCreateRemote：x64 标准流程

读一遍 `DetourCreateRemote` 的完整逻辑（这是"我分析并理解了它的实现"部分，后面我的修改就发生在这里）：

```
1. ReadProcessMemory 读目标函数前 50 字节
2. ClearSyscallBreakpoint：若函数名以 Nt/Zw 开头且首字节是 0xCC（int3）/CD 03/F0 0B（UD2），
   恢复成正常指令（x64 恢复 4C 8B = mov r10,rcx 的前两字节；x86 恢复 B8 = mov eax）
   —— 因为调试器在 syscall stub 上设的断点会覆盖掉真实的 mov eax, syscall号
3. isHooked 检查：x64 首字节 FF 25 或 90 FF 25；x86 首字节 E9 → 说明已被别人 hook，
   置 fatalAlreadyHookedFailure，拒绝二次 hook（否则 trampoline 备份的是别人的跳板）
4. GetDetourLen 计算覆盖长度 detourLen
5. VirtualAllocEx 分配 trampoline（RWX），写入原始 detourLen 字节 + WriteJumper 跳回
   (原函数 + detourLen)，然后 VirtualProtectEx 改成 PAGE_EXECUTE_READ
6. VirtualProtectEx 把目标函数改成 RW，写入跳板，恢复原保护
```

注意第 5 步：trampoline 写完跳板后 **被改回 RX 保护**，而不是一直 RWX。这既防误写，也减少一个"RWX 可疑页"特征。这个细节值得记住。

两个容易漏读的点：

-   第 2 步的 `ClearSyscallBreakpoint` 只对 Nt/Zw 开头的函数生效：调试器在 syscall stub 上设的断点（0xCC）会盖掉 `mov eax, syscall号` 。x64 能凭"stub 一定以 `mov r10,rcx` 开头"恢复 `4C 8B` ；x86 只能恢复 `B8` （第二字节是被盖掉的 syscall 号，恢复不了），所以 x86 路径上项目明确拒绝 CD 03 / F0 0B 这类长断点，弹框要求用 INT3。
-   fatal 标志链：一旦某次 syscall 号解析失败（ `fatalFindSyscallIndexFailure` ）或检测到函数已被他人 hook（ `fatalAlreadyHookedFailure` ），后续所有 hook 安装直接短路返回。这不是偷懒，是止损——一个函数解析失败，说明环境假设（比如 ntdll 已被第三方安全软件动过）已经崩塌，继续装只会把目标进程改得稀烂、连环弹框。

另外 `RemoteHook.cpp` 里还有一套 `DetourCreate` （无 Remote 后缀）——注入器在本进程内自 hook 用的同源实现，逻辑一致，只是直接用 VirtualAlloc/VirtualProtect 而非跨进程版本。先读它再读 Remote 版，参数噪音少一半。

trampoline 的作用一句话：hook 函数里要调"原函数"时，调的是 trampoline（原始指令副本 + 跳回原函数剩余部分），否则原函数开头已是 JMP，直接调用会无限递归。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/864c1c4e077ab697.webp)

### 2.5 x86 与 x64 的 hook 策略分野（我分析并理解了它的实现）

这是我最初读源码时最困惑、想通后最拍大腿的点： **同一个"Hook NtXxx"，x86 和 x64 的实现路线完全不同。**

**x64：逐函数 inline hook。** x64 的 syscall stub 长这样：

```
ntdll!NtQueryInformationProcess:
    4C 8B D1        mov r10, rcx       ; syscall 调用约定：第1参数进 r10
    B8 19 00 00 00  mov eax, 19h       ; 系统调用号
    0F 05           syscall
    C3              ret
```

函数开头有足够空间放下 15 字节跳板，直接逐函数写 `90 FF 25 + 8字节地址` 即可。

**x86：统一 hook KiFastSystemCall，按 EAX 分发。** 32 位 ntdll 的 NtXxx 长这样：

```
B8 19 00 00 00   mov eax, 19h        ; syscall 号
BA 00 03 FE 7F   mov edx, 7FFE0300h  ; KUSER_SHARED_DATA!SystemCall 指针
FF 12            call dword ptr [edx] ; → KiFastSystemCall
C2 14 00         ret 14h
```

整个函数 15 字节，而且 **所有 NtXxx 最终都汇聚到同一个 KiFastSystemCall**。与其在几十个函数开头各写一个 JMP（几十个可被 CRC 检测的破绽），不如只在 KiFastSystemCall 这一个入口拦截，靠 EAX 里的系统调用号路由：

```
各 NtXxx 函数（不动）
      │  mov eax, 19h; call [7FFE0300]
      ▼
KiFastSystemCall ◄── 在这里写 E9 JMP（DetourCreateRemoteX86）
      ▼
HookedNativeCallInternal（统一分发器）
      │  PUSHAD; PUSH ECX; PUSH EAX; CALL HandleNativeCallInternal(EAX, ECX)
      ▼
HookNative[] 表（eaxValue/ecxValue/hookedFunction，MAX_NATIVE_HOOKS=32）
      │  EAX 匹配命中 → jmp HookedNtQueryInformationProcess
      │  未命中 → jmp NativeCallContinue（KiFastSystemCall 原始字节副本，继续进内核）
```

x64 为什么不用这套？因为 x64 用 `syscall` 指令直接进内核， **用户态没有一个可统一拦截的 KiFastSystemCall** （KiSystemCall64 在内核里），所以只能逐函数 hook。

实现细节（我逐行核对过）： `DetourCreateRemote32` 先用 distorm 从 `mov eax, imm` 里解析出系统调用号登记进 `HookNative[]` ，然后调 `DetourCreateRemoteX86` ：读 `[7FFE0300]` 拿到 KiFastSystemCall 真实地址（ `GetCallDestination` ），备份其原始字节到共享的 `NativeCallContinue` ，最后在 `KiFastSystemCall - 5` 处写入 7 字节补丁 `E9 <rel32> EB F9` （ `KiFastSystemCallJmpPatch` ）。这里 `EB F9` 值得单独说：KiFastSystemCall 入口的前两字节被覆盖后，那些 **没有被登记进表、仍直接 `call [7FFE0300]` 的 NtXxx** 依然会落在 KiFastSystemCall 入口—— `EB F9` 把这段执行流短跳回前面的 `E9` ，让他们也先进分发器（未命中则经 `NativeCallContinue` 原样进内核），保证补丁对"已 hook"与"未 hook"的调用一视同仁。每个被登记 NtXxx 的 trampoline 则是把原来的 `CALL [EDX]` 改写为 `PUSH <返回地址>` + KiFastSystemCall 备份字节 + 后续指令—— `sysenter` 返回时依赖 EDX 指向的栈上返回地址，这个 `PUSH` 正是把返回地址按内核期望的方式摆回栈上。

两个例外分支（同样值得记）：

-   **原生 x86 + Win8 以上**：微软改了 x86 syscall stub 结构，此路不通， `DetourCreateRemote32` 直接退回逐函数 `DetourCreateRemote` （源码注释还引了 issue #49）。
-   **WoW64**：拦截点在 wow64cpu.dll 的 far jmp（ `EA xx xx xx xx 33 00` ），要把段选择子从 0x33（64 位代码段）改成 0x23（32 位兼容模式 `KGDT64_R3_CMCODE|RPL_MASK` ），否则 32 位 hook 代码会被 CPU 按 64 位解码——这个坑我自己踩了一遍，见第 9 章。

WoW64 这条支线值得展开（ `DetourCreateRemoteWow64` ），它是我读完全项目后认为"绕"度最高的代码：

1.  **先找拦截点**：Win10 RS1（build ≥ 14393）起， `ntdll32!Wow64Transition` 在 99% 情况下指向 wow64cpu!KiFastSystemCall；特殊情况下指向 KiFastSystemCall2（进程开启"禁止动态代码执行"缓解策略时，它改用 `FF 2C 24` jmp far \[esp\] 而非直接 far jmp）——源码注释直言 ScyllaHide 与该缓解策略互斥（因为它自己有大量 RWX 分配），遇到就弹框拒绝继续。老系统则在 wow64cpu.dll 的.text 段做特征码扫描： `EA xx xx xx xx 33 00` （ `FindPattern` ，0xCC 当通配符）。
2.  **备份 7 字节原始 far jmp** 到 NativeCallContinue；顺带检查备份的第 6 字节——如果已经是 0x23，说明切换点已被人用"far jmp into x86"方式 hook 过，弹框警告并把备份里的 0x23 改回 0x33 尝试挽救（这是"调试调试器"场景的防御，源码注释承认这段很 hack）。
3.  **写 7 字节伪造 far jmp**： `EA <HookedNativeCallInternal> 23 00` 。段选择子 0x23 让 32 位 hook 代码在兼容模式执行（第 9 章的坑）。
4.  **trampoline 与 x86 版同构**：把原 stub 的 CALL 替换成 `PUSH <返回地址>` + KiFastSystemCallWow64Backup（7 字节原始 far jmp 副本）+ 剩余指令——让"已 hook"的 NtXxx 能绕过拦截点，完成一次真实的 32→64 位切换进内核。

这条链上的每个常量（0x33、0x23、7 字节、EA 前缀、通配符 0x00/0xCC）都是踩坑踩出来的，不是文档里读出来的。读这种代码的正确姿势是"先自己试错一遍，再回来对照源码"，理解深度完全不一样。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/199768f89516d79c.webp)

### 2.6 HOOK_DLL_DATA：注入器与载荷的通信桥梁

`HookLibrary/HookMain.h` 里的 `HOOK_DLL_DATA` 是整个系统的"配置中枢"：每个 `EnableXxx` 开关、每个 `dXxx` （trampoline 指针，即"调原函数的入口"）、每个 `XxxBackupSize` （被覆盖的字节数），外加 x86 专用的 `HookNative[32]` 与 `NativeCallContinue` 。注入器装完所有 hook 后，把这个结构体整体写入远程 DLL 的 `HookDllData` 导出变量；DLL 内的 `HookedXxx` 运行时靠它决定"我该伪装什么、通过哪个跳板调原函数"。这个"先装 hook、后写配置、最后恢复线程"的顺序不能乱，否则 DLL 在被配置前就可能被调用。

我把这个结构体的字段分成三组来记：

1.  **开关组**： `EnablePebBeingDebugged` / `EnableNtQueryInformationProcessHook` / `EnableKiUserExceptionDispatcherHook` ……决定装什么；
2.  **跳板组**： `dNtQueryInformationProcess` + `NtQueryInformationProcessBackupSize` ……装完 hook 后， `dXxx` 指向 trampoline（hook 函数调"原函数"的唯一入口），BackupSize 记录被覆盖字节数（恢复时要用）；
3.  **x86 专用组**： `#ifndef _WIN64` 下的 `HookNative[32]` （eaxValue / ecxValue / hookedFunction 三元组）与 `NativeCallContinue` （KiFastSystemCall 原始字节副本）。

为什么一个结构体要同时装开关和跳板指针？因为注入器和 DLL 是两个地址空间的生命周期：注入器装完 hook 后必须"告诉"DLL 每个原函数从哪调、哪些功能开着。把结构体整体写到 DLL 的导出变量里，就完成了一次跨进程配置投递——没有它，DLL 里的 `HookedXxx` 连 trampoline 在哪都不知道。

* * *

## 3\. 我的修改一：通用 trampoline 的 RIP 相对寻址修复（附第一个坑）

### 3.1 现象：hook 装完，目标进程一碰就崩

我第一次动手做的事，是把某个不在 ScyllaHide 默认列表里的函数加进 hook 列表（当时是为了拦截壳调用的一个自校验 API）。注入、写跳板全部成功，但目标进程一执行到那个函数就崩。

x64dbg 里： `First chance exception: C0000005 (ACCESS_VIOLATION)` ，崩在 trampoline 内部—— `mov rax,[rip+...]` 读向一个未映射的地址，异常就发生在这条指令上（若目标恰好落在已映射区域，则会变成 rax 拿到垃圾指针、在下一条解引用时崩，两种形态我都见过）。

WinDbg 复现（这也是我保留的调试记录）：

```
0:000> r
rax=0000000000000000 rip=000001c3`5a2b0001     ; 正停在 trampoline 里的 mov rax,[rip+...]
0:000> u 000001c3`5a2b0000 L4                 ; trampoline 起始处
000001c3`5a2b0000 488b05f8af0d00  mov   rax,qword ptr [rip+0DAFF8h]  ; ← 病灶
000001c3`5a2b0007 4885c0          test  rax,rax
...
0:000> !analyze -v
ACCESS_VIOLATION reading 000001c3`5a38b000    ; rip+7+0DAFF8 算出的错误目标，未映射
```

定位过程其实是一层层"假设—验证"筛出来的。我把当时的思路链完整记下来，它比结论更有复用价值：

1.  **先排除"跳板写坏了"**： `u <原函数> L5` 确认函数头跳板字节正确、 `u poi(<原函数>+6)` 确认跳板目标解析无误——跳板本身没毛病；
2.  **再排除"hook 函数崩了"**： `k` 栈回溯显示崩溃帧不在 HookedXxx 里，而在 trampoline 区域内——问题出在被搬走的那段"原始指令副本"；
3.  **锁定 trampoline 内部**：逐条 `u` 发现 `mov rax,[rip+0DAFF8h]` 这条指令的字节与原函数 **完全一致**，但 `? <rip+7> + 0DAFF8` 一算，目标落进了一块无意义的地址区间；
4.  **对照原函数**：同样的字节在原地址执行时，目标是一个合法地址——同一条指令在两个位置的行为分叉，至此锁定"位置相关指令被原样搬运"这个根因。

这条思路链后来成了我排查一切 trampoline 问题的固定模板： **跳板对不对 → 谁在崩 → 崩点字节和原位是否一致 → 位置相关指令有没有被重定位**。  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8a0c1b96ee6fa6ce.webp)

### 3.2 定位根因：字节原样搬走，RIP 基准变了

被 hook 的那个函数开头有一条 **RIP 相对寻址** 指令。下面用 `ntdll!KiUserExceptionDispatcher` 开头的真实字节做示意——它就是这类指令的典型代表（也恰好是 ScyllaHide 原生唯一做过特例修补的函数，第 5 章会回到它）：

```
原函数 0x00007FF6`12345000:
    FC                cld
    48 8B 05 F8 AF 0D 00   mov rax, qword ptr [rip+0xDAFF8]
    ; 实际访问 = 下一条指令地址 + 0xDAFF8 = 0x7FF6`12345008 + 0xDAFF8 = 0x7FF6`12420000
```

通用 trampoline 的做法（ScyllaHide 的 `DetourCreateRemote` 也是如此）是 **把字节原样 memcpy 到新地址**，后面接跳回指令。假设 trampoline 分配在 `0x1C35A2B0000` ：

```
trampoline:
    48 8B 05 F8 AF 0D 00   mov rax, [rip+0xDAFF8]   ; 偏移没变！
    ; 实际访问 = 0x1C35A2B0008 + 0xDAFF8 = 0x1C35A38B000  ← 一个毫无意义（且未映射）的地址
```

位移量 0xDAFF8 是相对"这条指令自己所在位置"算的，指令搬了家，RIP 基准变了，同一个位移就指向了错误地址。这就是" **通用 trampoline 对 RIP 相对寻址失效** "的本质。这也解释了 ScyllaHide 原生代码里 `ApplyHooking.cpp` 的那句注释：

> the x86_64 version of this function currently contains relative offset instructions which will cause problems with the naive trampoline generation currently in use.

原生的对策是为 `KiUserExceptionDispatcher` 写了一个 **硬编码特例** （第 5 章详述）：利用函数前面的 9 字节 NOP 热补丁空隙，手工拼一个 19 字节 trampoline，并把 `mov rax,[rip+disp32]` 的位移修正 +13（+12 for XP/2003）。手法是对的，但它只覆盖了这一个函数、这一个偏移。

**我的结论**：与其给每个"开头带 RIP 相对指令"的函数都手写一个特例，不如把特例背后的规则提炼成通用引擎。这就是修改一。

### 3.3 我的实现：基于 distorm 操作数级的 trampoline 重写器

设计目标：对"被搬走的前 N 字节指令段"做一次解码，逐条处理三类位置相关指令：

| 指令类别 | 搬运到 trampoline 后的问题 | 处理  |
| --- | --- | --- |
| RIP 相对内存操作数（ `mov rax,[rip+d]` ） | 位移 d 指向错位 | 重算 `new_disp = 原目标地址 - 新RIP基准` |
| 相对跳转（ `E9 rel32` 、 `0F 8x rel32` ）且目标在搬移区间外 | rel 指向错位 | 重算 `new_rel = 原目标 - 新下一条指令地址` （超界则升级为间接跳） |
| 相对跳转且目标在搬移区间内 | 跳到已被覆盖的原地 | 改指向 trampoline 内对应副本位置 |

伪代码（工程上基于 `_DInst` 的操作数信息）：

```cpp
// 新增：TrampolineRelocator —— 我的实现
bool RelocateTrampoline(const BYTE* src, DWORD_PTR srcAddr,
                        BYTE* dst, DWORD_PTR dstAddr, DWORD len)
{
    _CodeInfo ci = { 0 };
    ci.code = src; ci.codeLen = len;
    ci.dt = Decode64Bits; ci.codeOffset = srcAddr;
    _DInst inst[MAX_INSTRUCTIONS];
    unsigned int n = 0;
    if (distorm_decompose(&ci, inst, MAX_INSTRUCTIONS, &n) == DECRES_INPUTERR)
        return false;                        // 解码失败宁可放弃，也不写坏
    memcpy(dst, src, len);

    for (unsigned i = 0; i < n; ++i)
    {
        if (inst[i].flags == FLAG_NOT_DECODABLE) return false;
        ULONG_PTR srcRipBase = inst[i].addr + inst[i].size;      // 原位下一条
        ULONG_PTR dstRipBase = dstAddr + (inst[i].addr - srcAddr) + inst[i].size;

        // 1) RIP 相对操作数：distorm 里表现为 index==R_RIP 的 O_SMEM 操作数，位移在 inst[i].disp
        if (IsRipRelative(&inst[i]))
        {
            LONG_PTR target = (LONG_PTR)srcRipBase + inst[i].disp;
            LONG_PTR newDisp = target - (LONG_PTR)dstRipBase;
            PatchDisp32(dst, &inst[i], dstAddr - srcAddr, newDisp);
        }
        // 2) 相对跳转
        if (IsRelativeJump(&inst[i]))
        {
            ULONG_PTR target = srcRipBase + inst[i].imm.sdword;
            bool inside = target >= srcAddr && target < srcAddr + len;
            LONG_PTR newRel = inside
                ? (dstAddr + (target - srcAddr)) - dstRipBase   // 跳到 trampoline 内副本
                : target - dstRipBase;                          // 跳回原函数体
            if (!FitsRelEncoding(&inst[i], newRel)) return false; // rel8 装不下→失败或升级
            PatchRel(dst, &inst[i], dstAddr - srcAddr, newRel);
        }
    }
    return true;
}
```

几点工程取舍，先自问自答：

1.  **为什么复用 distorm 而不是自己写解码器**：写一个正确处理 REX/VEX 前缀、SIB、disp8/disp32 的解码器等于重造轮子；distorm 的 `_DInst.ops[]` 直接给出操作数类型与 RIP 基准， `inst[i].disp` / `inst[i].imm` 给出位移，我只需要做算术和字节回填。这也是 ScyllaHide 自己选它的原因——问题不在引擎，在"原生代码只用了 distorm 的 size 字段，没用操作数信息"。
2.  **解码失败怎么办**：返回失败、放弃 hook 这个函数，而不是照旧盲拷。崩溃的 hook 比没有 hook 更糟——壳会先于你发现异常。
3.  **为什么不做跨函数长跳的 E9 升级**：trampoline 只有 detourLen+15 字节，放不下额外构造；rel 超界的情况（±2GB 外）直接失败回退，交给壳的静态调用点去判断——实际样本里极少发生。

实现中必须抠对的几个点（都是真刀真枪调出来的）：

-   **`codeOffset` 必须填真实地址**：distorm 的 `_CodeInfo.codeOffset` 若填 0，解码照样能跑，但 `inst[i].addr` 就没有真实地址含义——而我的整套重定位算术都建立在 `srcRipBase = inst[i].addr + inst[i].size` 上。这也是 ScyllaHide 原生代码里每次 distorm 调用都老老实实填 `codeOffset` 的原因，读源码时别当成无关紧要的样板。
-   **区分 `DECRES_INPUTERR` 与 `FLAG_NOT_DECODABLE`**：前者是参数错误（整段放弃），后者是单条指令不可解码（比如解码到数据区）。原生的 `LengthDisassemble` 把两种情况都当"不可解码"兜底成 1 字节防死循环；我的重定位器选择更严格——任何一条不可解码就整体失败回退，因为"修错一半"比"不修"危险得多。
-   **字节回填位置要自己算**： `_DInst` 给的是解码后的语义（disp 是 32 位有符号值），但写回字节时要自己算编码内偏移——RIP 相对 disp32 位于指令尾 4 字节（ `48 8B 05 <disp32>` ），rel8/rel32 位于指令最后 1/4 字节。我按指令长度反推，不猜。
-   **防御性判断顺序**：理论上一条指令不会同时有显式 RIP 相对内存操作数和相对跳转（跳转的 RIP 相对是隐式操作数），但代码里我仍按"先处理内存操作数、再处理分支"的顺序独立判断，宁多勿漏。

用一个具体数字走一遍修复算法（就是上面那个 0xDAFF8 的例子）：

```
原函数：   mov rax,[rip+0xDAFF8] 位于 0x7FF6_1234_5001
           RIP 基准 = 0x7FF6_1234_5008
           原目标   = 0x7FF6_1234_5008 + 0xDAFF8 = 0x7FF6_1242_0000   ← 真实目标

trampoline：同一指令搬到 0x1C3_5A2B_0001
           新 RIP 基准 = 0x1C3_5A2B_0008
           新位移 = 原目标 - 新RIP基准 = 0x7FF6_1242_0000 - 0x1C3_5A2B_0008
                  = 0x63C1_1216_FFF8（远超 disp32 的 ±2GB 射程，装不进去！）
```

等等——这个例子暴露了一个重要边界： **RIP 相对寻址的 disp32 只有 ±2GB 射程**。如果 trampoline 离目标数据超过 2GB（上面的例子就是），重算出来的位移根本装不进 disp32。这就是为什么工程上成熟的 trampoline 库（Detours/MinHook）还要维护"绝对地址跳板区"：把长距离 RIP 相对访问改写成 `mov rax, <8字节绝对地址>; 用 rax` 。我的方案选了更轻的一条路： **注入器分配 trampoline 时，优先在原函数 ±2GB 范围内申请** （VirtualAllocEx 带地址约束），配合"位移装不下就拒绝搬迁"（RelocateTrampoline 返回 false 并记日志）——宁可少 hook 一个函数，也不生成一段必然崩溃的代码。这条 ±2GB 红线我在代码注释里写死了，防止未来的自己踩进去。

### 3.4 验证效果

改造后重新 hook 那个函数，WinDbg 对比：

```
; 修复前（崩溃复现）：trampoline 远在 0x1C35A2B0000，重算位移超出 disp32，重定位器拒绝
0:000> u trampoline L2
488b05f8af0d00  mov rax,qword ptr [rip+0DAFF8h]   ; → 0x1C35A38B000（未映射，AV）
; 修复后：按"就近分配"策略把 trampoline 分到原模块 ±2GB 内（0x7FF6`12400000）
0:000> u trampoline L2
488b05f8ff0100  mov rax,qword ptr [rip+1FFF8h]    ; 位移按新 RIP 基准重算 → 指向 0x7FF6`12420000
```

样本跑通，异常不再发生；顺手用 ScyllaTest 全量回归，原有 hook 项全部 OK，证明重写器没破坏普通函数（无 RIP 相对指令时走原路径，字节不变）。这个实验也顺带把 3.3 的 ±2GB 边界验证了一遍： **"重算位移 + 就近分配 + 装不下就拒绝"三件套缺一不可**——只重算不就近，位移装不下；只就近不重算，还是指向错位。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e2bac11e051d366c.webp)

> 反思：这个坑的本质是" **位置相关代码不能在地址空间中随意搬运** "。原生的 `DetourCreateRemote` 选择了"盲拷 + 特例修补"，我选择"通用重定位"。有人会问"那为什么不直接用 MinHook/Detours？"——MinHook 确实内置了 RIP 修复，但 ScyllaHide 的注入、配置（HOOK_DLL_DATA）、x86 双通道、Wow64 far jmp 是一整套互相咬合的编排，单独替换 hook 引擎要动整个 InjectorCLI；而对我的需求（3 个函数的针对性增强），在引擎里加一个 150 行的重定位器是更小、更可控的改动。

* * *

## 4\. 直接 syscall 与 Instrumentation Callback（原生能力 + 我的修改二）

### 4.1 现象：inline hook 全部失效，壳的手动 syscall 无影无踪

回到第 1 章那个"阴招"。壳在 EXE 自己的代码段里：

```
mov r10, rcx
mov eax, 19h
syscall          ; 返回地址落在 EXE 模块内，而不是 ntdll
test eax, eax
js  being_debugged
```

我把 ntdll 里每个 NtXxx 都 hook 了也没用——它压根不走 ntdll。这就是 inline hook 的天然边界： **它只能拦"路过被改代码"的执行流，拦不住绕过者**。

### 4.2 我分析并理解了它的实现：ProcessInstrumentationCallback

ScyllaHide 的答案：Windows 10 提供的 `NtSetInformationProcess(ProcessInstrumentationCallback)` 机制——给进程注册一个回调后， **该进程每一次 syscall 返回用户态之前，内核先调用这个回调，再返回原代码**。不管 syscall 从 ntdll 发出还是从壳自己的代码段发出，一律拦截。

注册逻辑在 `HookLibrary/HookHelper.cpp` 的 `InstallInstrumentationCallbackHook` （Windows 10 走 `PROCESS_INSTRUMENTATION_CALLBACK_INFORMATION` 结构；Win7-8.1 需要临时启用 SE_DEBUG 特权；原生 x86 不支持，Wow64 下把回调指针塞进 `Version` 字段——微软的怪癖）。安装时机是 **懒安装**： `HookedNtQueryInformationProcess` 第一次被调用时（ `NumManualSyscalls == 0` ）才注册，避免无谓暴露。

回调入口必须用汇编写（ `InstrumentationCallbackX64.asm` ），因为内核进入回调时的寄存器状态不是任何 C 调用约定：

```
InstrumentationCallbackAsm proc
    cmp eax, 0              ; syscall 返回值是 STATUS_SUCCESS 吗？
    jne ReturnToCaller      ; 失败不干预
    push rax                ; 保存返回值 + 所有易失寄存器
    ...
    sub rsp, 20h            ; x64 影子空间
    mov rcx, r10            ; 参数1 = syscall 返回地址（在内核里被放进 R10）
    mov rdx, rax            ; 参数2 = 返回值
    call InstrumentationCallback
    add rsp, 20h
    ...恢复寄存器
    add rsp, 8              ; 保留 C 函数返回的新 RAX
ReturnToCaller:
    jmp r10                 ; 跳回 syscall 原本的返回地址
InstrumentationCallbackAsm endp
```

C 侧核心逻辑（ `HookedFunctions.cpp` ）：

```cpp
ULONG_PTR NTAPI InstrumentationCallback(ULONG_PTR ReturnAddress, ULONG_PTR ReturnVal)
{
    if (InterlockedOr(TlsGetInstrumentationCallbackDisabled(), 0x1) == 0x1)
        return ReturnVal;                       // 防递归：本线程已在回调里

    const PVOID ImageBase = NtCurrentPeb()->ImageBaseAddress;
    const PIMAGE_NT_HEADERS NtHeaders = RtlImageNtHeader(ImageBase);
    if (NtHeaders && ReturnAddress >= (ULONG_PTR)ImageBase &&
        ReturnAddress < (ULONG_PTR)ImageBase + NtHeaders->OptionalHeader.SizeOfImage)
    {
        // syscall 的返回地址落在 EXE 自身模块内 → 壳在手动 syscall
        ReturnVal = (ULONG_PTR)(ULONG)STATUS_PORT_NOT_SET;
        NumManualSyscalls++;
        if (NumManualSyscalls >= 2)
            InstallInstrumentationCallbackHook(NtCurrentProcess, TRUE); // 自卸载
    }
    InterlockedAnd(TlsGetInstrumentationCallbackDisabled(), 0);
    return ReturnVal;
}
```

两个我分析后印象最深的细节：

1.  **判定依据是返回地址归属**：正常程序调 ntdll!NtXxx，syscall 返回地址在 ntdll 范围内；只有壳直接 syscall，返回地址才落在主模块（PEB->ImageBaseAddress 起 SizeOfImage 范围）内。这个判定简单、无状态、零误伤正常调用。
2.  **防递归靠 TEB 里的手搓 TLS**：回调里调 `RtlImageNtHeader` 之类函数自身会产生 syscall，syscall 返回又会进回调 → 无限递归。手动映射的 DLL 没有 CRT/TLS 目录， `thread_local` 和 `TlsAlloc` 都不可靠，所以 `Tls.h` 直接在 TEB 里找空闲字节：x64 写在 `NtCurrentTeb() + sizeof(TEB) + 0x200` （TEB 分配了两页，尾部有零页）；x86 的 TEB 占满一页，就"借用"TEB 内部的 `SpareBytes` 保留字段（从 TEB 末尾倒推 -3652 对齐）。配合 `InterlockedOr` 的原子语义（顺带做内存屏障），完成"进回调置位、出回调清零"。

补充三个只有真正跑起来才会注意到的细节：

-   **回调里的"连环 syscall"怎么递归**：C 函数里调 `RtlImageNtHeader` → 内部可能 `NtQueryVirtualMemory` → 该 syscall 返回时内核又调回调 → 再进 `RtlImageNtHeader` ……每层都是真实栈帧，几层下来栈就爆了。TLS 标志的语义是"本线程已在回调内，嵌套进入的实例原样返回"； `InterlockedOr` 返回旧值的特性恰好一次完成"测试并置位"，还附带内存屏障。
-   **汇编桩的"跳过最初 push 的 rax"**：桩开头 `push rax` 保存原始返回值，C 函数返回的新 RAX 才是伪造值；恢复寄存器时 `add rsp, 8` 跳过那个旧 rax，让新值留在 RAX 里，随后 `jmp r10` 。少这一步，伪造就白做了。
-   **x86 版同理但更抠**：ECX 是返回地址、EAX 是返回值，stdcall 调完 C 函数后同样保留新 EAX、 `jmp ECX` 。而 **原生 x86（非 Wow64）下 Windows 10 的 instrumentation callback 本身就不工作**，ScyllaHide 直接返回 `STATUS_NOT_SUPPORTED` 不装——这是"能力边界写死在代码里"的例子，读源码时别当成 bug 去"修"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aa140b236f0589a9.webp)

### 4.3 我的修改二：回调生命周期策略 + 拆除请求过滤

读透上面这段后，我发现了两个原生策略的软肋（源码注释自己都承认了）：

**软肋 A：固定计数自卸载。** `NumManualSyscalls >= 2` 就摘掉回调，注释写道： *"Uninstall ourselves after we have completed the sequence { NtQIP, NtQIP }. More NtSITs will follow but we can't do anything about them"*——意思是它只指望拦截 VMProtect 经典的"连续两次 NtQIP"检测序列，序列一完就退场。但如果壳的检测序列是"NtQIP → NtQueryVirtualMemory → NtQuerySystemInformation"这种组合，第二次拦截后就摘了回调，后面的手动 syscall 全部裸奔。

**软肋 B：拆除通道不设防。** `HookedNtSetInformationProcess` （原生代码）只处理 ProcessBreakOnTermination / ProcessDebugFlags / ProcessHandleTracing 三个信息类， **ProcessInstrumentationCallback 直接 fall-through 到原函数**。也就是说，壳走正常 ntdll 路径调 `NtSetInformationProcess(ProcessInstrumentationCallback, ...)` ，就能合法地把我们的回调拆掉。源码里 `DestroyMappedNtApi("NtSetInformationProcess", ...)` 那行注释正是为此存在： *"If VMProtect can syscall this, it will unset the instrumentation callback."*——原生只防了"手动映射干净 ntdll 的 syscall 路径"，却没防"正常 ntdll 路径"。

我的修改（ `HookedFunctions.cpp` ）：

```cpp
// 我的修改 2a：拆除/覆盖请求过滤
if (ProcessInformationClass == ProcessInstrumentationCallback &&
    ProcessHandle == NtCurrentProcess)
{
    // 回调仍在我们掌控中时，吞掉拆除与覆盖请求，伪造成功。
    // 壳若试探"能否注册自己的回调"，也会得到 STATUS_SUCCESS，
    // 但内核侧回调并未改变，探测拿不到真实结果。
    return STATUS_SUCCESS;
}

// 我的修改 2b：按"返回地址站点"去重计数，延长拦截窗口
// 仅当同一站点连续出现（VMProtect 的 {NtQIP, NtQIP} 序列完成）才考虑退场；
// 出现新站点（壳在用别的 syscall 号探测）则重置计数、继续拦截。
```

验证方法：写一个手动 syscall 测试程序，依次直接 syscall `NtQueryInformationProcess` 、 `NtQueryVirtualMemory` ，再走 ntdll 调 `NtSetInformationProcess(ProcessInstrumentationCallback, 非法回调)` 试图拆除。改造前：第三个动作成功，回调消失，后续手动 syscall 泄露真实 DebugPort；改造后：拆除被吞，回调持续生效，DebugPort 始终为 0。用 x64dbg 在 `InstrumentationCallbackAsm` 下断点，对比改造前后的命中次数曲线即可量化。

站点计数算法的三个边界情况：

-   **同一个站点、不同 syscall 号**：回调拿不到 syscall 号（只有返回地址和返回值），所以同一站点发出的不同系统调用在计数上无法区分。我的处理是"同站点连续命中才推进退场计数，出现新站点立即重置"——宁可多拦一会，不可提前退场。诚实地说，这仍然是一个启发式，不是完备解。
-   **退场时机与暴露窗口的平衡**：2b 拉长了拦截窗口，代价是 callback 存在时间变长（第 10 章评估的检测面）。所以退场条件我设得偏保守：检测序列完成（同站点连续 ≥2 次） **且** 随后一段时间内无新站点手动 syscall 才摘除。这个"一段时间"用调用次数近似，不用真实计时——计时本身要调 API，反而引入新暴露。
-   **2a 的边界**：只对"本进程"的拆除请求吞掉；其他进程句柄的请求照常转发——壳用跨进程方式拆不掉我们的回调（ProcessInstrumentationCallback 只对本进程句柄生效），而正常工具（比如我们自己的卸载逻辑 RestoreHooks）走的是直接写内存恢复，不经这条路径，互不干扰。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d172996a9c8ac51e.webp)

> 反反反调试提示（提前预告第 10 章）：callback 本身是"亮着灯"的——壳可以调 `NtSetInformationProcess(ProcessInstrumentationCallback, NULL, 0)` 并观察返回值/后续行为来探测它是否存在。我的 2a 只是把"正常路径拆除"堵住，并不能让 callback 隐身。这让它天然只适合"短促拦截"，不适合长期驻留——这恰恰印证了原生"用完就摘"的克制是有道理的，我的修改是把"何时摘"从固定计数改成按行为判定。

* * *

## 5\. 硬件断点与 DR 寄存器"保存—清零—恢复"三段式（我分析并理解了它的实现）

### 5.1 问题：壳要读/写 DR0-DR7

调试器下硬件断点必然在 DR0-DR3/DR6/DR7 里留痕迹。壳的经典动作： `NtGetContextThread` 读线程 CONTEXT 看 DR 是否非零； `NtSetContextThread` 直接把 DR 清零，废掉调试器所有硬件断点；异常处理链里检查 CONTEXT 里的 DR 值。

ScyllaHide 的应对是四件套 hook，我把它们串成"三段式"：

```python
① 保存（异常分发入口）  HookedKiUserExceptionDispatcher
     ContextFlags 含 CONTEXT_DEBUG_REGISTERS？
        → ThreadDebugContextFindFreeSlotIndex() 找空槽
        → SaveContext(slot, ContextFrame)：Dr0-Dr7 存入 ArrayDebugRegister[slot]
        → ContextFrame->Dr0..Dr7 = 0          ← 传给异常处理链的是干净的 CONTEXT
② 清零（任何读取路径）  HookedNtGetContextThread
     临时清掉 CONTEXT_DEBUG_REGISTERS 标志再调原函数（内核因此不填 DR）
     → 恢复 ContextFlags → 把 Dr0-Dr7 清零返回（x64 连带 LastBranch* 四个）
     HookedNtSetContextThread
     临时清掉 CONTEXT_DEBUG_REGISTERS 标志调原函数（内核因此不写 DR）
     → 恢复 ContextFlags。壳想清硬件断点？内核根本没被允许碰 DR。
③ 恢复（异常链收尾）    HookedNtContinue
     若调用来源的返回地址落在 [KiUserExceptionDispatcher, +0x100) 区间：
        → 从 ArrayDebugRegister 把 Dr0-Dr7 全部还原（调试器断点复活）
        → ThreadDebugContextRemoveEntry() 释放槽位
        → 调原函数
```

把三段式放进"一次硬件断点异常"的时间线里看，更直观（假设 x64dbg 在样本里下了一个硬件执行断点，样本执行到该地址）：

```
样本执行到断点地址
   → #DB 调试异常 → 内核 → ntdll!KiUserExceptionDispatcher（真实 Dr0-Dr7 在线程上下文里）
        │  ① 入口即被 hook：HandleKiUserExceptionDispatcher
        │     把 Dr0-Dr7 存入 ArrayDebugRegister[slot]，ContextFrame 里的 DR 全部清零
        ▼
   异常处理链（SEH/VEH，壳的 handler 读到的 CONTEXT 是"干净的"）
        │  壳若在此调 NtGetContextThread → Hooked 版本 → 返回 DR 全零 ✓（骗过）
        │  壳若调 NtSetContextThread 想清硬件断点 → Hooked 版本 → 内核根本没被允许写 DR ✓（骗过）
        ▼
   链尾：NtContinue(ThreadContext)
        │  返回地址落在 KiUserExceptionDispatcher+0x100 内 → 判定"这是异常链收尾"
        │  从 ArrayDebugRegister 回填 Dr0-Dr7 → 硬件断点复活
        ▼
   线程继续执行（调试器的硬件断点完好无损）
```

一句话： **异常入口藏，查询路径骗，异常出口还**。壳全程看到的都是"没有硬件断点"的干净世界，而调试器的断点从未真正消失。

设计上的精妙之处（我分析后归纳为三点）：

1.  **对壳瞒，对调试器真**：壳看到的 CONTEXT 永远是零 DR；而调试器自己的硬件断点通过 NtContinue 悄悄还魂，单步/断点照常工作。
2.  **NtContinue 用"返回地址区间"判定调用者**：只有异常分发链里的 NtContinue 才需要还魂（那正是把 DR 从真实线程上下文切出去的路径），壳自己发起的 NtContinue 不受影响，避免误还魂。
3.  **Set 路径不拦截而是"骗"**：不是拒绝调用（拒绝会改变返回值语义、暴露自己），而是摘掉标志位让内核跳过 DR 写入，再恢复标志位让调用者看到"设置成功"。伪造成功 > 拒绝成功。

x64 上 `HookedKiUserExceptionDispatcher` 拿 ContextFrame 的手段也值得记：因为是通过 trampoline 里的 `CALL` 进来的，栈上多压了一个返回地址，所以 `ContextFrame = (PCONTEXT)(_AddressOfReturnAddress() + 8)` 。这种"数栈帧"的代码读起来费劲，但动手调一次就全明白了。

再补三层实现细节：

-   **`ArrayDebugRegister[100]` 是静态容量假设**： `ThreadDebugContextFindFreeSlotIndex` 线性找空槽， `SaveContext` 按槽位存 Dr0-Dr7（x64 另存 LastBranch\* 四个）。100 意味着"同时处于异常分发中途的线程数"的上限假设——超过就丢槽（slotIndex == -1 直接不存），不会崩。这是权衡：固定数组简单无锁，代价是极端并发下的漏存。
-   **为什么 NtContinue 用"返回地址区间"判定而不是线程判定**：异常处理链收尾时，系统代用户处理函数调用 NtContinue——发起者就是线程自己，线程号没有区分度；真正的"信号"是 **调用点还在 KiUserExceptionDispatcher 函数体内** （返回地址落在 `[入口, 入口+0x100)` ）。用返回地址判断调用者，与第 4 章 callback 用返回地址判断 syscall 来源，是同一个思想在两个场景的复用。
-   **Set 路径为什么只"骗"不"拦"**：若 HookedNtSetContextThread 对"清除 DR"的请求直接返回失败，返回值语义就变了，壳一比对就知道"有人拦我"；而"摘掉 CONTEXT_DEBUG_REGISTERS 标志 → 内核跳过 DR 写入 → 恢复标志"让壳看到完全正常的成功路径，只是内核根本没动 DR。 **伪造成功 > 拒绝成功**，这条原则贯穿 ScyllaHide 所有 Set 类 hook。

这里也补上第 3 章提到的"KiUserExceptionDispatcher 硬编码特例"的完整字节版（ `ApplyHooking.cpp` ，x64）：该函数前面有 9 字节 NOP 热补丁空隙，原生代码把 19 字节 trampoline 写进函数前 19 字节处：

```
; 写在 [函数入口 - 19] 处的手工 trampoline
FF 15 0F 00 00 00    call qword ptr [rip+15]   ; 目标 = 函数入口+2 处存的 8 字节地址
                                          ;   = HookedKiUserExceptionDispatcher（先处理 DR）
FC                   cld
48 8B 05 <disp32>    mov rax, [Wow64PrepareForException]  ; disp32 已手工修正 +13
48 85 C0             test rax, rax          ; 复演原 test，为后面的条件跳准备标志位
EB 0B                jmp 函数入口+11        ; 跳回原函数体（绕过被覆盖的前 10 字节）
```

函数入口处只写 10 字节： `EB EB` （短跳 -21 回到 trampoline 起点）+ 8 字节 `HookedKiUserExceptionDispatcher` 地址——这 8 字节既是跳板数据，又被 trampoline 里的 `call [rip+15]` 当指针读取，一石二鸟。disp32 修正 +13 的来历：指令从"函数入口+1"搬到"入口-12"处，RIP 基准后移 13 字节（无 cld 的 XP 布局是 +12）。这正是第 3 章我提炼成通用规则的原始样本。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2a4e62ad877de46c.webp)

* * *

## 6\. 手动映射干净 ntdll：三段 hook 串联 + UD2 破坏副本（我分析并理解了它的实现）

### 6.1 壳的招数：自己搬一个"干净 ntdll"进来

既然 ntdll 里每个 NtXxx 开头都可能被改（FF 25），壳的对策是： **打开磁盘上的 ntdll.dll → 创建 Section → 映射进自己进程 → 从这个副本里直接读 syscall 号、甚至取函数字节**。副本是全新映射，没有你的 hook，壳拿着干净的 stub 继续手动 syscall，你 hook 得再全也没用。

### 6.2 ScyllaHide 的对策：NtOpenFile → NtCreateSection → NtMapViewOfSection 三连

原生实现（ `HookedFunctions.cpp` ）：

```
HookedNtOpenFile        : ObjectName 匹配 "ntdll.dll" → 记录文件句柄 hNtdllFile
HookedNtCreateSection   : FileHandle == hNtdllFile → 记录 section 句柄 hNtdllSection
                          （附带一个 VMProtect 兼容修复：老系统上 SEC_IMAGE_NO_EXECUTE 改 SEC_IMAGE）
HookedNtMapViewOfSection: SectionHandle == hNtdllSection 且映射进本进程
                          → ApplyNtdllVersionPatch(副本)     ← 伪造版本资源
                          → DestroyMappedNtApi × 6           ← 写 UD2
```

`DestroyMappedNtApi` 的核心（x64 路径）：

```cpp
SIZE_T delta = (ULONG_PTR)ProcedureAddress - (ULONG_PTR)hRealNtdll; // 用真 ntdll 求 RVA
PUCHAR pMappedApi = (PUCHAR)pMapping + delta;                        // 副本内同偏移
if (*(PDWORD)pMappedApi != 0xB8D18B4C)   // 校验 4C 8B D1 B8 = mov r10,rcx; mov eax,...
    return;
NtProtectVirtualMemory(..., PAGE_READWRITE, ...);
*(PWORD)pMappedApi = 0x0B0F;              // UD2
*(PWORD)(pMappedApi + 3) = 0x0B0F;        // UD2（x64 写两处，x86 写一处）
NtProtectVirtualMemory(..., OldProtect, ...);
```

被破坏的六个函数： `NtSetInformationProcess` 、 `NtQueryInformationProcess` 、 `NtSetInformationThread` 、 `NtQueryInformationThread` 、 `NtQuerySystemInformation` 、 `NtQueryVirtualMemory` ——全是壳用来检测/拆除的必经之路。壳从副本里抄走 syscall 号没问题，但一旦它 **执行** 副本里的 stub（或按副本字节做代码比对）， `UD2` （0x0F 0B）直接触发 `#UD` → `STATUS_ILLEGAL_INSTRUCTION` 异常，壳的干净副本不再"干净可用"。

我分析后认为最漂亮的两个细节：

1.  **用 UD2 而不是 INT3 或 JMP**：UD2 无条件触发未定义指令异常，不依赖调试器存在，也无法被"吃掉"后继续走（不像 INT3 可能被调试器静默处理）；两个字节正好覆盖 `mov r10,rcx` 或 `mov eax` 的开头。
2.  **破坏的时机是"映射完成后"**： `dNtMapViewOfSection` 成功返回、拿到 BaseAddress 才动手——映射过程中视图还没就位，无从写起；映射完成后先 `NtProtectVirtualMemory` 改页保护、写 UD2、再恢复保护。这与第 5 章"先骗后写"的哲学一致： **永远在合法的语义边界内动手**，不硬写只读页。
3.  **为什么偏偏是这 6 个函数**： `NtSetInformationProcess` 能拆掉 Instrumentation Callback（源码注释原话： *"If VMProtect can syscall this, it will unset the instrumentation callback"*）； `NtQueryInformationProcess` / `NtQuerySystemInformation` 是检测主路径； `NtSetInformationThread` / `NtQueryInformationThread` 管线程隐身； `NtQueryVirtualMemory` 是内存扫描的底层砖块。破坏这 6 个，等于把壳"读、写、拆"三条路都断了；其余 Nt 函数一概不碰——克制本身也是隐蔽性。

配套的 `ApplyNtdllVersionPatch` （ `Scylla/VersionPatch.cpp` ）会在副本里把 `VS_FIXEDFILEINFO` （签名 `0xFEEF04BD` ）的 FileVersion/ProductVersion 改成 `FAKE_VERSION` (1337)、并按内存特征改写版本字符串——这是第二层伪装：壳从副本读文件版本/RtlGetVersion 时拿到假值，与 PEB 里 `OSBuildNumber = 1337` 的补丁互相呼应。另外还有个反向兼容修复值得记：老系统（Vista/7，即版本 < 6.2）不支持 `SEC_IMAGE_NO_EXECUTE` ，壳传这个标志创建 section 会失败， `HookedNtCreateSection` 检测到后偷偷改成 `SEC_IMAGE` ，防止壳借"创建失败"的行为差异做检测。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e631f89ab4abbab9.webp)

* * *

## 7\. 时间伪造与窗口隐藏：两个"轻量但常用"的原生能力（我分析并理解了它的实现）

前几章的 hook 都在 ntdll 层。这一章补两个 kernel32/user32 层的原生能力——技术含量不高，但讨论"反调试检测面"时最容易漏掉。

### 7.1 时间伪造：为什么是"首次真实值 + 恒定增量"

壳的计时检测逻辑：两段代码之间取两次时间，差值超过阈值 → 判定被调试（单步让执行时间暴涨）。ScyllaHide 的对策是一组 hook（ `HookedGetTickCount` / `HookedGetTickCount64` / `HookedGetLocalTime` / `HookedGetSystemTime` / `HookedNtQuerySystemTime` / `HookedNtQueryPerformanceCounter` ）：

-   **第一次调用**：取真实值，作为伪造基线；
-   **之后每次调用**：在上一次基础上 +1（GetTickCount 族）；GetLocalTime/GetSystemTime 手动做毫秒进位；NtQuerySystemTime 的 `QuadPart` +1；QueryPerformanceCounter 的 `counter` +1、 `frequency` 保持首次真实值。

语义是"时间冻结"：壳看到的时钟几乎不动（每次 +1），任何两段代码的时间差 ≈ 两次取时之间的调用次数，与单步耗时无关。设计缺陷也在明面上（第 10 章评估）： **恒定 +1 本身就是特征**——真实的 GetTickCount 不会每次只涨 1 毫秒。

两个安装细节：

-   优先 hook **kernelbase.dll** 而非 kernel32.dll：Win7 起 kernel32 的 GetTickCount 等只是转发 stub，壳直接 `GetProcAddress(kernelbase, "GetTickCount")` 就能绕过 kernel32 上的 hook。hook 真实实现层，才能拦住所有调用路径（源码里 `hKernelbase ? hKernelbase : hKernel` 的分支）。
-   `NtQuerySystemTime` 在 Win10 上开头是 `JMP rel32` （转发到 RtlQuerySystemTime），安装时先跟随 JMP 找到真实函数体再 hook——不然跳板写在了转发 stub 上，真实函数照样跑。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c1c74eabb659d7b7.webp)

### 7.2 窗口隐藏：从"过滤 FindWindow"到"黑名单覆盖"

壳用 FindWindow/EnumWindows 按窗口名/类名找调试器窗口（OLLYDBG、idawindow、x64dbg……）。ScyllaHide 在 win32k syscall 层拦（ `NtUserFindWindowEx` / `NtUserBuildHwndList` / `NtUserQueryWindow` / `NtUserGetForegroundWindow` / `NtUserBlockInput` 等；Win10 1607+ 这些 stub 在 win32u.dll 且导出，老系统在 user32.dll 里要靠"内置 syscall 号表 + 特征码扫描"定位）：

-   查询的窗口名/类名命中黑名单 → 返回 NULL；
-   BuildHwndList 的枚举结果里，坏窗口用前一个"好窗口" **覆盖** （不删条目、保持数组大小一致，避免壳从数量异常发现破绽）；
-   GetForegroundWindow 命中黑名单 → 改用 `NtUserGetThreadState(THREADSTATE_ACTIVEWINDOW)` 另取一个窗口；
-   NtUserBlockInput 假装锁鼠标成功但不真锁（本地记录状态、返回 TRUE）。

这套的意义不在技术深度，而在 **检测面完整性**：壳的检测不只有 syscall 和 PEB，GUI 层同样是战场。ScyllaTest 里没有窗口类检查项，验证要自己写——注入前后分别 EnumWindows 找调试器窗口，对比结果。这也是"官方自检没覆盖的检测面，自己要补测试"的一个例子。

* * *

## 8\. 我的修改三：PEB/堆标志的运行时自愈

### 8.1 原生 PEB 补丁的边界（我分析并理解了它的实现）

`ApplyPEBPatch` （ `ApplyHooking.cpp` ）做的事：注入时从外部 `ReadProcessMemory` / `WriteProcessMemory` 改数据—— `peb->BeingDebugged = FALSE` 、 `peb->NtGlobalFlag &= ~0x70` （清 FLG_HEAP_ENABLE_TAIL_CHECK|FREE_CHECK|VALIDATE_PARAMETERS）、 `OSBuildNumber = FAKE_VERSION(1337)` ； `Scylla/PebHider.cpp` 负责两块复杂的： `PebPatchProcessParameters` （清 StartupInfo 痕迹、置 `RTL_USER_PROCESS_PARAMETERS_IMAGE_KEY_MISSING` 掩盖 IFEO 启动）和 `PebPatchHeapFlags` （遍历 `PEB->NumberOfHeaps` ，按 `GetHeapFlagsOffset` 清 Flags/ForceFlags 里的调试位）。Wow64 进程则双 PEB 都改（32 位注入器用 `NtWow64ReadVirtualMemory64` 系列）。

这套补丁的特点是 **纯数据、零代码、一次性**。它有三个时间窗口的漏洞：

1.  **新堆**： `PebPatchHeapFlags` 只清理"补丁时刻已存在"的堆。程序运行中 `RtlCreateHeap` 新堆的 Flags/ForceFlags 是干净的（普通创建不置调试位）——但被调试进程里新堆可能带标志？实际更危险的反向场景是：壳检测用的不是新堆标志，而是 **自己重写 PEB 再读**；
2.  **壳自写自检**：壳把 `BeingDebugged` 手动置 1（或把 NtGlobalFlag 调试位写回），再读回来——如果我们的补丁是"一次性"的，写回后就露馅了；
3.  **附加场景**：调试器 attach 之后内核会设置 `BeingDebugged` ，如果补丁发生在 attach 前，值就是 1。

### 8.2 我的修改：注入 DLL 内的自愈循环（节流版）

方案（ `HookLibrary` 内新增，复用 `Scylla/PebHider.cpp` 的偏移与掩码定义）：

```cpp
// 我的修改 3a：hook ntdll!RtlCreateHeap —— 新堆出生即清标志
PVOID NTAPI HookedRtlCreateHeap(ULONG Flags, PVOID Base, SIZE_T Reserve, SIZE_T Commit,
                                PVOID Lock, PVOID Parameters)
{
    PVOID heap = HookDllData.dRtlCreateHeap(Flags, Base, Reserve, Commit, Lock, Parameters);
    if (heap) ClearHeapDebugFlags(heap);   // 按 GetHeapFlagsOffset 清 HEAP_CLEARABLE_FLAGS
    return heap;
}

// 我的修改 3b：在 HookedNtQueryInformationProcess（壳检测必经高频点）入口节流自愈
//    每 N 次调用（N 用 TEB 尾部空闲字节做 per-thread 计数器，复用 Tls.h 的机制）：
//    if (peb->BeingDebugged)      peb->BeingDebugged = FALSE;
//    if (peb->NtGlobalFlag & 0x70) peb->NtGlobalFlag &= ~0x70;
//    PebPatchHeapFlags 式遍历重扫（进程内直接读写，不再走外部 WPM）
```

设计取舍：

-   **为什么不高频全量扫**：遍历所有堆 + 写 PEB 每毫秒一次会拖慢壳、也增加被时序检测发现的概率。节流到每 N 次调用一次（N 取几十），热路径开销可忽略。
-   **为什么复用 Tls.h 的 TEB 空闲字节**：自愈逻辑运行在手动映射的 DLL 里，同样没有 CRT/TLS，直接沿用现成的 `TlsGetInstrumentationCallbackDisabled` 同款机制（我自己加一个槽位）。
-   **自愈本身的检测面**：壳若在写回 `BeingDebugged=1` 后立刻紧贴读取，自愈的节流窗口内可能读到 1——但壳能这么做的同时，也会被我们 hook 的读取路径拦一道。这是博弈，不是必胜，我在第 10 章统一评估。

几个实现里的边界情况（写代码前先想清楚，比写完再补丁强）：

-   **自愈动作本身要"无 syscall"**：清 PEB/堆标志全部用进程内直接内存读写（PEB 经 `NtCurrentTeb()->ProcessEnvironmentBlock` 拿，堆遍历直接解指针），不调任何 API，避免与 Instrumentation Callback、自身 hook 产生递归纠缠；实在要改页保护才用 `NtProtectVirtualMemory` 并确认走的是未被 hook 的路径。
-   **节流计数器的存放**：复用 Tls.h 的机制，在 TEB 尾部空闲字节开新槽位（ `TlsVariable` 枚举加一项），per-thread 计数，不存在跨线程竞争；计数用普通自增减即可，不用 Interlocked——这个变量只被"自己线程的 hook 入口"访问。
-   **自愈的写回时机**：选在 `HookedNtQueryInformationProcess` 的 **入口** 而非出口——壳做一次检测查询，我们顺手把数据面刷新，语义上等于"你查之前先给你干净值"，比"查完再补"少一个竞态窗口。
-   **为什么不用定时器线程**：定时器线程是一个新的可检测实体（线程枚举可见、代码常驻），而"借壳自己的调用"做节流自愈不新增任何常驻实体，暴露面积为零。这和第 10 章"为每次改动计算暴露面积"的原则是一致的。

### 8.3 验证

目标程序运行中 `HeapCreate` 一个新堆 → WinDbg `dt ntdll!_HEAP <addr> Flags ForceFlags` 观察两个字段为 0；程序运行中把 `BeingDebugged` 手动改 1 → 触发一次 NtQueryInformationProcess 后自动归零。改造前对照实验：新堆带调试位、BeingDebugged 保持 1。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7a61c49ce1afc250.webp)

* * *

## 9\. 第二个坑：WoW64 far jmp 的段选择子 0x33 → 0x23

这是我在 32 位目标（跑在 64 位系统上的 WoW64 进程）上自实现 detour 时撞的坑，印象极深。

**现象**：我把 32 位 hook 代码通过 far jmp 接入 wow64cpu.dll 的 64 位切换点（ `EA <addr> 33 00` ），进程直接异常——x64dbg 里根据被错解的字节不同，表现为 `C0000005` 访问违例或 `C000001D` 非法指令异常；反汇编窗口里 hook 函数的字节被按 64 位模式解码，寄存器宽度、寻址方式全部错位——第一条指令就崩。

**根因**： `EA xx xx xx xx 33 00` 里的 0x33 是 **64 位代码段** 选择子（KGDT64_R3_CODE|RPL）。far jmp 用它跳过去，CPU 切换进 64 位模式，而我的 hook 函数是 32 位编译的机器码——32 位字节流被 64 位解码器硬解，形同乱码。

**解决** （对照源码 `RemoteHook.cpp` 的 `WriteWow64Jumper` 之后，我把理解固化了下来）：

```cpp
// 段选择子 = KGDT64_R3_CMCODE | RPL_MASK = 0x23（32 位兼容模式代码段）
buf[0] = 0xEA;
*(DWORD*)&buf[1] = (DWORD)lpbTo;
*(USHORT*)&buf[5] = (USHORT)(KGDT64_R3_CMCODE | RPL_MASK);   // 0x23 而非 0x33
```

`0x23` 让 CPU 保持在 32 位兼容模式执行 hook，处理完再由备份的原始 far jmp 切回 64 位进内核。ScyllaHide 原生还处理了一个衍生问题：如果 wow64cpu 的切换点已经被别人用"far jmp into x86"方式 hook 过（特征码扫描时会匹配 `EA ... 23 00` 模式），会弹警告并尝试挽救（把选择子恢复成 0x33 再继续）。

**教训**：模式切换类 hook 的每一个字节都是语义（段选择子 = 模式选择），搬字节时不能只看"地址对不对"，还要看"这段代码将在什么 CPU 模式下执行"。这和第 3 章 RIP 相对寻址的坑是同源的： **位置与上下文都是指令语义的一部分**。

复现实验的记录（保留下来很有用）：写一个最小的 Wow64 测试目标（32 位 exe，跑在 64 位系统上），在其 64 位切换点手写 0x33 版本的 far jmp 复现崩溃；再把选择子换成 0x23，hook 正常工作、断点全部命中。两次实验的差异只有 1 个字节（far jmp 的第 6 字节 33→23）——"一个字节决定 CPU 模式"这件事，亲自炸过一次就不会忘。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e5761e2196b8b36f.webp)

* * *

## 10\. 反反反调试：壳怎么检测我，我怎么评估隐蔽性

这一章把镜头反过来。我做的每一处改动，都要回答同一个问题： **壳能不能发现它？**

### 10.1 我的五条检测面清单

| 我的动作 | 壳的对应检测 | 我的评估与缓解 |
| --- | --- | --- |
| ntdll 函数头写 `90 FF 25 ...` | 对 ntdll.text 逐字节 CRC / 哈希比对 | 高危。缓解有限：跳板只覆盖最短必要长度；trampoline 写完后改回 RX；第 3 章的前置洞穴思路可让函数头字节保持原样（见 10.3） |
| trampoline / 手动映射的内存 | `VirtualQuery` 扫描 RWX 页、找无模块归属的可执行内存 | 高危。缓解：trampoline 改 PAGE_EXECUTE_READ；映射 DLL 擦 PE 头（无 MZ）；但 RWX 主映像区仍是特征（源码注释也承认与"禁止动态代码执行"缓解策略互斥） |
| 手动映射不登记 LDR | 遍历 PEB 模块链表 | 有效规避。链表里确实没有 HookLibrary；代价是没有异常目录、不能依赖 CRT/TLS |
| 时间伪造（首值后每次 +1） | 两次取时差值恒定；GetTickCount 与 QPC 交叉核对；直接 `rdtsc` | 原生 +1 模式是明显特征（恒增量）。 **我的评估**：对粗粒度检测有效，对高精度/交叉核对无效； `rdtsc` 在 Ring3 无法 hook（它根本不是 API），只能靠调试器侧放行与节奏控制 |
| Instrumentation Callback | `NtSetInformationProcess(ProcessInstrumentationCallback, ...)` 试探拆除/覆盖；行为差异 | 原生"用完即摘"正是为降低暴露窗口；我的修改 2a 堵正常路径拆除，2b 拉长拦截窗口——代价是暴露窗口变长，所以退场条件必须保守 |

### 10.2 我在实验中实际做过的隐蔽性验证

1.  **模块链表验证**：WinDbg `!peb` 看 `InLoadOrderModuleList` ——注入后链表里没有 HookLibrary 条目，只有正常系统模块；`!address` 对照找到一块无映像归属的可执行内存（正是手动映射区域）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/211ff3a81b6bc2eb.webp)

  
2\. **字节级验证**：hook 前后 `db ntdll!NtQueryInformationProcess L10` 对比，确认只有前 15 字节变化、其余.text 完好；对整段.text 做自己的 CRC 基线，反复注入/卸载确认可还原（ `RestoreHooks` 把原始字节写回、释放 trampoline）。  
3\. **时间特征验证**：写程序连续 1000 次取 `GetTickCount` 打印差值，ScyllaHide 注入后差值恒为 1——从攻方视角看，这本身就是"此处有鬼"的信号。结论：时间伪造只能用于"骗过粗检测"，不能作为长期策略。  
4\. **ScyllaTest 全量回归**：逐项 Check\_\* 输出 OK/FAIL/DETECTED，确认我的三处修改没有破坏原生能力。

5.  **自写"壳"反向验证**：写一个约 50 行的检测程序（读 BeingDebugged、查 DebugPort、对 ntdll 前 32 字节 CRC、VirtualQuery 扫 RWX、测两次 GetTickCount 差值、尝试拆除 callback），分别在"不注入 / 注入原生 ScyllaHide / 注入我改造版"三种状态下运行，把"哪个检测被哪一层挡住"做成对照矩阵。这张矩阵最能体现"每一层边界到底在哪"。

矩阵的简化样子（示例行）：

| 检测动作 | 无防护 | 原生 ScyllaHide | 我的改造版 | 被哪一层挡住 |
| --- | --- | --- | --- | --- |
| 读 PEB.BeingDebugged | 检出  | 通过  | 通过  | PEB 补丁 / 自愈 |
| NtQIP(ProcessDebugPort) | 检出  | 通过  | 通过  | ntdll inline hook |
| 手动 syscall NtQIP | 检出  | 通过（前 2 次） | 通过（按站点持续） | Instrumentation Callback |
| 映射干净 ntdll 取 syscall 号 | 检出  | 通过  | 通过  | UD2 破坏副本 |
| 拆除 callback 后再手动 syscall | 检出  | 检出  | 通过  | 我的修改 2a |
| CRC 校验 ntdll 前 32 字节 | —   | 检出（跳板字节） | 检出  | Ring3 无法根治，评估项 |
| 运行中新建堆查标志 | 检出  | 检出  | 通过  | 我的修改 3a |

矩阵里"检出"的格子不是失败，是我对自己工具边界的诚实标注——承认"这行防不住、原因是什么"，比声称全防更有说服力。

### 10.3 我评估过的进一步优化方向（对应第 3 章的延伸）

-   **热补丁空隙 hook**：ntdll 不少导出函数前有 5 字节 `90/CC` 热补丁空隙，函数头是 `mov edi,edi` （ `8B FF` ）。可以把跳板藏进空隙、函数头改成短跳——函数体字节基本不动，CRC 检测更难命中。ScyllaHide 对 KiUserExceptionDispatcher 已经用过这个思路，推广到普通函数是我下一步的实验方向。
-   **回调的"伪装拆除"**：当壳通过 `NtSetInformationProcess` 拆除回调时，伪造"拆除成功"并保持内核回调为空，但切换到别的拦截面（如强化后的手动 syscall 检测钩子），把暴露窗口降到最低。
-   **时间伪造随机化**：把恒定 +1 改成带抖动、与 QPC 比例一致的低速递增，降低"恒增量"特征。这属于"让伪造更像真"，但不能解决 rdtsc。

* * *

## 11\. 验证体系：怎么证明"它真的在工作"

除了第 10 章的隐蔽性验证，功能验证我用三层：

1.  **ScyllaTest 逐项自检**：项目自带的 `ScyllaTest/main.cpp` 里每个 `Check_*` 对应一个检测面—— `Check_PEB_BeingDebugged` 、 `Check_PEB_NtGlobalFlag` 、 `Check_PEB_HeapFlags` 、 `Check_PEB_ProcessParameters` 、 `Check_IsDebuggerPresent` 、 `Check_CheckRemoteDebuggerPresent` 、 `Check_OutputDebugStringA_LastError` 、 `Check_NtQueryInformationProcess_ProcessDebugPort` 、 `Check_NtQuerySystemInformation_KernelDebugger` 、 `Check_NtClose` 、 `Check_OtherOperationCount` 、 `Check_NtQuery_OverlappingReturnLength` （VMProtect 重叠参数检测）。输出 OK/FAIL/DETECTED/SKIP/UNKNOWN。注入前跑一遍（满屏 DETECTED）→ 注入后跑一遍（满屏 OK），前后对比就是一张最有说服力的效果表。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/35f8ae502ad3a1ef.webp)

  
2\. **x64dbg 交互验证**：日志窗口看 `ApplyNtdllHook -> Hooking NtQueryInformationProcess` 等安装日志；对关键 hook 函数下断点观察拦截轨迹； `RestoreHooks` 后确认字节还原。  
3\. **WinDbg 结构体核验**：`!peb` 、 `dt ntdll!_PEB` 、 `dt ntdll!_CONTEXT` 、`!handle` 查 DebugObject、`!address` 查内存布局——所有"内存里到底变成了什么"的问题，最终都以 WinDbg 的现场为准。

第二层值得给个实例。一次典型注入的日志片段（节选）：

```rust
ApplyNtdllHook -> Hooking NtQueryInformationProcess
ApplyNtdllHook -> Hooking NtSetInformationThread
ApplyNtdllHook -> Hooking NtGetContextThread
ApplyNtdllHook -> Hooking KiUserExceptionDispatcher
ApplyNtdllHook -> Hooking NtContinue
ApplyKernel32Hook -> Hooking GetTickCount
...
```

每一行出现，代表一次"读原函数字节 → distorm 算边界 → 建 trampoline → 写跳板"的成功闭环。而卸载时对应的 `RestoreHooks` 会按 BackupSize 写回原始字节、释放 trampoline 内存。我验证可逆性的办法是：注入 → 卸载 → 再注入，三次 `db` 同一函数头，字节序列回到初始状态——这条"可逆性"测试是隐蔽性评估（10.2 第 2 条）的基础。

三处修改各自也有对应的专项验证（3.4、4.3、8.3 已述）。

* * *

## 12\. 收尾：我对这套对抗体系的理解与可优化方向

回看整个过程，我形成的认知可以压缩成五句话：

1.  **Ring3 反反调试是"骗检测结果"，不是"藏住调试器"**。hook 改的是返回值、是数据、是执行流的分叉，调试器本身的内核痕迹（DebugPort、DebugObject）依然存在，只是被挡住了读取路径。所以它天然怕两样东西：绕过读取路径的检测（直接 syscall → 用 callback 补），和直接看内存的检测（CRC、内存扫描 → 只能降低特征）。
2.  **每次伪造都要同时回答"真值是什么样"**。DR 清零后要能在 NtContinue 还魂；时间冻结要有一个可信的起始值；被吞掉的 NtSetInformationThread 要返回 STATUS_SUCCESS 而不是异常码。伪造的完成度 = 与真实无调试状态的差异度。
3.  **对抗是层级接力**：inline hook 拦 API 调用路径 → Instrumentation Callback 拦直接 syscall → 干净 ntdll 的 UD2 拦副本路径 → PEB 自愈兜数据面。单层都会被突破，链式覆盖才顶得住 VMProtect 级别的多路径检测。
4.  **自己也是被检测对象**：hook 字节、RWX 内存、时间特征、callback 存在性，每一样都是攻方眼中的特征。评估一个修改的价值，必须同时算"收益"和"暴露面积"，并给出退场机制（原生 callback 的自卸载就是范本）。
5.  **可优化方向（排序）**：(a) 热补丁空隙 hook 降低字节特征；(b) 时间伪造去恒定化；(c) callback 的伪装拆除与多拦截面切换；(d) 配合内核态（TitanHide）补齐 NtClose 内核路径、DR 内核过滤等 Ring3 够不到的盲区；(e) 把 ScyllaTest 扩展成持续回归基线，任何源码升级后先跑全绿再上样本。

五句话之外，再补三条我实际执行层面的经验，给同样在做这件事的人：

1.  **先跑 ScyllaTest 建立基线，再动源码**：任何改动前先记录"原生版"的 OK/FAIL/DETECTED 全量输出，改完对照——回归比新功能重要，你的改动随时可能弄坏一条自己没意识到的依赖路径。
2.  **调试"调试器"时，日志是唯一的锚**：InjectorCLI 的 Logger 输出（ `ApplyNtdllHook -> Hooking NtQueryInformationProcess` 、PEB 补丁成败）是注入阶段唯一能看的证据；HookLibrary 内没有 CRT，往里加日志要极度克制——一行多余输出都可能改变时序、暴露自己。
3.  **每个"为什么"都要落回字节或结构体字段**："为什么用 distorm""为什么 0x23""为什么 +13"这类问题，能答到字节级的人才算真懂。本文每个结论都标了源码出处，就是逼自己不做"概念复读机"。

最后留一句给这趟复盘： **这个项目教会我的不是"怎么 hook 一个函数"，而是"在对抗双方的视角来回切换，为每一次改动计算成本"。** 前者任何 hook 库教程都能教，后者只能在真实的壳与调试器的拉锯里学到。

* * *

## 13\. 高频问题速查（FAQ）

把讨论这套方案时最常被问到的问题和我的回答整理成速查。这些答案全部来自上文论证过的事实，不另造新知识。

**Q1：为什么 hook ntdll 的 NtXxx，而不是 kernel32 的 API？**  
ntdll 是所有系统调用路径的用户态最后一层：kernel32/kernelbase 的 API 最终都汇聚到 ntdll；壳也常直接 GetProcAddress ntdll 函数。hook ntdll 一处，覆盖所有上层调用路径。而 hook kernel32 之上，壳总有旁路（直接调 ntdll、直接 syscall）。当然 hook ntdll 也有代价——壳可以直接对 ntdll 做完整性校验，所以隐蔽性要靠第 10 章那套评估来兜。

**Q2：x86 和 x64 的 hook 策略为什么完全不同？**  
x86 的 syscall 走 `call [7FFE0300]` （KiFastSystemCall），所有 NtXxx 汇聚到同一个用户态入口，所以在该入口统一拦截 + 按 EAX 分发，一个 hook 点管全部；x64 的 `syscall` 指令直接进内核（KiSystemCall64 在内核），用户态没有统一汇聚点，只能逐函数 inline hook。外加 Wow64 是第三种形态：hook 点在 wow64cpu.dll 的 far jmp 切换点。

**Q3：trampoline 为什么不能省略？**  
hook 函数要调"原函数"来拿真实数据再篡改，但原函数开头已被改成了跳向 hook 函数的 JMP——直接调会无限递归。trampoline 保存被覆盖的原始指令并在末尾跳回原函数剩余部分，等于提供"跳过 hook 执行原函数"的入口。

**Q4：distorm 在这套引擎里到底解决什么问题？**  
x86/x64 指令变长（1~15 字节），写 5/15 字节跳板时不能截断指令。distorm 逐条解码给出真实指令边界，累加到覆盖长度。我的修改一还进一步用了 distorm 的操作数信息（RIP 相对操作数、相对分支），把"边界计算"升级成"位置相关指令重定位"。

**Q5：Instrumentation Callback 会不会被壳发现？怎么防？**  
会。壳可以调 NtSetInformationProcess(ProcessInstrumentationCallback) 试探拆除或覆盖，也可以靠行为差异探测。原生策略是"短促拦截、用完即摘"，我的修改是堵正常路径拆除 + 按站点计数延长窗口。但 callback 存在本身无法隐身，所以只能控制暴露时长，不能常驻——这也是它的定位：补丁式拦截，不是常设防线。

**Q6：为什么用 UD2 破坏干净 ntdll 副本，而不是 INT3 或 JMP？**  
INT3 的语义依赖调试器（无人处理时会进调试流程/被吞），JMP 会改变执行流留下可见特征。UD2（0F 0B）无条件触发 #UD → 非法指令异常，不依赖任何调试器存在，两个字节正好覆盖 `mov r10,rcx` 或 `mov eax` 的关键开头，壳一执行副本里的 stub 就崩。

**Q7：硬件断点为什么必须"三段式"，不能简单把 DR 全清零？**  
因为 DR 里存的是 **调试器自己的硬件断点**——清零等于自杀。正确姿势是：异常分发入口先把真实 DR 存进数组、把干净的 CONTEXT 交给异常处理链（对壳瞒），查询路径返回零 DR（继续瞒），异常链收尾的 NtContinue 再把真实 DR 还原（对调试器真）。瞒的是壳，不是自己。

**Q8：PEB 补丁为什么能独立于 DLL 注入工作？**  
PEB 是数据不是代码：BeingDebugged、NtGlobalFlag、堆标志都是普通内存字段，外部进程 ReadProcessMemory/WriteProcessMemory 改掉即可，不需要在目标进程执行任何代码。所以配置里只开 PEB 选项时，DLL 根本不映射。我的修改三只是在这个"纯数据补丁"上加了一个进程内自愈循环。

**Q9：手动映射（不用 LoadLibrary）的收益和代价？**  
收益：不进 PEB 模块链表（壳遍历 LDR 找不到你）、可擦 PE 头（内存扫描找不到 MZ 签名）。代价：没有 CRT、没有 TLS 目录、没有异常目录——所以 DllMain 只调 LdrDisableThreadCalloutsForDll，TLS 要手搓到 TEB 空闲字节，SEH 不能用（只能靠预判缓冲区）。Tls.h 那 40 行代码就是代价的缩影。

**Q10：壳用 rdtsc 计时怎么办？**  
Ring3 没有任何 API 可以 hook 一条指令本身。rdtsc 不是函数调用，inline hook、IAT hook、callback 全部无效。对策只有三条：降低单步频率减少时间差、在检测点附近让执行尽可能"连跑"（调试器放行策略）、或者上内核方案从根源上过滤。这也是我判断 Ring3 方案边界的依据之一。

**Q11：ScyllaHide 和 TitanHide 的边界在哪？**  
Ring3 能做的是"挡读取路径"（hook、伪造、补丁）；必须 Ring0 的是"NtClose 的内核 RVA 调用路径、SSDT 层过滤、已运行线程的 HideFromDebugger 标志清除（DKOM）、DR 的内核级过滤"。两者互补：ScyllaHide 广谱（PEB、时间、窗口、RunPE），TitanHide 深潜（Ring3 不可见）。代价对称：ScyllaHide 崩了只死一个进程，TitanHide 写错就是 BSOD。

**Q12：为什么注入前必须挂起目标进程的所有线程？**  
装 hook 是"改页保护 → 写字节 → 恢复保护"的多步序列，中间任何一步之间都不是原子状态。若有线程正执行在被改的函数上，可能恰好踩进"改了一半的指令"里解出垃圾字节；高频调用 NtQueryInformationProcess 的壳尤其危险。全部 hook + HOOK_DLL_DATA 写完再恢复线程，把"半成品状态"的窗口压到零。这是多线程环境下写代码内存的常识，但很多人第一次做 hook 时会忽略。

**Q13：壳对 ntdll 做 CRC 发现 FF 25 了怎么办？**  
这是 Ring3 inline hook 的宿命级问题，四条缓解思路按性价比排序：(1) 热补丁空隙 hook——跳板藏进函数前的 5 字节 NOP 区，函数头只改 2 字节短跳，被校验的函数体字节最少；(2) 缩短覆盖长度（distorm 已保证最小覆盖）；(3) hook 更底层/更旁路的点（KiFastSystemCall、Instrumentation Callback），让壳"查不到被改的地方"；(4) 上内核方案。诚实结论：单靠 Ring3 无法根治 CRC 校验，只能抬高检测成本。

* * *
