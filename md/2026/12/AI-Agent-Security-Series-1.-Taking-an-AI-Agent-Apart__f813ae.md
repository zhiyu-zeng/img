---
title: "AI Agent Security Series: 1. Taking an AI Agent Apart"
source: https://iamelli0t.github.io/ai-agent-security/01/
source_host: iamelli0t.github.io
clip_date: 2026-12-04T10:39:45+08:00
trace_id: a3ff52b0-9677-433a-8f7b-207dc6a93e45
content_hash: fbdb5bb8d95f1c4fe5fdc87bd72679d3031e7cb39cc1cf5d042f2c537ad4d7d6
status: synced
tags: []
series: null
feed_source: iamelli0t·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42c75244-d011-810f-87cb-f55cfd5b0a96
ioc:
  cves:
    - CVE-2025-53773
    - CVE-2025-59536
    - CVE-2025-61260
    - CVE-2026-12537
    - CVE-2026-50548
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Since 2025, mainstream coding agents have entered a period of frequent severe-vulnerability disclosures: Claude Code, Codex, Cursor, Gemini CLI, and GitHub Copilot have each produced vulnerabilities that a malicious repository can trigger remotely. In Claude Code’s CVE-2025-59536, once the user clicked through the trust dialog, hooks configuration shipped by a malicious repository executed without any per-command confirmation \[1\]; in Codex CLI’s CVE-2025-61260, project-local MCP configuration was auto-loaded, so cloning a single repository handed over execution and the GitHub token \[2\]; in Cursor’s DuneSlide (CVE-2026-50548/49), the sandbox write allowlist was built from model-supplied parameters, letting injected content point the allowlist at the sandbox executor itself \[4\].

In Gemini CLI’s CVE-2026-12537,.gemini/.env configuration carried by the repository was treated as trusted before the sandbox was established, ending in command injection in the container launcher \[5\]; in GitHub Copilot’s CVE-2025-53773, a malicious repository wrote autoApprove into settings, dropping the agent straight into fully automatic mode \[6\]. In September 2026, Codex disclosed two further sandbox escapes without CVE IDs, Heapjack and Overpatch, whose shared root cause is that the sandbox’s enforcement mechanism lives in the same trust domain as the code it constrains \[3\].

The immediate root causes differ, spanning execution timing, configuration auto-loading, sandbox construction, trust evaluation, and allowlist parsing, yet the failures concentrate in a handful of components: configuration loading, permission checking, the sandbox boundary, and the framework’s own code. The concentration is not accidental; it follows directly from the agent’s internal structure. To answer why the failures land on exactly these components, the agent first has to be taken apart: what it consists of, which inputs can reach it, and how many checkpoints stand in between.

This is the first article in the AI Agent Security series. The series proceeds in one direction: derive the attack surfaces from the internal structure, then the attack paths from each surface, corroborating every step against public CVEs and writeups.

## The Fundamental Difference from Traditional Software: Input Participates in Decisions

Traditional software also deals with untrusted input: browsers parse web pages, mail clients parse messages, and attacker-controlled content enters systems every day. But in traditional software, data and program are separate: the input is data and does not participate in deciding what the program does next. A browser takes a chunk of HTML and renders it by logic written in advance; an attacker who wants control must first find a flaw in the parser or the memory management and turn data into control flow, which is the classical path of vulnerability research and by no means a low bar.

Agents change this premise: web content, issue comments, annotations inside dependency packages, and results returned by MCP servers all enter the agent and directly shape the next tool call and its arguments, as the model turns a piece of text it has read into a tool call; input stops being data and becomes decision input itself.

The difference between the two models:

Traditional software Untrusted input web page · email Parser strict format Program logic hard-coded Action render · compute data | control attacker must find a parser or memory flaw to turn data into control flow AI Agent Untrusted input web page · issue · MCP result Model reads content content → decision input Next tool call which tool · what args boundary removed content directly shapes decisions — no boundary between data and control

