---
title: "Dynamic Trace Analysis of Two ARM64 VMP-Obfuscated Libraries & TT Four-Gods Signatures: liboecsec_ov.so and libmetasec_ov.so"
source: https://ivory.cafe/posts/arm64-vmp-trace-analysis-tiktok-4gods-en
source_host: ivory.cafe
clip_date: 2026-12-11T10:36:44+08:00
trace_id: ae26dfea-883b-4a42-b224-38344ee0b672
content_hash: eb94951996065d5aeaedd1cfb387c0e7622c6a11253d188c0382bd85fbba538a
status: synced
tags:
  - Android逆向
  - 模拟执行
series: null
feed_source: Ivory Notes·Android逆向/内核Hook
ai_summary: 两个 ARM64 风险控制库（liboecsec_ov.so 与 libmetasec_ov.so）通过 runidbg 0.6.0 的动态执行轨迹，在无需静态逆向 60+ 个 VM handler 的前提下，完成了签名协议的逐位复现。
ai_summary_style: key-points
images_status:
  total: 12
  succeeded: 12
  failed_urls: []
notion_page_id: 43375244-d011-81f8-90b5-eb9fbec73c64
ioc:
  cves: []
  cwes: []
  hashes:
    - 4d207ea37a419f7d622f81c6a2f53594
    - 51c401d0cb66bd1d82c8c1e0ad8e6017617a6407
    - 7773f6e1b749decc141fb3a4264f725040115595
    - 8252970d959b06db102e17d85c0ec1af
    - c02f250f86cc4f198d5706398d292a8b74169aba61affe7cba02e4a3b5198163
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 两个 ARM64 风险控制库（liboecsec_ov.so 与 libmetasec_ov.so）通过 runidbg 0.6.0 的动态执行轨迹，在无需静态逆向 60+ 个 VM handler 的前提下，完成了签名协议的逐位复现。
> 
> - **为何放弃静态：** 单次 TT 四神签名轨迹达 424 万条指令，控制流平坦化、shell 内联 `SVC #0`、自校验与分布式 VMP 使纯静态反汇编收益骤降；先在设备上用 Unicorn（冷启动 `JNI_OnLoad`）+ QBDI（高频业务回调）双后端抓取 `.rtrace`，再离线 `triage` / `crypto-scan` / `calltree` 定位区间。
> - **反调试拆解要点：** 调用方给系统调用号加 `0xe9` 偏移、`SVC` 桩 11 条指令滚动校验（种子 `0x20210523`，期望 `0x0312768b`）拦截 Frida/Dobby 内联 hook；自投递 `SIGRTMAX(64)` 配 `sigsetjmp`/`siglongjmp` 并以 `.bss` 状态字 `0x4bd` 验证；双进程 `ptrace(PTRACE_GETREGSET, NT_ARM_HW_WATCH)` 扫描硬件断点。
> - **VMP 处理顺序：** 先用 `decompile --fold-rodata --verify-trace` 对输出缓冲区做污点切片，直接把两级加密跳表+对齐不透明谓词压成 100 节点 C 表达式并逐位校验通过；仅在需要完整 ISA 时才 `vm --merge-by-bcmem` 聚类分发器，识别虚拟寄存器堆（X19 / X25，32×64-bit）与 VM-Exit 哨兵桥。
> - **多轨迹差分：** `batch-diff` 将 288B 明文自动分为 CONST/MONO/ENUM/DYN，一次划出 `0xEC` 前缀与 `0x0D` 尾标记；跨 5 个时间戳的“时间不变 XOR 残差”定位到 3 个遗漏常量掩码，命中率从 0/15 跃至 15/15。
> - **两处真实陷阱：** 每 16B 块实际写 73 次状态槽（1 次装载 + 72 轮回写），固定步长采样会把块内轮次误判为跨调用状态链；`f3` ZigZag varint 从 5B 缩为 4B 的罕见时间戳会让首个 `aid` 字节被拉入 `seed16[15]`，证明 16B seed 与 240B body 同属一条 256B protobuf 流。

