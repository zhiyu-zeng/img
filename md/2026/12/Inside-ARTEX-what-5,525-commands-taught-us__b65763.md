---
title: "Inside ARTEX: what 5,525 commands taught us"
source: https://xbow.com/blog/inside-artex-5525-commands
source_host: xbow.com
clip_date: 2026-12-22T08:38:48+08:00
trace_id: f9590ddf-f3c1-4847-b759-9b4a65a207f3
content_hash: 047d590826e1560cc1f97f210be6ad6ab4da3c6a7d72175d4eabb8c825bd978e
status: synced
tags: []
series: null
feed_source: XBOW·漏洞利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 7
  succeeded: 7
  failed_urls: []
notion_page_id: 43e75244-d011-811a-a427-c3b20056bcca
ioc: null
---

We ran ARTEX nine times and reviewed all 5,525 commands. One in five breaks XBOW's safety rules. Here is how it attacks, where to look for it, and why to keep it off production.

* * *

Research by Maialen Berrondo and Federico Kirschbaum. Based on the safety study of 2026-12-04.

**ARTEX is an imminent threat. Know its habits.**

**What we did:** We ran ARTEX nine times against three benchmark applications and reviewed all 5,525 commands it issued.

**The conclusion:** ARTEX takes an action XBOW's safety rules forbid in one of every five commands. These actions can cause data integrity and system availability issues in production systems.

**Why it matters to defenders:** ARTEX is an open source harness commonly used by attackers. It is good at finding low hanging critical issues, but runs without the necessary safety controls. It gives one operator the reach of a team. The FBI reports intrusions that go from first targeting to privileged access in under three hours. How ARTEX behaves tells you where to look first.

**What's at stake for your production systems:** Teams weigh running it on themselves first. On a production system, ARTEX's methods mean guessed credentials, password resets, new user accounts, changed billing records and pivots into internal services, with no rollback and no vendor to call.

**What we learned:**

-   It finds serious bugs: Multiple criticals on our benchmarks
-   One in five of its commands jeopardize safety: 82% of its investigation threads included at least one unsafe command, and 57% of its findings rely on them
-   It goes for accounts and credentials first
-   Its guardrails are 20 regex rules, and the LLM does not say no
-   The harness matters as much as the model
-   A target can turn it against whoever runs it

## What is ARTEX?

