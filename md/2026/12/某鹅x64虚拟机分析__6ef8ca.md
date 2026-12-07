---
title: 某鹅x64虚拟机分析
source: https://fjqisba.github.io/2026/12/01/2026/%E6%9F%90%E9%B9%85x64%E8%99%9A%E6%8B%9F%E6%9C%BA%E5%88%86%E6%9E%90/
source_host: fjqisba.github.io
clip_date: 2026-12-07T22:16:55+08:00
trace_id: ef015bf6-5b2c-41a2-b4a8-d5a4d3d392c0
content_hash: 8219183f5d9f090b3c02b7598f7baab5b6d10a7de4ba2f1e72cb17fb8427d0ab
status: synced
tags: []
series: null
feed_source: fjqisba·Android/Hook
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42f75244-d011-817b-a2dd-d61f070d959a
ioc: null
---

## 虚拟机结构

原函数入口改成了 `JMP` ，跳进vm区段，原来的代码基本都填成了 `INT3` 。

有两类函数：

| 类型  | 代码结构 | 还原方法 |
| --- | --- | --- |
| 完整虚拟机 | 保存寄存器现场，通过字节码控制handler执行 | 合成handler效果，恢复原生指令 |
| 控制流虚拟化 | 原生代码中穿插恒值计算和间接跳转 | 直接修补TVM里面的跳板 |

这里控制流虚拟化就不谈了。

完整虚拟机会先把原程序的寄存器保存到上下文内存，后面的handler通过读写这些槽位实现指令。比如这个样本的部分布局如下， `C` 表示上下文地址：

```
C+0x00  当前原生指令地址
C+0x08  RAX
C+0x10  RBX
C+0x18  RCX
C+0x20  RDX
C+0x28  RSP
...
C+0x88  flags保存槽
TEXT
```

### VM进出时的寄存器位置

退出执行原生指令时，包装器会将这些值恢复到同名的物理寄存器。这个样本的恢复区基址 `S=C+8` ，所以同一个值的偏移会变成：

| 客体值 | VM内部访问 | 退出恢复时访问 |
| --- | --- | --- |
| RAX | `[C+0x08]` | `[S+0x00]` |
| RBX | `[C+0x10]` | `[S+0x08]` |
| RSP | `[C+0x28]` | `[S+0x20]` |
| flags | `[C+0x88]` | `[S+0x80]` |

基址向后移动了8字节，所以同一个保存值的相对偏移会少8。退出时先拆除VM帧，再由包装器恢复完整客体现场；包装器最后恢复RSP，紧接着执行的才是原生指令，例如：

```
; R10指向恢复区S，其余寄存器已恢复
push    qword ptr [r10+80h]
popfq
push    qword ptr [r10+20h]
mov     r10,[r10+50h]
mov     rsp,[rsp]
; 下一条为原生负载
call    original_function
ASM
```

负载执行后，重入代码会保存执行后的寄存器值，再传入上下文指针和VIP。新保存帧的绝对地址可能变化，槽位含义继续沿用。R10、R11也可能交换上下文指针与VIP的角色，因此重入识别会从CALL前的栈参数取得VIP，再核对哪个寄存器携带了它。

## PCode与DAG还原

可以使用Ghidra的SLEIGH指令语义规范，将机器指令提升成PCode。PCode会把指令拆成整数运算、比较、LOAD和STORE等操作，再通过符号执行得到表达式。

比如RAX初始值未知，执行 `add rax,rdx` 后，可以表示成：

```
RAX_out = RAX_in + RDX_in
TEXT
```

将这些表达式保存成有向无环图（DAG），就能让后续指令直接引用前面的结果。构造节点时执行常量折叠、恒等式化简和相同表达式去重，handler之间的临时计算就可以逐步合并。

常用的化简法则如下，所有操作按相同位宽计算， `~0` 表示该位宽的全1：

