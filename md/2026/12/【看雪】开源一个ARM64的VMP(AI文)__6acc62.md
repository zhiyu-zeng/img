---
title: 【看雪】开源一个ARM64的VMP(AI文)
source: https://bbs.kanxue.com/thread-293810.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-08T09:36:42+08:00
trace_id: 185ed3a3-401d-4d60-a26a-2011f77d37a8
content_hash: 8450cc895daa7f95a56845847ca92a4f41352ed423c89ef66c2971c462782a1f
status: synced
tags:
  - 看雪
  - Android逆向
  - 脱壳与加固
series: null
feed_source: 看雪·加壳脱壳
ai_summary: CatArmProtect（CAP）是面向 Android ARM64 原生 .so 的开源 VMP，支持对完整函数做 Mutation（等价改写）或 VM（语义转换）保护，并配套 ELF 写回与 APK 重打包。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-819b-8880-c6891edbb56b
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> CatArmProtect（CAP）是面向 Android ARM64 原生 .so 的开源 VMP，支持对完整函数做 Mutation（等价改写）或 VM（语义转换）保护，并配套 ELF 写回与 APK 重打包。
> 
> - **项目范围：** 输入已编译的 arm64-v8a ELF/APK 库，可按符号或地址加长度选择完整函数；当前不保护 Java/Kotlin DEX。
> - **两种路径：** Mutation 做受约束的指令替换、立即数拆分、条件分支改写及分支和 PC 相对地址修复；VM 把指令提升为语义 IR，生成字节码与匹配解释器载荷，并覆盖原入口尾部指令。
> - **代码生成：** 用标签和 fixup 统一处理 B26、PIC 的 ADRP/ADD/BR 入口与近端 RX 载荷；入口不可达或布局非法时拒绝输出。
> - **运行时设计：** 按函数实际用到的操作为其生成 handler，支持相对表分派与 relative-threaded 分派；JNI 采用固定九接口和签名契约，VM frame 为 135984 字节，调用前检查线程栈预算。
> - **扩展与验证：** 异常、setjmp/longjmp、signal、FP/NEON、原子、PAC/BTI 均需显式配置或 SDK 接入；回归主要跑 CheckJNI 的 x86_64 模拟器 native bridge，真实 4K/16K 页设备与性能数据仍待补齐。

最近把一个 Android ARM64 原生代码保护项目整理开源，名字叫 CatArmProtect，简称 CAP。这篇帖子主要介绍已经落地的功能和实现思路，也把现阶段的支持范围说明白，欢迎大家看代码、测试和指正。

项目地址：https://github.com/MuCheng2007/CatArmProtect

项目还处于开发初期，兼容性、保护效果、性能和接入体验都有很多需要改进的地方。目前以选定 ARM64.so 函数的二进制保护为主，提供 Mutation、VM 两种处理路径，同时配套 ELF 写回、APK 重打包和源码回归工具。

实现基于固定版本的 myVMP 源码子集，并进行了 Android ABI、二进制写回、代码生成、运行时和测试方面的扩展。上游版本、修改清单和许可证都保留在仓库中。

一、项目范围与整体流程

CAP 的输入是已经编译好的 ARM64 ELF 共享库。函数选择可以来自符号，也可以来自明确的地址和长度；选择对象需要是完整函数。当前保护范围是 arm64-v8a 原生库，Java/Kotlin 的 DEX 保护不在这一版范围内。

大致流程如下：

输入 ELF / APK 中选定的 ARM64 库

|

解析 ELF、定位函数

|

ARM64 解码、语义 IR 与控制流分析

|

栈边界、指令形态、调用 ABI 检查

|

Mutation / VM / Ultra

|

生成载荷、入口跳板、地址与元数据修复

|

输出保护后的共享库

|

可选：APK 重打包、对齐、重新签名

基础配置面向支持的整数叶函数。包含原生/JNI 调用、FP/SIMD、原子、异常或非局部跳转的函数，要使用相应的实验配置和显式契约；部分扩展需要输入库链接配套 SDK。

代码上将 ELF/Python 编排、C++ 后端、指令生成、字段编码和运行时 SDK 分开，尽量让出错位置能落到具体一层。

## Mutation与VM保护路径

二、三种保护模式如何工作

1\. Mutation：原生等价改写

Mutation 输出仍然是原生 ARM64 指令。当前实现包含经过约束的指令替换、立即数拆分、条件分支改写，以及搬移后的分支和 PC 相对地址修复。

这些改写需要同时考虑寄存器、NZCV、指令位宽和地址关系。比如，带标志位副作用的操作不能直接套用普通加法的改写；代码长度变化后，原来的分支目标也需要重新映射。

