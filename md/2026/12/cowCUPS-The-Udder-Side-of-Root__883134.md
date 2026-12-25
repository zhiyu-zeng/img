---
title: "cowCUPS: The Udder Side of Root"
source: https://www.piratemoo.com/cowcups-the-udder-side-of-root/
source_host: www.piratemoo.com
clip_date: 2026-12-25T10:27:10+08:00
trace_id: 002c9652-c9f5-43a6-ab84-8b43829927cf
content_hash: 11465f0d099105af02bdf80ac7367b7f2234f8b1d4aabeb8735aee9c47054334
status: synced
tags:
  - Linux安全
  - 打印机服务漏洞
series: null
feed_source: pirate.moo·漏洞利用
ai_summary: "**cups-browsed 2.1.1（Ubuntu/Debian）允许普通用户通过打印作业的 `cups-fontpath` 选项注入 Ghostscript 的资源搜索路径；由于 `implicitclass` 后端以 root 运行并执行文档转换，可造成本地权限提升。**"
ai_summary_style: key-points
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 44175244-d011-8195-b86e-d7e2349161e5
ioc:
  cves: []
  cwes:
    - CWE-250
    - CWE-269
    - CWE-73
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> **cups-browsed 2.1.1（Ubuntu/Debian）允许普通用户通过打印作业的 `cups-fontpath` 选项注入 Ghostscript 的资源搜索路径；由于 `implicitclass` 后端以 root 运行并执行文档转换，可造成本地权限提升。**
> 
> - **漏洞链：** 普通用户提交的作业选项先在 libppd 的 `ppdFilterCUPSWrapper()` 中被填入 `filter_data`，再经 libcupsfilters 的 `cfFilterGhostscript()` / `ghostscript_filter()` 传给 Ghostscript；该路径最终被转换成 `-I` 参数，从而影响的不只是字体目录，还包括初始化文件等资源加载。
> - **信任模型缺陷：** libppd 对 `cups-fontpath` 只检查“是否已被设置”，管理员配置被当作可被用户覆盖的默认值（CWE-73），无需校验来源是否可信。
> - **权限错配：** `scheduler/job.c` 中 `cupsdStartProcess()` 按 `RunUser`、`root`、`User` 的顺序决定子进程身份；普通过滤器降权运行，但 `implicitclass` 后端按 OpenPrinting 文档为保证执行而可被 CUPS 以 root 启动，且该后端自行完成格式转换。
> - **结论归因：** 问题不在 Ghostscript 接受可配置资源路径，也不在 CUPS 存在特权后端，而在于缺少区分“用户作业配置”和“特权文档处理”的边界。
> - **验证方式：** PoC 模拟网络打印机让 `cups-browsed` 自动注册队列，演示作业选项如何在后端转换过程中到达以提升权限运行的 Ghostscript；已附技术分析与源码引用上报 OpenPrinting。

```yaml
Platform:       Linux (Ubuntu/Debian)
Package:        cups-browsed
Version:        2.1.1
Severity:       High
Vulnerability:  Local privilege escalation via font-path injection
Weaknesses:     CWE-73, CWE-250, CWE-269
```

### Mootivation: Beef with Printers

![cowCUPS: The Udder Side of Root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4d4fd5a9d55e64ed.png)

Let me start by saying I absolutely despise printers. They've been the bane of my existence since my first role, where being too short to reach the top shelf often meant getting showered with toner powder.

When **PrintNightmare** first appeared, I spent my free time researching the vulnerability and brought that information to the Malware Team at work, explaining why it it shouldn't be ignored. As a support agent who spent most of my time fielding tickets, I was genuinely happy to have my input taken seriously however.

![cowCUPS: The Udder Side of Root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/74db2861723ae500.gif)

cowCUPS: The Udder Side of Root

Fast forward to 2026, and my hatred of printers is still going strong. So, when I stumbled across CUPS2Root in my feed, I decided to take a closer look.

**CUPS2Root** was a privilege escalation technique that required admin privileges through membership in the `lpadmin` group. Admittedly, I knew next to nothing about CUPS since I avoid printers altogether, but my curiosity about how printing worked on Linux led me to ask:

> Were there ways for an ordinary user to interact with privileged Linux printing services, and could any of those ways be abused?

