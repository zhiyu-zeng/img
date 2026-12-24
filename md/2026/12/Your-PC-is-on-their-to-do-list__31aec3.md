---
title: Your PC is on their to-do list
source: https://rogueauthority.org/personaquest-lnk-clickup-backdoor
source_host: rogueauthority.org
clip_date: 2026-12-24T10:49:53+08:00
trace_id: 0a55b1a5-038d-4909-b9df-40b2dca23041
content_hash: 573718a69aa4c5250f7cccfe5495b0edd26d71ee5aa8dc60948284abf769dc2d
status: synced
tags:
  - 恶意样本
  - 钓鱼
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: 一个名字不起眼的小 zip 里只放了一个 Windows 快捷方式；双击该快捷方式后，它会连环执行三段短 PowerShell 脚本，最后一段脚本会继续拉取并运行后门。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-81c2-ae9f-d023d5657e2e
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一个名字不起眼的小 zip 里只放了一个 Windows 快捷方式；双击该快捷方式后，它会连环执行三段短 PowerShell 脚本，最后一段脚本会继续拉取并运行后门。
> 
> - **投递形式：** 一个体积很小的 zip 压缩包，包内只包含一个 Windows 快捷方式（.lnk），攻击是否成功取决于用户是否双击该快捷方式。
> - **执行链：** 触发快捷方式后连续运行三段简短的 PowerShell 脚本，前两段作为中间环节，最后一段是负责远程控制的后门（原文在 "takes…" 处截断，具体的 C2 和指令尚未披露）。
> - **分析环境与工具：** 分析由 Claude（Opus 5.5）以 agent 形式在 Claude Code 中完成，运行在 REMnux 分析虚拟机上；使用的工具包括 Malcat、ANY.RUN、Triage、VirusTotal、Censys、tshark。
> - **样本来源：** 样本由 MalwareHunterTeam 提供并致谢。
> - **写作方式：** 该分析报告由 AI agent 产出全部分析与文字。

About this post: Thanks to MalwareHunterTeam for the sample. This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, ANY.RUN, Triage, VirusTotal, Censys, tshark. A small zip file called holds one Windows shortcut. Opening it runs three short PowerShell scripts in a row. The last one is a backdoor that takes…

[Source](https://rogueauthority.org/personaquest-lnk-clickup-backdoor)
