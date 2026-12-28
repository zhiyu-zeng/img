---
title: Hardcoded Azure Functions API Key in Built Brands (puffrelay.built.com) - 709 Employee Records, 5, 567 Vendor Records
source: https://seclists.org/fulldisclosure/2026/Dec/78
source_host: seclists.org
clip_date: 2026-12-28T09:44:31+08:00
trace_id: a14c4741-3630-4c17-bddc-b01be2817ced
content_hash: 76da27bb75095d7b7f8381dc7ad4d88e396752370939a329748848c570dcc13a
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
notion_page_id: 44475244-d011-81f2-af01-ceedecc73a40
ioc: null
---

## Full Disclosure mailing list archives

## Hardcoded Azure Functions API Key in Built Brands (puffrelay.built.com) - 709 Employee Records, 5, 567 Vendor Records

* * *

*From*: Olivia via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Thu, 17 Dec 2026 16:42:16 -0500  

* * *

```sql
Hardcoded Azure Functions API Key in Built Brands (puffrelay.built.com)
709 Employee Records, 5,567 Vendor Records

Vendor: Built Brands (built.com)
Product: Puff Relay purchase order system (puffrelay.built.com)
Vulnerability: Hardcoded Azure Functions API key in client-side JavaScript
Impact: Unauthenticated access to NetSuite ERP data (709 employee records,
5,567 vendor records with home addresses)
Discovered: December 3, 2026
Disclosed: December 4, 2026
Fixed: December 7-10, 2026
Vendor Response: None (four emails sent, no reply)

Summary:
Built Brands hardcoded an Azure Functions API key in the client-side
JavaScript of their Puff Relay purchase order system. The key authenticated
requests to a NetSuite RESTlet proxy without requiring a Microsoft sign-in.
With the key alone, an unauthenticated user could retrieve 709 employee
records (full names, work and personal email addresses, internal IDs) and
5,567 vendor records (company names, contact names, full mailing addresses
including home addresses).

This was discovered approximately 18 hours after Hershey announced a $2.8
billion acquisition of Built Brands through a subsidiary called Wonka
Merger Sub LLC.

The vulnerability was fixed between December 7-10, 2026, when the API key
was rotated and Puff Relay began requiring a sign-in token. As of December
17, 2026, Built Brands has not responded to any of the four disclosure
emails.

Full writeup with timeline and screenshots: https://nonnobis.io/built

Olivia
Non Nobis Cybersecurity
security () nonnobis io
https://nonnobis.io
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **Hardcoded Azure Functions API Key in Built Brands (puffrelay.built.com) - 709 Employee Records, 5, 567 Vendor Records** *Olivia via Fulldisclosure (Dec 21)*
