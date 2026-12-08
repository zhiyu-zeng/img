---
title: 【微信】Windows 主机被入侵后怎么查？PowerShell DFIR 实战（第 1 部分：日志分析与系统加固）
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485846&idx=1&sn=edb898283be8202d086c6ab10f3138cf&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:29:41+08:00
trace_id: b38eb846-ad58-46c3-b50d-22edfbe1cd91
content_hash: 9bfb47d1a1a5462e7c6202d0e96b498797fc5411ca4cfd5882514a3f498ece9b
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
notion_page_id: 43075244-d011-8157-aa79-ea3da0cd8265
ioc: null
---

> 原文标题： PowerShell for DFIR, Part 1: Log Analysis and System Hardening

防御人员可以借助 DeepBlueCLI 和 WELA 用 PowerShell 分析 Windows 日志并加固系统。

假设你负责一台 Windows 主机的安全排查。

最近系统出现了多次登录失败、异常的 WMI 进程调用，以及经过混淆的 PowerShell 命令。

你拿到了这台机器导出的 EVTX 日志，接下来该怎么查？

逐条翻阅事件 ID 显然不是最高效的方式。

这篇文章介绍两个可以帮上忙的 PowerShell 工具：

• DeepBlueCLI：快速分析 Windows 事件日志，寻找可疑账户行为、命令行和攻击痕迹。

• WELA：检查系统是否开启了必要的日志审计策略，以及日志容量是否满足取证需求。

一个负责分析已经记录下来的事件，另一个帮助确认系统有没有记录下关键证据。

我们从实际操作开始。

## ■DeepBlueCLI

\[DeepBlueCLI\] https://github.com/sans-blue-team/DeepBlueCLI 是一个基于 PowerShell 的工具，用来帮助防御者快速识别 Windows 事件日志中的可疑行为。它的强项在于简单：不需要复杂配置，不需要冗长的规则文件，也不需要深入了解 Windows 内部机制就能上手。DeepBlueCLI 把常见的攻击模式直接映射到事件日志指标上，并以易于阅读、易于采取行动的方式呈现结果。

使用 DeepBlueCLI 主要有两种方式。第一种是分析导出的日志，这在事件响应或事后取证分析中非常常见。第二种是实时分析，工具直接从它运行的系统上查询日志。两种方式各有适用场景：在事件进行中，快速得到答案更重要；在取证工作中，准确性和上下文更重要。

DeepBlueCLI 一个非常有用的特点是自带开发者提供的示例事件日志。这些是刻意构造的日志，模拟真实的攻击场景，非常适合学习和练习。你可以动手实验，观察攻击者的活动在日志里是什么样子。语法也很直接。

### 示例事件日志

在下面的例子里，我们使用开发者提供的一个示例事件日志来运行 DeepBlueCLI：

`PS > .\DeepBlue.ps1 -file .\evtx\sliver-security.evtx`

Sliver 是一个现代的命令与控制（C2）框架，红队人员经常使用，真正的攻击者也会用。在这条命令的输出里，我们能看到几个有意思的指标。有 **cmd.exe** 在访问 **ADMIN$** 共享，这是横向移动或管理员访问尝试的典型迹象。我们还看到 **cmd.exe** 通过 WMI 经 `C:\Windows\System32\wbem\WmiPrvSE.exe` 启动。这一点尤其重要，因为 WMI 执行常被用来远程执行命令，同时避开传统的进程创建模式。再往上，我们还注意到 **cmd.exe /Q /c JOINT_BALL.exe**。这个可执行文件是一个 Sliver 载荷（payload）。Sliver 经常生成名字看起来随机的载荷。

另一个例子聚焦于 PowerShell 混淆（obfuscation），这是一种非常常见的规避检测手法：

`PS > .\DeepBlue.ps1 -file .\evtx\Powershell-Invoke-Obfuscation-many.evtx`

在结果中，我们看到非常长的命令行，命令名称被大量改写。它们往往看起来像是 iNVOke 的各种变体，或者是些奇怪但依然能正确执行的字符组合。这类命令通常经过混淆框架或参数混淆器处理，让人更难读懂，也让简单检测更难拦住。有时 DeepBlueCLI 无法完全还原这些命令，尤其是在混淆分层或刻意做得很复杂的时候。这不是工具的缺陷，而是混淆本身逻辑的体现——混淆的目的就是拖慢防御者，而即便只能看到部分内容，对调查来说也已经是一种胜利。

