---
title: search
source: https://kb.cert.org/vuls/id/690630
source_host: kb.cert.org
clip_date: 2026-12-16T04:20:35+08:00
trace_id: 9405ab02-9c42-4038-86c2-14566a5d0511
content_hash: aee839729813e8251a628bb1b6f38ba8cd3b09514908a1cdc1f8f7df8f59e8a0
status: synced
tags: []
series: null
feed_source: CERT/CC·漏洞公告
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43775244-d011-81fa-8b65-fa5663d27bc6
ioc:
  cves:
    - CVE-2026-132152
    - CVE-2026-132179
    - CVE-2026-132183
    - CVE-2026-132184
    - CVE-2026-132186
    - CVE-2026-132187
    - CVE-2026-132188
    - CVE-2026-132189
    - CVE-2026-132190
    - CVE-2026-132191
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

### Overview

Multiple vulnerabilities have been identified in various versions of SmartOS that impact ADTRAN and SmartRG routers. An attacker with access to the SmartOS management interface can perform malicious activity to compromise the SmartOS based device. Successful exploitation can result in unauthenticated (or in some cases authenticated code) execution, arbitrary file read/write, memory exhaustion or wireless denial of service, hardware/telemetry disclosure, offline cracking of predictable default Wi-Fi Pre-Shared-Keys (PSK), and decryption of firmware images. ADTRAN recommends upgrading supported devices to SmartOS 26.11.4.1. Incompatible end-of-life SmartRG SRG-series devices may not receive this update, see the Vendor Information section for more details.

### Description

SmartOS is a broadband customer-premises equipment (CPE) operating system and management platform used in residential gateways, routers, and networking devices. It provides a web-based administrative interface, remote management capabilities, and diagnostic functions for administrators, support personnel, and Internet Service Provider (ISP) subscribers.

**CVE-2026-132152**  
In SmartOS 26.6.7.1 and prior versions, the `login` JSON-RPC method from `orangerpcd` is vulnerable to OS command injection, allowing unauthenticated attackers to run arbitrary commands as root.

**CVE-2026-132179**  
In SmartOS 12.5.5.1 and prior versions, the `write` method from the `/file` JSON-RPC endpoint allows attackers with access to the admin, support or ISP subscriber accounts to arbitrarily write files to the device, enabling remote code execution.

**CVE-2026-132183**  
In SmartOS (all versions up to and including 26.6.10.1), the `/cgi-bin/status` endpoint allows unauthenticated attackers to view sensitive device hardware identifiers, as well as connected device activity timestamps and sent/received bytes and packets.

**CVE-2026-132184**  
In SmartOS 12.5.5.1 and prior versions, the `/cgi-bin/juci-download` endpoint allows unauthenticated attackers to arbitrarily read files on the device.

**CVE-2026-132186**  
In SmartOS 26.6.7.1 and prior versions, an unauthenticated attacker can rapidly call the `list` JSON-RPC method without reading responses, causing a DoS via memory exhaustion by `orangerpcd`.

**CVE-2026-132187**  
In SmartOS 26.6.7.1 and prior versions, an unauthenticated attacker can poll the `/cgi-bin/wifi-quickstart-complete` endpoint multiple times in rapid succession, crashing the wireless interface until a manual reboot is performed.

**CVE-2026-132188**  
In SmartOS 10.8.12.1 and prior versions, the default Wi-Fi PSK is derived using a non-cryptographic, linear transformation of the MAC address and last 8 digits of the serial number. Because the MAC address is broadcast over the air and the serial number follows a predictable structure, an attacker within radio range can derive or rapidly brute-force the default PSK. On a WPA2 network, the attacker can capture a 4-way handshake and recover the key through offline cracking.

**CVE-2026-132189**  
In SmartOS 10.8.12.1 and prior versions, an attacker on an adjacent network can SSH into a clish(Command Line Interface Shell) interface using the admin, support or ISP subscriber accounts where the tcl command runs arbitrary commands as root.

**CVE-2026-132190**  
In SmartOS 10.8.12.1 and prior versions, an attacker on adjacent network can SSH into a clish interface using the admin, support or ISP subscriber accounts where the "show config" command is vulnerable to path traversal and allows them to arbitrarily read files on the device.

