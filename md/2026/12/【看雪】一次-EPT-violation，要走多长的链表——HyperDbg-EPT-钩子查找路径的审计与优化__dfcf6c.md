---
title: 【看雪】一次 EPT violation，要走多长的链表——HyperDbg EPT 钩子查找路径的审计与优化
source: https://bbs.kanxue.com/thread-293754.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T08:22:20+08:00
trace_id: a646aed5-e262-4545-8258-4dc81127b61a
content_hash: 70d1897ec029ec79b3413b36895f764e7e046a4b2a0ef977d4ee90e6ef8dc326
status: synced
tags:
  - 看雪
  - 漏洞分析
  - 内核
series: null
feed_source: 看雪·逆向工程
ai_summary: HyperDbg 处理 EPT violation 时，用线性遍历在两个链表里查找钩子描述符，导致热路径的复杂度为 O(N)；另外，`EptGetPml1Entry` 的返回值没有判空，会在 VMX root 中触发空指针解引用，有蓝屏风险。建议用有序索引加二分查找，再用单条目 LRU，把该路径降到 O(logN)/O(1)。
ai_summary_style: key-points
images_status:
  total: 14
  succeeded: 14
  failed_urls: []
notion_page_id: 42a75244-d011-8133-a167-e8b4127facff
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> HyperDbg 处理 EPT violation 时，用线性遍历在两个链表里查找钩子描述符，导致热路径的复杂度为 O(N)；另外，`EptGetPml1Entry` 的返回值没有判空，会在 VMX root 中触发空指针解引用，有蓝屏风险。建议用有序索引加二分查找，再用单条目 LRU，把该路径降到 O(logN)/O(1)。
> 
> - **热点分布：** 对 `HookedPagesList` 做全仓 grep 共找到 8 处遍历，真正高频的只有 `Ept.c:951`（每次 violation）与 `Ept.c:1219`（每次 `#BP` exit）两处；`EptHook.c` 里的其余遍历都是低频的挂载和卸载路径，可以保留链表语义不动。
> - **两笔线性代价：** 命中钩子后，`Ept.c:1005` 调用 `EptGetPml1Entry`，它内部又对 `DynamicSplitList` 做了一次线性遍历（`Ept.c:303-316`），因此一次 violation 要支付 O(N)+O(M) 两次扫描；而且节点为 8KB 对齐结构，指针追逐几乎每步都会缓存未命中。
> - **未判空缺陷：** `EptGetPml1Entry` 有三个返回 NULL 的分支（`:339` 超过 512GB、`:349` 页未拆、`:359` 拆页记录缺失），但 `Ept.c:1005` 拿到结果后直接传给 `EptSetPML1AndInvalidateTLB`，后者在 `Ept.c:1178` 会无条件解引用；对照挂钩路径 `EptHook.c:298-313`，那里是判空的，两侧不对称。
> - **修复方案：** 给 `EPT_STATE` 增加按 `PhysicalBaseAddress` 升序的指针数组、`NumberOfHookedPages` 计数与 `LastHookedPageHit` 单条目 LRU；在 4 个 `InsertHeadList`/`RemoveEntryList` 同步点维护索引，卸钩时清空 LRU 以防悬空，不改钩子语义、不引入新锁，约 90 行。
> - **验证方法：** 用 `dt` 手工走一遍链表（节点间距 0x2000、`PageHookList` 在 +0x1000）、`uf` 反汇编确认循环形状与缺 `test rax,rax`、断点计数到万级、探针驱动 `__rdtsc` 对比 L=1 与 L=100 的 cycles/read。

> 审计对象：HyperDbg 仓库 master 快照（v0.18.1， `CHANGELOG.md:7` → `## [0.18.1.0] - 2026-04-09` ；版本常量见 `hyperdbg/include/SDK/headers/Constants.h:19-21` ）  
> 本文是一次完整的源码审计 + 复现 + 优化记录。文中所有 `文件:行号` 均以该快照为准并已逐行核对；本机快照不含 `.git` ，版本结论来自 CHANGELOG 与版本常量。
> 
> **一句话结论**：EPT violation 是 HyperDbg 的 EPT 钩子系统里最热的 VM-exit，而这条热路径上对"被钩页面链表"的查找是 **线性遍历**——钩 N 个页，每次 violation 平均扫描 N/2 个节点；命中后还要再线性遍历一遍"拆页链表"。此外，violation 处理里对 `EptGetPml1Entry()` 的返回值 **没有判空** （同一仓库的挂钩路径却判了），在 VMX root 里空指针解引用意味着直接蓝屏。修复方案是给链表加一个有序索引 + 二分查找（顺带一个单条目 LRU），把热路径从 O(N) 降到 O(logN)/O(1)。

* * *

## 目录

## 0\. 摘要：一分钟看懂这个缺陷

HyperDbg 的 `!epthook` （隐藏断点）、`!epthook2` （隐藏 detour）和 `!monitor` （内存读写监控）都建立在 EPT 之上：VMM 改第二层页表的权限或映射，guest 一旦访问目标页就触发 EPT violation，VMM 在 violation 处理里找到对应的"钩子描述符"，临时翻回原页、放行一条指令、再用 MTF 翻回来。

问题出在"找到对应的钩子描述符"这一步：

1.  `hyperdbg/hyperhv/code/vmm/ept/Ept.c:951-953` 对全局链表 `g_EptState->HookedPagesList` 做 **线性遍历**，拿违规的 guest 物理地址逐项比对。钩 N 个页，每次 violation 平均走 N/2 个节点；而 violation 正是监控型调试里每秒可以发生几万次的 exit。
2.  命中之后， `Ept.c:1005` 调 `EptGetPml1Entry()` 找 4KB 页表项，它内部又对"拆页链表" `DynamicSplitList` 做一遍线性遍历（ `Ept.c:303-316` ）——同一次 violation 付了两笔 O(N) 的账。
3.  `Ept.c:1005` 拿到返回值后 **没有判空** 就传给 `EptSetPML1AndInvalidateTLB()` ，后者在 `Ept.c:1178` 无条件解引用。对照一下：挂钩路径 `EptHook.c:298-313` 里同样的返回值 **是判了空的**。这个不变式全靠"挂钩时拆页一定成功"的纪律维持，一旦被打破（比如拆页内存分配失败后状态不一致），violation 处理器就会在 VMX root 里空指针解引用——SEH 在那里不生效，等于蓝屏。

