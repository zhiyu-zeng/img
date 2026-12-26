---
title: MIME-Lite versions before 3.039 for Perl (4 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1342
source_host: seclists.org
clip_date: 2026-12-27T02:21:09+08:00
trace_id: 04ec2556-fe32-4ae2-af2d-f5221de0d6c7
content_hash: f8a9c9c29c779e802d95db1d6284d6c83208de449d75b2dee0bfd85d997b77d8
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
notion_page_id: 44275244-d011-81b4-b48f-d96c0e5dffe4
ioc:
  cves:
    - CVE-2026-118506
    - CVE-2026-118507
    - CVE-2026-118508
    - CVE-2026-118509
  cwes:
    - CWE-340
    - CWE-436
    - CWE-624
    - CWE-93
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## MIME-Lite versions before 3.039 for Perl (4 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Sat, 26 Dec 2026 15:24:30 +0000  

* * *

```rust
CVE-2026-118506
  MIME::Lite versions before 3.039 for Perl allow text in a message
  part to add MIME parts via a predictable multipart boundary

CVE-2026-118507
  MIME::Lite versions before 3.039 for Perl allow header injection via
  line breaks in MIME attributes such as Filename and Type

CVE-2026-118508
  MIME::Lite versions before 3.039 for Perl allow CPU exhaustion via a
  Type without a slash matched as a regular expression

CVE-2026-118509
  MIME::Lite versions before 3.039 for Perl send mail to an address
  hidden in a quoted display name when Mail::Address is not used


========================================================================
CVE-2026-118506                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118506

  Distribution:  MIME-Lite
      Versions:  before 3.039
      MetaCPAN:  https://metacpan.org/dist/MIME-Lite
      VCS Repo:  https://github.com/rjbs/MIME-Lite


MIME::Lite versions before 3.039 for Perl allow text in a message part
to add MIME parts via a predictable multipart boundary

Description
-----------
MIME::Lite versions before 3.039 for Perl allow text in a message part
to add MIME parts via a predictable multipart boundary.

MIME::Lite is a low-calorie MIME generator.

gen_boundary builds the boundary from the time in seconds, the process
id and a counter, so each message from a process that sends several
reveals the boundaries of the next ones. A text/plain part with no
Encoding is written unencoded, and nothing checks its content for the
boundary.

An attacker who supplies the text of a part, such as through a contact
form, and has seen an earlier message from the application can end that
part and add parts of their own, such as an HTML body or an attachment.

Problem types
-------------
- CWE-340 Generation of Predictable Numbers or Identifiers

Solutions
---------
Upgrade to MIME-Lite 3.039 or later.

References
----------
https://metacpan.org/release/RJBS/MIME-Lite-3.039/changes
https://github.com/rjbs/MIME-Lite/commit/5c23371b29ce20e33f0d7abd3711ed5dcc7da352.patch


========================================================================
CVE-2026-118507                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118507

  Distribution:  MIME-Lite
      Versions:  before 3.039
      MetaCPAN:  https://metacpan.org/dist/MIME-Lite
      VCS Repo:  https://github.com/rjbs/MIME-Lite


MIME::Lite versions before 3.039 for Perl allow header injection via
line breaks in MIME attributes such as Filename and Type

Description
-----------
MIME::Lite versions before 3.039 for Perl allow header injection via
line breaks in MIME attributes such as Filename and Type.

MIME::Lite is a low-calorie MIME generator.

The CR and LF strip in fields is `tr/\r\n//` without the d modifier,
which counts the characters and removes none. A line break in the
Filename, Type, Id or Disposition of a message or part starts a new
header line, and a blank line ends the header.

An attacker who chooses one of these values, such as the name of an
uploaded file, can add headers to the message. With sendmail -t, the
default on Unix, an injected Bcc header adds a recipient.

Problem types
-------------
- CWE-93 Improper Neutralization of CRLF Sequences

Solutions
---------
Upgrade to MIME-Lite 3.039 or later.

References
----------
https://metacpan.org/release/RJBS/MIME-Lite-3.039/changes
https://github.com/rjbs/MIME-Lite/commit/d5de92413cccf03acc2937c8d8e9dccc76b16a07.patch


========================================================================
CVE-2026-118508                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118508

  Distribution:  MIME-Lite
      Versions:  before 3.039
      MetaCPAN:  https://metacpan.org/dist/MIME-Lite
      VCS Repo:  https://github.com/rjbs/MIME-Lite


MIME::Lite versions before 3.039 for Perl allow CPU exhaustion via a
Type without a slash matched as a regular expression

Description
-----------
MIME::Lite versions before 3.039 for Perl allow CPU exhaustion via a
Type without a slash matched as a regular expression.

MIME::Lite is a low-calorie MIME generator.

When MIME::Types is installed and a message or part has no Encoding,
suggest_encoding passes its Type to MIME::Types::by_mediatype, which
matches a value without "/" as a regular expression against every known
type. A 15-byte Type such as `(.*.*.*.*)\d{9}` backtracks for seconds,
and an invalid one such as `x(` fails to compile.

A remote attacker can exhaust CPU, or make new and attach die, in any
application that passes an untrusted content type as Type.

Problem types
-------------
- CWE-624 Executable Regular Expression Error

Solutions
---------
Upgrade to MIME-Lite 3.039 or later.

References
----------
https://metacpan.org/release/RJBS/MIME-Lite-3.039/changes
https://github.com/rjbs/MIME-Lite/commit/0c051a2d423f78a24cf19e2fa4cc7eafc6193bc3.patch


========================================================================
CVE-2026-118509                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118509

  Distribution:  MIME-Lite
      Versions:  before 3.039
      MetaCPAN:  https://metacpan.org/dist/MIME-Lite
      VCS Repo:  https://github.com/rjbs/MIME-Lite


MIME::Lite versions before 3.039 for Perl send mail to an address
hidden in a quoted display name when Mail::Address is not used

Description
-----------
MIME::Lite versions before 3.039 for Perl send mail to an address
hidden in a quoted display name when Mail::Address is not used.

MIME::Lite is a low-calorie MIME generator.

When Mail::Address is not installed or $MIME::Lite::PARANOID is set, a
built-in parser extracts the envelope addresses for send_by_smtp and
send_by_smtp_simple, and the sender for sendmail -f. It takes the first
<...> in each address, including one inside a quoted display name. A
header such as "<attacker () example com>" <alice () example org> names
alice () example org, but the message is sent to attacker () example com.

An attacker who chooses the display name of an address, such as in a
sign-up form, can receive mail meant for that address. Mail clients
show only the intended recipient.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to MIME-Lite 3.039 or later.

References
----------
https://metacpan.org/release/RJBS/MIME-Lite-3.039/changes
https://github.com/rjbs/MIME-Lite/commit/e1b68b1b096b1a87120630025dc855f89bbd737b.patch

```
