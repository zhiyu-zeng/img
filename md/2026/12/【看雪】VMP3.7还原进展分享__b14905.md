---
title: 【看雪】VMP3.7还原进展分享
source: https://bbs.kanxue.com/thread-293946.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-19T17:14:04+08:00
trace_id: 276bb69f-c5c7-4f38-b705-a16294eaf2a3
content_hash: 6edec0c11bfa14bf0f6c72b98e7aa136ef556395a6b0b6801bdaf6451a39d37c
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - 模拟执行
series: null
feed_source: 看雪·加壳脱壳
ai_summary: VMProtect 3.7.0（build 1474）的虚拟化代码已在 demo 上还原为可读且可运行的可执行文件，采用 lifting+lowering 路线，并由 AI 辅助实现。
ai_summary_style: key-points
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43b75244-d011-81fd-9dc9-c90b6d105dd8
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> VMProtect 3.7.0（build 1474）的虚拟化代码已在 demo 上还原为可读且可运行的可执行文件，采用 lifting+lowering 路线，并由 AI 辅助实现。
> 
> - **保护范围：** 仅完成去虚拟化，导入保护、压缩、检测等未处理。
> - **语义识别：** 核心用 Triton 符号执行 handler，提取并简化 store 表达式，再按 load/store 数量与简化 AST 特征识别语义；正则仅作参考。
> - **两条路线：** 路线 A 为 handler→vmins→LLVM IR→binary，已跑通，支持嵌入并 patch 原 exe 或生成 DLL；路线 B 经自研 yir 优化栈指令，尚在完善，并为句柄融合铺路。
> - **选型理由：** lifting+lowering 在优化阶段成本低、还原准确度较高；AI 降低了泛化成本，未来看好 LLM lifting。
> - **开源与文档：** VMP3.7 较老且不兼容句柄融合等新特性，开源无危害；docs 含工具文档、虚拟机分析和还原流程。

## 1.1 保护配置

VMProtect 3.7.0（build 1474）还原项目，主要完成的是去虚拟化的部分，没有处理导入保护、压缩、检测等内容。具体配置情况见图1.1、图1.2。

![图1.1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4fc831685735d12f.webp)

![图1.2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a8c1e7d79e829ac3.webp)

## 1.2 还原结果

在demo程序上成功还原出可读、可运行的可执行文件。（图1.3，源码；图1.4，还原结果）

![图1.3](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ca2b4a7c8297778.webp)

![图1.4](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fca4ec0506584bee.webp)

## 1.3 技术探索

同时配备了一个前端界面，展示分析过程。

![图1.5](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/68d3232a0a1ce0e3.webp)

![图1.6](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/43df25470c670a06.webp)

![图1.7](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5996237e67ed106d.webp)

## 2 Why

## 2.1 技术相关

Q：为什么选择“传统“的lifting+lowering技术路线？

A1：最新流行一些追求泛化的方法，如直接bin2llvm然后开始搞优化，我也在复现中。我所理解的去虚拟技术路线，最核心的问题是成本。lifting+lowering，优点是lowering/优化阶段成本很低，缺点是泛化成本高。bin2ir+优化，优点是泛化成本低，但优化阶段投入非常巨大，技术难度非常高。但，AI is coming，我个人认为泛化成本的权重大大下降，所以我认为lifting+lowering在成本方面仍然占据优势。

A2：并且目前来说，lifting+lowering还原准确度是比bin2ir+优化高的。

BTW：还有种无限token的玩法，直接把lifting阶段的代码组件换成LLM

A3：总的来说，lifting+lowering的技术门槛和落地难度比bin2ir+优化要低，AI又一定程度解决了前者的成本问题。我认为未来是llm lifting+lowering。

Q：为什么做前端界面？

A1：我希望不仅仅是利用AI去完成还原。我的初衷是利用AI去做一套虚拟化的探索+还原工具。探索功能的目的是让人从中学习虚拟化保护的细节，然后由人主导设计还原工具的改进方案，并最终由ai实现还原功能。

A2：我觉得重要的不是做到了什么，而是在做的过程学到了什么，享受探索未知、解决问题的过程。

## 2.2 非技术相关

Q：为什么做VMP3.7还原？

A：借助AI的力量，完成《记录一下从编译的角度还原VMP的思路》中未能完成的内容。还个心愿，给过去写下一个句号。（感谢hy4免费的token、还有dsf官方以及opencode便宜的token）

Q：为什么开源？

A1：VMP3.7版本比较老，本项目无法直接兼容句柄融合等后续版本的新特性，开源不具备危害性。

A2：誓死践行开源精神。技术应该共享、应该交流。老铁们，不要米不要礼物，觉得有收获，双击666好吗。如果觉得有毛病，评论区来对喷。

![开源精神大肥鱼](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3a46d544412bdb86.webp)

Q：为什么写文章分享？

A：AI越来越屌了，享受点非vibe的码字乐趣。

## 3 How

## 3.1 摘要

这次是对《记录一下从编译的角度还原VMP的思路》重构，建议先看这篇文章（后续简直前导文章）。

由于文档量比较大，我会直接放开源仓库中docs目录，后面有空再考虑写几篇详细文章吧，docs里包含三个子目录，docs/project是工具文档，docs/vmp3.7是对虚拟机的分析，docs/devirt是如何使用该工具还原vmp3.7。

（PS：前端使用了一些第三方库，存在许可证问题，解决再完整开源）

整体架构是三个阶段：1）提升/分析；2）转化；3）下降。后续先挑重点简单分享一下。

## 3.2 设计与实现的重点

### 3.2.1 基于AST的handler语义识别

关于如何识别handler的语义，我做了多套方案，正则匹配、AST匹配都保留了，其中前者仅用于参考，后者是重点，正式使用的。

AST匹配基于前导文章的DAG匹配，核心理念是，根据store的表达式/AST/DAG去识别handler的语义，可以概况成这样：

1.  符号化栈
2.  符号执行handler（用的triton）
3.  提取store的表达式转化成AST
4.  对AST做优化得到简化AST
5.  根据load指令数、store指令数、store简化AST等特征识别语义

比如加法指令的特征是有两个vmstack的load，两个vmstack的store，其中一个store的最简表达式是vmstack_top+vmstack_top2

### 3.2.2 转化与下降

目前关于转化与下降做了两条路线，vmins指VMP的指令，yir是我自己设计的一套ir，目的是为了解决栈虚拟机指令的优化问题。下面是两条路线的完整过程（含lifting/分析阶段）：

-   路线A：handler binary->vmins->llvm ir->binary
    
-   路线B：handler binary->vmins->yir->llvm ir->binary（目前还在完善vmins到yir的转化中）
    

路线A已跑通demo，支持嵌入+patch原exe，或生成一个dll，都可以运行，效果参考第一章。

做路线B是因为vmins -> llvm ir -> binary这个过程不太顺利，栈指令不太好优化，同时也想自己探索一下栈指令的优化。

同时路线B也是在尝试为解决句柄融合做支持。

## 3.3 talk is cheap

其他细节看附件或者源码吧

## 附件

- [docs.zip](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/130ead33f8b86b48.zip) （141.53kb，0次下载）
- [sample&result.zip](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/70688fa82aa0217c.zip) （1.46MB，0次下载）