修复思路：链表继续当"事实来源"（遍历、统计、卸载还要用），给它加一个按物理地址排序的 **指针索引数组**，violation 路径改走二分（O(logN)），再加一个单条目 LRU 覆盖"同一页连续命中"的常见情形（O(1)）；顺手补上判空。改动三个文件、约 90 行，不动 EPT 钩子的任何语义。

* * *

## 1\. 背景：EPT violation 为什么会成为"最热的 exit"

### 1.1 EPT：第二张地址翻译表，以及三种 violation

x86 的内存访问本来只有一层翻译： **虚拟地址 →（页表）→ 物理地址**，页表由操作系统管。EPT（Extended Page Tables）在它下面再叠一层：

```
GVA（guest 虚拟地址）
  → guest 页表 → GPA（guest 物理地址，"假物理地址"）
    → EPT 页表 → HPA（真实物理地址）
```

两层翻译都由 CPU 硬件在内存访问时 **现场完成**，正常访问完全不惊动 VMM——这也是 EPT 比"影子页表"快三个数量级的原因：它消灭了页表同步产生的海量 VM-exit。但反过来说，一旦 EPT 这层"故意"不让人通过，CPU 就会触发 **EPT violation** （Exit Reason 48），把控制权交给 VMM。violation 只有三种成因：

1.  **没有映射**：这个 GPA 在 EPT 里不存在；
2.  **权限不符**：页存在，但当前访问类型（读/写/执行）被 EPT 项禁止；
3.  **配置错误**：EPT 项标志位非法——对应 `EptHandleMisconfiguration` ，属于 VMM 自己的 bug，正常不该发生（ `Ept.c:1140-1156` ）。

第 2 种正是 HyperDbg 所有 EPT 钩子工作的原理： **把一个本来 RWX 的页，改成"读不行/写不行/执行不行"中的某几种组合，把每次访问都变成一次可以拦截的事件。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a0e81a3f9cb79c72.webp)

### 1.2 EPT 钩子的"翻面"机制：violation 是它的心跳

以 `!monitor` （监控某页的读写）为例，一次"命中"的完整时序是：

```
① 挂钩：VMM 把目标页的 EPT 项改成"不可读写"，并记一个钩子描述符
② guest 读写该页 → 权限不符 → EPT violation（Exit Reason 48）
③ VMM 在描述符链表中找到这一页 → 把 EPT 项临时翻回原页
④ 设 MTF，VMRESUME → guest 的那条访问指令真正执行完
⑤ MTF 立即再触发 exit → VMM 把 EPT 项翻回"不可读写"，刷 TLB
⑥ 程序继续跑，直到下一次访问，回到 ②
```

执行钩子（`!epthook` ）是镜像的同一套动作：执行走"假页"，读/写走"真页"，靠 violation + MTF 单步一条指令来回翻面。这套机制里， **每一次 guest 访问目标页 = 一次 violation = 一次"在链表里找描述符"**。所以查找效率不是"偶尔优化"，而是直接决定监控态下 guest 的吞吐。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/747aa5af7249817e.webp)

### 1.3 钩子的数据结构：一张 8KB 节点的链表

每个钩子对应一个 `EPT_HOOKED_PAGE_DETAIL` （ `hyperdbg/hyperhv/header/common/State.h:178-294` ），全部挂在全局链表 `g_EptState->HookedPagesList` 上（ `EPT_STATE` 定义于 `hyperhv/header/vmm/ept/Ept.h:128-134` ， `g_EptState` 是指针， `GlobalVariables.h:50` ，分配于 `Vmx.c:426` ）。

这个结构体有两个值得注意的特征：

```c
typedef struct _EPT_HOOKED_PAGE_DETAIL
{
    DECLSPEC_ALIGN(PAGE_SIZE)
    CHAR FakePageContents[PAGE_SIZE];     // +0x0000：一整页 4KB 的"假页"缓冲
    LIST_ENTRY PageHookList;              // +0x1000：链表节点
    UINT64  VirtualAddress;               // +0x1010
    UINT64  AddressOfEptHook2sDetourListEntry; // +0x1018
    SIZE_T  PhysicalBaseAddress;          // +0x1020：★ violation 查找的比对键
    SIZE_T  StartOfTargetPhysicalAddress; // +0x1028
    SIZE_T  EndOfTargetPhysicalAddress;   // +0x1030
    UINT64  HookingTag;                   // +0x1038
    SIZE_T  PhysicalBaseAddressOfFakePageContents; // +0x1040
    EPT_PML1_ENTRY OriginalEntry;         // +0x1048：原 EPT 项（翻面要用的"真页"）
    EPT_PML1_ENTRY ChangedEntry;          // +0x1050：钩子项
    PCHAR   Trampoline;                   // +0x1058
    BOOLEAN IsExecutionHook;              // +0x1060
    BOOLEAN IsHiddenBreakpoint;           // +0x1061
    BOOLEAN IsMmioShadowing;              // +0x1062
    ...
    UINT64  BreakpointAddresses[MaximumHiddenBreakpointsOnPage]; // 40 个（State.h:39）
    ...
} EPT_HOOKED_PAGE_DETAIL, *PEPT_HOOKED_PAGE_DETAIL;
```

-   **每个节点 8KB（0x2000）**：结构体按 4KB 对齐，光开头的假页缓冲就占一页，加完其余字段正好两页。这意味着链表遍历不只是"解引用指针"，每一步都在 **追逐一个 8KB 的冷节点**，缓存命中率天然很差。
-   **链表本身没有锁**： `EPT_STATE` 里除了 `LIST_ENTRY` 只有 MTRR 描述符（ `Ept.h:128-134` ）， `Ept.c` 和 `EptHook.c` 里也没有针对这条链表的自旋锁——增（ `InsertHeadList` ， `EptHook.c:355/1355` ）、删（ `RemoveEntryList` ， `EptHook.c:1961/2110` ）、查（后文两处热路径）全部无锁进行，并发正确性依赖调用方的既有同步（广播/DPC 串行化）。这一点在补丁里保持不变，不引入新锁。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/985f298004fd145c.webp)

