---
title: CryptX versions before 0.092_001 for Perl (2 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1290
source_host: seclists.org
clip_date: 2026-12-24T08:22:58+08:00
trace_id: 94d8962a-658b-46d9-ae52-9a64ae52de42
content_hash: 37d67c1e0812e42c508c4f642492d3f994247d51c26f4d700963fc0c61c1af11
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
notion_page_id: 44075244-d011-811e-8149-f7476f6cd622
ioc:
  cves:
    - CVE-2026-151777
    - CVE-2026-156512
  cwes:
    - CWE-1395
    - CWE-407
    - CWE-770
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## CryptX versions before 0.092_001 for Perl (2 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Wed, 23 Dec 2026 00:12:58 +0000  

* * *

```sql
CVE-2026-151777
  CryptX versions before 0.092_001 for Perl allow CPU exhaustion via an
  RSA public key modulus with all-ones low digits in Crypt::PK::RSA
  verify_message

CVE-2026-156512
  CryptX versions before 0.092_001 for Perl allow CPU exhaustion via an
  oversized RSA modulus in a DER, PEM or certificate key in
  Crypt::PK::RSA import_key


========================================================================
CVE-2026-151777                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151777

  Distribution:  CryptX
      Versions:  before 0.092_001
      MetaCPAN:  https://metacpan.org/dist/CryptX
      VCS Repo:  https://github.com/DCIT/perl-CryptX


CryptX versions before 0.092_001 for Perl allow CPU exhaustion via an
RSA public key modulus with all-ones low digits in Crypt::PK::RSA
verify_message

Description
-----------
CryptX versions before 0.092_001 for Perl allow CPU exhaustion via an
RSA public key modulus with all-ones low digits in Crypt::PK::RSA
verify_message.

Crypt::PK::RSA provides RSA public key cryptography.

The bundled libtommath picks a reduction method for modular
exponentiation from the form of the modulus. The method meant for a
modulus just below a power of two is picked whenever at least half of
the modulus digits are all ones, wherever they sit. When they are the
low digits, each pass of that reduction removes about one bit, so a
reduction takes about as many multiplications as the modulus has bits.
Nothing checks the form of an imported modulus.

An attacker who can supply an RSA public key, even one with a 4096-bit
modulus, can make each signature verification with it take seconds of
CPU time.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity
- CWE-1395 Dependency on Vulnerable Third-Party Component

Solutions
---------
Upgrade to CryptX 0.093 or later.

References
----------
https://github.com/DCIT/perl-CryptX/commit/2e10f81c31e9286847ed868c63925102f1a0a133.patch
https://github.com/DCIT/perl-CryptX/security/advisories/GHSA-6m3v-rfwh-943h
https://github.com/libtom/libtommath/pull/628
https://metacpan.org/release/MIK/CryptX-0.093/changes


========================================================================
CVE-2026-156512                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156512

  Distribution:  CryptX
      Versions:  before 0.092_001
      MetaCPAN:  https://metacpan.org/dist/CryptX
      VCS Repo:  https://github.com/DCIT/perl-CryptX


CryptX versions before 0.092_001 for Perl allow CPU exhaustion via an
oversized RSA modulus in a DER, PEM or certificate key in
Crypt::PK::RSA import_key

Description
-----------
CryptX versions before 0.092_001 for Perl allow CPU exhaustion via an
oversized RSA modulus in a DER, PEM or certificate key in
Crypt::PK::RSA import_key.

Crypt::PK::RSA provides RSA public key cryptography.

A key given as a hash of hex strings or a JWK has its modulus limited
to 1024 bytes. A key imported from DER, PEM or an X.509 certificate has
no limit on its modulus. It is accepted, and each later public key
operation takes time that grows with the modulus size.

An attacker who can supply an RSA public key in one of these formats
can make each signature verification with it take seconds of CPU time.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to CryptX 0.093 or later.

References
----------
https://github.com/DCIT/perl-CryptX/commit/547897d754f0561ac073c7c72d92d03af96bddd8.patch
https://github.com/DCIT/perl-CryptX/security/advisories/GHSA-9cj3-4h27-hvjx
https://metacpan.org/release/MIK/CryptX-0.093/changes

```
