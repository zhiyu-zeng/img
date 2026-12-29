---
title: "Fwd: [rsync-announce] rsync 3.5.3 and 3.2.9 released"
source: https://seclists.org/oss-sec/2026/q4/1377
source_host: seclists.org
clip_date: 2026-12-29T09:38:24+08:00
trace_id: 8addbc41-77e6-4b6e-bd82-7175217d9b31
content_hash: 48d4e87ca2e39cc1d38224148f4c4e6e4e8cea41e6e0c0ea8a0dbf1aa528a668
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
notion_page_id: 44575244-d011-81be-a41f-c5cb8471f90e
ioc:
  cves:
    - CVE-2026-155834
    - CVE-2026-155835
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Fwd: \[rsync-announce\] rsync 3.5.3 and 3.2.9 released

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Mon, 28 Dec 2026 20:04:21 +0000  

* * *

```powershell
-------------------- Start of forwarded message --------------------
Date: Mon, 28 Dec 2026 19:30:05 +0000
To: "rsync-announce () lists samba org" <rsync-announce () lists samba org>
Subject: [rsync-announce] rsync 3.5.3 and 3.2.9 released
From: Zen Dodd via rsync-announce <rsync-announce () lists samba org>
Cc: Zen Dodd <mail () steadytao com>

```

```swift
Hello all,

Rsync 3.5.3 and 3.2.9 have been released. Both fix two security issues in the daemon's "auth users" rules and several 
bugs which could lose data or stop a transfer.

CVE-2026-155834: a user could skip their own deny or read-only rule by changing the case of their username. This needs 
a system which ignores case when looking up accounts.

CVE-2026-155835: a group rule could check the wrong account when two accounts share a UID.

Both are rated medium and need a password which the module accepts. They affect 3.1.0 to 3.2.8 and 3.3.0 to 3.5.2. If 
your daemon uses @group rules in "auth users", please upgrade. Propagation may take some time so they may take a little 
while to appear across feeds.

3.5.3 also adds several options such as --fuzzy-tree and --ignore-non-existing-directory, adds SHA-256 and SHA-3 
transfer checksums and restores the speed of --link-dest, which had been much slower since 3.5.0

3.2.9 is for the 3.2 LTS line. It adds no features and also fixes four regressions in 3.2.8

I'm also hoping to have a larger security release out in the next two to three weeks.

3.5.3 source and signature:
https://download.samba.org/pub/rsync/src/rsync-3.5.3.tar.gz
https://download.samba.org/pub/rsync/src/rsync-3.5.3.tar.gz.asc

3.2.9 source and signature:
https://download.samba.org/pub/rsync/src/rsync-3.2.9.tar.gz
https://download.samba.org/pub/rsync/src/rsync-3.2.9.tar.gz.asc

Release notes:
https://download.samba.org/pub/rsync/NEWS#3.5.3
https://github.com/RsyncProject/rsync/blob/v3.2.9/NEWS.md

Security details:
https://rsync.samba.org/security.html#s3_5_3

Thank you to Christopher Meng and Zinan Wei for reporting the security issues and to everyone who reported bugs and 
tested fixes.

Regards,
Zen Dodd

Kind regards,

Zen Dodd
Infrastructure, reliability and security
steadytao.com | github.com/steadytao | LinkedIn
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1377/signature_asc.bin)**  
*Description:* OpenPGP digital signature

```powershell
_______________________________________________
rsync-announce mailing list
rsync-announce () lists samba org
https://lists.samba.org/mailman/listinfo/rsync-announce
```

```
-------------------- End of forwarded message --------------------
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1377/signature_asc.bin)**  
*Description:*
