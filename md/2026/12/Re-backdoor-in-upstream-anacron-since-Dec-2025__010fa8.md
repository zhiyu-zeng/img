---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1322
source_host: seclists.org
clip_date: 2026-12-25T08:04:25+08:00
trace_id: 753af444-8946-4118-84f3-6d8e6783bf3d
content_hash: 76aab4530324075759c2a97932679a3b7e9ce118d82d6a50b70cb29d7ab57865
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
notion_page_id: 44175244-d011-81ad-a2b1-d26291b32728
ioc: null
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Michal Zalewski <lcamtuf () coredump cx>  
*Date*: Thu, 24 Dec 2026 15:27:09 -0700  

* * *

```sql
Impact-wise, yes, that's my understanding and I'd assume that someone
working on a long time horizon (i.e., probably intelligence) had a
*very* specific itch to scratch. That or someone just trying to mess
with Debian just to see if they could, but that's probably less likely
this day and age.

What I honestly find more puzzling than the backdoor itself is that
this was accepted by the maintainer when it's such a weird,
out-of-place feature to add. I almost wonder if it's a serious case of
not paying attention or if the maintainer account was compromised too.

/mz

On Thu, Dec 24, 2026 at 3:21 PM Christoph Anton Mitterer
<calestyo () scientia org> wrote:
```

> ```sql
> Hey.
> 
> Can anything be said on how likely an actual compromise is?
> 
> As far as I can see, this doesn’t allow for any direct RCE (or calling
> home to some C&C server or so).
> 
> It seems this would require the adversary to already have some local
> account or somehow else be able to create a /tmp/anacron-XXXXXXX file,
> right?
> 
> In other words... there’s good chances that one is actually safe,
> unless one was compromised somehow else (or had some service running
> that allowed an attacker control over /tmp/anacron-XXXXXXX).
> So in that scenario, it would be "merely" like a privilege escalation.
> 
> Or do I miss anything?
> 
> Other than for concealing it better, it seems a bit unexpected that
> someone sneaks in such backdoor, without direct remote exploitability.
> Perhaps some targeted attack on someone (perhaps even Debian itself)
> specifically?
> 
> Thanks,
> Chris.
> ```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1321) *Christoph Anton Mitterer (Dec 24)*
        -   **Re: backdoor in upstream anacron since Dec 2025** *Michal Zalewski (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1325) *Collin Funk (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1326) *Sebastian Pipping (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1323) *Steffen Nurpmeso (Dec 24)*
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1324) *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1320) *Salvatore Bonaccorso (Dec 24)*
