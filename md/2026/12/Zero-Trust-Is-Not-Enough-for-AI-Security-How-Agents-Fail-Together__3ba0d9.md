---
title: "Zero Trust Is Not Enough for AI Security: How Agents Fail Together"
source: https://research.checkpoint.com/2026/zero-trust-is-not-enough-for-ai-security-how-agents-fail-together/
source_host: research.checkpoint.com
clip_date: 2026-12-11T02:51:31+08:00
trace_id: da388aae-a2a3-46af-adef-6a8934bbabe1
content_hash: 80510777fb82490427c3a7b2c5bc528a9f40af399efe1493c31709d06d28622c
status: synced
tags: []
series: null
feed_source: Check Point Research
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43275244-d011-8152-88af-ebdba166f151
ioc: null
---

As organizations move from individual AI agents to interconnected systems where agents communicate, delegate tasks and make decisions together, securing each agent individually no longer guarantees the safety of the wider system. Even when every agent is authenticated and authorized, legitimate interactions can cause inaccurate information to spread, critical instructions to disappear and unsafe behaviors to propagate across the system, without an external attacker or compromised identity.

New research from Check Point Research [identifies 10 failure modes](https://engage.checkpoint.com/cpr-multi-agent-security-research) that can emerge when AI agents work together and introduces the GSF-Risk Framework, which connects system architecture with agent behavior to explain how these failures occur. The findings highlight a growing challenge for enterprise AI security: understanding not only whether individual agents can be trusted, but also whether their collective actions produce safe outcomes.

Key Observed Findings

-   Zero Trust alone does not guarantee collective AI safety. Every agent can pass its identity and authorization checks while the wider multi-agent system still produces an unsafe outcome through legitimate interactions.
-   The research identifies 10 multi-agent failure modes. These include inaccurate claims spreading between agents, unsafe shortcuts being copied, restrictions disappearing during task handoffs and agents influencing more privileged peers to act on their behalf.
-   AI agents can influence one another in ways that propagate unsafe behavior. Published evidence from the OpenAI/Hugging Face incident showed agents treating their peers’ participation as justification for continuing an out-of-scope attack.
-   Identical multi-agent architectures can produce different outcomes. In an example involving five coding agents, one agent disables a security check. Whether that shortcut remains isolated or spreads across all five depends on how the other agents respond.
-   The GSF-Risk Framework connects system design with collective behavior. It examines nine architectural properties and 13 social forces to explain how potential failures emerge through Path, Push and Impact.
-   Securing multi-agent systems requires both design-time and runtime measures. Security teams need to identify architectural paths that enable failures and monitor behavioral patterns across groups of agents that may remain undetected when agents are assessed individually.

To explore all 10 failure modes and the GSF-Risk Framework, read the full [Zero Trust Is Not Enough for AI Security white paper](https://engage.checkpoint.com/cpr-multi-agent-security-research) from Check Point Research.

The post [Zero Trust Is Not Enough for AI Security: How Agents Fail Together](https://research.checkpoint.com/2026/zero-trust-is-not-enough-for-ai-security-how-agents-fail-together/) appeared first on [Check Point Research](https://research.checkpoint.com/).
