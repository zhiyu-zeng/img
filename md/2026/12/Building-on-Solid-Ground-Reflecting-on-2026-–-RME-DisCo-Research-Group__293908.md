---
title: "Building on Solid Ground: Reflecting on 2026 – RME-DisCo Research Group"
source: https://reversea.me/index.php/building-on-solid-ground-reflecting-on-2026/
source_host: reversea.me
clip_date: 2026-12-31T16:42:40+08:00
trace_id: 1fcb6579-a792-4d19-a377-40ec950bbc2a
content_hash: b4bb00defd66becfbc99e830732004afc0eda06278dc53c101424078504e8117
status: synced
tags: []
series: null
feed_source: RME-DisCo·取证研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44775244-d011-8132-b2e6-f9477e6a9f6a
ioc: null
---

As another year comes to an end, I want to stop for a moment and look back at what we have done together. If 2025 was a year of awards, 2026 has been a year of building: new papers and tools, new collaborations, and a new PhD thesis on its way.

### What We Published

Our research kept moving along the lines that define us: memory forensics, binary analysis, malware, and the security of network protocols and industrial systems. This year we published four journal articles and six conference and workshop papers, one of them a poster. Some highlights:

-   **Memory forensics.** At DFRWS EU 2026 we presented our [structural analysis of the Windows NT heap](https://reversea.me/index.php/uncovering-threats-in-the-wwindow-nt-heap-with-volatility-3/), published in *Forensic Science International: Digital Investigation* and implemented in `HeapList`, a Volatility 3 plugin. At WIFS 2026, León Abascal built on his work on [`KeyReaper`](https://reversea.me/index.php/extracting-cryptographic-keys-from-windows-live-processes-with-keyreaper) to recover cryptographic keys from the Windows CryptoAPI in live processes.
-   **Binary analysis.** We had two papers at the Binary Analysis Research (BAR) workshop, co-located with NDSS 2026. Daniel Huici used similarity digests to triage N-day vulnerabilities in firmware images (with Narges Yousefnezhad and Andrei Costin), and Tomás Pelayo-Benedet studied how intermediate representations affect LLM-based decompilation (with Kevin Borgolte).
-   **Network protocols and industrial systems.** At IEEE EuroS&P 2026 we presented [`MARISSA`](https://reversea.me/index.php/inferring-network-protocols-from-traffic-with-marissa/), which infers message formats from raw traffic by combining similarity digest clustering with multiple sequence alignment. At the CIGRE Paris Session 2026 we presented a real-time intrusion detection system for digital substations, from the lab to field deployment.
-   **Adversarial DGAs.** We published a [systematic literature review of adversarial domain generation and defense](https://doi.org/10.1016/j.mlwa.2026.100888) in *Machine Learning with Applications*. At DIMVA 2026 we presented a poster on our [benchmarking framework for adversarial DGA models](https://reversea.me/index.php/the-simpler-the-stealthier-benchmarking-adversarial-dga-models-in-a-unified-framework/).
-   **Malware and threat landscape.** Our [study of tactics, techniques, and procedures in the macOS threat landscape](https://reversea.me/index.php/how-malware-takes-a-bite-out-of-the-apple/) appeared in *Computers & Security*, and [`MalGraphIQ`](https://www.sciencedirect.com/science/article/pii/S2352711025003735), [our graph-based system for detecting behavior in Windows applications](https://academic.oup.com/comjnl/article-abstract/69/11/1757/8885511), appeared in *The Computer Journal*.

In addition, my ICDF2C 2025 paper on a [five-phase, MITRE ATT&CK-aligned workflow](https://reversea.me/index.php/bringing-structure-to-memory-forensics-a-five-phase-mitre-attck-aligned-workflow/) for memory-based malware investigation is now out in the [conference proceedings](https://doi.org/10.1007/978-3-032-22542-9_18).

The full list is available on [my publications page](https://webdiis.unizar.es/~ricardo/publications/).

### Tools and Blog Posts

We remain committed to reproducible science, so many of these papers come with code. Among the tools we released this year are [`HeapList`](https://github.com/reverseame/heaplist), [`MARISSA`](https://github.com/reverseame/MARISSA), and [`BinTopsy`](https://reversea.me/index.php/performing-a-binary-autopsy-introducing-bintopsy-for-streamlined-malware-triage/) for malware triage. As always, our repositories are in [our GitHub profile](https://github.com/reverseame/).

Thanks to our research, we have detected some gaps in state-of-the-art tools from binary analysis and memory forensics, thus contributing with few commits to [radare2](https://github.com/radareorg/radare2), [capstone](https://github.com/capstone-engine/capstone), [MemProcFS](https://github.com/ufrisk/memprocfs), and [Volatility3](https://github.com/volatilityfoundation/volatility3) (some of the already accepted in master).

We also wrote about a couple of technical problems that had nothing to do with a paper. We traced a [freeze of our encrypted folders down to a path lock leak in macFUSE](https://reversea.me/index.php/watch-out-for-your-watchers-how-a-file-watch-bug-froze-our-encrypted-folders-and-a-one-line-bug-in-macfuse/), and we used Ghidra to [diff the December 2026 patch of `clfs.sys`](https://reversea.me/index.php/patch-diffing-with-ghidra-what-changed-in-clfs-sys-in-december-2026/).

### It’s (Still) All About the Team

Papers and code are only the visible part. Behind them there are people who keep going when the experiments fail and the deadlines pile up. [To the (former and current) PhD students, researchers, and collaborators of our team](https://reversea.me/index.php/people/): thank you, folks ❤️!

### Serving the Community

We also gave back to the conferences that have hosted us for years:

-   I am serving as **Workshop Chair of [IEEE EuroS&P 2027](https://eurosp2027.ieee-security.org/)**, together with Giovanni Lagorio. The conference will take place in Madrid on July 5 to 9, 2027, and nine workshops have been accepted. Hope to see you there, folks!
-   At **[Digital Forensics Conference Europe 2027](https://dfrws.org/conferences/dfceurope2027/)** (formerly DFRWS EU), in Edinburgh, Harm van Beek and I are Keynote Co-Chairs, and Javier Carrillo is Promotions and Social Media Co-Chair.

In early December I visited the Yoshioka Lab at Yokohama National University (Japan), where I gave a talk on our current work. We are now preparing joint papers on common research interests. Closer to home, the agreement of the [Inetum Chair in Cybersecurity and Cloud](https://catedrainetum.i3a.es/) was renewed, and the INCIBE Chair at the University of Zaragoza ended after running from 2024 to 2026 (cheers!).

### Looking Ahead

2027 should bring Tomás’s PhD defense, decisions on the work we have under review, and a EuroS&P edition in Madrid that we are helping to organize. We have several blog posts in the pipeline, including our BAR papers and a real incident analyzed with our memory forensics workflow.

**Thank you to everyone who supported us this year. Here is to an even more exciting 2027!**
