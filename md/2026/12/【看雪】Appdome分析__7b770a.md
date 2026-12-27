---
title: 【看雪】Appdome分析
source: https://bbs.kanxue.com/thread-294046.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-27T18:15:43+08:00
trace_id: 3931d862-6a72-4c4d-ab2b-bb50479bfa92
content_hash: e3f6afd479619e39d47826d089c4e4e0e6005d62c629ce735255267028973ca0
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·iOS安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44375244-d011-81d5-a027-c7b315eb395e
ioc:
  cves: []
  cwes: []
  hashes:
    - c7347f1d175528182932c41726062890b2aa10f683608f20586f4faff7c4276d
    - ffa2529adcb777bf50ec922e4730fadbfbfe24677fd4df0f542a10d72ea26ade
  domains: []
  tools: []
  techniques: []
---

-   **目标样本**: `/Users/ios/Desktop/gcash/libloader` （iOS ARM64 Mach-O 动态库，16,432,544 bytes，GCash 内嵌 Appdome 安全检测/防护库）

## 阶段一：Mach-O 结构画像与初始化入口追踪

### 1\. 思考与尝试

对未保留符号表（0 个定义符号、0 个导出符号）且经过全库 OLLVM 控制流平坦化（CFF）的检测库，首先使用 `ida info` 和 `ida sections` 识别真实代码区、只读常量区、初始化数组 `__mod_init_func` 、Objective-C `+load` 类 `__objc_nlclslist` 以及自定义加密数据节，定位第一批无需猜测即可直接跟踪的控制流入口。

### 2\. 静态画像与节表日志

```yaml
$ ida info /Users/ios/Desktop/gcash/libloader
path        : /Users/ios/Desktop/gcash/libloader
format      : macho shared-object
arch        : arm64 64-bit little-endian
file size   : 16432544 bytes
entry       : none
memory      : [0x0, 0xfec000) in 4 regions
  0x00000000-0x00eac000 r-x file=0xeac000   zero-filled=0x0      __TEXT
  0x00eac000-0x00f74000 rw- file=0x88000    zero-filled=0x40000  __DATA
  0x00f74000-0x00f78000 rw- file=0x4000     zero-filled=0x0      __ASSETS
  0x00f78000-0x00fec000 r-- file=0x73da0    zero-filled=0x260    __LINKEDIT
sections    : 48
symbols     : 875 total, 0 defined, 0 exported, 875 imported
relocations : 23814 total, 22420 resolved to a value, 1394 left symbolic
executable  : 1 regions, 0xeac000 bytes
```

```powershell
$ ida sections /Users/ios/Desktop/gcash/libloader  # 以下列出核心分析节区(总计 48 节)
name                        address       size   file-off perm  flags
__text                   0x00006000 0x00c01ec4 0x00006000 r-x   alloc
__stubs                  0x00c07ec4 0x00001d1c 0x00c07ec4 r-x   alloc
__stub_helper            0x00c09be0 0x00001b00 0x00c09be0 r-x   alloc
__cstring                0x00c0b6e0 0x0000719b 0x00c0b6e0 r-x   alloc
__const                  0x00c12880 0x00241610 0x00c12880 r-x   alloc
__objc_proprefs          0x00e53e90 0x00012590 0x00e53e90 r-x   alloc
__objc_proplist          0x00e66420 0x00035bd3 0x00e66420 r-x   alloc
__objc_classname         0x00e9bff3 0x00000a1a 0x00e9bff3 r-x   alloc
__objc_methtype          0x00e9ca0d 0x0000295b 0x00e9ca0d r-x   alloc
__objc_objrefs           0x00e9f368 0x0000001c 0x00e9f368 r-x   alloc
__objc_ctorlist          0x00e9f384 0x00000110 0x00e9f384 r-x   alloc
__objc_varlist           0x00e9f494 0x000004d8 0x00e9f494 r-x   alloc
__adi                    0x00e9fa28 0x00000774 0x00e9fa28 r-x   alloc
__unwind_info            0x00ea019c 0x00006a94 0x00ea019c r-x   alloc
__oslogstring            0x00ea8000 0x0000000b 0x00ea8000 r-x   alloc
__got                    0x00eac000 0x00000538 0x00eac000 rw-   alloc
__la_symbol_ptr          0x00eac538 0x00001368 0x00eac538 rw-   alloc
__mod_init_func          0x00ead8a0 0x00000018 0x00ead8a0 rw-   alloc
__const (__DATA)         0x00ead8b8 0x00030c00 0x00ead8b8 rw-   alloc
__cfstring               0x00ede4b8 0x00004be0 0x00ede4b8 rw-   alloc
__objc_classlist         0x00ee3098 0x00000288 0x00ee3098 rw-   alloc
__objc_nlclslist         0x00ee3320 0x00000008 0x00ee3320 rw-   alloc
__objc_data              0x00ef4870 0x00001ea0 0x00ef4870 rw-   alloc
__data                   0x00ef7000 0x000179c8 0x00ef7000 rw-   alloc
__objc_methname          0x00f0eb38 0x0000b97a 0x00f0eb38 rw-   alloc
__objc_objinfo           0x00f1a4b2 0x00014ce5 0x00f1a4b2 rw-   alloc
__objc_varinfo           0x00f2f198 0x00001860 0x00f2f198 rw-   alloc
__objc_typelist          0x00f309f8 0x00000aa0 0x00f309f8 rw-   alloc
__objc_varrefs           0x00f31498 0x000002a8 0x00f31498 rw-   alloc
__bss                    0x00f34000 0x00037f58 0x00000000 rw-   alloc zero-filled
```

### 3\. 发现与验证：初始化调用链与 ObjC 类表

-   `__mod_init_func` (`0xead8a0`, 24B) 包含 3 个静态构造函数：
    1.  `0x6124`: 仅 `return arg1;` 的空桩函数（13 行）。
    2.  `0x49ddc`: BoringSSL ARM64 CPUID 探测（读取加密 `__objc_objinfo` 中的 `OPENSSL_armcap` `@0xf1ddad` ，安装 `SIGILL` 信号处理器并通过 `sigsetjmp(0xf34284, 1)` 探测 `0x49cc0..0x49ce8` 写入 `0xf6bf58` ）。
    3.  `0x18a034`: 其前 32 字节（6 条 ARM64 指令码本身： `806b00b0 00a02891 e11b0010 1f2003d5 52fd2914 ff8302d1 fa6705a9 f85f06a9` ） **同时被硬编码复用为全库 AES-256 主密钥！** 它通过延迟导入解析器 A (`0xb26ab0(0x1a9, 0x18a3b8)`) 调用 `pthread_once(0xefba28, 0x18a3b8)` 触发主初始化函数 `appdome_main_init (0x18a3b8)` 。
-   `__objc_nlclslist` (`0xee3320`) 包含 `+load` 类 **`+[JFyVdsgr load]` (`0x24aa90 -> 0x24ad20 -> 0x24adf8`)**， `0x24adf8` 展开达 `728 -> 993` 个基本块，初始化全局 ObjC 类/selector 运行时结构。
-   `ida objc /Users/ios/Desktop/gcash/libloader --limit 200` 枚举出全部 **81 个 Objective-C 类**，包含大量随机化类/方法名（如 `teFSVvUYtrVNBJbSh` 、 `tnTkSjYuwMCzR` 、 `ZTitYARqGxlpvWx` 、 `XeLBrNKozVauqtjHqXmR` 、 `bcuhwx` 、 `JFyVdsgr` 、 `qggHIGMVWRbNbAqoFfxNkZuBRMn` ）。

* * *

## 阶段二：两套延迟导入解析器（Resolver A 与 Resolver B）还原

### 1\. 思考与发现

对函数反编译时，大量调用呈现为对局部匿名桩或 `0xb2574c` / `0x56e280` 的间接跳转 `br x17` / `br x16` 。通过追踪 `ida disasm` 与 `ida observe` 发现， `libloader` 将常规 `dlsym` 符号拆为两套加密延迟绑定系统（外加标准 `__stubs` `0xc07ec4` 共 875 个导入项中的普通部分）：

