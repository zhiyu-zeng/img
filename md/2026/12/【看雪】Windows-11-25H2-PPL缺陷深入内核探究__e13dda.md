---
title: 【看雪】Windows 11 25H2 PPL缺陷深入内核探究
source: https://bbs.kanxue.com/thread-293981.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-22T17:05:08+08:00
trace_id: 070017b8-3a60-4bc3-8289-a64c31c4fbdb
content_hash: 625c5eff21508ae67c6119c0a59ffc02becec2bedf6153fa2f6f87b22eec2fa7
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·二进制漏洞
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43e75244-d011-819e-a4ab-defa4c95a2f6
ioc: null
---

故事起源于，非PPL进程的System Informer竟然可以挂起PPL进程，可以看到，DefenderSessionHelper.exe是PPL进程被挂起  
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6439726a26fdcac5.webp)

System Informer进程是非PPL进程，且未开启UAC  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9eed21f20f3dfbff.webp)

这就很有意思了，普通进程竟然可以挂起PPL进程，我盲猜，要么借助System Informer中的内核能力，要么这里存在某种漏洞

下面开始我们的探索旅程，本文观看顺序，直接看第4节的静态逆向和动态调试，碰到不懂的原理和代码，再看背景知识1和背景知识2

## 0x2 背景知识1 - 原理层面

PPL，全称Protected Process Light，轻量级保护进程

PP，全称Protected Process，保护进程

微软首次引入PP这个概念是在Windows Vista中，随后在Windows 8.1中又引入了 PPL 的概念。

在 PP 概念出现之前，也就是 Windows Vista 之前，那时的Windows安全体系判断一个进程能否访问某个资源主要由三部分组成（这个资源可以是进程、线程、文件、注册表，等等）：

1.  这个进程属于哪个用户（SYSTEM、Service Account、Administrator、Standard User、Anonymous User），是否拥有某些特权，比如SeDebugPrivilege
2.  这个进程属于哪个组，为方便分配权限，将一类用户的权限分配给一个组
3.  被访问资源的 ACL，ACL 中的每一项 ACE 写明了谁可以访问它的哪部分资源，谁不可以访问它的哪部分资源，注意一旦碰到 deny 的 ACE，则直接拒绝访问，不再看后续 ACE，但碰到 allow 的 ACE，则会继续遍历，最终拥有的权限是所有 allow ACE 的相加

这里就存在一个bug，SeDebugPrivilege 权限可以绕过任何资源的 ACL，也就是可以访问任何资源

管理员权限的用户默认有这个权限，但没启用这个权限，可以通过OpenProcessToken + AdjustTokenPrivileges来启用

也就是说，管理员权限的用户其实可以访问任何资源，这是很危险的，所以微软在 Windows Vista 中引入 PP，以及在后面的 Windows 8.1 中引入了 PPL

PP（保护进程）和 PPL（轻量级保护进程）相比上面提到的用户、组、ACL是另外一个维度，用于识别进程身份，确保即使攻击者拥有管理员权限，也不能访问特定资源，主要由 2 部分组成：保护类型和签名者

保护类型分为 3 种，从低到高依次是：

1.  None：进程没有被保护
2.  PPL(Protected Process Light)：进程运行在有限保护下，允许更低级别进程有限的访问（也就是允许 None 类型进程有限的访问）
3.  PP(Protected Process)：进程运行在完整保护下，不允许更低级别进程的访问（也就是不允许 None 类型和 PPL 类型进程的访问）

PP和PPL均包括9种不同的签名者，也可以理解为9种不同的子级别，分别是：

```python
0. None
1. Authenticode
2. CodeGen
3. LSA
4. Antimalware
5. Windows
6. WinTCB
7. WinSystem
8. App
```

他们之间的基本访问规则是，高级别可以访问低级别，但具体实现不是那么简单，会更复杂，见下一节代码层面

## 0x3 背景知识2 - 代码层面

上面提到了，Windows Vista之前，拥有SeDebugPrivilege权限可以无视任何资源的ACL，直接访问，那落到代码层面，是如何实现的呢？

