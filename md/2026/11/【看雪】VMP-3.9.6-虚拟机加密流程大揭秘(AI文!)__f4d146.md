---
title: 【看雪】VMP 3.9.6 虚拟机加密流程大揭秘(AI文!)
source: https://bbs.kanxue.com/thread-293707.htm
source_host: bbs.kanxue.com
clip_date: 2026-11-30T08:35:48+08:00
trace_id: 2b13712e-0478-4b41-92a5-5c16e8d0f968
content_hash: 64068f06f7c4a09ded4e69df9e23872a9e094ca84b9be233352e02c6b2e9309e
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - 编译器保护
series: null
feed_source: 看雪·逆向工程
ai_summary: VMProtect 3.9.6 生成器的核心是"原生指令先降低为 VMCommand，再经共用描述符框架融合、分层随机化生成本机指令"，分支数反映的是无法降级表达的指令而非重要性。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42875244-d011-817a-8c29-e9174c1abac4
ioc:
  cves: []
  cwes: []
  hashes:
    - e57a095ba23f59ed0364693adf730c3be16d46fda1b0a0d24d43498afe1f2e51
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> VMProtect 3.9.6 生成器的核心是"原生指令先降低为 VMCommand，再经共用描述符框架融合、分层随机化生成本机指令"，分支数反映的是无法降级表达的指令而非重要性。
> 
> - **两层统计：** 663 是助记符表条目，160 是有直接发射分支的项，503 靠 lowering/通用路径表达；160 分支可达节点合计 76,721，而整个发射器 CFG 仅 3,939 节点，说明大量共享框架。
> - **族分布反常：** SIMD/SSE 占 90 项（56%）、x87 占 39 项（24%），通用整数逻辑仅 20 项——因为整数指令可用 lowering 组合，浮点/SIMD 只能逐条写生成路径。
> - **共用 case：** 25 组，最大三组为 53 个 SIMD、31 个打包/比较/位运算、7 个整数（add/xor/xadd/and/sub/xchg/or，可达节点都是 762，两级分派，差异只在操作数形式、标志写入集合、opcode 字段）。
> - **Jcc 与 flags：** Jcc 变为"条件值 + 两槽目标选择 + VM JMP"，SF/OF 需先 XOR；flags 可延迟结算，按 `+0x68/+0x6C/+0x70` 状态决定直接读、全延迟算或部分合并，`0x800` 选项绕过自动物化。
> - **融合与变异：** 描述符按最长优先复用并支持内联值特化；组合后消除 VSP 搬运转发（`mov [vsp]`→`mov ecx,eax`）；变异含模板路径与四条规则（ADD→LEA、同寄存器 XOR→SUB、SUB imm→LEA 负位移、间接 JMP→PUSH+RET），判据为 `(writes_flags & future_clobbers) == writes_flags`。

> **样本**：VMProtect Professional 3.9.6.2385，35,028,960 字节，SHA256 `e57a095ba23f59ed0364693adf730c3be16d46fda1b0a0d24d43498afe1f2e51` ，分析基址 `0x7FF628540000` （本文地址均为 RVA）。
> 
> **范围**：拆的是 **生成器逻辑**，最终 handler 还取决于 VM 配置、宽度、寄存器分配、随机化与融合组合。
> 
> **放料声明**：本文把该样本上可公开的资料基本放全—— **663 条指令目录全表、160 个直接分支清单、25 组共用 case、7 类指令族、关键函数伪代码片段**。  
> 保留三样：① 变异模板库的具体模板内容；② 融合组缓存的完整 key 结构；③ 实际保护产物的运行时观测。

* * *

## 0\. 序言

VMP 最新版的架构好像没啥人发过，那就我来简单讲一下，有异议的地方欢迎大佬指出。

先给个整体印象⬇️。

```
原生指令
  →（访问/标志分析）→（受状态约束的原生变异）
  → 降低为 VMCommand（Jcc 拆成条件值 + 目标选择 + VM JMP）
  → 查 handler 描述符 → 融合成复合描述符 → 生成本机指令 → 编码/链接
```

663 与 160 是两个层次的统计，经常被算错：663 是助记符表条目数，160 是发射器里有直接类型分支的数量。你拿 663 ÷ 160 得到"压缩率"是没意义的，拿它判断 x86 支持范围更没意义——因为剩下 503 个是靠 lowering 和 VM 通用路径表达的，不是不支持。

这篇按"一条原生指令怎么变成 VM 命令、再变成机器码"的顺序走，中间该放的数据都放了。

* * *

## 1\. 全景流水线

```
原生指令 + 地址/链接信息
   ├─ 访问与标志需求分析                 C571C0
   ├─ 受状态约束的原生代码变异           C630A0 / C5BB20
   ▼
原生语义降低为 VMCommand                 D1BEB0 / C6FDB0
   ├─ Jcc → 条件值 + 目标选择 + VM JMP    CA2920 / C90530
   └─ flags → 保存值 / 延迟计算 / 按需合并
   ▼
handler 描述符查找                       CC34D0
   ▼
受边界约束的 run → 复合描述符            CFC2E0 / CA22D0
   ├─ 最长优先复用、受约束随机组长        CC3120
   └─ 部分操作数特化、cryptor/属性选择
   ▼
连续生成本机指令主体                     C91A30
   ├─ 公共转移尾部                       C8CC90
   └─ 组合后的 VSP 搬运转发与消除
   ▼
编码、入口前缀及链接准备                 CB4500 / CDF260 / D14590
```

逐段说一下在干什么：

-   **C571C0** 做访问分析和标志需求收缩。它维护"上一个标志生产者"和累计读掩码，决定上游那条算术到底需要保留哪些标志位。
-   **C630A0 / C5BB20** 是原生指令变异，一个派发、一个走模板路径。注意它改的是 `IntelCommand` 序列，发生在降低之前。
-   **D1BEB0** 把原生指令变成 VMCommand；Jcc 单独进 `CA2920` ，条件值由 `C90530` 生成。
-   **CC34D0** 按命令形式找 handler 描述符； **CFC2E0 / CA22D0** 把这些描述符拼成复合组， `CC3120` 负责复用查找和随机组长。
-   **C91A30** 按描述符连续生成机器指令主体，公共尾部交给 **C8CC90**；多子描述符的组在生成之后还会做 VSP 搬运转发消除。
-   **CB4500 / CDF260 / D14590** 负责字节码编码、入口前缀和链接准备。

* * *

## 2\. 统计

| 指标  | 数值  | 说明  |
| --- | --- | --- |
| 助记符表条目 | **663** | 发射器的助记符表总项数（ID 0–662） |
| 有直接发射分支 | **160** | 有独立结构化生成分支的项，每个都有单独的 CFG |
| 无直接分支 | **503** | 靠 lowering 或 VM 通用路径表达 |
| 有原生 lowering 顶层分支 | **267** | 降低到 VMCommand 时走专门分支的项 |
| 显式共用 case 组 | 23  | 发射器里合并成非 default 分支的组数 |
| 发射器 CFG 节点 | 3,939 | 整个生成函数的控制流规模 |
| 160 个分支可达节点合计 | **76,721** | 平均每个分支约 480 个节点 |

重点看后两行： **3,939 个节点 vs 76,721 个可达节点**——说明大量分支之间是共享尾部和共享框架的,这一点在下一节会变得很直观。

* * *

## 3\. 160 个分支的族分布（7 类）

| 族   | 数量  | 成员  |
| --- | --- | --- |
| 栈与 flags | 3   | push(1) / pop(2) / popf(25) |
| 整数与逻辑 | 20  | add(4) / xor(5) / xadd(15) / and(18) / sub(19) / xchg(23) / shl(28) / shr(29) / rcl(32) / rcr(33) / shld(36) / shrd(37) / div(61) / imul(62) / idiv(63) / mul(64) / or(65) / nor(73) / nand(74) / crc32(610) |
| x87 / FPU | 39  | wait(46) / fstsw(78) / fsqrt(79) / fchs(80) / fstcw(81) / fldcw(82) / fild(83) / fist(84) / fistp(85) / fld(86) / fstp(87) / fst(88) / fadd(89) / fsub(90) / fsubr(91) / fisub(92) / fdiv(94) / fcomp(95) / fmul(96) / fabs(363) / fld1(365) / fldpi(368) / fldlg2(369) / fldln2(370) / fldz(371) / fyl2x(372) / fptan(373) / fpatan(374) / fprem1(376) / fdecstp(377) / fincstp(378) / fprem(379) / frndint(382) / fsin(384) / fcos(385) / ftst(386) / f2xm1(388) / finit(390) / fclex(391) |
| 控制转移 | 5   | ret(72) / call(76) / jmp(77) / iret(123) / syscall(445) |
| 内部 CRC 操作 | 1   | crc(75) |
| SIMD / SSE | 90  | addpd(126) / addps(127) / addsd(128) / addss(129) / andpd(130) / andps(131) / andnpd(132) / andnps(133) / divpd(160) / divps(161) / divsd(162) / divss(163) / maxpd(164) / maxps(165) / maxsd(166) / maxss(167) / minpd(168) / minps(169) / minsd(170) / minss(171) / mulpd(172) / mulps(173) / mulsd(174) / mulss(175) / orpd(176) / orps(177) / movaps(182) / movdqa(183) / movdqu(184) / movhps(189) / movlhps(190) / movlpd(191) / movsd(198) / movss(199) / movupd(200) / movups(201) / pmovmskb(202) / psubb(208) / psubw(209) / psubd(210) / psubq(211) / psubusb(214) / psubusw(215) / paddb(216) / paddw(217) / paddd(218) / paddq(219) / paddusb(222) / paddusw(223) / pmulhuw(243) / pmulhw(244) / pmullw(245) / pmuludq(246) / pmulld(247) / punpcklbw(262) / punpcklwd(263) / punpckldq(264) / punpcklqdq(265) / punpckhqdq(266) / pcmpeqb(271) / pcmpeqw(272) / pcmpeqd(273) / packsswb(275) / packuswb(276) / punpckhbw(277) / punpckhwd(278) / punpckhdq(279) / packssdw(280) / pand(281) / pandn(282) / por(283) / pxor(284) / rcpps(287) / rcpss(288) / rsqrtss(289) / sqrtpd(293) / sqrtps(294) / sqrtsd(295) / sqrtss(296) / subpd(297) / subps(298) / subsd(299) / subss(300) / unpckhpd(303) / unpckhps(304) / unpcklpd(305) / unpcklps(306) / xorpd(307) / xorps(308) / rsqrtps(466) |
| 系统与时间 | 2   | cpuid(314) / rdtsc(336) |

有个反直觉的地方： **SIMD/SSE 占了 90 项（56%），x87 占 39 项（24%），真正"通用整数逻辑"只有 20 项**。也就是说 VMP 的分支数量大头在浮点/SIMD，而不是大家直觉里的 add/sub/and/or。

为什么？因为整数指令可以靠 lowering 组合表达（MOV、Jcc 都是这么处理的），而 SIMD/FPU 指令的语义没法用几条通用 VM 命令凑出来，只能一条一条写生成路径。所以 **分支数 ≈ "无法降级表达的指令数"**，而不是"指令重要程度"。

### 3.1 按可达节点数看谁最复杂

| 指令  | 可达节点 |
| --- | --- |
| push | **863** |
| xadd | 775 |
| or / xor / add / sub / and | **762** （同一组） |
| idiv / div / xchg | 735 |
| 其余分支 | 100–700 |

`push` 的节点最多（863），因为它要处理各种操作数形式（寄存器、立即数、内存、段寄存器）； `xadd` 775 是因为它既读又写内存，还要算标志。

而 `or/xor/add/sub/and` 全是 762，一模一样的数字——这不是巧合，是它们共用同一段生成框架，下一节就讲这个。

* * *

## 4\. 共用 case：一个分支管 N 个指令（25 组）

从 160 个 handler 生成分支的文件头里，能直接提取出"共享类型组"（文件头注释里写着 `Shared type group: [...]` ）：

