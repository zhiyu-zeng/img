---
title: 【看雪】一行 CR0，砸穿了 HyperDbg 的 CR4 监控——CR4 影子寄存器缺陷的审计、复现与修复
source: https://bbs.kanxue.com/thread-293753.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T08:20:55+08:00
trace_id: 49c8287e-eb03-47e6-a854-89a3d2a52edd
content_hash: b00e86a51ef23a6aa7ede489a25f2def56d867df24ae800d17877e0422e1d3da
status: synced
tags:
  - 看雪
  - 内核
  - 漏洞分析
series: null
feed_source: 看雪·逆向工程
ai_summary: HyperDbg 把 CR4 读影子寄存器误写成 `__readcr0()`，再叠加初始化时 mask=0 泄漏 CR4.VMXE、写路径原样提交非法 CR4，三个同源缺陷构成一条从 `!crwrite 4` 直达 VMRESUME 失败和蓝屏的崩溃链。
ai_summary_style: key-points
images_status:
  total: 15
  succeeded: 15
  failed_urls: []
notion_page_id: 42a75244-d011-81d3-aee1-eeca90b52442
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> HyperDbg 把 CR4 读影子寄存器误写成 `__readcr0()`，再叠加初始化时 mask=0 泄漏 CR4.VMXE、写路径原样提交非法 CR4，三个同源缺陷构成一条从 `!crwrite 4` 直达 VMRESUME 失败和蓝屏的崩溃链。
> 
> - **主 bug：** `ProtectedHv.c:415` 给 `VMCS_CTRL_CR4_READ_SHADOW` 写入的是 `__readcr0()`（复制粘贴），而 `!crwrite` 默认 mask 全 1，导致 guest 每次读 CR4 整寄存器等于 CR0，判定式 `cr4 == cr0`。
> - **视图机制：** 读 CR 永不触发 VM-exit，值由硬件按 `(CR & ~mask) | (shadow & mask)` 合成，VMM 无补救机会；写命中 mask 才 exit 且指令未执行，故 VMM 需自行补 `#GP(0)`。
> - **初始化泄漏：** `Vmx.c:921/924` 把 CR4 mask/shadow 都设为 0，而 `VmxFixCr4AndCr0Bits()` 已置 VMXE=1，guest 用 `mov rax,cr4; bt rax,13` 即可检测 hypervisor。
> - **崩溃链与修复：** 读-改-写会把垃圾值经 `Hv.c:213` 写入 `VMCS_GUEST_CR4`，VM-entry 固定位检查失败，`VmxVmresume` 失败分支 `__vmx_off()` 后 `ret` 落入悬空栈；修复须同时动三个文件约 60 行——mask 加 `X86_CR4_VMXE`、shadow 用 `GetGuestCr4()`、写路径按 FIXED0/1 投影并注入 GP。
> - **验证手段：** WinDbg `uf` 反汇编可见 CR4 分支 `mov rax, cr0`，探针驱动 `cr4probe.sys` 做 A/B 对比，修复后稳态零额外退出（仅 VMXE 写才 exit）。

> 审计对象：HyperDbg 仓库 master 快照（v0.18.1， `CHANGELOG.md:7` → `## [0.18.1.0] - 2026-04-09` ；版本常量见 `hyperdbg/include/SDK/headers/Constants.h:19-21` ）  
> 本文是一次完整的源码审计 + 复现 + 修复记录。文中所有 `文件:行号` 均以该快照为准并已逐行核对；本机快照不含 `.git` ，版本结论来自 CHANGELOG 与版本常量。
> 
> **一句话结论**：HyperDbg 把"CR4 的读影子（read shadow）"写成了 CR0——一个复制粘贴 bug；加上"初始化时 mask=0 导致 CR4.VMXE 泄漏"和"被模拟的 `mov cr4` 原样提交导致 VM-entry 失败"，三个缺陷同源串成一条完整的崩溃链。核心 bug 一行，整套修复三个文件、约 60 行。

* * *

## 目录

