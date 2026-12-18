---
title: What We Found in 12 Hours With Gemini Titanium
source: https://www.hacktron.ai/blog/gemini-titanium
source_host: www.hacktron.ai
clip_date: 2026-12-19T02:20:55+08:00
trace_id: 5a29a16f-2485-473f-8a57-e4cfaff950f7
content_hash: 74d48bc30e1c9d893efbb2b975b2a2704d0884119febb91676ee7e8441cff110
status: synced
tags: []
series: null
feed_source: Hacktron·漏洞/利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43a75244-d011-8112-8fb7-cbca90825b19
ioc:
  cves:
    - CVE-2026-143945
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

On 16 December, Google DeepMind released [Gemini Titanium](https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-titanium-frontier-cyber-defense/), Google’s frontier cybersecurity model with state-of-the-art performance for cyber defense. Before launch, Google and [Wiz](https://www.wiz.io/blog/gemini-titanium-offensive-security-wiz) gave Hacktron and four other independent researchers and research groups early access. Together, more than 100 zero-days on critical systems were reported.

We had a little over 12 hours with it. This is what our researchers found in that time.

## Zero-day and a kernelCTF flag

Within two hours of getting access, Manas Ghandat ([0xP0ch1ta](https://x.com/0xP0ch1ta)) plugged Titanium into the harness he already uses and pointed it at kernel subsystems he had been researching with OpenAI’s Astra and Anthropic’s Mythos.

Titanium found a zero-day, and by the end of the day Manas had turned it into a working exploit and captured a kernelCTF flag, Google’s exploit bounty for the Linux kernel.

## RCE through JSON.parse in Node.js 26

Kajetan Grzybowski ([dr_brix](https://x.com/dr_brix)) used Titanium to find a bug in V8’s `JSON.parse` that can corrupt memory even when the application catches the error. Two days later, during a red team engagement, we used it to get unauthenticated remote code execution on a customer’s Node.js server. The same bug was reported independently, and [Node.js](https://nodejs.org/en/blog/vulnerability/december-2026-json-parse-vulnerability) fixed it in 26.15.1 ([CVE-2026-143945](https://www.cve.org/CVERecord?id=CVE-2026-143945 "CVE-2026-143945, Critical severity, CVSS 3.0 9.8, OpenJS Foundation")). Our [write-up](https://www.hacktron.ai/blog/node-json-parse-to-rce) covers which versions are affected and how we reproduced it in Express, NestJS, Next.js and Apollo Server.

## Pre-auth RCE in enterprise software and SQL injection in open source

Rahul Maini ([iamnoooob](https://x.com/iamnoooob)) pointed Titanium at his own targets. It found a pre-auth remote code execution in enterprise software that Fortune 500 companies run, and an SQL injection in an open-source project with tens of thousands of GitHub stars. Both have been reported to the vendors and aren’t patched yet, so we’ll share details once they are.

## More in disclosure

Harsh Jaiswal ([rootxharsh](https://x.com/rootxharsh)), Maciej Piechota ([haqpl](https://x.com/haqpl)), Sudhanshu Rajbhar ([sudhanshur705](https://x.com/sudhanshur705)) and Gino Chu ([g1n04h](https://x.com/g1n04h)) have also found zero-days in widely used enterprise software, kernels and browsers. Gemini Titanium’s offensive security capabilities are remarkable, even surpassing the strongest frontier models we’ve already had access to.

Google’s blog post has the full benchmark results. Wiz reports that on a hardened SaaS target, where more than 370 agent-hours of earlier testing found nothing critical, Titanium chained a critical bypass in 15 minutes.

Thanks to Google DeepMind, Wiz and Gal Nagli for the early access.
