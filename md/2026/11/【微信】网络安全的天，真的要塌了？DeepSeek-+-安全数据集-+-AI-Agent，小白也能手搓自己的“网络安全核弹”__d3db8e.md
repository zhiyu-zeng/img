---
title: 【微信】网络安全的天，真的要塌了？DeepSeek + 安全数据集 + AI Agent，小白也能手搓自己的“网络安全核弹”
source: https://mp.weixin.qq.com/s/q_XvvbEHBR9016iqgaJfnw
source_host: mp.weixin.qq.com
clip_date: 2026-11-29T07:29:29+08:00
trace_id: 08c125d8-9a49-4bea-8ed2-82a421b2792c
content_hash: a57f2bdc5d46b6806c2274d3a5d92ac64d5f086b4a203e5c4e360fadde4c77f4
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 42675244-d011-810b-b6d2-f9a5f46a7513
ioc:
  cves: []
  cwes:
    - CWE-89
  hashes: []
  domains: []
  tools: []
  techniques: []
---

**网络安全民工** *2026年11月26日 22:02*

**从一个开源大模型开始，自己训练网络安全基模：代码审计、漏洞分析、安全推理、威胁情报、自动化安全运营，一套技术方案拆解到底。**

如果有一天，一个普通开发者，不需要从零训练大模型，不需要组建几十人的安全专家团队，也不需要拥有庞大的 GPU 集群，就能基于开源模型训练一个懂漏洞、懂代码、懂攻防、懂安全运营的 AI。

甚至可以进一步把它接入漏洞扫描器、代码审计工具、威胁情报平台和自动化安全测试工具，让它自己规划任务、调用工具、分析结果、输出报告。

这意味着什么？

过去需要多年安全经验才能完成的部分工作，开始有机会被模型、数据和智能体重新封装。

这不是说小白突然就能成为顶级安全专家，也不是说微调一个模型就能自动发现所有漏洞。

真正值得关注的是：

**网络安全领域的专业能力，正在从专家个人经验，逐步转化为可以训练、复用、评测和编排的 AI 能力。**

这次就以 DeepSeek 为底座，结合 Hugging Face 上的网络安全数据集，拆解一套普通开发者也能逐步实现的网络安全垂直大模型方案。

我们不从零训练基础模型，而是直接利用开源基模，构建自己的 CyberSecurity LLM。

* * *

## 一、先看整体方案：如何打造自己的网络安全基模？

构建的不是一个简单的网络安全问答机器人，而是一个具备专业知识、代码理解、漏洞分析、风险推理和工具协作能力的网络安全 AI 系统。

整体可以拆成八个核心模块：

| 模块  | 核心技术 | 主要作用 |
| --- | --- | --- |
| 基础模型层 | DeepSeek【推荐】 | 提供语言理解、代码理解和推理能力 |
| 数据资产层 | CVE、CWE、代码、漏洞报告、安全知识 | 注入网络安全领域知识 |
| 数据工程层 | 清洗、去重、解析、分类、标注 | 将原始资料转化为训练样本 |
| 模型训练层 | CPT、SFT、LoRA、QLoRA、DPO | 形成垂直领域能力 |
| 知识增强层 | RAG、向量数据库、知识图谱 | 补充最新漏洞和专业知识 |
| 工具调用层 | MCP、Skills、Function Calling | 连接真实安全工具 |
| Agent 编排层 | 多智能体、任务规划、状态机 | 将模型能力转化为任务执行 |
| 评测与治理层 | Benchmark、专家审核、权限控制 | 确保结果可信、执行可控 |

整体技术链路：

**开源模型 → 安全数据采集 → 数据治理 → 领域微调 → 安全能力评测 → RAG增强 → Agent工具编排 → 授权环境验证 → 反馈迭代。**

这里有一个关键认知：

模型训练解决的是“让模型更懂网络安全”；RAG解决的是“让模型随时查到最新知识”；Agent解决的是“让模型能够调用外部工具完成任务”。

三者不是替代关系，而是互补关系。

## 二、第一步：DeepSeek 基座选型，不能只看参数量

这是整个方案最容易选错的地方。

很多人认为参数越大，安全能力越强。

实际上，网络安全模型的选型至少需要考虑六个维度：

1.  代码理解能力；
    
2.  长上下文能力；
    
3.  复杂逻辑推理能力；
    
4.  模型架构与微调兼容性；
    
5.  推理和训练成本；
    
6.  模型许可证及商业使用限制。
    

## 2.1 DeepSeek 模型家族对比

| 模型  | 参数规模 | 激活参数 | 适用方向 | 训练定位 |
| --- | --- | --- | --- | --- |
| DeepSeek-Coder-V2-Lite-Base | 16B | 2.4B | 代码分析、漏洞研究 | 中小规模实验 |
| DeepSeek-V3-Base | 671B | 37B | 综合推理、复杂分析 | 大规模研究 |
| DeepSeek-V4-Flash-Base | 284B | 13B | 长上下文、复杂任务 | 新一代研究 |
| DeepSeek-V4-Pro-Base | 1.6T | 49B | 高阶推理和复杂任务 | 大规模算力研究 |
| DeepSeek-R1-Distill-Qwen-7B | 7B  | 7B  | 轻量推理实验 | 小规模验证 |
| DeepSeek-R1-Distill-Qwen-14B | 14B | 14B | 安全分析、推理 | 中等规模实验 |
| DeepSeek-R1-Distill-Qwen-32B | 32B | 32B | 复杂安全推理 | 较高资源实验 |

注意：总参数与激活参数不是一回事。

## 2.2 为什么优先考虑 DeepSeek-Coder-V2-Lite-Base？

推荐将它作为第一轮安全模型实验的候选底座。

原因主要有三个：

**第一，代码能力是安全模型的重要基础。**

