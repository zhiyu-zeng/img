---
title: "Tracking Silver Fox in Belarus: from messenger phishing to ValleyRAT"
source: https://securelist.com/tr/valleyrat-targets-belarus/122281/
source_host: securelist.com
clip_date: 2026-12-16T08:39:55+08:00
trace_id: f4226639-9e47-4b4b-9199-5efc3707c5d3
content_hash: fc46b66a1f33a4ab23671c4ddad09abb9c5633e0ef55f58d557eba3ab364c2a8
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 12
  succeeded: 12
  failed_urls: []
notion_page_id: 43875244-d011-81a4-8fa2-e72c9b2419b0
ioc:
  cves: []
  cwes: []
  hashes:
    - 1d4d2407ffc8626d8f92a164b2dec0cf
    - 29e0e4adda7ccc00f6fc83cf9724b6fa
    - 37125a078c8d418271e829ba565b1787
    - 4915b429a51317267866b530525c7003
    - 531fe193e72c03a77f2395527cab33e4
    - 6bd5ed4dd87fa4d28394fb6793aecc5a
    - 836e62f8b5a9c29611d941ded67f2967
    - 8c54d8bd1012d9cfed263b1217072cf4
    - aee0ce75a10c164ae4735a4a94ac394d
    - b260a6e08b05a00cc7b7797b6bc5fb26
    - b5da29b2c80fe13de471fc928b101831
    - bae3b3b21b3bc5d97d8ec37e2d897379
    - c49e92f2c497df4d60e9c20077a0124a
    - d33f351a4aeea5e608853d1a56661059
    - d3a2af4c2dd4d90dffe06f6464cbc42e
    - df0294c002c983e67644dd3bac81a108
  domains: []
  tools: []
  techniques: []
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/85194a73a50fe20f.jpg)

## Introduction

In October 2026, while monitoring active threat groups, we spotted a suspicious infection chain: phishing over Telegram followed by the deployment of ValleyRAT, a remote access Trojan typically linked to the Silver Fox group.

What stands out is where the victim is located. Earlier Silver Fox campaigns hit several Asian countries and Russia; this time, the victim was in Belarus.

The infection starts with a phishing message on Telegram. The message contains a ZIP archive with a malicious shortcut (LNK) file. When opened, the shortcut runs an obfuscated PowerShell command that kicks off the first stage of the infection. The initial payload then gains persistence in the compromised system and starts a multi-stage download process that ends with ValleyRAT being deployed.  
  
Interestingly, we found a similar infection chain on victim hosts in China, though we saw no Telegram phishing in those cases. This suggests the same multi-stage loading scheme may be used across regions and with different initial access vectors.

## Technical details

### Telegram phishing

Using Telegram as a delivery channel fits Silver Fox’s known TTPs. The group has previously been reported to contact victims through messaging apps such as Telegram, WeChat, QQ, and WhatsApp, and to spread malware through those same apps.

In the case we investigated, the infection began when the victim opened a malicious archive received on Telegram, named “срочный заказ на закупку.zip” (“urgent purchase order.zip”). The archive contained a malicious LNK file that, when opened, runs obfuscated PowerShell code to download and install the initial payload.

### Initial payload delivery

The PowerShell code is obfuscated with reversed strings:

[![Obfuscated PowerShell code](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5f469f952d783aec.png "valleyrat-targets-belarus1")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14143310/valleyrat-targets-belarus1.png)

Obfuscated PowerShell code

[![Deobfuscated PowerShell code](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/331ec38b462b5bb7.png "valleyrat-targets-belarus2")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14143532/valleyrat-targets-belarus2.png)

Deobfuscated PowerShell code

The code downloads the malicious archive Yonhu-55.zip from the C2 server at 82.23.246\[.\]75, extracts it to $env:APPDATA\\Adobe\\, and runs these executables:

1.  $env:APPDATA\\Adobe\\chgport.exe
2.  $env:APPDATA\\Adobe\\vmtoolsd.exe

### DLL sideloading

The archive contains many files, most of which are icons. The attackers most likely added them to complicate analysis during incident response.

