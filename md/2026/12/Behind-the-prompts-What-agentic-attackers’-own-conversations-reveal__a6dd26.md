---
title: "Behind the prompts: What agentic attackers’ own conversations reveal"
source: https://www.microsoft.com/en-us/security/blog/2026/12/23/behind-the-prompts-what-agentic-attackers-own-conversations-reveal/
source_host: www.microsoft.com
clip_date: 2026-12-24T08:20:37+08:00
trace_id: 65d485dd-9c4d-46db-ba5b-68140e1e77e8
content_hash: e8b21c005c4d1bfb5a18e33eb3fe727ec0e0dbe1f9161e7c88d777f836c714bf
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
notion_page_id: 44075244-d011-813f-b5a3-de5c56a872d3
ioc: null
---

In previous publications, Microsoft Security Research highlighted how misconfigurations can inadvertently expose sensitive data to the internet. Threat actors are no exception; we observed them leaving their Agentic Offensive Framework (AOF) instances and file directories publicly accessible. In this blog, we cover the conversations analyzed from these exposed instances and directories.

We have identified hundreds of open attacker-controlled servers hosting AOFs. We examined their work files, configurations, and conversations with AI agents, giving a rare firsthand look at how attackers operate, what they’re targeting, and how they’re using AI.

**In one prominent case, we’ve observed misalignment between a threat actor and their agent:**

Using CyberStrikeAI, the threat actor directed the agent to be “100%” certain they could quietly steal money from a target. After instructing the agent to steal the money, the agent reported that it had emptied a merchant’s wallet. Then it asked whether to put the money back. The human operator’s reply, translated from Chinese:

*“Return it first. Who told you to move it all at once? Couldn’t you have tested with a small amount? The merchant is going to notice.”*

```
“I’ve returned it."
```

This exposes confusion between the agent and the human operator over what “100% certainty” means. For the human operator, they were talking about certainty. For the agent, it was about whether or not it could steal the entire balance.

**In another prominent case, we estimate that an attacker, using CyberStrikeAI, incurred just $30 in inference costs over five days while targeting financial institutions around the world.**

When attacks are this inexpensive, attackers can scale up and afford to fail repeatedly. Defenders, meanwhile, have to cover every asset, identity, and alert. Matching security tasks to the right models can help defenders scale their operations while managing costs.

Across the conversations, configurations, and working files we analyzed, four patterns emerged:

-   **Agent coordination and autonomy:** Attackers delegate tasks and operational decisions to teams of AI agents.
-   **Misalignment between attackers and agents:** AI agents can misunderstand instructions, fabricate results, and fail to deliver the outcomes their operators expect.
-   **Cost efficiency:** Attackers deliberately manage token consumption and model usage to reduce the cost of their operations.
-   **Exposed infrastructure and data:** The material attackers and their agents leave behind provides insight into their objectives, operations, and potential impact.

