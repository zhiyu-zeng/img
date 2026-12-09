---
title: "Android Native Library Fuzzing with AFL++: A Practical Guide to QEMU and Frida Modes"
source: https://www.ioactive.com/android-native-library-fuzzing-afl-plus-plus/
source_host: www.ioactive.com
clip_date: 2026-12-10T04:21:29+08:00
trace_id: 8e6c6caa-7aa3-4e1a-b143-2fbbe850618d
content_hash: 59bd6dc720aa341cf71b5aaa6c7bc6104e5ffaf610abd20fa30f0f4a937379f4
status: synced
tags:
  - Android逆向
  - 漏洞分析
series: null
feed_source: IOActive·硬件/漏洞研究
ai_summary: 用 AFL++ 对 Android 原生 `.so` 库做覆盖率引导模糊测试，无需重新编译；QEMU 模式（Linux、可扩展）或 Frida 模式（macOS、在设备上运行），实测单个 PNG 语料约 5 小时即在 ImageMagick 中发现两个崩溃。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43175244-d011-8194-a9b4-c57c8e70092b
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 用 AFL++ 对 Android 原生 `.so` 库做覆盖率引导模糊测试，无需重新编译；QEMU 模式（Linux、可扩展）或 Frida 模式（macOS、在设备上运行），实测单个 PNG 语料约 5 小时即在 ImageMagick 中发现两个崩溃。
> 
> - **攻击面来源：** 图像解码、音视频、PDF 渲染、加密等 C/C++ NDK 代码以 `lib/<arch>/*.so` 打包进 APK，且常解析不可信输入，因此重新引入了缓冲区溢出、UAF、越界读等内存安全问题。
> - **JNI 关键约束：** JNI 实现在 `Java_<包>_<类>_<方法>` 命名下静态注册（也可运行时动态注册以隐藏符号）；每个函数首参为 `JNIEnv*`——独立 harness 默认没有它，因此优先选择不依赖 JNIEnv 的目标；必须处理时可调用 `JniInvocationCreate()`、`JniInvocationInit()`、`JNI_CreateJavaVM()` 起真实 ART。
> - **QEMU 模式（`-Q`）：** 仅限 Linux 主机，需 `QEMU_LD_PREFIX` 指向 Android rootfs、`QEMU_SET_ENV` 设 `LD_LIBRARY_PATH`、`AFL_QEMU_FORCE_DFL=1` 保证崩溃可检出，并用 `echo core` 写入 `core_pattern`；适合大规模并行。
> - **Frida 模式（`-O`）：** 用 NDK 编译出 `afl-fuzz` 与 `afl-frida-trace.so`，ADB 推入设备，通过 `Afl.addExcludedRange()`、CModule hook、`setPersistentHook/Address`、`setInMemoryFuzzing`、`Afl.done()` 配置；持久化内存模糊测试避免每轮重启进程。
> - **实战流程与战果：** JADX 找 native 声明、jnitrace 观察实际调用、Ghidra（导入 jni.h/jni_all.gdt）确认参数，复用上游测试语料、调用初始化函数（如 `lame_init()`、`FPDF_InitLibrary()`）、匹配头文件版本；实测 122 万次执行、约 10% 覆盖率密度，两个崩溃之一为 `memcpy` 内 SEGV_ACCERR，经 `ReadImage` 由 JNI 入口触达，需用 logcat 复现并以 `afl-qemu-trace` + gdb-multiarch 调试。

