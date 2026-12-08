---
title: A patching playbook built from 500+ merged fixes
source: https://blog.trailofbits.com/2026/12/08/a-patching-playbook-built-from-500-merged-fixes/
source_host: blog.trailofbits.com
clip_date: 2026-12-09T00:49:44+08:00
trace_id: c789a1af-c641-48cf-94cb-82ef8797d166
content_hash: 63716b796075970d6a523237485aa296fa1e29773fe31aad7b7bd08b187472e3
status: imaged
tags: []
series: null
feed_source: Trail of Bits
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: null
ioc: null
---

Agents can rapidly exploit unpatched vulnerabilities to compromise the systems you depend on. Today we’re sharing a patching playbook that helps you build, test, and review fixes more quickly, leading to faster merges that narrow the window for exploitation. We created the playbook using lessons we’ve learned from our work on Patch the Planet, which has produced over [500 merged fixes](https://trailofbits.com/patch-the-planet/dashboard/) for critical open-source software like PHP, Node.js, SQLite, and OpenSSL. At its core are plugins that streamline the essential workflows involved in patching: reproducing bugs, proving repairs, checking for regressions, and packaging evidence for reviewers.

Before you start, do the following:

1.  [**Apply for Daybreak access**](https://openai.com/daybreak/)**.** Choose one confirmed or suspected bug from your backlog to use with this workflow as a starting point.
2.  **Install the skills.** Add [`patching-bugs`](https://github.com/trailofbits/skills/tree/main/plugins/patching-bugs), [`regression-hunt`](https://github.com/trailofbits/skills/tree/main/plugins/regression-hunt), and [`review-walkthrough`](https://github.com/trailofbits/skills/tree/main/plugins/review-walkthrough) from the [Trail of Bits skills marketplace](https://github.com/trailofbits/skills) as well as [`$threat-model`](https://github.com/openai/plugins/blob/main/plugins/codex-security/skills/threat-model/SKILL.md) from OpenAI.
3.  **Prepare the repository.** Start from a clean checkout with a working build. Put build, test, and contribution instructions in [`AGENTS.md`](https://learn.chatgpt.com/docs/agent-configuration/agents-md). Put project-specific reproduction requirements, information on how to verify fixes, and behavior that patches must preserve in `PATCHING_GUIDELINES.md`. For an example of what to write, see [the patching skill we wrote for GPAC](https://github.com/gpac/gpac/pull/3953/files), which documents how to reproduce and test fixes within GPAC’s own architecture, following its coding conventions and maintainers’ evidence requirements.

## The playbook for shipping fixes faster

We created this playbook by analyzing our engineers’ experiences with maintainers who reviewed their patches. It’s the result of about 33,500 upstream commits we checked for breakage, thousands of our engineers’ Codex sessions, and the threat models, guides, and skills that maintainers improved or adopted from our work.

**1\. Give your agent a threat model**

With a threat model, agents can check a bug report’s assumptions about how the software is used and what an attacker can control. It allows agents to rank findings accurately by risk, so an engineer can close weak findings and prioritize the most urgent patches.

For liboqs, Scott Arciszewski built [a threat model](https://github.com/open-quantum-safe/liboqs/blob/main/.github/THREAT_MODEL.md) and used it to remove seven of 22 candidate findings and downgrade five more. It maps the library’s security goals, attacker-controlled inputs, and trust boundaries to concrete vulnerability classes, and then sets scope and evidence requirements: supported platforms and APIs, a reproducible path to impact, and checks that distinguish security findings from known limitations or caller misuse. The maintainers found it useful enough to adapt it for [oqs-provider](https://github.com/open-quantum-safe/oqs-provider/pull/824).

For validator.js, Sam Moelius recommended closing 25 of 32 advisory proposals because they had no security effect, and [the project’s threat model](https://github.com/validatorjs/validator.js/blob/master/THREAT_MODEL.md) now treats a wrong validation result as a security bug only when it has a security effect.

See [GPAC’s](https://github.com/gpac/gpac/blob/master/THREAT_MODEL.md) and [Envoy’s](https://github.com/envoyproxy/envoy/blob/main/.agents/threat_model/THREAT_MODEL.md) threat models for more examples, as well as our [threat model guide](https://blog.trailofbits.com/2025/02/28/threat-modeling-the-trail-of-bits-way/).

**Here’s how to write and use threat models for patching:**

1.  **Draft the threat model (if you don’t have one).** Run [`$threat-model`](https://github.com/openai/plugins/blob/main/plugins/codex-security/skills/threat-model/SKILL.md) in Codex from the repository root.
2.  **Review its assumptions.** Confirm the supported deployments, attacker-controlled inputs, trust boundaries, evidence requirements, severity rules, and exclusions with a maintainer or codebase owner.
3.  **Commit and use it.** Save the reviewed model as `THREAT_MODEL.md` at the repository root. Triage findings against it and update it when the project’s entry points, trust boundaries, or supported deployments change.

Make sure to update your threat model as your project evolves. As part of Patch the Planet, we reviewed Keycloak, an open-source identity and access management platform, and worked with its maintainers to validate our findings. Since that review, the maintainers have written a threat model for each new feature. One Keycloak maintainer, Bruno Oliveira da Silva, reported that this approach helped his team catch security weaknesses in experimental features before they became officially supported.

**2\. Reproduce your bugs and verify your fixes**

Use agents to reproduce the bug before writing a patch, and to verify that the patch actually fixes the issue and doesn’t break anything. Your agents will need information about what your project accepts as evidence that the bug exists and that the patch fixes it.

Our [`patching-bugs`](https://github.com/trailofbits/skills/tree/main/plugins/patching-bugs) plugin applies the same standard: to ensure that agents do not check their own work, it uses separate agents to reproduce the bug, confirm it, write the fix, and verify the repair against the baseline, patched, and reverted code.

**Here’s how to use `patching-bugs`:**

1.  **Give `patching-bugs` a falsifiable report.** Supply the report, expected security property, and any project-specific reproduction requirements. (One example: “Uploads must remain inside the upload directory.”)
2.  **Reproduce before patching.** The workflow runs the proof of concept on unmodified code and asks a separate agent to confirm the result. If the bug does not reproduce, it stops without writing a patch.
3.  **Require proof of the repair.** Accept the patch only when the test fails on the baseline, passes on the patched tree, and fails again after the patch is reverted.

Eric Kilmer wrote [the GPAC patching skill](https://github.com/gpac/gpac/pull/3953) because its maintainers found that earlier AI output fell below their expectations. The skill captures GPAC-specific knowledge about reproducing bugs against the current code, tracing fixes through its architecture, and following its coding and test conventions. It also encodes the project’s reporting requirements and maintainer feedback on what evidence makes a patch ready for review. One maintainer reported that most of their incoming contributions now follow it.

Similarly, Clinton Thomas [added a rule to Scapy’s security policy](https://github.com/secdev/scapy/pull/5121) that every reported bug must reproduce on unmodified source, alongside the same packet exchange with the malicious trigger removed.

**3\. Check every fix for regressions**

A fix can pass its test and still break something else. When we analyzed more than 130 Trail of Bits patches merged upstream, [we found that 21 broke something that used to work](https://blog.trailofbits.com/2026/10/21/your-ai-agent-fixed-the-bug-but-what-else-did-it-change/).

So we built the [`regression-hunt`](https://github.com/trailofbits/skills/tree/main/plugins/regression-hunt) plugin to check each fix for regressions. It flags a problem only when a real build of the project shows the behavior worked before the fix and breaks after it, and a second agent can make it happen again. In our tests, it raised 25% fewer false positives than Codex on its own.

Your agents will also need project-specific information to help them check for regressions, just as it helps them triage findings against a threat model. A file that defines what shouldn’t break after a patch, such as core user functionality, tells the agent which behaviors to test before and after the fix. For example, PyPI’s README renderer was letting working form fields and buttons onto project pages. When Facundo Tuesca [blocked them](https://github.com/pypa/readme_renderer/pull/367), he had to keep the disabled checkboxes that many READMEs use to display to-do lists. A requirement like this is worth documenting so that an agent knows to check that those boxes still appear after a fix.

**Here’s how to use regression-hunt:**

1.  **Define what must keep working.** Record the supported behavior users rely on in `AGENTS.md`, `PATCHING_GUIDELINES.md`, or the project’s existing documentation.
2.  **Run [`regression-hunt`](https://github.com/trailofbits/skills/tree/main/plugins/regression-hunt).** `patching-bugs` runs it automatically. You can also run it directly against an existing pull request or commit.
3.  **Resolve the report.** Fix confirmed regressions and add tests for the preserved behavior. Investigate unresolved cases before treating the patch as ready.

**4\. Make patches easy to review**

Even a correct fix can take longer to review if it ignores the project’s rules, comes without proof, or arrives as one of dozens of unrelated PRs.

When building patches, follow the project’s contribution rules, include evidence that the fix works, and agree with maintainers on how to prioritize changes.

We applied this approach across Patch the Planet: for Scapy’s core code, Clinton Thomas kept the changes small and benchmarked their performance, giving maintainers evidence they could review alongside their existing CI checks. This allowed Scapy’s maintainers to merge 80 of our patches in three weeks, including 13 in the first four days.

Similarly, when LiteLLM’s maintainers raised concerns about review volume and regressions, Asritha Bodepudi grouped 79 PRs into nine sets by security theme so the team could review the highest-priority work first. The maintainers agreed on a plan to prioritize the most urgent fixes.

**Here’s how to make patches easy to review:**

1.  **Shape the patch for the project.** Follow the repository’s contribution rules and group fixes according to the maintainer’s preferred components, bug classes, or review batches.
2.  **Run [`review-walkthrough`](https://github.com/trailofbits/skills/tree/main/plugins/review-walkthrough).** It turns the final diff into a guided review with explanations and findings beside the relevant code. If there is no pull request or configured default branch, give it the base commit or branch explicitly.
3.  **Submit the evidence.** Resolve the walkthrough’s findings, then send the patch with its tests, maintainer report, and regression result.

## Turn your findings into fixes

By following this workflow, using just Codex and a few skills, you can carry a vulnerability from report to merged fix. Start by supplying a threat model to qualify and prioritize reports, then run `patching-bugs` with `regression-hunt` to reproduce bugs on unmodified code, write fixes, prove them against a baseline, and confirm nothing else broke. Next, use `review-walkthrough` to turn the diff into a guided review that includes evidence to help maintainers assess and merge the patch.

Through Patch the Planet, we’ve helped get more than 500 fixes merged upstream. In the spirit of open source, we’re sharing those best practices alongside tools anyone can use. And if you’d like hands-on support with your project’s security backlog, [apply to Patch the Planet](https://trailofbits.com/patch-the-planet).
