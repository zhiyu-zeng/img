---
title: "oss-sec: JSON::PP versions before 4.19 for Perl (7 CVEs)"
source: https://seclists.org/oss-sec/2026/q4/1417
source_host: seclists.org
clip_date: 2027-01-01T05:37:21+08:00
trace_id: 46d69351-e9be-4192-9f42-3fd7b3d30510
content_hash: cf4ae4dfaca9ced6d20a89cda0944df593ba089ecb248d8e8d4ed986d03fdc29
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
notion_page_id: 44775244-d011-81fd-bbd4-ea737422fbbc
ioc:
  cves:
    - CVE-2026-118860
    - CVE-2026-118861
    - CVE-2026-118862
    - CVE-2026-118863
    - CVE-2026-118864
    - CVE-2026-160812
    - CVE-2026-160813
  cwes:
    - CWE-116
    - CWE-405
    - CWE-407
    - CWE-436
    - CWE-674
    - CWE-770
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## JSON::PP versions before 4.19 for Perl (7 CVEs)

* * *

*From*: Stig Palmquist <stig () stig io>  
*Date*: Thu, 31 Dec 2026 14:09:42 +0100  

* * *

```rust
CVE-2026-118860
  JSON::PP versions from 3.99_01 before 4.19 for Perl let input
  chunking change the decoded value of top-level numbers in incr_parse

CVE-2026-118861
  JSON::PP versions before 4.19 for Perl allow memory exhaustion by
  encoding exponent notation as full decimal digits under allow_bignum

CVE-2026-118862
  JSON::PP versions from 3.99_01 before 4.19 for Perl allow memory
  exhaustion via nested tagged values under allow_tags in decode

CVE-2026-118863
  JSON::PP versions from 4.07 before 4.19 for Perl allow quadratic CPU
  use on non-ASCII text in decode and incr_parse

CVE-2026-118864
  JSON::PP versions from 2.91_01 before 4.19 for Perl allow memory
  exhaustion by buffering input past max_size after a NUL byte in
  incr_parse

CVE-2026-160812
  JSON::PP versions from 4.08 before 4.19 for Perl drop the digit 0
  written as \u0030 from strings and object keys in decode

CVE-2026-160813
  JSON::PP versions from 3.99_01 before 4.19 for Perl allow JSON
  injection via unencoded FREEZE return values under allow_tags in
  encode


========================================================================
CVE-2026-118860                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118860

  Distribution:  JSON-PP
      Versions:  from 3.99_01 before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.29.8 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions from 3.99_01 before 4.19 for Perl let input chunking
change the decoded value of top-level numbers in incr_parse

Description
-----------
JSON::PP versions from 3.99_01 before 4.19 for Perl let input chunking
change the decoded value of top-level numbers in incr_parse.

allow_nonref is enabled by default and incr_parse inherits it. A
top-level number has no closing delimiter, and the incremental parser
returns it as soon as the buffered input ends. The bytes 12 decode as
one value when read together, but as 1 and then 2 when split across two
reads.

A peer that can influence read boundaries can change how many values a
stream consumer decodes and what they are.

Problem types
-------------
- CWE-436 Interpretation Conflict

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/9ff25d5b9aef56b42299c746c623b05b8952ab80.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.

Credits
-------
Ivan Kolesnyk, reporter


========================================================================
CVE-2026-118861                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118861

  Distribution:  JSON-PP
      Versions:  before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.13.9 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions before 4.19 for Perl allow memory exhaustion by
encoding exponent notation as full decimal digits under allow_bignum

Description
-----------
JSON::PP versions before 4.19 for Perl allow memory exhaustion by
encoding exponent notation as full decimal digits under allow_bignum.

With allow_bignum, a JSON number with a fraction or exponent decodes to
a Math::BigFloat, which stores the exponent separately and so decodes
cheaply. encode writes it in plain decimal form with one digit per unit
of exponent. Nothing bounds the exponent, so the 12-byte text
[1e10000000] encodes to 10 MB.

Untrusted JSON decoded with allow_bignum and encoded again can exhaust
memory.

Problem types
-------------
- CWE-405 Asymmetric Resource Consumption (Amplification)

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/855fa25d7d80a393c5d9b07be23db2c772d8e306.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.

Credits
-------
Ivan Kolesnyk, reporter


========================================================================
CVE-2026-118862                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118862

  Distribution:  JSON-PP
      Versions:  from 3.99_01 before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.29.8 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions from 3.99_01 before 4.19 for Perl allow memory
exhaustion via nested tagged values under allow_tags in decode

Description
-----------
JSON::PP versions from 3.99_01 before 4.19 for Perl allow memory
exhaustion via nested tagged values under allow_tags in decode.

With allow_tags, "(" starts a tagged value. Its tag and value are
decoded recursively, and each can start another tagged value. Unlike
arrays and objects, this nesting is not counted against max_depth.

An attacker can exhaust process memory with a run of "(" bytes, each
costing more than 1 KB, regardless of max_depth.

Problem types
-------------
- CWE-674 Uncontrolled Recursion

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/f7e48c4493599cd035afee38ef2909130e3accd1.patch
https://github.com/makamaka/JSON-PP/commit/dc8463bbc64bafa894be3776df9eb9a5455f6695.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.

Credits
-------
Ivan Kolesnyk, reporter


========================================================================
CVE-2026-118863                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118863

  Distribution:  JSON-PP
      Versions:  from 4.07 before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.35.7 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions from 4.07 before 4.19 for Perl allow quadratic CPU
use on non-ASCII text in decode and incr_parse

Description
-----------
JSON::PP versions from 4.07 before 4.19 for Perl allow quadratic CPU
use on non-ASCII text in decode and incr_parse.

For every non-ASCII character in a string, decode copies the rest of
the input to check that the character is valid UTF-8. With utf8
disabled, incr_parse converts the whole remaining buffer to and from
UTF-8 for each value it returns. In both cases, doubling the input
quadruples the work.

incr_parse is affected from version 4.07, and decode and decode_json
from version 4.08.

An attacker can tie up the process for seconds of CPU time with less
than a megabyte of non-ASCII JSON.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/0e03070ad3de39e92b4ed51c3c956564105b5a51.patch
https://github.com/makamaka/JSON-PP/commit/5643798abf28a31684eecb5be0730eaba83a2564.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.

Credits
-------
Ivan Kolesnyk, reporter


========================================================================
CVE-2026-118864                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-118864

  Distribution:  JSON-PP
      Versions:  from 2.91_01 before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.27.1 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions from 2.91_01 before 4.19 for Perl allow memory
exhaustion by buffering input past max_size after a NUL byte in
incr_parse

Description
-----------
JSON::PP versions from 2.91_01 before 4.19 for Perl allow memory
exhaustion by buffering input past max_size after a NUL byte in
incr_parse.

incr_parse appends each chunk to its buffer and compares max_size with
how far the parser has progressed, not with the buffer length. A NUL
byte inside an array or object stops the parser without an error, so
the input after it is buffered but does not count towards max_size.

A peer streaming data to an incr_parse consumer can exhaust process
memory regardless of max_size.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/75ae69ab463315708360403fb2108fe6e9239758.patch
https://github.com/makamaka/JSON-PP/commit/5c2484e8b3dde12537e43104075f8d887413e953.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.

Credits
-------
Ivan Kolesnyk, reporter


========================================================================
CVE-2026-160812                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160812

  Distribution:  JSON-PP
      Versions:  from 4.08 before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.37.2 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions from 4.08 before 4.19 for Perl drop the digit 0
written as \u0030 from strings and object keys in decode

Description
-----------
JSON::PP versions from 4.08 before 4.19 for Perl drop the digit 0
written as \u0030 from strings and object keys in decode.

decode appends the character for a \uXXXX escape only if that character
is true in Perl. "0" is false, so \u0030 is skipped without an error.
`["1\u0030"]` decodes to "1" instead of "10", and
`{"role":"user","role\u0030":"admin"}` to the single key role with the
value admin.

An attacker can craft JSON that passes a check made with another
decoder and yields different values or keys when JSON::PP decodes it.

Problem types
-------------
- CWE-436 Interpretation Conflict

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/8aa3aa37c845da87a62d09bcaa016ae3441ce613.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.

Credits
-------
Tomohiro Momose, reporter


========================================================================
CVE-2026-160813                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160813

  Distribution:  JSON-PP
      Versions:  from 3.99_01 before 4.19
      MetaCPAN:  https://metacpan.org/dist/JSON-PP
      VCS Repo:  https://github.com/makamaka/JSON-PP

  Distribution:  perl
      Versions:  from 5.29.8 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


JSON::PP versions from 3.99_01 before 4.19 for Perl allow JSON
injection via unencoded FREEZE return values under allow_tags in encode

Description
-----------
JSON::PP versions from 3.99_01 before 4.19 for Perl allow JSON
injection via unencoded FREEZE return values under allow_tags in
encode.

With allow_tags, encode calls an object's FREEZE method and writes the
returned values as the array of a tagged value. They are joined into
the output as they are instead of being encoded as JSON, so a string
such as `0],"role":["admin"` closes the array and adds a key to the
enclosing object.

An attacker who controls a string returned by FREEZE can add or
overwrite keys in the encoded JSON. If the output is decoded with
allow_tags, they can also have THAW called with chosen arguments on any
loaded class that defines it.

Problem types
-------------
- CWE-116 Improper Encoding or Escaping of Output

Workarounds
-----------
Install JSON-PP 4.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to JSON-PP 4.19 or later.

References
----------
https://github.com/makamaka/JSON-PP/commit/76ffa0b1f5237e57433ee05a0ff8576434b1bf2c.patch
https://metacpan.org/release/ISHIGAKI/JSON-PP-4.19/changes

Timeline
--------
- 2026-12-07: Version 4.19 released with fix.


```
