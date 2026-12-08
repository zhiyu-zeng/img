---
title: "zip4j: Seven Security Issues"
source: https://seclists.org/oss-sec/2026/q4/1023
source_host: seclists.org
clip_date: 2026-12-08T13:50:18+08:00
trace_id: ca05f170-0baa-4dd8-9e7f-86561be6b63b
content_hash: 7185b8cc34c3c6954871c50d202b70e96b3707448bebf5eea8e3d9fa7698f616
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
notion_page_id: 43075244-d011-8162-a943-c35454779074
ioc:
  cves: []
  cwes:
    - CWE-22
    - CWE-40
    - CWE-405
    - CWE-409
    - CWE-59
    - CWE-770
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## zip4j: Seven Security Issues

* * *

*From*: Huzaifa Sidhpurwala <huzaifas () redhat com>  
*Date*: Mon, 7 Dec 2026 20:39:00 +0400  

* * *

```sql
Hi All,

During a security assessment of zip4j we identified seven vulnerabilities
in the archive-parsing and extraction paths. Details follow; patches are
also attached to this email.

1.  Arbitrary file write outside extraction root (dangling-symlink
getCanonicalPath() bypass) - CWE-59 / CWE-22
2.  Unbounded allocation from zip64 EOCD size field (98 B input → 2 GiB
allocation) - CWE-770
3.  Unbounded allocation from symlink entry uncompressedSize (117 B → 2
GiB) - CWE-770
4.  Decompression bomb via overlapping offsetLocalHeader (bypasses disk
quotas) - CWE-405 / CWE-409
5.  Retained-heap amplification via extra-data records (~12:1) - CWE-770
6.  Retained-heap amplification via central-directory strings (~2.3:1) -
CWE-770
7.  CPU stall via deep entry paths (getCanonicalPath()/mkdirs()
super-linear cost) - CWE-40

Finding 1 allows an attacker to create a file at an attacker-controlled
path (with attacker-chosen content, POSIX mode, and mtime) using the
default, documented extraction API — we recommend prioritising it.
Findings 2–4 are pre-authentication denial-of-service issues reachable with
sub-100-KB inputs.
Findings 5–7 are lower-severity resource-consumption issues reported for
completeness.

We have been trying to contact the upstream maintainer for several months,
but have received no response. In the meantime, some of the issues have
been made public by other parties via its GitHub repository; for example
https://github.com/srikanth-lingala/zip4j/pull/591 and
https://github.com/srikanth-lingala/zip4j/pull/600
In the meantime, more details about the issues are available on request (I
don't want to put too many details in the email)

Acknowledgements: Red Hat Lightwell Project.

Can CVE IDs please be assigned to these security issues?

-- 
Regards,

Huzaifa Sidhpurwala
Senior Principal Product Security Engineer
AI security, safety and trustworthiness
```

**Attachment: [finding-2-zip64-eocd-allocation.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-2-zip64-eocd-allocation.patch)**  
*Description:*

**Attachment: [finding-1-symlink-arbitrary-file-write.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-1-symlink-arbitrary-file-write.patch)**  
*Description:*

**Attachment: [finding-4-overlapping-offset-bomb.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-4-overlapping-offset-bomb.patch)**  
*Description:*

**Attachment: [finding-3-symlink-target-allocation.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-3-symlink-target-allocation.patch)**  
*Description:*

**Attachment: [finding-5-extra-data-records.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-5-extra-data-records.patch)**  
*Description:*

**Attachment: [finding-6-cd-string-allocation.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-6-cd-string-allocation.patch)**  
*Description:*

**Attachment: [finding-7-path-depth.patch](https://seclists.org/oss-sec/2026/q4/att-1023/finding-7-path-depth.patch)**  
*Description:*
