---
title: Back Button
source: https://www.rapid7.com/blog/post/etr-cve-2026-131524-critical-rce-vulnerability-in-cisco-asa-and-ftd
source_host: www.rapid7.com
clip_date: 2026-12-17T08:09:47+08:00
trace_id: 0ee944c1-2ef6-485b-a759-288a34dac6b6
content_hash: 4673f8eac06404f626cc3446cf073d89f89116ea9b6b13c823b51b186721716a
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43975244-d011-8195-9675-eb19132258a5
ioc:
  cves:
    - CVE-2026-131524
    - CVE-2026-131525
    - CVE-2026-131526
    - CVE-2026-131527
    - CVE-2026-131529
  cwes:
    - CWE-122
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Overview

On December 16, 2026, Cisco [confirmed active exploitation of CVE-2026-131524](https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-asaftd-vpn-rce-r4rHZ4QV), a critical remote code execution (RCE) vulnerability in the VPN web server shared by Cisco Secure Firewall Adaptive Security Appliance (ASA) Software and Cisco Secure Firewall Threat Defense (FTD) Software. Cisco’s Product Security Incident Response Team (PSIRT) learned of the exploitation in November 2026.

[CVE-2026-131524](https://www.rapid7.com/db/vulnerabilities/cve-2026-131524/) is a heap-based buffer overflow (CWE-122) with a CVSS v3.1 base score of 10.0. By sending crafted HTTP requests to the VPN web server, an unauthenticated remote attacker could execute arbitrary code as root or crash the device, causing a denial of service (DoS).

Cisco has released patches for CVE-2026-131524 and states that no workarounds are available. **Rapid7 strongly recommends that organizations upgrade affected devices on an emergency basis and investigate them for signs of prior compromise.**

## Mitigation guidance

### Affected configurations

ASA and FTD devices are vulnerable if they run an affected software release and have at least one of the following [VPN features enabled](https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-asaftd-vpn-rce-r4rHZ4QV#vp). Administrators can use show running-config to check for either configuration.

| **VPN feature** | **What to look for in the running configuration** |
| --- | --- |
| SSL VPN | An enable <interface_name> line under webvpn |
| IKEv2 Remote Access VPN with client services | crypto ikev2 enable <interface name> client-services port <port_numbers> |

Cisco confirmed that Secure Firewall Management Center (FMC) Software is unaffected.

### Affected and fixed versions

Administrators can enter their platform and installed release in the [Cisco Software Checker](https://sec.cloudapps.cisco.com/security/center/softwarechecker.x) to determine whether CVE-2026-131524 affects their devices.

Cisco’s [September 2026 hardening releases](https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-hardening-asaftdfmc-uvpPROhN#fs) fixed CVE-2026-131524. Those releases do not address four additional SSL VPN vulnerabilities Cisco disclosed on December 16, tracked as CVE-2026-131525, CVE-2026-131526, CVE-2026-131527, and CVE-2026-131529. To address all five vulnerabilities, Cisco recommends following the [fixed software guidance in its December SSL VPN advisory](https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-asaftd-authbypass-h79qD82x#fs).

| **Software branch** | **September fix for CVE-2026-131524** | **Upgrade guidance for all five vulnerabilities** |
| --- | --- | --- |
| ASA 9.16 | 9.16.4.103 | Migrate to a fixed release |
| ASA 9.18 | 9.18.4.94 | Migrate to a fixed release |
| ASA 9.20 | 9.20.4.49 | 9.20.4.54 |
| ASA 9.22 | 9.22.3.26 | 9.22.3.50 |
| ASA 9.23 | 9.23.1.47 | Migrate to a fixed release |
| ASA 9.24 | 9.24.1.26 | 9.24.10.3 |
| FTD 7.0 | 7.0.10 | Migrate to a fixed release |
| FTD 7.2 | 7.2.12 | Migrate to a fixed release |
| FTD 7.4 | 7.4.8 | Apply hot fix 7.4.12-HZ-3 |
| FTD 7.6 | 7.6.6 | Apply hot fix 7.6.10-ES-1 |
| FTD 7.7 | 7.7.13 | Migrate to a fixed release |
| FTD 10.0 | 10.0.2 | Migrate to a fixed release |

Cisco also [identifies vulnerable builds](https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-asaftd-vpn-rce-r4rHZ4QV/csaf/cisco-sa-asaftd-vpn-rce-r4rHZ4QV.json) of ASA 9.19 and FTD 7.3 but does not list a fixed release for either branch in the September or December tables. Organizations running those versions should consult Cisco Software Checker for upgrade guidance.

## Rapid7 customers

### Exposure Command, Vulnerability Management, and Nexpose customers

Exposure Command, Vulnerability Management, and Nexpose customers can assess exposure to CVE-2026-131524 using an authenticated vulnerability check available in a future content release.

## Updates

-   **December 16, 2026:** Initial publication.
