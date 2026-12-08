---
title: 【微信】伪装成合法的安全软件来关闭Windows Defender
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485744&idx=1&sn=e5c86d6ae91f0848abeafc6d9b633942&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:28:01+08:00
trace_id: bc57f1bc-bf14-49c5-a047-80816f1300c0
content_hash: 52454512a31de9a985a92addeadd2fdc92cb94f2d1c1b55b9af15d4257088643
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
notion_page_id: 43075244-d011-819e-8c6f-d1d2575f2263
ioc: null
---

原文标题： Windows Security Center

Windows 安全中心（Windows Security Center，WSC）负责收集并展示设备的防病毒保护状态，包括 Windows Defender 和第三方杀毒软件的运行情况。通常，安装第三方杀毒软件后，Windows Defender 会切换到 **被动模式（Passive Mode）**，避免两套实时扫描引擎相互冲突。攻击者却可能利用这一正常机制：滥用 Windows 安全中心的应用程序编程接口（API），伪造一款已经注册的杀毒软件，让 Windows Defender 失去原有的主动防护能力。这样一来，攻击者无须引入驱动程序，也不必触发常见的防篡改迹象，就可能削弱终端安全防护。需要强调的是，原文讨论的技术针对 **Windows 终端设备**，不适用于 Windows Server。

## 技术演示（Playbook）

Windows 安全中心服务（ `wscsvc` ）本质上是一项系统健康监控服务。它会持续收集设备的安全状态，比如杀毒软件、反间谍软件、防火墙，以及其他安全功能是否已经启用、是否保持更新、是否存在异常，然后将结果呈现在 Windows 安全界面中。但别误会： **Windows 安全中心本身不扫描文件，也不拦截威胁，更不直接承担杀毒任务。**

第三方安全软件通过 Windows 安全中心 API（ `wscapi.dll` ）向系统登记自己的身份。一旦系统确认安装了第三方杀毒软件，Windows Defender 通常就会进入被动模式，以免两个实时防护引擎同时工作造成冲突。

研究者 \[es3n1n\] https://x.com/es3n1n \[1\] 公开了一款概念验证工具（Proof of Concept，PoC），名叫 \[defendnot\] https://github.com/es3n1n/defendnot。它的思路很直接：\*\*向 \[2\] Windows 安全中心注册一款实际上并不存在的杀毒软件，借此让 Windows Defender 停止主动防护。\*\* 为了做到这一点，工具使用了微软没有公开文档的 Windows 安全中心 API，尤其是 `IWscAVStatus` 组件对象模型（Component Object Model，COM）接口。借助这个接口，它可以登记任意名称的防病毒产品，并向安全中心报告该产品的运行状态。

这套工具最核心的两个函数是 `Register` 和 `UpdateStatus` 。其中， `Register()` 负责向安全中心提交经过数字签名的产品可执行文件路径及显示名称，让系统识别这款“杀毒软件”； `UpdateStatus()` 则负责更新状态报告，告诉安全中心该产品当前是已启用、已关闭、已过期，还是处于其他不健康状态。

不过，微软并没有让任何进程都能随意调用 `Register()` 。调用进程必须以 **反恶意软件签名者级别的受保护进程轻量模式** （Protected Process Light，PPL）运行，对应标识为 `PsProtectedSignerAntimalware` 。此外，WSC 还会检查 `path_to_signed_product_exe` 指向的文件是否具有有效的数字签名，只有通过检查才接受注册。还有一个适用范围上的限制：Windows Server 不支持这里使用的 WSC 机制，因此这一方法仅影响 Windows 终端系统。

为了绕过注册前的验证限制， `defendnot` 选择 `Taskmgr.exe` （Windows 任务管理器）作为目标进程，并借助它完成后续的杀毒软件注册操作。

*Taskmgr.exe 进程*

