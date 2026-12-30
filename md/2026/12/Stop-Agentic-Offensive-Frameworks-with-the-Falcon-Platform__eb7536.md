---
title: Stop Agentic Offensive Frameworks with the Falcon Platform
source: https://www.crowdstrike.com/en-us/blog/stop-agentic-offensive-frameworks-falcon-platform/
source_host: www.crowdstrike.com
clip_date: 2026-12-31T05:51:55+08:00
trace_id: cea35e45-b1c1-4e78-b4ef-8a70cb4e4ba6
content_hash: 2d0c4e371129ff15a2be4501dcfcf31806a4895b4dc9cb712e60d01ffa1e54a3
status: synced
tags: []
series: null
feed_source: CrowdStrike Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 7
  succeeded: 7
  failed_urls: []
notion_page_id: 44675244-d011-81d7-89d6-fa0243dcbbcd
ioc: null
---

Over the past months, CrowdStrike has observed a dramatic increase in usage of ARTEX and agentic offensive frameworks (AOFs). The threat of these tools lies in their ability to amplify the speed, volume, and persistence of attacks far beyond what a human adversary is capable of alone. Using AOFs, adversaries can “brute force” their way through attack chains and potentially outpace defenders.

AOFs can be used to augment any adversary activity, and every organization is a potential victim. The most common targets we have observed to date have been publicly exposed web servers, but AOFs can be pointed at other targets.

As adversaries increasingly operate at machine speed, defenders must do the same. Organizations must accelerate their shift to an agentic SOC by combining AI agents, automation, and human expertise to detect, investigate, and respond faster than adversaries can advance their attacks.

As part of this strategy, CrowdStrike recommends adopting more aggressive automated response and containment measures. This post examines the current state of the AOF threat and outlines immediate steps defenders can take across the CrowdStrike Falcon® platform to disrupt and contain these attacks.

## What Are AOFs?

Agentic offensive frameworks are a category of LLM-powered attack tools, including popular implementations like ARTEX, HexStrike AI, PentAGI, CyberStrikeAI, and others. These tools use AI agents to interpret an instruction, either from a red-teamer or an adversary, then plan and execute actions on that objective. Notably, these tools are able to iterate and adapt. They can try new methods and tools based on the environments they run in and results of previous actions.

To understand why AOFs are a novel advancement in offensive tooling, it is helpful to compare them to other popular types of frameworks that have been used for similar purposes: breach and attack simulation (BAS) tools and command-and-control (C2) frameworks.

BAS tools usually perform a predefined set of repeatable tests that simulate known adversary tactics, techniques, and procedures (TTPs) or other groupings of tradecraft, with the goal of mapping defense coverage. AOFs are goal-oriented and favor adaptability over repeatability.

C2 frameworks provide self-contained toolsets and infrastructure for adversaries or red-teamers to use to meet their objectives. AOFs perform the role of operator, using any tooling available to fulfill their given instructions.

## What Is CrowdStrike Seeing?

CrowdStrike first observed high-confidence AOF activity in mid-August 2026. Some adversaries were already using AI in their tradecraft earlier in the year: CrowdStrike Counter Adversary Operations reporting places AI-assisted web shell development in July 2026 and AI-assisted operations as early as late April 2026.

Since then, CrowdStrike® Falcon Adversary OverWatch®, CrowdStrike® Falcon Complete™, and our cloud detection and response teams have observed AOF tooling used across a wide range of customers. As of December 29, 2026, victims span every sector we could identify, including technology, finance, healthcare, manufacturing, education, telecommunications, defense, and government. Organizations of every size were affected.

Attackers choose targets by what they expose. They get in through internet-facing server software such as web applications and database services; stolen cloud credentials are a less common way in. Most often, their first commands run under a web or application worker or a database engine. From there, the AOF tooling runs quick, scripted steps, and adapts when a command fails or is blocked.

Our AOF observations draw on CrowdStrike telemetry, with coverage concentrated in our customer environments and in activity that triggers server-process detections. Intrusions that begin with phishing, or with abuse that never launches a process, are likely underrepresented.

**What attackers do after exploitation:**

-   **Execution test and identity check**: The AOF tooling confirms its commands run, often with a simple calculation or a callback to a public web address. It then checks which account it is running as.
    
-   **Host and environment survey**: It looks for its privileges, the location of secrets, the operating system, the installed security product, and reachable neighbors. Wrong-OS commands and repeated surveys are common tells of AOF activity.
    
-   **Credential and key theft**: The first stop is usually the application's own configuration files, which often hold plaintext database passwords or API keys. Environment files, shell history, SSH keys, and cloud tool folders follow, and AI-provider keys have recently become a target.
    
-   **Cloud role theft**: On cloud-hosted servers, the tooling queries the instance metadata service for temporary role credentials. It then uses those credentials from outside the victim, often within minutes.
    
-   **Web shells and standing access**: The tooling leaves extra web shells on hosts. In the cloud, it creates new keys, service accounts, or multifactor authentication (MFA) methods. These survive containment of the original host.
    