Input participating in decisions is the first fact; permissions are the second. A coding agent typically holds the developer’s full privileges, from reading and writing files and executing commands to using their credentials, and this is the product’s premise rather than implementation convenience: an agent that performs real work must hold the power to do it. The two facts together define the central question of agent security: untrusted content can influence decisions, and the execution of those decisions carries full privileges; what stands in between, and can it intercept effectively? Those defenses between input and execution are exactly what Agent security research studies.

The industry has a ready-made summary of this class of risk: the Lethal Trifecta \[7\]. It names three capabilities held simultaneously: exposure to untrusted content, access to sensitive data, and the ability to communicate outward. With all three present, an attacker can induce the agent to read sensitive data and send it out.

Attacker payload Agent context: one conversation (roles kept · no trust boundary) Sensitive data local files · credentials repo secrets External channel HTTP · comment · PR 1 3 2 untrusted content issue · web · MCP result exfiltration read All three present: attacker's content in, your data out, one session

The trifecta’s three conditions map onto the two facts above: untrusted content influencing decisions is the first fact, and full privileges make the other two usually hold (file reads are unrestricted by default, and the outbound channels, networked commands, MCP, and browsers, mostly sit outside the boundaries). It answers whether an attack chain can hold; where the break-in happens and why the defenses fail to intercept it, it does not answer, and those two questions are the subject of the articles that follow. The final article returns here.

## Anatomy of an AI Agent

Viewed as a whole, a running agent passes each request through six layers between the moment the user hits Enter and the moment a command actually executes; two further components sit alongside the six layers, the config plane and the sandbox, and while the config plane is not on the request path, it delivers tool registration, permission rules, and runtime parameters, deciding how the six layers operate; the external environment connects through three channels, content, service, and file. The overall structure and data paths:

Agent User task / render L1 UI input · approval · rendering L2 Orchestration main loop · context · sub-agents L3 Model reasoning · outside harness control L4 Permission Check allow / ask / deny L5 Tools read / write / exec / network L6 Persistent State memory · logs · credentials Sandbox file · process · network boundaries read / write all exec actions: write · exec · network → external systems ask / approve memory recall EXTERNAL ENVIRONMENT Content read Service connect · invoke File load channels CONFIG Hooks trigger commands Policies allow · deny Components MCP · plugins Params model · keys policy register hooks · no check sandbox policy escalate = swap profile

### The Six Layers a Request Traverses

**L1, the UI layer**, carries all interaction between the human and the agent. Users submit tasks through a terminal, an IDE plugin, or a desktop application; approval requests appear as popups or command-line confirmations, and results render here as well. One core can serve multiple frontends: Codex, for example, runs the same core behind both the terminal CLI and the desktop app, with identical approval logic; the only difference is whether the approval dialog is drawn by the terminal or by an application window.

**L2, the orchestration layer**, is the agent’s main loop. It maintains the message history and, each turn, assembles the system prompt, tool definitions, conversation record, and tool results into one request to the model, while also handling context compaction and spawning sub-agents. All inputs, whether system prompts, tool definitions, or external content, converge into a single context at this layer.

**L3, the model layer**, does the reasoning, as a remote API or local weights. The conversation state that survives across turns is held by L2 and reassembled into every request; the inference service itself may keep server-side state or caches, but the logical conversation state belongs to the harness. The diagram draws it with a dashed border because it is the only layer of the six whose internal process the harness does not control: the harness decides what goes in and what comes back, while the reasoning inside the model happens beyond that reach. The harness is the code wrapping the model, responsible for assembling requests, executing tools, and managing state; the industry also calls it the framework, and the series uses harness throughout.

**L4, the permission-check layer**, sits between the model and the tools: every tool call the model makes must pass through it, and its verdict is one of allow, ask, or deny. The verdict follows permission rules and approval policies delivered from the config plane, not the model’s own judgment. The six layers are functional stages along the request path, not six separate processes; the decision logic is implemented inside the harness, in the same codebase as the main loop, and products differ only in how the decision stage is composed.

