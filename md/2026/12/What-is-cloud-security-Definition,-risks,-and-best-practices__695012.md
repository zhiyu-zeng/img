---
title: What is cloud security? Definition, risks, and best practices
source: https://www.eset.com/blog/en/business-topics/cloud-and-application-security/what-is-cloud-security/
source_host: www.eset.com
clip_date: 2026-12-22T01:02:40+08:00
trace_id: ef96dffc-6428-4080-82c2-ca50f5768661
content_hash: 544965ec3716e740e7c6c564c487d19f6e0552576e4c23774b65764f28a05fd1
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43d75244-d011-8165-afec-fb03e2bdf2b6
ioc: null
---

Cloud computing is now so embedded in how organizations and people interact with technology that it’s simply considered the status quo. Moving workloads, apps and storage to “someone else’s computer” also calls for security practices designed for cloud environments. In this article, we introduce these practices, explain why they are necessary and cover some of the best practices for protecting cloud environments.

Where cloud security differs from the cybersecurity an organization practices on its own infrastructure often comes down to who is responsible for each component and how that component is secured. However, the advent of AI and agentic AI has added further complications to cloud security.

> **Key points of this article**:
> 
> -   Cloud security is the set of controls, policies and tools that protect data, applications and infrastructure hosted in cloud environments.
> -   Responsibility is shared: your cloud provider secures the platform, you secure your data, identities and configuration.
> -   Many cloud incidents exploit controls that remain the customer's responsibility, including misconfigurations, excessive permissions and compromised identities.

## What is cloud security?

Cloud security is the set of technologies, policies, processes and controls used to protect data, applications, workloads and infrastructure in cloud environments. It covers who or what can access cloud resources, how data is encrypted and monitored, and how cloud services are configured. Cloud security is a specialized area of cybersecurity, not a separate discipline from it.

### Does cloud security replace cybersecurity?

No. Cloud security is a part of cybersecurity, not an alternative to it. Cybersecurity covers every system an organization runs. Cloud security covers the systems and data hosted in cloud environments and addresses the cloud-specific challenges that only exist there: shared infrastructure, a shared responsibility model with the provider, and resources that can be created and exposed in seconds.

## Who owns cloud security?

Security in the cloud is shared between the provider and the customer. The provider is responsible for the security of the cloud: physical data centers, hardware, networking and the virtualization layer. The customer is responsible for security in the cloud: their data, user accounts and permissions, and how each service is configured.

The split shifts with the service model. Exactly where that boundary falls depends on the provider, the service and the cloud service model, so organizations should verify the responsibility model for each service they use.

### Types of cloud services

It’s worth distinguishing between different types of cloud computing services, as each introduces somewhat different security risks and divides responsibility differently between the provider and customer.

| Service model | Provider secures | You secure |
| --- | --- | --- |
| **Infrastructure as a service (IaaS)** | Physical facilities, hardware, network, hypervisor | Operating system, patching, applications, data, identities, network configuration |
| **Platform as a service (PaaS)** | All of the above plus the runtime and middleware | Your application code, data, identities, access policies |
| **Software as a service (SaaS)** | All of the above plus the application itself | Your data, user accounts, sharing settings, endpoints that access it |

### Are you a buyer or a builder of cloud services?

The table above covers the three main cloud service models, but how an organization uses the cloud is just as important. There’s a big difference between a small business buying and using Microsoft 365, Salesforce and other SaaS services, and an organization building its own applications and hosting them on cloud infrastructure through IaaS.

This distinction also determines which security controls matter most. An organization using SaaS productivity services needs to protect cloud email, collaboration, storage, identities and sharing. An organization running its own workloads in public cloud infrastructure must additionally secure resources such as virtual machines and the operating systems, applications and services running on them.

## How does cloud security work?

Like other areas of cybersecurity, cloud security depends on using a combination of policy, process and technology. What it must protect is no different from other cybersecurity regimes, but the way data, applications and infrastructure are provisioned, managed and secured can be very different.

Firstly, cloud providers generally offer their own security controls, protections, and help organizations manage configuration and provisioning. Secondly, many organizations rely on more than one cloud service, have their own systems and applications in their own estates and regularly move data and workloads across multiple clouds.

### What is cloud data security?

Cloud data security focuses on protecting data throughout its lifecycle in cloud environments, including when it is stored, processed and transferred. It combines controls such as identity and access management, encryption at rest and in transit, data classification, monitoring and appropriate backup or recovery measures to reduce the risk of unauthorized access, loss, alteration or disclosure.

### What is cloud-native security?

