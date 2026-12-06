---
title: "What’s new in Microsoft Security: December 2026"
source: https://www.microsoft.com/en-us/security/blog/2026/12/03/whats-new-in-microsoft-security-december-2026/
source_host: www.microsoft.com
clip_date: 2026-12-06T08:01:16+08:00
trace_id: 13f4de51-8c1f-4e89-90e4-256fc8a78386
content_hash: a4d706f9585185709bca79a69d3425308b60e7d3cb000174b63cb793a2ac0121
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 42e75244-d011-814d-9368-ce84237750a8
ioc: null
---

Security teams need to turn findings into decisions they can defend: establish what happened across an attack, determine which vulnerabilities require immediate protection, and apply appropriate controls as AI agents interact with devices, data, and tools. Doing that work requires more than visibility. It requires enough context to choose a response and clear authority over what happens next.

Many of the capabilities covered in this edition were introduced at [Microsoft Ignite](https://www.microsoft.com/en-us/security/blog/2026/11/17/security-for-the-agentic-era-powered-by-microsoft-perception/), November 17–20, 2026. This month’s [In the Loop](https://www.microsoft.com/en-us/security/blog/tag/in-the-loop/) focuses on their practical implications for security, endpoint, and identity teams—from investigating an incident to managing device compliance and maintaining consistent controls across tenants.

## Investigate and act on security signals with Microsoft Perception

For supported alert types, the [Triage Agent](https://learn.microsoft.com/en-us/security/agentic-security/triage-agent?tabs=email-alerts#supported-alerts) in [Microsoft Perception](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system) analyzes available signals, proposes a verdict, and provides supporting reasoning for analyst review. Teams can configure it to run automatically for selected alerts or start it manually. Supported examples include user-reported phishing, password spray, suspicious PowerShell commands, and suspicious OAuth applications. Based on Microsoft’s analysis of approximately 8 million alerts across specified Microsoft Defender workloads, approximately 80% of the analyzed alert volume was within Triage Agent coverage.[1](#fn:1) Coverage varies by alert type and customer environment. Teams can configure automatic runs or start one from Defender, then review the reasoning and ask follow-up questions. The supported alert list is being updated in [Microsoft Learn](https://learn.microsoft.com/en-us/security/agentic-security/triage-agent?tabs=email-alerts#supported-alerts).

![A Microsoft Defender workflow-editor screenshot shows an incident-analysis flow for a successful MFA login alert. Connected action nodes branch across canvas, while a selected “Analyze data authentication activity” task and its results, description, and details appear in right panel.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/950d1bc20b338bd5.webp)

Figure 1: Triage Agent workflow analyzing a successful MFA login alert in Microsoft Defender.

But knowing which alerts matter is only the beginning. Analysts can launch the [Attack Investigation Agent](https://learn.microsoft.com/en-us/security/agentic-security/attack-investigation-agent) themselves or configure it to start automatically. Its investigation can span multiple alerts and incidents—not only those handled by triage.

The agent analyzes available evidence to help reconstruct potential entry points, attack progression, and affected entities. Its report can bring together a timeline, observed scope and impact, investigation status, classification, and recommended response actions so analysts can decide what to do next.

![A browser screenshot of Microsoft Defender shows an incident-management page for investigating compromised devices and attack disruption. Incident 17478 is marked Resolved and High severity, with an investigation report for incident 118408 in a central panel, navigation and incident details at left, and status tags across a blue-and-white interface.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a3eef49bba5fcce1.webp)

Figure 2: Attack Investigation Agent report for a resolved, high-severity incident.

The investigation can analyze supported Microsoft and third-party data sources, including supported data from Okta and AWS, to help analysts investigate activity that crosses environments.

[Learn more about agentic investigation](https://learn.microsoft.com/en-us/security/agentic-security/attack-investigation-agent)

**Test a new detection against the signals already in your environment**

New threat research raises a practical question for detection engineers: would existing rules catch the activity? The Detect emerging threats playbook starts with the [Threat Intelligence Agent](https://learn.microsoft.com/en-us/security/agentic-security/threat-intelligence-agent), which extracts indicators, attacker techniques, and Kusto Query Language (KQL) hunting queries. It also assesses how the threat relates to the organization’s industry and technology stack.

![A browser screenshot of description and required inputs to detect emerging threats.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/de4eb7f50527fa9f.webp)

Figure 3: Threat Intelligence Agent extracting indicators, techniques, and KQL queries from threat research.

That intelligence then feeds the [Detection Authoring Agent](https://learn.microsoft.com/en-us/security/agentic-security/detection-authoring-agent), which reviews existing rules for similar coverage. Where it finds a gap, the agent proposes a KQL-based detection and a Detection Coverage Report explaining the query and recommended analyst actions. The playbook can test the proposal against historical data to estimate alert volume and suggest tuning. Detection engineers can review the results, then open the recommendation in the custom detection wizard with key fields prefilled before deciding whether to save and activate it.

![A browser screenshot of a Detection Coverage Report outlining a summary of the threats.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5f63797264858b1b.webp)

Figure 4: Detection Coverage Report with a proposed KQL detection and recommended analyst actions.

**Focus exposure work on the weaknesses that matter**

Finding and prioritizing an exposure is only the first step; teams also need to decide how to reduce the risk. Now in preview, the Microsoft Perception Reduce exposure risk playbook uses the [Risk Reduction Agent](https://learn.microsoft.com/en-us/security/agentic-security/risk-reduction-agent) to consider exploitability, reachability, and asset criticality alongside the organization’s environment, then proposes an actionable plan. If patching is the right path, the [Vulnerability Remediation Agent](https://learn.microsoft.com/en-us/intune/copilot/agents/manage-vulnerability-remediation-agent?tabs=overview) in Microsoft Intune can use that context and priority to build a specific, actionable plan grounded in the organization’s device state [for IT to review and approve](https://aka.ms/PerceptionforIT). If a patch cannot be deployed immediately, the playbook can instead propose a tailored, temporary shielding plan for approval. This helps security and IT move from a prioritized finding to a coordinated response while retaining control over changes to affected systems. Learn how agents and playbooks in Microsoft Perception can help teams move from identifying exposure to planning, approving, and validating risk-reduction actions: [read the announcement](https://techcommunity.microsoft.com/blog/securityexposuremanagement/introducing-new-exposure-management-capabilities-in-microsoft-perception/4569977).

**Give developers the evidence to find and fix exploitable code**

[Codename MDASH](https://www.microsoft.com/en-us/security/blog/2026/05/12/defense-at-ai-speed-microsofts-new-multi-model-agentic-security-system-tops-leading-industry-benchmark/#codename-mdash-microsoft-security-s-new-multi-model-agentic-scanning-harness), available in preview for eligible organizations, uses agent-assisted scanning to analyze supported code and identify potential security findings. It can correlate related findings and, in supported scenarios, attempt to reproduce a weakness with a triggering input so developers have additional evidence to evaluate and prioritize remediation. The Protect web app playbook can use MDASH findings with the [Web App Pen Test Agent](https://learn.microsoft.com/en-us/security/agentic-security/web-app-pen-test-agent), in preview, to test weaknesses against a running application. The Run web pen test playbook supports broader, authorized testing without starting from a code finding.

<br />

Explore this interactive demo to see Microsoft Defender in action.

## Protect vulnerable systems and local agents with Microsoft Defender

**The foundation for agentic security**

The [integrated SOC in Microsoft Defender](https://www.microsoft.com/en-us/security/business/solutions/integrated-security-operations-center) brings security information and event management (SIEM) and threat protection together to provide the foundation for the agentic security operations center (SOC). It gives people and agents shared context and the ability to see, understand, and act across the environment, so the security stack works as one system. Its core capabilities including case management, playbooks, workbooks, user and entity behavior analytics (UEBA), workspace creation, and third-party data ingestion are generally available.

An expanded set of SIEM capabilities, including 90 days of built-in Defender data retention are in preview for eligible Defender customers. Existing [Microsoft Sentinel](https://www.microsoft.com/en-us/security/business/siem-and-xdr/microsoft-sentinel-siem) customers can also opt in to ISOC.

[Learn more about ISOC](https://techcommunity.microsoft.com/blog/microsoftthreatprotectionblog/ignite-2026-whats-new-in-microsoft-defender--sentinel/4569975)

![A browser screenshot of a Defender dashboard, including Secure score, threats that require action, and the number of users at risk. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5157d4d132ea9cfe.webp)

Figure 5: Integrated SOC experience in Microsoft Defender.

**Shield vulnerabilities adversaries could exploit during an attack**

Attackers may exploit some vulnerabilities before organizations can fully deploy a patch. Vulnerability shielding, in preview, applies targeted, temporary protections to supported vulnerable systems while teams work toward permanent remediation. During a supported active-attack scenario, Microsoft Defender attack disruption can apply shielding actions based on available organizational, threat, and exploit signals. [Vulnerability shielding](https://aka.ms/vulnerabilityshielding) is not a replacement for patching, but an additional layer of temporary protection while teams work toward patching.

**Inspect local AI agent activity before malicious instructions take effect**

Local AI agents can read files, call tools, and act with a person’s access. If an agent encounters malicious instructions hidden in content it reads, those instructions can influence its next action. Microsoft Defender inspects local AI agent activity for such threats. Administrators can select Audit or Block mode to investigate detected activity or attempt to block supported malicious instructions and risky actions before the affected action is completed.

Local AI agent runtime protection on Windows is generally available for supported agents. Customers should consult current product documentation for the supported agent list, technical requirements, regional availability, and applicable licensing.

Read more about [vulnerability shielding](https://aka.ms/vulnerabilityshielding) and [local AI agent protection](https://aka.ms/Ignite2026/AgentSecurity).

## Turn device findings into policy with Microsoft Intune

**Make an unapproved local agent a device-compliance decision**

Discovering an AI agent on a managed device should lead to a clear policy decision. Now in public preview, Microsoft Intune can use its [app inventory](https://learn.microsoft.com/intune/app-management/deployment/enhanced-app-inventory) and Microsoft Agent 365 to discover local agents, apply software compliance policy to mark devices running specific unapproved agents noncompliant such that Microsoft Entra Conditional Access policies can restrict those devices from company data. For an endpoint administrator, the sequence is concrete: identify the agent, determine whether it is approved, apply policy that affects compliance, and guide employees back to a compliant state. Read our guide to governing [local AI agents on the endpoint](https://aka.ms/localaimanagement).

For approved agents detected by Defender, Intune policies can also define boundaries on files and network access through Microsoft Execution Containers (MXC). Learn more about MXC and [building Windows for AI work](https://blogs.windows.com/windowsexperience/2026/11/17/microsoft-ignite-2026-building-windows-for-the-next-era-of-work/).

**Assess Windows devices against Center for Internet Security (CIS) standards**

Intune’s CIS audit support for Windows devices is intended to give administrators an assessment of device compliance against security standards without a separate auditing tool.[2](#fn:2) The capability requires Advanced Analytics, which is included in Microsoft 365 E3, E5, and E7. Now available in preview for commercial customers in addition to Microsoft 365 Government Community Cloud High (GCC High) and Department of Defense (DoD), endpoint teams preparing their audit work can use those assessments to see which managed Windows devices need attention rather than collecting the same information in a separate process. Learn more about [CIS](https://learn.microsoft.com/en-us/intune/device-security/security-baselines/cis-audit-baseline) and [Security Technical Implementation Guides (STIGs](https://learn.microsoft.com/en-us/intune/device-security/security-baselines/stig-audit-baseline)) published by the Defense Information Systems Agency (DISA) audit baselines.

**Explore your device estate and prioritize remediation work**

Endpoint administrators often start with a question about a device estate rather than a predefined report. Perception allows them to have a conversational chat using natural language to examine Intune data and security recommendations, analyze the results, and create reusable reports. The [Vulnerability Remediation Agent](https://learn.microsoft.com/en-us/intune/copilot/agents/vulnerability-remediation-agent) addresses a different step: identifying Common Vulnerabilities and Exposures (CVEs) based on signals from Defender across managed devices, prioritizing the devices that need action, and helping coordinate remediation. These are private preview Perception workstreams, not generally available Intune features. [Read about how Perception helps IT drive outcomes and scale](https://aka.ms/PerceptionforIT).

[Learn more about Microsoft Intune updates](https://aka.ms/IntuneatIgnite)

## Govern agent access and tenant configuration with Microsoft Entra

**Give a discovered agent an identity distinct from its user**

An administrator needs to distinguish an agent’s activity from the activity of the person using it. In preview, [Microsoft Entra Agent ID](https://learn.microsoft.com/en-us/entra/agent-id/) can be assigned to discovered local agents, starting with GitHub Copilot CLI and Claude Code. That distinction gives identity teams a more precise account of which agent is requesting access, rather than attributing every action to the human account alone.

**Control which tools an agent can reach**

An agent’s connection to a tool is another access decision. [Microsoft Entra Global Secure Access’ MCP firewall](https://learn.microsoft.com/en-us/entra/global-secure-access/how-to-configure-mcp-firewall), in preview, controls access to Model Context Protocol (MCP) servers, tools, resources, prompts, protocols, and transports. It gives administrators a way to specify what an agent may reach instead of treating every accessible tool as implicitly permitted. This tool-access control is distinct from assigning an agent an identity.

**Keep identity and security settings consistent across tenants**

When an organization manages multiple tenants, inconsistent configuration can be hard to find and correct. [Entra resource policy](https://learn.microsoft.com/en-us/entra/id-governance/tenant-governance/resource-policy-overview) and [Cross-tenant configuration management](https://learn.microsoft.com/en-us/entra/id-governance/tenant-governance/configuration-management) in Microsoft Entra Tenant Governance are in preview. They provide a central experience to deploy, monitor, and manage supported identity and security resource configurations across participating tenants.

**Prepare to recover after an accidental identity change**

Organizations with demanding recoverability requirements need options when an accidental change or security incident disrupts identity operations. [Microsoft Entra Backup and Recovery Premium](https://learn.microsoft.com/en-us/entra/backup/backup-recovery-plans) is in preview and is designed to provide supported identity backup and recovery capabilities, including a stated 30-day retention period and integration with Microsoft 365 Backup. Organizations should evaluate the preview capabilities against their specific recovery and regulatory requirements.

[Explore Microsoft Entra updates](https://aka.ms/ignite/entra)

## Stay in the Loop

Security teams need a clear account of what is changing across the portfolio and where those changes can strengthen their operations. In the Loop brings together the latest Microsoft Security updates and their implications for your security strategy. [Explore earlier editions](https://www.microsoft.com/en-us/security/blog/tag/in-the-loop/) and check back for the next drop

Get early access to the latest news and updates, directly from Microsoft’s experts at [Microsoft’s RSAC Pre-Day](https://events.microsoft.com/flow/ms/msrsac/landingpage/page/landingPage?utm_source=blog&utm_medium=secondary-cta&utm_campaign=general&utm_content=in-the-loop-dec), April 4, 2027, in San Francisco.

To learn more about Microsoft Security solutions, visit our [website.](https://www.microsoft.com/en-us/security/business) Bookmark the [Security blog](https://www.microsoft.com/security/blog/) to keep up with our expert coverage on security matters. Also, follow us on LinkedIn ([Microsoft Security](https://www.linkedin.com/showcase/microsoft-security/)) and X ([@MSFTSecurity](https://twitter.com/@MSFTSecurity)) for the latest news and updates on cybersecurity.

1.  Based on Microsoft’s analysis of approximately 8 million alerts generated across Microsoft Defender workloads (identity, endpoint, email and collaboration, cloud apps, and cloud security), covering the highest-prevalence SOC-actionable alerts of low-to-high severity. Approximately 80% of alert volume was determined to be within Triage Agent coverage. This percentage represents aggregate coverage across the analyzed population and is not a guaranteed triage rate for an individual customer.[↩](#fnref:1 "return to article")
    
2.  Assessments do not establish certification or guarantee compliance.
    
    The post [What’s new in Microsoft Security: December 2026](https://www.microsoft.com/en-us/security/blog/2026/12/03/whats-new-in-microsoft-security-december-2026/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog) [↩](#fnref:2 "return to article")
