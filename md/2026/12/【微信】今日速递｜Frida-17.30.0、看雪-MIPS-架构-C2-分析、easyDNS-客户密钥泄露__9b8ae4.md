---
title: 【微信】今日速递｜Frida 17.30.0、看雪 MIPS 架构 C2 分析、easyDNS 客户密钥泄露
source: https://mp.weixin.qq.com/s/uPJ6_n-HWpT-J4J3csBebA
source_host: mp.weixin.qq.com
clip_date: 2026-12-02T14:03:26+08:00
trace_id: 5c6199d8-8bf5-40c4-809c-96a5e65b3a0b
content_hash: 423b49b5aac8900b3a777ded077a1e121e80dc9ceef9af2e64531cc16d3828d4
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42a75244-d011-8164-8ff3-f841ddfd728a
ioc:
  cves:
    - CVE-2026-125160
    - CVE-2026-61500
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

**小瑶在工地** *2026年12月1日 14:50*

各位工友早。今天主线是 Frida 发布了 17.30.0，以及看雪上有一篇对 MIPS 架构 C2 样本的静态分析。近稿 VMP、fast-decomp、College Board 等不重复。

PART 1

## 第一部分｜国内安全厂商 · 安全网站 · 安全论坛热点

时间按页面「发表于」换算，抓取时刻约 2026-12-01 11:33（Asia/Shanghai）。13 小时前约 11-30 晚，9 小时前约 12-01 凌晨，16 分钟前约当天上午。奇安信 XLab 文是 11-30 官方博客，不是看雪帖。作者名没稳定抓到的，只写看雪帖号。阅读数未使用，不要写阅读数。

## 1\. MIPS 架构 C2 分析｜看雪个人静态分析帖

看雪帖号 293739，作者 mb_rlgplgap，版块逆向工程，标题「\[原创\]记一次对MIPS架构下某C2程序分析」。页面显示发表于 13 小时前；按抓取时刻约 2026-12-01 11:33（Asia/Shanghai）折算，大约是 11-30 晚。阅读数没有稳定使用，这里不写。

作者说这是第一次较完整的恶意程序分析。样本是 MIPS 架构的 Linux 程序，自己以往主要接触 x86 和 ARM，于是先对照 Linux MIPS o32 的系统调用约定，再看主函数前半的初始化和后半的 Socket 收发循环，初步判断这是受远端控制的程序。结语认为该程序具有 Mirai 家族特征，属于 Linux IoT 僵尸网络 C2。作者自称分析过程中很多地方请教了模型，并写明可能不够深入或有误，欢迎指正。这是个人学习帖，不是第三方复现。

来源

```
https://bbs.kanxue.com/thread-293739.htm
```

**工地点评：** 这是看雪上的个人学习帖，想了解 MIPS 样本怎么入手静态看的人可以点开；作者自己已经说明可能有误，别直接当标准答案。

## 2\. 初代 PairIP 靶场｜壳为什么站在 Application 入口

看雪帖号 293740，作者 mb_lideehbf，加壳脱壳版，标题「\[分享\]新手的初代PairIP 脱壳分析过程」。发表于 9 小时前，约 12-01 凌晨。

作者拿到名为 PairIPLab 的靶场，模拟的是 PairIP（Google Play 自动完整性保护）早期/轻量形态：只有入口替换，没有虚拟机保护。文章从 Android 启动顺序解释，壳为什么要把自己放进 Application 的 attachBaseContext，以及壳类为什么必须继承被顶掉的真实 Application，否则应用自己的初始化会丢失。这是针对教学靶场的观察，不是针对生产环境完整性保护的绕过指南。

来源

```
https://bbs.kanxue.com/thread-293740.htm
```

**工地点评：** 这是面向入门的靶场观察，想搞清「壳为什么改 Application 名」的人可以看；不要把它当成给正式应用做完整性绕过的说明书。

## 3\. 伪造雷电模拟器官网｜火绒分析同源安装包

