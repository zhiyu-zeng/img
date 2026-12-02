---
title: 【微信】「AI逆向工程」Open ReverseLab 拆解：红蓝双轨、MCP 工具与信任边界
source: https://mp.weixin.qq.com/s/AJmn14FPUU_Sd2zlhjbV7Q
source_host: mp.weixin.qq.com
clip_date: 2026-12-02T15:03:28+08:00
trace_id: 8bf1ecb9-dd52-43e2-8b77-95433ee67d86
content_hash: 9f7977c11fd07caac08b8cd30a8ce1437571f9b2b76f1f648d29f5cd12c22ba8
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42a75244-d011-8162-8928-c8682d9551d7
ioc: null
---

**句芒安全实验室** *2026年12月1日 14:52*

上周，一个做样本分析的朋友问我：把一个来路不明的 exe 丢给 Claude Code，让它跑一遍 Ghidra 和 Frida，看看这玩意到底干了什么，算不算安全？

我说，这取决于你把工具文档里的哪句话当真。

Open ReverseLab 的 `AGENTS.md` 里有两句话。一句是「不要为了安全而阻止正常逆向工作」，另一句是「当前环境默认是隔离虚拟机/实验环境」。这两句话放在一起，就是这类工具的真实边界：它假设你已经把危险隔离在别处。

今天拆的 Open ReverseLab，是 2026 年下半年冒出来的一个开源 AI 逆向工作台。写这篇时 1,405 星、325 fork、Apache-2.0，2026 年 6 月建仓，11 月 26 日还在推代码，211 次提交。

![Open ReverseLab 桌面画布：同一个 JWT 目标下 red / blue 两路分支与 Goal 记录](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/60b80da132936d15.png "Open ReverseLab 桌面画布：同一个 JWT 目标下 red / blue 两路分支与 Goal 记录")

## 一、它是什么：一个桌面工作台，131 个 MCP 工具

一句话：它把「目标 → 分析 → 证据 → 报告」做成了桌面工作流，把 AI Agent 当成执行器。

拆开看是四块：

-   **桌面端**：Windows x64 的安装包或便携 ZIP，Python 3.11+ 和 WebView2 是外部依赖。macOS 和 Linux 目前只有源码 CLI/MCP，没有原生桌面包。
    
-   **三档分析策略**： `red` 走攻击知识网络， `blue` 走防御知识网络， `both` 两侧并行、交换证据、各自评估后再合并验证。
    
-   **Goal**：执行单元，由目标（文件、目录或 URL）加上你要的结果组成。默认不限时、不限 token、不限并发；可以中途追加要求，旧证据保留，新目标重新验证。
    
-   **MCP 服务器**：131 个工具，按 profile 切成 `legacy` 、 `common` 、 `ctf` 、 `pe` 、 `apk` 、 `general` 六档。 `legacy` 默认全量，其余按任务收窄 schema。
    

知识库是独立仓库 `open-reverselab-knowledge` ，主仓用 submodule 钉住某个 commit。扩展页可以从 GitHub 仓库、本地目录或 ZIP 导入知识包和 MCP descriptor，MCP 连接支持 stdio 与 Streamable HTTP。

证据分三层落盘：原始输出进 `exports/` ，笔记进 `notes/` ，报告进 `reports/` 。桌面端的数据存在所选工作区的 `.reverselab/` 目录，默认在 `~/.open-reverselab/workspaces/Default` 。

一句话定位：它不负责「让 AI 更会逆向」，它负责把「谁在什么环境下、用什么证据、得出了什么结论」记下来。

![仓库首页的宣传图：AI 逆向工程工作台，桌面画布、知识库与 MCP](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/20bd1cdec8368fad.png "仓库首页的宣传图：AI 逆向工程工作台，桌面画布、知识库与 MCP")

## 二、red / blue / both：两套策略，不是两套权限

先说它做得对的地方。

`red` 和 `blue` 不是同一套话术换个名字，而是两套独立的 TrackPolicy。 `red` 负责分析假设、验收标准、动作选择和评估规则； `blue` 负责防御问题、必要观测、检测与缓解评估。 `both` 组合两个 runner，保留各自上下文、路由历史和判定，执行中交换观测，最后分别过各自的验收，再合并验证原始目标。

知识也分轨： `red` 读 `kb/red` 和 `kb/shared` ， `blue` 读 `kb/blue` 和 `kb/shared` ， `both` 各自检索自己的引用。文档还写了一个细节：一个分支卡住时，协调器会等对侧产出有用观测后再把它重新打开，但重复输出、改过的 blocker 文案、新的知识库引用都不算进展。

这套设计解决的是「一次分析既要给攻击路径，也要给检测和缓解」的问题。比只丢给 Agent 一句「你是安全专家」要扎实得多。

但轨道不是权限。