理解这一过程的关键，是弄清 Windows 安全中心到底扮演什么角色。设备上的 Windows Defender 或第三方杀毒软件负责提供安全信息，而 Windows 安全中心则像一座桥梁，把这些信息传递给显示设备保护状态的系统组件。具体来说， `wscsvc` 会接收实时防护状态、安全情报更新状态，以及扫描健康情况等信息。Windows 安全健康服务（Windows Security Health Service）随后向 `wscsvc` 查询当前各安全产品的健康状态，再将结果展示在 Windows 安全中心的仪表盘上。下面这张图展示了杀毒软件与 Windows 安全中心服务之间的信息流转过程。

运行这份 PoC 后，工具会模拟注册一款名为 `ipurple.team` 的杀毒软件，进而让 Windows Defender 进入被动模式。

`defendnot-loader.exe -n ipurple.team   `

*defendnot 加载器*

\[视频（VideoPress）：Windows 安全中心演示\] https://video.wordpress.com/embed/PtqroTFJ \[3\]

*Windows 安全中心演示视频*

值得一提的是， `defendnot` 不只可以伪造杀毒软件。使用 `--firewall` 参数时，它还能够注册一个自定义的虚假防火墙产品。

下图进一步展示了攻击者如何通过滥用 Windows 安全中心，让 Windows Defender 退出主动防护。

*通过 Windows 安全中心影响 Defender 的流程图*

把上述过程进一步归纳，就得到下面这张技术概要图。

## 检测方法（Detection）

在操作系统中注册一款虚假杀毒软件，借此削弱 Windows Defender，显然不是常见的攻击手法。它之所以容易被安全运营中心（Security Operations Center，SOC）忽略， **并非因为完全没有痕迹，而是因为关键证据往往藏在平时较少关注的数据源中**。因此，防守团队应重点监控与该行为有关的注册表项，以及 Windows Defender 和应用程序日志。企业还应收集这些日志，将其转发到安全信息和事件管理平台（Security Information and Event Management，SIEM），建立相应检测规则，以发现这类行为并降低风险。

Windows 安全中心会在注册表中保存已登记的防病毒产品信息。每当一款杀毒软件通过 WSC 完成注册，系统就会在 *`Av`* 键下创建相应的注册表项。Windows Defender 默认就已经登记在这里，其注册表结构与下图类似。

`HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Security Center\Provider\Av\{D68DDC3A-831F-4fae-9E44-DA132C1ACF46}   `

*Windows Defender 默认注册表项*

如果注册的是一款虚假杀毒软件，系统也会创建对应的注册表项，如下图所示。

*伪造杀毒软件对应的注册表项*

为了捕获这些注册表变更，组织应该针对 `Av` 注册表键，为所有用户启用相应的审核策略。

`HKLM\SOFTWARE\Microsoft\Security Center\Provider\Av   `

在伪造杀毒软件的注册过程中，目标注册表键会被访问，相关注册表项则由 `svchost.exe` 进程创建。防守人员应将这类与异常杀毒软件注册有关的记录作为恶意行为线索。原文实验显示，注册期间会产生 **4657** 和 **4663** 两类 Windows 安全事件。

*访问注册表对象：事件 ID 4663*

*注册表值修改：事件 ID 4657*

*自定义杀毒软件注册表值发生修改*

除此之外， `defendnot` 还通过\*\*计划任务（Scheduled Task）\*\*实现持久化。因此， `TaskCache\Tree` 和 `TaskCache\Tasks` 中的注册表项也会随之新增或修改。

*TaskCache — Tree 注册表项*

*TaskCache — Tasks 注册表项*

可以使用下面这条 PowerShell 命令，查询当前设备中已经向 Windows 安全中心注册的杀毒软件。

`    Get-WmiObject -Namespace root\SecurityCenter2 -Class AntiVirusProduct    `

*通过 PowerShell 和 WMI 查询已注册的杀毒软件*

前面提到，登记另一款杀毒软件后，Windows Defender 会进入被动模式。在原文实验中，这一变化表现为 `PassiveMode` 注册表值从 `0x00000000` 变成 `0x00000001` 。

