---
title: 【微信】微软商店里的 Vinci RAT：签名安装器、Electron 壳与 PowerShell 木马
source: https://mp.weixin.qq.com/s/j69-K6gPtZUof25ofmS1Fg
source_host: mp.weixin.qq.com
clip_date: 2026-11-29T08:21:46+08:00
trace_id: 82ee7394-f190-4978-b25b-0f972ebf789a
content_hash: d29aa3dd11e31e44d4207eac070977a508bef72fb4b7322f2e4b8d5c76e597b2
status: synced
tags:
  - 微信
  - 恶意样本
  - EDR绕过
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: 攻击者利用微软签名的商店安装器和通过审核的 Electron 应用投递 Vinci RAT，借助操作系统信任链获得持久远程控制。
ai_summary_style: key-points
images_status:
  total: 23
  succeeded: 23
  failed_urls: []
notion_page_id: 42775244-d011-8153-95fa-d41fa547e715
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

> 💡 **AI 总结（key-points）**
>
> 攻击者利用微软签名的商店安装器和通过审核的 Electron 应用投递 Vinci RAT，借助操作系统信任链获得持久远程控制。
> 
> - **投递链：** 假截图站 snipp.codes-team[.]com 提供微软签名的 Snipping-Tool.exe，诱导安装商店应用 Setup Assistant；根域注册于 2026-03-21，商店包 2026-06-01 发布，报告时仍在架至少五个月。
> - **Electron 后门：** main.js 经 Obfuscator.io 混淆，从 setup-assistant[.]com 拉取配置并保持心跳，监视 Downloads 中的 MSTeamsSetup.exe、Reader_install.exe，命中后通过 `powershell -Command -` 或 `vm.runInNewContext` 执行 C2 下发代码。
> - **stager 与持久化：** 计划任务每 10 分钟运行轻度混淆 PowerShell，替换 AMSI `ScanContent` 方法句柄的 Value 属性以禁用扫描，用 MachineGuid 后 16 位生成 Client-Id，从 monkeysholder[.]info/api.php 取十六进制 XOR 加密载荷并 `iex` 执行。
> - **Vinci RAT 能力：** 约 800 行 PowerShell，支持主机指纹与安全软件发现、远程/反弹 shell、文件暂存、EXE/DLL/shellcode 及无文件/落地 PowerShell 执行；C2 使用 Request-Id、Trace-Id 等自定义头。
> - **检测建议：** 不应把商店上架当作安全证明，应通过 GPO、AppLocker、WDAC 或 Intune 限制商店应用安装；重点告警计划任务中的混淆 PowerShell、AMSI 句柄替换及 /api.php、/api/config 等 C2 路径。

**赛博生存指南** *2026年11月26日 22:25*

> 原文：https://www.esentire.com/blog/vinci-rat-lives-in-the-microsoft-store  
> 作者：eSentire Threat Response Unit（TRU）  
> 发布时间：2026-11-24  
> 翻译模型：DeepSeek V4.1 Flash  
> 质量评分：★★★★☆（4/5） ｜ 标签：恶意软件 · EDR 绕过 · 持久化 · 检测基础设施

**AI 摘要**：eSentire TRU 复盘了一起入侵：受害者搜索截图工具时被重定向到假站 snipp.codes-team\[.\]com，下载了微软签名的商店安装器，最终装上微软商店里的 “Setup Assistant”——一个用 Obfuscator.io 混淆的 Electron 后门。C2 随后下发 PowerShell stager，取回约 800 行的 PowerShell RAT “Vinci RAT”，具备反弹 shell、远程 shell、无文件与落地式 EXE、DLL、shellcode、PowerShell 执行等能力。stager 通过替换 AMSI **ScanContent** 方法句柄的 Value 属性关掉 AMSI，并用 MachineGuid 后 16 位十六进制字符生成受害 ID。该商店包 2026-06-01 发布，报告时仍在架，存续至少五个月。

