---
title: 【看雪】Android 12–16 非 Root 多通道同源虚拟定位实现记录
source: https://bbs.kanxue.com/thread-293949.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-19T19:50:20+08:00
trace_id: f475d50f-a9f6-420e-abaa-766a3d9d6e81
content_hash: d5fd56edcee0ab0f77a15a577bb558758edfe06c90b48412c90683869a78e682
status: synced
tags:
  - 看雪
  - Android逆向
  - Hook
series: null
feed_source: 看雪·Android安全
ai_summary: 实现 Android 12–16 无 Root 应用层容器的多通道同源虚拟定位：GPS、高程、GNSS/NMEA、基站和 Wi-Fi 全部由同一条连续轨迹派生，确保速度、航向与时间戳互相一致。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43b75244-d011-81bb-934e-e38ffc06352e
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 实现 Android 12–16 无 Root 应用层容器的多通道同源虚拟定位：GPS、高程、GNSS/NMEA、基站和 Wi-Fi 全部由同一条连续轨迹派生，确保速度、航向与时间戳互相一致。
> 
> - **Native 拦截：** 手写基于 `dl_iterate_phdr` 的 PLT/GOT 改写，用 `sysconf(_SC_PAGESIZE)` 对齐后临时改为 RW，写完立即恢复为只读，全程 0 RWX 并跳过 libc/linker 自身；同时补齐 `DT_*` 绝对/相对地址判断与 NDK r28 `APS2` 压缩重定位解码（须以 `relocation_count` 为界，防 LLD 尾部补 0 静默失效）。
> - **直调 svc #0 绕过：** 用 `seccomp-bpf` + `SECCOMP_RET_TRAP`，配静态 RX 跳板在同一线程重放 syscall，cBPF 拆高低 32 位精确比对 `seccomp_path_resume` 放行；读取不可信路径指针时借 `pipe2`+`SYS_write` 让内核 `copy_from_user` 校验，按 4096 字节切窗，非法地址回退为原生 `-EFAULT`。
> - **ART 层方案：** Android 16 实测 `ArtMethod` 偏移替换无效，改在装载期用 dexlib2 做同宽调用点改写为静态桥接方法；先做字符串表/MethodSection 字节级预筛，头部魔数临时改 `039` 兼容 DEX 040，65K 溢出则 fail-open 回退原 DEX。
> - **多进程缓存：** 按 `(apkDigest, rulesFingerprint)` 分片缓存 + `FileDataStore`/`DirectByteBuffer` 降堆峰值，21-DEX 冷启动 25.4s 降至热启动 15ms；用 64 槽条带锁规避 `OverlappingFileLockException`，再叠加跨进程文件锁与原子 rename。
> - **框架层修复 + 验收：** 目标三元组校验前不消费 `_c_token`、还原 `mPendingNewIntents` 等三处列表、合成 `ContentProviderHolder` 塞本地 Binder 令牌拦截 `unstableProviderDied`；API 31–36 门禁 103/103、定位一致性 24/24 全通过。

