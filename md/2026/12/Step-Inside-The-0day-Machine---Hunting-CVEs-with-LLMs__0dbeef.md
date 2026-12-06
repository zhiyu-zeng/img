---
title: Step Inside The 0day Machine - Hunting CVEs with LLMs
source: https://blog.zsec.uk/hunting-cves-with-llms/
source_host: blog.zsec.uk
clip_date: 2026-12-06T08:57:54+08:00
trace_id: 126fefc9-c5d1-4345-a946-47026697e908
content_hash: e25d9980bd2e47910ecfc7db6b718e20e790edba347cedef5614cbbc1947ece8
status: synced
tags:
  - 漏洞分析
  - AI辅助逆向
series: null
feed_source: zsec·逆向安全
ai_summary: 大型语言模型流水线把从选择目标、准备 PoC 到提交报告的整个漏洞挖掘过程组织起来，作者借此把名下 CVE 从 4 个增加到 16 个，但坚持 AI 的产出必须逐条人工证伪后才算数。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42e75244-d011-81df-b0f5-c337683bbc87
ioc:
  cves:
    - CVE-2017-3528
    - CVE-2020-5980
    - CVE-2026-110454
    - CVE-2026-110455
    - CVE-2026-110456
    - CVE-2026-110457
    - CVE-2026-110458
    - CVE-2026-110459
    - CVE-2026-14362
    - CVE-2026-33582
    - CVE-2026-33809
    - CVE-2026-33812
    - CVE-2026-55110
    - CVE-2026-5740
    - CVE-2026-5755
    - CVE-2026-77551
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 大型语言模型流水线把从选择目标、准备 PoC 到提交报告的整个漏洞挖掘过程组织起来，作者借此把名下 CVE 从 4 个增加到 16 个，但坚持 AI 的产出必须逐条人工证伪后才算数。
> 
> - **产出构成：** 16 个 CVE 中，6 个是 Go 内存耗尽类问题，8 个来自 Ubiquiti，其中又有 6 个位于 UniFi Protect AI Key，这些漏洞串联成一条能够达到 RCE 的攻击链；多数来自附带保密协议（NDA）的众测项目。
> - **流水线设计：** 先给目标打分并侦察，再进入“狩猎”阶段（用 RAPTOR 做静态分析并大规模 fuzz），产出先放进 `hallucinations/`，只有通过四道门才移入 findings：PoC 能够编译、能在干净快照中复现、结果可利用、普通用户或未授权状态可触发；报告由 AI 起草、作者重写，从不自动提交。
> - **两条挖掘路线：** 库优先是选择位于底层且解析数据的库，用结构合法的输入做 fuzz，查明哪些使用方会把外部字节送进解析器，并在实际产品中复现，然后向上游报告补丁；硬件优先是 SSH 登入目标并清点服务，下载固件并与在线系统比对，摸清 Web 攻击面，再逆向追踪从请求入口到危险点的路径，并回到设备上亲自证伪。
> - **固件与补丁对比：** 镜像镜像通常是使用 zstd 压缩的 SquashFS；流程依次用 `grep -abo hsqs` 取得偏移、用 `dd` 切分镜像、用 `unsquashfs` 解开；用 `dpkg/status` 中的 Package、Version 字段做 diff，判断哪些包发生变化；比较原生二进制时只对 `.text` 段做哈希；JavaScript 经过压缩后，函数名会在每个构建版本中被重命名，因此只能靠日志字符串做比对锚点。
> - **赏金四检 B1–B4：** 先查厂商文档，判断是否属于预期功能；再发一个无害的只读请求做探测；然后对照通告、CVE 与历史报告；最后用自己的账号和自有硬件，从最弱的攻击者位置实测；四项全部通过前，一律按幻觉处理；单点 CVSS 会掩盖由多个漏洞串联而成的链，因此严重性按“未授权可达或系统性影响”来判断。

![Step Inside The 0day Machine - Hunting CVEs with LLMs](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4a59e2d2763c3c97.jpg)

