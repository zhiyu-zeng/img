---
title: Email-MIME versions before 1.955 for Perl (11 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1352
source_host: seclists.org
clip_date: 2026-12-27T08:58:26+08:00
trace_id: 2f36d862-99c1-4fa1-9d0c-0a1b20227ff9
content_hash: 8a156083307d50369ecd750b863a6a54e7d8e338cc699a09a7e17a8f83ed6f56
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
notion_page_id: 44375244-d011-810c-8c3f-dceca6074719
ioc:
  cves:
    - CVE-2024-4140
    - CVE-2026-120362
    - CVE-2026-120363
    - CVE-2026-120603
    - CVE-2026-120604
    - CVE-2026-120605
    - CVE-2026-120606
    - CVE-2026-120607
    - CVE-2026-120608
    - CVE-2026-120609
    - CVE-2026-120610
    - CVE-2026-120615
    - CVE-2026-120616
  cwes:
    - CWE-116
    - CWE-1286
    - CWE-1333
    - CWE-436
    - CWE-672
    - CWE-770
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Email-MIME versions before 1.955 for Perl (11 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Sat, 26 Dec 2026 22:30:06 +0000  

* * *

```rust
CVE-2026-120363
  Email::MIME versions from 1.943 before 1.955 for Perl return extra
  addresses from header_str for an encoded display name that contains
  "=?"

CVE-2026-120603
  Email::MIME versions before 1.955 for Perl collapse whitespace in
  folded Content-Type and Content-Disposition headers, hiding message
  parts from filters

CVE-2026-120604
  Email::MIME versions before 1.955 for Perl do not return the content
  of message parts without headers, hiding it from filters

CVE-2026-120605
  Email::MIME versions from 1.943 before 1.955 for Perl report
  malformed addresses as valid when the display name is encoded

CVE-2026-120606
  Email::MIME versions before 1.955 for Perl allow CPU exhaustion via
  long runs of whitespace in header values

CVE-2026-120607
  Email::MIME versions before 1.955 for Perl return a file name
  invented for an earlier message part from the filename method

CVE-2026-120608
  Email::MIME versions before 1.955 for Perl decode RFC 2047 encoded
  words in Content-Type and Content-Transfer-Encoding headers, allowing
  hidden content to pass filters

CVE-2026-120609
  Email::MIME versions before 1.955 for Perl accept any whitespace
  after a multipart boundary, hiding the content of message parts from
  filters

CVE-2026-120610
  Email::MIME versions before 1.955 for Perl allow memory exhaustion
  via large message parts in nested multipart messages

CVE-2026-120615
  Email::MIME versions before 1.955 for Perl do not recognise multipart
  delimiters after a bare carriage return, hiding message parts from
  filters

CVE-2026-120616
  Email::MIME versions from 1.954 before 1.955 for Perl do not apply
  the MAX_PARTS limit to the whole message, allowing memory exhaustion
  via nested multipart messages


========================================================================
CVE-2026-120363                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120363

  Distribution:  Email-MIME
      Versions:  from 1.943 before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions from 1.943 before 1.955 for Perl return extra
addresses from header_str for an encoded display name that contains
"=?"

Description
-----------
Email::MIME versions from 1.943 before 1.955 for Perl return extra
addresses from header_str for an encoded display name that contains
"=?".

Email::MIME parses, builds and modifies MIME messages.

For an address header, header_str decodes the display names and formats
the addresses again with Email::Address::XS. Versions of that module
before 1.06 do not quote a name that contains "=?", so a decoded name
such as "=? <admin () example com>, x" becomes part of the address list.

An attacker who sends a message can add a recipient to a reply or
forwarded message that an application addresses with the returned
value.

Problem types
-------------
- CWE-116 Improper Encoding or Escaping of Output

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/2de785d615ecefdeacd4f98eafddc2f8b59d6b30.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes
https://www.cve.org/CVERecord?id=CVE-2026-120362


========================================================================
CVE-2026-120603                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120603

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl collapse whitespace in
folded Content-Type and Content-Disposition headers, hiding message
parts from filters

Description
-----------
Email::MIME versions before 1.955 for Perl collapse whitespace in
folded Content-Type and Content-Disposition headers, hiding message
parts from filters.

Email::MIME parses, builds and modifies MIME messages.

When a header value continues on a new line, the line break and the
whitespace after it are replaced with one space. Only the line break
should be removed, so a quoted boundary folded at several spaces is
read differently by other mail software.

An attacker can send a message in which a filter based on Email::MIME
does not see an attachment that the recipient's mail software shows.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/4d10b2a805ea238c1a01b7008de3230cb0294299.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120604                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120604

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl do not return the content of
message parts without headers, hiding it from filters

Description
-----------
Email::MIME versions before 1.955 for Perl do not return the content of
message parts without headers, hiding it from filters.

Email::MIME parses, builds and modifies MIME messages.

A part that has no headers begins with a blank line. That line is
removed before the part is parsed, so its content is taken for a header
and the body is empty. as_string still returns the original text of the
message.

An attacker can send a message with text that a filter using walk_parts
does not see and that is still passed on to the recipient.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/d9908a71c142779d2f616e830f42b485579c31ba.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120605                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120605

  Distribution:  Email-MIME
      Versions:  from 1.943 before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions from 1.943 before 1.955 for Perl report malformed
addresses as valid when the display name is encoded

Description
-----------
Email::MIME versions from 1.943 before 1.955 for Perl report malformed
addresses as valid when the display name is encoded.

Email::MIME parses, builds and modifies MIME messages.

Email::Address::XS marks an address that it could not parse cleanly as
invalid. When Email::MIME decodes the display name or comment of the
address and stores the result, the mark is cleared.

An attacker can encode the display name in a malformed From header,
such as one with two addresses, to pass an application's is_valid
check.

Problem types
-------------
- CWE-1286 Improper Validation of Syntactic Correctness of Input

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/5afbff303230909351fab13de02867d2c6f27f97.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120606                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120606

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl allow CPU exhaustion via
long runs of whitespace in header values

Description
-----------
Email::MIME versions before 1.955 for Perl allow CPU exhaustion via
long runs of whitespace in header values.

Email::MIME parses, builds and modifies MIME messages.

Values passed to header_str_set, or to create as header_str, are
checked for trailing whitespace with a pattern that is tried again from
every position in a run of whitespace, in time quadratic in the length
of the run.

An attacker who controls a header value, such as the subject of a
message an application sends or forwards, can keep the process busy for
seconds with tens of kilobytes of spaces.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/ea943fb1e8308a0e8945a115afd6d0b207526bea.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120607                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120607

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl return a file name invented
for an earlier message part from the filename method

Description
-----------
Email::MIME versions before 1.955 for Perl return a file name invented
for an earlier message part from the filename method.

Email::MIME parses, builds and modifies MIME messages.

Names invented by filename(1) are cached under the memory address of
the part and never removed. A later part allocated at the same address
gets the cached name, even if its own headers give a different one.

An attacker can send messages to a long-running filter so that an
attachment is reported with a harmless name instead of its own, for
example with the extension .txt instead of .exe.

Problem types
-------------
- CWE-672 Operation on a Resource after Expiration or Release

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/ff1b4c25e3fbb9f2c264e24123879c76d17e00f5.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120608                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120608

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl decode RFC 2047 encoded
words in Content-Type and Content-Transfer-Encoding headers, allowing
hidden content to pass filters

Description
-----------
Email::MIME versions before 1.955 for Perl decode RFC 2047 encoded
words in Content-Type and Content-Transfer-Encoding headers, allowing
hidden content to pass filters.

Email::MIME parses, builds and modifies MIME messages.

Encoded words are not allowed in these headers. A message is split with
the boundary as written, but when a part is modified the message is
rebuilt with the decoded boundary, and text that was not a delimiter
before can become one. An encoded transfer encoding is also applied to
the body, which other mail software does not do.

An attacker can send a message that contains an additional part after a
filter using walk_parts has modified it.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/df47f063297ca2def15a3a8bc38abe8d3696cbc1.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120609                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120609

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl accept any whitespace after
a multipart boundary, hiding the content of message parts from filters

Description
-----------
Email::MIME versions before 1.955 for Perl accept any whitespace after
a multipart boundary, hiding the content of message parts from filters.

Email::MIME parses, builds and modifies MIME messages.

Only spaces and tabs may follow the boundary on a delimiter line.
Email::MIME also accepts characters such as form feed and vertical tab,
and splits a part at a line that other mail software treats as content.

An attacker can send a message in which a filter based on Email::MIME
does not see the content of an attachment that the recipient's mail
software shows.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/d9908a71c142779d2f616e830f42b485579c31ba.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120610                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120610

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl allow memory exhaustion via
large message parts in nested multipart messages

Description
-----------
Email::MIME versions before 1.955 for Perl allow memory exhaustion via
large message parts in nested multipart messages.

Email::MIME parses, builds and modifies MIME messages.

While a multipart message is parsed, several copies of the text of each
part are kept at every level of nesting. The memory used grows with the
size of the message multiplied by the nesting depth.

An attacker can make an application that parses a message use more than
50 times the size of the message in memory.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/23ee06f640b0bf99a40805d56e57ed24451ad646.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120615                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120615

  Distribution:  Email-MIME
      Versions:  before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions before 1.955 for Perl do not recognise multipart
delimiters after a bare carriage return, hiding message parts from
filters

Description
-----------
Email::MIME versions before 1.955 for Perl do not recognise multipart
delimiters after a bare carriage return, hiding message parts from
filters.

Email::MIME parses, builds and modifies MIME messages.

A bare carriage return is accepted as a line ending in headers, but a
multipart delimiter is only found after a line feed. Other mail
software may split a message at a delimiter that follows a bare
carriage return.

An attacker can send a message in which a filter based on Email::MIME
does not see an attachment that the recipient's mail software may show.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/d9908a71c142779d2f616e830f42b485579c31ba.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes


========================================================================
CVE-2026-120616                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-120616

  Distribution:  Email-MIME
      Versions:  from 1.954 before 1.955
      MetaCPAN:  https://metacpan.org/dist/Email-MIME
      VCS Repo:  https://github.com/rjbs/Email-MIME


Email::MIME versions from 1.954 before 1.955 for Perl do not apply the
MAX_PARTS limit to the whole message, allowing memory exhaustion via
nested multipart messages

Description
-----------
Email::MIME versions from 1.954 before 1.955 for Perl do not apply the
MAX_PARTS limit to the whole message, allowing memory exhaustion via
nested multipart messages.

Email::MIME parses, builds and modifies MIME messages.

The number of parts is counted separately for each branch of nested
parts, so a message with several parts at every level can have far more
parts in total than the limit allows. This is an incomplete fix for
CVE-2024-4140.

An attacker can exhaust the memory and CPU time of an application with
a message of about 1 MB.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Email-MIME 1.955 or later.

References
----------
https://github.com/rjbs/Email-MIME/commit/b001a7a50fd73f692f572c93449a5f5dfa49f642.patch
https://metacpan.org/release/RJBS/Email-MIME-1.955/changes
https://www.cve.org/CVERecord?id=CVE-2024-4140



```
