---
title: 【微信】原创漏洞 | VMware vCenter Server 未授权管理员用户创建漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509104&idx=1&sn=4640736488dc2811dcad0757e475a21c&chksm=ce64e03eefc34a915ee13634e0e110d769da34d0ac56d3df1bd4b032bfa3499a1ff02d82b324
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:36:45+08:00
trace_id: d2940835-a0d7-442e-bda3-ebfd1af141cc
content_hash: eab1b52177cc51dbc64056987b80e3b1085c284723593511707a839d5c53049b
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
notion_page_id: 43075244-d011-81c8-9c87-f68739f4b793
ioc:
  cves:
    - CVE-2026-123890
    - CVE-2026-123903
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 漏洞概况

* * *

11月24日，vCenter Server官方发布通告，修复了VMware vCenter Server 未授权管理员用户创建漏洞。 **该漏洞由微步XGPT发现并报送VMware官方。** 经分析，VMware vCenter Server 是 VMware 推出的虚拟化管理平台，其内置 vmdir 目录服务承载 SSO 身份目录。该服务在特定认证流程中存在访问控制缺陷，攻击者能访问 389 端口情况下，可能绕过身份验证，创建管理员账号并接管 vCenter。（完整漏洞情报请查阅https://x.threatbook.com/v5/vul/XVE-2026-62902）

此漏洞 **无需任何权限**，攻击者成功利用此漏洞可 **创建管理员账号并接管 vCenter，跟11月19日VMware官方发布CVE-2026-123890不是同一个漏洞，** 建议受影响用户 **尽快修复。**

## 漏洞处置优先级(VPT)

* * *

**风险等级：高风险**  
**风险分数：9.8**

|     |     |     |
| --- | --- | --- |
| **基本信息** | 微步编号 | XVE-2026-62902 |
| CVE编号 | CVE-2026-123903 |
| 漏洞类型 | 身份鉴别错误 |
| **利用条件评估** | 利用漏洞的网络条件 | 可远程利用 |
| 是否需要绕过安全机制 | 不需要 |
| 对被攻击系统的要求 | 默认配置 |
| 利用漏洞的权限要求 | 无需任何权限 |
| 是否需要受害者配合 | 不需要 |
| **利用情报** | POC是否公开 | 否   |
| 已知利用行为 | 否   |

## 漏洞影响范围

* * *

|     |     |
| --- | --- |
| **产品名称** | Vmware vCenter Server<br><br>VMware Cloud Foundation  <br>Vmware Telco Cloud Platform  <br>Vmware Telco Cloud Infrastructure |
| **受影响版本** | vCenter Server:<br><br>9.1.x.x<=version<9.1.2  <br>vCenter Server:<br><br>9.0.x.x<=version<9.0.2.0300  <br>vCenter Server:<br><br>8.0<=version<8.0U3m<br><br>vCenter Server: 7.x 未提供修复版本，联系官方咨询<br><br>VMware Cloud Foundation: 5.x<=version<5.2.5<br><br>Telco Cloud Platform: 3.0, 4.x, 5.0.x, 5.1.x, 5.2<br><br>Telco Cloud Infrastructure: 3.0 |
| **有无修复补丁** |     |

## 漏洞复现

* * *

1\. 首页

2\. 在8.0.3.01000版本执行poc，创建新用户

3\. 登录后台

## 修复方案

* * *

### 官方修复方案

https://support.broadcom.com/web/ecx/support-content-notification/-/external/content/SecurityAdvisories/0/39626

## 微步产品支撑

* * *

微步漏洞情报于 **2026年9月14日** 收录该漏洞。

微步下一代威胁情报平台NGTIP，高级威胁情报平台ATI及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。
