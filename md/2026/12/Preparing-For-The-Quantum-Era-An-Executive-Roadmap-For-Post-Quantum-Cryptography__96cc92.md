---
title: "Preparing For The Quantum Era: An Executive Roadmap For Post-Quantum Cryptography"
source: https://www.zscaler.com/blogs/security-research/preparing-quantum-era-executive-roadmap-post-quantum-cryptography
source_host: www.zscaler.com
clip_date: 2026-12-22T10:50:45+08:00
trace_id: 5de87f16-f7a3-4771-ade7-ae5053098239
content_hash: 9fbfa602ea1097b3eb9034f834d61e7fa618899d40024840fb2d71cd035afc04
status: synced
tags: []
series: null
feed_source: ThreatLabz·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 43e75244-d011-8161-9bbe-f65c3ae75237
ioc: null
---

![A cryptographic blog cover with digital bits and numbers. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/506bf8b7d869b8d9.jpg "Preparing For The Quantum Era: An Executive Roadmap For Post-Quantum Cryptography")

[Home](https://www.zscaler.com/)

\>

## Introduction

Post-quantum cryptography (PQC) has been on the radar of enterprise security leaders for the past several years but has largely been treated as a multi-year compliance horizon. However, recent advances in AI-assisted cryptographic research have heightened the urgency of transitioning to quantum-resistant cryptography, turning PQC readiness from a long-term planning exercise into an immediate architectural priority.

It is critical for security leaders and boards to separate signals from noise. While recent advances in the math solving abilities of Frontier AI models are putting pressure on current encryption standards that secure digital communication, there is no immediate security threat and current PQC standards remain secure.

Here’s a roundup of recent updates:

On December 2, 2026, the National Security Agency (NSA) issued an [advisory](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/) calling for an accelerated transition to PQC to protect national security systems. That same day, the UK’s National Cyber Security Centre (NCSC) [reinforced](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research) the need for urgent migration efforts. These developments build on broader global efforts, including the European Commission's recommendation for a coordinated PQC transition roadmap, [published](https://digital-strategy.ec.europa.eu/en/library/recommendation-coordinated-implementation-roadmap-transition-post-quantum-cryptography#:~:text=This%20Commission%20Recommendation%20encourages%20Member%20States%20to%20develop,the%20different%20Member%20States%20and%20their%20public%20sectors.) in April 2024.

Industry trust anchors are moving just as decisively. On December 3, Google Chrome announced that they are moving to [distrust elliptic curve cryptography (ECC) P-256 certificate authority (CA) keys](https://blog.google/security/keeping-https-connections-safe-in-chrome/) beginning in March 2027, giving organizations months, not years, to adapt affected certificate hierarchies.

**Whether enforced by national security directives or browser-enforced root cutoffs, the signal to CISOs is unmistakable: widely deployed cryptographic baselines can shift on compressed, externally dictated timelines, making continuous visibility and architectural agility non-negotiable.**

## How To Establish An Enterprise Quantum Readiness Program

Step zero is to designate an executive sponsor and migration lead for the program, consistent with the federal guidance outlined in the Office of Management and Budget (OMB) Memorandum [M-26-15](https://csrc.nist.gov/Topics/Laws-and-Regulations/executive-documents/OMB-M-26-15). A durable enterprise PQC program starts with empirical discovery on the wire, replaces static spreadsheets and vendor questionnaires with continuous visibility, and sequences remediation based on data longevity and business risk. We recommend structuring enterprise PQC execution across three prioritized tiers:

**Tier 1: Crown-jewel applications and long-lived sensitive data**: Inventory cryptographic usage and prioritize systems handling regulated financial records, patient health data, national security or sovereign data, core intellectual property, and authentication/identity infrastructure. Sequence internet-facing applications and remote access entry points first, where untrusted network paths can increase the risk of passive packet capture by adversaries, before progressing to internal east-west private application traffic.

**Tier 2: Critical third-party vendors, SaaS platforms, and API ecosystems:** Your data's quantum resilience is bounded by the weakest link in your digital supply chain. Continuously audit actual TLS versions and key exchange groups negotiated with SaaS providers, payment processors, and B2B API endpoints, and incorporate formal PQC roadmap milestones and crypto-agility service-level agreements (SLAs) into third-party procurement and governance.

**Tier 3: Remaining enterprise workloads, legacy infrastructure, and IoT/OT:** Establish a phased modernization schedule tied to software lifecycle refreshes. Where legacy mainframes, medical devices, or industrial OT controllers cannot natively support TLS 1.3 with hybrid key exchange using ML-KEM, implement Zero Trust compensating controls to minimize public network exposure via Zscaler Private Access (ZPA) user-to-app segmentation.

## Operationalizing NSA Guidance For PQC Migration

The NSA’s December 2026 advisory outlines [six immediate actions](https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF) to accelerate the transition to PQC. The following table maps these recommendations to best practices and highlights how Zscaler can help organizations operationalize them.

| **NSA Guidance** | **Best Practice** | **How Zscaler Can Help** |
| --- | --- | --- |
| Inventory where cryptography is currently used | Build and maintain a cryptographic inventory that identifies where cryptography is used, which algorithms and certificates are in place, and which systems should be prioritized for PQC migration. | The [PQC Visibility Report and Logging](https://www.zscaler.com/blogs/product-insights/introducing-post-quantum-cryptography-pqc-interactive-reporting-and-logging) feature in the [Zscaler Zero Trust Exchange (ZTE)](https://www.zscaler.com/products-and-solutions/zero-trust-exchange-zte) can help organizations gain visibility into cryptographic usage and identify where classical or weak cryptography remains in use. |
| Move TLS services to TLS 1.3 with approved crypto profiles | Upgrade TLS services to TLS 1.3 using approved cryptographic profiles, and prioritize internet-facing, high-value, and sensitive data applications first. | Zscaler’s quantum-ready Zero Trust [Security Access Service Edge (SASE)](https://www.zscaler.com/innovations-launch/quantum-security) supports hybrid PQC key exchange. Additionally, TLS version requirements can be prescribed as part of inspection policies. Crypto agility can help set TLS cipher suites, protocol versions, and key-exchange groups, providing flexibility in crypto usage. |
| Stand up PQC Certificate Authorities (CA) and roots of trust | Establish PQC-ready CAs and roots of trust to support quantum-safe authentication, certificate issuance, and future migration of PKI-dependent systems. | Enterprises can leverage Zscaler to bring their own trusted certificates or distrust existing certificates from the trust store for TLS inspection.<br><br>Organizations should modernize their PKI for PQC-signed certificates by selecting providers that support standardized PQC signature algorithms and the establishment, governance, and lifecycle management of enterprise root and intermediate CAs. |
| Replace or reconfigure certificates, PKI, and code<br><br>signing | Replace or reconfigure certificates, PKI, and code signing processes to use approved, PQC-ready algorithms and support crypto-agile certificate management. | Zscaler can provide the visibility as well as cryptographic agility through Zscaler and custom CA trust updates and configurable TLS policies, while enterprise PKI and software supply-chain teams manage certificate replacement, certificate lifecycle, and migration to PQC code signing. |
| Update and upgrade software and firmware to enable<br><br>PQC | Update software, firmware, and cryptographic libraries to versions that support PQC or hybrid cryptography, prioritizing systems that protect sensitive or long-lived data. | [ZTE](https://www.zscaler.com/products-and-solutions/zero-trust-exchange-zte) provides a cloud-delivered control point that can help organizations adopt new cryptographic capabilities centrally. This supports crypto agility by reducing reliance on device-by-device upgrades for some traffic paths, while organizations continue updating applications, software, and firmware. |
| Triage non-upgradable systems and add live detection for residual weak cryptography | Identify systems that cannot be upgraded, assess their risk, apply compensating controls, and monitor for residual weak cryptography until they can be replaced or retired. | The [PQC Visibility Report and Logging](https://www.zscaler.com/blogs/product-insights/introducing-post-quantum-cryptography-pqc-interactive-reporting-and-logging) feature in [ZTE](https://www.zscaler.com/products-and-solutions/zero-trust-exchange-zte) can help identify residual weak cryptography, while [Zscaler Internet Access (ZIA)](https://www.zscaler.com/products-and-solutions/zscaler-internet-access) and [Zscaler Private Access (ZPA)](https://www.zscaler.com/products-and-solutions/zscaler-private-access) can help reduce exposure. |

Table 1: NSA guidance for PQC migration, corresponding best practices, and supporting Zscaler capabilities.

## How Zscaler Can Help

For several years, Zscaler has been investing in post-quantum security, contributing to the development of industry standards, and delivering capabilities that help enterprises accelerate their cryptographic migration while maintaining comprehensive cyber and data protection.

### Establishing cryptographic posture

Zscaler's inline architecture provides automated, continuous cryptographic discovery based on actual traffic, giving organizations ground-truth visibility into cryptographic capabilities across users, devices, and specific transactions. The [Zscaler PQC Visibility Report](https://www.zscaler.com/blogs/product-insights/introducing-post-quantum-cryptography-pqc-interactive-reporting-and-logging) is a dedicated dashboard within the [Zscaler Zero Trust Exchange (ZTE)](https://www.zscaler.com/products-and-solutions/zero-trust-exchange-zte) that gives security teams a real-time view of:

-   **Enterprise-wide cryptographic traffic segmentation:** Granular analytical metrics designed to assist security teams in sequencing phased modernization priorities across corporate workloads.
-   **PQC-compliant user activity:** Real-time identification of specific users and sessions active in negotiating post-quantum key exchange mechanisms across TLS traffic.
-   **Outdated cryptographic protocol dependencies:** Identification of legacy TLS implementations incapable of supporting modern post-quantum cipher suites or hybrid algorithms.
-   **Vulnerable legacy key exchange exposure:** Ground-truth discovery mapping where classical, quantum-vulnerable key exchanges persist and may present high operational risk.

The following figure shows how the Zscaler PQC visibility report provides visibility into post-quantum key exchange adoption and TLS protocol use across enterprise traffic.

![Zscaler PQC Visibility Report (Analytics > Interactive Reports > Web Activity > Post Quantum Cryptography Visibility). ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/24f820e28c962965.jpg)

Figure 1: Zscaler PQC Visibility Report (Analytics > Interactive Reports > Web Activity > Post Quantum Cryptography Visibility).

Relevant cryptographic information is readily available in the detailed transaction logs and can be streamed through Zscaler's Nanolog Streaming Service (NSS) at enterprise scale. This enables organizations to support the development of a Cryptographic Bill of Materials (CryptoBOM), a structured inventory of all cryptographic dependencies across the enterprise.

The following figure shows transaction level visibility into client-side and server-side key exchange algorithms.

![Transaction-level cryptographic visibility.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f38c4ad65b1632f0.jpg)

Figure 2: Transaction-level cryptographic visibility.

### Enabling quantum-safe TLS inspection for cyber & data protection

By leveraging hybrid post-quantum key exchange mechanisms, Zscaler’s inline architecture pairs classical Elliptic-Curve Diffie-Hellman Ephemeral (ECDHE) algorithms with ML-KEM, standardized under FIPS 203. This hybrid strategy is widely recommended as a resilient transition path over sole reliance on post-quantum ciphers, providing robust Defense-in-Depth (DiD) where adversaries must break both classical mathematical problems and PQC primitives to compromise traffic.

The following figure illustrates how the Zscaler Zero Trust Exchange (ZTE) supports quantum-safe communications across enterprise traffic ensuring comprehensive cyber and data protection with TLS inspection.

![Quantum-safe connectivity through the ZTE.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/acdd2c9500ec424e.jpg)

Figure 3: Quantum-safe connectivity through the ZTE.

### Delivering cryptographic agility at scale

Zscaler enables enterprise security teams to establish fine-grained control over algorithm enforcement across diverse operational contexts. Security administrators can construct targeted policies mandating hybrid key exchange mechanisms across standard enterprise traffic paths while strictly requiring standalone ML-KEM algorithms for environments subject to regional compliance requirements and mandates. These governance controls can be tailored dynamically across specific user groups, data sensitivity tiers, or regulatory frameworks.

## Zscaler Cloud Telemetry: PQC Adoption in 2026

Because the [Zscaler Zero Trust Exchange (ZTE)](https://www.zscaler.com/products-and-solutions/zero-trust-exchange-zte) sits inline across global enterprises and critical infrastructure providers, our cloud telemetry offers a unique view of the adoption of PQC across real enterprise traffic and reveals where gaps remain.

Across the Zscaler cloud, client adoption of quantum-safe algorithms is progressing, with quantum-safe key exchange algorithms offered in more than half of observed transactions each month from January through November 2026, as shown in the figure below.

![PQC vs. non-PQC transactions from January through November 2026.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/337d10c89d8ac353.jpg)

Figure 4: PQC vs. non-PQC transactions from January through November 2026.

From January through November 2026, more than 50% of observed transactions offered PQC each month, peaking at nearly 56% in June. This trend is consistent with broader PQC adoption in browsers such as Chrome, Firefox and others.

The following figure shows the monthly volume of PQC-secured transactions nearly doubled across the Zscaler cloud from June through November 2026.

![Monthly volume of PQC-secured transactions from June through November 2026](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7c1a2724faa1f288.jpg)

Figure 5: Monthly volume of PQC-secured transactions from June through November 2026

**With the recent developments pointing out potential risks with existing cryptographic standards, we expect PQC adoption to increase rapidly over the coming months.**

## Conclusion

While PQC readiness is not a new enterprise security priority, recent developments have increased the urgency of migration. Migrating to quantum-safe algorithms is only part of the equation. As advances in AI-assisted cryptographic research continue to reshape the cryptographic landscape, enterprises must approach this transition with agility to adapt to evolving security and compliance requirements while maintaining business continuity.

Equally important, organizations must ensure that their security stack is engineered to inspect post-quantum traffic at hyperscale. Organizations must not introduce new security blind spots that threat actors can exploit for malware delivery and data exfiltration.

By unifying continuous cryptographic discovery, wire-speed TLS inspection with quantum-safe algorithms, sovereign key control, and Zero Trust segmentation on a single cloud-native platform, Zscaler empowers security leaders to secure their organizations for the quantum era while strengthening their defenses in the present.

To explore how Zscaler can accelerate your organization's PQC roadmap, visit [Zscaler Quantum Security](https://www.zscaler.com/innovations-launch/quantum-security), or speak with your account team to review the PQC Visibility Report in your environment today.
![form submtited](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/af26d66090765a17.svg)