漏洞分析本质上离不开代码理解。模型需要理解变量流转、函数调用、数据校验、权限控制、异常处理和业务逻辑。

**第二，Base 模型适合研究领域适配。**

Base 模型适合开展领域继续预训练和监督微调实验；Instruct 模型则更适合直接用于对话任务和指令任务。

**第三，规模相对适合研究团队开展验证。**

相较数百亿、数千亿乃至万亿参数模型，16B 模型更适合作为工程实验的起点。但这并不意味着普通单卡就能轻松完成完整训练，MoE 架构、量化方案和训练框架都需要单独验证。

模型地址：https://huggingface.co/deepseek-ai/DeepSeek-Coder-V2-Lite-Base

## 2.3 Base、Instruct、Reasoner 到底怎么选？

这三个概念经常被混淆。

| 类型  | 主要特点 | 更适合的用途 |
| --- | --- | --- |
| Base | 预训练基础模型 | 领域继续预训练、SFT |
| Instruct | 已经过指令对齐 | 安全问答、任务指令、Agent交互 |
| Reasoner | 强调多步骤推理能力 | 漏洞根因分析、复杂安全推理 |

如果目标是训练一个专业的网络安全模型，优先考虑 Base 进行研究。

如果目标是快速做出一个能用的安全 AI 助手，可以从 Instruct 模型开始，再通过安全领域指令数据进行适配。

如果目标是研究复杂漏洞推理，可以把推理模型作为对照组。

特别注意：DeepSeek-R1-Distill-Qwen 系列是基于 Qwen 系列模型蒸馏得到的模型，并不是 DeepSeek 原生架构。它可以作为推理能力对照组，但不应该和 DeepSeek-Coder 原生模型混为一谈。

## 2.4 V4 为什么值得关注？

DeepSeek-V4 的技术方向值得重点研究。

它采用 MoE 架构，并引入：

-   CSA：Compressed Sparse Attention；
    
-   HCA：Heavily Compressed Attention；
    
-   mHC：Manifold-Constrained Hyper-Connections；
    
-   Muon 优化器；
    
-   百万 Token 长上下文能力。
    

这些技术有助于提升长上下文处理效率和模型训练、推理能力。

对于网络安全而言，长上下文尤其有价值：

-   一次分析大型代码仓库；
    
-   理解跨文件函数调用；
    
-   关联多个漏洞报告；
    
-   分析长时间跨度的安全日志；
    
-   理解复杂的攻击链和业务上下文。
    

但要注意：长上下文不等于自动具备全仓库代码审计能力。模型仍然需要代码索引、检索、依赖分析和静态分析工具辅助。

**先用 Coder-V2-Lite 跑通完整训练链路，再把 V4-Flash 作为后续高阶模型研究方向。**

## 三、第二步：安全数据工程，真正决定模型的上限

如果说 DeepSeek 是发动机，那么安全数据就是决定发动机能否发挥专业能力的核心燃料。

一个通用模型为什么懂很多知识？

因为它接触过大量不同领域的数据。

一个网络安全模型要理解漏洞、代码、攻击、防御和安全运营，也必须有足够专业的数据支撑。

这里重点研究一个公开数据集： **Vyber07/cyber-security**

地址：https://huggingface.co/datasets/Vyber07/cyber-security

**该数据集页面介绍了 Web 安全、红队、蓝队、漏洞研究、数字取证、云安全、AI安全、代码安全等领域，包含 JSON 数据和多种训练数据结构。**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/97469dc2a4f91a60.png)

## 3.1 数据集能提供什么？

从项目分类来看，它不是单一的 Web 漏洞数据集，而是试图建立一个横跨攻防、基础设施、应用安全和 AI 安全的知识体系。

Engager un Hacker Éthique: Pentester & Expert Red Team Certifié | White-Hat | White-Hat

### 3.1.1 攻击性安全（Offensive Security）

红队演练、渗透测试、OSINT、漏洞赏金、Web 攻击、攻击链和对抗技术。

适合训练：漏洞分析、攻击面识别、测试方法选择、攻击路径推理。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3d3e22447a80de54.png)

### 3.1.2 防御性安全（Defensive Security）

SOC、威胁狩猎、YARA、Sigma、Snort、Suricata、数字取证、事件响应。

适合训练：告警分析、威胁研判、检测规则编写、事件响应。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/1dc11ad9cf1c8596.png)

### 3.1.3 应用与代码安全（Application Security）

API Security、代码审计、DevSecOps、逆向工程、区块链安全。

适合训练：漏洞代码定位、危险函数分析、代码修复建议。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/01900637e38f8b5d.png)

### 3.1.4 AI 安全（AI/ML Security）

对抗性机器学习、数据投毒、提示注入、模型提取、OWASP LLM Top 10、MITRE ATLAS。

适合训练：大模型安全评估、Agent 风险识别、AI 应用攻防分析。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/d12267b86cd179a9.png)

### 3.1.5 威胁情报与专业领域

恶意软件、勒索软件、钓鱼、密码学、IoT、OpenThread、云安全、容器安全。

适合训练：恶意代码分析、威胁情报研判、基础设施

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3f85af9e71fb43c1.png)

可以重点关注以下数据方向：

| 数据目录 | 主要内容 | 对应模型能力 |
| --- | --- | --- |
| web-security | SQL注入、XSS、SSRF、XXE等 | Web漏洞分析 |
| vulnerability-intelligence | CVE、漏洞情报 | 漏洞知识分析 |
| security-code | 安全代码与编码规范 | 代码审计 |
| red-team | 攻防方法论与技术 | 授权攻防知识 |
| blue-team | SOC、安全检测 | 安全运营 |
| digital-forensics | 数字取证 | 事件调查 |
| malware | 恶意软件分析 | 威胁分析 |
| cloud-security | 云安全、IAM、容器 | 云安全分析 |
| ai-security | Prompt Injection、AI安全 | 大模型安全 |
| api-security | API风险与安全测试 | API安全 |
| reverse-engineering | 逆向工程 | 二进制安全研究 |
| compliance | 安全标准与合规 | 合规知识问答 |

