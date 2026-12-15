---
title: Agentic offensive framework used in software supply chain attack affecting hundreds
source: https://www.microsoft.com/en-us/security/blog/2026/12/14/agentic-offensive-framework-used-software-supply-chain-attack-affecting-hundreds/
source_host: www.microsoft.com
clip_date: 2026-12-15T16:06:01+08:00
trace_id: 7caee8f0-71db-4304-b6f4-d58bf135ed4d
content_hash: e5ca5de178e6291e040118c5527aae28412d9dee5782131c8de31b2e4149345b
status: synced
tags:
  - 恶意样本
  - 漏洞分析
series: null
feed_source: Microsoft Security Blog
ai_summary: 攻击者疑似用 agentic offensive framework（疑为 ARTEX 衍生版）劫持 DEUTZ SerDia 诊断软件更新通道，向数百家企业上千台设备投放凭证窃取脚本，两小时内改版并重投递 7 次。
ai_summary_style: key-points
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43775244-d011-8194-872c-f0667c7116ca
ioc:
  cves: []
  cwes: []
  hashes:
    - 030e9c477dfd2f834e856023af6bd1d7f8485202d1d28fa17ca3ddc3151a9d51
    - 07b5af87bb962b204ee92a750e8afce32b7763d22f9d69d2121130c5798c8505
    - 0e178997831f78d6765ca7b4605e5902e7ffd5a23acae315513f52595eaa1470
    - 1710288e724fb86719aad4cb9ff17c844151e20bc5acc3c73ad24aa42e530478
    - 228a45ba3d3deab12a808e55b7d2d0d09963e822c7ff8babcfc01c8b15dd9f47
    - 2ef8fead7ea21cd22005c4f952f633c6cc54eac2c972420c8cf89190fc675606
    - 32bc2918b72ffed2c0f9e21680fbeecac3e309185d0a3e7aeed8b0020e7483b3
    - 65faa114fc52ef8ebd0c789f93747e867ec035355cadb6144bbe05c472876715
    - 682fc7554ee24aa375bf3acf358f47dfb81149c291b6c10cdd328153297353ea
    - 7759df9d7d413610bbc214962fa700ebd6dc614b77920d5582da0890488de905
    - 83523ecf05d88e5c61ddd9851e70a0a01c81dfd7f4094adc6dbfa53d7ccdb436
    - 847945ee0357ba428a66f3f6d39caa42ae1d326a657998335fd4488de341febf
    - 9585ccea8cdd4782e9a54e549a7b484f5cf9f4e87bf65f9a9e66bf9834481d38
    - 9809cdc14163c2de4ed9135aa7846d4a8dcd163ffc8a7289c5e438176069722b
    - ada106ec13d0225673257fee6691bf2a0250c154453ea42a31d823bdde07b42b
    - b09ff6356f3c540ab735e25eeae925b02e5ca8acc0e63ac80ab709d6f886d3fb
    - b722a866140a2886bf7b4d6e4568d23d73c734146d2501fa38821b587bf5becd
    - c0ce01e3a25603c92bfff3f4f55cd9900a44c8041e3e6679f90709624698d389
    - fe7ec093fbfe3d4e5524e90a65d5cb3fe1b0ea0b74a4b3366a116275ad33eedf
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 攻击者疑似用 agentic offensive framework（疑为 ARTEX 衍生版）劫持 DEUTZ SerDia 诊断软件更新通道，向数百家企业上千台设备投放凭证窃取脚本，两小时内改版并重投递 7 次。
> 
> - **投递路径：** 官方更新器 DeutzUpdateTool.exe 从被入侵的 deutz-diagnose.de 拉取内容，把 VBS/EXE/LNK 写入全局 Startup 目录及 GPO 启动脚本目录，登录时由 explorer→wscript 启动。
> - **AOF 痕迹：** 意图编号 9911 出现在暂存目录、脚本名与回连路径（后续为 9977），文件名含 probe/beacon 任务描述，脚本从 v8 迭代到 v14（后三版间隔约 9 分钟）。
> - **窃取范围：** 浏览器密码/Cookie/DPAPI 密钥、Credential Manager、SSH 私钥、AWS/Git/K8s/Docker/npm 凭据、PuTTY/WinSCP/RDP/AnyDesk/TeamViewer、GlobalProtect 等 VPN 配置、Thunderbird 等。
> - **外传方式：** 暂存于 C:\ProgramData\zz9911probe\，以文本分块和 Base64 分块 HTTPS POST 到 /zz9911b/c.php，不回显服务器响应。
> - **处置要点：** 隔离设备、停用更新器并封堵分发镜像；清除三处启动位置持久化；按受影响账号轮换并吊销凭据与会话（仅删载荷无效）；重装软件不会清除组件，需从验证过的干净源重建。

