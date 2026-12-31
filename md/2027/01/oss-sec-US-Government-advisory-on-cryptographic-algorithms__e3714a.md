---
title: "oss-sec: US Government advisory on cryptographic algorithms"
source: https://seclists.org/oss-sec/2026/q4/1414
source_host: seclists.org
clip_date: 2027-01-01T02:41:25+08:00
trace_id: 6c1b58a0-492c-4f1a-8cc5-9d243a978a69
content_hash: 50f99600bf93f0b6968bfde3e1d8204425d6868fcf8f32c6223066dbdd4e0d60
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
notion_page_id: 44775244-d011-8126-bda1-e4505fee8543
ioc: null
---

## oss-sec mailing list archives

## US Government advisory on cryptographic algorithms

* * *

*From*: Alan Coopersmith <alan.coopersmith () oracle com>  
*Date*: Thu, 31 Dec 2026 10:24:38 -0800  

* * *

```kotlin
[While the below is not about a specific piece of open source software,
 since it involves algorithms implemented by a fair number of open source
 cryptography providers, and used by an even larger number of open source
 cryptography consumers, I believe it's on topic here - but please don't
 bring tangents on how these issues were disclosed in general or other
 impacts outside of open source to this list - there are other forums for
 those non-open-source-software related discussions.]

Yesterday, the US government issued more detailed advisories on their
recommendations for moving from certain existing cryptographic algorithms
to newer ones.

https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4687735/usg-follow-up-joint-statement-on-post-quantum-cryptography/
states:
```

> ```sql
> We are advising that the following cryptographic algorithms should be
> migrated to PQC on an accelerated timeline to ensure the security of
> sensitive information:
> 
>  * DSA (Digital Signature Algorithm)
>  * Deprecated Diffie-Hellman groups (such as IKE groups 22, 23 and 24)
>  * Elliptic Curve Pairing-based cryptography
>  * Cryptography based on Prime Field Elliptic Curves other than P-384 or P-521]
>    (such as EC DH P-256, EC DSA P-256, or Ed25519)
> 
> In addition to practicing good cyber hygiene, including continuously
> reaffirming credentials and updating patches as vulnerabilities are
> identified, we strongly encourage and advocate for accelerated
> migration from these algorithms to NIST’s PQC standards when securing
> sensitive information or systems. Where needed as an interim step,
> industry should migrate to algorithms that remain approved in NIST’s
> revised cryptographic algorithm guidelines. National security systems
> owners should migrate to Commercial National Security Algorithm (CNSA)
> 2.0, or CNSA 1.0 until the 2.0 algorithm implementations are possible
> in your environment.
> 
> 
>  * Of the above, DSA, the deprecated Diffie-Hellman groups, and
>    pairing-based cryptography are the most vulnerable and should be
>    mitigated immediately by configuring or updating to approved
>    cryptography, implementing other compensating controls which
>    eliminate exposure to adversary attack, and/or adding layers of
>    protection until full configuration or updates can be implemented.
> 
>  * Elliptic curve cryptography should be quickly transitioned in accordance
>    with NSA’s CSA and guidance from NIST and CISA.
> 
>  * High-value assets and related systems should be prioritized over other
>    assets, assuming algorithms and exposure are the same.
> 
>  * Along with algorithm brittleness and system value, prioritization
>    should account for confidentiality risks to long-term sensitive
>    data, keys underpinning trust infrastructure and authentication,
>    exposure to adversarial attack (e.g., internet-facing versus
>    internal system), and time to transition.
> ```

```

https://csrc.nist.gov/projects/crypto-transitions advises:
```

> ```python
> NIST is therefore accelerating the transition from quantum-vulnerable
> public-key algorithms, such as RSA and elliptic-curve cryptography, to
> ML-KEM (FIPS 203), ML-DSA (FIPS 204) and SLH-DSA (FIPS 205):
> 
>  * Now: elliptic-curve cryptography on curves smaller than 384 bits,
>    including P-256 and Ed25519, is deprecated. NIST recommends
>    migrating off these curves now. Finite-field Diffie-Hellman and MQV
>    with FIPS 186-type parameters are disallowed.
> ```
> 
> \* After December 31, 2027: those elliptic curves are disallowed. The
> 
> ```
>    only exception is legacy use: verifying signatures and recomputing
>    keys for information that is already protected.
> ```
> 
> \* After December 31, 2028: other quantum-vulnerable public-key
> 
> ```
>    algorithms, such as RSA and elliptic-curve cryptography on P-384
>    and larger curves, are deprecated.
> ```
> 
> \* After December 31, 2032: quantum-vulnerable public-key algorithms
> 
> ```
>    are planned to be generally disallowed.
> ```

```

--
        -Alan Coopersmith-                 alan.coopersmith () oracle com
         Oracle Solaris Engineering - https://blogs.oracle.com/solaris

```