看雪帖号 293737，作者署名为火绒实验室，茶余饭后版，标题「\[原创\]伪造雷电模拟器钓鱼网站及同源木马分析」。发表于 17 小时前，约 11-30 晚。

火绒称在日常监测中发现伪造雷电模拟器官网的钓鱼站，站点约 2026-11-12 上线，通过搜索引擎或第三方下载站传播。安装包看起来带签名、页面近似正规站点，实际是正版雷电模拟器与恶意组件的混合体，后续再按需下发模块。实验室称与 2026-11-02 国外已公开报告的样本属于同一家族，目前火绒产品已可拦截查杀。

来源

```
https://bbs.kanxue.com/thread-293737.htm
```

**工地点评：** 这是厂商的钓鱼站和安装包分析。要下模拟器的人应走官方站点，不要从搜索结果里的“官网”直接点安装包。

## 4\. EvalKit｜把 Agent 对话拆成四个检查点

看雪帖号 293738，作者 Jeysom，AI 自身安全版，标题「\[原创\]\[分享\]EvalKit：一套面向 LLM Agent 的多阶段安全评测框架」。发表于 14 小时前，约 11-30 晚。

作者认为只对越狱提示词做一次拦截率统计，覆盖不了会调用工具的 Agent。框架把一次对话拆成四个检查点：INPUT（进模型前）、TOOL_CALL（真正调工具前）、TOOL_OUTPUT（工具结果回灌前）、ASSISTANT（回答返回用户前），并留下带判定结果的 Trace。文中还强调判官要有与人工标注的一致性度量，而且判官自己失败时应单独计数，不能算成放行。帖内项目地址做了社区加密展示，这里不猜测、也不编造仓库 URL。

来源

```
https://bbs.kanxue.com/thread-293738.htm
```

**工地点评：** 这是一篇评测框架设计分享，做 Agent 安全测试的人可以看它怎么分阶段记账；仓库地址以原帖为准。

## 5\. 银狐仿冒腾讯电脑管家｜江民通报新的投递方式

看雪帖号 293743，江民赤豹反病毒实验室，安全资讯版，标题「安全预警：警惕 “银狐” 木马仿冒腾讯电脑管家安装包传播」。发表于 16 分钟前，约 12-01 11:14。

实验室称捕获到一份伪装成腾讯电脑管家的银狐远控样本，采用 NSIS 安装包，文件名、图标和文件描述都在模仿官方安装器，并同时携带正常软件安装文件与加密载荷；运行后一边走正常安装和快捷方式，一边启动恶意组件。文中还写到样本上出现的腾讯公司签名显示不可用。实验室称其终端产品可在样本运行前检测处置，并建议保持防护更新。这与 11-29 写过的另一份银狐样本不是同一篇投递分析，不按旧闻重复来写，也不夸大成全新家族。

来源

```
https://bbs.kanxue.com/thread-293743.htm
```

**工地点评：** 这是厂商预警。下载电脑管家请走腾讯官方渠道，安装包来路不明、签名对不上就不要运行。

## 6\. 奇安信 XLab｜GreedyRat 把电视盒子变成带宽矿

奇安信 XLab 官方博客，作者 Alex.Turing、Acey9，日期 2026年11月30日，标题「月入或达50万元：揭秘GreedyRat僵尸网络利用全球 Android 电视盒子构建的黑产变现体系」。这是 11-30 的官方博客，不是看雪帖。研究从 2026-07-14 捕获的可疑 ELF 样本展开，认为这是一套主要针对 Android 电视盒子等设备的僵尸网络，特点是在被控设备上嵌入多个合法带宽共享平台的官方 SDK，把住宅网络资源接到流量交易生态，并对外提供代理和云手机一类服务。作者根据它往单台设备里塞 6 到 8 种变现 SDK 的做法，将其命名为 GreedyRat（贪吃鼠）。

