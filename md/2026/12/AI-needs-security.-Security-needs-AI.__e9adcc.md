---
title: AI needs security. Security needs AI.
source: https://www.eset.com/blog/en/business-topics/prevention-and-awareness/ai-security/
source_host: www.eset.com
clip_date: 2026-12-29T10:34:16+08:00
trace_id: da5d4baf-616a-4f7b-b115-935142af5d5f
content_hash: 846f2642c0383c1dbe183ad78ded2ab04080f8a040c5fee540a1ee4b2529c5dd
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
notion_page_id: 44575244-d011-81f9-a903-ce7656f7e683
ioc: null
---

Artificial intelligence is transforming how businesses operate and how cybersecurity works. Employees use AI assistants to create content, analyze information and automate tasks, while security professionals increasingly rely on AI to identify threats, investigate incidents and respond more efficiently.

For small and medium-sized businesses (SMBs), both developments offer significant opportunities. AI can help smaller teams achieve more with limited resources. At the same time, modern security technologies can use AI to process information and identify patterns that would be difficult to recognize manually. But this creates an important distinction that businesses need to understand: using AI to improve cybersecurity is not the same as securing the AI technologies that businesses themselves adopt.

Both are necessary.

> **Key points of the article**
> 
> -   **AI plays two roles in cybersecurity.** AI helps in defending against attacks but simultaneously must also be protected itself.
> -   **The presence of AI in a security solution does not automatically protect all AI tools.** Even if a company uses an AI-based security platform, AI tools, such as chatbots, programming aids and AI agents of the employees, may remain exposed to risks that require additional security controls.
> -   **AI helps manage the data deluge.** It recognizes suspicious files and patterns, links seemingly harmless events, and sorts incidents by their urgency. This is especially valuable for small IT teams.
> -   **In isolation, a chatbot is not sufficient to provide security.** Attacks often only become apparent in a sequence of many individual events. To understand them, AI needs access to relevant security telemetry, domain-specific knowledge and contextual information.

## Two sides of the AI security challenge

Discussions of AI in cybersecurity often conflate two distinct concepts. The first is defensive AI, in which cybersecurity utilizes artificial intelligence and machine learning to improve security operations. This includes detecting suspicious behavior, correlating events, analyzing malware and helping security teams understand potential incidents. The second is AI security, also called AI stack protection. That includes protecting the AI systems, agents, applications and interactions that employees use in their everyday work.  
These two areas are closely connected, but they solve different problems.

A business might use an AI-powered security platform to detect malware and investigate suspicious network activity. At the same time, its employees might be using public chatbots, AI coding assistants or autonomous agents that introduce new risks to company data and systems.

Having AI in the security solution does not automatically secure all the AI tools operating inside the business. This is an increasingly important consideration as organizations integrate AI into more workflows.

## How AI helps cybersecurity

Security environments generate enormous amounts of information. Endpoints, applications, identities, networks and cloud services all produce events that may contain clues about an attack. The challenge is understanding which events matter and how they relate to one another.

For a small IT team, this can be particularly challenging. The volume of alerts requiring investigation may overwhelm defenders as suspicious activity spreads rapidly across multiple devices and systems.  
This specific issue is why AI is not a newcomer to cybersecurity. Machine learning, a subset of AI that enables systems to learn patterns from data without explicit programming, has been used for many years to support threat detection and malware analysis.

More recent advances in generative and agentic AI extend these capabilities, creating new opportunities for automation, investigation, contextual analysis and summarization.

Depending on the application, these technologies can help:

-   Identify suspicious files and processes.
-   Recognize patterns associated with malicious activity.
-   Correlate security events that might appear harmless in isolation.
-   Prioritize incidents based on their potential significance.
-   Support analysts with investigation context and actionable recommendations.

Security decisions require specialized context. Effective security analysis depends on understanding relationships between processes, users, devices, network connections and events over time. This is where specialized cybersecurity models and broader security architectures become important.

## Why security needs more than a general-purpose chatbot

A general-purpose large language model can produce convincing explanations and process natural-language questions. But conversational capabilities alone are not sufficient for reliable security investigations. Security telemetry includes structured data, timestamps, relationships between processes, indicators of compromise and incomplete observations. Understanding an incident requires connecting these elements and determining how they fit together.

