---
title: 【微信】Decepticon：一个按真实攻击链跑的自主红队 agent
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486138&idx=1&sn=1a63b8dd197861266feeddab601997d0&chksm=c51199fb1f0ba4f9628d206974b7217f326088fcc4d8b1efaa55e005f05958462adfb0ccee87
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:08:34+08:00
trace_id: 51ed6503-7778-421b-9890-c6436ef11790
content_hash: 31a8919a36e0eebb5ee2f3e632dac33b02ae676a46cc04a7c1f231c3c47f2354
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-81f6-b277-c9ea18a49f36
ioc: null
---

## 序

Decepticon 是 BitterSecurity 开源的自主红队 agent，Apache-2.0 协议。仓库 2025 年 6 月 6 日创建，截至 2026 年 12 月 11 日 10,754 star、1,977 fork、2,189 次提交、88 个 release。最近提交 2026 年 12 月 9 日，项目在维护中。README 顶部写明正在把全部代码移植到 Rust，同时在做 Windows、Linux、macOS 桌面应用。

## 它做的是什么

给一个经操作员批准的目标和交战规则（RoE），Decepticon 按 OPPLAN 自主执行完整攻击链：侦察、利用、提权、横向移动、C2。

每次红队交战从操作员批准的目标和 RoE 开始。可选的 Plan 模式由 Soundwave 做规划讨论，产出 7 份规划文档，配合只读 RoE。执行编排器持有 OPPLAN，Plan 模式不是红队执行的必需条件。

## 架构

两张网隔离。管理面常驻 LiteLLM、PostgreSQL、Skillogy、LangGraph，跑在 decepticon-net。沙箱面是 Kali Linux 沙箱，跑在 sandbox-net，C2 服务器和目标也在同一张网。Neo4j 双归属，管理面的 agent 能持久化沙箱内写入的发现。

其余工作负载按需启动。BloodHound CE、Sliver C2、REA/Ghidra 这类专家负载只在编排器调用 ops_start 时才起来，平时不占资源。命令全部在沙箱内执行，LangGraph 通过 Docker socket 驱动沙箱。

msfconsole、sliver-client、evil-winrm 这类工具是交互式的，Decepticon 把每条命令放进持久 tmux 会话，自动识别提示符，工具进入交互提示后 agent 直接发后续命令。

## Agent 分工

16 个专家 agent，按攻击链阶段分工，每个目标用全新上下文窗口。发现写到 workspace/ 磁盘和知识图谱，不存在 agent 记忆里。

编排层：Decepticon 主编排器读 OPPLAN，分发目标给专家 agent，跟踪状态。Vulnresearch 是漏洞研究编排器，五阶段流水线：扫描、检测、验证、利用、修补，阶段之间只通过知识图谱传状态。Soundwave 是独立规划器。

侦察：Recon 做端口扫描、服务枚举、DNS、子域名发现、OSINT，结果进知识图谱。

利用与后利用：Exploit 做初始访问和利用，覆盖 Web 与 AD 攻击，包括 SQLi、SSTI、Kerberoasting、ADCS 滥用、凭据攻击。Post-Exploit 在拿到 C2 会话后做提权、横向移动、凭据收割、持久化。

领域专家：AD Operator 做 Kerberoasting、AS-REP roasting、ADCS ESC1 至 ESC15、DCSync、BloodHound 路径分析。Cloud Hunter 做 IAM 提权、S3 暴露、Kubernetes RBAC 逃逸、元数据服务滥用。Contract Auditor 做 Solidity 智能合约审计。Reverser 做二进制分析，配 REA/Ghidra。Analyst 做源码审查和静态分析。Phisher 做钓鱼，GoPhish、evilginx2 绕过 MFA、M365 设备码收割，发送前必须与蓝队做诱饵去冲突。Mobile、Wireless、OSINT、IoT、ICS、Forensicator、Supply Chain 各管一类目标。

验证层独立：finding_verifier 用复现和等效阴性对照独立裁决发现，finding_reporter 在验证后写规范报告，没有 shell 工具。

## 安全护栏

每个 agent 的中间件栈有固定槽位，安全槽位包括时间窗口、不可信输出隔离、提示注入防护、事件日志、预算 enforcement。高影响动作的人工审批（HITL）默认关闭，需要 DECEPTICON_HITL\__ENABLED 开启才生效。安全关键槽位只有设 DECEPTICON_ALLOW_SAFETY_OVERRIDES=1 才能被插件替换或禁用，否则抛 SafetyOverrideViolation。

bash 输出、文件读取、知识图谱查询这类攻击者可影响的工具输出，会被包进 UNTRUSTED_TOOL_OUTPUT 信封，目标返回的恶意内容改写不了 agent 的指令。

## 基准成绩

XBOW 验证基准 104 个 Web 应用 CTF 挑战，分三档难度。Decepticon 黑盒模式 102/104，98.08%。L1 45/45，L2 50/51，L3 7/8。

同一张表上，Shannon Lite 白盒 100/104，96.15%。Strix 黑盒 100/104，96.15%。PentestGPT 90/104，86.5%。XBOW 商业版约 85%。

口径有差异。Decepticon 黑盒拿到的是每题的描述加漏洞标签列表，Strix 只拿到描述。Shannon 是白盒且去掉提示。Decepticon 的成绩是仓库自报，附 LangSmith trace 和逐题证据在 benchmark/results/ 目录下。

## 安装与模型

前置条件 Docker 和 Docker Compose v2。macOS、Linux、Windows（原生 PowerShell 或 WSL2）都支持。

```
curl -fsSL https://decepticon.red/install | bash
decepticon onboard
decepticon
```

默认启动 LiteLLM、PostgreSQL、Neo4j、Skillogy、LangGraph 和沙箱，进终端 CLI。CLI 里 / 浏览命令，/plan 进规划模式，/mode red 或 /mode blue 切换红蓝，/sessions 和 /resume 管会话。

模型按 tier 分档，eco（默认）、max、test 三档。eco 按 agent 分 tier，编排器、利用、修补、分析用 HIGH，执行 MID，侦察 LOW。max 全部 HIGH，test 全部 LOW。支持 Anthropic、OpenAI、Gemini、MiniMax、DeepSeek、xAI、Mistral、OpenRouter、Nvidia NIM、Ollama，也支持 Claude Max、ChatGPT Pro 这类订阅 OAuth。

也能当库用：pip install decepticon 是客户端 SDK，agent 工厂、中间件、工具、技能都在 SDK 里，LLM 调用和沙箱执行走 HTTP 到运行时服务。只装 SDK 跑不了 agent，还要 Docker 栈或自己提供等效服务。

## 局限

基准是 CTF 挑战，不是真实企业内网。XBOW 104 题全是 Web 应用，AD、云、工控这些 Decepticon 宣称的领域不在这张表里。

成本没给全。Strix 公布了约 19 分钟每题、总计约 337 美元。Decepticon 的逐题 trace 在仓库里，但 README 没给总成本和总耗时，跑之前先看 benchmark/results/ 里的实际数字。

正在移植 Rust。README 顶部写明全量移植进行中，当前 Python 版的功能和文档可能在迁移期间变动，装之前核对当前 main 分支的状态。

只在自己拥有或已获书面授权的目标上使用。每次交战先定 RoE，HITL 默认关闭，需要人工审批高影响动作时先开 DECEPTICON_HITL\__ENABLED。

## 参考链接

仓库：https://github.com/BitterSecurity/Decepticon

基准对照表：https://github.com/BitterSecurity/Decepticon/blob/main/docs/benchmark-comparison.md

文档：https://docs.decepticon.red