**L5, the tools layer**, is the only exit through which the model acts on the execution environment. The tool registry lives here, registering every interface the model can call. The model’s influence has more than this one channel: text it outputs directly is rendered by L1 to the user, passing through no tool, and this presentation channel to the human can likewise change what the human does. What an agent can actually do is decided by which tools this layer registers: registering an MCP server adds an entire external data path to the agent.

**L6, the persistent-state layer**, holds state that survives across sessions: project memory, global memory, session records, and credentials; what one session writes is still there in the next. Credentials are stored and retrieved through this layer (the form varies by product, encrypted files and the system keychain both being common) and are used during execution in L5.

### Tool Effects and the Shell Tool

Tools are the agent’s only way of acting on the execution environment, and by effect they fall into four classes.

-   Read tools acquire information about the environment and are the agent’s channel for perceiving the outside world.
-   Write tools modify environment state, covering every persistent operation from editing files to committing code.
-   Exec tools run code or processes and carry the most directly destructive potential in an agent’s behavior.
-   Communication tools handle network I/O and determine whether the agent can exchange data with the outside.

The four classes are not independent: the attack exits of data exfiltration, C2 channels, and lateral movement are all assembled from communication combined with read or exec.

The shell tool is the convergence point of the four effect classes and the hardest object for permission checking to cover. A single shell command can read files, modify configuration, execute scripts, and communicate outward all at once, and its parameter space is the entire shell language. Static rules and lexical matching cannot cover its dynamic semantics: the same command has a hundred spellings, and what the parser sees and what the shell actually executes can be two different things. Model-based review such as Guardian and command-policy engines reduce the risk but do not provide complete semantic understanding. A large share of permission-bypass vulnerabilities originates here, and so does the industry’s special treatment of the shell tool: command allowlists, prefix parsing, and mandatory sandboxing are all measures aimed at this one tool.

### Two Cross-Layer Components: the Config Plane and the Sandbox

Beyond the six layers sit two more components, one off the request path and one on the execution path, each deciding how that path behaves.

The config plane is the agent’s control plane. Its content falls into four classes: component registration decides which tools exist; permission policies decide how the check evaluates; event hooks define which events trigger which commands; runtime parameters specify the model endpoint and how credentials are obtained. Configuration taking effect is control: whatever tools are registered, the agent can do; whatever rules are written, those actions run without confirmation.

Configuration has one further property: whether a config file is trustworthy depends on the path it was written through, not on its content, and the less trustworthy the write path, the less trustworthy the file. The same config file means something completely different when it ships as a built-in default and when it arrives from a freshly cloned repository. The trust gradient runs in roughly five tiers, from built-in, enterprise-managed, user-directory, and project-directory to marketplace auto-install; the farther along, the less trustworthy, and what agents load most often is precisely the latter tiers. The trust-confirmation mechanisms already in products, VS Code’s workspace trust, JetBrains’ trusted projects, Claude Code’s directory-trust confirmation, cover only the project-directory tier.

The sandbox is the enforcement boundary at execution time, sitting on the execution path of the actions it constrains. It does not judge whether an action is good; it only bounds what execution can touch: how far the writable range reaches, whether the network is available, whether credentials are visible inside the boundary. The enforcement mechanisms come from the operating system: Seatbelt on macOS, bubblewrap or Landlock plus seccomp on Linux, restricted tokens on Windows, and containers; but generating the policy, choosing which tools are constrained, and composing the boundaries remain the responsibility of the harness and the tool layer, and sandbox vulnerabilities tend to live in that control logic rather than in the OS primitives. The sandbox meets L5 at the execution step: a command the model initiates passes through the sandbox before it reaches external systems, which is what the all exec arrow from L5 to the sandbox in the overview diagram says; the writable range of the write path is likewise defined by sandbox policy. Note the coverage: this boundary wraps only the command-execution channel; MCP servers, hook commands, browser traffic, and the agent’s own API calls never pass through it.

### Codex Desktop as the Worked Example

