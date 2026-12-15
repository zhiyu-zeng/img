---
title: 【看雪】GhostLock临时root第二弹 ：轻松对抗企业级hook检测
source: https://bbs.kanxue.com/thread-293905.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-15T21:09:00+08:00
trace_id: 7d22dd8c-5143-45b8-a898-6bcc5a20694c
content_hash: fd53fa0bdff56f86627072e74447df1eee690bd273d37060ef04c7d98edb754e
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43775244-d011-81c2-855e-f44e553b457d
ioc: null
---

> 系列文章：第一弹《GhostLock 临时 root 对抗企业级检测方案》解决了设备环境与临时 root 侧的对抗；提权成功之后，如何把对抗延伸到目标进程内部、隐藏环境与注入痕迹，就是本篇（第二弹 Hook 篇）要讲的内容：注入原理、Hook 能力与隐藏能力，以及 Duck / Momo 两个重点案例。
> 
> 一套自定义 Android hook / 注入框架的实战记录：覆盖多源一致性检测、运行时完整性检测、时序侧信道与隔离进程/AppZygote 对抗。
> 
> 本文仅记录授权测试设备上的安全研究与检测模型分析，不包含任何提权链或可直接用于线上对抗风控的完整成品；涉及的检测 App 仅用于验证检测/对抗技术原理。

## 前言

配合GhostLock临时root方案，直接注入目标app，轻松就能对抗掉app各种环境检测，省在无休止的折腾各种手机环境上

## 0\. 先看结果

测试环境：Samsung SM-A146U1，Android 15；注入框架为自定义 hook 框架。

四款检测 App 的最终界面如下：

| App | 界面结果 |
| --- | --- |

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ad03633004078916.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/17de67e1be4beaa0.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7144a035de13e57d.webp)
| Duck Detector | 0 危险（剩余为测试机自身的 Network Risk / SELinux 类基线提示） |
| 春秋 Native Check | 仅剩基线「第三方ROM/自编译内核」异常，无 USB 调试告警 |
| Hunter | 未发现风险，您的设备未发现问题（高风险 0） |
| Momo | 环境正常，没有发现对环境的修改 |

|     |     |
| --- | --- |
| ![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cddadca4ae41c146.webp) |     |
|     |     |

四张图右上角都有统一注入标记，用于确认模块确实加载到了目标进程。

## 1\. 从临时 root 到进程注入：衔接上一篇

第一弹《GhostLock 临时 root 对抗企业级检测方案》解决的是设备侧环境问题：在无法解锁 BL 的设备上拿到临时 root，并处理 root 环境本身带来的检测面。但拿到提权并不等于检测对抗结束——企业级检测 App 还会进一步检查目标进程内部：

-   Java 层的 Settings / 系统属性读取是否多源一致；
-   SELinux 强制状态、策略规则与 Java SELinux API 返回值是否异常；
-   native 层的 `/proc/self/maps` 、linker soinfo 是否出现注入库或异常映射；
-   系统调用耗时是否符合预期（时序侧信道）；
-   检测逻辑是否运行在隔离进程、AppZygote 等特殊进程中。

因此需要第二层能力： **提权成功后，在目标进程内完成注入，并在进程内部持续隐藏环境与注入痕迹**。这就是 Hook 篇要解决的问题。

### 1.1 注入原理（概念）

在已获得 root 权限的前提下，进程注入的核心思路可以概括为：

1.  **选择注入时机与进程作用域**：在目标 App 启动早期或运行期间，将自定义模块加载到目标进程，并覆盖主进程、带 `:` 的子进程、隔离服务、AppZygote 等不同进程模型；
2.  **安装 Hook**：模块在目标进程内安装 Java / Native Hook，拦截或改写检测所依赖的系统 API、属性读取、文件访问与系统调用；
3.  **隐藏环境与痕迹**：对检测方可见的进程内部视图做一致性伪装和痕迹隐藏，包括多源数据统一、内存映射隐藏、加载器记录隐藏等；
4.  **框架与模块解耦**：框架只负责通用注入、作用域匹配和模块入口回调，具体对抗策略由模块实现，便于快速适配不同检测 App。

下面是这套框架实际采用的注入链路与 Hook 注册原理。

### 1.2 注入链路：从 zygote 入口到目标进程

