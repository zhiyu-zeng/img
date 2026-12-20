---
title: 【看雪】Dhaedalida VM 还原后续
source: https://bbs.kanxue.com/thread-293956.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-21T01:51:57+08:00
trace_id: 65aba522-c165-46bd-a774-7d01d56154e2
content_hash: 575c915f1e8c26dcd53311499deca4424df9d865ac1a78d806ecf10306dc4a41
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - 模拟执行
series: null
feed_source: 看雪·加壳脱壳
ai_summary: "**TL;DR：** 每个 VM 实例必须独立提取常量与译码链，静态逆链失效处改用动态探针与 fork CFG，才能把 43+ 实例整体提升为原生 stub。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43c75244-d011-81d5-8183-cd34a760b081
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** 每个 VM 实例必须独立提取常量与译码链，静态逆链失效处改用动态探针与 fork CFG，才能把 43+ 实例整体提升为原生 stub。
> 
> - **常量不可共用：** `imm64 = imm32 | ((imm32*K)<<32)`，K 逐实例不同（`#40=0x22F6C21D` 仅属 VM#1），高半校验可作判别；slot 保存整条 8 位算子链及逆链，实例 #28 甚至出现 `mul_add(255,199)`。
> - **滚动密钥：** 10.5.4 有 26 个实例按 `f(opcode,key)` 译码，key 寄存器为 `r14/r12/r15`，故 `inv_ok=false`、改按算子顺序求值；handler 取操作数也推进会 key，用 Unicorn 探针实测；分支目标由 114 个 resync handler 的 `((vpc+disp)-entry_rva)*mul+add` 重算。
> - **寄存器映射：** 换 GPR 值与 rsp 跑三遍差分，即可判定槽是 `reg^key`、`rsp^key` 还是常量，无需硬编码地址。
> - **原生 call 写回：** 返回后须写回 rcx/rdx/r8-r11 与被调者 flags；`seto al` 编码 `0F 90 C0`，误用 `cmovo` `0F 40 C0` 会恒丢 OF。
> - **fork 与特例：** VM#11 的 `int3` 实为 CFG 缺边，在 call 点 fork 0/1 后 503 状态/505 边全覆盖；VM-X 校验是滚动哈希，用 5 字节 stub 清 rax 走成功路而非重建哈希；VM#1、VM8 单独生成。

说是Dhaedalida VM还原，倒不如说是XxperSnap VM 还原后续，写这篇文章的起因不在技术本身。工程里的 `AGENTS.md` 夹带了一段不合规表述，让人看了很不舒服。Dhaedalida或许也是被它连累的吧。