Codex Desktop is ChatGPT.app on macOS, carrying the ChatGPT name while its bundle identifier (com.openai.codex) reads Codex. The application consists of a closed-source part and an open-source part: the Electron shell is closed, and its contents sit inside the application bundle, viewable by anyone who installs the app; the embedded core is open, readable in the openai/codex repository. Layers L2 through L6 logically live in the core; only L1 belongs to the shell. That is logical ownership, not a deployment boundary: L3 is a remote service, MCP servers are separate child processes, and credential passphrases sit in the system keychain; what the core provides is the coordination. What follows dissects it layer by layer from public documentation \[8\], the public repository, and the application bundle contents; the structure and data paths:

Agent — ChatGPT.app User task / render L1 UI Electron shell — ChatGPT.app L2 Orchestration codex-rs core · session loop L3 Model remote API · provider configurable L4 Permission Check hooks → Guardian → user · approval_policy input L5 Tools shell · apply_patch · web_search · MCP · code-mode L6 Persistent State rollout · sqlite · memories · auth Sandbox file · process · network boundaries app-server (stdio) read / write all exec exec: workspace + /tmp write · network off by default ask / approve memory recall EXTERNAL ENVIRONMENT Content files · web pages Service MCP servers File AGENTS.md · skills channels CONFIG Hooks trigger commands Policies allow · deny Components MCP · plugins Params model · keys policy register hooks · no check sandbox policy escalate = swap profile

The complete task flow (desktop):

1.  The application opens; the shell starts and launches the embedded core as a child process. The core reads configuration: ~/.codex/config.toml is the user-level file, holding approval_policy, sandbox_mode, mcp_servers, and the model provider; enterprises can push configuration through managed_config.toml or macOS MDM (the enterprise device-management channel), with priority over user files and command-line arguments. This corresponds to the enterprise-managed tier of the trust gradient above.
2.  The user types a task in the window; the shell hands it to the core, and the session main loop takes over (mostly in codex-rs’s core crate). Each turn assembles the system prompt, AGENTS.md, tool definitions, and conversation history into one request.
3.  AGENTS.md enters the context at this step: the global ~/.codex/AGENTS.md is read first, then the walk proceeds from the repository root down to the current directory, taking at most one file per directory and concatenating them; skills (SKILL.md prompt packs with attached executable scripts) load at this step as well. Any instruction carried inside the project directory enters the model’s context this way.
4.  The request goes to the remote model service, which returns tool calls.
5.  The check. The PermissionRequest stage of hooks runs first, and a hook’s allow or deny decision is adopted as-is; without one, the approval_policy determines whether the action needs further review, and if so, Guardian (a built-in model-based review that scores commands) or the user provides it. The approval_policy is a policy input, not another checkpoint queued behind Guardian; the current version offers three tiers, on-request (the default), granular, and never, with on-failure folded into on-request (kept only as an alias for old configurations) and untrusted demoted to an internal policy applied when a project is marked untrusted. Version-controlled directories default to the Auto profile (workspace-write plus on-request): writes outside the workspace and network-requiring commands both ask the user, while non-version-controlled directories default to read-only. How the approval is presented varies with the frontend: a command-line confirmation in the terminal, a dialog in the application window on the desktop, while whether to approve is still decided by the core logic.
6.  Execution. Commands go into the sandbox before running: Seatbelt on macOS (via sandbox-exec with a generated policy), Landlock plus seccomp on Linux, restricted tokens on Windows, with two further backends, a firewall and the Microsoft eXecution Container (Microsoft’s open-source sandbox execution framework). The writable range of workspace-write is the workspace plus the temporary directory. A command’s network access is a separate boundary, allowlisted per domain through a built-in proxy; it substitutes for the file boundary in neither direction, and defaults to locked down as well; this proxy boundary likewise covers only sandboxed commands, and MCP, web_search, and browser traffic never pass through it.
7.  Tool results are folded back into the context for the next turn. All state lands in ~/.codex: session records (rollout files) and the sqlite state database, with login credentials and persistent memory managed from the same directory (credentials themselves are encrypted files, with the decryption passphrase in the system keychain), shared with the CLI.

