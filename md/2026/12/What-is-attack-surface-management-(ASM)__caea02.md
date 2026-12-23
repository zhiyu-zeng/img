---
title: What is attack surface management (ASM)?
source: https://www.eset.com/blog/en/business-topics/threat-landscape/attack-surface-management/
source_host: www.eset.com
clip_date: 2026-12-23T18:10:10+08:00
trace_id: 7b2daa00-1003-45d2-b97a-432d9be5f4b9
content_hash: 53a738826ab30cca1950a2638a852f49b9df8b9e31d829785059222752dcf3ec
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43f75244-d011-8172-b7ab-f58b56b45ad3
ioc: null
---

Attack surface management addresses near-constant change in company estates, something that continually exposes new loopholes for attackers to exploit. It’s common to purchase software-as-a-service (SaaS) at the drop of a credit card, move workloads to multiple cloud providers and for staff to work remotely.

Though, nothing stays the same for long, and the sheer speed and variety of change makes one’s attack surface incredibly hard to secure. Thus, ASM finds and manages the assets, connections, accounts and identities the bad guys might be able to use to break in.

In this blog, we’re going to explain what ASM is, where and how it works, and provide a 30-day plan for building it with tools you likely already have.

> **Key points of this article:**
> 
> -   Attack surface management (ASM) continuously discovers, monitors, prioritizes and addresses attack surface risk for organizations
> -   For the first time, 2026 saw vulnerability exploits as the source of initial access by attackers, replacing credential misuse
> -   Modern attack surfaces fall into seven groups: internal assets, external assets, identities and access, cloud and SaaS, AI tools, people and physical assets, and third-party connections
> -   ASM is an umbrella term for multiple processes, capabilities and tools that include external attack surface management (EASM), cyber asset attack surface management (CAASM) and vulnerability management
> -   Smaller teams can start practicing ASM in 30 days using tools they already own

## What is attack surface management?

ASM is the continuous process of discovering, inventorying, prioritizing, and reducing every asset an attacker could use to get into your organization: from internet-facing servers and cloud services, to endpoints, identities, and third-party connections. Its goal is to find and close exposures before attackers exploit them.

The important thing to remember is that this is a risk management process, not a tool, and it’s not a one-and-done type exercise: continuous ASM is required because organizations are continually changing their attack surfaces. By the time you get to the end, you’ll then need to start all over again, folding in everything you’ve learnt in the previous iteration. ASM uncovers assets that your organization might not be aware of, including shadow IT and shadow AI brought into the organization by employees, as well as all the left-behind detritus such as test servers that were never decommissioned after use. The result is a [view from attackers’ perspectives](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/security-through-the-eyes-of-an-attacker/) (outside-in) as well as an internal, inventory-based view.

### What is an attack surface?

An attack surface is a combination of all the points that an attacker could use to gain access to an organization’s systems, or to successfully extract data. There are three types of these points:

-   **Digital:** things like apps, cloud services or APIs,
-   **Human:** employees, suppliers or customers who can be deceived or manipulated into doing something they shouldn’t, like clicking on a link in an email,
-   **Physical**: smartphones or laptops, but also ethernet sockets in walls, or even (at its most basic level) doors commonly left unlocked or ajar.

Successful cyberattacks combine one or more of these points on an organization’s attack surface to gain initial access and reach their objective.

### Attack surface vs. attack vector

It’s vital to distinguish between an attack surface and an attack vector. We’ve just defined attack surfaces—it’s what can be attacked. An attack vector is the path or method used to achieve that goal. So, for example, that old test server mentioned earlier might be part of the attack surface, and exploiting a flaw in its OS that has been left unpatched to gain access would be the attack vector.

## Why attack surface management matters in 2026

For a very long time, the number one access vector for a breach was stolen credentials, usually a result of [social engineering](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/how-social-engineering-attacks-work-psychology-tactics/). As a consequence, protecting logins from theft and social engineering was one of the most important factors.

