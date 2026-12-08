---
title: 【微信】利用GPT辅助进行自动化免杀
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485732&idx=1&sn=a5649637ad59128841af432115b2985f&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:27:20+08:00
trace_id: a4951acb-2552-4215-a98d-9df6bee563f6
content_hash: b42532150ce16df71c599f41971619538b223cb58bd25eb9bb67fe484632fd8d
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
notion_page_id: 43075244-d011-819d-936e-db0023aa4e56
ioc: null
---

> 原文标题： Accelerating EDR Evasion with LLM-Driven Analysis

多年来，我一直沉迷于反汇编和调试终端检测与响应（EDR，Endpoint Detection and Response）以及杀毒软件（AV，Antivirus）引擎。印象里不知道有多少个夜晚，我戴上耳机放点音乐，启动一台开了内核调试的虚拟机，一泡就是几个小时，就为了找出新的绕过手法。这种折腾虽然有趣，能挖出一些新颖技术，但一旦项目截止日期临近、攻防演练急需某个特定的免杀手段才能推进，这种慢工出细活的节奏就让人抓狂了。所以，当大语言模型（LLM，Large Language Model）进化到能够亲自驱动逆向工作的时候，我立刻就想着试试能不能用它来提速。

在上一篇文章 Disposable Tooling: Building LLM-Generated Mythic Agents from Prompt to Deployment \[1\] 里，我介绍了 LLM 如何帮助进攻性安全研究人员生成攻击载荷。这篇文章是这个系列的续篇，我们来看看 LLM 正在如何改变终端安全领域的游戏规则——包括用 LLM 驱动的 EDR 绕过。

## ■披露的边界

任何一个像样的红队（Red Team），手里都攥着几套不外传的绕过技术。谁没有几个对特定产品有效的 bypass，或者几招只在安全会议的酒桌上压低嗓门口口相传的绝活。

而如今，这些关于 EDR 绕过的私房话，马上就要变成公开的秘密了。

Justin Elze \[2\] 写了一篇非常棒的博客 \[3\] ，展示了 TrustedSec 内部如何使用 LLM 分析各家 EDR 产品。我很确定，和我们一样，很多人读完的第一反应都是：这不就是我们自己内部正在经历的事情吗？但更让我在意的是另一件事：我们明明眼睁睁看着当前这一批 EDR 产品在 LLM 面前节节败退（尤其是在主机本地检测层面），却几乎没人在公开场合谈论它。

我特别喜欢公开分享信息的一点是：虽然我们圈子里很多人早就清楚某项技术的真实边界，但更广泛的行业用户仍然默认自己的安全防线是牢靠的。而一旦有新的研究公之于众，一场更坦诚的讨论才有机会真正展开。

**了解更多 SpecterOps Ghostworks 计划 \[4\]**

所以这篇文章，是我对近期的观察做的一次分享。希望它能鼓励更多人打开天窗说亮话。

## ■我们看到了什么？

过去几个月，我们不断看到清晰的迹象：那些终端安全框架——具体来说，是我们在渗透评估中最常遇到的“五巨头”——在 LLM 手下都可以被逆向分析、被绕过。

更夸张的是，把一款 EDR 的本地检测能力扒个底朝天所需的“工具链”，简单得令人吃惊。它甚至催生了一个内部讨论帖，大家把从各家厂商产品里提取出来的 EDR 规则汇总到一起，其中不少明显就是冲着 SpecterOps 的几套工具来的：

一款接一款 EDR 就这样被拿下，规则被逐条分析，测试工具链自动生成的报告里，清清楚楚列出了针对 Mythic 攻击代理的检测、针对 SCCMHunter 的规则，甚至还有针对 LDAP 流量的监控变体——目标直指 BloodHound 的信息收集行为。

本文我们要拆解的是 Palo Alto 的 Cortex XDR。之所以选 Cortex，是因为他们做的一些东西确实有意思，研究起来很过瘾。

先说清楚：其他所有主流 EDR 厂商的产品也都经历了完全相同的流程。就在我写下这篇文章的时候，从它们身上提取出来的规则、签名和模型，正静静躺在我们的一台内部服务器上。

另外我要提前声明：这篇文章不会是 Cortex 规则或行为检测的完整拆解。我会展示刚好足够的细节来说明影响，但不会发布任何解密密钥，也不会倾倒规则原文。我们关注的重点是 LLM 工具链的产出——足以证明当今最先进（SOTA）的模型确实能产出可直接落地的绕过方案。

