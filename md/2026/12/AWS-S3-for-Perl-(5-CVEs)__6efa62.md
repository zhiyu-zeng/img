---
title: AWS-S3 for Perl (5 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1036
source_host: seclists.org
clip_date: 2026-12-09T04:34:43+08:00
trace_id: d059c7ca-4674-4c9d-b4bb-6f994a2886d4
content_hash: aeba77d8ec0e0d3d4e95b132ae9c3e8b001298a84f347466b0655c357ef59ea2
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
notion_page_id: 43075244-d011-8172-94a8-e90f7ce23d6f
ioc:
  cves:
    - CVE-2026-144514
    - CVE-2026-144515
    - CVE-2026-144516
    - CVE-2026-144517
    - CVE-2026-144518
  cwes:
    - CWE-116
    - CWE-319
    - CWE-706
    - CWE-835
    - CWE-91
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## AWS-S3 for Perl (5 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Tue, 8 Dec 2026 17:48:59 +0000  

* * *

```rust
CVE-2026-144514
  AWS::S3 versions before 3.01 for Perl loop forever listing a bucket
  that holds a key of "0", as FileIterator drops a marker that is false
  in Perl

CVE-2026-144515
  AWS::S3 versions from 0.040 before 0.17, from 0.18 before 3.01 for
  Perl upload a key with a leading slash to a different object than the
  one they read and delete

CVE-2026-144516
  AWS::S3 versions before 3.00 for Perl allow an object key to turn an
  upload into a bucket policy or ACL change, as the key goes into the
  request URL unescaped

CVE-2026-144517
  AWS::S3 versions before 3.00 for Perl send requests and presigned
  URLs over plain HTTP by default

CVE-2026-144518
  AWS::S3 versions before 3.00 for Perl allow an object key to add
  other objects to a delete_multi request, as keys go into the request
  XML unescaped


========================================================================
CVE-2026-144514                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-144514

  Distribution:  AWS-S3
      Versions:  before 3.01
      MetaCPAN:  https://metacpan.org/dist/AWS-S3
      VCS Repo:  https://github.com/leejo/AWS-S3


AWS::S3 versions before 3.01 for Perl loop forever listing a bucket
that holds a key of "0", as FileIterator drops a marker that is false
in Perl

Description
-----------
AWS::S3 versions before 3.01 for Perl loop forever listing a bucket
that holds a key of "0", as FileIterator drops a marker that is false
in Perl.

AWS::S3 is a lightweight interface to Amazon S3.

FileIterator continues a listing from the last key of the previous
page, but sends that key as the marker only when it is true in Perl.
When a page ends with the key "0", the next request carries no marker
and S3 returns the first page again, so the iteration restarts without
end and never reaches the keys after "0".

An attacker who can choose object names in a bucket can make every full
listing of it run forever, issuing one ListObjects request per page.

Problem types
-------------
- CWE-835 Loop with Unreachable Exit Condition

Solutions
---------
Upgrade to AWS-S3 3.01 or later.

References
----------
https://metacpan.org/release/LEEJO/AWS-S3-3.01/changes


========================================================================
CVE-2026-144515                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-144515

  Distribution:  AWS-S3
      Versions:  from 0.040 before 0.17
                 from 0.18 before 3.01
      MetaCPAN:  https://metacpan.org/dist/AWS-S3
      VCS Repo:  https://github.com/leejo/AWS-S3


AWS::S3 versions from 0.040 before 0.17, from 0.18 before 3.01 for Perl
upload a key with a leading slash to a different object than the one
they read and delete

Description
-----------
AWS::S3 versions from 0.040 before 0.17, from 0.18 before 3.01 for Perl
upload a key with a leading slash to a different object than the one
they read and delete.

AWS::S3 is a lightweight interface to Amazon S3.

Requests that read or delete an object drop a leading slash from its
key, so "/report.pdf" addresses the object "report.pdf". The upload
request builds its URL separately and keeps the slash, so it writes the
object "/report.pdf". Since 0.18 the honor_leading_slashes option keeps
the slash on every request, but it is off by default.

In an application that stores uploads under user-chosen names and
checks ownership by name, a user who uploads "/report.pdf" can then
read or delete another user's "report.pdf".

Problem types
-------------
- CWE-706 Use of Incorrectly-Resolved Name or Reference

Solutions
---------
Upgrade to AWS-S3 3.01 or later.

References
----------
https://metacpan.org/release/LEEJO/AWS-S3-3.01/changes


========================================================================
CVE-2026-144516                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-144516

  Distribution:  AWS-S3
      Versions:  before 3.00
      MetaCPAN:  https://metacpan.org/dist/AWS-S3
      VCS Repo:  https://github.com/leejo/AWS-S3


AWS::S3 versions before 3.00 for Perl allow an object key to turn an
upload into a bucket policy or ACL change, as the key goes into the
request URL unescaped

Description
-----------
AWS::S3 versions before 3.00 for Perl allow an object key to turn an
upload into a bucket policy or ACL change, as the key goes into the
request URL unescaped.

AWS::S3 is a lightweight interface to Amazon S3.

The upload request appends the key to its URL as is and signs the
request as parsed, so a "?" in the key starts a query string that
selects another S3 operation. A key of "?policy" sends a signed
PutBucketPolicy carrying the file contents, and "name?acl" writes the
contents as the ACL of the object "name".

An attacker who chooses the name of an uploaded file can replace the
bucket policy, for example to make every object public, or set the ACL
of another object.

Problem types
-------------
- CWE-116 Improper Encoding or Escaping of Output

Solutions
---------
Upgrade to AWS-S3 3.00 or later.

References
----------
https://metacpan.org/release/LEEJO/AWS-S3-3.00/changes


========================================================================
CVE-2026-144517                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-144517

  Distribution:  AWS-S3
      Versions:  before 3.00
      MetaCPAN:  https://metacpan.org/dist/AWS-S3
      VCS Repo:  https://github.com/leejo/AWS-S3


AWS::S3 versions before 3.00 for Perl send requests and presigned URLs
over plain HTTP by default

Description
-----------
AWS::S3 versions before 3.00 for Perl send requests and presigned URLs
over plain HTTP by default.

AWS::S3 is a lightweight interface to Amazon S3.

The secure attribute defaults to false, and every request URL and
presigned URL takes its scheme from it. A client constructed as the
documentation shows, without secure, uses http for everything.

An attacker on the network path can read and modify object contents and
listings, and capture the session token, signed requests and presigned
URLs.

Problem types
-------------
- CWE-319 Cleartext Transmission of Sensitive Information

Workarounds
-----------
For deployments that cannot upgrade to 3.00, pass secure => 1 to
AWS::S3->new.

Solutions
---------
Upgrade to AWS-S3 3.00 or later.

References
----------
https://metacpan.org/release/LEEJO/AWS-S3-3.00/changes


========================================================================
CVE-2026-144518                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-144518

  Distribution:  AWS-S3
      Versions:  before 3.00
      MetaCPAN:  https://metacpan.org/dist/AWS-S3
      VCS Repo:  https://github.com/leejo/AWS-S3


AWS::S3 versions before 3.00 for Perl allow an object key to add other
objects to a delete_multi request, as keys go into the request XML
unescaped

Description
-----------
AWS::S3 versions before 3.00 for Perl allow an object key to add other
objects to a delete_multi request, as keys go into the request XML
unescaped.

AWS::S3 is a lightweight interface to Amazon S3.

delete_multi places each key between Key tags in the Multi-Object
Delete body without XML escaping. A key containing
"</Key></Object><Object><Key>" closes its own entry and opens another
naming an object of its choosing.

An attacker who controls part of a key passed to delete_multi can
delete any object the application's credentials allow, including
objects outside a per-user prefix.

Problem types
-------------
- CWE-91 XML Injection

Solutions
---------
Upgrade to AWS-S3 3.00 or later.

References
----------
https://metacpan.org/release/LEEJO/AWS-S3-3.00/changes

```
