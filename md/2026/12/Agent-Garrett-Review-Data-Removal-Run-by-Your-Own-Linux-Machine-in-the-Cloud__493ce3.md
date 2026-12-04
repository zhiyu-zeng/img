---
title: "Agent Garrett Review: Data Removal Run by Your Own Linux Machine in the Cloud"
source: https://garrettstimpson.ca/posts/2026/11/30/agent-garrett-review/
source_host: garrettstimpson.ca
clip_date: 2026-12-05T00:11:35+08:00
trace_id: 2103bc6e-a697-46d2-b80e-656fb413fde3
content_hash: 006d9e6a2b390725e5797893f44530848042b2f1807048e155f49e526acbadcb
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42c75244-d011-81df-9153-c11eccd68cda
ioc: null
---

Most data removal services work the same way. You hand over your details, a company you never see sends some emails, and months later a dashboard shows you a percentage. You never learn what ran, where it ran, or what it found.

Agent Garrett is built differently, and the difference starts with the hardware. **Every Agent account gets its own private Linux machine in the cloud**: a Debian container with its own database, its own headless browser, its own credentials and a real network toolkit, driven by an AI agent engine written in Go. It wakes itself on a five-minute heartbeat, keeps working with your browser closed, and sleeps when there is nothing to do.

Around that machine runs a removal pipeline that works a registry of more than 800 data brokers, sends requests in your name under the privacy law where you live, reads the replies, and pushes back when a broker refuses.

It costs $4.99 a month.

> **Disclosure:** Agent Garrett is built and run by Garrett Stimpson, who also writes this blog. This review describes the service as it runs on 30 November 2026, checked against the live product and its source code.

## At a glance

-   **Price:** $4.99 a month for the Agent plan, billed monthly or 12 months at once. CAD in Canada, USD in the United States.
-   **Free trial:** the 72-hour Privacy Pass sends opt-out requests to 50 data brokers. Cancel before it ends and you pay nothing.
-   **Broker registry:** 801 active brokers today. 720 apply wherever you live, the rest by country.
-   **Where it runs:** your own private Linux machine, plus Cloudflare’s global edge platform.
-   **Your effort:** sign once with your typed name. Garrett does the legwork.
-   **Sign-up:** email, Google or Facebook. No card needed to create an account.
-   **Cancel:** any time in Billing. Access runs to the end of the period you paid for.

**What stands out**

-   A private Linux machine per customer, isolated from every other account
-   Works around the clock with your browser closed
-   Requests cite your privacy law where one applies, and refusals get escalated
-   ID demands are answered with your signed authorization, not your passport
-   Every tool call lands in a tamper-evident record you can open and export
-   Identity, dark web, scam and website protection in the same plan

**What to know**

-   Brokers control their own timelines, so a sent request is not a confirmed removal
-   On Agent, the first pass through the whole registry can span several monthly cycles
-   Payments are not refundable, though you can cancel any time

## Why data removal needs a machine of its own

Data brokers are not one website. They are hundreds of companies, each with its own inbox, web form, verification rules and deadlines. Getting yourself out means sending hundreds of properly worded requests, reading hundreds of replies, chasing the ones that stall, and checking whether listings actually disappear. Then doing it again, because brokers keep collecting.

That is not a form-filling job. It is continuous operational work, and it deserves real infrastructure: something that runs on a schedule, remembers everything, keeps evidence, and never depends on you leaving a tab open.

So that is what each customer gets.

## Under the hood: your private Linux machine

![Diagram of one customer's Agent Garrett machine: requests from the dashboard, phone or an MCP client pass a platform gate that picks the machine from the verified sign-in or key, then the customer's own Durable Object with a five-minute heartbeat, then a private Debian Linux container running the Go tater-tot engine, PostgreSQL, headless Chromium and a network toolkit. Other customers run separate machines with no shared state. The machine checkpoints to R2 when idle and reaches AI through a private Workers AI gateway.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4797a5038bdb6e58.svg)

*One customer’s machine, top to bottom. Every account gets its own.*

**The gate.** Every request, from the dashboard, the installable app or your own AI over MCP, lands on a single Cloudflare Worker that verifies your session or API key. That credential, and nothing else, decides which machine the request reaches. Text written by an AI model can never point a call at someone else’s workspace. Isolation is part of the structure, not a filter someone has to remember.

**Your Durable Object.** Each workspace is owned by a Cloudflare Durable Object, a small stateful actor with its own storage and its own alarm clock. The alarms are the heartbeat. Agent tasks review their evidence on a five-minute cloud cycle, so an investigation that starts at midnight is still moving at three in the morning, and a restart picks up exactly where it stopped.

**The machine.** Behind it runs a private Linux container, built on Debian, on Cloudflare’s network. Inside:

-   **tater-tot**, Garrett’s agent engine, written in Go: the goal loop, the tool router and long-term memory
-   **PostgreSQL**, holding findings, facts, task history and everything the agent has learned
-   **Headless Chromium**, so Garrett can open and read pages the way a person would
-   **A real network toolkit**, including nmap, whois, dig, git, ripgrep, curl and Python, alongside dozens of native agent tools

