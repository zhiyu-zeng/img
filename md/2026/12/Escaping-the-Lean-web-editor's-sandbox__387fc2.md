---
title: Escaping the Lean web editor's sandbox
source: https://blog.trailofbits.com/2026/12/22/escaping-the-lean-web-editors-sandbox/
source_host: blog.trailofbits.com
clip_date: 2026-12-22T21:47:20+08:00
trace_id: 1f0180d0-a63b-4b0b-bd00-0cbec6b49389
content_hash: f1e970a17f1595ffdb6de1ce944a738bd1a74ea887ddfe2782a0cd93e919bd28
status: synced
tags: []
series: null
feed_source: Trail of Bits
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43e75244-d011-81d7-97d8-c7a6e6a5fe4e
ioc: null
---

We found a sandbox escape bug in Lean’s [web editor](http://live.lean-lang.org/) that allows one user’s session to read messages created in another user’s session, breaking the editor’s intended isolation. The issue was caused by a missing flag in the editor’s sandbox configuration, which affected the interprocess communication (IPC) message queue. Lean [fixed the bug](https://github.com/leanprover-community/lean4web/pull/164) last month by adding `--unshare-ipc` to the web editor’s Bubblewrap configuration, giving each sandbox its own IPC namespace. If your team uses Lean or shares it with other systems that run untrusted code on shared infrastructure, define what sandboxed sessions are allowed to share and test whether they can access private resources.

We discovered this bug during a one-week Patch the Planet campaign for the Lean Focused Research Organization (FRO), using OpenAI’s GPT-5.6 Sol (via Daybreak Blue) and GPT-5.6 Cyber (via Daybreak Red) to find bugs in Lean 4 and its associated infrastructure. The campaign yielded other bugs, too, including some affecting Lean’s runtime, infrastructure, and tooling, most of which are now fixed. Overall, the bugs show that checking a Lean proof and safely running Lean code are distinct tasks, and that a correct proof doesn’t guarantee the security of the environment running the code.

## A missing flag left sessions sharing IPC

Lean is both a programming language and a proof assistant; its kernel checks proofs, while its runtime executes Lean programs. When a user opens the Lean browser editor on [live.lean-lang.org](http://live.lean-lang.org/), the server [launches a Bubblewrap sandbox](https://github.com/leanprover-community/lean4web/blob/main/server/bubblewrap.sh) containing a Lean language server for the user’s session. The editor uses Bubblewrap to isolate sessions, but the protections it provides depend on how the editor configures it. We demonstrated a breach of isolation between sessions, but not access to the host or elevated privileges.

During our investigation, we found that the Bubblewrap launch script omitted the `--unshare-ipc` flag. Without this flag, separate Lean sandbox sessions could inherit the same IPC namespace and modify each other’s IPC objects.

Here’s how we investigated the shared IPC namespace:

1.  First, we opened a session on [live.lean-lang.org](http://live.lean-lang.org/). In the editor, we wrote an ELF binary file to `/tmp/lw-send` in the session’s sandbox. The ELF binary creates a System V message queue with owner-only read/write permissions and an identifying key, `0x4c574d32` (Figures 1 and 2). Although the queue’s read and write permissions were restricted to its owner, another session could still read messages from the queue. Figure 2 shows the decompiled ELF payload from figure 1, and its message is “ `INTERCEPT_OK`.”
    
2.  As shown in figure 1, we executed `/tmp/lw-send` and confirmed that the message was sent, with exit 0.
    
    ![“Creating the message queue and sending the message”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3175ae0886a21f68.webp)
    
    Figure 1: Creating the message queue and sending the message
    
    ![“Binary Ninja decompilation of the ELF payload from figure 1”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2a80ca62bb959a42.webp)
    
    Figure 2: Binary Ninja decompilation of the ELF payload from figure 1
    
3.  Next, we opened another session and read `/proc/sysvipc/msg`, which lists the System V message queues visible in the shared IPC namespace. The queue had the same key as the one created in the first session: `1280789810`, the decimal form of `0x4c574d32` (Figures 2 and 3). We noted the queue’s `msqid` listed from reading `/proc/sysvipc/msg`.
    
    ![“In another session, listing the message queues in the shared IPC namespace”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/190652cd7f7f2413.webp)
    
    Figure 3: In another session, listing the message queues in the shared IPC namespace
    
4.  We opened another session and peeked at the message sent from the first session (figure 1) by specifying the `msqid` shown in figure 3. `PEEK=0` confirms the read succeeded (figures 4 and 5). The printed message is the hexadecimal form of “ `INTERCEPT_OK` ”, the message we sent in figure 1.
    
    ![“In a separate session, we use the msqid from figure 3 to read the message sent from figure 1. The printed message output is “INTERCEPT\_OK” in hexadecimal form.”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9950661d11abb0ba.webp)
    
    Figure 4: In a separate session, we use the msqid from figure 3 to read the message sent from figure 1. The printed message output is “INTERCEPT_OK” in hexadecimal form.
    
    ![“Binary Ninja decompilation of the ELF payload from figure 4”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d91468effdbbe019.webp)
    
    Figure 5: Binary Ninja decompilation of the ELF payload from figure 4
    

Lean’s web editor was meant to keep sessions isolated. In our test, the shared IPC namespace let one session read a message from a queue created by another. This demonstrated that the sandbox had failed and that one session could read data meant for another.

## We found bugs beyond the web editor

Our review also found bugs in other components that Lean users rely on. Con-leche (external Lean kernel written in Lean) could report a failed final flush as an invalid proof, the standard library could return incorrect dates and times, and the runtime could mishandle certain integer values. Some of the bugs reviewed by the Lean team include:

-   [Con-leche](https://github.com/leanprover/con-leche/issues/15) (fixed): Con-leche (external Lean kernel written in Lean) and the Lean kernel parse NDJSON files differently. Con-leche accepted some malformed records that Lean rejected, and rejected some valid Lean exports.
-   [Con-leche](https://github.com/leanprover/con-leche/issues/14) (fixed): Con-leche reported a failed final flush as an invalid proof.
-   [Standard Library](https://github.com/leanprover/lean4/pull/16119) (fixed): Incorrect 12-hour conversion in `PlainTime.toTime12Hour`.
-   [Standard Library](https://github.com/leanprover/lean4/pull/16258) (fixed): `PlainDate.ofWallTime` returned incorrect pre-1970 dates.
-   [Standard Library](https://github.com/leanprover/lean4/pull/16119) (fixed): Invalid timezone-offset parsing.
-   [Runtime](https://github.com/leanprover/lean4/pull/15950) (fixed): Non-GMP integer extraction overflows at `INT_MIN`.
-   [Runtime](https://github.com/leanprover/lean4/pull/15950) (fixed): Non-GMP `USize.ofNat` triggers an invalid `size_t` -fit assertion.
-   [Lake](https://github.com/leanprover/lean4/issues/16307) (accepted): Fast import parser misreads module names starting with “all,” causing missed Lake rebuilds.
-   [libuv Integration](https://github.com/leanprover/lean4/issues/16309) (accepted): `Std.Async.System`: concurrent `getEnvVar` and `setEnvVar` calls can cause a segmentation fault.

## What to review if you rely on Lean

When teams use Lean as part of their trusted computing base, they also rely on Lean’s surrounding tools and infrastructure. While this particular issue has been patched, it serves as a reminder to review components for the security guarantees your workflow depends on, such as keeping users’ sessions isolated.

We’d like to thank the Lean FRO for answering our questions and helping us understand Lean during our campaign. And many thanks to Jake Ginesin and Alex Meiburg for their feedback, which helped shape this blog post. To have your project reviewed as part of our Patch the Planet initiative, [submit a request](https://trailofbits.com/patch-the-planet/).
