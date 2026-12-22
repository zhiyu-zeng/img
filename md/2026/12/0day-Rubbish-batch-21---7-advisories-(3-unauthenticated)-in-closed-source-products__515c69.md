---
title: 0day Rubbish batch 21 - 7 advisories (3 unauthenticated) in closed-source products
source: https://seclists.org/fulldisclosure/2026/Dec/48
source_host: seclists.org
clip_date: 2026-12-22T15:29:25+08:00
trace_id: 83a94243-b9a7-4b74-ad0f-ab5032220780
content_hash: 3e51418c0135de880cd66a88203fdaa00cf78fe9aa22b65546ba24bb59da1fcf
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
notion_page_id: 43e75244-d011-818e-afe6-d453d08da01f
ioc: null
---

## Full Disclosure mailing list archives

## 0day Rubbish batch 21 - 7 advisories (3 unauthenticated) in closed-source products

* * *

*From*: disclosure via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Thu, 17 Dec 2026 17:41:28 +0000  

* * *

```bash
Hello,

We are publishing a batch of seven advisories in closed-source products. Each
ships a full root-cause analysis and a working proof of concept. Summary:

1. NETGEAR EX7300 - CVSS 9.8
   unauthenticated root command execution via the boxlogin DHCP option-12 hostname
   https://0day-rubbish.com/blog/boxlogin-dhcp-clientname-injection-rce

2. D-Link DAP-1320 - CVSS 9.8
   unauthenticated root command execution via the HNAP WEP key value
   https://0day-rubbish.com/blog/hnap-unauth-wepkey-command-injection-rce

3. AstroPrint AstroBox - CVSS 9.8
   unauthenticated plugin install leading to code execution
   https://0day-rubbish.com/blog/unauth-plugin-install-rce

4. TRENDnet TEW-825DAP - CVSS 7.2
   authenticated root command execution via the ssi hostname field
   https://0day-rubbish.com/blog/hostname-command-injection-rce

5. TRENDnet TEW-825DAP - CVSS 7.2
   authenticated root command execution via the CDP multicast hostname
   https://0day-rubbish.com/blog/cdp-multicast-hostname-command-injection-rce

6. Edimax AR-7284WnA - CVSS 7.2
   authenticated root command execution via the webupg newmac action
   https://0day-rubbish.com/blog/webupg-mac-command-injection-rce

7. Edimax AR-7284WnA - CVSS 7.2
   authenticated root web shell via the webupg shell action and hardcoded key
   https://0day-rubbish.com/blog/webupg-twmode-webshell-rce

Repository: https://github.com/Exploit-Garbage/0day-Rubbish
Archive: https://0day-rubbish.com/blog

Three are reachable with no session; the other four require an administrator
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

-   **0day Rubbish batch 21 - 7 advisories (3 unauthenticated) in closed-source products** *disclosure via Fulldisclosure (Dec 21)*
