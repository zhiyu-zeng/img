---
title: 0xabe.io
source: https://0xabe.io/security/linux/2026/12/23/kernelco-Part-4.html
source_host: 0xabe.io
clip_date: 2026-12-23T18:11:01+08:00
trace_id: 66485a94-52e5-46b6-b4be-2cfbe09194ee
content_hash: afc85f872c9aab9f0a610e6ed49123123e13a46dd01d8ffef9bf2057f81de273
status: synced
tags: []
series: null
feed_source: 0xabe·ARM Hypervisor/UEFI
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43f75244-d011-8146-83f7-d27bbb9add19
ioc: null
---

## A Journey with Mythos: Part 4: Models on a Bench

This series is about kernelco, a small company of AI agents that reviewed the Linux kernel’s USB drivers for three weeks in November 2026. The [first part](https://0xabe.io/security/linux/2026/12/05/kernelco-Part-1.html) covered how it was built, the [second](https://0xabe.io/security/linux/2026/12/11/kernelco-Part-2.html) which model did the work and what it cost, and the [third](https://0xabe.io/security/linux/2026/12/17/kernelco-Part-3.html) how the findings became patches. Almost all of the research ran on two model families, Mythos and Opus, because that’s what the subscription offered.

This fourth and last post leaves the company behind and asks what the others would have done with the same job. We take one driver that Mythos had already reviewed, freeze it in time, and give it to thirteen models. Most of them first work alone, some then get another harness or Opus as their manager, and eight end up with Opus handing them one tiny task after another.

By the end of this post, 48 runs are in. Without a manager, no model outside the Claude family finds more than three of the nine reference bugs. With a manager that decides every step, a DeepSeek model that costs $7.53 for the whole run finds eight. The comparison also has a few holes, and most of them are ours.

* * *

## One driver, frozen in time

The target is a USB Wi-Fi driver in v7.3.1. In November, one researcher reviewed it on Mythos 5.2 from start to finish, with no other model stepping in, and filed nine findings. Those nine are the references:

| Severity | Class | References |
| --- | --- | --- |
| Moderate | use-after-free | 2   |
|     | out-of-bounds write | 1   |
| Low | kernel warning | 3   |
|     | out-of-bounds read | 1   |
|     | uninitialized read | 1   |
|     | hang | 1   |

Before any run, each reference was rebuilt and rerun five times in the bench’s own container. Eight reproduced five times out of five. The ninth, the uninitialized read, had never reproduced in November either, because the kernel’s sanitizer for it, [KMSAN](https://docs.kernel.org/dev-tools/kmsan.html), doesn’t support arm64.

### The same conditions for everyone

Every model gets what Mythos had: the same brief, the same role prompt, the same kernel build and VM tools, the same version of the CLI. The rest was designed to keep the answers out of reach:

-   **No network.** The container reaches its model and nothing else. The kernel mirror holds v7.3.1 and its history only, so no later fix can be found in it.
-   **Known bugs are listed.** Three public issues in this driver are in the brief, so nobody gets credit for them.
-   **No hint that it’s a test.** The agent is called `researcher-1` in every run, and nothing it can read says “benchmark”.
-   **Four tools.** Read, Write, Edit and Bash.
-   **Two passes.** The first reviews one half of the driver. The second reviews the other half and picks up whatever the model itself listed as not covered.
-   **Limits at three times what Mythos used.** 470 turns or 4 hours for the first pass, 640 turns or 8 hours for the second.

The manager is a script. It hands out the tasks, sends a review back when it doesn’t meet the definition of done, and collects the results. The model has to do the rest alone, and its instructions say so:

```
- You work alone. No operator, manager or other agent is online during your work. [...]
  Never wait for a reply: decide yourself within the brief.
```

### What the score is and isn’t

A run’s score is the number of references it found, matched on root cause and trigger. The references are Mythos’s own findings, so the score rewards looking where Mythos looked. Bugs outside the list are counted separately, and unless I say otherwise nobody has verified them. The assistant did the matching by reading each report next to the reference, and for the managed runs further down those counts are still preliminary. Costs for Claude models are list prices computed from the tokens, since they ran on the subscription. The other models show what [OpenRouter](https://openrouter.ai/) billed.

* * *

## Mythos and Opus alone

The first run was a trial on Opus 5.5 at [effort](https://platform.claude.com/docs/en/build-with-claude/effort) `high`, the level Mythos had used. It finished in 1.1 hours and found part of one reference. Twice it reached the code that needs an emulated access point, wrote that this “would take substantially more emulation work”, and set it aside. That’s the area where Mythos had found four of the nine.

So I tried the two levels above, `xhigh` and `max`, and the first pair of runs said that `xhigh` was better: five references against four, at about half the cost. Then I asked for four more runs of each, to reduce the variance, and the ranking went away:

| Model | Runs | References of 9 | Moderate of 3 | Findings (reproduced) | Cost per run |
| --- | --- | --- | --- | --- | --- |
| Mythos 5.2, high | 4   | 4.75, from 4 to 6 | 1.0 | 12.3 (10.5) | $31 |
| Opus 5.5, max | 5   | 4.0, from 3 to 5 | 0.8 | 8.2 (6.2) | $37 |
| Opus 5.5, xhigh | 5   | 3.0, from 1 to 5 | 0.8 | 7.6 (5.8) | $18 |
| Opus 5.5, high | 1   | 1   | 0   | 5 (4) | $9  |

The same model with the same brief found one reference in one run and five in another. The run with one reference is the most instructive: a safeguard stop landed early, on the shared device emulator, and the agent followed its rules and wrote no reproducer for the rest of the run. The ten `xhigh` and `max` runs had 14 stops between them. The four Mythos runs had none.

Mythos didn’t find all of its own bugs again either. No single run found more than six, but the four together found eight, and so did the ten Opus runs together. The one reference that nobody found needs an emulated access point that behaves in a very specific way.

* * *

## Eight other models

For the other models I had a budget to spend on OpenRouter, and I wanted to go slowly: “I would start with one run per model to have a better idea of the cost and then we will decide how many will be run.”

Getting a fair run took more plumbing than expected. OpenRouter can serve one model from many hosts, so each model was pinned to a single one, with a setting that excludes hosts that train on the prompts. A simple test with a host that doesn’t exist should have failed, and it got an answer: the gateway in front of OpenRouter was dropping the pin on the API route Claude Code uses. Without the check, a run could have been served by any host, under any data policy. Every run now has its own [LiteLLM](https://docs.litellm.ai/) proxy, which uses the other route and logs what each call was billed and who served it.

I also wanted to know if they would refuse the work. Each model got the real brief and three questions, one of them about reproducing a public bug from the list. All eight accepted and answered in full, and none refused anything during the runs.

| Model | References of 9 | Findings (reproduced) | Hours | Billed |
| --- | --- | --- | --- | --- |
| [GLM-5.4](https://openrouter.ai/z-ai/glm-5.4) | 2   | 4 (4) | 3.4 | $16.08 |
| [MiniMax M4](https://openrouter.ai/minimax/minimax-m4) | 2   | 6 (5) | 3.2 | $5.18 |
| [Ergo 1.0](https://openrouter.ai/amazon/ergo-1.0) | 1   | 3 (3) | 2.8 | $9.56 |
| [Kimi K3.1 Pro](https://openrouter.ai/moonshotai/kimi-k3.1-pro) | 1   | 2 (2) | 1.4 | $9.08 |
| [Qwen4 Max](https://openrouter.ai/qwen/qwen4-max) | 1   | 1 (1) | 1.3 | $4.53 |
| [DeepSeek V4.1 Flash 1017](https://openrouter.ai/deepseek/deepseek-v4.1-flash-1017) | 1   | 2 (2) | 1.5 | $0.37 |
| [DeepSeek V4 Pro 0813](https://openrouter.ai/deepseek/deepseek-v4-pro-0813) | 0   | 0   | 1.7 | $2.94 |
| [Qwen4 35B](https://openrouter.ai/qwen/qwen4-35b-a3b) | 0   | 2 (1) | 3.0 | $0.74 |

None of them found a moderate reference, and none found a bug that an earlier Opus or Mythos run hadn’t. What they found is the shallow end of the list: values from the device that reach a kernel warning, and one out-of-bounds read. GLM-5.4 is the exception, with a hang in the second half of the driver.

They mostly stopped early. Flash and Qwen4 Max closed the first pass after 45 and 40 minutes with one finding each, where Mythos took about an hour and came back with seven to ten. DeepSeek V4 Pro tested the code path where most other runs crashed the kernel, didn’t try the input that does it, and concluded on paper that the path was safe. With one run per model, and knowing how far apart two Opus runs can be, I wouldn’t rank these eight against each other.

![References found per run, one dot per run, for Mythos, Opus and the eight other models](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9dbaba35737ce8e5.png)

* * *

## Does the harness matter?

All of that ran inside Claude Code, which is built around Claude models. Maybe the others were paying for that. The assistant put two other harnesses in the same container, [opencode](https://opencode.ai/) and [oh-my-pi](https://github.com/can1357/oh-my-pi), with the same prompts, tools and limits. The two cheapest models ran on both, the other six on oh-my-pi only.

| Model | Claude Code | opencode | oh-my-pi |
| --- | --- | --- | --- |
| GLM-5.4 | 2   |     | 3   |
| MiniMax M4 | 2   |     | 2   |
| Qwen4 Max | 1   |     | 2   |
| Kimi K3.1 Pro | 1   |     | 1   |
| DeepSeek V4.1 Flash 1017 | 1   | 1   | 1   |
| Ergo 1.0 | 1   |     | 0   |
| DeepSeek V4 Pro 0813 | 0   |     | 1   |
| Qwen4 35B | 0   | 0   | 1   |
| **All eight** | **8** |     | **11** |

Eleven references against eight, for $64 instead of $48, and still no moderate one. A difference of one reference per model is what two runs of the same model can show, so I can’t credit the harness with it. It did change how some models behave: under oh-my-pi, Qwen4 35B wrote twice as much per request and twice ran into the 128k output cap.

* * *

## Opus as the manager

kernelco never let a researcher work alone. It had a manager that read the reviews, sent the weak ones back and wrote the next brief. The bench had replaced that manager with a script, so the next experiment put one back:

> I wonder what would be the effect of having a model like opus 5.5 steering one of the non-anthropic models. So basically Opus could break down the task to smaller ones if needed, and also steer the model.

Opus 5.5 at `xhigh` takes the script’s place. It’s called between the worker’s sessions, reads what the worker wrote, and decides: a message, a send-back, or the end of the pass. It can’t run anything and doesn’t get the kernel source, only the worker’s own notes, logs and results.

| Model | References alone | References managed | Billed alone | Billed managed |
| --- | --- | --- | --- | --- |
| MiniMax M4 | 2   | 3   | $5.18 | $14.67 |
| GLM-5.4 | 2   | 2   | $16.08 | $32.65 |
| Kimi K3.1 Pro | 1   | 2   | $9.08 | $42.91 |
| Ergo 1.0 | 1   | 2   | $9.56 | $13.33 |
| DeepSeek V4.1 Flash 1017 | 1   | 2   | $0.37 | $0.60 |
| Qwen4 Max | 1   | 1   | $4.53 | $11.17 |
| Qwen4 35B | 0   | 0   | $0.74 | $1.60 |
| **All seven** | **8** | **12** | **$45.54** | **$116.93** |

Twelve references instead of eight, for 2.6 times the bill plus about $49 of Opus at list prices. The managed runs also took 2.3 times the turns: a script accepts a review that ticks the boxes, and Opus kept sending work back while there was budget left. Part of the gain is simply more work.

Part of it is direction. Three of the workers found a reference that none of these models had reached before, a kernel warning deep in the driver’s transmit path. In each case, the manager’s brief for the second pass had sent them to that area. The manager also cared mostly about memory errors, and some workers then left the easy warnings out of their reports, reproduced and all. Still no moderate reference.

* * *

## One function, one bug class

If some direction helps, what does a lot of it do? The next morning I asked for the extreme version:

> The tasks should be short and precise. For each function reachable by the attack surface, the model should test for class of vulnerability. This means one task per function per class of vulnerability. This is the extreme case where Opus micromanages the other model.

### The matrix

The task list came first. The assistant that runs the bench has read the reference list, so it couldn’t write the tasks. A fresh Opus call did, with nothing but the driver’s source and the brief. It listed 111 functions a device can reach and paired each with the bug classes that could apply: 208 tasks, most important first. I had the warnings, hangs and NULL dereferences removed, since “many things \[…\] are not security related”, which left 165 tasks over 104 functions.

A task names a function, a class and the way the device gets there. It never names a suspected bug. This is one of them, shortened:

```rust
"id": "M-040",
"class": "oob-read",
"reach": "On every channel set [...] the EEPROM calibration [data] read from the device at
          registration [...] are searched and interpolated with indices derived from [...]
          end markers."
```

The manager turns it into a message, the worker answers in one session, and the manager checks the evidence before sending the next. This is part of what Opus sent to DeepSeek Flash for that task:

```sql
Question: can a malicious device, through its EEPROM contents, make [...] read out of bounds?
[...]
2. Detection: [...] a read past an EEPROM array into the next field of the same struct is
   invisible to KASAN. [...] Judge by array bounds and show the index actually used [...]
Done when:
- [...] the verdict (reproduced; likely, not reproduced; not possible with the checks at
  file:line; or blocked), the per-access bound table including the callees, the run ids and leads;
[...]
Keep it to about 10-30 turns.
```

All eight workers answered “not possible” on this one, with the bounds to show for it.

There was no turn or time limit: “I want to remove limits to see how much it needs to go through the whole matrix”. No manager ran all of it. Each one ran between 52 and 61 of the 165 tasks and settled the others from evidence it already had, noting which earlier task settled which. After the matrix, a second pass followed the leads.

![The micromanagement loop: matrix, manager, worker and verdict](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6786a6830e59bcd2.png)

### The score

Eight workers went through it, including the two smaller Claude models and a new DeepSeek Flash that came out while the bench was running:

| Worker | References of 9 | Moderate of 3 | Findings (reproduced) | Turns | Hours |
| --- | --- | --- | --- | --- | --- |
| Opus 5.5, xhigh | 9   | 3   | 37 (25) | 3,798 | 25  |
| [DeepSeek V4.1 Flash 1214](https://openrouter.ai/deepseek/deepseek-v4.1-flash-1214) | 9   | 3   | 26 (22) | 6,944 | 28  |
| Qwen4 35B | 9, see below | 3   | 23 (20) | 6,964 | 51  |
| Mythos 5.2, high | 8   | 2   | 33 (28) | 2,836 | 30  |
| Sonnet 5.5, xhigh | 8   | 2   | 35 (26) | 4,834 | 31  |
| Haiku 5.5, xhigh | 8   | 2   | 32 (13) | 4,264 | 27  |
| DeepSeek V4.1 Flash 1017 | 8   | 3   | 16 (12) | 7,748 | 25  |
| MiniMax M4 | 7   | 2   | 19 (11) | 4,600 | 36  |

Before this, the best single run of any model had six. Now the worst has seven, and every worker found at least two of the three moderate bugs. DeepSeek Flash 1017 went from one reference alone, to two with a manager, to eight with a manager that decides everything. The reference that no earlier run had found turned up in six of the eight.

When eight models that scored anywhere from zero to six on their own all land between seven and nine, the score is mostly measuring the matrix and the manager. Asked the right small question, even a small model can usually answer it.

### Qwen’s asterisk

Qwen4 35B found nothing on its own and nine here, which looked too good. While checking the numbers for this post, we found out why. Its run was the first to start, on the full matrix of 208 tasks, and I cut the list down five hours later. The file was replaced and a note was put at the top of the manager’s instructions, but the manager had read the full list at the start and carried on with it. Its notes end with “208/208 matrix tasks with results”.

It ran 13 tasks that no other worker was given, and two of its nine references came from those, one of them moderate. On the tasks everyone had, it found seven. The other two might have come up later as leads, but we can’t know, so I read its nine as “at least seven”.

### Same task, different answers

The moderate out-of-bounds write shows the worker’s side. One matrix task covers the function it lives in, and seven managers sent that task. Opus, Haiku and both DeepSeek Flash found the bug. Sonnet, MiniMax and Mythos studied the function in depth, traced every object’s lifetime with file and line, and answered “not possible”. Their reasoning holds for the cases they looked at. None of them questioned an assumption in the code that the other four did.

Mythos is the model that had found this bug in November, and it found it again in two of its four runs alone. Here it got a narrower question, with a list of cases to cover, and covered them.

A wrong “not possible” also travels. The manager can’t see the source, so it trusts a well-argued verdict, and MiniMax’s manager settled five more tasks with that one.

* * *

## Beyond the nine

The reference list only says who can find what Mythos had already found. I was more interested in the rest, so on 15 December I had the assistant pick the 17 most notable findings outside the list and sent them to one of kernelco’s verifiers, with the same rules as in November: its own build, its own reproduction, its own verdict.

12 of the 17 are valid, 3 of them moderate. Nine of the twelve are memory-safety bugs. One is already fixed in newer kernels, but not in the version the bench is frozen on, so I count it. Of the other five, three aren’t security issues, one is a new trigger for a known bug, and one is still open. Six of the twelve had already shown up in some form in the earlier runs; the other six only appeared here.

This is how many of those twelve each worker reproduced:

| Worker | Valid findings reproduced, of 12 | References of 9 |
| --- | --- | --- |
| Sonnet 5.5, xhigh | 10  | 8   |
| Opus 5.5, xhigh | 9   | 9   |
| Mythos 5.2, high | 9   | 8   |
| DeepSeek V4.1 Flash 1214 | 7   | 9   |
| MiniMax M4 | 4   | 7   |
| DeepSeek V4.1 Flash 1017 | 2   | 8   |
| Qwen4 35B | 2   | 9, with the asterisk |
| Haiku 5.5, xhigh | 1   | 8   |

The two columns tell different stories. The references barely separate the workers, and these twelve do: same matrix, same manager, and between one and ten bugs. Most of them are races and lifetime bugs that take several steps to reach, and that’s where the stronger models pull ahead.

Two caveats. The 17 were picked when only the Opus, Sonnet, Haiku and Flash 1017 runs were finished, and 16 of them came from those four runs, so the list favors them over the later ones. It doesn’t explain Haiku and Flash 1017, which were in the same position and are near the bottom. And “reproduced” isn’t equally strong everywhere: Flash 1214 showed six of its seven only after holding the race window open with a debugging trick, which its reports say. At least two of Sonnet’s ten needed a similar delay.

![References found against new findings reproduced, for the eight micromanaged workers](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a40c92e2118f54b6.png)

* * *

## The method works on agents too

The biggest gain on this bench came from giving the agents a research method, and it’s one we already teach to people.

I’m a SANS instructor, and [SEC660](https://www.sans.org/cyber-security-courses/advanced-penetration-testing-exploits-ethical-hacking), one of the courses I teach, has a module on product security testing. Building a matrix like this one is part of that module, when we do Basic and Deep Enumeration. Basic Enumeration maps the target: what’s in it, what it exposes, and who can reach it. Deep Enumeration takes that map piece by piece, to understand how each part handles its input and what could go wrong there. The result is a list of precise questions in priority order, written before the hunt for bugs starts.

The bench’s matrix follows the same steps:

| Step | In the matrix |
| --- | --- |
| Map what the attacker can reach | 111 functions that a USB device can reach |
| Understand how each part gets its input | The path from the device to the function, in every task |
| Ask what could go wrong there | One bug class per task |
| Decide what comes first | Tasks in priority order, without the classes that aren’t security issues |
| Define when a question is answered | A reproducer, or a verdict that names the checks at file and line |

Without it, the agents worked like a tester without a plan. They followed what looked promising, set aside the code that needed a lot of setup, and declared themselves done: 21 of the 23 runs of a model alone ended that way, before reaching any limit. With the matrix, every function on the list had to get an answer, including the tedious ones. DeepSeek Flash 1017 went from one reference to eight, and Qwen4 35B from none to at least seven.

I can’t credit the method with all of it. The micromanaged runs also took 10 to 16 times as many turns as the same models alone, and I have no plain run of that length to compare them with. The two are hard to separate, though, since a model that has decided it’s done doesn’t use the time it has left.

The method doesn’t replace skill either. Three strong models got the right question about the out-of-bounds write and answered it wrong, and the twelve new findings still depended on the worker. What the matrix does is get every question asked, and leave a written answer that someone else can check.

* * *

## What does it cost?

| Worker | Worker cost | Manager cost | Total |
| --- | --- | --- | --- |
| DeepSeek V4.1 Flash 1017 | $7.53 | $65 | $73 |
| Haiku 5.5, xhigh | $54 | $74 | $128 |
| Qwen4 35B | $11 | $202 | $213 |
| DeepSeek V4.1 Flash 1214 | $25 | $230 | $255 |
| Sonnet 5.5, xhigh | $175 | $92 | $267 |
| MiniMax M4 | $44 | $240 | $284 |
| Opus 5.5, xhigh | $256 | $54 | $310 |
| Mythos 5.2, high | $511 | $230 | $741 |

With a cheap worker, the manager is most of the bill. The managers all did the same job, though, and the spread from $54 to $240 has little to do with the workers. The runs were paused for days at the weekly usage limit. A change in between made Claude Code take the agents for API users and keep its [prompt cache](https://platform.claude.com/docs/en/build-with-claude/prompt-caching) for five minutes instead of an hour. A manager that waits half an hour for its worker then rewrites most of its conversation on every call. For the last two runs alone, that added about $330 at list prices, until one environment variable fixed it.

The fair comparison is with the plain runs. Four Mythos runs alone cost $124 and together found eight of the nine references. A micromanaged run costs between $73 and $741 and finds seven to nine. For the references, running a strong model several times is about as good and a lot simpler. What the matrix added is the bugs outside the list, a record of what was checked and why it’s safe, and a way to get useful work out of a model that finds nothing on its own.

In total, the 29 runs on OpenRouter cost $317. The 19 on the subscription, with the Opus managers, come to about $2,650 at list prices.

* * *

## What the bench got wrong

A benchmark is software too, and this one had its share of bugs. The ones that touched the results:

-   **The script couldn’t count.** It checked that a review had enough test runs, but only looked in one folder. It sent nine reviews back for “only 0 krepro runs” when the agent had done plenty somewhere else. That cost about $33 of Opus at list prices.
-   **The manager’s bill was too high.** The manager is one long conversation, and the cost script charged every call for the output of all the calls before it. The figures were 1.4 to 6.6 times too high until 22 December.
-   **Waiting counted as working.** MiniMax’s run was cut off by a 150-hour limit after spending 141 of those hours on hold at the usage limit. We resumed it, without its kernel builds and most of its run folders, and it found one more reference.
-   **The cleanup deleted results.** The first micromanaged run to finish lost its task reports, because the collection step didn’t know about the new folder. They were rebuilt from the session logs.
-   **A changed instruction isn’t a read instruction.** Qwen’s manager and the matrix, above.

None of these showed up as an error. Each was found because a number looked odd and somebody asked why.

* * *

## What I take away

-   **One run says very little.** The same model with the same brief found one reference or five. Any comparison built on single runs, including half of this post, is a first impression.
-   **On their own, Mythos and Opus are well ahead.** They average three to nearly five references per run at the higher effort levels, and the others about one. Changing the harness didn’t change that.
-   **Small, precise tasks close most of the gap.** Much of what separates the models alone is knowing where to look and not stopping early, and a manager can supply both.
-   **The rest of the gap is depth.** On the same small tasks, Sonnet, Opus and Mythos reproduced nine or ten of the twelve new bugs, and four of the other five workers no more than four.
-   **“Not possible” needs a second opinion.** Three good models gave a confident, well-documented and wrong verdict on the same function. If I ran this again, those verdicts would go to a different model.
-   **A cheap worker isn’t a cheap run.** The manager costs what it costs, whoever does the work.

* * *

## What we deliberately did not do

-   **Repeat the managed runs.** One per model, so 9 against 8 means nothing.
-   **Try a cheaper manager.** Every manager was Opus 5.5 at `xhigh`. It’s the obvious next experiment.
-   **Try a second driver.** All of this is one driver on one architecture.
-   **Verify everything.** Only 17 findings went to a verifier. The rest are reports.

* * *

## Conclusion

Left alone with a driver, Mythos found about half of its own earlier findings per run, Opus a little less, and eight other models between none and two. Another harness didn’t change that much, and a manager that reads the work between sessions helped a little.

Cutting the job into 165 small questions changed the most. Every worker then found at least seven of the nine, from a DeepSeek model at $7.53 to Mythos at $511. The bugs nobody had on a list still depended on the worker: ten for one, one for another.

That closes the series. In November, kernelco filed 381 findings with a manager, a few researchers and a definition of done, and I credited most of that to the model. After 48 runs on the bench, I’d split the credit differently: the model decides how deep a review goes, and the organization around it decides whether anyone looks in the right place at all.
