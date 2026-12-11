---
title: 某海外风控 SDK 拆解分析：基于 runidbg 与 Gemini Neon High (Ultra x20) 的 AI 协同 + 4 秒全量 Trace 实战
source: https://ivory.cafe/posts/libcas-runidbg-ai-trace-reversing
source_host: ivory.cafe
clip_date: 2026-12-11T10:33:54+08:00
trace_id: 2ed79ff3-047c-4057-a8e6-a3c35565e377
content_hash: cc2b03a9819191dfa65523baf6edd2580b07cd839220a6f15e384b022135f298
status: synced
tags:
  - Android逆向
  - 模拟执行
series: null
feed_source: Ivory Notes·Android逆向/内核Hook
ai_summary: 面对 1.77 MB 的商业级混淆风控 SO，runidbg 能在 4 秒内采集 90 万条 ARM64 指令的全量离线 Trace，再借助 AI Agent 协同作业，拆出全部 21 个探针和 87 项信号。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43375244-d011-812c-b4f7-ded968555409
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 面对 1.77 MB 的商业级混淆风控 SO，runidbg 能在 4 秒内采集 90 万条 ARM64 指令的全量离线 Trace，再借助 AI Agent 协同作业，拆出全部 21 个探针和 87 项信号。
> 
> - **样本与工作量：** `libcas.so`（arm64，stripped）只导出 `JNI_OnLoad`@+0xe1f58，运行期动态注册 20 个 native；`JNI_OnLoad` 经 `+0xcc7e4` 缓存 80 个类全局引用，主编排器 `cas/g0.h()` 装填 87 个信号对象（G1 28 + G2 30 + G3 29）。
> - **采集性能：** release 版 CLI 4 秒完成 15 个 DEX（13.7 万类）解析 + 21 阶段 `full` 录制，共 902,669 条指令、250,797 条访存/HLE 事件，零崩溃、零缺失 HLE，`crypto-scan` 误报为 0。
> - **关键探针：** `_m()` 返回 `(线程数<<16)|8bit`，8 个标志位对应 gmain、gdbus、gum-、pool-frida、frida、linjector、JDWP；`_e()` 输出 6-bit Root 位图（su、magisk、ro.debuggable、rw 挂载、test-keys、`popen("which su")`）；`_t()` 靠全 SO 仅 4 对 `ISB + MRS CNTVCT_EL0` 包裹 `fopen` 构造跨探针耗时侧信道，绕过所有 libc 时钟 Hook。
> - **混淆器 Bug：** `p12__c` 的 4 元素指针数组 `0x401b0838` 中 `"libc.so"`、`"linker64"` 未解密，导致 `strcmp` 恒失败，这两槽位在真机同样恒输出 `00000000`。
> - **方法论与覆盖：** 单变量 VFS 注入 1 秒实测反推每 bit 语义；`decompile --fold-rodata` 把 97/139/727 条 MBA 折叠为 `4u`、`0xcbf29ce484222325ULL`、`0x201u` 并 bit-exact 验真；`.text` 唯一覆盖 56.7%，108 个 PLT 导入中无任何 socket/网络函数，不存在隐藏模块。

