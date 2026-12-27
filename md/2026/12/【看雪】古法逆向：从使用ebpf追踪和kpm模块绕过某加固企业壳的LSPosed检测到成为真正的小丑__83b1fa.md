---
title: 【看雪】古法逆向：从使用ebpf追踪和kpm模块绕过某加固企业壳的LSPosed检测到成为真正的小丑
source: https://bbs.kanxue.com/thread-294037.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-27T10:14:37+08:00
trace_id: fbffd4ba-9fad-4a9a-8074-0729cac53400
content_hash: 8f5ecfe128559e2d373c8bfdc6f40730e70259c38d2eb9d2ad35cd0dc1f845d3
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 44375244-d011-818a-aae3-d1c18a3a49db
ioc:
  cves: []
  cwes: []
  hashes:
    - 2452917c4ff69cbb6e75e5512260946b
  domains: []
  tools: []
  techniques: []
---

## 古法逆向：从使用ebpf追踪和kpm模块绕过某加固企业壳的LSPosed检测到成为真正的小丑

## 前言：

上一文中，通过分析定位，绕过了某加固厂商企业壳对Frida的检测，但是由于本人平时比较懒，发现在日常的使用中，Frida的使用便捷性和稳定性方面，远不如LSPosed用起来省心，并且Frida也没有LSPosed那样庞大的插件仓库，用起来总觉得不是那么舒服，遂决定继续对该加固厂商企业壳进行分析，绕过其LSPosed检测，改用LSPosed系框架。

## 预览：

> 测试工具：OnePlus 8T、KernelPatch + KPM、stackplz、IDA、SoFixer、Vector、LSPosed、自写 LSPosed 插件。
> 
> 结论速览：折腾一圈发现壳压根没扫 LSPosed / Vector 字符串。Vector 自己多映射了一份整份只读的 libart.so，壳想把这块改成可读可写可执行（RWX）去装 hook，内核不给改，它却不管失败硬往只读内存里写跳转代码，直接崩了；最后用KPM模块在 App 读 /proc/self/maps 时把这一行路径换一个字母就绕过去了。换官方 LSPosed 连KPM模块都不用，小丑竟是我自己。

## LSPosed现状：

