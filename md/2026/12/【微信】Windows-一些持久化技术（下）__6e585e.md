---
title: 【微信】Windows 一些持久化技术（下）
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486073&idx=1&sn=d654ee47deaa0fad4dd75f504d92c36d&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:33:04+08:00
trace_id: 40d642ea-f16b-4baf-bb7e-7edd88e38270
content_hash: 2f64ea7d4432e25685b5b204f9f4f89f1d5b50741534db4749b659b1605444da
status: synced
tags:
  - 微信
series: 【微信】Windows 一些持久化技术
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81da-b2c0-c9e25a5b373c
ioc: null
---

> 原文标题： Advanced Windows Persistence, Part 2: Using the Registry to Maintain Persistence

学习基于注册表的 Windows 持久化：AppInit DLL、LSASS 包、Winlogon 劫持和 Office 注册表键。这些方法能经受重启考验。

Windows 系统上的持久化（persistence）始终是一场猫鼠游戏：攻击者想找到可靠的立足点，防御者则努力堵住可被滥用的通道。Windows 本身提供了大量机制，它们都是系统功能的合法组成部分，但每一个都能被改造成让恶意代码在重启或登录后一次又一次运行的手段。注册表键值、系统进程和初始化例程都是持久化的潜在目标；其中大多数机制在设计之初根本没有考虑安全性，至今却依然可用。它们之所以吸引人，就在于持久：一旦配置完成，就能熬过重启，提供反复执行的机会，攻击者无需手动重新进入环境。

本文介绍的技术都是基于注册表的持久化，各有优点、缺点和检测特征。理解它们对攻防双方都至关重要——攻击方依赖其稳定性，防御方则需要在造成损害之前发现篡改。

## AppInit

AppInit 是一项遗留的 Windows 特性，它告诉操作系统加载器（loader）把一个或多个 DLL 映射进任何链接了 user32.dll 的进程。也就是说，当许多图形界面程序启动时，Windows 会自动加载注册表键值里列出的这些 DLL，让其中的代码有机会在那些进程内运行。这是一个基于注册表的、机器范围的机制，能熬过重启；配置之后，对 32 位和 64 位的图形界面程序都生效。

`cmd#> reg add "HKLM\Software\Microsoft\Windows NT\CurrentVersion\Windows" /v LoadAppInit_DLLs /t reg_dword /d 0x1 /f`

`cmd#> reg add "HKLM\Software\Microsoft\Windows NT\CurrentVersion\Windows" /v AppInit_DLLs /t reg_sz /d "C:\meter64.dll" /f`

`cmd#> reg add "HKLM\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\Windows" /v LoadAppInit_DLLs /t reg_dword /d 0x1 /f`

`cmd#> reg add "HKLM\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\Windows" /v AppInit_DLLs /t reg_sz /d "C:\meter32.dll" /f`

第一条命令在 64 位注册表视图中开启 AppInit 行为。第二条命令写入 Windows 应当尝试加载进图形界面进程的 DLL 路径（这个值是包含一个或多个 DLL 路径的字符串）。接下来的两条命令在 64 位系统的 32 位注册表视图上做同样的事：先为 32 位进程启用该机制，再设置 32 位 DLL 的路径。

用大白话说就是：启用 AppInit，告诉 Windows 加载哪些 DLL，并且对 64 位和 32 位进程都做一遍，这样两种架构的图形界面程序都会加载指定的库。

\*\*优点：\*\*能熬过重启，并让 DLL 自动加载进大量图形界面进程，覆盖面广，且无需按用户配置启动项。

\*\*缺点：\*\*修改 HKLM 需要管理员权限；动静很大，因为 DLL 会出现在许多进程中（产生强烈的遥测信号）；而且依赖的是一个老旧、众所周知的机制，防御者通常会检查它。

如果你是防御方，重点审计 HKLM 下的 Windows 相关键（包括 Wow6432Node 路径），并监控系统进程或常见图形界面进程中异常的 DLL 加载。

## LSASS

