---
title: 【微信】微软商店也有恶意应用？从假截图工具到 Vinci RAT 的完整攻击链
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486021&idx=1&sn=da236628a7ba92553e9e1aa4b4bbfa6c&chksm=c52f238b554cea3348619ad155759c84c36461f39432ac687cd0aa5cb8f74eac5387bea50104
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:31:43+08:00
trace_id: 3fbb868b-aa36-4d92-b93f-4e3627d522ab
content_hash: 1e1c9e376cfc7666bae71155e6287cbbd6970f5ca021c69f0cf150e589bf567a
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81db-beac-f95ffb2722aa
ioc:
  cves: []
  cwes: []
  hashes:
    - 28ef014272655afc4e5246c1661abf81a7807e2a3e445cbdf00fa73aaab08414
    - 2a4ea0bce6e7d5c182a2af9ac0a6bd040b0fcb3671d8f7342d68a0c0a745128f
    - 422fed3be685f2ccb5bdfbad489584d11e9b266c61eb8c5d521e4f7c7d2ff341
    - 5d05b6b278fe0733ed796ffc9bd322b46d964eeb4f9a72e8737ae9fdb062c0f5
    - 7e68eeee6a3e02a1c80dc743234a51bc32c0b377baa1042b9484b70cde9176f3
    - 8beaa8db7b85c08de59313a53c67e7ed0f1c62cd54991555d41561b68c49808f
    - 8eea1de7ad1e4483b8c92f484662a4d67b7a0343fcfe9a233997a39a9c8bfd96
  domains: []
  tools: []
  techniques: []
---

> 原文标题： Vinci RAT Lives in the Microsoft Store

## 我们发现了什么？

2026 年 11 月初，eSentire 的威胁响应团队（TRU）调查了一起入侵事件。事件始于一次重定向：用户被带到伪造的截图工具网站 **snipp.codes-team\[.\]com**，随后下载了一个由微软签名的商店安装程序，名为 **Snipping-Tool.exe**。运行该程序后，会从微软商店安装一个名为 **"Setup Assistant"** 的 Electron 应用，其发布者为 **"ETPS Ltd"**。

TRU 的分析发现，Setup Assistant 并不是无害的实用工具。该应用经过重度混淆，会持续与 C2（命令与控制）基础设施通信，监控受害者的下载文件夹，并支持执行 C2 下发的 PowerShell 和 JavaScript。攻击者利用这一访问权限启动了恶意 PowerShell 启动器（stager），通过计划任务建立持久化，并拉取了一个此前未被记录过的 PowerShell 远程访问木马（RAT），TRU 将其命名为 **"Vinci RAT"**，名字来自整条攻击链中反复出现的 "vinci" 字符串。

Vinci RAT 是一个功能丰富的 PowerShell 远程访问木马，具备主机指纹采集、安全工具发现、远程与反向 shell 访问、文件投放、基于文件和无文件的 EXE 执行、DLL 执行、内存中 shellcode 执行，以及基于文件和无文件的 PowerShell 执行等能力。这起攻击活动说明，攻击者正在把搜索引擎重定向、伪造软件下载页面、混淆的 Electron 应用和可信软件分发渠道组合起来，以取得对受害者环境的持久访问。

### 攻击链概览

受害者下载了一个伪装成截图工具的微软签名商店安装程序，并被重定向到微软商店安装名为 **Setup Assistant** 的应用。安装完成后，Setup Assistant 执行内嵌的混淆 JavaScript，使位于 **setup-assistant\[.\]com** 的 C2 服务器能够下发并运行任意 PowerShell / JavaScript。随后 C2 下发一条命令来执行 Vinci RAT 启动器，启动器从其 C2 基础设施取回 Vinci RAT，并让攻击者获得对系统的广泛控制，包括远程与反向 shell 访问、文件暂存，以及 DLL、EXE、PowerShell 和 shellcode 执行。

图 1 - 攻击示意图

### 初始访问

初始访问始于受害者搜索某款截图工具时被重定向到伪造的安装站点 **snipp.codes-team\[.\]com**，该站点下载了一个由微软签名的商店安装程序，名为 **Snipping-Tool.exe**。执行该安装包后，便从微软商店安装了 **Setup Assistant**。

