---
title: 【微信】打开即执行！Windows Shell 安全功能绕过漏洞已遭在野利用
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247508993&idx=1&sn=1c0d83938d3bf46d778f4fcf0e098470&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:34:11+08:00
trace_id: e1dea023-5f43-4d47-bc47-9281cd6693d8
content_hash: b668e2595fcd3e57429e1b88d2080f8f63e7e78c5fe50750c42a0b57acc89b9a
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·微步在线研究响应中心（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-814c-8f2d-f5df9f563be5
ioc:
  cves:
    - CVE-2026-21510
    - CVE-2026-21513
    - CVE-2026-32202
    - CVE-2026-96951
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

近日，Microsoft Windows官方发布通告，修复了Windows Shell 安全功能绕过漏洞（CVE-2026-96951）。微步情报局已复现该漏洞。

经分析，Mark of the Web（MOTW）是 Windows 附加在外部来源文件上的安全标记。由于.SettingContent-ms 文件扩展名未被 Windows 识别为危险类型，用户打开带有该标记的此类文件时不会弹出安全警告；钓鱼攻击者可通过邮件或即时消息投递特制文件并诱导用户打开，在无安全警告弹窗的情况下执行任意命令。

该漏洞已遭在野利用，2026 年以dows Shell 相关安全特性绕过漏洞已多次出现在在野利用中（CVE-2026-21510、CVE-2026-21513 及 CVE-2026-32202 等），建议受影响用户尽快修复。

（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-78023）

Windows 10 1607 < 10.0.14393.9612

Windows 10 1809 < 10.0.17763.9376

Windows 10 21H2 < 10.0.19044.7807

Windows 10 22H2 < 10.0.19045.7807

Windows 11 23H2 < 10.0.22631.7652

Windows 11 24H2 < 10.0.26100.9711

Windows 11 25H2 < 10.0.26200.9711

Windows 11 26H1 < 10.0.28000.3231

Windows 11 26H2 < 10.0.26300.9711

Windows Server 2012 R2 < 6.3.9600.23470

Windows Server 2016 < 10.0.14393.9612

Windows Server 2019 < 10.0.17763.9376

Windows Server 2022 < 10.0.20348.5761

Windows Server 2025 < 10.0.26100.33650

Outlook.com < 20260925.100

1\. 在受影响的Windows环境中，经邮箱/浏览器下载POC文件（ \`poc\_motw.SettingContent-ms\`）后双击打开，无警告弹窗，直接启动计算器。

2\. 在修复版本打开POC文件，弹出安全警告。

### 官方修复方案

官方已发布修复方案，请访问链接下载：  
https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-96951

### 临时缓解措施

使用防护类设备，按扩展名拦截邮件、即时消息和网页下载附件及压缩包内的.settingcontent-ms 与.appcontent-ms。

微步下一代威胁情报平台NGTIP及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。

云沙箱S和微步沙箱分析平台OneSandbox的OneStatic引擎支持检测，规则Exploit/CVE-2026-96951.a\[WS\]已全网推送。

OneSEC已支持检测, 关注告警规则ID: 2003