1.  **Resolver A (`0xb26ab0`, stub 入口 `0xb2574c`)**：
    -   每个调用桩先读缓存数组 `0xf51110[idx]` （ `idx = arg1 < 0x225` ），若非空直接 `br x17` 。
    -   否则从索引表 `0xf74000` 读取起止偏移 `[start, end)` ，从 `0xf74894` 读取密文，与 32 字节密钥 **`0xc12719..0xc12738`** 循环异或解密（包含 SIMD 32B/8B/1B 分支），去除前导 `_` 后调用 `dlsym(-2, sym)` (`0xc08c38`) 并写入 `0xf51110[idx]` 。
    -   **静态还原结果**: 共解出 **`621` 个调用桩 / `548` 个唯一导入符号**。
2.  **Resolver B (`0x56e280 -> 0x29ddf8 -> 0x29d710`)**：
    -   首次调用经 `0x227260` 加锁初始化后， `malloc(0x100000)` 拷贝 `0xd13c34` 处的密文表，使用 `0x29ddf8` (`0x29d710` `appdome_evp_decrypt` 封装) 以 **`0xe13c34` (32 字节 AES-256-CBC Key)** 与 **`0xe53c60` (16 字节 IV)** 解密符号表，按 `arg1` 偏移读取符号名并 `dlsym(-2, sym)` 缓存至 `0xeb9838[idx]` 。
    -   **静态还原结果**: 共解出 **`233` 个调用桩 / `233` 个唯一导入符号**。

### 2\. 核心解密验证证据（0xb26ab0 汇编片段 & 典型高危导入符号）

```css
0x00b26d90.. (0xb26ab0 XOR-32 核心向量/标量循环):
  key = byte[0xc12719 + (off & 0x1f)]
  plain[off] = byte[0xf74894 + off] ^ key
  // 去掉前导 '_' 后 dlsym(RTLD_DEFAULT = -2, plain) 缓存到 0xf51110[idx * 8]

0x0056e418..0x0056e464 (0x56e280 Resolver B):
  buf = malloc(0x100000)
  memcpy(buf, 0xd13c34, 0x100000)
  appdome_aes256_cbc_decrypt_wrapper(buf, 0x100000, key=0xe13c34, iv=0xe53c60, buf)
  dlsym(-2, sym_in_buf) -> 0xeb9838[idx]
```

关键恢复导入符号示例（完整 `548 + 233` 符号见 `/Users/ios/Desktop/gcash/code/libloader_decrypted_strings_catalog.md` ）：

```objectivec
[Resolver A 关键安全相关导入 (共 548 唯一符号)]
mach_task_self_, mach_vm_region, mach_vm_read_overwrite, task_threads, task_get_exception_ports,
task_set_exception_ports, thread_get_state, thread_set_state, sysctl, sysctlbyname, stat, lstat,
fstat, statfs, access, dladdr, _dyld_image_count, _dyld_get_image_name, _dyld_get_image_header,
_dyld_get_image_vmaddr_slide, _dyld_register_func_for_add_image, csops, ptrace, posix_spawn,
fork, connect, socket, bind, getsockname, getifaddrs, SecTrustCopyCertificateChain,
SecKeyCreateWithData, SecCertificateCopyData, SecIdentityCopyCertificate, objc_copyClassNamesForImage,
class_replaceMethod, method_exchangeImplementations, os_log_impl, ...

[Resolver B 加密导入符号示例 (共 233 个)]
CSIsNull, CFDataCreate, CFDataGetBytePtr, CFDataGetLength, CFDictionaryGetValue,
CFPropertyListCreateWithData, CFRunLoopAddSource, CFStringCreateWithCString, ...
```

* * *

## 阶段三：控制流平坦化（OLLVM CFF + MBA）还原思路、尝试与验证

### 1\. 思考与尝试

`libloader` 几乎所有核心函数都使用了高强度 OLLVM CFF：

-   入口 `b0` 将 32 位魔数状态码写入状态寄存器或栈槽（如 `w8` / `w9` / `[x19+off]` / `[sp+off]` / `[x29+off]` ），部分阈值常数（用于分发二叉比较树）缓存在 `w19..w28` 。
-   每个真实基本块末尾通过无条件设置、 `select` （ `csel` ）条件二选一、或者把两种状态码写进栈槽并借用 `w8` / `w9` 交换中转后跳回分发器。
-   内嵌大量 MBA 表达式（好在 `ida observe --to cfg` 产出 `03-trampoline-fold.il` 时已自动折叠绝大多数 MBA，但在进入 `ida.decompile_from_il` 前必须先把被平坦化撕裂的真实边重建）。

为此编写了 `/Users/ios/Desktop/gcash/code/cff_unflatten.py` ，采用 **纯静态抽象解释 + 状态克隆工作表（Worklist BFS）+ Liveness 剪枝**：

### 2\. 开发过程中遇到的 6 个真实技术坑点与精准修复

1.  **寄存器搬运传播（ `x15 -> x16` 等跨分发器临时副本）**：
    -   现象：如 `0x21bdfc` / `0x219090` 在跳转回分发器前仅在纯路由块间通过 `write x9, x8` 或多寄存器同步搬运状态值；若仅以静态常量统计直接读写，部分别名寄存器漏判。
    -   解决：在 `find_cff_state_slots` 中先通过 `_is_high_ollvm_const` (`>= 0x01000000` 且置位 `>= 6` bits) 对纯路由块做多轮 `eff_ollvm_consts` 不动点传播，再结合 Pass 1 直接比较、 `Pass 2` hub mux 与 Pass 3 栈槽识别精准锁定状态集。
2.  **`___stack_chk_fail` (`0xc0892c`) `noreturn` 穿透死循环**：
    -   现象： `ida` 抬升时 `0x29d710` 等函数尾部调用 `bl 0xc0892c` 后会物理顺序落入下一函数 prologue，构造出虚假环路。
    -   解决： `unflatten_cfg` 预处理阶段检测到 `call 0xc0892c` 后立即就地截断并追加 `ret` 。
3.  **`eval_static_expr` 误折叠普通循环计数与非路由算术**：
    -   现象： `0xb213f0` 等函数的真实计数寄存器（如 `w10 += 1` ）初版也被尝试常量折叠，导致 BFS 克隆无限展开。
    -   解决：移除通用整型 `add/sub` 折叠（仅保留栈帧基址计算 `("FRAME_PTR", off)` ），并加入 `_is_pure_router_expr` 严格过滤（ `0x185f94` / `0xb213f0` 立即恢复干净 `do-while` ）。
4.  **`_bp_sp` 栈帧偏移无限克隆（直接导致 `0x48eee0` 超出 `MAX_CLONED_BLOCKS=4096` ）**：
    -   现象： `0x48eee0` 含 `1070` 块，内层有 `b535` 执行 `sp -= 128` ，导致 `_bp_sp` 取 `-480, -768, -896, -1024...`；但其实 `0x48eee0` 的状态槽 `('frame', -116)` 仅在 `b0` 用 `sp` 初始化，后续全部分发路由块都通过 `x29` 读取 `[x29 - 100]` ！同时 `_extract_state_slot_addr` 第 272 行负偏移判断 `r.val < (1 << 63)` 误将 `-100` 转成 `2^64-100` ，且 `slot_base_regs` 字符串匹配 `"sp" in str(a)` 失效后默认把 `sp` 也纳入 `StateKey` 。
    -   解决：修复 `_extract_state_slot_addr` 负偏转符号扩展，重构 `slot_base_regs` 通过 `tmap` 回溯非入口块（ `if b.is_entry: continue` ）访问活跃状态槽的真实基址寄存器。修复后 **`0x48eee0` 从崩溃 `>50,000` 克隆瞬间降至干净的 `225` 块（ `817` 行 C）**！
