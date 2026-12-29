---
title: "Multiple terminal emulators: Kitty Graphics protocol size/existence oracle"
source: https://seclists.org/oss-sec/2026/q4/1381
source_host: seclists.org
clip_date: 2026-12-30T02:20:56+08:00
trace_id: aa656ef1-6367-4fa2-bfd2-18bd996ed0fd
content_hash: 21fe2c6ca8b1ed2664c963c9351580ff0dd4a33d6bba27e483d76377b8e3836c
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
notion_page_id: 44575244-d011-815e-868f-f6a18c4c091a
ioc: null
---

## oss-sec mailing list archives

## Multiple terminal emulators: Kitty Graphics protocol size/existence oracle

* * *

*From*: Ryan Castellucci <secure () ryanc org>  
*Date*: Tue, 29 Dec 2026 12:22:44 +0000  

* * *

Multiple terminal emulators implement the kitty graphics protocol. The file-based image display option has a design error that allows it to be used as a file existence/size oracle. I have built a service that demonstrates this via SSH.

```
`ssh hoopsnake.rya.nc`

A sample report for kitty 0.48.2:

https://hoopsnake.rya.nc/r/Lqp9gNP9rRn5/#Knq5wpJKRC2hnjxxCf
```

This also is confirmed to work on wezterm, ghostty, and the latest version of kitty compiled from source. The implementations vary in severity of the leak - more recent versions of kitty check a denylist both before and and after resolving symlinks, which prevents hardware enumeration, but this does not prevent, for example, discovery of web browsing history via the error oracle. \*\*I recommend restricting support for kitty's graphics protocol to \`t=d\` only, returning \`EBADF:Failed to read image file\` for \`t=f\`, \`t=t\`, and \`t=s\` so compliant clients fall back to inline \`t=d\`.\*\*

**Attachment: [kitty_size.py](https://seclists.org/oss-sec/2026/q4/att-1381/kitty_size_py.bin)**  
*Description:*

**Attachment: [kitty_dump.py](https://seclists.org/oss-sec/2026/q4/att-1381/kitty_dump_py.bin)**  
*Description:*

**Attachment: [kitty_info_leak_github.pdf](https://seclists.org/oss-sec/2026/q4/att-1381/kitty_info_leak_github_pdf.bin)**  
*Description:*

**Attachment: [kitty_still_leaks_github.pdf](https://seclists.org/oss-sec/2026/q4/att-1381/kitty_still_leaks_github_pdf.bin)**  
*Description:*

* * *

### Current thread:

-   **Multiple terminal emulators: Kitty Graphics protocol size/existence oracle** *Ryan Castellucci (Dec 29)*
