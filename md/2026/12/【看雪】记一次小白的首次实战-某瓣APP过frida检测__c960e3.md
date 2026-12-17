---
title: 【看雪】记一次小白的首次实战 某瓣APP过frida检测
source: https://bbs.kanxue.com/thread-293930.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-17T22:32:58+08:00
trace_id: a3553d53-e221-4775-85cf-840492071b54
content_hash: 082da93e865f43f753230cf34926f30f174f980716e7bfad09b303037493295f
status: synced
tags:
  - 看雪
  - Android逆向
  - Frida
series: null
feed_source: 看雪·Android安全
ai_summary: 某瓣 7.129.0 通过 libnesec.so 多线程轮询检测 Frida；dump 并修复该 so 后，hook 0x8FD1C 返回 1 即可绕过。
ai_summary_style: key-points
images_status:
  total: 7
  succeeded: 0
  failed_urls:
    - image-20261217093537399.png
    - image-20261217093610642.png
    - image-20261217124656212.png
    - image-20261217124719379.png
    - image-20261217124946269.png
    - image-20261217144945458.png
    - image-20261217213720036.png
notion_page_id: 43975244-d011-81c0-9f97-ee8cb6c9969f
ioc:
  cves: []
  cwes: []
  hashes:
    - f6cc5d2d702265511937b56460b37693
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 某瓣 7.129.0 通过 libnesec.so 多线程轮询检测 Frida；dump 并修复该 so 后，hook 0x8FD1C 返回 1 即可绕过。
> 
> - **闪退定位：** 在 spawn 后 2~3 秒退出；dlopen 遍历显示 libnesec.so 最先加载，耗时 24ms；用 pthread_create 验证检测另起线程，强行返回 0 会触发 invalid pthread_t 崩溃。
> - **脱壳修复：** 用 Frida RPC 按模块基址合并可读段进行 dump，再用 sofixer 修复；需手动修正 ELF 魔数、EI_CLASS=2、e_version=1 三处文件头。
> - **绕过点：** 检测核心为 libnesec.so+0x8FD1C，hook 后固定返回 1；调用来自 0xB0CB8 的 BLR 函数指针，约每 0.3 秒轮询。
> - **检测面：** 遍历 /proc/self/fd 与 /proc/self/task，比对 TracerPid/State/Seccomp，轮询 20 多条 su 路径，并检查 VirtualBox、Genymotion、夜神、QEMU 等模拟器特征。

新人刚沉淀出来，准备找个APP练手。没想到直接遇到了某盾的加固，用尽毕生所学无法击败，回炉重造并借助ai大人的力量最后也是吭哧吭哧地给自己的一血破了（bushi。

小白第一次搞，有许多错误的地方希望大佬们能够指出来。

APP版本：7.129.0

废话不多说，直接开始吧。

## 一、遭遇检测

抓包——反编译——找到目标——准备尝试hook看看逻辑——被检测——抓心挠肝了。

```python
Spawned `com.douban.frodo`. Resuming main thread!
Process terminated.. 
```

spwan模式启动app后，过了两三秒，app直接闪退了。

## 二、排查

试了一堆方法，包括抹掉一些frida特征，都无济于事。于是开始找了几篇大佬的文章学习了一下，找到了一些方法。

首先先hook dlopen，把加载的so遍历出来，这个站内就有很多大佬写了脚本，这里直接贴结果。

```python
[HOOK][tid=31625][2026-12-13T07:48:22.293Z] dlopen @ 0x7a38d50014
[HOOK][tid=31625][2026-12-13T07:48:22.294Z] android_dlopen_ext @ 0x7a38d500ac
[001] APP  com.douban.frodo…/libnesec.so
      ENTER #1 func=android_dlopen_ext
      ENTER #3 dlopen (重复加载) com.douban.frodo…/libnesec.so
      LEAVE #3 dlopen ok=true ret=0xe454ede5d1a810bd cost=1ms
      LEAVE #1 android_dlopen_ext ok=true ret=0xe454ede5d1a810bd cost=24ms (模块 001)
      base=0x794355b000
[002] APP  com.douban.frodo…/libucrash.so
      ENTER #15 func=android_dlopen_ext
      LEAVE #15 android_dlopen_ext ok=true ret=0x6ef40b9b12c9a65f cost=2ms (模块 002)
      base=0x7910e6d000
[003] APP  com.douban.frodo…/libumeng-spy.so
      ENTER #16 func=android_dlopen_ext
      LEAVE #16 android_dlopen_ext ok=true ret=0xc1838f047a8068e1 cost=7ms (模块 003)
      base=0x7912afb000
[004] APP  com.douban.frodo…/libane.so
      ENTER #17 func=android_dlopen_ext
      LEAVE #17 android_dlopen_ext ok=true ret=0xecda9a161ade199 cost=3ms (模块 004)
      base=0x7912a92000
[005] APP  com.douban.frodo…/libpanglearmor.so
      ENTER #19 func=android_dlopen_ext
      LEAVE #19 android_dlopen_ext ok=true ret=0x5ff0a2cf3853f0c9 cost=30ms (模块 005)
      base=0x78ea601000
······
```

可以看到加载了很多so，其中第一个加载的so运行了整整24ms才闪退，非常可疑，所以后面会重点关注一下（站在巨人jb上可以直接知道这是哪个加固了）

