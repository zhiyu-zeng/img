---
title: 【微信】深入解析 Windows UAC 绕过：技术手法与检测策略
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486093&idx=1&sn=cdb52452fd3e5b863e15742b178e1ab3&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:33:27+08:00
trace_id: 59d6e7b8-413e-4343-9bc3-64a6f6eab3b6
content_hash: eba777be95f1e995a05347430f145e79a4e678362919315aef4886b405f9f951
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
notion_page_id: 43075244-d011-81d3-b64d-c89389e7c821
ioc: null
---

> 原文标题： Exploring Windows UAC Bypasses: Techniques and Detection Strategies

在这篇研究文章中，我们将审视一系列 UAC 绕过手法，剖析它们所依赖的一些关键原语，并探讨相应的检测机会。

恶意软件往往需要在一台机器上获得完整的管理员权限，才能执行影响更大的操作，比如添加杀毒软件排除项、加密受保护的文件，或者向有价值的目标系统进程注入代码。即便目标用户拥有管理员权限，\[用户账户控制\] https://docs.microsoft.com/en-us/windows/security/identity-protection/user-account-control/how-user-account-control-works（UAC）的普遍存在，也意味着恶意程序通常默认运行在中完整性级别（Medium Integrity），无法写入\[完整性级别更高\] https://docs.microsoft.com/en-us/windows/win32/secauthz/mandatory-integrity-control的资源。要突破这一限制，攻击者就需要一种能够静默、无需用户交互（不弹出 \[UAC 提示\] https://docs.microsoft.com/en-us/windows/security/identity-protection/user-account-control/images/uacconsentprompt.gif）地提升完整性级别的方法。这种手法被称为用户账户控制\[绕过\] https://attack.mitre.org/techniques/T1548/002/，它依赖各种原语和条件，其中大部分都是“搭便车”利用 Windows 自带的提权特性。

示例：以中完整性级别运行的 cscript.exe，通过 UAC 绕过启动了一个高完整性级别的 cmd.exe 实例：

UAC 的大部分校验逻辑都实现在应用程序信息服务（Application Information，简称 AppInfo）中。关于提权条件和各项检查的一篇很好的入门材料可见\[此处\] https://medium.com/tenable-techblog/uac-bypass-by-mocking-trusted-directories-24a96675f6e。

在这篇博文中，我们将审视一系列 UAC 绕过手法，剖析它们所依赖的一些关键原语，并探讨相应的检测机会。

UAC 绕过手法通常的做法是劫持某个提权应用程序的正常执行流程，让它启动一个恶意的子进程，或加载一个恶意模块，从而继承目标应用程序已提升的完整性级别。

此外还有一些边缘情况，但最常见的劫持方式如下图所示：

操纵注册表键值的目的，是把某个提权程序的执行流程重定向到攻击者控制的命令上。被滥用最多的键值，要么与特定扩展名的 shell 打开命令有关（具体取决于目标程序），要么与 windir/systemroot \[环境变量操纵\] https://www.tiraniddo.dev/2017/05/exploiting-environment-variables-in.html有关：

• HKCU\\Software\\Classes<targeted_extension>\\shell\\open\\command（Default 或 DelegateExecute 值）

• HKCU\\Environment\\windir

• HKCU\\Environment\\systemroot

举例来说，当恶意软件以中完整性进程的身份启动 fodhelper（一个无需 UAC 提示就能提权的 Windows 二进制程序）时，Windows 会自动把 fodhelper 从中完整性提升为高完整性进程。随后高完整性的 fodhelper 会尝试用默认处理程序打开一个 ms-settings 文件。由于中完整性的恶意软件已经劫持了这个处理程序，提权后的 fodhelper 就会以高完整性进程的身份执行攻击者指定的命令。

下面是 \[Glupteba\] https://malpedia.caad.fkie.fraunhofer.de/details/win.glupteba 恶意软件利用该方法的示例：先从中完整性提升到高完整性进程，再通过令牌操纵（Token Manipulation）从高完整性提升到 System 完整性：

一个操纵 Windows 环境变量注册表键值的 UAC 绕过示例是 \[byeintegrity5\] https://github.com/AzAgarampur/byeintegrity5-uac。为便于说明，该绕过利用这一原语重定向 CDSSync 计划任务（该任务被设置为 **以最高权限运行**）的正常执行流程，从而提升完整性级别，如下图所示。