在Windows内核中，一个资源（进程、线程等）访问另一个资源（进程、线程等），进行权限校验时，会用到一个叫ACCESS_STATE的结构体，它是一个用于描述访问状态的结构体，其中RemainingDesiredAccess是ACCESS_STATE的成员，用于表示尚未分配给调用方的权限，PreviouslyGrantedAccess也是ACCESS_STATE的成员，用于表示已经分配给调用方的权限，当启用SeDebugPrivilege时，PreviouslyGrantedAccess会被授予PROCESS_ALL_ACCESS权限，这是最高访问权限，然后RemainingDesiredAccess会被置0，表示没有尚未分配给调用方的权限，后续函数检查时发现没有尚未分配给调用的权限需要检查，从而跳过DACL等检查

Windows Vista开始逐步引入PP和PPL，内核在进行权限校验时，除了ACL检查，还要增加一步PPL检查，这里会用到RtlProtectedAccess，它本质是一个\_RTL_PROTECTED_ACCESS类型的结构体数组，包含9个成员，对应Singer的9个级别，原型如下

```python
// 结构体共12字节，每个成员4字节，偏移分别从0，4，8开始
typedef struct _RTL_PROTECTED_ACCESS {
    ULONG DominateMask;        // 这个成员表示，目标进程signer能压制哪些请求进程的signer
    ULONG DeniedProcessAccess; // 这个成员表示，不允许请求进程使用的权限
    ULONG DeniedThreadAccess;  // 这个成员表示，不允许请求线程使用的权限
} RTL_PROTECTED_ACCESS, *PRTL_PROTECTED_ACCESS;

// 内核中的静态只读表声明，有时会有RtlProtectedAccess2，它只是
// RtlProtectedAccess的拷贝
static const RTL_PROTECTED_ACCESS RtlProtectedAccess[9];
static const RTL_PROTECTED_ACCESS RtlProtectedAccess2[9];
```

内核查表时，使用\_EPROCESS.Protection中的高4位Signer作为RtlProtectedAccess\[Signer\]的数组下标，\_EPROCESS大家都了解，我就不多说，其中成员Protection的类型是\_PS_PROTECTION，原型如下

```python
typedef union _PS_PROTECTION {
    UCHAR Level;
    struct {
        UCHAR Type   : 3; // 0=None, 1=ProtectedLight(PPL), 2=Protected(PP)
        UCHAR Audit  : 1;
        UCHAR Signer : 4; // 0~8，直接用作 RtlProtectedAccess[] 的索引
    };
} PS_PROTECTION, *PPS_PROTECTION;
```

这是大小为1字节的联合体，要么是1字节的UCHAR，要么是1字节的匿名结构体，当作为匿名结构体时被拆成3部分，3个二进制位的Type，1个二进制位的Audit，4个  
二进制位的Singer，4个二进制位正好涵盖数字0-8，对应9种signer，有的人可能会有疑问，Type中的3种类型用2个二级制位就够用了，为什么是3个，答案是微软为了对齐考虑以及未来可能扩展其他保护类型，看到这里，应该有一个想法，微软未来可能继续扩展PP、PPL，当作为1字节UCHAR时，最低的3位是Type，然后1位是Audit，高4位是Singer，所以常称为“\_EPROCESS.Protection中的高4位Signer”

在Windows里，一个进程权限值（ACCESS_MASK）是一个32位无符号整数，可以把它想象成一排32个独立的开关，每一个二进制位（Bit 0 ~ Bit 31）专门代表一种权限，举个例子：0x000FC7FF

高 16 位

```python
高 16 位：0x000F（对应 Bit 16 ~ Bit 31，通常表示内核对象通用权限）
位号 : 23 22 21 20 | 19 18 17 16
十六 :      0      |      F
二进 :  0  0  0  0 |  1  1  1  1

Bit 20 (0x00100000) = 0 → 放行 SYNCHRONIZE（允许等待进程退出，例如 WaitForSingleObject）
Bit 19 (0x00080000) = 1 → 禁止 WRITE_OWNER（修改所有者）
Bit 18 (0x00040000) = 1 → 禁止 WRITE_DAC（修改 ACL 权限列表）
Bit 17 (0x00020000) = 1 → 禁止 READ_CONTROL（读取安全描述符）
Bit 16 (0x00010000) = 1 → 禁止 DELETE（删除对象）

高16位中，Bit 21到Bit 31是保留权限
```