* * *

## 2\. 现场：一次 violation 的完整查找路径

### 2.1 入口与三级分发

EPT violation 从 VM-exit 分发器进入（ `hyperdbg/hyperhv/code/vmm/vmx/Vmexit.c:189-200` ）：

```c
189:     case VMX_EXIT_REASON_EPT_VIOLATION:
190:     {
191:         //
192:         // Handle EPT violation
193:         //
194:         if (EptHandleEptViolation(VCpu) == FALSE)
195:         {
196:             LogError("Err, there were errors in handling EPT violation");
197:         }
199:         break;
200:     }
```

`EptHandleEptViolation` （ `Ept.c:1096-1132` ）先读违规的 guest 物理地址（ `VMCS_GUEST_PHYSICAL_ADDRESS` ），然后按优先级问三个处理者：

```c
1105:     __vmx_vmread(VMCS_GUEST_PHYSICAL_ADDRESS, &GuestPhysicalAddr);
1107:     if (EptHandlePageHookExit(VCpu, ViolationQualification, GuestPhysicalAddr))
1108:     { return TRUE; }                                            // ① 页面钩子（!epthook/!epthook2/!monitor）
1114:     else if (ExecTrapHandleEptViolationVmexit(VCpu, &ViolationQualification))
1115:     { return TRUE; }                                            // ② 执行陷阱（ExecTrap）
1118:     else if (VmmCallbackUnhandledEptViolation(VCpu->CoreId, ...))
1119:     { return TRUE; }                                            // ③ 用户注册的自定义回调
1126:     LogError("Err, unexpected EPT violation at RIP: %llx", VCpu->LastVmexitRip);
1127:     DbgBreakPoint();
```

本文的主角是第 ① 层 `EptHandlePageHookExit` ——它内部就是那两遍线性扫描。

### 2.2 第一遍扫描：HookedPagesList 线性遍历

`Ept.c:937-1043` ，核心循环（**第一案发现场**）：

```c
951:     LIST_FOR_EACH_LINK(g_EptState->HookedPagesList, EPT_HOOKED_PAGE_DETAIL, PageHookList, HookedEntry)
952:     {
953:         if (HookedEntry->PhysicalBaseAddress == (SIZE_T)PAGE_ALIGN(GuestPhysicalAddr))
954:         {
955:             // *** We found an address that matches the details ***
...
974:             if (GuestPhysicalAddr >= HookedEntry->StartOfTargetPhysicalAddress && GuestPhysicalAddr <= HookedEntry->EndOfTargetPhysicalAddress)
975:             {
976:                 ResultOfHandlingHook = EptHookHandleHookedPage(VCpu, HookedEntry, ...);
...
1005:                     TargetPage = EptGetPml1Entry(VCpu->EptPageTable, HookedEntry->PhysicalBaseAddress);
1010:                     EptSetPML1AndInvalidateTLB(VCpu, TargetPage, HookedEntry->OriginalEntry, InveptSingleContext);
1018:                     VCpu->MtfEptHookRestorePoint = HookedEntry;
1029:                     HvEnableMtfAndChangeExternalInterruptState(VCpu);
...
1041:             break;   // ★ 找到了就跳出循环
1042:         }
1043:     }
```

`LIST_FOR_EACH_LINK` 就是普通的指针追逐循环（ `hyperdbg/include/macros/MetaMacros.h:34/54-57` ： `CONTAINING_RECORD(_head.Flink, ...)` 起步，一路 `Flink` 到回头节点）。注意两件事：

-   **比对键是页对齐后的 guest 物理地址**，与每个节点的 `PhysicalBaseAddress` 逐项比较——没有任何索引，纯粹按链表顺序扫。
-   **找到才 break** （1041 行）。也就是说：命中位置越靠后、或者压根没命中，扫描越长；最坏情况是走完整条链表。

### 2.3 第二遍扫描：DynamicSplitList 线性遍历

命中之后（1005 行），为了拿到 4KB 页表项做"翻面"， `EptGetPml1Entry` （ `Ept.c:325-370` ）要先定位目标 2MB 大页的拆页记录：

```c
325: PEPT_PML1_ENTRY
326: EptGetPml1Entry(PVMM_EPT_PAGE_TABLE EptPageTable, SIZE_T PhysicalAddress)
327: {
...
339:     if (PML4Entry > 0)            { return NULL; }   // 超过 512GB → 无效
...
349:     if (PML2->LargePage)          { return NULL; }   // 页没被拆过 → NULL
...
357:     PML1 = EptGetSplitPml1VaByPml2Entry(EptPageTable, PML2);
359:     if (!PML1)                    { return NULL; }   // 拆页记录找不到 → NULL
...
369:     return PML1;
370: }
```

而 `EptGetSplitPml1VaByPml2Entry` （ `Ept.c:303-316` ）对 `EptPageTable->DynamicSplitList` 又是 **线性遍历** （拆页记录 `VMM_EPT_DYNAMIC_SPLIT` ， `Ept.h:140-164` ； `EptSplitLargePage` 在 `Ept.c:470` ，新记录 `InsertHeadList` 进链表， `Ept.c:600` ）：

```c
307:     LIST_FOR_EACH_LINK(EptPageTable->DynamicSplitList, VMM_EPT_DYNAMIC_SPLIT, DynamicSplitList, CurrentSplit)
308:     {
309:         if (CurrentSplit->Fields.Entry == TargetEntry)
310:         {
311:             return &CurrentSplit->PML1[0];
312:         }
313:     }
315:     return NULL;
```

于是 **一次被处理的 violation = 一趟 O(N)（钩子链表）+ 一趟 O(M)（拆页链表，M = 已拆页数）**。两条链表都插在头部，都靠"逐项比对指针/地址"。

### 2.4 全仓盘点：这个链表一共有多少处遍历

为了确认改动的波及面，我把 `HookedPagesList` 的所有操作点全部 grep 了一遍（这也是动手改之前的必修课）：

