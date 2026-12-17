---
title: search
source: https://kb.cert.org/vuls/id/234332
source_host: kb.cert.org
clip_date: 2026-12-17T08:14:21+08:00
trace_id: c69c5f9b-9fca-4d51-82dc-42f64eed049c
content_hash: ccc0ff122f2f22965f80e6cf58f504f516ea75edd88bef1b75994d1ab995b2a4
status: synced
tags: []
series: null
feed_source: CERT/CC·漏洞公告
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43975244-d011-81ac-b5e7-db1158077225
ioc: null
---

### Overview

A Rowhammer-based fault-injection vulnerability exists in the key generation process of CRYSTALS-Kyber (FIPS 203) and CRYSTALS-Dilithium (FIPS 204). An attacker running code (even unprivileged) on the target system can exploit this vulnerability during the secret vector sampling phase of key generation, which could allow them to recover the secret key. Exploitation could compromise the confidentiality and integrity of the affected schemes, potentially decryption of protected communications (CRYSTALS-Kyber) or enabling signature forgery (CRYSTALS-Dilithium) after recovering the secret keys.

### Description

The CRYSTALS suite from NIST are standards designed to provide post-quantum cryptographic protection against future quantum computing threats and help organizations transition to quantum-resistant cryptography. It consists of CRYSTALS-Kyber (FIPS 203) for key encapsulation mechanisms (KEM) and CRYSTALS-Dilithium (FIPS 204) for digital signatures. These algorithms are based on Module Learning With Errors (MLWE) lattice problems and are available in official reference and AVX2-optimized implementations that can be integrated into various cryptographic libraries.

A Rowhammer-based fault injection vulnerability in the key generation process of both CRYSTALS-Kyber and CRYSTALS-Dilithium allows attackers with access to system memory to recover secret keys. The key generation implementations are impacted due to a fragile coupling between Deterministic Pseudorandom Expansion and program control flow, which allows single-bit faults to induce nonce reuse or alter pseudorandom function family (PRF) input parameters. This breaks domain separation in secret vector generation, forcing deterministic reuse of secret polynomials and permanently encoding the corruption into the resulting keys. Since CRYSTALS-Kyber and CRYSTALS-Dilithium mandate rigid, deterministic mapping from seed to secret vector, any corruption during this phase fundamentally compromises the MLWE security foundations.

The attack has been demonstrated through physical experiments on both reference and AVX2-optimized implementations. Any implementation strictly adhering to current [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) and [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final) standards is likely susceptible, potentially presenting a systemic risk to post-quantum cryptography implementations. This research work is also published at [https://eprint.iacr.org/2026/3328](https://eprint.iacr.org/2026/3328).

### Impact

An attacker with access to system memory can exploit this vulnerability by inducing Rowhammer-based single-bit flips during the ephemeral key-generation phase. Successful exploitation could allow the attacker to recover secret keys because a single induced fault can collapse the remaining work into efficient computation. For CRYSTALS-Kyber, a complete key recovery is achievable in seconds via linear algebra after inducing a collision that reduces security to solving a deterministic linear system. For CRYSTALS-Dilithium, similar faults reduce the problem to an easier lattice instance also enabling efficient key recovery through either linear programming equations from collected signatures or offline search (exhaustive search).

### Solution

Please check with NIST and the Open Quantum Safe (OQS) project for patches and updated reference implementations that can address this Rowhammer-based fault injection vulnerability. Organizations deploying CRYSTALS-Kyber and CRYSTALS-Dilithium should assess their exposure to Rowhammer attacks and consider appropriate hardware and software mitigation strategies.

The published research identified the following potential mitigation strategies:

**Immediate Mitigations:**  
\- Implement software-based hardening techniques including redundant computation and consistency checks during key generation  
\- Deploy anti-Rowhammer mechanisms such as Target Row Refresh (TRR) at the hardware level where available  
\- Use memory isolation techniques to separate cryptographic key generation processes from untrusted code  
\- Consider implementing nonce diversity checks and PRF input parameter validation to detect anomalous states during secret vector sampling  
\- Deploy error-correcting code (ECC) memory where feasible to detect and correct single-bit errors as it can provide some value against this attack

**Long-term Solutions:**  
\- Transition to hardened implementations that incorporate fault detection and recovery mechanisms specifically designed to resist physical fault-injection attacks  
\- Implement key generation in trusted execution environments (TEEs) or hardware security modules (HSMs) that provide physical isolation from Rowhammer attacks  
\- Consider cryptographic agility frameworks that allow rapid algorithm rotation if keys are suspected to be compromised

Note that while these mitigation strategies may reduce exposure to fault-injection attacks, they may incur some performance overheads and unexpected delays in highly time-sensitive or real-time operational environments. The development of comprehensive protection strategies remains an active area of research, and organizations should stay informed of emerging countermeasures as the post-quantum cryptography ecosystem matures.

### Acknowledgements

Thank to Chi Cheng and the research team from Cyberspace Institute of Advanced Technology, Pei Dingyi Institute of Cryptology, Guangzhou University for reporting this vulnerability. This document was written by Vijay Sarvepalli.

### Other Information

|     |     |
| --- | --- |
| **API URL:** | [VINCE JSON](https://kb.cert.org/vuls/api/234332/) \| [CSAF](https://kb.cert.org/vuls/api/234332/csaf/) |
| **Date Public:** | 2026-12-16 |
| **Date First Published:** | 2026-12-16 |
| **Date Last Updated:** | 2026-12-16 17:32 UTC |
| **Document Revision:** | 1   |
