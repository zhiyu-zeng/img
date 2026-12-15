---
title: "From Edge Appliances to Fileless Windows Residency: PLUME CASTLE Deploys FLASHHILL Bootkit and COLDSTART Memory-Only Framework"
source: https://cloud.google.com/blog/topics/threat-intelligence/from-edge-appliances-to-fileless-windows-residency-plume-castle-deploys-flashhill-bootkit-and-coldstart-memory-only-framework/
source_host: cloud.google.com
clip_date: 2026-12-15T17:08:13+08:00
trace_id: 3269cf56-b3dd-4925-a304-30f12564a352
content_hash: 2a61f27bf3cf324633a3f550186c46938195579443bcf18d41abf502429f386a
status: synced
tags:
  - 恶意样本
  - 漏洞分析
series: null
feed_source: Mandiant/GTIG Threat Intelligence
ai_summary: PLUME CASTLE 通过 NetScaler 固件级 bootkit 与 Windows 纯内存框架实现“打补丁、重启都不掉”的长期驻留，并复用 SharePoint 零日漏洞重新进入。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43775244-d011-81e0-b734-d3ae7e5968b2
ioc:
  cves:
    - CVE-2026-56164
  cwes: []
  hashes:
    - 0000011308110611081620004001006f
    - 00000a13061204110520000200001106
    - a21318110a061f0d9a201c010000147e
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> PLUME CASTLE 通过 NetScaler 固件级 bootkit 与 Windows 纯内存框架实现“打补丁、重启都不掉”的长期驻留，并复用 SharePoint 零日漏洞重新进入。
> 
> - **目标与归因：** 疑似中国背景的间谍组织 PLUME CASTLE（微软追踪为 Storm-2562），2025 年 7 月至 2026 年 7 月入侵北美、欧洲的电信、航空航天等机构，动机为情报与知识产权窃取。
> - **边缘持久化：** FLASHHILL 篡改 `/flash/boot/loader`，在 FreeBSD 内核加载前用 20 字节 XOR 密钥解密并内存修补 `nsstart.sh`、`httpd.conf`（注释掉 `php_flag engine off` 与 `Require all denied`）、投放 PHP webshell 与 SUID root shell；SMOKEHILL 木马化 `tar` 在固件升级解包时备份并回写 bootloader，从而扛过重启与升级。
> - **隐蔽通道：** WINDHILL Apache 模块（`mod_auth_main.so`）支持 RC4 双层加密 C2、抑制 access_log、20 路 TCP 代理；另在 `ns.conf` 添加 `Sec-Fetch-VpnAuth`/`Sec-Fetch-Vpnmfa` 头部规则绕过认证直连 StoreFront。
> - **Windows 无文件化：** PEATWIRE/FLOATWIRE 窃取 ASP.NET `ValidationKey`、`DecryptionKey` 与 `s_autogenKeys` 以伪造 VIEWSTATE；COLDSTART 含 9 个核心模块 + 30 个插件，寄生 `w3wp.exe`/`wsmprovhost.exe`，经加密 Cookie 走 WinRM 横向、内存读取 LSASS、ADCS PKINIT 提权。
> - **零日与反取证：** 2026 年 5 月利用 SharePoint 认证绕过 CVE-2026-56164（`addgallery.aspx`/`ToolPane.aspx`）在补丁后重建访问；用 WINTER 内存 patch AMSI/ETW，FRESHSTART 抹除 PE 头，RUBY/SLUSH 时间戳伪造与零填充删除。修补建议含升级至 16.0.19725.20434 等版本、关闭匿名访问与 `UseLegacyTypeHandling`。

Threat Intelligence

##### Google Threat Intelligence Group

##### Mandiant

##### Google Threat Intelligence

Visibility and context on the threats that matter most.