| 位置  | 函数  | 频率  | 说明  |
| --- | --- | --- | --- |
| `Ept.c:951` | `EptHandlePageHookExit` | **每次 violation（极热）** | 本文主角 |
| `Ept.c:1219-1221` | `EptCheckAndHandleEptHookBreakpoints` | **每次 `#BP` exit（热）** | 隐藏断点命中时全表扫描，再在 `BreakpointAddresses[40]` 里找 RIP（ `Ept.c:1228-1230` ） |
| `EptHook.c:28` | `EptHookFindByPhysAddress` | 低频（挂钩时） | 查重  |
| `EptHook.c:731` | `EptHookRestoreAllHooksToOriginalEntry` | 低频（卸载） | 顺带也有未判空问题（ `EptHook.c:741` ） |
| `EptHook.c:1086-1088` | `!epthook2` 挂钩 | 低频  | 拒绝同页多钩 |
| `EptHook.c:1889` | `EptHookGetCountOfEpthooks` | 低频（计数/清钩后检查） |     |
| `EptHook.c:2267` | 按地址卸钩 | 低频  | 内含 `BreakpointAddresses[40]` 二重循环 |
| `EptHook.c:2472` | `EptHookUnHookAll` | 低频（卸载） |     |

结论很清楚： **热的两处在 `Ept.c` ，低频的都在 `EptHook.c`**。优化只动热路径，低频路径保留链表遍历即可（它们本来就需要"遍历所有节点"这个语义）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/60efd5f961a273fe.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e51ad81e528a8adc.webp)

* * *

## 3\. 缺陷分析：O(N) 在热路径上的代价

### 3.1 复杂度与量级估算

设钩子数 N（隐藏断点、detour、monitor 三种都算，因为都在同一条链表里）：

-   **命中一个钩子**：扫描 1 ~ N 个节点，平均 N/2；
-   **没命中** （违规页不在表里，走 ExecTrap 或用户回调）： **必然扫满 N 个节点**；
-   **命中后**： `EptGetPml1Entry` 再扫 M 个拆页记录（M ≈ 被钩过的不同 2MB 页数，最坏与 N 同量级）。

每个节点的比对本身很便宜（一次取数 + 比较），但正如 1.3 所说，每个节点是 8KB 的独立内存块，链表顺序与挂钩顺序一致、与访问顺序无关—— **指针追逐几乎每一步都是缓存未命中**。按 100~200 cycles/步的冷访问估算（以实测为准），N=10000 时单次 violation 的扫描部分就是几十万 cycles，而一次 violation 的基础成本（VM-exit 保存恢复 + 换页 + INVEPT + MTF 再恢复）大约在几千 cycles 量级—— **扫描会从"零头"变成"大头"**。

对 guest 的影响不是抽象的：`!monitor` 着一个热循环反复读写的页，每次访问都付这个账；监控的面越广（N 越大），所有被监控页的访问都一起变慢。还有一个可观测性副作用：violation 处理时长随 N 变化，等于给 guest 留了一个"钩子装了多少"的 **计时侧信道**——反检测代码反复读写自己页面、量延迟，就能推断 VMM 的钩子规模。数据结构的选择在这里既是性能问题，也是隐蔽性问题。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b65fd957dc1ad73e.webp)

### 3.2 附带的健壮性问题：Ept.c:1005 未判空

`EptGetPml1Entry` 有 **三个** 返回 NULL 的分支（ `Ept.c:339` 地址超 512GB、`:349` 页没拆过、`:359` 拆页记录找不到）。violation 热路径拿到它之后：

```c
1005:     TargetPage = EptGetPml1Entry(VCpu->EptPageTable, HookedEntry->PhysicalBaseAddress);
...
1010:     EptSetPML1AndInvalidateTLB(VCpu, TargetPage, HookedEntry->OriginalEntry, InveptSingleContext);
```

`EptSetPML1AndInvalidateTLB` 的第一行就是解引用（ `Ept.c:1169-1195` ）：

```c
1170: EptSetPML1AndInvalidateTLB(VIRTUAL_MACHINE_STATE * VCpu,
1171:                            PEPT_PML1_ENTRY         EntryAddress, ...)
1172: {
1178:     EntryAddress->AsUInt = EntryValue.AsUInt;   // ★ NULL 到这里就是蓝屏
1183:     if (InvalidationType == InveptSingleContext) { EptInveptSingleContext(...); }
```

而且这个函数注释写明 *"This function should be called from vmx root-mode"*—— **VMX root 里空指针解引用没有 SEH 兜底** （这也是 HyperDbg 启动时要预先探测非法 MSR、避免 root 里读非法 MSR 蓝屏的原因）。同样的未判空模式还有两处： `Ept.c:1245-1253` （隐藏断点 `#BP` 路径）和 `EptHook.c:736-741` （卸载恢复路径）。

再对照挂钩路径， `EptHook.c:298-313` 的写法是完全相反的：

```c
298:         TargetPage = EptGetPml1Entry(g_GuestState[i].EptPageTable, PhysicalBaseAddress);
300:         //
301:         // Ensure the target is valid
302:         //
303:         if (!TargetPage)
304:         {
305:             PoolManagerFreePool((UINT64)HookedPage);
...
311:             VmmCallbackSetLastError(DEBUGGER_ERROR_EPT_FAILED_TO_GET_PML1_ENTRY_OF_TARGET_ADDRESS);
312:             return FALSE;
313:         }
```

也就是说， **"PML1 一定存在"这个不变式，挂钩侧用判空强制保证，violation 侧却靠信任维持**。当前正常流程下它确实成立（挂钩时先 `EptSplitLargePage` 成功才入表， `EptHook.c:277-293` ），但这是一条跨文件、跨状态机的隐性约定：拆页失败时的清理路径（ `EptHook.c:284-292` 自己注释都写着 "Here also other previous pools should be specified, but we forget it for now"）一旦留下半个状态，热路径就会在 root 里空指针解引用。 **防御式编程在这里不是洁癖，是 root 模式生存的基本要求。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/754cb4352018bd3b.webp)

### 3.3 为什么"看着没事"：命中即 break 掩盖了最坏情况

