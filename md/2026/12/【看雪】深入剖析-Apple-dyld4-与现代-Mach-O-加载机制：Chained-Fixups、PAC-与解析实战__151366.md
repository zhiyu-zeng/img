---
title: 【看雪】深入剖析 Apple dyld4 与现代 Mach-O 加载机制：Chained Fixups、PAC 与解析实战
source: https://bbs.kanxue.com/thread-294108.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-31T15:55:42+08:00
trace_id: 7b74c85d-1aee-422e-810f-d38bdacc54cd
content_hash: da566a0dfaaa82f7f4e0cccca1ee8b2b1561a0b4e196d05cced8553e636d8b41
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
notion_page_id: 44775244-d011-8199-a7a6-db577ad927fa
ioc: null
---

> **核心导读（TL;DR）**
> 
> 1.  **为什么传统 Mach-O 逆向脚本在新版 iOS/macOS 二进制上频频失效？** 从 iOS 15 / macOS 12 开始，苹果已全面启用 `dyld4` ，以 **`LC_DYLD_CHAINED_FIXUPS`** （页内指针链表）与 **`LC_DYLD_EXPORTS_TRIE`** （ULEB128 压缩前缀树）取代了经典的 `LC_DYLD_INFO_ONLY` ；原 `__DATA,__la_symbol_ptr` 被合并进只读的 `__DATA_CONST,__got` （arm64e 为 `__auth_got` ）；C/C++ 静态构造器也从 `__DATA_CONST,__mod_init_func` 迁移至只读的 **`__TEXT,__init_offsets`**。
> 2.  **硬核原理解析**：本文严格对照 Xcode SDK 官方头文件 `<mach-o/fixup-chains.h>` 、 `<mach-o/loader.h>` 与开源 `dyld4` 源码，系统拆解 `PrebuiltLoader` / `JustInTimeLoader` 双轨加载、AMFI 安全策略裁剪、XNU Page-in Linking 按页修复、 `Chained Fixups` 位域与 `arm64e` PAC 硬件签发、 `Exports Trie` 结构以及 Pre-main 完整调度时序，并结合真实 `otool -s` 原始十六进制字节进行 **手工逐位解码对照**。
> 3.  **实战可复现**：文末附带一份 **零第三方依赖的 Python 3 完整解析器**，可对任意 `arm64` / `arm64e` / Fat Mach-O 同步还原 `__init_offsets` 、 `Exports Trie` 与全部 `Bind` / `Rebase` / `PAC Auth` 记录，并附本机编译样本与系统 `/bin/ls` 的实测输出。

* * *

## 一、从 dyld2 到 dyld4：三次架构跃迁背后的工程动机

回顾苹果动态链接器的演进，所有看似复杂的格式变动，本质上都服务于三个硬指标： **压缩冷启动耗时**、 **消除启动期全量写脏 `__DATA` 页带来的 COW 内存膨胀**、以及 **配合 `arm64e` 硬件 PAC 强化内存防篡改**。

| 演进维度 | dyld2 (经典时代) | dyld3 (iOS 11 ~ 14) | dyld4 (iOS 15+ 现代架构) |
| --- | --- | --- | --- |
| **核心加载模型** | 每次启动全量实时解析 | 预编译 Launch Closure | `PrebuiltLoader` + JIT 双轨合一 |
| **绑定/重定位** | `LC_DYLD_INFO_ONLY` 字节码流 | 仍兼容传统 Opcode | `LC_DYLD_CHAINED_FIXUPS` 页内链表 |
| **导出符号表** | 内嵌于 `LC_DYLD_INFO_ONLY` | 内嵌于 `LC_DYLD_INFO_ONLY` | 独立 `LC_DYLD_EXPORTS_TRIE` |
| **外部函数指针** | `__DATA,__la_symbol_ptr` | 逐步向 `__got` 迁移 | 统一合并入 `__DATA_CONST,__got` |
| **内存修复时机** | 启动期全量写穿 `__DATA` | 启动期集中修复 | 协同 XNU 内核 Page-in Linking |
| **C/C++ 构造器** | `__mod_init_func` (64b 指针) | `__mod_init_func` | `__TEXT,__init_offsets` (32b 偏移) |
| **硬件安全联动** | 基础 ASLR | 早期 PAC 支持 | PAC 元数据直接编码进 Chained 链 |

* * *

## 二、dyld4 内部启动全景：双轨 Loader、AMFI 安全裁剪与 Page-in Linking

### 2.1 启动主链路与核心对象职责

当 XNU 内核完成 `execve` 并将主程序与 `dyld` 映射入进程地址空间后，CPU 从 `dyld` 的汇编入口 `_dyld_start` 开始执行（负责对齐栈指针并将内核压栈的 `KernelArgs` 传给 `dyld4::start()` ）。整条启动链路围绕三个核心抽象展开：

1.  **`dyld4::SyscallDelegate`**：对所有底层内核交互（ `open` / `stat` / `mmap` / `fcntl` / `amfi` 查询等）做抽象隔离，使同一份 `dyld4` 代码既可运行于真实进程，也可在系统构建期离线预编译 `dyld_shared_cache` 内的加载图。
2.  **`dyld4::ProcessConfig`**：启动期只读配置快照，由 `Process` （主镜像、架构、参数）、 `Security` （AMFI 与签名策略）、 `PathOverrides` （裁剪后的 `DYLD_*` 路径覆盖）与 `DyldCache` （共享缓存基址与 UUID）四大子模块构成。
3.  **`Loader` 双轨多态架构**：
    -   **`PrebuiltLoader`**：系统共享缓存内全部系统库，以及第三方 App 首次冷启动后由 dyld4 持久化到磁盘的预编译加载图（ `PrebuiltLoaderSet` ）。其中已预先序列化好三类高开销数据：① 依赖拓扑索引（ `LoaderRef` 数组）；② 已解析的导入符号目标偏移；③ ObjC 运行时预优化表（Class / Selector / Protocol 去重索引）。热启动时直接复用，几乎跳过符号查找。
    -   **`JustInTimeLoader`**：当预编译图缺失或失效（如 App 首次安装/升级、共享缓存版本变更、调试器附加或启用了合法的 `DYLD_INSERT_LIBRARIES` ）时，自动走 `JustInTimeLoader::makeJustInTimeLoaderDisk()` 完成实时解析，并在满足条件时尝试异步生成新的 `PrebuiltLoaderSet` 。

```rust
XNU execve()
   │
   ▼
_dyld_start (对齐 SP，传递 KernelArgs*)
   │
   ▼
dyld4::start()
   ├── 1. 构造 ProcessConfig
   │        ├── Security::getAMFI() -> 向内核查询 AMFI 策略位 & CS_RESTRICT
   │        └── Security::pruneEnvVars() -> 受限进程直接在栈上原地擦除 DYLD_* 环境变量
   ├── 2. 构造 RuntimeState (尝试加载 PrebuiltLoaderSet，失效则回退 JustInTimeLoader)
   ├── 3. 递归映射依赖镜像 (dyld_shared_cache 优先 -> 磁盘 Mach-O)
   ├── 4. 修复指针与绑定 (满足条件交由 XNU Page-in Linking；其余由 dyld4 现场执行 Fixups)
   ├── 5. 初始化 libSystem -> 触发 _objc_init 向 dyld4 注册镜像加载/初始化回调
   ├── 6. 按依赖拓扑逆序执行各镜像 Initializers (+load -> __init_offsets / __mod_init_func)
   └── 7. 跳转至主程序 LC_MAIN (main)
```

#### 真机实测：拆解 iOS 16.7.16 磁盘上的.dyld4 (PrebuiltLoaderSet) 文件头

在 iOS 真机上，应用首次冷启动后会于自身沙盒 `Library/Caches/com.apple.dyld/<AppName>.dyld4` 下落盘一份权限为 `0400` 的只读预编译缓存。直接从 iPhone X（iOS 16.7.16）提取系统 `Passbook.dyld4` （9,080 字节），查看其前 112 字节：

```text
  +0x00: 64 34 70 73 47 86 2b 4d 78 23 00 00 01 00 00 00  |d4psG.+Mx#......|
  +0x10: 50 00 00 00 00 00 00 00 00 00 00 00 54 00 00 00  |P...........T...|
  +0x20: 00 00 00 00 00 00 00 00 90 15 00 00 d8 1a 00 00  |................|
  +0x30: 30 1f 00 00 00 00 00 00 40 27 d3 61 00 00 00 00  |0.......@'.a....|
  +0x40: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00  |................|
  +0x50: 64 00 00 00 8f 97 04 52 c9 e3 3e 88 b1 14 fe b1  |d......R..>.....|
  +0x60: 86 4b c9 e0 64 79 34 6c 35 01 00 80 50 00 b6 00  |.K..dy4l5...P...|
```

逐字段核验（并直接对照 `/usr/lib/dyld` 反汇编确认）：

