---
title: 【看雪】ntsd的detach原理
source: https://bbs.kanxue.com/thread-293778.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-05T15:20:24+08:00
trace_id: 750ad9f1-00d1-443b-bdd7-cb83e69f6677
content_hash: b2563c6ba204b9eb45cdb8abe30d2f7b78d0b211763768927f0cb7c219da1b30
status: synced
tags:
  - 看雪
  - 反调试
  - Windows逆向
series: null
feed_source: 看雪·逆向工程
ai_summary: ntsd/windbg 的 detach 与 qd 最终都调用 `ntdll.ZwRemoveProcessDebug`，解除调试后目标进程独立运行，可据此给 OD 补上该功能。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42d75244-d011-817c-854c-c431c8658293
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> ntsd/windbg 的 detach 与 qd 最终都调用 `ntdll.ZwRemoveProcessDebug`，解除调试后目标进程独立运行，可据此给 OD 补上该功能。
> 
> - **命令入口：** ntsd.exe 本身不处理命令，实际调用 dbgeng.dll；命令字符串经栈传入后由其分发。
> - **命令判定：** dbgeng 内先与 "detach" 比较（长度 7），不匹配再比 "kill"（长度 5），命中则跳入统一处理函数，返回 0 时打印 unload module 信息，返回 `80004001` 时提示系统不支持。
> - **关键实现：** 深层函数以 `[esi+28]` 调试对象句柄和进程句柄为参数调用 `ZwRemoveProcessDebug`，随后 `CloseHandle` 关闭进程句柄；步过该调用后记事本即脱离调试。
> - **句柄前置：** 函数先校验句柄有效性与全局调试函数指针，句柄为空时直接返回 `8000FFFF`。
> - **函数原型：** `void ZwRemoveProcessDebug(HANDLE hProcess, HANDLE hDebugObject);` 两参数分别为进程句柄与调试对象句柄，OD 句柄列表中可同时观察到二者。

hcper@2012.3.21

系统的ntsd或者windbg的“.detach”，“qd”命令是OD所没有的，这点我认为是OD的缺点！

能够做到来无影去无踪，那是多高的境界啊，就像高级黑客一样。

所以，如果我们能够知道detach的原理，就可以自己PEDIY一下OD，让它支持这个功能。

为了搞清楚其中原理，我用OD调试系统中的ntsd.exe，参数为notepad.exe。

并用一些简单的命令测试了一下，ntsd.exe到底调用的哪个模块，结果显示调用了dbgeng.dll。

010052B4 jnz short 010052CE  
010052B6 mov eax, dword ptr \[10092B8\]  
010052BB mov ecx, dword ptr \[eax\]  
010052BD push esi  
010052BE lea edx, dword ptr \[ebp-100C\]  
010052C4 push edx  
010052C5 push 1  
010052C7 push eax  
010052C8 call dword ptr \[ecx+108\];dbgeng.6D94ECEA  
010052CE cmp dword ptr \[10092C8\], edi

EIP=010052C8时的堆栈如下：

0006EF14 002D4E40  
0006EF18 00000001  
0006EF1C 0006EF30 ASCII ".detach" 这里可以看到所输入的命令  
0006EF20 00000002  
  
因为步过call后命令就处理了，所以估计在dbgeng.dll里面处理命令。

## 在 dbgeng 中定位命令字符串

重运行，步入dbgeng.6D94ECEA，在该模块搜索字符串参考，并在参考中搜索"detach"字符串，

