---
title: OpenWrt uhttpd Root RCE via ubus List (GHSA-788h-w5m4-j5xv)
source: https://blog.ostorlab.co/openwrt-uhttpd-ubus-list-rce-ghsa-788h-w5m4-j5xv.html
source_host: blog.ostorlab.co
clip_date: 2026-12-24T01:16:11+08:00
trace_id: 8fc0274b-9866-4b37-a834-bd3fb4ee0573
content_hash: cf2e8fa2248423f89fef350bfd1f5f4f40a87a6760e825c2e640e4263add9205
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43f75244-d011-81dc-988b-e7ae8578adbb
ioc:
  cves: []
  cwes: []
  hashes:
    - 7e64e8bad2415cec0a6d9770ec379db54273c7a7
  domains: []
  tools: []
  techniques: []
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/30ffec29ef88d3b5.png)

## TL;DR

-   A heap overflow in the ubus JSON-RPC `list` handler of OpenWrt's uhttpd web server lets an unauthenticated client corrupt memory. The OpenWrt project published advisory GHSA-788h-w5m4-j5xv on 2026-12-13.
-   Every OpenWrt release since 2013 that ships `uhttpd-mod-ubus` is affected. LuCI, the default web interface, pulls the package in; the attacker needs access to the LAN or to another network allowed to reach the web interface.
-   The advisory rates the flaw Critical, CVSS v3.1 9.8. The reporter demonstrated commands running as root on OpenWrt 25.12.6. No public exploit code or real-world exploitation is reported, no CVE is assigned, and the flaw is not in CISA KEV as of 2026-12-22.
-   Upgrade to OpenWrt 25.12.7. "How do I fix it?" gives the upgrade commands, the package-only path and the workarounds for devices that cannot be flashed yet.

## Am I affected?

You are exposed if the device runs an affected OpenWrt release and an attacker can reach the uhttpd listener that serves LuCI. The default firewall blocks the web interface from the WAN, so the practical path is the LAN, a guest network, a VPN or a port forward someone added.

-   The device runs OpenWrt 25.12.6 or earlier, or a snapshot built before 2026-11-06.
-   The `uhttpd-mod-ubus` package is installed and the `/ubus` endpoint is enabled. LuCI depends on it, so a default LuCI installation has it.
-   The attacker can reach the HTTP or HTTPS listener. On the default configuration that means the LAN or another network allowed to reach the device.

The affected code dates back to 2013, so the older, end-of-life branches are affected too. The `openwrt-24.10` branch still points its uhttpd package at the pre-fix source version `7e64e8bad2415cec0a6d9770ec379db54273c7a7` when checked on 2026-12-22. OpenWrt 24.10 reached end of life on 2026-09-30, and no fixed 24.10 release is listed.

| Branch | Affected versions | Fixed version |
| --- | --- | --- |
| OpenWrt 25.12.x | 25.12.0 to 25.12.6 | 25.12.7 |
| OpenWrt snapshot | builds before 2026-11-06 | snapshot from 2026-11-06 |
| OpenWrt 24.10.x and older | every release that ships `uhttpd-mod-ubus` | no fixed release; upgrade to 25.12.7 |

Read the running release and the installed packages. OpenWrt 25.12 images ship the `apk` package manager; 24.10 and older use `opkg`.

```
cat /etc/openwrt_release
apk info -e uhttpd uhttpd-mod-ubus
apk info -v uhttpd uhttpd-mod-ubus
opkg list-installed 2>/dev/null | grep -E '^uhttpd'
```

The fixed uhttpd package is `2026.11.05~93b05e0b`. A build that reports an earlier package version is affected even when the release number looks current.

Check which addresses the web server listens on and whether the ubus endpoint is enabled.

```
uci get uhttpd.main.listen_http
uci get uhttpd.main.listen_https
uci get uhttpd.main.ubus_prefix
netstat -ltn | grep -E ':(80|443)[[:space:]]'
```

An `ubus_prefix` value of `/ubus` means the endpoint is enabled. Empty output from the `uci get` commands means the option is unset. The `netstat` output shows whether the listener is bound to `0.0.0.0`, `[::]` or a management address.

## How do I fix it?

Upgrade to OpenWrt 25.12.7. The release fixes the uhttpd package and ships it in the installable image. The supported path is a full sysupgrade, because the release also fixes dnsmasq, odhcpd, hostapd, procd and other packages enabled by default.

1.  If the image has the OpenWrt upgrade tool, run it and keep the configuration:

```
owut upgrade
```

