---
title: much TLS about nothing - a glibc ld.so PT_TLS overflow
source: https://ret2p.lt/2026/09/05/much-tls-about-nothing.html
source_host: ret2p.lt
clip_date: 2026-12-07T10:35:41+08:00
trace_id: c2990ff0-3fed-48b1-8da0-f9a0386328e4
content_hash: 6e77b3ca8bcec3db7f636507dd22190134c6934e4fdc39edbcd54565852390c1
status: synced
tags: []
series: null
feed_source: ret2p·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42f75244-d011-812f-ba5c-ca65a0254bd1
ioc: null
---

## Preface

Every ELF loader has to trust the file it’s loading a little. It has to parse the program headers *before* it knows anything about the object, so every field in that header is input, and every input is a chance to be wrong. glibc’s `ld.so` is old, heavily audited, and full of hardening — and it still stores two fields of the `PT_TLS` program header verbatim without ever checking their relationship to each other.

This is the story of `p_filesz > p_memsz`: one missing comparison in `elf/dl-load.c`, present in every glibc I looked at including 2.42 and current master, that turns a `dlopen` ‘d DSO’s own TLS initialization image into a fully attacker-controlled overflow — heap or TCB-adjacent, your pick — and from the heap variant, a reliable control-flow hijack with ASLR on. 100% success across 70 runs. Not a brute force, not a race. A copy the loader performs for you, with your length and your bytes.

I’m calling it LOLAUDIT. There is no CVE yet, and as of this writing no upstream fix that I can verify. Details below are already with the glibc maintainers (and have been…) under coordinated disclosure; PoC is below still.:).