In 2026, however, this changed. According to Verizon’s annual [Data Breach Investigations Report](http://www.verizon.com/business/resources/reports/dbir/) (DBIR) the number one initial access vector is vulnerability exploitation at 31% of the breaches analyzed, compared with 16% for phishing and 13% for credential abuse. In 2025, the proportion attributed to vulnerability exploitation was 20%.

There’s plenty of evidence for why this is the case, but before we dive into the Stats of Doom, please bear in mind that ASM is one of the fixes for this, and most organizations already have the tools they need to hand to use ASM to reduce their risk. With that said, let’s look at why vulnerability exploitation is now critical.

### The new attack surface reality

Attackers are moving faster, with the median time between [CVE](https://www.cve.org/) (Common Vulnerabilities and Exposures) publication to confirmed exploitation [falling from 120 to 80 days in the first half of 2026](https://www.vulncheck.com/blog/state-of-exploitation-1h-2026) - and 28.96% of known exploited vulnerabilities were exploited on or before CVE publication day in 2025.

While we’re talking CVEs, the number has exploded into what’s become known as the sharp rise in CVE disclosures. The number of reported vulnerabilities in 2025 was already causing traditional vulnerability management platforms and functions stress: [more than 48,000 new CVEs were published](https://www.cve.org/about/Metrics) that year. The pace of CVE publication has remained high in 2026.

Of this, one subset: network edge devices (things like VPNs and firewalls) were [a frequently targeted technology category](https://verizon.com/business/resources/reports/dbir/).

### The catalysts of attack surface transformation

So, what’s driven this switch over to vulnerability exploitation? In part, it’s concerned with the ever-increasing sprawl of SaaS, and ever-growing cloud and multi-cloud usage. AI may also accelerate aspects of vulnerability discovery and exploitation, although its overall contribution to this shift isn’t yet established. AI tools can assist vulnerability discovery, but that alone doesn’t establish a rise in exploitation.

Another consideration is Model Context Protocol (MCP), a standard for connecting large language models (LLMs) to external data sources. Depending on the implementation and access controls, the protocol allows users to hook AI tools up to all kinds of data sources (including your organization’s confidential data sources) and potentially expose them if permissions and safeguards are inadequate.

As should be fairly obvious by now, AI has both created a new attack surface all its own, and introduced additional exposures within existing attack surfaces.

## What does an attack surface include?

For this article, attack surfaces are grouped into seven overlapping types: internal assets, external assets, identities and access, cloud and SaaS, AI tools, people and physical assets, and third-party connections.

| **Asset** | **Systems in scope / examples** | **Exposures and risks** |
| --- | --- | --- |
| **External assets** | Internet-facing IPs, VPN gateways and firewalls, remote access portals such as RDP, public web apps and security certificates | Unpatched vulnerabilities at the perimeter, exposed admin interfaces, misconfigured access control, expired certs |
| **Internal assets** | Domain controllers, databases, network switches, intranet portals, internal file servers | Unmanaged local admin privileges, outdated operating systems, unpatched internal software, weak internal network segmentation |
| **Cloud and SaaS** | VMs, S3 buckets, Azure Blob storage instances, SaaS platforms (CRM, ERP, HR portals etc.), container registries | Publicly-exposed storage, cloud URLs that bypass DNS oversight, Shadow SaaS, leftover or orphaned test or development environments |
| **Identities and access** | User credentials, IAM roles, OAuth tokens, API keys, Admin privileges, service accounts | Orphan accounts, lack of multifactor authentication (MFA), over-privileged access |
| **AI tools / agents** | MCP servers, self-hosted LLM endpoints, AI training data stores, autonomous agents, client-side API keys | Unauthenticated MCP servers, agentic access to files and shells, prompt injection vulnerabilities, over-privileged AI service roles |
| **People and physical** | Remote workers, contractors, physical hardware (servers, laptops etc.) facilities such as server rooms, offices etc. | Social engineering / phishing credential theft, theft of hardware, break-ins to physical locations |
| **Third parties / supply chain** | Vendor portals, remote connections to contractors, API integrations, and Open-Source software dependencies | Supply chain compromises, leaked vendor credentials, unvetted software libraries |

## How does attack surface management work?

As we implied before, ASM is a circular process; once you’ve completed the five steps in an ASM assessment, the whole thing starts again from the beginning. This continuous process is necessary for two reasons: firstly, organizations are always changing their attack surface as they add new services, vendors, employees and technologies, or reconfigure what they have. Secondly, the ASM operational lifecycle necessarily affects the organization’s attack surface. Below is a brief run-through of the stages.

### 1: Discover

The team scans public-facing networks, cloud environments and internal networks to identify connected assets looking for uncatalogued, misconfigured or forgotten assets and endpoints.

### 2: Classify and prioritize

The next step is to sort through the discovered assets by type, business criticality, data sensitivity and operational ownership. It’s important to combine the raw Common Vulnerability Scoring System (CVSS) scores for each asset with evidence-based threat intelligence. One such source is CISA’s [Known Exploited Vulnerabilities](https://www.cisa.gov/known-exploited-vulnerabilities-catalog) (KEV) catalog, which documents flaws used in real-world attacks, rather than vulnerabilities that exist but are too obscure or difficult for attackers to exploit economically.

### 3: Validate

The next step is to test how feasible it is for attackers to reach and exploit potential flaws and make them viable attack paths. This often involves correlating external accessibility with internal access controls to remove false positives and allow the team to focus in on the true risks.

### 4: Remediate

At this point, the collected and freshly prioritized exposure findings can be delivered to the people assigned to remediate them; a fancy way of talking about [patching and patch management](https://www.eset.com/us/business/solutions/vulnerability-patch-management/), reconfiguring access policies, closing down stale API keys, test servers and obsolete systems and isolating compromised subnets.

### 5: Monitor

At this step, it’s necessary to maintain continuous monitoring to check for drifting configurations, freshly-added subdomains or systems, expiring certificates and fresh cloud or SaaS additions as they appear, before returning to the start of the cycle and beginning again

## ASM vs. EASM vs. CAASM vs. vulnerability management vs. CTEM

ASM is an umbrella term covering all manner of acronyms. Below are six of the most important, explained and placed in the context of ASM.

| **Discipline** | **Scope** | **Core question** | **Relation to ASM** |
| --- | --- | --- | --- |
| **Attack surface management (ASM)** | External, internal, cloud, identities, AI tools, and third-party assets | What is our total exposure, and where are we vulnerable to attack? | The overarching discipline covering all digital exposure points across the organization |
| **External attack surface management (EASM)** | Internet-facing assets (subdomains, IPs, public cloud buckets, VPN gateways | What can an external threat actor see and target from the public internet? | A core subset of ASM focused exclusively on outside-in perimeter discovery and exposure |
| **Cyber asset attack surface management (CAASM)** | Internal IT, cloud workloads, and endpoint inventory via API integrations | What assets do we own across our internal management dashboards? | An inside-out inventory capability that feeds internal asset data into the broader ASM lifecycle. |
| **Vulnerability management** | Known software flaws (CVEs) and OS misconfigurations on inventoried systems. | Which known software vulnerabilities exist on our tracked assets? | A primary operational input to ASM. VM helps remediate known flaws; ASM uncovers uncatalogued assets and non-CVE risks. |
| **Attack surface monitoring** | Continuous observation of external and internal infrastructure | What new assets, open ports, or configuration changes occurred in the last 24 hours? | The continuous scanning and alerting engine that powers the monitoring phase of ASM |
| **Continuous threat exposure management (CTEM)** | Comprehensive 5-stage organizational framework (Scoping, Discovery, Prioritization, Validation, Mobilization) | How do we continuously validate and manage business exposure across all vector types? | Gartner's strategic operating model; ASM powers CTEM's core Discovery, Prioritization, and Validation stages |

The last acronym, CTEM, is increasingly valuable to organizations as the next logical step for ASM, moving from managing episodes to running a continuous cycle of improvement.

## How to reduce your attack surface

Attack surface reduction is effectively tidying up the mess that modern business and technology operations often leaves behind, and anticipating future needs. Some of it is simply good habits that every organization needs to build into everyday operations, others are significant projects and transformations. All of them help reduce your attack surface.

### A few tips to get your attack surface in order: Assets and tasks

In terms of good housekeeping, it’s always helpful to decommission unused or retired assets and accounts as they fall out of use or are replaced. The same goes for closing down access services that don’t need to be public facing, especially if they’re connected directly to the internet. It’s also critical to review your supply chain security: what can your suppliers and customers access in your organization, and how is it secured?

Then there are regular tasks that come with both good security practices and active ASM: applying patches promptly, and prioritizing those in your estate listed in CISA’s KEV catalog that affect exposed, business-critical assets according to risk and remediation deadlines. Effective [vulnerability and patch management](https://www.eset.com/us/business/solutions/vulnerability-patch-management/) can support this routine.

### Where projects and policies reduce the attack surface

Moving from tasks, project and policies are a great way to reduce your organization’s attack surface. One option is to use the [built-in rules](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/shadow-ai-security-blind-spot/) of your endpoint security tools, where available, to detect suspicious behavior and trigger appropriate response actions. This is especially useful if these rules can be configured and managed centrally via a single pane of glass, like [ESET PROTECT](https://www.eset.com/us/business/protect-platform/).

A [shadow AI](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/shadow-ai-security-blind-spot/) policy to set employee expectations on what AI tools they can use to do their work—and how they share any data, information or resources with AI tools—is critical.

Then there are more involved projects that enforce specific approaches: applying least privilege and revoking local access rights on endpoints significantly mitigates human risk and helps reduce lateral movement by attackers. [Segmenting networks](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/what-is-network-security-how-it-works/#how-network-security-works) also helps reduce the risk that a single point of entry gives attackers the access they need to start moving around your estate. Finally, [MFA](https://www.eset.com/blog/en/business-topics/identity-and-data-protection/secure-authentication-basics/) enforcement on remote access at a minimum helps address credential compromise; that it should be applied to every major system, resource and data repository is arguably a must at this point.

## How to start attack surface management without a dedicated team

There are plenty of companies out there whose ultimate advice when it comes to implementing ASM is that your organization needs to put its hand in its pocket. For most mid-market organizations, however, that isn’t the case, certainly not in the immediate term. If your organization has EDR (an [MDR](https://www.eset.com/blog/en/business-topics/mdr-and-services/what-is-mdr/#not-so-slim-pickings-mdr-edr-xdr-mssp-and-soc-as-a-service) can help, too, but isn’t mandatory or even something you need to be able to afford), and many other common capabilities and tools, it can begin building an ASM routine without necessarily buying a dedicated platform. Remember: ASM is a process, not a product or service, so tools, automation and refinement can come after its value is proven to the rest of the business.

Below is an initial four-week starting plan for establishing an initial ASM routine in your organization.

| **Implementation Phase** | **Strategic Focus** | **Tactical Operational Action Items** |
| --- | --- | --- |
| **Week 1: Asset Baseline** | Consolidate known asset inventories | Export and deduplicate asset records from EDR consoles, identity providers (Okta/Entra ID), cloud account consoles, and DNS zone files into a master baseline inventory. Assign explicit operational owners to each asset category |
| **Week 2: External Perimeter Audit** | Edge device and remote access exposure | Scan internet-facing IP ranges. Focus specifically on network edge devices such as VPN gateways, perimeter firewalls, exposed RDP endpoints, and administrative portals. [VulnCheck research](https://esetcom-my.sharepoint.com/personal/jakub_filip_eset_com/Documents/ENT%20Content%20&%20Cooperation%20Hub/Content/Web/What%20is%20SEO%20pages/What%20is%20attack%20surface%20management/vulncheck.com/blog/state-of-exploitation-1h-2026) identifies this as the #1 targeted technology category |
| **Week 3: Threat Prioritization** | Triage findings against active threat feeds | Cross reference discovered perimeter exposures and open ports against the CISA KEV catalog. Generate a prioritized remediation list based on active exploitation risk rather than raw vulnerability counts |
| **Week 4: Remediation Cadence** | Lock down exposures and establish cadence | Patch the highest-priority exposure items, enforce MFA on all remote access portals, close unnecessary open ports, and establish automated weekly discovery scans with monthly executive reviews |

## What to look for in attack surface management tools

As we’ve said, ASM is a process, not a technology solution. But as your organization’s ASM practice becomes more established and demonstrates its effectiveness, more capable and sophisticated tools are easier to justify. They can also be a bit of a vendor marketing minefield for the uninitiated, with solutions, platforms and software that may or may not help your goal. There’s no single top ASM vendor, simply because different facets of ASM demand different solutions, and because the needs of organizations, environments and regulatory regimes differ quite widely.

Many organizations often already have capable platforms such as EPP/EDR, standalone patch management or even managed security services that contribute to effective ASM.

Look for the following factors in ASM tools you’re considering, and check you don’t already have the same functionality elsewhere:

-   Coverage that ranges across internal, external, cloud and SaaS services
-   Continuous, rather than only periodic, scanning
-   Exploitation-based prioritization
-   Attack surface or vulnerability validation
-   Integrations with EDR or XDR platforms, patching and ticketing solutions
-   Owner mapping
-   Reporting that complies with the requirements set by your insurer, auditor or regulator

## How ESET helps reduce your attack surface

Attack surface management is easier when teams can see what they manage and act on the risks they find. The [ESET PROTECT Platform](https://www.eset.com/us/business/protect-platform/) [provides a single console view of managed endpoints and servers](https://www.eset.com/us/business/protect-platform/). ESET Vulnerability & Patch Management helps [identify vulnerabilities in supported operating systems and applications and automate patching](https://www.eset.com/us/business/solutions/vulnerability-patch-management/).

Meanwhile, ESET [MDR](https://www.eset.com/us/business/services/managed-detection-and-response/) adds [24/7 monitoring, threat detection, and response by ESET security experts](https://www.eset.com/us/business/services/managed-detection-and-response/). Together, these capabilities help organizations improve visibility, address weaknesses and respond to threats as part of a broader ASM process.

## Conclusion

Attack surface management doesn’t have to mean starting from scratch. The tools and security practices you already rely on can help you uncover forgotten assets, close unnecessary access, and focus on the risks that matter most. Bringing those efforts together into a regular routine gives even a small team a practical way to make progress, and keep improving as the business changes.

## FAQs: About attack surface management

### What is the difference between ASM and EASM?

EASM is a subset of ASM that looks only at external interfaces to your organization, primarily internet-connected services. ASM covers internal sources, cloud services, identities, third parties and more on top of EASM’s coverage. EASM is a good starting point for teams looking to adopt ASM because it covers the attack surface most attackers can see first: internet-connected surfaces.

### What are the three key components of attack surface monitoring?

Discovery, continuous scanning and prioritized alerting.

### What are examples of attack surfaces?

Examples can include your organization’s websites, VPN gateways, Remote Desktop Protocol (RDP) set up to remotely-manage the organization’s PC and server estate, APIs, AI tooling and third-party vendor / supplier connections.

### How is attack surface management different from vulnerability management?

Vulnerability management tackles known flaws in known assets. ASM is far more comprehensive, and starts with discovering all assets and attack surfaces in an organization that include non-CVE-related exposure such as misconfigurations, open services and leaked credentials. Part of the resolution process of the ASM cycle includes vulnerability management, one reason why ASM is a significant force multiplier for security teams, as it creates prioritized action lists, including which vulnerabilities are the priority to fix in the organization.

### Is attack surface management only for large enterprises?

Absolutely not: it’s for every size of organization, and it doesn’t need enterprise-level resources to see results. Smaller organizations often have less visibility, but that doesn’t mean they’re less exposed. Even a basic ASM routine that uses existing endpoint security and patching tools is achievable and valuable for even the smallest business.

### How often should you scan your attack surface?

There is no single cadence for every organization. Aim for continuous discovery where feasible, supported by periodic scans and checks after significant changes. This is because organizations’ attack surfaces are constantly evolving, and because VulnCheck calculated that [28.96% of KEVs are exploited on or before their CVE day in 2025](https://www.vulncheck.com/blog/state-of-exploitation-2026): a vulnerability that wasn’t publicly visible a week ago could be a massive problem today.
