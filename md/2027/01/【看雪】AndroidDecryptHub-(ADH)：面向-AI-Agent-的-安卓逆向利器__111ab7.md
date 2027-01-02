---
title: 【看雪】AndroidDecryptHub (ADH)：面向 AI Agent 的 安卓逆向利器
source: https://bbs.kanxue.com/thread-294126.htm
source_host: bbs.kanxue.com
clip_date: 2027-01-02T23:07:21+08:00
trace_id: fb93f34b-4e50-4187-a4cc-e28071807d08
content_hash: 8559254600811d7740a6a787cd663febf0d6b7a5bc6ceb6fbab2f754c8317d9a
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44975244-d011-819a-92ff-d972e827c986
ioc: null
---

AndroidDecryptHub（ADH）是面向 AI Agent 接入的 Android `arm64-v8a` 运行时取证与逆向分析工具，由目标进程内原生 Agent、手机 Root 域设备服务、PC 端 Host 守护进程（100 项 MCP 工具）和跨平台 VMP 核心引擎 `decrypthub-vmp-core` 构成。主线已进一步合入 `LiveBridge v2` 与 `decrypthub-vmp-core 0.8.0` （Rust 原生核、可选 Dynarmic JIT、多线程仿真、白盒 DFA 与 ARM64 SSA 反编译）。工具配合xdec使用，动静结合，效果更佳！

经过大量的测试和改进，终于来看雪上发文了，总体来说效果还是很不错的，利于小白，一键刷入安装，然后完成逆向分析，插件刚开始发的时候也很受欢迎！倾向于懒人（我这种）逆向，但是效果还极其不错的一档。

再次感谢所有微信上和github上提出问题和bug的网友，以及X上的老外（虽然这里他看不见），改进了很多问题和修复的bug，本文不讲全量架构，只讲一些好思路和干货，不啰里八嗦炒冷饭

-   AndroidDecryptHub 开源仓库： [https://github.com/decrypthub/AndroidDecryptHub](https://github.com/decrypthub/AndroidDecryptHub)
-   共享 VMP 核心引擎： [https://github.com/decrypthub/decrypthub-vmp-core](https://github.com/decrypthub/decrypthub-vmp-core)

全插件提供给AI 100 项 Host MCP 工具 + 9 项 PC 侧 VMP 工具（共 109 项），有些臃肿，但是这样也能节省一些Token，未来继续优化，在大杂烩的同时，也有一些亮点  
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/ebeb160536fa98ed.webp)

## 一、全景架构与能力面

总体架构如下（AI生成）：  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/58d049f699bfdd07.webp)

-   目标进程内（libadh_agent.so）：只负责极简的采集与执行。不内嵌 HTTP/MCP/数据库，也不主动对外发起 TCP 连接，仅通过内核凭证鉴权的抽象 Unix Domain Socket（UDS）被动接收命令。
-   手机端 Root 服务（Device Daemon）：只做作用域管理、进程控制、轻量代理和 Mode-0 进程外观测，不承担重分析。
-   电脑端（Host ADH Daemon + decrypthub-vmp-core）：把所有存储、索引、反汇编、协议重组、VMP 仿真、反混淆和代码还原全部留在 PC 端。

> 实际使用中，AI（测试用的DeepSeek V4.1 Flash）展现出超出预期的逆向能力，尤其是在部分工作中，出乎意料的“取巧”，更是值得学习。

> 并且几乎不需要怎么编排，全流程完成逆向，通过Hook，找到各大大厂APP的网络栈，抓包。通过一些特征，快速找到算法和VMP。还原算法并且自行闭环验证。多subagent还原不同板块的算法，速度很快。

## 亮点功能

功能其实覆盖很多，很多功能都没必要拎出来讲，可以用github交给AI去分析分析就行。下面只讲部分AI在使用过程中觉得的亮点

### 1\. Mode-0 参数化 ebpf_uprobe V2