官方文给出的规模数字：以 2026-09-28 为例，全球活跃感染节点逾 45 万，其中 97.9% 为住宅 IP；累计收集 MAC 地址超 66 万。收益方面，文中列举了单个带宽平台账号约 8 个月 1.15 比特币的观测，并估算多渠道叠加后攻击者月收入可达约 50 万元人民币量级。这些是作者估算，不是已经司法认定的账本。活动可追溯到更早年份，这里不把推断写成精确首次出现日。The Hacker News 同日有报道，数字仍以奇安信官方博客为准，不改用媒体更保守的口径。

来源

```
https://blog.xlab.qianxin.com/greedyrat-large-scale-malicious-resource-monetization-through-the-abuse-of-legitimate-commercial-ecosystems/ https://thehackernews.com/2026/11/greedyrat-botnet-turns-hijacked-android.html
```

**工地点评：** 这是奇安信实验室的公开调查。家里有廉价安卓电视盒子的人，如果机器突然变慢或上行流量异常，值得先检查来源固件和官方系统更新渠道。

PART 2

## 第二部分｜X 上的二进制 / 安全 / OS 逆向热点 + 越狱工具

优先写可核验的官方页、研究博客与 GitHub；X 只作为传播线索。Frida 17.30.0 的 ELF 导出查找与 Android 模块观察来自同一篇官方新闻，分条是为了把符号查找范围和 Android 链接中行为写清楚。Vector canary-3120 是预发布，不是稳定版。

## 1\. Frida 17.30.0｜ELF 导出查找不再跨到依赖库

官方新闻日期 30 Nov 2026，作者 oleavr。GitHub 上 17.30.0 的 published_at 为 2026-11-30T18:09:00Z，即 2026-12-01 02:09（Asia/Shanghai）。这是相对昨日 17.29.0 的新版本。

新闻写明：在 ELF 平台上，Module#findExportByName() 过去会通过动态链接器、拿着模块句柄去查找，结果连依赖库里的符号也会找到，返回的地址可能根本不在本模块范围内。现在只接受本模块动态符号表里定义的符号；为了查得快，ELF 解析会走 GNU 或 SysV 哈希表，并一次性解析动态符号表。C 接口侧提供 gum_elf_module_find_dynamic_symbol_by_name()。这里只按官方 changelog 口径转述。

来源

```
https://frida.re/news/2026/11/30/frida-17-30-0-released/ https://github.com/frida/frida/releases/tag/17.30.0
```

**工地点评：** 这是官方行为变更。在 Linux/Android 上按模块名查找导出的人需要看一眼，以前“在依赖库里也能找到”的旧假设可能不再成立。

## 2\. Frida 17.30.0｜Android 模块观察期也能查到正在链接的导出

这仍是同一篇官方新闻，不是第二个新版本。自 17.28.0 起，模块观察者 onAdded 里挂上的 hook 会在库真正跑起来之前生效；在 Android 上，这个回调发生时链接器往往还在链接该库。

17.30.0 做了两处改动：不再对尚未完全链接的模块去打开句柄；对 Android 自带链接器，改为直接在模块动态符号表里查找导出，只有 IFUNC 和 TLS 这类仍需链接器解析的符号才走旧路径。这样在 onAdded 里调用 findExportByName() 能拿到该导出。另外，加载失败的库如果已经把它的依赖登记进模块表，链接器卸载后这些依赖可能被留下；现在改为只跟踪出现在调试器视角 r_debug 映射里的模块。同一篇还写了 @hsorbo 修复 Node.js 绑定把小数截成整数的问题，并给 XPC 增加了强制按 double 发送的类型标注。

来源

```
https://frida.re/news/2026/11/30/frida-17-30-0-released/ https://github.com/frida/frida/releases/tag/17.30.0
```

**工地点评：** 在 Android 上用模块观察者拦截“库刚被装进来”这一刻的人，这是针对那个时机的修复说明，建议对照官方新闻阅读。

## 3\. APatch 11289｜软重启后自动加载 LKM

GitHub Releases 的 tag 为 11289，published 2026-11-30T08:06:09Z，即 2026-11-30 16:06（Asia/Shanghai），晚于昨日抓取，属于窗口内新版本。发布说明写：PR #1686 增加软重启后自动加载 LKM，并做系统模块初始化；完整变更见 11282...11289。这里不扩展成说明里没写的功能。

