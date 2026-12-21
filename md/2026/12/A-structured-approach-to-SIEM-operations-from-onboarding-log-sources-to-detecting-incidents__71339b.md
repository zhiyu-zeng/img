---
title: "A structured approach to SIEM operations: from onboarding log sources to detecting incidents"
source: https://securelist.com/structured-approach-to-siem-operations/122372/
source_host: securelist.com
clip_date: 2026-12-21T22:54:41+08:00
trace_id: 3b5b272d-8b98-4073-a901-fa60f30f8fcd
content_hash: 478196f3ae1eea9af15272fb0cef53addcdc5a2965d9f9871b77f1bc6b437cea
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43d75244-d011-81e8-9b89-eab09f144141
ioc: null
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/531d06b7f093e434.jpg)

Effective monitoring in a modern SOC isn’t possible without a SIEM. This system collects telemetry, correlates events to detect threats, and centralizes logs for investigations and regulatory compliance.

However, the main challenge lies in the common misconception that a SIEM is a set-it-and-forget-it tool. How effective the system is depends directly on how well it’s adapted to a specific infrastructure. Because every IT environment is dynamic and heterogeneous, tuning and evolving a SIEM never stops, and you need to plan for this at the design stage. Buying licenses and onboarding sources is only the tip of the iceberg. The real challenge is keeping the system running and making it better.

In this article, we share what Kaspersky has learned from running a SIEM and how to organize the work so the system delivers real value.

**A short glossary**:

