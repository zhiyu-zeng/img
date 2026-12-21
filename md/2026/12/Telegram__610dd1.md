---
title: Telegram
source: https://cyrus-studio.github.io/blog/posts/%E6%B7%B1%E5%BA%A6%E5%AE%9A%E5%88%B6-frida-14%E6%8A%B9%E9%99%A4%E7%89%B9%E5%BE%81%E7%AC%A6%E5%8F%B7%E6%B7%B7%E6%B7%86%E4%B8%8E%E4%BA%8C%E8%BF%9B%E5%88%B6-patch-%E5%AE%9E%E6%88%98/
source_host: cyrus-studio.github.io
clip_date: 2026-12-21T13:50:41+08:00
trace_id: 6bf6b55a-c558-4aa9-9ea2-8f9cab70659a
content_hash: f972cd7aa9fd04c13b2d8e7aa5682cb1159f0e527f12bfb49717b56baefff7d2
status: synced
tags:
  - Frida
  - 脱壳与加固
series: null
feed_source: Cyrus Studio·安卓逆向
ai_summary: "**TL;DR：** 文章记录从源码编译 Frida 14.1.0（Android arm64 的 frida-server），并修改 Frida 源码和 ELF，以消除 `frida:rpc`、`frida-agent*.so`、`frida_agent_main`、线程名等反检测特征的完整流程。"
ai_summary_style: key-points
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43d75244-d011-810a-b9ce-dcb4f65436d9
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** 文章记录从源码编译 Frida 14.1.0（Android arm64 的 frida-server），并修改 Frida 源码和 ELF，以消除 `frida:rpc`、`frida-agent*.so`、`frida_agent_main`、线程名等反检测特征的完整流程。
> 
> - **编译环境：** 将仓库 checkout 到 `14.1.0`，强制同步 submodule；该版本硬编码把 NDK 要求为 r21（`releng/setup-env.sh:104` 中 `ndk_required=21`），因此需下载 android-ndk-r21e 并设置 `ANDROID_NDK_ROOT`。
> - **构建命令：** 先用 `make help` 查看目标，再执行 `make -j1 core-android-arm64`；编译成功后，日志会显示 `Installing server/frida-server to .../build/frida-android-arm64/bin`。
> - **两处常见报错：** `No rule to make target '.git/refs/heads/master'` 的解决办法是执行 `git branch master 14.1.0`；并行执行 `make -j$(nproc)` 会导致多个 setup-env.sh 争抢 `build/toolchain-linux-x86_64`，从而出现符号链接冲突，需执行 `rm -rf build` 后改用 `-j1`。
> - **反检测思路：** 改 Vala 源码来改变运行时行为，例如让 `frida:rpc` 由 Base64 解码动态生成、把 agent 文件名改成 UUID、把 `frida_agent_main` 改成 `main`；再用 Python/lief 脚本修改 ELF 符号，并擦除 `gum-js-loop`、`gmain`、`gdbus` 及 `.rodata` 中的 `FridaScriptEngine`、`GLib-GIO`、`GDBusProxy`、`GumScript`（等长反转覆盖）。
> - **关键约束：** Vala 中 dlsym 查找的名字必须与 ELF 中实际 symbol 名一致，二者需同步修改；符号混淆在 `embed-agent.sh` 复制 agent.so 之后、加入资源列表之前调用。