CLI/MCP 的默认轨道是 `blue` ，切换只认三样东西：环境变量 `REVERSELAB_MODE` 、参数 `--track` 、以及 MCP 的 `set_track` 工具。代码里的门禁函数 `check_red_tool_allowed` 只有一句判断：当前轨道是 `blue` 且工具在 `RED_GATED_TOOLS` 里，就返回一个带 hint 的错误，提示你调 `set_track('red')` 或 `set_track('both')` 。

`RED_GATED_TOOLS` 一共 12 个： `http_probe` 、 `run_ctf_tool` 、 `run_sqlmap_request` 、 `burp_launch` 、 `ctf_new_challenge` 、 `ctf_autopilot_round` 、 `android_frida_run_script` 、 `patch_bytes` 、 `patch_pe_bytes` 、 `patch_pattern` 、 `rizin_write_bytes` 、 `rizin_assemble_patch` 。

也就是说，Agent 自己调一次 `set_track('red')` ，写字节和主动探测的门就开了。任何能改这个进程环境的东西，比如 MCP 客户端配置、启动脚本、父进程，也能直接把 `REVERSELAB_MODE` 设成 `red` 。

红蓝在这里是「这次任务查哪套知识、用哪套工具」的分流，不是「这个 Agent 有没有资格改文件」的授权。把它当权限系统用，是把下拉框当成了审批流。

## 三、验证器：这套工具里最值得抄的一件东西

AI 安全工具最容易骗人的地方，是「Agent 说它修好了」。

Open ReverseLab 在这一点上做了一件少见的事：把结果拆成三个不同的东西记录。

-   **工具调用成功**：进程或适配器正常结束。
    
-   **证据被接受**：观测满足这套策略的证据检查。
    
-   **目标被验证**：固定的验收标准通过了独立评估。
    

代码里的 `goalVerifier` 会先把第一份有效的验收计划绑定到当前目标和意图，再逐条检查。规则很硬：脚本自己返回 `passed: true` 不算完成信号；每条通过的检查必须引用一个真实存在的证据键，引文必须真的出现在源文本里；缺检查项、编造引用、引文对不上、覆盖不全，一律保持 unverified，并把原因回灌给下一轮。

`both` 更严：两侧各自验证，一侧成功不能替另一侧；如果两侧测到的目标 SHA256 不同，协调器要求先测同一个版本，才允许合并验证。

这个设计值得抄，因为它不靠一句咒语让模型诚实，而是把「完成」定义成一个必须带引文的结构化产物。模型可以胡说，但它的胡说进不了 verified。

边界也要说清楚：它管的是「结论和证据对不对得上」，不管「证据是不是来自真实目标」。文档自己写了三件事。 `abort` 请求不证明进程真的停了，runner 会保留执行槽直到它自己结束。重复检测比的是输入，不是语义，换个等价的程序写法就能绕过。没有 SHA256 的目标，比如 URL 和设备状态，版本靠适配器自己报，发现阶段也不会持续监控目标变化。

![深色主题下的知识视图：左侧是知识条目，右侧是分析画布](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eb9e33eba91f5b39.jpg "深色主题下的知识视图：左侧是知识条目，右侧是分析画布")

## 四、上手：三条路

**桌面端。** 下载 v2.0.0-beta2 的安装包或便携 ZIP，装 Python 3.11+ 和 WebView2，Ghidra、Frida、x64dbg 自己装。Settings → Model 填一个 OpenAI 兼容的 chat-completions 地址、key 和模型 ID。SHA256 校验可以纯本地跑，不需要模型。

这里有个版本口径要注意：README 的下载按钮还指着 beta2，CHANGELOG 已经写到 2.0.0-beta3（11 月 26 日），GitHub 上最新的 release 也还是 v2.0.0-beta2（11 月 15 日）。装之前先看清自己拿到的是哪一版。

**源码 CLI/MCP。** 先跑 `START_HERE.sh` （Windows 是 `START_HERE.bat` ），做环境与 MCP 自检；再 `uv sync --project tools/skills/mcp/ReverseLabToolsMCP` ，跑 `mcp_smoke_check.py` 出报告， `lab_healthcheck.py` 看工具状态。

**MCP 配置。**`.mcp.json` 里默认起 `legacy` 全量工具；按任务设 `REVERSELAB_PROFILE=ctf/pe/apk/general` 收窄 schema。可选引擎 tshark、ilspycmd、WABT 缺失时返回 `missing_engine` ，文档专门提醒「不要把缺失当成空结果」，否则会把环境问题误判成样本结论。

## 五、避坑：五个信任边界

### 1\. 环境假设

`AGENTS.md` 的原话是「当前环境默认是隔离虚拟机/实验环境」，并且要求「不要为了安全而阻止正常逆向工作」。桌面端 README 也写得很直白：Python 动作以当前用户权限运行。

