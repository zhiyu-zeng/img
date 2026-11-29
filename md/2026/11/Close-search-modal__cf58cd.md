---
title: Close search modal
source: https://unit42.paloaltonetworks.com/ai-threat-horizon/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-11-29T11:28:04+08:00
trace_id: 52f609ff-c6eb-4fa1-bd18-aa9e7d99bf0d
content_hash: 5a2443880bc9a3fecd2ae5f58ae9292aa8b0619f9efb601bf02c0819aeee4fd8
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
notion_page_id: 42775244-d011-8180-9b88-da592cdb1403
ioc:
  cves:
    - CVE-2026-123633
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## The New Reality of AI Attackers

AI-driven attacks are on the rise, transitioning from theoretical risks to real-world threats. Recent investigations reveal that criminals are using AI to accelerate attacks at scale. We have observed attackers [leveraging AI agents to execute context-aware commands with real-time decision-making](https://unit42.paloaltonetworks.com/autonomous-ai-agent-threat-campaigns/). In one campaign that we observed, a highly persistent threat actor utilizing AI generated 117 unique scripts across multiple languages and executed over 8,000 unique commands in just 12 days whereas normal attackers usually do dozens of commands with a few scripts for similar time periods.

The behavioral difference between human operators and AI agents is staggering. In one attack we observed, humans acted followed by an agentic AI attacker. In the first (human attacker) phase, time between commands averaged roughly 24 seconds. The hackers made typographical errors, repeated manual checks and demonstrated environment confusion. On the other hand, in the agentic phase of the attack, we observed flawless, zero-syntax-error commands with a median gap of just 1.4 seconds.

When an AI agent is instructed to execute aspects of an attack, it rapidly scans networks, attempts to escalate privileges and utilizes legitimate native tools to blend in. Because of AI’s machine-speed execution, our Mean Time To Respond (MTTR) metrics must improve considerably. Attack isolation and near real-time response are now critical mandates. If we wait hours to react, an AI agent can have already enumerated our cloud infrastructure and extracted or encrypted our data.

To effectively defend against AI-powered attacks, defenders must employ AI-powered tools. This should be done right where the attacks happen. Defenders should also strive to understand the behaviors that separate AI-based attacks from normal operations, whether fully autonomous or partially controlled by a human.

## The Power of Edge AI and Layered Detection

To counter adversaries operating at automated speeds, defense must occur where the attack takes place. Leveraging AI on the edge, specifically on endpoints and Next-Generation Firewalls (NGFW), is a major strategic necessity. Edge-based AI can process telemetry instantly, making split-second decisions to terminate malicious web shell sessions or block active privilege escalation attempts locally.

Edge AI is also exceptionally fast. In our own product deployment, edge AI operated in milliseconds rather than taking minutes like agentic LLMs. It can function independently of cloud access or continuous network connectivity. This capabilities shift is crucial for several key reasons:

-   Even if an attack vector is used to temporarily disable network traffic to operate silently, local edge AI maintains detection coverage
-   It enables defenders to catch and isolate threats at the earliest possible stage
-   It safeguards sensitive corporate data locally without requiring telemetry or proprietary data to be transmitted to the cloud for analysis

## The Defender’s Ultimate Advantage: Knowledge and Context

Despite their speed, agentic AI attackers have a foundational weakness that affects any attacker: They enter your environment without information. To operate, they must perform extensive reconnaissance, port sweeping and environment enumeration. This is where defenders hold the ultimate upper hand through comprehensive AI analytics.

Winning against machine-speed adversaries requires turning the advantage into real-time detection through automated data fusion and detection. By collecting telemetry across diverse network, endpoint, identity and cloud sources, normalization can map these distinct data streams into a single, cohesive schema. Advanced stitching can then merge related events across these disparate sensors into unified, context-rich stories rather than disconnected events.

Observing these integrated stories allows AI analytics engines to establish baselines of normal organizational behavior across the entire ecosystem. While establishing baselines has been longstanding best practice, AI analytics engines have made it easier for defenders to create these and keep them up to date.

Because threat actors lack this context, their automated attempts to rapidly map the terrain inevitably trigger detectors against established baselines, immediately exposing their presence across our detection layers.

Detection alone was never enough to stop machine-speed threats, but the issue is even worse in the era of AI attacks. Detecting an intrusion minutes after it begins still leaves defenders vulnerable if no immediate action is taken, and in those minutes an agentic AI attacker can cause significant damage to your organization. To truly close the loop against these attacks, organizations must combine real-time detection with automated response capabilities, enabling instant attack isolation and automated remediation before critical systems or data can be compromised.

## The Basics Still Matter (But Require A New Approach)

While the sheer volume and speed of AI attacks can seem daunting, there is a positive takeaway: AI-empowered threat actors are not invisible, and their campaigns are entirely detectable. Every attack that we observed triggered alerts, and deep forensic investigations enabled us to reconstruct the attack lifecycles.

The cybersecurity basics still matter. The tools we have relied on as defenders in the past, including XDR solutions, network monitoring and active prevention rules, are still essential and relevant today. We do not need to throw away our playbooks; we simply need to use them differently. By utilizing our existing tools to automate isolation, leaning into AI on the edge for real-time response and trusting our baseline knowledge of our own environments, we are well-equipped to win against the next generation of threats. Crucially, unifying these tools into a cohesive SOC platform connects the dots across the enterprise — where vertical integration and correct platform usage ultimately drive vastly superior security outcomes.

If there’s one thing to take away from this, it is that Mean Time to Detect and Mean Time to Respond (MTTD and MTTR) are still king. But if we want to win these battles, detection and response times must drop to minutes, not hours.

*To safeguard your organization against the unprecedented speed and adaptability of AI-driven threats, now is the time to evaluate your defense strategy. Ensure your enterprise is equipped with advanced detection and response capabilities, deploy robust security technologies across your endpoints, network, cloud and identity environments, and continuously refine their configurations to eliminate coverage gaps. Take action today to empower your security operation with the real-time visibility, automated response, and contextual intelligence needed to stay ahead of next-generation adversaries.*

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: NGINX HTTP/2 Use-After-Free: CVE-2026-123633](https://unit42.paloaltonetworks.com/cve-2026-123633-nginx-http2-vulnerability/ "NGINX HTTP/2 Use-After-Free: CVE-2026-123633")
