---
title: 【看雪】XPosed的学习
source: https://bbs.kanxue.com/thread-293968.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-21T18:21:45+08:00
trace_id: b9cce476-32e6-4172-88ec-7fa339273b63
content_hash: 5658ae1c875da564e96882acf55aa26244010099f0847f2e95d63314321b96e9
status: synced
tags:
  - 看雪
  - Hook
  - Android逆向
series: null
feed_source: 看雪·Android安全
ai_summary: Xposed 之所以能全局 Hook，是因为它利用 Root 权限替换了 `app_process`，把 `XposedBridge.jar` 加入 Zygote 的 Boot Class Path，使所有由 Zygote fork 出来的 App 进程都天然继承这一能力。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-810b-8d28-ee5263ce61d8
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Xposed 之所以能全局 Hook，是因为它利用 Root 权限替换了 `app_process`，把 `XposedBridge.jar` 加入 Zygote 的 Boot Class Path，使所有由 Zygote fork 出来的 App 进程都天然继承这一能力。
> 
> - **全局原理：** 修改 Zygote 的源头，而不是逐个 App 修改：替换 `/system/bin/app_process`，让被修改后的程序在启动 Zygote 时加载 `XposedBridge.jar`，之后 fork 出的每个应用进程都会自动继承该 Jar。
> - **app_process 改动：** 基于 AOSP 的 `app_main.cpp`，在 `runtime.start()` 之前调用 `xposed::initialize()` 把 Jar 加入 Boot Class Path；在 `onVmCreated` 回调（VM 已就绪、框架尚未启动）中执行 `RegisterNatives` 和 `initMemberOffsets`，获取 `ArtMethod` 等结构体的字段偏移。
> - **Boot Class Path 作用：** 它位于 Bootstrap ClassLoader 查找顺序的最高优先级，因此所有 App 的代码都能直接引用 Xposed API，无需传入 `lpparam.classLoader`。
> - **Hook 核心（ART）：** `hookMethodNative` 经 JNI 转到 `ArtMethod::EnableXposedHook`：先备份原方法，再创建 `XposedHookInfo` 和备份方法；在安全点挂起线程、清除调用者缓存与 JIT 状态，然后把入口点改为 `GetQuickProxyInvokeHandler`，并加上 `kAccXposedHookedMethod` 标志。
> - **调用调度：** 被 Hook 的方法会跳转到调度器，再由调度器进入 `XposedBridge.handleHookedMethod`：依次执行 `beforeHookedMethod`（若通过 `setResult` 提前返回，就跳过原方法），调用备份的原方法，最后执行 `afterHookedMethod` 并返回结果。

在 Android 系统中，所有应用进程都是由 **Zygote** 的进程“孵化”（fork）而来的，而 Zygote 本身则是由系统启动时运行的 `/system/bin/app_process` 程序创建的。

Xposed 原理：

1.**替换 `app_process`**：用自己实现的 `app_process` 文件，替换掉系统原版的文件。这个过程需要 Root 权限。

2.**注入 `XposedBridge.jar`**：被替换后的 `app_process` 在启动 Zygote 时，会额外加载一个名为 `XposedBridge.jar` 的核心 Java 库。

3.**全局传染**：Zygote 之后孵化的 **每一个应用进程**，都会自动继承这个 `XposedBridge.jar` ，从而让 Xposed 的代码在所有应用启动时都能够HOOK。

原版 Xposed 是 **全局生效** 的，因为它修改了所有应用的源头——Zygote 。

## Xposed-app_process

Xposed自己实现的 `app_process` 文件 **不改变 Android 启动 App 的流程，只是在这个流程的必经之路上，提前“塞”进一个自己的 Jar 包，从而完成对全局的劫持**。

在原生 Android 中， `app_process` 是一个位于 `/system/bin/` 下的 **普通 ELF 可执行文件**，它扮演着两种角色：

1.**启动 Zygote**：当以 `--zygote` 参数运行时，它就变成 **Zygote 进程**。

2.**运行一次性 Java 程序**：当传入一个类名时，它就像 `java` 命令一样，执行那个类的 `main` 方法。 `am` 、 `pm` 这些系统命令本质上都是它运行的。

它的核心代码在 AOSP 的 `frameworks/base/cmds/app_process/app_main.cpp` 。

`main` 函数的关键逻辑可以简化为：

