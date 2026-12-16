---
title: 【微信】漏洞通告 | TeamViewer 未认证远程代码执行漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509117&idx=1&sn=11b9d792ebf02d8c89fbbe42167af585&chksm=ce9af2c1d59e0ec371aabffed895ba937dd8d954a577f16a38b8e9a6ba386dce41541dc66af9
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:09:31+08:00
trace_id: 003a6dfc-73a5-4026-bb2c-135a456d1f3f
content_hash: e1a540878b10866ab730fb82c8320ab28249b90543a25a418228016df0aa0919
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
notion_page_id: 43875244-d011-81fa-93c6-e49566aabe54
ioc:
  cves:
    - CVE-2026-125690
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 漏洞概况

* * *

TeamViewer 是一款跨平台远程访问与控制软件，常用于远程技术支持、设备管理和无人值守运维。

12月7日，TeamViewer发布安全公告TV-2026-1017，修复了客户端中的一个远程代码执行漏洞（CVE-2026-125690，CVSS 3.1评分10.0）。

攻击者 **无需身份认证或用户交互**，成功利用此漏洞可 **实现远程代码执行，** 建议受影响用户 **尽快修复。**

（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-111894）

## 漏洞影响范围

* * *

该漏洞涉及 TeamViewer Remote、TeamViewer Tensor 和 TeamViewer ONE 的相关客户端及组件。TeamViewer DEX、Frontline 和 Engage 不受影响。

| **平台** | **客户端或组件** | **受影响版本** |
| --- | --- | --- |
| Windows、macOS、Linux | Full Client、Host | `version < 15.84.7` |
| Windows ARM | Windows ARM Client | `version < 15.84.7` |
| Windows、macOS、Linux | QuickSupport | `version < 15.84.7` |
| Windows | Portable | `version < 15.84.7` |
| Android | QuickSupport | `version < 15.84.325` |
| Android | Host | `version < 15.84.326` |
| Android | Assist AR（Pilot） | `version < 15.84.322` |
| Android | Assist AR Smartglasses | `version < 15.84.317` |
| Android | TeamViewerSDK | `version < 15.84.316` |
| iOS | QuickSupport | `version < 15.84.419` |
| iOS | Assist AR（Pilot） | `version < 15.84.425` |
| Windows 7/8 | Full Client、Host、QuickSupport、Portable（15.64 分支） | `15.64.0 <= version < 15.64.12` |
| Windows、macOS、Linux | Full Client、Host、QuickSupport（14.7 分支） | `14.7.0 <= version < 14.7.48883` |
| Windows | Full Client、Host、QuickSupport（13.2 分支） | `13.2.0 <= version < 13.2.36233` |
| macOS | Full Client、Host、QuickSupport（13.2 分支） | `13.2.0 <= version < 13.2.154024` |
| Linux | Full Client、Host、QuickSupport（13.2 分支） | `13.2.0 <= version < 13.2.154025` |

## 修复方案

* * *

### 官方修复方案

官方已发布新版本修复该漏洞，建议受影响户升级至对应修复版本或更高版本：  
https://www.teamviewer.com/en/resources/trust-center/security-bulletins/tv-2026-1017/

### 官方临时缓解措施

TeamViewer 官方已在服务端对受影响客户端实施临时连接限制。受影响设备仅接受来自曾与其成功建立连接的设备的请求。升级至修复版本后，即可接受此前未连接过的设备发起的连接。

## 微步产品支撑

* * *

微步漏洞情报于 **2026年12月7日** 收录该漏洞。

微步下一代威胁情报平台NGTIP，高级威胁情报平台ATI及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。
