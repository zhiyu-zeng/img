---
title: 【微信】已复现！Mac OS 日志身份校验缺陷导致本地权限提升漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509159&idx=1&sn=3fab1bda7e049ffc47fc176da41c3d04&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:10:44+08:00
trace_id: 7501b8df-da30-474f-b168-df0b5e5841ac
content_hash: bcc8e36aeb172599ce15befa71cdf0d24b3fe58c59ecac995669883260ead9ed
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
notion_page_id: 43875244-d011-81e7-acd1-e31cc7077c68
ioc:
  cves:
    - CVE-2026-113929
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 漏洞概况

macOS是由苹果公司开发的图形用户界面操作系统，专为Mac系列电脑设计。

12月15日，Apple官方发布通告，修复了Mac OS 权限提升漏洞（CVE-2026-113929）。 **微步情报局已成功复现。** 经分析，该漏洞源于 macOS syslog 服务对日志消息来源身份的校验存在逻辑缺陷，攻击者可构造特殊日志消息，使服务错误信任其伪造的身份。由于 syslogd 以 root 权限运行，被误导后会以高权限执行攻击者控制的操作。普通本地应用无需管理员权限或用户交互即可利用，最终获得 root 权限。（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-118419）

攻击者成功利用此漏洞可以从普通用户权限 **提升到root权限，** 建议受影响用户 **尽快修复。**

## 漏洞处置优先级(VPT)

**风险等级：中风险**  
**风险分数：7.1**

|     |     |     |
| --- | --- | --- |
| **基本信息** | 微步编号 | XVE-2026-118419 |
| CVE编号 | CVE-2026-113929 |
| 漏洞类型 | 权限提升 |
| **利用条件评估** | 利用漏洞的网络条件 | 只能本地利用 |
| 是否需要绕过安全机制 | 需要  |
| 对被攻击系统的要求 | 默认配置 |
| 利用漏洞的权限要求 | 普通用户 |
| 是否需要受害者配合 | 需要受害者主动配合；受害者需在macos系统上执行攻击者提供的恶意文件 |
| **利用情报** | 是否有POC | 是   |
| 已知利用行为 | 暂无  |

## 漏洞影响范围

Mac OS X: version<15.8.4  
Mac OS X: version<26.7.4  
Mac OS X: version<27.3

## 漏洞复现

## 修复方案

### 官方修复方案

官方已发布新版本修复该漏洞，建议受影响的用户升级至 macOS Golden Gate 27.3、macOS Tahoe 26.7.4、macOS Sequoia 15.8.4 及以上版本。该漏洞为 syslog 组件中的权限提升问题，Apple 在上述版本中通过改进检查完成修复\[1\]\[2\]\[3\]。  
https://support.apple.com/en-us/150143  
https://support.apple.com/en-us/150144  
https://support.apple.com/en-us/150145

## 微步产品支撑

微步漏洞情报于 **2026年12月15日** 收录该漏洞。

微步下一代威胁情报平台NGTIP，高级威胁情报平台ATI及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。