来源

```
https://github.com/bmax121/APatch/releases/tag/11289
```

**工地点评：** 这是 APatch 的一次小版本更新。已经在用该方案的人可以看 Release 说明，确认软重启后的模块加载行为有没有对上自己的环境。

## 4\. Vector canary-3120｜更新依赖并 rebase LSPlant

Release 名称是 Vector v2.2 canary 3120，published 2026-11-30T21:15:16Z，即 2026-12-01 05:15（Asia/Shanghai），标记为 prerelease。说明写的是更新依赖并 rebase LSPlant（#1111）。维护者明确：这是 master 经 CI 后的 canary，只为了不用 GitHub 账号也能下载，并不是另外做过稳定测试的发行版；只保留最近五个 canary。这是预发布，不是稳定版。

来源

```
https://github.com/JingMatrix/Vector/releases/tag/canary-3120
```

**工地点评：** 这是 LSPosed 分支 Vector 的金丝雀构建，不是稳定版。没有明确需求跟 master 的人，不必把它当成今天必须更新的正式版本。

## 5\. Weight2Shell｜同一套权重在不同硬件上表现不同

The Hacker News 2026-11-30 报道，研究来自 CertiK。技术被称作 Weight2Shell：两台机器加载同一套 AI 模型权重，却可能出现不同行为。报道中的演示是同一句提示词，在一台本地 MacBook 上触发了工具调用，在一台 NVIDIA A100 的云服务器上则给出了普通问候。作者把差异归因于不同硬件和软件对浮点子正常值的处理不完全一致，从而挑战“加载同一套权重就得到同一个模型”的假设。这是公开的研究演示，不能据此写成已在大规模在野滥用。

来源

```
https://thehackernews.com/2026/11/new-weight2shell-attack-hides-ai.html
```

**工地点评：** 这是一篇安全研究报道。做模型分发和推理一致性的人值得看；它讨论的是权重在不同硬件上的行为差异，不是普通的提示词越狱教程。

## 6\. 越狱与 root 官方稳定版｜相对昨日无新版本

对照各项目官方 Release 页：Dopamine 仍为 3.0.13（2026-11-03），palera1n 仍为 v3.0.0-beta.4（2026-11-21，预发布），TrollStore 仍为 2.1.1（2026-04-01），Magisk 仍为 v31.1（2026-10-25），KernelSU 仍为 v3.3.1（2026-10-12），LSPosed 官方仓库仍为 v1.9.2（2023-10-11）。窗口内新出现的是上面已经单独写过的 APatch 11289 与 Vector canary-3120，这里不再展开成新版本快报。X 上可见一些个人机型模块或自签工具讨论，没有可核验的官方新稳定版。

来源

```bash
https://github.com/opa334/Dopamine/releases https://github.com/palera1n/palera1n/releases https://github.com/opa334/TrollStore/releases
```

**工地点评：** 想跟官方包的人，今天这几条稳定通道没有新版本；APatch 和 Vector canary 的变化已经写在前面两条。

## 工具箱补充｜版本与窗口内更新

和今天新闻相关的工具，窗口内相对昨日的版本如下。

**Frida 17.30.0** （动态插桩框架，官方新闻日期 2026-11-30；GitHub 发布时间对应 2026-12-01 02:09 Asia/Shanghai）

-   窗口内新版本
    
-   官方：
    
-   https://frida.re/news/2026/11/30/frida-17-30-0-released/

**Ghidra 12.2** （开源逆向与反编译工具，2026-10-22）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/NationalSecurityAgency/ghidra/releases

**jadx 1.5.7** （Android dex 反编译器，2026-11-18）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/skylot/jadx/releases

**Magisk v31.1** （Android root 方案，2026-10-25）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/topjohnwu/Magisk/releases

**KernelSU v3.3.1** （内核态 root 方案，2026-10-12）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/tiann/KernelSU/releases

