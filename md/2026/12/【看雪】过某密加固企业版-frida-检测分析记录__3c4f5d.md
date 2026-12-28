---
title: 【看雪】过某密加固企业版 frida 检测分析记录
source: https://bbs.kanxue.com/thread-294060.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-28T16:24:36+08:00
trace_id: cb3e9893-ed9e-41da-9949-71a86296910c
content_hash: beefe21dce2b993f9f4ff99d4ca8a81f3d651b24f79e718329f2f03fa3837360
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
notion_page_id: 44475244-d011-812a-b904-fcb78b3b0b3f
ioc: null
---

本次测试为已获得合法授权的安全评估，目标为内部委托测试的移动应用。文中所有敏感数据均来自个人测试账号，未涉及任何真实第三方。请读者仅在授权范围内复现文中技术。本文只做技术原理分享，作者不承担任何违规测试导致的责任。

工作上遇到了对 apk 进行测试的场景，但是测试的 apk 有加固保护，所以接下来首先是对相关 apk 进行信息收集。这里采用了 https://github.com/moyuwa/ApkCheckPack 工具识别加固信息。日志显示如下，显示为爱加密企业版加固：

```bash
APK检测工具 - 扫描配置:
- 文件路径: .\***.apk
- 检测类型: ROOT(true) 模拟器(true) 反调试(true) 代理(true) SDK(true) 硬编码(false) 证书(true)
- 最大文件大小: 500 MB
- 递归扫描: true
---------------------------------------------------
正在扫描APK文件: .\***.apk

  - 加固特征扫描结果
    - 加固特征
      - Other   爱加密企业版 -> assets/ijiami.ajm
      - Sopath  爱加密 -> assets/ijm_lib/armeabi/libexec.so
      - Soname  爱加密 -> assets/ijm_lib/armeabi/libexecmain.so
      - Soname  爱加密 -> assets/ijm_lib/arm64-v8a/libexecmain.so
      - Soname  爱加密 -> assets/ijm_lib/x86/libexecmain.so
      - Soname  爱加密 -> assets/ijm_lib/x86_64/libexecmain.so
      - Soname  爱加密 -> assets/ijm_lib/armeabi/libexec.so
      - Soname  爱加密 -> assets/ijm_lib/arm64-v8a/libexec.so
      - Soname  爱加密 -> assets/ijm_lib/x86/libexec.so
      - Soname  爱加密 -> assets/ijm_lib/x86_64/libexec.so
      - Other   爱加密 -> assets/af.bin
      - Other   爱加密 -> assets/signed.bin
      - Other   爱加密 -> assets/ijiami.dat
      - Sopath  爱加密5代壳 -> assets/libijmDataEncryption.so
      - Soname  爱加密5代壳 -> assets/libijmDataEncryption.so
      - Other   爱加密5代壳 -> assets/IJMDal.Data
```

通过 jadx 打开也能看见加固的痕迹，反编译出来的类只有一个 shell 相关的文件。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0db3763351a0f066.webp)