1.  Otherwise, download the 25.12.7 image for the exact device model from the OpenWrt firmware selector and flash it. Back up the configuration first, then run the command on the device with the downloaded file:

```
sysupgrade -v /tmp/openwrt-25.12.7-<target>-<profile>-sysupgrade.bin
```

1.  If a full flash is not possible yet, update the two uhttpd packages from the 25.12 feed and confirm that the fixed version is installed:

```
apk update
apk upgrade uhttpd uhttpd-mod-ubus
apk info -v uhttpd uhttpd-mod-ubus
```

On a 24.10 or older image, use `opkg update` and `opkg upgrade uhttpd uhttpd-mod-ubus` instead. The 24.10 feed does not carry the fix on the checked branch, so a full upgrade to 25.12.7 is the only fixed path for those devices.

If you cannot upgrade, three workarounds reduce exposure. None of them fixes the bug.

1.  Allow the web interface only from trusted hosts. Add a firewall rule that drops TCP 80 and 443 from untrusted zones, or bind the listener to a management address:

```
uci set uhttpd.main.listen_http='192.0.2.10:80'
uci set uhttpd.main.listen_https='192.0.2.10:443'
uci commit uhttpd
service uhttpd restart
```

Replace `192.0.2.10` with the management address. This does not stop an attacker who is already on the trusted network.

1.  Remove the `ubus_prefix` option from `/etc/config/uhttpd` to disable the `/ubus` endpoint:

```
uci delete uhttpd.main.ubus_prefix
uci commit uhttpd
service uhttpd restart
```

LuCI does not work without the endpoint, so the web interface stops working and this is only for devices managed some other way.

1.  Stop and disable uhttpd, and manage the device over SSH:

```
service uhttpd stop
service uhttpd disable
```

This removes the web interface entirely. It does not remove another copy of uhttpd started by a package or a container.

## What is the root cause?

The `list` method of the ubus JSON-RPC endpoint opens a blob table for every signature method of every object it returns. It closes each table without checking whether the open succeeded. Blob attributes have a 24-bit length field, so the response cannot grow beyond 16 MiB. At that limit the open returns `NULL`, and the close treats the `NULL` cookie as an offset into the buffer.

The vulnerable function is `uh_ubus_list_cb()` in `ubus.c`, in the pre-fix tree at commit `8791d39` (the parent of the fix). The relevant part is lines 602 to 656.

```rust
static void uh_ubus_list_cb(struct ubus_context *ctx, struct ubus_object_data *obj, void *priv)
{
    struct blob_attr *sig, *attr;
    struct list_data *data = priv;
    int rem, rem2;
    void *t, *o=NULL;

    if (!data->verbose) {
        blobmsg_add_string(data->buf, NULL, obj->path);
        return;
    }

    if (!obj->signature)
        return;

    if (data->add_object) {
        o = blobmsg_open_table(data->buf, obj->path);
        if (!o)
            return;
    }

    blob_for_each_attr(sig, obj->signature, rem) {
        t = blobmsg_open_table(data->buf, blobmsg_name(sig));
        rem2 = blobmsg_data_len(sig);
        __blob_for_each_attr(attr, blobmsg_data(sig), rem2) {
            /* ... maps each signature type to a string ... */
        }
        blobmsg_close_table(data->buf, t);
    }

    if (data->add_object)
        blobmsg_close_table(data->buf, o);
}
```

`t` is the cookie returned by `blobmsg_open_table()`. The function never checks it before line 651, where `blobmsg_close_table()` receives it. libubox encodes a failed open as `NULL`. The close path computes `(char *)buf->buf - BLOB_COOKIE`, a pointer before the start of the buffer. `blob_nest_end()` then reads and writes the nested-table header through it, which is the heap corruption.

The response is assembled across repeated lookups. `uh_ubus_send_list()` parses the JSON-RPC `params` array, calls `ubus_lookup()` once for each string, and appends every result to the same `data.buf`. Nothing limits the number of paths, removes duplicates or checks the accumulated length. A request that names the same object path many times therefore adds the same signature tables again and again until the blob reaches the 24-bit limit.

The same unchecked-cookie pattern appears in the other response builders, which is why the fix also checks the cookies in `uh_ubus_request_cb()` and `uh_ubus_json_rpc_error()`. The `list` path is the one an unauthenticated caller can drive without a session.

## How is it exploited?

