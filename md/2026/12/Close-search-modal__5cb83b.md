---
title: Close search modal
source: https://unit42.paloaltonetworks.com/etherhiding-blockchain-c2-threat-hunting/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-31T23:14:47+08:00
trace_id: ecdffdf3-54f5-46a7-a046-d49e2ebd7265
content_hash: 4c01c43259ac615031faf74971738e4f0cdfbc70c1237a8554ffd36da66905c8
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 12
  succeeded: 12
  failed_urls: []
notion_page_id: 44775244-d011-8144-bf74-e28cb70407f7
ioc:
  cves:
    - CVE-2013-5948
    - CVE-2020-8515
    - CVE-2021-41653
  cwes: []
  hashes:
    - 000000000000000000000000000000000000000000000000000000000000001e
    - "0000000000000000000000000000000000000000000000000000000000000020"
    - 000000000000000000000000000000000000000000000000000000000000005e
    - 04e25a563f159308fc3e15fe9ccc9d2cf623d0cc
    - 08207b087f61d7e95e441e15fd6d40befd6ed308
    - 1505eda3da68e2ff9919b55a31018bd30a991236f041aee835f3bc4e430ce505
    - 16da95799cb8ab203f83e01afc030b1217198da4
    - 1d50703722729dd68e89d819f69efc5fb206bbe7
    - 27c7c36981c1ed5cfa2dcdb4b43c27a6baf6bea8
    - 46790e2ac7f3ca5a7d1bfce312d11e91d23383ff
    - 4dce7d4b1229f3705bdb70341484cf2eee36432e
    - 5bfb25b8255b61e5ffdf6804451534bcfa9f1dfd225e6c8cdcefb5f50d846898
    - 63447846f1dfdb9caf8cccdb775b281aab9c9082b3d1dbce63192711bbd1d69b
    - 68747470733a2f2f656e7465722d7076657269662d636f64652e696e666f0000
    - 68dce15c1002a2689e19d33a3ae509dd1feb11a5
    - a1decfb75c8c0ca28c10517ce56b710baf727d2e
    - b6bc9e1d0b2fb96ab7c47e04cb0be477410bc1f2
    - b6d9ca9fb9c495917f52251ab1d9d78ab8d0cfcd3c4d2b19f0ddd69fb696ceca
    - b8fb2bfb182a172b29c365ad6cf743449975c418
    - be8ec9843c18300cadc8cc99af9ad6d460427347b3d4918ba69294ce7b470000
    - c39eec4826baf31e61d4e1db9c897739c6327936
    - c5067045dc31d0b51d1fd49a0487f1c38fa0df84
    - caf2c54e400437da717cf215181b170f65187abf
    - df2208d4902aa1ec9a0957132ca86a4e1d40455b
    - e77c6a0e10f2a469fb2afa667c99180e186233a8
    - f4a32588b50a59a82fba148d436081a48d80832a
  domains: []
  tools: []
  techniques: []
---

## Executive Summary

Over the past year, threat actors have accelerated the migration of command-and-control (C2) operations from conventional web hosting to public blockchain networks using smart contracts. C2 techniques such as EtherHiding leverage decentralized, immutable infrastructure across networks including Polygon, BNB Smart Chain (BSC) and Ethereum. This effectively eliminates conventional disruption vectors like domain seizures, autonomous system number (ASN) blocks or server takedowns.

