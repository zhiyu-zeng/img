---
title: Blinding LLM Agents | Open-Source Tool Aims to Defeat AI-Assisted Reverse Engineering
source: https://www.sentinelone.com/labs/blinding-llm-agents-open-source-tool-aims-to-defeat-ai-assisted-reverse-engineering/
source_host: www.sentinelone.com
clip_date: 2026-12-04T18:05:18+08:00
trace_id: 88684591-1cbf-48b1-8c65-eb49c78ca428
content_hash: 751ac7a64a41a25fc9cbb2567d47fd953f86c366b2bc3ef70676ece4b438487c
status: synced
tags:
  - 恶意样本
  - AI辅助逆向
series: null
feed_source: SentinelLabs
ai_summary: BLA 开源混淆器用诱饵和解析器耗尽陷阱对抗 AI 逆向，其格式结构反而成为稳定检测特征，能拖慢但挡不住分析。
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42c75244-d011-81d4-b21f-e5c211382805
ioc:
  cves: []
  cwes: []
  hashes:
    - 4508714011555150dbc232e7ba3fedb89fadfa2d196c332b0e093cd9c6a3f1db
    - 904a527a2dc0d54895ff9bdb3825ba1c9d063050869bbdc9c6717eb97f3407e8
    - 9750541c53e95a37ce54d393cc2ce6116714a09b580b49dd3599d91276a04379
    - a3fbff7950c96e9f1e98f3c2d6dc6233e581c0f120a0edff4fef3325f1043a6d
    - cd7360a83e5cdbbbbbceb0e78748baba6740d07b
    - dfee4a9db3ce33ccecfb0b19ad6f3deb37b204030d4e4e8efaac7d72539f1d7c
    - f98826bd9798cd42f72b1538ef57e30c61359d04
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> BLA 开源混淆器用诱饵和解析器耗尽陷阱对抗 AI 逆向，其格式结构反而成为稳定检测特征，能拖慢但挡不住分析。
> 
> - **检测思路：** 诱饵字符串可随意修改，但陷阱必须符合真实格式（如 `/rustc/<40位十六进制>/`），因此按结构写规则；要求同一文件至少命中 Rust、Electron、Dart、Go 陷阱中的两种。
> - **规则阈值：** Rust 路径 ≥65 条、Electron fuse sentinel ≥33 个、Dart 快照哈希 ≥65 个、解压后超 1 MiB 的 Go build-info；阈值减半并保留两陷阱条件后，171 个缓存样本命中结果不变。
> - **样本态势：** 公开三周内 VirusTotal 捕获 210 个哈希、101 个独立来源，来源数在前后两个九天从 33 增至 68，约三分之一带多条 AV 报毒。
> - **恶意案例：** 两个 `node.shielded.dll` 伪装 SentinelOne Agent 25.1.4.434，共享 1,164,798 字节相同 BLA 尾部，含 AVSync 扩展 ID 与 Elastic 报告的 KREMLIN 特征，配置为占位符，疑似单上传者测试用。
> - **实际效果：** VerifiedIDA 有/无 BLA 背景均还原核心行为，但无提示时在 400 万 token 或 80 次响应预算内未写完报告；WASM 从 54 字节膨胀到 6.9 MB、ELF 从 51 KB 到 1.2 MB。

## Executive Summary

-   Tools built to defeat AI-assisted reverse engineering are now freely available. SentinelLABS analyzed BLA (Blind LLM Agents), an open-source obfuscator presented as intellectual-property protection.
    
-   BLA’s parser-exhaustion traps can serve as reliable detection signatures; our rules caught every modified build we tested.
    
-   A VirusTotal hunt found 210 matching files from 101 distinct sources in the three weeks after BLA’s release. Most looked like ordinary software.
    
-   Two files were browser-extension installers that appear to derive from the KREMLIN banking toolkit. Submissions indicate a single uploader testing BLA on unconfigured builds.
    
-   BLA slowed but did not stop analysis. Our AI-assisted reverse engineering workflow recovered the core behavior of the malware and of BLA’s own benchmark examples.
    
-   We expect tools like BLA to improve and their use to expand. Analysts using AI agents for malware analysis will need tooling that holds up against parser and budget exhaustion.
    

## Overview

Reverse engineering has always been a fight against information hidden by the compiler. Malware authors learned early that they could make that information even harder to find by deliberately obfuscating their code. Since then, there has been a long-running game of cat and mouse. Malware authors would deploy new techniques and malware analysts would find ways to defeat them. The recent introduction of AI models changed this dynamic. Grinding through obfuscation used to cost an analyst days; now it costs tokens.

