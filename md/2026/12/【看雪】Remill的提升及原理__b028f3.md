---
title: 【看雪】Remill的提升及原理
source: https://bbs.kanxue.com/thread-293878.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-14T00:29:21+08:00
trace_id: 0f9216db-fe6c-4aa8-959e-411d215b76d8
content_hash: 75b86d5b754e51aa93835efc8acd8b29989f2569cddb55fb24cfe72de8008537
status: synced
tags:
  - 看雪
  - 模拟执行
  - 虚拟机保护
series: null
feed_source: 看雪·逆向工程
ai_summary: Remill 将 x86/ARM 等机器码逐条提升为架构无关的 LLVM IR，为虚拟机保护代码的统一分析与反混淆提供入口工具，其核心是解码、语义映射、代码拼接三步。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43575244-d011-818c-a225-fca9bcd7a193
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Remill 将 x86/ARM 等机器码逐条提升为架构无关的 LLVM IR，为虚拟机保护代码的统一分析与反混淆提供入口工具，其核心是解码、语义映射、代码拼接三步。
> 
> - **三步流程：** 解码把字节解析为含 Opcode 与操作数的 Instruction 结构；语义映射用 State 结构体与 `__remill_basic_block` 变量名对齐寄存器；拼接克隆模板函数并依次填入各指令语义，产出基本块 IR。
> - **架构无关的关键：** 为每种架构定义 CPU 状态结构体（如 `X86State`），`__remill_basic_block` 中形如 `auto &EAX = state.gpr.rax.dword;` 的局部变量"指向"具体寄存器；提升端本身不理解寄存器语义，只做名称映射。
> - **语义由 C++ 定义：** 指令行为写在 `DEF_SEM(ADD,...)` 等语义函数里，借助模板元编程让同一份代码同时处理寄存器、内存、立即数等操作数类型。
> - **内存与精确性：** 提升过程调用 `__remill_read_memory_32` 等 intrinsics 显式建模内存读写，以保证语义精确。
> - **缺点与后续：** State 结构体在编译后二进制中非常冗余，需再做优化；可参考 SATURN 论文 "6.2 Code Brightening"，并借助 LLVM Pass 做常量折叠、死代码消除、MBA 化简等。

**0.介绍**