[← 返回文章列表](https://ivory.cafe/)

> 🌐 **English Edition**: [Read this write-up in English →](https://ivory.cafe/posts/dissecting-android-antifraud-sdk-runidbg-trace-en)

> **摘要**：面对动辄数十万指令、充斥 MBA 算术膨胀、运行期 `lrand48()` 不透明谓词与数百个一次性字符串解密函数的商业风控 SO，传统“IDA 静态硬啃 + 真机 Frida 逐点 Hook”的效率往往捉襟见肘。本文以某海外应用 Android 客户端中的风控 SDK 核心库 **`libcas.so`** （arm64-v8a，1.77 MB，stripped）为实战靶标，演示如何将纯 Rust Android ARM64 仿真与离线 Trace 引擎 **`runidbg`** 与 **AI Agent（Gemini Neon High，Ultra x20）** 深度协同：先在 **4 秒内完成全部 21 个阶段、902,669 条 ARM64 指令与 250,797 条访存事件的无截断全量采集**，再由 AI 驱动离线字符串扫描、函数识别、动态切片反编译、Trace × DEX × ELF 三源联动与单变量 VFS 差分探测，系统性拆解全部采集属性与核心风控探针（ `ISB + MRS CNTVCT_EL0` 跨探针硬件计时侧信道、反 Frida/JDWP 线程位图、6-bit Root 探针、7 字段 GPU/EGL 指纹、ELF Build-ID 指纹、87 项信号字典及混淆器自身 Bug），并总结可复用的 AI 辅助逆向方法论与仿真器关键工程设计。

**工具地址**： [https://github.com/tiwe0/runidbg](https://github.com/tiwe0/runidbg) （纯 Rust Android ARM64 仿真器、离线 `.rtrace` 逆向分析引擎与真机 Trace 工具链）

**声明**：本文仅探讨二进制逆向分析方法论、离线 Trace 分析技术与 Android 仿真器工程实现，不涉及任何风控绕过、协议伪造或自动化攻击代码。

* * *

## 一、样本画像：高强度商业混淆长什么样？

本次分析的目标是某海外 Android APK 中的 `lib/arm64-v8a/libcas.so` ：

-   **基础信息**：1,771,872 字节，AArch64 ELF，stripped，依赖 `libEGL.so` / `libGLESv2.so` / `libm.so` / `libdl.so` / `libc.so` 。
-   **组件归属**：某海外商业风控 SDK 的 Native 端信号采集与编排引擎，对应 Java 层 `cas/g0` 与 `<sdk_pkg>/NativeSignals` 。
-   **导出结构**：静态符号表仅导出一个 **`JNI_OnLoad` （ `+0xe1f58` ）**，运行期动态注册 20 个 native 方法——1 个核心主编排器（ `cas/g0.h()` ）负责聚合 Java 与 Native 信号，其余 19 个位于 `NativeSignals` 作为底层叶子探针。

静态反编译视角下，该样本具备典型的商业级混淆四件套：

1.  **数百个一次性字符串解密函数**：几乎所有 JNI 类名、方法名、字段签名、系统属性键、文件路径与反调试黑名单都以密文存在 `.rodata` ，运行期通过 **8 字节循环 key + MBA 混淆异或** 逐一解密至 `.bss` （ `0x401b8xxx ~ 0x401bcxxx` ）。
2.  **运行期 `lrand48()` 不透明谓词**：代码高频调用 `+0x1ac070` （ `lrand48@PLT` ），将其返回值送入 `orr / add / mvn / and` 等恒等算术链对抗静态常量折叠。
3.  **重度 MBA（Mixed Boolean-Arithmetic）膨胀**：常量计算、数组索引、哈希初始化均做了深度算术展开（例如 `NativeSignals._n()` 用 102 条 MBA 指令仅返回一个固定常量 `4` ）。
4.  **PLT 与 GOT 间接调用混用**：部分 libc 调用绕过 `.plt` ，直接查 GOT 后 `blr x8` 间接跳转（如 `p08__h` 、 `p11__z` 、 `p19__m` ）。

面对这类样本，与其和静态反编译器的伪代码死磕，不如直接用离线 Trace 把 **运行期解密出的明文、真实控制流、寄存器/内存数据流** 全部固化下来，再用自动化分析命令做降维打击。

### libcas.so 整体执行架构流程图

![libcas.so 整体执行架构流程图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c08f3c00d9e95f2d.svg)

* * *

## 二、4 秒全量采集：从 APK 到 21 段离线.rtrace

整体工作流分为 4 步：

![高混淆 ARM64 SO 离线 Trace 四步逆向工作流](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1ae85b0ce33eebf4.png)

借助 `runidbg` 的 QuickJS 脚本引擎（ `trace_full_v2.js` ），无需手写 `cas/r0.a` 或 `StringBuilder` 业务桩，核心采集逻辑仅需几十行：

```javascript
const emu = Emu.create({
  packageName: "com.example.target",
  searchPaths: ["./lib"],
  device: "pixel8pro",
  realClock: false,
  freezeLayout: true,
});
emu.diag.enable();

// 1. 直接加载 APK，自动解压全部 15 个 DEX（137,370 个类）并提取 <clinit> 静态数组
emu.loadDex("base.apk");

// 2. 仅对业务侧未实现的 Kotlin 辅助方法做通用占位返回
emu.jni.onUnhandled((info) => {
  const sig = info.sig || "";
  if (info.kind === "NewObject") return emu.jni.newObject(info.className);
  const retType = sig.includes(")") ? sig.split(")")[1] : sig;
  if (retType === "Ljava/lang/String;") return emu.jni.newString("1a2b");
  if (retType === "[I") return emu.jni.newIntArray([1, 2, 3, 4]);
  if (retType === "[B") return emu.jni.newByteArray([1, 2, 3, 4]);
  if (retType.startsWith("L") && retType.endsWith(";")) {
    return emu.jni.newObject(retType.slice(1, -1));
  }
  return 0;
});

const mod = emu.load("./lib/libcas.so");

// 3. 录制 JNI_OnLoad（level: "full" 记录指令 + 寄存器增量 + 访存/HLE 扩展事件）
phaseTrace("p00_init_JNI_OnLoad", 600000, () => emu.jniOnLoad(mod));

// 4. 冻结 JNI_OnLoad 后的干净状态快照，循环复位并录制全部 20 个动态注册 native
const snap = emu.snapshot();
for (const n of emu.jni.registeredNatives()) {
  emu.restore(snap);
  if (n.className === "cas/g0" && n.name === "h") {
    const g0Obj = emu.jni.newObject("cas/g0");
    emu.jni.setField(g0Obj, "j", emu.jni.newIntArray([1, 2, 3, 4]), "[I");
    phaseTrace("p01_h", 400000, () => emu.jni.callNativeOn(g0Obj, n.className, n.name, []));
  } else {
    phaseTrace(tag, 400000, () => emu.jni.callNative(n.className, n.name, []));
  }
}
```

在 release 版 `runidbg-cli` 下运行结果如下：

-   **总耗时**： **~4 秒** 完成 147 MB APK 的 15 个 DEX 解析、全部 21 阶段 `full` 级仿真录制与单文件 `.rtrace` 压缩打包；
-   **录制质量**：共 **902,669 条指令**、 **250,797 条内存/HLE 扩展事件**， **0 崩溃、0 丢帧、0 截断**；
-   **环境完整度**： `EnvDiag.missingHle = {}` （零缺失 HLE 符号）， `StringBuilder` 与 `cas/r0.a` 的 `onUnhandled` 计数均为 **0**；
-   **算法扫描噪声**：对全部 21 份 `.rtrace` 执行 `runidbg-cli crypto-scan` ， **误报全部为 0**。

* * *

## 三、宏观分诊：2 秒摸清全部 21 阶段全景

面对 21 份 Trace，切忌上来就逐条翻汇编。先用批处理脚本并行调用 `runidbg-cli funcs` 与 `runidbg-cli strings` （自动过滤 `lrand48@PLT` 混淆噪声），2 秒即可拉出整颗 SO 的功能地图：

| 阶段  | Native 签名 | 指令数 | 实测返回值 | 关键外部调用（PLT / JNI） | 实测业务语义 |
| --- | --- | --- | --- | --- | --- |
| `p00` | `JNI_OnLoad` | 427,236 | `0x10006` | `FindClass` / `NewGlobalRef` / `GetMethodID` / `RegisterNatives` | 解密反射表、全局缓存 80+ 类句柄、动态注册 20 个 native |
| `p01` | `cas/g0.h()String` | 73,064 | 正常返回 | `NewObjectV`, `Call*MethodV`, `GetStaticObjectField(cas/r0.a)`, `StringBuilder` | **SDK 主编排器** （87 项信号采集与多层封装） |
| `p02` | `NativeSignals._e()I` | 127,607 | `0x0` （全 6 位可测） | `fopen` ×29, `__system_property_get` ×3, `getenv` ×2, `popen` ×1 | **6-bit Root 环境综合探测** |
| `p03` | `_i()J` | 826 | `0xcbf29ce484222325` | `dl_iterate_phdr`, `getenv` ×2, `getpid` | **`_Unwind_Backtrace` 调用栈 FNV-1a 64 指纹** |
| `p04` | `_w()String` | 4,799 | `""` | `fopen`, `syscall` | 读取 `/proc/sys/kernel/random/boot_id` |
| `p05` | `_y()String` | 953 | `"user"` | `__system_property_get`, `NewStringUTF` | 读取 `ro.build.type` |
| `p06` | `_x()String` | 16,125 | `"0:0"` （可配 `setAuxv` ） | `getauxval` ×2, `vsnprintf` ×2 | 采集 CPU 硬件能力掩码 `AT_HWCAP:AT_HWCAP2` |
| `p07` | `_u()String` | 158,120 | `"411fd470"` | `fopen` ×11, `fscanf`, `vsnprintf` | 枚举全核采集并去重拼接 `MIDR_EL1` |
| `p08` | `_h()I` | 1,565 | `0x1` | GOT 间接 `blr` (`__system_property_get`, `strcmp`) | 校验 `ro.boot.verifiedbootstate == "green"` |
| `p09` | `_t()I` | 975 | `0x0` （串行 `23000→625` ） | `pthread_once` / `emutls` (`0x401b81a0`) | **`ISB + MRS CNTVCT_EL0` 跨探针耗时侧信道（反插桩/反仿真）** |
| `p10` | `_q()String` | 26,759 | `",,zuma,Android,ARM,Mali-G715,..."` | `__system_property_get` ×3, `egl*` ×8, `glGetString` ×3 | **7 字段 GPU / EGL / SoC 组合指纹** |
| `p11` | `_z()String` | 861 | `null` | GOT 间接 `blr` (`__system_property_get`) | 单独读取 `ro.hardware.egl` |
| `p12` | `_c()String` | 29,631 | 33 字符 hex | `dl_iterate_phdr`, `strcmp` ×4, `strrchr` | **`0` + 4 个系统库 ELF `NT_GNU_BUILD_ID` 指纹** |
| `p13` | `_r()J` | 6,231 | `0x0` | `fopen` | 读取 `cpu%d/cpufreq/cpuinfo_max_freq` 最大主频 |
| `p14` | `_f(Method)I` | 233 | `0x0` | `JNIEnv::FromReflectedMethod` | 校验 SDK 自身 2 方法的 `ArtMethod*` （反 Xposed/LSPosed） |
| `p15` | `_o()I` | 2,973 | `0x201` | `getifaddrs`, `freeifaddrs`, `strcmp` ×2 | 跳过 `lo` 检测 `wlan0` 输出组合位图（ `0x200 \| 0x01` ） |
| `p16` | `_n()I` | 102 | `0x4` | *(纯 102 条 MBA)* | 返回固定架构/版本常量 `4` |
| `p17` | `_d()I` | 1,640 | `0x0` | `__system_property_get` | 读取 `ro.product.first_api_level` |
| `p18` | `_j()I` | 9,140 | `0x2` | `fopen`, `strncmp` ×11, `sscanf` | 解析 `/proc/self/status` 中的 `Seccomp:` |
| `p19` | `_m()I` | 12,450 | `0x10000` | GOT 间接 `blr` (`opendir` / `readdir`), `fopen` | **`(thread_count << 16) \| 8-bit 反 Frida/JDWP 线程掩码`** |
| `p20` | `_s()String` | 1,379 | `""` | `__system_property_get`, `NewStringUTF` | 读取 `ro.vendor.build.security_patch` |

其中 `p00_init_JNI_OnLoad` 的 42.7 万条指令结构非常规整：除了数百个一次性 8B-key 字符串解密函数外，调用最多的业务辅助函数是 **`libcas.so+0xcc7e4` （调用 80 次，每次固定 40 条指令）**，依次执行 `FindClass` → `NewGlobalRef` → `DeleteLocalRef` ，将 80 个核心 Java 类的全局引用缓存至 `.bss` 供后续各 native 直接复用。

* * *

## 四、libcas.so 全量采集属性与探测特征清单（最全整理）

把 `p00_init_JNI_OnLoad` 缓存的全部 JNI 字段/方法表，与 20 个 native 阶段运行期解密出的动态字符串汇总起来，就能得到 `libcas.so` 采集的 **完整设备属性与风控特征全景表** （按采集维度分为 5 大类）：

### 1\. Android 系统属性（\__system_property_get，共 10 项）

| 属性名 | 所属探针 | 用途 / 判定逻辑 |
| --- | --- | --- |
| `ro.debuggable` | `p02__e` | Root 位图 Bit 2：等于 `"1"` 置位 `0x04` |
| `ro.secure` | `p02__e` | Root 位图 Bit 2：等于 `"0"` 置位 `0x04` |
| `ro.build.tags` | `p02__e` | Root 位图 Bit 4：包含 `"test-keys"` 置位 `0x10` |
| `ro.build.type` | `p05__y` | 直接返回系统构建类型（如 `"user"` / `"userdebug"` ） |
| `ro.boot.verifiedbootstate` | `p08__h` | 校验 Verified Boot 状态是否为 `"green"` （命中返回 `1` ） |
| `ro.hardware.egl` | `p10__q` 、 `p11__z` | GPU 组合指纹第 1 槽位； `p11__z` 单独读取返回 |
| `ro.gfx.driver.1` | `p10__q` | GPU 组合指纹第 2 槽位（图形驱动包名） |
| `ro.board.platform` | `p10__q` | GPU 组合指纹第 3 槽位（SoC 平台代号，如 Pixel 8 Pro 为 `"zuma"` ） |
| `ro.product.first_api_level` | `p17__d` | 设备出厂 Android API Level（整型） |
| `ro.vendor.build.security_patch` | `p20__s` | 厂商安全补丁日期字符串 |

### 2\. /proc 与 /sys 内核文件节点（共 8 组）

| 文件路径 | 所属探针 | 读取字段 / 提取内容 |
| --- | --- | --- |
| `/proc/mounts` | `p02__e` | 检查 7 个系统挂载点（ `/system` 、 `/system/bin` 、 `/system/sbin` 、 `/system/xbin` 、 `/vendor/bin` 、 `/sbin` 、 `/etc` ）是否为 `rw` 挂载（Bit 3 = `0x08` ） |
| `/proc/sys/kernel/random/boot_id` | `p04__w` | 内核每次启动生成的唯一 UUID（ `boot_id` ） |
| `/sys/devices/system/cpu/possible` | `p07__u` | 按 `"%d-%d"` 解析 CPU 核心范围（如 `0-7` ） |
| `/sys/devices/system/cpu/cpu%d/regs/identification/midr_el1` | `p07__u` | 逐核读取 ARM64 `MIDR_EL1` 寄存器（去重拼接，如 `"411fd470"` ） |
| `/proc/cpuinfo` | `p07__u` | `midr_el1` 不可读时的回退方案：解析 `CPU implementer` 、 `CPU variant` 、 `CPU part` 、 `CPU revision` 四项拼装 32 位 MIDR |
| `/sys/devices/system/cpu/cpu%d/cpufreq/cpuinfo_max_freq` | `p13__r` | 读取 CPU 最大主频（ `jlong` ） |
| `/proc/self/status` | `p18__j` | 逐行匹配 `"Seccomp:"` 并以 `sscanf` 解析整型（如 `2` = `SECCOMP_MODE_FILTER` ） |
| `/proc/self/task` & `/proc/self/task/%s/comm` | `p19__m` | 枚举进程所有线程总数 + 逐线程读取 `comm` 匹配反 Frida/JDWP 黑名单 |

### 3\. Root 文件路径、Shell 管道与反 Frida/调试黑名单

| 类别  | 所属探针 | 完整探测清单 |
| --- | --- | --- |
| **Root 二进制扫描** （Bit 0 / Bit 1） | `p02__e` | 扫描 **`su`** 与 **`magisk`**，覆盖 `$PATH` 环境变量及 14 个硬编码目录： `/data/local/` 、 `/data/local/bin/` 、 `/data/local/xbin/` 、 `/sbin/` 、 `/su/bin/` 、 `/system/bin/` 、 `/system/bin/.ext/` 、 `/system/bin/failsafe/` 、 `/system/sd/xbin/` 、 `/system/usr/we-need-root/` 、 `/system/xbin/` 、 `/cache/` 、 `/data/` 、 `/dev/` |
| **Shell 命令管道** （Bit 5） | `p02__e` | `popen("which su", "r")` （输出非空置位 `0x20` ） |
| **反 Frida / JDWP 线程名** （低 8 位） | `p19__m` | 9 个特征串： `gmain` (`0x01`)、 `gdbus` (`0x02`)、 `gum-js-loop` (`0x04`)、 `gum-` 前缀 (`0x08`)、 `pool-frida` / `pool-spawn` (`0x10`)、 `frida` (`0x20`)、 `linjector` (`0x40`)、 `JDWP` (`0x80`) |

### 4\. 硬件、图形（EGL/GLES）、网络与 ELF 底层探针

| 类别  | 所属探针 | 调用接口 / 采集属性 |
| --- | --- | --- |
| **CPU 硬件能力** | `p06__x` | `getauxval(AT_HWCAP=16)` 、 `getauxval(AT_HWCAP2=26)` ，格式化为 `"%x:%x"` |
| **GPU / EGL / GLES** | `p10__q` | `eglQueryString(dpy, EGL_VENDOR=0x3053)` 、 `glGetString(GL_VENDOR=0x1F00)` 、 `glGetString(GL_RENDERER=0x1F01)` 、 `glGetString(GL_VERSION=0x1F02)` |
| **系统库 ELF Build-ID** | `p12__c` | `dl_iterate_phdr` 遍历 `PT_NOTE` → `NT_GNU_BUILD_ID` （目标库： `libart.so` 、 `libc.so` \*、 `libdl.so` 、 `linker64` \*，取前 4 字节 hex 拼为 33 字符指纹） |
| **硬件计时侧信道** | `p04` / `p13` / `p18` / `p19` → `p09__t` | 全 SO 共 4 对 `ISB + MRS CNTVCT_EL0` 硬件指令包裹 `fopen` ，写入共享 `emutls (0x401b81a0)` ，由 `_t()` 汇总检测插桩/仿真延迟 |
| **原生调用栈指纹** | `p03__i` | `_Unwind_Backtrace` + `dl_iterate_phdr` + `SYS_process_vm_readv (0x10e)` （另查 `getenv("LIBUNWIND_PRINT_APIS")` ）计算 FNV-1a 64-bit 哈希 |
| **网络接口状态** | `p15__o` | `getifaddrs` / `freeifaddrs` 枚举网卡，跳过 `"lo"` 并匹配 `"wlan0"` ，返回组合位图 `0x201` （ `0x200 \| 0x01` ） |
| **ART 方法属性** | `p14__f` | `JNIEnv::FromReflectedMethod` 校验 SDK 入口主类自身 2 个核心方法的 `ArtMethod*` 指针合法性与标志位（反 Xposed/LSPosed） |

### 5\. Native 通过 JNI 主动拉取的 Java / Android Framework 属性（p01_h）

在 `cas/g0.h()` 中，Native 代码除了汇总上述底层探针，还直接通过 JNI 反射拉取了以下 Android Framework 字段与系统服务属性：

| 维度  | 具体类 / 字段 / 方法 / 键名 |
| --- | --- |
| **设备构建与运行时** | `android.os.Build.PRODUCT` 、 `android.os.Build$VERSION.RELEASE` 、 `System.getProperty("java.vm.version")` 、 `Locale.getDefault()` 、 `Process.myPid()` 、 `System.currentTimeMillis()` 、 `SystemClock.elapsedRealtime()` 、 `SystemClock.uptimeMillis()` |
| **屏幕、配置与内存** | `DisplayMetrics.density` 、 `Resources.getConfiguration().orientation` 、 `ActivityManager.getMemoryInfo() → availMem` 、 `Settings.System.getInt(resolver, "screen_brightness", -1)` |
| **宿主 App 信息** | `Context.getPackageName()` 、 `PackageManager.getApplicationInfo()` + `getApplicationLabel()` 、 `PackageManager.getPackageInfo() → versionName` |
| **蜂窝网络与音频** | `TelephonyManager` （ `getSystemService("phone")` ）： `getNetworkOperatorName()` 、 `getPhoneType()` 、 `getNetworkCountryIso()` 、 `isNetworkRoaming()` ； `AudioManager` （ `getSystemService("audio")` ）： `getMode()` ； `Location.getTime()` |
| **电池状态（8 项 Extra）** | `Intent.getIntExtra` / `getStringExtra` ： `level` 、 `scale` 、 `status` 、 `plugged` 、 `temperature` 、 `voltage` 、 `technology` 、 `health` |
| **USB 状态（6 项 Boolean Extra）** | 粘性广播 `android.hardware.usb.action.USB_STATE` ： `connected` 、 `configured` 、 `host_connected` 、 `unlocked` 、 `data_unlocked` 、 **`adb`** （外加电池 `plugged` ） |
| **GMS 服务检测（反射）** | `Class.forName("com.google.android.gms.common.GoogleApiAvailability")` → `getInstance()` → `isGooglePlayServicesAvailable(Context)` |

* * *

## 五、核心风控探针深度拆解

拿到全景图后，针对最核心的几个探针做定点深挖。

### 1\. p19\__m（NativeSignals.\_m()I）：反 Frida / 反调试线程扫描器

对 `p19__m.rtrace` 运行离线字符串扫描：

```bash
runidbg-cli strings traces/p19__m.rtrace --base 0x40000000 --elf lib/libcas.so@0x40000000
```

直接抓出全部运行期解密到 `.bss` （ `0x401b88a4..0x401b8934` ）的扫描路径与 **9 个线程名黑名单特征**：

```bash
#248    addr=0x401b88a4  "/proc/self/task"
#1787   addr=0x401b88c0  "/proc/self/task/%s/comm"
#7219   addr=0x401b88e0  "gmain"
#7680   addr=0x401b88e8  "gdbus"
#8241   addr=0x401b88f0  "gum-js-loop"
#8945   addr=0x401b8900  "gum-"
#9388   addr=0x401b8908  "pool-frida"
#10093  addr=0x401b8914  "pool-spawn"
#10707  addr=0x401b8920  "frida"
#11262  addr=0x401b8928  "linjector"
#11925  addr=0x401b8934  "JDWP"
```

在默认干净环境下， `_m()` 返回 `0x10000` （ `65536` ）。与其在 12,450 条 MBA 指令里人工抠位运算，不如直接用单变量 VFS 注入做黑盒差分探测——逐一通过 `emu.vfs.writeFile("/proc/self/task/9999/comm", name + "\n")` 注入测试线程名：

```javascript
const names = ["clean", "gmain", "gdbus", "gum-js-loop", "gum-test", "pool-frida", "pool-spawn", "frida", "linjector", "JDWP"];
for (const nm of names) {
  const emu = Emu.create({ packageName: "com.example.target", searchPaths: ["./lib"], device: "pixel8pro", realClock: false });
  const mod = emu.load("./lib/libcas.so");
  emu.jniOnLoad(mod);
  if (nm !== "clean") emu.vfs.writeFile("/proc/self/task/9999/comm", nm + "\n");
  const ret = emu.jni.callNative("<sdk_pkg>/NativeSignals", "_m", []);
  console.log(nm, "0x" + (ret >>> 0).toString(16));
}
```

1 秒钟直接测出精确的 32 位返回值编码：

```c
ret = (thread_count << 16) | flags_8bit;
```

-   **高 16 位（ `ret >>> 16` ）**： `/proc/self/task` 枚举到的进程总线程数（默认仅主线程为 `1` ，即 `0x10000` ；注入 1 条线程后变为 `2` ，即 `0x200xx` ）。
-   **低 8 位（ `ret & 0xFF` ）**：9 个可疑线程名特征映射到 8 个标志位：

| Bit | 掩码  | 解密特征串（`.bss` ） | 针对目标 | 单项注入实测值 |
| --- | --- | --- | --- | --- |
| Bit 0 | `0x01` | `"gmain"` (`0x401b88e0`) | Frida GLib 主事件循环线程 | `0x20001` |
| Bit 1 | `0x02` | `"gdbus"` (`0x401b88e8`) | Frida GDBus 通信线程 | `0x20002` |
| Bit 2 | `0x04` | `"gum-js-loop"` (`0x401b88f0`) | Frida GumJS 引擎线程 | `0x20004` |
| Bit 3 | `0x08` | `"gum-"` (`0x401b8900`) | Gum 前缀通配（如 `gum-test` ） | `0x20008` |
| Bit 4 | `0x10` | `"pool-frida"` / `"pool-spawn"` | Frida 线程池 / spawner（共享 bit 4） | `0x20010` |
| Bit 5 | `0x20` | `"frida"` (`0x401b8920`) | Frida 通用命名线程 | `0x20020` |
| Bit 6 | `0x40` | `"linjector"` (`0x401b8928`) | Frida Linux 注入器线程 | `0x20040` |
| Bit 7 | `0x80` | `"JDWP"` (`0x401b8934`) | Java 调试器（JDWP）线程 | `0x20080` |

### 2\. p02\__e（NativeSignals.\_e()I）：6-Bit 综合 Root 探测位图

`p02__e` 共执行 **127,607 条指令**，按顺序执行 6 组独立探测并将命中结果按位或组合为 6-bit 整型位图（干净环境返回 `0x0` ）。同样通过单变量注入逐项验证，全部 6 位完全闭合：

| Bit | 掩码  | 探测函数偏移 | 探测逻辑与特征清单 | 单项注入实测值 |
| --- | --- | --- | --- | --- |
| Bit 0 | `0x01` | `+0x52fa4` | 在 14 个硬编码目录 + `$PATH` 中 `fopen(..., "r")` 检测 **`su`** | `0x1` |
| Bit 1 | `0x02` | `+0x52fa4` | 在同样 14 个硬编码目录 + `$PATH` 中 `fopen(..., "r")` 检测 **`magisk`** | `0x2` |
| Bit 2 | `0x04` | `+0x38ffc` | `__system_property_get` 检查 **`ro.debuggable == "1"`** 或 **`ro.secure == "0"`** | `0x4` |
| Bit 3 | `0x08` | `+0x54f64` | 解析 **`/proc/mounts`**，检查 7 个系统挂载点（ `/system` 、 `/system/bin` 、 `/system/sbin` 、 `/system/xbin` 、 `/vendor/bin` 、 `/sbin` 、 `/etc` ）是否以 **`rw`** 挂载 | `0x8` |
| Bit 4 | `0x10` | `+0x4ee4c` | 检查 **`ro.build.tags`** 是否包含 **`"test-keys"`** | `0x10` |
| Bit 5 | `0x20` | `+0x4896c` | 调用 **`popen("which su", "r")`** 并检测返回非空输出（通过 `emu.vfs.setPopenOutput("which su", "/system/xbin/su\n")` 触发） | `0x20` |

> 附 14 个硬编码探测目录（ `su` 与 `magisk` 各扫描一遍，共 28 次 `fopen` ，外加 `/proc/mounts` 共 29 次 `fopen` ）： `/data/local/` 、 `/data/local/bin/` 、 `/data/local/xbin/` 、 `/sbin/` 、 `/su/bin/` 、 `/system/bin/` 、 `/system/bin/.ext/` 、 `/system/bin/failsafe/` 、 `/system/sd/xbin/` 、 `/system/usr/we-need-root/` 、 `/system/xbin/` 、 `/cache/` 、 `/data/` 、 `/dev/` 。

### 3\. p12\__c（NativeSignals.\_c()String）：33 字符 ELF NT_GNU_BUILD_ID 指纹与混淆器翻车彩蛋

`p12__c` 单载 `libcas.so` 时输出 33 个 `'0'` ，实际格式是 **`"0" + 4 × 8 hex chars` （33 字符）的系统共享库 ELF Build-ID 指纹**：

1.  调用 **`dl_iterate_phdr(cb=+0x2c308)`** 遍历进程已加载的所有 `.so` ，对路径 `strrchr(dlpi_name, '/')` 取文件名，与 `.data.rel.ro` 中的 4 元素静态指针数组 **`0x401b0838`** 逐一 `strcmp` ：
    -   `[0]` `0x4000b74c` → **`"libart.so"`** （明文）
    -   `[1]` `0x4000c968` → **`"libc.so"` 的加密密文！**
    -   `[2]` `0x4000ba39` → **`"libdl.so"`** （明文）
    -   `[3]` `0x4000c9c0` → **`"linker64"` 的加密密文！**
2.  命中目标库后，遍历 `dlpi_phdr[0..dlpi_phnum]` ，定位 **`PT_NOTE` （ `p_type == 4` ）** 中的 **`NT_GNU_BUILD_ID` （ `n_type == 3` ，name `"GNU\0"` ）**，转成小写十六进制存入 `std::map` 。
3.  先写入固定前导字符 **`'0'`**，再按 `0x401b0838` 顺序拼接 4 个库 Build-ID 的 **前 4 字节（8 位 hex，缺失补 `"00000000"` ）**。

在 `runidbg` 中加载两份带 `NT_GNU_BUILD_ID` （开头 `91 29 1e c2 ...`）的测试 `libart.so` 和 `libdl.so` 后，零手动 Hook 直接输出 **`"091291ec20000000091291ec200000000"`**，与上述协议严丝合缝。

**一个有趣的彩蛋（混淆器自身 Bug）**： `libcas.so` 的字符串混淆器加密了 `.rodata` 中的 `"libc.so"` 与 `"linker64"` ，并在直接引用点插入了解密至 `.bss` 的代码，但 **遗漏了静态指针数组 `0x401b0838`**。结果导致 `dl_iterate_phdr` 回调拿加密乱码去和真实库名做 `strcmp` ， `libc.so` 与 `linker64` 这两个槽位在真机上同样恒输出 `"00000000"` 。

### 4\. p09\__t（NativeSignals.\_t()I）：绕过所有时钟 Hook 的 ISB + MRS CNTVCT_EL0 跨探针耗时侧信道（隐藏大招）

这是整个 SO 里最隐蔽、设计最巧妙的反插桩 / 反仿真检测点。单独调用 `_t()` 时，它只读取一个空 `emutls` 向量并返回 `0` ，极易被当成普通缓存占位。

但在真实业务执行序列（ `p01_h` Group 3）中，它和前面 4 个文件探针构成了 **跨函数共享 `thread_local` 硬件计时侧信道**：

1.  全 `libcas.so` 恰好存在 **4 对 `ISB + MRS CNTVCT_EL0` 指令**，直接读取 ARM64 硬件虚拟计数器包裹 `fopen()` ，完全不经过 `clock_gettime` / `gettimeofday` 等 libc 或 syscall（常规时钟 Hook 全部失效）：
    
    ```css
    ; 以 p04__w (fopen("/proc/sys/kernel/random/boot_id")) 为例：
    #001523 [+0x774e4]: isb                             ; 指令同步屏障，防乱序执行
    #001524 [+0x774e8]: mrs x20, cntvct_el0             ; 读硬件计数器 t0
    #001529 [+0x774fc]: bl  fopen@plt                   ; 执行文件探测
    #001535 [+0x77504]: isb
    #001536 [+0x77508]: mrs x8,  cntvct_el0             ; 读硬件计数器 t1
    #001537..#001540:   MBA(t1 - t0)                    ; 算出 tick 差值写入 emutls (0x401b81a0)
    ```
    
    全部 4 处硬件埋点精确分布：
    -   `+0x63a14 / +0x63a30` → **`p13__r`** （ `G3 ID=13` ， `fopen(cpuinfo_max_freq)` ）
    -   `+0x6aba0 / +0x6abc0` → **`p18__j`** （ `G3 ID=5` ， `fopen("/proc/self/status")` ）
    -   `+0x774e8 / +0x77508` → **`p04__w`** （ `G3 ID=26` ， `fopen("/proc/sys/kernel/random/boot_id")` ）
    -   `+0x7b95c / +0x7b978` → **`p19__m`** （ `G3 ID=20` ， `fopen("/proc/self/task/%s/comm")` ）
2.  **串行实测验证**：不回滚快照，在同一线程按顺序调用 `_w → _r → _j → _m` 并穿插调用 `_t()` ，返回值立即从静态 `0` 变为实时动态统计值：
    
    ```
    初始 _t() -> 0  |  _w() 后 -> 23000  |  _r() 后 -> 812  |  _j() 后 -> 625  |  _m() 后 -> 625
    ```
    
    在 `p01_h` Group 3 中， `_j` → `_r` → `_m` → `_w` 依次跑完后，紧接着 **`G3 ID=27`** 调用 `_t()` 读取该线程累计的 `CNTVCT_EL0` 耗时样本（再经 `RangesKt.coerceIn` 限幅上报），专门抓 **Frida `fopen` Hook、Seccomp 拦截、单步调试或指令级仿真带来的执行延迟**。

### 5\. p10\__q、p03\__i、p14\__f、p15\__o、去 MBA 实测与 p01_h 87 项信号字典

-   **`p10__q` （26,759 指令，7 字段 GPU / EGL / SoC 指纹）**： 读取 3 个系统属性后，完整走完无头 EGL 上下文创建流程（ `eglGetDisplay` → `eglInitialize` → `eglQueryString(EGL_VENDOR)` → `eglBindAPI` → `eglChooseConfig` → `eglCreatePbufferSurface` → `eglCreateContext` → `eglMakeCurrent` → `glGetString` ×3），按固定顺序拼装 7 段逗号分隔字符串： `ro.hardware.egl, ro.gfx.driver.1, ro.board.platform, EGL_VENDOR, GL_VENDOR, GL_RENDERER, GL_VERSION` 在 Pixel 8 Pro 设备画像下实测输出： `",,zuma,Android,ARM,Mali-G715,OpenGL ES 3.2 v1.r47p0-01eac0"` 。
    
-   **`p14__f` （ `G3 ID=19` ，反 Xposed / LSPosed `ArtMethod` 检测）**： 结合 DEX 反查 `cas/f1` ，Java 层通过 `getDeclaredMethod(...)` 反射取出 SDK 入口主类自身 2 个核心方法（含 `(Application, Configuration)` ）传给 `_f(Method)` ；Native 侧调用 `FromReflectedMethod` 取回 `jmethodID` （ART 下即 `ArtMethod*` ），做地址合法性校验（ `+0x83570` / `+0x83710` ）后检查特定标志位（ `and x11, x11, #0x1` 、 `and x12, x12, #0x4` ），排查 SDK 入口方法是否被 ART Hook 框架篡改。
    
-   **`p15__o` （ `G3 ID=7` ，2,973 指令， `lo` / `wlan0` 组合网卡位图）**： 解密 `"lo"` （ `0x401b8804` ）与 `"wlan0"` （ `0x401b8808` ），调用 `getifaddrs` 跳过回环口并匹配 `"wlan0"` ，在 `#2538` 处将 `w28=0x200` 与 `w8=0x1` 按位或拼出返回位图 `0x201` 。
    
-   **`runidbg-cli decompile` 一键折叠 MBA 算术膨胀实测**： 针对 `libcas.so` 大量 MBA 混淆函数，直接对输出寄存器执行动态切片反编译（ `--reg x0 --fold-rodata` ），引擎自动完成语义化简与逐位真值校验（ `verify=PASS (bit-exact)` ）：
    
    -   **`p16__n`**：97 条 MBA 切片指令 → 一键折叠为 `return 4u;`
    -   **`p03__i`**：139 条 MBA 切片指令（ `_Unwind_Backtrace` 0 栈帧）→ 一键折叠为精确 64 位 FNV-1a 偏移基 `return 0xcbf29ce484222325ULL;`
    -   **`p15__o`**：727 条 MBA 切片指令 → 一键折叠为 `return 0x201u;`
-   **`p01_h` （ `cas/g0.h()` ，73,064 指令）87 项信号 Group / ID 精确映射**： `cas/g0.h()` 按 3 组共装填 **87 个 `cas/t0` 信号对象** （G1 28 项 + G2 30 项 + G3 29 项），核心 Java/Android 与全部 `NativeSignals` 探针的槽位字典如下：
    

| 组别  | Signal ID | `cas/s0` 类型 | 信号来源 / 对应 Native 探针 |
| --- | --- | --- | --- |
| **G1** | `0..10` | `e/f/h/i/g` | 设备基础信息： `Locale.getDefault()` (`ID=2`)、 `DisplayMetrics.density` (`ID=7`) 等 |
| **G1** | `13..14` | `f` | `TelephonyManager.getNetworkOperatorName()` (`ID=13`)、 `getPhoneType()` (`ID=14`) |
| **G1** | `15, 17` | `f` | `PackageManager.getApplicationLabel()` (`ID=15`)、 `PackageInfo.versionName` (`ID=17`) |
| **G1** | `18..19` | `g/e` | 电池基础： `level` / `scale` (`ID=18`)、 `status` / `plugged` (`ID=19`) |
| **G1** | `23, 28` | `f/i` | 传感器/交互聚合（ `cas/s1` + `cas/l0` + `cas/h0` ×10， `ID=23` ）、 `Location.getTime()` (`ID=28`) |
| **G2** | `3..4` | `f/e` | `ActivityManager$MemoryInfo.availMem` (`ID=3`)、 `Configuration.orientation` (`ID=4`) |
| **G2** | `5..8, 10` | `g/f` | 电池详项： `temperature` / `voltage` / `technology` / `health` ； `Settings.System("screen_brightness")` (`ID=10`) |
| **G2** | `20, 26` | `e/g` | `AudioManager.getMode()` (`ID=20`)、 `GoogleApiAvailability.isGooglePlayServicesAvailable()` (`ID=26`) |
| **G2** | `27, 30` | `f/g` | `NativeSignals.i()` → **`_z()` (`ro.hardware.egl`)**； `NativeSignals.f()` → **`_h()` (Verified Boot)** |
| **G3** | `2` | `g` | `android.os.Process.myPid()` |
| **G3** | `3, 4, 5, 7` | `f/g` | **`_x()` (`AT_HWCAP`)** / **`_q()` (7 字段 GPU)** / **`_j()` (`Seccomp`)** / **`_o()` (`lo` / `wlan0`)** |
| **G3** | `10, 12` | `c/f` | `TelephonyManager.isNetworkRoaming()` (`ID=10`)、 `Configuration.encode$sdk()` (`ID=12`) |
| **G3** | `13, 19, 20, 22, 24` | `g/f` | **`_r()` (CPU 主频)** / **`_f(Method)` ×2 (SDK 方法 ART 检测)** / **`_m()` (反 Frida 线程)** / **`_c()` (ELF Build-ID)** / **`_u()` (`MIDR_EL1`)** |
| **G3** | `26, 27` | `f/g` | **`_w()` (`boot_id`)** 紧接 **`_t()` (`CNTVCT_EL0` 跨探针耗时侧信道)** |
| **G3** | `30` | `g` | `USB_STATE` 广播 6 项（ `connected` / `configured` / `host_connected` / `unlocked` / `data_unlocked` / `adb` ）+ `plugged` |

* * *

## 六、逆向彩蛋与.text 全量覆盖率审计

在 21 个主阶段之外，把整颗 1.77 MB 的 `libcas.so` 再做了一轮静态导入、`.init_array` 与指令覆盖率审计，还顺手挖出 4 个非常有意思的工程彩蛋：

1.  **`.init_array` 里的“双份解密”小尴尬（51,301 条指令）**： `dlopen` 阶段在 `JNI_OnLoad` 之前会先执行 5 个 `.init_array` 构造函数（ `+0x1aba0c` 、 `+0x1abedc` 、 `+0x33344` 、 `+0x3f0e4` 、 `+0x6e654` ）。跟踪这 5.1 万条指令发现，其中 3 个业务构造函数把 `p02__e` 使用的 14 个 Root 目录表和 7 个 `/proc/mounts` 路径 **一模一样解密构造了两遍** （分别落盘到 `0x401b8348..0x401b84bc` 与 `0x401b8640..0x401b8794` ）——典型的 C++ 头文件里写了 `static const std::vector<std::string>` ，被两个 `.cpp` 编译单元各自 include 了一份，结果连混淆器都跟着傻傻加解密了两遍。
2.  **`.rodata` 泄露了自编译 macOS LLVM 混淆工具链路径**： 静态链接的 `libunwind` 断言字符串里保留了编译机本机路径：
    
    ```
    /Users/macmobile/gitrepos/android/llvm-project/libunwind/src/DwarfParser.hpp
    ```
    
    标准 Google NDK 构建路径为 `/buildbot/src/android/ndk-release-...`，这里直接坐实了该 SDK 团队是在一台用户名 `macmobile` 的 Mac 上从 `llvm-project` 源码自编译了定制 Clang/LLVM 混淆工具链（ `lrand48` 不透明谓词 + MBA + 8B-XOR Pass 均源自这套定制 Pass）。
3.  **`dladdr@plt` 唯一业务调用点（ `+0x1d790` ）闭环 `p03__i` 真机逻辑**： 审计全部 108 个 `.plt` 导入符号，发现未被裸调触发的 `dladdr@plt` （ `+0x1ac080` ）在整个 SO 里除 `libunwind` （ `+0x1a788c` ）外只有唯一业务调用点 **`+0x1d790`**，正好位于 `p03__i` 的 `_Unwind_Backtrace` 回调链内——实锤真机下它会逐帧调用 `dladdr(ip, &info)` 提取栈帧所属 `.so` 信息做 FNV-1a 64 哈希，专门识别混入调用栈的 Frida Gadget / LSPosed / 匿名可执行内存。
4.  **`.text` 56.7% 覆盖率实锤“没有第 21 个隐藏功能”**： 将 21 份 Trace 去重合并统计，共覆盖 **232,260 条唯一 ARM64 指令（929 KB / 1.64 MB = 56.7%**，其中 `0x0d0000..0x0e0000` 达到 **100.0%** 覆盖）。剩余 ~43% 主要是静态链接的 `libc++` / `libunwind` 冷路径（ `0x190000..0x1ac000` ）、上述 `.init_array` 以及 Root/Frida/Build-ID/ `ArtMethod` 命中后分支；108 个 PLT 导入中 **零 socket/connect/HTTP 网络收发函数**，也不存在隐藏虚拟机或未注册功能模块。
5.  **仿真采集的“检测状态”客观评估**：
    -   **本地主动反制**： **零触发**。全部 21 阶段 0 崩溃完整跑通，且 `p02__e` （Root 位图 = `0x0` ）、 `p08__h` （Verified Boot = `1` ）、 `p18__j` （Seccomp = `2` ）、 `p19__m` 低 8 位（反 Frida/JDWP = `0x00` ）均处于干净态；
    -   **被动上报信号与真机画像差异**：由于该风控组件属于被动信号上报型 SDK，默认裸仿真下仍有若干指标与真机存在客观差异（例如 `p03__i` 裸调无 ART 栈帧返回初始种子 `0xcbf29ce484222325` 、 `p19__m` 高 16 位线程总数仅为 `1` 、 `p09__t` 串行耗时受指令翻译影响、以及默认未配置真实系统库/属性的 `p12__c` / `p06__x` / `p04__w` / `p13__r` 等）。从离线逆向分析角度这些完全不影响逻辑还原，但也能直观看出商业风控是如何通过“多维交叉画像”而非单一开关来识别异常环境的。

* * *

## 七、开箱即跑背后的 5 个关键仿真器工程设计

要让这类高强度商业 SO 在纯离线仿真环境下做到“零崩溃、零缺失 HLE、4 秒全量跑通”，底层仿真器往往需要解决几个非常具体的工程问题（均已落地在 `runidbg` 中）：

1.  **APK 直载与 DEX `<clinit>` 静态数组提取（ `src/loader/dex.rs` ）** Java 编译器只把基本类型和 `String` 编译期常量放入 DEX 的 `static_values_off` ；像 `cas/r0.a` 这样的 `static final char[]` 是在 `<clinit>()V` 字节码中用 `new-array + fill-array-data + sput-object` 初始化的。 `runidbg` 在解析 APK 内全部 `classes*.dex` 时，会对每个 `<clinit>()V` 的入口无分支基本块执行轻量静态模拟（支持一维/多维数组、 `fill-array-data` 、 `aput-*` 、 `String.toCharArray()` / `getBytes()` 及 `sget-object` 别名追踪），并且严守保守原则：一旦遇到动态下标/未知值或校验失败，立即将该数组及其别名标记失效，绝不导出半成品全零数组。
    
2.  **引用计数 `LocalRef` 账本与内置 `StringBuilder` （ `src/jni/types.rs` 、 `handler.rs` ）** 真实 C++ JNI 代码普遍使用 `ScopedLocalRef` RAII 封装——每次调用 `StringBuilder.append()` 返回 `this` 后，临时返回值的析构都会触发一次 `DeleteLocalRef(ret)` 。如果对象表把 `local_refs` 简单做成 `HashSet<u64>` 而不做引用计数，第一次 `append` 返回值析构就会直接销毁 `StringBuilder` 本体！ `runidbg` 将 `local_refs` 升级为引用计数 `HashMap<u64, usize>` + 每帧局部引用账本（ `local_frames` ），凡返回已有句柄的链式方法与 `NewLocalRef` 均执行 `retain_local` ，彻底消除了 RAII 悬空问题。同时统一了 `GetStatic*Field` 的分发优先级： `setStaticField > 专属 Hook > DEX static_values > 内置 Build 表 > onUnhandled` ，避免通用兜底误遮蔽真实常量。
    
3.  **完善的 ELF Linker 与 `dl_iterate_phdr` （ `src/loader/elf.rs` 、 `linker.rs` 、 `trampoline.rs` ）** 加载每个 ELF 时按 `PT_PHDR` → 覆盖 `e_phoff` 的 `PT_LOAD` → `base + e_phoff` 优先级精确计算 `phdr_addr` 与 `phnum` 并回填 `dl_phdr_info` ，使 `p12__c` 等遍历 `PT_NOTE` / `NT_GNU_BUILD_ID` 的原生代码开箱即用；同时在 `DynamicLinker` 中加入 `DT_NEEDED` 递归环路保护与两阶段重定位错误回滚。
    
4.  **逼真的 Android VFS 与轻量 GPU/管道 HLE（ `src/os/vfs.rs` 、 `device.rs` 、 `trampoline.rs` ）** VFS 默认补齐 `/proc/self/status` （含 `Seccomp: 2` ）、 `/proc/self/task` 与 `/proc/self/task/<tid>/comm` 动态合成，并支持 `popen` / `pclose` 可编程输出（ `emu.vfs.setPopenOutput` ）、可覆写 `getauxval` （ `emu.vfs.setAuxv` ）及关联 `DeviceProfile` 的轻量 `libEGL` / `libGLESv2` 桩。配合 `TrampolineSnapshot` + `VfsFdSnapshot` 完整快照恢复，批量 `emu.restore(snap)` 时 Guest 堆上的 HLE 缓存指针与虚拟 FD 状态完全同步复位，不会产生悬空指针。
    
5.  **低误报的离线算法扫描（ `src/tracer/reader.rs` ）** 对软件 AES S-Box / Inv-S-Box 采用“Pass 1 候选基址收集 → Pass 2 全 256B 零错配 + 只读性 + 非 ASCII 分布校验”，对 RC4 256B 状态写增加滑窗覆盖密度与非 ASCII 字节值多样性校验，有效过滤商业 SO 中遍地都是的 8B-XOR 字符串解密循环，在 `libcas.so` 全量 21 段 Trace 上实现了 0 误报。
    

* * *

## 八、AI Agent + 离线 Trace 协同逆向方法论

本次对 1.77 MB 高混淆 `libcas.so` 从全量录制、21 阶段分诊、全部风控探针拆解（含 `CNTVCT_EL0` 跨探针耗时侧信道与混淆器 Bug），到 87 项信号字典提取与仿真器缺陷闭环，全程采用了 **AI Agent（Gemini Neon High，Ultra x20）+ 离线 Trace 工具链协同作业**。实战中总结出 5 条非常落地的经验——核心在于 **绝不把原始海量反编译代码直接丢给大模型猜，而是让确定性工具产出的“执行态事实”成为 AI 的眼睛和手**：

### 1\. 宏观先行：用确定性脚本把百万指令压缩进上下文

高混淆 SO 的静态伪代码动辄上万行，直接贴给 LLM 既爆上下文又极易诱发幻觉。正确姿势是先用轻量分诊脚本批量调用 `runidbg-cli funcs` / `strings` / `crypto-scan` ，把 21 份 90 万指令 Trace 压缩成一张 21 行的高信噪比 Markdown 总表（指令规模、外部 PLT/JNI 调用面、运行期解密字符串）。AI 基于总表秒级完成优先级排序，精准切入高价值目标（ `p01_h` 、 `p02__e` 、 `p12__c` 、 `p19__m` ），避免在无意义的 MBA 噪声里空耗 token。

### 2\. 事实优先与反证闭环：消灭逆向中的“AI 幻觉”

逆向最怕“听起来很有道理的猜测”。在协同流程中，对 AI 提出的每一个推断都强制要求 **工具级证据闭环**：

-   遇到算术膨胀或疑似常量/哈希，直接用 `runidbg-cli decompile --fold-rodata` 跑符号化简与 **`verify=PASS (bit-exact)`** 逐位验真（如 `p03__i` 139 条 MBA 还原出精确 FNV-1a 种子 `0xcbf29ce484222325ULL` 、 `p16__n` 97 条 MBA 折叠为 `4u` ）；
-   遇到加密字符串或指针表异常，直接用 `runidbg-cli mem --at <seq>` 导出对应时刻的真实内存字节，或者用 `objdump` 交叉核对静态表项（正是靠这一步发现了 `0x401b0838` 的混淆器 Bug）。

### 3\. 三源联动：离线 Trace × DEX 元数据 × 静态 ELF

很多隐蔽逻辑在单一视角下永远拼不完整：

-   `p01_h` 里读取的 `.bss` 全局句柄是在 `p00_init_JNI_OnLoad` 中缓存的 → AI 用 `search` 跨 Trace 反查写回序号即可秒定位；
-   `p14__f` 传入的 `Method` 与 `p01_h` 的 87 个 `cas/t0` 包装类定义在 DEX 里 → 联动解析 APK 内的 `classes*.dex` ，瞬间打通 Java 反射与 Native 探针的 1:1 映射；
-   `p09__t` 单跑返回 `0` ，但联动全局 `objdump` 搜索 `mrs.*cntvct_el0` + 串行调用实验，一举定位分布在 4 个不同探针里的硬件计时埋点。

### 4\. 单变量差分探测：用 10 行脚本替代几千行 MBA 硬啃

面对 `p02__e` （12.7 万指令）和 `p19__m` （1.2 万指令）这类位图聚合探针，与其让 AI 逐行翻译几千条 MBA 位运算，不如让 AI 根据解密出来的特征字符串清单，自动生成最小 QuickJS 单变量控制实验脚本（逐项调用 `emu.vfs.writeFile` / `setPopenOutput` / `setAuxv` ）， **1 秒钟用实测返回值精确反推出每一 bit 的掩码定义**，既快又 100% 准确。

### 5\. 能力沉淀：把一次实战转化为可复用的 Agent Skill

分析结束不是终点。我们把整套离线 Trace 分诊脚本（ `triage_traces.py` ）、命令组合剧本（宏观分诊 → 跨 Trace 查句柄 → 污点与切片反编译 → 差分联动）沉淀成了独立的 Agent Skill（ `rtrace-analysis` ），并把实战暴露出的仿真器缺口（DEX `<clinit>` 、引用计数 `LocalRef` 、快照一致性等）沉淀为 28 个自动化回归用例。下次面对新的加固/风控 SO 时，AI Agent 无需重新摸索，直接复用标准化方法论开跑，真正实现逆向工程能力的复利积累。

* * *

## 九、结语：AI 时代的逆向工程与定制化工具浪潮

回顾这次对 `libcas.so` 的完整剖析，技术路径其实很清晰： **面对高强度商业混淆 ARM64 SO，把“靠人眼在 IDA 里对抗混淆”转化为“离线全量 Trace + 数据流降维分析 + 单变量动态注入验证”**——

-   **4 秒** 拿到 21 阶段 90 万条完整指令与 25 万条访存事件；
-   **2 秒** 宏观分诊出全部 PLT/JNI/动态解密字符串；
-   用离线切片反编译折叠百行 MBA，用单变量 VFS 注入 1 秒测清 32 位位图每一 bit 的精确语义。

而整个实战过程中，最让人震撼的还是 **AI 在深度逆向分析中展现出的颠覆性杠杆效应**。放在以前，面对一个 1.77 MB、stripped、塞满 MBA 与一次性解密函数的商业风控 SO，光是从 15 个 DEX 里串出 87 项信号字典、跨 4 个孤立探针反推出 `CNTVCT_EL0` 硬件计时侧信道、排查出 `.rodata` 表里隐藏的混淆器 Bug，再到顺手补齐仿真器的 DEX `<clinit>` / `LocalRef` / VFS 缺口，往往需要资深逆向工程师数天甚至数周的枯燥拉锯。而在这次协同里， **当确定性工具把运行期真相喂给 AI Agent 后，AI 成了不知疲倦的“全景分析放大器”**：它能在几分钟内横向关联 Trace、DEX、ELF 三源证据，提出假设、立刻写脚本做单变量反证、发现底层引擎短板时甚至直接切回源码补齐工具本身，把原本碎片化、高心智负荷的逆向探索变成了一条高速收敛的科学实验流水线。

由此也可以很清晰地看到一个正在加速到来的行业趋势： **逆向工程正在从“重型通用 GUI 工具 + 人工点鼠标”全面迈向“AI 原生、高度定制化的垂直工具链”**。

1.  **交互范式从 Human-First 转向 Agent-First**：传统图形界面是为人类肉眼设计的，而 AI 真正擅长操控的是 **结构化、可脚本化、高吞吐的 CLI 与离线数据格式** （如 `.rtrace` 、结构化污点/切片输出、QuickJS 仿真脚本）。谁的工具输出对 Agent 更友好、信噪比更高、验真闭环更短，谁的分析效率就能拉开数量级差距。
2.  **定制化专用工具的造价被 AI 彻底打穿**：过去自研一套 Android ARM64 仿真器、离线反混淆器或真机双后端 Tracer 的研发和维护成本高得惊人，绝大多数团队只能守着现成的通用工具凑合。但在 AI 辅助工程时代，构建并持续迭代“贴合自身业务场景的专用基础设施”（针对特定加固/VM 的定制 lifter、特定风控体系的 VFS 差分沙箱、专属的 Agent Skill 剧本）正变得前所未有的轻快与划算。
3.  **逆向能力的终极壁垒正在转移为“工具 × 方法论”的复利**：单次手撕样本的经验很难规模化，但当你把每一次实战踩过的坑沉淀进自研引擎、回归测试和 Agent Skill 里，下一次面对更复杂的样本时，工具链与 AI 就会站在更高的起点上自动发力。

未来属于既懂底层原理、又善于用 AI 打造专属逆向兵工厂的工程师。 `runidbg` 已开源在 [https://github.com/tiwe0/runidbg](https://github.com/tiwe0/runidbg) ，如果你也在做 Android Native 逆向、离线 Trace 分析、AI 协同逆向或自研仿真器，欢迎提 Issue / PR，也欢迎在评论区一起交流探讨！