另外上面所有的so都是正常 `Enter和Leave` 的，这代表着APP闪退并不是在某个so里的某个函数中强行退出的（即进入一个so后只有Enter没有Leave，在Enter里就实现了闪退），我们来验证一下猜想。

这里hook 一下线程创建函数。

```javascript
function new_pthread_create() {
    //create replace function
    const pthread_create_addr = Module.findExportByName(null, 'pthread_create');
    if (!pthread_create_addr) {
        console.log("未找到 pthread_create");
        return null;
    }
    const pthread_create = new NativeFunction(pthread_create_addr, "int", ["pointer", "pointer", "pointer", "pointer"]);
    return new NativeCallback(function (arg0, arg1, arg2, arg3) {
        const module = Process.findModuleByAddress(arg2);
        if (module) {
            const so_name = module.name;
            const baseAddr = module.base;
            if (so_name.indexOf("libnesec.so") !== -1) {
                console.log("pthread_create:", so_name,
                    "0x" + arg2.sub(baseAddr).toString(16),
                    "arg3=0x" + arg3.toString(16));
                return 0;
            }
        } else {
            console.log("[未知模块] 线程入口: " + arg2 + " arg3=0x" + arg3.toString(16));
        }
        return pthread_create(arg0, arg1, arg2, arg3);//成功返回0
    }, 'int', ["pointer", "pointer", "pointer", "pointer"])
}

function replace_thread() {
    var new_ptc = new_pthread_create();
    var pthread_create_addr = Module.findExportByName(null, 'pthread_create');
    Interceptor.replace(pthread_create_addr, new_ptc);
}

replace_thread();
```

这里替换了 `pthread_create` 函数，让他强行返回0表示线程创建成功。

```python
pthread_create: libnesec.so 0xafa40 arg3=0x2
[未知模块] 线程入口: 0x7a337f9084 arg3=0x7a87857150
Process crashed: Trace/BPT trap

***
*** *** *** *** *** *** *** *** *** *** *** *** *** *** *** ***
Abort message: 'invalid pthread_t 0xa23a9b28 passed to pthread_detach'
    x0  0000000000000000  x1  0000000000004b36  x2  0000000000000006  x3  0000007fdf4e05b0
backtrace:
      #00 pc 0000000000073898  /apex/com.android.runtime/lib64/bionic/libc.so!libc.so (offset 0x73000) (abort+160) (BuildId: f6cc5d2d702265511937b56460b37693)
      #01 pc 0000000000000208  <anonymous:7b17229000>
***
```

可以看到APP直接崩了，问题出在我们替换线程创建函数返回0让app误以为真的创建了一个线程，后续他又想做一些操作，结果可想而知。

那么好，我们现在知道了这是个另起线程检测的策略，情报暂时够了，开始动手吧。

## 三、烂掉的so与修复

直接用ida打开那个so文件，来看看能不能一下子找到检测函数。

![⚠️ 图片托管失败 · image-20261217093610642](image-20261217093610642.png)

![⚠️ 图片托管失败 · image-20261217093537399](image-20261217093537399.png)

