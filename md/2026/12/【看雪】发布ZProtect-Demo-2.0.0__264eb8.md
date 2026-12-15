---
title: 【看雪】发布ZProtect Demo 2.0.0
source: https://bbs.kanxue.com/thread-293901.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-15T12:49:32+08:00
trace_id: c03c9243-f3d8-4f34-b3a8-58eaf8c2dcae
content_hash: 69472b996f08a234397eea8d72b3f48d6c5a08ab70c814f1dbacc24137d273ef
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - AI辅助逆向
series: null
feed_source: 看雪·加壳脱壳
ai_summary: ZProtect Demo 2.0.0 发布：换代代码虚拟机，抗AI分析且强度号称高于VMProtect，覆盖全x64/ARM64平台并内置MCP接口。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43775244-d011-8198-9f5a-fb8f6f214446
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> ZProtect Demo 2.0.0 发布：换代代码虚拟机，抗AI分析且强度号称高于VMProtect，覆盖全x64/ARM64平台并内置MCP接口。
> 
> - **虚拟机强度：** 新代码虚拟机抗AI分析与着色追踪，同等代码膨胀下强度明显高于VMProtect；按AI对比结论，其默认能力组合已高于 VMP 3.9.6 Ultra 实际抗分析门槛。
> - **分级与直Call：** 支持指令集保护等级标注，可对不同区域设不同等级（如循环体降级到原生运行但不退出虚拟机）；虚拟机内调用受保护函数不退出虚拟机，避免子Call入口被 Hook。
> - **可观测性：** 全平台异常捕获与传递，并可导出离线符号映射文件，把线上崩溃日志回溯到原函数与位置。
> - **平台范围：** Windows x64/ARM64、Linux ELF64、macOS x64/ARM64/FAT、安卓 so；明确不支持32位平台。
> - **架构与生态：** 按需编译、全模块化，便于定制（如接入加密狗）；含完整授权系统、水印与 SDK；MCP 接口内置代码分析工具，可辅助大模型做虚拟追踪、热点与加密强度标注、自动化加密测试。

1.  全新一代代码虚拟机
    
    -   抗AI分析,抗着色追踪分析
    -   比VMProtect 代码虚拟机强度高，同数量代码膨胀尺度下，比VMProtect代码虚拟机强度高很多
    -   支持指令集保护等级标注，可以被保护函数不同区域以不同等级，比如遇到循环体直接降级到原生运行，但是不退出代码虚拟机保持原生性能
    -   支持虚拟机直Call,如果被调用函数也纳入了虚拟机保护，那么虚拟机调用这个函数可以不退出虚拟机，让子Call的代码继续在虚拟机内执行，避免目标Call在入口处被Hook
    -   全平台支持异常捕获和传递
    -   支持导出离线符号映射文件，将线上崩溃日志精确回溯至原函数与位置，不再因加壳变“黑盒”。
    -   (用AI分析对比的话说：ZProtect 当前的默认能力组合已经明显高于 VMP 3.9.6 Ultra 的实际抗分析门槛)
2.  全x64平台支持
    
## 支持平台清单

    -   支持 Windows x64/windows Arm64
    -   支持 Linux Elf64
    -   支持 MacOS x64/MacOS Arm64/MacOS FAT(x64/arm64)
    -   支持 安卓so
    -   不支持32位平台(各大系统都开始淘汰32位，因此不想花精力维护)
3.  全新的保护架构,按需编译,所有保护功能都是模块化设计,可以很方便定制比如接入加密狗等
    
4.  完整授权系统，水印功能
    
5.  支持SDK
    
## MCP接口与自动化

6.  完整的mcp接口支持,mcp内置代码分析功能,可以让大模型借助这些工具(比如虚拟追踪工具)更好的保护软件,优化性能(比如标记热点和加密强度，加密范围),自动化加密测试等
    

* * *

好的代码虚拟机必须要不怕分析(二期提升强度的规划已经做好方案,但是目前没有必要实施),欢迎有兴趣的进行分析研究反馈,好进一步提升代码虚拟机强度,如果遇到崩溃,无法加密请随时反馈.

## 附件

- [ZProtect Demo 2.0.0.part09.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/3aafb34d2377e5c2.rar) （2.17MB，1次下载）
- [ZProtect Demo 2.0.0.part08.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/4cb3ffa61c39cd44.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part07.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/5da1b198f3cab47c.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part06.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/ecb442647efbdea7.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part05.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/14270779610a50d3.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part04.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/52b24a348e878943.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part03.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/0cb8d39d858c6aef.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part02.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/09666932803ca0a0.rar) （2.80MB，0次下载）
- [ZProtect Demo 2.0.0.part01.rar](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/7494855860efc5e1.rar) （2.80MB，0次下载）