当 CDSSync 计划任务运行时，taskhostw.exe 会尝试从 %windir%\\System32 文件夹加载 npmproxy.dll，但由于恶意软件控制了 %windir%，它可以诱使 taskhostw.exe 从自己控制的路径加载一个名为 npmproxy.dll 的 DLL，如下图所示。

基于环境变量操纵的 UAC 绕过，在 UAC 设置为 **始终通知** （即最高 UAC 级别）时往往依然有效，因为它们通常不涉及把文件写入受保护路径，也不涉及启动一个自动提权（autoElevated）的应用程序。若当前用户注册表中的 SystemRoot 或 Windir 被改成非预期值，这非常可疑，应作为高置信度的检测信号。

DLL 劫持手法通常包括：寻找一个缺失的 DLL（往往是缺失的依赖项），或在文件写入竞争中抢先一步，把恶意 DLL 加载进某个提权进程。如果 UAC 已启用但未设置为 **始终通知**，那么恶意软件就能执行一次提权后的 \[IFileOperation\] https://docs.microsoft.com/en-us/windows/win32/api/shobjidl_core/nn-shobjidl_core-ifileoperation（不弹 UAC 提示），将某个 DLL 文件创建、复制、重命名或移动到受信任路径（例如 System32），然后触发某个提权程序加载这个恶意 DLL，而不是原本预期的那个。

该 IFileOperation 由 dllhost.exe（COM 代理进程）执行，其 process.command_line 中包含类 ID {3AD05575-8857-4850-9277-11B85BDB8E09}。

我们可以使用下面这条 \[EQL 关联查询\] https://www.elastic.co/guide/en/elasticsearch/reference/current/eql-syntax.html，把 dllhost.exe 的任何文件操作，与随后将非微软签名的 DLL 加载进以 System 完整性运行的进程这两件事关联起来：

`EQL search - UAC bypass via IFileOperation (Medium to System Integrity)      sequence by host.id    [file where event.action in ("creation", "overwrite", "rename",    "modification") and        /* IFileOperation are performed by DllHost */     process.name : "dllhost.exe" and user.id : "S-1-5-21-*" and        /* executable file dropped via NewItem, Rename, Move or     Copy IFileOperation */  (file.extension : "dll" or     file.Ext.header_bytes : "4d5a*") and        /* protected system paths usually abused via DLL search order hijack */     file.path : ("?:\\Windows\\system32\\*",                  "?:\\Windows\\syswow64\\*",                  "?:\\Program Files (x86)\\Microsoft\\*",                  "?:\\Program Files\\Microsoft\\*"                  )] by file.path    [library where     /* non MS signed DLL loaded by a System Process */     user.id : "S-1-5-18" and     process.executable :                 ("?:\\Windows\\system32\\*",                  "?:\\Windows\\syswow64\\*",                  "?:\\Program Files (x86)\\Microsoft\\*",                  "?:\\Program Files\\Microsoft\\*") and    not (dll.code_signature.subject_name : "Microsoft *" and         dll.code_signature.trusted == true)] by dll.path   `

下面是一个检测示例，针对 \[UACME 30\] https://github.com/hfiref0x/UACME/tree/v3.2.x 将 \[wow64log.dll\] http://waleedassar.blogspot.com/2013/01/wow64logdll.html 侧加载进一个以 System 身份运行的 WerFault.exe 实例（这提供了一条从中完整性直接跳到 System 完整性的好路径），如下图所示。

如果 UAC 设置为 **始终通知**，那么寻找缺失的 DLL，或在“中完整性进程可写入的路径”的文件写入竞争中抢先一步，仍然是可行之选。这是一个\[示例\] https://enigma0x3.net/2016/07/22/bypassing-uac-on-windows-10-using-disk-cleanup/：通过文件写入竞争劫持 SilentCleanup 计划任务来实现 UAC 绕过，它会启动一个从 AppData 子文件夹（中完整性可写）执行的高完整性后代进程 DismHost.exe；而这是\[另一个变体\] https://github.com/EncodeGroup/UAC-SilentClean，滥用同一个任务，但针对的是缺失的依赖项 api-ms-win-core-kernel32-legacy-l1.dll。

另一种能达到同样目的的 DLL 劫持原语，是利用 \[DLL 加载重定向\] https://docs.microsoft.com/en-us/windows/win32/dlls/dynamic-link-library-redirection：在目标提权程序所在目录下创建一个文件夹（例如 target_program.exe.local），并在其中放入一个 DLL，它将被加载，而不是原本预期的那个。

