---
title: search
source: https://kb.cert.org/vuls/id/368168
source_host: kb.cert.org
clip_date: 2026-12-24T02:26:32+08:00
trace_id: c0a1df41-5bb0-494a-83ae-ab766282af3b
content_hash: adf73fdb79c3699d067ad5cccaaa33d8dbbff2eccfccd6746ccaac8f1e3080fa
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
notion_page_id: 43f75244-d011-81ae-814e-eb8de0b92d66
ioc:
  cves:
    - CVE-2026-132192
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

### Overview

A command injection vulnerability exists in the web-based management interface (`/juci/diagnostics`) of SmartOS (from version 10.8.4.1 to 26.6.10.1). Multiple JSON-RPC methods used by the administrative panel accept user-supplied input that is insufficiently sanitized before being incorporated into operating system command execution. An authenticated attacker can exploit this flaw to execute arbitrary commands with root privileges on the underlying operating system.

### Description

SmartOS is a broadband customer-premises equipment (CPE) operating system and management platform used in residential gateways, routers, and networking devices. It provides a web-based administrative interface, remote management capabilities, and diagnostic functions for administrators, support personnel, and Internet Service Provider (ISP) subscribers. As discussed in **CVE-2026-132192**, SmartOS (from version 10.8.4.1 to 26.6.10.1) contains an operating system (OS) command injection vulnerability within the `/juci/diagnostics` functionality of the web graphical user interface (GUI). Multiple JavaScript Object Notation Remote Procedure Call (JSON-RPC) methods accept user-controlled parameters, including all methods of the `/juci/diagnostics` endpoint and the `setpassword` method. These parameters are subsequently passed to the `juci.shell()` helper function for command execution. The `juci.shell()` function relies on a regular expression (regex) deny list to escape shell metacharacters. Because deny list-based filtering is incomplete and fails to properly neutralize all malicious input, authenticated users can inject arbitrary operating system commands through vulnerable parameters. Successful exploitation allows attacker-supplied commands to be executed with root privileges.

Below is a list of affected devices:

Legacy SRG Series:  
\* SmartRG SR400ac  
\* SmartRG SR905ac / SR905acv  
\* SmartRG SE80ac

SDG 800 Series:  
\* SDG 834-5  
\* SDG 834-v6  
\* SDG 841-t6  
\* SDG 854-6  
\* SDG 854-v6

SDG 8600 Series:  
\* SDG 8610  
\* SDG 8612  
\* SDG 8614  
\* SDG 8622  
\* SDG 8632

SDG 8700 Series:  
\* SDG 8712 / 8712v  
\* SDG 8713 / 8713v  
\* SDG 8732 / 8732v  
\* SDG 8733 / 8733a / 8733v  
\* SDG 8734 / 8734v

SDG 9700 Series:  
\* SDG 9712o  
\* SDG 9732i

### Impact

Exploitation requires network access to the device's web interface. An attacker on the same local network can reach it directly, and it is exploitable remotely where the device exposes the management interface on ports 80/443 to the WAN. Any authenticated account, included low-privilege roles, can execute arbitrary operating system commands as the root user. Affected account types include:

-   Administrator
-   Support
-   Internet Service Provider (ISP) subscriber

Successful exploitation may allow an attacker to:  
\* Obtain full control of the affected device  
\* Modify system configuration  
\* Access sensitive information  
\* Install persistent malware or backdoors  
\* Disrupt device operation

### Solution

The recommended solution is to upgrade devices to SmartOS 26.11.4.1.  
There is no patch for the legacy SRG series devices, as the latest SmartOS version with support for those devices is 10.8.12.1.

### Acknowledgements

Thank you to Riley Theriault and Tony Spark for reporting this vulnerability. This document was written by Bob Kemerer.

### Vendor Information

368168

[Expand all](#)

### ADTRAN

### Other Information

|     |     |
| --- | --- |
| **CVE IDs:** | [CVE-2026-132192](https://www.cve.org/CVERecord?id=CVE-2026-132192) |
| **API URL:** | [VINCE JSON](https://kb.cert.org/vuls/api/368168/) \| [CSAF](https://kb.cert.org/vuls/api/368168/csaf/) |
| **Date Public:** | 2026-12-07 |
| **Date First Published:** | 2026-12-15 |
| **Date Last Updated:** | 2026-12-15 15:05 UTC |
| **Document Revision:** | 1   |
