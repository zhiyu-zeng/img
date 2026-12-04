---
title: 【GitHub】How to choose the next safe step in application modernization
source: https://blog.github.com/ai-and-ml/github-copilot/how-to-choose-the-next-safe-step-in-application-modernization/
source_host: blog.github.com
clip_date: 2026-12-05T03:25:47+08:00
trace_id: 2c5731f9-a67e-4fcd-8389-6a0ee63834c8
content_hash: c8243f6bd40b2efca324e2a9a5dbb86ba9f308ea684b46dc20ee25fcaec626ae
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42c75244-d011-8100-9de0-d7cce5a7a560
ioc: null
---

A request to modernize an application often starts with a technology question: Which framework should replace the old one? Before you choose, find out what still works. Then collect evidence that can act as a regression net for that behavior and show where modernization is necessary.

I used an evidence-first method on four public applications, from a small Node.js game to a large Java enterprise resource planning (ERP) application. Each needed a different treatment, but the way I collected evidence, chose the next experiment, and decided on possible proof points was repeatable.

This post walks through that process so you can apply it to one application of your own. It also shows how to encode the procedure in a [GitHub Copilot agent skill](https://docs.github.com/en/enterprise-cloud@latest/copilot/concepts/agents/about-agent-skills) while keeping architectural judgment with the people responsible for the system.

## Build evidence before choosing a target

The label on an application rarely tells you enough. “Java microservices” doesn’t tell you which Java Development Kit (JDK) runs in production, where that version is pinned, whether the tests execute, or which interfaces other systems depend on. “Legacy monolith” doesn’t tell you whether the business core is broken or whether one retired platform dependency prevents the application from starting.

Before you recommend a change, build a small evidence inventory:

-   Manifests, lockfiles, entry points, and deployable components
-   Verified commands for installing, building, testing, packaging, and running
-   Runtime pins in containers, CI workflows, deployment files, and developer tooling
-   External contracts such as APIs, database behavior, file formats, and user workflows
-   End-of-life frameworks and dependencies, with evidence that the application still uses them

Record uncertainty while you work. I use three simple labels: documented, inferred, and unverified. If two files disagree about the Java version, resolve the contradiction. If you can’t determine whether a CI check blocks merges, say so. Record the unknown rather than treating a guess as a finding.

That inventory gives you something concrete to review with the people who own the application before you propose changes.

## Choose the least disruptive treatment that works

Once you understand the application, make the decision per component. A single system can contain code that should stay, dependencies that should be swapped, and one subsystem that genuinely needs a rewrite.

First, check whether a capability is still needed. Remove it only after verifying that it is unused or superseded and confirming that decision with its owner. Removal is a separate decision, and it’s not necessarily the most disruptive one.

For a capability you still need, start with the option that changes the least:

1.  **Keep it.** Supported code that still fits the job doesn’t need a modernization story.
2.  **Upgrade it.** Move to a supported major version and fix the breaking changes.
3.  **Swap it.** Replace an abandoned dependency while preserving the existing design.
4.  **Wrap it.** Stabilize a useful interface and replace the internals in increments.
5.  **Rewrite it.** Use this when no responsible upgrade path exists or the architecture cannot meet the requirement.

This is a decision order, not a universal ranking of effort or risk. Ask what evidence justifies choosing a more disruptive option. “The code is old” is not enough. A known vulnerability with no patched release for the pinned version, a dependency that fails on the required runtime, or a measured reliability target the current design cannot meet can justify escalation.

## Decide what proof is possible

The next question is whether the component can run well enough to produce evidence, even if the legacy CI pipeline is not green.

Run a time-boxed feasibility check. Try to install dependencies, build on an available toolchain, start the component, and execute at least one meaningful test. Stop when the time box expires. The result sends you down one of two paths.

**Capture behavior, then upgrade.** Use this path when the old application can still run at an acceptable cost. Record its externally visible behavior, fix the test harness where practical, and use those checks to verify the upgrade.

**Build a small modern slice first.** Use this path when the old component cannot run until you have already changed it. Move the thinnest useful workflow to supported technology, prove it, and expand from there. Requiring a complete legacy test suite in this situation is circular. Restoring the test suite is part of the modernization.

I use the following safety levels, adapted from the [`doc-and-modernize` skill](https://github.com/github/awesome-copilot/blob/1899b18da3fa5183652f86165917d553cba1850a/skills/doc-and-modernize/SKILL.md#L350-L373), to describe the strongest regression protection available:

| Level | Strongest honest protection |
| --- | --- |
| L0  | No usable regression net; treat the old code and available documentation as the specification. |
| L1  | Small reversible changes, old and new paths in parallel, smoke checks, and domain review. |
| L2  | Captured inputs and outputs, snapshots, or other behavioral comparisons. |
| L3  | Automated checks cover part of the system, with the remaining gaps named. |
| L4  | An automated CI gate combines lint, unit, behavioral, and end-to-end checks for the agreed scope. |

State what you can prove and what risk remains. Even an L4 gate cannot establish that every possible behavior is correct. APIs, database effects, files, rendered output, and business workflows often make durable comparison points because those behaviors can survive a framework or language change.

## PiggyMetrics: capture behavior, then upgrade

[PiggyMetrics](https://github.com/samqbush/piggymetricsv2/tree/d1b37dbfff5e973bd09d08753f0b41585b7225d6) was the clearest example of an application that looked worse than it was. The project used Java 8, Spring Boot 2.0.3, Spring Cloud Finchley, Zuul, Hystrix, and the old `spring-security-oauth2` library.

It would have been easy to call the application unworkable and start drawing a new architecture. The feasibility check told a different story.

The [recorded feasibility results](https://github.com/samqbush/piggymetricsv2/blob/d1b37dbfff5e973bd09d08753f0b41585b7225d6/ARCHITECTURE.md#L97-L129) show these two probes against the legacy checkout with JDK 8:

| Command | Recorded result | What it established |
| --- | --- | --- |
| `mvn -pl config -am compile` | Exit code 0 | The selected config module and required reactor dependencies compiled. |
| `mvn -pl account-service -am test` | 14 tests ran: five passed and nine errored | Some service logic passed; embedded MongoDB initialization blocked the other tests. |

These are historical results, not commands expected to reproduce those failures on the modernized checkout. The nine errors traced through `Failed to load ApplicationContext` to an embedded MongoDB download returning HTTP 403. The pinned binary also targeted i386, which would not run on the Apple Silicon host.

The probes did **not** establish that the whole application ran or that its integration behavior was correct. They did give me a narrower next step: replace the test dependency and rerun the affected tests before changing the production stack.

That result saved me from making a very tidy, very expensive mistake. I had already started thinking about which parts of the architecture I might replace. One broken test dependency did not justify redesigning the application, and five passing tests established behavior I could check for unintended changes during modernization.

The [modernization plan](https://github.com/samqbush/piggymetricsv2/blob/d1b37dbfff5e973bd09d08753f0b41585b7225d6/MODERNIZATION_PLAN.md#L29-L65) turned that evidence into a capture-then-upgrade sequence:

1.  Replace the embedded database dependency with Testcontainers and establish a green baseline on the existing stack.
2.  Put that baseline in GitHub Actions before changing the production runtime.
3.  Move from Java 8 to Java 21 and Spring Boot 3.3.
4.  Replace obsolete components behind their existing interfaces: Zuul with Spring Cloud Gateway, Hystrix with Resilience4j, and the retired OAuth stack with Spring Authorization Server and JSON Web Token (JWT) resource servers.
5.  Carry the baseline forward and add contract checks around the parts whose behavior changed.

The first acceptance gate was a passing baseline on the old stack, not merely the successful installation of a replacement dependency. Running checks in CI and enforcing them as merge requirements were also separate steps in the plan.

The [result summary](https://github.com/samqbush/piggymetricsv2/blob/d1b37dbfff5e973bd09d08753f0b41585b7225d6/README.md#modernization-at-a-glance) records the Java and Spring upgrades while retaining the microservice decomposition that the application exists to demonstrate. Eureka and Cloud Config stayed; the two monitoring modules used by the retired Hystrix and Turbine stack were removed. The in-scope build went from nine modules to seven.

Those versions describe the experiment, not a recommendation to select the same versions today. Choose targets against your current support requirements. The useful lesson is how the repository evidence narrowed the change.

## The method changes with the system

The same process produced different answers on two smaller applications. Their pinned reports describe these choices:

| Application | What stayed | What changed | Strategy |
| --- | --- | --- | --- |
| [BrowserQuest](https://github.com/samqbush/browserquest-v2/blob/e535c16838f12f2d7d641f94f8cf4cd45b63dbd0/BEFORE_AFTER.md) | Canvas renderer, pathfinding, world model, protocol, and game-loop model | Node 0.4.7 to Node 22, two obsolete WebSocket stacks to `ws`, plus tests and GitHub Actions | Upgrade and swap |
| [DOOM](https://github.com/samqbush/doomv2/blob/523f0446768136f1be0af81f73264093997c8170/README.TXT) | Renderer, 35 Hz simulation model, and WAD game-data format | X11 video and OSS audio replaced with SDL2; platform code adapted for modern 64-bit systems | Preserve the core and replace the platform |

The comparison needs one important qualification: [DOOM’s checks](https://github.com/samqbush/doomv2/blob/523f0446768136f1be0af81f73264093997c8170/README.TXT) froze outputs from the modernized engine itself. They protected against later regressions; they did not independently prove parity with a period-correct legacy binary. Naming that limit is part of choosing an honest safety level.

### Scaling the method without pretending the product is finished

I then applied the method to [ADempiere](https://github.com/samqbush/adempiere2/blob/f6813cc5488725ccff865deda16d840e468cb975/docs/modernization/modernization-effort-report.md), a large Java suite covering ERP, customer relationship management, manufacturing, supply chain, accounting, and point of sale.

The scale changed the controls, but not the method. The work established a reproducible build, moved the runtime to JDK 21, preserved SOAP web-service contracts while replacing XFire with CXF and Jakarta, captured legacy web behavior, and introduced a modern web path for selected users. The first modern business partner write was compared with a result frozen from the legacy application.

The [fixed measurement report](https://github.com/samqbush/adempiere2/blob/f6813cc5488725ccff865deda16d840e468cb975/docs/modernization/modernization-effort-report.md#executive-summary) covers 30 merged modernization pull requests and 102,587.72 reconstructed Copilot credits through the first accepted portable demo. The credit total is not a dollar cost. More important, the report says exactly what the result was not: it was not a claim that every ADempiere screen or production deployment had been modernized.

I stopped because the proof-of-concept question had been answered. The result demonstrated a build on the selected runtime, old and new paths running together, and a real business write checked against the legacy result. Completing the rest would have required a product funding decision, not another technical proof. Stopping at that boundary was part of the method.

## Turn the method into an agent skill

After repeating this work, I didn’t want the evidence checklist and decision rules to live only in my notes. I encoded them in the public [`doc-and-modernize` agent skill](https://github.com/github/awesome-copilot/tree/main/skills/doc-and-modernize).

[Agent skills](https://docs.github.com/en/enterprise-cloud@latest/copilot/concepts/agents/about-agent-skills) are folders of instructions, scripts, and resources that Copilot can load when a task is relevant. A project skill can live with one repository:

```
.github/skills/doc-and-modernize/
├── SKILL.md
├── references/
└── scripts/
```

Only `SKILL.md` is required; the resource folders shown here are optional. The file needs YAML frontmatter with a `name` and a `description` explaining what the skill does and when to use it, followed by the instructions. The [creation guide](https://docs.github.com/en/enterprise-cloud@latest/copilot/how-tos/copilot-cli/customize-copilot/add-skills#creating-and-adding-a-skill) includes the full format.

Paraphrased from the [commit-pinned skill source](https://github.com/github/awesome-copilot/blob/1899b18da3fa5183652f86165917d553cba1850a/skills/doc-and-modernize/SKILL.md#L330-L349), its decision fork is:

-   If the old component can run at an acceptable cost, capture its behavior before upgrading.
-   If it cannot run without changes, build and verify a small modern slice first, then expand it.

The full skill adds the feasibility check, testability milestone, safety levels, phase gates, and evidence requirements.

The useful distinction is procedure versus policy. A shared skill can require repository evidence, bounded experiments, explicit safety levels, and runnable exit criteria. Your organization still needs to supply the parts only it knows:

-   Approved runtimes, frameworks, and hosting services
-   Application criticality and acceptable residual risk
-   Security, compliance, and change-control requirements
-   Which legacy or production results may be used as the expected answer
-   Who can approve the architecture and declare a production change complete

The skill should make those decisions visible. It shouldn’t make them for you.

## Start with one bounded application

Choose an application with an identified owner, known business value, and one workflow you can observe. Run the documentation workflow first. Review the architecture, commands, runtime surfaces, and unknowns with the people who own the system.

Then approve one experiment, not a portfolio rewrite.

Inspect the skill and its supporting files before adding it to a project. GitHub CLI’s `gh skill` commands are [in public preview](https://docs.github.com/en/enterprise-cloud@latest/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/add-skills#managing-skills-with-github-cli); check the current installation guidance when you’re ready to use them.

The post [How to choose the next safe step in application modernization](https://blog.github.com/ai-and-ml/github-copilot/how-to-choose-the-next-safe-step-in-application-modernization/) appeared first on [The GitHub Blog](https://blog.github.com/).