在存在某种漏洞、允许在攻击者控制的位置创建一个文件夹（且访问控制列表 ACL 较为宽松）的情况下，这一手法同样可以作为本地权限提升（local privilege escalation）的原语，正如 \[Jonas Lykkegård\] https://twitter.com/jonasLyk 在这篇博文 \[从删除目录到 SYSTEM shell\] https://secret.club/2020/04/23/directory-deletion-shell.html 中所描述的那样。

`EQL search - Potential Privilege Escalation via DLL Redirection      library where user.id : "S-1-5-18" and     dll.path : ("?:\\Windows\\system32\\*.exe.local\\*",                 "?:\\Windows\\syswow64\\*.exe.local\\*",                 "?:\\Program Files (x86)\\Microsoft\\*.exe.local\\*",                 "?:\\Program Files\\Microsoft\\*.exe.local\\*") and    not (dll.code_signature.subject_name : "Microsoft *" and         dll.code_signature.trusted == true) and    process.executable :                 ("?:\\Windows\\system32\\*",                  "?:\\Windows\\syswow64\\*",                  "?:\\Program Files (x86)\\Microsoft\\*",                  "?:\\Program Files\\Microsoft\\*")   `

这条查询能够命中 \[UACME\] https://github.com/hfiref0x/UACME/tree/v3.2.x 的第 22 号方法，它针对的是 consent.exe（以 System 身份执行），诱使它从 SxS DotLocal 目录而非 System32 加载 comctl32.dll：

同样值得一提的是，通过 DLL 劫持实现的 UAC 绕过，大部分也可用于持久化，并可能绕过基于 \[autoruns\] https://docs.microsoft.com/en-us/sysinternals/downloads/autoruns（已知的文件和注册表持久化位置）的检测。

这一方法与前面几种略有不同，它不涉及直接的操作重定向。相反，它依赖于寻找一个暴露了某种执行能力（即 CreateProcess / \[ShellExec\] https://gist.github.com/api0cradle/d4aaef39db0d845627d819b2b6b30512#file-akagi_41-c-L130 包装）的提权 COM 接口，该接口可被中完整性进程调用，以启动一个通过参数传入的特权程序。

从行为上看，这类 COM 接口通常在 dllhost.exe（COM 代理进程）的上下文中执行，其 process.command_line 中包含目标 COM 对象的类 ID，这通常会导致创建一个高完整性的子进程。

下面是不同恶意软件家族采用该方法进行 UAC 绕过的示例（例如 \[DarkSide\] https://malpedia.caad.fkie.fraunhofer.de/details/win.darkside 和 \[LockBit\] https://malpedia.caad.fkie.fraunhofer.de/details/win.lockbit 勒索软件家族），它们在启动加密和规避能力之前先提升完整性级别，这是一个很好的预防切入点：

\[James Forshaw\] https://twitter.com/tiraniddo 曾做出一个富有洞见的\[观察\] https://twitter.com/tiraniddo/status/1192583900645732352?lang=fr：可以利用进程\[令牌安全属性\] https://github.com/processhacker/processhacker/blob/76d00575597c9c6baabcf2cbb81e7e099ac31f8f/phnt/include/ntseapi.h#L194-L204（token security attributes）来识别那些作为自动提权应用程序后代的进程。

\[ProcessHacker\] https://github.com/processhacker/processhacker/blob/ac8578d86bbca9924e9cec2c09ec495d44a6f3fd/ProcessHacker/tokprp.c#L3118-L3171 同样能捕获这类信息。下面是一个通过 fodhelper UAC 绕过启动的 notepad.exe 实例的令牌属性（Token Properties）示例。

LUA://HdAutoAp 属性表示它是一个自动提权应用程序（对于提权的 COM 对象以及 AppInfo 硬编码白名单进程也会填充该属性）。LUA://DecHdAutoAp 表示它是某个自动提权应用程序的后代，这在追踪由 UAC 绕过生成的进程树时非常有用。

\[Elastic Endpoint Security 7.16\] https://www.elastic.co/blog/whats-new-elastic-security-7-16-0 及以上版本会在进程执行事件（process.Ext.token.security_attributes）中捕获这一信息，这让我们得以在无需预先了解绕过具体细节（目标二进制、COM 接口、重定向手法及其他重要细节）的情况下，狩猎和检测这些劫持自动提权程序或 COM 接口执行流程的 UAC 绕过：

