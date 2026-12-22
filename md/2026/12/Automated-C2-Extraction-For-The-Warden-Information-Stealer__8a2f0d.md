---
title: Automated C2 Extraction For The Warden Information Stealer
source: https://www.zscaler.com/blogs/security-research/automated-c2-extraction-warden-information-stealer
source_host: www.zscaler.com
clip_date: 2026-12-22T10:53:42+08:00
trace_id: 6c80a50b-f8fa-41be-a778-5a0ff27c22bf
content_hash: 34067748c17e13e08b3709e0a0a4f56c9ad334fd264b3febb1e2e83cc0ac4072
status: synced
tags: []
series: null
feed_source: ThreatLabz·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 11
  succeeded: 11
  failed_urls: []
notion_page_id: 43e75244-d011-81a0-9d50-c7357e6ebcf1
ioc:
  cves: []
  cwes: []
  hashes:
    - 4278827f081f297490d6d26d4d84cd0618ce7d7835cef867e3cee587e550f6cc
    - e38566d272c3815254dd202e625dd9b51f552803ca0cb7a7064386058678cd6f
  domains: []
  tools: []
  techniques: []
---

![Configuration icons atop an image of servers lined up like prison cells.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f7e9e71b05a4f4ea.webp)

[Home](https://www.zscaler.com/)

\>

## Introduction

Malware configuration parsers have been a critical part of the [threat intelligence](https://www.zscaler.com/zpedia/what-is-cyberthreat-intelligence) industry for many years. Malware analysts automate the extraction of important indicators of compromise (IOCs), such as command-and-control (C2) servers to support incident response teams and deliver threat intelligence faster. In recent years, many public configuration parsers have been released for different malware families, and most rely on similar approaches and techniques. [Zscaler ThreatLabz](https://threatlabz.zscaler.com/) develops its own configuration parsers and, over the years, has built an internal framework and pipeline to support this work.

This blog describes how ThreatLabz developed a working configuration parser that extracts the embedded C2 server addresses from the Warden information stealer, along with the challenges encountered during the process. The goal is to help malware analysts build configuration parsers using methods that go beyond typical pattern matching and emulation by combining these techniques with binary lifting and basic binary analysis. The blog also aims to help other analysts avoid the mistakes and pitfalls that ThreatLabz encountered.

## Key Takeaways

-   Warden is a Rust-based infostealer that has been sold on Russian-speaking underground forums since July 2026. Warden encrypts its strings, obfuscates constants and control flow, and changes its decryption constants and character set with every build.
-   Brute-forcing keys and emulating code with Unicorn are insufficient to recover Warden's obfuscated string decryption keys.
-   ThreatLabz built a working configuration parser for Warden by combining pattern matching, Unicorn emulation, and the Miasm binary analysis framework.
-   Miasm's constant propagation was able to recover the obfuscated keys after ThreatLabz modified it to track the stack pointer across function calls, follow values through memory, and account for Warden's runtime data.

## Technical Analysis

The following sections provide a brief overview of Warden's string decryption routine. Warden's internals are not covered, since it is a relatively simple infostealer. Full source code is not provided for each step, as this blog assumes that the reader is familiar with basic concepts (for example, finding the start and end addresses of a function in a Portable Executable (PE) file). The approach described below was successful for all samples that ThreatLabz detected and analyzed between late October 2026 and early December 2026. Certain parts of this approach could be further optimized, such as through Miasm constant propagation passes.

### Warden overview

Warden is an infostealer written in Rust that has been sold on Russian-speaking underground forums since July 2026. According to its author, Anthropic's Claude AI models were used to assist with its development as shown in the figure below.

![Warden’s message box when an analysis environment is detected.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1fdaad37c13d777e.png)

Figure 1: Warden’s message box when an analysis environment is detected.

Warden implements the following anti-analysis techniques:

-   **Junk strings:** Each build includes junk strings, possibly in an attempt to evade detection by security products.
-   **Junk Windows API calls:** Certain samples make unnecessary Windows API calls, possibly in an attempt to evade detection by security products.
-   **String encryption:** All strings are decrypted at runtime. The next section describes this process in more detail.
-   **Control flow obfuscation:** Warden obfuscates the control flow of certain functions (for example, the function that initiates C2 communication) by replacing branch instructions with indirect jumps.
-   **Constant obfuscation:** Constant values are replaced with basic algebraic expressions. Interestingly, not all constants are obfuscated. ThreatLabz assesses with medium confidence that this is due to a flaw in the obfuscation pass used by the developer.

These anti-analysis techniques are not advanced or novel, as ThreatLabz has documented similar techniques in previous analyses of malware families such as [Pikabot](https://www.zscaler.com/blogs/security-research/automating-pikabot-s-string-deobfuscation), [TransferLoader](https://www.zscaler.com/blogs/security-research/technical-analysis-transferloader), and [Xloader](https://www.zscaler.com/blogs/security-research/technical-analysis-xloader-versions-6-and-7-part-2).

### String encryption and automation challenges

Warden decrypts each string at runtime only when the string is needed, rather than decrypting all strings at once. The decryption process consists of three steps:

-   First, Warden builds a custom 64-character alphabet from a hardcoded seed value and an embedded character set, and uses it to decode the input string. Early samples used the same embedded character set across builds, but in newer samples the seed and the character set change from build to build.
-   Next, Warden decrypts the decoded string using XOR with a keystream that a pseudorandom number generator derives from the string's key. Each string has its own key, which is often obfuscated before being passed to the decryption routine.
-   Finally, Warden decompresses the output using a variant of the LZSS algorithm whose constants (for example, the number of match length bits) differ across builds.

These steps introduce two obstacles when automating the extraction and decryption of C2 server addresses:

-   **Per-build constants:** Warden uses different integer constants in each build, most likely to complicate automation and evade detection based on static signatures such as YARA rules. As a result, a parser must extract these constants from every sample.
-   **Obfuscated string keys:** Since Warden replaces constants with algebraic expressions, the decryption key of a string may be stored in an obfuscated form. This is not always the case, but a configuration parser must handle it.

Before proceeding, it is important to understand how Warden deobfuscates the constant values inside a function. Warden binaries contain a thread-local storage (TLS) section with a set of predefined values. Warden decrypts these values and uses them at runtime to deobfuscate constants. Typically, a single TLS value is used to deobfuscate most of the constants in a function. Alternatively, Warden uses a static variable stored in the binary's data section.

In addition, the junk strings spread across a function increase register pressure, which leads to register spilling. As described later, this becomes a critical issue, because the placement of the spilled values affects the deobfuscation of the string decryption keys. These factors further hinder automation by the fact that Rust strings are also not null-terminated and the size of an encrypted string may be unknown due to constant obfuscation.

*ANALYST NOTE: While this blog was being written, the Warden developer added an extra layer of XOR encryption to the string decryption routine. As a result, the decryption function now accepts an additional key, which is also unique to each string. The XOR-encrypted string is decrypted at a later stage, just before Warden uses it. ThreatLabz assesses that this is another attempt by the developer to hinder automated IOC extraction.*

### C2 storage type and decryption methods

Another important element is how the C2 server addresses are stored in the binary. ThreatLabz observed the following four different methods:

-   **Array of structures:** All C2 server addresses are stored in an array of structures that contain all the information required for decryption (encrypted string, size, and decryption key).
-   **Inlined decryption:** Warden uses the same decryption process as for other strings, but the decryption function is inlined. This introduces two issues. First, the compiler may have folded the decryption key, so the key cannot be extracted and passed directly to the decryption routine, which can be emulated using Unicorn. Second, register spilling makes it impossible to emulate specific parts of the inlined decryption routine in isolation. As a result, the parser must detect the folded key, reverse it, and pass it to the decryption routine when emulating it.
-   **Decryption wrapper:** This is one of the most common storage and decryption methods. Warden passes the encrypted string, its size, and its decryption key to a wrapper function that calls the decryption routine. ThreatLabz observed this storage and decryption method only in samples with a single embedded C2 server address.
-   **Dedicated C2 functions:** Each C2 server address is decrypted by a dedicated function (with control flow obfuscation) that calls the string decryption wrapper at the end.

### Control flow obfuscation

Warden obfuscates the control flow of certain functions. This is a well-known technique used by many LLVM-based obfuscators, and it is applied entirely at compile time. As a result, disassemblers and decompilers cannot follow the control flow.

Each obfuscated function has its own jump table, which stores offsets used to calculate the address of the next block. At the end of each block, Warden evaluates the block's original branch condition and uses a conditional move instruction to select one of two jump table entries (true/false cases). Although a jump table may contain more than two entries, Warden only uses two of them (the true and false targets of a conditional branch). Even for unconditional jumps, Warden obfuscates the jump table index with a fake calculation. In practice, recovering the original control flow only requires evaluating a true/false condition for each block. An example of Warden’s control flow obfuscation is shown below.

![Example of Warden’s control flow obfuscation.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/11bad3baaf26901d.png)

Figure 2: Example of Warden’s control flow obfuscation.

Although defeating this obfuscation method was not required for the C2 extraction described later, the control flow can be reconstructed by symbolically executing each block with the Miasm framework. One drawback of this approach is that blocks must be re-executed for each new state, since a block reached from different predecessors might receive different register values.

### Initial approaches and lessons learned

Since the main focus is the extraction of C2 server addresses, the rest of this blog describes how to locate and extract them. Extracting all strings from a binary requires additional steps that are beyond the scope of this blog.

The initial approach was kept as simple as possible: statically collect every 8-byte integer in the function that could be a key (by iterating over its assembly instructions) and then brute-force the encrypted string. However, this approach has a major flaw: the decryption key of a string might itself be obfuscated.

A naive workaround would be to derive new candidate keys by applying every available arithmetic operation (XOR, ADD, SUB, MUL) to pairs of the collected integers. This is not feasible because the key deobfuscation relies not only on operations between the collected integers, but also on additional constants present in the function. As a result, the number of candidates grows quickly. Every candidate must then be tested by decrypting the string and validating the output. In addition, Warden deobfuscates the string decryption keys during the function's prologue.

The next approach used code emulation with the Unicorn engine. The idea was to emulate the first basic blocks from the function's entry point until the first conditional branch and collect every 8-byte integer written along the way. These values should include the deobfuscated keys that Warden later uses to deobfuscate the string decryption keys. However, this approach was still insufficient because the issue described in the previous paragraph persisted.

In another attempt, ThreatLabz tried to identify and emulate only the required code blocks, which in theory would address all issues related to register spilling and key detection. The first step was to reconstruct the control flow with Miasm and emulate the code from the function's entry point to the block that calls the network communication function. Once that block was reached, all the required information was collected and passed to an emulation engine that executed the decryption routine. This approach also failed. Identifying the execution path was time-consuming, and when loops were encountered, Unicorn could end up in a hanging state because it had not collected the correct information.

### A hybrid approach: pattern matching, emulation, and Miasm

Before describing the final approach, the issues encountered so far are summarized below:

-   Each encrypted string has a unique decryption key.
-   The string decryption keys may themselves be obfuscated. Warden deobfuscates them at runtime, usually in the function's prologue.
-   Warden uses TLS values as keys for deobfuscating constants. Warden decrypts these TLS values once at runtime, so the parser must also account for this step.
-   Unicorn emulation alone is insufficient to address these challenges.
-   The decryption routine changes both its constants and its character set per build.

To overcome these obstacles, ThreatLabz combined regular expression-based pattern matching, the Unicorn emulation engine, and the Miasm framework. Miasm is an open source binary analysis framework written in Python that can lift machine code into its own intermediate representation (IR), apply optimization passes, and execute code symbolically.

At a high level, the approach consists of the following steps:

1.  Locate the function of interest and identify its start and end addresses. This function is referred to as the `core function` for the rest of this blog.
2.  Locate the string decryption function. As described later, this function is emulated to decrypt the strings using the extracted values as input.
3.  Lift the core function with Miasm.
4.  Determine the C2 storage type.
5.  Parse the control flow, propagate constants, and extract the encrypted C2 server addresses and their decryption keys.
6.  Decrypt the C2 server addresses by emulating the decryption function.

#### Identifying the C2 storage type

The implementation of the steps outlined above varies depending on the C2 storage type described earlier. The table below summarizes how ThreatLabz identifies each storage type.

| **C2 Storage Type** | **Detection Method** |
| --- | --- |
| Array of structs | Use pattern matching to extract all the required information (encrypted string pointer, size, and decryption key). |
| Inlined decryption | Scan the core function for constant values that appear in the decryption function (for example, the integer used to derive the character set). A match indicates that the decryption routine is inlined in the core function. |
| Decryption wrapper | Locate the network communication function and its entry point using pattern matching. Next, find the call to this function within the address range of the core function. Finally, walk backwards through the predecessors of the block that calls the network communication function and stop at the block that calls the string decryption wrapper. |
| Dedicated C2 functions | Follow the same approach as for the decryption wrapper, except that the block of interest is any block that ends with a call through a function pointer. |

Table 1: Detection methods for each Warden C2 storage type.

The first two storage types are relatively straightforward to identify, so the rest of this section focuses on the remaining two.

#### Lifting the core function with Miasm

Warden's obfuscation is applied at compile time, so an effective way to counter it is to analyze the code at a similar level of abstraction, using an intermediate representation (IR). For this reason, ThreatLabz used Miasm to lift the binary's code. The main obstacle was how Miasm models function calls. By default, Miasm's `lifter_model_call` replaces every call with two assignments: the return register (RAX) receives an opaque `call_func_ret` expression, and the stack pointer (RSP) receives an opaque `call_func_stack` expression. The latter means that after the first call, every stack access in the function is expressed relative to an unknown value, so the constant propagation pass can no longer track values stored on the stack.

In the Windows x64 calling convention, a callee does not adjust the stack pointer on return, so RSP holds the same value before and after a call. Therefore, ThreatLabz overrode Miasm's `call_effects` method to drop the stack pointer update, as shown in the code snippet below.

```python
from miasm.analysis.binary import Container
from miasm.analysis.machine import Machine
from miasm.core.locationdb import LocationDB
from miasm.ir.ir import AssignBlock
machine = Machine("x86_64")
LifterBase = machine.lifter_model_call
class CustomLifter(LifterBase):
   def call_effects(self, addr, instr):
       assignblks, extra = super().call_effects(addr, instr)
       cleaned = []
       for blk in assignblks:
           d = {dst: src for dst, src in blk.items() if dst != self.sp}
           cleaned.append(AssignBlock(d, blk.instr))
       return cleaned, extra
loc_db = LocationDB()
container = Container.from_string(binary_data, loc_db=loc_db)
mdis = machine.dis_engine(container.bin_stream, loc_db=loc_db)
asmcfg = mdis.dis_multiblock(func_core_start)
lifter = CustomLifter(loc_db)
ircfg = lifter.new_ircfg_from_asmcfg(asmcfg)
```

#### Locating the C2 decryption call

Once the core function has been disassembled and lifted, the parser walks backwards through the predecessors of the block that calls the network communication function. If the preceding block ends with a call through a function pointer, the sample uses dedicated C2 functions. The following Python code snippet performs this check.

```python
def are_c2s_in_dedicated_funcs(ircfg: IRCFG, asmcfg: AsmCFG, http_func_caller_addr: int) -> bool:
   target_lk = next(iter(ircfg.getby_offset(http_func_caller_addr)))
   target_preds = asmcfg.predecessors(target_lk)
   if len(target_preds) != 1:
       return False
   prev_blk = asmcfg.loc_key_to_block(target_preds[0])
   last_blk_line = prev_blk.lines[-1]
   if last_blk_line.name.upper() != "CALL" or len(last_blk_line.args) != 1:
       return False
   target = last_blk_line.args[0]
   return target.is_mem() and target.size == 64
```

If the check succeeds, the parser continues walking backwards through the disassembled instructions until it finds an instruction that loads a RIP-relative address into a register. Using the Capstone disassembler, this check is expressed in the following code snippet. The loaded address points to the array of function pointers that decrypt each embedded C2 server address.

```python
ins.mnemonic == "lea" and ins.operands[0].type == X86_OP_REG and ins.operands[1].type == X86_OP_MEM and "rip" in ins.op_str
```

Once the array has been located, collecting the encrypted C2 server addresses is straightforward. The parser iterates over the array and emulates each function up to the call to the string decryption wrapper. At that point, the wrapper's arguments contain the encrypted string, its size, and its decryption key.

Samples with a single C2 (the decryption wrapper storage type) are identified using the same backwards walk, with one important difference. The parser first locates the start address of the string decryption wrapper and stops at any block that calls it. The predecessor of that block is treated as the block of interest, since it holds all the information required to decrypt the C2. To validate the match, the walk continues to count the number of matches. More than one match indicates that the detection method failed. The backwards iteration stops when it reaches the network key wiping loop. The following code snippet implements this logic.

```python
def is_wipe_key_loop(first: instruction_x86) -> bool:
   if first and first.name.upper() == "MOV" and len(first.args) == 2:
       dst, src = first.args
       if dst.is_mem() and src.is_int() and int(src) == 0:
           addr_text = str(dst.ptr).upper()
           if "RSP" in addr_text or "RBP" in addr_text:
               return True
   return False
loc_addr = http_func_caller_addr
detected_dec_routines_counter = 0
is_wipe_key_found = False
dec_stop_addr = 0
# Random number of iterations, high enough to cover detection
for _ in range(20):
   target = next(iter(ircfg.getby_offset(loc_addr)))
   target_preds = asmcfg.predecessors(target)
   asm_block = asmcfg.loc_key_to_block(target)
   first = asm_block.lines[0]
   if is_wipe_key_loop(first):
       is_wipe_key_found = True
   t = target_preds[0]
   if len(target_preds) >= 2:
       pred0_addr = asmcfg.loc_db.get_location_offset(target_preds[0])
       pred1_addr = asmcfg.loc_db.get_location_offset(target_preds[1])
       if is_wipe_key_found and pred0_addr != loc_addr and pred1_addr != loc_addr:
           break
       elif len(target_preds) == 2 and pred0_addr == loc_addr:
           t = target_preds[1]
       elif len(target_preds) == 2 and pred1_addr == loc_addr:
           t = target_preds[0]
       elif len(target_preds) == 2 and detect_decryption_caller_in_preds(target_preds, asmcfg, dec_func_wrapper_addr):
           detected_dec_routines_counter += 1
           blk = asmcfg.loc_key_to_block(target_preds[0])
           dec_stop_lk = target_preds[1] if blk.lines[-1].name.upper() == "JMP" else target_preds[0]
           dec_stop_addr = asmcfg.loc_db.get_location_offset(dec_stop_lk)
   loc_addr = asmcfg.loc_db.get_location_offset(t)
if not detected_dec_routines_counter or detected_dec_routines_counter > 1 or not dec_stop_addr:
   print(f"Unexpected number of detected decryption calls: {detected_dec_routines_counter}.")
```

#### Recovering obfuscated keys with constant propagation

At this stage, the parser has located the data related to C2 decryption, but it may still lack some information because the decryption keys can be obfuscated. The Miasm framework offers a series of analysis passes and optimizations, but several of them come at a significant cost in terms of speed and memory usage, especially for large functions. To minimize this cost, ThreatLabz used Miasm's constant propagation pass (`propagate_cst_expr`), which is based on symbolic execution and is lighter than Miasm's full static single assignment (SSA) based simplification.

The Python code snippets below illustrate this approach. Miasm handles most of the work, but a few points are worth highlighting:

-   **Stack variables:** By default, Miasm's constant propagation pass only replaces registers (`ExprId` instances) with their values, and leaves memory reads untouched, even when the symbolic execution engine knows the stored value. Due to register spilling, Warden often keeps keys in stack slots. Therefore, ThreatLabz overrode this behavior so that memory reads that resolve to an integer are also folded.
-   **TLS symbols:** Miasm does not resolve TLS addresses and values automatically. As a result, these must be mapped manually to the appropriate symbols. This includes the TLS pointer in the Thread Environment Block (TEB), which x64 code reads through the GS segment register (with the values obtained after emulating Warden's TLS decryption).
-   **Static variables:** Warden uses static variables in its decryption routines, so Miasm must also account for them. To achieve this, an initial constant propagation pass resolves computed addresses (for example, folding `0x10000` \+ `0x10` into `0x10010`). Next, Miasm's `load_from_int` function replaces memory reads from these constant addresses with the data stored in the binary, using a callback (`is_addr_ro_variable`) that determines which addresses can be read. Finally, a second constant propagation pass folds any remaining values.

```python
import struct
from miasm.analysis.cst_propag import propagate_cst_expr
from miasm.analysis.data_flow import load_from_int
from miasm.arch.x86.regs import all_regs_ids, all_regs_ids_init
from miasm.expression.expression import Expr, ExprId, ExprInt, ExprMem, ExprOp
def is_addr_ro_variable(bs, addr: int, size: int) -> bool:
   try:
       _ = bs.getbytes(addr, size // 8)
   except IOError:
       return False
   return True
def miasm_x64_mem_patcher(symbols: dict[Expr, Expr], address: int, value: int) -> None:
   symbols[ExprMem(ExprInt(address, 64), 64)] = ExprInt(value, 64)
def patch_tls_symbols(tls_data: bytes) -> dict[Expr, Expr]:
   # ThreadLocalStoragePointer address
   tls_array_addr = 0x10000000
   # TLS data address
   tls_block_addr = 0x20000000
   symbols_init = {}
   for i, r in enumerate(all_regs_ids):
       symbols_init[r] = all_regs_ids_init[i]
   gs_init = ExprId("GS_init", 16)
   tls_array = ExprMem(ExprOp("segm", gs_init, ExprInt(0x58, 64)), 64)
   symbols_init[tls_array] = ExprInt(tls_array_addr, 64)
   miasm_x64_mem_patcher(symbols_init, tls_array_addr + 0x30, tls_block_addr)
   for i in range(0, len(tls_data), 8):
       cur_num = int.from_bytes(tls_data[i : i + 8], "little")
       miasm_x64_mem_patcher(symbols_init, tls_block_addr + i, cur_num)
   return symbols_init
tls_symbols_data = patch_tls_symbols(tls_data)
# First propagate the global addresses
propagate_cst_expr(lifter, ircfg, func_core_start, tls_symbols_data)
# Now map them
load_from_int(ircfg, container.bin_stream, is_addr_ro_variable)
# And propagate again. This should fold any remaining non-folder vars.
propagate_cst_expr(lifter, ircfg, func_core_start, tls_symbols_data)
irblock = get_block(lifter, ircfg, mdis, target_block_address)
```

The override below replaces Miasm's internal `propag_expr_cst` method and must be applied before running the constant propagation passes. It folds memory reads that resolve to an integer value, which covers spilled stack slots, as well as the mapped TLS and static variables.

```python
import miasm.analysis.cst_propag as cp
from miasm.expression.expression import Expr
from miasm.expression.simplifications import expr_simp
def propag_expr_cst(obj: cp.SymbExecStateFix, expr: Expr) -> Expr:
   to_propag = {}
   for element in expr.get_r(mem_read=True):
       if not (element.is_id() or element.is_mem()):
           continue
       value = obj.eval_expr(element)
       # Fold memory reads when the value is an integer
       if element.is_mem() and not value.is_int():
           continue
       if obj.is_expr_cst(obj.lifter, value):
           to_propag[element] = value
   return expr_simp(expr.replace_expr(to_propag))
cp.SymbExecStateFix.propag_expr_cst = propag_expr_cst
```

#### Decrypting strings with Unicorn

As mentioned earlier, the string decryption process remains largely consistent across builds, but its constant values change. Instead of extracting these values statically from every sample, ThreatLabz emulates the decryption function with the Unicorn engine. As with the previous steps, this requires the following information:

-   The entry point address of the decryption function.
-   The functions to skip during emulation, such as Rust runtime functions and Windows API calls.
-   The location of the decrypted string after emulation.

The first two items can be obtained with pattern matching and dynamic checks during emulation.

For the third item, the parser needs to know when to stop emulation and which memory address to read to extract the decrypted string. The output location can be identified at the disassembly level by locating the call to Rust's internal function that deallocates raw vectors, followed by the initialization of the output vector, as shown in the figure below.

![Initialization of the decrypted Warden string vector at the decompiler level.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/721853b1da588518.png)

Figure 3: Initialization of the decrypted Warden string vector at the decompiler level.

At that point, the parser identifies the register that holds the decrypted string pointer (as shown in the figure below) and reads the string from memory.

![Initialization of the decrypted Warden string vector at the disassembly level.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/feb07d79306dd2d1.png)

Figure 4: Initialization of the decrypted Warden string vector at the disassembly level.

Finally, because the encrypted string is not null-terminated, its size cannot be determined by reading its contents alone. Therefore, a fixed-size buffer that is large enough to contain the entire encrypted string must be passed to the decryption function. Additionally, to ensure that the code emulation proceeds as expected, any memory allocation calls must be detected and the relevant data must be patched accordingly. This can be accomplished using a Unicorn code hook, as shown in the code snippet below.

```python
if (ins.mnemonic == "call" and unicorn_instance.reg_read(UC_X86_REG_R9) == 1
and unicorn_instance.reg_read(UC_X86_REG_R8) == 0):
param1 = unicorn_instance.reg_read(UC_X86_REG_RCX)
unicorn_instance.mem_map(heap_memory_address, 4096)
# Patch the overflow check
unicorn_instance.mem_write(param1, b"\x00" * 8)
unicorn_instance.mem_write(param1 + 8, heap_memory_address.to_bytes(8, "little"))
# Capacity must exceed the input string size
unicorn_instance.mem_write(param1 + 16, b'\xFF')
```

## Conclusion

In this blog, ThreatLabz demonstrated a practical approach to automating the extraction of C2 server addresses from Warden. Although Warden serves as an example, similar techniques and tools can be applied to other malware families. As malware developers continue to evolve their tactics, including their [use of AI](https://www.zscaler.com/blogs/security-research/ai-now-default-enterprise-accelerator-takeaways-threatlabz-2026-ai-security) and obfuscation tools, malware analysts need to adapt their approaches and combine existing methods with more advanced techniques, such as lifting binary code into an intermediate representation (IR).

## Zscaler Coverage

Zscaler’s multilayered cloud security platform detects indicators related to Warden at various levels. The following figure shows detection details for Warden in the [Zscaler Cloud Sandbox](https://www.zscaler.com/products-and-solutions/cloud-sandbox).

![form submtited](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/af26d66090765a17.svg)

![Zscaler Cloud Sandbox report for Warden.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/09ea1fad71bd2af7.png)

Figure 5: Zscaler Cloud Sandbox report for Warden.

In addition to sandbox detections, Zscaler’s multilayered cloud security platform detects indicators related to Warden at various levels with the following threat name:

-   [Win64.PWS.Warden](https://threatlibrary.zscaler.com/threats/36ff78c7-318a-472b-b01d-218b037acd1b)

## Indicators Of Compromise (IOCs)

| **SHA256** | **Description** |
| --- | --- |
| 4278827f081f297490d6d26d4d84cd0618ce7d7835cef867e3cee587e550f6cc | Warden infostealer |
| e38566d272c3815254dd202e625dd9b51f552803ca0cb7a7064386058678cd6f | Warden infostealer |

## FAQs

Warden is a Rust-based information stealer that has been sold on Russian-speaking underground forums since July 2026. Warden has a relatively standard feature set, but it implements anti-analysis techniques that are designed to hinder reverse engineering and automation.

The ThreatLabz configuration parser extracts embedded command-and-control (C2) server addresses from Warden samples. These C2 server addresses are important indicators of compromise. Automating their extraction enables malware analysts to support incident response teams and deliver threat intelligence faster.

Warden employs several anti-analysis techniques that complicate the automated extraction of C2 server addresses, including string encryption, constant obfuscation, and control flow obfuscation. Variations in constants and character sets across builds, as well as the use of junk strings, introduce additional challenges when recovering the string decryption keys.

Warden decrypts strings only when they are needed. The process includes building a custom 64-character alphabet from a hardcoded seed and embedded character set, decoding the input string, decrypting it with XOR using a pseudorandom keystream derived from a string-specific key, and decompressing the result with a variant of LZSS.

ThreatLabz combined regular expression-based pattern matching, Unicorn emulation, and the Miasm binary analysis framework. Pattern matching helped locate functions and storage types, Unicorn emulated the string decryption routine, and Miasm lifted the core function into an intermediate representation for constant propagation and binary analysis to recover the necessary encryption parameters.

ThreatLabz observed four C2 storage and decryption methods in Warden: an array of structures, inlined decryption, a decryption wrapper, and dedicated C2 functions. Each method required a different detection or extraction approach, depending on how the encrypted string, size, and decryption key appeared in the binary.

ThreatLabz recovered obfuscated keys using Miasm’s constant propagation, after modifying it to track stack pointer behavior across calls and fold memory reads that resolve to integer values. This was necessary because Warden often stores keys in stack slots due to register spilling caused by junk strings in functions.

Zscaler’s multilayered cloud security platform detects indicators related to Warden at various levels. Zscaler Cloud Sandbox provides detection details for Warden and Zscaler detects related indicators with the threat name Win64.PWS.Warden.
