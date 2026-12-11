---
title: 【看雪】一次 unidbg 的 Dart 运行研究记录
source: https://bbs.kanxue.com/thread-293863.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-11T22:41:47+08:00
trace_id: 299a27d7-412d-4fe0-8b47-61b3138cb952
content_hash: a496325955e40e691fec04ec941883479795a2cca3eb98dbf0265ab48d8be7c6
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-8153-bb4a-c88fd5c2a2ac
ioc: null
---

本文关注一个问题：能否像 unidbg 运行 native so 那样，在 Java 中加载 Flutter 的 `libflutter.so` 与 `libapp.so` ，初始化 Dart VM，并按名称调用 AOT 快照中的函数。

Flutter Release 包的业务逻辑主要编译进 `libapp.so` 的 Dart AOT 快照，而不是 Java 层或普通 native so。unidbg 模拟的是 native so 的执行环境，Dart 快照仍需 Dart VM 才能运行。FAEE 的做法是用 unidbg 的 `AndroidEmulator` 建立 64 位 Android 环境，加载两个 so、初始化 Dart VM，并把函数入口接到 Java；主流程不启动原 App。

整体链路如下：

```
unidbg（AndroidEmulator）
  ├─ 加载 libflutter.so / libapp.so
  ├─ 拦截系统调用，补齐内存、线程与寄存器现场
  ▼
libflutter.so（Dart C API 与 VM 实现，LOCAL 符号按偏移定位）
  ▼
Dart VM（Dart_Initialize / Dart_InitializeParams / isolate / heap）
  ▼
libapp.so 的 AOT 快照（kDartSnapshotData / kDartSnapshotText）
  ▼
目标函数调用入口（堆 Closure 或 Dart_Invoke 按名称调用）
```

实测结果是：arm64 Android 上覆盖了 Dart 3.3.4 与 3.5 至 3.14 的多个版本点，Java 入口能够按名称调用函数；传 3 返回 34803、传 7 返回 81207，说明参数确实进入函数。LocalSend、myapp、BiliTune 可从 APK 候选名与堆中 Closure 的交集筛出可调用入口；Nexus、Veto 两个 3.13 样本的堆扫描候选无法直接调用，改用按名称带参调用后拿到结果；awfar 的 VM 虽然启动成功，但堆中没有可用 Closure。

### 样本与结果概览

| 类别  | 样本 / Dart 版本 | 成功项 | 失败或未覆盖项 |
| --- | --- | --- | --- |
| VM 初始化基线 | tiniesmerge（3.3.4）、3.5.0、3.6.2、3.7.2、3.9.2、3.10.1、3.10.8、3.11.5 | 8 个版本点完成 VM 初始化；tiniesmerge 在契约号修正后通过 | 无   |
| 新版堆布局 | BiliTune（3.12） | 1 个版本点完成 VM 初始化；Closure 路径可调用 | 72GB mmap 需按实际 heap 区间映射 |
| 3.13 结构变化 | Nexus（3.13.3）、Veto Messenger（3.13.2） | 2 个样本 VM 初始化和 one_click 四步通过，按名称带参调用通过 | 堆 Closure 路径失败：候选对象存在但不可调用 |
| 3.14 扩展 | 两个 3.14 样本 | 2 个样本四步通过 | 样本数量有限，不能外推到全部 3.14 应用 |
| 函数入口验证 | LocalSend、myapp、BiliTune、Nexus、Veto | 多路径调用通过： `identityHashCode(3)` 返回 34803， `identityHashCode(7)` 返回 81207 | awfar（3.5.0）VM 成功但堆中 0 个 Closure，函数发现失败 |
| 老构建与符号异常 | 2.16 批样本、2020 老符号包样本 | 完成了失败原因定位 | 符号包不全、缺 `Dart_Initialize` 、RW PT_LOAD 数量不一致，未纳入成功统计 |

按本文口径，VM 初始化明确成功 11 个版本点：3.3.4、3.5.0、3.6.2、3.7.2、3.9.2、3.10.1、3.10.8、3.11.5、3.12、3.13.2、3.13.3；另有两个 3.14 样本通过四步验证。失败集中在三类：老构建符号包不完整、堆中没有 Closure、3.13 的堆 Closure 候选不可直接调用。第三类已由按名称带参调用绕过。

