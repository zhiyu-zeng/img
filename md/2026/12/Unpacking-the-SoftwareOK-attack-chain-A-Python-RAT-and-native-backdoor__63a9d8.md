---
title: "Unpacking the SoftwareOK attack chain: A Python RAT and native backdoor"
source: https://www.microsoft.com/en-us/security/blog/2026/12/02/unpacking-the-softwareok-attack-chain-a-python-rat-and-native-backdoor/
source_host: www.microsoft.com
clip_date: 2026-12-06T08:00:00+08:00
trace_id: 30f2f39f-4647-4576-86c5-6546a2ff0847
content_hash: 870fc60611a6ffb766f044fecbdfb01567e3084aecae137507d706ac9bafd081
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42e75244-d011-8154-8670-dfae19aa2c43
ioc:
  cves: []
  cwes: []
  hashes:
    - 1b7b7947527a05f0fae268b16894440549c2dd512d421a06960e27b5fb1d5fa0
    - 1e94b4d50d9d10e20b509d4606c7ca0b35d35c6d7f0bf24242c4050c238e054d
    - 2035d4fd9474e8f765ea23b16b748018c0001cdd82e68991b768d7d4b654ce55
    - 288ec3ce9379e2f29f246d2fb1286bdf95c4dade99d6b037ead18db35b2a859c
    - 2d382bd5998d06dc6a7ab111c077e4468c6d7694af94933f869976115f8e139c
    - 393d2f9f05affa88aaa19f29f041d28fe5c3e1fc2fd84c76d1e2f1aa6da74a83
    - 434b67dd403c74752b336fbb4fc94ee3a6fb615168e3fd31baea71d1a356ecd8
    - 4b2097d8cbec7d29068111628a7689941c047fcf5478ab0796b9638979c2a535
    - 551e5744b24019f016f9ee8dd3a2c00429da587b20321abaef55c18c0a655a5d
    - 5b43284e48edee4acbab49bc5a68eb21d3a369a058d859689b6a5dd2042a5e2a
    - 7524fcf3ffc44fc2e9a53af761c2a308edac31d02df3dfb1a4b57504243aec48
    - 7afa1e77c115eaa7798237039fde67c8a69686e7d9a4034a8df54aff2d1a126d
    - 7b4d5c4ab6db6ccdd0a0ad40d4177c85e7c1daa7c58b691303ff9608e8397b6c
    - 8ac6901a941788ab9675a9ec9bebdbc00074cb76f19a7d84c2e1b0ddbcee4f48
    - 8c172c421129bda890b504e89d1bb72af477be9896b22a576920c050442b4a04
    - b45ba4a1d9a25116b94e95ef48d63fffda7d77bd358d17d74c7575ce39986b84
    - b64997b57f3b9459fef2ba8d5ab5826a72b1532937c8f9104d63c9f5d5266924
    - bdbbe28cde3dee061536e524bc2a14316015db0c958cad83023790d32a4f8d99
    - be30ca3f9298487611dd1d689d963665d8a74e494ad22006b6257518acf8ca44
    - c12651f2988bb5e05afd1f4b1e6bce618111a4703f1aadc006bfacc6ac7e1d90
    - c41bd9eefd7a63fa329b24144a3483abac012ebc11bd5606b6c8295251d46422
    - ca512d73d5b91f415342e8dfd98aaacb8125cbd448ef95e784af64ab45705ff6
    - cf9e2433540d0b8ae8c9f4c9d5f11770343d413c1cfb201c5edae7155f88585a
    - d1a2cf8882c254156848f4a12b6c6837a3cf0e460f876c6f8b00d32a1560640a
    - ee782d990bdeb1d8dd12ad36f1202f8810c63be92a56ad382ba8f117a5c05be3
    - efff67d3ac9fc5f70710c3d915f58c1e9a35ad86a3bc9f716ba72533f13ee1a1
    - f96cab94d9f0e0000dfef8b9fce16bcefd23679443cc8ba8f7811a55ea5799ec
    - ff4ec1cca4746e33d1205ed434e1e2ac9cee71fec477b032f56d3bde577626d2
  domains: []
  tools: []
  techniques: []
---

As of November 9, 2026, Microsoft Threat Intelligence investigated a software supply chain compromise affecting Q-Dir and DesktopOK, applications developed by SoftwareOK. Microsoft identified that threat actors tampered with installers and updaters for these two third-party utilities on the vendor’s official SoftwareOK download and update channel, so users who followed normal, trusted update practices were exposed.

