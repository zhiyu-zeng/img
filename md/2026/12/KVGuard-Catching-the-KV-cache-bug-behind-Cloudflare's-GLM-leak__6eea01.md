---
title: "KVGuard: Catching the KV cache bug behind Cloudflare's GLM leak"
source: https://compsec.snu.ac.kr/blog/kvguard
source_host: compsec.snu.ac.kr
clip_date: 2026-12-15T18:11:16+08:00
trace_id: 571b2e52-428e-42fd-bba9-7cdb9cb43d28
content_hash: f1c8920cf653359f994ecea218ddbb14c161df4db94fe1695d1925cfd1d0f6c7
status: synced
tags:
  - AI辅助逆向
  - 漏洞分析
series: null
feed_source: CompSec SNU·内核漏洞
ai_summary: Cloudflare GLM 泄漏源于 SGLang 服务引擎在未初始化 KV 缓存上发生的越界读取，并非模型本身出错；KVGuard 通过为每个 KV 块建立影子记录，在 attention 内核中校验每次读取来捕获这类缺陷。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43775244-d011-816f-9ef9-d33b5f1985c9
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Cloudflare GLM 泄漏源于 SGLang 服务引擎在未初始化 KV 缓存上发生的越界读取，并非模型本身出错；KVGuard 通过为每个 KV 块建立影子记录，在 attention 内核中校验每次读取来捕获这类缺陷。
> 
> - **事故特征：**2026 年 10 月，Workers AI 上 GLM-5.3 的 155 条响应泄漏了其他用户的 prompt 与输出片段；该事故未触发崩溃，未留下日志，且响应均返回 HTTP 200。
> - **根因：**KV 缓存放在所有用户共享、复用且从不置零的 GPU 缓冲区中，因此继承了传统内存安全缺陷，其中典型的一类就是未初始化读取。
> - **检测机制：**KVGuard 为每个 KV 块维护小型影子记录，跟踪该块归哪个请求所有、哪些条目真正被写入，并逐次检查 attention 内核的读取。
> - **复现数据：**在 SGLang 0.5.19 上复现该事故，泄漏请求被报出 4,095 次未初始化读取，正常流量则没有触发告警。
> - **演示：**受害者和攻击者共用一个 SGLang 服务，攻击者的超长请求被回填了受害者的姓名、恢复码、PIN 和地址，同时面板报告 4,095 次未初始化 KV 读取。

In October 2026, Cloudflare disclosed that **155 responses** from its GLM-5.3 model on Workers AI leaked pieces of **other users' prompts and outputs**. Nothing crashed, nothing was logged, and every response returned HTTP 200 (OK). The model was not at fault: the serving engine, **SGLang**, let a request read KV cache memory it never wrote.

## KVGuard 简介

We built **[KVGuard](https://arxiv.org/abs/2611.06138)**, a KV cache sanitizer for LLM serving systems. It catches this exact bug, and every other code path that ends in the same bad read.

![KVGuard catches the uninitialized KV cache read behind the Cloudflare GLM leak](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/136ad2b5a8f72b1d.png)

## 影子记录与复现数据

Serving engines keep the KV cache in one shared GPU buffer that is reused across users and never zeroed, so they inherit the classic memory-safety bugs, including this **uninitialized read**. KVGuard keeps a small shadow record for every KV block, tracking which request owns it and which entries were actually written, and checks every read in the attention kernel. We reproduced the incident on **SGLang 0.5.19**: KVGuard reported **4,095 uninitialized reads** on the leaking request, while normal traffic stayed silent.

## 泄漏演示

The demo below reproduces the leak and shows KVGuard catching it.

![A victim and an attacker share one SGLang service: the attacker&#39;s over-length request is answered with the victim&#39;s leftover data (name, recovery code, PIN, address), while the KVGuard panel reports 4,095 uninitialized KV reads on that request.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/138d7743f4fff903.gif)

[Watch the MP4](https://compsec.snu.ac.kr/img/kvguard-demo.mp4) for a sharper version.

For the full story and the design, see:

-   Extended article: [The KV Cache Is the New Heap: How Other Users' Prompts Leaked into Cloudflare's GLM Answers](https://jongukc.github.io/posts/kv-cache-is-the-new-heap/).
-   Paper: [KVGuard: A KV Cache Safety Checker for LLM Serving Systems](https://arxiv.org/abs/2611.06138).
-   [Source code](https://github.com/compsec-snu/kvguard/)