Despite my longstanding hatred of printers, I decided to graze through CUPS in search of new vulnerabilities of my own rather than reproducing existing ones. This led me through a labyrinth of interconnected components, *involving cups-browsed, libppd, libcupsfilters, and Ghostscript*. Thus, cowcups was born...

* * *

The **Common UNIX Printing System (CUPS)** manages printers, schedules print jobs, and handles communication with devices. However, it's just one piece of a larger ecosystem of services, libraries, and utilities, each serving a unique purpose in making printing possible on Linux:

-   The **cups-browsed** service automatically discovers printers on a network and creates local print queues for them.
-   The **libppd** library handles **PostScript Printer Description (PPD)** files, which define paper sizes, resolutions and device-specific settings used during processing.
-   The **libcupsfilters** library provides filters that convert and prepare documents into formats supported by the destination printer, so helps to prepare jobs for it.
-   **Ghostscript** is a **PostScript** and **PDF interpreter** that renders and converts documents, processes instructions and loads resources such as fonts to generate compatible output.
    -   **PostScript (PS)** is a page description language made by Adobe that instructs printers on how to display text/images on a page. It can execute instructions, do calculations and load external resources.

To understand **cowcups** better, it's important to understand how these parts work together. **cups-browsed** handles automatic discovery, **libppd** handles configuration, and **libcupsfilters** manages document conversion. **Ghostscript** can then be used during the conversion process to interpret and render documents into a printer-compatible format.

Ordinary users can submit print jobs, but not every part in the chain runs those jobs with the same permissions. CUPS typically runs filters under a restricted service account and certain backends can run as root to perform various operations.  
  
This leads to an even bigger question:

> If user-supplied data makes its way into a privileged process without proper validation, could an ordinary user abuse that behavior to perform operations normally restricted to root?

### Spoiler Alert: We can 🙂

* * *

### Grazing the Steaks

![cowCUPS: The Udder Side of Root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a40dc8a2af3f897.gif)

cowCUPS: The Udder Side of Root

With that in mind, I began looking at how CUPS handles user supplied print job options, where they end up and what privileges the processes handling them have. While these options are accessible to ordinary users, some can influence more than just how a document is printed.

Within **libppd**, the `ppdFilterCUPSWrapper()` function processes arguments supplied with a print job, including the printer name, job ID, submitting user, job title, and other options before passing that information into the filtering framework:

```c
filter_data.printer = getenv("PRINTER");
if (filter_data.printer == NULL)
    filter_data.printer = argv[0];

filter_data.job_id = argc > 1 ? atoi(argv[1]) : 0;
filter_data.job_user = argc > 2 ? argv[2] : NULL;
filter_data.job_title = argc > 3 ? argv[3] : NULL;
filter_data.copies = argc > 4 ? atoi(argv[4]) : 1;
```

Here, we see how the wrapper populates the `filter_data` using arguments and environment variables associated with a job. There is nothing wrong with that code. It simply explains how job information works.

### Milking the Font Path

Remember that earlier bullet about Ghostscript? Hold onto that bullet because this is where things start getting interesting.

While looking through libppd's handling of print job options, I came across `cups-fontpath`, an option that specifies a filesystem path used to locate fonts during document processing. Looking at the following conditional within libppd, we see it checks whether `cups-fontpath` already exists, rather than if its value originates from a trusted source.

```c
if (cupsGetOption("cups-fontpath",
                  filter_data.num_options,
                  filter_data.options) == NULL)
```

The admin configured font path is treated as a default not a restriction.

> A trusted default means very little if an untrusted user can override it

A default is a fallback when another value isn't provided. This seems harmless for fonts, but Ghostscript uses filesystem search paths to locate more than that. When a configuration option influences which resources an interpreter can load, it becomes important to consider privileges. This exposes a weakness in how trusted/untrusted values are handled, so the next question becomes:

> How does Ghostscript consume this configuration and what privileges is it running under?

![cowCUPS: The Udder Side of Root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/54fa1b7a745fd72b.gif)

cowCUPS: The Udder Side of Root

## Ghostscript in the cowShell

Following the font path configuration through the pipeline leads to libcupsfilters and the `cfFilterGhostscript()` function in `ghostscript.c`. This function serves as an entry point for Ghostscript document conversion: It receives input/output streams, information about the printer/job and specific parameters to be processed.

