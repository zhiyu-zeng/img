---
title: Malicious Customer Complaints Deliver a New RMM Tool and PureHVNC RAT
source: https://feeds.fortinet.com/~/976502435/0/fortinet/blog/threat-research~Malicious-Customer-Complaints-Deliver-a-New-RMM-Tool-and-PureHVNC-RAT
source_host: feeds.fortinet.com
clip_date: 2026-12-11T08:08:41+08:00
trace_id: afada75b-3887-4add-875c-250cab7c3ed2
content_hash: 3d8d125873891c9677b7a572ff61e684322c6bc557586b9e333c4bec60449fa2
status: synced
tags: []
series: null
feed_source: FortiGuard Labs·威胁研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 16
  succeeded: 13
  failed_urls:
    - /content/dam/fortinet-blog/fortinet-logo-white.svg
    - /content/dam/fortinet-blog/fortinet-logo-white.svg
    - /content/dam/fortinet-blog/fortinet-logo-white.svg
notion_page_id: 43375244-d011-8185-acf1-d5afbee5fab6
ioc:
  cves: []
  cwes: []
  hashes:
    - 039d3936a82e67488ae8bcf0592a43739964b24f8fbd92c08bf022b879e54327
    - 281ac51ba67844adaa1288c0691879c291155ff85e3180c10e54d3334bc28a68
    - 2a4922e6c92700d6e269706010be5008ce6ccf0fefeec11b8d76cbdcb4cb2303
    - 2fe824ab076a3ec4a6678f7d08404f6769ccd92dde869bd2df79c486fc8e03ea
    - 3f5e9e12b33a38d97ed630720c1b121e7fd1b3f46a7bf83784bb0792bb2885d4
    - 6aa9c8dc48def7d465e47edabc2214da31d466409e0598328c3eb435047b3412
    - a2f466c64760b8ff7a13f37cb06ae3ad47c707ae86a865440458e9dc67fa9116
    - a3eafc9d781f3e8c9aa200d832a829a31f265f9aad852cfb683d0023d40cfb11
    - af34cf2c6c810e03d42acbdaad772276bca3c63e1bb73028f70413638aa56279
    - c592c49c046d89dcbe40d33bea666c6ea2aeba47787be6604f704c1f27b2b86b
    - e4840cb02b11002f67bf6bc72b731916d57376ec435c4c62f4ac5bf7ce3078f7
    - e5d4e314f89c13b58851c303c329a921792d534e480c3b708dd9c438d4f74c8b
    - f50795b7a7c5c139dfd70353666b57195fdc5a35ebc8ce7accb98df70747b844
  domains: []
  tools: []
  techniques: []