-   **`+0x00` (`"d4ps"`)**： `PrebuiltLoaderSet::kMagic` 魔数（dyld4 PrebuiltLoaderSet）；
-   **`+0x04` (`0x4d2b8647`)**： `versionHash` ，dyld 版本布局哈希（系统升级后哈希变化，旧缓存自动失效）；
-   **`+0x08` (`0x2378 = 9080`)**：整份 `.dyld4` 缓存文件精确字节长度；
-   **`+0x0c` (`1`) / `+0x10` (`0x50`)**： `loadersArrayCount = 1` ， `loadersArrayOffset = 0x50` → 读取 `+0x50` 得偏移 `0x64` ，恰好指向 `+0x64` 处的 **`"dy4l"`** （ `Loader::kMagic` ，即该 App 主二进制的 `PrebuiltLoader` 结构）；
-   **`+0x1c` (`0x54`)**： `dyldCacheUUIDOffset = 0x54` → `+0x54 ~ +0x63` 存放 16 字节当前系统 `dyld_shared_cache` UUID，与共享缓存强绑定；
-   **`+0x28` (`0x1590`) / `+0x2c` (`0x1ad8`) / `+0x30` (`0x1f30`)**：分别对应 `PrebuiltLoaderSet::objcSelectorMap()` 、 `objcClassMap()` 、 `objcProtocolMap()` 三张预计算 ObjC 哈希表偏移（实测反汇编 `/usr/lib/dyld` 可见三个函数分别直接执行 `ldr w8, [x0, #0x28]` / `#0x2c` / `#0x30` ）。

### 2.2 ProcessConfig::Security 环境变量剪枝决策链

在 iOS 安全研究中，常遇到“明明设置了 `DYLD_INSERT_LIBRARIES` 或 `DYLD_PRINT_LIBRARIES` ，进程却毫无反应”的现象，其底层决定权就在 `dyld4::ProcessConfig::Security` ：

-   **内核策略查询**：调用 `amfi_check_dyld_policy_self(inputFlags, &outputFlags)` （最终陷入内核 AMFI 扩展），同时结合 `csops(getpid(), CS_OPS_STATUS, ...)` 检查签名标志 `CS_RESTRICT (0x800)` / `CS_ENFORCEMENT (0x1000)` 、检测主程序是否存在 `__RESTRICT,__restrict` 特殊段，以及 `issetugid()` 提权态。
-   **策略位映射**：内核返回的 `outputFlags` 直接拆解为精细权限门控，包括：
    -   `AMFI_DYLD_OUTPUT_ALLOW_PATH_VARS` （是否允许 `DYLD_INSERT_LIBRARIES` / `DYLD_LIBRARY_PATH` ）
    -   `AMFI_DYLD_OUTPUT_ALLOW_PRINT_VARS` （是否允许 `DYLD_PRINT_*` 调试日志）
    -   `AMFI_DYLD_OUTPUT_ALLOW_AT_PATH` （是否允许 `@executable_path` / `@rpath` 等扩展路径）
    -   `AMFI_DYLD_OUTPUT_ALLOW_LIBRARY_INTERPOSING` （是否允许 `__DATA,__interpose` 函数插桩）
    -   `AMFI_DYLD_OUTPUT_ALLOW_CUSTOM_SHARED_CACHE` （是否允许自定义共享缓存）
-   **原地擦除**：只要某类权限未获内核放行， `ProcessConfig::Security::pruneEnvVars()` 便直接在进程初始环境变量表 `envp[]` 上 **抹除对应条目**，确保后续加载逻辑与用户态 `getenv()` 均无法感知。

### 2.3 XNU Page-in Linking：把指针修复推迟到缺页中断

`dyld4` 引入 `LC_DYLD_CHAINED_FIXUPS` 的最大工程红利，是打通了与 XNU 内核的 **Page-in Linking** 协作：

-   传统模式下，即便一个大型 App 的 `__DATA` 段有 500 页、冷启动期间只用到其中 20 页，dyld 也必须在 `main()` 前把 500 页全部写一遍完成 `Rebase` / `Bind` ，直接制造 500 页不可回收的脏内存（Dirty Pages）。
-   启用 Page-in Linking 后，dyld4 只需把 `dyld_chained_starts_in_segment` 元数据与解析好的绑定目标数组注册给内核；进入 `main()` 时未访问的 `__DATA` 页仍保持干净映射。直到 CPU 首次触及第 `p` 页触发硬件缺页中断（Page Fault）时， **XNU 内核在 `vm_fault` 路径里根据 `page_start[p]` 顺着页内链表一次性完成这一页的 `Rebase` / `Bind` 和 PAC 签发**！
-   若镜像不满足内核 Page-in 条件（如被调试器附加、含特殊 interposing、或处于不支持该特性的运行环境），dyld4 则自动回退到用户态 `Loader::applyFixupsGeneric()` 现场遍历链表完成修补。

### 2.4 dyld_all_image_infos：运行期镜像与 dyld_shared_cache 观测中枢

在逆向分析、崩溃符号化（Crash Reporter）与调试器（LLDB）附着时，除了调用公开的 `_dyld_image_count()` / `_dyld_get_image_header()` 外，底层还可以直接通过 Mach 接口 `task_info(mach_task_self(), TASK_DYLD_INFO, ...)` 拿到 dyld4 维护的全局元数据结构体 **`struct dyld_all_image_infos`** （定义见 `<mach-o/dyld_images.h>` ）：

```c
// 通过 Mach task_info 直接定位 dyld_all_image_infos（不经 libdyld 封装函数）
struct task_dyld_info dyld_info = {0};
mach_msg_type_number_t count = TASK_DYLD_INFO_COUNT;
if (task_info(mach_task_self(), TASK_DYLD_INFO, (task_info_t)&dyld_info, &count) == KERN_SUCCESS) {
    const struct dyld_all_image_infos *infos =
        (const struct dyld_all_image_infos *)(uintptr_t)dyld_info.all_image_info_addr;
    // 核心观测字段（<mach-o/dyld_images.h>）：
    //   infos->infoArray / infoArrayCount     -> 全部已加载镜像基址与文件路径
    //   infos->dyldImageLoadAddress           -> dyld 自身加载基址
    //   infos->sharedCacheBaseAddress         -> dyld_shared_cache 运行期基址
    //   infos->sharedCacheSlide               -> 共享缓存 ASLR 随机滑动值
    //   infos->sharedCacheUUID[16]            -> 当前系统共享缓存 128-bit UUID
    //   infos->uuidArray / uuidArrayCount     -> 非共享缓存（磁盘独立）镜像的 UUID 表
    //   infos->notification                   -> dyld_debugger_notification (LLDB 镜像加载断点钩子)
}
```

> **冷知识**： `dyld_all_image_infos->notification` 指向的正是 dyld 内部供调试器挂接的空通知函数（经典名称 `gdb_image_notifier` / `_dyld_debugger_notification` ，正常指令流仅一条无栈帧叶子 `RET` ），每当进程 `dlopen` 新镜像时 dyld 都会调用它；LLDB 只需在此处下断点即可实时感知所有动态库加载，因此反调试检测中也常见校验该函数入口首条指令是否为 `RET (0xD65F03C0)` 。

* * *

## 三、字节级拆解 LC_DYLD_CHAINED_FIXUPS

### 3.1 为什么“页内指针链表”能实现 O(1) 按页修复？

`LC_DYLD_CHAINED_FIXUPS (0x80000034)` 的设计精髓在于 **就地复用磁盘空间**：一个待修复的 64 位指针在尚未加载到内存时，磁盘上原本只需要填全零或占位地址；苹果直接利用这 64 位空间编码出 **当前指针的修复指令（Bind/Rebase/PAC）+ 指向同页下一个待修复指针的步长偏移 `next`**。

对照 Apple 官方 `<mach-o/fixup-chains.h>` ，整个载荷呈清晰的三级索引结构：

```go
__LINKEDIT 中的 LC_DYLD_CHAINED_FIXUPS (cmd = 0x80000034)
│
├── [+0x00] struct dyld_chained_fixups_header (28 Bytes)
│     ├── fixups_version  (uint32) = 0
│     ├── starts_offset   ───────────────────────┐
│     ├── imports_offset  ───────────────────────┼───────────┐
│     ├── symbols_offset  ───────────────────────┼───────────┼───────────┐
│     ├── imports_count   (uint32)               │           │           │
│     ├── imports_format  (1=IMPORT, 2=ADDEND, 3=ADDEND64)   │           │
│     └── symbols_format  (0=明文C串, 1=zlib压缩) │           │           │
│                                                ▼           │           │
├── [starts_offset] struct dyld_chained_starts_in_image      │           │
│     ├── seg_count       (与 LC_SEGMENT_64 顺序一一对应)      │           │
│     └── seg_info_offset[seg_idx] (0 表示该段无修复，如 __PAGEZERO/__TEXT)
│           │                                                │           │
│           ▼                                                │           │
│     struct dyld_chained_starts_in_segment                  │           │
│       ├── size            (uint32)                         │           │
│       ├── page_size       (uint16: arm64 为 0x4000 = 16KB) │           │
│       ├── pointer_format  (uint16: 决定 64 位位域与 stride)  │           │
│       ├── segment_offset  (uint64: 段相对 __TEXT 虚拟偏移)  │           │
│       ├── max_valid_pointer (uint32: 仅 32 位系统使用)      │           │
│       ├── page_count      (uint16)                         │           │
│       └── page_start[page_count] (uint16 数组):             │           │
│             ├── 0xFFFF (START_NONE)  -> 该页无待修复指针     │           │
│             ├── bit15==0             -> 该页首节点页内偏移   │           │
│             └── bit15==1 (START_MULTI) -> 低 15 位为溢出池索引│           │
│                                                            ▼           │
├── [imports_offset] dyld_chained_import[imports_count]                  │
│     └── 编码: lib_ordinal | weak_import | name_offset (+ 可选 addend)   │
│                                                                        ▼
└── [symbols_offset] 符号名字符串池 ("_humanize_number\0_tgetent\0...")
```

