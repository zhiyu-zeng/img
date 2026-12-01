---
title: 【看雪】关于某考试 Client 的检测分析
source: https://bbs.kanxue.com/thread-293741.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T01:54:23+08:00
trace_id: 18a8ef00-5b71-4741-85c1-1c8439094c05
content_hash: ea4666cb44e5c8bcdd405203de43244e5bd7d45c0ceff8d35f091ae830a0b60a
status: synced
tags:
  - 看雪
  - Windows逆向
  - 恶意样本
series: null
feed_source: 看雪·逆向工程
ai_summary: 该考试客户端主程序用 Zstandard 分块压缩加代码保护，静态恢复后结合未加壳的 `probe.exe`，可摸清其监控维度、告警触发条件与上报协议。
ai_summary_style: key-points
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 42975244-d011-81f9-bdf3-ee1f2ab61b0c
ioc:
  cves: []
  cwes: []
  hashes:
    - 043cb0bcef28e396f0ab93c742b0b558bfa61b4be87cb9c595a440ae3955dd0e
    - 629201259c01a959d7a4c44fc2c80010c6984ac0d413215469df7cd5d1386b05
    - e7897ad9bd08fe84e01139dec9b05d3e407daffcd2a3fbbca6df4b4787e583b8
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 该考试客户端主程序用 Zstandard 分块压缩加代码保护，静态恢复后结合未加壳的 `probe.exe`，可摸清其监控维度、告警触发条件与上报协议。
> 
> - **恢复路径：** 主程序 `.textbss` raw size 为 0，靠文件偏移 `0x28b3f0` 的映射表（6 条 24 字节记录，偏移 + `0x1f70` 基址）定位 6 个 Zstandard frame，共解压 8,548,864 字节贴回对应 RVA；恢复 `.pdata` 后 IDA 才能正常识别函数边界。
> - **Qt 结构：** metaobject 起点需从字符串表指针**前退 16 字节**（SuperData 占两个 qword），据此解析出 44 个 metaobject、42 个 Protobuf descriptor，并确认 11 个监控类（剪贴板、失焦、进程、虚拟机、显示器、远程桌面、共享目录、卷、USB、蓝牙、防火墙）均继承 `BaseMonitor`。
> - **检测字段：** 数据区留有全量 `Win32_Process` 查询、`Win32_Volume`（排除 DriveType=3）、`Win32_Share`（排除 ADMIN$/IPC$）、`WmiMonitorID` 模板；剪贴板通过 HTML/Rich Text 的 `SourceURL:` 提取来源；核心判定逻辑多跳入保护区未追通。
> - **probe 判定：** `probe.exe` 用 libcurl 对 `https://www.baidu.com` 发 HEAD 请求（超时 1000 ms），进程退出码是 `CURLcode` 映射值而非 HTTP 状态码；退出码 0 表示仍能通外网，反而触发 `firewallMalfunctioning`，崩溃/启动失败触发 `probeMalfunctioning`。
> - **协议差异：** `AlertType` 枚举与 Monitor 类不严格对应（剪贴板事件上报值 6 = `PROCESS_EVENT`）；`record_audio_request` 属小程序消息，不能据此断言桌面端默认录音。

最近学校考试，用的监考机非常恶心，考个C语言我剪切代码调试居然报我作弊，所以静态看了一下某考试 Client（2.1.3 Windows x64 发布包）的监控和检测逻辑。外层大概能猜到无非是进程、剪贴板、虚拟机这些，但到底查哪些字段、怎么触发告警、最后怎么往服务端报，还是得进二进制里面核对。

整个过程基本靠静态看，主要用 IDA 9.5、 `objdump` 交叉核对，没有实际把客户端或 probe 跑起来，没连考试服务器。主程序带了打包和代码保护，不少核心检测点跟进去就是变形控制流，懒得继续追了；倒是旁边的 `probe.exe` 逻辑非常干净，和主程序的回调分支正好能对上。这篇文章就简单记一下顺序：先恢复压缩数据、拆 Qt 结构，再看监控模块，最后把 `probe.exe` 这条线完整串起来。

## 一、先把压缩的数据dump出来

主程序 `OMSClient.exe` 只有 2,966,736 bytes，但 `.textbss` 的 virtual size 高达 8,600,200 bytes，raw size 却是 0。入口 RVA 在 `0xa7afd8` ，进去就是栈交换和修改返回地址。从这里硬跟太费时间，所以先去文件里翻有没有现成的压缩块。

