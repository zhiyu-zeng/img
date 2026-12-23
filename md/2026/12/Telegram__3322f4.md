---
title: Telegram
source: https://cyrus-studio.github.io/blog/posts/10-%E7%A7%92%E8%AE%B0%E5%BD%95-680-%E4%B8%87%E6%9D%A1%E6%8C%87%E4%BB%A4gumtrace-%E7%BC%96%E8%AF%91%E9%83%A8%E7%BD%B2%E4%B8%8E%E6%B1%A1%E7%82%B9%E5%88%86%E6%9E%90/
source_host: cyrus-studio.github.io
clip_date: 2026-12-24T01:13:50+08:00
trace_id: 28fe379e-8f1f-4279-85d3-126d71962cc8
content_hash: 2855a0274f692446f763c6eea92fba28e34d76d9d6f460abcb1cdef10ded49b5
status: synced
tags: []
series: null
feed_source: Cyrus Studio·安卓逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43f75244-d011-81f3-90b6-ffa6b2e04106
ioc: null
---

> 版权归作者所有，如有转发，请注明文章出处： [https://cyrus-studio.github.io/blog/](https://cyrus-studio.github.io/blog/)

## 前言

GumTrace 是一个基于 Frida Gum / Stalker 开发的 ARM64 动态指令追踪与分析工具，能够在目标程序运行时，逐条记录 Native 指令的执行过程，包括寄存器变化、内存读写、函数调用及数据流传播，并支持离线污点分析。

项目地址： [https://github.com/lidongyooo/GumTrace](https://github.com/lidongyooo/GumTrace)

## 编译生成 libGumTrace.so

GumTrace 以共享库的形式注入目标进程。

环境要求：

| 环境  | 要求  |
| --- | --- |
| Android NDK | r29+ |
| CMake | 3.10+ |
| 目标架构 | arm64-v8a |

下载源码

```bash
git clone https://github.com/lidongyooo/GumTrace.git
cd GumTrace
```

设置 ANDROID_NDK_HOME 环境变量

```
export ANDROID_NDK_HOME=/mnt/case_sensitive/ndk/android-ndk-r29
```

检查是否设置成功：

```
echo $ANDROID_NDK_HOME
```

安装 CMake

```
sudo apt update
sudo apt install cmake -y
```

检查 CMake

```
cmake --version
which cmake
```

开始编译

```
./build_android.sh
```

编译成功

```bash
cyrus@:~/GumTrace$ ./build_android.sh
Building for Android (arm64-v8a) with NDK: /mnt/case_sensitive/ndk/android-ndk-r29
-- The CXX compiler identification is Clang 21.0.0
-- Detecting CXX compiler ABI info
-- Detecting CXX compiler ABI info - done
-- Check for working CXX compiler: /mnt/case_sensitive/ndk/android-ndk-r29/toolchains/llvm/prebuilt/linux-x86_64/bin/clang++ - skipped
-- Detecting CXX compile features
-- Detecting CXX compile features - done
-- Configuring for Android
-- Configuring done
-- Generating done
-- Build files have been written to: /home/cyrus/GumTrace/build_android
[ 16%] Building CXX object CMakeFiles/GumTrace.dir/src/main.cpp.o
[ 33%] Building CXX object CMakeFiles/GumTrace.dir/src/GumTrace.cpp.o
[ 50%] Building CXX object CMakeFiles/GumTrace.dir/src/Utils.cpp.o
[ 66%] Building CXX object CMakeFiles/GumTrace.dir/src/CallbackContext.cpp.o
[ 83%] Building CXX object CMakeFiles/GumTrace.dir/src/FuncPrinter.cpp.o
[100%] Linking CXX shared library libGumTrace.so
[100%] Built target GumTrace
Android build complete. Output is in build_android/
```

编译成功后，生成：

```
GumTrace/
└── build_android/
    └── libGumTrace.so
```

## 将 GumTrace 部署到 Android 设备

连接 Android 设备，执行：

```
adb push "D:\Python\CyrusDroidKit\dynamic_hook\gum_trace\libGumTrace.so" /data/local/tmp/
```

检查文件是否存在：

```
adb shell ls -lh /data/local/tmp/libGumTrace.so
```

## 编写 Frida 脚本加载 GumTrace

GumTrace 本身不是 Frida Agent，而是一个 Native.so，它通过导出的 C 接口提供控制能力：

| 接口  | 作用  |
| --- | --- |
| init() | 初始化追踪器，配置模块、日志路径、线程和选项 |
| run() | 启动指令追踪 |
| unrun() | 停止追踪，刷新并关闭日志 |

因此，我们需要通过 Frida 的 dlopen() 加载共享库，再通过 dlsym() 获取这三个函数的地址，最后使用 NativeFunction 调用。

创建 gum_trace.js

```java
let traceSoName = 'libGumTrace.so'
let targetSo = 'libmetasec_ov.so'

let gumtrace_init = null
let gumtrace_run = null
let gumtrace_unrun = null

let traceStartTime = 0

function loadGumTrace() {
    let dlopenPtr = Module.findExportByName(null, 'dlopen');
    let dlsymPtr = Module.findExportByName(null, 'dlsym');
    let dlerrorPtr = Module.findExportByName(null, 'dlerror');

    let dlopen = new NativeFunction(dlopenPtr, 'pointer', ['pointer', 'int']);
    let dlsym = new NativeFunction(dlsymPtr, 'pointer', ['pointer', 'pointer']);
    let dlerror = new NativeFunction(dlerrorPtr, 'pointer', []);

    let soPath = '/data/local/tmp/' + traceSoName;
    // let soPath = '/data/data/************************/files/gumtrace/' + traceSoName;
    let soHandle = dlopen(Memory.allocUtf8String(soPath), 2);

    if (soHandle.isNull()) {
        let error = dlerror();
        console.log('[GumTrace] dlopen failed:', error.isNull() ? 'Unknown error' : error.readCString());
        return false;
    }

    console.log('[GumTrace] loaded:', soHandle);

    let initPtr = dlsym(soHandle, Memory.allocUtf8String('init'));
    let runPtr = dlsym(soHandle, Memory.allocUtf8String('run'));
    let unrunPtr = dlsym(soHandle, Memory.allocUtf8String('unrun'));

    if (initPtr.isNull() || runPtr.isNull() || unrunPtr.isNull()) {
        console.log('[GumTrace] Missing exports:',
            initPtr, runPtr, unrunPtr);
        return false;
    }

    gumtrace_init = new NativeFunction(initPtr, 'void', ['pointer', 'pointer', 'int', 'pointer']);
    gumtrace_run = new NativeFunction(runPtr, 'void', []);
    gumtrace_unrun = new NativeFunction(unrunPtr, 'void', []);

    return true;
}

function startTrace() {
    if (gumtrace_init === null && !loadGumTrace()) {
        console.log('[GumTrace] Initialization aborted');
        return;
    }

    let moduleNames = Memory.allocUtf8String(targetSo)
    let outputPath = Memory.allocUtf8String('/data/data/************************/trace.log')
    let threadId = 0   // 0 = 当前线程
    let options = Memory.alloc(8)

    // 0 = Stand 模式
    // 1 = DEBUG 模式
    // 2 = Stable 模式
    options.writeU64(0)

    console.log('start trace')

    gumtrace_init(moduleNames, outputPath, threadId, options)
    gumtrace_run()

    traceStartTime = Date.now()
    console.log('[GumTrace] trace started at:', new Date(traceStartTime).toLocaleString())
}

function stopTrace() {
    console.log('stop trace')
    gumtrace_unrun()

    let elapsed = Date.now() - traceStartTime
    console.log('[GumTrace] trace total duration:', elapsed, 'ms (' + (elapsed / 1000).toFixed(3) + ' s)')

    traceStartTime = 0
}

// Warning: All apis from Frida 14

let isTrace = false

function hook() {
    // 示例：hook 目标函数，在其执行期间进行追踪
    let targetModule = Process.findModuleByName(targetSo)
    Interceptor.attach(targetModule.base.add(0xa1750), {
        onEnter() {
            if (isTrace === false) {
                isTrace = true
                startTrace()
                this.tracing = true
            }
        },
        onLeave() {
            if (this.tracing) {
                stopTrace()
            }
        }
    })
}

setImmediate(hook)


// frida -H 127.0.0.1:1234 -F -l gum_trace.js
```

启动 Frida 并获取 Trace 日志

```
frida -H 127.0.0.1:1234 -F -l gum_trace.js
```

然后在应用中触发目标函数。

当目标函数执行时，GumTrace 会开始记录指令；函数返回时自动停止。

## 解决加载 libGumTrace.so 失败

dlopen() 加载 libGumTrace.so 失败，返回了空指针 0x0。

```
GumTrace loaded: 0x0
start trace
Error: access violation accessing 0x0
```

## 1\. 检测问题原因

Android 的 dlopen() 可以通过 dlerror() 获取失败原因。

把 loadGumTrace() 中的加载部分替换成：

```java
function loadGumTrace() {
    let dlopenPtr = Module.findExportByName(null, 'dlopen');
    let dlsymPtr = Module.findExportByName(null, 'dlsym');
    let dlerrorPtr = Module.findExportByName(null, 'dlerror');

    let dlopen = new NativeFunction(dlopenPtr, 'pointer', ['pointer', 'int']);
    let dlsym = new NativeFunction(dlsymPtr, 'pointer', ['pointer', 'pointer']);
    let dlerror = new NativeFunction(dlerrorPtr, 'pointer', []);

    let soPath = '/data/local/tmp/' + traceSoName;
    let soHandle = dlopen(Memory.allocUtf8String(soPath), 2);

    if (soHandle.isNull()) {
        let error = dlerror();
        console.log('[GumTrace] dlopen failed:', error.isNull() ? 'Unknown error' : error.readCString());
        return false;
    }

    console.log('[GumTrace] loaded:', soHandle);

    let initPtr = dlsym(soHandle, Memory.allocUtf8String('init'));
    let runPtr = dlsym(soHandle, Memory.allocUtf8String('run'));
    let unrunPtr = dlsym(soHandle, Memory.allocUtf8String('unrun'));

    if (initPtr.isNull() || runPtr.isNull() || unrunPtr.isNull()) {
        console.log('[GumTrace] Missing exports:',
            initPtr, runPtr, unrunPtr);
        return false;
    }

    gumtrace_init = new NativeFunction(initPtr, 'void', ['pointer', 'pointer', 'int', 'pointer']);
    gumtrace_run = new NativeFunction(runPtr, 'void', []);
    gumtrace_unrun = new NativeFunction(unrunPtr, 'void', []);

    return true;
}
```

日志提示没有权限打开 libGumTrace.so

```
[Remote::]-> [GumTrace] dlopen failed: dlopen failed: couldn't map "/data/local/tmp/libGumTrace.so" segment 1: Permission denied
```

检查 SELinux 是否拦截，在 Android 设备上执行：

```
adb shell getenforce
```

如果返回：

```
Enforcing
```

说明 SELinux 正在强制执行策略。

接着查看拒绝日志：

```
adb logcat -b all -d | grep -i 'avc: denied'
```

确实是 SELinux 拦截，而且日志已经明确指出了被拒绝的操作。

```haskell
1|wayne:/data/data/************************ # logcat -b all -d | grep -i 'avc: denied'
12-22 16:29:36.888  9978  9978 I auditd  : type=1400 audit(0.0:716715): avc: denied { execute } for comm="ChromiumNet0" path="/data/local/tmp/libGumTrace.so" dev="mmcblk0p64" ino=492414 scontext=u:r:untrusted_app:s0:c216,c256,c512,c768 tcontext=u:object_r:shell_data_file:s0 tclass=file permissive=0 app=************************
12-22 16:29:36.888  9978  9978 W ChromiumNet0: type=1400 audit(0.0:716715): avc: denied { execute } for path="/data/local/tmp/libGumTrace.so" dev="mmcblk0p64" ino=492414 scontext=u:r:untrusted_app:s0:c216,c256,c512,c768 tcontext=u:object_r:shell_data_file:s0 tclass=file permissive=0 app=************************
```

## 2\. 问题原因

GumTrace 动态库位于：

```
/data/local/tmp/libGumTrace.so
```

这个目录下的文件通常具有 SELinux 类型：

```
shell_data_file
```

而 APP 进程运行在：

```
untrusted_app
```

SELinux 不允许普通 App 进程直接执行这个类型的文件，因此 Android linker 在映射动态库时失败：

```
couldn't map "...libGumTrace.so" segment 1: Permission denied
```

## 3\. 解决方案一：将 so 放到 App 私有目录

将 GumTrace 放到 APP 的私有目录。

查看 APP 的 UID:GID

```
wayne:/ # stat -c '%u:%g' /data/data/************************
10216:10216
```

创建目录并复制文件：

```bash
adb shell

mkdir -p /data/data/************************/files/gumtrace
cp /data/local/tmp/libGumTrace.so /data/data/************************/files/gumtrace/
chown -R 10216:10216 /data/data/************************/files/gumtrace
chmod 700 /data/data/************************/files/gumtrace
chmod 700 /data/data/************************/files/gumtrace/libGumTrace.so
```

chown 是 Linux 中用于修改文件或目录所有者（Owner）和所属用户组（Group）的命令。

然后修改 Frida 脚本中的加载路径：

```
let soPath = '/data/data/************************/files/gumtrace/libGumTrace.so';
```

这样文件会继承 App 私有目录对应的 SELinux 标签和访问权限。

## 4\. 解决方案二：临时关闭 SELinux

确认当前 SELinux 状态：

```
(anti-app) PS D:\> adb shell getenforce
Enforcing
```

临时关闭 SELinux：

```
adb shell -c setenforce 0
```

重新执行 Frida 脚本。

trace 完成后恢复 SELinux：

```
adb shell -c setenforce 1
```

## trace 成功

```bash
(anti-app) PS D:\Python\CyrusDroidKit\target_apps\******> frida -H 127.0.0.1:1234 -F -l gum_trace.js
     ____
    / _  |   Frida 14.2.18 - A world-class dynamic instrumentation toolkit
   | (_| |
    > _  |   Commands:
   /_/ |_|       help      -> Displays the help system
   . . . .       object?   -> Display information about 'object'
   . . . .       exit/quit -> Exit
   . . . .
   . . . .   More info at https://www.frida.re/docs/home/
[Remote::******]-> [GumTrace] loaded: 0xf4d7f215c45c5699
start trace
[GumTrace] trace started at: 12/22/2026, 10:26:04 PM
stop trace
[GumTrace] trace total duration: 10620 ms (10.620 s)
```

## Trace 日志

上面的示例将日志保存到：

```
/data/data/************************/trace.log
```

获取 Trace 日志

```
adb pull /data/data/************************/trace.log .
```

10.62 秒 trace 680 万条指令和寄存器信息
