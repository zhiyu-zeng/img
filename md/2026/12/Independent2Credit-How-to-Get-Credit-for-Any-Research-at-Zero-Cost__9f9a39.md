---
title: "Independent2Credit: How to Get Credit for Any Research at Zero Cost"
source: https://v4bel.github.io/linux/2026/11/30/independent2credit.html
source_host: v4bel.github.io
clip_date: 2026-12-29T10:26:13+08:00
trace_id: 84ff8a88-8695-4bcd-81fd-b306016bfce2
content_hash: b0e247e11ac4cb7a3b980b8a64089ea9a1c987a1cb8b495adc914731b8c3917c
status: synced
tags: []
series: null
feed_source: v4bel·Linux内核漏洞
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-81a4-ac1a-ee4345b8e282
ioc:
  cves:
    - CVE-2026-99288
  cwes: []
  hashes:
    - d7105ad1c2eee8ecf15a1cbb3d8120765cd1c871e8b6ea04984f032c3a8392bd
  domains: []
  tools: []
  techniques: []
---

[All writing](https://v4bel.github.io/) On this page

| Field | Details |
| --- | --- |
| Technique | Independent2Credit |
| Class | Credit Hijacking |
| Cost | $0  |
| Requirements | A social media account, a new name, a logo, a Friday |
| Not required | Vulnerability reporting, patching, review participation |
| Discovery timing constraint | None (works even after the original disclosure) |
| Scope | All published research |
| Demonstrated in | CVE-2026-99288, Ikotas Labs, 2026-11-27 |

## Abstract

Credit in security research is expensive. You have to find the bug, reproduce it, report it, write a patch, and get it through several rounds of maintainer review. This post introduces **Independent2Credit**, a technique that earns credit while skipping that entire process.

The technique requires no vulnerability report, no patch, and no participation in review, and it works even if the discovery comes after the original disclosure. All it needs is a social media account, a new name, a logo, and a Friday. It costs $0 and, in theory, applies to any published research.

This post reconstructs, using only public records, how Ikotas Labs applied this technique to CVE-2026-99288, and describes how each stage works, where the technique falls short, and how to counter it.

## 1\. Introduction

Subtle mismatches in credit have always existed in security research. Sometimes two people report the same bug around the same time; sometimes the person who finds a variant is not the one who found the original bug; sometimes the person who finds a bug is not the one who writes the patch. Most of these cases arise in good faith and get resolved by comparing public records.

The case in this post is the most blatant of them. A vulnerability whose entire record (report, patch, review, merge, stable backport, and CVE assignment) was public reappeared 37 days after its first disclosure, with a new name, a logo, marketing copy, and an announcement that it had been “independently discovered”.

Both before and since the arrival of AI, I have reported many Linux kernel vulnerabilities and patched them myself ([records](https://lore.kernel.org/all/?q=Hyunwoo+Kim)). I reported this vulnerability and wrote its patch as well. Since this post is written by a party to the dispute, every claim in it is backed by public records and archives.

## 2\. Background: NoisyTCP (CVE-2026-99288)

[NoisyTCP (CVE-2026-99288)](https://www.openwall.com/lists/oss-security/2026/11/15/2) is a remote memory corruption vulnerability in the Linux kernel’s TCP stack. TCP established socket lookups (`__inet_lookup_established()`, `__inet6_lookup_established()`) run without locks, and because the socket caches are `SLAB_TYPESAFE_BY_RCU`, the same address can be reused for a different socket in the middle of a lookup.

It can be triggered on any server with two or more RX queues, or one that uses RPS to spread packets across multiple CPUs. There are two trigger paths, and the attacker can pick either one.

-   **request_sock reuse ABA**: The request socket found by a stale lookup is freed, and a SYN cookie request with the same tuple is reallocated at the same address. The lookup hands back the new object, which has no listener, and the receive path dereferences the NULL listener and panics the kernel.
-   **full child socket ABA**: This path can lead to a remote use-after-free. However, it requires several complex nested races to succeed, so it remains a theoretical path for now. I am currently investigating whether this path can be escalated to remote code execution.

Triggering it is hard on bare metal, but on VMs where vCPU preemption occurs, it triggers within seconds to minutes.

Since all it needs is a plain TCP listener, it can be triggered remotely without authentication against any server that the attacker’s TCP packets reach directly, such as Nginx, Apache, and SSH servers running with their default configuration. Even when the target is a web server inside a container, the whole host goes down along with the application. The bug was introduced in 2015 by commit 079096f103fa, remained in the kernel for about 11 years, and was fixed by 4e2b3ef19e0e.

## 3\. Background: What Happened

On October 21, 2026, I disclosed this vulnerability and its patch on the netdev mailing list. After review, merge, CVE assignment, and a linux-distros embargo, I published the advisory under the name NoisyTCP.

On November 27 (Friday), Ikotas Labs announced the same vulnerability under a new name, “TCPanic”, with a logo, claiming they had “independently discovered” it. They did not report the vulnerability (in their own words, they “didn’t really have the bandwidth to report a DoS” \[1\] ), and they did not take part in the patch discussion either. The announcement made no mention of the original reporter or the original disclosure, and they pointed to a hash tweet posted on October 29 as evidence of independent discovery.

When the October 21 public record was pointed out, they deleted the reply quoting the hash and then the original hash tweet, and explained: “We found it internally early on, but put it off because we were busy”. After that, they posted a message mocking the original author for raising the issue \[2\].

## 4\. Case Study: Independent2Credit

## Stage 1. Post a Commitment Hash

Post a hash value under the pretext of proving when the discovery was made. It does not matter if it is posted after the original disclosure. Most readers do not compare dates.

CASE

> We discovered \*2Die on Oct 29. Down the Planet! d7105ad1c2eee8ecf15a1cbb3d8120765cd1c871e8b6ea04984f032c3a8392bd \[3\]

2026-10-29 11:02 UTC, 8 days after the original disclosure

## Stage 2. Wait

Wait until the original reporter has refined the patch, gotten it through review, had it merged and backported to stable, and had a CVE assigned, and until the embargo has ended. All of the work in this stage is done by the original reporter and the maintainers.

CASE

Five versions from v1 to v5, review, merge, stable backports, CVE assignment, and embargo coordination: close to four weeks.

## Stage 3. Rebrand and Announce

Announce it with a new name, a logo, an “independently discovered” claim, and a call to contact you. Do not credit the original reporter. A Friday announcement works well for scaring other people.

CASE

> TCP通信のみでホスト全体が停止する可能性のあるLinuxカーネルのバグを発見していました。金曜日にごめんなさい🙇

We had discovered a Linux kernel bug that can halt an entire host with TCP traffic alone. Sorry to drop this on a Friday🙇

> 株式会社Ikotas Labsは、LinuxカーネルのTCP処理にあるバグを独自に発見し、「TCPanic」と名付けました。 \[4\]

Ikotas Labs independently discovered a bug in the way the Linux kernel handles TCP connections. We call it TCPanic.

2026-11-27 (Fri), logo included

## Stage 4. Shift the Narrative

When the date problem is pointed out, switch to “we actually found it internally early on, but put it off because we were busy”.

CASE

> 社内で早期に本脆弱性を発見していたのですが、忙しすぎて優先度を下げて対処していたら… \[5\]

We had discovered this vulnerability internally early on, but we were so busy that we were handling it at a lower priority, and then…

2026-11-27

## Stage 5. Clean Up the Evidence

If, on the timeline, the Stage 1 hash ends up working against you instead, delete the original hash post.

## Stage 6. Mock the Original Author

If the credit dispute continues, belittle the original reporter’s research and mock the very act of asking for a factual correction. At this stage, the vulnerability is reclassified as a “worthless vuln that AI just found”. It is the very bug that was announced with a new name, a logo, and marketing copy, and the same account called it “an unbelievably wide-ranging DoS” on October 29.

CASE

> AIが見つけただけのしょうもない脆弱性の所有権を主張しているのを見ると、暇なんだなと思う🤣 \[2\]

Seeing someone insist they own some worthless vuln that AI just found, I guess they've got nothing better to do🤣

2026-11-30

> ありえないほど広範囲にわたるDoSです😅

It's an unbelievably wide-ranging DoS😅

2026-10-29

## Stage 7. Secure Persistence

Wait for the new name to replace the original record in search results and in people’s memory over time.

## 5\. Timeline

| Date | Actor | Event | Source |
| --- | --- | --- | --- |
| 2026-10-21 | Public record | v1 patch posted to the netdev mailing list, including the bug behavior, a PoC description, and the panic log. From this point on, anyone, and any AI agent, could verify it publicly | \[6\] |
| **2026-10-29** | Ikotas Labs | **Hash tweet “We discovered \*2Die on Oct 29. Down the Planet!” posted, 8 days after the original disclosure** | \[3\] |
| 2026-11-06 | Public record | Merged into mainline (4e2b3ef19e0e) | \[7\] |
| 2026-11-10 | Public record | CVE-2026-99288 assigned | \[8\] |
| 2026-11-15 | Public record | NoisyTCP advisory published (after the linux-distros embargo ended) | \[9\] |
| **2026-11-27 (Fri)** | Ikotas Labs | **“TCPanic” announced with a new name, a logo, and a call to contact them. No credit to the original reporter** | \[4\] |
| 2026-11-27 | Public record | The author pointed to the Oct 21 lore link showing when the vulnerability was first disclosed | \[10\] |
| 2026-11-27 | Ikotas Labs | Official explanation: they found it internally early on but deprioritized it. | \[5\] |
| 2026-11-28 | Deleted/edited | Reply quoting the hash in the promotional thread deleted | \[11\] |
| **2026-11-30** | Deleted/edited | **Original Oct 29 hash tweet deleted (“This post was deleted by the post author”)** | \[3\] |
| 2026-11-30 | Ikotas Labs | **Mocking the original author: “Seeing someone insist they own some worthless vuln that AI just found, I guess they’ve got nothing better to do🤣”** | \[2\] |

## 6\. Analysis

## 6.1 What the Hash Proves

A commitment hash proves only that someone held some piece of data at that point in time. If the preimage is never revealed, there is no way to know what that data even was. Even if it is revealed, an October 29 hash proves only that they “knew on October 29”. By then, the vulnerability had been on a public mailing list for 8 days, and four versions (v1 through v4) had already been posted.

So the hash cannot support a claim of independent discovery. If anything, it is a record that fixes their discovery to a point after the public disclosure. Seen in that light, the deletion in Stage 5 is a consistent choice.

## 6.2 The “We Found It Earlier” Claim

Ikotas Labs explained that they had found it internally early on, but offered neither a date nor any evidence. This explanation is also inconsistent with the wording of the hash tweet they presented as evidence (“We discovered \*2Die on Oct 29” \[3\] ).

Even assuming the claim is true, the conclusion is the same. They did not report the vulnerability (in their own words, they “didn’t really have the bandwidth to report a DoS” \[1\] ), did not submit a patch, and did not take part in the patch discussion. If an unreported discovery claimed after the fact can earn independent credit, anyone can make the same claim about every published vulnerability. That is why this technique applies to all research.

## 7\. Impact

-   **Researchers**: For an individual researcher, credit is almost the only track record there is. Weeks of reproduction, reporting, and responding to reviews can be buried by a single Friday announcement from someone with a marketing budget.
-   **Companies**: What this technique produces is promotional material. To customers and investors, a name, a logo, and a call to contact the company read as in-house research capability. Since it turns a very small research cost into a research track record, it is an excellent method if efficiency is all you care about.
-   **Ecosystem**: If a precedent forms in which someone who disclosed responsibly loses the credit and is even mocked for it, individual researchers without marketing resources will face a serious problem in publishing their results.

## 8\. Mitigations

-   Post reports and patches to public mailing lists. Timestamps on lore do not get deleted.
-   Archive the other side’s claims and mockery as soon as you see them. In this case, the reply quoting the hash, the original article, and the original hash post were all deleted or changed.

## 9\. Future Work

This technique is not limited to vulnerability research. It applies to any field that leaves a public record, such as papers, open source contributions, and mathematical theorems. Extending it to other fields would make for interesting follow-up research. I have no plans to carry out that research.

## 10\. Conclusion

Independent2Credit works. At least, it does on the timeline of announcement day. But the technique has a limit that cannot be fixed. Public records remain, and timestamps do not change.

I wrote this post to leave a record about research ethics. Here, the work of reporting a bug, writing the patch, and enduring review was buried under a single round of Friday marketing and mocked. That should not happen again. In an era when anyone can do research with AI, basic respect for others matters all the more.

## Acknowledgments

Thanks to Ikotas Labs for demonstrating this technique in practice.

## References

1.  Post on X by Ikotas Labs staff (2026-11-27): [https://x.com/satoki00/status/2126242262531416283](https://x.com/satoki00/status/2126242262531416283)
2.  Post on X by Ikotas Labs staff (2026-11-30): [https://x.com/satoki00/status/2127203898620600334](https://x.com/satoki00/status/2127203898620600334)
3.  Ikotas Labs hash tweet (deleted): [https://x.com/ikotas00/status/2115761171160817673](https://x.com/ikotas00/status/2115761171160817673)
4.  Archive of the original article: [https://archive.li/jdI4A](https://archive.li/jdI4A)
5.  Post on X by Ikotas Labs staff (2026-11-27): [https://x.com/satoki00/status/2126338161387438374](https://x.com/satoki00/status/2126338161387438374)
6.  v1 patch, netdev (2026-10-21): [https://lore.kernel.org/all/ath58Egc-oI6p3Jl@v4bel/](https://lore.kernel.org/all/ath58Egc-oI6p3Jl@v4bel/)
7.  Fix commit 4e2b3ef19e0e: [https://git.kernel.org/torvalds/c/4e2b3ef19e0e](https://git.kernel.org/torvalds/c/4e2b3ef19e0e)
8.  CVE-2026-99288: [https://www.cve.org/CVERecord?id=CVE-2026-99288](https://www.cve.org/CVERecord?id=CVE-2026-99288)
9.  NoisyTCP advisory: [https://github.com/V4bel/NoisyTCP](https://github.com/V4bel/NoisyTCP)
10.  Post on X by the author (2026-11-27): [https://x.com/v4bel/status/2126276401770979690](https://x.com/v4bel/status/2126276401770979690)
11.  Post on X by the author (2026-11-28): [https://x.com/v4bel/status/2126614493186891911](https://x.com/v4bel/status/2126614493186891911)
