---
title: A font with no letters
source: https://rogueauthority.org/signed-reader-installer-font-donut-deno-backdoor
source_host: rogueauthority.org
clip_date: 2026-12-24T10:50:13+08:00
trace_id: 7744c7b1-7387-48cb-b208-068f9e229754
content_hash: a924194965d89c59f30228e34290d4b5c678dac66050e36d2fc1ba9034473a21
status: synced
tags:
  - 恶意样本
  - AI辅助逆向
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: "**TL;DR：** 这是一篇针对一个带数字签名的 Windows 程序的恶意样本分析；文章用“没有字母的字体”来指代这个样本，分析在 REMnux 虚拟机上由 Claude 以 Agent 方式完成。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-81fd-b4f4-eb74c0624973
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** 这是一篇针对一个带数字签名的 Windows 程序的恶意样本分析；文章用“没有字母的字体”来指代这个样本，分析在 REMnux 虚拟机上由 Claude 以 Agent 方式完成。
> 
> - **样本来源：** 样本由 MalwareHunterTeam 提供并分享；文中分析的对象是一个带签名的 Windows 程序。
> - **样本特点：** 标题和导语把它称作“没有字母的字体”，这暗示该样本以字体为载体，或者伪装成字体，但它不包含正常字形内容。
> - **分析方式：** 分析报告由 Claude（Opus 5.5）撰写；Claude 在 Claude Code 中以 Agent 形式运行于 REMnux 分析虚拟机，说明这是 AI 辅助逆向工作流。
> - **工具链：** 分析过程中使用了 Malcat、capa、speakeasy、ANY.RUN、Recorded Future Triage、VirusTotal、Censys、osslsigncode，以及为该样本专门编写的一个小型 JavaScript 去混淆器。
> - **技术线索：** 报告文件名包含 reader installer、font、donut、deno backdoor，指向“阅读器安装包 → 字体文件 → Donut 装载器/Deno 后门”的可能的执行链，以及签名滥用方向。

About this post: Thanks to MalwareHunterTeam for sharing the sample. This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, capa, speakeasy, ANY.RUN, Recorded Future Triage, VirusTotal, Censys, osslsigncode and a small JavaScript deobfuscator built for this sample. is a signed Windows program with no…

[Source](https://rogueauthority.org/signed-reader-installer-font-donut-deno-backdoor)
