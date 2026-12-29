---
title: PaladinLoader
source: https://research.openanalysis.net/paladinloader/rat/golang/gcleaner/2026/12/29/paladinloader.html
source_host: research.openanalysis.net
clip_date: 2026-12-30T02:53:18+08:00
trace_id: 4649939a-fb2d-49be-8f00-48c6bc38096e
content_hash: b9b086084cc16f23128f398b206a338faf13d07c2e14f63b0873a6888c32151b
status: synced
tags: []
series: null
feed_source: OALabs·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-8119-b7c8-c3611a2f77b3
ioc:
  cves: []
  cwes: []
  hashes:
    - 125c3ae75897d8b4ded822fc3d015cfb8a5de67ce4df43907fb224f11c2c894f
    - 23e3a0f706ec8004b7fde103ff593f96850dfe09350329250bba62e1b3cae474
    - 27a6b5904e791900fc3cf736a7ecd0fc9c17a6a2d61d8768a0e58b931fb5cba3
    - 373f18e14473eb7b1851eb5107af10898c1bf84c969cffa6cf9e87d31824a84a
    - 42f0d0c7223f6655e0eb92645696e42b0979e5d1
    - 57a006595189f5444babeeda1e9bd91ea1a541c7
    - 66e795e65287d355320e70b293d557c54bbc4419
    - 6a47ec2760e8984be11038e2ef76224215c839a11468a7dae459049eac7d94e1
    - b0c25d42a6ac2e88914408e3e27c79594d9d69ea01b4f2403fc50358d6fb31d3
    - b4984a46a1d9a20535c7acee15a7f1b4bcb9803457baa630dff6c11fc2206cf8
    - ddaf9f4664713b272f78f1d9adc97e0600dd054a04976ae8bcf92081670773cf
    - e63e329a9920c716efd9da1c1baf14b1934b976eb14ecb38d89553f811482df4
  domains:
    - rainmeter.icu
  tools: []
  techniques: []
---

## Overview

PaladinLoader is a remote access trojan (RAT) written in Go. It installs itself as a fake VPN product, gives the operator a shell and file access, and can run almost any type of payload. Some builds have no C2 address in the file and read it from a smart contract instead. We found no public reporting on it as of 2026-12-29.

This post is based on static analysis of eight builds. We did not contact the C2 or query the contracts.

### Name

PaladinLoader is our working name. It comes from the default encryption key in six of the eight builds, which starts with `paladin-loader-secret-key`. The builds do not contain a product name, but the developer's Go module names are still in the files:

| Module | Builds |
| --- | --- |
| `bytecode-agent` | Three, one of them 32-bit |
| `runtimesvc` | Five, all with a watchdog DLL added |

The two modules share most of their code. We think `bytecode-agent` is the older one because it has fewer functions and no watchdog DLL. Both still use the name `ByteCodeSvc` in their persistence code.

## Samples

