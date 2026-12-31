---
title: "oss-sec: Cpanel-JSON-XS for Perl (23 CVEs)"
source: https://seclists.org/oss-sec/2026/q4/1422
source_host: seclists.org
clip_date: 2027-01-01T05:57:28+08:00
trace_id: b1e987d0-23c3-4b7a-9ae7-2117f7bfad44
content_hash: f39e09fb9d721995362f84baff3675e7a18a8474de9c8541965e4e0fb90d66b7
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
notion_page_id: 44775244-d011-81f0-aba4-f1dc5bbccc21
ioc:
  cves:
    - CVE-2026-110676
    - CVE-2026-110678
    - CVE-2026-110684
    - CVE-2026-110685
    - CVE-2026-130881
    - CVE-2026-130882
    - CVE-2026-130883
    - CVE-2026-131931
    - CVE-2026-131932
    - CVE-2026-131933
    - CVE-2026-131934
    - CVE-2026-131936
    - CVE-2026-131937
    - CVE-2026-134876
    - CVE-2026-134877
    - CVE-2026-134878
    - CVE-2026-134879
    - CVE-2026-163595
    - CVE-2026-163596
    - CVE-2026-163597
    - CVE-2026-163598
    - CVE-2026-163599
    - CVE-2026-163600
    - CVE-2026-163601
    - CVE-2026-163602
    - CVE-2026-163621
    - CVE-2026-163622
  cwes:
    - CWE-125
    - CWE-1287
    - CWE-158
    - CWE-176
    - CWE-190
    - CWE-191
    - CWE-401
    - CWE-405
    - CWE-415
    - CWE-460
    - CWE-684
    - CWE-787
    - CWE-822
    - CWE-835
    - CWE-843
    - CWE-95
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Cpanel-JSON-XS for Perl (23 CVEs)

* * *

*From*: Stig Palmquist <stig () stig io>  
*Date*: Thu, 31 Dec 2026 21:00:16 +0100  

* * *

