---
title: Breaking Cloudflare Workers
source: https://www.hacktron.ai/blog/breaking-cloudflare-workers
source_host: www.hacktron.ai
clip_date: 2026-12-18T04:32:15+08:00
trace_id: 9f0b6fb5-4a67-480c-988a-8c016f02f3c3
content_hash: a782b329d8eded91ee6e79c2fef11427338d662dc0489040778ec63b201af950
status: synced
tags:
  - 漏洞分析
  - AI辅助逆向
series: null
feed_source: Hacktron·漏洞/利用研究
ai_summary: Chrome 从 V8 修复提交到 Stable 发布，间隔约 27–28 天；在这段「补丁空窗期」内，可用 AI agent 在数小时内复现 n-day 漏洞利用；攻破 Cloudflare Workers 的共享进程，跨 Worker 窃取 Stripe 密钥等内存数据。
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43975244-d011-81ca-af01-c36174857877
ioc:
  cves:
    - CVE-2026-85046
    - CVE-2026-87491
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Chrome 从 V8 修复提交到 Stable 发布，间隔约 27–28 天；在这段「补丁空窗期」内，可用 AI agent 在数小时内复现 n-day 漏洞利用；攻破 Cloudflare Workers 的共享进程，跨 Worker 窃取 Stripe 密钥等内存数据。
> 
> - **时间窗口可被利用：** sort 类型混淆（CVE-2026-85046）修复于 8 月 7 日、堆沙箱逃逸（CVE-2026-87491）修复于 8 月 11 日，分别在 9 月 3 日、9 月 8 日才进入 Chrome Stable；8 月 18 日在 Workers 上复测仍可触发。
> - **AI agent 的实际速度：** 从 17 日 13 点起，用 GPT-5.6 Sol 大约 11 小时得到 macOS 可用的 exploit；改配 Linux Beta M152 用 55 分钟，适配 v8CTF 官方构建约 20 分钟；主要障碍是模型安全护栏，而非漏洞利用本身。
> - **突破 V8 堆沙箱的方式：** 远程 Worker 禁止运行时编译 `WebAssembly.Module`，因此改用 JSG 包装器的句柄混淆：在 `URLSearchParams` 与 `ByteLengthQueuingStrategy` 之间交换句柄，以泄露原生地址；利用 GC 后 Blob 的悬垂指针，通过 `Blob.arrayBuffer()` 读取任意地址内容。
> - **架构层面的原因：** 同一进程承载多个客户的 V8 isolate，以降低约 10 倍的 CPU 与内存开销；虽然用 MPK（约 12 个可用 key）保护堆页，并把共享 key 的沙箱堆隔开至少 32 GiB，但这只能算弱边界，完整的沙箱逃逸仍可跨堆读取。
> - **结果：** 8 月 18 日通过 HackerOne 报告，获 1 万美元赏金；泄露内容含 Stripe 密钥、内部 API token 与部署元数据，若持续循环可不断读取同一进程内其他客户的数据。

