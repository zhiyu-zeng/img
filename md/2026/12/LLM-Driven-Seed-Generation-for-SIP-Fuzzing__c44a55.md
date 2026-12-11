---
title: LLM-Driven Seed Generation for SIP Fuzzing
source: https://insinuator.net/2026/12/llm-driven-seed-generation-for-sip-fuzzing/
source_host: insinuator.net
clip_date: 2026-12-11T08:05:20+08:00
trace_id: f4379a2e-4d46-4d28-bae4-c302c89466ff
content_hash: e9559e1086ba99d6999f2ab2f19c355ceb60f457b12dddf9373c89d20f816012
status: synced
tags:
  - 协议分析
  - AI辅助逆向
series: null
feed_source: ERNW Insinuator
ai_summary: 用 RFC 文档做 RAG 检索、再用确定性工具校验，LLM 生成的 SIP 模糊测试种子在报文解析器上的覆盖率超过真实抓包流量（3.56% vs 2.64%）。
ai_summary_style: key-points
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43375244-d011-81ed-aef5-d43f6d1ebb81
ioc:
  cves:
    - CVE-2020-0022
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 用 RFC 文档做 RAG 检索、再用确定性工具校验，LLM 生成的 SIP 模糊测试种子在报文解析器上的覆盖率超过真实抓包流量（3.56% vs 2.64%）。
> 
> - **问题：** 直接提示 LLM 写种子会凭记忆编造不存在的头字段，产出高度集中在 `INVITE`，且结果随提示措辞波动；Black 等人的评测中不到 100 个 LLM 种子曾胜过 10 万+ 传统语料，但可复现性差。
> - **架构：** 从 IANA SIP 参数注册表反查 141 份 RFC/RTSP 文档，转 Markdown 后按章节切约 1500 字符块，标注协议、语法/示例/表格/散文类型存入 Qdrant；LangGraph 单 agent 配两个工具——检索知识库、用 `tshark` 校验，失败时回传具体拒绝原因只重写失败条目。
> - **种子质量：** 框架生成的 `INVITE` 含 77 个头和 SDP 体，`Accept-Contact`/`Request-Disposition`/`Feature-Caps` 等扩展头在 30 个抓包种子中 0 出现、30 个框架种子全有；全组共 107 种头字段 vs 抓包 16 种。
> - **评测结果：** reSIProcate `testSipMessage` 上 3.56% > 抓包 2.64% > few-shot 1.84%；`BasicCall` 与三星 `libsec-ims.so` 上仅与抓包持平（6.66% vs 6.95%、3.68% vs 3.67%），说明 RAG 约束的是报文字法而非呼叫状态逻辑。
> - **适用性：** 换 Claude Haiku 4.5 仍胜 few-shot 但幅度变小，弱模型受益更多；协议以 YAML profile 描述（如 RTSP），引擎无需改动；局限是种子长度偏大可能虚高覆盖率，且检索器处理"扩展 RFC 修改核心规则"的能力不足。