**CVE-2026-132191**  
In SmartOS 26.6.7.1 and prior versions, a weak, hard-coded key is used to encrypt/decrypt firmware images and CDTs (CDT stands for Custom Defaults and Themes. It is a per-customer or per-tenant package of default configuration, branding, and behavior overrides for a SmartOS device). Additionally, only a single round of MD5 is used for the key derivation function, making it extremely vulnerable to offline dictionary attacks.

### Impact

Note regarding exposure from the internet: In the default configuration, these vulnerabilities are unreachable from the public internet. The device firewall rejects all connections from the WAN or guest network to the device itself, so the webGUI answers only on the LAN.

**CVE-2026-132152**  
Enables OS command injection, allowing unauthenticated attackers to run arbitrary commands as root.

**CVE-2026-132179**  
Allows attackers with access to the admin, support or ISP subscriber accounts to arbitrarily write to files on the device, enabling remote code execution.

**CVE-2026-132183**  
Allows unauthenticated attackers to view sensitive device hardware identifiers, as well as connected device activity timestamps and sent/received bytes and packets.

**CVE-2026-132184**  
Allows unauthenticated attackers to arbitrarily read files on the device.

**CVE-2026-132186**  
An unauthenticated attacker can rapidly call the `list` JSON-RPC method without reading responses, causing a DoS via memory exhaustion by `orangerpcd`.

**CVE-2026-132187**  
By rapidly polling the `/cgi-bin/wifi-quickstart-complete` endpoint, an unauthenticated attacker can cause a DoS for the wireless interface until a manual reboot is performed.

**CVE-2026-132188**  
An attacker within radio range can derive or brute-force the default PSK from the device's MAC address and serial number, gaining access to the Wi-Fi network. On WPA2 networks, this can be achieved by capturing a 4-way handshake and cracking it offline within seconds to minutes.

**CVE-2026-132189**  
An attacker on an adjacent network can SSH into a clish interface using the admin, support or ISP subscriber accounts where the `tcl` command runs arbitrary commands as root.

**CVE-2026-132190**  
An attacker on an adjacent network can SSH into a clish interface using the admin, support, or ISP subscriber accounts where the `show config` command is vulnerable to path traversal, allowing them to arbitrarily read files on the device.

**CVE-2026-132191**  
An attacker who recovers the embedded hard-coded key can decrypt firmware images and CDTs, exposing their contents.

### Solution

ADTRAN has stated that no remediations are planned for CVE-2026-132188 or CVE-2026-132191. The recommended solution for all other vulnerabilities is to upgrade to SmartOS 26.11.4.1, except on incompatible end-of-life SmartRG SRG-series devices. See ADTRAN's Vendor Statement below for a complete list of each vulnerability and their fixed versions.

### Acknowledgements

Thank you to Riley Theriault for reporting these vulnerabilities. This document was written by Bob Kemerer.

### Vendor Information

690630

[Expand all](#)

### ADTRAN

### Other Information

|     |     |
| --- | --- |
| **CVE IDs:** | [CVE-2026-132152](https://www.cve.org/CVERecord?id=CVE-2026-132152) [CVE-2026-132179](https://www.cve.org/CVERecord?id=CVE-2026-132179) [CVE-2026-132183](https://www.cve.org/CVERecord?id=CVE-2026-132183) [CVE-2026-132184](https://www.cve.org/CVERecord?id=CVE-2026-132184) [CVE-2026-132186](https://www.cve.org/CVERecord?id=CVE-2026-132186) [CVE-2026-132187](https://www.cve.org/CVERecord?id=CVE-2026-132187) [CVE-2026-132188](https://www.cve.org/CVERecord?id=CVE-2026-132188) [CVE-2026-132189](https://www.cve.org/CVERecord?id=CVE-2026-132189) [CVE-2026-132190](https://www.cve.org/CVERecord?id=CVE-2026-132190) [CVE-2026-132191](https://www.cve.org/CVERecord?id=CVE-2026-132191) |
| **API URL:** | [VINCE JSON](https://kb.cert.org/vuls/api/690630/) \| [CSAF](https://kb.cert.org/vuls/api/690630/csaf/) |
| **Date Public:** | 2026-12-08 |
| **Date First Published:** | 2026-12-15 |
| **Date Last Updated:** | 2026-12-15 15:13 UTC |
| **Document Revision:** | 1   |