```c
int
cfFilterGhostscript(int inputfd,
                    int outputfd,
                    int inputseekable,
                    cf_filter_data_t *data,
                    void *parameters)
```

`cfFilterGhostscript()` has a corresponding worker function called `ghostscript_filter()` in the current implementation, which handles document conversion/argument construction:

```java
static int
ghostscript_filter(int inputfd,
                   int outputfd,
                   int inputseekable,
                   cf_filter_data_t *data,
                   void *parameters)
```

This worker function performs actual conversion work, including processing print job options, preparing interpreter arguments and managing Ghostscript execution. The static keyword limits the visibility to the source file in which it's defined. This is important because we're following how configuration values supplied through a print job eventually make their way into Ghostscript's execution environment.

Recall that Ghostscript is also a PostScript interpreter with its own initialization process, resource-loading functionality, and document execution environment. It supports a CLI argument called `-I`, which adds directories to its resource search path. Unlike a dedicated font directory setting, this isn't exclusive to fonts and can be used elsewhere like for initialization files. What appears to be an internal font preference ultimately influences the broader resource loading behavior of an external interpreter.

* * *

### Privileged Pastures

Finding user controlled information reaching an interpreter doesn't mean you have a local privilege escalation. I still needed to establish the privileges Ghostscript was executing with, which led into looking at the scheduler and the `cupsdStartProcess()` function.

```c
if (RunUser)
    user = RunUser; // Use the configured id
else if (root)
    user = 0; // exec as root if privs requested
else
    user = User; // exec under configured, restricted svc acct
```

This conditional determines the user identity under which a child process should execute. Certain printing backends have legitimate reasons for elevated privileges, so it's not an issue.

***When it comes to ordinary document filters though?*** Those tend to be operated under restricted privileges because they process documents/configurations given by untrusted users. The scheduler accounts for this distinction when launching filters/backends in `scheduler/job.c`.

Even if I could influence the behavior of an ordinary document filter, that wouldn't necessarily grant root level execution. If Ghostscript was operating under a restricted service account, its ability to perform privileged operations would also be limited.

What I needed to know was whether the same restrictions were maintained through the entire pipeline when document processing happened outside of " *normal"* contexts.

> Could the interpreter run with backend privileges instead of those with an ordinary filter?

### Breached Barns

![cowCUPS: The Udder Side of Root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/257eb51c9e19cdf8.gif)

cowCUPS: The Udder Side of Root

This brought me into cups-browsed and its `implicitclass` backend. Remember the bullet about cups-browsed? Unlike manually configuring a printer through CUPS, browsed allows printers to automatically be discovered/registered.

`implicitclass` is used by cups-browsed to manage print jobs with these automatic queues. It's an intermediary between the print queue/destination printer, handling selection, conversion and job forwarding.

Filters and backends serve different purposes: **Filters** convert documents into formats supported by the destination printer, while **backends** are responsible for delivering print jobs to their destination. However, `implicitclass` is important because it also handles document conversion as part of its backend operations.

That is super important when we consider privilege selection logic. Conversion performed in a backend's execution context does not necessarily have the same restrictions as through the ordinary pipeline.

OpenPrinting's documentation describes `implicitclass` as a *backend that receives a print job, waits for cups-browsed to determine the destination printer, converts the document into a supported format and forwards it*. They also previously mentioned a change to the installation permissions to ensure CUPS executes it as root.

The problem isn't that Ghostscript accepted configurable resource paths or CUPS supported privileged backends. It was the lack of a line between user print job configuration and privileged document processing. Individually, these features serve legitimate purposes, but collectively, they introduce an unintended path to privilege escalation.

### Bovines Behaving Badly

![cowCUPS: The Udder Side of Root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5821fe8c680e08c6.gif)

cowCUPS: The Udder Side of Root

The PoC was designed to bring the behaviors seen across *cups-browsed, libppd, libcupsfilters, and Ghostscript* by simulating a network printer and leveraging the interaction between those components.

Once the printer is registered, the PoC demonstrates how user print job options reach Ghostscript through document conversion by the backend. This is where the previously discussed `cups-fontpath` issue comes into play.

What should have been an ordinary font preference, now influences which resources the interpreter can locate/load during initialization. Ghostscript runs with elevated privileges rather than under the restricted service account normally used by CUPS filters.

The finding was reported to OpenPrinting alongside the PoC, technical analysis, source code references and supporting evidence.
