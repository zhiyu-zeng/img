---
title: 【微信】黑客利用AI改造工具发起全球攻击，瞄准WordPress、cPanel等服务器
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352394&idx=2&sn=ba4565292181c1c733ab5b949cc55eea&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:07:01+08:00
trace_id: 3be049d9-25e7-4611-872c-2d9c3a002751
content_hash: ec920e77f7d38e77172408cae7e0cf00157ec3f472bd77c75cfffe471c22f275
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
notion_page_id: 43075244-d011-8141-9111-c62823cf9b34
ioc:
  cves:
    - CVE-2024-28000
    - CVE-2024-51567
    - CVE-2026-41940
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

被追踪为UAT-10147的黑客组织利用人工智能改造攻击工具，针对CyberPanel、cPanel和WordPress服务器发起全球攻击。

研究人员从该组织暴露的基础设施中恢复的文件显示，其扫描活动覆盖全球656857台面向互联网的系统，对应目标清单也包含这些资产，活动主要集中在亚太地区。这一数字仅代表本次活动的扫描覆盖范围，并非黑客实际攻陷的主机数量。

该组织针对已公开披露漏洞的攻击取得了最明确的成果。其针对CyberPanel的测试确认可在24台主机上执行命令，针对cPanel的单独行动则发现部分服务器存在认证绕过风险。这些结果表明，主机服务相关的已知漏洞即使在公开披露后仍需重视：攻击者会持续探测未打补丁的系统。

思科Talos研究人员在12月3日发布的报告中指出，团队共分析了6360份从黑客基础设施中获取的文件，识别出包括Webshell在内的恶意工具。Webshell是一种可让攻击者远程控制服务器的脚本。分析人员在209份文件中发现了明显的AI辅助痕迹，但存放在该组织服务器上的工具，并不代表已经成功用于攻击目标。

Part01

三类平台漏洞测试完成

部分主机确认可入侵

在针对CyberPanel的行动中，UAT-10147针对CVE-2024-51567漏洞测试了13028个端点，验证确认可在24台主机上执行命令。目前尚无法确定攻击者后续保留了多少台主机的访问权限。本次测试利用的漏洞，与2026年8月披露的CyberPanel扫描器漏洞并非同一个——后者同样影响该主机平台，但不在本次测试范围内。

目录列表（来源：思科Talos）

针对cPanel与WebHost Manager（WHM），该组织利用AI改造了CVE-2026-41940漏洞的现有利用代码。该漏洞可让攻击者无需有效登录即可访问受保护功能。首次针对930个WHM端点的测试未取得阳性结果，后续两次测试共确认19个端点可访问受保护接口。经过更具针对性的后续验证，研究人员确认其中6个端点可被利用，攻击者能远程执行命令、未经授权修改密码。

针对WordPress的攻击活动呈现不同特征。在日本，该组织瞄准一个电商环境，在站点前台多次拒绝或限制请求后，攻击者将注意力转向了独立的后台主机名。

数据分析师开放目录工作流（来源：思科Talos）

在越南，攻击者检查站点是否存在漏洞插件，包括LiteSpeed Cache。此前已有其他攻击活动利用过LiteSpeed Cache插件的CVE-2024-28000漏洞，与本次事件中的插件漏洞一致。思科Talos将插件探测行为与后续漏洞利用尝试做了明确区分：这两类行为单独存在，都无法证明站点已被攻陷。

Part02

AI未实现自主入侵

防御需优先修补公网漏洞

从暴露的文件可以看出AI在攻击中发挥的作用，也能明确证据的边界。AI帮助该组织改造工具、提升系统测试效率，但日志并未显示AI能够独立完成入侵行为。在一起针对越南政府服务器的单独行动中，思科Talos确认攻击者下载了两个ArcGIS服务定义包。尽管针对该服务器的其他多次攻击未取得确认结果，但其中一个包泄露了内部用户名、工作站名称与GIS数据。

威胁攻击者工作流的两个阶段（来源：思科Talos）

主机运维团队应当优先修补暴露的控制面板与受影响WordPress插件的漏洞，随后检查管理接口与后台主机名是否可直接从公网访问。第二项检查十分关键，因为保护站点前台并不意味着其背后的系统同样安全。针对cPanel与WHM的修复版本，加拿大网络安全中心已在安全公告中按发布分支列出。

排查潜在入侵风险的团队应当核查现有日志，关注异常管理访问、密码修改与陌生文件，不要将扫描告警直接视为已被入侵的证据。

Part03

本次活动未公布哈希与网络IoC

仅提供Snort规则

SHA-256、SHA-1、MD5哈希值：报告正文未列出本次活动相关的哈希值。

IP地址、域名、URL：报告IoC章节未收录本次活动的网络指标清单。

Snort检测规则：思科Talos在防护覆盖章节列出了Snort 2与Snort 3的规则ID，这些属于检测参考，并非文件或网络IoC。

注意：报告中的IP地址与域名均做了无害化处理（例如用\[.\]替换点号），防止意外解析或生成可点击链接。请仅在MISP、VirusTotal或内部SIEM等受控威胁情报平台中还原原始地址。

参考来源：

Hackers Use AI to Exploit CyberPanel, cPanel and WordPress Servers in Global Attacks

https://cybersecuritynews.com/hackers-use-ai-to-exploit/
