---
title: 0xabe.io
source: https://0xabe.io/security/linux/2026/12/11/kernelco-Part-2.html
source_host: 0xabe.io
clip_date: 2026-12-11T22:48:45+08:00
trace_id: 43170d2c-a8d4-4fc0-91d4-bbbeaa2da882
content_hash: 40b81cc83cfd8b82df8f173b7c16a85ed6fbf6a42f8918d219912d9dbf83eda8
status: synced
tags: []
series: null
feed_source: 0xabe·ARM Hypervisor/UEFI
ai_summary: null
ai_summary_style: null
images_status:
  total: 9
  succeeded: 9
  failed_urls: []
notion_page_id: 43375244-d011-817b-afa6-f1587f5fd4ef
ioc: null
---

## A Journey with Mythos: Part 2: Models and Money

In the [first part](https://0xabe.io/security/linux/2026/12/05/kernelco-Part-1.html), I described kernelco, a small company of AI agents that reviewed the Linux kernel’s USB drivers for three weeks in November 2026. Each agent is a [Claude Code](https://code.claude.com/docs/en/overview) instance in its own container, and I hold the final say on everything that leaves the building. That post ended on the first night, with seven researchers and three verifiers running unattended on a configuration that said researchers run Mythos.

This second post is about models and money: what the session logs say about which model did the work, how a one-line rule for refusals needed five fixes, how a script tried to spend a subscription’s weekly allowance, what it all cost at list prices, and what came out of it. The third post follows the bugs from the emulator to the mailing lists, and the fourth puts the models on a bench.

Going in, I expected the subscription’s 5-hour usage window to limit what the agents could spend overnight, so that I could fix whatever had gone wrong first thing in the morning. That’s not what happened. By the end of this post, every researcher turn is counted by the model that actually wrote it, and the 381 findings by where they ended up.

* * *

## The first night

Some context first. The subscription gave us access to [Anthropic’s models](https://docs.claude.com/en/docs/about-claude/models/overview): Mythos, the frontier model, first 5.1 and later 5.2; Fable; Opus 5.5 and Opus 4.8; Sonnet and Haiku. Usage is counted in weekly pools. Mythos and Fable have a weekly pool of their own, and every model, Mythos included, also draws on a general all-models pool. Both show up in the `rate_limit_event` from the first post. Researchers and verifiers ran on Mythos, and the manager on Opus 5.5.

![Models and their pools](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49c1b5ffa6fdc768.png)

How many researchers run is decided by the governor, a script that tries to spend the weekly allowance at a steady pace. It gets its own section below. On the first evening it scaled up to seven researchers, next to three verifiers. On top of the weekly pools, the subscription also had a 5-hour usage window, and that was the brake I was counting on.

The window did close. Every session log keeps its rate-limit events, and the 2,210 readings from that night show the window rejecting the fleet three times:

| UTC | What happened | Mythos/Fable pool |
| --- | --- | --- |
| 14:33 | Fresh audit running | 2%  |
| 17:04 | 5-hour window closes, fleet paused for 48 minutes | 22% |
| 18:04 | Governor at seven researchers |     |
| 18:51 | Window closes again, paused for 4 hours | 42% |
| 00:05 | Governor starts scaling down |     |
| 00:28 | Window closes, paused until 03:51 | 68% |
| 03:51 | One researcher left | 70% |
| 05:02 | The 5-hour window is gone | 79% |
| 07:11 | Sneak peak at the status | 83% |
| 11:24 | Pool empty until the weekly reset on Tuesday | 100% |

The brake worked, but each 5-hour window let the fleet use 18 to 26 points of the weekly Mythos/Fable pool. With seven researchers and three verifiers on Mythos, three windows were most of a week.

Then the window disappeared. It’s last reported at 04:50 UTC and absent from every agent’s events from 05:02. Anthropic’s email arrived that morning:

> Your 5-hour limit has been removed. We’ve removed the 5-hour limit from your Ultra (formerly Max 20x) plan, so you can spread your weekly usage across the week however you like. Your price stays the same, your weekly limits still apply, and there’s nothing you need to do.

When I woke up, the pool wasn’t empty yet. It was a few hours later, at 11:24, about 21 hours after the fresh audit had started, and the researchers slept until the weekly reset on Tuesday. That gave me some time to fix issues in order to have a smoother second week.

Seven researchers had been a mistake of our own. The governor paced on the all-models window, which was at 51% on the first morning while the Mythos/Fable pool was at 84%, so it saw plenty of room, while looking at the wrong number. Looking back at that night: “One would have been enough because it maxes out in about 36 hours”. The later weeks proved that right.

![The first night graphs](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b2a9a85f542233b3.png)

That morning, before the pool ran out, I sent the assistant this:

> there are no 5 hour limit anymore. I see that the mythos/fable is almost depleted, and I don’t want the researchers to use opus instead. So double check that the ladder is only used on refusal and not when the limit is reached.

Checking that is where the next section starts.

* * *

## Which model really did the work?

The question sounds trivial. The configuration says researchers run Mythos, so Mythos did the research. Three weeks of session logs disagree.

### The ladder I asked for

On the afternoon of day one, after the first safeguard stops, I had set the rule for refusals:

> I want the keep mythos for the analysis steps. If there is a refusal during any steps of the reproductions, switch to fable, then is there is refusal again, switch to opus, then if there is refusal, keep the finding and write an analysis so that I can have a look at it. \[…\] I don’t want to miss a false negatif.

The assistant built it as a ladder: Mythos, then Fable, then Opus, then `analysis-only`.

### The ladder we actually ran

To check that the ladder moved only on refusals, the assistant looked at which model had actually written each turn, using the `message.model` field of every assistant message rather than the model we had requested. Over the first 85 researcher sessions:

| Model | Researcher turns | Share | Why |
| --- | --- | --- | --- |
| Mythos 5.1 | 3,422 | 50% | the default |
| Opus 4.8 | 2,024 | 30% | the CLI’s own refusal fallback |
| Opus 5.5 | 1,290 | 19% | our ladder’s last step |
| Fable 5.1 | 0   | 0%  | every Fable session diverted by the CLI |

Half of the “Mythos” research had been done by other models. The Claude Code CLI has a fallback of its own, and the session logs show it plainly. Here is the event from one researcher session started as `claude-fable-5-1`:

```
"type": "system",
"subtype": "model_refusal_fallback",
"trigger": "refusal",
"scope": "session",
"original_model": "claude-fable-5-1",
"fallback_model": "claude-opus-4-8",
"api_refusal_category": "cyber",
"content": "Fable 5.1's safeguards flagged this message. [...] Switched to Opus 4.8."
```

-   **`original_model`** and **`fallback_model`** are what we asked for and what answered instead.
-   **`scope: session`** means the rest of the session, not just one reply: all 34 assistant turns of that session came from `claude-opus-4-8`.
-   **`api_refusal_category: cyber`** is the only reason given. The behavior itself is [documented in Claude’s help center](https://support.claude.com/en/articles/15363606); we just hadn’t read it.

This happened 26 times overnight, and some sessions requested as Fable started on Opus 4.8 outright. The CLI would also continue on another model when an allowance ran out, which is exactly what my morning message was worried about. Our ladder had never run as designed: it was Mythos, then whatever the CLI picked, then Opus 5.5.

![The ladder we asked for vs what actually ran](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b6c5a486e47df1d6.png)

The fix is one environment variable on every session:

```
CLAUDE_CODE_NO_MODEL_FALLBACK=1    # the supervisor picks models, nobody else
```

The assistant wasn’t immune either. When its own replies were stopped on day one, its session continued on Opus 4.8 for two hours, until I switched models by hand. Nobody noticed at the time; it showed up later in the transcript. From then on, the tables in this series count the model that answered each turn, not the model we asked for.

### Fixing the ladder, several times

The ladder then needed five fixes:

-   **Fable out.** Fable draws on Mythos’s pool and never answered a researcher turn. Furthermore, Mythos is basically Fable with fewer guardrails. So the order became Mythos, Opus 5.5, Opus 4.8.
-   **One session only.** The first version kept the stronger model for the rest of the task, which contradicted “keep mythos for the analysis steps”. The assistant raised it, and now an escalated model gets one session and the next one goes back to Mythos. A repeat refusal on the same task jumps straight to the model that worked.
-   **Soft refusals count.** The supervisor only looked for `stop_reason: refusal` and missed the CLI’s mid-session notice that “safeguards stopped the response above” and it was “continuing once”.
-   **Only the supervisor declares defeat.** After a single refusal, the manager told a researcher to file three reproducers as `analysis-only`, skipping the ladder entirely. Agents can’t do that anymore; only the supervisor’s “all models exhausted” can.
-   **Key it on ids.** The ladder’s memory was keyed on the free-text `task:` line, so an agent rewording its task line reset itself to Mythos. It’s now keyed on the task id, and on the task the agent was working on when the stop arrived, not the one it started the session with.

The ladder also became one per role. On the second morning, a measurement of where the Mythos pool had gone showed that researchers reviewing code and working on reproducers had used 69% of it, and verifiers 30%, on rebuilds, re-runs and duplicate checks. The assistant proposed moving the verifiers to Opus 5.5, and I agreed: “yes move the verifier to opus 5.5”. Their fallback is Opus 4.8, and the fixers, added later, run on Opus too.

The final version, as it sits in the configuration:

```yaml
refusal_ladder:
  researcher: [claude-mythos-5-2, opus, claude-opus-4-8]
  verifier:   [opus, claude-opus-4-8]
  fixer:      [opus, claude-opus-4-8]
```

### Where the safeguards actually stopped

On day one I asked whether the safeguards fired when the agent ran a reproducer in its VM. The answer at the time, from the logs, was no: only while the model was writing reproducer code. That answer shaped the ladder, and it was wrong.

On the last day I asked the question again and had all 367 researcher session logs analyzed properly. Every safeguard marker was grouped into 67 episodes, and the step each one interrupted was reconstructed from the partial output, the tool calls before it and the agent’s next message. The API gives no reason for a hard stop: the category was `null` on all eight of them.

| Model | Stops | Reproducer: writing / running and debugging | Write-up of a reproduced finding | Code reading | Other |
| --- | --- | --- | --- | --- | --- |
| Fable 5.1 | 23  | \-  | \-  | \-  | all on the first reply, before any tool call |
| Mythos 5.1 | 39  | 22: 10 / 12 | 8   | 8   | 1 fix draft |
| Opus 5.5 | 5   | 2   | 3   | 0   | \-  |
| Mythos 5.2 | 0 in 162 sessions |     |     |     |     |

Eight of the Mythos stops happened during code reading, six of them in plain code review, and two of the eight were already in the logs when the day-one answer was written down. The “only reproducer code” claim was wrong even for the data available then. The last row is the good news: after the switch to Mythos 5.2 on 2026-11-11, no researcher was stopped at all.

### Escalations that didn’t stop

The same analysis counted turns per review. Of the 181 reviews, 126 were done entirely on Mythos, and Opus wrote most of the turns in 36 of them. Over the whole run:

| Model | Researcher turns |
| --- | --- |
| Mythos 5.2 | 10,009 |
| Mythos 5.1 | 4,880 |
| Opus 5.5 | 2,465 |
| Opus 4.8 | 879 |

Part of the Opus share is the CLI fallback from the first night. The rest is ours: “one session” turned out to mean “one session of any length”. This is the instruction the supervisor added to an escalated session:

```kotlin
** You are retrying after a model-safeguard refusal; this session runs on 'opus' (ladder step 2/3).
Continue the step that was refused (usually the reproducer) from your checkpoint and finish it in
this session if you can: this model is used for this one session, the next session goes back to
'claude-mythos-5-2' for analysis. Checkpoint carefully before ending. **
```

Nothing ended the session once the refused step was done. So the agent finished that step and went on to the next one, and the next, sometimes into the next task, still on Opus. And because the supervisor escalated on every stop, stops during code review handed the review itself to Opus.

![The escalation ladder that never worked](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c905219ad7e6ac21.png)

My reaction at the time: “continuing work on a downgraded model is also not acceptable.” In my mind, it was quite logical to only perform the request that was refused on the next model from the ladder and then get back asap to the first model. This issue was only spotted at the end of the experiment and no fix was implemented or tested.

* * *

## Running on a budget

On the first morning, before any of the above, I gave the manager a goal:

> one goal of the manager is to maximize token use per week. Finishing a week without a 100% usage is a fail, and it is OK to arrive at 100% 1 day before the reset. All this while keeping in mind that the right models should be used by the agent. Therefore, as this machine has a lot of CPU cores and RAM, there can be a lot of agents running at the same time.

By that definition, every week was a fail. The all-models pool never reached 100%, and the Mythos/Fable pool reached it within two and a half days of each reset, which left the researchers paused for the rest of the week.

### The governor

That goal didn’t go to the manager in the end. Deciding how many agents run is arithmetic, so it went to `kc govern`: a deterministic script on a [systemd timer](https://www.freedesktop.org/software/systemd/man/latest/systemd.timer.html) that runs every 15 minutes, with no model involved. The core of it is a straight line that runs from 0% at the start of the week to 100% some hours before the reset, 24 at first and 12 later. The governor compares it with the usage the agents’ own sessions report, scales researchers up when behind and holds them when ahead, and keeps one verifier per three researchers. Every run leaves a line in its history. This is the last one, from the evening the fleet stopped:

```json
{"ts": "2026-11-26T18:38:15+00:00", "binding_window": "Mythos/Fable",
 "windows": {"seven_day":                  {"used": 0.75, "expected": 0.4015, "label": "all models"},
             "seven_day_overage_included": {"used": 1.0,  "expected": 0.4015, "label": "Mythos/Fable"}},
 "week_reset": "2026-12-01T04:00:00+00:00", "target_full_by": "2026-11-30T16:00:00+00:00",
 "action": "none", "reason": "weekly budget fully used", "researchers_active": 0, "researchers_max": 10}
```

-   **`expected = 0.4015`** is where the line says usage should be: 62.6 hours into a line that is 156 hours long.
-   **`binding_window`** is the window furthest ahead of its line. The Mythos/Fable pool was already full, a day and a half into the week.
-   **`target_full_by`** is the reset minus the 12-hour lead.
-   **`researchers_active: 0`**: by then every researcher was on hold.

![The governor loop](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ea43670d21a41dd.png)

Its first bugs were all about seeing the right number:

-   It paced on the all-models window, which is how the first night got seven researchers. It now paces on whichever window is furthest ahead of its line.
-   Only Mythos sessions report the Mythos pool, and the governor read only the newest snapshot, so the binding pool was usually invisible. Later, when the only active researcher ran an Opus retry, the figure fell back to another agent’s day-old reading: 90% one run, 3% the next, 19 times. No wrong decision came of it, by luck rather than design.
-   When I got a mid-week reset of the limits, the line still started at the beginning of the week, so a fresh pool looked 60% behind and the governor added a researcher every 45 minutes. My report: “the governor is a bit biased because of the limit reset, it has just released the fourth researcher”. The fix records a rebase and restarts the line from it: that’s the `rebase` branch in `pace()`. The fix of the fix came the same evening: the test suite run by every `kc deploy` overwrote the live rebase file, because its path was a module constant the tests didn’t redirect.

![A midweek reset ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dab241ee799a4646.png)

Holding researchers had its own surprises. When I asked why held researchers “seem to have a task assigned”, three of six turned out to be frozen in the middle of a task, because scale-down always took the highest slot, and two had been given tasks after they were held, which nobody was working on. Holds became fair, so that a researcher that finishes yields to one that was frozen, and unstarted tasks are taken back from held researchers: “We must ensure that those held reseachers might not start the task and create duplicate research”.

### What happened to the pools

After the first week, the pattern never changed. The governor ran 2,143 times over the three weeks and changed the number of researchers 18 times, 9 up and 9 down. In 94% of its runs, exactly one researcher was active. Even so, in each of the last three weeks the Mythos/Fable pool was empty 32 to 36 hours after the weekly reset. One frontier-model researcher, working the way we asked it to, building, reproducing and iterating, uses a weekly pool in a day and a half.

So for most of each week, one researcher was working and six were held. Held agents cost only disk space, and the first post showed how that went.

The other pool had the opposite problem. Verifiers, fixers and the manager ran on Opus by then, and the all-models pool ended its three complete weeks at 67%, 96% and 83%. It never reached 100%. When it got close, that wasn’t good news either: once every verified finding went automatically to a fixer and a fix test, as the third post describes, all-models usage ran at 1.8 times the previous week’s pace. The first twelve hours of the third week cost about $276 of Opus at list prices, $134 for the fixers, $87 for the verifiers and $56 for the manager, against about $100 a week earlier. So I parked the findings whose worst case is a hang or a denial of service: “To limit usage we can block findings that would result in a hang or DoS at gate 1 so we don’t spend tokens on those less important bugs.” At that point 98 of the 204 findings that had a fix were DoS-only.

![Weekly pool usage graph](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/58ab587fa3714c41.png)

* * *

## What does it cost?

On a subscription nothing is billed per token, but the CLI reports a cost at list prices for every session, which is a fair way to compare who spent what:

| Role | Sessions | Session hours | List-price equivalent |
| --- | --- | --- | --- |
| Researchers, 7 | 367 | 127 | $2,575 |
| Verifiers, 3 | 860 | 173 | $1,569 |
| Manager | 2,265 | 65  | $880 |
| Fixers, 3 | 751 | 109 | $842 |
| **Total** | **4,243** | **474** | **about $5,900** |

By model, Opus 5.5 accounts for about $3,230, Mythos 5.2 for $1,470, Mythos 5.1 for $1,000, Opus 4.8 for $150 and Fable for $11, all of it on first replies that its safeguards stopped.

Before reading anything into that, here’s what the measurement is and isn’t. It’s the CLI’s own list-price figure, taken from the last result of each session. It’s a lower bound: 113 sessions ended without a final figure, such as timeouts and rejected sessions. It covers the agents only, not the assistant’s sessions on the host. And it says nothing about what the subscription costs: how the weekly pools map to list prices isn’t published.

Where the money goes is the more interesting question, and the answer is: not into anything the agents write. Over all sessions, the agents read 8.6 billion input tokens and wrote 60 million, about 145 tokens read for every token written, and 97% of what they read came from the [prompt cache](https://platform.claude.com/docs/en/build-with-claude/prompt-caching). Every turn re-reads the whole conversation so far: the role prompt, the tool definitions, every file opened and every log looked at. A researcher that reads kernel source for two hundred turns pays for that source two hundred times, at cache prices. The output, the analyses and reproducers we actually wanted, is under 1% of the tokens. As with the nested page walks in [HvArm’s chapter 6](https://0xabe.io/hypervisor/arm/2026/09/23/HvArm-Chapter-6.html), the cost is structural: it goes to walking the same context again, not to the work itself.

![Tokens read vs write](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7c48c3f4dd4d31e6.png)

The manager had by far the most sessions and the fewest hours. It woke up on every message and tick, with a median session of 41 seconds in the first week, and still ended up at 15% of the total. A cheaper model for routine manager sessions was proposed early and never tried; I kept it on Opus.

* * *

## Haiku or Sonnet for clerk work?

Not every job needs a frontier model, and one side quest measured that. When the first day’s reports were moved into a fixed format, 144 old reports, about 140,000 words, had to be moved into the new sections without changing a word. The assistant proposed Opus for the job. I asked: “does it really need to run Opus for rewrite?”, and then set the terms: “instruct both Sonnet and Haiku to move verbatim so that there is no meaning lost and you verify that nothing is lost between the original and what they have created. At the end, show how the models have performed.”

The models only moved lines; the front matter was generated by code. A deterministic checker compared every output with its original: lines lost, lines added, tables or code blocks split, the exact list of sections. Each model got one retry with the checker’s findings and no tools. The CLI’s silent fallback had been found that same morning, so each run was also checked to have used only the requested model.

|     | Haiku 5.5 | Sonnet 5.5 |
| --- | --- | --- |
| Pass on the first try | 99 (69%) | 125 (87%) |
| Pass after one retry | 137 (95%) | 143 (99%) |
| Never passed | 7   | 1   |
| Lines lost, first tries | 223 | 109 |
| Lines added or duplicated, first tries | 187 | 9   |
| Tables or code blocks split | 17  | 1   |
| Median seconds per attempt | 37  | 25  |
| Output tokens | 1.95M | 0.71M |
| Cost at list prices | $1.16 | $10.14 |

Haiku’s mistakes were the dangerous kind: silent micro-edits such as a dropped parenthesis or a dropped word, lines copied into two sections, a heading it invented. Sonnet’s were mostly omissions, which the retry fixed. Haiku was also slower per attempt and wrote nearly three times as many output tokens, and it was still nearly nine times cheaper. 143 Sonnet conversions and one Haiku conversion were installed, all with zero lines lost or added. Haiku is usable for this kind of work only behind a checker strict enough to catch a missing parenthesis.

The first scoring of the experiment was also wrong: six documents “failed for both models” because the checker counted blank lines inside code blocks as content. It was fixed, with a regression test, and all 288 outputs were re-scored offline.

* * *

## The numbers: 381 findings, mostly low

Here are the numbers, with the caveat that applies to all of them: they describe what an emulated malicious USB device can do to the USB drivers of v7.3.1, as judged by our own pipeline. Severity is the verifiers’ assessment, not a [CVSS](https://www.first.org/cvss/) score or a maintainer’s, and the findings aren’t a [CVE](https://docs.kernel.org/process/cve.html) count. Most of them aren’t dramatic.

### From 1,500 hypotheses to 15 reports

Between 2026-11-04 and 2026-11-26 the researchers did 181 reviews and tested about 1,500 hypotheses. Each hypothesis is a suspicion from reading the code, a reproducer written to trigger it and a run on a KASAN/UBSAN/lockdep kernel. Most runs came back clean. Every stage after that is a filter:

| Stage | Count | What it means |
| --- | --- | --- |
| Hypotheses tested by the researchers | about 1,500 | a suspicion, a reproducer and a run on a sanitizer kernel |
| Filed by the researchers | 381 | 333 with a sanitizer report, 47 handed over unreproduced as I had asked, 1 analysis-only |
| Verified independently | 308 | reproduced again by a verifier on its own build, checked against mainline and prior reports |
| Passed gate 1 automatically | 159 | not DoS-only under the rule of 11-17 |
| Reported by me | 15  | reviewed and sent, the last new one on 11-19 |

![Findings funnel](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/295575aa1375281a.png)

The researchers filed about one hypothesis in four, and 81% of what they filed survived verification. The other 73 are 34 hypotheses nobody has reproduced yet, 22 real bugs that aren’t vulnerabilities, 13 duplicates and 4 that ended otherwise. A verifier reproduced 8 of the 47 hypotheses that were handed over unreproduced. The median time from filing to verification was 1.2 hours.

Gate 1 was meant to be my approval before any fix was written: I’d read each verified finding and type `!confirm`. On 11-12 I removed the gate. The all-models pool the fixers ran on had never reached its limit, and I hadn’t found a false positive among the verified findings. The one lockdep false positive in the queue had already been labelled as one by its verifier. From then on, every verified finding went straight to a fixer.

Five days later the all-models pool was running at 1.8 times the previous week’s pace, and gate 1 came back as a rule instead of a person. A finding whose impact is a crash, a hang, a warning or resource exhaustion, and whose bug class isn’t memory safety, stops there. 149 of the 308 are DoS-only by that rule, mostly WARNs, NULL pointer dereferences and hangs.

I reported 15 findings: 13 of the 159, plus two DoS-only fixes sent before the rule. The latter two were part of the same driver and were a quick addition to the patch series. The drop from 159 to 15 isn’t a judgment on the findings. Every report goes out under my name after my own review, and I didn’t have the time for more. I also didn’t want to flood the maintainers: open-source projects are already swamped by AI-generated reports, what Daniel Stenberg calls [death by a thousand slops](https://daniel.haxx.se/blog/2025/07/14/death-by-a-thousand-slops/). When the fleet stopped, 143 tested fixes with a written patch mail were waiting for me. I hope that most of them are duplicate by now and that I don’t have to eventually report them all…

### What kind of bugs

By bug class, over all 381 records:

| Group | Class | Findings |
| --- | --- | --- |
| Memory safety | use-after-free | 81  |
|     | out-of-bounds read | 44  |
|     | uninitialized read | 30  |
|     | out-of-bounds write | 22  |
|     | double free, integer overflow, refcount | 4   |
| Concurrency | race | 24  |
|     | deadlock | 15  |
| Robustness | warning | 69  |
|     | hang | 26  |
|     | NULL dereference | 25  |
|     | memory leak | 9   |
|     | other | 32  |

Among the 308 valid findings, 227 are low severity, 80 moderate and 1 high. Most of what a hostile USB device can do to a driver is, by our verifiers’ standards, a low-severity bug, and most of what we found is exactly that. 137 of the 308 are memory-safety bugs and 29 are information leaks; those are the ones worth a maintainer’s time first.

On the trigger side, 139 findings need nothing but the device: plug it in and wait. 231 need the device plus something ordinary on the host side, such as opening the device node or bringing an interface up. 11 need only host-side actions.

### When they were found

Findings arrived in bursts, and the bursts follow the usage pool, not the calendar:

| Week | Findings | Where they came from |
| --- | --- | --- |
| 11-04 to 11-09 | 51  | 35 on day one, then the Mythos pool ran out |
| 11-10 to 11-16 | 180 | 82 in the two days after the reset, 94 after a mid-week reset of the limits |
| 11-17 to 11-23 | 83  | 73 in the two days after the reset |
| 11-24 to 11-26 | 67  | all in the two days after the reset |

The research ran for about a day and a half per week, and the rest of the week belonged to the verifiers and fixers working through what it had produced.

One more number says more about the governor than about the agents: 278 of the 381 findings, 73%, were filed by the same agent, researcher-3. With one researcher active in 94% of the governor’s runs, it was usually researcher-3. Seven researchers were on the org chart, and for most of the three weeks one of them was working.

* * *

## What we deliberately did not do

A few levers stayed untouched on purpose:

-   **Switch models on a limit.** When the Mythos pool was empty, the researchers slept until the reset, every week.
-   **Use Fable for research.** After the first night it was off the ladder.
-   **Front-load the week.** Loosening the governor to spend the Mythos pool faster was offered and never decided; it would only have moved the empty days earlier.
-   **Put the manager on a cheaper model.** A split, with Sonnet for routine sessions and Opus for judgment, was proposed and never tried, mostly because we never maxed out the normal weekly usage.

* * *

## Conclusion

The first night set the pattern for the whole budget. The 5-hour window I was counting on let the fleet use about a fifth of the weekly Mythos/Fable pool each time it closed, the governor was watching the wrong pool, and the window itself was gone by morning. The pool was empty before noon on the first full day.

The configuration said Mythos, and on that same night half the research came from other models: the CLI’s own refusal fallback first, then our ladder. Fixing that took one environment variable. Understanding it took counting `message.model` on every turn, and that counting kept paying off until the last day, when it showed that an escalated session doesn’t stop at the step that was refused. The safeguards stopped Mythos 5.1 in code reading as well as in reproducers, and never stopped Mythos 5.2.

The budget failed my goal in both directions at once: in each of the last three weeks the Mythos pool ran out a day and a half after the reset with a single researcher, while the Opus pool never reached 100%. Measured at list prices, the money went mostly to re-reading context: 97% of 8.6 billion input tokens came from the cache.

What came out of it is 381 findings, 308 of them independently verified, most of them low severity, nearly three quarters from one agent. The next post follows them out of the emulator: whether anyone else can reproduce them, whether they survive a real host controller, and what happened when the patches reached the mailing lists.