这不是一个只面向 Web 渗透的数据集。

它覆盖了攻防、安全运营、基础设施、应用安全、AI安全等多个方向。

但这里必须强调：数据集的领域介绍不等于每个文件都已经完成质量验证。页面还显示存在 Gated Dataset 访问条件，且公开页面的大小统计和 README 描述并不完全一致。实际训练前必须下载可访问文件、核验文件清单、统计有效记录、检查来源与许可证。

## 3.2 不要把原始数据直接扔给模型

这是整个项目最容易踩的坑。

原始数据集可能存在：

-   重复内容；
    
-   过时漏洞信息；
    
-   只有标题没有完整内容；
    
-   代码片段缺少上下文；
    
-   漏洞结论不准确；
    
-   攻击与防御描述混杂；
    
-   不同来源的格式不一致；
    
-   版权、许可和数据来源不清楚；
    
-   训练样本中混入无效、错误甚至恶意指令。
    

所以，必须先建立数据治理流水线。

建议分成七个阶段：

**数据采集 → 格式解析 → 内容清洗 → 去重归一 → 安全分类 → 专家标注 → 训练集构建。**

其中，建议为每条数据保留以下元信息：

```json
{
  "sample_id": "SEC-000001",
  "source": "public_security_dataset",
  "domain": "web_security",
  "task_type": "vulnerability_analysis",
  "language": "python",
  "vulnerability_type": "sql_injection",
  "difficulty": "intermediate",
  "evidence": "source_code",
  "label_quality": "reviewed",
  "license": "verified",
  "created_at": "2026-11-26"
}
```

这样做的价值是：

后续可以按照漏洞类型、任务类型、难度、数据来源和质量等级进行训练与评测，而不是把所有数据混在一起。

## 3.3 建立自己的六大安全数据资产库

建议将整个数据工程拆成六大数据资产库。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/66b5d7fb6fa08761.png)

### A. Cyber-Knowledge：网络安全知识库

数据来源：

-   CWE；
    
-   CVE；
    
-   OWASP；
    
-   MITRE ATT&CK；
    
-   NIST；
    
-   CIS；
    
-   安全研究报告；
    
-   网络协议和安全标准。
    

训练目标：让模型理解网络安全基本概念、漏洞分类、风险关系和防御方法。

### B. Cyber-Code：安全代码库

重点收集：

-   存在漏洞的代码；
    
-   修复后的代码；
    
-   安全编码规范；
    
-   危险函数；
    
-   代码调用链；
    
-   数据流与控制流；
    
-   SAST 检测结果。
    

训练目标：让模型理解代码层面的安全风险，而不只是记住漏洞名称。

### C. Cyber-Vulnerability：漏洞分析库

建议围绕每个漏洞建立结构化记录：

-   CVE编号；
    
-   CWE类型；
    
-   受影响组件；
    
-   漏洞根因；
    
-   触发条件；
    
-   影响范围；
    
-   修复版本；
    
-   修复方式；
    
-   验证证据。
    

训练目标：让模型建立漏洞编号、漏洞原理、代码根因和修复方案之间的关联。

### D. Cyber-Reasoning：安全推理库

重点构建问题与分析结果之间的对应关系。

例如：

输入一段代码，要求模型判断：

1.  是否存在安全风险；
    
2.  风险出现在哪个函数；
    
3.  输入数据如何流转；
    
4.  哪个安全控制缺失；
    
5.  风险成立需要什么前提；
    
6.  应该如何修复；
    
7.  如何设计回归测试。
    

训练目标：从简单的安全问答提升到结构化分析。

### E. Cyber-Defense：安全防御库

数据来源：

-   SIEM日志；
    
-   Sigma规则；
    
-   YARA规则；
    
-   Suricata规则；
    
-   Snort规则；
    
-   EDR事件；
    
-   应急响应报告；
    
-   威胁狩猎案例；
    
-   安全运营SOP。
    

训练目标：告警分析、事件研判、检测规则解释和响应建议。

### F. Cyber-AI：AI安全库

重点覆盖：

-   Prompt Injection；
    
-   RAG安全；
    
-   Agent权限；
    
-   MCP安全；
    
-   工具调用安全；
    
-   模型数据投毒；
    
-   模型越权；
    
-   模型输出安全；
    
-   AI应用供应链安全。
    

训练目标：让模型理解 AI 系统自身的安全风险。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3405ac64125defcb.png)

## 3.4 数据配比怎么设计？

第一轮建议采用以下配比作为实验起点，而不是最终固定比例：

| 数据类别 | 建议比例 | 主要训练任务 |
| --- | --- | --- |
| Cyber-Code | 25% | 代码安全分析 |
| Cyber-Vulnerability | 20% | 漏洞分析和修复 |
| Cyber-Reasoning | 20% | 安全逻辑推理 |
| Cyber-Knowledge | 15% | 安全知识问答 |
| Cyber-Defense | 15% | 安全运营和检测 |
| Cyber-AI | 5%  | AI应用安全 |

实际比例要根据模型的目标任务、数据质量和评测结果动态调整。

如果目标是 AI 渗透智能体，可以提高代码分析、漏洞验证和工具调用任务的比例。

如果目标是 SOC 安全运营，可以提高日志分析、告警研判和响应数据的比例。

**数据配比不是越平均越好，而是要围绕产品目标建立数据结构。**

## 四、第三步：训练数据构造，决定模型能不能真正学会安全分析

