---
title: ADB & Frida Setup
source: https://7heknight.github.io/pentest/adb-frida-setup/
source_host: 7heknight.github.io
clip_date: 2026-12-03T10:32:34+08:00
trace_id: cfa55231-b90e-4699-8fc1-ca6de93f7426
content_hash: 95316a2e5eb709ed5c6abf3bce840ff5ea07418d48d507812467d5f3e220bd06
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
notion_page_id: 42b75244-d011-81d4-836d-cb7d3d312cfe
ioc: null
---

> Educational material only. The techniques below are documented for authorized penetration testing, security research and defensive understanding. Do not run any of this against systems you are not explicitly authorized to test.

> Part 2 of the [Android Pentest](https://7heknight.github.io/pentest/android-pentest-overview/) series. This is the boring-but-critical groundwork — get it wrong and every later technique fails in confusing ways.

Before you can inject a certificate or hook a function, you need a working ADB connection and a running Frida server that **exactly matches** your host. This part covers that foundation.

## Prerequisites

Tools on your host machine:

| Tool | Check | Notes |
| --- | --- | --- |
| `adb` | `adb version` | Android SDK Platform-Tools (use the latest) |
| `frida` | `frida --version` | Python package — install below |
| `objection` | `objection --version` | Built on top of Frida |
| `openssl` | `openssl version` | For certificate conversion (later parts) |

On the device:

-   **Root access** (Magisk, SuperSU, or an `eng` / `userdebug` build)
-   **frida-server** matching both your Frida host version *and* the device architecture (ARM, ARM64, x86, x86_64)

> ⚠️ **Version mismatch is the #1 cause of Frida failures.** Always match frida-server to `frida --version` on your host. Grab the exact release from [Frida’s GitHub releases](https://github.com/frida/frida/releases).

## Check device architecture

You need this to download the correct frida-server binary.

```bash
adb shell getprop ro.product.cpu.abi
```

Inside an `adb shell` session you can also list every supported ABI:

```bash
getprop ro.product.cpu.abilist
```

This returns something like `arm64-v8a,armeabi-v7a,armeabi`. The **first entry** is the primary architecture — use that when downloading frida-server. Common results: `arm64-v8a` (most modern devices), `x86_64` (emulators), `armeabi-v7a` (older 32-bit devices).

## ADB over Wi-Fi

Useful when USB is inconvenient or the device is across the room. Both device and host must be on the same network.

```bash
# 1. With USB still connected, switch ADB to TCP mode
adb tcpip 5555

# 2. Disconnect USB, then connect over Wi-Fi
adb connect <DEVICE_IP>:5555
```

> 📌 **Edge case.** Some devices reset to USB mode after a reboot — re-run `adb tcpip` with the cable connected. With multiple devices attached, target a specific one with `adb -s <serial>`.

## Port forwarding

Port forwarding maps a local TCP port to a port on the device. This is essential for Frida and Objection over USB.

```bash
# Forward Frida's default port
adb forward tcp:27042 tcp:27042

# Verify the forward is active
adb forward --list
```

## Install Frida tools on the host

```bash
pip install frida-tools objection
```

> ⚠️ **Common mistake.** The PyPI package is `frida-tools`, not `frida` alone. Installing just `frida` gives you the bindings without the CLI tools (`frida`, `frida-ps`, `frida-ls-devices`). `objection` depends on `frida-tools` and pulls it in automatically.

## Run frida-server on the device

Download the matching frida-server from [GitHub releases](https://github.com/frida/frida/releases), push it, and run:

```bash
adb push frida-server-<version>-android-<arch> /data/local/tmp/frida-server
adb shell chmod +x /data/local/tmp/frida-server
adb shell /data/local/tmp/frida-server &
```

Verify it’s running:

```bash
frida-ps -U
```

A list of processes means you’re good. Nothing? The frida-server version almost certainly doesn’t match your host version exactly.

## Frida over Wi-Fi

You can run frida-server listening on a network interface instead of USB:

```bash
# On device (adb shell)
./data/local/tmp/frida-server -l 0.0.0.0:8877 &
```

Then connect from the host with `-H`:

```bash
frida -H <DEVICE_IP>:8877 -f <package.name> -l script.js
```

> ⚠️ **Security warning.** Binding frida-server to `0.0.0.0` exposes it to the entire network. Only do this on isolated test networks. For production-adjacent environments, bind to `127.0.0.1` and use `adb forward` instead.

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `frida-ps -U` shows nothing | frida-server not running or version mismatch | Re-check architecture and version; restart frida-server |
| Objection can’t connect | Port 27042 not forwarded | `adb forward tcp:27042 tcp:27042` |
| `adb tcpip` rejected | Charge-only USB mode or ADB not authorized | Enable USB debugging; accept the RSA prompt on device |
| App crashes on launch with Frida | Script error or incompatible hook | Use `-f` (spawn) not `-F` (attach); read the stack trace |

## See also

-   Previous: [The Android CA Trust Store Across Versions](https://7heknight.github.io/pentest/android-trust-store-model/)
-   Next: [Certificate Injection — Android < 14](https://7heknight.github.io/pentest/cert-injection-pre14/)
-   [Tools & Scripts](https://7heknight.github.io/pentest/tools-and-scripts/)
