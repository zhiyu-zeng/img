---
title: 【看雪】syscall地狱之门-无需api调用函数
source: https://bbs.kanxue.com/thread-294123.htm
source_host: bbs.kanxue.com
clip_date: 2027-01-02T19:16:02+08:00
trace_id: e374d1ff-7885-4a1a-96d3-f05329dd9a82
content_hash: 910033e99be3298e76f8d0887ef69e62b9a633c5b883887cb693370f50e27396
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 7
  succeeded: 7
  failed_urls: []
notion_page_id: 44975244-d011-8170-b8d3-dbf8365e2ff4
ioc: null
---

“Syscall 地狱之门”是一种用于绕过杀毒软件或 EDR（终端检测与响应）用户态钩子的 Windows 系统调用技术。它的核心思路是：不通过常规的 Win32 API 或已被钩住的 ntdll.dll 函数入口，而是动态提取系统调用号（SSN），自己直接执行 syscall 指令进入内核。这是ai介绍。  
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/ea98dd0dbf7576ca.webp)  
之前我们知道了通过PEB进而实现无需希望api进而调用函数，今天又给大家带来了一个比较有意思的方法调用函数。应用程序的动作最后都会交给内核来做，而syscall就是一个进入内核指令，SSN是他调用的序号。两者可以放在一起理解，但不能混为一谈：PEB 和导出表解析负责“找到函数”，系统调用机制负责“跨越用户态与内核态的边界”。  
应用程序调用 OpenProcess  
↓  
Kernel32 / KernelBase 中的 Win32 接口实现  
↓  
ntdll!NtOpenProcess  
↓  
系统调用入口  
↓  
内核执行参数校验、访问检查和句柄创建  
↓  
结果返回用户态

## 逆向分析

今天我们测试的例子是OpenProcess。  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/79fcf5b0d987bb3a.webp)
  
可以看到其汇编，最终会调用NtOpenProcess.  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/382a368931a08165.webp)
  
而NtOpenProcess中会赋值SSN为0x26，有两条途径选择，一个是syscall一个是int 2E，但是普遍上是使用syscall。  
竟然知道了其流程，那么就很好写了。  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/5ab55e677995c557.webp)
  
简单写他的汇编代码。  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/aaab3ddef8db6068.webp)
  
这是OpenProcess在knelbase.dll中的调用过程，其实也可以通过汇编写，但是伪代码能够更加清晰一些。

## 代码还原

typedef struct \_OBJECT_ATTRIBUTES  
{  
ULONG Length;  
HANDLE RootDirectory;  
char\* ObjectName;  
ULONG Attributes;  
PVOID SecurityDescriptor;  
PVOID SecurityQualityOfService;  
}\*POBJECT_ATTRIBUTES;  
typedef struct \_CLIENT_ID // sizeof=0x10  
{  
HANDLE UniqueProcess; // XREF: GetProcessVersion+A3/w  
// ProcessIdToHandle+32/w  
HANDLE UniqueThread; // XREF: GetProcessVersion+81/w // ProcessIdToHandle+3A/w  
}\*PCLIENT_ID;

extern "C" NTSTATUS \__stdcall asm_openprocess(PHANDLE ProcessHandle,  
ACCESS_MASK DesiredAccess,  
POBJECT_ATTRIBUTES ObjectAttributes,  
PCLIENT_ID ClientId);  
通过IDA对其重新定义一个结构。  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/07434492a50a085e.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/d41db1632d9053e4.webp)
  
  
用syscall的方法获取到了hprocess，这过程中没有调用任何一个api函数。最后使用ReadProcessMemory进行验证，可见我们的代码是没问题的。  
这是一个比较有意思的方法，发出来记录一下学习过程。

[#调试逆向](https://bbs.kanxue.com/forum-4-1-1.htm) [#系统底层](https://bbs.kanxue.com/forum-4-1-2.htm) [#软件保护](https://bbs.kanxue.com/forum-4-1-3.htm) [#病毒木马](https://bbs.kanxue.com/forum-4-1-6.htm)
