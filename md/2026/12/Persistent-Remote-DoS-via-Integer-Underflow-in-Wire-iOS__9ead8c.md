---
title: Persistent Remote DoS via Integer Underflow in Wire iOS
source: https://blackwinghq.com/research/advisories/persistent-remote-dos-via-integer-underflow-in-wire-ios/
source_host: blackwinghq.com
clip_date: 2026-12-04T10:49:56+08:00
trace_id: 3c6db9f1-b4f0-4f7f-a2ec-8087559bdaef
content_hash: 1cffa9e575afb5920e7424b921d748e5f527e72331ba1df573e0aeae8eeabb09
status: synced
tags: []
series: null
feed_source: Blackwing HQ·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42c75244-d011-819d-b3fb-e9af27c052c3
ioc:
  cves:
    - CVE-2026-35049
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

high CVE-2026-35049 · Wire

The Wire iOS client crashes when it receives a malicious Proteus external message whose encrypted payload is shorter than 16 bytes. The crash is triggered automatically after message receival with no user interaction. Since the malicious message persists in the conversation, the app enters a crash loop on relaunch and cannot be reopened until the message is cleared server-side or local state is wiped. Any authenticated user in a shared conversation can trigger this against other participants using a custom message sender.

Read the full advisory in our [advisory database](https://github.com/BlackwingHQ/security-research/security/advisories/GHSA-ccp4-r8g5-4vqm).

## Disclosure timeline

Fixed in **17 days**

people: [Franco Belman](https://blackwinghq.com/people/franco-belman/)