The altered files launch the legitimate application as cover while silently installing DeviceSync, a Python-based remote access trojan (RAT). Microsoft Defender investigations identified persistence and recurring command-and-control (C2) communication, with attackers using the Python RAT for system discovery and searches for AI and machine-learning software. On some devices, attackers also deployed a separate native backdoor that maintained its own C2 connections and supported plugin execution, extending the intrusion beyond the Python agent.

Organizations should remove affected packages from deployment paths, isolate devices on which the backdoor ran, remove the persistence mechanisms, and investigate the later native payload separately. Closing or replacing the utility does not remove the threat, due to persistence techniques allowing the backdoor to relaunch during Windows sign-in. Effective recovery requires removing the RAT and its startup entry, checking for the second backdoor, and replacing tampered packages in any software distribution system that could reinstall them.

## Activity Overview

### How the utilities reach Windows devices

SoftwareOK distributes Windows utilities, including Q-Dir, a file manager, and DesktopOK, which saves and restores desktop icon layouts. Users can run the utilities from downloaded installers or portable packages. Organizations also distribute them through package managers and software-deployment systems; existing Q-Dir installations have their own update path.

The attack added another execution path to the utility package. The outer installer launched a separate runtime and backdoor while the expected application remained available to the user. The application and installer are distinct files: a publisher signature on an embedded utility does not authenticate the surrounding installer or the components it downloads.

### Initial access through tampered software packages

Microsoft observed execution after a package-manager updates to Q-Dir 12.83.0. An older Q-Dir installation also launched an updater that retrieved the tampered build. Portable copies ran from synchronized folders, repositories, and file shares, extending distribution beyond the original download location.

The same tampered Q-Dir binary appeared under several filenames, including Q-Dir_Installer_x64.exe, Q-Dir.exe, and Q-Dir_Autoupdate.exe. Match copies across deployment locations by file hash, and check the signature of the file that actually runs instead of trusting its name or displayed publisher.

In the managed-deployment path, the package ran silently without an additional user prompt. These observations establish installer execution as the endpoint entry point; they do not establish separate compromises of the package manager, deployment service, or storage provider. The observed distribution is consistent with a compromised software-supply path; the specific upstream modification mechanism remains unconfirmed.

### Attribution

Microsoft has not attributed this activity to a named threat actor. This assessment is based on the malware, infrastructure, and operator behavior observed in this campaign.

## Attack chain overview

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-1-1024x576.webp)

Figure 1. The installer opens the genuine utility and deploys a Python RAT. Startup entries restart the agent at sign-in. On some devices, operators deploy a separate backdoor that connects to its own command server and runs native plugins.

## Technical analysis

### Stage 1: The installer sets up a separate backdoor

The installer copied itself to the public user profile and could launch the genuine utility. A dedicated setup component retrieved 7zr.exe, a legitimate reduced command-line extractor from the 7-Zip project, and a.7z archive containing a 64-bit Python 3.9 runtime and the backdoor scripts. The download logic used an IP-based location and a domain-based fallback.

Setup extracted the package under C:\\ProgramData\\Microsoft\\DeviceSync\\b2. The b2 package started py_client_b2_dll.py with python.exe; the later dsv2 package used pythonw.exe to start py_client_dsv2.py without a console window. Both packages carried the same primary agent code. Including the interpreter made installation independent of the device’s existing Python environment.

The recovered installer logic also handled incomplete downloads and upgrades. It supported resumable archive transfers, stopped older Python instances associated with the installation directory, and checked a client startup log after launch. These routines supported replacing an existing agent as well as installing a new one.

Persistence was established outside the utility. Campaign activity included a current-user Run value, DeviceSyncUpdate_b2, and the scheduled task \\UPnp\\MicrosoftEdge_dcntel. They relaunched the packaged interpreter at sign-in, so closing or removing Q-Dir or DesktopOK did not remove the Python RAT.

### Stage 2: The Python RAT gives operators a shell

The Python RAT launched from the extracted DeviceSync package identifies itself as VmBaseTool 5.17.6. Microsoft observed operators use the agent for system discovery and to launch a separate native backdoor. Analysis of the recovered client also identified support for file operations, screenshots, Python extensions, and network relays. The presence of those functions in the code does not establish that operators used them.

#### Registering the device and receiving commands

