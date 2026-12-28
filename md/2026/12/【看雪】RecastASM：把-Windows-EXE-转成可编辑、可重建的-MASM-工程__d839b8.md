---
title: 【看雪】RecastASM：把 Windows EXE 转成可编辑、可重建的 MASM 工程
source: https://bbs.kanxue.com/thread-294061.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-28T17:55:48+08:00
trace_id: 11c613fc-3694-4893-b6a6-568cd2ed570d
content_hash: 360d1e3a3ffcf96da5146856e69af2dcbb7a275a43ad1d658af1ab94aed76958
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44475244-d011-8148-8857-e2e147a086bb
ioc: null
---

分享一个我做的 Windows 工具：RecastASM。

RecastASM 面向 Windows 原生 x86/x64 EXE，可以把可执行文件转换成可编辑的 MASM 工程。它有中英文图形界面，也有独立命令行；只想导出汇编，或者已经有 MASM 源文件、想生成工程，也可以单独做。有与 EXE 对应的 PDB 或 MAP 文件时，也可以一并提供给工具辅助分析。  
已经跑过多个稍复杂x86x64程序全量重排插入指令改变全局布局后均可正常汇编链接运行，针对msvc程序重建会好一些。

三种模式怎么选？  
固定布局：保留原有 PE 节布局，适合做等长修改。界面里的「自动」默认也走这个模式，第一次试建议从这里开始。这是最稳定的模式，其他模式不保证能正常运行。  
部分重排：只移动满足条件的叶子函数，适合需要局部调整布局的情况。  
全量重排：使用随包附带的 DDisasm 分析并生成可重新链接的工程，硬编码地址全部符号化，适合需要较大布局调整的情况。全量重排之后可以随意在软件中间添加指令，这样一般会导致游戏全局地址变化。

怎么试？  
解压后打开图形界面，选「重建 EXE → 自动」(建议先生成masm工程)，指定一个自己编译或有权分析的 EXE，再选输出目录。第一次建议先不改代码，原样构建一次；确认样本能重建，再做等长修改，这样遇到问题也比较容易区分是重建还是修改本身导致的。  
编译生成的工程需要 Visual Studio 的 C++ 工具、MASM 和 Windows SDK；重排工程还需要 CMake，以及 Ninja 或 NMake。  
这个工具的边界  
它不会还原 C/C++ 源码，也不保证任意 EXE 都能重建，或重建后行为完全一致。这个版本做了 x86/x64 布局回归，并验证了 x64 下的 Guard CF 和异常处理用例，离覆盖各种实际程序还有距离。  
下载  
RecastASM-0.1.0-win-x64.zip：包含图形界面、命令行、DDisasm 和离线文档。  
下载地址：https://github.com/StackAndPointer/RecastASM  
主项目采用 MIT 许可，随附的 DDisasm 分支采用 AGPL-3.0-or-later。  
欢迎提PR和Issues

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4a332ae90ab2da58.webp)