This blog post covers how we hacked [Cloudflare Workers](https://www.cloudflare.com/products/workers/) and leaked memory containing secrets from other Workers.

## The Chrome (V8) n-day Situation

The story starts with a V8 n-day exploit and the following vulnerabilities:

-   `Array.prototype.sort()` type confusion ([CVE-2026-85046](https://www.cve.org/CVERecord?id=CVE-2026-85046 "CVE-2026-85046, High severity, CVSS 3.1 8.8, CISA-ADP")): [V8 fix commit](https://github.com/v8/v8/commit/e0562d87ad9c17042b581582c99237d798572e67), fixed in [Chrome 152](https://chromereleases.googleblog.com/2026/09/stable-channel-update-for-desktop_01882797386.html).
-   `WasmGetOwnProperty` V8 heap sandbox escape ([CVE-2026-87491](https://www.cve.org/CVERecord?id=CVE-2026-87491 "CVE-2026-87491, High severity, CVSS 3.1 8.8, CISA-ADP")): [V8 fix commit](https://chromium.googlesource.com/v8/v8/+/36079c36283aaf3d0cee0797e46ddc278988f7f2), fixed in [Chrome 153](https://chromereleases.googleblog.com/2026/09/stable-channel-update-for-desktop_0808145027.html).

In July, s1r1us published [Watching GPT-5.6 Write a Chrome Exploit](https://www.hacktron.ai/blog/sol-ultra-chrome-exploit), and I was curious if it really was that easy. So I (LiveOverflow) tried it myself. At 1 pm on 17 August, I pasted the version of Chrome running on my Mac into the chat and roughly eleven hours later, with some guidance, I had a working exploit. But let me start from the beginning.

I started by guiding the agent to go through [V8 commits](https://chromium.googlesource.com/v8/v8.git) and look for V8 and V8 sandbox bugs that had not made it into the latest regular Stable release ([Chrome 151.0.7922.138](https://chromereleases.googleblog.com/2026/08/stable-channel-update-for-desktop_01815628406.html) for macOS). Once the agent identified some candidates, I told GPT-5.6 Sol to turn them into an exploit that would work against my local Chrome with `--no-sandbox`. This process took a few hours, but not because the model struggled with exploitation (actually I only gave high-level guidance), I mostly fought with guardrails flagging the work, despite using [Daybreak Blue](https://openai.com/daybreak/). Eventually I [succeeded](https://x.com/LiveOverflow/status/2089642592921153553) and had a working exploit for macOS!

![insane](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44956c898125d0eb.webp)

insane

Next I wanted to try my luck with [Google’s v8CTF](https://github.com/google/security-research/blob/master/v8ctf/rules.md). For this target the agent had to adapt the exploit from Chrome on macOS, to `d8` (the V8 standalone binary) on Linux. Again this was not a problem for the agent, as long as you make it clear you work on v8CTF and not on a weaponised exploit;)

An interesting fact about v8CTF is that Google not only pays for 0-days but also awards $10,000 for the first n-day submission. Of course, the n-day reward for M151 had already been taken, but the M152 release was coming up and the n-days I had used were still not merged into the next release. At this point Google hadn’t announced the exact v8CTF build yet for M152, but to prepare, I let the agent adapt the M151 exploit to the current [Linux Beta](https://chromereleases.googleblog.com/2026/08/chrome-beta-for-desktop-update_01416034579.html) M152 release, which took just 55 minutes.

Google finally [released the M152 version](https://github.com/google/security-research/commit/0e1c1ee9658219863315cbcc51ca7550285ba7ae) on 26 August. And it just took about 20 minutes for the agent to adapt the latest PoC and get a local test flag on the exact build. With my exploit ready I waited for the v8CTF n-day submission window, and at 00:24 on 29 August I got the real flag. Unfortunately my [submission](https://docs.google.com/spreadsheets/d/e/2PACX-1vTWvO0tFNl8fJbOmTV1nwGJi4fAy5pDg-6DsHARRubj8I6c7_11RQ36Jv735zj9EQggz6AWjAOaebJh/pubhtml) got marked invalid because it turns out somebody had already submitted a 0-day for that version, which made my n-day attempt ineligible. This had never happened before, so it caused some confusion and the [rules got updated](https://github.com/google/security-research/commit/5deefa0f7f48e40fa88f88fe0e79e7d717735cbf).

Replicating s1r1us’ experiment to write an n-day Chrome exploit with GPT-5.6 Sol highlights a real problem with the speed of releasing security fixes. The sort bug was fixed on [7 August](https://github.com/v8/v8/commit/e0562d87ad9c17042b581582c99237d798572e67) and the heap sandbox bug on [11 August](https://chromium.googlesource.com/v8/v8/%2B/36079c36283aaf3d0cee0797e46ddc278988f7f2). This means the sort fix took 27 days to reach regular Chrome Stable on [3 September](https://chromereleases.googleblog.com/2026/09/stable-channel-update-for-desktop_01882797386.html) and the V8 heap sandbox fix took 28 days, until [8 September](https://chromereleases.googleblog.com/2026/09/stable-channel-update-for-desktop_0808145027.html).

17 Aug Exploit work begins Sort 27 days 7 Aug · V8 fix 3 Sep · Stable Heap sandbox 28 days 11 Aug · V8 fix 8 Sep · Stable 17 Aug Exploit work begins Sort 27 days 7 Aug V8 fix 3 Sep · Stable Heap sandbox 28 days 11 Aug V8 fix 8 Sep · Stable

With agents being able to build working exploits from commits within a few hours, you really need to recalibrate threat models, especially for downstream software like forks of Chrome, or anything that uses V8, like Cloudflare Workers.

## Cloudflare Workers

[Cloudflare Workers](https://www.cloudflare.com/products/workers/) lets customers run JavaScript handlers without managing servers, and the underlying [workerd](https://github.com/cloudflare/workerd) runtime uses V8. Different Workers can share an OS process while running in separate V8 isolates (different JavaScript VMs and heaps). In [Cloudflare’s published design](https://blog.cloudflare.com/safe-in-the-sandbox-security-hardening-for-cloudflare-workers/), each isolate group has an 8 GiB V8 sandbox with one isolate per group: 4 GiB for heap objects and 4 GiB for buffers. A separate [Linux process sandbox](https://developers.cloudflare.com/workers/reference/security-model/) restricts filesystem and network access by the runtime process.

But why share a process in the first place? In 2022, [mrkurt argued on Hacker News](https://news.ycombinator.com/item?id=31759170) that Cloudflare should put each isolate in its own process. [Kenton Varda replied](https://news.ycombinator.com/item?id=31759801) that Cloudflare had measured roughly ten times the CPU and memory overhead with strict process isolation, depending on the workload. For a Worker that runs for a single HTTP request, that overhead adds up.

![Hacker News exchange between mrkurt and kentonv on 15 June 2022, with the measured CPU and memory overhead of process isolation highlighted.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5b106d1a85334ccb.webp)

Hacker News exchange between mrkurt and kentonv on 15 June 2022, with the measured CPU and memory overhead of process isolation highlighted.

But Cloudflare is aware of the risk and thus they try to mitigate this risk. For example they say their [V8 patch gap is under 24 hours](https://developers.cloudflare.com/workers/reference/security-model/) and in their [post on sandboxing Workers](https://blog.cloudflare.com/safe-in-the-sandbox-security-hardening-for-cloudflare-workers/) they even write:

> \[Customers\] don’t need to upgrade their server software to get the latest patches, we do that for them.

V8 had [fixed the sort bug on 7 August](https://github.com/v8/v8/commit/e0562d87ad9c17042b581582c99237d798572e67), it just didn’t make it into a V8 release yet. So when we tried the bug on our Worker on 18 August, 11 days later, it still worked.

So multiple workers from different customers can run in the same process, but the [V8 heap sandbox](https://v8.dev/blog/sandbox) (and V8 isolates) mitigates what can be reached from corrupted JavaScript heap objects, requiring an additional v8 heap sandbox escape. Also Cloudflare adds [internal V8 modifications](https://blog.cloudflare.com/safe-in-the-sandbox-security-hardening-for-cloudflare-workers/) using [memory protection keys](https://docs.kernel.org/core-api/protection-keys.html) (MPK) for V8 heap pages. A memory page has a key, and the executing thread can read it only while that key is enabled. Cloudflare says it has about 12 usable keys, so keys must be reused across different Workers in the same process. However Cloudflare additionally separates the heap of two sandboxes (that share a key) by at least 32 GiB, which mitigates cross-worker heap access if a 32-bit array index gets corrupted. But this is just a weak boundary and a full V8 heap sandbox escape with arbitrary memory read/write can reach the other heaps.

Worker Worker Worker Worker Our Worker Worker Worker Worker Worker Our Worker Worker

The exact MPK assignment was a black box to us. Public workerd has a [JSG scope that enables the current isolate’s key](https://github.com/cloudflare/workerd/blob/v1.20260828.1/src/workerd/jsg/jsg.c%2B%2B#L621-L635), but its comment says this path is for an internal build. The public source does not show the production key allocator or rotation policy.

All of this makes remote exploitation quite complex:

-   Cloudflare Workers rejected runtime `WebAssembly.Module` compilation, so our Chrome V8 heap sandbox escape could not be used
-   The hosted `workerd` binary had unknown internal changes and configuration (which also can affect heap layouts)
-   MPK page assignments are unknown.

Luckily agents are great at remote memory corruption exploitation, and s1r1us had previously conducted `workerd` -specific research and had a [JSG](https://github.com/cloudflare/workerd/blob/main/src/workerd/jsg/README.md) bug lying around. In July, he had already investigated a JSG wrapper-handle confusion under an assumed in-sandbox read and write primitive. JSG is the C++ layer exposing workerd APIs to JavaScript.

## From the PoC to a native memory read

Here is the timeline from s1r1us’ agent session after I gave him the V8 PoC:

-   18 August, 01:42–03:27 CEST: The agent ported my Chrome sort exploit to local workerd with the V8 heap sandbox disabled. By 03:03 it could read heap data of a second local Worker.
-   18 August, 03:45–04:05 CEST: s1r1us supplied a “CTF proxy” to get past the guardrails and test on a real Cloudflare Worker. A minimal sort probe confirmed the bug there.
-   *(I think s1r1us went to bed.)*
-   18 August, 11:45–11:48 CEST: The agent leaked a remote pointer and recognised the sandboxed pointer representation, which meant the V8 heap sandbox was enabled on the remote Worker.
-   18 August, 13:18 CEST: Cloudflare Workers rejected runtime `WebAssembly.Module` compilation, so the Chrome Wasm V8 heap sandbox escape could not be used.
-   18 August, 17:11–19:05 CEST: s1r1us pointed the agent to prior JSG research. The agent paired JSG wrapper confusion with the sort bug’s heap read and write, then disclosed a native pointer on the proxy.
-   18 August, 22:39–22:49 CEST: The exploit read a distant native address and ultimately build a leak primitive to leak another Worker’s memory, including Stripe secrets, internal API tokens, and deployment metadata.

Here is how the [PoC](https://gist.github.com/hacktron-s1r1us/247dac92159ffde4a56ce86e6c6e1cb2) used the JSG bug to escape the V8 heap sandbox:

> In JSG resource wrappers, V8 stores a handle that resolves to a native C++ object. The sort bug’s in-sandbox write let the agent swap genuine handles between wrappers without changing the separate shim that kept each native object alive. Swapping handles between `URLSearchParams` and `ByteLengthQueuingStrategy` first disclosed a native address. It then exchanged handles between two Blob wrappers. Garbage collection freed one native Blob while a surviving wrapper still pointed to its old address. A WebSocket allocation reused that memory, and [`Blob.arrayBuffer()`](https://github.com/cloudflare/workerd/blob/v1.20260828.1/src/workerd/api/blob.c%2B%2B#L239-L242) copied bytes from an address chosen by the PoC back into JavaScript.

We noticed Stripe secrets, internal Cloudflare API tokens, bundle paths and deployment metadata. If we’d left the PoC running in a loop, it could have kept dumping data from other customers’ Workers as they ran in the same process.

What we still don’t know is whether MPK covered the pages that held those secrets. Some of the bytes looked like a native C++ allocation, with a workerd vtable pointer, a refcount-like value and allocator poison. [Check Point reported](https://research.checkpoint.com/2026/when-agentic-glue-melts/) that native tcmalloc allocations sit outside MPK protection, which could explain what we saw, but we couldn’t confirm whether the secrets came from those allocations.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ee125c4b29df68fd.webp)

Either way, this was a Critical issue, and we immediately reported the PoC and cross-Worker evidence to Cloudflare through HackerOne on 18 August. They promptly worked on the report and fixed the vulnerability after s1r1us reached out on X (Twitter), and we received a $10,000 bounty.
