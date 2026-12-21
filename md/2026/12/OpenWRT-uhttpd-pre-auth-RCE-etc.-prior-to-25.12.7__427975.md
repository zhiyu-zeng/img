---
title: "OpenWRT: uhttpd pre-auth RCE etc. prior to 25.12.7"
source: https://seclists.org/oss-sec/2026/q4/1257
source_host: seclists.org
clip_date: 2026-12-22T04:24:36+08:00
trace_id: c9f8b5a8-5048-45d9-ae24-2a5cd645e387
content_hash: a4bfdbd673db06acaa4d3f1c4f3552f0795875c1cc1dc3b9d0f8deac8615ed81
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-819f-9af7-d9537f2ff4df
ioc:
  cves:
    - CVE-2019-5101
    - CVE-2019-5102
    - CVE-2019-6111
    - CVE-2022-37434
    - CVE-2023-22496
    - CVE-2023-22497
    - CVE-2023-39810
    - CVE-2025-46394
    - CVE-2025-68187
    - CVE-2026-0799
    - CVE-2026-107493
    - CVE-2026-107494
    - CVE-2026-107496
    - CVE-2026-107891
    - CVE-2026-108119
    - CVE-2026-115488
    - CVE-2026-115489
    - CVE-2026-115490
    - CVE-2026-115491
    - CVE-2026-115493
    - CVE-2026-116375
    - CVE-2026-116462
    - CVE-2026-120666
    - CVE-2026-121482
    - CVE-2026-124709
    - CVE-2026-133730
    - CVE-2026-146431
    - CVE-2026-149676
    - CVE-2026-18238
    - CVE-2026-18313
    - CVE-2026-26157
    - CVE-2026-26158
    - CVE-2026-30874
    - CVE-2026-31911
    - CVE-2026-31912
    - CVE-2026-35190
    - CVE-2026-35385
    - CVE-2026-46433
    - CVE-2026-4891
    - CVE-2026-50582
    - CVE-2026-5720
    - CVE-2026-6244
    - CVE-2026-63379
    - CVE-2026-63381
    - CVE-2026-63382
    - CVE-2026-63383
    - CVE-2026-63384
    - CVE-2026-63385
    - CVE-2026-63387
    - CVE-2026-63388
    - CVE-2026-6554
    - CVE-2026-68330
    - CVE-2026-68356
    - CVE-2026-84785
    - CVE-2026-84786
    - CVE-2026-88822
    - CVE-2026-88823
    - CVE-2026-88833
    - CVE-2026-90469
    - CVE-2026-90470
    - CVE-2026-90475
    - CVE-2026-93006
    - CVE-2026-93007
    - CVE-2026-93008
    - CVE-2026-93009
    - CVE-2026-93011
    - CVE-2026-93776
    - CVE-2026-93777
    - CVE-2026-93831
    - CVE-2026-93833
    - CVE-2026-93835
    - CVE-2026-93842
    - CVE-2026-93843
    - CVE-2026-93844
    - CVE-2026-93845
    - CVE-2026-95691
    - CVE-2026-95692
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## OpenWRT: uhttpd pre-auth RCE etc. prior to 25.12.7

* * *

*From*: Valtteri Vuorikoski <vuori () notcom org>  
*Date*: Mon, 21 Dec 2026 10:44:30 +0200  

* * *

