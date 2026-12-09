---
title: "When the web shell never lands: Detecting NemesIIS and iis2bleed"
source: https://www.elastic.co/security-labs/threat-command/nemesiis-iis2bleed-detection
source_host: www.elastic.co
clip_date: 2026-12-10T06:47:48+08:00
trace_id: d93b1e40-9003-49f0-b318-7e635b691267
content_hash: abe22b9467cf213e95fdd20a9d5e3ce3b870cdb59068f19ee071fc0e5ce1cb12
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43175244-d011-8155-ace3-fba3aea1e87f
ioc:
  cves:
    - CVE-2026-142748
    - CVE-2026-145705
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[NemesIIS](https://www.slcyber.io/research/nemesiis) ([CVE-2026-142748](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142748)) runs attacker code inside `w3wp.exe` from one unauthenticated HTTP request. [iis2bleed](https://iis2bleed.com/) ([CVE-2026-145705](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145705)) reads past a cached file in HTTP.sys and can hand back `web.config` with its `machineKey`. Microsoft patched both on [December 8, 2026](https://learn.microsoft.com/en-us/dotnet/framework/release-notes/2026/12-08-december-cumulative-update). Neither one has to spawn a child process to succeed, so the exploit attempt can come and go before an endpoint rule has anything to fire on. We built two ES|QL rules that match the exploit artifacts in IIS access and error logs, and they sit on top of five [endpoint rules](https://github.com/elastic/detection-rules) that already fire on post-exploitation behavior. This post covers both rules, the IIS Enhanced Logging change that makes the iis2bleed `Range` header visible, and an ES|QL hunt for the malformed range pattern behind the over-read.

**NemesIIS**

**iis2bleed**

CVE

CVE-2026-142748

CVE-2026-145705

Component

ASP.NET runtime compilation pipeline (.NET Framework)

HTTP.sys kernel-mode driver

Impact

Unauthenticated RCE inside w3wp.exe

Memory disclosure, chainable to RCE via machineKey

Not affected

ASP.NET Core

Not stated

Fix

December 2026.NET Framework update

December 2026 Windows security update

Elastic request-layer rule

Potential NemesIIS ASP.NET Remote Code Execution Attempt

Potential IIS HTTP.sys Memory Disclosure via iis2bleed

Log source required

IIS access and error logs, default W3C fields

IIS access logs; Range header needs Enhanced Logging

## NemesIIS: Unauthenticated RCE in the ASP.NET compilation pipeline (CVE-2026-142748)

NemesIIS chains legacy path handling, URL parsing inconsistencies, and unescaped filenames in generated VB.NET code. A crafted request can inject code during ASP.NET runtime compilation and execute within w3wp.exe, even when the eventual HTTP response is an error.

Affected systems: IIS with classic ASP.NET on the.NET Framework, demonstrated across Windows Server 2012–2025. The published exploitation chain relies on legacy path handling, which is enabled by default when an application's httpRuntime targetFramework is unset or earlier than 4.6.2, regardless of the installed.NET Framework version. Searchlight Cyber demonstrated exploitation against a fresh IIS and ASP.NET installation with the default site unchanged. ASP.NET Core is not affected. Apply the December 2026.NET Framework security update appropriate for the installed Windows and.NET versions; see [Microsoft's CVE-2026-142748 advisory](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142748) and [Searchlight Cyber's technical analysis](https://www.slcyber.io/research/nemesiis-writeup).

## Iis2bleed: HTTP.sys memory disclosure over HTTP/2 and HTTP/3 (CVE-2026-145705)

iis2bleed is an out-of-bounds read in HTTP.sys when constructing multipart responses to multi-range requests over HTTP/2 or HTTP/3. The published IIS chain can read beyond a cached file into adjacent worker-process memory, potentially exposing web.config and connection strings. An explicitly configured ASP.NET machineKey can enable a separate ViewState-based RCE chain.

Affected systems: Unpatched Windows HTTP.sys implementations supporting the vulnerable HTTP/2 or HTTP/3 range-processing path, including affected Windows Server 2019, 2022, and 2025 releases listed by Microsoft. Apply the December 2026 Windows security update for the OS build. Disabling HTTP/2 and HTTP/3 is a temporary mitigation, whereas blocking 8.3 short names disrupts only the demonstrated web.config chain, not the underlying flaw. See [Microsoft's CVE-2026-145705 advisory](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145705) and the [iis2bleed technical write-up](https://iis2bleed.com/#tech).

## Elastic Security detection coverage for NemesIIS and iis2bleed

The two issues differ at the request layer, but successful execution can converge on familiar IIS worker-process behavior.

### Existing endpoint rules for IIS post-exploitation

Existing Elastic detections cover:

-   **Process execution:** [Suspicious Microsoft IIS Worker Descendant](https://github.com/elastic/protections-artifacts/blob/955723319e62a7e4095d256355b095a7594ff48c/behavior/rules/windows/initial_access_suspicious_microsoft_iis_worker_descendant.toml); [Suspicious Microsoft IIS Child Process](https://github.com/elastic/protections-artifacts/blob/955723319e62a7e4095d256355b095a7594ff48c/behavior/rules/windows/initial_access_suspicious_microsoft_iis_child_process.toml); [Web Shell Detection: Script Process Child of Common Web Processes](https://github.com/elastic/detection-rules/blob/75bc350b91e7d7c74163b78290841858c065e8ec/rules/windows/persistence_webshell_detection.toml).
    
-   **File creation:** [Potential IIS Web Shell File Creation](https://github.com/elastic/detection-rules/blob/75bc350b91e7d7c74163b78290841858c065e8ec/rules/windows/persistence_web_shell_aspx_write.toml).
    
-   **In-process activity:** [Potential Shellcode Injection via a WebShell](https://github.com/elastic/protections-artifacts/blob/955723319e62a7e4095d256355b095a7594ff48c/behavior/rules/windows/defense_evasion_potential_shellcode_injection_via_a_webshell.toml).
    

The endpoint rules above are generic post-exploitation signals: memory disclosure or in-process execution may occur without spawning a child process.

![Elastic Security alerts showing Suspicious Microsoft IIS Worker Descendant and web shell detections on an IIS host](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cd76369482e97de5.png)

To complement this behavioral coverage, we developed two detections based on the exploit-specific request artifacts visible in the Elastic IIS integration.

### Detecting NemesIIS exploit attempts in IIS logs (CVE-2026-142748)

[The NemesIIS rule](https://github.com/elastic/detection-rules/blob/main/rules/windows/initial_access_potential_nemesiis_iis_aspnet_rce.toml) searches IIS access and error logs for two necessary features of the published technique:

-   A VB.NET compiler-directive breakout sequence.
    
-   Legacy multi-dot path traversal.
    

The rule normalizes URL encoding and Unicode character variants before matching. HTTP 200 is not required: code can execute before a subsequent 404 or 500. A match indicates attempted injection, not confirmed execution.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/33717a4444f4d9d5.png)

### Detecting iis2bleed with a 404 and 206 correlation rule (CVE-2026-145705)

[The iis2bleed rule](https://github.com/elastic/detection-rules/blob/main/rules/windows/initial_access_iis_http_sys_iis2bleed_memory_disclosure.toml) correlates two IIS access-log artifacts:

-   **Staging request:** a short-name GET returning HTTP 404 with Win32 status 0.
    
-   **Range response:** HTTP 206 with Win32 status 998 (ERROR_NOACCESS).
    

INLINE STATS collects staging timestamps by source.ip and destination.ip. MV_EXPAND lets the rule check for a matching 404 up to 30 seconds before or after each 206.

The correlation uses original event timestamps and includes same-second matches to account for IIS W3C timestamp granularity. The rule returns each matching 206 once for investigation, even when several 404s qualify. This captures the staging request and range response without custom Range header logging. Confirming that sensitive bytes were returned requires separate evidence.

![ES|QL rule correlating an IIS short-name 404 with an HTTP 206 and Win32 status 998 iis2bleed response](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a1113885780a9e8c.png)

## How to log and hunt the iis2bleed Range header

The published exploitation technique for CVE-2026-145705 uses a syntactically valid multi-range HTTP request over HTTP/2 or HTTP/3 containing two open-ended byte ranges, the first of which is unsatisfiable. Standard IIS access logging does not record the Range request header, so the header must be added through IIS Enhanced Logging and mapped into Elastic before this activity can be detected.

### How to log the IIS Range header with Enhanced Logging

[IIS 8.5 and later](https://learn.microsoft.com/en-us/iis/get-started/whats-new-in-iis-85/enhanced-logging-for-iis85) can record custom request headers in site-level W3C logs:

At the IIS site level, open “Logging” > “Select Fields” > “Add Field” and configure:

-   Field name: `Range`
    
-   Source type: `Request Header`
    
-   Source: `Range`
    

Use W3C logging and retain:

-   `c-ip`
    
-   `cs-host` or `s-sitename`
    
-   `cs-method`
    
-   `cs-uri-stem`
    
-   `cs-version`
    
-   `sc-status`
    
-   `sc-substatus`
    
-   `sc-win32-status`
    

IIS writes custom fields to a new log file with `_x` in its name.

In the Elastic IIS integration, enable Preserve original event and create `logs-iis.access@custom`:

PUT \_ingest/pipeline/logs-iis.access@custom { "processors": \[ { "grok": { "field": "event.original", "patterns": \[ "^%{GREEDYDATA} (?:-|%{NOTSPACE:http.request.headers.range})$" \], "ignore_missing": true, "ignore_failure": true } } \] }

This parser assumes Range is the final W3C field. It leaves the field unset when IIS records -, indicating that the request did not contain the header.

### ES|QL hunt for the iis2bleed multipart Range header

Leveraging the newly ingested fields, the following ES|QL hunt identifies the two-open-ended-range pattern used by the public iis2bleed research and reconstruction:

The rule detects two open-ended byte ranges where the first offset is larger than the second, matching the request shape used to trigger the iis2bleed over-read.

![ES|QL hunt matching four iis2bleed multipart Range headers on vehicle.png returning HTTP 206](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44259fc50f9d33c8.png)

## How to patch and detect NemesIIS and iis2bleed

We recommend the following steps:

-   Patch affected Windows and.NET Framework installations using Microsoft's December 8 fixes.
    
-   Enable IIS W3C access logging and ingest it with the Elastic IIS integration. Include client and server IPs, URI path, HTTP status, and Win32 status.
    
-   Investigate request-layer alerts alongside Elastic Defend process, file, and memory-related telemetry.
    
-   If iis2bleed may have exposed web.config, rotate relevant explicit machine keys and credentials after containment.
    

## About Elastic Security Labs

Elastic Security Labs is the threat intelligence branch of Elastic Security dedicated to creating positive change in the threat landscape. Elastic Security Labs provides publicly available research on emerging threats, with an analysis of strategic, operational, and tactical adversary objectives, and then integrates that research with the built-in detection and response capabilities of Elastic Security.

Follow Elastic Security Labs on Twitter @elasticseclabs, and check out [our research](http://www.elastic.co/security-labs/).