框架不采用“启动后再 ptrace attach”的注入方式，而是在 zygote 的进程创建链路上做一次 native inline hook：

1.  **在 zygote 侧拦截进程创建入口**：hook `nativeForkAndSpecialize` / `nativeSpecializeAppProcess` 一类 native 方法，在目标 App 进程尚未执行 `Application` 代码前拿到 uid、包名、进程名；
2.  **按作用域匹配进程**：同一套规则覆盖主进程、`:xxx` 子进程、 `isolatedProcess` 隔离服务、AppZygote（ `xxx_zygote` ）等进程名；匹配成功后把模块加载到当前 fork 出的子进程；
3.  **在 zygote 域只做最小动作**：zygote 域对 binder/IPC 有严格 SELinux 限制，因此这里只负责模块 APK 加载、入口调用与作用域分发，不碰 `ContentResolver` 、 `ContentProvider` 等需要 binder 的逻辑；
4.  **fork 继承**：AppZygote 之后 fork 出的 isolated 子进程自然继承已安装的 hook，不需要每个隔离进程再注入一次；
5.  **模块加载兼容**：Android 12/12L 下模块可能由内存 dex ClassLoader 加载，其 `nativeLibraryDirectories` 不包含模块 APK 的 lib 目录。此时 `System.loadLibrary` 会失败，需要按模块 APK 路径显式 `System.load()` 模块内的 `.so` 。

这种方式的优点是注入时机早（可以在目标 native 库 `dlopen` 之前装好拦截）、无 ptrace 附加痕迹、能覆盖普通注入很难处理的 AppZygote/isolated 进程；代价是必须严格区分 zygote 域和 App 域的权限边界，把需要 Context 的注册动作推迟到 App 进程内执行。

### 1.3 Java 方法 Hook 注册：ArtMethod 入口替换

Java 层采用 inline hook 思路，不依赖 Xposed 式方法替换框架：

1.  **定位目标方法**：通过目标 `ClassLoader` 拿到 `Method` ，必要时遍历线程 context classloader 或 hook `findClass` 捕获隔离的 sealed ClassLoader；
2.  **保存原入口并替换 ArtMethod**：保存目标 `ArtMethod` 的原 `entry_point_from_quick_compiled_code_` ，把目标入口改写为 hook 方法；同时准备一个 backup `ArtMethod` 指向原入口，供 hook 内部调用原实现；
3.  **静态 trampoline**：hook 跳板放在已有 `.text` 段内的静态池中（file-backed），不在运行时申请匿名可执行页，避免 `maps` 中出现 `rwxp` / 匿名可执行映射；
4.  **防止 GC 回收**：hook/backup 本体与 ClassLoader 由活线程持有，避免移动 GC 或 ClassLoader 卸载导致入口指针失效；
5.  **防 AOT 内联**：目标方法如果已被 speed 编译内联，入口替换不会生效。测试前需通过 `pm compile -m verify` 让目标停在 verify 模式，避免 AOT 内联绕过 Java hook。

Android 12/12L 还有一个容易踩的 ART 细节：如果目标类尚未 visibly initialized，ART 会在调用前把 ArtMethod 入口重置回 nterp 解释器入口，表现为“hook 明明写进去了，调用时却回到原方法”。处理方式是在 native 层解析 `libart.so` 符号，定位 `Runtime::instance_` 与 `ClassLinker::MakeInitializedClassesVisiblyInitialized` ，在安装 hook 前调用一次 visibly initialized 初始化，并清理 nterp fast path 相关标志位。由于应用进程不能直接 `dlopen("libart.so")` ，符号解析走 `/proc/self/maps` 取 libart 映射基址，再 mmap ELF 文件解析 `SHT_SYMTAB/SHT_DYNSYM` 完成，不依赖系统的导出符号表。

### 1.4 Native Hook 与 syscall Hook 注册

按目标检测面的严格程度，native 层提供两类注册面：

**Native inline hook**

-   对 libc / linker 或目标 so 的导出符号做 inline hook：保存原函数 prologue，写入跳转指令指向 trampoline，trampoline 执行完原指令后再跳回原函数；
-   针对延迟加载的目标库，先 hook linker 的 `__loader_dlopen` / `__loader_android_dlopen_ext` ，等目标 `.so` 加载返回后再解析其导出表并注册后续 hook；
-   适合 `access` 、 `fopen` 、属性读取等具体函数级拦截，但会改动可执行段，对内存完整性检测严格的目标需要慎用。