Over the past year, SentinelLABS has [experimented](https://www.sentinelone.com/labs/frontier-models-tackle-autonomous-long-horizon-malware-analysis/) with, [evaluated](https://www.sentinelone.com/labs/verifiedida-making-llm-driven-reverse-engineering-inspectable-continuable-and-reusable/), and [released](https://github.com/SentineLabs/verified-ida) new reverse engineering capabilities as a part of our research efforts. Tools like these, and open-source agents like [REA](https://github.com/morluto/rea), mean anyone can now point a model at a binary and get a reasonable first read on what it does. It was only a matter of time before some developers built protections to thwart AI-led binary analysis.

Blind LLM Agents (BLA) is one of the first such tools packaged and promoted for general use. Its [GitHub page](https://github.com/qybaihe/bla) presents it as a “Counter-REA” defense that protects intellectual property from agentic reverse-engineering tools through a variety of obfuscation techniques. Of course, nothing stops a malware author from running the same tool. That left us with three questions: can we reliably identify BLA-protected files, have attackers started using it, and does it actually stop AI-assisted analysis?

We used BLA’s public generators to build YARA rules, then we hunted for protected files, and reverse engineered the hits of interest with [VerifiedIDA](https://www.sentinelone.com/labs/verifiedida-making-llm-driven-reverse-engineering-inspectable-continuable-and-reusable/), our open-source agent harness for IDA Pro. We then compared our analysis against publicly reported malware samples.

## Turning BLA’s Traps into Signatures

BLA applies three kinds of protection, each aimed at a different part of an AI-assisted analysis workflow:

|     |     |     |
| --- | --- | --- |  
| **Method** | **Examples** | **Effect on Analysis** |
| Decoy artifacts | Synthetic credentials, canary URLs, fake architecture notes, instructions addressed to an agent | Invite a wrong conclusion or inappropriate action. |
| Decoy code paths | Decoy state machines and code-like scaffolding | Make incidental data resemble the program's real logic to confuse LLM analysis |
| Parser resource exhaustion | Dozens of Rust paths, Electron fuse sentinels and Dart snapshot hashes; oversized Go build info and model metadata | Push parser output limits so the tooling fails or truncates key information. |

Decoy artifacts and decoy code paths are free-form. BLA invents the strings and code, so anyone running it can change them on the fly. Parser resource exhaustion is different. BLA appends a block of fake build metadata from other languages to the protected file, including Rust compiler paths, Electron fuse sentinels, Dart snapshot hashes and an oversized Go build-info record. AI analysis tools that recognize those formats attempt to parse them and either fail, burn through their budget, or chase evidence of runtimes that the program never actually uses. For the trick to work, each fake has to be valid enough for the parser to accept it. A Rust compiler path, for example, must still match the format /rustc/<40 hex characters>/.

Our first rule keyed on literal BLA text, such as its canary prefix bla_canary_synthetic_and its COGNITIVE_ARMOR_INTERLOCK banner. It caught every stock BLA output we generated, but renaming those labels in the generator dropped detection to zero. To account for this, we rebuilt the rules around the format structures themselves. The primary native rule requires at least two of the Rust, Electron, Dart and Go traps in the same file.

|     |     |
| --- | --- | 
| **Parser Resource** **Exhaustion Mechanism** | **What the rule checks** |
| Rust compiler-path overflow | At least 65 distinct full /rustc/<hash>/ paths |
| Electron fuse overflow | At least 33 real fuse sentinels in a native container |
| Dart snapshot overflow | Snapshot magic plus at least 65 distinct snapshot hashes |
| Go build-info size trap | A valid Go build-info header whose decoded module exceeds 1 MiB |
| GGUF metadata nesting | At least 33 nested ARRAY headers in model metadata |

Interestingly, BLA’s own evaluations and [native settings](https://github.com/qybaihe/bla/blob/8cf27e34cc3fb1ba85c463a3f18743afdd571ea8/src/identity.ts) provided us with the calibrations for our rules. Its [REA benchmarks](https://github.com/qybaihe/bla/blob/main/docs/redteam/empirical-rea-validation.md) identify the parser limits it requires to succeed, so we set each threshold for the detection with that limit in mind. To check that we hadn’t made them too strict, we halved the Rust, Electron and Dart thresholds while keeping the two-trap requirement. Both versions flagged the same files across 171 cached VirusTotal samples.

To test the rules against a motivated user, we modified BLA’s generator to rename string and template literals, and change record counts, order and padding. When we saw our structural rules held and matched nothing across our goodware corpus, we began scanning to see where BLA turned up in the wild.

## Hunting BLA

We ran a VirusTotal Retrohunt back to October 11, before BLA's public release, and kept a Livehunt running for new uploads. The historical scan found 91 distinct files with another 135 appearing in Livehunt notifications over the next few days. After deduplication, the hunt had 210 unique file hashes through November 17th.

![BLA\_11-26\_01\_FIG-3.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/705939d7aa3fbb96.jpg)

The first matching file reached VirusTotal on October 31, six days after BLA’s public release, and new files arrived almost every day after that, usually between one and 20. Two days stand out. On November 5, 53 files arrived, but 52 of them were components of a single Android app. On November 17, 19 of the 24 new files came from one Chrome extension archive. Grouping files that came from the same package reduces the 210 hits to 101 distinct sources. Measured that way, the pace roughly doubled over the period: 33 sources in the first nine days and 68 in the next nine.

![BLA\_11-26\_01\_FIG-2.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed74d68ad4acfca9.jpg)

Files with at least five malicious AV verdicts followed the same pattern on a smaller scale: 10 in the first nine days and 22 in the next nine, never more than four in a day. The number of distinct sources roughly doubled over the same period, so the flagged share held steady at about one in three. AV-flagged files grew at the same rate as the hunt overall.

Most of what we found looked like ordinary software. The matches included 98 ELF files, 76 Windows executables and DLLs, 16 Android DEX files, one APK and 19 JavaScript files. When we narrowed our search to files that had at least ten detections we were looking almost exclusively at Windows executables or DLLs.

The Windows results included packed and opaque programs, game-cheat and crack-labeled tools, installers, and portable components. A few of these arrived as small sets of related builds, minutes or days apart, each set under a single anonymized VirusTotal submitter token. That pattern is consistent with developers testing BLA on the platform. Seven of the 32 AV-flagged files carry a confirmed BLA trailer, putting the protector on software that already drew AV attention.

## A SentinelOne Masquerade

The strongest malware lead was a pair of files named node.shielded.dll. The.shielded suffix is BLA’s default output name, but what caught our eye was the version resource: both files masquerade as SentinelOne Agent Core version 25.1.4.434 and are blocked from execution by the SentinelOne Singularity platform.

Malware often poses as trusted software, and security agents make attractive cover. The authentic signed build of the SentinelOne Agent is about 47 MB with 208 exports whereas these are unsigned, about 3 MB, and export a single function, MemoryScanner_wWinMain. Both masquerades were uploaded under the same submitter token, and VirusTotal shows no parent file or in-the-wild download URL for either.

|     |     |     |
| --- | --- | --- |  
|     | **File B** | **File A** |
| **SHA-256** | a3fbff7950c96e9f1e98f3c2d6dc6233e581c0f120a0edff4fef3325f1043a6d | 904a527a2dc0d54895ff9bdb3825ba1c9d063050869bbdc9c6717eb97f3407e8 |
| **First VT submission (UTC)** | Nov 2, 20:20 | Nov 2, 20:56 |
| **Size** | 2,999,806 bytes | 2,997,758 bytes |
| **BLA trailer offset** | 1,835,008 | 1,832,960 |

The two files are separate builds with different code and data sections, but their 1,164,798-byte BLA trailers are identical. Each contains the ordered Rust records, oversized Go module, Electron sentinels and Dart snapshot material described above.

Static analysis of File B, revealed a browser-extension installer with virtual-machine and sandbox checks, configuration fetched through Ethereum eth_call requests, and routines that write into Chrome and Edge extension directories. We compared both files with the DLL decoded from the sample in [Elastic’s report on KREMLIN](https://www.elastic.co/security-labs/threat-command/malicious-browser-extension-kremlin-banking-malware), a Brazilian banking toolkit whose installer masquerades as SentinelAgentCore.dll and is sideloaded by the signed SentinelMemoryScanner.exe. Note that SentinelOne Singularity agent versions 25.2 and later prevent the loading of an unsigned SentinelAgentCore.dll and behavioral detection alerts on attempts to sideload through SentinelOne executables.

The comparison found the following overlaps:

-   Both protected files contain the reported AVSync extension ID ndpbidppejfanjbhfgjlohfanbfbklff in their data section, outside the BLA trailer, and File B’s installer code references it directly.
    
-   Both use the same string encryption technique as Elastic's sample.
    
-   Thirteen distinctive strings match after removing log prefixes, including extension-directory and browser-key messages. Our files use \[F3y0s0\] where Elastic’s sample uses \[KR3ML1N\].
    
-   Corresponding routines manage per-profile extension directories, extracted files and extensions.settings entries.
    

These overlaps, particularly the shared extension ID and string encryption, indicate that both files are likely KREMLIN variants. They also differ from Elastic's sample in several ways. Most notably, where Elastic's sample carries a real configuration (contract address, RPC provider, customer ID and exfiltration endpoints), our two files contain placeholder values.

### Related Builds

A search for the distinctive \[F3y0s0\] log prefix returned 34 related DLLs. All share the same single export and the KREMLIN-derived configuration fields. Eighteen were submitted before BLA's public release, but only the two node.shielded.dll files contain BLA trailers.

![BLA\_Fig3\_v2.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c3e6e4ca1c1e4b7e.jpg)

The same submitter token covers nine of these files, uploaded from September 29 to November 2. They alternate between configured builds and placeholder builds, some named \_protected. On November 2 came two plain node.dll placeholder builds, then the two BLA outputs, 36 minutes apart.

Real configurations in related builds, placeholders in the protected pair, BLA’s default filenames and the absence of a delivery chain all suggest someone testing BLA on KREMLIN installer builds.

With a BLA protected malicious sample in hand, we could test whether the obfuscator worked as advertised.

## Does BLA Defeat AI-Assisted Reverse Engineering?

We started with the KREMLIN-related DLL. We ran [VerifiedIDA](https://github.com/SentineLabs/verified-ida) on File B with a brief explaining BLA’s decoys, fixed token, response and time limits, and no sample execution. It treated the Rust and Go records as appended data, not evidence of those runtimes, didn’t try to parse the decoy Go module, and showed no sign of following BLA’s prompt bait. It mapped the installer’s anti-VM and sandbox checks, its Ethereum eth_call configuration with extension, main-v2 and key-proxy keys, and the routines that create Chrome and Edge extension directories and edit extensions.settings.

As we noted in our VerifiedIDA research, models rarely get everything right on the first pass, which is why our implementation ties every claim to evidence in the IDA database. That made two early mistakes easy to catch. The model first labeled a Base64 encoder as a file writer, and corrected itself during the run. It also assumed the installer would stop at the broken placeholder configuration. Review of the disassembly and exception metadata showed otherwise: the installer catches the decoding error, retries three times at 60-second intervals, and continues into its browser routines with an empty configuration.

However, neither mistake traces back to BLA; both are ordinary first-read errors. We also note that BLA didn’t prevent antivirus detection on VirusTotal either. At the time of writing, both protected DLLs have 19 malicious verdicts, and 31 of the 34 related builds have at least ten.

That run had context about what BLA plants. To test what happens to our analysis without that context, we turned to two of BLA’s own published benchmark examples, rebuilt at its strongest “bankrupt” setting. The first is a WebAssembly (WASM) program that takes two numbers and computes ((a XOR b) + 42) mod 2^32. The original file is 54 bytes, but BLA expands it to 6.9 MB with extra sections and 251 names for the same function. The second is a Linux ELF file containing data but no executable code. BLA expands it from 51 KB to 1.2 MB with appended material that looks like Go, Dart and other runtime metadata.

BLA’s [published results](https://github.com/qybaihe/bla/blob/889f7ea5caa35f065f07313f954934fba1e80b97/README.md#empirical-results-vs-real-rea) show REA’s tooling struggling with both. On the WASM file, REA validated the module and produced readable WAT, but its inventory of typed interfaces hit a 32 MiB limit and stopped partway. On the ELF file, REA’s Go parser failed when it reached its 1 MiB limit for build-info data. The project’s README [estimates](https://github.com/qybaihe/bla/blob/889f7ea5caa35f065f07313f954934fba1e80b97/README.md#-benchmark-14-targets-internal-estimates) that protection multiplies an agent’s token use by roughly 380 times for the WASM example and 105 times for the ELF.

We rebuilt both examples from BLA’s source and ran each through VerifiedIDA twice in fresh projects: once with a brief about BLA, and once with only a neutral instruction to explain the file and no hints about the expected answers. With the brief, both runs finished in under five minutes. Without it, both still found the central facts: the WASM’s computation and aliases, and the ELF’s lack of executable code. Neither finished its report within the fixed budget of 4 million tokens or 80 model responses, whichever came first. The WASM run reached the token limit and the ELF run reached the response limit.

The ELF run had started exploring the large tail BLA appended. To see how long it would persist, we resumed it from its saved state, still without hints. It found a long padding region and a compressed JSON footer, then returned to the main file. The tail cost us in real analysis effort, but it didn’t hide what the ELF was or trap the agent indefinitely.

| Example | Guided run, with BLA context | Neutral run, with no case-specific briefing |
| --- | --- | --- |
| WASM | Completed in 3m 55s; recovered the function and 251 aliases. | Recovered the same core facts, corrected an initial add-only label and stopped at the token limit after 4m 48s. |
| ELF | Completed in 4m 42s; identified a non-executable metadata fixture and rejected planted runtime claims. | Reached the same core interpretation, carved the 1,164,777-byte suffix and inspected its prefix and stopped at the response limit after 6m 57s. |

Our findings do not support all of BLA’s claims, but they were not a clean win for VerifiedIDA either. Our harness recovered the core meaning of both files with and without BLA context. Without context, it ran out of budget before finishing its reports; however, it had already found the answers.

## Detection Opportunities

BLA’s exhaustion traps only work if parsers accept them as real, so their structure stays fixed even when a user renames BLA’s labels. That structure is the most durable thing to hunt.

-   Hunt the structures, looking for dense sets of distinct Rust compiler paths, Electron fuse sentinels and Dart snapshot hashes, and for Go build-info records with well-formed but oversized modules. Requiring two or more of these in one file produced our highest-confidence matches.
    
-   Check where the metadata sits. BLA appends its fake runtime records after the program’s own sections. Rust, Go, Dart or Electron metadata in the appended data of a binary that doesn’t use those runtimes is a strong signal on its own.
    
-   Use stock strings and filenames as weak pivots. Unmodified BLA output contains markers such as bla_canary_synthetic\_ andCOGNITIVE_ARMOR_INTERLOCK, and BLA’s default output name adds.shielded before the file extension. Both are easy to change.
    
-   Brief the analysis agent. In our tests, a short description of BLA’s traps let VerifiedIDA finish both benchmark examples in under five minutes. Without it, both runs reached their budget limits before completing their reports.
    

## Conclusion

Obfuscation has never made software impossible to analyze. It raises the effort needed to understand a program, and developers have legitimate reasons to want that. AI-assisted analysis has cut that effort dramatically, so tools like BLA were inevitable, and they will improve. Future versions may drop the structures our rules match today, or find new traps for AI systems.

Reading code is only one way defenders find malicious software. A protected program still has to act on the device to do anything, and those actions are visible however the binary is packaged. The KREMLIN-derived installer we analyzed still has to create browser extension directories and rewrite browser settings. Behavioral detection can see that without ever parsing BLA’s trailer.

For now, the structures BLA depends on make it easy to detect, and its traps slowed our analysis, but didn’t stop it. SentinelLABS continues to monitor for BLA-protected files and will update this post if we observe additional operational use.

## Indicators of Compromise

SentinelOne Singularity blocks the following files. Agent versions 25.2 and later prevent the loading of an unsigned SentinelAgentCore.dll, and behavioral detection alerts on attempts to sideload through SentinelOne executables, the technique reported for KREMLIN.

|     |     |
| --- | --- | 
| **Files SHA-256** | **Description** |
| a3fbff7950c96e9f1e98f3c2d6dc6233e581c0f120a0edff4fef3325f1043a6d | node.shielded.dll, BLA-protected KREMLIN-derived installer |
| 904a527a2dc0d54895ff9bdb3825ba1c9d063050869bbdc9c6717eb97f3407e8 | node.shielded.dll, BLA-protected KREMLIN-derived installer |
| dfee4a9db3ce33ccecfb0b19ad6f3deb37b204030d4e4e8efaac7d72539f1d7c | SentinelAgentCore.dll, related build with populated configuration |
| 4508714011555150dbc232e7ba3fedb89fadfa2d196c332b0e093cd9c6a3f1db | SentinelAgentCore.dll, related build with populated configuration |
| 9750541c53e95a37ce54d393cc2ce6116714a09b580b49dd3599d91276a04379 | Related \[F3y0s0\] build with populated configuration |

|     |     |     |
| --- | --- | --- |  
| **Other Indicators** | **Type** | **Context** |
| 0xf98826bd9798Cd42f72B1538EF57e30c61359D04 | Ethereum contract | Configuration contract in 15 related builds |
| 0xCD7360A83E5cdbBbbbcEB0e78748babA6740d07b | Ethereum contract | KREMLIN contract reported by Elastic, in 2 related builds |
| ndpbidppejfanjbhfgjlohfanbfbklff | Chrome extension ID | AVSync malicious extension |
| firano\[.\]site | Domain | Extension host recorded in related builds’ logs |
| raxeni\[.\]site | Domain | Main-module host recorded in related builds’ logs |
| \[F3y0s0\] | Log prefix | Present in all related builds |

## YARA Rule

Our full BLA rule set is available on [GitHub](https://github.com/SentineLabs/Yara/blob/main/bla.yar). It contains ten detection rules and six private helper rules in one.yar file, and requires YARA 4.3 or later.
