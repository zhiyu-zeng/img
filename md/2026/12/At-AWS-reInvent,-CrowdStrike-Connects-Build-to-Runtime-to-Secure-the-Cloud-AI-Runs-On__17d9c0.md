---
title: At AWS re:Invent, CrowdStrike Connects Build to Runtime to Secure the Cloud AI Runs On
source: https://www.crowdstrike.com/en-us/blog/crowdstrike-connects-build-to-runtime-aws-reinvent/
source_host: www.crowdstrike.com
clip_date: 2026-12-04T16:58:04+08:00
trace_id: 69aba7df-fe30-46cc-b713-c7f809103374
content_hash: dbb5c66486da0d2e56f004fbdfaed3fcbeaac04ff31d41cbad92e1de57e596fc
status: synced
tags: []
series: null
feed_source: CrowdStrike Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 42c75244-d011-81e2-b15a-ed079572589f
ioc: null
---

Securing AI requires securing the cloud it runs on. At AWS re:Invent 2026, CrowdStrike is bringing proactive and runtime protection together through the platform to protect both: finding the cloud risks attackers can exploit, stopping attacks as they unfold, and giving teams visibility and control over AI agents running in their environments. This builds on the innovations we debuted at Fal.Con Europe 2026, when we [extended CrowdStrike Falcon](https://www.crowdstrike.com/en-us/blog/falcon-cloud-security-innovations-secure-cloud-ai-runs-on/) [®](https://www.crowdstrike.com/en-us/platform/falcon-guardian-aidr/) [Cloud Security](https://www.crowdstrike.com/en-us/blog/falcon-cloud-security-innovations-secure-cloud-ai-runs-on/) from the software supply chain to real-time multicloud detection and response.

Falcon Cloud Security grounds every risk and detection with intelligence on the 290+ adversaries CrowdStrike tracks, as well as endpoint, identity, and cloud context from the CrowdStrike Falcon® platform. Now, this evidence comes together in a rebuilt Falcon Cloud Security experience to power three advances:

-   **Prioritize and fix cloud risk**: The Cloud Risk Agent and code-to-cloud traceability confirm which risks attackers can exploit and help teams fix them where they start.
-   **Expose cloud attacks in motion**: Correlated cloud detections and agentic investigation connect workload and control-plane activity into one attack story to accelerate response.
-   **Secure the AI agents running in the cloud**: New detections for Amazon Bedrock AgentCore and runtime visibility for custom agents on Amazon EC2 and Amazon EKS extend this protection to AI.

### Investigate Exploitability with the Cloud Risk Agent

The **Cloud Risk Agent**, available in December 2026, works as an AI investigator for each cloud risk. An internet-exposed workload with a critical vulnerability may look urgent, but its real urgency depends on what identity the workload is using, what it can reach, and what is running on it.

The Cloud Risk Agent draws on live runtime and identity evidence from the CrowdStrike Falcon® sensor to analyze risk in the context of a customer’s environment and answer questions practitioners would otherwise work out by hand: Is it exploitable? What is the impact? How urgently must it be fixed? It then returns a verdict, the supporting evidence, and ordered remediation steps, and updates the risk’s prioritization to match. When an analyst wants to take additional steps, such as asking which other workloads share the same role, they can use Charlotte AI to question the assessment without leaving the view.

![Figure 1. Falcon Cloud Security’s Cloud Risk Agent](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a63bbd0dc38c9a97.png) Figure 1. Falcon Cloud Security’s Cloud Risk Agent

### Fix Misconfigurations Where They Start with Code-to-Cloud Traceability

Fixing a misconfiguration in the cloud console fixes it once. If the infrastructure-as-code template that created it stays the same, the next deployment brings the misconfiguration right back. **Code-to-cloud traceability**, available in Q1 2027, connects live cloud resources back to the Terraform templates and modules that manage those resources and links live misconfigurations to the individual configurations behind them. Teams know exactly where to make changes, with no searching and no console fixes that get undone by the next deployment.

Cloud attacks often use valid identities, trusted APIs, and expected workload actions, so each event looks legitimate on its own. At Fal.Con Europe 2026, CrowdStrike extended real-time cloud detection and response to Azure and Kubernetes and introduced AI-based anomaly detection for AWS CloudTrail. New capabilities announced today connect those signals into a single attack story and extend agentic investigations to work on it.

### See a Full Attack with Correlated Cloud Detections

An adversary that compromises a container and then uses its credentials to call cloud APIs leaves evidence in two places: activity on the workload and activity in the cloud control plane. Seeing both sides requires one view of runtime evidence and control-plane detections.

Because the Falcon sensor and cloud control-plane detections run on one platform, **correlated cloud detections**, available in January 2027, combine them into a single detection, enriched with adversary, asset, and risk context.

The investigation graph visualizes the attack chain from workload to control plane so analysts can see how an intrusion progressed, which identities and assets are involved, and how severe it is. Adversary context prioritizes activity that matches how known threat actors operate, while asset and risk context shows what is at stake and which exposures to close. Correlated cloud detections are available first for AWS, with Microsoft Azure and Google Cloud to follow.

![Figure 2. Falcon Cloud Security correlated cloud detections](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fc086e9f7b6d9a5d.png) Figure 2. Falcon Cloud Security correlated cloud detections

### Extend Agentic Investigations to the Cloud

Starting in January 2027, CrowdStrike will extend agentic investigations to first-party cloud security detections, beginning with AWS. The same expert agents that investigate endpoint and identity detections, trained on the real-world decisions of CrowdStrike Falcon® Complete analysts, will triage and investigate cloud detections while working from the same shared data layer.

The agents group related cloud detections into a single investigation and enrich them with CrowdStrike threat intelligence and asset criticality, then use confidence scoring to surface the most critical findings. Because cloud detections sit alongside endpoint and identity data, an attack that moves from a compromised laptop to a cloud workload shows up as one investigation instead of two.

Humans stay in the loop for every response decision, as the agents stage recommended actions for analyst approval. Once a step is approved, analysts can act from the Falcon console to deny credentials, shut down compromised instances, or automate containment with CrowdStrike® Charlotte Agentic SOAR. Security teams respond faster and investigate cloud threats with the same consistency they bring to every other domain.

![Figure 3. CrowdStrike agentic investigations](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/07a48496d5c9c2d4.png) Figure 3. CrowdStrike agentic investigations

Teams are moving AI agents from laptops to production on AWS, either on managed services like Amazon Bedrock AgentCore or as custom applications on EC2 and EKS. Each agent brings new identities, permissions, and tools that attackers can abuse. The detections and live sensor evidence that protect cloud workloads now extend to the agents running on them.

### See What Custom Agents Do at Runtime on Amazon EC2 and Amazon EKS

Not every agent runs on a managed service. Many are built with open-source frameworks and deployed directly on EC2 instances or EKS clusters. There, control-plane logs show the infrastructure but not the agent. **Support for custom SDK-based agents on Amazon EC2 and Amazon EKS**, available by the end of January 2027, closes this gap with live evidence from the Falcon sensor, starting with LangGraph and LangChain.

Falcon Cloud Security customers can add CrowdStrike Falcon® Guardian to see which agents are running, where they run, what they do at runtime, and the Kubernetes and container context of the workloads behind them. The same sensor that already protects those workloads now shows security teams the agents running on them, with no code changes to the agents.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/016f20c1d4127373.jpg)

