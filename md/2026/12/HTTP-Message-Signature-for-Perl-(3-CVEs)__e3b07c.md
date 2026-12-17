---
title: HTTP-Message-Signature for Perl (3 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1223
source_host: seclists.org
clip_date: 2026-12-17T08:16:47+08:00
trace_id: 8842f584-b209-459b-9a54-c7ec366bfaf4
content_hash: eaa80152dfdf952d6ab409727f8a2ce9aed7456835d120c7bc2bc71d7c3cfea3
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
notion_page_id: 43975244-d011-814c-8b17-d232295924bd
ioc:
  cves:
    - CVE-2026-147788
    - CVE-2026-154239
    - CVE-2026-154240
    - CVE-2026-154241
  cwes:
    - CWE-117
    - CWE-294
    - CWE-488
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## HTTP-Message-Signature for Perl (3 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Wed, 16 Dec 2026 22:19:09 +0000  

* * *

```rust
CVE-2026-154239
  HTTP::Message::Signature versions from 0.1.0 before 0.2.4 for Perl
  let one request choose the signature label verified for later
  requests that share an options hash

CVE-2026-154240
  HTTP::Message::Signature versions from 0.0.3 before 0.2.4 for Perl
  include unescaped component names from the Signature-Input header in
  error messages

CVE-2026-154241
  HTTP::Message::Signature versions from 0.2.1 before 0.2.4 for Perl
  accept an expired signature when its label is not the first in the
  Signature-Input header


========================================================================
CVE-2026-154239                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-154239

  Distribution:  HTTP-Message-Signature
      Versions:  from 0.1.0 before 0.2.4
      MetaCPAN:  https://metacpan.org/dist/HTTP-Message-Signature
      VCS Repo: https://github.com/robrwo/perl-HTTP-Message-Signature


HTTP::Message::Signature versions from 0.1.0 before 0.2.4 for Perl let
one request choose the signature label verified for later requests that
share an options hash

Description
-----------
HTTP::Message::Signature versions from 0.1.0 before 0.2.4 for Perl let
one request choose the signature label verified for later requests that
share an options hash.

HTTP::Message::Signature verifies HTTP Message Signatures (RFC 9421).

When the options hash passed to verify or check_signature has no label,
the first label in the request's Signature-Input header is written into
it. An application that reuses one hash across requests checks every
later request against the stored label.

A remote client without a valid signature can set the stored label so
that validly signed requests from other clients are refused.

Problem types
-------------
- CWE-488 Exposure of Data Element to Wrong Session

Solutions
---------
Upgrade to HTTP-Message-Signature v0.2.4 or later.

References
----------
https://github.com/robrwo/perl-HTTP-Message-Signature/commit/3a267d3b600806010f2f55eced9c3456afd412e3.patch
https://metacpan.org/release/RRWO/HTTP-Message-Signature-v0.2.4/changes


========================================================================
CVE-2026-154240                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-154240

  Distribution:  HTTP-Message-Signature
      Versions:  from 0.0.3 before 0.2.4
      MetaCPAN:  https://metacpan.org/dist/HTTP-Message-Signature
      VCS Repo: https://github.com/robrwo/perl-HTTP-Message-Signature


HTTP::Message::Signature versions from 0.0.3 before 0.2.4 for Perl
include unescaped component names from the Signature-Input header in
error messages

Description
-----------
HTTP::Message::Signature versions from 0.0.3 before 0.2.4 for Perl
include unescaped component names from the Signature-Input header in
error messages.

HTTP::Message::Signature verifies HTTP Message Signatures (RFC 9421).

Covered component names are not required to be strings or tokens, so a
client can send one as a byte sequence containing newlines or other
control characters. The name appears unescaped in error messages, such
as the one for an unsupported component, which are raised before the
signature is checked.

This is an incomplete fix for CVE-2026-147788, which escaped key ids
and query parameter names in version 0.2.1.

A remote client without a valid signature can insert misleading text
into logs that record these errors.

Problem types
-------------
- CWE-117 Improper Output Neutralization for Logs

Solutions
---------
Upgrade to HTTP-Message-Signature v0.2.4 or later.

References
----------
https://github.com/robrwo/perl-HTTP-Message-Signature/commit/a74e5a55be81c7854648ba9eebbd3812ba7668af.patch
https://metacpan.org/release/RRWO/HTTP-Message-Signature-v0.2.4/changes
https://www.cve.org/CVERecord?id=CVE-2026-147788


========================================================================
CVE-2026-154241                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-154241

  Distribution:  HTTP-Message-Signature
      Versions:  from 0.2.1 before 0.2.4
      MetaCPAN:  https://metacpan.org/dist/HTTP-Message-Signature
      VCS Repo: https://github.com/robrwo/perl-HTTP-Message-Signature


HTTP::Message::Signature versions from 0.2.1 before 0.2.4 for Perl
accept an expired signature when its label is not the first in the
Signature-Input header

Description
-----------
HTTP::Message::Signature versions from 0.2.1 before 0.2.4 for Perl
accept an expired signature when its label is not the first in the
Signature-Input header.

HTTP::Message::Signature verifies HTTP Message Signatures (RFC 9421).

check_signature reads the expires parameter from the first
Signature-Input member, not from the member for the label being
verified. A client can place a member without an expires parameter in
front of an expired signature, and the expiry test passes.

An attacker holding a captured signed request can replay it after its
signature has expired.

Problem types
-------------
- CWE-294 Authentication Bypass by Capture-replay

Solutions
---------
Upgrade to HTTP-Message-Signature v0.2.4 or later.

References
----------
https://github.com/robrwo/perl-HTTP-Message-Signature/commit/7724cc1d4c250224cd8083b0afa8ad2d2ca1a277.patch
https://metacpan.org/release/RRWO/HTTP-Message-Signature-v0.2.4/changes

```