生成端会报告逐条布局、改写和重定位信息，Python 侧另有解码/重建逻辑校验这些结果。越界分支、不支持的 literal 形态、溢出或无法修复的布局会被拒绝。

2\. VM：语义转换与字节码执行

## VM语义转换与字节码

VM 路径将支持的 ARM64 指令提升为语义 IR，再生成字节码与匹配的原生解释器载荷。原函数入口被接到生成的运行时，选区中被替代的原指令尾部会被覆盖。

字节码层包含整数运算、条件与标志位、分支、内存、调用等语义，以及显式启用的扩展操作。对于暂不支持的指令和 ABI 形态，前端给出拒绝原因。

三、类型化代码生成与入口修复

ARM64 的跳转和 PC 相对寻址都有可编码距离与对齐要求。CAP 为此维护了独立的类型化代码生成模块，用标签和 fixup 处理分支、地址和 literal 引用，集中检查操作数、范围、溢出及修补位置重叠。

函数入口根据距离选择可用方案，例如近距离 B26，或 PIC 的 ADRP/ADD/BR 入口。若附加载荷无法直接到达，写入器会尝试在空闲 VA 区域规划有界的近端 RX 载荷；找不到合法布局就拒绝输出。

原生 gateway 则描述参数保存、栈参数复制、调用破坏集合和返回义务，显式跟踪 x18、callee-saved 寄存器与 LR。最终写入前还会独立核验生成的入口和尾部跳转。

相关实现：代码生成模块。

四、按函数生成 handler 与分派结构

VM 运行时以汇编模板为语义基础，根据函数实际用到的操作筛选 handler，再生成匹配的物理操作码、别名 gate 和分派结构。

当前包含相对表分派和 relative-threaded 分派，并使用相对位移描述目标关系。生成过程中要重新定位被保留 handler 内部的控制流和地址引用。

运行时会检查索引、gate 范围和对齐；生成端与写入端会核验实际分配的落点。这里的 CFG/分派校验用于限制执行边界，本身不等同于对整个产物提供密码学真实性保证。

按需生成减少了不必要的运行时代码，也为后续围绕具体函数调整 handler 和布局保留了接口。

五、字节码字段编码与 CFG 状态

字节码处理覆盖了字段、布局与状态几个层面：

操作码的逻辑/物理映射；

8/16/32/64 位字段的可逆变换；

字段端序、存储方向与布局变化；

与 PC、块和 profile 关联的状态；

跳转、循环、调用及返回时的状态衔接。

字段变换的共享规格位于 android/backend/codec/spec.json。生成器根据规格输出 C++ 常量和汇编例程，检查模式会核对生成文件是否一致。

执行时，活动操作数字段窗口被恢复为 handler 使用的形式；在后续分派和退出等约定位置重新编码。控制流跳转需要按目标 PC 对应的状态继续解码，因此不能只考虑顺序执行时的滚动状态。

CFG 层检查指令覆盖、块归属、分支目标和调用续接点，并将指令边界信息交给实际 dispatcher 使用。

这套机制的目标是增加表示恢复和分析成本。它是项目自定义的可逆编码协议，当前没有将其作为 AEAD 或独立的密码学机密性保证。

相关实现：字段编码与 CFG 模块。

六、寄存器角色布局、整数状态转换与融合

这一部分分成生成阶段和运行阶段两层。

生成阶段目前对 x10–x17 维护四种工作角色布局，与两种基础分派方式组合出八份基础运行时模板。生成器只改写声明区域内的寄存器操作数，保留 ABI 捕获区的约定。

运行阶段，整数 architectural state 使用 profile 相关的槽位和编码表示。可选的 sibling-state 路径在 owner/profile 切换时转换整数状态，并保持原有逻辑值。

对于满足条件的相邻整数操作，还提供实际的字节码及 native handler 融合，例如安全候选中的 AddImm/XorImm 组合。报告能够反映是否生成了融合操作。

这里也有明确的后续空间：目前实际 ARM64 桥消费的是整数 GPR、SP 和 flags 的相应表示，FP/vector 状态尚未获得同等完整的编码接入。

## 原生调用与JNI契约

七、原生调用与 JNI 契约

带调用的函数需要处理参数、返回值、栈、隐藏结构体返回地址、平台寄存器以及回调重入等问题。CAP 使用显式 ABI 声明描述选中函数和调用点，校验后再生成对应桥接。

配置 当前定位

integer-leaf-v1 支持范围内的整数/指针叶函数

integer-call-lab-v1 明确机器字 ABI 的原生/JNI 调用与线程预算

