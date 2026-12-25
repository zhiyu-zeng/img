---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1320
source_host: seclists.org
clip_date: 2026-12-25T08:03:33+08:00
trace_id: f8386062-fe02-4839-974d-fdf15e23f133
content_hash: 722600490147cd88ae169ae3fc91b01ab2ce0731ce389907387c3f6503eae782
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
notion_page_id: 44175244-d011-81a2-964d-d2a9261a5b50
ioc: null
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Salvatore Bonaccorso <carnil () debian org>  
*Date*: Thu, 24 Dec 2026 22:15:40 +0100  

* * *

```
Hi Charlie,

On Thu, Dec 24, 2026 at 07:59:00AM +0000, Charlie Schaezlein wrote:
```

> ```css
> Hello,
> 
> During an audit of Debian packages, we discovered a backdoor in anacron
> affecting versions 2.3-46 through 2.3-53. This backdoor allows an attacker
> to run a 4KB payload matching a specific sha256 hash as root. The specific
> payload is unknown, but presumably is a stager that runs additional code.
> ```

```
FYI: While still not known what the specific payload would be, we have
reverted the introduced code with:
https://salsa.debian.org/debian/anacron/-/commit/1a02eb9a1b1adfa23c789dfcfadab5324d498ad7
(and released the version)

Regards,
Salvatore

```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1321) *Christoph Anton Mitterer (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1322) *Michal Zalewski (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1325) *Collin Funk (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1326) *Sebastian Pipping (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1323) *Steffen Nurpmeso (Dec 24)*
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1324) *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   **Re: backdoor in upstream anacron since Dec 2025** *Salvatore Bonaccorso (Dec 24)*