扫了一遍搜到 10 处 Zstandard magic，实际能完整解压的只有 6 个 frame（另外 4 处卡在代码区解不出来）。光解压还不够，得知道每块本来应该映射在哪个 RVA。这个对应表在文件偏移 `0x28b3f0` 找到了：前面的 DWORD 是 6，后面正好跟着 6 条 24 字节（ `0x18` ）的记录。

拿第一条记录举例，前四个 DWORD 是：

```
0x1000     目标 RVA
0xfa000    virtual size
0xe094     压缩数据相对偏移
0x6658f    压缩长度
```

第三个值加上固定基址 `0x1f70` ，算出来正好就是第一个 frame 的文件偏移 `0x10004` 。其余五条套用同一公式全都能对上：

| 文件偏移 | 解压长度 | 目标 RVA | 恢复出的内容 |
| --- | --- | --- | --- |
| 0x10004 | 1,021,952 | 0x1000 | 常规业务代码 |
| 0x76593 | 493,056 | 0xfb000 | 字符串、Qt 元数据等 |
| 0x92071 | 47,104 | 0x174000 | 数据区 |
| 0x94021 | 66,560 | 0x18a000 | x64 runtime function 表 |
| 0x9de51 | 5,630,976 | 0x19b000 | 变形代码及相关数据 |
| 0x208b15 | 1,289,216 | 0x6fa000 | 保护区代码与检测数据 |

六块合计 8,548,864 bytes。按这个表把六个段贴回对应 RVA，再把 exception directory 指到恢复出来的 `.pdata` ，里面有 5,540 条有效 runtime function 记录，IDA 认函数边界一下就顺畅多了。

这里拼出来的分析文件我们命名 `OMSClient.analysis.exe` 。因为原始 OEP 和业务 IAT 名称都没恢复（还是 packed 状态的导入表），它不能直接运行，但丢进 IDA 里看 Qt 元数据和业务流已经足够了。下文提到的主程序地址都基于这个分析映像（ImageBase `0x140000000` ）， `probe.exe` 则直接看原文件。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/23e1c49dca3537be.webp)

## 二、顺着 Qt 元数据摸清结构

恢复后的 `.rdata` 里藏着完整的 Qt 字符串表。顺着引用回溯 metaobject，再读 method metadata 和 `static_metacall` ，一共解析出 44 个 metaobject、42 个 Protobuf descriptor 和 180 条翻译文本。

解析 Qt 结构时踩了个小坑：一开始直接从字符串表指针往前退一个 qword 当作 metaobject 起点，结果发现所有地址都偏高了 8 字节。后来对照反汇编里的 `LEA` 引用才看明白，这个版本的 SuperData 占了两个 qword（direct pointer 加 getter），得从字符串表指针往前退 16 字节。

以 `BaseMonitor` 为例，真实起点在 `0x14010ecd0` ：

```
+00  0000000000000000   SuperData direct pointer
+08  0000000140007290   SuperData getter
+10  000000014010ed10   string table
+18  000000014010ed50   method metadata
+20  000000014003e780   static_metacall
```

修正偏移后，我把全部 44 个起点都和代码里的 `LEA` 引用校了一遍，全都对得上。比如 `0x14003e6f0` 返回的正是 BaseMonitor 的元对象地址，Clipboard、Focus、Process 这些类的 superclass getter 全指向它，继承关系这下也实锤了。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f40cd81c061866c.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5c2e01bdb186ca4c.webp)

整理出来的 11 个监控类都在这了，右边留了 `static_metacall` 地址方便定位：

| 类   | 主要信号 | static_metacall |
| --- | --- | --- |
| ClipboardMonitor | suspiciousClipboardChange(sourceURL) | 0x14003ea60 |
| FocusingMonitor | browserLosingFocus() | 0x14003e200 |
| ProcessMonitor | forbiddenProcessOpened，参数含 QList<ProcessInfo> | 0x14003e7b0 |
| VirtualMachineMonitor | runningInVirtualMachine() | 0x14003e0f0 |
| DisplayMonitor | usingBadDisplay、cannotDetectDisplays、usingMultipleDisplays | 0x14003e2f0 |
| RemoteDesktopMonitor | runningInRemoteSession、sharingFunctionIsEnabled | 0x14003e870 |
| SharedFolderMonitor | newSharedFolder(folderNames) | 0x14003e150 |
| VolumeMonitor | volumeMounts(names) | 0x14003e030 |
| USBMonitor | newUSBDevice(devices) | 0x14003e8f0 |
| BluetoothMonitor | newBluetoothDevice(devices) | 0x14003e9b0 |
| FirewallMonitor | firewallMalfunctioning、probeMalfunctioning | 0x14003dea0 |

