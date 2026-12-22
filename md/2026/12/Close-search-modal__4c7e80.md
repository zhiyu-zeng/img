---
title: Close search modal
source: https://unit42.paloaltonetworks.com/defense-against-agentic-offensive-frameworks/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-22T08:18:50+08:00
trace_id: 342ce7b2-5ad4-4cf1-8db8-8e223f98c537
content_hash: 89a221247c71b663132fa1f37088e9ee9704c59b7387829ac75feae7751f65c3
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43e75244-d011-8150-a1f5-c61fa1226273
ioc: null
---

*With contributions from Jack Anderson, Corey Berman, and Rheana Gray.*

## Introduction

Agentic offensive frameworks (AOFs), or AI-enabled attack frameworks, have overwhelmed defenders, incident response teams and threat hunters, empowering threat actors of all skill levels to execute a broadside of breaches against firms around the world. By compounding attacker capability through speed, endurance and scale, AOFs enable a constant attack stream. Alongside unprecedented critical vulnerability disclosure density, defenders are simultaneously faced with more patches and accompanying exploits than ever. AI-enabled threat activity removes many of the friction points that once hindered human threat actors – skill barriers, the need for patience and physical limitations of the human body. With AOFs, threat actors can execute attacks and maneuver at will before a SOC alert can even be observed, let alone triaged.

Unit 42 has evaluated AOF attack trends from September 2026 to distill observed behavioral patterns into actionable guidance for defenders. We aim here to compare the most common frameworks observed, note how their behavioral nuances may impact telemetry hunting and detection, and provide actionable recommendations to intercept agentic threats.

We anticipate a new normal paced by AI-powered attacks and vulnerability discovery. This shift requires not only AI-enabled defenses to address the challenge of the day, but thorough review of fundamental security principles to elevate defensive baselines as we look toward the future of cybersecurity.

## Agentic Offensive Frameworks: What We Know

An AOF, or AI-enabled attack platform, uses AI agents to plan, execute and adapt multi-stage offensive operations, such as reconnaissance, vulnerability discovery, exploitation and data theft, with limited human intervention. Attack steps are distributed and coordinated between agents for simultaneous execution.

AOFs developed in parallel efforts from research institutions and open-source penetration testing projects. The earliest iterations we’ve identified come from an academic proof-of-concept first published in 2023; two years later, PentAGI emerged as the first public, packaged autonomous framework. In 2025, the levy broke: actors deployed HexStrike AI, CyberStrike AI, and other frameworks, weaponizing the agentic attacker against critical vulnerabilities to enable cyber crime and nation-state espionage for the first time. ARTEX, now most prominent among AOFs, became the platform of choice on GitHub within 10 weeks of its publication in July of 2026. Unit 42 currently tracks 38 unique AOF platforms. ARTEX and its variants are most prominent in both detectable instances on the internet and attributed attack volume.

From October–December 2026 (Figure 1), Cortex Xpanse global scans indicate a 113% increase in detectable AOF platforms across the internet. Over Oct. 1–16, scans averaged 4,000 AOF detections per day, more than doubling to approximately 8,300 from Dec. 1–16 as shown in Figures 1 and 2. This means AI-enabled platforms, for now, remain detectable, but they have rapidly supplanted frameworks like Sliver, Cobalt Strike and others as the attack platform of choice.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a6121a066500418f.png)

Figure 1. Overall internet observations of AOF platforms per day, Oct. 1–Dec. 16, 2026.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6c4b4b68e5100375.png)

Figure 2. Internet observations of AOF platforms per day, Oct. 1–Dec. 16, 2026, broken out by platform.

ARTEX and its variants, CyberStrikeAI, and PentAGI were the top three AOF platforms observed by Unit 42 from October–December 2026. These were followed distantly by HexStrikeAI and the new Pojun AI Pentest Framework as measured by attributed breaches and online prevalence.

The degree to which attacks are automated, the decision reasoning methods employed and execution patterns may be distinct for any given AOF platform, as shown in Table 1.

|     |     |
| --- | --- |
| **AOF Platform** | **Characteristics** |
| ARTEX (and forks) | Hierarchical agents, parallel execution, shared knowledge graph, evolving variants, centralized planning |
| HexStrike AI | Model context protocol (MCP)-based orchestration connects LLMs to 150+ offensive tools |
| PentAGI | Specialized agents, persistent memory, containerized execution |
| CyberStrikeAI | Built-in C2, web shell management, batch operations |
| CAIRN | Goal-driven Observe, Orient, Decide, Act (OODA) reasoning, shared fact-intent blackboard and dynamically assigned workers |