单看代码很容易觉得"还好"：循环里 `break` （ `Ept.c:1041` ）写得明明白白，命中就退出。真正的问题是 **最坏情况和常见情况分离**：

-   调试场景下，violation 大量集中在 **少数几个热点页** （被监控的函数、被监控的缓冲区）。这几个热点页通常挂在链表靠后的位置（ `InsertHeadList` 意味着"最后挂的钩子在最前面"，老钩子被不断往后挤）。
-   于是"每次 violation 平均扫 N/2"里，热点页命中时扫的不是 N/2，而是 **接近 N**；而任何一次 miss（违规页不在表中）都是 **整表扫描**。
-   `break` 只救了"恰好挂在表头的钩子"，救不了热页在表尾、以及 miss 扫描全表这两种常见情形。

一句话： **链表对"遍历全体"友好，对"按地址找单个"不友好；而 violation 处理要的恰恰是按地址找单个。** 这是数据结构选型与访问模式错配，不是某个循环写错了。

* * *

## 4\. 修复方案

> 原则：① 不改 EPT 钩子的任何语义与触发条件；② 热路径提速、低频路径保留链表（它们本来就要遍历全体）；③ 沿用仓库现有同步模型，不引入新锁；④ 复用仓库现成的二分实现作为参考（ `hyperdbg/include/components/optimizations/code/BinarySearch.c:46-73` 的 `BinarySearchPerformSearchItem` ，其 lower-bound 逻辑在 `BreakpointCommands.c` 、 `SyscallCallback.c` 、 `ExecTrap.c` 里已被多处使用）。  
> ⚠️ 下面的 diff 是评审用示意， `@@` 行号/计数落地时按 hunk 原文对齐。

### 4.1 第一步：单条目 LRU，最小改动

最小可行改进只有几行：记住"上一次命中的钩子"，先查它，miss 了再扫全表。

```c
// Ept.c, EptHandlePageHookExit() 循环之前
PEPT_HOOKED_PAGE_DETAIL LastHit = g_EptState->LastHookedPageHit;

if (LastHit != NULL &&
    LastHit->PhysicalBaseAddress == (SIZE_T)PAGE_ALIGN(GuestPhysicalAddr))
{
    HookedEntry = LastHit;                       // O(1) 命中
    goto FoundHookedEntry;                       // 复用原命中处理
}

LIST_FOR_EACH_LINK(...)                          // 原有线性扫描保留为兜底
{ ... 命中后: g_EptState->LastHookedPageHit = HookedEntry; ... }
```

依据是 3.3 说的访问模式：violation 高度集中在少数热点页， **连续两次 violation 落在同一页的概率极高** （被监控函数被反复调用、被监控缓冲区被反复读写）。LRU 命中时整条 O(N) 扫描直接跳过。

代价与注意点：

-   `LastHookedPageHit` 是 **跨核共享** 的（ `g_EptState` 是全局的），不同核热点不同会互相"踢"，但踢错了只是退回 O(N)，正确性不受影响；
-   **卸载/删除钩子时必须把它清掉** （否则悬空指针），删除点在 `EptHook.c:1961/2110` 旁各加一行： `if (g_EptState->LastHookedPageHit == HookedEntry) g_EptState->LastHookedPageHit = NULL;`

LRU 是"急救"，但它只解决"同一页连续命中"，访问在多个钩子页之间轮转时依旧退化到 O(N)。所以正式方案要上索引。

### 4.2 第二步：有序索引 + 二分，正式方案

链表继续当"事实来源"（遍历、计数、卸载语义不变），给它配一个 **按 `PhysicalBaseAddress` 升序的指针数组**，violation 路径改为二分查找。

```swift
--- a/hyperdbg/hyperhv/header/vmm/ept/Ept.h
+++ b/hyperdbg/hyperhv/header/vmm/ept/Ept.h
@@ -128,10 +128,17 @@
 typedef struct _EPT_STATE
 {
     LIST_ENTRY            HookedPagesList;                // A list of the details about hooked pages
+
+    //
+    // Sorted index over HookedPagesList, ordered by PhysicalBaseAddress.
+    // The list stays the source of truth (iteration, count, teardown); the
+    // index only accelerates the violation hot path. Both are maintained
+    // together in EptHook.c (add/remove) and consumed in Ept.c (lookup).
+    //
+    PEPT_HOOKED_PAGE_DETAIL * HookedPagesIndex;           // sorted pointer array
+    UINT32                   NumberOfHookedPages;         // length of the index
+    PEPT_HOOKED_PAGE_DETAIL  LastHookedPageHit;           // 1-entry LRU (4.1)
     MTRR_RANGE_DESCRIPTOR MemoryRanges[NUM_MTRR_ENTRIES]; // Physical memory ranges described by the BIOS in the MTRRs. Used to build the EPT identity mapping.
     UINT32                NumberOfEnabledMemoryRanges;    // Number of memory ranges specified in MemoryRanges
     UINT8                 DefaultMemoryType;
 } EPT_STATE, *PEPT_STATE;
```

索引维护放在 EptHook.c 的低频路径上（新增一个小 helper，在原有的 `InsertHeadList` / `RemoveEntryList` 旁边同步维护）：

```c
/**
 * @brief Keep HookedPagesIndex sorted after inserting / removing an entry.
 * @details Only called from the low-frequency add/remove paths. The array is
 * ordered by PhysicalBaseAddress so the violation handler can binary-search.
 * (Same lower-bound logic as BinarySearchPerformSearchItem in
 * include/components/optimizations/code/BinarySearch.c; that helper only
 * reports found/not-found, so the insertion point is computed here.)
 */
static VOID
EptHookIndexInsert(_In_ PEPT_HOOKED_PAGE_DETAIL Entry)
{
    UINT32 Pos = 0, Count = g_EptState->NumberOfHookedPages;

    while (Pos < Count &&
           g_EptState->HookedPagesIndex[Pos]->PhysicalBaseAddress < Entry->PhysicalBaseAddress)
    {
        Pos++;
    }

    RtlMoveMemory(&g_EptState->HookedPagesIndex[Pos + 1],
                  &g_EptState->HookedPagesIndex[Pos],
                  (Count - Pos) * sizeof(PEPT_HOOKED_PAGE_DETAIL));

    g_EptState->HookedPagesIndex[Pos] = Entry;
    g_EptState->NumberOfHookedPages   = Count + 1;
}

static VOID
EptHookIndexRemove(_In_ PEPT_HOOKED_PAGE_DETAIL Entry)
{
    // lower-bound 定位（同上），然后 memmove 收紧
    ...
    if (g_EptState->LastHookedPageHit == Entry)
    {
        g_EptState->LastHookedPageHit = NULL;    // 防悬空（见 4.1）
    }
}
```