在研究的时候刷到了 [某密企业版加固反调试与VMP分析 - 吾爱破解 - 52pojie.cn](https://www.52pojie.cn/forum.php?mod=viewthread&tid=2093062&highlight=%C4%B3%C3%DC#54849456_%E5%8F%8D%E8%B0%83%E8%AF%95%E5%88%86%E6%9E%90-libexec.so) 这篇帖子，想着应该能对我们提供一点思路和帮助。结果在我自己这个环境中测试发现，有部分内容和帖子中对应不上，想来是加固的版本或者别的相关版本没有对应上，这里记录我自己的测试思路。

结合网上搜索到的一些信息，我们要分析的基本上就是 libexec.so 和 libexecmain.so。在 dump so 之前，那么我们先尝试 hook dlopen 并 dump so。先尝试 hook dlopen 查看一下哪里存在问题：

```javascript
const TARGET_LIBS = ["libexecmain.so", "libexec.so"];
const t0 = Date.now();
function ts() { return "t+" + (Date.now() - t0) + "ms"; }

function dump_so(path, pkg) {
    let m = null;
    try { m = Process.getModuleByName(path.split("/").pop()); } catch (e) { console.log(ts() + " [!] " + e); return; }
    console.log("[name]:", m.name);
    console.log("[base]:", m.base);
    console.log("[size]:", ptr(m.size));
    console.log("[path]:", m.path);
    const out = "/data/data/" + pkg + "/files/" + m.name + "_" + m.base + "_" + ptr(m.size) + ".so";
    const buf = m.base.readByteArray(m.size);
    const f = new File(out, "wb");
    f.write(buf); f.flush(); f.close();
    console.log("[dump]:", out);
}

const p = Module.findExportByName(null, "android_dlopen_ext");
if (p) Interceptor.attach(p, {
    onEnter(args) {
        try { this.path = args[0].isNull() ? "" : args[0].readCString(); } catch (e) { this.path = "?"; }
        this.isTarget = TARGET_LIBS.some(n => this.path.indexOf(n) >= 0);
        if (this.isTarget) console.log(ts() + " [dlopen:enter] " + this.path);
    },
    onLeave(retval) {
        if (!this.isTarget || retval.isNull()) return;
        console.log(ts() + " [dlopen:leave] " + this.path + " ret=" + retval);
        dump_so(this.path, "com.example.app");
    }
});
console.log(ts() + " [+] hooked android_dlopen_ext @ " + p);
```

然而回显日志显示，虽然能成功打印出 so 的相关信息，但是无法成功 dump so 文件，代码在 dump 的操作之前就被 kill 了。说明是存在 frida 检测的，并且逻辑应该就存在在 libexec.so 里面。不过也没关系，这里已经给出了地址，我们 dump 这个地址的数据就可以了。

```bash
[*] spawned pid=31074
t+1ms [+] android_dlopen_ext founded
t+1ms [+] hooked android_dlopen_ext @ 0x7c99504fb8
[*] resumed; waiting...
t+59ms [dlopen:enter] /data/user/0/***/files/libexec.so
t+70ms [dlopen:leave] /data/user/0/***/files/libexec.so ret=0xa2aeed3efb5cb751
[name]: libexec.so
[base]: 0x7bf9916000
[size]: 0x128000
[path]: /data/data/***/files/libexec.so
[!] session detached at t+580ms: ('process-terminated', None)
```

至于为什么 dump 会失败，这里询问了一下 ai，ai 说看到日志时，spawn 的那个 PID 31074 早就已经死了，所以正确的做法应该是在 onLeave 里通知 Python，Python 立刻执行 dump 操作。把原来的脚本修改为，在 Onleave 的时候发送 SIGSTOP 冻结进程，然后 dump 出内存镜像：

```javascript
"use strict";

const TARGET_SO = "__TARGET_SO__";
const t0 = Date.now();
const ts = () => "t+" + (Date.now() - t0) + "ms";
const kill = new NativeFunction(Module.findExportByName(null, "kill"), "int", ["int", "int"]);
const p = Module.findExportByName(null, "android_dlopen_ext");

Interceptor.attach(p, {
    onEnter(args) {
        try { this.path = args[0].isNull() ? "" : args[0].readCString(); } catch (e) { this.path = "?"; }
        this.hit = this.path.split("/").pop() === TARGET_SO;
        if (this.hit) console.log(ts() + " [dlopen:enter] " + this.path);
    },
    onLeave(retval) {
        if (this.hit && !retval.isNull()) kill(Process.id, 19); // SIGSTOP
    }
});
console.log(ts() + " [+] hooked android_dlopen_ext @ " + p + " target=" + TARGET_SO);
```

```python
import os, re, struct, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
ADB = r"C:\work\tools\platform-tools\adb.exe"
TARGET = sys.argv[1] if len(sys.argv) > 1 else "libexec.so"
OUT = os.path.join(HERE, "out")

def sh(cmd, timeout=20):
    p = subprocess.run([ADB, "shell", "su -c '%s'" % cmd.replace("'", "'\\''")],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout)
    return p.stdout.decode("utf-8", "replace").strip()

def dd_mem(pid, start, pages):
    cmd = "su -c 'dd if=/proc/%d/mem bs=4096 skip=%d count=%d 2>/dev/null'" % (pid, start // 4096, pages)
    return subprocess.run([ADB, "exec-out", cmd], stdout=subprocess.PIPE, timeout=30).stdout

def wait_stopped(pid, timeout=10):
    deadline = time.time() + timeout
    while time.time() < deadline:
        out = sh("cat /proc/%d/status" % pid)
        if re.search(r"^State:\s*[Tt]", out, re.M):
            return True
        if not out:
            return False
        time.sleep(0.01)
    return False

def build_elf(img):
    h = bytearray(img)
    struct.pack_into("<4sBBBBB7s", h, 0, b"\x7fELF", 2, 1, 1, 0, 0, b"\0" * 7)
    struct.pack_into("<HHIQQQIHHHHHH", h, 16, 3, 0xB7, 1, 0, 0x40, 0, 0, 0x40, 0x38, 1, 0, 0, 0)
    struct.pack_into("<IIQQQQQQ", h, 0x40, 1, 7, 0, 0, 0, len(img), len(img), 0x1000)
    return bytes(h)

def dump(pid):
    regs = []
    for line in sh("cat /proc/%d/maps" % pid).splitlines():
        a = line.split()
        if len(a) < 5:
            continue
        s, e = (int(x, 16) for x in a[0].split("-"))
        regs.append((s, e, a[1], a[5] if len(a) > 5 else ""))
    named = [r for r in regs if r[3].split("/")[-1] == TARGET]
    base, end = min(r[0] for r in named), max(r[1] for r in named)
    sel = [r for r in regs if "r" in r[2] and r[0] < end and r[1] > base]
    print("[*] %s base=%#x size=%#x regions=%d" % (TARGET, base, end - base, len(sel)))
    img = bytearray(end - base)
    for i, (s, e, perm, name) in enumerate(sel):
        b = dd_mem(pid, s, (e - s) // 4096)
        print("  [part %d] %#x-%#x %s %s -> %d" % (i, s, e, perm, name or "<anon>", len(b)))
        img[s - base:s - base + len(b)] = b
    os.makedirs(OUT, exist_ok=True)
    mem, elf = os.path.join(OUT, "libexec_mem.bin"), os.path.join(OUT, "libexec_mem.elf")
    open(mem, "wb").write(img)
    open(elf, "wb").write(build_elf(img))
    print("[+] saved %s (%d bytes = %#x)" % (mem, len(img), len(img)))
    print("[+] saved %s" % elf)
```

```powershell
[*] target=libexec.so
[*] spawned pid=26819
t+1ms [+] hooked android_dlopen_ext @ 0x7c99504fb8 target=libexec.so
[*] resumed; waiting libexec.so State=T ...
t+63ms [dlopen:enter] /data/user/0/com.example.app/files/libexec.so
[*] pid=26819 State=T
[*] libexec.so base=0x7bf980e000 size=0x126000 regions=4
  [part 0] 0x7bf980e000-0x7bf9854000 r-xp /data/data/com.example.app/files/libexec.so -> 286720
  [part 1] 0x7bf9854000-0x7bf990a000 r-xp <anon> -> 745472
  [part 2] 0x7bf990a000-0x7bf9912000 r--p /data/data/com.example.app/files/libexec.so -> 32768
  [part 3] 0x7bf9912000-0x7bf9934000 rw-p /data/data/com.example.app/files/libexec.so -> 139264
[+] saved C:\work\frida_bypass_stages\01_initial_thread_trace\external_so_dump\out\libexec_mem.bin (1204224 bytes = 0x126000)
[+] saved C:\work\frida_bypass_stages\01_initial_thread_trace\external_so_dump\out\libexec_mem.elf
[*] kill -9 26819
[!] detached t+1223ms: ('application-requested', None)
```

将 dump 下来的 bin 修补成 elf，就可以拖到 ida 中分析了。不过在继续分析之前，需要补充一下关于一些基本的反 frida 调试的信息。目前来说，反 frida 调试的一种常见思路是创建后台 watchdog 线程持续检测，线程创建常见用 pthread_create 这个函数，但是壳也可能绕过 libc，用 inline clone 创建，这个下文会提到。如果单线程或者只在初始化时同步检查 frida 调试的话，往往存在很多问题，比如：

-   检查完之后再被 attach，就不会被发现；
-   主线程可能卡在业务逻辑里，无法持续监控；
-   单一的 kill 点很容易被 hook 掉。

所以壳会创建一个或多个后台检测线程、watchdog 来持续检查进程状态。那过掉 frida 检测的一个重要手法就是找到这些监控线程的创建点，hook 这些地方让他们返回检测失败的信息，就能够保活主线程，防止被 kill。所以我们接下来尝试定位 pthread_create。当然，不止这一个函数可以创建线程，其余的比如 libc 的 clone 也可以做到。

我们尝试对常见的系统调用进行 hook，看看有没有什么关键信息。

```javascript
let libexecLo = null, libexecHi = null;
function inLibexec(addr) {
    if (!libexecLo) return false;
    try { return addr.compare(libexecLo) >= 0 && addr.compare(libexecHi) < 0; }
    catch (e) { return false; }
}

function hook(name, tag, make) {
    const p = Module.findExportByName(null, name);
    if (!p) return;
    Interceptor.attach(p, {
        onEnter: function (args) {
            if (!inLibexec(this.returnAddress)) return;
            log(tag, "caller=" + modinfo(this.returnAddress) + " " + make(args));
        }
    });
}

hook("__system_property_get", "PROP", function (a) { return "name=" + cstr(a[0], 80); });
hook("__open_2", "OPEN", function (a) { return "path=" + cstr(a[0], 100); });
hook("read", "READ", function (a) { return "fd=" + a[0] + " n=" + a[2]; });
hook("pthread_create", "PTHREAD", function (a) { return "start=" + modinfo(a[2]); });
hook("kill", "KILL", function (a) { return "pid=" + a[0] + " sig=" + a[1]; });
hook("exit", "EXIT", function (a) { return "code=" + a[0]; });
hook("clone", "CLONE", function (a) { return "flags=" + a[0]; });

const ds = Module.findExportByName(null, "dlsym");
if (ds) Interceptor.attach(ds, {
    onEnter: function (args) {
        try { this.sym = args[1].isNull() ? "" : args[1].readCString(); } catch (e) { this.sym = "?"; }
        this.caller = this.returnAddress;
        if (!libexecLo) {
            try {
                const cm = Process.findModuleByAddress(this.caller);
                if (cm && cm.name === "libexec.so") {
                    libexecLo = cm.base;
                    libexecHi = cm.base.add(cm.size);
                }
            } catch (e) {}
        }
        if (inLibexec(this.caller)) {
            log("DLSYM", "enter sym=" + this.sym + " caller=" + modinfo(this.caller));
        }
    },
    onLeave: function (rv) {
        if (this.sym === "pthread_create" && inLibexec(this.caller)) {
            log("DLSYM", "leave sym=pthread_create ret=" + rv);
        }
    }
});

const dl = Module.findExportByName(null, "android_dlopen_ext");
if (dl) Interceptor.attach(dl, {
    onEnter: function (args) {
        try { this.path = args[0].isNull() ? "" : args[0].readCString(); } catch (e) { this.path = "?"; }
        this.hit = this.path.indexOf("libexec") >= 0;
        if (this.hit) log("DLOPEN", "enter " + this.path);
    },
    onLeave: function (rv) {
        if (this.hit) log("DLOPEN", "leave " + this.path);
    }
});

log("READY", "04 trace syscalls: expect property/cmdline reads + dlsym(pthread_create), no libc kill/exit/clone");
```

```bash
[runner] spawn pid=19749 script=steps\04_trace_syscalls.js
t+00005ms [READY] 04 trace syscalls: expect property/cmdline reads + dlsym(pthread_create), no libc kill/exit/clone
[runner] resumed; waiting 3s
t+00076ms [DLOPEN] enter /data/user/0/com.example.app/files/libexec.so
t+00085ms [DLSYM] enter sym=__system_property_get caller=libexec.so+0x483a0
t+00086ms [PROP] caller=libexec.so+0x483c0 name=ro.build.version.sdk
t+00087ms [PROP] caller=libexec.so+0xeae38 name=ro.build.version.sdk
t+00088ms [OPEN] caller=libexec.so+0x47a40 path=/proc/self/cmdline
t+00089ms [READ] caller=libexec.so+0x47a5c fd=0x35 n=0xff
t+00089ms [PROP] caller=libexec.so+0x48714 name=ro.yunos.version
t+00090ms [PROP] caller=libexec.so+0x487a4 name=ro.yunos.hardware
t+00091ms [DLSYM] enter sym=pthread_create caller=libexec.so+0xeb810
t+00091ms [DLSYM] leave sym=pthread_create ret=0x7c991aabf8
t+00092ms [PROP] caller=libexec.so+0x48c10 name=hw_sc.build.os.releasetype
t+00093ms [PROP] caller=libexec.so+0x48c60 name=hw_sc.build.platform.version
t+00094ms [PROP] caller=libexec.so+0x48cec name=hw_sc.anco.enable
t+00094ms [PROP] caller=libexec.so+0xeba8c name=ro.build.version.emui
t+00096ms [DLSYM] enter sym=sigaction64 caller=libexec.so+0x4f4f8
t+00096ms [DLSYM] enter sym=sigprocmask64 caller=libexec.so+0x4f510
t+00099ms [DLOPEN] leave /data/user/0/com.example.app/files/libexec.so
[runner] detached t+603ms reason=process-terminated
[runner] t+1s pidof=19777 alive=no
[runner] result spawned_pid=19749 alive_after_timeout=no detached=process-terminated
```

发现 libexec.so 的确解析了 pthread_create 的地址，但是后面没有任何 pthread_create caller=libexec.so+... 相关的进一步调用逻辑，脚本里面还有对 libc 的 clone 的 hook，也没有相关的结果。这里没什么办法，只能通过静态分析 dump 出来的 libexec.so 里搜索一下看看有没有相关的信息了。

不过茫茫大海里怎么查找呢，突然在一篇文章里看到了似乎存在通过 svc 直接调用系统调用，通过内核完成 clone、kill 这些操作绕过反调试的方式，于是转变思路往这些地方查看。我们尝试在反汇编里面查询 svc 机器码和相关的系统调用号。用 ida python 搜索一下。

```python
d = open(r"C:\work\frida_bypass_stages\01_initial_thread_trace\external_so_dump\out\libexec_mem.bin", "rb").read()
pat = b"\x01\x00\x00\xd4"
idx = []
pos = 0
while True:
    i = d.find(pat, pos)
    if i < 0:
        break
    idx.append(i)
    pos = i + 1
print(len(idx), [hex(i) for i in idx[:80]])
```

当时搜到 202 个 svc #0 候选调用，其中不乏关于 kill/exit 这些终止线程的操作。为了进一步定位，我们继续查询系统调用号是什么。比如 clone 的系统调用号就是 0xdc。

```css
svc count 202 ['0x4975', '0x25da1', ..., '0x478e4', '0x478fc', '0x47c50', ..., '0x65244', ...]
```

走运的是，通过筛选，发现只有一个系统调用用了这个 clone！那么大概率这个位置就是我们需要的突破口了。我们定位到地址 00000000000478E0。这个函数属于 sub_47880 由于 ida 识别有点问题，这个函数需要重建一下。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3170dee137220757.webp)