在近些年，基于虚拟机的代码保护愈来愈多，本文介绍一个将机器码提升至 [LLVM IR](https://llvm.org/docs/LangRef.html) 的抬升器，便于后续在统一 IR 层面对虚拟机保护代码进行研究与分析。 [Remill](https://github.com/lifting-bits/remill) 由 [Trail of Bits](https://github.com/lifting-bits/) 开发，是一个机器码到 LLVM IR 的二进制提升库，能够将不同架构（如 x86、ARM）的机器指令翻译为与架构无关的 LLVM IR，从而为后续的优化、分析和反混淆提供基础。本文假设你懂得LLVM以及LLVM IR

**1.原理**

## 提升三步骤概览

每条机器指令在被提升为 LLVM IR 的过程中，通常会经历解码、语义映射和代码拼接三个步骤。

1.1 解码：将字节翻译成结构化操作数

首先，Remill 的解码器读取原始机器码字节，将其解析为高层的 [Instruction 数据结构](https://github.com/lifting-bits/remill/blob/master/include/remill/Arch/Instruction.h) 。该结构清晰列出指令的操作码（Opcode）以及操作数（Operands），例如寄存器、立即数或内存地址，为后续语义映射做好准备。

为了说明，下面是一个示例的代码在Instruction 数据结构中的字符串表示：（ [源于此](https://github.com/lifting-bits/remill/blob/master/docs/LIFE_OF_AN_INSTRUCTION.md) ）

```cf
;; mov eax, 1
(X86 804b7a3 5 (BYTES b8 01 00 00 00)
  MOV_GPRv_IMMv_32
    (WRITE_OP (REG_32 EAX))
    (READ_OP  (IMM_32 0x1)))
;; push ebx
(X86 804b7a8 1 (BYTES 53)
  PUSH_GPRv_50_32
    (READ_OP (REG_32 EBX)))
;; mov ebx, dword ptr [esp + 8]
(X86 804b7a9 4 (BYTES 8b 5c 24 08)
  MOV_GPRv_MEMv_32
    (WRITE_OP (REG_32 EBX))
    (READ_OP  (DWORD_PTR (ADD (REG_32 SS_BASE)
                              (REG_32 ESP)
                              (SIGNED_IMM_32 0x8)))))
;; int 0x80
(X86 804b7ad 2 (BYTES cd 80)
  INT_IMMb
    (READ_OP (IMM_8 0x80)))
```

1.2 语义映射：在“通用语言”中定义行为

## State与语义映射

这是 Remill 设计的精髓。为了实现架构无关性，Remill 为每种支持的架构定义了一个 CPU 状态结构体（ [State](https://github.com/lifting-bits/remill/blob/master/include/remill/Arch/X86/Runtime/State.h) ），例如 X86State，用于模拟该架构下所有寄存器的状态。Remill 使用一种“通用语言”连接解码器与语义函数：\__remill_basic_block 函数中的变量名。该函数会定义一系列局部变量，这些变量“指向”State 结构体中的具体寄存器，例如：

```cpp
auto &EAX = state.gpr.rax.dword;
```

指令解码器会确保其输出的寄存器名称（如 EBX）与这些变量名精确对应。值得注意的是，Remill 的提升端本身并不理解 EBX 的语义，它只负责建立这种名称上的映射关系。每条指令的语义则由 C++ 代码定义，例如 DEF_SEM(ADD,...)，并通过模板元编程等手段，使同一份代码可以处理寄存器、内存、立即数等不同类型的操作数。

以下是一个完整的\__remill_basic_block在伪C中的表示

```cpp
// Instructions will be lifted into clones of this function.
Memory *__remill_basic_block(State &state, addr_t curr_pc, Memory *memory) {
 
  ...
 
  auto &EAX = state.gpr.rax.dword;
  auto &EBX = state.gpr.rbx.dword;
  auto &ESP = state.gpr.rsp.dword;
 
  ...
 
  auto &SS_BASE = zero;
 
  ...
 
  // Lifted code
 
  return memory;
}
```

1.3 代码拼接：生成最终的 LLVM IR

## 代码拼接生成IR

最后，Remill 的提升器会将解码后的指令与对应的语义函数定义“缝合”在一起。它以 \__remill_basic_block 函数（参考以上）为模板，克隆出一个新的函数，将每条指令的语义调用依次填入，最终生成一个代表整个基本块的 LLVM IR 函数。在此过程中，Remill 还会使用一系列内部函数（ [Intrinsics](https://github.com/lifting-bits/remill/blob/master/include/remill/Arch/Runtime/Intrinsics.h) ），例如 \__remill_read_memory_32，来显式建模内存读写操作，以保证语义的精确性。

以下是一份提升过后的LLVM IR：

```cpp
; ModuleID = 'lifted_code'
source_filename = "lifted_code"
target triple = "x86_64-unknown-windows-msvc-coff"
 
%struct.State = type { %struct.X86State }
%struct.X86State = type { %struct.ArchState, [32 x %union.VectorReg], %struct.ArithFlags, %union.anon, %struct.Segments, %struct.AddressSpace, %struct.GPR, %struct.X87Stack, %struct.MMX, %struct.FPUStatusFlags, [8 x i8], %union.FPU, %struct.SegmentCaches, %struct.K_REG }
%struct.ArchState = type { i32, i32, %union.anon }
...
 
define ptr @sub_0(ptr noalias %state, i64 %program_counter, ptr noalias %memory) {
  %RBX = getelementptr inbounds %struct.State, ptr %state, i32 0, i32 0, i32 6, i32 3, i32 0, i32 0
  %RAX = getelementptr inbounds %struct.State, ptr %state, i32 0, i32 0, i32 6, i32 1, i32 0, i32 0
  %BRANCH_TAKEN = alloca i8, align 1
  %RETURN_PC = alloca i64, align 8
  %MONITOR = alloca i64, align 8
  store i64 0, ptr %MONITOR, align 8
  %STATE = alloca ptr, align 8
  store ptr %state, ptr %STATE, align 8
  %MEMORY = alloca ptr, align 8
  store ptr %memory, ptr %MEMORY, align 8
  %NEXT_PC = alloca i64, align 8
  store i64 %program_counter, ptr %NEXT_PC, align 8
  %PC = getelementptr inbounds %struct.State, ptr %state, i32 0, i32 0, i32 6, i32 33, i32 0, i32 0
  ...
  br label %1
1:                                                ; preds = %0
  %2 = load i64, ptr %NEXT_PC, align 8
  store i64 %2, ptr %PC, align 8
  %3 = add i64 %2, 3
  store i64 %3, ptr %NEXT_PC, align 8
  ; mov rax, rbx
  %4 = load i64, ptr %RBX, align 8
  %5 = load ptr, ptr %MEMORY, align 8
  store i64 %4, ptr %RAX, align 8
  store ptr %5, ptr %MEMORY, align 8
  br label %6
...
```

**2.结语**

本文初次探究了Remill在提升LLVM IR时的原理。在往后对抗 VMProtect 等虚拟化保护时，Remill 通常扮演“入口工具”的角色。LLVM提供了各种IR层API，我们可以进一步编写Pass优化IR（如常量折叠、死代码消除、MBA 化简等）

2.1 缺点

## 状态冗余与优化方向

在这一过程中，精确的 CPU 状态建模十分关键。Remill的State结构体在编译后的二进制里非常冗余，因此我们还需要做再次的优化。可以参照 [SATURN](https://arxiv.org/abs/1909.01752) 论文的 “6.2 Code Brightening”部分（研究ing.....）

THE END

[#调试逆向](https://bbs.kanxue.com/forum-4-1-1.htm) [#VM保护](https://bbs.kanxue.com/forum-4-1-4.htm) [#问题讨论](https://bbs.kanxue.com/forum-4-1-197.htm)
