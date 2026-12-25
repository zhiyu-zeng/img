---
title: "Re: backdoor in upstream anacron since Dec 2025"
source: https://seclists.org/oss-sec/2026/q4/1326
source_host: seclists.org
clip_date: 2026-12-25T08:06:30+08:00
trace_id: b4b0c9e5-3eb0-48cd-88da-ea0e40596ebe
content_hash: ced988e5c69f830b2bd711abef3ebb1ef5a8a3b123c8fbd27da8ba6f20ce820e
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
notion_page_id: 44175244-d011-81fd-929a-d40be016eb4d
ioc: null
---

## oss-sec mailing list archives

## Re: backdoor in upstream anacron since Dec 2025

* * *

*From*: Sebastian Pipping <sebastian () pipping org>  
*Date*: Thu, 24 Dec 2026 23:56:49 +0100  

* * *

```
On 12/24/26 23:27, Michal Zalewski wrote:
```

> ```
> What I honestly find more puzzling than the backdoor itself is that
> this was accepted by the maintainer when it's such a weird,
> out-of-place feature to add. I almost wonder if it's a serious case of
> not paying attention or if the maintainer account was compromised too.
> ```

```swift
The way I read https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1120956
a person named Henri P was stating…

 "The big issue is that anacron can't detect if a script
  changed after it was added as a job. Please add this feature to at
  least make the error messages more clear."

…and later:

 "Regardless, I can save you some time. I have a great idea for how to
  fix the error messages and scripts changing and my proof of concept is
  almost there! I'll send you the finalised patch later."

My understanding is that the patch was sent by mail directly
because the Debian issue does not show any diff/patch content
and the change log credits Henri P for the change rather than just the
report (but that may be my reading).

Are there any statements from Henri P and/or Lance Lin on this issue?

Has anyone talked tu Ubuntu Security? They don't seem to have this
reverted but still ship with "Add support for checking scripts"
included.

What I fail to understand why stuff like that is patched downstream
without getting upstream involved. Part of the answer seems to be that
upstream on SourceForge looks dead.

Best



Sebastian

```

* * *

### Current thread:

-   [backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1312) *Charlie Schaezlein (Dec 24)*
    
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1321) *Christoph Anton Mitterer (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1322) *Michal Zalewski (Dec 24)*
            -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1325) *Collin Funk (Dec 24)*
            -   **Re: backdoor in upstream anacron since Dec 2025** *Sebastian Pipping (Dec 24)*
        -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1323) *Steffen Nurpmeso (Dec 24)*
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1324) *Shmulik Cohen (Dec 24)*
    
    -   <Possible follow-ups>
    -   [Re: backdoor in upstream anacron since Dec 2025](https://seclists.org/oss-sec/2026/q4/1320) *Salvatore Bonaccorso (Dec 24)*