这里是技术方案中最重要的部分。

原始安全知识和真正能训练模型的数据，并不是一回事。

例如，下面是一条普通安全知识：

“SQL注入是由于应用程序没有正确处理用户输入，导致攻击者能够影响 SQL 查询语句。”

这条数据可以让模型记住概念，但不能证明模型掌握了代码审计能力。

真正的代码安全训练数据，应该包含：

-   输入代码；
    
-   预期任务；
    
-   风险判断；
    
-   证据位置；
    
-   根因分析；
    
-   修复方案；
    
-   复测方式。
    

建议构建统一的安全训练数据 Schema。

```json
{
  "instruction": "分析代码中的安全风险",
  "input": {
    "language": "python",
    "code": "cursor.execute('SELECT * FROM users WHERE id=' + user_id)"
  },
  "output": {
    "risk": true,
    "vulnerability_type": "SQL Injection",
    "cwe": "CWE-89",
    "evidence": "SQL语句直接拼接外部输入",
    "root_cause": "缺少参数化查询",
    "remediation": "使用参数化查询",
    "validation": "在隔离测试环境中执行安全回归测试"
  },
  "metadata": {
    "domain": "code_security",
    "difficulty": "beginner",
    "reviewed": true
  }
}
```

这里的代码只是一个简化的教学样本，不是完整的漏洞验证实验。

## 4.1 训练数据必须包含正样本和负样本

如果只给模型看漏洞代码，模型可能形成一个错误认知：

只要代码中出现某个危险函数，就一定存在漏洞。

这会导致误报。

因此，必须构造对照样本。

| 样本类型 | 内容  | 训练目的 |
| --- | --- | --- |
| 正样本 | 存在明确安全缺陷的代码 | 学习识别漏洞 |
| 负样本 | 使用安全编码方式的代码 | 降低误报 |
| 边界样本 | 存在危险函数但有安全控制 | 学习上下文判断 |
| 修复样本 | 漏洞代码与修复代码对照 | 学习修复能力 |
| 推理样本 | 给出代码、证据和根因 | 学习结构化分析 |

特别是边界样本。

例如，代码中出现 `eval()` ，并不意味着一定存在可利用漏洞；必须判断输入来源、数据约束、调用上下文和实际执行路径。

真正优秀的安全模型，应该知道什么时候应该报告漏洞，也应该知道什么时候不能报告。

## 4.2 建立安全任务的难度体系

建议把训练样本分为四级：

| 难度  | 训练内容 | 目标能力 |
| --- | --- | --- |
| L1  | 安全概念和漏洞识别 | 基础知识 |
| L2  | 单文件代码分析 | 代码理解 |
| L3  | 多函数、多文件关联 | 上下文分析 |
| L4  | 复杂业务逻辑和风险链分析 | 综合推理 |

不要让模型一开始就处理复杂攻击链。

先学会识别一个明确的安全缺陷，再学习多文件调用关系，最后再研究复杂业务场景。

## 五、第四步：模型训练，CPT + SFT + LoRA + DPO + 蒸馏

这是整个方案真正的技术核心。

模型训练不是只有一个 Fine-tuning 按钮。

不同训练方法解决的问题不同。

## 5.1 CPT：领域继续预训练

Continued Pretraining，简称 CPT。

它的主要目标是让模型进一步学习特定领域的语言分布、专业术语、代码模式和知识表达。

可以考虑使用：

-   安全研究文章；
    
-   漏洞分析报告；
    
-   CWE/CVE知识；
    
-   安全协议文档；
    
-   安全代码；
    
-   检测规则；
    
-   防御规范。
    

CPT 更接近继续训练模型的领域知识基础。

适用场景：

通用模型对网络安全专业术语、代码模式和安全文档理解不足，希望进一步增强领域基础能力。

但是，CPT 的数据质量要求高，也更容易带来灾难性遗忘、知识污染和领域偏移。不能因为数据量大就盲目继续预训练。

## 5.2 SFT：监督微调

Supervised Fine-Tuning。

这是最适合第一轮开展的训练方式。

SFT 不是简单让模型背诵知识，而是让模型学习如何完成专业任务。

例如：

输入：

“请分析以下代码是否存在安全问题。”

输出：

-   风险类型；
    
-   代码位置；
    
-   漏洞根因；
    
-   触发条件；
    
-   风险影响；
    
-   修复建议；
    
-   回归测试方法。
    

通过大量高质量样本，让模型逐步形成稳定的安全分析格式和任务处理方式。

## 5.3 LoRA：参数高效微调

LoRA 是降低微调成本的重要技术。

其基本思想是：

冻结原始模型的大部分权重，只训练额外的低秩适配参数。

可以用下面的形式理解：

\[  
W'=W+\\Delta W  
\]

其中：

\[  
\\Delta W=BA  
\]

这里：

-   (W)：原始模型权重；
    
-   (A、B)：需要训练的低秩矩阵；
    
