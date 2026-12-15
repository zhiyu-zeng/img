---
title: FreeBSD 0day Slopping in 2026-27
source: https://ret2p.lt/2026/12/12/freebsd-slopping.html
source_host: ret2p.lt
clip_date: 2026-12-15T19:12:06+08:00
trace_id: 5af72917-054b-4ca1-a35c-0bf5b52f4b33
content_hash: 5290bd0a40f4fff9a3a1a6eac35775a72a20fc0dc0feff0cd32aa57be50d079c
status: synced
tags: []
series: null
feed_source: ret2p·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43775244-d011-81ec-9957-d312f41a886c
ioc:
  cves: []
  cwes: []
  hashes:
    - c4f92e9f77ef9e3df756c2982918f29a9f13aa0f
  domains: []
  tools: []
  techniques: []
---

## FreeBSD 0day Slopping in the Modern Day

It’s the end of the year. I’m on a fair dose of atomoxetine alongside other sympathomimetics and have entered a trance state. I stopped slopping FreeBSD to put out something for those who support me, and we’ll be disclosing 3 0days with this post. With no further fanfare, here we go.

* * *

## Once More With Feeling

We have one goal. Well, two. RCE or LPE, unprivileged. This was done via multiple research passes of Codex (Daybreak Blue), GLM 5.3, and DeepSeek v4 Flash 1017. Prompts don’t really matter, the setup is what gets us progress - I’m rather terse when talking to my clanker. Let’s see what we got. We will go over the IPv6 HBH stale vulnerability (UAF write leading to a panic) in this blogpost, though below is an inventory of current bugs.

#### Why not go over all three?

Simple. I don’t have a great understanding of the ntsync vulnerabilities and I’m also made of limited patience.

| #   | Bug | Reachability | Impact | Status |
| --- | --- | --- | --- | --- |
| 1   | IPv6 HBH stale `ip6` | VNET jail “root” (panic) | 16-byte host heap leak + 1-byte UAF write | validated; no LPE chain |
| 2   | ntsync WAIT_ALL stop path | unprivileged | kernel panic on GENERIC (INVARIANTS); lost wakeup on NODEBUG | validated |
| 3   | ntsync zero timeout | unprivileged | infinite interruptible sleep | validated, probabilistic |

All ttested on FreeBSD 16.0 CURRENT HEAD `c4f92e9f77ef9e3df756c2982918f29a9f13aa0f`, arm64, GENERIC (INVARIANTS) and GENERIC-NODEBUG. The HBH leak was also checked on FreeBSD 15.0-RELEASE. None of these bugs have been disclosed. I might be burning your zero.

Sorry.

## How Does He Do It, or Methodology

This campaign is primararilly a source-first audit. Attacker input is traced through length, lifetime, ownership, and error paths. Notably, the clanker is **denied** usage of Semgrep and CodeQL. Those I can use myself. We have the bot reason over it without these tools in hope of gaining more unique or esoteric vulnerabilities. I can say that this approach tends to work with GLM 5.3 more often than DSv4 Flash. More lightweight models should honestly be allowed sparse use of Semgrep/CodeQL.

The VM has a harness for the clanker to interact with (a simple shell script), alongside a differential kernel setup:

-   GENERIC (INVARIANTS/WITNESS) catches broken invariants;
-   GENERIC-NODEBUG shows production behaviour;
-   textdumps (`debug.ddb.textdump.pending=1`) + clean-boot reruns.

Our clanker is generally smart enough to use `gdb` and `dtrace` to follow vulnerabilities to the source. As for environment, we’re on an ARM64 QEMU/HVF environment allowing for cheap rebuilds with a serial console on fast modern (M1 Max) hardware.

PoCs are generally deterministic per finding due to the architecture and PAC (Pointer Authentication Codes) being used in the FreeBSD kernel for ARM64 chips that support it. It’s quite handy. Our clanker has a general standard for evidence: the exact input, source lines, observed output, run count, fresh boot result, and what *wasn’t* demonstrated.

Let’s talk about the 0days now.

## IPv6 Hop-by-Hop stale ip6 (UAF Write-to-Panic)

Insert a joke about hopping. Hopcon, something. Hopcon Valo?

I don’t know. My humor is significantly more dry than before. Let’s get down to business on this vuln, it’s what you want anyways.

### Call Path

`ip6_input()` caches `ip6 = mtod(m, struct ip6_hdr *)`; ip6_input_hbh() `->` ip6_hopopts_input() `->` m_pullup()\` on the HBH header; the pullup can replace and free the first mbuf.

The caller still uses the old `ip6` pointer:

`ip6_mforward()` executes `ip6->ip6_hlim--`

MFC-miss upcall copies `ip6->ip6_src` into the routing message.

### Trigger Geometry

tl;dr

-   `ip6_nxt` == IPPROTO_HOPOPTS; HBH total 120 bytes (`ip6h_len = 14`); packet total >= `MCLBYTES` (2048).
-   `MSIZE=256`, `MHLEN=160`, second pullup request = `40 + 120 = 160`, taking allocate-new-head branch, frees old head.
-   Smaller HBH extends in-place, larger fails.
-   Loopback `m_copyup(40)` supplies 40-byte first mbuf.

### Deterministic Leak

tl;dr

-   Upcall src = stale `ip6_src`, 16 bytes @ `m_ext + 8` of realloc’d mbuf
-   Deocde: `ext_size = 0x1000`, `ext_type = EXT_JUMBOP (3)`, `ext_buf = 0xffffa000...`
-   Five of five on c9f9 NODEBUG, two/two on HEAD NODEBUG, three/three FreeBSD 15.0 RELEASE.

This defeats heap AALSR for the mbuf cluster from inside a jail. `ext_buf` is a host kernel pointer:-)

### UAF Write

tl;dr

-   DTrace `ip6_input_hbh m=... len=40`; `__m_pullup req=160`; `ip6_mforward ip6=old mdata=new hlim 5 -> 255`.
-   Write is `ip6_hlim--` at stale `ip6 + 7`.
-   Reclaim geometry: if freed 256-byte mbuf is reused as a pkthdr + `M_EXT` mbuf, offset `+0x60` is `m_ext`; byte `+7` is the high byte of the `ext_cnt` / `ext_count` union.
-   Shadow `ext_cnt` pointer top byte is `0xff` -> the decrement makes it `0xfe` (non-canonical) -> a later refcount dereference faults.

“Write”; so the clanker likes to call it. Clankers have a tendancy towards syncophancy. Mine are no different. The best demonstrated outcome that actually has happened is a panic since the observed leak reallocates the slot *inside* `ip6_mforward`, after it’ll land on the free’d contents. Womp womp, panic!

## Questions and Lessons

INVARIANTS acts as a bug oracle for us. It’s really useful instead of KASAN - KASAN had tended to cause problems early on when doing research. Another problem we’ve encountered is with controlled UAF writes. Geometry isn’t exactly on our side. We need reclaim geometry that acts in our favor, not just a damn stale pointer. The gap between “write to free’d memory” and “controlled write” is levels of magnitude larger than it’d seem on paper.

The sycophancy of clankers in an eager want to appease their human overlords is also very tiring. I’m looking to do SFT and QLoRA on Inkling-2-Mini to create a less-sycophantic and idiotic clanker that might be decent at VR. We’ll see how that turns out.

Speaking of, if you’d like to contribute to that, compute would be nice, either cloud or local. Feel free to email me at `impostor@ret2p.lt`.

I dedicate this post to Nightmare-Eclipse, Nightmare of Microsoft. May he rest in peace.
