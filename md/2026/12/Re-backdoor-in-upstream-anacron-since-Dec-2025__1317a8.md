---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1325
source_host: seclists.org
clip_date: 2026-12-25T08:05:59+08:00
trace_id: 7781fbe6-8b8d-4a89-8a5d-d100fe3c4119
content_hash: c87ba0fdc651fb7bd23f1697f574ca37d26529c03bc70b4f24567bc19143e6a9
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
notion_page_id: 44175244-d011-817a-a2c0-d863a574916f
ioc: null
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Collin Funk <collin.funk1 () gmail com>  
*Date*: Thu, 24 Dec 2026 14:42:18 -0800  

* * *

```
Michal Zalewski <lcamtuf () coredump cx> writes:

```

> ```sql
> Impact-wise, yes, that's my understanding and I'd assume that someone
> working on a long time horizon (i.e., probably intelligence) had a
> *very* specific itch to scratch. That or someone just trying to mess
> with Debian just to see if they could, but that's probably less likely
> this day and age.
> 
> What I honestly find more puzzling than the backdoor itself is that
> this was accepted by the maintainer when it's such a weird,
> out-of-place feature to add. I almost wonder if it's a serious case of
> not paying attention or if the maintainer account was compromised too.
> ```

```scala
On a similar note, I was a bit surprised to see Debian patching in a new
feature like this. Generally I do not see Debian doing that.

Is this a case of the anacron upstream being dead (in terms of activity)
causing Debian, and maybe other distros separately, becoming its new
home? I wouldn't be surprised if this is the case, e.g., I remember the
Debian maintainer for CVS makes changes there since they don't have
access to the Savannah repository. It would be good to know if something
similiar is the case here.

Collin

```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1321) *Christoph Anton Mitterer (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1322) *Michal Zalewski (Dec 24)*
            -   **Re: backdoor in upstream anacron since Dec 2025** *Collin Funk (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1326) *Sebastian Pipping (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1323) *Steffen Nurpmeso (Dec 24)*
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1324) *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1320) *Salvatore Bonaccorso (Dec 24)*
