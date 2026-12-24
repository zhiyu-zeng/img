---
title: ARTEX Has Called In Your Access Debt
source: https://www.crowdstrike.com/en-us/blog/artex-has-called-in-your-access-debt/
source_host: www.crowdstrike.com
clip_date: 2026-12-24T14:36:17+08:00
trace_id: a3fdbe60-87d3-4961-86e6-f1cddbc828c3
content_hash: b7a408db1d96f0dd2ca524f722fcf2c1069033e6b48d3a3833c0f910dd8cc5bc
status: synced
tags: []
series: null
feed_source: CrowdStrike Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44075244-d011-818f-9088-f40dbaa9e02f
ioc: null
---

Over time, every conventional access management program builds access debt: excess permissions that slowly accumulate. This debt accumulates across human and machine identities; for example, an engineer who left the company but still has production admin rights, or a service account that still has an admin role following a migration three years ago.

Access debt is often invisible until a credential is compromised. At that point, everything the identity could reach becomes everything the attacker can reach. While this has long presented a risk to organizations, the acceleration of AI-driven attacks is increasing the urgency to pay down the debt by managing old accounts and restricting permissions across the business.

ARTEX is an open-source, multi-agent AI penetration testing framework that enables adversaries to find and exploit identity weaknesses at unprecedented speed and scale. ARTEX-driven intrusions rely on known techniques such as application exploitation, credential theft, password spraying, and abuse of trusted applications. Organizations’ accumulated access debt can now be collected at machine speed and used against hundreds of targets at once.

If AI has made every standing privilege cheap to find and cheap to exploit, then the durable response to access debt is to stop having standing privileges. Rapidly moving to a zero standing privilege (ZSP) architecture is a requirement for defending against ARTEX-class attacks.

