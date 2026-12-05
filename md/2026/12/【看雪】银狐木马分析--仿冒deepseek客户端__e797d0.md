---
title: 【看雪】银狐木马分析--仿冒deepseek客户端
source: https://bbs.kanxue.com/thread-293775.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-05T15:18:45+08:00
trace_id: 49a6ad58-b84e-4ba7-bf85-9859ceed2b99
content_hash: da6f194268281adc392ae2fc7c57ec560f06de1e6cd1ec2f3ee93b2ac09c10ce
status: synced
tags:
  - 看雪
  - 恶意样本
  - 反调试
series: null
feed_source: 看雪·逆向工程
ai_summary: 仿冒 DeepSeek 客户端的“银狐”木马在 WinMain 阶段用加权评分判定是否处于虚拟机环境，命中就直接静默退出；该木马按“释放器 → 镂空注入加载器 → C2 远控 DLL → 看门狗”分四段执行，叠加了六类持久化机制。
ai_summary_style: key-points
images_status:
  total: 18
  succeeded: 18
  failed_urls: []
notion_page_id: 42d75244-d011-810e-9a61-d68e564f6117
ioc:
  cves: []
  cwes: []
  hashes:
    - 3ee859ba8b59fc54e1c665ada4c71ae5
    - 4ec8caad30f3e829a10d4584352e1686
    - 5eede74def73795c6d81a08ecb078ae7
    - 68ae0cabadce8467534f8a41e9ca139b4b9a066aa20d154254793bb4eb9a6b17
    - d2545010689e77ebe803a3ec2e84cace
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 仿冒 DeepSeek 客户端的“银狐”木马在 WinMain 阶段用加权评分判定是否处于虚拟机环境，命中就直接静默退出；该木马按“释放器 → 镂空注入加载器 → C2 远控 DLL → 看门狗”分四段执行，叠加了六类持久化机制。
> 
> - **反 VM 机制：** 全局开关 `0x29016` 控制反 VM 功能启停，`sub_1400054A8` 以多因子加权评分（≥6 判定）加两条短路规则判断是否处于沙箱；命中就执行 `return 0` 静默退出。patch 时直接 nop 关键跳转，再用 HxD 对原文件等长覆盖，文件大小不变。
> 
> - **释放文件集：** `payload.bin`（39,541 字节，加密载荷）、`stub.exe`（144,384 字节，负责进程镂空注入）、`LeafChatHost.exe`（168,448 字节，看门狗）、`a64.dll`（核心 C2）；`ArmouryStager.log` 泄露内部代号 Armoury 和完整执行阶段标记。
> 
> - **持久化六路：** 三个 Run 键（自身路径、伪装成 `WindowsDefender` 的 update.exe、带 `--arm-boot` 的看门狗）、CLSID `LocalServer32` COM 劫持、WMI `ArmouryTimer`/`ArmouryConsumer` 定时触发、计划任务 `P-A30BAE5E` 每 `PT1H` 隐藏重复。
> 
> - **通信特征：** `proto=0` 为自定义裸 TCP，绕过 TLS 证书检测；`443 → 80` 端口回退写死在重试代码中，采用 `200ms` 起步的指数退避无限重连；主域名 `jd.macio-china.com`，IP `134.122.200.55`、`45.64.52.179`。
> 
> - **看门狗自毁：** 读 `target.path` 循环 20 次拉起母体；`sub_140001FFC` 中 `DeleteFileW` 销毁配置、`SetFileAttributesW(0x80)` 隐藏自身、`MoveFileExW(...,4)` 借重启自删。处置须断网 → 停守护 → 清持久化 → 删落地文件 → 最后清母体。

## 写在前面

样本为仿冒deepseek客户端的恶意压缩包，获取来源为某论坛分享所得，将样本放至虚拟机后进行PE分析，未检测到壳，但当动态调试过程会秒退，抓取程序执行动作发现并没有释放文件或者进行任何恶意行为，只是在疯狂的读取各系统dll文件，判定为存在反VM，经过patch后跟踪发现该样本的具体逻辑如下图所示：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5a196a7d9526eb7b.svg)

## 主程序

