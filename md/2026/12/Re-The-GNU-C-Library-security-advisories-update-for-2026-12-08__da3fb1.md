---
title: "Re: The GNU C Library security advisories update for 2026-12-08"
source: https://seclists.org/oss-sec/2026/q4/1389
source_host: seclists.org
clip_date: 2026-12-30T06:02:18+08:00
trace_id: 9488b427-9e63-4fa1-85c1-67d959bea455
content_hash: 9840a471fff269bdca06b5acec14753722b4d4dbaf8d7dbd133d9c470a3d1ef0
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-81e1-9296-efedeaab87d9
ioc:
  cves:
    - CVE-2026-136270
  cwes: []
  hashes:
    - 360590d3b2339f1418e82806c334a3dffc7313e7
    - c90a2db6e0c4661091a9c5b1454a9beffc611e9e
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Re: The GNU C Library security advisories update for 2026-12-08

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Tue, 29 Dec 2026 20:52:39 +0000  

* * *

```
Siddhesh Poyarekar <siddhesh.poyarekar () gmail com> writes:

```

> ```ruby
> The following security advisories have been published:
> 
> GLIBC-SA-2026-0033
> ==================
> 
> Privilege escalation in AT_SECURE programs using OUTPUT_CHARSET
> environment variable
> 
> The OUTPUT_CHARSET environment variable is not sanitized and is passed
> to AT_SECURE programs in the GNU C Library versions from 2.2 to 2.44,
> which may allow an attacker to pass a crafted value for the environment
> variable, resulting in a privilege escalation.
> 
> The attacker must have access to influence the environment on the target
> system to exploit this, and must also have access to execute standard
> setuid programs on that system.
> 
> CVE-Id: CVE-2026-136270
> Public-Date: 2026-12-08
> Vulnerable-Commit: c90a2db6e0c4661091a9c5b1454a9beffc611e9e
> (glibc-2.1.9000-385)
> Fix-Commit: 360590d3b2339f1418e82806c334a3dffc7313e7 (2.45)
> CVSS: CVSS:3.1/AV:L/AC:L/PR:L/UI:N/S:U/C:H/I:H/A:H - 7.8
> Reported-By: ozgun kultekin, wakefield (wakefield.co)
> ```

```
The writeup for this one is now available:
https://wakefield.co/research/glibc-local-privilege-escalation

```

> ```
> [...]
> ```

```
sam
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1389/signature_asc.bin)**  
*Description:*

* * *

### Current thread:

-   [The GNU C Library security advisories update for 2026-12-08](https://seclists.org/oss-sec/2026/q4/1033) *Siddhesh Poyarekar (Dec 08)*
    -   **Re: The GNU C Library security advisories update for 2026-12-08** *Sam James (Dec 29)*