The numbers from the past few months are stark. CrowdStrike observed a [91-fold increase](https://www.crowdstrike.com/en-us/blog/rise-of-artex-how-security-leaders-must-respond/) in AI-assisted intrusions between July and November 2026. VAPOR PANDA used ARTEX specifically to [target roughly 290 organizations](https://www.crowdstrike.com/en-us/blog/new-details-vapor-panda-global-artex-campaign/) in nearly 60 countries and territories, with a single operator likely steering agents through about 200 short prompts at an estimated model cost of a few thousand dollars.

Human accounts are a primary target in agentic offensive framework attacks. [VAPOR PANDA conducted](https://www.crowdstrike.com/en-us/blog/vapor-panda-uses-artex-to-scale-global-campaign/) follow-on credential spraying at nine compromised organizations and password spraying against at least 12 more, including U.S. think tanks and European government entities. CrowdStrike Incident Response has seen [recurring abuse of](https://www.crowdstrike.com/en-us/resources/white-papers/artex-agentic-cyberattacks/) password-reset, self-signup, and account-recovery flows in intrusions using agentic frameworks. In one case, an adversary replayed a user's session token after a vishing call, enumerated the user's cloud storage, and tried to export the data with a likely LLM-built script.

An [FBI FLASH Alert on ARTEX](https://www.ic3.gov/CSA/2026/261113.pdf) lists the access ARTEX agents have been observed taking advantage of: hardcoded administrator passwords in JavaScript bundles, leaked credentials, stolen VPN configurations, and compromised vendor credentials used in trusted business-to-business connections. The alert states some intrusions progress from initial targeting to privileged access in under three hours.

Most defenses against credential abuse focus on making credentials harder to steal: phishing-resistant multifactor authentication (MFA), secrets scanning, vaulting. But CrowdStrike’s research into ARTEX and other AI-assisted intrusions has shown agents are skilled at finding credentials, meaning organizations must limit their access lest they fall into the wrong hands.

Rather than asking “Can an attacker steal a credential?” zero standing privilege (ZSP) asks "what is that credential worth to them?" In a ZSP architecture, identities hold no privileged access by default. Access is granted just in time, scoped to the specific resources and actions a task requires, justified by context (such as an approved ticket, on-call assignment, and healthy device), and automatically removed when the context changes. A stolen credential still lets an attacker authenticate but no longer carries unfettered access to critical systems.

ZSP also stops access debt from accruing. Instead of thousands of static grants that each have to be provisioned, reviewed, and eventually revoked, access is expressed as a small number of contextual policies, such as "on-call site reliability engineers assigned to an open, approved incident may modify production infrastructure for that incident." When the incident closes or the shift ends, access ends. There is no grant left behind. At one large enterprise customer, CrowdStrike replaced tens of thousands of static role assignments with a handful of contextual policies, and achieved zero standing privileges across over 150 cloud accounts.

This is important in defending against adversaries using AI agents. An agent's advantage is breadth and speed: It maps everything a credential can reach and immediately pursues every open path. When the credential reaches almost nothing on its own, and every elevation requires a new context-backed authorization decision, the agent's breadth works against it. It must request access it cannot justify, from a policy engine that can see it is not on call, has no open case, and is coming from an unmanaged host. That request is a high-confidence signal.

Access must be continuously evaluated. Just-in-time access that is granted once and then trusted for its full duration simply moves the standing privilege into a shorter window. CrowdStrike Incident Response has observed adversaries begin notable data exfiltration [within 12 minutes of initial access](https://www.crowdstrike.com/en-us/resources/white-papers/artex-agentic-cyberattacks/). In separate research, CrowdStrike observed an AI agent move laterally and harvest domain controller credentials in about 20 minutes. Against that, even a short window is plenty.

This is the [continuous authorization conundrum](https://www.crowdstrike.com/en-us/blog/solving-the-continuous-authorization-conundrum/). Zero Trust demands every access be evaluated at the time of access, but the data needed to make that decision is spread across the IdP, XDR, MDM, ticketing system, HR system, and on-call schedule. ZSP is only as good as its ability to notice the justification for an elevation has gone away and to act on it everywhere the access is live.

The answer is the same pattern: Deliver changes asynchronously and reliably to every enforcement point, and evaluate each request on locally available data. Open standards make this practical across vendors. The OpenID [Shared Signals Framework](https://openid.net/specs/openid-sharedsignals-framework-1_0-final.html) (SSF) and the [Continuous Access Evaluation Profile](https://openid.net/specs/openid-caep-1_0-final.html) (CAEP) let an XDR that detects a compromised host, or an IdP that sees a credential change, signal every relying service in near real time to revoke sessions or reduce access. When an ARTEX agent replays a stolen session token, the question is whether the services honoring that token have already heard the session should be dead.

Put together, the architecture needed has three properties: no access exists until it is justified, access is continuously re-evaluated against live context, and revocation propagates at machine speed across organizational boundaries.

ZSP is not a complete defense against ARTEX, and claiming otherwise would undermine the case for it. CrowdStrike's [preliminary incident response findings](https://www.crowdstrike.com/en-us/blog/rise-of-artex-how-security-leaders-must-respond/) show that most agentic-framework intrusions began at the application layer: vulnerable software, exposed admin consoles, or injection flaws, none of which are patched by ZSP.

However, ZSP can significantly limit an adversary’s actions from an initial foothold. Exposure management, EDR coverage, egress control, and application hardening help prevent and disrupt agentic attacks. ZSP and continuous authorization determine how far they get once they do. This can significantly reduce the impact of a compromise.

The economics of these attacks will only worsen. Model costs are falling, frameworks are proliferating, and every item of access debt in your environment is being tested continuously by someone. Like any debt, it is cheapest to pay down before it is collected.

Moving rapidly does not mean moving everything at once, and it does not have to happen in a single leap. The path runs from standing access, through manual just-in-time access (request, approve, expire), to event-driven just-in-time access that is granted and removed automatically as business needs start and end, and finally to session-bound access, where each session is authorized against real-time context and nothing persists afterward. Each step shrinks the window during which a compromised identity is worth something to an attacker.

Start with control-plane identities: the human, non-human, and agent identities that can grant access to, or change, other identities and infrastructure. Eliminate standing access to identity provider administration, cloud IAM, credential and app registration, CI/CD, and secrets stores first, whether that access is held by administrators, engineers, or service accounts. In parallel, go after the human business-user access that reaches your most sensitive data, in systems like CRM, support, and data platforms. Then extend outward to remaining cloud workloads and SaaS administration. Along the way, wire your detection systems to your enforcement points using SSF and CAEP so a detection actually changes access, everywhere, in seconds. CISA's [guidance on agentic offensive frameworks](https://www.cisa.gov/news-events/alerts/2026/11/30/defending-against-malicious-use-agentic-offensive-frameworks) points the same way, calling on organizations to apply the principle of least privilege alongside reducing exposure.

CrowdStrike lets organizations eliminate standing privileges for administrators, developers, business users, and service accounts alike, grant just-in-time access to specific actions and resources, evaluate access continuously against identity, device, threat, and business context, and revoke privileges automatically when risk rises or a task ends, across cloud infrastructure and SaaS applications such as GitHub and Salesforce.

CrowdStrike has [integrated SGNL's continuous access technology](https://www.crowdstrike.com/en-us/blog/crowdstrike-integrates-sgnl-into-falcon/) into the CrowdStrike Falcon platform, delivering Continuous Identity within [CrowdStrike Falcon Next-Gen Identity Security](https://www.crowdstrike.com/en-us/platform/next-gen-identity-security/). The upcoming CrowdStrike Agentic Identity Provider, part of Falcon Next-Gen Identity Security, extends this model to AI agents, replacing persistent agent credentials with short-lived, task-specific access. Because Falcon combines this authorization engine with endpoint, identity, and cloud telemetry, as well as adversary intelligence, a detection on a host can become a revocation of access in near real time.

AI did not create new categories of access risk. It dramatically reduced the cost of exploiting existing risk. Every entitlement an employee accumulated, every standing privilege, every unrotated key, every over-scoped service principal was always a liability, and the static, review-driven model of access management continued to produce them. ARTEX has made that debt an immediate one. The organizations that come through the agentic era intact will be the ones that stop asking how to protect their standing access, and start asking why they have any.

**Forward-Looking Statements**

*This blog includes discussion of unreleased services or features. Any unreleased services or features referenced here are still in development and subject to change. Customers should make their purchase decisions based upon features that are currently available.*

[](https://www.linkedin.com/shareArticle)[](https://twitter.com/share)

* * *

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/c236ed1bf000bfb3.png)

## CrowdStrike 2026 Global Threat Report

AI threats have reached a critical turning point. Access the definitive look at the cyber threat landscape.

[Download](https://www.crowdstrike.com/en-us/global-threat-report/)
