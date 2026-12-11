---
title: Back Button
source: https://www.rapid7.com/blog/post/ra-exploit-agnostic-webshell-detections-how-rapid7-caught-nemesiis-cve-2026-142748-on-day-zero
source_host: www.rapid7.com
clip_date: 2026-12-12T02:42:47+08:00
trace_id: 7ae140bf-ed00-4ea9-b2f6-7a5c1cdb26d8
content_hash: 666477792d64520afc78099054dfe601c7e0c0e20453a64db9dada5335e99d8e
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43375244-d011-81ab-8728-da692bb68808
ioc:
  cves:
    - CVE-2026-142748
  cwes:
    - CWE-94
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Overview

On December 8, 2026, Microsoft published a security advisory for CVE-2026-142748 (NemesIIS), a critical unauthenticated remote code execution vulnerability affecting ASP.NET on Microsoft.NET Framework (CVSSv3.1 9.8, CWE-94). Following reports of in-the-wild exploitation on December 9 and its addition to the CISA Known Exploited Vulnerabilities (KEV) catalog, Rapid7 observed active exploitation across customer environments.

Rapid7’s existing behavioral detections identified and escalated this activity from day zero without requiring CVE-specific rule updates. Across more than 80 customer incidents, detections including **Webshell - Discovery and User Enumeration**, **Webshell - IIS Spawns CMD For Reconnaissance**, and **Webshell - Commands Launched by Webserver** surfaced post-exploitation activity immediately following initial payload execution.