Your machine has its own credentials and its own private storage. It is built from verified source, and that source is removed from the container once the build finishes.

**Sleep and resume.** When there is nothing to do, the machine saves a checkpoint to Cloudflare R2 and stops. The next real task restores it in place. Questions about your history or status are answered from saved state without waking it at all. That is how a dedicated Linux machine per customer fits inside a $4.99 plan: it runs for the seconds it works, not the hours it waits.

**Private AI.** Garrett’s reasoning runs on Cloudflare Workers AI through a private gateway. The server chooses the model, never your browser, and every call is checked against your plan’s budget before it runs.

**Written down before it runs.** The engine works every goal in a bounded loop: recall, inspect, act within scope, verify, remember. Before any tool runs, its arguments are checked against the tool’s schema and your authorization, and the intent is recorded. If anything crashes mid-step, there is still a record of what was about to happen. Success has to be shown with evidence, not asserted.

## The whole platform on one page

![Agent Garrett system design: dashboard and MCP clients reach the Garrett platform Worker, which uses D1 for accounts, billing, authorization and scheduling and runs monitoring, notifications and Live services. Work reaches a private runtime Worker either synchronously or through a per-tenant work journal and dispatcher. The runtime addresses an instance-owned Durable Object that runs a Linux environment with the Go engine, PostgreSQL, a browser and tools, saves checkpoints and memory to R2, and calls Workers AI through a private AI gateway.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b60e4aa2326af363.png)

*Your machine sits at the bottom of a platform built entirely from serverless parts: no server fleet to patch, no single box to fail.*

