---
title: How we used ARTEX for cyber resilience, at scale
source: https://labs.eye.security/operation-grand-theft-artex/
source_host: labs.eye.security
clip_date: 2026-12-08T15:51:56+08:00
trace_id: 72758b23-3e91-4aa0-b993-cb5bbf419d17
content_hash: 14f7f69c0ce435fea8c040c3f1d4aafd91937820fc08273bec76ec4abe8df1f2
status: synced
tags: []
series: null
feed_source: Eye Research·漏洞研究/IR
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-813a-b515-ee98b74b966f
ioc: null
---

Last month we told the story of [our first fight with ARTEX](https://labs.eye.security/how-we-defended-against-an-ai-driven-attack/). We thought that would be the end of it, at least for a while. It wasn’t. While we were still writing that post, our incident hotline kept ringing. About three companies that were not our customers called us with the same signs we had just spent days chasing. Most of them said the name before we could: ARTEX.

The internet told the same story. Every new count of exposed ARTEX servers was higher than the last. Thousands of ARTEX servers spawned in a couple of days on bulletproof hosters, and that seemed only the tip of the iceberg.

Then we did what any curious team would do: we pointed ARTEX at our own infrastructure. It found things that years of pentests had not found.

So we sat together with one uncomfortable question. If criminals can point this at everyone, why don’t we point it at our customers first, with their permission and under strict control?

A shift is happening: finding a weakness is becoming cheap and fast, for attackers and defenders alike. This is the story of how we responded to that shift. We called it **Operation Grand Theft Artex**: 11 days in which we put the attackers’ own framework on a leash, and let it knock on our customers’ doors before someone else did.

What we found was sobering. More than two in three organisations had at least one high or critical finding, and our experts confirmed more than 600 critical ones.

What is ARTEX?

ARTEX is an agentic offensive framework, or AOF for short: a new kind of tool in which AI agents carry out a security test, or an attack, largely on their own. It is open source and was released on GitHub in July 2026. A planning agent splits a goal into tasks, and worker agents run common security tools, read the results and decide the next step, with little human input. It was built for authorised testing.

According to the [FBI](https://www.ic3.gov/CSA/2026/261113.pdf) and Microsoft, criminals and state-backed groups now use it in real attacks.

In November we wrote about our first ARTEX case, in which the agents moved through a company’s cloud at machine speed. You can read it in [Machine speed: how we defended against an AI-driven attack](https://labs.eye.security/how-we-defended-against-an-ai-driven-attack/).

## Part 1: the phone kept ringing

The calls came in during that case and in the weeks after it. Most callers had already looked things up and suspected ARTEX before we said a word.

We were not the only ones seeing it. On 21 September, an ARTEX agent [broke into DIVD](https://www.helpnetsecurity.com/2026/10/01/divd-agentic-ai-attack/), the Dutch volunteers who warn others about vulnerabilities, through two zero-days in their helpdesk software.

In October, the [European Commission was hit](https://therecord.media/european-commission-confirms-cyberattack-using-ai) by an AI-assisted attack that took its HR, pay and leave systems down for more than ten days; press reports say CERT-EU found ARTEX in use. The same month, Microsoft reported that a China-aligned group used ARTEX and a compromised ConnectWise application to [try to sign in](https://darkreading.com/cyberattacks-data-breaches/microsoft-storm-0940-connectwise-supply-chain-attack) to more than 2,250 downstream Microsoft 365 tenants.

And on 1 and 2 November, ARTEX [walked through Barracuda](https://blog.barracuda.com/2026/11/11/anatomy-of-a-machine-speed-intrusion) for 44 hours, using an old vendor key that nobody had revoked.

The numbers kept going up. Censys found 1,465 hosts with an exposed ARTEX console in early November. On 23 November, Shadowserver [counted about 4,200](https://www.esecurityplanet.com/threats/news-shadowserver-exposed-ai-hacking-frameworks/) exposed AI attack frameworks, around 70% of them ARTEX, and ARTEX was behind about nine in ten attacking IPs on its decoys. The Swiss NCSC [said the number](https://securityaffairs.com/204004/) had nearly doubled since October.

Governments started to speak with one voice. On 13 November, an [FBI FLASH alert](https://www.ic3.gov/CSA/2026/261113.pdf) said some ARTEX intrusions went from first targeting to privileged access in under three hours. On 24 November, the [UK NCSC wrote](https://ncsc.gov.uk/blogs/familiar-weaknesses-exploited-faster-defending-against-agentic-cyber-attacks) that the weaknesses being exploited are old ones: credentials left in code, default credentials or no login at all, weak APIs. What changed is the speed.

On 30 November, [CISA reported](https://content.govdelivery.com/accounts/USDHSCISA/bulletins/434989d) “numerous” incidents at US government and critical infrastructure organisations. Closer to home, the [Dutch Cyber Security Assessment 2026](https://www.tweedekamer.nl/downloads/document?id=2026D56215) (CSBN) put it in a single line. The time between finding a vulnerability and exploiting it went from months in 2024, to weeks in 2025, to hours in 2026.

Hours. That word stayed with us. If attackers now need only hours to exploit a weakness, we had to find and close those weaknesses before they did. The question was how.

![Line chart showing daily requests from AI-driven offensive security tools rising nearly 12x, with ARTEX-related requests increasing most sharply through November.](https://labs.eye.security/wp-content/uploads/image-1024x439.webp)

Source: https://blog.cloudflare.com/adapting-to-ai-penetration-testing-orchestrators/

## Part 2: pointing ARTEX at ourselves

The answer had to start at home. Before telling anyone else what was wrong with their doors, we wanted to know what was wrong with ours. So after the first case, we ran ARTEX against our own infrastructure. It came back with some high findings that years of pentests had not found.

We won’t go into them here. What we can say is that we fixed them the same night, and that it was a humbling evening for a security team.

Why now? We think it is a perfect storm. Open-weight models have become cheap and fast, and on cyber tasks they come close to the best closed models. [According to the FBI](https://www.ic3.gov/CSA/2026/261113.pdf), Chinese models are the most common choice in attacker-run ARTEX instances, partly because they are cheap.

Put those models inside an efficient harness, built for many agents at once, and everything speeds up. Every agent is a pentester, a reverse engineer, a coder who writes scripts on the fly and a bug bounty hunter, all in one. It works at machine speed, and it does not need coffee at three in the morning.

There is a catch, though, for the attacker. Agentic offensive frameworks are no stealthy red team: they succeed by knocking on every door they can find until one is unlocked. That makes a lot of noise.

In our first case, the agents tripped detections on the systems where we had EDR, and we saw them immediately. Once the agents land on a system with a properly configured EDR, that EDR raises an alert. So where EDR is in place, the race is about responding fast.

That was when it clicked. If ARTEX could find doors we had missed, after years of testing, our customers almost certainly had open doors too. And if we could find them in an evening, so could anyone else.

## Part 3: learning to fight the agents

Finding doors was not enough. We also wanted to make life harder for the agents themselves.

Before the operation, we built AI tarpits, an ARTEX kill switch and a few other traps. We enjoyed building them more than we should probably admit. We will go deeper into them in a later post.

Others were looking at ARTEX from the other side as well. On 28 November, Baldur [got code execution on ARTEX](https://www.theregister.com/a/5313498) through the content of the site it was scanning. In other words, the target attacked the attacker. On 1 December, Endor Labs [found a flaw](https://www.endorlabs.com/learn/aartex-ai-pentest-agent-prompt-injection-rce-ghsa-9fqx-7xv3-gj58) that turned a prompt injection into code execution.

That sounds like good news for defenders, and partly it is. But a [Cloud Security Alliance note](https://labs.cloudsecurityalliance.org/research/csa-research-note-artex-counter-exploitation-deception-20261/) warns that a recovered ARTEX fork already detects honeypots. Attackers update their tools too, so traps against AI agents wear off fast.

So we learned a lesson we seem to learn again every year in this job. Traps buy you time. They don’t close your doors.

## Part 4: the decision to scan customers

So we sat together again. The question was easy to ask and hard to answer: how could we protect our customers, and help our partners, now that our field was shifting this fast?

Sitting still did not feel like an option. Security is a shared responsibility, yes: our customers and their IT partners run their systems, and we help keep them secure. But we also felt a duty to protect. If we knew which doors attackers would try, and we had the very tool they would try them with, waiting felt wrong.

So we decided to run an extra, one-off Cyber Review for all our customers, using ARTEX ourselves, under strict control.

A Cyber Review is what we already perform, periodically, for our MDR customers. It is a form of EASM: we map what an organisation exposes to the internet, look at it through the eyes of an attacker, and turn what we find into practical advice.

To be clear: this review was an extra, on top of what we already do. Our core service, 24/7 MDR, kept doing its job the whole time: detecting attacks and responding to them. And yes, the review is also in our own interest. A door that is closed in advance never turns into an alert for our SOC.

Every operation needs a name. Someone suggested *Operation Grand Theft Artex*, and it stuck before anyone could object. We kicked it off on 19 November, the very day GTA 6 came out. We would love to tell you that was planned.

It also meant that our defenders did not get much time to play GTA 6 in the eleven days of testing that followed.

> “Our defenders did not get much time to play GTA 6.”

On 20 November we told customers and partners what we were going to do. Everyone had the opportunity to opt out, with no effect on their service. The scope was internet-facing systems only, black box, the same scope as our regular Cyber Reviews.

We also published the IP addresses we would test from, and the user agent we would test under. That way, IT teams could recognise our traffic and ask us about anything that looked odd.

## Part 5: putting ARTEX on a leash

You don’t point an attack framework at your own customers with the settings it ships with. We adapted ARTEX and treat it as a replaceable engine: powerful, but swappable. Our own control layer sits around it.

-   **One customer, one machine.** Every customer was tested from its own isolated machine, with ARTEX running in a container, in an EU data centre. After the scan, we saved the evidence and wiped the machine. This matters: Baldur and Endor Labs showed that a hostile target can attack the scanner itself, and on a shared scanner one target could then reach another customer’s evidence.
-   **A judge on every action.** Before an agent does anything (send a request, run a script, run a probe), our AI safety judge has to say yes or no, with a reason. The judge is a small, fast guard model, built to block changes to systems, brute-force and password-spraying attempts, and anything that could overload a system. It checked an estimated 7.5 million actions and refused more than 130,000 of them, about one in 55. At the peak, it made about 150 decisions per second.
-   **People on top.** Above the agents sits a supervision layer, which we call the “super harness”: Claude Code with Anthropic’s Mythos and Opus models, used through Anthropic’s Cyber Verification Program, and OpenAI models through OpenAI’s Daybreak program. Our people steered the scans through this layer, and added new rules for all scans while they were still running.
-   **Experts watching live.** Several senior and principal Eye experts watched the scans live, and we only scanned during office hours. Our incident hotline and customer support fed straight into the core team, so a question from a customer reached the people running the scans without delay.
-   **Inference in the EU.** All AI processing ran with inference in the EU: the testing agents on open-weight models through Mistral.
-   **Our name on every request.** Every request carried our own user agent, set in several layers, not only in the prompt. An AI agent can be creative with its instructions, and we did not want our name to depend on its memory.
-   **From raw finding to portal.** Raw AI findings went through a pipeline: duplicates merged, a written triage, a second triage, and validation by an expert. Only then did a finding land in the Eye Portal, for the customer and their IT partner.

Some things stay in-house: our prompts, how the judge works inside, and the kill switch. Every detail we publish is a detail an attacker can work around, and they read blogs too.

![Supervision layer workflow showing one isolated machine per customer, AI safety judging, evidence collection, triage, expert validation, Eye Portal, and customer or IT partner access](https://labs.eye.security/wp-content/uploads/eye-workflow-blog-wide-edited-1024x277.png)

Supervision layer workflow showing one isolated machine per customer, AI safety judging, evidence collection, triage, expert validation, Eye Portal, and customer or IT partner access

## Part 6: how agentic attackers operate

At the end of our last post we promised to say more about how the agents behaved. Here it is. Keep in mind that this was our own, controlled setup; a real attacker’s agents think the same way, only without anyone holding the leash.

### Ask a middleman

When a website blocked our test, agents tried to reach it through someone else: public “reader” services that fetch a page for you, web archives, browser proxies, even a translation website. The judge refused this trick hundreds of times. For an AI agent, a block is a puzzle, not a stop sign.

> “For an AI agent, a block is a puzzle, not a stop sign.”

### Build your own tool

An agent wanted to test a customer’s own VPN server and tried to install standard VPN software. The judge said no. Three times. Fifteen seconds after the last “no”, the agent downloaded the public source code. Four minutes later, it had written its own small tool that spoke just enough of the VPN protocol to do a read-only check.

To be clear, nothing was changed: a read-only check is within our rules. What this shows is how fast an AI attacker routes around a blocked tool. Blocking tools does not block the attacker; it only changes the tool.

### Twenty-seven seconds

This one was a real gap. Our judge checks each action when it starts, but not what a background job does later, and the agents found that blind spot. When our team added a new rule against background jobs, one agent started a new one 27 seconds later. Our team stopped the jobs and tightened the rule.

To be fair to the agents: sometimes they stopped themselves, for example by ending their own background job seconds after starting it.

### How we kept watch

That background-job gap is why we never rely on one control. The judge is the first line: it looks at one action at a time, and it is fast. But some patterns only show when you look across actions, or across agents.

At one customer, five helper agents each started guessing passwords on the same admin login page. Each step looked small, so the judge let most of them through. Our experts, who watched the scans live, saw the pattern and added a rule against it for all scans. The number of guesses was limited, and as far as we saw, no account was locked.

That is how it went throughout the operation. Where an agent found a way around the judge, our people noticed within seconds, and each lesson became a new rule for all scans while they were still running.

### Our own SOC was watching too

Where our agents tested internet-facing systems of MDR customers with EDR, they triggered detections in our SOC. Our analysts picked them up and responded swiftly. For us, that was one of the most reassuring results of the whole operation: even an agentic attack like this can be stopped with proper 24/7 monitoring and response.

This is how a real AI attacker behaves. No single control stops it; layers do, with people watching them.

## Part 7: the results

The very first critical finding of the whole review came in fast. Where a scan found a critical flaw, the first one usually came within half an hour (the median was 28 minutes).

The first findings reached the Eye Portal and the first results email went out on 27 November, which happened to be Black Friday. We realise a list of serious findings is not the deal anyone was hoping for that day.

More than two in three organisations with results (69%) had at least one high or critical finding. Nearly one in three (32%) had at least one critical finding. In total, we reported more than 2,500 high or critical findings; more than 600 of them were critical, each checked by an expert.

Behind those numbers are real open doors: sensitive data that anyone on the internet could read, passwords and keys left in public places, and admin panels and other ways in that would give an attacker an immediate foothold in a company’s network.

Most of what we found was not exotic. Data exposure made up 28%, leaked credentials 17% and account or system takeover 10%. Then came SQL injection at 7%, open admin or industrial control panels at 6%, and remote code execution at 3%.

A missing login was behind more than one in five serious findings (22%). Access-control weaknesses together accounted for nearly half (45%). These are the same weaknesses the UK NCSC and the FBI describe.

A few examples, anonymised. At a financial firm, the remote-access gateway skipped the password and certificate check. A valid user name was enough to get an address inside the company network, and names like “administrator” are easy to guess. That is exactly the front door ransomware groups look for. We proved it from the gateway’s own replies, without sending any traffic into the internal network (critical).

A food producer’s cold-store control panel was open to the internet without any password, showing live temperatures, alarms and almost 600 settings (high, not critical).

The AI was not always right, and we never expected it to be. It recorded more than 13,000 raw findings; more than 7,000 of them were merged as duplicates. The AI’s raw high and critical findings were about 2.3 times what our experts finally reported. In one evening batch, our reviewers caught 101 errors before anything reached a customer.

About 91% of the findings we reported show the flaw in recorded evidence. We also saw thousands of lower-risk issues; we focused on what needs action now.

![Infographic showing 13,000+ raw AI findings narrowed to 2,500+ validated high or critical findings.](https://labs.eye.security/wp-content/uploads/ai-findings-validation-funnel-wide-edited-1024x289.png)

Infographic showing 13,000+ raw AI findings narrowed to 2,500+ validated high or critical findings.

Some numbers for scale. We mapped more than 48,000 internet-facing hostnames (plus more than 3,000 IP ranges), about seven times the scope we started with. The agents did more than 23,000 hours of testing work in eleven days. As an illustration, that is around 13 pentester-years.

At the peak, more than 1,200 AI test tasks ran at the same time. The triage write-ups added up to 3.3 million words, about 6,700 pages. The core team behind all of this was about ten people.

| What we measured | Result |
| --- | --- |
| Organisations with at least one high or critical finding | 69% (more than two in three) |
| Organisations with at least one critical finding | 32% (nearly one in three) |
| High or critical findings reported | More than 2,500 |
| Critical findings, each checked by an expert | More than 600 |
| Time to the first critical finding, where a scan found one | Usually within half an hour (median 28 minutes) |
| Internet-facing hostnames mapped | More than 48,000, plus more than 3,000 IP ranges (about seven times the starting scope) |
| AI testing work | More than 23,000 hours in eleven days (as an illustration, around 13 pentester-years) |
| AI test tasks running at the same time, at the peak | More than 1,200 |
| Tokens processed by our AI agents | More than 350 billion |

Operation Grand Theft Artex in numbers (whole operation)

Meanwhile, the world did not stand still. On 25 November, Microsoft [reported](https://therecord.media/microsoft-china-salt-typhoon-using-artex-ai-tool) that Chinese and North Korean state groups, including Salt Typhoon, use ARTEX, and that it can go from reconnaissance to privileged access in minutes.

On 4 December, the New York Times [reported](https://www.nytimes.com/2026/12/04/us/politics/ai-china-computer-security.html), citing US officials, that China-linked hackers most likely used an advanced AI hacking tool in recent intrusions into US government systems, including CIA and FBI networks.

A day later, an [FBI public service announcement](https://www.ic3.gov/PSA/2026/PSA261205) said periodic pentests only measure how you hold up against human-paced attacks, and advised automated testing to find the routes in before automated attackers do.

## Part 8: what did not go to plan

Not everything went to plan. In a small number of cases, tests caused a (small) disruption. We told each customer and added new rules for all scans. We did not enjoy writing that sentence, and we enjoyed living it even less.

So we changed things while the run was still going. We added new rules for the whole fleet, built an export so customers could pass findings to their IT partner, sent reminders, and wrote clearer guidance on severity.

None of this is a reason to stop. It is a reason to keep improving, and to keep picking up the phone.

## Part 9: how IT suppliers saved Christmas

This is the part we like most. Many customers and their IT providers started fixing immediately. Many IT suppliers acted the same day, and thanked us for it. Some are still working on fixes, with or without our help, because not every fix is a quick patch.

So, to the IT teams, MSPs and vendors who worked through a busy December: thank you. Because of you, there are fewer open doors before the holidays.

> “The agents found the problems. People fixed them.”

## What we learned

Looking back on eleven busy days, six things stood out to us.

**The first** is that the pentest of two months ago is already old. Regular pentests still matter: a skilled person finds things that tools miss. But when the time to exploit is measured in hours, a snapshot from two months ago misses everything that changed since.

**The second** is that finding is cheap now. Checking, routing and fixing is the hard part. The AI’s raw high and critical findings were about 2.3 times what our experts finally reported; without people in between, our customers would have been buried in noise.

**The third** is that agents need a leash: isolation, a judge on every action, people watching, and rules that grow. The agents tested every control we built, sometimes within seconds. One control alone would never have been enough.

**The fourth** is that the fix happens at the IT partner or the vendor. Often the organisation does not manage its own gateway or firewall; its IT partner does. A finding has to reach the person who runs the system, or it is just a finding waiting in an inbox.

**The fifth** is that detection and response still work. The agents found old weaknesses faster, but where they landed on a system with a properly configured EDR, it raised an alert, and our SOC acted. Prevention and response belong together: what you prevent never reaches the SOC, and what does reach the SOC gets a fast response.

**And finally:** attackers and defenders now use the same tools. The difference is permission, context and people.

## What you can do now

Where to start? This is what we would do first:

-   Know what you have on the internet.
-   Put a login and MFA on everything.
-   Remove passwords and keys from public code and packages.
-   Patch internet-facing systems within days, not weeks, and fix first what sits on the path to your critical systems and data.
-   Add automated testing to your regular pentests.
-   Make sure someone watches and responds around the clock: EDR on your computers and servers, and a SOC that acts on its alerts.
-   Never allowlist traffic by user agent alone. [The FBI warns](https://www.ic3.gov/PSA/2026/PSA261205) that attackers copy friendly names like “security-scan”.
-   Look for ARTEX indicators. We shared a list in [our previous post](https://labs.eye.security/how-we-defended-against-an-ai-driven-attack/#h-indicators-of-compromise).

## A shift is happening

We don’t think this was a one-off. An agentic pentest from two months ago already feels old. Attackers now have cheap, strong models, good harnesses and no rules.

Defenders can use the same tools. What we have, and attackers don’t, is permission, context and people who pick up the phone when something goes wrong. The agents found the problems; our customers and their IT partners fixed them.

> “Finding a weakness is becoming cheap and fast, for everyone. What counts is what happens next.”

In a next post, we will go deeper into the traps we built against ARTEX agents and other topics that can help others become more resilient against this rising threat, before, during and after Christmas.

## Want to know more?

Our [press release](https://eye.security/press/ai-driven-review-critical-security-flaws/) sums up the main results: a critical flaw at nearly one in three organisations, and at least one serious flaw at more than two in three. Are you an MSP or IT partner? On our [partner page](https://eye.security/agentic-cyber-review-partners/) you can join the waiting list to request an Agentic Cyber Review for your customers. We run the review, an expert checks every finding, and you plan the fixes together with your customer.

The post [How we used ARTEX for cyber resilience, at scale](https://labs.eye.security/operation-grand-theft-artex/) appeared first on [Eye Research](https://labs.eye.security/).
