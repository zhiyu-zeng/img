---
title: SSL Pinning Bypass
source: https://7heknight.github.io/pentest/ssl-pinning-bypass/
source_host: 7heknight.github.io
clip_date: 2026-12-03T10:38:53+08:00
trace_id: a6e07c71-d84c-4df6-ad62-d3b5703a981c
content_hash: 83bdb1581d0206fda66c889c50680145d8096bf3b8afa1a57e96cb169dfb9454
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
notion_page_id: 42b75244-d011-8169-816e-ca2abf762b3c
ioc: null
---

> Educational material only. The techniques below are documented for authorized penetration testing, security research and defensive understanding. Do not run any of this against systems you are not explicitly authorized to test.

> Part 6 of the [Android Pentest](https://7heknight.github.io/pentest/android-pentest-overview/) series.

Installing your CA gets the OS to trust your proxy. **Certificate pinning** defeats that anyway — the app only trusts a specific cert it ships with, so even a trusted MITM cert is rejected. You have to disable the pinning logic itself.

## Pick the right approach

| App type | Tool | Notes |
| --- | --- | --- |
| Standard Android (`OkHttp`, `TrustManagerImpl`) | **Objection** | Fastest; one command |
| Flutter / custom native TLS | **Frida** (`frida_ssl.js`) | BoringSSL pattern matching |
| Flutter, Frida fragile vs. engine | **ReFlutter** | Static repackaging fallback |

## Objection — the quick method

Objection is the fastest path for apps using standard Android SSL pinning. It does **not** cover Flutter or custom native pinning.

```bash
# Attach to the running app (USB)
objection -g <package.name> explore -q

# Inside the Objection REPL
android sslpinning disable
```

> 📌 **Objection over Wi-Fi.** Objection talks through Frida on port 27042. With ADB over Wi-Fi, forward the port first:
> 
> ```bash
> adb forward tcp:27042 tcp:27042
> ```
> 
> Then Objection behaves exactly as over USB.

## Frida — Flutter and native apps

For Flutter apps or custom native TLS verification, use [`frida_ssl.js`](https://7heknight.github.io/pentest/tools-and-scripts/). It patches BoringSSL’s `ssl_verify_peer_cert` at the native level using architecture-specific byte patterns (arm64, arm, x64), so it works even on stripped/custom binaries where symbol-based hooking fails.

```bash
frida -U -f <package.name> -l script/frida_ssl.js
```

> ⚠️ **If the Flutter bypass doesn’t work.** The BoringSSL byte pattern changes between Flutter engine versions. Check the warning at the top of `frida_ssl.js` and consult [NVISO’s troubleshooting guide](https://github.com/nicholascw/disable-flutter-tls-verification#warning-what-if-this-script-doesnt-work) for updated patterns. The script retries the memory scan after ~20s before giving up.

## ReFlutter — static fallback

When the runtime patch is fragile against a particular Flutter engine, [ReFlutter](https://github.com/nicholascw/reflutter) re-packages the app with a modified engine — no Frida at runtime. The full repackaging steps are in [Certificate Injection — Android 14+](https://7heknight.github.io/pentest/cert-injection-android14/#flutter-apps--reflutter-alternative).

## Order of operations

A common mistake is bypassing pinning before the OS trusts your CA at all. The correct sequence:

```text
1. Install proxy CA            → /pentest/cert-injection-pre14/  (or android14)
2. Bypass root detection       → /pentest/root-detection-bypass/
3. Bypass SSL pinning          → this page
4. Route traffic to the proxy  → /pentest/traffic-interception/
```

## See also

-   Previous: [Root Detection Bypass](https://7heknight.github.io/pentest/root-detection-bypass/)
-   Next: [Traffic Interception](https://7heknight.github.io/pentest/traffic-interception/)
-   [Tools & Scripts](https://7heknight.github.io/pentest/tools-and-scripts/) — the BoringSSL patcher internals
