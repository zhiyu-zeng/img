---
title: Close search modal
source: https://unit42.paloaltonetworks.com/black-october/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-04T14:58:03+08:00
trace_id: b3a71dbd-fde9-4792-ac24-7ee80ad9eecb
content_hash: b6ce4f2e3a0813a7b8db9781c5216c76b7f33e4cbd8652025ea5667993c839a3
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42c75244-d011-81c5-9dbb-f8a2634e5846
ioc:
  cves:
    - CVE-2026-109618
    - CVE-2026-109619
    - CVE-2026-1731
    - CVE-2026-88771
    - CVE-2026-88772
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Introduction

Organizations around the world are calling on incident responders at a pace we have never seen. Unit 42 is on track to handle more than 30% more incident response (IR) cases in 2026 than in 2025. October and November alone account for most of that growth.

Cases are also more complex. Hours spent per case rose 63%, and about two-thirds of those extra hours come from cases where attackers used AI.

What has changed? Attackers have reached a tipping point in adopting agentic attack frameworks, and today's open-weight AI models are capable enough to power them. Together, these give attackers of almost any skill level more speed and reach. Unit 42 expects this faster tempo to be the new normal.

The good news is that defenders can keep pace. This requires three shifts: stop assessing vulnerabilities in isolation, use AI to remove bottlenecks in IR and predefine containment teams that can take action while the deeper investigation continues.

## What Changed: Frontier AI Meets Accessible Attack Tools

Frontier AI has reshaped the software security model organizations rely on. In April 2026, Anthropic announced [Project Glasswing](https://www.anthropic.com/glasswing) to bring security and software vendors together to secure “critical software for the AI era.” With early access to the project, [Unit 42 predicted](https://unit42.paloaltonetworks.com/ai-software-security-risks/) that AI’s speed and scale would extend beyond vulnerability discovery to the full attack lifecycle.

Discovery volume is already striking. Project partners logged just under 38,000 findings in seven months, according to [VulnCheck’s](https://www.vulncheck.com/blog/anthropic-glasswing-november-update) Nov. 9, 2026 analysis. However, to date only two are linked to known exploitation in the wild.

That is a significant noise-to-signal ratio for defenders to wade through. Despite the low numbers of confirmed exploits in the wild for Project Glasswing-linked vulnerabilities, 2026 has seen a dramatic increase in the response efforts concerning attacks on internet-facing systems.

Response work on internet-facing systems rose sharply in 2026, from [PHP2Shell](https://unit42.paloaltonetworks.com/cve-2026-109618-cve-2026-109619/) and [Citrix NetScaler Zero Days CVE-2026-88771](https://unit42.paloaltonetworks.com/netscaler-zero-days-exploited/) and [CVE-2026-88772](https://unit42.paloaltonetworks.com/netscaler-zero-days-exploited/) to [BeyondTrust CVE-2026-1731](https://unit42.paloaltonetworks.com/beyondtrust-cve-2026-1731/) and [agentic e-commerce fraud](https://unit42.paloaltonetworks.com/retail-fraud-agentic-ai/).

The real challenge is prioritization. Patch volume is surging across commercial and open-source software. Teams struggle to assess, prioritize and mitigate as fast as vulnerabilities are found.

Meanwhile, the barrier to entry for attackers has dropped. [Commoditized, open-source agentic offensive frameworks](https://unit42.paloaltonetworks.com/artex-and-ai-powered-red-teaming-tools/) such as Cairn, ARTEX and CyberStrike AI give attackers with low-to-moderate skills far more capability. As models advance, attackers get better at using them.

## Why Cases Have Grown More Complex

The 63% increase in hours dedicated to cases stems in part from the time it takes to investigate the volume of data produced by adversaries’ use of AI.

Agentic offensive frameworks change what an intrusion looks like. They work by trial and error, iterating through attempts to break in, escalate privileges and move laterally, often across several system types at once.

This try-everything approach produces far more events, forensic data and false starts. Investigators must validate and analyze each one. The result is more time across the IR lifecycle, from triage through recovery, with more responders needed per case for longer.

## More Cases on Every Front, and How AI Helps Responders Keep Up

AI-driven attacks are only part of the picture. Unit 42 is seeing growth across every case type. Data theft cases without encryption are up three to five times in 2026. [Com-affiliated groups](https://unit42.paloaltonetworks.com/com-affiliate-vishing-attacks/) and help desk vishing account for more than half of our data-theft related engagement hours this year.

With more cases arriving and each one taking longer, incident responders must be as efficient and targeted as possible. This is where AI can work for defenders. Unit 42 built agentic capabilities that rapidly identify threat activity across large datasets. This is directly leading to an increase in the amount of findings for incident response engagements. For example, we project a 190% increase in threat hunt findings and customer notifications by the end of 2026.

Security teams can take the same approach. Automate manual report generation to free analyst time, and use AI to remove the setup and log ingestion delays that routinely slow investigations.

## What Defenders Should Do Now

Decision speed matters as much as detection speed. In many organizations, a risk committee meeting set for 9:00 a.m. the next morning is still the default. That cadence cannot keep pace with agentic attacks. The following steps can help leaders close the gap:

-   **Retire static patching cycles for edge systems**. Patch edge infrastructure and applications as soon as possible by default. If that isn’t possible, take the system off the internet, for example by placing it behind a firewall or secure access service edge (SASE).
-   **Assume identity compromise**. Enforce phishing-resistant MFA such as FIDO2. Make conditional access and hardware-backed authentication the corporate standard. Enforce just-in-time (JIT) authorization. Require another device-bound MFA approval for any lateral or vertical movement.
-   **Predefine containment**. Remove human approval gates for well-defined containment actions. Where a human-in-the-loop is required, delegate decision authority in advance.
-   **Treat secrets as a primary attack surface**. Centralize governance of machine identities and secrets. A useful benchmark: can you revoke and rotate any API key or session cookie globally within 15 minutes? That is the speed needed to contain an agentic breach.

## Conclusion

Incident response has reached a tipping point. Agentic offensive frameworks and capable open-weight models let attackers move faster and probe more systems at once. Our case data shows the result: more incidents, each more complex.

The path forward is clear. Security teams must make a structural shift to autonomous containment that matches the speed and scale of attacks, whatever their origin. That means using AI to speed investigations, predefining containment actions and delegating decisions in advance. Organizations that make these changes now will be ready for the pace that has become the new normal.

## Palo Alto Networks Products and Services

-   [Unit 42 Continuous Frontier AI Defense](https://www.paloaltonetworks.ca/unit42/prepare-for-emerging-risks/continuous-frontier-ai-defense) is an offensive security service designed to assist organizations with continuously discovering hidden and unknown exposures in dynamic environments, validate real-world exploitability across attack paths through agentic testing and expert analysis, and provide prioritized remediation and virtual patching guidance to accelerate risk mitigation.
-   [Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) is designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.
-   [Idira Privileged Access Management (PAM)](https://docs.cyberark.com/secrets-manager-saas/latest/en/content/conjurcloud/cl_conjurcloudoverview.htm?tocpath=Get%20started%7C_____1) can help unify privileged access across human, machine and agentic identities to secure cloud access across multi-cloud environments.
-   [Prisma SASE](https://www.paloaltonetworks.com/sase) can help reduce exposure by placing edge infrastructure and applications behind it rather than directly on the internet.

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: The Evolution of CyberAv3ngers Water and Wastewater Systems Targeting](https://unit42.paloaltonetworks.com/cyberav3ngers-ics-attacks/ "The Evolution of CyberAv3ngers Water and Wastewater Systems Targeting")