1.  The attacker reaches the uhttpd HTTP or HTTPS listener from the LAN or another allowed network.
2.  The attacker sends a JSON-RPC POST to `/ubus` whose `method` is `list` and whose `params` array contains the same object path many times. The public fix commit gives the request shape as `{"jsonrpc":"2.0","method":"list","params":["*","*", ...]}`.
3.  uhttpd calls `ubus_lookup()` for each path. Each lookup returns the same objects, and `uh_ubus_list_cb()` appends their signature tables to one response blob.
4.  The blob approaches `BLOB_ATTR_LEN_MASK`, the 24-bit limit of 16 MiB. The next `blobmsg_open_table()` fails and returns `NULL`.
5.  `blobmsg_close_table()` is called with that `NULL` cookie. `blob_nest_end()` reads and writes through a pointer before the buffer, corrupting the blob header and the heap around it.
6.  The reporter shaped the corrupted header into command execution as root on OpenWrt 25.12.6 for the `armsr/armv8` target. The advisory says the exploit depends on that build's heap layout and that other builds and architectures should be considered exploitable.

No public exploit program is linked. The advisory states that the reporter demonstrated the root command execution, and the fix's regression test reproduces the crash on the unpatched build. Treat the demonstration as a working exploit against that target, not as a generic one-click tool.

## How does the attack flow?

An unauthenticated client on the LAN sends a `list` request with repeated object paths. The response grows until a blob table cannot be opened. The unchecked close corrupts the heap, and the reporter turned that corruption into root command execution.

## What can an attacker do?

An attacker who reaches the endpoint can crash uhttpd at minimum, and the reporter demonstrated command execution as root on one supported target. The root outcome gives control of the device: the attacker can read and change the configuration, reach the LAN behind it, and use the device as a foothold.

The exposure needs all of these conditions.

-   Network access to the uhttpd listener.
-   The `uhttpd-mod-ubus` package and an enabled `/ubus` endpoint.
-   A request that fits the 64 KiB POST limit but repeats enough paths to exhaust the response blob.

No account or session is needed. The default firewall blocks the WAN, so the attacker needs the LAN, a guest network, a VPN or a port forward.

The advisory does not claim that every architecture is exploitable. It says the reporter's exploit depends on the heap layout of the `armsr/armv8` build and that other builds and architectures should be considered exploitable. A crash is the demonstrated minimum on an untested build; root is demonstrated on the reporter's target.

## Why does the fix work?

The fix checks every nesting cookie, stops encoding once the response passes a 2 MiB cap, removes duplicate paths and limits a request to 512 paths. It also bounds the pending output of a JSON-RPC batch. Each change removes a way to reach the 16 MiB limit with a valid cookie.

```haskell
void *t, *o=NULL;

+   if (data->failed || blob_pad_len(data->buf->head) > UH_UBUS_MAX_LIST_SIZE) {
+       data->failed = true;
+       return;
+   }
+
@@
    blob_for_each_attr(sig, obj->signature, rem) {
        t = blobmsg_open_table(data->buf, blobmsg_name(sig));
+       if (!t) {
+           data->failed = true;
+           break;
+       }
+
        rem2 = blobmsg_data_len(sig);
@@
        blobmsg_close_table(data->buf, t);
    }

-   if (data->add_object)
+   if (data->add_object && o)
        blobmsg_close_table(data->buf, o);
 }
```

The new guard at the top of the callback is the important one. Once `data->failed` is set, or the blob passes `UH_UBUS_MAX_LIST_SIZE` (2 MiB), the callback returns without opening another table. The 2 MiB cap is lower than the 16 MiB limit, so a normal response never reaches the failing allocation. The `if (!t)` check and the `&& o` check close the remaining `NULL` paths.

`uh_ubus_send_list()` also deduplicates paths and rejects more than 512, so a request cannot multiply the same signature list indefinitely. The JSON-RPC batch path holds back the next element while more than 256 KiB is queued for a client that is not reading. That closes the separate memory-growth path in a batch.

The fix is complete for the `list` path. It also adds the missing checks to the `call` and error response builders, so the same failed-open pattern cannot be reached there either.

## How do I check if I was compromised?

No indicators of compromise are published for this flaw. A request that failed before the corruption stage may leave no trace, and uhttpd does not log every request by default.

-   Check for uhttpd restarts and crashes. A process that dies in `blob_nest_end()` is the failure mode the patch's regression test reproduces:

```
logread | grep -i -E 'uhttpd|segfault|fatal signal'
dmesg | grep -i -E 'uhttpd|blob_nest_end'
```

