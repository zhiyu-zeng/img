---
title: "Turning threat intelligence into action: Strengthening defenses against emerging AI-powered attacks"
source: https://www.microsoft.com/en-us/security/blog/2026/12/30/turning-threat-intelligence-into-action-strengthening-defenses-against-emerging-ai-powered-attacks/
source_host: www.microsoft.com
clip_date: 2026-12-31T05:23:08+08:00
trace_id: 1e8695fc-c501-44db-97a6-2fdaa6348c57
content_hash: e11a17ad54f1a8bf1c7634f2a6cc3e4685d74b193cb50904020b9a42635bdf52
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44675244-d011-81c6-9c23-c76a6e579199
ioc:
  cves:
    - CVE-2026-143945
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Agentic offensive frameworks (AOFs) are influencing the speed and cost of cyberattacks. Building on our [December 11, 2026, customer guidance](https://www.microsoft.com/en-us/security/blog/2026/12/11/beyond-patching-protecting-your-business-against-ai-enabled-attacks-like-artex) and the new agentic defenses we [introduced on December 21, 2026](https://www.microsoft.com/en-us/security/blog/2026/12/21/meeting-the-pace-of-ai-powered-attacks-new-agentic-defenses-against-artex), this post shows how Microsoft Perception and Microsoft Defender apply to the threats Microsoft Threat Intelligence reported last week.

Each section helps security teams answer three questions: Am I exposed? Have I been compromised? How do I remove the attacker and help prevent their return?

[Get started with the Microsoft Perception trial](https://sip.security.microsoft.com/perception/chat?tid=72f988bf-86f1-41af-91ab-2d7cd011db47)

## What we’re seeing

****Abuse of trusted application** **integrations.**** Since December 18, 2026, Microsoft Defender Experts have investigated a campaign in which Storm-3429 signed in to Microsoft Entra ID tenants as Ivanti IT Service Management (ITSM) integrations, using credentials stored in Ivanti ITSM. Ivanti has confirmed that a database holding those credentials was accessed. In affected tenants, the actor mapped users and applications through Microsoft Graph and, in some, searched mailboxes for credentials and added credentials to other applications. Microsoft assesses that the actor used an AOF to automate the activity. Because these integrations are registered in each organization’s own tenant, organizations can act directly to contain them. Read the [Storm-3429 research](https://www.microsoft.com/en-us/security/blog/2026/12/22/storm-3429-aofs-targets-ivanti-integration-credentials-microsoft-graph-reconnaissance-mailbox-access/) and [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US).

**A critical Node.js vulnerability.** On December 17, the Node.js project disclosed CVE-2026-143945, which affects how Node.js 26 parses JSON. Public proof-of-concept code can crash a vulnerable application, and under specific conditions the flaw can allow code to run on the server. Customers who installed Node.js 26.15.0 still need to upgrade to version 26.15.1 or later. As of December 30, 2026, Microsoft has not observed exploitation or related customer compromise, and we assess denial of service as the more immediate risk. Read our [Node.js research](https://www.microsoft.com/en-us/security/blog/2026/12/22/defending-against-critical-json-parse-vulnerability-node-js/).

**What attackers’ own conversations reveal.** Our December 23, 2026, research provided a rare look into how attackers use agentic offensive frameworks, revealing both the limitations of AI agents and the economics driving their adoption. In one case, we estimated that an attacker incurred just $30 in AI inference costs over five days while targeting financial institutions around the world. These findings suggest that relatively low operating costs could enable some attackers to operate at greater scale. Read [Behind the prompts](https://www.microsoft.com/en-us/security/blog/2026/12/23/behind-the-prompts-what-agentic-attackers-own-conversations-reveal/).

[Microsoft Perception](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system) and [Microsoft Defender](https://www.microsoft.com/en-us/security/business/microsoft-defender) help security teams put this intelligence to work by assessing exposure, investigating potential compromise, prioritizing remediation, and reducing the risk of future attacks.

## Applying Microsoft Perception and Microsoft Defender to this week’s threats at a glance

-   **Determine organizational impact:** Investigate whether Storm-3429 has impacted your organization using the Hunt for a threat playbook in Perception that runs the Threat Intelligence Agent and Threat Hunting Agent, now in preview.
-   **Accelerate investigation and containment:** Enable automatic triggers for the Triage alert and Investigate attack playbooks in Perception to validate findings and scope compromise as supported alerts and incidents emerge. Use attack disruption in Defender to contain active attacks.
-   **Remediate compromised application identities:** Help enable targeted, evidence-backed remediation using the Remediate incident playbook in Perception that runs the Incident Remediation Agent, starting with service principal compromise.
-   **Identify and reduce vulnerability exposure:** Find and prioritize vulnerable Node.js runtimes using the Protect against a threat and Identify attack paths playbooks, alongside vulnerability management in Defender.

## Putting these capabilities to work

### 1\. Determine whether Storm-3429 reached your tenant

Storm-3429 rotated through cloud-hosted addresses, so searching for known IP addresses alone can miss its activity. Security teams also need to look for the pattern the campaign leaves behind: application sign-ins followed by broad Microsoft Graph reconnaissance, mailbox searches for credential terms, and new credentials added to applications by another application.

The **Hunt for a threat** playbook in Perception coordinates the Threat Intelligence Agent and the Threat Hunting Agent to turn threat intelligence into targeted hunts across your available security telemetry. Select the Storm-3429 research or threat analytics report to run the playbook and generate an impact assessment that distinguishes four outcomes: impacted, suspected, no evidence of impact, or insufficient information. Teams also receive supporting hunting queries and a view of telemetry gaps, so they can see where the evidence is thin.

To conduct a targeted hunt using their own queries and investigation workflows, security teams can use Microsoft Defender’s built-in detections and advanced hunting capabilities. Start by identifying every application whose name or purpose relates to Ivanti, and every application whose credentials were stored in Ivanti ITSM. Microsoft Defender also alerts on failed service principal sign-ins across multiple applications from a suspicious IP address, and on suspicious service principal sign-ins from threat-associated IP addresses. Because the absence of an alert does not rule out this activity, run the advanced hunting queries in our Storm-3429 research as well, and export the sign-in logs you need (kept for 7 days with Entra ID Free and 30 days with P1 or P2) without delaying containment.

### 2\. Accelerate investigation and determine the scope of compromise

When hunting or detections surface evidence of potential compromise, security teams need to quickly validate findings, establish the full scope of attacker activity, and identify affected assets to inform targeted remediation. Automated attacks may move quickly from initial access to impact, making it important to investigate potentials threats promptly.

Enable automatic triggers for the **Triage alert** and **Investigate attack** playbooks so workflows can begin as supported alerts and incidents emerge. The Triage Agent provides evidence-based assessments and helps identify potential false positives. The Attack Investigation Agent correlates evidence across available signals to help reconstruct the attack timeline, identify affected assets, and recommend response actions for analyst review.

-   **Contain attacks in progress with Microsoft Defender attack disruption** capabilities, which can help automatically contain active attacks in supported scenarios, subject to applicable requirements and configurations. Ensure automatic remediation is enabled and review exclusions for critical devices and identities. Now available in preview.
-   Attack disruption contains compromised application identities (service principals) associated with ARTEX to help limit the attacker’s ability to misuse identities to access sensitive resources and move laterally across the environment. [Learn more](https://review.learn.microsoft.com/en-us/defender-xdr/autoad-results?branch=main).

### 3\. Remove persistent access from compromised applications

Once the scope of compromise is understood, take targeted remediation actions to help remove identified attacker access and reduce the risk of subsequent unauthorized access. Containing a compromised application does not necessarily remove the attacker. In this campaign, the actor added client secrets and certificates to other applications and service principals, not only to the Ivanti integrations, and later signed in with them. Rotating only the original secret may leave those added credentials in place.

The **Remediate incident** playbook in Perception, powered by the Incident Remediation Agent, helps extend the workflow from investigation to targeted remediation, starting with service principal compromise. It analyzes evidence of service principal compromise in Defender, recommends targeted remediation actions, and prepares supported actions for execution upon approval. Security teams maintain control over supported changes to their environment.

To fully evict the attacker and prevent renewed access, extend remediation beyond service principal recovery to address unauthorized client secrets, certificates, and other forms of persistence. Disable sign-in for affected service principals rather than deleting them, to preserve their configuration and evidence. Review Microsoft Entra audit logs from December 17, 2026, onward for unauthorized credentials, owners, role assignments, and consent grants. Rotate credentials found in potentially accessed mailboxes and follow Ivanti’s guidance for credentials stored in Ivanti ITSM.

To reduce the risk and impact of future compromises, use the Assess identity risks playbook in Perception to identify identity-related exposures and prioritize security improvements. Remove unnecessary integration permissions and use Conditional Access for workload identities to limit where single-tenant applications can sign in from.

### 4\. Find and prioritize vulnerable Node.js runtimes

Node.js often runs in more places than an inventory shows: servers, container images, developer workstations, build pipelines, managed cloud services, and products that bundle their own runtime. The challenge is identifying vulnerable installations and prioritizing those most exposed to attackers.

Upgrade to Node.js 26.15.1 or 27.0.0-alpha.0.4.0 or later, prioritizing internet-facing applications that accept untrusted JSON. Restart affected processes, rebuild containers using patched base images, and verify running versions. Until upgrades are complete, restrict inbound access. Reverse proxies and web application firewalls provide additional protection but do not replace patching.

Vulnerability management in Microsoft Defender can help identify supported devices and container images running affected Node.js versions, and the hunting queries in our Node.js research list internet-facing devices first, based on available inventory and telemetry.

Run the **Protect against a threat** playbook in Perception using the CVE-2026-143945 threat analytics report to identify relevant exposures, assess detection coverage, and prioritize remediation. Focus first on internet-facing applications that accept untrusted JSON, particularly those supporting business-critical services. Apply the same approach using Storm-3429 threat intelligence to strengthen detection coverage for suspicious application authentication, reconnaissance, and unauthorized application credential changes.

Run the **Identify attack paths** playbook in Perception on Azure subscriptions hosting critical applications. The Recon Agent helps identify how an attacker could reach sensitive data, privileged identities, or other critical resources from compromised workloads, and recommends which attack paths to close.

Use the **Reduce exposure risk** playbook in Perception to plan vulnerability remediation and apply temporary vulnerability shielding to reduce the risk of exploitation while patches are deployed. (Note: vulnerability shielding for this scenario will be available starting December 31, 2026.)

![A flow chart showing how threat intelligence turns into prioritized action. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/080e5fa453d7b2a6.webp)

A flow chart showing how threat intelligence turns into prioritized action.

## Take action to defend against AI-powered attacks

-   **Apply patches and mitigations.** Apply security updates as soon as possible, prioritizing internet-facing and business-critical systems, and use recommended mitigations where immediate patching is not possible. For runtimes such as Node.js, confirm that running processes use the updated version, not only that the update is installed.
-   **Strengthen application identity hygiene.** Inventory the applications whose credentials you share with third-party services, grant each only the permissions it needs, and remove applications you no longer use. Where integrations support it, move away from stored client secrets and shorten credential lifetimes. Turn on Microsoft Graph activity logs now, so the evidence is there if you need to investigate. Additional guidance on application and identity hygiene is available at [Microsoft Secure Now](https://aka.ms/securenow).
-   **Put agentic security to work with Microsoft Perception.** Use ready-to-use playbooks with coordinated agents directly in Microsoft Defender. Eligible Microsoft 365 E7 and E5 commercial customers new to Perception can get a 30-day trial with up to $6,000 USD in usage when they sign up by January 31, 2027.\* [Activate the trial](https://sip.security.microsoft.com/perception/chat?tid=72f988bf-86f1-41af-91ab-2d7cd011db47).

The attacks driven by the actor we track as Storm-3429 offer another example of why containing an attack is not enough if unauthorized access remains. On the other hand, the Node.js vulnerability illustrates the opportunity to reduce exposure if exploitation occurs. In both cases, security teams should verify that the actions they have taken address the identified risks.

As attackers accelerate their operations, security teams should continuously incorporate the latest threat intelligence into their protection, detection, and response efforts. Microsoft will continue to share emerging threat intelligence and actionable guidance as our research teams uncover new activity and insights.

To learn more about Microsoft Security solutions, visit our  [website.](https://www.microsoft.com/en-us/security/business) Bookmark the  [Security blog](https://www.microsoft.com/security/blog/)  to keep up with our expert coverage on security matters. Also, follow us on LinkedIn ([Microsoft Security](https://www.linkedin.com/showcase/microsoft-security/)) and X ([@MSFTSecurity](https://twitter.com/@MSFTSecurity)) for the latest news and updates on cybersecurity.

* * *

*\** *Qualifying customers can activate their trial through MCA-E, Enterprise Agreement, CSP, and Web Direct channels. The 30-day trial period begins when you set up Perception under the trial offer. If usage exceeds $6,000 USD during the 30-day trial period, the additional usage will be charged to your selected pay-as-you-go or AI Flex plan at the applicable rates. After the 30-day trial period ends, all additional usage will be charged to your selected plan at the applicable rates. Sign up requires security administrator access to the Microsoft Defender portal, and URBAC enabled.*

The post [Turning threat intelligence into action: Strengthening defenses against emerging AI-powered attacks](https://www.microsoft.com/en-us/security/blog/2026/12/30/turning-threat-intelligence-into-action-strengthening-defenses-against-emerging-ai-powered-attacks/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
