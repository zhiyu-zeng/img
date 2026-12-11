---
title: "Dissecting a Commercial Android Anti-Fraud SDK: 4-Second Full-Trace Reversing of 900K Obfuscated ARM64 Instructions with runidbg & AI Agents"
source: https://ivory.cafe/posts/dissecting-android-antifraud-sdk-runidbg-trace-en
source_host: ivory.cafe
clip_date: 2026-12-11T10:34:49+08:00
trace_id: d1b06b0a-2c10-47d2-8053-1f2698e64294
content_hash: 3b90bceb698370b19fd965eb550b2b8cb26f2255c43ab99fb27ede5de3a00a76
status: synced
tags:
  - Android逆向
  - AI辅助逆向
series: null
feed_source: Ivory Notes·Android逆向/内核Hook
ai_summary: 用 runidbg 与 AI Agent 在 4 秒内离线录制某商业反欺诈 SDK 全部 21 个执行阶段、共 90 万条 ARM64 指令，并逆向还原出全部遥测与反调试逻辑。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43375244-d011-815f-b2c0-f51ffdb67d21
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 用 runidbg 与 AI Agent 在 4 秒内离线录制某商业反欺诈 SDK 全部 21 个执行阶段、共 90 万条 ARM64 指令，并逆向还原出全部遥测与反调试逻辑。
> 
> - **捕获效率：** 解析 APK 内 15 个 DEX，以 `full` 粒度录制 21 个阶段，共 902,669 条指令和 250,797 次内存与 HLE 事件；无截断、无崩溃、无缺失 HLE，crypto-scan 零误报。
> - **混淆结构：** 目标 `libcas.so`（1.77 MB、stripped、仅导出 `JNI_OnLoad`，动态注册 20 个 native）叠加四层保护：8 字节循环 XOR+MBA 字符串解密、`lrand48()` 不透明谓词、MBA 常量膨胀（`_n()` 用 102 条指令只返回 4）、GOT 间接 `blr` 调用。
> - **核心探针：** 6 位 Root 位图（14 个硬编码目录共扫描 28 次 + `popen("which su")`）、返回值为 `(线程数<<16)|8位掩码` 的反 Frida/JDWP 检测、33 字符 ELF Build-ID 指纹、7 字段 GPU/EGL 指纹、4 处 `ISB+MRS CNTVCT_EL0` 跨函数计时侧信道（真机可绕过 clock hook）。
> - **厂商 bug：** LLVM 混淆 pass 加密了 `"libc.so"` / `"linker64"`，却未改写 `.data.rel.ro`（`0x401b0838`）中的间接指针，导致这两个槽位在真机上也恒为 `00000000`。
> - **方法论：** 单变量注入 VFS、popen、auxv，1 秒即可用实证确定每个 bit 的掩码；`decompile --fold-rodata` 一条命令把 139 条 MBA 折叠为 FNV-1a 基值 `0xcbf29ce484222325`，并以 bit-exact 方式校验通过；21 条 trace 合计覆盖 `.text` 的 56.7%，无隐藏网络或 VM 模块。