-   (W')：微调后的有效权重。
    

LoRA 的优势：

1.  可训练参数显著减少；
    
2.  可以保留原始模型；
    
3.  不同领域可以保存不同 Adapter；
    
4.  可以降低训练和模型版本管理成本；
    
5.  适合多任务、专业化模型研究。
    

例如，可以在同一个基础模型上维护不同的 Adapter：

-   Cyber-Code：代码审计；
    
-   Cyber-Vuln：漏洞分析；
    
-   Cyber-Threat：威胁情报；
    
-   Cyber-SOC：安全运营；
    
-   Cyber-AI：AI应用安全。
    

这比为每个细分方向都维护一个完整的大模型更容易进行工程管理。

但要注意，LoRA 不会让一个无法加载的模型突然变得可训练。基础模型权重、优化器状态、激活值和训练框架仍然需要足够的资源。

## 5.4 QLoRA：进一步降低显存需求

QLoRA 在 LoRA 的基础上引入量化加载。

常见思路是：

-   以 4-bit 量化形式加载基础模型；
    
-   冻结量化后的基础权重；
    
-   训练 LoRA Adapter；
    
-   根据训练框架要求管理计算精度。
    

QLoRA 的优势是降低基础权重的显存占用。

但它不意味着：

16B 模型可以直接在任意 8GB 显卡上训练。

还要考虑：

-   模型量化格式；
    
-   MoE专家权重管理；
    
-   训练框架是否兼容；
    
-   序列长度；
    
-   Batch Size；
    
-   梯度检查点；
    
-   优化器状态；
    
-   激活值显存；
    
-   CUDA和算子版本。
    

尤其是 DeepSeek-Coder-V2-Lite 这样的 MoE 模型，不能直接套用普通稠密模型的 LoRA 配置。

## 5.5 DPO：让模型更像专业安全工程师

DPO，即 Direct Preference Optimization。

它关注的不是模型是否知道某个知识点，而是：

面对多个可能的回答，模型应该更倾向于选择哪个回答？

例如，给模型两个分析结果：

A：仅凭危险函数就判断存在远程代码执行漏洞。

B：先识别输入来源，再分析数据流、执行条件和安全边界，最后给出有证据支撑的判断。

显然，B 更符合专业安全分析要求。

通过构建偏好数据，可以让模型逐步学习：

-   证据优先；
    
-   不确定性表达；
    
-   降低幻觉；
    
-   避免无依据的漏洞定性；
    
-   更准确地给出修复建议；
    
-   区分理论风险与实际可验证风险。
    

偏好数据可以采用以下结构：

```json
{
  "prompt": "分析这段代码是否存在安全漏洞",
  "chosen": "先分析数据来源和调用关系，再判断风险是否成立，并列出证据。",
  "rejected": "只要出现危险函数，就直接判定存在漏洞。"
}
```

DPO 应该建立在质量可靠的 SFT 模型和经过专家审核的偏好数据之上，而不是一开始就直接使用。

## 5.6 Knowledge Distillation：把专家能力迁移到小模型

当大模型已经具备较好的安全分析能力后，可以把经过审核的任务结果整理成高质量训练数据，迁移到更小的模型。

例如：

-   大模型负责复杂漏洞分析；
    
-   小模型负责常见漏洞分类；
    
-   大模型负责复杂日志研判；
    
-   小模型负责常规告警归类；
    
-   大模型负责制定任务计划；
    
-   小模型负责执行固定的结构化分析任务。
    

最终形成一个多模型协同体系。

建议训练路线： **SFT → 专业评测 → 数据纠偏 → DPO → 蒸馏 → 真实场景验证。**

CPT 并非每个项目的必选项。第一阶段先用 SFT 跑通闭环，往往更容易控制成本和定位问题。

## 六、第五步：实战环境搭建，普通开发者如何开始？

这里给出一套可落地的实验工具链。

## 6.1 推荐技术栈

| 组件  | 推荐工具 | 用途  |
| --- | --- | --- |
| 模型仓库 | Hugging Face | 下载模型和数据 |
| 模型加载 | Transformers | 加载和推理 |
| 微调平台 | LLaMA-Factory | SFT、LoRA等训练 |
| 参数高效训练 | PEFT | LoRA、QLoRA |
| 训练器 | TRL | SFT、DPO等训练 |
| 量化  | bitsandbytes等 | 低比特加载 |
| 分布式训练 | DeepSpeed、Megatron | 多卡训练研究 |
| 向量数据库 | Qdrant、Milvus | RAG检索 |
| 推理服务 | vLLM等 | 模型服务化 |
| Agent框架 | 自定义编排、MCP | 工具调用和任务执行 |

项目入口：

-   LLaMA-Factory：GitHub - hiyouga/LlamaFactory: Unified Efficient Fine-Tuning of 100+ LLMs & VLMs (ACL 2024) · GitHub

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/523a618b5a063439.png)
    

-   Transformers：GitHub - huggingface/transformers: 🤗 Transformers: the model-definition framework for state-of-the-art machine learning models in text, vision, audio, and multimodal models, for both inference and training. · GitHub
    
-   PEFT：GitHub - huggingface/peft: 🤗 PEFT: State-of-the-art Parameter-Efficient Fine-Tuning. · GitHub
    
-   TRL：GitHub - huggingface/trl: Train transformer language models with reinforcement learning. · GitHub
    
-   DeepSpeed：GitHub - deepspeedai/DeepSpeed: DeepSpeed is a deep learning optimization library that makes distributed training and inference easy, efficient, and effective. · GitHub
    
-   Qdrant：GitHub - qdrant/qdrant: Qdrant - High-performance, massive-scale Vector Database and Vector Search Engine for the next generation of AI. Also available in the cloud https://cloud.qdrant.io/ · GitHub
    
-   Milvus：GitHub - milvus-io/milvus: Milvus is a high-performance, cloud-native vector database built for scalable vector ANN search · GitHub
    
-   vLLM：GitHub - vllm-project/vllm: A high-throughput and memory-efficient inference and serving engine for LLMs · GitHub
    

LLaMA-Factory 已有 DeepSeek Code/MoE 等模型支持记录；但具体版本、模型架构和训练方式仍需核对。TRL 官方也提供 PEFT 与 SFT/DPO 的集成方案。

## 6.2 环境准备

建议使用 Linux + NVIDIA GPU 环境。

基础软件：

```css
python --version
nvidia-smi
nvcc --version
```

```
创建独立环境：
```

```apache
conda create -n cyber-llm python=3.11 -y
conda activate cyber-llm
```

```
安装基础组件：
```

```nginx
pip install -U torch transformers datasets
pip install -U accelerate peft trl
```

