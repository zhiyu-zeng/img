---
title: MDASH helps teams strengthen cryptography in source code
source: https://www.microsoft.com/en-us/security/blog/2026/12/18/mdash-helps-teams-strengthen-cryptography-in-source-code/
source_host: www.microsoft.com
clip_date: 2026-12-19T04:59:23+08:00
trace_id: 9acd404e-0e64-4a19-af0c-5c2d1ee33674
content_hash: fa0879664e793b62e7269c95f665df1dc30f41ac27a99a8569456405ce2615da
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43a75244-d011-81af-8d2d-de9a430bbce8
ioc:
  cves: []
  cwes:
    - CWE-326
    - CWE-327
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Moving toward post-quantum cryptography (PQC) starts with a practical question: where does your software depend on cryptography that needs to change?

On December 2, 2026, the National Security Agency (NSA) urged owners, operators, and vendors of National Security Systems to accelerate their transition to post-quantum cryptography. Its accompanying advisory, [*Immediate Actions to Push Toward Post-Quantum*](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/), begins with visibility: identify where cryptography is used and use that inventory to prioritize remediation.1,2 Similarly, Microsoft accelerated the Microsoft Quantum Safe Program (QSP) timeline [transitioning our own products and services to PQC](https://www.microsoft.com/en-us/trust-center/security/ai-accelerated-cryptographic-risk).

We have enhanced [MDASH](https://learn.microsoft.com/en-us/security-exposure-management/ai-code-security-overview) capabilities to help security and engineering teams take that first step in their source code. The capability identifies cryptographic usages that fall outside the algorithms approved in the NSA’s CNSA 2.0 suite and its CNSA 1.0 interim baseline and turns them into code-level findings with supporting context and remediation guidance. It helps connect a migration priority to the place where an engineer can act.

## What we are introducing

The new detection reports cryptographic usages that fall outside both CNSA 2.0 and the CNSA 1.0 interim baseline, as a weak or risky algorithm (CWE-327) or insufficient key length (CWE-326), with one finding per site. It covers four areas of use:[2](#fn:2)

-   **Key establishment**: Elliptic-curve Diffie-Hellman on curves other than P-384 and P-521 (such as P-256, secp256k1, P-192, and P-224), RSA below 3072 bits, finite-field Diffie-Hellman below 3072 bits or using deprecated groups, and the pre-standard SecP256r1Kyber768Draft00 code point. This includes TLS and SSH configurations pinned to disallowed classical groups.

-   **Digital signatures**: Digital Signature Algorithm (DSA) of any size, EdDSA (Ed25519, Ed448, XEdDSA), ECDSA on P-256 and other non-P-384/P-521 curves, RSA below 3072 bits, and pairing curves such as BLS12-381 and BN254.

-   **Symmetric encryption**: AES-128 and AES-192, including legacy import and compatibility decrypt paths.

-   **Cryptographic hashing**: SHA-256, which falls short of the SHA-384 minimum in CNSA 2.0 and the CNSA 1.0 interim baseline when used for security-relevant digests.

These findings are not a declaration that the algorithm is currently exploitable, and they are not Common Vulnerabilities and Exposures (CVEs). CWE-327 and CWE-326 are the closest classifications available in the tooling, and we use them as a practical way to group findings against the CNSA 2.0 and CNSA 1.0 interim baseline. Many widely deployed products, including Microsoft’s, still support or default to algorithms outside that baseline. Treat these findings as inputs to your cryptographic inventory and migration planning, not as vulnerability alerts.

Context is central to the finding. A classical algorithm used on its own is different from the same algorithm combined with a post-quantum one to create a hybrid. For example, IETF RFC 10024 defines TLS 1.3 hybrid key agreement mechanisms, such as SecP256r1MLKEM768 and SecP384r1MLKEM1024, that pair a classical elliptic curve with ML-KEM. The new detection distinguishes those combinations from standalone classical usage rather than treating every occurrence of a curve name as a migration finding.[5](#fn:5)

Rather than reporting the same issue at every caller, MDASH is instructed to anchor the finding to the function that directly selects, configures, or invokes the affected primitive. Findings continue through validation, where code evidence can establish that an apparent issue is actually a hybrid, a non-security use, or unreachable code. The intended result is a focused engineering task, not a list of algorithm-name matches.

This detection is now available as part of MDASH and runs by default in MDASH scans, so no extra configuration is needed to see these findings.

![Image showing a cryptographic inventory from CNSA 2.0.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed14acf99f0a93b5.webp)

The image displays a cryptographic inventory from CNSA 2.0, listing various cryptographic functions, protocols, and standards, including key establishment, digital signatures, encryption, hashing, and their approved or flagged statuses.

## Why cryptographic visibility matters now

Post-quantum cryptography is designed to resist attacks from quantum computers. The transition involves more than choosing a new algorithm: teams must understand where key establishment and digital signatures are implemented and which protocols and systems depend on them. The National Institute of Standards and Technology (NIST) has published standards for post-quantum key establishment and signatures, providing a foundation for this work.[3](#fn:3)

For encrypted information that must remain confidential for years, the concern includes harvest-now-decrypt-later attacks: an adversary can collect encrypted traffic today and attempt to decrypt it when more powerful cryptanalytic capabilities become available. The NSA advisory calls attention to systems protecting long-lived data and to widely depended-on infrastructure.2 MDASH helps teams act on this guidance by identifying cryptographic usage in source code that falls outside the algorithms approved in CNSA 2.0 and the CNSA 1.0 interim baseline, giving them a code-level inventory to inform prioritization.

For software teams, an important question is whether the application selects a cryptographic primitive directly, inherits a library default, or configures a protocol to exclude newer options. Knowing that an application “uses TLS” does not answer all of those questions.

MDASH is Microsoft’s multi-model agentic code scanner. It analyzes source code and uses a staged discovery and validation process to produce findings with evidence. The new capability extends that process with explicit cryptographic transition guidance.[4](#fn:4)

## What a scan result can look like

The following examples show how findings appear for code in open-source projects from our evaluation set. They are simplified representations of finding content, not exact portal layouts.

![Image showing a code snippet highlighting a vulnerability in RSA key generation.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ccce10731cbdec99.webp)

The image displays a code snippet highlighting a vulnerability in RSA key generation, specifically RSA-2048, where the keys are improperly exposed, potentially allowing for decryption.

The first example is taken from an open-source code repository we found online, where the scanner flags an RSA-2048 key pair generated for encryption. RSA below 3072 bits falls short of the CNSA 1.0 interim floor. The issue has already been fixed.

![Image showing a code snippet in which the scanner flags the generateCertificate function.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1a70bc6afe36decd.webp)

The image shows a code snippet in which the scanner flags the generateCertificate function. The function creates long-lived TLS identity certificates using ECDSA P-256 (line 119) or PureEd25519 (line 127). Both fall outside CNSA 1.0 and CNSA 2.0, so the scanner reports them as findings.

The second example comes from an open-source code repository we found online. The scanner flags the generateCertificate function, which creates long-lived TLS identity certificates using ECDSA P-256 (line 119) or PureEd25519 (line 127). Both fall outside CNSA 1.0 and CNSA 2.0, so the scanner reports them as findings. The issues have already been fixed.

MDASH findings are available as machine-readable SARIF and human-readable results with remediation guidance. Customers can use those results in their existing review workflows and investigate findings through the [Microsoft Defender](https://www.microsoft.com/en-us/security/business/microsoft-defender) portal.4 If your code is on GitHub, MDASH findings can be uploaded as SARIF to GitHub Code Security, where they appear as code scanning alerts.

## Build crypto-agility into your code

Crypto-agility means building software so you can change its cryptography without reworking the whole system, instead of baking algorithm choices into the code. Post-quantum cryptography and AI-powered cryptographic research make that ability essential: if you know where your cryptography lives and keep algorithm choices out of code, moving to a new algorithm becomes a planned update rather than a painful rewrite.

MDASH findings help with the first step by showing exactly where algorithms are chosen in your code, which is where your crypto-agility work begins.

Building crypto-agility into new code is a must, but retrofitting it into existing systems can be tough, especially when backward compatibility is on the line. To dig deeper, read our [post on post-quantum cryptography and crypto-agility](https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/post-quantum-cryptography-and-crypto-agility/4530365).

1.  **Replace weak keys in use**. Retire old RSA-1024 certificates only after issuing a policy-approved replacement and confirming dependent services accept it. A larger RSA key is an interim fix, not post-quantum migration.
2.  **Check configuration before rewriting code**. If a TLS library supports post-quantum key exchange but the service restrictions only allows older options, update the allowed-options configuration and test the actual negotiated algorithm.
3.  **Centralize algorithm selection**. Route signing or other cryptographic operations through a shared component that selects the approved algorithm. This reduces the number of places that must change and makes future migrations easier.

## Learn more

[Learn more about MDASH and its preview onboarding requirements](https://learn.microsoft.com/en-us/security-exposure-management/codename-mdash-faq). Connect with your account representative to be nominated and [submit interest via the customer intake form](https://aka.ms/MDASHSignUp). Nomination does not guarantee acceptance into the gated preview. Use code-level findings to help identify cryptographic migration candidates and plan your next steps with the teams that own the affected services.4 For broader context on Microsoft’s accelerated post-quantum cryptography transition, see “ [Accelerating the transition to stronger cryptography](https://aka.ms/QSP/Update/Dec2026).”

To learn more about Microsoft Security solutions, visit our [website.](https://www.microsoft.com/en-us/security/business) Bookmark the [Security blog](https://www.microsoft.com/security/blog/) to keep up with our expert coverage on security matters. Also, follow us on LinkedIn ([Microsoft Security](https://www.linkedin.com/showcase/microsoft-security/)) and X ([@MSFTSecurity](https://twitter.com/@MSFTSecurity)) for the latest news and updates on cybersecurity.

1.  NSA press release, “ [NSA Advises Immediate Transition to Post-Quantum Cryptography to Protect National Security Systems](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/),” December 2, 2026. [↩](#fnref:1 "return to article")
    
2.  NSA Cybersecurity Advisory PP-26-4956, “ [Immediate Actions to Push Toward Post-Quantum](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/),” December 2026. [↩](#fnref:2 "return to article")
    
3.  [NIST Post-Quantum Cryptography Standardization project](https://csrc.nist.gov/projects/post-quantum-cryptography/post-quantum-cryptography-standardization); FIPS 203, 204, and 205. [↩](#fnref:3 "return to article")
    
4.  Microsoft Learn, “ [MDASH – FAQ](https://learn.microsoft.com/en-us/security-exposure-management/codename-mdash-faq) ” and “ [MDASH overview (preview)](https://learn.microsoft.com/en-us/security-exposure-management/ai-code-security-overview).” [↩](#fnref:4 "return to article")
    
5.  IETF RFC 10024, “ [Post-Quantum Traditional (PQ/T) Hybrid Key Agreement Mechanisms for TLS 1.3](https://www.rfc-editor.org/rfc/rfc10024.html),” August 2026.
    
    The post [MDASH helps teams strengthen cryptography in source code](https://www.microsoft.com/en-us/security/blog/2026/12/18/mdash-helps-teams-strengthen-cryptography-in-source-code/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog) [↩](#fnref:5 "return to article")
