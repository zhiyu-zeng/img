---
title: "Inside SORA: Reverse Engineering an HMAC-Authenticated Linux DDoS Botnet"
source: https://mrn1gativ3.github.io/posts/sora_malware/
source_host: mrn1gativ3.github.io
clip_date: 2026-12-25T19:28:40+08:00
trace_id: 12f64909-2bbd-41d8-9910-17682878c258
content_hash: 0844c8015597e00b6cfb2fbc13fb0f909503e2439517f899961bcc70e70c1546
status: synced
tags: []
series: null
feed_source: MrN1gativ3·Linux恶意软件/堆利用
ai_summary: null
ai_summary_style: null
images_status:
  total: 7
  succeeded: 7
  failed_urls: []
notion_page_id: 44175244-d011-814e-ac50-ec1aff2d8b76
ioc:
  cves: []
  cwes: []
  hashes:
    - 19fc6cf1e9854781ad3f7c43f738ff96
    - 2597a55a7fbd08a45ad5a689079bdc3bc8def89c67e18b55277ef1ab53f5707d
    - 49e3397fb7d310229b3ec1e27791cd598d3b1c2d
  domains:
    - 104-105-201-89.sslip.io
    - 104.105.201.89.nip.io
  tools: []
  techniques: []
---

## Introduction

What caught my attention while looking at this Linux ELF was its communication protocol. The binary identifies itself as SORA, and alongside the familiar persistence and process masquerading behavior, it uses HMAC-SHA256 to authenticate messages.

Some of this looks familiar if you have analyzed Linux botnets before. But the similarities are not enough to establish where this particular sample came from.

In this post, I will walk through what the binary reveals, what actually happened in the lab, and which observations are useful for detection.

**Evidence note:** The technical figures are reconstructed from the original OpenCode-generated research draft, not original screenshots. The binary, raw captures and debugger session were not independently examined for this revision.

## Key findings

-   A stripped, statically linked x86-64 ELF containing the identifier `SORA_BOT_2026`.
    
-   XOR-obfuscated configuration containing network endpoints and process identity strings.
    
-   HTTP-based endpoint discovery and a custom TCP protocol authenticated using HMAC-SHA256.
    
-   Cron and systemd persistence artifacts observed during execution.
    
-   Userspace process masquerading using a kernel-worker-like task name.
    
-   DDoS worker dispatch observed in an isolated laboratory; successful packet delivery was not demonstrated.
    
-   Telnet-based propagation functionality identified statically, but not validated dynamically.
    

## 1\. First look at the ELF binary

### Sample information

| Property | Value |
| --- | --- |
| Analysis filename | `sora_malware.elf` |
| SHA-256 | `2597a55a7fbd08a45ad5a689079bdc3bc8def89c67e18b55277ef1ab53f5707d` |
| SHA-1 | `49e3397fb7d310229b3ec1e27791cd598d3b1c2d` |
| MD5 | `19fc6cf1e9854781ad3f7c43f738ff96` |
| File size | 112,160 bytes |

### ELF characteristics

| Property | Observation |
| --- | --- |
| Architecture | ELF64, little-endian, x86-64 |
| Linking | Statically linked; no reported `PT_INTERP` or `DT_NEEDED` |
| Symbols | Stripped; `.symtab` absent |
| Entry point | `0x40195d` |
| Analyst-identified main | `0x40109d` |
| GNU_STACK | RW; requests a non-executable stack |
| Compiler metadata | GCC Ubuntu 15.2.0 / 15.3.0 strings in `.comment` |
| Whole-file entropy | Approximately 6.03 bits per byte |
| `.text` entropy | Approximately 6.29 bits per byte |
| Loadable segments | Four `PT_LOAD` segments (reported starts: `0x400000`, `0x401000`, `0x418000`, `0x41bdd0`) |

I started with the ELF headers. There was no reported PT_INTERP or DT_NEEDED metadata, which is consistent with static linking. With the symbol table missing, recovered function names are analyst labels rather than original symbols.

The entropy measurements and readable strings provide no obvious evidence of conventional packing. However, entropy alone cannot establish that a binary is unpacked, and compiler metadata does not establish authorship or source language conclusively.

Another detail worth noting is that the ELF entry point (`0x40195d`) differs from the analyst-identified `main()` function (`0x40109d`). This is not inherently suspicious. In a statically linked ELF, execution typically begins in runtime startup code before reaching `main()`. Since the binary is stripped, identifying the actual `main()` requires examining the startup routine and following its control flow rather than relying on symbol names.

![Reported virtual addresses; schematic, not to scale.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b24c9c9d8181ff78.png)

*Reported virtual addresses; schematic, not to scale.*