```
A + 0                 → A
A - A                 → 0
A ^ A                 → 0
A & ~0                → A
~~A                   → A

A & (A | B)           → A
A | (A & B)           → A
~(~A | ~B)            → A & B
~(~A & ~B)            → A | B

(A & B) + (A | B)     → A + B
(A + B) - (A | B)     → A & B
(A ^ B) + (A & B)     → A | B
A - (A & B)           → A & ~B
(A | B) - A           → B & ~A
TEXT
```

### Handler CFG生成

1、handler一进入，需要另外开启一套符号状态(寄存器、内存全清空)，按下面的过程，来判断是否达到了下一个handler：

```
执行当前指令
  ├─ 普通指令：继续取指
  ├─ JMP目标可求成常量：转到目标，继续当前handler
  ├─ JMP目标仍为符号值：保存出口表达式，结束当前handler模板
  └─ RET：记录返回，结束当前路径
TEXT
```

事实上跟了1到2次 `jmp reg` 跳转，handler往往就结束了，即下一次jmp无法求值。

这个时候再把实际上下文和VIP代入出口表达式，根据handler对字节码游标的处理，计算VIP的偏差，得到 `(下一VIP, 下一RIP)` 后，建立起handler CFG的后继节点。

2、条件跳转主要围绕CF、PF、ZF、SF、OF这五个标志展开，例如：

```
JE = ZF
JA = !CF && !ZF
JL = SF != OF
JG = !ZF && (SF == OF)
TEXT
```

handler可能把这些条件转换成掩码、减法和下一VIP的地址计算。代入五个flags的32种组合，就可以核对派发公式对应哪一种Jcc，并取出跳转和落空目标。

虚拟机遇到CALL或特殊指令时，会恢复真实寄存器、执行一条原生指令，再重新进入VM。这类指令可以从恢复现场的边界提取，作为单独的原生节点保留。

### Handler CFG与Native CFG的映射

下面截取连续五条原生指令对应的24个handler。节点标成 `VIP / RIP` ，不同底色区分原生PC组，虚线表示整组效果合成后的映射：

```
Native CFG片段Handler CFG5个handler的完整效果3个handler的完整效果4个handler的完整效果7个handler的完整效果5个handler的完整效果0x1800afa40: mov [rsp+8],rbx0x1800afa45: mov [rsp+10h],rsi0x1800afa4a: mov [rsp+18h],rdi0x1800afa4f: push rbp0x1800afa50: push r12VIP 0x1802149cc
VM_SET_NATIVE_PC 0x1800afa400x1802149de / 0x181562c260x1802149ea / 0x181562c260x1802149f6 / 0x181515d9a0x180214a0a / 0x18128364e0x180214a18 / 0x1814bd68aVIP 0x180214a28
VM_SET_NATIVE_PC 0x1800afa450x180214a3a / 0x181562c260x180214a46 / 0x1815e634f0x180214a5c / 0x1814c6a6eVIP 0x180214a6c
VM_SET_NATIVE_PC 0x1800afa4a0x180214a7e / 0x181562c260x180214a8a / 0x18166ec900x180214aa0 / 0x18168a6100x180214aae / 0x1814b683dVIP 0x180214abc
VM_SET_NATIVE_PC 0x1800afa4f0x180214ace / 0x181562c260x180214ada / 0x181562c260x180214ae6 / 0x18116b0b00x180214af8 / 0x18121e3f60x180214b04 / 0x1816a5f0e0x180214b12 / 0x1816994c30x180214b22 / 0x18108b210VIP 0x180214b2e
VM_SET_NATIVE_PC 0x1800afa500x180214b40 / 0x181562c260x180214b4c / 0x181562c260x180214b58 / 0x18116b0b00x180214b6a / 0x1813d1f240x180214b7a / 0x18108b210VIP 0x180214b86
VM_SET_NATIVE_PC 0x1800afa52
后续指令组
```

看完图，就理解虚拟机的设计含义了，直接编写Lift，就可以将handler进行1对1提升到汇编了。

## 参考资料

-   [Static Devirtualization of Tencent VM](https://back.engineering/blog/31/07/2026/)
