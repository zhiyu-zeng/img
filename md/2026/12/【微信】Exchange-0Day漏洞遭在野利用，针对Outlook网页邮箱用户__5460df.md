---
title: 【微信】Exchange 0Day漏洞遭在野利用，针对Outlook网页邮箱用户
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352616&idx=2&sn=2c42148140950b132e5bbffcf393c297&chksm=bc1e3a89f629eb3703c64298a01d8ca778549c739372bf6672a7912999c4cb8afda195157235
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:08:22+08:00
trace_id: 15c03dde-2a03-448c-8483-3a0f8fa3af57
content_hash: 8bf0494cd8084e8859e94bb89aa88a6df1a60a05d7083cc786e325da4da28b68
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
notion_page_id: 43075244-d011-815e-b5bc-cf6c7ddb02e1
ioc:
  cves:
    - CVE-2026-145693
    - CVE-2026-42897
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

微软已证实，攻击者正在利用Microsoft Exchange Server的一个高危漏洞，可通过受害者的Outlook网页邮箱会话读取或发送邮件。

该漏洞编号为CVE-2026-145693，于2026年12月6日披露，严重等级评分为9.3（满分10分）。微软已发布紧急缓解措施，同时正在研发永久安全更新。

微软发布的安全公告显示，攻击者无需拥有Exchange账号，即可向受影响服务器上的邮箱发送特制消息。

如果收件人在Outlook Web Access（OWA）中打开这一消息，且满足所需的交互条件，就会触发漏洞。此时攻击者控制的JavaScript代码，可在收件人当前的浏览器会话中运行。

微软将该漏洞归类为跨站脚本漏洞，这类漏洞允许不受信任的代码在受信任的网页上下文内运行。

Part01

仅本地Exchange SE受影响

旧版本永久存风险

Exchange团队发布的指南显示，该漏洞影响披露时所有更新版本的本地部署Exchange Server订阅版（SE），Exchange Online不受影响。

这一差异十分关键，因为Outlook网页版只是邮箱访问接口，不代表邮箱托管模式。管理员需要核实用户邮箱的实际托管位置，不能仅凭Outlook的名称判断。

微软明确表示，Exchange Server 2016和2019已停止官方支持，永久存在漏洞风险。据Cyber Security News此前10月Exchange服务中断事件的报道，2026年10月是这两个版本付费安全更新计划的最后一个计划发布节点。仍在运行上述版本的机构，应规划迁移至Exchange Server SE或Exchange Online。

Part02

复用旧漏洞防护方案

需确认缓解措施启用

微软重新启用了此前为5月OWA漏洞（CVE-2026-42897）部署的防护方案，仍保留该缓解措施的服务器已具备针对本次漏洞的防护能力。

此前针对该旧漏洞发布的6月安全更新，无法永久修复本次12月披露的新漏洞。管理员应主动核实缓解措施是否处于激活状态，不能想当然认为安装过此前的更新就足够。

如果运行2026年6月及更新版本的Exchange SE服务器启用了Exchange紧急缓解服务，系统会自动应用防护措施。更早的版本无法检测新发布的缓解措施。

Exchange Health Checker生成的报告，可显示当前已应用或被拦截的缓解措施。对于离线服务器或无法使用该服务的环境，微软建议在权限提升的Exchange命令行管理程序中运行本地Exchange缓解工具，执行命令为 `.\EOMT.ps1 -CVE "CVE-2026-42897"` 。命令中使用旧漏洞编号是官方刻意设计的。

Part03

缓解存在兼容局限

可能引发部分功能异常

本次缓解措施基于内容安全策略实现，这是一种浏览器控制机制，可限制页面中可运行的脚本范围。该措施无法为Internet Explorer或处于IE模式的Microsoft Edge中的会话提供防护。

微软同时提醒，该缓解措施可能导致多项网页邮箱功能异常。具体表现包括网页版日历打印功能失效、内联图片无法正常显示、已发布日历返回HTTP 500错误，还可能触发 `OWACalendar.Proxy` 监视器的不健康状态告警。

对于需要打印日历的用户，微软建议使用Outlook桌面客户端，或直接对网页日历进行截图。如果内联图片无法正常显示，建议将图片作为附件发送。

对管理员而言，当前首要任务是逐一确认所有受影响服务器都已启用防护。在永久安全更新发布并完成安装前，需保持该缓解措施持续生效。

参考来源：

Hackers Are Actively Exploiting Exchange 0-Day Flaw to Target Outlook Webmail Users

https://cybersecuritynews.com/exchange-server-0-day-exploited/
