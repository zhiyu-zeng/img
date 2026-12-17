---
title: CompSec@SNU Takes 4th at ZeroDay.Cloud 2026
source: https://compsec.snu.ac.kr/blog/zeroday-cloud-2026
source_host: compsec.snu.ac.kr
clip_date: 2026-12-17T10:58:01+08:00
trace_id: fe055538-ddb3-4b10-a2c8-f245fabaad78
content_hash: a23ea20726191a94b09a7ca02f96795f289852a2af2b7e63ff5d8dc3bda9ce6a
status: synced
tags: []
series: null
feed_source: CompSec SNU·内核漏洞
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43975244-d011-8138-b8a0-eec6461d4b43
ioc: null
---

We placed **4th overall at [ZeroDay.Cloud 2026](https://www.zeroday.cloud/2026-competition)** after demonstrating zero-day container escapes in both the **Ubuntu kernel** and **NVIDIA Container Toolkit** categories. Our team, **CompSec@SNU**, was represented by **Jaeyoung Chung** and **Junghyun Park**.

![Jaeyoung Chung and Junghyun Park at ZeroDay.Cloud 2026 in London](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7aef30bdb34ae2e3.png)

ZeroDay.Cloud 2026 was hosted by Wiz Research at Black Hat Europe in London on December 9–10, in partnership with AWS, Google Cloud, and Microsoft. Competitors searched for zero-days in core open-source software and had to demonstrate working exploits live against the competition environment. This year, 15 finalist teams competed in 24 live hacking sessions, demonstrating 12 confirmed zero-days.

A Linux container shares its kernel with the host. We found a bug in the **Ubuntu kernel** that let us escape the container and run code on the host. Our live demonstration earned us **$20,000**.

The **NVIDIA Container Toolkit** lets AI workloads use the host’s GPUs from inside a container. For this challenge, we used a bug in the **NVIDIA GPU driver** to escape the container during our live demo. We earned **$40,000** for this entry, bringing our total to **$60,000**.

[![CompSec@SNU’s $60,000 prize check for the NVIDIA Container Toolkit and Ubuntu kernel challenges at ZeroDay.Cloud 2026](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b505017518324f1e.jpg)](https://compsec.snu.ac.kr/img/zeroday-cloud-2026-award.jpg)

We discovered both vulnerabilities using an **AI-powered automated vulnerability discovery system developed in our lab**. The results demonstrate its ability to find practical security flaws in core software used across cloud and AI infrastructure.

All vulnerabilities demonstrated at ZeroDay.Cloud are shared with the affected vendors and project maintainers for fixes. We plan to publish technical details once patches are available and the responsible disclosure process is complete.

See the [official competition results](https://www.wiz.io/blog/zeroday-cloud-2026-hacking-competition-results) for more details.
