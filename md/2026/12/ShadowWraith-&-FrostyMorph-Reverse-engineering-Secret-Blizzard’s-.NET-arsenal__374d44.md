---
title: "ShadowWraith & FrostyMorph: Reverse engineering Secret Blizzard’s .NET arsenal"
source: https://www.microsoft.com/en-us/security/blog/2026/12/11/shadowwraith-frostymorph-reverse-engineering-secret-blizzards-net-arsenal/
source_host: www.microsoft.com
clip_date: 2026-12-12T02:16:58+08:00
trace_id: e87cbcef-33b1-4072-a6af-d0ad0cb9a38d
content_hash: ebfd652ac2aceb4aae5557f2d66109911094b4e7b04052ce43d9d91e22cd063d
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-8156-867a-da8baa3fdca9
ioc:
  cves: []
  cwes: []
  hashes:
    - 2af7b513c05e76d7da5f75bb0a223c894a706c99ef2c2ddfe4eae542f95a08e0
    - 45bb8d1ab2c13bf4354294e13d3c9be15de625d807301905b98462f43f93e893
    - 5e83b384a2f3d824611152e9dc7e7537b8f97908a9e86920ad83ecffa8687b71
    - c215f5a83d31fcf0e4c09866676c553a934c0885aed6914c41cbce9b56bc7f16
    - dfd5cb91d06b9649d4cab500343af80ad1144a9e46641cc406f43dd169003c22
    - e1d16fb635060d23e889b0617d77f0cf06d00cc19b43a2c8b5ac53ac027ac722
  domains: []
  tools: []
  techniques: []
---

