---
title: Setting up MDE and MDI with Ludus
source: https://blog.zsec.uk/ludus-mde-mdi/
source_host: blog.zsec.uk
clip_date: 2026-12-04T17:59:54+08:00
trace_id: aeef79e9-fad9-4372-83ea-a738707e99e3
content_hash: c62ec9f833dff475d231fe4b1d9d6c2ba1efca178545c917657ba4b295a4b2c2
status: synced
tags:
  - 安全工具
  - 漏洞分析
series: null
feed_source: zsec·逆向安全
ai_summary: 用 Ludus 一键部署一套 Windows Server 2022 双机靶场，其中 DC01 作为 DC、ADCS、WEF 收集器，WKS-01 作为域成员并启用 ASR；同时把 MDE/MDI 所需的前置条件全部配齐，使你可以验证哪些攻击手法真正会被 Defender 检出。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42c75244-d011-81cf-a000-fb190390a73a
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 用 Ludus 一键部署一套 Windows Server 2022 双机靶场，其中 DC01 作为 DC、ADCS、WEF 收集器，WKS-01 作为域成员并启用 ASR；同时把 MDE/MDI 所需的前置条件全部配齐，使你可以验证哪些攻击手法真正会被 Defender 检出。
> 
> - **靶场规模：** 两台 VM 位于 VLAN 30 的 `zsec.local` 域，大小合计 8 vCPU / 12 GB 内存；DC01（.10）承担域控、`ZSEC-CA` 企业 CA、MDI 审计 GPO 与 WEF 收集器，WKS-01（.22）作为域成员，并部署 RSAT 与 17 条处于 block 模式的 ASR 规则。
> - **ADCS 陷阱矩阵：** `adcs_lab` 脚本故意造出 ESC1–ESC11 与 ESC13–ESC15 的错配（ESC12 需 HSM、ESC16 未覆盖），并加入 11 个弱口令用户与“10 次锁定”策略；必须有锁定阈值，否则密码喷洒只会产生 4625，而缺少 MDI 用来判定暴破的 4740。
> - **部署顺序：** 先 clone 仓库并 `export LUDUS_API_KEY`（SSH 下无 keyring，缺失会让 `ludus ansible role add` 静默失败），再跑 `install-roles.sh` 注册角色；改名时 `dns_rewrites` 的 FQDN 和 SPN 字符串必须手工替换，不能靠全局查找替换。
> - **mde_prereqs 定生死：** 该角色统一设遥测级别 2、拉起 DiagTrack/WinDefend/WdNisSvc、清除基础镜像残留的 `DisableAntiSpyware`、样本提交设为 `NeverSend`、开启脚本块日志与 LSA 加固，并配置 `RestrictRemoteSAM` 让 MDI 传感器能解析名称；DC01 另加 Kerberos 审计与 LDAP/DNS 诊断日志。
> - **上线与踩坑：** 两台机须装 2026 年 9 月及以后的累积更新，否则 MDI v3 传感器不激活；MDE 用 onboarding 脚本、MDI 在 portal 里对 DC01 点 Activate。作者遇到 `win_powershell` 忽略 exit code（改用 `throw`）、非 ASCII 字符经 WinRM 损坏、`Set-MDIConfiguration` 用 `echo Y` 经 `cmd.exe` 管道喂入、`wecutil cs` 返回 15080 属正常等情况。

![Setting up MDE and MDI with Ludus](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2bbb6be1bb717138.jpg)

I've written about Ludus before and I still stand by it as a great option for spinning up and down labs quickly and easily, it's a great tool that helps both red and blue teams alike to understand tooling and build firing ranges. In this instance I'm going to break down how to deploy both MDE and MDI and explain the pre-requisites required to get both working plus build out the lessons I've learnt along the way.

This post is no different from my previous ones except this time I'm going to look at how to configure a Windows domain to prepare for deploying Microsoft's Defender for Endpoint, as I dive deeper down the rabbit hole of understanding blue team technologies MDE and MDI have both been on my radar for a while but I've never taken the plunge to try and deploy it (turns out there's lots of settings you actually need as a prerequisite), while the docs are great, there's a lot of them and sometimes you just want an easy route to deploy.

