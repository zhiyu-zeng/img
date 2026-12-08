---
title: Answering the NSA's Post-Quantum Call | How SentinelOne Helps Customers Find Weak Encryption
source: https://www.sentinelone.com/blog/answering-the-nsa-s-post-quantum-call-how-sentinelone-helps-customers-find-weak-encryption/
source_host: www.sentinelone.com
clip_date: 2026-12-09T00:51:23+08:00
trace_id: 605eaa00-1dfa-4834-9435-465e88f579e3
content_hash: 1d283b4ce4cf331b5ec68a44a9b48c9f9ab4ba66adc116f483d22068d0cafb8b
status: synced
tags: []
series: null
feed_source: SentinelOne Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43075244-d011-8183-b86a-d2934915aaa5
ioc: null
---

## Executive Summary

On December 2, 2026, the NSA [advised](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/) users of National Security Systems to immediately accelerate their move to post-quantum cryptography (PQC). The agency cites recent discoveries by frontier AI developers that affect the security of some cryptography in use, alongside the existing threat from quantum computing. It also states that adversaries are already collecting encrypted data to decrypt once they can. The advisory, [Immediate Actions to Push Toward Post-Quantum](https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF) (PP-26-4956), provides six steps organizations need to implement right away.

Two days earlier, Anthropic released four theoretical papers on lattice cryptography, the math behind the newest NIST PQC standards. An outside panel of cryptographers found the attack far too costly to threaten those standards and recommended continuing the transition. On December 2, the Office of the National Cyber Director (ONCD), the NSA, and CISA [assessed](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662453/joint-statement-from-oncd-nsa-and-cisa-on-recent-advances-in-cryptographic-and/) that recent advances do not pose an immediate, widespread threat, but urged organizations to accelerate advanced encryption upgrade efforts. Amazon, Anthropic, Apple, Cloudflare, Google, Microsoft, OpenAI, and Oracle [backed](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography) a rapid move to the NIST standards the same day.

Existing SentinelOne® customers and partners can use the new Cryptography Exposure and PQC Readiness dashboard in the Singularity™ Console's Dashboard Library. The dashboard inventories the state of encryption on every asset where a SentinelOne agent is deployed, combining EDR data the agent already collects with RemoteOps scripts that run on Windows, macOS, and Linux workstations and servers. It reports where quantum-vulnerable keys and certificates sit, which key-exchange settings each host allows, which crypto libraries are in use, and which hosts were scanned. Eight new Event Search hunt queries show which hosts, users, and applications create keys, open encrypted connections, or change TLS settings. Singularity Cloud Native Security flags cloud resources with outdated TLS or missing encryption in transit, and Application Inventory lists the endpoints running each version of OpenSSL.

This report, current as of December 3, 2026, details what was disclosed, which encryption is exposed, and what to do now. It also shows how SentinelOne customers can use the Cryptography Exposure and PQC Readiness dashboard, eight new Event Search hunt queries, Cloud Native Security, and Application Inventory to find weak encryption across workstations, servers, and cloud accounts.

## Key Highlights

-   **AI is now doing cryptanalysis.** Anthropic's repository credits an internal research Claude model with its November 30 lattice results. U.S. agencies say American AI companies have disclosed discoveries that affect some cryptography in use.
-   **The post-quantum standards still hold.** Against ML-KEM and ML-DSA, the new quantum attack needs vastly more computation than earlier attacks, according to the Cryptography Incident Review Group. The group recommends continuing the transition already in progress.
-   **TLS 1.3 is the fastest win.** The NSA advisory calls TLS server upgrades an immediate risk reduction that often needs only configuration changes. The hybrid key exchange it points to runs on TLS 1.3 only.
-   **Your SentinelOne deployment can start the inventory.** Customers can use SentinelOne to identify the TLS versions currently present in their environment, providing a valuable starting point for inventory mapping.
-   **Hardware limitations influence available options.** Firmware signatures and hardware roots of trust may be difficult to update throughout a device's lifespan. Buying without quantum-resistant protection can force a costly replacement.
-   **Deadlines are already set.** New National Security System acquisitions must meet CNSA 2.0 from January 1, 2027. Executive Order 14412 requires post-quantum key establishment on federal high-value assets by December 31, 2030.

**Organizations should take the following steps immediately:**

