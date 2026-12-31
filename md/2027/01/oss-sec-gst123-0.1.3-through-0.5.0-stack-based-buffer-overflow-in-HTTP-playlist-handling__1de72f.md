---
title: "oss-sec: gst123 0.1.3 through 0.5.0: stack-based buffer overflow in HTTP playlist handling"
source: https://seclists.org/oss-sec/2026/q4/1424
source_host: seclists.org
clip_date: 2027-01-01T05:57:54+08:00
trace_id: 3fdeda7b-8841-4c5a-8e63-1ab6022bbd5b
content_hash: f1386fa2d4d15d7febe10bb379a8b94cc8f0aa925293c7fcdc3a8be6aeb17698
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
notion_page_id: 44775244-d011-813c-9ded-c38c7be0d735
ioc: null
---

## oss-sec mailing list archives

## gst123 0.1.3 through 0.5.0: stack-based buffer overflow in HTTP playlist handling

* * *

*From*: Stefan Westerfeld <stefan () space twc de>  
*Date*: Thu, 31 Dec 2026 16:10:23 +0100  

* * *

```sql
   Hi!

I'm the upstream maintainer of gst123.

I've released gst123 0.5.1 and 1.0.0, which both fix a security
vulnerability affecting gst123 versions 0.1.3 through 0.5.0.

A stack-based buffer overflow in HTTP response parsing allows a
malicious server, or an attacker able to modify network traffic,
to crash gst123 and potentially execute arbitrary code when a user
loads a playlist over HTTP using the -@ option.

A crash has been confirmed. Arbitrary code execution has not been
demonstrated.

Local playlists and ordinary media URLs are unaffected.

Severity: High (CVSS 3.1: 7.1)
Identifier: GHSA-cvjc-6qw2-8pxr
CVE: requested via GitHub, assignment pending

Security advisory:
https://github.com/swesterfeld/gst123/security/advisories/GHSA-cvjc-6qw2-8pxr

Standalone fix:
https://github.com/swesterfeld/gst123/commit/6982eff99686739a86a8e9c590c56bb2c8869c88

Patch:
https://github.com/swesterfeld/gst123/commit/6982eff99686739a86a8e9c590c56bb2c8869c88.patch

The fix is small and self-contained and should be straightforward
to backport to older versions.

Please consider updating packaged versions of gst123 to 0.5.1 or 1.0.0,
or backporting the fix to older supported releases.

As a workaround, users can download HTTP playlists with a separate
tool and load them as local files.

This vulnerability was reported by the Deus Rex research team.

I'll follow up with the CVE identifier once it is available.

   Cu... Stefan
--
Stefan Westerfeld, http://space.twc.de/~stefan

```

* * *

### Current thread:

-   **gst123 0.1.3 through 0.5.0: stack-based buffer overflow in HTTP playlist handling** *Stefan Westerfeld (Dec 31)*
