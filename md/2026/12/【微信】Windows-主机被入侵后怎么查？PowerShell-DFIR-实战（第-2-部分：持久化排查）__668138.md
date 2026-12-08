---
title: 【微信】Windows 主机被入侵后怎么查？PowerShell DFIR 实战（第 2 部分：持久化排查）
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485865&idx=1&sn=6c6d34d53a07b2755f58fe854e41523e&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:29:53+08:00
trace_id: 65273e83-3c1f-4408-953d-2be15240275b
content_hash: 53f608b7820a5db4b0b31920980cd9e7be896a9e3c67f7b42984d720168aa9ea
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
notion_page_id: 43075244-d011-8151-b483-e42cbe5884e2
ioc: null
---

> 原文标题： PowerShell for DFIR, Part 2: Finding Persistence

清理掉计划任务和服务，Windows 主机就一定干净了吗？

不一定。

攻击者可能还留下其他启动项、WMI 持久订阅、注册表启动项，甚至通过辅助进程在载荷被删除后重新启动程序。

更麻烦的是，即使已经清理了主机上的恶意文件，遗留凭据和远程管理工具仍可能成为攻击者再次进入的入口。

因此，Windows 主机入侵后的排查不能只停留在删除恶意文件和服务，还需要系统性地检查持久化机制。

本篇介绍三款 PowerShell 工具：

• PersistenceSniper：枚举 Windows 中的持久化位置，提供带上下文的检测结果。

• Trawler：通过检测规则和白名单机制，帮助分析人员发现可疑持久化痕迹。

• Kansa：通过 WinRM 从多台 Windows 主机采集取证数据。

我们从单机排查开始，再看如何把调查范围扩展到整个网络环境。

为了让演示更具体，我们使用了一个简单的 BootExecute 持久化条目。BootExecute 是 Windows 的一项遗留机制，会在启动过程中很早就运行指定的命令，早于大多数服务和用户会话。攻击者只要替换或扩展这个值，就能让可执行文件在系统完全初始化之前运行。我们测试了自己的 BootExecute 示例，确认该可执行文件确实在启动时运行了。有了这个基础，接下来我们看三款 PowerShell 工具，它们能帮你在整个资产环境中发现类似的持久化。

## ■Persistence Sniper

**代码仓库：** https://github.com/last-byte/PersistenceSniper

PersistenceSniper 是一个较新的 PowerShell 模块，用来枚举已知的持久化位置，并以分析人员友好的形式呈现。它会遍历服务、计划任务、Run 注册表键、Winlogon、启动文件夹、WMI 持久订阅（WMI persistent subscription）、AppInit DLL、服务映像路径等常规位置。它返回带上下文的结构化结果，在条目看起来可疑时给出提示，并在合适的情况下把发现映射到 ATT&CK 技术编号。

2026 年的安装方式可能与旧文档略有不同。下面是一种可靠的安装方法：

```
PS > powershell -ep bypass
PS > Install-Module -Name PersistenceSniper -Scope CurrentUser -Force -SkipPublisherCheck
PS > Import-Module PersistenceSniper
```

导入之后，一条命令即可扫描主机：

`PS > Find-AllPersistence -Verbose`

输出信息相当多，而且刻意写得很具描述性。你会看到位于合法位置的原生系统二进制文件条目，但并非所有东西都是敌意的。

你还会看到那条新增的 BootExecute 条目。PersistenceSniper 会对发现进行分类，并把 BootExecute 的改动映射到 ATT&CK 技术 T1547.001，这在给事件打标签和生成报告时很有帮助。

在活动端点上做初步排查（triage）时，可以把 PersistenceSniper 当作第一遍扫描。它速度快，输出的说明文字便于人阅读，适合需要快速判断主机在初步清理之后是否还残留持久化的分析人员。

## ■Trawler

**代码仓库：** https://github.com/joeavanzato/Trawler

Trawler 面对同一个问题，但侧重点不同。PersistenceSniper 追求全面且带解释，Trawler 则试图降低噪音，只呈现看起来像攻击者持久化的条目。当你在大规模范围内进行狩猎（hunting），不希望几十个良性服务干扰排查时，这种做法很有用。代价是：如果攻击者刻意伪装成白名单中的条目，Trawler 可能会漏报（false negative）。任何发现都需要人工验证，所以永远不要把"无发现"当作系统干净的绝对证明。Trawler 还支持扫描离线镜像和已挂载的驱动器，这在取证采集阶段很重要——你只要把 Trawler 指向那个驱动器，它就会扫描。

