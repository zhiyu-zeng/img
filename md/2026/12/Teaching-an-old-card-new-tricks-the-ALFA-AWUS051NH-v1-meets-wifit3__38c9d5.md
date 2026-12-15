---
title: "Teaching an old card new tricks: the ALFA AWUS051NH v1 meets wifit3"
source: https://hnsecurity.it/blog/teaching-an-old-card-new-tricks-the-alfa-awus051nh-v1-meets-wifit3/
source_host: hnsecurity.it
clip_date: 2026-12-16T04:21:44+08:00
trace_id: 0dd3097c-bc2f-41af-8b5f-16d30ca8c613
content_hash: 7794f89a52140b965aa6943a4d0e1bed5e684a9da97c33273a96596905a36908
status: synced
tags: []
series: null
feed_source: HN Security·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 43775244-d011-81d2-8a8c-ccaca47d96f3
ioc: null
---

> *“All encryption is end-to-end, if you’re not picky about the ends.”*
> 
> *— Chris Fenner*

## TL;DR

The whole story in four bullets:

-   [wifit3](https://github.com/derv82/wifit3) is a **batteries-included, cross-platform Wi-Fi assessment tool** that **drives USB adapters entirely from userland**, with its own Python ports of the Linux drivers. No kernel shenanigans, and no `aircrack-ng` needed: monitor mode and injection work out of the box, even on macOS and Windows.
-   I **ported the Ralink RT2870 driver** to it, bringing my old ALFA AWUS051NH v1 back to life on a modern Apple Silicon Mac ([#216](https://github.com/derv82/wifit3/pull/216)).
-   Along the way, I fixed a few **tooling bugs** ([#214](https://github.com/derv82/wifit3/pull/214), [#215](https://github.com/derv82/wifit3/pull/215), [#217](https://github.com/derv82/wifit3/pull/217)). I also reported a flaw ([#218](https://github.com/derv82/wifit3/issues/218)) that made a supposedly passive card **answer to its real MAC address**. The project’s [maintainer](https://github.com/derv82) quickly fixed it across all the Ralink rt2800 drivers ([#222](https://github.com/derv82/wifit3/pull/222)).
-   All of this took just a few days, thanks to wifit3’s **agent scaffolding**. It’s a virtuous example of what vibecoding can do when it’s channeled properly.

## Hello ALFA, my old friend

Meet my trusty and glorious dual-band USB adapter, the **ALFA AWUS051NH v1**. Since I bought it around 2010, it’s been by my side during countless Wi-Fi assessments. Under the hood, there’s a Ralink RT2872 MAC/baseband chip paired with an RF2750 radio, covering both 2.4 and 5 GHz. It’s vintage hardware, but it still works like a charm.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/382738a74321c02d.jpg)

They don’t make them like they used to

![💚](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3bf853fc84828d4a.png)

The other day, I plugged it into my Mac to give [wifit3](https://github.com/derv82/wifit3) a try, on the recommendation of my coworker . Nothing happened. A quick look at macOS’s System Report showed the card’s USB ID, `148f:2770`, which wifit3 simply didn’t know about. Its [hardware list](https://github.com/derv82/wifit3/blob/master/docs/SUPPORTED-HARDWARE.md) only mentioned the AWUS051NH **v2**, as untested, and that’s a different card in all but name. The [original v1](https://deviwiki.com/wiki/ALFA_Network_AWUS051NH) is a two-chip design from 2009. The [v2](https://deviwiki.com/wiki/ALFA_Network_AWUS051NH_v2) is a later, cost-reduced revision built around a single RT3572 chip, with a different USB ID (`148f:3572`). Same name, different silicon. My old friend needed a driver of its own.

## Enter wifit3

I’m genuinely impressed by this project! [wifit3](https://github.com/derv82/wifit3) is a standalone USB Wi-Fi assessment tool for Linux, Windows, and macOS, written by [derv82](https://github.com/derv82), the author of the original [wifite](https://github.com/derv82/wifite) and [wifite2](https://github.com/derv82/wifite2). Its neat trick is that it doesn’t rely on the operating system’s wireless stack at all. Instead, it talks to USB Wi-Fi adapters directly via PyUSB, with its own **userland Python ports of the Linux kernel drivers**: firmware upload, register initialization, channel tuning, RX and TX descriptors, and so on. That’s why monitor mode and frame injection work even on macOS and Windows, where they’re normally unavailable.

On top of that, you get a slick TUI and multi-card capture. Each supported chipset lives in its own directory under `src/wifit3/chips/`, and there are already about two dozen of them, from Atheros, MediaTek, Realtek, and Ralink.

### A full-featured attacker’s toolbox

Beyond the clever engineering under the hood, wifit3 packs a comprehensive set of attacks against Wi-Fi networks, old and new:

-   **WPA/WPA2 handshake capture**: grab the 4-way handshake by sniffing passively or by deauthenticating a client to force it to reconnect, then crack it offline.
-   **PMKID harvesting**: collect, actively or passively, the PMKID that many APs hand out on the first handshake message, which can also be cracked offline.
-   **WPS attacks**: PixieDust, which recovers the PIN offline from routers with weak random number generation, plus push-button (PBC) PSK extraction and a resumable PIN brute-force for everything else.
-   **WEP attacks**: all the classics, including ARP replay to generate traffic, ChopChop to decrypt packets without the key, fake authentication, and PTW key recovery. Old but gold

![🥇](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/41ea4ddf7822fcd5.png)
-   **EvilTwin** (experimental): clones the target AP and kicks its clients off, so that they reconnect to the twin and leave behind a crackable handshake.

Everything you capture lands in a **per-AP vault** that tracks which keys you’ve cracked, with CPU cracking, Hashcat, and Hashtopolis support built in. On the reconnaissance side, there’s hidden-SSID decloaking and detection of WPA3 transition modes, Enterprise networks, and PMF. What you get is a one-stop Wi-Fi auditing kit, with no need to fire up `aircrack-ng` or `reaver` anymore. The main gap is **WPA2/WPA3-Enterprise**, which isn’t supported yet: wifit3 skips the attacks that can’t work against it. A PEAP evil twin is on the [roadmap](https://github.com/derv82/wifit3/blob/master/docs/planning/FEATURES.md), though.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2efdf06fe93e90c9.gif)

wifit3 in action!

### Scaffolding for agents

What impressed me the most, though, is how the project is set up to **channel a coding agent**. Porting a driver is spelled out in a detailed [methodology](https://github.com/derv82/wifit3/blob/master/docs/porting/METHODOLOGY.md): the Linux C source is the spec and live hardware is the test. Register addresses are never typed from memory, and every port must keep the C names and cite the source. A capture of the Linux driver at work comes first, and the port is verified against it. On top of that, the repo ships a Claude Code skill, `fix-driver`. It audits a driver in `src/wifit3/chips/` against its Linux C source and fixes it in autonomous batches, with hardware labs.

In practice, it works really well. The agent does the heavy lifting, while the scaffolding keeps it honest.

## Porting the driver, by the book

So I followed the methodology to the letter. First, I recorded the Linux `rt2800usb` driver at work, with a **USB capture** taken in an Ubuntu 24.04 arm64 VM under VMware Fusion on my Mac. Then, the agent ported the relevant parts of the Linux v7.0 `rt2x00` stack to Python: 13 modules and about 4,400 lines of code (including a register map generated straight from the kernel headers).

Before touching real hardware, the port had to pass the **replay gate**, which checks every USB operation against the Linux capture. My port passed it from start to finish, channel hops and TX/RX traffic included. Mutation checks made sure the gate actually fails when it should.

Then came the hardware labs on macOS, with my card plugged into the host. All attacks targeted dedicated test APs that I own or had explicit permission to test:

-   Clean and reliable bring-up.
-   RX parity with Linux across channel sweeps, and a flat soak test.
-   Deauthentication working on both bands, including a 5 GHz DFS channel.
-   4-way handshakes captured on both bands, plus PMKID.
-   Fake AP and active monitor mode working as expected.

In active monitor mode, the card acknowledges frames sent to a fake MAC address to pass as a live client. While testing it, I noticed that the card also kept answering to its **real, burned-in MAC address**, depending on the state the registers were left in. Not ideal for a tool meant to stay stealthy during an engagement. I reported it in [#218](https://github.com/derv82/wifit3/issues/218). The other Ralink drivers shared the same code, so the maintainer fixed **all of wifit3’s rt2800 drivers** in [#222](https://github.com/derv82/wifit3/pull/222) and was kind enough to [credit me](https://github.com/derv82/wifit3/issues/218#issuecomment-7481517698) for the finding

![🙏](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/697cae8fe5f354b2.png)

The final result of my work was [PR #216](https://github.com/derv82/wifit3/pull/216), which adds the AWUS051NH v1 to the list of **supported adapters**. In a follow-up ([#223](https://github.com/derv82/wifit3/pull/223)), I ran the ACK and TX labs with a second card. They confirmed that my card no longer answers to its silicon MAC, and earned the port a full grade A. All of this shipped in [wifit3 v0.8.0](https://github.com/derv82/wifit3/releases/tag/v0.8.0), along with the maintainer’s rt2800 fixes

![🚀](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/a4d8b439357e3851.png)

Along the way, I also sent a few smaller fixes to the tooling:

-   [#214](https://github.com/derv82/wifit3/pull/214) makes the capture tool wait for a freshly plugged-in card, even if its interface gets renamed.
-   [#215](https://github.com/derv82/wifit3/pull/215) copies compressed firmware files (`.zst` and `.xz`) in decompressed form.
-   [#217](https://github.com/derv82/wifit3/pull/217) makes the Linux baseline capture find and bring up the monitor interface after `airmon-ng` renames it to `wlan0mon`.

## Vibecoding, done right

Let’s clarify one thing: I didn’t hand-write some 4,400 lines of register pokes in Python. An **AI coding agent** did most of the typing. But it [never worked unsupervised](https://hnsecurity.it/blog/zed-treading-the-ai-hype-and-bringing-rust-to-the-next-level), and it never had to guess. The Linux source told it what to write, the USB capture told it whether it was right, and the hardware labs told it whether it actually worked. My job was to drive, read, question, and plug things in

![🔌](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cae0463aa39d908f.png)

That’s the difference between vibecoding and slop. Left alone, an agent will happily invent register values that look plausible and break in subtle ways. Wrapped in a [methodology](https://github.com/derv82/wifit3/blob/master/docs/porting/METHODOLOGY.md) with **hard, verifiable gates**, it becomes an extremely fast and effective porting partner. wifit3 gets this right, and I think other projects should take note.

Speaking of the power of vibecoding, check out the new incarnation of our office foosball table, built in a single evening by my coworker and his friend Claude

![⚽](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/325f22f082d87732.png)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/93d373621a5a7c48.jpg)

Ready! Set! Fight!

## Acknowledgments

Many thanks to [derv82](https://github.com/derv82) for creating wifit3, for the quick and thoughtful reviews, and for the fun collaboration.

If you do Wi-Fi assessments, I highly recommend giving [wifit3](https://github.com/derv82/wifit3) a try. It runs on Linux, macOS, and Windows, it needs no kernel drivers or external Wi-Fi tools, and it’s a pleasure to use. And if you have an old USB card gathering dust in a drawer, check the [supported hardware list](https://github.com/derv82/wifit3/blob/master/docs/SUPPORTED-HARDWARE.md): if yours isn’t there yet, you now know how to fix that.

My old friend is back in business

![🛜](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e84ca39779e1960b.png)

The post [Teaching an old card new tricks: the ALFA AWUS051NH v1 meets wifit3](https://hnsecurity.it/blog/teaching-an-old-card-new-tricks-the-alfa-awus051nh-v1-meets-wifit3/) appeared first on [HN Security](https://hnsecurity.it/).