```python
int main(int argc, char* const argv[]) {
    AppRuntime runtime(argv[0], computeArgBlockSize(argc, argv));
    // ... 解析 --zygote、类名等参数 ...
    if (zygote) {
        runtime.start("com.android.internal.os.ZygoteInit", args, zygote);
    } else if (!className.isEmpty()) {
        runtime.start("com.android.internal.os.RuntimeInit", args, zygote);
    }
}
```

这里的 `runtime.start()` 会创建 Java 虚拟机（VM），并且 **在这一刻，Boot Class Path（启动类路径）就被固定了**。在这之前，还有机会修改类路径；在这之后，就没机会了。

原版 Xposed 的作者 rovo89 并没有重写整个 `app_process` ，他做的是 **在 AOSP 源码的基础上，在 `runtime.start()` 被调用之前，插入一段自己的逻辑**。这段逻辑的核心任务，就是让 `XposedBridge.jar` 被加到 **Boot Class Path** 里，这样它就会在所有 App 进程启动时自动被加载。

对比原版源码，Xposed 的 `app_main.cpp` 主要有以下几处关键修改：

**A. 在 `main` 函数中增加 Xposed 初始化**

这是最关键的一步。在 `runtime.start` 之前，Xposed 会调用自己的初始化函数：

```python
isXposedLoaded = xposed::initialize(zygote, startSystemServer, className, argc, argv); // 返回一个布尔值表示“Xposed 加载成功没有”
if (zygote) {
    runtime.start(isXposedLoaded ? XPOSED_CLASS_DOTS_ZYGOTE : "com.android.internal.os.ZygoteInit", ...); // 三元运算符
}
```

`xposed::initialize()` 是 Xposed 的入口，它会负责读取配置、检查版本、 **将 `XposedBridge.jar` 添加到 Boot Class Path**，以及处理 Xposed 特有的命令行选项（如 `--xposedversion` ）。 `XPOSED_CLASS_DOTS_ZYGOTE` 是一个宏，指向 Xposed 自己的 Zygote 初始化类，用它替换了原生的 `ZygoteInit` 。

**B. 在 `onVmCreated` 中增加回调**

`onVmCreated` 方法是 Android 系统 `AndroidRuntime` 类的一个 **虚函数（virtual function）**，设计初衷是让子类（如 `AppRuntime` ）在 VM 创建完成后，有机会执行一些自定义的初始化操作。

Android 原生的启动流程大致是：

1.`AndroidRuntime::start()` 被调用。

2.内部会调用 `startVm()` 创建 Dalvik/ART 虚拟机。

3.**紧接着，调用 `onVmCreated(env)`**。此时， `env` （JNIEnv 指针）已经可用，意味着 C/C++ 代码可以开始调用 Java 代码了。

3.之后，才会注册 Android 系统的核心 JNI 方法，并最终调用 `ZygoteInit.main()` ，Java 世界才真正开始运转。

Xposed 正是看中了 **第3步到第4步之间的空隙**。在这个时间点，VM 已经就绪，可以执行 Java 代码，但 Android 框架本身的逻辑（比如 `ZygoteInit` ）还未开始，环境非常“干净”，是进行底层植入的最佳时机。

```python
virtual void onVmCreated(JNIEnv* env) {
    if (isXposedLoaded) {
        xposed::onVmCreated(env); // 如果 Xposed 加载成功，就调用它自己的实现
    }
    // ... 其他逻辑 ...
}
```

只有 Xposed 核心库（ `XposedBridge.jar` ）成功加载，才会进入 `xposed::onVmCreated` 的调用。

`xposed::onVmCreated` 本身在 Native 层（ `libxposed_dalvik.so` 或 `libxposed_art.so` ）中实现，它的核心任务是在 Java 世界刚刚就绪时，完成 **两项至关重要的“神经连接”**：

**1\. 为 `XposedBridge` 注册 JNI 函数**

Xposed 的 Java 层代码（ `XposedBridge.java` ）中，有一些关键方法是 `native` 的（例如 `hookMethodNative` ）。必须通过 JNI，将这些 Java 方法的调用 **精确地绑定** 到 Native 层对应的 C/C++ 函数上。 `onVmCreated` 正是执行这个 `RegisterNatives` 操作的时机，它确保了 Java 层的 `XposedBridge` 能够正常调用底层的 Hook 能力。

**2\. 进行 ART/Dalvik 虚拟机层面的准备工作**