*(For full vulnerability details, affected product matrices, mitigation guidance, and indicators of compromise, refer to* [*Rapid7’s Emergent Threat Response advisory*](https://www.rapid7.com/blog/post/etr-nemesiis-cve-2026-142748-critical-unauthenticated-remote-code-execution-in-microsoft-net-framework/) *on CVE-2026-142748.)*

## Detection strategy

Vulnerability disclosures and exploit chains evolve rapidly, yet post-exploitation tradecraft on compromised web servers remains consistent. Rather than relying solely on exploit-specific signatures or dynamic indicators of compromise (IOCs), Rapid7’s Threat Intelligence and Detection Engineering (TIDE) team anchors detection logic on web server processes spawning unexpected child shells and executing follow-on reconnaissance, staging, or external callback actions. Because these rules evaluate attacker behavior after code execution is achieved, detection coverage is already active when newly disclosed remote code execution vulnerabilities emerge.

![Rapid7](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/10/f89feb53c668b828.svg)

Across both Windows and Linux environments, TIDE also focuses on modeling scripted and AI-assisted attacker tradecraft. Threat actors increasingly leverage large language models (LLMs) and automated tooling to execute rapid, structured post-exploitation commands immediately after gaining a foothold. To detect these workflows without relying on static command strings, TIDE engineers multi-stage composite rules that correlate initial access with behavioral indicators such as automated command output delimiters, temporary-directory staging, host and SSH enumeration, credential harvesting, and out-of-band webhook or DNS callbacks.

## Technical analysis

During the initial wave of NemesIIS exploitation, Rapid7 observed threat actors executing immediate command-line reconnaissance from compromised IIS worker processes (w3wp.exe) to verify code execution, inspect privilege context, and map network reachability. Three behavioral detections accounted for the majority of high-confidence escalations.

### Anchoring on the web server process boundary

Under normal operation, web server processes such as w3wp.exe, httpd.exe, nginx.exe, apache, tomcat, and coldfusion.exe serve HTTP requests within their application runtime and rarely spawn interactive command interpreters (cmd.exe, powershell.exe, pwsh.exe) or standalone system discovery utilities. Scoping detection logic to child processes originating from web server parents filters out routine administrative activity while maintaining coverage across common web stacks.

### Webshell - Discovery and User Enumeration

Immediately after achieving remote code execution, automated exploitation frameworks and human operators run local discovery commands to confirm execution and evaluate user privileges. During NemesIIS intrusions, Rapid7 observed threat actors executing whoami commands wrapped in custom output delimiters (such as cmd /c whoami&echo RCE: and NEMESIIS-RCE:) directly from the web application context.

**Webshell - Discovery and User Enumeration** monitors Windows web server processes (w3wp.exe, apache, tomcat, nginx.exe, httpd.exe, coldfusion.exe) spawning command shells (cmd.exe, powershell.exe, pwsh.exe) or native discovery binaries (whoami.exe, quser.exe) to execute situational awareness commands:

-   **Identity and active session checks:** Execution of whoami or quser to determine current privilege levels and logged-on user sessions.
    
-   **Local and domain account enumeration:** Invocations of net or net1 querying local or domain users and administrative groups (net user, net group, administrators, /domain).
    
-   **Host and OS profiling:** PowerShell invocations running systeminfo to inspect operating system build details and patch levels.
    

### Webshell - IIS Spawns CMD For Reconnaissance

Where broad web server rules cover multiple server daemons, **Webshell - IIS Spawns CMD For Reconnaissance** targets IIS-specific post-exploitation behavior in which w3wp.exe spawns cmd.exe to map network interfaces, shares, or local IIS configuration:

-   **Network and host mapping:** Command lines invoking ipconfig, whoami, or ping to verify local network interfaces and internal connectivity.
    
-   **Share and domain discovery:** Execution of net view, net share, net computer, net config, or net user (excluding administrative account modification flags) to enumerate accessible network resources.
    
-   **IIS configuration inspection:** Invocations of appcmd.exe from w3wp.exe to inspect application pools, sites, or bindings, while excluding routine maintenance operations such as application pool recycling or standard site listing.
    

### Webshell - Network Utility Launched by Web Server

During early exploitation waves of newly disclosed vulnerabilities, threat actors and scanning frameworks frequently use native network utilities as low-friction proof-of-execution checks and out-of-band (OOB) validation mechanisms. **Webshell - Network Utility Launched by Web Server** detects Windows web server processes launching ping or nslookup via the command line. In the wild, payloads commonly invoke nslookup against actor-controlled domains to confirm blind remote code execution via DNS queries, or ping to verify egress and internal lateral reachability.

| **Detection rule** | **Parent process scope** | **Targeted post-exploitation behavior** |
| --- | --- | --- |
| **Webshell - Discovery and User Enumeration** | w3wp.exe, apache, tomcat, nginx.exe, httpd.exe, coldfusion.exe | Privilege, session, domain group, and OS profiling (whoami, quser, net user/group, systeminfo) |
| **Webshell - IIS Spawns CMD For Reconnaissance** | w3wp.exe spawning cmd.exe | Network and share enumeration (ipconfig, net view/share/computer) and non-routine appcmd.exe inspection |
| **Webshell - Network Utility Launched by Web Server** | w3wp.exe, apache, tomcat, nginx.exe, httpd.exe, coldfusion.exe | Out-of-band DNS callbacks and reachability probing (nslookup, ping) |

## Rapid7 customers

### InsightIDR and Managed Detection and Response

InsightIDR and Managed Detection and Response customers receive out-of-the-box behavioral detection coverage across Windows and Linux web environments. Rapid7 recommends installing the Insight Agent on all applicable internet-facing web servers to ensure full visibility into process creation telemetry, alongside applying Microsoft’s security updates for CVE-2026-142748.

Active behavioral WebShell detections deployed across customer environments include:

**Windows OS**

-   **Webshell - Discovery and User Enumeration**
    

-   **Webshell - IIS Spawns CMD For Reconnaissance**
    

-   **Webshell - Network Utility Launched by Web Server**
    

**Linux OS**

-   **WebShell - AI Smells Post-Exploitation**
    

-   **WebShell - Java Staging and Post-Exploitation**
    

-   **WebShell - Linux Reconnaissance and Network Discovery**
    

-   **WebShell - System Enumeration and Credential Harvesting**
