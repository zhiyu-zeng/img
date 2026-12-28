---
title: Close search modal
source: https://unit42.paloaltonetworks.com/rmm-abuse-threat-hunting/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-28T23:55:15+08:00
trace_id: 6ea21d96-3e5d-4bef-b238-93e2a8980180
content_hash: b97ac0ea8c4108dffd27037cd994c0b24c734e0698e843a7ad294e2fe4ebc6cb
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 44475244-d011-81af-960b-dd39fc4d80cd
ioc:
  cves: []
  cwes: []
  hashes:
    - 174c1065b52e870ae00bfcde4b30ccdd475da0800d54b1662e3b1dfa06b18230
    - 187eeee9e518011de1b87cfb0ed03e12ea551e9011f0c8defdd0e4535e672da2
    - 1a287a7f08f184429e4b34834da50e8b8c6e21b680f417af520c9ffe19f71eac
    - 26955ef5b97d2c3d5387dc692bf07a5e10117e85b96159b5ef102ab16f6e14d2
    - 415955f5243168e87dd6c8b370b68b1ad874e506867a7f613fb080b4325b00c4
    - 4491af3af73e33d98da93c26c438ed8f28cc4635a8b41d5ede5e415a8be43c7f
    - 530a49321712c3d94ebec914c077f52815c81a5f2aaa127d2d0b5b213db3f927
    - 6a90252f6d70443d960d6ac029dbd446
    - 6d962885ba35313dc82a428cfe8f4a4bd704795b7c0864334a37c098f22f66f0
    - 8eecfde0514d6750e74c4866d9defd648d5c68d878f2b9ebe004ce78792eeaa3
    - a6719d57611e189cc0f74a08337923534b0bda0f5be8694ab8bfbc58430b2958
    - a8a710bcd7404550a1c98e9e9ee6c0c1
    - c59e673c2960bdaa3f48d9ed4c9111503bfd53906e0883cf026596fce75832c7
    - c5a23de2786d9984976938a9c73876c6642838b3f95ab62d866d4c6fe540d91c
    - c934cc868a7e985753ccaaef66d3e0714819be1d5549d600e113e09c93142cb9
    - f0b332ed4ff4f4dde04cf7463b6aba23d8cd3198bd763a627c5c196c2d775760
  domains: []
  tools: []
  techniques: []
---

## Executive Summary

Across campaigns ranging from financially motivated cybercrime to espionage, we have observed attackers deploying remote monitoring and management (RMM) clients to obtain the same control as a remote access Trojan (RAT). An RMM tool is legitimate for authorized use. It is signed by a reputable vendor, its traffic is typically allowed by organizations, and it behaves the same way whether operated by an IT team or an attacker. This makes abuse with RMMs difficult to detect in practice, but a consistent analytical method we have developed allows defenders to tell the two apart.

To demonstrate our analytical framework in practice, we examined two intrusion sets from our 2026 telemetry that exemplify how different attackers exploit RMM tools.

First, we investigated an active, financially motivated campaign, tracked as CL-CRI-1313. The attackers behind this cluster of activity distribute trojanized downloads of popular software that silently install a rogue RMM client. The attackers used a rogue RMM client to deploy Digger, a previously unknown RAT that manages cryptominers and steals credentials.

In a second intrusion, we identified an activity cluster tracked as CL-UNK-1332 where attackers compromised a government web server in Southeast Asia and installed an RMM client as a fallback channel into the network.

Distinguishing legitimate use from misuse depends entirely on operational circumstances. Individual RMM artifacts are rarely malicious in isolation, so we evaluated both intrusions against a four-layer hunting model, focusing on context, delivery, hiding and impact. We provide practical hunting guidance for each layer, describing the artifacts that indicate misuse rather than routine administration.

In both of these cases, we found no evidence of a new vulnerability or weakness in the various legitimate RMM products detailed in this article.

Palo Alto Networks customers are better protected from the threats discussed above through the following products and services:

-   [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire)
-   [Advanced URL Filtering](https://docs.paloaltonetworks.com/advanced-url-filtering), [Advanced DNS Security](https://docs.paloaltonetworks.com/dns-security) and [Advanced IP Defense](https://www.paloaltonetworks.com/network-security/advanced-ip-defense)
-   [Prisma Browser](https://docs.paloaltonetworks.com/prisma-access-browser)
-   [Cortex Agentic Endpoint Security](https://www.koi.ai/product/endpoint)
-   [Cortex XDR](https://docs-cortex.paloaltonetworks.com/p/XDR) and [XSIAM](https://docs-cortex.paloaltonetworks.com/p/XSIAM)
-   [Idira Endpoint Privilege Manager (EPM)](https://docs.cyberark.com/epm/latest/en/content/intro/introduction.htm)
-   [Idira Privileged Access Management (PAM)](https://docs.cyberark.com/secrets-manager-saas/latest/en/content/conjurcloud/cl_conjurcloudoverview.htm?tocpath=Get%20started%7C_____1)
-   [Idira Secrets Manager](https://docs.cyberark.com/secrets-manager-saas/latest/en/content/resources/_topnav/cc_home.htm)

[Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) are designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.

If you think you might have been compromised or have an urgent matter, contact the [Unit 42 Incident Response team](https://start.paloaltonetworks.com/contact-unit42.html).

|     |     |
| --- | --- |
| **Related Unit 42 Topics** | **[Remote Access Tools (RATs)](https://unit42.paloaltonetworks.com/tag/remote-access-trojan/), [Cybercrime,](https://unit42.paloaltonetworks.com/category/cybercrime/) RMM Abuse** |

## Abuse with RMMs — A Guide for the Uninitiated

[RMM](https://aws.amazon.com/what-is/remote-monitoring-and-management/) tools, such as AnyDesk and ScreenConnect, allow administrators to monitor and operate computers remotely. Most of these products share a common design. A lightweight client runs on the managed endpoint, usually as a service so that it starts with each system restart. The client connects to a remote server, and the administrator reaches the endpoint through that relay.

This architecture is intentional for legitimate administrative workflows. It allows any help desk technician to reach a laptop on a home network.

However, for an attacker, the same design solves several operational challenges at once.

Attackers need a method to run commands and move files, a way to return after a reboot or a password change, and a communication channel that will not draw any unwanted attention.

These needs are often met by a RAT — a malicious program written specifically to give an attacker remote control of a computer. However, a RAT must be developed or purchased, protected against defender analysis, delivered without being detected, and kept running on a host where security products are actively looking for it. Each of these steps is costly and creates artifacts that defenders know how to detect.

To bypass these hurdles, attackers increasingly rely on a living-off-the-land ([LotL](https://www.bitdefender.com/en-us/business/infozone/what-are-lotl-attacks)) approach, leveraging legitimate, pre-existing or trusted administrative tools rather than custom malware to blend into normal system activity. Attackers can use RMM tools as part of this strategy.

## Abuse with RMMs in Practice

Two recent intrusion sets captured in our telemetry highlight how attackers are actively misusing legitimate RMM software. From an automated criminal operation targeting hundreds globally (CL-CRI-1313) to a precision hands-on-keyboard intrusion against a government entity (CL-UNK-1332), both operations relied on RMM tools as integral links in their attack chains.

To identify malicious misuse of legitimate RMM software, we analyzed our telemetry using a four-layer model:

-   **Context**: Is this tool expected on this host, for this user, in this organization?
-   **Delivery**: Where did the tool come from and how was it installed?
-   **Hiding**: How is the tool disguised or kept out of sight?
-   **Impact**: What happened after the tool connected to the host?

An isolated anomaly on one layer is common, but simultaneous anomalies on multiple layers rarely are. Our model helps to reveal, correlate and assess these layered threats.

### CL-CRI-1313: A Criminal Campaign Built on Rogue ScreenConnect Clients

Since January 2026, the attackers behind CL-CRI-1313 have been operating a fake-download scheme that has infected hundreds of victims globally, to deploy a previously unknown mining-focused RAT we named Digger. The attackers misused RMM clients extensively for persistence and payload deployment. The lure choice and the end goal of GPU mining for financial gain suggest that the attackers are specifically targeting an audience with high-security endpoints. The attackers operate more than 100 look-alike domains impersonating about 40 popular utilities; none of the impersonated products were compromised or at fault in these attacks.

While hunting for suspicious RMM activity, we identified a recurring pattern: a rogue ScreenConnect client masquerading as Microsoft Visual C++ runtime tools dropping ZIP archives into temporary directories.

When we traced this activity back to its source, we found CL-CRI-1313’s mining operation. CERT Orange Polska reported on an [earlier phase of this campaign](https://cert.orange.pl/aktualnosci/dystrybucja-strojanizowanego-oprogramowania-rmm-z-wykorzystaniem-modeli-ai/) in April 2026. Since then, the operator has changed its delivery chain, its ScreenConnect infrastructure and its set of lures. Below, we describe the current chain and document what happens once the attackers’ ScreenConnect connects: the deployment of Digger, a previously unknown RAT.

For initial access, the attackers operate look-alike lure domains impersonating popular products. Figure 1 shows one of the lure domains used by the attackers.

![Screenshot of the Windows Update Blocker website. The main section features a graphic with a shield and a blue graph. Text reads: "Take Command of Windows Updates with Update Blocker." A button is labeled "Get the App Update Blocker." The website menu at the top includes links labeled Home, Overview, Capabilities, Get the App, Help, Knowledge Base, and Translator.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/63a0d015506a3637.png)

Figure 1. Updateblocker\[.\]org landing page impersonating another vendor’s product.

The landing page’s download button routes visitors through dynamic DNS redirectors to a ZIP archive hosted on cloud storage. The archive from our intrusion set contained an executable used to sideload a malicious DLL, an MSI installer and the legitimate software the user intended to download. Figure 2 shows the infection chain in our intrusion set, as seen in Cortex XDR.

![Diagram illustrating a cyber attack process. It begins with "Victim" and flows through various stages. The process includes "ScreenConnect Client," "PowerShell script," and "Digger". It proceeds to "Mining tool" detailing activities like sideloading, launching decoys, defense tampering, and stealing credentials. Icons represent each stage.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f75813dbbf0bfa0.jpg)

Figure 2. CL-CRI-1313 example infection chain.

The MSI installs a genuine ScreenConnect client configured for the attacker’s relays. The installation is disguised as a Microsoft component by using a folder such as C:\\Program Files (x86)\\Microsoft Visual C++ 2017\\ and registering its service under a name that resembles a Visual C++ version number, such as 14.16.27012.6.

The RMM client binary also carries the operator’s configuration inside its Authenticode signature block. This technique, known as [Authenticode stuffing](https://vcsjones.dev/authenticode-stuffing-tricks/), retains a vendor signature while carrying the attacker’s settings. The configuration is structured as shown in Figure 3.

![Code snippet showing a file path and parameters related to ScreenConnect and ClientService with server and port details.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/26822aad14b67311.png)

Figure 3. A rogue ScreenConnect client configuration.

This code allows the attackers to silently set up a connection to their command-and-control (C2) server over ScreenConnect, while keeping the RMM client’s signature and validity.

Shortly after each new connection, the operator pushes a two-step PowerShell script through ScreenConnect, with placeholders filled in automatically for each host:

-   The first step weakens the host’s defenses and adds persistence through a Run key and a scheduled task.
-   The second step downloads the payload and launches it through a one-time scheduled task. Because the task runs under the Task Scheduler service, this also breaks the process chain between ScreenConnect and the payload.

As part of the hiding techniques used by the attackers, Digger was spawned from the scheduled task to break the process chain and remove context from Digger’s execution. Figure 4 shows the scheduled Digger execution in Cortex XDR.

![Network diagram shows a line connecting three circles. The left circle has the label "604" and "CGO." The middle circle is red with a warning icon, and text "Digger." The right circle has no text label.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/212c62d50d22f52e.png)

Figure 4. Cortex XDR prevents the Task Scheduler from executing Digger.

Compared to other crime operations, the attackers behind CL-CRI-1313 made special efforts to keep Digger hidden:

-   Digger’s infection chain relies on causality chain breaking by using one-shot scheduled tasks.
-   Digger’s PowerShell loader writes random bytes to the end of Digger for polymorphism.
-   Digger is environment-aware: It checks whether a user is currently gaming or using their computer and matches mining output and efficiency to remain hidden.
-   The lure sites invite visitors to check the SHA-256 hash of the legitimate software binary on VirusTotal, as Figure 5 shows.

![Screenshot of a file hash associated with VirusTotal.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1eaab595c75c8fb8.png)

Figure 5. Prompt instructing the user to verify the file hash on VirusTotal.

See Appendix A for a detailed technical analysis of Digger’s capabilities.

When measured against our four-layer model, CL-CRI-1313 activity exhibited suspicious indicators across every single layer:

-   **Context**: The attackers used a ScreenConnect client which was an unsanctioned RMM, installed without the organization’s involvement and first seen on each host at the moment of infection.
-   **Delivery**: The RMM client came from the browser, as an archive downloaded from a look-alike site, and was installed by a side-loaded DLL through a LOLBin.
-   **Hiding**: The RMM client was masquerading as a Microsoft Visual C++ runtime through its folder and service name, carried its configuration through Authenticode stuffing, and connected to an unknown relay that the organization did not operate.
-   **Impact**: The RMM client’s first actions were defense tampering and payload delivery, carried out by PowerShell running as a LOLBin child of the ScreenConnect client.

### CL-UNK-1332: Misuse of AnyDesk as a Fallback Channel Into a Government Network

In November 2026, we identified a targeted intrusion into a Southeast Asian government entity, as part of a cluster of activity that we track as CL-UNK-1332. While unattributed to a specific threat actor group, the activity suggests espionage: The attackers maintained access to a server hosting sensitive data for nearly four months, focusing on lateral movement, data collection and covering their tracks. Because we detected the intrusion in its early stages, we do not have further insights regarding the likely motive of the attackers.

While the attackers behind CL-CRI-1313 automated RMM deployment across hundreds of victims, the attackers behind CL-UNK-1332 installed AnyDesk on a single, carefully chosen server.

The targeted government entity operates a document upload portal on an internet-facing IIS server whose upload feature did not validate file types. It accepted server-side script files and ran them with SYSTEM privileges. This allowed the attackers to drop web shells on the server, including Godzilla web shells, command shells and password-protected file managers. Through these web shells, they ran host and network discovery, checked internet access and [ping-swept](https://capec.mitre.org/data/definitions/285.html) the local subnet.

Within the same session, the attackers downloaded the genuine AnyDesk installer from the vendor’s website along with curl.exe. They installed it silently as a service and set an unattended-access password from the command line as shown below in Figure 6.

![Code snippet showing commands for installing AnyDesk and setting a password for unattended access on a Windows system.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1a8589f4efd18d06.png)

Figure 6. Command line used for installation of rogue AnyDesk client.

The attackers then initiated an interactive AnyDesk session from 58.187.49\[.\]229, an IP address assigned to a Vietnamese internet service provider. During the same session, the attackers attempted to download more RMM clients for persistence. Figure 7 shows the IIS worker process spawning AnyDesk and curl.exe.

![Flowchart depicting a network process tree. The main process has a circular icon showing "247" and a highlighted triangle with "CGO." Branching from it are two .exe processes with various sub-processes. The AnyDesk application is marked with a warning triangle.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fccee4ef4f59c8d6.png)

Figure 7. AnyDesk spawned from the IIS worker process.

Next, the attackers ran AnyDesk’s uninstall command (--remove) and deleted their web shells. The AnyDesk service, however, kept running and stayed connected to AnyDesk relays for persistence. This channel complemented the attackers’ web shells rather than replacing them.

After achieving persistence, the attackers shifted their focus to credential and data collection and lateral movement:

-   Read the application’s document store and configuration files
-   Recovered credentials for privileged database and administrator accounts
-   Queried the domain and port-scanned the application's internal SQL server
-   Queried the internal SQL server with SQLCMD using the recovered database credentials
-   Enumerated installed security products and endpoint detection and response (EDR) services

Comparing the actions in this campaign to the four-layer model, the AnyDesk installation stands out on every one:

-   **Context**: AnyDesk was never seen on the server before the intrusion, and an internet-facing web server is an unlikely place for an interactive remote support tool.
-   **Delivery**: A script host, the IIS worker process w3wp.exe, downloaded the RMM client with a LOLBin (curl.exe), and installed and configured it from the command line (--install --silent, --set-password). Furthermore, the attackers used several more RMM tools staged side by side.
-   **Hiding**: The operator ran AnyDesk’s uninstall command and wiped their web shells, and the service kept running with a known unattended-access password. This established redundant persistence that was independent of the web upload vector.
-   **Impact**: The installation occurred during a session of reconnaissance, collection of credentials from configuration files, database querying with SQLCMD, and lateral movement attempts against the internal SQL server. This activity ran through the web shells rather than the AnyDesk session, which is why we assess impact around the RMM — on the same host and in the same time window — and not only under its process tree.

## Hunting for Abuse with RMMs

Hunting for abuse with RMMs is different from hunting malware. RMM tools are legitimate, so the evidence pointing to misuse can only be found in the activities that occur in relation to a given tool. In both intrusions, no single artifact was enough on its own to indicate malicious activity. What exposed the misuse was a number of weak signals across four categories in our weighted hunting model:

-   Context
-   Delivery
-   Hiding
-   Impact

Figure 8 shows the four layers of the RMM-abuse detection framework with examples of suspicious artifacts for each layer.

![Context, Delivery, Hiding, and Impact flowchart. Context includes rare tools and unusual hours. Delivery covers methods like RMM, GPO, and CMD line. Hiding strategies list masquerading and stuffing. Impact involves data delivery, tampering, and recon.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/678dba9a6fcba56b.png)

Figure 8. The four-layer RMM hunting model: context, delivery, hiding and impact.

Rather than treating every anomaly equally, the model assigns higher weights to behaviors that strongly indicate malicious intent and lower weights to routine administrative activity. Activity is only considered a threat when cumulative risk crosses a certain threshold.

### Context: Does This RMM Belong Here?

The first layer checks whether the RMM tool is expected in the environment at all. The most important question is whether this is the organization’s approved RMM product. Most organizations standardize on one or two remote management tools, so an unsanctioned RMM deserves attention, regardless of how it behaves. Maintaining an inventory of approved tools, and enforcing it through application control where possible, makes this layer far more effective.

The context layer also checks how common the tool is, both within the organization and more broadly. A rarely used or obscure RMM product appearing on a single endpoint is more suspicious than a widely used one. However, popularity does not necessarily indicate that a tool is safe. Attackers favor popular products such as AnyDesk and ScreenConnect precisely because they blend in with expected network activity. A common tool lowers the weight of the context layer, but it is still necessary to examine the other layers. Figure 9 shows the context issue: In the 500 biggest networks that we view in our telemetry, we see multiple products per network, with the median being nine unique products.

![Bar chart illustrating the distribution of RMM products per enterprise with four categories: 1–5 (26%), 6–10 (36%), 11–20 (30%), and 21+ (8%). A dashed line at 6-10 indicates the median is 9 networks.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4f6e724cd5bf935c.png)

Figure 9. Number of unique RMM products per enterprise network.

Two more key signals are checked in the context layer: first-time activation and unusual hours. An RMM client running on an endpoint for the first time warrants scrutiny; defenders should establish baseline RMM activity per host as well as per organization. RMM sessions outside the organization’s support hours or outside the host’s normal activity window also add weight — particularly on servers.

### Delivery: How Did the RMM Reach the Endpoint?

Legitimate RMM deployments usually arrive through one of the following channels:

-   Products already in the organization
-   Pushed by GPO or software distribution systems
-   MSP onboarding scripts
-   An administrator installing the tool interactively

These types of deployment have a minor impact on the attribution weight. Malicious deployments tend to arrive through processes that have no reason to install software. Artifacts that add weight include:

-   LOLBins: installers fetched or run by built-in Windows utilities such as curl.exe, bitsadmin.exe or certutil.exe, or silently invoked via msiexec.exe with /qn or /quiet outside known deployment tooling.
-   Email or Microsoft Office: RMM installers launched from an email attachment or by an Office application.
-   Command line: RMM binaries run with install and configuration switches, such as AnyDesk’s --install, --silent and --set-password.
-   Rogue script host: installers launched by a process that should never install software, such as the w3wp.exe IIS worker process.
-   PowerShell script: installers downloaded and launched by PowerShell, for example with Invoke-WebRequest and Start-Process.
-   Chained RMMs: an RMM installed from within another RMM’s session, or several remote access tools staged in the same session as backup channels.
-   Browser: installers extracted from archives in user download folders, particularly when bundled with an unrelated application, downloaded from domains that impersonate legitimate software projects, or run through a signed executable that side-loads an unsigned DLL of the same name.

Our telemetry shows that a clear majority of RMM clients are delivered from the browser, as Figure 10 shows.

![Bar chart showing the share of RMM launches. The "Browser" category has 99.8% share with 23,803 agents. "Office/Email" has 0.2% with 49 agents. "Web Server" has 0.0% with 4 agents.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/af8aeed684370788.png)

Figure 10. Download sources of RMM clients.

### Hiding: Is the RMM Being Concealed?

An RMM tool that an organization deploys has little reason to hide. Attackers, on the other hand, often take proactive steps to make their installation harder to notice or remove. Checks on this layer include:

-   Where the tool is installed
-   How the tool’s files and services are named
-   Whether the tool’s signature matches what the vendor ships
-   Where the tool connects

Artifacts that add weight include:

-   Authenticode stuffing: a vendor-signed RMM binary whose signature block carries extra configuration data, or whose certificate is revoked or differs from the vendor’s official build of the same version.
-   Masquerading: RMM folders and service names that imitate system components, such as an RMM client service named like a Visual C++ version number.
-   Unknown relay: For self-hosted products such as ScreenConnect, the relay address appears in the client’s command line and can be compared with the organization’s own instance. For vendor-hosted products such as AnyDesk, review IP addresses instead.
-   Hiding in folders: RMM binaries in unusual folders, such as Music or Videos.
-   Attempts to remove installation traces while the RMM service keeps running.

Our telemetry shows that the most common install paths for RMM clients are located in normal application folders, as Figure 11 shows.

![Bar chart showing the "Share of RMM Installations (agent-path pairs)." ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b8a3a0cba42d318c.png)

Figure 11. Most to least common installation paths for RMM clients.

### Impact: How is the RMM Being Used?

The final layer assesses what happens through or around the RMM: under its process tree, and on the same host within the same time window. After analyzing the context, delivery and hiding of an RMM tool, impact usually carries the most weight. While legitimate support sessions involve routine troubleshooting and software configuration, malicious sessions tend to follow a distinct pattern of defense tampering, reconnaissance and lateral movement. Artifacts that add weight include:

-   Payload delivery: files downloaded and run through the RMM session
-   Defense tampering: security tools disabled, exclusions added or logging reduced, often followed by extra persistence such as Run keys and scheduled tasks
-   Exfiltration: file transfers through the RMM itself
-   LOLBin children: cmd.exe, PowerShell and other tools spawned by the RMM client
-   Lateral movement: connections from the endpoint to internal systems it does not normally communicate with, such as WinRM, SMB or RDP logins
-   Database querying using command-line tools
-   Collection: access to credential stores, browser data or configuration files.
-   Reconnaissance: discovery such as queries for domain administrators, installed security products or network ranges

Activity in the impact layer, combined with previous anomalies, adds detection weight. A PowerShell script run through an RMM client is routine for many IT teams. The same script, run through a ScreenConnect client that was side-loaded from a download folder, hidden under a Visual C++ folder name and connected to an unfamiliar relay, is not routine. Our telemetry illustrates how potential misuse manifests in the impact layer: Figure 12 highlights the top MITRE ATT&CK techniques associated with alert-generating RMM clients over a period of four weeks.

![Bar chart showing the share of alerts with RMM as the causality process over 4 weeks. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d02664bde39cb767.png)

Figure 12. Activity by MITRE ID observed under RMM parent processes.

## Conclusion

Abuse with RMMs succeeds because it exploits trust rather than a technical weakness; the software is legitimate, the vendors are reputable and the activity closely resembles routine IT operations. An attacker who installs an RMM client gains reliable, interactive and persistent access — without needing special malware to maintain that access — and the connection can outlive the cleanup of the intrusion that created it.

The two intrusion sets that we investigated show different vectors that abuse with RMMs enables:

-   A financially motivated operator used ScreenConnect to automate access to hundreds of endpoints and deploy a previously unknown RAT.
-   Suspected espionage attackers installed AnyDesk as a covert persistence mechanism on a single government server.

In both cases, the goals, skill levels and scale were entirely different, but both attacks relied on the same assumption: that a genuine, signed remote management tool would not raise suspicion.

Defending against abuse with RMMs involves checking whether a remote tool’s presence and behavior make sense, rather than just determining that a file is malicious. The four-layer model provides a practical hunting guide:

-   Context: Whether the tool belongs
-   Delivery: How the tool arrived
-   Hiding: Whether it is being concealed
-   Impact: What was done with the tool

Organizations should know exactly which RMM tools they use and restrict the rest. When potentially suspicious RMM use triggers alerts, defenders should weigh the evidence according to the four layers described. Together, these steps will help organizations to distinguish between abuse with RMMs and legitimate administrator actions.

### Palo Alto Networks Protection and Mitigation

Palo Alto Networks customers are better protected from the threats discussed above through the following products and services:

-   The [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire) machine-learning models and analysis techniques have been reviewed and updated in light of the indicators shared in this research.
-   [Advanced URL Filtering](https://docs.paloaltonetworks.com/advanced-url-filtering), [Advanced DNS Security](https://docs.paloaltonetworks.com/dns-security) and [Advanced IP Defense](https://www.paloaltonetworks.com/network-security/advanced-ip-defense) identify known domains and URLs associated with this activity as malicious.
-   [Prisma Browser](https://docs.paloaltonetworks.com/prisma-access-browser) is designed to prevent browser-based delivery chains like the one observed in CL-CRI-1313, blocking both access to look-alike sites through its Advanced URL Filtering integration and the malicious downloads themselves via its WildFire integration.
-   [Cortex Agentic Endpoint Security](https://www.koi.ai/product/endpoint) is designed to provide control over endpoint software and non-binary items such as RMM tools, while discovering AI artifacts and AI agent activity across the endpoint. It assesses risk, enforces prevention and runtime controls, and remediates violations. These controls block trojanized utility downloads and neutralize unauthorized payload execution and persistence.
-   [Cortex XDR](https://docs-cortex.paloaltonetworks.com/p/XDR) and [XSIAM](https://docs-cortex.paloaltonetworks.com/p/XSIAM) are designed to help protect endpoints against the delivery, persistence, and post-exploitation activity described in this article. They combine the Malware Prevention Engine, Credential Gathering Protection, and Cortex Analytics to prevent known and unknown malware. Because RMM tools are legitimate software, both platforms also include Behavioral Threat Protection rules and analytics detectors focused on abuse with RMMs. These continuously evaluate how RMM tools are delivered, installed, configured, and used, helping defenders distinguish malicious activity from legitimate IT administration to detect and prevent these threats.
-   [Idira Endpoint Privilege Manager (EPM)](https://docs.cyberark.com/epm/latest/en/content/intro/introduction.htm) is designed to help enable enterprises to reduce risk, satisfy compliance and streamline operations. It helps implement least privilege via policy-driven elevation and removal of standing admin rights, and blocks risky actions such as executing unvetted applications and access to memory of other processes, while providing audit-ready evidence and unified identity governance.
-   [Idira Privileged Access Management (PAM)](https://docs.cyberark.com/secrets-manager-saas/latest/en/content/conjurcloud/cl_conjurcloudoverview.htm?tocpath=Get%20started%7C_____1) can help unify privileged access across human, machine and agentic identities to secure cloud access across multi-cloud environments. Building on proven PAM, it delivers centralized secrets management alongside modern controls like just-in-time access and zero standing privileges. This enforces consistent least-privilege security across on-premises, cloud and SaaS targets.
-   [Idira Secrets Manager](https://docs.cyberark.com/secrets-manager-saas/latest/en/content/resources/_topnav/cc_home.htm) is designed to help secure and automate API keys and webhook tokens just-in-time to eliminate hard-coded credentials and prevent exfiltration.

[Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) are designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.

If you think you may have been compromised or have an urgent matter, get in touch with the [Unit 42 Incident Response team](https://start.paloaltonetworks.com/contact-unit42.html) or call:

-   North America: Toll Free: +1 (866) 486-4842 (866.4.UNIT42)
-   UK: +44.20.3743.3660
-   Europe and Middle East: +31.20.299.3130
-   Asia: +65.6983.8730
-   Japan: +81.50.1790.0200
-   Australia: +61.2.4062.7950
-   India: 000 800 050 45107
-   South Korea: +82.080.467.8774

Palo Alto Networks has shared these findings with our fellow Cyber Threat Alliance (CTA) members. CTA members use this intelligence to rapidly deploy protections to their customers and to systematically disrupt malicious cyber actors. Learn more about the [Cyber Threat Alliance](https://www.cyberthreatalliance.org/).

## Indicators of Compromise

### Malicious Files from CL-CRI-1313 Activity

SHA-256 hash: f0b332ed4ff4f4dde04cf7463b6aba23d8cd3198bd763a627c5c196c2d775760  
File size: 75,968 bytes  
File name: Wub_setup.exe, putty-setup.exe and other lure names  
File type: PE32+ executable (console) x86-64, for MS Windows  
File description: Legitimate, Microsoft-signed SqlSetupBootstrapper.exe, renamed to match the lure and misused to side-load the malicious SqlSetupBootstrapper.dll

SHA-256 hash: c59e673c2960bdaa3f48d9ed4c9111503bfd53906e0883cf026596fce75832c7  
File name: SqlSetupBootstrapper.dll  
File description: Malicious loader DLL from the Windows Update Blocker lure archive that decrypts and silently installs the ScreenConnect MSI package  
Run method: Side-loaded by the renamed SqlSetupBootstrapper.exe from the same folder

SHA-256 hash: a6719d57611e189cc0f74a08337923534b0bda0f5be8694ab8bfbc58430b2958  
File name: SqlSetupBootstrapper.dll  
File description: Malicious loader DLL, later variant delivered with the PuTTY lure  
Run method: Side-loaded by putty-setup.exe, a renamed SqlSetupBootstrapper.exe

SHA-256 hash: 187eeee9e518011de1b87cfb0ed03e12ea551e9011f0c8defdd0e4535e672da2  
File size: 961,600 bytes  
File location: redist\\2022\\vcomp140.dll inside the lure archive  
File type: PE32+ executable (GUI) x86-64, for MS Windows  
File description: Legitimate Windows Update Blocker 1.8, renamed and launched by the loader as a decoy

SHA-256 hash: c934cc868a7e985753ccaaef66d3e0714819be1d5549d600e113e09c93142cb9  
File size: 95,520 bytes  
File location: C:\\Program Files (x86)\\Microsoft Visual C++ 2017\\ScreenConnect.ClientService.exe  
File type: PE32 executable (GUI) Intel 80386, for MS Windows  
File description: ScreenConnect client service configured to connect to the operator’s relays, signed with a revoked certificate  
Run method: Installed as a Windows service by the silent MSI installation

SHA-256 hash: 1a287a7f08f184429e4b34834da50e8b8c6e21b680f417af520c9ffe19f71eac  
File size: 16,167 bytes  
File name: run.ps1  
File description: PowerShell script that disables Microsoft Defender, logging and Windows Update, then downloads and launches Digger  
Run method: Pushed to the host through the ScreenConnect session and run by PowerShell

SHA-256 hash: c5a23de2786d9984976938a9c73876c6642838b3f95ab62d866d4c6fe540d91c  
File location: C:\\ProgramData\\Microsoft\\Windows\\dk6nl.exe  
File description: Digger mining RAT, per-host copy with random bytes appended  
Run method: Launched by a one-time scheduled task named WU\_<8 hex characters>

SHA-256 hash: 4491af3af73e33d98da93c26c438ed8f28cc4635a8b41d5ede5e415a8be43c7f  
File location: C:\\ProgramData\\Microsoft\\Windows\\4kbrn.exe  
File description: Digger mining RAT, per-host copy with random bytes appended  
Run method: Launched by a one-time scheduled task named WU\_<8 hex characters>

SHA-256 hash: 8eecfde0514d6750e74c4866d9defd648d5c68d878f2b9ebe004ce78792eeaa3  
File size: 1,308,672 bytes  
File location: hxxps\[:\]//pub-a8a710bcd7404550a1c98e9e9ee6c0c1.r2\[.\]dev/update.bin  
File type: PE32 executable (GUI) Intel 80386 Mono/.NET assembly, for MS Windows  
File description: Digger mining RAT (original filename WindowsHostService.exe)

SHA-256 hash: 174c1065b52e870ae00bfcde4b30ccdd475da0800d54b1662e3b1dfa06b18230  
File size: 1,310,240 bytes  
File name: WindowsHostService.exe  
File type: PE32 executable (GUI) Intel 80386 Mono/.NET assembly, for MS Windows  
File description: Digger mining RAT

SHA-256 hash: 6d962885ba35313dc82a428cfe8f4a4bd704795b7c0864334a37c098f22f66f0  
File size: 1,311,840 bytes  
File location: C:\\ProgramData\\Microsoft\\Windows\\Caches\\C6133A08\\ClrBase1AE9.exe  
File type: PE32 executable (GUI) Intel 80386 Mono/.NET assembly, for MS Windows  
File description: Digger mining RAT (original filename WindowsHostService.exe)

SHA-256 hash: 26955ef5b97d2c3d5387dc692bf07a5e10117e85b96159b5ef102ab16f6e14d2  
File size: 905 bytes  
File location: C:\\ProgramData\\Microsoft\\Windows\\Caches\\C6133A08\\wsc.ps1  
File type: Unicode text, UTF-8 (with BOM) text, with CRLF line terminators  
File description: PowerShell script dropped by Digger that disables Microsoft Defender

### Malicious Files from CL-UNK-1332 Activity

SHA-256 hash: 415955f5243168e87dd6c8b370b68b1ad874e506867a7f613fb080b4325b00c4  
File size: 6,656 bytes  
File name: App_Web_b2xjuadr.dll  
File type: PE32 executable (DLL) (console) Intel 80386 Mono/.NET assembly, for MS Windows  
File description: ASP.NET-compiled DLL containing Godzilla.ashx and.asmx web shell loaders  
Run method: Compiled by IIS from uploaded web shell files and loaded by w3wp.exe

SHA-256 hash: 530a49321712c3d94ebec914c077f52815c81a5f2aaa127d2d0b5b213db3f927  
File description: ASP.NET-compiled DLL of a Godzilla.aspx web shell loader, uploaded in July 2026  
Run method: Compiled by IIS from the uploaded web shell page and loaded by w3wp.exe

### URLs from CL-CRI-1313 Activity

URL: hxxps\[:\]//pub-6a90252f6d70443d960d6ac029dbd446.r2\[.\]dev/Wub_setup.zip  
Description: URL hosting the trojanized Windows Update Blocker lure archive

URL: hxxps\[:\]//pub-a8a710bcd7404550a1c98e9e9ee6c0c1.r2\[.\]dev/update.bin  
Description: Primary URL hosting Digger, contacted by run.ps1

URL: hxxps\[:\]//enter.open-fast-ports\[.\]com/App_Extensions/d7103bd7-ca5d-4f74-8359-04cb04d6f829/Payload.ashx  
Description: Fallback URL hosting Digger on the ScreenConnect web server

URL: hxxps\[:\]//files.catbox\[.\]moe/b2wfms.bin  
Description: Fallback URL hosting Digger on a public file-sharing service

URL: hxxps\[:\]//3-shared-ai.theworkpc\[.\]com/RuntimeHost.exe  
Description: Fallback URL hosting Digger on the Digger C2 server

URL: hxxps\[:\]//3-shared-ai.theworkpc\[.\]com/api/boot/event  
Description: Digger C2 endpoint

### Domains from CL-CRI-1313 Activity

|     |     |
| --- | --- |
| **Purpose** | **Domain** |
| ScreenConnect relay | 442.open-fast-ports\[.\]com<br><br>442.fast-ports\[.\]com<br><br>442.bot-ports\[.\]com<br><br>support.open-port-online\[.\]xyz<br><br>open.open-port-online\[.\]xyz<br><br>support.open-port-vpn\[.\]top<br><br>open2.trusts-vpns\[.\]top<br><br>safe.trusts-vpns\[.\]top<br><br>update.tap-vpns\[.\]top |
| ScreenConnect web server | enter.fast-ports\[.\]com |
| ScreenConnect web server, fallback Digger download | enter.open-fast-ports\[.\]com |
| Download redirector for lure sites | dl.services-manager\[.\]org<br><br>dl.ddu\[.\]software |
| Lure site impersonating Windows Update Blocker | updateblocker\[.\]org<br><br>updateblocker\[.\]io |
| Digger C2 and payload host | 3-shared-ai.theworkpc\[.\]com |
| Lure site impersonating PuTTY | downloadputty\[.\]net<br><br>downloadputty\[.\]io<br><br>download-putty\[.\]org |
| Lure site impersonating Forticlient | forticlient\[.\]io |
| Lure site impersonating CrystalDiskInfo | crystal-diskinfo\[.\]net |
| Lure site impersonating OCCT | occt\[.\]dev |
| Lure site impersonating HiBit Uninstaller | hibit-uninstaller\[.\]com |
| Lure site impersonating WinMerge | winmerge\[.\]io |
| Lure site impersonating Ventoy | ventoy\[.\]io |
| Lure site impersonating CPU-Z | cpuz\[.\]online |

Table 1. Domains and their purpose, from CL-CRI-1313 activity.

### C2 Traffic from CL-CRI-1313 Activity

145.79.140\[.\]47:443 — Digger C2 traffic to 3-shared-ai.theworkpc\[.\]com over HTTPS and WebSocket

### Operator C2 Servers from CL-CRI-1313 Activity

51.146.240\[.\]110  
62.171.140\[.\]208  
192.142.52\[.\]64 — Operator server hosting crystal-diskinfo\[.\]net and the download redirectors that served its lure archive

### AnyDesk Traffic from CL-UNK-1332 Activity

58.187.49\[.\]229:7070 — Inbound AnyDesk session to the compromised server (also observed on ports 3764 and 14901)

### Digger Network Artifacts

User agent: MinerClient/1.0  
Request headers: X-Device-Ts, X-Device-Auth, X-Proxy-Auth, X-Cookie-Meta  
URI paths: /ws, /api/boot/event, /api/claude/upload, /api/discord/upload, /api/cookies/tool-info/

### Host Artifacts from CL-CRI-1313 Activity

<div class="joplin-table-wrapper"><table><tbody><tr><td><b>Purpose</b></td><td><b>Domain</b></td></tr><tr><td>Rogue ScreenConnect install path</td><td>C:\Program Files (x86)\Microsoft Visual C++ 20{15,17,19,22}\ScreenConnect.*</td></tr><tr><td>Service names that resemble version numbers</td><td><ul><li>HKLM\SYSTEM\CurrentControlSet\Services\14.16.27012.6</li><li>14.38.33135.0</li></ul></td></tr><tr><td>ScreenConnect arguments</td><td>?e=Access&amp;y=Guest&amp;h=&lt;relay&gt;&amp;p=8041&amp;s=&lt;guid&gt;&amp;k=&lt;key&gt;&amp;c=&lt;lure name&gt;</td></tr><tr><td>Digger per-host copy</td><td><ul><li>[a-z0-9]{5}.exe in the first writable folder among %ProgramData%\Microsoft\Windows\, %APPDATA%\Microsoft\Windows\, %TEMP%</li></ul><p>and</p><ul><li>%PUBLIC%\Documents, with the Hidden and System attributes set</li></ul></td></tr><tr><td>Digger install folder</td><td><ul><li>\Microsoft\Windows\Caches\C6133A08\ under %ProgramData%, %AppData%</li></ul><p>or</p><ul><li>%LocalAppData%</li></ul></td></tr><tr><td>Digger helper tools</td><td><ul><li>%ProgramData%\A26D12EF\ccv.exe</li><li>%ProgramData%\A26D12EF\mzcv.exe</li></ul></td></tr><tr><td>Scheduled tasks</td><td><ul><li>WU_&lt;8 hex characters&gt; (one-time Digger launch, deleted afterward)</li><li>MS_DefOff (disables Defender every five days)</li></ul></td></tr><tr><td>Run key</td><td><ul><li>HKLM</li></ul><p>or</p><ul><li>HKCU\Software\Microsoft\Windows\CurrentVersion\Run\WindowsCacheManager, which runs encoded PowerShell</li></ul></td></tr><tr><td>Digger mutex (earlier builds)</td><td>Global\{D6289A73-D628-D95B-A845-7E6D4328X4}</td></tr></tbody></table></div>

Table 2. Host artifacts from CL-CRI-1313 activity.

### Host Artifacts from CL-UNK-1332 Activity

-   Web shells stored in the application’s document upload folder, named according to the application’s upload naming pattern
-   WMI web shell output: C:\\Windows\\SystemTemp\\zq\*.out
-   Single-use web shell output: C:\\Windows\\Temp\\t-i\*.txt
-   AnyDesk installed on C:\\Program Files (x86)\\AnyDesk\\ by w3wp.exe

## Additional Resources

![Learn icon](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/4ebde671ada7d2d6.svg)

-   [What is RMM? Remote Monitoring and Management Explained](https://aws.amazon.com/what-is/remote-monitoring-and-management/) – AWS
-   [What are Living Off The Land (LOTL) Attacks](https://www.bitdefender.com/en-us/business/infozone/what-are-lotl-attacks) – BitDefender
-   [Dystrybucja strojanizowanego oprogramowania RMM z wykorzystaniem modeli AI](https://cert.orange.pl/aktualnosci/dystrybucja-strojanizowanego-oprogramowania-rmm-z-wykorzystaniem-modeli-ai/) – CERT Orange Polska
-   [Authenticode Stuffing Tricks](https://vcsjones.dev/authenticode-stuffing-tricks/) – vcsjones

## Appendix A: Technical Analysis of Digger

Digger is the second-stage payload of CL-CRI-1313. We analyzed several samples, including a manually deobfuscated copy of the most recent build we recovered (version 1.2.871). Digger combines credential theft, remote access and miner management, so we treat it as a stealer with RAT capabilities.

Digger is a C# binary protected with ConfuserEx 1.6.0. It presents itself as a Microsoft component:

-   **Original filename**: WindowsHostService.exe
-   **PDB path**: WindowsHostService.pdb
-   **Assembly GUID**: a182c4d9-274a-43b9-9c8e-d1a9355c58e0
-   **File description**: Windows Host Service HXPROF=share3
-   **Company name**: Microsoft Corporation
-   **PE timestamp**: 2070-05-09 (forged)

At startup, Digger detaches from its console and acquires a named mutex to ensure that only one copy runs. Digger creates the mutex Global\\{D6289A73-D628-D95B-A845-7E6D4328X4}. It copies itself into a folder named C6133A08 under \\Microsoft\\Windows\\Caches\\ in one of the following locations:

-   %ProgramData%
-   %AppData%
-   %LocalAppData%

Digger then sets the Hidden and System attributes, and persists through a shortcut in the Startup folder. Some samples instead create a scheduled task named Windows Security Policy. Digger can also update itself through an --apply-update routine.

Digger builds a hardware identifier from four WMI queries:

-   System UUID
-   Baseboard serial number
-   Processor ID
-   Disk serial number

It also checks whether it is running with administrator rights.

For credential theft, Digger focuses on developer and AI tool accounts:

-   **Browsers**: cookies from 16 Chromium-based browsers and three Firefox-based browsers (Firefox, Waterfox and LibreWolf). Earlier builds read the browser databases through the operating system’s winsqlite3.dll. Version 1.2.871 downloads two helper tools, ccv.exe and mzcv.exe, into %ProgramData%\\A26D12EF\\ and runs them with the command-line syntax of NirSoft’s ChromeCookiesView and MZCookiesView.
-   **Cursor IDE**: authentication and account values stored under cursorAuth/ keys in Cursor’s state.vscdb database.
-   **Claude Code**: a.credentials.json file from a subfolder of the user profile. Status strings in the code and a dedicated /api/claude/upload endpoint indicate that Digger targets the OAuth tokens stored by the Claude Code CLI.
-   **Discord**: tokens from the Local Storage databases of Discord, Discord PTB and Discord Canary.

In addition to credential theft, Digger provides the following capabilities:

-   **Miner management**: Digger downloads miner packages from a URL in its configuration, verifies their SHA-256 hashes and runs one of several commodity mining engines. These engines include lolMiner, SRBMiner-MULTI, gminer, bzminer and miniZ. Configuration options restrict mining to periods when the user is idle or not gaming. They also allow traffic to be tunneled through operator infrastructure when a mining pool is unreachable. Digger tracks miner state in files such as last_miner_error.txt, lastgood_miner.txt and launched_plugin.txt.
-   **Code-signing certificate spoofing**: Digger generates self-signed code-signing certificates that impersonate major technology companies, adds them to the Windows Trusted Root Certification Authorities Certificate store and uses them to sign binaries.
-   **Access control changes**: When it launches its miner, Digger adds a deny-all entry for Everyone to the security descriptor of the new process, which makes the process harder to inspect or kill.
-   **Keep alive and fall back**: Digger receives commands over a WebSocket connection to the /ws path of its C2 server, with a 30-second keep-alive, and falls back to HTTP POST requests to /api/boot/event.
-   **Authentication**: Requests are authenticated with HMAC-SHA256 values in custom headers (X-Device-Ts, X-Device-Auth and X-Proxy-Auth) and use the user agent MinerClient/1.0.
-   **C2 storage**: The C2 address is stored encrypted with AES-CBC and verified with HMAC-SHA256, and a fallback address can be stored in a file named su.dat. In a related sample, the C2 address is hxxps\[:\]//3-shared-ai.theworkpc\[.\]com/api/boot/event, hosted at 145.79.140\[.\]47 on port 443.

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: 2026 Wrapped: Unit 42 Insights Edition](https://unit42.paloaltonetworks.com/2026-insights-wrapped/ "2026 Wrapped: Unit 42 Insights Edition")

Array ( )
