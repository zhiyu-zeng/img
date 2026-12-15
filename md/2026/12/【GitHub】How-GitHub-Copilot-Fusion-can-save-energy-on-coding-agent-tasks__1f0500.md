---
title: 【GitHub】How GitHub Copilot Fusion can save energy on coding agent tasks
source: https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/
source_host: blog.github.com
clip_date: 2026-12-16T04:18:48+08:00
trace_id: ab3a055b-54c5-4be2-9f36-67674169d784
content_hash: 53f9a33580955770ce823344a3c7c2b91adad9fa30ef2cb66c25db6685dc9411
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43775244-d011-813f-8cac-c756da976ddd
ioc: null
---

In a new analysis with Microsoft's AI for Good Lab, Copilot Fusion used an estimated 41% less energy per attempt than the runner-up on Terminal-Bench 4.1. Here's what we found and how we measured it.

GitHub Copilot Fusion delivers frontier-level coding performance at a lower cost, as demonstrated by recently published benchmarkson [Artificial Analysis and Terminal-Bench 4.1](https://blog.github.com/ai-and-ml/copilot-fusion-1-among-coding-agents-at-one-third-the-cost/).[\[1\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref1) [\[5\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref5) New analysis suggests that the same efficiency can also reduce the energy needed to get work done while maintaining excellent coding performance.

This analysis estimated the energy used to complete the tasks in the Terminal 4.1 benchmark and builds on Microsoft’s AI for Good Lab’s earlier peer-reviewed work on the energy demand of large language models.[\[3\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref3) We found that Copilot Fusion Max **cost 58% less** and used an estimated **41% less energy** per attempt than the runner-up at the time of the study, Opus 5.5 Max with Claude Code.

## What Copilot Fusion does

Instead of picking the same model for every task in a long coding session, [Copilot Fusion](https://docs.github.com/en/copilot/concepts/models/copilot-fusion) decides and orchestrates which models to call and when. Sometimes one model can handle the whole task. Other times, it helps to have a second model check the work.

For example, in a pattern called a cascade, an efficient model drafts a solution. A second model checks the draft and decides whether to accept it or ask a stronger model to try again.[\[4\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref4) That review takes energy, too. To see how the choices added up, we counted the work of all models Copilot Fusion Max used on Terminal-Bench 4.1.

## The results: Lower estimated energy and the best performance

Terminal-Bench 4.1 uses automated, task-specific tests to determine whether an agent successfully completes a coding or other computational task. Each coding agent configuration was evaluated five times on each of the same 66 tasks, for a total of 330 attempts. The reported cost and estimated energy consumption are averaged across all attempts, including unsuccessful ones.[\[1\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref1)

As Figure 1 shows, Copilot Fusion Max succeeded on **235 attempts (71.2%)**, averaging $6.02 and an estimated 471 watt-hours (Wh) per attempt. The runner-up at the time of analysis, Claude Code with Opus 5.5 Max, succeeded on **217 attempts (65.8%)** at $14.30 and, based on estimation matching to open-source models of comparable performance, 800 Wh per attempt.

Developers care about that benefit. In our [survey with the Yale Program on Climate Change Communication](https://github.blog/news-insights/research/developers-want-more-efficient-software-heres-what-over-1000-github-users-told-us-they-need/), 80% of more than 1,000 GitHub users expressed interest in tools that make their code more energy efficient.[\[2\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref2) Also, as AI adoption grows across enterprises, optimizing the energy and resource use of coding agents is becoming an increasingly resonant topic.[\[10\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref10)

![Cost and estimated energy per attempt on Terminal-Bench 4.1: Copilot Fusion Max costs $6.02 and uses an estimated 471 Wh, versus $14.30 and 800 Wh for the runner-up. Resolution rates are 71.2% and 65.8%, respectively.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4acd07db5cfa3052.png)

***Figure 1.** Copilot Fusion Max had 18 more successful attempts. We estimate energy savings of 36% to 46% per attempt when we hold the runner-up at 800 Wh. Energy is estimated based on token usage and not measured directly from telemetry, with error bars corresponding to the interquartile range (Q1-Q3) across representative model deployments.*

These energy results are modeled estimates for the benchmark tasks, not telemetry readings of an individual developer's energy use. Teams often choose open-weight models, whose trained weights are publicly available. The highest-scoring entry in that group was Claude Code with Kimi K3.1 Pro. It succeeded on 197 of 330 attempts (59.7%) at $3.29 and an estimated 258 Wh per attempt.

Copilot Fusion Max had **38 more successful attempts**, a gain of 11.5 percentage points. That gain came at a higher cost and higher estimated energy use per attempt. Figure 2 shows the trade-off.

![Resolution rate versus cost and estimated energy per attempt for Copilot Fusion Max, the runner-up, and the best open-weight model. Fusion Max has the highest resolution rate, 71.2%, with lower cost and estimated energy than the runner-up but higher cost and estimated energy than the open-weight model.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f04bb7e50ae2c9a7.png)

***Figure 2.** Higher points mean a greater share of successful attempts. Points farther left cost less in panel A or used less estimated electricity in panel B. The score gap rounds to 12 percentage points. Energy is estimated based on token usage and not measured directly from telemetry, with horizontal error bars corresponding to the interquartile range (Q1-Q3) across representative model deployments. Vertical bars are 95% confidence intervals for resolution rate.*

## Where the energy savings came from

A lower bill doesn't tell us how much electricity was used. Neither does a token count on its own. Across all its calls, Copilot Fusion Max used **56% fewer tokens** per attempt than the runner-up (Opus 5.5 Max with Claude Code). Yet it wrote almost as much, generating just **3% fewer output tokens**.

Most of the gap was in text the agents read, both for fresh and cached input tokens. Think of a file an agent keeps in context while it works through a bug. The first time the model reads it, the server processes that input from scratch. On later calls, the server can reuse saved work. Those cached tokens still count, but they generally take much less energy to process.

| **Average per attempt** | **Copilot Fusion Max** | **Runner-up model** | **Best open-weight model** |
| --- | --- | --- | --- |
| Fresh input tokens | 557,075 | 744,202 | 323,587 |
| Cached input tokens | 9,852,386 | 23,332,368 | 9,180,807 |
| Output tokens | 261,396 | 269,135 | 80,956 |
| Total tokens | 10,670,857 | 24,345,704 | 9,585,350 |

Counts include all calls in an attempt.

The best open-weight model wrote about 81,000 tokens per attempt, less than a third as many as Copilot Fusion Max. Generating tokens takes more energy than reading them, so the shorter output helps explain that model’s lower energy use at the expense of substantially reduced performance.

For the comparison with the runner-up, the bigger difference was **which models did the work**. Across 37,447 requests, lower-cost models wrote nearly two-thirds of Copilot Fusion Max’s output, substantially reducing the energy footprint.

We asked how much electricity Copilot Fusion Max would have used if every token had carried the runner-up’s energy cost. In that comparison, about **two-thirds of the estimated savings** came from Copilot Fusion’s mix of models. The rest came from differences in how many tokens the agents read, reused, and wrote. We walk through the calculation in the methodology.

Similarly, on a separate Artificial Analysis Coding Agent Index, Copilot Fusion Max also used about half as many tokens as Claude Code with Opus 5.5 Max and took about 40% less time per task.[\[5\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref5)

## Try Copilot Fusion in your own tasks

Try it on tasks your team repeats. Track how often the changes pass your tests, how much review they need, and what each attempt costs. Using less electricity can also reduce emissions. The carbon benefit depends on where and when the work runs and how the electricity is generated.

## Methodology

The same request to a large language model can take very different amounts of electricity to serve. At higher concurrency, more requests share the energy cost of running a server. To deliver faster responses, an operator may serve fewer requests at once. The chips, software, conversation length, and cooling needs also affect the result. The ML.ENERGY Benchmark documents how serving choices affect inference energy across models and tasks.[\[9\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref9)

We adapted the LLM energy estimation method from our previously published *Joule* study to agents that can call several models on one task.[\[3\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref3) We estimate the electricity used to run the models under common serving conditions. Actual deployments can differ, but our estimation captures a wide and reasonable range of variation in production deployments.

### Count the work in each attempt

For Copilot Fusion Max, we used the per-model usage logs, including calls that summarize context. For the other entries, we used Terminal-Bench 4.1’s published token totals. Coverage of summary calls can differ across logs.[\[1\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref1)

For each model m, we counted output tokens (O), fresh input tokens (F), and cached input tokens (C) for an average attempt, and computed energy according to the following equation:

![E\_attempt = PUE times the sum over models m of k\_m times (O\_m + rF\_m + r times sC\_m).](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/768cd026eb9343f1.png)

An output token has weight 1. A fresh input token has weight *r*. A cache input token uses a fraction *s* of the energy of a fresh input token, so its weight is *r × s*. The rate *k m* is the estimated Wh per output-equivalent token for that model before facility overhead. We sum across models and apply power usage effectiveness (PUE) to account for datacenter and cooling overhead.

### Calibrate against open-weight models

We used SemiAnalysis InferenceX coding-agent traces [\[6\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref6) on NVIDIA Blackwell B300 GPUs, which measures throughput and energy per token for various model and hardware combinations under realistic agentic workloads. We selected runs near 60 P90 decode tokens per second per user, interpolating between neighboring runs where needed. This meant that at the target, about 90% of requests stream at least 60 tokens per second for each user.[\[6\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref6) This is a relatively low concurrency, high-speed serving, often used for agentic and reasoning workflows.

| **Model in the benchmark or routing logs** | **Open-weight energy reference** |
| --- | --- |
| Claude Sonnet 5 and 5.5 | GLM-5.2 |
| Claude Opus 4.8 | DeepSeek V4 Pro |
| Claude Opus 5.5, GPT-6 Sol, and GPT-6.1 Sol | Kimi K3.1 Pro |
| GPT-6 Astra | Kimi K3.1 Pro, extrapolated for performance / size |

### Relative token weights and facility overhead

We used measurements from large-scale production deployments to estimate relative token weights. For example, our calibration allocates the energy of an additional output token at about 25 times that of a fresh input token in one deployment and 32 times in another. The lower end of our input range captures optimizations such as disaggregated prefill and other optimized processing of input tokens. Point estimates use mean token weights and median PUE (the total data center electricity divided by IT equipment electricity). The cached / fresh input ratio (*s*) was estimated based on reported latency reduction due to input token caching, and we consider it a conservative upper bound of energy use.

| **Parameter** | **5th percentile** | **Median** | **95th percentile** | **Point value** |
| --- | --- | --- | --- | --- |
| Fresh input / output (*r)* | 0.65% | 3.63% | 4.00% | 3.10% |
| Cached / fresh input (*s*) | 1.00% | 6.47% | 10.00% | 6.09% |
| Cached input / output (*rs*) | 0.016% | 0.183% | 0.380% | 0.189% |
| PUE (industry-wide range) [\[3\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref3) | 1.05 | 1.30 | 1.60 | 1.30 |

In 10,000 Monte Carlo simulations, we drew the parameter *r* and *s* independently from scaled beta distributions, multiplied them by the cache weight, and sampled PUE from a lognormal distribution. Each draw used the same values across models. The interquartile range for Copilot Fusion Max was 428–516 Wh per attempt. Holding the runner-up at 800 Wh per attempt gives an estimated savings range of 36% to 46%. This range reflects uncertainty in the relative token energy contributions and data center overhead. Hardware and model specifications and serving concurrency could move results outside of these approximated ranges. This is an estimation of energy usage in production servings and not an exact measurement in any model provider or client.

InferenceX combines measured throughput with a provisioned power budget. We use this measurement, along with the InferenceX reported served token counts for each model and power utilization, to define *k m* for open-weight model. For closed models, we chose open-weight counterparts using benchmark performance, release dates, reference throughput, and size estimates and interpolate the closed-model energy footprint. CLEER describes a related matching approach. Artificial Analysis and LLM Stats provide public comparisons.[\[7\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref7) [\[8\]](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/#ref8) We used Kimi K3.1 Pro’s own benchmark for its rate. The other matches are modeling assumptions. The table above presents the referential model used for energy interpolation.

## References

1.  Terminal-Bench 4.1. [Leaderboard](https://www.tbench.ai/), November 19, 2026 snapshot. Harbor publishes the individual runs for [Copilot Fusion Max](https://hub.harborframework.com/datasets/terminal-bench/terminal-bench/5/leaderboards/4-1-0/rows/9ab09ca7-525a-4724-8d34-ba3510f13591?group=job,model), [Claude Code with Opus 5.5 Max](https://hub.harborframework.com/datasets/terminal-bench/terminal-bench/5/leaderboards/4-1-0/rows/24f711aa-b0cc-4f09-8627-b5f70a27b73b?group=job,model), and [Claude Code with Kimi K3.1 Pro](https://hub.harborframework.com/datasets/terminal-bench/terminal-bench/5/leaderboards/4-1-0/rows/15509703-7b48-4d53-be5d-4974ee61ad14?group=job,model). The Copilot Fusion Max token breakdown comes from GitHub’s per-model logs.
    
2.  GitHub and the Yale Program on Climate Change Communication. [Survey of 1,039 GitHub users on energy-efficient software](https://github.blog/news-insights/research/developers-want-more-efficient-software-heres-what-over-1000-github-users-told-us-they-need/).
    
3.  Oviedo et al. [Energy use of AI inference, efficiency pathways, and test-time scaling](https://doi.org/10.1016/j.joule.2026.102430). Joule (2026).
    
4.  GitHub Docs. [About GitHub Copilot Fusion](https://docs.github.com/en/copilot/concepts/models/copilot-fusion).
    
5.  Artificial Analysis. [Copilot Fusion in the Coding Agent Index v2.0](https://artificialanalysis.ai/articles/github-copilot-fusion-orchestrates-anthropic-and-openai-models-to-balance-performance-and-cost). GitHub reports the timing comparison in its [Copilot Fusion release announcement](https://github.blog/changelog/2026-10-28-route-and-orchestrate-models-with-github-copilot-fusion/).
    
6.  SemiAnalysis. [InferenceX methodology](https://inferencex.semianalysis.com/about) and [P90 interactivity definition](https://inferencex.semianalysis.com/glossary/p90-interactivity). B300 data from December 1, 2026.
    
7.  Sustainable AI Group. [CLEER technical report](https://reports.sustainableaigroup.com/CLEER-Tech-Report/), sections 5–6.
    
8.  Artificial Analysis. [Model performance](https://artificialanalysis.ai/leaderboards/models) and [provider throughput](https://artificialanalysis.ai/leaderboards/providers). LLM Stats. [Model comparison](https://llm-stats.com/models/compare) and [GLM-5.2 and Kimi K3.1 Pro](https://llm-stats.com/models/compare/glm-5.2-vs-kimi-k3.1-pro).
    
9.  Jae-Won Chung et al. [The ML.ENERGY Benchmark: Toward Automated Inference Energy Measurement and Optimization](https://proceedings.neurips.cc/paper_files/paper/2025/hash/9dc510e3d7b0b3b2a58ffed7a3ad6b0f-Abstract-Datasets_and_Benchmarks_Track.html). NeurIPS (2025). [ML.ENERGY Leaderboard](https://ml.energy/leaderboard/).
    
10.  Watershed. [Estimating GHG Emissions from AI Use: Framework for Corporate-Level Measurement](https://cdn.sanity.io/files/3ogo9b9g/production/2623a182a6099bf3ddb05cd17f4d23b653111a31.pdf). October 2026 update.
     

The post [How GitHub Copilot Fusion can save energy on coding agent tasks](https://blog.github.com/ai-and-ml/github-copilot/how-github-copilot-fusion-can-save-energy-on-coding-agent-tasks/) appeared first on [The GitHub Blog](https://blog.github.com/).