> **进阶细节： `DYLD_CHAINED_PTR_START_MULTI (0x8000)` 多链表溢出机制**  
> 为什么单页里有时会出现多条链？算一下不同格式的“单步最大跨度 (`max_next × stride`)”就明白了：
> 
> -   在 `arm64e` 用户态（ `next` 宽 11 bit、 `stride = 8` ）下， `2047 × 8 = 16,376 = 0x3FF8` ，刚好覆盖 16KB 页内从 `0x0000` 到最后一个 8 字节对齐槽位 `0x3FF8` 的全跨度，通常单链即可走完；
> -   但在 **32 位指针格式** （ `DYLD_CHAINED_PTR_32` 的 `next` 仅 5 bit、 `stride = 4` ，单步最多跳 `31 × 4 = 124` 字节）或 **`stride = 4` 的 `arm64e` 内核/固件格式** （ `2047 × 4 = 8,188` 字节，小于 16KB 页宽）下，若同一页内相邻两个待修复指针间距超过单步极限，单链就会“跳不到”。
> 
> 此时链接器会将 `page_start[p]` 最高位置 `1` （ `0x8000` ），低 15 位作为下标索引到紧随 `page_start[]` 之后的溢出表，逐项取出多个链首偏移，直到遇到带 `DYLD_CHAINED_PTR_START_LAST (0x8000)` 标记的末项。

### 3.2 导入表三种格式与特殊 lib_ordinal 语义

`dyld_chained_fixups_header.imports_format` 支持三种紧凑程度递增的结构（来自 `<mach-o/fixup-chains.h>` ）：

| `imports_format` | C 结构体与单条尺寸 | 字段位宽 | 适用场景 |
| --- | --- | --- | --- |
| **`1`** | `dyld_chained_import` (**4 Bytes**) | `lib_ordinal:8` / `weak_import:1` / `name_offset:23` | 绝大多数常规二进制（addend 为 0 或可放入指针位域） |
| **`2`** | `dyld_chained_import_addend` (**8 Bytes**) | 同上 4B + `int32_t addend` | 存在超出指针位域范围的大偏移导入（如 `&ext_arr[1000]` ） |
| **`3`** | `dyld_chained_import_addend64` (**16 Bytes**) | `lib_ordinal:16` / `weak:1` / `res:15` / `name_offset:32` + `int64_t addend` | 依赖库超过 240 个或符号池超过 8MB 的超大型二进制 |

其中 `lib_ordinal` 为 `1..N` 时按顺序对应第 `N` 个 `LC_LOAD*_DYLIB` 加载命令；为负值/高段特殊值时对应 `<mach-o/loader.h>` 定义的 4 个保留查找域：

-   `0` (`BIND_SPECIAL_DYLIB_SELF`)：当前镜像自身；
-   `-1` (`BIND_SPECIAL_DYLIB_MAIN_EXECUTABLE`)：主可执行程序；
-   `-2` (`BIND_SPECIAL_DYLIB_FLAT_LOOKUP`)：扁平命名空间全局查找；
-   `-3` (`BIND_SPECIAL_DYLIB_WEAK_LOOKUP`)：弱定义符号合并查找。

### 3.3 指针位域精解：arm64 vs arm64e PAC 硬件签发

#### (1) 标准 arm64：DYLD_CHAINED_PTR_64 (2) 与 DYLD_CHAINED_PTR_64_OFFSET (6)（stride = 4）

```c
// 来源：Apple <mach-o/fixup-chains.h>
struct dyld_chained_ptr_64_bind {
    uint64_t ordinal  : 24,  // imports[] 下标
             addend   :  8,  // 0..255 字节偏移
             reserved : 19,  // 恒 0
             next     : 12,  // 下一节点偏移 = next * 4 字节（0 表示本链结束）
             bind     :  1;  // == 1
};

struct dyld_chained_ptr_64_rebase {
    uint64_t target   : 36,  // format=2 为链接期 vmaddr；format=6 为相对 __TEXT 基址的 runtimeOffset
             high8    :  8,  // 写回指针高 8 位 [63:56]（如 C++ RTTI 非唯一 typeinfo 的 0x80 标记或 TBI 扩展位）
             reserved :  7,  // 恒 0
             next     : 12,  // 下一节点偏移 = next * 4 字节
             bind     :  1;  // == 0
};
```

#### (2) arm64e PAC：DYLD_CHAINED_PTR_ARM64E (1) / USERLAND (9) / USERLAND24 (12)（stride = 8）

```c
// 来源：Apple <mach-o/fixup-chains.h>
struct dyld_chained_ptr_arm64e_auth_bind {
    uint64_t ordinal   : 16, // USERLAND24 (format=12) 中扩展为 24 bit，zero 缩为 8 bit
             zero      : 16,
             diversity : 16, // 16-bit 类型/上下文多样性盐值
             addrDiv   :  1, // 1 表示将当前指针槽位虚拟地址混入 PAC modifier
             key       :  2, // 0=IA, 1=IB (指令指针), 2=DA, 3=DB (数据指针)
             next      : 11, // 下一节点偏移 = next * 8 字节
             bind      :  1, // == 1
             auth      :  1; // == 1 (需硬件 PAC 签名)
};

struct dyld_chained_ptr_arm64e_auth_rebase {
    uint64_t target    : 32, // 相对镜像基址的 32 位 runtimeOffset
             diversity : 16,
             addrDiv   :  1,
             key       :  2,
             next      : 11,
             bind      :  1, // == 0
             auth      :  1; // == 1
};
```

**PAC 硬件签发细节**：当 `auth == 1` 时，dyld4（或 XNU 内核）解析出目标未签名真实地址 `rawTarget` 后，按以下规则构造 64 位上下文修饰符 `modifier` 并执行对应 PAC 指令签发指针：

```c
uint64_t modifier = diversity;
if (addrDiv) {
    // 将 16-bit diversity 放在高 16 位，当前指针槽位虚拟地址放在低 48 位（blended discriminator）
    modifier = ((uint64_t)diversity << 48) | ((uintptr_t)&slot & 0x0000FFFFFFFFFFFFULL);
}
// key==0 -> PACIA(rawTarget, modifier)   key==1 -> PACIB(rawTarget, modifier)
// key==2 -> PACDA(rawTarget, modifier)   key==3 -> PACDB(rawTarget, modifier)
```

正因为 `addrDiv == 1` 将 **指针存放槽位自身的内存地址** 混入了签名，即便攻击者从其他地方偷到一个合法签名的函数指针，直接拷贝进 `__DATA_CONST,__auth_got` 槽位也会在 `BLRAA` / `BRAA` 指令处因认证失败而崩溃。

* * *

### 3.4 全字节实战：手算 LC_DYLD_CHAINED_FIXUPS 120 字节完整载荷与原始槽位

光看结构体容易发虚，下面直接拿 `demo_full` （ `arm64` ）与 `/bin/ls` （ `arm64e` ）两份真实二进制的 **完整原始十六进制字节** 手算一遍，再和苹果官方 `dyld_info -fixups` 交叉核验。

#### 案例 A：逐字节解剖 demo_full 全部 120 字节 LC_DYLD_CHAINED_FIXUPS 载荷（fileoff = 0xc000）

```text
  +0x00 (0xc000): 00 00 00 00 20 00 00 00 68 00 00 00 6c 00 00 00  |.... ...h...l...|
  +0x10 (0xc010): 01 00 00 00 01 00 00 00 00 00 00 00 00 00 00 00  |................|
  +0x20 (0xc020): 05 00 00 00 00 00 00 00 00 00 00 00 18 00 00 00  |................|
  +0x30 (0xc030): 30 00 00 00 00 00 00 00 18 00 00 00 00 40 06 00  |0............@..|
  +0x40 (0xc040): 00 40 00 00 00 00 00 00 00 00 00 00 01 00 00 00  |.@..............|
  +0x50 (0xc050): 18 00 00 00 00 40 06 00 00 80 00 00 00 00 00 00  |.....@..........|
  +0x60 (0xc060): 00 00 00 00 01 00 00 00 01 02 00 00 00 5f 70 75  |............._pu|
  +0x70 (0xc070): 74 73 00 00 00 00 00 00                          |ts......|
```