低 16 位

```python
低 16 位：0xC7FF（对应 Bit 0 ~ Bit 15，进程特定权限）
十六进制:       C               7               F               F
二进制值:  1  1  0  0  |   0  1  1  1  |   1  1  1  1  |   1  1  1  1
位号 Bit: 15 14 13 12  |  11 10  9  8  |   7  6  5  4  |   3  2  1  0

Bit 15 (0x8000) = 1（未使用位，禁止）
Bit 14 (0x4000) = 1（未使用位，禁止）
Bit 13 (0x2000) = 0 → 放行 PROCESS_SET_LIMITED_INFORMATION
Bit 12 (0x1000) = 0 → 放行 PROCESS_QUERY_LIMITED_INFORMATION
Bit 11 (0x0800) = 0 → 放行 PROCESS_SUSPEND_RESUME
Bit 10 (0x0400) = 1 → 禁止 PROCESS_QUERY_INFORMATION
Bit 9  (0x0200) = 1 → 禁止 PROCESS_SET_INFORMATION
Bit 8  (0x0100) = 1 → 禁止 PROCESS_SET_QUOTA
Bit 7  (0x0080) = 1 → 禁止 PROCESS_CREATE_PROCESS
Bit 6  (0x0040) = 1 → 禁止 PROCESS_DUP_HANDLE
Bit 5  (0x0020) = 1 → 禁止 PROCESS_VM_WRITE
Bit 4  (0x0010) = 1 → 禁止 PROCESS_VM_READ
Bit 3  (0x0008) = 1 → 禁止 PROCESS_VM_OPERATION
Bit 2  (0x0004) = 1 → 禁止 PROCESS_SET_SESSIONID
Bit 1  (0x0002) = 1 → 禁止 PROCESS_CREATE_THREAD
Bit 0  (0x0001) = 1 → 禁止 PROCESS_TERMINATE
```

可以看到，每一个位的值，就是那个二进制位为1时，对应的16进制值，表示禁止对应的权限

下面是我总结的，每个signer的DominateMask、DeniedProcessAccess、DeniedThreadAccess

上面那个例子 0x000FC7FF 就对应下面 【4】Lsa 中的 DeniedProcessAccess：0x000FC7FF

对照上面权限位后，发现正好放行 4 项权限：SYNCHRONIZE、PROCESS_SUSPEND_RESUME (0x0800)、PROCESS_QUERY_LIMITED_INFORMATION (0x1000)、PROCESS_SET_LIMITED_INFORMATION (0x2000)。这正是能够挂起EDR的根源

