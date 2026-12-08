---
title: Don’t play TF2 community servers
source: https://mrbruh.com/tf2_disclosure/
source_host: mrbruh.com
clip_date: 2026-12-09T01:46:31+08:00
trace_id: 12c4ce9a-8896-421c-9b49-3d9ce13cf5af
content_hash: fde3507a05d34988ece339c5a2ae87796d4276ca9c2c997ec540ad63fd9400a0
status: synced
tags: []
series: null
feed_source: mrbruh·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43075244-d011-8111-af5b-c5e70161cf55
ioc: null
---

There has been a lot of chaos online recently regarding an RCE vulnerability affecting all Source 1 games. This was largely overblown and only affects Portal 2, which has since been patched.

![Steam news post for the Portal 2 update that shipped the fix](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/30b396f9da6f009a.avif)

This did however, prompt me to look into the Source engine (specifically TF2) and see if I could find any vulnerabilities in the code base.

It took me a couple of hours to find something, and then another couple of hours to fully weaponize it using an LLM, but I managed to get a reliable server -> client RCE. This also manages to bypass ASLR.

 Your browser does not support the video lmao

I am in the process of reporting this to Valve, but for the moment I would suggest only playing on Casual servers (avoid community servers). I would also suggest avoiding MVM servers for the moment.
