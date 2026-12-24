---
title: "Re: Two Emacs arbitrary code execution vulnerabilities"
source: https://seclists.org/oss-sec/2026/q4/1296
source_host: seclists.org
clip_date: 2026-12-24T08:25:01+08:00
trace_id: ac8951f9-fa5b-4462-bf74-11a1796f67ff
content_hash: 859a8597607849d1e73621f3f9754abfa4a1d4b5eb326dfc04162b66b640c030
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
notion_page_id: 44075244-d011-813d-9080-f96745b455f8
ioc:
  cves:
    - CVE-2026-149590
    - CVE-2026-155801
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Re: Two Emacs arbitrary code execution vulnerabilities

* * *

*From*: Florian Weimer <fweimer () redhat com>  
*Date*: Wed, 23 Dec 2026 14:21:00 +0100  

* * *

```
* Sean Whitton:

```

> ```
> Harsh Banshpal discovered two arbitrary code execution vulnerabilities
> in Emacs.
> 
> (1) CVE-2026-155801
> 
>     Arbitrary code execution if the user opens a specially crafted SES
>     (Simple Emacs Spreadsheet) file.
>     The file does not need to have any particular extension.
>     This is the same class of problems as CVE-2026-149590.
> 
>     Probably affects Emacs 25.2 and newer (not rigorously confirmed).
> ```

```
I assume the issue here is format detection based on mode lines that
makes it impossible to tell by the file extension that something strange
is going on?

Would it make sense to restrict auto-loading for mode lines by default?

Thanks,
Florian

```

* * *

### Current thread:

-   [Two Emacs arbitrary code execution vulnerabilities](https://seclists.org/oss-sec/2026/q4/1278) *Sean Whitton (Dec 22)*
    -   **Re: Two Emacs arbitrary code execution vulnerabilities** *Florian Weimer (Dec 23)*
