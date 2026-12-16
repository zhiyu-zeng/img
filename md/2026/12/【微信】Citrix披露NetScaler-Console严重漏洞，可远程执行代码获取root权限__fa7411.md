---
title: 【微信】Citrix披露NetScaler Console严重漏洞，可远程执行代码获取root权限
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352949&idx=2&sn=102fb410cbc09eb0a272a330268ce833&chksm=bcbcb5fab72aa1f67f10e90b87d520b9af5b4d192765703e4e38c5ed0f8cb13016f76b170eb0
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:01:39+08:00
trace_id: 87fed67a-a091-4902-b386-b893e7364650
content_hash: f3079fbd8e690e0fa3562bb847cc815329fa1c28c931e89c4cc2a528bf04b838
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
notion_page_id: 43875244-d011-81af-9860-ec1156d9f8db
ioc:
  cves:
    - CVE-2026-141122
    - CVE-2026-141123
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Citrix披露NetScaler Console与NetScaler Console Agent存在两个严重漏洞。攻击者可利用这些漏洞远程执行代码、中断服务，甚至获取root权限。

两个漏洞编号分别为CVE-2026-141122和CVE-2026-141123，CVSS v4.0评分均为9.4分。12月10日发布的安全公告显示，受影响范围为所有受支持的NetScaler Console 14.1分支版本，具体为构建号低于14.1-74.36的版本，官方敦促客户尽快完成升级。

两个漏洞的利用前提均为攻击者能够访问NetScaler Console的IP地址，但接入后的利用条件存在差异。内存溢出漏洞无需任何账号即可利用，权限提升漏洞仅需低权限账号即可触发。这一差异直接影响补丁优先级排序：私有管理地址虽能限制可访问控制台的范围，但无法让受影响版本免于风险。

根据NetScaler Console安全公告，这些漏洞由Cloud Software Group产品安全团队的研究人员通过AI辅助分析技术发现。官方明确，本次发现的是软件原生缺陷，与恶意程序无关。公告未通报漏洞存在活跃在野利用情况，也未表示调查人员发现了相关恶意载荷。

Part01

两漏洞利用门槛不同

未证实可链式获取root权限

CVE-2026-141122包含多处内存溢出问题，这类漏洞的成因是软件运行时读写超出内存缓冲区边界。Citrix表示，该漏洞可导致程序行为异常、拒绝服务，甚至可能让攻击者远程执行代码。该漏洞的利用条件为邻接网络访问权限，无需任何用户交互。此前披露的NetScaler Console内存漏洞仅涉及服务中断问题，对应的CVE编号和修复版本不适用于本次漏洞。

CVE-2026-141123包含多处注入漏洞，这类漏洞的成因是软件将特殊输入传递给其他组件前，未对输入做安全处理。Citrix表示，拥有低权限的用户可利用该漏洞获取系统最高级别的root权限。此前报道的NetScaler未授权命令执行漏洞涉及Console和Agent的其他缺陷，虽然同样需要账号才能利用，但底层漏洞原理与本次完全不同。

公告未说明攻击者是否可以组合利用这两个CVE漏洞，也未明确CVE-2026-141122场景下远程执行的代码会继承哪些权限。目前只能确认两个独立风险，无法证实存在从未授权访问直接获取root权限的完整利用路径。管理员还需注意，本次更新与其他公告中发布的NetScaler ADC、Gateway修复补丁相互独立，后者针对不同组件，有单独的受影响版本范围。

Part02

官方发布修复版本

建议排查访问暴露面

Cloud Software Group建议用户升级至14.1-74.36或更高版本。管理员需要确认当前安装的Console具体构建版本，不能仅依据14.1的大版本号判断——受影响版本和修复版本都属于14.1大版本系列。公告在两个漏洞的描述中都提到了NetScaler Console Agent，但未单独公布Agent的修复版本。单独部署Agent的团队应联系Citrix支持确认适用的更新包，不要直接套用Console的版本号。

在安排升级的同时，管理员应梳理可访问Console IP的网络和系统范围。限制访问范围是有效的临时缓解措施，但不能替代补丁安装。此前关于NetScaler Console管理访问的报道也多次强调，管理接口不应暴露在公网。升级完成后，需验证当前运行的版本号，确认管理员仍可通过合规的管理路径访问控制台。

如果存在漏洞的Console曾对无需访问的网络开放，管理员应留存相关日志，排查是否存在异常管理操作或不明原因的服务故障。这类事件可为调查提供参考，但不能作为漏洞已被利用的证据。厂商目前未发布对应的检测规则，也未指明可确认漏洞被利用的特定日志条目。

Part03

官方未发布相关IoCs

无明确利用检测特征

注意：文中涉及的IP地址和域名均已做失活处理（例如使用\_\[.\]\_格式），防止意外解析或自动跳转。仅可在MISP、VirusTotal或内部SIEM等受控威胁情报平台中恢复原始地址。

参考来源：

Critical Citrix NetScaler Console Flaws Could Let Hackers Execute Code and Gain Root Access

https://cybersecuritynews.com/critical-citrix-netscaler-console-flaws/