```python
【0】None
DominateMask：0x00000000                         // 不能支配任何受保护进程
DeniedProcessAccess：0x00000000
DeniedThreadAccess：0x00000000

【1】Authenticode（第三方 DRM / Authenticode 签名）
DominateMask：0x00000002 -> 0 0000 0010          // 仅能支配同级 Authenticode(1) 进程，无法支配 App、安全进程或任何系统组件
DeniedProcessAccess：0x000FC7FE                  // 对照上面权限位，可以发现放行了 5 项：SYNCHRONIZE、PROCESS_TERMINATE (0x0001)、PROCESS_SUSPEND_RESUME (0x0800)、PROCESS_QUERY_LIMITED_INFORMATION (0x1000)、PROCESS_SET_LIMITED_INFORMATION (0x2000)
DeniedThreadAccess：0x000FE3FD                   // 放行 5 项：SYNCHRONIZE、THREAD_SUSPEND_RESUME (0x0002)、THREAD_SET_LIMITED_INFORMATION (0x0400)、THREAD_QUERY_LIMITED_INFORMATION (0x0800)、THREAD_RESUME (0x1000)。

【2】CodeGen（代码生成 / .NET JIT 编译服务）
DominateMask：0x00000004 -> 0 0000 0100          // 仅能支配同级 CodeGen(2)，与 Authenticode(1) 彼此隔离
DeniedProcessAccess：0x000FC7FE                  // 与 Authenticode 完全一致
DeniedThreadAccess：0x000FE3FD                   // 与 Authenticode 完全一致

【3】Antimalware（反恶意软件 / EDR / AV）
DominateMask：0x00000108 -> 1 0000 1000          // 可支配：Antimalware(3)（同级杀软组件协作）与 App(8)（扫描受保护的商店应用），不能支配 Lsa(4)，也不能支配 Authenticode(1)、CodeGen(2) 或更高系统组件
DeniedProcessAccess：0x000FC7FF                  // 放行 4 项：SYNCHRONIZE、PROCESS_SUSPEND_RESUME (0x0800)、PROCESS_QUERY_LIMITED_INFORMATION (0x1000)、PROCESS_SET_LIMITED_INFORMATION (0x2000)。这正是 PPLDetention 能够挂起和拖慢 EDR 的根源。
DeniedThreadAccess：0x000FE3FF                   // 放行 4 项：SYNCHRONIZE、THREAD_SET_LIMITED_INFORMATION (0x0400)、THREAD_QUERY_LIMITED_INFORMATION (0x0800)、THREAD_RESUME (0x1000)

【4】Lsa（本地安全机构子系统）
DominateMask：0x00000110 -> 1 0001 0000          // 可支配：Lsa(4) 与 App(8)，不能支配antimalware和低级别signer
DeniedProcessAccess：0x000FC7FF                  // 与 Antimalware 完全一致
DeniedThreadAccess：0x000FE3FF                   // 与 Antimalware 完全一致

【5】Windows（微软 Windows 组件）
DominateMask：0x0000013E -> 1 0011 1110          // 向下通吃所有非核心级 Signer：可支配 Windows(5)、Lsa(4)、Antimalware(3)、CodeGen(2)、Authenticode(1)、App(8)
DeniedProcessAccess：0x000FC7FE                  // 注意这里反而比 Antimalware/Lsa 多放行了 PROCESS_TERMINATE (0x0001)，但是目标进程可能会设置其他策略或父进程检查，内核还会有额外限制）
DeniedThreadAccess：0x000FE3FD

【6】WinTcb（Windows 可信计算基）
DominateMask：0x0000017E -> 1 0111 1110          // 支配除 WinSystem(7) 以外的全部 7 个受保护 Signer（WinTcb 自身及其下所有级别）。正因 csrss.exe 和 services.exe 拥有 0x17E 的支配权，它们才能管理、查询或配合系统调试绝大多数 PPL 进程。
DeniedProcessAccess：0x000FC7FF                  // 依然放行 PROCESS_SUSPEND_RESUME、PROCESS_QUERY_LIMITED_INFORMATION、PROCESS_SET_LIMITED_INFORMATION、SYNCHRONIZE
DeniedThreadAccess：0x000FE3FF                   // 放行 THREAD_SUSPEND_RESUME (0x0002)、THREAD_SET/QUERY_LIMITED_INFORMATION、THREAD_RESUME、SYNCHRONIZE

【7】WinSystem（内核级系统进程）
DominateMask：0x000001FE -> 1 1111 1110          // 最高支配位图，可支配包括 WinSystem 自身在内的全部 8 个受保护 Signer
DeniedProcessAccess：0x000FEFFF                  // 放行SYNCHRONIZE (0x00100000) 和 PROCESS_QUERY_LIMITED_INFORMATION (0x1000)，挂起和设置受限信息也不允许，毕竟挂起 PID 4 的 System 进程会直接导致系统崩溃）
DeniedThreadAccess：0x000FF7FF                   // 放行SYNCHRONIZE (0x00100000) 和 THREAD_QUERY_LIMITED_INFORMATION (0x0800)

【8】App（微软商店受保护应用）
DominateMask：0x00000000 -> 0 0000 0000          // 连同级别的app也不能支配，只能支配自己
DeniedProcessAccess：0x000FC6FE                  // 放行权限，在 0x000FC7FE 级别的基础上，增加了PROCESS_SET_QUOTA (0x0100)
DeniedThreadAccess：0x000FE3FD                   // 放行 THREAD_SUSPEND_RESUME、THREAD_SET/QUERY_LIMITED_INFORMATION、THREAD_RESUME、SYNCHRONIZE
```