## 2\. Understanding the malware architecture

![SORA malware behavior flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/149ac719a87df6e1.png)

*Figure: SORA behavioral evidence map, distinguishing reported runtime observations from unverified outcomes.*

The recovered functionality can be grouped into configuration initialization, process identity manipulation, persistence, communication, host discovery, and network attack capabilities.

Throughout this analysis, I distinguish what I could identify in the binary from what the lab run actually demonstrated. Finding a capability in disassembly is not the same as seeing it succeed.

## 3\. Uncovering the obfuscated configuration

A quick look at the strings did not tell the whole story. The configuration analysis revealed XOR-obfuscated data containing network indicators and process identity strings.

| Recovered value | Interpretation |
| --- | --- |
| `kworker` | Default identity string |
| `kworker/0:1` | Kernel-worker-like task name |
| `/usr/lib/systemd/systemd-journal` | Systemd-like masquerade string |
| `/sora/c2.json` | Endpoint discovery path |
| `104[.]105[.]201[.]89` | Embedded network indicator |
| `104-105-201-89[.]sslip[.]io` | Embedded domain |
| `104[.]105[.]201[.]89[.]nip[.]io` | Embedded domain |

The sample also contains environment-variable names associated with configuration overrides. This indicates that the embedded defaults are not necessarily the values used during every execution.

For hunting, I would treat those embedded indicators as a starting point and correlate them with runtime evidence rather than relying on one endpoint.

![Recovered identity strings and reported address.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a5e125c4673818f2.png)

*Recovered identity strings and reported address.*

## 4\. Hiding behind familiar process names

One detail worth looking at closely is the difference between a process name and the executable behind it. Linux exposes these through separate procfs interfaces.

| Interface | Information |
| --- | --- |
| `/proc/PID/comm` | Task name |
| `/proc/PID/cmdline` | Command-line arguments |
| `/proc/PID/exe` | Executable reference |
| `/proc/PID/status` | Process metadata |

The supplied execution trace records a successful `PR_SET_NAME` operation setting the task name to `kworker/0:1`. A systemd-like identity string was also identified in the sample.

Changing a task name does not turn a userspace process into a kernel thread or change its executable reference. A process listing alone therefore cannot establish the actual executable location.

The sample also contains code associated with process enumeration and termination. Periodic process-existence checks were reported, but those checks alone do not establish successful watchdog recovery.

**Defensive implication:** Investigate kernel-worker-like identities that are inconsistent with executable references, process ancestry, or other endpoint metadata. Do not alert on the name alone.

![Selected process and syscall excerpts from the original draft.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/80fde5818f536775.png)

*Selected process and syscall excerpts from the draft.*

## 5\. Persistence on Linux

Cron and systemd were the two persistence mechanisms for which the lab run provided artifact evidence. Other mechanisms appeared in the static analysis, but were not validated in the same way.

| Mechanism | Evidence status |
| --- | --- |
| Cron | Crontab replacement observed |
| Systemd | Service file and enablement symlink observed |
| Shell profile modification | Static capability |
| SysV initialization | Static capability |

### Observed artifacts

| Artifact | Observation |
| --- | --- |
| `/usr/lib/<random>/kworker` | Installed executable copy reported |
| `/etc/systemd/system/kworker-sora.service` | Service file reported |
| `/etc/systemd/system/multi-user.target.wants/kworker-sora.service` | Enablement symlink reported |
| `/var/tmp/.sora_<random>` | Temporary crontab artifact |
| `$HOME/.sora.i` | State file |

The installation directory is randomly named, not inherently hidden. Dot-prefixed state files are a separate category of hidden artifact.

Finding these artifacts tells us that persistence was configured. It does not tell us whether the executable would successfully run after a reboot or scheduled trigger.

![Selected persistence evidence from the original draft.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/19cda6d62ff76a63.png)

*Selected persistence evidence from the draft.*

## 6\. Inside the communication protocol

### Endpoint discovery

The sample uses an HTTP request to obtain endpoint information. The laboratory trace records a request to `/sora/c2.json` and a response from a local emulated service.

This demonstrates endpoint discovery in the controlled environment. It does not independently establish the availability of the embedded external infrastructure.

### Authentication and host telemetry

Reverse engineering identified a custom TCP protocol containing the `SORA` identifier and HMAC-SHA256 authentication. The original analysis reports an exact match between a captured hello message authentication value and an independently calculated value.

| Security property | Interpretation |
| --- | --- |
| Message integrity | Supported by HMAC |
| Message authentication | Depends on the secrecy of the shared key |
| Confidentiality | Not provided by HMAC |
| Replay protection | Requires additional correctly implemented state checks |