[![Contents of the Yonhu-55.zip archive](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f6b8b66d8e7e42b9.png "valleyrat-targets-belarus3")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14155123/valleyrat-targets-belarus3.png)

Contents of the Yonhu-55.zip archive

The files of interest are as follows:

1.  **chgport.exe**: a legitimate signed component of Tonghuashun software (elf.exe) from Hithink RoyalFlush Information Network Co., Ltd. The attackers use it to sideload the malicious LoggerCollector.dll module.
2.  **LoggerCollector.dll** (MD5 C49E92F2C497DF4D60E9C20077A0124A): a malicious module that loads shellcode from the BBC.bin file and executes it in memory.
3.  **BBC.bin** (**PW.bin** in some cases): a file containing encrypted shellcode that loads the Silver Fox backdoor.
4.  **vmtoolsd.exe**: a legitimate VMware Tools process signed by VMware, Inc. The attackers use it to sideload the malicious gmodule-2.0.dll.
5.  **gmodule-2.0.dll** (MD5 BAE3B3B21B3BC5D97D8EC37E2D897379): a malicious module that sets up persistence for **LoggerCollector.dll** by adding chgport.exe to autorun.

### Gaining persistence

When launched, **vmtoolsd.exe**, which is vulnerable to DLL sideloading, loads the malicious **gmodule-2.0.dll**. The module’s main job is to add **chgport.exe** to autorun via the registry.

```
Registry_key: "SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
Registry_value_name: "ChgUpSvc"
Registry_value: "[current_directory]\chgport.exe"
```

The registry value name varies from sample to sample. In the example above, it’s `ChgUpSvc`.

### The malicious loader

When chgport.exe runs, it loads LoggerCollector.dll into memory. The library then loads shellcode from BBC.bin, decrypts it using XOR with the key `0x14`, and injects it into rundll32.exe through process hollowing. The file name in the LoggerCollector.dll code is obfuscated and assembled piece by piece.

[![How LoggerCollector.dll builds the BBC.bin file name](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e57a42c93a007998.png "valleyrat-targets-belarus4")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14162655/valleyrat-targets-belarus4.png)

How LoggerCollector.dll builds the BBC.bin file name

### BBC.bin shellcode

When executed, the shellcode first resolves API functions from Ntdll.dll and Ws2_32.dll by hash, then connects to 137.220.155\[.\]23 on port 8088. The shellcode has a built-in C2 configuration typical of ValleyRAT, starting with the marker `odaktomk`:

[![C2 configuration](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4a63b448699985ef.png "valleyrat-targets-belarus5")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14162748/valleyrat-targets-belarus5.png)

C2 configuration

The shellcode sends a short handshake request `32\0` to the C2 server and then downloads exactly 307,214 bytes of data. It skips the first 14 bytes, XOR-decrypts the rest with the key `0x9d`, and runs the result. Once decrypted, the data turns out to be second-stage shellcode.

[![Downloading second shellcode from the C2 server](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d2897a4b8918d597.png "valleyrat-targets-belarus6")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14162818/valleyrat-targets-belarus6.png)

Downloading second shellcode from the C2 server

### Second shellcode

The payload downloaded from the C2 server is a shellcode with an embedded PE file. The shellcode extracts and loads this PE file. In our case, the file was myABC.dll, the initial ValleyRAT module. Like the first shellcode, the second one starts by dynamically resolving API functions. It then locates the PE file stored right after its own code. The PE file’s wrapper contains the string `load`, which names the exported function to call later.

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5e39ab94742f5ae4.png "valleyrat-targets-belarus7")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163054/valleyrat-targets-belarus7.png)

The shellcode prepares the PE image for mapping into memory:

1.  Validates the PE headers
2.  Allocates a `SizeOfImage` -sized memory region with `PAGE_EXECUTE_READWRITE` permissions for the image
3.  Copies the headers and section data to the corresponding virtual addresses
4.  Loads the required system DLLs and resolves imported functions
5.  Executes TLS callbacks
6.  Calls `DllMain()`
7.  Looks up the export named `load` and returns its resolved address as `return_function`

Execution then returns to the BBC.bin shellcode, which calls the exported `load` function at the address stored in the `return_function` variable. This runs **myABC.dll**.

