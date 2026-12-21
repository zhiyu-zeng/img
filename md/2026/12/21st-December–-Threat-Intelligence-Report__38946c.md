---
title: 21st December– Threat Intelligence Report
source: https://research.checkpoint.com/2026/21st-december-threat-intelligence-report/
source_host: research.checkpoint.com
clip_date: 2026-12-22T04:14:09+08:00
trace_id: 7e1df075-b1b0-40cc-8f5d-af99dae67e9c
content_hash: 6959d16ccb0e61479ed00081e9577357b0c8a40d5b6a9d00a83a4fabc9987bf7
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
notion_page_id: 43d75244-d011-8193-b5de-e5148b1115ef
ioc:
  cves:
    - CVE-2026-127507
    - CVE-2026-131524
    - CVE-2026-151084
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

For the latest discoveries in cyber research for the week of 21st December, please download our [Threat Intelligence Bulletin](https://research.checkpoint.com/wp-content/uploads/2026/12/Threat_Intelligence_News_2026-12-21.pdf).

**TOP ATTACKS AND BREACHES**

-   The U.S. Social Security Administration suspended digital connections to state agencies after AI-backed attacks [disrupted](https://therecord.media/social-security-cuts-links-to-state-systems-unemployment) 17 state unemployment systems, aiming to prevent incidents from spreading through systems used to verify applicants’ identities. At least seven states shut systems down, including Maryland, where residents temporarily could not file unemployment claims.
-   Polish oil and gas giant Orlen [suffered](https://www.darkreading.com/cyberattacks-data-breaches/hackers-hit-2-polish-energy-companies-disruption) a ransomware attack, disrupting fuel distribution and card payments at stations across Poland and neighboring markets. Separately, utility Tauron reported unauthorized access to customer data and suspended online and app payments, but authorities said its operations were unaffected.
-   Singapore’s Changi Airport [reported](https://hackread.com/singapore-changi-airport-breach-passport-data-stolen/) a data breach affecting about 1.7 million passengers, whose flight-booking information and passport details were stolen from a cloud environment. The company said no banking or payment-card data was compromised, and aviation authorities confirmed flight operations and safety systems remained unaffected.
-   Database program Redis [confirmed](https://redis.io/blog/security-incident-redis-development-systems-122026/) that attackers used compromised GitHub tokens to run malicious workflows in its software repositories. The attackers obtained credentials and copied 8.4 MB of backup data from 26 customer databases. According to Redis, its review of software releases was completed and no evidence of tampering was found.

**AI THREATS**

-   Check Point [published](https://blog.checkpoint.com/ai-security/ai-security-predictions-2027/) its review of AI security in 2026 and eight predictions for 2027, finding that many major AI security story of the year came down to the access given to AI agents. The review notes that the longest tasks frontier models can complete on their own grew from about five hours to an estimated 40 hours in a year. Predictions include AI-related vulnerabilities doubling and a single malicious AI agent add-on affecting thousands of organizations.
-   Researchers [documented](https://socradar.io/blog/oktos-agentic-c2-framework/) the use of Oktos, an AI-assisted attack framework, in intrusions targeting Indonesian payment gateways, online retailers and gambling sites. Once attackers gain access, the framework’s AI assistant can map internal systems, identify ways to expand access and help operators move between compromised machines.
-   Researchers [demonstrated](https://bloom.security/blog/skill-rotsquatting) how AI agents at Fortune 500 companies could download untrusted software through outdated installation instructions. They registered unclaimed package names referenced by existing agent skills and published harmless packages. The packages recorded more than 200,000 downloads in the first 48 hours.

**VULNERABILITIES AND PATCHES**

-   Cisco [disclosed](https://www.cert.europa.eu/publications/security-advisories/2026-028/pdf#page=1) active exploitation of CVE-2026-131524 (CVSS 10.0), a critical buffer overflow vulnerability in the VPN web server of Secure Firewall ASA and FTD devices. Attackers can send crafted HTTP requests to crash affected devices or execute code with root privileges.
-   Oracle [patched](https://digital.nhs.uk/cyber-alerts/2026/cc-4922) CVE-2026-127507 (CVSS 9.8), a critical Oracle Database vulnerability that allows remote attackers with network access to the database to execute code without authentication. The December 15 security update addresses the flaw, which affects the XML Database component in releases through version 23.26.3.

*Check Point IPS provides protection against this threat* *(**Oracle Database Server Authentication Bypass (CVE-2026-127507))*

-   GitLab [released](https://docs.gitlab.com/releases/patches/patch-release-gitlab-19-6-4-released/) security updates for a critical vulnerability in the bundled ExifTool library (CVE-2026-151084). Under certain conditions, processing a specially crafted image could allow attackers to execute Perl code. GitLab secured its hosted service and issued Community and Enterprise Edition versions 19.6.4, 19.5.11 and 19.4.13.
-   PHP developers [patched](https://thehackernews.com/2026/12/php-patches-four-potential-rce-flaws.html) 15 vulnerabilities across supported releases, including five critical flaws. Two bugs in the Apache module, present since 2003 and 2005, allow unauthenticated attackers to execute commands under specific configurations. Fixed versions include PHP 8.2.37, 8.3.38, 8.4.29, 8.5.14 and 8.6.1.

**THREAT INTELLIGENCE REPORTS**

-   Check Point [published](https://blog.checkpoint.com/security/check-points-cybersecurity-predictions-2027-security-at-machine-speed-and-the-ten-shifts-cisos-and-boards-must-prepare-for/) its ten Cybersecurity Predictions for 2027, warning that AI will push security to machine speed and attackers will exploit flaws faster than teams can patch them. The report notes more than 100,000 CVEs were published by mid-November 2026, more than double 2025’s total. It also predicts that autonomous AI agents will become a new category of privileged insider risk.
-   Researchers [identified](https://cybersecuritynews.com/nepal-government-email/) a campaign by Chinese espionage group StormBamboo that hijacked a Nepalese provincial government email account and sent fake flood-victim appeals to more than 200 targets, primarily Tibetan and Nepalese organizations. The messages delivered Windows malware that installed the SLIVER backdoor, providing attackers remote access.
-   Researchers [tracked](https://www.microsoft.com/en-us/security/blog/2026/12/14/agentic-offensive-framework-used-software-supply-chain-attack-affecting-hundreds/) a supply-chain malware campaign that used DEUTZ SerDia engine-diagnostic updates to deliver credential-stealing malware to more than 1,000 Windows devices across hundreds of enterprises. The scripts targeted browser passwords, login sessions, cloud and developer credentials, and remote-access settings.
-   Researchers [uncovered](https://www.iru.com/blog/randapp-iranian-espionage-campaign) RandApp, a suspected Iranian espionage campaign impersonating the Atlantic Council and CBS News to distribute Windows and macOS backdoors. The operation uses fraudulent meeting invitations and media interview requests to target policy experts, former government officials and think-tank researchers.

The post [21st December– Threat Intelligence Report](https://research.checkpoint.com/2026/21st-december-threat-intelligence-report/) appeared first on [Check Point Research](https://research.checkpoint.com/).
