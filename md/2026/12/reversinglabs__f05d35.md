---
title: reversinglabs
source: https://www.reversinglabs.com/blog/threat-bulletin-additional-nemesiis-detection-signals
source_host: www.reversinglabs.com
clip_date: 2026-12-22T10:54:39+08:00
trace_id: 66fdc187-6cbc-4104-bda9-67f14edc4015
content_hash: e0269884b068448ee1e95e88f2c3772bfe708e534d1f55bbe5d2f99ea4bb1af4
status: synced
tags: []
series: null
feed_source: ReversingLabs·恶意软件研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43e75244-d011-81c4-8641-e23e94b5b79d
ioc:
  cves:
    - CVE-2026-142748
  cwes: []
  hashes:
    - 4850c82a42cb7a0d54026d0a1b3bea7795a95b680aa7d5a3557603139dc1a75d
    - 49802358d111c1e28a9919f50cc3e42f146381ec27bf3135c32035866ff3f377
    - 51093b5d6c3a53387566a603dc082455e52e9f34995a28c7a3ff7a2fc81f24f5
    - 52cd6909d06b3fb07bb8bbde54ec317463051f2c937cc425d7fd12be9ae533c9
    - 82467fa1aa78855efa7a82b6592481c5e249bd8aa6fc5a11a85177f0ddbf4836
    - d5bbaa5286eadccd7b45654706ebae6ecb65491fe9de1a8c78aca6716d7d3a61
  domains: []
  tools: []
  techniques: []
---

## ReversingLabs’ Threat Research Team uncovered two near-identical obfuscated PowerShell droppers associated with the critical ASP.NET flaw NemesIIS, and offer up-to-date guidance for defenders.

![Threat Bulletin: Additional NemesIIS Detection Signals](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d58fb4ffaca022d2.jpg)

Highlights

