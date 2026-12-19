---
title: "Fwd: krb5-1.22.5 is released"
source: https://seclists.org/oss-sec/2026/q4/1249
source_host: seclists.org
clip_date: 2026-12-19T08:52:23+08:00
trace_id: d62768e9-58ac-4b50-bd23-1f1e6592b16a
content_hash: 1a14e70264c50efd1eb7244263a1cd943f7f1daf45488404e729ceb1380a9ea7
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
notion_page_id: 43b75244-d011-8110-bedd-fce67f2e5a29
ioc:
  cves:
    - CVE-2026-155441
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Fwd: krb5-1.22.5 is released

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Fri, 18 Dec 2026 23:18:32 +0000  

* * *

```sql
-------------------- Start of forwarded message --------------------
Date: Fri, 18 Dec 2026 12:43:31 -0500
To: kerberos-announce () mit edu
From: "Greg Hudson" <ghudson () mit edu>
Subject: krb5-1.22.5 is released

The MIT Kerberos Team announces the availability of MIT Kerberos 5
Release 1.22.5.  Realm operators who have upgraded to release 1.22.4 
since Monday should upgrade to 1.22.5 post-haste, as a kadmind denial of 
service fix in 1.22.4 inadvertently created a serious security regression.

Please see below for a list of some major changes
included, or consult the README file in the source tree for a more
detailed list of significant changes.

RETRIEVING KERBEROS 5 RELEASE 1.22.5
====================================

You may retrieve the Kerberos 5 Release 1.22.5 source from the
following URL:

             https://kerberos.org/dist/

The homepage for the krb5-1.22.5 release is:

             https://web.mit.edu/kerberos/krb5-1.25/

Further information about Kerberos 5 may be found at the following
URL:

             https://web.mit.edu/kerberos/

and at the MIT Kerberos Consortium web site:

             https://www.kerberos.org/

Major changes in 1.22.5 (2026-12-18)
====================================

This is a bug fix release.  It follows closely after release 1.22.4 due 
to a regression in kadmind.

* Fix a kadmind regression in the 1.22.4 release that allows a
   password change request to trigger a free of an invalid pointer
   [CVE-2026-155441].

* Change ksu to follow the normal configuration rules for principal
   authorization to accounts if no .k5login or .k5users file exists in
   the account home directory.
_______________________________________________
kerberos-announce mailing list
kerberos-announce () mit edu
https://mailman.mit.edu/mailman/listinfo/kerberos-announce
-------------------- End of forwarded message --------------------
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1249/signature_asc.bin)**  
*Description:*

* * *

### Current thread:

-   **Fwd: krb5-1.22.5 is released** *Sam James (Dec 18)*