Table 1. Top AOF platforms and their characteristics.

The unique characteristics of AOF platforms have immediate consequences for the defender. Each platform may perform similar actions with distinct detection fingerprints. This means defenders may need to understand the shared intrusion behaviors and architectural differences to adequately detect these fingerprints in available telemetry, as described in Table 2.

|     |     |
| --- | --- |
| **AOF Traits** | **Defender Implications** |
| Concurrent Activity Across Systems | Coordinate and automate containment to disrupt parallel attack paths. Assume multiple attacker footholds, initial access points. |
| rstuvwxTool Chaining | Correlate sequential tool activity, multiple failed attempts, changing access vectors. Hunt for transitions from service discovery to vulnerability-specific probing and exploitation. |
| Iterative Execution | Prepare for compressed attack timelines and simultaneous execution of parallel efforts with limited human intervention. |
| Post-Exploitation Infrastructure | Existing exploit, credential abuse, data exfiltration, endpoint and network detections remain relevant. |
| Objective Expansion | Don’t assume that all attacks are fully autonomous or exhibit a consistent execution cadence. |

Table 2. Shared AOF characteristics and their implications.

Initiated by human direction and tasking, AOFs begin an initial discovery phase based on victim information provided.

The human threat actor may enumerate an intended victim list and provide previously collected vulnerability and asset intelligence on the target network. Throughout the execution chain, an AOF will adapt and iterate as it discovers new information in a recursive reasoning pattern shared across platforms. A human actor may provide exploitation skill files or note explicitly what exploits or tools the agents should use, but this is not required for successful compromise.

Figure 3 captures these overlapping traits in the agentic attack lifecycle.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6248aa955f672a1f.png)

Figure 3. Agentic attack lifecycle.Exploitation and escalation may occur concurrently, but here we distinguish them to denote initial exploitation from escalated access that may facilitate broad network access and lateral movement.

At each phase, but particularly once the task appears complete, the AOF will summarize its [actions on objectives](https://www.microsoft.com/en-us/security/business/security-101/what-is-cyber-kill-chain). It will also summarize the access obtained and assess activity against the initial human-provided prompt to evaluate success.

Unit 42 assesses that this new AI-powered landscape will shift constantly as new platforms emerge, models mature and attackers master how to use AI-enabled frameworks.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/90efc461d31d2da1.png)

## Actions for Defenders

Each phase of an agentic attack provides defenders opportunities for detection and mitigation. The iterative problem solving patterns exhibited by AOFs offer detectable behavioral patterns that may facilitate early detection of automated attack chains. We break this into five key, overlapping defensive strategies: deny access opportunity, detect agentic adaptation, block the progression of agents through the enterprise, automate agentic disruption, and alert on the trademark features of automated attack behaviors.

The strongest outcomes for detection and prevention of AOF attacks are predicated on overlapping, automated security controls that work at each network layer, from the security perimeter to the endpoint.

### 1\. Deny Opportunity

Agentic frameworks collapse vulnerability discovery and exploitation, often executing against simultaneous, parallel attack vectors. Prevention against initial access begins at the exposed network perimeter, but requires automated mitigation solutions to match the pace of AI-enabled attackers. Defenders should take the following steps:

-   **Sanitize the attack surface.** Maintain a continuously validated external inventory with assigned owners, removing forgotten legacy systems, test sites and peripheral portals. Put internal consoles, management interfaces and APIs behind zero-trust access brokers such as Prisma Access, virtual private networks (VPNs) or mutual Transport Layer Security (TLS) rather than exposing them to the public internet.
-   **Keep secrets hidden and short-lived.** Enforce pre-commit checks and push protections to block secrets from reaching repositories. Continuously scan code history, build logs, and container images across the code-to-cloud pipeline. Replace static API keys and client secrets with short-lived, workload-bound credentials (e.g., managed identities, OpenID Connect (OIDC) federation) stored in audited vaults.
-   **Harden web applications and APIs.** For nearly 1 in 10 campaigns tracked by  
    Unit 42, AOFs like ARTEX accomplished initial access via vulnerable web applications. Deploy web roots as read-only. Block script execution in upload directories. Enforce blocking-mode web application firewalls (WAF) with per-token rate limits. Suppress verbose error messages that agents use to self-correct.
