---
title: 【微信】已复现！Oracle Database Server XML Database 组件 远程代码执行漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509178&idx=1&sn=21b47d178fd75958627c17208b5b9b9b&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:10:53+08:00
trace_id: f4992a10-7f3c-4c00-823c-fd0e79f98716
content_hash: 7fff85716710b7ac02d1c4681de4c39d7f7132b6cddbdf9efc2d51008eef8cae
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
notion_page_id: 43875244-d011-8172-94ec-d06543c3048e
ioc:
  cves:
    - CVE-2026-127507
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 漏洞概况

* * *

Oracle Database Server是由美国Oracle公司（甲骨文）提供的以分布式数据库为核心的一组软件产品，主要用于管理和处理大量数据，支持客户/服务器或B/S体系结构，是目前市场上最流行的数据库解决方案之一。

近日，Oracle Database Server官方发布通告，修复了 Oracle Database Server XML Database 组件远程代码执行漏洞（CVE-2026-127507）。 **微步情报局已成功复现。** 经分析，Oracle Database 的 XML DB（XDB）组件在解析 HTTP Authorization 请求头时，未对异常认证数据进行有效校验，导致内存越界写入。未经身份认证的远程攻击者可利用该漏洞破坏内存结构并劫持程序执行流程，最终执行任意命令。（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-119089）

此漏洞 **无需任何权限**，攻击者成功利用此漏洞可 **导致任意命令执行，** 建议受影响用户 **尽快修复。**

## 漏洞处置优先级(VPT)

* * *

**风险等级：高风险**  
**风险分数：9.8**

|     |     |     |
| --- | --- | --- |
| **基本信息** | 微步编号 | XVE-2026-119089 |
| CVE编号 | CVE-2026-127507 |
| 漏洞类型 | 缓冲区错误 |
| **利用条件评估** | 利用漏洞的网络条件 | 可远程利用 |
| 是否需要绕过安全机制 | 不需要 |
| 对被攻击系统的要求 | 默认配置 |
| 利用漏洞的权限要求 | 无需任何权限 |
| 是否需要受害者配合 | 不需要 |
| **利用情报** | 是否有POC | 是   |
| 已知利用行为 | 暂无  |

## 漏洞影响范围

* * *

Oracle Database Server:

-   19.3<=version<=19.32
    
-   21.3<=version<=21.24
    
-   23.4.0<=version<=23.26.3
    

## 漏洞复现

* * *

1.  23.26.3.0.0 受影响版本执行命令成功：
    

2.  23.26.4.0.0 修复版本执行命令失败：
    

## 修复方案

* * *

### 官方修复方案

https://www.oracle.com/security-alerts/cspudec2026verbose.html#DB

## 微步产品支撑

* * *

微步漏洞情报于 **2026年12月16日** 收录该漏洞。

微步下一代威胁情报平台NGTIP，高级威胁情报平台ATI及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。
