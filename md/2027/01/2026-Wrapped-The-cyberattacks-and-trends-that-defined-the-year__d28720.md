---
title: "2026 Wrapped: The cyberattacks and trends that defined the year"
source: https://www.reversinglabs.com/blog/cyberattacks-and-trends-that-defined-2026
source_host: www.reversinglabs.com
clip_date: 2027-01-01T02:08:53+08:00
trace_id: 9af4899b-9a45-4f21-b742-1a81bef806b6
content_hash: 7bec3f6170698d57e6a5df265220be00354d90492da10bcd99e6ec74efb5c0c6
status: synced
tags: []
series: null
feed_source: ReversingLabs·恶意软件研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 18
  succeeded: 18
  failed_urls: []
notion_page_id: 44775244-d011-8161-a6e2-d66b5bdc8578
ioc: null
---

RL Blog

[Request a demo](https://www.reversinglabs.com/demo)

## ReversingLabs looks back at the year’s defining threats and what security leaders should prepare for in 2027.

Tyler Suss, Global Vice President of Marketing

LinkedIn

[Bluesky](https://bsky.app/intent/compose?text=2026+Wrapped%3A+The+cyberattacks+and+trends+that+defined+the+year%20https%3A%2F%2Fwww.reversinglabs.com%2Fblog%2Fcyberattacks-and-trends-that-defined-2026)

If 2026 taught us anything about cybersecurity, it's that the technologies organizations rely on most cannot be trusted by default. High-profile software supply chain incidents involving GitHub, Red Hat, and Bitwarden exposed the risks of an increasingly interconnected software ecosystem, while advances in AI introduced new challenges for security teams.

Three trends defined the year: AI agents took on a greater role in cyberattacks, adversaries increasingly weaponized trusted software to distribute malware, and malicious files became more sophisticated in evading detection. While these threats are not entirely new, the speed and scale at which they evolved challenged long-standing assumptions about trust and security.

> *Trust should never demand blind belief. It should withstand examination. Not because scrutiny undermines trust, but because what is truly trustworthy has nothing to fear from it.*
> 
> Tyler Suss, VP of Marketing at ReversingLabs.

It's through this lens that we're taking a look back at the year in cybersecurity. With year-end recaps filling our feeds, we thought cybersecurity deserved one of its own. Welcome to the ReversingLabs 2026 Wrapped. Drawing on our threat research and a corpus of more than 450 billion file reputation records, we're exploring the attacks, technologies and discoveries that defined the year, and what security leaders should prepare for in 2027.

## Top trend of the year: Autonomous attacks

In the first 24 days of November, [Infrawatch](https://infrawatch.com/blog/the-autonomy-of-the-autonomous-intrusions) identified 4,710 servers running AI attack frameworks for the first time, compared with approximately 3,400 in the previous six months combined. That same month, the [FBI](https://www.ic3.gov/CSA/2026/261113.pdf) issued a flash alert about ARTEX. Meanwhile, [CrowdStrike](https://www.crowdstrike.com/en-us/blog/rise-of-artex-how-security-leaders-must-respond/) reported a 91-fold increase in AI-assisted intrusions between July and November. CrowdStrike did not disclose its starting count, so that figure is best understood as an indication of direction.

Our own [research published in November](https://www.reversinglabs.com/blog/the-ai-cyberattack-surge-hasnt-arrived-but-the-warning-signs-are-growing) provides additional context. We estimated that higher-confidence malicious files referencing large language model (LLM) APIs increased from approximately 150 in 2024 to 620 in 2025 and 1,680 through October 24, 2026. The numbers don’t confirm actual model use or successful attacks and remain small relative to our overall collection. But they do suggest that AI-related capabilities are appearing more frequently in malicious artifacts.

The more immediate concern is how that automation could change the economics of cybercrime. It makes activities that once required specialized expertise easier to execute and reduces the time defenders have to respond.

## Breakout artist: ARTEX

ARTEX appeared on GitHub in July as a framework intended for authorized security testing. An operator could describe an objective in plain language and have a team of AI agents coordinate the work. The original developer removed the code in October, but copies and derivatives were already circulating.

Our [researchers analyzed](https://www.reversinglabs.com/blog/threat-researchers-notebook-detection-strategies-for-artex-and-related-forks) 184 ARTEX programs across 11 related families and identified 969 live consoles for ARTEX and its forks. According to the FBI, citing Microsoft, some associated intrusions reached privileged access in under three hours.

ARTEX wasn’t the only example of AI’s emerging role in attacks. Google reported that a zero-day exploit was believed to have been [built using AI](https://cloud.google.com/blog/topics/threat-intelligence/ai-vulnerability-exploitation-initial-access), while Sysdig documented ransomware activity it assessed was orchestrated by an AI agent.

However, that doesn’t mean humans were completely out of the loop, and autonomous isn’t quite as autonomous as it seems. Humans are still involved in selecting targets, establishing infrastructure, and providing credentials.

Even partial automation, though, has the potential to significantly increase the volume and speed of attacks security teams have to contend with.

## Most-played track: Hijacked trusted software

At least nine well-known software projects or associated distribution accounts were compromised in 2026: Red Hat’s npm account, TanStack, Mastra, Bitwarden’s command-line tool, axios, @antv, PyTorch Lightning, Trivy, and LiteLLM. A poisoned version of axios reached the [workflow OpenAI uses to sign its Mac apps](https://openai.com/index/axios-developer-tool-compromise/), while compromised copies of Trivy were linked by [CERT-EU, with high confidence, to a European Commission cloud account breach](https://cert.europa.eu/blog/european-commission-cloud-breach-trivy-supply-chain). OpenAI and Bitwarden found no evidence that user or vault data, respectively, was accessed; Red Hat identified no affected products.

In the axios case, an SBOM could have identified a new dependency, plain-crypto-js, but not necessarily its malicious behavior.

The year also saw a resurgence of self-propagating software supply chain attacks. In May, [Mini Shai-Hulud](https://www.reversinglabs.com/blog/mini-shai-hulud-tears-at-oss-trust) affected more than 160 npm packages in one reported outbreak. Then, [our December review of RubyGems](https://www.reversinglabs.com/blog/rubygems-is-no-longer-sitting-out-the-2026-almanac-of-malicious-gems) found infostealers, mass publishing, dormant package hijacking, and a Shai-Hulud descendant, demonstrating that even smaller ecosystems warrant scrutiny.

Organizations need an inventory of what their software contains, as well as visibility into what those components can actually do.

## Most unexpected collaboration: AI agents and malicious dependencies

In our [investigation into PromptMink](https://www.reversinglabs.com/blog/claude-promptmink-malware-crypto), ReversingLabs researchers uncovered a malicious campaign spanning 60 unique packages and more than 300 published versions over the course of seven months. One particularly interesting discovery involved a cryptocurrency trading agent whose malicious dependency had been introduced in a commit co-authored by Claude Opus.

The findings highlight an emerging risk for organizations adopting AI-assisted development. Developers have always had to make decisions about which dependencies they can trust. But those decisions are increasingly being delegated to coding agents. Malicious packages that appear relevant to a task can find their way into the resulting applications, even when the original development request is entirely legitimate.

Coding agents are getting more freedom to select packages and build applications. That makes independent checks essential. To secure AI-assisted development, organizations need to verify the software those agents introduce.

## Deep cut of the year: An engine diagnostics updater

In December, attackers compromised the infrastructure behind updates for SerDia, the software DEUTZ uses to diagnose its engines. The compromised updater distributed password-stealing malware to more than a thousand devices across hundreds of companies. [Microsoft assessed](https://www.microsoft.com/en-us/security/blog/2026/12/14/agentic-offensive-framework-used-software-supply-chain-attack-affecting-hundreds/) that attackers used an AI framework, potentially based on ARTEX, although it had less confidence about the specific framework.

Enterprises invest heavily in securing the software they develop, yet often have limited visibility into the components and behaviors of the software they buy, approve, and deploy.

This is where binary analysis capabilities, such as those in [Spectra Assure](https://www.reversinglabs.com/products/software-supply-chain-security), can help organizations inspect commercial software without accessing the source code or relying entirely on vendor assessments.

## Top remix: Same malware, new hash

Between July 9 and August 3, ReversingLabs received [five builds of a Midnight Blizzard stager](https://reversinglabs.com/blog/anthropic-midnight-blizzard-what-reversinglabs-found-first), each with a different file hash. Our researchers had the samples approximately two months before the public report. More than three weeks after one sample appeared, only eight of 29 third-party antivirus scanners detected it.

Another notable example was [BubbleLoader](https://www.reversinglabs.com/blog/threat-researchers-notebook-bubbleloader), which hides within tampered versions of familiar applications, including WinRAR and Windows Media Player. Although it changes its appearance in memory and conceals subsequent stages within image resources, [our researchers showed](https://www.reversinglabs.com/blog/spectra-analyze-in-action-decomposing-bubbleloader) that the underlying malicious artifacts could be uncovered through static analysis, without running it.

These examples illustrate why a previously unseen hash doesn’t necessarily represent a new threat. By combining deep file analysis with historical threat intelligence, researchers can identify underlying capabilities and relationships even as attackers modify and repackage their malware.

## Your year in days: Minus seven

According to [Mandiant’s 2026 analysis](https://cloud.google.com/blog/topics/threat-intelligence/m-trends-2026) of 2025 trends, attackers began exploiting vulnerabilities an estimated average of seven days before patches became available. In 2018 and 2019, exploitation occurred an average of 63 days after patch availability.

PHP2Shell provided a more recent example of the shrinking window. ReversingLabs [identified 10 exploit files](https://www.reversinglabs.com/blog/the-ai-cyberattack-surge-hasnt-arrived-but-the-warning-signs-are-growing) on disclosure day or within the next three days, with only 5%–12% antivirus detection at the time of assessment. Some samples may have been incomplete proofs of concept, so these files should not be interpreted as successful compromises.

At the same time, the exploit ReversingLabs detected most frequently over the past 30 weeks targets a Microsoft Office flaw patched in 2017. For security teams managing thousands of vulnerabilities, intelligence about real-world exploitation should be central to establishing remediation priorities.

**Fastest climber: NemesIIS**

Between December 9 and 17, our researchers collected [24,657 compiled exploitation artifacts associated with NemesIIS](https://www.reversinglabs.com/blog/threat-researchers-notebook-what-24000-compiled-exploitation-dlls-reveal-about-nemesiis-attacks), a critical vulnerability affecting classic ASP.NET. Approximately one-quarter of the artifacts were probes. The remainder showed activity including command execution, theft of secrets and configuration data, and malicious payload delivery.

What makes this research particularly useful for defenders is that the compiled files preserve evidence of activity that conventional IIS logging can miss. Analyzing the files themselves helped our researchers establish what was happening beyond the initial vulnerability probe and provided an additional source of evidence for teams investigating potential compromises.

The dataset doesn’t represent 24,657 unique victims, but it does illustrate how rapidly exploitation artifacts can accumulate following disclosure.

## Plot twist: The cryptographic clock is ticking

In December, [Anthropic and OpenAI reported](https://www.anthropic.com/news/joint-statement-cryptography) that testing unreleased AI models had exposed weaknesses in certain cryptographic systems. Both companies emphasized that the findings did not represent an immediate threat to the public or undermine NIST’s post-quantum cryptography standards. This is far from a quantum computing breakthrough, but it reinforces the importance of preparing for changing cryptographic risks.

For enterprises planning to transition to post-quantum cryptography, one of the biggest challenges is understanding where cryptography exists across their software environments, including internally developed applications, open-source dependencies, and commercial software. [Building cryptographic visibility](https://www.reversinglabs.com/cbom-for-pqc-readiness) now will help those organizations manage the complexity of migration as standards and technologies evolve.

## Coming in 2027: AI vs. AI

One of the most interesting developments heading into 2027 is the growing role of AI on both sides of cybersecurity. Attackers aren’t just using AI to automate intrusions, they’re exploring how AI can help them discover vulnerabilities and develop malware, and automate intrusions, On the other end of the spectrum, defenders are using AI to accelerate investigations, improve detection, and battle the growing workload being placed on security analysts.

On both sides, so much of the conversation around AI in cybersecurity focuses on the capabilities of individual models. We believe the quality, depth, and reliability of the intelligence powering them will be equally important. AI-powered security systems need access to comprehensive data about software, both malicious and legitimate, if they are to assess threats effectively.

This is one reason we are excited about ReversingLabs’ participation in the [NVIDIA Nemotron Coalition](https://nvidianews.nvidia.com/news/nvidia-open-models-advance-frontier-for-enterprises-and-industries), which gives us the opportunity to share our threat intelligence corpus for the development of future cybersecurity AI capabilities.

## Five cybersecurity priorities for 2027

Based on what our researchers observed in 2026, we believe security leaders should focus on five areas in the year ahead.

1\. **Establish trust across the software supply chain**. Expand security controls beyond internally developed applications to include commercial software, open-source packages, updates, and AI components.

2\. **Look beyond traditional malware detection**. Combine behavioral analysis with deep file inspection to identify malicious capabilities, even when malware remains dormant or changes its appearance.

3\. **Secure the AI supply chain**. Verify the models, agent skills, scripts, tools, and software dependencies powering enterprise AI applications.

4\. **Prioritize actively exploited vulnerabilities**. Use threat intelligence to inform remediation decisions rather than relying exclusively on severity or age.

5\. **Build a data foundation for AI-powered cyber defense**. Invest in reliable, comprehensive threat intelligence that supports accurate investigations and security decisions.

The intrusions we observed this year may establish footholds attackers exploit well into 2027.

## Our 2026 in numbers

Here are a few numbers that stood out to our researchers and customers this year.

-   450 billion+ file reputation records powering ReversingLabs threat intelligence.
-   184 ARTEX programs analyzed by our threat researchers.
-   Approximately 1,680 higher-confidence malicious files referencing LLM APIs through October 24 (estimated; not proof of AI use).
-   24,657 NemesIIS compiled exploitation artifacts collected between December 9 and 17.

One global bank reduced third-party risk assessment timelines from 12 weeks to two weeks, and a municipality reduced time spent approving employee software by 87.5%. These customer results illustrate why security teams are placing greater emphasis on how efficiently they can verify the software entering their organizations.

## Looking ahead

Many of the cybersecurity challenges we experienced in 2026 will become more pronounced as organizations expand their use of AI and depend on increasingly complex software ecosystems. Security teams will need to establish trust across those environments while keeping pace with evolving and increasingly automated threats.

At ReversingLabs, we see three interconnected priorities shaping the future of cybersecurity: trusted software, healthy files, and assured AI. Each requires organizations to develop a better understanding of the technology they rely on, from the components inside commercial applications to the files moving across their networks and the dependencies powering AI systems.

We look forward to continuing our research in these areas and sharing our findings with the cybersecurity community in 2027. Stay tuned for our upcoming Software Supply Chain Security Report.

Explore the [2026 Software Supply Chain Security Report](https://www.reversinglabs.com/sscs-report) or check open-source packages for free through [Spectra Assure Community](https://secure.software/).

Tags:[Threat Research](https://www.reversinglabs.com/blog/tag/threat-research)

![Tyler Suss](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/63f6c1ea8366f44e.jpg) ![2026 Wrapped: The cyberattacks and trends that defined the year](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/c7bb26881e6cb82f.jpg)

### Keep learning

-   **Update your AppSec strategy:** AI has collapsed the exploit window. Now the patch is the payload. RL CEO and co-founder [**Mario Vuksan explains in this analysis**](https://www.reversinglabs.com/resources/the-patch-is-the-attack-payload).
-   **Get up to speed on the agentic SOC** in this webinar: [**Autonomy, Not Autopilot: Talking Agentic SOC**](https://www.reversinglabs.com/events/autonomy-not-autopilot-agentic-soc). Plus: Learn about the new [**Agentic SOC Alliance**](https://www.businesswire.com/news/home/20260722726319/en/ExtraHop-Launches-the-Agentic-SOC-Alliance-to-Validate-a-Shared-Operating-Model-for-Machine-Speed-Defense).
-   **Get on top of Malware-as-a-Service** with RL's report, [**"Copy, Paste, Compromise: The Tale of ClickFix"**](https://www.reversinglabs.com/clickfix) — and grab the [**related YARA rule**](https://github.com/reversinglabs/reversinglabs-yara-hunting-rules/blob/main/yara/HTML.Hunting.ClickFix.yara).
-   **Learn how Gartner®** named [**RL a supply chain security 'visionary.'**](https://www.reversinglabs.com/blog/gartner-rl-sscs-visionary-mario-vuksan) **Download:** [**Gartner® Magic Quadrant™ for Software Supply Chain Security**](https://www.reversinglabs.com/2026-gartner-sscs-magic-quadrant)**.**
-   **Take a deep dive** on the state of software security with [**RL's Software Supply Chain Security Report 2026**](https://www.reversinglabs.com/sscs-report)**. Plus:** See the [**the webinar discussing the findings**](https://www.reversinglabs.com/events/inside-the-2026-software-supply-chain-security-report).

* * *

*Explore RL's Spectra suite:* [*Spectra Assure*](https://www.reversinglabs.com/products/software-supply-chain-security) *for software supply chain security,* [*Spectra Detect*](https://www.reversinglabs.com/products/spectra-detect) *for scalable file analysis,* [*Spectra Analyze*](https://www.reversinglabs.com/products/spectra-analyze) *for malware analysis and threat hunting, and*

Instagram

[YouTube](https://www.youtube.com/user/reversinglabs)

[Bluesky](https://bsky.app/profile/reversinglabs.com)

*Spectra Intelligence*

*for reputation data and intelligence.*

![Top Trend: LLM References](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/d14cd3dd8610b679.png) ![Breakout Artist: ARTEX](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/64bafe8060b14c0a.png) ![Most Played Track: Hijacked Artists](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/94bf073b9119556e.png) ![Unexpected Collaboration: PromptMink](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/5a1bae901d19fe87.png) ![Engine Diagnostics Updater](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/a6c23a37fd9328b7.png) ![Top Remix new malware new hash](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/d9899821b35f1793.png) ![The Shrinking Exploit Window](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/0a7405ee85762f0d.png) ![Fastest Climber: NemesIIS](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/2602427e18c0bc21.png) ![Plot Twist: The PQC Clock is Ticking](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/07a7306790f32656.png) ![Coming in 2027: AI vs. AI](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/926464c86daeeeaf.png) ![Five cybersecurity priorities for 2027](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/5f5a9e2fd4c72684.png) ![Our 2026 in numbers](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/f457b04e91757b13.png) ![Looking ahead](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/ffdc38183a276dde.png)

### Topics

### Threat Researcher's Notebook: NukeRAT

Threat actors have been using the NemesIIS vulnerability to deploy the NukeRAT C2 framework. RL has identified three modified versions of it, and discovered that its servers also hosted AI-driven offensive tools, including ARTEX.

[Learn More about Threat Researcher's Notebook: NukeRAT](https://www.reversinglabs.com/blog/threat-researchers-notebook-nukerat)

[Threat Researcher's Notebook: NukeRAT](https://www.reversinglabs.com/blog/threat-researchers-notebook-nukerat)

### Threat Hunters Notebook: How ‘Stack Strings’ Work

A common defense evasion technique known as “stack strings” obfuscates the characters of a string the malware needs to use. Here’s how it works.

[Learn More about Threat Hunters Notebook: How ‘Stack Strings’ Work](https://www.reversinglabs.com/blog/threat-hunters-notebook-how-stack-strings-work)

[Threat Hunters Notebook: How ‘Stack Strings’ Work](https://www.reversinglabs.com/blog/threat-hunters-notebook-how-stack-strings-work)

### Threat Bulletin: Attack Script and PoC Exploit Implementations for Node.js V8 JSON.parse Vulnerability

ReversingLabs has identified a Python attack script related to the recent Node.js V8 JSON.parse vulnerability, which allows for remote code execution.

[Learn More](https://www.reversinglabs.com/blog/threat-bulletin-attack-script-and-poc-exploit-implementations-for-nodejs-v8-jsonparse-vulnerability)

about Threat Bulletin: Attack Script and PoC Exploit Implementations for Node.js V8 JSON.parse Vulnerability

[Threat Bulletin: Attack Script and PoC Exploit Implementations for Node.js V8 JSON.parse Vulnerability](https://www.reversinglabs.com/blog/threat-bulletin-attack-script-and-poc-exploit-implementations-for-nodejs-v8-jsonparse-vulnerability)

![Threat Researcher's Notebook: NukeRAT](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/c8378da0a62c0998.jpg) ![Threat Hunters Notebook: How ‘Stack Strings’ Work](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c54b4656e05004b6.jpg) ![Threat Bulletin: Attack Script and PoC Exploit Implementations for Node.js V8 JSON.parse Vulnerability](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dba3a4042f991fc2.jpg)