-   **Protect and modernize authentication.** Mandate phishing-resistant multi-factor authentication (MFA) such as hardware keys or passkeys for all administrators and remote access paths. Retire legacy authentication. Apply conditional access policies to workload identities and service principals, restricting them to expected network origins.
-   **Patch at exploit speed.** Models diff patches to weaponize flaws within hours of disclosure. Enforce a 24-hour virtual patch/isolation service-level agreement (SLA) — leveraging Next-Generation Firewall (NGFW) threat prevention signatures to shield unpatched services — and a 72-hour full patch SLA for internet-facing vulnerabilities, while retiring unsupported end-of-life software.
-   **Secure third-party dependencies and AI tooling.** Strictly scope vendor and multi-tenant app permissions. Treat AI coding assistant configuration files in repositories as code-execution surfaces.
-   **Eliminate anonymous Lightweight Directory Access Protocol (LDAP) binding.** Disable null binds entirely (e.g., set the seventh character of dsHeuristics to 0 in Active Directory). Enforce least-privilege LDAP access control lists (ACLs). Regularly audit and scan directory servers.
-   **Block guest account RDP access.** Deny RDP connections for guest accounts by default. Require documented ITSM ticket exceptions for any legitimate use case.

### 2\. Detect Adaptation

Adaptive exploitation at speed is the hallmark of agentic execution. To identify these behaviors in time to address inbound threats, defenders can take the following steps:

-   **Hunt on behavioral tempo over static indicators.** Framework names, user agents and source IPs rotate constantly, as attackers often relay traffic to obfuscate source addresses and the attack framework. Build detections in an AI-driven security operations center (SOC) platform around durable agentic behaviors:
    -   High-velocity request bursts
    -   Rapid retry loops with slight parameter variations after errors
    -   Compressed stage transitions (reconnaissance to privilege escalation in minutes).
-   **Monitor control-plane and data-plane velocity.** Ingest and baseline cloud control-plane, data-plane and non-interactive workload identity logs in a tamper-proof security information and event management (SIEM). Alert on sub-second capability checks, dry-run permission sweeps, mass directory enumerations and sudden bulk storage reads.
-   **Use long lookback windows to connect pauses.** Agentic operations often pair frantic bursts with hours or days-long pauses to evade threshold alerts. Maintain at least 90 days of identity and directory logs and correlate separate bursts using shared sessions, tokens or naming patterns.
-   **Deploy high-confidence deception.** Plant honeytokens (fake credentials in code/configurations, decoy API keys) and hidden administrative decoy endpoints using Cortex XDR deception capabilities. Because legitimate users never touch them, any interaction provides an immediate, zero-false-positive signal while wasting the agent's compute budget.
-   **Watch for security tool tampering and billing spikes.** Alert on attempts to query or disable endpoint detect and response (EDR) processes, as well as sudden cloud compute or large language model (LLM) API quota spikes indicative of resource hijacking.
-   **Expand endpoint, Active Directory (AD) and cloud telemetry.**
    -   Enable PowerShell Module (4103), Script Block (4104) and EngineVersion (400, for downgrade detection) logging. Enable Active Directory Certificate Services (AD CS) auditing (Object Access/Audit Certificate Services).
    -   Ingest Microsoft Purview logs (MailItemsAccessed, SharePoint/OneDrive file and sharing activity, governance, sensitivity labels, eDiscovery, and quarantine releases) into your SIEM.
-   **Detect password spraying and credential attacks.**
    -   Alert on more than two Palo Alto Networks NGFW *SMB User Password Brute Force Attempt* events per user within 1–2 hours.
    -   Alternatively, use Windows Event ID 4625 (Logon Type 3) targeting over 10 unique accounts from one IP within an hour (plus a greater than 100 attempts per 24-hour rule for "low and slow" sprays).
-   **Hunt for Kerberoasting and Authentication Server Response (AS-REP) roasting.**
    -   Watch for Windows security logs showing a single device requesting weak, easily crackable (RC4) tickets — often with unusual request flags — for four or more user-backed service accounts within 12 hours, a hallmark of Kerberoasting (Event ID 4769).
    -   Flag PowerShell commands that scan Active Directory for user accounts, permission settings or accounts configured to skip pre-authentication.
    -   Alert if an account is modified to turn off Kerberos pre-authentication (Event ID 4738), or if login and service ticket requests combine weak encryption with no pre-authentication, indicating active AS-REP roasting (correlated Event IDs 4768 and 4769).
