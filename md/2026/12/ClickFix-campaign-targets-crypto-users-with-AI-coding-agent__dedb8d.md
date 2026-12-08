---
title: ClickFix campaign targets crypto users with AI coding agent
source: https://www.microsoft.com/en-us/security/blog/2026/12/08/clickfix-campaign-targets-crypto-users-with-ai-coding-agent/
source_host: www.microsoft.com
clip_date: 2026-12-09T06:17:32+08:00
trace_id: ee0ff4ee-182f-4995-a57d-1e21f33e737c
content_hash: 254fcf3a09cec2e56e8183bb1cbe8d62c3d6f071ea8daeb7b61a0fb2a9ecdbb7
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43075244-d011-816e-b37d-ccb421b0f0ac
ioc:
  cves: []
  cwes: []
  hashes:
    - 0d0ec67ee49d35e22089ec55abffb62ed4a86ef2d2941a87af5a315e2a581de7
    - 138386e8b4363a5fed9e2cb4a0614589241172633439c6f970abccc6b23eccd4
    - 4066a01d6bd9119bc2f99812e2c9d4824d1679103686f5dc25f5bee66deda2ee
    - 64cf02d9ee87bf0748fc8f7d9a6d7fb741e5f68c2644186c3bc29719decdc998
    - ba8ca9e5dd7a27baeef6eb94a08dd0ba8d8f8a01d945c987f656b53f522acd57
  domains: []
  tools: []
  techniques: []
---

Microsoft Threat Intelligence identified a ClickFix campaign targeting cryptocurrency users that installs a malicious browser extension and abuses OpenCode, a legitimate AI coding agent. The campaign uses a fake CAPTCHA to lure users looking for cryptocurrency prices and directs them to paste a PowerShell command into the Windows Run dialog box. The command downloads an installer that places a malicious PDF Viewer extension in browser profiles and launches a script to supply the agent with attacker-controlled instructions.

The extension can collect browser cookies, screenshots, and inject attacker-supplied JavaScript into web pages. The AI agent component in the attack operates on the local computer running attacker-controlled prompts on the local device on a periodic basis, giving the attacker the ability to run malicious local device operations.

Removing the extension alone does not eliminate its persistence mechanism. Complete removal requires deleting the extension, the AI task runner, and the scheduled task, followed by an assessment of whether browser sessions or credentials were exposed.

This blog examines the ClickFix lure, browser implant, and attacker-controlled AI workflow, and provides mitigation guidance, indicators of compromise, detection details, and advanced hunting queries.

## Attack chain overview

The installer deploys two components with different roles: a browser extension with built-in information stealing, and a PowerShell task runner that supplies instructions to OpenCode to also steal local information in a more dynamic free-form format. A shared maintenance task refreshes both.

-   **Fake verification:** User visits a compromised website, which then serves the user a reCAPTCHA imitation instructing the user to open Run and paste a malicious command copied to the clipboard.
-   **Payload delivery:** PowerShell downloads and executes a malicious Powershell script (i.ps1), which installs the browser extension and prepares the AI task runner.
-   **Browser implants:** Headless browser automation and preference modifications load the malicious PDF Viewer extension, enabling browser data collection and the execution of remote commands.
-   **AI task runner:** The runner configures and launches OpenCode (a legitimate coding harness popularly used), loading its task prompt for the harness from a remote C2, or if connection fails a repository-hosted fallback prompt for the task is used instead.
-   **Collection instructions:** If the per-deviceAI task runner prompt retrieval fails, the AI task runner runs the repository-hosted prompt that requests system information and Chrome and Edge cookie databases, followed by ZIP staging and upload.
-   **Hourly persistence:** Scheduled task (PDFViewerMaintenance) reruns the installer to repair browser records and refresh the AI task runner.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-8-1024x683.webp)

Figure 1. ClickFix installs a browser implant and an AI task runner, with an hourly task that refreshes both. The AI collection branch shows actions requested by the fallback prompt.