5.  **多层嵌套 `SymSlotSet` / `BranchSelect` 分叉导致残留假死循环（如 `0x216ee4` `@0x216fd0` ）**：
    -   现象： `0x216ee4` 中 `b0 -> b4 -> b5 -> b15 -> b16 -> b17` 读栈槽 `('frame', -160)` 后同时触及第二个 `SymSlotSet` (`b62` 读 `sp+60`) 与 `BranchSelect` (`b71`)，旧版 `_maybe_split_after_step` 仅允许单层 `len(res_t)==1 and len(res_f)==1` ，致使回退并残留 `u1_b4 -> u2_b4` 空循环。
    -   解决：扩展 `ResolvedEdge` 支持树形 `t_branch` / `f_branch` 递归分裂与 `emit_resolved_branch` 显式生成多级 split 块。修复后 **`0x216ee4` 从 `138` 块精简到 `74` 块，假自环完全消失**！
6.  **`ida` SSA/IL 下落（Lowering）类型系统边界补齐（修复 `0x185f94`, `0x225df4`, `0x1f39f8`, `0x46cf28` ）**：
    -   现象： `0x185f94` / `0x225df4` 使用了 `popcount` / `fceil` ； `0x1f39f8` / `0x46cf28` 包含单参数 `flagdef:logic.32` 、 `flagdef:add.32` 及 `fcmp` 产生的 `select:flags(..., flagdef:const.4(...))` ；而 `pyida` 绑定 `FunctionBuilder.unary` 遗漏了 `.cast(op, type, src)` ，使 `fptoint.u:i64(fceil:f32(...))` 错误保留 `f32` 类型导致 `verify-failure` （ `0x225df4` ）。
    -   解决：在 `lower_expr` 补全 `popcount` / `clz` / `ctz` / `bitreverse` / `fsqrt` / `fceil` ，对 `inttofp.*` / `fptoint.*` / `fpconvert` 先同位宽 `bitcast` 再用 `zext` / `sext` / `trunc` 转换到目标位宽；在 `lower_flagcond` 完整支持 `logic` / `sub` / `add` / `const.4` 及 `select:flags` （按 ARM64 `N=8, Z=4, C=2, V=1` 掩码精确求值）。

### 3\. cff_unflatten.py 核心逻辑摘要代码

```python
# 摘自 /Users/ios/Desktop/gcash/code/cff_unflatten.py 核心路径
def unflatten_cfg(entry_va: int, blocks: dict[str, BlockNode], entry_bid: str) -> list[BlockNode]:
    # 1. 截断 ___stack_chk_fail (0xc0892c) 后继，消除跨函数穿透
    ...
    # 2. 自动识别可变 CFF 状态寄存器、栈状态槽及入口阈值常量寄存器
    state_regs, state_slots, const_threshold_regs = find_cff_state_slots(blocks)
    block_in_bp = _compute_block_base_ptrs(blocks, entry_bid)
    live_in_regs, live_in_slots = _compute_liveness(blocks, block_in_bp)
    routers = {bid for bid in blocks if _is_pure_router_block(blocks[bid], state_regs, state_slots, const_threshold_regs)}

    # 3. 精确追踪非入口块读写 state_slots 实际依赖的基址寄存器 (防止 sp 循环栈帧爆炸)
    slot_base_regs = set()
    for b in blocks.values():
        if b.is_entry:
            continue
        ... # 沿 tmap_b 追溯 FRAME_PTR 基址寄存器加入 slot_base_regs

    # 4. 基于反向活跃度剪枝的状态克隆 Worklist BFS
    #    每次遇纯路由块 (routers) 调用 resolve_dispatcher_target 递归求值，
    #    遇 SymSlotSet / BranchSelect 条件分发值自动分裂为递归 ResolvedEdge 树。
    ...
```

### 4\. 反平坦化全量验证统计（79 / 79 去重目标函数 100% 通过）

```
func_va    | orig_blocks | unflat_blocks | restored_c_lines | 说明
-----------+-------------+---------------+------------------+------------------------------------------
0x6124     |           3 |             3 |               13 | __mod_init_func #0 (空桩)
0x49ddc    |          17 |            17 |              104 | __mod_init_func #1 (BoringSSL CPUID 探测)
0x18a034   |           6 |             6 |               49 | __mod_init_func #2 (前32B=AES密钥, pthread_once)
0x18a3b8   |         222 |            56 |              222 | appdome_main_init (总初始化协调)
0x189ae0   |          24 |            37 |              333 | appdome_init_varinfo (__objc_varinfo 派发)
0x18126c   |          19 |             9 |               43 | __objc_ctorlist / varlist 前置检验
0x181fb0   |         484 |            60 |              634 | __objc_varlist AES-256-CTR 解密器
0x185f94   |          22 |            21 |              143 | appdome_strcache_lookup (哈希表查找)
0x225df4   |          40 |            36 |              287 | appdome_strcache_insert (哈希表插入)
0x1e557c   |         185 |             8 |               55 | appdome_core_checks (互斥锁/核心标志初始化)
0x1e8d80   |         232 |           371 |              467 | appdome_unmask_aes_tables (XOR 0x55 去掩码 T表)
0x216ee4   |         151 |            74 |              434 | 线程同步 / 异步任务派发器
0x218f40   |          66 |             6 |               50 | mach_vm_region 栈边界探测
0x219090   |         903 |           377 |             2945 | appdome_decrypt_blob_aes_sha (AES-CTR/SHA256)
0x21bdfc   |         470 |           489 |             3322 | appdome_decrypt_string_cached (缓存字符串解密)
0x21f06c   |          54 |            46 |              145 | appdome_wildcard_match (通配符模式匹配)
0x226b24   |          57 |             8 |               80 | appdome_log (日志接口，空串直接返回)
0x24aaa0   |          33 |            59 |              356 | +[JFyVdsgr load] / dealloc 桥接
0x24adf8   |         728 |           993 |             7895 | +[JFyVdsgr load] 主体初始化
0x29d710   |          69 |            73 |              338 | appdome_evp_decrypt (EVP AES-256-CBC 核心)
0x32c5d8   |          30 |            21 |              113 | appdome_check_objc_class_hooks (0xf01000)
0x54cc48   |          58 |            33 |              222 | appdome_decrypt_objc_objinfo (XOR 解密)
0x56e280   |          29 |            25 |               43 | appdome_resolve_import_B (AES-256-CBC)
0xb25968   |         217 |           106 |              816 | appdome_macho_self_verify (解密 objc_getClass)
0xb26ab0   |          62 |           118 |              309 | appdome_resolve_import_A (XOR-32 延迟符号绑定)
0xb04a3c   |        3415 |            44 |              426 | GOT/Export 完整性与防 Hook 检测
0x3b67fc   |        2341 |            62 |              528 | _statfs / 文件系统检测
0xb8389c   |        1950 |            49 |              215 | 最低 OS 与官方商店签名校验
0x46cf28   |        2011 |           635 |             4746 | RootHide / mt-bt / userspace reboot 检测
0x48eee0   |        1070 |           225 |              817 | 设备指纹与运行环境遥测序列化
0x1f39f8   |         292 |           193 |              785 | 大规模检测分支模块 (含 64 项 switch)
0x284cc8*  |        2189 |            24 |              202 | 含 2 个未连通 switch 表 (0xd1332c, 0xd13358)
0x424f70*  |         358 |            14 |              130 | 含未连通 7-case switch 表 (0xd13968)
0x16c878*  |           5 |             5 |               23 | 含未连通 579-case switch 表 (0xc3d58c)
```

> `*` 注：标星函数在 `ida observe --to cfg` 阶段因未显式展开尾部 `br reg` 相对跳转表，故静态 CFG 仅包含跳转表之前的基本块；这些跳转表的真实分支已在阶段四全部静态解码定位。

* * *

## 阶段四：vmphandle 字节码解释器核查与真实调度器还原

### 1\. 思考与核查结论