-   Use case: a description of a threat, the reason to look for it, and the methods for detecting it (methodologies such as the [MaGMa Use Case Framework](https://www.betaalvereniging.nl/wp-content/uploads/2026/03/FI-ISAC-use-case-framework-verkorte-versie.pdf) are used to structure these scenarios). One use case can involve multiple detections.
-   Detection logic: a set of conditions (events, sources, context) that reveal an active threat or suspicious activity.
-   Correlation rule: a SIEM technical object that implements detection logic.
-   Alert: an automated SIEM notification of a suspected security incident, triggered by a specific detection.
-   Security incident: a confirmed violation of information security policies or requirements, verified during initial alert analysis.

## Defining the task

Before moving on to practice, let’s list the tasks involved in operating this system. In an ideal world, a SIEM automates and supports the relevant operational [processes](https://www.kaspersky.com/enterprise-security/soc-consulting) of a SOC:

-   Log management
-   Use case management
-   Security monitoring

However, [our experience](https://www.kaspersky.com/enterprise-security/soc-consulting#services) assessing SOC maturity shows that these processes are often either missing or not sufficiently formalized. Global SOC-CMM research confirms this ([SOC Maturity Report](https://www.soc-cmm.com/img/upload/files/66-soc-maturity-report-2026.pdf), page 13): in most developed markets (Europe, Asia, and the Middle East), maturity levels range from 2.0 to 2.4 on a five-point scale.

The most common use of a SIEM is to detect threats and generate alerts, which then go to SOC analysts for triage.

Correlation rules are one way a SIEM generates alerts. These rules don’t write themselves: they have to be developed and deployed.

Deployed correlation rules don’t work in isolation either. They need an event stream in which to look for signs of suspicious activity. In other words, besides configuring detection logic (correlation rules), you need to onboard event sources to the SIEM.

In practice, onboarding sources and developing correlation rules form the technological foundation of SIEM operations. However, these tasks quickly raise critical questions. Leave them unanswered, and the system becomes a drain on security resources.

-   **Set and prioritize goals:** which threats and attack scenarios are we trying to detect? Should we implement correlation rules for every information system in the infrastructure, or is out-of-the-box logic enough?
-   **Optimize data collection:** which sources do we actually need? Should we collect every possible log just for the sake of it, or is it enough to focus on key points?
-   **Define data quality and context requirements:** do events need to be enriched with infrastructure information to speed up analysis, and what’s the minimum data needed?
-   **Monitor effectiveness:** how can we make sure existing rules and connected data streams are still relevant and haven’t silently stopped working as the IT environment changes?
-   **Manage results:** what happens to an event after a correlation rule triggers, and how do we bridge the gap between threat detection and actual response?

The security incident detection lifecycle can be represented as a diagram — see the figure below. It’s built on two closely linked elements: telemetry and detection logic. Beyond the basic configuration, all SIEM elements require ongoing work: they need to be enriched with context and checked for effectiveness, and their results need to be saved and reused.

Without a systematic approach to these tasks, SOCs are slower to mature. Without clear effectiveness criteria and procedures, the team pulls in different directions and the whole system delivers less. Engineers onboard sources without knowing which rules analysts need. Rules are written ad hoc to put out immediate fires, and response operates separately from monitoring.

To streamline SIEM management and start measuring effectiveness, you need a methodological foundation. The next section covers the principles for building this foundation and for defining requirements for data sources and correlation rules.

## How to bring order to SIEM operations: a step-by-step approach

### Step one. The foundation. What to collect and detect?

This is a classic chicken-and-egg dilemma, where the processes depend on each other. To write security analytics rules, you need logs. To know which logs to collect, you need to know your security risks.

Biology has a clear evolutionary [answer](https://en.wikipedia.org/wiki/Chicken_or_the_egg) to this riddle. In security, we recommend starting with an iterative approach. The idea is to deploy rules for relevant threats that your existing event sources can already cover.

Evaluate your choice of log sources (what to collect) and analytics rules (what to detect) against two criteria:

1.  **Threat relevance.** This narrows your focus and ties the SIEM’s work to the threats that matter for your specific perimeter. Don’t try to configure the SIEM to track every hacking technique. Instead, focus on threats specific to your vulnerabilities, architecture, and technologies, as well as on the threat actors who are likely to target you.
2.  **Technical feasibility of detection.** This criterion helps you optimize the SIEM configuration. It makes sense to start with what delivers quick wins at minimal cost. Complex tasks are structured, prioritized, and moved to the backlog. These include tasks that require deploying new sources (for example, security tools), additional configuration of systems or infrastructure, or developing normalizers.

Steps:

1.  Rank the relevant threats by criticality.
2.  Develop detection use cases and define possible detections.
3.  Prioritize your detections by how hard they are to implement. For example, it’s sometimes easier to replace 30 highly specific web server rules with a single rule that detects anomalous account behavior.
4.  Identify the data sources that already exist in your infrastructure and can support the detections. Select the highest-priority sources.
5.  Compile the final list of tasks for onboarding sources and developing correlation rules.

This approach takes significant effort and ties threat analysis to SIEM configuration. For an example of this work, see [Developing and Prioritizing a Detection Engineering Backlog Based on MITRE ATT&CK](https://securelist.com/detection-engineering-backlog-prioritization/113099/).

Tip: if you don’t have a dedicated threat intelligence team to analyze threats from scratch, use baseline sets from industry standards or ready-made vendor rule packs.

You can start with the following list:

-   Authentication and account management anomalies: password brute-forcing, privilege changes, account unlocks, remote access, activity outside working hours, and so on
-   Reconnaissance: various network scanning techniques, user enumeration, service discovery, vulnerability scanning, configuration discovery, and so on
-   Detection by indicators of compromise: communication with a malicious resource, malware downloads, receiving or distributing a phishing URL, and so on
-   Alerts from security tools: antivirus software, intrusion detection and prevention systems, endpoint protection systems, and so on
-   Health status messages from security tools

As for ready-made vendor sets, the [correlation rule pack](https://support.kaspersky.com/kuma/3.4/250594) for [Kaspersky SIEM](https://www.kaspersky.com/enterprise-security/unified-monitoring-and-analysis-platform?icid=gl_sl_siem-inpost-link_sm-team_c6da27b0f60ba483), for example, ships with more than 700 rules covering Windows, Linux, DNS, and network infrastructure. This is an excellent starting point.

#### How to prioritize event sources

The main criterion is the volume and value of the information a source provides. In this context, sources can be divided into the following three broad groups, in descending order of priority:

1.  **Widely used infrastructure components and security tools:** operating systems, Active Directory, proxies, firewalls, VPNs, EDR, DLP, and other security tools. These sources provide the most information or ready-made alerts from built-in analytics.
2.  **Specialized services and infrastructure environments:** DNS, email, DHCP, NetFlow, and development, virtualization, and containerization tools.
3.  **Application layer and business applications:** databases, business applications, and the company’s internal information and IT systems.

Once you’ve identified these systems and listed the sources you can onboard, prioritize them further by the following:

-   Connection parameters: how the source transmits events, whether you can choose the transmission format, and whether the collector for the source needs to be isolated. This parameter determines the overall complexity of obtaining the data.
-   Required source configuration: whether auditing must be configured on the source and how difficult it is to replicate these settings across the entire infrastructure.
-   Normalization complexity: whether an out-of-the-box parser exists for the source or a custom normalizer needs to be developed, how complex this task will be, and what resources it will require.

The highest-priority sources are those that provide the most useful telemetry about activity in the infrastructure and don’t require significant resources to onboard. These sources usually belong to the first group described above. At this stage, you can write this list into the deployment requirements, especially if the number of sources to onboard within the project is limited.

#### Step 1 result: two interrelated backlogs

-   Prioritized list of event sources, ranked by onboarding complexity – including those that still need to be deployed
-   Prioritized list of detections – rules, algorithms, signatures, and conditions – ranked by threat criticality and implementation complexity

***Note:*** *These lists are used for the initial SIEM configuration and for further evolution within the log management and detection engineering processes. You can find a description of detection engineering in* [*Streamlining Detection Engineering in Security Operation Centers*](https://securelist.com/streamlining-detection-engineering/116186/)*. We recommend updating these lists at least once a year.*

### Step two. Context enrichment

Without context, events and alerts are often useless. Enrichment with additional information should be performed at two levels: for the event stream and for objects in detections.

#### Event stream enrichment

Consider an example: we onboard the Windows Security event log and receive event [`4688: A new process has been created`](https://www.ultimatewindowssecurity.com/securitylog/encyclopedia/event.aspx?eventid=4688). Which artifacts of this event can be enriched?

-   **The host where the event occurred:** asset criticality, vulnerabilities, running services, involvement in business processes, operating system, and installed software. This helps prioritize detection and reduce false positives.
-   **The account involved in suspicious activity:** membership in critical groups, administrative privileges, account owner details, and the employee’s role and job title. This helps determine the severity of the activity and the potential risk.
-   **Lookup values:** information in Windows events may be encoded and not always easy to understand, but lookup tables can convert it into a human-readable form. For example, the value `%%1937` in the `Token Elevation Type` field means that the process was launched through `Run as Administrator` or the user belongs to a group with administrative privileges, while `%%1938` means that the process doesn’t require administrative privileges to run.

The next step is to identify what data from systems across the protected infrastructure can enrich these artifacts. The most widely applicable context for an event stream includes the following:

-   Asset information (criticality, owner, and software) comes from an inventory database, which can be [integrated](https://support.kaspersky.com/kuma/4.6/217935) with the SIEM.
-   Account information (privileges, group membership) comes from Active Directory. [Kaspersky SIEM](https://www.kaspersky.com/enterprise-security/unified-monitoring-and-analysis-platform?icid=gl_sl_siem-inpost-link_sm-team_c6da27b0f60ba483), for example, pulls it through [LDAP integration](https://support.kaspersky.com/kuma/4.6/221426).
-   Internal DNS data (to map IP addresses to FQDNs) can be obtained through [integration](https://support.kaspersky.com/kuma/4.6/327179) with a DNS server. It’s mainly used to determine a host name from its IP address. This is especially useful if the organization has a standard naming convention, because it lets you extract additional context from the names.
-   Indicator reputation (URLs, IP addresses, and hashes) comes from threat intelligence providers. For example, Kaspersky Threat Data Feeds [provides](https://support.kaspersky.com/cyber-trace/5.4/171550) 15 data feeds that can be used to analyze SIEM events.
-   Lookup values help clarify existing information or add more, as described above. The most common options are as follows:
    -   [Geodata](https://support.kaspersky.com/kuma/4.6/326431) for events with external IP addresses
    -   [System field decoding](https://support.kaspersky.com/kuma/4.6/337087): replacing machine codes with human-readable names to make the analyst’s job easier

Once we’ve compiled a list of event artifacts and identified the available enrichment options, we have a **list of contextual information sources** that need to be integrated with the SIEM.

**Important:** this enrichment must be performed at collection time so that the context can be used directly in the detection logic. In practice, there are two different approaches:

1.  Event enrichment (described here): an event arrives, context is added to it automatically, and only then does the correlation rule trigger, taking the new data into account.
2.  Alert enrichment (covered below): An event arrives, the rule triggers, and an alert is created. Additional data for the analyst is then pulled into the alert.

The key difference: with event enrichment, everything is automatic. With alert enrichment, the analyst often runs integrations manually, as needed, to speed up the investigation.

**Result of the “Event stream enrichment” stage:** a list of systems for enriching the event stream (CMDB, Active Directory, DNS, and threat intelligence) that must pass context to the SIEM in real time.

#### Enriching objects in detections (integrations for investigations)

The same procedure can be applied to detections. Even if the detections haven’t been implemented yet, we can identify the main objects that appear in them and plan in advance where to get additional context when an alert fires. [MITRE D3FEND](https://d3fend.mitre.org/dao/) (the Artifacts section) works well as a cheat sheet. Typical objects that require additional context and in-depth analysis:

-   Account
-   Host (file system, registry, scheduled tasks, and processes)
-   Network connection

How do we get a list of integrations from this? We take each identified object and ask: “Which external system can give us important information about the state of this object when an alert fires?” For each object, determine whether you can get extended information about its state:

-   **Open ports**, to assess the attacker’s options for lateral movement.
-   **Properties of the file involved** (name, path, size, extension, whether it’s signed, and whether it’s executable), to analyze interactions with suspicious objects.
-   **Status and management capabilities of security tools**, to check whether security agents are disabled, so you can enable them and start a scan if needed.
-   **Extended account data** (owner, working hours, vacation schedule, location, and so on), to confirm the anomaly.
-   **Vulnerabilities on the host** (requesting the current list), to record attempts to exploit them.
-   **Context on threats and threat groups (from threat intelligence platforms)**: in addition to indicators of compromise, the SIEM can be integrated with a threat intelligence platform (TIP) to get information about threat groups, the software they use, and their techniques. This helps determine where to look next for evidence that confirms the incident.

These objects and the queries to them will later be useful for developing response playbooks. For details on this approach, see [Developing an Incident Response Playbook](https://securelist.com/developing-an-incident-response-playbook/109145/).

**Result of the “Enriching objects in detections” stage:** a list of SIEM integrations with external systems that the SIEM or an analyst will query after the fact, once an alert has fired. Unlike ingest-time enrichment sources, which continuously supply data for the entire event stream (for example, lists of administrators), these integrations work on demand. They let an analyst get context on a specific incident object in one click. For example, an analyst can request the list of vulnerabilities for a single suspicious host, without having to load data for the entire infrastructure into the SIEM first.

#### Step 2 result

After the first two steps, we have the core of a structured approach: four interrelated lists.

1.  A prioritized list of event sources (what we collect)
2.  A prioritized list of detections (how we analyze it)
3.  A list of contextual information sources (what we use to supplement raw logs at ingestion)
4.  A list of SIEM integrations with external systems (where we go for deep context after an alert)

These lists aren’t built to cover as many available sources and rules as possible. They’re based on the business’s actual threat protection needs. You can use them to plan a SIEM deployment, assess the current state of the system, or build a task list for its further development.

### Step three. Quality control

The goal of quality control is to make sure that existing configurations stay effective as we carry out our plans, onboarding new sources and developing new detection logic.

We recommend using the following methods to check the state of the system:

-   **Trigger monitoring.** Collecting statistics on unique triggers of a single correlation rule. If a rule generates 20 alerts per second, its logic is most likely flawed and needs to be refined – for example, by adding exclusions.
-   **Source monitoring.** A Windows source can send, say, 100 EPS (events per second) when the collector has 100 hosts behind it. In the big picture, a drop to 90 EPS can be mistaken for a normal daily fluctuation, when it may actually indicate problems with 10 hosts, such as a lost connection or an audit settings failure. What if those 10 hosts are the most critical servers? For this reason, we recommend monitoring both the total flow from the collector and the individual flows from the most critical systems.
-   **Normalization checks.** This is especially important for custom (non-out-of-the-box) parsers. Onboarded sources are updated independently of the SIEM, and these updates can change the event logging schema. The new schema may not match the existing normalization rules. As a result, the event is no longer parsed into the expected data model in the SIEM, and the correlation rule simply stops triggering.
-   **Use of exclusions.** Exclusions help you tune detection and reduce the number of false positives. Exclusions are set up as additional conditions in the form of static filters or dynamic active lists, where exclusions are added and removed automatically according to specified criteria.
-   **Alert suppression and emergency rule shutdown.** Alert suppression blocks duplicates for matching entities: for example, 100 failed authentication attempts by one user from one IP address are collapsed into one alert. However, suppression doesn’t work during an alert storm across different entities, caused, for example, by a vulnerability scanner or a rule error affecting thousands of hosts. In this case, an emergency rule suspension is needed once a global threshold is exceeded. The suspension can be short-term or long-term. However, keep in mind that a mass attack (ransomware, for example) also affects many different entities, and an attacker can deliberately generate noise to get the detection disabled. For this reason, every such shutdown must trigger a notification to an administrator or SOC analyst.

#### Alert triage

Initial alert handling deserves separate mention. It must be built into the overall security incident detection workflow – if the SIEM is used for this purpose.

Key SIEM settings at this stage are as follows:

-   **Alert lifecycle configuration.** This configuration lets you assign alerts to specific employees, give alerts different statuses – at a minimum, New, In progress, and Closed – and group related alerts into a single security incident.
-   **Rule trigger notification configuration.** Depending on the shift schedule, operators and analysts must be able to receive timely information about rule triggers by email, [in messaging apps](https://support.kaspersky.com/kuma/4.6/331792), or through push notifications in the IRP console. To shorten response time and meet the SLA, notifications can be duplicated across several communication channels.

#### Step 3 result

Configured SIEM health dashboards, a procedure for handling exclusions, and an approved SLA for triage.

### Step four. Managing results

The final part of the approach is to integrate the SIEM into overall security processes. There are two main ways to do this: the SIEM as a repository of structured information, where adjacent systems request data as needed, and the SIEM as part of the security incident management process, where the system itself sends data to other platforms, such as an IRP or SOAR platform, as threats are detected.

Whichever way you choose, you need to address the following:

-   **Retention policy.** The policy depends on the resources available for storage, as well as regulatory and legal requirements. The longer you retain data, the better you can investigate security incidents and hunt for threats retroactively. It’s also worth considering whether the solution lets you flexibly configure retention periods for different data streams. Events from a source that sends 10,000 events per day can be kept for longer. A stream from a high-load source with 10,000 events per second should either be pre-filtered or kept for a shorter time. Avoid a one-size-fits-all retention setting. Instead, differentiate retention by stream — for example, 30 days for high-load collectors and 1 year for medium-load streams.
-   **Options for sending data to third-party systems.** Decide in advance whether external systems will query the SIEM for information – for example, to retrieve additional events during an investigation – or whether periodic exports of alerts or confirmed security incidents in the required format are enough. To exchange information, you can use the SIEM [API](https://support.kaspersky.com/kuma/4.6/217973), syslog, HTTP, SNMP, or file export (XML, JSON, CSV).

These settings have little effect on threat detection mechanisms. However, they need attention during deployment and operations, because they largely determine how effective the SIEM is within the overall cybersecurity program. For example, if the storage overflows and the system stops accepting new events or starts discarding the oldest ones, you may one day find there’s no data left to investigate an incident.

#### Step 4 result

An approved data retention policy that accounts for stream criticality and load, and configured integration channels with the security ecosystem (to pass SIEM results to adjacent systems).

## Checklist

Use this checklist to apply the structured approach and stay on track while operating your SIEM.

[![](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/18140818/Checklist-SIEM-1024x288.png "Checklist SIEM")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/18140818/Checklist-SIEM.png)

![](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/18140706/Tasks-related-to-SIEM-1024x490.png)

#### Step 1. Foundation (what to collect and detect)

-   Identify relevant threats and prioritize them by criticality.
-   Create a list of use cases for these threats, along with possible associated detections.
-   Prioritize the detections by implementation complexity.
-   Identify the sources that make these detections possible, and single out those already present in your infrastructure.
-   Prioritize the selected sources (by connection parameters, required audit configuration, and normalization complexity).
-   Create a final list of tasks for onboarding sources and developing correlation rules. For a quick start, you can use a ready-made [rule pack](https://support.kaspersky.com/kuma/4.6/250594) for [Kaspersky SIEM](https://www.kaspersky.com/enterprise-security/unified-monitoring-and-analysis-platform?icid=gl_sl_siem-inpost-link_sm-team_c6da27b0f60ba483).

#### Step 2. Context enrichment

-   Analyze the events that will come from the source systems.
-   Compile a list of event artifacts (host, account, URL, IP address, hash, and so on).
-   Determine what additional information can be obtained for these artifacts.
-   Identify the systems that can provide additional information about these artifacts.
-   Compile a list of SIEM integrations to enrich the event stream, based on the systems available in your infrastructure.
-   Do the same for the alerts you expect to generate, so that you get context after the detection logic is triggered. MITRE D3FEND can serve as a cheat sheet.

#### Step 3. Quality control

-   Define data flow monitoring mechanisms to check that sources are operating and normalization is correct: tracking event volume in EPS, detecting when critical hosts go offline, and catching parsing failures after updates.
-   Set up tools to monitor and tune correlation rules and maintain detection quality: collecting trigger statistics, managing exclusions, suppressing duplicates, and enabling emergency shutdown of noisy rules.
-   Build processes to manage the alert lifecycle during initial analysis: assigning owners and statuses, merging alerts into incidents, and configuring notifications to meet SLAs.
-   Adopt additional practices for assessing effectiveness, such as those described in [Assessing SIEM Effectiveness](https://securelist.com/siem-effectiveness-assessment/118560/).

#### Step 4. Managing results

-   Develop a policy for retaining events and alerts in the SIEM. Take into account source criticality, the value of historical data for investigating security incidents, event stream volume, and regulatory requirements.
-   Define scenarios for integrating the SIEM into overall cybersecurity processes. Decide where, in what format, and through which channels the system’s output should be delivered.