对 sub_47880 追踪引用，来到了 sub_47950。这个函数的作用是返回一个线程 API 表，它分配 16 字节（malloc(16)）并返回两个函数指针。

从返回结构看，这是两套线程创建实现，调用方拿到这个结构后可以按需要选用其中一个：

-   pthread_create -> 走 libc，正常线程
-   sub_47880 -> 自己 mmap + clone，绕开 libc

而在我们的样本中，显然是解析到了第一个的地址，但是还是选择使用了第二种 svc 的方式。这和我们之前 frida 看到的日志刚好相吻合。并且对 sub_47880 分析，其实就是通过系统调用的方式，自实现了一种 pthread_create 的方法。我们先对这个 clone hook 一下，看看后续什么情况。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ccf29bae05685a3f.webp)

```php
unsigned __int64 __fastcall sub_47880(__int64 a1, __int64 a2, __int64 a3, __int64 a4)
{
  __int64 v6; // x0
  void *v7; // x5
  void *v8; // x6
  __int64 v9; // x19
  unsigned __int64 result; // x0
  void *v11; // x0
  void *v12; // x1
  void *v13; // x2
  void *v14; // x3
  void *v15; // x4
  void *v16; // x5
  void *v17; // x6
  __int64 (__fastcall *v18)(__int64, _QWORD, _QWORD, _QWORD, _QWORD); // [xsp-10h] [xbp-10h]
  __int64 v19; // [xsp-8h] [xbp-8h]

  v6 = sub_F8450(a1: 0, a2: 0x800000, a3: 3, a4: 131106, a5: 0xFFFFFFFFLL, a6: 0);
  if ( v6 == -1 )
  {
    sub_F8470(mmap: aMmap_0);                   // "mmap"
  }
  else
  {
    v9 = v6;
    *(v6 + 8388592) = a3;
    *(v6 + 8388600) = a4;
    result = linux_eabi_syscall(220, &loc_50F10 + 1, (v6 + 8388592), nullptr, nullptr, nullptr, v7, v8);
    if ( result == 0 )
    {
      v11 = v18(a1: v19, a2: v18, a3: 0, a4: 0, a5: 0);
      result = linux_eabi_syscall(93, v11, v12, v13, v14, v15, v16, v17);
    }
    if ( result < 0xFFFFFFFFFFFFF001LL )
    {
      if ( result != -1 )
        return result;
    }
    else
    {
      *sub_F8430(a1: result) = -result;
    }
    sub_F8460(a1: v9, a2: 0x800000);
  }
  return 0xFFFFFFFFLL;
}
```