用户任务要求还原“整个控制流混淆，vmphandle 字节码解释器”。在参考 `ida/docs/27-devirt-library-architecture.md` 排查虚拟机分派特征（如：循环取字节码 PC、经 handler 指针表/偏移表通过 `brind` 分派）时，我们对全部 **79** 个已提取函数的所有 `03-trampoline-fold.il` 逐一统计 `brind` 指令并用 `ida disasm` 现场核对每处上下文。

**确定性静态结论： `libloader` 中不存在自定义虚拟机字节码解释器（无 `vmphandle` 字节码 VM）。** 其全部控制流混淆均为 **OLLVM 控制流平坦化（CFF）+ MBA + 函数间元数据驱动调度表 + 编译器标准 `switch` 跳转表**。

### 2\. 全部 brind 间接跳转的逐一实证日志（共 14 处唯一指令地址）

```ruby
Across all 79 profiled functions, exact unique brind count = 14:

[类别 A: 编译器标准 switch 相对跳转表 — 共 8 处 (实为 7 张表)]
1) @0x16c8c4 (in 0x16c878):
   0x0016c8a4  cmp w8, #0x242 ; b.hi 0x16c9ec
   0x0016c8b8  ldrh w11, [x9, x8, lsl #1]   ; x9 = 0xc3d58c (579 x u16)
   0x0016c8bc  add x10, x10, x11, lsl #2    ; x10 = 0x16c8c8
   0x0016c8c4  br x10                       ; targets: ['0x16c9f4', '0x16ca14', ... 共 565 唯一目标]

2) @0x1f59e0 (in 0x1f39f8):
   0x001f59c0  cmp w8, #0x3f ; b.hi 0x1f9254
   0x001f59d4  ldrh w10, [x11, x8, lsl #1]  ; x11 = 0xd128f4 (64 x u16)
   0x001f59d8  add x9, x9, x10, lsl #2      ; x9 = 0x1f591c
   0x001f59e0  br x9                        ; targets: ['0x1f68ec', '0x1f59e4', ... 共 55 唯一目标]

3) @0x284e80 (in 0x284cc8):
   0x00284e5c  cmp w8, #0x15 ; b.hi 0x2865c4
   0x00284e78  ldrh w10, [x11, x8, lsl #1]  ; x11 = 0xd1332c (22 x u16)
   0x00284e7c  add x9, x9, x10, lsl #2      ; x9 = 0x284e84
   0x00284e80  br x9                        ; targets: ['0x284e84', '0x2870f8', ... 共 12 唯一目标]

4) @0x295e18 (in 0x284cc8, 0x2898c8):
   0x00295dfc  cmp w8, #0x6 ; b.hi 0x295dd4
   0x00295e10  ldrb w10, [x11, x8]          ; x11 = 0xd13358 (7 x u8)
   0x00295e14  add x9, x9, x10, lsl #2      ; x9 = 0x295e1c
   0x00295e18  br x9                        ; targets: ['0x295e1c'..'0x29602c' 共 7 目标]

5) @0x2fb5c0 (in 0x2f592c):
   0x002fb5a4  cmp x8, #0x3 ; b.hi 0x2fb5d0
   0x002fb5b8  ldrb w10, [x11, x8]          ; x11 = 0xd134f4 (4 x u8)
   0x002fb5bc  add x9, x9, x10, lsl #2      ; x9 = 0x2fb520
   0x002fb5c0  br x9                        ; targets: ['0x2fb5c4', '0x2fb5d8', '0x2fb604', '0x2fb520']

6-8) @0x3719fc, @0x374a7c, @0x3756a8 (in 0x36e054):
   0x003719f4  ldrsw x9, [x10, x23, lsl #2] ; x10 = 0xd13690 (21 x i32)
   0x003719f8  add x8, x8, x9               ; x8 = 0x3719f0
   0x003719fc  br x8                        ; targets: ['0x3711cc'..'0x3725d0' 共 21 目标]

9) @0x425148 (in 0x424f70):
   0x00425124  cmp w8, #0x6 ; b.hi 0x426008
   0x0042513c  ldrh w10, [x0, x8, lsl #1]   ; x0 = 0xd13968 (7 x u16)
   0x00425140  add x9, x9, x10, lsl #2      ; x9 = 0x42514c
   0x00425148  br x9                        ; targets: ['0x42514c'..'0x42a604' 共 7 目标]

[类别 B: Resolver A/B 延迟导入解析器尾调用 — 共 3 处]
10) @0xb25760 (28 个函数中被内联): ldr x17, [x17, x16, lsl #3]; br x17 (Resolver A 命中缓存)
11) @0xb257d8 (28 个函数中被内联): br x16 (Resolver A 解析完毕后恢复现场并尾调)
12) @0x56e5d8 (Resolver B): br x16 (Resolver B 解析完毕后恢复现场并尾调)

[类别 C: 常规栈检测与 ObjC Block 调用尾跳 — 共 2 处]
13) @0x4e42e0 (紧接 0x4e42d4 bl 0xc0892c ___stack_chk_fail): ldr x3, [0xf4eed8]; br x3
14) @0x547474 (in 0x545f50): ldp x8, x2, [x0, #32]; ldr x3, [x8, #0x10]; mov x0, x8; br x3 (C++/ObjC Block __invoke 分派)
```

### 3\. 全库静态检测模块/回调“总控分发器”结构（非 VM，但承担调度核心）

虽然没有虚拟机字节码，但 `libloader` 通过 Mach-O 自定义节区构建了三张相对指针调度表，配合 `0xf01000` 防 Hook 配置表协调全部检测逻辑：

1.  **`__objc_varinfo` (`0xf2f198..0xf309f8`, 步长 24B，共 260 个安全检测/初始化模块)**
    -   结构： `{ int64 rel_entry_fn; int64 rel_stage_id_ptr; int64 rel_metadata_slot; }` 。
    -   按 `stage_id` (`[1, 2, 3, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]`) 分类管理 **260** 个子模块入口函数（其中 `id=2` 高达 165 个核心检测器），由 `appdome_main_init (0x18a3b8)` 依次调用 `appdome_init_varinfo(0x189ae0, stage_id)` 并经由 `sub_217d18` / `sub_216ee4` 启动执行；对应的模块元信息指针指向 `__objc_objinfo` （Release 构建下多被抹除为 `"NA"` ）。
2.  **`__objc_typelist` + `__objc_varrefs` (`0xf309f8..0xf31498`, 步长 16B，共 170 项)**
    -   由 `sub_1f3860` 遍历：对比 `*(uint32_t*)(ea + *ea) == arg1` ，命中后直接调用相对指针 `(ea+8) + *(ea+8)` 。共覆盖 40 个 `type_id` （ `[1, 15, 20, 32..143]` ）与 `0x26de70`.. 等 170 个类型回调桩。
3.  **`__objc_ctorlist` + `__objc_varlist` (`0xe9f384..0xe9f494`, 步长 16B，共 17 个运行时 Hook 表项)**
    -   由 `sub_18126c+0x43c` (`0x181690`) 遍历并用 `0x181fb0` （AES-256-CTR）解密目标符号，随后通过 `0x18339c` 将目标系统函数重绑定至本库 hook 桩（如 `0x4d95b0..0x4d95e8` hook Swift `String/Data contentsOf/write` 、 `0x549170..0x549188` hook Swift `NSURLSession async data/bytes` 、 `0xb77cec` hook `_fork` 等）。
4.  **`0xf01000` (`appdome_check_objc_class_hooks` `@0x32c5d8`)**
    -   格式： `uint32 count=1` + `"objc_getClass\0"` + `uint32 num_patches=0` ；若 `num_patches > 0` 且 `(0xf0b016 & 0x80000) == 0` ，则强制将列表中被监视的全局函数指针覆写为检测入口 `0x32c40c` 。

* * *

## 阶段五：字符串加密算法逆向、完整解密工具与全量解密成果

### 1\. 五条加密通道全貌

