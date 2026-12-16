---
title: Microsoft named an Overall Leader in the KuppingerCole Analysts Leadership Compass AI-SPM 2026
source: https://www.microsoft.com/en-us/security/blog/2026/12/15/microsoft-named-an-overall-leader-in-the-kuppingercole-analysts-leadership-compass-ai-spm-2026/
source_host: www.microsoft.com
clip_date: 2026-12-16T08:39:39+08:00
trace_id: 0f0d22aa-bcf5-4150-a27c-2c02bcb7b7c1
content_hash: 7c26986628f41382eddfe45960f9488ad2e8349885fe6743852655a1abe81f2f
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
notion_page_id: 43875244-d011-81f7-bd1b-c830fe698002
ioc: null
---

AI security is shifting from cataloging models to governing what AI agents can reach and do. Agents now read sensitive data, call tools and APIs, work with other agents, and run business processes with growing autonomy. Every one of those actions draws on an identity, a permission, a data source, and a runtime path. Understanding the risks agents can introduce to an organization is an important step to preventing security threats.

That is the challenge KuppingerCole Analysts examines in its new report, [*KuppingerCole Analysts Leadership Compass AI-SPM 2026*](https://www.kuppingercole.com/reprints/84d50eaac5ef512fa458b00a7bbc129a).

[Read the KuppingerCole AI-SPM report](https://www.kuppingercole.com/reprints/84d50eaac5ef512fa458b00a7bbc129a)

Within this market, KuppingerCole Analysts names Microsoft a Leader across all four of its Leadership categories: Overall, Product, Innovation, and Market. In the report, the author Mike Small writes:

> *Microsoft earns Overall Leadership through broad AI-SPM functionality combined with distinctive use of its security, identity, data, endpoint, development, and cloud intelligence to discover AI environments and correlate AI-specific risks across technology domains.*

We believe this reflects where the category is heading: AI posture management that understands AI in the full context of the enterprise it runs in.

## Why AI security posture management (AI-SPM) is being redefined

Early AI security focused on a narrow question: which models and AI services are running, and are they configured correctly? That question still matters, but it no longer describes the risk. When an agent can act on behalf of a user, the real exposure sits in the connections between the agent, the identities it uses, the data it can reach, and the tools it can call.

Modern environments introduce complexity across:

-   Models, AI applications, copilots, and agents built on multiple clouds and platforms.
-   Human and non-human identities, including agents acting on behalf of users.
-   Sensitive data in knowledge sources, prompts, responses, and retrieval-augmented generation (RAG) pipelines.
-   Tools, APIs, connectors, and Model Context Protocol (MCP) servers that extend what agents can do.
-   Shadow AI adopted outside of approved processes, from software as a service (SaaS) apps to desktop tools.

Organizations now need platforms that can:

-   Discover AI assets and map how they relate to identities, data, and infrastructure.
-   Assess permissions and access paths for agents as carefully as for people.
-   Identify where sensitive data is exposed to AI systems and through AI responses.
-   Use runtime evidence to separate exploitable risk from theoretical findings.
-   Track AI risk against emerging regulations and frameworks.\[

## What distinguishes leading platforms

KuppingerCole Analysts evaluated vendors across a set of AI-specific capability areas, including:

-   AI asset discovery and inventory, including shadow AI.
-   AI identity and access security.
-   AI data security and privacy.
-   AI model security.
-   AI application, agent, and integration security.
-   AI runtime risk assessment.
-   AI governance and compliance.
-   AI security risk assessment and prioritization.

Taken together, these themes point to one outcome for customers: the ability to find the AI risks that matter most and act on them with the context needed to reduce exposure.

## How Microsoft helps organizations manage real AI risk

### 1\. See the full AI estate in context

You cannot secure what you cannot see. Microsoft helps organizations discover models, AI applications, agents, MCP servers, and related components. This visibility is not limited to Azure: AI workloads running in Amazon Bedrock and Google Vertex AI are covered as well. Discovery also takes in AI used through SaaS applications and AI apps installed on endpoint devices. To uncover shadow AI, security teams can draw on signals from across cloud, SaaS, network, source code, endpoint, and identity. For example, a security team can see an agent built in [Microsoft Foundry](https://azure.microsoft.com/en-us/products/ai-foundry/) alongside the identities and data sources it depends on.

**What this means:** Security teams get a connected view of their AI estate across environments, instead of a list of disconnected assets.

[Get started with Cloud Security in Microsoft Defender](https://www.microsoft.com/en-us/security/business/cloud-security/microsoft-defender-cloud)

### 2\. Secure agents and the data they can reach

Agents need an identity, clear ownership, and access that fits the task. [Microsoft Entra Agent ID](https://www.microsoft.com/en-us/security/business/identity-access/microsoft-entra-agent-id) and Microsoft Agent 365 give each agent an accountable owner and make its access and lifecycle visible. Organizations can also limit an agent’s permissions separately from those of the person it acts for. [Microsoft Purview](https://www.microsoft.com/en-us/security/business/microsoft-purview) helps uncover sensitive data that AI systems can reach, whether it sits in RAG knowledge sources or shows up in prompts and responses, so teams can find oversharing before it becomes a disclosure. For example, a team can see that an agent connected to a broadly shared file library can reach payroll data, and narrow that access.

**What this means:** Organizations can give agents the access they need to deliver value, while helping reduce exposure of sensitive data.

### 3\. Prioritize and govern the risks that matter

Not every finding deserves the same urgency. Microsoft links AI findings with surrounding context such as identity privileges, access to sensitive data, vulnerabilities, internet exposure, runtime alerts, threat intelligence, and attack paths. Context from Microsoft Defender then helps teams focus first on the risks that can actually be exploited. Agent risk can also inform access controls, so permissions can be restricted as risk changes. To keep up with regulatory and industry frameworks, Microsoft Purview Compliance Manager includes built-in assessments for the EU AI Act, NIST AI Risk Management Framework, ISO/IEC 42001, and ISO/IEC 23894. For example, a publicly exposed inference endpoint with access to sensitive data can be flagged ahead of lower-impact findings, with evidence ready for compliance review.

**What this means:** Security and compliance teams can focus remediation where it reduces the most risk and show progress to leadership and regulators.

## What this signals for security leaders

As agents take on real work inside the business, the criteria for evaluating AI security are changing. Security leaders should now ask:

-   Can we discover AI agents and models across every cloud and SaaS environment we use, including shadow AI?
-   Do we understand which identities our agents use, and can we limit their permissions independently of the people they act for?
-   Can we see which sensitive data our AI systems can reach, and where it may be exposed through prompts and responses?
-   Do our AI findings connect to the identity, data, and threat context our security operations team already uses?
-   Can we show progress against frameworks such as the EU AI Act and NIST AI RMF?

## Strengthen AI security posture management with Microsoft

AI security posture management is no longer just about counting agents. It is about understanding what AI can reach and do across the enterprise and acting on the risks that matter. We believe Microsoft’s recognition as an Overall Leader in the KuppingerCole Analysts Leadership Compass AI-SPM 2026 reflects our approach: bringing AI security together with identity, data, cloud, and security operations context.

[Explore the KuppingerCole Leadership Compass for AI-SPM](https://www.kuppingercole.com/reprints/84d50eaac5ef512fa458b00a7bbc129a)

## Explore AI security resources

-   Read the [*KuppingerCole Analysts Leadership Compass AI-SPM 2026*](https://www.kuppingercole.com/reprints/84d50eaac5ef512fa458b00a7bbc129a) to see how leading vendors are evaluated and how the category is shifting toward governing AI agents.
-   Explore how Microsoft Security helps [secure and govern AI](https://www.microsoft.com/security/business/solutions/security-for-ai).

To learn more about Microsoft Security solutions, visit our [website.](https://www.microsoft.com/en-us/security/business) Bookmark the [Security blog](https://www.microsoft.com/security/blog/) to keep up with our expert coverage on security matters. Also, follow us on LinkedIn ([Microsoft Security](https://www.linkedin.com/showcase/microsoft-security/)) and X ([@MSFTSecurity](https://twitter.com/@MSFTSecurity)) for the latest news and updates on cybersecurity.

The post [Microsoft named an Overall Leader in the KuppingerCole Analysts Leadership Compass AI-SPM 2026](https://www.microsoft.com/en-us/security/blog/2026/12/15/microsoft-named-an-overall-leader-in-the-kuppingercole-analysts-leadership-compass-ai-spm-2026/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