*Securing AI Workloads in the Cloud with Falcon Cloud Security and Falcon Guardian*

### Detect Attacks on Amazon Bedrock AgentCore Agents

**Cloud detections for Amazon Bedrock AgentCore**, available by the end of January 2027 for every Falcon Cloud Security customer, catch the actions attackers take to target AI agents using the AWS CloudTrail activity that Falcon Cloud Security already collects.

The detections cover three ways attackers go after agents. They switch off guardrails by setting policy enforcement to log-only or downgrading gateway authentication. They quietly reconfigure agents by rewriting system prompts or moving runtimes to admin-level roles. And they bring in untrusted code or tools: images from public registries, code or skills loaded from unknown S3 buckets, and gateway targets pointing to MCP servers flagged by CrowdStrike threat intelligence. Many detections are enriched with Falcon Cloud Security's asset inventory, so analysts see which assets the change puts at risk.

In mid-December, CrowdStrike will release a rebuilt Falcon Cloud Security experience, shaped by dozens of customer design partners around the tasks cloud teams do every day. Inventory, vulnerabilities, and compliance come together in unified views so teams can understand their exposure in seconds. By only prioritizing actively exploited vulnerabilities, the new experience cuts raw vulnerability findings by up to 99.95% 1, so teams start from the small set that needs action instead of an endless backlog.

From cloud security engineers and SOC analysts to DevSecOps, GRC, and CISOs, every team gets tailored experiences for their job. These include:

-   **Cloud Labs**: Lets teams ask about their cloud in plain language, from “What changed in the last 30 days?” to “How should I brief my board?”, and turn the answers into custom reports and dashboards.
-   **Command Center**: Gives security teams one place to take action across their entire cloud estate.
-   **Issues**: Puts risks, vulnerabilities, and remediation side by side for cloud security engineers.
-   **Top Opportunities**: Applies CrowdStrike’s security expertise to tell teams what to address next, surfacing the actions with the biggest risk reduction across issues, vulnerabilities, coverage, and detections.

Explore the new Falcon Cloud Security experience [here](https://app.getreprise.com/launch/b6OmNRX/).

Securing AI requires protecting AI agents and the cloud they depend on. Falcon Cloud Security brings proactive security and runtime defense together to help teams fix exploitable risk at the source, expose attacks as they unfold, and understand what AI agents are doing in production. Because every risk, detection, and agent insight comes from the same Falcon sensor and platform, grounded in intelligence on 290+ adversaries, teams get one connected view instead of separate tools to stitch together. The result: organizations can advance AI adoption while maintaining visibility and control over the cloud powering AI.

[Start your free 15-day trial of Falcon Cloud Security](https://www.crowdstrike.com/en-us/products/trials/try-falcon-cloud-security/).

**Disclaimer**

*This blog includes discussion of unreleased services or features. Any unreleased services or features referenced here are still in development and subject to change. Customers should make their purchase decisions based upon features that are currently available.*

#### Additional Resources

-   *Read the [Fal.Con Europe 2026 Falcon Cloud Security announcement](https://www.crowdstrike.com/en-us/blog/falcon-cloud-security-innovations-secure-cloud-ai-runs-on/).*
-   *Watch the [Falcon Cloud Security product demo](https://cs.link/uuvIZ).*
-   *Start an unlimited [15-day free trial of Falcon Cloud Security](https://www.crowdstrike.com/en-us/products/trials/try-falcon-cloud-security/).*

1 Based on design partner environments; reflects prioritizing only vulnerabilities that are actively exploited

[](https://www.linkedin.com/shareArticle)[](https://twitter.com/share)

* * *

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/c236ed1bf000bfb3.png)

## CrowdStrike 2026 Global Threat Report

AI threats have reached a critical turning point. Access the definitive look at the cyber threat landscape.

[Download](https://www.crowdstrike.com/en-us/global-threat-report/)
