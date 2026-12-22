---
title: Some thoughts on the state of CVEs, and vulns in general
source: https://seclists.org/oss-sec/2026/q4/1258
source_host: seclists.org
clip_date: 2026-12-22T15:26:41+08:00
trace_id: ecb5cdfd-4634-4936-b813-89ebb7c55b8b
content_hash: 60e14a73bdcf5d2a534cfe3fc6109b866120907d75c678dfca9a6ed8f414e2e0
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
notion_page_id: 43e75244-d011-81e3-a3e4-c2940f536897
ioc:
  cves:
    - CVE-2026-151779
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Some thoughts on the state of CVEs, and vulns in general

* * *

*From*: Peter Gutmann <pgut001 () cs auckland ac nz>  
*Date*: Tue, 22 Dec 2026 06:51:21 +0000  

* * *

```sql
Notes from recent discussions with various IT security folks from across the
industry, some details blurred a bit to avoid identifying anyone/thing:

- CVE times have gone negative.  That is, by the time you get the CVE the
vulnerability has already been under active exploit for several days.

- Security companies are responding to this by building exploit engines trying
to front-run the CVEs, buying abliterated models on the black market and
running them on no-questions-asked infrastructure where you pay in Bitcoin
because they keep hitting guardrails on services from the usual suspects.

- Attackers are using AI to scrape an organisation's web presence and doing
something like sentiment analysis to locate the systems that are the most
worthwhile and lucrative to attack.

- Security vendors increased charges by 500% to try and stem the flood but it
didn't help, and resorted to telling (potential) customers to disconnect
systems from the internet or power down servers until they could get to them.

- Incident response firms are issuing refunds to their customers because they
can't support them.

- Staff were averaging 3 hours sleep a night until they restructured work
schedules to build in recovery days.

- A psychologist reports that the number of new clients they've taken on from
the cyber field is high, and rising.

Takeaways:

- The concept of withholding info that'll be in CVEs has become pointless
because the bad guys have it long before you do.  There's no 90-days grace any
more, just "hope we can slip in before the attackers do".

- Trying to put the genie back in the bottle by restricting commercial models
is a lost cause, both the black and white hats are resorting to abliterated
models run on no-questions-asked infrastructure to get the job done.

Peter.
```

* * *

### Current thread:

-   [CVE-2026-151779: Cache::FileCache versions before 2.00 for Perl allow local users to run shell commands as the cache's user via file names planted in the cache directory](https://seclists.org/oss-sec/2026/q4/1256) *Robert Rothenberg (Dec 20)*
    -   **Some thoughts on the state of CVEs, and vulns in general** *Peter Gutmann (Dec 21)*
