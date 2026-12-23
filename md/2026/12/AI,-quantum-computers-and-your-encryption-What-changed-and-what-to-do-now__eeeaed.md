---
title: "AI, quantum computers and your encryption: What changed and what to do now"
source: https://www.eset.com/blog/en/business-topics/threat-landscape/ai-quantum-computers/
source_host: www.eset.com
clip_date: 2026-12-23T12:42:13+08:00
trace_id: 05667a86-f2c7-4f00-bfb1-31d3f7819bae
content_hash: ea770ddf67dd782a83f42b6466114b79f90291170287ff52062d5e8129616931
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43f75244-d011-8127-80c2-c998841d51ce
ioc: null
---

> **Key points of this blogpost**
> 
> -   **Nothing you use was broken overnight.** None of the findings lets anyone read your encrypted data today.
> -   **Two different stories got mixed up:** a theoretical attack on the math behind the new post-quantum standards, and undisclosed weaknesses in some of the cryptography already in use.
> -   **Same direction, faster pace.** Move to post-quantum cryptography in hybrid mode and make sure you can swap algorithms quickly.

## 1\. What is post-quantum cryptography?

Online security rests on two kinds of cryptography. **Symmetric encryption**, such as AES, is the heavy door of a safe: it protects the data itself. **Public-key cryptography**, such as RSA and elliptic curves, works like a mailbox slot: anyone can drop a letter in, but only the owner can open the box. It is what lets two strangers agree on a shared key and lets your computer check that a website or a software update is genuine.

A large quantum computer could change this balance. To continue the analogy, while the safe would remain difficult to break into, the mailbox lock could be picked, potentially exposing the information it was meant to protect. That matters even before such a machine exists: attackers can record encrypted traffic today and decrypt it later, a tactic known as **"harvest now, decrypt later."**

