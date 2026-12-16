---
title: frida.re
source: https://frida.re/news/2026/12/16/frida-17-32-1-released/
source_host: frida.re
clip_date: 2026-12-17T00:13:31+08:00
trace_id: df933089-1d86-4968-bb1e-fcb4876b98b1
content_hash: 05b4e6b3e17fd68449e35b94477f49468a31bc8405b579ef680c2b323046c7ca
status: synced
tags: []
series: null
feed_source: Frida Releases
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8146-acfb-e0ef600ab303
ioc: null
---

## Frida 17.32.1 Released

release

A quick follow-up to 17.32.0, where *Java.use()* broke on the platforms that had CModule move to [CFabric](https://github.com/lasarux/cfabric). If you are on 17.32.0 and use the Java bridge, this is the release to grab.

## Java bridge

Our Java bridge uses a CModule to build its model of each class, and it compiles that the first time you call *Java.use()*. On 17.32.0 that failed on x86_64 and arm64. [@Tom168741](https://github.com/Tom168741) reported it on Android, and [@mrmacete](https://twitter.com/bezjaje) ran into it too and brought it to our attention:

```bash
compilation failed: module.c:431: cannot take address of non-memory expression
```

The line in question calls *g_array_append_val()*, a GLib macro that expands to *&(v)*, which takes the address of an operand in parentheses. CFabric only looked for the form without parentheses when working out which locals need to live in memory. So it kept our local in a register, and then refused to take its address.

This had already been fixed upstream, as SQLite’s amalgamation trips over the same thing, so we pulled in the latest CFabric. Any CModule of your own that uses *g_array_append_val()*, or takes the address of a local that way, was hit by this too. Thanks to both of you!

## More from CFabric

The update brings a few other fixes that matter to CModule. A ternary such as *d? a / d: 7* used to compute both sides before picking one, so on x86_64 it crashed with a division by zero whenever *d* was zero. The division now only runs when its side is chosen. Comparisons involving NaN come out right on x86_64, a ternary that picks between two structs keeps its type, and array declarators in parentheses, like *const char \* (names\[\])*, are accepted.

Enjoy!

### Changelog

-   cfabric: Accept the address of a parenthesized operand, *&(x)*, fixing *Java.use()* on x86_64 and arm64. Thanks for reporting, [@Tom168741](https://github.com/Tom168741) and [@mrmacete](https://twitter.com/bezjaje)!
-   cfabric: Accept parenthesized array declarators.
-   cfabric: Don’t evaluate a division in a ternary whose condition rules it out.
-   cfabric: Handle unordered floating-point comparisons on x86_64, and keep their meaning when a branch is inverted.
-   cfabric: Preserve aggregate types in branching ternaries.
-   cfabric: Keep a local in memory when a pointer into its object escapes.
-   cfabric: Support atomic add on x86_64.
-   cfabric: Turn a multiplication by a loop counter into an addition.
-   cmodule: Cover address-of on parenthesized operands in the test-suite.