arm64-extended-lab-v1 显式开启 FP/SIMD、原子、硬化与上下文扩展

未知业务调用仍需要提供契约。扩展调用覆盖已支持的标量、pair/sret、FP/HFA/HVA 等形式，原生栈参数使用有界布局。

JNI 目前采用固定槽位及签名契约，覆盖 GetVersion、ExceptionClear、GetStringUTFLength、GetStringUTFChars、ReleaseStringUTFChars、GetArrayLength、GetByteArrayElements、ReleaseByteArrayElements 和 ExceptionCheck 九个接口。运行时校验声明目标与当前线程 JNIEnv 表中的实际目标。

字符串和字节数组测试包含空值、获取失败、异常清理、释放、复制/直接缓冲以及 COMMIT/ABORT 路径。缓冲生命周期的部分验证依赖测试语料计数，当前并不是完整的运行时所有权跟踪系统。

## 线程预算与组件内嵌

相关实现：JNI 契约、ABI 声明。

八、线程预算和已编译 so 的组件内嵌

当前 VM frame 为 135984 字节，嵌套 VM 与跨 native 回调需要考虑累计栈位置。因此调用实验配置在大帧分配前检查实际线程栈边界、登记预算、native reserve 和活动 VM 深度。

栈范围来自 pthread 提供的线程属性。没有登记的线程、预算不足或上下文不匹配时，入口不会继续分配大帧。

预算组件可以随业务库链接，也可以编译成 provider，合并到未链接 SDK 的输入 so。二进制内嵌路径处理 LOAD、动态符号、重定位、哈希及初始化/析构入口，并维护组件 GOT/RELRO 的只读化。

线程接入还包含目标库 pthread_create 导入适配、TLS 析构回调，以及声明的导出入口、JNI 静态表和 RegisterNatives 调用点包装。这些接入都有范围约束，例如适配目标库的 pthread_create 导入，不自动覆盖其他模块任意创建的线程。

具体布局与生命周期约定见二进制组件内嵌说明。

九、FP/NEON、原子与 PAC/BTI

FP/SIMD 扩展包含支持范围内的标量浮点、固定 128 位向量操作、FPCR/FPSR，以及相应 ABI 桥接。测试会比较结果位模式和状态，避免只以能返回一个数作为通过依据。

原子操作覆盖已实现的 acquire/release、exclusive、CAS 及相关位宽/成对操作。测试包含竞争递增、失败路径和发布/获取场景。

PAC/BTI 路径保留相关语义与入口/gate 要求，并检查损坏认证返回地址和破坏 BTI 落点的负例。PAC 损坏 PC 负例要求产生允许的故障信号，正常返回仍判失败；真实设备的硬件执行结论需要后续补验。

这些能力依赖具体指令形态和扩展配置，暂未覆盖任意 ARM64 扩展指令集合。

十、VM 函数内部的 C++ catch/cleanup

异常支持既要处理穿过 VM 的展开，也要处理选中函数自己包含 catch 和 cleanup 的情况。后者需要把异常重新接回转换后的函数执行位置。

guest EH 路径解析输入 ELF 的 CIE/FDE、LSDA call-site、action 和 type table，保留原有 personality/typeinfo，由原语言运行时决定类型匹配和 cleanup 顺序。

原始调用 PC 对应到合成调用坐标；landing pad 则接到带有展开信息的 native stub，再恢复到映射后的 VM 字节码 PC。异常对象与 selector 返回 guest x0/x1，关闭被中断的字段窗口后继续原 handler 或析构逻辑。

该路径需要 unwind: true、guest_eh: true 和匹配的 SDK，当前用于 VM 模式，可与支持的 sibling-state 路径组合。测试包含 typed catch、catch-all、RAII 析构顺序、throw/rethrow 和自身递归。

十一、setjmp/longjmp 与 signal 上下文

非局部跳转

实现保留 libc 自己的 jmp_buf、signal mask 和返回语义。SDK 通过汇编恢复原生 SP/LR 后 tailcall libc，避免普通 returns-twice C 包装器留下已经失效的临时栈帧。

VM 额外保存需要恢复的 guest 寄存器、字段窗口和私有字节码状态，跳转时清理被跨过的 VM 帧并恢复预算深度。longjmp(env, 0) 的返回值按约定规范化为 1，volatile 局部变量所在内存不做回滚。

跨 so 场景需要参与库在同一线程显式绑定上下文 token，并满足各自的栈登记和 ABI 要求。未知、失效或上下文不匹配的缓冲区会被拒绝。

signal 与备用栈

