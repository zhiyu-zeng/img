---
title: Close search modal
source: https://unit42.paloaltonetworks.com/2026-insights-wrapped/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-24T08:21:46+08:00
trace_id: 0ee4e199-0f15-4e62-8d63-eb77ed2b2464
content_hash: 428cb2543704935a3e5db610e023685ee9d4e72e8107dfa4e7b8f355e2d148a4
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44075244-d011-817f-aa17-d9d5b35e5139
ioc: null
---

## Introduction

2026 was a defining year for cybersecurity. AI-driven operations accelerated, identity-based attacks intensified and threats expanded across multiple attack surfaces. Due to these trends, security teams faced an increasingly complex threat landscape and workload.

Throughout the year, Unit 42 has observed these shifts. As we reflect on 2026 and look ahead to the coming year, we present the 2026 Insights Wrapped.

Today we revisit some of the most impactful Insights blogs published by Unit 42 over the past year. The following five publications resonated with our audiences, and we’ll explore why. Each post offers different ways security teams can prepare for the new year ahead.

## The Year at a Glance: Unit 42 Insights

The theme of the year was machine-speed intrusions. Our most popular discussions focused on AI, supply chain, identity and ransomware. Let’s now look at the top five posts that were most popular with our readers.

## Top 5 Insights Posts

### No. 1: An AI Assisted Cyberattack: Inside a Unit 42 Investigation