hook 脚本如下：

```javascript
const P = makePatcher();
let base = null, traps = 0;

Process.setExceptionHandler(function (d) {
    const ctx = d.context, pc = ctx.pc;
    if (d.type !== "illegal-instruction" && d.type !== "breakpoint") {
        let off = "?";
        try { if (base) off = "0x" + pc.sub(base).toString(16); } catch (e) {}
        log("EXC", "type=" + d.type + " off=" + off + " tid=" + Process.getCurrentThreadId());
        return false;
    }
    traps++;
    let off = "?";
    try { if (base) off = "0x" + pc.sub(base).toString(16); } catch (e) {}
    log("TRAP", "#" + traps + " off=" + off + " x8=" + ctx.x8 + " x0=" + ctx.x0 +
        " x1=" + ctx.x1 + " tid=" + Process.getCurrentThreadId() + " lr=" + modinfo(ctx.lr));
    if (off === "0x478e4") {
        ctx.x0 = ptr(-1);   // 模拟 clone 返回失败
        ctx.pc = pc.add(4); // 跳过 udf
        log("TRAP", "clone -> fake fail (x0=-1, pc+=4)");
        return true;
    }
    return false;
});

let done = false;
const ds = Module.findExportByName(null, "dlsym");
if (ds) Interceptor.attach(ds, {
    onEnter: function () {
        if (done) return;
        let cm = null;
        try { cm = Process.findModuleByAddress(this.returnAddress); } catch (e) {}
        if (!cm || cm.name !== "libexec.so") return;
        done = true;
        base = cm.base;
        P.patch(cm.base, 0x478e4, P.udf);
        log("PATCH", "0x478e4 clone svc -> udf; base=" + cm.base);
    }
});

const dl = Module.findExportByName(null, "android_dlopen_ext");
if (dl) Interceptor.attach(dl, {
    onEnter: function (args) {
        try { this.path = args[0].isNull() ? "" : args[0].readCString(); } catch (e) { this.path = "?"; }
        this.hit = this.path.indexOf("libexec") >= 0;
        if (this.hit) log("DLOPEN", "enter " + this.path);
    },
    onLeave: function (rv) {
        if (this.hit) log("DLOPEN", "leave " + this.path);
    }
});

log("READY", "06 clone trap only: expect clone fake-fail, libexecmain load, then still process-terminated");
```