| #   | 组内类型数 | 代表成员 |
| --- | --- | --- |
| 1   | 53  | addpd, addps, addsd, addss, andnpd, andnps, andpd, andps, divpd, divps … |
| 2   | 31  | packssdw, packsswb, packuswb, pand, pandn, pcmpeqb, pcmpeqd, pcmpeqw, por, punpckhbw … |
| 3   | 20  | f2xm1, fabs, fclex, fcos, fdecstp, fincstp, finit, fld1, fldlg2, fldln2 … |
| 4   | 16  | fadd, fcomp, fdiv, fild, fist, fistp, fisub, fld, fldcw, fmul … |
| 5   | 7   | add, and, or, sub, xadd, xchg, xor |
| 6   | 5   | punpckhqdq, punpcklbw, punpckldq, punpcklqdq, punpcklwd |
| 7   | 3   | fchs, fsqrt, wait |
| 8   | 2   | shl, shr |
| 9   | 2   | rcl, rcr |
| 10  | 2   | shld, shrd |
| 11  | 2   | div, idiv |
| 12  | 2   | imul, mul |
| 13  | 2   | iret, ret |
| 14  | 2   | nand, nor |
| 15  | 1   | push |
| 16  | 1   | pop |
| 17  | 1   | popf |
| 18  | 1   | crc |
| 19  | 1   | call |
| 20  | 1   | jmp |
| 21  | 1   | pmovmskb |
| 22  | 1   | cpuid |
| 23  | 1   | rdtsc |
| 24  | 1   | syscall |
| 25  | 1   | crc32 |

前三组就是 VMP 的骨架：

1.  **53 个 SIMD 类型共用一段框架**——addpd/addps/addsd/addss/andpd/andnps/divps/maxsd/mulss/orps/movaps/movdqa/pmullw/psubd/paddq … 差不多把 SSE 整数和浮点全包了；
2.  **31 个 SIMD 打包/比较/位运算共用一段**——pcmpeqb/packsswb/punpck\*/pand/pandn/por/pxor/rcpps/sqrtps/subps/unpck\*/xorpd；
3.  **7 个整数类型共用一段**—— `add / xor / xadd / and / sub / xchg / or` ，可达节点数都是 762。

再往下就是成对的了： `shl/shr` 、 `rcl/rcr` 、 `shld/shrd` 、 `div/idiv` 、 `imul/mul` 、 `iret/ret` 、 `nand/nor` 。

### 4.1 共用分支内部结构

拿 `004_add.c` 举例，文件头自己就写清楚了：

```c
/* Shared type group: [4, 5, 15, 18, 19, 23, 65] */
      case 4:      // add
      case 5:      // xor
      case 0xF:    // xadd
      case 0x12:   // and
      case 0x13:   // sub
      case 0x17:   // xchg
      case 0x41:   // or
        if ( *(_WORD *)(v18 + 50) == 4 )      // ← 内层再判类型
        {
          v511 = *(_BYTE *)(v18 + 53);        // 操作数/宽度相关
          if ( v22 != 0 || v11 != 2 ) v24 = 0;
          else                        LOBYTE(v24) = 1;
          v98 = ((__int64 (__fastcall *)(_QWORD *, unsigned __int64))&qword_7FF629255978[295])(a1: v533, a2: v24);
          v502 = v98;
          ...
        }
```

从这段能看出来是 **两级分派**：外层 `switch(type)` 先落到共用框架，内层再用 `*(WORD*)(v18+50) == 4` 这类判断区分具体是哪个指令，然后走不同的操作数宽度和标志处理。

实际差别就集中在三处：

1.  **操作数形式** （寄存器/内存/立即数）和宽度；
2.  **标志写入集合** （ADD 写全部算术标志，AND/OR/XOR 清 CF/OF 但 AF 未定义，XCHG 完全不写）；
3.  **描述符里的 opcode 字段** （同一个框架，靠传进去的 opcode 决定具体发哪条指令）。

所以逆完一个 = 逆完七个，只是内层那三个差异要单独核。这也是为什么公开分析里"逆完 add 就等于逆完 xor/sub/and/or"这句话是成立的。

### 4.2 为什么是 23 组而不是 25 组

`shared type group` 提取出来是 25 个键，但发射器里显式合并成非 default 分支的是 23 组——差异来自两处： `crc32` 是单例组（只服务自己），另有一组是"合并后仍走 default 尾部"的，不算显式 group。

* * *

## 5\. 那 503 个没有直接分支的指令去哪了

全部 6 条备注：

| opcode | 指令  | 备注  |
| --- | --- | --- |
| 3   | `mov` | MOV 通常降低为 PUSH/POP 等 VM 操作；没有本发射器的直接 MOV 分支。 |
| 17  | `j` | 原生 Jcc 降低为标志求值、目标选择和 VM JMP，详见 lowering_CA2920.c。 |
| 22  | `nop` | 本发射器没有直接 NOP 分支；同步助手使用 NOP 参数时可只生成状态序列。 |
| 24  | `pushf` | 原生 PUSHF 的处理与 VM flags 状态有关，不能套用宿主 PUSHF 的字节作独立 VM handler。 |
| 102 | `dd` | DD 数据伪命令；融合收集器跳过。 |
| 103 | `dq` | DQ 数据伪命令；融合收集器跳过。 |

逐条解释一下：

-   **mov（3）**：最常见的指令反而没有独立分支。因为它可以被 `push/pop` 组合表达，而 push/pop 本身是有 handler 的。这也是 VMP 生成的代码里 PUSH/POP 特别多的原因。
-   **j（17）**：Jcc 全部走 `CA2920` → `C90530` → VM JMP 三段，不在这张表里体现为"独立分支"。
-   **nop（22）**：没有直接分支；同步助手需要 NOP 参数时只生成状态序列——也就是说 NOP 在 VM 里可能"什么都不生成"，只推进状态。
-   **pushf（24）**：这个必须单独说。VM 里的 flags 是 **数据** （存在 VM 寄存器 16 里），不是宿主 EFLAGS，所以不能直接套用宿主 `pushf` 的字节。真正的实现要读 VM flags 寄存器，必要时先物化延迟标志。
-   **dd/dq（102/103）**：数据伪命令，融合收集器直接跳过——它们不是指令，是数据。

所以 **503 这个数字的真实含义是"发射器里没有独立生成分支"**，而不是"VMP 不支持"

* * *

## 6\. 条件求值：把"分支"变成"数据选择"

这是我觉得 VMP 设计得最巧的一块。普通 Jcc 进来之后，VMP 不是生成"比较 + 条件跳转"，而是生成" **算出一个偏移量，然后用它从两个槽里选目标** "。

### 6.1 Jcc 的输入

`D1BEB0` 的 `case 0x11` 和 LOOP 族（0x26–0x29）会进 `CA2920` ，后者需要四个输入：

| 输入  | 位置  | 作用  |
| --- | --- | --- |
| 条件所需标志掩码 | `source.word(+0x104)` | 传给 `C90530` |
| 条件反转 | `source.vmethod(+0x1D0) & 1` | 对应原生 options 的 InverseFlag |
| 地址宽度 | `source.byte(+0x18C)` | 决定 VM 栈槽/指针宽度 |
| 选择步长 | `stack_size(address_size)` | 两个目标槽之间的距离 |

注意 `+0x104` 和 `+0x1D0` 都是源码里的 decimal 偏移（+260 / +464），Hex-Rays 输出里写成 decimal，别当十六进制看。

### 6.2 生成的 VM 骨架

`CA2920` 开头先发两条 `PUSH IMM 0` （options 带 1），这两条会被 `C6FDB0` 收集到源命令的链接列表（ `+0x108` ），后面回填成真实目标。然后取 VM 栈指针（寄存器 4），调条件求值。共同尾部长这样：

```javascript
PUSH IMM target_slot_0       // 初始 0，后续链接回填
PUSH IMM target_slot_1
PUSH REG 4                   // 目标槽所在的 VM 栈位置
<发射条件表达式，结果 0 或一个槽步长>
ADD
PUSH MEM                     // 从选中的槽读目标
POP REG 114                  // 暂存选中目标
POP REG 118
POP REG 118                  // 丢弃两个槽
PUSH REG 114
PUSH REG 113
ADD
<VM 转移所需的寄存器状态序列>
JMP                          // VM type 77
```

这里的 113/114/118 都是 VM 内部寄存器编号：113 参与目标基址相加，114 暂存目标，118 用来丢弃。我没有把这些编号硬套成"原始枚举名"，因为没验证到就不编。

规范化语义就一句话： **按条件从两个链接目标里选一个，然后 VM 跳转**。至于哪个槽代表 taken，和取反标志、补丁顺序有关

### 6.3 两个后继

`D1BEB0` 之后还会为两个后继生成出口。第一个分支里明确带着 `source.address + source.size` 的顺序后继地址； **是留在 VM 还是转向原生代码，由源属性 `&8` / `&4` 决定**——前者生成链接占位值和 VM JMP，后者恢复状态并走 RET 路径回原生代码。

这个 RET 是生成器用的 VM/出口语义，别理解成"源 Jcc 变成了函数返回"。

### 6.4 SF/OF 要特殊处理

`C90530` 里专门测了这一位组合：

```c
if ((required_flags & 0x880) == 0x880) {
    // SF=0x80，OF=0x800；单独处理 SF XOR OF
    components.push_back(SF_XOR_OF);
    required_flags &= ~0x880;
}
```

为什么？因为 `JL/JGE` 这类条件依赖的是 `SF XOR OF` ，不是"某一位非零"。单标志可以用移位提取，多标志要靠掩码 + 逻辑/算术组合，而 SF/OF 必须先 XOR 起来。

而且 **SF/OF 的提取顺序、组件顺序、末尾的 NOR/NAND 等价序列都带随机变体**——同样是 JL，两次生成出来的条件表达式不一样。

最后形成的偏移量交给前面那个 `ADD` ，用来选槽。

* * *

## 7\. EFLAGS 是一笔"可以延后结算的账"

这一块是 VMP 最值得学的地方。

### 7.1 先收缩 needed-flags

`C571C0` 在降低原生指令前做访问分析，维护"上一个标志生产者"和累计读掩码：

```c
read_accumulator |= current.read_flags;
if (current.write_flags != 0) {
    if (previous_producer)
        previous_producer.needed_flags &=
            read_accumulator | ~current.write_flags;
    previous_producer = current;
    current.word_106 = current.write_flags;   // decimal +262
    read_accumulator = 0;
}
```

也就是说：如果上游那条 ADD 写的标志后面没人读、或者被下一条写覆盖了，它的 needed-flags 会被收缩—— **后面就不用为它生成标志计算**。

控制转移还有专门分支：在相应函数模式下，JMP/Jcc 用 `read_accumulator | 0xFFEB` 收缩上一个生产者的掩码；RET/CALL/IRET/SYSCALL 另按当前掩码处理。注意 needed-flags 是 `+0x106` ，Jcc 的条件读取掩码是 `+0x104` ，两个字段挨着但不是同一个。

### 7.2 三份状态

| 状态  | 位置  | 用途  |
| --- | --- | --- |
| 保存的 VM flags 值 | VM 寄存器 16 | 条件计算读它 |
| 延迟标志状态 | `+0x68` （非零=有延迟） | 判断走哪条路径 |
| 延迟运算宽度 | `+0x6C` | `C880E0` 读 |
| 延迟可提供的掩码 | `+0x70` | 和本次 required 相与 |
| 条件计算临时值 | VM 寄存器 112 | 存合成后的 flags |

### 7.3 三条取值路径

```c
if (!deferred.active)
    value = emit_read_vm_flags(16);
else if ((required & deferred.mask) == 0)
    value = emit_read_vm_flags(16, options=0x800);
else {
    pending = emit_deferred_flags(required);        // C880E0
    if ((required & deferred.mask) == required)
        value = pending;
    else
        value = emit_merge(emit_read_vm_flags(16, 0x800), pending, deferred.mask);
}
emit_condition_from_flags(value, required, inverse, stride);
```

