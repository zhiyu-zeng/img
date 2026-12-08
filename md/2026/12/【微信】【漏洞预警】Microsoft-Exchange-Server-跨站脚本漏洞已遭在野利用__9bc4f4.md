---
title: 【微信】【漏洞预警】Microsoft Exchange Server 跨站脚本漏洞已遭在野利用
source: https://mp.weixin.qq.com/s?__biz=Mzk0ODM3NTU5MA==&mid=2247498771&idx=1&sn=ccd523995852301fefced90c108c0285&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:22:45+08:00
trace_id: 31ee10fe-3c8e-4de4-b860-093e5b9877bd
content_hash: 483efd0330f111a1b87fd44840e16f0c575f704fab1297809179f57459c3aefd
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
notion_page_id: 43075244-d011-814e-acb5-f78d58aadc83
ioc:
  cves:
    - CVE-2026-145693
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Microsoft Exchange Server 曝出严重跨站脚本漏洞（CVE-2026-145693），攻击者可通过发送特制邮件，在目标用户使用 OWA 打开邮件并满足特定交互条件时，使任意 JavaScript 在用户浏览器上下文中执行。微软已确认存在在野利用，目前尚未发布永久修复补丁。

**利用前置条件：**

-   攻击者能够向目标用户发送邮件
    
-   目标用户通过受影响的 Exchange OWA 打开特制邮件，并满足特定交互条件
    

受影响软件版本：

Exchange Server Subscription Edition（SE）：所有更新级别

Exchange Server 2016、Exchange Server 2019：已停止支持，微软建议视为永久存在漏洞风险

不受影响：Exchange Online

**正式防护方案**

截至 2026-12-07，微软尚未发布永久修复补丁，正在准备 Exchange Server SE 的安全更新。建议关注官方公告，待补丁发布后尽快安装。对于已停止支持的 Exchange Server 2016、2019，建议规划迁移至受支持的 Exchange Server SE 或 Exchange Online。

近日，微软披露了 Microsoft Exchange Server Outlook Web Access（OWA）中存在的跨站脚本漏洞（CVE-2026-145693）。该漏洞涉及网页内容生成时对不可信输入的处理不足。攻击者可向目标用户发送特制邮件，当用户通过 OWA 打开该邮件并满足特定交互条件时，恶意 JavaScript 可在用户浏览器上下文中执行，可能影响邮箱会话的机密性与完整性。微软已检测到实际利用活动，但尚未公开具体触发条件及完整利用细节。

2026年12月7日，360漏洞研究院发布本安全风险通告。

https://techcommunity.microsoft.com/blog/exchange/addressing-the-exchange-server-december-2026-vulnerability-cve-2026-145693/4579588

建议您订阅360漏洞情报服务，获取更多漏洞情报详情以及处置建议，让您的企业远离漏洞威胁。

邮箱：360VRI@360.cn

网址：https://vi.loudongyun.360.net

360漏洞研究院，隶属于360安全能力中心。其成员常年入选谷歌、微软、华为等厂商的安全精英排行榜, 并获得谷歌、微软、苹果史上最高漏洞奖励。研究院是中国首个荣膺Pwnie Awards“史诗级成就奖”，并获得多个Pwnie Awards提名的组织。累计发现并协助修复谷歌、苹果、微软、华为、高通等全球顶级厂商CVE漏洞3000多个，收获诸多官方公开致谢。研究院也屡次受邀在BlackHat，Usenix Security，Defcon等极具影响力的工业安全峰会和顶级学术会议上分享研究成果，并多次斩获信创挑战赛、天府杯等顶级黑客大赛总冠军和单项冠军。研究院将凭借其在漏洞挖掘和安全攻防方面的强大技术实力，帮助各大企业厂商不断完善系统安全，为数字安全保驾护航，筑造数字时代的安全堡垒。