> 自2024 年的停更风波后，「LSPosed」就分成两个项目：  
> 一是原团队的官方版，自 v2.x 起将核心源码转为私有，GitHub 仅保留 GPLv3 的 v1.9.2 历史存档（archive/master），现在只以预编译包的形式经 [GitHub Releases](https://github.com/LSPosed/LSPosed/releases) 、 [lsposed.zip](https://lsposed.zip/) 与 TG@LSPosed 分发；
> 
> 二是 JingMatrix 大佬从原开源代码拉出来的分支，坚持 GPLv3，于2026 年 3 月（v2.0）正式更名 [Vector](https://github.com/JingMatrix/Vector) 并脱离 LSPosed 谱系，独立跟进新 Android 版本和 libxposed API 101/102。

### Vector检测绕过

标题先这么写着（什么检测绕过，作者纯纯的小丑罢了）看到最后大家就知道作者为啥成为小丑了。

下载安装使用JingMatrix大佬的Vector（ [https://github.com/JingMatrix/Vector](https://github.com/JingMatrix/Vector) ），作为注入框架，开始今天的分析绕过。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7adf9cf36f405082.webp)

### 详情：

安装完Vector后，依旧拉出我们上一篇用过的测试样本App。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2539c7bbd16d323f.webp)

由于LSPosed系框架需要搭配插件进行使用，可以直接安装大佬仓库发布的，也可以自己写个简单的。这里我用的是自己写的一个LSPosed插件（之前分析这个样本App的源码时看到mpass相关字眼，就顺手写了个简单的RPC转发插件，hook以后把流量转发出来，和本期主题无关，不展开说了）在Vector里勾选该样本App。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d9438a15e57cccd.webp)

勾选样本 App 后启动，结果 App 直接卡在启动界面，连主界面都没摸到。查看一下 `logcat` ， 命令： `adb logcat -d -t 50`

```swift
--------- beginning of main
12-26 16:27:35.624  7596  9480 W metis_v2_JenaAdapter: updateDataTypeObject: Invalid params
12-26 16:27:35.624 15011 15011 W libc    : Access denied finding property "ro.odm.prev.product.name"
12-26 16:27:35.624 15011 15011 D ApplicationLoaders: Returning zygote-cached class loader: /system/framework/android.test.base.jar
12-26 16:27:35.625  7596  9480 W metis_v2_JenaAdapter: updateDataTypeObject: Invalid params
12-26 16:27:35.625  7596  9480 W metis_v2_JenaAdapter: updateObjectTypeObject: Invalid params
12-26 16:27:35.625  7596  9480 W metis_v2_JenaAdapter: updateDataTypeObject: Invalid params
12-26 16:27:35.626  7596  9480 W metis_v2_JenaAdapter: updateObjectTypeObject: Invalid params
12-26 16:27:35.626  7596  9480 W metis_v2_JenaAdapter: updateDataTypeObject: Invalid params
12-26 16:27:35.626  7596  9480 D metis_v2_JenaAdapter: putCache key:TopApplication, value:http://com.oplus.pantanal/metis/core-ontology#TopApplication
12-26 16:27:35.626 15011 15011 D nativeloader: Configuring clns-4 for other apk /system/framework/android.test.mock.jar. target_sdk_version=30, uses_libraries=ALL, library_path=/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/lib/arm64:/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.apk!/lib/arm64-v8a, permitted_path=/data:/mnt/expand:/data/user/0/com.xxxxxx.xxxx
12-26 16:27:35.626  7596  9480 E metis_v2_FactManager: There is no subModel: com.oplus.linker
12-26 16:27:35.626 15011 15011 D nativeloader: Extending system_exposed_libraries: libbinauralrenderer_wrapper.qti.so:libhoaeffects.qti.so:libSloganJni.oplus.so:libsuperNight.oplus.so:libAPSClient-cmd-jni-extension.oplus.so:libupdateprof.qti.so:libQOC.qti.so:libthermalclient.qti.so:libqape.qti.so:libqesdk_ndk_platform.qti.so:liblistenjni.qti.so
12-26 16:27:35.626  7596  9480 I metis_v2_AppSwitchDataCollector: Skip call fire
12-26 16:27:35.626  7596  9480 D DataCollector_AppLaunchRecordCollector: collect
12-26 16:27:35.626  7596  9480 D metis_v2_ContextAwarePersistent: operationAppEnterExitRecord add cache...AppEnterExitRecord(currentTime=1798273655626, packageName=com.xxxxxx.xxxx, resumingPackageName=, enterOrExit=0)
--------- beginning of system
12-26 16:27:35.626  1738  4318 W OplusDexOptimizeManager: isFirstNotifyDexLoad: isExistInDelate=false isExistInDexContainer=false
12-26 16:27:35.626  1738  4318 W OplusDexOptimizeManager: isFirstNotifyDexLoad: result=false
12-26 16:27:35.627 15011 15011 D ApplicationLoaders: Returning zygote-cached class loader: /system/framework/android.test.base.jar
12-26 16:27:35.628 15011 15011 D nativeloader: Configuring clns-5 for other apk /system/framework/android.test.runner.jar. target_sdk_version=30, uses_libraries=ALL, library_path=/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/lib/arm64:/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.apk!/lib/arm64-v8a, permitted_path=/data:/mnt/expand:/data/user/0/com.xxxxxx.xxxx
12-26 16:27:35.628 15011 15011 D nativeloader: Extending system_exposed_libraries: libbinauralrenderer_wrapper.qti.so:libhoaeffects.qti.so:libSloganJni.oplus.so:libsuperNight.oplus.so:libAPSClient-cmd-jni-extension.oplus.so:libupdateprof.qti.so:libQOC.qti.so:libthermalclient.qti.so:libqape.qti.so:libqesdk_ndk_platform.qti.so:liblistenjni.qti.so
12-26 16:27:35.629  1738  4318 W OplusDexOptimizeManager: isFirstNotifyDexLoad: isExistInDelate=false isExistInDexContainer=false
12-26 16:27:35.629  1738  4318 W OplusDexOptimizeManager: isFirstNotifyDexLoad: result=false
12-26 16:27:35.631 15011 15011 D nativeloader: Configuring clns-6 for other apk /system/framework/org.apache.http.legacy.jar. target_sdk_version=30, uses_libraries=ALL, library_path=/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/lib/arm64:/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.apk!/lib/arm64-v8a, permitted_path=/data:/mnt/expand:/data/user/0/com.xxxxxx.xxxx
12-26 16:27:35.631 15011 15011 D nativeloader: Extending system_exposed_libraries: libbinauralrenderer_wrapper.qti.so:libhoaeffects.qti.so:libSloganJni.oplus.so:libsuperNight.oplus.so:libAPSClient-cmd-jni-extension.oplus.so:libupdateprof.qti.so:libQOC.qti.so:libthermalclient.qti.so:libqape.qti.so:libqesdk_ndk_platform.qti.so:liblistenjni.qti.so
12-26 16:27:35.631  1738  8023 W OplusDexOptimizeManager: isFirstNotifyDexLoad: isExistInDelate=false isExistInDexContainer=false
12-26 16:27:35.631  1738  8023 W OplusDexOptimizeManager: isFirstNotifyDexLoad: result=false
12-26 16:27:35.632 15011 15011 W ziparchive: Unable to open '/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.dm': No such file or directory
12-26 16:27:35.632 15011 15011 W ziparchive: Unable to open '/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.dm': No such file or directory
12-26 16:27:35.634 15011 15011 D nativeloader: Configuring clns-7 for other apk /data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.apk. target_sdk_version=30, uses_libraries=, library_path=/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/lib/arm64:/data/app/~~kl3AmcpaQVaLoZX90_iXsA==/com.xxxxxx.xxxx-ZCj6QK_cWib-eUBIUaux_Q==/base.apk!/lib/arm64-v8a, permitted_path=/data:/mnt/expand:/data/user/0/com.xxxxxx.xxxx
12-26 16:27:35.634 15011 15011 D nativeloader: Extending system_exposed_libraries: libbinauralrenderer_wrapper.qti.so:libhoaeffects.qti.so:libSloganJni.oplus.so:libsuperNight.oplus.so:libAPSClient-cmd-jni-extension.oplus.so:libupdateprof.qti.so:libQOC.qti.so:libthermalclient.qti.so:libqape.qti.so:libqesdk_ndk_platform.qti.so:liblistenjni.qti.so
12-26 16:27:35.634  1738  4318 W OplusDexOptimizeManager: isFirstNotifyDexLoad: isExistInDelate=false isExistInDexContainer=false
12-26 16:27:35.634  1738  4318 W OplusDexOptimizeManager: isFirstNotifyDexLoad: result=false
12-26 16:27:35.637  2079 11996 I OMX-VENC: venc_dev: stats: avg. fps 37.98, bitrate 3472422
12-26 16:27:35.646  1738  2722 D OplusSecurePayManager: startSecurePayIntent,pkgName:com.xxxxxx.xxxx UserHandle.CURRENT=UserHandle{-2}, mCurrentUserId=0
12-26 16:27:35.647  1738  2722 W ActivityManager: Unable to start service Intent { act=oplus.intent.action.SECURE_PAY_SCAN_RISK pkg=com.coloros.securepay (has extras) mCallingUid=1000 } U=0: not found
```

崩之前 pid 15011 就是样本 App， `nativeloader` 正在加载它的 base.apk 和几个 `framework jar` ，没有 `AndroidRuntime: FATAL EXCEPTION` ，也没有 Java 调用栈，说明还没跑到 Java 层就崩了，是 native 层直接没的。

`--------- beginning of crash` 之后出现 `F libc : Fatal signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x7c27475750，tid = pid = 15011` ，随后 `crash_dump64` （15047）向 `tombstoned` 申请输出并 dump 进程 15011。寄存器和调用栈不在这个 main 日志里，得单独读 crash 日志缓冲区，命令： `adb shell "logcat -b crash -d"`

```yaml
--------- beginning of crash
12-26 16:27:35.655 15011 15011 F libc    : Fatal signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x7c27475750 in tid 15011 (com.xxxxxx.xxxx), pid 15011 (com.xxxxxx.xxxx)
12-26 16:27:35.820 15047 15047 F DEBUG   : Process name is com.xxxxxx.xxxx, not key_process
12-26 16:27:35.820 15047 15047 F DEBUG   : keyProcess: 0
12-26 16:27:35.820 15047 15047 F DEBUG   : *** *** *** *** *** *** *** *** *** *** *** *** *** *** *** ***
12-26 16:27:35.820 15047 15047 F DEBUG   : Build fingerprint: 'OnePlus/OnePlus8T_EEA/OnePlus8T:14/UKQ1.230924.001/R.2018410_4c3-5d1786:user/release-keys'
12-26 16:27:35.820 15047 15047 F DEBUG   : Revision: '0'
12-26 16:27:35.820 15047 15047 F DEBUG   : ABI: 'arm64'
12-26 16:27:35.820 15047 15047 F DEBUG   : Timestamp: 2026-12-26 16:27:35.715084864+0800
12-26 16:27:35.820 15047 15047 F DEBUG   : Process uptime: 1s
12-26 16:27:35.820 15047 15047 F DEBUG   : Cmdline: com.xxxxxx.xxxx
12-26 16:27:35.820 15047 15047 F DEBUG   : pid: 15011, tid: 15011, name: com.xxxxxx.xxxx  >>> com.xxxxxx.xxxx <<<
12-26 16:27:35.820 15047 15047 F DEBUG   : uid: 10079
12-26 16:27:35.820 15047 15047 F DEBUG   : signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x0000007c27475750
12-26 16:27:35.820 15047 15047 F DEBUG   :     x0  ffffffffffffffff  x1  0000000000001000  x2  0000000000000007  x3  0000000000000001
12-26 16:27:35.820 15047 15047 F DEBUG   :     x4  0000000000000109  x5  0000007fc836f150  x6  000000000000002e  x7  3444313039423334
12-26 16:27:35.820 15047 15047 F DEBUG   :     x8  000000000000007d  x9  0000000007c27476  x10 ffffff83d8b8b000  x11 0000000000000001
12-26 16:27:35.820 15047 15047 F DEBUG   :     x12 0000000000000109  x13 0000000000003f00  x14 000000000000000d  x15 0000000000000000
12-26 16:27:35.820 15047 15047 F DEBUG   :     x16 0000007d477d6f20  x17 0000007d4775cd08  x18 0000007d4cfa0000  x19 0000007c27475750
12-26 16:27:35.820 15047 15047 F DEBUG   :     x20 0000000000000000  x21 0000007d43b900a0  x22 0000007c27475000  x23 0000000000001000
12-26 16:27:35.820 15047 15047 F DEBUG   :     x24 b400007c74309510  x25 0000007d43b90020  x26 0000007c265a9000  x27 0000007d4cc58000
12-26 16:27:35.820 15047 15047 F DEBUG   :     x28 0000007c27475760  x29 0000007fc836f270
12-26 16:27:35.820 15047 15047 F DEBUG   :     lr  0000007c264d85f8  sp  0000007fc836f210  pc  0000007c264d861c  pst 0000000060001000
12-26 16:27:35.820 15047 15047 F DEBUG   : 1 total frames
12-26 16:27:35.820 15047 15047 F DEBUG   : backtrace:
12-26 16:27:35.820 15047 15047 F DEBUG   :       #00 pc 000000000000861c  <anonymous:7c264d0000>
```

这组寄存器把现场钉得很死。 `x0 = -1` 是 `libc` 的 `mprotect` 失败后返回的（内核实际返回 -13，意思是「没权限」， `libc` 把它转成 -1，并设 `errno=13` ）； `x2 = 7` 是要申请的权限：读 + 写 + 执行（RWX）； `x1 = 0x1000` 是申请的长度，正好一页，页大小是从 `0x485C4` 的 `getpagesize()` 拿的。 `x22 = 0x7c27475000` 是这一页的起始地址， `x19 = 0x7c27475750 = x22 + 0x750` ，跟崩溃地址 `fault addr` 一模一样；崩在 `pc = 0x7c264d861c` ，也就是匿名段 \[`anonymous:7c264d0000`\] 里的偏移 + `0x861c` 。

按上一篇同一份 SoFixer dump 的换算（把崩溃偏移换成 IDA 里的地址）， `vaddr = 段内偏移 + 0x40000` ：

```
0x861c + 0x40000 = 0x4861c
```

跳到 `0x4861C` ，往上翻就是壳的 `inline hook` 安装器（IDA 反汇编片段）：

```dockerfile
0x485C4  BL              getpagesize
0x485C8  SXTW            X8, W0
0x485CC  ADD             X9, X19, #0x3F
0x485D0  UDIV            X10, X19, X8
0x485D4  UDIV            X9, X9, X8
0x485D8  MUL             X22, X10, X8
0x485E4  MADD            X23, X9, X8, X10
0x485E8  MOV             W2, #7                  ; prot = RWX
0x485EC  MOV             X0, X22                 ; 页对齐起点
0x485F0  MOV             X1, X23                 ; 页对齐长度
0x485F4  BL              mprotect
0x485F8  CMN             W0, #1                  ; ret == -1 ?
0x485FC  B.EQ            loc_48614
0x48600  MOV             W0, #0x10
0x48604  BL              operator new(ulong)
0x4860C  STP             X22, X23, [X0]
0x48610  B               loc_48618
0x48614  MOV             X20, XZR                ; 失败：不分配描述符
0x48618  LSR             X8, X25, #0x20
0x4861C  STR             D8, [X19]               ; ★ pc 落在这里，无条件写 8B 跳板
0x48620  STP             W25, W8, [X19,#8]       ; 再写 8B 跳转目标地址
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e0c2966880b199f.webp)

D8 来自 `0x4856C` 处加载的 `8B` 跳板模板：

```ruby
0x4856C  ADRP            X8, #loc_25E30@PAGE
0x48570  LDR             D8, [X8,#loc_25E30@PAGEOFF]   ; D8 = 0x25E30 处 8B 跳板模板
0x48574  LSR             X8, X28, #0x20
0x48578  STP             W28, W8, [X22,#0xC0]
0x4857C  ADRP            X26, #byte_11953C@PAGE
0x48580  STR             D8, [X22,#0xB8]               ; 同一 8B 模板也存进 hook 描述符 [x22+0xB8]
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/071189c762592537.webp)

`0x25E30` 这 8 字节是个自带目标地址的跳板： `LDR X17,#8` 从「当前位置往后 8 字节」读出目标地址，再 `BR X17` 跳过去。紧跟在两条指令后面的那 8 字节就是目标地址，所以整段不用重定位，把「8 字节跳板 + 8 字节目标地址」连着写到目标页就行。

```
0x25E30  ldr x17, #0x25e38    ; 读 PC+8 = 0x25E38（搬到 x19 后即 [x19+8] 处写入的目标地址）
0x25E34  br  x17              ; 跳过去
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4029b6893da4bd09.webp)

跳到哪由 `0x48598` 附近算出来： `x22` 是 `x19` 往下对齐到整页的起始地址， `ADD X25, X22, #0x20` 算出 `x25 = x22 + 0x20` 。不过两轮 `crash` 里的 `x25` 是 `0x7d43b900a0` 和 `0x7d47060020` ，都不是 `0x7c27475020` ，说明这段指令之后 `x25` 被别的代码复用了，不能照着崩溃现场的 `x25` 去认跳转目标。另外 `x28 = 0x7c27475760 = x19 + 0x10，0x48574..0x48580` 是把跳板模板和 `x28` 拼起来写进 \[`x22+0xB8`\]。具体跳哪儿先不纠结，崩溃点能确定就是往 `x19` 写这 16 字节。

```
0x48598  ADD             X25, X22, #0x20          ; x25 = 对齐页 + 0x20
```

写入崩溃点（ `0x4861C..0x48620` ）

```
0x48618  LSR             X8, X25, #0x20          ; 取 x25 高 32 位
0x4861C  STR             D8, [X19]               ; ★ 写 8B 跳板（LDR X17,#8; BR X17）
0x48620  STP             W25, W8, [X19,#8]       ; 紧接着写 8B 目标地址
```

`LSR X8,X25,#0x20` 拆出目标地址的高 32 位， `STP W25,W8,[X19,#8]` 把完整的 64 位地址分两次写进 \[`x19+8`\]，正好是上面 `LDR X17,#8` 要读的那 8 字节。两段加起来从 `x19` 到 `x19+0x10` 共 16 字节：

```
x19+0x00 : 51 00 00 58 20 02 1F D6   ; LDR X17,#8 ; BR X17
x19+0x08 : <8 字节目标地址>            ; LDR X17,#8 读取的值
```

对比本轮 crash： `x22 = 0x7c27475000，x19 = 0x7c27475750 = fault addr` ；pc 停在 `0x...861C` 的 `STR D8,[X19]` ，往不可写的 `x19` 写这 16 字节跳板。

静态已经定位到崩溃点 `0x4861C` 。 `x0 = -1、x2 = 7、x22 = 0x7c27475000、x23 = 0x1000` ，正好对应 `0x485F4` 那句 `mprotect(x22, x23, 7)` ：想给这一页申请 `读+写+执行` 权限， `libc` 返回 -1（内核给的是 -13，也就是「没权限」）。可 `0x4861C` 没管失败，照旧往 `x19 = x22 + 0x750` 写 16 字节跳板，于是 `SEGV_MAPERR` （写到了不能写的地方）。还差一点：这次 `mprotect` 为什么会被拒。接下来上 stackplz 进行追踪抓死前日志。

查看 uid： `adb shell "pm list packages -U com.xxxxxx.xxxx"`

```
package:com.xxxxxx.xxxx uid:10079
```

清理残留： `adb shell "logcat -c -b crash"`

杀掉进程： `adb shell "su 0 am force-stop com.xxxxxx.xxxx"`

配置文件沿用上一篇的 `detect_cfg_exit.json` （ `openat/read` 、 `mmap/mprotect` 、 `kill/tgkill/exit/exit_group` 等一起装上），命令： `adb shell "cd /data/local/tmp && su 0 /data/local/tmp/stackplz -c /data/local/tmp/detect_cfg_exit.json -u 10079 -j --showtime --getoff -o zzzzzz.log"`

```json
{
  "type": "syscall",
  "points": [
    {"nr": 56,  "name": "openat",      "params": [{"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"}, {"name": "flags", "type": "int"}, {"name": "mode", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 63,  "name": "read",        "params": [{"name": "fd", "type": "int"}, {"name": "buf", "type": "ptr"}, {"name": "count", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 57,  "name": "close",       "params": [{"name": "fd", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 48,  "name": "faccessat",   "params": [{"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"}, {"name": "mode", "type": "int"}, {"name": "flags", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 79,  "name": "newfstatat",  "params": [{"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"}, {"name": "statbuf", "type": "ptr"}, {"name": "flags", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 78,  "name": "readlinkat",  "params": [{"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"}, {"name": "buf", "type": "ptr"}, {"name": "bufsiz", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 222, "name": "mmap",        "params": [{"name": "addr", "type": "ptr"}, {"name": "length", "type": "int"}, {"name": "prot", "type": "int"}, {"name": "flags", "type": "int"}, {"name": "fd", "type": "int"}, {"name": "offset", "type": "int"}, {"name": "ret", "type": "ptr"}]},
    {"nr": 215, "name": "munmap",      "params": [{"name": "addr", "type": "ptr"}, {"name": "length", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 226, "name": "mprotect",    "params": [{"name": "addr", "type": "ptr"}, {"name": "len", "type": "int"}, {"name": "prot", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 220, "name": "clone",       "params": [{"name": "flags", "type": "int"}, {"name": "stack", "type": "ptr"}, {"name": "ptid", "type": "ptr"}, {"name": "ctid", "type": "ptr"}, {"name": "tls", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 93,  "name": "exit",        "params": [{"name": "status", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 94,  "name": "exit_group",  "params": [{"name": "status", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 129, "name": "kill",        "params": [{"name": "pid", "type": "int"}, {"name": "sig", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 131, "name": "tgkill",      "params": [{"name": "tgid", "type": "int"}, {"name": "tid", "type": "int"}, {"name": "sig", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 134, "name": "rt_sigaction","params": [{"name": "signum", "type": "int"}, {"name": "act", "type": "ptr"}, {"name": "oldact", "type": "ptr"}, {"name": "sigsetsize", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 167, "name": "prctl",       "params": [{"name": "option", "type": "int"}, {"name": "arg2", "type": "int"}, {"name": "arg3", "type": "int"}, {"name": "arg4", "type": "int"}, {"name": "arg5", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 172, "name": "getpid",      "params": [{"name": "ret", "type": "int"}]},
    {"nr": 178, "name": "gettid",      "params": [{"name": "ret", "type": "int"}]},
    {"nr": 279, "name": "memfd_create","params": [{"name": "name", "type": "str"}, {"name": "flags", "type": "int"}, {"name": "ret", "type": "int"}]}
  ]
}
```

这里要的就是 `mprotect` 的返回码以及它申请的地址/长度/权限。等输出出现 `start 1 modules` 之后再启动 App： `adb shell "su 0 am start -n com.xxxxxx.xxxx/com.xxxxxx.xxxx.launcher.LauncherActivity"`

崩完筛 `mprotect` 的 `sys_exit` 里所有非 0 返回值，按 `ts` 排序： `adb shell "grep '"point_name":"mprotect"' /data/local/tmp/zzzzzz.log | grep '"event":"sys_exit"' | grep '"arg_name":"ret"' | grep -v '"arg_value":"0"' | sed -E 's/._"ts":([0-9]+)._/\1 &/' | sort -n | cut -d' ' -f2-"`

```
{"event":"sys_exit","comm":"com.xxxxxx.xxxx","ts":7358716577838,"event_id":457,"host_tid":19522,"host_pid":19522,"tid":19522,"pid":19522,"uid":10079,"arg_num":5,"nr":226,"point_name":"mprotect","point_str":"","point_value":[{"arg_name":"addr","reg_index":0,"save_index":1,"reg_value":"0x7c26e94000","arg_type":"ptr","arg_value":"0x7c26e94000"},{"arg_name":"len","reg_index":1,"save_index":2,"reg_value":"0xc3d000","arg_type":"int","arg_value":"12832768"},{"arg_name":"prot","reg_index":2,"save_index":3,"reg_value":"0x7","arg_type":"int","arg_value":"7"},{"arg_name":"ret","reg_index":33,"save_index":4,"reg_value":"0xfffffffffffffff3","arg_type":"int","arg_value":"-13"}],"stack_str":""}
{"event":"sys_exit","comm":"com.xxxxxx.xxxx","ts":7358716598932,"event_id":457,"host_tid":19522,"host_pid":19522,"tid":19522,"pid":19522,"uid":10079,"arg_num":5,"nr":226,"point_name":"mprotect","point_str":"","point_value":[{"arg_name":"addr","reg_index":0,"save_index":1,"reg_value":"0x7c27475000","arg_type":"ptr","arg_value":"0x7c27475000"},{"arg_name":"len","reg_index":1,"save_index":2,"reg_value":"0x1000","arg_type":"int","arg_value":"4096"},{"arg_name":"prot","reg_index":2,"save_index":3,"reg_value":"0x7","arg_type":"int","arg_value":"7"},{"arg_name":"ret","reg_index":33,"save_index":4,"reg_value":"0xfffffffffffffff3","arg_type":"int","arg_value":"-13"}],"stack_str":""}
{"event":"sys_exit","comm":"com.xxxxxx.xxxx","ts":7358716668776,"event_id":457,"host_tid":19522,"host_pid":19522,"tid":19522,"pid":19522,"uid":10079,"arg_num":5,"nr":226,"point_name":"mprotect","point_str":"","point_value":[{"arg_name":"addr","reg_index":0,"save_index":1,"reg_value":"0x7c27475000","arg_type":"ptr","arg_value":"0x7c27475000"},{"arg_name":"len","reg_index":1,"save_index":2,"reg_value":"0x1000","arg_type":"int","arg_value":"4096"},{"arg_name":"prot","reg_index":2,"save_index":3,"reg_value":"0x7","arg_type":"int","arg_value":"7"},{"arg_name":"ret","reg_index":33,"save_index":4,"reg_value":"0xfffffffffffffff3","arg_type":"int","arg_value":"-13"}],"stack_str":""}
```

查看本轮的crash： `adb shell "logcat -b crash -d"`

```yaml
--------- beginning of crash
12-26 18:35:36.182 19522 19522 F libc    : Fatal signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x7c27475750 in tid 19522 (com.xxxxxx.xxxx), pid 19522 (com.xxxxxx.xxxx)
12-26 18:35:36.757 19560 19560 F DEBUG   : Process name is com.xxxxxx.xxxx, not key_process
12-26 18:35:36.758 19560 19560 F DEBUG   : keyProcess: 0
12-26 18:35:36.758 19560 19560 F DEBUG   : *** *** *** *** *** *** *** *** *** *** *** *** *** *** *** ***
12-26 18:35:36.758 19560 19560 F DEBUG   : Build fingerprint: 'OnePlus/OnePlus8T_EEA/OnePlus8T:14/UKQ1.230924.001/R.2018410_4c3-5d1786:user/release-keys'
12-26 18:35:36.758 19560 19560 F DEBUG   : Revision: '0'
12-26 18:35:36.758 19560 19560 F DEBUG   : ABI: 'arm64'
12-26 18:35:36.758 19560 19560 F DEBUG   : Timestamp: 2026-12-26 18:35:36.293422810+0800
12-26 18:35:36.758 19560 19560 F DEBUG   : Process uptime: 2s
12-26 18:35:36.758 19560 19560 F DEBUG   : Cmdline: com.xxxxxx.xxxx
12-26 18:35:36.758 19560 19560 F DEBUG   : pid: 19522, tid: 19522, name: com.xxxxxx.xxxx  >>> com.xxxxxx.xxxx <<<
12-26 18:35:36.758 19560 19560 F DEBUG   : uid: 10079
12-26 18:35:36.758 19560 19560 F DEBUG   : signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x0000007c27475750
12-26 18:35:36.758 19560 19560 F DEBUG   :     x0  ffffffffffffffff  x1  0000000000001000  x2  0000000000000007  x3  0000000000000001
12-26 18:35:36.758 19560 19560 F DEBUG   :     x4  0000000000000109  x5  0000007fc836edf4  x6  000000000000002e  x7  3444313036303734
12-26 18:35:36.758 19560 19560 F DEBUG   :     x8  000000000000007d  x9  0000000007c27476  x10 ffffff83d8b8b000  x11 0000000000000001
12-26 18:35:36.758 19560 19560 F DEBUG   :     x12 0000007ca380d638  x13 0000000000000001  x14 0000000000000000  x15 0000000034000000
12-26 18:35:36.758 19560 19560 F DEBUG   :     x16 0000007d477d6f20  x17 0000007d4775cd08  x18 0000007d4cfa0000  x19 0000007c27475750
12-26 18:35:36.758 19560 19560 F DEBUG   :     x20 0000000000000000  x21 0000007d470600a0  x22 0000007c27475000  x23 0000000000001000
12-26 18:35:36.758 19560 19560 F DEBUG   :     x24 b400007c743094a0  x25 0000007d47060020  x26 0000007c259e9000  x27 0000007d4cc58000
12-26 18:35:36.758 19560 19560 F DEBUG   :     x28 0000007c27475760  x29 0000007fc836f270
12-26 18:35:36.758 19560 19560 F DEBUG   :     lr  0000007c259185f8  sp  0000007fc836f210  pc  0000007c2591861c  pst 0000000060001000
12-26 18:35:36.758 19560 19560 F DEBUG   : 1 total frames
12-26 18:35:36.758 19560 19560 F DEBUG   : backtrace:
12-26 18:35:36.758 19560 19560 F DEBUG   :       #00 pc 000000000000861c  <anonymous:7c25910000>
```

和 stackplz 那三条 -13 对一下。第二条 `mprotect(0x7c27475000, 0x1000, 7) -> -13` ，地址、长度、权限正好是 crash 里的 `x22 / x1(=x23) / x2` 。内核返回 -13（EACCES，没权限）， `libc` 把它包装成 -1 并设 `errno=13` ，所以崩溃现场 `x0 = ffffffffffffffff（-1）` ； `CMN W0,#1` 判断等于 -1 成立，跳到 `0x48614` ，不去分配描述符。接着 `0x4861C` 的 `STR D8,[X19]` 往 `x19 = x22 + 0x750 = 0x7c27475750 = fault addr` 硬写 16 字节跳板，触发 `SEGV_MAPERR` 。第一条 `mprotect(0x7c26e94000, 0xc3d000, 7) -> -13` 说明它先按整份 `libart.so` 映射的大小申请读写执行权限被拒，退回单页后第三条还是 -13。静态和动态能对上。

顺带在同一份 `zzzzzz.log` 里翻了下壳是怎么找到这块内存的： `tid 19522 从 anon@0x7c25910000(r-xp) + 0x8abc` （壳自己的匿名代码段）打开 `/proc/self/maps` （ `ts=7358713804713` ，拿到文件号 87），接着对着这个文件号连续读了 60 多次，每次约 4KB（ `ts=7358713896640～7358715744193` ），读完关掉，然后才在 `ts=7358716577838` 发起第一条 `RWX mprotect` 。壳确实是扫 `/proc/self/maps` 挑要 hook 的内存段的。

继续查这一轮 `tombstone` 自带的 `maps` ，看看到底为什么 `-13` ： `adb shell "su 0 ls -lt /data/tombstones/ | head -3"`

```
total 18488
-rw-rw---- 1 tombstoned system 372753 2026-12-26 18:35 tombstone_21
-rw-rw---- 1 tombstoned system 230101 2026-12-26 18:35 tombstone_21.pb
```

查看： `adb shell "su 0 grep -n -E '7c27475|libart.so|c3c000' /data/tombstones/tombstone_21 | head -100"`

```yaml
12:signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x0000007c27475750
17:    x16 0000007d477d6f20  x17 0000007d4775cd08  x18 0000007d4cfa0000  x19 0000007c27475750
18:    x20 0000000000000000  x21 0000007d470600a0  x22 0000007c27475000  x23 0000000000001000
20:    x28 0000007c27475760  x29 0000007fc836f270
135:memory near x19 (/apex/com.android.art/lib64/libart.so):
136:    0000007c27475730 aa1303e0f943d268 52800022aa1303e1  h.C........."..R
137:    0000007c27475740 97f3213bf904f668 9408d25117ffff87  h...;!......Q...
138:    0000007c27475750 17fffded52800020 910003fda9bf7bfd   ..R.....{......
139:    0000007c27475760 97fffde92a1f03e0 3932d11fd0003188  ...*.....1....29
140:    0000007c27475770 d65f03c0a8c17bfd f9000bf5a9bd7bfd  .{...._..{......
141:    0000007c27475780 910003fda9024ff4 5ac00834a9402009  .O....... @.4..Z
142:    0000007c27475790 cb090115aa0003f3 97fa3a21910012a1  ............!:..
143:    0000007c274757a0 b8356914f9400268 f9400bf5a9424ff4  h.@..i5..OB...@.
144:    0000007c274757b0 d65f03c0a8c37bfd f9000bf7a9bc7bfd  .{...._..{......
 145:    0000007c274757c0 a9034ff4a90257f6 a9402009910003fd  .W...O....... @.
146:    0000007c274757d0 aa0203f3aa0103f4 5ac00a76aa0003f5  ............v..Z
147:    0000007c274757e0 910012e1cb090117 f94002a897fa3a0e  .........:....@.
148:    0000007c274757f0 b4000193b8376916 aa1503e0a94022a9  .i7......"@..... 149:    0000007c27475800 cb0901163840168a 91000ac153185d57  ..@8....W].S.... 150:    0000007c27475810 f100067397fa3a04 78366917f94002a8  .:..s.....@..i6x151:    0000007c27475820 a9434ff454fffec1 f9400bf7a94257f6  ...T.OC..WB...@.
158:    0000007d470600c0 0000007c27475760 0000000000000000  `WG'|........... 171:memory near x22 (/apex/com.android.art/lib64/libart.so):
174:    0000007c27475000 aa1f03e1528000c0 370005c09408c9fa  ...R...........7
175:    0000007c27475010 17ffffefb9400299 aa1403e1aa1403e0  ..@............. 176:    0000007c27475020 b940029997f3abb9 3700027917ffffea  ......@.....y..7 177:    0000007c27475030 540008c1721b073f 529ff9e83627fed9  ?..r...T..'6...R
178:    0000007c27475040 72a01fe82a1903e0 0a080328aa1403e2  ...*...r....(... 179:    0000007c27475050 97ff8aeb321b0101 540035c06b19001f  ...2.......k.5.T 180:    0000007c27475060 52800228b9400299 7100411f0a080328  ..@.(..R(....A.q
181:    0000007c27475070 17ffffe754fffe60 aa1f03e1d0003188  `..T.....1...... 182:    0000007c27475080 aa1903e0f9463919 b900229b97f0d480  .9F.........."..183:    0000007c27475090 360000c8b9400288 aa1f03e1f9400380  ..@....6..@.....
184:    0000007c274750a0 b940028897f14551 aa1903e03707ff88  QE....@....7....
185:    0000007c274750b0 b900229faa1f03e1 b940029997f17d3a  ....."..:}....@.
186:    0000007c274750c0 9408c9e317ffffc4 aa0003faf9000bfa  ................
187:    0000007c274750d0 910063e0b9400008 528027e2aa1503e1  ..@..c.......'.R
190:    0000007c74309480 732e74726162696c 00706269702e006f  libart.so..pibp.
220:    0000007d470600c0 0000007c27475760 0000000000000000  `WG'|...........
261:memory near x28 (/apex/com.android.art/lib64/libart.so):
262:    0000007c27475740 97f3213bf904f668 9408d25117ffff87  h...;!......Q...
263:    0000007c27475750 17fffded52800020 910003fda9bf7bfd   ..R.....{......
264:    0000007c27475760 97fffde92a1f03e0 3932d11fd0003188  ...*.....1....29
265:    0000007c27475770 d65f03c0a8c17bfd f9000bf5a9bd7bfd  .{...._..{......
266:    0000007c27475780 910003fda9024ff4 5ac00834a9402009  .O....... @.4..Z
267:    0000007c27475790 cb090115aa0003f3 97fa3a21910012a1  ............!:..
268:    0000007c274757a0 b8356914f9400268 f9400bf5a9424ff4  h.@..i5..OB...@.
269:    0000007c274757b0 d65f03c0a8c37bfd f9000bf7a9bc7bfd  .{...._..{......
270:    0000007c274757c0 a9034ff4a90257f6 a9402009910003fd  .W...O....... @.
271:    0000007c274757d0 aa0203f3aa0103f4 5ac00a76aa0003f5  ............v..Z
272:    0000007c274757e0 910012e1cb090117 f94002a897fa3a0e  .........:....@.
273:    0000007c274757f0 b4000193b8376916 aa1503e0a94022a9  .i7......"@.....
274:    0000007c27475800 cb0901163840168a 91000ac153185d57  ..@8....W].S....
275:    0000007c27475810 f100067397fa3a04 78366917f94002a8  .:..s.....@..i6x
276:    0000007c27475820 a9434ff454fffec1 f9400bf7a94257f6  ...T.OC..WB...@.
277:    0000007c27475830 d65f03c0a8c47bfd a90c7bfdd10483ff  .{...._......{..
285:    0000007fc836f2a0 0000007d4cc58000 0000007c27475750  ...L}...PWG'|...
317:    0000007fc836f200 0000007c27475750 0000007c27475750  PWG'|...PWG'|...
327:    0000007fc836f2a0 0000007d4cc58000 0000007c27475750  ...L}...PWG'|...
440:--->0000007c'26e94000-0000007c'27acffff r--         0    c3c000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
947:    0000007c'98be0000-0000007c'98d4ffff r--         0    170000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
949:    0000007c'98de0000-0000007c'98e4afff r-x    200000     6b000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
950:    0000007c'98e4b000-0000007c'98e4bfff r-x    26b000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
951:    0000007c'98e4c000-0000007c'98f96fff r-x    26c000    14b000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
952:    0000007c'98f97000-0000007c'98f97fff r-x    3b7000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
953:    0000007c'98f98000-0000007c'98f9bfff r-x    3b8000      4000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
954:    0000007c'98f9c000-0000007c'98f9cfff r-x    3bc000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
955:    0000007c'98f9d000-0000007c'98fddfff r-x    3bd000     41000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
956:    0000007c'98fde000-0000007c'98fdefff r-x    3fe000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
957:    0000007c'98fdf000-0000007c'98fdffff r-x    3ff000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
958:    0000007c'98fe0000-0000007c'98fe0fff r-x    400000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
959:    0000007c'98fe1000-0000007c'9904dfff r-x    401000     6d000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
960:    0000007c'9904e000-0000007c'9904efff r-x    46e000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
961:    0000007c'9904f000-0000007c'991a8fff r-x    46f000    15a000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
962:    0000007c'991a9000-0000007c'991a9fff r-x    5c9000      1000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
963:    0000007c'991aa000-0000007c'993f6fff r-x    5ca000    24d000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
965:    0000007c'995e0000-0000007c'995f0fff r--    a00000     11000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
967:    0000007c'997f0000-0000007c'997f3fff rw-    a10000      4000  /apex/com.android.art/lib64/libart.so (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2627:      #01 pc 0000000000232670  /apex/com.android.art/lib64/libart.so (art::ConditionVariable::WaitHoldingLocks(art::Thread*)+140) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2628:      #02 pc 00000000005a4d50  /apex/com.android.art/lib64/libart.so (art::ThreadPool::GetTask(art::Thread*)+120) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2629:      #03 pc 00000000005a4afc  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Run()+72) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2630:      #04 pc 00000000005a4a0c  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Callback(void*)+164) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2650:      #01 pc 0000000000232670  /apex/com.android.art/lib64/libart.so (art::ConditionVariable::WaitHoldingLocks(art::Thread*)+140) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2651:      #02 pc 00000000005a4d50  /apex/com.android.art/lib64/libart.so (art::ThreadPool::GetTask(art::Thread*)+120) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2652:      #03 pc 00000000005a4afc  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Run()+72) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2653:      #04 pc 00000000005a4a0c  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Callback(void*)+164) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2673:      #01 pc 0000000000232670  /apex/com.android.art/lib64/libart.so (art::ConditionVariable::WaitHoldingLocks(art::Thread*)+140) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2674:      #02 pc 00000000005a4d50  /apex/com.android.art/lib64/libart.so (art::ThreadPool::GetTask(art::Thread*)+120) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2675:      #03 pc 00000000005a4afc  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Run()+72) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2676:      #04 pc 00000000005a4a0c  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Callback(void*)+164) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2696:      #01 pc 0000000000232670  /apex/com.android.art/lib64/libart.so (art::ConditionVariable::WaitHoldingLocks(art::Thread*)+140) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2697:      #02 pc 00000000005a4d50  /apex/com.android.art/lib64/libart.so (art::ThreadPool::GetTask(art::Thread*)+120) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2698:      #03 pc 00000000005a4afc  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Run()+72) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2699:      #04 pc 00000000005a4a0c  /apex/com.android.art/lib64/libart.so (art::ThreadPoolWorker::Callback(void*)+164) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2720:      #02 pc 00000000004c5e44  /apex/com.android.art/lib64/libart.so (art::SignalCatcher::WaitForSignal(art::Thread*, art::SignalSet&)+108) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2721:      #03 pc 00000000004c5678  /apex/com.android.art/lib64/libart.so (art::SignalCatcher::Run(void*)+236) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2761:      #01 pc 000000000053731c  /apex/com.android.art/lib64/libart.so (art::Thread::Park(bool, long)+2428) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2762:      #02 pc 0000000000536550  /apex/com.android.art/lib64/libart.so (art::Unsafe_park(_JNIEnv*, _jobject*, unsigned char, long) (.__uniq.319429422067363160645159987129209045680)+160) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2765:      #05 pc 00000000005b8098  /apex/com.android.art/lib64/libart.so (nterp_helper+152) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
2767:      #07 pc 00000000005b8f54  /apex/com.android.art/lib64/libart.so (nterp_helper+3924) (BuildId: 2452917c4ff69cbb6e75e5512260946b)
```

`tombstone_21` 里最扎眼的就是 440 行这一条：

```
--->0000007c'26e94000-0000007c'27acffff r--         0    c3c000  /apex/com.android.art/lib64/libart.so
```

整份 `libart.so` 被当成一块只读文件映射进来了，跟下面 947–967 行那种一块一块分开的 `r-- / r-x / rw-` 正常分段完全不是一回事。这份映射是 `Vector` 的 `ElfSymbolCache::GetArt()` 用「 `只读打开 + MAP_SHARED + PROT_READ` 」常驻的； `maps` 行里的 `r--s` ，那个 `s` 就是共享标记。

对照 stackplz 抓到的三条 `RWX` 申请：

```
mprotect(0x7c26e94000, 0xc3d000, 7) -> -13   # 起点、长度正好对应上面那份 c3c000 映射（多一页）
mprotect(0x7c27475000, 0x1000,   7) -> -13   # 退回单页重试
mprotect(0x7c27475000, 0x1000,   7) -> -13
```

壳想给 `ART` 装 `inline hook` ，得先把这块改成可读可写可执行（ `RWX` ）。但 Linux 4.19 [`mm/mprotect.c`](https://raw.githubusercontent.com/torvalds/linux/v4.19/mm/mprotect.c) 的 `do_mprotect_pkey()` 在查 SELinux 之前，先做一道更基础的检查：

```c
if ((newflags & ~(newflags >> 4)) & (VM_READ|VM_WRITE|VM_EXEC))
    error = -EACCES;
```

意思是新申请的权限不能超过这块内存原本允许的上限（ `VM_MAYWRITE / VM_MAYEXEC` ）。Vector 用只读方式打开文件，内核建映射时把 `VM_MAYWRITE` 清掉了（ `VM_MAYEXEC` 还在），所以一申请「可写」就直接 `-EACCES` 。退回单页重试，照样 -13。

而 `0x4861C` 压根没看 `mprotect` 成没成：

```
0x4861C  STR  D8, [X19]          ; 8B 跳板 LDR X17,#8; BR X17
0x48620  STP  W25, W8, [X19,#8]  ; 8B 目标地址
```

`x19 = 0x7c27475750` ， `tombstone` 里「 `memory near x19` 」那段显示，它就在那份只读 `libart.so` 里。往只读页硬写 16 字节，最终导致 `SEGV_MAPERR` 。

起先信心满满，推测肯定是 `SELinux` 的 execmod 规则拦的。 `setenforce 0` 切成宽容模式（Permissive，只记不拦）重跑：

```
getenforce = Permissive
stackplz（zzzzzzzzzz.log）：同样三条 mprotect(..., 7) -> -13
crash 依旧：#00 pc 000000000000861c
dmesg / logcat：无 avc: denied { execmod }
```

脸打得挺响，确定跟 `SELinux` 没关系，就是上面那道「内存权限上限」的检查。

最后确认是不是 `Vector` 带进来的：

| 操作  | 结果  |
| --- | --- |
| 关掉插件再跑 | App 正常，无 +0x861C tombstone，maps 里 c3c000 整文件只读行消失 |
| 重新勾选冷启 | 整文件只读行和 +0x861C 崩溃一起回来 |

关插件就没事，开插件就崩，锅在 `Vector` 这边。说白了壳并没有扫「 `Vector` 」字符串，就是两边在 `libart.so` 的内存映射方式上撞了车： `Vector` 多常驻了一份整文件只读映射，壳照着它申请读写执行权限失败， `0x4861C` 还硬往里写跳板，于是 `SIGSEGV` 。

### 写KPM模块

沿用上一篇 KPM 的读侧思路：在 App 读自己的 `/proc/self/maps` 时，钩住内核 `show_map_vma / show_smap` 的返回处（after 回调），看到「 `r--s 共享只读、大小 >= 0xc00000` 、路径是 `/apex/com.android.art/lib64/libart.so` 」这一行，就把 `libart.so` 等长改成 `libarX.so` 。只换一个字母（t 换成 X），行长、总行数、缓冲区计数（ `m->count` ）都不变，肉眼扫过去跟没改一样，壳却认不出它了。关键代码如下：

```objectivec
/* 整文件只读 r--s libart.so 映射：等长改一字节路径，行长/行数/m->count 全不变 */
static int zz_hide_ro_art(char *line, unsigned long len)
{
    static const char needle[] = "/apex/com.android.art/lib64/libart.so";
    static const char repl[]   = "/apex/com.android.art/lib64/libarX.so";
    static const char ro[]     = " r--";
    const char *hit, *rohit;
    unsigned long start = 0, end = 0, off, i = 0;
    int w, h;

    w = 0;
    while (i < len && (h = zz_hexv(line[i])) >= 0 && w < 16) {
        start = (start << 4) | (unsigned long)h; i++; w++;
    }
    if (w == 0 || i >= len || line[i] != '-') return 0;
    i++; w = 0;
    while (i < len && (h = zz_hexv(line[i])) >= 0 && w < 16) {
        end = (end << 4) | (unsigned long)h; i++; w++;
    }
    if (w == 0 || end <= start || end - start < 0xc00000UL) return 0;
    hit = zz_find(line, len, needle, sizeof(needle) - 1);
    if (hit == 0) return 0;
    rohit = zz_find(line, (unsigned long)(hit - line), ro, sizeof(ro) - 1);
    if (rohit == 0) return 0;
    off = (unsigned long)(hit - line);
    {
        unsigned int k;
        for (k = 0; k < sizeof(repl) - 1; k++) line[off + k] = repl[k];
    }
    return 1;
}
```

重新加载 KPM 模块，冷启样本 App，主进程起来后执行 `kpatch kpm ctl0 cloak <pid>` ，把进程号告诉模块，就能正常进主界面了。看看日志是否修改成功，命令： `adb shell "su 0 grep libarX /proc/\$(su 0 pidof com.xxxxxx.xxxx)/maps"`

```
7cdab6d000-7cdb7a9000 r--s 00000000 07:f8 85 /apex/com.android.art/lib64/libarX.so
```

装了 KPM模块之后再抓一轮（zzzzzz_1017.log，模块按 PID 绑定）：主进程 pid 24104 一直活着，3553 次 `mprotect` 全返回 0，一次申请读写执行权限（prot=7）的调用都没有。maps 里那份 `r--s` 整文件 `libart.so` 被改掉后，壳压根没选中这块内存，也就没有 -13。

顺手试了下不绑定进程号的情况：只加载 KPM模块、不执行 ctl0（target=-1），主进程还是按 `+0x861C` 崩；绑定后 `ctl0 <KPM模块> <pid>` 显示命中 120 次（hits=120），主进程正常。

配置一下我们自写的 LSPosed 插件进行测试，发现流量可以成功转发。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/47f454c669e3442f.webp)

重放功能也可以正常使用。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/04f19f12d87dcd8f.webp)

换成官方的LSPosed，下载地址:[https://lsposed.zip/](https://lsposed.zip/) ，发现不使用KPM模块，样本App也能直接打开使用。

### 结论：

所以这壳压根没扫什么 `LSPosed / Vector` 字符串。是 `Vector` 的 `ElfSymbolCache::GetArt()` 多常驻了一份整文件只读的 `libart.so` ，壳按这块申请读写执行权限被内核拒了还硬写跳转代码，才在 `native` 层崩掉；KPM模块在 `maps` 里把这一行路径换一个字母改成 `libarX.so` ，壳就挑不到它了。官方 `LSPosed` 没这份映射，直接正常运行。这下折腾半天的作者真的和自己头像一样，变成纯纯的小丑了。