Sequence and timestamp validation were also identified. Their presence does not, by itself, establish comprehensive replay resistance.

The original draft reports a 159-byte captured hello. The captured hello contained host information, including architecture, operating system, privilege context, kernel version, and CPU details. These observations support system information discovery and host fingerprinting findings.

![Reported authentication verification, not an independent reproduction.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ba41e5910430fed2.png)

*Reported authentication verification.*

## 7\. DDoS and propagation capabilities

Static analysis identified network flooding functionality spanning UDP, TCP, and HTTP activity. Multiple command handlers were recovered, although the exact role of every handler was not independently established.

The binary also contains Telnet-related login logic, credential-related strings, architecture identifiers, and downloader-related functionality. Together these support the interpretation of a potential propagation module. Architecture strings alone do not prove successful infection of those architectures.

In the isolated laboratory, the original analysis reports that flood workers were dispatched. Network transmission attempts failed with `ENETUNREACH`; successful packet delivery and denial of service were not demonstrated. Telnet propagation was not validated dynamically.

## 8\. Observing SORA in a controlled environment

The supplied research describes an isolated execution environment with a local emulated communication service. External network access was restricted.

### Selected runtime observations

| Observation | Interpretation |
| --- | --- |
| Connectivity probe failed with `ENETUNREACH` | External routing unavailable; not evidence of a DNS query |
| Executable permissions modified | Installation-related file activity |
| Crontab LIST and REPLACE messages | Cron configuration activity |
| Successful `PR_SET_NAME` | Task name modification |
| HTTP request and local response | Endpoint discovery observed |
| Authenticated hello reported | Communication behavior validated in the lab |
| Worker dispatch reported | Attack-related execution reached |
| Network send failures | Successful packet delivery not demonstrated |

### Static versus dynamic validation

| Behavior | Static evidence | Dynamic evidence |
| --- | --- | --- |
| Configuration obfuscation | Identified | Recovered values reported |
| Process masquerading | Identified | Observed |
| Cron persistence | Identified | Configuration observed |
| Systemd persistence | Identified | Artifacts observed |
| HTTP endpoint discovery | Identified | Observed locally |
| HMAC authentication | Identified | Hello verification reported |
| DDoS functionality | Identified | Worker dispatch; delivery not observed |
| Telnet propagation | Identified | Not demonstrated |
| Persistence-triggered execution | Potential | Not demonstrated |

![Selected timestamped runtime evidence; arguments abbreviated.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7b2ab250a82bba9f.png)

*Selected timestamped runtime evidence.*

## 9\. Is this really Mirai SORA?

The strongest evidence for the SORA name comes from the binary itself, including `SORA_BOT_2026`, protocol identifiers, and configuration-related strings.

The supplied research compares this sample with previously documented Mirai SORA/Wicked variants and other Linux botnets. Differences include the analyzed architecture, packing characteristics, configuration encoding, and communication protocol.

These differences establish that the analyzed implementation is not identical to the previously described samples. They do not rule out shared source ancestry, reused components, or subsequent modification.

For now, I would classify the sample as **a SORA-branded Linux DDoS botnet agent with statically identified Telnet propagation functionality**. Its precise lineage remains unconfirmed.

## 10\. Detection and threat hunting

### Endpoint investigation opportunities

| Hunting opportunity | Relevant telemetry | Investigation considerations |
| --- | --- | --- |
| Process identity inconsistencies | Task name, executable reference, ancestry | Legitimate process name changes are common; corroborate with other evidence |
| Unexpected systemd modifications | File creation, service metadata, enablement links | Software installation and administration can produce similar events |
| Unexpected cron changes | Crontab modification and audit records | Distinguish authorized maintenance from unfamiliar executable references |
| Suspicious installed executable | File metadata, hashes, package ownership | Random directory names alone are insufficient |
| Unusual network activity | Process-associated network events | Correlate with process identity and persistence findings |
| Sample-specific identification | Hashes and distinctive strings | Useful for retrospective hunting; variants may differ |

I would not build a detection around any one of these generic Linux behaviors in isolation. For example, unexpected service creation becomes more meaningful when the referenced executable also exhibits process identity inconsistencies or matches sample-specific indicators.

## 11\. Indicators of compromise

### File indicators

| Type | Value |
| --- | --- |
| SHA-256 | `2597a55a7fbd08a45ad5a689079bdc3bc8def89c67e18b55277ef1ab53f5707d` |
| SHA-1 | `49e3397fb7d310229b3ec1e27791cd598d3b1c2d` |
| MD5 | `19fc6cf1e9854781ad3f7c43f738ff96` |

### Network indicators recovered from the binary