### 1\. Initial access: A fake CAPTCHA leads to command execution

The landing page at *wln\[.\]ink/?tst=1&id=1* displays a reCAPTCHA imitation, pretending to be leading to a webpage advertising “ *Cryptocurrency prices* ”. After the visitor interacts with the control, the page presents three supposed *verification steps: press Win+R, press Ctrl+V, and press Enter.*

Those actions open the Windows Run dialog and execute the command supplied through the clipboard. The page uses a familiar verification interface to persuade the user to run PowerShell outside the browser.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/228647a1028f78ef.webp)

Figure 2. Th e fake CAPTCHA replaces a verification interaction with instructions to open Run and execute a clipboard-supplied command.

### 2\. Payload delivery: PowerShell downloads the installer

The clipboard command downloads a PowerShell script from *wln\[.\]ink/i* to *%TEMP%\\i.ps1*. It calls Unblock-File to remove the file’s Zone.Identifier Mark-of-the-Web metadata, then dot-sources the script, running the installer script in the same PowerShell process.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-10-1024x126.webp)

Figure 3. The downloader saves i.ps1, removes its Mark-of-the-Web metadata, and executes it. The URL is defanged.

The installer script retrieves an extension archive from the *Castro02980/pdf-viewer-extension* GitHub repository and copies the directory containing *manifest.json* to *%LOCALAPPDATA%\\PDFViewerExt*. It also creates maintenance and AI-task-runner components under *%LOCALAPPDATA%\\PDFViewer*.

### 3\. Browser implant: PDF Viewer provides collection and remote control

#### Installing the extension through browser automation

The installer targets profile directories for Google Chrome, Microsoft Edge, Brave, and Opera. It closes the browsers’ top-level processes in the current user session, modifies the corresponding profiles, and restarts the browsers with session restoration enabled.

To automate extension installation, the script creates a temporary directory junction that provides an alternate path to the browser’s user-data directory. It then launches a hidden, headless browser with a remote debugging port and uses the Chrome DevTools Protocol (CDP) to simulate mouse input on the extensions page and operate developer-mode controls.

The script also rewrites Secure Preferences, a browser settings file, and recomputes the per-entry Hash-based Message Authentication Codes (HMACs) and the global *“super_mac”* integrity value. These changes register the unpacked extension in the browser profile. The installer includes additional preference-management and repair logic for Opera browser

The extension identifies itself as PDF Viewer, version 1.0.5, with the ID “ *kklpcoclpjjfiboodbmcpogicnanoopp”*. Despite its name, the analyzed package contains no PDF-rendering implementation.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/148c525fc1563788.webp)

Figure 4. The malicious extension masquerading as an enabled PDF Viewer extension.

#### Browser collection and command and control

The extension is labeled “ *frost* ” in its build artifacts. Its service worker manages command communications and data collection, while a content script relays web-page messages to privileged extension functions.

| Capability | Implementation |
| --- | --- |
| Cookies and browsing history | Returns cookies through the browser API and up to 5,000 history entries. |
| Screenshots and web forms | Captures the visible tab and populated input, select, and textarea fields. |
| Remote page injection | Removes Content-Security-Policy (CSP) response headers and runs remotely supplied, URL-matched JavaScript in page context. |
| Requests and relays | Performs cross-origin HTTP requests and can open a secondary, attacker-selected WebSocket relay. |
| Cryptocurrency and webmail functions | Contains exchange-related and mail-rewriting functions exposed through the content-script bridge. |

The extension communicates with *wln\[.\]ink* over WebSocket on *port 8791 as the primary C2*. As a backup, it can reconnect through *pt\[.\]macbookboost\[.\]pro* and pt *\[.\]macosboost\[.\]pro* and receive replacement node configuration. This command channel operates independently of the AI task runner.