*This post accompanies [ERNW White Paper 81: RAG-Driven Seed Generation for Protocol Fuzzing](https://static.ernw.de/whitepaper/ERNW_White_Paper_81_RAG_Seed_Generation_1.0.pdf).*

Hi everyone! In this post I will cover my attempt at automating the boring part of mutation fuzzing, which is generating the input seeds. I will show you how I attempted to build a framework to generate such seeds utilizing LLMs and how the generated seeds compare to the usual ones.

It started with colleagues at ERNW, who were fuzzing implementations of the SIP protocol. SIP sets up voice and video calls. It runs in office phone systems, in video conferencing and in every phone that makes calls over 4G or 5G, where the phone parses SIP messages coming in from the network. That makes SIP parsers a valuable target. While talking to [my colleague Jan](https://insinuator.net/authors/jan-ruge/) about his project, I saw how much of the work went into building good input messages for the fuzzer by hand. Out of curiosity I gave a few of those messages to a chatbot and asked for more. Some of what came back used headers I had not seen in our captures. Generating synthetic data from real documents is common practice in AI, and for network protocols the real documents are the RFCs. That raised the question of whether an LLM could read the RFCs and write the fuzzing seeds for us, taking one more manual step out of the fuzzing loop.

## Why Fuzzers Need Good Seeds

But what does a fuzzer even do? Say you want to grow a crop that survives harsh and unpredictable weather. You start with *seeds* of varieties you know will grow. A *harness* will help you plow the field where the seeds should go. After planting them, you start cross-breeding the strains and allow them to mutate. Most of the mutants die, but eventually one of them survives something you never expected.

A coverage-guided fuzzer works in a very similar way. You prepare the initial input seeds and use a software harness that points the fuzzer at the part of the program you care about. Then the fuzzer mutates the initial seeds and keeps every input that reaches new code. The goal is to find inputs that crash the program. The figure below shows the loop.

![Figure 1: The loop of a coverage-guided fuzzer](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/95bbfbf7af59180b.png)

Figure 1: The loop of a coverage-guided fuzzer

But a fuzzer can only refine what it starts with, so it depends heavily on the quality of its seed corpus. If the seeds only cover the usual requests, the mutations stay close to them and the fuzzer never gets far from the boring parts of the parser.

Building such a seed corpus takes time and energy from security researchers. It needs someone who has studied the specifications and knows the protocol’s variants well enough to cover a large spectrum. The usual approach is to capture real traffic. That is quick to do, but real traffic is dominated by a handful of methods and headers, so the corpus covers what devices send every day and little of what the protocol actually allows. The capture below shows a complete call. It needs only three request methods, `INVITE`, `ACK` and `BYE`, plus a few status responses.

![Figure 2: A real SIP call captured in Wireshark](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4572aaaad78dfa8b.png)

Figure 2: A real SIP call captured in Wireshark

The rules of network protocols are written down in documents called RFCs. They are in plain English, spread over many documents and updated by later ones. For SIP, RFC 3261 [1](#fn:1) is the core, and more than a hundred related RFCs add methods, headers and parameters. Nobody reads all of them for a fuzzing project.

## Why Not Just Ask an LLM?

The obvious idea is to simply ask an LLM for seeds. Black et al.[2](#fn:2) tried exactly this, asking different models for seeds with plain prompts and comparing the results against conventional corpora. In their evaluation, fewer than 100 LLM-generated seeds beat a corpus of more than 100,000 conventional inputs. The model writes from what it remembers about the protocol, so this is cheap and easy to set up.

That memory is also the weak spot. A model that writes from memory invents headers that do not exist, and the parser rejects the message. It repeats what it has seen most often, which for SIP means a lot of `INVITE` requests, so the variety we want in a corpus never shows up. The result depends on how the prompt is worded and changes from one run to the next. Much of the research in this area also spends its effort on finding the best model, instead of making the generation itself reliable.

The model has almost certainly read the RFCs already, but it remembers them the way we remember a book we read years ago. The gist and the famous scenes stick, while the exact grammar of an obscure extension header does not. Pasting all the RFCs into the prompt does not fix that. Apart from the sheer size, models are bad at using information buried in the middle of a long context [3](#fn:3). The model needs the right part of the spec, at the moment it writes.

So my proposal is to stop relying on what the model remembers and ground the generation in the specification. Retrieval-Augmented Generation (RAG) [4](#fn:4) is built for this. Before the model writes, a search looks up the passages most relevant to the request in a database and adds them to the model’s context. The seeds then follow the actual specification instead of the model’s vague memory of it.

The left side of the figure below shows the basic version [5](#fn:5). Indexing happens once up front. The documents are cut into small chunks and stored in a vector database, where texts with similar meaning lie close to each other. From then on, each request passes through three steps:

-   **Retrieve:** search the database for the chunks most relevant to the request.
-   **Augment:** add those chunks to the prompt, next to the request.
-   **Generate:** the LLM writes its answer with the relevant text right in front of it.

The right side shows the advanced version, which adds steps before and after the search. One of them, reranking the results so the best chunks come first, is part of the framework below.

![Figure 3: Naive and Advanced RAG (Gao et al., 2024)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0269fd0614435b4a.png)

Figure 3: Naive and Advanced RAG ( Gao et al., 2024 )

Two more pieces make this dependable. A deterministic tool checks every seed before it enters the corpus, so a hallucinated message is caught and sent back instead of ending up in the fuzzer. And the model itself becomes a replaceable part that any LLM can fill. What comes out is still only a directory of files that drops into an existing fuzzing setup.

## How the Seed Generator Works

The figure below shows the whole path, from the RFCs to a directory that [AFL++](https://github.com/AFLplusplus/AFLplusplus) can read.

![Figure 4: From the RFCs to a seed corpus for AFL++](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f4f303bfcec99a03.png)

Figure 4: From the RFCs to a seed corpus for AFL++

The first job is to turn the RFCs into something you can search. I started from [IANA’s SIP Parameters registry](https://www.iana.org/assignments/sip-parameters), which lists every SIP method, header and option code together with the RFC that defines it. I downloaded those RFCs, plus the RTSP specifications for a second protocol, 141 documents in total. They came as HTML and were converted to Markdown, which keeps the heading structure and makes it easy to drop the legal boilerplate.

The documents are far too large to hand to a model as a whole, so they are cut into chunks of about 1,500 characters along their sections. Each chunk remembers where it came from and is tagged with its protocol and with whether it holds grammar, an example, a table or plain prose. The chunks go into the vector database [Qdrant](https://qdrant.tech/). A single entry looks like this:

```json
{
  "id": "00142f73-0dfa-520e-8e7c-529b5d0520ff",
  "payload": {
    "text": "As an example, the Accept-Contact header field ... would be converted to the following feature predicate ...",
    "metadata": {
      "source": "rfc3841.md",
      "protocol": "sip",
      "rfc_number": 3841,
      "section_title": "Caller Preferences for the Session Initiation Protocol (SIP) > 8 . Mapping Feature Parameters to a Predicate",
      "chunk_idx": 58,
      "content_type": "prose"
    }
  }
}
```

At its core, the generator is one LLM with two tools, wired together as a single agent in [LangGraph](https://github.com/langchain-ai/langgraph). Everything the model has read and written stays in one context, and the model decides for itself when it needs to look something up. The parts that have to be exact are not left to the model. They are tools that behave the same way every time.

The first tool searches the knowledge base. The agent asks a targeted question, such as the syntax of the `Via` header’s branch parameter, and can ask specifically for a grammar rule, an example message or a summary table.

The second tool checks every candidate with [Wireshark](https://www.wireshark.org/). Its SIP dissector is mature and widely trusted, so there was no need to write a new SIP parser. Each seed is wrapped in a packet capture and dissected by `tshark`, and the result goes through a few checks, such as the mandatory headers and the empty line after them. Every seed ends up as `ok`, `invalid` or `anomaly`, a soft violation such as a `CSeq` that does not match within a call flow. Anomalies are kept on purpose. A message that is *almost* right is often exactly what you want to throw at a parser.

The two tools run in a loop. The agent retrieves context, writes a batch of seeds and hands it to the validator. Seeds that pass are stored and never generated again. For the ones that fail, the agent gets tshark’s exact rejection reason and rewrites only those. The prompt also asks the model to rotate methods across a batch, because otherwise it happily produces ten slightly different `INVITE` s. The model only gets autonomy where it is actually needed, which is writing the messages. Everything around it is deterministic.

Nothing in the engine is specific to SIP. A protocol comes in as a YAML profile, like this shortened RTSP one:

```yaml
name: RTSP
display_name: Real Time Streaming Protocol

knowledge_base:
  kb_protocols: [rtsp, sdp]   # keep queries off the SIP documents

mandatory_headers: [CSeq]
valid_methods: [DESCRIBE, ANNOUNCE, GET_PARAMETER, OPTIONS, PAUSE, PLAY,
                RECORD, REDIRECT, SETUP, SET_PARAMETER, TEARDOWN]
min_method_diversity: 4
start_line_pattern: "^(DESCRIBE|ANNOUNCE|...|TEARDOWN) (rtsp://[^ ]+) RTSP/1\\.0"

tshark:
  dlt_dissector: rtsp
  fields: [rtsp.method, rtsp.url, rtsp.status, rtsp.cseq, rtsp.session]
```

Adding RTSP took this profile and a small function that pairs each response with its request. The engine itself was not touched.

## Does It Produce Better Seeds?

We compared three groups of 30 SIP seeds each:

-   **Control:** real captured traffic, partly from public collections.
-   **Few-shot:** the same LLM, prompted with example messages, without retrieval or validation.
-   **Framework:** the pipeline described above.

The difference is easiest to see in a single seed. This is part of a framework `INVITE`:

```text
INVITE sip:bob@example.com SIP/2.0
Via: SIP/2.0/UDP client.example.com:5060;branch=z9hG4bK79e209f8-1
...
Supported: path, gruu, replaces
Proxy-Require: precondition, sec-agree
Security-Client: ipsec-ike;q=0.1
Security-Verify: ipsec-ike
P-Access-Network-Info: 3GPP-E-UTRAN-FDD;utran-cell-id-3gpp=12345678901234567890
Accept-Contact: *;require="g.3gpp.intervalue"
Reject-Contact: *;exclude="mobility"
Request-Disposition: sequential,fork
Feature-Caps: *;+g.oma.sip-im
Geolocation-Error: <http://location.example.com/err1>
...
Content-Length: 828
```

The full seed has 77 headers plus a multimedia SDP body. Headers like `Accept-Contact`, `Request-Disposition` and `Feature-Caps` come from extension RFCs. None of the 30 captured seeds contains any of these three headers. Six of the few-shot seeds do, and all 30 framework seeds do. For comparison, here is the richest few-shot `INVITE` from the same run, shown in full:

```text
INVITE sip:target@127.0.0.1 SIP/2.0
Via: SIP/2.0/TCP 192.168.1.1;branch=z9hG4bK-030
Via: SIP/2.0/TCP 192.168.1.2;branch=z9hG4bK-030b
From: <sip:user@192.168.1.1>;tag=tag1
To: <sip:target@127.0.0.1>
Call-ID: id30@192.168.1.1
CSeq: 30 INVITE
Max-Forwards: 70
Content-Length: 98
User-Agent: Fuzzer
Content-Type: application/sdp
Allow: INVITE
Route: <sip:r1@127.0.0.1>
Record-Route: <sip:rr@127.0.0.1>
P-Asserted-Identity: <sip:ua@127.0.0.1>
Session-Expires: 1800
Min-SE: 900
Security-Verify: ipsec
Identity: 30
Alert-Info: <sip:a@127.0.0.1>
Resource-Priority: qos1
```

It looks reasonable at first glance. But it claims a 98-byte SDP body that is not there, and it stops right after the last header. We will come back to that second point. Across all 30 seeds per group, the framework seeds use 107 different header fields. The captured traffic uses 16.

To measure the seeds without the randomness of a fuzzing campaign, every seed is *replayed* once against a target, and we count which code it reaches. The targets were two harnesses for the open-source [reSIProcate](https://github.com/resiprocate/resiprocate) stack and a closed-source Samsung IMS library. `testSipMessage` only parses single messages. `BasicCall` runs a complete call, so it also exercises dialog state.

| Target | Control | Few-shot | Framework |
| --- | --- | --- | --- |
| reSIProcate `testSipMessage` (branches, mean per seed) | 2.64% | 1.84% | **3.56%** |
| reSIProcate `BasicCall` (branches, mean per seed) | **6.95%** | 2.70% | 6.66% |
| Samsung `libsec-ims.so` (basic blocks, relative) | 3.67% | 2.78% | **3.68%** |

On the message parser, the framework comes first. The lead also holds for the corpus as a whole and not just the average seed (4.5% against 3.0% for control). On the call-flow harness and on the Samsung library, it ties real traffic. That fits what retrieval gives you. It grounds the *syntax* of a message, not the logic of a call.

We also swapped the generator. With Claude Haiku 4.5 instead of the self-hosted Qwen 3.5 model, the framework still beat few-shot, but by less. Grounding seems to help a weaker model most, and the self-hosted model with the framework reached the highest coverage of all. You do not need an expensive frontier model for this.

Two caveats. The framework seeds are much longer than the captured ones, so part of their lead on the message parser may simply be due to size. And none of the few-shot seeds ends its headers with the empty line that SIP requires, the second point from the seed above, so the real captures are the fairer comparison. The white paper covers these limits in detail [6](#fn:6).

## Build Your Own

Everything here is built from off-the-shelf parts, so you can rebuild it from this post. You need an OpenAI-compatible inference endpoint, an embedding model, a Qdrant instance, `tshark` and `text2pcap`, and the RFCs of your protocol. Together they cover the searchable knowledge base of the RFCs, the agent with its search tool and validator, and the loop that keeps what passes. Keep the protocol details in a configuration file like the RTSP profile, and the same design works for other text protocols.

It pays off most when the target is a parser dominated by message syntax and you have little real traffic for it. Think rarely used methods and headers, vendor extensions, or a parser nobody has tested much. If you already have a large set of captures and the code under test is mostly about state, your captures will probably do just as well. In practice the two reach different code, so the best corpus is likely both. And replay the corpus against your actual target before starting a long campaign. A seed that passes tshark can still be rejected by a different parser. That is how we found the framing defect in the few-shot group.

If you would rather not start from scratch, stay tuned. I plan to release the source code of the framework soon.

There is still room for improvement. The retriever struggles when an extension RFC changes a rule from the core spec, and following those references is the obvious next step.

The lesson I took away from the whole project is simple. The LLM got useful once I stopped trusting what it remembers and built tools around it. Make it read the sources, but only the parts that matter. Check its work with something deterministic. Treat it like a junior colleague who needs guidance and the right tools to deliver promising results.

Cheers,

Saif

* * *

We have also published other work on fuzzing, for example:

-   [Vulnerabilities in GNU Readline Fixed](https://insinuator.net/2020/10/vulnerabilities-in-gnu-readline-fixed/)
-   [fpicker: Fuzzing with Frida](https://insinuator.net/2021/03/fpicker-fuzzing-with-frida/)
-   [CVE-2020-0022 an Android 8.0-9.0 Bluetooth Zero-Click RCE – BlueFrag](https://insinuator.net/2020/04/cve-2020-0022-an-android-8-0-9-0-bluetooth-zero-click-rce-bluefrag/)

If you’re interested in our LLM-assisted fuzzing work, feel free to [contact us](https://ernw.de/en/contact.html).

1.  J. Rosenberg et al., “SIP: Session Initiation Protocol”, RFC 3261, 2002. [https://www.rfc-editor.org/rfc/rfc3261](https://www.rfc-editor.org/rfc/rfc3261) [↩](#fnref:1 "return to article")
    
2.  G. Black, V. M. Vaidyan and G. Comert, “Evaluating Large Language Models for Enhanced Fuzzing: An Analysis Framework for LLM-Driven Seed Generation”, IEEE Access, vol. 12, 2024. [https://doi.org/10.1109/ACCESS.2024.3484947](https://doi.org/10.1109/ACCESS.2024.3484947) [↩](#fnref:2 "return to article")
    
3.  N. F. Liu et al., “Lost in the Middle: How Language Models Use Long Contexts”, Transactions of the Association for Computational Linguistics, vol. 12, 2024. [https://aclanthology.org/2024.tacl-1.9/](https://aclanthology.org/2024.tacl-1.9/) [↩](#fnref:3 "return to article")
    
4.  P. Lewis et al., “Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks”, NeurIPS, 2020. [https://arxiv.org/abs/2005.11401](https://arxiv.org/abs/2005.11401) [↩](#fnref:4 "return to article")
    
5.  Y. Gao et al., “Retrieval-Augmented Generation for Large Language Models: A Survey”, arXiv:2312.10997, 2024. Figure 3 is taken from this survey. [https://arxiv.org/abs/2312.10997](https://arxiv.org/abs/2312.10997) [↩](#fnref:5 "return to article")
    
6.  [ERNW White Paper 81: RAG-Driven Seed Generation for Protocol Fuzzing](https://static.ernw.de/whitepaper/ERNW_White_Paper_81_RAG_Seed_Generation_1.0.pdf) [↩](#fnref:6 "return to article")