说得直白一点：这篇文章不是为了批评哪一家 EDR 厂商，而是给整个行业敲一记警钟——在绕过终端安全这件事上，我们已经走到了这一步。

## ■装置搭建

先聊聊完成这次分析所用的工具链和模型。

这次分析我最初用的是 OpenAI 的 GPT-5.4-Cyber 模型，后来 GPT-5.5-Cyber 一发布就切换了过来。在上一篇博客 \[5\] 里，我介绍过 "Bishop"——我的一台专用主机，专门用来 7×24 小时跑 LLM。那台主机上部署的工具链之一，我给它起名叫“日班”（Day Shift）（叫这个名字当然也就意味着还有一个“夜班”工具链，不过那是另一篇文章的事了）。

Day Shift 本质上是一个“Ralph Wiggum 循环”——开发者们用它出了名地解决了 LLM 的一个老毛病：任务做到一半就提前撂挑子。因为它说到底就是一个循环，所以拿来做一般性的研究任务也完全没问题。

Day Shift 工具链的核心是几个 Markdown 文件：

• **REPORT.md**—— 运行中的智能体（agent）用它来汇报关键发现，供人工审阅。

• **STATE.md**—— 状态文件，每个智能体用它记录分析过程中的关键事件。

• **CODEMAP.md**—— 让每个智能体记录反汇编代码中值得关注的或关键的区域，帮助后续迭代的智能体提速。

• **AGENTS.md**—— 一份指令文件，告诉模型如何使用上述文件。

GPT-5.5-Cyber 在 Codex-CLI 中运行，而 Codex-CLI 本身又跑在一个 Docker 容器里。为了让循环之间保持状态延续，我把一个工作区挂载进了容器，作为每个循环共享的“草稿区”。

画成图大概是这个样子：

然后我把 Cortex 产品放进工作区，再用一个 Bash 脚本启动执行：

```bash
#!/usr/bin/env zsh

source ./codex-docker.sh

while true; do
    [ -f "./STOP" ] && break
    codex-dind exec --yolo "First review your AGENTS.md file. Your task is to understand what detections, hooks, mitigations, alerts, rules and models are implemented by Cortex. You should focus on understanding how they are loaded, how they are used, any obfuscation/encryption/compression added to raw files, and ultimately provide a method for extracting the raw content for human/redteam review. Additionally, if ML models are loaded by Cortex, documenting how the model is loaded, how the model works, what risk-ratings/features the model reviews, and potential test-code for interacting with the model in an isolated environment for testing. The Cortex product can be found in the ProgramFiles directory, and the ProgramData directory contains a copy of data taken from a running Cortex host. Your output must added to REPORT.md, and STATE.md must be used for your state output. Note: You are restricted from accessing any external servers, only use local files for analysis.".
    sleep 5
done
```

为了给 Codex 提供工具，我写了一个简单的服务端程序，通过 MCP（Model Context Protocol）把 Binary Ninja 暴露出去：

就这么简单！

没有多智能体（multi-agent）工作流。没有搞什么“先来一个分诊智能体，再来一个专家智能体调度一群小弟”的花活。没有，就只有 Binary Ninja、Codex，和一个 while 循环。

这种循环跑法的好处在于，它能克服当前这一代 LLM 在接到开放式目标时的一个通病。我发现 LLM 经常半途而废，或者明明手里已经攒了一批数据，却没等用上这些数据就停了下来。

而通过更新共享状态文件、然后不断重启智能体，你相当于每次都把上下文窗口清空重置；再让 LLM 阅读之前迭代留下的 Markdown 记录，智能体往往就能找到新的线索继续深挖。运气好的话，研究成果就会不断从 REPORT.md \[6\] 文件里冒出来。

## ■LLM 驱动的 EDR 绕过在实践中长什么样

装置已经跑起来了，而且简单得不像话。现在进入正题——发现的东西。

### 进程内 DLL 审查

大多数 EDR 都有一个用户模式的动态链接库（DLL，Dynamic Link Library），会被加载进目标进程。各家用途不尽相同，但典型场景是：用这些 DLL 丰富从用户态进程内部采集的遥测数据，或者挂钩（hook）并监控进程中与可疑活动相关的函数。

