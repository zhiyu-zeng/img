---
title: Back Button
source: https://www.rapid7.com/blog/post/ai-make-your-security-data-work-for-ai-tools
source_host: www.rapid7.com
clip_date: 2026-12-11T02:56:16+08:00
trace_id: 89b1a477-99af-471e-8362-dafe3cb4b2d1
content_hash: 5ce20b300185e4919fcb640096e5f89d8c11068969583931689e2bbff82d12bc
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43275244-d011-8165-aeaf-dd7b1fd8d54f
ioc: null
---

*Introducing Rapid7 MCP Gateway, bringing supported Rapid7 SIEM data into your team’s approved AI tools.*

Security teams face a steady stream of activity to investigate, often with limited time to determine what needs attention. A suspicious login could be harmless, or it could be the start of an account compromise. To tell the difference, an analyst needs to find the relevant records, check for related activity, and understand what the evidence shows before deciding what to do next.

[Model Context Protocol](https://www.rapid7.com/fundamentals/model-context-protocol-mcp/) (MCP) gives AI tools a standard way to connect to security data. That means an analyst can ask a question, follow a lead, and review the records behind an answer within the AI workflow their team chooses. Rapid7 MCP Gateway brings that connection to supported Rapid7 SIEM capabilities. It’s a Rapid7-hosted connection that uses the analyst’s existing product access and permissions.

## Follow the question to the evidence

Say an analyst is reviewing that suspicious login. They could ask their AI tool for the user’s recent sign-ins, then search Rapid7 logs for other activity from an unfamiliar IP address. If they find a related investigation, they can review its case details and alerts before deciding whether to escalate.

The absence of results needs care, too. If the analyst expects activity but finds none, they can check whether the relevant sources were reporting. That helps them distinguish a quiet search from a possible gap in the evidence.

For someone newer to investigations, a plain-language question can be a practical starting point. An experienced analyst can refine the search and pursue a specific lead. Both still need to examine what the records show. In a [2026 ISC2 survey](https://www.isc2.org/Insights/2026/07/rethinking-ai-impact-on-cybersecurity-roles?utm_source=chatgpt.com), 63% of cybersecurity professionals using AI said they spent more time reviewing or validating its outputs than they had a year earlier. The goal here is to make the supporting evidence easier to reach, while keeping the judgment with the security team.

## What’s available now

**MCP Gateway is now available to eligible Rapid7 SIEM customers.** It gives teams four ways to work with their data through a supported AI client:

-   **Search logs:** Ask questions about activity and retrieve relevant log records without building every query from scratch.
    
-   **Review investigations:** Bring case details and associated alerts into an AI workflow to understand what has already been found and prepare a handoff.
    
-   **Check collection health:** See whether supported data sources are reporting before treating missing results as evidence that nothing happened.
    

The Gateway uses the customer’s existing Rapid7 product access and permissions, with MCP gateway tools currently read-only. Teams choose and approve the AI tool they connect, and analysts remain responsible for reviewing its output before acting. Claude Code, Claude Desktop, ChatGPT, and Codex are all supported by the initial release.

## Start with a question your team already asks

A good first use case is a recurring investigation question, such as “What happened around this unfamiliar login?” Identify the records an analyst normally gathers, connect an approved AI tool, and see whether the workflow helps them reach the evidence and an informed next step.

The Gateway will launch with Rapid7 SIEM capabilities. Stay tuned for additional capabilities, including planned Exposure Management workflows in 2027. For current availability, supported tools, and setup guidance, see the [MCP Gateway documentation](https://documentation.rapid7.com/command-platform/mcp-gateway/mcp-overview.htm).