Cloud-native security is essential for organizations and developers of cloud-based environments and applications, from the major cloud service providers down to individual developers using IaaS. It embeds security into every element of cloud development and operations to protect identities, workloads, traffic and data.

One important difference is that cloud-native security must account for resources that can be created, changed and removed rapidly through APIs and automation, making continuous visibility and security controls particularly important.

### What is cloud network security?

Network security is traditionally focused on protecting the perimeter of an organization’s physical network. Cloud network security focuses on preventing unwanted access, exposure, misuse or corruption of cloud networks. It must do this not just across a cloud provider’s network, but also hybrid and multi-cloud environments, and across both public and private networks.

### Who has the responsibility to secure the cloud?

The more control an organization has over a cloud platform, the more security responsibility it generally retains. With on-premises infrastructure, the organization manages almost the entire technology stack. In IaaS, PaaS and SaaS, progressively more of that stack is operated by the cloud provider.

But moving responsibility to a provider doesn’t remove the customer's responsibility for areas such as data, identities, access and secure configuration. The exact boundary depends on the service being used, which is why organizations should document which party is responsible for each security control.

## What are the main cloud security risks?

Cloud environments face a range of security risks, among them are:

-   **Misconfiguration**: Incorrectly configured storage, network access or security controls can unintentionally expose cloud resources or data. Poorly configured access controls, publicly accessible storage buckets and overly broad permissions are common examples.
-   **Over-permissioned identities and stale accounts**: Granting users and AI agents only the access required for their intended tasks, and promptly disabling accounts that are no longer needed, reduces the risk of unauthorized access or misuse.
-   **Credential theft and account takeover**: One of the reasons for increasingly sophisticated multi-factor authentication (MFA) is the fact that credential theft is one of the most successful entry points for attackers across the board.
-   **Shadow IT / unsanctioned SaaS**: Cloud-based services, infrastructure and apps can be acquired for low monthly charges by workers to be more productive and make their working lives easier. But this also risks moving confidential or sensitive information outside the organization without the organization’s approval or knowledge.
-   **Insider mistakes**: To err is human, and employees and other organization insiders aren’t perfect; they slip up, make mistakes (such as inadvertently giving away credentials, or messing up configurations), and lower a cloud service’s resilience in the process
-   **Insecure or insufficiently protected APIs**: Cloud APIs allow the transfer of data between different cloud and on-prem services, allowing resource sharing, provisioning and management. Leaving these APIs exposed to misuse creates a significant cloud security risk.
-   **Data residency and cross-border transfers**: Organizations may need to control where cloud data is stored or processed because of applicable data protection law, contractual obligations, sector requirements or internal policy. Before selecting cloud regions or services, identify which requirements apply to the data concerned and how the provider handles international transfers.
-   **AI tools processing company data outside sanctioned services**: It’s worth noting that AI tools are often SaaS or PaaS cloud services in their own right, so uploading sensitive and confidential data to them should be treated with caution. The advent of agentic AI has also resulted in some agents receiving excessive access to cloud data and services.

## How has AI and Agentic AI changed cloud security?