根域名 **codes-team\[.\]com** 的 DNS 记录中还存在其他子域，表明攻击者正在冒充 Microsoft Teams、Roblox 等应用的合法软件下载页面，例如 **teams.codes-team\[.\]com**。该根域名注册于 2026 年 3 月 21 日，而微软商店包显示其发布时间为 2026 年 6 月 1 日，这意味着它至少在商店中存活了五个月而未被发现。

图 2 - 针对 Teams 和 Roblox 用户的子域

下图展示了微软商店中列出的 **Setup Assistant** 应用。其应用描述中反复使用破折号字符（**—**），这很可能说明描述文本是由大语言模型（LLM）生成的。

图 3 - 微软商店中的 Setup Assistant 应用

TRU 通过微软商店的滥用举报表单上报该应用后，收到了微软如下回复。微软表示该应用未违反其条款；然而，正如下文所述，该恶意软件明显经过混淆，并充当后门，符合微软文章《微软如何识别恶意软件和潜在有害应用》中所列的标准。

图 4 - 举报微软商店中的恶意应用后收到的拒绝邮件

### Setup Assistant（Vinci 后门）分析

该应用基于 Electron。解包后，我们发现 *main.js* 入口脚本使用 **Obfuscator.io** 进行了混淆——这是一个合法的免费 JavaScript 混淆服务，在多起涉及各类威胁行为者的入侵事件中都曾出现过。该应用充当后门，核心能力是与 C2 保持持久通信，并执行 C2 下发的 PowerShell 和 JavaScript。

图 5 - Setup Assistant 应用中经 Obfuscator.io 混淆的 main.js

我们使用免费开源的 **ben-sb 的 Obfuscator.io 反混淆工具** 对该脚本进行反混淆。下图展示了 Electron 应用完成初始化后调用的脚本方法，其中包括生成受害者 ID、从 C2 服务器获取恶意软件配置、上报受害者的外部 IP 地址，以及与 C2 维持持久心跳连接。

图 6 - 混淆脚本的入口点

#### 受害者标识符生成

下图展示了从受害者计算机名和用户名派生受害者标识符的方法。该值使用以下格式进行 SHA-256 哈希： **SHA256(COMPUTER_NAME + "\\0" + USERNAME + "\\0vinci")**。

图 7 - 派生受害者标识符的方法

#### 获取恶意软件配置

恶意软件会发送 HTTP 请求，从 URL **hxxps://setup-assistant\[.\]com/api/config** 获取其基于 JSON 的恶意软件配置。

图 8 - 获取恶意软件配置的方法

我们分析期间返回的恶意软件配置如下：

```json
{
  "cloakingEnabled": true,
  "cloakingUrl": "",
  "watchNames": [
    "MSTeamsSetup.exe",
    "Reader_install.exe"
  ],
  "landingWatch": false,
  "needsCloak": true,
  "backgroundMode": true,
  "checkIpFromApp": true
}
```

恶意软件配置的各个字段如下表所述：

| **字段** | **说明** |
| :--- | :--- |
| cloakingEnabled | 未处理 |
| cloakingUrl | 未处理 |
| watchNames | 需要在受害者下载目录中监控的文件名。一旦匹配，就向 C2 URL hxxps://setup-assistant\[.\]com/api/telemetry 发送 HTTP POST 请求，并通过运行 C2 下发的 JavaScript 或 PowerShell 来处理 C2 的响应 |
| landingWatch | 协调被监控的下载 |
| needsCloak | 布尔值，表示是否应在受害者的默认浏览器中打开由 C2 下发的 URL，该 URL 通过 hxxps://setup-assistant\[.\]com/api/content?device=<victim_id> 获取 |
| backgroundMode | 控制恶意软件是否继续通过 HTTP POST 向 C2 URL hxxps://setup-assistant\[.\]com/api/collect 发送心跳 |
| checkIpFromApp | 控制恶意软件是否通过 hxxps://api.ipify\[.\]org/?format=json 获取受害者外部 IP，并上报到 C2 服务器 URL hxxps://setup-assistant\[.\]com/api/telemetry |

#### C2 驱动的代码执行

有两条执行路径可以触发任意 PowerShell 或 JavaScript 执行。第一条发生于某个下载文件名与恶意软件配置中 watchNames 列表的条目匹配时；第二条发生于 C2 服务器通过 URL **hxxps://setup-assistant\[.\]com/api/update-status?device=<victim_id>** 发起更新操作时。

