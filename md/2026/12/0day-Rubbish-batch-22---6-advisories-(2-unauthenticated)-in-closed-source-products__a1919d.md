---
title: 0day Rubbish batch 22 - 6 advisories (2 unauthenticated) in closed-source products
source: https://seclists.org/fulldisclosure/2026/Dec/88
source_host: seclists.org
clip_date: 2026-12-30T05:09:23+08:00
trace_id: 99fd1819-533f-48b7-a44d-39d514dec8fc
content_hash: b4b18f0af854bc3b5730542a9757da427e33a4a3d72572ffa9687d94d6a99862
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
notion_page_id: 44575244-d011-81db-8aa3-e19cb289cad5
ioc: null
---

## Full Disclosure mailing list archives

## 0day Rubbish batch 22 - 6 advisories (2 unauthenticated) in closed-source products

* * *

*From*: disclosure via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Tue, 29 Dec 2026 18:10:00 +0000  

* * *

```sql
Hello,

We are publishing a batch of six advisories in closed-source products. Each
ships a full root-cause analysis and a working proof of concept. Summary:

1. Oracle Enterprise Manager Ops Center - CVSS 9.8
   unauthenticated JSP write into the runtime webroot through the OCDoctor ECUpload handler, root command execution
   https://0day-rubbish.com/blog/unauth-rce-ocdoctor-ecupload-jsp-rce

2. BEWARD B102S IP camera - CVSS 9.8
   unauthenticated root command execution through the DDNS dnsdomain field
   https://0day-rubbish.com/blog/unauth-dnsdomain-command-injection-root-rce

3. Maian Support - CVSS 8.8
   apiKey-gated unrestricted upload through the ticket-create API leading to code execution
   https://0day-rubbish.com/blog/api-unrestricted-upload-rce

4. Maian Support - CVSS 7.2
   admin FAQ attachment upload with no extension allow-list leading to code execution
   https://0day-rubbish.com/blog/faq-upload-rce

5. Advantech EKI-1224-CE - CVSS 7.2
   authenticated root command execution through the PPP ping-target field
   https://0day-rubbish.com/blog/ping-command-injection-root-rce

6. Advantech EKI-1224-CE - CVSS 7.2
   authenticated root command execution through the DDNS configuration field
   https://0day-rubbish.com/blog/ddns-inadyn-command-injection-root-rce

Repository: https://github.com/Exploit-Garbage/0day-Rubbish
Archive: https://0day-rubbish.com/blog

Two are reachable with no session; the other four require an API key or an
administrator session. Nothing is withheld and no condition is attached.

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

-   **0day Rubbish batch 22 - 6 advisories (2 unauthenticated) in closed-source products** *disclosure via Fulldisclosure (Dec 29)*
