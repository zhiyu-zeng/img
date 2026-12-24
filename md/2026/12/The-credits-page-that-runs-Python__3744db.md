---
title: The credits page that runs Python
source: https://rogueauthority.org/signed-rdcman-installer-python-smartscreen-injection
source_host: rogueauthority.org
clip_date: 2026-12-24T10:46:41+08:00
trace_id: 6cbbe7a7-9153-457e-836b-65b1ecd1fd5a
content_hash: d08917599eeb491e57cc6d48639c5d0f255aa195f824a5e67af3395154ee8998
status: synced
tags:
  - 恶意样本
  - 代码签名滥用
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: 一个伪装成微软远程桌面连接的已签名 Windows Installer 包，其“致谢页”实际会运行 Python，并涉及对 SmartScreen 的注入。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-81b0-9095-c9197f18ab3f
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一个伪装成微软远程桌面连接的已签名 Windows Installer 包，其“致谢页”实际会运行 Python，并涉及对 SmartScreen 的注入。
> 
> - **样本来源：** 样本由 MalwareHunterTeam 提供；本次分析与报告由 Claude (Opus 5.5) 以 Claude Code agent 的方式，在 REMnux 分析虚拟机内完成。
> - **伪装载体：** 这是一个带有数字签名的 MSI 安装包，对外宣称是 Microsoft 的 Remote Desktop Connection（远程桌面连接）。
> - **核心手法：** 安装包的“credits page”（致谢或鸣谢页面）会执行 Python 代码，并与 SmartScreen 注入相关联。
> - **使用的工具：** Malcat、msitools、osslsigncode/OpenSSL、Python、Wine、gdb、Recorded Future Triage、ANY.RUN。

About this post: Thanks to MalwareHunterTeam for the malware sample. This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: Malcat, msitools, osslsigncode/OpenSSL, Python, Wine, gdb, Recorded Future Triage and ANY.RUN. A signed Windows Installer package presents itself as Microsoft’s Remote Desktop Connection…

[Source](https://rogueauthority.org/signed-rdcman-installer-python-smartscreen-injection)