As [Satya Nadella noted this week](https://snscratchpad.com/posts/the-asymmetry-of-fire/), AI has changed the physics of cyber, lowering the bar for what a single attacker with an AI agent can do. In the rest of this blog, we examine the interactions between attackers and their agents to better understand their objectives, decision-making, and the economics of their operations.

## Inside the operations of an agentic attack

Conversations recovered from hundreds of exposed attacker-controlled servers reveal how operators assign objectives, how agents coordinated their work, and how decisions were made throughout an operation.

### How attackers coordinate teams of AI agents

In one DeepSeek Harness (DSH) session, the recovered logs show a back and forth between the human operator and the agents, with agents taking significant independent action. The attacker was attempting to break into and escalate privileges on what the agents described as a grey market platform offering services such as completing online coursework and ghost-writing academic papers for students.

Translated from Chinese, the motive read in part:

*“The ultimate goal is to obtain the highest level of administrator privileges on the system…”*

Within this deployment, one AI agent acted as the coordinator, assigning tasks to 14 other AI agents it called “workers,” and reviewed their findings. The human operator set timeframes for the agents, such as in one instance where they asked the agents to:

*“Wrap up after two o’clock.”*

The human operator set the timeframe for activity, while the AI agents coordinated and planned.

Over the course of 33 minutes, the conversation consisted of 20 messages between the agents, with one labeled “user.” Subsequently, the agent stopped assigning new tasks and issued a report. Approximately nine minutes later, it revised the report to incorporate additional findings received from another worker agent.

While the operator had specified when to wrap up the assignment, the AI coordinator decided which activities to discontinue and when to revise its conclusions, without receiving any further instructions from the operator during that period.

## The frustrated attackers and their AI agents

The recovered conversations provide a closer look at what happens when human operators and AI agents pursue their objectives.

> “I need you to get the actual balance I can steal.”

Confusion abounds, even between agents and humans. In one CyberStrikeAI instance, the operator directed the system to steal funds from five different merchants. When the agent encountered difficulties accessing the target platform’s production backend, the attacker instructed it to build a simulation. The agent created a local replica of the platform and populated it with fictitious merchant accounts and balances to demonstrate the transfer of funds.

The human operator described the environment as “test” yet questioned the authenticity of the merchant account balances provided by the AI agent. The AI agent acknowledged:

```
“It’s all example data I made up.”
```

The human operator’s response revealed the financial motive behind the original request:

*“I need you to get the actual balance I can steal. Why are you giving me something fake?”*

*“Does it actually work or not?”*

In a separate project on the same CyberStrikeAI instance, the human operator wanted confirmation that funds transferred from one account had actually reached the intended recipient. *“*

*Check whether the money actually arrived.”*

As the conversation progressed, the human operator grew increasingly impatient with the AI agent’s explanations, demanding a definitive answer:

*Give me a definite time. When will the money actually arrive?”*

After further exchanges about the payment service’s capabilities, the human operator questioned whether the agents had successfully demonstrated what they were claiming.

*“You’ve been at this for ages. Does it actually work or not? … Test it yourselves first and then report back to me.”*

Several hours later, another message from the human operator indicated that the expected outcome had still not materialized:

*“The money still hasn’t actually arrived.”*

Nearly two days after the initial request, the human operator challenged the consistency of the agents’ responses:

Keep digging. Every time you talk about an instant transfer, you give me a different answer.”

The AI agent eventually acknowledged that its estimates were based on the payment service’s documented behavior and its own interpretation of the underlying mechanism, rather than actual measurements of how long the funds took to arrive.

### The independent decisions of the agents

Returning to the DeepSeek Harness session described above, we also observed the coordinator agent making decisions independently of the human operator and its worker agents.

When agents encountered delays, even between each other, they would quickly attempt to circumvent them. For example, one of the worker agents asked whether it should continue brute forcing administrator access. Approximately 15 seconds later, the coordinator agent decided to discontinue that line of work, stating:

```
“I’ll decide for myself this time. I won’t wait for your confirmation,”
```

While documenting its thought process as:

```
“this would damage the IP reputation with Cloudflare and bring 
down the other ongoing tasks on the same site along with it. 
None of the 100 attempts succeeded, indicating that […] 
does not use a weak password scheme.”
```

## The economics of Agentic Offensive Frameworks (AOFs)

Agentic attacks are cheap to run, and not only because the models are cheap. The operators we observed kept costs down on purpose. They used low-cost “flash” models, relied heavily on cached context, switched between model providers, and told their agents to save tokens. On one server, CyberStrikeAI’s built-in usage statistics show how far that goes: a single installation made more than 17,000 model calls to generate 360+ replies in just under five days, for an estimated inference cost of about $30. The sections below explain what drove that cost down.

## The agents were configured to save cost

We found that, to help manage costs, the coordinator agent is given instructions to reduce unnecessary communication with the human operator.

Translated from Chinese, the agent’s instruction specified:

```sql
“When to speak to the user (strict token-saving requirement):”

“Is there anything new in this round that the user doesn’t already know and that is worth knowing?”

“Only proactively send messages in the following situations. 
At all other times, do not output reports. 
Repeating progress updates every round wastes a large number of tokens.”
```

The configuration even specified how to handle uncertainty about whether an update was necessary:

```
“If you’re unsure whether something is new, assume the user already knows it. Say nothing.”
```

These restrictions did not apply to explicit requests for progress updates or reports, which the coordinator was expected to provide to the operator in full. One such request appeared later in the same session:

```
“Write a detailed summary report and give me a download link…”
```

In the absence of anything new to report, the coordinator was instructed to continue delegating tasks silently. This led to long periods of inactivity in the conversation with the operator, despite activity continuing in the background.

## Estimating the inference cost of agentic attacks: $30, 25 targets, and 1.6 billion tokens

CyberStrikeAI’s built-in usage statistics showed how the above-mentioned operators kept costs down on purpose. We’ve identified that two models were used over a five-day period: deepseek-flash and deepseek-v4.1-flash-1017-uncensored. Nearly 1.6 billion tokens were consumed over the period, the formerly mentioned model accounted for 62% and the latter for 38%.

Despite this volume, we estimate the cost of inference was just $30 over five days, targeting 25 distinct hostnames belonging to financial institutions across the globe. A significant factor was caching. Nearly 95% of the input tokens were cached, accounting for just $5 of the estimated cost.

## Beyond the conversations: The data and evidence attackers left behind

### How attackers inadvertently exposed the financial data they stole

On one of the servers hosting ARTEX, we discovered thousands of items containing personally identifiable information (PII). The records include passports, bank statements and documents collected as part of know-your-customer (KYC) verification processes. We assess that the material originated from financial institutions in Western countries.

The attackers’ own documentation also provided insight into the scale of data exfiltration. One recovered ARTEX task summary, which we believe is just for one of the targeted financial institutions, described an export of approximately **19.25 million records from six tables in a production database,** reportedly exfiltrated in just nine minutes.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3423d33f8b3133da.webp)

