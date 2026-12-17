---
title: 【GitHub】2.2.2
source: https://github.com/LSPosed/LSPosed/releases/tag/v2.2.2
source_host: github.com
clip_date: 2026-12-17T08:07:57+08:00
trace_id: e9c0addd-6a78-472d-b5b5-57edcffa5cc7
content_hash: 479f9a4e3227cd374bfd36beaf0bd6f0586b9b10c758601d921f38e115cf35a6
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub·LSPosed Releases
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43975244-d011-8139-b255-d79c5061cf11
ioc: null
---

**新增**

-   支持在 Android 10 及以上版本通过注入处理 `dex2oat` 包装器

**改进**

-   加快钩子批量注册速度
-   重写 ELF 符号解析器，符号查找速度约为原来的 1.62 倍

**修复**

-   修复 Android 17 QPR3 上的若干兼容性问题
-   修复管理器在部分三星 One UI 设备上启动时可能崩溃的问题
-   修复部分 vivo 设备无法记录日志的问题
-   修复框架在软重启后可能无法正常工作的问题

* * *

**Added**

-   Added support for managing the `dex2oat` wrapper through injection on Android 10 and later

**Improved**

-   Sped up batch hook registration
-   Rewrote the ELF symbol parser, making symbol lookups about 1.62× as fast as before

**Fixed**

-   Fixed several compatibility issues on Android 17 QPR3
-   Fixed a crash that could occur when opening the manager on some Samsung devices running One UI
-   Fixed an issue that prevented LSPosed from recording logs on some vivo devices
-   Fixed an issue that could prevent the framework from working after a soft reboot