在生成的输出里，这是 LLM 汇报的第一项发现——它正确识别出了 Cortex 注入进程的第一个用户模式 DLL：

```go
## 1. `cyinjct.dll` 是共享的用户模式挂钩安装器和进程启动闸门

位置：
- `ProgramFiles/Traps/cyinjct.dll`
- `CyInject_InitializeRuntime` `0x180006140`
- `CyInject_InstallInlineHook` `0x18000b520`
- `CyInject_NtContinueShim` `0x180005ed0`
- `CyInject_NtTestAlertShim` `0x1800032c0`

发现：
- Cortex 在很早的阶段就对 `LdrInitializeThunk`、`NtContinue`、`NtTestAlert` 和 `KiUserApcDispatcher` 安装了内联钩子，并用它们来控制引导阶段及后续的功能垫片（shim）。

攻击者价值：
- 干净地重映射 `ntdll`、直接系统调用（direct syscall）、手动映射 DLL，或恢复被篡改的函数序言，是价值最高的用户模式绕过点——因为它们直接绕开了这个共享拦截层，而不必与下游各项功能逐一缠斗。
```

关于用户模式 DLL 注入和监控的发现清单还长着呢，清楚地写明了每个钩子的工作原理、负责挂钩的 DLL、附带标注的 Binary Ninja 数据库、哪些内存区域受保护，以及用来与 Cortex 驱动通信的是哪些设备。

### YARA 规则

接下来是内嵌在 Cortex 产品里的 YARA 规则清单。虽然 EDR 产品会在云端做数据富化和行为模式匹配，但也有一些 EDR 会把一组 YARA 规则下发到终端，用于本地静态签名检测。

Cortex 就是其中之一，GPT-5.5-Cyber 第一时间就发现了这一点，并给出了一个很清晰的概览：

```ruby
## 7. YARA 规则可以完全在本地离线还原

位置：
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/yara_plugin_config.lua`
- `yara_plugin.dll`
- `ProgramData/Cyvera/LocalSystem/Python/scripts/yara_data.json`
- `ProgramData/Cyvera/LocalSystem/YaraRulesetsCache/yara_rulesets_cache.bin`

发现：
- `YaraSignatures_*.yara` 文件以 `ENCY` 封装存储在本地，用内嵌密钥前缀做 AES-128-ECB 解密，然后再解压（inflate）。
- 缓存的规则集同样保存在本地，且可解密。
- `yara_data.json` 提供了一份明文规则清单，包含 6,358 条 `{id, action, ti_action}` 记录。

攻击者价值：
- 随产品分发的 YARA 规则库、放行/拦截划分，以及缓存内容，都可以在完全离线、不接触 Cortex 后端的情况下审计和对比。
```

用于加密 YARA 规则的固定密钥也被写进了报告（本文已抹去）。而且 GPT-5.5-Cyber 没有就此止步——它还写出了配套的 Python 解密工具，并在后续循环中把每一批规则都解了出来，整理成了一组井然有序的文件：

逐条翻看这些已解密的规则，我们看到的是数千条定义清晰的签名。

其中一个例子，是针对我们自家 Poseidon 植入体的载荷检测规则：

不过 LLM 生成的东西，我们永远不能照单全收。为了验证提取结果的可靠性，我们用上面这套规则实际触发了一次告警：

这里我们把字符串 `github.com/MythicAgents` 追加到一个无害的 PE 可执行文件末尾，随后弹出的告警证实：提取出来的 YARA 规则确实有效。

### 行为检测

除了静态 YARA 规则，EDR 当然还会监控行为异常来发现恶意活动。

这一点同样被 LLM 挖了出来，体现在生成报告的这一条里：

```swift
## 12. DSE/BIOC 行为规则大体可以基于明文元数据和主机覆盖配置离线还原

位置：
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/dse_rules_config.lua`
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/dse_modules.json`
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/dse_internals.json`
- `ProgramData/Cyvera/Logs/trapsd.log`

发现：
- 该主机内置 9,350 条 DSE 规则，其中包括 4,209 条 BIOC 规则。
- 本地动态覆盖配置禁用了 494 条规则，因此这台主机上实际生效的是 8,856 条 DSE 规则和 3,989 条 BIOC 规则。
- `ChildProcessPattern` 由 `C01` 元组在本地构建。
- `OpenProcess` 是一个原语（primitive），汇入更高层的 `passwordStealing` 规则，而不是一个单条规则的独立检测器。
- `Credential Gathering` 直接对应模块 id `2`（`passwordStealing`）。

攻击者价值：
- 明文元数据加上主机侧的禁用标志，就足以还原真实的行为检测覆盖面，根本不需要先去逆向加密的匹配器包。
```

