---
title: 【微信】RustSBI 原生支持正式合入 Apache NuttX 上游！
source: https://mp.weixin.qq.com/s?__biz=MzkxMzUzMzIxMw==&mid=2247490486&idx=1&sn=416c85d149b312358ef1025ae5b9588e&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:25:47+08:00
trace_id: 54db9a56-8859-4474-83f2-95277c8484c1
content_hash: 4827a9135d7b1f175f21a932cb8e05a640850ead1d0f3f724b6858d53922d155
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·开源内核安全修炼（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81fe-8d4b-d06cec2241aa
ioc: null
---

近日，RustSBI 开源社区迎来一项重要进展： **「RustSBI 原生构建支持已正式合并至 Apache NuttX 上游主分支！」**

2026 年 11 月 18 日，Apache NuttX 社区正式合并了 PR #21865 ，为 RISC-V 实时操作系统引入 RustSBI 固件构建支持。这意味着开发者现在可以通过 NuttX 自身的 Kconfig 配置系统选择 RustSBI，并在编译 RTOS 的过程中直接从源码构建配套固件，进一步完善 RISC-V 嵌入式开发生态。

## 一、RustSBI 与 NuttX：从独立组件走向原生集成

RustSBI 是基于 Rust 语言实现的 RISC-V Supervisor Binary Interface（SBI）开源项目，为运行在 S-mode 的操作系统提供标准化的底层固件服务。

Apache NuttX 则是一个成熟的开源 RTOS 实时操作系统，以轻量化、实时性和 POSIX 兼容性为特色，广泛面向嵌入式设备开发。

此次集成，让 RustSBI 从需要单独构建和配置的固件组件，进一步融入 NuttX 原生构建流程。

## 二、Kconfig 一键选择，源码统一构建

本次合并新增了 `CONFIG_RUSTSBI` 配置选项，将 RustSBI 正式纳入 NuttX 的 SBI 实现选择机制，与现有的 OpenSBI、NuttSBI 一同提供配置选择。

对于支持的 RISC-V 配置，开发者只需在 Kconfig 中启用：

`CONFIG_RUSTSBI=y`

并配置 RustSBI 源码目录及相应 Rust 工具链，即可通过 NuttX 的 Make 或 CMake 构建流程，从源码编译 RustSBI Prototyper，生成独立的 `nuttx-rustsbi.elf` 固件镜像。

此次集成已在 **「QEMU RV64 virt 平台」** 上完成启动验证，并通过多核 SMP 场景测试。

这不仅简化了 RustSBI 与 NuttX 的协同开发流程，也为后续适配更多 RISC-V 平台奠定了基础。

## 三、持续完善 RISC-V 开源软件生态

从底层 SBI 固件到上层实时操作系统，RustSBI 与 Apache NuttX 的原生集成，是两个开源社区协作的重要成果。

我们期待以此次合并为新的起点，进一步推动 RustSBI 在 RISC-V RTOS、嵌入式系统及更多软硬件平台中的应用，让开发者能够更加便捷地构建、调试和验证完整的 RISC-V 软件栈。

**「感谢 Apache NuttX 社区的维护者、代码审查者，以及所有参与此次集成工作的贡献者！也感谢长期以来支持 RustSBI 的每一位社区朋友！」**

开源因协作而繁荣，生态因贡献而成长！

* * *

**「相关链接」**