SDK 的 sigaction 入口保存用户 handler、mask 和 flags，支持已实现的普通 handler、SA_SIGINFO、嵌套 signal、一次性 handler 和备用信号栈路径。

信号打断 VM 后，handler 可以重入受保护函数；正常返回后由原生机器上下文继续执行。备用栈切换和 siglongjmp 离开 handler 时，还需要恢复相应 guard 边界、预算和信号作用域。保存池预先准备，handler 路径不临时分配该保存池。

传给用户的 ucontext 包含生成后的真实机器 PC，当前没有提供任意写入原 guest PC 后恢复 VM 的接口。

以上扩展的接入与限制集中在上下文 SDK 文档。

十二、ELF 写回与 APK 工具

ELF 写入器尽量保留原有段 VA 和动态元数据，规划新的映射载荷，重定向选中函数入口，并核验原入口到新载荷的可达关系。对复杂输入中尚未支持的重定位或结构会明确拒绝。

APK 路径按选择配置处理 ARM64 库，保留 DEX，重新打包后进行 native library ZIP 对齐和签名。16 KiB ZIP 对齐、ELF LOAD 布局和真实 16 KiB 页设备兼容是不同的检查项。

输入不会被原地覆盖，输出文件及报告使用新路径发布。APK 签名使用调用者明确指定的 key 和密码环境变量。

十三、构建与一个基础使用示例

在 GNU/Linux 或 Ubuntu/WSL 中：

git clone https://github.com/MuCheng2007/CatArmProtect.git

cd CatArmProtect

sudo apt-get update

sudo apt-get install build-essential python3 cmake qemu-user \\

gcc-aarch64-linux-gnu g++-aarch64-linux-gnu binutils-aarch64-linux-gnu

sh android/backend/build.sh

查看目标函数并保护一个受支持的整数叶函数：

python3 android/catprotect_android.py inspect input.so capabilities.json --symbol my_function

python3 android/catprotect_android.py so input.so protected.so --symbol my_function

使用统一入口时，可以写一个叶函数选择文件：

{

"schema": 1,

"profile": "integer-leaf-v1",

"libraries": {

"lib/arm64-v8a/libbusiness.so": \[

{"symbol": "my_function"}

\]

}

}

python3 android/tools/product.py so input.so protected.so \\

\--selection selection.json --mode vm --a12

这些命令针对完整函数，输入需满足当前 ELF、对齐和指令范围要求。Android SDK/NDK 构建与 APK 工具的环境要求见仓库文档。

十四、目前怎样验证

源码仓库提供可以自行构建的测试语料和统一回归入口：

python3 android/tools/public_regression.py --output build/public-quick

python3 android/tools/public_regression.py --full --jobs 4 --output build/public-full

共享 backend 与基础输入在测试开始前构建一次，每套测试使用独立输出目录，记录命令、退出码和日志，并检查源码/后端身份在执行期间是否稳定。

## 验证范围与当前局限

这些结果证明的是相应测试语料下的执行与拒绝行为。当前 Android 运行记录主要来自启用 CheckJNI 的 x86_64 模拟器，通过 native bridge 执行 ARM64 库。真实 ARM64 4 KiB/16 KiB 设备、实际业务 APK 与单函数性能数据仍需要补齐。

字节码、运行时与 ABI 改动还会检查生成器输出、GNU 汇编对比、差分执行，以及错误目标、损坏 CFG/布局、错误调用契约、无效跳转上下文等负例。保护强度方面，后续需要单独建立语义恢复和跨构建分析复用的对抗基准。

十五、当前不足与后续方向

现阶段主要有以下不足：

指令、编译器形态和真实业务覆盖仍有限，部分能力需要显式配置或 SDK 接入；

核心运行时模板和状态表示还有规律可研究，多样化效果需要实际对抗来衡量；

FP/vector 状态编码接入、真实设备性能、长时间运行及复杂卸载场景还需要继续完善；

CLI、诊断、选择配置和文档体验仍比较早期。

后续会优先补真机和业务语料、量化保护开销，持续改进虚拟机表示、ABI 兼容与抗分析效果。也欢迎针对具体指令、调用形态或编译器输出提供最小源码复现，便于把问题纳入回归。

十六、源码与许可

项目主体采用 GPL-3.0-only，保留 myVMP 上游版权、许可证及修改清单，没有额外的运行时或链接例外。测试使用的单一 AOSP JNI 头文件保留 Apache-2.0 许可证和原始 NOTICE。

项目地址：CatArmProtect / CAP

欢迎通过仓库 Issue 或 PR 交流实现细节、报告问题和参与改进。