这是更底层的操作。 `onVmCreated` 会进行一些针对 VM 内部结构的初始化。例如，它会调用 `initMemberOffsets(env)` 之类的函数。这些操作是为了获取 ART 或 Dalvik 虚拟机中某些关键结构体（如 `ArtMethod` ）的字段偏移量。有了这些偏移量，后续在 Hook 时，Native 代码才能 **精确地定位和修改** 目标方法在内存中的入口指针等信息。

**C. 替换 `atrace_set_tracing_enabled` 函数**

Xposed 还用自己的实现替换了原生的 `atrace_set_tracing_enabled` 函数，以兼容某些版本的 Android 系统。这个修改相对次要，主要是为了处理特定系统版本下的跟踪功能。

## Xposed-XposedBridge.jar

Java 的 **Boot Class Path（启动类路径）** 是 JVM 查找“核心类”的默认路径，而 **`XposedBridge.jar`** 正是通过被塞进这个路径，才实现了对所有 App 的全局控制。

**Boot Class Path 是 Java 虚拟机（JVM）搜索核心类的第一站，也是优先级最高的路径。**

JVM 加载一个类时，会按以下顺序查找：

1.**Bootstrap ClassLoader（启动类加载器）**：从 Boot Class Path 中查找。

2.**Extension ClassLoader（扩展类加载器）**：从扩展类路径中查找。

3.**Application ClassLoader（应用类加载器）**：从 `CLASSPATH` 环境变量指定的路径中查找。

Boot Class Path 里放的是构成 Java 平台本身的“骨架”类，比如 `java.lang.String` 、 `java.lang.Object` 等。在标准 JVM 中，它通常由 `rt.jar` 等核心 JAR 包组成，可以通过 `-Xbootclasspath` 参数进行修改。

**在 Android 中，这个概念同样存在，但实现上针对移动设备做了优化。** ART 虚拟机会在系统启动时加载一个预先编译好的“启动镜像”（Boot Image），这个镜像包含了所有 Boot Class Path 中的类，目的是大幅加快应用启动速度。

`XposedBridge.jar` 之所以能对所有 App 生效，核心就在于它被 **放进了 Boot Class Path**。这意味着：

-   **每个 App 进程都“自带”了它**：由于所有 App 进程都是由 Zygote 进程 fork 出来的，而 Zygote 的 Boot Class Path 里包含了 `XposedBridge.jar` ，所以每一个 App 进程一出生，内存里就已经有了这个 Jar 包。
-   **无需指定 ClassLoader**：正因为 `XposedBridge.jar` 在最高优先级的 Boot Class Path 上，所以 App 里的任何代码，包括 Xposed 模块自己，都可以直接引用其中的类，而不需要像加载普通 App 类那样传入 `lpparam.classLoader` 。

`XposedBridge.jar` 是 Xposed 框架的 **Java层核心**，它提供了写 Xposed 模块时用到的所有 API（如 `IXposedHookLoadPackage` 、 `XposedHelpers` ）。

它的工作可以拆解为三个关键步骤：

**1\. 启动：从 `app_process` 手中接管 Zygote**

如前所述，被修改过的 `app_process` 在启动 Zygote 时，不会执行原生的 `ZygoteInit.main` ，而是执行 `XposedBridge.main` 。

`XposedBridge.main` 会完成一系列初始化，其中最关键的是调用 **`initForZygote()`**，这个函数会提前 Hook 住一些系统关键方法（比如 `LoadedApk` 的构造函数），以便在每个 App 进程被创建时，能获得机会去加载模块。

```python
// XposedBridge.java (简化版)
public static void main(String[] args) {
    String startClassName = getStartClassName();

    // 1. 初始化 Native 层（加载 JNI 方法）
    if (initNative()) {
        // 2. 如果是 Zygote 进程（startClassName == null），进行 Zygote 专属初始化
        if (startClassName == null) {
            initForZygote(); // 核心在于 initForZygote()，它会在 Zygote 进程中提前 Hook 住 ActivityThread.handleBindApplication 等关键方法，为后续在每个 App 进程被创建时注入模块代码创造机会
        }
        // 3. 继续执行原生的启动流程
        if (startClassName == null) {
            ZygoteInit.main(args);   // 启动 Zygote
        } else {
            RuntimeInit.main(args);  // 启动普通 Java 程序
        }
    }
}
```

**2\. 挂钩： `hookMethodNative` 的“偷梁换柱”**