`EQL search - Detecting UAC bypass via Token Security Attributes      process where event.action == "start" and      process.Ext.token.integrity_level_name : ("high", "system") and      process.parent.command_line != null and      /* descendant of an auto-elevated application or COM object */      process.Ext.token.security_attributes : "LUA://DecHdAutoAp" and       (         /* common lolbins, evasion and proxy execution programs */         process.pe.original_file_name :                    ("rundll32.exe",                     "cmd.exe",                     "pwsh*",                     "powershell.exe",                     "mshta.exe",                     "msbuild.exe",                     "regsvr32.exe",                     "powershell.exe",                     "cscript.exe",                     "wscript.exe",                     "wmic.exe",                     "installutil.exe",                     "msxsl.exe",                     "Microsoft.Workflow.Compiler.exe",                     "ieexec.exe",                     "iexpress.exe",                     "RegAsm.exe",                     "installutil.exe",                     "RegSvcs.exe",                     "RegAsm.exe",                     "javaw.exe",                     "reg.exe",                     "schtasks.exe",                     "sc.exe",                     "net.exe",                     "net1.exe",                     "vssadmin.exe",                     "bcdedit.exe",                     "wbadmin.exe",                     "msiexec.exe") or             /* suspicious or unusual paths */          process.executable : ("?:\\Windows\\Microsoft.NET\\*",                                "?:\\Users\\Public\\*",                                "?:\\Programdata\\*",                                "?:\\Windows\\Temp\\*",                                "?:\\Windows\\Tasks\\*",                                "?:\\Windows\\System32\\Tasks\\*") or             /* MS signed but from unusual paths */          (process.code_signature.trusted == true and           process.code_signature.subject_name : "Microsoft *" and           not process.executable : ("?:\\Windows\\system32\\*.exe",                                     "?:\\Windows\\SysWOW64\\*.exe",                                     "?:\\Program Files\\*.exe",                                     "?:\\Program Files (x86)\\*",                                     "?:\\ProgramData\\Microsoft\\*",                         "\\Device\\HarddiskVolume*\\Windows\\System32\\*.exe",                         "\\Device\\HarddiskVolume*\\Windows\\SysWOW64\\*.exe") and              /* runs from temp folder and invoked by different elevated processes */           not process.pe.original_file_name == "DismHost.exe"          ) or          /* elevated and unsigned or untrusted programs excluding         third party uninstallers executed via appwiz.cpl */         ((process.code_signature.trusted == false or         process.code_signature.exists == false) and           not (process.parent.name : "dllhost.exe" and             process.parent.command_line :             "*FCC74B77-EC3E-4DD8-A80B-008A702075A9*"))) and        /* Rundll32 FPs */     not (process.name : "rundll32.exe" and          process.args :            ("devmgr.dll,DeviceProperties_RunDLL",            "?:\\Windows\\system32\\iesetup.dll,IEShowHardeningDialog") and          process.parent.name : ("dllhost.exe", "ServerManager.exe")) and        /* uninstallers executed via appwiz.cpl */     not (process.args : "/uninstall" and          process.parent.name : "dllhost.exe" and          process.parent.command_line : "*FCC74B77-EC3E-4DD8-A80B-008A702075A9*")          and        /* server manager may spawn interactive powershell commands */     not (process.name : "powershell.exe" and          process.parent.executable : "?:\\Windows\\System32\\ServerManager.exe")          and       /* Windows Installer service descendants */    not (process.parent.executable : "?:\\Windows\\System32\\msiexec.exe" and         process.parent.args : "/V")   `

上述查询还能命中一次 UAC 绕过的所有后代进程，而不仅仅是直接子进程。

可以看到，这种方法检测到了通过注册表键值操纵劫持 fodhelper 执行流程的行为：

下面是一个命中通过\[伪造受信任目录\] https://medium.com/tenable-techblog/uac-bypass-by-mocking-trusted-directories-24a96675f6e 实现的 UAC 绕过的示例。

下面是 3 种通过提权 COM 接口实现的 UAC 绕过的命中示例：

\[hFireF0X\] https://twitter.com/hFireF0X 在\[这篇\] https://swapcontext.blogspot.com/2020/10/uacme-35-wd-and-ways-of-mitigation.html 博文中讨论了相当多并不局限于 UAC 绕过的规避技术，例如重命名文件夹或注册表键、使用注册表符号链接来破坏基于特定文件路径/注册表键变化或同一进程不同事件关联的检测逻辑。尽管大多数恶意软件家族并不会费心修改和调优这些技术，但考虑到这些规避机会，对于提高检测韧性来说是必需的。