## 0x4 静态逆向和动态调试

在进行实操验证之前，先翻阅下微软的官方文档，下面这篇文章提到了一个关键信息，对于保护进程，哪些操作是允许的，哪些操作是不允许的，可以看到，对于保护进程，不允许的操作中并没有

```python
PROCESS_SUSPEND_RESUME
PROCESS_QUERY_LIMITED_INFORMATION
PROCESS_TERMINATE
SYNCHRONIZE
```

https://learn.microsoft.com/en-us/windows/win32/procthread/process-security-and-access-rights

实验环境

```python
Debugger: Windows 11 26H2
虚拟化：VMWare Workstation Pro
Debuggee: Windows 11 25H2
静态反汇编：IDA Pro 9.5
动态调试：Windbg 1.2612.1001.0
```

我们都知道 OpenProcess 在用户态的调用，从上层到底层依次是：OpenProcess(Kernel32.dll) -> OpenProcess(KernelBase.dll) -> NtOpenProcess(Ntdll.dll)，这个 NtOpenProcess本质是一个 syscall，用于进入内核，进入内核后会有一个同名的 API，也叫NtOpenProcess，我们就从它开始

将虚拟机 Windows 11 25H2 中的 ntoskrnl.exe拷贝到宿主机，IDA Pro 载入它，在 Functions 中搜索NtOpenProcess，进入这个函数  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/59c1207790ee2eb1.webp)

可以看到，里面调用了PsOpenProcess，PsOpenProcess的原型如下

```python
NTSTATUS PsOpenProcess(
    PHANDLE            ProcessHandle,    // a1: [out] 接收打开的进程句柄
    ACCESS_MASK        DesiredAccess,    // a2: [in]  请求的访问权限（如 PROCESS_ALL_ACCESS）
    POBJECT_ATTRIBUTES ObjectAttributes, // a3: [in]  对象属性（主要用 Attributes 和 ObjectName）
    PCLIENT_ID         ClientId,         // a4: [in]  目标进程的 PID / TID
    KPROCESSOR_MODE    PreviousMode,     // a5: [in]  调用者模式（0=KernelMode, 1=UserMode），用于参数探测
    KPROCESSOR_MODE    AccessMode        // a6: [in]  权限检查和句柄创建时使用的访问模式
);
```

先给出最终调用链如下，这个调用链是后面在WinDbg中下断点后会查到的，你也可以像我一样，先在IDA Pro中跟一遍

```python
NtOpenProcess -> PsOpenProcess -> ObOpenObjectByPointer -> ObpCreateHandle -> ObpIncrementHandleCountEx -> PspProcessOpen ->
PsTestProtectedProcessIncompatibility -> RtlTestProtectedAccess
```

ACL校验发生在对象管理器的常规访问检查阶段（ObOpenObjectByPointer -> CreateHandle）

PPL校验发生在靠后的阶段（PspProcessOpen ->  
PsTestProtectedProcessIncompatibility -> RtlTestProtectedAccess）

本篇文章是探究PPL缺陷，所以先不去细究ACL校验阶段，重点看PPL校验阶段，先看下PspProcessOpen的反汇编伪代码