程序名：chat-deepseek.exe  
MD5：3EE859BA8B59FC54E1C665ADA4C71AE5  
SHA256:68ae0cabadce8467534f8a41e9ca139b4b9a066aa20d154254793bb4eb9a6b17  
作用：释放二阶段加载器、恶意载荷、C2通信程序等恶意文件

#### 一. 静态分析

1、反VM函数定位

该样本在 `WinMain` 入口处布置了致命闸门。攻击者通过全局配置开关 `0x29016` （'1'）控制反 VM 功能的启停；一旦触发 `sub_1400054A8` 的多因子沙箱检测，或缺失运行所需的特定参数（ `sub_140004ADC` 校验失败），程序将直接执行 `return 0` 进入静默退出状态。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b302f06e51519bee.png)  
2、发现多因子检测  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ad910f8a43b020fc.png)

截取部分检测特征，各函数对应检测值如下：  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/40c468b2b5b097be.png)

样本反VM采用加权评分（≥6 判定）加两条短路规则，如判定命中则会在 WinMain 入口静默退出

* * *

#### 二. 动态调试--patch

通过计算 IDA 中的 RVA 偏移与实际基址，成功在dbg定位到代码位置

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/42efd2c253a5e8c5.png)  
此处我没有选择优雅patch，而是直接nop掉关键跳转，如下：  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1cf316cfdeedca20.png)  
nop掉之后执行发现程序不会再闪退代表反反VM成功

* * *

#### 三. HxD编辑文件拿到patch后程序

通过 x64dbg 获取到刚才修改指令几个地址的 **文件偏移**，并用 HxD 直接对原文件进行了“等长覆盖”。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/17d3a38a1c7f4857.png)  
因为只是用 `90` 替换了原来的跳转指令，文件大小没有丝毫改变。再次运行打好补丁的 patch.exe已经完全可以正常执行

* * *

#### 四. 行为监控

通过Process Monitor记录该程序的动作

1、文件释放：

|     |     |     |
| --- | --- | --- |
| 落地文件路径 | 操作结果 | 文件角色 / 说明 |
| `...\Local\Microsoft\A30BAE5E\payload.bin` | 写入 39,541 字节 | 加密载荷（随后会被解密并注入） |
| `...\Local\Microsoft\A30BAE5E\stub.exe` | 写入 144,384 字节 | 二阶段加载器（负责进程镂空） |
| `...\Local\Microsoft\833B463E\LeafChatHost.exe` | 写入 168,448 字节 | 看门狗进程（负责互锁拉起） |
| `...\Local\Microsoft\833B463E\target.path` | 写入 156 字节 | 看门狗配置文件（记录主程序路径） |
| `...\Roaming\Armoury\y0YUmsuGTDqIgQTb\a64.dll` | 写入（遇共享冲突） | 核心 C2 远控 DLL（被记事本占用） |
| `...\Roaming\Armoury\y0YUmsuGTDqIgQTb\a64u.dll` | 读取/释放 | C2 DLL 的变体/备份 |
| `...\Local\Microsoft\A30BAE5E\ARMEXE-A30BAE5E`<br><br>等 | 创建（隐藏属性） | 用于单实例互斥锁的隐藏标记文件 |
| `...\Local\Temp\ArmouryStager.log` | 持续写入 | 运行日志文件（泄露了其内部代号 Armoury） |

2、持久化与自启动

|     |     |     |
| --- | --- | --- |
| 触发机制 | 注册表路径 (HKCU 即当前用户) | 写入的数据 (Data) / 详情 |
| **Run 键自启 (1)** | `...\CurrentVersion\Run\chat-deepseek.exe.patch` | 自身原文件绝对路径 |
| **Run 键自启 (2)** | `...\CurrentVersion\Run\WindowsDefender` | `...\Local\Microsoft\A30BAE5E\update.exe`<br><br>（伪装成系统 Defender） |
| **Run 键自启 (3)** | `...\CurrentVersion\Run\G-833B463E` | `"...\LeafChatHost.exe" --arm-boot`<br><br>（拉起看门狗） |
| **COM 组件劫持** | `...\Classes\CLSID\{B8E4A7C2-...}\LocalServer32` | `...\Local\Microsoft\A30BAE5E\stub.exe`<br><br>（随系统组件调用而执行） |
| **WMI事件订阅** | `root\subscription`  <br>（包含 `__EventFilter` 与 `CommandLineEventConsumer` ） | Filter 名称： `ArmouryTimer`  <br>Consumer 名称： `ArmouryConsumer`  <br>用于定时静默触发恶意进程。 |
| **计划任务** | `TaskCache` 注册表键  <br>（任务名： `P-A30BAE5E` ，GUID: `{AE2B6693-FFA6-4A6B-AEA6-C7D8B0942883}` ） | `stub.exe --arm-payload "...\payload.bin"` ，触发周期 `PT1H` （每小时重复、隐藏） |

