---
title: Close search modal
source: https://unit42.paloaltonetworks.com/open-vsx-solidity-malware-ethereum/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-16T02:14:59+08:00
trace_id: 1ff712ca-7e02-4be8-a2ed-f7f9c03fe22f
content_hash: 8d0141d4c73537541adbc89fc0527395c0e716713ccc8c3ff33ad8b4cbcf882f
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 11
  succeeded: 11
  failed_urls: []
notion_page_id: 43775244-d011-81b4-8dca-e566ff8a4a70
ioc:
  cves: []
  cwes: []
  hashes:
    - 60d54e63622e49921750f1720ed2e1ab52fe12e37412b5a4bf8e7d85defdef11
    - 80d2672e2599732d3c0ae2a4cd0d1e3fe4d555a60273ce33feb99db3f34d250f
    - 9b73e7cd4e1425e770392549d8df46c706139ef476f4f7b9ac405165dc8d9696
    - b601776817363b96295119f7221338a122d5247a35a77a64b04f286e1bbcc565
    - c14a969fb2a07d76a88c8a258a989928680c7fed85472726137d9f00fe7a9c5e
    - f8a900db50b3331be6b768ba460bb59f3e40c344
    - fae61f31f00988fdc5cc9e7272b51e08af2e245d81003237875415930fd27358
  domains: []
  tools: []
  techniques: []
---

## Executive Summary

Unit 42 researchers identified a campaign in which attackers used 16 malicious Open VSX extensions to typosquat popular Solidity extensions. These extensions delivered the payload URL from an unexpected source: Ethereum transactions from an attacker-controlled smart wallet. Solidity is commonly used by Ethereum developers as the primary programming language for writing smart contracts. Developers use static analysis tools called linters to automatically scan Solidity smart contract code for inconsistencies, bugs, inefficiencies and potential security vulnerabilities before deployment.

The malicious extensions functioned as real Solidity linters, while also:

-   Establishing persistence
-   Using unconventional command and control (C2) infrastructure
-   Concealing malware in images
-   Loading a Trojan into memory

The cross-platform persistence mechanism targeted macOS, Linux and Windows operating systems (OS). Our technical analysis focuses on the Windows variant. In this variant, the malware retrieves its next-stage payload URL from an immutable Ethereum smart contract instead of a hardcoded domain. It then downloads a malicious Trojan that is hidden inside a JPEG file and loads it into memory without touching the disk. This persistence method could allow attackers to maintain access to compromised developer machines, potentially exposing sensitive credentials, source code and other organizational assets.

By the time we initiated our investigation in April 2026, the 16 extensions had already been removed from the Open VSX marketplace.

Before removal, the extensions accumulated over 200,000 installs in a short period of time. We assess this high number of installs to be the result of artificial inflation, where attackers use automated bots or scripted downloads to manufacture fake popularity. Developers often treat high install counts as a sign that an extension is trustworthy. This campaign shows that a high count is not a reliable indicator of a safe product.

Organizations should check their environments for the malicious Open VSX extensions listed in the Indicators of Compromise section and remove any identified installations.

Palo Alto Networks customers are better protected from the threats discussed above through the following products and services:

-   [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire)
-   [Advanced URL Filtering](https://docs.paloaltonetworks.com/advanced-url-filtering), [Advanced DNS Security](https://docs.paloaltonetworks.com/dns-security) and [Advanced IP Defense](https://www.paloaltonetworks.com/network-security/advanced-ip-defense)
-   [Cortex Agentic Endpoint Security](https://www.koi.ai/product/endpoint)
-   [Cortex XDR](https://docs-cortex.paloaltonetworks.com/p/XDR) and [XSIAM](https://docs-cortex.paloaltonetworks.com/p/XSIAM)
-   [Idira Endpoint Privilege Manager (EPM)](https://docs.cyberark.com/epm/latest/en/content/intro/introduction.htm)

[Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) are designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.

If you think you might have been compromised or have an urgent matter, contact the [Unit 42 Incident Response team](https://start.paloaltonetworks.com/contact-unit42.html).

|     |     |
| --- | --- |
| **Related Unit 42 Topics** | **[Ethereum](https://unit42.paloaltonetworks.com/tag/ethereum/), [Windows](https://unit42.paloaltonetworks.com/tag/windows/), [Supply Chain](https://unit42.paloaltonetworks.com/tag/supply-chain/)** |

## Background

The investigation began when our automated analysis flagged a group of Open VSX extensions as malicious during routine marketplace monitoring. Overlapping infrastructure and code patterns subsequently connected all 16 extensions to a single coordinated campaign.

The extensions masqueraded as widely used, industry-standard Solidity extensions, to target Ethereum developers. Providing functional Solidity linters allowed the packages to evade developer scrutiny while the malware executed in the background.

While Solidity [extension impersonations](https://checkmarx.com/zero-post/solidity-devs-targeted-again-malicious-vs-code-extension-drops-screenconnect-based-remote-access-trojan-rat/) and related [supply-chain attacks](https://www.infosecurity-magazine.com/news/supply-chain-attack-targets/) are well-documented, this campaign stands out for its OS-tailored persistence mechanisms and its reliance on the Ethereum blockchain for C2.

Most domain- or IP-based C2 infrastructure can be blocked by firewalls or taken down through hosting providers and registrars. Using an Ethereum smart contract complicates both defenses, because:

-   A smart contract runs on a decentralized network, so it cannot be taken down.
-   The malware queries the smart contract via legitimate Ethereum Remote Procedure Call (RPC) endpoints, making it more difficult to block the malware at the network perimeter.

This means that even if a downstream payload server is blocked, the attackers can send a new transaction to the same smart contract from a controlled wallet, to dynamically update the stored C2 address. Every infected machine then retrieves the new destination on its next check-in. Threat actors also benefit from the operational anonymity of blockchain transactions, which do not require identity verification.

What appeared to be the primary tool for writing smart contracts using Solidity quickly turned into a multi-stage malware attack.

## Campaign Analysis

The attackers behind this campaign used a unique combination of evasion mechanisms. The techniques included:

-   Establishing persistence across macOS, Linux and Windows using malicious extensions
-   Using Ethereum smart contracts to retrieve payload URLs
-   Using obfuscated scripts to retrieve, decode and execute additional payloads
-   Concealing malicious code within JPEG images
-   Executing malware directly in memory via in-memory loading

### Attack Execution Summary

Following are the summarized stages of the attack flow, from installation to final execution.

-   **Stage 1: Open VSX entry point**  
    A developer inadvertently installs an Open VSX extension that impersonates a legitimate Solidity extension while functioning as a linter. The malware embedded in the extension resolves child_process and exec with SHA-256 to avoid analysis and scanning, and then passes the function to the next stage.

-   **Stage 2: OS persistence**  
    The autoUpdate.js script that is bundled in the extension establishes OS-specific persistence through LaunchAgent (macOS), systemd (Linux), or a Registry Run key (Windows).

-   **Stage 3: C2 infrastructure**  
    The Windows compiler.js queries a specific Ethereum smart contract to retrieve the next-stage payload URL.

-   **Stage 4: Obfuscated PowerShell payload**  
    The malware downloads app.js from the URL in the smart contract. This JavaScript file conceals a PowerShell script within 2.4 MB of junk data. The script downloads and decodes the next-stage payload.

-   **Stage 5: JPEG-Embedded Payload**  
    The PowerShell script downloads a JPEG-embedded payload named MSI_121350.png, which carries Fiber.Program.dll. We identified this DLL as a Trojan.

-   **Stage 6: Malware Execution** The malware loads the extracted DLL directly into memory and invokes Fiber.Program.Main() to execute the malicious payload without writing the DLL to disk.

Figure 1 shows the summarized flow of the attack, as observed in the Windows attack chain.

![Flowchart depicting a sequence of stages: Open VSX Entry Point, OS Persistence, C2 Infrastructure, Obfuscated PowerShell Payload, JPEG-Embedded Payload, and Malware Execution. Each stage has an icon, linked by arrows indicating progression.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/54da6533ab834764.png)

Figure 1. The full attack chain.

### Attack Execution Details

#### Stage 1: The Open VSX Entry Point

Upon installation, the extension activates normally and successfully lints Solidity files. This behavior increases the likelihood that the developer using the extension will remain unaware of its malicious purpose. Buried inside the legitimate linting code is a mechanism for executing malicious commands.

To evade string-based detection, the malware resolves child_process and exec at runtime using SHA-256 hashes, making them harder to detect with static analysis tools or YARA rules. Figure 2 shows the SHA-256-based resolution of child_process.exec in extension.js.

![Screenshot of a JavaScript code snippet. It imports a hash function, uses a custom \`pick\` function to find elements in an array, checks a SHA-256 hash, and imports modules.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/56b663eb079cf517.png)

Figure 2. SHA256-based resolution in extension.js.

Once child_process.exec is resolved, the malware passes the exec function to autoUpdate.js, another script bundled with the extension. This script uses the exec function to establish OS-specific persistence.

#### Stage 2: OS Persistence

In the next stage, autoUpdate.js implements tailored persistence mechanisms across macOS, Linux and Windows. For macOS and Linux, persistence relies on a Go binary. Windows uses an obfuscated JScript file, which we examine in more detail in the following stages.

-   **macOS – LaunchAgent  
    **The extension drops a Go binary from its own bundled bin/ directory to ~/.solidity/ on the victim’s machine. It then registers a LaunchAgent with RunAtLoad = true, ensuring the Go binary executes automatically every time the user logs in.
-   **Linux – systemd user service  
    **The Linux extension deploys the same binary to ~/.solidity/ as observed in the macOS version. However, persistence is established via a systemd user service, ensuring the binary runs automatically on every login.
-   ****Windows – Registry Run Key  
    ****On Windows, the malware takes compiler.js, an obfuscated JScript file bundled with the extension, and drops it to C:\\Users\\Public\\solidity\\solidity-compiler.js. The malware then creates a Registry Run key entry to execute the script via cscript.exe every time the user logs in.Before writing to disk, autoUpdate.js runs compiler.js through a variable renamer using the bundled wordlist.js. The renamer replaces all variable names with randomized strings, so that every deployed copy looks different. As each infected endpoint generates a unique file, static signature-based detection is rendered ineffective.

#### Stage 3: C2 Infrastructure

After establishing persistence, the next stage of the attack revealed an unconventional approach to C2 infrastructure. On Windows endpoints, compiler.js is tasked with retrieving and executing the next-stage payload. However, our analysis identified none of the typical network indicators such as URLs, hardcoded domains or encrypted strings. Instead, the payload URL was retrieved from an unexpected source: the Ethereum blockchain.

In one instance, the C2 infrastructure was stored in an Ethereum transaction within the following smart contract:0xf8a900Db50b3331be6B768bA460BB59f3E40C344.

Figure 3 shows the details of the raw transaction, including a hexadecimal-encoded URL.

![Screenshot of a cryptocurrency transaction page. It shows transaction details such as amount transferred as 0 ETH, gas price as 0.124652585 Gwei, and Ethereum price as $1,983.12 per ETH. The transaction root is highlighted at the bottom.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4f16fe2f67f6e6b0.png)

Figure 3. Payload URL encoded in an Ethereum transaction.

By removing the function selector and decoding the remaining data from hex, the payload URL is revealed: hxxp://91.108.240\[.\]156:3000/app.js.

The malware then uses this URL to download the next stage of the attack.

#### Stage 4: Obfuscated PowerShell Payload

Using the decoded URL retrieved from the Ethereum smart contract, compiler.js downloads and executes the next-stage payload, app.js. This payload contained a junk line repeated thousands of times throughout the entire file. Buried near line 5,766, we discovered an obfuscated PowerShell script, shown in Figure 4.

![Screenshot of code in a text editor. The highlighted section shows a JavaScript function named "nonIntelligent" with parameters. Below, there’s a try block with variables and logic utilizing cryptographic functions.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cad122771c2a5269.png)

Figure 4. Junk lines attempting to hide the PowerShell script.

By leveraging AI to decode the obfuscated strings, we found that the PowerShell script uses steganography to conceal payload code inside an image file.

The script downloads an image file from vault88x.secure-efficient2\[.\]su called MSI_121350.png. It scans the image file’s contents looking for two markers, IN- and -in1, and extracts the data between them. The script then reverses the string, decodes it from Base64 and loads the hidden payload directly into memory, as Figure 5 shows.

![Screenshot of a PowerShell script. It includes downloading a PNG file from a specified URL, extracting payloads between markers, decoding strings by reversing and replacing characters, and loading a .NET assembly directly into memory.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3eda3969e66b1096.png)

Figure 5. The decoded PowerShell script.

#### Stage 5: JPEG-Embedded Payload

To better understand how the payload was concealed, we examined the downloaded image file and discovered that it was more than just an image.

Although named with a.png extension, MSI_121350.png is structurally a valid JPEG file that opens normally in standard image viewers. Figure 6 shows the image.

![A sleek, dark-toned computer component features diagonal lines and a metallic finish. The MSI logo is displayed prominently in white, and a small label reads "Pro Series".](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2a56841329108702.png)

Figure 6. MSI_121350.png as seen in an image viewer.

The file command confirms the file’s JPEG format, as shown in Figure 7.

![Screenshot of a file directory listing, highlighting a file located on the Desktop. The image file is in JPEG format.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ff57bc5dc40f294f.png)

Figure 7. file command confirms legitimate JPEG data.

After the JPEG image data ends, at offset 1,390,750, we identified the start delimiter IN-. The data between IN- and the closing -in1 marker contains the actual payload: a reversed and lightly obfuscated Base64 string that, once decoded, reveals Fiber.Program.dll, an 11.8 MB.NET assembly.

VirusTotal analysis identifies the recovered DLL as a Trojan, with 33 antivirus engines flagging it as malicious. Figures 8 and 9 show the payload marker found using grep and the VirusTotal detections.

![Screenshot of a terminal window showcasing a command line input and output. The command used is executed in the 'Desktop' directory. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3ac46c11ffd57dc0.png)

Figure 8. Finding the payload marker with grep.

![Screenshot of a security analysis page showing a file with a community score of 33/70, flagged as malicious by numerous security vendors. The analysis details include keywords and three threat categories: trojan, generic, and dropper. Security vendors that flagged the file are listed.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/57d9a74468e767d8.png)

Figure 9. Fiber.Program.dll detected as a Trojan in VirusTotal.

The DLL is loaded via AppDomain.Load(), which loads the.NET assembly directly into memory without writing it to disk.

#### Stage 6: Malware Execution

The PowerShell script then invokes Fiber.Program.Main() with a set of parameters, triggering execution of the DLL, as Figure 10 shows. This access could potentially enable the attackers to expose sensitive credentials, source code and other organizational assets.

![Screenshot of PowerShell code is displayed. The code is related to loading a .NET assembly. It includes URLs, file paths, and file names such. The screenshot also shows try-catch blocks to invoke the program with specified arguments.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ff887917ec3afb0c.png)

Figure 10. In-memory loading and execution of Fiber.Program.dll.

## Similarities to Other Campaigns

In the course of our investigation, we identified techniques and infrastructure that bear similarities to previously documented malicious activity.

-   [**GlassWorm**](https://www.paloaltonetworks.com/blog/security-operations/glassworm-first-self-propagating-worm-using-invisible-code-hits-openvsx-marketplace/)**:** First identified in October 2025, GlassWorm targeted developer extensions to steal credentials and spread malicious code, using the Solana blockchain to retrieve C2 information. Our investigation uncovered a similar technique: the use of an Ethereum smart contract to retrieve the next-stage payload URL.
-   [**SleepyDuck**](https://yeethsecurity.com/blog/2026-09-24-Alejandroaranda-Duck-Song-Dropper)**:** The September 2026 SleepyDuck campaign involved several techniques that were similar to our recent findings:
    -   Malicious Open VSX extensions impersonating Solidity tools
    -   Cross-platform persistence
    -   Go implants
    -   Ethereum-based C2 infrastructure

In addition, two extensions in the campaign we investigated dropped Go implants that were byte-identical to and shared file names with Go implants observed in the SleepyDuck campaign. This similarity indicates a possible connection between the campaigns.

While these campaigns share techniques and infrastructure patterns, we did not find enough evidence to conclude that they are directly related.

## Conclusion

Attackers are increasingly exploiting trusted development tools to covertly deliver malware and evade detection. Our investigation revealed that the accidental installation of a typosquatted Open VSX extension could lead to a malicious DLL being loaded and executed entirely in memory. The use of blockchain-based C2 infrastructure makes traditional blocking methods more challenging, demonstrating the risks and evolution of supply-chain attacks.

What made this attack chain stand out is how many evasion techniques it layered together:

-   A working Solidity linter that hides the malware
-   A payload URL stored in an Ethereum smart contract instead of within code
-   A malicious Trojan payload concealed inside a JPEG file and loaded directly into memory

Organizations should treat all extensions as a supply-chain risk and vet them before approval. Defenders should not rely on any single signal to identify whether a third-party extension is malicious; high install counts or a trusted marketplace are not reliable indicators of safety.

If a malicious extension is installed, defenders should focus on post-exploitation telemetry and network behaviors:

-   Unexpected child processes spawned by the editor
-   New persistence settings such as startup entries, scheduled tasks or services
-   Unusual outbound connections or downloads from developer machines

Developer environments often contain sensitive credentials and access tokens, making compromised machines a serious security risk. To mitigate this risk, organizations should assume that these credentials have been exposed, isolate affected systems and rotate any secrets that may have been compromised.

### Palo Alto Networks Protection and Mitigation

Palo Alto Networks customers are better protected from the threats discussed above through the following products:

-   The [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire) machine-learning models and analysis techniques have been reviewed and updated in light of the indicators shared in this research.
-   [Advanced URL Filtering](https://docs.paloaltonetworks.com/advanced-url-filtering), [Advanced DNS Security](https://docs.paloaltonetworks.com/dns-security) and [Advanced IP Defense](https://www.paloaltonetworks.com/network-security/advanced-ip-defense) identify known domains and URLs associated with this activity as malicious.
-   [Cortex XDR](https://docs-cortex.paloaltonetworks.com/p/XDR) and [XSIAM](https://docs-cortex.paloaltonetworks.com/p/XSIAM) are designed to help to prevent the threats described in this article by employing the Malware Prevention Engine. This approach combines several layers of protection, including Advanced WildFire, Behavioral Threat Protection and the Local Analysis module, to prevent both known and unknown malware from causing harm to endpoints. The mitigation methods implement malware protection based on the different operating systems — Windows, macOS and Linux.
-   [Cortex Agentic Endpoint Security](https://www.koi.ai/product/endpoint) is designed to help discover every AI artifact and AI agent's activity across the agentic endpoint, assess its risk, enforce prevention and runtime controls and remediate violations.
-   [Idira Endpoint Privilege Manager (EPM)](https://docs.cyberark.com/epm/latest/en/content/intro/introduction.htm) is designed to enable enterprises to reduce risk, satisfy compliance and streamline operations. It helps implement least privilege via policy-driven elevation and removal of standing admin rights, and blocks risky actions such as executing unvetted applications and access to memory of other processes, while providing audit-ready evidence and unified identity governance.

[Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) are designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.

If you think you may have been compromised or have an urgent matter, get in touch with the [Unit 42 Incident Response team](https://start.paloaltonetworks.com/contact-unit42.html) or call:

-   North America: Toll Free: +1 (866) 486-4842 (866.4.UNIT42)
-   UK: +44.20.3743.3660
-   Europe and Middle East: +31.20.299.3130
-   Asia: +65.6983.8730
-   Japan: +81.50.1790.0200
-   Australia: +61.2.4062.7950
-   India: 000 800 050 45107
-   South Korea: +82.080.467.8774

Palo Alto Networks has shared these findings with our fellow Cyber Threat Alliance (CTA) members. CTA members use this intelligence to rapidly deploy protections to their customers and to systematically disrupt malicious cyber actors. Learn more about the [Cyber Threat Alliance](https://www.cyberthreatalliance.org/).

## Indicators of Compromise

### Malicious Open VSX Extension IDs

-   blanco.solidity
-   crypto.solidity
-   ethers.solidity
-   hard-hat.hardhat-solidity
-   hardhat.solidity
-   jaunblanco.solidity-vscode-ext
-   juan-.solidity
-   juanbanco-.solidity
-   juanblancows.solidity
-   juanblanco--.solidity
-   juanblanoc.solidity
-   juunfranbIanco.solidity
-   juannegro.solidity
-   sepolia.solidity
-   sol.solidity-vscode-ext
-   web3.solidity

### Network Indicators

|     |     |
| --- | --- |
| **Indicator** | **Description** |
| 91.108.240\[.\]156 | C2 IP (at the time of the investigation) |
| 107.189.16\[.\]215 | C2 IP |
| 107.189.27\[.\]46 | C2 IP |
| 107.189.27\[.\]233 | C2 IP |
| 178.16.54\[.\]222 | C2 IP |
| 193.57.9\[.\]17 | C2 IP |
| 193.57.9\[.\]155 | C2 IP |
| 216.126.231\[.\]122 | C2 IP |
| 158.173.51\[.\]187 | C2 IP |
| vault88x.secure-efficient2\[.\]su | JPEG-embedded payload server domain |
| 0xf8a900Db50b3331be6B768bA460BB59f3E40C344 | Ethereum C2 contract |

### File Indicators

#### SHA-256 Hashes

Hash: c14a969fb2a07d76a88c8a258a989928680c7fed85472726137d9f00fe7a9c5e  
File name: Fiber.Program.dll  
File description: Malicious.NET assembly extracted from MSI_121350.png  
File size: 11.8 MB

Hash: 60d54e63622e49921750f1720ed2e1ab52fe12e37412b5a4bf8e7d85defdef11  
File name: MSI_121350.png  
File description: JPEG-embedded payload carrying Fiber.Program.dll

Hash: 80d2672e2599732d3c0ae2a4cd0d1e3fe4d555a60273ce33feb99db3f34d250f  
File name: darwin_amd64  
File description: Go implant

Hash: fae61f31f00988fdc5cc9e7272b51e08af2e245d81003237875415930fd27358  
File name: darwin_arm64  
File description: Go implant

Hash: b601776817363b96295119f7221338a122d5247a35a77a64b04f286e1bbcc565  
File name: linux_arm64  
File description: Go implant

Hash: 9b73e7cd4e1425e770392549d8df46c706139ef476f4f7b9ac405165dc8d9696  
File name: linux_amd64  
File description: Go implant

## Additional Resources

![Learn icon](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/4ebde671ada7d2d6.svg)

-   [Solidity devs targeted again: Malicious VS Code extension drops ScreenConnect-based remote access trojan (RAT)](https://checkmarx.com/zero-post/solidity-devs-targeted-again-malicious-vs-code-extension-drops-screenconnect-based-remote-access-trojan-rat/) – Checkmarx
-   [Supply Chain Attack Targets Key Ethereum Development Tools](https://www.infosecurity-magazine.com/news/supply-chain-attack-targets/) – Infosecurity Magazine
-   [solidity extensions](https://open-vsx.org/extension/juanblanco/solidity) – OpenVSX marketplace
-   [GlassWorm: First Self-Propagating Worm Using Invisible Code Hits OpenVSX Marketplace](https://www.paloaltonetworks.com/blog/security-operations/glassworm-first-self-propagating-worm-using-invisible-code-hits-openvsx-marketplace/) – Palo Alto Network
-   [VirusTotal Fiber.dll Detections](https://www.virustotal.com/gui/file/c14a969fb2a07d76a88c8a258a989928680c7fed85472726137d9f00fe7a9c5e/detection) – VirusTotal
-   [SleepyDuck Returns: 2 fake Solidity Open VSX extensions hide a backdoor in an MP4](https://yeethsecurity.com/blog/2026-09-24-Alejandroaranda-Duck-Song-Dropper) – Yeeth Security

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: Booba Project: A New Extortion Group Targeting Healthcare](https://unit42.paloaltonetworks.com/booba-project-extortion/ "Booba Project: A New Extortion Group Targeting Healthcare")
