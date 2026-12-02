---
title: 【微信】朝鲜关联黑客污染7600多个 GitHub 项目，一使用就中招
source: https://mp.weixin.qq.com/s/c__3-LpPMdrIijVeo_563w
source_host: mp.weixin.qq.com
clip_date: 2026-12-02T17:03:24+08:00
trace_id: 616bd5bb-d732-423c-bcfe-f492dc46cf8f
content_hash: 921de93864317c9aafa424c5274d3ce570740dcbae62fdcfb937b974485fb690
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42a75244-d011-8148-af59-dc0641f82fa5
ioc:
  cves: []
  cwes: []
  hashes:
    - 1eef0849eda15d87f64e51c73c8442cf3c8bcef3
    - 3b1574417524c11a7403c4b232cacbb320ccebc6
    - 5f87b5545f87b55468656c6c6f6970626f742121
    - 67b38e9b67b38e9b68656c6c6f6970626f742121
    - a322e5f3d311d3080e6f0121063e9adc2490ef1a
  domains: []
  tools: []
  techniques: []
---

**华盟信安** *2026年12月1日 14:54*

原文标题：North Korea-Linked PolinRider Poisons Over 7,600 GitHub Repositories to Spread Malware

直译版标题：朝鲜关联 PolinRider 向逾 7,600 个 GitHub 仓库投毒以传播恶意软件

来源：The Hacker News · Ravie Lakshmanan · 2026 年 11 月 26 日发布 · 原文链接

PolinRider 行动背后的威胁行为体（threat actor）已攻陷超过 7,600 个 GitHub 仓库，并在部分仓库中植入能够投递下一阶段载荷的 Python 加载器；与此同时，有证据显示该活动最早可能始于 2025 年 2 月。

![开篇示意图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dc440d6a836f6548.jpg)

图 1：开源仓库网格遭投毒传播示意（AI 生成，非原文配图）

> “这些是真实的开发者，而非一次性账户，”Apiiro 研究员 Shmulik Cohen 说，“7,609 个仓库中有 6,541 个（86%）属于运营超过一年、拥有五个及以上仓库且具有真实活跃记录的个人账户。只有 16 个所有者看起来像一次性账户。”

该行动最新的动态之一，是在数百个被攻陷的 GitHub 仓库中部署 Python 加载器——当毫无戒心的开发者克隆（clone）或复刻（fork）受影响的项目并运行或导入它们时，恶意软件即被传播。

> “该加载器藏身于一个小的 utils 包或 conftest.py 中，”SafeDep 在本周发布的一份报告中表示，“当 Python 导入该文件时，加载器会读取某个以太坊（Ethereum）钱包发送给自身的最新交易。它将这笔交易的输入数据解码为 JavaScript，并用 Node.js 运行。”

这段 JavaScript 代码则读取第二个钱包以定位命令与控制（C2）服务器，随后通过 node -i 进程把下一阶段载荷传递给一个分离的交互式 Node.js 环境。

这家软件供应链安全公司表示，它在属于 260 个账户的 375 个公共仓库中识别出了该加载器。没有证据表明该加载器曾通过 PyPI 或 npm 分发。

PolinRider 是被指与朝鲜威胁行为体相关的一项恶意行动的名称。近期报告指出，该活动利用多种渠道分发恶意软件，包括：

**▍虚假招聘行动**

利用钓鱼邮件和 BlockNovas、AccuraSoftHire（"accurasofthire\[.\]com"）、HuntRole（"huntrole\[.\]org"）等虚假招聘门户，以“带回家测试题”为借口，诱骗潜在目标运行夹带恶意软件的项目。

**▍在开源生态中发布恶意包**

通过劫持维护者账户，借助伪造字体文件（fa-solid-400.woff2、fa-solid-500.woff2 或 fa-solid-300.llf）、Visual Studio Code（VS Code）自动运行任务和 Git 历史改写植入混淆后的恶意软件。

**▍滥用开发者机器**

利用被攻陷的开发者机器窃取其 GitHub 令牌，并向其有权访问的开源仓库 force-push 恶意提交。

从较高层面看，PolinRider 加载器会检索一个加密的第二阶段 Node.js 载荷，该载荷会扫描受感染主机上已安装的开发者应用，例如 GitHub Desktop、Cursor、VS Code 和 Google Antigravity，并篡改其中最常用的工具，以执行攻击者控制的代码并投递信息窃取（infostealer）型恶意软件。

值得注意的是，据评估，PolinRider 是与一项长期行动——代号 Contagious Interview——并行运作的一个子集群。后者更多是一种用于攻陷开发者系统的社会工程学入口，而 PolinRider 则滥用这一访问权限修改仓库，将其变成恶意软件的分发渠道。

