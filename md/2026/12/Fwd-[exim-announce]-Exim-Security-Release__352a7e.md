---
title: "Fwd: [exim-announce] Exim Security Release"
source: https://seclists.org/oss-sec/2026/q4/1373
source_host: seclists.org
clip_date: 2026-12-29T09:37:19+08:00
trace_id: 26074dd1-7ece-4c51-b08b-7372811a2af7
content_hash: a9909bb9a28538bbc71c2fca690867c4f6a9cd9c3d1f949fabb45d582398f080
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-8118-b8ca-fe8bb077c551
ioc:
  cves: []
  cwes: []
  hashes:
    - 00f4dc55a3c101d135b93ca51d044fd233a728786ef2e796b11475dd9059543e
    - 0254fe85bdd3c47174a09d26a410a96eb79612850759a285b50e0c3ac336b291
    - 0c865f47ad321895a8bb24b2bc7151f9b805a009c64567047857cc06e9ad3e8c
    - 0fbd0feea0116a50ba13f2a96b92276fba63264d5205debbaed4f38cb57b6ce0
    - 11b3203a48a4edc0175f540d13cd35cc74319fd6bc9fa4160a3a9de12e344ef1
    - 284329705f94eca43f41c120746d40eb310bcd0a8391f0ebb32a9c49a8837ad2
    - 2c51b34a4c7e803fa7af74c1f10d0ee4507000d8eecc074a9867ad7b079bc8dd
    - 2caedc7838a307ed46cf3d3ccecae1a3988bb212ae13ba1d354bad8c3bf8e4ab
    - 484990f896f2d28d07da170ff2b87d59be308a73818eb74f4e4c13907c60f062
    - 560d87121fc412c7500611c3927a8eca2012d0e1c45dd84a85fc9dba2127dda5
    - 71ffc783d3430a335c1860375d60df9b8d802385a3e083547b37776df6f3f624
    - 86b2b77ae43b7abe803308fc02221a35b8b38f3d82b8594bc10835ee9177d19e
    - 8b90f107651558c8d9934e2ba6b466f2ec7b9e050d469fd94932ca30e5eac247
    - 8ca3549281aba84bf3622b44b038ce25d9b418c70718ef2cf0af220a53428268
    - 8ea59f43d51f4f35173f06b2129690ed222e2c92b1af6dcb4bb0128deffd84e2
    - 970f1e7b8d8231915e30dd946291243418c124f36c66ef0969bcdc232f7e351a
    - 9ab6fdcbc67aa8ee0fa0d239063de87ed154cc1c4bcae1db9d607619d5b588d6
    - bd0278120c97fb806a14913e818d24b782300358c5b30f41ba342d05de65845c
    - ca3748f7c11fe23fbd7e2649c1f4bd6a8315f3b9f4641c3b3fc26d5f95dc28bc
    - e4bd2c9c02605a82996b541544fba9572909ce01adec37f844502336ae752f1d
    - edf59d3df7af409121097473b6e5afe772e8fcf40374c7c6b5a60d4ccf1fb7f0
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Fwd: \[exim-announce\] Exim Security Release - 4.100.4

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Mon, 28 Dec 2026 16:12:54 +0000  

* * *

```
-------------------- Start of forwarded message --------------------
Date: Mon, 28 Dec 2026 12:24:52 +0000
To: Exim Announcements <exim-announce () lists exim org>
Subject: [exim-announce] Exim Security Release - 4.100.4
From: Bernard Quatermass via Exim-announce <exim-announce () lists exim org>
Cc: Bernard Quatermass <bernardq () exim org>

```