## But Why?

I often want to know whether a technique gets picked up by Microsoft Defender for Endpoint (MDE) or Microsoft Defender for Identity (MDI). Getting a reliable answer means testing in an environment where the audit policy, logging and sensor prerequisites are all in place and often it makes more sense to have a lab that has everything turned up to 11 so it's in its most aggressive setting.

This post covers how to set the lab up, what each role does and how to onboard the hosts into Defender once the deploy has finished. All the code is on GitHub at [ZephrFish/ludus-defender-lab](https://github.com/ZephrFish/ludus-defender-lab?ref=blog.zsec.uk).

## Lab Overview

The range is made up of two Windows Server 2022 VMs on VLAN 30 in the `zsec.local` domain, using 8 vCPU and 12 GB of RAM between them:

| VM  | IP  | Role |
| --- | --- | --- |
| DC01 | 10.X.30.10 | Domain controller, ADCS CA, MDI audit GPOs and WEF collector |
| WKS-01 | 10.X.30.22 | Domain member, ASR rules and WEF forwarder |

## Pre-Reqs

-   A working Ludus host
-   The `win2022-server-x64-template` template built in Ludus
-   A Ludus API key
-   An M365 tenant with MDE and MDI licensing, if you want to onboard the hosts into Defender. The lab is still useful without it, as Sysmon and Windows Event Forwarding give you plenty of telemetry to work with.

## Installing the Roles

Start by cloning the repo onto the Ludus host and exporting your API key:

```bash
git clone https://github.com/ZephrFish/ludus-defender-lab.git
cd ludus-defender-lab
export LUDUS_API_KEY='<userid>.<key>'
```

The API key has to be in the environment because the system keyring isn't available over SSH. Without it, every `ludus ansible role add` fails without reporting an error, and you only notice when the deploy breaks. The install script therefore checks for the key before it does anything else.

Next, run the install script from the `roles` directory:

```bash
cd roles/
./install-roles.sh
cd ..
```

The script registers each custom role in `roles/` with Ludus and pulls the `badsectorlabs.ludus_adcs` community role from Ansible Galaxy, which builds the CA.

## Deploying the Range

Before deploying, you may want to change the default domain, hostnames and passwords. They're all listed in a reference table at the top of `zsec-mde-mdi-lab.yml`, so a find-and-replace across the file handles most of it. The exceptions are the FQDNs in `dns_rewrites` and the SPN strings, which need updating by hand. Settings shared by both hosts are in `global_role_vars`, and the DC-specific overrides are in DC01's `role_vars`, which take precedence.

Once you're happy with the config, set it and deploy:

```bash
ludus range config set -f zsec-mde-mdi-lab.yml
ludus range deploy
```

When I push updates to the roles, you can pick them up without rebuilding the VMs. Run the install script with `--update`, which force-reinstalls every role, and then re-run only the user-defined roles:

```bash
cd roles/
./install-roles.sh --update
ludus range deploy --tags user-defined-roles
```

## What Each Role Does

The roles run in the order they appear in the YAML. On DC01 that's `ludus_adcs`, `adcs_lab`, `ad_population`, `smb_shares`, `enable_mdi_gpo`, `sysmon`, `wef` and `mde_prereqs`. On WKS01 it's `rsat`, `smb_shares`, `sysmon`, `wef`, `enable_asr` and `mde_prereqs`.

### ADCS (DC01)

The `badsectorlabs.ludus_adcs` role installs an Enterprise CA called `ZSEC-CA`. The `adcs_lab` role then runs `deploy-adcs-esc-lab.ps1`, a script taken from my course, which misconfigures the CA to cover most of the known ESC paths:

| ESC | Configuration |
| --- | --- |
| ESC1 | `ESC1-VulnTemplate`, where the enrollee supplies the SAN and Domain Users can enroll |
| ESC2 | `ESC2-AnyPurpose` and `ESC2-NoEKU` templates |
| ESC3 | `ESC3-EnrollmentAgent` and `ESC3-TargetTemplate` |
| ESC4 | `ESC4-WritableTemplate`, which Domain Users have GenericWrite over |
| ESC5 | GenericWrite for `svc_backup` on the Certificate Templates container |
| ESC6 | `EDITF_ATTRIBUTESUBJECTALTNAME2` enabled on the CA |
| ESC7 | ManageCA rights for `svc_backup` |
| ESC8 | Web Enrollment at `/certsrv` with NTLM authentication |
| ESC9 | `StrongCertificateBindingEnforcement` set to 0 on the DC |
| ESC10 | `CertificateMappingMethods` set to `0x1F` |
| ESC11 | `IF_ENFORCEENCRYPTICERTREQUEST` disabled |
| ESC13 | An issuance policy linked to Domain Admins |
| ESC14 | A weak `altSecurityIdentities` mapping on `jsmith` |
| ESC15 | `ESC15-SchemaV1`, a schema version 1 template |

The script doesn't configure ESC12, because it needs a hardware security module, and it doesn't cover ESC16 yet.

The `ad_population` role creates the Staff (with IT, Finance and HR beneath it), Service Accounts, Servers and Workstations OUs, along with the IT-Admins, Server-Operators, Backup-Operators and MDI-Excluded groups. It adds eleven standard users with weak passwords as documented in the repo.

The role also sets a lockout policy of 10 attempts with a 30-minute lockout. Without it, a password spray only generates event 4625; with a threshold in place, you also get event 4740, which is one of the signals MDI uses to detect brute force. These are lab credentials, so change them if the range is going anywhere that isn't isolated.

### SMB Shares (DC01, WKS01)

The `smb_shares` role creates the IT, HR, Finance, Security, Backups, Deploy and Honeypot shares. Each department share gets permissions that roughly match its name. The IT and Backups shares contain planted lures for share-crawling tools such as Snaffler to find, including an `admin-notes.txt` with an old domain admin password, a deployment script containing a connection string and some backup scripts. The Honeypot share is readable by everyone and has file system auditing enabled, so any access to it is logged.

### MDI Audit GPOs (DC01)

The `enable_mdi_gpo` role installs Microsoft's `DefenderForIdentity` PowerShell module, using the copy bundled in the role if it's present and PSGallery if it isn't. It then runs `Set-MDIConfiguration -Mode Domain -Configuration All`, which creates the GPOs for domain object auditing, NTLM auditing and the advanced audit policy that MDI needs on a DC.

### Sysmon (DC01, WKS01)

The `sysmon` role downloads Sysmon from Sysinternals and installs it with a config focused on attacker activity rather than full coverage. The config covers LSASS access, default C2 named pipes, persistence registry keys, suspicious DLL loads, file drops into staging paths and known vulnerable drivers. It filters out Windows Update and other system noise, so the useful events are easier to find.

### Windows Event Forwarding (DC01, WKS01)

The `wef` role sets DC01 up as a collector with a 500 MB `ForwardedEvents` log and a subscription called `ZSec-MDI-Events`. The subscription uses minimum latency mode, so events arrive in about 30 seconds, which helps when you run something and want to see the result straight away. WKS01 forwards its Security, Sysmon, PowerShell, Defender, WMI, Task Scheduler, BITS, RDP, CAPI2 and NTLM events to DC01.

### RSAT and ASR (WKS01)

The `rsat` role installs the Remote Server Administration Tools so the AD and GroupPolicy PowerShell modules are available on the workstation. The `enable_asr` role turns on 17 Attack Surface Reduction rules in block mode. These include the rules for LSASS credential theft, process creation from PSExec and WMI, Office child processes and webshell creation.

### MDE Prerequisites (DC01, WKS01)

The `mde_prereqs` role is the largest in the repo. It covers the settings that commonly cause MDE or MDI onboarding to fail and turns logging up as far as is practical. On both hosts it:

-   Sets telemetry to level 2
-   Makes sure DiagTrack, WinDefend and WdNisSvc are running
-   Removes any `DisableAntiSpyware` policy left over from the base image
-   Enables cloud, network and PUA protection
-   Puts Controlled Folder Access into audit mode
-   Sets sample submission to `NeverSend`, so tooling isn't uploaded to Microsoft
-   Configures the advanced audit policy, including process command lines
-   Enlarges the event logs and enables the operational channels that are off by default
-   Turns on PowerShell script block logging, module logging and transcription
-   Applies LSA hardening
-   Sets `RestrictRemoteSAM` so the MDI sensor can resolve names
-   Turns on firewall logging

DC01 also gets a high-performance power plan, NTLM auditing, ADCS CA auditing, Kerberos auditing, LDAP diagnostic logging and DNS diagnostic logging.

## Onboarding MDE and MDI

MDE and MDI aren't installed automatically, as they're tied to your own tenant, so onboarding is a manual step in [security.microsoft.com](https://security.microsoft.com/?ref=blog.zsec.uk) once the deploy has finished:

1.  Install the September 2026 cumulative update or later on both VMs. The MDI v3 sensor won't activate without it.
2.  For MDE, go to Endpoints > Device management > Onboarding > Windows Server 2022, download the onboarding script and run it on both DC01 and WKS01.
3.  For MDI, go to Settings > Identities > Sensors, select DC01 and click Activate. The v3 sensor is part of MDE, so there's no separate installer. The first activation can take up to an hour to show as running.
4.  Add `svc_mdi` under Settings > Identities > Manage action accounts. This enables automated response actions such as disabling a user or forcing a password reset.
5.  Tag `svc_honey` as a honeytoken under Settings > Identities > Entity tags > Honeytoken. Any authentication as that account then raises an alert.

Onboarding takes a while, so I'd take a snapshot once it's finished. You can then revert to an onboarded state after a test without repeating it:

```bash
ludus range snapshot create --name post-onboarding
```

Both VMs have `block_internet` set to false in the config. Leave it that way, as MDE and MDI need cloud connectivity to work.

## Verifying the Lab

To check everything has applied, run the following on DC01:

```powershell
Get-Service Sysmon64
wecutil gs ZSec-MDI-Events
Get-GPO -All | Where-Object { $_.DisplayName -like 'MDI*' }
auditpol /get /category:* | Select-String "Success and Failure"
Get-MpComputerStatus | Select AntivirusEnabled, RealTimeProtectionEnabled
Get-Service SenseIdentity, Sense
```

Once onboarding has finished, the last command should show both the Sense and SenseIdentity services running. Events from WKS01 should also start showing up in the `ForwardedEvents` log on DC01.

## Troubleshooting

While building this, I ran into several problems that are worth knowing about if you're writing your own Windows roles for Ludus:

-   **`win_powershell` ignores exit codes.** It only fails when PowerShell throws an exception, so a script that runs `exit 1` is treated as a success. The scripts in the repo use `throw` instead.
-   **Non-ASCII characters break scripts over WinRM.** Characters such as em-dashes in comments get corrupted in transfer, and PowerShell then fails to parse the script.
-   **Sysmon returns exit code 87 in two situations.** One is an invalid config, such as one that includes `ServiceStateChange`. The other is a half-finished previous install, so the role runs `Sysmon64 -u force` before installing.
-   **`wecutil cs` returns 15080 on a new collector.** This means the subscription was saved but no forwarders have connected yet. The role checks with `wecutil gs` instead of relying on the exit code.
-   **`Set-MDIConfiguration` hangs over WinRM.** It asks for confirmation with `Read-Host`, which can't work in a non-interactive session, so the role pipes `echo Y` into it through `cmd.exe`.

## Conclusion

With the lab running, I work through a set of techniques and check what Sysmon, the Windows event logs, MDE and MDI each picked up. Examples include Kerberoasting `svc_sql`, roasting `svc_legacy`, crawling the shares, abusing the ESC templates and authenticating as the honeytoken. Anything that shows up in the raw logs but doesn't raise an alert in Defender is a good candidate for a custom detection.

The `enable_asr` and `enable_mdi_gpo` roles are based on [curi0usJack's Ludus-MDE-MDI-Roles](https://github.com/curi0usJack/Ludus-MDE-MDI-Roles?ref=blog.zsec.uk), the CA is built by Bad Sector Labs' `ludus_adcs` role, and the ADCS ESC setup comes from [my course](https://lms.zsec.red/?ref=blog.zsec.uk). Thanks for reading.