汉化：

1.  没有延迟标志 → 直接读保存值；
2.  延迟标志提供不了需要的位 → 也读保存值（但打 `0x800` 绕过自动物化）；
3.  延迟标志全都能提供 → 直接算；
4.  只能提供一部分 → **算延迟值 + 读旧值 + 只合并需要的那几位**。

第 4 条是最细的地方：比"每条算术都写全部 flags"细，也比"只认最后一条算术"严谨。

要注意 `C880E0` 的布尔返回值是"这条生成路径有没有发出结果值"， **不是编译期算出了 Jcc 真假**。真正的条件判断发生在运行时。

### 7.4 0x800 与自动物化

`C6FDB0` 加 VM 命令时有这么个门控：

```c
if (!(options & 0x800) && operand_type == REGISTER && deferred.active) {
    if (type == PUSH && reg == 16)
        materialize_deferred_flags(force_merge=true);   // CBA9A0
    else if (type == POP && reg == 16)
        clear_deferred_flags_state();
}
```

也就是说： **任何"读 VM flags 寄存器 16"的通用路径都会触发物化** （把延迟标志结算成真实值）。而条件求值器要自己掌控合并顺序，所以它读旧值时打 `0x800` ，避免再触发一次。

`CBA9A0` 干三件事：算延迟标志 → 清状态字段 → 需要时把新值和旧 flags 的未覆盖位合并 → `POP REG16` 。

所以别把"融合"理解成"ADD 的宿主 EFLAGS 原封不动跨到 Jcc"。VM 里的 flags 是数据，宿主 flags 中间被谁改了都无所谓。另外 `C91A30` 的若干算术路径还会显式发 `PUSHF/POPF` （24/25）来实现需要的语义。

* * *

## 8\. 融合：先组语义，再消除语义之间的搬运

### 8.1 组构建和缓存

`CA22D0` 把多个 handler 描述符组织成一个复合对象。组构建先试复用，缓存查找 **从长候选往短候选搜**，比较的不只是 type，还有操作数类型、宽度、变体字段；如果子描述符已经带了内联值约束，实际值必须匹配。

新建路径里，部分 PUSH/POP 形式允许把寄存器编号或小宽度立即数 **写进子描述符**，形成更具体的生成配方。随机长度受参数约束：

```c
n = min(remaining, rand() % (parameter + 10) / 10 + 1);
```

新组还得满足：参数非零、 `n > 1` 、handler 总量 < `0x2710` （10000）。参数为零时，既有组仍然可以被查找和复用——这点容易忽略。

这个"缓存 key 的语义纪律"值得单独说： **一旦把具体值写进配方，缓存匹配就必须尊重那个值**。所以特化和复用能共存，而不是只按 opcode 序列缓存。

### 8.2 组合之后的优化

多子描述符的生成结果才进局部优化。 `CA1500` 是"子元素数 > 1"的门控， `CA160F` 起匹配 VSP 写入和后续 `MOV/MOVZX` 重载，直接改写生产者的目的操作数。

```
; 组合后出现的虚拟栈中转
mov [vsp], eax
mov ecx, [vsp]

; 已识别规则允许时
mov ecx, eax
```

等宽重载、自 MOV 可以删；需要扩展的语义（比如 MOVZX）保留。

关键 RVA： `CA1423 / CA1500 / CA1766 / CA17A9 / CA17D8` 。

这是我觉得最漂亮的一处：融合同时改变"分派次数"和"数据交接方式"。描述符把语义连起来，后面的优化再利用这个连接把中间成本删掉。从逆向视角看，独立的 handler 边界和 VSP 交接动作本来是识别语义的好标记，融合之后这些标记变少了—— **优化和混淆是同一次动作**。

* * *

## 9\. 边界协议：options +0x30 的 0x40 / 0x100

| 位   | 作用  | 消费点 |
| --- | --- | --- |
| `0x40` | 融合器在当前命令 **之前** 提交旧 run；编码器在相应模式插入 4 字节入口占位前缀；cryptor 链据此加入公共链 | `C902F0` / `CFC2E0` / `CB4500` / `CDF260` |
| `0x100` | 状态同步序列 **尾部** 写入，使下一条有效 VM 命令获得 `0x40` ；缓存匹配还要求候选组末描述符满足 `properties & 3 != 0` | `CC3120` |

这两位的价值在于： **它们是一个跨阶段的合同**。融合器、编码器、cryptor 链、缓存各自消费同一个约定，不用自己再猜"这里能不能跨过去"。

特别注意最后那条：某个组的 opcode 形状匹配， **不代表它能承担当前位置的同步/编码职责**——所以缓存还要检查末描述符的 properties。

另外这里有三个同值不同义的命名空间，别混：

1.  `VMCommand.options` 的 `0x40` / `0x100` （本文这个）；
2.  原生命令 `IntelCommand` 里的 `NeedCompile` 一类位；
3.  宿主 CPU 的 `EFLAGS` 。

它们数值可能撞，语义完全无关。

* * *

## 10\. 变异引擎：模板 + 手写规则 + 状态约束

### 10.1 两个入口

```c
MutateNativeCommands(function, context, mode) {   // C630A0
    if (context.byte[4] & 4) {
        MutateWithTemplates(function, context, mode);   // C5BB20
        return;
    }
    GeneralMutationBody(function, context);
}
```

`context.byte[4] & 4` 决定走模板路径还是通用变异体。两条路是两套实现，不是"一个函数的两个分支"这么简单——这也是为什么它看起来比实际规则多得多。

### 10.2 模板路径六步

1.  创建 `IntelCommand` 模板对象（约 **408 字节** /个），操作数里带随机寄存器/宽度/立即数的占位约束；
2.  规范化控制转移：过短的 Jcc/JMP 重新编译，LOOP 族专门展开；
3.  对"允许编译 + 访问分析成功"的普通命令，尝试局部等价替换；
4.  扫描后继命令，算出可覆盖的寄存器/标志掩码（ `C5A5E0` ）；
5.  从模板库筛候选， **随机取 0~3 个** 插入，取出后从该轮候选向量里删掉；
6.  修正链接和命令范围，替换原命令向量。

第 4 步的扫描是 **有边界的顺序扫描**，不是全程序 CFG 活跃性求解——所以它是"在已知范围内安全"，不是"任意位置都安全"。

### 10.3 四条已确认的规则

**① ADD → LEA**

```
add rA, rB   →  lea rA, [rA + rB]
add rA, imm  →  lea rA, [rA + imm]
```

条件是：目的为寄存器、宽度等于地址宽度、源可编码（排除 reg4）、随机门控通过、且 `write_flags` 被允许破坏掩码完全包含。LEA 不写算术标志，所以这条 **只在标志死区可用**。

**② 同寄存器 XOR → SUB**

```
xor rA, rA   →  sub rA, rA
```

两个操作数必须是同一寄存器。这条 **没有** ADD→LEA 那个额外的掩码判断——因为它俩都写同样的标志位。

**③ SUB imm → LEA 负位移**

```
sub rA, imm  →  lea rA, [rA - imm]
```

立即数要先取负，位移编码宽度还要重选。

**④ 部分间接 JMP → PUSH + RET**

```
jmp target_operand
  ↓
push target_operand
ret
```

判据统一是：

```c
(writes_flags & future_clobbers) == writes_flags
```

翻译一下： **先限定"这里有哪些状态可以改"，再在允许的范围内做变化**。ADD 后面紧跟一个消费 ZF 的 Jcc，就不能换成不写 flags 的 LEA；如果 flags 先被后面的操作覆盖了，替换才可能通过。

* * *

## 11\. 分层随机：变化围绕结构展开

随机性不是一个"插随机字节"的步骤，它分散在好几层：

1.  **描述符层**： `CFB960` 在特定 VM 模式下，对"枚举时已有且非 NOP/JMP"的描述符有十次变体构造路径，每次保持原类型/操作数形式/宽度，只重选部分属性；
2.  **组层**：融合组长随机（那个 `rand() % (parameter+10)/10+1` ）；
3.  **特化层**：PUSH/POP 的内联值随机选；
4.  **条件层**：SF/OF 提取顺序、组件顺序、NOR/NAND 等价序列随机。

十次变体是"某个模式下的事实"，不是"每条源指令一定有十个 handler"。真正值得学的是这种分层组织方式——每层都保留类型和状态约束，组合起来才既多样又正确。

* * *

## 12\. 为什么 VMP 能被逐版跟下来

两个原因，都很朴素：

1.  **模板是随产品发布的静态数据**。160 个分支、模板库、助记符表，全在 EXE 里，不依赖服务端；
2.  **结构稳定**。七类型共用框架这种设计，版本之间改动很小，逆完 3.x 基本能套 3.9；

所以门槛在"耐心"，不在"不可读"。

* * *

## 13\. 与 CodeVirtualizer 3.1.2 的对比

| 维度  | VMP 3.9.6 | CodeVirt 3.1.2 |
| --- | --- | --- |
| 生成组织 | 大 switch + 23 组共用 case | 27 族根 + wrapper/模板/分组 |
| 覆盖  | 663 助记符 / 160 分支 / 267 降级 | 202 opcode / 2,559 描述符 |
| 条件处理 | Jcc → 条件值 + 目标选择 + VM JMP，延迟 flags | 由字段/状态递推表达 |
| 融合  | 语义级复合描述符 + 组合后 VSP 转发消除 | 模板族 + 再虚拟化选择值 |
| 字节池形态 | 解密后执行 | 逐字段取值拼接 |
| 后处理 | 原生变异（模板 + 4 条规则） | conversor 规则（4 套/24 条/132 模式） |
| 强项  | 变异规模 + 外围反调试/反 dump | 模板族多样性 + 跨平台 |

一句话： **VMP 是"在生成期做优化"，CodeVirt 是"在模板期做排列"**。前者更像编译器，后者更像指令表。

* * *

## 14\. 这一篇保留了什么

1.  **变异模板库的具体模板内容与筛选权重**——放出来等于直接给一个可复用的变异器；
2.  **融合组缓存的完整 key 结构** （含特化值编码）——给了就能预测你的组复用行为；
3.  **实际保护产物的运行时观测** （handler 实例、字节码形态）——这个要配合具体样本，等下一篇。

* * *

## 15\. 结尾

所有统计都能在 `e57a095b…` 这个样本上复现，方法是：助记符表逐项核对 + 160 个结构化分支的 CFG 节点计数 + handler 文件头里的 group 注释提取。

* * *

## 附录 A：160 个直接分支全表（按 opcode 排序）