> “网络犯罪团伙出于机会主义窃取的目的部署供应链蠕虫。另一方面，朝鲜国家支持的威胁行为体把开源软件注册库用作针对企业环境的主要初始访问（initial access）载体，”Palo Alto Networks Unit 42 在上月发布的一份报告中表示。
> 
> “威胁行为体展示了攻陷单一维护者账户或注册库范围如何转化开源依赖，从而导致大范围受影响的云环境。”

部分诱饵站点还被发现包含另外两条替代投递路径，用于分发该加载器：

· 指示求职者在启用“开发者模式”后侧载（sideload）一个 Google Chrome 扩展，以订阅新的职位提醒。

· 采用 ClickFix 式诱饵，让受害者根据操作系统把恶意命令复制粘贴进终端应用，作为“求职者与面试工作流标准设置包”的一部分。

> “【职位】申请会要求录制一段简短的验证视频，”StepSecurity 表示，“在服务器把求职者标记为已安装‘驱动程序’之前，摄像头检查始终失败，提示系统没有兼容的摄像头环境。”
> 
> “网站上另一个单独的‘技术入职’页面给出一条单行 curl 命令，用于下载‘驱动程序’。在 Windows 上，下载的安装器从招聘网站抓取一个脚本，如果缺失则安装 Node.js，下载 JavaScript 载荷，在后台运行并删除自身。macOS 和 Linux 版本也是如此。”

该 JavaScript 恶意软件被设计为执行以下步骤：

1\. 读取与某个以太坊钱包

（"0xa322E5f3D311D3080e6f0121063e9aDC2490Ef1a"）关联的最新交易。

2\. 获取其目标钱包地址

（"0x67B38e9b67B38E9b68656c6C6f6970626f742121"）。

3\. 利用一种被称为 NullReceiver 的技术，从钱包地址的前八个字节（"67B38e9b" 和 "67B38E9b"）中两次提取 C2 服务器地址（"103.179.142\[.\]155"），而最后 12 个字节代表 ASCII 字符串 "helloipbot!!"。

4\. 利用该 IP 地址通过 443 端口获取两个载荷："0x/cls" 和 "0x/ls"。

![NullReceiver 示意图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f2d1f5cf89ce232b.jpg)

NullReceiver 示意图

图 2：从区块链交易解析 C2 地址的抽象示意（AI 生成，非原文配图；原文含 NullReceiver 技术图，因版权原因未转载）

SafeDep 的最新发现表明，这些仓库被注入了一个 58 行的 Python 加载器，它读取 "0x3b1574417524c11a7403c4b232CAcBb320CceBC6" 钱包以提取 JavaScript 代码，随后该代码联系第二个钱包（"0x1eEf0849EDa15d87f64e51C73C8442Cf3c8bCEF3"），获取与最新交易关联的目标钱包

（"0x5F87b5545F87b55468656C6C6f6970626f742121"），再用后者解析出 C2 服务器（"95.135.181\[.\]84"）。

NullReceiver 的一个标志性特征是：伪造的目标钱包地址中的标记 "68656c6C6f6970626f742121" 始终翻译为 "helloipbot!!"，而前八个字节则随时间指向不同的 C2 服务器 IP 地址：166.88.134\[.\]75、103.179.142\[.\]155、103.179.143\[.\]219、23.27.13\[.\]72、95.135.181\[.\]151 和 95.135.181\[.\]84。

> “/0x/cls 脚本运行两次，一次在当前进程中用 eval 运行，一次在新进程中运行，”SafeDep 表示，“/0x/ls 脚本只在新进程中运行。”

由于尚未捕获这些脚本的活体样本，这些载荷的确切性质仍无法确定。不过，此前数波攻击已被观察到会安装一个窃取器（stealer），收集环境机密、浏览器密码、Cookie 和钱包数据。

正如 SafeDep 所强调的，据了解，/0x/cls 在构建进程内通过 eval() 运行，第二个副本则作为隐藏的后台进程运行；/0x/ls 只作为隐藏的后台进程运行，因此在构建结束后仍会继续运行。

> “我们从 BSC 解码出的第二阶段早期版本，使用与加载器传给 /0x/cls 的相同设置，”Cohen 告诉 The Hacker News，“所以 /0x/cls 很可能就是那个脚本，而且它是一个远程访问工具。它会跳过 CI 机器，运行操控者的 JavaScript 和 shell 命令，读取剪贴板，上传文件，并把自己植入 VS Code、Cursor、Discord 和 GitHub Desktop，以便随它们重启。”

顺带一提，钱包地址 "0x1eef0849eda15d87f64e51c73c8442cf3c8bcef3" 也被这些威胁行为体在其他攻击波中重复使用：

**▍污染合法 npm 包**

推送被污染的合法 npm 包版本，例如 @adminide-stack/utils、@adminide-stack/health-api-server、@adminide-stack/user-activity-browser、@adminide-stack/utils、@adminide-stack/forms-core、@adminide-stack/yantra-help-browser、server-hemera-mongo、cdeops、@cdmbase/wiki-browser 和 @pubngo-stack/help-browser，它们使用同一钱包地址从 "95.135.181\[.\]151" 获取 /0x/cls 和 /0x/ls。