```python
__int64 __fastcall PspProcessOpen(
        int OpenReason,
        char AccessMode,
        __int64 TargetProcess,
        __int64 Object,
        int *GrantedAccess)
{
  char IsParentProcess; // al
  unsigned int v9; // r10d
  int *v10; // rbx
  __int64 v11; // rcx
  __int64 v12; // rdx
  int v14; // edx
  int v15; // [rsp+48h] [rbp+20h] BYREF

  v15 = 0;
  Feature_ID51912085__private_IsEnabledPreCheck(a1: OpenReason);
  IsParentProcess = PspIsParentProcess(a1: TargetProcess, a2: Object);
  v10 = GrantedAccess;
  v11 = v9 & 0xFFFFFFFE;
  if ( IsParentProcess == 0 )
    v11 = v9;
  if ( ((unsigned int)v11 & *GrantedAccess) == 0 ||
     (LOBYTE(v11) = AccessMode, (unsigned __int8)PsTestProtectedProcessIncompatibility(a1: v11, a2: TargetProcess, a3: Object) == 0) )
  {
    if ( (unsigned int)Feature_OutsideInProtection__private_IsEnabledDeviceUsageNoInline() != 0 )
    {
      LOBYTE(v12) = AccessMode;
      if ( (int)SeComputeMandatoryDeniedAccess(a1: Object, a2: v12, a3: (unsigned int)*v10, a4: &v15) < 0
        || (*v10 & v15) != 0 )
      {
        if ( PspBreakOnDeniedProcessOpen != 0 )
          __debugbreak();
        return 3221225920LL;
      }
    }
    if ( *(_QWORD *)(Object + 1600) == 0
      || *(_QWORD *)(TargetProcess + 1600) != 0
      || AccessMode == 0
      || (~DWORD2(xmmword_140F06560) & *v10) == 0 )
    {
      v14 = *v10;
      if ( (*v10 & 1) == 0 || AccessMode != 1 || (*(_DWORD *)(Object + 1532) & 0x8000000) == 0 )
      {
        if ( (*v10 & 0x28) == 40 || (*v10 & 0x400) != 0 )
        {
          v14 |= 0x1000u;
          *v10 = v14;
        }
        if ( (v14 & 0x200) != 0 )
          *v10 = v14 | 0x2000;
        return 0;
      }
    }
  }
  return 3221225506LL;
}
```

阅读反汇编伪代码，可以发现下面这条关键语句

```python
if ( ((unsigned int)v11 & *GrantedAccess) == 0 ||
     (LOBYTE(v11) = AccessMode, (unsigned __int8)PsTestProtectedProcessIncompatibility(a1: v11, a2: TargetProcess, a3: Object) == 0) )
```

如果 ((unsigned int)v11 & \*GrantedAccess) == 0 返回True的话，则不会执行 PsTestProtectedProcessIncompatibility 检查，也就跳过了对PPL后续的检查

这也是漏洞的真正成因，正常情况下，一个普通进程尝试以挂起权限打开PPL进程，一定会被 PsTestProtectedProcessIncompatibility 拦截，但是它左边的语句返回True，造成了短路，最终绕过后面的检查

那 ((unsigned int)v11 & \*GrantedAccess) == 0 这条语句背后的含义是什么呢

通过按位与（&）检测有没有“撞上黑名单”，C语言中的按位与运算 & 会把两个 32 位整数的每一位单独对齐比较，只有两个都是 1 时结果才是 1，其余全为 0

```python
申请(1) & 黑名单(1) = 1 → 违规！ 你申请的权限正好在黑名单里。
申请(1) & 黑名单(0) = 0 → 合法！ 你申请了，但黑名单没禁止它。
申请(0) & 黑名单(1) = 0 → 合法！ 黑名单虽然禁止了，但你根本没申请它。
申请(0) & 黑名单(0) = 0 → 合法！ 都没开启。
```

因此，(\*GrantedAccess & DeniedMask) == 0 翻译成大白话就是：“你申请的所有权限，跟黑名单没有任何一位重叠（全都没撞上）。”

下面使用WinDbg验证一下，为排除EDR内核回调的干扰，这里使用绕过UAC的进程去挂起一个PPL进程，看一下，执行到上述那条语句时，申请的权限，目标进程的权限，是否符合我们上面的分析

demo如下