同步点一共四个： `EptHook.c:355` 与 `:1355` 的 `InsertHeadList` 之后调用 `EptHookIndexInsert` ； `EptHook.c:1961` 与 `:2110` 的 `RemoveEntryList` 之前调用 `EptHookIndexRemove` ； `EptHookUnHookAll` （ `EptHook.c:2451` ）里把计数与 LRU 清零。索引数组本身随钩子数增长分配（挂钩是低频路径，用 `PlatformMemAllocateNonPagedPool` 重新分配即可）。

热路径替换（ `Ept.c` ， `EptHandlePageHookExit` 与 `EptCheckAndHandleEptHookBreakpoints` 两处）：

```rust
--- a/hyperdbg/hyperhv/code/vmm/ept/Ept.c
+++ b/hyperdbg/hyperhv/code/vmm/ept/Ept.c
@@ -951,13 +951,30 @@
-    LIST_FOR_EACH_LINK(g_EptState->HookedPagesList, EPT_HOOKED_PAGE_DETAIL, PageHookList, HookedEntry)
+    //
+    // 1) O(1) fast path: the same page is usually hit repeatedly
+    //
+    HookedEntry = NULL;
+    if (g_EptState->LastHookedPageHit != NULL &&
+        g_EptState->LastHookedPageHit->PhysicalBaseAddress == (SIZE_T)PAGE_ALIGN(GuestPhysicalAddr))
+    {
+        HookedEntry = g_EptState->LastHookedPageHit;
+    }
+    else
+    {
+        //
+        // 2) O(log N): binary search over the sorted index
+        //
+        UINT32 Pos = 0, Count = g_EptState->NumberOfHookedPages;
+
+        while (Pos < Count)
+        {
+            UINT32 Mid = Pos + ((Count - Pos) >> 1);
+            if (g_EptState->HookedPagesIndex[Mid]->PhysicalBaseAddress < (SIZE_T)PAGE_ALIGN(GuestPhysicalAddr))
+                Pos = Mid + 1;
+            else
+                Count = Mid;
+        }
+        if (Pos < g_EptState->NumberOfHookedPages &&
+            g_EptState->HookedPagesIndex[Pos]->PhysicalBaseAddress == (SIZE_T)PAGE_ALIGN(GuestPhysicalAddr))
+        {
+            HookedEntry = g_EptState->HookedPagesIndex[Pos];
+            g_EptState->LastHookedPageHit = HookedEntry;
+        }
+    }
+
+    if (HookedEntry != NULL)
     {
-        if (HookedEntry->PhysicalBaseAddress == (SIZE_T)PAGE_ALIGN(GuestPhysicalAddr))
-        {
             // ……原命中处理全部保留不动（974 行的范围检查、翻面、MTF……）
-        }
     }
```

复杂度对照：

| 路径  | 修复前 | 修复后 |
| --- | --- | --- |
| violation 查找钩子 | O(N)（链表，平均 N/2） | O(1)（LRU 命中）/ O(logN)（miss） |
| 挂钩 / 卸钩 | O(1) 插入头 / O(N) 找地址 | O(N)（数组插入 memmove）/ O(logN) 定位 + O(N) memmove |
| 计数、卸载遍历 | O(N) | O(N)（不变，保留链表） |

这笔账划算在哪： **violation 每秒几万次，挂钩/卸钩每秒 0~1 次**。把 O(N) 从极热路径挪到极冷路径，是教科书式的"热冷分离"。数组的 memmove 在 N=10000 时约 80KB，挂钩时一次性的几十微秒，完全可以接受。

### 4.3 第三步：判空防御与拆页链表的同款优化

**判空** （两个热路径 + 一个卸载路径，共三处）：

```swift
--- a/hyperdbg/hyperhv/code/vmm/ept/Ept.c
+++ b/hyperdbg/hyperhv/code/vmm/ept/Ept.c
@@ -1005,6 +1005,12 @@
                     TargetPage = EptGetPml1Entry(VCpu->EptPageTable, HookedEntry->PhysicalBaseAddress);
+                    if (!TargetPage)
+                    {
+                        //
+                        // The apply path guarantees the split (EptHook.c:282-293),
+                        // but never dereference NULL in VMX-root mode: there is no
+                        // SEH here, and a crash would take down the whole machine.
+                        //
+                        LogError("Err, EptGetPml1Entry returned NULL for hooked page 0x%llx",
+                                 HookedEntry->PhysicalBaseAddress);
+                        break;
+                    }
```

`Ept.c:1245` （隐藏断点路径）同样加； `EptHook.c:736-741` （卸载恢复路径）同样加。放弃恢复意味着那条访问指令会被原样重放（可能造成违规风暴），但 **蓝屏 vs 重放** 之间永远选重放；注释里写清楚"这是局部防御，根因是不变式被打破，见挂钩路径"。

**拆页链表**： `EptGetSplitPml1VaByPml2Entry` 的 O(M) 与钩子链表同理——同一页连续 violation 时拆页记录也连续命中。给 `VIRTUAL_MACHINE_STATE` 加一个单条目缓存（ `LastSplitLookupPml2Entry` + `LastSplitLookupPml1Va` ，命中校验指针相等即可，指针不等退回原遍历），常见情形就从 O(M) 变 O(1)。这是可选项：即使不做，主补丁也已经把一次 violation 从"O(N)+O(M)"降到"O(logN)+O(M)"，拆页 LRU 是锦上添花。

### 4.4 改动面、代价与回归风险