## 一、启动 VM

### 先在真机上验证可行

先验证两个 so 脱离 App 后能否单独启动 Dart VM。做法是用 NDK 编译一个 C 探针，单独 `dlopen` `libflutter.so` 和 `libapp.so` ，不启动 App，直接调用 Dart C API。先在真机上验证，是为了缩小问题边界：真机已提供内存、线程和 so 加载机制，探针失败时原因基本在探针自身；模拟环境中这些能力都需要补齐。先证明“脱离 App 可以启动 VM”，后续才能区分“路线不可行”和“环境未补齐”。

探针启动 VM 后，再从堆中提取 App 自身的函数 Closure。Closure 保存函数入口和捕获变量；AOT 会裁掉大量函数名，但堆中仍存活的 Closure 保留了部分名字。把这些函数对象连同名字和入口一起找出，就能得到真机侧的函数入口， `identityHashCode` 即通过这一方式取得。

随后验证现场重放：在真机上记录 VM 运行到某一步时的寄存器、栈和堆，回到模拟环境原样恢复后继续执行，结果与真机一致。这样就不需要每次连接真机，但该现场与具体 Dart 版本绑定，换版本需要重新采集。

真机侧步骤走通后，转向 unidbg 加载 VM。

### unidbg 卡在 Dart_Initialize

使用一批已有的 arm64 Flutter 样本：BiliTune、MyBMW、olib、WeAppDev、BilldDesk、LocalSend、eBay、billd，Dart 版本覆盖 2.16 到 3.12。其中 2.16 批老构建符号包不完整，未能进入初始化。先在 unidbg 中启动 64 位 Android 环境，逐个验证 VM 初始化能走到哪一步。

这些样本都卡在同一处：无法进入 VM 初始化。初始化需要调用 `Dart_Initialize` ，但该函数的入口未直接暴露在 so 的可用符号中，关键问题变为如何定位它的地址。

### 符号包、偏移和加载基址

Dart API 在 `libflutter.so` 中是 LOCAL 绑定，动态符号表查不到， `dlsym` 也无法取得地址。要调用 `Dart_Initialize` ，需要自行计算函数入口。

