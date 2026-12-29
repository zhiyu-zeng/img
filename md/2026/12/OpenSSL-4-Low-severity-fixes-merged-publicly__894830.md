---
title: "OpenSSL: 4 Low severity fixes merged publicly"
source: https://seclists.org/oss-sec/2026/q4/1387
source_host: seclists.org
clip_date: 2026-12-30T03:35:28+08:00
trace_id: 43b8e01a-7fc5-4d15-83e3-3c4eee943ac3
content_hash: e4a8df73b81c1adc8f0e87997eea46f2dd3966880b6d4dd63905ce248cae6692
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
notion_page_id: 44575244-d011-8118-889a-d3e89991c351
ioc:
  cves:
    - CVE-2026-107495
    - CVE-2026-133887
    - CVE-2026-136763
    - CVE-2026-72896
  cwes:
    - CWE-295
    - CWE-323
    - CWE-354
    - CWE-476
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## OpenSSL: 4 Low severity fixes merged publicly

* * *

*From*: Tomas Mraz <tomas () openssl org>  
*Date*: Tue, 29 Dec 2026 20:06:19 +0100  

* * *

```sql
OpenSSL Security Advisory [29th December 2026]
==============================================

The issues listed below have been fixed in the public openssl/openssl
repository on GitHub. Releases containing these fixes are scheduled
for 26th January 2027.

Nonce Truncation in Provider CCM Ciphers After Post-Key Parameter Changes (CVE-2026-72896)
==========================================================================================

Severity: Low

Issue summary: An application that installs a CCM key before setting the IV
length, tag length or L value may have its nonce silently truncated, so that
distinct nonces produce identical ciphertext and tag.

Impact summary: An attacker who observes the resulting ciphertexts and knows
or guesses one plaintext can recover the other plaintext, because the reused
keystream reduces to a two-time pad. Applications that set the CCM parameters
before installing the key are not exposed.

CWE: CWE-323: Reusing a Nonce, Key Pair in Encryption.

Description: The provider CCM implementations for AES, ARIA and SM4 let an
application set the IV length, tag length and L value with
EVP_CIPHER_CTX_ctrl() before it supplies the nonce. When an application
changes these parameters after the key has been installed, only the provider's
copy is updated. The raw CCM state keeps the values that were baked in at key
installation, so the nonce is silently truncated to 14 - L bytes and every
call still returns success.

Only applications that install the key first and configure the parameters
afterwards are exposed; setting the parameters before the key, as the
documentation's examples do, is not affected. OpenSSL's TLS implementation
configures the CCM parameters before key installation and never reaches the
vulnerable path. The tag length and L controls follow the same pattern.

Two nonces that differ only in the discarded bytes then yield identical
ciphertext and tag, and an attacker who observes both messages and knows one
plaintext recovers the other. The severity is limited because the flaw depends
on the application's call ordering and cannot be reached through TLS.

FIPS impact: yes
The FIPS modules in 4.1, 4.0, 3.5, 3.1 and 3.0 are affected by this issue
because the AES-CCM is a FIPS approved algorithm and the issue lies within
the FIPS module boundary.

OpenSSL 4.1, 4.0, 3.5 and 3.0 are vulnerable to this issue.

OpenSSL 1.1.1 and 1.0.2 are not affected by this issue.

OpenSSL 4.1 users should upgrade to OpenSSL 4.1.2.
OpenSSL 4.0 users should upgrade to OpenSSL 4.0.5.
OpenSSL 3.5 users should upgrade to OpenSSL 3.5.11.

Premium support customers only:
OpenSSL 3.0 users should upgrade to OpenSSL 3.0.25.

This issue was reported on 24 September 2026 by Enguerran Gillier.
The fix has been developed by Daniel Kubec.

CCM Authentication Bypass When AAD Is Split Across Update Calls (CVE-2026-107495)
=================================================================================

Severity: Low

Issue summary: When associated data (AAD) for a CCM cipher is supplied in more
than one EVP_EncryptUpdate() or EVP_DecryptUpdate() call, only the final chunk
is authenticated, and the call still reports success.

Impact summary: An attacker able to modify or remove associated data in any
chunk before the last one can have a forged message accepted by an application
that supplies CCM AAD across multiple calls.

CWE: CWE-354: Improper Validation of Integrity Check Value

Description: A CCM cipher is expected to authenticate all of the associated
data (AAD) supplied for a message, accumulating it across successive
EVP_EncryptUpdate() and EVP_DecryptUpdate() calls. OpenSSL's CCM
implementation does not do this. Each call to CRYPTO_ccm128_aad() restarts the
CBC-MAC from Encrypt(Block_0), so earlier chunks are discarded and only the
last one contributes to the tag. Nothing is placed on the error queue.

Only applications that split AAD across more than one update call are exposed.
OpenSSL's own TLS, QUIC and CMS implementations pass AAD in a single call and
are not affected, and the default configuration does not reach the vulnerable
path.

An attacker who can alter or remove AAD in any chunk before the last one can
have a forged message accepted by such an application. The severity is Low
because the trigger is an unusual API usage pattern rather than a common one.

FIPS impact: yes
The FIPS modules in 4.1, 4.0, 3.5, 3.1 and 3.0 are affected by this issue
because AES-128/192/256-CCM are FIPS approved algorithms and the issue
lies within the FIPS module boundary.

OpenSSL 4.1, 4.0, 3.5, 3.0, 1.1.1 and 1.0.2 are vulnerable to this issue.

OpenSSL 4.1 users should upgrade to OpenSSL 4.1.2.
OpenSSL 4.0 users should upgrade to OpenSSL 4.0.5.
OpenSSL 3.5 users should upgrade to OpenSSL 3.5.11.

Premium support customers only:
OpenSSL 3.0 users should upgrade to OpenSSL 3.0.25.
OpenSSL 1.1.1 users should upgrade to OpenSSL 1.1.1zl.
OpenSSL 1.0.2 users should upgrade to OpenSSL 1.0.2zu.

This issue was reported on 8 October 2026 by Jonathan Bateman (RIT Student),
on 16 October 2026 by Anthropic's OSS Scanner.
The fix has been developed by Jonathan Bateman (RIT Student).

NULL Pointer Dereference in RSA X9.31 Signature Verification (CVE-2026-133887)
==============================================================================

Severity: Low

Issue summary: Verifying an RSA signature with X9.31 padding may dereference a
NULL pointer when the RSA operation produces a zero result.

Impact summary: An attacker can crash an application that verifies RSA
signatures with X9.31 padding, causing a Denial of Service. Most affected
configurations also require an attacker-controlled public key.

CWE: CWE-476: NULL Pointer Dereference

Description: X9.31 verification checks the low nibble of the recovered RSA
block. A zero result may have no allocated BIGNUM words, but the check reads
the first word without testing for that case. The read then dereferences a
NULL pointer.

An attacker can trigger this with a public key whose modulus is 1 and
exponent is 0, together with a one-byte zero signature. The key is accepted by
d2i_PUBKEY() and EVP_PKEY_verify_init(). Default builds of OpenSSL 3.0, 3.5,
4.0 and 4.1 are affected through EVP_PKEY_verify() and RSA_public_decrypt().

Default builds of OpenSSL 1.0.2 and 1.1.1 allocate a word for this zero result
and do not crash. Both are affected when built with no-deprecated; OpenSSL
1.1.1 is also affected with --api=1.1.0. In a no-deprecated OpenSSL 1.0.2
build, an all-zero signature with an ordinary RSA key also crashes, so an
attacker-controlled public key is not required.

On Linux s390x, an ordinary key and an all-zero signature may also trigger the
crash if RSA offloading to a Crypto Express adapter successfully returns zero.
This result-handling path was reproduced under QEMU with a software ioctl
implementation. A physical adapter has not been tested.

Only applications that explicitly select X9.31 padding are exposed. OpenSSL's
TLS, QUIC and CMS implementations do not select it by default. This uncommon
usage limits the severity to Low. The fix allows the existing padding check
to reject the signature normally.

FIPS impact: yes
The FIPS modules in 4.1, 4.0, 3.5, 3.1 and 3.0 are affected because the
vulnerable RSA X9.31 verification code is inside the FIPS module boundary.

OpenSSL 4.1, 4.0, 3.5, 3.0, 1.1.1 and 1.0.2 are vulnerable to this issue.

OpenSSL 4.1 users should upgrade to OpenSSL 4.1.2.
OpenSSL 4.0 users should upgrade to OpenSSL 4.0.5.
OpenSSL 3.5 users should upgrade to OpenSSL 3.5.11.

Premium support customers only:
OpenSSL 3.0 users should upgrade to OpenSSL 3.0.25.
OpenSSL 1.1.1 users should upgrade to OpenSSL 1.1.1zl.
OpenSSL 1.0.2 users should upgrade to OpenSSL 1.0.2zu.

This issue was reported on 15 November 2026 by Chris Rohlf (Anthropic Research).
The fix has been developed by Jakub Zelenka.

Client Certificate Verification Bypass in TLS Renegotiation with GOST Key Exchange (CVE-2026-136763)
====================================================================================================

Severity: Low

Issue summary: A server that uses GOST key exchange cipher suites and requests
a client certificate may complete a renegotiation without a CertificateVerify
message, because a flag set during the GOST key exchange is not cleared for
the next handshake.

Impact summary: A client able to perform the GOST key exchange, against a
server configured with GOST cipher suites and client certificate
authentication, can present any certificate the server trusts in a
renegotiation and be accepted as its owner without holding the corresponding
private key.

CWE: CWE-295: Improper Certificate Validation

Description: In a TLS 1.2 or earlier handshake that requests a client
certificate, the client proves possession of its private key with a
CertificateVerify message. When the GOST key exchange is used, the client's
certificate key is used in the key exchange itself, so the key exchange handler
sets a flag recording that CertificateVerify may be skipped. OpenSSL does not
clear that flag when the connection is renegotiated, so the second handshake
completes without a CertificateVerify message.

Only servers that use GOST key exchange cipher suites through the GOST engine,
on TLS 1.2 or earlier, and request a client certificate in every handshake
reach this code. The default OpenSSL TLS implementation does not offer GOST
cipher suites; an application must load the GOST engine and configure them.

An attacker who meets both conditions can present any certificate the server
trusts in the renegotiation and be treated as its owner without the private
key. The non-default configuration and the rare server application scenario
limit the severity.

FIPS impact: no
The affected code is outside the FIPS module boundary.

OpenSSL 3.5, 3.0 and 1.1.1 are vulnerable to this issue.

OpenSSL 4.1, 4.0 and 1.0.2 are not affected by this issue.

OpenSSL 3.5 users should upgrade to OpenSSL 3.5.11.

Premium support customers only:
OpenSSL 3.0 users should upgrade to OpenSSL 3.0.25.
OpenSSL 1.1.1 users should upgrade to OpenSSL 1.1.1zl.

This issue was reported on 22 November 2026 by Areg Gasparyan.
The fix has been developed by Areg Gasparyan.

General Advisory Notes
======================

URL for this Security Advisory:
https://openssl-library.org/news/secadv/20261229.txt

Note: the online version of the advisory may be updated with additional
details over time.

Only currently supported releases have been analysed. OpenSSL 3.1, 3.2, 3.3,
3.4, and 3.6 are out of support and have not been analysed.

For details of OpenSSL severity classifications please see:
https://openssl-library.org/policies/general/security-policy/
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1387/signature_asc.bin)**  
*Description:* This is a digitally signed message part