RAT 本身不算复杂，值得看的是它进来的方式。过去一年本仓库陆续记过 HTML Smuggling、SVG Smuggling 和 Com 钓鱼扩展 C2，都是把载荷塞进不起眼的载体；这次载荷的“外壳”直接是微软签名的商店安装器和一个通过审核的商店应用，投递层借用了操作系统的信任链。文中三处细节与检测直接相关：签名安装器如何把用户导向 Store、Electron 壳如何把 Node 的解释执行面变成远程命令通道、AMSI 句柄替换在 PowerShell 里具体怎么写。

## 我们发现了什么？

2026 年 11 月初，eSentire 威胁响应单元（TRU）调查了一起入侵。起点是受害者被重定向到一个假冒的截图工具站点 **snipp.codes-team\[.\]com**，下载了一个微软签名的商店安装器 **Snipping-Tool.exe**。运行之后，装上的是 **“Setup Assistant”**——一个由 **“ETPS Ltd”** 发布在微软商店的 Electron 应用。

TRU 的分析显示，Setup Assistant 并不是什么无害的小工具。这个应用做了重度混淆，持续与 C2 基础设施通信，监视受害者的 Downloads 文件夹，并且能执行 C2 下发的 PowerShell 与 JavaScript。攻击者借这条通道启动了恶意的 PowerShell stager，通过计划任务建立持久化，再取回一个此前未被记录的 PowerShell RAT，TRU 将其命名为 **“Vinci RAT”**，名字来自攻击链中反复出现的 “vinci” 字符串。

Vinci RAT 功能齐全，能力包括主机指纹采集、安全工具发现、远程 shell 与反弹 shell、文件投放、落地式与无文件 EXE 执行、DLL 执行、内存 shellcode 执行，以及落地式与无文件 PowerShell 执行。这起行动很能说明攻击者的组合拳：搜索引擎重定向、假软件下载页、混淆的 Electron 应用，再加上可信的软件分发渠道，合起来拿到对受害者环境的持久访问。

### 攻击链概览

受害者下载了一个伪装成截图工具的微软签名商店安装器，被重定向到微软商店安装名为 **Setup Assistant** 的应用。装上之后，Setup Assistant 执行内嵌的混淆 JavaScript，让位于 **setup-assistant\[.\]com** 的 C2 服务器可以下发并运行任意 PowerShell / JavaScript。C2 随后下发命令执行 Vinci RAT stager，stager 从 C2 基础设施取回 Vinci RAT，攻击者由此获得对系统的广泛控制，包括远程 shell 与反弹 shell、文件暂存，以及 DLL、EXE、PowerShell 和 shellcode 执行。

![图 1 攻击链示意图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3a0cfe48ea31f610.png)

*图 1：攻击链示意图*

### 初始访问

初始访问从受害者搜索截图工具开始。搜索把他导向一个假的安装站点 **snipp.codes-team\[.\]com**，该站点下载了一个微软签名的商店安装器 **Snipping-Tool.exe**。运行这个包，就从微软商店装上了 **Setup Assistant**。

根域名 **codes-team\[.\]com** 的 DNS 记录里还有若干子域名，说明攻击者正在仿冒 Microsoft Teams、Roblox 等应用的合法下载页，例如 **teams.codes-team\[.\]com**。根域名注册于 2026 年 3 月 21 日，而微软商店的包信息显示其发布于 2026 年 6 月 1 日，也就是说，它已在商店上架至少五个月而未被发现。

![图 2 针对 Teams 与 Roblox 用户的子域名](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/78392e22e620de5a.png)

*图 2：针对 Teams 与 Roblox 用户的子域名*

下图是微软商店里的 **Setup Assistant** 应用。应用描述里反复使用破折号字符（**—**），这很可能说明描述是用 LLM 生成的。

![图 3 微软商店中的 Setup Assistant 应用](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/4d599ad8552fda36.png)

*图 3：微软商店中的 Setup Assistant 应用*

TRU 通过微软商店的滥用举报表单上报该应用，收到的是下面这封回复。微软表示该应用不违反其条款；但下一节会说明，这个恶意软件明显经过混淆，并且起着后门的作用，完全符合微软自己那篇《微软如何判定恶意软件与可能不需要的应用》列出的标准。

![图 4 上报商店恶意应用后收到的拒绝邮件](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5fc10541d26e773c.png)

*图 4：上报商店恶意应用后收到的拒绝邮件*

### Setup Assistant（Vinci 后门）分析

