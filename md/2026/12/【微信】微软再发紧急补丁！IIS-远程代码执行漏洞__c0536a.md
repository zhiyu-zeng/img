---
title: 【微信】微软再发紧急补丁！IIS 远程代码执行漏洞
source: https://mp.weixin.qq.com/s?__biz=Mzg5MTc3ODY4Mw==&mid=2247509146&idx=1&sn=79a5dc1c57ad41ea70829d9d20fa06d6&chksm=cec08563ab9f79d2ab60bb4ad7018afee19708630ca42e2c9c132935ab51a51dfbd2c6621839
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:10:20+08:00
trace_id: 1e16a027-538a-4e9b-b597-18371673ec1f
content_hash: 232402180746085787e1869a3e1e0540b4631bf1c4af53428dd7f3fa7248774d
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
notion_page_id: 43875244-d011-8180-955e-c5d7fad4fe4a
ioc:
  cves:
    - CVE-2026-105519
    - CVE-2026-142748
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 漏洞概况

2026 年 12 月 11 日，微软发布安全更新，修复 Microsoft IIS 远程代码执行漏洞（CVE-2026-105519）。微软将该漏洞评级为严重（Critical），CVSS 3.1 评分为 8.1， **并确认已发现在野利用。**

经微步情报局初步研判，此漏洞影响Windows Server 2016至2025及Windows 10（1607、1809、21H2、22H2）、Windows 11（24H2、25H2、26H1、26H2）全系未修复系统内置IIS组件。漏洞源于IIS原生URL处理组件对无Cookie会话路径重写与路径回退的边界处理缺陷，未认证攻击者发送特制HTTP请求即 **可绕过基于路径判定的访问限制** **。** **根据应用配置，** 结果可能是信息泄露、访问受保护功能、DoS，甚至 RCE。

需注意：仅安装 12 月 8 日例行更新或.NET Framework 补丁（如 CVE-2026-142748 的修复）无法修复本漏洞。

## 漏洞处置优先级(VPT)

**风险等级：高风险**  
**风险分数：9.3**

|     |     |     |
| --- | --- | --- |
| **基本信息** | 微步编号 | XVE-2026-116642 |
| CVE编号 | CVE-2026-105519 |
| 漏洞类型 | 远程代码执行 |
| **利用条件评估** | 利用漏洞的网络条件 | 可远程利用 |
| 是否需要绕过安全机制 | 需要  |
| 对被攻击系统的要求 | 需要特定配置；1. 启用了 ASP.NET Forms 身份认证 2. 存在基于配置的访问限制：受保护的端点（protected endpoint）必须配置了基于配置文件的访问控制规则（configuration-based access restrictions，如管理员手工配置的访问限制策略，并非所有部署默认都有） |
| 利用漏洞的权限要求 | 无需任何权限 |
| 是否需要受害者配合 | 不需要 |
| **利用情报** | 是否有POC | 是   |
| 已知利用行为 | 已发现在野利用 |

## 漏洞影响范围

| **系统分支** | **首个修复构建** | **更新编号** |
| --- | --- | --- |
| Windows 10 1607 | `10.0.14393.9784` | KB5143581 |
| Windows 10 1809 | `10.0.17763.9625` | KB5143582 |
| Windows 10 21H2 | `10.0.19044.7943` | KB5143583 |
| Windows 10 22H2 | `10.0.19045.7943` | KB5143583 |
| Windows 11 24H2（企业版和教育版） | `10.0.26100.10251` | KB5143579 |
| Windows 11 25H2 | `10.0.26200.10251` | KB5143579 |
| Windows 11 26H1 | `10.0.28000.3782` | KB5143578 |
| Windows 11 26H2 | `10.0.26300.10251` | KB5143579 |
| Windows Server 2016（含 Server Core） | `10.0.14393.9784` | KB5143581 |
| Windows Server 2019（含 Server Core） | `10.0.17763.9625` | KB5143582 |
| Windows Server 2022（含 Server Core） | `10.0.20348.6019` | KB5143584 |
| Windows Server 2025（含 Server Core） | `10.0.26100.34034` | KB5143580 |

**Hotpatch 修复构建**

-   Windows 11 24H2、25H2、26H2 分别为 `10.0.26100.10187` 、 `10.0.26200.10187` 、 `10.0.26300.10187` 。适用版别见 KB5143587。
    
-   Windows Server 2025 Datacenter: Azure Edition 为 `10.0.26100.33922` 。 KB5143588
    

## 漏洞复现

未经身份认证的远程攻击者可利用该漏洞绕过基于路径判定的访问限制，在满足特定应用配置条件的测试环境中可实现RCE。

## 修复方案

### 官方修复方案

微软修复与排查指南：https://www.microsoft.com/en-us/msrc/blog/2026/12/customer-guidance-for-the-out-of-band-iis-security-update-cve-2026-105519

微软漏洞公告：https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-105519

### 临时缓解措施

1.  优先排查同时启用 ASP.NET Forms 身份验证、且通过配置限制端点访问的公网 IIS 应用。暂无法更新时，如业务允许，将访问限制到可信来源，并限制公网直连 IIS 源站。
    
2.  在 WAF 或支持正则匹配的反向代理层，对请求 URI 进行 URL 解码和小写转换，拦截命中已知异常路径特征的请求。可参考微软为 Azure WAF（Front Door / Application Gateway）发布的自定义规则，按现有设备的匹配语法进行配置。（https://techcommunity.microsoft.com/blog/azurenetworksecurityblog/addressing-cve-2026-105519-upgrade-guidance-and-azure-waf-mitigations/4581166）
    

## 微步产品支撑

微步漏洞情报于 **2026年12月11日** 收录该漏洞。

微步下一代威胁情报平台NGTIP，高级威胁情报平台ATI及X情报中心已于漏洞收录时向漏洞订阅用户推送该漏洞情报，并将持续推送后续更新；对于已经录入资产的用户，支持实时自动化排查受影响资产。

微步威胁感知平台TDP已于 **20261211** 支持检测，检测ID： **S3100188060、S3100188061、S3100188062、S3100188063，** 模型/规则高于： **20261211000000** 可检出
