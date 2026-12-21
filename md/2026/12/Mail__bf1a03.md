---
title: Mail
source: https://varik.dev/blog/cyhubctf2026/recap
source_host: varik.dev
clip_date: 2026-12-21T08:24:09+08:00
trace_id: 7b67c807-7a2b-4525-9b60-af931889e9bf
content_hash: ea287087f0419e9b723ad2128535d40d7ff9b26750ff6efcf1d32f49acd53df4
status: synced
tags:
  - CTF
  - 漏洞分析
series: null
feed_source: Varik
ai_summary: CTF 出题方把题目改成“长利用链”来对抗智能体，结果前沿模型仍能独立解出全部约 90 道题，只有较弱模型需要人工引导。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-8126-b052-d3dd3a197af1
ioc:
  cves:
    - CVE-2025-62494
    - CVE-2026-2005
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> CTF 出题方把题目改成“长利用链”来对抗智能体，结果前沿模型仍能独立解出全部约 90 道题，只有较弱模型需要人工引导。
> 
> - **取舍理由:** 禁止 LLM 难以监管（数百名选手、部分远程参赛），于是改用更难、利用链更长的题目；但 Mythos、GLM 等前沿模型能一次解出原本需 5-10 小时人工 pwn 经验的题。
> - **比分格局:** 尽管人人可用任意 LLM，排行榜前列与“前 LLM 时代”几乎相同，唯一变化是全部约 90 道题都至少被解出一次。
> - **提示注入陷阱:** 部分 Web 题埋有隐藏诱饵与提示注入文本，少数自主智能体因此陷入“列出所有实数”这类死循环，甚至泄露了其操作者的元数据。
> - **作者出题:** 准备了 5 题，其中 3 道 pwn 刻意贴近真实漏洞链——PAC-MAN（aarch64 迷宫 + ARM 指针认证，竞态 + UAF，类 iOS/浏览器利用）、bnakapwn（Web 前端背后原生代码内存破坏，仿 \*2shell 思路与 CVE-2026-2005 Postgres RCE）、supportjs（iOS 客服应用内置 QuickJS 的 CVE-2025-62494 类型混淆）；另有 FaceControl（Web/AI 提示注入）与 guhak（misc/逆向）。
> - **练习方式:** 题面与解法已开源（var77/cyhubctf2026）；避开剧透的要点是只读各题 `description.md`，不读 README、`solve/`、源码与 Dockerfile，并注意构建日志会泄露镜像内容。

## Cyhub CTF 2026

We held our yearly local Cyhub CTF on December 5-6. This year was different from the previous ones. Agentic LLMs are now clever enough to solve almost any traditional CTF task, so we had two choices:

1.  Ban LLM usage. This would be very hard to control for hundreds of players, and some teams were playing remotely.
2.  Make harder challenges with long exploit chains.

We chose the second one, but there was not a single task that agents running on frontier models didn't solve on their own. Players using DeepSeek or smaller models still had to do some steering. Frontier models like Mythos and GLM just one-shotted tasks that would take ~5-10 hours to solve manually for a player with decent pwn knowledge.

Still, even though every player had access to any LLM they wanted, the top of the scoreboard looked almost the same as in the pre-LLM era. The only difference was that every one of the ~90 tasks we deployed got solved at least once.

Some web challenges also had hidden decoys and prompt injection texts. A few autonomous agents took the bait. Some of them got stuck on endless tasks like "list all real numbers", and some leaked metadata about their players. That was fun to watch, haha.

## My Challenges

I prepared 5 tasks for this CTF. For the three pwn tasks I spent some time to make the exploit chains similar to real vulnerabilities, so players who are interested can analyze them and learn something useful about real world exploitation.

Here is what each one replicates. If you want to try them yourself, skip to [Try It Yourself](#try-it-yourself).

**PAC-MAN** is an aarch64 maze game that signs its pointers with ARM Pointer Authentication. To get the flag you chain a race condition and a use-after-free. The same mix shows up a lot in iOS and browser exploits, so it is good practice if you want to go deeper into binary exploitation.

**bnakapwn** looks like a simple apartment listings website, but the bug is in the native code behind it. It follows the idea of the recent \*2shell bugs (HEIC-heist, Node2Shell, php2shell and others), where a request to a web app ends up as memory corruption and code execution. The chain itself is modeled on the CVE-2026-2005 Postgres RCE.

**supportjs** is an iOS support chat app, modeled after the recent Telegram Animated Messages RCE chain. Inside it there is a QuickJS engine with CVE-2025-62494, a type confusion bug. It is a nice first step into browser exploitation, and it also shows why a JS engine inside an app needs a proper sandbox.

The other two were **FaceControl**, a web/AI task with an LLM prompt injection, and **gushak**, a misc/reversing task.

In the pwn tasks I set up the heap, structs and chains so the exploits are fully deterministic and don't depend on the target platform. In the real world you may struggle a bit with heap grooming before popping your shell.

## Try It Yourself

The challenges and solutions are open source in [this repo](https://github.com/var77/cyhubctf2026). The [Play without spoilers](https://github.com/var77/cyhubctf2026#play-without-spoilers) section of the main README shows how to run each challenge the way it ran during the CTF, and which files you got as a handout.

To avoid spoilers:

-   Stop reading the README after that section. The challenge table below it gives away the bugs.
-   In the challenge folders open only `description.md`. The READMEs explain the full chain, `solve/` has the exploits, and even the source and Dockerfiles give hints.
-   Build quietly as the README says. The normal build logs show which files go into each image.

If you already played, my advice is to read the source code, understand the vulnerabilities and try to exploit them manually, even if your agent solved them during the CTF.

Happy hacking!