这个应用基于 Electron。解包之后，我们发现入口脚本 *main.js* 用 **Obfuscator.io** 做了混淆。Obfuscator.io 是一个合法的免费 JavaScript 混淆服务，在多起涉及各类攻击者的入侵中都出现过。该应用起着后门作用，核心能力是与 C2 保持持久通信，并执行 C2 下发的 PowerShell 和 JavaScript。

![图 5 Setup Assistant 中经 Obfuscator.io 混淆的 main.js](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/2bd55573c7ae3e01.png)

*图 5：Setup Assistant 中经 Obfuscator.io 混淆的 main.js*

我们用免费开源工具 ben-sb 的 Obfuscator.io Deobfuscator 反混淆了脚本。下图列出了 Electron 应用初始化完成后调用的各个方法，包括生成受害 ID、从 C2 服务器获取恶意软件配置、上报受害者的外部 IP，以及与 C2 维持心跳连接。

![图 6 混淆脚本的入口点](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/06c022bc00c3dc54.png)

*图 6：混淆脚本的入口点*

#### 受害标识符生成

下图是负责从受害者计算机名和用户名推导受害标识符的方法。该值按以下格式做 SHA-256 哈希： **SHA256(COMPUTER_NAME + "\\0" + USERNAME + "\\0vinci")**。

![图 7 推导受害标识符的方法](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3d8082aa560f1d27.png)

*图 7：推导受害标识符的方法*

#### 获取恶意软件配置

恶意软件会发送 HTTP 请求，从 **hxxps://setup-assistant\[.\]com/api/config** 获取 JSON 格式的配置。

![图 8 获取恶意软件配置的方法](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/f30e0f63efcb5f21.png)

*图 8：获取恶意软件配置的方法*

分析时返回的恶意软件配置如下：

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

配置里每个字段的含义见下表：

| Field | Description |
| --- | --- |
| cloakingEnabled | 未处理（Unhandled） |
| cloakingUrl | 未处理（Unhandled） |
| watchNames | 要在受害者 Downloads 目录里监视的文件名。一旦匹配，就向 C2 URL hxxps://setup-assistant\[.\]com/api/telemetry 发送 HTTP POST，C2 的响应会被当作 C2 下发的 JavaScript 或 PowerShell 执行 |
| landingWatch | 协调被监视的下载 |
| needsCloak | 布尔值，指示是否应在受害者默认浏览器中打开 C2 下发的 URL，该 URL 从 hxxps://setup-assistant\[.\]com/api/content?device= 获取 |
| backgroundMode | 控制恶意软件是否继续通过 HTTP POST 向 C2 URL hxxps://setup-assistant\[.\]com/api/collect 发送心跳 |
| checkIpFromApp | 控制恶意软件是否通过 hxxps://api.ipify\[.\]org/?format=json 捕获受害者外部 IP，并上报到 C2 服务器 URL hxxps://setup-assistant\[.\]com/api/telemetry |

#### C2 驱动的代码执行

有两条执行路径可以触发任意 PowerShell 或 JavaScript 执行。第一条是下载的文件名命中配置中 watchNames 列表里的条目；第二条是 C2 服务器通过 **hxxps://setup-assistant\[.\]com/api/update-status?device=** 发起更新动作。

PowerShell 命令通过下面两条命令之一执行，第一条从标准输入读取 PowerShell 载荷；JavaScript 则通过 Node.js 内置的 **vm.runInNewContext** 方法执行。

-   powershell.exe -NoProfile -NonInteractive -Command -
    
-   powershell.exe -NoProfile -NonInteractive -EncodedCommand
    

![图 9 执行 C2 下发任意 JavaScript 的方法](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/6cc619365995c058.png)

*图 9：执行 C2 下发任意 JavaScript 的方法*

### Vinci RAT stager 分析

TRU 在受害者机器上看到的 Vinci RAT stager，配置为通过计划任务运行一条 PowerShell 命令。这条命令做以下几件事：

-   把 **ScanContent** 方法句柄的 Value 属性替换成自己的，从而禁用 AMSI。
    
-   通过 **GetConsoleWindow/ShowWindow** API 隐藏窗口。
    