这 11 个类上面挂着 `MonitorSystem` （ `collectInfo()` 、 `wmiTestFailed()` ）和基类 `BaseMonitor` （ `start()` 、 `stop()` ）。

本来想顺着 `BaseMonitor::start` 看看定时轮询周期设了多久，结果 `0x140040da0` 跳进了 `0x140292ac8` 的保护区； `MonitorSystem::collectInfo` 也一样，从 `0x140037ec0` 跳去了 `0x1405f4c28` 。只有 `BaseMonitor::stop` （ `0x140040ef0` ）没被混淆，里面能看到检查 `this+0x20` 是否为空，非空就对它连续调两个未恢复名字的 IAT 槽，然后清零。另外 `DisplayMonitor::usingMultipleDisplays` 的参数在元数据里其实是 `QMap<QString,QString>` ，不是直观以为的显示器数量整数，看参数表还是有必要的（（（。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9d04b4b9bad09da0.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1e5597736eb17aa4.webp)

## 三、几个监控模块的线索与细节

虽然核心虚函数大都跳进了保护区，但结合可读的信号封装、WMI 查询常量和告警调用，还是能把各模块在干嘛摸个大概。

先看 **ProcessMonitor**。信号参数带的是 `QList<ProcessInfo>` ，配置里也有 `process_black_list` ，数据区 `0x140110b90` 留了一条很直白的 WMI 查询：

```sql
SELECT ProcessId, ParentProcessId, Name, ExecutablePath FROM Win32_Process
```

查询本身没带 `WHERE` 条件，也就是说模板是全量拉取进程 PID、父 PID、名称和路径。但查完之后是全部打包上报，还是只在本地比对黑名单后再发信号，这部分代码在保护区里没追通。

再看 **ClipboardMonitor**。信号参数名直接叫 `sourceURL` ，数据区附近还能看到 `HTML Format` 、 `Rich Text Format` 和 `SourceURL:` 这些关键字，明显是在解析富文本剪贴板里的来源 URL。不过到底读不读剪贴板以及按什么规则判定“可疑”，同样因为虚函数进了保护区没拿到实锤。

追告警分支时倒撞见一个有意思的细节： `0x140036d00` 在处理剪贴板事件时，往报告接口传的枚举值是 `6` 。翻了 Protobuf 协议定义， `6` 对应的居然是 `PROCESS_EVENT` 。这说明服务端协议里的 `AlertType` 枚举名和客户端的 Monitor 类并不是严格一一对应的（？）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d7a01b90e6da729a.webp)

磁盘、共享目录和显示器这边也能在 `.rdata` 找到对应的 WMI 查询模板：

```sql
-- 0x140110860 (VolumeMonitor)
SELECT DeviceID, DriveType, Name FROM Win32_Volume Where DriveType != 3

-- 0x140110950 (SharedFolderMonitor)
SELECT Path FROM Win32_Share WHERE Name != 'ADMIN$' AND Name != 'IPC$'

-- 0x140110a30 (DisplayMonitor)
SELECT UserFriendlyName, ProductCodeID, SerialNumberID FROM WmiMonitorID
```

结合 `volumeMounts(names)` 信号， `VolumeMonitor` 监控的是非本地固定盘的磁盘卷挂载；共享目录排除了 `ADMIN$` 和 `IPC$` ，但有没有进一步过滤其他默认共享还不知道；显示器则去读友好名称、产品 ID 和序列号。

至于 **VirtualMachineMonitor** 和 **RemoteDesktopMonitor**，目前只确认到了信号和 vtable 入口。业务区能看到计算机厂商查询以及 VMware、Parallels 字样，保护区则混着 VirtualBox、QEMU、VirtIO、Wine 的字符串，暂时分不清哪些是业务检测逻辑、哪些是外层壳或保护本身带的；远程桌面确定有 `runningInRemoteSession` 和 `sharingFunctionIsEnabled` 两个信号，具体调的是 WTS API、系统指标还是注册表，也还卡在保护区里。