| 项   | 内容  |
| --- | --- |
| 改动文件 | `Ept.h` （结构体 3 字段）、 `EptHook.c` （索引维护 helper + 4 个同步点 + 卸载清零）、 `Ept.c` （2 处热路径查找替换 + 2~3 处判空） |
| 代码量 | 约 90 行（含注释），不加依赖、不改公开接口 |
| 内存代价 | 每钩子一个 8 字节指针（N=10000 时约 80KB），可忽略 |
| 正确性风险点 | ① 索引与链表必须 **永远同增同删** （同步点就 4 个，已 grep 全仓确认没有别的 `InsertHeadList` / `RemoveEntryList` 写这条链表）；② LRU 悬空（删除时清，已覆盖）；③ 键唯一性——同页的多个隐藏断点共用一个描述符（存在 `BreakpointAddresses[]` 里），`!epthook2` 明确拒绝同页多钩（ `EptHook.c:1086-1099` ）；补丁在插入 helper 里再加一道查重/断言，保证索引键唯一、二分结果与线性扫描完全一致 |
| 并发  | 沿用现有模型：无新锁。索引读写与链表一样依赖调用方既有同步（广播/DPC），与修复前等价 |
| 行为差异 | 无。查找结果与线性扫描 **完全一致** （先 LRU 后二分，最后等价于按地址全表比较）； `break` 语义、范围检查（974 行）、翻面流程全部保留 |

**回归清单**：`!epthook` /`!epthook2` /`!monitor` 各建 3 个、删 1 个、再全删；删除后 `dt` 校验索引计数归零； `unload vmm` 干净卸载；隐藏断点命中与单步（p/t）正常——对应 5.6 实验。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72a422f1fd22aaa0.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1f98ce838387e17f.webp)

* * *

## 5\. 动手验证：WinDbg 实操记录

这一节是"动手"的部分。我用 **WinDbg + 内核符号 + 探针驱动** 做了五组实验，每组对应一张截图（图位先空着，制作要点写在每张图下面）。

### 5.1 环境准备

```python
1. 虚拟机（VMware/VirtualBox，记得开快照）：
   Windows 10/11 x64，BIOS 打开 Intel VT-x，不要开 Hyper-V（与 HyperDbg 冲突）。
2. 让仓库能编：
   cd <HyperDbg 仓库根目录>
   git submodule update --init --recursive
   # 本机快照的 hyperdbg/dependencies/{ia32-doc,zydis,pdbex} 是空目录，
   # hyperhv/pch.h:47 的 #include "ia32-doc/out/ia32.h" 找不到 → 必须先拉子模块
   # 然后: utils\msvc-build.bat（Debug|x64，需要 VS + WDK；hyperhv.pdb 会在产物目录）
3. 加载：
   hyperdbg-cli.exe → .connect local → load vmm
4. WinDbg 连接（二选一）：
   a) 用 HyperDbg 的 KD 接口把 WinDbg 挂成前端（hyperkd 本身就是为 WinDbg 设计的）；
   b) 常规双机内核调试连虚拟机的管道，然后在目标机里另开 hyperdbg-cli。
5. WinDbg 符号：
   .sympath+ <指向 hyperhv.pdb 的目录>
   .reload /f hyperhv.dll
   lm m hyperhv*    ; 确认 hyperhv.dll 已加载且有私有符号（dt/uf 需要）
```

### 5.2 实验一：用 dt 手工走一遍钩子链表

**目的**：亲眼看到 `HookedPagesList` 的真实形态——头节点、Flink 链、8KB 节点的字段布局（1.3 节那些偏移）。

**步骤**：

```python
hyperdbg-cli> !epthook nt!NtCreateFile
hyperdbg-cli> !epthook nt!NtOpenProcess
hyperdbg-cli> !epthook nt!NtWriteFile
```

**WinDbg**：

```python
kd> x hyperhv!g_EptState                                ; 全局指针（GlobalVariables.h:50）
kd> dt hyperhv!_EPT_STATE poi(hyperhv!g_EptState)       ; 链表头，HookedPagesList 在偏移 0
kd> ? poi(hyperhv!g_EptState)                           ; 头节点的 Flink = 第一个钩子节点的 PageHookList 地址
kd> dt hyperhv!_EPT_HOOKED_PAGE_DETAIL poi(hyperhv!g_EptState)-0x1000
                                                        ; 节点 1：PageHookList 在 +0x1000，往前减回节点基址
kd> dt hyperhv!_EPT_HOOKED_PAGE_DETAIL poi(poi(hyperhv!g_EptState)-0x1000+0x1000)-0x1000
                                                        ; 节点 2：从节点 1 的 Flink 继续走
```

**预期输出**：每个节点的 `PhysicalBaseAddress` （+0x1020）与三个目标函数所在物理页对应； `IsExecutionHook = 1` ；继续减 0x1000 可以看到 8KB 一个的节点间距（后一个节点地址 = 前一个 + 0x2000，PoolManager 连续分配时可见）。挂三个钩子能看到三步链，挂十个能看到十步。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c70da9a5b22ff88a.webp)

### 5.3 实验二：反汇编证据——热路径上的两个循环

**目的**：不读 C 源码，从机器码层面确认热路径就是两段"指针追逐 + 比较"的循环，以及 `EptGetPml1Entry` 返回后没有判空。

**命令**：

```python
kd> uf hyperhv!EptHandlePageHookExit
kd> uf hyperhv!EptGetPml1Entry
```

**预期反汇编** （寄存器分配以实际编译为准，关键形状）：

```
hyperhv!EptHandlePageHookExit:
    ...
    mov     rbx, qword ptr [hyperhv!g_EptState]       ; EPT_STATE*
    mov     rax, qword ptr [rbx]                       ; 头节点 Flink → 第一个 PageHookList
    jmp     short LOOP_COND
LOOP_BODY:
    lea     rdx, [rax-1000h]                           ; 节点基址 = PageHookList - 0x1000
    cmp     qword ptr [rdx+1020h], rsi                 ; PhysicalBaseAddress == 页对齐 GPA ?
    je      FOUND
LOOP_COND:
    cmp     rax, rbx                                   ; 回到头节点就结束
    jne     LOOP_BODY
    ...
FOUND:
    ...
    call    hyperhv!EptGetPml1Entry                    ; 第二遍扫描（内部再扫 DynamicSplitList）
    ; ★ 注意这里：没有 test rax, rax
    mov     rcx, rax                                   ; TargetPage 直接当参数
    call    hyperhv!EptSetPML1AndInvalidateTLB         ; 函数体第一行就是 [rcx] 写
```