修改 LSASS 的配置，让它额外加载一个 DLL，是一种把代码送进高权限、长生命周期系统进程的手段。LSASS 负责执行安全策略和处理凭据。由于它会在启动时加载配置好的认证/通知包（authentication/notification package），在这里加一条记录，就能让选定的模块被加载进该进程，并在重启后持续存活。这使它威力十足，但也十分危险。

`cmd#> reg add "HKLM\system\currentcontrolset\control\lsa" /v "Notification Packages" /t reg_multi_sz /d "rassfm\0scecli\0meter" /f`

这条注册表命令更新了 LSA 键下的 **Notification Packages** 多字符串。简单说，这行命令是在告诉 Windows：“当 LSASS 启动时，也加载名为 `rassfm` 、 `scecli` 、 `meter` 的包”，并且如果该值已存在，就强制覆盖写入。

\*\*优点：\*\*能熬过重启，并把代码放进一个长期运行的高权限进程里，持久化既牢固又强大。

\*\*缺点：\*\*修改 LSA 注册表需要管理员权限；会产生风险极高的遥测信号并影响稳定性（配置错误或有缺陷的模块可能让 LSASS 崩溃，导致系统不稳定甚至无法使用）；在防御者眼里极度可疑。

把代码塞进 LSASS 能换来持久性和对敏感数据的访问，但它也是最吵闹、最危险的持久化技术之一：需要管理员权限，会产生强烈的检测信号，操作不当还可能让机器崩溃。

## Winlogon

Winlogon 是处理交互式用户登录的组件，它在认证完成后调用 `UserInit` 注册表值中列出的程序。只要往这个 `UserInit` 字符串后面追加一个可执行文件，就能确保任何人交互式登录时，你的程序都会自动启动。

`cmd#> reg add "HKLM\software\microsoft\windows nt\currentversion\winlogon" /v UserInit /t reg_sz /d "c:\windows\system32\userinit.exe, c:\meter.exe"`

这样保留了正常的 `userinit.exe` 在首位，并在后面追加了 `c:\meter.exe` ，于是 Winlogon 运行时会在登录序列中先启动 `userinit.exe` ，再启动 `meter.exe` 。要注意， `UserInit` 必须把合法的 `userinit.exe` 路径放在最前面。删掉它或顺序放错，可能破坏交互式登录，把用户锁在系统外面。

\*\*优点：\*\*能熬过重启，并在每次交互式用户登录时可靠执行，在不同会话间保持一致的持久化。

\*\*缺点：\*\*修改 HKLM 需要管理员权限；没有调度控制（只在登录时运行）；而且有风险——UserInit 配置错误可能导致用户无法登录，并留下明显的取证信号。

## Microsoft Office

许多 Office 组件会从当前用户的注册表配置单元（registry hive）读取配置，攻击者可以利用这一点，插入一个 Office 在用户运行套件时会加载或引用的路径或 DLL 名。这种方法是按用户生效的，由于配置存放在 HKCU 中也能熬过重启，但只有在受害者真正启动读取该键的 Office 组件时才会触发。当目标经常使用 Office、而你想要一个简单、低权限、无需安装服务或触碰机器级自启动项的持久化机制时，这个方法很好用。

`cmd$> reg add "HKCU\Software\Microsoft\Office test\Special\Perf" /t REG_SZ /d C:\meter.dll`

**优点:** 能熬过重启，并且因为位于 HKCU，普通用户账户就能操作，不需要管理员权限。

**缺点:** 没有调度控制，只有用户启动相关 Office 组件时才触发，因此无法控制执行间隔。

## 总结

通过修改注册表实现 Windows 持久化有多条路径：从遗留的 AppInit DLL 注入，到 LSASS 通知包、Winlogon UserInit 劫持，再到 HKCU 下的 Office 注册表键。这些方法都能熬过重启，确保代码反复执行，但在影响范围和隐蔽性上各有不同。AppInit 和 Office 依赖应用程序启动，而 LSASS 和 Winlogon 提供更广、更高权限的覆盖。它们需要不同级别的访问权限，其中最强大的选项在遥测上也最吵闹、对系统稳定性的风险也最大。对防御者来说，要点很明确：监控 HKLM 和 HKCU 下的关键注册表键，留意异常的 DLL 或可执行文件加载，并确保审计到位。

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