Our readers jumped at the chance to read about a [Unit 42 ransom investigation where an attacker, using frontier AI](https://unit42.paloaltonetworks.com/ai-assisted-cyber-attack-inside-a-unit-42-investigation/), breached an enterprise network in just 10 hours.

The attacker did not rely on novel zero-day exploits or elite tradecraft. Instead, they used multiple agents to execute more than 50 MITRE ATT&CK techniques to drastically speed up the attack chain. The intrusion ultimately resulted in an 80-page technical report documenting dozens of security findings and evidence of exploitation across the victim’s environment.

The investigation clearly outlines how attackers are using AI and, most crucially, how defenders can defend against these attacks’ speed. This defense includes employing automation, AI governance, behavioral loop detection and more.

### No. 2: ARTEX and AI-Powered Red Teaming Tools: What Defenders Need to Know

ARTEX attacks have been discussed at length in the security community, and it makes sense that [an overview for defenders about this red-teaming tool](https://unit42.paloaltonetworks.com/artex-and-ai-powered-red-teaming-tools/) would take the number 2 spot. ARTEX is an open-source, multi-agent AI penetration testing framework first released in mid-2026, and our Insights blog maps out the broader ecosystem it is a part of and how adversaries are co-opting them.

These free, LLM-driven platforms significantly lower the technical barrier to entry. Attackers can use ARTEX to evaluate responses, adapt when something fails and keep pursuing their objective. They can target the identity workflows and APIs that organizations expose to the internet, and then use the associated credentials and trust relationships to reach the cloud.

We outline this new ecosystem, and we lay out the implications for defenders to recognize and mitigate an AI-driven operator. ARTEX operators change the pace and persistence of their attacks, and our recommendations help analysts to speed up.

### No. 3: Fracturing Software Security With Frontier AI Models

Unit 42 [got hands on with frontier AI models and then shared the findings](https://unit42.paloaltonetworks.com/ai-software-security-risks/). We examine how frontier AI models now have the ability to function as a full-spectrum security researcher with the model’s level of autonomous reasoning.

This capability introduces new impacts to AI-enabled attack paths. It also compresses patching windows down to N-hours from N-days. While we understand this compression introduces a volatile period at present, we make it clear that it is just a transition period as defenders adapt to AI-enabled threats. We look to a future where AI models are used to identify and fix bugs faster than attackers can exploit them.

Watch our consulting and threat intelligence SVP Sam Rubin and CISO Marc Benoit [discuss frontier AI models](https://www.brighttalk.com/webcast/19516/668136) and what teams can do now to avoid business disruption.

### No. 4: No Manners Here: The Ruthless Rise of the Gentlemen Ransomware

[The Gentlemen is a ransomware-as-a-service (RaaS) group](https://unit42.paloaltonetworks.com/the-gentlemen-ransomware/) that has expanded its operations throughout 2026. After transitioning to a RaaS model in September 2025, the group scaled rapidly by offering affiliates an unusually high 90% payout.

The group’s custom tooling enables the actors to spread their encryptors across different infrastructure and operating systems. The Gentlemen have established themselves as a formidable threat to enterprise organizations.

To defend against this group, Unit 42 recommends:

-   Patching actively exploited vulnerabilities
-   Maintaining visibility into internet-facing systems and third-party dependencies
-   Deploying phishing-resistant multi-factor authentication (MFA)
-   Rotating and auditing credentials

### No.5: When “Hi, This Is IT” Comes Through Microsoft Teams

[Threat actors are increasingly misusing Microsoft Teams to impersonate IT help desk staff](https://unit42.paloaltonetworks.com/microsoft-teams-phishing/) and execute chat-based social engineering. Because employees are primarily trained to recognize phishing emails, receiving a routine-looking support message inside a trusted collaboration platform lowers suspicion and increases the likelihood of compromise.

Adversaries exploit default external federation settings to send chat invitations from outside tenants, ultimately targeting enterprise identity systems. While end users can certainly receive increased training on the different types of phishing, defenders should shift the burden away from them. Unit 42 recommends a combination of training staff on real-world scenarios (i.e., what a legitimate IT support message from your organization looks like) and IT teams applying strict configuration and identity controls.

## Looking Ahead

Across the top Insights blogs of 2026, one clear pattern emerges: Attackers are rarely inventing novel techniques to compromise organizations. Instead, they are using autonomous AI agents, open-source frameworks, lucrative models and trusted platforms to execute proven techniques faster, more effectively and at greater scale.

Even with this evolution, security fundamentals remain as relevant as ever. A majority of the intrusions Unit 42 observed succeeded because of unpatched vulnerabilities, fragmented security tools, inefficient identity controls and visibility gaps across supply chains. Rather than adopting entirely new security models to match the speed and volume of modern attacks, organizations must focus on strengthening their existing security foundations and maintaining strict operational hygiene to get ahead.

Human response times cannot keep pace with machine-speed intrusions. We encourage security teams to operate under the assumption that attackers are leveraging AI across the entire attack lifecycle to overcome existing limitations, accelerate execution and continuously probe for weaknesses in enterprise defenses.

Attackers only need a single opening to gain a foothold. While identity, supply chain, ransomware, malware and other threats will undoubtedly persist into 2027, the year ahead is about closing those gaps proactively. By pairing automated defense with established security fundamentals, security teams can deny adversaries the opportunity to find an opening in the first place.

[*Unit 42 Threat Intel Services*](https://www.paloaltonetworks.com/unit42/threat-intelligence) *is designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.*

## Additional Resources

![Learn icon](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/4ebde671ada7d2d6.svg)

-   [Global Incident Response Report 2026](https://www.paloaltonetworks.com/resources/research/unit-42-incident-response-report) – Unit 42
-   [Incident Response at a Tipping Point: Why Agentic Attacks Demand Faster Decisions](https://unit42.paloaltonetworks.com/incident-response-tipping-point/) – Unit 42
-   [An AI Assisted Cyber Attack: Inside a Unit 42 Investigation](https://unit42.paloaltonetworks.com/ai-assisted-cyber-attack-inside-a-unit-42-investigation/) – Unit 42
-   [ARTEX and AI-Powered Red Teaming Tools: What Defenders Need to Know](https://unit42.paloaltonetworks.com/artex-and-ai-powered-red-teaming-tools/) – Unit 42
-   [Fracturing Software Security With Frontier AI Models](https://unit42.paloaltonetworks.com/ai-software-security-risks/) – Unit 42
-   [No Manners Here: The Ruthless Rise of The Gentlemen Ransomware](https://unit42.paloaltonetworks.com/the-gentlemen-ransomware/) – Unit 42
-   [When “Hi, This Is IT” Comes Through Microsoft Teams](https://unit42.paloaltonetworks.com/microsoft-teams-phishing/) – Unit 42

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: A Valid Signature in the Wrong Zone: DNSSEC Insights From ACM CCS 2026, DNS-OARC 47 and IETF 127](https://unit42.paloaltonetworks.com/dnssec-insights-acm-ccs-2026/ "A Valid Signature in the Wrong Zone: DNSSEC Insights From ACM CCS 2026, DNS-OARC 47 and IETF 127")

Array ( )
