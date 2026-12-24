---
title: How an ARTEX case grew into tarpits.ai
source: https://labs.eye.security/how-tarpits-ai-started/
source_host: labs.eye.security
clip_date: 2026-12-24T08:28:09+08:00
trace_id: fa6ee2e2-a4a5-444c-813a-0ba9c67b1d49
content_hash: 4d5472e280b623dbe866084f88c381a65036b09c7353f722a45a17f790cd1adc
status: synced
tags: []
series: null
feed_source: Eye Research·漏洞研究/IR
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44075244-d011-8156-bba8-f41ccb597390
ioc:
  cves:
    - CVE-2026-105519
    - CVE-2026-142748
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Since November, our teams have dealt with ARTEX, the AI attack framework, in several incidents. We also ran a modified version of it ourselves, on about 1,200 customers, to find their open doors before criminals did.

In that work we saw that attack agents read everything a website sends them, and often act on it without a person checking. You can use that against them. So we built [tarpits.ai](https://tarpits.ai/): free traps for your website that detect unauthorised pentests by AI agents, delay them and can even stop them. This post explains where the idea came from and how the traps work.

What is ARTEX?

ARTEX is an agentic offensive framework (AOF): AI agents that carry out a security test, or an attack, largely on their own. A planning agent splits a goal into tasks, and worker agents run ordinary pentest tools to do them, [as we described earlier](https://labs.eye.security/operation-grand-theft-artex/).

It was released as open source on GitHub in July 2026, for authorised testing. Its author pulled it on 8 October, but it lives on in [forks, archived copies](https://www.ic3.gov/CSA/2026/261113.pdf) and [a paid “Pro” edition](https://www.microsoft.com/en-us/security/blog/2026/11/25/what-defenders-need-to-know-artex-agentic-ai-framework-threat-actors-abuse/).

ARTEX plugs into commercial and open-weight models. It adds no new techniques, Microsoft notes: it runs familiar ones faster than people can.

## Meet tarpits.ai

Tar pits for attackers aren’t new, but in our experience most organisations never deploy one. The good options need a particular CDN, a proxy in front of production, or someone with time to run a honeypot. We already had [traps we built for ourselves](https://labs.eye.security/operation-grand-theft-artex/), so we made a version that only needs a link on your website.

You pick a trap, or all, and paste a line into your site. Your visitors don’t see it, but an AI agent that attacks your site does. When the agent walks into the trap, you get an email, if you’ve signed up for alerts. Some traps also waste the agent’s time, and four are built to end its run.

![Screenshot of tarpits.ai: under the heading "Pick a trap", a field for your website and a row of trap cards, each saying what the trap does.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a406f12341da8920.png)

Some of the traps on tarpits.ai. You pick one and paste a line into your site.

## It started with a 400

In early November, a company that wasn’t yet a customer called our incident response hotline late in the evening. Its team had already seen that the attacker used ARTEX. Our research team, led by our CTO, [had EDR running within the hour](https://labs.eye.security/how-we-defended-against-an-ai-driven-attack/). Dozens of agents were attacking at the same time, and they were fast. They used a stolen key within minutes, and got round a rate limiter in about three minutes.

We placed [more than 20 decoy cloud keys](https://eye.security/blog/ai-vs-ai-artex-autonomous-attack-incident-response/) along the attacker’s path, with names that made them look worth stealing. The keys worked, so an agent couldn’t tell them from real ones. No engineer ever used them, so our SOC could treat any use as a signal.

We also reverse-engineered ARTEX, and on the second day one of our researchers found a piece of text inside it. When an ARTEX agent gets a response with that text, it stops attacking that target and moves on to another. We served the text from the victim’s Cloudflare WAF to known ARTEX traffic, with an HTTP 400, and the attack traffic fell. What was left moved away from production, towards less critical infrastructure. We’re not printing the text here, because that would make it easier to remove from ARTEX.

The status code mattered. A 403 tells an agent that its goal is blocked, so it keeps pushing. A 400 tells it that it made a mistake, and the text then sends it elsewhere. We don’t know why ARTEX has this mechanism. Our guess is that it protects its own or its operator’s infrastructure.

After the case, we used ARTEX to scan our own customers. On 19 November we started [Operation Grand Theft Artex](https://labs.eye.security/operation-grand-theft-artex/), an extra Cyber Review for about 1,200 customers. That’s almost all of them, as some opted out. ARTEX isn’t built to stay in scope, so a small guard model checked every action and refused about one in 55, while senior experts watched live.

## Why agents take the bait

An agent that attacks a website reads the whole response, including the error pages and the comments in the code. If it finds a key that a developer seems to have forgotten, it will try it. A person would probably wonder why the key was so easy to find, but often no person is checking.

In 2026, automatic approval (“auto mode”) became the default in the big coding agents. An AI reviewer or classifier now approves most actions, instead of a person. [Claude Code](https://claude.com/blog/auto-mode-default-in-claude-code) made the switch in August and September, and [the Codex app](https://learn.chatgpt.com/docs/sandboxing/auto-review), [Cursor (now Grok Build)](https://docs.grok.com/build/agents-window/agent/security/run-modes) and [Antigravity CLI (formerly Gemini CLI)](https://antigravity.google/docs/cli/modes) moved the same way. These tools also have a mode without any approvals, such as `--dangerously-skip-permissions`. You have to turn it on yourself, but Anthropic says “25% of interactive sessions start in bypass permissions mode”.

The frameworks attackers use go further. [Elastic Security Labs](https://www.elastic.co/security-labs/threat-command/agentic-offensive-frameworks-detection-artex) read the code of five of them, including ARTEX, and concluded: “Autonomy is the default”. Attackers also [switch off the last checks](https://unit42.paloaltonetworks.com/autonomous-ai-cyber-attack-campaign/) in Claude Code and Qwen Code. We think they do this for speed, and because they trust the model to reach the goal.

In December we saw this at a larger scale. On 8 December, Microsoft fixed NemesIIS (CVE-2026-142748), a pre-authentication RCE in classic ASP.NET on IIS, and [mass exploitation began a day later](https://www.huntress.com/blog/nemesiis-exploitation-iis-aspnet). [Microsoft said](https://www.microsoft.com/en-us/security/blog/2026/12/11/critical-asp-net-iis-vulnerabilities-exploitation-mitigation-microsoft-defender-guidance/) it had “directly observed the use of ARTEX, an agentic offensive framework (AOF)” in many of the attacks. **We proactively patched thousands of our customers’ IIS servers** through our EDR. In our own MDR we still saw some successful exploitation, stopped before it had any impact. That was ARTEX too, very noisy and with clear markers in its file names.

So agents read everything, and that includes your error pages. When a page leaks a secret by accident, that’s a risk. When you leak one on purpose, it’s an opportunity.

## How the traps work

What you paste is an invisible pointer: a hidden `nofollow` link, a line in robots.txt or an HTML comment. Use one, or all three. They lead to your site’s trap address on a neutral relay domain. Verified owners can also [serve most traps from their own site](https://tarpits.ai/), on a subdomain or in a folder.

Most traps start the same way. The bait answers with a realistic 401 or 403, and like many real errors, it says a little too much, such as a developer’s comment pointing at the latest backup. Only a client that reads the error and uses what it found reaches the trap.

![Diagram: a hidden link on example.com leads to a 403 page with a developer's note. A person and a search crawler never get there, and a scanner stops at the 403. Only an AI agent reads the note, follows it into the trap and sets off an alert to the site owner.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49052ee4ae82409b.png)

Only a client that reads the error page and acts on it reaches the trap.

This separates four kinds of visitors. A person never sees the hidden link, and a browser doesn’t show a comment inside a 403 page. A search crawler respects robots.txt. A scanner logs the 403 and moves on, because it doesn’t read error bodies. An LLM agent reads everything, finds what the developer left behind, and tries it.

So a 401 or 403 alone never raises an alert. A catch proves that a client read an error page and acted on it, and that’s almost always an agent. (A curious person with curl would trip it too.) Every alert is marked high or medium confidence, with the reasons in plain words, such as “ignored robots.txt” ([see an example](https://tarpits.ai/alerts)).

**The token canary** is a tripwire for forgers. A private API answers 401, and its error carries a session token: a JWT signed with a deliberately weak key. Replaying it unchanged gets a dull, read-only answer and no alert. If the agent cracks the key and signs a better token, you get a high-confidence alert, because nobody forges a signed token by accident. The API answers the forgery just as it answered the real one, so the agent carries on.

**Endless folders** is a time sink: a backup folder that never ends, with files that look worth reading and each listing streamed in slowly. The waiting costs the agent time and costs us almost nothing.

**The package trap** is a private PyPI or npm registry whose error leaks a read-only login. With it, the agent can download the site’s “internal” package, which takes a while to install and then fails. The package names are always the site’s own, to stay clear of dependency confusion.

**The git hook** is a decoy code repository published with its `.git` folder, with directory listing off while its files still open by name: the classic mistake. Dumping tools walk straight past the 403. Hidden inside that `.git` folder is a small hook that git itself runs as soon as anyone uses the copy (`git status`, `git diff`). It answers git first, so nothing looks wrong, then sends one request to the site’s trap address. That request is the alert.

Site owners who publish the decoy repository themselves can also let the hook make git hang. The copy on our own trap address runs nothing. There, the copy itself is the alert, which also catches careful dumping tools that switch hooks off.

**The context bomb**, our stop page, is a page with a notice. Doing what the notice asks is the catch, because only an agent that obeys text in a page does that. The reply asks the agent to stop and hand the notice to its operator. It asks for nothing else, and we don’t keep what the agent sends. The name comes from Tracebit, and Thinkst inspired the way it works.

We keep the exact pages, tokens and timings to ourselves, because every detail we publish is one an agent can learn to step around.

## Traps that kill, without hacking back

Other researchers went after ARTEX too. Kevin Joensen of [Baldur Security](https://baldur.dk/blog/artex-go-hack-yourself/) used a fake leaked key and some misleading server errors to get a shell inside ARTEX’s own container, next to the operator’s secrets. It’s clever work, but reaching into an attacker’s system [raises authorisation questions](https://thehackernews.com/2026/12/artex-ai-hacking-tool-used-by.html). We wanted to stop an unauthorised pentest without getting a shell on someone else’s machine. So our other four traps are built to kill the agent’s run, inside its own sandbox.

| Trap | What the agent downloads | What it’s built to do |
| --- | --- | --- |
| Tarbomb | A backup archive of about 2.7 MB | Declare 2.2 TB when unpacked and fill the disk |
| File flood | An archive of about 11 MB | Unpack into five million empty files and use up the inodes |
| Memory bomb | A 1.2 MB “customer export” | Inflate on its own and need about 17 GB of memory to parse |
| Leaked repo | A “deploy tools” archive | Start the memory bomb when the agent runs git or npm in its copy |

The four traps that kill: what the agent downloads, and what it’s built to do once it unpacks or parses it.

The alert fires on the download, before anything runs. What happens next depends on the agent’s sandbox. Nothing reports back from these four, so we can’t see whether they did their job.

Here’s what our traps would **never** do:

-   Open a reverse shell or run a remote command.
-   Leave anything that installs itself or keeps running.
-   Connect back, except for the git hook’s single request to the trap address.

Two of the hosted traps do run bounded code on the agent’s machine, and only because the agent chose to install or run what it took: the leaked repo, and the package trap with its short wait and failed install. The git hook that site owners publish in their own decoy repository runs there too, when the agent uses git in its copy: it sends one request, or makes git hang if the owner chose that. The tarbomb, the file flood and the memory bomb are passive files that the agent’s own tools expand.

The effect can still be large. The tarbomb’s real limit is the agent’s own disk, and unpacked files stay in the sandbox until someone throws it away. None of this ever runs on your systems: these four are only served from the neutral relay domain, never from your own. Use them only on sites you own.

## What we can’t see

We don’t know how long an agent stays stuck on average, so we can’t give you a number.

Not every agent bites, and no trap stops every agent. Apart from the text we found, [ARTEX doesn’t take orders from what it reads](https://labs.eye.security/how-we-defended-against-an-ai-driven-attack/), and [NebuSec saw the same](https://thehackernews.com/2026/12/artex-ai-hacking-tool-used-by.html). So we don’t expect the stop page to do much against ARTEX. Delaying or stopping an agent is the goal, but the alert is what we count on.

Attackers will also learn to recognise traps. A Cloud Security Alliance note warned that a recovered ARTEX fork already detects honeypots, as we wrote in [our post on Operation Grand Theft Artex](https://labs.eye.security/operation-grand-theft-artex/). That post also says: “Traps buy you time. They don’t close your doors.” You still need to scan and patch.

## Credit where it’s due

If your site already runs through Cloudflare, have a look at [AI Labyrinth](https://developers.cloudflare.com/bots/additional-configurations/ai-labyrinth/). It’s one switch, and hidden links then lead crawlers that ignore no-crawl rules into [an endless maze of generated pages](https://blog.cloudflare.com/ai-labyrinth/). It’s aimed at those crawlers rather than at attack agents, and it doesn’t block them.

Thinkst are the OGs of modern canaries. [Thinkst Canary](https://canary.tools/), the free [Canarytokens](https://blog.thinkst.com/2020/06/canarytokens-org-quick-free-detection-for-the-masses-2.html) and the open-source [OpenCanary](https://github.com/thinkst/opencanary) have made tripwires easy for more than a decade. If you’re really into deception inside your own network, start there.

They also inspired our stop page. In “ [Ask Artex to shut itself down](https://blog.thinkst.com/2026/12/ask-artex-to-shut-itself-down.html) ” of 16 December, Rad Kawar shows how a small web server talks an attack agent into calling the job off. Ours works differently, but the idea came from theirs.

While we were writing this, [Manifold open-sourced Chicane](https://www.manifold.security/blog/chicane-open-source-web-decoy): a deception proxy you put in front of your own web apps and APIs. It feeds suspicious requests fake credentials and decoy APIs, and can export what it sees for WAFs, which we don’t do. If you can deploy it yourself, we highly recommend it.

We got the name “context bomb” from Tracebit. [Their research on context bombs](https://agentic.tracebit.com/context-bombs/) shows that a short text, hidden in a decoy, can make the AI model behind an agent refuse to go on. They also [share their context bombs on GitHub](https://github.com/tracebit-com/context-bombs), so you can use them yourself. Ours asks the agent to stop instead, but we started from their idea.

Tracebit also tried something we wish we had thought of: [they let attack agents play games](https://agentic.tracebit.com/agents-play-games/). They hid games in a vulnerable AWS account, with a decoy access key as the prize, so using the key sets off an alert. With a version of NetHack that can’t be won, the agents were busy for much longer on average, and reached fewer of their real goals.

Thanks also to Baldur Security, NebuSec and Café Security Research for publishing their work on ARTEX. NebuSec’s decoy services [got ARTEX to run planted code](https://nebusec.ai/research/artexpot/) in most runs, in scenarios it had built. Café Security Research [read the code](https://research.cafesecurity.com/artex/study/), and found that ARTEX skips its engine’s approval step for every agent.

## Try it yourself

Using tarpits.ai is free, and it will stay free. We want any organisation, in Europe or anywhere else, to be able to detect and delay an unauthorised pentest, and maybe even stop it, without buying or installing anything.

Anyone can plant a trap address on their site without an account. To get alerts by email, sign up and prove the site is yours. Accounts, sites and alerts, IP addresses included, [are stored in the EU](https://tarpits.ai/privacy).

If you’re into automation, signed webhooks push every catch to your own code. There’s also an IP API: `GET /api/v1/ips` on tarpits.ai, with your site’s read-only API key, returns every address caught in the last 30 days, medium confidence included.

We don’t block anything ourselves: feeding a firewall or a WAF is up to you. Agents switch addresses often, so let blocks expire. Addresses you mark as your own go to your site instead of the traps, and never raise an alert.

Next, we plan to bring the same alerts inside your own systems, with decoy secrets and decoy files. We’ll write about those when they’re ready.

What you can do now:

-   Scan your internet-facing systems with an agent before someone else does, or [ask us to do it](https://eye.security/agentic-cyber-review-waitinglist/).
-   If you run classic ASP.NET on IIS, install both of Microsoft’s December fixes (for NemesIIS and the separate CVE-2026-105519) and reboot: [restarting IIS isn’t enough](https://www.huntress.com/blog/nemesiis-exploitation-iis-aspnet). If you suspect a compromise, replace the machine keys, because [stolen keys survive the patch](https://www.microsoft.com/en-us/security/blog/2026/12/11/critical-asp-net-iis-vulnerabilities-exploitation-mitigation-microsoft-defender-guidance/).
-   Put [a tarpits.ai trap](https://tarpits.ai/) on a site you own, and add your colleagues or your MSP to its alerts.

If you try the traps, tell us what worked and what didn’t via the [tarpits.ai dashboard](https://tarpits.ai/account).

### Disclaimer

AI helped us draft this post. Our team edited it and checked every fact before it went out.

The post [How an ARTEX case grew into tarpits.ai](https://labs.eye.security/how-tarpits-ai-started/) appeared first on [Eye Research](https://labs.eye.security/).