下面是一个通过目录重命名规避文件监控的示例（\[UACME 22\] https://github.com/hfiref0x/UACME/tree/v3.2.x）。

下面是一个通过键重命名规避注册表键路径监控的示例（\[byeintegrity8\] https://github.com/AzAgarampur/byeintegrity8-uac）。

最近加入 \[UACME v.3.5.7\] https://github.com/hfiref0x/UACME/commit/75b39e214ef6c2e37f04463f89aa0433afb2b08a#diff-b88fec8a22ebca61cc2ebfb4b0e1549b50fd179f262228e018ab2463cb4efc56R567 的另一个有趣的规避技巧是 \[CurVer\] https://docs.microsoft.com/en-us/windows/win32/shell/fa-progids 子键，它可以用来重定向 shell 的默认处理程序。这有效绕过了那些寻找硬编码可疑注册表路径/值的检测：

对于与 DLL 劫持相关的基于文件的检测，使用 DLL 加载事件会更好（\[Elastic Endpoint Security 7.16\] https://www.elastic.co/blog/whats-new-elastic-security-7-16-0 会记录非微软签名的 DLL）。对于注册表检测，把 registry.data.strings 与各值名（value names）结合使用，会比依赖完整键路径更有韧性。

下面这条 \[EQL 关联查询\] https://www.elastic.co/guide/en/elasticsearch/reference/current/eql-syntax.html 示例展示了如何检测从伪装成 System32 的目录加载 DLL（即 windir/systemroot 环境变量被修改的结果）：

`EQL search - Detect redirection via rogue Windir/SystemRoot      sequence by process.entity_id with maxspan=1m     [process where event.action == "start" and       /* any process running as high or system integrity */       process.Ext.token.integrity_level_name : ("high", "system")]     [library where dll.path :       /* masquerading as windir/system root */       ("?:\\*\\System32\\*.dll", "?:\\*\\SysWOW64\\*.dll") and       not dll.path :              ("?:\\Windows\\System32\\*.dll","?:\\Windows\\Syswow64\\*.dll") and       not (dll.code_signature.subject_name : "Microsoft *" and            dll.code_signature.trusted == true)]   `

这个示例展示了两种不同手法（注册表键值操纵和通过伪造 Windir 的 DLL 劫持）的命中：

下一个示例结合了\[注册表符号链接\] https://scorpiosoftware.net/2020/07/17/creating-registry-links/ 和注册表键重命名，来规避基于注册表键变化监控（ms-settings 或 shell\\open\\command）的 fodhelper UAC 绕过检测：

\[UACME v.3.5\] https://github.com/hfiref0x/UACME 及以上版本\[实现\] https://github.com/hfiref0x/UACME/commit/e9495cfd2ff074ca8d4a3722428212e09c981817#diff-b88fec8a22ebca61cc2ebfb4b0e1549b50fd179f262228e018ab2463cb4efc56R163 了针对涉及注册表键值操纵手法的这一规避技术。

你可以利用 Elastic Endpoint 或 Sysmon 日志狩猎注册表符号链接的创建，方法是寻找值名等于 SymbolicLinkValue 的注册表修改。

检测这一规避的一个 KQL 查询示例如下： `registry.value :"SymbolicLinkValue" and registry.key :S-1-5-21-15_Classes_*` ：

在野使用的恶意软件家族不断变化更替。下面是对恶意软件家族所用最常见 UAC 绕过手法的快速概览：

通过 UAC 绕过执行的最常见命令，要么是恶意软件以高完整性重新执行自身，要么是防御规避技术，例如：

• 篡改杀毒软件的排除项或状态

• 写入 HKLM 受保护的注册表键

• 篡改系统恢复设置

围绕某种攻击技术的关键构建模块来设计检测，比试图覆盖无穷无尽的实现变体和潜在的规避调优要经济得多。在本篇博文中，我们介绍了 UAC 绕过的几种主要手法及检测方法，还说明了如何通过用令牌安全属性丰富进程执行事件，来实现更宽泛的检测逻辑，从而可能命中未知的绕过手法。

除了本文重点介绍的这些更宽泛的检测之外，Elastic Endpoint Security 还内置了 26 项针对 UAC 绕过的端点行为防护。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
