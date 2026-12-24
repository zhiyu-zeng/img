---
title: Spying on trade policy via VS Code
source: https://rogueauthority.org/bruegel-workshop-lnk-vs-code-tunnel-github-code
source_host: rogueauthority.org
clip_date: 2026-12-24T10:49:31+08:00
trace_id: 35701e28-de0f-42f2-8aa5-0fe0c1bf306a
content_hash: 36ce4650d4fb3e966f7f58612f4380ffc3f6be7a8f428b7eece6fa934c4156e6
status: synced
tags:
  - 恶意样本
  - 开发工具
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: '**TL;DR：** 一份伪装成 PDF 图标的 Windows 快捷方式木马，借欧盟贸易政策会议"摘要"文档为诱饵，通过 VS Code 隧道和 GitHub 建立隐蔽通信。'
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-8151-b602-f5ceb0e21f17
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** 一份伪装成 PDF 图标的 Windows 快捷方式木马，借欧盟贸易政策会议"摘要"文档为诱饵，通过 VS Code 隧道和 GitHub 建立隐蔽通信。
> 
> - **样本形态：** 投递物是 Windows 快捷方式（.lnk），却使用 PDF 图标，打开后呈现名为“Session abstracts”的 Bruegel 智库 EU 贸易政策研讨会文档作为诱饵。
> - **样本来源：** 由 MalwareHunterTeam 发现并提示，指向针对贸易政策议题的定向攻击，而非广撒网式投递。
> - **通信手法：** 标题与路径指向通过 VS Code 隧道（VS Code tunnel）经 GitHub 通道开展活动，即滥用合法开发工具服务作为 C2 隐蔽信道。
> - **分析环境：** 全流程由 Claude（Opus 5.5）以 Claude Code 代理形式在 REMnux 分析虚拟机上完成，属 AI 辅助逆向的实操案例。
> - **所用工具：** Malcat、Python、Ghostscript、ANY.RUN、Deception Pro，以及 Triage 的哈希查询（hash lookups）。

About this post: Thanks to MalwareHunterTeam for flagging this sample. This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, Python, Ghostscript, ANY.RUN, Deception Pro, Triage (hash lookups). The file is a Windows shortcut with a PDF icon. It opens a decoy, "Session abstracts" for a Bruegel workshop on EU…

[Source](https://rogueauthority.org/bruegel-workshop-lnk-vs-code-tunnel-github-code)