This is the third post in what has accidentally become a series on using Large Language Models (LLMs) for vulnerability research and better understanding execution flow when bug hunting. The [first one](https://blog.zsec.uk/bullyingllms/) covered the Model Context Protocol (MCP) servers and the lab behind my hunting setup, along with the rule that every finding is a hallucination until a working proof of concept says otherwise, and the [second](https://blog.zsec.uk/harnessing-harnesses/) moved up a level to the harness, the orchestration layer that decides which model runs with which context and when it should stop and hand control back to me.

This one follows a target all the way through the pipeline. When I wrote the MCP post I had four CVEs to my name, two of which predate any of this ([Oracle in 2017](https://blog.zsec.uk/cve-2017-3528/) and [NVIDIA in 2020](https://blog.zsec.uk/nvidia-cve-2020/)), and the list below now has sixteen and continues to grow, so something is clearly working but now that everyone has access to AI and LLMs the differentiating factor is having a backing in understanding how to prompt and when something it kicks out is nonsense.

Most of these came through bug bounty programmes, and those programmes come with NDAs, so I can't write about how to exploit the bugs themselves and for several of them I can't say much beyond what's in the public advisory. That said,, what I can write about is the process behind the hunt, the tooling I've built to run it, the lessons that cost me time and a few of the rabbit holes I disappeared down along the way.

## The State of Play

I keep an updated list of my CVEs over at [https://blog.zsec.uk/cve-record/](https://blog.zsec.uk/cve-record/) and at the time of writing here's where I'm at:

| CVE | Vendor | Description | CVSS | Risk |
| --- | --- | --- | --- | --- |
| CVE-2017-3528 | Oracle | Oracle E-Business Suite vulnerability | 4.7 | Medium |
| CVE-2020-5980 | NVIDIA | Local privilege escalation via DLL hijacking in NVIDIA-SMI | 7.8 | High |
| CVE-2026-5740 | Mattermost | Unauthenticated remote denial of service via insufficient validation of MessagePack-encoded WebSocket frames before memory allocation | 7.5 | High |
| CVE-2026-5755 | Mattermost | Authenticated denial of service through out-of-memory exhaustion via crafted file upload | 6.5 | Medium |
| CVE-2026-14362 | HashiCorp | Denial of service in memberlist via crafted gossip push/pull state message causing excessive memory allocation | 4.9 | Medium |
| CVE-2026-33582 | Apache Software Foundation | Out-of-memory denial of service in Apache Answer via crafted TIFF upload | 6.5 | Medium |
| CVE-2026-33809 | Go  | Out-of-memory denial of service in the Go image library via malicious TIFF data | 5.3 | Medium |
| CVE-2026-33812 | Go  | Excessive memory allocation / out-of-memory denial of service in the Go image library via malicious SFNT data | 6.1 | Medium |
| CVE-2026-55110 | Ubiquiti | Cross-Origin Resource Sharing (CORS) misconfiguration in UniFi OS | 7.5 | High |
| CVE-2026-77551 | Ubiquiti | Broken access controls and RCE | 9.1 | Critical |
| CVE-2026-110454 | Ubiquiti | Improper access control in UniFi Protect AI Key allowing access to internal resources through the device | 5.3 | Medium |
| CVE-2026-110455 | Ubiquiti | Command injection in UniFi Protect AI Key via improper input validation | 8.1 | High |
| CVE-2026-110456 | Ubiquiti | Improper access control in UniFi Protect AI Key allowing conditional access to internal resources through the device | 5.3 | Medium |
| CVE-2026-110457 | Ubiquiti | Path traversal in UniFi Protect AI Key disclosing information about files on the device | 3.7 | Low |
| CVE-2026-110458 | Ubiquiti | Path traversal in UniFi Protect AI Key allowing files on the device to be created or truncated | 3.7 | Low |
| CVE-2026-110459 | Ubiquiti | Improper access control in UniFi Protect AI Key leading to information disclosure, unauthorized changes and denial of service | 8.6 | High |

Six are memory exhaustion bugs in Go codebases and eight are Ubiquiti, six of them in the UniFi Protect AI Key as they were part of a chain to reach remote code execution.

## My Pipeline End-To-End

![Step Inside The 0day Machine - Hunting CVEs with LLMs](https://blog.zsec.uk/content/images/2026/12/image.png)

Excalidraw is the best! - Pipeline flow

Each stage has its own prompt and passes structured artefacts to the next, as described in the harness post, and [harness-kit](https://github.com/ZephrFish/harness-kit?ref=blog.zsec.uk) is the public template that I've built a lot of if off of. The servers and lab are in the MCP post.

### Picking a Target

The bounty intelligence MCP scores each target first and the known-defence database marks down targets already found hardened. That pushes the pipeline towards widely shipped software that few researchers look at: OEM agents, system utilities, open source libraries nobody fuzzes(but people are starting to fuzz now), and home and office appliances.

Recon maps what an attacker can reach and how it is reachable, known as what steps and tools might be required to reach in and pull the surface apart. The Hunt phase takes most of the compute (fuzzing, static analysis and agents testing narrow hypotheses), and much of the static work runs through [RAPTOR](https://github.com/gadievron/raptor\)?ref=blog.zsec.uk) which is good for a multitude of triage and first pass work, great work from the creators of it as it's an excellent harness that continues to grow.

Everything the hunt produces goes into `hallucinations/` until it passes the four gates (Gate 0 to Gate 3): a PoC that compiles, reproduction in a clean snapshot, an exploitable result, and a trigger that works as a standard user(or from a certain perspective i.e. unauth or network layer for the Ubiquiti bug bounty finds). The reporting MCP drafts the disclosure and I rewrite it so that it makes sense and has the correct reproduction steps. Nothing is submitted automatically, as programmes are already drowning in AI-generated reports and I'd rather pass something I've done myself and sign off because AIs have a tenancy to cheat in certain flows in that they'll fabricate steps to pass a test which is that of hunting bugs.

The final step in the pipeline is the knowledge loop, which takes lessons learnt and feeds it back into the knowledge base so that iterative patch diffing and similar technologies can be reviewed quicker and triaged.

## Dual Approach

Every 2026 CVE came from one of two routes. Both are how I worked before, but now LLMs and agents do the wrangling and remembering.

![Step Inside The 0day Machine - Hunting CVEs with LLMs](https://blog.zsec.uk/content/images/2026/12/image-1.png)

The library-first and hardware-first routes as five steps each, with the library route's dependent search and product reproduction done mostly by agents

### Library First

The flow from library is mostly manual with human in the loop interactions and guidance, some will call this a slower approach but I've found it to be far more accurate and malleable for hunting things out. The five stages it flows through are as follows:

1.  Pick a library that parses data and sits underneath a lot of other software
2.  Fuzz it with structurally valid input, then read the code around anything that crashes until the root cause fits in one sentence
3.  Find who uses it (for Go, the importers of the package) and whether a stranger can get bytes to the parser
4.  Reproduce the bug in a running product, as maintainers need that, not a crash in a harness
5.  Report upstream with a fix, then to each product where it reproduced

### Hardware First

Whereas the hardware findings are much more involved as with Ubiquiti hardware on hand, the order was:

1.  SSH into the box and list what services are listening and binaries on box
    1.  Download the relevant firmware for the hardware and review the live system against the firmware
2.  Map the exposed web surface, with and without a session
3.  Reverse in depth, with RAPTOR doing many of the static passes and me following requests from listener to sink by hand
4.  Take every claim back to the box and try to disprove it there so that certain conditions are met.

Building out a map of what exists allows a better understanding of potential attack surface and also a better understanding of what functions might be interesting to poke at.

## Go Go Gadget Supply Chain

The [MCP post covers](https://blog.zsec.uk/bullyingllms/) CVE-2026-33809 (TIFF decoder) and CVE-2026-33812 (font parser) in full. The parser reads a size or offset from the file and allocates memory from it before checking it against the real input length. Once you've seen it, you'll spot it wherever Go decodes a length-prefixed format.

![Step Inside The 0day Machine - Hunting CVEs with LLMs](https://blog.zsec.uk/content/images/2026/12/image-2.png)

One root cause, allocating from an untrusted length, branching through golang.org/x/image, a MessagePack decoder and memberlist to the six Go CVEs, with the pre-authentication Mattermost bug marked

The other Go entries have the same shape and approach:

-   Mattermost (CVE-2026-5755) and Apache Answer (CVE-2026-33582) are the TIFF decoder again, reached through uploads functions of tooling
-   Mattermost (CVE-2026-5740) is a different library with the same mistake. The MessagePack-encoded WebSocket frame is decoded before the authentication check, hence 7.5
-   HashiCorp memberlist (CVE-2026-14362) came from reviewing the gossip library itself, where push/pull state message sizes drive allocation

Fuzzing doesn't always pay as many will be aware of but it does give a broader understanding of something that may have otherwise not come to light. I executed over a billion executions through Mattermost's import validators and found nothing.

## The Ubiquiti Cluster

For exploitation I'll stick to the advisories. The work started in April 2026, on firmware that comes from a CDN in a proprietary container with no source or debug build.

The programme's rules set the priorities: Findings must reproduce on the latest build and supported hardware, on-device-only bugs are closed, factory-state bugs are informational at best and duplicates pay nothing.

### Getting to the Code

Most images wrap a `zstd-compressed` SquashFS root filesystem (you'll need a recent `unsquashfs`). I wrote a script to pull and walk the firmware catalogue, check hashes and unpacks each image (537 in the last pull). Getting to a root filesystem takes three commands:

```
OFF=$(grep -abo hsqs firmware.bin | head -1 | cut -d: -f1)
dd if=firmware.bin of=rootfs.sqfs iflag=skip_bytes skip="$OFF" bs=1M
unsquashfs -d rootfs rootfs.sqfs   
```

The services are Debian packages, so the first question for a new release is which ones changed and what changed in them:

```bash
diff <(grep -E '^(Package|Version):' old/var/lib/dpkg/status) \
     <(grep -E '^(Package|Version):' new/var/lib/dpkg/status)
```

That diff decides what gets read, depending on what gets listed out some of it won't open (encrypted application filesystems, kernel-only hub updates and one family mixing two MIPS instruction sets), and those are logged as coverage gaps, something to follow up on later. Stripped Go services keep function names in the line table, so scripts can recover route tables and flag routes without a permission check.

### Read What Ships in the Clear

Most of the eight Ubiquiti CVEs started in plain text (configuration, shell, Python or init scripts). Reversing followed in order to find chains and check neighbours to the files.

The UniFi OS CORS issue was in a configuration file, finding what it chained with meant decompiling the application behind it. The AI Key's services shipped as readable source, and device bugs come in batches, as a flawed access check in one handler is often repeated in the next. Initially, without an AI Key, I proved those bugs in a container built from the shipped packages with inference stubbed out, and said so (the programme now requires supported hardware for every step).

The critical one was confirmed on a retail unit I bought, starting from an init script. When the vendor's unit behaved differently, my hardware evidence was found to be a bad batch but equally highlighted a potential supply chain bug.

CVSS scores each bug alone, so two path traversals rate Low at 3.7 while the last access control issue is 8.6. That says nothing about combining them on one device to build out a critical attack chain.

### The Gates on a Device

On a device, Gate 3 per the hardware hunt, was applied to every Ubiquiti. What can an unauthenticated user or the lowest-privileged role reach? For bounty work I also replaced the four gates with four cheaper-first checks, B1 to B4:

-   B1, vendor documentation, is this documented as intended functionality? This stopped me reporting a "leaked key" that was a documented public client ID and "default hard-coded credentials" which were indeed intended for failover setup.
-   B2, read-only probe. Does one harmless request show the control changes anything?
-   B3, prior work. Advisories, CVE databases, disclosed reports and release notes
-   B4, live test. My own accounts on my own hardware, from the weakest attacker position that works

A claim stays a hallucination until all four pass much the same as my previous bug hunting efforts.

![Step Inside The 0day Machine - Hunting CVEs with LLMs](https://blog.zsec.uk/content/images/2026/12/image-3.png)

Claims move from hallucinations/ through either the original Gate 0 to Gate 3 or the bounty checks B1 to B4 into findings/, and are demoted if a later check fails

### When a Bulletin Lands

When the vendor publishes a bulletin, the pipeline diffs the vulnerable and fixed builds and checks whether a shelved lead of mine was credited to someone else. Rebuilds change metadata, so native binaries are compared on their code sections only:

```bash
# use an objcopy that understands the target architecture
objcopy -O binary --only-section=.text svc /dev/stdout | sha256sum
```

JavaScript is worse. Even after `js-beautify` the minifier renames every symbol per build, leaving only log strings and error messages as anchors (I learnt that by mistaking a renamed function for a removed one).

Across 59 CVEs in five bulletins, command injection and access control were about 60% of credited bugs. Fixes usually patch one handler and sometimes leave its neighbours, so each bulletin points at the next bug or another worth investigation.

![Step Inside The 0day Machine - Hunting CVEs with LLMs](https://blog.zsec.uk/content/images/2026/12/image-4.png)

The knowledge, disprove, variant, fix and bulletin loops, each with what triggers it, what it does and what it feeds back

The variant loop takes a confirmed root cause and goes looking for other code that reaches the same sink, while the bulletin loop is the only one that shows me my own mistakes.

A campaign that finds nothing still records what it covered as the auxiliary data is often useful in other chains.

## Lessons Learnt

Impact is downstream and often when a library is at fault, there are so many other bugs to be found (based on the Go bug I found that affected several products). Some packages using `golang.org/x/image` accept uploads from strangers, and following the dependency graph turned one finding into several reports. If you find something in a library, send a patch too (both x/image fixes went in as pull requests with the reports and were merged).

One privilege escalation worked against the firmware's sudoers file but not on a live device. Check the response body as well, as a 200 that looked like an authentication bypass turned out to be the index page, served for every path under that prefix.

Severity follows the weakest link, so I note whether each hop in a chain was executed, read at its definition or inferred. An open port is a listener until it gives an attacker something, and nothing is critical unless it works before authentication or has systemic impact. [To quote my previous post on Red Team reporting](https://blog.zsec.uk/below-the-waterline-reporting/):

> A Critical rating comes with expectations attached. Think quick remediation timelines, board briefings, people being pulled back off leave and possibly a regulatory notification (in some instances and contexts). If the finding doesn't justify that kind of response, it shouldn't be rated Critical.

> The rating should reflect what would happen if a real adversary pulled off the same thing. Rate everything high and you can give your client risk fatigue, where the label stops meaning anything for the findings that deserve it. Rate something down to avoid an awkward remediation conversation and you're letting the client down (sooner or later it'll cost you your credibility too). Equally, where a risk exists, sanity check it against the other findings. If the root cause or remediation is the same, combine them. A wise friend and ex colleague pointed out to me that each finding in a report adds work for someone on the client side. Reducing the amount of output from a report often helps solidify the impact of the findings, while also cutting overlap and redundancy.

## Where It Goes From Here

[harness-kit](https://github.com/ZephrFish/harness-kit?ref=blog.zsec.uk) is public, my RAG, bounty intelligence MCP and other servers stay private. I still make the calls on which crashes to chase and which targets to drop (and my own model is still in training). However, the knowledge base informs more of those calls now.

## Building Your Own

So do you want to build something similar? A smaller setup along these lines should work for you:

1.  Write down the scope, exclusions and accepted proof before recon
2.  Wrap your decompiler and fuzzer in one MCP server ([modelcontextprotocol.io](https://modelcontextprotocol.io/?ref=blog.zsec.uk) os great for covering the plumbing)
3.  Split work into stages with their own prompts that hand files on, starting from [harness-kit](https://github.com/ZephrFish/harness-kit?ref=blog.zsec.uk)
4.  Start with a target you can test end to end, like a parser library or a device you own.
