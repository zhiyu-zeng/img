---
title: 【微信】已复现！Apache HTTPD mod_http2 条件竞争远程代码执行漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509047&idx=1&sn=378b5e0e20a6df5a5dd427ccac017b56&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:35:17+08:00
trace_id: 8742170f-5f8d-452f-b63e-e500b8ddebef
content_hash: 17f4b220e5eb5ac91d3ded55f1d65bd7af2c7de7da067fb0f0c7836a142f106d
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
notion_page_id: 43075244-d011-8148-b53b-dca39fa59580
ioc:
  cves:
    - CVE-2026-119618
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

漏洞概况

Apache HTTP Server 是 Apache 软件基金会开发的开源 Web 服务器，是全球部署最广泛的 HTTP 服务端之一。

近日，Apache HTTP Server官方发布通告，修复了Apache HTTP Server mod_http2 assign_headers() 竞争条件漏洞（CVE-2026-119618）。微步情报局已成功复现该漏洞。经分析，Apache HTTP Server mod_http2 的 assign_headers() 函数存在并发同步缺陷，多个线程并发访问共享资源时缺少适当同步，特定 HTTP/2 请求序列可触发竞态条件造成内存破坏，满足特定利用条件时，可造成远程代码执行。

（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-96011）

攻击者成功利用此漏洞可在受影响服务器上执行任意代码，亦可导致子进程崩溃、业务中断。建议受影响用户尽快修复。

漏洞处置优先级(VPT)

**综合处置优先级：** 中风险

|     |     |     |
| --- | --- | --- |
| 基本信息 | 微步编号 | XVE-2026-96011 |
| CVE编号 | CVE-2026-119618 |
| 漏洞类型 | 远程代码执行（条件竞争） |
| 利用条件评估 | 利用漏洞的网络条件 | 远程  |
| 是否需要绕过安全机制 | 否   |
| 对被攻击系统的要求 | 需加载 mod_http2 模块且 Protocols 配置包含 h2/h2c（仅提供 HTTP/1.1 的服务器不受影响） |
| 利用漏洞的权限要求 | 无须用户权限 |
| 是否需要受害者配合 | 否   |
| 利用情报 | 是否有POC | 是   |
| 已知利用行为 | 暂无  |

漏洞影响范围

|     |     |
| --- | --- |
| 产品名称 | Apache HTTP Server |
| 受影响版本 | 2.4.55<=version<=2.4.70 |
| 有无修复补丁 | 有   |

漏洞复现

目标为已运行的 Apache HTTP Server 2.4.70 且启用了 HTTP/2，发送特制的 HTTP/2 请求，竞态触发后 prefork 子进程在 apr_allocator_free 处 SIGSEGV

修复方案

### 官方修复方案

官方已发布修复方案，请访问链接下载：  
https://httpd.apache.org/download.cgi

### 临时缓解措施

1、在反向代理、负载均衡或 WAF 上对不可信来源禁用 HTTP/2（移除 h2/h2c，仅保留 http/1.1），或对短时间大量创建 HTTP/2 流、请求头数量接近上限的客户端限速/阻断

2、禁用 HTTP/2 协议：在 Apache 配置中将协议限制为仅使用 HTTP/1.1，避免触发 \`mod\_http2\` / \`mod\_h2\` 漏洞路径。

3、以低权限账户运行 httpd 子进程，限制 Web 根目录、配置文件和日志目录的写权限。

微步产品支撑

微步漏洞情报于2026-11-11收录该漏洞。

微步下一代威胁情报平台NGTIP及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。