```sql
Forwarded from OpenWRT mailing lists. Includes pre-auth RCE in the management
web service (uhttpd), though by default requires LAN-side access to the device.

----- Forwarded message from Hauke Mehrtens <hauke () hauke-m de> -----

Date: Mon, 21 Dec 2026 03:17:41 +0100
From: Hauke Mehrtens <hauke () hauke-m de>
To: openwrt-announce () lists openwrt org,  OpenWrt Development List
 <openwrt-devel () lists openwrt org>
Subject: OpenWrt 25.12.7 - Service Release

Hi,

The OpenWrt community is proud to announce the seventh service release of the
OpenWrt 25.12 stable series.

Download firmware images using the OpenWrt Firmware Selector:
  * https://firmware-selector.openwrt.org/?version=25.12.7

Download firmware images directly from our download servers:
  * https://downloads.openwrt.org/releases/25.12.7/targets/


Main changes between OpenWrt 25.12.6 and OpenWrt 25.12.7
=========================================================

Only the main changes are listed below. See the [full
changelog](https://openwrt.org/releases/25.12/changelog-25.12.7) for details.


Security fixes
==============

This release fixes a critical vulnerability in the web server uhttpd that
allows anyone who can reach the web interface to run commands as root without
authentication. It also fixes vulnerabilities in dnsmasq, odhcpd, busybox,
hostapd, procd and other components that are enabled by default. Updating is
strongly recommended.

CVE numbers have been requested for all OpenWrt advisories listed below that
do not have a CVE number yet. We are waiting for GitHub to assign them; the
linked advisories will show the CVE numbers once they are assigned.

  * **uhttpd (web server, enabled by default with LuCI):** three published
advisories, all reachable without authentication. The default firewall blocks
access to uhttpd from the WAN, so an attacker needs access to the LAN or to
another network that is allowed to reach the web interface:
    * **No CVE assigned** (Critical, CVSS 9.8): heap corruption in the `list`
method of the ubus JSON-RPC endpoint (`/ubus`), which LuCI uses. The reporter
demonstrated running commands as root on OpenWrt 25.12.6.
https://github.com/openwrt/uhttpd/security/advisories/GHSA-788h-w5m4-j5xv
    * **No CVE assigned** (High, CVSS 7.5): denial of service of LuCI and all
other CGI, Lua and ucode handlers. A few requests that announced a request
body and then closed the connection blocked all script slots. uhttpd now also
limits how many script slots one client address may use (new
`max_requests_per_source` option, see "Network and service improvements"
below).
https://github.com/openwrt/uhttpd/security/advisories/GHSA-p2hf-3hpj-hfpc
    * **No CVE assigned** (Low, CVSS 3.7): heap buffer over-read in the `list`
method of `/ubus` when a parameter is not a string.
https://github.com/openwrt/uhttpd/security/advisories/GHSA-8m22-f4hp-hpp4
  * **dnsmasq (DNS and DHCP server, enabled by default):** many security fixes
from upstream were backported to dnsmasq 2.93:
    * **CVE-2026-93007**: an attacker could open idle TCP connections to the
DNS port and block DNS over TCP for all other clients.
    * **CVE-2026-93008**: in split-DNS setups, records for the target of a
CNAME were cached without checking that the answering server is responsible
for that zone (cache poisoning).
    * Protection against the SAD DNS cache poisoning attack, and further fixes
for which no CVE was assigned.
    * **CVE-2026-93006**: the TFTP server could serve the contents of a wrong
file. TFTP is disabled by default.
    * **CVE-2026-149676** (CVSS 4.0 score 9.2), **CVE-2026-4891** and two
similar issues, and **CVE-2026-93011**: memory corruption and out-of-bounds
accesses in DNSSEC validation. **CVE-2026-133730** and **CVE-2026-93009**:
memory handling errors in DHCPv6 relay processing and an out-of-bounds read in
DHCPv6 FQDN parsing. The default `dnsmasq` package is built without DNSSEC and
DHCPv6 support, so these only affect the optional `dnsmasq-full` and
`dnsmasq-dhcpv6` packages when DNSSEC or DHCPv6 is used.
  * **odhcpd (DHCPv6 server and router advertisement daemon, enabled by
default):** two issues that any host on the LAN can trigger without
authentication were fixed:
    * **No CVE assigned** (High, CVSS 7.1): repeated requests for the DNR
option (RFC 9463) in a DHCPv6 message disclosed uninitialised stack memory to
the client and could crash odhcpd. Only relevant if a `dnr` entry is
configured; the default configuration has none.
https://github.com/openwrt/odhcpd/security/advisories/GHSA-qpq7-cgh5-85q3
    * **No CVE assigned** (Low, CVSS 3.1): one-byte out-of-bounds read when an
IA_PD in a DHCPv6 message contains an IA_ADDR sub-option.
https://github.com/openwrt/odhcpd/security/advisories/GHSA-87q4-p8hw-cwp8
  * **nat46 (kernel module for MAP-T and 464XLAT, optional package): No CVE
assigned** (High, CVSS 7.5): a single unauthenticated ICMPv6 error packet sent
to the MAP-T or 464XLAT address of the device made the kernel overwrite memory
and crash. The default firewall forwards these ICMPv6 error types from the
WAN. Only devices with the `map` or `464xlat` package and such a configuration
are affected. nat46 was updated, which also fixes further out-of-bounds
accesses and races and requires CAP_NET_ADMIN for writes to
`/proc/net/nat46/control`.
https://github.com/openwrt/openwrt/security/advisories/GHSA-hrc2-34cc-g8m5
  * **busybox (enabled by default):** fixes from busybox 1.38.0 and master
were backported:
    * **CVE-2026-88833**: the DHCPv4 client `udhcpc`, which OpenWrt uses on
the WAN interface by default, could be crashed with a crafted DHCP packet by
an attacker on the same network.
    * **CVE-2026-26157**, **CVE-2026-26158** and **CVE-2026-108119**: `tar`
could write files outside the target directory when extracting crafted
archives with hardlinks or symlinks.
    * **CVE-2025-46394**: `tar t` printed control characters of file names,
which allowed hiding file names from a listing with terminal escape sequences.
    * Out-of-bounds reads in `nslookup` (short TXT and SOA records) and `awk`,
and a fix for the DHCP domain search option (119) in `udhcpc`.
    * The path traversal protection for `cpio` (**CVE-2023-39810**) was
backported as well; `cpio` is not part of the default images.
  * **hostapd / wpa_supplicant (WiFi):**
    * **No CVE assigned:** in access point mode, anyone could disconnect a
connected client, also when management frame protection (PMF / 802.11w) is
used, by sending Authentication and Association Request frames with the MAC
address of the client to a network on another radio of the same device.
OpenWrt had reverted an upstream hostapd change that prevents this, to work
around a problem with mt7915 WiFi chips that is now fixed in mt76.
    * **No CVE assigned:** fixes from the hostapd security advisories 2026-2,
2026-3, 2026-4 and 2026-5 (https://w1.fi/security/2026-2/
https://w1.fi/security/2026-3/ https://w1.fi/security/2026-4/
https://w1.fi/security/2026-5/):
      * 2026-5: hostapd did not check the length of the RADIUS
Message-Authenticator attribute. A crafted RADIUS message could crash hostapd.
Only relevant with WPA-Enterprise (802.1X) or other RADIUS use.
      * 2026-4: a mesh peer could cause a heap buffer overflow of up to 239
bytes in wpa_supplicant with crafted AMPE messages. Only relevant for
encrypted 802.11s mesh.
      * 2026-3: a malicious peer could crash wpa_supplicant with a crafted SAE
commit message (WPA3 with H2E).
      * 2026-2: wpa_supplicant could use a cached PMKSA of a different network
configuration or AKM, so a malicious AP with credentials for one configured
network could make the client connect as if it were another configured
network.
    * A 64-character passphrase returned by a ucode authentication handler for
the per-station PSK list caused a one-byte buffer overflow.
  * **procd (enabled by default):** two sandbox escapes through the hotplug
handling were fixed. Processes that run as an unprivileged user or in a jail
could run commands as root. An attacker first needs to run code in one of
these processes:
    * **No CVE assigned** (High, CVSS 7.0): `hotplug_call()` passed variables
of the ubus caller to the hotplug scripts, which run as root. The default ACLs
allow, for example, busybox `ntpd` (user `ntp`) and dnsmasq to call it.
https://github.com/openwrt/openwrt/security/advisories/GHSA-prm4-4v9v-r56r
    * **No CVE assigned** (Moderate, CVSS 6.7): procd passed forged kernel
uevents to the root hotplug handlers. Processes with CAP_NET_ADMIN can send
them, for example the jailed dnsmasq and hostapd / wpa_supplicant processes.
This completes the fix for CVE-2026-30874.
https://github.com/openwrt/openwrt/security/advisories/GHSA-mj72-jhc6-x82j
  * **ustream-ssl (TLS for uclient-fetch / `wget`): No CVE assigned**
(Moderate, CVSS 5.9): when the certificate of a server did not match the host
name, uclient-fetch still sent the HTTP request, including the path, query,
credentials, custom headers and POST data, before it aborted the connection.
An attacker on the network path with a valid certificate for another name
could read it. This was an incomplete fix of CVE-2019-5101 and CVE-2019-5102.
https://github.com/openwrt/openwrt/security/advisories/GHSA-w2jm-pvcf-5gwp
  * **iwinfo (WiFi information library, used by rpcd and LuCI): No CVE
assigned** (Moderate, CVSS 5.7): a WiFi scan with 324 or more networks caused
a stack buffer overflow in rpcd, for example from the LuCI channel analysis
page. Out-of-bounds reads in the parsing of information elements were also
fixed.
https://github.com/openwrt/openwrt/security/advisories/GHSA-43f3-wqwg-9588
  * **libubox: No CVE assigned** (Low, CVSS 2.3): out-of-bounds read in
`blobmsg_format_json()` with malformed ubus messages from local processes.
https://github.com/openwrt/openwrt/security/advisories/GHSA-r59q-rcp6-w5j2
  * **dropbear (SSH server, enabled by default): update to 2026.95**:
    * **CVE-2026-146431**: the ECDSA signing code leaked information through
timing, which allowed extracting ECDSA host or user private keys over the
network. ECDSA was disabled in the default images of earlier 25.12 releases
and is now enabled (see "Other changes" below).
    * For root, a group or world writable `/etc/dropbear/authorized_keys` file
was accepted since OpenWrt 25.12.0. Its permissions are checked again.
    * The fixes for **CVE-2019-6111** and **CVE-2026-35385** in `scp`, which
were already backported in OpenWrt 25.12.5, are now part of the upstream
release.
  * **musl (C library): CVE-2026-107891**: integer overflows in `regcomp()`
could lead to heap buffer overflows when an untrusted regular expression is
compiled.
  * **Mbed TLS (default TLS library): update to 3.6.8**, fixing multiple
security vulnerabilities, among them a client-authentication bypass in TLS
servers that use SNI and session resumption, and a TLS client that could
complete a handshake without secret keying material (CVE-2026-50582,
CVE-2026-90469, CVE-2026-90470, CVE-2026-90475, CVE-2026-93776,
CVE-2026-93777, CVE-2026-93831, CVE-2026-93833, CVE-2026-93835,
CVE-2026-93842, CVE-2026-93843, CVE-2026-93844, CVE-2026-93845,
CVE-2026-115488, CVE-2026-115489, CVE-2026-115490, CVE-2026-115491,
CVE-2026-115493, CVE-2026-116375, CVE-2026-116462). Mbed TLS is used by
default, for example for HTTPS in uhttpd and uclient-fetch and in hostapd /
wpa_supplicant.
  * **OpenSSL: update to 3.5.10**, fixing multiple security vulnerabilities
(CVE-2026-35190, CVE-2026-84785, CVE-2026-84786, CVE-2026-88822,
CVE-2026-88823, CVE-2026-95691, CVE-2026-95692, CVE-2026-107493,
CVE-2026-107494, CVE-2026-107496, CVE-2026-120666, CVE-2026-121482,
CVE-2026-124709).
  * **zlib: CVE-2022-37434**: on 32-bit ARM targets with NEON, zlib was built
with an old optimized inflate implementation that lacked the fix for this heap
buffer overflow. All targets now use the standard zlib code, and zlib was
updated to 1.3.2.
  * **Linux kernel: update to 6.12.122**, pulling in the upstream 6.12.113
through 6.12.122 stable releases, which fix multiple security vulnerabilities.
On the airoha target, CVE-2025-68187, CVE-2026-68330 and CVE-2026-68356 were
also fixed.
  * **ca-certificates:** the "emSign ECC Root CA - G3" certificate is no
longer trusted, because it issued intermediate CA certificates with insecure
private keys. The root CA bundle was also updated to 20261130.
  * **Further optional packages:**
    * **libpcap: update to 1.10.7** (CVE-2026-0799, CVE-2026-6244,
CVE-2026-6554, CVE-2026-18238, CVE-2026-18313, CVE-2026-31911, CVE-2026-31912)
    * **libevent: update to 2.1.13** (CVE-2026-63379, CVE-2026-63381,
CVE-2026-63382, CVE-2026-63383, CVE-2026-63384, CVE-2026-63385,
CVE-2026-63387, CVE-2026-63388)
    * **lldpd: update to 1.0.22** (CVE-2026-46433: out-of-bounds read when
removing a VLAN tag from a received frame)
  * **Optional packages from the packages feed:** these packages are not part
of the default images; update the installed packages to get the fixes:
    * **ddns-scripts** (Critical, CVSS 9.0): a crafted DNS answer (TXT record)
for the registered host name could run commands as root.
https://github.com/openwrt/packages/security/advisories/GHSA-69pg-g68q-w734
    * **usteer** (Moderate, CVSS 6.5): a single unauthenticated UDP packet
from the LAN (the default usteer network) caused an out-of-bounds read and a
copy of about 4 GiB, which crashed usteer.
https://github.com/openwrt/openwrt/security/advisories/GHSA-3367-p84m-h68p
    * **pbr** (High, CVSS 8.8): a delegated LuCI user with access to the
network configuration could run commands as root through the device name of an
interface. pbr 1.2.4 no longer passes these values to the shell.
https://github.com/openwrt/packages/security/advisories/GHSA-m288-p5wf-f8fq
    * **udpspeeder** (High): an unauthenticated peer could overflow a static
buffer and crash the server.
https://github.com/openwrt/packages/security/advisories/GHSA-fr65-rh45-fmwp
    * **miniupnpd** (CVE-2026-5720): a malformed SOAP request crashed the
daemon.
  * **LuCI applications:** several issues were fixed that let a logged-in user
with limited (delegated) permissions run commands as root, read any file or
store cross-site scripting (XSS) payloads. They only apply if the affected app
is installed and the account/ACL in question exists:
    * **luci-app-travelmate** (High, CVSS 8.1): users with only read access
could run commands as root.
https://github.com/openwrt/luci/security/advisories/GHSA-66wf-c49f-5whc
    * **luci-app-unbound** (Moderate, CVSS 6.4): stored XSS through the odhcpd
lease trigger setting.
https://github.com/openwrt/luci/security/advisories/GHSA-p5pg-wcpc-qg27
    * **luci-app-uhttpd** (Moderate): users with read access could read any
file on the device, for example `/etc/shadow`.
https://github.com/openwrt/luci/security/advisories/GHSA-4h7q-j9hv-2536
    * **luci-app-mwan3**: users with read-only access to the status page could
bring mwan3 interfaces up and down (no advisory published).
    * **luci-theme-footstrap**: the theme no longer grants permissions to run
commands.

Many optional packages in the packages feed were also updated, many of them
with
security fixes, among them curl 8.23.0, OpenSSH 10.6p2, unbound 1.26.2,
BIND 9.20.31, OpenVPN 2.7.10, HAProxy 3.2.28, nginx 1.30.7, Apache 2.4.71,
PHP 8.4.29, expat 2.11.0, c-ares 1.34.9, Tor 0.4.9.18, PowerDNS 4.9.20,
Python 3.13.18, Node.js 22.23.4, xz 5.8.5 and rsync 3.5.2. Security fixes were
also backported to dovecot (30 CVEs) and netdata (CVE-2023-22496,
CVE-2023-22497). These packages are not part of the default images; update the
installed packages to get these fixes.

Beyond the issues listed above, this release fixes a number of further
security problems for which no CVE number or dedicated advisory was assigned.
We **strongly recommend upgrading to the latest OpenWrt release and installing
all available package updates**.

[list of non-security-related changes trimmed]

----- End forwarded message -----

```