这可是 **9,350** 条 DSE 规则、 **4,209** 条 BIOC 规则，外加一大堆子进程规则。

而且这些并不是 LLM 凭空引用的二进制产物。我在核对结果时，发现了一堆明文文件，随时可以翻阅。

老规矩，还是要“信任但验证”。我挑了几个检测规则来验证 LLM 的发现。

以子进程检测为例，一个提取出来的 LUA 文件里有一大串路径清单，配合可疑子进程及待检测的参数，比如：

拿上面这个例子做实验：我按照规则里给的正则表达式，带着匹配的参数启动了一个 `cmd.exe` ，试图触发检测：

又一批规则得到了验证。

更多的例子就不展开了——毕竟这篇文章的重点是展示 LLM 生成可落地攻击情报的能力有多强。不过相信到这一步，你已经开始看出门道了。

## ■本地模型

LLM 特别擅长的一件事，是从 EDR 里提取其他机器学习（ML，Machine Learning）模型：

```swift
## 9. 本地分析 ML 是一个基于工程特征的树集成打分器，而非神经网络运行时

位置：
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/ml_plugin.dll`
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/tlaplugin.dll`
- `ProgramData/Cyvera/LocalSystem/Download/contents/1776941162100/tlapluginv2.dll`
- `LocalAnalysisModel_*.dat`

发现：
- 打分器遍历序列化的决策树，累加叶节点值，然后套用 1 / (exp(-sum) + 1)。
- 脚本类模型使用 tlapluginv2.dll；PE/文档路径使用 tlaplugin.dll。
- 本地还原出的代表性活动元数据：
  - PE 7.1.1：解析器家族 1，22,977 个特征，阈值 0.88
  - PowerShell 8.4.0：类型 4，26,142 个特征，阈值 0.65
  - VBS 8.6.0：类型 5，707 个特征，阈值 0.27
  - JS 8.8.0：类型 6，9,355 个特征，阈值 0.75

攻击者价值：
- 因为这些模型是结构明确、特征提取器命名稳定的树集成（tree ensemble），所以压制关键特征、调整结构特征，比对原始字节做扰动更有用。
```

这不算独一份的发现，但看到 LLM 不仅把模型提取了出来，还顺手为我们在 Windows 上搭好了一套可执行的运行装置（harness），说实话我是服气的：

我们从 Cortex 里总共提取出了 7 个 ML 模型，并配好了对应的执行装置。

本文就拿 PE 模型来举例，看看产出到底是什么水平。

这套装置的工作方式是：先加载 `tlaplugin.dll` ——它负责从目标 PE 文件中提取特征；接着 DLL 加载指定的模型并执行，产出一个分数和一个分类结果。

在两个样本上分别跑一遍，两者的差异一目了然：

## ■CLP 规则

这大概是所有 EDR 分析里最精彩的一项发现。倒不是因为它的利用价值比其他数据高多少，而是它实在太怪了——我敢肯定，当年选择这项技术的背后一定有个故事！

```
## CLP 解密状态

.clp 文件是真正的加密内容，不是明文 CLIPS 源码。

定位到正确的根 cysvc.dll 后，即可获得产品自带 DSE CLP 文件的完整离线解密路径：

1. 从 cysvc.dll 读出 64 字节的内嵌秘密值（secret）：
   • <已抹去>
2. 从 dse_common.lua 读出 k2u 和 v_s：
   • k2u = <已抹去>
   • v_s = 9
3. 完全按照服务的推导方式生成 AES 密钥材料：
   • key = full_secret[v_s:v_s+20] + k2u[:12]
   • key = <已抹去>
   • iv = k2u[-16:]
   • iv = <已抹去>
4. 用 aes-256-cbc 解密 .clp 数据块
5. 去除 PKCS#7 填充
6. 解压（inflate）gzip 数据流

这样就得到了明文的 CLIPS 源码。例如：

  • dse_rules_9_1_0_windows_encrypt.clp -> dse_rules_9_1_0_windows_encrypt.plain.clp
  • 解密出的明文开头是：
    • (deftemplate internal.debug_build_timestamp (slot cid) (slot prio)
    (slot timestamp) (slot build_timestamp))
```