通过反汇编与反平坦化 `0x21bdfc` 、 `0x219090` 、 `0x1e8d80` 、 `0x181fb0` 、 `0x54cc48` 、 `0xb25968` 、 `0x1ca000` 并校验全库调用，确认 `libloader` 所有敏感字符串与元数据的加密体系如下：

| 节区 / 位置 | 地址范围 | 项数  | 加密算法 | 密钥 / 参数来源 | 解密/调用函数 |
| --- | --- | --- | --- | --- | --- |
| `__objc_proplist` | `0xe66420..0xe9bff3` (228,307B) | 9,475 项 / 3,035 唯一 (100% 合法 UTF-8) | **AES-256-CTR** (T-table 查表实现, 先 `0x1e8d80` 将 `0xefbe88` 等 T 表与 `0x55` 去掩码) | Key = **`0x18a034[0..31]`** (即 init 函数前 8 条指令字!)；IV = `p32((va>>4)&0xfffffff) + 0*12` ；块内字节偏移 `va & 0xf` ，遇 `0x00` 停 | `0x21bdfc` (5,961 次 BL)、 `0x219090` (5,064 次 BL)、 `0xb25968` (内联解密 `0xe8f1c9 -> "objc_getClass"`) |
| `__cfstring` | `0xede4b8..0xee3098` | 607 个 | 其 `+0x10` 数据指针 **100% (607/607) 直接指向 `__objc_proplist`** | 同上（AES-256-CTR） | `0x24adf8` 等大量函数按 CFString 引用 |
| `__objc_varlist` | `0xe9f494..0xe9f96c` (1,240B) | 17 个 | **AES-256-CTR** (与上面完全一致的地址寻址密钥流!) | Key = `0x18a034[0..31]` ；IV = `p32((va>>4)&0xfffffff) + 0*12` | `0x181fb0` （由 `0x181690` 经 `__objc_ctorlist` 调用） |
| `__objc_objinfo` | `0xf1a4b2..0xf2f197` (85,221B) | 5,522 项 / 4,561 唯一 | **双 32 字节循环异或** | `plain[i] = raw[i] ^ key_0x18a034[i&31] ^ mask_0xf0bd30[i&31]` | `0x54cc48` (`appdome_decrypt_objc_objinfo`) 定位 `__DATA` 并就地解密 |
| `__cstring` 尾段 (`0xc12ida`) | `0xc12000..0xc1287b` | 34 处引用（少量滚动异或 + 明文/密钥混放） | **单字节一阶滚动异或流** | `prev=0; ch = (((i*5)^b^prev)^0x5c)&0xff; prev = ((i*5)^b^0x5c)&0xff` | 内联于 `0x21bdfc` (`0xc12018->__TEXT`, `0xc1201f->__text`)、 `0x54cc48` (`0xc12712->__DATA`) |
| `__data` (`0xefbd20`) | `0xefbd20..0xefbe21` (257B) | 1 条 (`"GCash"` + 元数据) | **32 字节循环异或** | `plain[i] = byte[0xefbd20+i] ^ byte[0xc12026+(i&31)]` | `0x1ca000` (`sub_1ca000`) |
| `__objc_proprefs` | `0xe53e90..0xe66420` (75,152B) | 全 0x00 | Release 编译裁剪日志占位符 | `appdome_log (0x226b24)` 入口判定 `*arg1 == 0` 直接返回 | `0x226b24` (1,492 次 BL) |

> **关键密码学验证结论**：对于 `__objc_proplist` ，任意虚拟地址 `A` 处的第 `k` 个明文字节的计数器块恰为 `((A + k) >> 4) & 0xfffffff` ，块内偏移恰为 `(A + k) & 0xf` 。因此整节 `0xe66420..0xe9bff3` （228,307 字节）等价于以地址本身为 CTR 偏移量的连续密钥流——一次整节线性 AES-256-CTR 解密即得到全部 **9,475 个 NUL 结尾项 / 3,035 个唯一字符串**，且经校验 **`9,475 / 9,475` (`100.00%`) 全部为合法 UTF-8 文本** （仅 1 条含 UTF-8 方向符 `\xe2\x80\xaa` / `\xe2\x80\xac` ，其余 9,474 条全部为纯 ASCII 可打印字符）。

### 2\. 全量纯静态解密脚本（/Users/ios/Desktop/gcash/code/decrypt_all_strings.py）

```python
#!/usr/bin/env python3
"""
Pure static string & import decryptor for `/Users/ios/Desktop/gcash/libloader`.
Uses ONLY ida.Image (mapped Mach-O bytes), deterministic 32-bit ARM64 instruction
decoding, and the statically recovered crypto formulas from ida decompilation.
"""
import json, os, struct, sys
from collections import defaultdict
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
import ida

def rolling_xor_dec(bs: bytes) -> bytes:
    out = bytearray()
    prev = 0
    for i, b in enumerate(bs):
        out.append((((i * 5) ^ b ^ prev) ^ 0x5c) & 0xff)
        prev = ((i * 5) ^ b ^ 0x5c) & 0xff
    return bytes(out)

def main() -> None:
    img = ida.Image.open("/Users/ios/Desktop/gcash/libloader")
    key_aes = img.read_bytes(0x18a034, 32)
    enc = Cipher(algorithms.AES(key_aes), modes.ECB()).encryptor()

    # 1) __objc_proplist (0xe66420..0xe9bff3) AES-256-CTR
    pl_start, pl_end = 0xe66420, 0xe9bff3
    a0, a1 = pl_start & ~0xf, (pl_end + 15) & ~0xf
    ivs = b"".join(struct.pack("<IIII", (a0 >> 4) + i, 0, 0, 0) for i in range((a1 - a0) // 16))
    ks = enc.update(ivs) + enc.finalize()
    pl_ct = img.read_bytes(a0, a1 - a0)
    pl_dec = bytes(pl_ct[i] ^ ks[i] for i in range(len(pl_ct)))[pl_start - a0 : pl_end - a0]

    # 2) __objc_objinfo (0xf1a4b2..0xf2f197) XOR (0x18a034 ^ 0xf0bd30)
    obj_start, obj_end = 0xf1a4b2, 0xf2f197
    k_obj1 = img.read_bytes(0x18a034, 32)
    k_obj2 = img.read_bytes(0xf0bd30, 32)
    raw_obj = img.read_bytes(obj_start, obj_end - obj_start)
    dec_obj = bytes(raw_obj[i] ^ k_obj1[i & 31] ^ k_obj2[i & 31] for i in range(len(raw_obj)))

    # 3) __objc_varlist (0xe9f494..0xe9f96c) AES-256-CTR + __objc_ctorlist
    vl_start, vl_end = 0xe9f494, 0xe9f96c
    va0, va1 = vl_start & ~0xf, (vl_end + 15) & ~0xf
    v_ivs = b"".join(struct.pack("<IIII", (va0 >> 4) + i, 0, 0, 0) for i in range((va1 - va0) // 16))
    v_ks = Cipher(algorithms.AES(key_aes), modes.ECB()).encryptor().update(v_ivs)
    vl_ct = img.read_bytes(va0, va1 - va0)
    vl_dec = bytes(vl_ct[i] ^ v_ks[i] for i in range(len(vl_ct)))[vl_start - va0 : vl_end - va0]

    # 4) 0xefbd20 (257B) XOR 0xc12026[0..31] -> "GCash"
    raw_1ca = img.read_bytes(0xefbd20, 257)
    k_1ca = img.read_bytes(0xc12026, 32)
    dec_1ca = bytes(raw_1ca[i] ^ k_1ca[i & 31] for i in range(257))
```

运行摘要输出：

```json
{
  "resolver_a_unique_syms": 548,
  "resolver_a_stubs": 621,
  "resolver_b_unique_syms": 233,
  "resolver_b_stubs": 233,
  "objc_proplist_entries": 9475,
  "objc_proplist_unique_strings": 3035,
  "objc_proplist_adrp_referenced": 8874,
  "objc_proplist_mid_entry_refs": 50,
  "objc_varlist_entries": 17,
  "objc_ctorlist_hooks": 17,
  "objc_objinfo_entries": 5522,
  "objc_objinfo_unique_strings": 4561,
  "cfstring_total": 607,
  "cfstring_from_proplist": 607,
  "cfstring_from_plain_cstring": 0,
  "plain_cstring_count": 3122,
  "c12_referenced_count": 34,
  "sub_1ca000_0xefbd20_label": "GCash"
}
```