**APatch 11289** （内核补丁 root 方案，2026-11-30 16:06 Asia/Shanghai）

-   窗口内新版本
    
-   官方：
    
-   https://github.com/bmax121/APatch/releases/tag/11289

**LSPosed v1.9.2** （官方仓库仍为此版本，2023-10-11）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/LSPosed/LSPosed/releases

**JingMatrix/Vector canary-3120** （2026-12-01 05:15 Asia/Shanghai，预发布 canary）

-   窗口内新 canary，预发布，不是稳定版
    
-   官方：
    
-   https://github.com/JingMatrix/Vector/releases/tag/canary-3120

**Dopamine 3.0.13** （iOS 越狱工具，2026-11-03）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/opa334/Dopamine/releases

**palera1n v3.0.0-beta.4** （iOS 越狱工具，2026-11-21，预发布）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/palera1n/palera1n/releases

**TrollStore 2.1.1** （iOS 永久签名安装工具，2026-04-01）

-   相对昨日无新版本
    
-   官方：
    
-   https://github.com/opa334/TrollStore/releases

**Android 安全公告** （2026 年 11 月公告仍是可见的最新一期，12 月公告页尚未发布）

-   相对昨日无新版本
    
-   官方：
    
-   https://source.android.com/docs/security/bulletin

**Apple 安全更新** （本次可见最近日期仍为 2026-11-18，窗口内无新的公告日期）

-   相对昨日无新版本
    
-   官方：
    
-   https://support.apple.com/en-us/100100

PART 3

## 第三部分｜事件热点

优先安全 / AI / 科技基础设施大事件；不用与账号主题无关的样稿占位。

## 1\. easyDNS｜客户存放的 AWS 密钥遭未授权使用

加拿大域名与 DNS 服务商 easyDNS 披露安全事件。官方博文地址见来源前两条；本次抓取官方页失败（超时/网关错误）。下面的事实来自 The Hacker News 与 BleepingComputer 在 2026-11-30 对官方通告及 CEO 说明的转述，不是打开官方页后的原文核对。

转述内容：公司发现自己的 AWS 账户出现未授权登录，同一时期有客户报告存放在控制面板里、用于 easyRoute53 的 AWS 密钥遭到未授权使用。可能暴露的数据因客户而异，可包括姓名、邮箱、地址、电话以及有限账单信息（如卡号后四位和有效期）；官方称完整卡号未被取得。easyMail 一部分邮箱密码哈希被暴露，报道写当时为未加盐的 SHA-256。控制面板密码、REST API 密钥等官方称未被取走。公司要求立刻轮换存放在控制面板中的 AWS 密钥，并修改 easyMail 密码。THN 称 11-30 还有进展更新，新的哈希方案改为带唯一盐的 SHA-512-CRYPT，但这保护不了已经暴露的旧副本，改密要求仍然成立。

来源

```bash
https://easydns.com/blog/2026/11/26/urgent-rotate-aws-keys-stored-in-easydns-cp-immediately/ https://easydns.com/blog/2026/11/27/easydns-data-breach/ https://thehackernews.com/2026/11/easydns-breach-exposes-customer-aws.html https://www.bleepingcomputer.com/news/security/easydns-data-breach-exposes-customer-personal-info-aws-keys/
```

**工地点评：** 这是服务商事件的媒体转述。在 easyDNS 存放过 AWS 密钥或使用 easyMail 的人，应以官方邮件和官网通告为准，先轮换密钥并改密；任何索要完整卡号或控制面板密码的消息都不要信。

## 2\. CISA KEV｜新增 Rejetto HFS 与 TYPO3 两项

CISA 于 2026-11-30 发布警报，向已知被利用漏洞目录新增两项。目录 JSON 的 dateReleased 为 2026-11-30T19:44:39Z，即 2026-12-01 03:44（Asia/Shanghai）。昨日目录仍是 11-27 的 Drupal/GeoServer 批次，这两项是新加入。

