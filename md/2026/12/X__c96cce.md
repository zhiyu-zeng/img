---
title: X
source: https://fuzzinglabs.com/fuzzinglabs-index-blue-tech-2026-2027/
source_host: fuzzinglabs.com
clip_date: 2026-12-24T01:14:42+08:00
trace_id: e4721b1c-c6c5-461e-aa75-56d43b812690
content_hash: 121d4a784e23355e6b45095f52a76a27207b6493bcf6f43ddabbac710b06e1a4
status: synced
tags: []
series: null
feed_source: FuzzingLabs·模糊测试/基带
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43f75244-d011-8129-9988-dcd1f7d4b6e3
ioc: null
---

## FuzzingLabs joins the Index Blue Tech 2026-2027

FuzzingLabs is on board for the Index Blue Tech 2026-2027 with 34 other startups. The [Cluster Maritime Français](https://www.cluster-maritime.fr/) (French Maritime Cluster) picked 35 companies from over 80 applications and introduced the fourth cohort on 9 December 2026 at Le Village by CA Paris.

Our team’s pretty happy about this one. When you love taking things apart, meeting the people who built them is half the fun.

## What is the Index Blue Tech?

The Index Blue Tech is an annual programme for maritime startups. The Cluster Maritime Français launched it in 2023 to [bring startups, manufacturers and investors together](https://www.pole-mer-bretagne-atlantique.com/agenda-actualites/lancement-lindex-blue-tech-saison-4).

In 2027, the Index Blue Tech 2026-2027 cohort will attend masterclasses, meet investors and get introductions to maritime manufacturers.

If you build chartplotters, our team could happily spend an hour with you on one tiny detail. You know that little triangle on the screen that represents another boat? How did it get there?

## Why does maritime cybersecurity start with onboard code?

It takes software on two boats to put that triangle on your screen.

On the other boat, a GNSS receiver works out the vessel’s position from satellite signals. The Automatic Identification System (AIS) broadcasts the boat’s identity and position. On yours, an AIS receiver picks up the message and can pass the data to your chartplotter over the NMEA 2000 network.

Who wrote the AIS decoder? Maybe your team did. Maybe another developer solved that problem years ago and released an open-source library.

Either way, you ship it.

France Cyber Maritime recorded [936 maritime cyber incidents worldwide in 2025](https://www.france-cyber-maritime.eu/wp-content/uploads/2026/07/Panorama_Menace_Cyber_Maritime_2025.pdf), up from 604 in 2024. Those figures cover the whole sector, ports included.

Back at the workbench, the question gets a lot smaller. If the decoder gets a garbled message, will it still be around to read the next one?

## How does FuzzForge keep up with every release?

FuzzForge tests each new release using what our team learned from the last one. Our researchers build the tools we need when existing ones fall short. That work feeds straight into FuzzForge, our [offensive validation platform](https://fuzzinglabs.com/fuzzforge/) for connected and embedded products.

Your supplier sent over the firmware but kept the source code? That’s fine. FuzzForge works directly on firmware and compiled binaries.

Say FuzzForge confirms that a message crashes your decoder. You get a proof of concept you can replay. Your supplier sends over a patch. You try the same message again and the decoder stays up.

Here’s the bit that’s easy to miss. Send a perfectly good message next. Did the decoder actually read it?

Keep the pair together and you’ve got a test worth running on every release. That’s continuous offensive validation in practice.

Teams can run FuzzForge on their own infrastructure or use it as a managed service. AI agents handle the repetitive work while engineers decide which leads to follow.

## What research stands behind the platform?

Our researchers used FuzzForge to find six vulnerabilities in three open-source navigation projects. All six vulnerability records (CVEs) were published on 25 June 2026.

-   **RTKLIB** calculates positions from GNSS data (4 CVEs).
-   **libais** decodes AIS messages (1 CVE).
-   **CANBoat** interprets NMEA 2000 data (1 CVE).

You’d be surprised how much time a bunch of security researchers can spend looking at 25 characters.

That’s how short the malformed AIS sentence was in the libais case. Every time the affected program received it, the program crashed. That’s a denial of service. The decoder never got to the next message.

Our team has found 1,500+ vulnerabilities, published 20+ CVEs and won four Pwn2Own competitions (AI 2025, IoT 2025, Automotive 2026 and Ireland 2026).

FuzzingLabs is already a member of GICAN through SeaStart and of France Cyber Maritime. The Index Blue Tech 2026-2027 brings our team a little closer to the people who put that triangle on the screen.

Grab 30 minutes with an expert. Tell us what you're shipping and where testing hurts. Leave with your next move.

## FAQ: what else should you know?

### Who runs the Index Blue Tech?

The Cluster Maritime Français runs the programme. It launched the index in 2023.

### How many startups are in the Index Blue Tech 2026-2027?

The Cluster Maritime Français selected 35 startups from over 80 applications. FuzzingLabs is one of them.

### What’s planned for the fourth cohort in 2027?

The selected startups will attend masterclasses and meet investors. The programme also connects them with maritime manufacturers.

### Does FuzzForge need source code?

FuzzForge can test firmware and compiled binaries without source code. That includes components from third-party suppliers.
