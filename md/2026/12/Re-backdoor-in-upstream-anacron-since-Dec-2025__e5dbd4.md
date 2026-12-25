---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1324
source_host: seclists.org
clip_date: 2026-12-25T08:05:28+08:00
trace_id: bdbe5a7c-88dc-4efa-8aac-5b62d4c05be3
content_hash: 45088055dd2d7a16067cf102530b1544c96b8eabeebceafee2269fbb4f82b366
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
notion_page_id: 44175244-d011-8144-a8ee-c114563a5225
ioc: null
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Shmulik Cohen <shmulik () apiiro com>  
*Date*: Thu, 24 Dec 2026 14:38:19 -0800  

* * *

```sql
Hi,

Two additions for anyone checking systems.

1. The trigger file does not stay at 4096 bytes. After the hash matches,
anacron appends mail headers, a Message-ID line with the base64 hash, and
the payload text to the same file. I tested the amd64 binaries from Debian
2.3-53 and Ubuntu 2.3-50ubuntu1 with the hash replaced by one for a
harmless payload, and the file ended up at about 4300 bytes. If the payload
prints anything, the output overwrites the start of the file, so hashing
the first 4096 bytes can fail too.

For the real payload, the line to search for would be:

grep -laF 'Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0='
/tmp/anacron-*

The attacker owns the file and can delete it, so no match does not rule out
use.

2. The Ubuntu 26.10 desktop manifest and the 27.04 daily desktop manifest
both list anacron 2.3-50ubuntu1, so it is installed by default there.
Raspbian testing also ships an affected 2.3-53 (armhf).

Shmulik
Apiiro
```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1321) *Christoph Anton Mitterer (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1322) *Michal Zalewski (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1325) *Collin Funk (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1326) *Sebastian Pipping (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1323) *Steffen Nurpmeso (Dec 24)*
    -   **Re: backdoor in upstream anacron since Dec 2025** *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1320) *Salvatore Bonaccorso (Dec 24)*