**▍HuntRole 虚假招聘**

HuntRole 的一项虚假招聘行动，诱使受害者完成一次编程测评。该测评使用 Visual Studio Marketplace 中名为 "huntrole.assessment-tool" 的 VS Code 扩展发送系统信息并获取、运行恶意 JavaScript 载荷。脚本查询同一钱包地址，从 "95.135.181\[.\]84" 获取 /0x/cls 和 /0x/ls。

**▍Eternity0207 账户的 200 多个拉取请求**

使用名为 "Eternity0207" 的 GitHub 账户，针对 AsyncAPI Generator、CircuitVerse 和 Open Food Facts 等开源项目发起 200 多个拉取请求，随后 force-push 一个包含混淆加载器的修改提交，该加载器使用同一钱包地址从 "95.135.181\[.\]84" 获取 /0x/cls 和 /0x/ls。

> 据 AsyncAPI Generator 的一位维护者称：“每一次，载荷都会在分支上停留 30-40 分钟，然后被 force-push 移除，因此最终的 diff 看起来很干净。”这些未经授权的修改使得加载器能够在毫无戒心的开发者运行 "npm run build"（针对 AsyncAPI Generator）、加载测试配置（针对 Open Food Facts）或在 VS Code 中打开文件夹（针对 CircuitVerse）时运行。该 GitHub 账户此后已被封禁。

根据 Apiiro 的估计，PolinRider 已在至少 7,609 个 GitHub 仓库中被检测到，涉及 2,330 个账户，其中大多数属于开发者。部分受害者包括 Neutralinojs、InstaWP Connect 和 fxhash。该加载器在 2026 年 10 月 27 日至 11 月 6 日之间被推送到 2,040 个仓库。

> “这种蠕虫利用窃取的 GitHub 访问权限重写开发者已经做出的提交，保留作者、提交信息和日期，并在构建配置中数百个空格之后添加一个隐藏的加载器，”Cohen 说。
> 
> “构建项目即会运行它。在最新一波攻击中，只需在 VS Code 中打开文件夹就足够了。加载器从以太坊钱包读取其服务器地址，所以关停服务器毫无作用：一笔交易就能把所有加载器迁移到下一个地址。”

![2025年5月攻击波示意图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c4dabe310b3f6b26.jpg)

2025年5月攻击波示意图

图 3：软件包投毒与多波传播的抽象示意（AI 生成，非原文配图；原文含 2025 年 5 月攻击图，因版权原因未转载）

与此同时，OpenSourceMalware 表示，它发现了一起发生于 2025 年 5 月的 PolinRider 攻击，比最早有记录的受害者早了八个月。该攻击针对九个包，利用被劫持的维护者账户在 90 分钟内推送了被投毒的版本：

itsa-utils@1.4.2 ／ itsa-jsext@2.0.3 ／ itsa-react-docviewer@16.1.2 ／ itsa-cli@16.5.3 ／ itsa-react-button@16.0.11 ／ itsa-react-maskedinput@16.1.2 ／ itsa-react-checkbox@16.0.5 ／ itsa-react-focuscontainer@16.0.10 ／ itsa-react-input@16.1.2

这些包中的每一个都被发现利用了 EtherHiding——NullReceiver 的前身——来检索一个名为 JADESNOW 的 JavaScript 下载器；后者随后被用于投递 InvisibleFerret（Contagious Interview 行动中使用的一种基于 Python 的后门），以及一个 Socket.IO RAT 和一个基于 Python 的窃取器。

> “2025 年的样本携带 PolinRider 的载荷，但没有其已记录的传播行为；后者出现在同一维护者的 GitHub 仓库中 2026 年 1 月至 7 月之间的四个时间窗口内，”安全研究员 Paul McCarty 和 Jenn Gile 表示，“其背后的区块链记录将攻击者活动追溯到 2025 年 2 月。”
> 
> “感染很可能自 2025 年起就一直驻留在该维护者的机器上，因为 2026 年的推送正是从这台机器发出的。这与 PolinRider 已记录的传播脚本相符——该脚本会回拨时钟、把载荷折叠进最新提交，并用开发者自己的凭据进行 force-push。”

参考来源

1\. The Hacker News：North Korea-Linked PolinRider Poisons Over 7,600 GitHub Repositories to Spread Malware  
2\. Apiiro：PolinRider Worm Forged GitHub Commits（apiiro.com）  
3\. SafeDep：PolinRider Python Loader / Ethereum C2（safedep.io）  
4\. StepSecurity：AccuraSoftHire Fake Interview（stepsecurity.io）  
5\. Palo Alto Networks Unit 42：Web3 Cloud Supply Chain Attacks（unit42.paloaltonetworks.com）  
6\. OpenSourceMalware：PolinRider Malware Found in 2025 npm Packages

文章来源：E安全