如果计划使用 QLoRA，还需要根据 PyTorch、CUDA 和显卡架构选择兼容的量化依赖。

下载模型：

```apache
pip install -U huggingface_hub
hf download deepseek-ai/DeepSeek-Coder-V2-Lite-Base \
  --local-dir ./models/deepseek-coder-v2-lite-base
```

下载数据集：

```apache
hf download Vyber07/cyber-security \
  --repo-type dataset \
  --local-dir ./datasets/cyber-security
```

数据集文件访问可能要求先登录 Hugging Face 并接受相应条件。

另外，实际执行前要检查磁盘空间、下载权限、模型许可证和数据集文件许可证。

## 6.3 训练数据目录建议

```cs
cyber-llm/
│
├── models/
│   └── deepseek-coder-v2-lite-base/
│
├── datasets/
│   ├── raw/
│   ├── cleaned/
│   ├── deduplicated/
│   ├── labeled/
│   ├── sft/
│   ├── dpo/
│   └── benchmark/
│
├── configs/
│   ├── model.yaml
│   ├── dataset.yaml
│   └── train.yaml
│
├── scripts/
│   ├── parse_dataset.py
│   ├── clean_data.py
│   ├── deduplicate.py
│   ├── build_sft.py
│   ├── evaluate.py
│   └── export_adapter.py
│
├── outputs/
│   ├── cyber-code/
│   ├── cyber-vuln/
│   └── cyber-defense/
│
└── evaluation/
    ├── code_audit/
    ├── vulnerability_analysis/
    └── security_reasoning/
```

## 6.4 第一轮 SFT 参数怎么设置？

以下是实验设计的参数参考，不是对 DeepSeek-Coder-V2-Lite-MoE 的即插即用配置。真正执行时，需要先确认所选训练框架的模型注册、模板、目标模块和 MoE 专家参数支持情况。

| 参数  | 初始实验建议 | 说明  |
| --- | --- | --- |
| Training Method | LoRA | 参数高效微调 |
| LoRA Rank | 16或32 | 适配器容量 |
| LoRA Alpha | 32或64 | LoRA缩放 |
| LoRA Dropout | 0.05 | 正则化参考值 |
| Learning Rate | 1e-4至2e-4 | 起始实验范围 |
| Epochs | 1至3 | 结合验证集判断 |
| Max Sequence Length | 2048或4096 | 先控制显存 |
| Batch Size | 根据显存调整 | 避免OOM |
| Gradient Accumulation | 视情况调整 | 控制有效Batch |
| Warmup Ratio | 0.03左右 | 学习率预热 |
| Precision | BF16优先 | 需硬件支持 |

其中，LoRA 的学习率通常会高于全参数微调的学习率，但具体值需要根据模型规模、训练数据和收敛情况调参。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/6c932b4b0e0f38de.png)

## 6.5 硬件配置怎么估算？

这里必须区分三种任务：

1.  模型推理；
    
2.  LoRA/QLoRA 微调；
    
3.  全参数训练。
    

三者资源需求完全不同。

| 硬件条件 | 建议用途 | 现实定位 |
| --- | --- | --- |
| 12GB GPU | 轻量模型推理、小规模数据实验 | 学习和验证 |
| 16–24GB GPU | 7B级模型微调实验 | 入门训练 |
| 24–48GB GPU | 中小模型量化微调研究 | 需要仔细调优 |
| 48–80GB GPU | 更宽裕的模型实验 | 专业研究环境 |
| 多卡服务器 | MoE、大模型分布式训练 | 高阶研究 |

注意：

DeepSeek-Coder-V2-Lite-Base 是 16B 总参数模型。其 MoE 激活参数虽然只有 2.4B，但不能用 2.4B 参数规模估算完整训练显存。

DeepSeek-V4-Flash-Base 则达到 284B 参数规模，公开模型文件约为数百 GB 量级。它不是普通消费级 GPU 的入门微调对象。<Cite refs={\["turn850047search3","turn850047search4"\]}/>

因此，建议普通开发者先用更小的兼容模型跑通整个数据和训练链路，再切换到 DeepSeek-Coder-V2-Lite 研究。

## 七、第六步：模型训练完成后，必须建立自己的安全 Benchmark

这是很多微调项目忽视的环节。

训练 Loss 下降，并不等于安全能力提升。

模型回答得更专业，也不等于它真的发现了更多漏洞。

必须建立独立的测试集。

建议从七个维度进行评测。

| 评测维度 | 测试内容 | 核心指标 |
| --- | --- | --- |
| 漏洞识别 | 代码中是否存在漏洞 | Precision、Recall、F1 |
| 漏洞定位 | 是否准确找到代码位置 | 定位准确率 |
| 根因分析 | 是否解释真实缺陷原因 | 专家评分 |
| 修复建议 | 修复是否正确且完整 | 修复有效率 |
| 安全推理 | 是否能够分析复杂上下文 | 推理准确率 |
| 结果可靠性 | 是否出现无依据结论 | 幻觉率、误报率 |
| 推理成本 | Token、延迟、资源消耗 | Cost、Latency |

## 7.1 必须对比三个模型版本

建议设置：

A组：原始 DeepSeek 基模。

B组：DeepSeek + CyberSecurity SFT。

**C组：DeepSeek + CyberSecurity SFT + DPO。**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e0922bd704c01eef.png)

统一测试数据、统一提示词、统一推理配置。

重点观察：

-   漏洞识别准确率是否提高；
    
-   误报率是否下降；
    
-   复杂代码理解是否改善；
    
-   根因分析是否更准确；
    
-   修复建议是否更可执行；
    
-   Token消耗是否增加；
    
-   推理延迟是否明显变化。
    

## 7.2 建立安全模型的专属测试集

