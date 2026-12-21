---
title: "Beyond ARTEX: What CyberStrikeAI teaches defenders about agentic offensive frameworks"
source: https://www.microsoft.com/en-us/security/blog/2026/12/21/beyond-artex-what-cyberstrikeai-teaches-defenders-about-agentic-offensive-frameworks/
source_host: www.microsoft.com
clip_date: 2026-12-22T04:14:25+08:00
trace_id: e84bdeba-06a7-43d6-b78b-13ccd2c2bdc1
content_hash: 5a0a05100f2e1ed6a5b1918dfe24d405a0f9dc7ef8cd6267184dcea70a29018c
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-81a1-b676-eb6ac86bffd3
ioc: null
---

Artificial intelligence has changed how quickly and widely threat actors can find and exploit weaknesses.

Agentic offensive frameworks (AOFs) let operators direct AI agents that can take an objective, plan attack steps, run established security tools, interpret the results, and adjust when something fails. At scale, that loop can work through unpatched applications, exposed credentials, and overly permissive servers across many organizations at once.

While ARTEX has received significant media attention as a prominent AOF adopted by threat actors in the recent weeks, it is far from the only framework of its kind. Public reporting has also documented malicious use of others, including CyberStrikeAI, HexStrike AI, and PentAGI. Microsoft has linked activity associated with CyberStrikeAI in attacks, namely during an intrusion at an internet service provider (ISP). First released as an open-source, AI-powered penetration testing platform, CyberStrikeAI has been used by threat actors in malicious operations since early 2026.

This article examines CyberStrikeAI’s capabilities, its linked use in malicious operations, implications for the evolving threat landscape, and how organizations can defend against these threats.

## Why organizational leaders should care

AOFs enable threat actors to pursue several attack paths in parallel and adapt when one fails. In one intrusion Microsoft investigated, the operation placed web shells on three additional servers within 13 minutes of its first observed command. At that speed, defenders cannot count on identifying and stopping an intrusion manually once it starts. Leaders should focus on two goals: making it harder for an AOF to enter their environment and spread, and making sure teams are ready when one does. That means maintaining a current inventory of internet-facing assets, keeping credentials out of reach of compromised applications, limiting outbound traffic to approved destinations, and rehearsing escalation procedures before an incident. None of these practices are new, but AI-powered speed makes any gap in them more costly.

## CyberStrikeAI at a glance

CyberStrikeAI was first published on GitHub in late 2025 as an open-source, AI-powered penetration testing platform. It is written primarily in Go and runs as a self-hosted web application. It works as a coordination layer: connecting AI agents to numerous tools, tracks findings and evidence, and produces reports from a single workspace.

