---
title: "Re: [SECURITY ADVISORY] GNU SASL SECURID server-side out-of-bounds with malicious input from unauthenticated client"
source: https://seclists.org/oss-sec/2026/q4/1217
source_host: seclists.org
clip_date: 2026-12-17T08:15:31+08:00
trace_id: 589c141e-5e0b-40ba-b8c1-57b46bf90d7c
content_hash: 03018d51140d4efcafbd4a394850bf8083c5fe78b151b385a1eab2bb825d5249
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
notion_page_id: 43975244-d011-81ac-b4b9-db581dfd101e
ioc:
  cves:
    - CVE-2026-154106
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Re: \[SECURITY ADVISORY\] GNU SASL SECURID server-side out-of-bounds with malicious input from unauthenticated client

* * *

*From*: Simon Josefsson <simon () josefsson org>  
*Date*: Wed, 16 Dec 2026 20:38:47 +0100  

* * *

```
All,

Below find the CVE-2026-154106 security advisory for GNU SASL.

/Simon

Simon Josefsson via "Discussion list for GNU Simple Authentication and
Security Layer (SASL)" <help-gsasl () gnu org> writes:

```

> ```
> * GNU SASL Security Advisory: SECURID server-side out-of-bounds with
> malicious input from unauthenticated client
> 
> The Libgsasl SECURID server read out-of-bounds when the client sent
> maliciously formmated strings which weren't NUL terminated.
> 
> ** Severity and Vulnerable versions
> 
> Severity: Low
> 
> SECURID server code was in the initial version 0.0.0 release and in
> various variations up until version 2.2.4.  To our knowledge the SECURID
> server code is rarely enabled in practice.
> 
> ** Recommendation
> 
> - Upgrade to GNU SASL version 2.2.5 or later.
> 
> - Disable SECURID server support.
> 
> - Apply the patch to your older GNU SASL release.
> 
> ** Patch
> 
> The following patch solves the problem:
> 
> https://codeberg.org/gsasl/gsasl/commit/ff660fa5dd324f75e2bf6b87fb349ecf9d60283c
> 
> ** Credits
> 
> This vulnerability was reported by Oscar Uribe <ouribe () fluidattacks com>
> on 2026-12-15 including analysis and proof of concept.  Patch was
> developed by Simon Josefsson.
> 
> GNU SASL version 2.2.5 including the fix was released on 2026-12-15.
> 
> This advisory was drafted by Simon Josefsson on 2026-12-15.
> 
> ```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1217/signature_asc.bin)**  
*Description:*

* * *

### Current thread:

-   **Re: \[SECURITY ADVISORY\] GNU SASL SECURID server-side out-of-bounds with malicious input from unauthenticated client** *Simon Josefsson (Dec 16)*
