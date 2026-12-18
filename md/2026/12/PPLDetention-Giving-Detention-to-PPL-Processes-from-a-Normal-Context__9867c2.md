---
title: "PPLDetention: Giving Detention to PPL Processes from a Normal Context"
source: https://idov31.github.io/posts/ppldetention-ppl-process-detection
source_host: idov31.github.io
clip_date: 2026-12-18T10:40:44+08:00
trace_id: ee020f98-53bd-4cd4-81bf-f1c8e7695a56
content_hash: d9e459dfaf3f023973b0c0b15273383068190c4c5bbd18e988fbbb02d1e1df29
status: synced
tags:
  - Windows逆向
  - 漏洞分析
series: null
feed_source: Ido Veltzman·Windows内核/逆向
ai_summary: 非 PPL 进程只要与目标处于同一用户上下文，就能挂起任意保护级别的 PPL 进程——根因是 `PspProcessOpen` 先做访问掩码检查，通过后便跳过其余校验。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43a75244-d011-8142-9b2a-d37093aa3da0
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 非 PPL 进程只要与目标处于同一用户上下文，就能挂起任意保护级别的 PPL 进程——根因是 `PspProcessOpen` 先做访问掩码检查，通过后便跳过其余校验。
> 
> - **保护模型：** 保护级别由“类型”（None/PPL/PP）与“签名者”两级组成，签名者从 None、App、Authenticode 直到 Antimalware、Windows、WinSystem 共 9 档，高者可以访问低者，反向不行。
> - **校验顺序缺陷：** 内核先调用 `RtlProtectedAccess2` 比对允许访问表，一旦通过就直接跳到句柄创建，操作环检查、`RtlTestProtectedAccess` 以及 TTD 调试兼容性检查全部不执行。
> - **残留权限：** 表中 `PROCESS_TERMINATE` 与 `PROCESS_SUSPEND_RESUME` 对低级别签名者开放；终止权被父子关系检查撤销，挂起/恢复权则保留下来，成为实际可用的原语。
> - **性能降级：** 借助 `PROCESS_SET_LIMITED_INFORMATION` 可让目标进程与线程运行迟缓，虽非完全饿死，但足以导致安全事件聚合滞后、错处理甚至丢事件；线程侧 `THREAD_SET_LIMITED_INFORMATION` 影响较弱。
> - **厂商立场：** 微软 MSRC 回复称 PPL 不属于其服务标准定义下的可服务安全边界，因此不予修复。

28.11.2026

Ido Veltzman

