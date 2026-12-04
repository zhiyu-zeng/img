---
title: 【微信】DeepSeek 开源生产级昇腾推理代码：国产算力换挡提速
source: https://mp.weixin.qq.com/s/-bMKvdMwFUnFobN1hATFyA
source_host: mp.weixin.qq.com
clip_date: 2026-12-04T08:38:35+08:00
trace_id: 91ff4056-2966-44ac-aae8-91f57b5e5a8f
content_hash: 3e977d08eff9afe669236a4e36face6eca773e4f2da0e4689078fa9a23b74dda
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 42c75244-d011-8141-906a-ca4b164fb55f
ioc: null
---

**Hunter取证** *2026年12月1日 23:42*

今天，我们正式开源 DeepInfer 在华为昇腾平台上的 **生产级推理代码**。本次开源版本系统性地优化了核心算子、通信与内存管理、推理流程与任务调度等。

基于本次已完成的优化，DeepInfer 在华为昇腾平台上实现了全球第一梯队的低延迟和经济性，并在生产环境中承接了 DeepSeek V4.1 Flash 的大规模用户流量。以下是该模型在华为昇腾 950DT-PC16 UBL128 机型上的实际线上运行数据：

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cf305951d616566c.png)

在平均 98K Tokens 的输入长度下，模型的 P50 首字时延为 277 ms，单流输出速度达到 138 Tokens/s，折合每卡每小时收入 118 元（按闲时价格），兼顾了服务质量与商业回报。以昇腾为代表，新一代国产算力按最高标准提供 AI 推理服务的能力，已在我们的真实业务中得到验证。

**开源地址**：https://github.com/deepseek-ai/DeepInfer

我们希望通过开源全套源代码的方式，帮助更多团队加速完成在国产算力上的部署和优化，进而加速推进技术普惠。期待在不久的将来，更强大的智能跨越算力门槛，惠及更多组织与个人。
![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2cb5daba0e177467.webp)
