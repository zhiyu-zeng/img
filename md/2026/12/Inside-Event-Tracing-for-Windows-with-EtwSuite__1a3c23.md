---
title: Inside Event Tracing for Windows with EtwSuite
source: https://idov31.github.io/posts/inside-etw-with-etwsuite
source_host: idov31.github.io
clip_date: 2026-12-18T10:43:04+08:00
trace_id: 6938fe65-61aa-496d-b41e-ddc930e58def
content_hash: 2e378f69374a64a5f6184a4df14b71ef9e9d620eeea648c26169790e9cbcb267
status: synced
tags:
  - Windows逆向
  - 安全工具
series: null
feed_source: Ido Veltzman·Windows内核/逆向
ai_summary: Event Tracing for Windows 提供 Windows 上最丰富的遥测来源之一，EtwSuite 这套原生 ETW 检查工具把发现 Provider、实时采集、过滤与导出整合成一条研究工作流。
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43a75244-d011-811b-930d-e5ec0e0efd0a
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Event Tracing for Windows 提供 Windows 上最丰富的遥测来源之一，EtwSuite 这套原生 ETW 检查工具把发现 Provider、实时采集、过滤与导出整合成一条研究工作流。
> 
> - **ETW 架构：** 由 Provider 产生事件，Controller 创建会话并控制录制，Consumer 负责消费，并通过会话基础设施把三者连在一起。
> - **Provider 类型：** 覆盖 Classic、WPP、基于 manifest 与 TraceLogging 四类，前三者的使用限制与访问权限是消费时的主要障碍。
> - **启动与注册：** 文章说明内核在启动期间如何初始化 ETW、Provider 如何注册，以及 Controller 如何创建 tracing session。
> - **EtwSuite 能力：** 可浏览已注册的 Provider 及其元数据、采集实时事件、过滤结果，并把录制保存为 ETL、JSON 或 CSV；不必在编写 Consumer 之前先猜测字段能否拿到，可以先查看 manifest、触发受控事件，再在工具内对比遥测。
> - **UAC 绕过案例：** 用 Microsoft Antimalware UAC Scan Provider 对比正常提权请求与 UAC 绕过，关注发起进程、请求类型、trust state、自动提权信息、命令行与相关 COM 数据等差异字段；结论是形成一套流程：选定 Provider → 采集良性样本与可疑样本 → 对比变化字段 → 用真实活动验证检测规则，而不是依赖单条静态规则。

09.08.2026

Ido Veltzman

[![star](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f03799a6321b57a0.svg)](https://github.com/Idov31/EtwSuite) [![fork](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4be62dc73387a2de.svg)](https://github.com/Idov31/EtwSuite/fork) [![follow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e7031a20465b0d4a.svg)](https://github.com/Idov31)

Table Of Contents

## ETW 的遥测价值与门槛

Event Tracing for Windows (ETW) is one of the richest sources of telemetry available on Windows. It can expose activity from the kernel, drivers, services, frameworks, and applications, but the provider models, sessions, and metadata can make it difficult to approach as a researcher or defender.

In this video, I walk through the ETW ecosystem, look at what happens when providers register and sessions start, and demonstrate how EtwSuite can turn those events into a practical research workflow.

* * *

-   ▸
    
## 架构：Provider、Controller、Consumer

    The ETW architecture: providers, controllers, consumers, and the session infrastructure that connects them.
    
-   ▸
    
    Classic, WPP, manifest-based, and TraceLogging providers, including the practical limitations and access restrictions that matter when consuming them.
    
-   ▸
    
    How ETW is initialized during boot, how providers register, and how a controller creates a tracing session.
    
-   ▸
    
    Using EtwSuite to find providers, consume live events, filter results, and record or export traces for later analysis.
    
-   ▸
    
    A UAC-bypass case study that compares benign and malicious requests to identify useful detection signals.
    

* * *

## EtwSuite 工具能力

[EtwSuite](https://github.com/Idov31/EtwSuite) is a Windows-native ETW inspection suite built to make the full workflow easier to work with from one desktop application. You can browse registered providers, inspect their metadata, collect live events, and save recordings as ETL, JSON, or CSV files.

That combination is especially useful when exploring an unfamiliar provider. Rather than writing a consumer before knowing whether a provider exposes the fields you need, you can inspect the manifest, generate a controlled event, and compare the resulting telemetry directly in the tool.

* * *

## UAC 绕过对比案例

The demonstration uses the Microsoft Antimalware UAC Scan provider to compare a normal elevation request with a UAC bypass. By examining the requesting process, request type, trust state, auto-elevation information, command line, and related COM data, it becomes possible to identify signals that distinguish the two cases.

## 可复用的研究流程

The important takeaway is not a single static rule. It is the research process: select a relevant provider, collect benign and suspicious samples, compare the fields that change, and then validate the resulting detection against more real-world activity.

* * *

If you want to follow along, download EtwSuite from the [project repository](https://github.com/Idov31/EtwSuite) and use the video as a starting point for exploring the providers on your own system.