-   NemesIIS (CVE-2026-142748) is a critical ASP.NET flaw that lets an unauthenticated attacker run code on Microsoft IIS servers with a single HTTP request; it was patched on December 8, 2026 and exploited in the wild the next day.
-   Pivoting on known NemesIIS C2 infrastructure (38.33.137\[.\]165:21053) uncovered two near-identical obfuscated PowerShell droppers in the ReversingLabs dataset, alongside the **Wmdrb** stager already published by Rapid7.
-   Sandbox analysis confirmed that NemesIIS-linked PowerShell payloads deploy a Cobalt Strike beacon using **/Swagger/** URIs, matching active campaign infrastructure reported in public.
-   Defenders can hunt for NemesIIS exploitation in IIS and proxy logs using fixed-template HTTP markers, including a bare **Mozilla/5.0** User-Agent, **U+201C**, **U+201D**, and **U+2028** path characters, **/.../** segments, and WinSxS **aspnet_webadmin** paths.

## Executive Summary

NemesIIS (CVE-2026-142748) is a critical (CVSS 9.8) pre-authentication remote code execution vulnerability in classic ASP.NET on.NET Framework, reachable through Microsoft IIS. Microsoft patched it on December 8, 2026, and exploitation in the wild was reported the following day. This post covers two separate NemesIIS-related findings from the ReversingLabs (RL) dataset. The first is a Chinese-language proof-of-concept repository whose fixed-template requests give defenders new log markers to hunt for. The second is a set of PowerShell droppers that deliver a Cobalt Strike beacon tied to publicly reported NemesIIS exploitation infrastructure. We have found no link between the two: there is no evidence that this PoC was used in the Cobalt Strike activity.

## Chinese-Language NemesIIS PoC Repository

### Summary

First seen in the RL file repository on December 9, 2026, **CVE-2026-142748-main.zip** is a clone of a GitHub repository containing a Chinese-language proof-of-concept (README and code comments in Chinese). Code review shows it includes two Python scripts: nemesiis_universal.py, which runs commands via the URL or an **X-Cmd** header by targeting the built-in WinSxS **aspnet_webadmin** default.aspx page, and run_revshell.py, which targets an existing VB.aspx page to launch a PowerShell reverse shell. Both send raw HTTP requests built from fixed templates, leaving distinctive traces in web logs such as **U+201C**, **U+201D**, and **U+2028** path characters and a bare **Mozilla/5.0** User-Agent, plus **/.../** segments and WinSxS paths from nemesiis_universal.py. Because this tool is separate from the more widely used VulnCheck PoC and the exploit user agents [tracked by Rapid7](https://www.rapid7.com/blog/post/etr-nemesiis-cve-2026-142748-critical-unauthenticated-remote-code-execution-in-microsoft-net-framework/), its request markers give defenders an additional set of signatures to hunt for in IIS and proxy logs.

### Detection

### Request Shape (both tools)

Both scripts write raw HTTP over a socket, so every request has exactly this header set and nothing else:

```
GET <exploit path> HTTP/1.1
Host: <target>
User-Agent: Mozilla/5.0
Connection: close
[X-Cmd: <command>] (universal script with --header-cmd only)
```

There are several specifics to this request which are useful for detection. The User-Agent is the bare string **Mozilla/5.0**, which no real browser sends. There are no Accept, Accept-Language, Accept-Encoding, or Cookie headers. While this request format is hard-coded, it would be simple to modify the script and change the format, so treat these markers as supporting signals.

### Request Examples

nemesiis_universal.py, command in the URL

![6-letter random token after /(X(A))/ changes on every attempt; WinSxS directory name cycles through 20 values; whoami is the default command](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a1592d30824a0e9.png)

*Figure 1: 6-letter random token after /(X(A))/ changes on every attempt; WinSxS directory name cycles through 20 values; whoami is the default command.*

nemesiis_universal.py with --header-cmd

![The command is not in the URL; it is read from the X-Cmd request header.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53b8e27b1df58453.png)

*Figure 2: The command is not in the URL; it is read from the X-Cmd request header.*

run_revshell.py

![Figure 3: 203.0.113\[.\]10 is a placeholder; a real attempt contains the attacker's callback IP and download port (default 8000). The A padding varies with the IP length to keep the decoded path near 242 characters.](https://www.reversinglabs.com/_next/image?url=%2Fapi%2Fmedia%2Ffile%2FThreat-Bulletin-Figure-3-1566x162.png&w=3840&q=75)

*Figure 3: 203.0.113\[.\]10 is a placeholder; a real attempt contains the attacker's callback IP and download port (default 8000). The A padding varies with the IP length to keep the decoded path near 242 characters.*

## Cobalt Strike PowerShell Droppers and the Wmdrb Stager

### Summary

In public reporting, [Rapid7 (December 9, 2026)](https://www.rapid7.com/blog/post/etr-nemesiis-cve-2026-142748-critical-unauthenticated-remote-code-execution-in-microsoft-net-framework/) linked active NemesIIS exploitation to a Cobalt Strike beacon C2 at 38.33.137\[.\]165:21053, two /Swagger/ beacon URIs, and a stager at hxxp://38.33.137\[.\]165:30858/Wmdrb, while [Symantec (December 9, 2026)](https://www.security.com/threat-intelligence/nemesiis-iis2bleed-iis-vulnerabilities) also tied the Wmdrb stager URL to its NemesIIS VBS cluster. In our RL dataset, we identified the PowerShell **Wmdrb** stager already published by Rapid7 by pivoting on the C2, along with two near-identical obfuscated PowerShell droppers. Sandbox analysis confirmed that both load a Cobalt Strike beacon matching the exact C2, URIs, and stager infrastructure reported by Rapid7 and Symantec, tying them directly to the NemesIIS campaign through their configuration. These additional indicators are included in the IOC section of this analysis.

![Spectra Analyze detection of a NemesIIS PowerShell dropper that loads Cobalt Strike](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cd6e33acc3c7c807.png)

*Figure 4: Spectra Analyze detection of a NemesIIS PowerShell dropper that loads Cobalt Strike*

## Recommendations

Organizations running internet-facing Microsoft IIS servers should prioritize patching CVE-2026-142748 immediately, restarting servers so the update takes effect, and rotating ASP.NET machine keys on any exposed server, since stolen keys can allow code execution even after patching. They should also conduct retrospective hunting across IIS, WAF, and proxy logs for NemesIIS PoC markers, including URL-encoded **U+201C**, **U+201D**, and **U+2028** characters, **/.../** traversal segments, WinSxS **aspnet_webadmin** paths, bare **Mozilla/5.0** User-Agents, and **X-Cmd** headers. Defenders should also block and alert on the associated C2 infrastructure (38.33.137\[.\]165:21053), the Wmdrb stager URL, the **/Swagger/** Cobalt Strike beacon URIs, and the SHA-256 hashes of the PowerShell droppers and stager. Finally, security teams should monitor IIS worker processes for anomalous WScript.Shell or PowerShell DownloadString execution and immediately isolate any host showing signs of compromise to contain lateral Cobalt Strike activity.

## IOCs

### NemesIIS PoC Repository (Reference Hashes)

| Indicator | Value |
| --- | --- |
| Archive SHA256 | 4850c82a42cb7a0d54026d0a1b3bea7795a95b680aa7d5a3557603139dc1a75d |
| nemesiis_universal.py SHA256 | d5bbaa5286eadccd7b45654706ebae6ecb65491fe9de1a8c78aca6716d7d3a61 |
| run_revshell.py SHA256 | 51093b5d6c3a53387566a603dc082455e52e9f34995a28c7a3ff7a2fc81f24f5 |

*Note: These hashes are provided for reference so researchers can locate the files; they are not indicators of compromise.*

## Cobalt Strike

| Indicator | Value |
| --- | --- |
| PS droppers SHA256 | 82467fa1aa78855efa7a82b6592481c5e249bd8aa6fc5a11a85177f0ddbf4836<br><br>52cd6909d06b3fb07bb8bbde54ec317463051f2c937cc425d7fd12be9ae533c9 |
| Wmdrb stager SHA256 | 49802358d111c1e28a9919f50cc3e42f146381ec27bf3135c32035866ff3f377 |
| Beacon C2 | 38.33.137\[.\]165:21053 |
| Beacon URIs | /Swagger/Display/ver2/v9.26/cloud/2A8GE<br><br>/Swagger/Define/ver2/v4.01/cloud/XLNZ7 |
| Stager URL | hxxp://38.33.137\[.\]165:30858/Wmdrb |
| Watermark | 987654321 (cracked/leaked builds; not attributable) |