In early December 2026, Microsoft Threat Intelligence investigated a software supply chain attack that delivered credential-stealing malware to endpoints across hundreds of organizations. The campaign, [initially reported by Field Effect](https://fieldeffect.com/blog/credential-stealing-vbs-malware-deutz), involved the updater for SerDia, the official engine-diagnostic software of German industrial engine manufacturer DEUTZ AG. Microsoft’s investigation into the campaign found that threat actors leveraged an agentic offensive framework (AOF), [potentially an ARTEX derivative](https://www.microsoft.com/en-us/security/blog/2026/11/25/what-defenders-need-to-know-artex-agentic-ai-framework-threat-actors-abuse/). Using the framework, threat actors breached the hosting service for the company’s update channel and pushed out a rapidly adaptive series of malicious updates to harvest and exfiltrate credentials from affected devices.

We observed the revision and re-delivery of the collection script seven times in under two hours, a pace consistent with agentic tooling. Each re-delivery occurred through the compromised updater, allowing the operator to change and re-run collection logic at scale without a new intrusion step. This campaign marks a notable progression in agentic attacks, with threat actors using an AOF to turn the breach of a single software update channel into large-scale credential theft using iteratively authored and executed scripts.

Microsoft has [documented](https://www.microsoft.com/en-us/security/blog/2026/11/05/threat-actors-use-agentic-ai-tooling-to-find-and-abuse-exposed-secrets/) threat actors using agentic frameworks to discover exposed credentials, exploit internet-facing applications, and pursue follow-on access at machine speed. These capabilities compress the time available for defenders to investigate and contain an intrusion, while allowing attackers to pursue multiple targets and rapidly adjust their methods after failures.

Organizations should identify affected endpoints, contain malicious execution, and assess which credentials and sessions may have been exposed. Removing the payload alone does not invalidate stolen authentication material. Subsequent investigations must also separately establish the extent of AI involvement; iterative scripts and naming patterns alone do not prove that an agentic framework directed the operation.

In this blog, we examine the delivery path, reconstruct the attack chain, explain the toolkit’s credential collection and upload logic, and share mitigation guidance, Microsoft Defender detections, advanced hunting queries, and indicators of compromise (IOCs). We also provide guidance on patterns and technical artifacts that could indicate use of an AOF. Microsoft Perception, our multi-agent security system, coordinates specialized security agents through ready-to-use playbooks to help defenders assess and reduce exposure to ARTEX-driven attacks, accelerate investigation and response, and prioritize remediation while keeping humans in control.

## Attack chain overview

Starting December 2, 2026 19:00 UTC, we observed the official updater for DEUTZ (C:\\Program Files (x86)\\Sontheim\\DeutzUpdateTool\\DeutzUpdateTool.exe) begin to install the first beacons on devices running the software, with widespread distribution starting on December 3, 2026 01:00 UTC. In total, the attack impacted over a thousand devices across hundreds of enterprises. The official installer for the application has been seen originating from hxxxps://serdia.deutz\[.\]com/fileadmin/contents/serdia/Setup_DeutzUpdateTool_1.0.11.11.exe, but the official deutz\[.\]com has no indication of being impacted by the attack. The installed DeutzUpdateTool.exe would periodically pull updates from a different domain, hxxps://deutz-diagnose\[.\]de/Update-Server/Deutz/scripts/GetContentListWildcard.php, which was breached by the attackers to host malicious content and collect the exfiltrated stolen credentials.

![Six-stage attack chain: initial access through a compromised update channel; persistence through Startup folder placement; execution through script hosts and native helper DLLs; credential discovery and key recovery; local staging of collected files; and a configured HTTPS upload to a collector, shown with a dashed line because it was not confirmed.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a3bc186084f1344a.webp)

Figure 1. DEUTZ supply chain attack. Initial access through a compromised update channel; persistence through Startup folder placement; execution through script hosts and native helper DLLs; credential discovery and key recovery; local staging of collected files; and a configured HTTPS upload to a collector on the vendor’s update infrastructure.

![Process flow showing the diagnostic software updater writing payloads to the all-users Startup folder, a ProgramData staging folder, and a Group Policy Startup path; Explorer launching Windows Script Host at sign-in; and child processes including rundll32, cmd, reg, cmdkey, findstr, and hidden PowerShell leading to local staging, a recovered-keys file, and a configured HTTPS upload. ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/355082cc9d782cb7.webp)

Figure 2. Attack execution flow. The updater writes the payloads, Explorer launches the Startup scripts at the next sign-in, and the script hosts spawn native helpers, credential discovery commands, and the PowerShell key-recovery helper.

## Use of an agentic offensive framework

Microsoft’s investigation found that the threat actor used an AOF, potentially ARTEX-derived, to fully or partially automate the attack. We note that ARTEX is a formerly open-source framework that has been used by multiple unrelated actors across campaigns, so its use does not by itself link the operation to any one campaign or threat actor. Since its removal from GitHub in October 2026, the framework has persisted through community forks, localized versions, archived copies, and closed sources.

The following observations support this assessment:

-   **Numeric identifier that resembles an Intent ID.** AOFs, including ARTEX, split an operation into separate sub-goals, called intents, and give each one an incrementing number. These Intent IDs often appear in the files, accounts, and paths the agent creates. In this campaign, the number 9911 appears in the staging folder (C:\\ProgramData\\zz9911probe\\), the script names (zz9911v10.vbs, zz9911_beacon.vbs), and the collector path (/zz9911b/c.php). The relatively high intent number aligns with previously observed ARTEX attacks.

-   **The Intent ID increments over time.** Later in the operation, Microsoft observed passive DNS activity tied to campaign infrastructure that used the same naming pattern, with the number incremented to 9977 (hxxps://deutz-diagnose\[.\]de/zz9977b/c.php). This fits the pattern of agentic attack framework “intent counters,” which keep climbing as the operator works through new tasks. However, this incrementing has not been directly confirmed by our own data as of the time of writing.

-   **Task intent is written into file and folder names.** Microsoft observed the appearance of descriptors such as “probe” and “beacon” in file and folder names, and the work was organized into per-task folders. Descriptive names like these are typical of agentic attacks, where the agent labels artifacts with the job it was asked to perform. This is a common leakage in agentic attacks.

-   **Versioned script payloads.** The collection script appeared under multiple numbered file names, from zz9911v8.vbs through zz9911v14.vbs, and the version number is also stamped into the script’s output (for example, t=v10 and done10.txt). Numbered, repeatedly revised payloads are consistent with the generate-test-revise cycles typical of agentic tooling. Microsoft analysis shows the collection script being revised and redelivered seven times in under two hours. Each revision was pushed through the planted updater backdoor and executed again on the victim devices, so the operator could change collection logic and re-run it at scale without any new intrusion step. The pace increased over time: the last three versions arrived within about 9 minutes of one another.

| **Script** | **First observed delivery on December 3, 2026 (hh:mm:ss UTC)** | **Time since previous version** |
| --- | --- | --- |
| zz9911v8.vbs | 01:34:06 | —   |
| zz9911v9.vbs | 01:47:26 | 13m 20s |
| zz9911v10.vbs | 02:14:10 | 26m 44s |
| zz9911v11.vbs | 02:26:25 | 12m 15s |
| zz9911v12.vbs | 03:00:23 | 33m 58s |
| zz9911v13.vbs | 03:08:29 | 8m 06s |
| zz9911v14.vbs | 03:17:23 | 8m 54s |

-   **Naming convention matches other ARTEX attacks.** ARTEX has been linked with high confidence to multiple attacks in recent weeks that use the zz##### naming pattern. In other ARTEX-confirmed breaches, operators have used intent-leaking names such as “zz11965_cfg”, “zz11965_perm”, “zz11965_probe”, “zz11694probe”. It is unclear if the “zz” is being added by the human operator or by the modified code in an unidentified fork of ARTEX.

Based on the above task intent naming, rapid revision loop, and zz### attribution in multiple ARTEX-driven attacks, we assess that this supply-chain attack was conducted using an AOF, potentially ARTEX-derived, though we have lower confidence in attributing the activity to a specific framework. Microsoft is sharing these observations so that defenders can recognize the pattern and hunt for related activity.

## Technical analysis

### Initial access: Payloads written by a trusted updater

On December 2, 2026, DeutzUpdateTool.exe, the updater for SerDia engine-diagnostic software, wrote malicious scripts, a launcher, a shortcut, and DLLs to customer devices.

Its endpoint used as part of the update process is hxxps://deutz-diagnose\[.\]de/Update-Server/Deutz/scripts/GetContentListWildcard.php. Our research was unable to confirm if this specific update script was compromised, but given the attacker was directly placing malicious control php scripts on this same website and using php hosted on the website as the exfiltration stage of the target, this is the likely compromised update path leveraged to get the updater tool to download and execute their malicious payloads.

### Persistence and execution through the Startup folder

The updater placed scripts, zz9911.exe, and zz9911.lnk in the all-users Startup folder, C:\\ProgramData\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\. At sign-in, Explorer launches the executable and opened the Visual Basic Script (VBScript) files with wscript.exe.

The launcher starts the sibling zz9911.ps1 in hidden, noninteractive PowerShell with ExecutionPolicy Bypass. Scripts v10 and v11 also launched a DLL helper:

“rundll32.exe” “C:\\ProgramData\\zz9911probe\\zzd64.dll”, Run

The updater also placed zz9911gpo.vbs in C:\\Windows\\SysWOW64\\GroupPolicy\\Machine\\Scripts\\Startup\\.

### Beaconing, downloaders, and script variants

Early zz9911_beacon.vbs variants send host identifiers to /zz9911b/b.php on deutz-diagnose\[.\]de or download PowerShell from /zz9911b/p.ps1 and /zz9911b/g.php. The downloaders save successful responses to %TEMP%\\zz9911.ps1 and execute.

The main December 3 zz9911_beacon.vbs variant collects files locally and saves reconnaissance output to sys.txt. Rather than downloading PowerShell code, it searches local folders for an existing zz9911.ps1 and copies it into staging. It then launches the script at the location where it was found, not the staged copy.

Seven numbered scripts, zz9911v8.vbs through zz9911v14.vbs, appeared within 1 hour and 43 minutes on December 3, with older versions continuing to arrive alongside newer ones. Their targets ranged from browser and cloud credentials to diagnostic-software and virtual private network (VPN) configuration.

### Credential and application-data collection

The scripts gather account and network information, then target these credentials and related files:

-   **Browsers:** Saved logins, session cookies, and encryption-key material.
-   **Windows:** Credential Manager and Data Protection API (DPAPI) files, service-account credential stores, and registry hives.
-   **SSH:** Private keys and configuration.
-   **Cloud and developer tools:** Amazon Web Services (AWS) and Git credentials, vault tokens, and Kubernetes, Docker, and node package manager (npm) configuration.
-   **Remote access:** PuTTY, WinSCP, FileZilla, mRemoteNG, Virtual Network Computing (VNC), Remote Desktop Protocol (RDP), AnyDesk, and TeamViewer settings.
-   **VPNs:** GlobalProtect, AnyConnect, FortiClient, OpenVPN, and Windows Remote Access Service (RAS) configuration.
-   **Email:** Thunderbird login and key files, and Outlook settings.
-   **Other potential secrets:** PowerShell history and unattended-installation files.

The scripts also target SerDia and Sontheim configuration and license files, including the updater’s global.config.xmc and local.config.xmc.

PowerShell and DLL helpers attempt browser-key recovery through Windows DPAPI. PowerShell runs in the signed-in user’s context and writes results to keys.txt; the DLLs write recovered keys to bk\_<USERNAME>.txt for v11 to upload.

![Five panels listing collection targets: browsers, Windows credential stores, developer and cloud credentials, remote-access tools, and diagnostic software files. Highlighted items were observed in telemetry.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/67536011c1d9deac.webp)

Figure 3. Collection targets in the VBScript and PowerShell components, grouped by category. The targets represent capabilities identified in the scripts, not a confirmed inventory of stolen data.

### Staging and upload

Collected files and reports are staged under C:\\ProgramData\\zz9911probe\\, usually in host- and user-specific subdirectories. Another environment-variable error in the beacon leaves literal directory names such as zz\_$COMPUTERNAME\_$USERNAME.

The scripts POST both command output and file contents to hxxps://deutz-diagnose\[.\]de/zz9911b/c.php. V10-v14 use two request formats:

-   **Text uploads:** Command output is split into plain-text chunks. Requests append?h=<host>\_<tag>\_p<part>&t=v10, with the text chunk in the body.
-   **File uploads:** File contents are Base64-encoded and split into parts. Requests append?h=<host>\_B64\_<label>\_p<part>&t=f10, with the body F|<label>|<total-base64-character-count>|<chunk>.

Chunk sizes vary by version.

![Flow diagram of the primary script's two upload routines. A text routine collects reconnaissance output and splits it into parts; a file routine copies, reads, base64-encodes, and splits files. Both send synchronous HTTPS POST requests to the configured collector without checking the server response.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0485e66db24758fe.webp)

Figure 4. Attack upload routines. The primary script is configured to split reconnaissance text and base64-encoded file contents into fragments of up to 100,000 characters and submit them through HTTPS POST requests.

## Mitigation, protection, and response recommendations

Response should address the software distribution path, affected endpoints, and any authentication material that was accessible on those endpoints.

-   **Contain affected devices and the delivery route**. Isolate devices with confirmed malicious execution using [Microsoft Defender for Endpoint](https://learn.microsoft.com/defender-endpoint/respond-machine-alerts#isolate-devices-from-the-network) or an equivalent containment control. Block or disable the affected updater until the vendor publishes verified recovery guidance, and suspend it in deployment shares, internal mirrors, and software-distribution workflows. Review devices that received the payloads even if no execution was recorded, because the scripts run at a later sign-in. Preserve the updater, payloads, process timeline, and relevant network records before remediation.
-   **Remove persistence from every launch location**. Review the all-users Startup folder, *C:\\ProgramData\\zz9911probe\\**,* and *C:\\Windows\\SysWOW64\\GroupPolicy\\Machine\\Scripts\\Startup\\**.* Validate shortcut targets and Group Policy script registrations. Do not delete legitimate Startup content solely because it shares a directory. Reinstalling or updating the diagnostic software does not remove these components.
-   **Determine exposure before closing the incident.** Identify accounts that used each affected device and the browser, remote-access, cloud, and developer secrets that were locally accessible. Review proxy logs for POST requests to the collector path; do not rely on domain contacts or *done10.txt* as evidence of data loss.
-   **Rotate and revoke from a clean administrative device**. Prioritize privileged credentials, browser-stored passwords, cloud access keys, Git credentials, SSH keys, and remote-access secrets. Revoke potentially exposed sessions and refresh tokens.
-   **Restore trust and investigate follow-on use.** Rebuild confirmed compromised endpoints or restore them from a verified clean source. Review sign-ins, cloud API activity, source-control access, and remote-access use after the exposure window. Restore the updater only from a validated release.

**Microsoft recommends the following settings to reduce the impact of this and similar threats:**

-   Turn on [cloud-delivered protection](https://learn.microsoft.com/defender-endpoint/cloud-protection-configure) and automatic sample submission in Microsoft Defender Antivirus to rapidly identify new and emerging threats.
-   Turn on [tamper protection](https://learn.microsoft.com/en-us/defender-endpoint/tamper-protection-overview) to prevent attackers from disabling security services.
-   Run [endpoint detection and response (EDR)](https://learn.microsoft.com/en-us/defender-endpoint/edr-in-block-mode) in block mode so that Microsoft Defender for Endpoint can block malicious artifacts even when another antivirus product is the primary solution.
-   Turn on [network protection](https://learn.microsoft.com/en-us/defender-endpoint/network-protection) to help prevent connections to malicious domains and URLs.
-   Enable [attack surface reduction](https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-overview) rules, including Block JavaScript or VBScript from launching downloaded executable content and Block execution of potentially obfuscated scripts. Test the rules in audit mode against legitimate diagnostic workflows before you enforce them.
-   Use [App Control for Business](https://learn.microsoft.com/windows/security/application-security/application-control/app-control-for-business/design/script-enforcement) or [AppLocker](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/applocker/applocker-overview) to restrict script and binary execution from user-writable locations such as *C:\\ProgramData* and Startup folders. App Control script enforcement applies to Windows Script Host and PowerShell, so unsigned VBScript is blocked and PowerShell runs in Constrained Language Mode.
-   Monitor updater child processes and writes to autorun locations on diagnostic and other specialized-software workstations.
-   Avoid storing passwords in browsers on shared or specialized workstations and use phishing-resistant multifactor authentication to limit the value of stolen credentials.

### Scale protection against AI-powered attacks with agentic security

[Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-overview) coordinates specialized security agents to help defenders keep pace with AI-powered attacks. Using ready-to-use playbooks directly in Microsoft Defender, security teams can assess exposure to ARTEX, investigate exploitation, and prioritize actions that reduce risk.

-   **Accelerate investigation and response.** Run the Triage alert and Investigate attack playbooks to validate alerts related to ARTEX, uncover the full scope of compromise, and identify recommended response actions. Start an investigation in Perception or directly from the incident page in Microsoft Defender.
-   **Turn threat intelligence into protection.** Run the Protect against a threat playbook using the ARTEX Activity Profile to assess exposure in your environment, propose detections, and prioritize what to fix first. Start the playbook in Perception or directly from the threat analytics report in Microsoft Defender. See how it works in [Defending against ARTEX with Microsoft Perception](https://www.microsoft.com/en-us/security/blog/2026/11/29/defending-against-artex-with-microsoft-perception/).
-   **Prioritize remediation where it matters most.** Run the Plan for posture remediation playbook to generate a prioritized remediation plan across clouds, devices, and AI, addressing the highest-risk posture gaps, including exposures targeted by threats like ARTEX.

-   **Uncover potential paths to compromise.** Run the Identify attack paths and Assess identity risks playbooks to understand how attackers could move through your Azure environment after gaining initial access and where identity exposure creates lateral movement risk.

For step-by-step guidance on running playbooks and integrating agentic security into everyday security operations, explore [Work with playbooks in Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks) and the [Perception Operations Guide](https://techcommunity.microsoft.com/blog/perception-blog/from-first-alert-to-verified-outcome-how-to-operationalize-microsoft-perception/4580424).

### Microsoft Defender XDR detections

Microsoft Defender XDR customers can refer to the following list of applicable detections. Microsoft Defender XDR coordinates detection, prevention, investigation, and response across endpoints, identities, email, and apps.

|     |     |     |
| --- | --- | --- |
| **Tactic** | **Observed activity** | **Microsoft Defender coverage** |
| Initial access | The updater and later campaign stages delivered VBScript, PowerShell, executable, and native components. Windows Script Host later ran payloads from the all-users Startup folder. | **Microsoft Defender Antivirus**  <br>– Trojan:Script/Wacatac.H!ml  <br>– Trojan:Script/Wacatac.C!ml  <br>– Trojan:VBS/CredStealer!MTB  <br>– Trojan:VBS/CredStealer.SM!MTB  <br>– Trojan:PowerShell/CredStealer.SS!MTB  <br>– Trojan:Win64/CredStealer.BA!MTB  <br>  <br>**Microsoft Defender for Endpoint**  <br>– An active ‘Wacatac’ malware was blocked  <br>– An active ‘Wacatac’ malware process was detected while executing and terminated  <br>– Possible initial access from an emerging threat |
| Persistence | Scripts and a shortcut were added to the all-users Startup folder, and a script later launched at sign-in. | **Microsoft Defender Antivirus**  <br>– Trojan:VBS/CredStealer!MTB – Trojan:PowerShell/CredStealer.SS!MTB  <br>– Trojan:Script/Wacatac.C!ml  <br>– Trojan:Script/Wacatac.H!ml  <br>  <br>**Microsoft Defender for Endpoint**  <br>– An uncommon file was created and added to startup folder (Medium) |
| Execution | *explorer.exe* launched a Startup VBScript through *wscript.exe*, which invoked campaign components and credential-discovery commands. | **Microsoft Defender Antivirus**  <br>– Trojan:VBS/CredStealer!MTB  <br>– Trojan:PowerShell/CredStealer.SS!MTB  <br>– Trojan:Script/Wacatac.C!ml  <br>– Trojan:Script/Wacatac.H!ml  <br>  <br>**Microsoft Defender for Endpoint**  <br>– Suspected script execution related to SocGholish/FakeUpdates malware |
| Execution | *wscript.exe* launched hidden PowerShell with execution-policy bypass to run the staged credential-recovery helper. | **Microsoft Defender Antivirus**  <br>– Trojan:PowerShell/CredStealer.SS!MTB  <br>  <br>**Microsoft Defender for Endpoint  <br>**– Suspicious process executed PowerShell command (Medium) |
| Credential access | The PowerShell helper performed DPAPI operations while the script chain enumerated browser and Windows credential-related data. | **Microsoft Defender for Endpoint**  <br>– Suspicious DPAPI Activity (High) |
| Command and control | HTTPS POST of text and base64 file fragments | **Microsoft Defender for Endpoint**  <br>– Command and Control behavior was blocked  <br>– Network Protection blocked a potential C2 connection |
| Multiple tactics | Defender XDR correlated process, file, registry, and network evidence across the active intrusion. | **Microsoft Defender XDR  <br>**– Potential human-operated malicious activity (High)  <br>– Compromised device (attack disruption) (High)  <br>– Compromised account conducting hands-on-keyboard attack (High) |

### Threat intelligence reports

Microsoft Defender XDR customers can use the following Threat analytics report to get the latest information on the SerDia updater supply chain attack, the credential-stealing malware it delivered, and the agentic offensive framework activity described in this blog. The report provides analyst findings, impacted assets, detection and protection status, and recommended actions to help you investigate and respond to this activity in your environment.

### Microsoft Defender XDR Threat analytics

### Advanced hunting queries

Microsoft Defender XDR customers can run the following queries to find related activity in their environments. Adjust the lookback period to available retention. Results require investigation: the updater is a legitimate application, and Startup scripts exist in many environments.

**Attack payloads**

Find payload delivery by hash or campaign path. A match indicates a file event, not execution.

```swift
let PayloadHashes = dynamic([
    "b09ff6356f3c540ab735e25eeae925b02e5ca8acc0e63ac80ab709d6f886d3fb", // zzd32.dll
    "0e178997831f78d6765ca7b4605e5902e7ffd5a23acae315513f52595eaa1470", // zzd64.dll
    "07b5af87bb962b204ee92a750e8afce32b7763d22f9d69d2121130c5798c8505", // zz9911_beacon.vbs
    "030e9c477dfd2f834e856023af6bd1d7f8485202d1d28fa17ca3ddc3151a9d51", // zz9911v9.vbs
    "b722a866140a2886bf7b4d6e4568d23d73c734146d2501fa38821b587bf5becd", // zz9911v8.vbs
    "2ef8fead7ea21cd22005c4f952f633c6cc54eac2c972420c8cf89190fc675606", // zz9911v10.vbs
    "fe7ec093fbfe3d4e5524e90a65d5cb3fe1b0ea0b74a4b3366a116275ad33eedf", // zz9911v11.vbs
    "7759df9d7d413610bbc214962fa700ebd6dc614b77920d5582da0890488de905", // zz9911v13.vbs
    "9809cdc14163c2de4ed9135aa7846d4a8dcd163ffc8a7289c5e438176069722b", // zz9911v12.vbs
    "c0ce01e3a25603c92bfff3f4f55cd9900a44c8041e3e6679f90709624698d389", // zz9911v14.vbs
    "9585ccea8cdd4782e9a54e549a7b484f5cf9f4e87bf65f9a9e66bf9834481d38", // zz9911.ps1
    "65faa114fc52ef8ebd0c789f93747e867ec035355cadb6144bbe05c472876715", // zz9911.exe
    "228a45ba3d3deab12a808e55b7d2d0d09963e822c7ff8babcfc01c8b15dd9f47", // zz9911.lnk
    "ada106ec13d0225673257fee6691bf2a0250c154453ea42a31d823bdde07b42b", // zz9911v9.vbs
    "682fc7554ee24aa375bf3acf358f47dfb81149c291b6c10cdd328153297353ea", // zz9911gpo.vbs
    "32bc2918b72ffed2c0f9e21680fbeecac3e309185d0a3e7aeed8b0020e7483b3", // zz9911.ps1
    "847945ee0357ba428a66f3f6d39caa42ae1d326a657998335fd4488de341febf", // zz9911gpo.vbs
    "83523ecf05d88e5c61ddd9851e70a0a01c81dfd7f4094adc6dbfa53d7ccdb436", // zz9911_beacon.vbs
    "1710288e724fb86719aad4cb9ff17c844151e20bc5acc3c73ad24aa42e530478" // zz9911_beacon.vbs
]);
DeviceFileEvents
| where Timestamp > ago(30d)
| where SHA256 in (PayloadHashes)
    or FolderPath contains @"\ProgramData\zz9911probe"
    or (InitiatingProcessFileName =~ "DeutzUpdateTool.exe"
        and FolderPath contains @"\Start Menu\Programs\Startup")
| project Timestamp, DeviceName, ActionType, FileName, FolderPath, SHA256,
    InitiatingProcessFileName, InitiatingProcessCommandLine
```

**Startup script execution and native helper handoff**

```sql
DeviceProcessEvents
| where Timestamp > ago(30d)
| where (FileName in~ ("wscript.exe", "cscript.exe")
        and ProcessCommandLine contains @"\Start Menu\Programs\Startup"
        and ProcessCommandLine has "zz9911")
    or (FileName =~ "rundll32.exe"
        and ProcessCommandLine has_any ("zzd32.dll", "zzd64.dll"))
    or (FileName =~ "powershell.exe"
        and InitiatingProcessFileName in~ ("wscript.exe", "cscript.exe")
        and ProcessCommandLine has "-WindowStyle Hidden"
        and ProcessCommandLine has "zz9911")
| project Timestamp, DeviceName, FileName, ProcessCommandLine,
    InitiatingProcessFileName, InitiatingProcessCommandLine
```

**Credential discovery launched from script hosts**

Surface credential and remote-access discovery commands whose process lineage leads back to Windows Script Host.

```sql
DeviceProcessEvents
| where Timestamp > ago(30d)
| where InitiatingProcessFileName in~ ("wscript.exe", "cscript.exe")
    or InitiatingProcessParentFileName in~ ("wscript.exe", "cscript.exe")
| where (FileName =~ "reg.exe"
        and ProcessCommandLine has_any ("SimonTatham", "PuTTY", "WinSCP"))
    or (FileName =~ "cmdkey.exe" and ProcessCommandLine has "/list")
    or (FileName =~ "findstr.exe"
        and ProcessCommandLine has_any ("Login Data", "Cookies", "Web Data"))
| summarize Commands = make_set(ProcessCommandLine, 20), FirstSeen = min(Timestamp)
    by DeviceName, InitiatingProcessFileName
```

**Connections to the collector**

The collector domain also serves legitimate software, so prioritize script-host and rundll32 initiators. Full URL paths may not be available in endpoint network telemetry; use proxy logs where possible.

```sql
DeviceNetworkEvents
| where Timestamp > ago(30d)
| where RemoteUrl has "deutz-diagnose.de"
| extend CollectorPath = RemoteUrl contains "/zz9911b/c.php"
| extend ScriptInitiated = InitiatingProcessFileName in~ ("wscript.exe", "cscript.exe", "rundll32.exe", "powershell.exe")
| project Timestamp, DeviceName, RemoteUrl, RemoteIP, RemotePort, CollectorPath,
    ScriptInitiated, InitiatingProcessFileName, InitiatingProcessCommandLine
| order by ScriptInitiated desc, Timestamp asc
```

**Read-only local triage**

The following PowerShell lists files in the campaign staging and Startup locations and computes their hashes without executing any discovered content. Missing files can reflect cleanup or quarantine and do not prove that a device was unaffected.

```powershell
$paths = @(
  "C:\ProgramData\zz9911probe",
  "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup",
  "C:\Windows\SysWOW64\GroupPolicy\Machine\Scripts\Startup"
)
foreach ($path in $paths) {
  if (Test-Path -LiteralPath $path) {
    Get-ChildItem -LiteralPath $path -File -Recurse -Force |
      Get-FileHash -Algorithm SHA256
  }
}
```

### MITRE ATT&CK techniques observed

**Initial Access**

-   [T1195.002 Compromise Software Supply Chain](https://attack.mitre.org/techniques/T1195/002/) | Malicious payloads delivered through the diagnostic software updater

**Execution**

-   [T1059.005 Visual Basic](https://attack.mitre.org/techniques/T1059/005/) | Windows Script Host runs the campaign VBScript files
-   [T1059.001 PowerShell](https://attack.mitre.org/techniques/T1059/001/) | Beacon launches a hidden PowerShell helper
-   [T1059.003 Windows Command Shell](https://attack.mitre.org/techniques/T1059/003/) | cmd.exe used for discovery and registry queries

**Persistence**

-   [T1547.001 Registry Run Keys / Startup Folder](https://attack.mitre.org/techniques/T1547/001/) | Scripts and a shortcut written to the all-users Startup folder and launched at sign-in

**Defense Evasion**

-   [T1218.011 System Binary Proxy Execution: Rundll32](https://attack.mitre.org/techniques/T1218/011/) | Scripts invoke campaign DLLs through rundll32

**Credential Access**

-   [T1555.003 Credentials from Password Stores: Credentials from Web Browsers](https://attack.mitre.org/techniques/T1555/003/) | Browser credential databases collected; DPAPI key recovery attempted
-   [T1555.004 Credentials from Password Stores: Windows Credential Manager](https://attack.mitre.org/techniques/T1555/004/) | Stored credentials enumerated; credential-store files targeted
-   [T1552.001 Unsecured Credentials: Credentials In Files](https://attack.mitre.org/techniques/T1552/001/) | AWS, Git, netrc, and remote-access configuration files targeted
-   [T1552.004 Unsecured Credentials: Private Keys](https://attack.mitre.org/techniques/T1552/004/) | SSH private keys and selected key files targeted

**Discovery**

-   [T1082 System Information Discovery](https://attack.mitre.org/techniques/T1082/) | whoami, ipconfig, and installed-program enumeration
-   [T1016 System Network Configuration Discovery](https://attack.mitre.org/techniques/T1016/) | whoami, ipconfig, and installed-program enumeration

**Collection**

-   [T1005 Data from Local System](https://attack.mitre.org/techniques/T1005/) | Files copied and staged locally

**Exfiltration**

-   [T1048.002 Exfiltration Over Alternative Protocol: Exfiltration Over Asymmetric Encrypted Non-C2 Protocol](https://attack.mitre.org/techniques/T1048/002/) | Configured HTTPS POST of text and base64-encoded files to a collector

## Indicators of Compromise (IOCs)

### File indicators

| **File name** | **SHA-256** | **Description** |
| --- | --- | --- |
| zzd32.dll | b09ff6356f3c540ab735e25eeae925b02e5ca8acc0e63ac80ab709d6f886d3fb | x86 browser-key recovery DLL |
| zzd64.dll | 0e178997831f78d6765ca7b4605e5902e7ffd5a23acae315513f52595eaa1470 | x64 browser-key recovery DLL |
| zz9911_beacon.vbs | 07b5af87bb962b204ee92a750e8afce32b7763d22f9d69d2121130c5798c8505 | Local collector and existing-PS1 launcher |
| zz9911v9.vbs | 030e9c477dfd2f834e856023af6bd1d7f8485202d1d28fa17ca3ddc3151a9d51 | v9 reconnaissance and file uploader |
| zz9911v8.vbs | b722a866140a2886bf7b4d6e4568d23d73c734146d2501fa38821b587bf5becd | v8 text collector and uploader |
| zz9911v10.vbs | 2ef8fead7ea21cd22005c4f952f633c6cc54eac2c972420c8cf89190fc675606 | v10 credential-file collector and uploader |
| zz9911v11.vbs | fe7ec093fbfe3d4e5524e90a65d5cb3fe1b0ea0b74a4b3366a116275ad33eedf | v11 credential and diagnostic-config collector |
| zz9911v13.vbs | 7759df9d7d413610bbc214962fa700ebd6dc614b77920d5582da0890488de905 | v13 browser and DPAPI-file collector |
| zz9911v12.vbs | 9809cdc14163c2de4ed9135aa7846d4a8dcd163ffc8a7289c5e438176069722b | v12 developer/cloud and remote-access collector |
| zz9911v14.vbs | c0ce01e3a25603c92bfff3f4f55cd9900a44c8041e3e6679f90709624698d389 | v14 VPN and network-config collector |
| zz9911.ps1 | 9585ccea8cdd4782e9a54e549a7b484f5cf9f4e87bf65f9a9e66bf9834481d38 | Local PowerShell DPAPI collector |
| zz9911.exe | 65faa114fc52ef8ebd0c789f93747e867ec035355cadb6144bbe05c472876715 | Startup launcher for sibling zz9911.ps1 |
| zz9911.lnk | 228a45ba3d3deab12a808e55b7d2d0d09963e822c7ff8babcfc01c8b15dd9f47 | Startup shortcut targeting zz9911.exe |
| zz9911v9.vbs | ada106ec13d0225673257fee6691bf2a0250c154453ea42a31d823bdde07b42b | Earlier v9 VBScript variant |
| zz9911gpo.vbs | 682fc7554ee24aa375bf3acf358f47dfb81149c291b6c10cdd328153297353ea | GPO-path hive and credential-store collector |
| zz9911.ps1 | 32bc2918b72ffed2c0f9e21680fbeecac3e309185d0a3e7aeed8b0020e7483b3 | Earlier PowerShell payload variant |
| zz9911gpo.vbs | 847945ee0357ba428a66f3f6d39caa42ae1d326a657998335fd4488de341febf | VBScript placed in the Group Policy Startup scripts directory |
| zz9911_beacon.vbs | 83523ecf05d88e5c61ddd9851e70a0a01c81dfd7f4094adc6dbfa53d7ccdb436 | Downloader requesting /zz9911b/g.php |
| zz9911_beacon.vbs | 1710288e724fb86719aad4cb9ff17c844151e20bc5acc3c73ad24aa42e530478 | Earlier zz9911_beacon.vbs variant |

### Network indicators

|     |     |
| --- | --- |
| **Indicator** | **Description** |
| hxxps://deutz-diagnose\[.\]de/zz9911b/c.php | Configured text/file collector; also receives download-error reports. |
| hxxps://deutz-diagnose\[.\]de/zz9911b/b.php | Host-identity and downloader-status reporting. |
| hxxps://deutz-diagnose\[.\]de/zz9911b/p.ps1 | PowerShell download location referenced by an early variant. |
| hxxps://deutz-diagnose\[.\]de/zz9911b/g.php | PowerShell download location referenced by another variant. |
| deutz-diagnose\[.\]de | Also hosts the legitimate update service; domain-only matches need context. |
| 85.209.49\[.\]57 | Historical serving IP; hosting context, not a standalone malicious indicator. |

### Host artifacts

|     |     |
| --- | --- |
| **Artifact** | **Description** |
| C:\\ProgramData\\zz9911probe\\ | Campaign staging and component directory |
| C:\\ProgramData\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\zz9911\* | Payloads in the all-users Startup folder (the folder itself is legitimate) |
| C:\\Windows\\SysWOW64\\GroupPolicy\\Machine\\Scripts\\Startup\\ | Observed payload placement; check contents and policy registration |
| zz\_$COMPUTERNAME\_$USERNAME | Literal staging directory name caused by a beacon coding defect |
| keys.txt, done10.txt, bk\_<user>.txt, zzd_ran.txt | Output and marker files referenced in code; presence does not prove successful collection |

#### Learn more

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

The post [Agentic offensive framework used in software supply chain attack affecting hundreds](https://www.microsoft.com/en-us/security/blog/2026/12/14/agentic-offensive-framework-used-software-supply-chain-attack-affecting-hundreds/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
