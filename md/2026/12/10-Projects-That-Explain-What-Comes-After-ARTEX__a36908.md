---
title: 10 Projects That Explain What Comes After ARTEX
source: https://horizon3.ai/intelligence/blogs/what-comes-after-artex/
source_host: horizon3.ai
clip_date: 2026-12-05T04:11:27+08:00
trace_id: 3c167b58-1be6-4f4f-8057-f2a8cdb316f8
content_hash: e1102d6e818e9f340059b06f52a3cbd9f8f43ed8f73432db4327b814184a25cd
status: synced
tags: []
series: null
feed_source: Horizon3·攻击研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 0
  failed_urls:
    - https://horizon3.ai/wp-content/uploads/2026/11/what-comes-after-artex-featured.png
notion_page_id: 42c75244-d011-81bc-8ab7-e3f4a96309e8
ioc: null
---

## ARTEX didn't invent autonomous hacking. Ten public projects show how reverse engineering, vulnerability discovery, agent orchestration, and tool execution are converging, and what security teams should ask about each.

![⚠️ 图片托管失败 · Abstract diagram on a teal background: circles, a square, a triangle, and diamonds arranged along a horizontal line with arrows, including one curved arrow arcing over the line](https://horizon3.ai/wp-content/uploads/2026/11/what-comes-after-artex-featured.png)

## The next generation of offensive AI isn’t waiting for a single breakthrough. Its capabilities are already scattered across public repositories. Here’s what security teams should be paying attention to.

If you’ve been following the coverage of ARTEX, you’d be forgiven for thinking somebody just invented autonomous hacking. Suddenly we’re discussing AI-driven intrusions as though attackers woke up one morning as recent as July, discovered large language models, and collectively decided to retire their keyboards. When in fact, we’ve been automating offensive security for decades.

Kali Linux didn’t invent the techniques packaged inside it. Metasploit didn’t invent exploitation. And ARTEX didn’t invent the idea of multi-agent LLM workflows to pursue an attack objective. What these technologies changed was the accessibility, coordination, and efficiency of capabilities that previously required more manual effort.

ARTEX is gaining notoriety because it represents another step in that progression: systems that can plan, execute, interpret feedback, and adapt their next actions with less continuous human direction. And unlike some of the more imaginative AI threat headlines circulating lately, we have actual evidence to examine. In October 2026, Google Threat Intelligence Group and Mandiant reported observing threat actors abusing ARTEX and other agentic offensive frameworks during real intrusions. Their findings included reconnaissance, lateral movement, and activity associated with exploitation and exfiltration preparation.

That’s noteworthy, but the more revealing story is what happens when you examine the capabilities being developed separately (reverse engineering, vulnerability discovery, agent orchestration, tool execution, state management, and even techniques for testing the safeguards of the models themselves) and see what happens when they’re orchestrated together.

But if you thought ARTEX was enough to make you stop sleeping, I invite you to go browse GitHub for an hour. Here are ten completely, publicly accessible projects and resources that deserve your attention just as much as ARTEX, what each actually does, and why defenders should care.

*Disclaimer: These are not ranked by danger or preference, and inclusion does not imply malicious development or observed criminal use. The list includes offensive-security frameworks, dual-use research tools, and one ecosystem directory. Capabilities are drawn from published documentation and threat research, not independent product benchmarking.*

### 1\. REA: Reverse engineering becomes an agent-accessible workflow

**Repository:** [https://github.com/morluto/rea](https://github.com/morluto/rea)

Reverse engineering has traditionally required a particular combination of technical expertise, patience, and an extraordinary tolerance for staring at disassembly. But REA, short for Reverse Engineer Anything, connects AI agents to workflows for inspecting binaries, applications, websites, and runtime behavior. Its documented integrations include established reverse-engineering environments such as Ghidra and IDA, alongside analysis of JavaScript,.NET, Android applications, and other artifacts.

The interesting development isn’t that AI can suddenly understand every binary (it can’t). The interesting development is that an agent can request analysis, examine returned evidence, and decide what to investigate next. That changes the economics of software analysis. A researcher can delegate repetitive investigation while concentrating on the difficult interpretive work. An adversary may find similar efficiencies when investigating applications or components they want to target.

**What defenders should ask:** How much confidence do we have in the security of applications and binaries that an adversary can examine *without* access to our source code?

### 2\. Best-of-N Jailbreaking: When one failed prompt isn’t the end of the experiment

**Repository:** [https://github.com/jplhughes/bon-jailbreaking](https://github.com/jplhughes/bon-jailbreaking)

**Research:** [https://jplhughes.github.io/bon-jailbreaking/](https://jplhughes.github.io/bon-jailbreaking/)

Best-of-N Jailbreaking is not a pentesting framework. It is research into a different problem: whether repeated variations of a request can elicit responses that a model’s safeguards would otherwise prevent.

The approach is important because it treats a refusal as an experimental result rather than a final answer. A system can generate variations, evaluate responses, and continue searching.

That doesn’t make model safeguards useless, nor does it mean every attempt succeeds. It demonstrates why security evaluations that test a handful of static prompts can miss behavior that emerges through repeated interaction.

Now, consider that idea in the context of agents that can also use tools, preserve state, and act on feedback. The concern isn’t one magical jailbreak prompt. It’s the ability to conduct systematic experimentation without requiring a human to personally author and inspect every attempt.

**What defenders should ask:** Are we evaluating AI safeguards against isolated requests, or against persistent systems that can adapt their inputs based on previous results?

### 3\. Strix: From finding a vulnerability to investigating whether it matters

**Repository:** [https://github.com/usestrix/strix](https://github.com/usestrix/strix)

Strix is an open-source AI penetration-testing project focused on identifying and validating security weaknesses in applications.

Its significance lies in the transition from producing a possible finding to conducting further investigation. Traditional automated scanners can generate substantial volumes of alerts, leaving humans with arduous amounts of work to determine which ones are exploitable and consequential.

Agentic approaches attempt to automate more of that investigative sequence, using tools and feedback to pursue candidate weaknesses and develop evidence. But as we’ve seen over and over, a list of potential vulnerabilities is not the same thing as a demonstrated security failure, but neither is an agent’s claim of successful exploitation sufficient proof on its own. For defenders, the evidence standard should remain: what action occurred, under what conditions, with what access, and with what demonstrated result?

**What defenders should ask:** When our testing identifies a weakness, do we have evidence of exploitability and impact, or just another finding awaiting interpretation?

### 4\. Shannon: What happens when an AI pentester can read the source?

**Repository:** [https://github.com/KeygraphHQ/shannon](https://github.com/KeygraphHQ/shannon)

Shannon focuses on web applications and APIs, combining source-code analysis with attempts to validate vulnerabilities through execution. A useful evolution on purely black-box testing.

Source access can reveal application logic, authorization assumptions, and relationships that are difficult to infer through external interaction alone. Combining that information with dynamic testing gives an agent additional context for deciding what to investigate. Of course, this also creates a limitation worth acknowledging: a source-aware assessment is not equivalent to an attacker operating without source access. Testing methodology and results should be interpreted in light of *what the tester was allowed to know.*

Still, Shannon illustrates a direction worth watching: the convergence of code analysis, security testing, and automated validation.

**What defenders should ask:** Are our development and security teams connecting what the code appears to permit with what a user can actually accomplish in the running application?

### 5\. PentAGI: The agent becomes a team

**Repository:** [https://github.com/vxcontrol/pentagi](https://github.com/vxcontrol/pentagi)

PentAGI approaches penetration testing through multiple specialized agents that coordinate work toward a defined objective. Rather than expecting one model to perform every task, its architecture divides work into functions and subtasks, with security tools executing inside isolated environments.

That should sound familiar to anyone who has worked on a red team. Different specialists contribute different skills, share findings, and adjust the plan as the investigation progresses.

The architectural question is whether software agents can coordinate some of that work effectively, and under what constraints.

This is where threat intelligence is especially relevant. Google reported observing PentAGI abuse in the wild, already, including reconnaissance and scanning, with some operations progressing further into intrusion activity. You’ve been warned.

**What defenders should ask:** If an adversary can coordinate multiple investigative processes against our environment, how quickly can we detect the resulting activity and determine whether any path actually succeeded?

### 6\. HexStrike AI: Giving language models hands

**Repository:** [https://github.com/0x4m4/hexstrike-ai](https://github.com/0x4m4/hexstrike-ai)

We’ve spent years teaching AI models how to identify, explain, and map offensive-security techniques, but HexStrike AI is part of a growing movement to let agents actually execute them. Through an MCP interface, HexStrike connects AI agents to an extensive collection of established security tools. An agent can initiate reconnaissance, interpret the results, select additional tools, and continue investigating based on what it discovers. Its repository describes integrations with more than 150 security tools and workflows covering reconnaissance, vulnerability analysis, exploitation, and other security tasks.

The important change is the interface between reasoning and execution. A model can select a tool, supply arguments, receive output, and use that result to inform its next action. The effectiveness of the overall system still depends on the model, the tools, the available permissions, and the orchestration around them. But this is precisely why discussions about agentic security cannot stop at model intelligence.

**What defenders should ask:** Which activities in our environment become materially easier to automate when existing offensive tools can be orchestrated through a common agent interface?

### 7\. Cairn: Attack-path exploration as a search problem

**Repository:** [https://github.com/oritera/Cairn](https://github.com/oritera/Cairn)

Cairn describes itself as a general-purpose AI state-space search engine, initially validated through autonomous penetration testing. Its architecture emphasizes coordinated exploration and shared state rather than simply issuing a long sequence of predefined commands. In my opinion, this is one of the more interesting directions in the entire category.

Real environments are messy. An attempted path may fail because of an unexpected permission boundary, a missing dependency, a misidentified service, or an assumption that turns out to be wrong. Useful adversarial exploration requires the ability to preserve what has been learned, reconsider options, and investigate alternatives. Cairn is an example of developers treating that problem explicitly as search.

CTI note: Google’s November 2026 threat reporting also identified Cairn among the frameworks observed in intrusion activity.

**What defenders should ask:** Does our security testing explore alternative routes to an objective when an initial technique fails, or does the assessment effectively end when the predefined checklist runs out?

### 8\. PentestGPT: Keeping an investigation coherent

**Repository:** [https://github.com/GreyDGL/PentestGPT](https://github.com/GreyDGL/PentestGPT)

PentestGPT is an LLM-powered penetration-testing framework concerned with supporting and automating security-testing workflows. Its importance is partly historical and partially architectural. One of the longstanding difficulties in AI-assisted pentesting is maintaining coherent context throughout an investigation. This is why some vendors have adopted swarming as a technique.

A kill chain is not a collection of isolated commands cobbled together into a disjointed “narrative” (that’s a pentest). Findings from reconnaissance inform later decisions. Which means, failed attempts matter. Credentials, access levels, application behavior, and previously established facts change which next steps make sense. Frameworks such as PentestGPT help illustrate how developers have approached that continuity problem.

The lesson for defenders is that an AI agent’s capability cannot be assessed solely by asking whether its underlying model can write an exploit. Its ability to retain relevant context and chain it appropriately may be just as important.

**What defenders should ask:** Are we assessing individual vulnerabilities in isolation, or testing what becomes possible when information gathered across multiple stages is combined?

### 9\. CyberStrikeAI: When the offensive toolkit gets an AI orchestrator

**Repository:** [https://github.com/Ed1s0nZ/CyberStrikeAI](https://github.com/Ed1s0nZ/CyberStrikeAI)

CyberStrikeAI is an open-source, AI-native security-testing platform designed to coordinate offensive-security tools through agent-driven workflows. It brings together reconnaissance, vulnerability discovery, exploitation testing, and reporting within a common orchestration framework.

The interesting development isn’t the individual tools, we’ve had those for years. It’s the ability to connect them through a system that can interpret results, select subsequent actions, and pursue a testing objective without requiring a human to manually coordinate every step, not unlike its more famous cousin, ARTEX.

Also being seen in the wild front, Google’s November 2026 threat reporting identified CyberStrikeAI among the offensive-agent frameworks observed in malicious activity. The fourth one so far in this list alone, if we count ARTEX.

**What defenders should ask:** Are our detection and validation programs designed around individual attack techniques, or can they recognize and withstand coordinated sequences of activity pursuing a larger objective?

### 10\. Awesome Security Agent Harnesses: The ecosystem is bigger than any one framework

**Repository:** [https://github.com/Ed-Marcavage/awesome-security-agent-harnesses](https://github.com/Ed-Marcavage/awesome-security-agent-harnesses)

The final entry is deliberate. ASAH is a curated directory, not an autonomous attack tool. It organizes projects spanning AI penetration testing, vulnerability discovery, fuzzing, code auditing, defensive agents, cyber ranges, benchmarks, and agent orchestration.

Why include a directory in a list about what comes after ARTEX? Because the most important development may not be another framework with a sick name. It may be the growing availability of interoperable components: tools for observing environments, agents for exploring them, execution systems for taking action, and benchmarks for evaluating whether the resulting work was useful.

A single project can be discontinued, archived, or replaced. The engineering patterns it helped establish can persist across dozens of successors.

**What defenders should ask:** Are we tracking individual tools by name, or understanding the underlying capabilities that can be recombined into new offensive workflows?

### What these projects actually tell us

None of these repositories should be treated as proof that fully autonomous AI can reliably compromise any organization it encounters. Some are research projects. Some are specialized testing frameworks. Some are broader orchestration systems. Their performance, maturity, and operating assumptions vary considerably.

But most importantly: open source is not synonymous with maliciousness. The same suite can help defenders discover weaknesses, validate remediation, improve software security, and investigate incidents. Offensive-security tools have always been dual-use, ARTEX wasn’t the first, and neither was Kali before that. What is changing is the amount of investigative and operational work that software can coordinate between and without human decisions.

Consider the progression. An agent can inspect an application, develop hypotheses about its behavior, invoke tools to investigate those hypotheses, retain evidence, and adjust its approach when a test fails. Different projects contribute different parts of that workflow. That does not make every component novel. It makes their combination increasingly effective and impactful.

For security leaders, the implication is straightforward: evaluating exposure solely through a list of known vulnerabilities is not enough. An adversary cares about what can be achieved through the relationships between systems, identities, applications, controls AND open-source tools. Just like a vulnerability, a tool may be unremarkable in isolation and a zero day as one step in a larger attack path.

The defensive challenge is to discover and validate those relationships well *before* an adversary does.

### The question I’d ask security leadership this week

Forget ARTEX for a moment. If an autonomous system were given a legitimate testing scope and an objective inside your environment today, how much of its reachable attack surface could your security program actually account for?

Not how many assets appear in the inventory. Not how many vulnerabilities have been scanned. Not how many security tools have been purchased. How much of the environment has been meaningfully tested? Which controls have been proven to work? Where do identities, applications, and dependencies create unexpected routes to sensitive outcomes? And how quickly could you verify that remediation actually closed those routes?

Whether the adversary uses ARTEX, one of the projects above, a custom-built agent, or a very talented human with a terminal and a spectacular amount of free time, the outcome is the same. The next generation of offensive AI will have different names, interfaces, and capabilities. Some will disappoint, some will succeed. And inevitably, some will be repackaged and sold back to us with a more expensive adjective.

The objective has never changed: attackers still want to find a path to something they shouldn’t be able to reach. What changes is how much ground they can explore while we’re still deciding what to “test” next.

[Get a demo](https://horizon3.ai/contact-us/schedule-demo/)

![NodeZero pentest dashboard showing running and completed tests, host counts, and trends in impacts, weaknesses, and credentials.](https://horizon3.ai/wp-content/uploads/2026/11/nodezero-platform-1024x532.png)

NodeZero® Platform

### Implement a continuous find, fix, and verify loop with NodeZero

The NodeZero platform empowers your organization to reduce your security risks by autonomously finding exploitable weaknesses in your network, giving you detailed guidance around how to prioritize and fix them, and having you immediately verify that your fixes are effective.