Your machine and the edge platform work as one system. D1 holds accounts, authorization and the work schedule as a ledger, and a cron trigger repairs any missed wake-up every minute. Durable Objects carry each long-running job: every website guard, identity monitor, scam case and chat conversation has its own. The removal pipeline below runs on that same always-on platform. For the full layer-by-layer tour, read [What Is Agent Garrett? Inside the System Design](https://garrettstimpson.ca/posts/2026/11/04/what-is-agent-garrett-system-design/).

## Signing up

Setup is built so you type as little as possible.

1.  **Create an account** with email, Google or Facebook. No card is needed.
2.  **Choose a plan** and pay on Stripe’s hosted checkout. Apple Pay and Google Pay work on eligible devices, and Agent Garrett never receives your full card number.
3.  **Sign once.** You authorize Garrett to act for you by typing your full name. That signature is what Garrett shows a broker that asks whether you really sent the request.
4.  **Skip the forms if you like.** If you don’t fill in your details first, your encrypted removal profile is built from the name and billing address you gave at checkout.
5.  **Let Auto mode do the rest.** It prepares your private workspace, starts monitoring and turns on your alerts. Details Garrett finds while working, such as usernames or websites, are added to your monitoring for you. Emails and phone numbers wait for your one-tap approval, and anything you mark as not yours is never suggested again.

## What happens after you subscribe

![Seven-step diagram of Agent Garrett's data broker removal cycle: signed permission, a registry of 800-plus brokers, finding and matching listings, sending requests as the customer's agent under their privacy law, reading authenticated replies, pushing back with fallbacks, final notices and regulator complaints, then re-checking and reporting, with a new cycle every month.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e832eb25b0f4f3cc.svg)

*The removal cycle. It repeats every month without you lifting a finger.*

**The registry.** Garrett’s broker registry holds 801 active data brokers today. It is built from the official data broker registries of California, Oregon and Texas, plus companies reported in the EU, the UK, Canada, Australia and Brazil. 720 of them apply wherever you live; the others are added when your address puts you in their country. California’s registry is re-read automatically every day, and newly listed brokers join your coverage on your next cycle.

**Finding you.** Garrett runs direct checks on people-search sites and compares what comes back with your profile. Only strong matches count as your listings, so someone who happens to share your name is not treated as you.

**Sending as your agent.** Every broker gets its own deletion and opt-out request, sent in your name as your disclosed agent, backed by your signed permission. Where a privacy law covers your address, the request cites it: Canada’s PIPEDA, Québec’s Law 25 or the EU’s GDPR.

**Reading every reply.** Garrett reads each reply and acts only on the ones it can prove came from the broker. It follows confirmation links on approved broker routes. When a broker demands a government ID, Garrett first answers with your signed authorization, then asks the broker to act without the document, and only comes to you if the broker still insists. Identity documents are never stored.

**Pushing back.** If a broker points to a web form Garrett cannot complete, Garrett writes to the broker’s published privacy address instead. If a broker refuses again after seeing your signed permission, Garrett sends a final notice: act on the request by a set date, or Garrett files a complaint with the privacy regulator. That escalation is live for California, Québec and the UK.

**Re-checks and reporting.** A listing counts as gone only after Garrett re-checks the page and runs a fresh search. Many brokers act on a request without ever replying, so every case records what the broker said, what was delivered and what Garrett last saw. Your dashboard shows where each broker stands, how your footprint has changed over time, and a printable report, and a weekly email sums up the week.

**Every month after.** A new coverage cycle starts on its own and picks up brokers added since the last one. Broker work runs on its own allowance and never spends your personal AI or compute credits.

## More than data brokers

The Agent plan is a complete personal security service, not only a removal tool.

-   **Dark web and exposure monitoring.** Up to 10 targets across emails, names, usernames, companies and domains, checked against enabled breach and leak sources. Public searches run every 12 hours once you allow them, and new or changed findings are worked by the Go protection engine on your own machine.
-   **Scam and phishing checks.** Bring a text, email or link you’re unsure about. Garrett runs the checks, explains what raised a flag, builds a recovery checklist and follows up twice over the next 24 hours.
-   **Impersonation help.** If someone copies your profile, Garrett helps gather the links and screenshots and draft a report for the platform.
-   **Website Watch** for up to three sites: availability, expected text, public DNS and security headers, checked every five minutes. For a supported Cloudflare Worker, Garrett can roll back to a healthy version you approved in advance.
-   **DNS filtering** for iPhone, iPad, Mac, Android, your browser or a compatible router, blocking known malware and phishing domains. Garrett keeps aggregate counts and connection times, never your browsing history.
-   **AI security chat** that keeps a hash-chained receipt for every tool call, so the record of what Garrett checked cannot be quietly rewritten. You can open any receipt or export a whole investigation with its hashes.
-   **MCP access**: 20,000 requests a month to bring Garrett’s tools into the AI you already use, through `api.garrettstimpson.ca/mcp`.

**Sentinel AI** ($9.99 a month, Agent included) extends the protection to your computers. The open-source Sentinels agent runs on Windows, macOS and Linux, watches running programs and the connections they make, scores them on the computer itself and reports likely attacks to Garrett. It opens no port. You get unlimited AI case reviews and can choose AI-assisted response when you set it up.

## How Agent Garrett treats your data

A removal service holds exactly the information you are trying to protect, so this part matters as much as the features.

-   Your profile is encrypted at rest, and monitored identifiers are stored encrypted.
-   Identity documents are never stored.
-   Your card details stay with Stripe.
-   API keys are stored only as a fingerprint, never the key itself.
-   Ad measurement for Meta and Google is off unless you choose to allow it, and your broker details are never part of it.
-   You can download your records as a JSON file at any time, erase your account in one step, set automatic erasure if you stop using the service, and have finished cases deleted after 30 to 365 days.

## Questions to ask any removal service

| Question | Agent Garrett’s answer |
| --- | --- |
| Where does the work actually run? | On your own private Linux machine and Cloudflare’s edge platform |
| Does it keep working when I’m offline? | Yes, on a five-minute heartbeat with the app closed |
| Can I see every request, reply and re-check? | Yes, broker by broker, in your dashboard |
| What happens when a broker refuses? | A final notice, then a regulator complaint in California, Québec and the UK |
| What happens when a broker demands ID? | Your signed authorization goes first; you are asked only as a last resort |
| When is a listing counted as gone? | Only after a re-check of the page and a fresh search |
| Can I take my data and leave? | JSON export at any time, and one-step erasure |
| What does it cost? | $4.99 a month |

## Plans and pricing

-   **Agent, $4.99 a month.** Everything in this review: broker removals, identity and dark web monitoring, scam help, Website Watch for 3 sites, 40 AI credits, 40 hosted-compute minutes and 20,000 MCP requests a month.
-   **Chat, $2.99 a month.** Dashboard chat with on-demand OSINT and security tools, up to 20 messages a day. No monitoring or removals.
-   **Sentinel AI, $9.99 a month.** Agent, plus Sentinels on your computers with unlimited AI case reviews.
-   **Security, $13.37 a month.** For people working in security: 500 AI credits, 1,000 hosted-compute minutes, 100,000 MCP requests, 15 websites and 50 identity targets.
-   **Max, $35 a month.** All Agent features with 30 websites, 100 identity targets, 3,000 AI credits, 4,000 hosted-compute minutes and 500,000 MCP requests.

Prices are in Canadian dollars in Canada and US dollars in the United States. Pay monthly, or pay for 12 months at once. Plans renew until you cancel in Billing.

## What to know before you subscribe

-   **Brokers decide their own pace.** A sent request is not a confirmed removal. Each broker runs its own process and timeline, which is why Garrett records what each one said and only calls a listing gone after checking it again.
-   **The first pass takes time.** On Agent, initial removal work across the full registry can span several monthly cycles.
-   **Some brokers want the person.** If a broker still insists on a government ID after every other route, whether to provide it is your decision.
-   **No refunds.** You can cancel any time, and access continues through the period you paid for.

## Verdict

Most removal services sell you a promise and a percentage. Agent Garrett gives you infrastructure: a private Linux machine that works for you around the clock, a registry of more than 800 brokers worked by an engine that reads every reply and escalates refusals, and a record of every step you can open and check for yourself. Add dark web monitoring, scam investigations, website protection and DNS filtering, and you have a full personal security operation for $4.99 a month.

If you want your information off broker sites without doing the legwork, and you want to see exactly how it’s being done, this is the service to try.

*This review describes Agent Garrett as it runs on 30 November 2026. Broker coverage, sources and plan allowances change as the service grows, and observations are last-known evidence rather than a guarantee.*
