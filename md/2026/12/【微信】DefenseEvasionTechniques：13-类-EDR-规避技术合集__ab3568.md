---
title: 【微信】DefenseEvasionTechniques：13 类 EDR 规避技术合集
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486159&idx=1&sn=7b273e595a6632d5c79d75306b128dd9&chksm=c5dab8ea42ccd5b2c1f6f5556d066d97cc6492cbfe02a8c72818eb8c435e8bb6e44e9f831be1
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:09:10+08:00
trace_id: d53bcc1f-8cb6-4f8e-af87-e0dcb2ac2877
content_hash: d275f9f10fd0b071837e2d144e38f69017ebd18cd999e2bccdfd4ecb2180975b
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
notion_page_id: 43875244-d011-81bb-9ef1-c23618247f80
ioc: null
---

DefenseEvasionTechniques 是 Offensive-Panda 维护的 EDR、XDR 规避技术合集，仓库未标注协议。2024 年 1 月 28 日创建，截至 2026 年 12 月 14 日 188 star、34 fork、263 次提交、0 个 release。

内容分三块：13 类规避技术的清单和说明、11 个配套代码仓库的索引、9 篇 Medium 文章加 14 篇 LinkedIn 帖子的链接。仓库内还放了 5 份 PDF 和 6 个代码目录的副本。

## 13 类技术

直接和间接系统调用：绕开用户态 API 监控，直接或间接发起 syscall。

API 哈希：混淆 API 调用，静态分析看不到明文函数名。

API 导入混淆：隐藏导入表，降低静态分析的可读性。

载荷加密：加密 shellcode，绕静态特征匹配。

Egg Hunting：内存里 patch syscall 指令，绕静态检测。

随机指令和原型：插入随机 NOP 指令，改 API 名称和原型，避开静态规则。

Mockingjay：借用带 RWX 区段的合法 DLL，避免自己创建 RWX 内存区被检测。

Forking 内存转储：注入 shellcode 后用 Windows fork API 克隆父进程，避开 CreateRemoteThread 的检测。

API Unhooking：用干净的 DLL 副本、远程拉取的副本或挂起进程的副本，摘掉 EDR 的用户态 hook。

ETW Patching：patch 事件追踪，避开基于事件的检测。

PEB Lookup：运行时通过 PEB 解析 SSN 和 Native API 地址，32 位和 64 位都覆盖。

RWX 内存块猎取：找进程里已有的 RWX 区段写入并执行 shellcode，不依赖带 RWX 的脆弱 DLL，也不调用分配 RWX 的 API。

BYOVD：带一个合法签名但有漏洞的驱动进系统，在内核上下文执行代码。

## 配套仓库

11 个独立仓库，每个对应一类技术，有代码可跑：

D3MPSEC：lsass.exe 内存转储。DV_NEW：Dirty Vanity，多类规避技术组合。Persistence_AND_Anti_Sandbox：持久化和反沙箱。on-disk-detection-bypass：绕恶意软件静态分析。C2_Elevated_Shell_DLL_Hijcking：DLL 劫持拿 C2 提权 shell。RWX_MEMEORY_HUNT_AND_INJECTION_DV：Fork API 做 RWX 猎取和注入。WPM-MAJIC-ENTRY-POINT-INJECTION：WriteProcessMemory 入口点注入。PEB_WALK_AND_API_OBFUSCATION_INJECTION：PEB Walk 和 API 混淆。.NET_PROFILER_DLL_LOADING：.NET Profiler DLL 加载做 UAC 绕过。NT-AUTHORITY-SYSTEM-CONTEXT-RTCORE：BYOVD 提权到 SYSTEM。Collect_Threat_Intel_AND_Malware_Using_Honeypots：蜜罐收集威胁情报。

本仓库内有 6 个目录是其中几个项目的副本：C2 提权 shell、D3MPSEC、DV_NEW、持久化反沙箱、RWX 猎取注入、入口点注入。

## 文章

9 篇 Medium 长文，主题包括 LSASS 转储的规避手法、BYOVD 内核攻击、Arsenal 静态检测绕过、PEB Walk、直接系统调用的用户态和内核态对比、DLL 劫持加 Mock 目录拿提权反弹 shell、进程注入绕 Mimikatz 检测。

14 篇 LinkedIn 帖子，覆盖 Dirty Vanity 直接系统调用、Mockingjay、Unhooking 加 ETW patching 转储 lsass、远程模板注入、Mark-of-the-Web、EDR Terminator、UAC 绕过、脆弱驱动移除 EDR 回调和提权。

仓库内 5 份 PDF：BYOVD.pdf、Defense_Evasion.pdf、EDRBYPASS.pdf、PEB Walk.pdf、Shadows of LSASS Dumping_And_EDR_Struggle.pdf。

## 局限

这是索引型合集，不是单个工具。技术说明停留在清单和一句话描述层，细节在链接出去的文章和各子仓库里，质量参差，需要逐个核对。

仓库未标注协议，代码复用前先确认授权。263 次提交跨两年多，更新节奏和维护状态以各子仓库为准。

## 参考链接

仓库：https://github.com/Offensive-Panda/DefenseEvasionTechniques