hook 后的日志如下，clone 已经成功拦掉了，但进程还是没有继续存活。不过注意到这里 trap 返回的 tid 是主线程的 id，那说明我们可能是成功在检测线程前断下了。这也说明下一个被 kill 的地方可能就在主线程里面了。

```bash
[runner] spawn pid=20030 script=steps\06_clone_trap_only_fail.js
t+00002ms [READY] 06 clone trap only: expect clone fake-fail, libexecmain load, then still process-terminated
[runner] resumed; waiting 3s
t+00064ms [DLOPEN] enter /data/user/0/com.example.app/files/libexec.so
t+00072ms [PATCH] 0x478e4 clone svc -> udf; base=0x7bf9812000
t+00074ms [TRAP] #1 off=0x478e4 x8=0xdc x0=0x50f11 x1=0x7bf9411ff0 tid=20030 lr=libexec.so+0x478b8
t+00074ms [TRAP] clone -> fake fail (x0=-1, pc+=4)
t+00074ms [DLOPEN] leave /data/user/0/com.example.app/files/libexec.so
t+00077ms [DLOPEN] enter /data/user/0/com.example.app/files/libexecmain.so
t+00083ms [DLOPEN] leave /data/user/0/com.example.app/files/libexecmain.so
[runner] detached t+610ms reason=process-terminated
[runner] t+1s pidof=20067 alive=no
[runner] result spawned_pid=20030 alive_after_timeout=no detached=process-terminated
```