| opcode | hex | 助记符 | 可达节点 | 结构化文件 |
| --- | --- | --- | --- | --- |
| 1   | 0x1 | `push` | 863 | 001_push.c |
| 2   | 0x2 | `pop` | 730 | 002_pop.c |
| 4   | 0x4 | `add` | 762 | 004_add.c |
| 5   | 0x5 | `xor` | 762 | 005_xor.c |
| 15  | 0xf | `xadd` | 775 | 015_xadd.c |
| 18  | 0x12 | `and` | 762 | 018_and.c |
| 19  | 0x13 | `sub` | 762 | 019_sub.c |
| 23  | 0x17 | `xchg` | 735 | 023_xchg.c |
| 25  | 0x19 | `popf` | 462 | 025_popf.c |
| 28  | 0x1c | `shl` | 607 | 028_shl.c |
| 29  | 0x1d | `shr` | 607 | 029_shr.c |
| 32  | 0x20 | `rcl` | 625 | 032_rcl.c |
| 33  | 0x21 | `rcr` | 625 | 033_rcr.c |
| 36  | 0x24 | `shld` | 613 | 036_shld.c |
| 37  | 0x25 | `shrd` | 613 | 037_shrd.c |
| 46  | 0x2e | `wait` | 420 | 046_wait.c |
| 61  | 0x3d | `div` | 735 | 061_div.c |
| 62  | 0x3e | `imul` | 674 | 062_imul.c |
| 63  | 0x3f | `idiv` | 735 | 063_idiv.c |
| 64  | 0x40 | `mul` | 674 | 064_mul.c |
| 65  | 0x41 | `or` | 762 | 065_or.c |
| 72  | 0x48 | `ret` | 464 | 072_ret.c |
| 73  | 0x49 | `nor` | 704 | 073_nor.c |
| 74  | 0x4a | `nand` | 698 | 074_nand.c |
| 75  | 0x4b | `crc` | 654 | 075_crc.c |
| 76  | 0x4c | `call` | 418 | 076_call.c |
| 77  | 0x4d | `jmp` | 461 | 077_jmp.c |
| 78  | 0x4e | `fstsw` | 419 | 078_fstsw.c |
| 79  | 0x4f | `fsqrt` | 420 | 079_fsqrt.c |
| 80  | 0x50 | `fchs` | 420 | 080_fchs.c |
| 81  | 0x51 | `fstcw` | 419 | 081_fstcw.c |
| 82  | 0x52 | `fldcw` | 419 | 082_fldcw.c |
| 83  | 0x53 | `fild` | 419 | 083_fild.c |
| 84  | 0x54 | `fist` | 419 | 084_fist.c |
| 85  | 0x55 | `fistp` | 419 | 085_fistp.c |
| 86  | 0x56 | `fld` | 419 | 086_fld.c |
| 87  | 0x57 | `fstp` | 419 | 087_fstp.c |
| 88  | 0x58 | `fst` | 419 | 088_fst.c |
| 89  | 0x59 | `fadd` | 419 | 089_fadd.c |
| 90  | 0x5a | `fsub` | 419 | 090_fsub.c |
| 91  | 0x5b | `fsubr` | 419 | 091_fsubr.c |
| 92  | 0x5c | `fisub` | 419 | 092_fisub.c |
| 94  | 0x5e | `fdiv` | 419 | 094_fdiv.c |
| 95  | 0x5f | `fcomp` | 419 | 095_fcomp.c |
| 96  | 0x60 | `fmul` | 419 | 096_fmul.c |
| 123 | 0x7b | `iret` | 464 | 123_iret.c |
| 126 | 0x7e | `addpd` | 455 | 126_addpd.c |
| 127 | 0x7f | `addps` | 455 | 127_addps.c |
| 128 | 0x80 | `addsd` | 455 | 128_addsd.c |
| 129 | 0x81 | `addss` | 455 | 129_addss.c |
| 130 | 0x82 | `andpd` | 455 | 130_andpd.c |
| 131 | 0x83 | `andps` | 455 | 131_andps.c |
| 132 | 0x84 | `andnpd` | 455 | 132_andnpd.c |
| 133 | 0x85 | `andnps` | 455 | 133_andnps.c |
| 160 | 0xa0 | `divpd` | 455 | 160_divpd.c |
| 161 | 0xa1 | `divps` | 455 | 161_divps.c |
| 162 | 0xa2 | `divsd` | 455 | 162_divsd.c |
| 163 | 0xa3 | `divss` | 455 | 163_divss.c |
| 164 | 0xa4 | `maxpd` | 455 | 164_maxpd.c |
| 165 | 0xa5 | `maxps` | 455 | 165_maxps.c |
| 166 | 0xa6 | `maxsd` | 455 | 166_maxsd.c |
| 167 | 0xa7 | `maxss` | 455 | 167_maxss.c |
| 168 | 0xa8 | `minpd` | 455 | 168_minpd.c |
| 169 | 0xa9 | `minps` | 455 | 169_minps.c |
| 170 | 0xaa | `minsd` | 455 | 170_minsd.c |
| 171 | 0xab | `minss` | 455 | 171_minss.c |
| 172 | 0xac | `mulpd` | 455 | 172_mulpd.c |
| 173 | 0xad | `mulps` | 455 | 173_mulps.c |
| 174 | 0xae | `mulsd` | 455 | 174_mulsd.c |
| 175 | 0xaf | `mulss` | 455 | 175_mulss.c |
| 176 | 0xb0 | `orpd` | 455 | 176_orpd.c |
| 177 | 0xb1 | `orps` | 455 | 177_orps.c |
| 182 | 0xb6 | `movaps` | 455 | 182_movaps.c |
| 183 | 0xb7 | `movdqa` | 455 | 183_movdqa.c |
| 184 | 0xb8 | `movdqu` | 455 | 184_movdqu.c |
| 189 | 0xbd | `movhps` | 455 | 189_movhps.c |
| 190 | 0xbe | `movlhps` | 455 | 190_movlhps.c |
| 191 | 0xbf | `movlpd` | 455 | 191_movlpd.c |
| 198 | 0xc6 | `movsd` | 455 | 198_movsd.c |
| 199 | 0xc7 | `movss` | 455 | 199_movss.c |
| 200 | 0xc8 | `movupd` | 455 | 200_movupd.c |
| 201 | 0xc9 | `movups` | 455 | 201_movups.c |
| 202 | 0xca | `pmovmskb` | 435 | 202_pmovmskb.c |
| 208 | 0xd0 | `psubb` | 455 | 208_psubb.c |
| 209 | 0xd1 | `psubw` | 455 | 209_psubw.c |
| 210 | 0xd2 | `psubd` | 455 | 210_psubd.c |
| 211 | 0xd3 | `psubq` | 455 | 211_psubq.c |
| 214 | 0xd6 | `psubusb` | 455 | 214_psubusb.c |
| 215 | 0xd7 | `psubusw` | 455 | 215_psubusw.c |
| 216 | 0xd8 | `paddb` | 455 | 216_paddb.c |
| 217 | 0xd9 | `paddw` | 455 | 217_paddw.c |
| 218 | 0xda | `paddd` | 455 | 218_paddd.c |
| 219 | 0xdb | `paddq` | 455 | 219_paddq.c |
| 222 | 0xde | `paddusb` | 455 | 222_paddusb.c |
| 223 | 0xdf | `paddusw` | 455 | 223_paddusw.c |
| 243 | 0xf3 | `pmulhuw` | 455 | 243_pmulhuw.c |
| 244 | 0xf4 | `pmulhw` | 455 | 244_pmulhw.c |
| 245 | 0xf5 | `pmullw` | 455 | 245_pmullw.c |
| 246 | 0xf6 | `pmuludq` | 455 | 246_pmuludq.c |
| 247 | 0xf7 | `pmulld` | 455 | 247_pmulld.c |
| 262 | 0x106 | `punpcklbw` | 452 | 262_punpcklbw.c |
| 263 | 0x107 | `punpcklwd` | 452 | 263_punpcklwd.c |
| 264 | 0x108 | `punpckldq` | 452 | 264_punpckldq.c |
| 265 | 0x109 | `punpcklqdq` | 452 | 265_punpcklqdq.c |
| 266 | 0x10a | `punpckhqdq` | 452 | 266_punpckhqdq.c |
| 271 | 0x10f | `pcmpeqb` | 450 | 271_pcmpeqb.c |
| 272 | 0x110 | `pcmpeqw` | 450 | 272_pcmpeqw.c |
| 273 | 0x111 | `pcmpeqd` | 450 | 273_pcmpeqd.c |
| 275 | 0x113 | `packsswb` | 450 | 275_packsswb.c |
| 276 | 0x114 | `packuswb` | 450 | 276_packuswb.c |
| 277 | 0x115 | `punpckhbw` | 450 | 277_punpckhbw.c |
| 278 | 0x116 | `punpckhwd` | 450 | 278_punpckhwd.c |
| 279 | 0x117 | `punpckhdq` | 450 | 279_punpckhdq.c |
| 280 | 0x118 | `packssdw` | 450 | 280_packssdw.c |
| 281 | 0x119 | `pand` | 450 | 281_pand.c |
| 282 | 0x11a | `pandn` | 450 | 282_pandn.c |
| 283 | 0x11b | `por` | 450 | 283_por.c |
| 284 | 0x11c | `pxor` | 450 | 284_pxor.c |
| 287 | 0x11f | `rcpps` | 450 | 287_rcpps.c |
| 288 | 0x120 | `rcpss` | 450 | 288_rcpss.c |
| 289 | 0x121 | `rsqrtss` | 450 | 289_rsqrtss.c |
| 293 | 0x125 | `sqrtpd` | 450 | 293_sqrtpd.c |
| 294 | 0x126 | `sqrtps` | 450 | 294_sqrtps.c |
| 295 | 0x127 | `sqrtsd` | 450 | 295_sqrtsd.c |
| 296 | 0x128 | `sqrtss` | 450 | 296_sqrtss.c |
| 297 | 0x129 | `subpd` | 450 | 297_subpd.c |
| 298 | 0x12a | `subps` | 450 | 298_subps.c |
| 299 | 0x12b | `subsd` | 450 | 299_subsd.c |
| 300 | 0x12c | `subss` | 450 | 300_subss.c |
| 303 | 0x12f | `unpckhpd` | 450 | 303_unpckhpd.c |
| 304 | 0x130 | `unpckhps` | 450 | 304_unpckhps.c |
| 305 | 0x131 | `unpcklpd` | 450 | 305_unpcklpd.c |
| 306 | 0x132 | `unpcklps` | 450 | 306_unpcklps.c |
| 307 | 0x133 | `xorpd` | 450 | 307_xorpd.c |
| 308 | 0x134 | `xorps` | 450 | 308_xorps.c |
| 314 | 0x13a | `cpuid` | 620 | 314_cpuid.c |
| 336 | 0x150 | `rdtsc` | 467 | 336_rdtsc.c |
| 363 | 0x16b | `fabs` | 414 | 363_fabs.c |
| 365 | 0x16d | `fld1` | 414 | 365_fld1.c |
| 368 | 0x170 | `fldpi` | 414 | 368_fldpi.c |
| 369 | 0x171 | `fldlg2` | 414 | 369_fldlg2.c |
| 370 | 0x172 | `fldln2` | 414 | 370_fldln2.c |
| 371 | 0x173 | `fldz` | 414 | 371_fldz.c |
| 372 | 0x174 | `fyl2x` | 414 | 372_fyl2x.c |
| 373 | 0x175 | `fptan` | 414 | 373_fptan.c |
| 374 | 0x176 | `fpatan` | 414 | 374_fpatan.c |
| 376 | 0x178 | `fprem1` | 414 | 376_fprem1.c |
| 377 | 0x179 | `fdecstp` | 414 | 377_fdecstp.c |
| 378 | 0x17a | `fincstp` | 414 | 378_fincstp.c |
| 379 | 0x17b | `fprem` | 414 | 379_fprem.c |
| 382 | 0x17e | `frndint` | 414 | 382_frndint.c |
| 384 | 0x180 | `fsin` | 414 | 384_fsin.c |
| 385 | 0x181 | `fcos` | 414 | 385_fcos.c |
| 386 | 0x182 | `ftst` | 414 | 386_ftst.c |
| 388 | 0x184 | `f2xm1` | 414 | 388_f2xm1.c |
| 390 | 0x186 | `finit` | 414 | 390_finit.c |
| 391 | 0x187 | `fclex` | 414 | 391_fclex.c |
| 445 | 0x1bd | `syscall` | 412 | 445_syscall.c |
| 466 | 0x1d2 | `rsqrtps` | 450 | 466_rsqrtps.c |
| 610 | 0x262 | `crc32` | 472 | 610_crc32.c |

* * *

## 附录 B：663 条指令目录全表

`Y` = 有直接发射分支 / 有 lowering 顶层分支； `-` = 无。