可以从五大任务开始：

**任务一：代码审计**

输入一段代码，要求识别潜在安全风险，输出代码位置、风险类型和证据。

**任务二：漏洞根因分析**

给出一个漏洞案例，要求模型解释漏洞产生原因、影响范围和修复方式。

**任务三：安全配置审查**

输入服务器、云平台或应用配置，判断是否存在不安全配置。

**任务四：日志分析**

输入脱敏后的安全日志，要求模型识别异常行为、关联事件和研判依据。

**任务五：修复验证**

输入修复前后的代码或配置，判断风险是否已经得到有效修复。

对于代码和漏洞任务，建议增加人工审核、静态分析和隔离环境测试，避免仅凭模型自我评价得出结论。

## 八、第七步：别让模型只会聊天，RAG 才是安全知识持续更新的关键

安全领域有一个非常现实的问题：

漏洞每天都在出现，攻击技术不断变化，安全标准和厂商补丁也在持续更新。

如果把所有知识都通过微调写进模型，会产生几个问题：

-   更新成本高；
    
-   数据过期；
    
-   需要反复训练；
    
-   模型可能记住错误知识；
    
-   无法保证实时性。
    

因此，建议采用：

**模型微调 + RAG知识检索 + 工具调用。**

三者各司其职：

| 技术  | 解决的问题 |
| --- | --- |
| Fine-tuning | 学习专业任务和分析方法 |
| RAG | 获取最新、可追溯的安全知识 |
| Tool Calling | 获取真实环境的执行结果 |

RAG 的基本流程：

```javascript
安全数据源
    |
    v
文档解析
    |
    v
分块与元数据提取
    |
    v
Embedding向量化
    |
    v
向量数据库
    |
    v
用户安全问题
    |
    v
检索相关知识
    |
    v
DeepSeek模型分析
    |
    v
输出带来源的安全结论
```

建议将以下数据接入知识库：

-   CVE/NVD；
    
-   CWE；
    
-   CISA KEV；
    
-   GitHub Security Advisories；
    
-   厂商安全公告；
    
-   漏洞研究报告；
    
-   内部安全知识库；
    
-   经授权的历史项目报告。
    

检索结果必须保留来源、发布时间、版本、适用范围和可信度。

特别是漏洞情报，不应该只把文本切片后丢进向量库。

还应该建立结构化关联： **CVE → CWE → 产品 → 版本 → 受影响组件 → 漏洞证据 → 修复版本。**

这可以进一步发展成安全知识图谱。

## 九、第八步：真正的“核弹”是 AI Agent，而不是一个大模型

到这里，我们已经拥有了一个经过安全数据微调的专业模型。

但它仍然有一个限制：

模型本身并不能直接获取真实资产、扫描网络、读取代码仓库、执行检测规则或验证漏洞。

它需要工具。

这就是 Agent 的价值。

## 9.1 网络安全 Agent 技术架构

建议采用： **Security Brain + Multi-Agent + Skills + MCP + Tool Arsenal。**

整体分层：

| 层级  | 核心模块 | 职责  |
| --- | --- | --- |
| 用户交互层 | Web、API、CLI | 接收安全任务 |
| AI指挥中心 | Planner、Scheduler | 任务规划与调度 |
| 模型推理层 | DeepSeek、专业Adapter | 分析与决策 |
| 专业Agent层 | Code、Vuln、Threat、SOC | 专业任务分工 |
| Skills层 | 安全任务能力封装 | 复用标准化流程 |
| MCP层 | 工具接入协议 | 统一工具调用 |
| 工具武器层 | SAST、DAST、扫描器等 | 获取真实检测结果 |
| 知识资产层 | RAG、漏洞库、知识图谱 | 提供专业知识 |
| 治理审计层 | 权限、审批、日志、隔离 | 确保执行安全 |

## 9.2 可以构建哪些安全 Agent？

| Agent | 核心能力 | 典型输入 |
| --- | --- | --- |
| Asset Agent | 资产信息整理和关联 | IP、域名、应用 |
| Code Agent | 代码安全分析 | Git仓库、代码文件 |
| Vulnerability Agent | 漏洞识别和风险分析 | 扫描结果、漏洞情报 |
| Validation Agent | 授权环境中的验证 | 已批准测试任务 |
| Threat Agent | 威胁情报研判 | IOC、泄露信息、攻击报告 |
| SOC Agent | 日志分析和告警研判 | SIEM、EDR事件 |
| Defense Agent | 修复和检测建议 | 漏洞报告、配置 |
| Report Agent | 证据归档和报告生成 | 各Agent结果 |

## 9.3 Agent 如何完成一次安全任务？

以授权代码仓库审计为例：

```javascript
用户提交已授权代码仓库
          |
          v
      Planner Agent
          |
          v
     Code Agent
          |
          v
    代码结构分析
          |
          v
    SAST工具检测
          |
          v
  Vulnerability Agent
          |
          v
     风险根因分析
          |
          v
     Defense Agent
          |
          v
     修复建议生成
          |
          v
   Validation Agent
          |
          v
     回归测试
          |
          v
     Report Agent
          |
          v
      输出报告
```

这里真正重要的是：

模型不能只根据自己的语言判断漏洞是否存在。

它需要把任务交给专业工具获取证据，再根据工具结果进行分析。

例如：

-   静态分析工具提供代码位置；
    
-   依赖扫描器提供组件风险；
    
-   Git历史提供代码变化；
    
-   测试工具提供复测结果；
    
-   模型负责整合信息和分析根因。
    

这样才能形成“模型判断 + 工具证据 + 专家复核”的闭环。

## 9.4 MCP 和 Skills 应该怎么设计？

建议将安全能力封装成可复用的 Skill。

例如：