那接下来应该怎么办，这里寻求 ai 的帮助，ai 给出的方案是把所有的 inline kill 和 exit evc 都改成 udf 指令来跟踪 trap。属于是无奈之举了，这个样本里面放了太多的 svc 调用，一个个排查太过费劲。

```javascript
const P = makePatcher();
const exitStub = P.exitStub();
let base = null, traps = 0;

Process.setExceptionHandler(function (d) {
    const ctx = d.context, pc = ctx.pc;
    let off = "?";
    try { if (base) off = "0x" + pc.sub(base).toString(16); } catch (e) {}

    if (d.type !== "illegal-instruction" && d.type !== "breakpoint") {
        log("EXC", "type=" + d.type + " off=" + off + " tid=" + Process.getCurrentThreadId() +
            " lr=" + modinfo(ctx.lr));
        return false;
    }

    traps++;
    log("TRAP", "#" + traps + " off=" + off + " x8=" + ctx.x8 + " x0=" + ctx.x0 +
        " x1=" + ctx.x1 + " tid=" + Process.getCurrentThreadId() + " lr=" + modinfo(ctx.lr));

    if (off === "0x47d7c") {
        log("TRAP", "worker kill -> exit only this thread (0x47d6c clear NOT fixed)");
        ctx.pc = exitStub;
        return true;
    }
    return false;
});

let done = false;
const ds = Module.findExportByName(null, "dlsym");
if (ds) Interceptor.attach(ds, {
    onEnter: function () {
        if (done) return;
        let cm = null;
        try { cm = Process.findModuleByAddress(this.returnAddress); } catch (e) {}
        if (!cm || cm.name !== "libexec.so") return;
        done = true;
        base = cm.base;
        const r = P.patchMany(base, KILL_SVCS, P.udf);
        log("PATCH", "all kill/exit svc -> udf: patched=" + r.patched + "/" + KILL_SVCS.length +
            " pages=" + r.pages + "; base=" + base);
    }
});

const dl = Module.findExportByName(null, "android_dlopen_ext");
if (dl) Interceptor.attach(dl, {
    onEnter: function (args) {
        try { this.path = args[0].isNull() ? "" : args[0].readCString(); } catch (e) { this.path = "?"; }
        this.hit = this.path.indexOf("libexec") >= 0;
        if (this.hit) log("DLOPEN", "enter " + this.path);
    },
    onLeave: function (rv) {
        if (this.hit) log("DLOPEN", "leave " + this.path);
    }
});

log("READY", "06 kill trap bt-fail: patch all 96 kill/exit svc; expect TRAP #1 worker 0x47d7c, then EXC access-violation off=0x47bdc on main");
```