**seccomp(SIGSYS) syscall hook**

-   在目标进程内安装 seccomp-BPF 过滤器，对需要观测/改写的 syscall 返回 `SECCOMP_RET_TRAP` ；
-   `SIGSYS` handler 从 `ucontext` 中取 syscall 号和寄存器参数（arm64 上路径参数、flags、返回寄存器 `x0` ），按路径前缀/连接目标做匹配；不命中时原样透传原 syscall，减少对目标行为的干扰；
-   常见的注册点包括 `openat` 、 `faccessat` 、 `newfstatat` 、 `fstat` 、 `readlinkat` 、 `statfs` 、 `read` ，以及 `statx` / `faccessat2` 等新编号 syscall，避免检测方换 syscall 绕过；
-   seccomp 是内核态过滤，目标用内联 `svc #0` 直接发起 syscall 也会被拦截，这是它相对 PLT/GOT hook 的优势；
-   时序侧信道要特别处理：如果检测方用两个等价 syscall 各跑上万次比较耗时，只拦其中一个会让耗时差异放大。需要对同类探针做等价拦截/同等开销的透传，避免暴露过滤器的存在。

### 1.5 模块入口注册与多进程分发

模块侧不直接把“业务逻辑”写进框架，而是注册一个入口回调，由框架在不同进程模型中调用：

-   **early 入口**：注入发生在 `Application` 创建前，此时 `Context` 通常为 null。模块只注册不依赖 Context 的 hook（如 early 拦截 `dlopen` 、属性/文件读取）；需要 `cacheDir` 、 `ContentResolver` 的逻辑通过后台线程轮询 `ActivityThread.currentApplication()` ，等 Application 就绪后补注册；
-   **普通入口**：拿到 Context 后统一安装 Java/Native hook，并在模块内部用注册表登记目标类、目标方法、hook/backup 方法以及失败重试状态，避免重复挂载；
-   **隐藏注册痕迹**：
    -   模块自身 `.so` 不长期落盘或加载后立即删除临时文件，减少文件路径扫描命中；
    -   必要时从 `/proc/self/maps` 与 linker `soinfo` 链表中隐藏模块映射/加载记录；
    -   属性区、Settings、 `getprop` 子进程与 libc 属性读取统一到同一份安全值，保证多源交叉校验一致；
    -   对内存完整性检测敏感的目标优先使用 seccomp/数据区覆盖，而不是修改 libc 文本段。

框架按“进程作用域匹配 → 模块加载 → 入口回调”的顺序工作，具体每个检测 App 的对抗策略都在模块的 hook 注册表里实现；这样新增目标时只需要增加一份目标和对应的 hook 列表，不需要改动注入框架本身。

下面进入各检测 App 的实战分析。

## 2\. 自定义 Hook 框架能力

经过多款企业级检测 App 的实战验证，自定义 Hook / 注入框架具备完整的 Hook 能力与隐藏能力。

### 2.1 Hook 能力

-   **全进程模型覆盖**：支持普通主进程、`:xxx` 子进程、 `isolatedProcess` 隔离服务、AppZygote 以及 zygote 级注入与作用域分发；
-   **Java 层 inline hook**：支持任意 Java 方法 hook，保留原方法备份；结合 AOT `verify` 编译解决内联导致的 hook 失效问题；
-   **Native 层 inline hook**：支持 libc、动态链接器以及任意 native 符号级定点 hook，可在目标 native 库加载完成瞬间自动挂载后续 hook；
-   **Syscall 级 hook**：支持系统调用层面的路径隐藏、文件重定向、连接过滤，以及针对时序侧信道探针的一致性处理；
-   **多源状态伪装**：系统属性、Settings、 `getprop` 子进程、libc 与属性内存区同时输出一致的安全值，避免多源交叉校验出现漂移；
-   **混淆 native 分析能力**：支持 ELF 符号表 / JNI 注册表解析、dex 资源与字段追踪、加密字符串批量恢复，可快速定位目标内部的关键检测函数与结果字段。

### 2.2 隐藏能力