-   **Monitor for pass-the-hash, overpass-the-hash and NT LAN Manager (NTLM) relays.** Correlate target-host Event IDs 4624 (Type 3, NTLM or Kerberos) and 4672 within one minute and source-host 4624 (Type 9, Seclogo) with 4672 on the subject account. Alert on identical NTLM CHALLENGE strings across sessions to catch PetitPotam relay attacks.
-   **Alert on AD CS misuse indicators.** Monitor for Event IDs:
    -   4887 (Non-null Subject Alternative Name (SAN) mismatching the Requester)
    -   4899 (Template updates adding risky Extended Key Usages (EKUs) like Any Purpose, Client Auth, PKINIT, Smart Card or SubCA)
    -   5145 (Relative target name containing cert via Certipy)
    -   4768 (Populated Certificate Thumbprint on non-machine accounts
    -   KDC Event ID 39 (Certificate Subject/User mismatches).
-   **Catch internal recon and lateral movement.** Alert on:
    -   BloodHound/SharpHound (5145 hitting srvsvc, lsarpc and samr from one source/port in less than 1 minute, excluding managed, traditional or user-backed service accounts
    -   SMB share enumeration (5140 hitting more than 30 unique destinations in five minutes, or admin shares C$, ADMIN$, IPC$)
    -   Windows Remote Management (WinRM) sessions (6, 91, 169 correlated with PowerShell 4103/4104)
    -   Classic recon commands (net localgroup administrators, nltest /dclist, nslookup -type=any \_ldap.\_tcp.dc., net group "domain admins" /domain).
-   **Monitor anomalous LDAP queries.** Where anonymous binds cannot be immediately disabled, alert on rare LDAP enumeration, AD CS/Active Directory Federation Services (AD FS)/pre-auth discovery via LDAP and LDAP queries from unsigned processes.
-   **Detect local persistence and rogue admin logons.** Establish redundant SIEM alerts for local account creation (4720), local group additions (4732), guest account tampering (net user / net localgroup commands) and any Domain Admin logon (4624/4625) to non-domain controller workstations.

### 3\. Block Progression

AOFs accelerate lateral movement. Poor segmentation, a lack of east-west monitoring, or insecure identity and access infrastructure can give agentic attackers the keys to the network. Unit 42 recommends the following mitigation strategies based on real world observations:

-   **Enforce strict network and tier segmentation.** Isolate internet-facing DMZ hosts from Active Directory, identity providers, virtualization management and backup infrastructure using zero trust NGFW segmentation policies. Block east-west directory and administrative protocols (LDAP, Kerberos, SMB, RDP, SSH) from exposed servers.
-   **Lock down server egress.** Deny outbound internet traffic from servers by default, allowing only required destinations. Use Advanced URL Filtering and DNS Security to block and alert on connections to unapproved webhook capture services, tunneling platforms, public file-sharing sites and external AI APIs.
-   **Enforce least privilege and just-in-time (JIT) access.** Eliminate standing administrator roles outside of monitored break-glass accounts. Restrict dangerous cloud permissions (e.g., iam:PassRole). Harden cloud instance metadata services (IMDSv2) while limiting attached role permissions. Strip OS-command execution rights from database accounts.
-   **Harden Active Directory and certificate infrastructure.**
    -   Mitigate rapid domain escalation with Cortex XDR Identity Threat Detection and Response (ITDR).
    -   Convert service accounts to Group Managed Service Accounts (gMSAs).
    -   Restrict DCSync replication rights.
    -   Enforce SMB/LDAP signing.
    -   Remove unnecessary subject-name flags on certificate templates.
-   **Throttle built-in business functions.** Agents weaponize legitimate application features in place of malware. Place strict rate limits, recipient caps and step-up approvals on bulk email/notification systems, account creation flows and password resets.
-   **Isolate the recovery path.** Maintain immutable, offline backups in a separate administrative tenant with delete protection enabled, ensuring attackers cannot destroy recovery options during lateral movement.ILMP
-   **Remediate AD CS misconfigurations.** Immediately audit and fix vulnerable certificate templates (such as ESC1, ESC2 and ESC8) using tools like Locksmith to assess operational impact and automate remediation.
-   **Zero out the Machine Account Quota.** Set ms-DS-MachineAccountQuota to 0 and remove all non-Administrator accounts from the *Add workstations to domain* user right to prevent low-privilege users from joining rogue machines.
-   **Lock down PowerShell execution.** Uninstall deprecated versions (like PowerShell v2) to block downgrade attacks. Enforce AllSigned execution policies. Enable ConstrainedLanguage mode. Restrict PowerShell access to authorized user groups via AppLocker or Windows Defender Application Control (WDAC).

### 4\. Automate Disruption

To meet mitigation parity, automated attackers require automated defenses. Procedures should facilitate rapid, reversible containment that allows defenders to stop an active threat with minimal service disruption. The following steps preserve forensics while also restricting agentic progression through the enterprise:

-   **Pre-approve rapid containment.** When an agent compromises a domain in under three hours, waiting for committee approval guarantees failure. Obtain executive sign-off in advance so SOC analysts and automated playbooks in Cortex XSOAR or Cortex AgentiX can immediately isolate hosts, suspend vendor integrations and freeze account resets.
-   **Act on identity and sessions.** Agents effortlessly rotate proxies and VPNs when blocked at the perimeter. Pair automated NGFW IP address blocks with immediate identity disablement and full session/refresh-token revocation via identity-provider integrations.
-   **Account for revocation propagation delays.** Disabling an account does not immediately kill active access tokens (which can linger for 60–90 minutes in cloud environments). Enable continuous access evaluation (CAE), revoke refresh tokens simultaneously and rotate token-signing keys where necessary.
-   **Enforce guardrails on automated responses.** Restrict automated containment to reversible, high-confidence actions (host isolation, token revocation, rate limiting) rather than destructive deletion.
-   **Evict and rotate in coordinated waves.** During incident response, avoid piecemeal cleanup that gives the agent time to adapt. Execute credential revocations, host rebuilds (never clean web servers in place) and secret rotations in synchronized waves, rotating secrets based on potential reach rather than proven use.
-   **Enforce IT service management (ITSM)-backed fail-close workflows.** Establish SOC/AD interface agreements requiring ITSM tickets for Domain Admin logons to non-Domain Controllers, local account creations (4720) and local group changes (4732). Automatically disable or contain any activity lacking a matching ticket.
-   **Automate containment for high-fidelity identity alerts.** Trigger immediate XSIAM/XSOAR containment playbooks on successful pass-the-hash alerts (using an agentic workflow to inspect 4672 privileges and choose the response) and enforce fail-close containment on any guest account modifications.

### 5\. Alert on Automation

As agents, for now, achieve exploitation through iterative reasoning, monitoring for indications of automated processing flags AOF activity early. Unit 42 recommends:

-   **Note conversational reasoning and structured comments.** Flag scripts and command-line executions in Cortex XDR telemetry containing bracketed section headers (designed for LLM output parsing), overly descriptive multi-language comments or explicit reasoning notes left inside code.
-   **Hunt for high-volume tailored encoded payloads.** Alert on single sessions generating dozens of unique, short-lived Base64-encoded payloads or single-use scripts (often 40 to over 100 per session) rather than traditional compiled malware.
-   **Monitor for sequential and Incrementing Naming Artifacts.** Hunt for automated naming conventions across file creations, user accounts, passwords and test emails (e.g., probe1, probe2 or sequential object-ID lookups on APIs).
-   **Detect tool-family and protocol anomalies.** Monitor for rapid switching across multiple distinct User-Agent families from a single source within a one-minute window, alongside sudden spikes in malformed HTTP/API requests and high 4xx/5xx error rates as the agent probes for weaknesses./
-   **Deploy redundant, layered living-off-the-land (LotL) detections.** Because AI agents execute known LotL techniques rapidly and actively attempt to disable EDR, pair endpoint detections with redundant network (NGFW) and Windows event-log alerts so containment triggers even if host telemetry is degraded.

## Conclusion

AOFs are not simply a replacement for conventional attack platforms like Sliver and Cobalt Strike. They mark a structural shift in the mechanics of intrusion.

The cybersecurity community initially sounded the alarm to prepare for AI-accelerated offense. Now, with global detections more than doubling between October and December 2026 and 38 distinct platforms already tracked — led by ARTEX, CyberStrikeAI and PentAGI —the time for preparation has passed. Today, we are actively defending against attackers enabled by AI.

Still, meeting this surge does not mean chasing every new fork or fleeting indicator. By enabling attackers to bypass human limits of speed and patience, AOFs simply exploit familiar gaps in security hygiene faster. This keeps the durable advantage for defenders rooted in fundamentals:

-   Shrinking the attack surface
-   Hunting behavioral tempo over static signatures
-   Closing LotL pathways

Attacker velocity also demands defensive decisions before an alert ever fires. When agents can compromise a domain in under three hours, waiting for humans to decide when to escalate is no longer viable.

Organizations that match automated attacks with decisive, automated defense will do more than weather today’s surge. They will raise the cost of compromise for whatever emerges next.

*[Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) is designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.*

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: The Com’s Identity-Centric Extortion Operations Are Using Cloud-Enabled Lateral Movement](https://unit42.paloaltonetworks.com/identity-extortion-cloud-lateral-movement/ "The Com’s Identity-Centric Extortion Operations Are Using Cloud-Enabled Lateral Movement")