CVE-2026-61500：Rejetto HTTP File Server（HFS）使用密码学上偏弱的伪随机数。目录写明，未认证攻击者可能从登录响应中的可预测值恢复会话 cookie 签名密钥，进而伪造管理员会话并执行代码。厂商说明指向 HFS v3.2.1；联邦民事机构到期日 2026-12-03。CVE-2026-125160：TYPO3 CMS 错误信息敏感信息泄露，可能暴露上传存储路径并让攻击者确定其上传文件的公开 URL，在受影响配置下还可能导向跨站脚本。厂商公告 TYPO3-CORE-SA-2026-029；到期日 2026-12-14。这里只记公开目录中的问题名称和影响，更新请按厂商说明。

来源

```ruby
https://www.cisa.gov/news-events/alerts/2026/11/30/cisa-adds-two-known-exploited-vulnerabilities-catalog https://www.cisa.gov/known-exploited-vulnerabilities-catalog https://github.com/rejetto/hfs/releases/tag/v3.2.1 https://news.typo3.com/security/advisory/typo3-core-sa-2026-029
```

**工地点评：** 这是 CISA 的已知在野利用目录更新。如果环境里还有对外的 HFS 或 TYPO3，应对照厂商公告打补丁，不要到公众号里找利用细节。

## 3\. Jagex / RuneScape｜官方提醒改密

RuneScape 与 Old School RuneScape 开发商 Jagex 发布玩家通知。官方称检测到对部分系统的未授权访问，可能被访问的数据包括邮箱、验证器令牌信息以及哈希后的密码（能否被破解取决于算法和是否加盐）。后续调查称没有证据表明游戏内信息、支付详情或其他更敏感数据被暴露。发现后曾关闭登录服务器并重置全部验证令牌，之后已恢复登录。官方建议玩家修改密码、重新设置多因素验证，并警惕针对泄露邮箱的钓鱼。英文媒体 11-30 亦有报道。这里不把事件写成支付信息已被盗。

来源

```ruby
https://secure.runescape.com/m=news/november-28-downtime https://support.runescape.com/hc/en-gb/articles/53510390987409--28-NOV-Act-Keep-Your-Account-Safe https://www.bleepingcomputer.com/news/security/runescape-devs-warn-players-to-change-their-passwords-after-breach/
```

**工地点评：** 这是游戏厂商的官方安全通知。有 RuneScape 账号的人应按官方支持页改密并重新打开二次验证，不要轻信索要密码或验证码的私信。

## 4\. Turnitin｜确认部分姓名与邮箱可能被访问

BleepingComputer 2026-11-30 有报道。本次未打开 Turnitin 官方原文，以下依据该报道对官方更新的转述。

报道称 Turnitin 对上周事件作了更新：攻击者在 2026-10-01 至 11-23 期间获得对部分系统的未授权访问，范围涉及支持 Similarity、SimCheck、iThenticate 和 Turnitin Feedback Studio 的系统。CEO Chris Caren 的表述是，受影响机构中可能包括部分用户在完整性产品中的账户信息，即姓名和邮箱；目前没有迹象表明学生提交的论文被访问；ExamSoft、Gradescope、LiftUpp 和 ProctorExam 未受影响。公司称已处理被利用的漏洞，系统已可正常使用，并聘请 Kroll 协助调查，计划在 12-14 前向受影响机构发送具体说明。不能据此写成论文库已被下载。

来源

```
https://www.bleepingcomputer.com/news/security/turnitin-confirms-student-data-exposed-in-education-platform-breach/
```

**工地点评：** 这是媒体转述的教育科技公司通报。学校或师生如收到官方通知，以机构来信为准；任何自称 Turnitin、却索要登录密码或论文原文的邮件都要小心。

* * *

声明：本文整理自公开报道、官方 changelog、会议议程与社区公开帖，仅供学习交流。不提供攻击步骤、未公开漏洞细节或盗版破解指引。文中工具与版本请以官方页面为准；涉及刷机 / 越狱 / root 仅面向自有设备与授权研究，操作前请自行评估变砖、保修与合规风险。
