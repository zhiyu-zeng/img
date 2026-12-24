---
title: HTTP/2 CVEs and Leaked Mobile App APIs | Zimperium
source: https://zimperium.com/blog/mobile-app-recon-http2-cves-leaked-rest-apis
source_host: zimperium.com
clip_date: 2026-12-24T08:22:23+08:00
trace_id: d1743f5d-c276-4254-a9fa-18e9a0255e2d
content_hash: 986f22409d04692473774afd9d5eaa4160a2386b859643c576c63063e4fd8ada
status: synced
tags: []
series: null
feed_source: Zimperium·移动安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44075244-d011-81c9-b440-eaae615868de
ioc:
  cves:
    - CVE-2026-119618
    - CVE-2026-123007
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Executive Summary

A mobile app that ships without proper vetting carries a rough map of its own backend: hostnames, routes, headers and request shapes. In November 2026, critical HTTP/2 flaws in [nginx](https://thehackernews.com/2026/11/10-year-old-nginx-http2-flaw-lets.html) (CVE-2026-123007) and [Apache httpd](https://thehackernews.com/2026/11/critical-apache-http2-flaw-could-let.html) (CVE-2026-119618) turned that map into something far more valuable to an attacker.

We analyzed 10 independent random samples of 1,000 apps per platform (10,000 iOS and 10,000 Android apps). Roughly 30% communicate with first-party backends that negotiate HTTP/2—and nearly a quarter (23% on iOS, 24% on Android) point directly to nginx or Apache servers—giving attackers a blueprint to potentially vulnerable infrastructure. The bugs live in the server, not the app. But the app tells the attacker which server to aim at, which virtual host has HTTP/2 turned on, and what a request must look like to reach deep into the stack.
