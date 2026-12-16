---
title: 【微信】（IIS2Bleed）Windows HTTP.sys 未授权信息泄露漏洞，可导致远程代码执行
source: https://mp.weixin.qq.com/s?__biz=Mzk0ODM3NTU5MA==&mid=2247498802&idx=1&sn=e565b193b4524deca3a26f8d0807713e&chksm=c240551cb03a9d2233bfeb2a813b4d973e44041585a94942259cdfeaf0e03350176a24658b75
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:06:53+08:00
trace_id: dd386e38-f76f-42d9-8ea8-3c40d34f6fbe
content_hash: 24bb1e6959bc09f8395bde8faafff21e69e9951b322da74b34e7a9de12b73f06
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
notion_page_id: 43875244-d011-81a8-91e6-fcb58f202370
ioc:
  cves:
    - CVE-2026-145705
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Microsoft Windows HTTP.sys 曝出高危未授权信息泄露漏洞（CVE-2026-145705，CVSS 3.1：7.5）。攻击者无需有效身份凭据，即可能通过网络读取服务端敏感内存数据。在特定 IIS 应用部署条件下，敏感密钥泄露可能进一步导致远程代码执行。

**利用前置条件：**

-   攻击者能够通过网络访问受影响的 HTTP 服务
    
-   进一步实现远程代码执行依赖特定 IIS 和 ASP.NET 应用部署条件，以及敏感应用密钥的泄露。
    

其中，HTTP/1.1 不受公开研究所描述的漏洞机制影响

**目前图龙锋已成功复现该漏洞。** 本文包含完整影响范围、正式修复方案、技术原理与复现细节。

受影响系统版本：

Windows 10 系列

Windows 11 系列

Windows Server 系列

-   2019：10.0.17763.0 ≤ 版本 < 10.0.17763.9623
    
-   2022：10.0.20348.0 ≤ 版本 < 10.0.20348.6016
    
-   2025：10.0.26100.0 ≤ 版本 < 10.0.26100.34029
    

其中，Windows Server 2019、2025 的 Server Core 安装版本也受到影响。

**正式防护方案**

目前微软已发布安全更新修复该漏洞，建议受影响用户将 Windows 操作系统升级至以下对应的修复版本或后续安全版本。

Windows 10 系列

-   Windows 10 1809：版本 ≥ 10.0.17763.9623
    
-   Windows 10 21H2：版本 ≥ 10.0.19044.7940
    
-   Windows 10 22H2：版本 ≥ 10.0.19045.7940
    

Windows 11 系列

-   Windows 11 24H2：版本 ≥ 10.0.26100.10248
    
-   Windows 11 25H2：版本 ≥ 10.0.26200.10248
    
-   Windows 11 26H1：版本 ≥ 10.0.28000.3779
    
-   Windows 11 26H2：版本 ≥ 10.0.26300.10248
    

Windows Server 系列

-   Windows Server 2019：版本 ≥ 10.0.17763.9623
    
-   Windows Server 2022：版本 ≥ 10.0.20348.6016
    
-   Windows Server 2025：版本 ≥ 10.0.26100.34029
    

近日，微软披露了 Windows HTTP.sys 中存在的越界读取信息泄露漏洞（CVE-2026-145705）。HTTP.sys 是 Windows 内核 HTTP 驱动，为 IIS 及其他使用 Windows HTTP Server API 的应用提供 HTTP 服务支持。

该漏洞源于 HTTP.sys 在处理 HTTP/2 和 HTTP/3 范围请求时，未能正确维护内部范围计数与实际响应数据之间的一致性，导致响应构建过程中发生缓冲区越界读取，使服务端意外返回超出预期范围的内存数据。

攻击者无需身份认证，即可能获取服务端敏感信息，包括应用配置文件、缓存数据及数据库连接信息等。在特定 IIS 和 ASP.NET 应用部署条件下，应用密钥泄露还可能进一步破坏应用安全机制，导致攻击者以 IIS 应用程序池身份执行任意代码。

图片内容来源于iis2bleed.com演示

360漏洞研究院依托图龙锋已成功复现 CVE-2026-145705。在实验环境中，成功验证了未经身份认证获取服务端敏感配置信息的风险，并在特定 IIS 应用部署条件下进一步实现远程代码执行。

Windows HTTP.sys 未授权信息泄露漏洞复现

服务端远程代码执行复现

**360安全智能体：** 支持该漏洞攻击的智能分析 **。**

**360测绘云 Quake**：默认支持该产品的指纹识别。

**360高级持续性威胁预警系统**：预计 2026年12月11日发布规则更新包，支持该漏洞利用行为的检测。

**360资产与漏洞检测管理系统**：预计 2026年12月11日发布规则更新包，支持该漏洞利用行为的检测。  
**本地安全大脑**：默认支持该漏洞的PoC检测。

2026年12月10日，360漏洞研究院发布本安全风险通告。

https://iis2bleed.com/

https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145705

https://nvd.nist.gov/vuln/detail/cve-2026-145705

建议您订阅360漏洞情报服务，获取更多漏洞情报详情以及处置建议，让您的企业远离漏洞威胁。

邮箱：360VRI@360.cn

网址：https://vi.loudongyun.360.net

360漏洞研究院，隶属于360安全能力中心。其成员常年入选谷歌、微软、华为等厂商的安全精英排行榜, 并获得谷歌、微软、苹果史上最高漏洞奖励。研究院是中国首个荣膺Pwnie Awards“史诗级成就奖”，并获得多个Pwnie Awards提名的组织。累计发现并协助修复谷歌、苹果、微软、华为、高通等全球顶级厂商CVE漏洞3000多个，收获诸多官方公开致谢。研究院也屡次受邀在BlackHat，Usenix Security，Defcon等极具影响力的工业安全峰会和顶级学术会议上分享研究成果，并多次斩获信创挑战赛、天府杯等顶级黑客大赛总冠军和单项冠军。研究院将凭借其在漏洞挖掘和安全攻防方面的强大技术实力，帮助各大企业厂商不断完善系统安全，为数字安全保驾护航，筑造数字时代的安全堡垒。