The client first sends its version, authentication data, and a device record containing operating-system information, account and computer names, the local IP address, and the running interpreter. A stored installation identifier lets the server recognize the client after a restart. The server returns a token, which the client uses to authenticate a second connection for commands and replies.

The client connected to a WebSocket endpoint on Transmission Control Protocol (TCP) port 9876 using ws://. The recovered code applied Advanced Encryption Standard in Galois/Counter Mode (AES-GCM) to application messages, but the transport itself was not protected by Transport Layer Security (TLS). Microsoft also observed TCP connections to 8\[.\]210\[.\]69\[.\]51:9092, including events with the /ws path. The receive loop decrypts incoming messages and routes command requests separately from interactive-terminal and tunnel traffic. Microsoft also observed TCP connections on port 9092.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-2-1024x576.webp)

Figure 2. Through its authenticated command session, the Python client decrypts incoming requests, selects a handler, and returns results. Relay requests also open a connection from the affected device to an operator-selected destination.

Each command contains an operation name, arguments, and a request identifier. The dispatcher maps names such as terminal.exec, plugin.exec, and screen.shot to their handlers. Replies carry the same identifier, allowing the server to associate results with the request.

#### Executing shell commands and additional Python

The terminal.exec handler passes a server-supplied command to cmd.exe, captures standard output and error output, and returns the result through the command channel. Windows startup flags suppress the child process’s console window. A separate task interface supports longer-running commands: it assigns a task ID, buffers output, records the exit code, and lets the operator retrieve status and output later.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-3-1024x475.webp)

Figure 3. Selected Python excerpts show the request fields, handler dispatch, and shell execution. The shell handler captures command output and uses the client’s hidden-window startup settings.

The plugin.exec handler accepts Python source and parameters from the server. In the recovered script-based package, it starts a child Python interpreter, supplies the requested source through standard input, and captures the child’s output. A related asynchronous handler tracks longer-running Python tasks. This lets operators run additional code without replacing the installed client.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-4-1024x429.webp)

Figure 4. The Python extension handler accepts source and parameters, builds the child-interpreter request, and captures its output. The runner shown is the script-based execution path. These excerpts are separate from the native plugin mechanism used in stage 3.

#### Accessing files, the desktop, and network services

File handlers browse directories, read selected files, write supplied content, and delete files or folders. Chunked transfers accept a path, offset, and length, allowing the operator to retrieve or update a file in portions. Another handler downloads content from a URL supplied with the command and writes it to a selected local path.

For screenshots, the client copies desktop pixels through Windows graphics APIs, encodes the image as JPEG, and returns it in a command reply. File contents and images are base64-encoded for transport inside the encrypted messages; base64 itself is not encryption.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-5-1024x429.webp)

Figure 5. The file handler reads a requested byte range, while the screenshot handler returns a JPEG in its response. Both package the collected bytes as base64 within the client’s command-response channel.

The relay handler connects to a host and TCP or User Datagram Protocol (UDP) port specified by the operator. It forwards data between that connection and the command channel, using a session identifier to distinguish relay traffic. The destination connection originates from the affected device; the recovered capability does not, by itself, establish lateral movement.

The client also supports file and directory transfers through the MinIO object-storage library. Requests supply the storage endpoint, bucket, credentials, and local path. A separate security-product discovery handler matches running process names against an embedded list; it inventories products rather than disabling them. Microsoft observed both DeviceSync agent variants listening on 127.0.0.1:3660. This was a local health-check listener, not an external command server. When investigating a listener event, verify that the initiating Python process ran from the staged DeviceSync directory.

#### Observed reconnaissance and the handoff to another backdoor

After DeviceSync agent registration, Microsoft observed commands that queried the Windows version, user and group context, desktop location, and network configuration. Endpoint telemetry showed the bundled DeviceSync Python runtime launch cmd.exe with commands including ver, whoami /groups, and ipconfig /all. A process-list check searched for ToDesk after the Python shell was already available; this was discovery of a remote-desktop application, not evidence that ToDesk provided initial access.

A subsequent PowerShell task searched Python’s site-packages directories for AI and machine-learning tools. Search terms included ollama and vllm for model runtimes, langchain and llama_index for application frameworks, and mlflow for machine-learning workflows. The command inventoried installed software; it does not establish collection of models or training data.

### Stage 3: A separate backdoor runs native plugins