6D984492 mov edi, 6D932D5C; detach  
6D984497 mov esi, ebx  
6D984499 pop ecx  
6D98449A xor eax, eax  
6D98449C repe cmps byte ptr es:\[edi\], byte ptr>  
6D98449E jnz short 6D9844A3;是detach命令就往下走，否则跳走  
6D9844A0 inc eax  
6D9844A1 jmp short 6D9844B3;再跳  
6D9844A3 push 5  
6D9844A5 mov edi, 6D932D54; kill  
6D9844AA mov esi, ebx  
6D9844AC pop ecx  
6D9844AD xor eax, eax  
6D9844AF repe cmps byte ptr es:\[edi\], byte ptr>  
6D9844B1 jnz short 6D9844FE  
6D9844B3 lea ecx, dword ptr \[ebp-80\]  
6D9844B6 push ecx  
6D9844B7 push eax  
6D9844B8 call 6D98DDBF 处理detach命令，后面就是判断结果了  
6D9844BD test eax, eax  
6D9844BF jnz short 6D9844CC  
6D9844C1 lea eax, dword ptr \[ebp-80\]  
6D9844C4 push eax  
6D9844C5 push 6D9242D4; %s\\nunload module %.\*s at %s  
6D9844CA jmp short 6D9844D9  
6D9844CC cmp eax, 80004001  
6D9844D1 jnz short 6D9844E7  
6D9844D3 push ebx  
6D9844D4 push 6D932D34; the system doesn't support %s\\n  
6D9844D9 call 6D948C9F  
6D9844DE pop ecx  
6D9844DF pop ecx  
6D9844E0 pop edi  
6D9844E1 pop esi  
6D9844E2 pop ebx  
6D9844E3 leave  
6D9844E4 retn 4

多次的粗跟及细跟，

来到如下：

## ZwRemoveProcessDebug 调用点

6D9BDF3F push ebp  
6D9BDF40 mov ebp, esp  
6D9BDF42 push esi  
6D9BDF43 mov esi, dword ptr \[ebp+8\]  
6D9BDF46 push edi  
6D9BDF47 xor edi, edi  
6D9BDF49 cmp dword ptr \[esi+2C\], edi  
6D9BDF4C je short 6D9BDF99  
6D9BDF4E cmp dword ptr \[6DA04098\], edi  
6D9BDF54 je short 6D9BDFA2  
6D9BDF56 cmp dword ptr \[ebp+C\], edi  
6D9BDF59 je short 6D9BDF91  
6D9BDF5B cmp dword ptr \[esi+28\], edi  
6D9BDF5E jnz short 6D9BDF67  
6D9BDF60 mov eax, 8000FFFF  
6D9BDF65 jmp short 6D9BDF93  
6D9BDF67 lea eax, dword ptr \[ebp+C\]  
6D9BDF6A push eax  
6D9BDF6B push dword ptr \[ebp+C\]  
6D9BDF6E call 6D9BDCE4  
6D9BDF73 cmp eax, edi  
6D9BDF75 jnz short 6D9BDF93  
6D9BDF77 cmp dword ptr \[ebp+C\], edi  
6D9BDF7A je short 6D9BDFC3  
6D9BDF7C push dword ptr \[esi+28\] 调试对象句柄  
6D9BDF7F push dword ptr \[ebp+C\] 进程句柄  
6D9BDF82 call dword ptr \[6DA04098\]; ntdll.ZwRemoveProcessDebug 步过这句后记事本就独立了。  
6D9BDF88 push dword ptr \[ebp+C\]  
6D9BDF8B call dword ptr \[<&KERNEL32.CloseHandl>; kernel32.CloseHandle  
6D9BDF91 xor eax, eax  
6D9BDF93 pop edi  
6D9BDF94 pop esi  
6D9BDF95 pop ebp  
6D9BDF96 retn 8

中断在6D9BDF82时

查看OD的句柄列表，可以看到，一个是进程句柄，另一个是调试对象句柄。

## 结论与函数原型

**结果显示，"detach"命令、"qd"命令是通过调用ntdll.ZwRemoveProcessDebug实现的。**

这个函数有两个参数，第一个是进程句柄，第二个是调试对象句柄。

可能的定义如下：

**void ZwRemoveProcessDebug(HANDLEhProcess, HANDLEhDebugObject);**
