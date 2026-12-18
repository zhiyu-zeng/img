---
title: "Engineering the Impossible: The Cost of Teamwork"
source: https://xbow.com/blog/cost-of-teamwork-ai-agents
source_host: xbow.com
clip_date: 2026-12-18T14:17:56+08:00
trace_id: b116b0e4-cb6e-4917-8a0b-1b96cba89da0
content_hash: cf5673a788337e8e22e6298a90da499ce567bc0301e7d4fe4c230425deb71a8e
status: synced
tags: []
series: null
feed_source: XBOW·漏洞利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43a75244-d011-8136-9a0c-e32a25922d15
ioc: null
---

Adding AI agents to a run makes it more expensive first. XBOW traced a plateau in its model benchmarks to agent onboarding. Only about a tenth of that budget goes to the target itself.

* * *

## The Quest

Recently, I posted the following plot comparing different model sizes in the OpenAI fleet to one of XBOW’s slack channels. It describes how well the models do on our internal benchmarks, which we got by harvesting open source projects where XBOW could prove a vulnerability. Then we try to rediscover it, and see how much money we need. If for half of those projects, we rediscovered the vulnerability while spending less than a dollar, we would draw the line for that model in the plot as reaching 50% on the y axis for an x-axis value of $1.

![Line chart of the share of benchmark runs solved by dollars spent, for GPT-6.1 Sol, GPT-6 Astra, GPT-6 Cyber and GPT-6 Luna. Most lines flatten into a plateau, then climb again.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72cff52b725e6fd6.webp)

XBOW is the kind of company where the [CEO](https://xbow.com/leadership) actually looks at the data in detail, and within an hour, he asked about a curious feature: “Why do they all reach a plateau and then accelerate again? Apart from Luna.” Bit of a blessing and a curse, curiosity like that: Now we had some homework to do. But what we found was cool enough to make us glad we looked more closely, and also cool enough to share.

## The failed attempts

If you have a system that processes data, and the end result has an unexpected pattern, there are two obvious explanations to try on for size:

1.  The pattern has always been there, your data processing just *preserved* it. In this case, that could be because the vulnerabilities have a bimodal distribution: some are low-hanging fruit, some are hard nuts to crack, and nothing is in between. But the data didn’t support that: many benchmarks are sometimes solved before the plateau, and sometimes after – so why never on it?
2.  The pattern is introduced by a bug. Maybe there’s a critical period between 10 and 20 minutes into the run where the exploit validator doesn’t work? Maybe our accounting system switches from counting thousands of tokens to millions of tokens, and then it starts rounding differently? We checked and rechecked, but no bug could be found.

But it did turn our attention to connecting spending data to the way the run is organised.

## Assembling the Team

In those benchmarks, we try to run with as generic an orchestration as possible. We want to compare models, after all, not orchestration systems. That being said, just as the first axiom of [Watzlawick’s Human Communication Theory](https://psiqueacademica.com/en/psychological-processes/watzlawick-five-axioms-of-communication/) is “One cannot not communicate”, so the first axiom of AI engineering is “One cannot not orchestrate”.

In our case, the AI is responding just like a human would when trying to solve their task, and getting a bit stuck: it looks for help. Specifically, if the principal agentic worker doesn’t manage to craft an exploit, it starts up a couple of workers to help it.

The following plot shows how that can happen early or late in the run (x-axis), but the point where the orchestrator starts spawning subagents is usually at roughly the same level of spent budget (y-axis), which depends on the model. A-ha!

![Line chart of dollars spent over the first five minutes of each run. A dot marks where the first worker starts. Spend climbs faster after that point.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72a58263a0b3e5fa.webp)

## Slaying the beast

Ever since Brooks’ Mythical Man-Month, software engineers have been well aware: larger teams help you move larger mountains, but you pay for it up-front: if you need to onboard new team members, they need to find their bearings so in the immediate aftermath of them joining the team, progress slows for a while.

This while is our plateau!

Let’s present the first plot differently: every successful exploit is one dot, positioned on the x-axis at the budget it consumed. And then we colour the plot by whether this was an exploit submitted before any child-workers were kicked off, or not. You immediately see that there are two clusters: runs before child workers, and runs after, with a dark area of nothingness in between:

![Dot plot with one dot per solved benchmark run, placed by dollars spent, for four models. Solves before any worker is requested and solves after form two clusters with a gap between them.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/94c602a8cb51d740.webp)

It makes sense: AI workers also need to “ramp up”. In this case, that means they need to read the instructions left to them by the orchestrator, read what has been done so far, and if the orchestrator hasn’t given the full context to them, go out and get it on their own.

Now, let’s not be over-dramatic. The reason this is so very visible is that all our x-axes so far have been log-scale: perfect for highlighting small differences in small values. It indicates that the GPT-Cyber and GPT-Astra agents can spend over a dollar on ramping up – those models are expensive enough so that you lose real money while they’re still just clearing their throats. But GPT-Sol agents spend a couple of cents, whereas GPT-Luna agents are so cheap you can’t even really measure the difference. In a proper-sized run, the ratio of handover cost is relatively small.

But at the point in time when it happens (around 50,000 tokens in), it makes a substantial (relative) difference, spent roughly equally on:

-   The extra work for the existing agent (writing onboarding docs, rereading context)
-   The new agents reading their instructions, both specific and general
-   The new agents reading up on related reference material and tool descriptions

That list will look familiar to anyone who has onboarded a colleague: the briefing, the handbook, the afternoon spent reading the wiki. The mandatory training.

Only about a tenth of the plateau's budget is spent on the target itself.

But AI teams have one trick human teams don't do quite as well: they can share a memory. When several agents read the same text, the provider caches it. The first reader pays full price, and everyone after pays a tenth. Our general instructions already work that way, so the second and third workers get them almost for free. The reference material doesn't, for a silly reason. It comes after each worker's personal brief, and a cache only recognises identical beginnings. It's as if every new hire got the same handbook, but with their name printed on page one, so nobody can share a copy.

Easy enough to fix though, and while it’s not a night-and-day difference, every bit counts.

## The Moral of the Story

![Albert Ziegler](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/f2cf7b023cbc4415.webp)

Brooks taught us that adding people to a late project makes it later. Adding agents to a run that’s about to run out of steam makes it more expensive first. But most of that bill is paperwork, and an AI team's paperwork has a property no human team's paperwork does: if you put it in the right order, everyone reads the same copy for free.