| SHA256 | Module | Tag | C2 source | Seen by LIA |
| --- | --- | --- | --- | --- |
| `373f18e14473eb7b1851eb5107af10898c1bf84c969cffa6cf9e87d31824a84a` | `runtimesvc` | `windreaper81` | In the file | [2026-12-29](https://loaderinsight.agency/?p=payload_view&hash=373f18e14473eb7b1851eb5107af10898c1bf84c969cffa6cf9e87d31824a84a) |
| `b0c25d42a6ac2e88914408e3e27c79594d9d69ea01b4f2403fc50358d6fb31d3` | `runtimesvc` | `windreaper81` | In the file | [2026-12-28](https://loaderinsight.agency/?p=payload_view&hash=b0c25d42a6ac2e88914408e3e27c79594d9d69ea01b4f2403fc50358d6fb31d3) |
| `e63e329a9920c716efd9da1c1baf14b1934b976eb14ecb38d89553f811482df4` | `runtimesvc` | `windreaper81` | In the file | [2026-12-25](https://loaderinsight.agency/?p=payload_view&hash=e63e329a9920c716efd9da1c1baf14b1934b976eb14ecb38d89553f811482df4) |
| `ddaf9f4664713b272f78f1d9adc97e0600dd054a04976ae8bcf92081670773cf` | `runtimesvc` | `corp` | Base contract |     |
| `6a47ec2760e8984be11038e2ef76224215c839a11468a7dae459049eac7d94e1` | `runtimesvc` | `bc` | Base contract |     |
| `23e3a0f706ec8004b7fde103ff593f96850dfe09350329250bba62e1b3cae474` | `bytecode-agent` | none | Polygon contract | [2026-11-16](https://loaderinsight.agency/?p=payload_view&hash=23e3a0f706ec8004b7fde103ff593f96850dfe09350329250bba62e1b3cae474) |
| `125c3ae75897d8b4ded822fc3d015cfb8a5de67ce4df43907fb224f11c2c894f` | `bytecode-agent` | `zzer` | BSC testnet contract |     |
| `27a6b5904e791900fc3cf736a7ecd0fc9c17a6a2d61d8768a0e58b931fb5cba3` | `bytecode-agent` (32-bit) | `muerta` | BSC testnet contract |

Each `runtimesvc` build carries a watchdog DLL. The one in the first sample is `b4984a46a1d9a20535c7acee15a7f1b4bcb9803457baa630dff6c11fc2206cf8`.

## Analysis

### Delivery

Intelligence from our partners at the [Loader Insight Agency](https://loaderinsight.agency/) (LIA) shows that the three `windreaper81` builds were delivered by [GCleaner](https://loaderinsight.agency/?p=gcleaner) between 2026-12-25 and 2026-12-29, all from the same URL. The Polygon build was delivered by ErrTraffic on 2026-11-16. Each date in the Samples table links to the LIA record for that build.

### Configuration

The config is stored in plain text. The Go type data in the file also includes the developer's names for the fields:

| Field | Value in the first sample |
| --- | --- |
| `ServerURLs` | `wss://rainmeter[.]icu` |
| `Tag` | `windreaper81` |
| `BeaconMin`, `BeaconMax` | `10`, `12` |
| `InstallDisplayName` | `Srv VPN` |
| `InstallServiceName` | `SrvVPNSvc` |
| `InstallPublisher` | `Srv Software` |
| `InstallVersion` | `6.0.17767.332` |

The server, tag and contract can also be set with environment variables such as `SL_SERVER`, `SL_TAG` and `SL_BLOCKCHAIN_CONTRACT`.

Other strings, such as the mutex and the scheduled task name, are XORed with a key that goes up by one for each byte:

```
def decrypt(data, key):
    return bytes(c ^ ((key + i + 1) & 0xff) for i, c in enumerate(data))
```

### C2

The bot connects to its C2 over a WebSocket at `/ws/tunnel`. It registers with the hostname, Windows version, antivirus products and external IP address, then waits for tasks.

Five of the eight builds carry a contract address and a public RPC server. The bot sends an `eth_call` to the contract and adds the address it gets back to the front of its server list. The operator can move the C2 by updating the contract. Two of these builds have an empty server list, and the other three only list `127.0.0.1:3001`, which looks like a developer default. The `windreaper81` builds were compiled without contract support.

### Commands

| Commands | Action |
| --- | --- |
| `execute_command`, `powershell` | Run a command and return the output |
| `payload_run` | Runs an EXE, DLL, MSI, ZIP, PowerShell, VBS or batch file |
| `inject` | Runs shellcode in another process (`runtimesvc` builds can also inject a DLL) |
| `memload` | Loads a PE into the bot's own process (`runtimesvc` builds) |
| `ls`, `cat`, `cp`, `mv`, `rm`, `upload`, `download` | File access |
| `ps`, `kill`, `netstat`, `portscan`, `system_info` | Process, network and system information |
| `screenshot` | Takes a screenshot |
| `impersonate` | Takes the token of another process |
| `crypto_scan` | Lists application data folders and browser extension IDs, which shows the operator which wallets are installed |
| `proxy_backconnect` | Downloads a proxy program from the C2 and starts it (`runtimesvc` builds) |
| `persist`, `unpersist` | Add or remove persistence |
| `replace_bot`, `self_destruct` | Replace or remove the bot |

### Persistence

The build config picks from a long list of methods: a service, scheduled tasks, a Run key, the Startup folder, a WMI event subscription, `UserInitMprLogonScript`, the Winlogon `Shell` value and a hijacked TypeLib key that runs a scriptlet. The operator can add more with `persist`.

The bot also adds an uninstall entry with the fake product name, publisher and version, so it shows up as an installed program.

### Watchdog DLL

The `runtimesvc` builds drop a small DLL and start it with `rundll32.exe`. It injects itself into another process, restarts the bot if it stops, and restores the bot's file from a backup if it is deleted. Remove the DLL's persistence as well as the bot's, or the bot comes back.

### Evasion

When a tool such as Task Manager, Process Explorer, Process Monitor, x64dbg or IDA is running, the bot goes dormant. It keeps sending heartbeats but does nothing else until the tool is closed. The two BSC testnet builds do not have this feature.

## IOCs

### Network

| Indicator | Notes |
| --- | --- |
| `rainmeter[.]icu` | C2 of the `windreaper81` builds, `wss://<C2>/ws/tunnel` |
| `/api/proxy/agent-bin` | Proxy download path on the C2 |
| `X-Agent-Key` | HTTP header on file transfers |
| `109.238.86[.]13/service` | GCleaner payload URL |
| `0x57a006595189f5444bAbEeda1E9BD91EA1A541C7` | C2 contract on Base |
| `0x42F0d0C7223f6655e0eB92645696e42B0979e5d1` | C2 contract on Polygon |
| `0x66e795e65287D355320e70B293D557c54Bbc4419` | C2 contract on the BSC testnet |

### Host

These names change with each build. The first five rows are from the first sample.

| Artefact | Value |
| --- | --- |
| Service | `SrvVPNSvc` |
| Scheduled task | `SrvVPNUpdateCore` |
| Mutex | `Local\SrvVPNTunnel`, `Global\SrvVPNTunnel` |
| Config file | `SrvVPN.conf` |
| WMI subscription | `DSMEventFilter`, `DSMEventConsumer` |
| Services in other builds | `IronGateSvc`, `VaultConnectSvc`, `NetShieldSvc` |
| Fake products in other builds | `IronGate Connect`, `VaultConnect VPN Client`, `NetShield Connect` |
| TypeLib key (all builds) | `Software\Classes\TypeLib\{EAB22AC0-30C1-11CF-A7EB-0000C05BAE0B}\1.1\0` |
| Temporary file prefixes (all builds) | `sl-swap-`, `sl-arc-` |
