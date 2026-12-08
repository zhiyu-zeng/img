---
title: 【微信】Perplexity披露AI黑客13分钟发起4.8万次请求，试图窃取云凭证
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352324&idx=2&sn=b6c104cbe06f180d1d34da41c869aea2&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:06:25+08:00
trace_id: f8cc28b3-fd44-41e6-bbd7-28d718519911
content_hash: 4666a677a78c9728bf43475557afdbf36645509454603465f6d991949e8a7707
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
notion_page_id: 43075244-d011-81e0-951a-c0834aff11ec
ioc: null
---

一个自主运行的AI Agent在13分钟内向Perplexity发送约4.8万次请求，目标是窃取云服务凭证。这场攻击发生在11月2日，攻击者遍历探测了约2.8万个猜测的API路径，峰值请求速率超过每秒200次。

Perplexity表示，已成功拦截所有探测流量，没有证据表明攻击者触达内部服务，也未获取客户隐私数据或平台机密信息。

该公司12月2日发布的事件报告显示，这场攻击最早可追溯至10月下旬的低流量探测活动。攻击者的核心目标，是获取可通过亚马逊Bedrock调用两款高级AI模型的凭证。

Perplexity在核查证据时发现，另外两家机构也遭遇了同类入侵，但这两次攻击均未达成窃取凭证的目标。

本次异常活动由Perplexity旗下的AI Agent平台Perplexity Computer率先识别。该平台标记到异常应用流量后向安全团队告警，分析师随即介入完成了攻击溯源。

本次攻击由自主运行的hacking Agent实施，并非新发现的恶意软件家族。此前谷歌发布的AI攻击相关报告曾记录，同一Agent框架Cairn已被用于真实入侵活动，本次发现进一步补充了相关攻击场景的覆盖。

Part01

13分钟发起4.8万次请求

多轮探测均未突破防护

11月2日的流量峰值是Perplexity成立以来观测到的最大规模API扫描。攻击者猜测的所有路径均返回HTTP 404响应，即对应路径不存在。

11月3日，攻击者又发起两次时长15分钟的扫描，分别发送约9300次和1.27万次请求，结果与此前一致。截至11月4日，Perplexity已追踪到40余个通过临时邮箱注册的账号，以及约290个住宅代理和云代理地址。如果仅监控单个账号，会漏掉大部分攻击活动。

该Agent还测试了服务端请求伪造（SSRF）漏洞，这类漏洞可诱使应用向攻击者无法直接访问的内部系统发送请求。Perplexity的出站URL检测机制成功拦截了所有此类尝试。

此外，AWS CloudTrail日志显示，14小时内共记录到3681次失败的亚马逊S3查询请求，涉及超过3300个唯一对象键。该Agent还尝试提升访问权限、读取其他用户的资源，但所有请求均被授权校验机制拦截。

Part02

溯源发现Cairn框架关联多起攻击

云防护需落实最小权限

调查人员溯源发现，部分探测流量来自一台暴露在公网的服务器，该服务器存储了超过1万份文件，包括攻击活动记录和运行日志。不过调查人员仅找到了针对一个攻击目标的完整任务记录。

这些记录显示，在获得初始任务指令后，该Agent在19.5小时内自主创建了276个后续执行任务。CISA此前发布的AI黑客预警也提到了Cairn框架，但该预警并未将其描述的事件与本次Perplexity遭遇的攻击相关联。

从记录来看，该Agent在其中一家受攻击机构获取了临时AWS凭证，在另一家机构收集到了Kubernetes密钥和AWS实例凭证。

Perplexity并未对找回的凭证进行独立有效性验证，部分发现来自该Agent自身的任务运行总结。公司已于11月4日将相关情况通报给两家受影响机构。

此前发生的easyDNS AWS密钥泄露事件也说明，即使攻击者的主要目标看似未达成，应急响应人员也应当全面核查云审计日志，避免遗漏潜在风险。

Perplexity表示，在追加更严格的网络和边缘访问限制之前，现有防护控制措施已经拦截了所有探测流量。公司安全团队没有仅依赖单账号阈值告警，而是通过共享网络特征和邮箱特征关联识别新注册的恶意账号。

对云安全团队而言，本次事件再次印证了两项核心云安全最佳实践：一是完整记录所有云API活动日志，二是为每个工作负载分配最小必要权限。

Part03

本次攻击相关IoC清单

地址域名已做去活化处理

注： 所有IP地址与域名均已做去活化处理（例如将.替换为\[.\]），防止意外解析或跳转。仅可在MISP、VirusTotal或内部SIEM等受控威胁情报平台内恢复原始地址。

参考来源：

Perplexity Reveals AI Hacker Launched 48,000 Requests in 13 Minutes to Steal Cloud Credentials

https://cybersecuritynews.com/perplexity-reveals-ai-hacker/