![⚠️ 图片托管失败 · image-20261217093537399](https://bbs.kanxue.com/image-20261217093537399.png)

![⚠️ 图片托管失败 · image-20261217093610642](https://bbs.kanxue.com/image-20261217093610642.png)

整体来看，Elf那些节几乎一个都没有，反而多是`.gnu.fragment:`，`.gcc_except_table` 这些东西。

字符串表也看不到什么有用的信息，导出表更是被抽的只剩两个看不懂的东西。

查了一下，这个好像是so加固。原so和一个loader组成了一个新的so，只有运行时才在内存里进行动态解密。

于是我开始利用一些dump_so的工具并尝试进行修复，每个工具dump出来的东西都不一样，萌新第一次搞也不是很懂，最后还是自己写了个dump脚本。

js侧

```javascript
rpc.exports = {
    findmodule: function (so_name) {
        var m = Process.findModuleByName(so_name);
        if (!m) return null;
        return {base: m.base.toString(), size: m.size};//return so_description
    },

    dumpmod: function (name, timeout) {
        name = name || 'libnesec.so';
        timeout = timeout || 10000;

        var start = Date.now();
        var m = null;
        while (Date.now() - start < timeout) {
            m = Process.findModuleByName(name);
            if (m) break;
            Thread.sleep(0.02);
        }

        if (!m) {
            send({k: 'err', m: 'timeout waiting for ' + name});
            return 0;
        }

        send({
            k: 'dbg',
            m: 'module found: name=' + m.name + ' base=' + m.base + ' size=0x' + m.size.toString(16)
        });

        // 先分配整块模块大小的缓冲区（未读到的区域保持为 0）
        var fullBuf = new Uint8Array(m.size);
        var baseAddr = ptr(m.base.toString());
        var n = 0;

        var ranges = Process.enumerateRanges('r--');
        for (var i = 0; i < ranges.length; i++) {
            var r = ranges[i];
            try {
                if (!r.file || r.file.path.indexOf(name) < 0) continue;

                var relOffset = r.base.sub(baseAddr).toInt32();
                if (relOffset < 0 || relOffset >= m.size) {
                    send({
                        k: 'err',
                        m: 'out of range seg ' + r.base + ' (offset=0x' + relOffset.toString(16) + ')'
                    });
                    continue;
                }

                var data = r.base.readByteArray(r.size);
                if (data === null) {
                    send({k: 'err', m: 'read null at ' + r.base});
                    continue;
                }

                var bytes = new Uint8Array(data);
                var copyLen = Math.min(bytes.length, m.size - relOffset);
                fullBuf.set(bytes.subarray(0, copyLen), relOffset);

                send({
                    k: 'dbg',
                    m: 'merged seg ' + r.base + ' offset=0x' + relOffset.toString(16) +
                        ' size=0x' + copyLen.toString(16) + ' perm=' + r.protection
                });
                n++;
            } catch (e) {
                send({k: 'err', m: 'seg ' + r.base + ' failed: ' + e.message});
            }
        }

        send({
            k: 'dumpso',
            name: name,
            base: m.base.toString(),
            size: m.size,
            segs: n
        }, fullBuf.buffer);

        return n;
    }
}
```

python侧

```python
import os
import sys
import frida

JS_PATH = "dump.js"
OUT_DIR = "./fat_dump"


def on_message(msg, data):
    msg_type = msg.get("type")
    if msg_type == "error":
        print("[JS ERROR]", msg.get("description") or msg)
        return
    if msg_type != "send":
        return

    payload = msg.get("payload") or {}
    kind = payload.get("k")

    if kind == "dbg":
        print("[DBG]", payload.get("m"))
    elif kind == "err":
        print("[ERR]", payload.get("m"))
    elif kind == "dumpso" and data is not None:
        so_name = payload.get("name") or "target.so"
        base_str = payload.get("base") or "0x0"
        segs_cnt = payload.get("segs", 0)
        # 清理文件名中的非法字符，保留基地址方便后续传给 sofixer -m
        safe_base = base_str.replace("0x", "").replace("0X", "")
        out_path = os.path.join(OUT_DIR, f"{so_name}_{safe_base}.so")

        with open(out_path, "wb") as f:
            f.write(data)

        print(
            f"[SAVED] {out_path} | base={base_str} | size=0x{len(data):x} ({len(data)} bytes) | segs={segs_cnt}"
        )
        print(f"修复命令参考: sofixer -s {out_path} -o fixed.so -m {base_str} -d")


def dump_so(soname, bag_name):
    with open(JS_PATH, "r", encoding="utf-8") as f:
        js_code = f.read()

    os.makedirs(OUT_DIR, exist_ok=True)
    device = frida.get_usb_device()
    pid = device.spawn([bag_name])
    session = device.attach(pid)
    session.on("detached", lambda reason: print(f"[SESSION DETACHED] reason={reason}"))

    script = session.create_script(js_code)
    script.on("message", on_message)
    script.load()

    device.resume(pid)
    n = script.exports_sync.dumpmod(soname, 10000)
    print("合并段数:", n)

    try:
        session.detach()
    except Exception:
        pass


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(f"用法: python {sys.argv[0]} <so名称> <包名>")
        print(f"示例: python {sys.argv[0]} libnesec.so com.douban.frodo")
        sys.exit(1)
    dump_so(sys.argv[1], sys.argv[2])
```

这里用的是frida的rpc，因为后续要用sofixer进行修复，所以将内存里的几个可读权限的段进行合并（没有合并的话拿到四个bin文件）。

dump成功后，使用大佬开发的 `sofixer` 进行修复，打开调试模式能够看到debug信息，需要手动修正的有三处，基本处在文件开头的位置，拿010editor编辑一下即可。

```python
ELF 魔数（0x00～0x03）：从 7F B2 B3 0F 改回 7F 45 4C 46（\x7fELF）。
位数标识 EI_CLASS（0x04）：从 00 改成 02（64 位 ELF）。
ELF 版本 e_version（0x14～0x17）：从 00 00 00 00 改成 01 00 00 00（EV_CURRENT = 1）。
```

修复完成后我们再打开ida看一下

![⚠️ 图片托管失败 · image-20261217124719379](image-20261217124719379.png)

![⚠️ 图片托管失败 · image-20261217124656212](image-20261217124656212.png)

![⚠️ 图片托管失败 · image-20261217124656212](https://bbs.kanxue.com/image-20261217124656212.png)

![⚠️ 图片托管失败 · image-20261217124719379](https://bbs.kanxue.com/image-20261217124719379.png)

可以看到很多东西已经是解密的状态了，说明dump确实有效果。

不过符号表还是坏的，从上到下没有认识的节区，清一色的ROM。

没关系，够用就行。

## 四、追踪与绕过

好了，拿到了解密so文件，那该干啥呢？好大一坨，看起来也费力，先搜搜关键字吧。

![⚠️ 图片托管失败 · image-20261217124946269](image-20261217124946269.png)

![⚠️ 图片托管失败 · image-20261217124946269](https://bbs.kanxue.com/image-20261217124946269.png)

搜索maps可以看到有三处，跟进去看看。

![⚠️ 图片托管失败 · image-20261217144945458](image-20261217144945458.png)

![⚠️ 图片托管失败 · image-20261217144945458](https://bbs.kanxue.com/image-20261217144945458.png)

```css
ROM:00000000000D6FFC ; __int64 __fastcall sub_D6FFC(__int64, __int64)
ROM:00000000000D6FFC sub_D6FFC                               ; CODE XREF: sub_A7320+13C↑p
ROM:00000000000D6FFC                                         ; sub_B1EE0+A20↑p ...
ROM:00000000000D6FFC                 ADD             X1, X1, #0xAAF
ROM:00000000000D7000                 B               sub_DB820
ROM:00000000000D7000 ; End of function sub_D6FFC

ROM:00000000000DB820 ; void __fastcall sub_DB820()
ROM:00000000000DB820 sub_DB820                               ; CODE XREF: sub_69954+78↑p
ROM:00000000000DB820                                         ; sub_69CC4+38↑p ...
ROM:00000000000DB820                 ADRP            X16, #qword_E5018@PAGE
ROM:00000000000DB824                 LDR             X17, [X16,#qword_E5018@PAGEOFF]
ROM:00000000000DB828                 ADD             X16, X16, #qword_E5018@PAGEOFF
ROM:00000000000DB82C                 BR              X17
ROM:00000000000DB82C ; End of function sub_DB820
```

可以看到是偏移跳转那种，纯静态确实不是很好找。

再搜搜几个特征点，也是差不多的结果，要么就是一直交叉引用难以溯源。

这里可以配合frida做动态验证，把可疑的函数都hook一下。

如果运气好，搜 `fd` 的话，能直接找到最终的检测函数。

```c
__int64 sub_8FD1C(void)
{
  /* ① 先解密几个局部字面量 */
  v104 = 0xEFE6ABE4E0EAF0E7LL;  v105 = -2064126748;
  sub_70C94(&v104, v103);        // 字符串/常量解密

  /* ② 反注入：遍历自己的 fd，查符号链接目标 */
  v10 = opendir("/proc/self/fd");
  if (v10) {
    while ((ent = readdir(v10)) != NULL) {
      snprintf(path, 257, "/proc/self/fd/%s", ent->d_name);
      stat(path, &st);
      if ((st.st_mode & 0xF000) == 0xA000) {   // 是符号链接
        readlink(path, buf, 256);
        if (strcmp(buf, 白名单项) != 0) {       // 与基准不符
          v12 = 1;                              // 判定异常
          break;
        }
      }
    }
    closedir(v10);
    if (v12) goto BAD;                          // 命中 → 走失败路径
  }

  /* ③ 反调试：遍历所有线程，逐个读 status 与白名单比对 */
  v33 = opendir("/proc/self/task");
  if (v33) {
    while ((ent = readdir(v33)) != NULL) {
      if (!strcmp(ent->d_name, ".") || !strcmp(ent->d_name, "..")) continue;
      snprintf(path, 257, "/proc/%d/task/%s/status", getpid(), ent->d_name);
      /* 读整个文件 → 按行拆分 → 每行与 v96[] 白名单 strcmp */
      ...
      if (命中不相符的行) { v34 = 1; break; }
    }
    closedir(v33);
  }

  /* ④ 收尾：结果写进全局状态位，返回 1=正常 / 0=异常 */
  if (v34) { /* 失败 */ }
  MEMORY[0xEDF88] = 3 或 4;      // 全局检测状态
  return v9;                     // 1 = 安全, 0 = 命中
}
```

我们来用frida hook验证一下，看看到底是不是这个函数。

```javascript
function bypass() {
    const m = Process.findModuleByName("libnesec.so");
    if (m === null) {
        console.log("libnesec.so not found");
    } else {
        const target = m.base.add(0x8FD1C);

        
        const fakeCheck = new NativeCallback(
            function (arg0) {
                console.log(
                    "[+] sub_8FD1C bypassed, arg0 = " + arg0
                );
                return 1;
            },
            'int',
            ['pointer']
        );

        Interceptor.replace(target, fakeCheck);

        console.log("[+] sub_8FD1C replaced:", target);
    }
}

function hook_dlopen(func, bagname) {
    var dlopen = Module.findExportByName(null, "dlopen");
    Interceptor.attach(dlopen, {
        onEnter: function (args) {
            var so_name = args[0].readCString();
            if (so_name.indexOf(bagname) >= 0) {
                console.log(so_name)
                this.hook_true = true;
            }
        },
        onLeave: function (retval) {
            if (this.hook_true) {
                func()
            }

        }
    });
    var android_dlopen_ext = Module.findExportByName(null, "android_dlopen_ext");
    Interceptor.attach(android_dlopen_ext, {
        onEnter: function (args) {
            var so_name = args[0].readCString();
            if (so_name.indexOf(bagname) >= 0) {
                console.log(so_name)
                this.hook_true = true;
            }
        }, onLeave: function (retval) {
            if (this.hook_true) {
                func()
            }
        }
    });
}

hook_dlopen(bypass,"libnesec.so")
```

输出如下

```python
Spawned `com.douban.frodo`. Resuming main thread!                   
/data/app/com.douban.frodo-erHff2yayljXfFDH2aSTng==/lib/arm64/libnesec.so
/data/app/com.douban.frodo-erHff2yayljXfFDH2aSTng==/lib/arm64/libnesec.so
[+] sub_8FD1C replaced: 0x73a2f66d1c
Error: already replaced this function
    at value (frida/runtime/core.js:425)
    at bypass (D:\AppSpider\AppExperience\douban\trace\bypass.js:20)
    at onLeave (D:\AppSpider\AppExperience\douban\trace\bypass.js:53)
[+] sub_8FD1C bypassed, arg0 = 0x0
[+] sub_8FD1C bypassed, arg0 = 0x0
[+] sub_8FD1C bypassed, arg0 = 0x0
[+] sub_8FD1C bypassed, arg0 = 0x0
```

结果就是确实这个函数的返回值就是决定是否检测出frida的审判官。另外，从打印中我们可以看到下面很多重复的输出，每隔0.3s左右输出一次，这代表检测是一直存在的，相当于轮询。

绕过检测之后，就可以愉快地hook啦，为所欲为地偷看内存里的东西，嘻嘻。

## 五、思考与反思

那么问题来了，如果lz的运气很差一直静态跟调用栈或者搜索搜不到咋办，不嘻嘻。

我们来研究一下是谁调用了这个检测函数。

根据大佬的经验判断，很多检测函数都会在JNI_onload里执行，然后掐掉app，我们来试试看。

```javascript
function hook_dlopen(func, bagname) {
    var dlopen = Module.findExportByName(null, "dlopen");
    Interceptor.attach(dlopen, {
        onEnter: function (args) {
            var so_name = args[0].readCString();
            if (so_name.indexOf(bagname) >= 0) {
                console.log(so_name)
                this.hook_true = true;
            }
        },
        onLeave: function (retval) {
            if (this.hook_true) {
                func()
            }

        }
    });
    var android_dlopen_ext = Module.findExportByName(null, "android_dlopen_ext");
    Interceptor.attach(android_dlopen_ext, {
        onEnter: function (args) {
            var so_name = args[0].readCString();
            if (so_name.indexOf(bagname) >= 0) {
                console.log(so_name)
                this.hook_true = true;
            }
        }, onLeave: function (retval) {
            if (this.hook_true) {
                func()
            }
        }
    });
}

function hook_jni_onload(){
    var jni_addr = Module.findExportByName("libnesec.so", "JNI_OnLoad");
    Interceptor.attach(jni_addr, {
        onEnter: function (args) {
            console.log("进入jni")
        },
        onLeave: function (retval) {
            console.log("退出jni")
        }
    })
}
hook_dlopen(hook_jni_onload,"libnesec.so")
```

执行结果确实输出两次进入两次退出，说明JNI_Onload里并没有做什么退出的操作，不过那个检测函数是否已经执行完了，这点还不清楚。

我们直接用打印调用栈的方法看看。

```javascript
'use strict';

const SO_NAME = 'libnesec.so';
const FUNC_OFFSET = 0x8fd1c;       // sub_8FD1C 偏移
const DEDUP_ENABLED = true;        // 去重开关：true 开启，false 每次调用都打印
const DEDUP_PER_CALLER = 5;        // 同一个调用来源（lr）最多打印几次回溯

let hooked = false;
const callerCounts = new Map();

function fmtAddr(addr, mod) {
    try {
        const p = ptr(addr.toString());
        if (p.isNull()) return '0x0';
        const end = mod.base.add(mod.size);
        if (p.compare(mod.base) >= 0 && p.compare(end) < 0) {
            return `${mod.name}+0x${p.sub(mod.base).toString(16)}`;
        }
        const m = Process.findModuleByAddress(p);
        if (m) {
            return `${m.name}+0x${p.sub(m.base).toString(16)}`;
        }
        return p.toString();
    } catch (_) {
        return `${addr}`;
    }
}

function tryReadStr(addr) {
    try {
        const p = ptr(addr.toString());
        if (p.isNull()) return null;
        const s = p.readCString(48);
        if (s && s.length >= 2 && /^[\x20-\x7e\t\r\n]+$/.test(s)) {
            return s.replace(/"/g, '\\"');
        }
    } catch (_) {}
    return null;
}

function fmtReg(val) {
    const s = tryReadStr(val);
    return s !== null ? `${val} ("${s}")` : `${val}`;
}

function attachTargetFunc(mod) {
    if (hooked) return;
    hooked = true;

    const targetAddr = mod.base.add(FUNC_OFFSET);
    console.log(`[+] Hooking sub_8FD1C @ ${targetAddr} (${SO_NAME}+0x${FUNC_OFFSET.toString(16)})`);

    Interceptor.attach(targetAddr, {
        onEnter(args) {
            const tid = Process.getCurrentThreadId();
            const lrDesc = fmtAddr(this.returnAddress, mod);
            const key = `tid=${tid}|lr=${lrDesc}`;
            const count = (callerCounts.get(key) || 0) + 1;
            callerCounts.set(key, count);

            this._shouldPrint = true;
            this._suffix = '';

            if (DEDUP_ENABLED && DEDUP_PER_CALLER > 0) {
                if (count > DEDUP_PER_CALLER) {
                    this._shouldPrint = false;
                    return;
                }
                if (count === DEDUP_PER_CALLER) {
                    this._suffix = `  <-- [DEDUP] 该调用点已打印 ${DEDUP_PER_CALLER} 次，后续跳过`;
                }
            }

            this._tid = tid;
            this._count = count;
            this._lrDesc = lrDesc;
            this._x0 = fmtReg(args[0]);
            this._x1 = fmtReg(args[1]);
            this._x2 = fmtReg(args[2]);
            this._x3 = fmtReg(args[3]);
        },

        onLeave(retval) {
            if (!this._shouldPrint) return;

            console.log(
                `\n[CALL sub_8FD1C] tid=${this._tid} hit#${this._count} | caller(lr)=${this._lrDesc} | ret=${retval}${this._suffix}`
            );
            console.log(
                `  args: x0=${this._x0} | x1=${this._x1} | x2=${this._x2} | x3=${this._x3}`
            );

            try {
                // ACCURATE 在部分混淆/无帧指针 SO 上可能较短，若为空可改用 Backtracer.FUZZY
                let bt = Thread.backtrace(this.context, Backtracer.ACCURATE);
                if (!bt || bt.length === 0) {
                    bt = Thread.backtrace(this.context, Backtracer.FUZZY);
                }
                const stackStr = bt
                    .slice(0, 10)
                    .map((a) => fmtAddr(a, mod))
                    .join('  <=  ');
                console.log(`  backtrace: ${stackStr}`);
            } catch (e) {
                console.log(`  backtrace err: ${e}`);
            }
        }
    });
}

hookDlopen(SO_NAME);
```

输出如下

```python
[+] Hooking sub_8FD1C @ 0x73f3f9dd1c (libnesec.so+0x8fd1c)

[CALL sub_8FD1C] tid=20560 hit#1 | caller(lr)=libnesec.so+0xb0cb8 | ret=0x0
  args: x0=0x0 | x1=0x81 | x2=0x1 | x3=0x0
  backtrace: libnesec.so+0xb0cb8  <=  libnesec.so+0xb0cb8
```

en......，调用栈只有个0xb0cb8偏移，ARM指令是4字节，所以真正的调用地址是0xb0cb4，我们打开ida看看。

![⚠️ 图片托管失败 · image-20261217213720036](image-20261217213720036.png)

![⚠️ 图片托管失败 · image-20261217213720036](https://bbs.kanxue.com/image-20261217213720036.png)

可以看到是BLR跳进去的。说明检测函数是作为一个函数指针被调用了。

这里x19是个什么东西呢？需要结合上下文看看，并且结合frida进行hook，看看相关的调用链。这里往上往下翻翻就能看出一堆东西。

```javascript
'use strict';

const SO_NAME = 'libnesec.so';

const OFFSETS = {
    callSub9BF68: 0xa3af4 + 0x540, // sub_A3AF4+540 调用 sub_9BF68
    sub9BF68:     0x9bf68,          // sub_9BF68 入口
    subB0D98:     0xb0d98,          // sub_B0D98 入口
    locB0C48:     0xb0c48,          // loc_B0C48 任务回调入口
    sub8FD1C:     0x8fd1c,          // sub_8FD1C 入口
};

const DEDUP_ENABLED = true;
const DEDUP_LIMIT = 5;

let hookedOnce = false;
const hitCounts = new Map();

function fmtOff(addr, mod) {
    try {
        if (!addr || !mod) return '0x0';
        const p = ptr(addr.toString());
        if (p.isNull()) return '0x0';
        const end = mod.base.add(mod.size);
        if (p.compare(mod.base) >= 0 && p.compare(end) < 0) {
            return `${mod.name}+0x${p.sub(mod.base).toString(16)}`;
        }
        const m = Process.findModuleByAddress(p);
        if (m) {
            return `${m.name}+0x${p.sub(m.base).toString(16)}`;
        }
        return p.toString();
    } catch (_) {
        return `${addr}`;
    }
}

function shouldLog(tag, extra) {
    const safeExtra = extra || '';
    if (!DEDUP_ENABLED || DEDUP_LIMIT <= 0) return { ok: true, note: '' };
    const key = `${tag}|${safeExtra}`;
    const c = (hitCounts.get(key) || 0) + 1;
    hitCounts.set(key, c);
    if (c < DEDUP_LIMIT) return { ok: true, note: '' };
    if (c === DEDUP_LIMIT) return { ok: true, note: ` [已达 ${DEDUP_LIMIT} 次，后续跳过]` };
    return { ok: false, note: '' };
}

function readPtrFields(addr, count) {
    const n = count || 4;
    try {
        if (!addr) return 'null';
        const p = ptr(addr.toString());
        if (p.isNull()) return 'null';
        const items = [];
        for (let i = 0; i < n; i++) {
            const off = i * 8;
            const val = p.add(off).readPointer();
            items.push(`+0x${off.toString(16)}=${val}`);
        }
        return items.join(', ');
    } catch (e) {
        return `read_err(${e})`;
    }
}

function attachChainHooks(mod) {
    if (!mod || hookedOnce) return;
    hookedOnce = true;

    const base = mod.base;
    console.log(`[+] Hooked chain on ${SO_NAME} @ ${base}`);

    // 1. sub_A3AF4+540 调用 sub_9BF68
    Interceptor.attach(base.add(OFFSETS.callSub9BF68), {
        onEnter(args) {
            const tid = Process.getCurrentThreadId();
            const r = shouldLog('callSub9BF68', `tid=${tid}`);
            if (!r.ok) return;
            const x0Val = args[0];
            const bit3 = (!x0Val.isNull() && ((x0Val.toInt32() >> 3) & 1) === 1) ? 1 : 0;
            console.log(
                `[1. sub_A3AF4+540] tid=${tid} | x0=${x0Val} (bit3=${bit3}) x1=${args[1]} x2=${args[2]}${r.note}`
            );
        }
    });

    // 2. sub_9BF68 入口
    Interceptor.attach(base.add(OFFSETS.sub9BF68), {
        onEnter(args) {
            const tid = Process.getCurrentThreadId();
            const r = shouldLog('sub9BF68', `tid=${tid}|lr=${fmtOff(this.returnAddress, mod)}`);
            if (!r.ok) return;
            console.log(
                `[2. sub_9BF68] tid=${tid} | caller=${fmtOff(this.returnAddress, mod)} | x0=${args[0]} x1=${args[1]} x2=${args[2]}${r.note}`
            );
        }
    });

    // 3. sub_B0D98 入口
    Interceptor.attach(base.add(OFFSETS.subB0D98), {
        onEnter(args) {
            const tid = Process.getCurrentThreadId();
            const r = shouldLog('subB0D98', `tid=${tid}|lr=${fmtOff(this.returnAddress, mod)}`);
            if (!r.ok) return;
            console.log(
                `[3. sub_B0D98] tid=${tid} | caller=${fmtOff(this.returnAddress, mod)} | x0=${args[0]} x1=${args[1]} x2=${args[2]} x3=${args[3]}${r.note}`
            );
        }
    });

    // 4. loc_B0C48 回调入口
    Interceptor.attach(base.add(OFFSETS.locB0C48), {
        onEnter(args) {
            const tid = Process.getCurrentThreadId();
            const r = shouldLog('locB0C48', `tid=${tid}`);
            if (!r.ok) return;
            console.log(
                `[4. loc_B0C48] tid=${tid} | x0(X19)=${args[0]} | 4
${r.note}`
            );
        }
    });

    // 5. sub_8FD1C 入口与返回
    Interceptor.attach(base.add(OFFSETS.sub8FD1C), {
        onEnter(args) {
            this._tid = Process.getCurrentThreadId();
            this._lr = fmtOff(this.returnAddress, mod);
            this._x0 = args[0];
            this._x1 = args[1];
            this._x2 = args[2];
            this._x3 = args[3];
            const r = shouldLog('sub8FD1C', `tid=${this._tid}|lr=${this._lr}|x1=${this._x1}`);
            this._ok = r.ok;
            this._note = r.note;
        },
        onLeave(retval) {
            if (!this._ok) return;
            console.log(
                `[5. sub_8FD1C] tid=${this._tid} | lr=${this._lr} | x0=${this._x0} x1=${this._x1} x2=${this._x2} x3=${this._x3} => ret=${retval}${this._note}`
            );
        }
    });
}

function watchSo() {
    const existing = Process.findModuleByName(SO_NAME);
    if (existing) {
        attachChainHooks(existing);
        return;
    }

    ['dlopen', 'android_dlopen_ext'].forEach((fn) => {
        const p = Module.findExportByName(null, fn);
        if (!p) return;
        Interceptor.attach(p, {
            onEnter(args) {
                this._hit = false;
                try {
                    if (args[0] && !args[0].isNull()) {
                        const s = args[0].readCString();
                        if (s && s.indexOf(SO_NAME) !== -1) {
                            this._hit = true;
                        }
                    }
                } catch (_) {}
            },
            onLeave() {
                if (this._hit) {
                    const mod = Process.findModuleByName(SO_NAME);
                    if (mod) attachChainHooks(mod);
                }
            }
        });
    });
}

watchSo();
```

输出如下

```python
[+] Hooked chain on libnesec.so @ 0x73f3f20000
[3. sub_B0D98] tid=26527 | caller=libnesec.so+0x9ddc0 | x0=0x73f3fd30e8 x1=0x0 x2=0x4 x3=0x2
[4. loc_B0C48] tid=26558 | x0(X19)=0x73ec07c800 | +0x0=0x73f3fd30e8, +0x8=0x0, +0x10=0x200000004, +0x18=0x6f0001ffffffff
[3. sub_B0D98] tid=26527 | caller=libnesec.so+0x9ddc4 | x0=0x73f3fafd1c x1=0x0 x2=0x4 x3=0x2
[4. loc_B0C48] tid=26559 | x0(X19)=0x73ec07c980 | +0x0=0x73f3fafd1c, +0x8=0x0, +0x10=0x200000004, +0x18=0x1ffffffff
[5. sub_8FD1C] tid=26559 | lr=libnesec.so+0xb0cb8 | x0=0x0 x1=0x81 x2=0x1 x3=0x0 => ret=0x0
[3. sub_B0D98] tid=26527 | caller=libnesec.so+0x9e128 | x0=0x73f3fa0d58 x1=0x0 x2=0x1 x3=0x0
[4. loc_B0C48] tid=26560 | x0(X19)=0x73ec07ca00 | +0x0=0x73f3fa0d58, +0x8=0x0, +0x10=0x1, +0x18=0x100000001
[3. sub_B0D98] tid=26527 | caller=libnesec.so+0x7f024 | x0=0x73f3fa0414 x1=0x0 x2=0xffffffff x3=0x0
[4. loc_B0C48] tid=26562 | x0(X19)=0x73ec07c980 | +0x0=0x73f3fa0414, +0x8=0x0, +0x10=0xffffffff, +0x18=0x100000001
[3. sub_B0D98] tid=26527 | caller=libnesec.so+0x7f048 | x0=0x73f3f9fe54 x1=0x7404f098b8 x2=0xffffffff x3=0x0
[4. loc_B0C48] tid=26563 | x0(X19)=0x73ec07ca80 | +0x0=0x73f3f9fe54, +0x8=0x7404f098b8, +0x10=0xffffffff, +0x18=0x100000001
```

让ai总结下，还是多线程检测捏。

```python
[投递/注册阶段 - 例如 libnesec.so + 0x9ddc4 等调用点]
  │  传入检测函数地址 (如 sub_8FD1C -> +0x8fd1c) 及相关参数
  ▼
[sub_B0D98]  (任务组装与投递函数)
  │  1. 申请 0x80 字节任务控制块 (X20)
  │  2. 写入回调入口地址 = loc_B0C48 (+0xb0c48)
  │  3. 通过 [X8 + 0x1D0] 投递到调度器/工作线程队列
  ▼
[后台/工作线程唤醒 (如 tid=26559)]
  │
  ▼
[loc_B0C48]  (任务执行器/回调函数, 位于 sub_B0370 后段)
  │  1. 接收上下文指针 X0 -> 存入 X19 (如 0x73ec07c980)
  │  2. 可选加锁/状态门控 ([X19+0x1C], [X19+0x20], [X19+0x28]/[X19+0x50])
  │  3. 进入执行循环 (loc_B0CB0):
  │       LDP  X8, X0, [X19]      ; X8 = 检测函数指针, X0 = 第1参数
  │       BLR  X8                 ; 实际调用检测函数 (LR = +0xb0cb8)
  ▼
[sub_8FD1C]  (目标检测函数, +0x8fd1c)
  │  入参示例: x0=0x0, x1=0x81, x2=0x1, x3=0x0
  │  执行检测逻辑并返回状态码 (W0 / ret)
  ▼
[loc_B0CB8]  (返回值分支判断)
  │  TBZ  W0, #0, loc_B0D20
  ├── W0 bit0 == 0 (未命中/跳过) ──► loc_B0D20
  │                                    │  调用 off_EE518 相关逻辑 (sub_ADC94 / sub_AFDF0 / sub_D5400)
  │                                    ▼
  │                                  loc_B0D4C ──► 清理内存 & 栈 Canary 检查 ──► 返回
  │
  └── W0 bit0 == 1 (命中/检出) ──► 0xB0CBC
                                       │  读取 [X19+0x14] 等字段，走 sub_DB960 / sub_DB990 上报或处理
                                       ▼
                                     0xB0D08 ──► 检查重试计数 W20 vs [X19+0x18]
                                                    ├── 未达上限 ──► 跳回 loc_B0CB0 重试/继续
                                                    └── 达到上限 ──► 走 loc_B0D4C 清理反回
```

至于8FD1C这个函数指针是怎么被传给调度器的，搞不动了。

## 六、部分检测点

最后给出8FD1C里一些涉及到的检测点吧，没找到这个函数也可以通过运行时看看寄存器里的解密字符串以及修复后的so的string表找找。

### frida相关

| 偏移  | 字符串 | 用途  |
| --- | --- | --- |
| 0x10981 | `/proc/self/status` | 读自身状态 |
| 0x10e98 / 0x115d1 | `TracerPid` / `TracerPid:` | **看有没有人 ptrace 我** |
| 0x11b13 | `TracerPid:\t0` | 连"值为 0"的完整行都比对，防止你改文件返回值 |
| 0x11b20 | `State:` | 线程状态（配合 task 目录） |
| 0x11d76 | `Seccomp:` | seccomp 状态 |
| 0x10993 | `NoNewPrivs:` | 提权痕迹 |
| 0x121ca | `/proc/%d/task/%d/status` | 逐线程查 |
| 0x10c95 / 0x12454 … | `/bin/su` `/system/bin/su` `/sbin/su` `/data/local/su` `/dev/su` `/cache/su` `/system/usr/we-need-root/su` | **20 多条 su 路径轮询** |
| 0x10fc9 | `_ZL21HandleProfilingSignaliP7siginfoPv` | SIGPROF/profile 信号处理（抓 profiler） |
| 0x10ff0 / 0x11b33 | `execv` / `execve` | 起子进程做检测 |
| 0x115e7 | `popen` | 执行 shell 命令 |
| 0x133ce | `pclose` | 收命令结果 |

### 模拟器

| 类别  | 字符串（节选） |
| --- | --- |
| VirtualBox 系 | `/sys/module/vboxguest` `/sys/devices/virtual/misc/vboxuser` `/dev/vboxuser` `vbox86p` `vboxsf` `/system/bin/mount.vboxsf` |
| Genymotion | `Genymotion` `ro.genymotion.version` `buildbot.soft.genymobile.com` |
| androVM | `androVM.gles` `com.androVM.vmconfig` `/system/bin/androVM_setprop` |
| BlueStacks | `/data/bluestacks.prop` `com.bluestacks.home` `/system/bin/bstshutdown` `bst.version` |
| 夜神 nox | `/system/bin/nox-prop` `/data/property/persist.nox.simulator_version` |
| microvirt / 逍遥 | `microvirt.mut` `microvirt.memu_version` `microvirt.imsi` `/system/bin/microvirtd` |
| QEMU/goldfish | `ro.kernel.qemu` `/dev/goldfish_pipe` `/sys/devices/virtual/misc/goldfish_pipe` `qemu.sf.fake_camera` |
| KVM | `/sys/module/kvm_amd/` `/sys/module/kvm_intel/` |
| 其他  | `phoenixos` `windroyed` `droid4x` `andy` `remixos` `mumu` `ttVM_x86` |

还有root检测等等，这里就不贴出来了。

## 七、总结

说实话，学到了很多东西，这波ai带飞了，也感谢大佬们开源的工具和撰写的文章。小白上路，继续学习ing。

[#混淆加固](https://bbs.kanxue.com/forum-161-1-121.htm) [#逆向分析](https://bbs.kanxue.com/forum-161-1-118.htm) [#脱壳反混淆](https://bbs.kanxue.com/forum-161-1-122.htm) [#HOOK注入](https://bbs.kanxue.com/forum-161-1-125.htm)
