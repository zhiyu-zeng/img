---
title: frida.re
source: https://frida.re/news/2026/11/30/frida-17-30-0-released/
source_host: frida.re
clip_date: 2026-12-04T18:02:18+08:00
trace_id: 1873017c-8538-4c43-a427-6db6a796a8d2
content_hash: ff6fefce8edbca3f5a9850e50aeb036cf37a78c0d21cca7fdcd8bac294dce028
status: synced
tags:
  - Frida
  - Hook
series: null
feed_source: Frida Releases
ai_summary: Frida 17.30.0 让 ELF 模块的导出查找严格限于模块自身定义，并修复了 Android 早期 Hook 时 linker 尚未完成链接、以及 Node.js 绑定截断小数的问题。 [网页剪藏](https://frida.re)
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42c75244-d011-81d8-8fac-e82f84318a89
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Frida 17.30.0 让 ELF 模块的导出查找严格限于模块自身定义，并修复了 Android 早期 Hook 时 linker 尚未完成链接、以及 Node.js 绑定截断小数的问题。 [网页剪藏](https://frida.re)
> 
> - **导出查找收紧：** ELF 平台上 `Module#findExportByName()` 不再通过 linker 句柄顺带命中依赖库的符号；仅当模块自身动态符号表定义该符号时，才接受落在模块范围外的地址。
> - **性能优化：** ELF 解析器改用 GNU/SysV 哈希表按名查动态符号，避免遍历表，且符号表只解析一次；C 侧对应接口为 `gum_elf_module_find_dynamic_symbol_by_name()`。
> - **Android 早期 Hook：** 不再对未完成链接的模块开句柄，改用模块自身动态符号表查导出，仅 IFUNC 与 TLS 符号仍需 linker；因此在 `onAdded` 内即可拿到导出。
> - **模块注册修正：** 以调试器视角的 `r_debug` 映射为准来跟踪模块，避免加载失败的库把依赖项残留在注册表中。
> - **小数传输：** Node.js 绑定不再把数字统一走整数转换（0.5 曾被截为 0），安全整数仍按整数发送，其余按 double；XPC 可用 `{ x: [Symbol('double'), 1], y: 0.5 }` 强制 double。

## Frida 17.30.0 Released

release

More work on modules, this time for ELF. Looking up an export of a module now only finds what that module itself defines, and on Android it works for a library the linker is still busy loading, which is exactly when a module observer wants to hook it. [@hsorbo](https://twitter.com/hsorbo) also fixed fractional numbers being truncated by the Node.js bindings, and added a way to send a number as a double over XPC.

## Exports stay local

On ELF platforms, *Module#findExportByName()* asked the dynamic linker, through a handle to the module. Such a lookup also searches the module’s dependencies, so asking a library for a symbol that one of its dependencies defines would find it there, and return an address outside the module. That is no longer the case: an address outside the module’s range is only accepted when the module’s own dynamic symbol table defines the symbol.

To make that check cheap, the ELF parser learned to look a dynamic symbol up by name through the module’s GNU or SysV hash table, rather than walking the table, and resolves the tables once rather than on each use. It is available as *gum_elf_module_find_dynamic_symbol_by_name()* for those using Gum from C.

## Android

Since 17.28.0, a hook attached from a module observer’s *onAdded* is live before the library gets to run. On Android that handler is called while the linker is still linking the library, and looking up an export meant asking the linker for a handle to it. Two changes deal with that. We no longer open a handle to a module that isn’t fully linked. And with Android’s own linker, exports are now looked up in the module’s dynamic symbol table, without a handle at all. Only IFUNC and TLS symbols, which need the linker to resolve them, still go through it. So *findExportByName()* inside *onAdded* gives you the export.

A library that failed to load could also leave its dependencies behind in the module registry. When a library pulls in a dependency and then turns out to be unlinkable, the linker unloads both, but we had already picked up the dependency from its list. Modules are now only tracked once they show up in the debugger’s view of loaded libraries, the *r_debug* map.

## Doubles

Håvard ran into two problems sending coordinates to a CoreDevice service. The first was in the Node.js bindings, where numbers always went through an integer conversion that truncates, so 0.5 silently became 0. Safe integers are still sent as integers, and everything else is now sent as a double.

The second is that a number that happens to be integral is marshaled as an integer, which the device rejects where it expects a double, such as a digitizer coordinate of exactly 0 or 1. There is now a type annotation to force it in XPC messages:

```javascript
{ x: [Symbol('double'), 1], y: 0.5 }
```

Thanks!

Enjoy!

### Changelog

-   elf: Keep export lookups local to the module.
-   elf-module: Look up dynamic symbols by hash, and resolve the dynamic symbol tables once.
-   android: Look up exports without a linker handle.
-   android: Don’t open modules still being linked.
-   android: Track modules through the *r_debug* map.
-   fruity: Add an XPC double type annotation. Thanks [@hsorbo](https://twitter.com/hsorbo)!
-   node: Marshal non-integer numbers as doubles. Thanks [@hsorbo](https://twitter.com/hsorbo)!
