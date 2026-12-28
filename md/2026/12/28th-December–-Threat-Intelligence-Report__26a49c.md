---
title: 28th December– Threat Intelligence Report
source: https://research.checkpoint.com/2026/28th-december-threat-intelligence-report-2/
source_host: research.checkpoint.com
clip_date: 2026-12-28T23:54:49+08:00
trace_id: 3442ce1a-62ad-4e86-ae8f-76dd2a2a3e49
content_hash: 0ee90d5f0fe701a0dc58f874a3b686cb2410ccdc338d0b40bbacca46576a5eab
status: synced
tags: []
series: null
feed_source: Check Point Research
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44475244-d011-81b3-b87e-c98568275e47
ioc:
  cves:
    - CVE-2026-121278
    - CVE-2026-125351
    - CVE-2026-145459
    - CVE-2026-149407
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

For the latest discoveries in cyber research for the week of 28th December, please download our [Threat Intelligence Bulletin](https://research.checkpoint.com/wp-content/uploads/2026/12/Threat_Intelligence_News_2026-12-28.pdf).

**TOP ATTACKS AND BREACHES**

-   Cryptocurrency exchange Coinbase [confirmed](https://securityaffairs.com/206468/cyber-crime/attackers-exploit-coinbase-software-flaw-to-steal-85-million.html) that attackers exploited a platform bug to steal corporate funds. The theft was estimated at $85.6 million across 40 wallets. Coinbase did not confirm that figure but said it had patched the flaw and that customer accounts and funds were unaffected.
-   Japan’s Digital Agency [disclosed](https://www.digital.go.jp/press/20261225_01) a breach affecting two application systems connected to Mynaportal, Japan’s online government services portal. The incident potentially exposed personal information belonging to approximately 300,000 individuals, including national identification numbers for 9,000 people and bank account numbers for 11,000 others.
-   American healthcare provider Orlando Health [disclosed](https://www.orlandohealth.com/updates) a cyberattack involving the AI-powered hacking tool ARTEX, prompting the organization to take several IT systems offline. The incident disrupted electronic systems and telephone services across its hospital network, forcing medical personnel to adopt alternative procedures while recovery efforts continued.
-   Ivanti [suspended](https://cyberscoop.com/ivanti-itsm-cloud-offline-artex-ai-attack-storm-3429/) all cloud environments for its IT Service Management platform after attackers used the ARTEX AI tool to abuse legitimate platform functions. Hundreds of customers reported attempted exploitation. Ivanti advised commercial customers to treat credentials they had shared with the company as compromised.

**AI THREATS**

-   Researchers [identified](https://hunt.io/blog/ai-agents-targeting-aerospace-defense-suppliers) AI agents targeting more than 130 defense, aerospace and research organizations in the US and Europe. Records on exposed servers showed agents selecting targets and testing vulnerabilities under human supervision. The researchers also reported that attackers gained administrative access to 138 Artifactory servers.
-   Researchers [analyzed](https://www.microsoft.com/en-us/security/blog/2026/12/23/behind-the-prompts-what-agentic-attackers-own-conversations-reveal/) conversations and files from publicly accessible attacker-controlled servers. In one case, they estimated that a CyberStrikeAI operation targeting 25 hostnames belonging to financial institutions incurred about $30 in AI model costs over five days. In a separate ARTEX case, a recovered task summary indicated that attackers exported approximately 19.25 million database records in nine minutes from what researchers believe was a single financial institution.
-   PaperCut [warned](https://securityaffairs.com/206388/security/papercut-warns-of-exploit-chains-targeting-internet-exposed-servers.html) that attackers are using AI to develop and execute multistage attacks against publicly accessible PaperCut NG and MF print servers. The company urged customers to disconnect exposed servers and check for signs of compromise ahead of security updates scheduled for December 29.

**VULNERABILITIES AND PATCHES**

-   IBM [disclosed](https://www.ibm.com/support/pages/node/7301976) CVE-2026-125351 (CVSS 9.8), a critical vulnerability affecting its Security Verify Access and Verify Identity Access enterprise authentication platforms. The flaw allows unauthenticated remote attackers to execute arbitrary system commands. IBM released versions 10.0.9.5 and 11.0.4 to address the vulnerability.
-   Apple [patched](https://support.apple.com/en-euro/150281) CVE-2026-145459 (CVSS 7.0), a MobileBackup vulnerability affecting iPhones and iPads that could allow arbitrary code execution through malicious SQLite databases. The flaw may have been exploited in sophisticated attacks against specific individuals. Apple released iOS 27.3.1 and iPadOS 27.3.1 to address the vulnerability.
-   Adobe [released](https://www.adobe.com/trust/security/products/experience-manager/apsb26-199) security updates addressing CVE-2026-121278 (CVSS 9.9), a critical path traversal vulnerability affecting Adobe Experience Manager 6.5 and 6.5 LTS. The flaw could allow authenticated attackers with limited privileges to execute arbitrary code. Adobe reported no evidence of exploitation in the wild.
-   The Apache Software Foundation [disclosed](https://infra.apache.org/blog/security-notice-2026.html) CVE-2026-149407, a remote code execution vulnerability in its Syncope identity management platform. Attackers exploited the flaw through a publicly accessible demonstration instance to access Apache’s internal systems, backups and credentials. Apache addressed the vulnerability in versions 4.1.5 and 4.2.0.

**THREAT INTELLIGENCE REPORTS**

-   Researchers [documented](https://www.gendigital.com/blog/insights/research/lazarus-blindingcan-attack-chain) how North Korea’s Lazarus group deployed a rewritten BLINDINGCAN backdoor during a November intrusion in Japan. The malware supports 35 commands, including functions for reconnaissance, credential theft and keystroke logging. Investigators identified related activity on two additional computers in Japan and the Philippines.
-   Bangladesh’s government incident response team [warned](https://cirt.gov.bd/media?id=.pdf%2FADV-2026-12-23_160802-0.pdf#page=2) of an espionage campaign targeting government, defense and diplomatic organizations. Attackers disguised Windows shortcuts as official presentations to deliver a previously undocumented DeskRAT variant. The backdoor lets operators browse directories, transfer files and execute programs on compromised computers.
-   The US Department of Justice [unsealed](https://www.justice.gov/opa/pr/two-members-shinyhunters-hacking-group-and-founders-breachforums-indicted) an indictment against two alleged members of the ShinyHunters cybercrime group and operators of BreachForums. The defendants allegedly participated in stealing data from over 60 companies and operating the underground marketplace, which attracted more than 292,000 members by March 2025.
-   Researchers [identified](https://www.kaspersky.com/blog/coruna-darksword-iphone-social-media-hijacking/58927/) a campaign using the Coruna and DarkSword exploit kits against iPhones. Coruna targets vulnerable versions of iOS 13 through 17, while DarkSword can compromise devices running vulnerable versions of iOS 18. The attackers targeted photos, passwords, and cryptocurrency wallet data.

The post [28th December– Threat Intelligence Report](https://research.checkpoint.com/2026/28th-december-threat-intelligence-report-2/) appeared first on [Check Point Research](https://research.checkpoint.com/).