## 四、probe.exe

相比主程序，旁边的 `probe.exe` 只有 76,288 bytes，导入表主要是 `libcurl.dll` 和 MSVC runtime，没加保护，逻辑一眼看穿。

它的业务 `main` 在 `0x140003810` ，目标地址写死了 `https://www.baidu.com` ，超时写了 `0x3e8` （1000 ms）。顺着 curl option 设置跟过去：

```
0x140005aa0：CURLOPT_TIMEOUT_MS (155) = 1000
0x140005500：CURLOPT_NOBODY (44) = 1
             CURLOPT_CUSTOMREQUEST (10036) = NULL
0x140006157：curl_easy_perform
```

把 `CURLOPT_NOBODY` 设为 1 且清空自定义请求，发出去的就是标准的 **HEAD** 请求。伪代码长这样：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a34a1db03a114a68.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/944ff4e2926a64c9.webp)

```cpp
auto response = HeadRequest("https://www.baidu.com", 1000);
printf("%d %s", response.mapped_error, response.error_text);
return response.mapped_error;
```

这里最容易看错的是 `printf` 打出来的那个整数。往下追字段来源发现， `main` 读取并作为进程退出码返回的是 Response 对象的 `+0x98` ，它实际上来自 `0x14000a170` 对 `CURLcode` 的转换；而通过 `curl_easy_getinfo` 拿到的 HTTP 状态码写在了 `+0x10` 位置， `main` 根本没用它做返回值。

几个常见 CURLcode 映射过去的值如下（完整表放在附件里）：

| CURLcode | probe 返回值 | 对应情况 |
| --- | --- | --- |
| 0   | 0   | 请求无网络错误 |
| 6   | 3   | DNS 解析失败 |
| 7   | 1   | 连接失败 |
| 28  | 8   | 请求超时 |
| 35  | 10  | TLS/SSL 握手错误 |
| 60  | 12  | 证书验证失败 |

所以返回 0 只代表 libcurl 层面连上了并且没报错。同样，1000 ms 也只是单次探测的超时时间。

搞清楚 helper 输出什么以后，再回到主程序找接收端。 `0x140041320` 是个 Qt slot-object 回调，老规矩先判断第一个操作码参数 `a1 == 1` 才进正文，然后从参数数组的 `+8` 和 `+16` 位置拿两个整数。结合附近的 `probe process exit with` 、 `probe process crashed` 日志以及 `QProcess::finished` 的签名，基本能确定这两个数就是 `exitCode` 和 `ExitStatus` 。

回调里面用 Monitor 对象的 `+0x31` 和 `+0x32` 两个字节做状态去重。去掉 Qt 胶水和日志调用，核心分支逻辑整理出来如下：

```cpp
void handleProbeResult(int exitCode, int exitStatus)
{
    if (exitStatus != 0 && !flag32) {
        flag32 = true;
        emit probeMalfunctioning();       // 0x1400413a2
        return;
    }

    if (exitCode != 0) {
        if (flag31) {
            flag32 = false;               // 0x140041490
            flag31 = false;               // 0x140041498
        }
    } else if (!flag31) {
        flag31 = true;                    // 0x14004141d
        emit firewallMalfunctioning();   // 0x140041425
    }
}
```

看懂这段就彻底明白它是干嘛的了：在限制网络（比如只允许访问考试域名）的场景下，如果 `probe.exe` 正常退出且返回 `0` ，说明居然还能通外网百度，网络限制大概率失效了，于是触发 `firewallMalfunctioning` （真狗啊）；如果 probe 自己崩了或者启动失败，才触发 `probeMalfunctioning` 。另外还有个创建失败的回调 `0x140041180` ，同样是检查并置位 `+0x32` 然后报 `probeMalfunctioning` 。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/17afd9d6910aff7c.webp)

顺带一提，第一个判断条件是 `exitStatus != 0 && !flag32` ，也就是说如果 `+0x32` 已经置位过了，即使后面再次异常退出，代码也不会在这里直接 return，而是会顺下去继续检查 `exitCode` 。至于主程序多久拉起一次 probe、受什么前置开关控制，都在保护区里。

## 五、配置下发、媒体控制与上报协议

Protobuf descriptor 恢复出来后，整个客户端受哪些后端开关控制就很清楚了。 `OMSMonitorConfig` 里列了这几个关键字段：