> 版权归作者所有，如有转发，请注明文章出处： [https://cyrus-studio.github.io/blog/](https://cyrus-studio.github.io/blog/)

## 编译 Frida14

## 环境准备

下载源码

```bash
git clone https://github.com/frida/frida.git
```

切换到目标版本

```bash
# 切版本
git checkout 14.1.0

# 强制同步 submodule 到 tag 对应版本
git submodule update --init --recursive --force

# 确认子模块是否已经同步
git submodule status
```

确认需要的 NDK 版本

```bash
cyrus@:/mnt/case_sensitive/ndk$ cd ~/frida
cyrus@:~/frida$ grep -nE 'ndk_required|android_ndk_version|android_ndk_major_version' \
    releng/setup-env.sh Makefile.sdk.mk
releng/setup-env.sh:104:  ndk_required=21
releng/setup-env.sh:111:    if [ "$ndk_installed_version" -ne "$ndk_required" ]; then
releng/setup-env.sh:114:        echo "Unsupported NDK version $ndk_installed_version. Please install NDK r$ndk_required."
releng/setup-env.sh:116:        echo "Frida's SDK - the prebuilt dependencies snapshot - was compiled against r$ndk_required,"
releng/setup-env.sh:121:        echo "releng/setup-env.sh and adjust the ndk_required variable. Make sure you use"
releng/setup-env.sh:132:    echo "ANDROID_NDK_ROOT must be set to the location of your r$ndk_required NDK." > /dev/stderr
Makefile.sdk.mk:584:            android_ndk_version="r21" \
Makefile.sdk.mk:585:            android_ndk_major_version=21 \
```

下载对应版本的 NDK 并配置 ANDROID_NDK_ROOT

```bash
# 下载对应版本的 NDK
cd /mnt/case_sensitive/ndk
wget -c https://dl.google.com/android/repository/android-ndk-r21e-linux-x86_64.zip

# 解压 NDK
unzip android-ndk-r21e-linux-x86_64.zip

# 配置 ANDROID_NDK_ROOT
export ANDROID_NDK_ROOT=/mnt/case_sensitive/ndk/android-ndk-r21e

# 查看当前 ANDROID_NDK_ROOT
echo $ANDROID_NDK_ROOT
```

## 开始编译

查看可用构建目标

```
make help
```

例如，需要的是 Android ARM64 对应的目标：

```
core-android-arm64
```

在 Frida 源码根目录执行：

```
cd ~/frida
make -j1 core-android-arm64
```

## 解决编译报错

### .git/refs/heads/master

Makefile 在生成 build/frida-version.h 时，依赖了.git/refs/heads/master，但当前 Git 仓库中不存在这个文件。

```go
cyrus@:~/frida$ make -j$(nproc) core-android-arm64
make[1]: Entering directory '/home/cyrus/frida'
make[1]: *** No rule to make target '.git/refs/heads/master', needed by 'build/frida-version.h'.  Stop.
make[1]: Leaving directory '/home/cyrus/frida'
make: *** [Makefile:4: core-android-arm64] Error 2
```

在当前 14.1.0 提交上创建 master 分支：

```bash
 git branch master 14.1.0
```

### failed to create symbolic link

报错如下：

```bash
cyrus@:~/frida$ make -j$(nproc) core-android-arm64
make[1]: Entering directory '/home/cyrus/frida'
Downloading and deploying toolchain for linux-x86_64...
Downloading and deploying toolchain for linux-x86_64...
Downloading and deploying toolchain for linux-x86_64...
tar: ./VERSION.txt: Cannot open: File exists
tar: Exiting with failure status due to previous errors
make[1]: *** [releng/frida.mk:15: build/frida-env-linux-x86_64.rc] Error 1
make[1]: *** Waiting for unfinished jobs....
Downloading and deploying SDK for android-arm64...
ln: failed to create symbolic link '/home/cyrus/frida/build/toolchain-linux-x86_64/bin/ninja': File exists
ln: failed to create symbolic link '/home/cyrus/frida/build/toolchain-linux-x86_64/bin/frida-resource-compiler': File exists
Downloading and deploying SDK for android-arm...
Downloading and deploying SDK for linux-x86_64...
Downloading and deploying SDK for linux-x86_64...
make[1]: Leaving directory '/home/cyrus/frida'
make: *** [Makefile:4: core-android-arm64] Error 2
```

下载已经进入解压和部署阶段，但多个 Make 任务并行操作同一个 Linux x86_64 Toolchain 目录，发生了文件和符号链接冲突。

从日志看，make -j$(nproc) 同时启动了多个 setup-env.sh，它们都在初始化：

```
build/toolchain-linux-x86_64
```

因此可能出现一个进程正在解压，另一个进程也在删除、创建或写入相同目录的情况。

清理冲突的构建目录

```
rm -rf build
```

使用单线程构建

```
make -j1 core-android-arm64
```

## 构建成功

看到 Installing server/frida-server to /home/cyrus/frida/build/frida-android-arm64/bin ，说明

frida-server 已经生成，并且通过 Meson install 安装到了指定目录。

[![word/media/image1.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d627358291d70b3a.png)](data:image/png;base64,inline-179090B)

[![word/media/image2.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1af3b23b0f139202.png)](data:image/png;base64,inline-42174B)

推送到 Android 设备

```
adb push frida-server /data/local/tmp/frida-server
adb shell su -c "chmod 755 /data/local/tmp/frida-server"
```

启动

```
adb shell "/data/local/tmp/frida-server &"
```

查看当前 android 设备上的 frida-server 版本

```
(anti-app) PS D:\> adb shell "/data/local/tmp/frida-server --version"
14.1.0
```

## 测试 frida-server

测试实际 Hook

```javascript
(anti-app) PS D:\> frida -H 127.0.0.1:1234 -F
     ____
    / _  |   Frida 14.2.18 - A world-class dynamic instrumentation toolkit
   | (_| |
    > _  |   Commands:
   /_/ |_|       help      -> Displays the help system
   . . . .       object?   -> Display information about 'object'
   . . . .       exit/quit -> Exit
   . . . .
   . . . .   More info at https://www.frida.re/docs/home/
[Remote::Trebuchet]-> Java.perform(function () {
    console.log("[+] Frida Java runtime is working");

    const Activity = Java.use("android.app.Activity");

    Activity.onResume.implementation = function () {
        console.log("[+] Activity.onResume: " + this.getClass().getName());
        return this.onResume();
    };
});
[+] Frida Java runtime is working
[Remote::Trebuchet]-> exit

Thank you for using Frida!
```

如果能正常输出，说明 Java Runtime、进程注入和 Hook 基本正常。

## Frida 反检测

## 消除 frida:rpc 特征

源文件路径：frida-core/lib/interfaces/session.vala

把 frida:rpc 的核心特征字符串从“静态可见”变成“运行时生成”，从而绕过基于字符串特征的检测。

```lua
/**
 * 动态构造 "frida:rpc"
 *
 * @param quote 是否返回带引号的字符串：
 *               true  -> "\"frida:rpc\""
 *               false -> "frida:rpc"    
 */
public string getRpcStr(bool quote){
    string result = (string) GLib.Base64.decode((string) GLib.Base64.decode("Wm5KcFpHRTZjbkJq"));
    if(quote){
       return "\"" + result + "\"";
    }else{
       return result;
    }
}
```

替换点：

| 原始  | 修改后 |
| --- | --- |
| “frida:rpc” | getRpcStr(false) |
| ““frida:rpc”” | getRpcStr(true) |

[![word/media/image3.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a508b816b7d444d1.png)](data:image/png;base64,inline-86450B)

提交修改

```bash
git -C ~/frida/frida-core add lib/interfaces/session.vala
git -C ~/frida/frida-core commit -m "string frida rpc"
```

## 消除 frida-agent\*.so 文件名

源文件路径：frida-core/src/linux/linux-host-session.vala

消除 frida-agent\*.so 这一强特征文件名，用随机名替代，从而绕过基于文件名的检测。

agent 文件名随机化（UUID）

[![word/media/image4.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bc2f938e17c6ca92.png)](data:image/png;base64,inline-66066B)

```bash
git -C ~/frida/frida-core add src/linux/linux-host-session.vala
git -C ~/frida/frida-core commit -m "frida agent so randomize"
```

## 消除 frida_agent_main 符号

把 frida_agent_main 这个强特征导出符号彻底移除，并伪装成普通 main，同时批量抹除所有 symbol 中的 “frida” 字符串。

Frida 注入流程本质：

```
dlopen(frida-agent.so)
        ↓
dlsym("frida_agent_main")
        ↓
call(...)
```

vala 修改 = 改 dlsym 查找的名字

ELF 修改 = 改 symbol 实际名字

两者必须一致

### 1\. 修改 Vala

搜索 “frida_agent_main”，找到需要修改的 vala 文件

[![word/media/image5.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/677b3d4208e53ea2.png)](data:image/png;base64,inline-104466B)

修改入口函数名，把 frida_agent_main 改为 main；

[![word/media/image6.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/990d2083141ca8dc.png)](data:image/png;base64,inline-125094B)

### 2\. 修改 ELF

在 embed-agent.sh 同级目录下新建一个 python 脚本，用于批量抹除 frida-agent.so 中 所有 symbol 中的 “frida” 字符串。

obfuscate_agent_symbols.py

```typescript
import lief
import sys
import random
import os

def log_color(msg):
    print(f"\033[1;31;40m{msg}\033[0m")

if __name__ == "__main__":
    input_file = sys.argv[1]
    random_charset = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

    log_color(f"[*] Patch frida-agent: {input_file}")

    binary = lief.parse(input_file)

    if not binary:
        log_color(f"[*] Not elf, exit")
        exit()

    random_name = "".join(random.sample(random_charset, 5))
    log_color(f"[*] Patch `frida` to `{random_name}`")

    for symbol in binary.symbols:
        if symbol.name == "frida_agent_main":
            symbol.name = "main"

        if "frida" in symbol.name:
            symbol.name = symbol.name.replace("frida", random_name)

        if "FRIDA" in symbol.name:
            symbol.name = symbol.name.replace("FRIDA", random_name)

    binary.write(input_file)
```

在 agent.so 复制到最终嵌入目录后、加入最终资源列表前，调用 obfuscate_agent_symbols.py 进行符号混淆。

在 embed-agent.sh 开头增加脚本路径

```bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OBFUSCATE_SCRIPT="$SCRIPT_DIR/obfuscate_agent_symbols.py"

obfuscate_agent() {
    local agent_file="$1"

    if [ -s "$agent_file" ]; then
        echo "[*] Obfuscating agent: $agent_file"
        python3 "$OBFUSCATE_SCRIPT" "$agent_file" || {
            echo "[!] obfuscate_agent_symbols failed: $agent_file" >&2
            return 1
        }
        echo "[+] obfuscate_agent_symbols finished"
    fi
}
```

在 Linux / Android 分支中调用

原来的代码（以 64 位 Agent 为例）：

```bash
embedded_agent="$priv_dir/frida-agent-64.so"

if [ -f "$agent_modern" ]; then
    cp "$agent_modern" "$embedded_agent" || exit 1
    embedded_agents+=("$embedded_agent")
fi
```

修改为：

```bash
embedded_agent="$priv_dir/frida-agent-64.so"

if [ -f "$agent_modern" ]; then
    cp "$agent_modern" "$embedded_agent" || exit 1

    # Obfuscate agent symbols
    obfuscate_agent "$embedded_agent" || exit 1

    embedded_agents+=("$embedded_agent")
fi
```

32 位 Agent 同样处理：

```bash
embedded_agent="$priv_dir/frida-agent-32.so"

if [ -f "$agent_legacy" ]; then
    cp "$agent_legacy" "$embedded_agent" || exit 1

    # Obfuscate agent symbols
    obfuscate_agent "$embedded_agent" || exit 1

    embedded_agents+=("$embedded_agent")
fi
```

重新构建可以看到 Patch 日志

[![word/media/image7.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fa38af13aec9fd37.png)](data:image/png;base64,inline-167070B)

查看当前修改或新增的文件

```bash
cyrus@:~/frida$ git submodule foreach --recursive 'git status --short'
Entering 'frida-clr'
Entering 'frida-core'
 M src/agent-container.vala
 M src/darwin/darwin-host-session.vala
 M src/embed-agent.sh
 M src/linux/linux-host-session.vala
 M src/qnx/qnx-host-session.vala
 M src/windows/windows-host-session.vala
 M tests/test-agent.vala
 M tests/test-injector.vala
?? src/obfuscate_agent_symbols.py
Entering 'frida-gum'
Entering 'frida-node'
Entering 'frida-python'
Entering 'frida-qml'
Entering 'frida-swift'
Entering 'frida-tools'
Entering 'releng/meson'
```

提交修改

```bash
git -C ~/frida/frida-core add \
  src/agent-container.vala \
  src/darwin/darwin-host-session.vala \
  src/embed-agent.sh \
  src/linux/linux-host-session.vala \
  src/qnx/qnx-host-session.vala \
  src/windows/windows-host-session.vala \
  tests/test-agent.vala \
  tests/test-injector.vala \
  src/obfuscate_agent_symbols.py

git -C ~/frida/frida-core commit -m "symbol frida_agent_main to main"
```

## 抹除 gum-js-loop 线程名特征

通过修改 ELF 中的 “gum-js-loop” 字符串，间接改变 Frida 运行时线程名，从而绕过基于线程名的检测。

在 obfuscate_agent_symbols.py 中增加下面的代码：

```python
# thread gum_js_loop
random_name = "".join(random.sample(random_charset, 11))
log_color(f"[*] Patch `gum-js-loop` to `{random_name}`")
os.system(f"sed -b -i s/gum-js-loop/{random_name}/g {input_file}") # 把 gum-js-loop 替换成随机字符串
```

重新构建能看到 Patch `gum-js-loop` 的日志

[![word/media/image8.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/36da37e12f518921.png)](data:image/png;base64,inline-229290B)

提交修改

```bash
git -C ~/frida/frida-core add src/obfuscate_agent_symbols.py
git -C ~/frida/frida-core commit -m "thread gum_js_loop"
```

## 抹除 gmain 线程名特征

把 ELF 中所有 “gmain” 字符串替换为随机字符串。在 obfuscate_agent_symbols.py 中增加下面的代码：

```python
# thread gmain
random_name = "".join(random.sample(random_charset, 5))
log_color(f"[*] Patch `gmain` to `{random_name}`")
os.system(f"sed -b -i s/gmain/{random_name}/g {input_file}")
```

提交修改

```bash
git -C ~/frida/frida-core add src/obfuscate_agent_symbols.py
git -C ~/frida/frida-core commit -m "thread gmain"
```

## 抹除 gdbus 线程名特征

在整个 ELF 二进制中查找字符串 “gdbus”，并用随机字符串全局替换，从而隐藏线程/组件特征。

在 obfuscate_agent_symbols.py 中增加下面的代码：

```python
# thread gdbus
random_name = "".join(random.sample(random_charset, 5))
log_color(f"[*] Patch `gdbus` to `{random_name}`")
os.system(f"sed -b -i s/gdbus/{random_name}/g {input_file}")
```

提交修改

```bash
git -C ~/frida/frida-core add src/obfuscate_agent_symbols.py
git -C ~/frida/frida-core commit -m "thread gdbus"
```

## .rodata 字符串

通过在.rodata 段中定位 Frida 相关字符串，并用“等长反转字符串”覆盖，达到隐藏特征同时不破坏 ELF 结构的目的。

在 obfuscate_agent_symbols.py 增加一下代码

```python
all_patch_string = ["FridaScriptEngine", "GLib-GIO", "GDBusProxy", "GumScript"]
for section in binary.sections:
    if section.name != ".rodata":
        continue
    for patch_str in all_patch_string:
        addr_all = section.search_all(patch_str)
        for addr in addr_all:
            patch = [ord(n) for n in list(patch_str)[::-1]]
            log_color(f"[*] Patching section name={section.name} offset={hex(section.file_offset + addr)} orig:{patch_str} new:{''.join(list(patch_str)[::-1])}")
            binary.patch_address(section.file_offset + addr, patch)
```

最终效果大概如下：

```
FridaScriptEngine
↓
enignEtpircSadirF
```

重新编译
