---
title: "Lexfo's security blog - Free Data, Hidden Bill: SilentXMRMiner Inside a Trojanised Leak"
source: https://blog.lexfo.fr/trojanised-leak-silentxmrminer.html
source_host: blog.lexfo.fr
clip_date: 2026-12-16T02:17:57+08:00
trace_id: f911b8c5-112c-4d55-b766-8a1e7865f0c2
content_hash: ca06894cbfc8803ba9492702ea8442e27fd464c0c16cbade101d20fc30e212ce
status: synced
tags: []
series: null
feed_source: Lexfo
ai_summary: null
ai_summary_style: null
images_status:
  total: 17
  succeeded: 17
  failed_urls: []
notion_page_id: 43775244-d011-814f-b3b7-cc34cbbfbff2
ioc:
  cves:
    - CVE-2020-14979
  cwes: []
  hashes:
    - 036590c60745cd27f068d86e41547571bee24fe0467c6ca7184aef8465863705
    - 4766966b4c125dcdbba55f6d9beacc371ee9700e0f10900a35ef9f15b3357022
    - 528458c9d7ac88959d2d83aecd0544bf75727d34795deaf658ff3b82000a9e44
    - 5d47e366870cb932e14f7fafb2c2c53e1337b2f5ba5402cefc847b073ed7670b
    - 5ee130452ad328e60281613e3f4847e8980d94d9382667ae019a7934d949f2d3
    - 613cc0dfef57822d39fc191e15f92de3ea9777a8a3f76adde7a31a370b66aac4
    - 64daee59ffed045ed9431381c463bf62be48496e
    - 6a0294a0473336e7c2c9008dbfeed4bb84e6db3522ca36cd25629d76f94350ba
    - 752d9b223aae34fd8bf0df342d9aef4197e2379b29d10f1459a0e3db922ffaf8
    - 9c310a3d3d64d09d3fcd8e5dea6d61f8190d51657a2ac6428f74c83cf6cd3eed
    - d1e4385dfdc601c4fa401f969cb80a4c
    - f4d3667e89173588e2105a53c516e55d1aa3cc3b601f77ad0df3180b7b135336
    - fbfd9ba6a394f682bc903c1e86bc307837afb1dd8594679d3b22d74fd0de0314
    - ff9c2332b4ea82bb9cead2fa82c39be7e7ffa21ca5db4f0986359c5fdbf364a7
  domains:
    - de.monero.herominers.com
    - es.monero.herominers.com
  tools: []
  techniques: []
---

## Key Findings

-   **The "leak" is a trojan.** The file posted on DarkForums on 29 October 2026 as a free "FRANCE - 525 K - HOMEOWNER -ENEDYSE" database is a 153 MB Windows executable renamed `.xlsx`. It launches three Monero miner installers and, about a second later, opens a real spreadsheet so the victim sees the leak they came for.
-   **The data is recycled.** The decoy workbook (about 528,000 rows) is byte-identical to a file created in May 2024 and shared publicly in February 2026. The lure author changed nothing in the data and added a brand to the title.
-   **Only the dropper is not from the builder.** Everything else comes from SilentXMRMiner, a public builder whose last release dates from October 2021. The miner is an XMRig 6.15.2 fork hidden inside a hollowed `explorer.exe`.
-   **The three builds sabotage each other.** They all copy themselves to the same file name, so in our lab run both miners that started used build 3's configuration, and build 1's configuration, the only one with the stealth option, was never used.
-   **Microsoft Defender stopped it.** In our lab, with real-time protection on, the first loader was flagged about four seconds after launch, as soon as it was written to disk, and the dropper crashed before showing the decoy.
-   **The payoff is small.** All builds mine to one Monero wallet. The public pool shows no payout, an unpaid balance of about 0.0028 XMR and a last share on 17 November. We cannot count victims.
-   **The operator looks like a low-skill opportunist, and we make no attribution.** The traces are one wallet, a few build and worker names (`arahmancortexrat`, `tel`, `tele-arahman`) and a burner forum account, `anonwhite`.
-   **Our assessment:** this is most likely opportunistic cryptojacking aimed at cybercrime forum users who download leaks, not a targeted trap.

## Context

The data leak trade on cybercrime forums runs on a simple economy. Sellers advertise stolen databases. Collectors, brokers and fraudsters download whatever they can. To build a reputation, threat actors often share datasets "for free", usually behind a reply wall that only reveals the download link once a user has posted in the thread. Security researchers and threat intelligence teams monitor the same threads to assess claimed breaches and warn the affected organisations.

On 29 October 2026, a newly registered DarkForums user named `anonwhite` published a thread in the Leaked Databases section titled **"FRANCE - 525 K - HOMEOWNER -ENEDYSE"**. The post offered the data "for free", listed the column headers of the dataset (civility, name, postal address, INSEE code, occupancy status, landline and mobile numbers, e-mail, energy type, and electricity and gas delivery point identifiers) and linked to two file-sharing services, anonfilesnew\[.\]com and gofile\[.\]io, platforms regularly used by cybercriminals on these forums to share leaks.

"ENEDYSE" is most likely a phonetic spelling of Enedis, the main French electricity distribution operator. The electricity delivery point identifiers (PDL) are the kind Enedis assigns, but the gas ones are not: Enedis handles only electricity, and gas meters are identified by PCE numbers from the main gas distribution operator, GRDF. A file holding both cannot come from Enedis alone. **We found no evidence of a breach at Enedis.** As detailed below, the data inside the file predates the lure, and we found nothing linking it to Enedis.