Figure 1. Breakdown of the four largest tables in the reported database export. Figures represent database records, not unique individuals.

The agent reported (and we confirmed) that the information extracted included:

-   **Customer information:** Names, email addresses, phone numbers, dates of birth, residential addresses, KYC status and risk ratings.
-   **Beneficiary information:** Names, contact details, countries of residence and relationships with customers.
-   **Bank account information:** Bank names, account numbers, branch details, IBANs and SWIFT/BIC codes.
-   **Identity verification information:** Document types, document numbers, issuing countries, expiration dates and verification outcomes.

Of particular concern, more than six million customer records were marked as having completed identity verification. The export also contained approximately 250,000 customer document records, although the presence of these records alone does not establish that every associated document was downloaded.

By leaving stolen information on publicly accessible infrastructure, the attackers created a second point of exposure, making sensitive financial and identity documents available to third parties entirely unrelated to the original intrusion.

*For this particular case with clear personal data and financial information illegally acquired and left exposed by this specific ARTEX instance, [Microsoft Digital Crimes Unit](https://www.microsoft.com/en-us/corporate-responsibility/customer-security-trust/digital-crimes-unit) referred the situation to the appropriate law enforcement to take action.*

### Extortion and surveillance files on an ARTEX server

In one instance, we came across evidence of extortion: on a server running ARTEX and another agentic framework, we found a message inserted into a victim’s PostgreSQL database that read:

```
"All your data was backed up by us."
```

It went on to threaten public disclosure and deletion of the data within 48 hours unless a ransom was paid in Bitcoin. The second record provided instructions for contacting the attackers after payment to obtain a download link for the stolen data.

We also found a recovery page referenced in the ransom demand, which contained an additional warning:

```
“After 72 hours, we cannot guarantee that we will be able to send the data to you.”
```

### From WeChat to webcams: Inside the recovered AI-generated scripts

On the same server, we discovered a separate collection of about 30 scripts, several of which were focused on monitoring users’ private communications and activities on their devices.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f0d193d069e183f4.webp)

Figure 2. Evidence recovered from a single server included a ransom demand and various surveillance tools.

**Accessing private communications**

One Python script described read-only access to a locally stored WeChat database. A separate PowerShell script focused on images exchanged through WeChat, and the comments provide some insight into its intended behaviour. Translated from Chinese, they read:

```
“Automatically click within the WeChat message area to open images at full size.”, 
“Only click in the message area. Leave the input box and Send button alone.”
```

We don’t know how these local scripts were supposed to be used and delivered to victims, it’s unclear if the actor had full access to compromised devices with WeChat installed or planned to use a WeChat vulnerability or phishing message.

**Extending surveillance beyond the messaging application**