After the Python RAT was active, Microsoft observed PowerShell launch C:\\Temp\\winhost.exe. The executable connected to 8\[.\]210\[.\]203\[.\]136:443 from multiple devices over several days.

A separate native payload, C:\\Users\\Public\\backgroundTask.exe, connected to the campaign C2 at 47\[.\]239\[.\]64\[.\]37 on TCP ports 7006 and 7007 and to 8\[.\]210\[.\]20\[.\]147:443. Both native payloads made network connections independently of the DeviceSync Python agent. Microsoft observed activity from the native payloads over multiple days.

PowerShell tasking checked the new process ID and whether a native payload was still running. Microsoft also observed C:\\Users\\Public\\backgroundTaskHost.exe being created on disk.

The recovered winhost.exe and backgroundTask.exe samples resolve Windows APIs at runtime, copy an embedded buffer into allocated memory, and mark that memory executable. Each launcher then runs the embedded payload in a thread within its own process.

#### Separating command and control from plugin execution

The main backdoor process holds the command-server connection. To run a native plugin, it starts a short-lived child whose name begins with KKKD.PluginHost. The parent and child exchange modules, commands, and results over a named pipe, a local communication channel between processes. The child loads the supplied module into its own memory and returns the result to the parent.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6975b73795df4d94.webp)

Figure 6. The native backdoor maintains the external command connection and delegates plugin execution to a child process. Modules, commands, and results pass through a local named pipe, rather than the Python extension interface.

The worker implements a loader for Windows executable images. It maps the image into memory, resolves imports, initializes the module, and locates plugin interface functions such as Plugin_Execute. When a command arrives, the worker invokes that function with the input buffer and copies the returned output into its response.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-7-1024x232.webp)

Figure 7. Reconstructed native pseudocode shows a worker locating a loaded plugin’s execution entry, passing command input, and copying the returned output.

#### plugin-1001: public-IP discovery

Microsoft observed plugin-1001 launch cmd.exe, which in turn ran curl.exe and nslookup.exe to determine the device’s public IPv4 address. The shell used the marker \__KKKD_PUBIP\_\_.

#### plugin-1009: worker and named-pipe activity

Both winhost.exe and backgroundTask.exe repeatedly launched workers with the group argument master#plugin-1009. Each observed launch specified a dynamically named pipe, and pipe-open events for some instances confirmed that the worker opened the pipe as a client.

## Mitigation and protection guidance

Prioritize stopping redistribution, containing active access, and removing both payload stages. Apply the following actions to affected packages and devices.

#### Prevent redistribution and unapproved execution