-   [0\. 摘要：一分钟看懂这个缺陷](#0-%E6%91%98%E8%A6%81%E4%B8%80%E5%88%86%E9%92%9F%E7%9C%8B%E6%87%82%E8%BF%99%E4%B8%AA%E7%BC%BA%E9%99%B7)
-   [1\. 背景：CR4、影子寄存器与"视图差"](#1-%E8%83%8C%E6%99%AFcr4%E5%BD%B1%E5%AD%90%E5%AF%84%E5%AD%98%E5%99%A8%E4%B8%8E%E8%A7%86%E5%9B%BE%E5%B7%AE)
-   [2\. 触发点：`!crwrite 4` 的完整旅程](#2-%E8%A7%A6%E5%8F%91%E7%82%B9crwrite-4-%E7%9A%84%E5%AE%8C%E6%95%B4%E6%97%85%E7%A8%8B)
-   [3\. 缺陷一：CR4 的 read shadow 被写成了 CR0](#3-%E7%BC%BA%E9%99%B7%E4%B8%80cr4-%E7%9A%84-read-shadow-%E8%A2%AB%E5%86%99%E6%88%90%E4%BA%86-cr0)
    -   [3.1 现场：一行复制粘贴](#31-%E7%8E%B0%E5%9C%BA%E4%B8%80%E8%A1%8C%E5%A4%8D%E5%88%B6%E7%B2%98%E8%B4%B4)
    -   [3.2 为什么 mask 全 1 最致命](#32-%E4%B8%BA%E4%BB%80%E4%B9%88-mask-%E5%85%A8-1-%E6%9C%80%E8%87%B4%E5%91%BD)
    -   [3.3 读路径没有"后悔药"](#33-%E8%AF%BB%E8%B7%AF%E5%BE%84%E6%B2%A1%E6%9C%89%E5%90%8E%E6%82%94%E8%8D%AF)
-   [4\. 缺陷二：mask=0，CR4.VMXE 拱手相送](#4-%E7%BC%BA%E9%99%B7%E4%BA%8Cmask0cr4vmxe-%E6%8B%B1%E6%89%8B%E7%9B%B8%E9%80%81)
    -   [4.1 `VmxFixCr4AndCr0Bits` 埋下的雷](#41-vmxfixcr4andcr0bits-%E5%9F%8B%E4%B8%8B%E7%9A%84%E9%9B%B7)
    -   [4.2 两条指令的 hypervisor 指纹](#42-%E4%B8%A4%E6%9D%A1%E6%8C%87%E4%BB%A4%E7%9A%84-hypervisor-%E6%8C%87%E7%BA%B9)
    -   [4.3 为什么不能直接把 guest CR4 的 VMXE 清掉](#43-%E4%B8%BA%E4%BB%80%E4%B9%88%E4%B8%8D%E8%83%BD%E7%9B%B4%E6%8E%A5%E6%8A%8A-guest-cr4-%E7%9A%84-vmxe-%E6%B8%85%E6%8E%89)
-   [5\. 缺陷三：写路径原样提交，VMRESUME 失败后走向悬空栈](#5-%E7%BC%BA%E9%99%B7%E4%B8%89%E5%86%99%E8%B7%AF%E5%BE%84%E5%8E%9F%E6%A0%B7%E6%8F%90%E4%BA%A4vmresume-%E5%A4%B1%E8%B4%A5%E5%90%8E%E8%B5%B0%E5%90%91%E6%82%AC%E7%A9%BA%E6%A0%88)
    -   [5.1 `Hv.c:211` 的"忠实搬运"](#51-hvc211-%E7%9A%84%E5%BF%A0%E5%AE%9E%E6%90%AC%E8%BF%90)
    -   [5.2 `VmxVmresume` 的失败分支](#52-vmxvmresume-%E7%9A%84%E5%A4%B1%E8%B4%A5%E5%88%86%E6%94%AF)
    -   [5.3 三个缺陷串成的完整崩溃链](#53-%E4%B8%89%E4%B8%AA%E7%BC%BA%E9%99%B7%E4%B8%B2%E6%88%90%E7%9A%84%E5%AE%8C%E6%95%B4%E5%B4%A9%E6%BA%83%E9%93%BE)
-   [6\. 修复：三个文件、约 60 行](#6-%E4%BF%AE%E5%A4%8D%E4%B8%89%E4%B8%AA%E6%96%87%E4%BB%B6%E7%BA%A6-60-%E8%A1%8C)
    -   [6.1 补丁 1/3：ProtectedHv.c——一行主 bug + mask 生命周期](#61-%E8%A1%A5%E4%B8%81-13protectedhvc%E4%B8%80%E8%A1%8C%E4%B8%BB-bug--mask-%E7%94%9F%E5%91%BD%E5%91%A8%E6%9C%9F)
    -   [6.2 补丁 2/3：Vmx.c——初始化就把 VMXE 藏起来](#62-%E8%A1%A5%E4%B8%81-23vmxc%E5%88%9D%E5%A7%8B%E5%8C%96%E5%B0%B1%E6%8A%8A-vmxe-%E8%97%8F%E8%B5%B7%E6%9D%A5)
    -   [6.3 补丁 3/3：Hv.c——把 guest 的意图与 VM-entry 合法性分开](#63-%E8%A1%A5%E4%B8%81-33hvc%E6%8A%8A-guest-%E7%9A%84%E6%84%8F%E5%9B%BE%E4%B8%8E-vm-entry-%E5%90%88%E6%B3%95%E6%80%A7%E5%88%86%E5%BC%80)
    -   [6.4 为什么"只修一行"会引入新崩溃](#64-%E4%B8%BA%E4%BB%80%E4%B9%88%E5%8F%AA%E4%BF%AE%E4%B8%80%E8%A1%8C%E4%BC%9A%E5%BC%95%E5%85%A5%E6%96%B0%E5%B4%A9%E6%BA%83)
-   [7\. 动手验证：WinDbg 实操记录](#7-%E5%8A%A8%E6%89%8B%E9%AA%8C%E8%AF%81windbg-%E5%AE%9E%E6%93%8D%E8%AE%B0%E5%BD%95)
    -   [7.1 环境准备](#71-%E7%8E%AF%E5%A2%83%E5%87%86%E5%A4%87)
    -   [7.2 实验一：反汇编证据](#72-%E5%AE%9E%E9%AA%8C%E4%B8%80%E5%8F%8D%E6%B1%87%E7%BC%96%E8%AF%81%E6%8D%AE)
    -   [7.3 实验二：断点与参数](#73-%E5%AE%9E%E9%AA%8C%E4%BA%8C%E6%96%AD%E7%82%B9%E4%B8%8E%E5%8F%82%E6%95%B0)
    -   [7.4 实验三：探针驱动 A/B 对比](#74-%E5%AE%9E%E9%AA%8C%E4%B8%89%E6%8E%A2%E9%92%88%E9%A9%B1%E5%8A%A8-ab-%E5%AF%B9%E6%AF%94)
    -   [7.5 实验四：崩溃实验（危险，可选）](#75-%E5%AE%9E%E9%AA%8C%E5%9B%9B%E5%B4%A9%E6%BA%83%E5%AE%9E%E9%AA%8C%E5%8D%B1%E9%99%A9%E5%8F%AF%E9%80%89)
    -   [7.6 实验五：修复后回归](#76-%E5%AE%9E%E9%AA%8C%E4%BA%94%E4%BF%AE%E5%A4%8D%E5%90%8E%E5%9B%9E%E5%BD%92)
-   [结语](#%E7%BB%93%E8%AF%AD)

* * *

## 0\. 摘要：一分钟看懂这个缺陷

HyperDbg 的 `!crwrite` 命令用来监控控制寄存器（CR0/CR4）的修改，底层靠的是 VMCS 里两个字段：

-   **guest/host mask**：哪些位被 VMM"接管"；
-   **read shadow**：guest 读这个寄存器时，被掩码位看到的"影子值"。

我在 `hyperdbg/hyperhv/code/vmm/vmx/ProtectedHv.c:415` 发现： **CR4 分支把 `__readcr0()` 写进了 CR4 的 read shadow**——上一行还是 `__readcr0()` （CR0 分支，正常），下一行复制粘贴忘了改。而 `!crwrite 4` 的默认 mask 是 **全 1**，于是 guest 里每一条 `mov rax, cr4` 拿到的都是 CR0。这只是第一个缺陷。

顺着这条线往下查，又发现两个同源问题：

1.  **初始化泄漏**： `Vmx.c:921/924` 把 CR4 的 mask 和 shadow 都设成 0。mask=0 意味着 shadow 被硬件完全忽略，guest 读 CR4 拿到的就是真实 CR4——而真实 CR4 的 bit13（VMXE）是 HyperDbg 自己置 1 的。guest 用两条指令（ `mov rax,cr4; bt rax,13` ）就能确认自己头顶有个 hypervisor。
2.  **写路径裸奔**： `Hv.c:211-216` 把 guest 请求的 CR4 **原样** 写进 `VMCS_GUEST_CR4` 。一旦按缺陷 2 的修法把 VMXE 掩起来，guest 写 `VMXE=0` 就会 VM-exit 到这里，然后这个非法值被原样提交，违反 VM-entry 的 fixed-bit 检查 → `VMRESUME` 返回 VMfailValid → 而 `VmxVmresume()` 的失败分支（ `Vmx.c:1050-1061` ）只会 `__vmx_off()` 后返回——返回的栈已经被汇编桩展开，等于跳进深渊。

三个缺陷，一个根： **对"guest 眼里的 CR4"和"VM-entry 需要的 CR4"没有分开管理**。修复三个文件约 60 行，不动架构；最核心的主 bug 是一行。

* * *

## 1\. 背景：CR4、影子寄存器与"视图差"

### 1.1 CR4 是什么，VMXE 位为什么特殊

CR4 是 x86 的控制寄存器之一，一堆"总开关"都在这：PAE、PGE、SMEP、SMAP、FSGSBASE、PCID……以及我们这个故事的主角—— **bit13：VMXE（VMX-Enable）**，值 `0x2000` （ `Constants.h:641` ： `#define X86_CR4_VMXE 0x2000` ）。

VMXE 位特殊在两个地方：

1.  **它是"进入 VMX 操作"的前置开关**： `VMXON` 之前必须先置位（HyperDbg 在 `AsmVmxOperation.asm:12-15` 里 `mov rax, cr4; or rax, 02000h; mov cr4, rax` 手动置上），VMX 操作期间 CPU 把它固定为 1、禁止清位——这是写死在 `IA32_VMX_CR4_FIXED0` （MSR 0x488）里的"必须为 1"位；只有 `VMXOFF` 之后才能清（ `Vmx.c:1206` 就是这么做的）。
2.  **裸机上它永远是 0**。Windows 自己从不设置 VMXE（它不虚拟化任何东西）。所以任何 guest 代码只要在 CR4 里看到 bit13=1，就等于看到了"我头顶有 hypervisor"的指纹——这属于 VM 检测中"指令层 / 寄存器层"的经典条目。

### 1.2 VMCS 里管 CR4 的三个字段

VMCS 是 Intel 定义的一块 4KB 的"控制面板"，分 Guest State / Host State / Control Fields 三大区。和 CR4 相关的字段有三个，分属两个区：

| 字段  | 所属区 | 含义  |
| --- | --- | --- |
| `VMCS_GUEST_CR4` （0x6820） | Guest State | guest 的"真值"。VM-exit 时 CPU 把 guest CR4 存进这里；VM-entry 时 CPU 把它装回物理 CR4， **并做合法性检查** |
| `VMCS_CTRL_CR4_GUEST_HOST_MASK` （0x6806） | Control Fields | 哪些位归 VMM 管 |
| `VMCS_CTRL_CR4_READ_SHADOW` （0x6826） | Control Fields | guest 读 CR4 时，被掩码位看到的影子值 |

（括号里的十六进制是 SDM 附录 B 的标准 VMCS 字段编码，后面 WinDbg 反汇编实验会直接用到。）

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/36dc1d2bcec526b2.webp)

### 1.3 一条公式，读与写两种命运

Intel SDM Vol 3C §25.3 规定了 VMX non-root 模式下 CR0/CR4 访问的"变形"行为，两条规则，方向完全不同：

**规则一：读（MOV from CR0/CR4）——永不产生 VM-exit，硬件现场合成。**

```python
guest: mov rax, cr4
        ↓ CPU 硬件直接算：
        rax = (CR4 & ~mask) | (read_shadow & mask)
```

-   mask 中为 1 的位：guest 看到的是 **shadow**；
-   mask 中为 0 的位：guest 看到的是 **真实 CR4**。

**规则二：写（MOV to CR0/CR4）——命中 mask 才产生 VM-exit，而且"先 exit 后执行"。**

```python
guest: mov cr4, rax
        ↓ CPU 先算：
        (old_cr4 ^ new_cr4) & mask != 0 ？
           是 → VM-exit（此刻 CR4 还没被写！）→ VMM 决定怎么写
           否 → 硬件直接生效，不打扰 VMM
```

两条规则合起来的推论，就是这篇审计的核心图景：

> **读是硬件的活，写才是 VMM 的活。** guest 读到什么 CR4，完全由"VMM 事先摆好的 mask+shadow"决定；读路径不产生 exit，所以 VMM 没有任何"读的时候补救"的机会。而写路径一旦 exit，指令 **还没执行**，真机本该产生的 `#GP(0)` （写保留位等）也必须由 VMM 自己补。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a4da4e2e72dd27c1.webp)

### 1.4 应有的语义：真值和影子，各给各的观众看

动手查代码之前，先想清楚这套机制 **应该** 长什么样：

-   `VMCS_GUEST_CR4` 是给 CPU 看的：VM-entry 时要过 fixed-bit 检查，所以真值区必须永远合法；
-   `CR4_GUEST_HOST_MASK` + `CR4_READ_SHADOW` 是给 guest 看的：guest 读到的每一位，要么来自真值、要么来自影子。

换句话说，mask+shadow 的设计初衷就是"同一个寄存器、两个视图"。举个经典用法：VMM 想强制保持 `CR0.WP=1` （防止 guest 改写页表），就可以把 WP 位放进 mask、真值区永远写 1，而影子值写 0——guest 以为自己成功关掉了写保护，CPU 那边却还在保护。 `ProtectedHv.c` 这个模块的定位正是如此：保证调试/监控相关的控制位不被误关，手段就是操纵 mask 和 shadow。

带着这个预期再去看代码就会发现，本文的三个缺陷全是"两个视图串台"：把 CR0 当 CR4（缺陷一）、把 VMM 的位泄漏给 guest（缺陷二）、把 guest 的意图当 VM-entry 的合法状态（缺陷三）。这是"概念懂了"和"代码写对了"之间最典型的一段距离。

* * *

## 2\. 触发点：!crwrite 4 的完整旅程

`!crwrite` 是 HyperDbg 的扩展命令，用法 `!crwrite [Cr] [mask] ...`，支持挂事件动作（ `sc` 短路、 `script` 、 `asm` ）。看 `crwrite.cpp` 的默认值：

```c
// libhyperdbg/code/debugger/commands/extension-commands/crwrite.cpp
57:     UINT64 TargetRegister              = 1;
58:     UINT64 MaskRegister                = 0xFFFFFFFFFFFFFFFF;   // ★ 默认 mask 全 1
...
155:     if (TargetRegister != VMX_EXIT_QUALIFICATION_REGISTER_CR0 && TargetRegister != VMX_EXIT_QUALIFICATION_REGISTER_CR4)
156:     {
157:         ShowMessages("please choose either 0 for cr0 or 4 for cr4\n");
...
167:     Event->Options.OptionalParam1 = TargetRegister;   // 4
172:     Event->Options.OptionalParam2 = MaskRegister;     // 0xFFFF...FF
```

所以一条光秃秃的 `!crwrite 4` ，实际含义是： **监控 CR4 的全部 64 位（mask=全 1），一有改动就 exit**。这条命令在源码里的完整旅程如下：

```python
CLI: !crwrite 4
  └─ crwrite.cpp:155-172        解析: 目标寄存器=4, mask=0xFFFF...FF, 打包成事件发内核
       └─ hyperkd ApplyEvents.c:888     ConfigureEnableMovToControlRegisterExitingOnSingleCore(CoreId, &Options)
            └─ hyperhv Configuration.c:528-530   DpcRoutineRunTaskOnSingleCore(→ DpcRoutinePerformEnableMovToControlRegisterExiting) 调度到目标核
                 └─ DpcRoutines.c:333/342        AsmVmxVmcall(VMCALL_ENABLE_MOV_TO_CONTROL_REGS_EXITING, 4, mask, 0)
                      │                          （VMCALL 功能号 = 0x26，见 Vmcall.h:255）
                      ▼ guest → VMM（VMCALL 是 guest 主动打给 VMM 的"电话"）
                 Vmcall.c:336-338      case VMCALL_ENABLE_MOV_TO_CONTROL_REGS_EXITING:
                                           HvSetMovControlRegsExiting(TRUE, 4, mask)
                      └─ Hv.c:555-558        HvSetMovControlRegsExiting → ProtectedHvSetMov2CrExiting(...)
                           └─ ProtectedHv.c:615-617 → ProtectedHvSetMovToCrVmexit(TRUE, 4, mask)
                                └─ ProtectedHv.c:414/415  ★ 缺陷一的案发现场（下一节）
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/35c02995d799a598.webp)

* * *

## 3\. 缺陷一：CR4 的 read shadow 被写成了 CR0

### 3.1 现场：一行复制粘贴

`hyperdbg/hyperhv/code/vmm/vmx/ProtectedHv.c:394-423` ，全文如下（**这是我本次审计的第一案发现场**）：

```c
394: VOID
395: ProtectedHvSetMovToCrVmexit(BOOLEAN Set, UINT64 ControlRegister, UINT64 MaskRegister)
396: {
397:     if (ControlRegister == VMX_EXIT_QUALIFICATION_REGISTER_CR0)
398:     {
399:         if (Set)
400:         {
401:             VmxVmwrite64(VMCS_CTRL_CR0_GUEST_HOST_MASK, MaskRegister);
402:             VmxVmwrite64(VMCS_CTRL_CR0_READ_SHADOW, __readcr0());      // ← CR0 分支：正确（顺带一提，见 6.1）
403:         }
...
410:     else if (ControlRegister == VMX_EXIT_QUALIFICATION_REGISTER_CR4)
411:     {
412:         if (Set)
413:         {
414:             VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, MaskRegister);
415:             VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, __readcr0());      // ← ★ BUG：应为 CR4
416:         }
...
423: }
```

CR4 分支的 mask 写对了， **read shadow 却写成了 `__readcr0()`**。402 行和 415 行只差两个字符（ `CR0` / `CR4` ），这就是复制粘贴 bug 的标准长相。

两个细节让这个 bug 更"正宗"：

1.  函数注释写着 *"Should be called in vmx-root"*——在 root 模式下， `__readcr0()` 读的是 **host CR0** （VM-exit 时从 host-state 区加载的），连"碰巧等于 guest CR0"都算不上严格成立；正确来源应是 `GetGuestCr4()` （ `ManageRegs.c:501` ，本质 `__vmx_vmread(VMCS_GUEST_CR4)` ）。
2.  全仓写 `VMCS_CTRL_CR4_*` 的只有 3 个文件、7 处： `Vmx.c:921/924` 、 `ProtectedHv.c:414/415/419/420` 、 `Hv.c:214` 。改之前不盘点，很容易漏掉"关闭事件时 mask 归 0"那条路径。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fe2c38febffb587b.webp)

### 3.2 为什么 mask 全 1 最致命

回到 1.3 的公式：

```python
guest 读到的 CR4 = (CR4 & ~mask) | (read_shadow & mask)
```

`!crwrite 4` 不带 mask 时， `MaskRegister = 0xFFFF_FFFF_FFFF_FFFF` （ `crwrite.cpp:58` ）。代入：

```python
(CR4 & ~全1) | (shadow & 全1) = 0 | shadow = shadow = CR0（缺陷一的值）
```

**mask 全 1 时，guest 每次读 CR4 拿到的就是 read shadow 本身——也就是 CR0。** 这不是"偶尔读错某一位"，是 **整个 64 位寄存器整体错位**。

比如我机器上（示例值，真实值因机器而异）：

| 场景  | guest 读 CR0 | guest 读 CR4 |
| --- | --- | --- |
| 加载 HyperDbg 前（裸机基线） | `0x0000000000800033` | `0x0000000000XX06F8` （bit13=0） |
| `!crwrite 4` 生效期间 | `0x0000000000800033` | `0x0000000000800033` ← **与 CR0 逐位相等** |

`print(cr4) == print(cr0)` 这个判据强到不可能是巧合——这是本缺陷最干净的判定式，也是 7.4 实验的验收标准。

### 3.3 读路径没有"后悔药"

这个缺陷最阴险的地方在于 **它无法在读路径上补救**：

-   `MOV from CR0/CR4` 在 VMX non-root 下 **永不产生 VM-exit** （VMCS 里根本没有"CR4-store exiting"这种控制位，只有 CR3 有 load/store exiting）；
-   读到的值由 CPU 硬件按公式现场合成，VMM 的 C 代码 **一行都不会执行**；
-   所以"在 exit handler 里改一下 shadow"这种常规思路在这里完全不成立——shadow 一旦写错，guest 的读结果立刻错，VMM 只能眼睁睁看着。

而 Windows 内核本来就会在读 CR4 的地方不少（例如上下文切换时保存/恢复处理器控制状态的路径），`!crwrite 4` 生效期间这些代码拿到的全是 CR0 派生的垃圾。更糟的是（联动缺陷三）：如果 guest 把读到的"CR4"再写回去（读-改-写），写路径会 exit 到 `Hv.c:211` ，把 CR0 的值当成 CR4 提交进 `VMCS_GUEST_CR4` ——下一轮 VM-entry 检查就悬了。这条链在 5.3 完整展开。

* * *

## 4\. 缺陷二：mask=0，CR4.VMXE 拱手相送

### 4.1 VmxFixCr4AndCr0Bits 埋下的雷

第二个缺陷在 VMCS 初始化， `Vmx.c:920-928` ：

```c
920:     VmxVmwrite64(VMCS_CTRL_CR0_GUEST_HOST_MASK, 0);
921:     VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, 0);      // ← mask=0 ⇒ shadow 被硬件忽略
922:
923:     VmxVmwrite64(VMCS_CTRL_CR0_READ_SHADOW, 0);
924:     VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, 0);
925:
926:     VmxVmwrite64(VMCS_GUEST_CR0, __readcr0());
927:     VmxVmwrite64(VMCS_GUEST_CR3, __readcr3());
928:     VmxVmwrite64(VMCS_GUEST_CR4, __readcr4());           // ← 这个值里带着 VMXE=1
```

按 1.3 的规则：mask=0 时公式退化为 `guest 读到 = CR4 真值` ，shadow 写什么都被忽略。于是问题变成" **928 行存进去的那个真值里有什么** "。

关键时序在 `Vmx.c:500-515` （ `VmxPerformVirtualizationOnSpecificCore` ，每个核走 DPC 执行）：

```c
510:     AsmEnableVmxOperation();      // ★ 汇编里置 CR4.VMXE=1（AsmVmxOperation.asm:12-15）
...
515:     VmxFixCr4AndCr0Bits();        // ★ 把 CR4 修正到满足 IA32_VMX_CR4_FIXED0/1
```

（真正的 `__vmx_on` 在紧随其后的 `VmxAllocateVmxonRegion()` 里执行—— `VmxRegions.c:77` 。全序是：510 置 VMXE → 515 修固定位 → 519 VMXON → 655 `VmxSetupVmcs()` ，所以到 928 行读 CR4 时，VMXE=1 已经是既成事实。）

`VmxFixCr4AndCr0Bits` （ `Vmx.c:541-566` ）做的是 VMX 启动前的标准动作——按固定位公式修正 CR4：

```c
560:     CrFixed.Flags = __readmsr(IA32_VMX_CR4_FIXED0);
561:     Cr4.AsUInt    = __readcr4();
562:     Cr4.AsUInt |= CrFixed.Fields.Low;    // "必须带上的都带上" —— 包括 VMXE(bit13)
563:     CrFixed.Flags = __readmsr(IA32_VMX_CR4_FIXED1);
564:     Cr4.AsUInt &= CrFixed.Fields.Low;
565:     __writecr4(Cr4.AsUInt);
```

`FIXED0` 里 bit13 为 1（VMX 操作下 VMXE 必须为 1），所以这一步之后 **CR4.VMXE = 1**。而 `VmxFixCr4AndCr0Bits()` 先于 `VmxSetupVmcs()` （ `Vmx.c:655` 调用、`:820` 定义）在同一个核上执行，所以 928 行的 `__readcr4()` 存进 `VMCS_GUEST_CR4` 的值 **一定带着 VMXE=1**，且这个位对 guest 完全可见（mask=0）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dae94fa40e2ed869.webp)

### 4.2 两条指令的 hypervisor 指纹

VMXE=1 泄漏给 guest，意味着任何能跑到 CPL0 的代码（驱动、内核模块、被利用的漏洞代码）都可以用 **两条指令** 完成检测：

```asm
    mov rax, cr4        ; rax 的 bit13 = 1 ？
    bt  rax, 13
    jc  hypervisor_detected
```

裸机上这段代码的 `jc` 永远不跳（VMXE 恒 0）；在 HyperDbg 上 **必然跳**——CR4 的 mask=0、shadow 无效，透明模式（hyperevade 模块）也不管 CR4 读路径，它目前只处理 CPUID/MSR/进程列表那几条足迹。这是教科书级的 hypervisor 指纹，比 CPUID hypervisor bit 更隐蔽——CPUID 位好歹是 SDM 强制、业界都知道要藏，而 CR4.VMXE 是 HyperDbg 自己"不小心"留下的。

对抗 VM 检测的正确思路从来不是"阻止查询"——阻止本身就是异常信号——而是 **每次被观察时都给出符合物理机预期的答案**。修法不是拦 `mov cr4` （拦读拦不住，见 1.3），而是 **让读操作天然得到"bit13=0"的答案**——这正是下一节 mask+shadow 的活。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2e696fe04c4a1bac.webp)

### 4.3 为什么不能直接把 guest CR4 的 VMXE 清掉

看到这里，直觉修法可能是"928 行存之前把 VMXE 清掉，让 guest 的真值里就没有这个位"。 **这条路走不通**，原因正是 VMX 的固定位规则：

> VM-entry 时，CPU 会对 guest-state 区做 fixed-bit 检查（SDM Vol 3C §26.3.1，引用 §23.8）： `IA32_VMX_CR4_FIXED0` 中为 1 的位， **guest CR4 必须为 1**——VMXE 恰好就是这一位。把 `VMCS_GUEST_CR4` 里的 VMXE 清 0，等于让 VMRESUME 必然 VMfailValid。

所以 guest-state 区的 CR4 **必须** 保留 VMXE=1（这是给 CPU 看的），而 guest 读到的 CR4 **必须** 是 VMXE=0（这是给 guest 看的）。两个观众、两个视图，唯一能同时满足的机制就是：

```python
mask  |= VMXE          // 把 bit13 交给 VMM 管
shadow = guest_cr4 & ~VMXE   // 影子值里永远没有 bit13
```

读的时候：bit13 是掩码位 → 来自 shadow → 0 ✓；VM-entry 的时候：CPU 检查的是 `VMCS_GUEST_CR4` （真值区）→ bit13=1 ✓。 **两个视图从此各归各的：真值给 CPU，影子给 guest。** 这就是"视图差"思想在控制寄存器上的精确落地。

* * *

## 5\. 缺陷三：写路径原样提交，VMRESUME 失败后走向悬空栈

### 5.1 Hv.c:211 的"忠实搬运"

guest 写 CR4 且命中 mask 时，走这条路径（我核对过每一跳）：

```python
guest: mov cr4, rax      （(old^new)&mask != 0）
  └─ VM-exit，Exit Reason = 28（MOV CR）
       └─ Vmexit.c:133-141   case VMX_EXIT_REASON_MOV_CR → DispatchEventMovToFromControlRegisters(VCpu)
            └─ Dispatch.c:765     读 exit qualification（哪个 CR、方向、源寄存器）
                 ├─ Dispatch.c:792  触发 CONTROL_REGISTER_MODIFIED 的 pre-event（用户脚本/条件动作在这层）
                 └─ Dispatch.c:806  HvHandleControlRegisterAccess(VCpu, qual)   （Hv.c:140）
                      └─ Hv.c:211-216：
211:                         case VMX_EXIT_QUALIFICATION_REGISTER_CR4:
212:
213:                             VmxVmwrite64(VMCS_GUEST_CR4, *RegPtr);            // ★ guest 要什么就存什么
214:                             VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, *RegPtr); // ★ 影子也是它
215:
216:                             break;
```

问题出在 213 行： **把 guest 请求的值原样写进 `VMCS_GUEST_CR4`**。这个行为在"mask 全 1、shadow 是 CR0"的缺陷一下，会让 guest 的一次读-改-写把 CR0 派生值灌进真值区；即使缺陷一不存在，它也有独立的问题—— **不做任何 VM-entry 合法性投影**。

这里要和 1.3 的规则二联系起来："先 exit 后执行"意味着：

-   exit 时 CR4 **还没被写** （真机上该有的 `#GP(0)` 也没有发生）；
-   所以 VMM 有两个义务：① 把 guest 的意图写进状态；② **替 CPU 做合法性裁决** （写保留位 → 补 `#GP` ；VMXE=0 → 真值区保留 1、只在影子里体现 0）。
-   现在的代码只做了 ①，而且 ① 还做错了（不投影）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3558ce39a5cfc378.webp)

### 5.2 VmxVmresume 的失败分支

如果 `VMCS_GUEST_CR4` 违反了 fixed-bit 检查， `VMRESUME` 不会切换世界，而是返回 VMfailValid——CPU 把错误码写进 `VMCS_VM_INSTRUCTION_ERROR` ，RIP 落到 `__vmx_vmresume()` 的下一条指令。看 HyperDbg 怎么收场， `Vmx.c:1039-1061` ：

```c
1039: VOID
1040: VmxVmresume()
1041: {
1042:     UINT64 ErrorCode = 0;
1043:
1044:     __vmx_vmresume();
1045:
1046:     //
1047:     // if VMRESUME succeed will never be here !
1048:     //
1050:     __vmx_vmread(VMCS_VM_INSTRUCTION_ERROR, &ErrorCode);
1051:     __vmx_off();                     // ★ VT-x 关了，但 HasLaunched 还是 TRUE、CR4.VMXE 还是 1
...
1058:     LogError("Err, in executing VMRESUME, status : 0x%llx, last VM-exit reason: 0x%x",
1059:              ErrorCode,
1060:              g_GuestState[KeGetCurrentProcessorNumberEx(NULL)].ExitReason);
1061: }                                    // ★ 函数返回 → 返回地址早已被汇编桩弹掉
```

注释自己都写着 "It's such a bad error because we don't where to go!"（原文如此）——因为 **这个函数是被 `jmp` 进来的**。看 `AsmVmexitHandler.asm:133-141` ：

```
133:     add     rsp, 0110h        ; 把 XMM 保存区（0x110 字节）弹掉
137:     popfq                     ; 恢复 RFLAGS
141:     jmp VmxVmresume           ; ★ 不是 call！栈上没有返回地址
```

正常流程： `VMRESUME` 成功 → 世界切换， `jmp` 无所谓。失败流程： `VmxVmresume` 执行到 1061 的 `}` ，编译器生成 `ret` —— **栈顶是 VM-exit 现场被展开后的残留数据**， `ret` 弹出一个垃圾地址当 RIP。接下来是蓝屏、挂死还是随机代码执行，取决于那 8 字节的"运气"。更糟的是 1051 行的 `__vmx_off()` 已经关了 VT-x，却没人恢复 `CR4.VMXE` 、没人把 `HasLaunched` 置 FALSE，整个核的状态完全撕裂。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4d5e1a9d7e83f8c2.webp)

### 5.3 三个缺陷串成的完整崩溃链

把三个缺陷按时间轴串起来，就是一条完整的攻击/事故链：

```
① 加载 HyperDbg（默认无 !crwrite）
   Vmx.c:921/924  mask=0, shadow=0
   ⇒ guest 读 CR4 = 真值，bit13(VMXE)=1 泄漏        [缺陷二：指纹]

② 攻击者/用户执行 !crwrite 4（默认 mask 全 1）
   ProtectedHv.c:415  shadow = CR0
   ⇒ guest 读 CR4 = CR0                             [缺陷一：视图崩坏]

③ guest 内任意"读-改-写 CR4"的代码（或被诱导的路径）
   v = __readcr4();        // v = CR0（因为①的公式）
   v ^= (1<<7); __writecr4(v);   // 写命中全 1 mask ⇒ VM-exit
   ⇒ Hv.c:213 把 CR0 派生的垃圾写进 VMCS_GUEST_CR4   [缺陷三：裸奔提交]

④ 下一轮 VMRESUME
   CPU 对 guest-state 做 fixed-bit 检查
   （FIXED0 要求 VMXE=1，而 CR0 的 bit13=0；还可能有其他 FIXED0 位不符）
   ⇒ VMRESUME 返回 VMfailValid
   ⇒ Vmx.c:1050 读错误码 → 1051 __vmx_off() → 1061 ret 进悬空栈
   ⇒ 蓝屏 / 该核挂死 / hyperlog 留下 "Err, in executing VMRESUME"
```

注意第 ③ 步不需要攻击者"故意"： **只要 `!crwrite 4` 生效，guest 里任何读 CR4 后写回的常规代码路径都可能踩中**——它读到的是 CR0，写回的就是"CR0 冒充的 CR4"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5107a3564aae6a50.webp)

* * *

## 6\. 修复：三个文件、约 60 行

> 原则：① 不改架构；② 沿用仓库风格（clang-format、 `VmxVmwrite64` 封装）；③ **三个文件是一个不可拆的变更集**—— `Vmx.c` 的 mask 会让"清 VMXE"的写变成 VM-exit，所以必须同时修 `Hv.c` 的写路径，否则引入新的崩溃路径（6.4 细说）。  
> ⚠️ 下面 diff 的 `@@` 行号/计数是评审用手写近似值，落地时按 hunk 原文对齐。

### 6.1 补丁 1/3：ProtectedHv.c——一行主 bug + mask 生命周期

```swift
--- a/hyperdbg/hyperhv/code/vmm/vmx/ProtectedHv.c
+++ b/hyperdbg/hyperhv/code/vmm/vmx/ProtectedHv.c
@@ -394,28 +394,45 @@
  VOID
  ProtectedHvSetMovToCrVmexit(BOOLEAN Set, UINT64 ControlRegister, UINT64 MaskRegister)
  {
      if (ControlRegister == VMX_EXIT_QUALIFICATION_REGISTER_CR0)
      {
          if (Set)
          {
              VmxVmwrite64(VMCS_CTRL_CR0_GUEST_HOST_MASK, MaskRegister);
-            VmxVmwrite64(VMCS_CTRL_CR0_READ_SHADOW, __readcr0());
+            //
+            // MOV from CR never causes a VM-exit: the CPU composes the value
+            // as (CR0 & ~mask) | (shadow & mask). We are in VMX-root mode
+            // here, so __readcr0() would return the *host* CR0; read the
+            // guest's value from the VMCS instead.
+            //
+            VmxVmwrite64(VMCS_CTRL_CR0_READ_SHADOW, GetGuestCr0());
          }
          else
          {
              VmxVmwrite64(VMCS_CTRL_CR0_GUEST_HOST_MASK, 0);
              VmxVmwrite64(VMCS_CTRL_CR0_READ_SHADOW, 0);
          }
      }
      else if (ControlRegister == VMX_EXIT_QUALIFICATION_REGISTER_CR4)
      {
+        //
+        // CR4.VMXE belongs to the debugger: it must stay 1 in the guest-state
+        // area (VM-entry checks it against IA32_VMX_CR4_FIXED0) while the guest
+        // must never observe it. Mask the bit unconditionally and always clear
+        // it in the read shadow.
+        //
+        UINT64 Cr4Mask  = MaskRegister | X86_CR4_VMXE;
+        UINT64 GuestCr4 = GetGuestCr4();
+
          if (Set)
          {
-            VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, MaskRegister);
-            VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, __readcr0());
+            VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, Cr4Mask);
+            VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, GuestCr4 & ~X86_CR4_VMXE);
          }
          else
          {
-            VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, 0);
-            VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, 0);
+            //
+            // Tearing the event down must NOT un-mask CR4.VMXE, otherwise the
+            // hiding is silently undone the moment the event is cleared.
+            //
+            VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, X86_CR4_VMXE);
+            VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, GuestCr4 & ~X86_CR4_VMXE);
          }
      }
  }
```

要点：

-   主 bug 一行： `__readcr0()` → **`GetGuestCr4()`** （ `ManageRegs.c:501` ，root 模式下是 `__vmx_vmread` ，安全）。
-   CR0 分支顺手修正： `__readcr0()` → `GetGuestCr0()` （ `ManageRegs.c:460` ）——root 模式下前者读的是 host CR0，语义本就该是 guest 的值。
-   **关闭事件时不能把 mask 归 0**：否则 VMXE 的隐藏会被一起撤销（这是"只改一行"会漏掉的第二个点，见 6.4）。
-   `X86_CR4_VMXE` 仓库里已有（ `Constants.h:641` ），不用加新宏。

### 6.2 补丁 2/3：Vmx.c——初始化就把 VMXE 藏起来

```swift
--- a/hyperdbg/hyperhv/code/vmm/vmx/Vmx.c
+++ b/hyperdbg/hyperhv/code/vmm/vmx/Vmx.c
@@ -917,12 +917,22 @@
      VmxVmwrite64(VMCS_CTRL_CR0_GUEST_HOST_MASK, 0);
-    VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, 0);
 
      VmxVmwrite64(VMCS_CTRL_CR0_READ_SHADOW, 0);
-    VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, 0);
+
+    //
+    // CR4.VMXE was set to 1 by VmxFixCr4AndCr0Bits() before this function runs
+    // (Vmx.c:515). It must stay 1 in the guest-state area, otherwise VM-entry
+    // fails the fixed-bit check (SDM 26.3.1), but a guest that can see it has a
+    // one-instruction hypervisor fingerprint. Mask the bit and let the read
+    // shadow report it as 0.
+    //
+    VmxVmwrite64(VMCS_CTRL_CR4_GUEST_HOST_MASK, X86_CR4_VMXE);
+    VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, __readcr4() & ~X86_CR4_VMXE);
 
      VmxVmwrite64(VMCS_GUEST_CR0, __readcr0());
      VmxVmwrite64(VMCS_GUEST_CR3, __readcr3());
-    VmxVmwrite64(VMCS_GUEST_CR4, __readcr4());
+    //
+    // __readcr4() already satisfies IA32_VMX_CR4_FIXED0/1 here because
+    // VmxFixCr4AndCr0Bits() applied them, so VM-entry stays legal.
+    //
+    VmxVmwrite64(VMCS_GUEST_CR4, __readcr4());
```

要点：

-   `VMCS_GUEST_CR4` 那行其实不用改；diff 里保留是为了让 review 看到"我检查过 VM-entry 合法性"，实际提交可只动 mask/shadow 两行。
-   mask 从 0 变成 `X86_CR4_VMXE` 的稳态代价：只有"改动 VMXE 的写"才新增 VM-exit，Windows/Linux 正常路径从不碰 VMXE ⇒ **稳态零额外开销**；读路径本来就是硬件合成，也不产生 exit。

### 6.3 补丁 3/3：Hv.c——把 guest 的意图与 VM-entry 合法性分开

```swift
--- a/hyperdbg/hyperhv/code/vmm/vmx/Hv.c
+++ b/hyperdbg/hyperhv/code/vmm/vmx/Hv.c
@@ -208,9 +208,41 @@
-        case VMX_EXIT_QUALIFICATION_REGISTER_CR4:
-
-            VmxVmwrite64(VMCS_GUEST_CR4, *RegPtr);
-            VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, *RegPtr);
-
-            break;
+        case VMX_EXIT_QUALIFICATION_REGISTER_CR4:
+        {
+            UINT64 NewCr4    = *RegPtr;
+            UINT64 Cr4Fixed0 = __readmsr(IA32_VMX_CR4_FIXED0) & 0xffffffff;
+            UINT64 Cr4Fixed1 = __readmsr(IA32_VMX_CR4_FIXED1) & 0xffffffff;
+
+            //
+            // MOV to CR4 exits *before* the instruction is executed, so the
+            // architectural #GP(0) for reserved / unsupported bits is ours to
+            // emulate. #GP is a fault: RIP must stay on the faulting
+            // instruction, hence the suppression of the RIP increment.
+            //
+            if (NewCr4 & ~Cr4Fixed1)
+            {
+                HvSuppressRipIncrement(VCpu);
+                EventInjectGeneralProtection();
+                break;
+            }
+
+            //
+            // Keep the guest-state area legal for VM-entry: bits that VMX
+            // operation fixes to 1 (CR4.VMXE) stay 1, while the guest's
+            // requested value is what it reads back through the read shadow.
+            // (The shadow is only consulted because CR4.VMXE is masked.)
+            //
+            VmxVmwrite64(VMCS_GUEST_CR4, (NewCr4 & Cr4Fixed1) | Cr4Fixed0);
+            VmxVmwrite64(VMCS_CTRL_CR4_READ_SHADOW, NewCr4);
+
+            break;
+        }
```

要点：

-   `IA32_VMX_CR4_FIXED0/1` 的用法仓库里已有先例（ `Vmx.c:560-564` ），只取低 32 位（guest CR4 高 32 位必须为 0，SDM 26.3.1）。
-   `HvSuppressRipIncrement(VCpu)` （ `Hv.c:319-323` ）+ `EventInjectGeneralProtection()` （ `Events.c:61-70` ）： **顺序很重要，先抑制再注入** （ `#GP` 是 fault：异常帧的 RIP 必须停在出错指令上；不先抑制， `Vmexit.c:348` 的收尾逻辑会把 RIP 推进到下一条指令）。
-   代价：CR4 写路径多两次 `__readmsr` 。`!crwrite 4` 生效时每次 CR4 写本来就要一次 >1000 cycles 的 VM-exit，两次 rdmsr（约 20-30 cycles，root 内不产生 exit）可忽略；也可在初始化时缓存到全局。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/29295f8510c3cea7.webp)

### 6.4 为什么"只修一行"会引入新崩溃

这是整个修复方案里最值得讲的一个工程判断—— **缺陷之间是耦合的**：

1.  只把 415 行改成 `GetGuestCr4()` ：修复了 `!crwrite 4` 期间的读视图。但 `!crwrite 4` 的默认 mask 是全 1，其中包含 VMXE 位；guest 读到的 CR4 里 bit13 来自 shadow。如果 shadow 里有 VMXE（guest 真值里有），泄漏依旧。
2.  只改 `Vmx.c` 初始化（mask 加入 VMXE、shadow 清 VMXE）： **立刻把"清 VMXE"的写变成 VM-exit** （之前 mask=0 不 exit）。这条 exit 走到 `Hv.c:213` ，把 `VMXE=0` 原样写进 `VMCS_GUEST_CR4` → VM-entry 失败。也就是说， **只修缺陷 2 等于亲手接通了缺陷 3 的崩溃电路**。
3.  所以三个文件必须一起交： `Vmx.c` 负责"藏"， `ProtectedHv.c` 负责"事件生命周期里一直藏"， `Hv.c` 负责"写路径把意图和合法性分开"。

这就是\*\*"顺着调用链评估副作用"\*\*——修一个 bug 之前，先问"这条新开的 exit 会流到哪儿"。

修复后的 A/B 期望值（7.4 实验的验收表）：

| 场景  | 修前（缺陷态） | 修后（期望） |
| --- | --- | --- |
| 不启用 `!crwrite` ，guest 读 CR4 | bit13 = **1** （泄漏） | bit13 = **0** |
| `!crwrite 4` （默认 mask 全 1） | `cr4 == cr0` （逐位相等） | `cr4` 与基线一致（bit13=0） |
| `!crwrite 4 mask 0x100000` （只掩 SMEP） | bit20 取自 CR0 的 bit20，与真值不符 | bit20 = 真值，其余位不受影响 |
| 清除该事件后 | mask 归 0，bit13 又变回 1（隐藏被撤销） | bit13 仍为 0 |
| guest 读-改-写 CR4 | 可能 VM-entry 失败 → 蓝屏 | 正常完成，读回值符合预期 |

* * *

## 7\. 动手验证：WinDbg 实操记录

这一节是"动手"的部分。我用 **WinDbg + 内核符号 + 探针驱动** 做了五组实验，每组对应一张截图（图位先空着，制作要点写在每张图下面）。

### 7.1 环境准备

```python
1. 虚拟机（VMware/VirtualBox，记得开快照）：
   Windows 10/11 x64，BIOS 打开 Intel VT-x，不要开 Hyper-V（与 HyperDbg 冲突）。
2. 让仓库能编：
   cd <HyperDbg 仓库根目录>
   git submodule update --init --recursive
   # 本机当前快照的 hyperdbg/dependencies/{ia32-doc,zydis,pdbex} 是空目录，
   # hyperhv/pch.h:47 的 #include "ia32-doc/out/ia32.h" 找不到 → 必须先拉子模块
   # 然后: utils\msvc-build.bat（Debug|x64，需要 VS + WDK）
3. 加载：
   hyperdbg-cli.exe → .connect local → load vmm
4. WinDbg 连接（二选一）：
   a) 用 HyperDbg 的 KD 接口把 WinDbg 挂成前端（hyperkd 本身就是为 WinDbg 设计的）；
   b) 常规双机内核调试连虚拟机的管道，然后在目标机里另开 hyperdbg-cli。
5. WinDbg 符号：
   .sympath+ D:\...\hyperdbg\build\bin\Debug   ; 指到 hyperhv.pdb 所在目录
   .reload /f hyperhv.dll
   lm m hyperhv*    ; 确认 hyperhv.dll 已加载且有符号
```

### 7.2 实验一：反汇编证据

**目的**：不读 C 源码，直接从机器码层面证明"CR4 分支写的是 CR0"。

**命令**：

```python
kd> uf hyperhv!ProtectedHvSetMovToCrVmexit
```

**预期反汇编** （ `VmxVmwrite64` 在 `Vmx.c:121-126` 是 `inline` 函数；Debug 构建一般不内联、会看到 `call` 形态，寄存器分配以实际编译为准）：

```
hyperhv!ProtectedHvSetMovToCrVmexit:
    cmp     edx, 0                  ; ControlRegister == CR0 ?
    ...
@CR4_BRANCH:                        ; ControlRegister == 4
    mov     ecx, 6806h              ; Field = CR4 guest/host mask (0x6806)
    mov     rdx, r8                 ; Value = MaskRegister
    call    hyperhv!VmxVmwrite64
    mov     rax, cr0                ; ★★★ 关键证据：读的是 CR0！
    mov     rdx, rax                ; Value = CR0
    mov     ecx, 6826h              ; Field = CR4 read shadow (0x6826)
    call    hyperhv!VmxVmwrite64

; 再看 VmxVmwrite64 的体内（Vmx.c:125）：
kd> uf hyperhv!VmxVmwrite64
    mov     rax, rcx                ; RAX = Field
    vmxwrite rax, rdx               ; VMWRITE：字段=RAX，值=RDX
    ret
```

**判据**：第二个 `VmxVmwrite64` 调用的字段编码是 **0x6826（CR4 read shadow）**，而它的值来自 **`mov rax, cr0`**。字段是 CR4、值是 CR0——复制粘贴 bug 的机器码铁证。（如果你的构建内联了 `VmxVmwrite64` ，CR4 分支里会直接出现 `vmwrite rax, rdx` ，判据不变。）

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ce17531dd1b0a846.webp)

### 7.3 实验二：断点与参数

**目的**：实机触发这条路径，亲眼看参数。

**命令**：

```python
kd> bp hyperhv!ProtectedHvSetMovToCrVmexit
kd> g
（切到 hyperdbg-cli 执行:  !crwrite 4）
（WinDbg 命中断点）
kd> r rcx, rdx, r8
```

**预期**： `rcx=1` （Set=TRUE）、 `rdx=4` （CR4）、 `r8=ffffffff\` ffffffff `（默认 mask 全 1，对应` crwrite.cpp:58\`）。随后单步：

```python
kd> p        ; 走到写 mask 之后
kd> r rax    ; 观察准备写进 shadow 的值 = CR0（例如 00000000`00800033）
kd> p        ; 执行完 415 行的 VmxVmwrite64
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aa76cd9e1d40163b.webp)

### 7.4 实验三：探针驱动 A/B 对比

**探针驱动** （ `cr4probe.sys` ，约 30 行，WDK / KernelMode / x64）：

```c
// cr4probe.c
#include <ntddk.h>
#include <intrin.h>

NTSTATUS
DriverEntry(_In_ PDRIVER_OBJECT DriverObject, _In_ PUNICODE_STRING RegistryPath)
{
    UNREFERENCED_PARAMETER(DriverObject);
    UNREFERENCED_PARAMETER(RegistryPath);

    UINT64 Cr0 = __readcr0();
    UINT64 Cr4 = __readcr4();

    DbgPrintEx(DPFLTR_IHVDRIVER_ID, DPFLTR_ERROR_LEVEL,
               "[CR4PROBE] cr0=%016llx cr4=%016llx vmxe=%llu\n",
               Cr0, Cr4, (Cr4 >> 13) & 1);

    //
    // 返回失败 → 系统立刻卸载本驱动，方便反复跑
    //
    return STATUS_UNSUCCESSFUL;
}
```

（编好后用 `sc create` + `sc start` 加载；每次加载输出一行后自动卸载。危险版：在 `DriverEntry` 里加一个由注册表开关控制的读-改-写片段，见 7.5。）

**流程**：

```python
A. 未加载 HyperDbg：sc start cr4probe → cr4=...06F8 vmxe=0（基线）
B. load vmm 之后：   sc start cr4probe → cr4=...26F8 vmxe=1  ★ 缺陷二
C. !crwrite 4 之后： sc start cr4probe → cr4=0000000000800033 == cr0  ★ 缺陷一
```

在 WinDbg 里看输出： `kd> !dbgprint` （或开 DebugView 抓 DbgPrint）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53ac82c510e01e1b.webp)

### 7.5 实验四：崩溃实验（危险，可选）

**⚠️ 只在有快照的虚拟机里做。** 目的是亲手验证 5.3 的崩溃链最后一环。

**步骤**：

1.  在探针驱动里加读-改-写（由注册表参数开启）：

```c
    // 危险版：读-改-写 CR4（翻转 bit7，必然命中全 1 mask）
    UINT64 v = __readcr4();       // 在 !crwrite 4 生效期间，读到的是 CR0
    v ^= (1ULL << 7);             // 制造一个"变化"
    __writecr4(v);                // 写命中 mask → VM-exit → Hv.c:213 原样提交
```

2.  `load vmm` → `!crwrite 4` → 启动危险版探针驱动。
3.  观察三选一的结局（具体现象因机器而异，这是待核实的部分）：
    -   hyperdbg 日志出现 `Err, in executing VMRESUME, status : 0x...`（ `Vmx.c:1058` 的 LogError 路径）；
    -   目标机蓝屏；
    -   WinDbg 目标失去响应/断连（该核挂死）。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/668164ad3598019d.webp)

### 7.6 实验五：修复后回归

**目的**：打完 6.1-6.3 的补丁重新编译后，把实验三完整重跑一遍。

**期望**：

-   B 场景： `vmxe=0` （初始化隐藏生效）；
-   C 场景： `cr4` 与基线一致、 `bit13=0` （shadow 正确）；
-   清除事件后： `bit13` 仍为 0（mask 生命周期正确）；
-   危险版探针驱动：正常完成，系统不崩（写路径投影生效）；
-   回归：`!epthook` / `!epthook2` / `!monitor` / `!syscall` 各跑一遍， `unload vmm` 后确认 `CR4.VMXE` 被 `Vmx.c:1206` 清掉。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2cc218d5d0d4cb05.webp)

* * *

## 结语

这个缺陷之所以值得单独写一篇，不是因为它最难，而是因为它 **已被真实命令激活、一行写错、能一路推到 VM-entry 失败和 hypervisor 指纹**——从 `!crwrite` 讲到 read shadow 的硬件合成公式，再讲到 VM-entry 的 fixed-bit 检查，中间不用换话题；而补丁小到可以在白板上写完。