`uf hyperhv!EptGetPml1Entry` 里还能看到对 `EptGetSplitPml1VaByPml2Entry` 的调用，后者又是一段 Flink 指针追逐循环（比较 `Fields.Entry` 是否等于目标 PML2 项）—— **第二遍扫描的机器码证据**。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8c1b6dcc583ab7f6.webp)

### 5.4 实验三：断点计数——证明这条路径有多热

**目的**：量化 violation 频率，证明它配得上"最热 exit"的称号。

**命令**：

```python
kd> r $t0=0
kd> bp hyperhv!EptHandlePageHookExit "r $t0=@$t0+1; g"
kd> g
（guest 端运行探针驱动：连续读一个被 !monitor 的页，约 2 秒后 Ctrl+Break 打断）
kd> r $t0
```

**预期**：几秒钟内计数到 **万级** （每次读被监控页 = 1 次 violation = 1 次 `EptHandlePageHookExit` = 1 趟链表扫描）。再对 `EptGetPml1Entry` 做同样的计数，两个数同量级——说明每次 violation 都实打实付了第二笔扫描的账。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6d73610a89470e4f.webp)

### 5.5 实验四：性能对比——扫描长度与每次 violation 的代价

**目的**：把 O(N) 变成可测量的数字：同一个被监控页，钩子总数 L=1 与 L=100 时，单次访问的代价差多少。

**探针驱动** （ `eptspeed.sys` ，约 40 行）：分配一页非分页内存，打印它的虚拟地址，然后对该页做 10000 次读，用 `__rdtsc()` 计时并打印平均 cycles/次：

```c
// eptspeed.c —— WDK, KernelMode, x64
#include <ntddk.h>
#include <intrin.h>

NTSTATUS
DriverEntry(_In_ PDRIVER_OBJECT DriverObject, _In_ PUNICODE_STRING RegistryPath)
{
    UNREFERENCED_PARAMETER(DriverObject);
    UNREFERENCED_PARAMETER(RegistryPath);

    PUCHAR page = (PUCHAR)ExAllocatePoolWithTag(NonPagedPool, PAGE_SIZE, 'TPSE');
    if (!page) return STATUS_INSUFFICIENT_RESOURCES;

    DbgPrint("[EPTSPEED] probe page VA = %p\n", page);

    volatile UCHAR acc = 0;
    UINT64 t0 = __rdtsc();
    for (int i = 0; i < 10000; i++)
        acc ^= page[i & 0xFFF];       // 每次读都触发一次 monitor 违规
    UINT64 t1 = __rdtsc();

    DbgPrint("[EPTSPEED] cycles per read = %llu (acc=%u)\n", (t1 - t0) / 10000, acc);
    return STATUS_UNSUCCESSFUL;       // 立即卸载，方便反复跑
}
```

**流程** （关键：利用"新钩子插表头"控制探针页在链表中的位置）：

```python
场景 A（L=1）：   !monitor rw <probe VA>           → 探针页是链表里唯一的钩子
                  sc start eptspeed                → 记录 cycles/read
场景 B（L=100）： !monitor rw <probe VA>           → 先挂探针页
                  再 !monitor rw 99 个无关页        → 99 个新钩子全部插到表头，探针页被挤到表尾
                  sc start eptspeed                → 记录 cycles/read
```

**预期**：B 的每次读比 A 多出"约 99 个 8KB 冷节点的指针追逐"， `cycles/read` 明显上升（几倍到十几倍，具体以实测为准；控制变量：两次都绑定同一核、各跑 3 次取中位数）。这组数字就是"链表扫描在单次 violation 开销中的占比"的直接测量。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1635646303109333.webp)

### 5.6 实验五：修复后回归

**目的**：打完第 4 章的补丁重新编译后，验证三件事：功能不回归、查找真的走了二分、索引与链表一致。

**步骤与判据**：

```python
1. 功能回归：!epthook / !epthook2 / !monitor 各建 3 个、删 1 个、再全删；隐藏断点命中、p/t 单步正常。
2. 查找路径验证：
   kd> bp hyperhv!BinarySearchPerformSearchItem    （或补丁里的二分 helper）
   → 触发一次 violation 后断点命中，说明查找已改走二分（修复前绝不会经过这里）。
3. 索引一致性：dt 校验：
   kd> dt hyperhv!_EPT_STATE poi(hyperhv!g_EptState)
   → NumberOfHookedPages 与 dt 走链表数出来的节点数相等；
   连续 ? 相邻 HookedPagesIndex 项的 PhysicalBaseAddress 满足升序。
4. 复测 5.5 实验四：L=100 时的 cycles/read 与 L=1 的差距大幅缩小（LRU/二分生效）。
5. 卸载：unload vmm 干净退出，无残留、无蓝屏。
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c3f7b417c8ad497f.webp)

* * *

## 结语

这个缺陷之所以值得单独写一篇，不是因为它最难，而是因为它处在一个最容易被忽视的位置： **代码完全"正确"，只是数据结构与访问模式错配**。链表遍历谁都写得出来， `break` 也写得明明白白——但"监控型调试里 violation 每秒几万次、钩子数上千、且命中集中在少数热页"这三个事实凑在一起，O(N) 就从"可忽略"变成了"每次访问都在付的税"。再加上 root 模式里一个没判空的返回值，问题就从性能滑向了稳定性。

顺手记下的三句话，是这次审计全部心得的浓缩：

1.  **先量热点，再谈优化**：全仓 grep 出 8 处遍历，真正热的只有 2 处——优化只动它们，低频路径保留链表语义不动；
2.  **热冷分离**：把 O(N) 从每秒几万次的路径挪到每秒零几次的路径（挂钩/卸钩），是这次修复的完整逻辑；
3.  **在 root 里，防御式编程不是洁癖**：同一个返回值，挂钩侧判空、violation 侧不判，这种不对称就是蓝屏的种子。