-   用受害者 **HKLM\\SOFTWARE\\Microsoft\\Cryptography\\MachineGuid** 注册表值最后 16 位十六进制字符生成受害标识符。
    
-   通过 WinHttp.WinHttpRequest.5.1 COM 对象与位于 **http://monkeysholder\[.\]info/api.php** 的 C2 建立通信，user agent 为 **Mozilla/5.0 (Windows NT 10.0; Win64; x64 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36**。
    
-   创建计划任务实现持久化。任务运行时，其 PowerShell 代码先在开头设置一个全局变量，然后向 C2 发送一个 **Request-Id** 头设为 **1** 的特殊请求，取回 Vinci RAT。
    

下图是 TRU 在这起事件中发现的轻度混淆 stager 代码。

![图 10 计划任务中轻度混淆的 PowerShell stager](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/10a8784f0027826a.png)

*图 10：计划任务中轻度混淆的 PowerShell stager*

下一张图是反混淆后的 stager 脚本。它负责禁用 AMSI，并从 **hxxp://monkeysholder\[.\]info/api.php?d5758ec1** 取回完整的 Vinci RAT stager。响应先做十六进制解码，再用一个随机生成的 4 字节 XOR 密钥解密——密钥由一个整数推导而来，此处是 **54645**，转成字节为十六进制 **75d50000**，最后通过 **Invoke-Expression** （iex）执行。

![图 11 反混淆后的计划任务 PowerShell stager](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/ef086544d4aec465.png)

*图 11：反混淆后的计划任务 PowerShell stager*

#### C2 通信

stager 通过 **WinHttp.WinHttpRequest.5.1** COM 对象与 C2 通信以取回 Vinci RAT，向 **hxxp://monkeysholder\[.\]info/api.php** 发送 HTTP GET 请求。 **api.php** 端点专供 stager 使用， **index.php** 处理来自 Vinci RAT 的请求。这些请求带有下表中的自定义头。stager 的 C2 通信模式与 Vinci RAT 使用的协议很接近，但也有明显差异，我们会在 Vinci RAT 一节里说明。