[← English Write-Ups](https://ivory.cafe/tags/english)

> 🌐 **中文原版**: [阅读本文中文版 →](https://ivory.cafe/posts/libcas-runidbg-ai-trace-reversing)

> **Abstract**: When confronting commercial mobile anti-fraud shared libraries spanning hundreds of thousands of executed instructions—saturated with Mixed Boolean-Arithmetic (MBA) bloat, runtime `lrand48()` opaque predicates, and hundreds of one-shot string decryption stubs—the traditional workflow of "staring at static pseudocode in IDA + playing whack-a-mole with Frida hooks on a physical device" quickly hits a wall. Taking **`libcas.so`** (`arm64-v8a`, 1.77 MB, stripped), the core native library of a commercial mobile anti-fraud SDK embedded in a major overseas Android app, as a real-world target, this post demonstrates how to pair **`runidbg`** (a pure-Rust Android ARM64 emulator and offline trace engine) with an **AI Agent (Gemini Neon High, Ultra x20)**. First, we capture **all 21 execution phases—902,669 ARM64 instructions and 250,797 memory access events—with zero truncation in 4 seconds**. From there, the AI Agent drives offline string scanning, function triage, dynamic slice decompilation, 3-way correlation (`Trace × DEX × ELF`), and single-variable VFS differential probing to systematically reconstruct every collected telemetry signal and anti-tampering probe (`ISB + MRS CNTVCT_EL0` cross-probe hardware timing side-channels, an anti-Frida/JDWP thread bitmap, a 6-bit Root bitmap, a 7-field GPU/EGL fingerprint, an ELF Build-ID fingerprint, an 87-signal dictionary, and a bug inside the vendor's own LLVM obfuscator), concluding with reusable AI-assisted reversing methodology and key emulator engineering lessons.

**Repository**: [https://github.com/tiwe0/runidbg](https://github.com/tiwe0/runidbg) (Pure-Rust Android ARM64 emulator, offline `.rtrace` reverse-engineering engine, and physical-device tracing toolchain)

**Disclaimer**: This article strictly explores binary reverse-engineering methodology, offline trace analysis techniques, and Android emulator engineering. It contains no anti-fraud bypasses, protocol forgery, or automated exploitation code.

* * *

## 1\. Target Profile: What Does Heavy Commercial Obfuscation Look Like?

Our target is `lib/arm64-v8a/libcas.so`, extracted from a major overseas Android app APK:

-   **Binary Basics**: 1,771,872 bytes, AArch64 ELF, stripped, dynamically linked against `libEGL.so`, `libGLESv2.so`, `libm.so`, `libdl.so`, and `libc.so`.
-   **Component Role**: The native signal collection and orchestration engine of a commercial mobile anti-fraud SDK, backing the Java classes `cas/g0` and `<sdk_pkg>/NativeSignals`.
-   **Export Surface**: The static dynamic symbol table exports only a single symbol— **`JNI_OnLoad` (`+0xe1f58`)**—which dynamically registers 20 native methods at runtime: 1 core orchestrator (`cas/g0.h()`) that aggregates Java and Native telemetry, and 19 low-level leaf probes under `NativeSignals`.

Under a static decompiler, the binary exhibits a textbook four-layer commercial obfuscation stack:

1.  **Hundreds of One-Shot String Decryptors**: Virtually every JNI class name, method name, field signature, Android system property key, filesystem path, and anti-debugging blacklist entry resides encrypted in `.rodata` and is decrypted at runtime into `.bss` (`0x401b8xxx ~ 0x401bcxxx`) via **8-byte cyclic XOR keys wrapped in MBA arithmetic**.
2.  **Runtime `lrand48()` Opaque Predicates**: Functions invoke `+0x1ac070` (`lrand48@PLT`) at high frequency, feeding its return value into algebraically invariant `orr / add / mvn / and` chains specifically designed to defeat static constant folding and symbolic simplification.
3.  **Heavy Mixed Boolean-Arithmetic (MBA) Bloat**: Constant synthesis, array indexing, and hash initialization are deeply expanded into MBA expressions (for example, `NativeSignals._n()` executes 102 pure MBA instructions solely to return the hardcoded constant `4`).
4.  **Mixed PLT and GOT-Indirect Calls**: Selected `libc` invocations bypass `.plt` stubs entirely, loading function pointers directly from the GOT and dispatching via `blr x8` (e.g., `p08__h`, `p11__z`, and `p19__m`).

Rather than wrestling with tens of thousands of lines of mangled static pseudocode, it is far more effective to capture an offline execution trace that freezes **every runtime-decrypted plaintext string, ground-truth control-flow edge, and register/memory dataflow dependency**, and then apply deterministic CLI analysis passes to collapse the obfuscation.

### libcas.so End-to-End Execution Architecture

![libcas.so Execution Architecture](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/03b7c9185e61d868.svg)

* * *

## 2\. 4-Second Full-Trace Capture: From Raw APK to 21 Offline.rtrace Files

The end-to-end reversing workflow breaks down into 4 stages:

![4-Step Offline Trace Reversing Workflow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fec98e260a08e047.svg)

Powered by `runidbg` 's embedded QuickJS scripting engine (`trace_full_v2.js`), we do not need to hand-craft custom business stubs for `cas/r0.a` or `java.lang.StringBuilder`. The entire 21-phase capture harness takes just a few dozen lines of JavaScript:

```javascript
const emu = Emu.create({
  packageName: "com.example.target",
  searchPaths: ["./lib"],
  device: "pixel8pro",
  realClock: false,
  freezeLayout: true,
});
emu.diag.enable();

// 1. Load the APK directly: auto-extract all 15 DEX files (137,370 classes) and lift <clinit> static arrays
emu.loadDex("base.apk");

// 2. Generic fallback stub only for unimplemented host-side Kotlin helper methods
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

// 3. Record JNI_OnLoad (level: "full" logs instructions + register deltas + memory/HLE extension events)
phaseTrace("p00_init_JNI_OnLoad", 600000, () => emu.jniOnLoad(mod));

// 4. Snapshot the clean post-JNI_OnLoad state; restore and record each of the 20 registered natives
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

Running this script under a release build of `runidbg-cli` yields:

-   **Wall-Clock Time**: **~4 seconds** total to parse all 15 DEX files inside the 147 MB APK, execute and record all 21 phases at `full` trace granularity, and compress each phase into a standalone `.rtrace` archive.
-   **Capture Fidelity**: **902,669 ARM64 instructions** and **250,797 memory/HLE extension events** recorded with **0 crashes, 0 dropped frames, and 0 truncations**.
-   **Environment Completeness**: `EnvDiag.missingHle = {}` (zero missing HLE symbols), and `onUnhandled` fallback invocations for both `StringBuilder` and `cas/r0.a` are **0**.
-   **Crypto Scanner Noise**: Running `runidbg-cli crypto-scan` across all 21 `.rtrace` files produces **0 false positives**.

* * *

## 3\. Macro Triage: Mapping All 21 Phases in 2 Seconds

When staring at 21 trace files totaling nearly a million instructions, diving straight into raw disassembly is an anti-pattern. Running a batch triage script that invokes `runidbg-cli funcs` and `runidbg-cli strings` in parallel (while automatically stripping `lrand48@PLT` opaque-predicate call noise) produces a complete functional map of the entire `.so` in 2 seconds:

| Phase | Native Signature | Insns | Measured Return | Key External Calls (PLT / JNI) | Verified Operational Semantics |
| --- | --- | --- | --- | --- | --- |
| `p00` | `JNI_OnLoad` | 427,236 | `0x10006` | `FindClass` / `NewGlobalRef` / `GetMethodID` / `RegisterNatives` | Decrypts reflection tables, caches 80+ global class handles, dynamically registers 20 natives |
| `p01` | `cas/g0.h()String` | 73,064 | Valid payload | `NewObjectV`, `Call*MethodV`, `GetStaticObjectField(cas/r0.a)`, `StringBuilder` | **Core SDK Orchestrator** (collects & wraps all 87 telemetry signals) |
| `p02` | `NativeSignals._e()I` | 127,607 | `0x0` (all 6 bits verified) | `fopen` ×29, `__system_property_get` ×3, `getenv` ×2, `popen` ×1 | **6-bit composite Root environment detector** |
| `p03` | `_i()J` | 826 | `0xcbf29ce484222325` | `dl_iterate_phdr`, `getenv` ×2, `getpid` | **`_Unwind_Backtrace` call-stack FNV-1a 64-bit fingerprint** |
| `p04` | `_w()String` | 4,799 | `""` | `fopen`, `syscall` | Reads `/proc/sys/kernel/random/boot_id` |
| `p05` | `_y()String` | 953 | `"user"` | `__system_property_get`, `NewStringUTF` | Reads `ro.build.type` |
| `p06` | `_x()String` | 16,125 | `"0:0"` (configurable via `setAuxv`) | `getauxval` ×2, `vsnprintf` ×2 | Reads CPU hardware capability bitmasks `AT_HWCAP:AT_HWCAP2` |
| `p07` | `_u()String` | 158,120 | `"411fd470"` | `fopen` ×11, `fscanf`, `vsnprintf` | Enumerates all CPU cores, deduplicates & concatenates `MIDR_EL1` |
| `p08` | `_h()I` | 1,565 | `0x1` | GOT-indirect `blr` (`__system_property_get`, `strcmp`) | Checks `ro.boot.verifiedbootstate == "green"` |
| `p09` | `_t()I` | 975 | `0x0` (serial: `23000→625`) | `pthread_once` / `emutls` (`0x401b81a0`) | **`ISB + MRS CNTVCT_EL0` cross-probe timing side-channel (anti-hook / anti-emu)** |
| `p10` | `_q()String` | 26,759 | `",,zuma,Android,ARM,Mali-G715,..."` | `__system_property_get` ×3, `egl*` ×8, `glGetString` ×3 | **7-field composite GPU / EGL / SoC fingerprint** |
| `p11` | `_z()String` | 861 | `null` | GOT-indirect `blr` (`__system_property_get`) | Standalone read of `ro.hardware.egl` |
| `p12` | `_c()String` | 29,631 | 33-char hex | `dl_iterate_phdr`, `strcmp` ×4, `strrchr` | **`"0"` + 4 system-library ELF `NT_GNU_BUILD_ID` fingerprint** |
| `p13` | `_r()J` | 6,231 | `0x0` | `fopen` | Reads peak CPU frequency from `cpu%d/cpufreq/cpuinfo_max_freq` |
| `p14` | `_f(Method)I` | 233 | `0x0` | `JNIEnv::FromReflectedMethod` | Validates `ArtMethod*` pointers/flags of 2 SDK entry methods (anti-Xposed/LSPosed) |
| `p15` | `_o()I` | 2,973 | `0x201` | `getifaddrs`, `freeifaddrs`, `strcmp` ×2 | Skips `lo`, detects `wlan0`, returns composite interface bitmap (`0x200 \| 0x01`) |
| `p16` | `_n()I` | 102 | `0x4` | *(102 pure MBA insns)* | Returns hardcoded architecture/schema version constant `4` |
| `p17` | `_d()I` | 1,640 | `0x0` | `__system_property_get` | Reads `ro.product.first_api_level` |
| `p18` | `_j()I` | 9,140 | `0x2` | `fopen`, `strncmp` ×11, `sscanf` | Parses `Seccomp:` mode from `/proc/self/status` |
| `p19` | `_m()I` | 12,450 | `0x10000` | GOT-indirect `blr` (`opendir` / `readdir`), `fopen` | **`(thread_count << 16) \| 8-bit anti-Frida/JDWP thread bitmask`** |
| `p20` | `_s()String` | 1,379 | `""` | `__system_property_get`, `NewStringUTF` | Reads `ro.vendor.build.security_patch` |

Notably, the 427,236 instructions inside `p00_init_JNI_OnLoad` follow a highly regular structure: aside from hundreds of one-shot 8-byte-key string decryptors, the most frequently invoked business helper is **`libcas.so+0xcc7e4` (called 80 times, executing a fixed 40 instructions per call)**, which runs `FindClass` → `NewGlobalRef` → `DeleteLocalRef` to cache global references to 80 core Java classes in `.bss` for direct reuse across all subsequent native invocations.

* * *

## 4\. Complete Inventory of Collected Device Properties & Anti-Fraud Signatures

By combining the JNI class/field/method tables cached during `p00_init_JNI_OnLoad` with the runtime-decrypted strings extracted across all 20 native phases, we obtain the **complete inventory of device telemetry and security probes in `libcas.so`**, organized into five categories:

### 1\. Android System Properties (\__system_property_get, 10 Total)

| Property Key | Probe Phase | Purpose / Detection Logic |
| --- | --- | --- |
| `ro.debuggable` | `p02__e` | Root bitmap Bit 2: sets `0x04` if equal to `"1"` |
| `ro.secure` | `p02__e` | Root bitmap Bit 2: sets `0x04` if equal to `"0"` |
| `ro.build.tags` | `p02__e` | Root bitmap Bit 4: sets `0x10` if substring `"test-keys"` is present |
| `ro.build.type` | `p05__y` | Returns system build type directly (e.g., `"user"` vs. `"userdebug"`) |
| `ro.boot.verifiedbootstate` | `p08__h` | Verifies whether Verified Boot state equals `"green"` (returns `1` on match) |
| `ro.hardware.egl` | `p10__q`, `p11__z` | Slot 1 of the composite GPU fingerprint; also returned standalone by `p11__z` |
| `ro.gfx.driver.1` | `p10__q` | Slot 2 of the composite GPU fingerprint (updatable GPU driver package name) |
| `ro.board.platform` | `p10__q` | Slot 3 of the composite GPU fingerprint (SoC platform codename, e.g., `"zuma"` on Pixel 8 Pro) |
| `ro.product.first_api_level` | `p17__d` | Device factory-shipped Android API level (integer) |
| `ro.vendor.build.security_patch` | `p20__s` | Vendor partition security patch level string |

### 2\. /proc and /sys Kernel Virtual Filesystem Nodes (8 Groups)

| Filesystem Path | Probe Phase | Parsed Field / Extracted Telemetry |
| --- | --- | --- |
| `/proc/mounts` | `p02__e` | Checks whether 7 system mount points (`/system`, `/system/bin`, `/system/sbin`, `/system/xbin`, `/vendor/bin`, `/sbin`, `/etc`) are mounted `rw` (Bit 3 = `0x08`) |
| `/proc/sys/kernel/random/boot_id` | `p04__w` | Unique per-boot kernel UUID (`boot_id`) |
| `/sys/devices/system/cpu/possible` | `p07__u` | Parses online/possible CPU core index range via `"%d-%d"` (e.g., `0-7`) |
| `/sys/devices/system/cpu/cpu%d/regs/identification/midr_el1` | `p07__u` | Reads per-core ARM64 `MIDR_EL1` identification register (deduplicated & concatenated, e.g., `"411fd470"`) |
| `/proc/cpuinfo` | `p07__u` | Fallback when `midr_el1` sysfs nodes are unreadable: parses `CPU implementer`, `CPU variant`, `CPU part`, and `CPU revision` to reconstruct a 32-bit MIDR value |
| `/sys/devices/system/cpu/cpu%d/cpufreq/cpuinfo_max_freq` | `p13__r` | Reads maximum CPU clock frequency (`jlong`) |
| `/proc/self/status` | `p18__j` | Scans line-by-line for `"Seccomp:"` and parses the integer mode via `sscanf` (e.g., `2` = `SECCOMP_MODE_FILTER`) |
| `/proc/self/task` & `/proc/self/task/%s/comm` | `p19__m` | Counts total threads in the current process and matches each thread's `comm` name against an anti-Frida/JDWP blacklist |

### 3\. Root Binary Paths, Shell Pipe & Anti-Frida/Debugger Blacklists

| Category | Probe Phase | Complete Signature Inventory |
| --- | --- | --- |
| **Root Binary Scan** (Bit 0 / Bit 1) | `p02__e` | Scans for **`su`** and **`magisk`** across `$PATH` plus 14 hardcoded directories: `/data/local/`, `/data/local/bin/`, `/data/local/xbin/`, `/sbin/`, `/su/bin/`, `/system/bin/`, `/system/bin/.ext/`, `/system/bin/failsafe/`, `/system/sd/xbin/`, `/system/usr/we-need-root/`, `/system/xbin/`, `/cache/`, `/data/`, `/dev/` |
| **Shell Command Pipe** (Bit 5) | `p02__e` | `popen("which su", "r")` (sets `0x20` if output is non-empty) |
| **Anti-Frida / JDWP Thread Names** (Low 8 Bits) | `p19__m` | 9 thread name patterns: `gmain` (`0x01`), `gdbus` (`0x02`), `gum-js-loop` (`0x04`), `gum-` prefix (`0x08`), `pool-frida` / `pool-spawn` (`0x10`), `frida` (`0x20`), `linjector` (`0x40`), `JDWP` (`0x80`) |

### 4\. Hardware, Graphics (EGL/GLES), Network & Low-Level ELF Probes

| Category | Probe Phase | Interfaces Invoked / Collected Attributes |
| --- | --- | --- |
| **CPU Hardware Capabilities** | `p06__x` | `getauxval(AT_HWCAP=16)` and `getauxval(AT_HWCAP2=26)`, formatted as `"%x:%x"` |
| **GPU / EGL / GLES** | `p10__q` | `eglQueryString(dpy, EGL_VENDOR=0x3053)`, `glGetString(GL_VENDOR=0x1F00)`, `glGetString(GL_RENDERER=0x1F01)`, `glGetString(GL_VERSION=0x1F02)` |
| **System Library ELF Build-ID** | `p12__c` | `dl_iterate_phdr` walking `PT_NOTE` → `NT_GNU_BUILD_ID` across 4 targets (`libart.so`, `libc.so` \*, `libdl.so`, `linker64` \*), concatenating the first 4 bytes (8 hex chars each) into a 33-char fingerprint |
| **Hardware Timing Side-Channel** | `p04` / `p13` / `p18` / `p19` → `p09__t` | Exactly 4 pairs of `ISB + MRS CNTVCT_EL0` hardware counter reads bracket `fopen` calls across the `.so`, appending deltas into shared `emutls (0x401b81a0)` for `_t()` to aggregate and flag hooking/emulation overhead |
| **Native Call-Stack Fingerprint** | `p03__i` | `_Unwind_Backtrace` + `dl_iterate_phdr` + `SYS_process_vm_readv (0x10e)` (also checks `getenv("LIBUNWIND_PRINT_APIS")`) computing a 64-bit FNV-1a hash |
| **Network Interface State** | `p15__o` | Enumerates network interfaces via `getifaddrs` / `freeifaddrs`, skips `"lo"`, matches `"wlan0"`, and returns composite bitmap `0x201` (`0x200 \| 0x01`) |
| **ART Method Integrity** | `p14__f` | Uses `JNIEnv::FromReflectedMethod` to validate `ArtMethod*` pointer bounds and access flags on 2 core SDK entry methods (anti-Xposed/LSPosed) |

### 5\. Java / Android Framework Telemetry Pulled via JNI Reflection (p01_h)

Inside `cas/g0.h()`, in addition to invoking the native leaf probes above, native C++ code directly reflects over Android Framework APIs and system services via JNI to harvest:

| Dimension | Concrete Classes / Fields / Methods / Keys |
| --- | --- |
| **Build & Runtime State** | `android.os.Build.PRODUCT`, `android.os.Build$VERSION.RELEASE`, `System.getProperty("java.vm.version")`, `Locale.getDefault()`, `Process.myPid()`, `System.currentTimeMillis()`, `SystemClock.elapsedRealtime()`, `SystemClock.uptimeMillis()` |
| **Display, Config & Memory** | `DisplayMetrics.density`, `Resources.getConfiguration().orientation`, `ActivityManager.getMemoryInfo() → availMem`, `Settings.System.getInt(resolver, "screen_brightness", -1)` |
| **Host App Metadata** | `Context.getPackageName()`, `PackageManager.getApplicationInfo()` + `getApplicationLabel()`, `PackageManager.getPackageInfo() → versionName` |
| **Cellular, Audio & Location** | `TelephonyManager` (`getSystemService("phone")`): `getNetworkOperatorName()`, `getPhoneType()`, `getNetworkCountryIso()`, `isNetworkRoaming()`; `AudioManager` (`getSystemService("audio")`): `getMode()`; `Location.getTime()` |
| **Battery State (8 Extras)** | `Intent.getIntExtra` / `getStringExtra`: `level`, `scale`, `status`, `plugged`, `temperature`, `voltage`, `technology`, `health` |
| **USB State (6 Boolean Extras)** | Sticky broadcast `android.hardware.usb.action.USB_STATE`: `connected`, `configured`, `host_connected`, `unlocked`, `data_unlocked`, **`adb`** (correlated with battery `plugged`) |
| **GMS Availability (Reflection)** | `Class.forName("com.google.android.gms.common.GoogleApiAvailability")` → `getInstance()` → `isGooglePlayServicesAvailable(Context)` |

* * *

## 5\. Deep Dive into Core Anti-Fraud Probes

With the macro inventory in place, we can dissect the most interesting low-level probes with surgical precision.

### 1\. p19\__m (NativeSignals.\_m()I): Anti-Frida / Anti-Debugger Thread Scanner

Running offline string extraction against `p19__m.rtrace`:

```bash
runidbg-cli strings traces/p19__m.rtrace --base 0x40000000 --elf lib/libcas.so@0x40000000
```

immediately dumps the `/proc` task paths alongside **all 9 blacklisted thread-name signatures** decrypted into `.bss` (`0x401b88a4..0x401b8934`) at runtime:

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

In a clean default environment, `_m()` returns `0x10000` (`65536`). Instead of manually untangling bitwise MBA arithmetic across 12,450 instructions, we use single-variable VFS injection for black-box differential probing—injecting one synthetic thread `comm` entry at a time via `emu.vfs.writeFile("/proc/self/task/9999/comm", name + "\n")`:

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

In 1 second, the exact 32-bit return encoding falls right out:

```c
ret = (thread_count << 16) | flags_8bit;
```

-   **Upper 16 bits (`ret >>> 16`)**: Total thread count enumerated under `/proc/self/task` (`1` for the main thread alone, giving `0x10000`; `2` once our synthetic task `9999` is injected, giving `0x200xx`).
-   **Lower 8 bits (`ret & 0xFF`)**: Maps the 9 suspicious thread signatures onto an 8-bit flag mask:

| Bit | Mask | Decrypted Signature (`.bss`) | Target Runtime / Tool | Measured Single-Var Return |
| --- | --- | --- | --- | --- |
| Bit 0 | `0x01` | `"gmain"` (`0x401b88e0`) | Frida GLib main event loop thread | `0x20001` |
| Bit 1 | `0x02` | `"gdbus"` (`0x401b88e8`) | Frida GDBus D-Bus worker thread | `0x20002` |
| Bit 2 | `0x04` | `"gum-js-loop"` (`0x401b88f0`) | Frida GumJS script engine thread | `0x20004` |
| Bit 3 | `0x08` | `"gum-"` (`0x401b8900`) | Generic Frida Gum prefix match (e.g., `gum-test`) | `0x20008` |
| Bit 4 | `0x10` | `"pool-frida"` / `"pool-spawn"` | Frida thread pool / spawner (both share Bit 4) | `0x20010` |
| Bit 5 | `0x20` | `"frida"` (`0x401b8920`) | Generic Frida-named thread | `0x20020` |
| Bit 6 | `0x40` | `"linjector"` (`0x401b8928`) | Frida Linux injector thread | `0x20040` |
| Bit 7 | `0x80` | `"JDWP"` (`0x401b8934`) | Java Debug Wire Protocol (JDWP) debugger thread | `0x20080` |

### 2\. p02\__e (NativeSignals.\_e()I): 6-Bit Composite Root Detection Bitmap

`p02__e` executes **127,607 instructions**, running 6 independent Root checks sequentially and OR-ing their results into a 6-bit integer bitmap (`0x0` in a clean environment). Using single-variable VFS/property/pipe injection to trigger each check in isolation closes all 6 bits cleanly:

| Bit | Mask | Probe Function Offset | Detection Logic & Signature List | Measured Single-Var Return |
| --- | --- | --- | --- | --- |
| Bit 0 | `0x01` | `+0x52fa4` | Calls `fopen(..., "r")` searching for **`su`** across 14 hardcoded directories + `$PATH` | `0x1` |
| Bit 1 | `0x02` | `+0x52fa4` | Calls `fopen(..., "r")` searching for **`magisk`** across the same 14 hardcoded directories + `$PATH` | `0x2` |
| Bit 2 | `0x04` | `+0x38ffc` | Queries `__system_property_get` for **`ro.debuggable == "1"`** or **`ro.secure == "0"`** | `0x4` |
| Bit 3 | `0x08` | `+0x54f64` | Parses **`/proc/mounts`** and checks whether any of 7 system mount points (`/system`, `/system/bin`, `/system/sbin`, `/system/xbin`, `/vendor/bin`, `/sbin`, `/etc`) is mounted **`rw`** | `0x8` |
| Bit 4 | `0x10` | `+0x4ee4c` | Checks whether **`ro.build.tags`** contains **`"test-keys"`** | `0x10` |
| Bit 5 | `0x20` | `+0x4896c` | Executes **`popen("which su", "r")`** and checks for non-empty stdout (verified via `emu.vfs.setPopenOutput("which su", "/system/xbin/su\n")`) | `0x20` |

> **Full list of 14 hardcoded Root scan directories** (scanned once for `su` and once for `magisk` = 28 `fopen` calls, plus 1 `fopen` on `/proc/mounts` = 29 `fopen` calls total): `/data/local/`, `/data/local/bin/`, `/data/local/xbin/`, `/sbin/`, `/su/bin/`, `/system/bin/`, `/system/bin/.ext/`, `/system/bin/failsafe/`, `/system/sd/xbin/`, `/system/usr/we-need-root/`, `/system/xbin/`, `/cache/`, `/data/`, `/dev/`.

### 3\. p12\__c (NativeSignals.\_c()String): 33-Char ELF NT_GNU_BUILD_ID Fingerprint & an LLVM Obfuscator Bug

When `libcas.so` is loaded in isolation, `p12__c` outputs thirty-three `'0'` characters. Its true format is **`"0" + 4 × 8 hex chars` (33 characters total)—a composite ELF Build-ID fingerprint across four core Android system libraries**:

1.  Invokes **`dl_iterate_phdr(cb=+0x2c308)`** to walk every loaded shared object in the process, extracts the basename via `strrchr(dlpi_name, '/')`, and compares it via `strcmp` against a 4-entry static pointer array in `.data.rel.ro` at **`0x401b0838`**:
    -   `[0]` `0x4000b74c` → **`"libart.so"`** (plaintext!)
    -   `[1]` `0x4000c968` → **Encrypted ciphertext of `"libc.so"`!**
    -   `[2]` `0x4000ba39` → **`"libdl.so"`** (plaintext!)
    -   `[3]` `0x4000c9c0` → **Encrypted ciphertext of `"linker64"`!**
2.  Upon matching a target library, it iterates `dlpi_phdr[0..dlpi_phnum]` to locate **`PT_NOTE` (`p_type == 4`)** containing **`NT_GNU_BUILD_ID` (`n_type == 3`, name `"GNU\0"`)**, hex-encoding the digest in lowercase into a `std::map`.
3.  Writes a fixed version prefix **`'0'`**, followed by the **first 4 bytes (8 hex characters, padded with `"00000000"` if missing)** of each library's Build-ID in `0x401b0838` index order.

Loading two test `libart.so` and `libdl.so` ELF binaries carrying an `NT_GNU_BUILD_ID` starting with `91 29 1e c2 ...` into `runidbg` —with zero manual hooks—immediately yields **`"091291ec20000000091291ec200000000"`**, matching the reconstructed specification byte-for-byte.

**An Unexpected Easter Egg (A Bug in the Vendor's Obfuscator)**: `libcas.so` 's custom string-encryption LLVM pass encrypted `"libc.so"` and `"linker64"` inside `.rodata` and injected runtime `.bss` decryption thunks at direct instruction reference sites— **but forgot to rewrite indirect references inside the `.data.rel.ro` static pointer array at `0x401b0838`**. As a result, the `dl_iterate_phdr` callback passes raw encrypted garbage to `strcmp` against real library basenames, meaning the `libc.so` and `linker64` slots **always emit `"00000000"` even on real production Android devices**.

### 4\. p09\__t (NativeSignals.\_t()I): Clock-Hook-Proof ISB + MRS CNTVCT_EL0 Cross-Probe Timing Side-Channel

This is the stealthiest and most cleverly engineered anti-instrumentation / anti-emulation mechanism in the entire binary. When `_t()` is invoked in isolation after a clean snapshot restore, it simply reads an empty `emutls` vector and returns `0` —making it trivial to mistake for a dead stub or uninitialized cache getter.

In the real orchestration sequence (`p01_h` Group 3), however, `_t()` pairs with four earlier filesystem probes to form a **cross-function `thread_local` hardware timing side-channel**:

1.  Across all 1.77 MB of `libcas.so`, there are **exactly 4 pairs of `ISB + MRS CNTVCT_EL0` instructions**. They read the ARMv8 Generic Timer virtual count register directly in user space around `fopen()` calls—completely bypassing `clock_gettime`, `gettimeofday`, `libc`, and the kernel syscall boundary (rendering all conventional user-mode clock hooks blind):
    
    ```python
    ; Example from p04__w (fopen("/proc/sys/kernel/random/boot_id")):
    #001523 [+0x774e4]: isb                             ; Instruction Synchronization Barrier (prevent OoO execution)
    #001524 [+0x774e8]: mrs x20, cntvct_el0             ; Read hardware virtual counter t0
    #001529 [+0x774fc]: bl  fopen@plt                   ; Execute target file probe
    #001535 [+0x77504]: isb
    #001536 [+0x77508]: mrs x8,  cntvct_el0             ; Read hardware virtual counter t1
    #001537..#001540:   MBA(t1 - t0)                    ; Compute tick delta & push to emutls (0x401b81a0)
    ```
    
    Exact locations of all 4 hardware timing brackets across the binary:
    -   `+0x63a14 / +0x63a30` → **`p13__r`** (`G3 ID=13`, `fopen(cpuinfo_max_freq)`)
    -   `+0x6aba0 / +0x6abc0` → **`p18__j`** (`G3 ID=5`, `fopen("/proc/self/status")`)
    -   `+0x774e8 / +0x77508` → **`p04__w`** (`G3 ID=26`, `fopen("/proc/sys/kernel/random/boot_id")`)
    -   `+0x7b95c / +0x7b978` → **`p19__m`** (`G3 ID=20`, `fopen("/proc/self/task/%s/comm")`)
2.  **Live Serial Verification**: Calling `_w → _r → _j → _m` sequentially on the same thread *without* rolling back snapshots—interleaving `_t()` checks after each probe—immediately shifts `_t()` from static `0` to live rolling statistics:
    
    ```
    Initial _t() -> 0  |  after _w() -> 23000  |  after _r() -> 812  |  after _j() -> 625  |  after _m() -> 625
    ```
    
    Inside `p01_h` Group 3, immediately after `_j` → `_r` → `_m` → `_w` finish executing, **`G3 ID=27`** invokes `_t()` to harvest the thread's accumulated `CNTVCT_EL0` latency statistic (clamped via `RangesKt.coerceIn` before serialization)—purpose-built to catch **execution overhead introduced by Frida `fopen` Interceptor hooks, Seccomp-BPF traps, single-step debugging, or instruction-level dynamic binary translation/emulation**.

### 5\. p10\__q, p03\__i, p14\__f, p15\__o, Automated MBA Folding & the 87-Signal p01_h Dictionary

-   **`p10__q` (26,759 instructions, 7-Field GPU / EGL / SoC Fingerprint)**: After querying 3 system properties, the probe spins up a complete headless EGL 1x1 Pbuffer context (`eglGetDisplay` → `eglInitialize` → `eglQueryString(EGL_VENDOR)` → `eglBindAPI` → `eglChooseConfig` → `eglCreatePbufferSurface` → `eglCreateContext` → `eglMakeCurrent` → `glGetString` ×3) and formats a 7-slot comma-delimited string in fixed order: `ro.hardware.egl, ro.gfx.driver.1, ro.board.platform, EGL_VENDOR, GL_VENDOR, GL_RENDERER, GL_VERSION` Under `runidbg` 's Pixel 8 Pro device profile, it outputs: `",,zuma,Android,ARM,Mali-G715,OpenGL ES 3.2 v1.r47p0-01eac0"`.
    
-   **`p14__f` (`G3 ID=19`, Anti-Xposed / LSPosed `ArtMethod` Integrity Check)**: Cross-referencing `cas/f1` in DEX shows that the Java layer reflects over 2 core methods on the SDK's own entry class (including `(Application, Configuration)`) via `getDeclaredMethod(...)` and passes each `java.lang.reflect.Method` object to `_f(Method)`. On the native side, `_f` invokes `FromReflectedMethod` to obtain the underlying `jmethodID` (`ArtMethod*` on ART), validates pointer alignment/range (`+0x83570` / `+0x83710`), and inspects specific `ArtMethod` access/hook flag bits (`and x11, x11, #0x1` and `and x12, x12, #0x4`) to detect ART method hooking frameworks.
    
-   **`p15__o` (`G3 ID=7`, 2,973 instructions, `lo` / `wlan0` Network Interface Bitmap)**: Decrypts `"lo"` (`0x401b8804`) and `"wlan0"` (`0x401b8808`), enumerates interfaces via `getifaddrs` while skipping loopback and matching `"wlan0"`, and at trace sequence `#2538` bitwise-ORs `w28=0x200` with `w8=0x1` to return `0x201`.
    
-   **One-Command MBA Collapse via `runidbg-cli decompile`**: For `libcas.so` 's heavily MBA-bloated functions, running dynamic backward-slice lifting directly on return register `x0` (`--reg x0 --fold-rodata`) automatically folds opaque predicates and MBA trees while performing bit-exact verification against the recorded trace (`verify=PASS (bit-exact)`):
    
    -   **`p16__n`**: 97 MBA slice instructions → folded in one command to `return 4u;`
    -   **`p03__i`**: 139 MBA slice instructions (0 stack frames from `_Unwind_Backtrace`) → folded in one command to the exact 64-bit FNV-1a offset basis `return 0xcbf29ce484222325ULL;`
    -   **`p15__o`**: 727 MBA slice instructions → folded in one command to `return 0x201u;`
-   **`p01_h` (`cas/g0.h()`, 73,064 instructions) Exact 87-Signal Group / ID Dictionary**: `cas/g0.h()` populates **87 `cas/t0` signal objects** partitioned across 3 groups (G1: 28 signals + G2: 30 signals + G3: 29 signals). The exact Group/ID mapping connecting Java/Android Framework telemetry and all `NativeSignals` probes is:
    

| Group | Signal ID | `cas/s0` Type | Telemetry Source / Backing Native Probe |
| --- | --- | --- | --- |
| **G1** | `0..10` | `e/f/h/i/g` | Base device metadata: `Locale.getDefault()` (`ID=2`), `DisplayMetrics.density` (`ID=7`), etc. |
| **G1** | `13..14` | `f` | `TelephonyManager.getNetworkOperatorName()` (`ID=13`), `getPhoneType()` (`ID=14`) |
| **G1** | `15, 17` | `f` | `PackageManager.getApplicationLabel()` (`ID=15`), `PackageInfo.versionName` (`ID=17`) |
| **G1** | `18..19` | `g/e` | Basic battery telemetry: `level` / `scale` (`ID=18`), `status` / `plugged` (`ID=19`) |
| **G1** | `23, 28` | `f/i` | Sensor & UI interaction aggregation (`cas/s1` + `cas/l0` + `cas/h0` ×10, `ID=23`), `Location.getTime()` (`ID=28`) |
| **G2** | `3..4` | `f/e` | `ActivityManager$MemoryInfo.availMem` (`ID=3`), `Configuration.orientation` (`ID=4`) |
| **G2** | `5..8, 10` | `g/f` | Extended battery telemetry (`temperature` / `voltage` / `technology` / `health`); `Settings.System("screen_brightness")` (`ID=10`) |
| **G2** | `20, 26` | `e/g` | `AudioManager.getMode()` (`ID=20`), `GoogleApiAvailability.isGooglePlayServicesAvailable()` (`ID=26`) |
| **G2** | `27, 30` | `f/g` | `NativeSignals.i()` → **`_z()` (`ro.hardware.egl`)**; `NativeSignals.f()` → **`_h()` (Verified Boot)** |
| **G3** | `2` | `g` | `android.os.Process.myPid()` |
| **G3** | `3, 4, 5, 7` | `f/g` | **`_x()` (`AT_HWCAP`)** / **`_q()` (7-field GPU)** / **`_j()` (`Seccomp`)** / **`_o()` (`lo` / `wlan0`)** |
| **G3** | `10, 12` | `c/f` | `TelephonyManager.isNetworkRoaming()` (`ID=10`), `Configuration.encode$sdk()` (`ID=12`) |
| **G3** | `13, 19, 20, 22, 24` | `g/f` | **`_r()` (CPU Max Freq)** / **`_f(Method)` ×2 (SDK ART Method Check)** / **`_m()` (Anti-Frida Threads)** / **`_c()` (ELF Build-ID)** / **`_u()` (`MIDR_EL1`)** |
| **G3** | `26, 27` | `f/g` | **`_w()` (`boot_id`)** immediately followed by **`_t()` (`CNTVCT_EL0` cross-probe timing side-channel)** |
| **G3** | `30` | `g` | `USB_STATE` sticky broadcast 6 booleans (`connected` / `configured` / `host_connected` / `unlocked` / `data_unlocked` / `adb`) + `plugged` |

* * *

## 6\. Reversing Easter Eggs & Full.text Coverage Audit

Beyond the 21 main execution phases, running a static import, `.init_array`, and instruction-coverage audit across the entire 1.77 MB `libcas.so` uncovered several fascinating engineering artifacts:

1.  **Duplicate String Decryption in `.init_array` (51,301 Instructions)**: During `dlopen` (prior to `JNI_OnLoad`), the dynamic linker executes 5 `.init_array` C++ global constructors (`+0x1aba0c`, `+0x1abedc`, `+0x33344`, `+0x3f0e4`, `+0x6e654`). Tracing those 51,301 instructions reveals that 3 business constructors decrypt and construct the exact same 14 Root scan directories and 7 `/proc/mounts` paths used by `p02__e` **twice in full** (landing at `0x401b8348..0x401b84bc` and `0x401b8640..0x401b8794`, respectively)—a classic symptom of defining `static const std::vector<std::string>` inside a shared C++ header included by two `.cpp` translation units, causing the LLVM obfuscation pass to dutifully encrypt and emit duplicate runtime decryptors in both TUs.
2.  **`.rodata` Leaks the Vendor's Custom macOS LLVM Obfuscator Build Path**: Assertion strings inside the statically linked `libunwind` retain the build machine's local filesystem path:
    
    ```
    /Users/macmobile/gitrepos/android/llvm-project/libunwind/src/DwarfParser.hpp
    ```
    
    Whereas stock Google NDK toolchains embed `/buildbot/src/android/ndk-release-...`, this string confirms that the SDK engineering team built a custom Clang/LLVM obfuscating compiler directly from `llvm-project` source on a macOS machine under username `macmobile` (housing their `lrand48` opaque predicate, MBA expansion, and 8-byte XOR string encryption passes).
3.  **Sole Business Callsite of `dladdr@plt` (`+0x1d790`) Closes `p03__i` 's Physical-Device Logic**: Auditing all 108 `.plt` imports revealed that `dladdr@plt` (`+0x1ac080`)—which was never reached during standalone leaf invocation—has only **one** business callsite in the entire binary outside `libunwind` (`+0x1a788c`): **`+0x1d790`**, sitting directly inside `p03__i` 's `_Unwind_Backtrace` frame callback. On a real device with live ART call frames on the stack, `p03__i` invokes `dladdr(ip, &info)` on every unwound frame and hashes the owning `.so` metadata into its 64-bit FNV-1a state—specifically designed to flag unexpected stack frames originating from Frida Gadget, LSPosed, or anonymous executable memory regions.
4.  **56.7% `.text` Instruction Coverage Proves "No Hidden 21st Feature"**: Merging and deduplicating executed instruction addresses across all 21 traces yields **232,260 unique ARM64 instructions (929 KB / 1.64 MB = 56.7% of `.text`**, reaching **100.0%** coverage across dense business pages such as `0x0d0000..0x0e0000`). The remaining ~43% consists primarily of cold statically linked `libc++` / `libunwind` routines (`0x190000..0x1ac000`), the `.init_array` constructors audited above, and untaken positive-detection branches for Root/Frida/Build-ID/ `ArtMethod` hits. Across all 108 PLT imports, there are **zero `socket` / `connect` / HTTP networking functions**, no embedded bytecode VM, and no unregistered hidden native modules.
5.  **Objective Assessment of Emulation "Detection Posture"**:
    -   **Local Active Countermeasures**: **Zero triggered**. All 21 phases run to completion with 0 crashes, while `p02__e` (Root bitmap = `0x0`), `p08__h` (Verified Boot = `1`), `p18__j` (Seccomp = `2`), and `p19__m` low 8 bits (anti-Frida/JDWP = `0x00`) all report clean states.
    -   **Passive Telemetry Differences vs. Physical Hardware**: Because `libcas.so` is a pure telemetry-harvesting SDK that delegates risk scoring to the backend server, bare offline emulation naturally differs from a physical device on several passive signals (`p03__i` lacks live ART frames and returns the FNV-1a seed `0xcbf29ce484222325`; `p19__m` reports total thread count `1` in its upper 16 bits; `p09__t` serial tick deltas reflect instruction emulation timing; and unconfigured optional host inputs like `p12__c` / `p06__x` / `p04__w` / `p13__r` return default values unless explicitly seeded). While irrelevant to offline logic recovery, this contrast illustrates how modern commercial anti-fraud backends detect anomalous environments through **multi-dimensional cross-signal consistency** rather than brittle client-side kill switches.

* * *

## 7\. Five Key Emulator Engineering Designs Behind Out-of-the-Box Execution

Getting a heavily obfuscated commercial `.so` to execute all 21 phases in 4 seconds offline—with zero crashes, zero missing HLE symbols, and zero manual business stubs—requires solving several concrete systems engineering problems inside the underlying emulator (all implemented in `runidbg`):

1.  **Direct APK Loading & DEX `<clinit>` Static Array Lifting (`src/loader/dex.rs`)** Java compilers only serialize primitive and `String` compile-time constants into a DEX file's `static_values_off` table; `static final char[]` lookup tables like `cas/r0.a` are initialized dynamically inside `<clinit>()V` bytecode via `new-array + fill-array-data + sput-object`. When `runidbg` parses every `classes*.dex` inside an APK, it performs lightweight static abstract interpretation over the entry basic block of each `<clinit>()V` method (supporting 1D/multi-dimensional arrays, `fill-array-data`, `aput-*`, `String.toCharArray()` / `getBytes()`, and `sget-object` alias tracking) under a strict soundness rule: any dynamic index, unknown operand, or bounds mismatch immediately invalidates that array and its aliases rather than exporting a corrupted half-zeroed array.
    
2.  **Reference-Counted `LocalRef` Ledger & Built-In `StringBuilder` HLE (`src/jni/types.rs`, `handler.rs`)** Production C++ JNI code ubiquitously wraps references in `ScopedLocalRef` RAII helpers. Every chained `StringBuilder.append()` call returns `this` as a local reference, and destructing the temporary return wrapper immediately invokes `DeleteLocalRef(ret)`. If an emulator's JNI handle table stores `local_refs` as a naive `HashSet<u64>` without reference counting, the very first `DeleteLocalRef` on an `append()` return value destroys the live `StringBuilder` instance itself! `runidbg` implements `local_refs` as a reference-counted `HashMap<u64, usize>` paired with a per-frame ledger (`local_frames`), calling `retain_local` whenever a chained method or `NewLocalRef` aliases an existing handle—eliminating RAII use-after-free bugs completely. It also enforces a deterministic `GetStatic*Field` resolution order (`setStaticField > custom hook > DEX static_values > built-in Build table > onUnhandled`) so generic fallbacks never shadow real DEX constants.
    
3.  **Accurate ELF Program Header Resolution & `dl_iterate_phdr` (`src/loader/elf.rs`, `linker.rs`, `trampoline.rs`)** When mapping each ELF object, `runidbg` resolves `phdr_addr` and `phnum` in strict priority order (`PT_PHDR` → `PT_LOAD` covering `e_phoff` → `base + e_phoff`) and populates `dl_phdr_info` accurately, enabling native probes like `p12__c` that walk `PT_NOTE` / `NT_GNU_BUILD_ID` headers in memory to work out of the box. `DynamicLinker` also incorporates `DT_NEEDED` cycle protection and two-phase relocation rollback on error.
    
4.  **High-Fidelity Android VFS & Programmable GPU/Pipe HLE (`src/os/vfs.rs`, `device.rs`, `trampoline.rs`)** The built-in VFS synthesizes `/proc/self/status` (including `Seccomp: 2`), `/proc/self/task`, and `/proc/self/task/<tid>/comm` out of the box, alongside programmable `popen` / `pclose` pipes (`emu.vfs.setPopenOutput`), overridable auxiliary vectors (`emu.vfs.setAuxv`), and lightweight `libEGL` / `libGLESv2` stubs tied to the active `DeviceProfile`. Backed by unified `TrampolineSnapshot` + `VfsFdSnapshot` state serialization, batch `emu.restore(snap)` loops atomically roll back guest-heap HLE scratch pointers and virtual file descriptors in lockstep without dangling pointers.
    
5.  **Zero-False-Positive Offline Crypto Scanning (`src/tracer/reader.rs`)** For software AES S-Box / Inv-S-Box detection, `runidbg` uses a two-pass filter ("Pass 1 candidate base collection → Pass 2 full 256-byte zero-mismatch verification + read-only check + non-ASCII distribution check"), and for RC4 256-byte state-array writes it enforces sliding-window coverage density and non-ASCII byte diversity checks. This cleanly rejects the hundreds of 8-byte XOR string decryptor loops scattered throughout commercial binaries, achieving 0 false positives across all 21 `libcas.so` traces.
    

* * *

## 8\. AI Agent + Offline Trace Collaborative Reversing Methodology

From full-trace capture, 21-phase triage, and deep-dive probe reconstruction (including the `CNTVCT_EL0` cross-probe hardware timing side-channel and LLVM obfuscator bug) to extracting the 87-signal dictionary and closing emulator edge cases, this entire teardown of the 1.77 MB `libcas.so` was executed by pairing an **AI Agent (Gemini Neon High, Ultra x20) with `runidbg` 's offline trace toolchain**. Five practical lessons stood out—all centered on one core principle: **never dump raw megabytes of obfuscated pseudocode into an LLM and ask it to guess; use deterministic tooling to feed ground-truth execution facts to the AI as its eyes and hands**:

### 1\. Macro First: Compress a Million Instructions into High-Signal Context

Static pseudocode for a heavily obfuscated `.so` easily runs into tens of thousands of lines—blowing up context windows and inviting hallucinations. Instead, batch-run `runidbg-cli funcs`, `strings`, and `crypto-scan` via a lightweight triage script to distil 21 traces (902K instructions) into a single 21-row Markdown summary table (instruction counts, PLT/JNI call surface, and runtime-decrypted `.bss` strings). From that high-SNR overview, the AI prioritizes high-value targets (`p01_h`, `p02__e`, `p12__c`, `p19__m`) in seconds without burning tokens on MBA noise.

### 2\. Ground-Truth First & Falsifiable Loops: Eliminate "Reverse-Engineering Hallucinations"

Nothing derails binary analysis faster than a plausible-sounding guess. Every hypothesis proposed by the AI must be closed by **deterministic tool-level proof**:

-   Faced with arithmetic bloat or suspected constants/hashes, run `runidbg-cli decompile --fold-rodata` with **`verify=PASS (bit-exact)`** validation against trace ground truth (e.g., collapsing 139 MBA instructions in `p03__i` to the exact FNV-1a offset basis `0xcbf29ce484222325ULL`, and 97 MBA instructions in `p16__n` to `4u`).
-   Faced with encrypted strings or anomalous pointer tables, inspect exact memory bytes at trace sequence `<seq>` via `runidbg-cli mem --at <seq>` and cross-check static relocations with `objdump` (the exact step that exposed the `0x401b0838` obfuscator bug).

### 3\. Tri-Source Correlation: Offline Trace × DEX Metadata × Static ELF

Many stealthy mechanisms cannot be reconstructed from a single view alone:

-   The `.bss` global handles read inside `p01_h` were populated earlier during `p00_init_JNI_OnLoad` → cross-trace memory search (`runidbg-cli search`) pinpoints the exact write sequence number in milliseconds.
-   The `Method` passed into `p14__f` and the 87 `cas/t0` wrapper objects assembled in `p01_h` live in DEX bytecode → correlating against `classes*.dex` immediately bridges Java reflection and native probes 1-to-1.
-   `p09__t` returns `0` in isolation, yet correlating a binary-wide `objdump` scan for `mrs.*cntvct_el0` with a stateful serial-invocation experiment immediately exposes the hardware timing brackets distributed across four separate file probes.

### 4\. Single-Variable Differential Probing: Replace 10,000 Lines of MBA Reading with a 10-Line Script

When analyzing bitmap-aggregating probes like `p02__e` (127K instructions) or `p19__m` (12.4K instructions), asking either a human or an LLM to manually translate thousands of MBA bitwise operations is pure waste. Having the AI take the runtime-decrypted signature list and generate a minimal QuickJS single-variable controlled experiment (`emu.vfs.writeFile` / `setPopenOutput` / `setAuxv`) **proves every single bit's exact mask and trigger condition empirically in 1 second** with 100% accuracy.

### 5\. Compounding Capability: Codify Every Engagement into Reusable Agent Skills & Regression Suites

Finishing a teardown isn't the end of the loop. We distilled the batch trace triage script (`triage_traces.py`) and multi-tool playbooks (macro triage → cross-trace handle lookup → backward taint & slice lifting → differential probing) into a standalone Agent Skill (`rtrace-analysis`), and turned every emulator edge case uncovered along the way (DEX `<clinit>` array lifting, ref-counted `LocalRef`, snapshot consistency) into 28 automated Rust integration tests. The next time a new packer or anti-fraud `.so` lands on the desk, the AI Agent starts from a battle-tested playbook rather than from scratch.

* * *

## 9\. Conclusion: Reverse Engineering and Bespoke Tooling in the AI Era

Stepping back from this full teardown of `libcas.so`, the technical trajectory is clear: **when confronting heavily obfuscated commercial ARM64 binaries, shift the battleground from "eyeballing obfuscated CFGs in IDA" to "full offline trace capture + dataflow dimensionality reduction + single-variable differential verification"**:

-   **4 seconds** to capture 902,669 instructions and 250,797 memory events across all 21 phases;
-   **2 seconds** to triage the complete PLT/JNI surface and every runtime-decrypted string;
-   One-command offline slice decompilation to collapse multi-hundred-instruction MBA trees, and 1-second single-variable VFS probes to map every bit of 32-bit detection bitmaps.

Yet the biggest takeaway from this engagement is **the sheer force-multiplier effect of pairing AI Agents with deterministic binary analysis engines**. Not long ago, taking a stripped 1.77 MB commercial anti-fraud `.so` packed with MBA and one-shot string decryptors—and recovering its full 87-signal dictionary across 15 DEX files, uncovering a cross-probe `CNTVCT_EL0` hardware timing side-channel spanning four isolated probes, catching an `.rodata` pointer-table bug in the vendor's LLVM obfuscator, and simultaneously upgrading the emulator's DEX `<clinit>`, `LocalRef`, and VFS subsystems—would have demanded days or weeks of grueling manual attrition from a senior reverse engineer. Once deterministic tools feed runtime ground truth directly to an AI Agent, **the AI transforms into a tireless full-context correlation amplifier**: pivoting across Trace, DEX, and ELF evidence in minutes, formulating falsifiable hypotheses, writing 10-line differential test scripts on the spot, and even patching the underlying Rust emulator when a missing HLE edge case surfaces—turning what used to be a fragmented, high-cognitive-load grind into a fast-converging scientific pipeline.

This points directly to an accelerating structural shift across the security industry: **reverse engineering is moving away from monolithic, human-operated GUI tools toward AI-native, highly customized vertical toolchains**.

1.  **The Interaction Paradigm Is Shifting from Human-First to Agent-First**: Traditional GUIs were built for human eyes and mouse clicks, whereas AI Agents thrive on **structured, scriptable, high-throughput CLIs and offline data formats** (`.rtrace` archives, structured taint/slice IR outputs, programmable QuickJS harnesses). Toolchains that maximize signal-to-noise ratio and shorten verification loops for Agents unlock order-of-magnitude productivity gains.
2.  **AI Has Collapsed the Build Cost of Bespoke Security Infrastructure**: Building and maintaining a custom Android ARM64 emulator, an offline MBA deobfuscator, or a dual-backend physical-device tracer used to require prohibitive upfront R&D investment, forcing most teams to make do with general-purpose off-the-shelf tools. With AI-assisted systems engineering, building and iterating **purpose-built infrastructure tailored to your exact target domain** (custom VM lifters, target-specific VFS differential sandboxes, specialized Agent Skill playbooks) has become remarkably fast and economical.
3.  **The Ultimate Moat Is Now the Compounding Loop of `Tooling × Methodology`**: One-off manual reversing heroics rarely scale. When every hard-won insight from an engagement is codified directly into your own engine, regression test suite, and Agent Skills, both your toolchain and your AI Agents start every subsequent target from a strictly higher baseline.

The future belongs to engineers who combine deep systems fundamentals with the ability to forge AI-native reversing arsenals. `runidbg` is open source at [https://github.com/tiwe0/runidbg](https://github.com/tiwe0/runidbg) —if you work on Android native reverse engineering, offline trace analysis, AI-assisted binary analysis, or custom emulation, issues, PRs, and discussions are very welcome!