#### myABC.dll: the Online module of the ValleyRAT (Winos 4.0) backdoor

**myABC.dll** is ValleyRAT’s so-called [Online module](https://securelist.com/tr/silver-fox-tax-notification-campaign/120038/). Its main job is to update the C2 configuration and fetch the main ValleyRAT module, Login, from the C2 server. The Login module is stored in the following registry key, either as-is or wrapped in shellcode:

```
HKEY_CURRENT_USER\Console\0\d33f351a4aeea5e608853d1a56661059
```

myABC.dll also checks the following registry key for ValleyRAT C2 configuration data:

```
HKEY_CURRENT_USER\Console\IpDate
```

This configuration is shared by all backdoor modules and is initially saved to the registry by the Login module. If myABC.dll finds a configuration in the IpDate key, it uses it.

#### myDCB.dll: main ValleyRAT module

**myABC.dll** downloads shellcode from a remote server and runs it; the shellcode contains an executable named **myDCB.dll**. Similarly to the previous stage, the shellcode extracts myDCB.dll and loads it into memory. This is the main module of ValleyRAT, an espionage backdoor. Its capabilities match previously documented versions of ValleyRAT, with no significant differences. These include:

-   Collecting system information
-   Communicating with the C2 server
-   Updating the C2 configuration
-   Executing attacker commands
-   Downloading additional modules
-   Clearing Windows event logs: Application, Security, System
-   Restarting the current process
-   Shutting down and restarting the system
-   Taking screenshots
-   Downloading and running files from a remote server
-   Deleting Telegram, QQ and browser data
-   Collecting QQ and TIM user credentials and sending them to the C2 server
-   Bypassing UAC

Although the victim was in Belarus, we found no backdoor functions designed to collect data from region-specific services. Nor did the attackers disable the functions that collect data from QQ and TIM, services that aren’t widely used in Belarus. This suggests the attackers are using off-the-shelf malware without modifying it or tailoring it to specific regions.

[![Part of the infection chain execution graph in Kaspersky Cloud Sandbox](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f7e223a5b2faa93.png "valleyrat-targets-belarus8")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163137/valleyrat-targets-belarus8.png)

Part of the infection chain execution graph in Kaspersky Cloud Sandbox

## Attacker infrastructure

We identified the following IP addresses controlled by the attackers:

| **IP address** | **Country/territory** | **Purpose** |
| --- | --- | --- |
| 82.23.246\[.\]75 | Singapore | Initial payload delivery |
| 137.220.155\[.\]23 | Hong Kong | ValleyRAT C2 server |
| 134.122.130\[.\]202 | Japan | ValleyRAT C2 server |
| 134.122.128\[.\]145 | Japan | Initial payload delivery |

82.23.246\[.\]75 was also used to deliver the initial payload in incidents outside Belarus as shown below.

[![Investigation graph: 82.23.246\[.\]75](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163252/research_graph_ip_82_23_246_75.png "research_graph_ip_82_23_246_75")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163252/research_graph_ip_82_23_246_75.png)

Investigation graph: 82.23.246\[.\]75

Our telemetry ties 134.122.128\[.\]145 to the attack on the Belarusian organization; this address was used to deliver the initial archive as well (see below).

[![Investigation graph: 134.122.130\[.\]202](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163339/research_graph_ip_134_122_130_202.png "research_graph_ip_134_122_130_202")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163339/research_graph_ip_134_122_130_202.png)

Investigation graph: 134.122.130\[.\]202

## Conclusion

This activity is another example of ValleyRAT being deployed through a multi-stage infection chain. The chain involves Telegram phishing, launching malicious LNK files, the use of obfuscated PowerShell scripts, registry-based persistence, DLL sideloading, API resolution by hash, and manual DLL mapping in memory.

ValleyRAT is used by multiple groups, but several aspects of this particular activity match previously reported Silver Fox operations, so we attribute it to Silver Fox with medium confidence.

The choice of victim is notable. Silver Fox mainly targets Asian countries, and we have previously reported on its campaigns against Russia. This time, the target was an organization in Belarus, which may signal that the attackers’ interests are shifting toward Eastern Europe.

During the investigation, we also found a similar infection chain on victim hosts in China. It differs from the Belarus attack only in how the initial payload was delivered: we saw no signs of Telegram phishing in those incidents.

In addition, analysis of the final payload, myDCB.dll, revealed no changes which could suggest that the attackers tailor their tools to specific victims or regions. Its functionality matches previously documented versions, including collecting data from messaging apps that are popular in Asia but not widely used in Belarus. This suggests that the attackers are using off-the-shelf malware. The initial delivery mechanism, however, may vary by campaign or victim.

Even so, the observed geography of the attacks points to the attackers widening their focus. Continued monitoring of samples, variants of the multi-stage loading scheme, C2 infrastructure, and victim data will help show whether this geographic pattern reflects a broader shift in targeting.

## Detection by Kaspersky solutions

Kaspersky solutions such as [Kaspersky Next EDR Expert](https://www.kaspersky.com/next?icid=gl_sl_knext-post_sm-team_cede4e5dff54f34a) and [Kaspersky Anti Targeted Attack (KATA)](https://www.kaspersky.com/enterprise-security/anti-targeted-attack-platform?icid=gl_sl_post-kata_sm-team_839dfa6f6cbc16e1) successfully detect the malicious activity in this attack.

Persistence was achieved the classic way: by modifying the registry’s autorun keys. The attackers added the payload to HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run so it runs at every reboot or user sign-in. This activity is detected by the [autorun_keys_modification_via_registry](https://tip.kaspersky.com/landscape/hunts/edr/7c4d5526-e2bb-58e3-eef6-6ce763ed3b0c) rule.

[autorun_keys_modification_via_registry](https://tip.kaspersky.com/landscape/hunts/edr/7c4d5526-e2bb-58e3-eef6-6ce763ed3b0c)

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fa9e27398c59328a.png)](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163502/EDRscr1.png)

Injection of malicious code into a legitimate process via process hollowing is detected by analyzing code injection events. Process hollowing means starting a legitimate process in a suspended state, removing its original code from memory, and replacing it with a malicious payload before resuming execution. This technique is detected by the [unusual_code_injection_to_legitimate_process](https://tip.kaspersky.com/landscape/hunts/edr/e0da717e-6a98-a2c4-39d9-903caf90a1e4) and [rundll32_start_without_parameters](https://tip.kaspersky.com/landscape/hunts/edr/37dd97ca-af8e-8d54-6279-6ff86ea8b830) rules.

[unusual_code_injection_to_legitimate_process](https://tip.kaspersky.com/landscape/hunts/edr/e0da717e-6a98-a2c4-39d9-903caf90a1e4)

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c8a61c83925cb3c3.png)](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163534/EDRscr2.png)

  
Malicious activity in network traffic is detected by [Kaspersky Anti Targeted Attack (KATA)](https://www.kaspersky.com/enterprise-security/anti-targeted-attack-platform?icid=gl_sl_post-kata_sm-team_839dfa6f6cbc16e1). ValleyRAT backdoor activity over TCP is detected by the [Backdoor.Agent.TCP.C&C](https://tip.kaspersky.com/landscape/hunts/ndr/64590636) rule.

[![Alert on ValleyRAT communicating with its C2 server](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/05f7a8bed0f54f6e.png "valleyrat-targets-belarus13")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/14163603/valleyrat-targets-belarus13.png)

Alert on ValleyRAT communicating with its C2 server

## Indicators of compromise

More information about this threat, including analytical data on indicators of compromise, is available to [Kaspersky Threat Intelligence Portal](https://www.kaspersky.com/enterprise-security/threat-intelligence-portal) subscribers.

### File hashes

**LoggerCollector.dll  
**[c49e92f2c497df4d60e9c20077a0124a](https://opentip.kaspersky.com/c49e92f2c497df4d60e9c20077a0124a/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_b1bfb300ef0aabe4)  
[531fe193e72c03a77f2395527cab33e4](https://opentip.kaspersky.com/531fe193e72c03a77f2395527cab33e4/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_90d5e6a5b12b776c)  
[b5da29b2c80fe13de471fc928b101831](https://opentip.kaspersky.com/b5da29b2c80fe13de471fc928b101831/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_eacaba441ab8f931)  
[d3a2af4c2dd4d90dffe06f6464cbc42e](https://opentip.kaspersky.com/d3a2af4c2dd4d90dffe06f6464cbc42e/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_db3b33b8cd08435c)  
[37125a078c8d418271e829ba565b1787](https://opentip.kaspersky.com/37125a078c8d418271e829ba565b1787/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_2561e85652cf4f47)  
[aee0ce75a10c164ae4735a4a94ac394d](https://opentip.kaspersky.com/aee0ce75a10c164ae4735a4a94ac394d/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_9c33966b094e731d)**  
gmodule-2.0.dll  
**[bae3b3b21b3bc5d97d8ec37e2d897379](https://opentip.kaspersky.com/bae3b3b21b3bc5d97d8ec37e2d897379/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_b45259dfa7871590)  
[836e62f8b5a9c29611d941ded67f2967](https://opentip.kaspersky.com/836e62f8b5a9c29611d941ded67f2967/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_8f22d4608c35e914)  
[df0294c002c983e67644dd3bac81a108](https://opentip.kaspersky.com/df0294c002c983e67644dd3bac81a108/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_da63642eadc9975d)  
[8c54d8bd1012d9cfed263b1217072cf4](https://opentip.kaspersky.com/8c54d8bd1012d9cfed263b1217072cf4/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_06826912ff48c69c)  
[b260a6e08b05a00cc7b7797b6bc5fb26](https://opentip.kaspersky.com/b260a6e08b05a00cc7b7797b6bc5fb26/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_c0d2dd5314e8417d)  
[6bd5ed4dd87fa4d28394fb6793aecc5a](https://opentip.kaspersky.com/6bd5ed4dd87fa4d28394fb6793aecc5a/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_b0499592019d306e)  
[1d4d2407ffc8626d8f92a164b2dec0cf](https://opentip.kaspersky.com/1d4d2407ffc8626d8f92a164b2dec0cf/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_dc2763e62dc4d694)  
**PW.bin**  
[4915b429a51317267866b530525c7003](https://opentip.kaspersky.com/4915b429a51317267866b530525c7003/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_4d2b5ced06da4387)  
**BBC.bin**  
[29e0e4adda7ccc00f6fc83cf9724b6fa](https://opentip.kaspersky.com/29e0e4adda7ccc00f6fc83cf9724b6fa/?utm_source=SL&utm_medium=SL&utm_campaign=SL&icid=gl_sl_opentip-lnk_sm-team_3d88855723b3f1cd)

### File paths

С\\Users\\User\\AppData\\Roaming\\adobe\\  
C:\\ProgramData\\NTKeyFile.txt  
C:\\ProgramData\\KeyFile.txt

### Registry keys

\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Run\\ChgUpSvc  
\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Run\\CaSShgSUpSvcs  
HKEY_CURRENT_USER\\Console\\0\\  
HKEY_CURRENT_USER\\Console\\1\\  
HKEY_CURRENT_USER\\Console\\0\\d33f351a4aeea5e608853d1a56661059  
HKEY_CURRENT_USER\\Console\\IpDate  
HKEY_CURRENT_USER\\Console\\IpDates_info  
HKEY_CURRENT_USER\\Console\\IpDateSpecial

### Command lines

cmd.exe /c RunDll32.exe InetCpl.cpl,ClearMyTracksByProcess 255  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Local\\Microsoft\\Edge\\User Data\\Default”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Roaming\\Microsoft\\Skype for Desktop\\Local Storage”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Roaming\\Telegram Desktop\\tdata”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Local\\Tencent\\QQBrowser\\User Data\\Default”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Roaming\\Mozilla\\Firefox\\Profiles”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Local\\Google\\Chrome\\User Data”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Roaming\\SogouExplorer\\Webkit\\Default\\Cache”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Local\\360Chrome\\Chrome\\User Data\\Default”  
cmd.exe /c rmdir /s /q “%userprofile%\\AppData\\Roaming\\360se6\\User Data\\Default”