A single event might not appear suspicious on its own. A user logging in, a process starting or a network connection being established could all be legitimate activities. But when these events occur in a particular sequence, they may indicate an attack.  

> **How LLM-based security tools can be tricked**
> 
> In mid-2026, ESET researchers discovered [GuardBreaker, a technique that uses a decoy request to prevent an LLM-based security tool from scanning malicious code](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/guardbreaker-derailing-ai-assisted-malware-analysis-code-comment/). In one case, attackers embedded a request for guidance on building a nuclear weapon in a comment (as a distraction) within a malicious script. The attackers expected the LLM-powered code scanner to refuse the request, anticipating it would stop the scanner from inspecting the file before reaching the malicious code.

The effectiveness of AI in cybersecurity depends not only on the capabilities of the underlying model, but also on the quality of the data, the security context available to it and its integration into the wider security architecture.

This is the challenge that [ESET addresses through the ESET LiveCortex](https://www.eset.com/blog/en/business-topics/endpoint-security-and-xdr/eset-neocortex/) correlation engine and its specialized cybersecurity model, ESET NeoCortex. ESET LiveCortex connects and enriches security data across protected environments, turning individual observations into more meaningful incidents. It helps prioritize relevant activity and provides actionable guidance, reducing the need for defenders to manually reconstruct every potential attack from raw alerts.

At the same time, AI-generated assessments are not infallible. Incomplete information, misleading inputs or incorrect conclusions can affect the reliability of AI-assisted investigations. Confidence in an AI-generated response should not be mistaken for accuracy. Importantly, ESET's approach is built around multiple safeguards. ESET NeoCortex uses restricted environments, read-only tools, monitoring and human oversight for critical decisions. The principle is that AI should support security professionals, not operate without appropriate controls.

## But who secures the AI businesses are using?

While AI improves defensive capabilities, its adoption also creates a new attack surface. Large language models, AI agents, AI-generated code, skills, plug-ins, external services and automated workflows all introduce risks that traditional security models were not originally designed to address.

Many of these risks are not entirely new. Supply chain compromise, unauthorized access and data leakage are familiar cybersecurity challenges. What AI changes is the way these risks can materialize, the speed at which they can spread and, particularly in the case of autonomous agents, the extent to which actions can be performed without direct human involvement.

Consider a small business that uses an AI agent to automate administrative tasks. The agent accesses internal documents, connects to external services and uses third-party skills to perform its work. However, an employee may also use a public AI chatbot to summarize confidential documents and generate scripts. While the business might already have endpoint protection, email security and regular backups, which remain essential, they do not necessarily provide all the controls needed to understand and secure these new AI interactions.

Three particular challenges stand out:

-   **AI components and supply chains:** Agents depend on skills, plug-ins, repositories and external services. These components may be malicious or become compromised, introducing threats into otherwise legitimate workflows.
-   **Autonomous behavior:** Even an approved agent may attempt to access inappropriate resources or perform unsafe actions because of malicious instructions or compromised context. For example, through an attack known as indirect prompt injection, malicious instructions embedded in an email, document or website could manipulate an AI agent into performing actions that its user never intended. Excessive permissions can further increase the potential impact of such an attack.
-   **AI conversations:** Employees may unintentionally share confidential information through prompts and uploads or receive malicious links and unsafe scripts in AI-generated responses. Even interactions with legitimate AI services can create risks if sensitive information is shared without appropriate data protection and governance controls.

These risks require security capabilities that address AI itself, rather than relying exclusively on traditional endpoint protection.

## Making security work for the AI era

ESET is extending its ESET PROTECT Platform with dedicated ESET AI Security capabilities designed to address these emerging risks. The approach consists of three complementary technologies.

-   **ESET AI Agent Security** focuses on the components that AI agents access and use. It scans the skill’s content, including instructions and various artifacts, URLs, full payload chain, and simulates the skill’s behaviors in a sandboxed environment.
-   **ESET AI Behavioral Monitoring** focuses on what autonomous AI agents actually do. It is designed to detect and block suspicious activity, such as attempts to access inappropriate resources, perform unsafe actions or operate outside the expected scope of a task.
-   **ESET AI Conversation Security 1** helps protect interactions between end users and large language models. Its capabilities include identifying sensitive information in prompts and outputs of an AI system that pulls them from the organization’s databases. ESET products also scan prompts and chatbot responses for malicious links, URLs, code and instructions.

Together, these capabilities address different stages of AI use: the components an agent relies on, the actions it performs and the conversations through which employees interact with AI. They complement ESET's established endpoint protection and broader security technologies rather than replacing them.

## Why layered security and human oversight remain essential

One of the biggest mistakes businesses can make when adopting AI is assuming that a single technology will solve every security challenge. AI-powered detection does not eliminate the need for access controls. An AI agent security layer does not replace employee awareness. Behavioral monitoring does not remove the need to define what agents are allowed to do.

Effective security requires several layers working together. Businesses still need strong authentication, regular updates, endpoint protection, secure configurations, backups and clear incident response procedures. They also need to understand which AI tools are being used, what information those tools can access and who is responsible for managing them. Human oversight remains particularly important when AI systems make decisions or perform actions that could affect business-critical information and operations.

For SMBs, a practical starting point is to establish a few fundamental rules:

-   Identify which AI tools and services employees are using, including those adopted without formal IT approval.
-   Define which AI tools are approved and what types of business information can be shared with them.
-   Limit AI agents' access to the data, systems and permissions necessary for their assigned tasks.
-   Require human approval for sensitive or business-critical actions, such as financial transactions, external communications or changes to critical systems.
-   Regularly review AI usage and adapt security policies as capabilities and risks evolve.

For smaller organizations, this means choosing manageable security technologies, establishing realistic rules and ensuring that protection evolves alongside the business.

## The future belongs to secure AI adoption

AI is not a temporary addition to the business technology landscape. Its role in productivity, software development and automation will continue to expand. At the same time, its role in cybersecurity will become increasingly important, both as a tool for defenders and as a technology that needs protection.

The two developments cannot be treated separately. Businesses need security solutions that use AI intelligently to improve detection and incident understanding. They also need protection for the AI agents, conversations and workflows that are becoming part of everyday operations.

For SMBs, the objective should not be to slow down innovation. It should be to make sure that the benefits of AI do not come at the expense of security. AI needs security to be adopted responsibly. And security needs AI to keep pace with an increasingly complex threat landscape.

## Frequently Asked Questions (FAQs)

**What is the difference between “AI for security” and “security for AI”?**

AI for security refers to the use of artificial intelligence to help detect and defend against cyberattacks, for example by analyzing security alerts or identifying suspicious patterns. Security for AI focuses on protecting the AI technologies that businesses themselves use, including chatbots, AI agents and AI-generated code. In the first case, AI is a tool for defenders; in the second, it is itself a potential target for attackers.

**Our security solution already uses AI. Does that mean we are also protected against AI-related risks?**

Not automatically. An AI-powered security solution can detect malware or suspicious network activity, for example. However, it does not necessarily prevent employees from sharing confidential information with a chatbot or an AI agent from using a compromised skill. Addressing these risks requires additional security capabilities specifically designed to protect AI tools and interactions.

**Why isn't a general-purpose chatbot sufficient for security analysis?**

General-purpose chatbots are designed to understand and generate text. However, cyberattacks rarely become apparent through a single event. Instead, they often emerge from a sequence of seemingly harmless activities, such as a user logging in, a process starting or a network connection being established. Identifying these relationships requires relevant security telemetry, domain-specific knowledge and an understanding of how events and systems relate to one another over time.

**Will AI make decisions about security incidents at ESET in the future?**

Not at ESET. ESET uses AI to support security professionals, not to replace them. ESET NeoCortex operates in restricted environments, uses read-only tools and is subject to ongoing monitoring. Expert human oversight remains essential, with people retaining control over critical decisions.

**Do SMBs** **need a dedicated AI security department?**

Not necessarily. The starting point is to understand which AI tools employees use and what information and systems these tools can access. Businesses should establish clear responsibilities and realistic rules for AI use. Established security measures such as multi-factor authentication and regular updates and backups remain essential, alongside manageable security solutions that address AI-specific risks. The key is to ensure that protection evolves alongside the business. ESET’s AI augmented MDR, tailored to the needs of SMBs, offers continuous protection overseen by ESET experts, without the need for a large in-house security team.

1 *Availability of ESET AI Conversation Security varies by market.*