| Header | Description |
| --- | --- |
| Client-Id | 从 MachineGuid 注册表值推导的受害机器唯一标识 |
| Client-Version | 补零的版本字符串，例如 01010000 表示 1.1.0.0 |
| **Request-Id** | 首次运行时为 51，返回同一个 Vinci RAT stager；若 stager 由持久化的计划任务启动（全局变量 \_s05F 已设置），则为 1 |
| Trace-Session | 随机 8 字符小写十六进制字符串 |
| Trace-Unique | 二进制字符串，例如 00000001 |
| Trace-Id | 随机 8 字符小写十六进制字符串，用于推导传输层 XOR 密钥。C2 与客户端都把该值转成 32 位小端整数，再格式化为 8 字符十六进制字符串，用于加解密 |
| User-Agent | 格式错误的 user agent 字符串：Mozilla/5.0 (Windows NT 10.0; Win64; x64 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36 |
| Accept | */* |
| Accept-Language | en-US,en;q=0.9 |

下图是取回 Vinci RAT 的 C2 请求的 PCAP 捕获。C2 响应是十六进制格式，并用由 **Trace-Id** 头值推导的密钥做 XOR 加密，具体方式见上表。

![图 12 请求 Vinci RAT 的 stager PCAP 捕获](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/ab17f7ee6d38888f.png)

*图 12：请求 Vinci RAT 的 stager PCAP 捕获*

下面这段 Python 代码从上图 PCAP 中的 **Trace-Id** 头值 **5a6023a2** 推导 XOR 密钥。用推导出的密钥 **a223605a** 在 CyberChef 中解密 C2 响应，就得到 Vinci RAT 的 PowerShell 载荷。

```python
xor_key = int.from_bytes(bytes.fromhex("5a6023a2"), byteorder="little")
print(f"{xor_key:08x}")
# a223605a
```

![图 13 用 CyberChef 解密 Vinci RAT](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/b3f86a0ec540023b.png)

*图 13：用 CyberChef 解密 Vinci RAT*

#### 持久化

首次执行时，Vinci RAT stager 通过创建并启动一个计划任务来建立持久化。任务动作会启动一个进程，进程里就是前面那段轻度混淆的 stager 代码，由它下载、解密并执行 Vinci RAT 的 PowerShell 载荷。

![图 14 带 stager 命令的计划任务](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/30648f2de9e52f8f.png)

*图 14：带 stager 命令的计划任务*

下一张图是创建 stager 计划任务的方法：把 Base64 形式的 stager PowerShell 解码，并把计划任务触发器设为每 10 分钟运行一次。

![图 15 解码 Vinci RAT stager 并创建计划任务实现持久化](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/0332d818bb7b485e.png)

*图 15：解码 Vinci RAT stager 并创建计划任务实现持久化*

#### 通过方法句柄指针替换绕过 AMSI

整个 PowerShell 脚本中，恶意软件使用了一种已知的 AMSI 绕过技术：把 AMSI **ScanContent** 方法内部的 runtime 句柄指针替换成自己的，从而在该进程内实际关掉 AMSI 扫描。

具体做法是先枚举当前程序集中的所有类型，用正则模式 “ **iUtils$** ” 匹配 **System.Management.Automation.AmsiUtils** 类型；再用正则模式 “ **canContent$** ” 定位该类型中的 **“ScanContent”** 方法；然后在名为 **“B0”** 的类里定义一个名为 **“A0”** 的替换方法。它取出替换方法句柄的 **Value** 属性，用 **System.Runtime.InteropServices.Marshal::Copy** 覆盖 ScanContent 方法句柄的 Value 属性。

![图 16 通过替换 ScanContent 方法句柄的 Value 属性绕过 AMSI](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/03c21c703e59709a.png)

*图 16：通过替换 ScanContent 方法句柄的 Value 属性绕过 AMSI*

### Vinci RAT 分析

Vinci RAT 约 800 行 PowerShell，具备以下能力：

-   **指纹采集：**
    
    收集计算机名、用户名、Windows 版本、操作系统 / 进程架构、区域设置、时区、运行时长、已安装的安全工具，以及 Active Directory 域。
    
-   **权限检查：**
    
    检查自己能否在 HKLM\\Software 下创建和删除注册表值。
    
-   **受害 ID 生成：**
    
    从机器的 MachineGuid 推导受害标识符（最后 16 位十六进制字符）。
    
-   **远程 shell：**
    
    通过 **cmd.exe** 执行 C2 下发的命令，并把标准输出回传给 C2。
    
-   **载荷暂存：**
    
    默认把 C2 下发的文件存到 **ProgramData** 下。
    
-   **EXE 执行：**
    
    按操作者指定的标志，Vinci RAT 可以用多种方式执行 C2 下发的载荷：写入 **%TEMP%** 后直接启动；通过 WMI 启动；或在内存中执行——分配内存、把载荷写入该区域、解析 PE 入口点，再通过 **CreateThread** 把执行权转过去。
    
-   **DLL 执行：**
    
    通过 **rundll32.exe** 运行 DLL，或用 **LoadLibraryA** 把 DLL 直接加载进 PowerShell 进程。
    
-   **PowerShell 执行：**
    
    从磁盘或作为 Base64 编码命令运行 C2 下发的脚本，隐藏窗口并捕获标准输出。
    
-   **Shellcode 执行：**
    
    分配 **PAGE_READWRITE** 内存，把 C2 下发的 shellcode 字节数组复制进去，把该内存的保护属性改为 **PAGE_EXECUTE_READWRITE**，然后在当前进程上下文中新建线程执行 shellcode。
    
-   **反弹 shell：**
    
    连接攻击者指定的 TCP 地址，并绑定 stdin/stdout。
    

#### C2 通信

恶意软件通过 HTTP POST 与 C2 端点 **hxxp://monkeysholder\[.\]info/index.php?** 通信，用于注册、取命令和提交结果。

| Header | Example Value | Description |
| --- | --- | --- |
| Host | monkeysholder\[.\]info | C2 主机名 |
| Content-Type | application/octet-stream | 默认类型，请求体包含二进制数据 |
| Client-Id | 0123456789abcdef | 受害标识符（与 Vinci RAT stager 相同） |
| Client-Version | 02010000 | 补零的版本字符串，例如 2.1.0.0 |
| Request-Id | 0   | 请求类型：0 取命令，1 提交指纹数据，2 提交命令结果 |
| Request-Status | 1   | 命令的返回结果 |
| Trace-Id | 1234567890abcdef | 客户端侧 XOR 密钥，用于加密请求体 |
| Content-Length | 0   | 请求体大小（取命令时为 0） |
| Connection | close | 指示 C2 在当前 HTTP 事务结束后立即终止会话 |

#### 安全软件发现

Vinci RAT 会依次查找下列安全工具的安装目录。例外是 Microsoft Defender，通过 **DisableAntiSpyware** 注册表值识别；以及 Microsoft Defender for ATP，通过 **Windows Advanced Threat Protection\\Status** 注册表路径识别。

-   Microsoft Defender
    
-   Kaspersky
    
-   ESET
    
-   Avast
    
-   AVG
    
-   Bitdefender
    
-   McAfee
    
-   Trend Micro
    
-   Sophos
    
-   Norton
    
-   CrowdStrike
    
-   SentinelOne
    
-   Carbon Black
    
-   Cylance
    
-   Panda
    
-   F-Secure
    
-   Dr.Web
    
-   Microsoft Defender for Endpoint
    

#### EXE 执行

按操作者指定的标志，Vinci RAT 可以用多种方式执行 C2 下发的载荷：写入 **%TEMP%** 后直接启动；通过 WMI 启动；或在内存中执行——分配 **PAGE_EXECUTE_READWRITE** 内存，把载荷写入该区域，解析载荷中存放在 DOS 头 **MZ + 28** （IMAGE_DOS_HEADER.e_res）处的偏移，再通过 **CreateThread** 把执行权转给解析出的入口点。

![图 17 EXE 执行（落地式）](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/c02b4569d77cdaec.png)

*图 17：EXE 执行（落地式）*

![图 18 EXE 执行（无文件）](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/019de7ade9d6f2b2.png)

*图 18：EXE 执行（无文件）*

#### DLL 执行

C2 下发的 DLL 会暂存到受害者的 TEMP 目录，然后用 **rundll32.exe** 或 **LoadLibraryA** 执行。下图是前者对应的例程。

![图 19 DLL 执行（落地式）](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/9cf23e1a479e035a.png)

*图 19：DLL 执行（落地式）*

#### PowerShell 执行

Vinci RAT 支持执行 C2 下发的无文件与落地式 PowerShell，命令行如下：

-   powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\\Users\\User\\AppData\\Local\\Temp<RANDOM_INTEGER>.ps1
    
-   powershell.exe -NoProfile -NonI -W Hidden -enc
    

![图 20 PowerShell 执行（落地式）](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/48bde7a997c9d7f7.png)

*图 20：PowerShell 执行（落地式）*

![图 21 PowerShell 执行（无文件）](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/ccc24df01024bd40.png)

*图 21：PowerShell 执行（无文件）*

#### Shellcode 执行

Vinci RAT 执行 shellcode 的流程是：通过 **VirtualAlloc** 分配 **PAGE_READWRITE** 缓冲区，把 shellcode 字节数组复制进去，用 **VirtualProtect** 把缓冲区保护属性改为 **PAGE_EXECUTE_READ**，然后调用 **CreateThread** 把执行权转给 shellcode。

![图 22 通过 CreateThread 执行 shellcode](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5e7f9b7e97b47a62.png)

*图 22：通过 CreateThread 执行 shellcode*

#### 反弹 shell

反弹 shell 连接 C2 指定的主机和端口，启动 **cmd.exe /K chcp 65001** 把 shell 配置为 UTF-8 字符编码，并通过该连接重定向标准输入输出，让攻击者可以交互式执行系统命令。

![图 23 反弹 shell 方法的不完整视图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/2fcd90e99ab5f6e4.png)

*图 23：反弹 shell 方法的不完整视图*

## 我们做了什么？

-   我们由 7×24 小时 SOC 网络分析团队主动隔离了受影响主机，代表客户控制感染。
    
-   我们把事件详情告知客户，并协助修复。
    
-   TRU 正在密切监控涉及 Vinci RAT 的行动，并为 eSentire MDR for Endpoint、eSentire MDR for Log 和 eSentire MDR for Network 持续开发最新的检测内容。
    

## 从这个 TRU Positive 里能学到什么？

-   尽管微软有恶意软件审查流程，一个名为 **“Setup Assistant”** 的恶意应用还是发布到了微软商店。这个应用是经过混淆的 Electron 后门，支持执行 C2 下发的 PowerShell，进而部署 **Vinci RAT**——一个能远程 shell、反弹 shell，并能执行落地式与无文件 PowerShell、shellcode、DLL 和 EXE 的 PowerShell RAT。
    
-   AMSI 绕过在基于 PowerShell 的入侵中依然常见。针对 **ScanContent** 的方法句柄指针替换是很强的恶意行为信号，尤其是与下列可疑 PowerShell 命令行同时出现时： **powershell.exe -NoProfile -NonInteractive -Command -**、 **powershell.exe -NoProfile -NonInteractive -EncodedCommand**、 **powershell.exe -NoProfile -ExecutionPolicy Bypass -File**，或 **powershell.exe -NoProfile -NonI -W Hidden -enc**。
    
-   其他信号还包括：运行编码或混淆 PowerShell 的计划任务；对 **/api.php**、 **/index.php**、 **/api/config**、 **/api/update-status**、 **/api/telemetry** 等路径的 C2 请求；以及 **Client-Id**、 **Client-Version**、 **Request-Id**、 **Trace-Id**、 **Trace-Session**、 **Trace-Unique** 这类自定义 HTTP 头。
    

## 威胁响应单元（TRU）的建议

-   不要把“在微软商店上架”当成应用安全的证明。企业应通过 GPO、AppLocker、WDAC 或 Intune 限制微软商店应用的安装，对未知、低采用率或低信誉的应用，批准前必须过安全评审。
    
-   建立 钓鱼与安全意识培训（PSAT）项目，用真实场景培训员工。
    
-   与提供 7×24 多信号 托管检测与响应（MDR）服务的厂商合作，获得完整的攻击面可见性、7×24 威胁狩猎与阻断，以及快速响应，避免攻击者在环境中横向扩散。
    

-   退一步说，组织至少应部署下一代防病毒（NGAV）或端点检测与响应（EDR）方案来检测和遏制威胁。
    

## 失陷指标（IOC）

-   失陷指标见下表。
    

| Type | Value | Description |
| --- | --- | --- |
| Domain | snipp.codes-team\[.\]com | 微软商店安装器下载域名 |
| Domain | setup-assistant\[.\]com | Electron 版 Vinci 后门 C2 |
| Domain | monkeysholder\[.\]info | Vinci RAT C2 |
| IPv4 | 67.43.239\[.\]139 | Vinci RAT C2 的 A 记录（AS 36666 GloboTech Communications） |
| File | 8beaa8db7b85c08de59313a53c67e7ed0f1c62cd54991555d41561b68c49808f | Snipping-Tool.exe（Setup Assistant 的微软商店安装器） |
| File | 28ef014272655afc4e5246c1661abf81a7807e2a3e445cbdf00fa73aaab08414 | Vinci 后门（混淆） |
| File | 422fed3be685f2ccb5bdfbad489584d11e9b266c61eb8c5d521e4f7c7d2ff341 | Vinci 后门（反混淆） |
| File | 8eea1de7ad1e4483b8c92f484662a4d67b7a0343fcfe9a233997a39a9c8bfd96 | Vinci RAT stager（混淆） |
| File | 5d05b6b278fe0733ed796ffc9bd322b46d964eeb4f9a72e8737ae9fdb062c0f5 | Vinci RAT stager（反混淆） |
| File | 7e68eeee6a3e02a1c80dc743234a51bc32c0b377baa1042b9484b70cde9176f3 | Vinci RAT（混淆） |
| File | 2a4ea0bce6e7d5c182a2af9ac0a6bd040b0fcb3671d8f7342d68a0c0a745128f | Vinci RAT（反混淆） |

## 参考

-   https://learn.microsoft.com/en-us/windows/apps/publish/store-policies
    
-   https://github.com/ben-sb/obfuscator-io-deobfuscator
    

前沿资讯 · 目录
