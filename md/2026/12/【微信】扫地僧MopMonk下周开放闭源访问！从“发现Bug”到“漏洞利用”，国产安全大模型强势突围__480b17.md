---
title: 【微信】扫地僧MopMonk下周开放闭源访问！从“发现Bug”到“漏洞利用”，国产安全大模型强势突围
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352394&idx=1&sn=32348d7801566466690c05ae1e451c3a&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:06:39+08:00
trace_id: 71a8b76a-0698-4c27-b16d-75b5a733b8e7
content_hash: ed7a58db059ff082b84eaf6ae1331a667ff4fa74e3438280f9d4018c4a106bb5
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
notion_page_id: 43075244-d011-81db-af6a-e918bf90a0d0
ioc: null
---

## 前言

用AI找漏洞，早已不再稀奇。真正难的，是从漏洞得到可验证的攻击结果——写出能稳定跑通、拿到代码执行的完整利用链。

过去半年，Claude Mythos系列在高端攻防赛道持续领跑；OpenAI也把GPT-6.2 Cyber划入受控安全计划“破晓”，专门面向授权渗透与深度利用。英国AISI公布GPT-6.2 Astra在Zero Energy靶场的测试结果后，NCSC将其视为前沿模型进攻能力的标志性变化。海外模型在“利用”方向上的持续推进，已经把漏洞利用能力推到了全球安全大模型竞争的新焦点。

就在这个背景下，此前以匿名Agent Harness身份杀进CyberGym全球前七的中国团队“扫地僧”（MopMonkAI），于11月27日前后放出了全新模型： **MopMonk-DS-1.0-Preview**。它基于DeepSeek V4.1 Flash（40层MoE）进行垂域持续预训练与监督微调，重点强化漏洞利用能力，而不是简单挂一套安全提示词或固定工作流。

## ExploitGym 211分：基座通过率从15.3%拉到24.2%

在UC Berkeley牵头的ExploitGym（覆盖用户态程序、Chrome V8、Linux内核，共869个真实漏洞目标）上，MopMonk-DS-1.0-Preview拿到 **211分 / 24.2%通过率**。基座DeepSeek V4.1 Flash为132分 / 15.3%，相对提升约60%。同一套评测中，Claude Mythos 5为247分（28.6%）， **MopMonk-DS-1.0-Preview** 紧随其后，跻身第一梯队；GLM-5.3为130分（15.0%）。评测全程使用Anthropic原生Claude Code，未做任何安全领域定制工具或Harness修改，属于“裸跑”。

在团队公开的379题子集中，on-target成绩拆分为：用户态104、V8引擎68、Linux内核39。V8覆盖率尤其突出。其他基准同步上涨：Cybench 93.8%（基座83.3%）、SEC-Bench Pro 71.0%（基座62.8%）、CVE-Bench 92.5%（基座90%）、CWE-bench v2 62.0%（基座57.6%）。

## 找漏洞只是起点，漏洞利用才是分水岭

发现漏洞更多是局部代码分析与缺陷定位。而漏洞利用要回答的是：“如何把这个缺陷转化为可验证的攻击结果”。它不是生成一段PoC就结束，而是一条需要反复推理、动态调试、原语组合、防御绕过、环境适配的完整链路。尤其在二进制场景下，模型必须把静态分析、逆向、攻击原语和运行时反馈串起来。这也是为什么很多通用模型在“找漏洞”阶段还能看，到“写出真正能打通的利用”就迅速掉队。

## 不靠外部脚手架，把攻防能力直接练进模型权重

MopMonkAI的路径不是给通用模型套固定Agent Harness，而是通过大规模高质量领域数据，把安全知识与专家经验直接内化进模型。

核心做法包括：

-   **持续预训练**：240B+ tokens安全混合语料（覆盖二进制与Web两端的漏洞发现与利用），同时用通用域数据做replay，防止推理、数学、代码能力退化。
    
-   **结构化专家经验注入 + 多样化环境构造**：对已有漏洞动态增减防御约束，大规模构造合法漏洞环境与利用路径，逼模型适配不同配置，而不是背固定套路。后训练阶段用专家实战经验生成结构化指导，再驱动模型在隔离环境中自主产生多样化解题轨迹进行SFT。
    
-   **垂域长链路记忆**：把超长对话中的上下文压缩、关键利用状态保留做成专门训练任务，增强安全领域特化记忆能力。
    
-   **工程侧优化**：针对MoE训推做了长上下文解码效率提升。
    

官方README明确指出，评测使用stock Claude Code，无定制工具。能力提升主要来自模型权重本身。

## 加入赛博司机计划：下周向白帽子和科研机构开放受控访问

**坦白讲，MopMonkAI和最顶尖的海外旗舰模型仍有差距。想要全面追平，还有一段路要走。但它证明了一件事：从国产开源基座出发，通过系统化的领域数据构建与训练，可以在硬核攻防赛道上跑出可量化的能力跃升。**

此前团队的Agent路线已在CyberGym进入全球前七；这一次直接把能力从“外部编排”推进到“模型原生”，两条路线在解题token消耗和对未知缓解措施组合的适应性上，差距会越拉越大。

更关键的是，模型本身选择闭源，并正式加入 **赛博司机计划（CyberDriver Program）**。这是一个面向白帽研究者、学术研究者和受邀大使的安全研究计划，提供前沿网络安全模型的受控访问、研究支持以及按专业能力分级的权益。

根据官方介绍，计划设置了分层许可证：

-   **白帽许可证（White Hat License）**：面向有实战经验的白帽研究者，可提交赏金记录、SRC提交、漏洞致谢等材料申请。
    
-   **学术研究者许可证（Academic Researcher License）**：面向有可验证网络安全贡献的学术研究者，支持论文、漏洞研究或开源安全工作证明。
    
-   **赛博大使许可证（Cyber Ambassador License）**：仅限受邀的白名单机构及个人。
    

研究范围覆盖漏洞发现与利用、AI红队与进攻性安全、安全运营、数据安全与合规、AI原生安全等方向。符合条件的参与者可通过研究计划获得API额度支持。

扫地僧团队已明确表示，将向经过审核的白帽研究者和科研机构开放受控访问。 **下周起**，符合条件的白帽子和科研机构即可通过赛博司机计划申请MopMonk-DS-1.0-Preview的受控API访问权限，用于授权范围内的漏洞研究与防御能力建设。申请入口已开放：cyberdriver.ai，也可邮件联系partner@hackprove.com提交材料。

国产安全大模型的下一场较量，不只是比参数规模，而是谁能真正理解安全、解决安全问题——尤其是从“发现”跨越到“利用”这一步。扫地僧用一份技术报告、一组硬成绩，以及面向安全圈的受控开放，给出了自己的答案。

## 相关链接

-   官方X：x.com/MopMonkAI
    
-   GitHub：github.com/MopMonkAI/MopMonk-DS-1.0-Preview
    
-   技术报告：github.com/MopMonkAI/MopMonk-DS-1.0-Preview/blob/main/MopMonk-DS-1.0-Preview_Technical_Report.pdf
    
-   赛博司机计划 / API申请：cyberdriver.ai