上一篇(https://bbs.kanxue.com/thread-293914.htm)已经写过 VM#1 的解释器寄存器、30 组译码公式、slot/imm 变形、第一条指令还原和五条指令的完整验证。那篇只盯着一个实例。后来把多个版本的全部实例跑完，碰到的东西比单个 VM#1 多很多。这里只写那篇没有的后续部分。

下面不重复 30 组公式表，也不重复第一条指令的逐字节推导。要看那些，请看原帖。这里说的是：为什么 43 个实例不能用一套常量，10.5.4 的滚动密钥怎么解，VM 上下文槽怎么和物理寄存器对上，原生 `call` 返回后哪些状态必须写回，VM#11 为什么会走到 `int3` ，VM-X 的完整性校验到底在算什么，以及最后怎样把整棵 CFG 编成原生 stub。

* * *

## 1\. 43 个实例不是 43 套 VM，但也不能共用一套常量

先把范围放平。

10.5.8 里有 43 个标准实例。按入口布局分成两种：

| 变种  | 实例数 | 入口特征 |
| --- | --- | --- |
| A 紧凑型 | 34  | `table_off = table_rva - entry_rva` ，落在 `0x240` – `0x268` ，直接取 opcode 译码 |
| B PEB 解析型 | 9   | 入口先解析 `KERNEL32.DLL` 的 `VirtualAlloc` / `VirtualProtect` / `VirtualFree` |

两种入口用的是同一套栈机语义： `PUSH_VMREG` 、 `SET_VMREG` 、 `PUSH_IMM8/32/64` 、 `BINOP` 、 `STORE` 、 `LOAD` 、 `CALL` 、 `CTX_SAVE` 、 `CTX_RESTORE` 、 `VPC_SET` 、 `GUARD` 。没有发现第二套指令集。

真正不能共用的是每实例的常量和链条。看雪那篇里的 `K = 0x22F6C21D` 只属于 VM#1。别的实例有各自的 `K` ：

```bash
#00  K = 0x77059B81
#02  K = 0x42ADE02D
#30  K = 0x0C796EE1
#40  K = 0x22F6C21D   ← 上一篇(https://bbs.kanxue.com/thread-293914.htm)里的 VM#1
#41  K = 0x566B5447
#42  K = 0x01BE9F6F
```

立即数还原时会重新算高半校验：

```
imm64 = imm32 | ((imm32 * K) << 32)
```

把 VM#1 的 `K` 拿去解别的实例， `(imm64 >> 32)` 和 `(imm32 * K) & 0xFFFFFFFF` 立刻对不上。这就是最便宜的判别方法。

槽号也不能只写一个仿射公式。上一篇(https://bbs.kanxue.com/thread-293914.htm)里的 `slot = ((b ^ 0xD5) + 0xDF) ^ 0x6B` 是 VM#1 的链。别的 handler 可能是 `dec; sub 0xDF; sub 0x2A; xor 0x78; add 0x39; inc; dec; sub 0x3F` ，实例 #28 甚至出现 `mul_add(255,199)` 。所以程序里保存的是整条 8 位算子链和它的逆链，而不是一个常量表达式。

一般化以后，15 分钟之内能说清的东西变成了工程问题：每个实例的入口、表基址、slot 链、imm 常量、opcode 译码链、handler 表、CFG 都要独立提取。下面只说其中最难啃的几块。

* * *

## 2\. 10.5.4 的滚动密钥：opcode 不再单独决定 handler

10.5.4 有 44 个实例，其中 26 个的译码结果不是 `f(opcode)` ，而是 `f(opcode, key)` 。这个 `key` 是一个 64 位寄存器，实例不同用的寄存器也不同：

| key 寄存器 | 出现的 site 数 |
| --- | --- |
| `r14` | 456 |
| `r12` | 365 |
| `r15` | 173 |

译码尾不是一条静态逆链就能反解。它长这样：

```
movzx eax, word ptr [rsi]      ; opcode
lea   rsi, [rsi+2]
...                            ; 若干 16 位算子
rol   r14, 17h                 ; key = rol64(key, 0x17)
xor   r14, 0F88A5A9h           ; key ^= 0x0F88A5A9
xor   ax, r14w                 ; opcode 低 16 位混入 key
...                            ; 后面还有 xor/add/sub/rol
lea   rdx, [rbx+rax*8+disp]
jmp   rdx                      ; handler = table + idx*8
```

关键点在 `xor ax, r14w` 。同一个 opcode，在不同 key 下会落到不同 handler。再按原帖那种“从 idx 逆回 opcode”的方式做，前提就没了。程序里改成顺序求值：把每个 site 的算子链按执行顺序保存，译码时把 key 一起带进去，同时算出 `idx` 和 `key_out` 。

反汇编识别这块的代码在 `vm_lift.cpp` 里。 `parse_decode_site` 先找 `xor ax, KEYw` 来判定这是 rolling site，再把写 key 的指令和写 ax 的指令分别记成算子：

```cpp
// Rolling-key variant: detect the key register from `xor ax, KEYw`.
int keyIdx = -1;
for (const auto& ins : res.insns) {
    if (mn == "jmp") break;
    if (mn == "xor" && x.op_count == 2 &&
        x.operands[0].type == X86_OP_REG &&
        x.operands[0].reg == X86_REG_AX &&
        x.operands[1].type == X86_OP_REG) {
        int ki = gpr_index(x.operands[1].reg);
        if (ki >= 0 && ki != 0) {
            keyIdx = ki;
            break;
        }
    }
}

if (keyIdx >= 0 && x.op_count >= 1 &&
    x.operands[0].type == X86_OP_REG &&
    gpr_index(x.operands[0].reg) == keyIdx) {
    if (mn == "rol") { o.kind = "key_rol"; o.imm &= 63; ops.push_back(o); }
    else if (mn == "xor") { o.kind = "key_xor"; ops.push_back(o); }
    else if (mn == "add") { o.kind = "key_add"; ops.push_back(o); }
    else if (mn == "sub") { o.kind = "key_sub"; ops.push_back(o); }
}
if (mn == "xor" && x.operands[0].reg == X86_REG_AX &&
    x.operands[1].type == X86_OP_REG &&
    gpr_index(x.operands[1].reg) == keyIdx) {
    o.kind = "ax_xor_key";
    ops.push_back(o);
}

out.uses_key = (keyIdx >= 0);
out.inv_ok   = out.uses_key ? false : inverse_ops(out.ops, out.inv);
```

`out.inv_ok = false` 是有意的：rolling site 没有静态逆链，硬造一条逆链只会把后面带偏。

译码函数也不需要知道具体实例，按保存下来的算子顺序跑一遍就行：

```cpp
VmDecodeResult vm_decode_site(const VmDecodeSite& site, uint16_t opcode,
                              uint64_t key_in) {
    uint16_t v = opcode;
    uint64_t key = key_in;
    for (const auto& op : site.ops) {
        const std::string& kind = op.kind;
        if (kind == "key_rol") {
            unsigned n = static_cast<unsigned>(op.imm & 63);
            if (n) key = (key << n) | (key >> (64 - n));
        } else if (kind == "key_xor") {
            key ^= op.imm;
        } else if (kind == "key_add") {
            key += op.imm;
        } else if (kind == "key_sub") {
            key -= op.imm;
        } else if (kind == "ax_xor_key") {
            v = static_cast<uint16_t>(v ^ static_cast<uint16_t>(key));
        } else if (kind == "xor") {
            v ^= op.k;
        } else if (kind == "add") {
            v = static_cast<uint16_t>(v + op.k);
        } else if (kind == "sub") {
            v = static_cast<uint16_t>(v - op.k);
        } else if (kind == "rol") {
            unsigned n = op.k & 15;
            if (n) v = static_cast<uint16_t>((v << n) | (v >> (16 - n)));
        }
        // 其余 inc/dec/neg/ror/imul 同样按原位执行。
    }
    return {v, key};
}
```

### 2.1 handler 体取操作数也会推进 key

更麻烦的是，handler 取内联操作数时也改 key。byte、dword、qword 的推进方式不一样。比如 byte 取数里能看到：

```
xor   al, r14b
xor   r14, rax
rol   r14, 13h
```

qword 取数只看到 `rol r14, 0Ah` ，dword 取数又变成 `rol r14, 3Dh` 。

我没有去逐个 handler 静态猜这些旋转量。猜错一位，整条链就废了。做法是用 Unicorn 真跑：进 handler 前把 key 设成已知值，跑到下一个 decode site 时把 key 读回来。C++ 里只多两个动作：

```cpp
if (keyReg >= 0) out.keyOut = rd_reg(uc_, kRegIds[keyReg]);

uint64_t keyOut = 0;
...
env_.set_probe_key(inst_.key_reg, key);
inf.op   = env_.classify(inst_, h, v);
ProbeOut A = env_.probe(inst_, h, v, {}, {0, 0, 0, 0}, true);
inf.stop  = A.stop;
inf.site  = (A.stop == "site") ? static_cast<uint32_t>(A.addr) : 0;
inf.rsi_d = A.rsi_d;
inf.keyOut = A.keyOut;
```

这个办法不看 handler 里塞了多少垃圾指令。只要它能从当前 site 跑到下一个 site，key 的演化结果就是真实执行出来的。

### 2.2 分支目标靠 resync handler 重同步 key

普通顺序流可以一路带着 `key_out` 走。分支不行。跳转目标可能从别的路径进来，继续沿用当前 key 一定错。

10.5.4 里找到了 114 个 resync handler，形态基本一致：

```
lea   rax, [rsi+disp32]        ; 48 8D 86 disp32
sub   rax, rbx                 ; rbx = 解释器代码基址
imul  r14, rax, mul
add   r14, add
...                            ; 中间可以夹垃圾指令
movzx eax, word ptr [rsi]      ; 目标 decode site
```

于是目标 site 的 key 是 VPC 的纯函数：

```
key = ((vpc + disp) - entry_rva) * mul + add    (mod 2^64)
```

检测代码只认这四件事： `48 8D 86` 、 `sub rax,rbx` 、 `imul KEY,rax,imm` 、 `add KEY,imm` ，然后必须有 `movzx eax,word [rsi]` 。中间出现第二次写 KEY，就放弃这个候选。

```cpp
if (d[i] != 0x48 || d[i + 1] != 0x8D || d[i + 2] != 0x86) continue;
...
if (mn == "sub" && x.operands[0].reg == X86_REG_RAX &&
    x.operands[1].reg == X86_REG_RBX) {
    sawSub = true;
}
if (mn == "imul" && sawSub && x.operands[1].reg == X86_REG_RAX &&
    x.operands[2].type == X86_OP_IMM) {
    keyIdx = dstIdx;
    mul = static_cast<uint64_t>(static_cast<int32_t>(x.operands[2].imm));
    sawImul = true;
}
if (mn == "add" && sawImul && dstIdx == keyIdx &&
    x.operands[1].type == X86_OP_IMM) {
    addc = static_cast<uint64_t>(static_cast<int32_t>(x.operands[1].imm));
    sawAdd = true;
}
if (sawImul && dstIdx == keyIdx) { bad = true; break; }
if (mn == "movzx" && sawSub && sawImul && sawAdd) site = rva;
```

CFG 探索时，工作项和 memo 都从 `(handler, vpc)` 扩成 `(handler, vpc, key)` 。到 `VPC_SET` 时：

```cpp
if (ds->uses_key) {
    uint64_t keyS = 0;
    if (ds->is_resync_site) {
        int64_t x = static_cast<int64_t>(tv) + ds->resync_disp -
                    static_cast<int64_t>(inst_.setup.entry_rva);
        keyS = static_cast<uint64_t>(x) * ds->resync_mul + ds->resync_add;
    } else {
        keyS = inf.keyOut;
    }
    VmDecodeResult r = vm_decode_site(*ds, opc, keyS);
    idx = r.idx;
    keyH = r.key;
} else {
    idx = vm_apply_ops(ds->ops, opc);
}
```

10.5.4 的数值核对也能手算：

```
k2 = rol(0x1d7ff160, 0x17) ^ 0xf88a5a9 = 0xebff8bf88a5a9
k3 = rol((k2 & ~0xff) | 0x23, 0x13)     = 0xffc5fc4529180075
idx 0x114 -> handler 0xde1ec8
```

动态 trace 落点也是 `0xde1ec8` 。10.5.4 的 44 个实例全部提升，rejected 为 0。

* * *

## 3\. 三次对照运行，把 vmreg 槽和物理寄存器对上

VM 序言把 16 个易失寄存器逐个 `XOR imm64` 后写进影子槽：

```
mov  rax, rdi
xor  rax, [rip+disp32]        ; rdi XOR key
mov  [rsp+238h], rax          ; 影子槽
```

恢复时再逆一次。静态看只能知道某个槽里放了“寄存器 XOR 常量”，不知道它对应 `rax` 还是 `r9` ，也不知道 XOR 的常量是多少。

这个不用猜。跑三遍就行：

1.  第一遍给 GPR 一组值 `V1` ， `rsp = R1` ；
2.  第二遍给 GPR 另一组值 `V2` ， `rsp = R1` ；
3.  第三遍继续用 `V2` ， `rsp = R2` ；
4.  对 `[rdi+off]` 的每个 qword 比三次结果。

判断式子很简单：

```
ctx2[off] ^ ctx1[off] == V2[reg] ^ V1[reg]   → 这个槽是 reg ^ key
ctx3[off] ^ ctx2[off] == R2 ^ R1             → 这个槽是入口 rsp ^ key
都不命中                                      → 常量槽
```

key 由第一遍的值反推： `key = ctx1[off] ^ V1[reg]` 。

C++ 代码就是按这三条式子写的：

```cpp
uint64_t rsp1 = SCRATCH + 0x8000;
uint64_t rsp2 = SCRATCH + 0xA000;
auto v1 = vals(0);
auto v2 = vals(0x12345678);

RunOut r0, r1, r2;
run(v1, rsp1, r0);
run(v2, rsp1, r1);
run(v2, rsp2, r2);

for (int off = 0; off < 0x100; off += 8) {
    uint64_t a = 0, b = 0, c = 0;
    std::memcpy(&a, r0.ctx.data() + off, 8);
    std::memcpy(&b, r1.ctx.data() + off, 8);
    std::memcpy(&c, r2.ctx.data() + off, 8);

    uint64_t d = b ^ a;
    bool matched = false;
    for (const auto& r : names) {
        if ((v2.at(r) ^ v1.at(r)) == d) {
            mapping[off] = MapEntry{r, a ^ v1.at(r)};
            matched = true;
            break;
        }
    }
    if (matched) continue;

    uint64_t dsp = c ^ b;
    if (dsp == (rsp2 ^ rsp1)) {
        mapping[off] = MapEntry{"rsp", a ^ rsp1};
        continue;
    }
    mapping[off] = MapEntry{"CONST", a};
}
```

这里没有 handler 地址硬编码。换一个实例，只要能跑到 setup 点，就能重新求一遍映射。实例 #36 的 flags 槽就是这么找出来的：初值满足 `key ^ 0x200` ，也就是初始 EFLAGS 的 IF 位，且所有写这个槽的 handler 用同一个 key。最后得到 `flagsSlot_ = 0xb8` 、 `flagsKey_ = 0x859d9d36b366246e` 。

* * *

## 4\. 原生 call 返回以后，事情还没完

原帖里把 VM 中的原生调用当成一种 handler 样式。真正做通用提升时，这里坑最多。

原 VM 的 native-call handler 在调用前会恢复完整寄存器文件和标志，调用后再把被调用者留下的状态写回 VM 上下文。返回值也不是直接拿 `rax` ，每个 handler 有自己的 `C1/C2/key` ：

```
rax = bswap64(rax - C1) + C2
flags16 = (seto al; lahf; movzx eax, ax) XOR key
```

这个标志捕获里有一个特别小、特别要命的字节。

错的实现：

```
0F 40 C0    cmovo eax, eax
```

对的实现：

```
0F 90 C0    seto al
```

两个都是 `0F ?? C0` ，只差第二个字节。 `cmovo eax,eax` 不改变 `al` ，后面 `lahf` 抓到的 OF 恒为 0。C++ 里现在固定发射三个字节：

```cpp
void seto_al() {
    put(0x0F);
    put(0x90);
    put(0xC0);
}
void lahf() { put(0x9F); }
```

`CfgStubCompiler::emitCall` 还要处理第二类状态：被调用者破坏的 `rcx/rdx/r8/r9/r10/r11` 和 EFLAGS 必须写回，否则后面的 bytecode 读到的是调用前的值。

现在调用前后是这样处理的：

```cpp
const int kCallScratch = copyArgs ? 0x140 : 0x40;

// 把虚拟化函数的出栈参数区拷进 scratch 帧。
for (int i = 0; i < 20; ++i) {
    a_.mov_rm(RAX, RCX, 0x20 + i * 8);
    a_.mov_mr(RSP, -kCallScratch + 0x20 + i * 8, RAX);
}

restoreHostRegs();
a_.sub_ri(RSP, kCallScratch);
a_.call_m_rsp(targetOff_ + kCallScratch);

// 返回值和 flags 先放进 scratch。
a_.mov_mr(RSP, kCallScratch + tmpOff_ + 0x10, RAX);
if (flagsSlot_ >= 0) {
    a_.seto_al();
    a_.lahf();
    a_.movzx_from_w(RAX, RAX, 16);
    a_.mov_mr(RSP, kCallScratch + tmpOff_ + 0x18, RAX);
}
a_.add_ri(RSP, kCallScratch);

// flags 写回 flags 槽。
if (flagsSlot_ >= 0) {
    a_.mov_rq(RAX, flagsKey_);
    a_.mov_mr(RSP, tmpOff_, RAX);
    a_.mov_rm(RAX, RSP, tmpOff_ + 0x18);
    a_.xor_rm(RAX, RSP, tmpOff_);
    a_.mov_mr(RSP, vmregOff_ + flagsSlot_, RAX);
}

// 其余 GPR 按各自 XOR key 写回 vmreg 槽。
for (int i = 0; i < 16; ++i) {
    std::string name = kRegNames[i];
    if (name == "rax" || name == "rsp") continue;
    auto rit = slot_of_.find(name);
    if (rit == slot_of_.end()) continue;
    int s = vmregOff_ + rit->second;
    uint64_t key = mapping_.at(rit->second).key;
    if (key) {
        a_.mov_rq(RAX, key);
        a_.xor_rr(i, RAX);
    }
    a_.mov_mr(RSP, s, i);
}
a_.mov_rm(VSP, RSP, spOff_);
```

这段逻辑的差分证据：

```
实例 #36，call #43 的 flags 槽：
捕获值  0x2d0
期望值  0x600
漏写回时从 call #44 起偏离，调用目标变成 free / 0x1407ac1e0

补齐写回后：
101 次调用序列与原版一致
返回值 rax = 0x7f0e746c
```

call #43 之后 flags 槽写错，后续 bytecode 再读 vmreg 时拿到的是旧值，控制流从 call #44 起偏离。stub 是否还原正确，看的是寄存器和内存结果。

还有一个栈帧坑也要记一笔。默认 stub 布局里，save area、target、sp、tmp 槽在 `0x400..0x4e0` 。如果原函数局部变量区 `[entry_rsp-frameDelta, entry_rsp)` 没让开，MFC 写 `[rdi+0x160]` 就可能落到 VSP 槽 `0x488` ，把 target 和 sp 清零。现在的处理是：

```cpp
frameSize_ = 0x608 + frameDelta;   // 再按 16 字节对齐
```

这个补丁没有漂亮的公式可推，来自一次运行时对比：target 槽突然变成 0，回查写指令才发现是局部变量越过了 stub 的簿记区。

* * *

## 5\. VM#11 的 int3：不是随机崩，是 CFG 少了一条边

VM#11 真实崩溃点在 VPC_SET 分发链末尾：

```
cmp  rax, rdx
je   short ok
int3
ok:
...
```

现场值：

```toml
rax = 0x140e665b5     ; 目标 VPC
rdx = 0x140e66ce8     ; 该 site 已收集目标中的最大值
```

site `0xe64d60` 收集到 7 个目标，不含 `0xe665b5` 。原因是按调用序号喂固定返回值，组合空间没覆盖到真实路径。

真实路径上第 4 次调用是 `0x14018f390` ，也就是 `GetModuleHandleW(NULL)` 。它拿到镜像基址后扫 `.hpx` / `.dha` 节，再检查 10 个镜像内代码指针，全部满足时返回 1。这个 1 让 VPC_SET 跳到 `0xe665b5` 。

对照结果：

```toml
ret=0：349 行 trace，7 次调用
ret=1：482 行 trace，9 次调用
ret=1 独有、未收集到的状态：133 个（0xe665b5..0xe66899）
```

只收集到 349 个状态时，ret=1 在 stub+0x480e 命中 `int3` 。用 fork 方式补齐后是 503 状态 / 505 边，ret=1 路径 482/482 状态全部覆盖，没有 trap。

fork 的做法是在每个原生 `call` 前保存整机状态，然后分别喂 0 和 1 继续跑。用 C++ 写出来就是这个结构：

```cpp
struct ForkPoint {
    uc_context* ctx = nullptr;
    std::map<uint64_t, std::vector<uint8_t>> pages;
};

ForkPoint snapshot(uc_engine* uc,
                   const std::vector<uint64_t>& writtenPages) {
    ForkPoint s;
    uc_context_alloc(uc, &s.ctx);
    uc_context_save(uc, s.ctx);
    for (uint64_t p : writtenPages) {
        std::vector<uint8_t> b(0x1000);
        uc_mem_read(uc, p, b.data(), b.size());
        s.pages[p] = std::move(b);
    }
    return s;
}

void restore(uc_engine* uc, const ForkPoint& s) {
    uc_context_restore(uc, s.ctx);
    for (const auto& kv : s.pages)
        uc_mem_write(uc, kv.first, kv.second.data(), kv.second.size());
}

void fork_at_call(uc_engine* uc, const ForkPoint& snap,
                  uint64_t nextRip, const std::vector<uint64_t>& pages) {
    for (uint64_t ret : {0ull, 1ull}) {
        restore(uc, snap);
        uc_reg_write(uc, UC_X86_REG_RAX, &ret);
        uc_reg_write(uc, UC_X86_REG_RIP, &nextRip);
        uc_emu_start(uc, nextRip, 0, 0, 0);

        uint64_t vpc = read_vpc(uc);
        uint32_t site = current_site(uc);
        auto key = make_hash(vmctx_bytes(uc, 0x300), stack_top(uc, 32));
        work.push({vpc, site, key});
    }
}
```

访问键是 `(vpc, site, hash(VM ctx 0x300 + rbp 栈顶 32B))` 。同一个 call 点两个返回值产生相同状态序列、下一次 call 的 target 和参数也相同，就只展开一个。 `--strict` 可以关掉这个剪枝。

`#11` 实测是 17 次 fork、剪掉 10 段。 `0xe665b5` 第一次出现就是在 `0x14018f390 -> 1` 这一支。静态线性外推能得到 631 个状态，里面有 128 个在候选返回值下根本到不了；fork CFG 的 503 个状态是它的子集，但每一条边都有执行依据。

* * *

## 6\. VM-X 的自校验：滚动哈希与完整性链

原帖定位过 `could not verify its output components` 的显示函数，并在入口改成 `ret` 抑制弹窗。那是显示层。真正判断完整性的东西在 VM-X 里。

VM-X 跳板在 `0x7B3100` ：

```
1407B3100  E9 5B 7F 68 00    jmp 0x140E3B060
```

本体入口 `0xE3B060` ，帧 `0x1d0` ， `r12` 作帧基址，保存 GPR、XMM 和 flags。关键调用是 `0xE3B943` 处的 `call 0xE3BFC2` 。helper `0xE3BFC2` 算的就是一段滚动哈希。

按反汇编整理，每字节的核心循环是：

```
; ebx = 累积值，ecx = 滚动状态，rdx = 当前区间指针
movzx eax, byte ptr [rdx]
xor   al, cl
rol   ebx, 19
add   ebx, eax
rol   ecx, 8
add   rdx, 1
```

第一段用 `0xD4B98C1F` 作初始种子，跑完得到第二种子 `0x13F3B937` 。后面三段用 helper 里读出来的 `acc` / `rolling` 初值继续算。核心迭代写成 C++ 就是下面这样，区间和期望值直接按反汇编提出来：

```cpp
constexpr uint32_t rol32(uint32_t x, unsigned n) {
    n &= 31;
    return n ? ((x << n) | (x >> (32 - n))) : x;
}

uint32_t vmx_hash_bytes(const uint8_t* p, size_t n,
                        uint32_t acc, uint32_t rolling) {
    for (size_t i = 0; i < n; ++i) {
        uint8_t b = p[i];
        uint32_t mixed = static_cast<uint32_t>(b) ^ (rolling & 0xFF);
        acc = rol32(acc, 19) + mixed;
        rolling = rol32(rolling, 8);
    }
    return acc;
}

static const struct {
    uint32_t rva;
    uint32_t len;
    uint32_t expect;
} kVmxRegions[] = {
    {0x1000,   0xA122DC, 0xEA5A3D3A},
    {0xDE4100, 0x57EB6,  0xD25E18D5},
    {0xE3BFC2, 0x15966E, 0x8E5E1743},
};
```

`acc` 和 `rolling` 在 helper 里是连续更新的，不能把三个区间当成三条独立哈希。实际 helper 里还有两处细节。`.text` 里 `0x90929B` 那 8 字节是镜像基址指针，按 delta 修正后才参与哈希。另外，原版加载器会把 `0x910320..0x910331` 这 18 字节改写成壳的跳板字节，改写后三组哈希与期望值全部匹配。脱壳产物把这 18 字节恢复成 MSVC 入口桩：

```
sub  rsp, 28h
call __security_init_cookie
add  rsp, 28h
jmp  __scrt_common_main_seh
```

字节变成 `48 83 ec 28 e8 bf 0c 00 00 48 83 c4 28 e9 7a fe ff ff` 。程序能跑，但原生哈希不可能再匹配。这不是脱壳做错了，是入口被修复这件事本身改变了被校验的输入。

VM-X 后面跟着一条链：

```
VM3 CALL 0x7B3100            ; 进来时 rax=0x100
  → VM-X helper 返回 0        ; 0=完整，1=被篡改
  → VM3 调 0x7AFA70、0x7B30A0
  → VM3 退出 rax=1

篡改路径：
VM-X 返回 1
  → VM3 调 VM12 (0x7AFA70 包装，本体 0xE66ED0)
  → VM12 写全局 0xD11F6C = 1
  → VM9 (0xE605E0) 读到非 0
  → 弹出完整性提示框
```

VM3 用 `rax` 判断完整性： `rax != 0` 就当被篡改。所以这里的补丁不能只是 `ret` ，必须在返回前把 `rax` 清成 0。

现在的语义 stub 是 5 字节：

```
9c              pushfq
31 c0           xor    eax, eax
9d              popfq
c3              ret
```

只把 `rax` 清成 0，GPR 和 flags 都不动。生成代码的字节是固定的：

```cpp
static const uint8_t kVmxSemanticStub[] = {
    0x9C, 0x31, 0xC0, 0x9D, 0xC3
};
```

原跳板改成 `e9 <rel32>` 指到 `.hsnat` 里的 stub 槽位。之后 VM12 不再被调用， `0xD11F6C` 保持 0，VM9 走成功分支。

这个补丁是语义等价，不是强校验等价。也就是说，它绕过了“镜像是否被改过”的判断。要把原生哈希也做真，得按区间重新构造镜像布局，让三组哈希都回到期望值。当前重建产物做不到这件事，也没必要为此牺牲入口结构。

* * *

## 7\. 两个不进通用编译器的实例

41 个实例能由 `CfgStubCompiler` 按 CFG 生成位置无关 stub。还有两个不能按普通规则处理，一个是 VM#1，一个是 VM8。

### 7.1 VM#1：语义短，几个字节顺序很容易写反

VM#1 的跳板是：

```
14017976E  E9 7D D8 DA 00    jmp 0x140F26FF0
```

原始语义在帖子那条五条指令的 trace 里已经解过。这里只补最后生成的原生代码：

```
movabs rax, VMREG70
movabs rcx, IMM1
xor    rax, rcx
movabs rdx, PUSH2
add    rax, rdx
movabs r8,  IMM4
xor    r8, rax
mov    [rsp+8],  r8
mov    [rsp+0x10], rax
push   rax
mov    ebx, 1
jmp    epilogue                 ; 0x179790
```

对应数值：

```toml
VMREG70 = 0xD4D210C2BD59882A
IMM1    = 0xD4D210C22D59982A
PUSH2   = 0x00000000007B30D0
IMM4    = 0xDA89FAE0E93EF060
push1   = VMREG70 ^ IMM1 = 0x90001000
```

三个容易写错的地方：

1.  写回是 `xor r8, rax` ，编码 `49 31 C0` 。写成 `xor rax, r8` 语义就反了；
2.  epilogue 第一条是 `pop rax` ，进 epilogue 前必须 `push rax` ；
3.  返回值经 `ebx` 传，epilogue 最后有 `mov eax,ebx` ，所以这里写 `mov ebx,1` ，不能写 `mov eax,1` 。

C++ 生成器把这几条直接拼成字节：

```cpp
push64(0xB8, c[0]);                              // movabs rax, C0
push64(0xB9, c[1]);                              // movabs rcx, C1
code.insert(code.end(), {0x48, 0x31, 0xC8});     // xor rax, rcx
push64(0xBA, c[2]);                              // movabs rdx, C2
code.insert(code.end(), {0x48, 0x01, 0xD0});     // add rax, rdx
code.insert(code.end(), {0x49, 0xB8});           // movabs r8, C3
...
code.insert(code.end(), {0x49, 0x31, 0xC0});     // xor r8, rax
code.insert(code.end(), {0x4C, 0x89, 0x44, 0x24, 0x08});
code.insert(code.end(), {0x48, 0x89, 0x44, 0x24, 0x10});
code.push_back(0x50);                            // push rax
code.insert(code.end(), {0xBB, 0x01, 0x00, 0x00, 0x00});
size_t joff = code.size();
code.insert(code.end(), {0xE9, 0, 0, 0, 0});
int32_t rel = static_cast<int32_t>(
    epilogueRva - (stubRva + static_cast<uint32_t>(joff) + 5));
std::memcpy(code.data() + joff + 1, &rel, 4);
```

### 7.2 VM8：空串返回值的两次 MFC 调用

VM8 跳板是：

```
1407AD4D0  E9 7B B3 73 00    jmp 0x140EE8850
```

实测语义只有两次 MFC 调用。调用方给的参数是 `rcx = &global_obj` 、 `rdx = 输出槽` 。字节码走的是：

```
ord#942(temp=[rsp], rdx=rcx+0x18, r8=1)
ord#296(rcx=输出槽)
```

生成的 52 字节 stub：

```css
sub    rsp, 38h
mov    [rsp+20h], rdx
lea    rax, [rcx+18h]
mov    rcx, rsp
mov    rdx, rax
mov    r8d, 1
call   qword ptr [IAT_MFC942]      ; 0xA1BAF8
mov    rcx, [rsp+20h]
call   qword ptr [IAT_MFC296]      ; 0xA1C680
mov    rax, [rsp+20h]
add    rsp, 38h
ret
```

VM8 的返回值就是空串。这一点由 `ord#296` 的默认构造语义决定，跟调用方拿它做什么无关。

两次调用必须按原顺序发；只做一次 `ord#942` 会少掉 `ord#296` 的默认构造，返回值也不对。现在的语义是 `rax = out` 。stub 里的 `call [rip+disp32]` 依赖 IAT 固定 RVA，所以不能当作纯位置无关代码搬来搬去；换区段时要重新生成相对地址。

* * *

## 8\. 最后接到 C++ 引擎：四版本结果

上面这些算法最后都进了 `Dhaedalida_UnpackTools` 的 C++ 提升器。流程是：

```
vm_extract_instances
  → synth_first_decode
  → map_prologue
  → CfgExplorer
  → CfgStubCompiler
  → run_original / run_stub 差分验证
```

`CfgExplorer` 的 memo 带 `(handler, vpc, key)` ，rolling-key 和静态链共用同一套骨架。 `CfgStubCompiler` 每个 CFG 状态发一个基本块， `VPC_SET` 发比较链跳到对应后继， `NATIVE_CALL` 按上面第 4 节写回寄存器和 flags。差分验证不是看反汇编像不像，而是在同一入口状态下比较原解释器和 stub 的调用目标、参数、寄存器和内存结果。

四版本实测：

| 版本  | 实例数 | 提升  | rejected | OEP | 说明  |
| --- | --- | --- | --- | --- | --- |
| 10.5.4 | 44  | 44  | 0   | `0x909810` | 26 个 rolling-key；resync 公式生效 |
| 10.5.5 | 45  | 45  | 0   | `0x909900` | 无 rolling-key |
| 10.5.7 | 43  | 43  | 0   | `0x90ed90` | 无 rolling-key |
| 10.5.8 | 43  | 43  | 0   | `0x910320` | VM#1 / VM8 / VM-X 三个特例都已覆盖 |

10.5.8 重建后的零壳产物只新增一个 `.hsnat` ，44 个 stub 全在里面。入口跳板放在 `.hsnat` ，不是在原 `.text` ，原因是 VM 序言会把入口点是否落在原 `.text` 算成反篡改标志并异或进返回值；EP 放回原 `.text` 会改变这个标志。

VM-X 之后不再触发完整性弹窗，截图和录屏路径都能正常走完。这些结果靠的不是把 VM 区整段跳过，而是把每个实例的语义落到原生代码，再把那几个确实不能通用处理的特例单独处理掉。

* * *

## 9\. 还留着的问题

1.  VM-X 的 5 字节 stub 是把结果改成“完整”，不是让原生哈希重新匹配。强语义校验现在没有做。
2.  VM8 stub 依赖 mfc140u.dll 的 `ord#942` / `ord#296` 。换 MFC 版本要重新确认 IAT 槽。
3.  10.5.4 的 resync 识别依赖那组固定指令形态。新壳版本如果换一种重同步写法，要扩 `find_resync_handlers` 。
4.  10.5.8 的 VM#1 内联 stub 和 VM8 stub 是位置相关代码，迁移区段必须重新生成，不能靠复制字节。
5.  差分验证目前覆盖启动、截图、录屏和 VM-X 完整性路径。内存副作用和异常路径还没有做整机级别的全量差分。

竹杖芒鞋轻胜马，谁怕？一蓑烟雨任平生。
