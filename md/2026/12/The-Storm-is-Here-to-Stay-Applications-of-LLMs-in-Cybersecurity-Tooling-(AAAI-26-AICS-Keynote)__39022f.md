---
title: "The Storm is Here to Stay: Applications of LLMs in Cybersecurity Tooling (AAAI-26 AICS Keynote)"
source: https://spaceraccoon.dev/the-storm-is-here-to-stay/
source_host: spaceraccoon.dev
clip_date: 2026-12-28T08:15:17+08:00
trace_id: 473d8b21-799a-45da-b138-189b8861c782
content_hash: 973be12224f308f95ef5c72afb0b6db112e5698bc63699a957ef99c0a5b5a1a7
status: synced
tags: []
series: null
feed_source: spaceraccoon·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44475244-d011-817e-acd9-cab7e2f9373c
ioc: null
---

At the start of 2026, I gave the [AAAI-26 cybersecurity workshop](https://aics.site/AICS2026/program.html) keynote and prototyped an [automated AI-assisted hacking framework](https://www.hack.gov.sg/2026/hack-a-ton/) that topped Singapore’s VDP leaderboard in weeks.

Now, at the end of the year, I’m re-sharing that keynote with no added hindsight or insight, just as a snapshot of a year of rapid change in cybersecurity. The contours of the new endgame are only just beginning to take shape.

Here’s to 2027.

![Eugene Lim at AAAI AICS](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3224d378f7f90cf9.webp)

## A Walk Down Memory Lane

AI isn’t new to cybersecurity. Classifiers, anomaly detection, and other applications have been in use for a long time. However, the advent of the transformer architecture in generative AI greatly expanded the scope of opportunities.

To provide context, allow me a trip down memory lane. Back in 2020, when OpenAI released GPT-3, you may recall the alarmist headlines as the public encountered natural language output for the first time. There was an equally vocal contingent of critics pointing out inherent weaknesses, from hallucinations to context limits.

However, early technical users quickly caught onto its promise for breaking open problem spaces once reserved for specialised systems and humans. Crucially, OpenAI released an API that simplified access to these capabilities for a range of general use cases.

As an early adopter, I recognised the potential for GenAI to solve typical cybersecurity use cases from social engineering to detection and reverse engineering. In 2021, at [DEF CON](https://defcon.org/html/defcon-29/dc-29-speakers.html#lim) and [Black Hat USA](https://www.blackhat.com/us-21/briefings/schedule/#turing-in-a-box-applying-artificial-intelligence-as-a-service-to-targeted-phishing-and-defending-against-ai-generated-attacks-22925), my team presented research on productionising these early GenAI services in spearphishing workflows and synthetic text detection. We also highlighted the need to strengthen AI safety mechanisms to prevent abuse.

Around that same time, we contributed to [Technical Reference 99:2021](https://ntu.edu.sg/research/research-hub/news/detail/ntu-researchers-and-ai-leaders-launch-landmark-standard-for-ai-security) with the Singapore Standards Council, a set of guidance standards for the safe deployment of AI systems. We focused on typical threats like inference, poisoning, and extraction attacks, including malware detection use cases.

## Beyond Phishing: Code Review and Reverse Engineering

The potential of GenAI goes far beyond naive text generation. In 2021, I began [exploring more impactful use cases](https://spaceraccoon.dev/down-the-rabbit-hole-unusual-applications-of-openai-in-cybersecurity-tooling/) that could transform manual workflows:

1.  **Security Code Review:** This is essentially formal verification. In practice, the industry is inundated with alerts; the real value is in prioritising these findings at scale.
2.  **Reverse Engineering:** This is arguably a form of machine translation. It seeks to convert low-level machine code into something human-legible. Since compilation is a lossy process that strips function names and comments, GenAI offers a path forward where purely deterministic approaches fail.

At that time, GPT-3’s completion-oriented interface was poorly optimised for these scenarios, often producing incorrect results with complete confidence. However, the vision was clear: GenAI could eventually augment tools built on formal verification and symbolic analysis with **non-deterministic semantic approaches**.

![Screenshot of GPT-3’s classic interface performing security code review.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/18b5dffbe114b63d.webp)

So much has changed in just five years. In 2020, a Black Hat talk exploring AI in information operations declared it was “The calm before the storm.” [A year later at Black Hat USA](https://i.blackhat.com/USA21/Wednesday-Handouts/US-21-Lim-Turing-in-a-Box-wp.pdf), my team confirmed that **“The Storm is Here.”**

Today, many of our early explorations appear remarkably naive, yet prescient. The ecosystem has improved to the point where some are now comfortable with fully agentic, closed-loop workflows.

## From Syntactic and Symbolic to Semantic

Most industry-standard code scanning tools (like **Semgrep** or **CodeQL**) are built on **Abstract Syntax Trees (ASTs)** to perform taint analysis. These have their roots in academic research into parsers, formal verification, and other domains, and indeed Semgrep and CodeQL originated from academia. However, these tools will hit their natural limits, which are essentially the limits of the **Halting Problem**.

To illustrate this, consider **sanitizers** and **propagators**. Every taint analysis tool must identify them to trace data flow. However, in modern, expressive languages, there are infinite ways to express these flows.

```javascript
const escape = require('my-custom-util');

function handleRequest(req, res) {
  const userInput = req.query.id;
  
  // A custom propagator the tool doesn't recognize
  const container = { payload: Buffer.from(userInput).toString('base64') };
  
  // A custom sanitizer the tool doesn't trust
  const cleanId = escape.checkAndStrip(Buffer.from(container.payload, 'base64').toString());

  eval("console.log(" + cleanId + ")");
}
```

Furthermore, developers use complex frameworks (like NestJS) that add “syntactic sugar” or magic abstractions. These make programming easier for humans but harder for static scanning tools.

```javascript
// A service that is injected at runtime
@Injectable()
class AuthService {
  execute(query) { return db.execute(query); }
}
@Controller()
class UserController {
  constructor(private readonly authService: AuthService) {}

  @Get()
  search(@Query('id') id: string) {
    return this.authService.execute(id); // Where does this go?
  }
}
```

Finally, standard formal verification often fails to account for real-world business logic, such as missing authorization checks.

```javascript
// GET /api/invoice/:invoiceId
async function getInvoice(req, res) {
  const { invoiceId } = req.params;
  const user = req.user;

  // Is there an auth check? Yes.
  if (!user) return res.status(401).send("Unauthorized");

  // Does the flow reach a database query? Yes.
  const invoice = await db.Invoices.findOne({ id: invoiceId });

  // Semantic Failure: Does this invoice actually belong to this user?
  res.json(invoice);
}
```

## The Semantic Advantage in Reverse Engineering

Reverse engineering is still program analysis, but dealing with compiled binaries instead of source code. Similar to static code analysis, much of current tooling is built on academic foundations. Decompilers lift machine code to intermediate representations, while recent (meaning in the last decade) tooling like angr has focused on symbolic execution.

One gap in symbolic execution is **Path Explosion**. Even a simple `strlen` function can trigger a path explosion. Tools like angr handle this by “stubbing” these functions manually with **SimProcedures**, tedious work that often fails to cover edge cases.

LLMs address this by providing the missing semantic understanding. For example, a logging function in a decompiled binary might explicitly name a function for us; a deterministic engine cannot make that connection on its own (except with custom scripts), but an LLM can.

```c
sub_401230(param1, param2) {
// …
switch(uVar28) {
  case 1:
    input_obj = jso_from_string(&DAT_00323540);
    if (input_obj == 0) {
      puVar32 = &DAT_00323540;
      // this seems like the real function name…
      msg_debug(0,0x10,3,"tdpd_build_discovery_app_packet",0x717,
                "[TDPD][Error] invalid json string = %s",&DAT_00323540,puVar14);
      jso_add_int(0,"error_code",0xffffffff);
    }
```

## The Path Forward: Context Crafting and Middleware

The most effective tools today avoid “zero-shot” solutions. Instead, they focus on enriching the context provided to LLMs using traditional tools. We are seeing a pattern where LLMs are used only for what they excel at (NLP tasks) while “solved” tasks like AST generation are left to traditional tool calls.

-   **DARPA’s AI Cyber Challenge:** The Trail of Bits team behind Buttercup (2nd place winner) built a hybrid agentic system using tree-sitter and LibFuzzer. They didn’t feed the codebase directly into the LLM; they used tree-sitter to generate queryable context.
-   **Google’s OSS-Fuzz:** Their team highlighted the importance of providing specific context (function definitions, type definitions, cross-references) rather than attempting a zero-shot approach to writing fuzzing harnesses.
-   **CSIT’s [AETHER](https://medium.com/csit-tech-blog/aether-ai-engine-to-help-engineers-reverse-csit-tech-blog-b721380bd1c3):** This plugin for Ghidra and IDA Pro uses a workflow-like approach to strictly limit the LLM to specific tasks. In addition, it adds context like function call references to improve accuracy.

There are three key improvements made by middleware. First, converting or compressing information into context for LLMs. Second, subdividing and restricting the action space for LLMs. Finally, adding tools for proof-based verification of LLM outputs.

## Practical Constraints: Cost and Context Rot

Two major concerns could limit wider adoption:

1.  **Token Economics:** Current token price declines may be subsidised. If monetisation shifts toward advertising or ecommerce, the availability of capable models for security tooling may be threatened.
2.  **Context Rot:** Performance declines as inputs grow. Anecdotal evidence suggests a practical reasoning limit of tokens for leading models. This necessitates narrow, specialised use cases rather than sprawling, autonomous “hackbots.”

It remains to be seen whether this is a hard capability ceiling of models or whether it will eventually be solved by more capable models without the need for additional middleware.

## The Storm is Here to Stay

Cybersecurity is, at its heart, the Halting Problem. This is good news: it means I’ll still have a job. Engineering is about making necessary trade-offs between prioritisation, false positives, cost, and safety in light of these hard limits.

LLMs address many gaps in traditional tooling, but they possess their own. Revising our statement from five years ago: The Storm is Here to Stay. The future of our field lies in hybrid approaches, augmenting the deterministic reliability of traditional tools with the semantic power of LLMs.