```bash
[runner] spawn pid=24514 script=steps\06_kill_trap_bt_fail.js
t+00002ms [READY] 06 kill trap bt-fail: patch all 96 kill/exit svc; expect TRAP #1 worker 0x47d7c, then EXC access-violation off=0x47bdc on main
[runner] resumed; waiting 3s
t+00067ms [DLOPEN] enter /data/user/0/com.example.app/files/libexec.so
t+00077ms [PATCH] all kill/exit svc -> udf: patched=96/96 pages=21; base=0x7bf9803000
t+00081ms [DLOPEN] leave /data/user/0/com.example.app/files/libexec.so
t+00084ms [TRAP] #1 off=0x47d7c x8=0x81 x0=0x5fc2 x1=0x9 tid=24540 lr=libexec.so+0x641cc
t+00085ms [EXC] type=access-violation off=0x47bdc tid=24514 lr=libexec.so+0x47bd8
[runner] detached t+719ms reason=process-terminated detail=Crash(pid=24514, process_name=".example.app", summary="Bad access due to invalid addres
[runner] t+1s pidof=- alive=no
[runner] result spawned_pid=24514 alive_after_timeout=no detached=process-terminated
```

注意到这里的 `t+00084ms [TRAP] #1 off=0x47d7c x8=0x81 x0=0x5fc2 x1=0x9 tid=24540 lr=libexec.so+0x641cc` 返回的参数：

-   x8=0x81：NR_kill
-   x0=0x5fc2：要 kill 的 PID，正好等于 spawned PID 24514
-   x1=0x9：SIGKILL
-   tid=24540：和启动的主线程 id 不同，不等于 24514，所以是 worker 线程

说明 worker 线程在 libexec.so+0x47d7c 准备执行 kill(24514, SIGKILL)，触发了我们设置的 trap。正常来说，按照我们的代码：

```javascript
if (off === "0x47d7c") {
    log("TRAP", "worker kill -> exit only this thread (0x47d6c clear NOT fixed)");
    ctx.pc = exitStub;
    return true;
}
```

脚本中会打印日志并正常退出，但是我们发现下一行日志是 `t+00085ms [EXC] type=access-violation off=0x47bdc tid=24514 lr=libexec.so+0x47bd8` ：

-   type=access-violation：访问了非法/不可读地址，段错误
-   off=0x47bdc：出错的偏移地址
-   tid=24514：主线程
-   lr=libexec.so+0x47bd8：返回地址

也就是说明，worker 线程已经退出了，但是在主线程中遇到了非法的崩溃。这是为什么，我们查看这个地址附近的代码，正常流程中，worker 线程会清空 off_106BA0 这个地址的指针，然后执行 kill(pid, SIGKILL) 把整个进程杀掉。

```yaml
0x47d6c: str xzr, [x20, #0xba0]   ; off_106BA0 = NULL
0x47d70: mov x0, x19              ; pid
0x47d74: mov w1, #9               ; SIGKILL
0x47d78: mov x8, #0x81            ; __NR_kill
0x47d7c: svc #0                   ; kill(pid, 9)
```

但是如果我们把 svc 改了，虽然这个进程没有退出，但是 off_106BA0 地址的数据依然被清空了，主线程读到这个地址就会奔溃。所以我们要对写的脚本修改一下，保留这个地址上的数据。

```javascript
// 把 str xzr,[x20,#0xba0] 改成 nop
P.patch(base, 0x47d6c, P.nop);

// 在第一次 dlsym 时保存 off_106BA0 原值
saved106ba0 = base.add(0x106ba0).readPointer();

// worker trap 时恢复
if (off === "0x47d7c") {
    try { if (saved106ba0) base.add(0x106ba0).writePointer(saved106ba0); } catch (e) {}
    ctx.pc = exitStub;
    return true;
}
```

修改之后我们再运行脚本，就能看到新的日志成功出现了，这一次就出现了 trap 2 相关的信息了。我们继续分析新增的事件。

```bash
[runner] spawn pid=25299 script=steps\06_kill_trap_worker_to_main.js
t+00002ms [READY] 06 kill trap worker->main: patch all 96 kill/exit svc + NOP 0x47d6c; expect TRAP #1 worker 0x47d7c, libexecmain load, TRAP #2 main 0x7beb8
[runner] resumed; waiting 3s
t+00073ms [DLOPEN] enter /data/user/0/com.example.app/files/libexec.so
t+00083ms [PATCH] 0x47d6c NOP; kill/exit svc -> udf: patched=96/96 pages=21; base=0x7bf980f000 saved_off_106BA0=0x7bf99347a0
t+00087ms [DLOPEN] leave /data/user/0/com.example.app/files/libexec.so
t+00091ms [TRAP] #1 off=0x47d7c x8=0x81 x0=0x62d3 x1=0x9 tid=25325 lr=libexec.so+0x641cc
t+00091ms [TRAP] worker kill -> restore off_106BA0 + thread exit; main continues
t+00092ms [DLOPEN] enter /data/user/0/com.example.app/files/libexecmain.so
t+00097ms [DLOPEN] leave /data/user/0/com.example.app/files/libexecmain.so
t+00118ms [TRAP] #2 off=0x7beb8 x8=0x81 x0=0x62d3 x1=0x9 tid=25299 lr=libexec.so+0x7ab74
t+00118ms [TRAP] main kill helper -> stop here (return false, let default SIGILL terminate)
[runner] detached t+760ms reason=process-terminated detail=Crash(pid=25299, process_name=".example.app", summary="Illegal instruction", report=<11
[runner] t+1s pidof=- alive=no
[runner] result spawned_pid=25299 alive_after_timeout=no detached=process-terminated
```

