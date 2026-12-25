---
title: Telegram
source: https://cyrus-studio.github.io/blog/posts/%E7%99%BE%E4%B8%87%E7%BA%A7%E6%8C%87%E4%BB%A4%E9%9A%BE%E5%88%86%E6%9E%90trace-ui-%E8%81%94%E5%8A%A8-ai-%E5%BC%80%E5%90%AF-arm64-%E8%87%AA%E5%8A%A8%E5%8C%96%E9%80%86%E5%90%91/
source_host: cyrus-studio.github.io
clip_date: 2026-12-26T01:18:00+08:00
trace_id: 74b78630-cd31-4074-af7c-cc012d16f01f
content_hash: 78911f0791a542631fb1c7c5a74d276914d00ceef07d3e1572be666941a5e9b2
status: synced
tags: []
series: null
feed_source: Cyrus Studio·安卓逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44175244-d011-81e0-952b-ecff6cadd94d
ioc: null
---

> 转载请注明出处，更多内容请访问： [https://cyrus-studio.github.io/blog/](https://cyrus-studio.github.io/blog/)

## 一、Trace UI

在分析某 App 核心算法时，你是否曾被 GumTrace 导出的几百万行 trace.log 淹没？在海量的汇编指令中，寻找一个加密密钥或一段混淆逻辑，就像在大海里捞针。单纯的文本搜索已经失效，我们需要的是一套能‘读懂’指令流的操作系统。

Trace UI 是基于 Tauri 2 + React 的 ARM64 指令级 Trace 分析工具，支持 GumTrace 和 Unidbg 两种日志格式。能够解析和浏览程序运行时的指令执行记录，提供指令浏览、函数调用树、寄存器与内存分析、字符串提取、污点追踪、数据依赖 DAG 以及密码算法识别等功能，并支持通过 MCP 接入 AI 助手（如 Codex），实现自动化 Trace 分析与辅助逆向

项目地址： [https://github.com/imj01y/trace-ui](https://github.com/imj01y/trace-ui)

关于 GumTrace 参考： [10 秒记录 680 万条指令：GumTrace 编译、部署与污点分析](https://cyrus-studio.github.io/blog/posts/10-%E7%A7%92%E8%AE%B0%E5%BD%95-680-%E4%B8%87%E6%9D%A1%E6%8C%87%E4%BB%A4gumtrace-%E7%BC%96%E8%AF%91%E9%83%A8%E7%BD%B2%E4%B8%8E%E6%B1%A1%E7%82%B9%E5%88%86%E6%9E%90/)

Trace UI 下载与安装： [https://github.com/imj01y/trace-ui/releases](https://github.com/imj01y/trace-ui/releases)

## 二、分析 trace.log

Ctrl + O 打开 trace.log，或者直接拖入。