-   **进程作用域隐藏**：支持 AppZygote、隔离服务等特殊进程模型下的无感知注入，fork 出的子进程自动继承 hook；
-   **内存映射隐藏**：可隐藏模块自身在 `/proc/self/maps` 中的映射行及匿名可执行页痕迹；
-   **加载器痕迹隐藏**：支持隐藏模块 `.so` 的加载器记录，规避基于 `dl_iterate_phdr` / linker soinfo 的注入扫描；
-   **无痕 Hook 策略**：根据目标检测面选择最小侵入方案——对内存完整性检测严格的目标不修改任何可执行代码段，改用系统调用级 hook 与数据源伪装；
-   **多源一致性隐藏**：属性区、Settings、 `getprop` 、libc 等所有读取路径统一为安全值，避免交叉源不一致暴露；
-   **可见标记**：支持在目标主界面叠加统一注入标记，用于直观确认 Hook 已生效（仅用于验证演示）。

下面先按检测模型归类，再展开 Duck Detector 和 Momo 两个重点案例。

## 3\. 把检测 App 归类，而不是逐个硬啃

做完四款之后回看，它们的检测点虽然五花八门，但基本可以归为四类：

1.  **多源一致性检测**：同一个状态从 Java、 `getprop` 子进程、libc、 `/dev/__properties__` 内存区分别读取，互相交叉验证。
2.  **运行时完整性检测**：扫 `/proc/self/maps` 、linker soinfo、匿名可执行映射、系统库文本与磁盘一致性、GOT/PLT 等，找注入/hook 痕迹。
3.  **时序侧信道检测**：用两个系统调用各跑上万次比较耗时，识别 seccomp/PLT hook 带来的额外开销。
4.  **隔离进程检测**：把检测逻辑放进 `isolatedProcess` 、AppZygote 等特殊进程，绕过常规主进程 hook 的作用域。

理解这四类之后，对抗的目标就很清晰： **让所有数据源给出一致的安全值；尽量不留下可观测痕迹；必要时处理特殊进程时机。**

* * *

## 4\. Duck Detector：多源一致性 + 时序 + 内存完整性

### 4.1 检测方式

Duck 的难点在于它会把同一个问题问很多遍：

-   **System Properties 多源交叉**：
    -   Java 反射 `android.os.SystemProperties.get`
    -   `new ProcessBuilder("getprop")` 子进程
    -   native libc `__system_property_get` / `__system_property_read_callback`
    -   直接 `open + mmap` `/dev/__properties__/u:object_r:<ctx>:s0` ，按 Android 15 的 `prop_info` 布局解析：  
        `serial(4，高字节=value长度) + value[92] + name[32] = 128`  
        任意两源不一致就会报 `Diverged` / `Mismatch` 。
-   **ADB Runtime**：Settings.Global 的 `adb_enabled` / `development_settings_enabled` 、 `/dev/socket/adbd` 、 `USB_STATE` 粘性广播 extras、JDWP 抽象 socket、USB sysfs。
-   **Memory**：匿名可执行映射、系统库文本与 backing 文件不一致、trampoline 跳转、GOT/PLT 解析、pagemap 等，直接针对 Dobby 及 Java inline hook。
-   **Native Root 时序探针**： `faccessat` 和 `fchownat` 各测 10000 次耗时并排序比较；如果只拦截其中一个，会立刻暴露 seccomp hook。
-   **AOT 内联**：如果目标 App 被 speed 编译，Java 方法可能被内联，Java 层 inline hook 会静默失效，所以测试前需要 `cmd package compile -m verify -f <pkg>` 。
-   **属性区完整性**：扫描全部 345 个属性区 context，检查 `prop_info` 布局与区间完整性，异常会归入「自定义 ROM / resetprop 式修改」信号。

### 4.2 我们怎么绕过

**Java 层**：

-   `DevModeHook` ：改写 Settings.Global/Secure 的 adb/开发者模式键、 `SystemProperties` 、USB 功能集合、 `USB_STATE` 广播；
-   `VpnHook` ：隐藏 VPN/代理相关链路；
-   `AdbCommandSpoof` ：包装 `getprop` 子进程 stdout。这里有个坑：无参 `getprop` 输出是 `[key]: [value]` ，不是 `key=value` ，过滤器必须按真实格式解析。

**属性内存区**：