Flutter 官方符号文档 [Crashes.md](https://github.com/flutter/flutter/blob/main/docs/engine/Crashes.md) 给出的产物路径格式为 `https://storage.cloud.google.com/flutter_infra_release/flutter/<ENGINE_HASH>/<VARIANT>/symbols.zip` ；较新构建中的部分产物是未剥离的 `libflutter.so` ，需按文档用 `llvm-objcopy` 提取符号。这里能查到对应符号，但拿到的是偏移而不是绝对地址。

so 的加载基址每次可能不同：真机上 `dlopen` 返回的是句柄，不是加载基址，需要先确定 so 实际加载位置，再加上符号偏移，才是 `Dart_Initialize` 的真实地址。模拟环境同理，函数入口等于 so 加载地址加符号偏移。

这些偏移随 Dart 版本变化： `Dart_Initialize` 、 `Dart_Invoke` 、若干 flag 与 APP_SYMS 共 41 项，每个版本都需重新采集，并固化为 Runtime Profile。每项记录 `applies_to` 和 `evidence` ；构建信息不匹配时拒绝加载。

### 从 so 的 hash 中定位 engine commit

要获取匹配的调试产物，需要先确定 Dart 版本和 engine commit；两者通常都能从 so 中读取，但作用不同。

engine 调试产物按构建生成，并存放在 Google Cloud Storage 上，路径中包含对应的 engine commit。不知道 commit，就无法确定下载地址；下错产物，偏移也不属于当前 so。

Dart 版本用于解释调试产物：拿到符号后，需要按对应 Dart 版本的快照结构和符号布局解析出 so 中的偏移。版本判断错误，即使拿到产物，也无法正确计算偏移。

Dart 版本较容易提取： `libflutter.so` 中存在 `Dart VM version` 等离线字符串。engine commit 的识别更复杂，一个 so 中可能出现多个 40 位十六进制串，包括 Dart SDK 自身的 hash、内部标识和 NDK 编译器 LLVM 的 commit，单凭字面形式无法区分。

采用候选枚举加服务端验证的方式：将每个候选 commit 拼入调试产物的下载地址，由 GCS 的响应判定其有效性。返回 200 表示该地址存在对应产物，返回 404 则排除。判据不依赖 hash 的字面形态，也不依赖它在 so 中的位置。

例如，imagesorter 的 `cf56914b` 位于 BoringSSL cipher 表附近，起初被当作噪音跳过；启用 `--verify` 后该候选返回 200，说明它是有效 engine commit。hash 在 so 中的相邻数据与其有效性无关。

因此将默认策略改为强制验证：所有候选都执行 HEAD 请求，按响应筛选，不再按出现顺序或所在位置推断。只有返回 200 的 commit 才被接受。产物还必须与 APK 中的 so 属于同一构建，因为偏移按构建编入；构建不一致时，即使成功下载，偏移也不能使用。

通过这一步后，多数样本可以继续。未通过的两类情况是：so 中不存在有效 commit，所有候选在 GCS 上均返回 404；或者 so 被打包方定制，与官方产物不属于同一构建。后一类需要逐样本做符号适配，不在自动化覆盖范围内。

前述“采集不到”特指 engine commit 无法从 so 中可靠提取。继续往下分析时，缺失的信息不止一种，需要分别处理。

对于无法提取有效 commit 的 so，可由外部直接传入 commit 号。这只能省去自动提取步骤，验证不能省略：传入的 commit 仍需向 GCS 发起 HEAD 请求，返回 200 才算有效。本地已下载的符号包可以作为离线佐证，但判据仍是官方 GCS 的响应，不因 commit 是手工提供而放宽。

部分 so 连 `Dart VM version` 字符串也无法读出。此时可从 engine commit 反推 Dart 版本：Flutter 官方 [Where's my commit](https://github.com/flutter/flutter/blob/main/docs/releases/Where%27s-my-commit.md) 说明如何由 commit 找到 `DEPS` （ [当前文件](https://github.com/flutter/flutter/blob/master/DEPS) ）中的 `dart_revision` ，再按该 revision 查看 [dart_api.h](https://github.com/dart-lang/sdk/blob/main/runtime/include/dart_api.h) ，即可得到对应契约号。 `abi_from_commit.py` 实现的正是 `engine_revision → DEPS.dart_revision → dart_api.h` 这条链。六个版本字符串缺失的样本中，精确解析出五个：cone 为 4、elements 为 8、fluffy_board 为 4、flutter_http_server 为 4、squealer 为 9，覆盖契约号 4 到 9，均按 commit 逐级查得。

还有样本版本和 commit 都已确定，但仍无法通过：2020 年的老符号包中缺少 `Dart_Initialize` 这个 C 符号，RW PT_LOAD 数量也不一致。

### 初始化结构体版本：填错即失败

版本、commit 和符号偏移都确定后，还需核对初始化结构体中的契约号。

Flutter engine 启动 Dart VM 时会传入 `Dart_InitializeParams` 结构体，其第一个字段 `version` 是契约号。engine 编译时将该值取自 [Dart SDK 的 `dart_api.h`](https://github.com/dart-lang/sdk/blob/main/runtime/include/dart_api.h) 中的 `DART_INITIALIZE_PARAMS_CURRENT_VERSION` 宏；VM 启动时按此号解释后续字段的排列、偏移和结构体长度。该宏定义的是结构体布局版本，填错会使 VM 按另一套布局读取字段，导致初始化失败。

Dart 版本变化可能引起结构体字段增删或位置调整，契约号也随之变化。在模拟环境中初始化时，需要按对应版本自行构造结构体并填入正确契约号。

需要区分的是， `DART_INITIALIZE_PARAMS_CURRENT_VERSION` 只保存这一个契约号，不是偏移表。41 项函数与数据偏移由 profile_builder 从官方调试产物解析，已单独保存在 Runtime Profile 中。

tiniesmerge 是首个在该步骤被拦下的样本，Dart 版本为 3.3.4：profile 构建成功，但 `vm.json` 被 `gen_probe_config.py` 拒绝。

契约号同样采用双通道核对：从 raw.githubusercontent.com 与 GitHub Contents API 分别读取，两条路径结果一致后才写入登记表。3.3.4 为 8，3.8.1 为 9；填入正确值并重新生成 `vm.json` 后，VM 初始化通过。

这一步只解决“VM 按预期布局读取结构体”的问题。老符号包缺符号、符号产物与 so 不属于同一构建等问题仍需单独处理，自动化到此基本结束，余下部分按样本适配。

### 版本字段正确，初始化仍失败

3.3.4 填入正确的契约号后即可通过：结构体按 8 号布局构造，堆仍采用 3.12 之前的 8GiB 布局，符号也是旧版四符号形式。

从 3.12 开始，即使契约号正确，初始化仍会失败，原因在结构体版本之外。

3.12 的 compressed heap 改为三段布局：32GB guard、4GB heap、32GB guard，一次请求映射约 72GB，触发 `LARGE_MMAP_UNSUPPORTED` 。3.13 和 3.14 的契约号为 11； [3.13.2](https://raw.githubusercontent.com/dart-lang/sdk/3.13.2/runtime/include/dart_api.h) 与 [3.13.3](https://raw.githubusercontent.com/dart-lang/sdk/3.13.3/runtime/include/dart_api.h) 的 `dart_api.h` 中该宏为 `0x0000000B` ，结构体也不再包含 `vm_snapshot_data` / `vm_snapshot_instructions` 。但 AOT 快照符号合并为两个、 `Dart_InitializeParams` 升至 v11、 `vm_isolate_` 字段被移除，若仍按旧布局构造结构体，初始化同样失败。这些问题不能靠查号解决，需要分别处理。

### 3.12：一次要 72GB

3.12 之前 compressed heap 是一整块 8GiB，0x1fffff000。3.12 之后换成三段，前后各 32GB guard，中间 4GB 才放 heap。

\[32GB guard\] \[4GB compressed heap\] \[32GB guard\]

VM 一次请求 mmap(len=0x11fffff000)，差不多 72GB。真 heap 在 reserve base 加 32GB 的位置，前后两段 guard 只占地址，不真用。

LargeMmapSyscallHandler 原来把 base 硬编码在低 8GB，这么一映射就失败，写回 -1，Dart 报 mmap failed。

先验证 Unicorn 能否真实映射 72GB。探针更换多个起始地址后，一次性映射仍然失败；分段拼接也无法形成一整片连续区间。进一步测得单次映射上限约为 16GiB，32GiB 以上均失败，累计到约 24GiB 时也会失败，因此采用真实物理映射不可行。

处理方式是放弃对 72GB 地址区间做完整物理映射，只保留 VM 要求的 4GB 对齐 reserve base，并在后端映射其真正会访问的 4GB compressed heap，即 `[base+32G, base+36G)` 。 `heapBase()` 必须指向这段实际 heap 的基址；若误用 reserve 起点，对象指针会整体偏移 32GB。探针已在不同 base 和不同映射长度下验证映射与读取。

### 3.13：三处一起改

72GB 问题解决后，遇到两个 3.13 样本：Veto Messenger（Dart 3.13.2）和 Nexus（Dart 3.13.3）。Nexus 3.13.3 在 profile 阶段仍被拦下，缺少四个快照符号和 `vm_isolate` 。查阅 Dart SDK 官方提交（ [d36adbacaf](https://github.com/dart-lang/sdk/commit/d36adbacaf) ，对应 [Gerrit 500621](https://dart-review.googlesource.com/c/sdk/+/500621) ）和 Flutter [PR #187013](https://github.com/flutter/flutter/pull/187013) 后可以确认，这里涉及三处结构变化，并非单个样本异常。

第一处是 AOT 快照符号。旧版本把快照拆成四个符号，vm 和 isolate 各有一份 data 与 instructions，profile 按这四个名字查找。3.13 将它们合并为 `_kDartSnapshotData` 和 `_kDartSnapshotText` ，旧符号名自然无法命中。

第二处是初始化参数结构。 `Dart_InitializeParams` 升至 v11，删去 vm snapshot 字段，后续回调相应前移十六字节，entropy 从 `0x70` 移到 `0x60` ，结构长度从 `0x90` 缩到 `0x80` 。若仍按旧布局填写，VM 会按新布局读取，造成字段错位。

第三处是 `vm_isolate` 。旧版本通过 `dart::Dart::vm_isolate_` 静态字段指向当前 VM isolate，profile 将其列为必需项。3.13 改用 IsolateGroup 管理，该字段被移除，必需项因此始终无法凑齐。

改完实测，Nexus 3.13.3 的完整 one_click 四步全 PASS，VM 初始化 `passed=true blocker=NONE svc=25` ；Veto Messenger 3.13.2 合成单 APK 之后也是四步全 PASS。堆扫描里扫出 `candidates=694` 个候选对象。

### 脱机验证：通过标准

资产和版本信息备齐后，需要验证脱机环境能否真正启动 VM，以及能走到哪一步。

VM 并非可直接顺序执行的字节码，而是一组运行状态。首先要把 `libflutter.so` 和 `libapp.so` 加载进模拟内存，将 AOT 快照数据放到对应位置，再按已计算出的地址调用 `Dart_Initialize` 。

VM 启动后会按真机上的行为申请资源：申请大块连续内存作为堆、调整内存保护、查询线程名、创建 isolate 和线程。这些能力在真机上由系统和 App 运行时提供，在模拟环境中需要由执行框架补齐。

补齐方式主要是拦截 VM 发出的系统调用。对于超过 unidbg 32 位长度参数上限的大内存映射，框架通过后端直接映射并返回 VM 所需的地址；对 `MAP_FIXED` 调用，在预留地址上完成内存属性调整；unidbg 未实现的 `prctl` 线程名查询选项，则由框架补返回值。每项补齐都写入 `EnvLedger` ，记录补齐内容和触发位置。完成这些处理后，VM 初始化才能继续。

环境补齐后，才能判断 VM 是否真正启动。

MyBMW 3.9.2 是首个端到端通过的新样本，日志为 `[gate-mybmw] passed=true returned=true blocker=NONE svc=55 mmapLen=0x80000 largeMmapIntercept=1 fixedRemap=1 prctlIntercept=1 mapped=0x100000000 len=0x1fffff000` ，指纹与真机一致。这一批通过四个版本：LocalSend 3.11.5、eBay 3.6.2、billd 3.10.8、MyBMW 3.9.2。补充样本复验后，VM 初始化累计跑通七个版本：3.5.0、3.6.2、3.7.2、3.9.2、3.10.1、3.10.8、3.11.5。

3.12 以上版本最初卡在 `LARGE_MMAP_UNSUPPORTED` ，相关处理已在前文说明。至此，VM 启动这条主线走通。

### 扩展到 3.14

3.13 打通后，继续向新版本验证适配是否可延续。

先核对头文件：3.14 的结构与 3.13 基本一致，原有改动可直接复用；新增的版本号字段在当前调用路径中未使用，不影响初始化。版本对照表已补到 3.15 测试版，后续版本仍以官方源为准。

实际运行两个样本，四步验证均通过。这说明该流程可以扩展到 3.14，但不代表所有 3.14 应用都已完成适配。

## 二、让函数调起来

VM 启动只证明执行环境可用。下一步是按名称调用 AOT 中的函数，并确认参数确实传入。

### 用传参结果验证调用链

为验证参数传递，先选择几个简单函数： `identityHashCode(int)` 、 `max(int,int)` 、 `_newEmpty()` 。实测 `identityHashCode` 传 3 返回 34803、传 7 返回 81207；不同输入得到不同返回值，说明参数被传入函数，返回值不是固定值。

awfar 3.5.0 是反例：VM 初始化成功，但堆扫描失败，三个候选函数名均显示“堆中未找到”。相同测试在 LocalSend 上成功，说明扫描器本身可用，问题出在 awfar 自身的快照。

### Closure 候选存在但无法调用

3.13 样本在函数级再次受阻：堆扫描能找到候选对象，一种扫法得到 694 个，另一种得到 6 个，但 `samples` 列表始终为空，说明候选对象中没有可直接调用的 Closure。这与 awfar 候选数为 0 的情况不同，awfar 扫完整个 4GiB 区间也没有找到 Closure，因此需要单独分析。

先排除环境问题。显式调用 `prepareIsolate()` 返回 OK， `isolate=0x12eca540` 已创建， `Dart_CreateIsolateGroup` 的 data 为 `0x12f002c0` 、instr 为 `0x133d0000` ，说明初始化本身正常。

接着 dump Closure 对象的原始内容，看到 `0x39021` 、 `0x39041` 、 `0x39061` 等递增值。低几位是 object tag，高位 `0x39` （57）实际是压缩指针的高位，却被当成 cid。类型号解释错误后，按该类型读取对象必然失败；两路扫描导出的五个 Closure 都受到这一误判影响。

函数本身存在于 VM 中，签名也已列出，问题出在函数对象的定位方式，而不是函数缺失。

堆扫描难以稳定定位 Closure，因此改为按名称直接调用：由 VM 自行查库、查函数并传入参数。新增的带参入口全部走官方接口，原无参入口继续复用。传入 3 和 7 得到不同结果，验证成功：两个 3.13 样本均通过，3.12 样本沿用 Closure 路径也通过。

### 底层接口就绪，但演示入口尚未接入

底层 `invokeTopLevelWithArgs` 完成后，FaeeDemo 实际运行仍失败，原因是入口仍走旧的堆 Closure 路径。排查后确认，这不是兼容性问题：新接口已经存在，但用户实际运行的入口没有调用它，底层能力尚未接到入口层。

修改方式是让 FaeeDemo 根据 params 版本选择路径：v11 以上走顶层带参 `Dart_Invoke` ，v10 及以下走堆 Closure；函数名支持 `[library::]` 前缀，未指定时默认 `dart:core` 。这样新旧样本无需分别处理，由版本决定调用路径。

三个样本在 FaeeDemo 入口均为 INVOKE-PASS：Nexus 3.13.3 走顶层带参， `identityHashCode(3)` 返回 34803；Veto 3.13.2 走带库前缀的 `dart:core::identityHashCode(7)` ，返回 81207；BiliTune 3.12 走 Closure 路径， `identityHashCode(3)` 返回 34803。两条路径均已覆盖，3.12 的旧路径未被改坏。

最后将最初的 Veto Messenger 样本从头完整跑了一遍，结果校验四步全部正常，FaeeDemo 也拿到了正确结果。

## 三、交到用户手上

### 做成 Maven 工程

参考 unidbg 的使用方式，FAEE 提供可直接编译的 Maven 工程，并附带 JUnit 示例。用户在 Java 类中按 `loadLibrary` 、 `findSymbol` 、 `invoke` 的模板编写调用逻辑即可运行，实现位于 `faee-unidbg/` 。

底层使用 unidbg 的 `AndroidEmulator` 模拟 64 位 Android 环境、加载 so 并处理系统调用；FAEE 在其上适配 Dart VM 与 AOT 快照层。

### FaeeDemo：按名字调函数

`FaeeDemo.java` 是面向用户的调用入口。提供库名、函数名和参数后，它根据 params 版本选择路径：v11 以上走顶层带参 `Dart_Invoke` ，v10 及以下走堆 Closure；函数名支持 `[library::]` 前缀，未指定时默认 `dart:core` 。上一节的三个样本均已通过该入口取得正确结果。

### DebugDemo：把 Dart 函数送到调试器面前

`DebugDemo.java` 是另一个入口。它没有重写调试器，底层仍使用 unidbg 的调试能力；增加的是 Dart AOT 函数及其现场的准备流程。

准备流程分为四步。首先读取并校验快照，再按真机地址写回。其次恢复 THR、堆对象和 dispatch 表。然后按 `smi-stack-arg0` 约定摆放参数，将 X26 指向 THR base、X30 指向 park 落点、PC 指向 `entry_vaddr + base` 。最后从函数描述 JSON 中读取 entry 和 inner 地址，并设置断点。

unidbg 的 debugger 只认地址，不负责这些 Dart 层的现场构造。

实际运行 billd 的 `ddg` 时，日志显示断点命中入口： `PAUSED/BREAKPOINT pc=0x7b4f91f6c8 insns=1 bp=ddg entry` ；单步一步为 `PAUSED/STEP pc=0x7b4f91f6cc insns=2` ；继续执行可到达 inner 断点，寄存器和入口处机器码也已输出。这些结果来自实际运行，而非功能清单。

需要说明边界：停下来看到的是寄存器和机器码，不是 Dart 源码行号。AOT 中没有 Dart 源码级映射，因此这里的“可调试”并不等同于源码级调试。但确定断点位置、摆放现场，比单纯下断点更困难，也是该方案相对于纯地址调试器增加的主要能力。

### one_click 备资产，Java 写逻辑

one_click.py 只做 APK → profile → nm/readelf → vm.json → 启动验证这一步，把资产准备齐、环境确认好，主入口交给 Java。

## 四、总结

### 路线取舍

真机 hook 的优势是环境完整，适合验证行为和结果对照，但它依赖设备与 App 启动，不适合在 Java 侧做脱离原 App 的自动化复现。Frida 擅长真机进程内的动态插桩，但不提供 CPU 与系统调用模拟，也不直接给出可复现的脱机入口。因此本文选择 unidbg + Dart VM 适配层：保留 VM 本体，只补齐执行环境，用 Java 侧入口稳定复现调用；代价是仍需逐版本维护符号、结构体和堆布局，启动较慢，复杂对象现场和含 JIT 的长函数仍可能需要真机采集或额外适配。

### 不足

1.  启动开销较大：每次运行都需重新加载两个 so、初始化 Dart VM 并补齐环境，整体启动较慢，尚无法做到即拿即跑（一次初始化需要半分钟，可能以后可以优化）。
    
2.  版本兼容性有限：Dart 版本升级会改变符号、结构体与堆布局，如 3.12 调整为 72GB 堆、3.13 升级结构体并删除部分字段，每版都需单独适配。
    
3.  无法完全脱离真机：复杂对象现场、寄存器状态及含 JIT 的长函数仍需适配或者真机采集。
    

### 可能的优势

1.  可脱离原 App 独立运行：无需安装或启动完整 App，仅加载两个 so 即可初始化 VM 并调用函数。
    
2.  结果可真机对照：输出能与真实设备比对，如输入 3 返回 34803、输入 7 返回 81207，结果随输入变化，具备可验证性。
    
3.  无符号也能甄别函数：缺少真机函数名时，可用反编译候选名与堆中真实 Closure 结合分析，多个样本筛出可调用函数。
    
4.  可以看到 Dart 堆里对象的真实结构——它属于哪个类、有哪些字段、闭包指向哪段代码、捕获了什么变量，而不只是一堆需要自己按偏移去推的裸内存字节。
    

### 当前状态

仓库地址：https://github.com/r8e8cd8/FAEE

本文对应的实现在 `faee-unidbg/` 子目录：https://github.com/r8e8cd8/FAEE/tree/main/faee-unidbg ，里面有 Maven 工程、JUnit 示例和 `DEMO.md` ；仓库根目录 README 也按这条脱机路线写，包含快速开始和能力边界。另一条真机 adb 路线的 `flutter-aot-inspector/` 是早期工作，不是本文内容。

仓库里的代码目前主要用来验证思路和复现结果，工程化部分的状态以 README 和 CHANGELOG 为准。

有一点需要提前说明：这套方案的产物与具体构建强绑定。Dart 版本一变，符号偏移、结构体布局、堆结构都可能随之变化，因此更换 Flutter 版本后需要重新执行 profile-build；遇到尚未测过的构建，可能还要补充少量适配工作。静态分析这一步本身是自动化的，但结果绑定当时的 Flutter 版本、Dart 版本与 so 构建，旧 profile 不能直接沿用到新版本上。

R29vZCBsdWNrIG9uIG15IGV4YW0h

[#基础理论](https://bbs.kanxue.com/forum-161-1-117.htm) [#逆向分析](https://bbs.kanxue.com/forum-161-1-118.htm) [#工具脚本](https://bbs.kanxue.com/forum-161-1-128.htm)
