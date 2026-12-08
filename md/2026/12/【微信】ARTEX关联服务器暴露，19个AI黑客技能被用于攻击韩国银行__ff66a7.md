---
title: 【微信】ARTEX关联服务器暴露，19个AI黑客技能被用于攻击韩国银行
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352616&idx=4&sn=f1bdef445b2c3cf9366335d58e81cbf2&chksm=bcddd39fb3db47cd79b8ee38c1d784483f17157aa16e7d859a372b284a25080665a3b85aac3e
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:07:57+08:00
trace_id: 6c4703fe-05e2-4a85-9b09-6d9fb6fccb1f
content_hash: 576d743e962731ffd35b792ccd97843aa1aa561060cc08b904eb373a9e0917ae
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
notion_page_id: 43075244-d011-8173-a62c-f141ef5c56a0
ioc: null
---

与韩国金融机构ARTEX攻击相关的暴露服务器，共披露19个定制AI skills，覆盖Web应用测试、Android设备自动化等场景。

Hunt.io在关联ARTEX控制台的一台香港暂存服务器记录中发现了这些skills。文件日志显示这些skills共被调用147次，研究人员可借此还原攻击者的操作流程。但日志未记录针对每家银行具体使用了哪些skills，也无法证明某一次调用直接导致了入侵。

攻击活动发生在2026年9月底至10月初。CrowdStrike在10月7日的调查中，将ARTEX与多起导致数据窃取的入侵事件关联。已披露的攻击目标包括金融经纪人使用的贷款进度查询服务，以及银行员工的移动办公支持系统。

据Cyber Security News此前报道，CrowdStrike以中等置信度评估，该未知攻击者大概率使用中文，攻击动机为经济利益。

Hunt.io通报称共有7家金融机构遭入侵，估计受影响人数在6.6万至6.7万之间，涉及约2200家企业。泄露的信息包括个人信息、就业信息、收入信息及贷款信息。

CrowdStrike尚未确认受影响机构的总数，因此上述数据仅为通报中的估算值，并非经核实的、与单一攻击者关联的受害主体统计结果。

Part01

溯源定位两台关联服务器

还原ARTEX攻击基础设施

Hunt.io在调查中，从已知的ARTEX控制台IP 38.244.50\[.\]120 溯源，追踪到位于香港的第二台服务器23.248.226\[.\]250。

该服务器存在无需登录即可访问的开放目录，两个文件夹中共暴露42个文件，总大小约105MB。目录中的配置文件和维护脚本均指向ARTEX控制台，印证了Hunt.io的结论：这台香港服务器是攻击者使用的暂存主机。

攻击链（来源：Hunt.io）

这一关联判定十分关键：仅靠IP重合或页面标题匹配只能推测存在关联，无法证实关系。但本次案例中，一台服务器上的多个文件均独立指向另一台，足以确认二者关联。

控制台主机同样暴露了ARTEX登录界面和另一个目录列表。两台服务器结合，让研究人员既能看到该工具面向公网的基础设施，也能获取攻击者留下的操作记录。

检测到的网络服务（来源：Hunt.io）

Part02

19个定制AI skills曝光

覆盖多类攻击操作场景

这些skills是面向Claude Code的可复用指令，并非19个独立的漏洞利用程序。部分skills可辅助Agent发现公网暴露资产，或审计Web应用代码与登录流程。

其余skills覆盖支付逻辑测试、Android应用分析、移动设备租赁、证据存储等场景。日志记录的147次调用表明攻击者反复使用该skills库，但这一数字并非成功攻击的次数统计。

Hunt.io还发现了Linux漏洞利用和加密货币相关的材料，但无法直接将其与银行入侵事件关联。

Claude Code是交互接口，但实际执行任务的模型不一定是Claude。CrowdStrike确认，ARTEX使用的主模型为DeepSeek V4.1 Flash，在其他会话中还发现了GLM 5.3和Grok 4.6的使用痕迹。

Hunt.io提取的配置文件也证实，该工具支持接入多个模型服务。这一区别在调查中十分重要：记录中出现Claude Code仅能说明处理会话的软件是它，无法证明底层模型的供应方是对应的企业。

Hunt.io从100个代理身份的初始样本中，共识别出79个不同的出口IP地址。其中可定位地理位置的IP中，26个位于美国，9个位于荷兰，位列第二。出口地址是代理网络的流量流出节点，并不代表控制者的实际位置。这类地址可用于日志回溯，但也意味着仅封禁少量IP无法拦截所有攻击请求。

出口节点（来源：Hunt.io）

这起事件也提醒银行，防护范围不能仅覆盖面向客户的主站。即使不属于网上银行系统，面向经纪人的贷款工具、员工门户也可能存储敏感数据。

安全团队可首先排查这类服务是否可从公网访问，其次验证所有敏感记录请求都受访问控制策略约束，同时审计日志中是否存在跨大量账户的重复查询行为。

Cyber Security News此前还报道过一项针对暴露AI黑客框架的大范围研究，研究发现5083台主机上部署了ARTEX，但该数字仅统计部署量，不代表确认发生了攻击。本次调查中，关联服务器的文件与活动记录构成了更有力的证据，但这些文件仍无法确认攻击者最初入侵各机构的具体路径。

Hunt.io表示，在报告发布前已通报相关国家的计算机应急响应团队。本文未复现受影响系统中的个人记录或凭证信息。

Part03

发布ARTEX攻击IOC

支持防御方排查检测

参考来源：

Exposed ARTEX Servers Reveal 19 AI Hacking Skills Used in South Korean Bank Attack

https://cybersecuritynews.com/artex-ai-hacking-skills-exposed/