---

 [![⚠️ 图片托管失败 · Fortinet home](https://feeds.fortinet.com/content/dam/fortinet-blog/fortinet-logo-white.svg) ![⚠️ 图片托管失败 · Fortinet home](https://feeds.fortinet.com/content/dam/fortinet-blog/fortinet-logo-white.svg)](https://www.fortinet.com/.html)

[Blog](https://www.fortinet.com/blog.html)

-   Threat Research
    
    -   [Threat Research](https://feeds.fortinet.com/blog/threat-research)
    -   [PSIRT](https://feeds.fortinet.com/blog/psirt-blogs)
-   Thought Leadership
    
    -   [CISO Collective](https://feeds.fortinet.com/blog/ciso-collective)
    -   [Industry Trends](https://feeds.fortinet.com/blog/industry-trends)
    -   [Security Architecture](https://feeds.fortinet.com/blog/security-architecture)
-   Corporate
    
    -   [Fortinet News & Updates](https://feeds.fortinet.com/blog/business-and-technology)
    -   [Partners](https://feeds.fortinet.com/blog/partners)
    -   [Customer Success Stories](https://feeds.fortinet.com/blog/customer-stories)
    -   [Life at Fortinet](https://feeds.fortinet.com/blog/life-at-fortinet)

An opportunistic phishing campaign delivers PureHVNC through Nvalt, a newly identified Python-based RMM tool

[FortiGuard Security Portfolio](https://feeds.fortinet.com/fortiguard/labs?utm_content=blog-cta-fglabs-threat-research#security-portfolio) [2026 Threat Landscape Report](https://feeds.fortinet.com/resources/reports/threat-landscape-report?utm_content=blog-cta-fglabs-threat-research)

**Affected Platforms:** Microsoft Windows  
**Impacted Users:** Microsoft Windows users receiving fraudulent customer complaint emails  
**Impact:** Unauthorized remote access, command execution, and potential data theft. Stolen information can be used for future attacks  
**Severity Level:** High

*NOTE: The term "Nvalt" in this article refers to a newly identified Python-based RMM tool. It is not in any way associated with nvALT, a note-making app for macOS forked from Notational Velocity.*

In October and November 2026, FortiGuard Labs observed an opportunistic phishing campaign targeting organizations across multiple countries and sectors. The campaign begins with phishing emails containing PDF attachments. Through a multi-stage infection chain involving Nvalt, a newly identified Python-based remote monitoring and management (RMM) tool, the campaign ultimately delivers PureHVNC, a commercial remote access trojan (RAT). The PDF attachments contain a link to www\[.\]mailgoogle\[.\]app. **Error! Reference source not found.** shows the geolocation of users who accessed this link, based on our telemetry.

![Visits by country](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1ab8e655ffd3eb3a.png) Figure 1: Visits by country

## Attack chain

![Attack flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3fe8ba53cc298ed0.png) Figure 2: Attack flow

### EML

The phishing email impersonates a customer submitting a complaint about a recently purchased product, claiming that the attached files contain an invoice and a video documenting the defect.

![Phishing email](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2522fa3d5e697689.png) Figure 3: Phishing email

### PDF

The PDF displays a fabricated error message designed to deceive the recipient into believing the video is unavailable and to prompt them to access it through a fake Google Drive link. Doing so initiates the download of a malicious payload.

In most cases, the victim's email address appears in the bottom-right corner of the PDF. We identified numerous email addresses associated with this campaign. Further analysis showed that these addresses match publicly available contact information published on the official websites of organizations across 46 countries. The affected organizations span a wide range of sectors, including research institutions, non-governmental organizations, manufacturers, and retailers. The broad distribution across industries and geographic regions suggests that this campaign is opportunistic rather than targeted at specific organizations or sectors.

![Phishing PDF](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1f97aed2ee50bdc8.png) Figure 4: Phishing PDF

### EXE

Upon execution, the EXE displays a window containing a decoy invoice and video to support the phishing email's pretext. The EXE drops the invoice and a Vietnamese-language user guide for the purported software into the Download folder at %LOCALAPPDATA%\\DrivePdfWindows, and downloads the video from the attacker's server at drivewindows\[.\]com. However, neither the invoice nor the video relates to the product described in the email. The invoice is for a domain name purchase, and the issuer and recipient details are identical, suggesting it is likely fabricated. The video shows makeup products and appears to have been repurposed from publicly available online content.

The core malicious component is a compiled Python bytecode file that is dropped into %LOCALAPPDATA%\\DrivePdfWindows\\Drive, along with the Python runtime files required to execute it. Together, these files constitute Nvalt described in the next section.

![The EXE masquerades as software named pdfstudio](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d777c4b427584874.png) Figure 5: The EXE masquerades as software named pdfstudio

In addition, the EXE downloads a ZIP archive from drivewindows\[.\]com containing the configuration file manifest.json. As shown in Figure 6, the EXE adds a registry value under Software\\Microsoft\\Windows\\CurrentVersion\\Run to launch Nvalt at user logon. This serves two purposes. First, it establishes persistence. Second, because Nvalt is launched via the Run key rather than directly by the EXE, no parent-child process relationship exists between the two. Furthermore, Nvalt may not execute in sandbox environments that do not simulate a reboot or user logon.

![Screenshot of manifest.json](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/08e02ce97bf54763.png) Figure 6: Screenshot of manifest.json

## Nvalt Private RMM Agent

The data in Nvalt is protected by two layers of obfuscation. The first layer can be removed by Base85 decoding, zlib decompression, and marshal deserialization. The second layer follows a similar process but includes one or more decryption steps between zlib decompression and marshal deserialization, as specified in the header of the decompressed data.

The first byte of the decompressed data specifies the length of the algorithm string that immediately follows. This string defines the sequence of decryption algorithms to apply. For example, a length byte of 0xB followed by the string aes-xor-rc4 indicates that the data is decrypted sequentially using AES, XOR, and RC4. The algorithm string is followed by an RSA-encrypted key blob containing the XOR, RC4, and AES keys.

| Offset | Size | Description |
| --- | --- | --- |
| 0x00 | 1 byte | Length of the algorithm string (N) |
| 0x01 | N bytes | Algorithm string (e.g., aes-xor-rc4) |
| 0x01 + N | 256 bytes | RSA-encrypted key blob (XOR, RC4, and AES keys) |
| 0x101+N | Data size | Encrypted data |

Table 1: Structure of decompressed data

Nvalt is primarily used to deliver the final payload. Upon execution, it first registers the infected host by sending system information and a bootstrap credential to the /v1/register endpoint on its C2 server, api\[.\]nvalt-manager\[.\]com.

![Request sent by Nvalt to/v1 /register](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/daf59f10f723f95a.png) Figure 7: Request sent by Nvalt to/v1 /register

Nvalt has limited built-in functionality and primarily serves as a downloader. Its main capabilities are downloading files and executing server-supplied commands. Once the attacker approves the registration, Nvalt establishes C2 communication and downloads the next-stage payload to the Drive folder, which also contains the Nvalt components. The payload is a compiled Python bytecode loader that carries PureHVNC and uses the same obfuscation scheme as Nvalt.

Table 2 lists the network communication between Nvalt and the C2 server. When the server assigns a job, it responds to a request to /agent/poll?wait=30 with the job ID. Nvalt then uses the ID to retrieve the job details from /agent/jobs/{id}.

| Method | Path | Description |
| --- | --- | --- |
| POST | /v1/register | Host registration |
| POST | /enroll | Enrollment (server-initiated) |
| POST | /agent/sessions | Session open |
| DELETE | /agent/sessions/current | Session close |
| GET | /agent/poll?wait=30 | Job polling |
| GET | /agent/jobs/{id} | Job detail |
| POST | /agent/jobs/{id}/permissions | Execution approval request |
| POST | /agent/jobs/{id}/stage | Progress reporting |
| POST | /agent/jobs/{id}/results | Result reporting |
| GET | /agent/jobs/{id}/txt | File Download |
| GET | /agent/uninstall | Uninstall command check |
| POST | /agent/uninstall/receipt | Uninstall result reporting |
| GET | /agent/status | Retain/uninstall check |
| GET | /healthz, /readyz, /v1/agent/poll | Connectivity check |

Table 2: Network communication between Nvalt and the C2 server

After receiving the job details, Nvalt reports its progress to the server and requests approval before proceeding. Once execution is complete, it sends the results.

![Request log of Nvalt](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/09d75bcbb1b4cb95.png) Figure 8: Request log of Nvalt

Moreover, Nvalt logs its activity in Agent.log, located at %LOCALAPPDATA%\\Nvalt\\PrivateRMM. The log contains detailed records of the tool's frequent updates, making it a valuable artifact for forensic analysis and incident response.

![Excerpt from Agent.log (timestamp omitted)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9a720d7fe7e8cd47.png) Figure 9: Excerpt from Agent.log (timestamp omitted)

Nvalt also leaves other artifacts on the infected host. It creates the registry key HKEY_CURRENT_USER\\SOFTWARE\\Nvalt, which stores the C2 server domain along with device and session identifiers.

![Registry key values created by Nvalt](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fee6a40ac880fba2.png) Figure 10: Registry key values created by Nvalt

In addition to these host artifacts, we identified the login page for Nvalt's web-based management panel at www\[.\]nvalt-manager\[.\]com. This panel is likely used by the operator to manage infected hosts.

![Nvalt's login page](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0cc0e75c11fbec7d.png) Figure 11: Nvalt's login page

## PureHVNC

[PureHVNC](https://feeds.fortinet.com/blog/threat-research/purehvnc-deployed-via-python-multi-stage-loader "PureHVNC") is a commercial remote access trojan offered by PureCoder. Its loader uses the same obfuscation scheme as Nvalt. Once deobfuscated, the loader reveals a Python shellcode loader that executes the Donut shellcode loader in memory, which in turn loads PureHVNC into memory.

PureHVNC collects user information, communicates with its C2 server, and scans the infected host for cryptocurrency wallets by checking a predefined list of wallet paths. Figure 12 shows PureHVNC’s configuration data, which includes the C2 server IP address, port number, and an X.509 certificate.

![PureHVNC's configuration table](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb12af7143c47ff4.png) Figure 12: PureHVNC's configuration table

It also receives plugins from the C2 server and stores them in the registry under HKEY_CURRENT_USER\\Software\\{VictimID}, where {VictimID} is a unique identifier for the infected host. In this attack, we collected two plugins: a remote desktop plugin (PluginRemoteDesktop.dll) and a system and connection management plugin (PluginPcOption.dll). The latter provides functions such as shutting down or restarting the infected host, restarting the C2 connection, and deleting plugins.

![Registry key values created by PureHVNC](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f0f003df02159ba4.png) Figure 13: Registry key values created by PureHVNC

## Conclusion

In this article, we analyzed an opportunistic phishing campaign that delivers PureHVNC through a multi-stage infection chain. Central to this chain is Nvalt, a Python-based RMM tool that primarily functions as a downloader. Nvalt communicates with its C2 server over HTTPS and follows the server’s instructions. In response to heartbeat requests, the server returns job IDs to assign jobs. Nvalt then reports its progress, requests approval before executing each job, and returns the results to the server.

Nvalt delivered a compiled Python shellcode loader that ran a Donut shellcode loader, which in turn loaded PureHVNC into memory. PureHVNC stores its plugins—including a remote desktop plugin and a system and connection management plugin—in the registry. During this process, Nvalt and PureHVNC leave distinct artifacts on the infected host, including registry keys and a log file, that serve as key detection indicators.

## Fortinet Protections

The malware described in this report is detected and blocked by [FortiGuard Antivirus](https://feeds.fortinet.com/support/support-services/fortiguard-security-subscriptions/antivirus "FortiGuard Antivirus") as:

MSIL/Agent.XHX!tr  
W64/Agent.4BDF!tr  
PDF/Phishing.69AD!tr

FortiGate, FortiMail, FortiClient, and FortiEDR support the FortiGuard AntiVirus service. The FortiGuard AntiVirus engine is part of each of these solutions. Customers using these products with FortiGuard Antivirus enabled and current signatures receive protection against the malware samples identified in this report.

FortiMail flags the phishing email as “virus detected.” FortiMail also integrates with FortiSandbox to analyze suspicious attachments and help protect against known and unknown email threats, including phishing and malware.

FortiMail recognizes the phishing email as “virus detected.” FortiMail also integrates with FortiSandbox to analyze suspicious attachments and help detect advanced email threats, including phishing attempts.

The FortiGuard CDR (Content Disarm and Reconstruction) service, which runs on both FortiGate and FortiMail, can remove hyperlinks and other active content from PDF attachments.

We also recommend Fortinet’s [free cybersecurity training](https://helpdesk.training.fortinet.com/support/solutions/articles/73000524102-how-do-i-register-for-the-free-online-self-paced-training- "Cybersecurity Training") to help users recognize phishing attempts and other common threats.

[FortiGuard IP Reputation](https://feeds.fortinet.com/support/support-services/fortiguard-security-subscriptions/ipreputation-antibot "FortiGuard IP Reputation") and [Anti-Botnet Security Service](https://feeds.fortinet.com/support/support-services/fortiguard-security-subscriptions/ipreputation-antibot "Anti-Botnet Security Service") proactively blocks these attacks by aggregating malicious source IP data from the Fortinet distributed network of threat sensors, CERTs, MITRE, cooperative competitors, and other global sources that collaborate to provide up-to-date threat intelligence about hostile sources.

If you believe this or any other cybersecurity threat has impacted your organization, please contact our [Global FortiGuard Incident Response Team](https://feeds.fortinet.com/corporate/about-us/contact-us/experienced-a-breach "Global FortiGuard Incident Response Team").

## IOCs

### Domain

viewinvoicepdf\[.\]com  
mailgoogle\[.\]app  
mailgoogle\[.\]net  
michaelstudiolab\[.\]com  
travelbuildmarketing\[.\]com  
xmetaads-viewinvoicepdfcom\[.\]vercel.app  
www\[.\]drivewindows\[.\]com  
xmetavn\[.\]b-cdn\[.\]net  
api\[.\]nvalt-manager\[.\]com

### IP

103\[.\]183\[.\]115\[.\]177

### Email

039d3936a82e67488ae8bcf0592a43739964b24f8fbd92c08bf022b879e54327  
a3eafc9d781f3e8c9aa200d832a829a31f265f9aad852cfb683d0023d40cfb11  
e5d4e314f89c13b58851c303c329a921792d534e480c3b708dd9c438d4f74c8b  
2fe824ab076a3ec4a6678f7d08404f6769ccd92dde869bd2df79c486fc8e03ea

### PDF

6aa9c8dc48def7d465e47edabc2214da31d466409e0598328c3eb435047b3412  
af34cf2c6c810e03d42acbdaad772276bca3c63e1bb73028f70413638aa56279  
3f5e9e12b33a38d97ed630720c1b121e7fd1b3f46a7bf83784bb0792bb2885d4  
2a4922e6c92700d6e269706010be5008ce6ccf0fefeec11b8d76cbdcb4cb2303  
a2f466c64760b8ff7a13f37cb06ae3ad47c707ae86a865440458e9dc67fa9116  
f50795b7a7c5c139dfd70353666b57195fdc5a35ebc8ce7accb98df70747b844

### EXE

281ac51ba67844adaa1288c0691879c291155ff85e3180c10e54d3334bc28a68

### DLL

e4840cb02b11002f67bf6bc72b731916d57376ec435c4c62f4ac5bf7ce3078f7  
c592c49c046d89dcbe40d33bea666c6ea2aeba47787be6604f704c1f27b2b86b