-   **纯 C 内置 `bpf_builder`**：运行时按请求参数动态拼装 `BPF_PROG_TYPE_KPROBE` 字节码并经内核校验器加载。
-   **split-APK 原地挂接与自动回退**：支持直接基于 APK inode 与内嵌偏移对 split-APK 映射的 `.so` 挂接多点 `uprobe` / `uretprobe` （单次会话最多 16 路）；对匿名或 JIT 页支持自动回退 `perf` 硬件断点。
-   **内核态复合过滤与多跳采窗**：
    -   按 `pid` / `tid` /是否主线程、寄存器精确值或 `[min, max]` 区间过滤；
    -   **跨 uprobe 时间门控（ `gate` ）**：入口 uprobe 在 BPF Map 中记录 `tid -> ktime_get_ns()` ，下游探测点仅放行落入 `ttlMs` 窗口内的同线程命中；
    -   经 `bpf_probe_read_user` 支持 **最多 3 跳带符号偏移解引用** （如 `@@x25+0xc0@-0x28:9728` ），1 KiB 分块读取单窗最高 32 KiB（总计 64 KiB）内存及用户态栈。
-   **用户态后置特征筛选**：支持在采样窗口上直接执行双端序 AES-128 / AES-256 轮密钥递推检验（ `aes128_sched` / `aes256_sched` ）、 `zlib_magic` 或最小熵值筛选。

> 用了才知道，AI 在 eBPF 这块的理解很强，很多逆向时候会直接拿 eBPF“取巧”，四两拨千斤。不过对于匿名映射或 JIT 生成的代码页还是挂不上，只能开 `fallbackPerf: true` 回退到 `perf` 的 per-CPU 硬件断点。

* * *

### 真机取证 → PC 混合仿真 → 轨迹还原 Python → 真机验真

通过 `LiveBridge v2` 衔接共享引擎 `decrypthub-vmp-core` （Android ADH 与 iOS IDH 共用同一套核心）：

-   **懒加载录制与 `.dhbox v2` 离线黑盒**：在基础 Android 环境层之上，仿真中遇到未映射数据页、代码页或未 Mock 的 Java 方法时，经 `LiveBridge v2` 向真机按需拉取或发起活体 RPC 并自动录制，一键凝固为自包含 `.dhbox v2` 离线包。
-   **Rust 动态加速核与稀疏 COW**： `dh_vmp_native` 运行时动态绑定环境内 Unicorn 2 共享库（并支持动态加载预编译 `dh_dynarmic` ARM64 JIT 插件），纯混淆路径全速运行于原生 JIT，常用 libc 内存/字符串函数映射为原生 ARM64 叶函数执行，仅在 `SVC` 与合成桩页边界回调 Python。内存采用三层 4 KiB 稀疏 COW（检查点保存/恢复 `< 0.1 ms` ），内置 `SYS_FUTEX` 协作式多线程（每线程独立 `TPIDR_EL0` ）与完整 Linux AArch64 信号帧。
-   **亿级指令裁剪**：C 层地址过滤 I/O Watchpoint 自动定窗、裸跑快进 + COW 快照恢复，以及分发器模式下的在线循环折叠。
-   **自动反混淆、在线白盒 DFA 与轨迹反编译**：
    -   强制双分支微仿真解 OLLVM CFF 平坦化（直出 IDA 修复脚本）；
    -   Register-VM / Stack-VM / Direct-Threaded 变长字节码 VM 自动画像、穿透不透明谓词提取 Handler、32 位 `wN` 精确零扩展与线性 MBA 化简；
    -   **基于稀疏 COW 会话的在线自动化 DFA**：内置 AES-128（Piret-Quisquater）与 SM4-128 求解器，面向无外部编码白盒实现自动故障注入采样并恢复主密钥；
    -   **基于单路径/循环展开轨迹的数据流级原生 ARM64 SSA 还原（ `decompile_native` ）**：支持缓冲区参数级还原、去符号密码原语摘要与 NEON/Crypto SIMD 提升，经符号提升、循环加宽与常量特化生成可执行 **Python 3** 代码，通过 20 向量自验与 `vmp_verify_oracle` 真机二阶逐字节验真（输出 `parityRate` ）验证泛化性。

> 让模拟执行跑起来，缺啥自动去真机拉，录成 `.dhbox v2` 。

* * *

### 声明式多跳/负偏移采窗与 memAfter 调用后捕获

-   **多跳与负偏移 `mem`**：支持 `@x2+24:32,@#1+8:256` 二级指针解引用与 `x3-40:40` 负偏移读取；事件序列化按需省略全零向量寄存器。
-   **`memAfter` 调用桩与现场改写**：开启 `memAfter` 时自动由尾跳切换为调用桩，返回瞬间抓取入口寄存器指针（ `x0..x9` ）或 `ret` 指向的输出缓冲（保留 `q0-q3` 返回值），并以同 `seq` 与入口事件配对；支持命中线程直接写入输出缓冲（ `writeReg` / `writeHex` ）及设置 `errno` 。