| opcode | hex | 助记符 | 分支  | lowering | 可达节点 |
| --- | --- | --- | --- | --- | --- |
| 0   | 0x0 | db?? | \-  | Y   | 0   |
| 1   | 0x1 | push | Y   | Y   | 863 |
| 2   | 0x2 | pop | Y   | Y   | 730 |
| 3   | 0x3 | mov | \-  | Y   | 0   |
| 4   | 0x4 | add | Y   | Y   | 762 |
| 5   | 0x5 | xor | Y   | Y   | 762 |
| 6   | 0x6 | test | \-  | Y   | 0   |
| 7   | 0x7 | lea | \-  | Y   | 0   |
| 8   | 0x8 | inc | \-  | Y   | 0   |
| 9   | 0x9 | dec | \-  | Y   | 0   |
| 10  | 0xa | les | \-  | Y   | 0   |
| 11  | 0xb | lds | \-  | Y   | 0   |
| 12  | 0xc | lfs | \-  | Y   | 0   |
| 13  | 0xd | lgs | \-  | Y   | 0   |
| 14  | 0xe | lss | \-  | Y   | 0   |
| 15  | 0xf | xadd | Y   | Y   | 775 |
| 16  | 0x10 | bswap | \-  | Y   | 0   |
| 17  | 0x11 | j   | \-  | Y   | 0   |
| 18  | 0x12 | and | Y   | Y   | 762 |
| 19  | 0x13 | sub | Y   | Y   | 762 |
| 20  | 0x14 | stos | \-  | Y   | 0   |
| 21  | 0x15 | lods | \-  | Y   | 0   |
| 22  | 0x16 | nop | \-  | Y   | 0   |
| 23  | 0x17 | xchg | Y   | Y   | 735 |
| 24  | 0x18 | pushf | \-  | Y   | 0   |
| 25  | 0x19 | popf | Y   | Y   | 462 |
| 26  | 0x1a | sahf | \-  | Y   | 0   |
| 27  | 0x1b | lahf | \-  | Y   | 0   |
| 28  | 0x1c | shl | Y   | Y   | 607 |
| 29  | 0x1d | shr | Y   | Y   | 607 |
| 30  | 0x1e | sal | \-  | Y   | 0   |
| 31  | 0x1f | sar | \-  | Y   | 0   |
| 32  | 0x20 | rcl | Y   | Y   | 625 |
| 33  | 0x21 | rcr | Y   | Y   | 625 |
| 34  | 0x22 | rol | \-  | Y   | 0   |
| 35  | 0x23 | ror | \-  | Y   | 0   |
| 36  | 0x24 | shld | Y   | Y   | 613 |
| 37  | 0x25 | shrd | Y   | Y   | 613 |
| 38  | 0x26 | loope | \-  | Y   | 0   |
| 39  | 0x27 | loopne | \-  | Y   | 0   |
| 40  | 0x28 | loop | \-  | Y   | 0   |
| 41  | 0x29 | jcxz | \-  | Y   | 0   |
| 42  | 0x2a | in  | \-  | Y   | 0   |
| 43  | 0x2b | ins | \-  | Y   | 0   |
| 44  | 0x2c | out | \-  | Y   | 0   |
| 45  | 0x2d | outs | \-  | Y   | 0   |
| 46  | 0x2e | wait | Y   | Y   | 420 |
| 47  | 0x2f | cbw | \-  | Y   | 0   |
| 48  | 0x30 | cwde | \-  | Y   | 0   |
| 49  | 0x31 | cdqe | \-  | Y   | 0   |
| 50  | 0x32 | cwd | \-  | Y   | 0   |
| 51  | 0x33 | cdq | \-  | Y   | 0   |
| 52  | 0x34 | cqo | \-  | Y   | 0   |
| 53  | 0x35 | clc | \-  | Y   | 0   |
| 54  | 0x36 | stc | \-  | Y   | 0   |
| 55  | 0x37 | cli | \-  | Y   | 0   |
| 56  | 0x38 | sti | \-  | Y   | 0   |
| 57  | 0x39 | cld | \-  | Y   | 0   |
| 58  | 0x3a | std | \-  | Y   | 0   |
| 59  | 0x3b | not | \-  | Y   | 0   |
| 60  | 0x3c | neg | \-  | Y   | 0   |
| 61  | 0x3d | div | Y   | Y   | 735 |
| 62  | 0x3e | imul | Y   | Y   | 674 |
| 63  | 0x3f | idiv | Y   | Y   | 735 |
| 64  | 0x40 | mul | Y   | Y   | 674 |
| 65  | 0x41 | or  | Y   | Y   | 762 |
| 66  | 0x42 | adc | \-  | Y   | 0   |
| 67  | 0x43 | cmp | \-  | Y   | 0   |
| 68  | 0x44 | sbb | \-  | Y   | 0   |
| 69  | 0x45 | pusha | \-  | Y   | 0   |
| 70  | 0x46 | popa | \-  | Y   | 0   |
| 71  | 0x47 | ud0 | \-  | Y   | 0   |
| 72  | 0x48 | ret | Y   | Y   | 464 |
| 73  | 0x49 | nor | Y   | Y   | 704 |
| 74  | 0x4a | nand | Y   | Y   | 698 |
| 75  | 0x4b | crc | Y   | Y   | 654 |
| 76  | 0x4c | call | Y   | Y   | 418 |
| 77  | 0x4d | jmp | Y   | Y   | 461 |
| 78  | 0x4e | fstsw | Y   | Y   | 419 |
| 79  | 0x4f | fsqrt | Y   | Y   | 420 |
| 80  | 0x50 | fchs | Y   | Y   | 420 |
| 81  | 0x51 | fstcw | Y   | Y   | 419 |
| 82  | 0x52 | fldcw | Y   | Y   | 419 |
| 83  | 0x53 | fild | Y   | Y   | 419 |
| 84  | 0x54 | fist | Y   | Y   | 419 |
| 85  | 0x55 | fistp | Y   | Y   | 419 |
| 86  | 0x56 | fld | Y   | Y   | 419 |
| 87  | 0x57 | fstp | Y   | Y   | 419 |
| 88  | 0x58 | fst | Y   | Y   | 419 |
| 89  | 0x59 | fadd | Y   | Y   | 419 |
| 90  | 0x5a | fsub | Y   | Y   | 419 |
| 91  | 0x5b | fsubr | Y   | Y   | 419 |
| 92  | 0x5c | fisub | Y   | Y   | 419 |
| 93  | 0x5d | fisubr | \-  | Y   | 0   |
| 94  | 0x5e | fdiv | Y   | Y   | 419 |
| 95  | 0x5f | fcomp | Y   | Y   | 419 |
| 96  | 0x60 | fmul | Y   | Y   | 419 |
| 97  | 0x61 | repe | \-  | Y   | 0   |
| 98  | 0x62 | repne | \-  | Y   | 0   |
| 99  | 0x63 | rep | \-  | Y   | 0   |
| 100 | 0x64 | db  | \-  | Y   | 0   |
| 101 | 0x65 | dw  | \-  | Y   | 0   |
| 102 | 0x66 | dd  | \-  | Y   | 0   |
| 103 | 0x67 | dq  | \-  | Y   | 0   |
| 104 | 0x68 | movs | \-  | Y   | 0   |
| 105 | 0x69 | cmps | \-  | Y   | 0   |
| 106 | 0x6a | scas | \-  | Y   | 0   |
| 107 | 0x6b | movzx | \-  | Y   | 0   |
| 108 | 0x6c | movsx | \-  | Y   | 0   |
| 109 | 0x6d | clflush | \-  | Y   | 0   |
| 110 | 0x6e | pause | \-  | Y   | 0   |
| 111 | 0x6f | bound | \-  | Y   | 0   |
| 112 | 0x70 | arpl | \-  | Y   | 0   |
| 113 | 0x71 | daa | \-  | Y   | 0   |
| 114 | 0x72 | das | \-  | Y   | 0   |
| 115 | 0x73 | aaa | \-  | Y   | 0   |
| 116 | 0x74 | aam | \-  | Y   | 0   |
| 117 | 0x75 | aad | \-  | Y   | 0   |
| 118 | 0x76 | aas | \-  | Y   | 0   |
| 119 | 0x77 | enter | \-  | Y   | 0   |
| 120 | 0x78 | leave | \-  | Y   | 0   |
| 121 | 0x79 | int | \-  | Y   | 0   |
| 122 | 0x7a | into | \-  | Y   | 0   |
| 123 | 0x7b | iret | Y   | Y   | 464 |
| 124 | 0x7c | set | \-  | Y   | 0   |
| 125 | 0x7d | cmov | \-  | Y   | 0   |
| 126 | 0x7e | addpd | Y   | Y   | 455 |
| 127 | 0x7f | addps | Y   | Y   | 455 |
| 128 | 0x80 | addsd | Y   | Y   | 455 |
| 129 | 0x81 | addss | Y   | Y   | 455 |
| 130 | 0x82 | andpd | Y   | Y   | 455 |
| 131 | 0x83 | andps | Y   | Y   | 455 |
| 132 | 0x84 | andnpd | Y   | Y   | 455 |
| 133 | 0x85 | andnps | Y   | Y   | 455 |
| 134 | 0x86 | cmppd | \-  | Y   | 0   |
| 135 | 0x87 | cmpps | \-  | Y   | 0   |
| 136 | 0x88 | cmpsd | \-  | Y   | 0   |
| 137 | 0x89 | cmpss | \-  | Y   | 0   |
| 138 | 0x8a | comisd | \-  | Y   | 0   |
| 139 | 0x8b | comiss | \-  | Y   | 0   |
| 140 | 0x8c | cvtdq2ps | \-  | Y   | 0   |
| 141 | 0x8d | cvtpd2dq | \-  | Y   | 0   |
| 142 | 0x8e | cvtdq2pd | \-  | Y   | 0   |
| 143 | 0x8f | cvtpd2pi | \-  | Y   | 0   |
| 144 | 0x90 | cvtps2pi | \-  | Y   | 0   |
| 145 | 0x91 | cvtpd2ps | \-  | Y   | 0   |
| 146 | 0x92 | cvtps2pd | \-  | Y   | 0   |
| 147 | 0x93 | cvtpi2pd | \-  | Y   | 0   |
| 148 | 0x94 | cvtpi2ps | \-  | Y   | 0   |
| 149 | 0x95 | cvtps2dq | \-  | Y   | 0   |
| 150 | 0x96 | cvtsd2si | \-  | Y   | 0   |
| 151 | 0x97 | cvtss2si | \-  | Y   | 0   |
| 152 | 0x98 | cvtsd2ss | \-  | Y   | 0   |
| 153 | 0x99 | cvtss2sd | \-  | Y   | 0   |
| 154 | 0x9a | cvttpd2pi | \-  | Y   | 0   |
| 155 | 0x9b | cvttps2pi | \-  | Y   | 0   |
| 156 | 0x9c | cvttpd2dq | \-  | Y   | 0   |
| 157 | 0x9d | cvttps2dq | \-  | Y   | 0   |
| 158 | 0x9e | cvttsd2si | \-  | Y   | 0   |
| 159 | 0x9f | cvttss2si | \-  | Y   | 0   |
| 160 | 0xa0 | divpd | Y   | Y   | 455 |
| 161 | 0xa1 | divps | Y   | Y   | 455 |
| 162 | 0xa2 | divsd | Y   | Y   | 455 |
| 163 | 0xa3 | divss | Y   | Y   | 455 |
| 164 | 0xa4 | maxpd | Y   | Y   | 455 |
| 165 | 0xa5 | maxps | Y   | Y   | 455 |
| 166 | 0xa6 | maxsd | Y   | Y   | 455 |
| 167 | 0xa7 | maxss | Y   | Y   | 455 |
| 168 | 0xa8 | minpd | Y   | Y   | 455 |
| 169 | 0xa9 | minps | Y   | Y   | 455 |
| 170 | 0xaa | minsd | Y   | Y   | 455 |
| 171 | 0xab | minss | Y   | Y   | 455 |
| 172 | 0xac | mulpd | Y   | Y   | 455 |
| 173 | 0xad | mulps | Y   | Y   | 455 |
| 174 | 0xae | mulsd | Y   | Y   | 455 |
| 175 | 0xaf | mulss | Y   | Y   | 455 |
| 176 | 0xb0 | orpd | Y   | Y   | 455 |
| 177 | 0xb1 | orps | Y   | Y   | 455 |
| 178 | 0xb2 | movd | \-  | Y   | 0   |
| 179 | 0xb3 | movq | \-  | Y   | 0   |
| 180 | 0xb4 | movntq | \-  | Y   | 0   |
| 181 | 0xb5 | movapd | \-  | Y   | 0   |
| 182 | 0xb6 | movaps | Y   | Y   | 455 |
| 183 | 0xb7 | movdqa | Y   | Y   | 455 |
| 184 | 0xb8 | movdqu | Y   | Y   | 455 |
| 185 | 0xb9 | movdq2q | \-  | Y   | 0   |
| 186 | 0xba | movq2dq | \-  | Y   | 0   |
| 187 | 0xbb | movhlps | \-  | Y   | 0   |
| 188 | 0xbc | movhpd | \-  | Y   | 0   |
| 189 | 0xbd | movhps | Y   | Y   | 455 |
| 190 | 0xbe | movlhps | Y   | Y   | 455 |
| 191 | 0xbf | movlpd | Y   | Y   | 455 |
| 192 | 0xc0 | movlps | \-  | Y   | 0   |
| 193 | 0xc1 | movmskpd | \-  | Y   | 0   |
| 194 | 0xc2 | movmskps | \-  | Y   | 0   |
| 195 | 0xc3 | movnti | \-  | Y   | 0   |
| 196 | 0xc4 | movntpd | \-  | Y   | 0   |
| 197 | 0xc5 | movntps | \-  | Y   | 0   |
| 198 | 0xc6 | movsd | Y   | Y   | 455 |
| 199 | 0xc7 | movss | Y   | Y   | 455 |
| 200 | 0xc8 | movupd | Y   | Y   | 455 |
| 201 | 0xc9 | movups | Y   | Y   | 455 |
| 202 | 0xca | pmovmskb | Y   | Y   | 435 |
| 203 | 0xcb | psadbw | \-  | Y   | 0   |
| 204 | 0xcc | pshufw | \-  | Y   | 0   |
| 205 | 0xcd | pshufd | \-  | Y   | 0   |
| 206 | 0xce | pshuflw | \-  | Y   | 0   |
| 207 | 0xcf | pshufhw | \-  | Y   | 0   |
| 208 | 0xd0 | psubb | Y   | Y   | 455 |
| 209 | 0xd1 | psubw | Y   | Y   | 455 |
| 210 | 0xd2 | psubd | Y   | Y   | 455 |
| 211 | 0xd3 | psubq | Y   | Y   | 455 |
| 212 | 0xd4 | psubsb | \-  | Y   | 0   |
| 213 | 0xd5 | psubsw | \-  | Y   | 0   |
| 214 | 0xd6 | psubusb | Y   | Y   | 455 |
| 215 | 0xd7 | psubusw | Y   | Y   | 455 |
| 216 | 0xd8 | paddb | Y   | Y   | 455 |
| 217 | 0xd9 | paddw | Y   | Y   | 455 |
| 218 | 0xda | paddd | Y   | Y   | 455 |
| 219 | 0xdb | paddq | Y   | Y   | 455 |
| 220 | 0xdc | paddsb | \-  | Y   | 0   |
| 221 | 0xdd | paddsw | \-  | Y   | 0   |
| 222 | 0xde | paddusb | Y   | Y   | 455 |
| 223 | 0xdf | paddusw | Y   | Y   | 455 |
| 224 | 0xe0 | pavgb | \-  | Y   | 0   |
| 225 | 0xe1 | pavgw | \-  | Y   | 0   |
| 226 | 0xe2 | pinsrb | \-  | Y   | 0   |
| 227 | 0xe3 | pinsrw | \-  | Y   | 0   |
| 228 | 0xe4 | pinsrd | \-  | Y   | 0   |
| 229 | 0xe5 | pinsrq | \-  | Y   | 0   |
| 230 | 0xe6 | pextrw | \-  | Y   | 0   |
| 231 | 0xe7 | pmaxsb | \-  | Y   | 0   |
| 232 | 0xe8 | pmaxsw | \-  | Y   | 0   |
| 233 | 0xe9 | pmaxsd | \-  | Y   | 0   |
| 234 | 0xea | pmaxub | \-  | Y   | 0   |
| 235 | 0xeb | pmaxuw | \-  | Y   | 0   |
| 236 | 0xec | pmaxud | \-  | Y   | 0   |
| 237 | 0xed | pminsb | \-  | Y   | 0   |
| 238 | 0xee | pminsw | \-  | Y   | 0   |
| 239 | 0xef | pminsd | \-  | Y   | 0   |
| 240 | 0xf0 | pminub | \-  | Y   | 0   |
| 241 | 0xf1 | pminuw | \-  | Y   | 0   |
| 242 | 0xf2 | pminud | \-  | Y   | 0   |
| 243 | 0xf3 | pmulhuw | Y   | Y   | 455 |
| 244 | 0xf4 | pmulhw | Y   | Y   | 455 |
| 245 | 0xf5 | pmullw | Y   | Y   | 455 |
| 246 | 0xf6 | pmuludq | Y   | Y   | 455 |
| 247 | 0xf7 | pmulld | Y   | Y   | 455 |
| 248 | 0xf8 | psllw | \-  | Y   | 0   |
| 249 | 0xf9 | pslld | \-  | Y   | 0   |
| 250 | 0xfa | psllq | \-  | Y   | 0   |
| 251 | 0xfb | pslldq | \-  | Y   | 0   |
| 252 | 0xfc | psllvd | \-  | Y   | 0   |
| 253 | 0xfd | psllvq | \-  | Y   | 0   |
| 254 | 0xfe | psraw | \-  | Y   | 0   |
| 255 | 0xff | psrad | \-  | Y   | 0   |
| 256 | 0x100 | psrlw | \-  | Y   | 0   |
| 257 | 0x101 | psrld | \-  | Y   | 0   |
| 258 | 0x102 | psrlq | \-  | Y   | 0   |
| 259 | 0x103 | psrldq | \-  | Y   | 0   |
| 260 | 0x104 | psrlvd | \-  | Y   | 0   |
| 261 | 0x105 | psrlvq | \-  | Y   | 0   |
| 262 | 0x106 | punpcklbw | Y   | Y   | 452 |
| 263 | 0x107 | punpcklwd | Y   | Y   | 452 |
| 264 | 0x108 | punpckldq | Y   | Y   | 452 |
| 265 | 0x109 | punpcklqdq | Y   | Y   | 452 |
| 266 | 0x10a | punpckhqdq | Y   | Y   | 452 |
| 267 | 0x10b | packusdw | \-  | \-  | 0   |
| 268 | 0x10c | pcmpgtb | \-  | \-  | 0   |
| 269 | 0x10d | pcmpgtw | \-  | \-  | 0   |
| 270 | 0x10e | pcmpgtd | \-  | \-  | 0   |
| 271 | 0x10f | pcmpeqb | Y   | \-  | 450 |
| 272 | 0x110 | pcmpeqw | Y   | \-  | 450 |
| 273 | 0x111 | pcmpeqd | Y   | \-  | 450 |
| 274 | 0x112 | emms | \-  | \-  | 0   |
| 275 | 0x113 | packsswb | Y   | \-  | 450 |
| 276 | 0x114 | packuswb | Y   | \-  | 450 |
| 277 | 0x115 | punpckhbw | Y   | \-  | 450 |
| 278 | 0x116 | punpckhwd | Y   | \-  | 450 |
| 279 | 0x117 | punpckhdq | Y   | \-  | 450 |
| 280 | 0x118 | packssdw | Y   | \-  | 450 |
| 281 | 0x119 | pand | Y   | \-  | 450 |
| 282 | 0x11a | pandn | Y   | \-  | 450 |
| 283 | 0x11b | por | Y   | \-  | 450 |
| 284 | 0x11c | pxor | Y   | \-  | 450 |
| 285 | 0x11d | pmaddwd | \-  | \-  | 0   |
| 286 | 0x11e | pclmulqdq | \-  | \-  | 0   |
| 287 | 0x11f | rcpps | Y   | \-  | 450 |
| 288 | 0x120 | rcpss | Y   | \-  | 450 |
| 289 | 0x121 | rsqrtss | Y   | \-  | 450 |
| 290 | 0x122 | movsxd | \-  | \-  | 0   |
| 291 | 0x123 | shufps | \-  | \-  | 0   |
| 292 | 0x124 | shufpd | \-  | \-  | 0   |
| 293 | 0x125 | sqrtpd | Y   | \-  | 450 |
| 294 | 0x126 | sqrtps | Y   | \-  | 450 |
| 295 | 0x127 | sqrtsd | Y   | \-  | 450 |
| 296 | 0x128 | sqrtss | Y   | \-  | 450 |
| 297 | 0x129 | subpd | Y   | \-  | 450 |
| 298 | 0x12a | subps | Y   | \-  | 450 |
| 299 | 0x12b | subsd | Y   | \-  | 450 |
| 300 | 0x12c | subss | Y   | \-  | 450 |
| 301 | 0x12d | ucomisd | \-  | \-  | 0   |
| 302 | 0x12e | ucomiss | \-  | \-  | 0   |
| 303 | 0x12f | unpckhpd | Y   | \-  | 450 |
| 304 | 0x130 | unpckhps | Y   | \-  | 450 |
| 305 | 0x131 | unpcklpd | Y   | \-  | 450 |
| 306 | 0x132 | unpcklps | Y   | \-  | 450 |
| 307 | 0x133 | xorpd | Y   | \-  | 450 |
| 308 | 0x134 | xorps | Y   | \-  | 450 |
| 309 | 0x135 | bt  | \-  | \-  | 0   |
| 310 | 0x136 | bts | \-  | \-  | 0   |
| 311 | 0x137 | btr | \-  | \-  | 0   |
| 312 | 0x138 | btc | \-  | \-  | 0   |
| 313 | 0x139 | xlat | \-  | \-  | 0   |
| 314 | 0x13a | cpuid | Y   | \-  | 620 |
| 315 | 0x13b | rsm | \-  | \-  | 0   |
| 316 | 0x13c | bsf | \-  | \-  | 0   |
| 317 | 0x13d | bsr | \-  | \-  | 0   |
| 318 | 0x13e | cmpxchg | \-  | \-  | 0   |
| 319 | 0x13f | cmpxchg8b | \-  | \-  | 0   |
| 320 | 0x140 | hlt | \-  | \-  | 0   |
| 321 | 0x141 | cmc | \-  | \-  | 0   |
| 322 | 0x142 | lgdt | \-  | \-  | 0   |
| 323 | 0x143 | sgdt | \-  | \-  | 0   |
| 324 | 0x144 | lidt | \-  | \-  | 0   |
| 325 | 0x145 | sidt | \-  | \-  | 0   |
| 326 | 0x146 | smsw | \-  | \-  | 0   |
| 327 | 0x147 | lmsw | \-  | \-  | 0   |
| 328 | 0x148 | invlpg | \-  | \-  | 0   |
| 329 | 0x149 | lar | \-  | \-  | 0   |
| 330 | 0x14a | lsl | \-  | \-  | 0   |
| 331 | 0x14b | clts | \-  | \-  | 0   |
| 332 | 0x14c | invd | \-  | \-  | 0   |
| 333 | 0x14d | wbinvd | \-  | \-  | 0   |
| 334 | 0x14e | ud2 | \-  | \-  | 0   |
| 335 | 0x14f | wrmsr | \-  | \-  | 0   |
| 336 | 0x150 | rdtsc | Y   | \-  | 467 |
| 337 | 0x151 | rdmsr | \-  | \-  | 0   |
| 338 | 0x152 | rdpmc | \-  | \-  | 0   |
| 339 | 0x153 | fcom | \-  | \-  | 0   |
| 340 | 0x154 | fdivr | \-  | \-  | 0   |
| 341 | 0x155 | fiadd | \-  | \-  | 0   |
| 342 | 0x156 | fimul | \-  | \-  | 0   |
| 343 | 0x157 | ficom | \-  | \-  | 0   |
| 344 | 0x158 | ficomp | \-  | \-  | 0   |
| 345 | 0x159 | fidiv | \-  | \-  | 0   |
| 346 | 0x15a | fidivr | \-  | \-  | 0   |
| 347 | 0x15b | faddp | \-  | \-  | 0   |
| 348 | 0x15c | fmulp | \-  | \-  | 0   |
| 349 | 0x15d | fsubp | \-  | \-  | 0   |
| 350 | 0x15e | fsubrp | \-  | \-  | 0   |
| 351 | 0x15f | fdivp | \-  | \-  | 0   |
| 352 | 0x160 | fdivrp | \-  | \-  | 0   |
| 353 | 0x161 | fbld | \-  | \-  | 0   |
| 354 | 0x162 | fbstp | \-  | \-  | 0   |
| 355 | 0x163 | ffree | \-  | \-  | 0   |
| 356 | 0x164 | frstor | \-  | \-  | 0   |
| 357 | 0x165 | fsave | \-  | \-  | 0   |
| 358 | 0x166 | fucom | \-  | \-  | 0   |
| 359 | 0x167 | fucomp | \-  | \-  | 0   |
| 360 | 0x168 | fldenv | \-  | \-  | 0   |
| 361 | 0x169 | fstenvm | \-  | \-  | 0   |
| 362 | 0x16a | fxch | \-  | \-  | 0   |
| 363 | 0x16b | fabs | Y   | \-  | 414 |
| 364 | 0x16c | fxam | \-  | \-  | 0   |
| 365 | 0x16d | fld1 | Y   | \-  | 414 |
| 366 | 0x16e | fldl2t | \-  | \-  | 0   |
| 367 | 0x16f | fldl2e | \-  | \-  | 0   |
| 368 | 0x170 | fldpi | Y   | \-  | 414 |
| 369 | 0x171 | fldlg2 | Y   | \-  | 414 |
| 370 | 0x172 | fldln2 | Y   | \-  | 414 |
| 371 | 0x173 | fldz | Y   | \-  | 414 |
| 372 | 0x174 | fyl2x | Y   | \-  | 414 |
| 373 | 0x175 | fptan | Y   | \-  | 414 |
| 374 | 0x176 | fpatan | Y   | \-  | 414 |
| 375 | 0x177 | fxtract | \-  | \-  | 0   |
| 376 | 0x178 | fprem1 | Y   | \-  | 414 |
| 377 | 0x179 | fdecstp | Y   | \-  | 414 |
| 378 | 0x17a | fincstp | Y   | \-  | 414 |
| 379 | 0x17b | fprem | Y   | \-  | 414 |
| 380 | 0x17c | fyl2xp1 | \-  | \-  | 0   |
| 381 | 0x17d | fsincos | \-  | \-  | 0   |
| 382 | 0x17e | frndint | Y   | \-  | 414 |
| 383 | 0x17f | fscale | \-  | \-  | 0   |
| 384 | 0x180 | fsin | Y   | \-  | 414 |
| 385 | 0x181 | fcos | Y   | \-  | 414 |
| 386 | 0x182 | ftst | Y   | \-  | 414 |
| 387 | 0x183 | fstenv | \-  | \-  | 0   |
| 388 | 0x184 | f2xm1 | Y   | \-  | 414 |
| 389 | 0x185 | fnop | \-  | \-  | 0   |
| 390 | 0x186 | finit | Y   | \-  | 414 |
| 391 | 0x187 | fclex | Y   | \-  | 414 |
| 392 | 0x188 | fcompp | \-  | \-  | 0   |
| 393 | 0x189 | sysenter | \-  | \-  | 0   |
| 394 | 0x18a | sysexit | \-  | \-  | 0   |
| 395 | 0x18b | sldt | \-  | \-  | 0   |
| 396 | 0x18c | str | \-  | \-  | 0   |
| 397 | 0x18d | lldt | \-  | \-  | 0   |
| 398 | 0x18e | ltr | \-  | \-  | 0   |
| 399 | 0x18f | verr | \-  | \-  | 0   |
| 400 | 0x190 | verw | \-  | \-  | 0   |
| 401 | 0x191 | sfence | \-  | \-  | 0   |
| 402 | 0x192 | lfence | \-  | \-  | 0   |
| 403 | 0x193 | mfence | \-  | \-  | 0   |
| 404 | 0x194 | prefetchnta | \-  | \-  | 0   |
| 405 | 0x195 | prefetcht0 | \-  | \-  | 0   |
| 406 | 0x196 | prefetcht1 | \-  | \-  | 0   |
| 407 | 0x197 | prefetcht2 | \-  | \-  | 0   |
| 408 | 0x198 | prefetch | \-  | \-  | 0   |
| 409 | 0x199 | prefetchw | \-  | \-  | 0   |
| 410 | 0x19a | fxrstor | \-  | \-  | 0   |
| 411 | 0x19b | fxsave | \-  | \-  | 0   |
| 412 | 0x19c | ldmxcsr | \-  | \-  | 0   |
| 413 | 0x19d | stmxcsr | \-  | \-  | 0   |
| 414 | 0x19e | fcmovb | \-  | \-  | 0   |
| 415 | 0x19f | fcmove | \-  | \-  | 0   |
| 416 | 0x1a0 | fcmovbe | \-  | \-  | 0   |
| 417 | 0x1a1 | fcmovu | \-  | \-  | 0   |
| 418 | 0x1a2 | fcmovnb | \-  | \-  | 0   |
| 419 | 0x1a3 | fcmovne | \-  | \-  | 0   |
| 420 | 0x1a4 | fcmovnbe | \-  | \-  | 0   |
| 421 | 0x1a5 | fcmovnu | \-  | \-  | 0   |
| 422 | 0x1a6 | fucomi | \-  | \-  | 0   |
| 423 | 0x1a7 | fcomi | \-  | \-  | 0   |
| 424 | 0x1a8 | fucomip | \-  | \-  | 0   |
| 425 | 0x1a9 | fcomip | \-  | \-  | 0   |
| 426 | 0x1aa | fucompp | \-  | \-  | 0   |
| 427 | 0x1ab | vmcall | \-  | \-  | 0   |
| 428 | 0x1ac | vmlaunch | \-  | \-  | 0   |
| 429 | 0x1ad | vmresume | \-  | \-  | 0   |
| 430 | 0x1ae | vmxoff | \-  | \-  | 0   |
| 431 | 0x1af | monitor | \-  | \-  | 0   |
| 432 | 0x1b0 | mwait | \-  | \-  | 0   |
| 433 | 0x1b1 | xgetbv | \-  | \-  | 0   |
| 434 | 0x1b2 | xsetbv | \-  | \-  | 0   |
| 435 | 0x1b3 | vmrun | \-  | \-  | 0   |
| 436 | 0x1b4 | vmmcall | \-  | \-  | 0   |
| 437 | 0x1b5 | vmload | \-  | \-  | 0   |
| 438 | 0x1b6 | vmsave | \-  | \-  | 0   |
| 439 | 0x1b7 | stgi | \-  | \-  | 0   |
| 440 | 0x1b8 | clgi | \-  | \-  | 0   |
| 441 | 0x1b9 | skinit | \-  | \-  | 0   |
| 442 | 0x1ba | invlpga | \-  | \-  | 0   |
| 443 | 0x1bb | swapgs | \-  | \-  | 0   |
| 444 | 0x1bc | rdtscp | \-  | \-  | 0   |
| 445 | 0x1bd | syscall | Y   | \-  | 412 |
| 446 | 0x1be | sysret | \-  | \-  | 0   |
| 447 | 0x1bf | femms | \-  | \-  | 0   |
| 448 | 0x1c0 | getsec | \-  | \-  | 0   |
| 449 | 0x1c1 | pshufb | \-  | \-  | 0   |
| 450 | 0x1c2 | phaddw | \-  | \-  | 0   |
| 451 | 0x1c3 | phaddd | \-  | \-  | 0   |
| 452 | 0x1c4 | phaddsw | \-  | \-  | 0   |
| 453 | 0x1c5 | pmaddubsw | \-  | \-  | 0   |
| 454 | 0x1c6 | phsubw | \-  | \-  | 0   |
| 455 | 0x1c7 | phsubd | \-  | \-  | 0   |
| 456 | 0x1c8 | phsubsw | \-  | \-  | 0   |
| 457 | 0x1c9 | psignb | \-  | \-  | 0   |
| 458 | 0x1ca | psignw | \-  | \-  | 0   |
| 459 | 0x1cb | psignd | \-  | \-  | 0   |
| 460 | 0x1cc | pmulhrsw | \-  | \-  | 0   |
| 461 | 0x1cd | pabsb | \-  | \-  | 0   |
| 462 | 0x1ce | pabsw | \-  | \-  | 0   |
| 463 | 0x1cf | pabsd | \-  | \-  | 0   |
| 464 | 0x1d0 | movbe | \-  | \-  | 0   |
| 465 | 0x1d1 | palignr | \-  | \-  | 0   |
| 466 | 0x1d2 | rsqrtps | Y   | \-  | 450 |
| 467 | 0x1d3 | vmread | \-  | \-  | 0   |
| 468 | 0x1d4 | vmwrite | \-  | \-  | 0   |
| 469 | 0x1d5 | svldt | \-  | \-  | 0   |
| 470 | 0x1d6 | rsldt | \-  | \-  | 0   |
| 471 | 0x1d7 | svts | \-  | \-  | 0   |
| 472 | 0x1d8 | rsts | \-  | \-  | 0   |
| 473 | 0x1d9 | xsave | \-  | \-  | 0   |
| 474 | 0x1da | xrstor | \-  | \-  | 0   |
| 475 | 0x1db | vmptrld | \-  | \-  | 0   |
| 476 | 0x1dc | vmptrst | \-  | \-  | 0   |
| 477 | 0x1dd | maskmovq | \-  | \-  | 0   |
| 478 | 0x1de | fnstenv | \-  | \-  | 0   |
| 479 | 0x1df | fnstcw | \-  | \-  | 0   |
| 480 | 0x1e0 | fstp1 | \-  | \-  | 0   |
| 481 | 0x1e1 | fneni | \-  | \-  | 0   |
| 482 | 0x1e2 | fndisi | \-  | \-  | 0   |
| 483 | 0x1e3 | fnclex | \-  | \-  | 0   |
| 484 | 0x1e4 | fninit | \-  | \-  | 0   |
| 485 | 0x1e5 | fsetpm | \-  | \-  | 0   |
| 486 | 0x1e6 | fisttp | \-  | \-  | 0   |
| 487 | 0x1e7 | fnsave | \-  | \-  | 0   |
| 488 | 0x1e8 | fnstsw | \-  | \-  | 0   |
| 489 | 0x1e9 | fxch4 | \-  | \-  | 0   |
| 490 | 0x1ea | fcomp5 | \-  | \-  | 0   |
| 491 | 0x1eb | ffreep | \-  | \-  | 0   |
| 492 | 0x1ec | fxch7 | \-  | \-  | 0   |
| 493 | 0x1ed | fstp8 | \-  | \-  | 0   |
| 494 | 0x1ee | fstp9 | \-  | \-  | 0   |
| 495 | 0x1ef | haddpd | \-  | \-  | 0   |
| 496 | 0x1f0 | hsubpd | \-  | \-  | 0   |
| 497 | 0x1f1 | addsubpd | \-  | \-  | 0   |
| 498 | 0x1f2 | addsubps | \-  | \-  | 0   |
| 499 | 0x1f3 | movntdq | \-  | \-  | 0   |
| 500 | 0x1f4 | fcom2 | \-  | \-  | 0   |
| 501 | 0x1f5 | fcomp3 | \-  | \-  | 0   |
| 502 | 0x1f6 | haddps | \-  | \-  | 0   |
| 503 | 0x1f7 | hsubps | \-  | \-  | 0   |
| 504 | 0x1f8 | movddup | \-  | \-  | 0   |
| 505 | 0x1f9 | movsldup | \-  | \-  | 0   |
| 506 | 0x1fa | cvtsi2sd | \-  | \-  | 0   |
| 507 | 0x1fb | cvtsi2ss | \-  | \-  | 0   |
| 508 | 0x1fc | movntsd | \-  | \-  | 0   |
| 509 | 0x1fd | movntss | \-  | \-  | 0   |
| 510 | 0x1fe | lddqu | \-  | \-  | 0   |
| 511 | 0x1ff | movshdup | \-  | \-  | 0   |
| 512 | 0x200 | popcnt | \-  | \-  | 0   |
| 513 | 0x201 | tzcnt | \-  | \-  | 0   |
| 514 | 0x202 | lzcnt | \-  | \-  | 0   |
| 515 | 0x203 | pblendvb | \-  | \-  | 0   |
| 516 | 0x204 | pblendps | \-  | \-  | 0   |
| 517 | 0x205 | pblendpd | \-  | \-  | 0   |
| 518 | 0x206 | pblendw | \-  | \-  | 0   |
| 519 | 0x207 | ptest | \-  | \-  | 0   |
| 520 | 0x208 | pmovsxbw | \-  | \-  | 0   |
| 521 | 0x209 | pmovsxbd | \-  | \-  | 0   |
| 522 | 0x20a | pmovsxbq | \-  | \-  | 0   |
| 523 | 0x20b | pmovsxwd | \-  | \-  | 0   |
| 524 | 0x20c | pmovsxwq | \-  | \-  | 0   |
| 525 | 0x20d | pmovsxdq | \-  | \-  | 0   |
| 526 | 0x20e | pmuldq | \-  | \-  | 0   |
| 527 | 0x20f | pcmpeqq | \-  | \-  | 0   |
| 528 | 0x210 | movntdqa | \-  | \-  | 0   |
| 529 | 0x211 | xsaveopt | \-  | \-  | 0   |
| 530 | 0x212 | maskmovdqu | \-  | \-  | 0   |
| 531 | 0x213 | ud1 | \-  | \-  | 0   |
| 532 | 0x214 | pcmpgtq | \-  | \-  | 0   |
| 533 | 0x215 | aesdec | \-  | \-  | 0   |
| 534 | 0x216 | aesdeclast | \-  | \-  | 0   |
| 535 | 0x217 | aesenc | \-  | \-  | 0   |
| 536 | 0x218 | aesenclast | \-  | \-  | 0   |
| 537 | 0x219 | aesimc | \-  | \-  | 0   |
| 538 | 0x21a | aeskeygenassist | \-  | \-  | 0   |
| 539 | 0x21b | rdrand | \-  | \-  | 0   |
| 540 | 0x21c | rdseed | \-  | \-  | 0   |
| 541 | 0x21d | pmovzxbw | \-  | \-  | 0   |
| 542 | 0x21e | pmovzxbd | \-  | \-  | 0   |
| 543 | 0x21f | pmovzxbq | \-  | \-  | 0   |
| 544 | 0x220 | pmovzxwd | \-  | \-  | 0   |
| 545 | 0x221 | pmovzxwq | \-  | \-  | 0   |
| 546 | 0x222 | pmovzxdq | \-  | \-  | 0   |
| 547 | 0x223 | fnmadd132pd | \-  | \-  | 0   |
| 548 | 0x224 | fnmadd213pd | \-  | \-  | 0   |
| 549 | 0x225 | fnmadd231pd | \-  | \-  | 0   |
| 550 | 0x226 | fnmadd132ps | \-  | \-  | 0   |
| 551 | 0x227 | fnmadd213ps | \-  | \-  | 0   |
| 552 | 0x228 | fnmadd231ps | \-  | \-  | 0   |
| 553 | 0x229 | fnmadd132sd | \-  | \-  | 0   |
| 554 | 0x22a | fnmadd213sd | \-  | \-  | 0   |
| 555 | 0x22b | fnmadd231sd | \-  | \-  | 0   |
| 556 | 0x22c | fnmadd132ss | \-  | \-  | 0   |
| 557 | 0x22d | fnmadd213ss | \-  | \-  | 0   |
| 558 | 0x22e | fnmadd231ss | \-  | \-  | 0   |
| 559 | 0x22f | fmadd132pd | \-  | \-  | 0   |
| 560 | 0x230 | fmadd213pd | \-  | \-  | 0   |
| 561 | 0x231 | fmadd231pd | \-  | \-  | 0   |
| 562 | 0x232 | fmadd132ps | \-  | \-  | 0   |
| 563 | 0x233 | fmadd213ps | \-  | \-  | 0   |
| 564 | 0x234 | fmadd231ps | \-  | \-  | 0   |
| 565 | 0x235 | fmadd132sd | \-  | \-  | 0   |
| 566 | 0x236 | fmadd213sd | \-  | \-  | 0   |
| 567 | 0x237 | fmadd231sd | \-  | \-  | 0   |
| 568 | 0x238 | fmadd132ss | \-  | \-  | 0   |
| 569 | 0x239 | fmadd213ss | \-  | \-  | 0   |
| 570 | 0x23a | fmadd231ss | \-  | \-  | 0   |
| 571 | 0x23b | fmsub132pd | \-  | \-  | 0   |
| 572 | 0x23c | fmsub213pd | \-  | \-  | 0   |
| 573 | 0x23d | fmsub231pd | \-  | \-  | 0   |
| 574 | 0x23e | fmsub132ps | \-  | \-  | 0   |
| 575 | 0x23f | fmsub213ps | \-  | \-  | 0   |
| 576 | 0x240 | fmsub231ps | \-  | \-  | 0   |
| 577 | 0x241 | fmsub132sd | \-  | \-  | 0   |
| 578 | 0x242 | fmsub213sd | \-  | \-  | 0   |
| 579 | 0x243 | fmsub231sd | \-  | \-  | 0   |
| 580 | 0x244 | fmsub132ss | \-  | \-  | 0   |
| 581 | 0x245 | fmsub213ss | \-  | \-  | 0   |
| 582 | 0x246 | fmsub231ss | \-  | \-  | 0   |
| 583 | 0x247 | fmaddsub132pd | \-  | \-  | 0   |
| 584 | 0x248 | fmaddsub213pd | \-  | \-  | 0   |
| 585 | 0x249 | fmaddsub231pd | \-  | \-  | 0   |
| 586 | 0x24a | fmaddsub132ps | \-  | \-  | 0   |
| 587 | 0x24b | fmaddsub213ps | \-  | \-  | 0   |
| 588 | 0x24c | fmaddsub231ps | \-  | \-  | 0   |
| 589 | 0x24d | uleb | \-  | \-  | 0   |
| 590 | 0x24e | sleb | \-  | \-  | 0   |
| 591 | 0x24f | dc  | \-  | \-  | 0   |
| 592 | 0x250 | broadcastss | \-  | \-  | 0   |
| 593 | 0x251 | broadcastsd | \-  | \-  | 0   |
| 594 | 0x252 | broadcastb | \-  | \-  | 0   |
| 595 | 0x253 | broadcastw | \-  | \-  | 0   |
| 596 | 0x254 | broadcastd | \-  | \-  | 0   |
| 597 | 0x255 | broadcastq | \-  | \-  | 0   |
| 598 | 0x256 | broadcastf128 | \-  | \-  | 0   |
| 599 | 0x257 | broadcasti128 | \-  | \-  | 0   |
| 600 | 0x258 | perm2f128 | \-  | \-  | 0   |
| 601 | 0x259 | permilpd | \-  | \-  | 0   |
| 602 | 0x25a | permilps | \-  | \-  | 0   |
| 603 | 0x25b | perm2i128 | \-  | \-  | 0   |
| 604 | 0x25c | pmaskmovd | \-  | \-  | 0   |
| 605 | 0x25d | pmaskmovq | \-  | \-  | 0   |
| 606 | 0x25e | roundpd | \-  | \-  | 0   |
| 607 | 0x25f | roundps | \-  | \-  | 0   |
| 608 | 0x260 | roundss | \-  | \-  | 0   |
| 609 | 0x261 | roundsd | \-  | \-  | 0   |
| 610 | 0x262 | crc32 | Y   | \-  | 472 |
| 611 | 0x263 | pextrb | \-  | \-  | 0   |
| 612 | 0x264 | pextrd | \-  | \-  | 0   |
| 613 | 0x265 | pextrq | \-  | \-  | 0   |
| 614 | 0x266 | zeroupper | \-  | \-  | 0   |
| 615 | 0x267 | zeroall | \-  | \-  | 0   |
| 616 | 0x268 | blendpd | \-  | \-  | 0   |
| 617 | 0x269 | blendps | \-  | \-  | 0   |
| 618 | 0x26a | blendvpd | \-  | \-  | 0   |
| 619 | 0x26b | blendvps | \-  | \-  | 0   |
| 620 | 0x26c | dpps | \-  | \-  | 0   |
| 621 | 0x26d | extractf128 | \-  | \-  | 0   |
| 622 | 0x26e | insertf128 | \-  | \-  | 0   |
| 623 | 0x26f | maskmovpd | \-  | \-  | 0   |
| 624 | 0x270 | maskmovps | \-  | \-  | 0   |
| 625 | 0x271 | testps | \-  | \-  | 0   |
| 626 | 0x272 | testpd | \-  | \-  | 0   |
| 627 | 0x273 | pcmpistri | \-  | \-  | 0   |
| 628 | 0x274 | extractps | \-  | \-  | 0   |
| 629 | 0x275 | insertps | \-  | \-  | 0   |
| 630 | 0x276 | sarx | \-  | \-  | 0   |
| 631 | 0x277 | shlx | \-  | \-  | 0   |
| 632 | 0x278 | shrx | \-  | \-  | 0   |
| 633 | 0x279 | mulx | \-  | \-  | 0   |
| 634 | 0x27a | rorx | \-  | \-  | 0   |
| 635 | 0x27b | bextr | \-  | \-  | 0   |
| 636 | 0x27c | permw | \-  | \-  | 0   |
| 637 | 0x27d | permd | \-  | \-  | 0   |
| 638 | 0x27e | permq | \-  | \-  | 0   |
| 639 | 0x27f | inserti128 | \-  | \-  | 0   |
| 640 | 0x280 | extracti128 | \-  | \-  | 0   |
| 641 | 0x281 | pblendd | \-  | \-  | 0   |
| 642 | 0x282 | bzhi | \-  | \-  | 0   |
| 643 | 0x283 | andn | \-  | \-  | 0   |
| 644 | 0x284 | blsr | \-  | \-  | 0   |
| 645 | 0x285 | sha1msg1 | \-  | \-  | 0   |
| 646 | 0x286 | sha1msg2 | \-  | \-  | 0   |
| 647 | 0x287 | sha1nexte | \-  | \-  | 0   |
| 648 | 0x288 | sha1rnds4 | \-  | \-  | 0   |
| 649 | 0x289 | sha256msg1 | \-  | \-  | 0   |
| 650 | 0x28a | sha256msg2 | \-  | \-  | 0   |
| 651 | 0x28b | sha256rnds2 | \-  | \-  | 0   |
| 652 | 0x28c | endbr64 | \-  | \-  | 0   |
| 653 | 0x28d | endbr32 | \-  | \-  | 0   |
| 654 | 0x28e | incsspd | \-  | \-  | 0   |
| 655 | 0x28f | incsspq | \-  | \-  | 0   |
| 656 | 0x290 | rdsspd | \-  | \-  | 0   |
| 657 | 0x291 | rdsspq | \-  | \-  | 0   |
| 658 | 0x292 | bnd | \-  | \-  | 0   |
| 659 | 0x293 | rdfsbase | \-  | \-  | 0   |
| 660 | 0x294 | rdgsbase | \-  | \-  | 0   |
| 661 | 0x295 | wrfsbase | \-  | \-  | 0   |
| 662 | 0x296 | wrgsbase | \-  | \-  | 0   |

[#调试逆向](https://bbs.kanxue.com/forum-4-1-1.htm) [#软件保护](https://bbs.kanxue.com/forum-4-1-3.htm) [#VM保护](https://bbs.kanxue.com/forum-4-1-4.htm)
