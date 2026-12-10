---
title: "PHANTOMPULSE revisited: a new resolver and persistent PowerShell"
source: https://www.elastic.co/security-labs/threat-command/phantompulse-blockchain-c2-powershell
source_host: www.elastic.co
clip_date: 2026-12-11T02:51:40+08:00
trace_id: d02a3e66-2474-4531-8435-5729bb0e367f
content_hash: d7da2d5320ecf091534c2712469d53044b2277ae2ad07c9791852c67cd2c14fd
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43275244-d011-8168-9a06-daa43820da17
ioc:
  cves: []
  cwes: []
  hashes:
    - 094394f8e27f01e1ce08c1cb098ebf6d4f0b13342a1b04d01feb7c50ea7d0bdf
    - 1d9f89f590f68f12126c1196ed5520c1bf40eb2631392497a55d109e3cec32ed
    - 2ba84f218b65b2f15a8514c0b2ac530f490576d3f083139bf4267c150facf002
    - 371423aa899b5a97f88c983a297b5efb458901c640b0cb36b5cee0e16ccb5cfb
    - 5003bee99a8ec49f08758a638b547012586cdf3fc19d051898c7c99ea5f231d8
    - 6c1aa12ef380696cbe120249c81f8693f0ba94158b348de81db6c6ca4a670d9b
    - 6dcf6401113111e7b4991efbcbb1735f5abe84a7ea2b866ccda10daf80f86820
    - b18eca22c43a34021d885c63340e81f4d5a6a68e
    - eac6b7292ee5745bf5c184bca2f8764e
  domains:
    - fddddee32.com
    - panel.fefea22134.net
    - sergifdhs.com
  tools: []
  techniques: []
---

PHANTOMPULSE's operators read our research and patched the weakness that it exposed. Our earlier research posts covered [delivery through abused Obsidian plugins](https://www.elastic.co/security-labs/threat-command/phantom-in-the-vault) and [a blockchain command-and-control (C2) mechanism](https://www.elastic.co/security-labs/threat-command/blockchain-c2-phantompulse-rat-sinkhole). The second research post showed a resolver that anyone could redirect with a single transaction. The updated resolver still reads its C2 URL from Ethereum, Base, and Optimism, but the fixed `0x580c` prefix that hunting relied on is gone, and the key now comes from a 32-byte secret that the wallet address alone won’t reproduce. PowerShell runs inside the implant's own process, so `powershell.exe` never appears in the process tree. We also recovered the loader that decrypts and maps the payload.

## Key takeaways

-   The updated implant derives a decoding key from an embedded secret and its configured wallet address and then uses a 16-byte nonce from the transaction input to recover the C2 URL.
    
-   The updated resolver requires the extracted sender address to match its configured wallet, so the previous sinkhole no longer works.
    
-   Three new commands provide a persistent PowerShell runspace inside the hosting process, with a helper dynamic link library (DLL) and output files written to disk.
    

## What changed in the updated PHANTOMPULSE implant

The updated sample keeps PHANTOMPULSE's existing command set and adds PowerShell support. The developers also changed how the implant decodes C2 data from blockchain transactions and added a sender-address check.

During continued infrastructure tracking, we observed suspected PHANTOMPULSE management dashboards being put online and taken down shortly afterward. These portals may provide an operator interface for the malware, although their exact role remains unconfirmed.

## How PHANTOMPULSE finds its C2 on the blockchain

