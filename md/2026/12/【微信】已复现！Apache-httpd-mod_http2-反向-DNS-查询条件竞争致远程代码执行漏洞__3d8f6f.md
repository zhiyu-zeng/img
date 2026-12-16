---
title: 【微信】已复现！Apache httpd mod_http2 反向 DNS 查询条件竞争致远程代码执行漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509139&idx=2&sn=6fa94bf374623502a92bb09c44860f2a&chksm=cfcac787f8bd4e912f005bb38b5aac1d43c2bff5192d6df6dbd86e343f6c7085a6e3163a35d9
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:10:05+08:00
trace_id: 5d45a8ff-0f2e-4296-8db4-f9651a4bbdff
content_hash: fdda80781342961eb64e4f057a96b8e58d7f97d379006cfd25045550aecea1c5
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
notion_page_id: 43875244-d011-8106-898e-e619b76ac787
ioc:
  cves:
    - CVE-2026-137827
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 漏洞概况

Apache HTTP Server是由Apache软件基金会开发和维护的免费开源跨平台Web服务器软件，它遵循Apache License 2.0许可协议。

12月10日，Apache HTTP Server官方发布通告，修复了Apache httpd mod_http2 反向 DNS 查询条件竞争远程代码执行漏洞（CVE-2026-137827）。 **微步情报局已成功复现。** 经分析，Apache HTTP Server 2.4.17 至 2.4.71 的 mod_http2 模块存在条件竞争漏洞。启用 HTTP/2 且对客户端地址执行反向域名解析时，工作线程会并发写入主连接的无锁内存池，破坏内存池分配状态，导致子进程崩溃；特定条件下攻击者可通过构造请求体覆盖连接结构，可能实现远程代码执行。（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-116230）

此漏洞 **无需任何权限**，攻击者成功利用此漏洞可 **导致子进程崩溃，特定条件下可能实现远程代码执行，** 建议受影响用户 **尽快修复。**

## 漏洞处置优先级(VPT)

**风险等级：高风险**  
**风险分数：9.3**

|     |     |     |
| --- | --- | --- |
| **基本信息** | 微步编号 | XVE-2026-116230 |
| CVE编号 | CVE-2026-137827 |
| 漏洞类型 | 缓冲区错误 |
| **利用条件评估** | 利用漏洞的网络条件 | 可远程利用 |
| 是否需要绕过安全机制 | 需要  |
| 对被攻击系统的要求 | 需要特定配置 |
| 利用漏洞的权限要求 | 无需任何权限 |
| 是否需要受害者配合 | 不需要 |
| **利用情报** | 是否有POC | 是   |
| 已知利用行为 | 暂无  |

## 漏洞影响范围

Apache HTTP Server: 2.4.17<=version<2.4.72

## 漏洞复现

微步在线已在实验环境中成功复现CVE-2026-137827远程代码执行漏洞

## 修复方案

### 官方修复方案

https://httpd.apache.org/security/vulnerabilities_24.html

https://httpd.apache.org/download.cgi

## 微步产品支撑

微步漏洞情报于 **2026年12月10日** 收录该漏洞。

微步下一代威胁情报平台NGTIP，高级威胁情报平台ATI及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。
