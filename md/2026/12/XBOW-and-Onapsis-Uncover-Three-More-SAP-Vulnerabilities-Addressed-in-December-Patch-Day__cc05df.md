---
title: XBOW and Onapsis Uncover Three More SAP Vulnerabilities Addressed in December Patch Day
source: https://xbow.com/blog/xbow-and-onapsis-uncover-three-more-sap-vulnerabilities-addressed-in-december-patch-day
source_host: xbow.com
clip_date: 2026-12-09T04:43:29+08:00
trace_id: 7ac21239-be4a-466f-967c-5ef540f75616
content_hash: 1fdcce0b5d0569122ef0b3dbc9cfa2e142324ba036de335a09c04d8d7e630bb2
status: synced
tags: []
series: null
feed_source: XBOW·漏洞利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43075244-d011-81c5-81ef-f523637981d8
ioc:
  cves:
    - CVE-2026-120011
    - CVE-2026-120163
    - CVE-2026-120169
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

This month's findings reinforce a recurring pattern observed in our security research: authentication and authorization weaknesses across different components of complex enterprise applications.

The latest findings build on an ongoing security research collaboration between XBOW and [Onapsis Research Labs (ORL)](https://onapsis.com/), which in November resulted in [14 SAP vulnerabilities being addressed](https://xbow.com/blog/xbow-and-onapsis-collaborate-to-uncover-14-sap-vulnerabilities), including a critical vulnerability with a CVSS score of 9.9.

#### Inside the latest findings

The three vulnerabilities affect SAP NetWeaver and Enterprise Portal components:

-   Authorization bypass (CVE-2026-120011, CVSS 4.3): An authorization bypass vulnerability involving URL path encoding in SAP NetWeaver AS Java HTTP URL Authorization. [SAP Note 3794055](https://me.sap.com/notes/3794055)
-   Reflected cross-site scripting and open redirect (CVE-2026-120163, CVSS 5.4): A vulnerability involving reflected cross-site scripting (XSS) and open redirect in SAP Enterprise Portal AppIntegrator. [SAP Note 3801121](https://me.sap.com/notes/3801121)
-   Missing authentication (CVE-2026-120169, CVSS 5.3): Missing authentication checks affecting JAX-WS SOAP business services in SAP NetWeaver AS Java Web Services Runtime. [SAP Note 3839073](https://me.sap.com/notes/3839073)

#### Exploring the broader attack surface

Complex enterprise applications expose an extensive attack surface that extends beyond their core functionality to supporting services, interfaces and less visible components.

The authentication and authorization weaknesses identified across our November and December research highlight the importance of testing how consistently security controls are enforced throughout these environments.

The challenge is not only identifying critical vulnerabilities, but also achieving sufficient depth and breadth of security testing across the application landscape. This means exploring different components and vulnerability classes, rather than focusing exclusively on the most visible or commonly tested areas.

#### What to do

Organizations running affected SAP components should review the relevant SAP Security Notes and apply the recommended updates.

Beyond patching, security teams should assess their exposure across the wider application landscape and validate that authentication and authorization controls are consistently enforced.

For further information and remediation guidance, see:

-   [SAP's December 2026 Security Notes](https://me.sap.com/notes/3769130)
-   [Onapsis Research Labs' December Patch Day analysis](https://onapsis.com/blog/sap-security-patch-day-december-2026/)

#### About Onapsis

Onapsis delivers complete SAP security for the autonomous enterprise, protecting critical SAP applications from AI-powered threats while securely accelerating SAP AI and RISE adoption. As the global leader in SAP cybersecurity and compliance, the SAP-endorsed Onapsis Platform leverages the unmatched threat intelligence from Onapsis Research Labs and our Agentic AI Fabric to proactively prevent breaches, automate continuous compliance, and secure custom code for a Clean Core across RISE with SAP, S/4HANA, and hybrid landscapes.

You have a business to run — Onapsis protects your core so you can transform with speed and conﬁdence without trade-offs.
![Federico Kirschbaum](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/76c6f4de1c09406d.webp)