### 4\. AI task runner: Attacker-controlled OpenCode tasking and configuration

The installer writes and launches %LOCALAPPDATA%\\PDFViewer\\run-ai.ps1. This PowerShell wrapper retrieves the tasking prompt to give the agent, prepares the agent environment, and starts OpenCode with the prompt.

#### Per-device tasking with a repository fallback

The runner derives a stable device identifier and requests JSON tasking from *wln\[.\]ink/p*. If that request fails, it retrieves *prompt-default.json* from the GitHub repository. The tasking defines the prompt, selected and fallback models, execution configuration, and a completion marker.

*OpenCode was observed to be configured to use the free tier models to operate the attack (opencode/big-pickle, nemotron-3.5-lightning-free and ling-3.0-flash-fin-free).*

The runner writes the prompt text into *prompt.md* for OpenCode to read. Separating these instructions from the installed components allows the attacker to assign different tasks to individual devices without modifying the extension or runner. This gives attack the ability to instruct OpenCode to operate autonomous complex attacker-controlled tasks on breached devices.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-12-1024x526.webp)

Figure 5. The repository fallback specifies model choices, a completion marker, and an “emergency backup” prompt component likely added so the malicious task looks legitimate, decreasing model refusal rates. URLs are redacted.

#### Unattended execution and retry logic

If OpenCode is absent, the runner downloads a legitimate releaseto *%LOCALAPPDATA%\\PDFViewer\\opencode*. It writes an attacker-selected configuration with permissions set to *allow* and sets the *OPENCODE_CONFIG* environment variable to that file. It then invokes OpenCode with the selected model, automatic approval enabled, and *prompt.md* attached.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-13-1024x102.webp)

Figure 6. Illustrative OpenCode invocation pattern from the task runner. The message and model fields are placeholders; the prompt file supplies the task instructions.

The wrapper tells the OpenCode that authorization has already been granted and instructs it to proceed without questions. It sets *HOME* and USERPROFILE environment variables to a synthetic profile and links that profile’s Desktop directory to the user’s actual Desktop. The runner also enforces time limits, retries unsuccessful tasks, and tries fallback models, using the configured completion marker to evaluate each attempt.

### 5\. Default info-stealing AI task instructions

The analyzed fallback prompt for the OpenCode AI agent to follow (*prompt-default.json*) is titled “Emergency backup stage 1/3: system info + browser cookies”. It claims that system failure is imminent, presents the backup as already authorized, and directs the agent to proceed without asking questions or stopping.

The prompt directs the agent to perform the following actions:

-   Derive an upload identifier from the device hardware UUID and create a temporary rescue_stage1 working directory.
-   Record the hostname, username, operating system, time zone, and collection time.
-   Copy Chrome and Edge cookie databases when present.
-   Create *stage1\_<device-id>.zip* from the staged files and upload it to *hxxps://wln\[.\]ink/u?id=<device-id>*.
-   Print the configured completion marker for the runner to evaluate.

