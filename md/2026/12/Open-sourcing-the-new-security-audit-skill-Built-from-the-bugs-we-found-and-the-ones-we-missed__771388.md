---
title: "Open-sourcing the new security-audit skill: Built from the bugs we found and the ones we missed"
source: https://blog.cloudflare.com/new-security-audit-skill/
source_host: blog.cloudflare.com
clip_date: 2026-12-10T08:21:03+08:00
trace_id: fc9e52a7-038c-4dc5-acc3-c4e8a41f2dce
content_hash: b005cd8d0ae77ffbd8c364c7260ef32bd6a4cd91c54ee9bd62efac0ef7604d95
status: synced
tags:
  - 漏洞分析
  - 安全工具
series: null
feed_source: Cloudflare·漏洞研究
ai_summary: Cloudflare 开源新版 security-audit skill：把审计流程做成代码化 harness，可在任意前沿模型上运行，盲测 10 个真实漏洞命中 7 个，单仓库成本约 19 美元。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43275244-d011-81d1-b7eb-ce169f8645be
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Cloudflare 开源新版 security-audit skill：把审计流程做成代码化 harness，可在任意前沿模型上运行，盲测 10 个真实漏洞命中 7 个，单仓库成本约 19 美元。
> 
> - **架构转变：** 不再靠提示词让模型自行完成全流程，而是把编排写进代码：自动拆分代码单元、分配只读审查器，每个审查器做“检查现有代码”和“寻找缺失检查”两遍，并增加跨单元复查与独立复核器，证据不足时输出“unclear”。
> - **知识来源：** 映射数千条自有漏洞与事件记录；从两年公开披露、CVE、HackerOne 报告中整理出近 500 类攻击目录；仓库内置基准含 90 个开源项目、451 个案例，用于验证改动是否有效。
> - **实测表现：** 对 10 个已修复的真实漏洞盲测，一次运行命中 7 个并发现第 8 个的关键部分，漏掉 2 个（位于未读取的第三方库）；总花费 190 美元；重复运行对已知漏洞的一致率接近 90%，对比工具约 50%。
> - **落地方式：** 支持 OpenCode、Claude Code、Codex、oh-my-pi；建议每个 PR 跑 diff 审查、每日增量审计（约为全量成本的 1/5）、发版前全量审计，重要代码应多次运行。
> - **理念调整：** 应修复代码隐含的不变量，而非只堵单条路径；低危漏洞常是攻击链的“第二步”，链式利用会被合并为一条按最终影响定级的发现。

