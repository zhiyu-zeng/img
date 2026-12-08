---
title: Go 1.27.5 and Go 1.26.12 are released with 6 security fixes
source: https://seclists.org/oss-sec/2026/q4/1032
source_host: seclists.org
clip_date: 2026-12-09T04:32:43+08:00
trace_id: f74dc1a3-4667-4974-8f9b-24472fffd0a0
content_hash: df9f21aa6444a56c0713433301e908fa0103aabdbcf4b2f68502ee47d950cbcf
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
notion_page_id: 43075244-d011-814d-813e-e0d9fd9a0154
ioc:
  cves:
    - CVE-2026-97044
    - CVE-2026-97047
    - CVE-2026-97048
    - CVE-2026-97049
    - CVE-2026-97050
    - CVE-2026-97053
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Go 1.27.5 and Go 1.26.12 are released with 6 security fixes

* * *

*From*: Alan Coopersmith <alan.coopersmith () oracle com>  
*Date*: Tue, 8 Dec 2026 09:33:41 -0800  

* * *

```kotlin


-------- Forwarded Message --------
Subject:        [security] Go 1.27.5 and Go 1.26.12 are released
Date:   Tue, 8 Dec 2026 17:24:13 +0000
From:   announce () golang org
To:     golang-nuts () googlegroups com


Hello gophers,

We have just released Go versions 1.27.5 and 1.26.12, minor point releases.

These releases include 6 security fixes following the security policy <https://go.dev/doc/security/policy>:

  * net/http: HTTPS proxy HTTP/2 connection pooled under target authority

    Under certain circumstances, an HTTPS proxy could observe the content of
    HTTPS requests
    sent by a net/http client. If the client is configured to use an https:// proxy,
    and the client sends an unencrypted HTTP request to some target host via the
    proxy,
    the encrypted connection to the proxy was improperly placed in the client
    connection pool
    under the address of the target host. A subsequent encrypted HTTPS request
    to that target
    would then be sent directly to the proxy.

    Thanks to Dickson Wu (SEAL & CertiK) for reporting this issue.

    This is CVE-2026-97053 and Go issue <https://go.dev/issue/83349>.

  * net/http: excessive CPU consumption in IDNA processing

    Conversion of Unicode hostnames to ASCII did not limit the maximum size of
    DNS labels, resulting in potential excessive CPU consumption while processing
    a long, invalid hostname. IDNA processing now checks the length of labels for
    validity before conversion.

    Thanks to KC1zs4 (<https://github.com/KC1zs4>) for reporting this issue.

    This is CVE-2026-97044 and Go issue <https://go.dev/issue/82374>.

  * encoding/json: excessive memory consumption from unused JSON errors in decoding

    When using the ReportErrorsWithLegacySemantics(true) option
    (always set by encoding/json, off by default in encoding/json/v2),
    a malicious input could cause decoding to construct a large number
    of error values, leading to CPU and/or memory consumption disproportionate
    to the input size.

    Thanks to Anthropic and Ada Logics for reporting this issue.

    This is CVE-2026-97050 and Go issue <https://go.dev/issue/83251>.

  * mime/multipart: small field names can pin large Content-Disposition headers
    in memory

    A Content-Disposition header containing a small field and/or file name in a
    long header value (filled with spaces or other parameters) pinned the entire
    header
    in memory while only counting the field and file name against parsing limits.

    Thanks to SecBuddy (with Hy4 @HY-CyberTeam) of Tencent @KeenSecurityLab for
    reporting this issue.

    This is CVE-2026-97049 and Go issue <https://go.dev/issue/83244>.

  * net/http, net/http/httputil, mime/multipart: excessive allocations in media
    type parsing

    A maliciously-crafted Content-Type or Content-Disposition header could cause
    excessive allocations in parsing, by including large numbers of unused RFC 2231
    continuation parameters. This affects net/http.Request form parsing,
    net/http/httputil.ReverseProxy, and mime/multipart.Reader.

    Thanks to Anthropic and Ada Logics for reporting this issue.

    This is CVE-2026-97048 and Go issue <https://go.dev/issue/83243>.

  * net/http/httputil: excessive CPU usage in ReverseProxy when forwarding many
    trailers

    A malicious backend returning a very large number of trailers could cause
    excessive
    consumption in ReverseProxy, due to inefficient trailer deduplication in the
    net/http
    server. The server now handles deduplication of large numbers of trailers
    more efficiently.

    Thanks to Thinnawarth Mathuros (benzdeus) for reporting this issue.

    This is CVE-2026-97047 and Go issue <https://go.dev/issue/82948>.

View the release notes for more information:
https://go.dev/doc/devel/release#go1.27.5

You can download binary and source distributions from the Go website:
https://go.dev/dl/

To compile from source using a Git clone, update to the release with
|git checkout go1.27.5| and build as usual.

Thanks to everyone who contributed to the releases.

Cheers,
Michael and David for the Go team

--
You received this message because you are subscribed to the Google Groups "golang-announce" group.
To view this discussion visit 
https://groups.google.com/d/msgid/golang-announce/3ca71369.EAAACgU1EjoAAAAAAAAAA-p9MGAAAYKKSQYAAAAAADE8OwBrGD09%40mailjet.com

```
