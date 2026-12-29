---
title: DateTime versions before 1.69 for Perl (2 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1385
source_host: seclists.org
clip_date: 2026-12-30T02:39:03+08:00
trace_id: 01411e9b-5ec9-4e70-8a49-67534284ff04
content_hash: dac262e6ab01c528c29069174e79852e111b7e137e7fb635045c771ac82d07f0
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
notion_page_id: 44575244-d011-8168-8545-f5e4e711ac14
ioc:
  cves:
    - CVE-2026-161367
    - CVE-2026-161368
  cwes:
    - CWE-125
    - CWE-190
    - CWE-407
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## DateTime versions before 1.69 for Perl (2 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Tue, 29 Dec 2026 16:06:14 +0000  

* * *

```sql
CVE-2026-161367
  DateTime versions before 1.69 for Perl allow CPU exhaustion via a
  per-day loop when adding or subtracting seconds

CVE-2026-161368
  DateTime versions before 1.69 for Perl return wrong dates and read
  out of bounds via integer overflow for very large years


========================================================================
CVE-2026-161367                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-161367

  Distribution:  DateTime
      Versions:  before 1.69
      MetaCPAN:  https://metacpan.org/dist/DateTime
      VCS Repo:  https://github.com/houseabsolute/DateTime.pm


DateTime versions before 1.69 for Perl allow CPU exhaustion via a
per-day loop when adding or subtracting seconds

Description
-----------
DateTime versions before 1.69 for Perl allow CPU exhaustion via a
per-day loop when adding or subtracting seconds.

DateTime is a date and time object for Perl.

The XS implementation of _normalize_leap_seconds crosses day boundaries
one day at a time, so add(seconds => $n) on an object with a
non-floating time zone takes about |$n|/86400 iterations, and nothing
limits $n. Perl defers signals while the loop runs, so alarm does not
interrupt it. The pure-Perl implementation does not have the loop.

An attacker who controls the number of seconds added or subtracted can
keep the process busy for as long as they choose.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Workarounds
-----------
For deployments that cannot upgrade to 1.69, limit the size of
durations taken from untrusted input, or set the PERL_DATETIME_PP
environment variable to 1 to use the pure-Perl implementation.

Solutions
---------
Upgrade to DateTime 1.69 or later.

References
----------
https://github.com/houseabsolute/DateTime.pm/security/advisories/GHSA-3295-3w8j-pg72
https://github.com/houseabsolute/DateTime.pm/commit/74e0d3566d00d2f710f9d28ffa96d25966c32358.patch
https://metacpan.org/release/DROLSKY/DateTime-1.69/changes

Credits
-------
Michael Stevens, finder


========================================================================
CVE-2026-161368                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-161368

  Distribution:  DateTime
      Versions:  before 1.69
      MetaCPAN:  https://metacpan.org/dist/DateTime
      VCS Repo:  https://github.com/houseabsolute/DateTime.pm


DateTime versions before 1.69 for Perl return wrong dates and read out
of bounds via integer overflow for very large years

Description
-----------
DateTime versions before 1.69 for Perl return wrong dates and read out
of bounds via integer overflow for very large years.

DateTime is a date and time object for Perl.

_rd2ymd multiplies a day count by 4 and by 12 with no overflow check
when converting it to a year, month and day. The multiplication
overflows for years above about 6.3 quadrillion with 64-bit integers,
or 1.47 million with 32-bit integers, and the resulting month can be
less than 1. The XS implementation uses that month as an index and
reads before the start of its month tables. The pure-Perl
implementation returns wrong dates without the out-of-bounds read.

An attacker who controls the year can cause DateTime to return an
invalid date with no error. The day of year and day of quarter can
include values read from adjacent static data.

Problem types
-------------
- CWE-190 Integer Overflow or Wraparound
- CWE-125 Out-of-bounds Read

Workarounds
-----------
For deployments that cannot upgrade to 1.69, reject years from
untrusted input that are outside the range the application needs.

Solutions
---------
Upgrade to DateTime 1.69 or later.

References
----------
https://github.com/houseabsolute/DateTime.pm/security/advisories/GHSA-25fc-ffxx-q587
https://github.com/houseabsolute/DateTime.pm/commit/f94b394e1050c6480a727871758d7c8552003587.patch
https://metacpan.org/release/DROLSKY/DateTime-1.69/changes

Credits
-------
Michael Stevens, finder

```