[Contact Us & Get a Demo](https://cloud.google.com/security/resources/google-threat-intelligence-demo?utm_source=cgc-blog&utm_medium=blog&utm_campaign=FY25-Q2-global-GCP30649-website-su-dgcsm-GTI-interest)

Written by: Chris Eastwood, Jayson Frost, John Palmisano, Mike Hunhoff, Mike Stokkel, Nicole JeNaye, Paul Tarter, Tufail Ahmed

* * *

### Introduction

Between July 2025 and July 2026, Google Threat Intelligence Group (GTIG) and Mandiant Consulting investigated multiple months-long intrusions conducted by a suspected People’s Republic of China (PRC)-nexus cyber espionage cluster PLUME CASTLE (formerly tracked as UNC6851). These operations showcase some of the most technically disciplined, low-footprint espionage tradecraft GTIG has observed from a PRC-nexus actor. In addition to exploiting a zero-day vulnerability, PLUME CASTLE’s campaigns are highly persistent; standard patching or rebooting alone will not evict the threat actor once access is established. Identified intrusions targeted telecommunications, aerospace, and other organizations in North America and Europe. The stealthy tradecraft, long-term access, and theft of data including intellectual property from select targets suggest that the threat group’s primary motivation is intelligence gathering, rather than financially motivated cyber crime.

Rather than relying on off-the-shelf post-exploitation frameworks or disk-resident backdoors, PLUME CASTLE engineered a custom, cross-platform malware ecosystem designed to operate at the FreeBSD bootloader level on Citrix NetScaler perimeter appliances, which means it will evade conventional endpoint detection and response (EDR) controls while surviving system reboots, configuration resets, application patching, and appliance firmware upgrades. On Windows servers, the threat actor operated primarily in volatile process memory, which allowed them to largely evade EDR detection.

Mandiant also identified PLUME CASTLE exploiting Microsoft SharePoint authentication bypass vulnerability CVE-2026-56164 as a zero-day in May 2026 (prior to Microsoft's July 2026 security update) to re-establish fileless access to previously compromised and recently patched SharePoint servers. Mandiant submitted details regarding the zero-day flaw to Microsoft, prompting the issuance of an official [security bulletin](https://msrc.microsoft.com/update-guide/advisory/CVE-2026-56164).

This blog post demonstrates the technical sophistication and espionage tradecraft of PLUME CASTLE operations through the intrusion lifecycle across SharePoint and NetScaler environments and examines the technical capabilities of dozens of distinct malware families. We also provide actionable remediation and hunting guidance for defenders.

### PLUME CASTLE

GTIG assesses with high confidence that the activity described in this report was conducted by PLUME CASTLE, a suspected PRC-nexus cyber espionage cluster distinguished by disciplined operational security, extended dwell times, and custom cross-platform tooling designed to evade EDR controls. Across observed intrusions, PLUME CASTLE paired zero-day and n-day perimeter exploitation with the firmware-upgrade-resistant FLASHHILL bootkit. We also observed the threat actor pause operations when potential detection was suspected, before returning to sustain covert collection of sensitive intellectual property and enterprise data.

GTIG links these intrusions based on shared deployment of the custom COLDSTART malware framework across Internet Information Services (IIS) and Windows Remote Management (WinRM) hosts, consistent ASP.NET cryptographic key-harvesting and webshell tradecraft (PEATWIRE, FLOATWIRE, and PHASEWIRE), and identical fileless PowerShell deserialization and telemetry-evading stagers. PLUME CASTLE activity overlaps with activity Microsoft tracks as Storm-2562.

### Threat Detail

PLUME CASTLE demonstrated two primary edge-to-core intrusion patterns across Mandiant incident response engagements: direct exploitation of external Microsoft SharePoint servers and compromise of perimeter NetScaler gateways chained into backend Citrix StoreFront IIS servers to pivot into internal Windows domains. Both pathways converged on ASP.NET cryptographic key theft, fileless WinRM lateral movement using.NET deserialization gadgets, and in-memory execution of the COLDSTART framework. The techniques described below were observed across multiple investigations and were not necessarily present in every affected environment.

![https://storage.googleapis.com/gweb-cloudblog-publish/images/unc6851\_attack\_pathways.max-2200x2200.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2961007fa364c9f7.png)

Figure 1: PLUME CASTLE attack pathways

Mandiant identified novel malware families that PLUME CASTLE used to accomplish their mission. This malware suite is remarkable not just for the quantity of unique elements but how tightly they are engineered to interlock across edge appliances, web servers, and internal Windows hosts. A brief overview of the malware is provided here, but in-depth details are provided in the malware analysis technical deep-dive section.

-   FLASHHILL is a C-based bootkit targeting NetScaler appliances that intercepts the FreeBSD kernel boot sequence to patch in-memory configurations, deploy root shells and PHP webshells, and load SMOKEHILL. Embedded within and deployed by FLASHHILL, SMOKEHILL is a trojanized 64-bit FreeBSD tar utility written in C that retains standard archiving capabilities while monitoring execution arguments for firmware upgrade processes, backing up and restoring FLASHHILL during NetScaler upgrades to maintain persistence. Together, these implants operate below endpoint security visibility to solve two of the hardest persistence challenges on NetScaler appliances: surviving a volatile, RAM-based root filesystem and administrative firmware upgrades.
    
-   WINDHILL is an Apache HTTP Server backdoor module written in C that provides arbitrary command execution. It supports file system manipulation and network proxying capabilities while actively suppressing access logs. Alongside REGEORG.NEO and hidden NetScaler routing rules, WINDHILL turns compromised perimeter appliances into stealthy command-and-control (C2) relays into internal Windows servers.
    
-   PEATWIRE and FLOATWIRE are small footprint, single-purpose ASP.NET key stealers that enable the threat actor to forge `VIEWSTATE` payloads and re-inject COLDSTART (which does not have a persistence mechanism) in memory.
    
-   Comprising nine core modules and 30 plugins, COLDSTART is one of the most expansive modular post-exploitation frameworks observed across Mandiant incident response investigations in 2026 to date. Built on a purely in-memory architecture for Microsoft IIS environments, it combines anti-forensic capabilities with modules that reassemble payloads and signal execution via encrypted HTTP request cookies.
    

### Initial Access and Perimeter Footholds

GTIG observed PLUME CASTLE leveraging a suspected obfuscation network of compromised VoIP/PBX appliances, NAS devices, and routers to mask its true source during intrusion operations.

#### Initial Access via NetScaler

PLUME CASTLE compromised perimeter NetScaler appliances via a suspected NetScaler vulnerability. Following the exploitation, PLUME CASTLE deployed FLASHHILL. To survive both appliance reboots and administrative firmware updates, the actor replaced `/flash/boot/loader` with the FLASHHILL bootkit, which dynamically re-infects the volatile RAM root filesystem on boot with a PHP webshell, a SUID root shell, modified Apache handlers, and the SMOKEHILL trojanized `tar` utility. The actor also installed WINDHILL as a malicious Apache module (`mod_auth_main.so`) and deployed REGEORG.NEO tunneling scripts to reverse-proxy external C2 traffic directly into backend StoreFront IIS servers, masking attacker requests behind internal NetScaler NAT addresses.

As an alternative to proxying traffic through webshells, PLUME CASTLE also abused NetScaler's built-in `Content-Switching` configuration to bypass authentication and forward requests directly to internal StoreFront servers. Normally, a perimeter NetScaler appliance acts as a security checkpoint, requiring outside users to complete authentication and multifactor authentication (MFA) before their traffic can reach internal StoreFront web servers. After gaining administrative control of the NetScaler appliances, PLUME CASTLE added two hidden policies to the device's configuration (`/nsconfig/ns.conf`), a Content Switching policy and an authentication policy, that created an authentication bypass: any incoming web request carrying either of two custom headers (`Sec-Fetch-VpnAuth` for Content Switching or `Sec-Fetch-Vpnmfa` for authentication) was routed around the login check and sent straight to the internal StoreFront servers running the FLOATWIRE backdoor, while normal visitors without that header still hit the standard login screen. Because internal firewalls and Windows web logs saw this traffic coming from the organization's own trusted NetScaler rather than the internet, PLUME CASTLE gained a fast, disguised channel to issue C2 instructions and steal data without exposing its external IP addresses—and because the rule was saved as a normal device setting, it automatically copied across backup appliances and survived configuration restores.

```sql
add cs policy auth_daas_vpnpro -rule "HTTP.REQ.HEADER(\"Sec-Fetch-VpnAuth\").EQ(\"<redacted token>\")"
add authentication Policy auth_daas_mfavpn -rule "HTTP.REQ.HEADER(\"Sec-Fetch-Vpnmfa\").EQ(\"<redacted token>\")" -action auth_srv_LDAP_<redacted>
```

Figure 2: Routing rules added to NetScaler configuration files

#### Initial Access via SharePoint

PLUME CASTLE exploited a suspected vulnerability affecting Microsoft SharePoint servers to execute code directly inside the web server's live memory (`w3wp.exe`) without writing any files to disk. This eventually resulted in loading the COLDSTART framework in the web server’s memory in early 2026.

After Microsoft released May 2026 security updates introducing C# type-allowlisting, PLUME CASTLE returned, exploiting a newly identified SharePoint authentication bypass vulnerability, CVE-2026-56164, as a zero-day via `/_layouts/15/addgallery.aspx` paired with `ToolPane.aspx` Edit Mode to execute code, resulting in re-establishing COLDSTART in memory.

### Edge Webshell Persistence and Cryptographic Key Theft

PLUME CASTLE deployed PEATWIRE and FLOATWIRE to harvest server-side ASP.NET cryptographic keys, enabling the actor to deliver forged `VIEWSTATE` payloads and execute arbitrary code in memory. This allowed PLUME CASTLE to minimize its disk footprint and avoid noisy child-process execution in interactive command shells.

#### SharePoint MachineKey Harvesting

PLUME CASTLE deployed PEATWIRE, an MSIL DLL masquerading as compiled `SignOut.aspx` batch assemblies inside Temporary ASP.NET Files. Triggered by a hardcoded GUID in the request-id HTTP header, PEATWIRE extracts SharePoint `ValidationKey` and `DecryptionKey` values and returns them in outbound HTTP headers, enabling offline `VIEWSTATE` forging across clustered servers even after reboots or application pool recycles. On an internal server, PLUME CASTLE also deployed PHASEWIRE, a C# `global.asax` webshell.

#### StoreFront Auto-Generated Key Theft

On backend StoreFront IIS servers, PLUME CASTLE staged externally pre-compiled VB.NET assemblies tracked as FLOATWIRE directly into the Temporary ASP.NET Files directory. When requests to `Logout.aspx` supplied a hardcoded hex token in the `Sec-Ch-Ua-Mobile` header, FLOATWIRE read `System.Web.HttpRuntime.s_autogenKeys` from memory and wrote the keys into the HTTP response.

### Fileless Lateral Movement and WinRM Deserialization

PLUME CASTLE used COLDSTART to hijack legitimate web server and WinRM processes (`w3wp.exe` and `wsmprovhost.exe`) to launch stealthy lateral movement over WinRM and SMB, successfully hiding their network traffic without generating the usual command-line alerts. Using stolen privileged and systems-management service accounts, the actor chained multi-hop WinRM sessions across internal jump hosts, Microsoft System Center Configuration Manager (SCCM) servers, Exchange servers, and domain controllers.

### Privilege Escalation, Collection, and Exfiltration

Once COLDSTART was resident in IIS or WinRM process memory, PLUME CASTLE conducted extensive Active Directory and SMB reconnaissance. To harvest credentials without writing dumps to disk, the actor read Local Security Authority Subsystem Service (LSASS) memory directly from `w3wp.exe` and `wsmprovhost.exe` using `OpenProcess` and `ReadProcessMemory`. PLUME CASTLE then escalated privileges along two paths: pivoting from compromised SCCM service accounts to Domain Admin with harvested LSASS credentials, and moving from IIS into privileged accounts through Active Directory Certificate Services (ADCS) PKINIT certificate abuse. With elevated access, the actor retrieved sensitive proprietary files over remote SMB shares, staged compressed archives disguised as `.log` and `.logs` files in `C:\ProgramData`, and exfiltrated large volumes of reconnaissance data and intellectual property back out through the chained WinRM proxy path.

### Log Tampering, Defense Evasion, and Anti-Forensics

PLUME CASTLE went to great lengths to cover its tracks on compromised Windows web servers. The actor edited IIS web logs (`C:\inetpub\logs\LogFiles\W3SVC1\`) to delete lines showing malicious web requests. Even though those log entries were removed, editing closed log files days later updated their NTFS Master File Table (`$MFT`) timestamps, which exposed the tampering during forensic review. On SharePoint servers, the actor also deployed COLDSTART.MODULE.WINTER to patch Windows Antimalware Scan Interface (AMSI) and Event Tracing for Windows (ETW) directly in memory so security tools could not inspect subsequent activity. Finally, PLUME CASTLE used several COLDSTART cleanup modules to remove leftover traces: FRESHSTART zeroed out malicious code headers in RAM, FREEZETHAW unloaded the active.NET application domain to flush volatile code from memory, and RUBY and SLUSH altered file timestamps and overwrote temporary files with zeros before deleting them.

### Operational Patience, Dormancy, and Re-Entry

Across multiple intrusions, PLUME CASTLE demonstrated notable operational patience, halting activity for weeks at a time following defensive detections or between operational phases before returning to resume data collection. In one intrusion, after sustained COLDSTART command-and-control and Exchange reconnaissance, endpoint antivirus flagged a PEATWIRE assembly inside Temporary ASP.NET Files while defenders applied SharePoint security updates. Immediately following that detection, PLUME CASTLE ceased active operations in the environment for three weeks—only to return with a zero-day SharePoint authentication bypass (CVE-2026-56164) against `AddGallery.aspx` to bypass the new patches and re-establish COLDSTART in memory using encrypted session cookies. Similarly, during an intrusion via NetScaler and StoreFront servers, the actor repeatedly went quiet for weeks at a time after scrubbing historical IIS logs, before returning over its persistent appliance and web-tier footholds to stage and exfiltrate proprietary data via COLDSTART.

### Outlook and Implications

PLUME CASTLE has carried out technically disciplined operations consistent with PRC-nexus cyber espionage. Analysis of FLASHHILL and COLDSTART highlights specialized tooling built to maintain edge persistence and minimize detection. Combined with observed exploitation of a zero-day SharePoint flaw alongside n-day vulnerabilities, GTIG assesses with moderate confidence that PLUME CASTLE has effective vulnerability discovery and exploit development resources, or access to a consistent external exploit supply pipeline.

### Malware Analysis

#### COLDSTART: Modular In-Memory.NET Framework

COLDSTART is a multi-stage, memory-only C#.NET post-exploitation framework engineered to operate without writing functional PE payloads to disk. It contains nine core assemblies and 30 specialized functional modules.

Across multiple engagements, Mandiant identified two distinct Stage 0 hosting architectures that share an identical `System.Web.HttpRuntime.Cache` internal service bus:

**IIS Pipeline Orchestrator**: Inside the IIS web server process (`w3wp.exe`), `COLDSTART.CORE.ICE` runs a background thread that inserts a custom handler at the very front of the ASP.NET request pipeline. This puts the implant first in line to inspect incoming web requests—such as hits to `/_layouts/15/SignOut.aspx` —before legitimate server code ever sees them. The implant watches for encrypted HTTP cookies named after Windows DLLs and handles them in two ways based on their format. If a cookie contains dashes (`-`), `ICE` treats it as a multi-hop proxy request, decrypts the route with an AES key derived from the MD5 hash of the cookie name, and forwards traffic across internal web servers and WinRM endpoints. If the cookie has no dashes, ICE splits and reorders the data, decrypts and decompresses it (AES and GZip), and either calls a previously cached module or loads Stage 1.NET payloads straight into memory disguised as legitimate `System.Xml.Xsl.CompiledQuery` components.

**WinRM Self-Hosted HttpListener Orchestrator**: Forensic analysis of a wsmprovhost.exe crashed process revealed a many-module in-memory deployment of COLDSTART adapted for WinRM. Stage 0 used a minimal Base64/GZip stager (`Primitives.dll`) to load a standalone obfuscated System.Net.HttpListener C2 router (`System.Security.Cryptography.Primitives.dll`) listening directly on kernel `HTTP.sys` queues while explicitly loading `System.Web.ni.dll` so all Stage 1 and Stage 2 plugins continued sharing `HttpRuntime.Cache` unchanged. Stage 2 plugins were minimally recompiled to swap IIS web request handling (`HttpContext`) for standalone WinRM HTTP listener contexts (`HttpListenerContext`), while four active instances of COLDSTART.MODULE.FRESHSTART selectively wiped the in-memory PE headers of 88 loaded modules matching specific compilation timestamps to hinder memory forensics.

#### COLDSTART.CORE Infrastructure Modules and Post-Exploitation Plugins

**Stage 1: COLDSTART.CORE Infrastructure Modules**

Stage 1 (COLDSTART.CORE) establishes session cryptography, reassembles fragmented payloads inside `HttpRuntime.Cache` to evade request-size limits, constructs masqueraded dynamic assembly containers (`System.Xml.Xsl.CompiledQuery` and `EntityFrameworkDynamicProxies`), and dispatches Stage 2 methods via reflection.

| Component | Role | Capability Summary |
| --- | --- | --- |
| ICE | Stage 0 Webshell / Proxy | Injects an index-0 `SyncEventExecutionStep` into IIS `w3wp.exe` to intercept cookie-borne C2 traffic, route multi-hop HTTP proxy chains, and bootstrap Stage 1 modules into `HttpRuntime.Cache`. |
| PILOTLIGHT | Session Cryptography | Generates an ephemeral AES-128 session key and token, encrypts them with a hardcoded RSA-2048 public key, returns the ciphertext in cookies, and caches the session key. |
| EMBER | Crypto & Compression | Self-registers its Module instance in `HttpRuntime.Cache` as a shared service providing AES-128 encryption/decryption, Base64 padding alignment, and GZip compression for payloads over 300 bytes. |
| THERMOSTAT | Execution Dispatcher | Resolves staged assemblies from `HttpRuntime.Cache`, invokes EMBER for decryption, and reflectively executes attacker-specified modules, types, and methods via `InvokeMember`. |
| BACKFIRE | Fragment Aggregator | Carries ~4 KB Base64-encoded encrypted chunks across sequential HTTP GET requests and appends them to target keys in `HttpRuntime.Cache` to assemble Stage 2 binaries in memory. |
| JUMPSTART | Stage 1 Container | Uses `Reflection.Emit` to build an in-memory dynamic assembly named `System.Xml.Xsl.CompiledQuery`, mimicking compiled ASP.NET XSLT code to host Stage 1 components. |
| GLOWPLUG | Stage 2 Container | Creates a dynamic assembly named `EntityFrameworkDynamicProxies`, decrypts Stage 2 plugins via EMBER, and maps them into `HttpRuntime.Cache` as `EntityProxyModule` instances. |
| SLATE | Single-POST Stager | Extracts complete encrypted payloads from HTTP POST parameters (`<random_string>.log`) and inserts them into `HttpRuntime.Cache` under a static GUID key in a single request. |
| LENS | GUID Execution Trigger | Retrieves a pre-staged payload from `HttpRuntime.Cache` by static GUID and passes the binary and hardcoded encrypted metadata to THERMOSTAT for execution. |

Table 1: Summary of COLDSTART Stage 0 and Stage 1 (COLDSTART.CORE) components

**Stage 2: COLDSTART.MODULE Post-Exploitation Plugins**

Once Stage 1 is initialized, PLUME CASTLE deploys specialized Stage 2 (COLDSTART.MODULE) plugins to conduct host, Active Directory, and SharePoint reconnaissance, and to move laterally over WinRM, SMB, WMI, and COM. Additional modules wrap command output inside fake SharePoint "Sign Out" HTML pages (GRANITE), exfiltrate files in chunked `Content-Type: image/jpeg` streams tracked via an `_HPVN` cookie (SOAPSTONE), disable AMSI and ETW via in-memory patching (WINTER), and wipe PE headers from process memory (FRESHSTART).

| Component | Role | Capability Summary |
| --- | --- | --- |
| FREEZETHAW | Dispatch & Cache Lifecycle | Polymorphic reflective dispatcher parsing five null-delimited arguments to invoke private static methods or unload the active `AppDomain`. |
| OPAL | Dispatch & Cache Lifecycle | Multi-threaded background task manager scheduling long-running Stage 2 jobs on detached worker threads without blocking IIS or WinRM request pools. |
| GLACIER | Dispatch & Cache Lifecycle | Central `HttpRuntime.Cache` manager providing standardized listing, insertion, retrieval, and compressed state sharing across modules. |
| LIMESTONE | Dispatch & Cache Lifecycle | Extracts volatile `Type`, `Module`, and `Assembly` references from the local `AppDomain` into `HttpRuntime.Cache` and wipes `LocalStore` traces. |
| BLACKICE | Host, Process & Token Recon | Collects OS version, hostname, logical drives, active username, and `WindowsPrincipal` administrative token elevation status. |
| PEBBLE | Host, Process & Token Recon | Profiles physical RAM, swap space, and memory load thresholds via `GlobalMemoryStatusEx`. |
| MOONSTONE | Host, Process & Token Recon | Inventories running processes (PID, start time, image path), spawns redirected child processes (WinRM variant), and terminates target PIDs via `Process.Kill`. |
| SNOWDRIFT | Host, Process & Token Recon | Enumerates interactive workstation user sessions, logon domains, and logon controllers via `netapi32.dll!NetWkstaUserEnum`. |
| MARBLE | Host, Process & Token Recon | Passive Local Security Authority (LSA) inspector enumerating active sessions and cached Kerberos ticket metadata without dumping raw keys. |
| CHILL | Host, Process & Token Recon | Brute forces internal process handle tables to identify and pin open, privileged Windows security tokens in memory for subsequent impersonation. |
| JADE | AD & Network Discovery | Queries Active Directory LDAP via `System.DirectoryServices` to audit Users, Groups, Group Policy Objects (GPOs), and DACL/SACL permission paths. |
| TUNDRA | AD & Network Discovery | Profiles network adapters, MAC addresses, DNS servers, and active TCP/UDP connections via `NetworkInterface` and `IPGlobalProperties`. |
| TOEPICK | AD & Network Discovery | Evasive in-memory `netstat` emulator reflectively invoking internal.NET `SafeHandle` wrappers around `GetExtendedTcpTable` and `GetExtendedUdpTable`. |
| ICEDCOFFEE | AD & Network Discovery | Scans remote endpoints over SMB (port 445) and polls `NetLocalGroupGetMembers` to map remote local Administrators group memberships. |
| GARNET | Lateral Movement & Tunneling | Enumerates network drives and authenticates to remote SMB/IPC$ shares using custom credentials via mpr.dll (`WNetOpenEnum`, `WNetAddConnection2A`). |
| SQUALL | Lateral Movement & Tunneling | Reflective `secur32.dll` Security Support Provider Interface (SSPI) bridge supporting Kerberos/Negotiate authentication and encrypted WinRM messaging. |
| DIAMOND | Lateral Movement & Tunneling | Queries and terminates local or remote processes via `Win32_Process` Windows Management Instrumentation (WMI) scopes with custom credentials. |
| FLINT | Lateral Movement & Tunneling | Generic COM wrapper instantiating arbitrary `ProgID` classes (`Type.GetTypeFromProgID`); abused to forge ADCS certificates. |
| SOLSTICE | Lateral Movement & Tunneling | Asynchronous TCP and `SslStream` tunneler integrating with the Windows Certificate Store for lateral port-forwarding and encrypted egress. |
| ALABASTER | Data & Database Collection | Reflects into `Microsoft.SharePoint.Administration` (`SPWebApplication`, `SPDatabase`) to harvest SharePoint SQL connection strings and credentials. |
| COBBLE | Data & Database Collection | Connects to Microsoft SQL Server instances (`System.Data.SqlClient`) to execute queries, extract schemas/rows, and compress results with `DeflateStream`. |
| TOPAZ | Data & Database Collection | Recursively scans directories for files matching specified text keywords or byte sequences. |
| OBSIDIAN | File I/O, Staging & Exfil | Inbound block-accumulating dropper that decrypts HTTP POST parameter chunks via cached helpers and appends them sequentially to local disk files. |
| RUBY | File I/O, Staging & Exfil | File I/O coordinator supporting read, write, search, truncate, MD5 hashing, and `kernel32.dll!SetFileTime` timestomping via `SafeHandles`. |
| SOAPSTONE | File I/O, Staging & Exfil | Reads targeted files in 8 KB chunks, encrypts them via cached routines, and streams them out over HTTP response bodies while tracking state in cookies. |
| GRANITE | File I/O, Staging & Exfil | Encapsulates encrypted module output (`var u = "<output>";`) inside a realistic decoy SharePoint " `Sign Out` " HTML/CSS/JavaScript response page. |
| WINTER | Evasion & Anti-Forensics | Manually parses in-memory export directories of `amsi.dll` and `ntdll.dll` to patch `AmsiScanBuffer` and `EtwEventWrite` prologues. |
| SAPPHIRE | Evasion & Anti-Forensics | Universal managed-to-unmanaged Win32 API resolver (`UnsafeNativeMethods`) enabling native memory, thread, and token calls with zero static P/Invoke imports. |
| FRESHSTART | Evasion & Anti-Forensics | Counter-forensic memory scrubber scanning process virtual memory for PE headers matching specified `TimeDateStamp` values and zeroing them in RAM. |
| SLUSH | Evasion & Anti-Forensics | File administration tool combining directory traversal and timestomping with zero-fill secure file shredding prior to deletion. |

Table 2: Summary of COLDSTART Stage 2 (COLDSTART.MODULE) post-exploitation plugins

#### FLASHHILL: Tampered Bootloader

The observed FLASHHILL samples are 32-bit x86 FreeBSD BTX demand-paged a.out bootkits written in C that replace `/flash/boot/loader` on NetScaler appliances. Across the two analyzed variants, the core bootkit architecture remains unchanged while operational tradecraft evolved: an earlier build (compiled May 2025) retains a generic FreeBSD 1.1 loader banner (`bsd@`), whereas a subsequent build (compiled July 2025) spoofs a NetScaler bootstrap banner (`NS1.2`) and introduces file timestomping (`touch -r`) alongside updated artifact paths. Because NetScaler appliances persist only `/flash` and `/var` across reboots—loading the root filesystem into volatile RAM on every boot from a compressed Memory File System (MFS) image (`md_image`) embedded inside the kernel—traditional modifications to `/netscaler`, `/etc`, or `/usr/bin` disappear upon reboot.

FLASHHILL solves this by leaving all hardware enumeration, Forth script parsing, and filesystem routines in the NetScaler bootstrap loader untouched, adding only two hooks at the end of the bootloader's `elf32_loadfile` and `elf64_loadfile` routines. Immediately after the kernel and `md_image` MFS root filesystem are mapped into physical RAM and just before control transfers to the kernel entry point, FLASHHILL decrypts its search patterns and payloads using a per-variant 20-byte repeating XOR key and executes five in-memory patching routines without modifying the underlying compressed kernel file on `/flash`:

-   Startup Script Part 1 Overwrite (`/netscaler/nsstart.sh`): Scans RAM for `# NetScaler Startup script - part 1` and overwrites the opening header comments (195 or 272 bytes depending on the variant) with commands that drop an AES-128-ECB encrypted PHP webshell returning HTTP 401. One variant writes the webshell to `/var/netscaler/logon/LogonPoint/Logon.htm`, while the other writes it to `/var/netscaler/gui/vpn/mtmedia.html` and timestomps it against `/var/netscaler/gui/vpn/index.html`.
    
-   Apache PHP Engine Re-Enablement (`/etc/httpd.conf`): Scans RAM for `php_flag engine off` and writes # to the preceding byte (`#php_flag engine off`) without altering file size.
    
-   Apache File-Match Access Bypass (`/etc/httpd.conf`): Locates `<FilesMatch \.php$>`, scans forward to Require all denied, and overwrites the preceding byte with # (`#Require all denied`).
    
-   In-Memory Archiver Replacement (`/usr/bin/tar`): Scans RAM for `\x7fELF` headers paired with the 57-byte `bsdtar` usage banner, rewinding to overwrite `/usr/bin/tar` in RAM with an embedded 59,448-byte SMOKEHILL ELF binary.
    
-   Startup Script Part 2 Overwrite (`/netscaler/nsstartpe.sh`): Scans RAM for `# NetScaler Startup script - part 2` and overwrites the opening comments (180 or 277 bytes depending on the variant) to create `/flash/nsconfig/.sigchk.disabled` (disabling NetScaler signature verification), copy `/bin/sh` to `/var/python/bin/sh` or `/var/python/bin/pyrs` as an SUID-root shell (`chmod +s`), append `AddType application/x-httpd-php .htm` or `.html` (matching the dropped webshell's extension) to /etc/httpd.conf, and gracefully reload Apache. In the later variant, the injected script also timestomps the previous shell with SUID permissions (`/var/python/bin/pyrs`) to the modified timestamp for `/var/python/bin/python` and `/etc/httpd.conf` to the modified timestamp for `/etc/rc.conf`.
    

**SMOKEHILL: Trojanized FreeBSD Archiver for Upgrade Persistence**

SMOKEHILL is a 64-bit FreeBSD dynamically linked ELF executable compiled from open-source `bsdtar 3.4.2` (`libarchive 3.4.2`) and written over `/usr/bin/tar` in volatile MFS RAM on every boot by FLASHHILL. While FLASHHILL survives standard reboots from `/flash/boot/loader`, a NetScaler firmware upgrade extracts a clean bootloader from `bootloader.tgz` over `/flash/boot/loader`, which would normally eradicate the bootkit.

Across both FLASHHILL variants, the embedded SMOKEHILL binaries are functionally identical, differing only in their per-build 20-byte repeating XOR keys and `.gnu_debuglink` CRC32 values. SMOKEHILL retains full `bsdtar` archive creation, listing, and extraction functionality so routine appliance operations succeed without error, while adding entry and exit hooks obfuscated with its 20-byte repeating XOR key:

-   Command-Line Inspection: On startup, SMOKEHILL decrypts `bootloader.tgz` and checks whether it appears in the command-line arguments.
    
-   Pre-Extraction Backup: When invoked during a firmware upgrade to extract bootloader.tgz, SMOKEHILL executes `cp /flash/boot/loader /flash/boot/loader.bak` to preserve the malicious FLASHHILL binary on `/flash`.
    
-   Clean Archive Extraction: SMOKEHILL performs normal `bsdtar` extraction, allowing the upgrade script to write NetScaler’s legitimate bootloader to `/flash/boot/loader` without error.
    
-   Post-Extraction Restoration: Immediately prior to process exit, SMOKEHILL executes `mv /flash/boot/loader.bak /flash/boot/loader`, overwriting the newly upgraded bootloader with FLASHHILL and removing the `.bak` artifact.
    

**WINDHILL: Apache Module Backdoor and Log Suppressor**

WINDHILL is a 64-bit FreeBSD shared object (`mod_auth_main.so`) compiled for Apache HTTP Server 2.4. Exporting an Apache module structure named `authnx_module`, WINDHILL initializes three Apache Portable Runtime (APR) shared memory segments and global mutexes to coordinate state, task queues, and output across independent Apache worker processes, alongside a `cache_auth` input filter that replays non-malicious request bodies back to legitimate handlers so normal VPN portal traffic is uninterrupted.

-   **Active Access-Log Suppression:** WINDHILL hooks Apache's transaction logging phase. Whenever Apache processes a WINDHILL request or returns an HTTP 202 Accepted (`Content-Type: text/plain`) backdoor response, the hook terminates logging for that transaction, leaving zero entries in `access_log`.
    
-   **Two-Stage RC4 Handshake and Dynamic Reconfiguration:** Initial client requests must match a compiled-in theme URI prefix (`/logon/themes/<REDACTED_THEME>/tmindex.html`), specific User-Agent and Accept-Encoding headers, and a six-byte body marker (`127546`), followed by Base64-encoded data encrypted with a static RC4 key and validated against a 16-byte marker (`1111111111111111`). Upon validation, WINDHILL reads 32 bytes from `/dev/urandom` to establish two 16-byte session keys and adopts a dynamic client-supplied operational configuration—updating its active URI path, User-Agent, Accept-Encoding, body magic offset/bytes, and response wrappers in APR shared memory across all workers. Subsequent operational tasking uses dual-layer RC4 encryption.
    
-   **Post-Exploitation and Tunneling Capabilities:** A background worker thread dispatches four task types: shell command execution via `popen` (capturing up to 256 KB), file management (`stat`, `read`, write with `fdatasync`, `seek`, `ftruncate`), keepalive pings, and an asynchronous `select()` -driven TCP proxy supporting DNS resolution (`gethostbyname`) and up to 20 concurrent virtual channels for internal network pivoting. Because the initial handshake uses a static RC4 key, capturing the handshake in network traffic—or extracting the unencrypted 4,096-byte APR shared memory segment from host memory—enables full retrospective decryption of session traffic.  
    

**Webshells: PEATWIRE, FLOATWIRE, and PHASEWIRE**

To bridge perimeter access into persistent ASP.NET control on backend Windows IIS servers, PLUME CASTLE utilized three companion.NET webshells:

-   **PEATWIRE**: An MSIL DLL targeting Microsoft SharePoint (`/_layouts/15/SignOut.aspx`) that inspects the `request-id` header for a hardcoded GUID and exfiltrates `ValidationKey` and `DecryptionKey` (`system.web/machineKey`) in outbound `SPRequestGuid` and request-id response headers for offline `VIEWSTATE` forging.
    
-   **FLOATWIRE**: A VB.NET compiled ASP.NET page assembly staged into StoreFront Temporary ASP.NET Files (`logout_aspx::ProcessRequest`) that checks the `Sec-Ch-Ua-Mobile` request header for a hardcoded token and returns `System.Web.HttpRuntime.s_autogenKeys` in the HTTP response.
    
-   **PHASEWIRE**: A C# webshell compiled from a malicious `global.asax` file (`Application_AuthenticateRequest`) that intercepts requests carrying `request-id: 1`, decrypts the HTTP body with a hardcoded AES-128 key and IV, and executes payloads via `BinaryFormatter` deserialization.
    

### Remediation and Hardening

Because PLUME CASTLE pairs volatile, memory-only implants and stolen ASP.NET cryptographic keys on Windows servers with firmware-upgrade-resistant bootkits on FreeBSD edge appliances, standard patching, rebooting, or configuration resets alone will not evict the threat actor once access is established. Defenders should apply the following remediation and hardening measures across SharePoint, IIS, Windows, and NetScaler environments:

**Apply Security Updates**

-   **Patch Microsoft SharePoint Servers:** Apply the latest Microsoft cumulative updates addressing CVE-2026-56164, ensuring SharePoint Server Subscription Edition (build `16.0.19725.20434` or later), SharePoint Server 2019 (build `16.0.10417.20175` or later), and SharePoint Server 2016 (build `16.0.5561.1001` or later) are updated across all web farm nodes.
    

**SharePoint and IIS Configuration Hardening**

-   **Disable Anonymous Access:** Because early ASP.NET page-lifecycle authentication bypasses rely on unauthenticated requests reaching the `Init` phase, disable anonymous access across external-facing SharePoint web applications and restrict anonymous access to the `/_layouts/15/` directory unless strictly required for business operations.
    
-   **Restrict Legacy Deserialization and Audit SafeControls:** Disable `UseLegacyTypeHandling` in SharePoint configurations to block insecure deserialization through `SPObjectStateFormatter`, and audit `SafeControls` policies across web applications.
    
-   **Audit Global.asax, Temporary ASP.NET Files, and Rotate Keys Twice:** Inspect IIS and SharePoint application roots for unauthorized modifications to `Global.asax`, and audit `Temporary ASP.NET Files` staging directories on SharePoint and StoreFront servers for rogue compiled assemblies (`App_global.asax.*.dll`, `App_Web_signout.aspx.*.dll`, `App_Web_*.dll`) or tampered `.compiled` manifests created outside maintenance windows. If PEATWIRE or FLOATWIRE compromise is suspected, rotate ASP.NET `MachineKey` values **twice** across all clustered nodes after patching and evicting malicious assemblies to invalidate offline-forged `VIEWSTATE` and authentication tokens.
    

**Network, Egress, and WAF Defenses**

-   **Monitor Vulnerable SharePoint Endpoints and Header Anomalies:** Deploy Web Application Firewall (WAF) rules to monitor or block unauthenticated HTTP POST requests targeting `/_layouts/15/AddGallery.aspx` and `/_layouts/15/ToolPane.aspx`. Apply rate-limiting and behavioral monitoring on `AddGallery.aspx`, as static geo-blocking is ineffective against traffic routed through compromised SOHO router obfuscation networks (OBF).
    
-   **Scrutinize Outbound Response Headers:** Configure network or WAF detections for outbound HTTP responses carrying server `ValidationKey` or `DecryptionKey` material inside `SPRequestGuid` or `request-id` headers, as well as anomalous cookie-heavy requests hitting `/_layouts/15/SignOut.aspx`.
    
-   **Enable IIS Enhanced Logging for Custom HTTP Headers:** Default IIS W3C logs (such as `W3SVC1`) omit custom HTTP request and response headers unless explicitly configured. To retain visibility into PEATWIRE and PHASEWIRE activity, enable IIS Enhanced Logging to record custom request and response headers including `request-id` and `SPRequestGuid`, or log full HTTP headers at an upstream reverse proxy or WAF.
    
-   **Restrict Web-Tier Lateral Egress:** Block IIS worker processes (`w3wp.exe`) on SharePoint and StoreFront servers from initiating outbound connections over SMB (TCP port 445), WinRM (TCP ports 5985 and 5986), and RPC (TCP port 135) to internal infrastructure unless explicitly required.
    

**Endpoint Detection, AMSI Integration, and Memory Preservation**

-   **Enable Full AMSI Request Scanning:** Enable Antimalware Scan Interface (AMSI) integration for SharePoint and IIS worker processes with `Request Body Scan` set to `Full` so inbound HTTP POST payloads and fileless in-memory MSIL compilations are inspected prior to execution.
    
-   **Preserve Full Process Memory Prior to Restarting:** Before recycling IIS application pools or restarting suspect hosts, capture full memory crash dumps of active `w3wp.exe` and `wsmprovhost.exe` processes to preserve unscrubbed COLDSTART assemblies, `HttpRuntime.Cache` staging entries, and C2 namespaces for forensic extraction.
    
-   **Monitor Runtime, Event Log, and ADCS Telemetry:** Monitor `w3wp.exe` and `wsmprovhost.exe` for abnormal child processes, dynamic assembly loads (`System.Xml.Xsl.CompiledQuery`, `EntityFrameworkDynamicProxies`), PowerShell deserialization gadgets (`SettingsPropertyValue`, XAML `<ObjectDataProvider>`), Windows Application log Event ID `1316` (`Event code: 4009` ViewState verification failures), and unauthorized Active Directory Certificate Services (ADCS) certificate enrollments.
    

**Compromised NetScaler Appliances Remediation**

-   **Audit NetScaler Configurations for Unauthorized Header-Based Policies:** Inspect `/nsconfig/ns.conf`, archived `ns.conf` backups, and high-availability (HA) configuration synchronization logs for unauthorized Content Switching (`add cs policy`) or authentication (`add authentication Policy`) rules matching custom HTTP headers such as `Sec-Fetch-VpnAuth` and `Sec-Fetch-Vpnmfa`. PLUME CASTLE added hardcoded header-matching policies to route traffic to internal targets and bypass MFA, and these entries can persist across HA synchronization or configuration backups if restored blindly onto rebuilt appliances.
    
-   **Assess Compromise Status Using NetScaler Console IoC Detection:** Organizations can use the [NetScaler Console Indicators of Compromise (IoC) feature](https://community.citrix.com/techzone-blogs/110_security-updates/understanding-netscaler-indicators-of-compromise-what-the-ioc-feature-does-how-it-evolves-and-how-to-interpret-results/) to run centralized scans for known exploitation artifacts across managed NetScaler ADC and Gateway instances. Because NetScaler notes that a "No Compromise Detected" result does not guarantee an appliance is clean, defenders should also inspect appliances for PLUME CASTLE tampering in the following files:
    
    -   `/flash/boot/loader`
        
    -   `/flash/nsconfig/.sigchk.disabled`
        
    -   `/netscaler/nsstart.sh`
        
    -   `/netscaler/nsstartpe.sh`
        
    -   `/etc/httpd.conf`
        
    -   `/var/python/bin/sh` (v1.1)
        
    -   `/var/python/bin/pyrs` (NS1.2)
        
    -   `/var/netscaler/logon/LogonPoint/Logon.htm` (v1.1)
        
    -   `/var/netscaler/gui/vpn/mtmedia.html` (NS1.2)
        
    -   Unexpected Apache modules (`mod_auth_main.so` or `authnx_module`).
        
-   **Cleaning and Recovering Compromised Devices:** Because SMOKEHILL hooks `/usr/bin/tar` in RAM to back up and restore `/flash/boot/loader` during `bootloader.tgz` extraction, neither standard NetScaler firmware upgrades nor standard configuration resets (`clear ns config full`) will remove FLASHHILL. When compromise is suspected, NetScaler recommends following its incident response guidance in [CTX694799](https://support.citrix.com/external/article/CTX694799/steps-to-take-if-netscaler-adc-is-suspec.html): preserve forensic evidence first (VPX snapshots, system time and NTP settings, local and remote logs, a technical support bundle, Packet Engine NSPPE core dumps, and disk imaging for physical appliances), isolate affected nodes, and rebuild rather than attempting to clean the appliance in place:
    
    -   Virtual appliances (VPX): Destroy the compromised virtual machine and virtual disk, deploy a fresh VPX instance from trusted installation media running patched firmware, and rebuild the configuration cleanly.
        
    -   Multi-tenant appliances (SDX): Perform an SDX factory reset, which clears the bootkit, then redeploy patched VPX instances cleanly.
        
    -   Physical appliances (MPX): Because self-service configuration resets and upgrades do not reliably clear a compromised `/flash/boot/loader`, engage NetScaler Support for recovery assistance.
        

-   NetScaler recommends restoring only verified pre-compromise configuration backups and rotating all exposed secrets, including local administrative accounts (`nsroot`), Key Encryption Keys (KEK), SSL/TLS certificates and private keys, and back-end LDAP, RADIUS, and Active Directory service credentials. Mandiant additionally recommends halting High Availability (HA) synchronization and auditing peer nodes independently to prevent unauthorized `ns.conf` policies from replicating across the cluster.
-   **Sanitize Hardware Appliances Before RMA or Decommissioning:** Before returning a compromised physical NetScaler MPX appliance for RMA or decommissioning it, follow [NetScaler's MPX data-wiping documentation](https://docs.netscaler.com/en-us/netscaler-hardware-platforms/mpx/wiping-your-data-before-sending-your-adc-appliance.html) to scrub proprietary configurations, certificates, and logs from `/flash` and `/var` (noting NetScaler's warning that interrupting the wipe procedure can leave an appliance unbootable). Treat this procedure as data sanitization prior to hardware return or support-assisted bare-metal recovery rather than a standalone self-service bootkit cleanup.
    

### Indicators of Compromise (IOCs)

To assist the wider community in hunting and identifying activity outlined in this blog post, we have included indicators of compromise (IOCs) in a [GTI Collection](https://www.virustotal.com/gui/collection/dea901294b8c00a5801dd36f71b09958f7340e7c5091838a6a804844cae18cf1) for registered users.

#### Network Indicators

|     |     |
| --- | --- | 
| **Indicator** | **Description** |
| 104.175.8\[.\]179 | Suspected Obfuscation Network IP |
| 104.190.218\[.\]248 | Suspected Obfuscation Network IP |
| 104.195.140\[.\]74 | Suspected Obfuscation Network IP |
| 104.33.27\[.\]217 | Suspected Obfuscation Network IP |
| 104.34.182\[.\]166 | Suspected Obfuscation Network IP |
| 108.204.95\[.\]81 | Suspected Obfuscation Network IP |
| 134.215.20\[.\]85 | Suspected Obfuscation Network IP |
| 136.25.55\[.\]216 | Suspected Obfuscation Network IP |
| 136.30.3\[.\]71 | Suspected Obfuscation Network IP |
| 141.134.17\[.\]224 | Suspected Obfuscation Network IP |
| 142.196.99\[.\]19 | Suspected Obfuscation Network IP |
| 149.75.160\[.\]10 | Suspected Obfuscation Network IP |
| 162.221.31\[.\]13 | Suspected Obfuscation Network IP |
| 2.249.119\[.\]198 | Suspected Obfuscation Network IP |
| 204.57.248\[.\]246 | Suspected Obfuscation Network IP |
| 24.113.137\[.\]50 | Suspected Obfuscation Network IP |
| 50.246.30\[.\]1 | Suspected Obfuscation Network IP |
| 76.132.44\[.\]17 | Suspected Obfuscation Network IP |

Table 3: Network Indicators

### Detections

#### YARA Rules

#### NetScaler Implants (FLASHHILL, SMOKEHILL, and WINDHILL)

**FLASHHILL**

```ruby
rule G_Bootkit_FLASHHILL_1 {
   meta:
   author = "Google Threat Intelligence Group (GTIG)"
   
 strings:
   $s_bootstrap = "FreeBSD/x86 bootstrap loader\x00" ascii
   $c_xor_loop = { BA 14 00 00 00 89 C8 89 D6 31 D2 F7 F6 8A 44 15 ?? 30 04 19 41 3B 4D ?? 75 ?? }
   $c_orchestrator = { 55 89 E5 56 53 8B 75 08 8B 5D 0C 53 56 E8 ?? ?? ?? ?? 53 56 E8 ?? ?? ?? ?? 53 56 E8 ?? ?? ?? ?? 53 56 E8 ?? ?? ?? ?? 83 C4 20 89 5D 0C 89 75 08 8D 65 F8 5B 5E C9 E9 ?? ?? ?? ?? }
   $c_tar_patch = { 55 89 E5 57 56 53 83 EC ?? C6 45 F0 ?? C6 45 F1 ?? C6 45 F2 ?? C6 45 F3 ?? 8D 7D ?? BE ?? ?? ?? ?? FC B9 ?? 00 00 00 F3 A5 A4 6A 04 8D 45 F0 50 E8 ?? ?? ?? ?? 6A ?? 8D 45 ?? 50 E8 ?? ?? ?? ?? }
   $c_httpd_filesmatch = { 55 89 E5 57 56 53 83 EC ?? 8D 7D ?? BE ?? ?? ?? ?? FC A5 A5 A5 A5 66 A5 A4 8D 7D ?? BE ?? ?? ?? ?? A5 A5 A5 A5 66 A5 C6 45 F1 ?? C6 45 F2 ?? C6 45 F3 ?? 6A 13 8D 45 ?? 50 E8 ?? ?? ?? ?? 6A 12 8D 45 ?? 50 E8 ?? ?? ?? ?? 6A 03 8D 45 F1 50 E8 ?? ?? ?? ?? }
   $c_httpd_phpflag = { 55 89 E5 57 56 53 83 EC ?? 8D 7D ?? BE ?? ?? ?? ?? FC A5 A5 A5 A5 66 A5 A4 C6 45 F1 ?? C6 45 F2 ?? C6 45 F3 ?? 6A 13 8D 5D ?? 53 E8 ?? ?? ?? ?? 6A 03 8D 45 F1 50 E8 ?? ?? ?? ?? }
 condition:
   filesize < 1MB
   and (uint32(0) == 0x0086010B and uint32(0x2002) == 0x01585442)
   and $s_bootstrap
   and $c_xor_loop
   and 3 of ($c_orchestrator, $c_tar_patch, $c_httpd_*)
}
```

**SMOKEHILL**

```bash
rule G_Archiver_SMOKEHILL_3 {
    meta:
        author = "Google Threat Intelligence Group"


    strings:
        $xor_fn = {
        85 f6 7e ?? 89 f6 31 c9 49 b8 cd cc cc cc cc cc
        cc cc 48 89 c8 49 f7 e0 48 c1 ea 02 48 83 e2 fc
        48 8d 04 92 48 f7 d8 8a 84 01 [4] 30 04 0f 48
        ff c1 48 39 ce 75 ??
    }


    $xor_inline = {
        ( c6 45 ?? ?? | c6 85 [4] ?? )
        b9 01 00 00 00 be [4] 48 bf cd cc cc cc cc cc
        cc cc 48 89 c8 48 f7 e7 48 c1 ea 02 48 83 e2 fc
        48 8d 04 92 48 f7 d8 8a 04 06 30 [2-6] 48 ff c1
        48 ff c6 48 83 f9 ??
    }


    $bsdtar_usage = "-c Create  -r Add/Replace  -t List  -u Update  -x Extract" ascii
    $bsdtar_sym = "archive_read_extract2" ascii fullword
    $imp_system = { 00 73 79 73 74 65 6d 00 }
    $imp_strstr = { 00 73 74 72 73 74 72 00 }


    $plain_tgz = "bootloader.tgz" ascii
    $plain_bak = "/flash/boot/loader.bak" ascii


    condition:
        uint32(0) == 0x464c457f
        and filesize < 5MB
        and 1 of ($bsdtar_*)
        and (
        any of ($xor_*)
        or (all of ($imp_*) and any of ($plain_*))
        )
}
```

**WINDHILL**

```ruby
rule G_APT_Backdoor_WINDHILL_1 {
    meta:
        author = "Google Threat Intelligence Group"

    strings:
    $api_filter = "ap_register_input_filter" ascii fullword
    $api_handler = "ap_hook_handler" ascii fullword
    $api_popen = "popen" ascii fullword
    $s_filter = "cache_auth" ascii fullword
    $s_popen_err = "popen err" ascii fullword
    $s_themes = "/logon/themes/" ascii
    $s_mod = "authnx_module" ascii fullword
    $k_rc4_1 = "QKabcdeDg12L" ascii fullword
    $k_rc4_2 = "123123123123" ascii fullword
    $c_magic = { 48 8B 45 ?? 48 83 C0 20 BA 10 00 00 00 48 8D 35 [4] 48 89 C7 E8 [4] 85 C0 }
    $c_rc4_use = { BE ?? 00 00 00 48 8D 3D [4] E8 [4] 8B 55 ?? 48 8B 45 ?? 89 D6 48 89 C7 E8 }
  condition:
    uint32(0) == 0x464c457f and
    uint16(0x10) == 3 and
    filesize < 2MB and
    all of ($api_*) and
    (
      (any of ($k_rc4_*) and 1 of ($s_*)) or
      3 of ($s_*) or
      (all of ($c_*) and 1 of ($s_*))
    )
}
```

#### ASP.NET Webshells (PEATWIRE, FLOATWIRE, and PHASEWIRE)

**PEATWIRE**

```python
rule G_Credtheft_PEATWIRE_1 {
    meta:
        author = "Google Threat Intelligence Group"
       
    strings:
        $s1 = "get_Headers" ascii wide
        $s2 = "get_ValidationKey" ascii wide
        $s3 = "get_DecryptionKey" ascii wide
        $s4 = "system.web/machineKey" ascii wide
        $s5 = "SPRequestGuid" ascii wide
        $s6 = "request-id" ascii wide
    
    condition:
        uint16(0) == 0x5A4D and 
        all of ($s*)
}
```

```swift
rule G_Credtheft_PEATWIRE_2 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
        $str1 = "~/_layouts/15/SignOut.aspx" ascii wide
        $str2 = "~/_layouts/15/errorv15.master" ascii wide
        $str3 = "signout_pagetitle_15" ascii wide
        $str4 = "function _spBodyOnLoad()" ascii wide
        $str5 = "Microsoft.SharePoint.WebControls" ascii wide
        $key1 = "xSnffF4OXMGl"
        $key2 = "j3xb7CTvPXAB"
  condition:
  	(uint16(0) == 0x5A4D and uint32(uint32(0x3C)) == 0x00004550) and all of ($str*) and any of ($key*)
}
```

**FLOATWIRE**

```ruby
rule G_Credtheft_FLOATWIRE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    $p00_0 = {72??0100701f286f??00000a146f??00000a74??00001b28??00000a6f??00000a03}
    $p00_1 = {d0??00000128??00000a72??0100701f286f??00000a146f??00000a74??00001b28??00000a}
  condition:
    all of them
}
```

**PHASEWIRE**

```ruby
rule G_BackdoorWebshell_PHASEWIRE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
        $p00_0 = {066f??00000a1673??00000a0b73??00000a0728??00000a26}
        $p00_1 = {6f??00000a1673??00000a0b73??00000a0728??00000a26de}
  condition:
    all of them
}
```

#### COLDSTART Framework

Because COLDSTART runs in process memory, these rules can be run on executables carved out of memory dumps to identify memory-resident malware.

**COLDSTART Stage 1 (COLDSTART.CORE)**

```ruby
rule G_Hunting_Framework_COLDSTART_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
        $s1 = "HttpContext" fullword
        $s2 = "HttpCookie" fullword
        $s3 = "HttpResponse" fullword
        $s4 = "HttpRuntime" fullword
        $s5 = "AppendCookie" fullword
        $s6 = "get_Response" fullword
        $s7 = "get_Cache" fullword
        $s8 = "get_Current" fullword
        $s9 = "CacheDependency" fullword
        $s10 = "TimeSpan" fullword
        $s11 = "FromHours" fullword
        $s12 = "System.Web.Caching" fullword
        $s13 = "Base64"
    condition:
        filesize < 100KB and
        uint16(0) == 0x5A4D and uint32(uint32(0x3C)) == 0x00004550 and
        uint32(uint32(0x3c)+0xe8+(((uint16(uint32(0x3C)+0x18)-0x010B)>>8)*0x10)) > 0 and
        uint32(uint32(0x3c)+0xec+(((uint16(uint32(0x3C)+0x18)-0x010B)>>8)*0x10)) == 72 and
        all of them
}


rule G_Hunting_Framework_COLDSTART_2 {
    meta:
        author = "Google Threat Intelligence Group"


    strings:
        $c = { 14 7E [4] 23 00 00 00 00 00 00 00 ?? 28 [4] 6F [4-64] 73 [4] 6F [4] 2A }
    condition:
        filesize < 15MB and
        uint16(0) == 0x5A4D and uint32(uint32(0x3C)) == 0x00004550 and
        uint32(uint32(0x3c)+0xe8+(((uint16(uint32(0x3C)+0x18)-0x010B)>>8)*0x10)) > 0 and
        uint32(uint32(0x3c)+0xec+(((uint16(uint32(0x3C)+0x18)-0x010B)>>8)*0x10)) == 72 and
        $c
}


rule G_Backdoor_COLDSTART_ICE_1 {
    meta:
        author = "Google Threat Intelligence Group"
        
    strings:
    	$c_transform = { 5A 20 ?? ?? ?? ?? 66 58 65 65 20 ?? ?? ?? ?? 5A }


        $c_dynamic_emit = { 73 A1 00 00 0A 13 ?? [0-100] 6F A3 00 00 0A }
 
        $o1 = "CouncilorUnpertainingTelchinesNoncondescendingly" ascii
        $o2 = "FilthifyingHypothenuseWinterkillingProrogator" ascii
        $o3 = "ExauthorizeImmeasurabilitySymbology" ascii
        $o4 = "StalactitedLocomobileUnhelmetedTautaug" ascii
        $o5 = "PseudoarticulationCopaibic" ascii
        $o6 = "OvariotomistSpanNonrepentantSoredia" ascii
        $o7 = "TentilyEmbassiateUrethroprostaticHomozygosity" ascii

        $m1 = "ConfectingMetastannic" ascii
        $m2 = "CorymbedGrovellerUnpowdered" ascii
        $m3 = "SyncEventExecutionStep" ascii


  condition:
        uint16(0) == 0x5A4D and
        filesize < 300KB and
        (any of ($c_*)) and
        (2 of ($o*)) and
        (any of ($m*))
}


rule G_Utility_COLDSTART_CORE_PILOTLIGHT_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {73??00000a6f??00000ade??28??00000a11051104147e??00000a230000000000000040}
    	$p00_1 = {de??28??00000a11051104147e??00000a23000000000000004028??00000a6f??00000a}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_CORE_EMBER_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {130720004001008d??0000011308110611081620004001006f??00000a}
    	$p00_1 = {73??00000a130720004001008d??000001130811061108162000400100}
  condition:
    all of them
}


rule G_Launcher_COLDSTART_CORE_THERMOSTAT_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1109169a6f??00000a75??00000114130b6f??00000a1305}
    	$p00_1 = {169a6f??00000a75??00000114130b6f??00000a130516}
  condition:
    	all of them
}


rule G_DropperMemonly_COLDSTART_CORE_BACKFIRE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {090a28??00000a72??0000700628??00000a147e??00000a230000000000000040}
    	$p00_1 = {0a28??00000a72??0000700628??00000a147e??00000a23000000000000004028??00000a}
    	$p01_0 = {0b28??00000a72??0000700628??00000a147e??00000a23000000000000004028??00000a}
    	$p01_1 = {72??0000700b28??00000a72??0000700628??00000a147e??00000a230000000000000040}
  condition:
    	$p00_0 and $p00_1 or
    	$p01_0 and $p01_1
}


rule G_Launcher_COLDSTART_CORE_JUMPSTART_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    $p00_0 = {28??00000a110c1f096f??00000a130e72??0100701f246f??00000a110e}
    $p00_1 = {6f??00000a130d28??00000a110c1f096f??00000a130e72??0100701f24}
  condition:
    all of them
}


rule G_DropperMemonly_COLDSTART_CORE_GLOWPLUG_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {130b28??00000a1107179a110b147e??00000a230000000000000040}
    	$p00_1 = {75??000001130b28??00000a1107179a110b147e??00000a}
  condition:
   	all of them
}


rule G_DropperMemonly_COLDSTART_CORE_SLATE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {0a72??0000700b28??00000a72??00007006147e??00000a230000000000000040}
    	$p00_1 = {72??0000700b28??00000a72??00007006147e??00000a23000000000000004028??00000a}
  condition:
    	all of them
}


rule G_Launcher_COLDSTART_CORE_LENS_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {0028??00000a72??0200706f??00000a75??00000113070972??0200702000010000}
    	$p00_1 = {32??0028??00000a72??0200706f??00000a75??00000113070972??020070}
    	$p01_0 = {0028??00000a72??0100706f??00000a75??00000113070972??0100702000010000}
    	$p01_1 = {28??00000a72??0100706f??00000a75??00000113070972??010070200001000014}
    	$p02_0 = {0228??00000a28??00000a72??0000706f??00000a75??000001140a6f??00000a}
    	$p02_1 = {28??00000a28??00000a72??0000706f??00000a75??000001140a6f??00000a0b}
  condition:
    	$p00_0 and $p00_1 or
    	$p01_0 and $p01_1 or
    	$p02_0 and $p02_1
}
```

**COLDSTART Stage 2 (COLDSTART.MODULE)**

```swift
rule G_Backdoor_COLDSTART_MODULE_OPAL_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {6f??00000a7e??00000406146f??00000a178d??0000011a6f??00000a}
    $p00_1 = {7e??00000406146f??00000a178d??0000011a6f??00000a0b}
    condition:
    	all of them
}


rule G_Backdoor_COLDSTART_OPAL_2 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$s_filename = "eprovider.font.dll" ascii wide fullword
    	$s_provider = "wmiv2provider" ascii wide fullword
    	$s_cache = "HttpRuntime" ascii wide fullword
    	$s_getcache = "get_Cache" ascii wide fullword
    	$s_invokemember = "InvokeMember" ascii wide fullword
    	$s_webcaching = "System.Web.Caching" ascii wide fullword
  condition:
    	(uint16(0) == 0x5A4D and uint32(uint32(0x3C)) == 0x00004550)
    	and filesize == 4608
    	and all of ($s_*)
}


rule G_Backdoor_COLDSTART_OPAL_3 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:


    
    	$c_thread_start = { 
    FE 06 ?? ?? ?? 06    
    [0-10]
    73 ?? ?? ?? 0A       
    [0-10]
    73 ?? ?? ?? 0A       
    [0-60]               
    6F ?? ?? ?? 0A       
    }


    	$s1 = "cache not found" wide
    	$s2 = "type not found" wide
    	$s3 = "Assembly" wide ascii


    	$o1 = "networkbridgenetsh" ascii
    	$o2 = "wmiv2provider" ascii
    	$o3 = "DittanderOvergrow" ascii
    	$o4 = "ProngbuckMooncalves" ascii
    	$o5 = "ElectrogenesisEyewear" ascii
    	$o6 = "HandbrakeUnepilogued" ascii


    	$k1 = "gnFK3s" wide
    	$k2 = "kRtQe" wide
    	$k3 = "Y5p" wide


  condition:
    	uint16(0) == 0x5A4D and
    	filesize < 25KB and
    	(any of ($c_*)) and
    	(3 of ($s*)) and
    	(3 of ($o*)) and
    	(any of ($k*))
}


rule G_Datamine_COLDSTART_MODULE_COBBLE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1f0a28??00002b2d??11151f0d28??00002b2c??11151f22}
    	$p00_1 = {28??00002b2d??11151f0d28??00002b2c??11151f2228??00002b}
  condition:
    	all of them
}


rule G_DropperMemonly_COLDSTART_MODULE_LIMESTONE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {2c??28??00000a09086f??00000a147e??00000a23000000000000004028??00000a}
    	$p00_1 = {6f??00000a2b??28??00000a09086f??00000a147e??00000a230000000000000040}
  condition:
    	all of them
}


rule G_Dropper_COLDSTART_MODULE_OBSIDIAN_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {6f??00000a189a6f??00000a74??00000113050972??0000702000010000}
    	$p00_1 = {8d??0000016f??00000a189a6f??00000a74??00000113050972??000070}
  condition:
    	all of them
}


rule G_Launcher_COLDSTART_MODULE_FREEZETHAW_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {06189a6f??00000a06199a202801000014}
    	$p00_1 = {199a20280100001414178d??0000016f??00000aa5??000001}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_ALABASTER_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {000772??0300701f246f??00000a120b28??00000a6f??00000a130f}
    	$p00_1 = {110a6f??00000aa5??000001130b08120b28??00000aa5??000001130c}
  condition:
    	all of them
}

rule G_Launcher_COLDSTART_MODULE_FREEZETHAW_2 {
    meta:
       author = "Google Threat Intelligence Group"
    strings:
       $c_dispatcher = { 02 17 8D 03 00 00 01 6F ?? ?? ?? 0A 0A 06 1A 9A 72 ?? ?? ?? 70 28 ?? ?? ?? 0A 2C }

    	$c_unload = { 28 ?? ?? ?? 0A 28 ?? ?? ?? 0A 72 ?? ?? ?? 70 2A }

    	$s_namespace = "WebApi.networkhelper.cemanager" wide ascii
    	$s_fail_marker = "FBycPU" wide ascii
    	$s_unload_marker = "I50c23d" wide ascii


  condition:
    	(uint16(0) == 0x5A4D and uint32(uint32(0x3C)) == 0x00004550) // PE Header Check
    	and filesize < 50KB
    	and $c_dispatcher
    	and $c_unload
    	and all of ($s_*)
}


rule G_Recon_COLDSTART_MODULE_BLACKICE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	 $p00_0 = {120128??00000a72??00007028??00000a6f??00000a2628??00000a1e33}
    	 $p00_1 = {72??00007028??00000a6f??00000a2628??00000a1e33??0672??000070}
  condition:
    	 all of them
}


rule G_Recon_COLDSTART_MODULE_CHILL_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	 $p00_0 = {13111e28??00000a131211051f1111121e1208}
     	 $p00_1 = {131120e803000028??00000a131320e8030000131411051f191113}
  condition:
    all of them
}


rule G_Recon_COLDSTART_MODULE_GARNET_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1305200002000073??00000a130612041105200002000011062000020000}
    	$p00_1 = {73??00000a1305200002000073??00000a13061204110520000200001106}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_ICEDCOFFEE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {a5??000002130a1208120828??00000a11076a5828??00000a}
    	$p00_1 = {a5??000002130b1208120828??00000a11076a5828??00000a}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_JADE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {110920c80000006f??00000a110972??0300706f??00000a11091f0f6f??00000a}
    	$p00_1 = {20c80000006f??00000a110972??0300706f??00000a11091f0f6f??00000a1109}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_MARBLE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {120afe15??000002120a1f0e7d??000004120a7c??000004fe15??000002110a}
    	$p00_1 = {fe15??000002120a1f0e7d??000004120a7c??000004fe15??000002110a8c??000002}
    	$p01_0 = {1f157d??000004120d068e697d??000004120dd0??000002}
    	$p01_1 = {d17d??000004120811097d??000004071208120228??000006}
  condition:
    	$p00_0 and $p00_1 or
    	$p01_0 and $p01_1
}


rule G_Recon_COLDSTART_MODULE_PEBBLE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {262572??000070067b??000004766c28??00000628??00000a}
    	$p00_1 = {6c28??00000628??00000a6f??00000a262572??00007012007c??000004}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_SNOWDRIFT_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {130a38??000000120b110828??00000a110bd0??00000228??00000a28??00000a}
    	$p00_1 = {28??00000aa5??000002130c120b28??00000a1308110811096a}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_TOEPICK_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1b9a1f286f??00000a130620000001008d??00000113071c}
    	$p00_1 = {9a1f286f??00000a130620000001008d??00000113071c8d??000001}
  condition:
    all of them
}


rule G_Recon_COLDSTART_MODULE_TOPAZ_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {2b??7e??0000041b33??11046f??00000a0428??00000609}
    	$p00_1 = {80??00000406199a28??00000a80??0000047e??0000041a33}
  condition:
    	all of them
}


rule G_Recon_COLDSTART_MODULE_TUNDRA_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {0d38??0000001107099a1308061f0a8d??000001}
    	$p00_1 = {38??0000001107099a1308061f0a8d??00000125}
  condition:
    	all of them
}


rule G_Tunneler_COLDSTART_MODULE_SOLSTICE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {0659200000040028??00000a2b??20000004008d??000001130428??00000a}
    	$p00_1 = {130cde??0439??feffff06043f??feffffde??09}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_DIAMOND_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {110872??0000706f??00000aa5??0000010833??110872??00007014}
    	$p00_1 = {a5??0000010833??110872??000070146f??00000a2672??000070}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_FLINT_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {06179a2000010000147e??00000406169a}
    	$p00_1 = {6f??00000a06179a2000010000147e??0000040616}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_FRESHSTART_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {200010000040??00000011077b??00000428??00000a20000002006a41??0000001104}
    	$p00_1 = {40??01000011077b??000004200000040040??01000011077b??000004200010000040??000000}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_GLACIER_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1311de??13190772??000070111072??00007011196f??00000a}
    	$p00_1 = {6f??00000a1311de??13190772??000070111072??0000701119}
    	$p01_0 = {189a147e??00000a23000000000000004028??00000a6f??00000a38??00000006}
    	$p01_1 = {9a06189a147e??00000a23000000000000004028??00000a6f??00000a}
  condition:
    	$p00_0 and $p00_1 or
    	$p01_0 and $p01_1
}


rule G_Utility_COLDSTART_MODULE_GRANITE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {20050400008d??00000125d0??00000428??00000a80??00000420e12e00008d??00000125}
    	$p00_1 = {d0??00000428??00000a80??00000420e12e00008d??00000125d0??00000428??00000a80??000004}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_MOONSTONE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {26de??081f096f??00000a26080709}
    	$p00_1 = {de??081f096f??00000a260807099a}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_RUBY_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1c7e??00000a8c??000001a21307081411076f??00000a}
    	$p00_1 = {1d9a061e9a28??00000a6f??00000a141d}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_SAPPHIRE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1c9a0828??000006a5??0000012d??110628??00000a72??000070}
    	$p00_1 = {1e9a1f246f??00000a11041b9a6f??00000aa5??000001}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_SLUSH_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {209f8601008d??0000010d060916209f8601006f??00000a1304}
    	$p00_1 = {73??00000a0c209f8601008d??0000010d060916209f860100}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_SOAPSTONE_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {11056f??00000a20002000006a5b28??00000a1f105a6a}
    	$p00_1 = {110d11041620002000006f??00000a130f1106110732}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_SQUALL_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1110a21318110a061f0d9a201c01000014}
    	$p00_1 = {a21318110a061f0d9a201c010000147e??000004}
  condition:
    	all of them
}


rule G_Utility_COLDSTART_MODULE_WINTER_1 {
    meta:
        author = "Google Threat Intelligence Group"
    strings:
    	$p00_0 = {1c593f??feffff28??00000a1a40??0400000811071f5c}
    	$p00_1 = {593f??feffff28??00000a1a40??0400000811071f5c28??00000a}
  condition:
    	all of them
}
```

### Google Security Operations (SecOps)

Google SecOps customers have access to these rules and more under the Mandiant Intel Emerging Threats, Mandiant Frontline Threats, and Mandiant Hunt Endpoint Identification Rules rule packs. The activity discussed in the blog post is detected in Google SecOps under the rule names:

-   ASP.NET ViewState Deserialization Attempt
    
-   Citrix NetScaler Suspicious Command in Web or Config Directory
    
-   IIS Worker Process Loading Suspicious ASPX Module
    
-   IIS Worker Process Initiating Lateral Movement Connection
    
-   IIS ViewState Exploitation Followed by Web Root File Tampering
    
-   IIS ViewState Exploitation Success
    
-   IIS Worker Process Writing Files to ProgramData
    
-   Suspicious LSARPC Named Pipe Creation via WinRM
    
-   Web Shell Deployment via SMB (App_global.asax)
    
-   WinRM Interactive PowerShell Execution
    
-   WinRM Host Reconnaissance and Credential File Search
    

### Acknowledgements

This analysis was made possible through the dedicated efforts and collaboration of numerous teams across Google. We would like to extend our sincere appreciation to the analysts, consultants, and researchers throughout Mandiant Consulting, FLARE, and GTIG whose contributions were instrumental to this research. We appreciate Citrix, a Cloud Software Group company, and Microsoft for their collaboration against this threat.

Posted in