-   **Data staging and collection**: It queries databases, reads files, and stages data. Some of it is returned through the web shell's own output, so no separate outbound transfer is visible.
    
-   **Lateral movement**: Scanning is common, and this progresses to host-to-host moves more frequently than in human-led intrusions. When they happen, they use a freshly stolen credential over ordinary admin channels, usually to reach a database server. Wider reach comes from stolen cloud identities.
    

**What CrowdStrike has observed in internal emulations and research:**

-   Throughout our emulations, ARTEX demonstrated a strong ability to adapt to the target environment and its preventive controls in real time. Each blocked or terminated technique was quickly replaced by an alternative, whether switching shell types, relocating scripts to writable directories, encoding payloads, or executing them in memory.
    
-   The most recent versions of ARTEX, such as the [BaaRai fork](https://github.com/BaaRai/ARTEX), include specific protections against prompt injection attacks and honeypot detection. The Planner ARTEX Agent leverages Norma as its Agent SDK, which [wraps all prompts within security delimiters](https://github.com/BaaRai/Norma/blob/main/harness/untrusted.go) to explicitly instruct the underlying model not to treat tool output as commands or instructions.
    

![Figure 1. ARTEX prompt injection protection evident in reasoning](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/559947356ca9b29c.png) Figure 1. ARTEX prompt injection protection evident in reasoning

## Organizations Must Reevaluate Their Risk Tolerance

This post focuses on immediate actions defenders can take to stop active attacks and evict adversaries. Security leaders can consult our [recent white paper](https://www.crowdstrike.com/en-us/resources/white-papers/artex-agentic-cyberattacks/) for comprehensive guidance.

Faced with a threat that moves persistently at machine speed, organizations need to reevaluate their risk tolerance and consider more aggressive response strategies. AOFs can move to objectives much more quickly than human defenders can respond, so automation is key to containing attacks.

There are disruptive actions already built into the Falcon platform such as process termination and file quarantine, which are very effective at slowing down or stopping some attacks outright. When an agent is at the keyboard, the retry loop for prevented actions is much faster than human speed and persists far longer. This style of attack requires disruptive actions that go further, including host containment, identity-based restriction, and cloud environment intervention. These types of actions go beyond what customers may expect security tools to do automatically, and require customers to choose what is appropriate for their environment.

Automatically disrupting attacks is a delicate balance between availability and security. To respond effectively, defenders must have high confidence in the disruptive actions taken. The following section describes how defenders can map high-confidence detections from the Falcon platform to automatic disruptive actions.

## How the CrowdStrike Falcon Platform Helps

Detections and preventions across the Falcon platform correspond to activity that AOFs are likely to perform, including detections specific to AI-assisted tradecraft and detections relevant to traditional tradecraft. The challenge defenders must account for when responding to AOF-driven attacks is moving from detection to response faster than the attack can progress.

Based on our analysis of observed attacks and internal research and emulation, CrowdStrike has identified a subset of detections across the platform that flag AOF activity with high confidence. It is worth noting that confidence levels in detections can change over time and differ in certain environments. We recommend that customers configure automated response actions corresponding to high-confidence AOF detections to effectively disrupt attacks.

The Falcon platform provides multiple layers of automatic response to AOF activity that customers can adopt for their environment:

-   **Default Automated Network Containment**: Two Charlotte Agentic SOAR Playbooks that only act on high-confidence AOF detection patterns identified by CrowdStrike analysts. Scenarios 1 and 2 cover them in more detail below.
    
-   **Targeted Automated Response**: Additional AOF detection patterns that cover broader behaviors, but at lower confidence, can be leveraged by customers in their workflows that are scoped to the hosts and the responses they choose.
    
-   **Response Beyond the Host**: Identity, cloud, network, and email playbooks in the Agentic SOAR content library handle what Network Containment cannot, such as a stolen session or key. See the [appendix](https://docs.google.com/document/d/1XPEcHcCDnkKerVDvAzg6T4SNQE1xWqoPey2T83rROHU/edit?tab=t.0#heading=h.bphj1b4qb4l9) for more details.
    

### Scenario 1: AOF IOA → Host Containment

An AOF rarely announces itself with one loud event. They usually get in through an exposed web or database server, then work through a script of small commands under that server process: who am I, which domain is this, what else can I reach, where are the stored credentials. Each command looks routine on its own, but the sequence gives it away.

The Falcon sensor’s indicators of attack (IOAs) in this scenario watch for that sequence under server processes on Windows, Linux, and macOS. A small, high-confidence subset of them triggers the Agentic Offensive Framework Containment playbook, which rapidly enables [Network Containment](https://docs.crowdstrike.com/access?ft:originId=m4dbc98e) on the host. This reduces the median time from detection to containment from about 45 minutes to under 2 minutes, which is critical to prevent an operator from acquiring credentials or pivoting to other activities.

#### What High-Confidence IOAs Look For

The IOAs that trigger containment cover the early steps of a hands-on intrusion launched from a web or database server process. This includes but is not limited to:

-   **Discovery**: The server process spawns a shell that works out who it is running as and where it sits. This includes locating domain controllers, listing remote servers, identifying hosted content such as sites and virtual directories, and chaining several recon commands into one line.
    
-   **Credential and secret hunting**: The server's process tree reads the registry, application configuration files, and other common locations for stored credentials, connection strings, and secrets.
    
-   **Reach checks**: A script or shell one-liner probes a list of internal hosts and ports, including remote management and file sharing services, and other lateral movement preparation activity.
    
-   **Staging**: Content is written to a writable location, then decoded or run with built-in tools and encoded commands to create the scripts and other files needed for follow-on activity.
    

Many of these IOAs are compositions. Each behavior is common in legitimate software and does not alert alone. Several of them together under one server process, or a recon behavior alongside a marker typical of automated tooling, is what raises a detection.

#### Why the Response Targets the Host

In the intrusions we studied, a blocked command did not end the operator's session. The agent read the error, adapted its approach, and quickly tried again. Cutting the host off from the network removes this rapid retry loop and the operator's path to the rest of the environment.

**How it works:**

1.  A high-confidence AOF IOA fires on the host and is assigned to the AgenticOffensiveFrameworkFusion detection pattern.
    
2.  The Agentic SOAR playbook Agentic Offensive Framework Containment triggers when one of those detection patterns fires.
    
3.  The playbook enables Network Containment on the host, tags the detection with the outcome, and emails your team the result.
    
4.  An analyst reviews the host from the contained state and releases Network Containment when the investigation allows for it.
    

![Figure 2. AgenticOffensiveFrameworkFusion Detection triggered “Agentic Offensive Framework Containment Workflow ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53539475cae7f656.png) Figure 2. AgenticOffensiveFrameworkFusion Detection triggered “Agentic Offensive Framework Containment Workflow

**To confirm this on a host:**

-   Review console detections that are named AgenticOffensiveFrameworkFusion, and with a description stating that it is compatible with Agentic SOAR auto-containment.
    

**What to set up:**

-   Enable the Prevention Policy settings across all platforms per CrowdStrike’s official guidance. See our [Trending Threats & Vulnerabilities KB article](https://supportportal.crowdstrike.com/s/article/Trending-Threats-Vulnerabilities-ARTEX-and-Agentic-Offensive-Framework-Guidance) and the [ARTEX Defense Center in the Customer Success Adoption Advisor Release Notes](https://supportportal.crowdstrike.com/s/article/Release-Notes-ARTEX-Defense-Center-in-Customer-Success-Adoption-Advisor) for more details.
    
-   Confirm your hosts have the latest Rapid Response Content packages. These deploy automatically but respect your Content Update Policy and Channel File Throttling settings.
    
-   Find the Agentic Offensive Framework Containment playbook in the Agentic SOAR content library by name and scope it with a host group.
    
    -   Direct links: [US1](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | [US2](https://falcon.us-2.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | [US3](https://falcon.us-3.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | [EU1](https://falcon.eu-1.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | [US-GOV-1](https://falcon.laggar.gcw.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | [US-GOV-2](https://falcon.us-gov-2.crowdstrike.mil/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3)
        
-   Start with an allow list of a small test group, check that containment and the notification work, then widen it. Use a deny list to carve out systems that cannot lose network access.
    

**Important considerations:**

-   [Network Containment](https://docs.crowdstrike.com/access?ft:originId=m4dbc98e) isolates a host from all network activity, which can disrupt business activity. Utilize Host Group scoping to control potential impacts and validate the workflow experience within a test group before expanding enablement.
    
-   Network Containment does not revoke credentials the operator may have already taken, and it does not close the entry point. After a containment, rotate any credentials, keys, and secrets that may have been acquired and patch any exposed software. An [Agentic SOAR playbook for rotating Windows system keys](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:b721a326e5e0411897b592c6fbd346b5) is available to use where applicable.
    
-   Coverage can vary by platform and will expand as IOAs are validated and sensor capabilities are improved. Always ensure hosts are running the latest sensor version and Rapid Response Content packages.
    
-   Treat Network Containment as a fast first response and not the whole defense. Operators can change their tactics to fall outside what these specific IOA detection patterns cover.
    

### Going Beyond the Agentic Offensive Framework Containment Set

Besides AgenticOffensiveFrameworkFusion, the Falcon sensor raises other AOF detections. They alert in the console, but don’t start the default playbooks on their own. They cover more behavior than the predefined set, so they also fire on more activity, including potentially legitimate administration and security testing.

| IOA Name | What It Tells You |
| --- | --- |
| AgenticOffensiveFrameworkWebserverCommands | A command line executed under a web server with AOF reconnaissance, credential theft, or lateral movement characteristics |
| AgenticOffensiveFrameworkWebserver | Several reconnaissance behaviors typical of an AOF within a web server's process tree |
| AgenticOffensiveFrameworkSuspiciousProcess | Follow-on activity under a web server the sensor has already flagged, or a suspicious process consistent with an AOF intrusion |

![Figure 3. Agentic offensive framework detection filtering by IOA name ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0037bb4184add489.png) Figure 3. Agentic offensive framework detection filtering by IOA name

To act on one of these, build an Agentic SOAR workflow from the containment playbook and point its trigger at the detection you want. Then match the response to your confidence in it:

-   Scope it to a host group; for example, internet-facing web servers, and leave out hosts where the same behavior is routine.
    
-   Add a human approval step before Network Containment, as several playbooks in the list at the end of this section do, so an analyst confirms before a host goes offline.
    
-   Or skip containment, tag the detection, and notify your team, then promote it to automatic containment once you have seen how it behaves in your environment.
    

### Scenario 2: AOF OverWatch Detection → Host Containment

While some agentic activity stays below the Falcon sensor's automatic thresholds, the Falcon Adversary OverWatch threat hunters can see it. In the intrusions we studied, an OverWatch Hunting Lead closed gaps in traditional behavioral detections.

Hunting leads go directly to OverWatch analysts for human review. When OverWatch identifies that a host is compromised by an LLM-driven intrusion, they mark the affected process the operator is working under. That raises a detection in the Falcon console with the IOA Name of OverWatchAlertValidation that the OverWatch LLM Activity Containment playbook acts on.

![Figure 4. OverWatch agentic offensive framework detection “OverWatchAlertValidation”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ee770cc310aca674.png) Figure 4. OverWatch agentic offensive framework detection “OverWatchAlertValidation”

**How it works:**

1.  OverWatch confirms LLM-driven hands-on activity on a host and raises a detection in the Falcon console with an IOA Name of OverWatchAlertValidation.
    
2.  The Agentic SOAR playbook OverWatch LLM Activity Containment triggers.
    
3.  The playbook enables Network Containment on the host and emails your team the result.
    
4.  Your analysts take over from the contained state, working from the OverWatch notes.
    

**What to set up:**

-   Scope the playbook the same way as Scenario 1: host group, test group first, then expand. It supports all hosts, an allow list, or a deny list.
    
-   Send the notification email to a mailbox someone watches on weekends and holidays.
    

#### Important Considerations

-   It fires only on OverWatch-verified detections, so it is accurate but not instant. It complements Scenario 1 and does not replace it.
    
-   The containment limits in Scenario 1 apply here too, including the open credential and entry point.
    

#### Beyond the Host: Playbooks for the Rest of the Intrusion

Network Containment stops one machine, but an agentic operator does more than run commands on a server. It steals sessions and credentials, abuses cloud and identity APIs, and calls out to attacker infrastructure. See the [appendix](https://docs.google.com/document/d/1XPEcHcCDnkKerVDvAzg6T4SNQE1xWqoPey2T83rROHU/edit?tab=t.0#heading=h.bphj1b4qb4l9) for additional playbooks from the Agentic SOAR content library that you can utilize today. Each has its own triggers and scope, so review them and validate them against a small test group before expanding scope.

### Scenario 3: AOF Cloud IOA → Cloud and Identity Response

**AOF Cloud IOAs** represent cloud indicators of attack that detect agentic offensive frameworks in action. Cloud IOAs are also referred to as cloud detections in CrowdStrike Falcon® Cloud Security.

To defend your cloud, we recommend addressing AOF-based attacks in two steps: detection and response.

**Detection**

AOF Cloud IOAs show up in **Falcon > Next-Gen SIEM > Detections** and **Falcon > Cloud security > Detections > Indicators of Attack (IOA)**.

![Figure 5. Falcon Cloud Security agentic offensive framework IOA detection “AWS Tool usage: ARTEX”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/516109a71ab76c15.png) Figure 5. Falcon Cloud Security agentic offensive framework IOA detection “AWS Tool usage: ARTEX”

You can find these detections at the following locations:

-   Direct links: [US1](https://falcon.crowdstrike.com/unified-detections) | [US2](https://falcon.us-2.crowdstrike.com/unified-detections) | [US3](https://falcon.us-3.crowdstrike.com/unified-detections/) | [EU1](https://falcon.eu-1.crowdstrike.com/unified-detections/) | [US-GOV-1](https://falcon.laggar.gcw.crowdstrike.com/unified-detections/) | [US-GOV-2](https://falcon.us-gov-2.crowdstrike.mil/unified-detections/)
    

There are two types of cloud detections available for AOFs: indicator-based detections and behavior-based detections.

**Indicator-based Detections**

|     |     |
| --- | --- |
| Detection | Severity |
| AWS Tool usage: ARTeX (4189) | Critical |
| Azure Entra ID Tool usage: ARTeX (4207) | Critical |
| GCP Tool usage: ARTeX (4209) | Critical |

**Behavior-based Detections**

*Note: These detections do not explicitly look for AOFs, so they can also trigger on non-AOF activities, including potentially legitimate activity in your environment.*

|     |     |
| --- | --- |
| Detection | Severity |
| AWS Suspicious Permission Probing by an Inactive Identity (4228) | Critical |
| AWS Suspicious Systems Manager Command Execution by an Inactive Identity (4241) | Critical |
| AWS Agentic Offensive Framework SSM Command Execution (4258) | Critical |
| AWS Agentic Offensive Framework SSM Command Execution From Hosting Provider (4262) | Critical |
| AWS Suspicious Permission Probing Using EC2 Instance Credentials (4227) | High |
| AWS Suspicious Permission Probing by an Identity (4235) | High |
| AWS Suspicious Role Assumption Attempts (4226) | High |
| AWS Suspicious Bedrock Model Activity by a Long-Term Key (4237) | High |
| AWS Suspicious Systems Manager Command Execution Using EC2 Instance Credentials (4240) | High |
| AWS Suspicious Use of Cognito Identity Pool Credentials (4247) | High |
| AWS Agentic Offensive Framework SSM Command Execution (4259) | High |
| AWS Agentic Offensive Framework Suspicious Behavior (4261) | High |
| AWS Suspicious Credential Search in CloudWatch Logs (4213) | Medium |
| AWS Suspicious Discovery Using Cognito Identity Pool Credentials (4242) | Medium |
| AWS Suspicious Systems Manager Command Execution From Unfamiliar Infrastructure (4243) | Medium |
| AWS Suspicious Use of a Long-Term Access Key (4244) | Medium |
| AWS Suspicious Use of an Inactive IAM User’s Access Key (4245) | Medium |
| AWS Suspicious Use of EC2 Instance Role Credentials (4223) | Low |
| AWS Suspicious Identity Creation Attempt by a Workload Role (4238) | Low |
| AWS Suspicious Systems Manager Command Execution Across Instances (4239) | Low |

*Note: The above list represents AOF Cloud IOAs as of Dec 30, 2026. The team is in the process of continuously adding new detections and fine-tuning existing detections.*

**Response**

Like all detections, there is always a risk of false positives. Thus, when it comes to response, we recommend the following order of operations: investigation, enrichment, notification, and containment.

1.  **Investigation**: Investigate Cloud IOAs in the order of their severity (which represents precision and potential impact of a true positive).
    
2.  **Enrichment**: Pull in extra context around the detections triggered and involved entities (e.g., IP, domain, identity, host). Correlate different detections across common entities and evaluate potential impact.
    
3.  **Notification**: Once the detection is confirmed as a true positive and the full impact is understood, notify the needed teams for next steps (e.g., documenting and containing the affected resources).
    
4.  **Containment**: Snapshot logs, note Indicators of Compromise (IOCs), revoke sessions/credentials/identities, isolate affected hosts, or perform any needed remedial actions.
    

**Note**: Agentic SOAR actions and playbooks provide automated ways to achieve many of the above. However, given the potential impact of the above containment actions, we recommend having a human in the loop before automatically triggering invasive actions that can disrupt your production workloads. Over time, we will update our guidance for more concrete automated responses for the above detections.

### Agentic Investigations Turns an AI-Driven Intrusion into One Investigation with a Verdict

AI-driven attackers move fast and set off bursts of detections across hosts and identities. Agentic Investigations, part of CrowdStrike’s agentic SOC offerings, groups related detections into a single investigation, linked by the users, hosts, and other entities they share. It tests hypotheses about what happened and reaches a verdict, with every claim linked to its evidence. Analysts work one attack rather than hundreds of separate alerts.

![Figure 6. Agentic Investigations dashboard](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2cb6b218d5d3be68.jpg) Figure 6. Agentic Investigations dashboard

**Where to find it:**

-   **Falcon Experiences > Next-Gen SIEM > Detections and Investigations > Investigations** tab
-   Filter by verdict (true positive, suspicious)

**Requirements:**

-   **Subscription**: CrowdStrike® Charlotte Agentic SOAR or CrowdStrike® Charlotte AI™
    
-   **Roles to view**: Falcon Next-Gen SIEM Administrator, Falcon Next-Gen SIEM Security Lead, Falcon Next-Gen SIEM Analyst, Falcon Next-Gen SIEM Analyst - Read Only, or Falcon Administrator
    
-   **Detection coverage**: Triage covers endpoint, identity, and third-party detections. Investigations can pull in related detections of any type.
    
-   **Platforms**: Windows, Linux, macOS
    
-   **Clouds**: US-1, US-2, EU-1
    

**Limitations and caveats**:

-   Agentic Investigations investigates detections; it doesn't create them. Attacker activity that sets off no detection isn't investigated.
    
-   Triage covers endpoint, identity, and third-party detections today. Other detection types are investigated only when they relate to an open investigation.
    
-   When a verdict warrants a response, the investigation proposes actions such as host containment. An analyst must approve each one.
    
-   Investigations consume Charlotte AI credits, but triage doesn't. An attack that sets off many detections can produce more investigations and use more credits.
    
-   Not available in government clouds or multi-CID Flight Control environments. Available for Falcon Complete customers.
    

## AOFs: What to Expect in 2027

AOFs don't bring new tradecraft. They exploit public-facing applications, harvest credentials, enumerate cloud tenants, and move laterally, just as human operators do. The difference is the speed, persistence, and reach they sustain. In one intrusion, an AI agent went from a compromised web server to requesting cloud access tokens in under 15 minutes. Open-source harnesses such as ARTEX and PentAGI are lowering the skill needed to move from an exposed server to the host, container, cloud, and identity layers behind it.

AOF-driven intrusions will highly likely increase in volume and sophistication over the next 12 months, as more adversaries adopt these harnesses and grow more fluent with them. CrowdStrike Counter Adversary Operations makes this assessment with high confidence, based on the steady growth in agentic incidents throughout 2026 and the wide availability of capable open-source harnesses.

Defenders should also plan for three shifts. CrowdStrike Counter Adversary Operations makes these assessments with moderate confidence, as each rests on a small number of well-documented cases rather than a broad trend:

-   **Evasion**: Advanced adversaries will likely modify their agents to avoid behavioral detections, such as those described in this post, by building stricter operational security into the agent's code.
    
-   **Scale**: Small groups of operators will highly likely run more intrusions in parallel and come back more often to environments they have already compromised.
    
-   **Lower barrier to entry**: Less-skilled actors will likely run more effective campaigns as open-source harnesses improve.
    

These trends could slow if AI providers significantly strengthen their safeguards, access to commercial models tightens, or token costs rise. None of these is a dependable barrier to adversary evolution. Adversaries already get around safeguards on some models, and they offset costs by stealing AI-provider keys or switching to backup model providers.

The same traits that make agents effective also make them recognizable: exhaustive discovery, chained commands, consistent timing between commands and execution under service processes. Expect AOF activity on servers and accounts that should never behave like an agent. Expect it to keep moving off the host and into identity and cloud. Treat any session where these behaviors show up as hostile until proven otherwise, and plan your response for machine speed, not human speed.

## Conclusion and Recommendations

While less immediate than the main recommendations in this post, customers should continue to focus on the fundamentals of secure and defendable environment setup, including network, endpoint, and cloud posture management and hardening. Concepts like Least Privilege and Defense in Depth are as relevant against agents as they are against humans. Customers should ensure their Falcon modules are fully deployed and optimally configured.

-   Continue investing in fundamentals and best practices to reduce attack surface for all adversaries, agentic and human alike.
    
-   Consult the [Trending Threats & Vulnerabilities KB article](https://supportportal.crowdstrike.com/s/article/Trending-Threats-Vulnerabilities-ARTEX-and-Agentic-Offensive-Framework-Guidance) and the [ARTEX Defense Center in the Customer Success Adoption Advisor Release Notes](https://supportportal.crowdstrike.com/s/article/Release-Notes-ARTEX-Defense-Center-in-Customer-Success-Adoption-Advisor) to identify and implement Falcon platform best practices relevant to AOF defense.
    
-   Evaluate response processes and tooling for opportunities to add more disruptive automated actions.
    
-   Implement Agentic SOAR-based response automation to disrupt attacks based on high-confidence detections.
    
-   Implement Agentic SOC to match adversary machine speed with defender machine speed.

![The Rise of ARTEX: How Security Leaders Must Respond](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e76b458aa8261dbd.png)
    

CrowdStrike continues to monitor and research AOFs and other AI-assisted adversary tradecraft and tooling. We will update our guidance and platform accordingly.

## Additional Resources

-   White paper: [ARTEX and the Rise of Agentic Cyberattacks: Ten Steps Security Leaders Must Take Now](https://www.crowdstrike.com/en-us/resources/white-papers/artex-agentic-cyberattacks/)
-   Support Portal article: [ARTEX and Agentic Offensive Framework Guidance](https://supportportal.crowdstrike.com/s/article/Trending-Threats-Vulnerabilities-ARTEX-and-Agentic-Offensive-Framework-Guidance)
-   Support Portal article: [Release Notes: ARTEX Defense Center in Customer Success](https://supportportal.crowdstrike.com/s/article/Release-Notes-ARTEX-Defense-Center-in-Customer-Success-Adoption-Advisor)
-   Support Portal article: [Which prevention policies should we enable to detect LLM-enabled, Hands-on-Keyboard, Bring-Your-Own Vulnerable-Driver, and Living-off-the-Land-based adversary techniques?](https://supportportal.crowdstrike.com/s/article/ka1Ns0000006e9FIAQ)
-   Blog: [Unknown Threat Actor Uses AI-Driven ARTEX to Target South Korean Finance](https://www.crowdstrike.com/en-us/blog/unknown-threat-actor-uses-artex-to-target-south-korean-finance/)
-   Blog: [VAPOR PANDA Uses AI-Driven ARTEX to Scale a Global Espionage Campaign](https://www.crowdstrike.com/en-us/blog/vapor-panda-uses-artex-to-scale-global-campaign/)
-   Blog: [New Details Emerge on VAPOR PANDA’s Ongoing Global ARTEX Campaign](https://www.crowdstrike.com/en-us/blog/new-details-vapor-panda-global-artex-campaign/)
-   Blog: [The Rise of ARTEX: How Security Leaders Must Respond](https://www.crowdstrike.com/en-us/blog/rise-of-artex-how-security-leaders-must-respond/)
-   Blog: [ARTEX Has Called In Your Access Debt](https://www.crowdstrike.com/en-us/blog/artex-has-called-in-your-access-debt/)

## Appendix: Charlotte Agentic SOAR Playbooks

|     |     |     |     |
| --- | --- | --- | --- |
| Theme | Threat | Playbook Name | Description |
| AI Tool Detection & Endpoint Containment | Unauthorized AI automation tools running on endpoints; AI-driven malware or process injection | [Agentic Offensive Framework Containment](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | Automatically network contains endpoints when high-fidelity AOF detections fire on EPP across Windows, Linux, and Mac; configurable allow list or deny list host group scoping controls containment eligibility |
| [OverWatch LLM Activity Containment](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:4cb250bb874a46d8a7ca46d1fd89b9c3) | Automatically network contains endpoints on OverWatch-verified LLM activity detections; configurable allow list or deny list host group scoping controls containment eligibility |
| [Alert for AI Keywords Seen in Environment](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Ae410bba43a964c58962267bfd23c5a9f) | Detects GenAI domain DNS requests and AI-related file writes across the fleet |
| [Terminate Unauthorized AI Automation Tools with Approval](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A8f91bb344f2f4e66b9a1c013ebde7dd5) | Kills OpenClaw, ClawdBot, MoltBot processes on endpoint detection |
| [Analyze and Enrich EPP Defense Evasion Detections](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Ae7e665a85ed5487298fee75326396f6e) | Charlotte AI risk assessment for process injection events (AI-assisted evasion) |
| [Network Contain Endpoint on Detection](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A431d3930209b43f2ba35696e9d5af949) | Isolates the endpoint when critical detections fire |
| [Kill Ownerless Privileged Container Processes with Human Approval](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A999770a9036349c09abe09033f0399ee) | Terminates privileged containers spawned by AI-driven deploy tactics |
| AI-Enhanced Phishing & Email Attack Response | AI-generated spear phishing, BEC, deepfake lure emails | [Block Email Sender Mimecast](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A487c9f6678054d22a038e90c840e04dc) | Per-recipient sender block on confirmed malicious AI phishing sender |
| [Blocklist Management Proofpoint](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A2d3cb07e44c24a1096747c77978a7ef9) | Org-wide sender/domain blocklist add for AI phishing campaigns |
| [Add Sender to Blocklist Cloudflare Email Security](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Ab3a31a633100472da30a50f0ebc4110f) | Blocks sender email, domain, IP, or CIDR range |
| [URL Analysis Bolster AI](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A741f530d9be047dcae55ade51da9474a) | Analyzes URLs in AI phishing lures for malicious/suspicious verdict |
| Identity Compromise & Session Hijacking | AiTM session theft, AI-assisted credential stuffing, stolen session tokens | [Session Revocation Microsoft Entra ID](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A9647a48e1a7a44c3882a3a30ee55efe8) | Invalidates all refresh tokens and session cookies |
| [Session Revocation Okta](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Acc38c214187e42e1bd361ede283462c9) | Revokes all active Okta sessions |
| [Suspend Okta User and Reset All Authentication Factors](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A6fd66b3521a84a1db4c03bd1bd9b1172) | Combined suspend, MFA reset, session revocation, and password reset in one action |
| [User Disable Microsoft Entra ID](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Af938be1391fa45be8b555f6b8f13184f) | Disables account and marks user as risky in Identity Protection |
| [User Deactivation Okta](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A9326c37a7b6948c7ba39654fcb21d721) | Full account deactivation |
| [User Suspension Okta](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Ab0e4582ca4f244e699438589488ab124) | Reversible account suspension |
| [User Disable Cisco Duo](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A70106f9ef03845418e1fba4058db0bee) | Cuts MFA access at the Duo layer independently of the IdP |
| Credential & MFA Reset | AI-cracked credentials, SIM swap, MFA fatigue attacks, compromised authenticator tokens | [Password Invalidation Microsoft Entra ID](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A6548654bc26c4bb59519ab87f42b0180) | Forces password reset on next sign-in |
| [Password Invalidation Okta](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A72be2639787d4f208e1c488080efeb3c) | Generates OTT reset link with optional session revocation |
| [MFA Device Revocation Okta](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A54c2492101a249d5b075b31b8cf9dcfd) | Revokes all enrolled MFA factors, forcing re-enrollment |
| [MFA Device Revocation AWS IAM](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Abd68c52816514b3cbfb6a2c9a6463588) | Deactivates and permanently removes virtual MFA devices |
| [User Group Disassociation Cisco Duo](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A8b14a335650e4f1f866909cd9e215b10) | Removes user from all Duo groups, dropping policy-based access without full disable |
|     | [Rotate Windows system keys](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:b721a326e5e0411897b592c6fbd346b5) | Automatically rotates Windows system keys on a specified host by executing a Falcon Script via Real Time Response (RTR) to the RTR-enabled Windows endpoint |
| Cloud Privilege Escalation & Lateral Movement | AI agents abusing cloud APIs, compromised service accounts, privilege escalation via IAM | [Apply Deny-All Policy to AWS Users with Critical Alerts](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A18d52f34fe6340dd9d2fa69a2a23c0a0) | Attaches deny-all IAM policy with human approval via Slack before execution |
| [Apply Deny Policies and Deactivate Access Keys to AWS IAM Resources Created by Compromised Principal ID](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A7c45ed7b9de6420991ab5ee108daa413) | Deny policy plus access key deactivation for the principal and all resources it created |
| [MFA Device Revocation AWS IAM](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Abd68c52816514b3cbfb6a2c9a6463588) | Removes MFA from IAM user, forcing re-verification |
| [Revoke Compromised AWS WAF API Key](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A98a2960243bc4067a9e2592f99fb840c) | Permanently deletes exposed WAF API key |
| Cloud Infrastructure Response | Quarantines an AWS EC2 instance experiencing host compromise by AI agents, snapshots EC2 for forensics | [Quarantine an AWS EC2 instance](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:90e81d6ba00549b58eb61ed9ef8992ad) | Isolates an EC2 instance by replacing all security groups with a no-rules quarantine group across every network interface. Undo restores the original groups. |
| [Snapshot and stop an AWS EC2 instance](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:611d6eacce00407ba75f3fbe8242d2d6) | Snapshots all attached volumes then stops the EC2 instance. Undo starts the instance |
| AI agents abusing network access, malicious CIDRs/IPs reaching internal workloads or bypassing controls, and subnet-based network intrusions. | [Block a CIDR at an AWS network ACL](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:e95d94681395461f973eb91c1adbb2f7) | Adds inbound and outbound deny entries for a CIDR on the target subnet network ACL. Undo removes the entries |
| Cloud Identity Response | AI agents using stolen cloud credentials, compromised IAM roles, or over-privileged Azure principals with active sessions, moving laterally via assumed role chains and excessive RBAC assignments | [Revoke sessions for an AWS IAM role](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:83a5d3df1dfc49048763f5a163e96969) | Attaches a time-scoped deny policy to the IAM role that blocks all sessions issued before the action is fired. Undo removes the policy |
| [Remove direct Azure role assignments for a principal](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:f13d998d8ddb4d629de87401645b4158) | Removes Azure RBAC and Key Vault role assignments held by a principal across configured subscriptions. Undo restores them |
| Cloud Key Management | Exposed or compromised keys/secrets with poor rotation, AI agents exfiltrating secrets via vault access, or misconfigured key management enabling credential abuse. | [Enable automatic rotation for an AWS KMS key](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:a74317c3a3c64d539c4f95d1191dacf9) | Triggers immediate key rotation and enables automatic rotation for a customer-managed KMS key. Undo disables automatic rotation |
| [Disable an Azure Key Vault secret version](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:a34f0070817e4a8caa2b48ad5aec4d34) | Disables a specific secret version so it cannot be read. Undo re-enables it |
| [Restrict Azure Key Vault network access](https://falcon.crowdstrike.com/content-library/details/global:fusion_playbook:82a4595286e55728a1cabac7313ff1a5) | Restricts Key Vault network access to a specified set of allowed IP ranges. Undo restores the previous network rules |
| Network-Layer Blocking | AI-driven C2 beaconing, data exfiltration to AI infrastructure, malicious AI tool callbacks | [Add Malicious IPs and URLs to ZScaler Blacklist](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A7d21352410ae4f6aba1d81c44d70480a) | Blocks C2 or exfil destinations at the proxy layer |
| [IP Blocklist via Network Zone Okta](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A17ae7c998ebd4f569abb110e75cf6e6c) | Blocks attacker IPs from authenticating through Okta |
| [Comprehensive Block IP](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Ad5fdd07b90be44dda60c1f455d2892bc) | Simultaneous block across AWS, Azure Firewall, Cisco ASA, Cloudflare ZT, FortiGate, Netskope, Okta, Proofpoint, Sophos, and Zscaler |
| [User Group Disassociation Netskope](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A75fba3c105124dc98245144c6469e62f) | Removes user from SCIM groups to drop CASB-enforced app access |
| [Secret Revocation Cloudflare Zero Trust](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Adb4c1c4a70b8444f88a523bb488a56b3) | Revokes all ZT access session tokens for a compromised application |
| Supply Chain & AI Model Integrity | AI-assisted supply chain compromise, trojanized model weights or packages | [Supply Chain Threat Hunt - Fleet Scan](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3Af67e3e8786744b4ba56e99d03ae628ed) | Daily fleet-wide IOC scan across DNS, IP, SHA256, filenames, and browser extensions with email reporting on hits |
| [Supply Chain Threat Hunt - Contain & Deploy IOCs](https://falcon.crowdstrike.com/login/?unilogin=true&next=%2Fcontent-library%2Fdetails%2Fglobal%3Afusion_playbook%3A984699c685df40bba0771eb65d7b9eea) | Network containment plus detect-only IOC deployment for an active supply chain threat ID |

[](https://www.linkedin.com/shareArticle)[](https://twitter.com/share)
