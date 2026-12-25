---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1323
source_host: seclists.org
clip_date: 2026-12-25T08:04:57+08:00
trace_id: 414b116c-0117-45d8-82c3-532ce84fd847
content_hash: 6a7274d174039f18653dc8fcecdf154747e9ecc58b3bfed53c764f1e7cdc6c9f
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
notion_page_id: 44175244-d011-8197-886e-e99b4853bfac
ioc:
  cves: []
  cwes: []
  hashes:
    - cd7757a9e2b401baf9cabfdfdf83961cfe00e8a2
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Steffen Nurpmeso <steffen () sdaoden eu>  
*Date*: Thu, 24 Dec 2026 23:36:08 +0100  

* * *

```sql
Christoph Anton Mitterer wrote in
 <cd7757a9e2b401baf9cabfdfdf83961cfe00e8a2.camel () scientia org>:
 |Hey.
 |
 |
 |Can anything be said on how likely an actual compromise is?
 |
 |
 |As far as I can see, this doesn’t allow for any direct RCE (or calling
 |home to some C&C server or so).
 |
 |It seems this would require the adversary to already have some local
 |account or somehow else be able to create a /tmp/anacron-XXXXXXX file,
 |right?
 |
 |
 |In other words... there’s good chances that one is actually safe,
 |unless one was compromised somehow else (or had some service running
 |that allowed an attacker control over /tmp/anacron-XXXXXXX).
 |So in that scenario, it would be "merely" like a privilege escalation.
 |
 |
 |Or do I miss anything?
 |
 |
 |Other than for concealing it better, it seems a bit unexpected that
 |someone sneaks in such backdoor, without direct remote exploitability.

With squirrels you never know -- these are terrible animals.

But congratulations that you made it through this convoluted code
in that webinterface, and that on Christmas.
I guess he couldn't believe he really got that help string
through, and all that.  And continued data flow after the error
was taken.

 |Perhaps some targeted attack on someone (perhaps even Debian itself)
 |specifically?

I thought too .. did they run a checksum check on all files in
a "big" installation.  I presumed they would have said it if they
would have found something that matches...

--steffen
|
|Der Kragenbaer,                The moon bear,
|der holt sich munter           he cheerfully and one by one
|einen nach dem anderen runter  wa.ks himself off
|(By Robert Gernhardt)

```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1321) *Christoph Anton Mitterer (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1322) *Michal Zalewski (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1325) *Collin Funk (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1326) *Sebastian Pipping (Dec 24)*
        -   **Re: backdoor in upstream anacron since Dec 2025** *Steffen Nurpmeso (Dec 24)*
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1324) *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1320) *Salvatore Bonaccorso (Dec 24)*
