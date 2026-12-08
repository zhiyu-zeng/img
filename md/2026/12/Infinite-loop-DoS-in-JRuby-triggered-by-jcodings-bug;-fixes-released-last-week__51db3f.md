---
title: Infinite loop DoS in JRuby triggered by jcodings bug; fixes released last week
source: https://seclists.org/oss-sec/2026/q4/1042
source_host: seclists.org
clip_date: 2026-12-09T04:37:45+08:00
trace_id: dcaf010f-41eb-406a-8383-264a7f3c43de
content_hash: 2638fed4327caa5097a8261573a0f5a11b181491fc0d5db528605b72ad6798e0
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
notion_page_id: 43075244-d011-81af-95f3-eaa1c9ac260a
ioc: null
---

## oss-sec mailing list archives

## Infinite loop DoS in JRuby triggered by jcodings bug; fixes released last week

* * *

*From*: Charles Oliver Nutter <headius () headius com>  
*Date*: Tue, 8 Dec 2026 12:41:46 -0600  

* * *

```sql
This is a follow-up to the release announcement I sent to distros last week.

We have published the advisory on the infinite loop DoS vulnerability in
JRuby, triggered by a bug in jcodings. The triggering bug was fixed in
jcodings 1.0.65 some weeks ago, and the vulnerability in JRuby releases was
fixed on 3 December 2026 in versions 9.4.16.1, 10.0.8.1, and 10.1.3.1.

Character length methods in jcodings return 0 for multibyte Emacs-Mule
sequences, leading to infinite loops in JRuby character-traversal methods:

https://github.com/jruby/jruby/security/advisories/GHSA-jwmh-hw8c-qhhg
```

* * *

### Current thread:

-   **Infinite loop DoS in JRuby triggered by jcodings bug; fixes released last week** *Charles Oliver Nutter (Dec 08)*
