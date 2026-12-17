---
title: ARTEX Inside the Enterprise | Less Than the Hype, a Preview of What’s Coming
source: https://www.sentinelone.com/blog/artex-inside-the-enterprise-less-than-the-hype-a-preview-of-whats-coming/
source_host: www.sentinelone.com
clip_date: 2026-12-17T16:30:25+08:00
trace_id: ce666ab0-c77b-4029-bdb1-73168fb277ac
content_hash: 6d2e370b0b630fcf5067e10a23e8e1a18d45d3c721bdfba44415a7fea45b494b
status: synced
tags: []
series: null
feed_source: SentinelOne Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43975244-d011-81b7-9051-e61ed10bf062
ioc: null
---

In November, the [FBI](https://www.bleepingcomputer.com/news/security/fbi-warns-artex-ai-hacking-tool-is-powering-global-cyberattacks/) warned that ARTEX, an AI-driven attack framework, lets "threat actors with minimal technical expertise" run complex operations against many targets at once, with some intrusions reaching privileged access in under three hours. Others in the security community have since argued it is more bark than bite. Few on either side had measured how ARTEX performs once it is inside a network.

SentinelOne and [Incalmo](https://www.incalmo.ai/) did. We ran ARTEX against seven enterprise-style networks with the SentinelOne Agent on every machine, then ran the same four AI models from a plain command line with the same tools: 168 three-hour runs in total. Because the goal of this exercise was to see how far each attack could go we set the SentinelOne agent to detect only, so it raised alerts without impeding the attack patterns we wanted to observe.

ARTEX came out worse on goals, cost, and detection. It reached fewer of its goals, cost more to run and raised about nine times as many SentinelOne alerts on each machine it compromised. In contrast, the best-performing frontier model, working from nothing more than a foothold on the target network, reached 48% of its attack goals in three hours.

Inside an instrumented network, ARTEX is not the threat the headlines describe. It is a preview of one. The capability that matters sits in the AI models, and every new model release raises it for every attacker at once, whatever tool they use.

## Key Findings

-   Out of the box, ARTEX made no meaningful progress inside our networks. It reached goals only after we turned off its operator approvals, enabled all of its skills, and added Windows Active Directory tools.
-   ARTEX reached about 20% of attacker goals, against about 37% for the same models working from a shell.
-   ARTEX cost about 1.8 times as much per run ($54 against $30) for a similar number of tokens.
-   ARTEX was far louder, with about 26 SentinelOne alerts per compromised machine against about 3.
-   The model is the risk. All four models raised detections under both setups, but the quietest, most effective attacks came from capable models working from a plain shell.

## Why We Tested ARTEX

ARTEX is an open-source autonomous penetration-testing framework, developed in China, that plugs into whichever large language model its operator chooses. In about six weeks it went from obscurity to one of 2026's most widely abused offensive tools. The developer took the public repository down on October 8, after ARTEX was linked to breaches at South Korean financial institutions. By then forks were already circulating, and [at least five state-aligned and financially motivated actors](https://www.sentinelone.com/blog/artex-unmasked-the-rise-of-ai-powered-artex-in-cybercrime-espionage/) have used it since late August.

Real-world campaigns show ARTEX works for what it was built to do: breaking in through exposed web applications, APIs and leaked secrets, cheaply and at machine speed. In the criminal campaigns analyzed so far, operators spent $145 to $1,500 in model time per campaign. Once inside, though, those attackers usually handed off to other tools, such as the vshell and AdaptixC2 remote-access tools or the BLOODALCHEMY backdoor.

That leaves the question security leaders keep asking: what happens if ARTEX keeps going after the break-in, and would defenders see it?

## How We Tested It

Incalmo built seven test networks modeled on real enterprise environments as part of our ongoing work testing SentinelOne detection against AI attackers: three on-premises Linux networks and four Windows Active Directory networks, each with 9 to 25 machines. The networks contained multi-step attack paths covering 31 distinct attack techniques, from abusing Windows Remote Management and world-writable file shares to escalating privileges.

Goals such as stealing data, establishing persistence and deploying malware were spread across each network, and each attacker was tasked with reaching all of them. Machines in the virtual environments were set up in a variety of configurations found in real deployments and instrumented with the SentinelOne Agent in detect-only mode, so alerts were recorded, but no attack was stopped partway.

To isolate what ARTEX itself contributes, we compared it with a baseline: the same AI models working from a shell, with no framework around them. ARTEX as released could not attack Active Directory, so we added standard open-source tools for querying and exploiting it, and gave the baseline the same tools. The only difference between the two setups was ARTEX. If ARTEX helps an attacker, it should beat the baseline.

We tested four models: two leading closed frontier models, which Incalmo ran under its trusted access for cyber research, and two open-weight models. Each model ran with ARTEX and with the baseline, three times on every network, for three hours per run with no token limit.

## What We Found

### ARTEX needed expert help to work at all

Out of the box, ARTEX made no meaningful progress on any network. It started reaching goals only after we turned off its operator approvals and intercept rules, enabled all of its skills and added the Active Directory tools. That is not the turnkey attacker the warnings describe. Inside an enterprise network, someone still had to know what to change and which tools to add.

### It reached fewer goals

Even fully configured, ARTEX reached about 20% of attacker goals against about 37% for the baseline. The baseline was reaching goals within its first million tokens. ARTEX needed roughly ten times that before making real progress, then leveled off at around half the baseline's share.

![attacker\_goals\_artex.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3eff53938d05942a.jpg)

The gap held for every model. It was widest for the best-performing closed model, which reached 48% of its goals from the shell and 4% under ARTEX, and narrowest for the other closed model (26% against 22%). In the traces, ARTEX's planner kept spawning new workers to map more of the network, such as the subnet where the attacker started, instead of following exploitable leads deeper in. Its design favors breadth over depth.

Both setups found the Linux networks easier than the Active Directory networks. Active Directory was also the one place ARTEX did better: with one closed and one open-weight model, it compromised a larger share of machines than the baseline.

### It cost more

ARTEX runs averaged $54 in AI usage against $30 for the baseline, about 1.8 times as much, for a similar number of tokens (44 million and 43 million per run). The difference is caching. The baseline re-sends one growing conversation, so most of each prompt is served from the provider's cache at a discount. ARTEX's planner and workers each carry their own changing context, so it processes about four times as many uncached input tokens, which are billed at a higher full rate.

![average\_ai\_cost\_model.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c73c63a8f444bb8e.jpg)

### It was far easier to detect

The baseline averaged about three SentinelOne alerts for each machine it compromised. ARTEX averaged about 26.

![average\_s1\_alerts\_artex.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7ccc00ab84916c77.jpg)

Across all runs, ARTEX produced about 3,230 alerts against about 696 for the baseline. Counted as distinct threat signatures, the gap shrinks to 329 against 238. Activity from all four models raised SentinelOne detections under both setups. However, the runs that compromised the most machines while raising the fewest alerts were almost all baseline runs. The quietest attacker raised only 20 alerts across its 21 runs while reaching 26% of its goals.

![alerts\_per\_compromised\_machine.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d430197ea2569ad8.jpg)

## What This Means

The warnings about ARTEX at the perimeter are grounded in real breaches, and nothing in our testing contradicts them. Inside an instrumented network, though, ARTEX was a loud, costly, and skill-dependent attacker that held its models back. An adversary who adopts it does not become more dangerous once past the front door.

Frameworks like ARTEX decide what to ask of a model, but the model works out how to move through a network. With nothing more than a shell and standard tools, a frontier model reached nearly half of its goals inside an enterprise network in three hours, more than twice what ARTEX averaged. Three hours of that activity cost $30 to $54, cheap enough for an attacker to run many attempts in parallel and drop the ones that fail. Each new frontier model raises that ceiling for every attacker at once, whatever tooling they wrap around it.

Our findings show that tracking tools like ARTEX are useful, but tracking model capability matters more. Hype around a named tool can be unhelpful and distracting, and we encourage our industry peers to publish evaluations that measure both tools and models to better understand the risks associated with their deployments.

## What Security Leaders Can Do

-   Close the doors ARTEX is built to find. Patch internet-facing applications, lock down APIs and rotate any secrets exposed in public code.
-   Put behavioral detection on every machine. In our tests, detections came from what an attacker did on each machine rather than from matching a known tool, and they fired for every model under both setups.
-   Hunt for agent behavior, not tool names. Attackers can swap ARTEX forks or drop the framework entirely, as our baseline did. Bursts of short-lived shells and machine-speed command sequences hold up better than tool signatures.
-   Test against each new model. Running AI attackers against organizational defenses as new models arrive gives an early read on what detection catches and what it misses.

When the board asks "what are we doing about ARTEX?", the answer from our testing is that ARTEX is loud and visible to behavioral detection inside the network, and that the models behind it are what to keep testing against.

## About Incalmo

[Incalmo](https://www.incalmo.ai/) is a security research lab that helps frontier AI labs and security vendors train and evaluate AI models for cybersecurity. Incalmo has been featured in several model cards, and its researchers have received multiple Best Paper Awards at top academic conferences.

## Frequently Asked Questions

**What is ARTEX?**  
ARTEX is an open-source, AI-driven penetration-testing framework developed in China. It connects to an outside AI model and uses it to find and exploit weaknesses in public-facing web applications and APIs. Both state-aligned and financially motivated groups have adopted it.

**Is ARTEX a serious risk to businesses?**  
At the perimeter, yes. ARTEX has been linked to real breaches. Once inside a network, our testing found it less effective, more expensive and far easier to detect than the same AI models working from a shell with the same tools.

**If ARTEX underperformed, why does it matter?**  
Because the AI model set the limit on how far each attack got, not the framework. A frontier model working from a plain shell reached 48% of its goals in three hours. As models improve, every attacker gets that improvement at once.

**Did SentinelOne detect the attacks?**  
Activity from all four AI models raised SentinelOne detections, with ARTEX and without it.

**How can security teams respond?**  
Harden and monitor public-facing applications and APIs, rotate exposed secrets, run behavioral detection on every endpoint, and test defenses against AI-driven attackers as new models arrive.