还值得提一句：在真实的取证或事件响应工作中，你可以从任何一台 Windows 机器导出日志，然后用完全相同的方式分析。你不需要在被入侵的系统本身上运行这个工具。

### 实时分析

在某些情况下，速度比完整性更重要。DeepBlueCLI 允许我们以管理员身份运行 PowerShell 并直接查询日志，从而快速做一次实时分析：

`PS > .\DeepBlue.ps1 -log security`

在这个场景里，工具会立刻标出可疑行为。比如我们能清楚看到好几个用户账户遭到暴力破解尝试。这里有个非常实用的功能：DeepBlueCLI 会替我们统计登录失败的总次数。我们不必再手动过滤事件 ID、比对时间戳，而是直接得到一个整体概况，帮助我们判断是否需要进一步行动。

## ■WELA

\[WELA\] https://github.com/Yamato-Security/WELA/blob/main/WELA.ps1 是由 Yamato Security 开发的 PowerShell 脚本，侧重于审计和加固 Windows 系统。与主要回顾“过去发生了什么”的 DeepBlueCLI 不同，WELA 帮你了解系统当前的安全态势，并引导你去改进它。它会依据预定义基线审计系统设置，并标出配置未达到预期安全标准的地方。由于 WELA 使用了高级 PowerShell 技巧和底层系统查询，它经常被杀毒软件标记为潜在恶意。这并不意味着脚本有害——它是合法脚本，专门用于防御目的。

一开始，我们可以查看帮助菜单，看看开发者提供了哪些功能：

`PS > .\WELA.ps1 help`

从可用选项中可以看到，WELA 支持使用 Yamato Security 提供的基线审计系统设置。审计在终端中运行，并把结果保存为 CSV 文件——这通常是文档记录和进一步分析偏好的格式。对于更喜欢图形界面的人，它也提供 GUI 版本。还有一个选项可以分析日志文件的大小，无论是在配置更改之前还是之后，这在调整日志记录策略时很有用。

### 更新规则

在做任何审计之前，最好先更新规则。为了让它顺利运行，你需要先在脚本所在目录创建一个名为 **config** 的目录：

`PS > mkdir config`

`PS > .\WELA.ps1 update-rules`

这能确保脚本有一个合适的位置来存放更新后的配置数据，避免不必要的报错。

### 审计

规则更新完毕后，我们就可以审计系统，看看哪些地方符合基线、哪些地方还有欠缺。很多防御者喜欢先从终端输出开始，因为浏览起来更快：

`PS > .\WELA.ps1 audit-settings -Baseline YamatoSecurity`

在这个阶段，脚本会检查当前的系统设置，并与选定的基线进行比对。结果会清楚显示哪些设置符合预期，哪些需要处理。

审计也可以通过图形界面进行：

`PS > .\WELA.ps1 audit-settings -Baseline ASD -OutType gui`

这个选项在做演示和报告时特别有用。

## ■检查

审计之后，我们可以针对日志文件大小做一次专项检查：

`PS > .\WELA.ps1 audit-filesize -Baseline YamatoSecurity`

输出显示系统加固得还不够。这种情况并不少见，应当把它看作机会而非失败。这一步的全部意义，就是在黑客之前发现弱点。

### 加固

最后，我们来进行系统加固：

`PS > .\WELA.ps1 configure -Baseline YamatoSecurity`

这个过程会逐项带你走过每一个设置，让你对要应用什么做出知情决定。此外还有一个选项，可以在批量模式下无提示地应用全部设置，这在大规模部署时很有用。

## ■总结

PowerShell 仍然是现代 Windows 系统上最具决定性的工具之一，这一现实对防御者和攻击者同样成立。在本文中，你看到了两个基于 PowerShell 的工具，它们服务于防御工作的不同阶段，但最终都指向同一个目标：在事件中减少不确定性，并在攻击者利用之前改善安全基线。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