要在机器上运行基本的交互式扫描：

`PS > .\trawler.ps1`

完整检查需要几分钟才能跑完。如果你测试了同一种持久化手法，它预计会出现在运行接近尾声、分析注册表持久化条目的阶段。

当你想要一小批高置信度的线索、以便在大规模环境中快速验证时，就用 Trawler。

## ■Kansa

**代码仓库：** https://github.com/davehull/Kansa

Kansa 在用途和范围上与前面两者不同。它是一个用 PowerShell 实现的模块化应急响应框架，擅长通过 WinRM 从多台主机上采集取证痕迹（artifact）。PersistenceSniper 和 Trawler 专注于本地主机的持久化枚举，而当你需要从成百上千台计算机上提取同样的痕迹并汇总分析时，Kansa 就是你要用的工具。

Kansa 使用简单的模块配置。如果 **.\\Modules** 目录中存在 **modules.conf** 文件，它就由该文件决定运行哪些模块以及运行顺序；否则 Kansa 会执行全部模块。它的模块包括 **Get-PrefetchListing**、 **Get-WinRMRecentApps**、 **Get-Netstat**、 **Get-DNSCache** 以及一些专门针对持久化的模块。Kansa 在设计上就是安全的，因为它只发出只读查询，并把输出收集起来供你汇总到中央存储。

运行 Kansa 之前，请确保 WinRM 已配置且可访问，主机防火墙也允许相应流量：

`PS > winrm quickconfig -q`

然后针对一组目标执行 Kansa：

`PS > .\kansa.ps1 -Target DELIVERY -ModulePath .\Modules -Authentication Negotiate -Verbose`

你会看到各模块一个接一个地执行，每个模块都会生成 CSV 或结构化的 JSON 文件。在大规模环境中，通常会把 Kansa 的结果推送到分析人员的工作站或 Elastic 技术栈中以便查询。Kansa 非常适合狩猎，因为你可以随时改写一份新的 **modules.conf**，专门聚焦你需要的内容。

## ■实际验证与排查

当上述某款工具返回一个候选的持久化痕迹时，你可以采用下面这套简短的工作流程。

第一步，记录证据：文件路径、服务名或注册表键，以及时间戳。

第二步，获取文件哈希，并与已知良好的基线值或厂商签名比对。

第三步，判断该二进制文件是否已签名、由谁签名。未签名或签名不匹配都很可疑。

第四步，检查进程父子关系（process ancestry）和网络连接：它是被什么启动的，第一次出现是在什么时候。

第五步，在 SIEM 和 EDR 遥测中检索相关事件，例如创建服务、注册计划任务、创建 WMI 筛选器，或 BootExecute 值被修改。如果确认该条目为恶意，就隔离主机、保存易失性证据，并在适用的情况下进行凭据轮换和全域缓解措施。

## ■加固与修复

能够长期驻留的攻击者，往往倚仗的是薄弱的安全运维习惯。你需要通过组策略限制谁可以创建服务和计划任务，为本地管理员凭据启用 LAPS 并在任何疑似入侵之后轮换这些凭据，同时针对 BootExecute、Winlogon 这类关键系统注册表键的改动进行监控和告警。此外，在条件允许时用 AppLocker 或 Windows Defender 应用程序控制（WDAC）阻止从临时目录执行程序，并移除组织并未使用的多余远程管理工具。

要把应急响应当作一个长期过程。删除一个服务并不是终点。你必须轮换凭据、检查横向扩散、搜寻二次再入机制（Windows 和 Linux 两方面都要找），并审视日志与检测上的盲区，以便下次入侵能被更早发现。

## ■总结

持久化是攻击者韧性的根基。本文讨论的三款工具各司其职、互为补充。用它们来扫描和排查，验证输出结果，然后在整个环境中横扫一遍，找出同一植入物的其他实例。请记住持久化是跨平台的：Linux 的看门狗和 systemd 单元同样能把已删除的二进制文件重新拉起，所以要把你的处置手册（playbook）扩展到 Windows 之外。最后，把发现整合进你的检测工程中。发现和清除持久化是极为费力的工作，但有条不紊的方法会让你的环境成为难以下手得多的目标。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