### 3\. 解密所得关键安全检测与核心配置字符串分类展示（全表见 Catalog）

#### (1) 0xc12000..0xc1287b 引用项及 \__objc_ctorlist 全部 17 个运行时 Hook 目标

```bash
[0xefbd20 -> "GCash"]

[0xc12ida 引用项 (关键解密项与密钥)]
0xc12018 | rolling_xor='__TEXT' | xrefs=['0x1be88c', '0x219dc4', '0x21a240', ...]
0xc1201f | rolling_xor='__text' | xrefs=['0x1be8fc', '0x219ed8', '0x21a2f4', ...]
0xc12026 | 32B Raw XOR Key      | ffa2529adcb777bf50ec922e4730fadbfbfe24677fd4df0f542a10d72ea26ade (used by sub_1ca000)
0xc1204b | plain='NFLogvFormatted'
0xc1205b | plain='SwiftEfsSession'
0xc1206b | plain='No cached rebindings matched for %s — falling back to symtab extraction'
0xc120c0 | plain='qc/qc.swift'
0xc1219f | plain='SwiftUrlSession'
0xc12712 | rolling_xor='__DATA' | xrefs=['0x54ccac', '0x54ce10', '0x54d078']
0xc12719 | 32B Raw XOR Key      | c7347f1d175528182932c41726062890b2aa10f683608f20586f4faff7c4276d (Resolver A key)

[__objc_ctorlist / __objc_varlist (0xe9f384..0xe9f96c, AES-256-CTR) 全部 17 项]
[ 0] sym_va=0xe9f494 hook_stub=0x40762c symbol=_objc_disposeClassPair
[ 1] sym_va=0xe9f4ab hook_stub=0x4d95b0 symbol=_$sSS10FoundationE10contentsOf8encodingSSAA3URLVh_SSAAE8EncodingVtKcfC
[ 2] sym_va=0xe9f4f2 hook_stub=0x4d95b8 symbol=_$sSS10FoundationE14contentsOfFile8encodingS2Sh_SSAAE8EncodingVtKcfC
[ 3] sym_va=0xe9f537 hook_stub=0x4d95c0 symbol=_$sSS10FoundationE10contentsOf12usedEncodingSSAA3URLVh_SSAAE0E0VztKcfC
[ 4] sym_va=0xe9f57e hook_stub=0x4d95c8 symbol=_$sSS10FoundationE14contentsOfFile12usedEncodingS2Sh_SSAAE0F0VztKcfC
[ 5] sym_va=0xe9f5c3 hook_stub=0x4d95d0 symbol=_$sSy10FoundationE5write2to10atomically8encodingyAA3URLV_SbSSAAE8EncodingVtKF
[ 6] sym_va=0xe9f611 hook_stub=0x4d95d8 symbol=_$sSy10FoundationE5write6toFile10atomically8encodingyqd___SbSSAAE8EncodingVtKSyRd__lF
[ 7] sym_va=0xe9f667 hook_stub=0x4d95e0 symbol=_$s10Foundation4DataV10contentsOf7optionsAcA3URLVh_So20NSDataReadingOptionsVtKcfC
[ 8] sym_va=0xe9f6b9 hook_stub=0x4d95e8 symbol=_$s10Foundation4DataV5write2to7optionsyAA3URLV_So20NSDataWritingOptionsVtKF
[ 9] sym_va=0xe9f705 hook_stub=0x549170 symbol=_$sSo12NSURLSessionC10FoundationE4data3for8delegateAC4DataV_So13NSURLResponseCtAC10URLRequestV_So0A12TaskDelegate_pSgtYaKF
[10] sym_va=0xe9f780 hook_stub=0x549178 symbol=_$sSo12NSURLSessionC10FoundationE5bytes3for8delegateAbCE10AsyncBytesV_So13NSURLResponseCtAC10URLRequestV_So0A12TaskDelegate_pSgtYaKF
[11] sym_va=0xe9f805 hook_stub=0x549180 symbol=_$sSo12NSURLSessionC10FoundationE4data4from8delegateAC4DataV_So13NSURLResponseCtAC3URLV_So0A12TaskDelegate_pSgtYaKF
[12] sym_va=0xe9f879 hook_stub=0x549188 symbol=_$sSo12NSURLSessionC10FoundationE5bytes4from8delegateAbCE10AsyncBytesV_So13NSURLResponseCtAC3URLV_So0A12TaskDelegate_pSgtYaKF
[13] sym_va=0xe9f8f7 hook_stub=0xb28084 symbol=_UIImageWriteToSavedPhotosAlbum
[14] sym_va=0xe9f917 hook_stub=0xb31570 symbol=_ABAddressBookRequestAccessWithCompletion
[15] sym_va=0xe9f941 hook_stub=0xb3162c symbol=_ABAddressBookGetAuthorizationStatus
[16] sym_va=0xe9f966 hook_stub=0xb77cec symbol=_fork
```

#### (2) \__objc_proplist 核心检测分类（Anti-Frida / 越狱 & RootHide / 反调试 & 完整性 / 网络 & 遥测）