-   Inventory every system that uses public-key cryptography, starting with TLS, SSH, VPNs, certificates, and code signing. Begin with the Cryptography Exposure and PQC Readiness dashboard and the eight SentinelOne hunt queries, then add the Cloud Native Security misconfigurations export and an Application Inventory search for OpenSSL.
-   Move internet-facing TLS services to TLS 1.3 and enable hybrid ML-KEM key exchange where products support it.
-   Require post-quantum support in every new hardware and software purchase.

## What Happened

On November 30, 2026, Anthropic released [four theoretical papers](https://github.com/anthropics/formal-math/tree/main/lattices) on lattice cryptography, and its repository states that an internal research Claude model discovered the results. The main paper gives a quantum algorithm that solves some of the problems behind ML-KEM and ML-DSA asymptotically faster than earlier methods. [Anthropic states](https://x.com/AnthropicAI/status/2127538548119339339) that the gain appears only at key sizes far larger than those in use, and that at real-world sizes the method is dramatically slower than existing attacks.

Anthropic still ranks ML-KEM and ML-DSA among the strongest public-key algorithms available. It also says the results lower its long-term confidence in structured lattices, the math both standards use, while its other three papers raise its confidence in unstructured lattices.

Anthropic shared the results with members of the [Cryptography Incident Review Group](https://cirg.org/statements/1/) (CIRG), a panel of academic and industry cryptographers, on November 16. CIRG's November 30 assessment calls the attack's cost galactic at current ML-KEM and ML-DSA parameters and finds no improvement in classical attacks on mainstream lattice systems. It also expects the attack to improve in the near future. [Cloudflare](https://blog.cloudflare.com/pq-is-still-safe/) estimates that a straightforward implementation needs at least billions of logical qubits, while today's quantum computers have on the order of thousands.

On December 2, ONCD, the NSA, and CISA said in a joint statement that frontier models have solved previously unsolved mathematics problems with real implications for cryptography. They assess, in consultation with the companies, that recent advances do not present an immediate and widespread threat, and they call widespread SI use by cybercriminals and adversaries inevitable. The NSA's own release that day calls the disclosures, together with quantum computing, a significant threat to cryptographic systems that protect sensitive information.

The UK's [NCSC](https://www.ncsc.gov.uk/news/ncsc-advises-urgent-action-on-migration-to-post-quantum-cryptography) told organizations with high-value data or critical systems to finish their highest-priority PQC actions by January 1, 2031. On December 3, [Cloudflare](https://blog.cloudflare.com/project-quantum-leap/) moved its target for being fully post-quantum from 2029 to 2027, citing AI-accelerated research.

## What Is at Risk

The quantum threat falls on public-key cryptography. [Microsoft](https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389) describes it as attackers collecting encrypted network data now and later breaking the RSA, elliptic curve, and Diffie-Hellman cryptography that protected it. [Cloudflare](https://blog.cloudflare.com/pq-2024) counts symmetric cryptography as already post-quantum secure, so the work sits in key exchange and signatures.

Key exchange carries the threat today. [Google](https://blog.google/innovation-and-ai/technology/safety-security/cryptography-migration-timeline/) treats store-now-decrypt-later attacks on encryption as a current threat, and signatures as a future one that organizations must address before a cryptographically relevant quantum computer exists. [Executive Order 14412](https://www.whitehouse.gov/presidential-actions/2026/06/securing-the-nation-against-advanced-cryptographic-attacks/) splits its deadlines the same way, and [Microsoft](https://www.microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts/) and Google both target 2029 for their own products.

On the browser side, 73% of human traffic to Cloudflare is post-quantum encrypted. The servers organizations run often need an upgrade or a setting first. Windows 11 and Windows Server 2025 gained hybrid ML-KEM key exchange in TLS 1.3 with July 2026 updates, and Microsoft leaves it off by default. [OpenSSH](https://www.openssh.com/txt/release-10.0) uses hybrid ML-KEM key exchange by default from version 10.0, released April 9, 2025.

Devices change slowest. The NSA warns that firmware signatures and hardware roots of trust may be difficult to update, and that devices bought without quantum-resistant protection can require costly hardware replacement.

### Deadlines Already Set

| Organization | Requirement | Deadline |
| --- | --- | --- |
| U.S. National Security Systems (CNSA 2.0) | New acquisitions must be CNSA 2.0 compliant | January 1, 2027 |
| U.S. federal agencies (EO 14412) | High-value assets and high-impact systems use PQC for key establishment | December 31, 2030 |
| U.S. federal agencies (EO 14412) | High-value assets and high-impact systems use PQC for digital signatures | December 31, 2031 |
| U.S. federal contractors (EO 14412) | Comply with NIST FIPS, including PQC algorithms | December 31, 2030 |
| U.S. Department of War (PQC Strategy) | All systems support PQC or are phased out | December 31, 2030 |
| UK NCSC | Highest-priority migration actions complete | January 1, 2031 |

## Recommended Mitigations

The following recommended mitigations are not meant to be resolved overnight, but rather should be viewed as a roadmap for migration, hardening, and upgrades. The NSA orders its six actions to deliver the broadest quick wins first, with inventory as the starting priority.

### Inventory Where Cryptography Is Used

-   List every internet-facing and internal system that uses TLS, IPsec, SSH, certificates, code signing, Wi-Fi, or identity credentials.
-   Record the algorithms each one uses for key establishment, signatures, and certificates. Flag those CNSA 2.0 and CNSA 1.0 do not approve, which the advisory lists as DSA, EdDSA, elliptic curves other than P-384 or P-521, deprecated Diffie-Hellman groups, and pairing-based cryptography.
-   Keep the result as a product list with make, model, patch level, and owner. Rank it by how long the data each system protects must stay confidential.

### Upgrade Key Exchange on TLS, SSH, and VPNs

-   Move TLS servers, load balancers, and reverse proxies to TLS 1.3, internet-facing services first. Enable post-quantum options where products offer them and the strongest approved classical options where they do not.
-   Configure hybrid key exchange according to RFC 10024. On Windows, install the July 2026 update and enable the hybrid group, for example with Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0. National Security System owners need the [CNSA 2.0](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0_FAQ_.PDF) profile, which specifies ML-KEM-1024.
-   Turning off TLS 1.2 cuts off clients that support nothing newer, so measure negotiated versions in your logs first. Use the [NCSC PQC profiles for TLS](https://www.ncsc.gov.uk/blogs/post-quantum-updates-to-our-tls-guidance) as a configuration reference.
-   Upgrade OpenSSH servers and clients to 10.0 or later, and ask VPN vendors which release adds hybrid ML-KEM to IPsec.

### Replace Certificates and Signing Keys

-   Stand up post-quantum certificate authorities and roots of trust, or ask the provider that runs them for its plan. When updating roots, the advisory sets RSA 3072 or P-384 as the base size, with 2048-bit RSA only where legacy support requires it.
-   Reissue certificates that rely on deprecated algorithms, re-sign software, firmware, and update packages with approved algorithms, and remove old trust anchors from configurations.

### Make Post-Quantum a Purchase Requirement

-   Write CNSA 2.0 or NIST PQC support into acquisitions, and give priority to devices with quantum-resistant firmware signatures and roots of trust.
-   Ask vendors the [post-quantum questions](https://www.cyber.gov.au/publication/post-quantum-questions-to-ask-your-vendors) the NSA advisory references, and ask cloud providers for their PQC plans, as the NCSC advises.
-   Require headroom for cryptographic agility: processing power, memory, and capacity for future algorithm updates. CIRG adds two choices: the highest security level each application supports, and hybrids that combine different mathematical foundations.

### Isolate What Cannot Be Upgraded

-   Segment systems that cannot move, write a mitigation plan for each, and budget for hardware replacement where needed.
-   Monitor live traffic for sessions that still negotiate weak legacy cryptography.

### Confirm Agent Coverage Where Encryption Terminates

-   Confirm the agent is deployed and healthy on servers that terminate TLS, SSH bastions and jump hosts, and build servers that sign code. Application Inventory is only as complete as that coverage.

## Find Weak Cryptography with SentinelOne

Existing SentinelOne customers and partners can use the new Cryptography Exposure and PQC Readiness dashboard in the Singularity Console's Dashboard Library. It inventories the state of encryption on every asset where a SentinelOne agent is deployed, combining EDR data with RemoteOps scripts that run on Windows, macOS, and Linux workstations and servers. Eight new out-of-the-box hunt queries in Event Search show where keys are created, encrypted connections open, and TLS settings change. Singularity Cloud Native Security covers cloud accounts. Application Inventory and the Cipher Suite Check Utility add detail on libraries and individual hosts, and Singularity AI SIEM reports on the TLS versions and key exchanges that your network devices log.

### Cryptography Exposure and PQC Readiness Dashboard

Existing SentinelOne customers and partners can leverage a new Cryptography Exposure and PQC Readiness custom dashboard in the [Singularity Console’s Dashboard Library](https://community.sentinelone.com/s/article/000008682). Driven by collected EDR data and RemoteOps scripts that run on Windows, Mac, and Linux workstations and servers, the dashboard fully inventories the state of encryption technology across every SentinelOne-protected asset. It enables teams to pinpoint every public key, certificate, and key-exchange setting on your SentinelOne endpoints, see which ones a quantum computer or a new attack could break, and can help track your migration to post-quantum cryptography. Additional information about the dashboard, including its three tabs, can be found below.

**Runtime overview:** Shows cryptography in use right now, from native EDR telemetry, so it works before any script runs.

![encryption1.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f4434dd71f2525c8.jpg)

-   Tiles count hosts loading end-of-life OpenSSL 1.x, hosts with private key export activity, hosts forcing legacy algorithms or protocols, and hosts with crypto configuration changes. Each tile shows the change from the previous period.

-   Below the tiles, a chart shows which processes load which crypto libraries. Tables list hosts for the SOC to follow up.
    
-   Command lines are matched but never displayed. Results are candidates, not confirmed algorithm use.
    

**RemoteOps inventory:** Displays details gathered from hosts via RemoteOps scripts, including key details and hosts that are already leveraging post-quantum cryptography (PQC).

![encryption2.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e45710f4913c84f9.jpg)

-   Tiles show hosts with quantum-vulnerable public keys, distinct quantum-vulnerable keys, hosts already using post-quantum or hybrid cryptography, and hosts that returned a scan summary.

-   A funnel shows how many hosts have reached each step of the migration to post-quantum cryptography.
    
-   Every record names the math it depends on, so if one family weakens, every affected host and key can be found. NIST IR 8547 deprecates quantum-vulnerable public-key algorithms after 2030 at every key size, so a larger RSA key is not a migration.
    

**Migration planning:** Displays details including role, certs, and configurations on hosts that could be quantum-vulnerable.

![encryption3.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e0208dc95d8079c8.jpg)

-   Quantum-vulnerable hosts by role and assumption. Key establishment comes first because of harvest-now, decrypt-later risk.

-   Quantum-vulnerable certificates by expiry year, as natural replacement points.
    
-   Hosts by key-exchange configuration, and crypto components by whether they support post-quantum.
    
-   The tab ties these to the deadlines already set: post-quantum key establishment by December 31, 2030, and signatures by December 31, 2031, under EO 14412.
    

## Remote Script Orchestration Configuration for Dashboards

The Remote Script Orchestration (RSO) capability in the Singularity platform runs scripts on endpoints from the SentinelOne console and collects the results in one place. Data Collection Scripts, the part of RemoteOps included with Singularity Complete, run SentinelOne-published scripts on Windows, macOS, and Linux hosts through the agent already installed, so there is nothing new to deploy (See Knowledge Base article: [Data collection scripts](https://community.sentinelone.com/s/article/000006472)). We have provided several RSO scripts to drive some of the dashboard panels mentioned above.

![encryption4.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1254eeaf1245b93d.jpg)

Because the NSA's inventory steps regarding encryption details are found in system configs, we need ways of harvesting this data from endpoints, and the RSO scripts provide that. For example, a setting configured years ago and never changed will produce no event for a hunt query to find. The RSO scripts read each host's current state directly and send the details to Singularity Data Lake, where they feed the dashboard tabs.

To run and access the RSO Scripts:

1.  Log in to your SentinelOne Console.
2.  Create (or use existing) **data export profile** to SDL.
    1.  **Generate API Key.**
        1.  Open Policies and Settings.
        2.  Open AI SIEM > API Keys > Log Access Keys.
        3.  Generate (or copy existing) API Key that has Write access (copy this key).
    2.  Create **data export profile.**
        1.  Open Policies and Settings.
        2.  Endpoint Security and Cloud Workload Security > Remote Ops Settings.
        3.  Open (should be opened by default first) Data Export tab.
        4.  Add New Credential.
        5.  Name the profile, insert the API Key, select the Output URL (should be just one).
        6.  Save.
3.  Click the **RemoteOps** tab in the left column.
4.  Head to the **Library** section.
5.  Find the script that starts with **cryptoInventory.**
6.  Select the script that matches your operating system.
7.  You can run directly from this page or copy the scripts by selecting **View Script Content** and use them in more advanced collections.
8.  Click **Run Script.**
9.  Select **Output destination.**
10.  Click **Next** and fill out the metadata.
11.  Verify that everything is correct and Click **Submit.**

To run a custom deployment:

-   In RemoteOps, select Create New > Script. Upload each file you copied from the steps above as a Data Collection script for its target operating system, with a 600-second timeout.
-   On the Endpoints page, select a pilot group and choose Actions > Response > Run Script.
-   Set the output destination to Singularity Data Lake and add a keyword, such as cryptoinventory.

The agent turns the results from the scripts into Event Search events, so no parser is needed. Note that agent versions 23.1 on Windows, or 22.4 on macOS and Linux, are required, as well as the proper roles and a Singularity Complete license.

### Application Inventory: Outdated Cryptographic Libraries

Application Inventory lists the applications the agent detects on each endpoint, with their versions, and shows which endpoints run each one (See Knowledge Base article: [Application inventory](https://community.sentinelone.com/s/article/000006356)).

-   Enable scanning in the Scan Policy, then run a scan from Applications > Inventory > Actions > Scan Now. Automated scans are off by default, and the list can take a few hours to populate.
-   Search by application name for OpenSSL, open each result to see the endpoints that run it, and use All Versions to find hosts on outdated builds.
-   Export to CSV, up to 500,000 rows, and add the results to your cryptographic inventory.

### Cipher Suite Check Utility: TLS Settings on Windows Hosts

The Cipher Suite Check Utility is a PowerShell script that reports the TLS versions a Windows host enables, its Diffie-Hellman status, and whether its cipher suites come from local settings or Group Policy (See Knowledge Base article: [How to solve offline Agents with the Cipher Suite Check Utility](https://community.sentinelone.com/s/article/000006978) ).

-   Download the SentinelOne_CipherSuite_Check script from the article's Attachments tab, run it from an elevated PowerShell prompt, then read cscuLog.log in the CSCU Data folder it creates.
-   Check the Current TLS Configuration section for TLS 1.0 and 1.1, and the gpresult.xml output to find the Group Policy that sets the cipher suite order.

### Singularity AI SIEM: Negotiated Encryption in Network Logs

SentinelOne customers licensed for Singularity AI SIEM can ingest third-party network logs in OCSF, a schema that carries TLS fields alongside source and destination (See Knowledge Base article: [Threat Intelligence integration - Third-party matching](https://community.sentinelone.com/s/article/000011416)). Many firewalls, load balancers, reverse proxies, and CDNs can log the TLS version and key exchange each session negotiates. Forwarding those logs gives you the live traffic monitoring the NSA advisory calls for.

-   Turn on logging for successful and failed TLS handshakes at each termination point, and forward the logs to AI SIEM. Logging every handshake raises log volume, so size ingestion first.
-   Confirm with your SentinelOne team that the parser for each source maps the negotiated TLS version and key exchange group into OCSF TLS fields.
-   Track the share of sessions that negotiate TLS 1.2 or earlier, or a key exchange without ML-KEM, each week as you migrate.

### Hunt Queries: Starting Points for Your Inventory

In addition to the dashboard mentioned above, SentinelOne has added eight queries to the Query Library that give customers a head start on the inventory the NSA advisory puts first. They run on data the SentinelOne agent already collects. Security teams can see which hosts, users, and applications create keys, open encrypted connections, or change TLS settings, without asking each team to report it. That shows where to focus inventory and upgrade work first.

The queries cover endpoints with an active agent and return leads to investigate, not confirmed findings. Each shows activity during the search window, so widen the time range to cover as much history as your retention allows.

Before you run them, confirm endpoint event collection is enabled in the agent policy, with the Process, File, IP, and Registry Keys data types selected (See Knowledge Base Article: [Configuring Event Collection](https://community.sentinelone.com/s/article/000006218)). These endpoint events record the command lines, file creation, network connections, and registry changes the queries search. That is how they surface the commands that generate keys and any host that re-enables TLS 1.0 after you turn it off.

To run them, open Event Search, click “Query Library” at the top right, and select the SentinelOne tab. Search for the query name and click the row to run it, adjusting the time range as needed. For more detail, see the Knowledge Base article: [Using the Search Library](https://community.sentinelone.com/s/article/000006479).

| **Query** | **What It Surfaces** | **Category** |
| --- | --- | --- |
| Crypto Tooling Executed for Key, Certificate or TLS Operations | Hosts and users running OpenSSL, keytool, or certutil to create or manage keys and certificates | Inventory |
| Private Key and Keystore Files Created | New key and keystore files, such as.pfx,.p12,.jks, and.pem, and the process that wrote them | Inventory |
| Outbound TLS Connections from Non-Browser Processes | Applications that make their own encrypted connections and may ship their own cryptographic library | Inventory |
| Outbound SSH Connections by Process | Processes and hosts that initiate SSH sessions | Inventory |
| IPsec/IKE Network Connections by Process | Hosts that establish IPsec VPN tunnels | Inventory |
| SSH Key Generation with Non-CNSA Key Types or Sizes | SSH keys generated with algorithms or sizes the NSA advisory does not approve | Legacy cryptography |
| Legacy SSL/TLS Protocol Enabled in Windows SCHANNEL | Registry changes to SSL 2.0, SSL 3.0, TLS 1.0, and TLS 1.1 settings on Windows hosts | Legacy cryptography |
| Windows SCHANNEL Cipher, Hash and Key Exchange Configuration Changes | Registry changes to the ciphers, hashes, and key exchange algorithms Windows allows | Legacy cryptography |

## Cloud Native Security: Weak Encryption in Cloud Accounts

SentinelOne customers licensed for Cloud Native Security can use it to check cloud resources against more than 2,000 predefined policies every four hours and, for accounts that ingest CloudTrail logs, in near real time. Findings appear on the Misconfigurations page under the Cloud tab, with severity, the affected asset, and the compliance standards each rule maps to (See Knowledge Base article: [Managing CNS Misconfigurations](https://community.sentinelone.com/s/article/000011404)).

-   Filter the Misconfigurations page for the encryption rules. These include TLS Version 1.2 or Higher not Configured in AWS CloudFront Distribution with Custom Certificates, Encryption in Transit not Enabled for AWS ElastiCache, Secure Connections (SSL) not Configured for Azure Cache for Redis, and Expired AWS API Gateway Certificates.
-   Enable CloudTrail ingestion for near real-time findings, and export the table to CSV for your inventory.
-   Onboard accounts with the Detect and Remediate option to use the prebuilt Singularity Hyperautomation templates, such as Configure TLS Version 1.2 in AWS CloudFront Distribution with Custom Certificates (See Knowledge Base article: [Remediating CNS exposures](https://community.sentinelone.com/s/article/000011407)). Rescan each finding after the fix to confirm it closes.

## Disclaimers

Information contained herein is current as of December 3, 2026, and is subject to change as new information and threat activity emerge. Recipients should not rely solely on this report for security decisions and should consult with their security teams and SentinelOne account representatives for current guidance.

### Third Party Disclaimer:

All third-party product names, logos, and brands mentioned in this publication are the property of their respective owners and are for identification purposes only. Use of these names, logos, and brands does not imply affiliation, endorsement, sponsorship, or association with the third-party.

### Forward Looking Statement Disclaimer:

This publication includes forward-looking statements, including, but not limited to, statements concerning the expected timing of product and feature availability, the benefits and capabilities of our current and future products and services, competition and our competitive position, our strategic plans and objectives, and general market trends. Forward-looking statements are subject to risks and uncertainties, including factors beyond our control, that could cause actual performance or results to differ materially from those expressed in or suggested by the forward-looking statements. These and other risk factors are described in the "Risk Factors" section of our most recent Annual Report on Form 10-K, subsequently quarterly reports filed on Form 10-Q, and other filings made with the U.S. Securities and Exchange Commission (SEC), which are available free of charge on our website at [http://investors.SentinelOne.com](https://www.google.com/url?q=http://investors.SentinelOne.com&sa=D&source=docs&ust=1796335456333107&usg=AOvVaw2OdeOxl9wnjFtjEEZgX0jk) and on the SEC's website at [www.sec.gov](https://www.google.com/url?q=http://www.sec.gov&sa=D&source=docs&ust=1796335456333153&usg=AOvVaw1aEZwjfGUw5MNJTOKhzN5m).

You are cautioned not to place undue reliance on these forward-looking statements. Any future products, functionality and services may be abandoned or delayed, and as such, you should make decisions to purchase products and services based on features that are currently available.

Any forward-looking statements made in this publication are based on our beliefs and assumptions that we believe to be reasonable as of the date hereof. You should not rely upon forward-looking statements as predictions of future events. Except to the extent required by law, we undertake no obligation to update these forward-looking statements to reflect new information or future events.