PowerShell 命令使用以下命令之一执行，其中第一条命令从标准输入读取 PowerShell 载荷，而 JavaScript 执行则使用 Node.js 内置方法 **vm.runInNewContext**。

• powershell.exe -NoProfile -NonInteractive -Command -

• powershell.exe -NoProfile -NonInteractive -EncodedCommand <BASE64>

图 9 - 执行任意 C2 下发 JavaScript 的方法

### Vinci RAT 启动器分析

TRU 在受害者机器上观察到，Vinci RAT 启动器被配置为通过计划任务运行一条 PowerShell 命令。该命令执行以下功能：

• 通过把 **ScanContent** 方法句柄的 Value 属性替换成自己的值来禁用 AMSI（反恶意软件扫描接口）。

• 通过 **GetConsoleWindow/ShowWindow** API 隐藏其窗口。

• 基于受害者 **HKLM\\SOFTWARE\\Microsoft\\Cryptography\\MachineGuid** 注册表值的最后 16 个十六进制字符派生受害者标识符。

• 通过 WinHttp.WinHttpRequest.5.1 COM 对象与位于 **http://monkeysholder\[.\]info/api.php** 的 C2 建立通信，使用的 user agent 为： **Mozilla/5.0 (Windows NT 10.0; Win64; x64 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36**。

• 创建计划任务以实现持久化。任务运行时，其 PowerShell 代码会在开头设置一个全局变量，之后通过发送一个将 **Request-Id** 头设为 **1** 的特殊请求，从 C2 取回 Vinci RAT。

下图展示了 TRU 在此次事件中发现的轻度混淆启动器代码。

图 10 - 计划任务中轻度混淆的 PowerShell 启动器

反混淆后的启动器脚本如下图所示，它负责禁用 AMSI，并从 **hxxp://monkeysholder\[.\]info/api.php?d5758ec1** 获取完整的 Vinci RAT 启动器。响应会先从十六进制格式转换，再使用随机生成的 4 字节 XOR 密钥解密——该密钥由一个整数（此处为 **54645**）派生，转换为字节（十六进制为 **75d50000**），随后通过 **Invoke-Expression** （iex）调用。

图 11 - 计划任务中反混淆后的 PowerShell 启动器

#### C2 通信

启动器使用 **WinHttp.WinHttpRequest.5.1** COM 对象建立 C2 通信以取回 Vinci RAT，并向 **hxxp://monkeysholder\[.\]info/api.php** 发送 HTTP GET 请求。 **api.php** 端点专用于启动器请求，而 **index.php** 处理来自 Vinci RAT 的请求。这些请求包含下表所述的自定义头。启动器的 C2 通信模式与 Vinci RAT 使用的协议高度相似，但存在一些明显差异，我们将在 Vinci RAT 章节中介绍。