French data has become one of the most visible commodities on these forums. [CloudSEK](https://www.cloudsek.com/blog/france-dark-web-ransomware-hacktivism-report) reports that France-related dark-web activity roughly doubled between June 2025 and a peak in December 2025 and January 2026, and was still above 1,000 items a month in spring 2026. Demand is visible on DarkForums itself: two of the French leak threads `anonwhite` later replied to, Norauto and Cultura, had drawn more than 240,000 and 145,000 views respectively. A free French database with a large round number and a recognisable brand in its title is therefore likely to draw an audience, which makes it an effective lure.

The downloaded file, `525 K PROPRIO (1).xlsx`, was not a spreadsheet but a Windows executable. Once run, it starts three miner installers and, about a second later, opens a real spreadsheet, so the victim believes they got the leak they wanted.

This article walks through the lure, the five-stage infection chain, most of it built with the public SilentXMRMiner builder, and what can be learned about its operator.

## The Bait

Our analysts came across the thread during routine CTI monitoring on the day it was posted. Its title, "FRANCE - 525 K - HOMEOWNER -ENEDYSE", gives a country, a round number, a victim profile and a brand, which is exactly what a buyer of leaked data searches for. The post itself is short: a few words promising the data, the list of column headers, and two download links.

![The lure post on DarkForums by anonwhite](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/02752fc1257f1447.png)

The lure post on DarkForums by `anonwhite`

The listed columns are the dataset's own, as we show in the next section: the lure author most likely copied a real database description rather than inventing one.

The account has almost no history. `anonwhite` (UID 155907) registered on 29 October 2026, the same day the executable was compiled and the thread went up. By 7 December 2026 the profile showed 12 posts and no threads: the lure thread was no longer attached to the account, and we do not know whether its author or a moderator removed it. Between 24 November and 4 December the account posted replies on other French leak threads, mostly in French, and its profile showed a last visit on 5 December.

![The 12 posts made by anonwhite](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2f1904eff152e12b.png)

![The anonwhite profile on DarkForums](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8d614f0bbdfe3e87.png)

 

The `anonwhite` profile (left): joined 29 October 2026, no thread, 12 posts, last visit 5 December. Its 12 replies (right): all in the Databases section, on French leak threads

The file behind the links is named `525 K PROPRIO (1).xlsx`. It is a 153 MB Windows executable disguised with an `.xlsx` extension. Most of that size comes from the three loaders (about 31 MB each, mostly a CUDA library archive) and the 59 MB decoy workbook.

## The Decoy: Tracing the Original Leak

While the miners are being set up, the dropper opens a spreadsheet so the victim sees the leak they came for. We examined that workbook: it is about 59 MB, has 527,854 rows and 16 columns, and was created with Excel. Its metadata give a creation date of 17 May 2024, more than two years before the lure, and a creator field reading "Hp". The data appears real: the columns are consistent with each other and the delivery point identifiers have the expected format.

![The decoy workbook, with personal data redacted: the column headers match the ones listed in the forum posts](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0077e4c26f385834.png)

The decoy workbook, with personal data redacted: the column headers match the ones listed in the forum posts

The first question was where the data came from. Searching other cybercrime forums for the dataset's characteristics led us to a thread titled "france data - home owner - 555k", posted on 7 February 2026 by an account named `ANONIMOS48`. The same thread, with the same author and date, appears on both BreachForums and Pwnforums. Mirrored threads are common among BreachForums-derived sites: BreachForums is less a single forum than a brand, relaunched several times since law enforcement shut down the original, and its clones are often rebuilt from copies of an earlier forum's database. We cannot tell which copy each site used. The thread lists the same 16 columns, names no company, and hides the download link behind a reply wall. Despite the "555k" in its title, the file holds about 528,000 rows. We retrieved it and found no sign of malware.

![The same thread on Pwnforums](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/69d3c6e67b95430a.png)

![The original thread on BreachForums](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b4b0cbba4c488279.png)

 

The original thread by ANONIMOS48 on 7 February 2026, on BreachForums (left) and Pwnforums (right): same column headers, download link behind a reply wall

We then compared the original file with the workbook inside the dropper. Their SHA-256 hashes are identical (`5ee130452ad328e60281613e3f4847e8980d94d9382667ae019a7934d949f2d3`). VirusTotal has had this file since 10 February 2026 under the name `525 K PROPRIO (1).xlsx`, so even the "(1)" in the name was inherited.

| Date | Event |
| --- | --- |
| 17 May 2024 | Workbook created |
| 7 February 2026 | ANONIMOS48 shares it as "france data - home owner - 555k" |
| 10 February 2026 | First VirusTotal submission |
| 29 October 2026 | Same file wrapped in a dropper and posted by `anonwhite` |

This changes how we read the lure. The lure author changed nothing in the data: they took a public file, kept its name, and built the thread title from it, translating "525 K PROPRIO" into "525 K - HOMEOWNER" and adding a brand. "ENEDYSE" does not come from the original thread, which names no company. We found nothing in the file or its history that ties it to Enedis.

In our assessment, the file appears to be a compilation of earlier leaks on French people rather than a single breach. Some of its records are identical to those of the ZenMobile database that circulated in 2023, but the file is not a copy of it. Its original source remains unknown.

## Infection Chain at a Glance

The executable posing as a leak is a simple.NET dropper. When the victim opens it, it writes three native loaders and a decoy workbook to `%TEMP%` and starts the loaders. About a second later it opens the decoy, so the victim sees a plausible French dataset while the miners are set up in the background. Each loader, which appears to be built with a [TinyCC](https://repo.or.cz/tinycc.git) -based compiler and uses direct syscalls generated with [SysWhispers2](https://github.com/jthuraisamy/SysWhispers2), injects a [Donut](https://github.com/TheWover/donut) shellcode into `conhost.exe`. The shellcode carries Donut's AMSI and WLDP bypass and loads a C# installer in memory. The installer persists through an `HKCU` Run value named `services64` (a scheduled task if it runs elevated), copies its loader to `%TEMP%\services64.exe`, drops a watchdog and the vulnerable WinRing0 driver (CVE-2020-14979), then hollows `explorer.exe` to run a modified [XMRig](https://github.com/xmrig/xmrig) 6.15.2 that mines to a HeroMiners pool. In our lab, the miner process was running 46 seconds after launch, which matches the code: two 15-second loader sleeps (the loader runs twice, see Stage 4), 12 seconds of installer waits and a few seconds of set-up. The three loaders are three miner builds made with SilentXMRMiner, a publicly available Monero miner builder; only the outer dropper does not come from it.

![The infection chain, from the .NET dropper to the Monero pool. In our first run, Defender stopped it at stage 2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac4e323d5826e386.png)

The infection chain, from the.NET dropper to the Monero pool. In our first run, Defender stopped it at stage 2

We detonated the sample twice in our sandbox, as a standard user, with the pool addresses redirected to a local fake pool. With Microsoft Defender's real-time protection on, the outer dropper was not detected, but the first loader was flagged as `Trojan:Win64/Donut!pz` about four seconds after launch, as soon as the dropper wrote it to disk, so it never ran. The dropper, which appears to have no error handling, then crashed with an unhandled-exception dialog and the chain stopped, so the victim never saw the decoy. With Defender off, the whole chain ran. The three installers all copy their loader to the same file name and overwrite one another (detailed in Stage 4): both miners that started carried build 3's configuration (worker name `test11`), and builds 1 and 2, including the only build with a stealth option, never mined with their own. We did not observe the administrator branch or actual hashing.

## Technical Analysis

### Stage 1:.NET Dropper Disguised as.xlsx

The file is a 152.8 MB.NET executable with an `.xlsx` extension. Its only import is `mscoree!_CorExeMain`, and its compile timestamp is 29 October 2026, 13:15 UTC, the same day as the forum post. Even the internal module name is `525 K PROPRIO (1).xlsx`. The project is a default Visual Studio WinForms template (`WindowsFormsApp1`) and carries no operator name, PDB path or handle.

The code is minimal. `Form1_Load` decompresses four embedded resources (a length prefix followed by a GZip stream) and writes them to `%TEMP%`. Three are native loaders (`Brts.exe`, `Jqzqyfjjscy.exe`, `Lehwpzhqszts.exe`, about 31 MB each, mostly because their payload carries a CUDA library archive). The fourth is the 59 MB decoy workbook, `Hcdqxrneeho.xlsx`. Each loader is started with `Process.Start` in that order, then the decoy is opened, then the form closes. There are no virtual-machine or sandbox checks and no network access, and we found no error handling. When Defender blocked the first loader in our first run, the dropper crashed with a.NET unhandled-exception dialog and the chain stopped.

In rewritten pseudocode, that is all the dropper does:

```css
Form1_Load:
    for name in [Brts.exe, Jqzqyfjjscy.exe, Lehwpzhqszts.exe]:
        File.WriteAllBytes(%TEMP%\name, Decompress(resource))   // int32 length + GZip
        Process.Start(%TEMP%\name)
    File.WriteAllBytes(%TEMP%\Hcdqxrneeho.xlsx, Decompress(resource))
    Process.Start(%TEMP%\Hcdqxrneeho.xlsx)                      // opens the decoy
    Close()
```

![The dropper crashes when Defender quarantines the first loader: the .NET dialog reports that the file contains a virus or potentially unwanted software](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1494d66dcb06b8b2.png)

The dropper crashes when Defender quarantines the first loader: the.NET dialog reports that the file contains a virus or potentially unwanted software

The dropper is the only component that does not come from the builder, and it does little beyond packaging the payloads and opening the decoy. Its random resource names (`Brts.exe`, `Jqzqyfjjscy.exe`, `Lehwpzhqszts.exe`, `Hcdqxrneeho.xlsx`) are typical of binder output, so it is either custom or produced by a common binder. With the signature version installed in our lab, Defender did not flag the dropper itself. It flagged the first loader as `Trojan:Win64/Donut!pz` once that was written to disk. Everything that does the actual work comes from the public builder, starting with those loaders.

### Stage 2: TinyCC Loader, SysWhispers2 and conhost Injection

The three native loaders are 64-bit executables with only 5,632 bytes of code and 16 imports: 13 from `msvcrt` and three from `kernel32` (`CreateProcessA`, `Sleep`, `SetUnhandledExceptionFilter`). There is no `VirtualAlloc` or `WriteProcessMemory` import because those operations are made as direct system calls. The loaders appear to be compiled with a TinyCC-based compiler: their PE header and startup code are consistent with TinyCC output, and the builder's changelog says it bundles a custom TinyCC to compile its C loader. Their strings are XOR-encoded with a 32-byte key stored in the `.rdata` section; decoded, they give `SystemRoot`, `System32\conhost.exe` and two format strings.

The sequence is short. The loader sleeps 15 seconds, then starts `conhost.exe` suspended and without a window, passing its own path as the only argument. It allocates read-write-execute memory (`0x40`) in that process, writes its payload and changes the protection to `PAGE_EXECUTE`, so the memory is briefly writable and executable at the same time. Finally it creates a remote thread. In our second run the new `conhost.exe` processes appeared about 15 seconds after their loaders, as the code predicts.

![The injection sequence in Ghidra: Sleep(15000), conhost.exe created suspended, memory allocated, written and protected through direct-syscall stubs, then a remote thread](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3f3cf0c9766b673e.png)

The injection sequence in Ghidra: `Sleep(15000)`, `conhost.exe` created suspended, memory allocated, written and protected through direct-syscall stubs, then a remote thread

The memory operations go through stubs generated by [SysWhispers2](https://github.com/jthuraisamy/SysWhispers2). A resolver walks the PEB to find `ntdll`, keeps the exports whose names start with `Zw`, hashes each name with the seed `0x7D895397`, sorts the exports by address and uses each position as the syscall number. Five stubs are used: `ZwAllocateVirtualMemory`, `ZwWriteVirtualMemory`, `ZwProtectVirtualMemory`, `ZwCreateThreadEx` and `ZwClose`. We resolved all five hashes against the 473 `Zw` exports of our lab `ntdll`, and each matches exactly one function.

![The syscall resolver in Ghidra: the export loop keeps the names that start with Zw (0x775a), hashes them and sorts the table by address](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f352a5d70ccbc181.png)

![The five syscall stubs of a loader, and the ntdll function each hash resolves to among the 473 Zw exports of our lab](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b49c9aec0c2e6bd3.png)

The syscall resolver in Ghidra: the export loop keeps the names that start with `Zw` (0x775a), hashes them and sorts the table by address

The five syscall stubs of a loader, and the ntdll function each hash resolves to among the 473 `Zw` exports of our lab

The three builds share the same loader code. The seed is identical in all three, and builds 2 and 3 have byte-identical code sections, which means their Donut payloads are exactly the same size despite their different configurations. Build 1's code differs by 50 bytes: one difference is the size of its payload, and we did not identify the others individually. The XOR key, the payload and the version information also differ per build. The three watchdogs dropped later use the same loader template with a different payload.

### Stage 3: Donut Shellcode

Each loader's payload is shellcode produced by [Donut](https://github.com/TheWover/donut): a `call` over an encrypted instance structure, which we decrypted with Donut's Chaskey cipher in counter mode. The decrypted instance holds the standard Donut elements: the list of DLLs to load (`ole32;oleaut32;wininet;mscoree;shell32`), the.NET runtime version (`v4.0.30319`) and the names of the functions used by Donut's AMSI and WLDP bypass (`AmsiScanBuffer`, `AmsiScanString`, `WldpQueryDynamicCodeTrust` and others). We did not decode which bypass option is enabled. `wininet` appears only as part of Donut's standard DLL list; the payload is embedded, not downloaded. A.NET module starts at offset `0xE48` of the decrypted instance, and its length field equals the size of the PE we carved out, which is how we recovered the next stage.

The strings we read in the decrypted instance (offsets inside the instance):

```
0x244  ole32;oleaut32;wininet;mscoree;shell32
0x570  WldpQueryDynamicCodeTrust
0x590  WldpIsClassInApprovedList
0x5b0  AmsiInitialize
0x5c0  AmsiScanBuffer
0x5d0  AmsiScanString
0x92c  v4.0.30319
```

### Stage 4: SilentXMRMiner Installer

The embedded module is a.NET program whose main class is `RProgram`. It follows the template of the public SilentXMRMiner builder. It carries the miner, the GPU libraries, the watchdog and the driver as resources. Its strings and its mining configuration are encrypted with Rijndael in CBC mode; the key is derived with `Rfc2898DeriveBytes` (100 iterations) from per-build constants, which we re-implemented to decrypt every string.

The decryption set-up, rewritten without the per-build constants:

```toml
key    = Rfc2898DeriveBytes(password, salt, 100).GetBytes(16)
cipher = RijndaelManaged(KeySize = 256, Mode = CBC)   // overridden by the 16-byte key
iv     = ASCII string of 16 characters
```

The template sets a 256-bit key size but then assigns a 16-byte key, which.NET silently accepts, so the effective cipher is AES-128-CBC.

| Build | Installer compiled (UTC) | Pool | Worker (`--pass`) | CPU hint | TLS | Stealth | Disguised as |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 `arahmancortexrat` | 2026-09-21 21:58 | `de[.]monero[.]herominers[.]com:1111` | `tele-arahman` | 70 % | no  | yes | VLC media player 3.0.3 |
| 2 `tel` | 2026-09-11 14:20 | `es[.]monero[.]herominers[.]com:1111` | `test` | 80 % | yes | no  | Google Chrome 70.0.3538.110 |
| 3 `tel11` | 2026-09-11 19:30 | `de[.]monero[.]herominers[.]com:1111` | `test11` | 60 % | yes | no  | Google Chrome 70.0.3538.110 |

![The three decrypted configurations: pool, wallet, worker name (--pass), CPU hint, TLS and stealth options for builds 1, 2 and 3. Build 1's stealth target list is still encrypted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8bd24668971a6eb7.png)

The three decrypted configurations: pool, wallet, worker name (`--pass`), CPU hint, TLS and stealth options for builds 1, 2 and 3. Build 1's stealth target list is still encrypted

All three builds use the same Monero wallet. The shared arguments set RandomX mining (`--algo="rx/0"` on the observed command line), a memory pool, an idle wait and a tag, `--cinit-find-x`, that the installer and the watchdog use to recognise their own miner.

The installer works in two phases, which is why the loader passes its own path to `conhost.exe`:

-   **First run.** If the first argument is not `%TEMP%\services64.exe`, the installer kills any running `sihost64`, then creates persistence: a scheduled task `services64` (on logon, highest privileges) if it runs with an elevated administrator token, otherwise the `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` value `services64` (observed in the lab). It then waits 10 seconds, copies the loader it was started from to `%TEMP%\services64.exe`, waits 2 seconds, relaunches that copy through `cmd /c` and exits (observed). All three builds use the same destination name, which is why only one build's configuration mined in our second run. Because the three loaders start within a fraction of a second of each other, all three copies land before the first relaunch, two seconds later, so the last one written, build 3's, is the one that runs. A later copy would fail, since Windows locks a running executable.
-   **Persistent run.** It creates `%APPDATA%\Microsoft\Libs`, starts the watchdog `sihost64.exe` if none is running, drops the WinRing0 driver as `WR64.sys`, and checks through WMI whether an `explorer.exe` with `--cinit-find-x` already exists. If one does, it exits. In our second run, all three installers relaunched the same copy: two started miners 0.14 seconds apart, probably because both ran the check before either miner existed, and the third found a miner already running and exited. A WMI query on the video controller selects `--cuda` with the dropped CUDA plugin for NVIDIA cards or `--opencl` for AMD ones.

Among the decrypted literals of build 1 are the commands and queries behind the persistence, the single-instance check and the GPU branch:

```bash
Microsoft\Libs\
services64.exe
/c schtasks /create /f /sc onlogon /rl highest /tn "services64" /tr "{0}"
cmd /c reg add "HKCU\...\Run" /v "services64" ...
cmd /c "{0}"
sihost64
Select CommandLine from Win32_Process where Name='{0}'
explorer.exe
--cinit-find-x
SELECT Name, VideoProcessor FROM Win32_VideoController
```

The watchdog is another.NET program, started through the same loader template; its `conhost.exe` receives `/sihost64` as argument instead of a file path. It polls `explorer.exe` command lines about every 35 seconds. If `%TEMP%\services64.exe` is missing, it rewrites it from a copy held in memory, starts it and exits. If the file is present but no miner is found, it does the same only after a failure counter passes two.

### Stage 5: XMRig cinit Fork in explorer.exe

The miner is not written to disk. The installer unpacks it from a ZIP resource and hollows a new `C:\Windows\explorer.exe` with it: the process is created suspended, its image is unmapped, the miner is written in, and the thread context and image base are adjusted before the process resumes. Observed in the lab, each hollowed `explorer.exe` has the full mining command line as its arguments, which makes it easy to spot.

![Command lines of conhost.exe and of the hollowed explorer.exe in our second run: conhost.exe started with the loader path, explorer.exe carrying build 3's configuration (--pass=test11), and conhost.exe started with /sihost64](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0bf51be79f433446.png)

Command lines of `conhost.exe` and of the hollowed `explorer.exe` in our second run: `conhost.exe` started with the loader path, `explorer.exe` carrying build 3's configuration (`--pass=test11`), and `conhost.exe` started with `/sihost64`

The miner is [XMRig](https://github.com/xmrig/xmrig) 6.15.2, built on 9 October 2021, with extra `cinit-*` options that belong to the SilentXMRMiner builder: stealth mode, kill lists, idle detection and a remote-configuration option that no build uses. The default stealth targets are `Taskmgr.exe`, `ProcessHacker.exe`, `perfmon.exe`, `procexp.exe` and `procexp64.exe`; only build 1 enables stealth, with its own encrypted target list, which we did not decrypt. As explained in Stage 4, both hollowed `explorer.exe` processes in our second run carried build 3's configuration (`--pass=test11`), including the one started from build 1's chain.

The dropped driver `WR64.sys` is the legitimate signed WinRing0 1.2.0.5 from OpenLibSys. Its certificate expired in 2008, and the signature still verifies through its timestamp. XMRig uses it to tune CPU registers (its MSR mod) when it has administrator rights. [CVE-2020-14979](https://nvd.nist.gov/vuln/detail/CVE-2020-14979) was filed against the WinRing0 1.2.0 drivers shipped with EVGA Precision X1, which let any local user read and write arbitrary memory, and NVD lists WinRing0 1.2.0 itself as affected. We found no code that exploits it, and it was not loaded in our standard-user run. We did not observe the administrator branch at all.

## Identifying the Builder

The native loaders, the installer, the watchdog and the miner come from SilentXMRMiner, a Monero miner builder published on GitHub by a developer known as UnamSanctam. The repository was MIT-licensed, and the author archived it on 12 September 2023. It is no longer available on GitHub at the time of writing, but the Internet Archive holds copies. Its README describes the architecture we found: an installer and watchdog written in C#, a shellcode loader written in C that hides the miner inside other processes such as `explorer.exe`, optional stealth and process-killer features, and a lineage "based on Lime Miner v0.3".

![Internet Archive capture of the SilentXMRMiner repository on 26 February 2026: archived by its owner on 12 September 2023, 97 commits, 166 forks, 636 stars, and a changelog last updated to v1.5.1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b74d599f74d194ea.png)

Internet Archive capture of the SilentXMRMiner repository on 26 February 2026: archived by its owner on 12 September 2023, 97 commits, 166 forks, 636 stars, and a changelog last updated to v1.5.1

Four matches tie the sample to this builder:

-   The installer's decryption routine is the builder template's, line for line: `Rfc2898DeriveBytes` with 100 iterations, a Rijndael key size of 256 bits overridden by a 16-byte derived key, CBC mode and an ASCII IV. We compared it with the template's C# source in a public 2021 fork of the repository.
-   The naming follows the template: the `RProgram` class, `sihost64`, `WR64.sys`, `ddb64.dll`, the `services64` task and Run value, the `--cuda` and `--opencl` GPU options and the WMI video-controller query.
-   The loader chain, C loader then Donut then C# installer, is the one the README describes, and the miner is an XMRig fork with the builder's own `cinit-*` options.
-   Unrelated public sandbox reports and vendor detections show the same file set and the same `conhost.exe` launch with its own path as argument. They corroborate the template, not the operator.

The repository's changelog lets us narrow the version. Version 1.5.0 (2 October 2021) introduced the shellcode loader, compiled with a custom TinyCC, and Donut. Version 1.5.1 (9 October 2021), the last release, switched it to direct system calls, added the process killer, removed the online-download feature and updated the miner. Our loaders use direct system calls, the miner has `cinit-kill` options, and its XMRig 6.15.2, an upstream release from 5 October 2021, was built on 9 October 2021, the day 1.5.1 was released. This points to version 1.5.1. We did not diff a release binary, so we cannot exclude a modified copy. It also means that, according to their timestamps, the installers were compiled in September 2026 with a tool whose last release is five years old.

![The builder's own cinit-\* options](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/066d1e5ce19ff8e2.png)

![The miner's version banner](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e9b77e708782c650.png)

 

The miner's version banner (left: XMRig 6.15.2, built on 9 October 2021) and the builder's own `cinit-*` options (right)

Several behaviours we measured are builder settings, not choices specific to this operator. The 15-second pause before injection matches the builder's default start delay, set in version 1.3.2, and `conhost.exe` was already one of its injection targets in version 1.2.3. The spoofed VLC and Chrome version information is consistent with the assembly-data option the changelog describes for the native loader.

Many antivirus and feed labels call this family SilentCryptoMiner, the author's successor project, which merged the separate Monero and Ethereum miners into one unified builder. We treat that name as the lineage, not the variant. One difference is visible in our lab runs: the successor's changelog says miner settings moved from the command line to the process environment block (PEB) from version 3.2.0, whereas our hollowed `explorer.exe` carries its whole configuration as visible arguments.

The builder offers options that these builds do not use, as far as the code we read shows: Windows Defender exclusions and miner settings fetched from a remote URL. Its online-download feature, which fetched the miner at runtime, was removed in version 1.5.1, which fits the fact that every payload in this chain is embedded. The three builds enable only mining, GPU support and, for build 1, the stealth mode.

Identifying the builder tells us what was used, not who used it. The tool is free and public, and removing the repository from GitHub does not remove it: the archived page showed 166 forks and 636 stars in February 2026, and copies of it circulate elsewhere. Anyone can produce this chain in an afternoon. The parts that belong to this operation are the dropper, the decoy, the lure and the choices made in each build: the wallet, the pools, the worker names and the build names. The next section looks at those.

| Component | Source |
| --- | --- |
| .NET dropper, decoy workbook, lure | Operator (dropper custom or produced by a common binder) |
| Native loaders, installer, watchdog, `cinit` miner fork | SilentXMRMiner templates (most likely version 1.5.1) |
| Donut, SysWhispers2, TinyCC, XMRig, WinRing0 | Third-party public components shipped with the builder |
| Wallet, pools, worker and build names, CPU limits, TLS, stealth choice | Operator, set per build |

## Following the Operator

Because the builder is public, it says little about the operator. What is specific to this operation is small: three builds, one wallet, a handful of names typed into the builder, and a forum account. None of it gives an identity, and we do not attribute the activity to any known actor.

The compile timestamps of the three installers and of the dropper, which an operator can forge, tell a simple story.

| Date (UTC) | Event |
| --- | --- |
| 11 September, 14:20 | Build 2 (`tel`, worker `test`) |
| 11 September, 19:30 | Build 3 (`tel11`, worker `test11`) |
| 21 September, 21:58 | Build 1 (`arahmancortexrat`, worker `tele-arahman`), the only one with stealth mode |
| 29 October, 13:15 | Outer dropper compiled; the same day `anonwhite` registers and posts the lure |

Two builds on the same day, a stealth-enabled build ten days later and the packaging more than five weeks after that look like one person or a small group iterating, with moderate confidence. The packaging and the lure share a day.

All three builds mine to the same Monero address:

`873pZQyRzeCTGoNeXbwPXfhPTde6tdtS4JmN2Evj5x9o2BQNcZKSTZFBMEHrxzUuEve12PA91wT1kKwxrpG8bBUANV7Nm1e`

It starts with an 8, which marks a subaddress, and Monero hides balances and transfers, so a block explorer shows nothing about it. The only observable data is the pool's own counters. At the time of writing, the public statistics of the HeroMiners pool show the last share dated 17 November, 17:28 UTC, and no connected worker. The address has 4.77 billion hashes and 9,918 accepted shares credited, an unpaid balance of about 0.0028 XMR and no payout.

![HeroMiners public statistics page for the operator's wallet](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8eab63932738694a.png)

HeroMiners public statistics for the operator's wallet: captured on 9 December 2026: no connected worker, last share on 17 November, no payout.

For scale, that is modest: roughly what a single ordinary PC could produce in a few weeks of full-load mining (low confidence). We cannot count victims: the pool credits everything to the wallet and lists only connected workers. None of the hashes are ours, since our lab runs were redirected to a local fake pool, but some may come from the operator's own test machines. The sample was still downloadable from its file host on 8 December, so the operation may not be over.

Almost everything in the builds is generated by the builder. The only free text the operator chose is the output name of each build (`arahmancortexrat`, `tel`, `tel11`) and the pool password field, which the pool shows as the worker name (`tele-arahman`, `test`, `test11`). The two fields go together: `tel` with `test`, `tel11` with `test11`, and the later `tele-arahman` extends the earlier `tel` token to `tele` and adds the `arahman` of its own build name. That looks like one naming scheme.

We found nothing on these strings in public sources. Their meaning is open:

| Reading | For | Against |
| --- | --- | --- |
| A handle or name fragment of the operator (`arahman`) | Free text typed in both fields of build 1 | No public footprint; the forum account is called `anonwhite` |
| A project or folder label (`cortexrat`) | Reads like a project name | No RAT code anywhere in the chain |
| A shorthand for Telegram (`tel`, `tele`) | Common in this ecosystem | Pure speculation |

We draw no conclusion about nationality from these strings. Two further artefacts can serve as hunting pivots: the Visual Studio project identifier of the dropper, and the very old VLC 3.0.3 and Chrome 70 version information copied into the loaders. Both may belong to a packaging tool shared with other operators, or to the builder's own options, rather than to a person.

The forum account is the other operator-specific trace. Registered on the day the dropper was compiled and the lure posted, `anonwhite` started no thread other than the lure. Its 12 short replies, all on French leak threads in the Databases section, read like those of members who reply to unlock hidden links. As of 7 December it was not banned.

The account writes colloquial French, typed phonetically. The same typo, Y typed instead of T, appears in the lure ("YHIS") and in one reply ("yhank"), which is consistent with one person typing both; the two keys sit side by side on both AZERTY and QWERTY layouts, so it is weak evidence. The phonetic "ENEDYSE" fits the same habit.

The simplest reading is that one low-skill opportunist built, packaged and posted everything, and the timing supports it.

## Assessment

We assess that this was most likely an opportunistic cryptojacking operation aimed at cybercrime forum users who download leaks. Everything the chain does serves the miner: it hides it, keeps it alive and sends its output to a wallet. We found no data theft and no remote access. The data in the decoy was already public, and the brand in the title was added to make it more attractive. Researchers are in the audience because they download the same files as everyone else, but we found nothing aimed at them specifically: no virtual-machine or sandbox checks in the code we read, and a sample still available on its file host on 8 December, six weeks after the post. The builder's stealth mode pauses mining while monitoring tools are open (by default Task Manager, Performance Monitor, Process Explorer and Process Hacker), which hides the miner from the user rather than from an analyst; build 1 uses its own target list, which we did not decrypt.

The operator looks like a low-skill opportunist, with moderate confidence. Almost everything comes from a public builder whose last release is five years old. The one piece not taken from the builder is a default Visual Studio WinForms project with no error handling, which crashes when its first loader is blocked. The three builds overwrite each other through a shared file name, so build 1's configuration, the only one with the stealth option, never ran in our test, and it was also the only one set to talk to its pool without TLS. The lure carries a misspelt brand and typos. On the other side, the operator did produce three builds, a packaging dropper and a same-day release, and picked a real decoy file from a public leak, which takes some effort but no special skill.

The impact appears limited so far: no payout and no share since 17 November, although we cannot count victims.

So the free leak came with a hidden bill, and for now the bill looks small. The operator has earned next to nothing, the tooling is five years old, and the first obstacle was Microsoft Defender. The recipe still works as long as a free database with a brand in its title draws downloads. If you download such files for a living, a spare VM and a glance at what a file really is cost far less than the electricity this miner would have used.

## Indicators of Compromise

All indicators below are TLP:CLEAR and defanged.

Files dropped by the chain:

| File | Role | SHA-256 |
| --- | --- | --- |
| `525 K PROPRIO (1).xlsx` | Outer.NET dropper (152,799,744 bytes; MD5 `d1e4385dfdc601c4fa401f969cb80a4c`, SHA-1 `64daee59ffed045ed9431381c463bf62be48496e`) | `5d47e366870cb932e14f7fafb2c2c53e1337b2f5ba5402cefc847b073ed7670b` |
| `Brts.exe` | Native loader, build 1 | `752d9b223aae34fd8bf0df342d9aef4197e2379b29d10f1459a0e3db922ffaf8` |
| `Jqzqyfjjscy.exe` | Native loader, build 2 | `fbfd9ba6a394f682bc903c1e86bc307837afb1dd8594679d3b22d74fd0de0314` |
| `Lehwpzhqszts.exe` | Native loader, build 3 | `613cc0dfef57822d39fc191e15f92de3ea9777a8a3f76adde7a31a370b66aac4` |
| `sihost64.exe` | Watchdog loader, build 1 | `6a0294a0473336e7c2c9008dbfeed4bb84e6db3522ca36cd25629d76f94350ba` |
| `sihost64.exe` | Watchdog loader, build 2 | `ff9c2332b4ea82bb9cead2fa82c39be7e7ffa21ca5db4f0986359c5fdbf364a7` |
| `sihost64.exe` | Watchdog loader, build 3 | `036590c60745cd27f068d86e41547571bee24fe0467c6ca7184aef8465863705` |
| `ddb64.dll` | Renamed xmrig-cuda plugin (NVIDIA hosts only) | `528458c9d7ac88959d2d83aecd0544bf75727d34795deaf658ff3b82000a9e44` |

The miner is never written to disk. For sample-database pivots, the XMRig 6.15.2 fork unpacked from the installer has SHA-256 `4766966b4c125dcdbba55f6d9beacc371ee9700e0f10900a35ef9f15b3357022`.

Network:

| Indicator | Context |
| --- | --- |
| `de[.]monero[.]herominers[.]com:1111` | Public pool, builds 1 (plaintext) and 3 (TLS) |
| `es[.]monero[.]herominers[.]com:1111` | Public pool, build 2 (TLS) |

Host artefacts:

| Artefact | Detail |
| --- | --- |
| `%TEMP%\Brts.exe`, `%TEMP%\Jqzqyfjjscy.exe`, `%TEMP%\Lehwpzhqszts.exe`, `%TEMP%\Hcdqxrneeho.xlsx` | Written by the dropper |
| `%TEMP%\services64.exe` | Copy of one of the loaders (build 3's in our run) |
| `%APPDATA%\Microsoft\Libs\` | `sihost64.exe`, `WR64.sys`, `ddb64.dll` and the NVIDIA libraries |
| Scheduled task `services64` | On logon, highest privileges, when the installer is elevated |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\services64` | Points to `%TEMP%\services64.exe` (observed) |
| `conhost.exe` | Started with a quoted `.exe` path as its argument, or with `"/sihost64"` (observed) |
| `explorer.exe` | With `--cinit-find-x`, `--algo="rx/0"` and the pool URL on its command line, child of `conhost.exe` (observed) |
| `\Device\WinRing0_1_2_0` | Device object if the driver is loaded (not observed) |

Operator:

| Indicator | Context |
| --- | --- |
| `873pZQyRzeCTGoNeXbwPXfhPTde6tdtS4JmN2Evj5x9o2BQNcZKSTZFBMEHrxzUuEve12PA91wT1kKwxrpG8bBUANV7Nm1e` | Monero wallet, all three builds |
| `tele-arahman`, `test`, `test11` | Pool worker names (builds 1, 2, 3) |
| `arahmancortexrat`, `tel`, `tel11` | Build names; assemblies are named `<name>-miner` and `<name>-watchdog` |
| `anonwhite`, DarkForums UID `155907` | Account that posted the lure |

Hunting pivots:

| Pivot | Value |
| --- | --- |
| Dropper project GUID | `56b81255-72da-4d80-b2d9-746c9db95f97` |
| Dropper MVID | `33ae9c6b-8b13-49a4-a4b7-134b93629868` |
| Installer MVIDs (memory), builds 1 / 2 / 3 | `ba477209-67c1-4e40-8d48-d5c19eb0bb65` / `76ee3b1a-4f65-42b8-8201-8f99fe9a1685` / `a5b6e1aa-fe2c-4b9f-8d9f-afbda5f0bc42` |
| Watchdog MVIDs (memory), builds 1 / 2 / 3 | `c03e08d4-29a9-429e-bf66-38ce637cbe0e` / `996f2e4e-2325-4a76-a8d4-439d688d2f05` / `45f3aa8e-2dfe-4b4a-a168-18dd170dff27` |
| Spoofed version information | `VideoLAN / VLC media player 3.0.3.0` (build 1 loader and installer), `Google Inc. / Google Chrome 70.0.3538.110` (builds 2 and 3), `Shell Infrastructure Host 10.0.19041.746` (watchdog modules) |
| Version resource SHA-256 | VLC: `9c310a3d3d64d09d3fcd8e5dea6d61f8190d51657a2ac6428f74c83cf6cd3eed`; Chrome: `f4d3667e89173588e2105a53c516e55d1aa3cc3b601f77ad0df3180b7b135336` |
| SysWhispers2 seed | `0x7D895397` (all three loaders) |

## MITRE ATT&CK Mapping

| Tactic | Technique | Evidence |
| --- | --- | --- |
| Resource Development | T1588.001 Obtain Capabilities: Malware | Payload comes from the public SilentXMRMiner builder |
| Resource Development | T1608.001 Stage Capabilities: Upload Malware | Hosted on anonfilesnew\[.\]com and gofile\[.\]io, linked from the post |
| Execution | T1059.003 Windows Command Shell | `cmd /c "%TEMP%\services64.exe"` |
| Execution | T1047 Windows Management Instrumentation | Queries on `Win32_Process` and `Win32_VideoController` |
| Execution | T1106 Native API | SysWhispers2 direct syscalls |
| Persistence | T1547.001 Registry Run Keys / Startup Folder | `HKCU\...\Run\services64` |
| Persistence | T1053.005 Scheduled Task | Task `services64` when the installer is elevated |
| Stealth | T1036.008 Masquerade File Type | A PE named `.xlsx` |
| Stealth | T1036.005 Match Legitimate Resource Name or Location | `services64.exe`, `sihost64.exe`, `Microsoft\Libs` |
| Stealth | T1036 Masquerading | Spoofed VLC, Chrome and Shell Infrastructure Host version information |
| Stealth | T1027.009 Embedded Payloads | GZip resources in the dropper, Donut shellcode in the loaders, AES-encrypted resources in the installer |
| Stealth | T1027.013 Encrypted/Encoded File | XOR loader strings, AES installer strings and resources |
| Stealth | T1140 Deobfuscate/Decode Files or Information | Runtime GZip, XOR, Chaskey and AES decoding |
| Stealth | T1055 Process Injection | Remote thread in `conhost.exe` |
| Stealth | T1055.012 Process Hollowing | XMRig written into a suspended `explorer.exe` |
| Stealth | T1620 Reflective Code Loading | Donut loads the.NET installer from memory |
| Stealth | T1564.003 Hidden Window | Hidden-window process start |
| Discovery | T1057 Process Discovery | WMI check for `--cinit-find-x`, process lookups |
| Discovery | T1082 System Information Discovery | GPU vendor check |
| Impact | T1496.001 Resource Hijacking: Compute Hijacking | XMRig RandomX to a Monero pool |