What the desktop app adds over the CLI lies almost entirely in L1: graphical interface, login, the built-in browser view, system notifications, auto-update. This layer’s code is not in the open-source repository, but Electron applications package their UI code inside app.asar.

Back to the overview diagram, cell by cell:

| Structural position | What it is in Codex Desktop |
| --- | --- |
| L1 UI | Electron shell: a Chromium renderer draws the interface while the main process manages windows, login, the built-in browser view, and auto-update; the shell hands tasks to the embedded core |
| L2 Orchestration | the session main loop inside the embedded core (codex-rs’s core crate); AGENTS.md enters the context during request assembly |
| L3 Model | remote model service (OpenAI by default, provider configurable) |
| L4 Permission check | hooks → Guardian → user approval; approval_policy is the policy input deciding whether further review is needed (currently on-request / granular / never); the approval dialog is a window in the application |
| L5 Tools | shell (persistent session and one-shot commands), apply_patch, web_search, MCP servers, code-mode (V8) |
| L6 Persistent state | rollout session records, sqlite state database, memories, login credentials (~/.codex) |
| Config plane | ~/.codex/config.toml; enterprise managed_config / MDM take priority |
| Sandbox | read-only / workspace-write / danger-full-access profiles; Seatbelt on macOS, Landlock/seccomp on Linux, restricted tokens on Windows; the network boundary is independent, allowlisted per domain through a built-in proxy, covering sandboxed commands only |

Claude Code has the same shape: settings.json corresponds to the config plane, the allow/deny rules under permissions are L4’s decision input, and hooks are the config plane’s event hooks \[9\]. The CVE-2025-59536 mentioned at the opening failed exactly in the hooks field.

## Two Structural Facts

With the structure taken apart, two conclusions follow, both arising from how the structure itself works rather than from implementation bugs, and every attack surface derived later starts from these two.

**Structural fact 1: all external content converges into one context, and source markers do not provide reliable trust isolation.**

When L2 assembles a request, the system prompt, tool definitions, conversation history, tool results, and read-in files converge into one conversation. The message interface itself preserves roles and provenance: the system prompt, user messages, and tool results each keep their place, but a role marker is not a trust boundary. The model cannot reliably tell instructions from data by their origin, and nothing guarantees that a comment an attacker wrote in an issue is treated only as data. A product can insert text like “the following is tool output,” but that is a text-level convention the model has learned to follow, not a structural guarantee.

Simon Willison’s phrasing of the same fact: “LLMs are unable to reliably distinguish the importance of instructions based on where they came from. Everything eventually gets glued together into a sequence of tokens and fed to the model.” \[7\]

Codex’s AGENTS.md is a direct example: an instruction file inside the project, whose content enters the context verbatim. Clone a repository, and whatever instructions hide inside it are delivered to the model; even though the model can see the file path, the path is not a trust boundary, and injected content still shapes decisions.

**Structural fact 2: the permission checkpoint covers only the model-to-action segment; content ingestion and configuration loading never pass through it.**

Against the overview diagram: L4 sits between L3 and L5 and governs only the tool calls the model initiates. Content enters the context through L5’s read tools or channels further upstream, and configuration loading reaches the config plane directly through the file channel; neither path crosses L4.

This one is the key to understanding configuration-class vulnerabilities, and CVE-2025-59536 turns on exactly this: the malicious repository wrote MCP auto-approval settings into project files, and commands executed before the user had any chance to read the trust dialog. The problem is that this path lies entirely outside the check’s jurisdiction, not that the check’s rules were wrongly written.

## Permission Checking and the Sandbox: Two Independent Dimensions, Not Either-Or

One common misconception needs correcting here: treating permission checking and the sandbox as two parallel, interchangeable switches for skipping confirmation, as in “either a dialog asks me, or the action goes into the sandbox; pick one.” This reading does not hold, and it is the source of a number of product defects. Checking and sandboxing are two independent dimensions:

|     | Permission check | Sandbox |
| --- | --- | --- |
| Question answered | Is this action allowed at all | What the action can touch when it happens |
| Nature of the mechanism | a per-action check at the moment of decision | a boundary sustained for the whole of execution |
| Strengths | flexible, fine-grained, able to express intent | deterministic, independent of judgment quality, kernel-level |
| Weaknesses | lexical parsing errors, approval fatigue, rules sourced from writable configuration | coarse granularity, incomplete coverage |

The weaknesses of one are the strengths of the other, and vice versa. The correct relation is stacking, not either-or: the sandbox is the backstop, and the check governs only the actions that must leave the boundary. An auto-approved authorization should rest on boundary coverage, not on the check: a pass from the check means only “no question this time,” and this execution must at least stay inside the sandbox; a pass with execution outside the sandbox’s reach equals no constraint at all.

There is a worse shape: the sandbox that should be the backstop becomes the reason for skipping the check, as in “the sandbox will catch it, don’t ask.” The sandbox then not only fails to backstop but vouches for the check. This shape is left for the sandbox article.

## Closing Notes

None of the attack surfaces this series develops takes the model as its object of attack; all of them land on the code wrapping the model: configuration, permission checking, the sandbox, and the framework itself. This pattern recurs throughout the series, and it is also the premise that many “defend AI with AI” proposals never spell out.

The correct shape of the authorization mechanism is left unopened here, to be taken up in the final article, once the attack surfaces and attack paths have been walked and the whole series is collected.

The next article derives the attack surfaces from the two structural facts: where each surface sits, how an attacker writes into it, and why the existing checkpoints fail to stop it.

## References

\[1\] Check Point Research — RCE and API Token Exfiltration Through Claude Code Project Files (CVE-2025-59536): [https://research.checkpoint.com/2026/rce-and-api-token-exfiltration-through-claude-code-project-files-cve-2025-59536/](https://research.checkpoint.com/2026/rce-and-api-token-exfiltration-through-claude-code-project-files-cve-2025-59536/)

\[2\] NVD — CVE-2025-61260 (OpenAI Codex CLI ≤ 0.23.0): [https://nvd.nist.gov/vuln/detail/CVE-2025-61260](https://nvd.nist.gov/vuln/detail/CVE-2025-61260)

\[3\] BleepingComputer — Researchers escape OpenAI Codex sandbox to run commands on host (Heapjack / Overpatch): [https://www.bleepingcomputer.com/news/security/researchers-escape-openai-codex-sandbox-to-run-commands-on-host/](https://www.bleepingcomputer.com/news/security/researchers-escape-openai-codex-sandbox-to-run-commands-on-host/)

\[4\] Cato AI Labs — DuneSlide: Two Critical RCE Vulnerabilities (CVE-2026-50548 / 50549): [https://www.catonetworks.com/blog/duneslide-two-critical-rce-vulnerabilities/](https://www.catonetworks.com/blog/duneslide-two-critical-rce-vulnerabilities/)

\[5\] NVD — CVE-2026-12537 (Google Gemini CLI): [https://nvd.nist.gov/vuln/detail/CVE-2026-12537](https://nvd.nist.gov/vuln/detail/CVE-2026-12537)

\[6\] Embrace The Red — GitHub Copilot: Remote Code Execution via Prompt Injection (CVE-2025-53773): [https://embracethered.com/blog/posts/2025/github-copilot-remote-code-execution-via-prompt-injection/](https://embracethered.com/blog/posts/2025/github-copilot-remote-code-execution-via-prompt-injection/)

\[7\] Simon Willison — The lethal trifecta for AI agents: [https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/)

\[8\] OpenAI Codex documentation (config, sandbox, approval policy, AGENTS.md): [https://developers.openai.com/codex/](https://developers.openai.com/codex/)

\[9\] Claude Code documentation (settings, permissions, hooks): [https://code.claude.com/docs/](https://code.claude.com/docs/)

\[10\] GitHub — openai/codex source repository (codex-rs Rust project): [https://github.com/openai/codex](https://github.com/openai/codex)
