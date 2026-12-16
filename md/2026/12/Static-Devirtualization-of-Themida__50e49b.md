---
title: Static Devirtualization of Themida
source: https://nac-l.github.io/2026/05/09/static-devirtualization-of-themida.html
source_host: nac-l.github.io
clip_date: 2026-12-16T10:41:52+08:00
trace_id: 84d7eab2-c606-4b62-a214-39b7993c7b39
content_hash: 0ed9985ec1b0444927a9a09ce8acbe0cb99d0a41d7586b9010e88ef6861d3b16
status: synced
tags: []
series: null
feed_source: Naci·二进制逆向/反虚拟化
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-81b3-8233-da79270627ba
ioc: null
---

I co-authored a new article with [IDontCode](https://aftermathlabs.net/authors/idontcode/) on the Aftermath Labs blog:

### Static Devirtualization of Themida

The article demonstrates devirtualization of CodeVirtualizer/Themida protected code. The techniques apply to pretty much every virtual machine based obfuscator (VMProtect, VxLang, EagleVM, …), requiring only minor modifications for each.

It covers:

-   **Guided symbolic evaluation:** lifting native instructions into an IR and concretizing control flow as optimizations resolve unknown branch destinations, starting with a concrete stack pointer.
-   **A small set of optimizations running to convergence:** constant promotion and memory modeling, constant folding, dead store elimination, instruction combination and branch folding are enough to collapse the VM scaffolding.
-   **VM-specific parts:** VMEXIT classification by stack displacement, tracking the virtual instruction pointer to recognize loops, and Themida’s VJCC handler.
-   **Lowering back to native code:** dead dependency analysis, stack pointer rewriting, and why avoiding register spills matters for reinsertion.

The original, virtualized and devirtualized binaries are available at [backengineering/themida-devirt](https://github.com/backengineering/themida-devirt).

If you are new to the topic, my posts on [lifting](https://nac-l.github.io/2025/01/25/lifting_0.html) and [Mergen](https://github.com/NaC-L/Mergen) are a good starting point.

**[Read the full article on Aftermath Labs →](https://aftermathlabs.net/blog/09/05/2026/)**
