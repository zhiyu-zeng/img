---
title: "Meeting the pace of AI-powered attacks: New agentic defenses against ARTEX"
source: https://www.microsoft.com/en-us/security/blog/2026/12/21/meeting-the-pace-of-ai-powered-attacks-new-agentic-defenses-against-artex/
source_host: www.microsoft.com
clip_date: 2026-12-22T12:17:02+08:00
trace_id: bc93631a-a4ef-4cee-af9f-cd2963f50daf
content_hash: 50c5ba0dd96b7bb2e32fbb46392dcc4d8eb8cde84efb1b980f6a86578b75aa15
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
notion_page_id: 43e75244-d011-8116-9d3c-ffd502c86b73
ioc: null
---

Agentic offensive frameworks (AOFs) such as ARTEX are changing the speed, scale, and sophistication of cyberattacks. By using AI agents to automate portions of complex attack workflows and adapt their approaches, these frameworks can lower the technical barriers to executing attacks and help threat actors pursue multiple objectives simultaneously at unprecedented pace.

Last week we shared insight into a [specific ARTEX attack pattern and guidance for customers](https://www.microsoft.com/en-us/security/blog/2026/12/11/beyond-patching-protecting-your-business-against-ai-enabled-attacks-like-artex/?utm_source=chatgpt.com). This week, we share new insights into ARTEX-related activity and highlight how new capabilities in [Microsoft Perception](https://www.microsoft.com/en-us/security/business/microsoft-perception-agentic-system), alongside existing protections in [Microsoft Defender](https://www.microsoft.com/en-us/security/business/microsoft-defender), can help security teams identify exploitable weaknesses, uncover evidence of compromise, and take targeted action to address attacker persistence at machine speed.

## What we’re seeing

Microsoft Threat Intelligence continues to observe both nation-state actors and cybercriminals using ARTEX and other AOFs to accelerate malicious activity. While these actors vary in technical sophistication, AOFs enable attackers to operate at greater scale, and can lower the barrier to entry for less-sophisticated threat actors.

Between October 1, 2026, and December 21, 2026, analysis of internet-facing infrastructure identified 12,551 publicly accessible hosts potentially associated with ARTEX and its variants across 71 countries. These observations reflect the geographic distribution of potentially ARTEX-related hosting infrastructure, not the number of attacks, affected organizations, or the geographic origin of threat actors.

![A map of where ARTEX families are hosted around the world. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a532efff9fe030dc.jpg)

Figure 1. Geographic distribution of observed ARTEX-related hosting infrastructure, October 1, 2026 through December 21, 2026. Source: Microsoft Threat Intelligence.

Microsoft has also observed threat actors using AOFs to rapidly adapt their operations. In a [software supply chain attack investigated in early December](https://www.microsoft.com/en-us/security/blog/2026/12/14/agentic-offensive-framework-used-software-supply-chain-attack-affecting-hundreds/?utm_source=chatgpt.com), Microsoft observed actors repeatedly revise and redistribute credential-collection scripts over a short period. The attack affected a large number of devices across many organizations. Microsoft assesses that an AOF may have been used in the operation, possibly a derivative of ARTEX.

While these frameworks can enable more complex attacks, the underlying techniques are often familiar to defenders. Repeated execution and adaptation can generate observable patterns of activity that help security teams detect and investigate potential compromise, even as individual indicators of compromise (IOCs) change. Microsoft’s existing protections [can help customers respond](https://techcommunity.microsoft.com/blog/microsoftthreatprotectionblog/protect-against-agentic-offensive-frameworks-with-microsoft-defender-and-microso/4583399) to this activity through attack disruption in certain supported scenarios. As threat actors accelerate their operations, security teams need to quickly answer three critical questions: Am I exposed? Have I been compromised? How do I eradicate the attacker and keep them out?

## New capabilities to strengthen defenses against AI-powered attacks

Starting December 22, 2026, we’re expanding Microsoft Perception with new playbooks, agents, and automation capabilities in preview to help security teams strengthen defenses against ARTEX and other AI-powered attacks. Here’s what’s new at a glance, with detailed guidance on putting these capabilities to work below.

### Reduce exposure and strengthen defenses

-   **Validate and address exploitable web application weaknesses**: Two new playbooks, **Run web pen test** and **Protect web app**, use the Web App Pen Test Agent to connect AI-powered pen testing with targeted risk reduction to help reduce opportunities for initial access.

### Proactively hunt for threats and disrupt active attacks

-   **Determine organizational impact**: The new **Hunt for a threat** playbook and **Threat Hunting Agent** uncover evidence of ARTEX-related activity by connecting threat intelligence with organizational security telemetry.

### Accelerate investigation, remediation, and recovery

-   **Reduce time between detection and investigation**: New automatic triggers for the **Triage alert** and **Investigate attack** playbooks initiate workflows as supported alerts and incidents emerge.
-   **Accelerate incident remediation and reduce risk of reintrusion**: The new **Remediate incident** playbook and **Incident Remediation Agent** help accelerate targeted, evidence-backed remediation, starting with service principal compromise.

Eligible Microsoft 365 E7 and E5 customers new to Perception can put these capabilities to work through the [Perception trial](https://security.microsoft.com/perception), subject to eligibility and offer terms.

## Putting new capabilities to work against AI-powered attacks

## 1\. Validate and address exploitable web application weaknesses

Microsoft has observed attackers using ARTEX and other agentic offensive frameworks to target vulnerabilities in certain ASP.NET and IIS deployments. For security teams, identifying vulnerable applications is only the first step. Understanding whether weaknesses are exploitable in deployed applications and which protective actions to prioritize is critical to reducing opportunities for initial access.

Two playbooks in Microsoft Perception help security teams validate and address these risks through AI-powered penetration testing:

-   **Run web pen test**: Identify and validate potentially exploitable vulnerabilities in authorized live web applications. The Web App Pen Test Agent provides evidence-backed findings, severity assessments, and remediation recommendations, helping security teams distinguish potential weaknesses from demonstrated exploitability. Teams can also use findings from codename MDASH to assess whether suspected code weaknesses are exploitable in deployed applications.
-   **Protect web app**: Coordinate the Web App Pen Test Agent and Web App Risk Reduction Agent to translate validated vulnerabilities into targeted remediation plans. The playbook recommends targeted mitigations and longer-term remediation, such as approval-based execution of supported Azure Front Door Web Application Firewall (WAF) policy changes that can be executed upon customer approval to help protect applications while underlying vulnerabilities are addressed.

Security teams define authorized testing boundaries and retain visibility into activity and approval over remediation actions.

For organizations facing threats like ARTEX, connecting exploitability validation with targeted risk reduction can help prioritize the application weaknesses that present demonstrated risk and reduce opportunities for attackers to gain initial access.

![A screenshot of the Protect web app playbook in Microsoft Perception. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/99d1349bd425d705.webp)

Figure 2. The Protect web app playbook in Microsoft Perception coordinates AI-powered penetration testing and prioritized remediation recommendations to help security teams identify and address exploitable web application vulnerabilities.

## 2\. Determine organizational impact

Attackers using agentic offensive frameworks can rapidly adapt their infrastructure, tools, and IOCs. Hunting for known indicators alone may miss related malicious activity. Security teams also need to investigate the underlying patterns of attacker behavior to determine whether their organization has been impacted.

The new **Hunt for a threat** playbook coordinates the Threat Intelligence Agent and the new Threat Hunting Agent to help turn threat intelligence into an evidence-backed assessment of organizational impact.

Starting with a threat intelligence article on ARTEX, the Threat Intelligence Agent identifies relevant threat actors, IOCs, and tactics, techniques, and procedures (TTPs). The Threat Hunting Agent translates this intelligence into targeted hunts across the organization’s available security telemetry, correlating findings to identify activity consistent with the campaign.

Consider Storm-3358, a financially motivated threat cluster using ARTEX to target financial-sector organizations. Rather than searching only for known malicious IP addresses, the playbook investigates behaviors across multiple stages of the campaign, including reconnaissance, exploitation of internet-facing applications, credential attacks, and potential data exfiltration. This can help security teams identify activity consistent with the campaign even when attackers rotate their infrastructure.

The playbook delivers an impact assessment that distinguishes between four outcomes:

-   **Impacted**: Evidence indicates that the organization has been impacted by the threat.
-   **Suspected**: Observed activity suggests potential impact that warrants further investigation.
-   **No evidence of impact**: Available telemetry does not reveal evidence of impact
-   **Insufficient information**: Available evidence or telemetry is insufficient to determine impact.

Security teams also receive a campaign match score, actionable findings, supporting hunting queries, confidence rationale, and identified telemetry gaps. This can provide visibility into how closely observed activity aligns with the ARTEX-related campaign and where further investigation is needed.

Each agent is designed to operate under its own identity with least-privilege permissions, reports its progress, and maintain a record of its activity for review. Analysts can reproduce hunting queries, validate findings, and extend investigations using the supporting evidence.

With this assessment and connecting global threat context with organizational telemetry, security teams can move from awareness of ARTEX-related activity to understanding its potential impact on their own environment, focusing investigation and response efforts on the available evidence.

![Screenshot of a threat playbook in Microsoft Perception.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/098f89a940160614.webp)

Figure 3. The Hunt for a threat playbook in Microsoft Perception coordinates threat intelligence and targeted threat hunting to help security teams uncover evidence of ARTEX-related activity and assess organizational impact.

## 3\. Reduce time between detection and investigation

As attackers use frameworks like ARTEX to accelerate and adapt their operations, delays between detection and investigation create opportunities for further compromise. Security teams need to rapidly assess suspicious activity, establish how far an attack has progressed, and determine which response actions to prioritize.

Automatic triggers in Microsoft Perception help reduce these delays by initiating triage and investigation workflows as supported alerts and incidents emerge:

-   **Triage alert**: Automatically assess suspicious activity, such as alerts associated with ASP.NET and IIS vulnerability exploitation. [The Triage Agent](https://learn.microsoft.com/en-us/security/agentic-security/triage-agent?tabs=email-alerts) provides evidence-backed conclusions, identifies potential false positives, and helps responders prioritize activity that warrants further investigation.
-   **Investigate attack**: Automatically initiate incident investigations based on configured automation rules. For incidents involving potential ARTEX-related activity, the [Attack Investigation Agent](https://learn.microsoft.com/en-us/security/agentic-security/attack-investigation-agent) can correlate evidence across available security signals, to help reconstruct the attack timeline, identify affected assets, assesses the scope of compromise, and recommend response action for analyst review.

Security teams can configure automation to align with their operational requirements while maintaining visibility into agent activity and investigation findings.

By helping reduce the time between detection and investigation, security teams can work to keep pace with AI-powered attacks, understand the extent of compromise, and focus analyst expertise on critical containment and remediation decisions.

![Screenshot of the Investigate attack playbook in Microsoft Perception.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3c52d47c3b68d112.webp)

Figure 4. Automatic triggers for the Investigate attack playbook in Microsoft Perception help security teams reduce the time between detection and investigation by automatically initiating workflows as new incidents emerge.

## 4\. Accelerate incident remediation and reduce risk of reintrusion

Uncovering evidence of ARTEX-related activity and establishing the scope of compromise are critical steps in response. However, containing an attack does not necessarily eliminate an attacker’s access. Compromised credentials, unauthorized permissions, role assignments, and malicious application registrations can provide persistent footholds that enable attackers to regain access.

The new **Remediate incident** playbook, powered by the new Incident Remediation Agent, extends this security workflow from investigation to targeted remediation, starting with service principal compromise. If an investigation into an ARTEX-enabled attack reveals compromised service principals, security teams need to address unauthorized access to applications and organizational resources without unnecessarily disrupting legitimate business operations.

Starting with the incident in Microsoft Defender, the playbook helps security teams:

-   **Analyze compromise**: Examine incident evidence associated with compromised service principals to inform remediation.
-   **Prioritize remediation**: Translate findings into targeted, evidence-backed recommendations to address compromised application identities.
-   **Accelerate response**: Prepare supported remediation actions for execution upon approval, helping reduce the time between identifying compromise and taking action.

Security teams retain control over changes to their environment while the agent automates the time-intensive work of analyzing incident evidence and developing targeted remediation recommendations.

Together, the new **Hunt for a threat** and **Remediate incident** playbooks help security teams move from determining whether ARTEX has impacted their organization to investigating and addressing confirmed compromise. Combined with proactive security testing and automated investigation, these capabilities can help defenders reduce opportunities for initial access, accelerate response, and reduce the risk of reintrusion.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1c7c9e6b20d4e892.webp)

Figure 5. The Remediate incident playbook in Microsoft Perception helps security teams address ARTEX-related service principal compromise through targeted, evidence-backed remediation recommendations to help address attacker persistence and reduce the risk of reintrusion.

## What customers should do and how Microsoft Perception and Defender can help

Defending against ARTEX and other agentic offensive frameworks calls for security teams to continuously work to reduce exploitable weaknesses, hunt for evidence of compromise, disrupt active attacks, and address persistent attacker access.

The recommendations below bring together the new capabilities introduced above with existing Microsoft Perception playbooks and Microsoft Defender protections, organized as a single workflow from exposure to recovery. For detailed protection and mitigation guidance, refer to [our December 11, 2026 blog](https://www.microsoft.com/en-us/security/blog/2026/12/11/critical-asp-net-iis-vulnerabilities-exploitation-mitigation-microsoft-defender-guidance/).

## 1\. Reduce exposure and strengthen defenses

-   **Turn threat intelligence into protection**: Run the [**Protect against a threat**](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks) playbook using ARTEX threat intelligence to assess exposure, develop targeted detections, and prioritize protective actions.
-   **Prioritize remediation based on risk**: Run the [**Plan for posture remediation**](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks) playbook to prioritize vulnerabilities and other exposures targeted by threats like ARTEX across cloud and on-premises assets.
-   **Uncover potential paths to compromise**: Run the [**Identify attack paths** and **Assess identity risks**](https://learn.microsoft.com/en-us/security/agentic-security/operations/exposure-led#recon-agent-operating-card) playbooks to identify how attackers could reach critical assets following initial compromise. [Investigate risky identities](https://learn.microsoft.com/entra/id-protection/howto-identity-protection-investigate-risk) with Microsoft Entra.
-   **Validate and reduce web application risk**: Run the **Run web pen test** and **Protect web app** playbooks to validate exploitable weaknesses in internet-facing applications and prioritize protective actions.
-   **Protect vulnerable assets before patches are applied**: Run the **Reduce exposure risk** playbook to identify vulnerable assets and prioritize patching alongside targeted protections through [vulnerability shielding](https://techcommunity.microsoft.com/blog/microsoftthreatprotectionblog/vulnerability-shielding-protect-the-time-before-the-patch/4572135).

## 2\. Proactively hunt for threats and disrupt active attacks

-   **Determine organizational impact**: Run the new **Hunt for a threat** playbook, using threat intelligence on ARTEX or other emerging threats to help identify potential IOCs and campaign-specific attacker behaviors.
-   **Disrupt attacks in progress**: Ensure Microsoft Defender’s built-in [attack disruption](https://learn.microsoft.com/en-us/defender-xdr/automatic-attack-disruption) capability is on by default to automatically detect and contain active attacks through targeted containment actions on affected assets.

## 3\. Accelerate investigation, remediation, and recovery

-   **Prioritize threats requiring attention**: Run the **Triage alert** playbook to assess alerts associated with ARTEX and ASP.NET and IIS vulnerability exploitation, help identify potential false positives, and help focus responders on credible threats.
-   **Determine the scope of compromise**: Run **Investigate attack** playbook to help reconstruct attack timelines, identify affected assets, and guide response.
-   **Reduce time between detection and investigation**: Configure automatic triggers for the **Triage alert** and **Investigate attack** playbooks to initiate workflows as supported alerts and incidents emerge.
-   **Remediate compromise and reduce risk of reintrusion**: Run the new Remediate incident playbook, to help accelerate targeted, evidence-backed remediation, starting with service principal compromise.

## Take action to defend against AI-powered attacks

-   **Apply patches and mitigations**. Apply security updates as soon as possible, prioritizing actively exploited vulnerabilities and implementing recommended mitigations where immediate patching is not possible.
-   **Strengthen fundamentals to mitigate future risk**. Modernize authentication, improve app and account hygiene, and manage and secure endpoints. Guidance for each of these areas and actions you can take is available at [https://aka.ms/securenow](https://aka.ms/securenow).
-   **Act on the latest threat intelligence**. Stay informed of emerging threats and translate intelligence into targeted protection, detection, and response actions.
-   **Put agentic security to work with Microsoft Perception**. Use ready-to-use playbooks with coordinated agents to strengthen defenses against AI-powered attacks, directly within Microsoft Defender. Eligible Microsoft 365 E7 and E5 commercial customers new to Perception can get a **30-day trial with up to USD $6,000 in usage** when they sign up by January 31, 2027.\* [**Activate the trial today**](https://security.microsoft.com/perception).

Agentic offensive frameworks like ARTEX have changed how fast attackers can move, but not the fundamentals of what they need to succeed. They still need a way in, often leave patterns behind, and still depend on access that defenders can disrupt. That is where security teams can focus their defense. Pairing global threat intelligence with agents that test, hunt, investigate, and remediate alongside analysts helps close the gap between knowing about a threat and acting on it.

We’ll keep sharing what we learn about ARTEX and the broader agentic threat landscape as it evolves, to help defenders stay a step ahead.

*\*Qualifying customers can activate their trial through MCA-E, Enterprise Agreement, CSP, and Web Direct channels.* *The 30-day trial period begins when you set up Perception under the trial offer. If usage exceeds $6,000 USD during the 30-day trial period, the additional usage will be charged to your selected pay-as-you-go or AI Flex plan at the applicable rates. After the 30-day trial period ends, all additional usage will be charged to your selected plan at the applicable rates. Sign up requires security administrator access to the Microsoft Defender portal, and URBAC enabled.*

The post [Meeting the pace of AI-powered attacks: New agentic defenses against ARTEX](https://www.microsoft.com/en-us/security/blog/2026/12/21/meeting-the-pace-of-ai-powered-attacks-new-agentic-defenses-against-artex/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
