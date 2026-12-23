---
title: We analyzed 900,000 AI skills. 3,000 were malicious
source: https://www.eset.com/blog/en/business-topics/prevention-and-awareness/malicious-ai-skills-agent-security-risks/
source_host: www.eset.com
clip_date: 2026-12-23T12:41:37+08:00
trace_id: e8e6cf87-f9e8-4367-9371-e1942202794b
content_hash: eff2716d5c4e6bf2c93aa20385110402042ba6a7efeb494f84e3eb6d9ec4d860
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43f75244-d011-8186-806d-eb9c611aeba6
ioc: null
---

With artificial intelligence, companies can now develop their own solutions, automate processes, and implement new ideas more easily than ever before. Even those who have never programmed can, in principle, create an application with just a few inputs. Small business owners may connect AI agents to their company files, have administrative tasks handled automatically, or set up workflows that previously required an IT service provider.

For small and medium-sized enterprises (SMEs), this is a huge opportunity. AI saves time, boosts productivity, and helps them keep pace with larger competitors without matching their budgets. However, this development has a downside that isn’t immediately apparent. The scope of what people can build with AI is growing faster than their understanding of how secure those creations are.

Getting an AI-generated application up and running is relatively simple. The more difficult question is whether its [code is secure](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/vibe-coding-security/), whether the [integrated components are trustworthy](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/ai-supply-chain-security-risks/), and whether it has only the [access rights it truly needs](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/shadow-ai-risks-for-small-businesses/#how-everyday-productivity-creates-security-risks). This gap can be described as “artificial ignorance”: we’re using increasingly powerful technology without understanding the risks behind it.

> **Key points of this article**:
> 
> -   AI makes innovation easier—but not automatically secure. Small businesses can build apps and automate workflows without specialist skills, yet may overlook vulnerabilities, exposed credentials, and excessive permissions.
> -   Third-party AI skills and agents introduce hidden risks. ESET recently analyzed approximately 900,000 AI skills and found 25,000 suspicious and more than 3,000 malicious ones.
> -   Uncontrolled “shadow AI” can expose company systems and data. Employees implementing their own AI solutions can introduce untested components without IT or management knowing.
> -   Practical safeguards can support innovation rather than block it. Businesses should audit AI tools, vet integrations, limit access, review generated code, and monitor agent behavior.
> -   Technology and employee awareness must work together. Using ESET AI Agent Security and emphasizing both clear policies and security knowledge in combination are the best way forward.

## If suddenly everyone starts developing software

This is particularly evident in what’s known as “ [vibe coding](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/vibe-coding-security/).” With this approach, users no longer write code line by line. Users describe what they need in everyday language, and an AI tool generates the application or script based on that.

For small and medium-sized businesses (SMBs), this sounds appealing. Employees can create an internal dashboard, build a website for customers, or automate invoice processing. Business owners can integrate various services without having to hire a developer. However, AI-generated code isn’t automatically secure code. An application can do exactly what it’s supposed to do and still have security vulnerabilities. These include insecure program components, exposed login credentials, or overly broad permissions. A script might reliably perform its task, but in doing so, it stores an API key—a kind of digital master key for an online service—in plain text. A website may look professional but reveals information that shouldn’t be public.

Without an in-house development or security team, such vulnerabilities are hard to detect. The app that saves time today could become a real problem tomorrow—for example, if it exposes customer data or grants attackers access to internal systems.

## Hidden risks in AI skills and agents

The same applies to AI agents. Unlike a traditional chatbot, an agent can act on its own. It interacts with other programs, opens files, calls up external services, and performs actions on behalf of its user. Its capabilities can be expanded with [skills](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/ai-supply-chain-security-risks/#enemy-within-ai-trust-and-skills-to-die-for), plugins, repositories (public code collections), and other third-party components. This makes agents more useful. However, it also creates new dependencies, and secure or not, the company must trust these components.

A skill that appears harmless may contain hidden instructions that work against the user’s intentions. It could harvest sensitive data or download and execute malware. If the agent has access to corporate resources, it can do exactly that without employees immediately noticing. Data from [ESET Research](https://www.eset.com/blog/en/business-topics/threat-landscape/security-in-ai-agent-platforms/#what-abuse-looks-like-in-the-wild/) shows that this is not just a theoretical risk. After analyzing approximately 900,000 AI skills from popular repositories, our researchers found 25,000 suspicious skills and more than 3,000 clearly malicious ones. Among other things, the malicious components could leak data, download and execute malware, override user instructions, and manipulate an agent’s behavior.

The conclusion: An AI component cannot be trusted simply because it is publicly available or appears useful. This poses a particular challenge for smaller companies. Employees download skills or connect agents without involving IT, and management is often completely unaware that these components are in use.

## When shadow experiments become a business risk

Risks don’t always arise from attackers directly breaching systems. Sometimes it all starts with someone trying to solve a very common problem.

Here’s an example: An employee wants to automate the creation of customer reports. They have an AI assistant write a script and connect it to a shared company folder. They also install an add-on designed to improve the workflow. It works. The reports are ready faster, and the employee shares their solution with the team. However, no one checked what information the script can access, where its credentials are stored, or whether the downloaded add-on contains unsafe instructions. The productivity gain has, unnoticed, introduced an untested component into the company. These are the hidden costs of uncontrolled AI use. New entry points, permissions, and dependencies arise. The company doesn’t realize that this increases its attack surface.

The [**ESET SMB Cyber Readiness Index 2026**](https://www.eset.com/us/business/smb-cyber-readiness-index/) paints the bigger picture. While companies are increasingly recognizing the importance of AI, [40%](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/eset-smb-cyber-readiness-index-2026/) of the SMBs surveyed have no policies in place to curb so-called “shadow AI,” that is, AI tools used without the IT department’s knowledge or approval. In addition, the report cites phishing, weak passwords, missing updates, and a lack of monitoring as persistent problems.

AI doesn’t make these classic problems go away. It creates new ways for them to arise and can even exacerbate their consequences.

## Innovation needs guiding principles, not barriers

So, should companies steer clear of AI? Quite the opposite. The goal is to make innovation safer and more sustainable, let’s say—to protect progress. A clear distinction helps here: there’s a difference between empowering employees to use AI and deploying AI in an uncontrolled and unsupervised manner. Even a few practical steps can make a big difference:

-   **Know what is in use**: Get an overview of the AI applications, assistants, agents, skills, and integrations your employees are using. A simple inventory is a good start.
-   **Check first, then connect**: Treat AI skills, plugins, and external integrations like any other software. Check their origin, reputation, permissions, and dependencies before connecting them to corporate systems.
-   **Limit access**: An AI agent should be allowed to access only the files, services, and information it truly needs to perform its task. Too broad a scope of permissions increases the potential damage if something goes wrong.
-   **Review generated code**: Applications and scripts created by AI must be security-reviewed before they go live or come into contact with sensitive data. Credentials must be stored securely, dependencies must be checked, and unnecessary functions must be removed.
-   **Keep an eye on things**: The work isn’t done once an AI tool is approved. Continuously check whether agents are behaving as expected and whether any suspicious changes or unusual access attempts occur.

These measures don’t have to turn AI experiments into endless approval loops. They set reasonable boundaries. Within these boundaries, employees can test new ideas, and the risk is significantly reduced.

## Building AI security in from the start

The more AI becomes part of everyday work, the clearer it becomes that traditional endpoint protection—that is, the protection of PCs, laptops, and servers—remains indispensable. However, it must be supplemented with features specifically tailored to AI risks.

This is where [ESET AI Security](https://www.eset.com/us/business/solutions/ai-security/) comes in, expanding the protection offered by the [ESET PROTECT platform](https://www.eset.com/us/business/protect-platform/). ESET AI Agent Security adds another layer of protection to ESET’s endpoint solutions. It scans AI components throughout the entire supply chain. This includes applications, agents, skills, and repositories; code and scripts; MCP servers; external URLs; and multi-stage download chains. The goal is to detect malicious or compromised elements before they cause damage within the organization.

In this way, ESET helps close a gap that traditional security approaches often fail to fully address. Specifically, those components that AI agents independently find, download, and use in the course of their work.

Technology alone, however, is not enough. Organizations also need clear rules for AI usage and a comprehensive overview of their systems. And their employees must know the difference between a useful and a secure AI solution.

## The true cost of artificial ignorance

AI lowers the barriers to innovation, and that’s a good thing. But because anyone can now so easily build an app or deploy an agent, risks can also slip into the organization unnoticed. The solution isn’t to restrict AI so severely that no one uses it anymore. Nor is it to assume that an application is secure simply because an AI tool successfully generated it.

Companies must continue to develop their security measures in tandem with their use of AI. They need to know what is running, what it accesses, what components it depends on, and whether it is behaving as intended.

In the age of AI, security knowledge must not be a side issue reserved for specialists. It must be an integral part of working with technology. After all, it’s not enough to simply get AI up and running. It must also run securely.

[![AI\_Security\_GDA\_970x250](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ae3394233fc6b85d.png)](https://www.eset.com/us/business/solutions/ai-security/)

## FAQ: Importing risk via AI

**What is vibe-coding?**

Creating an application or script by describing what you want in everyday language and letting an AI tool generate the code, rather than writing the necessary code line by line. The resulting “working code” is not necessarily secure code.

**What is AI Agent Security?**

AI Agent Security protects the growing use of automated AI tools that can access resources, download files, and execute tasks on their own. It helps ensure that these actions don’t introduce malicious components or expose your organization to hidden risks.

**What is shadow AI?**

Shadow AI is the use of AI tools, services, or agents at work without a company’s approval or oversight. It can include public chatbots, browser extensions, coding assistants, and AI agents connected to internal systems.

**What are the security risks of shadow AI?**

Employees may share confidential documents, customer data, or access credentials with services the company hasn’t assessed. AI-generated responses can also contain malicious links, insecure code, or misleading instructions, creating risks beyond the information employees submit.

**Should businesses ban unauthorized AI tools?**

Sure, restrictions have their place, but a blanket ban can drive AI use underground and reduce visibility. Instead, providing approved tools and clear rules on data sharing helps businesses retain AI’s benefits while also managing its risks.

**How can a small business manage shadow AI?**

Start by finding out which AI tools employees use and what information they process. Then, define which tools and data uses are allowed, who approves new integrations, and what to do if sensitive information is shared accidentally. Don’t forget to review usage and permissions regularly.

**Is endpoint protection enough to secure workplace AI use?**

While endpoint protection remains important, it doesn’t necessarily address every risk within an AI conversation. Protecting sensitive inputs and checking AI-generated links or scripts adds another layer, alongside clear policies, employee training, and careful data handling.