```python
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>

// 启用 SeDebugPrivilege，确保先过掉传统 DACL，直奔 PPL 检查
BOOL EnableDebugPrivilege() {
    HANDLE hToken;
    TOKEN_PRIVILEGES tp = { 0 };
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &hToken))
        return FALSE;
    if (!LookupPrivilegeValue(NULL, SE_DEBUG_NAME, &tp.Privileges[0].Luid)) {
        CloseHandle(hToken);
        return FALSE;
    }
    tp.PrivilegeCount = 1;
    tp.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
    BOOL ok = AdjustTokenPrivileges(hToken, FALSE, &tp, sizeof(tp), NULL, NULL);
    CloseHandle(hToken);
    return ok && (GetLastError() == ERROR_SUCCESS);
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        printf("Usage: ppl_test.exe <Target_PPL_PID>\n");
        return 1;
    }
    DWORD targetPid = (DWORD)strtoul(argv[1], NULL, 10);
    printf("[*] My PID: %lu | EnableDebugPrivilege: %d\n", GetCurrentProcessId(), EnableDebugPrivilege());
    printf("[*] Target PID: %lu\n", targetPid);

    printf("[*] Press ENTER to call OpenProcess(PROCESS_SUSPEND_RESUME)...\n");
    getchar(); // 停在这里，等待宿主机 WinDbg 下好进程级断点！

    // 实验 1：申请 PROCESS_SUSPEND_RESUME (0x0800)
    HANDLE h1 = OpenProcess(PROCESS_SUSPEND_RESUME, FALSE, targetPid);
    printf("[+] PROCESS_SUSPEND_RESUME -> Handle: %p | LastError: %lu\n", h1, GetLastError());
    if (h1) CloseHandle(h1);

    printf("[*] Press ENTER to call OpenProcess(PROCESS_ALL_ACCESS) for comparison...\n");
    getchar(); // 第二次暂停，用于做失败路径对比实验

    // 实验 2：申请 PROCESS_ALL_ACCESS (0x1FFFFF)
    HANDLE h2 = OpenProcess(PROCESS_ALL_ACCESS, FALSE, targetPid);
    printf("[-] PROCESS_ALL_ACCESS     -> Handle: %p | LastError: %lu\n", h2, GetLastError());
    if (h2) CloseHandle(h2);

    return 0;
}
```

配置好环境后，我们以挂起PPL进程services.exe为例，SuspendPPL.exe执行到首次ENTER处，在WinDbg中Break虚拟机

我们先验证下上面提到的每个signer的DominateMask、DeniedProcessAccess、DeniedThreadAccess，没问题，和之前提到的一致  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bff52c003dc44ed9.webp)

查看要过滤的目标进程地址

```python
!process 0 0 SuspendPPL.exe
!process 0 0 services.exe
```

设置好3个断点

```python
bp /p <SuspendPPL.exe_EPROCESS> nt!PspProcessOpen
bp /p <SuspendPPL.exe_EPROCESS> nt+0xAE367C
bp /p <SuspendPPL.exe_EPROCESS> nt!PsTestProtectedProcessIncompatibility
```

恢复虚拟机后，SuspendPPL.exe控制台中输入Enter，系统断在断点0处，可以看到此时的调用链符合上面提到的，而且此时的第3个参数和第4个参数分别是SuspendPPL.exe和services.exe，符合PspProcessOpen的原型

```python
NTSTATUS PspProcessOpen(
    _In_ OB_OPEN_REASON OpenReason,
    _In_ KPROCESSOR_MODE AccessMode,
    _In_opt_ PEPROCESS Process,         // 调用方进程
    _In_ PVOID Object,                  // 目标进程
    _Inout_ PACCESS_MASK GrantedAccess, // 申请的访问权限掩码
    _In_ ULONG HandleCount
);
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/50f5761496a346f0.webp)

可以看到目标进程申请的权限是00000800，对应权限 PROCESS_SUSPEND_RESUME，而且反汇编代码也和IDA Pro中一致  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8d59cbc7fc0ed382.webp)

继续走，断在断点1处，可以看到目标进程的权限就是fc7ff，正好符合上述提到的权限，并且表达式 ((unsigned int)v11 & \*GrantedAccess) == 0 的值也为0  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3beafa2322381d06.webp)

继续走，进入SuspendPPL.exe中的第2个Enter，可以看到表达式的值不为0
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bbe53df34358cba4.webp)