```bash
=== Anti-Frida 检测字符串 (共 31 条) ===
0xe74ff2 | '*frida*.dylib'
0xe75000 | '*frida-server*'
0xe75086 | '/Library/Caches:/tmp:/usr/lib/frida:/private/var/mobile/Containers/Data/Application'
0xe754a7 | ':Dfrida:rpc'
0xe74e8d | 'ANTI_FRIDA'
0xe74fd4 | 'Active Frida'
0xe751d2 | 'AntiFrida'
0xe7534c | 'AntiFridaCustomMemScan'
0xe75534 | 'AntiFridaCustomSocket'
0xe751a8 | 'Frida'
0xe75378 | 'Frida attach detected'
0xe7538e | 'Frida server only detected'
0xe75363 | 'Frida spawn detected'
0xe7d84f | 'Frida-Gum'
0xe751e6 | 'GET /ws HTTP/1.1\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: 8K3P8D93p3DrGQ8knveCog==\r\nSec-WebSocket-Version: 13\r\nHost: lolcathost\r\nUser-Agent: Frida/15.1.14\r\n\r\n\r\n'
0xe74fe1 | 'Non-Active Frida'
0xe753a9 | 'Unknown Frida detection status type'
0xe74eca | 'anti_frida_disable_files'
0xe74ee3 | 'anti_frida_disable_ports'
0xe74eaf | 'anti_frida_disable_threads'
0xe74efc | 'anti_frida_disable_unmapped_region'
0xe74f1f | 'anti_frida_disable_unmapped_region_tag'
0xe74f46 | 'anti_frida_enable_anti_gadget_injection_thread'
0xe74e98 | 'anti_frida_only_active'
0xe74f75 | 'frida'
0xe74e32 | 'frida-gadget'
0xe74e79 | 'frida-gadget-tcp-%u'
0xe74e16 | 'frida-main-loop'
0xe74e3f | 'frida-server'
0xe74e26 | 'gum-js-loop'
0xe74e0b | 'pool-frida'

=== 越狱 / Hook 框架 / RootHide / 录屏保护 (共 49 条) ===
0xe7d834 | 'Ellekit'
0xe7d829 | 'Substitute'
0xe7d81f | 'Substrate'
0xe8e8aa | 'MobileSubstrate:CydiaSubstrate:substitute-inserter:substitute-loader:libcycript:cynject'
0xe8e86d | 'cydia://#sileo://#zbra://#activator://#filzila://#ifile://'
0xe758c1 | 'cy:com.saurik.substrated'
0xe7dd34 | 'DetectRoothide'
0xe7dd43 | 'disable_detect_roothide'
0xe7dd5b | 'enforce_detect_roothide'
0xe7ddee | 'jailbreakBypassMtBtInfo'
0xe7dd92 | 'roothide_files_max_spread_sec'
0xe7ddb0 | 'roothide_min_files_to_detect'
0xe7dd73 | 'roothide_min_gap_from_boot_sec'
0xe7de9d | 'roothide_userspace_reboot_files'
0xe8de8d | 'JAILBREAK_BYPASS'
0xe8e902 | 'JAILBREAK_CHECK'
0xe8dce2 | 'JailBreakBypassPersistent'
0xe8dc26 | 'JailBreakHidingLoadedModule'
0xe8dc0d | 'JailBreakHidingToolsFile'
0xe8e4ef | 'JailBreakJbrootXpc'
0xe8e4df | 'JailBreakLookup'
0xe8dc42 | 'JailBreakSSH'
0xe8e536 | 'rootcheck_ios_jailbreak_paths'
0xe8e515 | 'rootcheck_ios_jailbreak_symlinks'
0xe9489e | 'screen_protection_disable_screen_capture'

=== Anti-Debugging / Syscall Hook / GOT 与完整性校验 (45 条摘要) ===
0xe73146 | 'ActiveAntiDebugging'
0xe74d8e | 'anti_debugging_only_detection'
0xe731c9 | 'disable_active_anti_debugging_breakpoint_crash'
0xe731f8 | 'disable_active_anti_debugging_hide_symbols'
0xe73173 | 'disable_active_anti_debugging_kill_mach_ports'
0xe732c0 | 'disable_active_anti_debugging_signal'
0xe731a1 | 'disable_active_anti_debugging_spam_lldb'
0xe7325c | 'NativeDebuggerIsConnected'
0xe73276 | '__dyld_debugger_notification'
0xe7d63a | 'DetectBreakpointInstructionTest'
0xe99a00 | 'MicroVpnEnforceHwBreakpoint'
0xe99ae6 | 'thread_get_state_hooked'
0xe6691f | "Symbol is hooked since svc #80 instruction isn't the second instruction"
0xe8e582 | 'DYLD_INSERT_LIBRARIES'
0xe8ed00 | 'LAZIZ'
0xe8ec8f | 'laziz_exports'
0xe8ec9d | 'got_restore_data'
0xe8ecae | 'laziz_exports_arm64'
0xe8ecc2 | 'got_restore_data_arm64'
0xe8ed85 | 'laziz_no_app_checksum_key'
0xe94e7f | 'secure_minimum_os_version'
0xe94e99 | 'secure_all_signatures'
0xe94eaf | 'secure_official_store_signature'
0xe763e2 | 'Configuration settings have been tampered with %d'

=== 路径探测 & 遥测 Telemetry & Appdome 后端域名 ===
0xe69a37 | 'analytics.appdome.com'
0xe6b63d | 'https://analytics.appdome.com'
0xe69a09 | 'appdome.sp.backtrace.io'
0xe6b98d | 'Intermediate Appdome CA' (内嵌完整 X.509 RSA PEM 公钥证书)
0xe7ac8c | 'CERTIFICATE_VALIDATOR' / 'SSL_INSPECT' / 'PROXY_DETECT' / 'VpnConfigJson'
$ 遥测键: $#, $GeoLocation, $app_build_number, $app_release, $app_version, $app_version_string,
          $bluetooth_enabled, $bluetooth_version, $brand, $carrier, $has_nfc, $has_telephone,
          $ios_ifa, $latitude, $longitude, $manufacturer, $model, $os, $os_version,
          $screen_dpi, $screen_height, $screen_width, $wifi
```

* * *

## 阶段六：核心模块原始伪代码还原

以下伪代码直接根据反平坦化后生成的 C 与解密符号/常量严格整理，保留真实虚拟地址、全局槽位与控制流结构，不添加任何未观察到的臆测字段。

### 1\. 主初始化链路：0x18a034 (\__mod_init_func\[2\]) → 0x18a3b8 (appdome_main_init)

```c
// @0x18a034 (注: 此函数机器码前 32 字节 0x18a034..0x18a053 即 AES-256 主密钥!)
void mod_init_appdome(void) {
    // 通过 Resolver A (0xb26ab0, idx=0x1a9 -> pthread_once) 确保全进程只初始化一次
    pthread_once(&g_once_0xefba28, appdome_main_init);
}

// @0x18a3b8 (222 -> 56 blocks)
uint64_t appdome_main_init(void) {
    appdome_macho_self_verify();          // @0xb25968: 解密 0xe8f1c9 -> "objc_getClass"
    appdome_check_objc_class_hooks(0);    // @0x32c5d8: 检查 0xf01000 并替换被Hook函数表项 -> 0x32c40c
    g_page_size_0xefba20 = getpagesize(); // 保存系统页大小
    appdome_core_checks();                // @0x1e557c: 核心互斥量/标志初始化

    // 遍历 __objc_varinfo (0xf2f198..0xf309f8, 260 项) 启动阶段 1..13 的检测模块
    for (int stage = 1; stage <= 13; stage++) {
        appdome_init_varinfo(stage, 0, 0); // @0x189ae0 -> 0x21670c -> 0x217d18 -> 执行对应检测函数
    }
    sub_2165dc();

    // 遍历 __objc_varinfo 启动阶段 14..15 的检测/初始化模块
    for (int stage = 14; stage <= 15; stage++) {
        appdome_init_varinfo(stage, 0, 0);
    }

    // 内存防篡改栈擦除 (通过 mach_vm_region @0x218f40 获取栈上界，定位 "THRD" 0x54485244 哨兵并清零)
    uintptr_t stack_buf[...];
    uintptr_t stack_top = sub_218f40(&stack_buf, ((uintptr_t)&stack_buf) | 0x3ff8);
    if (stack_top != 0) {
        uintptr_t p = (uintptr_t)&stack_buf;
        while (p != stack_top && *(uint64_t *)p != 0x54485244) {
            p += 8;
        }
        while (((p -= 8) & 0x3ff8) != 0) {
            *(uint64_t *)p = 0;
        }
    }
    return 0xad;
}
```

### 2\. \__objc_objinfo 双密钥 XOR 解密函数：0x54cc48

```c
// @0x54cc48 (58 -> 33 blocks)
uint32_t appdome_decrypt_objc_objinfo(void) {
    char seg_name[32];
    // 1. 滚动异或解密 0xc12712 -> "__DATA"
    const uint8_t *enc_seg = (const uint8_t *)0xc12712;
    uint32_t prev = 0;
    for (uint32_t i = 0; ; i++) {
        uint8_t b = enc_seg[i];
        if (!b) { seg_name[i] = '\0'; break; }
        seg_name[i] = ((i * 5) ^ b ^ prev ^ 0x5c) & 0xff;
        prev = ((i * 5) ^ b ^ 0x5c) & 0xff;
    }

    // 2. 遍历自身 Mach-O Load Commands (cmd == LC_SEGMENT_64 = 0x19) 查找 "__DATA" ASLR 偏移 slide
    uint64_t rva_start = *(uint64_t *)0xf0bd50; // 0x6e4b2 (映射后即 0xeac000 + 0x6e4b2 = 0xf1a4b2)
    uint64_t size      = *(uint64_t *)0xf0bd58; // 0x14ce5 (字节大小)
    int64_t  base      = find_segment_slide(seg_name);

    // 3. 以 0x18a034 (x8 加载，sp-96 槽保存) 与 0xf0bd30 双 32 字节密钥就地异或解密 __objc_objinfo
    uint8_t *target = (uint8_t *)(base + rva_start);
    const uint8_t *key1 = (const uint8_t *)0x18a034;
    const uint8_t *key2 = (const uint8_t *)0xf0bd30; // 代码访问 0xf0bd10 + ((i & 0x1f) | 0x20)
    for (uint64_t i = 0; i < size; i++) {
        target[i] ^= key1[i & 31] ^ key2[i & 31];
    }
    return 0x83d6a7f3;
}
```

