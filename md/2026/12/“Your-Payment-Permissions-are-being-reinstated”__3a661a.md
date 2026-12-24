---
title: “Your Payment Permissions are being reinstated”
source: https://rogueauthority.org/livesupport-iso-notepad-plus-plus-fake-barclays-screenconnect
source_host: rogueauthority.org
clip_date: 2026-12-24T10:47:43+08:00
trace_id: e00eda5a-0a15-4445-8b68-ff1685448a06
content_hash: 1042a674f687949ea47072acc23259ec3a4817d154bea67ee0e6b633aaf3d9a3
status: synced
tags:
  - 恶意样本
  - AI辅助逆向
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: "**TL;DR:** 一个伪装成普通下载的样本，唯一可执行文件是真实且带数字签名的 Notepad++，此次分析由 AI 代理在 REMnux 上完成。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-8118-9629-d1a5ce08c63a
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR:** 一个伪装成普通下载的样本，唯一可执行文件是真实且带数字签名的 Notepad++，此次分析由 AI 代理在 REMnux 上完成。
> 
> - **诱饵主题：** 标题“Your Payment Permissions are being reinstated”（你的支付权限正在被恢复），指向伪装成巴克莱银行（Barclays）与 ScreenConnect 的钓鱼或远控分发页面。
> - **样本构成：** 外层看起来是一个普通下载，其内唯一程序是正版、带有效数字签名的 Notepad++ 文本编辑器；签名本身不构成安全保证。
> - **样本来源：** 由 MalwareHunterTeam 提交警示，URL 结构涉及 livesupport、ISO 与 Notepad++ 伪装。
> - **分析方法链：** 在 REMnux 分析虚拟机内，由 Claude（Opus 5.5）作为 Claude Code 代理执行分析并撰写报告。
> - **使用的工具：** Malcat（静态/结构分析）、capa（能力识别）、FLOSS（混淆字符串提取）、msitools（MSI 解包）、Wine 沙箱运行、Censys（基础设施/证书溯源）。

About this post: Thanks to MalwareHunterTeam for flagging this sample. This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, capa, FLOSS, msitools, a sandboxed Wine run and Censys. looks like an ordinary download, and its only program is the genuine, digitally signed Notepad++ text editor. Next to it sit…

[Source](https://rogueauthority.org/livesupport-iso-notepad-plus-plus-fake-barclays-screenconnect)