> VMP 解释器经常要把指令数组指针往回翻几十字节看上一条指令，普通只支持正偏移的写法根本没法用， `x3-40:40` 这种负偏移和 `memAfter` 基本省掉了大半临时手写回调的活。

* * *

### 真机 QBDI 追踪：真实线程栈切片与热点/定点过滤

-   **真实 pthread 栈动态切片**：先通过 `pthread_getattr_np` 实测当前线程栈剩余余量，余量充足时由外层 `alloca()` 切出 256–512 KiB 给 Guest 使用（底部预留 ≥ 320 KiB 给 Host QBDI，配 4 KiB 红区），小栈线程自动回退虚拟栈并在回执显式标注；叠加 AArch64 `x18` ShadowCallStack 256B 垫片、 `JNIEnv*` 过渡帧保留、PAC 剥离与 `QBDI_EXEC_TRANSFER_CALL` 逃逸拦截，支持含 JNI 回调的 `.so` 稳定追踪。
-   **按需过滤与分级录制**：非阻塞 `arm` / `collect` 生命周期，不硬录全量——支持 8192 槽恒定内存 `heatmap` （直出高频热边定位分发器），以及 `onlyAtPcs` （最多 16 个检查点 PC）、 `pcRanges` 、 `skipInsns` 定点抽样，同时提供 `edge` / `compact` / `full` 档位与 `in-hook` 瞬态微追踪；Host 侧支持 `str -> ldr` 反向污点切片、双轨迹差分及 `adh-tracedb/v6-compat` 导出（附 IDA Pro / Ghidra 脚本）。

> 真机 QBDI 只用来跑 `heatmap` 摸分发器、或者卡 `onlyAtPcs` 抓关键片段，亿级完整执行流直接打包 `.dhbox v2` 扔回 PC 跑。

* * *

### 结构锚点式魔改算法识别与增强 ARM64 XREF

-   **结构锚点识别**：按变异算法通常保留的骨架锚点检测自实现魔改——MD5（以 `K[0..3]` 为锚查改写 IV，并排重与 SHA1 的 16B 前缀重叠）、SHA1（以 `IV A..E` 为锚查改写轮常量）、SHA256（以 `K` 为锚查 `H0..H3` ），以及 64 字节独立字符窗口的变异 Base64 字母表与置换计数。
-   **增强 ARM64 XREF**：在常规寻址之外，补齐了 `ADD LSL#12` 、32/64/128 位缩放 `LDR` 及 `ADRP-only` 延迟消费形态的交叉引用解码。

> 魔改 MD5/SHA1 一般只改 IV 或轮常量其中一边，扫剩下的，很快就能把目标函数揪出来。

* * *

### 零偏移 ART 探测与大规模多 DEX 索引

-   **零偏移定位 `ClassLinker*`**：从 `libart.so` 的 `.dynsym` 导出表解析 `_ZTVN3art11ClassLinkerE` ，按 Itanium C++ ABI（ `+ 2 * sizeof(void*)` ）在 `Runtime::instance_` 中定位 `ClassLinker*` ，安全枚举全部活体动态与内存 ClassLoader。
-   **只读 `ArtMethod::data_` 入口解析**：直接解析所有 `native` 方法（含动态注册）对应的 `.so` 模块、偏移与 `jniStubKind` 。
-   **跨 64 DEX 扇出与 2 GB+ SQLite 优化**：单次检索自动扇出至多 64 个 DEX，单 DEX 未命中时亚毫秒级返回 `definedInOtherDex` ； `dex-index.sqlite` 采用主键结果复用与 `INDEXED BY dex_callers_by_callee` + `CROSS JOIN` ，实测 45 DEX / 2.13 GB 索引库 `callers` 查询约 2.5 秒。

> 45 个 DEX、2.13 GB 索引库上， `callers` 查询从 30 多秒超时压到 2.5 秒，加上 `ArtMethod::data_` 直接算隐藏 native 地址，在大 App 里找入口的速度快很多。需要 `libart.so` 还留着那几个 `.dynsym` 符号，而且换到更新的 Android 大版本（目前只主测了 SDK 35 / 36）还是得先核对一遍 ART 布局。