### 3\. 核心 AES-256-CTR 字符串解密与缓存：0x21bdfc (appdome_decrypt_string_cached) & 0x181fb0

```c
// @0x21bdfc (470 -> 489 blocks; 0x181fb0 为针对 __objc_varlist 的同构简化版)
const char *appdome_decrypt_string_cached(char *out_buf, uint64_t enc_va, uint32_t check_sha_flag) {
    // 1. 先按 enc_va 查全局字符串缓存哈希表 (CityHash/Murmur64 mix 0x9ddfea08eb382d69 @ 0x185f94 / 0x225df4)
    //    (注: 检查所有 5961 处 BL 调用，check_sha_flag 恒为 0)
    if (check_sha_flag == 0) {
        // 2. 展开 AES-256 Key Schedule:
        //    调用 appdome_unmask_aes_tables() (@0x1e8d80) 将 0xefbe88 / 0xefc288 / 0xefc688 / 0xefca88 等 T-table 与 0x55 异或去掩码
        //    密钥直接读取自 0x18a034..0x18a053 (32 bytes)
        AES256_KeySchedule ks;
        aes256_expand_key(&ks, (const uint8_t *)0x18a034);

        // 3. 构造基于虚拟地址的 16 字节小端计数器块与块内字节起始偏移:
        uint32_t ctr_word = (uint32_t)((enc_va >> 4) & 0x0fffffff);
        uint32_t offset   = (uint32_t)(enc_va & 0xf);
        uint8_t  iv[16]   = {0};
        *(uint32_t *)iv   = ctr_word;

        // 4. 逐块 AES-256 ECB 加密计数器得到密钥流，与密文字节异或直到明文出现 '\0'
        for (size_t pos = 0; ; ) {
            uint8_t block_ks[16];
            aes256_encrypt_block_via_ttables(&ks, iv, block_ks);
            while (offset < 16) {
                uint8_t plain = ((const uint8_t *)enc_va)[pos] ^ block_ks[offset];
                out_buf[pos] = (char)plain;
                if (plain == '\0') {
                    return out_buf;
                }
                pos++;
                offset++;
            }
            offset = 0;
            (*(uint32_t *)iv)++;
        }
    } else {
        // check_sha_flag != 0 分支: 解密本镜像 __TEXT/__text 后计算 SHA-1/SHA-256 校验（实测无调用传入非 0）
        ...
    }
}
```

### 4\. 延迟导入解析器 A (0xb26ab0) 与解析器 B (0x56e280 + 0x29d710)

```c
// @0xb26ab0 (62 -> 118 blocks): Resolver A — 32 字节密钥异或解表 + dlsym 缓存
void *appdome_resolve_import_A(uint64_t idx, ...) {
    uint32_t start = ((uint32_t *)0xf74000)[idx];
    uint32_t end   = (idx + 1 < 0x225) ? ((uint32_t *)0xf74000)[idx + 1] : /* end */;
    uint32_t len   = end - start;
    char sym_buf[256];
    const uint8_t *enc_pool = (const uint8_t *)0xf74894;
    const uint8_t *key      = (const uint8_t *)0xc12719;

    // 实际实现包含 32B/8B/1B SIMD 对齐路径
    for (uint32_t i = 0; i < len; i++) {
        sym_buf[i] = enc_pool[start + i] ^ key[(start + i) & 31];
    }
    sym_buf[len] = '\0';
    const char *lookup_name = (sym_buf[0] == '_') ? (sym_buf + 1) : sym_buf;
    void *fn = dlsym(RTLD_DEFAULT, lookup_name);
    ((void **)0xf51110)[idx] = fn;
    return fn;
}

// @0x29d710 (69 -> 73 blocks): BoringSSL EVP AES-256-CBC 解密封装 (服务于 0x56e280 Resolver B)
int appdome_evp_decrypt(const uint8_t *in, uint32_t in_len, const uint8_t *key, const uint8_t *iv, uint8_t *out, int flag) {
    EVP_CIPHER_CTX *ctx = EVP_CIPHER_CTX_new(); // @0xf5558
    const EVP_CIPHER *cipher = EVP_aes_256_cbc(); // @0xeb814
    if (EVP_DecryptInit_ex(ctx, cipher, NULL, key, iv) != 1) {
        EVP_CIPHER_CTX_free(ctx);
        return -1;
    }
    if (!flag) EVP_CIPHER_CTX_set_padding(ctx, 0); // @0xf64d0
    int outl1 = 0, outl2 = 0;
    if (EVP_DecryptUpdate(ctx, out, &outl1, in, in_len) == 1 &&
        EVP_DecryptFinal_ex(ctx, out + outl1, &outl2) == 1) {
        EVP_CIPHER_CTX_free(ctx);
        return outl1 + outl2;
    }
    EVP_CIPHER_CTX_free(ctx);
    return -1;
}
```

### 5\. 自检、防 Hook 与重点检测业务伪代码摘要

```c
// @0xb25968 (appdome_macho_self_verify): 以内联 AES-256-CTR (0x18a034) 解密 0xe8f1c9 -> "objc_getClass"
// @0x32c5d8 (appdome_check_objc_class_hooks): 若开关 0xf0b016 允许，遍历 0xf01000 记录表把监控指针替换为 0x32c40c

// @0x46cf28 (RootHide / Userspace Reboot / mt-bt 检测引擎, 2011 -> 635 blocks):
// 检查全局变量 0xefe3ae 配置位 (bit 0x400000 等)，调用 appdome_decrypt_blob_aes_sha 解密配置键
// ("roothide_userspace_reboot_files", "mt", "bt", "mtDiff", "btDiff", "kernelBT", "detectByMtAndBt", "numberOfMtHits")
// 并调用 sysctl() / difftime() 比对系统启动时间(boot time)与文件系统元数据时间差，识别 RootHide 无根越狱伪重启痕迹。

// @0x48eee0 (设备环境与遥测指纹采集序列化, 1070 -> 225 blocks):
// 根据配置标志按需加密写入/内存解密构造遥测 JSON 键值 ($bluetooth_enabled, $bluetooth_version,
// $brand, $carrier, $has_nfc, $has_telephone, $latitude, $longitude, $manufacturer, $model,
// $os, $os_version, $screen_dpi, $screen_height, $screen_width, $wifi, deviceFaceDown, deviceID,
// kernelInfo, locationState, osVersion, timeZone)。

// @0xb04a3c (GOT/Export 完整性与 LAZIZ 反篡改检测, 3415 -> 44 blocks):
// 解密 "laziz_exports", "got_restore_data", "laziz_exports_arm64", "got_restore_data_arm64" 等配置，
// 通过 dyld_get_image_vmaddr_slide() + NSJSONSerialization (JSONObjectWithData:options:error:) 验证绑定槽是否遭外部重绑定或篡改。

// @0xb8389c (系统最低版本与官方 App Store 签名验证, 1950 -> 49 blocks):
// 解密 "secure_minimum_os_version", "secure_all_signatures", "secure_official_store_signature"，
// 经 sub_2438d4 读取配置策略，依次核对最低兼容 OS 版本与正版商店代码签名，异常时触发 sub_b83d88 / sub_b8a56c 响应。
```

[#逆向分析](https://bbs.kanxue.com/forum-166-1-189.htm) [#基础理论](https://bbs.kanxue.com/forum-166-1-188.htm) [#漏洞相关](https://bbs.kanxue.com/forum-166-1-190.htm) [#程序开发](https://bbs.kanxue.com/forum-166-1-191.htm) [#HOOK注入](https://bbs.kanxue.com/forum-166-1-192.htm) [#系统相关](https://bbs.kanxue.com/forum-166-1-193.htm) [#源码分析](https://bbs.kanxue.com/forum-166-1-194.htm) [#工具脚本](https://bbs.kanxue.com/forum-166-1-195.htm)
