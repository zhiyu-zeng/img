---
title: Email-MIME-ContentType versions before 1.029 for Perl (2 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1351
source_host: seclists.org
clip_date: 2026-12-27T08:57:55+08:00
trace_id: ebfd81c3-fea3-44b3-9450-aefc923c26f8
content_hash: bae52f9e65d2506d6ae73fc90c6f24b61d3c85db20b5a5e87110f55b81644e29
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
notion_page_id: 44375244-d011-8156-8c9a-f740e53ba7fd
ioc:
  cves:
    - CVE-2026-120614
    - CVE-2026-120617
  cwes:
    - CWE-1333
    - CWE-407
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Email-MIME-ContentType versions before 1.029 for Perl (2 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Sat, 26 Dec 2026 22:29:29 +0000  

* * *

```sql
CVE-2026-120614
  Email::MIME::ContentType versions from 1.023 before 1.029 for Perl
  allow CPU exhaustion via long parameter values when building headers

CVE-2026-120617
  Email::MIME::ContentType versions before 1.029 for Perl allow CPU
  exhaustion via headers with many parameters


========================================================================
CVE-2026-120614                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120614

  Distribution:  Email-MIME-ContentType
      Versions:  from 1.023 before 1.029
      MetaCPAN:  https://metacpan.org/dist/Email-MIME-ContentType
      VCS Repo:  https://github.com/rjbs/Email-MIME-ContentType


Email::MIME::ContentType versions from 1.023 before 1.029 for Perl
allow CPU exhaustion via long parameter values when building headers

Description
-----------
Email::MIME::ContentType versions from 1.023 before 1.029 for Perl
allow CPU exhaustion via long parameter values when building headers.

Email::MIME::ContentType parses and builds MIME Content-Type and
Content-Disposition headers.

Values are checked for characters that need quoting with a pattern that
has nested repetition. For a long value with such a character at the
end, the check takes time quadratic in its length.

An attacker who controls the name of a file that an application
attaches to a message can keep the process busy for seconds with a name
of tens of kilobytes.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Email-MIME-ContentType 1.029 or later.

References
----------
https://github.com/rjbs/Email-MIME-ContentType/commit/268db68186840f9407677e2e50e0a41aed1a57c8.patch
https://metacpan.org/release/RJBS/Email-MIME-ContentType-1.029/changes


========================================================================
CVE-2026-120617                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120617

  Distribution:  Email-MIME-ContentType
      Versions:  before 1.029
      MetaCPAN:  https://metacpan.org/dist/Email-MIME-ContentType
      VCS Repo:  https://github.com/rjbs/Email-MIME-ContentType


Email::MIME::ContentType versions before 1.029 for Perl allow CPU
exhaustion via headers with many parameters

Description
-----------
Email::MIME::ContentType versions before 1.029 for Perl allow CPU
exhaustion via headers with many parameters.

Email::MIME::ContentType parses and builds MIME Content-Type and
Content-Disposition headers. Email::MIME uses it to parse every part of
a message.

Each parameter is removed from the front of the header value after it
has been parsed, and the rest of the value is copied. The time taken is
quadratic in the number of parameters.

An attacker can keep an application that parses a message busy for
seconds with a message of less than 1 MB.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Email-MIME-ContentType 1.029 or later.

References
----------
https://github.com/rjbs/Email-MIME-ContentType/commit/eb1b132cf2663f5648866cad9c82c816ece1bef5.patch
https://metacpan.org/release/RJBS/Email-MIME-ContentType-1.029/changes

```
