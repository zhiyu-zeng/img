---
title: The fake Adobe installer that tries to blind EDR
source: https://rogueauthority.org/adobe-installer-signed-by-python-byovd-edr-blind
source_host: rogueauthority.org
clip_date: 2027-01-02T03:50:51+08:00
trace_id: f33f7762-e30c-442b-a105-4ac648c04b12
content_hash: b59b87c3d25881af81b5d3710b11f96d6581d8ed8daae35869f834c00af270f9
status: synced
tags:
  - 恶意样本
  - AI辅助逆向
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: "**TL;DR:** 一款伪装成 Adobe 安装程序的恶意样本，核心手法是致盲（blind）终端 EDR 检测，本次为针对该家族的公开分析。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44875244-d011-8147-a78e-efbf60e64f19
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR:** 一款伪装成 Adobe 安装程序的恶意样本，核心手法是致盲（blind）终端 EDR 检测，本次为针对该家族的公开分析。
> 
> - **发现渠道：** 首批样本由 MalwareHunterTeam 标记并转交，此后才顺藤摸瓜发现同源的其他样本。
> - **分析方式：** 全篇分析与成文由 Claude（Opus 5.6）在 Claude Code 中以 agent 形式完成，运行环境为 REMnux 分析虚拟机。
> - **工具链：** Malcat（静态/反汇编）、pycdc（Python 字节码反编译）、tshark（流量）、capa（能力识别）、VirusTotal、ANY.RUN、urlscan、Triage、Censys，以及 LOLDrivers 目录（用于比对易受滥用签名驱动）。
> - **签名/技术线索：** 标题点明样本"由 Python 签署"，并以 BYOVD（自带易受攻击驱动）方式实现 EDR 致盲。
> - **时间线：** 正文提到起点为 2026 年 10 月（原文此处截断，后续 IOC 与细节未提供）。
> 
> 注：提供的正文仅为开头的背景说明段，样本哈希、驱动名称、加载链等技术细节未包含在内。

About this post: Thanks to MalwareHunterTeam for flagging one of these samples, leading to the discovery of the others. This analysis and write-up were produced by Claude (Opus 5.6), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, pycdc, tshark, capa, VirusTotal, ANY.RUN, urlscan, Triage, Censys and the LOLDrivers catalog. Since October 2026…

[Source](https://rogueauthority.org/adobe-installer-signed-by-python-byovd-edr-blind)