[← English Write-Ups](https://ivory.cafe/tags/english)

> 🌐 **中文原版**: [阅读本文中文版 →](https://ivory.cafe/posts/arm64-vmp-trace-analysis-oecsec-metasec)

> **Abstract**: Reverse-engineering stripped, heavily obfuscated ARM64 mobile risk-control libraries through static disassembly alone quickly hits diminishing returns: control-flow flattening (CFF), offset-encoded inline `SVC #0` syscalls, self-directed signal trampolines, and custom bytecode virtual machines (VMP) routinely stretch a single signing pass into hundreds of thousands—or millions—of native instructions. Using `liboecsec_ov.so` and `libmetasec_ov.so` as side-by-side case studies, this post documents the full investigative workflow of pairing `runidbg 0.6.0` (on-device Unicorn/QBDI dual-backend capture with entry-point filtering + offline `triage`, `crypto-scan`, `calltree`, `regs`, `taint`, `vm`, `decompile`, and `batch-diff`) with an AI agent (Gemini Neon High, Ultra x20): how to filter noisy dispatchers at capture time, isolate and dismantle anti-debugging traps, penetrate custom VMPs via dynamic taint slicing before falling back to structural ISA lifting, and eliminate single-trace mirages through multi-sample protocol diffing. Bit-exact reconstructions of both libraries' signing protocols serve as ground-truth validation at each stage, followed by four general-purpose workflows reusable on any obfuscated ARM64 target.

**Tool Repository**: [https://github.com/tiwe0/runidbg](https://github.com/tiwe0/runidbg) (Pure-Rust Android ARM64 emulator, offline `.rtrace` analysis engine, and on-device tracing toolchain)

**Disclaimer**: This article focuses strictly on binary analysis methodology, offline execution trace analysis, and on-device dynamic binary instrumentation. It contains no anti-fraud bypasses, protocol forgery tools, or automated exploitation code.

* * *

## 1\. Dual-Sample Overview & Analytical Roadmap

We examine two stripped ARM64 risk-control and request-signing libraries coexisting inside a major overseas mobile client: **`liboecsec_ov.so`** and **`libmetasec_ov.so`**. Both binaries weigh between 1.4 MB and 2.1 MB, enforce `BIND_NOW` relocation hardening, register well over a hundred `.init_array` static constructors, and guard their hot paths with custom 32×64-bit register virtual machines, inline `SVC #0` syscalls, and tweaked cryptographic primitives. Yet they diverge sharply in entry-point topology, anti-analysis posture, and cryptographic pipelines—together spanning the two dominant architectural patterns encountered in modern mobile security SDKs:

-   **`liboecsec_ov.so`** (1.45 MB, Build-ID `7773f6e1…`): Links directly against `libsscronet.so`, exposes multiple JNI entry points via `RegisterNatives`, and registers native callback `+0xde358` directly into the underlying network stack. Its primary friction lies in **anti-analysis traps and a monolithic two-level VMP**: offset-obfuscated inline `SVC #0` wrappers guarded by an 11-instruction runtime self-checksum, self-directed `SIGRTMAX (64)` signals paired with `siglongjmp` state-word validation, dual-process `ptrace` hardware watchpoint scanning, a 41 KiB VMP driven by two-level encrypted jump tables, and 333 `0xdeadbeef` -family runtime string decryption stubs.
-   **`libmetasec_ov.so`** (2.08 MB, Build-ID `51c401d0…`, `sha256: ef69ccf6…`): Decoupled from Cronet; funnels initialization, on-device telemetry collection, and "TT Four-Gods" multi-header signing (`X-Gorgon` / `X-Khronos` / `X-Argus` / `X-Ladon`) through a single JNI command dispatcher at `+0x120be0` (routed by `cmd_id` in `W2`). Its primary friction lies in **entry-point noise suppression, a distributed VM, and hybrid cryptography**: a single four-header signing trace spans 4.24 million instructions, weaving together a missing-writeback RC4 variant, a Simon-128 PRNG, SM3, AES-256-CBC, Speck-128 / ARX72 running inside 148 distributed `br X15` VM dispatchers, and four black-box time-derived protobuf fields.

| Dimension | Sample 1: `liboecsec_ov.so` | Sample 2: `libmetasec_ov.so` |
| --- | --- | --- |
| Static ELF Profile | 1,450,920 B, AArch64 `stripped`, `BIND_NOW`, 172 `.init_array` entries | 2,082,448 B, AArch64 `stripped`, `BIND_NOW`, 148 `.init_array` entries |
| Dependencies & Entry Topology | Links `libsscronet.so`; multiple JNI entries + Cronet native callback `+0xde358` | Links `libnpth_dl.so`; single JNI dispatcher `+0x120be0` routed by `cmd_id` |
| Target Signature Headers | `O-BRUC-NTID` (primary proof) plus `OEC-CS-EGL` / `X-TTS-CSID` / KMS channel | `X-Gorgon` / `X-Khronos` / `X-Argus` / `X-Ladon` ("TT Four-Gods" co-signing) |
| Core Anti-Analysis Defenses | Opaque predicates, offset `SVC` + 11-insn self-checksum, `SIGRTMAX`, `ptrace` watchpoints | 189 inline `SVC #0` sites, high-frequency init noise, 0 native `ROR/EXTR` instructions |
| Custom VMP Architecture | Monolithic 41 KiB interpreter `+0x75a60`, `X19` 32-slot regfile, 2-level encrypted jump tables | Distributed interpreter (`+0x53fec` + 148 `br X15` tails), `X25` 32-slot regfile |
| Crypto & Encoding Stack | SHA-256, standard RC4, IEEE CRC32, random word permutation, 3 string ciphers | MD5, missing-writeback RC4, Simon-128, SM3, Speck-128, ARX72, AES-256-CBC |
| On-Device Capture Strategy | Unicorn for `JNI_OnLoad`; QBDI for high-frequency business callbacks | `filter` + `unique_reg` + hot-switched `probe` mode to drop noisy `cmd_id` traffic |
| Offline Analysis Focus | `vm --layout` lifting + `decompile --verify-trace` + `.rodata` batch sweep | `crypto-scan` 4-header split + `vm --merge-by-bcmem` single-round slice + 288B `batch-diff` |

Chapters 2 and 3 follow an identical six-step investigative spine—module assembly & capture → macro triage & window localization → anti-debugging or foundational primitive teardown → deep custom VMP dissection → multi-trace protocol diffing & offline proof → dynamic-to-static full-library sweep—walking through both targets end to end:

![Figure 1: Five-stage runidbg 0.6.0 dynamic trace analysis pipeline](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9cd7ae58421a1e66.svg) *Figure 1: Five-stage runidbg 0.6.0 dynamic trace analysis pipeline*

* * *

## 2\. Sample 1: Dissecting liboecsec_ov.so

### 2.1 Module Assembly, Architecture & On-Device Dual-Backend Capture

We begin with the static ELF profile of `liboecsec_ov.so` (`sdk_version=3.2.4.i18n`):

-   **Basic Attributes**: 1,450,920 bytes, AArch64 ELF64, `stripped`, `BIND_NOW` enabled, GNU Build-ID `7773f6e1b749decc141fb3a4264f725040115595`.
-   **Toolchain Fingerprint (`.comment`)**: Mixed compilation combining Android NDK r25c (Clang 14.0.7 + LLD 14.0.7) with a custom obfuscating compiler built on LLVM 9.0.0.
-   **Dynamic Dependencies (`DT_NEEDED`)**: `liblog.so`, `libsscronet.so`, `libm.so`, `libc++_shared.so`, `libdl.so`, `libc.so`. It imports seven `Cronet_Engine_*` symbols directly—including `Cronet_Engine_SetOecOpaque` —confirming that request signing hooks directly into the native networking layer.
-   **Export Table & Static Self-Registration**: Only three symbols appear in `.dynsym` — `JNI_OnLoad` (`+0x85f40`) and two weak C++ constructors, which demangle to:
    
    ```cpp
    oecsec::GECCS0_SubstringManager2::GECCS0_SubstringManager2();
    oecsec::GECCS0_SubstringManager2::cs_indexOf::cs_indexOf(
        oecsec::CSModuleID, oecsec::CSModuleBase* (*)());
    ```
    
    Paired with a 1,376-byte `.init_array` (`+0x15b4d0`) containing **172 static constructors**, the library uses a C++ static self-registering factory pattern: at `dlopen` time, each business submodule inserts its `(CSModuleID, factory_fn)` pair into a global registry, allowing Java callers to route everything through a single `CS.a(cmd_id, ...)` entry point without exposing individual native exports.

#### Overall Architecture of liboecsec_ov.so

![Figure 2: Overall module topology and signing architecture of liboecsec\_ov.so](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/085367fc086a9778.png) *Figure 2: Overall module topology and signing architecture of `liboecsec_ov.so`*

#### Entry-Point Discovery & Dual-Backend Configuration

Because `liboecsec_ov.so` is tightly coupled to live `libsscronet.so` runtime objects and enforces signal-based control flow alongside inline-syscall self-checksumming, capturing full traces inside the real app process via `runidbg-zygisk` avoids days of brittle harness stubbing. Inspecting the two `RegisterNatives` calls inside `JNI_OnLoad` and the `.rela.dyn` relocation table surfaces four critical entry points:

-   **`JNI_OnLoad` (`+0x85f40`)**: Registers `CSManagerUtils` and `CS` while running anti-debugging and environment checks. For this one-shot cold-start path we select **Unicorn**, avoiding LLVM JIT cold-compile overhead and leveraging an executable ARM64 return sentinel to survive `SIGRTMAX + siglongjmp` non-local returns cleanly.
-   **`+0x8653c`** (`setLiteTokenInfoNative`), **`+0x106d34`** (`CS.a` unified command dispatcher), and **`+0xde358`** (Cronet native callback pointer, which checks the AB switch at `+0x1707a8` before tail-calling `+0xddedc` or `+0xd5b40`): High-frequency business paths run on **QBDI**, which offers low warm-call overhead and queries `HWCAP_PACA` / `HWCAP2_BTI` via `getauxval` at startup so non-PAC devices never fault with `SIGILL`. Because neither backend patches `.text` instructions in place, inline `SVC` self-checksums pass transparently.

```json
{
  "package_name": "com.example.target",
  "backend": "qbdi",
  "target_libs": ["liboecsec_ov.so"],
  "auto_include_app_deps": false,
  "hooks": [
    { "lib": "liboecsec_ov.so", "symbol": "JNI_OnLoad", "backend": "unicorn" },
    { "lib": "liboecsec_ov.so", "offset": "0x106d34", "backend": "qbdi" },
    { "lib": "liboecsec_ov.so", "offset": "0xde358", "backend": "qbdi" },
    { "lib": "liboecsec_ov.so", "offset": "0x8653c", "backend": "qbdi" }
  ],
  "trace_level": "full",
  "max_insns": 2500000,
  "max_hits": 80,
  "error_fallback": "native",
  "shadow_return": false,
  "stealth": true
}
```

Cold-starting the app to its home feed produces zero crashes and writes 12 full `.rtrace` captures to disk (complete with instruction streams, register deltas, memory read/write events, and HLE call records). Better still, `+0xde358` captures two complete live `/vc/setting` signing passes on separate threads (`tid11760` and `tid12619`), giving us an immediate dual-trace differential baseline.

### 2.2 Macro Triage, Cryptographic Windows & Core Interval Pinpointing

With a directory of `.rtrace` files in hand, `runidbg 0.6.0` eliminates ad-hoc shell loops: a single `runidbg-cli triage <dir>` command summarizes instruction counts, inline `SVC` occurrences, and every detected cryptographic window (including short 4-byte table-driven `CRC32 (Table)` bursts):

```bash
$ runidbg-cli triage ./zygisk_traces_b/
# Batch Trace Triage Summary (triage): 12 traces total (showing top 6)
  FILE                           INSNS     PCs     EXT  SVC  CRYPTO / NOTE
  0xde358_hit5_tid14743.rtrace  286765    9745  125326    0  crypto=[CRC32 (Table)(x16), CRC32 (Table)(x7), CRC32 (Table)(x8), CRC32 (Table)(x86), RC4 (256B-State)(x677), SHA-256(x32), SHA-256(x34)]
  0xde358_hit1_tid14743.rtrace  276706   10196  119797    0  crypto=[CRC32 (Table)(x7), CRC32 (Table)(x8), CRC32 (Table)(x86), RC4 (256B-State)(x678), SHA-256(x32), SHA-256(x34)]
  0x8653c_hit1_tid14453.rtrace    9528    1246    3933    0  crypto=[RC4 (256B-State)(x710)]
  0x106d34_hit3_tid14446.rtrace   2313    1098    1370    0
  0x106d34_hit1_tid14446.rtrace    404     294     261    0
  0x8652c_hit1_tid14453.rtrace       8       8       9    0
```

Here is the macro breakdown across the initial 12 cold-start traces:

| Trace Entry | Mapped Interface | Backend | Insns | Key External Calls / Cryptographic Signatures |
| --- | --- | --- | --- | --- |
| `JNI_OnLoad` (`+0x85f40`) | Initialization & JNI registration | Unicorn | 3,706 | `RegisterNatives ×2`, 7× inline `SVC #0`, `sigaction` / `sigprocmask` |
| `+0x8653c` (`hit1`) | `setLiteTokenInfoNative` | QBDI | 9,528 | `RC4 (256B-State)` `[#2605..#7933]` (`+0x11b690`) |
| `+0x106d34` (`hit1`) | `CS.a(0x01000003, ...)` | QBDI | 404 | `FindClass`, `GetObjectRefType`, `NewGlobalRef` (cache Java context) |
| `+0x106d34` (`hit2`) | `CS.a(0x01000004, ...)` | QBDI | 681 | `FindClass`, `pthread_once` / `pthread_setspecific` (initialize TLS) |
| `+0x106d34` (`hit3`) | `CS.a(0x04000001, ...)` | QBDI | 2,313 | `getBytes("utf-8")` parsing JSON feature flags (`enable_comp_pa` / `enable_csid`), returns `Boolean` |
| `+0xde358` (`tid11760` / `tid12619`) | Cronet native callback (`lite_sign`) | QBDI | 233,467 / 209,875 | `SHA-256 ×2` (`+0x11b92c`), `RC4` (`+0x11bb14`), `CRC32` (`+0xfb8a8`), VMP ×3 |

Running `crypto-scan` yields exact sequence boundaries and input/output buffer addresses for each primitive:

```bash
$ runidbg-cli crypto-scan 0x8653c_hit1.rtrace
# Crypto Signature Scan: total_insns=9528 | matched_windows=1
  RC4 (256B-State) [#0002605..#0007933] pc=+0x11b690 hits=710 | in=[0x7a64f15c40[16B], 0x7a64f2c800[16B]] out=[0x7a64f20170[16B]]

$ runidbg-cli crypto-scan 0xde358_hit1_tid11760.rtrace
# Crypto Signature Scan: total_insns=233467 | matched_windows=4
  SHA-256          [#0153677..#0158147] pc=+0x11b92c hits=34  consts=[0x3c6ef372, 0x428a2f98, 0x6a09e667, ...]
  RC4 (256B-State) [#0189997..#0200482] pc=+0x11bb14 hits=692 consts=[0x000000cc, 0x000000ff]
  SHA-256          [#0190397..#0193731] pc=+0x11b92c hits=32  consts=[0x3c6ef372, 0x428a2f98, 0x6a09e667, ...]
  CRC32            [#0206129..#0206339] pc=+0xfb8a8  hits=4   consts=[0xedb88320]
```

Layering `runidbg-cli calltree --min-insns 200` on top reveals that the first ~149,000 instructions of `+0xde358` are spent purely parsing HTTP headers and normalizing header keys (`accept-encoding`, `sdk-version`, `user-agent`, `rpc-persist-pyxis-policy-v-tnc`, etc.). Once execution enters the core signing wrapper `+0xfdda8`, both traces execute the exact same instruction count (**61,396 instructions**), with `+0xfb8c0` accounting for 54,514 of them:

```css
[#0149517..#0210912] 61,396 insns  +0xfdda8  (lite_sign outer wrapper)
  [#0152377..#0206890] 54,514 insns  +0xfb8c0  (lite_sign core signing pipeline)
    [#0153618..#0167644] 14,027 insns  +0x100628  SHA-256 #1 (226B input -> 32B digest)
    [#0168148..#0176725]  8,578 insns  +0xfda68   Custom VMP #1 (Block 0, 8B)
    [#0176726..#0177622]    897 insns  +0xfc550   Native transform (Block 1, 8B)
    [#0177623..#0183127]  5,505 insns  +0xfdb60   Custom VMP #2 (Block 2, 8B)
    [#0183509..#0187620]  4,112 insns  +0xfdae4   Custom VMP #3 (Block 3, 8B)
    [#0189909..#0193919]  4,011 insns  +0x100628  SHA-256 #2 (8B seed -> 32B derived key)
    [#0194058..#0200524]  6,467 insns  +0x1006ac  RC4 encryption (64B inner plaintext)
    [#0205927..#0206540]    614 insns  +0xfb874   IEEE CRC32 (86B outer envelope checksum)
  [#0207902..#0208940]  1,039 insns  +0xed0b4  Base64 encoding (90B -> 120 chars)
```

### 2.3 Anti-Analysis, Anti-Debugging & Runtime Obfuscation Teardown

Following the 3,706 recorded instructions of `JNI_OnLoad` alongside static disassembly exposes five distinct layers of anti-analysis and runtime protection:

#### 1\. Quadratic Non-Residue Opaque Predicates & Junk Bytes (+0x85f40)

Right at the `JNI_OnLoad` prologue, the binary evaluates `(4 * x^2 + 4) % 19`:

```yaml
85f4c: mov  w8, #0xb9          ; x = 185
85f6c: mul  w8, w8, w8         ; x^2
85f74: lsl  w8, w8, #2         ; 4 * x^2
85f78: add  w8, w8, #0x4       ; 4 * x^2 + 4
85f7c: udiv/msub mod 19        ; (4*x^2 + 4) % 19
85f84: cbnz w8, 0x85fc0        ; 19 ≡ 3 (mod 4), so -1 is a quadratic non-residue mod 19 (never 0)
85f88..85fbc: [56 bytes of undecodable / bogus SVE junk instructions]
85fc0: bl   0x85fd0            ; real JNI_OnLoad body
```

This relies on elementary number theory—because `-1` is never a quadratic residue modulo any prime `p ≡ 3 (mod 4)`, `4 * (x^2 + 1) mod 19` can never equal zero. The fall-through block is stuffed with invalid/SVE opcodes solely to derail linear sweep disassemblers; in a dynamic trace, the dead branch simply vanishes.

#### 2\. Offset Inline SVC #0, Instruction Self-Checksumming & /proc/self/exe Architecture Probing

Anti-debugging syscalls bypass `libc.so` completely and funnel through a custom inline syscall stub at `+0x11e74c`. Every caller adds `0xe9` (233) to the Linux AArch64 syscall number; `+0x11e74c` subtracts `0xe9` right before populating `X8`.

Even better, prior to invoking the syscall stub, the wrapper calls `+0x11e530` to compute a rolling runtime checksum across the 11 ARM64 instructions (44 bytes) spanning `+0x11e74c..+0x11e778` —specifically catching inline hooks placed on the `SVC` stub by Frida, Dobby, or Substrate:

```bash
; +0x11e540: Seeded with 0x20210523, hashes 11 machine words starting at +0x11e74c
#002859 [+0x11e540]: mov  w19, #0x523
#002862 [+0x11e54c]: movk w19, #0x2021, lsl #0x10   ; h = 0x20210523
#002866 [+0x11e55c]: ldr  w10, [x9], #0x4           ; read +0x11e74c[i] (11 insns, 44B)
#002867 [+0x11e560]: lsl  w11, w19, #0x8
#002868 [+0x11e564]: eor  w11, w11, w19, lsr #0x8   ; (h << 8) ^ (h >> 8)
#002869 [+0x11e568]: add  w10, w8, w10              ; insn + i
#002871 [+0x11e570]: eor  w19, w11, w10             ; h = ((h << 8) ^ (h >> 8)) ^ (insn + i)
...
#002970 [+0x11e5cc]: mov  w8, #0x768b
#002971 [+0x11e5d0]: movk w8, #0x312, lsl #0x10     ; expected checksum = 0x0312768b
#002972 [+0x11e5d4]: cmp  w19, w8
#002973 [+0x11e5d8]: b.eq +0x11e628                 ; proceed only on exact match
```

Once integrity passes, `JNI_OnLoad` dispatches seven inline `SVC #0` syscalls through `+0x11e74c` (`runidbg-cli dump --seq-range` automatically annotates raw `svc` instructions with resolved syscall names and string arguments):

```
#002437 [+0x11e76c]: svc #0x0 ; X0 <- 0x130 ; [SVC] SYS_openat("/proc/self/exe", flags=0x0) = 0x130
```

1.  `#2437` `SYS_openat (56, passed as 0x121)` opens the runtime-decrypted path `"/proc/self/exe"`;
2.  `#2806` `SYS_lseek (62)` → `#2829` `SYS_read (63)` reads the first 64 bytes (the ELF64 header) of `app_process64`;
3.  At `+0xd0180`, the binary extracts `Elf64_Ehdr.e_machine` (offset `+0x12`) and compares it against all four Android ABIs to catch x86 emulators running binary translation layers like Houdini or ndk_translation:
    
    ```bash
    #002836 [+0xd0180]: ldrh w8, [sp, #0x1a]   ; read Elf64_Ehdr.e_machine -> 0xb7 (EM_AARCH64)
    #002837 [+0xd0184]: cmp  w8, #0x3          ; EM_386 (x86)
    #002839 [+0xd018c]: cmp  w8, #0x28         ; EM_ARM (armeabi-v7a)
    #002841 [+0xd0194]: cmp  w8, #0x3e         ; EM_X86_64 (x86_64)
    #002843 [+0xd019c]: cmp  w8, #0xb7         ; EM_AARCH64 (arm64-v8a) -> sets arch_enum = 2
    ```
    
4.  `#3008` `SYS_close (57)` closes the file descriptor;
5.  `#3539` `SYS_rt_sigprocmask (135)`, `#3671` `SYS_getpid (172)`, `#3687` `SYS_gettid (178)`, and `#3705` `SYS_tgkill (131)` trigger the self-signal check below.

#### 3\. Self-Directed SIGRTMAX (64), Stack-Frame Sampling & siglongjmp State Verification

The signal trampoline spanning `+0xd04b0..+0xd0560` uses a non-local jump to verify both kernel signal delivery integrity and stack-frame return addresses:

![Figure 3: Self-directed SIGRTMAX (64) signal flow and siglongjmp state-word verification sequence](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f8ecd5f95879b974.png) *Figure 3: Self-directed `SIGRTMAX (64)` signal flow and `siglongjmp` state-word verification sequence*

1.  `+0xd04b0` invokes `sigaction(64, &act, &oldact)` with `sa_flags = SA_RESTART (0x10000000)` and handler `+0xd0aec`;
2.  `+0xd0500` calls its bundled `sigsetjmp(&jmpbuf @ +0x16fb70, 1)` (`+0x11f078`) to snapshot architectural registers;
3.  On the initial return (`w0 == 0`), it writes `1` to state word `[+0x1622f8]`, unblocks signal 64 via `sigprocmask(SIG_UNBLOCK, {64}, NULL)`, calls `+0x10783c` (which employs a `bl +0x10786c; add x1, lr, #0x38; br x1` PC-relative indirect jump) to walk the frame and record the caller's return address into `[x19+0x50]`, and fires inline `SYS_tgkill(pid, tid, 64)` at itself;
4.  When the kernel delivers signal 64 to `+0xd0aec`, the handler invokes `+0x10783c` again to record the signal-stack return address into `.bss +0x16fb68`, verifies `[+0x1622f8] != 3`, overwrites `[+0x1622f8]` with magic constant `0x4bd` (1213), and tail-calls `siglongjmp(&jmpbuf, 1)` (`+0x11f0cc`) back to `+0xd0504` (now returning `w0 == 1`), where the previous `SIGRTMAX` handler is restored.

If an offline emulator silently swallows `tgkill` as a no-op or forces `sigsetjmp` to return `1` without executing the handler, `.bss +0x1622f8` never receives `0x4bd` and downstream checks fail silently. Recording on a real device executes the genuine Linux kernel signal frame without touching a single branch.

#### 4\. Two Runtime String Obfuscation Schemes During Cold Start

Two distinct runtime string decryption routines fire during cold start (in Section 2.6, sweeping `.rodata` uncovers two additional `0xdeadbeef` -family siblings using an LCG stream and a CBC-XOR chain):

-   **`lite_sign` 32-Bit Word Cipher (`+0xfeea4`)**: Reads 4-byte words from `.rodata`, XORs each word with `0xdeadbeef`, and right-rotates by 23 bits (`ROR32(word ^ 0xdeadbeef, 23)`). Even the loop stride `i += 4` is obfuscated via the Mixed Boolean-Arithmetic (MBA) identity `((i << 1) & 8) + (i ^ 4)`. Here is the header name `"O-BRUC-NTID"` (`.rodata +0x3156c`) decrypting in the trace:
    
    ```haskell
    #207421 [+0xfeea4]: ldr w12, [x1, w10, sxtw]   ; word0 = 0x79049ff9
    #207423 [+0xfeeac]: eor w11, w12, w8           ; 0x79049ff9 ^ 0xdeadbeef = 0xa7a92116
    #207424 [+0xfeeb0]: ror w11, w11, #0x17        ; ROR32(0xa7a92116, 23) = 0x52422d4f ("O-BR")
    ; Next two words: 0x740aa84e -> "UC-N", 0x74ad9ccb -> "TID\0", cached to .bss +0x171e98
    ```
    
-   **`CS.a` Lazy Reversed-String Decryption (`+0x1093c0` / `+0xff0a0`)**: JNI reflection descriptors used by `CS.a` (such as `"(Ljava/lang/String;)[B"`, `"getBytes"`, `"java/lang/Boolean"`, and `"valueOf"`) are decrypted lazily on first invocation into `.bss +0x174374..+0x174410`; during stack assembly, reversed fragments like `";naelooB"` (`"Boolean;"` backwards) briefly appear on the stack.

#### 5\. Dual-Process ptrace Hardware Watchpoint Probing & Latency Telemetry

Static cross-references reveal two standalone anti-debugging sentinels plus a timing telemetry channel:

-   **Hardware Watchpoint Scanner (`+0xb50a8..+0xb5260`)**: Calls `fork()` to spawn a child, sets `prctl(PR_SET_DUMPABLE=4, 1)` and `prctl(PR_SET_PTRACER=0x59616d61 /*"Yama"*/, ...)`, synchronizes parent and child via `ptrace(PTRACE_TRACEME=0)` and `SIGUSR2 (12)`, iterates every thread under `/proc/<pid>/task` via `opendir` / `readdir`, and executes **`ptrace(PTRACE_GETREGSET=0x4204, tid, NT_ARM_HW_WATCH=0x403, &iov)`** to read the 264-byte ARM64 `user_hwdebug_state` —explicitly checking whether any hardware watchpoint or breakpoint registers are armed.
-   **Exception-Signal Liveness Probe (`+0xbb58c..+0xbb684`)**: Acquires a mutex, `fork()` s a child, installs custom handlers for `SIGTRAP (5)`, `SIGABRT (6)`, `SIGBUS (7)`, `SIGILL (4)`, and `SIGSEGV (11)`, executes probe routine `+0xbb3b0`, and reaps the child via 50 ms polling in the parent.
-   **Execution-Time Telemetry**: Right before `lite_sign` returns (`#231640..#233452`), it decrypts `"lite_sign"`, `"si_ts"`, `"{\"type\":\"%s\", \"duration\": \"%lu\"}"`, and `"eventLogWrapper"`, reporting microsecond-granularity signing latency back to Java over JNI.

### 2.4 Dissecting & Taint-Penetrating the 41 KiB Custom VMP (+0x75a60)

The three heaviest callees inside `lite_sign` — `+0xfda68` (8,578 insns), `+0xfdb60` (5,505 insns), and `+0xfdae4` (4,112 insns)—all jump into the exact same 41 KiB interpreter function (`+0x75a60..+0x7fb34`), accounting for 18,195 native instructions per request. Let's tear this VM down from its entry trampolines and encrypted dispatch tables all the way to single-command taint decompilation.

#### 1\. Entry Trampolines & Virtual CPU Context Layout

Comparing the three entry trampolines shows an identical 5-argument calling convention into `+0x75a60`:

```sql
; Example: VMP Call #3 (+0xfdae4)
sub  sp, sp, #0x330             ; allocate 0x2f8..0x308 bytes on stack for vstack + virtual regfile
stp  x0, x1, [sp]               ; save native args [in_ptr, out_ptr]
adrp/add x0, .rodata+0x31370    ; X0 = bytecode base (Call #1: +0x31290, Call #2: +0x31450, Call #3: +0x31370)
mov  x1, sp                     ; X1 = pointer to saved native argument block
adrp/add x2, .data+0x14ea50     ; X2/X3 = external symbol / constant table slots
adrp/add x9, +0xfdcbc           ; VM-Exit native call bridge stub
add  x8, sp, #0x320             ; vstack_top = 0x78784693e0
stp  x9, x8, [sp, #0x10]        ; [X4+0x00] = +0xfdcbc, [X4+0x08] = vstack_top
xpaclri                         ; strip PAC signature from LR to get raw return address
str  lr, [sp, #0x20]            ; [X4+0x10] = stripped_lr
add  x4, sp, #0x10              ; X4 = VM initialization context struct
bl   +0x75a60                   ; enter VMP interpreter
```

Inside `+0x75a60`, the interpreter carves out its virtual CPU state downward from `vstack_top` (`0x78784693e0`):

| Offset from `vstack_top` | Observed Address (`tid11760`) | Host Register | Role |
| --- | --- | --- | --- |
| `-0x130` | `0x78784692b0` | Stored into `R[29]` | Virtual stack / frame pointer (`vSP` / `vFP`) |
| `-0x120` | `0x78784692c0` | **`X21`** | Bytecode program counter memory slot (`vm_pc` / `bc_mem`) |
| `-0x118 .. -0x18` | `0x78784692c8..+0x100` | **`X19`** | **32 × 64-bit virtual register file `vregs[0..31]`** |
| `-0xe0` (`R[7]`) | `0x7878469300` | `vregs[7]` | Preloaded with VM-Exit bridge sentinel `+0xfdcbc` |
| `-0x20` (`R[31]`) | `0x78784693c0` | `vregs[31]` | Preloaded with caller `stripped_lr` (virtual `LR`) |

In short, we are looking at an **ARM64-like 32-register, 64-bit register-machine ISA**.

#### 2\. Two-Level Encrypted Jump Tables & Handler-Level Opaque Predicates

Running `runidbg-cli vm --merge-by-bcmem` across a single VMP window (VMP #3, `[#183509..#187620]`) immediately clusters the dispatch architecture:

```bash
$ runidbg-cli vm 0xde358_hit1_tid11760.rtrace --seq-range 183509..187620 --merge-by-bcmem --limit 5
# Merged distributed dispatchers (6): +0x75cc0, +0x7ba14, +0x7cf58, +0x7dd88, +0x7e5e8, +0x7f5d0
# Bytecode PC memory slot: 0x00000078784692c0
# Auto-recommended regfile: --base-reg X19 --reg-size 8 (105 indexed handler memory hits)
```

Across the window, the engine merges every distributed `br X8` / `br X10` tail sharing `bc_mem = 0x78784692c0` and automatically identifies `X19` (8-byte slots) as the virtual register file base. Inspecting the trace around `+0x7cf58` and `+0x75c88` exposes the complete **two-level dispatch, jump-table decryption, and sentinel exit pipeline**:

![Figure 4: Two-level encrypted jump-table VMP dispatch and sentinel branching in liboecsec\_ov.so](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9aa9956ad9156daa.png) *Figure 4: Two-level encrypted jump-table VMP dispatch and sentinel branching in `liboecsec_ov.so`*

```haskell
31     27 26     22 21     17 16     12 11      6 5       0
+--------+---------+---------+---------+---------+---------+
| Rm (5) | Rn (5)  | Ra (5)  | Rd (5)  | sub_op  | major   |
+--------+---------+---------+---------+---------+---------+
  >> 27    [26:22]   [21:17]   [16:12]   [11:6]    [5:0]
```

1.  **Level-1 Major Class Dispatch (`bits[5:0]`)**: At the tail of each handler, after fetching the next 32-bit bytecode word, the interpreter masks the low 6 bits (`and x9, x9, #0x3f`) and indexes Encrypted Jump Table 1 (`+0x14bb08`). For instance, `major = 0x18` routes to memory/immediate handlers (`+0x7ce88`), whereas `major = 0x11` routes to the Level-2 ALU/control sub-dispatcher at `+0x75c88`.
2.  **Level-2 Sub-Opcode Dispatch (`bits[11:6]`)**: Inside `+0x75c88`, the interpreter reloads the 32-bit instruction word into `w27`, extracts the 6-bit sub-opcode via `ubfx x10, x27, #0x6, #0x6`, and indexes Encrypted Jump Table 2 (`+0x14bd08`). Neither table stores raw pointers: every entry must have the runtime slide key `0x3c4ae` (held at `[fp - 8]`) subtracted before branching:
    
    ```bash
    #187166 [+0x75c90]: ldr  w27, [x8]                  ; fetch 32-bit bytecode word 0x08801751
    #187172 [+0x75ca8]: ubfx x10, x27, #0x6, #0x6       ; sub_op = bits[11:6] = 0x1d (29)
    #187175 [+0x75cb4]: add  x8, x8, x10, lsl #0x3      ; lookup Encrypted Jump Table 2 (+0x14bd08 + 29*8)
    #187176 [+0x75cb8]: ldr  x8, [x8]                   ; encrypted pointer 0x78a0d354c6
    #187177 [+0x75cbc]: sub  x8, x8, x9                 ; subtract key 0x3c4ae -> +0x78018
    #187178 [+0x75cc0]: br   x8                         ; jump into EOR handler
    ```
    
3.  **Handler-Level Alignment Opaque Predicates**: Every single handler begins (e.g., `#187179..#187194`) with ~16 instructions evaluating an always-true alignment invariant: it takes the runtime address of `+0x75a60` via `adrp/add`, computes `~((addr + 1) & ~addr)` (which is identically `0xfffffffe` for any 4-byte-aligned instruction pointer), folds it into a masked constant accumulator, and branches conditionally. Although the actual virtual XOR takes only 5 ARM64 instructions, the entry predicate and two-level encrypted tail inflate a single virtual instruction to ~246 native ARM64 instructions.

#### 3\. Exact Bitfield Lifting & VM-Exit Bridge Analysis

Feeding the exact 6-bit sub-opcode bitfield layout (`--layout 6:6,12:5,17:5,22:5,27:5`) into `runidbg-cli vm` collapses all 4,112 native instructions of VMP Call #3 into a clean 13-step virtual instruction trace:

```bash
$ runidbg-cli vm 0xde358_hit1_tid11760.rtrace --seq-range 183509..187620 \
    --dispatcher 0x78a0cf6cc0 --base-reg x19 --reg-count 16 --layout 6:6,12:5,17:5,22:5,27:5
```

```rust
## 1-to-1 Handler & Level-2 Opcode Mapping (Measured in VMP Call #3)
  op=14 -> +0x76c28 (hits=2)  Pointer/address arithmetic (load native target +0xfb874 & arg block)
  op=44 -> +0x77e48 (hits=1)  VM-Exit pre-call marshaling setup
  op=50 -> +0x78178 (hits=1)  VM_CALL (indirect call with sentinel check)
  op=29 -> +0x78018 (hits=8)  EOR (R[Rd] = R[Rn] ^ R[Rm], 8x per-byte mask XOR)
  op=30 -> +0x781a8 (hits=1)  VM_RET (virtual return with sentinel check)

## Virtual Register Delta Trace (Excerpt)
  step#0000 idx=#184105 h=+0x76c28 op=14 f=[0,2,1,2] | R[2]: -> 0x78a0d7c874 (+0xfb874 CRC32), R[4]: -> 0x8
  step#0001 idx=#184602 h=+0x76c28 op=14 f=[0,3,1,4] | R[4]: -> +0xfdcc8 (marshaling stub), R[5]: -> 0x7878469280 (arg pack)
  step#0003 idx=#184851 h=+0x78178 op=50 f=[31,0,0,25] | Trigger VM-Exit -> native +0xfb874(in, 8) -> returns CRC32
  step#0004..#0011      h=+0x78018 op=29 f=[Rd,0,Rn,Rm]| 8x virtual EOR emitting masked output bytes
  step#0012 idx=#187587 h=+0x781a8 op=30 f=[0,0,31,0]  | Match stripped_lr sentinel -> exit VM
```

Drilling into `step#0003` (`op=50`) and `step#0012` (`op=30`) reveals a unified **sentinel branching hub** at `+0x781c8` shared by `VM_CALL` and `VM_RET`:

-   After reading the target address from `vregs[target_reg]`, it first compares against `[fp - 0x38]` (`+0xfdcbc`):
    -   **Match → VM-Exit to Native Code**: The interpreter loads `vregs[4]` (per-signature marshaling stub `+0xfdcc8`) and `vregs[5]` (virtual-stack parameter pack `[+0xfb874, in_ptr, 8]`) into `X0` / `X1`, calls `blr +0xfdcbc` → `+0xfdcc8`, unpacks and runs native IEEE CRC32 (`+0xfb874`), and writes the native return value back into the virtual register file.
-   If unequal, it compares against `[fp - 0x40]` (the caller's `stripped_lr`):
    -   **Match → Full VM Exit**: Jumps to `+0x7fb14` to tear down the interpreter stack frame, returning to the trampoline where `+0xfdd60` verifies the stack canary (`[tpidr_el0 + 0x28]`) before returning to native caller code.
-   **Otherwise → Internal VM Branch**: Treats the address as an intra-VM bytecode target and updates `vm_pc`.

#### 4\. Taint Penetration & Bit-Exact Verification via decompile --fold-rodata --verify-trace

Because all three VMP invocations compute deterministic byte-level transforms, we don't even have to write a custom disassembler for their bytecode. Running `runidbg-cli decompile --fold-rodata --verify-trace` on the 8-byte output buffer—passing the second thread's trace as `--verify-trace` so dynamic request bytes are never mis-folded into constants—slices straight through the interpreter loop, two-level jump tables, and alignment predicates. Using Known-Bits simplification and VMP byte-packing expansion, it emits a compact 100-node C expression verified bit-for-bit against the recorded trace:

```bash
$ runidbg-cli decompile 0xde358_hit1_tid11760.rtrace \
    --addr 0x7878469728 --len 8 --from-seq 183509 --at 187620 \
    --fold-rodata --verify-trace 0xde358_hit1_tid12619.rtrace
```

```c
/* runidbg dynamic slice decompiler | seed=mem[0x0000007878469728+8] | range=#183509..#187620
 * slice_insns=563 | dag=383 -> 100 nodes | verify=PASS (bit-exact)
 * refs=[0xde358_hit1_tid12619.rtrace] | prevented 196 dynamic byte(s) from constant folding */
// sbox_0 @ .rodata+0x2ce6c is the standard IEEE 802.3 CRC32 256×u32 lookup table
uint64_t decompiled_slice(const uint8_t *in_0, const uint32_t *sbox_0) {
    uint32_t t0 = sbox_0[(uint32_t)in_0[0] ^ 0xffu] ^ 0xffffffu;
    uint32_t t1 = sbox_0[(uint32_t)in_0[1] ^ (t0 & 0xffu)] ^ (t0 >> 8u);
    uint32_t t2 = sbox_0[(uint32_t)in_0[2] ^ (t1 & 0xffu)] ^ (t1 >> 8u);
    uint32_t t3 = sbox_0[(uint32_t)in_0[3] ^ (t2 & 0xffu)] ^ (t2 >> 8u);
    uint32_t t4 = sbox_0[(uint32_t)in_0[4] ^ (t3 & 0xffu)] ^ (t3 >> 8u);
    uint32_t t5 = sbox_0[(uint32_t)in_0[5] ^ (t4 & 0xffu)] ^ (t4 >> 8u);
    uint32_t t6 = sbox_0[(uint32_t)in_0[6] ^ (t5 & 0xffu)] ^ (t5 >> 8u);
    uint64_t t7 = (uint64_t)(uint8_t)~(sbox_0[(uint32_t)in_0[7] ^ (t6 & 0xffu)] ^ (t6 >> 8u));
    uint64_t t8 = t7 ^ 0x24ULL;  uint64_t t9  = t7 ^ 0x53ULL;
    uint64_t t10 = t7 ^ 0x71ULL; uint64_t t11 = t7 ^ 0xa9ULL;
    uint8_t out[8];
    out[0] = (uint8_t)(uint32_t)((uint64_t)in_0[0] ^ t8);
    out[1] = (uint8_t)(uint32_t)((uint64_t)in_0[1] ^ t8);
    out[2] = (uint8_t)(uint32_t)((uint64_t)in_0[2] ^ t9);
    out[3] = (uint8_t)(uint32_t)((uint64_t)in_0[3] ^ t9);
    out[4] = (uint8_t)(uint32_t)((uint64_t)in_0[4] ^ t10);
    out[5] = (uint8_t)(uint32_t)((uint64_t)in_0[5] ^ t10);
    out[6] = (uint8_t)(uint32_t)((uint64_t)in_0[6] ^ t11);
    out[7] = (uint8_t)(uint32_t)((uint64_t)in_0[7] ^ t11);
    return LOAD64_LE(out);
}
// expected_output = 0x4c0a7ee540814c8a | evaluated_output = 0x4c0a7ee540814c8a | verified = Some(true)
```

Applying the exact same command across all **four 8-byte digest transforms** (1 native + 3 VMP) penetrates every single one with `verify=PASS (bit-exact)`:

| Transform | Entry Offset | Implementation | Insns | CRC32 Input Byte Order | Output Byte Order | Mask XOR Rule (`k = CRC32 & 0xff`) | `tid11760` Measured `k` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Transform #1 | `+0xfc550` | Native | 75  | `[0,1,2,3,4,5,6,7]` | `[0..7]` | `out[i] = in[i] ^ k` | `0x35` |
| Transform #2 | `+0xfda68` | VMP | 8,578 | `[6,2,4,7,1,0,5,3]` | **`[6,2,4,7,1,0,5,3]`** | `out[i] = in[P0[i]] ^ k` (output permuted by `P0`) | `0x78` |
| Transform #3 | `+0xfdae4` | VMP | 4,112 | `[0,1,2,3,4,5,6,7]` | `[0..7]` | 2B pairs XORed with `k^0x24`, `k^0x53`, `k^0x71`, `k^0xa9` | `0xd4` |
| Transform #4 | `+0xfdb60` | VMP | 5,505 | `[7,5,6,4,0,3,2,1]` | `[0..7]` | 2B pairs XORed with `k^0x49`, `k^0xc3`, `k^0x5d`, `k^0xe4` | `0xb4` |

Crucially, these four transforms are *not* hardwired to fixed 8-byte digest slots. As dual-thread diffing confirms next, every request randomly shuffles both the digest words and the transform assignment order, packing the permutation indices into the encrypted inner payload so the server can invert them.

### 2.5 Protocol Reconstruction, Multi-Request Diffing & Cross-State Boundary Analysis (lite_sign)

#### 1\. Prerequisite Key Decryption (setLiteTokenInfoNative, +0x8653c)

Dumping 16 bytes of memory before and after the RC4 window inside `+0x8653c` reveals how the session signing token is provisioned:

| Stage | Memory Address | Buffer Contents (16B) |
| --- | --- | --- |
| Base64-decoded input | `0x7a64f15c40` | `2e 32 0f 72 22 75 7e 05 07 a2 87 f2 b5 f0 21 be` (from `"LjIPciJ1fgUHoofytfAhvg=="`) |
| Hardcoded `.rodata` RC4 key | `0x7a64f2c800` | `"oec_sec_token_ke"` (`+0x2ac6e`) |
| RC4-decrypted output | `0x7a64f20170` | `"e073aff8ef05a232"` (16B ASCII hex, independently verified) |

The decrypted 16-byte ASCII token `"e073aff8ef05a232"` is cached in global state and concatenated directly into every subsequent request's SHA-256 preimage.

#### 2\. The Seven-Stage Signing Pipeline (+0xde358 → +0xfb8c0)

![Figure 5: The seven-stage lite\_sign request signing pipeline](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/43e9a07e49ee8eb0.png) *Figure 5: The seven-stage `lite_sign` request signing pipeline*

1.  **SHA-256 #1 (`#153618..#167644`)**: Feeds `path || query` (excluding `'?'`) `|| len_be16(query) || raw_md5(x-ss-stub) or 0x00*16 (16B) || timestamp_ms_be64 (8B) || seq_be32 (4B) || flags (8B, 01 01 00 00 00 00 00 00) || lite_token ("e073aff8ef05a232", 16B) || 0x0001 (2B) || OEC-CS-EGL (37B)` into standard SHA-256 (total preimage length is always `93 + len(path) + len(query)`; for cold-start `/vc/setting`, `11 + 122 + 93 = 226` bytes), producing 32-byte digest `D1` (split into eight 4-byte words `W1..W8`).
2.  **Random 8×4B Word Permutation (`#167645..#168147`)**: Generates a random permutation `P` of `1..8` and reorders `W1..W8` into four 8-byte blocks. In `tid11760`, `P = [5, 6, 8, 7, 3, 2, 1, 4]`, yielding blocks `W5||W6`, `W8||W7`, `W3||W2`, and `W1||W4`.
3.  **Random 4-Transform Dispatch (`#168148..#187620`)**: Generates a random permutation `A` of `1..4` deciding which of the four Section 2.4 transforms processes each 8-byte block. In `tid11760`, `A = [2, 1, 4, 3]`: Block 0 runs VMP #2 (`+0xfda68`), Block 1 runs Native #1 (`+0xfc550`), Block 2 runs VMP #4 (`+0xfdb60`), and Block 3 runs VMP #3 (`+0xfdae4`).
4.  **64B Inner Plaintext Assembly & Dual-Thread Differential (`#187990..#189683`)**: Tracking writes into the RC4 plaintext buffer via `search --only-writes` (`0x79d4ebaff0` in `tid11760`, `0x79d4eb82e0` in `tid12619`) exposes **all 64 bytes down to individual fields**:

| Offset | Size | `tid11760` Bytes | `tid12619` Bytes | Field Semantics & Encoding Rule |
| --- | --- | --- | --- | --- |
| `0x00` | 8B  | `d0 d0 d1 d1 d1 d1 d1 d1` | `c1 c1 c0 c0 c0 c0 c0 c0` | `flags[8]` (`01 01 00 00 00 00 00 00`) XORed byte-wise with `nonce_be32 & 0xff` (T1= `0xd1`, T2= `0xc0`) |
| `0x08` | 2B  | `00 00` | `00 00` | Reserved zero padding |
| `0x0a` | 4B  | `38 57 20 0e` | `10 19 57 22` | 8-word permutation `P` (decimal pairs `p[2i]*10 + p[2i+1]`): T1= `[5,6,8,7,3,2,1,4]`, T2= `[1,6,2,5,8,7,3,4]` |
| `0x0e` | 32B | `7e 44 29 87 ... 7e 0a 4c` | `a3 34 a9 14 ... 1d 90 87` | 32B masked digest output from the four 8B transforms |
| `0x2e` | 2B  | `15 2b` | `17 29` | 4-block transform schedule `A` (decimal pairs `a[2i]*10 + a[2i+1]`): T1= `[2,1,4,3]`, T2= `[2,3,4,1]` |
| `0x30` | 4B  | `00 00 00 02` | `00 00 00 02` | **Monotonic request counter `seq_be32`** (multi-request traces confirm `2 → 3 → ... → 8`) |
| `0x34` | 8B  | `00 00 01 a2 34 b6 9d 7c` | `00 00 01 a2 34 b6 cf 03` | 64-bit millisecond timestamp (Big-Endian; the two threads are `12,679 ms` apart) |
| `0x3c` | 2B  | `00 7a` | `00 7a` | `query` byte length (Big-Endian, excluding `path`; `0x007a = 122` for `/vc/setting`, `729..783` on mall APIs) |
| `0x3e` | 2B  | `00 02` | `00 02` | Signing mode / slot identifier `0x0002` (Big-Endian) |

The packing logic for `P` and `A` (`#168066..#168091`) uses a clean `madd w8, w8, #10, w9` to pack two decimal digits per byte (e.g., `5*10+6 = 56 = 0x38`, `2*10+1 = 21 = 0x15`), while the `flags` mask (`#188016..#188027`) simply XORs against the lowest byte of the per-request 4-byte random nonce.

5.  **SHA-256 #2 Key Derivation + Full 64B RC4 + Dynamic Post-XOR (`#189909..#205893`)**:
    
    -   Computes `SHA256(seq_be32 || nonce4)` and slices bytes `[2 : 18]` (16 bytes) as the RC4 key;
    -   Encrypts **all 64 bytes** of the inner plaintext with standard RC4, then (`#200525..#205893`) XORs every ciphertext byte with **`xor_mask = IEEE_CRC32(seq_be32 || nonce4) & 0xff`** (in `tid11760`, `CRC32(00000002 || 6895e3d1) & 0xff = 0x93`);
    -   (*Verification anecdote*: Looking solely at `tid11760`, where the 64th ciphertext byte in the outer envelope happened to be `0x00`, it was tempting to assume a 63-byte ciphertext plus a 1-byte null terminator. Inspecting `#204750..#204753` revealed a pure arithmetic coincidence: `pt[63] = 0x02` encrypted under RC4 to `0x93`, and XORing with that round's `xor_mask = 0x93` produced `0x93 ^ 0x93 = 0x00`.)
6.  **90B Binary Envelope & Trailing IEEE CRC32 (`#205894..#206540`)**:
    
    | Offset | Size | Measured Bytes (`tid11760`) | Description |
    | --- | --- | --- | --- |
    | `0x00` | 2B  | `ab ef` | Fixed magic `0xABEF` |
    | `0x02` | 8B  | `01 01 01 00 03 09 00 01` | Protocol version / header flags |
    | `0x0a` | 4B  | `00 00 00 02` | **Monotonic request counter `seq_be32`** (matches inner `[0x30..0x33]`) |
    | `0x0e` | 4B  | `68 95 e3 d1` | 4B random Nonce (low byte `0xd1` also masks `flags`) |
    | `0x12` | 4B  | `00 00 00 40` | Inner ciphertext length (64B, Big-Endian) |
    | `0x16` | 64B | `f8 3e 28 3e ... e8 4b 96 00` | `RC4(SHA256[2:18], pt64) ^ (CRC32(seq\|nonce) & 0xff)` |
    | `0x56` | 4B  | `2a e2 4a 3c` | Standard IEEE CRC32(`raw[0..86]`), Big-Endian |
    
7.  **Base64 Encoding & HTTP Header Injection (`#207420..#208940`)**: Encodes the 90-byte binary envelope into a 120-character standard Base64 string, decrypts `"O-BRUC-NTID"` via `ROR32(word ^ 0xdeadbeef, 23)`, and attaches the header to the outgoing Cronet request.
    

> **Debugging Pitfall (The `"33"` Trailing-Bytes Heap-Reuse Mirage)**: Early on, running `strings` across memory snapshots showed a 122-byte heap buffer containing the 120-character Base64 signature immediately followed by `"33"`, suggesting a fixed 2-byte suffix. Querying the buffer's write history via `runidbg-cli search --addr 0x79c4f81b70 --only-writes` exposed the real culprit:
> 
> -   At `#123923`, that exact heap chunk held the 122-byte URL query string ending in `aid=1233`;
> -   At `#190464`, `free` + `malloc` recycled the chunk for the 120-byte Base64 output without zeroing it, leaving the stale `"33"` tail intact. Whenever trailing bytes look suspicious, checking `--only-writes` memory provenance beats guessing protocol padding every time.

#### 3\. E-Commerce Live Testing & Multi-Request Debiasing: Dynamic XOR Mask & the srand(time(0)) Entropy Flaw

To check whether browsing e-commerce pages switches the library onto a heavier signing channel, we added hooks on `+0x8652c`, `+0x1264b0`, `+0x11d9f0`, and `+0x142270`, navigated to the "Shop" tab on a real device, and recorded 7 consecutive cross-endpoint signing traces on the same thread (`tid14743`)—alongside an 8-instruction trace of `setABSwitchNative (+0x8652c)` proving it writes `.bss +0x170400 = 1`, completely independent of `+0xde358` 's routing flag at `+0x1707a8`. Comparing those 7 sequential traces immediately corrected two single-trace assumptions and exposed a textbook weak-entropy bug:

1.  **Debiasing "Fixed `0x93` " and "Fixed Version `2` " via `batch-diff` and Backward `taint`**: In a cold-start single trace, `seq = 2` and post-XOR mask `0x93` look indistinguishable from hardcoded constants. Aligning `hit1..hit7` at the Base64 encoder entry (`+0xed0b4`, 90B input buffer) with `runidbg-cli batch-diff` cleanly separates constant, monotonic, and dynamic regions:
    
    ```bash
    $ runidbg-cli batch-diff 0xde358_hit{1..7}_tid14743.rtrace \
        --pc +0xed0b4 --input --exact-len 90 --len 90
    # Multi-Trace Protocol Diff: samples=7 | align=input | len=90B | CONST=17 | MONO=1 | ENUM=0 | DYN=72
    ## 2. Protocol Byte Segmentation
      +0x00..+0x0d ( 13B) [CONST] fixed=[ab ef 01 01 01 00 03 09 00 01 00 00 00]
      +0x0d..+0x0e (  1B) [MONO ] monotonic start=0x02, step=+1
      +0x0e..+0x12 (  4B) [DYN  ] dynamic/random/ciphertext/checksum
      +0x12..+0x16 (  4B) [CONST] fixed=[00 00 00 40]
      +0x16..+0x5a ( 68B) [DYN  ] dynamic/random/ciphertext/checksum
    ## 3. Differential Byte Breakdown (Excerpt)
      +0x0d [MONO ]: [02, 03, 04, 05, 06, 07, 08]
      +0x0e [DYN  ]: [4e, 7c, 62, 72, 3b, 05, 4f]
    ```
    
    Unpacking all 7 ciphertexts showed a different post-RC4 XOR byte in every request (`0xa3 / 0x26 / 0x58 / 0x58 / 0x49 / 0x70 / 0x37`). Running backward taint from `X28` at the XOR instruction (`+0xfd498: eor w17, w16, w28`) in `hit1` pinpoints its derivation in seconds:
    
    ```bash
    $ runidbg-cli taint 0xde358_hit1_tid14743.rtrace --mode backward --reg x28 --from-seq 220000 --at 243958
    #237199..#237237 [+0xfb898..+0xfc870] computes IEEE_CRC32(00000002 || 4ecc6b1b) -> 0xf0f0b7a3 -> X28
    # External Entropy / Clock Origin Annotation:
      [ORIGIN: HLE rand() #231221 @ +0xfc9b4 -> 0x4ecc6b1b]
    ```
    
    This confirms `xor_mask = IEEE_CRC32(seq_be32 || nonce4) & 0xff`, achieving 7/7 bit-exact verification across all 7 sequential requests (`seq = 2..8`, `query` lengths `122..756`).
2.  **Second-Granularity `srand(time(0))` Weak Seed & Guest Routing Boundaries**: Walking backward from `HLE rand()` reveals that a single `lite_sign` call executes `time(NULL) + srand(t)` **three separate times** (`+0xfc018`, `+0xfc0f0`, `+0xfc9ac`), with Fisher-Yates index addition at `+0xfdd34` obfuscated via `2*(a|b) - (a^b)`. Because all three `srand(time(NULL))` calls land within the same wall-clock second (`t = 0x6b0fa2a3`), PRNG state resets identically each time—making the initial shuffle `rand()` output and the final 4-byte nonce identical! Meanwhile, `+0x1264b0`, `+0x11d9f0`, and `+0x142270` recorded zero hits, confirming all five guest e-commerce browsing APIs stay on `lite_sign`.

#### 4\. Cross-State Comparison: Pinpointing Remaining Edge Cases from Logged-In Mall Traces

Logging into a test account (all credentials sanitized) with 12 QBDI hooks armed produced 14 traces—including 9 consecutive mall requests on thread `tid22225` (`seq = 2..10`, 9/9 bit-exact)—resolving the final three protocol edge cases:

1.  **Scoping New Authenticated Headers via Memory-Access Sequence Ranges**: Starting at `hit2`, logged-in traffic adds `x-bd-kmsv: "0"` and an 81-byte `x-bd-client-key`. Every memory read touching those two headers falls strictly inside Stage A header normalization (`#235..#129171`), whereas `lite_sign` (`+0xfdda8`) begins at `#187098` and never reads either buffer. Combined with `+0x1707a8 == 0`, this proves KMS/AES and Navi WASM remain dormant even for authenticated mall browsing.
2.  **Batch-Checking `SHA-256 #1` Inputs via `search --pc +0x100628` + `regs --at`**: Dumping `X0` / `X1` across varying URL lengths confirms that the 2-byte big-endian length field equals `len(query)` strictly excluding `path` (`763` → `0x02fb`, `122` → `0x007a`), and bodyless `GET` requests lacking `x-ss-stub` (`hit9`) fill the 16-byte MD5 slot with `0x00 * 16` rather than `MD5("")`.
3.  **Credential Decoupling & Instruction Growth Attribution**: Across guest and logged-in sessions, `setLiteTokenInfoNative`, `CS.a` feature flags, and `flags` / `mode` remain unchanged, and `Cookie` is excluded from `SHA-256 #1`; the ~41,000 extra instructions in `hit8` vs. `hit1` are spent entirely normalizing the additional authenticated HTTP headers in Stage A.

#### 5\. Offline Trace Verification Script (Read-Only Proof)

The standalone Python script below cross-checks our reconstructed logic against recorded trace vectors (covering all four VMP/native 8B digest transforms, `O-BRUC-NTID` string decryption, and full 90-byte envelope unpacking with dynamic `xor_mask` on e-commerce `hit1`). Every assertion matches the on-device trace bit for bit:

```python
import base64, hashlib, struct, zlib

def rc4(key: bytes, data: bytes) -> bytes:
    s = list(range(256))
    j = 0
    for i in range(256):
        j = (j + s[i] + key[i % len(key)]) & 0xff
        s[i], s[j] = s[j], s[i]
    i = j = 0
    out = bytearray()
    for b in data:
        i = (i + 1) & 0xff
        j = (j + s[i]) & 0xff
        s[i], s[j] = s[j], s[i]
        out.append(b ^ s[(s[i] + s[j]) & 0xff])
    return bytes(out)

# 1) Verify CRC32-masked outputs of all four 8B blocks (3x VMP + 1x native) in tid11760
def verify_vmp_blocks():
    b0_in = bytes.fromhex("7f7c3c6d514706ff")
    p0 = [6, 2, 4, 7, 1, 0, 5, 3]
    b0_perm = bytes(b0_in[i] for i in p0)
    k0 = zlib.crc32(b0_perm) & 0xff
    assert bytes(b ^ k0 for b in b0_perm).hex() == "7e44298704073f15"

    b1_in = bytes.fromhex("ea726916219bf7d7")
    k1 = zlib.crc32(b1_in) & 0xff
    assert bytes(b ^ k1 for b in b1_in).hex() == "df475c2314aec2e2"

    b2_in = bytes.fromhex("9d5a217d36c0a978")
    p2 = [7, 5, 6, 4, 0, 3, 2, 1]
    k2 = zlib.crc32(bytes(b2_in[i] for i in p2)) & 0xff
    m2 = [0x49, 0x49, 0xc3, 0xc3, 0x5d, 0x5d, 0xe4, 0xe4]
    assert bytes(b2_in[i] ^ k2 ^ m2[i] for i in range(8)).hex() == "60a7560adf29f928"

    b3_in = bytes.fromhex("7abc06c740db7731")
    k3 = zlib.crc32(b3_in) & 0xff
    m3 = [0x24, 0x24, 0x53, 0x53, 0x71, 0x71, 0xa9, 0xa9]
    assert bytes(b3_in[i] ^ k3 ^ m3[i] for i in range(8)).hex() == "8a4c8140e57e0a4c"

# 2) Verify runtime string decryption ROR32(word ^ 0xdeadbeef, 23)
def verify_str_cipher():
    ror32 = lambda v, r: ((v >> r) | (v << (32 - r))) & 0xffffffff
    words = [0x79049ff9, 0x740aa84e, 0x74ad9ccb]
    plain = b"".join(ror32(w ^ 0xdeadbeef, 23).to_bytes(4, "little") for w in words)
    assert plain == b"O-BRUC-NTID\x00"

# 3) Verify e-commerce hit1 90B outer envelope + dynamic xor_mask unpacking
def verify_hit1_envelope():
    b64 = "q+8BAQEAAwkAAQAAAAJOzGsbAAAAQAdKJYgtwotxIDapl9fmWllropgYLqDlT9Dy0NeqgZc2cJlcZC2szhCuGRSvu5Rat3bggZKGaaixwZDwe9IM9DbiE6Nf"
    raw = base64.b64decode(b64)
    assert raw[:2] == b"\xab\xef" and zlib.crc32(raw[:86]) == struct.unpack_from(">I", raw, 86)[0]
    xor_mask = zlib.crc32(raw[10:18]) & 0xff
    key = hashlib.sha256(raw[10:18]).digest()[2:18]
    pt64 = rc4(key, bytes(b ^ xor_mask for b in raw[22:86]))
    assert xor_mask == 0xa3
    assert struct.unpack_from(">I", pt64, 48)[0] == 2     # seq
    assert struct.unpack_from(">H", pt64, 60)[0] == 729   # query len
    assert struct.unpack_from(">H", pt64, 62)[0] == 2     # mode

verify_vmp_blocks()
verify_str_cipher()
verify_hit1_envelope()
```

### 2.6 From Dynamic to Static: Mapping the Unexecuted Attack Surface from Single-Point Clues

Dynamic tracing inevitably leaves dormant business branches unexecuted—such as active risk-telemetry uploads, high-risk checkout flows, or server-pushed bytecode. Rather than manually reading thousands of functions across a 1.45 MB stripped binary, we use the concrete fingerprints proven in our trace as "keys" to sweep the entire ELF offline.

#### 1\. Sweeping 333 Decryption Stubs from the 0xdeadbeef Fingerprint

Having observed `ROR32(word ^ 0xdeadbeef, 23)` inside `lite_sign`, scanning `.text` for `mov/movk` sequences loading `0xdeadbeef` uncovers **333 string decryption stubs** (invoked at 1,099+ call sites), falling into three sibling 32-bit word ciphers:

-   **Variant A (ROR32)**: `ROR32(word ^ 0xdeadbeef, 23)` (decrypts `O-BRUC-NTID`, `OEC-CS-EGL`, `X-TTS-CSID`, `X-BD-KMSV`);
-   **Variant B (LCG Stream, `+0xdc734`)**: `state = state * 0x08088405 + 1`, `word ^ state` (decrypts `oec-cs-si-b`, `X-BD-CLIENT-KEY`, `X-OECSEC-MODE`);
-   **Variant C (CBC-XOR Chain, `+0x127fd8` / `+0xdf808`)**: `plain[i] = cipher[i] ^ prev_cipher ^ 0xdeadbeef` (decrypts `"oec_vm_sign_default"`, `"entry"`, `"4000"`, and fallback key `"69da3f9275afab84"`).

Applying Variant A across the entire `.rodata` section (`+0x244a0..+0x37333`) with a 4-byte sliding window recovers **477 hidden strings** completely invisible to `strings` in a dozen lines of Python:

```python
import struct, re

# Offline batch sweep of .rodata using the ROR32 rule extracted from dynamic traces
ror32 = lambda v, r: ((v >> r) | (v << (32 - r))) & 0xffffffff
ro = open("liboecsec_ov.so", "rb").read()[0x244a0 : 0x244a0 + 0x12e93]
dec = b"".join(
    struct.pack("<I", ror32(struct.unpack_from("<I", ro, i)[0] ^ 0xdeadbeef, 23))
    for i in range(0, len(ro) - 3, 4)
)
for m in re.finditer(rb"[ -~]{6,}", dec):
    print(f"+0x{0x244a0 + m.start():05x}: {m.group().decode()}")
```

#### 2\. Reconstructing the Full Library Blueprint via Cross-References

Combining those decrypted `.rodata` offsets with three lightweight static cross-reference passes (string xrefs, `bl +0x75a60` VMP entry xrefs, and `.init_array` factory xrefs) maps out every dormant subsystem in minutes:

-   **Division of Labor Across Four Parallel Header Families**: (1) `O-BRUC-NTID` (`+0xd5b40 → +0xfdda8`, lightweight Native + VMP signing); (2) `OEC-CS-EGL` / `oec-cs-si-b` (37-byte shift-encoded UUID v4 input + `"1"→"2"` channel state marker); (3) `X-TTS-CSID` (`CSModuleID=7`, `+0x1264b0` lazily decrypting `"oec_vm_sign_default"` / `"entry"`, bridging an embedded **Navi WebAssembly/WASI runtime** with VMP entry points `+0xf781c` / `+0xf7ab4` for hot-pushed signing logic); and (4) `X-BD-CLIENT-KEY` / `X-BD-KMSV` (`"4000"`) / `X-OECSEC-MODE` (initialized at `+0xdc43c`, routed via AB branch `+0xddedc` into `+0x11d9f0` `AES-128-GCM` / `AES-192-ECB` payload encryption).
-   **19 VMP Call Sites & 5 `CSModuleID` Factories**: Across the entire binary, `+0x75a60` is invoked from 19 `bl` sites (`lite_sign` accounts for just 3; the remaining 16 guard anti-analysis self-checks at `+0xd0354`, the `X-TTS-CSID` signing cluster, and crypto helper routines). Within the 172 `.init_array` constructors, 5 invoke `GECCS0_SubstringManager2::cs_indexOf` to register `CSModuleID = 1, 2, 3, 6, 7`.
-   **Telemetry Attack Surface & Embedded WASM Runtime**: Batch-decrypted Protobuf descriptors (`CSRiskInfoRequest`, etc.) span hardware Key Attestation / Knox / Widevine checks, anti-hooking & integrity verification (`libcHash`, `/proc/self/maps`), accessibility/auto-clicker detection, and multi-OEM reflection probes—while `.rodata +0x244a0` houses a complete Navi WASM/WASI runtime (with 200+ libc/OS host-bridge imports) designed to execute cloud-updated heavy risk logic.

* * *

## 3\. Sample 2: Dissecting libmetasec_ov.so

### 3.1 Module Assembly, Architecture & Filtered Single-Entry Capture

Next, let's examine the static ELF profile of `libmetasec_ov.so`:

-   **Basic Attributes**: 2,082,448 bytes, AArch64 ELF64, `stripped`, `BIND_NOW` enabled, GNU Build-ID `51c401d0cb66bd1d82c8c1e0ad8e6017617a6407` (`sha256: ef69ccf6…`), with a 1,393,312-byte `.text` section and a 144,630-byte `.rodata` section.
-   **Dynamic Dependencies (`DT_NEEDED`)**: `liblog.so`, `libnpth_dl.so`, `libm.so`, `libc++_shared.so`, `libdl.so`, `libc.so`. Unlike `liboecsec_ov.so` 's tight Cronet coupling, `libmetasec_ov.so` registers no native network-stack callbacks; every operation is driven from Java over JNI.
-   **Export Table & Static Self-Registration**: Both `.comment` and `.symtab` are stripped. Aside from `JNI_OnLoad` (`+0x4f1b0`), `.dynsym` exposes only 11 standard C++ vtable and section-boundary symbols. A 1,184-byte `.init_array` (`+0x1e4ac0`) runs **148 static constructors** at load time to assemble internal command dispatch tables and state machines.
-   **Single-Entry Routing & Defensive Posture**: Initialization, on-device environment collection, and HTTP "TT Four-Gods" header generation (`X-Gorgon` / `X-Khronos` / `X-Argus` / `X-Ladon`) all share a single JNI command dispatcher at **`+0x120be0`**, routed by `cmd_id` in `W2`. Internally, the binary deploys 189 inline `SVC #0` instructions and 148 distributed `br X15` virtual-instruction dispatch tails—and its entire 1.39 MB `.text` section contains **zero native ARM64 `ROR` or `EXTR` instructions**, forcing every cipher rotation into either the custom VM or expanded shift-OR trees.

#### Overall Architecture of libmetasec_ov.so

![Figure 6: Overall module topology and four-header signing architecture of libmetasec\_ov.so](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/330769855a397ef1.png) *Figure 6: Overall module topology and four-header signing architecture of `libmetasec_ov.so`*

#### Filtered Single-Entry Capture Configuration

Because `+0x120be0` is hammered during cold start by high-frequency initialization and config-polling commands (`0x04000001`), naive unfiltered tracing quickly exhausts `max_hits` and drowns out actual signing traffic. In `runidbg-zygisk 0.6.0`, combining entry-register predicates (`filter`), per-command deduplication (`unique_reg`), and hot-switched probe mode (`mode: "probe"` driven via `scripts/zygisk-trace.sh`) drops repetitive initialization noise right at the hook prologue and records only distinct target commands:

```json
{
  "package_name": "com.example.target",
  "target_libs": ["libmetasec_ov.so"],
  "auto_include_app_deps": true,
  "start_paused": true,
  "hooks": [
    {
      "lib": "libmetasec_ov.so",
      "offset": "0x120be0",
      "backend": "qbdi",
      "filter": "w2 != 0x04000001",
      "unique_reg": "w2",
      "max_hits": 40,
      "mode": "probe"
    }
  ],
  "trace_level": "full",
  "max_insns": 2500000,
  "error_fallback": "native",
  "shadow_return": true,
  "stealth": true
}
```

On-device triage by `cmd_id` quickly isolates the active execution paths. For full four-header signing—which spans 4.24 million instructions per invocation—we pair our on-device captures with multi-timestamp full traces (`x4.trace`, `argus.trace`, `argus2.trace`) recorded against the exact same `.so` binary (`sha256: ef69ccf6…`) under `runidbg 0.6.0`, linking live device ground truth directly to controlled timestamp differential analysis.

### 3.2 Macro Triage, Cryptographic Windows & Four-Header Interval Localization

Running `runidbg-cli triage` alongside `regs --at 0` classifies on-device `+0x120be0` traffic into three primary execution paths:

| Path Category | Entry / `cmd_id` | Insns | Key External Events / Cryptographic Signatures |
| --- | --- | --- | --- |
| Init & Config Loading | `+0x120be0` (`0x04000001`) | 863,861 | `MD5`, `TEA/XTEA`, `SHA-1`, `RC4` |
| Device Telemetry & Upload | `+0x120be0` (`0x02000002`) | ~147,000 | 7× inline `SVC #0`, `MD5 ×2`, `RC4`, `SHA-1`, `TEA/XTEA` |
| Full Four-Header Signing (`x4.trace`) | `+0x120be0` → `+0x8bae0` | 4,243,748 | 43 crypto windows (`SM3`, `Simon-128`, `AES-256-CBC`, variant `RC4`, distributed VM) |

Running `runidbg-cli crypto-scan` on `x4.trace` (4,243,748 instructions plus 797,951 memory-access extension records) pinpoints all **43 cryptographic windows** in one pass, with every function offset matching on-device traces:

```bash
$ runidbg-cli crypto-scan x4.trace
# Crypto Signature Scan: total_insns=4243748 | matched_windows=43 (core windows excerpted)
  MD5              [#0146790..#0157892] pc=+0x164f90 hits=47   | in=[0x500056c0[1093B]]
  SM3              [#0388956..#0455701] pc=+0xa28e8  hits=2643 | consts=[0x7380166f, 0x79cc4519, ...]
  SHA-1            [#1106284..#1109300] pc=+0x16773c hits=13   | consts=[0x5a827999, 0x6ed9eba1, ...]
  RC4 (256B-State) [#1106380..#1123041] pc=+0x167668 hits=1134 | in=[0x500067a4[281B], 0x401a7e70[256B]]
  SM3              [#1781685..#1789588] pc=+0xa28e8  hits=307  | in=[0x500065c0[68B]]
  Simon-128        [#1836327..#1838071] pc=+0x9ca2c  hits=2    | consts=[0x046d678b, 0x3dc94c3a]
  AES              [#3997395..#3998913] pc=+0x163078 hits=7    | consts=[0xc66363a5, 0xf67b7b8d]
  MD5              [#4108266..#4108398] pc=+0x164f90 hits=14   | in=[0x50005660[8B]]
```

| Primitive | Function Offset | On-Device vs. Full Trace | Role in Pipeline |
| --- | --- | --- | --- |
| `MD5` | `+0x164f90` | Identical | `query` digest (`X-Gorgon`) & `prefix\|aid` round-key schedule (`X-Ladon`) |
| `TEA/XTEA` | `+0x15bea0` / `+0x15c170` | Identical | Internal configuration & parameter obfuscation |
| `SHA-1` | `+0x16773c` | Identical | Environment & context hashing |
| `RC4` | `+0x167668` / `+0x9a774` | Identical | State-stream cipher / `X-Gorgon` missing-writeback RC4 variant |
| `SM3` | `+0xa28e8` | Signing path only | `X-Argus` key & message digests (3 windows) |
| `Simon-128` | `+0x9ca2c` / `+0x9cae4` | Signing path only | Shared 8B PRNG / `X-Argus` keystream expansion |
| `AES-256-CBC` | `+0x1637bc` / `+0x163078` | Signing path only | `X-Argus` 288B plaintext encryption (4× T-Tables `@ +0x1a5a54..+0x1a6654`) |

Next, combining `runidbg-cli calltree x4.trace --max-depth 7 --min-insns 15000` with `search --ascii` on the four emitted header strings (`"8404"`, `"Th7gB6b5"`, `"e9G0o6fI"`) partitions all 4.24 million instructions into four non-overlapping signing pipelines—all orchestrated by `+0x8bae0` via indirect trampoline `+0x184944`:

```css
[#0000000..#4243747]  +0x120be0 -> +0x120d90 -> +0x5ef48 -> +0xa1c54 -> +0x8bae0
  ├── [#0146260..#0255461]   109,202 insns ( 2.6%)  +0x9b64c   X-Gorgon  (#248112 emits "8404...")
  ├── [#0310885..#0313747]     2,863 insns ( 0.1%)  +0x9c320   X-Khronos (decimal Unix timestamp)
  ├── [#0348809..#4052719] 3,703,911 insns (87.3%)  +0x97eb8   X-Argus   (#4010220 emits "e9G0o6fI...")
  └── [#4052720..#4242263]   189,543 insns ( 4.5%)  +0x53fec   X-Ladon   (#4221094 emits "Th7gB6b5...")
```

Before diving into individual ciphers, two quick commands establish static key material and request-parameter provenance:

1.  **Cross-Run Constant Verification (`mem`)**: Dumping the 288-byte RC4 input buffer via `runidbg-cli mem` in both on-device `hit9` (`0x7a44f6f714`) and offline `x4.trace` (captured at different timestamps) yields identical bytes starting with `e0 58 a7 7e 81 6f 3f 48 24 bc 1c db e1 c3 64 ba …` —proving it is static key material rather than a per-request dynamic value.
2.  **Pulling the `aid` Dependency Chain via Backward `taint`**: Running backward taint on the on-device RC4 output buffer (`0x785737ec20`) immediately surfaces `aid` entering the cipher stream after an endianness byte-swap (`rev`), without reading a single line of flattened control flow:
    
    ```bash
    $ runidbg-cli taint hit9.rtrace --mode backward --addr 0x785737ec20 --len 16 --at 215666
    # Offline Taint Analysis (backward) | seed: mem[0x785737ec20+16] | anchor: #215666 | hits: 2512
      #200889 pc=+0x166534 [alu] rev w6, w11   | [X11] -> [X6]  = 0x87dc923c
      #200895 pc=+0x16654c [alu] rev w22, w2   | [X2]  -> [X22] = 0x31323333   <- "1233" (aid)
      #200901 pc=+0x166564 [alu] mov w11, w22  | [X22] -> [X11] = 0x31323333
    ```
    

### 3.3 Shared Primitives & Tweaked Cipher Proof: Simon-128 & X-Gorgon

The output formats and wire lengths of the "TT Four-Gods" headers are summarized below:

| Header | Wire Length | Encoding | Wire Structure |
| --- | --- | --- | --- |
| `X-Khronos` | 10  | Decimal ASCII timestamp | Raw Unix epoch seconds (`+0x9c320`) |
| `X-Gorgon` | 52  | 26-byte hex string | `84 04 ‖ ptr16 ‖ 00 00 ‖ 20B body` (`+0x9b64c`) |
| `X-Ladon` | 48  | 36-byte Base64 | `4B prefix ‖ 32B body` (`+0x53fec` distributed VM) |
| `X-Argus` | 388 | 290-byte Base64 | `2B header ‖ AES-256-CBC(288B plaintext)` (`+0x97eb8` + distributed VM) |

#### 1\. Shared Foundation: MD5(query) & the Simon-128 8B PRNG (+0x9ca2c)

Aside from `X-Khronos`, the other three headers share two foundational primitives: `MD5(query)` (computed strictly over the URL query string, excluding scheme, host, and path) and an 8-byte Simon-128 key-schedule / PRNG recurrence at `+0x9ca2c`. `crypto-scan` already flagged the Simon-128 constant `0x3dc94c3a046d678b` at `#1836327` (`+0x9ca48: movk x24, #0x3dc9, lsl #0x30`). Running `decompile --fold-rodata` directly on a single 8-byte state writeback (`0x500065d0`) lifts the step function cleanly:

```bash
$ runidbg-cli decompile x4.trace --addr 0x500065d0 --len 8 --from-seq 1836325 --at 1836545 --fold-rodata
```

```c
/* slice_insns=57 | dag=154 -> 154 nodes | verify=PASS (bit-exact) */
uint64_t decompiled_slice(const uint8_t *in_0) {
    uint64_t t0 = LOAD64_LE(in_0 + 8) ^ ROTR64(LOAD64_LE(in_0 + 24), 3ULL);
    uint64_t t1 = (t0 ^ (LOAD64_LE(in_0) ^ 0xfffffffffffffffdULL)) ^ ROTR64(t0, 1ULL);
    return t1; // in_0 @ 0x707fd9c0 | expected_output = 0x36b5905700c6c63 | verified = Some(true)
}
```

Pairing that expression with the loop bit-extraction instructions at `+0x9ca68..+0x9ca78` (`lsr x10, x24, (i % 62); and w10, w10, #1; orr x10, x10, #0xfffffffffffffffc` —which evaluates to `0xfffffffffffffffd` at `i = 0`) recovers the exact 8-byte PRNG recurrence:

```python
bit  = (0x3dc94c3a046d678b >> (i % 62)) & 1
mask = 0xFFFFFFFFFFFFFFFC | bit
t    = s1 ^ ror64(s3, 3)
s3_n = (s0 ^ mask ^ t) ^ ror64(t, 1)
# Emits s1 (8-byte little-endian) and shifts the 4-word state window left by one word
```

Each header consumes these shared primitives differently: `X-Gorgon` takes only `MD5(query)[:4]` to seed its 20-byte plaintext; `X-Ladon` draws `rand[10]` as its 4-byte prefix and hashes `prefix ‖ aid` through MD5 again to expand a 68-word round-key table; `X-Argus` bypasses MD5 for message hashing in favor of SM3 while drawing more than a dozen PRNG words (`rand[2..9]`, etc.).

#### 2\. X-Gorgon (+0x9b64c): Pinpointing Missing-Writeback RC4 via dump + Decompiling Post-Encryption Bit Transforms

Searching for writes matching the final ciphertext bytes (`search --bytes b6098172a8d69f5e --only-writes`) locates the 20-byte ciphertext body at `0x50005406` (inside the 26-byte frame at `0x50005400`: `84 04 ‖ ptr16(2B LE) ‖ 00 00 ‖ 20B body`). Pulling the write history of `0x50005406` via `search --addr 0x50005406 --len 4 --only-writes` lays out the entire three-stage in-place transformation pipeline:

![Figure 7: Three-stage in-place transformation pipeline of the 20-byte X-Gorgon body](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f0a9e6c03b28ebe5.png) *Figure 7: Three-stage in-place transformation pipeline of the 20-byte `X-Gorgon` body*

```css
#242944..#242956 [+0x17d494] Write 20B initial plaintext: [f6 f0 cd 9f ...] = MD5(query)[:4] || 0x00*8 || 20 04 03 05 || khronos_be32
#243062..#243302 [+0x9a7d8]  Write variant RC4 output:   [6b 0c 87 2e ...]
#244705          [+0x9ab88]  In-place rewrite 0x50005406: 0x6b -> 0xb6 (nibble_swap)
#244748          [+0x9ac48]  In-place rewrite 0x50005406: 0xb6 -> 0xba (^ 0x0c)
#244826          [+0x9af1c]  In-place rewrite 0x50005406: 0xba -> 0xb6 (bit-reverse ^ 0xeb)
```

1.  **Pinpointing the Missing-Writeback RC4 Tweak (`dump --seq-range 243052..243062`)**:
    
    ```
    #243053 [+0x9a7b4]: ldrb w10, [x28, x9]   ; w10 = S[j] (0x75)
    #243054 [+0x9a7b8]: strb w10, [x28, x8]   ; S[i] = S[j]
    #243055 [+0x9a7bc]: strb w10, [x28, x9]   ; S[j] = S[j]  <-- stores w10 again! Missing old S[i] writeback
    #243058 [+0x9a7c8]: add  w8, w8, w10      ; idx = (S[i] + S[j]) & 0xff
    #243061 [+0x9a7d4]: eor  w8, w8, w9       ; 0x9d ^ 0xf6 = 0x6b
    ```
    
    In both KSA and PRGA, standard RC4's `swap(S[i], S[j])` degenerates into a one-way overwrite `S[i] = S[j]` —two back-to-back `strb w10` instructions nail down the exact custom cipher mutation immediately.
    
2.  **One-Command Decompilation of the Three Post-Encryption Bit Passes (`decompile --fold-rodata`)**:
    
    ```bash
    $ runidbg-cli decompile x4.trace --addr 0x50005406 --len 1 --from-seq 244650 --at 244850 --fold-rodata
    ```
    
    ```c
    /* slice_insns=23 | dag=43 -> 38 nodes | verify=PASS (bit-exact) */
    uint8_t decompiled_slice(const uint8_t *in_0, uint64_t arg_x26) {
        uint32_t t0 = (uint32_t)(uint8_t)((uint32_t)in_0[1] ^ (uint32_t)(uint8_t)(((uint32_t)in_0[0] >> 4u) | ((uint32_t)in_0[0] << 4u)));
        uint32_t t1 = ((t0 << 1u) & 0xffffffaau) | ((t0 >> 1u) & 0x55u);
        uint32_t t2 = ((t1 << 2u) & 0xffffffcfu) | ((t1 >> 2u) & 0x33u);
        return (uint8_t)((uint32_t)arg_x26 ^ (((t2 >> 4u) & 0xfu) | (t2 << 4u)));
    }
    /* in_0 = [6b 0c], arg_x26 = 0xffffffeb -> expected = 0xb6, evaluated = 0xb6, verified = Some(true) */
    ```
    
    Four lines of bit-exact C directly reveal `buf[i] = F(nibble_swap(buf[i]) ^ buf[(i + 1) % 20]) ^ 0xEB` —where masks `0xAA/0x55`, `0xCC/0x33`, and the final nibble swap combine into classic 8-bit reversal `F(b)`, with the last byte (`i = 19`) wrapping around to XOR against the *already-transformed* `buf[0]`.
    

### 3.4 Distributed Custom VM Teardown & Single-Round Penetration (X-Ladon & X-Argus)

Both `X-Ladon` 's 34-round block cipher and `X-Argus` 's 72-round ARX72 transform execute inside `libmetasec_ov.so` 's built-in distributed register virtual machine. Unlike `liboecsec_ov.so` 's centralized 41 KiB two-level interpreter, this VM scatters indirect `br X15` dispatch tails at the end of **148 distinct handlers** across `.text`, making static CFG reconstruction miserable. Yet clustering dispatchers by their shared bytecode PC slot via `vm --merge-by-bcmem` and slicing a single cipher round lays bare both the VM architecture and the underlying block ciphers:

![Figure 8: Distributed br X15 custom VM architecture and dual-path round penetration in libmetasec\_ov.so](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/05529c88f1784a6f.png) *Figure 8: Distributed `br X15` custom VM architecture and dual-path round penetration in `libmetasec_ov.so`*

#### 1\. Merging Distributed Dispatchers, Virtual ISA & Core Opcode Map

First, we run `runidbg-cli vm --merge-by-bcmem` across the `X-Ladon` execution window (`#4110000..#4170000`):

```bash
$ runidbg-cli vm x4.trace --seq-range 4110000..4170000 --merge-by-bcmem --limit 5
# Merged distributed dispatchers (5): +0x53fec, +0x5531c, +0x5a32c, +0x5c4b0, +0x5d7dc
# Bytecode PC memory slot: 0x00000000707fe4c0
# Auto-recommended regfile: --base-reg X25 --reg-size 8 (1122 indexed handler memory hits)
  handler=+0x56bfc | hits=68 | bc_step=[+4B×34, +8B×34]   <- 2 × 16B blocks × 34 rounds
```

A single command merges all 5 active `br X15` dispatch tails, locks onto `X25` as the 32×64-bit virtual register file base (8 bytes per slot), and surfaces the `2 × 34` round loop cadence. Sampling the 32-bit bytecode word `w11` alongside target `x15` at `+0x53fec` reveals a bitfield encoding closely related to `liboecsec_ov.so`, flattened into a single-level dispatch table:

```haskell
31     27 26     22 21     17 16     12 11      6 5       0
+--------+---------+---------+---------+---------+---------+
| f4 (5) | f3 (5)  | f2 (5)  | f1 (5)  | opcode  | aux/tag |
+--------+---------+---------+---------+---------+---------+
  >> 27    [26:22]   [21:17]   [16:12]   [11:6]    [5:0]
```

Across the entire signing trace, 23 unique 6-bit opcodes execute. The core arithmetic, memory, comparison, and rotation handlers map out as follows:

| Opcode | Handler Offset | Mnemonic | Semantics (Register File `R[0..31] @ X25`) |
| --- | --- | --- | --- |
| `4` / `8` / `25` / `28` / `43` | `+0x541d8` / `+0x54338` / `+0x5406c` / `+0x547b0` / `+0x54f4c` | `ASR` / `LSL` / `LSR` | 32/64-bit arithmetic and logical shifts |
| `12` / `15` / `27` | `+0x56cd8` / `+0x56ca8` / `+0x56f74` | `JMP` / `LOADPC` / `MOV` | Conditional branch, read `vm_pc + 4`, register move |
| `19` / `42` / `45` / `50` | `+0x57560` / `+0x55228` / `+0x55788` / `+0x55a34` | `MUL` / `ADD` / `ADD32` / `SUB` | 64-bit low multiply and 64/32-bit add/subtract |
| `20` / `21` / `32` / `49` | `+0x56968` / `+0x56afc` / `+0x56834` / `+0x56bfc` | `OR` / `AND` / `XOR` | 64-bit bitwise logic (`+0x56bfc` is the 68-hit `X-Ladon` node) |
| `36` / `55` | `+0x57174` / `+0x54e4c` | `LOADST` / `LOAD` | Stack-slot load & indexed table load `mem[R[f2] << 3]` |
| `6` / `60` | `+0x56738` / `+0x565ac` | `SLT` | Unsigned / signed set-less-than comparison |
| `63` | `+0x54a24` | `ROT` | Branches on `tbnz w11, #0x1b` between `ROL` and `ROR(32 + f2)` |

#### 2\. X-Ladon: One-Line Penetration of 34-Round Speck-128 by Slicing a Single Round

Once the VM loop cadence is clear, there is zero need to disassemble full bytecode programs. Searching writes of the final ciphertext block (`search --bytes a6f940e64aa2f8c6 --only-writes`) pinpoints the last four round writebacks to `0x707fe4e8`, spaced at an exact stride of 1,377 native instructions per round (`#4165268 → #4166645 → #4168022 → #4169399`). Bounding `decompile --fold-rodata` to just the final round (`[#4168023..#4169410]`) slices straight through 1,377 VM interpreter instructions and emits a one-line **Speck-128** round equation:

```bash
$ runidbg-cli decompile x4.trace --addr 0x707fe4e8 --len 8 --from-seq 4168023 --at 4169410 --fold-rodata
```

```c
/* slice_insns=75 | dag=50 -> 47 nodes | verify=PASS (bit-exact) */
uint64_t decompiled_slice(const uint8_t *in_0, const uint64_t *sbox_0) {
    uint64_t t0 = sbox_0[4u];
    return ((ROTR64(sbox_0[6u], 8ULL) + t0) ^ LOAD64_LE(in_0)) ^ ROTR64(t0, 0x3dULL);
}
/* in_0 @ 0x707fe788 (8B) = tab[33]
 * sbox_0 @ 0x707fe4c8 (8B/elem) = virtual register file: [4]=r4, [6]=r6
 * expected_output = 0xc6f8a24ae640f9a6 | evaluated_output = 0xc6f8a24ae640f9a6 | verified = Some(true) */
```

Noting that `ROTR64(t0, 0x3d)` is `ROL64(r4, 3)`, the complete per-round state update is standard Speck-128/256:

-   `r6' = tab[k] ^ ((ror64(r6, 8) + r4) & M64)`
-   `r4' = rol64(r4, 3) ^ r6'`

The 4-byte wire prefix comes from the 11th PRNG output word (`rand[10]`). Meanwhile, the 68-entry round key table `tab[0..67]` is expanded via the same Speck round recurrence `(ror(s[1], 8) + s[0]) ^ k` / `ror(s[0], 61)` —seeded from the **32-byte lowercase ASCII hex string** of `MD5(prefix ‖ aid)` (dumping `+0x164f90` 's output buffer with `mem` confirms every byte falls in `0x30..0x66`, *not* the raw 16-byte digest!). The 32-byte plaintext encrypted across two 16-byte ECB blocks is PKCS#7-padded `f"{khronos}-{f6}-{aid}"`.

#### 3\. X-Argus VM Region: VM-Exit Discovery & the Invertible ARX72 Channel

Running the exact same `vm --merge-by-bcmem` command across `X-Argus` 's massive 2.15-million-instruction VM span (`#1840000..#2200000`) immediately exposes its structure:

```bash
$ runidbg-cli vm x4.trace --seq-range 1840000..2200000 --merge-by-bcmem --limit 5
# Merged distributed dispatchers (3): +0x53fec, +0x56ca4, +0x5c4b0
# Bytecode PC memory slot: 0x00000000707fd8e0 | Auto-recommended regfile: --base-reg X25 --reg-size 8 (8523 hits)
## 4. VM-Exit External Native Call Summary (across all 3355 VM steps)
  +0x9cae4  x3 | sample: (0x500065b0, 0x50006a30, 0x50006c40)
```

Two critical facts jump right out: (1) `X-Argus` reuses the exact same `X25` virtual register file and `+0x53fec` distributed interpreter as `X-Ladon`, and (2) `vm` automatically catches three **VM-Exit** transitions out to native function `+0x9cae4` (Simon-128 key expansion, which generates the 568-byte round-injection stream `W`).

Slicing the 72-round ARX72 block transform inside the VM reveals that every round satisfies `new_R6 = new_R5 = old_R7`, making the entire 72-round cipher strictly invertible:

```python
R7 = R5_next
R5 = R7_next ^ W[i] ^ g(R7)   # g depends solely on R7
R6 = R7
```

That algebraic invertibility gives us a lossless decryption oracle: we can invert any 256-byte VM-emitted `body` straight back into the exact 240-byte serialized protobuf `msg` assembled by the library—completely bypassing millions of obfuscated serialization instructions.

### 3.5 Multi-Timestamp Diffing, Time-Derived Field Solving & Offline Proof (X-Argus)

#### 1\. Prerequisite Key-Derivation Chain: Triple SM3 Digests & Split-Half MD5 K/IV

Just as Section 2.5 began by tracing `setLiteTokenInfoNative` 's key provisioning, we first trace the 32-byte master key material `P` (held on the stack at `0x707fd920` and `memcpy` 'd to `0x500050e0` and `0x50005c90`) using `search --pc` and `mem`. Across the trace, inputs and outputs of `+0x164f90` (MD5) and `+0xa25cc` / `+0xa30f4` (SM3 finalize/update) line up cleanly:

| Derivation Node | Function & Call Index | Input Material | Measured Output (32B / 16B) | Downstream Role |
| --- | --- | --- | --- | --- |
| `SM3 #1` | `+0xa25cc` (`n=1`) | 129B request `query` | `b7eeb7d0…33298fa7` | URL query digest |
| `SM3 #2` | `+0xa25cc` (`n=2`) | 16 zero bytes `0x00 * 16` | `106e34a2…620ae6e8` | Empty POST body digest |
| `SM3 #3` | `+0xa25cc` (`n=3`) | 68B `P ‖ 17d35860 ‖ P` | `2b722a74…4d32e5a0` | `d3`, fed into Simon-128 to expand 568B keystream `W` |
| `K_argus` | `+0x164f90` (`#14`) | `P[0:16]` (`c02f250f…8d292a8b`) | `8252970d959b06db102e17d85c0ec1af` | Lower half of `X-Argus` AES-256 key |
| `IV_argus` | `+0x164f90` (`#15`) | `P[16:32]` (`74169aba…b5198163`) | `4d207ea37a419f7d622f81c6a2f53594` | `X-Argus` AES-256-CBC initialization vector |

All three SM3 outputs match the GB/T 32907 standard bit-for-bit, confirming standard SM3 rather than SHA-256 or a tweaked compression function; immediately afterward, the 16th MD5 invocation hashes `b4a9380e || "1233"`, linking `X-Ladon` 's 4-byte PRNG prefix and `aid` into the same execution pass.

#### 2\. The Six-Stage X-Argus Signing Pipeline (+0x97eb8)

![Figure 9: The six-stage X-Argus signing pipeline](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/549314212fff5611.png) *Figure 9: The six-stage `X-Argus` signing pipeline*

| Stage | Operation | Size (B) | `runidbg 0.6.0` Trace Anchor |
| --- | --- | --- | --- |
| 1   | `msg`: Protobuf serialized from device telemetry & timestamps | 240 | Post `#1781685` SM3 & `#1836327` Simon-128 |
| 2   | `body = ARX72(msg)` with round-injection stream `W = f(P, t)` | 256 | `#1840796..#3990000` distributed VM (`+0x53fec`) |
| 3   | `payload = reverse(0x00×8 ‖ body) XOR mask(t)` | 264 | `#3990000..#3994070` assembled into 288B buffer |
| 4   | `plaintext = prefix(9) ‖ payload ‖ tail(15)` | 288 | `#3994241..#3994487` writes trailer `0x0d` & checksum byte `x` |
| 5   | `blob = header(2) ‖ AES-256-CBC(plaintext)` | 290 | `#3995281` `+0x1637bc(X0=keysched, X1=pt, X3=0x120)` |
| 6   | `X-Argus = base64(blob)` | 388 | `#4010220` `+0x152abc` emits Base64 string |

#### 3\. Carving the 288B Plaintext Skeleton via Multi-Timestamp batch-diff & Decompiling the Tail Checksum

Locating the AES-256-CBC wrapper via `search --pc libmetasec_ov.so+0x1637bc` lands at `#3995281`, where `regs --at 3995281` reads `X0 = 0x707fd750` (expanded round keys), `X1 = 0x50006910` (288-byte plaintext), and `X3 = 0x120` (288). Running `batch-diff` across three traces recorded at distinct timestamps (`argus.trace`, `argus2.trace`, and `x4.trace`) carves out the envelope framing automatically:

```bash
$ runidbg-cli batch-diff argus.trace argus2.trace x4.trace \
    --pc 0x401637bc --buf x1:x3 --input --len 288
# Multi-Trace Protocol Diff: samples=3 | align=input | len=288B | CONST=11 | MONO=2 | ENUM=0 | DYN=275
## 2. Protocol Byte Segmentation (Header & Trailer Excerpt)
  +0x00..+0x01 (  1B) [CONST] fixed=[ec]                  <- prefix magic 0xEC
  +0x01..+0x05 (  4B) [DYN  ] dynamic/random/ciphertext   <- rand[9] (4B LE)
  +0x05..+0x06 (  1B) [CONST] fixed=[01]
  +0x06..+0x08 (  2B) [DYN  ] dynamic/random/ciphertext   <- v0, v1
  +0x08..+0x09 (  1B) [CONST] fixed=[18]
  ...
  +0x113..+0x118 ( 5B) [CONST] fixed=[40 00 00 00 01]     <- tail fixed header
  +0x118..+0x11f ( 7B) [DYN  ] dynamic/random/ciphertext  <- includes tail checksum byte x
  +0x11f..+0x120 ( 1B) [CONST] fixed=[0d]                 <- tail end marker 0x0D
```

With the `prefix(9)` and `tail(15)` boundaries isolated in one command, running `decompile --fold-rodata` on the penultimate byte written to `0x50006a2e` at `#3994487` resolves the checksum formula instantly:

```bash
$ runidbg-cli decompile x4.trace --addr 0x50006a2e --len 1 --from-seq 3990000 --at 3995280 --fold-rodata
```

```c
/* slice_insns=25 | dag=61 -> 24 nodes | verify=PASS (bit-exact) */
uint8_t decompiled_slice(const uint8_t *in_0) {
    return (uint8_t)(in_0[0] ^ in_0[1] ^ in_0[2] ^ in_0[3] ^ in_0[4] ^ in_0[5] ^ in_0[6] ^ in_0[7]);
}
/* in_0 = [ec 3d 01 8d 7c 01 10 02] (prefix[:8]) -> expected = 0x32, evaluated = 0x32, verified = Some(true) */
```

That confirms `x = XOR(prefix[:8])`, locking down the entire 288-byte outer plaintext skeleton:

```
prefix = EC ‖ rand[9](4B LE) ‖ 01 ‖ v0 ‖ v1 ‖ 18
tail   = (r8 >> 16)(2B LE) ‖ 40 00 00 00 01 06 1a 6a a8 a3 8c ‖ XOR(prefix[:8]) ‖ 0D
```

#### 4\. Solving the Four Time-Derived Fields in the 240B Protobuf & Multi-Timestamp Debiasing

Inverting ARX72 across multiple timestamps yields the raw 240-byte protobuf `msg`, inside which four black-box fields vary with timestamp `t`. Each falls cleanly to algebraic modeling:

-   **`f31` (GF(2) Affine Map)**: Verifying `f31(a) ^ f31(b) ^ f31(a ^ b) == f31(0)` proves GF(2) linearity; solving a 30-variable linear system across ≥31 timestamps yields `f31_bit[i] = parity(t & MASK[i]) ^ CONST[i]` (`i = 0..29`).
-   **`f34` (Bit Permutation + 4 XOR Terms)**: Driven by `rand_seq(t)[3]`; `out = 1 << 8` combined with 30 single-bit routing wires and 4 multi-bit XOR gates (`58 ← 5^20`, `59 ← 6^21`, `60 ← 7^22`, `61 ← 0^7^23`).
-   **`f35` (Fast/Slow Variable Separation)**: Driven by `rand_seq(t)[4]` overlaid with a 60-second slow-changing quotient `f = (t // 60) & 0x1F` written into `(f << 46) | (f << 58)`. Holding `t` within a single minute solves the fast bit-permutation first; comparing across minute boundaries isolates the slow bits cleanly.
-   **`f36` (Composite Intermediate `x25` + ZigZag)**: Combines `rand[6] ‖ rand[7]` (with 3 bits cleared and a 5-bit self-check permutation inserted into bits `22..26`) with minute quotient `q = t * 1000 // 60000` prior to protobuf ZigZag encoding:
    
    ```python
    init = ((r[6] << 32) | r[7]) & ~((1<<11) | (1<<43) | (1<<55))
    bits = ((init >> 17) ^ ((0x6124FEE993BC0001 & 0xFFFFFFFF) >> 13)) & 0x1F
    x25  = (init & ~0x7C00000) | (bits << 22)
    ```
    
-   **Pinpointing 3 Constant Masks from Time-Invariant Residual XOR Bits**: Across 5 distinct timestamps (`…565 / …566 / …567 / …600 / …700`), our initial algebraic model exhibited a constant `actual ^ predicted` XOR residual at identical bit positions (`f34: [12,13,61,62]`, `f35: [39,59]`, `f36: [25,26,61,62]`). Time-invariant residuals mean the dynamic bit-routing skeleton is 100% exact and only a static XOR mask is missing: XORing `_F34_FIX = 0x6000000000003000`, `_F35_FIX = 0x0800008000000000`, and `_F36_FIX = 0x6000000006000000` jumped full-field agreement from `0/15` straight to **`15/15`**.
-   **Rare 16-Byte Block-Shift Edge Case (`f3` Varint Shrinking to 4 Bytes)**: Sweeping a broad timestamp corpus uncovered a subtle serialization boundary. For the vast majority of timestamps, ZigZag-encoded `f3 >= 2^28`, occupying a 5-byte protobuf varint. The serialized prefix `0x08 ‖ varint(f1, 5B) ‖ 0x10 0x02 ‖ 0x18 ‖ varint(f3, 5B) ‖ 0x22 0x04` then measures `1 + 5 + 2 + 1 + 5 + 2 = 16` bytes—so the initial 16-byte CBC-like block `seed16` ends right before `aid`, making the remaining 240-byte `msg` look as though it starts independently at `aid`. However, on rare timestamps where the top 4 bits of ZigZag `f3` are all zero, its varint shrinks to **4 bytes**, shortening the prefix to **15 bytes**! Because ARX72 slices the continuous serialized stream on strict 16-byte boundaries, the first ASCII byte of `aid` (`'1'`) gets pulled into `seed16[15]`, shifting the entire 240-byte body left by 1 byte (`content = content[1:]`) and adding 1 extra byte of trailing PKCS#7 padding. Catching this boundary proved beyond doubt that `seed16` and the 240-byte `msg` are a single contiguous 256-byte protobuf stream:

![Figure 10: 16-byte ARX72 block alignment shift when f3 varint shrinks from 5 bytes to 4 bytes on rare timestamps](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6adb9c4f2a0e4dad.png) *Figure 10: 16-byte ARX72 block alignment shift when `f3` varint shrinks from 5 bytes to 4 bytes on rare timestamps*

> **Debugging Pitfall (Cross-Call State Illusion Caused by 73-vs-72 Sampling Stride)**: While investigating output differences between two back-to-back calls inside the same process, we initially suspected ARX state chaining across invocations. Re-checking the write-history stride per 16-byte block revealed that each block actually emits **73** state-slot writes (1 initial load + 72 round writebacks) rather than 72—so our fixed-stride sampler had drifted across intra-block rounds and mistaken them for cross-call state! In reality, the discrepancy came entirely from the lower 8 bytes of the IV seed (the `f3` varint inside `seed16`). Always verify exact memory-write strides before hypothesizing hidden global state.

#### 5\. Offline Trace Verification Script (Read-Only Proof)

Mirroring Section 2.5, the standalone Python script below verifies five core transformations extracted from `x4.trace` (Simon-128 single-step PRNG output, `X-Gorgon` post-RC4 bit reversal, `X-Ladon` Round 34 VM Speck-128 update, and `X-Argus` split-half MD5 `K/IV` derivation plus 288-byte tail checksum). Every assertion matches the trace bit-for-bit:

```python
import hashlib

ror64 = lambda v, r: ((v >> r) | (v << (64 - r))) & ((1 << 64) - 1)

# 1) Verify Simon-128 PRNG (+0x9ca2c) single-step recurrence (#1836325 -> #1836545)
def verify_simon_prng_step():
    s0 = int.from_bytes(bytes.fromhex("e00111907f24fe85"), "little")
    s1 = int.from_bytes(bytes.fromhex("174ce1b990ca0da8"), "little")
    s3 = int.from_bytes(bytes.fromhex("e07ded9a4ab30932"), "little")
    bit = (0x3dc94c3a046d678b >> 0) & 1
    mask = 0xfffffffffffffffc | bit
    t = s1 ^ ror64(s3, 3)
    s3_next = (s0 ^ mask ^ t) ^ ror64(t, 1)
    assert s3_next == 0x036b5905700c6c63

# 2) Verify X-Gorgon post-RC4 per-byte bit transform (+0x9ab88..+0x9af1c)
def verify_gorgon_post_transform():
    b0, b1 = 0x6b, 0x0c
    t0 = b1 ^ (((b0 >> 4) | (b0 << 4)) & 0xff)
    t1 = ((t0 << 1) & 0xaa) | ((t0 >> 1) & 0x55)
    t2 = ((t1 << 2) & 0xcc) | ((t1 >> 2) & 0x33)
    out = (((t2 >> 4) & 0x0f) | ((t2 << 4) & 0xf0)) ^ 0xeb
    assert out == 0xb6

# 3) Verify X-Ladon custom VM Round 34 Speck-128 equation (#4168023..#4169410)
def verify_ladon_vm_round():
    r4 = int.from_bytes(bytes.fromhex("82fdc9a9caedb9a6"), "little")
    r6 = int.from_bytes(bytes.fromhex("58df34c6d7f4fc91"), "little")
    k  = int.from_bytes(bytes.fromhex("d2279f29a0267c0c"), "little")
    r6_next = (((ror64(r6, 8) + r4) & ((1 << 64) - 1)) ^ k)
    r4_next = r6_next ^ ror64(r4, 0x3d)
    assert r4_next == 0xc6f8a24ae640f9a6

# 4) Verify X-Argus split-half MD5 K/IV derivation from P and 288B tail checksum byte
def verify_argus_kiv_and_tail():
    p = bytes.fromhex("c02f250f86cc4f198d5706398d292a8b74169aba61affe7cba02e4a3b5198163")
    assert hashlib.md5(p[:16]).hexdigest() == "8252970d959b06db102e17d85c0ec1af"
    assert hashlib.md5(p[16:]).hexdigest() == "4d207ea37a419f7d622f81c6a2f53594"
    x = 0
    for b in bytes.fromhex("ec3d018d7c011002"):
        x ^= b
    assert x == 0x32

verify_simon_prng_step()
verify_gorgon_post_transform()
verify_ladon_vm_round()
verify_argus_kiv_and_tail()
```

### 3.6 From Dynamic to Static: Opcode Fingerprinting & End-to-End Validation

Mirroring our `0xdeadbeef` `.rodata` sweep on `liboecsec_ov.so`, once `libmetasec_ov.so` 's dynamic traits are understood, a 13-line Python script scanning raw 32-bit AArch64 opcodes across the entire 1.39 MB `.text` section (`+0x321d0..+0x186470`) quantifies the full binary's protection surface outside a single signing trace:

```python
import struct

buf = open("libmetasec_ov.so", "rb").read()
text = buf[0x321d0 : 0x321d0 + 0x1542a0]
svcs, br15, rors = [], [], []
for off in range(0, len(text), 4):
    (w,) = struct.unpack_from("<I", text, off)
    if w == 0xd4000001: svcs.append(0x321d0 + off)             # svc #0
    if w == 0xd61f01e0: br15.append(0x321d0 + off)             # br x15 (distributed VM dispatch)
    if (w & 0x7fe0fc00) == 0x13800000: rors.append(0x321d0 + off)
print(f"svc={len(svcs)} br_x15={len(br15)} extr_ror={len(rors)}")
# Measured output: svc=189 br_x15=148 extr_ror=0
```

#### 1\. Full-Library Protection Surface Mapped via Opcode Fingerprints

-   **189 Inline `SVC #0` Sites**: Raw `0xd4000001` instructions span continuously from right next to `JNI_OnLoad` (`+0x4f280`, `+0x4f71c`, `+0x4f780`) through the on-device telemetry commands (`cmd_id = 0x02000002` alone fires 7 inline syscalls per invocation), bypassing `libc` wrappers for direct process and environment probing.
-   **148 Distributed `br X15` Tails & Zero Native `ROR/EXTR` Instructions**: All 148 VM dispatch tails cluster inside `+0x53edc..+0x5e***`, while native rotate instructions across the entire 1.39 MB `.text` equal **0**. That explains why rotation-heavy ciphers like Speck-128 and ARX72 live inside the custom VM (`op=63`) or shift-OR expansions—and why naive static YARA/opcode searches for rotate-heavy crypto loops come up completely empty.
-   **148 `.init_array` Constructors & Single-Entry Command Routing**: Every subsystem self-registers at load time and funnels through `+0x120be0` at runtime—forming an instructive architectural contrast against `liboecsec_ov.so` 's `172 .init_array factories + native Cronet callback` topology.

#### 2\. End-to-End Four-Header Verification Summary

Chaining together every primitive reconstructed across Sections 3.2–3.5 and validating against genuine `libmetasec_ov.so` outputs driven by `runidbg 0.6.0` —including an out-of-sample extrapolated timestamp (`T0 + 17`) never used during modeling—produces 100% bit-exact agreement across all four headers:

| Signature Header | Core Reconstructed Mechanism | Validation Scope | Bit-Exact Result |
| --- | --- | --- | --- |
| `X-Khronos` | Raw decimal Unix timestamp (`+0x9c320`) | Multi-timestamp corpus | 100% match |
| `X-Gorgon` | Missing-writeback RC4 (`+0x9a774`) + bit-reverse `F(b) ^ 0xEB` | 11 vectors + 9 cross-checks | Byte-for-byte match |
| `X-Ladon` | `rand[10]` + MD5 ASCII 68-word schedule + VM 2×34-round Speck-128 | Multi-request trace vectors | Byte-for-byte match |
| `X-Argus` | Split-half MD5 `K/IV` + SM3 + ARX72 VM + 288B `batch-diff` + 4 time fields | 15/15 modeled + `T0+17` extrapolated | 2B header & 288B plaintext identical |

* * *

## 4\. Four Reusable Workflows for Obfuscated ARM64 Binaries

Distilling the investigative sequences and `runidbg 0.6.0` command combinations that worked repeatedly across both `liboecsec_ov.so` and `libmetasec_ov.so` yields four general-purpose playbooks directly applicable to any heavily obfuscated ARM64 library:

### 4.1 Taint Analysis Workflow (Backward Provenance & Forward Tracking)

When a single call executes hundreds of thousands or millions of flattened, junk-laden instructions, following control flow line by line is a trap. Always pivot to dataflow first:

-   **Backward Taint (Where did this output byte come from?)**:
    1.  Locate the output buffer address from logs, packet captures, or `strings`, then run `runidbg-cli search trace.rtrace --addr <out> --only-writes` to pinpoint the final write sequence `end_seq` —simultaneously ruling out stale heap-reuse artifacts (like the trailing `"33"` bytes in `liboecsec_ov.so`);
    2.  Use `calltree` to bracket the enclosing function's `[start_seq..end_seq]` window;
    3.  Run `runidbg-cli taint trace.rtrace --mode backward --addr <out> --len <N> --from-seq <start_seq> --at <end_seq>` to strip away dead control flow and walk true data dependencies back to their origins (e.g., tracing `X28` back to `IEEE_CRC32` and `HLE rand()` in `liboecsec_ov.so`, or pulling out the byte-swapped `aid="1233"` dependency chain in `libmetasec_ov.so`).
-   **Forward Taint (Where did this input or key go?)**:
    1.  When an input or key buffer is known (such as a URL query, `liboecsec_ov.so` 's `"e073aff8ef05a232"`, or `libmetasec_ov.so` 's static key block), find the sequence number `start_seq` where it enters memory via `search --ascii` or `search --bytes`;
    2.  Run `runidbg-cli taint trace.rtrace --mode forward --addr <in> --len <N> --at <start_seq>` to track every `memcpy`, intermediate transform, and final sink buffer that consumes it.

### 4.2 General VMP Handling Workflow (Try Taint Penetration First, Lift ISA Second)

Encountering a custom bytecode VM does *not* mean you should immediately spend a week statically reversing all 60+ handlers. Working from cheapest to deepest saves massive effort:

![Figure 11: General VMP analysis workflow — attempt dynamic taint penetration first, lift VM structure second](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/32febb8385d62263.png) *Figure 11: General VMP analysis workflow — attempt dynamic taint penetration first, lift VM structure second*

1.  **Bracket a Tight Sequence Window**: Use `calltree --min-insns 200` (or `search --only-writes` on round state) to isolate a single VM invocation or a single cipher round `[start_seq..end_seq]`, keeping external PLT indirect jumps out of dispatcher detection.
2.  **Attempt Direct Taint Penetration First**: Run `runidbg-cli decompile --addr <out> --len <N> --from-seq <start> --at <end> --fold-rodata` directly on the VM's output buffer (adding `--verify-trace <ref.rtrace>` whenever a second trace is available so dynamic inputs are never constant-folded). Whether facing `liboecsec_ov.so` 's four 8-byte CRC32-masked transforms or `libmetasec_ov.so` 's 34-round Speck-128 single round, deterministic byte arithmetic slices straight through virtual PCs, encrypted jump tables, and handler opaque predicates into bit-exact C.
3.  **Lift VM Structure Only When Penetration Blocks or Full ISA Documentation Is Needed**: Run `runidbg-cli vm --seq-range <start>..<end> --merge-by-bcmem` to cluster all distributed dispatchers sharing a single `bc_mem` slot and obtain the auto-detected `--base-reg` (`X19` in `liboecsec_ov.so`, `X25` in `libmetasec_ov.so`). Next, `dump` the dispatch sequence to read off opcode bitfields and jump-table decryption slides. Finally, pass `--base-reg` and `--layout` to print virtual-register delta traces and follow VM-Exit sentinels directly to native bridge calls (`+0xfdcbc` → CRC32, `+0x9cae4` → Simon-128 key expansion).

### 4.3 Cryptographic Primitive & Tweaked-Cipher Analysis Workflow

Commercial risk-control libraries almost always combine standard cryptographic primitives with subtle structural tweaks or pre/post-whitening masks. A four-step routine handles both cleanly:

![Figure 12: General workflow for multi-trace cryptographic diffing and custom tweak isolation](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fffc58caa19ea037.png) *Figure 12: General workflow for multi-trace cryptographic diffing and custom tweak isolation*

1.  **Scan for Algorithmic Windows**: Run `runidbg-cli crypto-scan trace.rtrace` (pass `--json` for scripted pipelines) to get exact `[start_seq..end_seq]` bounds and buffer addresses for candidate primitives (SHA-256, MD5, SM3, Simon-128, AES, RC4, table-driven CRC32), pairing `search --pc <mod>+0xoffset` with `regs --at <seq>` to read function entry arguments directly.
2.  **Snapshot Boundary Buffers & Run Multi-Request `batch-diff`**: Dump raw input/output bytes at window boundaries via `runidbg-cli mem --addr <buf> --len <N> --at <seq> --hexdump` and inspect pre/post in-place mutations via `search --only-writes`. Across multiple captured requests, run `runidbg-cli batch-diff` to segment buffers automatically into `CONST / MONO / ENUM / DYN`: in `liboecsec_ov.so`, it instantly separated monotonic `seq` from dynamic `xor_mask`; in `libmetasec_ov.so`, it carved out `X-Argus` 's 288-byte plaintext framing in one pass, while time-invariant XOR residuals across 5 timestamps pinpointed the 3 missing 64-bit constant masks.
3.  **Slice Tweaked Ciphers to a Single Round**: For unrecognized block ciphers or mutated stream ciphers, locate sequence numbers where the state array is overwritten repeatedly, bracket *one single round*, and run `dump` or `decompile --fold-rodata` (instantly exposing `X-Gorgon` 's dual- `strb w10` missing-writeback RC4 and `Simon-128` 's 8-byte PRNG recurrence).
4.  **Cross-Validate Every Step with Read-Only Scripts**: After reconstructing each stage, immediately write a standalone read-only Python test asserting bit-exact agreement across multiple trace vectors before moving upstream.

### 4.4 Anti-Debugging & Anti-Emulation Troubleshooting Workflow

When an app crashes on launch, drowns in dispatcher noise, or hangs inside an offline emulator, work systematically through four checkpoints:

1.  **Suppress Entry Noise & Triage by Command ID**: On single-entry multi-command libraries (like `libmetasec_ov.so +0x120be0`), combine `filter`, `unique_reg`, and hot-switched `probe` mode at capture time to drop high-frequency init calls, then classify remaining traces offline via `triage` crypto fingerprints.
2.  **Audit Inline `SVC #0` Sites & Code Self-Checksums**: Use `dump --seq-range` to inspect auto-resolved `[SVC] SYS_*` syscall names, path strings, and return values, while checking preceding `MEM_READ` events targeting `.text` (catching `liboecsec_ov.so +0x11e530` 's 11-instruction self-checksum over `+0x11e74c`, as well as `libmetasec_ov.so cmd_id=0x02000002` 's 7 inline syscalls).
3.  **Check Self-Signals & Non-Local Jumps**: Inspect `funcs` for `sigaction`, `sigprocmask`, `tgkill`, and `sigsetjmp`, and check statically which global state words the signal handler mutates (such as `+0xd0aec` writing `0x4bd`). Whenever faithful offline signal-frame emulation proves awkward, record on a real device with `runidbg-zygisk` first.
4.  **Audit Environment Probes & Latency Telemetry**: Sweep decrypted strings and PLT xrefs for `/proc/self/exe` (`e_machine` ABI translation checks), `/proc/<pid>/task`, `prctl(PR_SET_PTRACER)`, `ptrace(PTRACE_GETREGSET, NT_ARM_HW_WATCH)`, and timing fields like `si_ts`; on latency-monitored hot paths, prefer the QBDI backend on-device to keep instrumentation overhead minimal.

* * *

## 5\. Closing Thoughts: AI-Assisted Reversing & Custom Tooling as Daily Practice

Finishing both `liboecsec_ov.so` and `libmetasec_ov.so` back to back took a fraction of the calendar time a manual static-first campaign used to demand—and every real-world friction point along the way directly shaped `runidbg 0.6.0`. Stepping back, two takeaways stand out.

First, giving an AI agent (Gemini Neon High, Ultra x20) structured access to ground-truth execution traces changes what AI-assisted reverse engineering looks like in practice. Historically, the most exhausting part of tackling binaries like these wasn't any single mathematical step—it was context-switching across millions of dynamic instructions, multi-thread traces, stripped static ELFs, and raw memory dumps without getting derailed by junk opcodes, stale `"33"` heap-reuse bytes, a 64th ciphertext byte coincidentally XORing to `0x00`, or an off-by-one 73-vs-72 ARX write-sampling stride. Once `.rtrace` captures, `crypto-scan` windows, taint slices, and decompiled DAGs are exposed through deterministic CLI primitives, the agent can autonomously bracket intervals, verify two-level or distributed VMP bitfields, spot a missing-writeback `strb w10` in RC4, run multi-trace `batch-diff` passes, write bit-exact Python proofs for every stage, and check `--only-writes` memory provenance whenever a trailing byte looks suspicious. AI doesn't replace reverse-engineering fundamentals—but offloading mechanical correlation, hypothesis testing, and bit-level cross-checking frees human analysts to focus on architectural judgment.

Second, the economics of building bespoke reverse-engineering tools have shifted fundamentally. For years, analysts mostly revolved around a handful of monolithic GUI suites because writing and maintaining a custom ARM64 emulator, an on-device dual-backend tracer, or an offline taint-slicing decompiler carried prohibitive upfront and ongoing engineering cost for an individual or small team. Collaborating with AI to write Rust engines and regression suites drops that barrier dramatically: whenever a target introduces a new signal-trampoline pattern, distributed `bc_mem` VM layout, or multi-trace alignment problem, you can fold a clean CLI subcommand straight into your own toolchain the same afternoon and reuse it on the next binary tomorrow. Lightweight, scriptable, human-and-agent-friendly binary analysis tools are poised to become everyday instruments rather than rare research projects.

The full source code is available at [https://github.com/tiwe0/runidbg](https://github.com/tiwe0/runidbg) —including `runidbg-zygisk` and the offline `vm`, `taint`, `decompile`, and `batch-diff` engines used throughout this post. Issues, discussions, and technical feedback are always welcome.