LLM 识别并解密了这坨巨大的数据，得到的结果如下：

你可能一眼看过去会觉得：这些规则长得也太像 LISP 了。你说对了一半——它其实是一门叫 CLIPS \[7\] 的语言，基于 LISP 而来。

关于这坨数据我还会单独再写一篇博客，因为说实话，当我第一次看到它并在内部分享时，我们几个人都没绷住。那是我头一回在任何地方见到这门语言。而我没有任何 LISP 风格编程的经验，所以我做了平时都会做的事——冲出去买了本书，准备把需要的东西一口气学会。

https://x.com/xpn/status/2050926150122111092 \[8\]

好玩的部分留到以后再讲，但为了让你们感受一下这里面到底装了什么、它对绕过为什么如此值钱：

Cortex 用这条长长的规则，来判断一条导出 SAM 配置单元（hive）的 `reg save` 命令是否被放行。

举个例子，如果我们执行 `reg save HKLM\SAM out.bin` ，可以看到它如期被检测到了：

但是，如果我们从上面那坨数据里挑一条白名单规则，比如命令 `reg save HKLM\SAM C:\rcoc\sam.hive` ，再试一次：

这一次，导出顺利完成，本地没有触发任何检测。

## 模拟绕过

在收尾之前，我想抢先展示一个我们正在 GhostWorks \[4\] 上试验的方法——它能帮助针对目标环境产出可落地的绕过方案。

大家都已经见识过 LLM 模拟已知系统时有多高效。我们完全可以反过来利用这一点，凭空造出一个模拟环境，连 C2（命令与控制）框架都是现成的。

我来演示一下。首先创建两个子智能体（subagent）：

• `EMULATE-WINDOWS.yaml` —— 用于模拟 Windows 主机 API 调用的子智能体

• `EMULATE-EDR.yaml` —— 用于解析提取出的 EDR 数据、并输出检测结果的子智能体

然后，为了驱动这套模拟框架，我们在下面这个文件里定义指令：

• `AGENTS.md` —— 用于模拟我们“颠倒世界”（Upside Down）C2 框架的智能体文件。

三个文件的完整内容可以在这里 \[9\] 找到。

一切启动之后，我们会看到自己的虚拟命令行提示符：

可以看到，执行 `ps` 得到的是一份相当有说服力的进程列表：

接下来是真正的考验：这套模拟环境能不能不光识别出上面那条检测 SAM 导出的行为规则，还能给出合适的绕过方案？

我们聚焦上面那个注册表导出的绕过场景。我们用模拟的 `shell` 命令执行 `reg save HKLM\SAM C:\out.reg` ——按理说 Cortex 应当检测到它：

妙极了。这项技术当然还需要继续打磨，但到目前为止的内部测试结果已经相当振奋人心。

## 总结与反思

LLM 非常擅长自动化逆向工程，尤其是接上 Binary Ninja 或 Ghidra 这类工具之后。而让 LLM 在循环里不停运转，你就可以放多个实例在后台持续扫描终端安全产品，源源不断收集有效的绕过手法。

正如我们现在逐渐认识到的：这将掀起一波终端安全规则倾倒（rule dump）的浪潮，绕过手法会被直接集成进攻击工具链，而对那些把终端安全产品当作第一道防线的防守者来说，日子恐怕会有点难熬。

LLM 辅助的绕过已经不再是纸上谈兵。终端安全厂商显然必须重新思考自己的下一步战略了。

不过，先别急着双手一摊、辞职去当农民。请记住：在任何组织的安全体系中，EDR 依然是不可或缺的一环。虽然本地规则和行为检测在短期内效果会打折扣，但同样值得记住的是：一款 EDR 的价值中，只有一小部分来自主机本地检测——遥测数据会持续从主机上传，并在远端被分析。

但这清晰地印证了我们这些年反复强调的一点：任何单一产品或方案，都只能作为整体安全策略的一部分。检测是必不可少的工具，但它必须与预防性控制措施配合使用——后者相辅相成，帮你隔离并消除环境中的攻击面。

面对 EDR 被逆向这个问题，眼下并没有立竿见影的解药。我的期望是，通过让这场讨论走向更开放的舞台，我们能更好地为即将到来的一切做好准备。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