-   对所有相关属性区（ `system_prop` 、 `usb_control_prop` 、 `adbd_prop` 、 `build_prop` 等）按属性名做安全值覆盖；
-   对本进程已映射的属性区用 `MAP_FIXED` 覆盖为打补丁的私有匿名副本，让 bionic 的 `__system_property_get` 天然读到安全值；
-   对后续 open 属性区文件的路径，通过 seccomp `openat` 重定向到打补丁副本。

**Native 层不能用 Dobby**：

Duck 的 Memory 卡片对 inline hook 非常敏感：只要 Dobby 改了 libc 文本或产生匿名可执行 trampoline，就会变红。因此 Duck 路径改用 **seccomp(SIGSYS TRAP) 精简 hook**：

-   路径前缀隐藏： `/dev/socket/adbd` 、USB sysfs 等返回 `ENOENT` ；
-   `connect` 过滤 jdwp/adbd；
-   关键点是 **`fchownat` 等量透传**：Duck 用 `faccessat` 与 `fchownat` 做耗时对比，只拦 `faccessat` 会让 10000/10000 次都越过阈值；把 `fchownat` 也做同等拦截后，时序异常降到 31/10000，低于判定阈值。

另外，Java inline hook 使用 `.text` 段内的静态 trampoline（file-backed），不在运行时申请匿名可执行页，避免被 Memory 检测抓到。

### 4.3 一次属性区告警的定位过程

验证过程中 Duck 曾出现一条「自定义 ROM」警告：

```python
Found hole in prop area: u:object_r:system_prop:s0 (1 hole(s)) ranges @0x2d0+20
```

排查方式不是猜，而是做 A/B：保持 root/内核状态不变，仅把 Duck 从注入配置中移除，报告回到 `Custom ROM: CLEAR` ，说明问题出在模块侧。

进一步对属性区补丁做离线仿真： `sys.usb.config` 的 name 扫描匹配到了 `persist.sys.usb.config` 字符串内部的子串，把错误位置当成 `prop_info` 的 name 字段，误清零了中间 92 字节，破坏了属性区布局。修复方式为增加 `prop_info` name 边界判断（name 紧跟 `value[92]` ，前一字节必须为 NUL），重新验证后 Duck 告警消失，最终 **0 危险**。

### 4.4 SELinux 规则检测与处理

企业级检测除了看属性与注入痕迹，也会检查 SELinux 是否被“动过”：

-   **Java API**： `SELinux.isSELinuxEnforced()` 、 `SELinux.checkSELinuxAccess()` 、 `SELinux.getFileContext()` ；
-   **内核 / 安全文件系统**： `/sys/fs/selinux/enforce` 、 `/sys/fs/selinux/status` 、 `/proc/self/attr/current` ；
-   **策略层**：是否处于 permissive、是否出现 neverallow 规则被修改、策略审计是否被重写；
-   **进程侧**：专用 app_zygote carrier 的 preload 检查等。

我们的处理原则：

1.  **保持 Enforcing**：不靠切换到 permissive 换取注入空间，也不修改 neverallow 规则或关闭策略审计；
2.  **包作用域对抗**：只在目标 App 进程作用域内做 Java/Native Hook 与数据伪装，减少系统级可见改动；
3.  **查询接口一致性**：对 Java SELinux 查询接口做观测与值约束，避免与内核 enforce 状态、文件读取结果冲突；
4.  **Native 方案不依赖放宽策略**：seccomp 路径隐藏、属性区影子覆盖等都在 SELinux Enforcing 下工作，不需要额外改 policy；
5.  **提权后恢复现场**：临时提权阶段结束后、启动目标 App 前恢复 SELinux 强制状态，避免残留 permissive 或策略改动被检测到。

实测中 Duck 的 SELinux 卡片为 Enforcing，未报策略篡改；仅剩一条 “app_zygote carrier startup failure” 的环境类警告，属于检测方载体启动失败的提示，不是策略异常。

### 4.5 SELinux 踩坑与解决思路

实战中 SELinux 不只是“看一眼是否 enforcing”，很多注入/隐藏方案本身就会先撞上 SELinux 限制：

1.  **提权后残留 permissive / 策略修改**
    
    -   坑：临时提权阶段如果切换到 permissive 或放宽 neverallow，检测方会直接判“SELinux 规则异常”，比 root 本身更显眼。
    -   思路：提权完成后立即恢复 Enforcing；对抗逻辑收敛到目标 App 进程作用域，不做全局 policy 改动。
