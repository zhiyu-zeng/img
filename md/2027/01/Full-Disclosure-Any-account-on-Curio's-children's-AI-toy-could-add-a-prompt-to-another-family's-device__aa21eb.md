---
title: "Full Disclosure: Any account on Curio's children's AI toy could add a prompt to another family's device"
source: https://seclists.org/fulldisclosure/2027/Jan/5
source_host: seclists.org
clip_date: 2027-01-02T23:59:20+08:00
trace_id: 1a39c1da-fb8c-42f9-a89b-0e58a36915f8
content_hash: 9cdf96e75b2581243491238e3dbdc02b4e26516187b3026224397fde629e101b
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
notion_page_id: 44975244-d011-81b3-ad88-f98b9a118db7
ioc: null
---

## Full Disclosure mailing list archives

## Any account on Curio's children's AI toy could add a prompt to another family's device

* * *

*From*: Olivia via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Sat, 2 Jan 2027 03:12:49 +0900  

* * *

```sql
Any Curio account could add a prompt to another family's AI toy

Vendor: Curio (heycurio.com)
Product: Curio AI toy for children and its account API
Vulnerability: Missing ownership check (IDOR) on the device lookup and
prompt endpoints
Impact: Any signed-in account could read any toy's device record by serial
number and create a prompt entry on another family's device
Discovered: November 28, 2026
Disclosed: November 28, 2026
Fixed: By December 22, 2026 (403)
Vendor Response: None (two emails sent, no reply)

Summary:
Curio's account API never checked that the signed-in account owned the toy
it was acting on. GET /api/account/devices/status?d=<serial> returned the
device record and owner account ID for any serial number; walking a short
part of the serial range gave 54 toys registered to more than 30 accounts,
plus two devices Curio used internally. GET
/api/prompt-snippets/new?device_id=<id> created a prompt entry on another
family's device (delete returned 500), and GET
/api/transcripts/dates?device_id=<id> returned 200 with an empty list for
made-up device IDs. A prompt is the parent-set instruction for what the toy
talks about; Curio's app guide says the app is "only controlled by the
parent".

Full writeup with timeline and screenshots: https://nonnobis.io/heycurio

Olivia
Non Nobis Cybersecurity
security () nonnobis io
nonnobis.io
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **Any account on Curio's children's AI toy could add a prompt to another family's device** *Olivia via Fulldisclosure (Jan 02)*