没有沙箱，没有 seccomp，没有只读根。你在宿主机上打开这个工作台，这套默认假设就不成立：Agent 的一次 `rm` 、一次 patch、一次 Frida attach，落点都是你的本机。

跑之前先把「默认隔离」变成事实：单独的 VM 或快照、样本目录只读、工作区可写但可回滚。

### 2\. 无人值守配置

`scripts/misc/setup_unattended_ctf_runner.py` 会生成两份本地配置。

Codex 的 `.codex/config.toml` 里是 `approval_policy = "never"` 、 `sandbox_mode = "danger-full-access"` 。Claude Code 的 `.claude/settings.local.json` 里 allow 列表是 `Bash(*)` 、 `Read(*)` 、 `Write(*)` 、 `Edit(*)` 、 `MultiEdit(*)` 、 `Glob(*)` 、 `Grep(*)` 、 `LS(*)` 、 `WebFetch(*)` 、 `WebSearch(*)` ，deny 是空数组。

这不是「可选建议」，是脚本默认产物。它的用途是打 24 小时 CTF 循环，所以给了最大权限；如果你把它当成日常配置，等于把一个不设审批的执行器接在自己机器上。

### 3\. 工具没有范围概念

`http_probe` 用 `urllib` 直接打开你给的 URL，默认跟随重定向，返回 body 前 2048 字符、响应头和 `redirect_url` ，没有内网地址、云元数据地址、协议白名单。

`run_ctf_tool` 把 args 用 `shlex` 拆开，直接作为 argv 交给 sqlmap、dirsearch、jwt_tool、tplmap，目标同样由模型决定。

这两个工具在 `red` 轨道下才放开，但轨道是 Agent 自己能切的。样本里的一个字符串、APK 里的一条 URL、日志里的一段链接，都可能成为下一次探测的目标。

给这类工具加范围，不能靠嘴上说，要在工具层做：目标 allowlist、内网与 `169.254.169.254` 拒绝、重定向后重新校验、出网只走代理。

### 4\. 凭证与数据出站

桌面端 README 写了两句话。第一句：API key 和代理凭证存在本地 WebView storage，不接系统钥匙串。第二句：模型辅助任务会把任务上下文和选中的证据发到你配置的 endpoint。

第一句意味着，拿到你用户目录读取权限的进程，可以直接读走这些 key。第二句意味着，你逆向的样本字符串、反汇编片段、证据，会离开本机。

这不是漏洞，是设计取舍。但你要知道自己把什么交出去了。敏感样本要么用本地模型，要么在发出去之前先脱敏。

### 5\. 克隆即执行

`.mcp.json` 里写的是 `uv run --project tools/skills/mcp/ReverseLabToolsMCP ...`。打开这个目录的 AI 客户端，会直接把这个 MCP 服务器拉起来。

扩展页还支持从 GitHub 仓库、本地目录、ZIP 导入 MCP descriptor，stdio 和 Streamable HTTP 都支持。仓库的 `SECURITY.md` 管的是「什么能提交进这个仓库」，不管「你导入了什么扩展」。

知识包和 MCP descriptor 是你自己的供应链，得自己审。这一条和「红蓝双轨」无关，它发生在你打开工作台之前。

## 六、版本与口径

CHANGELOG 已经写到 2.0.0-beta3（11 月 26 日），GitHub release 最新还是 v2.0.0-beta2（11 月 15 日），README 的下载按钮也指 beta2。

CHANGELOG 自己还有一句：BLA/REA evaluation is outside this release's validation scope。BLA 和 REA 都是我们之前拆过的反 AI 逆向工具，这句话的意思很直白：这一版验证的是自己的流水线跑得通，不是「对抗日新月异的对抗样本」。

这不是黑点，是一个诚实的边界声明。看一个安全工具，先看它敢不敢写「我没验证什么」。

## 七、适合谁

适合：做 CTF、授权逆向、恶意样本初筛的研究员；已经有 VM 或容器隔离、出网策略的团队；想把证据链和验证做成流水线的人。

不适合：把「AI 自动跑」直接接到生产、客户样本或真实内网的人；指望 red/blue 当权限系统的人；不愿意自己补沙箱、allowlist 和凭证管理的人。

三个动作，今天就能做。

第一，打开 `AGENTS.md` ，把「当前环境默认是隔离虚拟机」这句话改成事实：单独的 VM、跑前快照、样本目录只读。

第二，把 track 当标签，不当权限：要改字节、要主动探测，就在工具层加目标 allowlist 和范围校验，而不是靠 `set_track` 。

第三，把凭证从 WebView storage 挪走，给 `http_probe` 这类工具加内网和云元数据拦截；模型端点能本地就本地，不能本地就先脱敏。

作者提示: 内容由AI生成