* * *

## 二阶段加载器

程序名：stub.exe  
MD5:D2545010689E77EBE803A3EC2E84CACE  
作用：镂空注入

#### 一. 静态分析

Main函数分析得出该程序通过 `--arm-payload` 参数指定恶意载荷的位置，如果未指定参数，程序会通过 `GetModuleFileNameW` 获取自身的绝对路径，通过字符串截断操作（寻找最后一个 `\` ）剥离出当前工作目录，并最终拼接为 `%当前目录%\payload.bin` 进行读取。  
（主程序 Loader释放的恶意载荷payload.bin与stub.exe位于同文件夹）

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/125d95203cef0e0c.png)

分析sub_140001420得出stub.exe最终作用为通过创建挂起的notepad.exe，将payload.bin（shellcode)注入内存，修改EIP/RIP后唤醒执行

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/071ef44ba47b7f11.png)

* * *

#### 二. 火绒剑查看进程信息

明显看出stub.exe拉起了notepad.exe，并且在Notepad里有一个a64.dll  
（正好对应到主程序loader释放文件中的a64.dll)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c337be29b885efb0.png)

* * *

## Beach--C2远控最终形态

程序名：a64.dll  
MD5：4EC8CAAD30F3E829A10D4584352E1686  
作用：释放最终恶意行为并连接C2

#### 一、静态分析

将a64.dll扔进IDA里查看，很直观的能看到它要开始进行网络连接，并对连接记录留存日志  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/560c0bac3892a6c4.png)  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/38b52cd167b459af.png)  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/28a1b3ae69745581.png)  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c5d92b8e8e5ca646.png)

#### 二、日志文件分析

日志文件名分别为：ArmouryLogin.log、ArmouryStager.log  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/afbb8bf12b224fba.png)  
1、ArmouryLogin.log：为该病毒的连接日志，域名与通信密钥都打印了出来，日志明确显示 `proto=0` ，证明其通信为自定义裸 TCP 协议，绕过了传统 TLS 证书检测。同时具备 `443 -> 80` 的端口回退机制，并采用 `200ms` 起步的指数退避算法进行无限重连。  
2、ArmouryStager.log：该病毒流程白皮书，具体流程解析如下：

-   **准备工作**：  
    `k32ok` (Kernel32加载完成) -> `CFAok` (调用约定准备完成) -> `apisok` (动态API解析完成)。
-   **环境与配置校验**：  
    `scanMARK` -> `MARKok` (扫描并验证密钥 `y0YUmsuGTDqIgQTb`)。  
    `cfgp=0 p=443 h=jd.macio-china.com` (加载配置：协议0，端口443，域名)。配置里没有 80，证明80 端口应该是它写死在重试代码里的后手
-   **网络与线程初始化**：  
    `ws2o` -> `WSAok` (Winsock 启动完毕) -> `sh32o` (Shell32 初始化完毕)。
-   **核心**：

-   `loginpick` ：挑选 `login.dll` （也就是 `a64.dll` ）。
-   `emb1st` 和 `embhit` ：Embedded first（嵌入式）和 Embed hit（命中）。体现为它没有从磁盘上读取 `a64.dll` ，而是直接从内存里解开了隐藏在 Payload 中的 DLL
-   `llok` -> `embrun` ： `LoadLibrary OK` ，然后 `Embedded Run` （在内存中直接运行恶意 DLL）。

注：在日志中看到了有进程被重新拉起的过程，该操作与此病毒木马最后一个子程序看门狗相关

#### 三、恶意行为分析

|     |     |     |     |
| --- | --- | --- | --- |
| 功能模块 | 对应核心函数 | 关键 API / 特征字符串 | 具体恶意行为描述 |
| **屏幕监控与捕获** | `sub_18000D810` | `BitBlt`<br><br>、 `StretchBlt`<br><br>、 `PrintWindow`<br><br>、 `GetDC` | 通过获取全局屏幕设备上下文，将受害者屏幕画面复制到内存位图（支持指定坐标和缩放），转换为 24 位 RGB 数据流后外发。代码中还包含 `PrintWindow`<br><br>作为兜底方案，用于强制抓取可能受保护或反截屏的桌面窗口。 |
| **特权提升与伪装** | `sub_180013520` | `OpenProcessToken`<br><br>、 `AdjustTokenPrivileges`<br><br>、 `LookupPrivilegeValueW` | 动态调整自身进程令牌，根据传入参数强制开启如 `SeDebugPrivilege`<br><br>（调试特权）等高级权限，从而绕过系统保护，为进程注入、内存读取（如导出 LSASS 凭据）或查杀安全软件扫清权限障碍。 |
| **多会话遍历与令牌窃取** | `sub_1800333E0`<br><br>`sub_1800170A0`<br><br>`sub_18000A880` | `WTSEnumerateSessionsW`<br><br>、 `WTSQueryUserToken`<br><br>、 `DuplicateTokenEx` | 遍历系统当前所有登录会话（含本地及 RDP 远程桌面），区分活跃（ `WTSActive`<br><br>）与连接（ `WTSConnected`<br><br>）状态。窃取活跃用户的身份令牌进行伪装，获取其用户目录路径以实施越权数据窃取；若失败，则通过遍历 `explorer.exe`<br><br>进程强行劫持其令牌。 |

## 看门狗--进程无限拉起

程序名：LeafChatHost.exe  
MD5：5EEDE74DEF73795C6D81A08ECB078AE7  
作用：守护恶意进程

根据之前捕获loader释放文件的记录，还存在一个名为 `LeafChatHost.exe` 的进程，以及它同目录下的 `target.path` 配置文件。

#### 一、静态分析

1、target.path文件通过记事本打开发现里面为主程序loader存储于电脑的绝对路径  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6f9a182bc5bfbbb3.png)

2、LeafChatHost.exe放入ida进行静态分析  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/83449eedae481ebd.png) `LeafChatHost.exe` 并不产生直接破坏，它只负责读取 `target.path` 里的绝对路径，然后会有循环 20 次去拉起主程序的赖皮动作。如果主程序被杀，它就会负责复活，同时该看门狗进程包含自毁机制  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cb57d08cfbe792ba.png)

该机制位于函数sub_140001FFC  
具体执行如下

-   **销毁配置**：调用 `DeleteFileW` 直接物理删除了用来指向母体的配置文件 `target.path` ，防止安全分析人员顺藤摸瓜找到母体路径。
-   **隐藏自身**：使用 `SetFileAttributesW` 将自身文件属性修改为 `0x80` （隐藏），增加被发现难度。
-   **延时自删**：尝试执行 `DeleteFileW` 删除自身看门狗程序。如果删除失败（通常是因为进程正在运行），则调用 `MoveFileExW(..., 4)` 。该参数（ `MOVEFILE_DELAY_UNTIL_REBOOT` ）会在系统注册表的 `PendingFileRenameOperations` 中写入记录，利用 Windows 重启机制，在下次开机时由系统内核完成自删除。

* * *

## IOC

恶意域名： **jd.macio-china.com**

IP：现行IP 134.122.200.55、历史IP 45.64.52.179

## 处置建议

网络封禁：阻断 jd.macio-china.com、macio-china.com；封禁 134.122.200.55、45.64.52.179 的 443 与 80 端口。

主机隔离：隔离确认失陷主机，先断网后处置，避免 C2 下发指令。

记录文中所提供文件名、自启动RUN值位置、WMI、计划任务等信息用于后续清理

处置顺序：断网 → 停守护（LeafChatHost.exe 及随机名宿主、a64 宿主）→ 清持久化（任务/COM/WMI/Run）→ 删落地文件 → 复位隐藏属性 → 最后清母体，避免看门狗复活。

[#VM保护](https://bbs.kanxue.com/forum-4-1-4.htm) [#病毒木马](https://bbs.kanxue.com/forum-4-1-6.htm)