> **开源仓库**： [https://github.com/VitaElegy/android-container](https://github.com/VitaElegy/android-container)
> 
> **协作说明**：项目绝大部分代码由 `deepseek-v4.1-flash` 与 `6.2-astra` / `6.3-astra` 完成，本文初稿由 `neon` 整理撰写；文中如有表述或细节纰漏，欢迎大家直接到仓库提 Issue 指正。

## 背景和边界

最近一直在写一个面向 Android 12–16（API 31–36）的无 Root 应用层容器 `android-container` （ `minSdk 31` ， `targetSdk 36` ，纯 `arm64-v8a` ，JDK 17，没引 AndroidX），目前迭代到了 `v0.9.5` 。这个项目主要在无 Root 容器环境下实现了多通道定位一致性——让 GPS/Fused/Network、高程、GNSS/NMEA 报文以及基站和 Wi-Fi 扫描都从同一条轨迹派生，保证速度、航向、时间戳和信号状态彼此能对得上。

做到这一步之前，先把容器底座在 Android 12–16 上踩到的坑填了一遍，实际写代码时主要遇到了下面几类问题：

-   Android 15/16 强制 16 KiB 页对齐且收紧了 RWX 内存页限制，目前我们的方案是不动 `.text` ，在 Native I/O 重定向这一层自己写 ELF PLT/GOT 解析，并补上 NDK r28 / LLD 的 `APS2` 压缩重定位表支持。
-   遇到绕过 libc 直接内联汇编 `svc #0` 的 SDK，单纯靠 PLT/GOT 拦不到，目前我们的方案是走用户态 `seccomp-bpf` + `SIGSYS` ，重点处理同线程重放防递归和不可信指针防崩溃。
-   想无感拦截 `SensorManager` 、 `Camera2` 、 `AudioRecord` 这类 API，在我们的 Android 16 实测机上试过 `ArtMethod` 入口替换效果不太理想，目前选的方案是装载期用 `dexlib2` 改写调用点，并针对 21-DEX 大包做了 OOM 优化和多进程缓存。
-   跑跨 App OAuth 授权回跳和多进程 `ContentProvider` 时，如果没对齐 AOSP `ClientTransaction` 和 Binder 死亡回调，比较容易出现丢回调或者客户端被远端带崩的情况。
-   定位多通道本身的对齐细节很多，不同接口的时间戳单位（ns/μs/ms）、椭球高与海拔换算以及异常态下的同步退化，目前我们的做法是统一建模派生，而不是按单接口分别打补丁。

> **先划清边界**：这只是应用层容器（客体和宿主共用同一个 Linux UID），不是系统级安全沙箱，也不涉及内核/HAL、基带、服务端 IP 核验或 Play Integrity。下文的代码和数据都来自 `v0.9.5` 仓库本身，以及 Android 16（API 36）真机和跨 API 模拟器的实测记录。

## 总体结构与多进程拓扑

容器把控制面和执行面拆开了：

-   **宿主控制面（主进程 + `:hs` ）**：独立的中枢进程 `:hs` 跑 `RegistryProvider` ，维护全局槽位表、按 `callingPid` 隔离的配置以及跨客体路由；主进程通过一次性 `authHostControl` 令牌和 PID 钉住校验与 `:hs` 通信，客体槽位进程无权写入管理接口。
-   **客体执行面（`:p0` ～`:p7` ）**：8 个预声明的隔离槽位进程，每个槽位内置 `Standard` 、 `SingleTop` 、 `SingleInstance` 、 `Dialog` 以及 16 个 `SingleTask` 占坑组件。

![android-container 多进程拓扑与五层架构](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/247e50ef52d4ca0f.webp)

下面按从底层到上层的顺序，把几块写起来最费劲的地方拆开聊一下。

## Native 层：零 RWX 约束下的路径与系统调用拦截

### ELF PLT/GOT 改写与 16 KiB 页适配

Android 15/16 要求 `arm64-v8a` 原生库满足 `PT_LOAD` 16 KiB 对齐，同时也希望避免分配既可写又可执行的页。权衡下来没引入第三方 Inline Hook 库，目前我们的方案是在 `io_hook.c` 里手写基于 `dl_iterate_phdr` 的 PLT/GOT 改写：

-   **拦截范围**： `open/openat/__openat` 、 `stat/lstat/fstatat/statx` 、 `readlink/readlinkat/realpath/getcwd` 、Bionic FORTIFY 变体（ `__open_2` 、 `__getcwd_chk` 、 `__readlink_chk` 、 `__readlinkat_chk` ），以及 `dlopen` / `android_dlopen_ext` / `__system_property_*` 。
-   **页权限与 RELRO 保护**：改写 GOT 之前，先走原始 `SYS_openat` 读 `/proc/self/maps` 记录原页权限，按 `sysconf(_SC_PAGESIZE)` 对齐（不能写死 4096）临时 `mprotect` 成 `PROT_READ | PROT_WRITE` ，写完马上恢复成 `PROT_READ` ，全程保持 0 RWX。

#### DT\_\* 动态段指针的绝对与相对地址兼容

手写 ELF 解析遇到的第一个崩溃出在 Bionic linker 对 `PT_DYNAMIC` 的重定位差异上：有的版本里 `DT_SYMTAB` 、 `DT_STRTAB` 、 `DT_JMPREL` 已经是重定位后的绝对地址，有的版本还是相对 `load_bias` 的偏移。

一开始直接写了 `base + d_ptr` ，结果在 API 31 上把垃圾内存当成 `Elf64_Rela` 遍历，直接写坏了 `libEGL` 的 GOT，RenderThread 在 `strstr` 里当场 `SIGSEGV` ：

```
F libc: Fatal signal 11 ... fault addr 0x43006500630060
#00 __strchr_aarch64
#01 strstr
#02 android::egl_display_t::initialize(int*, int*)
```

> **修复要点**：加了 `resolve_dyn_ptr_checked()` ——先根据所有 `PT_LOAD` 算出当前模块的映射区间 `[base, end)` ， `d_ptr` 已经在区间里就直接用，不在再加 `base` 。同时把 Hook 范围收窄，跳过 `libc.so` 、 `libdl.so` 、 `linker` 和 `libcontainer_native.so` 自己，默认只动应用/客体 `.so` 、 `libsqlite.so` 和 `libnativeloader.so` ，不再去碰系统图形库。

#### APS2 压缩重定位解码与 LLD 尾部填充问题

NDK r26–r28 默认启用压缩重定位表 `DT_ANDROID_RELA` （头部 4 字节是 `"APS2"` ）。只扫 `DT_RELA` / `DT_JMPREL` 会漏掉一大片外部符号。 `APS2` 整体用 SLEB128 增量编码，结构如下：

| 字段  | 编码  | 说明  |
| --- | --- | --- |
| Magic | 4 字节 ASCII | 固定 `"APS2"` |
| `relocation_count` | SLEB128 | 重定位总条数 |
| `relocation_offset` | SLEB128 | 初始 `prev_offset` |
| `group_0, group_1, ...` | SLEB128 变长流 | 每组含 `group_size` 、 `group_flags` 及组内增量项 |

写解码器时有两个容易反着写的点：

-   `group_flags` 同时开了 `APS2_GROUPED_BY_OFFSET_DELTA (2)` 和 `APS2_GROUPED_BY_INFO (1)` 时， **offset delta 在前，info 在后**；
-   `prev_addend` 会跨组累加，只要某组没带 `APS2_GROUP_HAS_ADDEND (8)` 就得把它清零。

> **NDK 28 / LLD 踩坑**：LLD 为了节对齐，会在 `APS2` 有效数据末尾补几个 `0` 字节。如果循环条件只写 `while (p < end)` ，读到尾部 `0` 字节时会被当成 `group_size == 0` ，直接走错误处理退出，整个模块的 Hook 就静默失效了。

所以目前主循环改成以声明的 `relocation_count` 为界（ `io_hook.c` ）：

```c
#define APS2_GROUPED_BY_INFO         1
#define APS2_GROUPED_BY_OFFSET_DELTA 2
#define APS2_GROUPED_BY_ADDEND       4
#define APS2_GROUP_HAS_ADDEND        8

static int android_rela_walk(RelocCtx *c, const char *name,
                             uintptr_t addr, size_t size) {
    if (size < 4 || addr == 0) return hard_table_error(name, "APS2 short table");
    uintptr_t end_addr = 0;
    if (uaddr_add(addr, size, &end_addr) != 0 || end_addr < addr)
        return hard_table_error(name, "APS2 range overflow");

    const unsigned char *p = (const unsigned char *) addr;
    const unsigned char *end = (const unsigned char *) end_addr;
    if (memcmp(p, "APS2", 4) != 0) return hard_table_error(name, "APS2 magic");
    p += 4;

    int64_t relocation_count = 0, relocation_offset = 0;
    if (read_sleb128(&p, end, &relocation_count) != 0
            || read_sleb128(&p, end, &relocation_offset) != 0
            || relocation_count < 0 || relocation_count > 1000000
            || relocation_offset < 0) {
        return hard_table_error(name, "APS2 header");
    }

    uintptr_t prev_offset = (uintptr_t) relocation_offset;
    int64_t prev_addend = 0;
    int64_t total_relocs = 0;
    /* 按 relocation_count 截止，兼容 LLD 尾部 0 填充 */
    while (p < end && total_relocs < relocation_count) {
        int64_t group_size = 0, group_flags = 0;
        if (read_sleb128(&p, end, &group_size) != 0
                || read_sleb128(&p, end, &group_flags) != 0)
            return hard_table_error(name, "APS2 group header");
        if (group_size <= 0 || group_size > 1000000
                || total_relocs + group_size > relocation_count
                || (group_flags & ~(int64_t)(APS2_GROUPED_BY_INFO
                        | APS2_GROUPED_BY_OFFSET_DELTA | APS2_GROUPED_BY_ADDEND
                        | APS2_GROUP_HAS_ADDEND)) != 0
                || ((group_flags & APS2_GROUPED_BY_ADDEND) != 0
                    && (group_flags & APS2_GROUP_HAS_ADDEND) == 0)) {
            return hard_table_error(name, "APS2 group range/flags");
        }
        int64_t group_info = 0, group_offset = 0, group_addend = 0;
        if ((group_flags & APS2_GROUPED_BY_OFFSET_DELTA) != 0
                && read_sleb128(&p, end, &group_offset) != 0)
            return hard_table_error(name, "APS2 grouped offset");
        if ((group_flags & APS2_GROUPED_BY_INFO) != 0
                && read_sleb128(&p, end, &group_info) != 0)
            return hard_table_error(name, "APS2 grouped info");

        const int has_addend = (group_flags & APS2_GROUP_HAS_ADDEND) != 0;
        const int grouped_addend = (group_flags & APS2_GROUPED_BY_ADDEND) != 0;
        if (grouped_addend && read_sleb128(&p, end, &group_addend) != 0)
            return hard_table_error(name, "APS2 grouped addend");
        if (!has_addend) {
            prev_addend = 0;
        } else if (grouped_addend
                && __builtin_add_overflow(prev_addend, group_addend, &prev_addend)) {
            return hard_table_error(name, "APS2 addend overflow");
        }

        for (int64_t i = 0; i < group_size; i++) {
            int64_t offset_delta = group_offset, info = group_info, addend_delta = 0;
            if ((group_flags & APS2_GROUPED_BY_OFFSET_DELTA) == 0
                    && read_sleb128(&p, end, &offset_delta) != 0)
                return hard_table_error(name, "APS2 offset delta");
            if ((group_flags & APS2_GROUPED_BY_INFO) == 0
                    && read_sleb128(&p, end, &info) != 0)
                return hard_table_error(name, "APS2 info delta");
            if (has_addend && !grouped_addend) {
                if (read_sleb128(&p, end, &addend_delta) != 0
                        || __builtin_add_overflow(prev_addend, addend_delta, &prev_addend))
                    return hard_table_error(name, "APS2 addend delta");
            }
            // 计算 prev_offset，按 ELF64_R_SYM(info) 匹配符号后改写 GOT
            ...
        }
        total_relocs += group_size;
    }
    return 0;
}
```

#### 动态加载联动与 libcontainer_native 自身盲区

客体运行时还会通过 `System.loadLibrary()` 动态加载新 `.so` ，所以把 `libnativeloader.so` 的 `dlopen` 和 `android_dlopen_ext` 也挂上了，原函数返回后立刻增量重扫（顺带把 PLT 调用点的原始返回地址透传给 `linker64` ，不然 linker namespace 校验会失败）。

有个地方一开始漏掉了： `libcontainer_native.so` 自己不在 PLT 改写名单里（不然 Hook 里调 libc 会死循环）。如果宿主自己的 JNI 探针在 `libcontainer_native.so` 里直接 `dlopen("libhooktest.so")` ，这一下压根不会走 `hook_dlopen` 。只要之前有测试把 `libhooktest.so` `dlclose` 过，重新载入的就是一份没打过补丁的新 GOT，属性探针直接读出真机型号。最后补了个 `io_hook_rescan_loaded()` ，内部 `dlopen` 完手动重扫一次。

### 基于 memfd 的 /proc 视图过滤

`proc_view.c` 处理 `/proc/self/maps` 、 `mounts` 、 `mountinfo` 的做法是建一个密封的只读 `memfd` ，把过滤后的内容写进去返回给调用方。FD 反查直接看内核返回的 memfd 名称就能识别视图类型，原 FD 关了副本也能查，省得自己维护 FD 表。

#### 小栈 Native 线程的 64 KiB 栈溢出

最早写 `build_filtered_maps` 图省事，几个函数栈上加起来开了 64 KiB 的局部数组。主线程跑着好好的，一碰到某些 App 的 64 KiB 小栈工作线程去读 `/proc/self/maps` 直接栈溢出 `SIGSEGV` 。改成单次有界 `malloc` 、全路径 `free` 之后就没再复现过。

#### 第三方系统 APK 映射放行

过滤 `maps` 时只该处理宿主 APK 和容器目录。之前不小心把所有非客体的 `/data/app/...` 都判错返回 `EIO` ，结果进程里只要加载了系统 WebView（Trichrome / SystemWebView），整个 `maps` 都打不开。改成只过滤宿主和容器路径，其他 `/data/app/...` 原样放行。

### 无 Root 拦截直调 svc #0：seccomp-bpf 与 SIGSYS 同线程重放

遇到内联汇编直接 `svc #0` 调 `openat` 、 `faccessat` 、 `newfstatat` 、 `readlinkat` 、 `statx` 的代码，PLT/GOT 这一层拦不到。无 Root 环境下，目前我们的方案是用 `seccomp-bpf` 的 `SECCOMP_RET_TRAP` ：命中规则时内核不执行该 syscall，而是给当前线程发 `SIGSYS` ，把寄存器现场塞进 `ucontext_t` 。

#### 静态 RX 跳板与 64 位 PC 精确放行

在 `handle_sigsys` 里把路径改写到宿主隔离目录后，我们的做法是在 **同一线程** 里重放这个 syscall，这样能自然保住当前线程的 `cwd` 、 `dirfd` 、凭证和输出缓冲指针；不过如果直接调 `syscall()` 会再次触发 `SIGSYS` 递归爆栈。

做法是在 `seccomp_path.c` 里放一段静态只读可执行跳板 `seccomp_path_gate` （带 `hint #34` 兼容 Armv8.5-A `BTI c` ，不用 W+X 内存），导出 `svc #0` 下一条指令的地址 `seccomp_path_resume` （也就是 ARM64 内核填到 `seccomp_data.instruction_pointer` 里的 PC）：

```c
__asm__(
    ".pushsection .text.seccomp_path_gate,\"ax\",%progbits\n"
    ".balign 4\n"
    ".hidden seccomp_path_gate\n"
    ".type seccomp_path_gate,%function\n"
    "seccomp_path_gate:\n"
    "hint #34\n"               /* BTI c 兼容 */
    "mov x8, x6\n"
    "svc #0\n"
    ".hidden seccomp_path_resume\n"
    "seccomp_path_resume:\n"
    "ret\n"
    ".size seccomp_path_gate, .-seccomp_path_gate\n"
    ".popsection\n");
```

然后在 `seccomp_path_filter.h` 里写一段 cBPF，只对 `arch == AUDIT_ARCH_AARCH64` 且 64 位 `instruction_pointer == seccomp_path_resume` 的那一条指令放行（cBPF 累加器只有 32 位，拆成低 32 位和高 32 位比两次）：

```c
#define SECCOMP_PATH_COOKIE 0x4c32
#define SECCOMP_PATH_CALLS(each) \
    each(SYS_openat) each(SYS_faccessat) each(SYS_newfstatat) each(SYS_readlinkat) each(SYS_statx)

#define SECCOMP_PATH_TRAP_IF(nr) \
    BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, nr, 0, 1), \
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_TRAP | SECCOMP_PATH_COOKIE),

#define SECCOMP_PATH_FILTER(resume) \
    BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, arch)), \
    BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_AARCH64, 1, 0), \
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW), \
    BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, instruction_pointer)), \
    BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (uint32_t)(resume), 0, 3), \
    BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, instruction_pointer) + 4), \
    BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, (uint32_t)((resume) >> 32), 0, 1), \
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW), \
    BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr)), \
    SECCOMP_PATH_CALLS(SECCOMP_PATH_TRAP_IF) \
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW)
```

`handle_sigsys` 入口再加一层兜底：万一魔改内核不认 PC 放行导致 `uc->uc_mcontext.pc == (uintptr_t)seccomp_path_resume` ，直接写 `regs[0] = -ENOSYS` 返回，避免无限递归；不是 `SECCOMP_PATH_COOKIE` 触发的 `SIGSYS` 就交给 `chain_sigsys()` 往下传。

#### 借道 pipe2 + SYS_write 安全读取不可信指针

客体运行过程中可能会把 `NULL` 、 `PROT_NONE` 或者野指针传给 `openat` 。正常内核会返回 `-EFAULT` ，但如果在 `handle_sigsys` 里直接 `strlen((const char *)regs[1])` ，信号处理器自己就 `SIGSEGV` 了。

`snapshot_path()` 的做法是建一个临时非阻塞管道 `pipe2(fd, O_CLOEXEC | O_NONBLOCK)` ，通过 `seccomp_path_gate` 调 `SYS_write` 把用户指针指向的内容写进管道—— **让内核自己的 `copy_from_user` 帮我们做页表校验**。为了防止合法短字符串跨进旁边未映射的页导致整块返回 `EFAULT` ，按 `COPY_WINDOW = 4096` （能整除 4K / 16K / 64K 所有 arm64 基页）对齐切窗拷贝：

```c
static int snapshot_path(uintptr_t addr, char out[COPY_WINDOW]) {
    int fd[2];
    if (addr == 0 || seccomp_path_gate((long)fd, O_CLOEXEC | O_NONBLOCK,
                                     0, 0, 0, 0, SYS_pipe2) < 0) return -1;
    int result = -1;
    for (size_t offset = 0; offset < COPY_WINDOW;) {
        uintptr_t start = addr + offset;
        size_t len = COPY_WINDOW - (start & (COPY_WINDOW - 1));
        if (len > COPY_WINDOW - offset) len = COPY_WINDOW - offset;
        long n = seccomp_path_gate(fd[1], (long)start, len, 0, 0, 0, SYS_write);
        if (n <= 0) break;
        if (seccomp_path_gate(fd[0], (long)(out + offset), n, 0, 0, 0, SYS_read) != n) break;
        if (memchr(out + offset, '\0', (size_t)n) != NULL) {
            result = 0;
            break;
        }
        offset += (size_t)n;
    }
    seccomp_path_gate(fd[1], 0, 0, 0, 0, 0, SYS_close);
    seccomp_path_gate(fd[0], 0, 0, 0, 0, 0, SYS_close);
    return result;
}
```

如果 `addr` 是非法地址， `SYS_write` 返回 `-EFAULT` ， `snapshot_path` 返回 `-1` ， `handle_sigsys` 就把原始 `path` 指针原样重放给内核，由内核返回标准 `-EFAULT` ，连错误码和参数校验顺序都和原生一致。

#### 一次性探测线程 probe_worker 与 execve 限制

`SECCOMP_FILTER_FLAG_TSYNC` 装上之后卸不掉。为了避免在魔改内核上把槽位进程锁死， `seccomp_path_start()` 会先起一个一次性子线程 `probe_worker` ，只在子线程里装局部 filter（ `flags = 0` ），调一次 `syscall(SYS_openat, AT_FDCWD, "/dev/null", ...)` 。确认 `handle_sigsys` 命中一次且返回了合法 `fd` ，子线程退出（局部 filter 跟着销毁），主线程才装全局 `TSYNC` 。

> **当前限制**：这部分还放在 `debug.container.seccomp=1` 开关下的实验模式。因为 `seccomp` 过滤器会被 `fork + execve` 后的子进程继承，但用户态 `SIGSYS` 处理器不会跟着保留，所以目前不支持子进程 `execve` 换映像。

## ART / DEX 层：免 Inline Hook 的装载期字节码改写

### 为什么放弃 ArtMethod 入口替换

做 `SensorManager` 、 `AudioRecord` 、 `Camera2` 和 Java 层属性/策略透明化时，最早也试过直接改 `ArtMethod` 的 quick entry 跳到静态汇编 shim（仓库里还留着 `art_probe.c` 和 `art_shim.S` ）。在 Android 16 真机上用 `process_vm_readv` 读出 `Method.artMethod` 对比冷/热方法，结果只找到 1 个可执行字段且两者都指向解释器 stub；往 `+56` 写进去成功了但调用行为没变化， `+48` 则不是可执行地址。考虑到各家 ROM 的 `ArtMethod` 布局差异也比较大，继续盲试偏移维护成本偏高，就先停掉了这条路。

目前我们的方案是改走装载期静态改字节码：在把客体 DEX 交给 `InMemoryDexClassLoader` 之前，用 `smali-dexlib2` 把目标调用点原位替换掉。比如客体里的：

```
invoke-virtual {v0, v1, v2}, Landroid/hardware/SensorManager;->registerListener(...)Z
```

直接改写成：

```
invoke-static {v0, v1, v2}, Lcom/elegy/container/guest/GuestSensorBridge;->registerListener(Landroid/hardware/SensorManager;...)Z
```

原来的 receiver 顺理成章变成静态桥接方法的第一个参数，指令宽度不变，不加寄存器，不改栈帧，ART 解释器、JIT、AOT 都不用管。

### 同宽调用点改写与三级快筛

21 个 DEX、上百 MB 的大型 App 如果每个 DEX 都完整丢给 `dexlib2` 反序列化，启动直接超时。 `DexCallSiteRewriter.rewrite()` 在真正改写之前做了几步过滤：

#### 字节级字符串表预筛与 MethodSection 预检

-   构建 `DexBackedDexFile` 之前，先用 `DexCallSiteScanner.referencesOwner()` 直接在原始 `ByteBuffer` 上扫字符串表，没出现目标类描述符（比如 `Landroid/hardware/SensorManager;`）就直接返回原 `ByteBuffer` ，零对象分配。
-   命中之后再扫一遍 `source.getMethodSection()` ，确认确实引用了目标方法签名才去遍历指令。

#### DEX 040 魔数兼容

Android 10+ 会编出 `040` 版本的 DEX，但 `dexlib2 3.0.3` 最高只认 `039` 。 `040` 只是放宽了标识符字符集，字节码和表结构跟 `039` 一样。所以在交给 `DexBackedDexFile` 之前把头部 `bytes[5..6]` 临时改成 `'3','9'` ，写完后再改回 `'4','0'` 。

> DEX 的 Adler32 从偏移 12 算起，SHA-1 从偏移 32 算起，都不覆盖前 8 字节魔数，所以还原回去校验和依然合法。

### 21-DEX 大包的 OOM 与 65K 溢出处理

最初用 `MemoryDataStore` 序列化改写后的 DEX，Dalvik 堆里会同时挂着 `bytes[]` 、 `DexBackedDexFile` 、 `DexPool` 、 `MemoryDataStore` 四份副本，在 21-DEX 的商业 App 上直接 OOM。

改成单 pass 合并规则 + `FileDataStore` 写临时文件 + 写出前主动把 `source` 和 `bytes` 置空 + 读回堆外 `DirectByteBuffer` 之后，Dalvik 堆峰值压下来很多；碰到 65K 池溢出就 fail-open 直接回退原始 DEX（ `DexCallSiteRewriter.java` ）：

```java
DexPool pool = new DexPool(source.getOpcodes());
for (ClassDef cls : source.getClasses()) {
    pool.internClass(affected.contains(cls.getType()) ? rewriteClass(cls) : cls);
}
if (pool.hasOverflowed() || pool.typeSection.getItemCount() > 0xffff
        || pool.protoSection.getItemCount() > 0xffff) {
    return new Result(input, 0, 0, true, Collections.emptyMap());
}
// 写出前主动断开输入引用，降低峰值 Dalvik 堆
source = null;
bytes = null;

File tmp = File.createTempFile("dex_adapt_", ".dex", tempDir);
try {
    FileDataStore store = new FileDataStore(tmp);
    try {
        pool.writeTo(store);
    } finally {
        store.close();
    }
    pool = null;
    // 用堆外 DirectByteBuffer 承接结果，不占 Dalvik 堆
    ByteBuffer rewritten = ByteBuffer.allocateDirect((int) tmp.length());
    try (FileChannel ch = FileChannel.open(tmp.toPath(), StandardOpenOption.READ)) {
        while (rewritten.hasRemaining() && ch.read(rewritten) >= 0) {}
    }
    if (version == 40) {
        rewritten.put(5, (byte) '4');
        rewritten.put(6, (byte) '0');
    }
    rewritten.flip();
    return new Result(rewritten, sites, 0, false, tagCounts);
} finally {
    tmp.delete();
}
```

### 多进程原子分片缓存（25.4s → 15ms）

大型 App 启动瞬间经常同时拉起主进程和 `:push` 、`:tools` 等 3–4 个子进程。如果每个进程冷启动都重跑一遍 21 个 DEX 的改写，启动耗时要 **25.4 秒**。 `GuestDexAdapters.java` 按 `(apkDigest, rulesFingerprint)` 做了分片原子磁盘缓存，热启动适配耗时降到了 **15ms**；默认跳过未启用的 `identity` 规则时，冷启动也压到了 **6.23s**。

#### 宿主归属隔离与防损坏校验

-   缓存目录我们没有放在客体 `dataDir` 里——清理旧指纹目录时会递归删目录，放客体目录下存在误删客体 SDK 文件的风险。目前统一放在宿主 `codeCacheDir/dex_adapt/<pkg>` ，建目录时写入 `.container_dex_cache` 标记文件（ `OWNER_MARKER` ），清理前先核对标记。
-   读缓存时校验 `0x70` 字节 DEX 头、魔数、文件长度，并限制单文件不超过 64 MiB，避免磁盘截断引发巨型内存分配。

#### 64 条带锁解决 OverlappingFileLockException

Linux `fcntl` / Java `FileChannel.lock()` 是按进程加锁的，同一个 JVM 里两个线程同时锁同一个文件会直接抛 `OverlappingFileLockException` ，结果两路都以为锁失败，又各自重改一遍。所以在调 `FileChannel.lock()` 之前，先用 64 槽有界条带锁 `ReentrantLock[] CACHE_LOCKS` 按锁文件路径哈希做进程内互斥，拿到后再加跨进程文件锁，最后写临时文件 + `fsync` + 原子 `rename` 。热路径读缓存不拿任何锁。

## Framework 层：Android 12–16 事务还原与 Binder 死亡闭环

L1 层除了靠 `caller-slots.txt` （701 条对照 AOSP 校验过的 Binder 参数槽位）做声明式包名/身份改写，在实际跑跨 App OAuth 授权回跳、多进程 `ContentProvider` 和多 `singleTop` 页面时，很多怪问题都出在和 AOSP 状态机的细微偏差上。

### ClientTransaction 身份核验与事务还原

#### 目标三元组校验与「校验前不消费 Token」

同进程启动 Activity 时，为了避免占坑 `Intent` 里塞入跨 ClassLoader 反序列化失败的 `Parcelable` ，真实 `Intent` 留在内存表里，占坑 `Intent` 只带一个 `_c_token` 。

多槽位复用、进程被杀重建（ `generation` 递增）或者历史 `PendingIntent` 重放时，旧槽位/旧代次的占坑 Intent 可能投递到新进程。如果还没核对身份就把 `_c_token` 消费掉了，合法目标的信封就被毁了。 `ActivityHooks.verifyTarget()` 在消费 token 之前先核验 `(targetSlot, targetProc, targetGen)` ，遇到通知拉起、跨客体跳转、Document 模式或 `singleTask` 时再加验 `pid` 和 APK `digest` ：

```java
boolean ok = targetSlot == mySlot && targetProc != null
        && targetProc.equals(rt.ai.processName)
        && targetGen > 0 && targetGen == rt.generation;
boolean notification = si.getBooleanExtra("_c_notification", false);
if (ok && (notification || si.getBooleanExtra("_c_cross_guest", false)
        || si.getBooleanExtra(GuestRestart.PREPARE, false)
        || (si.getFlags() & Intent.FLAG_ACTIVITY_NEW_DOCUMENT) != 0
        || ActivityStubPool.isSingleTask(rt.hostPkg, mySlot, cn.getClassName()))) {
    String digest = notification ? rt.contentDigest : rt.activityRoutingDigest();
    ok = si.getIntExtra("_c_target_pid", -1) == android.os.Process.myPid()
            && digest != null && digest.equals(si.getStringExtra("_c_target_digest"));
}
if (!ok) {
    // 校验不过，不消费 _c_token
    return false;
}
```

#### 跨 App 授权跳回丢失回调：mPendingNewIntents 批处理合并

跑跨 App 授权登录时遇到过「明明跳回来了却没触发登录」的情况，翻 AOSP `ActivityTaskSupervisor` 才找到原因：AOSP 经常把 `LaunchActivity` 和 `NewIntent` 合并在一个 `ClientTransaction` 里，或者在 `preExecute` 时把新 Intent 塞进下面三个列表之一：

-   `LaunchActivityItem.mPendingNewIntents`
-   `ActivityRelaunchItem.mPendingNewIntents`
-   `ActivityRelaunchItem.mActivityClientRecord.pendingIntents`

如果 `ActivityHooks.decode()` 只还原了 `LaunchActivityItem.mIntent` 和独立的 `NewIntentItem` ，漏掉这几个 `List<ReferrerIntent>` ，客体 `onNewIntent` 收到的就是没解包的宿主占坑 Intent，授权 `code` / `state` 直接没了。

#### Android 15 事务容器变更兼容

Android 15（API 35）改了 `ClientTransaction` 的内部结构，部分事务调 `getTransactionItems()` 会返回 `null` ，需要回退到 `mActivityCallbacks` 和 `mLifecycleStateRequest` 。另外每个 Item 的解码都要单独 `try/catch` ，遍历前也要先拷贝列表，不然边迭代边删无效回调会触发 `ConcurrentModificationException` 。

### 合成 ContentProviderHolder 的死亡闭环

客体 A 访问客体 B 的虚拟 `ContentProvider` 时， `ActivityManagerProxy` 会拼一个合成的 `ContentProviderHolder` 返回给 `ActivityThread` 。如果按常见写法把 `holder.connection` 留成 `null` ，平时查数据完全看不出问题——直到客体 B 进程突然挂掉。

客体 B 一死，AOSP `ActivityThread` 的 `ProviderClientRecord` 收到 `binderDied` 回调后会调：

```java
ActivityManager.getService().unstableProviderDied(holder.connection);
```

`holder.connection == null` 会让 AMS 直接抛 `NullPointerException` ，再经由 Binder 传回活着的客体 A，把客户端一起带崩。

目前我们的处理方式是：构造合成 `ContentProviderHolder` 时塞一个容器自己建的本地 `Binder` 令牌，注册到 `syntheticConnections` 并发表里并挂上本地缓存清理回调；在 `ActivityManagerProxy` 里把 `unstableProviderDied` 、 `removeContentProvider` 、 `refContentProvider` 三个调用拦下来自己处理，不往系统 AMS 透传：

```java
if (("unstableProviderDied".equals(name) || "removeContentProvider".equals(name)
        || "refContentProvider".equals(name)) && args != null && args.length > 0) {
    Runnable invalidate = syntheticConnections.get(args[0]);
    if (invalidate != null) {
        if ("unstableProviderDied".equals(name)) invalidate.run();
        return method.getReturnType() == boolean.class ? Boolean.TRUE : null;
    }
}
```

### 容易漏掉的启动细节：同步 ActivityThread.mInitialApplication

> 装载客体 `Application` 时，除了改 `LoadedApk.mApplication` ，还得把 `ActivityThread.mInitialApplication` 一起改成客体 `Application` 。不少商业 App 的风控或加密 SDK 会在 JNI 里反射调 `ActivityThread.currentApplication().getAssets()` 去读客体 `assets/` 里的公钥文件，没同步的话拿到的是宿主 `AssetManager` ，找不到文件就容易在业务回调里抛一连串不好查的 NPE。

## 多通道同源虚拟定位与工程门禁

### 单一连续轨迹派生全通道视图

只 Hook `LocationManager.getLastKnownLocation` 改经纬度，在多通道交叉校验下很容易穿帮——比如 `speed` / `bearing` 跟位置变化对不上、椭球高和 MSL 海拔打架、GNSS 星数跟 NMEA 语句不一致，或者 Wi-Fi/Cell 时间戳单位写错。

目前我们的方案是让 `VirtualLocationEngine` 按 `SystemClock.elapsedRealtimeNanos()` 算 `dt` ，从同一条连续可微轨迹 `positionAt(t) = (lat, lon, alt)` 派生所有通道的数据：

![多通道同源虚拟定位派生管线](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/12762051e5173cc9.webp)

| 通道  | 同源约束 |
| --- | --- |
| Location (`gps` / `fused` / `network` / `passive`) | 同一 `nowNanos` 下只加精度包络内的确定性偏移（gps 3.8–5.4m，fused 4.5–6.8m，network 12.0–18.5m）； `speed` / `bearing` 用 `dt = 0.05s` 中心差分位移矢量算出来 |
| 高程  | 按 NOAA/NGS `h(椭球) = H(MSL) + N(大地水准面差距)` 计算， `Location.getAltitude()` 、 `getMslAltitudeMeters()` 和 NMEA GGA 共用同一 `N` |
| GNSS + NMEA | 可见 12 星（8 GPS + 2 BDS + 2 GLONASS），参与解算 `usedInFix = 8` 颗 GPS，对齐 GGA/GSA/GSV 和 `Location` extras `satellites` ，5 类 NMEA（GGA/RMC/VTG/GSA/GSV）共用同一 Fix 与 ASCII XOR 校验和 |
| CellInfoLte + Wi-Fi ScanResult | `CellInfoLte.mTimeStamp` 填纳秒， `ScanResult.timestamp` 填微秒； `getScanResults` 兼容 API 31–34 `List` 与 API 35–36 `ParceledListSlice` |

为了防止探针自己写漏了，引擎里还加了 5 种阴性反证模式（ `mock_flag` 、 `divergent_provider` 、 `jump` 、 `bad_nmea_checksum` 、 `gnss_cell_mismatch` ），专门用来反测 L01–L08 一致性门禁能不能准确报警。

### 实机与跨 API 验收情况

目前在 R49 / `v0.9.5` 上跑过的自动化门禁覆盖了 API 31–36（含 API 35 16 KiB 页模拟器和 API 36 真机）：

| 验证项 | 环境  | 结果  |
| --- | --- | --- |
| 主流程与 Native I/O 门禁（ `verify_phase12.sh` ） | API 34 / API 35-4K / API 35-16K / API 36 真机 | 103/103 PASS（API 31 为 102/103，API 32–33 为 101/103，差项都是旧版 AOSP 外部广播可观测性限制） |
| ELF 16 KiB + 0 RWX 静态校验（ `verify_native.py` ） | `libcontainer_native.so` (4 `PT_LOAD`) / `libhooktest.so` (3 `PT_LOAD`) | PASS（ `zipalign -c -P 16 4` 返回 0，0 RWX） |
| L2 Native 专项（ `verify_l2_native.py --probe` ） | API 36 真机（ `seccomp off/on` ） | PASS（ `phdr_leaks=0` ） |
| L3–L5 桥接与 Camera / Sensor 探针 | API 36 真机 | PASS（L3–L5 4/4；Camera & Sensor `mode=1/0` 均通过） |
| 多通道定位一致性（ `verify_location_consistency.sh` ） | API 36 真机 | 24/24 PASS（含 5 种阴性反证，标准 logcat 0 敏感泄露） |

## 还没解决的几个问题

两轮对照 AOSP 审计下来， `v0.9.5` 还有几块没彻底收口，留到后面慢慢补：

-   `BaseStubService` 目前同槽多个客体 Service 共用同一个底层物理 `ServiceRecord` ， `stopSelf` 和 `stopForeground` 之间会互相影响， `START_REDELIVER_INTENT` / `START_STICKY` 语义也没完全拆开。
-   跨 Guest 的深度互通还没做完，比如客体 A 直接访问客体 B 的虚拟 `ContentProvider` / `FileProvider` URI，以及 `Activity.setResult()` 返回 URI 的跨进程临时授权。
-   `seccomp` 开启 `TSYNC` 之后，遇到 `fork + execve` 切换子进程映像的问题还没处理。
-   部分客体会在 `Application.onCreate()` 里再次调用 `WebView.setDataDirectorySuffix()` ，可能把容器预设的槽位隔离目录盖掉，这块还要补拦截。

第一版大概就先整理到这里，后面把多 Service 隔离和跨 Guest Provider 补完再接着写。