```
homepage              topmost_client
allowed_domains       process_black_list
keyword_black_list    keyword_white_list
rtc_recording         enabled_rtc_roles
restrict_network
```

截图和音视频方面，各层线索能对得上：

-   截图有服务端下发的 `TAKE_SCREENSHOTS` 命令、Qt 侧的 `serverTakeScreenShotsMessageReceived` 信号、 `TakeScreenshotsCommandDetail` 结构，以及 COS/TOS 对象键模板 `OMS_SCREENSHOTS/%1_%2.png` 。
-   摄像头走的是 `TRTCManager` （ `static_metacall` 在 `0x14002b780` ），分派了 `startCamera` 、 `stopCamera` 、 `enterRoom` 、 `switchCurrentCameraDevice` 这几个槽，包里带的是 Tencent LiteAV SDK 10.2.0.4179。不过真进到 native 实现就又跳去保护区了，截图频率、录屏启停条件就没去深究了。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e97fd53715db3158.webp)

最后看上报消息 `ClientReportRequest` ，结构非常简单：

```
ClientReportRequest
  1 type        : AlertType
  2 description : string
  3 attachment  : string
```

除了截图路径，字符串里还能看到 `OMS_PROCESS_INFO/%1/%2.json` 和 `OMS_USB_INFO/%1/%2.json` 这两个附件对象键，加上 `/client/key/cos` 、 `/client/key/tos` 的临时上传凭证接口。注册包里还带了 `device_id` 、 `mac_address` 、 `client_version` 和 `client_edition` 。

关于录音有个地方容易看混：协议文件里确实出现了 `record_audio_request` ，但它其实挂在 `MiniProgramMessage` 下面，并不在桌面端的 `ClientMessage` 里。所以虽然包里带着支持音频采集的 LiteAV SDK，但不能直接拿这个协议字段断言 Windows 客户端默认开启了麦克风录音。

## 六、复核时踩过的坑和待续部分

1.  **CRT 干扰项**： `probe.exe` 里能搜到 `IsDebuggerPresent` ，但实际唯一的调用点（ `0x14000bd1c` ）在 MSVC runtime 的 fast-fail/异常处理路径里；时间函数和 PID/TID 也在 `_security_init_cookie` 附近，不能算成业务层面的反调试或行为收集。
2.  **Qt 代码干扰**： `0x14003fxxx` 附近有一批函数其实是 `qt_metacall` ，并不是 Monitor 的主业务循环。
3.  **未决部分**：目前主要卡在各 Monitor 虚函数表尾部的保护代码里，包括定时器间隔、失焦时长阈值、进程/关键词的具体匹配逻辑，以及上传时的实时序列化结构。

这次分析先整理到这。如果有已经追通保护区分支的大佬，欢迎交流指正。

* * *

## 样本信息与附件说明

本文分析基于离线样本，三个关键文件的 SHA-256 如下：

```
OMSClient.exe
629201259c01a959d7a4c44fc2c80010c6984ac0d413215469df7cd5d1386b05

probe.exe
e7897ad9bd08fe84e01139dec9b05d3e407daffcd2a3fbbca6df4b4787e583b8

OMSClient.analysis.exe（仅用于静态分析的重建映像）
043cb0bcef28e396f0ab93c742b0b558bfa61b4be87cb9c595a440ae3955dd0e
```

随帖附上 `oms-client-2.1.3-static-notes.zip` （约 160 KB），主要放了方便复核的静态产物：

-   `metadata/` ：解析出来的 44 个 Qt metaobject、字符串表、42 个 Protobuf descriptor、180 条翻译以及元对象地址校对记录。
-   `recovery/` ：Zstandard 压缩帧清单及分析映像的节映射表。
-   `evidence/` ：关键函数的 IDA 反编译摘录、 `probe.exe` 和主程序回调的原始反汇编文本，以及完整的 CURLcode 映射表。
-   `verify_samples.mjs` ：只读核对脚本，如果你手头也有相同版本的安装包，直接跑 `node verify_samples.mjs OMSClient.exe probe.exe` 就能验证文件哈希、6 条压缩记录偏移以及 frame magic 是否一致（不会执行目标程序）。

## 附件

- [oms-client-2.1.3-static-notes.zip](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/ed63f3ab1375d75c.zip) （155.98kb，1次下载）
