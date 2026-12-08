---
title: 【微信】vBulletin高危漏洞PoC公开，未授权可远程执行代码
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352324&idx=3&sn=5b402f35d359fa5c25225568afc4110b&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:05:58+08:00
trace_id: 2b334456-9934-4083-a40c-07e6e13f2e0a
content_hash: 4fc244fc531bd65eca8159de141248850592e495aa921989f77ba4417ed52791
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·FreeBuf（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81b1-b430-c9861fdfe79d
ioc:
  cves:
    - CVE-2026-137328
    - CVE-2026-137329
    - CVE-2026-137330
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Part01

高危漏洞PoC公开

vBulletin存在一处高危漏洞，无账号的攻击者可在自托管论坛服务器上执行操作系统命令，相关PoC目前已对外公开。

该漏洞编号为CVE-2026-137330，被命名为vBulletin2Shell，官方已于11月19日发布更新完成修复。安全研究员Duarte Santos于周二发布了漏洞的完整分析报告，目前尚未发现利用该漏洞发起的真实攻击。

官方以Patch Level 1更新的形式，为三个受支持的版本分支推送了修复，管理员需安装对应自身运行分支的版本。

vBulletin官方建议使用旧版本的管理员直接升级至6.2.4 Patch Level 1。漏洞记录显示，6.2.2 Patch Level 1之前的所有版本，以及未打补丁的6.2.3、6.2.4分支均受影响，但记录未说明实际测试过的最旧版本范围，即使分支版本号更高，只要未安装对应补丁，同样存在安全风险。

无法立即安装补丁的管理员没有官方临时缓解方案可用。官方公告未提供任何规避措施，研究人员建议可临时部署WAF规则拦截攻击，但该方案尚未经过独立验证。托管服务vBulletin Cloud已自动完成补丁安装，用户无需采取任何操作。

Part02

漏洞获严重风险评级

该PoC自周二研究人员发布后便已公开。负责分配漏洞编号的机构VulnCheck对该漏洞的评级为严重：CVSS 3.1版本得分9.8分，CVSS 4.0版本得分9.3分，已于昨日正式发布该漏洞的详细记录。美国国家漏洞数据库目前采用VulnCheck给出的评分，未发布自身的评分结果。截至今日，该漏洞尚未被纳入美国网络安全和基础设施安全局（CISA）的已知被利用漏洞目录，The Hacker News也未发现已确认的在野攻击案例。

该漏洞属于PHP对象注入漏洞，存在于vBulletin处理BBCode附件设置的逻辑中，不可信输入可触达重建已存储对象的代码段，最终被转化为系统命令执行。

攻击者无需认证，仅需发送单个请求即可完成利用，执行命令的权限为Web服务用户权限，可读取论坛配置文件并访问数据库。

研究人员尚未演示针对真实站点的攻击，其网站上的交互演示为模拟环境，他发布的技术分析报告与VulnCheck的安全公告已完整披露漏洞细节。

vBulletin在11月19日的更新公告中，仅提到该版本修复了搜索与私信API中可能导致用户信息泄露的问题，并未提及远程代码执行风险。CVE记录显示，本次代码执行漏洞同样是通过该补丁修复的。

Part03

同批次修复两隐私漏洞

这并非vBulletin已修复漏洞首次出现公开PoC。今年7月，研究人员就曾公开另一个vBulletin独立漏洞的利用代码，The Hacker News当时完成了部分复现，未接到相关攻击报告。

本次更新还同时修复了两个无需登录即可泄露隐私数据的漏洞。其中CVE-2026-137328可允许任意攻击者读取用户私信，包括私信内容、收件人及附件详情；CVE-2026-137329可允许攻击者读取其他用户保存的搜索记录，以及搜索条件匹配的私信内容，但利用该漏洞需要用户执行特定操作。

这两个隐私漏洞均不依赖本次的代码执行漏洞，目前也没有证据表明三个漏洞曾被组合利用。Duarte Santos表示，他还向厂商上报了另外6个安全问题，其中4个将在官方修复后再公开细节。

参考来源：

Critical vBulletin Flaw Gets Public Exploit for Unauthenticated Remote Code Execution

https://thehackernews.com/2026/12/critical-vbulletin-flaw-gets-public.html