当模块代码调用 `XposedHelpers.findAndHookMethod(...)` 时，最终会走到一个 **JNI（Java Native Interface）方法** `hookMethodNative` 。这个方法是 Hook 的核心，它在 Native 层（C/C++）对目标方法进行修改。

以 ART 虚拟机为例， `hookMethodNative` 做了一件非常巧妙的事：

1.**备份**：把目标方法（在 ART 中对应一个 `ArtMethod` 结构体）的原始入口点（ `entry_point` ）等信息 **完整地复制一份** 保存起来。

2.**伪装**：修改目标 `ArtMethod` 的标志，将其标记为 **Native 方法** （ `kAccNative` ）。

3.**指向调度器**：将目标方法的入口点， **指向一个统一的“调度器”函数** （dispatcher）。

4.**通知 ART**：告诉 ART 不要再对这个方法进行 JIT/AOT 编译优化，防止优化后的代码绕过我们的 Hook。

```python
// Java 层声明
private static native void hookMethodNative(Member method, Class<?> declaredClass,
        int slot, Object additionalInfo);


// libxposed_art.cpp (简化版)
void XposedBridge_hookMethodNative(JNIEnv* env, jclass, jobject javaReflectedMethod,
                                   jobject, jint, jobject javaAdditionalInfo) {
    // 1. 将 Java 层的反射 Method 对象转换为 ART 内部的 ArtMethod 指针
    ScopedObjectAccess soa(env);
    ArtMethod* artMethod = ArtMethod::FromReflectedMethod(soa, javaReflectedMethod);

    // 2. 调用 ArtMethod 的 EnableXposedHook 方法，完成真正的 Hook
    artMethod->EnableXposedHook(soa, javaAdditionalInfo);
}


// 所在文件: art/runtime/art_method.cc
void ArtMethod::EnableXposedHook(ScopedObjectAccess& soa, jobject additional_info) {
    // 1. 安全检查：避免重复 Hook 或误操作备份方法
    if (UNLIKELY(IsXposedHookedMethod())) {
        return;
    } else if (UNLIKELY(IsXposedOriginalMethod())) {
        ThrowIllegalArgumentException(StringPrintf("Cannot hook the method backup: %s",
                PrettyMethod(this).c_str()).c_str());
        return;
    }

    // 2. 获取 ClassLinker 和线性分配器
    auto* cl = Runtime::Current()->GetClassLinker();
    auto* linear_alloc = cl->GetAllocatorForClassLoader(GetClassLoader());

    // 3. 创建并填充“备份方法” (backup_method)
    ArtMethod* backup_method = cl->CreateRuntimeMethod(linear_alloc);
    backup_method->CopyFrom(this, cl->GetImagePointerSize());
    backup_method->SetAccessFlags(backup_method->GetAccessFlags() | kAccXposedOriginalMethod);

    // 4. 为备份方法创建对应的 Java 反射对象 (Method/Constructor)
    mirror::AbstractMethod* reflected_method;
    if (IsConstructor()) {
        reflected_method = mirror::Constructor::CreateFromArtMethod(soa.Self(), backup_method);
    } else {
        reflected_method = mirror::Method::CreateFromArtMethod(soa.Self(), backup_method);
    }
    reflected_method->SetAccessible<false>(true);

    // 5. 分配并填充 XposedHookInfo，保存所有关键信息
    XposedHookInfo* hook_info = reinterpret_cast<XposedHookInfo*>(
            linear_alloc->Alloc(soa.Self(), sizeof(XposedHookInfo)));
    hook_info->reflected_method = soa.Vm()->AddGlobalRef(soa.Self(), reflected_method);
    hook_info->additional_info = soa.Env()->NewGlobalRef(additional_info);
    hook_info->original_method = backup_method;

    // 6. 在安全点下进行“手术”
    ScopedThreadSuspension sts(soa.Self(), kSuspended);
    jit::ScopedJitSuspend sjs;
    gc::ScopedGCCriticalSection gcs(soa.Self(), gc::kGcCauseXposed, gc::kCollectorTypeXposed);
    ScopedSuspendAll ssa(__FUNCTION__);

    // 7. 清除调用者缓存与 JIT 状态
    cl->InvalidateCallersForMethod(soa.Self(), this);
    jit::Jit* jit = art::Runtime::Current()->GetJit();
    if (jit != nullptr) {
        jit->GetCodeCache()->MoveObsoleteMethod(this, backup_method);
    }

    // 8. 篡改当前 ArtMethod：保存 hook_info，并重定向入口
    SetEntryPointFromJniPtrSize(reinterpret_cast<uint8_t*>(hook_info), sizeof(void*));
    SetEntryPointFromQuickCompiledCode(GetQuickProxyInvokeHandler());
    SetCodeItemOffset(0);

    // 9. 更新访问标志，将其标记为“已被 Xposed Hook”
    const uint32_t kRemoveFlags = kAccNative | kAccSynchronized | kAccAbstract |
                                  kAccDefault | kAccDefaultConflict;
    SetAccessFlags((GetAccessFlags() & ~kRemoveFlags) | kAccXposedHookedMethod);

    // 10. 强制所有线程替换该方法栈帧
    MutexLock mu(soa.Self(), *Locks::thread_list_lock_);
    Runtime::Current()->GetThreadList()->ForEach(StackReplaceMethodAndInstallInstrumentation, this);
}
```