逐字节对照还原（全部小端序）：

-   **`+0x00 ~ +0x1b` （ `dyld_chained_fixups_header` ，28B + 4B 对齐）**：
    -   `fixups_version = 0` 、 `starts_offset = 0x20` 、 `imports_offset = 0x68` 、 `symbols_offset = 0x6c` 、 `imports_count = 1` 、 `imports_format = 1 (DYLD_CHAINED_IMPORT)` 、 `symbols_format = 0` 。
-   **`+0x20 ~ +0x37` （ `dyld_chained_starts_in_image` ）**：
    -   `seg_count = 5` （依次对应 `__PAGEZERO` 、 `__TEXT` 、 `__DATA_CONST` 、 `__DATA` 、 `__LINKEDIT` ）；
    -   `seg_info_offset[0..4] = {0, 0, 0x18, 0x30, 0}` → 分别指向 `+0x20+0x18 = +0x38` （ `__DATA_CONST` ）与 `+0x20+0x30 = +0x50` （ `__DATA` ）。
-   **`+0x38 ~ +0x4f` （ `__DATA_CONST` 的 `dyld_chained_starts_in_segment` ）**：
    -   `size = 0x18 (24B)` 、 `page_size = 0x4000 (16KB)` 、 `pointer_format = 0x0006 (PTR_64_OFFSET)` 、 `segment_offset = 0x4000` 、 `max_valid_pointer = 0` 、 `page_count = 1` 、 `page_start[0] = 0x0000` 。
-   **`+0x50 ~ +0x67` （ `__DATA` 的 `dyld_chained_starts_in_segment` ）**：
    -   `size = 0x18` 、 `page_size = 0x4000` 、 `pointer_format = 0x0006` 、 `segment_offset = 0x8000` 、 `page_count = 1` 、 `page_start[0] = 0x0000` 。
-   **`+0x68 ~ +0x6b` （ `dyld_chained_import[0]` ）**： `01 02 00 00` → `uint32_t = 0x00000201`
    -   `bits[7:0] = 0x01` → `lib_ordinal = 1` （ `libSystem.B.dylib` ）；
    -   `bit[8] = 0` → `weak_import = 0` ；
    -   `bits[31:9] = 0x000001` → `name_offset = 1` （跳过 `+0x6c` 处的空串哨兵 `0x00` ，指向 `+0x6d` 的 `"_puts\0"` ！）。

#### 案例 B：手算 demo_full \__DATA,\__data 的 PTR_64_OFFSET 页内链表

用 `otool -s __DATA __data` 查看磁盘原始字节（每 32 位一组小端显示）：

```
Contents of (__DATA,__data) section
0000000100008000    00000000 80100000 0000060c 00100000
0000000100008010    00000580 00000000
```

按 64 位小端整数还原这 3 个连续槽位，逐位手算：

1.  **槽位 1 `@ 0x100008000`**：原始值 **`0x80100000_00000000`**
    -   `bit[63] = 1` → **`BIND`**；
    -   `bits[62:51] = 0x002` → `next = 2` ，因 `PTR_64_OFFSET` 步长 `stride = 4` ，下一节点偏移 `2 × 4 = +8` 字节 → **`0x100008008`**；
    -   `bits[31:24] = 0x00` （ `addend = 0` ）， `bits[23:0] = 0x000000` （ `ordinal = 0` → 导入表第 0 项 `_puts` ）。
2.  **槽位 2 `@ 0x100008008`**：原始值 **`0x00100000_0000060c`**
    -   `bit[63] = 0` → **`REBASE`**；
    -   `bits[62:51] = 0x002` → `next = 2` ，下一节点 `+8` 字节 → **`0x100008010`**；
    -   `bits[43:36] = 0x00` （ `high8 = 0` ）， `bits[35:0] = 0x60c` → `__TEXT (0x100000000) + 0x60c = 0x10000060c` （指向字符串常量 `"hello_chained_rebase"` ）。
3.  **槽位 3 `@ 0x100008010`**：原始值 **`0x00000000_00000580`**
    -   `bit[63] = 0` → **`REBASE`**；
    -   `bits[62:51] = 0x000` → **`next = 0` （本页链表终止）**；
    -   `bits[35:0] = 0x580` → `0x100000000 + 0x580 = 0x100000580` （指向内部函数 `_exported_add` ）。

#### 案例 C：手算 macOS 系统 arm64e /bin/ls 的 AUTH_BIND 字节

执行 `otool -arch arm64e -s __DATA_CONST __auth_got /bin/ls` ，取前 16 字节：

```
Contents of (__DATA_CONST,__auth_got) section
0000000100008000    00000000 c0090000 00000001 c0090000
```

拆解第 1 个槽位 `@ 0x100008000` 的 64 位值 **`0xC0090000_00000000`** （高 32 位 `0xC0090000` 展开为二进制 `1100 0000 0000 1001 0000 0000 0000 0000` ）：

-   `bit[63] = 1` （ `auth = 1` ，启用 PAC）；
-   `bit[62] = 1` （ `bind = 1` ，外部绑定）；
-   `bits[61:51] = 0b00000000001 = 1` （ `next = 1` ， `stride = 8` → 下一槽位 `+8` 字节即 `0x100008008` ）；
-   `bits[50:49] = 0b00` （ `key = 0` → **`IA`** 指令指针密钥）；
-   `bit[48] = 1` （ `addrDiv = 1` ，混入槽位地址 `0x100008000` ）；
-   `bits[47:32] = 0x0000` （ `diversity = 0x0000` ）；
-   `bits[15:0] = 0x0000` （ `ordinal = 0` → `libutil/_humanize_number` ）。

对比苹果官方 `dyld_info -arch arm64e -fixups /bin/ls` 的输出：

```
__DATA_CONST  __auth_got  0x100008000  auth-bind  libutil/_humanize_number (div=0x0000 ad=1 key=IA)
__DATA_CONST  __auth_got  0x100008008  auth-bind  libncurses.5/_tgetent (div=0x0000 ad=1 key=IA)
```

每一位完全严丝合缝！

#### 案例 D：真机 iOS 16.7.16 /usr/libexec/amfid 实测 addend=+0x10 与 high8=0x80

从真机 iOS 16.7.16 拉取系统进程 `/usr/libexec/amfid` ，查看 `__DATA_CONST,__const` 中 `@ 0x100010de8` 起连续 16 字节：

```
Contents of (__DATA_CONST,__const) section
0000000100010de8    100000f0 80100000 0000f111 00100800
```

这里同时出现了两个极易写漏的真实边界场景（格式为 `PTR_64_OFFSET` ， `stride = 4` ）：

1.  **`@ 0x100010de8`** （ `0x80100000_100000f0` ）：
    -   `bit[63] = 1` （ `BIND` ）， `bits[62:51] = 2` （ `+8B` 指向 `0x100010df0` ）；
    -   **`bits[31:24] = 0x10`** → 真实非零 `addend = +0x10` （C++ vtable 指针跳过前 16 字节 offset-to-top 与 RTTI 头）；
    -   `bits[23:0] = 0x0000f0` （ `ordinal = 240` → `libc++/__ZTVN10__cxxabiv120__si_class_type_infoE + 0x10` ）。
2.  **`@ 0x100010df0`** （ `0x00100800_0000f111` ）：
    -   `bit[63] = 0` （ `REBASE` ）， `bits[62:51] = 2` （ `+8B` ）；
    -   **`bits[43:36] = 0x80`** → 高 32 位 `0x00100800` 的 `bits[11:4]` 正好是 **`high8 = 0x80`**！
    -   合成目标地址： `(0x80 << 56) | (0x100000000 + 0xf111) = 0x800000010000F111` ——这是 Apple ARM64 C++ ABI 中非唯一 RTTI `typeinfo` 指针的最高位标记。如果自写解析器忽略了 `(high8 << 56)` ，还原出的地址就会错失最高字节！

### 3.5 调用链闭环：现代 \__TEXT,\__stubs 与 arm64e \__TEXT,\__auth_stubs 真实反汇编

在旧版 `dyld2` 时代，调用外部函数的路径是： `BL __stubs` → 读取 `__DATA,__la_symbol_ptr` → 首次跳转 `__TEXT,__stub_helper` → 调用 `dyld_stub_binder` 动态解析并回写。而在 Chained Fixups 架构下， **`__stub_helper` 与 `dyld_stub_binder` 已彻底消失**！直接查看真实反汇编即可闭环印证：

