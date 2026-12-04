---
title: Windows Hello bypass via sensor spoofing in the ELAN fingerprint sensor
source: https://blackwinghq.com/research/advisories/windows-hello-bypass-via-sensor-spoofing-in-the-elan-fingerprint-sensor/
source_host: blackwinghq.com
clip_date: 2026-12-04T10:46:35+08:00
trace_id: a6939c4b-146d-4749-89e5-b54b86abc654
content_hash: 00cdc2985e8ed0c9a9ead4a4df8cbf3e378cde63b5832fe3fd1edb7a6d319c7d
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
notion_page_id: 42c75244-d011-81d5-8f11-e2c4fcc2f78d
ioc:
  cves:
    - CVE-2023-50430
    - CVE-2024-0454
    - CVE-2024-23592
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

high CVE-2024-0454 · ELAN

Vendor

ELAN

Product

Match-on-Chip fingerprint sensor driver and firmware < Driver: 3.0.12011.08009 (Legacy) / 3.3.12011.08103 (ESS)

Severity

high

Identifiers

CVE-2024-0454 · [GHSA-3q6q-g6q7-wvj8](https://github.com/BlackwingHQ/security-research/security/advisories/GHSA-3q6q-g6q7-wvj8)

Published

2024-01-12

Status

✓ fixed

Part of [A Touch of Pwn: Bypassing Windows Hello Fingerprint Authentication](https://blackwinghq.com/research/projects/a-touch-of-pwn/)

A physical attacker can impersonate the sensor with a spoofed USB device and assert that an authorized user has authenticated, bypassing Windows Hello with no valid fingerprint. Any enrolled user is affected.

Read the full advisory in our [advisory database](https://github.com/BlackwingHQ/security-research/security/advisories/GHSA-3q6q-g6q7-wvj8).

## Disclosure timeline

people: [Jesse D'Aguanno](https://blackwinghq.com/people/jesse-daguanno/) [Timo Teräs](https://blackwinghq.com/people/timo-ter%C3%A4s/)

## Related

advisory Apr 5, 2024

### Windows Hello bypass in Synaptics fingerprint readers on Lenovo ThinkPad

high CVE-2024-23592 · Synaptics

A physical attacker can enroll their own fingerprint under a legitimate user’s identity and authenticate to Windows Hello as that user, a complete bypass. Any enrolled user is affected.

✓ fixed Jesse D'Aguanno, Timo Teräs

advisory Dec 9, 2023

### Windows Hello bypass via unauthenticated template-database selection in the Goodix fingerprint sensor

high CVE-2023-50430 · Goodix

A physical attacker can authenticate to Windows Hello as a legitimate user with their own fingerprint, a complete fingerprint-authentication bypass. Any enrolled user is affected.

✓ fixed Jesse D'Aguanno, Timo Teräs

post Nov 21, 2023

### A Touch of Pwn - Part I

TL;DR Microsoft’s Offensive Research and Security Engineering (MORSE) asked us to evaluate the security of the top three fingerprint sensors embedded in laptops and used for Windows Hello fingerprint …

Jesse D'Aguanno, Timo Teräs

project Nov 21, 2023

### A Touch of Pwn: Bypassing Windows Hello Fingerprint Authentication

5 items

Microsoft’s Offensive Research and Security Engineering team engaged us to evaluate the security of the top three fingerprint sensors embedded in laptops and used for Windows Hello. Extensive …

1 talk1 post3 advisories Jesse D'Aguanno, Timo Teräs
