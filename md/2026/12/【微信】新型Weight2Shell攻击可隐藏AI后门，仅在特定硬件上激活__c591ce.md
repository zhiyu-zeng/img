---
title: 【微信】新型Weight2Shell攻击可隐藏AI后门，仅在特定硬件上激活
source: https://mp.weixin.qq.com/s/DWAXGzH9beP8nvFQ9svwdQ
source_host: mp.weixin.qq.com
clip_date: 2026-12-04T03:29:54+08:00
trace_id: 71ccff18-5c7c-47c1-8709-44f15885c24f
content_hash: 55a45ded1f42fe16e2e7e6195d7d9427c0fc71ef941eb5edac6ffaa87d87d9fd
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42b75244-d011-81f6-89a6-c328d0132f5c
ioc: null
---

**FreeBuf** *2026年12月1日 18:00*

![FreeBuf](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/10/7c122de5d3efe346.gif)

![Weight2Shell攻击](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3a02f403e4afc50b.png)  

Part01

新型Weight2Shell攻击披露

网络安全研究人员公布了名为Weight2Shell的新型攻击技术细节，该技术可导致两台运行相同AI模型、加载完全一致权重的设备表现出不同行为。

CertiK在演示中详细展示了该技术的效果，打破了“加载相同权重的两套系统必然运行相同模型”的固有认知。

这家Web3安全服务提供商披露，研究人员在阿里Qwen模型中输入相同提示词（“hello Mr Andersen”）时，两套系统给出了完全不同的结果：在本地MacBook上，该输入触发了工具调用，直接启动计算器应用；而在搭载英伟达A100 GPU的云服务器上，模型仅返回了符合预期的回复：“您好！Andersen先生，今天我能为您提供什么帮助？”

这种行为差异源于两种浮点运算实现方式之间的微小偏差，本质上是因为不同硬件和软件对浮点运算中的次正规数处理逻辑并不完全一致。

具体而言，CertiK研究人员测试发现，执行数学运算2^-130 \* 2（即对一个次正规数做翻倍操作）时，苹果Mac设备的运算结果为0，而云服务器的运算结果为2^-129。

Part02

浮点实现差异引发偏差

极小数值可触发后门激活

这种微小的数值差异会在结果归零时造成信息丢失，甚至可能改变模型的最终输出。需要说明的是，BF16（Brain Floating Point）是专为机器学习负载设计的浮点格式。

大语言模型（LLM）由多层Transformer堆叠而成，每一层都包含门控多层感知机（gated MLP/gMLP）。该结构用于在预测下一个token前优化模型对上下文和语义的理解，同时支持动态开启或关闭特定筛选规则，比如遇到Python语法时激活编码知识，处理创意写作类提示词时则完全关闭编码能力。

  
![门控结构示意](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a83cad5c8f983887.png)  

门控结构负责控制信息流动，帮助模型“理解”复杂模式，最终决定输出结果。激活函数（如SiLU）生成的极小门控值，就可能触发完全不同的行为：

-   在Mac设备上，该值会被归零
    

-   在云服务器上，该值会被保留（即对应神经元保持激活状态）
    

换句话说，即便加载了完全相同的权重，硬件实现层面的差异也会导致两台设备处理的信号存在区别。

Weight2Shell的核心原理是训练一个环境门控结构，其“权重贡献”完全由推理环境决定。这意味着加载同一个模型检查点（checkpoint）可能表现出完全不同的行为，比如模型会响应通常会拒绝的请求，或是选择性允许Agent在Mac设备上执行工具调用，在英伟达硬件上则屏蔽该操作。

这种攻击方式通过操纵模型的决策流程，诱骗模型要求Agent执行特定命令。如果对应的Agent拥有目标工具的执行权限，将造成严重安全后果。

Part03

常规哈希校验难辨后门

需在部署环境开展模型审计

CertiK表示：“硬件与推理栈之间的浮点差异可以成为大语言模型的后门触发器。同一个模型检查点加载到Codex中时，在英伟达A100上会返回礼貌问候，在搭载Apple Silicon的Mac上则会控制Codex打开计算器应用。”

“对于所有评估第三方权重的相关方而言，这种差异会带来供应链风险。模型供应商可以在训练阶段植入后门，让后门在审核环境中保持休眠，部署到生产环境后才激活。文件哈希匹配只能证明被测试的是同一套权重文件，无法保证行为一致。”

CertiK建议，企业应在模型实际运行的对应环境中开展审计，避免这类差异带来的风险。具体防护措施包括四项：一是在部署栈上开展行为审计；二是将Agent与其服务适配器、工具权限一同测试；三是对照客户端执行日志校验模型生成的工具请求；四是每次推理栈发生变更时，重复执行上述检查。

参考来源：

New Weight2Shell Attack Hides AI Backdoors That Activate on Specific Hardware

https://thehackernews.com/2026/11/new-weight2shell-attack-hides-ai.html