PHANTOMPULSE retrieves transactions for its configured wallet through [Blockscout's APIs](https://docs.blockscout.com/) and decodes a C2 URL from the transaction input. The implant uses this URL for command traffic, with an embedded URL as a fallback.

The analyzed sample's embedded fallback is `hxxps://fddddee32[.]com`; the earlier sample used `hxxps://panel.fefea22134[.]net`.

### Decoding the C2 URL from Blockscout transactions

The resolver retains Blockscout providers for Ethereum, Base, and Optimism, but it replaces the earlier `account/txlist` API with GET requests to the following endpoints:

-   **Ethereum:** `https://eth.blockscout.com/api/v2/addresses/<wallet>/transactions`
    
-   **Base:** `https://base.blockscout.com/api/v2/addresses/<wallet>/transactions`
    
-   **Optimism:** `https://optimism.blockscout.com/api/v2/addresses/<wallet>/transactions`
    

The `<wallet>` value comes from the implant's configuration. The sample analyzed here uses:

0xB18ECA22C43a34021d885c63340e81f4d5a6a68e

The earlier sample decoded the transaction input by applying repeating XOR with the wallet's ASCII bytes. In the updated resolver, the wallet is only one part of the key derivation. The other is this 32-byte secret, recovered from the encoded configuration:

6c1aa12ef380696cbe120249c81f8693f0ba94158b348de81db6c6ca4a670d9b

The resolver uses the secret as the HMAC-SHA256 key and the configured wallet's ASCII bytes as the message, producing:

094394f8e27f01e1ce08c1cb098ebf6d4f0b13342a1b04d01feb7c50ea7d0bdf

Key derivation uses the wallet string exactly as stored, including capitalization. Lowercasing this address changes the key, even though the sender-address check itself ignores case.

After hex-decoding the transaction input, the resolver takes the first 16 bytes as a nonce and treats the rest as ciphertext. The following pseudocode shows how it generates the XOR stream:

K = HMAC_SHA256(key=embedded_secret, message=configured_wallet_ascii) N = decoded_input\[0:16\] C = decoded_input\[16:\] state = 0 for byte in N || K: state = (1103515245 \* state + byte) mod 2^32 for i in range(length(C)): state = (1103515245 \* state + N\[i mod 16\] + K\[i mod 32\]) mod 2^32 plaintext\[i\] = C\[i\] XOR ((state >> 16) AND 0xff)

The resolver accepts at most 511 decoded input bytes, including the nonce, and checks whether the resulting plaintext starts with `http`. HMAC derives the stream key; the input carries no ciphertext authentication tag:

![PHANTOMPULSE resolver decompiled: HMAC-SHA256 key derivation and XOR stream decoding the blockchain C2 URL](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3d71a222acd64f86.png)

## The sender address check that closes the sinkhole

The earlier resolver allowed a third party to redirect C2 by sending a transaction to the configured wallet. The updated resolver adds a sender-address check before decoding the transaction input. If the extracted sender address doesn’t match the configured wallet, the resolver skips that response and tries the next provider.

To perform the check, the resolver searches the response text for `from` and copies the address. It handles an optional `0x` prefix and compares the hexadecimal characters against the configured wallet, case-insensitively.

After checking the sender, the resolver reads the input field and decodes its contents to recover the C2 URL:

![PHANTOMPULSE sender address check comparing the transaction sender against the configured wallet, case-insensitively](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fb0cf6e9f8b22e56.png)

## Recovering C2 addresses and why the fixed-prefix hunt fails

With this configuration, we decoded two Ethereum transactions sent from the configured wallet to itself:

**Transaction time, UTC**

**Decoded URL**

**Transaction**

18 June 2026, 02:51:59

`hxxps://fddddee32[.]com`

[0x5003bee99a8ec49f08758a638b547012586cdf3fc19d051898c7c99ea5f231d8](https://eth.blockscout.com/tx/0x5003bee99a8ec49f08758a638b547012586cdf3fc19d051898c7c99ea5f231d8)

28 July 2026, 17:49:23

`hxxps://sergifdhs[.]com`

[0x371423aa899b5a97f88c983a297b5efb458901c640b0cb36b5cee0e16ccb5cfb](https://eth.blockscout.com/tx/0x371423aa899b5a97f88c983a297b5efb458901c640b0cb36b5cee0e16ccb5cfb)

The July input separates into the following nonce and ciphertext:

Nonce: eac6b7292ee5745bf5c184bca2f8764e Ciphertext: a99ac40e67fc097f09031276d231a2aa8d52f57645 Plaintext: hxxps://sergifdhs\[.\]com

The old transaction hunt relied on a fixed `0x580c` prefix, produced by XORing the start of the URL, `ht`, with the start of the wallet string, `0x`. The input now begins with a nonce, and the ciphertext depends on both that nonce and the derived key. The old hunting technique no longer applies to this implementation.

## How PSBridge runs PowerShell without powershell.exe

The updated implant can keep a PowerShell session open across commands. It does this through PSBridge, an embedded.NET DLL that uses `System.Management.Automation` inside the hosting process. Three new commands control the helper:

**Command**

**Role**

`ps_start`

Initialize the CLR-hosted bridge and open a PowerShell runspace

`ps_exec`

Submit a script to the runspace and post captured output through the command-result endpoint

`ps_stop`

Attempt to stop the invocation, close the runspace, and remove the helper DLL

To start the helper, the native implant writes it to `%TEMP%\psb_<uppercase-hex>.dll` and invokes it through the.NET Common Language Runtime (CLR).

### How PSBridge keeps a PowerShell runspace open

`Init` opens a static `Runspace` that holds the PowerShell session state. Each `Exec` call creates a `PowerShell` object attached to it and runs the script. It then disposes of that object. The runspace remains open for the next command.

PHANTOMPULSE passes PSBridge a single string containing the output file path and timeout, as well as the PowerShell script, separated by `|` characters:

<output-file-path>|<timeout-ms>|<script>

PSBridge splits the argument at the first two pipe characters, preserving any pipes in the script. It invokes the script asynchronously and collects the output. Plus, it appends `[ERRORS]` and `[WARNINGS]` sections when those streams contain records. The helper then writes the text to the supplied file.

The native host reads `psb_<hex>.out` and posts up to 240 KiB through the command-result endpoint. The 30-second timeout applies to the asynchronous wait; stopping the invocation and writing its output can extend the total time.

PSBridge doesn’t need to launch `powershell.exe`, so its DLL and output-file activity are useful host artifacts for this command path. PHANTOMPULSE attempts to delete each output file after reading it, so these files will be short-lived. The `ps_stop` command tries to close the PowerShell session and remove the helper DLL.

## The loader that decrypts and maps the PHANTOMPULSE payload

We also identified a loader for PHANTOMPULSE with SHA-256 `6dcf6401113111e7b4991efbcbb1735f5abe84a7ea2b866ccda10daf80f86820`.

Before unpacking PHANTOMPULSE, the loader checks for an attached debugger and requires at least two processors. Several additional checks look for virtualization and analysis tools. These contribute to a score, and the loader stops when that score exceeds three.

### Anti-analysis and virtualization checks

The virtualization checks inspect driver files and loaded drivers. The file checks include `vmhgfs.sys`, `vmmemctl.sys`, `VBoxGuest.sys`, and `VBoxSF.sys` under the Windows drivers directory. The loader also scans loaded driver names for strings associated with VMware, VirtualBox, QEMU, Parallels, and Xen, including `vmxnet`, `VBoxVideo`, `qemu`, `prl_tg`, and `xenbus`.

The loader reads BIOS registry values, such as `SystemManufacturer` and `SystemProductName`, and looks for strings, including `VMware`, `VirtualBox`, and `QEMU`. Network-adapter checks compare MAC address prefixes against a fixed list while excluding selected host-only, virtual private network (VPN), and loopback adapters. The CPU identification (CPUID) hypervisor flag contributes to the score only when additional BIOS checks match, and no listed hardware-vendor exception applies.

The loader also searches for analysis modules, such as `SbieDll.dll`, `cuckoomon.dll`, and `cuckoomon64.dll`, along with paths, including `C:\cuckoo\agent.py`, `C:\Program Files\CAPE`, and `C:\ProgramData\AnyRun`.

### Decoding the payload from a PE resource

The loader supports reading a payload from an appended file trailer or a Portable Executable (PE) resource. In this sample, the implant is stored in resource ID 100. The loader decodes the resource using a custom Base64 alphabet. It applies repeating XOR with a 32-byte key, and decrypts the result with AES-256-CBC to recover the PHANTOMPULSE payload:

![PHANTOMPULSE loader decompiled: XOR decryption of the payload before AES-256-CBC via bcrypt.dll](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/290c118bd274d413.png)

### Mapping the implant into a legitimate DLL's memory

To load the implant, the loader first tries to reuse memory from a legitimate Windows DLL, choosing from a list that includes `apphelp.dll` and `propsys.dll`. It looks for a suitable section large enough to hold the payload and makes that memory writable through `NtProtectVirtualMemory`. It then overwrites it with the implant's PE headers and sections.

If this route fails, the loader falls back to a private memory allocation using `VirtualAlloc`. Both paths apply relocations and resolve imports. They then set memory protections before calling the implant's entry point within the loader's process.

## Implant API hashing and C2 endpoint paths

The analyzed sample adds an XOR-decoding step before API lookup and command-hash comparisons. It also changes the hash seeds and derives its configuration mask from embedded seed material, replacing the mask directly stored in the earlier sample.

The earlier sample used `/v1/telemetry/*` routes. The analyzed sample uses opaque paths recovered from its configuration. These URI strings are likely build-specific. The following table lists the paths in this sample:

**Purpose**

**Path in this sample**

System report / heartbeat

`/eb0340fb/dfc0af`

Task retrieval

`/344bbc164/09300d5ac/<machine_id>`

Screenshot / file upload

`/1542a992e/f8662a5/`

Command result

`/3061d18a/7f83cd9`

Keylog upload

`/9f74664/cf60243e/<machine_id>`

## How the implant backs off after failed C2 connections

The updated implant increases retry delays to 5 minutes after 50 consecutive failures, 15 minutes after 100, and 60 minutes after 200. Resolving a different C2 URL resets the failure count.

## What the PHANTOMPULSE update means for defenders

The updated PHANTOMPULSE sample changes how analysts recover its C2 addresses and where they look for command execution. Wallet-only decoding no longer applies, and PowerShell can run inside the hosting process while leaving the PSBridge DLL and output files on disk. The recovered loader decrypts an embedded PHANTOMPULSE payload and maps it into its own process.

This threat is still active, and we’ll continue tracking.

## Observables and indicators

The following observables were discussed in this research:

Observable

Type

Reference

`2ba84f218b65b2f15a8514c0b2ac530f490576d3f083139bf4267c150facf002`

SHA-256

PHANTOMPULSE v2

`1d9f89f590f68f12126c1196ed5520c1bf40eb2631392497a55d109e3cec32ed`

SHA-256

Embedded PSBridge managed helper

`6dcf6401113111e7b4991efbcbb1735f5abe84a7ea2b866ccda10daf80f86820`

SHA-256

Resource-encrypted delivery wrapper containing `2ba84f218b65b2f15a8514c0b2ac530f490576d3f083139bf4267c150facf002`

`0xB18ECA22C43a34021d885c63340e81f4d5a6a68e`

WALLET

Configured wallet for the updated resolver

`fddddee32[.]com`

DOMAIN

Embedded fallback and downloader host; decoded from the 18 June transaction

`sergifdhs[.]com`

DOMAIN

Decoded from the 28 July transaction; not the embedded downloader hostname