| **请求头** | **说明** |
| :--- | :--- |
| Client-Id | 由 MachineGuid 注册表值派生的受害者机器唯一标识符 |
| Client-Version | 补零的版本字符串，例如 01010000 表示 1.1.0.0 |
| Request-Id | 首次运行时为 **51**，返回同一个 Vinci RAT 启动器；如果启动器由持久化的计划任务运行（已设置全局变量 **\_s05F**）则为 **1** |
| Trace-Session | 随机 8 字符小写十六进制字符串 |
| Trace-Unique | 二进制字符串，例如 00000001 |
| Trace-Id | 随机 8 字符小写十六进制字符串，用于派生传输 XOR 密钥。C2 和客户端都会将该值转换为 32 位小端整数，再格式化为 8 字符十六进制字符串，用于加密和解密。 |
| User-Agent | 格式错误的 user agent 字符串：Mozilla/5.0 (Windows NT 10.0; Win64; x64 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36 |
| Accept | \*/\* |
| Accept-Language | en-US,en;q=0.9 |

下图展示了用于取回 Vinci RAT 的 C2 请求的 PCAP 抓包。C2 响应为十六进制格式，并使用由 **Trace-Id** 头值派生的密钥进行 XOR 加密，如上表所述。

图 12 - 启动器请求 Vinci RAT 的 PCAP 抓包

以下 Python 代码从上一张图中显示的 **Trace-Id** 头值 **5a6023a2** 派生 XOR 密钥。使用派生出的 XOR 密钥 **a223605a** 在 CyberChef 中解密 C2 响应，即可还原出 Vinci RAT 的 PowerShell 载荷。

```python
xor_key = int.from_bytes(bytes.fromhex("5a6023a2"), byteorder="little")
print(f"{xor_key:08x}")
# a223605a
```

图 13 - 在 CyberChef 中解密 Vinci RAT

#### 持久化

首次执行时，Vinci RAT 启动器通过创建并启动一个计划任务来建立持久化。该任务动作会启动一个包含前述轻度混淆启动器代码的进程，该进程随后下载、解密并调用 Vinci RAT PowerShell 载荷。

图 14 - 包含启动器命令的计划任务

负责创建启动器计划任务的方法如下图所示，它从 Base64 解码启动器 PowerShell，并把计划任务触发器配置为每 10 分钟运行一次。

图 15 - 解码 Vinci RAT 启动器，创建计划任务实现持久化

#### 通过方法句柄指针替换绕过 AMSI

在整段 PowerShell 脚本中，恶意软件使用了一种已知的 AMSI 绕过技术：把 AMSI **ScanContent** 方法的内部运行时句柄指针替换成自己的指针，从而有效地禁用该进程内的 AMSI 扫描。

它首先枚举当前程序集中的所有类型，并用正则表达式 " **iUtils ∗ ∗ " 匹配 ∗ ∗ S y s t e m.M a n a g e m e n t.A u t o m a t i o n.A m s i U t i l s ∗ ∗ 类型。接着使用正则表达式 ∗ ∗ " c a n C o n t e n t \*\*" 匹配 \*\*System.Management.Automation.AmsiUtils\*\* 类型。接着使用正则表达式 \*\*"canContent "** 定位该类型中的 **"ScanContent"** 方法，然后在名为 **"B0"** 的类中定义一个名为 **"A0"** 的替换方法。它从该替换方法的 method handle 中取出 **Value** 属性，并使用 **System.Runtime.InteropServices.Marshal::Copy** 覆盖 ScanContent 的 method handle 的 Value 属性。

图 16 - 通过替换 ScanContent 方法句柄的 Value 属性绕过 AMSI

### Vinci RAT 分析

Vinci RAT 约有 800 行 PowerShell，具备以下能力：

• **指纹采集：** 收集计算机名、用户名、Windows 版本、操作系统/进程架构、区域设置、时区、运行时长、已安装的安全工具，以及 Active Directory 域。

• **权限检查：** 检查是否能在 HKLM\\Software 下创建和删除注册表值。

• **受害者 ID 生成：** 从机器的 MachineGuid（最后 16 个十六进制字符）派生受害者标识符。

• **远程 shell：** 通过 **cmd.exe** 运行 C2 下发的命令，并把标准输出回传给 C2。

• **载荷暂存：** 默认将 C2 下发的文件保存到 **ProgramData** 下。

• **EXE 执行：** 根据操作者指定的标志，Vinci RAT 可以用多种方式执行 C2 下发的载荷：把载荷写入 **%TEMP%** 并直接启动、通过 WMI 启动，或在内存中执行——分配内存、把载荷写入该区域、解析 PE 入口点，并通过 **CreateThread** 把执行权转移过去。

• **DLL 执行：** 通过 **rundll32.exe** 运行 DLL，或使用 **LoadLibraryA** 把 DLL 直接加载进 PowerShell 进程。

• **PowerShell 执行：** 从磁盘或作为 Base64 编码命令运行 C2 下发的脚本，窗口隐藏并捕获标准输出。

• **Shellcode 执行：** 分配 **PAGE_READWRITE** 内存，把 C2 下发的 shellcode 字节数组复制进去，将内存保护改为 **PAGE_EXECUTE_READWRITE**，并在当前进程上下文中新建线程执行该 shellcode。

• **反向 shell：** 连接到攻击者指定的 TCP 地址并绑定 stdin/stdout。

#### C2 通信

恶意软件通过 HTTP POST 与 C2 端点 **hxxp://monkeysholder\[.\]info/index.php?<random-string>** 通信，用于注册、获取命令和提交结果。

| **请求头** | **示例值** | **说明** |
| :--- | :--- | :--- |
| Host | monkeysholder\[.\]info | C2 主机名 |
| Content-Type | application/octet-stream | 默认类型，请求体包含二进制数据 |
| Client-Id | 0123456789abcdef | 受害者标识符（与 Vinci RAT 启动器相同） |
| Client-Version | 02010000 | 补零的版本字符串，例如 2.1.0.0 |
| Request-Id | 0   | 请求类型：0 获取命令，1 提交指纹数据，2 提交命令结果 |
| Request-Status | 1   | 返回命令结果 |
| Trace-Id | 1234567890abcdef | 客户端用于加密请求体的 XOR 密钥 |
| Content-Length | 0   | 请求体大小（获取命令时为 0） |
| Connection | close | 指示 C2 在当前 HTTP 事务完成后立即终止会话 |

#### 安全软件发现

Vinci RAT 依次检查以下安全工具的安装目录。例外的是 Microsoft Defender（通过 **DisableAntiSpyware** 注册表值识别）和 Microsoft Defender for ATP（通过 **Windows Advanced Threat Protection\\Status** 注册表路径识别）。

• Microsoft Defender

• Kaspersky

• ESET

• Avast

• AVG

• Bitdefender

• McAfee

• Trend Micro

• Sophos

• Norton

• CrowdStrike

• SentinelOne

• Carbon Black

• Cylance

• Panda

• F-Secure

• Dr.Web

• Microsoft Defender for Endpoint

#### EXE 执行

根据操作者指定的标志，Vinci RAT 可以用多种方式执行 C2 下发的载荷：把载荷写入 **%TEMP%** 并直接启动、通过 WMI 启动，或在内存中执行——分配 **PAGE_EXECUTE_READWRITE** 内存、把载荷写入该区域、在载荷中解析 DOS 头 **MZ + 28** 处（IMAGE_DOS_HEADER.e_res）存储的偏移量，并通过 **CreateThread** 把执行权转移到解析出的入口点。

图 17 - EXE 执行（基于文件）

图 18 - EXE 执行（无文件）

#### DLL 执行

C2 下发的 DLL 会被暂存到受害者的 TEMP 目录，并使用 **rundll32.exe** 或 **LoadLibraryA** 执行。下图展示了前者对应的例程。

图 19 - DLL 执行（基于文件）

#### PowerShell 执行

Vinci RAT 支持使用以下两条命令行执行 C2 下发的无文件和基于文件的 PowerShell：

• powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\\Users\\User\\AppData\\Local\\Temp\\<RANDOM_INTEGER>.ps1

• powershell.exe -NoProfile -NonI -W Hidden -enc <BASE64>

图 20 - PowerShell 执行（基于文件）

图 21 - PowerShell 执行（无文件）

#### Shellcode 执行

Vinci RAT 执行 shellcode 的方式是：通过 **VirtualAlloc** 分配一个 **PAGE_READWRITE** 缓冲区，把 shellcode 字节数组复制进去，用 **VirtualProtect** 将缓冲区保护改为 **PAGE_EXECUTE_READ**，然后调用 **CreateThread** 把执行权转移给该 shellcode。

图 22 - 通过 CreateThread 执行 shellcode

#### 反向 shell

反向 shell 会连接到 C2 指定的主机和端口，启动 **cmd.exe /K chcp 65001** 以把 shell 配置为使用 UTF-8 字符编码，并在连接上重定向标准输入和输出，使攻击者能够交互式执行系统命令。

图 23 - 反向 shell 方法的截断视图

## 我们做了什么？

• 我们团队的 **7×24 小时 SOC 网络分析师** 代表客户主动隔离了受影响主机，以遏制感染。

• 我们向客户通报了事件详情，并协助进行了补救。

• TRU 正在密切监控涉及 Vinci RAT 的攻击活动，并为 **eSentire MDR for Endpoint**、 **eSentire MDR for Log** 和 **eSentire MDR for Network** 开发最新的检测内容。

## 从这期 TRU Positive 中可以学到什么？

• 尽管微软有恶意软件审核流程，一个名为 **"Setup Assistant"** 的恶意应用仍然被发布到了微软商店。该应用是一个经过混淆的 Electron 后门，使 C2 能够下发执行 PowerShell，并最终部署了 **Vinci RAT**——一个具备远程与反向 shell 访问，以及基于文件和无文件的 PowerShell、shellcode、DLL 和 EXE 执行能力的 PowerShell 远程访问木马。

• AMSI 绕过仍被用于基于 PowerShell 的入侵。针对 **ScanContent** 的方法句柄指针替换是一个很强的行为信号，表明 PowerShell 活动是恶意的，尤其是当它与可疑的 PowerShell 命令行同时出现时，例如 **powershell.exe -NoProfile -NonInteractive -Command -**、 **powershell.exe -NoProfile -NonInteractive -EncodedCommand**、 **powershell.exe -NoProfile -ExecutionPolicy Bypass -File** 或 **powershell.exe -NoProfile -NonI -W Hidden -enc**。

• 其他信号包括：运行编码或混淆 PowerShell 的计划任务；对 **/api.php**、 **/index.php**、 **/api/config**、 **/api/update-status**、 **/api/telemetry** 等路径的 C2 请求；以及 **Client-Id**、 **Client-Version**、 **Request-Id**、 **Trace-Id**、 **Trace-Session**、 **Trace-Unique** 等自定义 HTTP 头。

## 威胁响应团队（TRU）的建议

• 不应把"在微软商店上架"当作应用安全的证明。企业应通过 GPO、AppLocker、WDAC 或 Intune 限制微软商店应用的安装，并要求在批准未知、采用率低或信誉低的应用之前进行安全审查。

• 实施钓鱼与安全意识培训（PSAT）计划，用真实场景教育员工。

• 与提供 7×24 小时多信号托管检测与响应（MDR）服务的供应商合作，获得完整的攻击面可见性、7×24 小时威胁狩猎与阻断，以及快速威胁响应，防止攻击者在环境中横向扩散。

• 不过，企业至少应使用下一代杀毒软件（NGAV）或终端检测与响应（EDR）解决方案来检测和遏制威胁。

## 入侵指标（IoC）

• 入侵指标见下表。

| **类型** | **值** | **说明** |
| :--- | :--- | :--- |
| 域名  | snipp.codes-team\[.\]com | 微软商店安装程序下载域名 |
| 域名  | setup-assistant\[.\]com | Electron 版 Vinci 后门 C2 |
| 域名  | monkeysholder\[.\]info | Vinci RAT C2 |
| IPv4 | 67.43.239\[.\]139 | Vinci RAT C2 的 A 记录（AS 36666 GloboTech Communications） |
| 文件  | 8beaa8db7b85c08de59313a53c67e7ed0f1c62cd54991555d41561b68c49808f | Snipping-Tool.exe（Setup Assistant 的微软商店安装程序） |
| 文件  | 28ef014272655afc4e5246c1661abf81a7807e2a3e445cbdf00fa73aaab08414 | Vinci 后门（混淆） |
| 文件  | 422fed3be685f2ccb5bdfbad489584d11e9b266c61eb8c5d521e4f7c7d2ff341 | Vinci 后门（反混淆） |
| 文件  | 8eea1de7ad1e4483b8c92f484662a4d67b7a0343fcfe9a233997a39a9c8bfd96 | Vinci RAT 启动器（混淆） |
| 文件  | 5d05b6b278fe0733ed796ffc9bd322b46d964eeb4f9a72e8737ae9fdb062c0f5 | Vinci RAT 启动器（反混淆） |
| 文件  | 7e68eeee6a3e02a1c80dc743234a51bc32c0b377baa1042b9484b70cde9176f3 | Vinci RAT（混淆） |
| 文件  | 2a4ea0bce6e7d5c182a2af9ac0a6bd040b0fcb3671d8f7342d68a0c0a745128f | Vinci RAT（反混淆） |

## 参考资料

• https://learn.microsoft.com/en-us/windows/apps/publish/store-policies

• https://github.com/ben-sb/obfuscator-io-deobfuscator

### 关于 eSentire 威胁响应团队（TRU）

eSentire 威胁响应团队（TRU）是业界领先的威胁研究团队，致力于帮助组织提升韧性。TRU 由精英威胁猎手和研究人员组成，为我们的 7×24 小时安全运营中心（SOC）提供支持，在 eSentire XDR 云平台上构建威胁检测模型，并作为您安全团队的延伸，持续改进我们的托管检测与响应服务。通过提供覆盖整个攻击面的完整可见性，执行全球威胁扫描，以及由原创威胁研究增强的、由假设驱动的主动威胁狩猎，我们专注于防御您的组织免受已知和未知威胁的侵害。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
