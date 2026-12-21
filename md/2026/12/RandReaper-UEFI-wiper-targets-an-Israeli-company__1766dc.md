---
title: "RandReaper: UEFI wiper targets an Israeli company"
source: https://www.eset.com/blog/en/research/randreaper-uefi-wiper-targets-israeli-company/
source_host: www.eset.com
clip_date: 2026-12-22T01:13:17+08:00
trace_id: 89232039-71c4-4a20-a0ba-de8f65afe0f7
content_hash: 01bda622b16905a364dd94aa8e7f36f985e5301f5e540a86ecb56570b4c4ca04
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43d75244-d011-81e0-a045-d21edb26fe41
ioc:
  cves: []
  cwes: []
  hashes:
    - eed5dd20ba44c51d284a76604c30a731b0907b01
    - f0900a55abbc0ceaca9954127bc3ba60309ad3c6
  domains: []
  tools: []
  techniques: []
---

In late March 2026, a construction and device manufacturing company in Israel was targeted with new UEFI data-wiping malware written in Rust. The wiper was deployed across multiple machines within the company’s network and its goal was clear: render systems inoperable. We briefly covered this activity under the code name Rusty Boots in our [Q4 2025–Q1 2026 APT Activity Report](https://www.welivesecurity.com/en/eset-research/eset-apt-activity-report-q4-2025-q1-2026/). In this blogpost, we revisit the incident and take a closer look at the activity and the inner workings of the wiper, which we named RandReaper.

At first glance, the case of the Israeli construction and manufacturing company may initially seem opportunistic; however, closer scrutiny reveals ties to the country’s security ecosystem. The targeted company is neither a major defense contractor nor a critical supplier in Israel’s defense industrial base, but it appears to provide indirect support for Israeli military operations. The available evidence suggests that this connection likely drove the targeting. In the context of Operation Epic Fury, even secondary suppliers with ties to Israel’s defense sector were probably considered legitimate targets by Iran-aligned threat actors.

While we could not attribute this activity to any known APT group, its targeting and the malware’s technical characteristics resemble those we typically observe from Iran-aligned groups that deploy destructive tooling, like wipers. Moreover, the imagery and word choice in the Hebrew messages left for the victims suggest that the operation might have been motivated, at least in part, by ideological hostility rather than solely by the objective of causing disruption.

For now, the initial vector remains unknown and it’s unclear how the attackers achieved actual execution of the RandReaper wiper, as it’s not signed and its execution would be denied by UEFI Secure Boot, which should be enabled by default on the majority of devices shipped with Windows 10 or Windows 11. We haven’t observed in our telemetry any signs of potential exploitation that would allow attackers to bypass the UEFI Secure Boot feature on the compromised systems.

> **Key points of this blogpost:**
> 
> -   ESET researchers discovered RandReaper, new UEFI data-wiping malware written in Rust.
> -   The wiper was used against a construction and device manufacturing company in Israel.
> -   We attribute this activity to the group we named Rusty Boots, as we were not able to link this activity to any known APT group.

## Rusty Boots profile

Rusty Boots is a suspected Iran-aligned threat actor we first noticed in mid-March 2026, when it targeted a construction and device manufacturing company in Israel with a bootkit-style wiper intended to render systems inert. We do not typically see Iran-aligned groups targeting pre-OS boot stages, but the form and function of the wiper do align with the malware development capabilities of Iran-aligned groups (i.e., serviceable but not without flaws).

## Technical analysis

In this section, we analyze the wiper’s components.

In March 2026, we observed a malicious UEFI wiper together with its installer, both developed in Rust, deployed across multiple machines within the network of a construction and device manufacturer in Israel. The goal of the installer is to identify the firmware type (UEFI or legacy BIOS), and then proceed to wipe drives on the compromised system in a firmware-specific way – more on both components in the sections below.

### Installer

The installer was always deployed as %userprofile%\\Desktop\\Outlook_Installer.exe, and its purpose is to determine the firmware type (UEFI or legacy BIOS) and then deploy the final wiper component accordingly. To detect the firmware type, it invokes the GetFirmwareType Windows API function.

On legacy BIOS machines, the installer tries to rewrite the physical disk accessed through \\\\.\\PhysicalDrive0 with zeros. When done, it rewrites the Master Boot Record (MBR) with a short piece of code that makes the device display the following on the screen after reboot:

Unfortunately, We have destroyed your system. You cannot do anything unless reinstalling your system!

On UEFI systems, its ultimate goal is to deploy the UEFI wiper binary, which is embedded in the installer, to the following two hardcoded locations on the EFI System Partition:

-   /EFI/Boot/bootx64.efi
-   /EFI/Microsoft/Boot/bootmgfw.efi

These files were chosen for a reason: the first (bootx64.efi) serves as a fallback bootloader for [the UEFI Boot Manager](https://uefi.org/specs/UEFI/2.10/03_Boot_Manager.html) if it cannot find any other valid boot option, and the second (bootmgfw.efi) is the typical location of [Windows Boot Manager](https://en.wikipedia.org/wiki/Windows_Boot_Manager) – the default bootloader for Windows. On Windows systems that use the default boot configuration, rewriting both of these files gives an attacker a high chance of executing the wiper during system boot (considering the scenario where UEFI Secure Boot is disabled).

However, ESET telemetry shows that the deployment paths of the UEFI wiper component on the victims’ devices were not aligned with the paths it was meant to be deployed to by the installer. The following is the list of all wiper paths observed on the victims’ devices:

-   C:\\test\\uefi_eraser.efi
-   %userprofile%\\Desktop\\uefi_eraser.efi
-   C:\\uefi_eraser.efi
-   %userprofile%\\Documents\\\_\_\_\\uefi_eraser.efi

The reason behind this inconsistency is that the installer does not seem to have worked as attackers expected, and it failed to properly deploy the UEFI wiper to the EFI System Partition (which would effectively install the wiper as a bootloader). One plausible explanation of this inconsistency is that the attackers noticed that the installer was not working and therefore copied the UEFI component to the compromised devices manually at random paths and then manually deployed them to the EFI System Partition.

As we noticed during our analysis, the root cause of this installer’s misbehavior seems to be its incorrect manipulation with Windows [handles](https://learn.microsoft.com/en-us/windows/win32/sysinfo/handles-and-objects). As a result, the installer fails to discover the EFI System Partition and skips the UEFI wiper deployment.

Then, whether the UEFI wiper is successfully deployed or not, the installer drops an image, shown in Figure 1, to %TEMP%\\received_file.png and configures it as a desktop wallpaper.

![Figure 1. Wallpaper configured by the installer](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8b9110daaf539618.jpg "Figure 1. Wallpaper configured by the installer")

Figure 1. Wallpaper configured by the installer

The Hebrew text in the wallpaper machine translates to “We do not intend to kill you. Entry to the place is forbidden until further notice”.

### UEFI wiper

The UEFI wiper’s goal is straightforward as well – rewrite all block devices on the system (storage devices implementing the [EFI_BLOCK_IO_PROTOCOL](https://uefi.org/specs/UEFI/2.10/13_Protocols_Media_Access.html?highlight=removablemedia#efi-block-io-protocol) interface), which includes all fixed and removable disk drives, with random data. To generate random data, the wiper takes advantage of the [RDRAND](https://en.wikipedia.org/wiki/RDRAND) CPU instruction. First, it checks whether the CPU supports this instruction by evaluating CPU features. It executes the CPUID instruction with EAX set to 0x01, and checks whether the RDRAND instruction is supported by testing bit 30 in ECX. If not supported, the wiper does not wipe data; if supported, it rewrites each device with random data generated using the RDRAND instruction.

During the process of rewriting data, the wiper shows a fake CHKDSK (legitimate disk check utility) message, displayed in Figure 2.

![Figure 2. Fake CHKDSK message displayed by the UEFI wiper during the wiping process](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/66f7ecb89683d53a.png "Figure 2. Fake CHKDSK message displayed by the UEFI wiper during the wiping process")

Figure 2. Fake CHKDSK message displayed by the UEFI wiper during the wiping process

When done, the wiper shows the message displayed in Figure 3 to the victim.

![Figure 3. Message displayed by the UEFI wiper component after completing disk wiping](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/24eb20eeb82e0832.png "Figure 3. Message displayed by the UEFI wiper component after completing disk wiping")

Figure 3. Message displayed by the UEFI wiper component after completing disk wiping

As shown in Figure 3, the second message, machine translated as “We Trust You”, is paired with an ASCII-art image of a pig. Linguistic artifacts in the message (such as a typo and improper word selection) indicate that the author was not a native Hebrew speaker.

## Conclusion

RandReaper shows that targeting the UEFI boot process does not necessarily require an advanced threat actor or tooling. Its implementation flaws and the fact that the Rusty Boots operators did not even test the installer properly point to a relatively unsophisticated operation, yet one that might still have achieved its destructive objective under the right circumstances.

Incidents like this are a reminder of why firmware-level security deserves the same attention we give to the operating system and applications above it. Organizations should make sure that UEFI Secure Boot is enabled wherever possible, apply firmware updates promptly, and retire hardware that no longer receives vendor support and security patches. Equally important is visibility: monitoring for unexpected changes to the boot chain and EFI System Partition can help defenders detect UEFI threats early, before a wiper or bootkit has the chance to execute. As attackers continue to probe below the operating system, treating firmware as part of the attack surface is no longer optional.

> *For any inquiries about our research published on WeLiveSecurity, please contact us at [threatintel@eset.com](mailto:threatintel@eset.com?utm_source=welivesecurity.com&utm_medium=referral&utm_campaign=autotagging&utm_content=eset-research&utm_term=en).*
> 
> *ESET Research offers private APT intelligence reports and data feeds. For any inquiries about this service, visit the [ESET Threat Intelligence](https://www.eset.com/int/business/services/threat-intelligence/?utm_source=welivesecurity.com&utm_medium=referral&utm_campaign=wls-research&utm_content=randreaper-uefi-wiper-targets-israeli-company&sfdccampaignid=7011n0000017htTAAQ) page.*

## IoCs

A comprehensive list of indicators of compromise (IoCs) and samples can be found in [our GitHub repository](https://github.com/eset/malware-ioc/tree/master/randreaper).

### Files

| **SHA‑1** | **Filename** | **Detection** | **Description** |
| --- | --- | --- | --- |
| EED5DD20BA44C51D284A76604C30A731B0907B01 | uefi_eraser.efi | EFI/Diskcoder.RandReaper.A | RandReaper – UEFI wiper. |
| F0900A55ABBC0CEACA9954127BC3BA60309AD3C6 | Outlook_Installer.exe | Win64/Diskcoder.RandReaper.A | Installer – deploys the UEFI wiper. |

## MITRE ATT&CK techniques

This table was built using [version 20](https://attack.mitre.org/resources/versions/) of the MITRE ATT&CK framework.

| **Tactic** | **ID** | **Name** | **Description** |
| --- | --- | --- | --- |
| **Stealth** | [T1542.003](https://attack.mitre.org/versions/v20/techniques/T1542/003) | Pre-OS Boot: Bootkit | On UEFI systems, the RandReaper installer attempts to replace /EFI/Boot/bootx64.efi and /EFI/Microsoft/Boot/bootmgfw.efi on the EFI System Partition with the UEFI wiper so that it executes during boot. |
| **Discovery** | [T1082](https://attack.mitre.org/versions/v20/techniques/T1082) | System Information Discovery | The installer calls GetFirmwareType to determine whether the system uses UEFI or legacy BIOS and, then selects the corresponding wiping method. The UEFI wiper also checks CPU features to determine whether RDRAND is supported. |
| [T1120](https://attack.mitre.org/versions/v20/techniques/T1120) | Peripheral Device Discovery | The RandReaper UEFI wiper identifies block devices that implement EFI_BLOCK_IO_PROTOCOL, including fixed and removable drives, before overwriting them. |
| **Impact** | [T1491.001](https://attack.mitre.org/versions/v20/techniques/T1491/001) | Defacement: Internal Defacement | The installer drops an image to %TEMP%\\received_file.png and sets it as the desktop wallpaper. The UEFI wiper displays victim-facing messages during and after wiping. |
| [T1561.001](https://attack.mitre.org/versions/v20/techniques/T1561/001) | Disk Wipe: Disk Content Wipe | The UEFI component overwrites all fixed and removable block devices with pseudorandom data generated using RDRAND. On legacy BIOS machines, the installer overwrites \\\\.\\PhysicalDrive0 with zeros. |

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/706791cfcddfe0ba.png)](https://www.eset.com/int/business/services/threat-intelligence/?utm_source=welivesecurity.com&utm_medium=referral&utm_campaign=wls-research&utm_content=randreaper-uefi-wiper-targets-israeli-company&sfdccampaignid=7011n0000017htTAAQ)
