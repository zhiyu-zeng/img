---
title: "Two new ways Elastic Defend protects endpoints: Linux ransomware behavior blocking and custom YARA memory scanning"
source: https://www.elastic.co/security-labs/blog/linux-ransomware-protection-yara-memory-scanning
source_host: www.elastic.co
clip_date: 2026-12-12T02:18:07+08:00
trace_id: 07c65621-c855-4d11-9be1-8a130164385c
content_hash: 7578bdfe3781eebf4cec6a0abf6a5122268811f78cb4879874315396d9c693fc
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-8195-9e4c-dbcf87074556
ioc: null
---

[Elastic Defend](https://www.elastic.co/docs/solutions/security/configure-elastic-defend) now runs Linux ransomware protection on your servers, so an Executable and Linkable Format (ELF) encryptor that nobody has seen before gets blocked on what it does, rather than on what it matches. Threat actors ship a Linux build alongside the Windows one now, and these encryptors kill the running virtual machines (VMs). Then they encrypt datastore and VM files with multithreaded, partial-file encryption. Your hypervisors, databases, file shares, and build servers now sit under the same ransomware policy as your Windows and macOS machines. Elastic Defend also scans process memory against custom YARA signatures that your analysts write, which means an implant that your incident response (IR) team pulls out of one incident can be running as a detection everywhere by the end of the day. Both capabilities are generally available (GA) in Elastic Security 9.6.

## Why does Linux ransomware protection matter?

Most environments run on more than one type of OS. While employee desktops commonly run on Windows, design teams prefer macOS and developers use Linux to host databases and web servers.

So, why can Linux be more vulnerable? Threat actors increasingly ship Linux variants of their encryptors alongside the Windows build. These are typically small, fast ELF binaries that stop VMs and then encrypt datastore and VM files with multithreaded, partial-file encryption, aiming to finish before anyone can react.

In its [November 2026 *threats, etc* quarterly report](https://www.elastic.co/resources/security/report/threat-command-cybersecurity-report), Elastic Security Threat Command found the Axios supply chain compromise that delivered a cross-platform remote access trojan (RAT) and intrusions run through AI assistants on both Windows and macOS. It also found the Copy Fail kernel exploit, which gives root on Ubuntu, Amazon Linux, Red Hat Enterprise Linux (RHEL), and SUSE. With Elastic Security 9.6, Elastic Defend protects your entire infrastructure.

## How Elastic Defend protects against Linux ransomware

Elastic Defend has protected Windows and macOS endpoints against ransomware by watching for the behavior of encryption rather than a specific family, which is what you want when new encryptors appear weekly. With 9.6, Linux hosts reach feature parity with that same behavior-based protection, so Linux servers get the same protection as the rest of your fleet. And you can manage ransomware protection consistently from the same Elastic Defend policy across all three operating systems.

## Custom YARA signatures: Scan process memory with your own rules

Custom YARA signatures let you scan the memory of running processes with rules your own team writes.

### What Elastic Defend memory threat protection already scans for

Elastic Defend already scans the executable memory of running processes against Elastic-curated YARA signatures. This memory threat protection runs on all supported operating systems and catches malware that’s packed, injected, or otherwise invisible on disk.

### How to create and manage custom YARA signatures in Kibana

-   **Manage rules in Kibana.** A new **YARA signatures** tab on the Artifacts page lets analysts and threat hunters create and manage their own rules.
    
-   **Scope them.** Apply rules globally, or assign them to specific policies.
    
-   **Turn it on per policy.** Scanning is enabled through a toggle in the **Memory threat protection** card of the Defend policy.
    
-   **Get an alert.** A match generates a *Memory Threat – Detected* alert that includes the rule name, flowing into your usual triage, case, and response workflows.
    

### When should you write your own YARA rules?

YARA lets you describe a threat by its strings and byte patterns, as well as its structure. Prebuilt content covers known threats well, but custom signatures cover what only your team has seen so far. Typical situations:

-   **Fresh intelligence, same-day protection.** Say, for example, your IR team recovers a payload from a victim in your sector. A custom rule turns that finding into fleet-wide detection alongside Elastic-curated signatures.
    
-   **Targeted or environment-specific threats.** If a threat actor targets your industry with a bespoke implant, or you know of a trojanized build of an internal tool, you can write rules for artifacts that only matter in your environment.
    
-   **Fileless and in-memory implants.** Loaders that decrypt a payload straight into memory (for example, via `memfd_create`) leave little or nothing on disk. Memory rules see what the packer hides.
    
-   **Rebuilt and rebranded malware.** Builders get leaked and reused; hashes change, but code structure and configuration formats often persist, as do command-and-control (C2) protocol strings. YARA written against those stable traits outlives hash-based indicators of compromise (IoCs).
    
-   **Shared intelligence.** Information Sharing and Analysis Centers (ISACs), managed security services providers (MSSPs), and vendors exchange YARA routinely. Importing rules directly avoids translating them to another format.
    
-   **Retro-hunting and exposure checks.** The same rule that you use to detect can answer *Do we have this anywhere?*
    

## Watch: Linux ransomware protection and YARA memory scanning

### Example 1: A fileless Linux implant loaded via memfd_create

Your IR team has analyzed a backdoor that loads via `memfd_create` and keeps its configuration decrypted in memory. The C2 configuration markers and a hard-coded beacon format are stable across builds. (Illustrative rule only; the strings are placeholders for what your sample actually contains.)

rule Linux_Backdoor_MemOnly_Custom { meta: description = "In-memory Linux backdoor: decrypted config and beacon format" author = "Your IR team" date = "2026-10-30" reference = "INC-2026-0412" strings: $cfg1 = "{\\"c2\\":\[\\"" ascii $cfg2 = "\\"sleep_jitter\\":" ascii $beacon = "POST /api/v2/sync HTTP/1.1" ascii $ua = "Mozilla/5.0 (X11; Linux x86_64) Svc/3.1" ascii condition: ($cfg1 and $cfg2) or ($beacon and $ua) }

Because the payload never touches disk unencrypted, a file-based scan can't see these strings, but a memory scan can, and a match raises a *Memory Threat – Detected* alert.

### Example 2: A packed ESXi ransomware encryptor in memory

Suppose the encryptor you recovered is packed, so its ransom-note text and `esxcli` kill commands are encrypted at rest. The same approach works on the unpacked artifacts:

rule Linux_Ransomware_ESXi_Locker_Memory { meta: description = "Unpacked ESXi encryptor artifacts in process memory" strings: $vm = "esxcli vm process kill --type=force" ascii $note = "All your files have been encrypted" ascii nocase $chacha = "expand 32-byte k" ascii condition: $vm and ($note or $chacha) }

Custom YARA rules sit alongside behavior-based ransomware protection rather than replacing it. Behavior protection catches families that you’ve never seen, while your YARA rule gives you precise, named detection for the ones you have.

## Custom YARA signatures vs behavior-based ransomware protection

**Ransomware protection**

**Custom YARA memory scanning**

**Question it answers**

*Is something encrypting my files right now?*

*Is there a threat I know about running in memory?*

**Detected by**

Behavior

Signatures you write

**Strength**

Unknown and new encryptors

Precise, named detections from your own intel

**Scope**

Ransomware

Any in-memory threat: implants, loaders, post-exploitation tools, ransomware

## How to roll out Linux ransomware protection and your first YARA rule

1.  **Turn on** Linux ransomware protection in your Defend policies, starting in detection mode on critical servers, if you need to baseline.
    
2.  **Collect** a sample or memory capture from an incident or sandbox. Or collect one from a threat feed.
    
3.  **Extract stable traits**, like config markers, C2 strings, crypto constants, or unusual command sequences. Avoid strings that change per build.
    
4.  **Write and test** the rule against a clean baseline.
    
5.  **Scope** it to the relevant policy, and enable memory scanning.
    
6.  **Tune** from *Memory Threat – Detected* alerts, and then changed to prevention, where available.
    
7.  **Feedback.** Attach the rule and context to your case, and share it with peers.
    

## Get started with Linux ransomware protection and custom YARA signatures

Elastic Defend 9.6 extends behavior-based ransomware protection to Linux, regardless of whether you’ve seen the malware before. Custom YARA signatures turn what your team learns from an incident into detections for malicious code in memory.

Linux ransomware protection is GA in Elastic Security 9.6 with a Platinum subscription, and custom YARA signatures are GA with an Enterprise subscription. Start your [free trial](https://cloud.elastic.co/registration) of Elastic Security to try them in Elastic Defend. To see the other new features in this release, read the [Elastic Security 9.6 rollup](https://www.elastic.co/security-labs/blog/elastic-security-9-6-release-highlights).
