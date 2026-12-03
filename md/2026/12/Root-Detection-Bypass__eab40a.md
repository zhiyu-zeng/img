---
title: Root Detection Bypass
source: https://7heknight.github.io/pentest/root-detection-bypass/
source_host: 7heknight.github.io
clip_date: 2026-12-03T10:37:49+08:00
trace_id: d04ada38-e0cc-4d84-9f6c-a8963febb027
content_hash: 7dba744d695fc9d4b3c0d08010b8a06c0c976e75785026f1db6d49fee3fc9114
status: synced
tags: []
series: null
feed_source: 7heKnight·漏洞研究/Android
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42b75244-d011-8162-8593-d3c8b8cf85a4
ioc: null
---

> Educational material only. The techniques below are documented for authorized penetration testing, security research and defensive understanding. Do not run any of this against systems you are not explicitly authorized to test.

> Part 5 of the [Android Pentest](https://7heknight.github.io/pentest/android-pentest-overview/) series.

Many apps probe for root indicators at startup and refuse to run (or silently disable functionality) if they find any. To test such an app you have to make those probes lie. The [`frida_ssl.js`](https://7heknight.github.io/pentest/tools-and-scripts/) script handles the common detection families.

## Detection vectors and how they’re defeated

| Vector | What the app does | The bypass |
| --- | --- | --- |
| **Package-based** | Queries `PackageManager` for known root apps | Spoof `getPackageInfo` for Magisk, SuperSU, KingoRoot, etc. |
| **Binary-based** | Checks `java.io.File` for `su`, `busybox`, `magisk` | Hook `File.exists()` to return `false` for those paths |
| **Property-based** | Reads `ro.build.selinux`, `ro.debuggable`, `ro.secure` | Override `SystemProperties.get()` with safe values |
| **Command execution** | Runs `which su`, `id`, `getprop` via `Runtime.exec` | Rewrite root-probe commands to harmless ones |
| **Native layer** | Same checks from C via `libc` | Hook `fopen` / `system` in `libc.so` |

The key insight: Java-layer hooks won’t catch native checks and vice versa. A robust bypass covers **both layers**, which is why the script hooks `libc.so` in addition to the Java APIs.

## Running it

```bash
# Spawn the target app with root bypass active
frida -U -f <package.name> -l script/frida_ssl.js
```

> 📌 **Use `-f` (spawn), not `-F` (attach).** Attaching to an already-running process means the root checks have likely already fired during startup. Spawning lets Frida install every hook *before* the app’s `onCreate()` runs.

A community alternative if you just need a quick check:

```bash
frida -U --codeshare dzonerzy/fridantiroot -f <package.name>
```

## When it doesn’t work

Apps occasionally use an uncommon detection method the script doesn’t cover yet. Watch the Frida console for unhandled checks (the script logs what it intercepts), then extend the relevant hook. The most common gap is the `exec` -family of native calls (`execl`, `execv`, …) used to shell out to `su` — covered in the [Tools & Scripts](https://7heknight.github.io/pentest/tools-and-scripts/#completing-the-exec-family-hooks) part, which documents the added `execve` / `execvp` coverage.

> ⚠️ Some apps combine root detection with **SSL pinning**. Bypassing root alone won’t reveal traffic — you’ll also need [SSL pinning bypass](https://7heknight.github.io/pentest/ssl-pinning-bypass/).

## See also

-   Previous: [Certificate Injection — Android 14+](https://7heknight.github.io/pentest/cert-injection-android14/)
-   Next: [SSL Pinning Bypass](https://7heknight.github.io/pentest/ssl-pinning-bypass/)
-   [Tools & Scripts](https://7heknight.github.io/pentest/tools-and-scripts/) — the full `frida_ssl.js` hook list