Every security team is racing to find and fix vulnerabilities before AI-assisted attackers do. In June, before most teams had a playbook for this, we open-sourced [security-audit-skill](https://github.com/cloudflare/security-audit-skill) alongside our post on [building a vulnerability research harness](https://blog.cloudflare.com/build-your-own-vulnerability-harness/). It has since become the most-starred security skill on GitHub, with over 80,000 stars, so we thought it was time to repay the love and share a new and improved version.

Today we’re releasing that new version open source, built from everything we’ve learned about finding bugs in source code. It doesn’t need access to a special cyber model: we built it to run on whatever modern frontier model you already use. It finds bugs that other open source tools miss, and tries to really come to grips with your codebase. A full audit of a typical service costs about $15 to $100 in model spend, so it’s feasible to do it even on large codebases.

In our earlier blog posts, we talked about why a skill doesn’t really cut it, so why are we releasing a skill? Well, it’s not really a skill anymore. It’s kind of a harness pretending to be a skill. It’s much more efficient than the first version, and we’ve been running it at scale on our internal services to find and fix bugs before they become problems.

*“The only caller passes trusted input.” “It’s behind the firewall.” “It needs admin first.”*

Every team has a list of bugs that are real but not worth fixing yet, and every one of them comes with a reason like these. They’re reasonable calls. We’ve made plenty of them ourselves.

## The excuses are expiring

Each of those reasons depends on something else staying true: a caller, a firewall rule, a config default, a dependency, adjacent code. That used to change slowly. It doesn’t anymore.

Agents are writing a lot of code now, and fast. An agent adding a feature reads the function in front of it. It doesn’t read the ticket that says the function was only safe because of who called it. Every new caller, config change, and dependency bump is another chance for one of those reasons to stop being true, and nobody goes back to re-read the backlog when it happens.

At the same time, models are getting good at finding and exploiting bugs. They read code faster than any of us, they don’t get bored, and nobody has told them which techniques are meant to be hard. We see AI-driven exploitation in our own bug bounty reports, and we know we’re not the only ones.

So what you want to fix is the invariant, not just the bug. Work out the rule the code is quietly relying on, like “request data never reaches the class loader” or “log messages are never treated as instructions”, and make the code enforce it, instead of blocking the one path you know about. Some of the biggest bugs of the last few years were exactly this. Spring4Shell was a 2010 fix that blocked one path and got walked around when Java added another. Log4Shell was a lookup feature that sat there as expected behaviour for eight years until someone put attacker input through it.

Enforcing the rule properly is usually a few lines where the data gets used. That’s often cheaper than the meeting about whether the bug is exploitable.

## Every “low severity” is some attacker’s step two

I lead our Red Team, and recently I’ve been leading our agentic bug hunting efforts, but on the Red Team we always try to keep in mind that we don’t really care about the severity label on a bug. If it gets us a step closer to the objective, we’ll use it. Attackers think the same way. Nobody checks the CVSS score or written criticality before using a bug. A report that says “requires prior access” really just means it’s step two.

Chaining used to take patience. You’d find a weak signal in one system, go and read another, try something, fail, and try again. Models now do a lot of that tedious work, and they’re good at it. Open source models, frontier models, and even ones from over a year ago can do this at scale, and fast. The genie is very much out of the bottle on this one, and for defenders, the only option is to be ready.

That changes what a backlog is. A long list of known low-severity bugs is really just attack surface waiting for someone to join it up. You can’t get every weakness out of a codebase. You can’t remove every possible primitive and still have code that works. Users need to log in, make requests, and use the applications that you want them to use, all of which in the wrong circumstances could be used maliciously. But if you get rid of most of them, you make an attacker’s job so much harder. Remember, a low dismissed as expected behaviour that enables a breach is really a high.

## What we built

The first version of the skill leaned on the model to run the whole audit: cover every attack class, check its own findings, and keep track of what it hadn’t looked at. Some runs did all of that and some didn’t, and from the outside you couldn’t really tell which kind you’d got. Models also make up evidence. We’ve had a model claim that it “successfully executed” an exploit when nothing had run, and a second model read that and agreed. Prompts ask, but they can’t enforce.

So we moved the harness into the skill. You still ask for it the same way, “security audit this codebase”, but most of what happens next is code. It reads the repo and tells you up front how many agents it’ll run and roughly how long it’ll take. It splits the code into small units and gives each one a read-only reviewer that only sees the bug classes that match its code. Each reviewer makes two passes: one following the code that’s there, and one looking for the checks that should be there and aren’t. Some bugs only show up between units, like a check in one file that another file skips, so a cross-unit pass later follows the leads that no single reviewer could settle.

A separate checker goes back to the source for every finding, including the ones the later passes find. It isn’t a vote. It has to establish who controls the input, what happens if the input is controlled in a certain way, and what other prerequisites have to be true. If it can’t settle it, it says “unclear” instead of guessing. The skill tries to sort what’s left into findings an attacker can use now and primitives that need another bug first. It’s AI, not magic, and as a result, on your codebases it may not always draw that line in the right place. One of the ways we mitigate this is by attempting to chain primitives. When the skill finds two weaknesses that join up, it reports the chain as one finding, rated by what the chain reaches, and points at the link that’s simplest to break.

You can give it a threat model file so it knows what you care about, and there’s a mode that reviews one change at a time in CI, with guidance on how to set it up. We run it on every merge request across our internal repositories, so most problems get caught before they’re merged rather than in the next full audit.

## Where its knowledge comes from

We built the skill’s sense of what bugs look like from three places.

The first was our own history. We went through thousands of our own vulnerability and incident records and mapped every kind of bug to the skill. Weirdly, it already knew about most of them. The problem was getting the right knowledge in front of the reviewer that was looking at the relevant code, and a lot of the work since has been about that.

The second was everyone else’s history. We built an attack catalogue from two years of public disclosures, CVEs, and HackerOne reports, sorted them into nearly 500 classes, and used them to find the gaps in the skill and fill them.

The third is a benchmark that ships in the repo: 451 cases from 90 public security advisories across 90 open source projects. It tells us when a change helps and, just as usefully, when it doesn’t. We had a file of “lenses” we were fairly attached to: a list of about ten common ways a change adds a bug, such as a check that gets removed or narrowed, a new path to an old operation, or two parts of the code reading the same input differently. Every diff reviewer got the list. On the benchmark it made no measurable difference, so it’s gone.

## How well it works

We tested it on bugs people had already found the hard way. We took 10 real bugs from 10 of our own repos, found by bug bounty hunters, pen testers, and our own security teams and since fixed. We checked out the code from before each fix and ran the skill blind. It had never been tuned on any of them. One run found seven, found the critical part of an eighth, and missed two. Both misses were in third-party library code it didn’t read. That run cost $190 across all 10 repos, about $19 a repo (this depends on how large your repos are). It’s also pretty consistent. When we ran it twice on the same code, the two runs agreed on nearly 90% of the known bugs they found. The next-most consistent of the open source tools we tested managed roughly 50%. Along the way it found similar patterns in multiple places and a variety of other bugs that we’ve since fixed. Neither our old skill nor any open source alternative found those.

It isn’t tied to one setup either. With the same one-line prompt, every completed run in each of the harnesses we support, on modern frontier models at around medium reasoning effort, found the same suite of known bugs.

## What to do with what it finds

Some of you will run this and get a long list. Nobody fixes all of it in one sprint. The report is written to help with this; it ranks findings by severity, includes each chain as a separate finding where appropriate, and then attempts to semantically rate them against “what could an attacker do right now”. Start by fixing what’s reachable now, criticals and highs first, along with anything that breaks a chain to one of them. Then tackle the weaknesses that sit next to something an attacker can already reach. Then the invariants in code that changes a lot, or that agents are writing. Then make a plan to get the rest to zero, and actually work through it.

The same AI that’s writing these bugs can do most of the legwork of fixing them. Internally we’ve built pipelines that propose a patch, test it before and after, and hand it to a human to review. Reviewing is still the slow part. But we’d much rather burn the list down on our own schedule than wait for someone else to chain it together for us.

So next time someone says “it’s behind the firewall” or “it’s locked down behind auth”, ask what happens when it isn’t.

## Try it

The new skill is in the same place, [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill), and it works in [OpenCode](https://opencode.ai/), [Claude Code](https://code.claude.com/), [Codex](https://openai.com/codex), and [oh-my-pi](https://omp.sh/). If you used the old one, ask for a “six-phase audit” and you’ll get the workflow you’re used to.

Copy `skills/security-audit` into your agent’s skills directory, then ask for what you want:

-   “security audit this codebase”
-   “security review of this branch against main”
-   “write a threat model file for this repository”

For day-to-day use, run the diff review on every pull request, an incremental audit perhaps daily (it only re-reads what changed, for about a fifth of the cost of a full one), and a full audit before a release or after a big feature. The README has a table of setups for each case.

Each run still turns up a few things the last one didn’t, so run it more than once on your most important code.

### Running it at scale

We don’t just run it on laptops. Each audit gets its own [Cloudflare Container](https://developers.cloudflare.com/containers/), with the code read-only and the network locked down. You can do the same with any harness: the skill only needs Node.js, git, and a strong model.

If you want more than a skill for your most important code, such as help getting access to the right models or a team working alongside yours, have a look at our [context-aware vulnerability discovery and remediation service](https://blog.cloudflare.com/vulnerability-discovery-remediation/), which is in early access.

Give it a try on your own code with [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill). If you find bugs in the skill itself, open an issue or a pull request on GitHub.