-   If a reverse proxy or firewall in front of LuCI logs request bodies or sizes, look for POSTs to `/ubus` close to the 64 KiB body limit whose JSON contains `"method":"list"` and a long `params` array.
-   On a fixed build, an oversized list is refused with HTTP 500 `Response Too Large` for the unparameterized GET list. A POST gets JSON-RPC error `-32603` instead. Seeing either in logs is a blocked attempt worth investigating, not proof of compromise.
-   Treat a device that restarted uhttpd unexpectedly, or that shows new firewall, DHCP or package changes, as a lead. The advisory publishes no file names, hashes or network indicators to match.

## Timeline

![Fix authored on 2026-11-05, snapshot builds fixed the next day, advisory published on 2026-12-13 and OpenWrt 25.12.7 released on 2026-12-21](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2c083e70eb6c71f.svg "Figure 1: From fix to fixed release in 46 days. Source: uhttpd commit 93b05e0, GHSA-788h-w5m4-j5xv and the OpenWrt 25.12.7 announcement, checked December 22, 2026")

Figure 1: From fix to fixed release in 46 days. Source: uhttpd commit 93b05e0, GHSA-788h-w5m4-j5xv and the OpenWrt 25.12.7 announcement, checked December 22, 2026

-   2013: the affected `list` handler code is introduced in uhttpd.
-   2026-11-05: the fix commit `93b05e0` is authored.
-   2026-11-06: OpenWrt snapshot builds include the fix.
-   2026-12-13: advisory GHSA-788h-w5m4-j5xv is published.
-   2026-12-21: OpenWrt 25.12.7 is announced with the fixed package.

## FAQ

### Is there a CVE for this flaw?

No. The OpenWrt advisory is a GitHub Security Advisory, GHSA-788h-w5m4-j5xv, and the project says CVE numbers were requested but not assigned when the advisory was published. Use the GHSA ID until a CVE appears.

### Can it be exploited from the internet?

By default, no. The OpenWrt firewall blocks the uhttpd listener from the WAN, so an attacker needs the LAN, a guest network, a VPN or a port forward that exposes the web interface. A device with LuCI exposed to the internet is directly reachable.

### Which releases are affected?

Every OpenWrt release since 2013 that ships `uhttpd-mod-ubus`, which includes the default LuCI installation. OpenWrt 25.12.6 and earlier are affected; 25.12.7 is fixed. The 24.10 branch is end-of-life and still carries the pre-fix source, so it has no fixed release.

### Is there a public exploit?

No public exploit program is linked. The reporter demonstrated commands running as root on OpenWrt 25.12.6 for `armsr/armv8`, and the advisory says other builds should be considered exploitable. A crash is the minimum outcome on an untested build.

### Is it in CISA KEV?

No. The flaw has no CVE, so it cannot be in the Known Exploited Vulnerabilities catalog. The catalog was at version 2026.12.18 when checked on 2026-12-22, and no in-the-wild exploitation is reported for this issue.

### Does the package-only upgrade fix it?

The fixed package is `2026.11.05~93b05e0b`, shipped in 25.12.7. A package upgrade from the 25.12 feed fixes uhttpd if the feed carries that version. A full upgrade to 25.12.7 also fixes the other packages in the same service release.

## References

-   OpenWrt advisory GHSA-788h-w5m4-j5xv (checked December 22, 2026): https://github.com/openwrt/uhttpd/security/advisories/GHSA-788h-w5m4-j5xv
-   uhttpd fix commit 93b05e0 (checked December 22, 2026): https://github.com/openwrt/uhttpd/commit/93b05e0b65d91c23c5aa8fdde378df1f174ec71d
-   Vulnerable `ubus.c` at commit 8791d39 (checked December 22, 2026): https://github.com/openwrt/uhttpd/blob/8791d39/ubus.c
-   OpenWrt main commit 955b582a66 (checked December 22, 2026): https://github.com/openwrt/openwrt/commit/955b582a660c651197fbda3eb2142ffdf0e0c5df
-   OpenWrt 25.12 commit d4cb702258 (checked December 22, 2026): https://github.com/openwrt/openwrt/commit/d4cb7022585390564196f9849b2f5d10aba006e9
-   OpenWrt 25.12.7 announcement, forwarded to oss-security on 2026-12-21 (checked December 22, 2026): https://www.openwall.com/lists/oss-security/2026/12/21/1
-   OpenWrt release support dates, endoflife.date (checked December 22, 2026): https://endoflife.date/openwrt
-   CISA Known Exploited Vulnerabilities catalog, version 2026.12.18 (checked December 22, 2026): https://www.cisa.gov/known-exploited-vulnerabilities-catalog
