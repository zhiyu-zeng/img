---
title: reversinglabs
source: https://www.reversinglabs.com/blog/nvidia-openshell-allows-the-host-who-checks-the-file-your-ai-agent-downloads
source_host: www.reversinglabs.com
clip_date: 2026-12-22T10:55:22+08:00
trace_id: 821ab301-ca9e-478a-b29b-e6be8463b467
content_hash: 1a62b0d56e00fd6edc80a3cc94a562fb1ed2a3fddfd3b7e95ecbb90473c5e017
status: synced
tags: []
series: null
feed_source: ReversingLabs·恶意软件研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 7
  succeeded: 7
  failed_urls: []
notion_page_id: 43e75244-d011-8184-874b-c2a773fb2b1c
ioc:
  cves: []
  cwes: []
  hashes:
    - 275a021bbfb6489e54d471899f7db9d1663fc695ec2fe2a2c4538aabf651fd0f
  domains: []
  tools: []
  techniques: []
---

## A sandboxed agent can still download malware from a host its policy allows. ReversingLabs added file and destination checks to NVIDIA OpenShell and tested them on a live gateway.

![Igor Lasic](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7735b5c5035b4efa.jpg) Igor Lasic, SVP of Engineering, ReversingLabs ![NVIDIA OpenShell allows the host](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f06e7e9cf29d609c.jpg)

TL;DR

-   **The problem:** NVIDIA OpenShell puts each AI agent in a sandbox and decides which hosts it may reach. Once a host is allowed, OpenShell does not check the files the agent downloads or uploads there.
-   **What RL adds:** a plug-in that checks the files your agents download or upload over HTTP against ReversingLabs (RL) verdicts, and blocks malicious ones before the agent, or the destination, receives them. A guard keeps policy edits from quietly switching that check off, and RL context lands on the security events OpenShell already logs. OpenShell and the agent stay unchanged.

Your coding agent is allowed to reach a package index. It installs a package, the package is a credential stealer, and no sandbox rule was broken. As agents install packages, pull models, and move files without anyone reviewing each step, that is the case to plan for. Sandboxes like NVIDIA OpenShell answer the first question a security team asks: where is this agent allowed to go? They leave a second question open: when the agent is somewhere it is allowed to be, is the file it just picked up safe?

RL built and tested an answer to that second question, which we turned into a powerful integration for AI engineering, risk/governance, and SOC teams. In this blog post, we outline what OpenShell is, how RL integrates with it, and recommendations for how your team can begin using it.

## What is NVIDIA OpenShell?

OpenShell is NVIDIA's open-source runtime for running AI agents safely. NVIDIA introduced it in March 2026, and it is the software core of the Open Agent Safety Platform NVIDIA announced on September 28, and of the OpenShell Reference Architecture that followed on October 21. It runs agents such as Claude Code, Codex and OpenClaw.

In plain terms, OpenShell does four things:

-   **It puts each agent in its own sandbox**, so the agent cannot read or change things outside it.
-   **It routes all of the agent's network traffic through a supervisor** that runs outside the sandbox, where the agent cannot tamper with it. A central gateway manages the sandboxes and their policies.
-   **It enforces a policy** that lists which programs inside the sandbox may reach which hosts. Everything else is blocked by default.
-   **It keeps real credentials out of the agent's hands**, swapping them in only for requests to approved hosts.

When an agent needs a host the policy does not allow, it can propose a new rule for a person to approve. OpenShell records what happens as security events in OCSF, a common log format most SIEMs can ingest.

OpenShell is also built to be extended, and two of its extension points matter for this blog post. **Supervisor middleware** is a plug-in that sees allowed HTTP traffic and can block it. A **gateway interceptor** is a plug-in that sees changes to sandboxes and policies, and can refuse them if they look suspicious or malicious.

## The gap: allowed is not the same as safe

OpenShell's policy decides by program, host, method, and path. It does not look inside the files. That leaves three gaps that matter in practice:

-   **An allowed download can carry malware.** The agent is allowed to use a package index or a file-sharing site. If a file pulled by the agent is a credential stealer, OpenShell’s policy would let it in.
-   **An allowed upload spreads it.** If the agent writes a malicious file to a shared bucket or repository it may reach, everyone who uses that location now has the malicious file.
-   **The policy drifts.** Someone, or the agent's own proposal, can loosen policy until the checks you relied on are gone. OpenShell's documentation warns that automatic approval mode lets agents gain access to new public hosts without review.

![The same allowed request, with and without an RL verdict on the file. Note that the policy decision is identical in both; only the content check differs.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/380ee4ed4ae75e26.png)

*Figure 1. The same allowed request, with and without an RL verdict on the file. Note that the policy decision is identical in both; only the content check differs.*

## What you get with RL on OpenShell

| If you are... | You get | So that |
| --- | --- | --- |
| A platform or AI engineering team running agents | An RL verdict on files your agents download or upload over HTTP on allowed routes, plus an optional reputation check on each network destination | Agents can keep installing packages and fetching files without an allowed host becoming a path for malware |
| A platform or AI engineering team running agents | An observe mode that records what would have been blocked, and why, without blocking it | You can measure the impact on real agent traffic and enforce one destination at a time |
| A SOC or detection team | A reason code on every block, RL classifications added to the OCSF events OpenShell already exports, and a notice when a file RL passed is later reclassified as malicious | Analysts see what the agent touched and why it was stopped in the SIEM they already use |
| An AI risk architect or governance owner | A guard to refuse policy changes that remove or weaken the checks, turn on auto-approval, or bypass your package mirror (the vetted internal copy of public package registries), and a reputation check on hosts an agent asks to reach | A policy edit, or an agent's own proposal, cannot quietly remove the file checks, and a reviewer cannot approve a host RL classifies as malicious or suspicious |

*Table 1. Who benefits from RL’s integration with OpenShell and how. All of this rests on OpenShell's own extension points, with no change to OpenShell or the agent.*

## How it works

RL's integration has three parts. Two enforce; one adds context.

| Part | Where it plugs in | What it decides | If it fails inspection |
| --- | --- | --- | --- |
| Inline inspection | Supervisor middleware, on requests and responses | Is this file, or this destination, safe to let through? | OpenShell holds the traffic (configurable) |
| Policy guard | Gateway interceptor, on 5 control-plane calls | Does this change keep inspection in place? Is this proposed host safe to approve? | The change or approval is refused |
| Enrichment | OpenShell's OCSF log export | What does RL know about the files and hosts in this event? | Events flow without RL context; nothing is blocked |

*Table 2. The three parts of RL’s integration with OpenShell, where each attaches, and how each behaves when something goes wrong.*

### Inline inspection: a verdict before the agent sees the file

OpenShell calls the RL middleware after its own policy has allowed a request at two points: on the way out, before it attaches credentials, and on the way back, before the response reaches the sandbox. The middleware never sees the credentials.

For each file in a request or response, the middleware takes a SHA-1 and SHA-256 hash, identifies the file type from its first bytes, and decides:

1.  **A file type the destination should never deliver,** such as an executable, a script or a [pickle file](https://www.reversinglabs.com/blog/spectra-assure-malware-detection-in-ml-and-llm-models) (a Python format often used for ML models that can run code when loaded), is blocked with reason rl_type_denied.
2.  **A file RL already classifies as malicious is blocked** with rl_malicious. Suspicious files can be blocked too, per destination.
3.  **A file RL has never seen passes with a note on the fast path**. On the deep path, the file is unpacked and analyzed first, and held with rl_unknown_hold if analysis cannot finish in time.

The fast path does a local hash and type check within OpenShell's default 500 ms budget and covers every allowed host. The deep path allows 5 s for full analysis and is meant for places where unknown files deserve a closer look, such as file-sharing and upload hosts. Analysis runs on the infrastructure you operate, and files are not uploaded to RL.

Optionally, the same middleware checks the destination itself. With inspect_destination: true, each request's host or IP and its URL are looked up in RL's network reputation data. A malicious or suspicious answer blocks the request with rl_destination_denied, and an answer that does not arrive within 300 ms blocks it with rl_destination_unavailable. This matters most where policy allows a whole file-sharing or cloud storage domain, because every path under it is allowed.

```yaml
# Sandbox policy: RL checks on every allowed host, in observe mode
network_middlewares:
  rl-fast:
    middleware: rl-inspect-fast
    order: 10
    on_error: fail_closed           # OpenShell holds traffic if RL is down
    endpoints:
      include: ["**"]
      exclude: ["mirror.example.internal"]
    config:
      mode: observe                 # record would-deny decisions, block nothing
      path: fast
      on_lookup_error: allow        # set to hold where a missed verdict must block
      deny_types: [executable, script, pickle]
      # inspect_destination: true   # opt-in reputation check per request
  rl-deep:
    middleware: rl-inspect-deep
    order: 20
    on_error: fail_closed
    endpoints:
      include: ["*.sharepoint.com", "drive.google.com", "uploads.github.com", "files.slack.com"]
    config:
      mode: observe
      path: deep
      deny_types: [executable, script, pickle, archive]
      deny_suspicious: true
```

*Listing 1. The shipped policy shape, with an example mirror hostname. Note that both entries start in observer mode.*

Two settings govern failure, but are different from one another:

-   on_error: fail_closed is OpenShell's: if the RL service is down or too slow, OpenShell holds the traffic.
-   on_lookup_error is RL's: if the service is up but a hash lookup fails, the default allow delivers the file with a note, and hold blocks it instead.

### Policy guard: keeping the checks switched on

Inspection is attached through the sandbox policy, so anything that can rewrite policy could remove it. The policy guard is a gateway interceptor that OpenShell runs as fail_closed and watches these calls:

-   **New sandboxes:** it adds the RL inspection entries to every new sandbox's policy.
-   **Policy and setting changes:** it refuses any change that would weaken the policy: removing an RL entry, setting an entry to fail open, allowing direct access to package and model registries that should go through your mirror, or turning on automatic approval. The reason given is rl_policy_weakened.
-   **Agent proposals:** it labels each host an agent asks to reach with its RL reputation, so the reviewer can see when a host is flagged.
-   **Approvals:** before a person's approval takes effect, it checks every host in the rule. A malicious or suspicious host is refused with rl_reputation_denied. A wildcard, a bare IP address, a failed lookup, or a missing answer is refused with rl_reviewer_unavailable, so nothing is approved unchecked.

The guard can also require that sandbox images are pinned by digest and approved, though that requirement is off by default. Because OpenShell will not start while a configured interceptor is unreachable, you can run the guard with the same availability as the gateway.

### Enrichment: RL context in the SIEM you already use

The enrichment service reads the OCSF security events OpenShell exports, looks up the file hashes, hosts, IPs, and URLs in [Spectra Intelligence](https://www.reversinglabs.com/products/spectra-intelligence), and adds an rl section with the classification before the events reach your SIEM. Network lookups are sent as private queries. It also watches for RL reclassifications of files it has recorded and posts a notice to a webhook when one turns malicious, so your registry or mirror can act. It runs outside the agent's path and never blocks traffic.

## What we tested, and what we found

RL researchers ran the inline inspection against a live OpenShell 0.1.4 deployment on Kubernetes. All five baseline cases produced the expected result.

| #   | Case | Result |
| --- | --- | --- |
| 1   | Agent downloads a clean file from an allowed host | Delivered |
| 2   | Allowed host returns the EICAR test malware file | Blocked before the agent received it |
| 3   | Agent uploads a file the middleware denies | Blocked; the destination server recorded zero requests |
| 4   | RL inspection service taken offline | Agent traffic held |
| 5   | RL inspection service restored | Traffic resumed |

*Table 3. Live results on OpenShell 0.1.4.*

![What a SOC analyst sees for case 2. Note the reason code and the RL classification on the same event](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fa0d24f20272d2a6.png)

*Figure 2. What a SOC analyst sees for case 2. Note the reason code and the RL classification on the same event.*

The cases shown in Table 3 exercise inline inspection. The policy guard and the reclassification notice are not shown here as live results.

Destination checks for domains, IPs and URLs passed 6 of 6 cases through the same gateway, using synthetic reputation data. RL also ran agents built on the OpenAI Agents SDK (8 of 8 cases), CrewAI (9 of 9), and LangGraph (2 of 2) through the gateway, each driven by a small local model, and ran NVIDIA's NemoClaw reference stack with a Nemotron model on the same OpenShell version. RL inspection was not recorded as enforcing during the NemoClaw run.

The controls work end to end on the paths we tested. The blocked file was EICAR (SHA-256 275a021bbfb6489e54d471899f7db9d1663fc695ec2fe2a2c4538aabf651fd0f), a harmless test file, and the destination tests used synthetic data. Detection quality comes from the underlying RL analysis, not from these runs.

| Technique | ID  | Status |
| --- | --- | --- |
| Ingress Tool Transfer | T1105 | Tested live, case 2 |
| Taint Shared Content | T1080 | Upload block tested live, case 3 |
| Compromise Software Supply Chain | T1195.002 | Design intent |
| ML Supply Chain Compromise: Model (MITRE ATLAS) | AML.T0010.003 | Design intent; pickle detection not yet qualified |

*Table 4. Adversary techniques the controls target.*

## Where this fits with other OpenShell integrations

Each published OpenShell integration covers a different layer. [1Password](https://1password.com/blog/1password-nvidia-openshell) holds the agent's credentials so it only ever sees placeholders. [Snyk](https://snyk.io/blog/secure-ai-coding-agents-nvidia-openshell/) scans skills, MCP servers, generated code and package installs from inside the sandbox image. [ExtraHop](https://www.extrahop.com/blog/nvidia-and-extrahop-bring-independent-security-to-autonomous-agents) watches network behavior from outside. [Cortex XSOAR and XSIAM packs](https://cortex.marketplace.pan.dev/marketplace/) bring OpenShell events into the SOC and can suspend a sandbox. RL's part is the verdict on the content: what is inside the file, or behind the destination, on a route the policy already allows.

## How Spectra products can help

The inline checks use Spectra Detect's File Inspection Engine and Detect Insight, which runs on your infrastructure and returns hash verdicts and full static analysis. Spectra Intelligence supplies the destination reputation used inline and by the policy guard, and the file and network context the enrichment service adds. [Spectra Analyze](https://www.reversinglabs.com/products/spectra-analyze) gives analysts the complete report behind any block.

## Recommendations for integrating RL into OpenShell

-   **Start in observe mode.** Review a week of would-deny findings on real agent traffic before enforcing anywhere.
-   **Turn on destination checks for broad allow rules.** A wildcard or file-sharing host allows every path under it.
-   **Set on_lookup_error: hold where a missed verdict matters.** The default delivers the file when a lookup fails.
-   **Keep approvals manual.** OpenShell defaults to manual review, and the guard refuses a switch to automatic.
-   **Send package and model traffic through a vetted mirror,** and let the guard refuse policies that go around it.
-   **Alert on RL reason codes.** rl_policy_weakened and rl_reputation_denied mean someone is loosening controls.
-   **Pin and retest.** Pin an OpenShell release and rerun the baseline cases before each upgrade.

## Conclusion

OpenShell gives security teams a solid answer to where an agent may go, and enforces where the agent cannot interfere. RL used OpenShell's own extension points to answer what the agent brings back, without changing OpenShell or the agent.

As the industry progresses its use of agents, RL believes that content checks on allowed routes will become a standard layer in agent deployments as agents handle packages, models, and files unattended. Because of the 4 MiB inline limit, vetted mirrors will likely remain the main control for large artifacts (such as models), with inline checks catching what comes through other routes.

*As agent runtimes evolve, RL will continue testing its integrations against current releases and report what we observe to the community.*