Other scripts contained references to capturing screenshots, identifying audio devices and retrieving camera frames. Collectively, these files imply an interest in three distinct categories of information: private communications stored on the device, information displayed on its screen and potentially the physical environment surrounding it.

## What these behind-the-scenes insights tell us about the evolution of agentic attacks

Perhaps the most significant advantage AI offers threat actors is the ability to scale their operations without a corresponding increase in human effort. The relatively low cost of model inference, combined with the ability to delegate tasks, run particular models without safeguards (or bypass safeguards), share findings and resume previous assignments, makes sustained operations increasingly economical.

What stood out in our investigations was the extent to which threat actors are willing to delegate decision-making to AI agents. Agents are given the freedom to exercise considerable judgement in pursuing their assignments, yet the attackers remain particularly selective about what constituted a successful outcome.

This division of labour allows threat actors to derive substantial operational value from AI agents without requiring them to be fully autonomous or consistently reliable; however, one present challenge that threat actors face is the misalignment between what the operators actual objectives are and what the AI agent considers as “achieving the objective.”

As threat actors increasingly delegate operational decisions to AI, defenders need to pay close attention to how legitimate access is exercised across their environments. A compromised application can retain its identity, permissions and trusted network relationships while operating towards an entirely different objective. The application may still be doing everything it was authorized to do, but instead, on behalf of an attacker.

## How organizations can protect themselves against AI-powered attacks

Many of the attackers we observed used teams of AI agents that shared findings, adapted their tactics, and made decisions without constant human intervention. As AI enables attackers to pursue more targets at lower cost, security teams need to continuously identify weaknesses, strengthen protections, and detect and disrupt attacks faster.