**3\. 调度： `handleHookedMethod` 的“交通指挥”**

当 App 的代码执行到被 Hook 的方法时，实际跳转到了上面提到的“调度器”。这个调度器会转而调用 Java 层的 **`XposedBridge.handleHookedMethod`** 方法。

`handleHookedMethod` 是整个 Hook 逻辑的 **交通指挥中心**，它会根据注册的 `XC_MethodHook` 回调，按顺序执行：

1.执行所有钩子的 **`beforeHookedMethod`** 方法。

2.**判断**：如果某个 `before` 方法通过 `param.setResult(...)` 设置了返回值，就会 **直接返回这个结果**，不再执行原方法。

3.如果没有任何 `before` 方法阻断，就 **调用被备份的原方法**。

4.执行所有钩子的 **`afterHookedMethod`** 方法。

至此，一个完整的 Hook 调用流程就完成了。整个机制的基石，就是 `XposedBridge.jar` 被放在了 Boot Class Path 这个“特权位置”上，使得 Zygote 和所有 App 进程都能天然地“认识”它，并执行它的指令。

```python
// 方法签名（简化）
private static Object handleHookedMethod(Member method, int originalMethodId,
        Object additionalInfoObj, Object thisObject, Object[] args) {
    // 1. 获取该方法的 Hook 回调列表
    Callback[] callbacks = getCallbacks(method);
    
    // 2. 构造 MethodHookParam，封装 thisObject、args 等信息
    MethodHookParam param = new MethodHookParam();
    param.method = method;
    param.thisObject = thisObject;
    param.args = args;
    
    // 3. 执行所有 beforeHookedMethod 回调
    for (Callback callback : callbacks) {
        callback.beforeHookedMethod(param);
        if (param.returnEarly) {
            // 如果某个 before 回调设置了返回值，直接返回，不再执行原方法
            return param.getResult();
        }
    }
    
    // 4. 如果没有被 before 阻断，调用被备份的原方法
    Object result = invokeOriginalMethodNative(method, originalMethodId, ...);
    param.setResult(result);
    
    // 5. 执行所有 afterHookedMethod 回调
    for (Callback callback : callbacks) {
        callback.afterHookedMethod(param);
    }
    
    // 6. 返回最终结果（可能被 after 回调修改过）
    return param.getResult();
}
```

**4.回调体系： `XC_MethodHook` 与 `MethodHookParam`**

这是模块开发者直接接触的 API， `XposedBridge` 的调度逻辑围绕它们展开。

```python
// XC_MethodHook 抽象类（简化）
public abstract class XC_MethodHook {
    protected void beforeHookedMethod(MethodHookParam param) throws Throwable {}
    protected void afterHookedMethod(MethodHookParam param) throws Throwable {}
}

// MethodHookParam 封装了方法调用的上下文
public class MethodHookParam {
    public Member method;        // 被 Hook 的方法
    public Object thisObject;    // 方法所属的对象（如果是静态方法则为 null）
    public Object[] args;        // 方法参数
    private Object result;       // 方法返回值
    public boolean returnEarly;  // 是否提前返回（由 before 回调设置）
    
    public Object getResult() { return result; }
    public void setResult(Object result) { this.result = result; }
}
```

`handleHookedMethod` 正是通过遍历这些 `XC_MethodHook` 实例，并操作 `MethodHookParam` 来实现对原方法行为的干预。