2.  **zygote domain 不允许 mount 覆盖路径**
    
    -   坑：曾尝试在隔离进程 pre-org 阶段用 mount namespace 覆盖 `/dev/socket/adbd` 、USB sysfs 等路径，但 zygote 域没有对应 `mounton` 权限，被 SELinux 拒绝。
    -   思路：不改全局挂载点，改为在目标进程内做路径级隐藏（access hook / seccomp syscall 重定向 / 属性区内存影子）。
3.  **zygote / AppZygote 域的 binder 限制**
    
    -   坑：在 AppZygote 中通过 ContentProvider 刷新配置时会触发 binder 调用，zygote 域未在 allowlist 中，直接触发 ART Fatal：  
        `JNI FatalError called: (zygote) Not allowlisted: /dev/binderfs/binder`
    -   思路：zygote 域避免任何 binder/IPC 操作，配置与模块加载路径改为非 IPC 方式，把需要 Context / binder 的逻辑推迟到普通 App 进程作用域执行。
4.  **isolated_app / FUSE 路径与属性访问受限**
    
    -   坑： `isolatedProcess` 访问 `/sdcard` 会被 FUSE/MLS 拒绝，部分系统属性在 isolated 域读取也返回 `Access denied finding property ...`，如果对抗方案依赖这些路径就会静默失效。
    -   思路：不依赖被拒路径；把需要的状态在目标进程内构造（内存覆盖/影子映射），属性伪装只覆盖目标实际判定的数据源，避免误以为“所有源都改到了”。
5.  **多 API 一致性冲突**
    
    -   坑：只改 Java 层 `SELinux.isSELinuxEnforced()` 或只改文件内容，容易和 `/sys/fs/selinux/enforce` 、 `/proc/self/attr/current` 等来源产生矛盾。
    -   思路：以内核真实状态为基准，所有查询接口统一对齐 Enforcing；对无法统一修改的来源不做“半吊子伪装”，转而消除触发检测的真实原因。
6.  **检测方专用 SELinux carrier**
    
    -   坑：Duck 会启动专用 app_zygote carrier 做 SELinux preload 检查；如果该载体被影响/无法启动，会显示 `app_zygote carrier startup failure` 警告。
    -   思路：先区分“载体启动失败”和“策略被篡改”，避免误判；尽量缩小注入作用域，必要时不对系统/非目标进程做额外改动，保证检测载体能正常完成本机基线检查。

## 5\. Momo：AppZygote、隔离服务与 native 检测引擎

Momo 是四款里最复杂的一个，完整走一遍几乎覆盖了 Android 进程注入的主要坑。

### 5.1 检测架构

-   Manifest 里有两个隔离服务：
    -   `MahoService` ： `isolatedProcess=true` + `useAppZygote=true`
    -   `MahoService2` ： `isolatedProcess=true`
-   真正的检测逻辑在混淆过的 `libmahoshojo.so` ，Java 侧通过 native `check([B)V` / `get(I)I` / `get2(I)String` 和 Binder 服务汇总结果。
-   实际观测到：
    -   **“已开启调试模式”** 来自 `libmahoshojo.so` 直接调用 `access("/dev/socket/adbd")` ；
    -   **“发现代码注入”** 对应 check id 25，它会解析 `/proc/self/maps` ，并通过 linker 内部符号 `solist` 、 `soinfo::get_soname` 遍历已加载的 `.so` ；
    -   如果隔离服务在检测过程中被 kill，主界面会显示“环境损坏 / 服务无响应”。

### 5.2 第一个坑：检测根本不在主进程

一开始把所有 Java/native hook 都装在主进程，结果“调试模式”依然存在。排查后发现：Momo 的检查跑在 AppZygote（ `io.github.vvb2060.mahoshojo_zygote` ）fork 出来的子进程里，配置里没有匹配到 `_zygote` 进程，等于完全没注入。

同时还有第二个坑：如果在 zygote/AppZygote 里走 ContentProvider 刷新配置，会触发 binder 调用，而 zygote 域访问 binder 会触发 ART 的 allowlist Fatal：

```python
JNI FatalError called: (zygote) Not allowlisted: /dev/binderfs/binder
```