```
; 1. 现代 arm64 (demo_full) 的 __TEXT,__stubs — 直接从 __DATA_CONST,__got (0x100004000) 取址跳转
00000001000005ec  adrp  x16, 4 ; 0x100004000 (__DATA_CONST,__got)
00000001000005f0  ldr   x16, [x16]           ; 读取已绑定的 _puts 真实地址
00000001000005f4  br    x16                  ; 直接尾跳，全程无懒绑定 stub_helper

; 2. 现代 arm64e (/bin/ls) 的 __TEXT,__auth_stubs — 硬件 PAC 验签跳转闭环！
00000001000042a4  adrp  x17, 4 ; 0x100008000 (__DATA_CONST,__auth_got)
00000001000042a8  add   x17, x17, #0x28      ; X17 = 0x100008028 (槽位自身地址 &slot!)
00000001000042ac  ldr   x16, [x17]           ; X16 = dyld/内核按 key=IA, div=0, addrDiv=1 签发的 ___assert_rtn
00000001000042b0  braa  x16, x17             ; 用 Key IA + modifier=X17(&slot) 硬件验签，通过才跳转！
```

注意最后这条 **`braa x16, x17`**——它完美呼应了 3.4 节从 `/bin/ls` `__auth_got` 磁盘字节里手算出来的 **`[PAC key=IA, div=0x0000, addrDiv=1]`**： `braa` 对应 `Key IA` ，第二操作数 `x17` 恰好是槽位自身地址 `&slot` （高位 `diversity = 0` ），从磁盘位域、dyld/内核签发到 CPU 硬件验签形成 100% 闭环！

* * *

## 四、LC_DYLD_EXPORTS_TRIE 深度拆解：ULEB128 压缩前缀树

除了绑定表迁移至 `LC_DYLD_CHAINED_FIXUPS` ，现代 Mach-O 还把导出符号信息独立封装进了 **`LC_DYLD_EXPORTS_TRIE (0x80000033)`**。其底层采用 **Prefix Trie（压缩前缀树）+ ULEB128 变长无符号整数** 编码，大幅压缩了拥有共同前缀的 C++/ObjC/Swift 导出符号体积，并支持 `O(L)` （ `L` 为符号名长度）的极速符号查找。

### 4.1 Trie 节点二进制布局

每个节点（根节点固定位于偏移 `0` ）由“终结符信息段”和“子节点边表”两部分组成：

```yaml
Node @ offset:
  ├── terminalSize (ULEB128)
  │     └── 若 != 0，说明从根走到当前节点构成一个完整导出符号，紧跟 terminalSize 字节：
  │           ├── flags (ULEB128):
  │           │     ├── bits[1:0]: 0=REGULAR, 1=THREAD_LOCAL, 2=ABSOLUTE
  │           │     ├── 0x04: EXPORT_SYMBOL_FLAGS_WEAK_DEFINITION (弱定义)
  │           │     ├── 0x08: EXPORT_SYMBOL_FLAGS_REEXPORT (重导出 -> 后接 ordinal + alias C串)
  │           │     └── 0x10: EXPORT_SYMBOL_FLAGS_STUB_AND_RESOLVER (后接 stubOffset + resolverOffset)
  │           └── symbolOffset (ULEB128，常规导出相对镜像 __TEXT 基址偏移)
  ├── childCount (uint8，1 字节)
  └── child[0 .. childCount-1]:
        ├── edgeLabel (以 '\0' 结尾的边字符串片段)
        └── childNodeOffset (ULEB128，子节点在 Trie 中的字节偏移)
```

以包含 `__mh_execute_header` 、 `_exported_add` 、 `_exported_weak` 、 `_main` 4 个导出符号的测试程序为例，其在 Trie 中自动合并公共前缀 `"_"` 与 `"exported_"` ：

```rust
(Root: "")
   └── edge "_"
         ├── edge "_mh_execute_header"  --> [terminal: +0x0, regular]
         ├── edge "exported_"
         │     ├── edge "add"           --> [terminal: +0x580, regular]
         │     └── edge "weak"          --> [terminal: +0x5a0, regular | weak-def]
         └── edge "main"                --> [terminal: +0x5a8, regular]
```

### 4.2 逐字节手算 demo_full 全部 80 字节 LC_DYLD_EXPORTS_TRIE

`demo_full` 的整个导出树（ `fileoff = 0xc078`, `size = 80` ）原始字节如下：

```text
  +0x00 (0xc078): 00 01 5f 00 29 00 00 00 00 02 00 00 00 03 00 80  |.._.)...........|
  +0x10 (0xc088): 0b 00 03 04 a0 0b 00 00 02 61 64 64 00 0d 77 65  |.........add..we|
  +0x20 (0xc098): 61 6b 00 12 03 00 a8 0b 00 00 03 5f 6d 68 5f 65  |ak........._mh_e|
  +0x30 (0xc0a8): 78 65 63 75 74 65 5f 68 65 61 64 65 72 00 09 65  |xecute_header..e|
  +0x40 (0xc0b8): 78 70 6f 72 74 65 64 5f 00 17 6d 61 69 6e 00 24  |xported_..main.$|
```

从偏移 `+0x00` 根节点出发手工走一遍：

1.  **`+0x00` （根节点）**： `00` （ `terminalSize=0` ）→ `01` （ `childCount=1` ）→ `5f 00` （边 `"_"` ）→ `29` （子节点偏移 **`+0x29`**）。
2.  **`+0x29` （前缀 `"_"` ）**： `00` （ `terminalSize=0` ）→ `03` （ `childCount=3` ）：
    -   边 `"_mh_execute_header\0"` → 跳 `+0x09` （ `02 00 00 00` ： `terminalSize=2, flags=0, offset=0x0` ）；
    -   边 `"exported_\0"` → 跳 **`+0x17`**；
    -   边 `"main\0"` → 跳 `+0x24` （ `03 00 a8 0b 00` ： `flags=0`, ULEB128 `a8 0b` = `0x28 | (0x0b << 7) = 0x5a8` ）。
3.  **`+0x17` （前缀 `"_exported_"` ）**： `00` （ `terminalSize=0` ）→ `02` （ `childCount=2` ）：
    -   边 `"add\0"` → 跳 **`+0x0d`**： `03` （ `terminalSize=3` ） `00` （ `flags=0` REGULAR） `80 0b` （ULEB128 `(0x80 & 0x7F) | (0x0b << 7) = 0x580` ） `00` （无子节点）→ **`_exported_add @ +0x580`**；
    -   边 `"weak\0"` → 跳 **`+0x12`**： `03` （ `terminalSize=3` ） `04` （ `flags=0x04` `WEAK_DEFINITION` ） `a0 0b` （ULEB128 `0x20 | (0x0b << 7) = 0x5a0` ） `00` → **`_exported_weak @ +0x5a0 [weak-def]`**。

> **逆向视角注意**：很多动态库被 `strip -x` 裁掉本地符号表 `LC_SYMTAB` 后，其对外暴露的全部公开接口仍完整保留在 `LC_DYLD_EXPORTS_TRIE` 中，并且能准确还原弱定义（ `weak-def` ）、重导出（ `re-export` ）与动态解析器（ `resolver` ）属性。

* * *

## 五、从 \__mod_init_func 到 \__TEXT,\__init_offsets：现代 Pre-main 完整时序

现代 Clang / ld64 在链接 arm64/arm64e 二进制时，已默认将 `__attribute__((constructor))` 与 C++ 全局静态对象构造器从 `__DATA_CONST,__mod_init_func` （ `S_MOD_INIT_FUNC_POINTERS = 0x9` ，每项 8 字节绝对地址）迁往 **`__TEXT,__init_offsets`** （ `S_INIT_FUNC_OFFSETS = 0x16` ，定义见 `<mach-o/loader.h>` ）：

| 对比维度 | `__DATA_CONST,__mod_init_func` (旧) | `__TEXT,__init_offsets` (现代默认) |
| --- | --- | --- |
| **节区类型标志** | `S_MOD_INIT_FUNC_POINTERS (0x9)` | `S_INIT_FUNC_OFFSETS (0x16)` |
| **元素宽度与内容** | `uint64_t` 绝对虚拟地址（8 字节/项） | `uint32_t` 相对 `__TEXT` 基址偏移（4 字节/项） |
| **启动期是否需要 Rebase** | 需要（导致页写时复制产生脏内存） | **零 Rebase、纯只读共享页** |
| **安全审计易漏点** | 传统工具普遍检查 | 仅查 `__mod_init_func` 的脚本会 **100% 漏检** |

结合 ObjC Runtime 的初始化注册，现代 iOS 镜像完整的 Pre-main 执行时序为：

```
1. libSystem_initializer() -> _objc_init() 向 dyld4 注册镜像加载与初始化回调
2. ObjC +load 调度（由 _objc_init 回调触发，早于同镜像 C/C++ 构造器）：
      ├── __DATA / __DATA_CONST, __objc_nlclslist  (实现 +load 的非懒加载类)
      └── __DATA / __DATA_CONST, __objc_nlcatlist  (实现 +load 的分类)
3. C/C++ Initializers 调度（按依赖拓扑逆序执行）：
      ├── __TEXT, __init_offsets                   (S_INIT_FUNC_OFFSETS = 0x16)
      └── __DATA_CONST, __mod_init_func            (S_MOD_INIT_FUNC_POINTERS = 0x9)
4. 跳转主程序 LC_MAIN (main)
```

### 5.1 一脉相承的“零 Rebase”哲学：ObjC Relative Method Lists 联动