```css
Dear Exim users,

The Exim maintainers are announcing a security release for one security issue.


 * GCVE-25-2026-12-93-1 - Fix SMTP command state-machine at BDAT borders


Title: Exim Security Advisory for EXIM-Security-2026-13-93.1 / GCVE-25-2026-12-93-1
Announced: 2026-12-28
Affects: all recent Exim versions
Corrected: Exim 4.100.4

Exim Security Vulnerability: EXIM-Security-2026-12-93.1
=======================================================

Identifier:   EXIM-Security-2026-12-93.1 (GCVE-25-2026-12-93-1)
Area:         SMTP reception
Type:         State-machine error
Severity:     Medium
Credit:       Alexander Liggesmeyer and the CISPA Fandango Team

Timeline
--------

  2026-12-04 14:02 UTC Report received
  2026-12-04 20:32 UTC Fix drafted
  2026-12-17 18:04 UTC GCVE assigned by [GNA](https://gcve.eu/gna/25/)
  2026-12-20 14:14 UTC Fix and tag exim-4.100.4 pushed to exim-distros
  2026-12-28 12:00 UTC Public release

Vulnerability Summary
---------------------

A remote attacker can place the SMTP receive state-machine in an incosistent
state, crashing the receive process.

Affected Systems
----------------

- All recent Exim versions

Mitigation
----------

In the configuration, set "chunking_advertise_hosts = :".

Resolution
----------

The issue is resolved in Exim version 4.100.4. Users of affected versions are
encouraged to upgrade.



Downloads
---------

The new version is available from the usual locations:

- https://ftp.exim.org/pub/exim/exim4/
- https://code.exim.org/exim/exim (branch master, tag exim-4.100.4)

The release tag exim-4.100.4, signed by

*  key ID 0xBCE58C8CE41F32DF
    Email: jgh () exim org


SIZE(00-sha256sums.txt)= 1833
SIZE(00-sha512sums.txt)= 2985
SIZE(00-sizes.txt)= 762
SIZE(exim-4.100.4.tar.bz2)= 2184971
SIZE(exim-4.100.4.tar.gz)= 2752195
SIZE(exim-4.100.4.tar.xz)= 2008248
SIZE(exim-html-4.100.4.tar.bz2)= 651817
SIZE(exim-html-4.100.4.tar.gz)= 901005
SIZE(exim-html-4.100.4.tar.xz)= 640420
SIZE(exim-info-4.100.4.tar.bz2)= 485468
SIZE(exim-info-4.100.4.tar.gz)= 653777
SIZE(exim-info-4.100.4.tar.xz)= 486992
SIZE(exim-pdf-4.100.4.tar.bz2)= 2219628
SIZE(exim-pdf-4.100.4.tar.gz)= 2250781
SIZE(exim-pdf-4.100.4.tar.xz)= 2183884
SIZE(exim-postscript-4.100.4.tar.bz2)= 1172528
SIZE(exim-postscript-4.100.4.tar.gz)= 1572702
SIZE(exim-postscript-4.100.4.tar.xz)= 1162776
SIZE(exim-texinfo-4.100.4.tar.bz2)= 459370
SIZE(exim-texinfo-4.100.4.tar.gz)= 614522
SIZE(exim-texinfo-4.100.4.tar.xz)= 462144

SHA2-256(00-sha256sums.txt)= 2c51b34a4c7e803fa7af74c1f10d0ee4507000d8eecc074a9867ad7b079bc8dd
SHA2-256(00-sha512sums.txt)= 86b2b77ae43b7abe803308fc02221a35b8b38f3d82b8594bc10835ee9177d19e
SHA2-256(00-sizes.txt)= 284329705f94eca43f41c120746d40eb310bcd0a8391f0ebb32a9c49a8837ad2
SHA2-256(exim-4.100.4.tar.bz2)= 0c865f47ad321895a8bb24b2bc7151f9b805a009c64567047857cc06e9ad3e8c
SHA2-256(exim-4.100.4.tar.gz)= 11b3203a48a4edc0175f540d13cd35cc74319fd6bc9fa4160a3a9de12e344ef1
SHA2-256(exim-4.100.4.tar.xz)= 2caedc7838a307ed46cf3d3ccecae1a3988bb212ae13ba1d354bad8c3bf8e4ab
SHA2-256(exim-html-4.100.4.tar.bz2)= 970f1e7b8d8231915e30dd946291243418c124f36c66ef0969bcdc232f7e351a
SHA2-256(exim-html-4.100.4.tar.gz)= 8ea59f43d51f4f35173f06b2129690ed222e2c92b1af6dcb4bb0128deffd84e2
SHA2-256(exim-html-4.100.4.tar.xz)= 0fbd0feea0116a50ba13f2a96b92276fba63264d5205debbaed4f38cb57b6ce0
SHA2-256(exim-info-4.100.4.tar.bz2)= 560d87121fc412c7500611c3927a8eca2012d0e1c45dd84a85fc9dba2127dda5
SHA2-256(exim-info-4.100.4.tar.gz)= 484990f896f2d28d07da170ff2b87d59be308a73818eb74f4e4c13907c60f062
SHA2-256(exim-info-4.100.4.tar.xz)= 71ffc783d3430a335c1860375d60df9b8d802385a3e083547b37776df6f3f624
SHA2-256(exim-pdf-4.100.4.tar.bz2)= 8b90f107651558c8d9934e2ba6b466f2ec7b9e050d469fd94932ca30e5eac247
SHA2-256(exim-pdf-4.100.4.tar.gz)= 8ca3549281aba84bf3622b44b038ce25d9b418c70718ef2cf0af220a53428268
SHA2-256(exim-pdf-4.100.4.tar.xz)= edf59d3df7af409121097473b6e5afe772e8fcf40374c7c6b5a60d4ccf1fb7f0
SHA2-256(exim-postscript-4.100.4.tar.bz2)= 0254fe85bdd3c47174a09d26a410a96eb79612850759a285b50e0c3ac336b291
SHA2-256(exim-postscript-4.100.4.tar.gz)= bd0278120c97fb806a14913e818d24b782300358c5b30f41ba342d05de65845c
SHA2-256(exim-postscript-4.100.4.tar.xz)= ca3748f7c11fe23fbd7e2649c1f4bd6a8315f3b9f4641c3b3fc26d5f95dc28bc
SHA2-256(exim-texinfo-4.100.4.tar.bz2)= e4bd2c9c02605a82996b541544fba9572909ce01adec37f844502336ae752f1d
SHA2-256(exim-texinfo-4.100.4.tar.gz)= 00f4dc55a3c101d135b93ca51d044fd233a728786ef2e796b11475dd9059543e
SHA2-256(exim-texinfo-4.100.4.tar.xz)= 9ab6fdcbc67aa8ee0fa0d239063de87ed154cc1c4bcae1db9d607619d5b588d6




--
Bernard Quatermass

```

**Attachment: [OpenPGP_signature.asc](https://seclists.org/oss-sec/2026/q4/att-1373/OpenPGP_signature_asc.bin)**  
*Description:* OpenPGP digital signature

```bash
-- 
## subscription configuration (requires account):
##   https://lists.exim.org/mailman3/postorius/lists/exim-announce.lists.exim.org/
## unsubscribe (doesn't require an account):
##   exim-announce-unsubscribe () lists exim org
## Exim details at https://www.exim.org/
## Please use the Wiki with this list - https://code.exim.org/exim/wiki/wiki
```

```
-------------------- End of forwarded message --------------------
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1373/signature_asc.bin)**  
*Description:*