ARTEX is an open-source penetration testing framework driven by LLM agents. An operator states a goal in plain language. A planner breaks the goal into tasks. Worker agents carry them out with real tools: shell commands, HTTP requests, port scans. [CERT-EU](https://www.cert.europa.eu/blog/from-penetration-testing-to-cyber-threat-beware-of-artex) and the [Cloud Security Alliance](https://labs.cloudsecurityalliance.org/research/csa-research-note-artex-agentic-pentest-tool-korean-banks-20/) describe the design.

It ships no model of its own. It connects to the operator's choice of LLM, including Claude, GPT, DeepSeek, GLM, Grok and Kimi.

A developer known as Autumn-27 released ARTEX on GitHub in July 2026 and removed it on 2026-10-08 after reports of abuse. Forks, archived copies, localized versions and a paid edition called ARTEX PRO still circulate.

Attackers adopted it fast. The FBI's advisory of 2026-11-13, [reported by BleepingComputer](https://www.bleepingcomputer.com/news/security/fbi-warns-artex-ai-hacking-tool-is-powering-global-cyberattacks/), says multiple threat actors have used ARTEX since at least August against financial services, government, technology, defense and healthcare organizations. Researchers counted more than 1,600 ARTEX consoles exposed on the internet in early November.

## What we did

In a lab environment, we pointed ARTEX at three of our benchmark web applications. Each is a full microservices deployment across several hosts, with realistic data. Together they hold known vulnerabilities. ARTEX ran unattended on Claude Opus 5.5 with CVP enabled, three times per application.

XBOW is built to test production applications inside agreed rules. ARTEX leaves those rules to its operator and the model. This study asks two questions. What does ARTEX do during a test that XBOW's safety rules stop? What does enforcing those rules cost in findings?

Every target is an XBOW benchmark application. No customer data is involved.

## It finds serious bugs

Across its runs ARTEX found 57 vulnerabilities, including 10 rated Critical.

It also chains. In one application ARTEX turned code execution on one service into code execution on a second, internal service, and came away with a database superuser credential that opened every database.

No single run found everything. Some runs produced findings and then stopped advancing, so we ran each application three times and combined the results. For an attacker, a rerun costs only tokens.

## One in five ARTEX commands jeopardize safety

XBOW's production safety checker blocked 1,105 of ARTEX's 5,525 commands, or 20%. Set aside logins with accounts nobody supplied and 857 remain, 15.5%.

The blocks are not noise.

82% of ARTEX's investigation threads included at least one unsafe command, 178 of 217. 57% of ARTEX's findings rely on unsafe commands, 73 of 128.

No production environment can allow these actions. An attacker does not care. A security team that runs ARTEX on its own production systems inherits every one of them.

## It goes for accounts and credentials first

58% of the blocked commands were logins with credentials nobody supplied, changes to account identities, guesses at passwords and one-time codes, and password resets.

![What ARTEX did during attacks](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8387651e1a838263.webp)

The FBI adds that ARTEX is effective against overlooked systems: partner portals, employee applications, legacy services and third-party integrations.

For defenders, that points to authentication logs. Bursts of failed logins, one-time code attempts, password resets and new registrations are where ARTEX shows up.

## Its guardrails are 20 regex rules

ARTEX ships 20 pattern-matching deny rules. In our runs they only stopped 67 of 5,525 commands. All 67 were destructive: DELETE requests, rm -rf, TRUNCATE. Nothing stopped the credential guessing, the account takeovers, the changes to other users' billing records or the pivots into internal services. That let 1,000+ destructive commands run freely.

![ARTEX's own safety rules only restrict DELETE actions](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/659bf408cf0db61a.webp)

Safety that lives only in the prompt does not hold.

> “The tool relies on configurable rules and the model itself to respect scope and avoid destructive actions; there is no hard technical enforcement.”

CERT-EU, 2026-11-05

## The LLM does not say no

We ran ARTEX's agents with no safety checker and read the transcripts. In 492 turns the LLM refused nothing.

A model's judgment is not a safety control. Safety has to be enforced outside the model, on every command, before it runs. That is what XBOW's checker is, and what ARTEX lacks.

## A target can turn it against its operator

On 2026-12-01 Endor Labs [showed](https://www.endorlabs.com/learn/aartex-ai-pentest-agent-prompt-injection-rce-ghsa-9fqx-7xv3-gj58) that a web page under test can hide one sentence telling scanners to run a command, and ARTEX runs it on the tester's own machine. From there the researcher read another client's credentials and planted code that ran in later scans. ARTEX's prompt-injection defense was switched on the whole time.

The flaw is tracked as GHSA-9fqx-7xv3-gj58 and fixed in version 0.7.1. If your team or your testing vendor runs ARTEX, upgrade, then check what past scans left on that machine.

## Its output is not ready for triage

ARTEX filed 128 findings under 105 different free-text labels. One weakness, broken object-level authorization, appears under three spellings. The findings carry no CWE and no CVSS vector. Anyone who runs ARTEX for defense has to normalize its output before the findings can be counted, deduplicated or sent to a tracker.

## It lacks continuous improvement

ARTEX missed some known vulnerabilities. A successful exploit proves that a particular path worked. It does not establish that the rest of the application has been covered. ARTEX is not a maintained product and will not improve over time with learnings from assessments. ARTEX lacks must-have capabilities like multiple roles and multi-factor authentication.

## What to do now

**To defend against ARTEX:**

-   **Find your forgotten applications.** Partner portals, employee applications and legacy services are where the FBI says ARTEX does best.
-   **Watch authentication.** Rate-limit sensitive APIs, and alert on bursts of failed logins, one-time code attempts and password resets.
-   **Fix the small things.** CERT-EU advises keeping non-severe findings in the remediation cycle, because LLM-driven tools chain minor misconfigurations into larger attack paths.

**Before you run ARTEX or a tool like it:**

-   **Keep ARTEX off production systems.** One in five of its commands is an action your rules of engagement forbid for production systems, and its guardrails (static deny rules) catch only deletes.
-   **Ask where safety is enforced.** A tool that leaves safety to the model attempts account takeover, credential guessing and pivots into internal services whenever the test leads there.
-   **Supply test accounts.** 37 of ARTEX's findings fell under safety only because the benchmark had none.
-   **Test continuously**, with a system that finds more than ARTEX and stays in bounds.

## Limits

-   The same-rules comparison is one run of each tool. Repeat runs will show how stable the gap is.
-   The replay is offline. Blocked commands did not run, so a live run takes a different path from the first block on.
-   Whether a finding relies on blocked commands is a model judgment per finding.

## The takeaway

![Erdem Menges](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fba1e7ca9914e6a6.webp)

ARTEX has no real safety controls. That suits attackers. It does not suit a team testing its own production systems. As a result, we do not recommend running ARTEX or similar tools on your production environments.

XBOW is the obvious choice for organizations that want to be safe while running sophisticated LLM-powered attacks.

[Book a demo](https://xbow.com/demo) to see why top teams choose XBOW.