理解了 `__TEXT,__init_offsets` 后，顺便就能看懂苹果在 iOS 14+ 对 Objective-C 元数据做的另一项同源底层重构—— **ObjC Relative Method Lists（相对偏移方法表）**：

-   在旧版 Mach-O 中，每个 ObjC 方法条目 `method_t` 包含 `name` 、 `types` 、 `imp` 三个 64 位绝对指针（24 字节），全部位于 `__DATA_CONST` ，每个类的方法表启动时都要经历大量 `Rebase` 写操作；
-   现代链接器将 `method_list_t.entsizeAndFlags` 的 `0x80000000` （ `smallMethodListFlag` ）置 `1` ，把 `method_t` 压缩为三个 **32 位有符号相对自身地址偏移 `int32_t`** （仅 12 字节，直接迁入纯只读段 `__TEXT,__objc_methlist` ）——不仅体积直接腰斩，还与 `__TEXT,__init_offsets` 一样彻底实现了 **零 Rebase、零脏页**！在做现代 iOS ObjC 元数据静态解析时，不仅要判断 `entsizeAndFlags & 0x80000000` ，还要留意次高位 `0x40000000` （ `relativeMethodSelectorsAreDirectFlag` ）：未置位时 `nameOffset` 指向的是 `__objc_selrefs` 里的间接指针槽位，置位后（常见于 `dyld_shared_cache` 或 iOS 16+ 预优化镜像）才直接指向 `__objc_methname` 字符串。

* * *

## 六、零依赖 Python 3 全量解析实战（三合一）

以下脚本无需任何第三方依赖，支持 Fat/Universal Mach-O 自动抽取 `arm64` / `arm64e` 切片，一次性解析：

1.  **`__TEXT,__init_offsets`** （全部静态构造器偏移与虚拟地址）；
2.  **`LC_DYLD_EXPORTS_TRIE`** （ULEB128 压缩前缀树递归还原）；
3.  **`LC_DYLD_CHAINED_FIXUPS`** （兼容 3 种导入格式、特殊负值 `lib_ordinal` 、 `START_MULTI` 多链表及 `arm64e` PAC 认证参数）。

