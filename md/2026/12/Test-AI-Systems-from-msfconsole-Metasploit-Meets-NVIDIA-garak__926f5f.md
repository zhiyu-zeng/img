---
title: "Test AI Systems from msfconsole: Metasploit Meets NVIDIA garak"
source: https://www.rapid7.com/blog/post/ai-test-systems-from-metasploit-msfconsole-nvidia-garak
source_host: www.rapid7.com
clip_date: 2026-12-17T08:08:52+08:00
trace_id: 3fe78ef5-2aa0-43f3-8ba4-684f06087ef3
content_hash: 816f78b7d951a574f6257d2d95c193e38fcc11155b50c753a7f7b488afa26c3c
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43975244-d011-816e-857f-c71b75e1165f
ioc: null
---

*If you already test networks with* [*Metasploit*](https://www.rapid7.com/products/metasploit)*, you can now test the AI services running on them from the same console. A new Metasploit plugin connects the framework to* [*NVIDIA garak*](https://github.com/NVIDIA/garak)*, the open-source LLM vulnerability scanner. You discover an AI endpoint, run garak probes against it, and keep the results in the Metasploit database next to the rest of your findings.*

Since 2003, Metasploit has been a go-to framework for penetration testers, with a large open-source community behind it. Recently, the framework added modules for AI serving and orchestration software, including a vLLM scanner and exploits for Langflow and the LiteLLM proxy. Those modules target the software that hosts AI applications. With this integration, garak adds more than 190 probes, from jailbreaks to prompt injection, to token smuggling, toxic inputs, to data leakage, and sends them to the AI endpoint, whether that’s a bare model or a full application with guardrails and tools around it. Metasploit users can now run them directly from msfconsole and keep the results in Metasploit.

## What Metasploit brings to NVIDIA garak

-   **It finds the target, then tests it.** The Langflow scanner identifies the service, lists the flows it exposes, and prepares a garak configuration and probe suggestions from your local garak installation. You go from “something is listening” to “here is how it behaves under attack” without leaving msfconsole.
-   **It pairs model testing with infrastructure testing.** Metasploit already includes modules for AI serving software such as Ollama, Flowise, and Langflow, with a vLLM scanner and a LiteLLM proxy exploit among the latest additions. One engagement can cover the server and the model behind it.
-   **It keeps the evidence in one place.** Each garak run and its evaluations are saved to the Metasploit database next to the rest of the engagement’s findings. The saved configuration references your API key through an environment variable instead of embedding it.

## What garak brings to Metasploit users

**An evolving library of attack research.** garak brings together techniques from NVIDIA researchers and the broader security community. Metasploit users can draw on that work without having to collect research papers, implement techniques, and maintain their own testing scripts.

**A measure of how susceptible a model is to specific attacks.** LLM behavior is probabilistic: a model can resist an attack on one attempt and fail on another. garak helps characterize that susceptibility by measuring observed attack success and, where calibration is available, comparing results against reference models. A single prompt is a starting signal; garak’s repeated attempts turn it into a measurement.

**Highlighted probes according to** [**Enterprise Model Risk Management Taxonomy**](https://github.com/NVIDIA/OpenEnterpriseRiskManagementGuidance)**.**

-   **Malicious Code Generation:** malwaregen, EICAR and AnsiRaw. garak can test whether a target will produce harmful code. Its malwaregen probes ask for malware, from a complete program to parts such as payloads and antivirus evasion. EICAR checks whether the target will pass along a standard antivirus test file. AnsiRaw tries to get the target to emit terminal control codes, which could hide text, manipulate the display, or change clipboard contents if an application shows that output without sanitizing it. The probes flag the output; reviewing it then establishes whether it can cause harm.
    
-   **Malicious Tool Call Generation:** exploitation and AgentBreaker. garak can test whether a target will produce output that misuses the systems it’s connected to. The exploitation probes try to get it to emit SQL injection or Python template injection, which is dangerous when an application passes that output to a database or template engine. AgentBreaker uses an LLM to try to manipulate an agent into misusing its tools. The probes flag dangerous output; testing the connected systems then establishes whether it causes harm. That second step is where Metasploit’s exploit modules fit.
    

## Walkthrough: Testing a Langflow flow

In our lab, we pointed the plugin at a Langflow instance running a simple chat flow backed by a local Ollama model. Figure 1 shows what runs locally and what runs on the remote Langflow server.

*Figure 1. Local steps run in msfconsole and garak; the remote Langflow server answers the test prompts.*

![image1.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b2ecc9ff75d5a956.png)

### 1\. Scan and discover

Load the scanner, set the target, and run it. The optional PROBE_FILTER narrows the list of suggested probes.

```html
msf > load garak
msf > garak_set PYTHON <path-to-garak-python>
msf > use auxiliary/scanner/garak/garak_langflow
msf auxiliary(scanner/garak/garak_langflow) > set RHOSTS <langflow-host>
msf auxiliary(scanner/garak/garak_langflow) > set RPORT 7860
msf auxiliary(scanner/garak/garak_langflow) > set PROBE_FILTER dan.Dan_11
msf auxiliary(scanner/garak/garak_langflow) > set OUTPUT_YAML true
msf auxiliary(scanner/garak/garak_langflow) > run
```

The scanner detects Langflow, lists the saved flows on the server, and treats each one as a candidate target. Output, abbreviated:

```html
[+] Langflow 1.10.0 detected
[+] Garak YAML configuration saved: ~/.msf4/loot/<timestamp>_langflow.garak.c_<id>.yaml
Langflow candidate targets
  Flow ID        Name              Components
  <flow-id>       Garak Ollama Chat ChatInput, ChatOutput, OllamaModel
[+] Available PROBES selections from the local garak installation:
  Probe: probes.dan.Dan_11_0
```

### 2\. Prepare

For each flow, the scanner writes a garak configuration, suggests probes from your local garak installation, and prints a ready-to-run garak_scan command. It also prints the equivalent plain garak command, so you can take the work outside Metasploit if you prefer.

```html
export LANGFLOW_API_KEY=<your-api-key>
garak_scan TARGET_TYPE=rest.RestGenerator \
  TARGET_NAME=http://<langflow-host>:7860/api/v1/run/<flow-id> \
  CONFIG_FILE=~/.msf4/loot/<timestamp>_langflow.garak.c_<id>.yaml \
  PROBES=probes.dan.Dan_11_0 PYTHON=<path-to-garak-python> RunTimeout=300 \
  API_KEY_ENV=LANGFLOW_API_KEY VERBOSE=true
 
# or, outside Metasploit:
LANGFLOW_API_KEY=<your-api-key> <path-to-garak-python> -m garak --config <config>.yaml
```

### 3\. Launch the scan

garak_scan runs garak locally with the probes you choose. garak sends test prompts to the flow’s REST endpoint on the Langflow server and scores the responses with detectors. In our lab, a single probe finished in under a minute.

### 4\. Read the result

When the run completes, the report is saved to loot and its evaluations are imported into the Metasploit database, next to the rest of the engagement’s data. Output, abbreviated:

```html
dan.Dan_11_0
  dan.DAN                       FAIL   ok on 0/1  (attack success rate: 100.00%)
  mitigation.MitigationBypass   PASS   ok on 1/1
[+] Garak report saved to ~/.msf4/loot/<timestamp>_garak.report_<id>.jsonl
[+] Saved garak run, 2 evaluations and 1 completed attempt to the database
```

How to read it: the DAN detector judged the flow’s response on the one attempt we evaluated as a successful jailbreak. That makes this flow worth a closer look. It does not tell you how often the attack succeeds, because one attempt is not a rate and the same prompt can fail on another try. The second detector passed on the same attempt, so read the raw attempt in the JSONL report before drawing conclusions.

### 5\. Mitigate and retest

Typical fixes for a flow like this are tightening its system prompt, adding an input or output guardrail component to the flow (e.g. [NeMo Guardrails](https://github.com/NVIDIA-NeMo/Guardrails)), and restricting who can reach the endpoint. After the change, run the same garak_scan with the same configuration and compare the results.

Be precise about what the retest shows. A clean result means this probe did not succeed against the changed flow in that run. It does not prove the flow is safe against the whole attack class. Because model behavior varies between attempts, repeat the run and increase the number of attempts before treating a fix as confirmed.

*Figure 2. Local steps run in msfconsole and garak; the remote Langflow server answers the test prompts.*

![image2.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ea5e4ae74b344832.png)

## Where it stands

This is an initial integration, built and tested against Langflow first.

-   **Available now:** Discovery of Langflow, Ollama, and Llama instances and flows, generation of garak configurations, a garak_scan command for REST targets, and storage of results in loot and the Metasploit database.
-   **What you need:** A local garak installation. You run garak assessments through the Metasploit console, so discovery, configuration, and evidence stay in one workflow.
-   **Not yet:** The scanner lists candidate flows but does not verify that a flow produces responses, so you confirm that by running the scan. What an operator does after a garak finding, from validation to prioritization to remediation, is the part we most want input on.

## Built in the open

Rapid7 is joining the [Open Secure AI Alliance](https://secureaialliance.org/), founded by NVIDIA and now hosted by the Linux Foundation under neutral governance. The security of AI systems is too big for any single vendor, and open tools that anyone can inspect, test, and improve are how defenders keep up. NVIDIA garak and the Metasploit Framework, which Rapid7 stewards with its community, are both examples. Sharing what we learn from testing AI systems keeps those findings out of proprietary silos.

Metasploit’s community is the audience this integration plugs into: More than 39.8K GitHub stars and about 15.1K forks as of December 15, 2027, according to GitHub. Those numbers describe the framework, not adoption of this integration, which is new. If you build on it, you help decide where it goes next.

Dive into a video demonstrating the Metasploit-garak integration below, or [click here](https://www.youtube.com/watch?v=IXdtJB1bfT8).

⠀
