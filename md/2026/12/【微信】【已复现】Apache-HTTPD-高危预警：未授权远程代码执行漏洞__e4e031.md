---
title: 【微信】【已复现】Apache HTTPD 高危预警：未授权远程代码执行漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzk0ODM3NTU5MA==&mid=2247498647&idx=1&sn=1dfa5825057d198cf1529a2e48d1fbe1&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:20:47+08:00
trace_id: 5b1807ba-370e-46df-a49b-235ee610518b
content_hash: ca9fd10f67284dc36f2998e1192c50c486151660824c75f0d41bc4b5435923e2
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·360漏洞研究院（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-810d-b98e-f2bc45041d3e
ioc:
  cves:
    - CVE-2026-106023
    - CVE-2026-119618
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

2026 年 11 月 11 日，Apache 披露了 HTTP Server 的 mod_http2 模块存在严重远程代码执行漏洞（CVE-2026-119618）。 满足前置条件时，远程攻击者无需登录或具备任何账户权限，即可能造成堆内存破坏，并以 Apache 服务进程的权限执行任意代码。仅提供 HTTP/1.1 的实例不受此漏洞影响。Apache 已发布 2.4.71 修复该问题，请优先更新可从公网访问的 HTTP/2 实例。

**利用前置条件：**

-   目标加载了未修复的 mod_http2；
    
-   启用了 HTTP/2（h2 或 h2c）；
    
-   能够向该 Apache 实例发送 HTTP/2 请求。
    

目前 **图龙锋已成功复现该漏洞**。本文包含完整影响范围、正式修复方案、技术原理与复现细节。

受影响的版本：

-   2.4.55 <= Apache HTTP Server <= 2.4.70
    
-   2.0.8 <= 独立部署的 mod_h2（GitHub 发布版） <= 2.0.42
    
-   升级至 Apache HTTP Server 2.4.71 或更高版本
    
-   独立 mod_h2 部署升级至 Apache HTTP Server 2.4.71 或更高版本，并改用其随附的 mod_http2
    

漏洞根源在于 mod_http2 模块的 assign_headers() 函数（modules/http2/h2_request.c）。与 HTTP/1.1 按连接顺序处理请求不同，HTTP/2 支持在单个 TCP 连接上对多路复用的并发流进行并行处理，这要求线程在访问共享内存结构时必须进行严格的同步。

在处理 HTTP/2 请求时，assign_headers() 会将共享的头部表（req->headers）克隆到当前请求自己的 headers_in 结构中，但随后又写入了原始的共享头部表（例如将 Content-Length 置 0），且未做充分同步。该共享表同时被连接/主线程（h2_request_end_headers）与工作线程（h2_c2 及相关过滤器代码）访问，形成对 APR 表结构的并发修改窗口，从而导致堆内存破坏。

漏洞触发需满足以下条件，系统才真正面临风险：

1\. Apache HTTP Server 版本在 2.4.55 至 2.4.70 之间，或单独部署的 mod_h2 版本在 2.0.8 至 2.0.42 之间；

2\. 已通过 Protocols 指令启用 HTTP/2（h2 或 h2c）；

3\. 攻击者能够通过网络访问该 HTTP/2 服务。

在满足上述条件时，攻击者无需任何身份认证，只需发送特制的并发 HTTP/2 请求，即可迫使多个执行线程同时访问和修改共享状态，触发竞争条件并破坏服务器堆内存。堆破坏虽然通常首先表现为工作进程崩溃（拒绝服务），但攻击者可以通过堆布局调整（heap grooming）覆盖关键内存指针，最终以 Web 服务器用户权限（如 www-data、apache、daemon）实现任意远程代码执行（RCE），进而可能导致服务器被完全接管、托管数据泄露或作为跳板进行内网横向移动。

本漏洞由 Anthropic 的 OSS Scanner 发现（编号 ANT-2026-MAPKT6MZ），共同发现者还包括谷歌云漏洞研究团队（Google Cloud Vulnerability Research）的 Anthony Weems 与 Simon Scannell。

360漏洞研究院依托图龙锋已成功复现该漏洞CVE-2026-119618，攻击者无需认证，只需向启用了 HTTP/2 的目标服务器发送大量精心构造的并发 HTTP/2 请求，竞争触发 assign_headers() 中对共享头部表的并发读写，即可造成工作进程堆损坏，进一步利用可实现远程代码执行。

Apache HTTP Server mod_http2 模块竞争条件堆破坏漏洞

360图龙锋近期开展"WebServer 专项"挖掘工作，在主流 Web 服务器目标上发现并提交 40 余个安全问题，覆盖 Apache/httpd、Nginx、GoAhead、OpenLiteSpeed、Lighttpd 等，相关 Web 服务器公网存活规模达数百万级。目前，更多漏洞仍在协助厂商密集修复中。

在本次 Apache HTTP Server 2.4.71 版本修复的三个 CVE 中，除 CVE-2026-119618 外，还包括由 360图龙锋（360 TuLongFeng）发现的重要漏洞：

CVE-2026-106023（重要）：mod_md NULL 指针解引用导致子进程崩溃

此问题影响 Apache HTTP Server 2.4.30 至 2.4.70 版本，已于 2026-09-29 报告至 Apache 安全团队，由提交 1b47e95 修复，并随 2.4.71 版本于 2026-11-11 发布。

Apache 官方公告致谢信息如下：

**360安全智能体：** 支持该漏洞攻击的智能分析 **。**

**360测绘云 Quake**：默认支持该产品的指纹识别。

**360高级持续性威胁预警系统**：预计 2026年11月16日发布规则更新包，支持该漏洞利用行为的检测。

**360资产与漏洞检测管理系统**：预计 2026年11月16日发布规则更新包，支持该漏洞利用行为的检测。  
**本地安全大脑**：默认支持该漏洞的PoC检测。

2026年11月13日，360漏洞研究院发布本安全风险通告。

https://httpd.apache.org/security/vulnerabilities_24.html

https://www.cve.org/CVERecord?id=CVE-2026-119618

建议您订阅360漏洞情报服务，获取更多漏洞情报详情以及处置建议，让您的企业远离漏洞威胁。

邮箱：360VRI@360.cn

网址：https://vi.loudongyun.360.net

360 漏洞研究院，隶属于360安全能力中心。其成员常年入选谷歌、微软、华为等厂商的安全精英排行榜, 并获得谷歌、微软、苹果史上最高漏洞奖励。研究院是中国首个荣膺Pwnie Awards“史诗级成就奖”，并获得多个Pwnie Awards提名的组织。累计发现并协助修复谷歌、苹果、微软、华为、高通等全球顶级厂商CVE漏洞3000多个，收获诸多官方公开致谢。研究院也屡次受邀在BlackHat，Usenix Security，Defcon等极具影响力的工业安全峰会和顶级学术会议上分享研究成果，并多次斩获信创挑战赛、天府杯等顶级黑客大赛总冠军和单项冠军。研究院将凭借其在漏洞挖掘和安全攻防方面的强大技术实力，帮助各大企业厂商不断完善系统安全，为数字安全保驾护航，筑造数字时代的安全堡垒。