```python
#!/usr/bin/env python3
"""
零依赖 Python 3 解析现代 arm64 / arm64e Mach-O 三大核心结构：
1. S_INIT_FUNC_OFFSETS (0x16, __TEXT,__init_offsets) 相对偏移初始化器表
2. LC_DYLD_EXPORTS_TRIE (0x80000033) ULEB128 压缩导出符号前缀树
3. LC_DYLD_CHAINED_FIXUPS (0x80000034) 导入表与页内链表 (支持 MULTI 链表与 PAC Auth)

用法:
    python3 parse_modern_macho.py <macho_path> [--all]
    默认每节最多预览 LIMIT(10) 条，传入 --all 可输出全量记录。
"""
import struct
import sys
import zlib

LIMIT = 10  # 默认预览条数，传 --all 时设为 None 输出全量

MH_MAGIC_64 = 0xFEEDFACF
FAT_MAGIC   = 0xCAFEBABE

LC_SEGMENT_64          = 0x19
LC_LOAD_DYLIB          = 0x0C
LC_LOAD_WEAK_DYLIB     = 0x80000018
LC_REEXPORT_DYLIB      = 0x8000001F
LC_LAZY_LOAD_DYLIB     = 0x20
LC_LOAD_UPWARD_DYLIB   = 0x80000023
LC_DYLD_EXPORTS_TRIE   = 0x80000033
LC_DYLD_CHAINED_FIXUPS = 0x80000034

DYLIB_LOAD_CMDS = (
    LC_LOAD_DYLIB,
    LC_LOAD_WEAK_DYLIB,
    LC_REEXPORT_DYLIB,
    LC_LAZY_LOAD_DYLIB,
    LC_LOAD_UPWARD_DYLIB,
)

SECTION_TYPE_MASK   = 0x000000FF
S_INIT_FUNC_OFFSETS = 0x16

PTR_FORMATS = {
    1: "ARM64E",
    2: "PTR_64",
    6: "PTR_64_OFFSET",
    7: "ARM64E_KERNEL",
    9: "ARM64E_USERLAND",
    12: "ARM64E_USERLAND24",
}
PAC_KEYS = {0: "IA", 1: "IB", 2: "DA", 3: "DB"}
SPECIAL_ORDINALS = {0: "SELF", -1: "MAIN_EXEC", -2: "FLAT_LOOKUP", -3: "WEAK_LOOKUP"}


def read_cstr(buf: bytes, off: int) -> tuple[str, int]:
    end = buf.find(b"\x00", off)
    if end == -1:
        return "", len(buf)
    return buf[off:end].decode("utf-8", errors="replace"), end + 1


def read_uleb128(buf: bytes, off: int) -> tuple[int, int]:
    val, shift = 0, 0
    while True:
        b = buf[off]
        off += 1
        val |= (b & 0x7F) << shift
        if (b & 0x80) == 0:
            return val, off
        shift += 7


def parse_export_trie(trie: bytes, dylibs: list[str]) -> list[tuple[str, str]]:
    results = []

    def walk(node_off: int, prefix: str):
        term_size, p = read_uleb128(trie, node_off)
        next_p = p + term_size
        if term_size != 0:
            flags, q = read_uleb128(trie, p)
            tags = []
            if flags & 0x04:
                tags.append("weak-def")
            if flags & 0x08:  # EXPORT_SYMBOL_FLAGS_REEXPORT
                ord_val, q = read_uleb128(trie, q)
                alias, _ = read_cstr(trie, q)
                lib = dylibs[ord_val - 1].split("/")[-1] if 1 <= ord_val <= len(dylibs) else f"ord({ord_val})"
                desc = f"re-export -> {lib}/{alias or prefix}"
            elif flags & 0x10:  # EXPORT_SYMBOL_FLAGS_STUB_AND_RESOLVER
                stub_off, q = read_uleb128(trie, q)
                res_off, _ = read_uleb128(trie, q)
                desc = f"stub=+0x{stub_off:x}, resolver=+0x{res_off:x}"
            else:
                sym_val, _ = read_uleb128(trie, q)
                kind_id = flags & 3
                kind = {0: "regular", 1: "tlv", 2: "abs"}.get(kind_id, str(kind_id))
                if flags & 0x20:
                    tags.append("static-resolver")
                addr_str = f"abs=0x{sym_val:x}" if kind_id == 2 else f"+0x{sym_val:x}"
                desc = f"{addr_str} [{kind}" + (", " + ",".join(tags) if tags else "") + "]"
            results.append((prefix, desc))

        child_cnt = trie[next_p]
        c = next_p + 1
        for _ in range(child_cnt):
            edge, c = read_cstr(trie, c)
            child_off, c = read_uleb128(trie, c)
            walk(child_off, prefix + edge)

    if trie:
        walk(0, "")
    return results


def extract_arm64_slice(data: bytes) -> bytes:
    if struct.unpack_from("<I", data, 0)[0] == MH_MAGIC_64:
        return data
    if struct.unpack_from(">I", data, 0)[0] == FAT_MAGIC:
        nfat = struct.unpack_from(">I", data, 4)[0]
        chosen = None
        for i in range(nfat):
            cputype, cpusubtype, offset, size, _ = struct.unpack_from(">IIIII", data, 8 + i * 20)
            if cputype == 0x0100000C:  # CPU_TYPE_ARM64
                chosen = data[offset:offset + size]
                if (cpusubtype & 0xFF) == 2:  # 优先选择 arm64e 切片以展示 PAC 参数
                    return chosen
        if chosen:
            return chosen
    raise ValueError("未找到 64 位 arm64 / arm64e Mach-O 切片")


def parse_macho(path: str, limit: int | None = LIMIT):
    with open(path, "rb") as f:
        raw = extract_arm64_slice(f.read())
    _, _, cpusubtype, _, ncmds, _, _, _ = struct.unpack_from("<IIIIIIII", raw, 0)
    arch = "arm64e" if (cpusubtype & 0xFF) == 2 else "arm64"
    print(f"[+] 文件: {path} ({arch}, ncmds={ncmds})")

    segments, dylibs, init_offsets = [], [], []
    chained_cmd = exports_cmd = None
    text_vmaddr = 0

    off = 32
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", raw, off)
        if cmd == LC_SEGMENT_64:
            segname = raw[off + 8:off + 24].split(b"\x00", 1)[0].decode()
            vmaddr, vmsize, fileoff, filesize, _, _, nsects, _ = struct.unpack_from("<QQQQIIII", raw, off + 24)
            segments.append((segname, vmaddr, vmsize, fileoff, filesize))
            if segname == "__TEXT":
                text_vmaddr = vmaddr
            sec_off = off + 72
            for _ in range(nsects):
                sectname = raw[sec_off:sec_off + 16].split(b"\x00", 1)[0].decode()
                _, s_size, s_fileoff, _, _, _, s_flags = struct.unpack_from("<QQIIIII", raw, sec_off + 32)
                if (s_flags & SECTION_TYPE_MASK) == S_INIT_FUNC_OFFSETS:
                    for j in range(0, s_size, 4):
                        rel = struct.unpack_from("<I", raw, s_fileoff + j)[0]
                        init_offsets.append((sectname, rel, text_vmaddr + rel))
                sec_off += 80
        elif cmd in DYLIB_LOAD_CMDS:
            name_off = struct.unpack_from("<I", raw, off + 8)[0]
            dylibs.append(read_cstr(raw, off + name_off)[0])
        elif cmd == LC_DYLD_EXPORTS_TRIE:
            exports_cmd = struct.unpack_from("<II", raw, off + 8)
        elif cmd == LC_DYLD_CHAINED_FIXUPS:
            chained_cmd = struct.unpack_from("<II", raw, off + 8)
        off += cmdsize

    if init_offsets:
        print(f"\n[*] S_INIT_FUNC_OFFSETS (__TEXT,__init_offsets) 共 {len(init_offsets)} 项:")
        for sect, rel, va in init_offsets[:limit]:
            print(f"    {sect}: +0x{rel:x} -> vmaddr 0x{va:x}")
        if limit is not None and len(init_offsets) > limit:
            print(f"    ... (共 {len(init_offsets)} 项，传入 --all 查看全量)")

    if exports_cmd:
        eo, es = exports_cmd
        exports = parse_export_trie(raw[eo:eo + es], dylibs)
        print(f"\n[*] LC_DYLD_EXPORTS_TRIE @ fileoff 0x{eo:x} (size={es}, 共 {len(exports)} 个导出符号):")
        for sym, desc in exports[:limit]:
            print(f"    {sym:<28s} {desc}")
        if limit is not None and len(exports) > limit:
            print(f"    ... (共 {len(exports)} 个导出符号，传入 --all 查看全量)")

    if not chained_cmd:
        print("\n[-] 未包含 LC_DYLD_CHAINED_FIXUPS")
        return

    base, size = chained_cmd
    ver, starts_off, imports_off, syms_off, imp_cnt, imp_fmt, sym_fmt = struct.unpack_from("<7I", raw, base)
    print(f"\n[*] LC_DYLD_CHAINED_FIXUPS @ fileoff 0x{base:x} (size={size}):")
    print(f"    version={ver}, imports={imp_cnt} (fmt={imp_fmt}), symbols_fmt={sym_fmt}")

    # 1. 解析导入符号表（兼容 symbols_format == 1 的 zlib 压缩符号池）
    sym_pool = raw[base + syms_off:base + size]
    if sym_fmt == 1:
        sym_pool = zlib.decompress(sym_pool)
    imports = []
    cur = base + imports_off
    for _ in range(imp_cnt):
        if imp_fmt == 1:
            val = struct.unpack_from("<I", raw, cur)[0]
            lib_ord, weak, name_off, addend = val & 0xFF, (val >> 8) & 1, (val >> 9) & 0x7FFFFF, 0
            cur += 4
        elif imp_fmt == 2:
            val, addend = struct.unpack_from("<Ii", raw, cur)
            lib_ord, weak, name_off = val & 0xFF, (val >> 8) & 1, (val >> 9) & 0x7FFFFF
            cur += 8
        else:
            val, addend = struct.unpack_from("<Qq", raw, cur)
            lib_ord, weak, name_off = val & 0xFFFF, (val >> 16) & 1, (val >> 32) & 0xFFFFFFFF
            cur += 16

        # fixup-chains.h: 8-bit 范围 -15..240 (0xF1..0xF0)，16-bit 范围 -15..65520 (0xFFF1..0xFFF0)
        if imp_fmt in (1, 2) and lib_ord > 0xF0:
            lib_ord -= 0x100
        elif imp_fmt == 3 and lib_ord > 0xFFF0:
            lib_ord -= 0x10000
        lib_name = dylibs[lib_ord - 1].split("/")[-1] if 1 <= lib_ord <= len(dylibs) else SPECIAL_ORDINALS.get(lib_ord, f"ord({lib_ord})")
        imports.append((read_cstr(sym_pool, name_off)[0], lib_name, weak, addend))

    # 2. 遍历各 Segment 页内指针链表（兼容 DYLD_CHAINED_PTR_START_MULTI 多链表）
    starts_base = base + starts_off
    seg_count = struct.unpack_from("<I", raw, starts_base)[0]
    for seg_idx in range(seg_count):
        seg_info_off = struct.unpack_from("<I", raw, starts_base + 4 + seg_idx * 4)[0]
        if seg_info_off == 0:
            continue
        si = starts_base + seg_info_off
        _, page_size, ptr_fmt, _, _, page_cnt = struct.unpack_from("<IHHQIH", raw, si)
        seg_name, seg_vmaddr, _, seg_fileoff, _ = segments[seg_idx]
        stride = 4 if ptr_fmt in (2, 6, 7) else 8
        print(f"\n[*] Segment[{seg_idx}] {seg_name}: format={PTR_FORMATS.get(ptr_fmt, ptr_fmt)} (stride={stride}), pages={page_cnt}")

        shown = 0
        for p in range(page_cnt):
            ps = struct.unpack_from("<H", raw, si + 22 + p * 2)[0]
            if ps == 0xFFFF:  # DYLD_CHAINED_PTR_START_NONE
                continue
            starts_in_page = []
            if ps & 0x8000:  # DYLD_CHAINED_PTR_START_MULTI -> 溢出表索引
                idx = ps & 0x7FFF
                while True:
                    entry = struct.unpack_from("<H", raw, si + 22 + idx * 2)[0]
                    starts_in_page.append(entry & 0x7FFF)
                    if entry & 0x8000:  # DYLD_CHAINED_PTR_START_LAST
                        break
                    idx += 1
            else:
                starts_in_page.append(ps)

            for page_start in starts_in_page:
                chain_off = seg_fileoff + p * page_size + page_start
                while True:
                    val = struct.unpack_from("<Q", raw, chain_off)[0]
                    va = seg_vmaddr + (chain_off - seg_fileoff)
                    if ptr_fmt in (2, 6):  # DYLD_CHAINED_PTR_64 / _OFFSET
                        is_bind = (val >> 63) & 1
                        nxt = (val >> 51) & 0xFFF
                        if is_bind:
                            sym, lib, weak, imp_add = imports[val & 0xFFFFFF]
                            total_add = imp_add + ((val >> 24) & 0xFF)
                            w_tag = " [weak]" if weak else ""
                            sign = "+" if total_add >= 0 else "-"
                            desc = f"BIND   {sym} ({lib}){w_tag} {sign}0x{abs(total_add):x}"
                        else:
                            tgt = val & 0xFFFFFFFFF
                            high8 = (val >> 36) & 0xFF
                            resolved = (high8 << 56) | ((text_vmaddr + tgt) if ptr_fmt == 6 else tgt)
                            desc = f"REBASE target=0x{tgt:x} -> 0x{resolved:x} (high8=0x{high8:02x})"
                    elif ptr_fmt in (1, 7, 9, 12):  # ARM64E 系列
                        auth = (val >> 63) & 1
                        is_bind = (val >> 62) & 1
                        nxt = (val >> 51) & 0x7FF
                        if auth:
                            key = PAC_KEYS[(val >> 49) & 3]
                            addr_div = (val >> 48) & 1
                            div = (val >> 32) & 0xFFFF
                            if is_bind:
                                sym, lib, weak, imp_add = imports[val & (0xFFFFFF if ptr_fmt == 12 else 0xFFFF)]
                                w_tag = " [weak]" if weak else ""
                                add_tag = f" {'+' if imp_add >= 0 else '-'}0x{abs(imp_add):x}" if imp_add else ""
                                desc = f"AUTH_BIND   {sym} ({lib}){w_tag}{add_tag} [PAC key={key}, div=0x{div:04x}, addrDiv={addr_div}]"
                            else:
                                tgt = val & 0xFFFFFFFF
                                desc = f"AUTH_REBASE +0x{tgt:x} -> 0x{text_vmaddr + tgt:x} [PAC key={key}, div=0x{div:04x}, addrDiv={addr_div}]"
                        else:
                            if is_bind:
                                sym, lib, weak, imp_add = imports[val & (0xFFFFFF if ptr_fmt == 12 else 0xFFFF)]
                                inline_add = (val >> 32) & 0x7FFFF
                                if inline_add & 0x40000:  # 19-bit 有符号扩展
                                    inline_add -= 0x80000
                                total_add = imp_add + inline_add
                                w_tag = " [weak]" if weak else ""
                                add_tag = f" {'+' if total_add >= 0 else '-'}0x{abs(total_add):x}" if total_add else ""
                                desc = f"BIND   {sym} ({lib}){w_tag}{add_tag}"
                            else:
                                tgt = val & 0x7FFFFFFFFFF
                                high8 = (val >> 43) & 0xFF
                                resolved = (high8 << 56) | ((text_vmaddr + tgt) if ptr_fmt in (7, 9, 12) else tgt)
                                desc = f"REBASE target=0x{tgt:x} -> 0x{resolved:x} (high8=0x{high8:02x})"
                    else:
                        desc, nxt = f"RAW 0x{val:016x}", 0

                    if limit is None or shown < limit:
                        print(f"    @ 0x{va:012x} [raw=0x{val:016x}]: {desc}")
                    shown += 1
                    if nxt == 0:
                        break
                    chain_off += nxt * stride
        if limit is not None and shown > limit:
            print(f"    ... (共 {shown} 条 fixup 记录，传入 --all 查看全量)")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("用法: python3 parse_modern_macho.py <macho_path> [--all]")
        sys.exit(1)
    show_all = "--all" in sys.argv[2:]
    parse_macho(sys.argv[1], limit=None if show_all else LIMIT)
```

