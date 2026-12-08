---
title: Text-Minify-XS versions before 0.7.10 for Perl (2 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1020
source_host: seclists.org
clip_date: 2026-12-08T10:50:35+08:00
trace_id: 4c5eca85-cb46-4653-ac06-eacdf33f75e5
content_hash: 77659f7c0af5f3596477c19df211e119abf039d0e7e8581839eb808355539cc2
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
notion_page_id: 43075244-d011-8143-8d6f-f752dcd57c47
ioc:
  cves:
    - CVE-2026-136756
    - CVE-2026-145760
    - CVE-2026-7040
  cwes:
    - CWE-122
    - CWE-843
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Text-Minify-XS versions before 0.7.10 for Perl (2 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Sun, 6 Dec 2026 11:10:04 +0000  

* * *

```sql
CVE-2026-136756
  Text::Minify::XS versions from 0.3.0 before 0.7.10 for Perl have a
  heap buffer overflow in minify on malformed UTF-8 when utf8 warnings
  are disabled

CVE-2026-145760
  Text::Minify::XS versions before 0.7.10 for Perl terminate the
  process when minify is called with a number or a reference

========================================================================
CVE-2026-136756                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-136756

  Distribution:  Text-Minify-XS
      Versions:  from 0.3.0 before 0.7.10
      MetaCPAN:  https://metacpan.org/dist/Text-Minify-XS
      VCS Repo:  https://github.com/robrwo/Text-Minify-XS


Text::Minify::XS versions from 0.3.0 before 0.7.10 for Perl have a heap
buffer overflow in minify on malformed UTF-8 when utf8 warnings are
disabled

Description
-----------
Text::Minify::XS versions from 0.3.0 before 0.7.10 for Perl have a heap
buffer overflow in minify on malformed UTF-8 when utf8 warnings are
disabled.

Text::Minify::XS removes indentation and trailing whitespace from
multi-line text.

With utf8 warnings disabled in the calling scope, a malformed byte
decodes to a replacement character that takes more bytes to encode than
were read, overflowing the output buffer, which is sized to the input.
minify_utf8 is an alias for minify.

The fix for CVE-2026-7040 in version 0.7.8 rejects malformed UTF-8 only
when perl reports a decoding error, which it does only when utf8
warnings are enabled.

An application that minifies untrusted text with utf8 warnings
disabled, for example under "no warnings", allows heap corruption and a
crash.

Problem types
-------------
- CWE-122 Heap-based Buffer Overflow

Workarounds
-----------
For deployments that cannot upgrade, check that input is well-formed
UTF-8 before passing it to minify or minify_utf8.

Solutions
---------
Upgrade to Text-Minify-XS v0.7.10 or later.

References
----------
https://github.com/robrwo/Text-Minify-XS/commit/49b8ace258f2089547e0e3c4ef343477b6a1910a.patch
https://metacpan.org/release/RRWO/Text-Minify-XS-v0.7.10/changes
https://www.cve.org/CVERecord?id=CVE-2026-7040

========================================================================
CVE-2026-145760                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-145760

  Distribution:  Text-Minify-XS
      Versions:  before 0.7.10
      MetaCPAN:  https://metacpan.org/dist/Text-Minify-XS
      VCS Repo:  https://github.com/robrwo/Text-Minify-XS


Text::Minify::XS versions before 0.7.10 for Perl terminate the process
when minify is called with a number or a reference

Description
-----------
Text::Minify::XS versions before 0.7.10 for Perl terminate the process
when minify is called with a number or a reference.

Text::Minify::XS removes indentation and trailing whitespace from
multi-line text.

minify and minify_ascii read the argument's string buffer directly,
without converting a number or reference first. For such an argument
the pointer and length are meaningless, and the call exits with an "Out
of memory" error, or crashes, which eval cannot catch. minify_utf8 is
an alias for minify.

An attacker who can send a number or a JSON boolean where an
application expects a string, for example in a JSON request body passed
to minify, can terminate the process.

Problem types
-------------
- CWE-843 Access of Resource Using Incompatible Type

Workarounds
-----------
For deployments that cannot upgrade, convert the argument to a string
before calling minify, minify_utf8 or minify_ascii, for example
minify("$text").

Solutions
---------
Upgrade to Text-Minify-XS v0.7.10 or later.

References
----------
https://github.com/robrwo/Text-Minify-XS/commit/3459af7081e697cd0149845038be22b3194f674f.patch
https://metacpan.org/release/RRWO/Text-Minify-XS-v0.7.10/changes

```
