---
title: "[vim-security] security advisories for Vim"
source: https://seclists.org/oss-sec/2026/q4/1245
source_host: seclists.org
clip_date: 2026-12-19T08:01:20+08:00
trace_id: 5c14c975-1bed-45d4-a728-031146f56404
content_hash: e2c964864aadc5bbd43cbda76bd2672ea64c725cc102bb32eaa6dcf792c10779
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
notion_page_id: 43b75244-d011-8180-849d-f61940dcd34c
ioc:
  cves:
    - CVE-2026-154491
    - CVE-2026-155333
    - CVE-2026-155334
    - CVE-2026-155335
    - CVE-2026-155336
    - CVE-2026-155337
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## \[vim-security\] security advisories for Vim

* * *

*From*: Christian Brabandt <cb () 256bit org>  
*Date*: Fri, 18 Dec 2026 21:44:52 +0100  

* * *

```ruby
Hi,

The following vulnerabilities have been fixed in Vim patches 9.2.1540 - 9.2.1545,
all of those are of MEDIUM severity.

9.2.1540: CVE-2026-154491  Ex command execution via newline in tags file names in C omni-completion
  https://github.com/vim/vim/security/advisories/GHSA-hrrc-wp6p-3mc7

9.2.1541: CVE-2026-155334  out-of-bounds read in terminal OSC string handling
  https://github.com/vim/vim/security/advisories/GHSA-2x85-p3fc-4wmv

9.2.1542: CVE-2026-155335  out-of-bounds read via shared node reference in spell file
  https://github.com/vim/vim/security/advisories/GHSA-f3v7-jmv2-27hx

9.2.1543: CVE-2026-155336  out-of-bounds read and untrusted pointer dereference via spell file prefix tree
  https://github.com/vim/vim/security/advisories/GHSA-p5j4-cw3q-3rm2

9.2.1544: CVE-2026-155337  command injection via directory names in netrw menus
  https://github.com/vim/vim/security/advisories/GHSA-32ch-fj3c-5m5h

9.2.1545: CVE-2026-155333: command execution via directory name in Hare filetype detection
  https://github.com/vim/vim/security/advisories/GHSA-vm8h-xq7x-9f6x

Best,
Christian
-- 
Viele Menschen warten ihr Leben lang auf die Gelegenheit, auf ihre Art
gut zu sein.
                -- Friedrich Wilhelm Nietzsche

```

* * *

### Current thread:

-   **\[vim-security\] security advisories for Vim** *Christian Brabandt (Dec 18)*