**Post-quantum cryptography (PQC)** is a new family of public-key algorithms designed to resist quantum computers, and it runs on ordinary devices. NIST [published the first standards](https://www.nist.gov/news-events/news/2024/08/nist-releases-first-3-finalized-post-quantum-encryption-standards) in August 2024: **ML-KEM** for agreeing on keys, and **ML-DSA** and **SLH-DSA** for signatures. ML-KEM and ML-DSA are built on **structured lattices**, which matters for what happened next.

During the transition, most systems run a classical algorithm alongside a post-quantum one. This **hybrid** setup is like fitting two locks from different makers on one door, so an attacker must break both. You probably use it already: Chrome, Edge, Firefox, Apple's latest systems, Signal, iMessage, and OpenSSH all use post-quantum key exchange. Windows supports it too, but ships it switched off.

## 2\. How AI changed the game

AI had already found real but limited cracks earlier in the year. In July, it identified a weakness in [HAWK](https://www.universiteitleiden.nl/en/news/2026/08/ai-helps-uncover-weakness-in-cryptographic-method-of-leiden-researchers), a candidate post-quantum signature scheme; in September, AI-built software achieved [record-breaking results in factoring of RSA](https://postquantum.com/security-pqc/rsa-896-factored-claude-gpus/) challenge numbers. Then came six busy days:

|     |     |
| --- | --- |
| **When** | **What happened** |
| November 30 | Anthropic [published theoretical papers](https://github.com/anthropics/formal-math/tree/main/lattices/papers), with results found by unreleased Claude models, describing a quantum attack on the math behind ML-KEM and ML-DSA. It only works at key sizes far larger than those in use. |
| December 1 and 2 | The NSA told operators of US national security systems to "immediately accelerate" the move to post-quantum cryptography. US agencies [said](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities) AI companies had disclosed discoveries affecting some cryptography in use, while seeing no immediate and widespread threat. |
| December 3 | Google [said](https://groups.google.com/a/ccadb.org/g/public/c/E4M_IG6VT_o?pli=1) Chrome will stop trusting certificate authority keys that use P-256 from March 15, 2027. Cloudflare [moved its fully post-quantum deadline](https://postquantum.com/security-pqc/cloudflare-post-quantum-acceleration/) from 2029 to the end of 2027. |
| December 5 | OpenAI and Anthropic [said](https://www.anthropic.com/news/joint-statement-cryptography) their models had separately found weaknesses in some of the cryptography that protects the internet. They did not name the algorithms. |

Table 1. Six days that sped up the move to post-quantum cryptography

**The lattice papers are not a practical threat.** Such an attack would require quantum computing capabilities that are not available yet. Moreover, the attack would only become advantageous against cryptographic systems with much larger parameters than those used today, much like a lock pick designed for padlocks the size of a car. The Cryptography Incident Review Group (CIRG), an independent panel of 21 cryptographers, [found](https://cirg.org/statements/1/) that the attack "falls far short of compromising the current NIST standards." It does lower long-term confidence in structured lattices, which is why Anthropic, CIRG, and the UK's NCSC all recommend hybrid setups and the ability to switch algorithms quickly.

**The second story matters more, and far less is known about it.** OpenAI and Anthropic say the weaknesses are "in the underlying mathematics and have always existed," that they are unrelated to the lattice papers, and that the NIST post-quantum standards are not affected. They see no immediate threat to the public, are not publishing details, and plan to move their own systems to post-quantum cryptography in the first half of 2027. The NSA has not named a broken algorithm either. Its [advisory](https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF) does ask organizations to flag elliptic curves other than P-384 and P-521 during inventory. These include the widely used P-256, X25519, and Ed25519, but the advisory does not explain why.

## 3\. Is it really a big deal, and where is the risk?

It is not an emergency for your data today, but it is a good reason to accelerate the transition. The lattice papers change nothing for anyone using ML-KEM or ML-DSA, and NIST still recommends ML-KEM-768 as the default. The undisclosed findings are a different matter. Nobody outside the companies and agencies involved knows the details, yet those who do are moving fast: OpenAI and Anthropic plan to finish migrating in the first half of 2027, Cloudflare by the end of 2027, and Chrome has a hard date for P-256 certificate authorities. When the engineers who have seen the drawings start reinforcing their own buildings, it is time to check yours.

The bigger lesson is that AI has become a serious code-breaking tool. Australia's cybersecurity agency [says](https://www.cyber.gov.au/blog/ai-and-the-future-of-cryptography) we should expect it "to find more of these weaknesses," which fits the broader trend described in the [ESET Threat Report H1 2026](https://web-assets.esetstatic.com/blog/en/papers/threat-reports/eset-threat-report-h12026.pdf): AI makes attackers faster and more efficient across the board. Cryptography needs regular check-ups, much like the brakes on a car.

|     |     |     |
| --- | --- | --- |
| **What you protect** | **Risk** | **What to do** |
| Data sent over networks that must stay secret for years | Highest: it can be recorded now and decrypted later. | Hybrid post-quantum key exchange in TLS, SSH, and VPNs. |
| Certificates, code signing, firmware | Long-lived and hard to change. Chrome's P-256 CA deadline is March 15, 2027. | Inventory now, plan for ML-DSA, and buy hardware that can be upgraded. |
| Old or small keys: RSA-1024, SHA-1, end-of-life libraries | Weak even without quantum computers. | Retire them now. |
| Data stored with AES-256, passwords, multi-factor authentication | Low. | Keep using them; any changes arrive through updates. |

Table 2. Where the quantum risk lies and what to do about it

Nobody knows when a sufficiently powerful and stable quantum computer will exist, but the estimates of what it takes keep falling: from about 20 million qubits to break RSA-2048 in 2019 to well under 100,000 in designs proposed in 2026. Governments have set their clocks accordingly. The EU wants high-risk systems [migrated by the end of 2030](https://digital-strategy.ec.europa.eu/en/library/coordinated-implementation-roadmap-transition-post-quantum-cryptography), and NIST will deprecate quantum-vulnerable public-key algorithms after 2030 and disallow them after 2035.

## 4\. What can you do?

### 4.1 If you build software or run IT

1.  **Map your cryptography:** TLS, VPNs, SSH, certificates, code signing, firmware, libraries, and cloud key management. Inventory is the NSA's first step too.
2.  **Turn on hybrid post-quantum key exchange** (X25519MLKEM768 for TLS 1.3). OpenSSL 3.5 and OpenSSH 10 do it by default; Windows supports it but ships it switched off. Test first, because the bigger handshakes can trip up old network gear.
3.  **Build crypto-agility.** Keep algorithms in configuration, not in code, so you can swap them in weeks instead of years.
4.  **Fix what is weak anyway.** Retire RSA-1024, SHA-1, and end-of-life libraries. OpenSSL below 3.5 has no built-in ML-KEM, and OpenSSL 3.0 lost upstream support in September 2026. Check public websites for P-256 CA keys before March 15, 2027.
5.  **Treat larger RSA keys as a bridge.** Use at least 3,072 bits where RSA must stay, but remember that no RSA key size stops a quantum computer. A thicker door does nothing against a skeleton key.

### 4.2 Check your supply chain

Most of your cryptography was written by someone else, so your migration can only move as fast as your slowest supplier. It’s much like a restaurant's allergen policy that is only as reliable as the labels on its deliveries. The joint guide [*Post-quantum questions to ask your vendors*](https://www.cyber.gov.au/publication/post-quantum-questions-to-ask-your-vendors), published jointly by Australia’s ASD, CISA, and the NSA, is a good place to start. Ask every supplier, including your security vendors:

-   Where do your products use public-key cryptography, and can we have a cryptographic bill of materials (CBOM)?
-   What protects data between your agent or app and your cloud today?
-   When will each product support ML-KEM and ML-DSA?
-   How are your updates and firmware signed, and can that change without new hardware?

Vague answers such as "industry-standard encryption" are a red flag. Put post-quantum requirements into contracts and renewals and expect your own customers to do the same. Cloudflare, for one, will require its critical vendors to protect its data with post-quantum cryptography by the end of 2027.

### 4.3 Check your own house

Getting an initial picture of your cryptographic environment can take just an afternoon using built-in tools, much like a home energy audit with a thermal camera. Start with these checks:

**1\. Public websites and your browser (no install needed)**

The [post-quantum page on Cloudflare Radar](https://radar.cloudflare.com/post-quantum) tests any public website, as well as the browser you are using.

**2\. Does a server use hybrid post-quantum TLS? (OpenSSL 3.5 or later)**

```
echo | openssl s_client -connect example.com:443 -groups X25519MLKEM768:X25519 -brief 2>&1 |
  grep -iE 'protocol|group|temp key'
```

If the output contains "X25519MLKEM768," the connection uses hybrid post-quantum key exchange. If it shows only "X25519," the connection uses classical key exchange.

**3\. Is your OpenSSL new enough?**

```
openssl version                                # 3.5 or later: ML-KEM and ML-DSA built in
openssl list -kem-algorithms | grep -i ml-kem  # no output: no post-quantum key exchange
```

**4\. Is hybrid TLS switched on in Windows? (administrator PowerShell)**

```
Get-TlsEccCurve
# Hybrid on:  X25519_MLKEM768 is listed (ideally first).
# Hybrid off: only curve25519, NistP256 and NistP384 are listed.
```

**5\. Across the fleet: who still creates RSA, DSA or small keys?**

Search process command lines in your EDR or SIEM with this case-insensitive pattern:

```
ssh-keygen\b.*-
t\s*(rsa|dsa)\b|openssl\b.*\b(genrsa|gendsa|dsaparam)\b|openssl\b.*rsa:(512|1024|2048)\b|New-SelfSignedCertificate\b.*-KeyLength\s+(512|1024|2048)\b|\bmakecert(\.exe)?\b
```

### 4.4 If you are an everyday user

-   **Keep your browser, phone, and apps updated.** That is how post-quantum protection reaches you.
-   **Prefer messengers with post-quantum encryption,** such as Signal and iMessage. Both use hybrid designs, so the lattice papers do not undo their protection.
-   **Keep using a password manager and multi-factor authentication.** Phishing is still a far bigger everyday risk.

## 5\. ESET's take

The recent developments highlight the need to prepare for a changing cryptographic landscape. At ESET, we recognize PQC and crypto-agility as important elements of long-term cybersecurity, particularly in addressing emerging quantum computing threats and risks such as "harvest now, decrypt later" attacks.

The transition to quantum-resistant cryptography is a strategic, multi-year undertaking that requires careful planning. International standardization efforts, including NIST's post-quantum standards, alongside national and European initiatives, provide important guidance. However, adopting new algorithms is only part of the challenge. Organizations must also consider how these technologies interact with existing systems, cryptographic libraries, communication protocols, and infrastructure.

Our approach is guided by risk assessments and careful consideration of evolving standards, technological maturity, interoperability, cryptographic dependencies, product lifecycles, and applicable regulatory requirements. These factors are essential when evaluating the integration of new cryptographic solutions into the broader security ecosystem.

ESET products and services currently use established cryptographic mechanisms to protect the confidentiality, integrity, and authenticity of data and communications. However, their use should not be interpreted as confirmation of post-quantum readiness or compliance with specific national PQC recommendations.

|     |     |
| --- | --- |
| **Product area** | **Status** |
| ESET PROTECT and cloud infrastructure | Enhancing cryptographic capabilities across cloud management infrastructure, including the progressive adoption of hybrid post-quantum key exchange. |
| ESET Endpoint and consumer security | Post-quantum key exchange is already supported in TLS protocol filtering. Additional cryptographic capabilities are being evaluated across supported platforms. |
| ESET LiveGrid | Evaluating post-quantum cryptographic approaches for threat intelligence services, with particular attention to performance, compatibility, and reliability. |
| Software updates and digital signatures | Modernizing cryptographic infrastructure and evaluating post-quantum signature technologies for software distribution and integrity verification. |
| ESET Full Disk Encryption | Data-at-rest encryption uses established strong cryptography. Post-quantum considerations focus on related key recovery and management communications handled through ESET PROTECT infrastructure. |
| ESET Endpoint Encryption | Uses established cryptography for full-disk encryption while supporting additional encryption capabilities that require separate assessment. Evaluating potential cryptographic changes with particular attention to compatibility with existing deployments and encrypted data. |
| Cloud services and identity | Introducing hybrid post-quantum capabilities in supported cloud communications and evaluating broader cryptographic modernization opportunities. |

Table 3. Post-quantum cryptography across ESET products and services

At this stage, ESET is not announcing specific product-level commitments or delivery timelines for implementing PQC capabilities. Any confirmed enhancements will be communicated through official ESET channels once their scope, availability, and schedules have been formally established.