解决办法（框架侧保持通用，不含业务逻辑）：

1.  框架支持将 `<pkg>_zygote` 映射到宿主 App 的进程作用域，使 AppZygote 及其 fork 出的隔离服务继承 hook；
2.  在 zygote 域避免触发额外的 IPC / 配置刷新，保证 AppZygote 正常启动；
3.  模块入口按目标进程类型分发，不把业务逻辑写进框架。

这样模块就能在 AppZygote 的 preload 之前装好，fork 出来的 `MahoService` 直接继承全部 hook。

### 5.3 调试模式与代码注入的对抗

**调试模式**：

-   在 Momo 进程内用 Dobby hook libc `access` ，对 `/dev/socket/adbd` 返回 `ENOENT` ；
-   仅对 Momo 启用，避免影响 Duck 的 Memory 检测。

**代码注入**：

即使隐藏了模块路径，Momo 仍会从 maps 里的匿名可执行页和 linker soinfo 里看到注入物。最终组合了四层：

1.  `fopen("/proc/self/maps")` 过滤：移除模块 APK/ `librender_jni.so` / `libdetprobe_native.so` 相关行和匿名可执行映射行；
2.  从 linker soinfo 链表中摘除模块的两个 `.so` （遍历 `solist` ，找到上一节点的 `next` 指针并改写，注意 mprotect 还原页权限），绕过 `dl_iterate_phdr` /soinfo 扫描；
3.  hook linker 的 `__loader_dlopen` / `__loader_android_dlopen_ext` ，在 `libmahoshojo.so` 加载完成后 Dobby hook 它的 JNI `get(I)I` ，把 check id 25 的返回值改写为 0；
4.  属性区影子/重定向继续负责其他 adb 相关属性。

这里第 3 点是“结果级改写”，属于最后手段；前三点是在消除注入痕迹本身。实际调试时是通过资源表 + dex 混淆字段追踪定位到 `Fi.s` 对应“发现代码注入”，再反推出 `App.get(25)` / 服务端 `Log.get(25)` ；同时对 `libmahoshojo.so` 中 139 个 XOR 解密函数做指令级仿真，恢复出 `/proc/self/maps` 、 `solist` 、 `/memfd:jit-cache` 等关键检测字符串，最终做的定点处理。

### 5.4 early 注入的兼容问题

Momo 需要 early 注入，才能保证在 `libmahoshojo.so` 加载前装好 dlopen 拦截。但 early 时 `Context` 还是 null，导致 Duck 的 native hook 拿不到 cacheDir，seccomp 和 openat 重定向装不上，Duck 会回退。

处理方式：

-   Momo 专用 hook 不依赖 Context，early 直接装；
-   非 Momo 进程在 early 注入时启动延迟任务，轮询 `ActivityThread.currentApplication()` ，等 Application 就绪后补装完整 native hooks（seccomp + openat 重定向）；
-   主界面可见标记同理：early 注入时轮询 Application，再注册 `ActivityLifecycleCallbacks` ，否则标记会丢失。

* * *

## 6\. 春秋 Native Check 与 Hunter

这两款相对简单：

-   **春秋 Native Check**：核心是检测 USB 调试/开发者模式，同时存在 native 侧 root/hook 检查。我们只对目标进程安装 Java 层 `DevModeHook` ， **故意不引入 native/seccomp/Dobby**，避免增加额外检测面。最终仅剩设备本身的第三方 ROM/自编译内核提示。
-   **Hunter**：当前测试机基线下没有实际检测项，主要需求是可见注入标记。它的主界面运行在 `:hunter_main_process` 子进程，标记逻辑需要按该进程单独判断，不能简单把所有带 `:` 的进程都排除。

* * *

## 7\. 关于这套能力

这次用到的自定义 hook 框架、检测点分析方法和运行时取证工具链，已经在多款复杂目标上跑通，适用于：

-   Android 环境检测 / 反调试 / 反注入对抗评估；
-   Java inline hook、native inline hook、seccomp syscall hook 与多进程作用域注入；
-   混淆 dex / native 库的逆向分析、字符串解密仿真与调用链定位；
-   加固与检测类 App 的安全性测试、兼容性验证与回归对比。

如有相关技术交流或定制化合作需求，欢迎联系。
