---
title: Windows Hello bypass in Synaptics fingerprint readers on Lenovo ThinkPad
source: https://blackwinghq.com/research/advisories/windows-hello-bypass-in-synaptics-fingerprint-readers-on-lenovo-thinkpad/
source_host: blackwinghq.com
clip_date: 2026-12-04T10:47:26+08:00
trace_id: 01f23425-9e20-488a-88a6-40e7e7f27873
content_hash: 51051403ae9eb1232a1e368547da0ea81fb6ec12b09d6967b80a775e3bfe7929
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
notion_page_id: 42c75244-d011-810b-8b80-f257d7321d8d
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

high CVE-2024-23592 · Synaptics

Vendor

Synaptics

Product

Fingerprint reader firmware See Lenovo advisory (LEN-155804) for affected and patched versions

Severity

high

Identifiers

CVE-2024-23592 · [GHSA-jvqw-c9fq-fp4h](https://github.com/BlackwingHQ/security-research/security/advisories/GHSA-jvqw-c9fq-fp4h)

Published

2024-04-05

Status

✓ fixed

Part of [A Touch of Pwn: Bypassing Windows Hello Fingerprint Authentication](https://blackwinghq.com/research/projects/a-touch-of-pwn/)

A physical attacker can enroll their own fingerprint under a legitimate user’s identity and authenticate to Windows Hello as that user, a complete bypass. Any enrolled user is affected.

Read the full advisory in our [advisory database](https://github.com/BlackwingHQ/security-research/security/advisories/GHSA-jvqw-c9fq-fp4h).

## Disclosure timeline

people: [Jesse D'Aguanno](https://blackwinghq.com/people/jesse-daguanno/) [Timo Teräs](https://blackwinghq.com/people/timo-ter%C3%A4s/)

## Related

advisory Jan 12, 2024

### Windows Hello bypass via sensor spoofing in the ELAN fingerprint sensor

high CVE-2024-0454 · ELAN

A physical attacker can impersonate the sensor with a spoofed USB device and assert that an authorized user has authenticated, bypassing Windows Hello with no valid fingerprint. Any enrolled user is …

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