*Windows Defender 的 PassiveMode 注册表值*

微软提供了一个用于记录 Windows Defender 相关事件的 Windows 事件跟踪（Event Tracing for Windows，ETW）提供程序，其日志通道如下。

`Microsoft-Windows-Windows Defender/Operational   `

其中， **事件 ID 5007** 用于记录 Microsoft Defender 配置发生变化的情况。因此，在虚假杀毒软件成功注册、Windows Defender 切换到被动模式并修改 `PassiveMode` 值时，就可以从该事件中寻找对应线索。

*Windows Defender 运行日志：事件 ID 5007*

## ■安全中心日志（SecurityCenter）

除了 Defender 本身的日志， `SecurityCenter` 也是一项重要的数据来源，它记录设备上杀毒软件的状态变化。原文实验显示，执行该技术时会出现两条相关的 **事件 ID 15** 记录：一条反映 Windows Defender 的状态变成 *`SECURITY_PRODUCT_STATE_OFF`*，另一条反映伪造杀毒软件的状态为 `SECURITY_PRODUCT_STATE_ON` 。

*Windows Defender 状态变化：事件 ID 15*

*自定义杀毒软件状态变化：事件 ID 15*

`    let Lookback = 30d;   let WscAvProvider     = @"\registry\machine\software\microsoft\security center\provider\av\";   let WscAvProviderWow  = @"\registry\machine\software\wow6432node\microsoft\security center\provider\av\";   let DefenderPolicy    = @"\registry\machine\software\policies\microsoft\windows defender\";   let DefenderConfig    = @"\registry\machine\software\microsoft\windows defender\";      let RegistryActivity =       WindowsEvent       | where TimeGenerated >= ago(Lookback)       | where Channel =~ "Security" and EventID in (4657, 4663)       | extend RegistryPath = tostring(EventData.ObjectName)       | extend PathLower = tolower(RegistryPath),                RawLower = tolower(RawEventData)       | where PathLower startswith WscAvProvider           or PathLower startswith WscAvProviderWow           or PathLower startswith DefenderPolicy           or PathLower startswith DefenderConfig           // Fallback when WindowsEvent could not parse EventData           or (isempty(RegistryPath) and (               RawLower contains WscAvProvider               or RawLower contains WscAvProviderWow               or RawLower contains DefenderPolicy               or RawLower contains DefenderConfig           ))       | extend           RegistryValue     = tostring(EventData.ObjectValueName),           OldValue          = tostring(EventData.OldValue),           NewValue          = tostring(EventData.NewValue),           OperationType     = tostring(EventData.OperationType),           AccessMask        = tostring(EventData.AccessMask),           InitiatingProcess = tostring(EventData.ProcessName),           SubjectUser       = strcat_delim(@"\", tostring(EventData.SubjectDomainName),                                                  tostring(EventData.SubjectUserName)),           Signal            = iff(EventID == 4657, "Registry value modified",                                                    "Registry object accessed")       | project TimeGenerated, Computer, Signal, EventID, Channel, Provider,                 RegistryPath, RegistryValue, OldValue, NewValue, OperationType,                 AccessMask, InitiatingProcess, SubjectUser, EventData, RawEventData;      let StateChanges =       WindowsEvent       | where TimeGenerated >= ago(Lookback)       | where (Channel =~ "Microsoft-Windows-Windows Defender/Operational"                and EventID in (5001, 5004, 5007, 5010, 5012, 5013))           or (Channel =~ "Application"               and Provider in~ ("Security Center", "SecurityCenter")               and EventID == 15)       | extend           OldValueSpaced  = tostring(EventData["Old Value"]),           OldValueCompact = tostring(EventData["OldValue"]),           NewValueSpaced  = tostring(EventData["New Value"]),           NewValueCompact = tostring(EventData["NewValue"]),           ProductSpaced   = tostring(EventData["Product Name"]),           ProductCompact  = tostring(EventData["ProductName"])       | extend           OldValue    = iff(isnotempty(OldValueSpaced), OldValueSpaced, OldValueCompact),           NewValue    = iff(isnotempty(NewValueSpaced), NewValueSpaced, NewValueCompact),           ProductName = iff(isnotempty(ProductSpaced), ProductSpaced, ProductCompact),           Signal = case(               EventID == 5001, "Defender real-time protection disabled",               EventID == 5004, "Defender real-time protection configuration changed",               EventID == 5007, "Defender configuration changed",               EventID == 5010, "Defender malware and PUA scanning disabled",               EventID == 5012, "Defender virus scanning disabled",               EventID == 5013, "Tamper Protection blocked a Defender change",               EventID == 15,   "Security Center product state updated",               "State change")       | project TimeGenerated, Computer, Signal, EventID, Channel, Provider,                 ProductName, OldValue, NewValue, EventData, RawEventData;      union kind=outer RegistryActivity, StateChanges   | sort by Computer asc, TimeGenerated desc    `

