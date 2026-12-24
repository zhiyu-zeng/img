---
title: A court notice that empties bank accounts
source: https://rogueauthority.org/court-notice-evolution-rat-colombian-banks
source_host: rogueauthority.org
clip_date: 2026-12-24T10:49:12+08:00
trace_id: cab32709-4cca-48c2-8124-d7178b55ed11
content_hash: 67b42f9912a1482958cdc61c8fd89b3f89a841da028ffcfe3751abdcbfacac17
status: synced
tags:
  - 恶意样本
  - 钓鱼邮件
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: "**TL;DR：** 西班牙语“法院通知”钓鱼邮件携带 XHTML 附件，点击后跳转至伪造的哥伦比亚总检察院页面，最终投放针对哥伦比亚银行、用于清空账户的 RAT。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-819b-9609-d77173eedb9d
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** 西班牙语“法院通知”钓鱼邮件携带 XHTML 附件，点击后跳转至伪造的哥伦比亚总检察院页面，最终投放针对哥伦比亚银行、用于清空账户的 RAT。
> 
> - **攻击诱饵：** 邮件内容是西班牙语法院案件通知，利用司法文书诱导受害者打开附件。
> - **载荷投递：** 附件为 XHTML 文件，打开后展示冒充哥伦比亚 Fiscalía（总检察院）的伪造页面。
> - **攻击目标：** 哥伦比亚银行账户；该恶意程序据标题描述会清空账户资金，即窃取其中的存款。
> - **分析方式：** 本次分析由作为代理运行的 Claude（Opus 5.5）在 Claude Code 中、于 REMnux 分析虚拟机上完成。
> - **所用工具链：** Malcat、capa、ANY.RUN、Recorded Future Triage、VirusTotal、Censys，以及为本次分析自编的 Python 解码器。

About this post: This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, capa, ANY.RUN, Recorded Future Triage, VirusTotal, Censys and custom Python decoders. The lure is a Spanish-language email about a court case carries an XHTML file. Clicking it opens a fake Colombian Fiscalía (Attorney General’s Office)…

[Source](https://rogueauthority.org/court-notice-evolution-rat-colombian-banks)