This report builds upon our [previous research into the Aeternum botnet](https://unit42.paloaltonetworks.com/aeternum-blockchain-c2-analysis/) by walking through the threat hunting process for tracking, decompiling and mapping blockchain-based C2 infrastructure at scale.

Defenders can turn the blockchain into an immutable, real-time threat intelligence source by exploiting a core operational tradeoff made by attackers. Reads using eth_call are free and invisible. However, infrastructure updates require signed, timestamped public transactions.

Palo Alto Networks customers are better protected from the threats discussed above through the following products and services:

-   [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire)
-   [Next-Generation Firewall](https://docs.paloaltonetworks.com/ngfw) with [Advanced Threat Prevention](https://docs.paloaltonetworks.com/advanced-threat-prevention/administration) subscription
-   [Advanced URL Filtering](https://docs.paloaltonetworks.com/advanced-url-filtering), [Advanced DNS Security](https://docs.paloaltonetworks.com/dns-security) and [Advanced IP Defense](https://www.paloaltonetworks.com/network-security/advanced-ip-defense)
-   [Cortex XDR](https://www.paloaltonetworks.com/cortex/cortex-xdr?_gl=1*13pmp8e*_ga*NzQyNjM2NzkuMTY2NjY3OTczNw..*_ga_KS2MELEEFC*MTY2OTczNjA2MS4zMS4wLjE2Njk3MzYwNjEuNjAuMC4w) and [XSIAM](https://www.paloaltonetworks.com/resources/datasheets/cortex-xsiam-aag)

[Unit 42 Threat Intel Services](https://www.paloaltonetworks.com/unit42/threat-intelligence) are designed to provide organizations with tailored intelligence and direct access to our analysts to help assess relevant threats, prioritize risks and determine appropriate actions.

If you think you might have been compromised or have an urgent matter, contact the [Unit 42 Incident Response team](https://start.paloaltonetworks.com/contact-unit42.html).

|     |     |
| --- | --- |
| **Related Unit 42 Topics** | **[Blockchain](https://unit42.paloaltonetworks.com/tag/blockchain/), [Ethereum](https://unit42.paloaltonetworks.com/tag/ethereum/), [C2](https://unit42.paloaltonetworks.com/tag/c2/)** |

## Understanding EtherHiding: Blockchain Vs. Conventional C2

Conventional C2 operations rely heavily on centralized infrastructure, such as attacker-controlled web servers, domain names and IP addresses. While effective, this model presents significant operational vulnerabilities for threat actors.

Defenders and security vendors can disrupt conventional C2 infrastructure through well-established intervention vectors, including:

-   Domain name seizures
-   IP/ASN blocking
-   Border Gateway Protocol (BGP) route hijacking
-   Coordinated server takedowns in collaboration with hosting providers

Once a domain or IP address is blocklisted or taken offline, infected endpoints lose connection to the threat actor, effectively neutralizing the campaign.

To bypass these disruption mechanisms, threat actors have increasingly adopted techniques like [EtherHiding](https://unit42.paloaltonetworks.com/web3-cloud-supply-chain-attacks/#section3SubHeading1), migrating their command infrastructure directly onto public, decentralized blockchain networks such as Polygon, BSC and Ethereum. Instead of hosting a server to serve instructions, attackers deploy smart contracts, which are self-executing code stored on the blockchain that act as immutable, decentralized dead-drop resolvers.

In a blockchain-based C2 model, malware on an infected host queries public remote procedure call (RPC) endpoints using standard JSON-RPC protocol requests (such as eth_call or eth_getStorageAt) to read data directly from smart contract storage. Each request targets a specific [smart contract address](https://nhimg.org/glossary/smart-contract-address/). The immutable destination host serves as the blockchain equivalent of a fixed IP address and includes a [function selector](https://nhimg.org/glossary/smart-contract-function-selector/), which is a 4-byte command trigger that directs the contract to execute specific code logic or return data.

Figure 1 below shows an example of this activity in the stream of web traffic. In this traffic, a POST request to a blockchain platform sends JSON-RPC-formatted data calling for a smart contract address and a function selector. The platform responds with JSON-RPC-formatted data containing the C2 information.

![Screenshot of a JSON response in a browser interface. The display shows HTTP request and response headers, including details like content type, user agent, and other metadata. The JSON response includes a request payload with keys "jsonrpc," "method," "params," and "id," along with a lengthy result value.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/61f306304a087c13.png)

Figure 1. Example of blockchain traffic calling for C2 information.

This architecture fundamentally alters the defender-versus-attacker dynamic through the following characteristics:

-   **No attacker-owned infrastructure to seize:** Because smart contracts reside across thousands of distributed blockchain validator nodes, there is no single server or domain host to take offline.
-   **Immutable code and data:** Once deployed, smart contract code cannot be altered or removed by hosting providers or law enforcement.
-   [**Gasless**](https://trustwallet.com/glossary/gasless-transactions) **and unverifiable read operations:** Interrogating a smart contract state via read-only calls requires no transaction fees (gas) and leaves no transaction trace on the blockchain, allowing thousands of bots to retrieve C2 commands simultaneously without generating on-chain gas costs.
-   **Blending into legitimate Web3 traffic:** RPC queries generated by malware target legitimate, highly trafficked public blockchain gateways, making network-level blocking difficult without risking false positives for legitimate decentralized applications.

However, this architecture introduces a second operational tradeoff for attackers. Gasless read operations are free and untraceable. However, publishing a new C2 address or changing configuration payload parameters requires the operator to issue a signed, gas-funded public transaction.

This updates the smart contract state. These write transactions leave permanent, timestamped records tied to specific wallet addresses on the public ledger. By monitoring these state-changing transactions, threat hunters can turn the immutable blockchain ledger into a real-time source of threat intelligence.

## In-the-Wild Malware Campaigns Leveraging Blockchain C2

### Aeternum

We published research on Aeternum [in August 2026](https://ctrlaltintel.com/research/Aeternum-Part-1/). This malware is a C++ botnet loader with its [C2 infrastructure](https://unit42.paloaltonetworks.com/aeternum-blockchain-c2-analysis/) entirely on the Polygon blockchain. Characteristics of Aeternum include:

-   **C2 methods and function selector:** It queries the getDomain() function via selector 0xb68d1809 directly on the public Polygon blockchain.
-   **Decentralized polling:** Infected devices continuously poll public RPC endpoints for instructions, fully eliminating conventional centralized servers.
-   **On-chain smart contracts:** Aeternum distributes instructions over 22 distinct smart contract addresses on the Polygon network to maintain high resilience. Primary contract addresses include:
    -   0x04E25a563f159308FC3E15fE9Ccc9D2CF623D0cc
    -   0x16dA95799CB8aB203f83e01AFC030B1217198Da4
    -   0x1D50703722729dD68e89D819F69eFc5Fb206bBe7
    -   0x27c7c36981c1ed5cFA2DCDb4B43C27A6BaF6bEa8
    -   0x4dcE7d4b1229F3705BDB70341484cF2EEE36432e
-   **Identified malware samples:**
    -   **Aeternum loader (**Build.exe**):** A UPX-packed initial 32-bit PE coded in C++ is designed to establish persistent local presence and deobfuscate endpoint string configurations.
        -   **SHA-256 hash:** 5bfb25b8255b61e5ffdf6804451534bcfa9f1dfd225e6c8cdcefb5f50d846898
    -   **Downloader payload (**DotNetZip.dll**):** A malicious DLL is retrieved from GitHub and executed locally to exfiltrate victim metadata over hard-coded Telegram bot tokens.
        -   **SHA-256 hash:** 1505eda3da68e2ff9919b55a31018bd30a991236f041aee835f3bc4e430ce505

### Smargaft

[Smargaft](https://blog.apnic.net/2024/04/01/smargaft-harnesses-etherhiding-for-stealthy-c2-hosting/) is another botnet malware that also uses smart contracts to host its C2 infrastructure. Characteristics of Smargaft include:

-   **C2 methods and function selector:** It queries the public BSC via a gasless, read-only eth_call using selector 0xd7ec3ad7 to read the stor1 state variable.
-   **Decentralized polling:** Infected devices rotate through 14 hard-coded public BSC RPC endpoints (such as Ankr) using the latest block tag to pull real-time instructions, completely bypassing centralized DNS.
-   **On-chain smart contracts:** This threat hosts its C2 infrastructure using the EtherHiding technique on the BSC. Primary contract addresses include:
    -   0xdf2208d4902aa1ec9a0957132ca86a4e1d40455b
    -   0xe77c6a0E10F2A469fb2afa667C99180E186233a8
-   **Identified malware profile:**
    -   **Initial access and propagation:** It has worm-like propagation targeting known router and digital video recorder (DVR) edge vulnerabilities, including [CVE-2013-5948](https://nvd.nist.gov/vuln/detail/cve-2013-5948) (ASUS), [CVE-2020-8515](https://nvd.nist.gov/vuln/detail/cve-2020-8515) (DrayTek) and [CVE-2021-41653](https://nvd.nist.gov/vuln/detail/cve-2021-41653).
    -   **Host evasion and persistence:** It executes an Interfere_proc function to mount virtual file systems over /proc/\[PID\] to blind system tools like netstat. It achieves persistence by recursively appending itself to system.sh scripts.

### ClearFake

[ClearFake](https://www.trendmicro.com/en_us/research/26/e/smart-contracts-for-command-and-control.html) is the nickname of a ClickFix campaign that uses the [EtherHiding](https://cloud.google.com/blog/topics/threat-intelligence/dprk-adopts-etherhiding) technique to store data for fake CAPTCHA/verification pages that distribute Windows or macOS malware. Characteristics of ClearFake include:

-   **C2 methods and function selector:** It queries the BSC testnet via eth_call using selector 0x6d4ce63c (representing the get() function) to retrieve the active C2.
-   **Payload encryption:** The inline JavaScript injected into compromised websites retrieves data and applies a static XOR key after decoding to complicate detection.
-   **On-chain smart contracts:** This threat hosts C2 infrastructure on the BSC testnet using the following primary contract addresses:
    -   0xA1decFB75C8C0CA28C10517ce56B710baf727d2e
    -   0x46790e2Ac7F3CA5a7D1bfCe312d11E91d23383Ff
    -   0x68DcE15C1002a2689E19D33A3aE509DD1fEb11A5
    -   0xf4a32588b50a59a82fbA148d436081A48d80832A
-   **Identified malware samples:**
    -   **Delivery:** It renders a fake Google reCAPTCHA overlay to trick users into copying and executing malicious commands via the Windows Run dialog.
    -   **Simultaneous payload deployment:** It delivers two stealthy stealers, SectopRAT and ACRStealer.
    -   **Host evasion and execution:** It implements isHeadless() and isLocalhost() sandbox checks. The Windows payload operates filelessly, using rundll32.exe to load a remote.camp DLL into memory and inject remote threads into browser processes.

### ErrTraffic

ErrTraffic is the nickname for a malware distribution framework that uses ClickFix lures. Characteristics of the [most recent version of ErrTraffic](https://www.levelblue.com/blogs/spiderlabs-blog/err-hiding-and-seek-how-errtraffic-v3-leverages-etherhiding-in-clickfix-campaign) include:

-   **C2 methods and function selector:** It queries public Polygon RPC endpoints via a gasless eth_call using selector 0x38bcdc1c (which translates to the getURL() function).
-   **Payload encryption:** The inline JavaScript injected into compromised websites retrieves data and applies a static XOR key after decoding to evade static detection.
-   **On-chain smart contracts:** ErrTraffic V3 operates its EtherHiding infrastructure on the Polygon network. It uses the same smart contract string hosting bytecode as the Aeternum botnet, confirming the same threat actor developed both tools. The threat actor is known as LenAI (not to be confused with generative AI tool LenAI). Primary contract addresses include:
    -   0x08207B087F61d7e95E441E15fd6d40BEfd6eD308
    -   0xcaf2c54e400437da717cf215181b170f65187abf (also owned by the Aeternum botnet operator)
-   **Identified malware samples:**
    -   **ErrTraffic V3 traffic distribution (TDS):** This multi-platform TDS initially compromises targets by dropping a PHP backdoor into WordPress mu-plugin directories.
    -   **ClickFix lure delivery:** It deploys multilingual social engineering overlays (fake BSOD, Cloudflare or browser updates). It dynamically generates an XOR-encrypted PowerShell payload and forces it into the victim's clipboard.
    -   **OpSec failure (backend API):** The malware communicates with its backend API using a token derived from a hard-coded hexadecimal key (API_Q2_KEY_HEX), allowing defenders to easily decrypt the outgoing C2 traffic.

## On-Chain Investigation Process: A Manual Threat Hunting Walkthrough

The previous sections described the characteristics of these campaigns. This section describes how we took them apart using only a packet capture, a block explorer, curl and a decompiler. Nothing here requires privileged access or a paid data feed. Every artifact we recover is public, permanent and readable by anyone with the contract address.

We use the Aeternum contract 0xB6bC9e1D0b2fB96Ab7C47E04Cb0BE477410bC1f2 on Polygon as the primary [worked example](https://tll.mit.edu/teaching-resources/how-people-learn/worked-examples/), and pivot to a ClearFake contract on BSC to cover the case where the on-chain payload is encrypted.

The investigation proceeds in five steps:

1.  Recover the contract address and function selector from network traffic
2.  Read the contract's storage directly to obtain the live C2 value
3.  Decrypt the payload when the operator does not store it in plaintext
4.  Decompile the bytecode to recover the contract's function set and access control
5.  Trace the transaction history to identify the operator and their other assets

### Identifying and Parsing JSON-RPC Traffic

The investigation begins with the sandbox capture. As previously shown in Figure 1, the implant retrieves its C2 server information using standard JSON-RPC, and the entire attack surface appears in a single HTTP POST request. Three fields in the HTTP POST from Figure 1 are request-relevant, which Table 1 below lists.

| **Field** | **Value** | **What It Gives You** |
| --- | --- | --- |
| Host | rpc-mainnet.matic.quiknode\[.\]pro | The chain. A public Polygon RPC provider, which is legitimate infrastructure shared with every wallet and decentralized application (dApp) on the network. |
| method | eth_call | Call for data from an Ethereum-compatible blockchain address |
| params\[0\].to | 0xb8fB2bfb182A172b29C365AD6CF743449975C418 | The smart contract address. This is the only C2 artifact present in the binary. |
| params\[0\].data | 0xb68d1809 | The function selector. Four bytes, no arguments appended. |

Table 1. Key fields for retrieving C2 server information.

The method field is eth_call, which tells us this is a read. It is gasless, it is never mined into a block and it produces no on-chain record of the infected host. A proxy log therefore shows a Web3 API call that is indistinguishable from benign traffic. There is no domain and no IP address to extract, which is why this technique evades conventional network indicators of compromise (IoC) extraction.

#### Resolving the Selector

A function selector is the first 4 bytes of the Keccak-256 hash of the function's canonical signature:

keccak256("getDomain()")\[:4\] = b68d1809

The mapping is one way, so recovering the name means looking it up in a rainbow table of known signatures. Querying 0xb68d1809 against [4byte.directory](https://www.4byte.directory/signatures/?bytes4_signature=0xb68d1809) returns a single hit: getDomain() as Figure 2 notes.

![Screenshot of a search result table with columns for ID, Text Signature, and Bytes Signature. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c4e897672dfa9ea2.png)

Figure 2. 4byte.directory lookups for 0xb68d1809 (hit).

This is the highest-value pivot in the whole capture. A bare 4-byte selector with no arguments, resolving to a getter named getDomain(), tells us that the implant is reading a domain out of contract storage. 0xb68d1809 becomes a durable hunting signature in its own right, because every Aeternum sample queries it.

Not every selector resolves. Searching for 0xb249cd2d — the method we later observe on every write transaction to this contract — returns nothing, because the 4-byte directory only contains signatures somebody has submitted.

We recovered the C2 server domain in the decompilation step below.

#### Decoding the Response

The RPC response is 743 bytes of application binary interface (ABI)-encoded hex string containing 0x68747470733a2f2f656e7465722d7076657269662d636f64652e696e666f0000. Using a programming language designed for developing Ethereum smart contracts named [Solidity](https://www.soliditylang.org/about/), we recovered a dynamic string as three words noted in Table 2.

| **Word** | **Value** | **Meaning** |
| --- | --- | --- |
| \[0\] | 0x20 | Offset to the string data (32 bytes) |
| \[1\] | 0x1e | Length of the string (30 bytes) |
| \[2\] | 68747470733a2f2f656e7465722d7076657269662d636f64652e696e666f0000 | The string data right-padded with trailing zeros in ABI encoding |

Table 2. Words, values and meanings recovered from the ABI-encoded hex string.

Decoding the third word as ASCII text reveals the following information in Table 3.

| **Hex Bytes** | **ASCII Characters** | **Resolved C2 URL (Defanged)** |
| --- | --- | --- |
| 68 74 74 70 73 3a 2f 2f | https:// | hxxps\[:\]//enter-pverif-code\[.\]info |
| 65 6e 74 65 72 2d... 6f | enter-pverif-code.info |

Table 3. Decoded information from the last word in Table 2.

That decodes to hxxps\[:\]//enter-pverif-code\[.\]info, which is the active C2 URL the implant received at capture time. Nothing is encrypted, and nothing is obfuscated. The operator's live configuration is sitting in public storage in plaintext.

### Directly Interrogating Storage Slots (eth_getStorageAt)

Decoding the captured response tells us what the C2 domain was when the sandbox ran. Because storage is mutable and the operator rotates it, we need the value as of right now. We also want it without relying on the contract exposing a getter at all.

Solidity assigns state variables to sequentially numbered storage slots at compile time, and those slots are world-readable via eth_getStorageAt regardless of the declared visibility. private is a source-level convention, not an access control.

Reading slot 0 and slot 1 of the contract reveals the text noted in Figure 3.

![A command line code snippet for making an HTTP POST request to a URL using the \`curl\` command. The request uses the JSON content type and includes parameters for an Ethereum method call with specific hex addresses and ID values.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5ce6c41f7c59ef27.png)

Figure 3. Decoded text from the smart contract.

Both slots return data shown below in Figure 4.

![Screenshot showing hexadecimal hash codes for two slots labeled "Slot 0" and "Slot 1".](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dfdfd75470a57800.png)

Figure 4. Reading slots via eth_getStorageAt curl and slot 0 / slot 1 output.

Slot 0 is left-padded with 12 zero bytes, which is how a 20-byte address is stored in a 32-byte word. The value is 0xcaf2c54e400437da717cf215181b170f65187abf, which is the admin wallet. This becomes the attribution pivot in the final step.

Slot 1 is the C2 server. Decoding the ASCII gives hxxps\[:\]//enter-pverif-code\[.\]info.

The trailing 0x3c is worth understanding, because it is a reliable tell. Solidity packs a string shorter than 32 bytes directly into its slot, storing the data in the high-order bytes and length \* 2 in the lowest byte. Here 0x3c is 60, so the string is 30 bytes, exactly the length of hxxps\[:\]//enter-pverif-code\[.\]info. If the low byte had been odd, the string would have been 32 bytes or longer and the slot would instead hold length \* 2 + 1, with the data living at keccak256(slot).

Based on these results, two things are worth noting:

1.  This recovers the C2 server data without calling the contract. We never invoked getDomain(). Even if the operator removed the getter or gated it behind an authorization check, the value would still be readable, because storage is public at the protocol level.
2.  The storage layout is consistent across families. Across every contract we examined, slot 0 holds the admin address and slot 1 holds the C2 value. That consistency is itself a fingerprint. These contracts are template clones, and checking two slots is often enough to triage an unknown address.

### Reversing On-Chain Payload Encryption

Not every operator stores the payload in plaintext. When examining a ClearFake contract on BSC, 0xc39eec4826baf31e61d4e1db9c897739c6327936, the transaction list shown in Figure 5 below contains eight records, seven of which call a method the explorer labels set.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/84ff3803e917521d.png)

Figure 5. BSC transaction list for the ClearFake contract.

Examining one of the transaction details in Figure 6 reveals the encrypted input data payload.

![Screenshot of a transaction details page from BscScan. The transaction hash is displayed, indicating a successful status. Details include the transaction action invoking a PancakeSwap V2 function, as well as specific information about gas used, gas price, and the block number. Additional numerical data and hexadecimal codes are visible throughout the page.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a586284838d87b2a.png)

Figure 6. Transaction detail with non-hex input data.

Some online transaction viewers display the input data with the method ID and subsequent 32-byte words as shown below:

|     |     |
| --- | --- |
| 1<br><br>2<br><br>3<br><br>4<br><br>5<br><br>6 | MethodID: 0x0399321e<br><br>\[0\]: 0000000000000000000000000000000000000000000000000000000000000020<br><br>\[1\]: 000000000000000000000000000000000000000000000000000000000000005e<br><br>\[2\]: b6d9ca9fb9c495917f52251ab1d9d78ab8d0cfcd3c4d2b19f0ddd69fb696ceca<br><br>\[3\]: 63447846f1dfdb9caf8cccdb775b281aab9c9082b3d1dbce63192711bbd1d69b<br><br>\[4\]: be8ec9843c18300cadc8cc99af9ad6d460427347b3d4918ba69294ce7b470000 |

The ABI envelope is intact. The first 32-byte word at \[0\] is the offset. The second 32-byte word at \[1\] is the length of the data at 0x5e, which translates to 94 bytes. The remaining words at \[2\], \[3\] and \[4\] represent the remaining data: 94 bytes followed by 2 bytes of null-byte padding.

This input data is structurally the same set call as Aeternum's updateDomain, only the payload differs. The hex-encoded values represent 94 bytes of encoded data.

A note on triage: entropy will not settle this for you. At 94 bytes, a repeating-key XOR scores around 6 bits per byte, which sits inside the range you would expect from genuinely random data. Short samples are too small for entropy to separate weak obfuscation from real cryptography, and treating a high score as evidence of AES will send you down the wrong path.

What does work is that XOR is linear:

cipher = plain ⊕ key ⟹ key = cipher ⊕ plain

If you can guess any run of plaintext (a crib), you recover the key bytes underneath it for free. C2 configuration blobs are excellent crib targets, because they almost always contain https://,.php,.exe or a delimiter.

Dragging the crib https:// across the ciphertext and XORing at each offset, the first position produces a result that is not noise. We can see this from the XOR value below:

|     |     |
| --- | --- |
| 1<br><br>2<br><br>3 | ciphertext\[0:8\] b6 d9 ca 9f b9 c4 95 91<br><br>crib 68 74 74 70 73 3a 2f 2f "https://"<br><br>XOR value de ad be ef ca fe ba be ← "deadbeefcafebabe" |

Eight bytes of recovered keystream spelling two well-known hacker magic constants is not a coincidence. Extending the drag recovers the full 12-byte key:

deadbeefcafebabe13374269

Four stacked constants: deadbeef, cafebabe, 1337, 4269. Applying it to all 94 bytes reveals the following text shown below in Figure 7.

![Screenshot displaying three URLs, likely related to computer scripts or executables. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e934be52093a3972.png)

Figure 7. Decoded text string from the 94-byte blob.

The text shown above in Figure 7 represents three pipe-delimited URLs with no padding. This is why the length was 94 and not a multiple of a block size, another sign that this was never a block cipher. Table 4 below lists the URLs and their likely roles.

| **URL** | **Likely role** |
| --- | --- |
| hxxps\[:\]//legsotier\[.\]us/zip.php | Archive/stage 1 |
| hxxps\[:\]//reservedljsu1\[.\]my/app.exe | Executable payload |
| hxxps\[:\]//reservedljsu1\[.\]my/dll.php | DLL, likely sideloaded |

Table 4. URLs from the decoded configuration blob.

Where a crib drag does not immediately land, the same linearity supports a column attack. For a candidate key length L, split the ciphertext into L columns containing every L-th byte. A column is solvable if some single byte decrypts all of it into the expected character set, and L is correct only when every column solves. That is 256 × L candidates rather than 256^L — for a 12-byte key, roughly 3,000 tests instead of 8 × 10^28.

We also resolved the method here. The explorer labels 0x0399321e as set, but the signature is absent from 4byte.directory. Hashing candidate signatures against it identifies the function as set(bytes). Note the choice of the word bytes, not string, which is consistent with an operator who intended to store a binary blob rather than text.

### Ethereum Virtual Machine (EVM) Bytecode Decompilation and Function Fingerprinting

The [EVM](https://medium.com/@andrey_obruchkov/introduction-to-the-ethereum-virtual-machine-evm-bb4162d6dc53) is a core component of Ethereum, and it runs the code of smart contracts.

In this case, the contract is unverified. There is no source and no ABI. Figure 8 below shows an example of a transaction record, where the only thing the explorer will give us is the creation transaction's input data. Everything about the contract's behavior has to come out of the bytecode.

![Screenshot of a computer screen displaying a detailed Ethereum transaction summary. The interface includes hash identifiers, block number, transaction value, and other metrics. Sections visible are Overview, Event logs, State Diff, Gas & Usage by Txn, and Tokens Transferred. Ethereum-related data is presented in a structured format.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3c3aefb331faf57a.png)

Figure 8. Smart contract bytecode creation transaction input data.

#### Enumerating the Dispatch Table

We can recover the full external interface without any tooling. The Solidity compiler emits a dispatch table at the top of every contract, one comparison block per externally callable function. These functions are:

-   DUP1 - duplicates the incoming selector
-   PUSH4 *<selector>* - push this function's expected selector
-   EQ - compare
-   PUSH2 *<destination>* - push the address of the function body

Every PUSH4 immediately followed by EQ is therefore a function the contract answers to, and walking those pairs enumerates the entire attack surface directly from bytes.

One caveat that matters in practice. You have to walk instructions, not raw bytes. PUSH1–PUSH32 (0x60–0x7f) carry their operands inline, so a naive byte scan will match 0x14 (EQ) or a four-byte pattern that happens to sit inside a PUSH immediate and invent functions that do not exist. Decode the opcode stream and skip each PUSH's operand bytes.

#### Decompiling

For structure rather than just a function list, we used the [Heimdall EVM toolkit](https://github.com/Jon-Becker/heimdall-rs), which performs symbolic execution against the runtime bytecode. Below, Figure 9 shows an example of a shell command using Heimdall to decompile an Aeternum smart contract.

![Code snippet for decompiling using Heimdall, including an address, RPC URL, and options for output and inclusion.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f7107b152f61252f.png)

Figure 9. Using Heimdall to decompile a smart contract.

Heimdall needs the runtime bytecode returned by eth_getCode, not the creation bytecode shown in the deployment transaction. Given creation code, it will decompile only the constructor.

The recovered contract skeleton from the output shown below in Figure 10 confirms the storage layout that we read directly in the previous step.

![Blockchain smart contract code written in Solidity with comments, variables, and conditional logic.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1a8a66b370640289.png)

Figure 10. Heimdall decompiler output showing a recovered contract skeleton, admin gate and getDomain().

This Solidity contract declares a reconstructed storage layout with a 32-byte value (URL or C2 information) as a public admin address.

|     |     |
| --- | --- |
| 1<br><br>2<br><br>3<br><br>4<br><br>5 | contract DecompiledContract {<br><br>bytes32 store_a;<br><br>address public admin;<br><br>mapping(bytes32 => bytes32) storage_map_b;<br><br>} |

Two functions matter: getDomain() (the read path) and an unnamed write function, Unresolved_b249cd2d (the update path). The getDomain() function resolves cleanly and returns the packed contents of store_a — this is what the implant calls to fetch its C2 domain. The Heimdall decompiler couldn't recover the write function's name, but the bytecode reveals the one check we care about:

|     |     |
| --- | --- |
| 1<br><br>2<br><br>3<br><br>4<br><br>5<br><br>6<br><br>7 | /// @custom:selector 0xb249cd2d<br><br>/// @custom:signature Unresolved_b249cd2d(uint256 arg0) public view<br><br>function Unresolved_b249cd2d(uint256 arg0) public view {<br><br>...<br><br>require(address(msg.sender) == (address(admin / 0x01)), "You are not the admin");<br><br>...<br><br>} |

The decompiler could not name the function, but it recovered the thing we actually care about. The write is gated on msg.sender == admin, with the error string "You are not the admin" left in the bytecode. Only the wallet in slot 0 can rotate the C2 URL. That single requirement is what makes slot 0 an attribution primitive rather than just another address.

#### Fingerprinting an unnamed selector

The value for function selector 0xb249cd2d is absent from 4byte.directory, so we recovered the value by hypothesis and verification. Given a getter named getDomain() and a setter that takes a string, the obvious candidate is updateDomain(string). We compiled a stub using the Solidity compiler (solc) and asked for the hashes by using the following test file:

|     |     |
| --- | --- |
| 1<br><br>2<br><br>3<br><br>4<br><br>5<br><br>6<br><br>7<br><br>8<br><br>9<br><br>10<br><br>11 | // Test.sol<br><br>// SPDX-License-Identifier: MIT<br><br>pragma solidity ^0.8.30;<br><br>contract Test {<br><br>string public domain;<br><br>function getDomain() public view returns (string memory) {<br><br>return domain;<br><br>}<br><br>} |

This test file (Test.sol) returned the results shown below in Figure 11 when using solc.

![Screenshot of a terminal window displaying a Solidity smart contract code snippet. The terminal shows a command to compile a file using the Solidity compiler, displaying the function signatures in the console.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/604ca6821fba163c.png)

Figure 11. Function signatures in smart contracts via solc --hashes Test.sol.

As Figure 11 above shows, getDomain() reproduces b68d1809 exactly, which validates the method. Applying the same procedure to the candidate setter confirms keccak256("updateDomain(string)")\[:4\] = b249cd2d.

This guess-and-verify loop is the general technique for unnamed selectors. Propose a signature from the surrounding context, hash it, then compare. It costs seconds per candidate, and it is deterministic. Either the hash matches or the guess was wrong.

Fingerprinting caveat: selectors are derived from names, so renaming getDomain() to fetchC2() produces an entirely different selector and evades any signature built on a single selector match. Generic selectors cut the other way.

The ClearFake campaign's 0x6d4ce63c function selector converts to a plain get(), which thousands of benign contracts expose. Treat a single-selector match as a triage signal, not a verdict, and corroborate it with the storage layout and the deployer.

### Tracing Transactions and Operator Attribution

Reads leave no trace, but every rotation the operator performs is a signed, permanently recorded transaction. This is the asymmetry that our entire investigation rests on. The property that prevents the C2 infrastructure from being taken down also produces a complete public audit log of its operation.

#### The Contract's Write History

The explorer view of the smart contract address 0xb6bc9e1d0b2fb96ab7c47e04cb0be477410bc1f2 shows 33 records. Two patterns are immediately visible:

-   Every transaction calls the same method, 0xb249cd2d. This is the updateDomain(string) we identified above.
-   Every transaction originates from the same wallet address at 0xcaf2c54e400437da717cf215181b170f65187abf, which matches the admin address we read out of slot 0.

The two independent sources agree, which confirms the access-control model recovered from the bytecode is the one actually in use.

Opening any single transaction gives the value that was written. For the [transaction at block 91396668](https://polygonscan.com/tx/0xb4982f37f08358cbcc9c9195557053dba5761a05bb62c27021d5a1478d3a81f7), we see the following input data:

|     |     |
| --- | --- |
| 1<br><br>2<br><br>3<br><br>4 | MethodID: 0xb249cd2d<br><br>\[0\]: 0000000000000000000000000000000000000000000000000000000000000020<br><br>\[1\]: 000000000000000000000000000000000000000000000000000000000000001e<br><br>\[2\]: 68747470733a2f2f656e7465722d7076657269662d636f64652e696e666f0000 |

Slot 0 is the offset of 0x20, and slot 1 is the offset at 0x1e, which is 30 bytes. The hex values in slot 2 decode to the URL for

hxxps\[:\]//enter-pverif-code\[.\]info. This is the same value that we read from slot 1(store_a) directly. The calldata and the storage slot agree, which closes the loop between the write path and the read path.

Iterating over the transaction list reconstructs the full rotation history. One Aeternum contract's event log yields five rotations in seven days, as Table 5 below shows.

| **Transaction Block ID** | **Overwritten Value → New Value** |
| --- | --- |
| 76139034 | 176.46.158\[.\]52 → hxxps\[:\]//127.0.0\[.\]1:7101 |
| 76139527 | hxxps\[:\]//127.0.0\[.\]1:7101 → fe7ddc88…490ab |
| 76167390 | fe7ddc88…490ab → a8edfb3b…174c7 |
| 76201175 | a8edfb3b…174c7 → 176.46.158\[.\]52 |
| 76281304 | 176.46.158\[.\]52 → 31.172.80\[.\]212 |

Table 5. Seven days of rotation history from the Aeternum smart contract.

This rotation history reveals three observations

-   The first two rotations are 18 minutes apart. That cadence is a human at a keyboard, not a scheduled job. This is most likely a mistake being corrected.
-   176.46.158\[.\]52 is rotated away and later returns. Infrastructure reuse across a rotation cycle indicates a single operator managing a small pool, rather than a resold or shared kit.
-   hxxps\[:\]//127.0.0\[.\]1:7101 is loopback. It cannot serve any victim. Either a staging value pushed to production by accident, or a deliberate kill-switch to park the implants. Either way, it is an operational error, permanently recorded and still readable months later.

#### Pivoting to the operator

Loading the admin wallet address 0xcaf2c54e400437da717cf215181b170f65187abf in the explorer changes the scope of the investigation considerably. When we checked, the address carried 950 records and 699 outbound transactions. It is already flagged by the explorer as a hack address and tagged as a MetaMask Swap user.

Sorting its history by method reveals a detail that the contract-level view cannot show. Included in the 0xb249cd2d rotation calls are transactions using a different method of 0x60806040, and contract-creation transactions (e.g., the deployment at block 87969408 that created the smart contract at 0xc5067045dc31d0b51d1fd49a0487f1c38fa0df84).

Those creations are the campaign. Each one is another contract the same operator deployed, and each can be run back through the same process: read slot 1 for its live C2 URL, read slot 0 to confirm the admin, diff its bytecode against a known sample.

This is also where the malware families connect. The same wallet owns 0xcaf2c54e400437da717cf215181b170f65187abf-controlled infrastructure appearing in ErrTraffic V3 activity, and ErrTraffic reuses the identical string-hosting contract bytecode as Aeternum. Shared operator plus shared contract template is a considerably stronger attribution claim than either signal alone, and it is what links the two tool sets to the actor tracked as LenAI.

#### Querying Blockchain C2 Data Programmatically

The same pivots that we did manually are available through the [Etherscan API V2](https://info.etherscan.com/etherscan-api-v2-multichain/). This uses one unified endpoint with a numeric chain ID (for example, 137 for Polygon), so a single key works across Polygon, BSC and Ethereum. Table 6 shows examples of Etherscan API calls.

| **Goal** | **API Call** |
| --- | --- |
| Current C2 URL value | module=proxy&action=eth_getStorageAt&address=<CONTRACT>&position=0x1&tag=latest |
| What the malware reads | module=proxy&action=eth_call&to=<CONTRACT>&data=<SELECTOR>&tag=latest |
| Deployer and deploy block | module=contract&action=getcontractcreation&contractaddresses=<CONTRACT> |
| Full rotation history | module=account&action=txlist&address=<CONTRACT>&startblock=0&endblock=99999999&sort=asc |

Table 6. Examples of Etherscan V2 API calls.

One practical constraint is that the free tier for Etherscan API is limited to three requests per second, so these queries must be issued sequentially when sweeping a list of contracts.

#### What the Investigation Walkthrough Recovers

Starting from a single packet capture with no domain and no IP address in it, the five steps above produce the results shown below in Table 7.

| **Step** | **Output** |
| --- | --- |
| JSON-RPC parsing | Chain, contract address, function selector, C2 at capture time |
| Storage interrogation | Live C2 value and admin wallet, without calling the contract |
| Payload decryption | Plaintext URLs from an encrypted set(bytes) blob |
| Decompilation | Full function set, storage layout and the admin-only write gate |
| Transaction tracing | Complete rotation timeline, operator wallet and sibling contracts |

Table 7. Results of the Investigation walkthrough.

Each of these steps is manual, and each of them is repeatable by anyone with the contract address. The technique that removes the takedown lever from defenders also hands them a permanent, timestamped, public record of the campaign in exchange that does not expire.

## Conclusion

The adoption of smart contract-based C2 operations represents a paradigm shift in threat actor infrastructure. By embedding C2 dead-drops within public blockchains like Polygon and BSC, cybercriminals effectively bypass conventional network defenses, domain seizures and provider takedowns.

However, this architectural shift creates a critical operational vulnerability. While gasless reads are free and untraceable, infrastructure updates demand signed, timestamped public transactions on an immutable ledger. This tradeoff seems to be worth the risk for the attackers using this method, even if defenders can audit every C2 rotation, read live payloads directly from storage and trace operator wallets across campaigns.

As demonstrated in this report, defenders can leverage standard Web3 tools to turn the blockchain into a permanent, real-time threat intelligence repository. These tools include:

-   JSON-RPC interrogation
-   Storage slot analysis
-   XOR crib dragging
-   Bytecode decompilation
-   Transaction tracing

By tracking state-changing transactions and contract templates, security researchers can maintain continuous visibility over active C2 channels, uncover operator wallet networks and attribute decentralized malware campaigns across the Web3 ecosystem.

Palo Alto Networks customers are better protected from the threats discussed above through the following products and services:

-   The [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire) machine-learning models and analysis techniques have been reviewed and updated in light of the indicators shared in this research.
-   [Next-Generation Firewall](https://docs.paloaltonetworks.com/ngfw) with the [Advanced Threat Prevention](https://docs.paloaltonetworks.com/advanced-threat-prevention/administration) security subscription can help block the attacks with best practices via the following Threat Prevention signatures: [87176](https://threatvault.paloaltonetworks.com/?query=87176), [87177](https://threatvault.paloaltonetworks.com/?query=87177), [87178](https://threatvault.paloaltonetworks.com/?query=87178), [87156](https://threatvault.paloaltonetworks.com/?query=87156), [87116](https://threatvault.paloaltonetworks.com/?query=87116).
-   [Advanced URL Filtering](https://docs.paloaltonetworks.com/advanced-url-filtering), [Advanced DNS Security](https://docs.paloaltonetworks.com/dns-security) and [Advanced IP Defense](https://www.paloaltonetworks.com/network-security/advanced-ip-defense) identify known domains and URLs associated with this activity as malicious.
-   [Cortex XDR](https://www.paloaltonetworks.com/cortex/cortex-xdr?_gl=1*13pmp8e*_ga*NzQyNjM2NzkuMTY2NjY3OTczNw..*_ga_KS2MELEEFC*MTY2OTczNjA2MS4zMS4wLjE2Njk3MzYwNjEuNjAuMC4w) and [XSIAM](https://www.paloaltonetworks.com/resources/datasheets/cortex-xsiam-aag) are designed to help to prevent the threats described in this article, by employing the [Malware Prevention Engine](https://docs-cortex.paloaltonetworks.com/r/Cortex-XDR/Cortex-XDR-4.x-Documentation/Malware-protection). This approach combines several layers of protection, including [Advanced WildFire](https://docs.paloaltonetworks.com/wildfire), Behavioral Threat Protection and the Local Analysis module, to prevent both known and unknown malware from causing harm to endpoints.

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

Table 8 lists the indicators for Aeternum activity.

| **Type** | **Value** | **Description** |
| --- | --- | --- |
| SHA-256 hash | 5bfb25b8255b61e5ffdf6804451534bcfa9f1dfd225e6c8cdcefb5f50d846898 | Aeternum C++ loader executable (Build.exe) |
| SHA-256 hash | 1505eda3da68e2ff9919b55a31018bd30a991236f041aee835f3bc4e430ce505 | Malicious downloaded DotNetZip.dll |
| Filename | Build.exe | Aeternum initial loader |
| Filename | DotNetZip.dll | Malicious payload executed by the loader |
| Filename | putty.exe | Benign file downloaded for testing/staging |
| Domain | api.telegram\[.\]org | Telegram API endpoint for exfiltration/C2 |
| Repository | hxxps\[:\]//github\[.\]com/lencod/ | Repository hosting malicious file artifacts |
| Repository | hxxps\[:\]//github\[.\]com/Mash3Do/ | Repository hosting malicious file artifacts |
| Contract Address | 0x04E25a563f159308FC3E15fE9Ccc9D2CF623D0cc | Aeternum Polygon smart contract address |
| Contract Address | 0x16dA95799CB8aB203f83e01AFC030B1217198Da4 | Aeternum Polygon smart contract address |
| Contract Address | 0x1D50703722729dD68e89D819F69eFc5Fb206bBe7 | Aeternum Polygon smart contract address |
| Contract Address | 0x27c7c36981c1ed5cFA2DCDb4B43C27A6BaF6bEa8 | Aeternum Polygon smart contract address |
| Contract Address | 0x4dcE7d4b1229F3705BDB70341484cF2EEE36432e | Aeternum Polygon smart contract address |
| Contract Address | 0xb8fB2bfb182A172b29C365AD6CF743449975C418 | Aeternum Polygon smart contract address |
| Contract Address | 0xB6bC9e1D0b2fB96Ab7C47E04Cb0BE477410bC1f2 | Aeternum Polygon smart contract address |
| RPC Endpoint | hxxps\[:\]//polygon.rpc.hypersync\[.\]xyz/ | Polygon RPC endpoint |
| RPC Endpoint | hxxps\[:\]//public.stackup\[.\]sh/api/v1/node/polygon-mainnet | Polygon RPC endpoint |

Table 8. Indicators for Aeternum activity.

Table 9 lists the indicators for Smargaft activity.

| **Type** | **Value** | **Description** |
| --- | --- | --- |
| Function Selector | 0xd7ec3ad7 | stor1 read function selector |
| Contract Address | 0xdf2208d4902aa1ec9a0957132ca86a4e1d40455b | BSC smart contract address |
| Contract Address | 0xe77c6a0E10F2A469fb2afa667C99180E186233a8 | BSC smart contract address |

Table 9. Indicators for Smargaft activity.

Table 10 lists the indicators for ClearFake activity.

| **Type** | **Value** | **Description** |
| --- | --- | --- |
| Function Selector | 0x6d4ce63c | get() function selector |
| Function Selector | 0x0399321e | set(bytes) function selector |
| Contract Address | 0xA1decFB75C8C0CA28C10517ce56B710baf727d2e | BSC testnet smart contract address |
| Contract Address | 0x46790e2Ac7F3CA5a7D1bfCe312d11E91d23383Ff | BSC testnet smart contract address |
| Contract Address | 0x68DcE15C1002a2689E19D33A3aE509DD1fEb11A5 | BSC testnet smart contract address |
| Contract Address | 0xf4a32588b50a59a82fbA148d436081A48d80832A | BSC testnet smart contract address |
| Contract Address | 0xc39eec4826baf31e61d4e1db9c897739c6327936 | BSC smart contract address |
| C2 URL | hxxps\[:\]//legsotier\[.\]us/zip\[.\]php | Archive/stage 1 URL |
| C2 URL | hxxps\[:\]//reservedljsu1\[.\]my/app\[.\]exe | Executable payload URL |
| C2 URL | hxxps\[:\]//reservedljsu1\[.\]my/dll\[.\]php | DLL payload URL |
| XOR Key | deadbeefcafebabe13374269 | XOR keystream for payload decryption |

Table 10. Indicators for ClearFake activity.

Table 11 lists the indicators for ErrTraffic.

| **Type** | **Value** | **Description** |
| --- | --- | --- |
| Function Selector | 0x38bcdc1c | getURL() function selector |
| Contract Address | 0x08207B087F61d7e95E441E15fd6d40BEfd6eD308 | Polygon smart contract address |
| Contract Address | 0xcaf2c54e400437da717cf215181b170f65187abf | Polygon smart contract address (owned by Aeternum operator) |

Table 11. Indicators for ErrTraffic activity.

Table 12 lists the shared blockchain and campaign indicators.

| **Type** | **Value** | **Description** |
| --- | --- | --- |
| Function Selector | 0xb68d1809 | getDomain() function selector |
| Function Selector | 0xb249cd2d | updateDomain() function selector |
| Operator Address | 0xcaf2c54e400437da717cf215181b170f65187abf | LenAI's primary smart contract address/admin wallet |
| Contract Address | 0xc5067045dc31d0b51d1fd49a0487f1c38fa0df84 | Smart contract address created by LenAI wallet |
| C2 Domain | hxxps\[:\]//cdnjsdelivr\[.\]beer/ | C2 domain pushed via updateDomain |
| C2 Domain | hxxps\[:\]//enter-pverif-code\[.\]info | C2 domain retrieved from Polygon contract storage |
| IP Address | 31.172.80.212 | Resolved C2 IP address from contract storage |
| IP Address | 176.46.158.52 | C2 IP address from contract write history |
| XOR Key | helo1 | XOR key for C2 |
| XOR Key | $m7*rYpry3 | XOR key for domain decryption |

Table 12. Shared blockchain and campaign indicators.

## Additional Resources

![Learn icon](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/4ebde671ada7d2d6.svg)

-   [Aeternum Loader: When your C2 lives forever - Ctrl-Alt-Intel](https://ctrlaltintel.com/research/Aeternum-Part-1/)
-   [The Permanent Threat: Analyzing Aeternum's Blockchain-Based C2](https://unit42.paloaltonetworks.com/aeternum-blockchain-c2-analysis/) – Unit 42, Palo Alto Networks
-   [Smargaft harnesses EtherHiding for stealthy C2 hosting](https://blog.apnic.net/2024/04/01/smargaft-harnesses-etherhiding-for-stealthy-c2-hosting/) – APNIC Blog
-   [Smart Contracts for C&C: How ClearFake Hid in Plain Sight on BSC Testnet](https://www.trendmicro.com/en_us/research/26/e/smart-contracts-for-command-and-control.html) – Trend Micro
-   [DPRK Adopts EtherHiding: Nation-State Malware Hiding on Blockchains](https://cloud.google.com/blog/topics/threat-intelligence/dprk-adopts-etherhiding) – Google Cloud Threat Intelligence
-   [Err-Hiding and Seek: How ErrTraffic v3 Leverages EtherHiding in ClickFix Campaign](https://www.levelblue.com/blogs/spiderlabs-blog/err-hiding-and-seek-how-errtraffic-v3-leverages-etherhiding-in-clickfix-campaign) – LevelBlue SpiderLabs Blog
-   [Worked Examples](https://tll.mit.edu/teaching-resources/how-people-learn/worked-examples/) – MIT Teaching + Learning Lab
-   [Ethereum Signature Database (0xb68d1809)](https://www.4byte.directory/signatures/?bytes4_signature=0xb68d1809) – 4byte.directory (dynamic database query page)
-   [About | Solidity Programming Language](https://www.soliditylang.org/about/) – Solidity
-   [Introduction to the Ethereum Virtual Machine (EVM)](https://medium.com/@andrey_obruchkov/introduction-to-the-ethereum-virtual-machine-evm-bb4162d6dc53) – Medium (unconfirmed exact page title; inferred from URL slug)
-   [Jon-Becker/heimdall-rs](https://github.com/Jon-Becker/heimdall-rs) – GitHub
-   [Polygon Transaction 0xb4982f37...](https://polygonscan.com/tx/0xb4982f37f08358cbcc9c9195557053dba5761a05bb62c27021d5a1478d3a81f7) – PolygonScan (dynamic block explorer transaction page)
-   [Etherscan API V2: Multichain](https://info.etherscan.com/etherscan-api-v2-multichain/) – Etherscan Information Center

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: Clear Rules, Creative Excuses: What Using ARTEX Teaches Us About Guardrails](https://unit42.paloaltonetworks.com/what-using-artex-teaches-us-about-guardrails/ "Clear Rules, Creative Excuses: What Using ARTEX Teaches Us About Guardrails")

Array ( )
