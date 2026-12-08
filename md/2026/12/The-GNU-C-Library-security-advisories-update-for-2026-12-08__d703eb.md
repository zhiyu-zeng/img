---
title: The GNU C Library security advisories update for 2026-12-08
source: https://seclists.org/oss-sec/2026/q4/1033
source_host: seclists.org
clip_date: 2026-12-09T04:33:13+08:00
trace_id: 27f41358-8c6e-409b-b38d-43a003cec31f
content_hash: 91b0b76fdb036910e367dbf0265d2af60a609cf4800f2c8d4210e47b439a245c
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
notion_page_id: 43075244-d011-8103-8e4c-c97ef3a447f0
ioc:
  cves:
    - CVE-2026-100290
    - CVE-2026-136270
    - CVE-2026-145112
    - CVE-2026-146837
    - CVE-2026-146838
    - CVE-2026-84243
  cwes: []
  hashes:
    - 360590d3b2339f1418e82806c334a3dffc7313e7
    - 622b721b2376ca512bcc4e671c26f1de9555d9a8
    - a641835acd28fabf507c5a99d7805c694c2ec7e3
    - ac3d553b8b5bcfbc7a13bd746966036422cf5275
    - c90a2db6e0c4661091a9c5b1454a9beffc611e9e
    - f5f52655ceb5152d79ca88db5293fa1136969303
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## The GNU C Library security advisories update for 2026-12-08

* * *

*From*: Siddhesh Poyarekar <siddhesh.poyarekar () gmail com>  
*Date*: Tue, 8 Dec 2026 12:29:27 -0500  

* * *

```sql
The following security advisories have been published:

GLIBC-SA-2026-0033
==================

Privilege escalation in AT_SECURE programs using OUTPUT_CHARSET
environment variable

The OUTPUT_CHARSET environment variable is not sanitized and is passed
to AT_SECURE programs in the GNU C Library versions from 2.2 to 2.44,
which may allow an attacker to pass a crafted value for the environment
variable, resulting in a privilege escalation.

The attacker must have access to influence the environment on the target
system to exploit this, and must also have access to execute standard
setuid programs on that system.

CVE-Id: CVE-2026-136270
Public-Date: 2026-12-08
Vulnerable-Commit: c90a2db6e0c4661091a9c5b1454a9beffc611e9e
(glibc-2.1.9000-385)
Fix-Commit: 360590d3b2339f1418e82806c334a3dffc7313e7 (2.45)
CVSS: CVSS:3.1/AV:L/AC:L/PR:L/UI:N/S:U/C:H/I:H/A:H - 7.8
Reported-By: ozgun kultekin, wakefield (wakefield.co)


GLIBC-SA-2026-0034
==================

Double free after allocation failure in regcomp and regexec

The regcomp and regexec functions in the GNU C Library version 2.3
onwards may read freed memory and free the same heap block twice when a
memory allocation fails while a regular expression is compiled or
matched.  This is similar in impact to CVE-2026-100290 but in a
different internal function.

CVE-Id: CVE-2026-145112
Public-Date: 2026-12-08
Vulnerable-Commit: ac3d553b8b5bcfbc7a13bd746966036422cf5275 (2.2.4-1065)
Reported-By: Tristan Madani
CVSS: CVSS:3.1/AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:N/A:L - 3.7


GLIBC-SA-2026-0035
==================

catopen: Directory traversal via the LANG environment variable

The catopen function in the GNU C Library version 2.0 and later accept
LANG environment variable entries that contain '/' or that are equal to
"..", unless the program is setuid or setgid (AT_SECURE).  An attacker
who can set LANG in the environment of a program that uses catopen can
make it load a message catalog (.mo file) from an arbitrary location in
the file system. A crafted .mo file can crash the program through
out-of-range offsets, or supply translations whose format directives do
not match the arguments passed by the program.  That causes undefined
behaviour in the printf family of functions and may allow arbitrary code
execution with the privileges of the program.  The safety of message
catalogs relies on them being installed in trusted, read-only locations,
and the directory traversal bypasses this.  This is similar in impact as
CVE-2026-84243.

CVE-Id: CVE-2026-146837
Public-Date: 2026-12-08
Vulnerable-Commit: a641835acd28fabf507c5a99d7805c694c2ec7e3 (1.09-573)
Reported-By: JangJeongwon (SESEC Lab, Chungnam National University)
CVSS: CVSS:3.1/AV:L/AC:H/PR:L/UI:N/S:U/C:H/I:H/A:H - 7.0


GLIBC-SA-2026-0036
==================

Potential buffer overflow in wcrtomb and wcsrtombs with the CP1255 charset

MB_CUR_MAX is incorrectly set to 1 for the CP1255 character set, due to
which calling wcrtomb or wcsrtombs with an input encoded this charset in
the GNU C Library version 2.0 to 2.44 may result in a buffer overflow
when the output buffer is calculated using MB_CUR_MAX.

This character set is only used by the yi_US locale.  The CP1258
character set also has the same issue, but is not supported by any
locale.

CVE-Id: CVE-2026-146838
Public-Date: 2026-12-08
Vulnerable-Commit: f5f52655ceb5152d79ca88db5293fa1136969303 (1.93-178)
Fix-Commit: 622b721b2376ca512bcc4e671c26f1de9555d9a8 (2.45)
Reported-By: Pádraig Brady
CVSS: CVSS:3.1/AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:H/A:H - 7.4


Notes:
======

Published advisories are available directly in the project git repository:
https://sourceware.org/git/?p=glibc.git;a=tree;f=advisories;hb=HEAD

```
