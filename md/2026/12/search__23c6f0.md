---
title: search
source: https://kb.cert.org/vuls/id/171529
source_host: kb.cert.org
clip_date: 2026-12-16T04:21:15+08:00
trace_id: 32885053-96bb-4b97-836e-4e6a2e0f3fe9
content_hash: 7048cd538662ffb483b2e313deebbcf1cf80a7b5ea75e04b3ff53ae53f2a22aa
status: synced
tags: []
series: null
feed_source: CERT/CC·漏洞公告
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43775244-d011-813c-9604-fa9f471ae258
ioc:
  cves:
    - CVE-2026-79062
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

### Overview

Multiple generations of MediaTek's WiFi Access Point (AP) drivers contain a heap-based buffer overflow in the 802.11 fragment reassembly code. The flaw can be triggered pre‑authentication by an attacker within wireless range and may allow remote code execution with kernel privileges on affected devices.

### Description

MediaTek WiFi AP drivers implement 802.11 fragment reassembly using a statically sized heap buffer. During processing of fragmented frames, the driver copies the initial fragment into this buffer without performing appropriate bounds checking. An oversized or malformed fragment may overwrite adjacent heap memory. When the driver detects a fragment sequence mismatch, it resets internal reassembly state but does not clear or replace the associated buffer. As a result, corrupted buffer contents may persist and be used by subsequent frames, potentially leading to unintended pointer manipulation inside kernel networking structures. The vulnerability affects multiple MediaTek driver families, including MT7628 (v4.1.0.0), MT7613 (v6.0.2.0), and MT7915 (v7.4.0.0), covering 802.11n through 802.11ax chipsets. Several consumer WiFi routers using these drivers have been confirmed as vulnerable. This vulnerability is referenced in **CVE-2026-79062**.

### Impact

An attacker within WiFi radio range may be able to trigger memory corruption in the kernel network stack of affected devices. Successful exploitation can lead to remote code execution with root privileges. A compromised device may permit arbitrary command execution, credential access, persistent unauthorized modifications, or other full-system compromise scenarios.

### Solution

Affected users and vendors are encouraged to follow these recommendations where appropriate:  
\* Monitor vendor advisories for updates. The December 2026 security bulletin is available here: https://www.mediatek.com/product-security-bulletin/december-2026  
\* Update drivers. Keenetic released a patched driver in KeeneticOS 5.2 on Nov 5, 2026: https://support.keenetic.com/hopper-dsl/kn-3611/en/47578-latest-development-release.html  
\* Disable WPS if possible. Disabling WPS does not mitigate the underlying vulnerability, but it removes one known vector for payload delivery.  
\* Limit physical WiFi exposure by reducing signal range or using directional antennas where appropriate.  
\* Place affected devices behind additional network security controls to limit exposure.

### Acknowledgements

Thank you to Daniil Gordeev for reporting this vulnerability. This document was written by Bob Kemerer.

### Vendor Information

171529

[Expand all](#)

### Other Information

|     |     |
| --- | --- |
| **CVE IDs:** | [CVE-CVE Reserved by MITRE: CVE-2026-79062](https://www.cve.org/CVERecord?id=CVE-CVE%20Reserved%20by%20MITRE:%20CVE-2026-79062) |
| **API URL:** | [VINCE JSON](https://kb.cert.org/vuls/api/171529/) \| [CSAF](https://kb.cert.org/vuls/api/171529/csaf/) |
| **Date Public:** | 2026-12-15 |
| **Date First Published:** | 2026-12-15 |
| **Date Last Updated:** | 2026-12-15 15:26 UTC |
| **Document Revision:** | 1   |