To support their objective of gaining long-term access to target systems for intelligence collection, Russian state actor [Secret Blizzard](https://www.microsoft.com/en-us/security/blog/tag/secret-blizzard/) extensively uses sophisticated custom.NET-based espionage frameworks that incorporate modular architectures, layered communications, and custom obfuscation to maintain persistence and increase the complexity of analysis and detection.

We have previously published a breakdown of Secret Blizzard’s.NET malware family [Kazuar](https://www.microsoft.com/en-us/security/blog/2026/05/14/kazuar-anatomy-of-a-nation-state-botnet/), a highly modular peer-to-peer (P2P) botnet ecosystem designed to enable persistent, covert access to target environments. In this blog, we provide an in-depth analysis of another set of the threat actor’s.NET malware tooling, including the backdoor ShadowWraith, the multi-component framework FrostyStash (also known as STOCKSTAY), and a custom obfuscator we dubbed FrostyMorph (also known as K1MORPHER).

ShadowWraith is used by Storm-2453, who Microsoft assesses with moderate confidence is a sub-cluster of Secret Blizzard that mainly focuses on networks in Asia and the Middle East. FrostyStash, meanwhile, is used by Secret Blizzard’s Kazuar sub-cluster, which primarily targets networks in Europe, Asia and South America. Both sub-clusters actively target networks in Ukraine, where a significant portion of Secret Blizzard’s current operations are concentrated.

By providing this analysis, Microsoft Threat Intelligence aims to help defenders and researchers understand the relationships between these tools, recognize their behavior, and investigate related activity. We also provide protection guidance to mitigate the impact of these threats, as well as detection and hunting guidance to help organizations identify and respond to attacks.

## ShadowWraith backdoor

ShadowWraith is a 64-bit Windows executable written in.NET designed for flexibility and stealth. This multi-stage backdoor is capable of dynamically compiling and executing.NET source code, making it a highly adaptable tool for espionage and command-and-control (C2) operations. The backdoor stands out from other.NET malware through its emphasis on building a robust, highly secure communication channel and its flexibility to either execute code on demand or persist modules in-memory for reusability. For the following technical deep dive, we are focusing on the sample with the SHA-256 c215f5a83d31fcf0e4c09866676c553a934c0885aed6914c41cbce9b56bc7f16.

### C2 capabilities

ShadowWraith uses dynamic in-memory compilation to execute operator-supplied.NET code in two ways: on-demand execution and persistent module loading. This allows the threat actor to execute arbitrary code without keeping the module loaded. For persistent module loading, ShadowWraith receives a module name and a source string beginning with *// Refs**:*. It parses the reference list, compiles the source into a separate class, and keeps the module in memory for later use.

The following table lists the capabilities available through persistent module loading:

|     |     |
| --- | --- |
| **Operation** | **Purpose / Description** |
| ***Execute*** | Compiles and executes operator-supplied C# code in memory |
| ***ModifyInterval*** | Changes the module’s execution or polling interval |
| ***GetId*** | Returns the implant or runtime identifier |
| ***Get/SetSettings*** | Reads or updates the implant’s persistent settings |
| ***CleanUp*** | Clears temporary state or resources used by the implant |
| ***RegisterModule*** | Registers the implant or module with the C2 workflow |
| ***Stop*** | Stops active execution without removing the implant |
| ***RemovePersistence*** | Removes the implant and associated artifacts from the host |
| ***ListC2Mods/AddC2Mod/RemoveC2Mod*** | Lists, loads, or removes operator-delivered in-memory modules |
| ***AddC2Layer/RemoveC2Layer*** | Adds or removes a C2 transport configuration |

These capabilities illustrate how ShadowWraith uses a modular architecture to support long-term access and operator-driven tasking. The following sections examine how the malware is configured and how its C2 protocol enables these capabilities.

### Configuration

Upon execution, ShadowWraith either reads an XML configuration file from a predefined path or uses an embedded encrypted configuration. As of this analysis, we have only observed ShadowWraith using the embedded configuration during initialization. Nevertheless, we assess that the file could be loaded by the threat actor at later stages of the attack or during initial access. The embedded configuration is decrypted through AES using the.NET AesCryptoServiceProvider with default settings. For the key and salt, hard-coded values are used.

The following code snippet displays an extracted configuration. Because all symbols of ShadowWraith are mangled with and stripped, XML tags in the configuration are also modified. The following listings show an annotated configuration, as well as descriptions for each tag. The RSA config is XML-escaped. To improve readability, the XML tags have been de-escaped.

```plain


  c0c284e5-aa35-4a39-a766-2f3ea43bad34
  60
  
    48
    
      
      
        1bkpS2hTAaKlHuAF6nyhCpDu/MyVEyBw4IYl9fgNg6VdKkGayC0dM8E9+8+ZN32MY2N9GNnz2ZZL+yKte+2sX8K0LVhx34cbVKVJroLm9OH5Sn7fCYvoqI2uQpdLVrwFWmojB/mdp2QrEx5UKl9o7WNoJPemmUmxiarBCL3/jg0pdxtNOpZIsrn/R22D1mUGEoGqmNfShIIgy7JTLe8usIfh/RuUkoxVG7tkHll5rI9RJtAbUduMM/dRe9pTac/NkihUcXpKTquw4eFsGcwQpvfMymhgUBxe+wW5p1TohH27FiO+NPSAmP8k09OGCGJRQp37Z++AZ5rltY92buYFQQ==
        AQAB
      
    
  
  
    
      60
      20785
      http[:]//ai104xrppc[.]smartrelease[.]jp/wcnnp/wp-content/plugins/advanced-custom-fields-pro/acd[.]php
      mJwsQqL27B80bFvKnviM07TerBTvZgqnW8xrVAqIAV2B2M4Fb6Svgv559mTjhb0mhAcjdM8=
    
  

```

|     |     |
| --- | --- |
| **XML tag** | **XML tag description** |
| ***guid*** | Unique GUID generated during runtime |
| ***gen_beacon_interval*** | Default beaconing sleep interval |
| ***crypto_layer*** | General cryptographic layer |
| ***key_config*** | General cryptographic layer, key config |
| ***cc*** | C2 entry; *cc_list* can have multiple entries |
| ***cc_interval*** | C2-specific sleep interval |
| ***crypto_type*** | C2-specific crypto type |
| ***cc_url*** | C2-specific URL |
| ***aes_key*** | C2-specific AES key to use |

Each configuration contains multiple C2 entries in a single config. These C2 entries are embedded in the *cc_list* tag. Furthermore, each C2 request is protected through two layers of protection: a general cryptographic layer and a C2-specific layer.

### The C2 protocol

![Diagram showing layers for payload assembly, general cryptographic, C2-specific tranposrt, and HTTP delivery and encoding](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig1-Overview-layers-1-1024x447.webp)

Figure 1: Overview of layers

Figure 1 shows the four layers that each C2 request passes through before transmission to the C2 server. Layers 1 and 4 are considered typical for C2 communication, while layers 2 and 3 provide configurable cryptographic and transport protection unique to ShadowWraith. In the XML configuration shown earlier, the *crypto_type* value configures the general cryptographic layer (Layer 2), while the *cc_type* value configures the C2-specific transport layer (Layer 3). Both layers are configurable and designed to support multiple implementations.

In the samples we analyzed, Layer 2 was configured with type 48, while Layer 3 used type 20785. Type 48 refers to RSA_AES encryption, which is used to protect the AES session key through asymmetric encryption. Type 20785 corresponds to a XOR-based obfuscation scheme in Layer 3.

To better understand how these layers interact, the following section walks through the creation of the initial network beacon.

#### Layer 1: Registration payload

For the initial registration, ShadowWraith creates a registration request with ID 0 and sends the XML configuration as the payload. The request registers the implant by transmitting the settings and newly generated public key, enabling the server to encrypt subsequent C2 traffic to the implant. The success flag indicates whether the registration operation successfully exported the settings.

The prepared plaintext structure follows the format \[INTERNAL_CODE\];\[FLAG\];\[CONFIG_DATA\].

#### Layer 2: General cryptographic layer

![Diagram showing applied cryptography](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig2-Applied-cryptography-in-layer-2-1-1024x792.webp)

Figure 2: Overview of applied cryptography in layer 2

The prepared payload is then passed into the general cryptographic layer. In the observed RSA_AES configuration, ShadowWraith generates a fresh 32-byte AES key for each outbound message and uses it to encrypt the registration payload. The AES key is wrapped with the RSA public key from the configuration. ShadowWraith then calculates a SHA1 hash over the encrypted payload and signs it with a locally generated private key, binding the ciphertext to a signature that protects integrity and authenticity. The matching implant public key is included in the exported registration settings, allowing the receiver to verify the signature.

Before moving to the transport layer, the wrapped AES key and signature are byte-reversed and concatenated with the encrypted payload in a fixed order: \[RSA-encrypted AES key\]\[RSA signature\]\[AES ciphertext\].

#### Layer 3: C2-specific transport layer

Next, ShadowWraith applies the C2-specific layer, defined through the *cc_list* entry. This configuration defines the destination URL, retry interval, transport-layer implementation (*cc_type*), and transport key.

For the initial request, ShadowWraith uses a hard-coded build identifier as a prefix. Later requests use the backdoor’s persistent settings identifier instead, producing the following structure: \[identifier\];\[runtime_encrypted_blob\].

For type 20785, the transport-layer payload is constructed as follows:

1.  A random 51-byte array is generated, referred to as *random_51*.
2.  *random_51* is XORed with the configured *c2_key*.
3.  The payload is XORed with the original *random_51* array.
4.  Both results from second and third step are concatenated to form the transport-layer payload.

The resulting layout is: \[XOR(random_51, transport key)\]\[XOR(payload, random_51)\].

The first 51 bytes therefore contain the obfuscated random key material. The remaining bytes consist of the payload obfuscated with the original random array. The corresponding receiver of this request can reverse this process to recover the payload.

#### Layer 4: HTTP delivery and encoding

The resulting transport-protected data is then encoded and sent through an HTTPS POST request. Depending on the configured transport format, the POST body can appear as one of the following:

-   3=<encoded_blob>
-   \[action_key\]=2&\[data_key\]=\[encoded_data\]
-   p=3&q=\[encoded_blob\]

![Screenshot of an example of using type1 as transport format](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig3-Type-1-transport-format-1-1024x154.webp)

Figure 3: Example of using type 1 as transport format

## FrostyStash

FrostyStash is a.NET-based multi-component framework consisting of a network, system, and bridge component. Each component encapsulates a distinct part of the backdoor’s functionality and communicates with the other components through the bridge over inter-process communication. A multi-component architecture can provide several benefits. For example, it can complicate analysis, as reverse engineers might need access to multiple interacting components to fully understand the malware’s functionality. In FrostyStash’s case, certain components such as the network component appear less suspicious because they contain only a limited subset of the backdoor’s functionality.

Google Threat Intelligence Group first publicly exposed this malware in [June 2026](https://cloud.google.com/blog/topics/threat-intelligence/stockstay-turla-intelligence-gathering). In this section, we build on this prior reporting to provide the implementation details that show how FrostyStash’s components work together and how the malware has evolved. We also cover concrete behaviors for detection, investigation, and identification of related variants. Our analysis focuses on the samples with the SHA-256 hashes 2af7b513c05e76d7da5f75bb0a223c894a706c99ef2c2ddfe4eae542f95a08e0 (bridge component), dfd5cb91d06b9649d4cab500343af80ad1144a9e46641cc406f43dd169003c22 (network component), and e1d16fb635060d23e889b0617d77f0cf06d00cc19b43a2c8b5ac53ac027ac722 (system component).

### FrostyStash’s architecture: The bridge in the middle

FrostyStash separates its core functions across three cooperating processes: the bridge, network, and system components. The bridge is the central coordinator. It loads the configuration, maintains shared state in an SQLite database, and directs the other two components through local messages. The network component manages the WebSocket connection to the C2 server and moves tasking and results between the server and the bridge. The system component executes tasks on the infected host and returns the output to the bridge. Figure 4 summarizes these relationships and shows how the bridge sits between C2 communication and task execution.

![Diagram of FrostyStash architecture](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig4-FrostyStash-architecture-1-1024x848.webp)

Figure 4: FrostyStash architecture

Upon execution, the bridge component loads its configuration from disk. Like the network and system components, it runs as a hidden WinForms application. Depending on the FrostyStash version, the bridge reads an encrypted configuration file and attempts to decrypt it with a PBKDF2-derived key. The key can be derived from either of two candidate passwords:

1.  A hard-coded string
2.  The machine name of the infected device

The bridge component also checks for the existence of an on-disk SQLite database with three tables. Each table serves a separate purpose:

-   The Market table tracks component status and stores key material.
-   The News table acts as an outbound queue. Locally generated data is prepared for C2 delivery and held there until the network component sends it. The table is cleared regularly.
-   The Trade table holds tasks received from the C2 server until the system component retrieves and executes them. This table is also cleared regularly.

The database therefore serves as the handoff point between the three processes:

-   the network component places received tasks into Trade
-   the system component processes those tasks
-   the resulting data is staged in News for transmission

The bridge monitors this shared state and signals the appropriate component when work is available.

FrostyStash is heavily driven by timers and event handlers that coordinate initialization, component health checks, C2 communication, and recurring task processing. The following table summarizes the identified handlers and their roles.

|     |     |     |
| --- | --- | --- |
| **Event handler** | **Purpose** | **Behavior** |
| ***TMR_AppInit_Tick*** | Application initialization | Loads database state and saved queue data, parses nested configuration objects, initializes timing values and GUIDs, and starts the worker thread and recurring timers |
| ***TMR_Engine_Tick*** | General scheduler | Determines when to ping the system component or re-engage the network component |
| ***TMR_PingSystem_Tick*** | System-component health check | Sends a *Ping* message to the system component every ten seconds while active |
| ***TMR_PingNet_Tick*** | Network-component health check | Sends a *Ping* message to the network component every ten seconds while active |
| ***TMR_CheckEvent_Tick*** | Keepalive transition | When the bridge considers the network path available and the keepalive condition is met, starts *TMR_KeepAlive* and stops the general engine timer |
| ***TMR_KeepAlive_Tick*** | C2 receive loop | Repeatedly instructs the network component to perform a receive cycle; when the keepalive counter expires, the bridge exits keepalive mode and returns to the general scheduler |

Together, these handlers define FrostyStash’s operating rhythm: probe the components, establish C2 connectivity, receive tasks, activate the system component, collect results, and queue the output for delivery.

### Inter-process communication (IPC) and C2 protocol

The three components communicate locally through Windows messages. Each component creates a window with a specific title. FrostyStash uses *EnumWindows* to find peer windows by title, then sends messages through the *SendMessage* Windows API.

The receiving component interprets the data as a [COPYDATASTRUCT](https://learn.microsoft.com/windows/win32/api/winuser/ns-winuser-copydatastruct), decodes it, and places it in a queue. The IPC protocol itself is responsible for relaying messages, as well as coordinating the state machine across all three processes. IPC messages use the following JSON structure.

```json
{
  "Guid": "",
  "MessageData": ""
}
```

The *MessageData* JSON string depends on the kind of data sent from the bridge to the C2. It also contains a *TypeData* value that indicates the purpose of the IPC request. The following table and Figure 5 show the available IPC requests and the general communication flow across C2 channel to system component and vice versa.

|     |     |
| --- | --- |
| **IPC value** | **Purpose** |
| ***Ping*** | Checks whether the peer is responsive |
| ***Online*** | Confirms the component is online and ready |
| ***Task*** | Sends a command and its settings to the system component |
| ***Request*** | Tells the network component to send or fetch data |
| ***Connect*** | Opens a WebSocket to the configured C2 URL |
| ***StatusConnection*** | Reports the current WebSocket connection state |
| ***Result*** | Returns C2 task data or command output |
| ***EndOfMessage*** | Marks the end of a message batch |

![IPC communication between components](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig5-IPC-communication-1-1024x781.webp)

Figure 5: IPC communication between components

#### System component

As noted earlier, the system component is entirely responsible for on-system events and actions. The following commands can be sent from the bridge to the system component to interact with it:

-   *Ping*
-   *Task*
-   *EndOfMessage*

The following capabilities were observed:

-   **Host reconnaissance:** Collects and serializes information about the compromised system
-   **File discovery:** Recursively enumerates directories and identifies files that match specified patterns
-   **Data collection and staging:** Packages collected files into ZIP archives in memory and Base64-encodes them for transfer
-   **File manipulation:** Writes or appends supplied data to files and deletes selected files
-   **Screen capture:** Captures screenshots and Base64-encodes the resulting PNG data
-   **Command execution:** Launches processes and asynchronously captures their output

#### Network component

The network component provides FrostyStash’s WebSocket transport and acts as the relay between the bridge and the C2 server. Overall, three commands are used by the bridge to interact with the component:

-   *Ping*
-   *Connect*
-   *Request*

The important distinction between the already described message types is how the network component handles them. A *Connect* message supplies the configured server URL. The component creates a WebSocket instance, applies the discovered proxy settings when present, registers its event handlers, and opens the connection.

The WebSocket event handlers keep the bridge synchronized with the transport state. *OnOpen* reports that the connection is available, while *OnClose* and *OnError* report that it is no longer usable. *OnMessage* handles server responses and buffers data-bearing messages until the server indicates that the current batch is complete.

Two messages control this batching behavior: *END_OF_MESSAGES* and *NO_MESSAGES*. When *END_OF_MESSAGES* arrives, the network component forwards each buffered item to the bridge as a *Result* and follows with *EndOfMessage*.

## Obfuscation through FrostyMorph

Similar to Google’s findings, we observed that FrostyStash and Kazuar are protected by an obfuscation library component we refer to as FrostyMorph (also known as K1MORPHER).

![Screenshot of sample code obfuscated through FrostyMorph](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig6-Code-obfuscated-FrostyMorph-1-1024x466.webp)

Figure 6: Example of code obfuscated through FrostyMorph

FrostyMorph obfuscates commonly used data types and resolves them during runtime. Figure 7 provides an overview of the corresponding namespace, implementing decryption wrapper functions for corresponding file types.

![Non-mangled symbol names](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig7-Non-mangled-symbol-names-1-1024x700.webp)

Figure 7: Non-mangled symbol names

FrostyMorph uses Squirrel3 as a random number generator during runtime deobfuscation. Unlike commonly observed data type obfuscation techniques, it derives its decryption key from the GUID metadata stream embedded within the.NET assembly.

The GUID stream is a standard.NET metadata stream that contains one or more 128-bit values associated with an assembly module. These values are commonly used to identify a module or build and are not usually referenced by application logic. FrostyMorph accesses this metadata at runtime and repurposes it as cryptographic material, keeping the key outside the normal executable code path.

Whenever FrostyMorph needs to decrypt an obfuscated value, it calls its *Decrypt* function. The function uses a StackFrame object to identify the calling assembly’s entry point. From there, *MethodBase* provides access to the corresponding module and its *ModuleVersionId*. FrostyMorph converts this GUID to a byte array and feeds it into the Squirrel3 algorithm as part of the decryption process. Figure 8 displays the logic flow of how a string is decrypted in a bridge component with SHA-256 45bb8d1ab2c13bf4354294e13d3c9be15de625d807301905b98462f43f93e893.

![Diagram of logic flow of decrypting a string ](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/Fig8-Decryption-logic-flow-1-1024x859.webp)

Figure 8: Logic flow of decrypting a string

To assist security researchers, Microsoft Threat Intelligence has released a [FrostyMorph deobfuscator](https://github.com/microsoft/MIRAGE/tree/main/projects/FrostyMorph/FrostyMorphDeobfuscator).

## Who is Secret Blizzard?

The United States Cybersecurity and Infrastructure Security Agency (CISA) has [attributed](https://www.cisa.gov/news-events/cybersecurity-advisories/aa23-129a) Secret Blizzard to Center 16 of Russia’s FSB, which is [one of Russia’s Signals Intelligence and Computer Network Operations (CNO) services](https://www.gov.uk/government/publications/russias-fsb-malign-cyber-activity-factsheet/russias-fsb-malign-activity-factsheet) responsible for intercepting and decrypting electronic data as well as the technical penetration of foreign intelligence targets. Secret Blizzard overlaps with activity tracked by other security vendors as Turla, VENOMOUS BEAR, Uroburos, Snake, Blue Python, WRAITH, and ATG26.

[Secret Blizzard](https://www.microsoft.com/en-us/security/blog/tag/secret-blizzard/) is known for targeting a wide array of verticals, but most prominently ministries of foreign affairs, embassies, government offices, defense departments, and defense-related companies worldwide. Secret Blizzard focuses on gaining long-term access to systems for intelligence collection using extensive resources such as multiple backdoors, including some with peer-to-peer functionality and C2 communication channels. During intrusions, the threat actor collects and exfiltrates documents, PDFs, and email content. In general, Secret Blizzard seeks out information of political importance with a particular interest in advanced research that might impact international political issues.

## Mitigation and protection guidance

To harden networks against the Secret Blizzard activity listed above, defenders can implement the following:

-   [Enable network protection](https://learn.microsoft.com/defender-endpoint/enable-network-protection) in Microsoft Defender for Endpoint.
-   Ensure that [tamper protection](https://learn.microsoft.com/defender-endpoint/prevent-changes-to-security-settings-with-tamper-protection#how-do-i-configure-or-manage-tamper-protection) is enabled in Microsoft Defender for Endpoint.
-   Run [endpoint detection and response (EDR) in block mode](https://learn.microsoft.com/defender-endpoint/edr-in-block-mode) so that Microsoft Defender for Endpoint can block malicious artifacts, even when your non-Microsoft antivirus does not detect the threat or when Microsoft Defender Antivirus is running in passive mode.
-   Configure [investigation and remediation](https://learn.microsoft.com/microsoft-365/security/defender-endpoint/automated-investigations) in full automated mode to let Microsoft Defender for Endpoint take immediate action on alerts to resolve breaches, significantly reducing alert volume.
-   Turn on [cloud-delivered protection](https://learn.microsoft.com/defender-endpoint/cloud-protection-microsoft-defender-antivirus) in Microsoft Defender Antivirus or the equivalent for your antivirus product to cover rapidly evolving threat actor tools and techniques.
-   Turn on Microsoft Defender Antivirus [real-time protection](https://learn.microsoft.com/defender-endpoint/configure-real-time-protection-microsoft-defender-antivirus).
-   Turn on [Safe Links](https://learn.microsoft.com/defender-office-365/safe-links-about?ocid=magicti_ta_learndoc&view=o365-worldwide) and [Safe Attachments](https://learn.microsoft.com/defender-office-365/safe-attachments-about?ocid=magicti_ta_learndoc&view=o365-worldwide) in Microsoft Defender for Office 365.
-   Utilize [Windows Firewall](https://learn.microsoft.com/windows/security/operating-system-security/network-security/windows-firewall/) or an enterprise firewall solution to help prevent or restrict outbound RDP connection attempts to external or public networks.
-   Microsoft Defender XDR customers can implement [attack surface reduction rules](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-deployment-implement) to harden an environment against techniques used by threat actors.
    
    -   [Block execution of potentially obfuscated scripts.](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference#block-execution-of-potentially-obfuscated-scripts)
    
    -   [Block executable content from email client and webmail](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference#block-executable-content-from-email-client-and-webmail)
    
    -   [Block process creations originating from PSExec and WMI commands](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference#block-process-creations-originating-from-psexec-and-wmi-commands)
    
    -   [Block executable files from running unless they meet a prevalence, age, or trusted list criterion](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference?view=o365-worldwide#block-executable-files-from-running-unless-they-meet-a-prevalence-age-or-trusted-list-criterion)

## Microsoft Defender detections

[Microsoft Defender](https://www.microsoft.com/security/business/microsoft-defender) customers can refer to the list of applicable detections below. Microsoft Defender coordinates detection, prevention, investigation, and response across endpoints, identities, email, apps to provide integrated protection against attacks like the threat discussed in this blog.

|     |     |     |
| --- | --- | --- |
| **Tactic** | **Observed activity** | **Microsoft Defender coverage** |
| Execution | Execution of malware components | **Microsoft Defender Antivirus**  <br>– HackTool:MSIL/FrostyStash.Bdha  <br>– HackTool:MSIL/FrostyStash.C!dha  <br>– Backdoor:Win64/ShadowWraith.A!dha  <br>– Backdoor:MSIL/ShadowWraith.B!dha  <br>– HackTool:MSIL/FrostyStash.AA!dha  <br>– HackTool:MSIL/FrostyStash.F!dha  <br>– HackTool:MSIL/FrostyStash.BA!dha  <br>– HackTool:MSIL/FrostyMorph.A!dha  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Secret Blizzard actor activity detected |

### Microsoft Security Copilot

[Microsoft Security Copilot](https://www.microsoft.com/en-us/security/business/ai-machine-learning/microsoft-security-copilot) is [embedded in Microsoft Defender](https://learn.microsoft.com/defender-xdr/security-copilot-in-microsoft-365-defender) and provides security teams with AI-powered capabilities to summarize incidents, analyze files and scripts, summarize identities, use guided responses, and generate device summaries, hunting queries, and incident reports.

Customers can also [deploy AI agents](https://learn.microsoft.com/defender-xdr/security-copilot-agents-defender), including the following [Microsoft Security Copilot agents](https://learn.microsoft.com/copilot/security/agents-overview), to perform security tasks efficiently:

-   [Threat Intelligence Briefing agent](https://learn.microsoft.com/defender-xdr/threat-intel-briefing-agent-defender)
-   [Phishing Triage agent](https://learn.microsoft.com/defender-xdr/phishing-triage-agent)
-   [Threat Hunting agent](https://learn.microsoft.com/defender-xdr/advanced-hunting-security-copilot-threat-hunting-agent)
-   [Dynamic Threat Detection agent](https://learn.microsoft.com/defender-xdr/dynamic-threat-detection-agent)

Security Copilot is also available as a [standalone experience](https://learn.microsoft.com/en-us/copilot/security/experiences-security-copilot) where customers can perform specific security-related tasks, such as incident investigation, user analysis, and vulnerability impact assessment. In addition, Security Copilot offers [developer scenarios](https://learn.microsoft.com/copilot/security/developer/custom-agent-overview) that allow customers to build, test, publish, and integrate AI agents and plugins to meet unique security needs.

### Threat intelligence reports

Microsoft Defender XDR customers can use the following [threat analytics](https://learn.microsoft.com/defender-xdr/threat-analytics) reports in the Defender portal (requires license for at least one Defender XDR product) to get the most up-to-date information about the threat actor, malicious activity, and techniques discussed in this blog. These reports provide the intelligence, protection information, and recommended actions to prevent, mitigate, or respond to associated threats found in customer environments.

-   [Actor profile: Secret Blizzard](https://security.microsoft.com/threatanalytics3/8701c85e-9760-4971-82a9-1175e052ead0/overview?)

Microsoft Security Copilot customers can also use the [Microsoft Security Copilot integration](https://learn.microsoft.com/defender/threat-intelligence/security-copilot-and-defender-threat-intelligence?bc=%2Fsecurity-copilot%2Fbreadcrumb%2Ftoc.json&toc=%2Fsecurity-copilot%2Ftoc.json#turn-on-the-security-copilot-integration-in-defender-ti) in Microsoft Defender Threat Intelligence, either in the Security Copilot standalone portal or in the [embedded experience](https://learn.microsoft.com/defender/threat-intelligence/using-copilot-threat-intelligence-defender-xdr) in the Microsoft Defender portal to get more information about this threat actor.

## Indicators of compromise

|     |     |     |
| --- | --- | --- |
| **Indicator** | **Type** | **Description** |
| c215f5a83d31fcf0e4c09866676c553a934c0885aed6914c41cbce9b56bc7f16 | SHA-256 | ShadowWraith |
| 5e83b384a2f3d824611152e9dc7e7537b8f97908a9e86920ad83ecffa8687b71 | SHA-256 | ShadowWraith |
| 2af7b513c05e76d7da5f75bb0a223c894a706c99ef2c2ddfe4eae542f95a08e0 | SHA-256 | FrostyStash bridge component |
| dfd5cb91d06b9649d4cab500343af80ad1144a9e46641cc406f43dd169003c22 | SHA-256 | FrostyStash network component |
| e1d16fb635060d23e889b0617d77f0cf06d00cc19b43a2c8b5ac53ac027ac722 | SHA-256 | FrostyStash system component |

### References

-   [The Latest Addition to Turla’s Intelligence Gathering Apparatus | Google Cloud Blog](https://cloud.google.com/blog/topics/threat-intelligence/stockstay-turla-intelligence-gathering)

### Learn more

For the latest security research from the Microsoft Threat Intelligence community, check out the [Microsoft Threat Intelligence Blog](https://aka.ms/threatintelblog).

To get notified about new publications and to join discussions on social media, follow us on [LinkedIn](https://www.linkedin.com/showcase/microsoft-threat-intelligence), [X (formerly Twitter)](https://x.com/MsftSecIntel), and [Bluesky](https://bsky.app/profile/threatintel.microsoft.com).

To hear stories and insights from the Microsoft Threat Intelligence community about the ever-evolving threat landscape, listen to the [Microsoft Threat Intelligence podcast](https://thecyberwire.com/podcasts/microsoft-threat-intelligence).

The post [ShadowWraith & FrostyMorph: Reverse engineering Secret Blizzard’s.NET arsenal](https://www.microsoft.com/en-us/security/blog/2026/12/11/shadowwraith-frostymorph-reverse-engineering-secret-blizzards-net-arsenal/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