### 实测运行输出对照

#### 1\. arm64 测试样本 demo_full（同时触发 \__init_offsets + EXPORTS_TRIE + BIND + REBASE）

```python
[+] 文件: demo_full (arm64, ncmds=18)

[*] S_INIT_FUNC_OFFSETS (__TEXT,__init_offsets) 共 2 项:
    __init_offsets: +0x548 -> vmaddr 0x100000548
    __init_offsets: +0x564 -> vmaddr 0x100000564

[*] LC_DYLD_EXPORTS_TRIE @ fileoff 0xc078 (size=80, 共 4 个导出符号):
    __mh_execute_header          +0x0 [regular]
    _exported_add                +0x580 [regular]
    _exported_weak               +0x5a0 [regular, weak-def]
    _main                        +0x5a8 [regular]

[*] LC_DYLD_CHAINED_FIXUPS @ fileoff 0xc000 (size=120):
    version=0, imports=1 (fmt=1), symbols_fmt=0

[*] Segment[2] __DATA_CONST: format=PTR_64_OFFSET (stride=4), pages=1
    @ 0x000100004000 [raw=0x8000000000000000]: BIND   _puts (libSystem.B.dylib) +0x0

[*] Segment[3] __DATA: format=PTR_64_OFFSET (stride=4), pages=1
    @ 0x000100008000 [raw=0x8010000000000000]: BIND   _puts (libSystem.B.dylib) +0x0
    @ 0x000100008008 [raw=0x001000000000060c]: REBASE target=0x60c -> 0x10000060c (high8=0x00)
    @ 0x000100008010 [raw=0x0000000000000580]: REBASE target=0x580 -> 0x100000580 (high8=0x00)
```

#### 2\. macOS 系统自带 arm64e /bin/ls 实测输出

```python
[+] 文件: /bin/ls (arm64e, ncmds=20)

[*] LC_DYLD_EXPORTS_TRIE @ fileoff 0x10590 (size=32, 共 1 个导出符号):
    __mh_execute_header          +0x0 [regular]

[*] LC_DYLD_CHAINED_FIXUPS @ fileoff 0x10000 (size=1424):
    version=0, imports=90 (fmt=1), symbols_fmt=0

[*] Segment[2] __DATA_CONST: format=ARM64E (stride=8), pages=1
    @ 0x000100008000 [raw=0xc009000000000000]: AUTH_BIND   _humanize_number (libutil.dylib) [PAC key=IA, div=0x0000, addrDiv=1]
    @ 0x000100008008 [raw=0xc009000000000001]: AUTH_BIND   _tgetent (libncurses.5.4.dylib) [PAC key=IA, div=0x0000, addrDiv=1]
    @ 0x000100008010 [raw=0xc009000000000002]: AUTH_BIND   _tgetstr (libncurses.5.4.dylib) [PAC key=IA, div=0x0000, addrDiv=1]
    ... (共 112 条 fixup 记录)

[*] Segment[3] __DATA: format=ARM64E (stride=8), pages=1
    @ 0x00010000c008 [raw=0x000000010000c004]: REBASE target=0x10000c004 -> 0x10000c004 (high8=0x00)
```

#### 3\. 真机 iOS 16.7.16 与 macOS 全量 7 样本逐条 Diff 交叉验证

为确保脚本无边界遗漏，将上述脚本与苹果官方 `dyld_info -fixups -exports` 对 7 个真实二进制做全量逐条自动比对（涵盖地址、类型、符号名、PAC `key` / `div` / `addrDiv` 、 `high8` 及导出偏移）：

| 验证样本 | 架构与格式 | Fixup 条数 | Exports 条数 | 比对 `dyld_info` 误差 |
| --- | --- | --- | --- | --- |
| 真机 iOS 16.7.16 `/usr/libexec/amfid` | `arm64` (`PTR_64_OFFSET`, 含 `high8=0x80` & `addend=+0x10`) | 502 | 9   | **0 误差** |
| 真机 iOS 16.7.16 `/usr/sbin/notifyd` | `arm64` (`PTR_64_OFFSET`) | 257 | 1   | **0 误差** |
| 真机 iOS 16.7.16 `/sbin/launchd` | `arm64` (`PTR_64_OFFSET`, 含 `__init_offsets`) | 1,900 | 20  | **0 误差** |
| iPhoneOS SDK `arm64` ObjC 样本 | `arm64` (`PTR_64_OFFSET`) | 23  | 6   | **0 误差** |
| iPhoneOS SDK `arm64e` ObjC 样本 | `arm64e` (`ARM64E_USERLAND24`, 含 ObjC PAC 盐值) | 23  | 6   | **0 误差** |
| macOS `/bin/ls` | `arm64e` (`ARM64E`) | 113 | 1   | **0 误差** |
| macOS `/bin/zsh` | `arm64e` (`ARM64E`) | 1,443 | 1,058 | **0 误差** |
| **合计** | —   | **4,261 条** | **1,101 条** | **0 误差** |

* * *

## 七、前沿演进与现代 iOS/macOS 逆向审计 7 条备忘

随着 Xcode 16+ / iOS 18+ 演进， `<mach-o/loader.h>` 与 `<mach-o/fixup-chains.h>` 又新增了多项面向多微架构与共享缓存优化的新指令，值得持续关注：

-   **`LC_FUNCTION_VARIANTS (0x37)` 与 `LC_FUNCTION_VARIANT_FIXUPS (0x38)`**：允许单个 Mach-O 为不同 CPU 特性（如特定指令集扩展）内置多份函数变体，由 `dyld4` 在加载期依据芯片能力自动选择绑定目标；
-   **`DYLD_CHAINED_PTR_ARM64E_SHARED_CACHE_V3 (15)`**：面向新一代 `dyld_shared_cache` 的紧凑指针编码格式，进一步压缩跨库指针修补开销。

最后整理 7 条日常 iOS/macOS 逆向与安全审计速查备忘：

1.  **外部导入与 GOT 审计**：不要再死盯 `LC_DYLD_INFO_ONLY` 和 `__DATA,__la_symbol_ptr` ，优先解析 `LC_DYLD_CHAINED_FIXUPS` 与 `__DATA_CONST,__got` / `__auth_got` 。
2.  **对传统 `fishhook` / GOT 重绑定工具的影响**：现代二进制普遍不再生成 `__la_symbol_ptr` 且将外部函数槽位迁入只读的 `__DATA_CONST,__got` / `__auth_got` ——直接覆写会因只读页触发 `EXC_BAD_ACCESS` （兼容写法需先调用 `vm_protect` 调整页权限）；更重要的是，在 `arm64e` 下槽位里存的是带 `addrDiv=1` 的硬件 PAC 签名指针，替换后若未用 `ptrauth_sign_unauthenticated` 按对应密钥与槽位上下文重新签发，执行到 `__auth_stubs` 的 `braa x16, x17` 时会直接触发指针认证异常崩溃。
3.  **Pre-main 初始化审计**：务必同步扫描 `__objc_nlclslist` 、 `__objc_nlcatlist` 、 `__mod_init_func` 与 **`__TEXT,__init_offsets` (`S_INIT_FUNC_OFFSETS = 0x16`)**，缺一不可。
4.  **被 Strip 的动态库导出恢复**：即使 `LC_SYMTAB` 已被大量裁剪， `LC_DYLD_EXPORTS_TRIE` 依然保存了完整的公开导出符号、弱定义与重导出映射。
5.  **`arm64e` 动态调试指针识别**：内存中 `__DATA_CONST,__auth_got` 里的地址已携带硬件 PAC 签名，直接拿指针计算偏移前记得做 PAC Strip（如 `XPACI` / `XPACD` 或掩码剥离高签名位）。
6.  **定位 `DYLD_*` 注入失效原因**：按顺序排查 `csops(CS_RESTRICT)` 、 `__RESTRICT,__restrict` 特殊段以及内核 `AMFI` 策略掩码。
7.  **以本机 SDK 头文件为第一权威**：遇到未知的 `pointer_format` 或新型 `LC_*` 命令，直接查阅本机 `$(xcrun --show-sdk-path)/usr/include/mach-o/` 下的 `fixup-chains.h` 与 `loader.h` ，永远比第三方过时文档准确。