| Type | Indicator |
| --- | --- |
| IP  | `104[.]105[.]201[.]89` |
| Domain | `104-105-201-89[.]sslip[.]io` |
| Domain | `104[.]105[.]201[.]89[.]nip[.]io` |
| HTTP path | `/sora/c2.json` |

These are embedded indicators, not independently verified active malicious infrastructure. Public DNS services and shared infrastructure should not be blocked solely because they appear in a sample.

### Host and binary indicators

| Indicator | Context |
| --- | --- |
| `SORA_BOT_2026` | Embedded identifier |
| `kworker-sora.service` | Observed service name |
| `/etc/systemd/system/kworker-sora.service` | Observed service artifact |
| `/etc/systemd/system/multi-user.target.wants/kworker-sora.service` | Observed enablement artifact |
| `.sora.i`, `.sora.v` | State-related names |
| `kworker/0:1` | Low-specificity identity; requires correlation |

The analysis filename is not established as an original infection filename. Google Public DNS and generic browser user-agent strings are not malicious indicators in isolation.

## 12\. MITRE ATT&CK mapping

The following mapping is based on the reported evidence and should be checked against the current ATT&CK release before publication.

| Technique | Evidence | Status |
| --- | --- | --- |
| [T1036.005](https://attack.mitre.org/techniques/T1036/005/) — Match Legitimate Resource Name or Location | Kernel-worker-like identity | Observed |
| [T1053.003](https://attack.mitre.org/techniques/T1053/003/) — Cron | Crontab replacement | Configuration observed |
| [T1543.002](https://attack.mitre.org/techniques/T1543/002/) — Systemd Service | Service and enablement artifacts | Configuration observed |
| [T1546.004](https://attack.mitre.org/techniques/T1546/004/) — Unix Shell Configuration Modification | Profile-related code | Static |
| [T1071.001](https://attack.mitre.org/techniques/T1071/001/) — Web Protocols | HTTP endpoint discovery | Observed |
| [T1095](https://attack.mitre.org/techniques/T1095/) — Non-Application Layer Protocol | Custom TCP communication | Candidate; review classification |
| [T1498](https://attack.mitre.org/techniques/T1498/) — Network Denial of Service | Network flood capability | Dispatch observed; impact unverified |
| [T1110.001](https://attack.mitre.org/techniques/T1110/001/) — Password Guessing | Telnet credential logic | Static |
| [T1021](https://attack.mitre.org/techniques/T1021/) — Remote Services | Telnet login functionality | Static |
| [T1059.004](https://attack.mitre.org/techniques/T1059/004/) — Unix Shell | Shell-mediated operations | Reported |
| [T1105](https://attack.mitre.org/techniques/T1105/) — Ingress Tool Transfer | Downloader-related functionality | Static |
| [T1564.001](https://attack.mitre.org/techniques/T1564/001/) — Hidden Files and Directories | Dot-prefixed artifacts | Observed / static |
| [T1082](https://attack.mitre.org/techniques/T1082/) — System Information Discovery | Host information in hello | Observed |
| [T1027](https://attack.mitre.org/techniques/T1027/) — Obfuscated Files or Information | Encoded configuration | Static |
| [T1140](https://attack.mitre.org/techniques/T1140/) — Deobfuscate/Decode Files or Information | Configuration decoding | Reported |
| [T1057](https://attack.mitre.org/techniques/T1057/) — Process Discovery | Process enumeration | Static |

Ordinary DNS resolution does not establish DNS-based C2, and process termination does not establish file deletion. Those mappings have therefore been excluded.

## 13\. Research limitations

-   Successful external propagation, denial-of-service impact, and persistence-triggered execution were not demonstrated.
    
-   The current role of embedded external infrastructure was not independently verified.
    
-   Code lineage remains unresolved without deeper comparative analysis.
    
-   The companion password-protected archive could not be inspected; matching filenames do not establish identical contents.
    
-   The original draft reports more decoded configuration blobs than it enumerates. The complete count requires verification against the binary.
    

## Conclusion

The analyzed sample is a stripped, statically linked x86-64 Linux botnet agent that self-identifies as SORA. Static analysis identified configuration obfuscation, authenticated communication, persistence mechanisms, network flooding, and potential Telnet propagation.

Controlled dynamic analysis confirmed several important behaviors, including process masquerading, persistence artifact creation, HTTP endpoint discovery, and authenticated communication. Flood worker dispatch was reported, but successful external delivery and propagation were not demonstrated.

Although the sample shares behavioral characteristics with previously documented Linux botnets, its exact lineage remains unconfirmed. The most distinctive finding is its HMAC-authenticated communication mechanism, while its process identity inconsistencies and persistence artifacts provide useful defensive investigation opportunities.