![Android native library fuzzing with AFL++ using QEMU and Frida modes, illustrating the JNI bridge between Java/Kotlin and native C/C++ libraries, coverage-guided fuzzing, and crash detection. A practical guide by IOActive Android Reverse Engineer Thiago Peixoto.](https://www.ioactive.com/wp-content/uploads/2026/12/Android-Native-Library-Fuzzing-with-AFL-1024x536.png)

Android native library fuzzing with AFL++ using QEMU and Frida modes, illustrating the JNI bridge between Java/Kotlin and native C/C++ libraries, coverage-guided fuzzing, and crash detection. A practical guide by IOActive Android Reverse Engineer Thiago Peixoto.

## TL;DR

**Android native library fuzzing** means feeding malformed inputs to the compiled C/C++ code (.so files) inside an Android app until it crashes, then triaging those crashes for vulnerabilities. With AFL++, you write a small harness that calls the target native function, then run it under **QEMU mode** (scalable, Linux-only, runs off-device) or **Frida mode** (no recompilation, works on macOS, runs on the device). In an IOActive test, AFL++ in QEMU mode found **two crashes in about five hours** in an app’s bundled ImageMagick library, starting from a corpus of a single PNG image.

## Why fuzz Android native libraries?

Most Android app logic runs as Java or Kotlin on the Android Runtime (ART). But performance-critical work such as image decoding, audio processing, PDF rendering and cryptography is often written in C, C++ or Assembly and built with the Android Native Development Kit (NDK). That code brings back the memory-safety bugs that managed languages largely remove: buffer overflows, use-after-free and out-of-bounds reads.

Those native components ship as.so dynamic libraries in the APK’s lib/<arch>/ directory, and they frequently parse untrusted input such as images, media files and documents. That combination makes them a high-value target for attackers and a natural fit for fuzzing.

## How do Android native code and JNI work?

The **Java Native Interface (JNI)** is the bridge between Java/Kotlin code (compiled to.dex files) and native code (compiled to.so files). Understanding it is the first step to building a working fuzzing harness.

-   **Declaration:** A method is declared with the native keyword in Java or Kotlin, and the library is loaded with System.loadLibrary().
-   **Naming:** Statically registered C/C++ implementations follow the Java\_<package>\_<class>\_<method> naming convention. Methods can also be registered dynamically at runtime, which hides them from simple symbol searches.
-   **Plumbing:** JNI relies on jni.h and Android’s libnativehelper.so.
-   **Required parameters:** Every JNI function takes two leading parameters: a JNIEnv\* pointer and a jobject (instance methods) or jclass (static methods).

```java
// Java side
public native String stringFromJNI();

// Native side
JNIEXPORT jstring JNICALL
Java_com_example_jni_HelloJni_stringFromJNI(JNIEnv* env, jobject thiz) {
    return (*env)->NewStringUTF(env, "Hello from JNI!");
}
```

**Why this matters for fuzzing:** JNIEnv is a table of function pointers that ART fills in at runtime. A standalone harness doesn’t have one by default, so functions that depend on it are harder to fuzz. Targets that don’t touch JNIEnv are the easiest place to start.

## What is fuzzing, and how does coverage-guided fuzzing work?

**Fuzzing** is a software testing technique that injects malformed or unpredictable inputs into a program to find vulnerabilities and security issues. A typical fuzzing pipeline has four parts:

1.  **Corpus:** A set of valid and invalid seed inputs.
2.  **Input generation:** Either *mutation-based* (modifying existing inputs) or *generation-based* (creating new inputs from scratch).
3.  **Fuzzer and harness:** The fuzzer creates and adapts inputs; the harness delivers them to the target code. This can be black-box, grey-box or white-box.
4.  **Target software:** The code under test, watched for crashes and hangs.

**Coverage-guided fuzzing** adds a feedback loop. Every branch or basic block in the target gets a unique ID, and a **coverage map** records which ones each input executes. Inputs that reach new code are kept in the queue and mutated further; inputs that don’t are discarded; inputs that crash are saved for triage. Over time, the fuzzer pushes deeper into the library’s logic.

## What is AFL++?

**AFL++** is a community-maintained evolution of American Fuzzy Lop (AFL), the original coverage-guided fuzzer developed by Michał Zalewski. It adds performance improvements, new mutation strategies, better instrumentation and extra features. Its main binary, afl-fuzz, generates test cases, runs the target, and monitors its behavior.

AFL++ supports several coverage backends: LLVM SanitizerCoverage, GCC instrumentation, **QEMU** and **Frida**. For closed-source Android native libraries, where you can’t recompile the target, QEMU and Frida are the two practical options.

are the two practical options.

### Reading the AFL++ status screen

While it runs, AFL++ shows a live dashboard. The panels to watch:

-   **Process timing:** Total run time and time since the last new path, crash or hang.
-   **Overall results:** Cycles completed, corpus size, saved crashes and hangs.
-   **Map coverage:** How much of the coverage map has been hit, and how varied the hit counts are.
-   **Findings in depth:** Favored paths, new edges, and unique crashes and timeouts.
-   **Stage progress and strategy yields:** The current mutation stage, execution speed, and which mutation strategies are producing results.
-   **Item geometry:** How deep inputs have evolved and how stable the target’s behavior is.

If “last new find” keeps growing and coverage stops climbing, the campaign has likely plateaued.

## AFL++ QEMU mode vs. Frida mode: which should you use?

|     | **QEMU mode (****\-Q****)** | **Frida mode (****\-O****)** |
| --- | --- | --- |
| **How it instruments** | Customized QEMU fork emulates and instruments the binary | Frida Stalker dynamically instruments code at runtime |
| **Where it runs** | Off-device, on a Linux host | On the Android device |
| **Host OS** | Linux only | Works where QEMU mode doesn’t, including macOS hosts |
| **Recompiling the target** | Not required | Not required |
| **Android system libraries** | Needed on the host, from the Qiling Framework rootfs or pulled from a real device | Already present on the device |
| **Scalability** | High: parallel fuzzing across CPU cores and multiple architectures | Limited by device-dependent execution and instrumentation overhead |
| **Best for** | Long, large-scale campaigns | Quick on-device testing or teams on macOS |

**Short answer:** Use QEMU mode for scale when you have a Linux machine. Use Frida mode when you’re on macOS or want to fuzz directly on a device.

## How to fuzz an Android native library with AFL++ QEMU mode

**Key environment variables:**

-   QEMU_LD_PREFIX: Path to the target’s runtime filesystem (for example, a Qiling ARM64 Android rootfs).
-   QEMU_SET_ENV: Runtime environment for the target, such as LD_LIBRARY_PATH.
-   AFL_QEMU_FORCE_DFL=1: Ensures crashes are detected correctly.

**Example workflow** (a demo library that crashes when the input starts with ops):

```bash
# 1. Point QEMU at the Android runtime filesystem and the target library
export QEMU_LD_PREFIX="<path>/qiling/examples/rootfs/arm64_android/"
export QEMU_SET_ENV=LD_LIBRARY_PATH="<path>/demo"

# 2. Build the target library and the harness with the NDK
aarch64-linux-android35-clang libfuzzdemo.c -o libfuzzdemo.so -shared -fPIC -Wl,--pack-dyn-relocs=none
aarch64-linux-android35-clang harness.c -o harness -L. -lfuzzdemo -Wl,--pack-dyn-relocs=none

# 3. Create a seed corpus and confirm the harness runs under QEMU
mkdir in && echo "AAAA" > in/input.txt
afl-qemu-trace ./harness in/input.txt

# 4. Make sure core dumps are handled the way AFL++ expects
echo core | sudo tee /proc/sys/kernel/core_pattern

# 5. Start fuzzing
AFL_QEMU_FORCE_DFL=1 AFL_INST_LIBS=1 afl-fuzz -Q -i in/ -o out/ -- ./harness @@
```

The harness itself is minimal: it reads the file AFL++ passes in (@@) into a buffer and calls the target function. In the demo, AFL++ saved a SIGSEGV crash in out/default/crashes/ whose input was opsd, the exact trigger condition.

## How to fuzz an Android native library with AFL++ Frida mode

Frida mode runs AFL++ on the device itself. You compile AFL++ for Android with the NDK, which produces afl-fuzz and afl-frida-trace.so, and push them to the device with ADB. A Frida JavaScript file on the device configures the instrumentation.

**Build, deploy and run:**

```bash
aarch64-linux-android36-clang libfuzzdemo.c -o libfuzzdemo.so -shared -fPIC
aarch64-linux-android36-clang harness.c -o harness -L. -lfuzzdemo
adb push afl-frida-trace.so afl-fuzz afl.js harness libfuzzdemo.so /data/local/tmp
# on the device:
chmod 755 afl-fuzz harness
export LD_LIBRARY_PATH=/data/local/tmp:$LD_LIBRARY_PATH
./afl-fuzz -O -G 256 -i in -o out ./harness
```

**The Frida instrumentation lifecycle in eight stages:**

*Target discovery*

1.  Process.enumerateModules() / Process.findModuleByName(): Find the target shared library.
2.  Afl.addExcludedRange(): Exclude every module except the harness and target from instrumentation.

*Hooking and persistence*

-   CModule: Compile a native C hook at runtime that copies each AFL++ input straight into the target function’s arguments.
-   Afl.setPersistentHook(): Register that hook to run before every persistent iteration.
-   Afl.setPersistentAddress() / Afl.setEntryPoint(): Set the target function as the persistent entry point.

*Fuzzing mode and completion*

-   Afl.setPersistentCount(): Set the maximum iterations per fork (10,000 in the example).
-   Afl.setInMemoryFuzzing() / Afl.setInstrumentLibraries(): Turn on in-memory fuzzing and library instrumentation.
-   Afl.done(): Signal that setup is complete and afl-fuzz can start.

Persistent, in-memory fuzzing avoids restarting the process for every input, which recovers much of the speed lost to on-device instrumentation.

## A five-step workflow for fuzzing a real Android app’s native code

The demo targets above are deliberately simple. Here is the workflow IOActive uses on real apps.

### Step 1: Extract the APK and find candidate targets

Unpack the APK and look in lib/<arch>/ for native libraries. Use **JADX** to read the decompiled Java and find native method declarations, and **jnitrace** to watch which JNI calls actually fire at runtime. Choose a native method that handles attacker-influenced data, such as a file parser, as your fuzzing target.

### Step 2: Run static analysis and identify JNI parameters

Open the library in **Ghidra** to study the target function and decide whether it’s a good fit for fuzzing. Import JNI type definitions (jni.h or jni_all.gdt) so Ghidra correctly labels the JNIEnv\* and jobject parameters. Match the remaining parameters against the Java native method declaration.

### Step 3: Reuse test directories and call initialization functions

If the library is open source, check its repository for existing tests, harnesses and corpora; they show how the library expects to be called. Many libraries need an initializer before any other call, such as lame_init() for LAME or FPDF_InitLibrary() for PDFium. Java constructors that call native methods often reveal what initialization is required.

### Step 4: Match header versions to the library version

Compiling your harness against the wrong headers causes structure mismatches and confusing failures. Identify the exact library version from ELF metadata, embedded strings, or a version function such as ImageMagick’s GetMagickVersion(), and build against matching headers.

### Step 5: Fuzz, then validate and debug crashes

Give AFL++ time to discover new code paths before stopping it. In IOActive’s test against an app’s bundled ImageMagick library, AFL++ found **two crashes after about five hours**, starting from **a single PNG image** as the corpus. The run completed 1.22 million executions and reached about 10% coverage map density.

One crash was a SIGSEGV (SEGV_ACCERR) inside `memcpy`, reached through `ReadImage` in `libimagemagick.so` from the app’s JNI entry point.

To triage crashes:

-   **Reproduce on Android** and confirm the crash in **logcat**.
-   **Debug under QEMU** by running `afl-qemu-trace` as a GDB server and attaching with **gdb-multiarch**.

## How do you fuzz JNI functions that need a JNIEnv?

Everything above targets native functions that don’t use JNIEnv and don’t call back into DEX code, which keeps the harness simple. Many interesting targets do both. To fuzz them, your harness has to start a real Android Runtime:

-   Call `JniInvocationCreate()`, `JniInvocationInit()` and `JNI_CreateJavaVM()` to initialize `ART` and get a valid `JNIEnv`.
-   Call registerFrameworkNatives() to register Android framework native methods.
-   Set java.class.path in the JVM options so the harness can load the app’s DEX files.

## Key takeaways

-   Android native libraries are compiled C/C++ that parse untrusted data, which makes them a prime source of memory-corruption bugs.
-   AFL++ can fuzz closed-source.so files without recompiling them, using QEMU mode or Frida mode.
-   QEMU mode scales across CPU cores on Linux; Frida mode runs on-device and works when you’re on macOS.
-   Good harnesses come from good reconnaissance: JADX, jnitrace and Ghidra to find targets, correct initializers, and matching headers.
-   Even a tiny corpus can find real bugs. One PNG produced two crashes in about five hours.

## Frequently asked questions

**What is Android native library fuzzing?** It’s the practice of sending malformed or unexpected inputs to the compiled C/C++ code (.so files) inside an Android app to trigger crashes that reveal memory-safety vulnerabilities.

**Can AFL++ fuzz Android apps without source code?** Yes. AFL++’s QEMU and Frida modes instrument compiled binaries at runtime, so you can fuzz closed-source native libraries without recompiling them.

**What’s the difference between AFL++ QEMU mode and Frida mode?** QEMU mode emulates the ARM64 target on a Linux host and scales across CPU cores. Frida mode uses Frida Stalker to instrument code directly on the Android device, works for macOS users, but scales less well.

**Does AFL++ QEMU mode work on macOS?** No. QEMU mode (-Q) is Linux-only. On macOS, use Frida mode.

**What is a fuzzing harness?** A harness is a small program that takes the fuzzer’s input and passes it to the target function in the right format. For JNI targets, it must also supply or construct the JNIEnv\* and jobject/jclass parameters.

**How long should you run AFL++?** Until new paths stop appearing. In IOActive’s test, the first two crashes in an image-processing library appeared within about five hours.

**How do you fuzz a JNI function that uses JNIEnv?** Initialize the Android Runtime in your harness with JniInvocationCreate(), JniInvocationInit() and JNI_CreateJavaVM(), register framework natives with registerFrameworkNatives(), and set java.class.path to the app’s DEX files.

## About the author

**Thiago Peixoto** is an Android Reverse Engineer at IOActive based in Maceió, Brazil. He holds a B.Sc. in Computer Science from the Federal University of Alagoas (UFAL) and focuses on userland and kernel vulnerability research, malware development and OS internals. He is a co-founder of the 0xE Hacker Conference.

## Work with IOActive

IOActive’s researchers test the mobile apps, native components and embedded systems that other assessments miss. **[Contact us](https://www.ioactive.com/contact/)** to discuss mobile application security testing or a custom fuzzing engagement.

The post [Android Native Library Fuzzing with AFL++: A Practical Guide to QEMU and Frida Modes](https://www.ioactive.com/android-native-library-fuzzing-afl-plus-plus/) appeared first on [IOActive](https://www.ioactive.com/).
