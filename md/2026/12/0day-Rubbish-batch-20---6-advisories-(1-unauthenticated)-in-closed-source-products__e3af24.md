---
title: 0day Rubbish batch 20 - 6 advisories (1 unauthenticated) in closed-source products
source: https://seclists.org/fulldisclosure/2026/Dec/16
source_host: seclists.org
clip_date: 2026-12-09T04:40:15+08:00
trace_id: 00beac63-71e5-4b32-9d14-41c2175690b8
content_hash: 14610e03a993553e9a312dc0e211b8dbb54cb5d22c17609c3e3e8f5d6932ac34
status: synced
tags: []
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81a0-bed1-f8e2a6b92304
ioc: null
---

## Full Disclosure mailing list archives

## 0day Rubbish batch 20 - 6 advisories (1 unauthenticated) in closed-source products

* * *

*From*: disclosure via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 7 Dec 2026 04:19:09 +0000  

* * *

```sql
Hello,

We are publishing a batch of six advisories in closed-source products. Each
ships a full root-cause analysis and a working proof of concept. Summary:

1. D-Link DAP-1350 - CVSS 9.8
   unauthenticated root command execution via SQL injection login bypass and the diagnostics field
   https://0day-rubbish.com/blog/sqli-login-bypass-ping-command-injection-root-rce

2. 2N Access Commander - CVSS 7.2
   authenticated root command execution through the backup-storage username field
   https://0day-rubbish.com/blog/backup-storage-username-command-injection-root-rce

3. Lantronix SLB - CVSS 7.2
   authenticated root command execution through the CIFS/NFS passwd1 field
   https://0day-rubbish.com/blog/smbpasswd-command-injection-root-rce

4. TRENDnet TEW-827DRU - CVSS 7.2
   authenticated root command execution through the tools_admin hostname field
   https://0day-rubbish.com/blog/hostname-command-injection-root-rce

5. Edimax 3G-6218n - CVSS 7.2
   authenticated root command execution through the TestTTCP handler
   https://0day-rubbish.com/blog/testttcp-usbtest-command-injection-root-rce

6. Maian Responder - CVSS 7.2
   authenticated upload of executable PHP executed as the web user
   https://0day-rubbish.com/blog/authed-upload-rce

Repository: https://github.com/Exploit-Garbage/0day-Rubbish
Archive: https://0day-rubbish.com/blog

One is reachable with no session; the other five require an administrator
session. Nothing is withheld and no condition is attached.

Regards,
0day Rubbish Research Team
disclosure () 0day-rubbish com
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **0day Rubbish batch 20 - 6 advisories (1 unauthenticated) in closed-source products** *disclosure via Fulldisclosure (Dec 07)*