AI and agentic AI are also adding new considerations to cloud security, including risks. In 2026, the impact is particularly visible in three areas. Firstly, many AI services are cloud platforms or rely on cloud platforms to operate. Secondly, the unsanctioned use of AI tools can result in sensitive data being uploaded to cloud platforms without organizational oversight. This practice is sometimes described as “ [shadow AI](https://www.welivesecurity.com/en/business-security/shadow-ai-security-blind-spot/),” particularly when employees use personal or unapproved AI tools for work.

For corporate AI use, it’s also the case that the AI can return a response to a user containing confidential information they shouldn’t have access to, such as employee pay or staffing plans. Finally, [AI has enabled attackers to create new ways to automate or execute attacks](https://www.eset.com/blog/en/business-topics/threat-landscape/2026-ai-predictions-true/#malicious-use-of-ai), although this is a common threat across cybersecurity generally.

Agentic AI has also created further challenges; AI agents may need their own identities and permissions, but their initial use case and nature often require access to—and the ability to modify or delete—information [across a wide variety of services](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/ai-supply-chain-security-risks/#enemy-within-ai-trust-and-skills-to-die-for), including cloud platforms.

These permissions may be granted too broadly or inherited from the employee that uses the agent, making it difficult to determine whether the user, the agent or its underlying service initiated a particular action.

## Do I need cloud security, and where should organizations start?

If you are a user of a cloud service of any type, then yes, you’ll need to have some sort of cloud security policy and practice in place. A good place to start is with the cloud provider you buy your services or rent the platform from. The first step is to understand where responsibility lies for each element and assess whether the provider meets your organization’s security, operational and budgetary requirements. The UK’s NCSC has a useful [guide for selecting cloud service providers](https://www.ncsc.gov.uk/collection/cloud/choosing-a-cloud-provider) here.

### Types of cloud security tools

The table below outlines several types of cloud security tools, what they protect and which organizations may need them:

| Acronym | Full name | What it protects | Who needs it |
| --- | --- | --- | --- |
| **CSPM** | Cloud security posture management | Continuously identifies cloud misconfigurations, policy violations and security posture risks and helps teams prioritize or remediate them | Organizations that want to maintain visibility and compliance of their cloud security |
| **CWPP** | Cloud workload protection platform | Secures workloads across multiple cloud and hybrid cloud environments | Heavy users of virtual machines, serverless functions and containerization |
| **CIEM** | Cloud infrastructure entitlement management | Addresses the risks of providing over-generous permissions or failing to retire redundant permissions or accounts | Organizations managing complex permissions across users, services and workloads in cloud infrastructure |
| **CASB** | Cloud access security broker | Applies security policies between users, devices and cloud services, helping organizations monitor and control cloud access and data use | Any organization that needs visibility and control of where its data is going and how it is being processed |
| **DSPM** | Data security posture management | Discovers, classifies and protects organizations’ sensitive data across multiple cloud environments | Organizations with sensitive, valuable or regulated data |
| **CNAPP** | Cloud native application protection platform | Integrates multiple cloud-security capabilities, such as workload protection, posture management and entitlement management, to protect cloud-native applications and infrastructure across their lifecycle | Organizations that develop, deploy and operate cloud-native applications and infrastructure |

### How can ESET help with cloud security?

Cloud security needs vary according to how an organization uses the cloud. ESET Cloud Office Security [adds a layer of protection to Microsoft 365 and Google Workspace applications](https://www.eset.com/us/business/solutions/cloud-security/), including Exchange Online, OneDrive, Teams, SharePoint Online, Gmail and Google Drive. It combines anti-malware, anti-phishing and anti-spam technologies with advanced threat defense for cloud email, collaboration and storage.

For organizations running virtual machines in public cloud infrastructure, there’s also ESET Cloud Workload Protection, which [extends multilayered protection to workloads](https://www.eset.com/us/business/solutions/cloud-workload-protection/) in Amazon Web Services (AWS), Microsoft Azure and Google Cloud Platform (GCP). Cloud VMs and endpoints can be managed through the ESET PROTECT platform, [helping organizations maintain visibility across hybrid and multi-cloud environments](https://www.eset.com/us/business/protect-platform/).

### What cloud security can’t cover on its own

Cloud security can’t protect every part of an organization's attack surface on its own. The endpoint an employee uses to access a cloud service, reused or compromised credentials, phishing and other human-targeted attacks can all lead to cloud compromise. Effective protection therefore connects cloud controls with endpoint security, identity protection, authentication, monitoring and user awareness.

## Conclusion

Cloud computing is a huge force for good in technology, but it also represents a unique security challenge for organizations. Working closely with your cloud service providers, SaaS providers and cybersecurity partners to protect your organization’s data, intellectual property and ability to do business is a must. Cloud security is very rarely someone else’s problem, even if it is someone else’s computer, technically.

[![ESET\_Cyber-resilience\_creative\_GDA\_970x250](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/220112c10ce9d122.png)](https://www.eset.com/us/business/solutions/cloud-workload-protection/)

## FAQs: About cloud security

**Do I need cloud security?**

If your organization stores data or runs applications in any cloud service, including email, file storage and collaboration tools, then yes. Cloud security isn’t limited to companies running their own cloud infrastructure. Anyone using a cloud service is responsible for their own data, accounts and settings inside it.

**What are some examples of cloud security?**

Common examples include multi-factor authentication on cloud accounts, encryption of data at rest and in transit, least-privilege access policies, monitoring for unusual sign-ins or downloads, and automated checks that flag misconfigured storage or over-permissioned users.

**Is cloud security the same as cybersecurity?**

No. Cloud security is one part of cybersecurity. Cybersecurity covers all of an organization’s systems and data. Cloud security covers the part hosted in cloud environments, plus the risks specific to them.

**How do I get started with cloud security?**

Start with an inventory of every cloud service in use, including services adopted without IT approval. Then enforce multi-factor authentication, review who has administrator rights, check default sharing settings, and turn on logging. These steps address several common sources of cloud exposure and establish a foundation for deciding which additional security controls are needed.