[![GitHub profile](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e7031a20465b0d4a.svg)](https://github.com/Idov31)

Table Of Contents

* * *

*NOTE: This article was published and part of the research I did as part of my job in Cynet Security. You can read the article in [Cynet's article](https://www.cynet.com/security-foundations/attack-techniques/ppldetention-ppl-process-detection/).*

The investigation began with a seemingly ordinary observation: System Informer could suspend PPL-protected processes from a non-PPL context. Given its use of a kernel driver, this initially seemed unsurprising. But it raised a question worth pursuing: was the driver what made this possible, or was there more to the way Windows enforces process protection?

Following that question into the Windows kernel led us to two attack techniques that allow a non-PPL process to suspend PPL-protected processes or severely degrade their performance. For processes responsible for collecting and analyzing security events, these effects matter: suspension stops them from executing, while performance degradation can impair their ability to keep up, potentially causing events to be mishandled or dropped.

In this article, I examine the access checks that make these techniques possible and challenge a critical assumption: that protecting a process from certain forms of tampering also guarantees its ability to keep working.

* * *

## PPL 与保护级别机制

PPL can have different meanings across operating systems, but in the context of Windows, it stands for “Protected Process Light.” Although there is limited official documentation on this topic, Microsoft first introduced the concept of [“Protected Processes”](https://learn.microsoft.com/en-us/windows/win32/procthread/process-security-and-access-rights) in Windows Vista. It later enhanced it in Windows 8.1 by adding a new protective mechanism called “Protection Levels.”

Before this, the protection boundary - i.e., which resources a process could access—was primarily defined by three factors:

-   ▸
    
    User privileges: The context in which the process runs (e.g., SYSTEM, service account, administrator, standard user, or anonymous user).
    
-   ▸
    
    Group privileges: The privileges associated with the groups to which the user belongs.
    
-   ▸
    
    Access Control Lists (ACLs): Rules applied to objects that restrict access to specific users or groups.
    

Protection levels introduced an additional layer that is independent of user identity or access rules, focusing instead on the identity of the process itself. This mechanism was designed to ensure that critical processes cannot be tampered by malicious processes running in the same environment. Process protection is determined by two main components: the protection type and the signer.

There are three protection types:

-   ▸
    
    None: The process is not protected.
    
-   ▸
    
    Protected Process Light (PPL): The process runs with limited protection, allowing restricted access from processes with lower protection levels.
    
-   ▸
    
    Protected Process (PP): The process runs with full protection, disallowing access from processes with lower protection levels.
    

In addition to the protection type, the signer plays a crucial role in determining whether a process can access another, even when both share the same protection type. The available signers are:

-   ▸
    
    None: No signature.
    
-   ▸
    
    App: Reserved for applications downloaded from the Microsoft Store.
    
-   ▸
    
    Authenticode: Standard Authenticode signature.
    
-   ▸
    
    CodeGen: Code generation signature.
    
-   ▸
    
    LSA: Reserved for LSASS.
    
-   ▸
    
    Antimalware: Reserved for endpoint protection, EDR, and antivirus solutions.
    
-   ▸
    
    Windows: Reserved for Windows components.
    
-   ▸
    
    WinTCB: Reserved for core Windows components.
    
-   ▸
    
    WinSystem: Reserved for core Windows components.
    

Each signer is allowed to access processes that have been signed at lower levels. For example, an antimalware-signed application can access processes signed with LSA, Authenticode, App, or None - but not the other way around. A WinTCB-signed process can access all types of processes, while a process with no signature has the least privileges.

In summary, protection levels were introduced to provide an additional security layer for processes running under the same user context. PPL was designed to offer this protection while still allowing limited interaction from processes with lower protection levels or signers. As will be demonstrated later, this design choice is at the root of several security issues associated with PPL.

* * *

To understand how Microsoft protects protected processes, I must examine two sources: Microsoft's official documentation and the Windows kernel (ntoskrnl).

In Microsoft's documentation on process access rights, a section titled [“Protected Processes”](https://learn.microsoft.com/en-us/windows/win32/procthread/process-security-and-access-rights) provides valuable insight into which operations are permitted and restricted. However, some of this information is outdated, as will be demonstrated later in this chapter. Notably, the following access rights are not listed as restricted:

-   ▸
    
    PROCESS_TERMINATE
    
-   ▸
    
    PROCESS_SUSPEND_RESUME
    

This raises an important question: Does this imply that a regular process can terminate a PPL-protected process? To answer this, I must examine the PsOpenProcess function - the kernel routine ultimately invoked when a process attempts to open a handle to another process.

## PsOpenProcess 执行流程

This section provides a high-level overview of the PsOpenProcess execution flow as of Windows 25H2. The flow can be divided into three phases: validation, lookup and security checks, and handle creation.

The process begins with argument validation. The kernel verifies that the inputs provided by the caller - such as desired access, client ID, and object attributes - are valid. If this stage fails, execution terminates immediately.

Next, the kernel attempts to locate the target process using either a process ID or a thread ID through the internal process table (PspCidTable). If the process cannot be found, the operation exits with a failure.

Once the process is located, the kernel creates an access state, which encapsulates the security context of the request. This includes the subject's security token, requested access rights, and any associated privileges.

The system then performs a security check by validating the caller's token against the target process's security descriptor. This step determines whether the requested access should be granted. If the access check fails, the function returns an error.

If all checks pass, execution proceeds to handle creation, initiated via a call to ObOpenObjectByPointer. At this stage, the kernel transitions from object lookup to creating a usable handle for the caller. While the internal mechanics of handle creation are beyond the scope of this article, the process involves several key routines:

-   ▸
    
    ObpCreateHandle: Allocates and initializes a new handle table entry.
    
-   ▸
    
    ObpIncrementHandleCountEx: Updates reference counts and internal bookkeeping.
    
-   ▸
    
    PspProcessOpen: Applies process-specific logic, such as auditing and policy enforcement.
    
-   ▸
    
    RtlTestProtectedAccess: Enforces additional restrictions for protected processes.
    

After the handle is successfully created, the operation is logged via Event Tracing for Windows (ETW), enabling visibility for diagnostics, auditing, and security monitoring.

Although the handle creation and bookkeeping stages are out of scope, one function is of particular interest: PspProcessOpen. This routine is responsible for evaluating security and access rights when a user-mode or kernel-mode component attempts to open a handle to a process, with a specific focus on enforcing Protected Process policies.

## PspProcessOpen 四类检查

PspProcessOpen performs four primary checks:

-   ▸
    
    Operation ring check: Verifies whether the request originates from user mode or kernel mode.
    
-   ▸
    
    Relationship check: Determines whether the requester is the target process itself or its parent.
    
-   ▸
    
    Protected Process checks: Enforces protection boundaries using RtlProtectedAccess2 and RtlTestProtectedAccess.
    
-   ▸
    
    Debug compatibility checks: Evaluates compatibility with Time Travel Debugging (TTD) via ci!CiCheckProcessDebugAccessPolicy.
    

At a high level, these checks appear comprehensive, covering multiple potential attack vectors. However, they overlook a critical detail within the PPL enforcement logic. Notably, two distinct mechanisms are used for Protected Process checks.

There are two “levels” of checks:

-   ▸
    
    Protection type check: Whether the access adheres to the previous definition of Protected Process (a process can access other processes at the same or lower level).
    
-   ▸
    
    Access mask check: For PPLs, there isn't only a check for the type but also for the signer: different signers have different access permissions. The following table describes what permissions a lower-level signer can access from a higher-level signer:
    

| Signer | Allowed Process Access | Allowed Thread Access |
| --- | --- | --- |
| None | All | All |
| App | PROCESS_SET_QUOTA, PROCESS_TERMINATE, PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_SUSPEND_RESUME, THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| Authenticode | PROCESS_TERMINATE, PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_SUSPEND_RESUME, THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| CodeGen | PROCESS_TERMINATE, PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_SUSPEND_RESUME, THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| LSA | PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| Antimalware | PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| Windows | PROCESS_TERMINATE, PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_SUSPEND_RESUME, THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| WinTCB | PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_QUERY_LIMITED_INFORMATION, THREAD_SET_LIMITED_INFORMATION, SYNCHRONIZE |
| WinSystem | PROCESS_SUSPEND_RESUME, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_SET_LIMITED_INFORMATION, SYNCHRONIZE | THREAD_QUERY_LIMITED_INFORMATION, SYNCHRONIZE |

At first glance, this logic appears highly restrictive, with two notable exceptions:

-   ▸
    
    PROCESS_TERMINATE
    
-   ▸
    
    PROCESS_SUSPEND_RESUME
    

However, process termination is mitigated by the earlier relationship check, which strips termination rights if the requesting process is not the parent of the target process. As a result, the only remaining permission of interest is the ability to suspend or resume a process with a higher signer level.

That said, due to the preceding protection checks, this permission cannot be effectively leveraged within the context of RtlTestProtectedAccess.

* * *

## 检查顺序导致的绕过

This is where the flaw resides. The checks described earlier are not executed in the order presented. In practice, the first check determines whether execution should proceed to the remaining validations (operation ring, RtlTestProtectedAccess, and debug compatibility checks). This initial check relies on RtlProtectedAccess2 (a duplicate of RtlProtectedAccess) and simply validates the requested access against the previously referenced table. If this check passes, the subsequent checks are never executed.

In other words, an unprotected process can suspend any process, regardless of its protection level, as long as both operate under the same user context. Having established that it is possible to suspend processes across protection boundaries, I can now explore whether this capability can be further extended using PROCESS_SET_LIMITED_INFORMATION and THREAD_SET_LIMITED_INFORMATION.

* * *

## 性能降级原语

Using the PROCESS_SET_LIMITED_INFORMATION permission, it is possible to cause processes and threads to function poorly. It isn't enough for a full starvation, but it causes performance issues, which can lead to mishandling or even dropping events - a useful primitive against processes that need to aggregate many events.

* * *

The access checks for threads are largely similar to those for processes, with only a few differences. The issue in which the kernel first checks RtlProtectedAccess2 and only then performs the remaining validations exists there as well. However, the primitive available for threads (THREAD_SET_LIMITED_INFORMATION) is not as useful as PROCESS_SET_LIMITED_INFORMATION and does not have the same level of impact.

* * *

## MSRC 回应

I contacted MSRC regarding this issue and this was their response:

“Thank you for contacting the Microsoft Security Response Center (MSRC). I appreciate your support in protecting Microsoft and our customers. Although your report included some good information, it does not meet Microsoft's requirement as a security vulnerability for servicing. Protected Process Light (PPL) is not a serviceable security boundary as defined in the Microsoft Security Servicing Criteria for Windows.”

* * *

This section provided a brief overview of a subset of the checks Windows performs when a process attempts to access another process. I hope it helped clarify the logic behind access control decisions, shed light on PPL mechanisms, and, most importantly, inspired you to explore Windows internals more deeply.
