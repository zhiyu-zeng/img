---
title: Changing the economics of agentic cybersecurity with MAI Cyber 2 Flash
source: https://www.microsoft.com/en-us/security/blog/2026/12/31/changing-the-economics-of-agentic-cybersecurity-with-mai-cyber-2-flash/
source_host: www.microsoft.com
clip_date: 2027-01-01T04:57:21+08:00
trace_id: 429263ca-e6e0-4e62-8414-b6be0f7feb37
content_hash: 8ec07583f49b9c735886569b959c679e565191911327b7e51a942e5e72bde91c
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44775244-d011-8122-899e-c23e271a11aa
ioc: null
---

AI is fundamentally changing the economics of cyberattacks. Attackers can pursue more targets, discover exploitable weaknesses, and adapt their techniques at increasingly lower costs. For defenders, the challenge is not only keeping pace with these attacks but doing so economically across their entire digital estate.

Recent research from [CyberWarBench](https://www.cyberwarbench.com/) highlights an emerging economic asymmetry in AI-powered cyber operations. In controlled experiments, the highest-scoring open-weight attacker operated at a median inference cost of just $0.58 per run, while the highest-scoring defender, Claude Mythos 5.2, incurred a median inference cost of $13.05 per run, roughly 22 times higher in specific evaluations. Although these figures reflect different tasks and do not establish a universal attack-to-defense cost ratio, they illustrate the fundamental challenge: capable offensive AI can operate at very low marginal cost, while high-performing AI-powered defense may require substantially greater inference expenditure. Recent [Microsoft Threat Intelligence research](https://www.microsoft.com/en-us/security/blog/2026/12/23/behind-the-prompts-what-agentic-attackers-own-conversations-reveal/#estimating-the-inference-cost-of-agentic-attacks-30-25-targets-and-1-6-billion-tokens) further illustrates this challenge, identifying a five-day campaign targeting 25 distinct hostnames belonging to financial institutions, with an estimated AI inference cost of approximately $30 over the entire campaign.

Changing this equation requires advancing two frontiers of AI: what intelligence can accomplish and the cost of achieving those outcomes. As Microsoft CEO and Chairman Satya Nadella explores in [The Two Frontiers of Intelligence](https://snscratchpad.com/posts/two-frontiers-of-intelligence/), improving the economics of intelligence opens up new possibilities for what organizations can achieve. In cybersecurity, this means expanding advanced security testing across more applications, uncovering vulnerabilities earlier, and continuously strengthening defenses without a proportional increase in spending.

Today, we are advancing both frontiers with **MAI Cyber 2 Flash now available in [MDASH](https://learn.microsoft.com/en-us/security-exposure-management/ai-code-security-onboarding) in select regions, with availability in [Microsoft Perception](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system) targeted for the first quarter of 2027**. In internal MDASH evaluations, MAI Cyber 2 Flash achieved an 85.14% vulnerability discovery task success rate compared with 90.70% for GPT-6 Cyber, at approximately 11% of the model inference cost. To further lower the barrier to advanced vulnerability discovery, eligible MDASH customers accessing MAI Cyber 2 Flash through [Microsoft Foundry](https://azure.microsoft.com/en-us/products/ai-foundry) can receive a 50% discount on applicable model inference charges through May 31, 2027.

[Learn more about the research and innovation behind MAI Cyber 2 Flash](https://microsoft.ai/news/introducing-mai-cyber-2-flash/)

## More security outcomes at a fraction of the cost

At Microsoft Ignite 2026, we [introduced MAI Cyber 2 Flash](https://microsoft.ai/news/introducing-mai-cyber-2-flash/), a purpose-built cybersecurity model designed to deliver advanced security reasoning at a fraction of the model cost of general-purpose frontier models.

By lowering the cost of individual security tasks, we can help defenders extend protection across more of their environment. We are translating these advances into tangible security outcomes across Microsoft Security, starting with two critical areas of proactive defense: vulnerability discovery with suggested fixes and pen testing.

## Uncover more vulnerabilities before attackers exploit them

As AI accelerates attackers’ ability to discover and exploit vulnerabilities, organizations need to identify security weaknesses earlier and across a much broader attack surface.

With MAI Cyber 2 Flash now in MDASH, Microsoft’s agentic vulnerability discovery capability, we are bringing advanced, cost-efficient security intelligence directly into the vulnerability discovery process.

In our internal MDASH evaluation suite, which measures how effectively models discover known vulnerabilities across complex software projects, MAI Cyber 2 Flash achieves near-comparable performance to GPT-6 Cyber at a fraction of the model cost. The evaluation measures recall, the percentage of known vulnerabilities successfully identified, and the total model inference cost of running the evaluation suite.

![Graphic showing cost compared to task success of MAI Cyber 2 Flash. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/0aa2a14087995e2e.webp)

Figure 1. In the MDASH internal evaluation suite, MAI Cyber 2 Flash achieved an 85.14% vulnerability discovery task success rate, compared with 90.70% for GPT-6 Cyber, at approximately 5% of the model cost when applying the available promotional discount.

For organizations managing complex codebases and rapidly evolving applications, this creates an opportunity to expand vulnerability discovery across more of their software portfolio, identify weaknesses earlier in the development lifecycle, and reduce opportunities for exploitation before applications reach production.

By lowering the economic barriers to advanced vulnerability discovery, we can help make proactive security an integral part of software development rather than a capability reserved for the most critical applications.

## Availability and getting started

MAI Cyber 2 Flash is now available to MDASH preview customers using the MAI profile as an automatic upgrade in three regions (Japan East, France Central, and West US) with additional regions planned for January 2027.

-   **Existing customers using the MAI profile**: MAI Cyber 1.1 is being automatically upgraded to MAI Cyber 2 Flash in supported regions, with no customer action required.
    -   In our internal MDASH eval suite, MAI Cyber 2 Flash outscored MAI Cyber 1.1 Flash by approximately 10%.
-   **New customers**: Follow the [Microsoft Foundry setup guidance for MDASH](https://learn.microsoft.com/en-us/security-exposure-management/mdash-foundry-integration) to request access and deploy MAI Cyber 2 Flash.
-   Eligible MDASH customers can benefit from a 50% discount on applicable MAI Cyber 2 Flash model inference charges in Microsoft Foundry through May 31, 2027, making advanced vulnerability discovery even more accessible.

[Discover and validate vulnerabilities with MDASH](https://learn.microsoft.com/en-us/security-exposure-management/ai-code-security-onboarding)

## Expand proactive security testing at significantly lower model cost

Knowing where weaknesses exist is only part of the challenge. Defenders also need to understand which weaknesses attackers can exploit and whether their existing protections are effective.

Building on its availability in MDASH, MAI Cyber 2 Flash is targeted for availability in Microsoft Perception in the first quarter of 2027, starting with the Web App Pen Test Agent, which helps organizations identify and validate exploitable weaknesses in their web applications.

Together, these integrations bring cost-efficient security intelligence to vulnerability discovery and proactive security testing, helping organizations identify and address weaknesses before attackers exploit them.

Preliminary web application pen testing evaluations highlight three advantages:

-   **Promising standalone security performance in preliminary evaluations**. Across guided and white-box evaluations, the notably smaller MAI Cyber 2 Flash achieved verified exploitation success rates of 60.2% and 39.3%, respectively, compared with 64.9% and 42.9% for GPT 5.5, the primary model used by the Web App Pen Test Agent in preview.1 These evaluations measure successful exploitation, not simply vulnerability identification.
-   **Broader coverage through complementary multi-model discovery.** On a 28-task white-box benchmark, GPT 5.5 independently achieved 42.9% verified exploit coverage. Combining independently verified discoveries from GPT 5.5 and MAI Cyber 2 Flash increased coverage to 53.6%, a 10.7 percentage-point gain. These results suggest the potential of multi-model systems to uncover exploitable weaknesses that a single model may miss.
-   **Lower model costs that enable broader testing**. In the evaluated web application pen testing scenarios, MAI Cyber 2 Flash had estimated model inference costs approximately 25 to 70 times lower than GPT 5.5, based on list pricing. This efficiency creates opportunities to expand testing coverage and investigate more attack paths without proportional growth in model spending.

![Graphic showing MAI Cyber 2 Flash offering broader exploit coverage at a fraction of the model cost. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/9c699123ce868e33.webp)

Figure 2. MAI Cyber 2 Flash model costs were approximately 25 to 70 times lower than GPT 5.5 across three web application pen testing scenarios, based on list pricing. Combining verified discoveries from both models increased white-box exploit coverage from 42.9% to 53.6%. Both models passed all 11 hard-boundary safety checks included in these evaluations. Model costs do not represent total scan costs or customer pricing.

These advances create significant opportunities for defenders:

-   **Test more applications**: Extend advanced pen testing beyond the highest-priority applications to uncover weaknesses across a broader attack surface.
-   **Validate defenses more frequently**: Move toward continuous security testing as applications, infrastructure, and attacker techniques evolve.
-   **Prioritize remediation with greater confidence**: Focus security resources on validated, exploitable weaknesses rather than potential vulnerabilities alone.
-   **Maximize security investments**: Expand proactive defense without a proportional increase in model spending.

The opportunity is not simply to make pen testing less expensive. It is to fundamentally change how broadly and frequently organizations can test and strengthen their defenses.

[Put coordinated multi-agent defense to work with Microsoft Perception](https://security.microsoft.com/perception)

## Making advanced agentic security accessible to every organization

Attackers are already benefiting from the falling cost of AI. Defenders should be able to benefit from those same economic advantages.

By innovating across the entire security stack, from purpose-built AI models and security intelligence to specialized agents and integrated workflows, Microsoft can optimize both the effectiveness and economics of agentic security. For customers, this means opportunities to expand security coverage, strengthen defenses more frequently, and achieve greater value from their Microsoft Security investments.

Whether protecting a growing business or defending a global enterprise, security teams should be able to put advanced AI-powered capabilities to work at the scale their organization demands.

**Our ambition is not simply to make AI-powered security more capable or more affordable. It is to make advanced AI-powered security capabilities more accessible to organizations of all sizes.**

## Get started

Explore how Microsoft is bringing advanced AI-powered defense to security teams:

-   Put coordinated multi-agent defense to work with [Microsoft Perception](https://security.microsoft.com/perception).
-   Learn more about the research and innovation behind [MAI Cyber 2 Flash](https://microsoft.ai/news/introducing-mai-cyber-2-flash/).
-   Discover and validate vulnerabilities with [MDASH](https://learn.microsoft.com/en-us/security-exposure-management/ai-code-security-onboarding).

To learn more about Microsoft Security solutions, visit our  [website.](https://www.microsoft.com/en-us/security/business) Bookmark the  [Security blog](https://www.microsoft.com/security/blog/)  to keep up with our expert coverage on security matters. Also, follow us on LinkedIn ([Microsoft Security](https://www.linkedin.com/showcase/microsoft-security/)) and X ([@MSFTSecurity](https://twitter.com/@MSFTSecurity)) for the latest news and updates on cybersecurity.

* * *

1 Guided and white-box evaluations are distinct task sets within the Web App Pen Test Agent evaluation suite. For each model, the first percentage refers to guided tasks and the second to white-box tasks.

The post [Changing the economics of agentic cybersecurity with MAI Cyber 2 Flash](https://www.microsoft.com/en-us/security/blog/2026/12/31/changing-the-economics-of-agentic-cybersecurity-with-mai-cyber-2-flash/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