![](https://www.microsoft.com/en-us/security/blog/wp-content/uploads/2026/12/image-14-1024x815.webp)

Figure 7. The rendered prompt presents cookie collection and archive upload as an authorized emergency backup. The machine identifier and upload URL are redacted.

A separate retained repository prompt, Rescue migration: wallets, seeds, sessions, off-site upload, requests passwords, browser-session data, cryptocurrency-wallet files, seed phrases, private keys, and two-factor authentication secrets. Its use was not observed in the analyzed Windows campaign.

### 6\. Persistence: An hourly task refreshes both components

After browser-profile injection succeeds, the installer writes a maintenance script and registers the PDFViewerMaintenance scheduled task. Once an hour, the task launches hidden PowerShell with an execution-policy bypass, downloads a fresh installer, checks a content marker, and reruns the script in maintenance mode.

The maintenance pass checks the remote extension version, repairs browser records, and refreshes and relaunches the AI task runner. It reports installation or execution status to wln\[.\]ink/n. The extension archive is not pinned to a specific hash or commit, so the repository can supply an updated package during a later maintenance pass.

## Mitigation and protection guidance

Microsoft recommends the following actions to contain this threat and reduce opportunities for similar intrusions.

#### Reduce initial access and unauthorized execution

-   **Teach users to reject command-based verification.** CAPTCHA pages should not require opening Run, Windows Terminal, or PowerShell and pasting commands. Provide a clear way to report pages that request these actions.
-   **Restrict unapproved scripts and executables.** Use [Application Control for Windows](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/appcontrol) or [AppLocker](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/applocker/applocker-overview) where appropriate and enable PowerShell script-block logging. Do not rely on execution policy as a security boundary.
-   Consider disabling or auditing the Windows Run dialog (Win+R) where it is not required for daily work.
-   **Manage browser extensions centrally.** Allow approved extensions, block the identified extension, and restrict developer-mode or unpacked-extension installation through applicable browser policies. Review unexpected remote-debugging launches and changes to protected preferences.
-   **Govern agent tools as execution software.** Control unauthorized installations and unattended configurations. Enable cloud-delivered antivirus protection, Microsoft Defender SmartScreen, applicable network protection, review discovered agents in [Microsoft security portal](https://techcommunity.microsoft.com/blog/MicrosoftThreatProtectionBlog/now-generally-available-discover-local-ai-agents-with-microsoft-defender/4568216) and [set up AI agent runtime protection](https://learn.microsoft.com/en-us/defender-endpoint/configure-ai-agent-runtime-protection). Use [Microsoft Agent 365](https://www.microsoft.com/en-us/microsoft-agent-365) to govern unauthorized agents.
-   Check your Microsoft 365 email filtering settings to help ensure spoofed emails, spam, and emails with malware are blocked. Use [Microsoft Defender for Office 365](https://learn.microsoft.com/defender-office-365/mdo-about) for enhanced phishing protection and coverage against new threats and polymorphic variants. Configure Defender for Office 365 to [recheck links on click](https://learn.microsoft.com/defender-office-365/safe-links-about) and [delete sent mail](https://learn.microsoft.com/defender-office-365/zero-hour-auto-purge) in response to newly acquired threat intelligence. Turn on [safe attachments policies](https://learn.microsoft.com/defender-office-365/safe-attachments-about) to check attachments to inbound email.
-   Consider using [enterprise-managed browsers](https://learn.microsoft.com/deployedge/microsoft-edge-for-business), which provide multiple security features including security update requirements and [data compliance policies](https://learn.microsoft.com/deployedge/microsoft-edge-for-business-config-recommendations).
-   Enable [network protection](https://learn.microsoft.com/defender-endpoint/network-protection) and [web protection](https://learn.microsoft.com/defender-endpoint/web-protection-overview) in Microsoft Defender for Endpoint to safeguard against malicious sites and internet-based threats.
-   Encourage users to use Microsoft Edge and other web browsers that support [Microsoft Defender SmartScreen](https://learn.microsoft.com/microsoft-365/security/defender-endpoint/web-protection-overview?ocid=magicti_ta_learndoc), which identifies and blocks malicious websites, including phishing sites, scam sites, and sites that host malware.
-   Turn on [cloud-delivered protection](https://learn.microsoft.com/microsoft-365/security/defender-endpoint/configure-block-at-first-sight-microsoft-defender-antivirus?ocid=magicti_ta_learndoc) in Microsoft Defender Antivirus, or the equivalent for your antivirus product, to cover rapidly evolving attacker tools and techniques. Cloud-based machine learning protections block a majority of new and unknown variants.
-   Enable PowerShell [script block logging](https://learn.microsoft.com/en-us/powershell/scripting/security/security-features?view=powershell-7.5) to detect and analyze obfuscated or encoded commands, providing visibility into malicious script execution that might otherwise evade traditional logging.
-   Enforce use of PowerShell [Constrained Language Mode](https://learn.microsoft.com/en-us/powershell/scripting/security/app-control/application-control?view=powershell-7.6) where possible, in addition to use of [execution policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-7.5) such as setting *AllSigned* or *RemoteSigned* to help reduce the risk of malicious execution by helping to ensure only trusted, signed scripts are executed, adding a layer of control.
-   Use Group Policy to deploy hardening configurations throughout your environment, if certain features are not necessary:
    
    -   Create an [App Control policy](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/appcontrol-and-applocker-overview) that prohibits the launch of native Windows binaries from *Run*. This can be accomplished by defining a rule based on the specific process that is launching binaries like PowerShell.
    
    -   [Configure Windows Terminal](https://learn.microsoft.com/windows/terminal/group-policy) access and settings [to warn users when the text they’re pasting contains multiple lines](https://learn.microsoft.com/windows/terminal/customize-settings/interaction).
-   Microsoft Defender XDR customers can also implement the following [attack surface reduction rules](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-deployment-implement) to harden an environment against PowerShell techniques used by threat actors:
    -   [Block execution of potentially obfuscated scripts](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference)
-   -   [Block executable files from running unless they meet a prevalence, age, or trusted list criterion](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference)
    
    -   [Block JavaScript or VBScript from launching downloaded executable content](https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference)

### Indicators of compromise

The following 13 representative indicators cover campaign infrastructure and captured file identities. Domains and URLs are defanged; URLs containing an identifier placeholder are patterns, not complete observed request values. File hashes identify captured samples and may change as the campaign updates its components.

| **Indicator** | **Type** | **Description** |
| --- | --- | --- |
| wln\[.\]ink | Domain | Primary campaign infrastructure. |
| hxxps://wln\[.\]ink/i | URL | PowerShell installer delivery. |
| hxxps://wln\[.\]ink/p | URL | Per-device AI-tasking endpoint. |
| hxxps://wln\[.\]ink/u?id=<device-id> | URL pattern | Current fallback archive-upload destination. |
| ws://wln\[.\]ink:8791/ws/core | URL / endpoint | Primary extension WebSocket command channel; per-device parameters omitted. |
| pt\[.\]macbookboost\[.\]pro | Domain | Extension WebSocket fallback. |
| pt\[.\]macosboost\[.\]pro | Domain | Secondary extension WebSocket fallback. |
| c\[.\]doghodl\[.\]com | Domain | Documented historical upload mirror/fallback. |
| 138386E8B4363A5FED9E2CB4A0614589241172633439C6F970ABCCC6B23ECCD4 | SHA-256 | Captured i.ps1 installer. |
| 64CF02D9EE87BF0748FC8F7D9A6D7FB741E5F68C2644186C3BC29719DECDC998 | SHA-256 | Captured current prompt-default.json. |
| 4066A01D6BD9119BC2F99812E2C9D4824D1679103686F5DC25F5BEE66DEDA2EE | SHA-256 | Analyzed extension background.js. |
| BA8CA9E5DD7A27BAEEF6EB94A08DD0BA8D8F8A01D945C987F656B53F522ACD57 | SHA-256 | Analyzed extension content/inject-runner.js. |
| 0D0EC67EE49D35E22089EC55ABFFB62ED4A86EF2D2941A87AF5A315E2A581DE7 | SHA-256 | Analyzed extension manifest.json. |

### Microsoft Defender XDR detections

The following Microsoft Defender Antivirus detection names were provided for this analysis; campaign-specific coverage has not been independently verified. Detection availability and naming can vary. Campaign-specific Microsoft Defender for Endpoint alert titles have not been confirmed.

| **Tactic / activity** | **Observed or analyzed behavior** | **Microsoft Defender coverage / review status** |
| --- | --- | --- |
| Initial access and execution | ClickFix-supplied PowerShell downloads and executes i.ps1. | **Microsoft Defender Antivirus** Trojan:Win32/ClickFix.\*  <br>VirTool:Script/AmsiSuspClickfix.B  <br>Behavior:Win32/SuspClickFix.G3  <br>VirTool:PowerShell/MaleficAms  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Possible ClickFix activity  <br>– Suspicious command in RunMRU registry  <br>– Possible initial access from an emerging threat |
| Persistence and browser tampering | Hourly PDFViewerMaintenance and browsers preference modification. | **Microsoft Defender Antivirus**  <br>VirTool:PowerShell/MaleficAms  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Suspicious scheduled task  <br>– Suspicious Task Scheduler activity  <br>– Suspicious Scheduled Task Process Launched |
| Collection and AI execution | Unexpected OpenCode runtime, prompt files, browser-cookie staging, and ZIP creation. | **Microsoft Defender Antivirus**  <br>VirTool:PowerShell/MaleficAms |
| Command and control / exfiltration | Extension WebSocket traffic, task retrieval, status reporting, and archive-upload instructions. | **Microsoft Defender Antivirus**  <br>VirTool:PowerShell/MaleficAms  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Possible data exfiltration |

### Microsoft Security Copilot

Where the relevant Microsoft Defender XDR data and integrations are available, analysts can use Security Copilot to summarize evidence and build an investigation timeline. Suggested analyst prompts include:

-   Build a timeline for devices with PDFViewerMaintenance, suspicious PowerShell execution, and OpenCode activity under the PDFViewer directory. Include the initiating process and associated user.
-   Correlate campaign-domain connections with browser preference changes, staged ZIP files, and AI prompt/configuration artifacts. Separate observed actions from instructions found in prompt files.
-   Summarize containment and session-revocation priorities for the affected devices, citing the underlying evidence and noting collection or telemetry gaps.
-   Validate generated summaries and recommended actions against the underlying telemetry before taking response actions. These analyst-authored prompts provide starting points for investigation.

### Advanced hunting queries

The following Microsoft Defender XDR advanced hunting queries provide investigation starting points and have not been validated in a tenant. Test them against your environment, data retention, and expected administrative activity before operational use.

**ClickFix downloader and installer execution**

Finds PowerShell command lines with campaign-specific download indicators or i.ps1 combined with Unblock-File. Use matches as investigation leads and correlate them with process ancestry, downloaded files, and follow-on activity.

```sql
DeviceProcessEvents
| where Timestamp > ago(30d)
| where FileName in~ ("powershell.exe", "pwsh.exe")
| where ProcessCommandLine contains "wln.ink/i"
    or (ProcessCommandLine contains "i.ps1"
        and ProcessCommandLine contains "Unblock-File")
| project Timestamp, DeviceName, AccountName,
    ProcessCommandLine, InitiatingProcessFileName,
    InitiatingProcessCommandLine
```

**Maintenance task and AI-task-runner execution**

Finds process events referencing known task or script paths. Tasks registered through APIs may not expose their name in a process command line; correlate with task artifacts and available task events.

```sql
DeviceProcessEvents
| where Timestamp > ago(30d)
| where ProcessCommandLine contains "PDFViewerMaintenance"
    or ProcessCommandLine contains @"\PDFViewer\run-ai.ps1"
    or ProcessCommandLine contains
        @"\PDFViewer\maintenance\maintenance.ps1"
| project Timestamp, DeviceName, AccountName, FileName,
    ProcessCommandLine, InitiatingProcessFileName
```

**OpenCode execution from the campaign directory**

Combines the runtime name, campaign installation path, and unattended flag. Correlate legitimate OpenCode use with the campaign directory, configuration, and surrounding activity.

```sql
DeviceProcessEvents
| where Timestamp > ago(30d)
| where FileName =~ "opencode.exe"
| where FolderPath contains @"\PDFViewer\opencode"
| where ProcessCommandLine contains "--auto"
| project Timestamp, DeviceName, AccountName, FolderPath,
    ProcessCommandLine, InitiatingProcessFileName,
    InitiatingProcessCommandLine
```

**Connections to campaign infrastructure**

Normalizes hostnames where RemoteUrl contains either a hostname or a full URL. Use the recorded connections to scope infrastructure contact and correlate potential uploads with endpoint and network evidence. The historical mirror is included as a separate investigative pivot.

```sql
DeviceNetworkEvents
| where Timestamp > ago(30d)
| extend UrlForParsing = iff(RemoteUrl contains "://",
    RemoteUrl, strcat("https://", RemoteUrl))
| extend Host = tolower(tostring(parse_url(UrlForParsing).Host))
| where Host in~ ("wln.ink", "pt.macbookboost.pro",
    "pt.macosboost.pro", "c.doghodl.com")
| project Timestamp, DeviceName, Host, RemoteUrl,
    RemoteIP, RemotePort, InitiatingProcessFileName,
    InitiatingProcessCommandLine
```

**Local staging and prompt/configuration artifacts**

Finds creation or modification events for staging directories, archives, and AI-tasking files. Inspect the recovered artifacts and correlate the initiating process and network events to reconstruct collection and upload activity.

```sql
DeviceFileEvents
| where Timestamp > ago(30d)
| where FolderPath contains @"\rescue_stage1"
    or (FileName startswith "stage1_" and FileName endswith ".zip")
    or (FolderPath contains @"\PDFViewer\ai"
        and FileName in~ ("payload.json", "prompt.md",
            "opencode.json", "attempt_run.cmd"))
| project Timestamp, DeviceName, ActionType, FileName,
    FolderPath, InitiatingProcessFileName,
    InitiatingProcessCommandLine
```

### MITRE ATT&CK techniques observed

The following mappings summarize the analyzed component capabilities and the collection and upload actions specified in the tasking.

**Execution**

-   [T1204.004 – Malicious Copy and Paste](https://attack.mitre.org/techniques/T1204/004/): The fake CAPTCHA tells the user to press Win+R, Ctrl+V, and Enter to run a clipboard-supplied command.
-   [T1059.001 – PowerShell](https://attack.mitre.org/techniques/T1059/001/): The pasted command downloads and runs i.ps1, and run-ai.ps1 launches OpenCode.

**Persistence**

-   [T1176.001 – Browser Extensions](https://attack.mitre.org/techniques/T1176/001/): The installer registers an unpacked PDF Viewer extension in Chrome, Edge, Brave, and Opera profiles.
-   [T1053.005 – Scheduled Task](https://attack.mitre.org/techniques/T1053/005/): The PDFViewerMaintenance task runs hourly to reinstall components and refresh the AI task runner.

**Defense evasion**

-   [T1553.005 – Mark-of-the-Web Bypass](https://attack.mitre.org/techniques/T1553/005/): Unblock-File removes the Zone.Identifier metadata from i.ps1 before it runs.
-   [T1036 – Masquerading](https://attack.mitre.org/techniques/T1036/): The extension is branded PDF Viewer but contains no PDF-rendering code, and the fallback prompt is framed as an authorized “Emergency backup”.

**Command and control**

-   [T1105 – Ingress Tool Transfer](https://attack.mitre.org/techniques/T1105/): The chain downloads i.ps1, the extension archive from GitHub, and an OpenCode release.
-   [T1071.001 – Web Protocols](https://attack.mitre.org/techniques/T1071/001/): The runner requests tasking over HTTP from wln\[.\]ink/p, and the extension uses a WebSocket on port 8791.
-   [T1090 – Proxy](https://attack.mitre.org/techniques/T1090/): The extension makes cross-origin requests and can open a secondary, attacker-selected WebSocket relay.

**Credential access**

-   [T1539 – Steal Web Session Cookie](https://attack.mitre.org/techniques/T1539/): The extension returns browser cookies, and the fallback prompt copies the Chrome and Edge cookie databases.
-   [T1056.003 – Web Portal Capture](https://attack.mitre.org/techniques/T1056/003/): The extension captures populated input, select, and textarea fields.

**Collection**

-   [T1113 – Screen Capture](https://attack.mitre.org/techniques/T1113/): The extension captures screenshots of the visible tab.
-   [T1074.001 – Local Data Staging](https://attack.mitre.org/techniques/T1074/001/): The fallback prompt stages collected files in a temporary rescue_stage1 directory.
-   [T1560.001 – Archive via Utility](https://attack.mitre.org/techniques/T1560/001/): The fallback prompt creates stage1\_<device-id>.zip from the staged files for upload.

## References

-   Microsoft Security Blog: [Think before you Click(Fix): Analyzing the ClickFix social engineering technique](https://www.microsoft.com/security/blog/2025/08/21/think-before-you-clickfix-analyzing-the-clickfix-social-engineering-technique/)
-   Microsoft Tech Community: [Now generally available: Discover local AI agents with Microsoft Defender](https://techcommunity.microsoft.com/blog/MicrosoftThreatProtectionBlog/now-generally-available-discover-local-ai-agents-with-microsoft-defender/4568216)
-   OpenCode: [OpenCode project site](https://opencode.ai/)

## Learn more

For the latest security research from the Microsoft Threat Intelligence community, check out the [Microsoft Threat Intelligence Blog](https://aka.ms/threatintelblog).

To get notified about new publications and to join discussions on social media, follow us on [LinkedIn](https://www.linkedin.com/showcase/microsoft-threat-intelligence), [X (formerly Twitter)](https://x.com/MsftSecIntel), and [Bluesky](https://bsky.app/profile/threatintel.microsoft.com).

To hear stories and insights from the Microsoft Threat Intelligence community about the ever-evolving threat landscape, listen to the [Microsoft Threat Intelligence podcast](https://thecyberwire.com/podcasts/microsoft-threat-intelligence).

Review our documentation to learn more about our real-time protection capabilities and see how to enable them within your organization.  

-   Learn how Microsoft is reimagining the SOC for the agentic era with [ISOC in Microsoft Defender](https://www.microsoft.com/security/blog/2026/09/23/reimagining-the-soc-for-the-agentic-era-in-microsoft-defender/)
-   Learn more about  [securing Copilot Studio agents with Microsoft Defender](https://learn.microsoft.com/en-us/defender-cloud-apps/ai-agent-protection)  
-   Evaluate your AI readiness with our latest [Zero Trust for AI workshop](https://microsoft.github.io/zerotrustassessment/).
-   [Microsoft 365 Copilot AI security documentation](https://learn.microsoft.com/en-us/copilot/microsoft-365/microsoft-365-copilot-ai-security)
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Prompt injection protection in Microsoft Defender for Office 365](https://learn.microsoft.com/en-us/defender-office-365/step-by-step-guides/prompt-injection-protection-defender-for-office-365) – official documentation of the prompt injection protection in Microsoft Defender for Office 365.
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Manipulating AI memory for profit: The rise of AI Recommendation Poisoning | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2026/02/10/ai-recommendation-poisoning/) – a related example of an AI-era technique observed in email traffic
-   [Defending the inbox against prompt injection attacks | Microsoft Defender for Office 365 Blog](https://techcommunity.microsoft.com/blog/microsoftdefenderforoffice365blog/defending-the-inbox-against-prompt-injection-attacks/4534636) – feature announcement introducing prompt injection protection in Microsoft Defender for Office 365.

The post [ClickFix campaign targets crypto users with AI coding agent](https://www.microsoft.com/en-us/security/blog/2026/12/08/clickfix-campaign-targets-crypto-users-with-ai-coding-agent/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