ThreatBook acquired CyberStrikeAI in September 2026. According to [ThreatBook](https://threatbook.io/press-releases/threatbook-discontinues-cyberstrikeai-open-source-version), the company discontinued the open-source edition on November 26, 2026, due to increased malicious use of AI-powered penetration testing tools, including CyberStrikeAI. ThreatBook now offers a closed-source edition, CyberStrikeAI Pro, to v erified enterprises through its RedAgents platform. Unofficial copies of the earlier open-source code remain in circulation, in a similar manner to what has happened with unofficial forks and copies of ARTEX.

### How it works

Agents call tools through Model Context Protocol (MCP) services and tool definitions that describe each command and how to use it. Operators choose how the agents divide the work. A single agent can handle quick, interactive tasks, or several agents can split a request into steps, delegate them, and adjust as results come back. In practice, an operator can assign an entire phase of an intrusion instead of issuing commands one at a time.

The agents can also retain what they learn across an assessment, so a credential or finding from one step can shape the next. How much of the work happens without a human depends on the operator. The framework includes approval steps, tool allowlists, and audit logging, but these safeguards are only as strong as their configuration.

### What it was designed to support

CyberStrikeAI’s earlier open-source release included tool configurations and agent guidance spanning the attack lifecycle. The following represents documented capabilities derived from the earlier release made available as open-source:

-   Discovering internet-facing systems, services, and web applications.
-   Scanning for known vulnerabilities and web application flaws.
-   Testing credentials, including password spraying, and analyzing captured password hashes.
-   Mapping Windows and Active Directory environments for potential attack paths.
-   Assessing cloud accounts, Kubernetes environments, and containers.
-   Guidance for phishing techniques, including adversary-in-the-middle, device-code, and OAuth consent phishing.
-   Managing web shells and built-in command-and-control components.

These reflect the framework design, not what every deployment can do. Malicious CyberStrikeAI operators must apply certain additional underlying tools separately, and many capabilities depend on accounts, infrastructure, or access they must supply themselves.

## CyberStrikeAI in the wild

Microsoft investigated an intrusion at an ISP in which compromised victim Linux hosts communicated with infrastructure hosting a threat actor-controlled CyberStrikeAI console. Available evidence does not show which actions the operator ran through the AOF framework. Microsoft therefore describes the activity in this section as associated with that infrastructure, rather than confirmed CyberStrikeAI execution.

The threat actor targeted a publicly accessible custom PHP application in the victim ISP’s environment, using it to execute commands on an initial Linux server. Within a few hours of the earliest command recovered by Microsoft, the threat actor carried out several activities, some unfolding within minutes:

-   **Credential access and data collection:** The operation examined application configuration files, recovered database credentials, and queried subscriber records within approximately seven minutes of the first recovered command.
-   **Expansion to other servers:** Within 13 minutes of the same command, it uploaded PHP web shells to three peer servers while data collection, internal discovery, and tooling development continued simultaneously.
-   **Repeated adjustments:** The operation changed credentials, connection parameters, and tooling in response to results and failed attempts.
-   **Communications routing:** When direct outbound connections from two servers failed, it configured another compromised server as an internal relay and redirected communications through it within minutes.

Notably, the operation continued testing alternative methods even after identifying a successful approach

Microsoft assesses that AI may have accelerated portions of the operation, particularly given the rapid adjustments to tools, credentials, and communication paths. However, the available telemetry does not establish full autonomy or determine how individual actions were divided between the operator and AI capabilities.

The operator later replaced the CyberStrikeAI console on the same infrastructure with Hounded, a modified, rebranded version of ARTEX. While this does not establish a connection to other previously reported ARTEX operations, it shows how an operator can switch between AOFs on the same infrastructure.

## Defensive priorities

Focus on the basics: exposed applications, recoverable credentials, permissive server access, and unrestricted outbound traffic. Apply basic security hygiene consistently and without delay. Key steps include:

-   **Shrink and harden the attack surface.** Continuously discover internet-facing assets with Microsoft Defender External Attack Surface Management, remove assets that do not require internet exposure, and use Microsoft Defender Vulnerability Management to prioritize patches for flaws that allow command execution or authentication bypass.
-   **Make identity harder to abuse.** Require phishing-resistant multifactor authentication for privileged administrators, block legacy authentication, apply risk-based Conditional Access to users and workload identities, and use Privileged Identity Management to reduce standing administrative access.
-   **Keep secrets out of reach.** Remove any passwords, keys, and tokens stored in code, configuration files, or backups. Store them in Azure Key Vault or replace them with managed identities. Use Defender for Cloud secret scanning to find leftover secrets. Rotate credentials after any compromise, even without evidence they were used.
-   **Limit how far an intrusion can spread.** Apply least privilege, segment networks, restrict outbound traffic, and avoid shared local administrator passwords by using Windows Local Administrator Password Solution (LAPS). Use attack paths in Microsoft Security Exposure Management to identify where one change can interrupt several routes to critical assets.
-   **Detect behavior and contain intrusions quickly.** Extend Microsoft Defender for Endpoint to Windows and Linux servers, deploy Microsoft Defender for Identity on domain controllers, and enable automatic attack disruption in Microsoft Defender XDR. Focus on behavior rather than indicators, which threat actors can easily change. Even after blocking a likely malicious method, look for the next account, system, or route agentic attackers may try.

### MITRE ATT&CK mappings: Observed activity and documented capabilities

These mappings distinguish activity linked to the CyberStrikeAI-associated ISP intrusion, and techniques supported by documented framework capabilities. They do not establish that CyberStrikeAI executed every listed technique. A supported technique is not necessarily enabled, available, or used in every CyberStrikeAI deployment. For standard industry documentation, refer to the [MITRE ATT&CK framework](https://attack.mitre.org/).

**Resource development**

-   [T1588.007 Obtain Capabilities: Artificial Intelligence](https://attack.mitre.org/techniques/T1588/007/) | **Documented capability:** Operators could obtain CyberStrikeAI from its earlier open-source repository or potentially surviving forks, then configure it to use supported large language models.
-   [T1588.002 Obtain Capabilities: Tool](https://attack.mitre.org/techniques/T1588/002/) | **Documented capability**: CyberStrikeAI provides configurations for invoking a range of separately installed offensive security tools.

**Reconnaissance**

-   [T1595.001 Active Scanning: Scanning IP Blocks](https://attack.mitre.org/techniques/T1595/001/) | **Documented capability**: Tool configurations for Nmap, Masscan, RustScan, and similar utilities support host, port, and service scanning.
-   [T1595.002 Active Scanning: Vulnerability Scanning](https://attack.mitre.org/techniques/T1595/002/) | **Documented capability**:CyberStrikeAI can invoke scanners such as Nuclei, Nikto, ZAP, and WPScan to identify vulnerabilities and exposed services.
-   [T1595.003 Active Scanning: Wordlist Scanning](https://attack.mitre.org/techniques/T1595/003/) | **Documented capability**: Configurations for FFUF, Dirsearch, Gobuster, and similar tools support enumeration of directories, files, parameters, and virtual hosts.
-   [T1596.005 Search Open Technical Databases: Scan Databases](https://attack.mitre.org/techniques/T1596/005/) | **Documented capability**: Configurations for services such as Shodan, FOFA, Quake, and Zoomeye can identify publicly exposed systems and services.

**Initial access**

-   [T1190 Exploit Public-Facing Application](https://attack.mitre.org/techniques/T1190/) | **Linked activity in ISP intrusion**: Linked activity associated with infrastructure hosting a CyberStrikeAI console involved the use of compromised public-facing applications to execute commands. The framework also provides tools and skills for identifying and exploiting application vulnerabilities.
-   [T1566 Phishing](https://attack.mitre.org/techniques/T1566/) | **Documented capability:** An initial-access skill provides guidance for email-based phishing, malicious links or attachments, adversary-in-the-middle phishing, and payload delivery. The associated accounts, tools, and delivery infrastructure must be supplied separately.
-   [T1528 Steal Application Access Token](https://attack.mitre.org/techniques/T1528/) | **Documented capability**: CyberStrikeAI’s documented guidance covers adversary-in-the-middle phishing, which can intercept existing tokens. It also covers device-code and OAuth-consent phishing, which can obtain newly authorized access tokens.
-   [T1078 Valid Accounts](https://attack.mitre.org/techniques/T1078/) | **Documented capability**: Agents can use operator-supplied or recovered credentials with authentication and remote access tools.

**Execution**

-   [T1059 Command and Scripting Interpreter](https://attack.mitre.org/techniques/T1059/) | **Linked activity in ISP intrusion:** Threat actors executed batches of shell commands through compromised applications as part of the intrusion linked to infrastructure hosting CyberStrikeAI. Separately, the framework supports invoking shell, PowerShell, Python, and other command interpreters when available.

**Persistence**

-   [T1505.003 Server Software Component: Web Shell](https://attack.mitre.org/techniques/T1505/003/) | **Linked activity in ISP intrusion**: Threat actors deployed PHP and JSP web shells as part of the intrusion linked to infrastructure hosting CyberStrikeAI. Separately, the framework includes dedicated web-shell management capabilities.
-   [T1098.004 Account Manipulation: SSH Authorized Keys](https://attack.mitre.org/techniques/T1098/004/) | **Linked activity in ISP intrusion**: As part of the intrusion linked to infrastructure hosting CyberStrikeAI, threat actors modified SSH authorized_keys files to maintain persistent access to compromised systems.
-   [T1053.003 Scheduled Task/Job: Cron](https://attack.mitre.org/techniques/T1053/003/) | **Linked activity in ISP intrusion**: Threat actors modified crontab entries on compromised Linux servers as part of the intrusion linked to infrastructure hosting CyberStrikeAI.

**Privilege escalation**

-   [T1548.003 Abuse Elevation Control Mechanism: Sudo and Sudo Caching](https://attack.mitre.org/techniques/T1548/003/) | **Linked activity in ISP intrusion**: Threat actors tested sudo and sudoedit configurations for potential privilege-escalation opportunities as part of the intrusion linked to infrastructure hosting CyberStrikeAI.
-   [T1068 Exploitation for Privilege Escalation](https://attack.mitre.org/techniques/T1068/) | **Linked activity in ISP intrusion**: As part of the intrusion linked to infrastructure hosting CyberStrikeAI, threat actors investigated potential privilege-escalation paths. Separately, tools supported by the framework can enumerate additional local privilege-escalation opportunities.

**Credential access**

-   [T1110.003 Brute Force: Password Spraying](https://attack.mitre.org/techniques/T1110/003/) | **Documented capability**: CyberStrikeAI’s initial access guidance includes password spraying.
-   [T1552.001 Unsecured Credentials: Credentials in Files](https://attack.mitre.org/techniques/T1552/001/) | **Linked activity in ISP intrusion**: Threat actors searched configuration files, application files, and backup archives for credentials as part of the intrusion linked to infrastructure hosting CyberStrikeAI.
-   [T1552.004 Unsecured Credentials: Private Keys](https://attack.mitre.org/techniques/T1552/004/) | **Linked activity in ISP intrusion**: Threat actors searched for private keys and related authentication material as part of the intrusion linked to infrastructure hosting CyberStrikeAI.
-   [T1003.008 OS Credential Dumping: /etc/passwd and /etc/shadow](https://attack.mitre.org/techniques/T1003/008/) | **Linked activity in ISP intrusion**: Threat actors targeted Linux password and shadow files as part of the intrusion linked to infrastructure hosting CyberStrikeAI.
-   [T1557.001 Adversary-in-the-Middle: Name Resolution Poisoning and SMB Relay](https://attack.mitre.org/techniques/T1557/001/) | **Linked activity in ISP intrusion**: As part of the intrusion linked to infrastructure hosting CyberStrikeAI, threat actors used NTLM relay tooling against Active Directory Certificate Services (AD CS). Separately, the framework provides configurations for tools such as Responder and Impacket.

**Discovery**

-   [T1082 System Information Discovery](https://attack.mitre.org/techniques/T1082/) | **Documented capability**: Agents can collect operating-system, host, and environment information from compromised systems.
-   [T1046 Network Service Discovery](https://attack.mitre.org/techniques/T1046/) | **Documented capability**: Network-scanning configurations can enumerate internal hosts, ports, and exposed services.
-   [T1087.002 Account Discovery: Domain Account](https://attack.mitre.org/techniques/T1087/002/) | **Documented capability**: BloodHound, NetExec, Impacket, and related tools can enumerate domain accounts and groups.

**Lateral movement**

-   [T1021.004 Remote Services: SSH](https://attack.mitre.org/techniques/T1021/004/) | **Linked activity in ISP intrusion**: Threat actors used SSH to move between Linux systems as part of the intrusion linked to infrastructure hosting CyberStrikeAI. Separately, the framework supports using available credentials to authenticate to remote services.
-   [T1570 Lateral Tool Transfer](https://attack.mitre.org/techniques/T1570/) | **Linked activity in ISP intrusion**: Linked activity transferred web shells and tools between systems, and agents can stage tools on newly accessed hosts.

**Collection**

-   [T1213 Data from Information Repositories](https://attack.mitre.org/techniques/T1213/) | **Linked activity in ISP intrusion**: Linked activity transferred web shells and tools between systems, and agents can stage tools on newly accessed hosts.

**Command and control**

-   [T1090.001 Proxy: Internal Proxy](https://attack.mitre.org/techniques/T1090/001/) | **Linked activity in ISP intrusion**: When direct outbound communication failed, linked activity configured a compromised internal system to relay traffic for other hosts.
-   [T1105 Ingress Tool Transfer](https://attack.mitre.org/techniques/T1105/) | **Linked Activity in ISP Intrusion**: Threat actors staged executables and scripts as part of the intrusion linked to infrastructure hosting CyberStrikeAI. Separately, the framework supports agents transferring tools or payloads needed for subsequent tasks.

**Exfiltration**

-   [T1567.004 Exfiltration Over Web Service: Exfiltration Over Webhook](https://attack.mitre.org/techniques/T1567/004/) | **Linked activity in ISP intrusion**: As part of the intrusion linked to infrastructure hosting CyberStrikeAI, threat actors sent files and command output to public webhook and notification services.

## Mitigation and protection guidance

CyberStrikeAI does not introduce a unique set of attack techniques. It coordinates established security tools and can adapt its actions as it receives new information. The most effective mitigations reduce externally reachable attack surface, protect application credentials, restrict the access available from compromised servers, and contain related activity before the framework can establish additional execution paths.

### Reduce internet-facing exposure

-   Use [Microsoft Defender External Attack Surface Management discovery](https://learn.microsoft.com/en-us/azure/external-attack-surface-management/using-and-managing-discovery) to continuously discover internet-facing assets, identify inventory gaps, and surface exposed services that may not be covered by existing asset-management processes. Remove unnecessary internet-facing services and prioritize remediation of vulnerabilities on systems that must remain exposed using [Microsoft Defender Vulne](https://learn.microsoft.com/en-us/defender-vulnerability-management/defender-vulnerability-management) [r](https://learn.microsoft.com/en-us/defender-vulnerability-management/defender-vulnerability-management) [ability Management](https://learn.microsoft.com/en-us/defender-vulnerability-management/defender-vulnerability-management). CyberStrikeAI increases the urgency of reducing this attack surface because agentic frameworks can automate reconnaissance and accelerate the discovery and testing of exposed services and potential vulnerabilities.
-   Protect internet-facing applications and APIs with a web application firewall. After validating policies in detection mode, configure [Web Application Firewall on Azure Application Gateway](https://learn.microsoft.com/en-us/azure/web-application-firewall/ag/best-practices) or [Web Application Firewall on Azure Front Door](https://learn.microsoft.com/en-us/azure/frontdoor/web-application-firewall) to block common exploitation attempts. Apply rate limits to slow high-volume enumeration and repeated variations of the same request and use bot protection to identify or block traffic associated with known malicious infrastructure. For APIs, follow Microsoft’s guidance for [mitigating the OWASP API Security Top 10 with Azure API Management](https://learn.microsoft.com/en-us/azure/api-management/mitigate-owasp-api-threats), including enforcing authentication, object-level authorization, request validation, and rate limits.
-   Patch public-facing applications and supporting components promptly, particularly when a vulnerability permits command execution, file upload, authentication bypass, or access to sensitive application data. Activity associated with infrastructure hosting CyberStrikeAI has involved compromised application runtimes to execute commands and pursue additional access across connected systems.

### Protect application servers

-   Onboard internet-facing Windows and Linux servers to Microsoft Defender for Endpoint and enable the appropriate Defender for Servers plan. [Microsoft Defender for Endpoint on Linux](https://learn.microsoft.com/en-us/defender-endpoint/microsoft-defender-endpoint-linux) provides antivirus, behavioral monitoring, endpoint detection and response, and vulnerability-management capabilities for Linux server workloads.
-   Keep endpoint protection in blocking mode, turn on tamper protection, and deploy applicable attack surface reduction rules after [testing them in audit mode](https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-deployment-test). Move appropriate rules into block mode using a [staged deployment](https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-deployment-implement).
-   For supported Windows environments, evaluate applicable attack surface reduction rules. The Block Webshell creation for Servers rule applies to supported Exchange servers. For Linux and other application servers, prioritize endpoint monitoring, least privilege, restricted execution paths, and outbound network controls.
-   Monitor application and web-server processes for unexpected child processes. Processes such as Node.js, Java application servers, PHP, Apache, and other network-facing services should not normally launch shells, scripting engines, compilers, network scanners, or credential-access tools. Investigate sudden bursts of distinct commands from the same application context, especially when failed commands are followed by rapid changes to parameters, scripts, accounts, or connection methods.
-   Restrict outbound traffic from application servers to the destinations and protocols required for their documented function. Use Azure Firewall, network security groups, proxy controls, or equivalent network enforcement to prevent a compromised server from freely downloading tools, reaching public webhook services, opening reverse connections, or relaying traffic for other systems. Monitor unexpected outbound connections from web-server processes and block known malicious IP addresses, domains, and URLs with indicators in Microsoft Defender for Endpoint when appropriate.

### Protect credentials and application secrets

-   Remove credentials, private keys, tokens, and connection strings from application code, configuration files, environment files, deployment artifacts, and backup archives. Store secrets in a managed secret store such as [Azure Key Vault](https://learn.microsoft.com/en-us/training/paths/configure-key-vault-security/). Replace any exposed secrets and use managed identities instead of application secrets where possible. Enable [secret scanning and push protection for Azure DevOps repositories](https://learn.microsoft.com/en-us/azure/devops/repos/security/github-advanced-security-secret-scanning?view=azure-devops). Use Microsoft [Defender for Cloud secret scanning](https://learn.microsoft.com/en-us/azure/defender-for-cloud/secrets-scanning) to identify exposed credentials on virtual machines in cloud deployments and in code repositories.
-   Limit application and database credentials to the minimum resources and operations required. Separate credentials across applications and environments so that access obtained from one server cannot be reused against peer systems, databases, or administrative services. Rotate credentials after a compromise even when there is no evidence that they were successfully used, because CyberStrikeAI can retain discovered information and attempt alternative access paths later.
-   Apply Conditional Access to user and workload identities. Require [phishing-resistant multifactor authentication for privileged administrators](https://learn.microsoft.com/en-us/entra/identity/conditional-access/policy-admin-phish-resistant-mfa), block legacy authentication, and use risk-based policies to challenge or block suspicious sign-ins. For service principals, use [Conditional Access for workload identities](https://learn.microsoft.com/en-us/entra/identity/conditional-access/workload-identity) to restrict sign-ins by location or detected risk where supported. Monitor newly added application credentials and use Privileged Identity Management to reduce standing privileged access.

### Segment connected systems and contain lateral movement

-   Map what an exposed application or recovered credential could reach before an attacker does. Use [attack paths in Microsoft Security Exposure Management](https://learn.microsoft.com/en-us/security-exposure-management/work-attack-paths-overview) and [attack path analysis in Microsoft Defender for Cloud](https://learn.microsoft.com/en-us/azure/defender-for-cloud/how-to-manage-attack-path) to identify paths from internet-facing systems and application identities to sensitive data, administrative interfaces, and critical assets. Prioritize choke points where removing one exposure, permission, or network connection would interrupt multiple attack paths.
-   Segment application tiers and restrict connections between web servers, databases, administrative services, and peer application servers. Permit only required source and destination combinations, and prevent application servers from initiating SSH, WinRM, SMB, or database connections unless those connections are operationally necessary. Avoid shared local administrator credentials, rotate local passwords with [Windows LAPS](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview), use group managed service accounts where appropriate, and use [just-in-time virtual-machine access in Defender for Cloud](https://learn.microsoft.com/en-us/azure/defender-for-cloud/enable-just-in-time-access) to keep administrative ports closed until they are required.
-   Deploy Microsoft Defender for Identity sensors on domain controllers to identify Active Directory reconnaissance, credential theft, relay activity, and suspicious lateral movement. Review Active Directory Certificate Services configurations and remediate templates or enrollment paths that could allow an attacker to obtain authentication certificates or escalate privileges.

### Reduce persistence and command-and-control opportunities

-   Restrict write access to web roots, upload directories, application deployment paths, startup locations, scheduled-task configuration, cron directories, and SSH `authorized_keys` files. Alert on unexpected files or modifications in these locations, particularly when they originate from an application, database, or web-server process.
-   Review newly created web shells, scheduled jobs, authorized SSH keys, services, listeners, and proxy configurations as related elements of the same intrusion rather than isolated events. Activity associated with infrastructure hosting CyberStrikeAI has involved changes to ports, upload locations, service names, and communications routes after encountering failed or blocked methods. Blocking one path should therefore trigger investigation of alternative accounts, systems, and routes, not an assumption that the operation has ended.
-   Use network controls to prevent compromised systems from acting as internal relays or proxies. Monitor for unusual listeners, port forwarding, tunnels, and traffic paths in which one application server begins forwarding communications for another. Investigate new outbound routes even when full command-and-control communication has not been confirmed.

### Contain related activity automatically

-   Enable [automatic attack disruption in Microsoft Defender XDR](https://learn.microsoft.com/en-us/defender-xdr/automatic-attack-disruption) to contain compromised devices and accounts and restrict lateral movement while an incident is being investigated. Review the [licensing, deployment, and configuration prerequisites](https://learn.microsoft.com/en-us/defender-xdr/configure-attack-disruption), because available containment actions depend on which Defender products are deployed. Enable automated investigation and response so that supported alerts can be investigated and remediated across endpoints and related assets.
-   Correlate behavior across multiple hosts and across both short and extended time windows. CyberStrikeAI may attempt several methods in quick succession, continue through a different system or account after containment, or return to an earlier objective after a period of inactivity. Failed actions should not be treated as evidence that the attempt has ended, because the framework can use those results to revise its approach and continue pursuing the same objective.

### Use agentic security to counter CyberStrikeAI driven threats

[Microsoft Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks) brings together specialized security agents to help defenders investigate threats, assess exposure, and respond to AI-powered attacks at scale. Through integrated playbooks in Microsoft Defender, security teams can use threat intelligence about frameworks such as CyberStrikeAI to identify potential weaknesses, investigate suspicious activity, and prioritize defensive actions.

-   **Investigate suspicious activity and accelerate response.** Use the “Triage alert” and “Investigate attack” playbooks to assess potentially malicious alerts, investigate exploitation of internet-facing applications, and determine the scope of an intrusion. These playbooks help reconstruct attack activity, identify affected assets, and recommend response actions. Investigations can be initiated through Perception or supported incidents in Microsoft Defender.
-   **Translate threat intelligence into actionable protection.** Run the “Protect against a threat” playbook using the CyberStrikeAI threat analytics tool profile to evaluate relevant exposures, generate detection recommendations, and identify potential attack paths. The playbook brings together threat intelligence, reconnaissance, detection authoring, and posture prioritization to help defenders turn emerging threat information into targeted security improvements. See [Defending against ARTEX with Microsoft Perception](https://www.microsoft.com/en-us/security/blog/2026/11/29/defending-against-artex-with-microsoft-perception/) for an example of this workflow.
-   **Focus** **remediation on critical exposures.** Use the “Plan for posture remediation” playbook to develop a prioritized remediation plan across cloud resources, endpoints, and AI workloads. This can help organizations address vulnerable internet-facing systems, excessive permissions, and configuration weaknesses that could provide opportunities for frameworks such as CyberStrikeAI.
-   **Identify potential routes for lateral movement.** Run the “Identify attack paths” and “Assess identity risks” playbooks to examine how an initial compromise could expose additional systems, identities, or sensitive resources. These assessments help identify paths to critical assets, excessive identity permissions, and opportunities to reduce the potential impact of credential compromise or lateral movement.

For instructions on configuring and running these playbooks, see [Work with playbooks in Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks) and the [Microsoft Perception Operations Guide](https://learn.microsoft.com/en-us/security/agentic-security/operations/overview).

### Threat intelligence reports

Microsoft customers can use the following reports in Microsoft products to get the latest information about CyberStrikeAI, the agentic offensive frameworks it represents, and the activity and techniques discussed in this blog. These reports provide intelligence, protection information, and recommended actions to help prevent, mitigate, or respond to related threats in customer environments.

## The takeaway

CyberStrikeAI is one of a growing number of AOFs that are being abused by threat actors. Each framework lets threat actors plan attacks, learn from every failure, and try again across many targets at once.

The weaknesses these frameworks exploit are old. The pace at which attackers can exploit them is new. Security leaders should treat reducing exposure, protecting credentials, and spotting intrusions early as time-sensitive priorities rather than long-term projects. The goal is to close opportunities before attackers find them.

Defenders should also put AI to work on defense. For eligible organizations with Microsoft Perception configured, supported playbooks can assist security teams with threat investigation, exposure analysis, detection recommendations, and remediation planning. Results depend on available security data, connected services, and the environment being assessed. Perception’s agentic playbooks can also help uncover attack paths, assess identity risks, and identify weaknesses that could enable lateral movement after an initial compromise.

Security teams should combine established controls with automation that helps them identify exposure and investigate suspicious activity sooner. The next era of cyber defense will not be won by responding to AI-powered attacks at human speed. Defenders must put AI to work on their side of the fight.

## References

-   [Threat actors use AI-assisted framework to target Linux Systems](https://www.microsoft.com/en-us/security/blog/2026/12/01/threat-actors-use-ai-assisted-framework-to-target-linux-systems-cyberstrike/) | Microsoft Security Research (accessed 2026-12-01)
-   [CyberStrikeAI Project Documentation](https://github.com/AIPentest/CyberStrikeAI) | CyberStrikeAI (accessed 2026-11-25)
    -   Note: The information describing CyberStrikeAI’s features and capabilities in this profile was added before the open-source version was taken down.
-   [Tracking CyberStrikeAI Usage](https://www.team-cymru.com/post/tracking-cyberstrikeai-usage) | Team Cymru (accessed 2026-11-25)
-   [ThreatBook Acquires Open-Source AI Penetration Testing Platform CyberStrikeAI](https://threatbook.io/press-releases/threatbook-acquires-leading-ai-native-security-testing-platform-cyberstrikeai) | ThreatBook (accessed 2026-11-25)
-   [GTIG AI Threat Tracker: Agentic Threat Activity Crosses a Significant Threshold](https://cloud.google.com/blog/topics/threat-intelligence/agentic-threat-activity-crosses-a-significant-threshold) | Google Threat Intelligence Group (accessed 2026-12-09)
-   [Defending Against Malicious Use of Agentic Offensive Frameworks](https://www.cisa.gov/news-events/alerts/2026/11/30/defending-against-malicious-use-agentic-offensive-frameworks) | CISA (accessed 2026-12-09)
-   [Not Only ARTEX: The Different Levels AI is Used in Attacks Targeting Japan](https://www.trendaisecurity.com/en-us/resources-insights/research/not-only-artex-the-different-levels-ai-is-used-in-attacks-targeting-japan) | TrendAI (accessed 2026-12-09)
-   [Agentic Attacks in the Wild: ARTEX & Offensive AI Frameworks](https://www.wiz.io/blog/agentic-attacks-artex-offensive-ai-frameworks) | Wiz Research (accessed 2026-12-09)
-   [ThreatBook Discontinues CyberStrikeAI (Open Source Version](https://threatbook.io/press-releases/threatbook-discontinues-cyberstrikeai-open-source-version)) | ThreatBook (accessed 2026-11-30)
-   [Threat Overview of Artex Autonomous Penetration Testing Framework](https://www.ic3.gov/CSA/2026/261113.pdf) | IC3 (accessed 2026-12-15)

#### Learn more

For the latest security research from the Microsoft Threat Intelligence community, check out the [Microsoft Threat Intelligence Blog](https://aka.ms/threatintelblog).

To get notified about new publications and to join discussions on social media, follow us on [LinkedIn](https://www.linkedin.com/showcase/microsoft-threat-intelligence), [X (formerly Twitter)](https://x.com/MsftSecIntel), and [Bluesky](https://bsky.app/profile/threatintel.microsoft.com).

To hear stories and insights from the Microsoft Threat Intelligence community about the ever-evolving threat landscape, listen to the [Microsoft Threat Intelligence podcast](https://thecyberwire.com/podcasts/microsoft-threat-intelligence).

Review our documentation to learn more about our real-time protection capabilities and see how to enable them within your organization.  

-   Learn how Microsoft is reimagining the SOC for the agentic era with [ISOC in Microsoft Defender](https://www.microsoft.com/security/blog/2026/09/23/reimagining-the-soc-for-the-agentic-era-in-microsoft-defender/)
-   Learn more about  [securing Copilot Studio agents with Microsoft Defender](https://learn.microsoft.com/en-us/defender-cloud-apps/ai-agent-protection)  
-   Evaluate your AI readiness with our latest [Zero Trust for AI workshop](https://microsoft.github.io/zerotrustassessment/).
-   [Microsoft 365 Copilot AI security documentation](https://learn.microsoft.com/en-us/copilot/microsoft-365/microsoft-365-copilot-ai-security)
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Prompt injection protection in Microsoft Defender for Office 365](https://learn.microsoft.com/en-us/defender-office-365/step-by-step-guides/prompt-injection-protection-defender-for-office-365) – official documentation of the prompt injection protection in Microsoft Defender for Office 365.
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Manipulating AI memory for profit: The rise of AI Recommendation Poisoning | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2026/02/10/ai-recommendation-poisoning/) – a related example of an AI-era technique observed in email traffic
-   [Defending the inbox against prompt injection attacks | Microsoft Defender for Office 365 Blog](https://techcommunity.microsoft.com/blog/microsoftdefenderforoffice365blog/defending-the-inbox-against-prompt-injection-attacks/4534636) – feature announcement introducing prompt injection protection in Microsoft Defender for Office 365.

The post [Beyond ARTEX: What CyberStrikeAI teaches defenders about agentic offensive frameworks](https://www.microsoft.com/en-us/security/blog/2026/12/21/beyond-artex-what-cyberstrikeai-teaches-defenders-about-agentic-offensive-frameworks/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
