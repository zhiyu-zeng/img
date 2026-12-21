---
title: "In the crosshairs: How to secure cloud workloads"
source: https://www.eset.com/blog/en/business-topics/cloud-and-application-security/securing-cloud-workloads/
source_host: www.eset.com
clip_date: 2026-12-22T01:06:34+08:00
trace_id: 9585d14b-97cd-4975-bc6d-6aba24cd3d80
content_hash: 9a864d6bcfbe35bec59f65b4d2bac745e07f7e72d11dd01c8298095be696e238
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
notion_page_id: 43d75244-d011-81e9-922d-ef3fe6835071
ioc: null
---

Regulations are raising the stakes for third-party risk management and operational resilience; both essential to staying secure and avoiding fines. For IT managers who aren’t ready to commit, these demands could be the straw that breaks the cyber defense camel’s back.

Mind you, they likely weren’t ready to begin with, which helps explain why laws like the EU’s Digital Operational Resilience Act (DORA) might now feel so burdensome. The regulation emphasizes operational resilience, including the management of third-party risks, such as those posed by cloud service providers. Banks, insurers, investment firms, and others are now staring down the compliance barrel and asking: Am I covered?

> **Key points of this article**:
> 
> -   Pursuing new productivity heights with cloud solutions doesn’t mean that there aren’t measurable risks involved.
> -   Public cloud-enabled solutions like Virtual Machines are not vulnerability-free, with related layers like cloud-based identity services also not lagging behind on the risk front.
> -   Seeing this and more, regulators are clamping down hard on third-party risk, issuing regulations like DORA to set a baseline standard of resilience as well as responsibility for financial actors and some of their providers.
> -   Firms face pressure on two fronts: increasingly advanced attackers and regulatory penalties for inadequate incident responses. Companies in the midmarket, in particular, have a lot to lose.
> -   The solution? Make cloud workload protection simple, effective, and accessible by extending baseline security with all its bells and whistles (optimized view, seamless management) to the cloud.
> -   ESET Cloud Workload Protection is a natural extension to endpoint security, bringing trusted expertise beyond endpoints for an easier time defending against the evolving threat landscape.

## DORA and cloud security: Who’s responsible

We’ve covered [DORA on the ESET Blog](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/cybersecurity-financial-sector/) before; it really is a unique piece of legislation meant to shepherd financial actors toward a better baseline security posture. It also emphasizes accountability: A business and its leadership can both be held liable for noncompliance.

That’s rather nice, isn’t it? Of course, it’s not as simple as it sounds. The requirements are rather stringent, particularly in third-party risk management 1, saying that the contract initiator takes responsibility for assessing and monitoring the resilience of its vendors.

In other words, if you’re running virtual machines (VMs) in a public cloud environment, and your service gets exploited, it’s you who’s liable for possibly exposing sensitive data running on those exploited VMs.

### Cloud security risks: From VMs to identities

