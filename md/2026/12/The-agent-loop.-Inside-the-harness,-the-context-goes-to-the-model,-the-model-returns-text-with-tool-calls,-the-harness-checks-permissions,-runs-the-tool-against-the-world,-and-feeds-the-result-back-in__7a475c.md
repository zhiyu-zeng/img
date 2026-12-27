---
title: The agent loop. Inside the harness, the context goes to the model, the model returns text with tool calls, the harness checks permissions, runs the tool against the world, and feeds the result back in
source: https://0xeax.com/agent-vs-harness
source_host: 0xeax.com
clip_date: 2026-12-27T08:56:47+08:00
trace_id: 40948663-1f17-447d-b0e0-2e1faa868d4f
content_hash: eeb1e7d851f937026c8f20ddd595a734af713d18df72709049013fbbce94347d
status: synced
tags: []
series: null
feed_source: 0xEAX·底层RE
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44375244-d011-8112-b00b-c5c94a19975f
ioc: null
---

> **Read from docs, not run.** The product details below come from each project's own docs and READMEs, read in December 2026 (Hermes Agent and OpenClaw on 2026-12-27, Orca on 2026-12-20). I haven't installed Hermes, OpenClaw or Orca. Config keys and defaults are as documented at those dates, and these projects ship daily, so check before you rely on one.

## The short version

> **agent = model + harness** (+ the instructions, memory and skills it carries)

An **agent** is the whole working system that goes after a goal in a loop. It decides, acts, looks at the result, and decides again.

A **harness** is the software around the model. Everything in that system except the weights.

A model on its own reads text and writes text. Some of that text says "please run `ls -la` ", but the model can't run anything. Something else has to parse that request, decide whether it's allowed, run it, and paste the output back in. That something is the harness. So everything an agent can actually *do*, and every limit on what it does, comes from the harness.

This is why so many products called "agents" ship no model at all. You bring the model, they bring everything else.

## What a harness does

The agent loop. Inside the harness, the context goes to the model, the model returns text with tool calls, the harness checks permissions, runs the tool against the world, and feeds the result back into the context. The model box is small; everything else is the harness. HARNESS context system prompt, memory, skills, history, results model text in, text out (the only non-harness bit) permissions allow? ask a human? sandbox or host? tools shell, files, browser, MCP servers send tool call run result the world your disk your repo your accounts a VM, if lucky surfaces: TUI, app, Telegram, cron

One turn of the loop. The model is one box in it; the harness is the rest.

| Job | Examples |
| --- | --- |
| Runs the loop | send the context, parse the model's tool calls, execute them, feed the results back |
| Provides tools | shell, files, browser, MCP servers, phone APIs |
| Enforces permissions | approval prompts, allowlists, sandbox or host, who is allowed to approve |
| Manages context | the system prompt, compaction, when skills and memory files get loaded |
| Provides surfaces | terminal UI, desktop and mobile apps, chat channels, cron, subagents |

None of those rows involve the weights. Swap the model and every row stays the same.

## Real products, sorted

| Product | What it is | Model |
| --- | --- | --- |
| Claude Code | harness | Claude. Claude Code plus Claude is the agent you talk to at the prompt |
| Hermes Agent (Nous Research) | harness, marketed as an agent | any provider you plug in |
| OpenClaw | harness, marketed as an agent | any provider you plug in |
| Orca | a layer *above* harnesses: it launches Claude Code, Codex and ~33 other CLI agents as workers | none |
| [NVIDIA NOCA](https://0xeax.com/what-is-nvidia-noca/) | computer-use harness | pluggable |

Hermes and OpenClaw are the clearest case. Both are self-hosted daemons that give you memory files, `SKILL.md` skills, cron jobs and a gateway to Telegram, Slack, WhatsApp and the rest. Both have "agent" in the pitch. Neither ships a model. Nous does train its own Hermes LLMs, but those are a separate product, and Hermes Agent runs on OpenRouter, OpenAI, Anthropic or any OpenAI-compatible endpoint.

## Why the words blur

**Products get named for what users experience.** You chat with something that runs commands for you. From the outside that's "an agent", so the box gets called one even though half of the agent comes from somewhere else. I don't think this is dishonest. It's just the word people search for.

**Harnesses nest.** OpenClaw treats Claude Code and Codex as "harness plugins" it can sit in front of. Orca goes further and runs whole harnesses as workers, each in its own git worktree, with a coordinator handing out tasks. So in Orca you have a harness (Orca) driving a harness (Claude Code) driving a model (Claude). "Harness" names a role in the stack, not one fixed layer.

Harnesses nest. Orca is the outer box. Inside it are worker boxes: Claude Code wrapping Claude, and Codex wrapping a GPT model. Each inner harness has its own permissions. ORCA (worktrees, coordinator, bots) worker 1: Claude Code its own permission mode Claude worker 2: Codex its own approval policy GPT model

Three harness layers around two models. Each layer has its own idea of what's allowed.

**The model isn't always the only brain.** Hermes' default approval mode, `smart`, sends each dangerous-looking command to a *second* model call that rates the risk. Low risk gets auto-approved, clearly dangerous gets auto-denied, and only the uncertain ones reach you. That judge is a model, but it lives inside the harness, as part of its permission system. So even "the model decides, the harness executes" isn't quite clean.

## Why the difference matters

The harness decides most of the safety and behaviour that people end up blaming on the model.

Take one local open-weight model and put it in two harnesses, configured as their docs describe:

-   **Hermes with `approvals.mode: manual` and `backend: docker`.** Every dangerous command waits for a human, and commands run inside a container.
-   **OpenClaw on its defaults.** Sandboxing is off, `exec.security` is `full` and `exec.ask` is `off`. The model has a shell on the host and nothing prompts anyone.

Same weights, same prompt. In one case a bad `rm` waits for you to say no. In the other it just runs. And OpenClaw is reachable from paired chat channels, so "the host" can mean "the host, from a Telegram DM". To be fair to OpenClaw, its docs are upfront that approvals "reduce accidental damage" and aren't a security boundary, and the sandbox is one config block away. It's the default I'm pointing at, not the capability.

Hermes isn't the safe one by default either, by the way. Its default backend is `local`, which is your host, and its default approval judge is another LLM. I picked the Hermes config above on purpose. That's the point: the setting is in the harness.

Orca is the same story one layer up. Its chat permission defaults to "Full access", and new bots inherit that. Its own security page tells you to switch to "Ask for approval" for any bot other people can reach.

Two things follow.

**Judging an agent means judging its harness separately.** "It runs Claude" or "it runs GPT" tells you almost nothing about what it will do to your machine. Look at the harness defaults first:

-   where commands run (host, container, remote VM)
-   who approves them (you, nobody, another model)
-   what it sends home (OpenClaw's daily update check and Orca's PostHog telemetry are on by default)
-   what it imports (Hermes' setup wizard offers to copy in your `~/.claude` memory and skills, and it pre-selects that if it finds the directory)

**Judging a model as an agent needs a fixed harness.** If you compare two models for tool calling, and one runs in Claude Code while the other runs in some framework you found on GitHub, you've measured two harnesses. Some of what looks like "this model is bad at tools" is the harness mangling the tool schema, truncating the output, or compacting away the instruction the model needed. Pick one harness, keep its settings fixed, and change only the model. Then the model is the variable.

## How I use the words now

-   "Agent" for the running thing as a whole: this model, in this harness, with these instructions.
-   "Harness" for the software, whatever the product page calls it.
-   And when someone says "the agent deleted my files", my first question is which harness, and what its approval setting was. The model asked. The harness said yes.
