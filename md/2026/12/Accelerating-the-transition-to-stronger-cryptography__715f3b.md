---
title: Accelerating the transition to stronger cryptography
source: https://www.microsoft.com/en-us/security/blog/2026/12/18/accelerating-the-transition-to-stronger-cryptography/
source_host: www.microsoft.com
clip_date: 2026-12-19T04:59:08+08:00
trace_id: 86ea5162-4cc0-47ba-be49-92c1d7472c28
content_hash: c280de9e8e4be61ad9fc5d789c5bc0f044f7abe225a3192ad5bded6d6299bcde
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43a75244-d011-8162-b48b-f042ee379d97
ioc: null
---

We are facing an AI-accelerated threat landscape—increased vulnerabilities, rapid exploitation, autonomous attacks, and now cryptographic risk.

Cryptography underpins everything we do in the digital world. It is the foundation for security for data, identities, and digital infrastructure. Recent discoveries by frontier AI labs show AI can find new attacks on the mathematics behind cryptography, raising the risk [1](#fn:1) that it may find a critical weakness in today’s algorithms, also known as classical cryptography.

Across the industry, we have been on the journey to adopt new standards of cryptography for several years, specifically the [adoption of new post-quantum cryptography (PQC) algorithms](https://www.microsoft.com/en-us/trust-center/security/ai-accelerated-cryptographic-risk) designed to withstand attacks possible with future quantum computer capability. While quantum computing advancements was the initial driver, and PQC the solution, this new AI risk solidifies the need to move to PQC more quickly and implement hybrid cryptography. Hybrid cryptography is the use of multiple algorithms together, such as classical and PQC, to strengthen cryptographic security. This also creates resilience against future risk by providing the agility to update algorithms when the standards change.[2](#fn:2)

In June, I wrote that the quantum-safe timeline had changed and our target to transition critical products and services was 2029. To mitigate this new risk we are taking several actions, starting with the acceleration of our target to end of 2027.

## Taking action to mitigate future cryptographic risk

Adopting post-quantum and hybrid cryptography at scale is a significant effort, one we have been working on for years through the Microsoft Quantum Safe Program (QSP). Here is what we are doing next.

### 1\. Accelerating our timeline

Our work on post-quantum cryptography began with research in 2014. In 2023, we created the QSP to unify our efforts across products, services, and infrastructure.

Since then, we have contributed to standards work at the National Institute of Standards and Technology (NIST) and the International Organization for Standardization (ISO), contributed to the Open Quantum Safe project, and delivered PQC capabilities in SymCrypt, our core cryptographic library used in Windows, Azure Linux,.NET, and other products. This is the foundation for modernizing cryptography across our products and services.

Beyond accelerating the adoption of post-quantum cryptography, we continue to invest in studying, developing, and standardizing new and emerging cryptographic algorithms, including FrodoKEM, a conservative, unstructured lattice-based scheme co-designed by Microsoft and standardized by ISO. We will build on this foundation to accelerate our target to transition critical products and services to hybrid cryptography. This work is underway, and we will provide an update on our plan and roadmap in late January 2027.

### 2\. Collaborating with industry

The transition to post-quantum cryptography extends well beyond any one technology provider. Organizations depend on technologies from across the industry, which makes interoperability, shared standards, and coordinated adoption essential. No single company can do this alone.

Microsoft recently joined Amazon, Anthropic, Apple, Cloudflare, Google, Meta, OpenAI, and Oracle in a joint statement supporting accelerated adoption of post-quantum cryptography.[3](#fn:3)

Today, Microsoft has joined the [Post-Quantum Cryptography Alliance (PQCA)](https://pqca.org/), a Linux Foundation project established in 2024 to advance the development and adoption of cryptography designed to withstand attacks from quantum computers. Microsoft will work with PQCA members and industry partners to stand up a cryptographic agility effort that will establish an industry standard for changing cryptographic algorithms without rewriting applications.

Today, replacing a cryptographic algorithm can require organizations to identify, rewrite, retest, and redeploy applications across their entire technology infrastructure. As AI accelerates the discovery of cryptographic weaknesses, organizations face the prospect of repeating that costly process with increasing frequency. The Linux Foundation PQCA cryptographic agility effort aims to let organizations change cryptographic algorithms through a configuration update, eliminating the need to rewrite individual applications with each upgrade.

### 3\. Developing new solutions to help you mitigate your cryptographic risk

Preparing for post-quantum cryptography starts with knowing where existing cryptography is used across your digital estate. To help, we are building an integrated approach to cryptographic security that brings together the full Microsoft cyber stack to enable organizations to discover cryptographic assets—certificates, algorithms, libraries, and dependencies—across applications, infrastructure, and source code, then assess, prioritize, and remediate the risks they carry.

In early 2027, we will introduce new secure cryptography and PQC Readiness Initiatives in [Microsoft Security Exposure Management](https://www.microsoft.com/en-us/security/business/siem-and-xdr/microsoft-security-exposure-management) and [Microsoft Perception](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system). These new initiatives will bring cryptographic signals together into one cryptographic inventory to give organizations a comprehensive view of cryptographic risk: where vulnerable or outdated cryptography is used, which assets and systems may be affected, and where to modernize first. New Perception playbooks and agents will help customers assess their hybrid cryptography readiness, pinpoint gaps, and remediate them at machine speed.

For source code, [MDASH](https://aka.ms/MDASH_PQC_Securityblog) helps teams find cryptographic risks and surfaces findings as code scanning alerts in GitHub, where developers already work.

Customers can find additional guidance and actions they can take at [Secure Now](https://aka.ms/securenow). Any customer with a Microsoft Entra ID will be able to access the guidance. 

## What you can do today

### Get to a modern and resilient stack with strong security fundamentals

Move to the cloud, modernize on-premises systems, and stay up to date on patches. Prioritize internet-facing infrastructure, sensitive data that crosses the open internet, remote access paths back into your network, and the systems your business depends on most to serve customers.

### Adopt stronger cryptography with hybrid implementation

Discover cryptographic dependencies by building a living inventory of the protocols, systems, and algorithms across your environment, including those supplied by partners. Move to a crypto-agile stack that implements hybrid cryptography built on PQC standards. Start by implementing modern protocols such as TLS 1.3 for all networks.

### Limit exposure and isolate where necessary

Where a system cannot be upgraded, replaced, or retired in time, mitigate risk by segmenting it from the rest of your network, restricting access, and monitoring closely. This helps to protect other systems against attacks on weak cryptography.

## Looking ahead

The move to post-quantum cryptography will be one of the most consequential security transitions our industry has faced. The process to accelerate our timeline is underway, and we will provide additional details on our plan and roadmap in late January 2027. As part of this plan, we will be updating our technical guidance and mobilizing our field and partner ecosystem to help customers transition.

Cryptography is fundamental to digital security and trust. Modernizing it is a responsibility shared across technology providers, governments, and the organizations that depend on them. We look forward to working with our customers, partners, and the broader industry on this important and critical work.

## Supporting resources and companion content

-   [What is hybrid cryptography](https://aka.ms/QSP/Hybrid)
-   [What is TLS 1.3 with PQC](https://aka.ms/QSP/TLS)
-   [Linux Foundation PQC Alliance](https://aka.ms/QSP/PQCA)
-   [Follow our plan for cryptography](https://aka.ms/QSP/website)
-   [Customer guidance](https://aka.ms/SecureNow)
-   [Strengthen security through modernization](https://aka.ms/QSP/Modernization/Blog)

To learn more about Microsoft Security solutions, visit our  [website.](https://www.microsoft.com/en-us/security/business) Bookmark the  [Security blog](https://www.microsoft.com/security/blog/)  to keep up with our expert coverage on security matters. Also, follow us on LinkedIn ([Microsoft Security](https://www.linkedin.com/showcase/microsoft-security/)) and X ([@MSFTSecurity](https://twitter.com/@MSFTSecurity)) for the latest news and updates on cybersecurity.

1.  [NSA Advises Immediate Transition to Post-Quantum Cryptography to Protect National Security Systems](https://aka.ms/QSP/NSA), National Security Agency/Central Security Service.[↩](#fnref:1 "return to article")
    
2.  [Use hybrid cryptography for data in transit](https://aka.ms/QSP/hybrid), Microsoft Learn.[↩](#fnref:2 "return to article")
    
3.  [Joint statement on transition to post-quantum cryptography](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography)
    
    The post [Accelerating the transition to stronger cryptography](https://www.microsoft.com/en-us/security/blog/2026/12/18/accelerating-the-transition-to-stronger-cryptography/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog) [↩](#fnref:3 "return to article")
