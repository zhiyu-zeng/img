---
title: 【微信】微软曝光ShadowWraith后门，攻击者可远程下发C#代码并在内存中执行
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651353027&idx=1&sn=ab403113c0c33e1bb5be4c41f4d63a38&chksm=bcaf8ffc7c2e7940f0d6d018dbca2a8b134d63b4bd775cb03b2011d9719cf0c87c7b6c60c32f
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:02:00+08:00
trace_id: 1cf20b56-966e-4050-8ff3-399e726ebc0c
content_hash: c6c5bd882db32ba5bbdd4fa67a6dddd7f06d925d3932895777c34454a34f6c1d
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
notion_page_id: 43875244-d011-819b-91f9-e540040b59dc
ioc: null
---

Part01

攻击者属Turla子集群

主要针对亚中东及乌克兰网络

微软日前披露，疑似隶属于俄罗斯Turla间谍组织的攻击者正在使用一款名为ShadowWraith的Windows后门。该后门可在受感染设备的内存中，编译并运行攻击者下发的C #源代码 。

由于所有执行代码均由攻击者实时下发，该后门的行为逻辑并非硬编码在文件中，而是在设备感染后才可灵活配置。

微软威胁情报团队将该攻击者集群追踪编号为Storm-2453，评估其有中等置信度属于Secret Blizzard的子集群。Secret Blizzard是其对该APT组织的内部命名，其他安全研究人员通常将其称为Turla。

攻击者既可以下发一次性执行的代码块，也可以指示后门将代码编译为驻留内存的模块，供后续重复调用。此外，后门还支持多项控制指令：修改模块轮询间隔、增删命令控制服务器配置、终止代码执行，以及从设备中彻底清除植入程序及所有运行痕迹。

Storm-2453的主要攻击目标位于亚洲和中东地区。该集群与Secret Blizzard另一子集群目前都在积极攻击乌克兰境内网络，乌克兰也是该组织活动最集中的区域"。本次分析未披露该后门的首次发现时间、初始入侵向量，以及受影响组织的具体规模。

Part02

技术分析聚焦.NET样本

通信链路采用多层加密保护

微软本次技术分析的对象是一个64位.NET可执行样本。研究人员指出，该后门与其他.NET恶意软件的核心差异有两点：一是对通信链路的防护强度极高，二是支持一次性执行与内存驻留模块两种运行模式。

后门运行时，会从指定文件路径读取XML配置文件，或使用程序内置的加密配置副本。分析发布时，研究人员仅观测到内置配置副本被使用，评估攻击者可能在攻击后期或初始访问阶段加载外部配置文件。

单个配置文件可写入多个命令控制服务器地址。所有外发消息都会用随机生成的32字节AES密钥加密，再用配置中存储的RSA公钥封装该AES密钥，同时对加密后的消息哈希进行签名，供服务器验证消息确实来自植入程序。完成上述流程后，消息还会经过第二层可配置混淆层（本次分析的样本采用XOR混淆方案），最终通过POST请求发送至服务器。

Part03

组织背景关联Snake行动

配套工具已被谷歌公开披露

2023年5月9日美方取缔Snake恶意软件行动时，美国网络安全与基础设施安全局（CISA）曾将该行动归因于俄罗斯联邦安全局（FSB）第16中心的下属单位，该行动的幕后组织正是Secret Blizzard。

微软表示，该组织的主要攻击目标包括外交部、大使馆、政府机构、国防部门及军工企业，攻击目的是窃取文档、PDF文件及电子邮件数据。

Storm开头的编号是微软对尚未高置信度归因到已知攻击者的活动集群的临时命名。Secret Blizzard的第二个子集群被微软命名为Kazuar子集群。

微软曾在5月14日的分析中详细披露Kazuar后门，称其正被改造为模块化僵尸网络的基础组件。Kazuar子集群的主要攻击目标位于欧洲、亚洲和南美洲。本次报告还涉及两款此前已被公开的工具。Kazuar子集群使用的FrostyStash框架，就是谷歌威胁情报组命名为STOCKSTAY的攻击框架。谷歌曾在6月25日的公开披露中首次曝光了该工具。

FrostyStash的功能由三个程序协同完成：网络组件负责维持与命令控制服务器的WebSocket连接，系统组件执行文件收集、屏幕截图、命令运行等任务，桥接组件通过本地SQLite数据库在两者之间传递任务指令。谷歌研究人员追踪发现，STOCKSTAY的开发活动最早可追溯至2022年12月。

同时用于保护FrostyStash和Kazuar的混淆库FrostyMorph，就是上述谷歌研究人员所说的K1MORPHER。该工具会隐藏字符串及其他常量，从存储在.NET程序集元数据中的GUID生成解密密钥，对上述内容进行解码。

Part04

微软发布去混淆工具

防护以检测狩猎为主

微软于报告发布当日，在GitHub的官方去混淆工具仓库中上线了针对FrostyMorph的去混淆工具。该工具需要.NET 10 SDK支持，同时需配置文件指定样本的解密函数，工具说明文档明确要求仅可在沙箱环境中运行。

本次报告未提及相关漏洞，因此应对措施以检测和威胁狩猎为主，无需安装补丁。Microsoft Defender防病毒软件将相关样本标记为Backdoor:Win64/ShadowWraith.A!dha和Backdoor:MSIL/ShadowWraith.B!dha，Defender for Endpoint会触发“检测到Secret Blizzard组织活动”的告警。

报告给出的其他加固建议包括配置Defender相关产品设置，以及添加防火墙规则阻止或限制向公网发起的出站RDP连接。

参考来源：

Microsoft Details ShadowWraith Windows Backdoor That Compiles and Runs C# in Memory

https://thehackernews.com/2026/12/microsoft-details-shadowwraith-windows.html