```bash
CVE-2026-130881
  Cpanel::JSON::XS versions from 3.0103 before 4.82 for Perl read
  outside the incremental buffer when the saved parse position
  underflows in incr_parse

CVE-2026-130882
  Cpanel::JSON::XS versions from 4.13 before 4.82 for Perl write past
  the output buffer when encoding an integer as JSON_TYPE_FLOAT with
  allow_bignum in encode_sv

CVE-2026-130883
  Cpanel::JSON::XS versions from 4.42 before 4.82 for Perl crash when
  encoding a reference to a scalar other than 0 or 1 as JSON_TYPE_BOOL
  in encode_bool

CVE-2026-131931
  Cpanel::JSON::XS versions before 4.82 for Perl negate the most
  negative integer when decoding it in decode_num

CVE-2026-131932
  Cpanel::JSON::XS versions before 4.82 for Perl leak the arrays and
  hashes enclosing an object when a filter callback dies in decode_av
  and decode_hv

CVE-2026-131933
  Cpanel::JSON::XS versions from 4.20 before 4.81 for Perl leak the
  copied keys of a tied hash when a value croaks during canonical
  encoding in encode_hv

CVE-2026-131934
  Cpanel::JSON::XS versions before 4.82 for Perl leak the partial
  string when a string longer than 16384 bytes fails to decode in
  _decode_str

CVE-2026-131936
  Cpanel::JSON::XS versions before 4.84 for Perl allow memory
  exhaustion by encoding exponent notation as full decimal digits under
  allow_bignum with JSON_TYPE_INT or JSON_TYPE_STRING in encode_sv

CVE-2026-131937
  Cpanel::JSON::XS versions before 4.82 for Perl stop returning values
  and buffer all further input after a NUL byte in incr_parse

CVE-2026-134876
  Cpanel::JSON::XS versions from 3.0222 before 4.83 for Perl leak a
  scalar on every decode of input that starts with a UTF-16 or UTF-32
  byte order mark in decode_bom

CVE-2026-134877
  Cpanel::JSON::XS versions from 3.0103 before 4.83 for Perl leak the
  arrays and hashes enclosing a tagged value when its THAW method dies
  in decode_av and decode_hv

CVE-2026-134878
  Cpanel::JSON::XS versions before 4.83 for Perl leak the key of every
  enclosing object member when a filter callback or THAW method dies in
  decode_hv

CVE-2026-134879
  Cpanel::JSON::XS versions from 4.80 before 4.83 for Perl leak a
  string copy or an overloaded object when a stringified value cannot
  be encoded in encode_stringify

CVE-2026-163595
  Cpanel::JSON::XS versions from 4.43 before 4.44 for Perl hang and
  read out of bounds when sorting non-ASCII Latin-1 keys during
  canonical encoding in utf16_cmp

CVE-2026-163596
  Cpanel::JSON::XS versions from 4.80 before 4.84 for Perl accept a
  hash or array for a field declared Str in decode_and_validate

CVE-2026-163597
  Cpanel::JSON::XS versions before 4.84 for Perl return two values in
  list context when decoding input with a UTF-16 or UTF-32 byte order
  mark in decode_bom

CVE-2026-163598
  Cpanel::JSON::XS versions before 4.84 for Perl release
  attacker-chosen pointers from a forged object in DESTROY

CVE-2026-163599
  Cpanel::JSON::XS versions before 4.84 for Perl allow memory
  exhaustion by copying keys on every sort comparison during canonical
  encoding in he_cmp_slow

CVE-2026-163600
  Cpanel::JSON::XS versions before 4.84 for Perl leak the tag of a
  tagged value when decoding its value dies in decode_tag

CVE-2026-163601
  Cpanel::JSON::XS versions before 4.84 for Perl leave a decoder in
  utf8 mode after a document with a byte order mark fails to decode in
  decode_json

CVE-2026-163602
  Cpanel::JSON::XS versions before 4.84 for Perl free a buffer twice
  when appending to incremental text shared with a copy in incr_parse

CVE-2026-163621
  Cpanel::JSON::XS versions from 3.0206 before 3.0223 for Perl execute
  text from a JSON document as Perl code under allow_bignum in
  decode_num

CVE-2026-163622
  Cpanel::JSON::XS versions before 4.84 for Perl produce malformed
  UTF-8 from a string mixing byte escapes with non-ASCII characters
  under binary in _decode_str


========================================================================
CVE-2026-130881                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-130881

  Distribution:  Cpanel-JSON-XS
      Versions:  from 3.0103 before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 3.0103 before 4.82 for Perl read outside
the incremental buffer when the saved parse position underflows in
incr_parse

Description
-----------
Cpanel::JSON::XS versions from 3.0103 before 4.82 for Perl read outside
the incremental buffer when the saved parse position underflows in
incr_parse.

The incremental parser scans ahead for the end of a value and saves
that position. After the value is decoded, the number of bytes the
decoder consumed is subtracted from it. With allow_tags, whitespace
after the closing parenthesis of a tag ends the scan before the tagged
value is complete. With allow_barekey, which relaxed also sets, a
closing bracket or brace in an unquoted key does the same. The decoder
then consumes more than was scanned and the subtraction wraps.

After an incr_parse call in scalar context, incr_skip dies with a
panic, or the next incr_parse reads before the start of the buffer.

Problem types
-------------
- CWE-191 Integer Underflow (Wrap or Wraparound)
- CWE-125 Out-of-bounds Read

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/e04d217a8f8d73770a4e96a97b11564e9f4a04bf.patch
https://github.com/rurban/Cpanel-JSON-XS/commit/bfc4a03b60cdad522aa5dbfff901cecd9710f02c.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-130882                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-130882

  Distribution:  Cpanel-JSON-XS
      Versions:  from 4.13 before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 4.13 before 4.82 for Perl write past the
output buffer when encoding an integer as JSON_TYPE_FLOAT with
allow_bignum in encode_sv

Description
-----------
Cpanel::JSON::XS versions from 4.13 before 4.82 for Perl write past the
output buffer when encoding an integer as JSON_TYPE_FLOAT with
allow_bignum in encode_sv.

With allow_bignum, a value encoded as JSON_TYPE_FLOAT that is not
already a floating-point number is converted with Math::BigFloat. Space
is reserved for its digits and a terminating NUL only. When the digits
contain no "." or exponent, ".0" and a NUL are appended, which can
extend past the end of the heap buffer.

Problem types
-------------
- CWE-787 Out-of-bounds Write

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/03131803fd9115a0fda873393333fe7b6ec5eb84.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-130883                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-130883

  Distribution:  Cpanel-JSON-XS
      Versions:  from 4.42 before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 4.42 before 4.82 for Perl crash when
encoding a reference to a scalar other than 0 or 1 as JSON_TYPE_BOOL in
encode_bool

Description
-----------
Cpanel::JSON::XS versions from 4.42 before 4.82 for Perl crash when
encoding a reference to a scalar other than 0 or 1 as JSON_TYPE_BOOL in
encode_bool.

A reference to a scalar that is neither 0 nor 1 is rejected with an
error. The error message is built from the package of the referenced
scalar without checking that it is blessed. For an unblessed scalar the
field read as the package holds unrelated data, and it is dereferenced.

The process crashes instead of raising an error the caller can catch.

Problem types
-------------
- CWE-843 Access of Resource Using Incompatible Type ('Type Confusion')

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/97a968275cd2dbcab34fa7c0efc3676ac8fdd2ae.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-131931                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-131931

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.82 for Perl negate the most negative
integer when decoding it in decode_num

Description
-----------
Cpanel::JSON::XS versions before 4.82 for Perl negate the most negative
integer when decoding it in decode_num.

A negative integer is parsed as an unsigned magnitude, converted to a
signed integer and negated. For the most negative integer,
-9223372036854775808 with 64-bit integers, the converted value cannot
be negated without signed overflow, which is undefined behaviour in C.

No incorrect result was observed.

Problem types
-------------
- CWE-190 Integer Overflow or Wraparound

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/d4d590566991635471727f84d6a3d97fbf7aac4f.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-131932                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-131932

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.82 for Perl leak the arrays and
hashes enclosing an object when a filter callback dies in decode_av and
decode_hv

Description
-----------
Cpanel::JSON::XS versions before 4.82 for Perl leak the arrays and
hashes enclosing an object when a filter callback dies in decode_av and
decode_hv.

A filter_json_object or filter_json_single_key_object callback runs
when an object has been decoded, while the arrays and hashes around it
are still being decoded. Those containers are referenced only from
local C variables, so a callback that dies skips their release and the
partly decoded document stays allocated.

Each rejected document leaks data of a size the sender chooses, so a
process that catches the error and keeps running exhausts its memory.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/b2778112f72df892550cdf0af1916404cf9cae59.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-131933                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-131933

  Distribution:  Cpanel-JSON-XS
      Versions:  from 4.20 before 4.81
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 4.20 before 4.81 for Perl leak the
copied keys of a tied hash when a value croaks during canonical
encoding in encode_hv

Description
-----------
Cpanel::JSON::XS versions from 4.20 before 4.81 for Perl leak the
copied keys of a tied hash when a value croaks during canonical
encoding in encode_hv.

With canonical, the entries of a tied hash are copied before they are
sorted, and each copy is freed only after its value has been encoded.
When encoding a value croaks, for example in a TO_JSON or FREEZE method
or a "" overload, the copies for the remaining keys are never freed.

A process that catches the error and keeps running leaks memory in
proportion to the number of remaining keys on every failed encode.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.81 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/9ac2de9e05c359c972cc88b331b61b5724c254b3.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.81/changes

Timeline
--------
- 2026-11-09: Version 4.81 released with fix.

Credits
-------
Nikolay Shaplov, remediation developer


========================================================================
CVE-2026-131934                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-131934

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.82 for Perl leak the partial string
when a string longer than 16384 bytes fails to decode in _decode_str

Description
-----------
Cpanel::JSON::XS versions before 4.82 for Perl leak the partial string
when a string longer than 16384 bytes fails to decode in _decode_str.

A string is decoded through a 16384-byte buffer, and a longer one is
accumulated in a new scalar. An error later in the string, such as a
control character, an invalid escape, malformed UTF-8 or the end of
input, returns without freeing that scalar. This happens with default
options.

A process that keeps running after a failed decode retains the string
of each rejected document, with its size chosen by the sender. Repeated
requests exhaust process memory.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/c70fe313d4489101d4acc2dc96a305a44908de77.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-131936                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-131936

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl allow memory exhaustion
by encoding exponent notation as full decimal digits under allow_bignum
with JSON_TYPE_INT or JSON_TYPE_STRING in encode_sv

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl allow memory exhaustion
by encoding exponent notation as full decimal digits under allow_bignum
with JSON_TYPE_INT or JSON_TYPE_STRING in encode_sv.

With allow_bignum, a JSON number with a fraction or exponent decodes to
a Math::BigFloat, which stores the exponent separately and so decodes
cheaply. Encoding it as JSON_TYPE_INT or JSON_TYPE_STRING writes the
plain decimal form with one digit per unit of exponent. The 15-byte
text {"n":1e1000000} encodes to 1000007 bytes. Version 4.80 added a
limit for untyped and JSON_TYPE_FLOAT encoding.

Untrusted JSON decoded with allow_bignum and encoded again with a type
specification can exhaust memory and CPU.

Problem types
-------------
- CWE-405 Asymmetric Resource Consumption (Amplification)

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes
https://www.cve.org/CVERecord?id=CVE-2026-110676

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-131937                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-131937

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.82
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.82 for Perl stop returning values
and buffer all further input after a NUL byte in incr_parse

Description
-----------
Cpanel::JSON::XS versions before 4.82 for Perl stop returning values
and buffer all further input after a NUL byte in incr_parse.

The incremental parser treats a NUL byte as the end of the buffered
input and waits for more. A NUL byte that is followed by more input is
never passed, so every later call stops at the same byte, returns no
value and raises no error. This happens with default options.

All input after the NUL byte is kept in the buffer, so a peer that
sends one NUL byte stalls the parser and can exhaust process memory.

Problem types
-------------
- CWE-158 Improper Neutralization of Null Byte or NUL Character

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.82 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/e2453f2fd39db69abc9596de579f8866784be73b.patch
https://www.cve.org/CVERecord?id=CVE-2026-110678
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.82/changes

Timeline
--------
- 2026-11-16: Version 4.82 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-134876                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-134876

  Distribution:  Cpanel-JSON-XS
      Versions:  from 3.0222 before 4.83
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 3.0222 before 4.83 for Perl leak a
scalar on every decode of input that starts with a UTF-16 or UTF-32
byte order mark in decode_bom

Description
-----------
Cpanel::JSON::XS versions from 3.0222 before 4.83 for Perl leak a
scalar on every decode of input that starts with a UTF-16 or UTF-32
byte order mark in decode_bom.

Input that starts with a UTF-16 or UTF-32 byte order mark is converted
with Encode::decode before it is parsed. The encoding name passed to
Encode::decode is allocated on each call and never freed. This happens
with default options and before parsing, so rejected documents leak as
well.

A process that keeps decoding such input grows its memory with every
call.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.83 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/09e88848d786d65f2e73b428823a7fedc246529f.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.83/changes

Timeline
--------
- 2026-11-23: Version 4.83 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-134877                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-134877

  Distribution:  Cpanel-JSON-XS
      Versions:  from 3.0103 before 4.83
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 3.0103 before 4.83 for Perl leak the
arrays and hashes enclosing a tagged value when its THAW method dies in
decode_av and decode_hv

Description
-----------
Cpanel::JSON::XS versions from 3.0103 before 4.83 for Perl leak the
arrays and hashes enclosing a tagged value when its THAW method dies in
decode_av and decode_hv.

With allow_tags, a tagged value is passed to its class's THAW method
while the arrays and hashes around it are still being decoded. Those
containers are referenced only from local C variables, so a THAW that
dies skips their release and the partly decoded document stays
allocated.

Each rejected document leaks data of a size the sender chooses, so a
process that catches the error and keeps running exhausts its memory.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.83 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/5846ccfb31c17d24e11d964e16d07d1031c36c2e.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.83/changes
https://www.cve.org/CVERecord?id=CVE-2026-110685

Timeline
--------
- 2026-11-23: Version 4.83 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-134878                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-134878

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.83
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.83 for Perl leak the key of every
enclosing object member when a filter callback or THAW method dies in
decode_hv

Description
-----------
Cpanel::JSON::XS versions before 4.83 for Perl leak the key of every
enclosing object member when a filter callback or THAW method dies in
decode_hv.

A quoted key of 24 or more bytes, or one containing a non-ASCII byte or
an escape sequence, is decoded into a new scalar, as is every key under
allow_singlequote. That scalar is held only in a local C variable while
the member's value is decoded. When a filter_json_object or
filter_json_single_key_object callback, or with allow_tags a THAW
method, dies inside that value, the key is never freed.

A process that keeps running after a failed decode retains one key per
enclosing member for each rejected document, with its size chosen by
the sender. Repeated requests exhaust process memory.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.83 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/10070c516060939048f588aeede2e97507eb3683.patch
https://github.com/rurban/Cpanel-JSON-XS/commit/5846ccfb31c17d24e11d964e16d07d1031c36c2e.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.83/changes

Timeline
--------
- 2026-11-23: Version 4.83 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-134879                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-134879

  Distribution:  Cpanel-JSON-XS
      Versions:  from 4.80 before 4.83
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 4.80 before 4.83 for Perl leak a string
copy or an overloaded object when a stringified value cannot be encoded
in encode_stringify

Description
-----------
Cpanel::JSON::XS versions from 4.80 before 4.83 for Perl leak a string
copy or an overloaded object when a stringified value cannot be encoded
in encode_stringify.

encode_stringify writes a value in its string form, for example a
scalar reference under allow_stringify or an object with a "" overload.
It takes a copy of the string, and for an array or hash object an extra
reference to the object, and releases both only after the string is
encoded. Encoding croaks on a string it cannot represent, such as
malformed UTF-8, and skips that release.

Each failed encode retains a string as long as the value, or the object
and everything it references, so repeated failures grow process memory
without bound.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.83 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/51958294011fac4fdf6528be565fd126c290e783.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.83/changes
https://www.cve.org/CVERecord?id=CVE-2026-110684

Timeline
--------
- 2026-11-23: Version 4.83 released with fix.

Credits
-------
Albert Gierlach (rivit), reporter


========================================================================
CVE-2026-163595                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163595

  Distribution:  Cpanel-JSON-XS
      Versions:  from 4.43 before 4.44
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 4.43 before 4.44 for Perl hang and read
out of bounds when sorting non-ASCII Latin-1 keys during canonical
encoding in utf16_cmp

Description
-----------
Cpanel::JSON::XS versions from 4.43 before 4.44 for Perl hang and read
out of bounds when sorting non-ASCII Latin-1 keys during canonical
encoding in utf16_cmp.

With canonical, a hash with any key above U+00FF has all its keys
compared as UTF-8. A decoded key in the range U+0080 to U+00FF is
stored as Latin-1 bytes, which are malformed UTF-8. A malformed
sequence is reported as the largest unsigned length, which the test for
it does not catch, so the cursor moves backwards and the remaining
length grows.

A remote attacker can stall a process that decodes their JSON and
encodes it again with canonical.

Problem types
-------------
- CWE-835 Loop with Unreachable Exit Condition ('Infinite Loop')
- CWE-125 Out-of-bounds Read

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.44 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/c4cf912fdba3cf2650731b1c46846fabbf98f728.patch
https://github.com/rurban/Cpanel-JSON-XS/issues/252
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.44/changes

Timeline
--------
- 2026-09-02: Version 4.44 released with fix.

Credits
-------
Anders Melchiorsen, reporter


========================================================================
CVE-2026-163596                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163596

  Distribution:  Cpanel-JSON-XS
      Versions:  from 4.80 before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 4.80 before 4.84 for Perl accept a hash
or array for a field declared Str in decode_and_validate

Description
-----------
Cpanel::JSON::XS versions from 4.80 before 4.84 for Perl accept a hash
or array for a field declared Str in decode_and_validate.

decode_and_validate checks the decoded structure against a schema. For
a scalar field, a value that is a reference is classified as a string,
so a nested object or array passes a field declared Str. Int and Bool
fields reject it.

Example:

  my $json = Cpanel::JSON::XS->new;
  $json->decode_and_validate(
    '{ "name": { "$ne": "" } }', { name => 'Str' });
  # returns { name => { '$ne' => '' } }, should die

A remote attacker can pass a hash or array through validation into code
that expects a string.

Problem types
-------------
- CWE-1287 Improper Validation of Specified Type of Input

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163597                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163597

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl return two values in
list context when decoding input with a UTF-16 or UTF-32 byte order
mark in decode_bom

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl return two values in
list context when decoding input with a UTF-16 or UTF-32 byte order
mark in decode_bom.

Input that starts with a UTF-16 or UTF-32 byte order mark is converted
with Encode::decode before it is parsed. The converted text is left on
the Perl stack, so in list context decode_json, decode and
decode_prefix return it ahead of the decoded value. This happens with
default options.

Example:

  my $body = Encode::encode("UTF-16", '{"role":"admin"}');
  handle(decode_json($body), $user);
  # handle() gets three arguments, not two, and the
  # decoded hash arrives in place of $user

Every later argument of the enclosing call shifts by one, so data from
the sender takes the place of the next argument.

Problem types
-------------
- CWE-684 Incorrect Provision of Specified Functionality

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163598                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163598

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl release attacker-chosen
pointers from a forged object in DESTROY

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl release attacker-chosen
pointers from a forged object in DESTROY.

A Cpanel::JSON::XS object is a blessed scalar holding a C struct.
Methods accept any scalar blessed into the class as that struct, at
most checking a magic number stored in the same bytes. DESTROY then
releases pointers read from it. Storable and Sereal recreate a blessed
scalar from serialized bytes, and DESTROY runs when the result goes out
of scope.

An attacker whose data is deserialized with Storable or Sereal in a
process that has loaded Cpanel::JSON::XS can crash it, and may corrupt
memory.

Problem types
-------------
- CWE-822 Untrusted Pointer Dereference

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163599                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163599

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl allow memory exhaustion
by copying keys on every sort comparison during canonical encoding in
he_cmp_slow

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl allow memory exhaustion
by copying keys on every sort comparison during canonical encoding in
he_cmp_slow.

With canonical, a hash with a UTF-8 key, such as any decoded key above
U+00FF, has both keys copied into temporary scalars on every sort
comparison. The copies are freed only after the sort. A decoded 2.6 MB
document of 200000 short keys and one such key takes 506 MB to encode.

Untrusted JSON decoded and encoded again with canonical can exhaust
memory.

Problem types
-------------
- CWE-405 Asymmetric Resource Consumption (Amplification)

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163600                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163600

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl leak the tag of a tagged
value when decoding its value dies in decode_tag

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl leak the tag of a tagged
value when decoding its value dies in decode_tag.

With allow_tags, a tag is decoded first and held only in a local C
variable while its value is decoded. When decoding the value dies, for
example in the THAW method of a nested tagged value, the tag is never
freed. Version 4.80 added the release for a tag whose own THAW method
dies.

A tag can be any JSON string, so each rejected document leaks data of a
size the sender chooses, and a process that catches the error and keeps
running exhausts its memory.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes
https://www.cve.org/CVERecord?id=CVE-2026-110685

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163601                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163601

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl leave a decoder in utf8
mode after a document with a byte order mark fails to decode in
decode_json

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl leave a decoder in utf8
mode after a document with a byte order mark fails to decode in
decode_json.

A byte order mark at the start of the input turns on utf8 on the
decoder for that call, and it is turned off again only when decoding
succeeds. A document that fails after the mark leaves a decoder created
without utf8 expecting UTF-8 octets on every later call. This happens
with default options.

Example:

  my $json = Cpanel::JSON::XS->new;
  eval { $json->decode("\xEF\xBB\xBF{") };  # fails
  $json->decode(qq(["Z\x{FC}rich"]));
  # dies with a malformed UTF-8 error, should decode

A remote attacker can send one such document to make a shared decoder
reject later input with non-ASCII characters.

Problem types
-------------
- CWE-460 Improper Cleanup on Thrown Exception

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163602                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163602

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl free a buffer twice when
appending to incremental text shared with a copy in incr_parse

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl free a buffer twice when
appending to incremental text shared with a copy in incr_parse.

On Perl 5.20 and later, copying the value of incr_text shares the
parser's buffer copy-on-write. New input is appended to that buffer in
place, without first taking a private copy. When the terminating NUL
lands on the last byte of the buffer it overwrites the copy-on-write
reference count, and the buffer is freed twice.

A sender who controls the length of the appended input may corrupt the
heap of a process that keeps a copy of incr_text.

Problem types
-------------
- CWE-415 Double Free

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


========================================================================
CVE-2026-163621                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163621

  Distribution:  Cpanel-JSON-XS
      Versions:  from 3.0206 before 3.0223
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions from 3.0206 before 3.0223 for Perl execute
text from a JSON document as Perl code under allow_bignum in decode_num

Description
-----------
Cpanel::JSON::XS versions from 3.0206 before 3.0223 for Perl execute
text from a JSON document as Perl code under allow_bignum in
decode_num.

With allow_bignum, a number with a fraction or exponent, or an integer
too long for a native type, becomes a Math::BigFloat or Math::BigInt
through an evaluated Perl statement. The statement takes the input from
the number to the end of the document, not the number alone. A JSON
string later in the document can close its string literal, and the text
after that is compiled as Perl.

A remote attacker can execute arbitrary Perl code in a process that
decodes their JSON with allow_bignum.

Problem types
-------------
- CWE-95 Improper Neutralization of Directives in Dynamically Evaluated
  Code ('Eval Injection')

Solutions
---------
Upgrade to Cpanel-JSON-XS 3.0223 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/6c20c8106bc76162cf84347771e7d357813fe7a6.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-3.0223/changes

Timeline
--------
- 2016-11-16: Version 3.0223 released with fix.


========================================================================
CVE-2026-163622                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-163622

  Distribution:  Cpanel-JSON-XS
      Versions:  before 4.84
      MetaCPAN:  https://metacpan.org/dist/Cpanel-JSON-XS
      VCS Repo:  https://github.com/rurban/Cpanel-JSON-XS


Cpanel::JSON::XS versions before 4.84 for Perl produce malformed UTF-8
from a string mixing byte escapes with non-ASCII characters under
binary in _decode_str

Description
-----------
Cpanel::JSON::XS versions before 4.84 for Perl produce malformed UTF-8
from a string mixing byte escapes with non-ASCII characters under
binary in _decode_str.

With binary, a \xHH or octal escape is decoded to a single raw byte.
When the same string also contains a non-ASCII character, the result is
flagged as UTF-8, so an escaped byte above 0x7f becomes an invalid
sequence in it.

Encoding the decoded data again without binary dies with a malformed
UTF-8 error.

Problem types
-------------
- CWE-176 Improper Handling of Unicode Encoding

Solutions
---------
Upgrade to Cpanel-JSON-XS 4.84 or later.

References
----------
https://github.com/rurban/Cpanel-JSON-XS/commit/0a8315374b2df2253d1eb26634e9b272bb2dfca8.patch
https://metacpan.org/release/RURBAN/Cpanel-JSON-XS-4.84/changes

Timeline
--------
- 2026-12-12: Version 4.84 released with fix.


```