除了 Windows 自带日志，Sysmon（System Monitor，系统监视器）也能记录这份 PoC 的一些关键行为，效果与终端检测与响应（Endpoint Detection and Response，EDR）产品所能采集到的部分信息类似。不过，攻击者可以修改 PoC 的实现细节，避开那些容易被 EDR 识别的固定特征。就这份工具的默认运行方式而言，Sysmon 仍提供了多处值得关注的检测点。

### 进程创建（Process Creation）

EDR 可以观察终端上由未签名二进制文件触发的进程创建行为。对应地，Sysmon 使用 **事件 ID 1** 记录进程创建活动。

*Sysmon：进程创建事件*

### 注册表修改（Registry Modification）

`defendnot` 通过一项在系统启动时执行的计划任务保持持久化，任务以 *`SYSTEM`* 权限运行。由于这一过程会新增或修改 `TaskCache` 中的注册表键，因此也给防守人员留下了检测机会。

*TaskCache 注册表修改事件*

### 远程线程创建（CreateRemoteThread）

工具还会创建远程线程，用来在目标 `taskmgr.exe` 进程中启动相关操作。

*CreateRemoteThread 事件*

### 进程访问（Process Access）

### 文件创建（File Create）

加载器首次运行时还会在磁盘上写入一个名为 `ctx.bin` 的文件。但这个文件名可以任意修改，因此不应只根据 `ctx.bin` 这一固定名称编写检测规则。 *`ctx.bin`* 存放的是伪造杀毒软件的显示名称、启用或禁用状态，以及是否选择注册可选的虚假防火墙。

### 模块加载（Image Load）

另一个检测思路，是监控 `Taskmgr.exe` 进程是否加载了异常的 DLL 文件。

#### Sysmon 配置示例

下表汇总了检测这项技术所需关注的数据源、事件编号和对应行为。

总的来说，通过滥用 Windows 安全中心 API 注册虚假杀毒软件，迫使 Windows Defender 进入被动模式，是一种相对少见的防护规避技术。因为微软没有公开记录相关 API 的使用方法，这份 PoC 的大量实现细节都来自研究者持续进行的逆向工程（Reverse Engineering）。截至原文发布时，作者表示尚未发现有威胁行为者实际使用这一方法削弱 Windows Defender 防护的公开记录。

对于企业来说，防御重点不应只放在 `defendnot` 这个工具的名称或某几个固定特征上。更可靠的做法，是监控相关注册表键，并与 `SecurityCenter` 、 `Windows Defender` 等日志关联起来，识别终端上异常的杀毒软件注册活动。类似 *`CreateRemoteThread`* 这样的行为，或基于 PoC 当前特征的签名，不能直接等同于这项技术本身，因为攻击者完全可能换用其他 API 或修改工具特征。只有真正采集相关日志、将数据发送到 SIEM，并据此编写威胁狩猎查询（Threat Hunting Queries），这些检测机会才能转化为实际的安全防护能力。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