You might think that it’s unlikely to happen. Sadly though, there have been real cases of ransomware actors [leveraging critical virtualization vulnerabilities](https://thehackernews.com/2026/01/chinese-linked-hackers-exploit-vmware.html), with a major breach of Oracle Cloud’s Single Sign-On (SSO) and Lightweight Directory Access Protocol (LDAP) systems from 2025 resulting in the [exfiltration of 6 million records](https://therecord.media/cisa-warns-of-potential-data-breaches-tied-to-oracle-issue/) from over 140,000 tenants. While the latter didn’t affect VMs, it was a compromise affecting the identity layer used by VM tenants, putting downstream customers at risk.

And this might be just the tip of the iceberg. A cloud workload’s risk doesn’t stop at its virtual doorstep. Service accounts, API keys, and other machine identities determine what a workload can reach across the cloud. Compromise a VM with excessive permissions, and an attacker could gain more than computing power: Access to storage, business data, or other services may follow.

Protecting the workload and limiting what its identity can do are, therefore, complementary jobs.

## Global cloud adoption, growing risks

People are moving beyond endpoints, and security must follow. Companies, especially those in a midmarket position (imagine, let’s say, a smaller investment bank serving midsized firms) and Managed Service Providers (MSPs), have been steadily adopting cloud services (like VMs) to enhance their productivity. In [Q3 2026](https://www.srgresearch.com/articles/cloud-market-growth-rate-surges-to-well-over-50-per-year-q3-revenues-reach-168-billion), Amazon, Microsoft, and Google accounted for 26%, 19%, and 16% of the worldwide cloud infrastructure services market, respectively.

Also, worldwide spending on cloud infrastructure services has reached approximately $168 billion, up 55% year over year.

These numbers are staggering, and it can be assumed that these rates will increase. However, so will attempts at exploiting cloud environments, with the average cost of a public cloud breach amounting to a striking [$5.38 million per incident](https://www.ibm.com/reports/data-breach/), as per IBM’s 2026 Cost of a Data Breach Report.

Why the high number? The reality is that cloud workloads are dynamic, distributed, and often invisible to traditional security tools. Thus, attackers target these, and with increasing sophistication. If you had one misconfigured workload exposing sensitive customer data, the fallout would be swift, and very costly.

### DORA noncompliance: The financial consequences

Let’s park in front of those costs for a second. Remember how we mentioned third-party risk management being a major staple of DORA? Applying to a broad range of financial entities operating in the EU, noncompliance with DORA can lead to substantial financial penalties, with the exact amounts determined by individual member states.

For context, the related [NIS2 Directive provides for fines](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/nis2-penalties-enforcement/#enforcement-mechanisms/) of at least €10 million or 2% of global annual turnover (whichever is higher) as the minimum required maximum penalties for essential entities. However, DORA takes precedence 2 over NIS2 where their cybersecurity requirements overlap.

> Due to these rules, even a bank headquartered in the UK or US with a branch or regulated subsidiary in an EU country must comply with DORA's applicable requirements. Being headquartered outside the EU offers no automatic exemption.

Third-party IT service providers aren’t omitted here, as those deemed critical by the European Supervisory Authorities can face periodic penalty payments 3 of up to 1% of their average daily worldwide turnover, imposed daily for up to six months, for failing to comply with certain supervisory requirements.

So, if your investment firm’s cloud SaaS fails, it’s not just the firm that could be found culpable.

## Scaling cloud workload protection

So how do you address cloud woes for DORA? As companies often juggle workloads across on-premises infrastructure and cloud platforms (like Amazon Web Services, Azure, or the Google Cloud Platform), security gaps can emerge. The complexity, though, is only growing. Eighty-two percent of organizations now operate hybrid infrastructure, while 63% use more than one cloud provider, according to the [Cloud Security Alliance](https://cloudsecurityalliance.org/artifacts/the-state-of-cloud-and-ai-security-2025/). And yet, only 20% prioritize unified risk assessment, which is troubling to say the least, especially when regulations demand transparency.

### The VM security blind spot

And this is where VMs complicate the picture even further. A single compromised VM, be it through stolen credentials, misconfigurations, or unpatched services, can quickly escalate into a cross-environment incident. Of note here would be VM escape attacks, in which attackers make programs break out of their VMs to interact with the host OS—as demonstrated via some past [VMware ESXi zero-days](https://thehackernews.com/2026/01/chinese-linked-hackers-exploit-vmware.html).

Clearly, this calls for a rethink of risk management. Organizations require runtime protection to block such exploits, auto-isolating problematic VMs, while also sharing telemetry for rapid containment, all without spending excessive amounts on more proprietary security solutions.

Hence, scaling is the answer here: one policy, across an entire environment, without adding complexity, and all while shining a light on often-invisible cloud workloads. That’s the name of the game.

## How ESET Cloud Workload Protection protects cloud VMs

Companies with low security expertise or smaller security teams or those preferring to set and forget their solutions need not worry about throwing a wrench into their established security postures. Complex resilience [need not be complicated](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/cybersecurity-complexity/).

ESET, known for offering lightweight solutions that act as a whole through a combination of multiple distinct security layers, flexibly addresses security issues—from basic malware installs to more advanced ransomware attacks—via a combination of smart coding, automation, and a lot of work behind the scenes figuring out how best to protect our clients from the latest threats.

> Don’t believe us? Just check the number of [ESET Threat Intelligence](https://www.eset.com/us/business/services/threat-intelligence/) feeds and reports on offer. All that data and more is inspected and dissected regularly to empower our threat detection engines.

When we consider all the previously mentioned troubles, from the nasty cloud threat landscape to the regulations demanding an iron grip on resilience, it’s obvious that going at it alone, without changing one’s ways, is not advisable.

Therefore, to face this reality, ESET is moving beyond endpoints with its [ESET Cloud Workload Protection](https://www.eset.com/us/business/solutions/cloud-workload-protection/) (ECWP) module to protect VMs in public cloud environments, ingesting cloud VM data into ESET PROTECT XDR, significantly enriching telemetry for detection and response while consolidating security management across endpoint and cloud environments inside a single pane of glass.

> ECWP combines two kinds of protection to suit individual workload needs:
> 
> -   **Agent-based protection**: Lightweight agents provide powerful, continuous real-time defense.
> -   **Agentless protection**: Low-impact, periodic scanning extends coverage when deploying an agent isn’t practical.

Together, these approaches help protect more of your cloud environment without compromising performance.

The main benefit is stronger protection for cloud workloads, alongside visibility and reporting that can help organizations demonstrate relevant security measures and support audits. Those benefits extend beyond DORA, [supporting compliance efforts](https://www.welivesecurity.com/en/business-security/beyond-checkbox-demystifying-cybersecurity-compliance/) under the Health Insurance Portability and Accountability Act (HIPAA) and the Payment Card Industry Data Security Standard (PCI DSS), for example.

> **Not just another line on your security receipt**
> 
> In a major blow to competitors who usually have separate offerings for cloud workload protection, we offer protection of VMs as part of our regular subscription tiers, starting from **ESET PROTECT Advanced** and **ESET PROTECT Core** \*, to cover even the smallest of businesses. More protection at the same price.
> 
> ECWP enhances ESET’s cloud security portfolio, currently composed of productivity apps protection ([ESET Cloud Office Security](https://www.eset.com/us/business/solutions/cloud-security/)), and we are determined to deliver more cloud security offerings soon.

## Conclusion: Clear skies

The cloud has irreversibly become another exponential driver of threat exposure. Its risks are often understated, but recent events suggest that’s about to change. Company leadership might become worried that their baseline postures are compromised, one way or another, and that resilience is just a joke when there’s always a new threat on the horizon.

This couldn’t be further from the truth. Answering novel threats with preventive measures in earnest and taking on the expertise of tried and tested security vendors could prove to make just the right amount of difference.

*\*ESET PROTECT Core is part of a new B2B portfolio, currently offered in the US, Italy, and Slovakia, with more markets to follow in the future.*

## FAQ: Cloud workload protection

**What is cloud workload protection?**

Cloud workload protection secures the applications and virtual machines (VMs) that run in the public cloud, like AWS, Azure, and the Google Cloud Platform. It provides runtime protection against exploits and can automatically isolate a compromised VM. It also gives security teams visibility into cloud workloads that traditional endpoint tools often cannot see.

**Why are cloud workloads a growing target for cyberattacks?**

Cloud workloads are dynamic and distributed, and they are often invisible to traditional security tools, which makes them attractive to attackers.

**What are the main security risks for virtual machines in the public cloud?**

The most common risks are stolen credentials, misconfigurations, and unpatched services, any of which can turn one compromised virtual machine (VM) into an incident that spreads across the environment. VM escape attacks, such as the VMware ESXI zero-days, let attackers break out of a VM and reach the host system. Weaknesses in cloud identity services, like single sign-on (SSO) and Lightweight Directory Access Protocol (LDAP), add further risks.

**How does DORA affect cloud security and third-party risk?**

The EU’s Digital Operational Resilience Act (DORA) requires financial entities to assess, manage, and monitor ICT risks associated with third-party service providers, including cloud providers. Its requirements also extend to non-EU financial institutions operating through branches or regulated subsidiaries in the EU. Noncompliance can result in financial penalties determined by individual member states, while designated critical ICT providers may face periodic penalty payments of up to 1% of their average daily worldwide turnover.

**What is ESET Cloud Workload Protection?**

ESET Cloud Workload Protection is an agent-based or agentless module of the ESET PROTECT Platform that protects virtual machines in public clouds. It feeds cloud VM data into ESET PROTECT XDR, so endpoints and cloud security are managed from a single dashboard. It helps generate audit evidence for the Digital Operational Resilience Act (DORA), the Health Insurance Portability and Accountability Act (HIPAA), and the Payment Card Industry Data Security Standard (PCI DSS). It’s included at no extra cost from the ESET PROTECT Advanced and ESET PROTECT Core tiers upward.

**Additional references:**  
\[1\]Chapter V, Articles 28 to 44, of [DORA](https://eur-lex.europa.eu/eli/reg/2022/2554/oj/eng) discuss rules for monitoring third-party risk, key contractual provisions to handle, and an overall framework for oversight over critical third-party service providers.  
\[2\]European Parliament and Council of the European Union. (2022). *Regulation (EU) 2022/2554 on digital operational resilience for the financial sector (Article 1(2)); Directive (EU) 2022/2555 on measures for a high common level of cybersecurity across the Union (Article 4(1))*. Official Journal of the European Union. https://eur-lex.europa.eu/eli/reg/2022/2554/oj/eng; https://eur-lex.europa.eu/eli/dir/2022/2555/oj/eng  
\[3\]European Parliament and Council of the European Union. (2022). *Regulation (EU) 2022/2554 on digital operational resilience for the financial sector (Article 35(6)–(8))*. Official Journal of the European Union, L 333, 1–79. https://eur-lex.europa.eu/eli/reg/2022/2554/oj/eng