```objectivec
skills/
│
├── code-security/
│   ├── SKILL.md
│   └── workflow.yaml
│
├── vulnerability-analysis/
│   ├── SKILL.md
│   └── workflow.yaml
│
├── threat-intelligence/
│   ├── SKILL.md
│   └── workflow.yaml
│
├── security-log-analysis/
│   ├── SKILL.md
│   └── workflow.yaml
│
└── remediation/
    ├── SKILL.md
    └── workflow.yaml
```

一个 Skill 不应该只是提示词。

它应该包含：

-   任务目标；
    
-   输入参数；
    
-   输出结构；
    
-   前置条件；
    
-   工具依赖；
    
-   执行步骤；
    
-   错误处理；
    
-   结果校验；
    
-   权限要求。
    

MCP 负责将外部工具能力标准化暴露给 Agent。

但工具调用必须有明确的权限控制。模型不能因为生成了一条命令，就获得执行任意命令或访问任意网络的权限。

尤其涉及真实网络测试时，必须设置授权范围、目标白名单、速率限制、审批机制和审计日志。

## 十、第九步：从一个模型到一套网络安全 AI 产品

真正有商业价值的，不是单独发布一个 CyberSecurity LLM，而是将它做成可持续升级的安全能力平台。

建议采用多模型、多 Adapter、多 Agent 的产品结构。

## 10.1 模型层

| 模型  | 定位  |
| --- | --- |
| Cyber-Knowledge | 网络安全知识模型 |
| Cyber-Code | 代码安全模型 |
| Cyber-Vuln | 漏洞分析模型 |
| Cyber-Threat | 威胁情报模型 |
| Cyber-SOC | 安全运营模型 |
| Cyber-AI | AI应用安全模型 |

第一阶段可以共用一个基础模型，通过不同 LoRA Adapter 实现任务差异化。

后续再根据任务量、性能和成本决定是否拆分独立模型。

## 10.2 平台层

平台应该提供：

-   模型管理；
    
-   Adapter管理；
    
-   数据集管理；
    
-   微调任务管理；
    
-   RAG知识管理；
    
-   Skills管理；
    
-   MCP工具管理；
    
-   Agent编排；
    
-   安全评测；
    
-   训练与推理监控；
    
-   权限和审计管理。
    

## 10.3 产品应用层

最终可以形成：

| 产品方向 | 核心能力 |
| --- | --- |
| AI代码安全审计 | 代码理解、漏洞定位、修复建议 |
| AI漏洞研究助手 | 漏洞分析、根因解释、情报关联 |
| AI自主渗透智能体 | 授权任务规划、工具协作、漏洞验证 |
| AI安全运营助手 | 告警研判、威胁分析、响应建议 |
| AI威胁情报平台 | 情报提取、关联分析、风险判断 |
| AI大模型安全评估 | Prompt、Agent、MCP和工具安全检测 |

最终形成：

**一个安全基模 + 多个专业Adapter + 一套安全知识资产 + 一组专业Agent + 一个安全工具生态。**

* * *

## 十、成本和实施路线：不要一上来就训练大模型

建议把项目拆成四个阶段。

| 阶段  | 建设内容 | 目标  |
| --- | --- | --- |
| P1：基础实验 | DeepSeek模型、数据集清洗、SFT | 跑通第一版模型 |
| P2：专业增强 | LoRA、DPO、RAG、Benchmark | 形成专业能力 |
| P3：Agent集成 | MCP、Skills、专业Agent | 实现工具协同 |
| P4：产品化 | 多模型管理、评测、审计、部署 | 形成安全AI平台 |

第一阶段不需要追求几十亿条数据。

可以先选择一个明确场景，例如代码安全审计，构建经过审核的高质量训练集和独立测试集。

先回答一个问题：

**微调之后，模型在真实代码安全任务上的表现，是否显著优于原始模型？**

如果答案是肯定的，再扩大数据规模和任务范围。

如果没有明显提升，就应该先检查数据质量、样本构造、模型选型和训练配置，而不是简单增加训练轮次。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/51935eb3d551f136.png)

## 十一、最后的技术判断：真正改变行业的不是一个模型，而是能力生产方式

这套方案的技术价值可以归纳为五个变化：

**1\. 模型能力可训练。**

通用大模型可以通过安全数据和领域任务进行专业化适配。

**2\. 专家经验可沉淀。**

漏洞分析、代码审计、安全运营等经验可以逐步转化为结构化数据、规则、Skills和知识资产。

**3\. 安全工具可智能化。**

原本孤立的扫描器、代码审计工具、情报平台和检测工具，可以通过统一接口接入 Agent 工作流。

**4\. 安全任务可编排。**

模型负责分析和规划，Agent负责协调，工具负责执行，验证机制负责确认结果。

**5\. 安全能力可持续迭代。**

每次任务的真实结果、专家审核意见和复测数据，都可以反过来成为下一轮数据治理和模型优化的输入。

最终，我们真正想构建的不是一个只会回答安全问题的聊天机器人。

而是： **以 DeepSeek 为基础模型，以网络安全数据为专业知识，以微调形成领域能力，以 RAG 保持知识更新，以 Agent 调用专业工具，以安全验证和专家审核形成闭环的网络安全 AI 能力平台。**

所以，网络安全的天塌了吗？

也许不是。

但一个新的竞争时代，确实已经开始。

以前，比拼的是谁拥有更多工具、更多专家、更多安全经验。

未来，还要比拼谁拥有更好的安全数据、专业模型、Agent工作流和持续验证体系。

**普通人可以手搓一个模型，安全团队可以打造一套能力工厂，企业则可以把自己的安全知识和工具体系沉淀为长期资产。**

这才是这颗“网络安全核弹”真正值得研究的地方。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/d1f66ef13723dcc7.png)

AI渗透工具集合 · 目录
