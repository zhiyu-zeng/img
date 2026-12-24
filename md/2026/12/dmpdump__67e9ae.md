---
title: dmpdump
source: https://dmpdump.github.io/posts/Backdoor_Targeting_Afghanistan/
source_host: dmpdump.github.io
clip_date: 2026-12-24T10:44:33+08:00
trace_id: 27aa6ae3-a5d1-4f2c-af28-e0bde6c4f215
content_hash: 89a4a4f302675a216766f0cae88a80b02ca38e7cbe7080bcbe1089fd57d093fe
status: synced
tags:
  - 恶意样本
  - 威胁情报
series: null
feed_source: dmpdump·恶意软件分析
ai_summary: 该样本是一个针对阿富汗政府机构的 DLL 侧加载后门，伪装成招聘信息诱饵，并连接 C2 `185.235.137.35:9000`。
ai_summary_style: key-points:weak
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 44075244-d011-814f-aa01-fa9f493c3bde
ioc:
  cves: []
  cwes: []
  hashes:
    - a6ceacda670b88e8a8ec9ff5da6a77d9f1c896d6479b2dadb700474a8c408f80
    - d69d27a94c78889fc8694e13c122438125eb3d3e6023e0624b3137c7f982a852
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> 该样本是一个针对阿富汗政府机构的 DLL 侧加载后门，伪装成招聘信息诱饵，并连接 C2 `185.235.137.35:9000`。
> 
> - **投递方式：** 该样本于 2026-08-29 从阿富汗上传。ZIP 压缩包内包含重命名的合法程序 `ApplicationFrameHost.exe` 和恶意 DLL `dgxi.dll`；恶意 DLL 通过侧加载运行，压缩包内的诱饵文件名指向阿富汗多部门招聘信息。
> - **持久化：** 该后门会复制自身和 DLL 到 `%AppData%\Microsoft\ApplicationHost\`，并通过 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 注册表键实现开机自启。
> - **反分析：** 该逻辑位于导出函数 `DXGIDeclareAdapterRemovalSupport()` 中，使用 `CheckRemoteDebuggerPresent` 和 `OutputDebugStringA` 计时检测调试器，同时按进程名查杀 ida.exe、x64dbg.exe、windbg.exe、ollydbg.exe 等工具。
> - **诱饵切换：** 该后门会检查 `--startup` 参数；该参数不存在时，它释放 Pashto 语 PDF（阿富汗总理办公室官员名单，含薪资与电话）作为掩护；该参数存在时，它跳过释放。
> - **配置与通信：** XOR 密钥加密的配置解密后得到 C2；注册时上报 MachineGuid、机器名、系统版本和硬编码版本 `1.0.0`。
> - **指令集：** 支持 13 条指令，涵盖系统画像、列目录、分块读写文件、进程执行、列举和终止进程，以及启动、终止和交互隐藏 cmd shell 等操作；数据包带有 `0xDEADBEEF` 魔数。

On August 29, 2026, a ZIP file containing an executable named `Special Job Opportunities and Recruitment Information in Various Ministries of Afghanistan.exe` and a DLL named `dgxi.dll` was uploaded to Virus Total from Afghanistan. The executable name and the upload origin suggest the likely targeting of an Afghanistan government agency. As expected, the executable is a legitimate executable (`ApplicationFrameHost.exe`, a Windows executable), and the DLL is a malicious library that is side-loaded by the renamed executable.

[![Zip Content](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91f884fbd807c1d4.png)](https://dmpdump.github.io/assets/images/bdoorafg/zipcontent.png) *Figure 1: Zip content.*

A review of the side-loaded DLL revealed a targeted backdoor using the following C2: `185.235.137[.]35:9000`.

## Backdoor Overview

The DLL establishes persistence by making a copy of the renamed ApplicationFrameHost.exe executable using `GetModuleFileNameW` to retrieve its own path and copying itself and the accompanying DLL to `%AppData%\Microsoft\ApplicationHost\`. The executable is copied as `ApplicationHost.exe`. Persistent execution is established using the common registry run key `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`.

[![Persist2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/73e3a77e518d0882.png)](https://dmpdump.github.io/assets/images/bdoorafg/persist2.png) *Figure 2: Registry run key.*

The main backdoor logic is implemented in an exported function named `DXGIDeclareAdapterRemovalSupport()`. First, this function implements anti-debugging and anti-analysis checks:

-   It detects debuggers with `CheckRemoteDebuggerPresent()` and `OutputDebugStringA()` timing.
-   It detects the presence of common analysis tools: ida.exe, ida64.exe, x64dbg.exe, x32dbg.exe, windbg.exe, ollydbg.exe
-   It performs timing and integrity checks.

[![antia1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0f719cc591106119.png)](https://dmpdump.github.io/assets/images/bdoorafg/antia1.png) *Figure 3: Sample anti-debugging.*

[![antia2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d5f79bbd9b998560.png)](https://dmpdump.github.io/assets/images/bdoorafg/antia2.png) *Figure 4: Sample anti-analysis.*

The backdoor checks if it is being executed with the `--startup` argument. If it is not, it drops and opens an embedded decoy PDF named `Document_<4digits>.pdf` under `AppData\Roaming\`. The `--startup` argument is likely used by the malware developer to avoid dropping the PDF with each test run.

[![embedded pdf](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1bc56e0c40cfc7cc.png)](https://dmpdump.github.io/assets/images/bdoorafg/embeddedpdf.png) *Figure 5: Argument check and execution of embedded PDF.*

The embedded dropped PDF is in Pashto and is titled `ریاست الوزراء - د دفتر لوی ریاست - د مسؤلینو لست` (machine translation: Office of the Prime Minister - The Office of the Director General - List of Officials ). The PDF contains a list of individual names and their corresponding position name, salary, department, and phone number.

[![decoypdf](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed704ffaa956ffd4.png)](https://dmpdump.github.io/assets/images/bdoorafg/decoypdf.png) *Figure 6: Decoy PDF.*

The backdoor configuration is XOR encrypted with key `thisscert23$SecretKey206`. Upon decryption, we obtain the following C2 infrastructure: `185.235.137.35:9000`. This IP address is owned by HZ Hosting Ltd.

[![encryptedconfig](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4678401aa63ecef0.png)](https://dmpdump.github.io/assets/images/bdoorafg/encryptedconfig.png) *Figure 7: Encrypted configuration.*

[![ipinfo](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3c1442b0a5f9bcfc.png)](https://dmpdump.github.io/assets/images/bdoorafg/ipinfo.png) *Figure 8: Encrypted configuration.*

After decrypting the C2 configuration, the backdoor initiates a connection loop to the C2. The first connection sends a registration beacon with basic system information. The following victim machine details are sent in JSON format:

-   `clientId`: Uses the MachineGuid from HKLM\\SOFTWARE\\Microsoft\\Cryptography.
-   `machineName`: Uses `GetComputerNameA`.
-   `osVersion`: Uses `RtlGetVersion` from ntdll.dll.
-   `clientVersion`: Uses a hard-coded value of `1.0.0`, suggesting this is one of the first releases of this backdoor.

Sample registration beacon:

```json
{
    "clientId": "<MachineGuid>",
    "machineName": "<MachineName>",
    "osVersion": "Windows 10 (Build X)",
    "clientVersion": "1.0.0"
}
```

The backdoor supports the following 13 commands. The communication with the C2 is mostly in JSON format.

| Command | Action |     |
| --- | --- | --- |
| 0xA | Send system profile (cpu, memory, disks, network information, uptime) |     |
| 0x14 | Directory and drive listing |     |
| 0x16 | Read files in chunks (download victim -> C2) |     |
| 0x18 | File upload (C2-> victim) as a.tmp |     |
| 0x19 | File write |     |
| 0x1A | Finalize write, including renaming.tmp to actual extension |     |
| 0x1B | Process execution, receives path and argument. Uses “cmd.exe /c start” for non-executables |     |
| 0x1D | Delete file/directory |     |
| 0x1E | Process listing, retrieves pids, parent process pids, number of threads, working set size, and path |     |
| 0x20 | Process termination by pid (with TerminateProcess) |     |
| 0x28 | Create a shell (Spawns hidden cmd with anonymous pipes) |     |
| 0x29 | Kill the shell |     |
| 0x2A | Input to shell (raw C2 payload for cmd stdin ) |     |

All packets include the `0xDEADBEEF` magic number, protocol version, message type, and payload length. The payload is typically JSON, but some commands, like file transfer and shell commands use a mixed binary format containing a JSON header followed by raw binary data.

[![deadbeefmagiccheck](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fe96efda13238471.png)](https://dmpdump.github.io/assets/images/bdoorafg/beefcheck.png) *Figure 9: Checks for the 0xDEADBEEF magic number in the code.*

[![deadbeefinpacket](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0c873365b475c448.png)](https://dmpdump.github.io/assets/images/bdoorafg/beefpacket.png) *Figure 10: Sample magic number in a packet.*

## IOCs

-   ZIP file: `d69d27a94c78889fc8694e13c122438125eb3d3e6023e0624b3137c7f982a852`
-   dgxi.dll: `a6ceacda670b88e8a8ec9ff5da6a77d9f1c896d6479b2dadb700474a8c408f80`
-   C2: `185.235.137[.]35:9000`
