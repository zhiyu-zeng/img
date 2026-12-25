---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1321
source_host: seclists.org
clip_date: 2026-12-25T08:03:49+08:00
trace_id: e9e5cb73-0d72-49cf-aa18-1435927758bc
content_hash: 4b437ef2a82b84f20d5a270ea301d9ea66de68b22aac1d0599b4185bc69710e2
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
notion_page_id: 44175244-d011-81c5-b2b8-e2018a14631c
ioc: null
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Christoph Anton Mitterer <calestyo () scientia org>  
*Date*: Thu, 24 Dec 2026 23:18:01 +0100  

* * *

```sql
Hey.


Can anything be said on how likely an actual compromise is?


As far as I can see, this doesn’t allow for any direct RCE (or calling
home to some C&C server or so).

It seems this would require the adversary to already have some local
account or somehow else be able to create a /tmp/anacron-XXXXXXX file,
right?


In other words... there’s good chances that one is actually safe,
unless one was compromised somehow else (or had some service running
that allowed an attacker control over /tmp/anacron-XXXXXXX).
So in that scenario, it would be "merely" like a privilege escalation.


Or do I miss anything?


Other than for concealing it better, it seems a bit unexpected that
someone sneaks in such backdoor, without direct remote exploitability.
Perhaps some targeted attack on someone (perhaps even Debian itself)
specifically?


Thanks,
Chris.

```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   **Re: backdoor in upstream anacron since Dec 2025** *Christoph Anton Mitterer (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1322) *Michal Zalewski (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1325) *Collin Funk (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1326) *Sebastian Pipping (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1323) *Steffen Nurpmeso (Dec 24)*
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1324) *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1320) *Salvatore Bonaccorso (Dec 24)*