`t+00092ms [DLOPEN] enter /data/user/0/com.example.app/files/libexecmain.so` `t+00097ms [DLOPEN] leave /data/user/0/com.example.app/files/libexecmain.so` 从这里看到进入了新的 so，这是一个很大的突破点了。继续看第二个 trap `t+00118ms [TRAP] #2 off=0x7beb8 x8=0x81 x0=0x62d3 x1=0x9 tid=25299 lr=libexec.so+0x7ab74` ：

-   off=0x7beb8：主线程 kill helper 内部的 svc #0
-   x8=0x81：NR_kill
-   x0=0x62d3：目标 PID 25299
-   tid=25299：主线程
-   lr=libexec.so+0x7ab74：返回地址

看一下这个地址的反汇编，发现就是调用了一个函数，这个函数内部就存在 svc 终止进程。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8142c8abf35fb4a2.webp)

好的那么我们现在的思路就变成：阻止之前的 clone 的线程内部的检测机制，并绕过这个点位的主线程检测机制。对于 clone 线程的处理我们上面已经通过修改 udf 和异常处理实现了，对于这里的函数调用，我们只需要修改函数返回值，把 blr x9 直接改成 mov w0,#0，给下方的 tst 指令检测即可。修补后发现进程能存活了，大功告成！

```bash
[runner] spawn pid=20581 script=steps\08_bypass_min.js
t+00002ms [READY] 08 bypass_min: expect [BYPASS] installed, clone blocked, alive at t+8s, detached=application-requested
[runner] resumed; waiting 8s
t+00066ms [DLOPEN] enter /data/user/0/com.example.app/files/libexec.so
t+00074ms [BYPASS] installed base=0x7bf980d000 patch1=0x478e4(clone->udf) patch2=0x7ab70(blr->mov w0,#0)
t+00075ms [TRAP] clone blocked #1 off=0x478e4 x8=0xdc x0=0x50f11 -> fake fail
t+00075ms [DLOPEN] leave /data/user/0/com.example.app/files/libexec.so
t+00078ms [DLOPEN] enter /data/user/0/com.example.app/files/libexecmain.so
t+00084ms [DLOPEN] leave /data/user/0/com.example.app/files/libexecmain.so
[runner] t+1s pidof=20581 alive=yes
[runner] t+2s pidof=20581 alive=yes
[runner] t+3s pidof=20581 20747 alive=yes
[runner] t+4s pidof=20581 20747 alive=yes
[runner] t+5s pidof=20581 alive=yes
[runner] t+6s pidof=20581 alive=yes
[runner] t+7s pidof=20581 alive=yes
[runner] t+8s pidof=20581 alive=yes
[runner] detached t+8931ms reason=application-requested
[runner] result spawned_pid=20581 alive_after_timeout=yes detached=application-requested
```

这次分析的和写作的过程都使用了 ai 模型帮助，代码也让 ai 整理过了，个人水平有限可能存在很多不足的地方，还请各位师傅谅解。这次是出于学习的目的分析的，也学到了很多知识，现在也算是和大家分享分享哈哈。

参考连接：

1.  [某密企业版加固反调试与VMP分析 - 吾爱破解 - 52pojie.cn](https://www.52pojie.cn/forum.php?mod=viewthread&tid=2093062&highlight=%C4%B3%C3%DC#54849456_%E5%8F%8D%E8%B0%83%E8%AF%95%E5%88%86%E6%9E%90-libexec.so)
2.  [\[原创\]某加固简单分析记录-Android安全-看雪安全社区｜专业技术交流与安全研究论坛](https://bbs.kanxue.com/thread-291935.htm)
3.  [绕过App某加密企业版加固Frida检测 · 先知社区](https://xz.aliyun.com/news/16425)
4.  [\[原创\]某加固最新版frida检测绕过-trace一把嗦(续)-Android安全-看雪安全社区｜专业技术交流与安全研究论坛](https://bbs.kanxue.com/thread-292208.htm#msg_header_h2_0)

## 附件

- [libexec_mem.elf](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/92bf3140de99ed23.elf) （1.15MB，0次下载）