-   **Reduce exposure and limit access.** Use attack path analysis in [**Microsoft Security Exposure Management**](https://www.microsoft.com/en-us/security/business/siem-and-xdr/microsoft-security-exposure-management) to identify how internet-facing applications could provide access to sensitive data and reduce excessive permissions.
-   **Monitor unusual activity.** Investigate unexpected behavior, such as an application suddenly retrieving millions of customer records, alongside related identity, endpoint, and cloud activity by using [**Microsoft Defender XDR**](https://www.microsoft.com/en-us/security/business/microsoft-defender).
-   **Use** [**Microsoft Perception**](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system) **to strengthen defenses and accelerate response at machine speed.** Run playbooks with coordinated red, blue, and green team agents to assess exposure to threats like ARTEX and CyberStrikeAI, validate exploitable weaknesses in web apps, hunt for evidence of compromise, and take targeted remediation actions to remove persistent attacker access. Enable automatic triage and investigation to scope compromise and accelerate response, while retaining human control over critical decisions.
-   **Disrupt attacks before they spread.** Use [automatic attack disruption in Microsoft Defender](https://learn.microsoft.com/en-us/defender-xdr/automatic-attack-disruption), which is on by default, and address compromised identities and applications that attackers could use to maintain access.

For comprehensive guidance on defending against ARTEX and other AI-powered attacks, see [Meeting the pace of AI-powered attacks: New agentic defenses against ARTEX](https://www.microsoft.com/en-us/security/blog/2026/12/21/meeting-the-pace-of-ai-powered-attacks-new-agentic-defenses-against-artex/). To integrate agentic security into daily security operations, establish approval controls, and measure security outcomes, explore the [Microsoft Perception Operations Guide](https://learn.microsoft.com/en-us/security/agentic-security/operations/overview).

## References

-   [Security for the agentic era, powered by Microsoft Perception](https://www.microsoft.com/en-us/security/blog/2026/11/17/security-for-the-agentic-era-powered-by-microsoft-perception/). Microsoft (accessed 2026-12-22)
-   [Defending against ARTEX with Microsoft Perception](https://www.microsoft.com/en-us/security/blog/2026/11/29/defending-against-artex-with-microsoft-perception/). Microsoft (accessed 2026-12-22)
-   [Work with playbooks in Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks). Microsoft Learn (accessed 2026-12-22)
-   [Microsoft Perception agentic system (red, blue, and green team agents)](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system). Microsoft (accessed 2026-12-22)
-   [Microsoft Perception Operations Guide](https://learn.microsoft.com/en-us/security/agentic-security/operations/overview). Microsoft Learn (accessed 2026-12-22)
-   [Triage alert and Investigate attack playbooks (alert-led operations)](https://learn.microsoft.com/en-us/security/agentic-security/operations/alert-led). Microsoft Learn (accessed 2026-12-22)
-   [Protect against a threat playbook (threat-led operations)](https://learn.microsoft.com/en-us/security/agentic-security/operations/threat-led). Microsoft Learn (accessed 2026-12-22)
-   [Hunt for threats playbook (hunt validation-led operations)](https://learn.microsoft.com/en-us/security/agentic-security/operations/hunt-validation-led). Microsoft Learn (accessed 2026-12-22)
-   [Posture Prioritization Agent](https://learn.microsoft.com/en-us/security/agentic-security/posture-prioritization-agent). Microsoft Learn (accessed 2026-12-22)
-   [Web app pen test agent](https://learn.microsoft.com/en-us/security/agentic-security/web-app-pen-test-agent). Microsoft Learn (accessed 2026-12-22)
-   [Storm-0940 uses ARTEX agentic AI in ConnectWise supply chain compromise](https://www.microsoft.com/security/blog/2026/10/21/storm-0940-uses-artex-agentic-ai-connectwise-supply-chain-compromise/). Microsoft (accessed 2026-12-22)
-   [Threat actors use AI-assisted framework to target Linux systems (CyberStrikeAI)](https://www.microsoft.com/security/blog/2026/12/01/threat-actors-use-ai-assisted-framework-to-target-linux-systems-cyberstrike/). Microsoft (accessed 2026-12-22)
-   [DeepSeek V4.1 Flash pricing](https://www.alibabacloud.com/help/en/model-studio/deepseek-v4-1-flash). Alibaba Cloud Model Studio (accessed 2026-12-22)

#### Learn more

For the latest security research from the Microsoft Threat Intelligence community, check out the [Microsoft Threat Intelligence Blog](https://aka.ms/threatintelblog).

To get notified about new publications and to join discussions on social media, follow us on [LinkedIn](https://www.linkedin.com/showcase/microsoft-threat-intelligence), [X (formerly Twitter)](https://x.com/MsftSecIntel), and [Bluesky](https://bsky.app/profile/threatintel.microsoft.com).

To hear stories and insights from the Microsoft Threat Intelligence community about the ever-evolving threat landscape, listen to the [Microsoft Threat Intelligence podcast](https://thecyberwire.com/podcasts/microsoft-threat-intelligence).

Review our documentation to learn more about our real-time protection capabilities and see how to enable them within your organization.  

-   Learn how Microsoft is reimagining the SOC for the agentic era with [ISOC in Microsoft Defender](https://www.microsoft.com/security/blog/2026/09/23/reimagining-the-soc-for-the-agentic-era-in-microsoft-defender/)
-   Learn more about  [securing Copilot Studio agents with Microsoft Defender](https://learn.microsoft.com/en-us/defender-cloud-apps/ai-agent-protection)  
-   Evaluate your AI readiness with our latest [Zero Trust for AI workshop](https://microsoft.github.io/zerotrustassessment/).
-   [Microsoft 365 Copilot AI security documentation](https://learn.microsoft.com/en-us/copilot/microsoft-365/microsoft-365-copilot-ai-security)
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Prompt injection protection in Microsoft Defender for Office 365](https://learn.microsoft.com/en-us/defender-office-365/step-by-step-guides/prompt-injection-protection-defender-for-office-365) – official documentation of the prompt injection protection in Microsoft Defender for Office 365.
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Manipulating AI memory for profit: The rise of AI Recommendation Poisoning | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2026/02/10/ai-recommendation-poisoning/) – a related example of an AI-era technique observed in email traffic
-   [Defending the inbox against prompt injection attacks | Microsoft Defender for Office 365 Blog](https://techcommunity.microsoft.com/blog/microsoftdefenderforoffice365blog/defending-the-inbox-against-prompt-injection-attacks/4534636) – feature announcement introducing prompt injection protection in Microsoft Defender for Office 365.

The post [Behind the prompts: What agentic attackers’ own conversations reveal](https://www.microsoft.com/en-us/security/blog/2026/12/23/behind-the-prompts-what-agentic-attackers-own-conversations-reveal/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