-   Withdraw affected installers and portable packages from deployment shares, internal mirrors, package-manager caches, synchronized folders, and update workflows. Validate replacement packages against a separately trusted release before resuming distribution. Check the outer file that will run, not only the utility extracted from it.
-   Use [App Control for Business](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/script-enforcement) to restrict unapproved installers and interpreters, including portable runtimes in writable locations. Test the policy against legitimate deployment and development workflows. Allowing a Python interpreter does not, by itself, restrict the scripts it runs; App Control does not directly enforce script policy inside unenlightened third-party Python hosts.
-   Keep Microsoft Defender Antivirus security intelligence current and enable [cloud-delivered protection](https://learn.microsoft.com/defender-endpoint/cloud-protection-configure) and tamper protection. Where a non-Microsoft antivirus product is primary, evaluate endpoint detection and response (EDR) in block mode for eligible devices with Defender Antivirus available and cloud protection enabled.

#### Detect and contain established access

-   Use the hunting queries below to identify the packaged interpreter, its startup entries, connections to campaign infrastructure, and native plugin workers. Investigate related process trees and alerts even when the installer itself was prevented or quarantined.
-   Isolate devices with confirmed backdoor execution using [Microsoft Defender for Endpoint](https://learn.microsoft.com/defender-endpoint/respond-machine-alerts#isolate-devices-from-the-network) or an equivalent containment control. Preserve the installer hash, process lineage, task definition, Run-value data, and process-attributed connections for scoping. Block confirmed malicious files and destinations through the appropriate endpoint and network controls.

#### Remove persistence and verify recovery

-   Remediate the Python package and its associated Run value or scheduled task. Investigate and remove the native backdoor and plugin workers separately; reinstalling Q-Dir or DesktopOK does not remove either malicious component. Rebuild affected devices from a trusted image when their integrity cannot be established.
-   Scope credentials and sessions accessible to the compromised identity. Where exposure is established, revoke sessions and rotate affected credentials from a clean system, then review the corresponding service activity.
-   Before releasing containment, verify that both backdoors and their startup entries have been removed. During a controlled restart or sign-in under incident-response supervision, check for renewed interpreter launches, plugin workers, and command-server connections. Restore software distribution only from validated replacement packages.

### Microsoft Defender XDR detections

Microsoft Defender Antivirus and Microsoft Defender for Endpoint may generate the detections and alerts listed below when associated files or behaviors are observed. Detection availability can vary by product configuration, platform, and security-intelligence version. Investigate alerts together with process lineage, persistence, and network telemetry.

|     |     |     |
| --- | --- | --- |
| **Tactic** | **Observed activity** | **Microsoft Defender coverage** |
| Initial access / Execution | An update or download delivers a trojanized Q-Dir or DesktopOK installer. | **Microsoft Defender Antivirus**  <br>– Trojan:Win64/GlassWorm.DB!MTB  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Possible initial access from an emerging threat |
| Execution | The installer retrieves an archive containing the Python runtime and backdoor script. | **Microsoft Defender Antivirus**  <br>– Trojan:Python/VmBaseTool.MA!MTB  <br>– Trojan:Python/Multiverze!rfn  <br>– Trojan:Win64/GlassWorm.DC!MTB  <br>– Trojan:Win64/GlassWorm.DD!MTB  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Possible remote access tool activity |
| Persistence | A Run value or scheduled task starts the packaged Python interpreter at sign-in. | **Microsoft Defender for Endpoint**  <br>– Anomaly detected in Auto-Start Extensibility Point (ASEP) registry  <br>– Suspicious scheduled task  <br>– Suspicious Task Scheduler activity  <br>– Suspicious Scheduled Task Process Launched |
| Defense evasion | Files use system-like names or appear in a Run key. | **Microsoft Defender for Endpoint**  <br>– ‘MasqueradingFile’ malware was prevented |
| Command and control | A later-stage backdoor connects to its own command server. The detection listed here applies to the executable. | **Microsoft Defender for Endpoint**  <br>– Command and Control behavior was blocked  <br>– Network Protection blocked a potential C2 connection |

### Advanced hunting queries

Run each query separately in Microsoft Defender XDR advanced hunting. These examples use Defender for Endpoint tables and a 30-day lookback; adjust the time range to the investigation and available retention. Interpret results alongside the device timeline and related alerts.

**Find the Python RAT running from its bundled interpreter**

Matches the known installation path and agent script, including console and windowless Python launches. A result identifies agent execution; inspect child processes and subsequent connections to determine what followed.

```sql
DeviceProcessEvents 
| where Timestamp > ago(30d) and ActionType == "ProcessCreated" 
| where FileName in~ ("python.exe", "pythonw.exe") 
| where FolderPath contains @"\DeviceSync\b2\py39" 
| where ProcessCommandLine contains "py_client_b2_dll.py" 
    or ProcessCommandLine contains "py_client_dsv2.py" 
| project Timestamp, DeviceId, DeviceName, FileName, ProcessCommandLine, 
          InitiatingProcessFileName, ReportId
```

**Find the backdoor’s Run value or scheduled task**

Finds the two documented persistence paths in one query. Review the stored command or task action and the writing process. Registration identifies a startup mechanism; correlate it with process events to establish whether it ran.

```sql
union DeviceRegistryEvents, DeviceEvents 
| where Timestamp > ago(30d) 
| where (ActionType == "RegistryValueSet" 
    and RegistryKey endswith @"\Software\Microsoft\Windows\CurrentVersion\Run" 
    and RegistryValueName =~ "DeviceSyncUpdate_b2") 
    or (ActionType in ("ScheduledTaskCreated", "ScheduledTaskUpdated") 
    and AdditionalFields contains "MicrosoftEdge_dcntel") 
| project Timestamp, DeviceId, DeviceName, ActionType, RegistryValueData, 
          AdditionalFields, InitiatingProcessFileName, ReportId
```

Find AI-software discovery from the staged interpreter

Finds readable package searches in command shells or PowerShell launched by the bundled Python runtime. Including cmd.exe captures a shell that invokes PowerShell. Review the full command and descendants; the search is a reconnaissance signal, not proof of data collection.

```sql
DeviceProcessEvents 
| where Timestamp > ago(30d) and ActionType == "ProcessCreated" 
| where FileName in~ ("cmd.exe", "powershell.exe", "pwsh.exe") 
| where InitiatingProcessFileName in~ ("python.exe", "pythonw.exe") 
| where InitiatingProcessFolderPath contains @"\DeviceSync\b2" 
| where ProcessCommandLine contains "site-packages" 
| where ProcessCommandLine has_any 
    ("ollama", "vllm", "langchain", "llama_index", "mlflow") 
| project Timestamp, DeviceId, DeviceName, FileName, ProcessCommandLine, 
          InitiatingProcessFileName, InitiatingProcessFolderPath, ReportId
```

**Find successful connections to campaign command servers**

Matches documented destinations and ports, including IPv4-mapped IPv6 addresses. Use the initiating process, path, hash, and timestamp to distinguish installer activity from Python and native backdoor connections. If the event is attributed to a proxy or intermediary, corroborate the original process before assigning it to the campaign. A successful connection alone doesn’t establish command execution or data transfer.

```python
DeviceNetworkEvents 
| where Timestamp > ago(30d) and ActionType == "ConnectionSuccess" 
| where (RemoteIP == "8.210.69.51" and RemotePort in (9876, 9092)) 
    or (RemoteIP == "47.238.130.37" and RemotePort == 443) 
    or (RemoteIP == "8.210.203.136" and RemotePort == 443) 
    or (RemoteIP == "47.239.64.37" and RemotePort in (7006, 7007)) 
    or (RemoteIP == "8.210.20.147" and RemotePort == 443) 
| project Timestamp, DeviceId, DeviceName, InitiatingProcessFileName, 
          InitiatingProcessFolderPath, RemoteIP, RemotePort, ReportId
```

**Find native plugin workers and their parent processes**

Matches the worker-name prefix and plugin-host arguments without depending on changing process IDs in the filename. Pivot to the parent process and its network activity. A worker launch identifies plugin execution infrastructure, not the purpose of an unidentified plugin.

```sql
DeviceProcessEvents 
| where Timestamp > ago(30d) and ActionType == "ProcessCreated" 
| where FileName startswith "KKKD.PluginHost." 
| where ProcessCommandLine contains "--plugin-host" 
    and ProcessCommandLine contains "--pipe" 
| project Timestamp, DeviceId, DeviceName, FileName, ProcessCommandLine, 
          InitiatingProcessFileName, InitiatingProcessId, ReportId
```

### MITRE ATT&CK techniques observed

|     |     |
| --- | --- |
| Tactic | Observed technique and campaign example |
| Initial access | T1195.002 – Compromise Software Supply Chain: tampered utilities reached devices through normal distribution and update paths. |
| Execution | T1059.006 /.001 /.003 – Python, PowerShell, and Windows Command Shell: the bundled agent and its operator-launched children. |
| Persistence | T1547.001 / T1053.005 – Registry Run Keys and Scheduled Task: two observed ways to relaunch the client. |
| Discovery | T1518 / T1057 – Software Discovery and Process Discovery: AI/ML package inventory and the ToDesk process check. |
| Command and control | T1071.001 / T1105 – Web Protocols and Ingress Tool Transfer: the agent’s command channel and the downloaded components. |
| Inter-process communication | T1559 – Inter-Process Communication: native KKKD controllers and named-pipe workers. |

### Indicators of compromise

Network indicators are defanged below.

|     |     |
| --- | --- |
| Role | Indicator and context |
| Delivery URLs | hxxps\[:\]//mail\[.\]c1a2\[.\]top/dl/7zr\[.\]exe hxxps\[:\]//mail\[.\]c1a2\[.\]top/dl/dsv2_py39_agent\[.\]7z |
| Python agent | 8\[.\]210\[.\]69\[.\]51:9876 (TCP) – Primary Python command channel. The address also served downloads. TCP 9092 was observed; |
| Command server | 47\[.\]238\[.\]130\[.\]37:443 (TCP) – Campaign C2. |
| Later-stage command server | 8\[.\]210\[.\]203\[.\]136:443 (TCP) – winhost.exe. |
| Later-stage command server | 47\[.\]239\[.\]64\[.\]37:7006 and 47\[.\]239\[.\]64\[.\]37:7007 (TCP) – backgroundTask.exe. |
| Later-stage command server | 8\[.\]210\[.\]20\[.\]147:443 (TCP) – backgroundTask.exe. |
| Other associated servers | 47\[.\]238\[.\]75\[.\]255 and 47\[.\]238\[.\]204\[.\]139 – Associated with the Python RAT infrastructure. |
| Domains | mail\[.\]c1a2\[.\]top under c1a2\[.\]top (staging); cloudfronts\[.\]top (associated infrastructure). |

#### File indicators: trojanized utilities

These SHA-256 values identify the tampered utilities.

|     |     |
| --- | --- |
| Utility | SHA-256 |
| Q-Dir | 434b67dd403c74752b336fbb4fc94ee3a6fb615168e3fd31baea71d1a356ecd8 |
| Q-Dir | 8ac6901a941788ab9675a9ec9bebdbc00074cb76f19a7d84c2e1b0ddbcee4f48 |
| Q-Dir | cf9e2433540d0b8ae8c9f4c9d5f11770343d413c1cfb201c5edae7155f88585a |
| Q-Dir | d1a2cf8882c254156848f4a12b6c6837a3cf0e460f876c6f8b00d32a1560640a |
| Q-Dir | 7afa1e77c115eaa7798237039fde67c8a69686e7d9a4034a8df54aff2d1a126d |
| Q-Dir | 1b7b7947527a05f0fae268b16894440549c2dd512d421a06960e27b5fb1d5fa0 |
| Q-Dir | c41bd9eefd7a63fa329b24144a3483abac012ebc11bd5606b6c8295251d46422 |
| Q-Dir | 551e5744b24019f016f9ee8dd3a2c00429da587b20321abaef55c18c0a655a5d |
| Q-Dir | 7524fcf3ffc44fc2e9a53af761c2a308edac31d02df3dfb1a4b57504243aec48 |
| Q-Dir | b45ba4a1d9a25116b94e95ef48d63fffda7d77bd358d17d74c7575ce39986b84 |
| DesktopOK | ee782d990bdeb1d8dd12ad36f1202f8810c63be92a56ad382ba8f117a5c05be3 |
| DesktopOK | c12651f2988bb5e05afd1f4b1e6bce618111a4703f1aadc006bfacc6ac7e1d90 |
| DesktopOK | f96cab94d9f0e0000dfef8b9fce16bcefd23679443cc8ba8f7811a55ea5799ec |
| DesktopOK | 8c172c421129bda890b504e89d1bb72af477be9896b22a576920c050442b4a04 |
| DesktopOK | 5b43284e48edee4acbab49bc5a68eb21d3a369a058d859689b6a5dd2042a5e2a |
| DesktopOK | bdbbe28cde3dee061536e524bc2a14316015db0c958cad83023790d32a4f8d99 |
| DesktopOK | 393d2f9f05affa88aaa19f29f041d28fe5c3e1fc2fd84c76d1e2f1aa6da74a83 |
| DesktopOK | ff4ec1cca4746e33d1205ed434e1e2ac9cee71fec477b032f56d3bde577626d2 |

#### File indicators: runtime installers, archives, and backdoors

|     |     |
| --- | --- |
| File / role | SHA-256 |
| dsv2 runtime installer | 1e94b4d50d9d10e20b509d4606c7ca0b35d35c6d7f0bf24242c4050c238e054d |
| dsv2 console installer | b64997b57f3b9459fef2ba8d5ab5826a72b1532937c8f9104d63c9f5d5266924 |
| b2 agent archive | ca512d73d5b91f415342e8dfd98aaacb8125cbd448ef95e784af64ab45705ff6 |
| dsv2 agent archive | 2035d4fd9474e8f765ea23b16b748018c0001cdd82e68991b768d7d4b654ce55 |
| VmBaseTool Python agent | 2d382bd5998d06dc6a7ab111c077e4468c6d7694af94933f869976115f8e139c |
| winhost.exe | 288ec3ce9379e2f29f246d2fb1286bdf95c4dade99d6b037ead18db35b2a859c |
| backgroundTask.exe | be30ca3f9298487611dd1d689d963665d8a74e494ad22006b6257518acf8ca44 |
| backgroundTaskHost.exe | 7b4d5c4ab6db6ccdd0a0ad40d4177c85e7c1daa7c58b691303ff9608e8397b6c |
| KKKD worker / winhost | efff67d3ac9fc5f70710c3d915f58c1e9a35ad86a3bc9f716ba72533f13ee1a1 |
| KKKD worker / backgroundTask | 4b2097d8cbec7d29068111628a7689941c047fcf5478ab0796b9638979c2a535 |

### References

-   SoftwareOK. [“Q-Dir” official product page.](https://www.softwareok.com/?seite=Freeware/Q-Dir/)
-   @SecurityAura. [Public thread on X.](https://x.com/SecurityAura/status/2122355975726276646)
-   @Kostastsaled. [Public thread follow-up analysis on X.](https://x.com/Kostastsale/status/2122403027307114902)
-   AhnLab ASEC. [“Software Supply Chain Attack via the Official SoftwareOK Website.”](https://asec.ahnlab.com/en/96827/)
-   EnterProtect. [Threat advisory on the Q-Dir and DesktopOK supply chain attack.](https://www.enterprotect.com/advisories/q-dir-and-desktopok-supply-chain-attack-spreads-remote-access-malware)
-   @MalwareHunterTeam. [DesktopOk Public thread on X](https://x.com/malwrhunterteam)
-   Shodan. [Host for 8.210.69.51](https://www.shodan.io/host/8.210.69.51)
-   Bleeping Computer. [“Q-Dir and DesktopOK Windows utilities compromised to push Python RAT.”](https://www.bleepingcomputer.com/news/security/q-dir-and-desktopok-windows-utilities-compromised-to-push-python-rat/)
-   [View Bert de Jong’s profile Bert de Jong Post | LinkedIn](https://www.linkedin.com/feed/update/urn:li:share:7526619219313037312/)

-   Microsoft Learn. [“Script enforcement with App Control for Business.”](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/script-enforcement)
-   Microsoft Learn. [“Configure cloud protection in Microsoft Defender Antivirus.”](https://learn.microsoft.com/defender-endpoint/cloud-protection-configure)
-   Microsoft Learn. [“Take response actions on a device: Isolate devices from the network.”](https://learn.microsoft.com/en-us/defender-endpoint/respond-machine-alerts#isolate-devices-from-the-network)

## Learn more

For the latest security research from the Microsoft Threat Intelligence community, check out the [Microsoft Threat Intelligence Blog](https://aka.ms/threatintelblog).

To get notified about new publications and to join discussions on social media, follow us on [LinkedIn](https://www.linkedin.com/showcase/microsoft-threat-intelligence), [X (formerly Twitter)](https://x.com/MsftSecIntel), and [Bluesky](https://bsky.app/profile/threatintel.microsoft.com).

To hear stories and insights from the Microsoft Threat Intelligence community about the ever-evolving threat landscape, listen to the [Microsoft Threat Intelligence podcast](https://thecyberwire.com/podcasts/microsoft-threat-intelligence).

Review our documentation to learn more about our real-time protection capabilities and see how to enable them within your organization.  

-   Learn more about  [securing Copilot Studio agents with Microsoft Defender](https://learn.microsoft.com/en-us/defender-cloud-apps/ai-agent-protection)  
-   Evaluate your AI readiness with our latest [Zero Trust for AI workshop](https://microsoft.github.io/zerotrustassessment/).
-   [Microsoft 365 Copilot AI security documentation](https://learn.microsoft.com/en-us/copilot/microsoft-365/microsoft-365-copilot-ai-security)
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Prompt injection protection in Microsoft Defender for Office 365](https://learn.microsoft.com/en-us/defender-office-365/step-by-step-guides/prompt-injection-protection-defender-for-office-365) – official documentation of the prompt injection protection in Microsoft Defender for Office 365.
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Manipulating AI memory for profit: The rise of AI Recommendation Poisoning | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2026/02/10/ai-recommendation-poisoning/) – a related example of an AI-era technique observed in email traffic
-   [Defending the inbox against prompt injection attacks | Microsoft Defender for Office 365 Blog](https://techcommunity.microsoft.com/blog/microsoftdefenderforoffice365blog/defending-the-inbox-against-prompt-injection-attacks/4534636) – feature announcement introducing prompt injection protection in Microsoft Defender for Office 365.
-   Learn how Microsoft is reimagining the SOC for the agentic era with [ISOC in Microsoft Defender](https://www.microsoft.com/security/blog/2026/09/23/reimagining-the-soc-for-the-agentic-era-in-microsoft-defender/)

The post [Unpacking the SoftwareOK attack chain: A Python RAT and native backdoor](https://www.microsoft.com/en-us/security/blog/2026/12/02/unpacking-the-softwareok-attack-chain-a-python-rat-and-native-backdoor/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
