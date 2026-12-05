---
title: 【看雪】从 0 到 1 实现 Windows 轻量级内核态 EDR
source: https://bbs.kanxue.com/thread-293797.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-06T02:49:02+08:00
trace_id: 2c7e53c0-37cc-49ae-abec-2f8cf12180bd
content_hash: 7d40bf35dbd32d391042dd8aa13a987874b8520a12deb07cc6f4ddc60c51c0d9
status: synced
tags:
  - 看雪
  - Windows逆向
  - 内核
series: null
feed_source: 看雪·逆向工程
ai_summary: 从零实现一个 Windows 轻量级内核态 EDR，打通“内核四类回调与 Minifilter 采集 → 非分页池环形缓冲 IOCTL 双向传输 → 用户态事件归一与规则引擎判定 → 内核执行阻断响应”的完整闭环。
ai_summary_style: key-points
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 42d75244-d011-8163-bec2-d1e3e2c92561
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 从零实现一个 Windows 轻量级内核态 EDR，打通“内核四类回调与 Minifilter 采集 → 非分页池环形缓冲 IOCTL 双向传输 → 用户态事件归一与规则引擎判定 → 内核执行阻断响应”的完整闭环。
> 
> - **三条设计铁律：** 回调内只组装事件入队、不做任何分析；只使用微软受支持的扩展点（回调与 Minifilter），以规避 PatchGuard；分析逻辑全部放用户态，内核只保留必须执行的阻断开关。
> - **采集要点：** 用 `PsSetCreateProcessNotifyRoutineEx` 的 `CreationStatus` 改写实现进程创建前拒绝；`ObRegisterCallbacks` 的 Pre 回调剥离 PROCESS_TERMINATE/VM_WRITE 等危险权限保护 EDR 自身；注册表只观测不阻断；文件阻断放在 Minifilter 的 IRP_MJ_CREATE，拿不到文件名时一律放行。
> - **性能约束：** 环形缓冲必须用非分页池加自旋锁，满了丢最旧事件、绝不等待；事件用定长结构加魔数校验，不二次分配；黑名单用大写化子串匹配而非正则，保证任意 IRQL 下纯内存操作。
> - **安全加固：** `IoCreateDeviceSecure` 用 SDDL 只放行 SYSTEM 与管理员，控制命令另需 RSA-2048 签名验签（内核仅存公钥）；心跳命令回传回调注册状态与丢包数，供服务端自检。
> - **踩坑与调试：** Minifilter altitude 必须唯一且在合法区间（用 370030，重复报 1068）；Verifier 抓出两类真实 bug——PreOp 触碰可分页内存导致 IRQL 蓝屏、卸载竞态导致回调残留，修复顺序为先注销回调、确认无在途写者、再释放缓冲；连续 100 次装卸无蓝屏才算通过。

## 目录

## 1\. 项目背景与目标

我一直想系统性地学习 Windows 内核开发与终端安全检测。与其只看书，不如亲手做一个"最小但完整"的内核态 EDR： **一个内核驱动采集系统事件，一个用户态服务负责分析和响应，外加一份简单的规则配置**。目标不是复刻商业产品，而是把"采集—传输—判定—响应"这条链路从零打通，并在过程中把驱动开发、安全编码、调试排错全部走一遍。

MVP 范围：进程/线程/镜像回调、对象/句柄回调、注册表回调、文件 Minifilter、内核-用户态双向通信、事件归一与规则引擎、响应动作、驱动加固与测试签名。网络 WFP、ETW-TI、BYOVD 情报检测列入 Roadmap（原因见第 8 节）。

动手之前先定三条设计原则，它们贯穿全部实现：

1.  **回调里只入队，不做分析**。回调上下文对时延敏感，任何复杂逻辑都可能拖慢系统甚至触发死锁/蓝屏。内核只负责"把事件丢进环形缓冲"，分析全部放用户态。
2.  **只走微软受支持的扩展点**。x64 下 PatchGuard 禁止 SSDT/IDT hook 等未授权修改，本项目全部能力基于官方回调与过滤接口，天然合规、稳定。
3.  **内核最小化，逻辑放用户态**。规则匹配这类"重活"必须在用户态服务完成，内核只保留"阻断"这个必须在内核执行的开关。

* * *

## 2\. 总体架构：采集—传输—判定—响应

整个 EDR 是一条四层流水线，外加一条"自身保障"横切线：

```python
┌────────────────────────────────────────────────────────────┐
│ 采集层（内核 Ring0）                                          │
│   进程/线程/镜像回调 + 对象回调 + 注册表回调 + 文件 Minifilter  │
│   → 回调上下文只做一件事：组装事件、写入环形缓冲                │
├────────────────────────────────────────────────────────────┤
│ 传输层（内核 ↔ 用户态，双向）                                  │
│   上行：非分页池环形缓冲批量上报事件（IOCTL 拉取）              │
│   下行：控制指令（终止进程 / 文件禁写 / 规则热更新）             │
├────────────────────────────────────────────────────────────┤
│ 判定层（用户态 Ring3，EDR 服务）                               │
│   多源事件归一为标准格式 → 单事件规则 + 序列规则匹配 → 告警     │
├────────────────────────────────────────────────────────────┤
│ 响应层（用户态 + 内核执行）                                    │
│   记录告警、终止进程、文件禁写（经下行通道回内核执行）           │
└────────────────────────────────────────────────────────────┘
横切线：驱动加固（访问控制/自检） + 测试验证（Driver Verifier）+ 签名加载
```

**数据流**：四类回调把原始事件写入非分页池环形缓冲（微秒级返回）→ 用户态服务每 50ms 通过 IOCTL 批量拉取 → 归一化为统一事件格式 → 规则引擎做单事件/序列匹配 → 命中后下发告警与阻断指令 → 内核执行终止进程、文件禁写。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/964633dcaa7acfd1.webp)

* * *

## 3\. 内核采集层：四类回调与文件 Minifilter

采集层的本质，是在 Windows 为每个"必经之路"开设的合法检查站上装传感器：进程诞生必经 Ps 回调、打开对象必经 Ob 回调、改配置必经 Cm 回调、动文件必经 Minifilter。四个来源拼在一起，才没有盲区。

### 3.1 进程 / 线程 / 镜像回调 —— "第一现场"证据

进程创建是一切割裂链的起点。我在 `DriverEntry` 里注册三类回调。选择 `PsSetCreateProcessNotifyRoutineEx` 而不是普通版，原因只有一个： **Ex 版拿到的 `PS_CREATE_NOTIFY_INFO` 里带 `CreationStatus` 字段，把它改成 `STATUS_ACCESS_DENIED` 就能在进程真正启动前拒绝它**——这是"阻断"能力的基石。

```c
NTSTATUS status = PsSetCreateProcessNotifyRoutineEx(EdrOnProcessNotify, FALSE);
if (!NT_SUCCESS(status)) goto Cleanup;

status = PsSetCreateThreadNotifyRoutine(EdrOnThreadNotify);
if (!NT_SUCCESS(status)) goto Cleanup;

status = PsSetLoadImageNotifyRoutine(EdrOnImageLoadNotify);
if (!NT_SUCCESS(status)) goto Cleanup;
```

进程回调实现如下。注意它只做三件事：取关键字段、拷贝字符串、入队—— **没有任何业务判断**：

```c
VOID EdrOnProcessNotify(PEPROCESS Process, HANDLE ProcessId,
                        PPS_CREATE_NOTIFY_INFO CreateInfo)
{
    UNREFERENCED_PARAMETER(Process);

    if (CreateInfo == NULL) {
        // 进程退出：只上报，不阻断
        EDR_PROCESS_EVENT ev = { 0 };
        ev.Header.Signature = EDR_EVENT_SIGNATURE;
        ev.Header.Type      = EdrEvtProcessExit;
        ev.Header.Size      = sizeof(ev);
        ev.Header.Time      = KeQuerySystemTime();
        ev.ProcessId        = HandleToULong(ProcessId);
        EdrRingPush(&g_Ring, &ev, sizeof(ev));
        return;
    }

    // 进程创建：先过内核侧黑名单（由服务经签名命令下发，见第 4、6 节）
    if (EdrIsProcessBlocked(CreateInfo)) {
        CreateInfo->CreationStatus = STATUS_ACCESS_DENIED;
        // 被拒事件同样上报，便于审计"谁在反复尝试"
        EdrReportProcess(ProcessId, CreateInfo, EdrEvtProcessDenied);
        return;
    }

    EdrReportProcess(ProcessId, CreateInfo, EdrEvtProcessCreate);
}
```

事件组装封装成公共函数，命令行与镜像路径都要 **立刻拷贝**—— `PS_CREATE_NOTIFY_INFO` 里的字符串只在回调执行期间有效，且要防御超长字符串撑爆缓冲区：

```c
VOID EdrReportProcess(HANDLE ProcessId, PPS_CREATE_NOTIFY_INFO CreateInfo,
                      ULONG eventType)
{
    EDR_PROCESS_EVENT ev = { 0 };
    ev.Header.Signature = EDR_EVENT_SIGNATURE;
    ev.Header.Type      = eventType;
    ev.Header.Size      = sizeof(ev);
    ev.Header.Time      = KeQuerySystemTime();
    ev.ProcessId        = HandleToULong(ProcessId);
    ev.ParentId         = HandleToULong(CreateInfo->ParentProcessId);

    EdrCopyUnicode(CreateInfo->ImageFileName, ev.ImagePath,
                   sizeof(ev.ImagePath));
    EdrCopyUnicode(CreateInfo->CommandLine, ev.CommandLine,
                   sizeof(ev.CommandLine));

    EdrRingPush(&g_Ring, &ev, sizeof(ev));
}
```

阻断判断是内核黑名单的消费方。黑名单只保存"已大写化的子串模式"并做朴素子串匹配—— **刻意不用正则，保证在任意 IRQL 下都是纯内存操作**。进程命令行与文件路径两份黑名单共用同一个结构：

```c
typedef struct _EDR_BLOCK_LIST {
    KSPIN_LOCK Lock;
    ULONG      Count;
    ULONG      Capacity;
    PWCHAR*    Patterns;        // 每个元素是非分页池中的大写子串
} EDR_BLOCK_LIST;

EDR_BLOCK_LIST g_ProcBlockList;   // 进程命令行黑名单
EDR_BLOCK_LIST g_FileBlockList;   // 文件路径黑名单（第 3.4 节消费）
```

```c
BOOLEAN EdrIsProcessBlocked(PPS_CREATE_NOTIFY_INFO CreateInfo)
{
    if (CreateInfo->CommandLine == NULL ||
        CreateInfo->CommandLine->Buffer == NULL ||
        CreateInfo->CommandLine->Length == 0) {
        return FALSE;
    }

    // 1. 大写化到栈缓冲（栈 = 非分页，回调里安全）
    WCHAR upper[EDR_MAX_CMDLINE_CHARS + 1] = { 0 };
    ULONG copyChars = CreateInfo->CommandLine->Length / sizeof(WCHAR);
    if (copyChars > EDR_MAX_CMDLINE_CHARS) {
        copyChars = EDR_MAX_CMDLINE_CHARS;
    }
    RtlCopyMemory(upper, CreateInfo->CommandLine->Buffer,
                  copyChars * sizeof(WCHAR));
    upper[copyChars] = L'\0';
    _wcsupr(upper);

    // 2. 与黑名单逐条比对（读侧同样持锁）
    BOOLEAN blocked = FALSE;
    KIRQL irql;
    KeAcquireSpinLock(&g_ProcBlockList.Lock, &irql);
    for (ULONG i = 0; i < g_ProcBlockList.Count; i++) {
        if (wcsstr(upper, g_ProcBlockList.Patterns[i]) != NULL) {
            blocked = TRUE;
            break;
        }
    }
    KeReleaseSpinLock(&g_ProcBlockList.Lock, irql);
    return blocked;
}
```

镜像加载回调记录"谁加载了什么模块"，是检测 DLL 侧载/劫持的重要数据源；线程回调只记录创建（线程数异常爆发是注入与挖矿的辅助信号）。两者结构相同，核心都是拷贝路径后入队：

```c
VOID EdrOnImageLoad(PUNICODE_STRING FullImageName, HANDLE ProcessId,
                    PIMAGE_INFO ImageInfo)
{
    UNREFERENCED_PARAMETER(ImageInfo);
    if (FullImageName == NULL || ProcessId == NULL) return;

    EDR_IMAGE_EVENT ev = { 0 };
    ev.Header.Signature = EDR_EVENT_SIGNATURE;
    ev.Header.Type      = EdrEvtImageLoad;
    ev.Header.Size      = sizeof(ev);
    ev.Header.Time      = KeQuerySystemTime();
    ev.ProcessId        = HandleToULong(ProcessId);
    EdrCopyUnicode(FullImageName, ev.ImagePath, sizeof(ev.ImagePath));

    EdrRingPush(&g_Ring, &ev, sizeof(ev));
}
```

把注册串起来，完整的 `DriverEntry` 骨架如下。 **顺序即设计**：先建通道（设备对象），再装传感器（回调），最后才启动 Minifilter——每一步失败都能干净回滚：

```c
NTSTATUS DriverEntry(PDRIVER_OBJECT DriverObject, PUNICODE_STRING RegistryPath)
{
    UNREFERENCED_PARAMETER(RegistryPath);
    g_DriverObject = DriverObject;

    // 1. 设备对象：带最小权限 ACL（第 6.1 节）
    NTSTATUS status = EdrCreateDevice(DriverObject);
    if (!NT_SUCCESS(status)) return status;

    // 2. 进程/线程/镜像回调
    status = PsSetCreateProcessNotifyRoutineEx(EdrOnProcessNotify, FALSE);
    if (!NT_SUCCESS(status)) goto Cleanup;
    g_ProcessNotifyRegistered = 1;
    status = PsSetCreateThreadNotifyRoutine(EdrOnThreadNotify);
    if (!NT_SUCCESS(status)) goto Cleanup;
    status = PsSetLoadImageNotifyRoutine(EdrOnImageLoadNotify);
    if (!NT_SUCCESS(status)) goto Cleanup;

    // 3. 对象回调（注册结构见第 3.2 节）
    status = EdrRegisterObCallbacks();
    if (!NT_SUCCESS(status)) goto Cleanup;

    // 4. 注册表回调
    UNICODE_STRING regAltitude = RTL_CONSTANT_STRING(L"321010");
    status = CmRegisterCallbackEx(EdrOnRegistryNotify, &regAltitude,
                                  DriverObject, NULL, &g_CmCookie, NULL);
    if (!NT_SUCCESS(status)) goto Cleanup;

    // 5. 环形缓冲：非分页池 + 池标签 EdrB（第 4.2 节）
    g_Ring.Buffer = (PUCHAR)ExAllocatePool2(POOL_FLAG_NON_PAGED,
                                            EDR_RING_SIZE, EDR_POOL_TAG);
    if (!g_Ring.Buffer) { status = STATUS_INSUFFICIENT_RESOURCES; goto Cleanup; }
    g_Ring.Capacity = EDR_RING_SIZE;
    KeInitializeSpinLock(&g_Ring.Lock);

    // 6. 最后注册并启动 Minifilter
    status = FltRegisterFilter(DriverObject, &EdrFilterRegistration, &g_Filter);
    if (!NT_SUCCESS(status)) goto Cleanup;
    status = FltStartFiltering(g_Filter);
    if (!NT_SUCCESS(status)) goto Cleanup;

    return STATUS_SUCCESS;

Cleanup:
    // 按注册的逆序回滚，每一步都要判空
    if (g_Filter) { FltUnregisterFilter(g_Filter); g_Filter = NULL; }
    if (g_Ring.Buffer) { ExFreePool(g_Ring.Buffer); g_Ring.Buffer = NULL; }
    if (g_CmCookie.QuadPart) CmUnRegisterCallback(g_CmCookie);
    if (g_ObRegistration) { ObUnRegisterCallbacks(g_ObRegistration); g_ObRegistration = NULL; }
    PsRemoveLoadImageNotifyRoutine(EdrOnImageLoadNotify);
    PsRemoveCreateThreadNotifyRoutine(EdrOnThreadNotify);
    PsSetCreateProcessNotifyRoutineEx(EdrOnProcessNotify, TRUE);
    return status;
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d9fe018f831066be.webp)

卸载时的注销必须与注册严格配对——回调漏注销，驱动卸载后系统仍会调用已释放的函数指针，蓝屏只是时间问题（第 7.5 节的 Bug 2 就是这条纪律的代价）。

### 3.2 对象 / 句柄回调 —— 在"发令牌"的窗口把关

Windows 里打开任何对象都要经过对象管理器。 `ObRegisterCallbacks` 让我能挂在句柄创建的前后， **Pre 回调可以直接改写 DesiredAccess，把攻击者想要的权限当场剥掉**：

```c
OB_OPERATION_REGISTRATION ops[1] = { 0 };
ops[0].ObjectType = PsProcessType;
ops[0].Operations = OB_OPERATION_HANDLE_CREATE;
ops[0].PreOperation  = EdrOnPreOpenProcess;
ops[0].PostOperation = NULL;

OB_CALLBACK_REGISTRATION reg = { 0 };
reg.Version                    = OB_FLT_REGISTRATION_VERSION;
reg.OperationRegistrationCount = 1;
reg.OperationRegistration      = ops;
reg.Altitude                   = RTL_CONSTANT_STRING(L"321050");

// 对象/注册表过滤驱动使用的 altitude 必须在 320000~339999 区间内
status = ObRegisterCallbacks(&reg, &g_ObRegistration);
```

Pre 回调的核心逻辑：目标进程是被保护对象（EDR 服务自身、或规则指定的高价值进程）时，剥掉危险权限，并顺手生成一个"可疑句柄访问"事件：

```c
OB_PREOP_CALLBACK_STATUS EdrOnPreOpenProcess(PVOID Context,
                                             POB_PRE_OPERATION_INFORMATION Info)
{
    UNREFERENCED_PARAMETER(Context);
    if (Info->ObjectType != *PsProcessType) return OB_PREOP_SUCCESS;

    HANDLE targetPid = PsGetProcessId((PEPROCESS)Info->Object);
    if (targetPid != g_ProtectedPid) return OB_PREOP_SUCCESS;

    // 剥离危险权限：防注入（VM_WRITE/VM_READ）、防杀（TERMINATE）、
    // 防挂起（SUSPEND_RESUME）、防创建远程线程（CREATE_THREAD）
    Info->Parameters->CreateHandleInformation.DesiredAccess &=
        ~(PROCESS_TERMINATE | PROCESS_VM_WRITE | PROCESS_VM_READ |
          PROCESS_CREATE_THREAD | PROCESS_SUSPEND_RESUME |
          PROCESS_QUERY_INFORMATION);

    // 上报事件：谁在试图打开被保护进程、原本想要什么权限
    EDR_OB_EVENT ev = { 0 };
    ev.Header.Signature = EDR_EVENT_SIGNATURE;
    ev.Header.Type      = EdrEvtProtectedHandleOpen;
    ev.Header.Size      = sizeof(ev);
    ev.Header.Time      = KeQuerySystemTime();
    ev.SourcePid        = HandleToULong(PsGetCurrentProcessId());
    ev.TargetPid        = HandleToULong(targetPid);
    ev.RequestedAccess  = Info->Parameters->CreateHandleInformation
                              .OriginalDesiredAccess;

    EdrRingPush(&g_Ring, &ev, sizeof(ev));
    return OB_PREOP_SUCCESS;
}
```

`g_ProtectedPid` 由 EDR 服务启动时通过签名命令下发——"杀 EDR 进程"这个最朴素的对抗手段被挡在了令牌窗口之外。

### 3.3 注册表回调 —— 抓住"赖着不走"的证据

恶意软件要持久化，几乎必写注册表（Run 键、服务项、映像劫持）。 `CmRegisterCallbackEx` 提供 Pre/Post 两段通知：Pre 可阻断、Post 只观测。

```c
UNICODE_STRING altitude = RTL_CONSTANT_STRING(L"321010");
status = CmRegisterCallbackEx(EdrOnRegistryNotify, &altitude,
                              DriverObject, NULL, &g_CmCookie, NULL);
```

设计上我做了一个明确取舍： **注册表只观测、不阻断**。注册表是系统命脉，误阻断（比如系统自己写 Run 键）会把系统搞挂；而"可疑进程写 Run 键"这种判定，交给用户态规则引擎做组合判断（进程路径 + 键路径 + 时间窗）远比内核单点拦截更准。回调里只做"键名解析 + 事件上报"：

```c
NTSTATUS EdrOnRegistryNotify(PVOID Context, PVOID Arg1, PVOID Arg2)
{
    UNREFERENCED_PARAMETER(Context);
    REG_NOTIFY_CLASS cls = (REG_NOTIFY_CLASS)(ULONG_PTR)Arg1;

    if (cls == RegNtPreCreateKeyEx || cls == RegNtPreSetValueKey) {
        EDR_REG_EVENT ev = { 0 };
        ev.Header.Signature = EDR_EVENT_SIGNATURE;
        ev.Header.Type      = (cls == RegNtPreCreateKeyEx)
                              ? EdrEvtRegCreateKey : EdrEvtRegSetValue;
        ev.Header.Size      = sizeof(ev);
        ev.Header.Time      = KeQuerySystemTime();
        ev.ProcessId        = HandleToULong(PsGetCurrentProcessId());

        // 从对象反查键名（cookie 由 CmRegisterCallbackEx 返回）
        PVOID object = (cls == RegNtPreCreateKeyEx)
            ? ((PREG_CREATE_KEY_INFORMATION)Arg2)->RootObject
            : ((PREG_SET_VALUE_KEY_INFORMATION)Arg2)->Object;
        PCUNICODE_STRING keyName = NULL;
        NTSTATUS s = CmCallbackGetKeyObjectIDEx(&g_CmCookie, object,
                                                NULL, &keyName, 0);
        if (NT_SUCCESS(s) && keyName) {
            EdrCopyUnicode(keyName, ev.KeyPath, sizeof(ev.KeyPath));
        }
        if (cls == RegNtPreSetValueKey) {
            EdrCopyUnicode(((PREG_SET_VALUE_KEY_INFORMATION)Arg2)->ValueName,
                           ev.ValueName, sizeof(ev.ValueName));
        }
        EdrRingPush(&g_Ring, &ev, sizeof(ev));
    }
    return STATUS_SUCCESS;
}
```

所有回调共用的字符串安全拷贝，截断 + 零结尾，杜绝越界：

```c
VOID EdrCopyUnicode(PCUNICODE_STRING src, PWCHAR dest, ULONG destBytes)
{
    RtlZeroMemory(dest, destBytes);
    if (src == NULL || src->Buffer == NULL || src->Length == 0) return;
    ULONG maxChars  = destBytes / sizeof(WCHAR) - 1;
    ULONG copyChars = src->Length / sizeof(WCHAR);
    if (copyChars > maxChars) copyChars = maxChars;
    RtlCopyMemory(dest, src->Buffer, copyChars * sizeof(WCHAR));
}
```

注销一行： `CmUnRegisterCallback(g_CmCookie);`——cookie 必须保存好，它是注销的唯一凭证。

### 3.4 文件 Minifilter —— 学习路径最长、收益最大的模块

文件层是勒索加密、恶意落盘、webshell 写文件的必经之路，也是少数能"事前拦截"的地方。Minifilter 的初始化是固定三步： **填回调表 → 注册 → 启动过滤**：

```c
CONST FLT_OPERATION_REGISTRATION EdrCallbacks[] = {
    { IRP_MJ_CREATE,          0, EdrPreCreate,  EdrPostCreate },
    { IRP_MJ_WRITE,           0, EdrPreWrite,   NULL          },
    { IRP_MJ_SET_INFORMATION, 0, EdrPreSetInfo, NULL          },
    { IRP_MJ_OPERATION_END }
};

CONST FLT_REGISTRATION EdrFilterRegistration = {
    sizeof(FLT_REGISTRATION),
    FLT_REGISTRATION_VERSION,
    0, NULL,
    EdrCallbacks,          // OperationRegistration
    EdrFilterUnload,       // FilterUnloadCallback
    NULL, NULL, NULL, NULL, NULL
};

// DriverEntry 第 6 步：
status = FltRegisterFilter(DriverObject, &EdrFilterRegistration, &g_Filter);
if (!NT_SUCCESS(status)) goto Cleanup;
status = FltStartFiltering(g_Filter);
```

**Altitude 是整个项目踩的第一个坑**：它是 Minifilter 在文件系统栈中的"排位"，必须全局唯一且在微软分配的区间内取值。我第一次随手填了个重复值， `FltRegisterFilter` 直接失败、 `sc start` 报错 1068；后来规范化为自己的唯一值 `370030` 并写进 INF 的 Instance 段（ `Instance1.Altitude = "370030"` ），问题解决。

CREATE 的 Pre 回调实现观测 + 阻断两件事——先解析规范化文件名，再和文件黑名单比对（匹配逻辑与 3.1 节的进程黑名单完全对称），命中则直接完成 IRP 返回拒绝：

```c
FLT_PREOP_CALLBACK_STATUS EdrPreCreate(PFLT_CALLBACK_DATA Data,
                                       PCFLT_RELATED_OBJECTS FltObjects,
                                       PVOID* CompletionContext)
{
    UNREFERENCED_PARAMETER(FltObjects);
    UNREFERENCED_PARAMETER(CompletionContext);

    PFLT_FILE_NAME_INFORMATION nameInfo = NULL;
    NTSTATUS status = FltGetFileNameInformation(
        Data, FLT_FILE_NAME_NORMALIZED | FLT_FILE_NAME_QUERY_DEFAULT,
        &nameInfo);
    if (!NT_SUCCESS(status)) {
        return FLT_PREOP_SUCCESS_WITH_CALLBACK;  // 拿不到名字也要放行
    }

    EDR_FILE_EVENT ev = { 0 };
    ev.Header.Signature = EDR_EVENT_SIGNATURE;
    ev.Header.Type      = EdrEvtFileOpen;
    ev.Header.Size      = sizeof(ev);
    ev.Header.Time      = KeQuerySystemTime();
    ev.ProcessId        = HandleToULong(PsGetCurrentProcessId());
    EdrCopyUnicode(&nameInfo->Name, ev.FilePath, sizeof(ev.FilePath));

    if (EdrIsPathBlocked(&nameInfo->Name)) {
        FltReleaseFileNameInformation(nameInfo);
        Data->IoStatus.Status      = STATUS_ACCESS_DENIED;
        Data->IoStatus.Information = 0;
        EdrRingPush(&g_Ring, &ev, sizeof(ev));
        return FLT_PREOP_COMPLETE;      // 不让操作到达文件系统
    }

    FltReleaseFileNameInformation(nameInfo);
    EdrRingPush(&g_Ring, &ev, sizeof(ev));
    return FLT_PREOP_SUCCESS_WITH_CALLBACK;
}
```

文件黑名单的匹配实现，与 3.1 节的进程黑名单完全对称：

```c
BOOLEAN EdrIsPathBlocked(PCUNICODE_STRING path)
{
    if (path == NULL || path->Length == 0) return FALSE;

    // 大写化到栈缓冲：Minifilter 回调可能在 APC_LEVEL，
    // 栈与非分页池是此上下文里仅有的安全内存
    WCHAR upper[EDR_MAX_CMDLINE_CHARS + 1] = { 0 };
    ULONG copyChars = path->Length / sizeof(WCHAR);
    if (copyChars > EDR_MAX_CMDLINE_CHARS) copyChars = EDR_MAX_CMDLINE_CHARS;
    RtlCopyMemory(upper, path->Buffer, copyChars * sizeof(WCHAR));
    upper[copyChars] = L'\0';
    _wcsupr(upper);

    BOOLEAN blocked = FALSE;
    KIRQL irql;
    KeAcquireSpinLock(&g_FileBlockList.Lock, &irql);
    for (ULONG i = 0; i < g_FileBlockList.Count; i++) {
        if (wcsstr(upper, g_FileBlockList.Patterns[i]) != NULL) {
            blocked = TRUE;
            break;
        }
    }
    KeReleaseSpinLock(&g_FileBlockList.Lock, irql);
    return blocked;
}
```

两点设计说明：

-   **为什么"拿不到名字也要放行"**：Minifilter 是系统关键路径，任何情况下都不能把正常业务卡死。宁可漏一个事件，不能挡一次合法 I/O。
-   **为什么阻断放在 CREATE**：文件写入的前提是"先打开"。在 CREATE 阶段按路径拒绝，等于同时封掉了写、改、删；WRITE 阶段拦截则要处理已打开句柄的复杂性。因此 `EdrPreWrite` 只做事件上报（记录写偏移与长度，供勒索行为检测用）， `EdrPreSetInfo` 只关心删除类操作（勒索软件"先写后删"的轨迹）， `EdrPostCreate` 记录被拒绝的打开结果——三者的代码骨架与 `EdrPreCreate` 相同，差别只在事件类型与字段。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4fdf4f6499d6736e.webp)

* * *

## 4\. 传输层：非分页池环形缓冲与 IOCTL 双向通道

传输层是整个项目的"咽喉"，它必须是 **双向** 的：事件往上走（内核 → 用户态），命令往下走（用户态 → 内核）。

### 4.1 事件结构：一次拷贝、结构固定、带魔数

所有事件共享同一个头部，负载按类型定长—— **刻意不用变长结构**，因为变长意味着内核要管理二次分配，回调路径上多一次失败的可能：

```c
#define EDR_EVENT_SIGNATURE 'EDR1'     // 魔数：读侧校验内存完整性
#define EDR_MAX_CMDLINE_CHARS 256
#define EDR_RING_SIZE  (256 * 1024)    // 环形缓冲总容量（非分页池）
#define EDR_POOL_TAG   'EdrB'          // 池标签：!poolfind 一眼识别

#pragma pack(push, 1)
typedef struct _EDR_EVENT_HEADER {
    ULONG         Signature;   // 固定 EDR_EVENT_SIGNATURE
    ULONG         Size;        // 本事件总长（含头）
    ULONG         Type;        // 事件类型：进程/镜像/句柄/注册表/文件…
    LARGE_INTEGER Time;        // KeQuerySystemTime() 的 100ns 时间戳
} EDR_EVENT_HEADER;

typedef struct _EDR_PROCESS_EVENT {
    EDR_EVENT_HEADER Header;
    ULONG  ProcessId;
    ULONG  ParentId;
    ULONG  ExitCode;
    WCHAR  CommandLine[256];
    WCHAR  ImagePath[260];
} EDR_PROCESS_EVENT;

typedef struct _EDR_FILE_EVENT {
    EDR_EVENT_HEADER Header;
    ULONG  ProcessId;
    ULONG  OffsetHigh;   // 写事件：偏移高 32 位
    ULONG  Length;       // 写事件：长度；打开拒绝事件：NTSTATUS
    WCHAR  FilePath[260];
} EDR_FILE_EVENT;
#pragma pack(pop)
```

### 4.2 环形缓冲：高频事件的安全落点

回调频率极高（系统繁忙时每秒成千上万次），不可能每次回调都走一次完整的 IOCTL 往返。正确姿势是 **回调写环形缓冲，用户态定时批量拉取**。两条硬约束决定实现：回调可能运行在 APC_LEVEL 甚至更高 → 缓冲必须 **非分页池**、锁必须 **自旋锁**；写路径必须 **无等待** → 满了就丢最旧数据，宁可丢事件不可堵系统。

```c
typedef struct _EDR_RING_BUFFER {
    KSPIN_LOCK Lock;
    PUCHAR     Buffer;        // 非分页池
    ULONG      Capacity;
    ULONG      ReadOffset;    // 下一次读取位置
    ULONG      WriteOffset;   // 下一次写入位置
    ULONG      ItemCount;
    ULONG      LostEvents;    // 覆盖丢弃的批次数（服务端可审计）
} EDR_RING_BUFFER;

VOID EdrRingPush(EDR_RING_BUFFER* rb, PVOID data, ULONG size)
{
    if (data == NULL || size < sizeof(EDR_EVENT_HEADER) ||
        size > rb->Capacity - sizeof(EDR_EVENT_HEADER)) {
        return;  // 超长事件直接丢弃，保证不破坏缓冲结构
    }

    KIRQL irql;
    KeAcquireSpinLock(&rb->Lock, &irql);

    // 尾部放不下整个事件：写一个 Size=0 的哨兵头，然后回绕
    ULONG space = rb->Capacity - rb->WriteOffset;
    if (size > space) {
        if (space >= sizeof(EDR_EVENT_HEADER)) {
            RtlZeroMemory(rb->Buffer + rb->WriteOffset,
                          sizeof(EDR_EVENT_HEADER));
        }
        rb->WriteOffset = 0;
    }

    // 与未读数据重叠：丢弃所有未读事件（丢最旧，保最新）
    if (rb->ItemCount > 0 &&
        rb->WriteOffset <= rb->ReadOffset &&
        rb->WriteOffset + size > rb->ReadOffset) {
        rb->ReadOffset  = rb->WriteOffset;
        rb->ItemCount   = 0;
        rb->LostEvents++;
    }

    RtlCopyMemory(rb->Buffer + rb->WriteOffset, data, size);
    rb->WriteOffset += size;
    rb->ItemCount++;

    KeReleaseSpinLock(&rb->Lock, irql);
}
```

读路径只发生在 IOCTL 上下文（PASSIVE_LEVEL，用户线程），按头部 Size 字段逐条取出，跨尾回绕处理完整：

```c
NTSTATUS EdrRingPop(EDR_RING_BUFFER* rb, PUCHAR dest, ULONG destSize,
                    PULONG copied)
{
    ULONG total = 0;
    KIRQL irql;
    KeAcquireSpinLock(&rb->Lock, &irql);

    while (total + sizeof(EDR_EVENT_HEADER) <= destSize && rb->ItemCount > 0) {
        PEDR_EVENT_HEADER h = (PEDR_EVENT_HEADER)(rb->Buffer + rb->ReadOffset);
        if (h->Size == 0) { rb->ReadOffset = 0; continue; }  // 回绕哨兵
        if (total + h->Size > destSize) break;               // 留给下一轮

        RtlCopyMemory(dest + total, h, h->Size);
        total += h->Size;
        rb->ReadOffset += h->Size;
        rb->ItemCount--;
        if (rb->ReadOffset + sizeof(EDR_EVENT_HEADER) > rb->Capacity) {
            rb->ReadOffset = 0;
        }
    }

    KeReleaseSpinLock(&rb->Lock, irql);
    *copied = total;
    return total ? STATUS_SUCCESS : STATUS_NO_MORE_ENTRIES;
}
```

分配在 DriverEntry 完成： `ExAllocatePool2(POOL_FLAG_NON_PAGED, EDR_RING_SIZE, EDR_POOL_TAG)` —— `ExAllocatePool2` 是 WDK 2004+ 推荐的新接口。选型上，这里用"非分页池 + IOCTL 拉取"而不是把缓冲经 Section 映射到用户态做零拷贝：后者延迟更低，但双端同步复杂、还要防御用户态改写缓冲；MVP 阶段"简单可靠、好调试"优先。

### 4.3 IOCTL 通道：命令下发与事件拉取

设备对象用 `IoCreateDeviceSecure` 创建，直接带上最小权限 SDDL（第 6 节详述）。IOCTL 码全部用 `METHOD_BUFFERED` ——系统负责用户态缓冲区的探测与拷贝，驱动拿到的 `SystemBuffer` 永远安全（我明确不用需要自行 Probe 的 `METHOD_NEITHER` ）：

```c
#define EDR_DEVICE_TYPE 0x8000
#define EDR_IOCTL_PULL_EVENTS     CTL_CODE(EDR_DEVICE_TYPE, 0x900, METHOD_BUFFERED, FILE_ANY_ACCESS)
#define EDR_IOCTL_ADD_BLOCK_RULE  CTL_CODE(EDR_DEVICE_TYPE, 0x901, METHOD_BUFFERED, FILE_ANY_ACCESS)
#define EDR_IOCTL_CLEAR_BLOCK_RULES CTL_CODE(EDR_DEVICE_TYPE, 0x902, METHOD_BUFFERED, FILE_ANY_ACCESS)
#define EDR_IOCTL_SET_PROTECTED_PID CTL_CODE(EDR_DEVICE_TYPE, 0x903, METHOD_BUFFERED, FILE_ANY_ACCESS)
#define EDR_IOCTL_KILL_PROCESS    CTL_CODE(EDR_DEVICE_TYPE, 0x904, METHOD_BUFFERED, FILE_ANY_ACCESS)
#define EDR_IOCTL_HEARTBEAT       CTL_CODE(EDR_DEVICE_TYPE, 0x905, METHOD_BUFFERED, FILE_ANY_ACCESS)

NTSTATUS EdrDeviceControl(PDEVICE_OBJECT DeviceObject, PIRP Irp)
{
    UNREFERENCED_PARAMETER(DeviceObject);
    PIO_STACK_LOCATION irpSp = IoGetCurrentIrpStackLocation(Irp);
    NTSTATUS status = STATUS_INVALID_DEVICE_REQUEST;
    ULONG info = 0;

    switch (irpSp->Parameters.DeviceIoControl.IoControlCode) {
    case EDR_IOCTL_PULL_EVENTS: {
        ULONG bufLen = irpSp->Parameters.DeviceIoControl.OutputBufferLength;
        ULONG copied = 0;
        status = EdrRingPop(&g_Ring,
                            (PUCHAR)Irp->AssociatedIrp.SystemBuffer,
                            bufLen, &copied);
        info = copied;
        break;
    }
    case EDR_IOCTL_HEARTBEAT:      // 心跳虽只读，同样要求验签：
    case EDR_IOCTL_ADD_BLOCK_RULE: // 防止伪造探测与状态篡改
    case EDR_IOCTL_CLEAR_BLOCK_RULES:
    case EDR_IOCTL_SET_PROTECTED_PID:
    case EDR_IOCTL_KILL_PROCESS:
        status = EdrExecuteVerifiedCommand(Irp, &info);
        break;
    default:
        break;
    }

    Irp->IoStatus.Status      = status;
    Irp->IoStatus.Information = info;
    IoCompleteRequest(Irp, IO_NO_INCREMENT);
    return status;
}
```

命令格式是"头部 + 负载 + 尾部签名"三段式，签名覆盖头部与负载：

```c
#pragma pack(push, 1)
typedef struct _EDR_COMMAND_HEADER {
    ULONG Magic;         // 'ECMD'
    ULONG Command;       // EDR_CMD_*
    ULONG PayloadSize;   // 负载字节数
} EDR_COMMAND_HEADER;
#pragma pack(pop)

#define EDR_SIGNATURE_SIZE 256   // RSA-2048 SHA-256 签名
// 输入缓冲布局：[EDR_COMMAND_HEADER][Payload(变长)][Signature(256B)]
```

签名校验与命令执行的核心框架：

```c
NTSTATUS EdrExecuteVerifiedCommand(PIRP Irp, PULONG info)
{
    PUCHAR buf  = (PUCHAR)Irp->AssociatedIrp.SystemBuffer;
    ULONG bufLen = IoGetCurrentIrpStackLocation(Irp)
                       ->Parameters.DeviceIoControl.InputBufferLength;
    if (bufLen < sizeof(EDR_COMMAND_HEADER) + EDR_SIGNATURE_SIZE) {
        return STATUS_BUFFER_TOO_SMALL;
    }

    PEDR_COMMAND_HEADER hdr = (PEDR_COMMAND_HEADER)buf;
    ULONG payloadSize = hdr->PayloadSize;
    if (hdr->Magic != EDR_COMMAND_MAGIC ||
        sizeof(EDR_COMMAND_HEADER) + payloadSize + EDR_SIGNATURE_SIZE > bufLen) {
        return STATUS_INVALID_PARAMETER;
    }

    // 校验签名：覆盖 Header + Payload，失败直接拒绝（实现见第 6.1 节）
    PUCHAR sig = buf + sizeof(EDR_COMMAND_HEADER) + payloadSize;
    NTSTATUS status = EdrVerifySignature(buf,
                                         sizeof(EDR_COMMAND_HEADER) + payloadSize,
                                         sig, EDR_SIGNATURE_SIZE);
    if (!NT_SUCCESS(status)) return STATUS_ACCESS_DENIED;

    // 签名通过才执行
    switch (hdr->Command) {
    case EDR_CMD_SET_PROTECTED_PID:
        g_ProtectedPid = UlongToHandle(*(PULONG)(buf + sizeof(EDR_COMMAND_HEADER)));
        return STATUS_SUCCESS;
    case EDR_CMD_KILL_PROCESS:
        return EdrKillProcess(*(PULONG)(buf + sizeof(EDR_COMMAND_HEADER)));
    case EDR_CMD_ADD_BLOCK_RULE:   // 负载 = EDR_BLOCK_RULE{ListType, Pattern[]}
        return EdrAddBlockRule(buf + sizeof(EDR_COMMAND_HEADER), payloadSize);
    case EDR_CMD_CLEAR_BLOCK_RULES:
        return EdrClearBlockRules();
    default:
        return STATUS_INVALID_DEVICE_REQUEST;
    }
}
```

终止进程在内核执行有两个理由：一是规避被杀进程的用户态自我保护（如设置 DACL 拒绝外部打开），二是内核路径绕过普通权限检查。用"PID 反查对象 → 内核句柄打开 → 终止"的标准三连：

```c
NTSTATUS EdrKillProcess(ULONG pid)
{
    PEPROCESS process = NULL;
    NTSTATUS status = PsLookupProcessByProcessId(UlongToHandle(pid), &process);
    if (!NT_SUCCESS(status)) return status;

    HANDLE handle = NULL;
    status = ObOpenObjectByPointer(process, OBJ_KERNEL_HANDLE, NULL,
                                   PROCESS_TERMINATE, *PsProcessType,
                                   KernelMode, &handle);
    if (NT_SUCCESS(status)) {
        ZwTerminateProcess(handle, 1);   // 退出码 1
        ZwClose(handle);
    }
    ObDereferenceObject(process);
    return status;
}
```

// 黑名单规则负载：ListType = 0 进程命令行 / 1 文件路径  
#pragma pack(push, 1)  
typedef struct \_EDR_BLOCK_RULE {  
ULONG ListType;  
WCHAR Pattern\[ANYSIZE_ARRAY\];  
} EDR_BLOCK_RULE;  
#pragma pack(pop)

````python

黑名单的增删实现。规则入库时大写化，保证回调路径的匹配是纯内存比较；容量固定，满了拒绝新规则而不是动态扩张——内核里"可预期的固定上限"比"灵活但可能失败"更可靠：

```c
NTSTATUS EdrAddBlockRule(PUCHAR payload, ULONG payloadSize)
{
    PEDR_BLOCK_RULE rule = (PEDR_BLOCK_RULE)payload;
    if (payloadSize < sizeof(ULONG) + sizeof(WCHAR)) return STATUS_INVALID_PARAMETER;

    ULONG chars = (payloadSize - sizeof(ULONG)) / sizeof(WCHAR);
    PEDR_BLOCK_LIST list = (rule->ListType == 0) ? &g_ProcBlockList
                                                : &g_FileBlockList;

    KIRQL irql;
    KeAcquireSpinLock(&list->Lock, &irql);

    NTSTATUS status = STATUS_INSUFFICIENT_RESOURCES;
    if (list->Count < list->Capacity) {
        // 本函数只在 IOCTL 上下文（PASSIVE_LEVEL）执行，池分配安全
        PWCHAR pattern = (PWCHAR)ExAllocatePool2(
            POOL_FLAG_NON_PAGED, (chars + 1) * sizeof(WCHAR), EDR_POOL_TAG);
        if (pattern) {
            RtlCopyMemory(pattern, rule->Pattern, chars * sizeof(WCHAR));
            pattern[chars] = L'\0';
            _wcsupr(pattern);
            list->Patterns[list->Count++] = pattern;
            status = STATUS_SUCCESS;
        }
    }
    KeReleaseSpinLock(&list->Lock, irql);
    return status;
}

NTSTATUS EdrClearBlockRules(VOID)
{
    KIRQL irql;
    KeAcquireSpinLock(&g_ProcBlockList.Lock, &irql);
    for (ULONG i = 0; i < g_ProcBlockList.Count; i++) {
        ExFreePool(g_ProcBlockList.Patterns[i]);
    }
    g_ProcBlockList.Count = 0;
    KeReleaseSpinLock(&g_ProcBlockList.Lock, irql);

    KeAcquireSpinLock(&g_FileBlockList.Lock, &irql);
    for (ULONG i = 0; i < g_FileBlockList.Count; i++) {
        ExFreePool(g_FileBlockList.Patterns[i]);
    }
    g_FileBlockList.Count = 0;
    KeReleaseSpinLock(&g_FileBlockList.Lock, irql);
    return STATUS_SUCCESS;
}
````

* * *

## 5\. 判定与响应层：事件归一与规则引擎

### 5.1 事件拉取与归一化

服务端一个独立线程循环拉取事件。内核事件是定长结构数组，服务端先按魔数校验完整性，再逐条归一化为统一的 `EdrEvent` ：

```cpp
void EventPullLoop()
{
    std::vector<BYTE> buf1024
;
    while (g_running) {
        DWORD copied = 0;
        BOOL ok = DeviceIoControl(g_device, EDR_IOCTL_PULL_EVENTS,
                                  nullptr, 0, buf.data(), (DWORD)buf.size(),
                                  &copied, nullptr);
        if (ok && copied) {
            ParseKernelEvents(buf.data(), copied);
        }
        else {
            Sleep(GetLastError() == ERROR_NO_MORE_ITEMS ? 20 : 200);
        }
    }
}
```

归一化的核心思想： **不管来自哪个数据源，进入规则引擎的必须是同一种结构** 。事件里最重要的公共字段是"进程三元组"（PID / 路径 / 命令行），它把"文件事件"和"进程事件"拼成完整的攻击故事：

```cpp
enum class EventType { ProcessCreate, ProcessExit, ProcessDenied,
                       ImageLoad, ThreadCreate, ProtectedHandleOpen,
                       RegCreateKey, RegSetValue,
                       FileOpen, FileWrite, FileDelete, FileOpenDenied };

struct EdrEvent {
    EventType   type;
    uint64_t    timeNs;        // 内核 100ns 时间戳原样透传
    DWORD       pid;
    DWORD       parentPid;
    std::wstring processPath;  // 由进程缓存补齐
    std::wstring commandLine;  // 由进程缓存补齐
    std::wstring target;       // 文件路径 / 键路径 / 目标进程，按类型解释
    std::wstring detail;       // 值名 / 访问权限等辅助信息
};
```

解析与归一化的骨架（以进程与文件两类为例，其余类型同理）：

```cpp
void ParseKernelEvents(const BYTE* data, DWORD size)
{
    DWORD offset = 0;
    while (offset + sizeof(EDR_EVENT_HEADER) <= size) {
        auto* hdr = reinterpret_cast<const EDR_EVENT_HEADER*>(data + offset);
        if (hdr->Signature != EDR_EVENT_SIGNATURE || hdr->Size == 0 ||
            offset + hdr->Size > size) {
            break;               // 魔数不符即停，宁缺毋滥
        }

        EdrEvent ev{};
        ev.timeNs = hdr->Time.QuadPart;
        switch (hdr->Type) {
        case EdrEvtProcessCreate: {
            auto* e = reinterpret_cast<const EDR_PROCESS_EVENT*>(data + offset);
            ev.type = EventType::ProcessCreate;
            ev.pid = e->ProcessId; ev.parentPid = e->ParentId;
            ev.processPath = e->ImagePath; ev.commandLine = e->CommandLine;
            g_processCache[e->ProcessId] = { e->ImagePath, e->CommandLine };
            break;
        }
        case EdrEvtProcessExit: {
            auto* e = reinterpret_cast<const EDR_PROCESS_EVENT*>(data + offset);
            ev.type = EventType::ProcessExit; ev.pid = e->ProcessId;
            g_processCache.erase(e->ProcessId);
            break;
        }
        case EdrEvtFileWrite: {
            auto* e = reinterpret_cast<const EDR_FILE_EVENT*>(data + offset);
            ev.type = EventType::FileWrite; ev.pid = e->ProcessId;
            ev.target = e->FilePath;
            break;
        }
        // ...其余类型：填充 pid / target / detail，并查缓存补进程上下文
        default: break;
        }
        g_ruleEngine->Process(ev);
        offset += hdr->Size;
    }
}
```

### 5.2 规则引擎：单事件规则 + 序列规则

规则分两级：

1.  **单事件规则** ：对单个事件的字段做匹配，如"进程创建 且 路径含 `\Temp\` 且 命令行含 `powershell` "；
2.  **序列规则** ：多个事件按时间窗串成状态机，如"进程创建于 Temp 目录 → 3 秒内 → 同一进程写 Run 键"。 **序列规则是单事件告警和真实行为检测的分水岭** ——没有它，就只能报"可疑进程"，报不出"可疑行为链"。

字段匹配用大小写不敏感的通配符（ `*` 任意串、`?` 单字符），刻意不引入正则库：

```cpp
static bool WildcardMatch(const wchar_t* pattern, const wchar_t* text)
{
    while (*text) {
        if (*pattern == L'*') {
            while (*pattern == L'*') pattern++;
            if (!*pattern) return true;
            while (*text && !WildcardMatch(pattern, text)) text++;
            return *text != L'\0';
        }
        else if (*pattern == L'?') { pattern++; text++; }
        else {
            if (towupper(*pattern) != towupper(*text)) return false;
            pattern++; text++;
        }
    }
    while (*pattern == L'*') pattern++;
    return *pattern == L'\0';
}
```

规则文件用 JSON（解析用轻量的 nlohmann/json 头文件库）：

```json
{
  "name": "temp落盘并写自启动",
  "sequence": [
    { "type": "ProcessCreate", "field": "processPath", "pattern": "*\\Temp\\*" },
    { "type": "RegSetValue",   "field": "target",      "pattern": "*\\Run\\*" }
  ],
  "window_ms": 3000,
  "action": "alert_and_kill"
}
```

序列规则的运行态：每个"规则 × 进程"维护当前阶段与截止时间，事件匹配当前阶段就推进，超窗则复位：

```cpp
struct Stage { std::string type, field, pattern; };
struct Rule  { std::string name, action; std::vector<Stage> stages; uint64_t windowMs; };
struct RuleState { size_t currentStage = 0; uint64_t deadline = 0; };

void RuleEngine::Process(const EdrEvent& ev)
{
    uint64_t now = GetTickCount64();
    for (auto& [name, rule] : g_rules) {
        RuleState& st = g_states[name + L":" + std::to_wstring(ev.pid)];
        if (st.currentStage > 0 && now > st.deadline) st.currentStage = 0;  // 超窗复位

        const Stage& stage = rule.stages[st.currentStage];
        if (!MatchStage(stage, ev)) continue;

        if (++st.currentStage < rule.stages.size()) {
            st.deadline = now + rule.windowMs;   // 推进到下一阶段
        }
        else {
            FireAlert(rule, ev);                 // 全部命中 → 告警 + 响应
            st.currentStage = 0;
        }
    }
}
```

### 5.3 响应动作：大脑下令，内核的手脚执行

`FireAlert` 做三件事：告警落盘（JSONL）、控制台输出、按规则动作执行拦截。拦截回内核执行——命令必须携带服务端私钥生成的 RSA 签名（服务端用 `BCryptSignHash` ，与驱动侧验签对称）：

```cpp
void RuleEngine::FireAlert(const Rule& rule, const EdrEvent& ev)
{
    json alert = { { "time", ev.timeNs }, { "rule", rule.name },
                   { "pid", ev.pid },    { "process", WtoUtf8(ev.processPath) },
                   { "target", WtoUtf8(ev.target) } };
    std::ofstream log(L"alerts.jsonl", std::ios::app);
    log << alert.dump() << std::endl;

    wprintf(L"[ALERT] %ls pid=%u path=%ls\n",
            ToWide(rule.name).c_str(), ev.pid, ev.processPath.c_str());

    if (rule.action == "alert_and_kill" || rule.action == "kill") {
        SendKillCommand(ev.pid);
    }
}

void SendKillCommand(DWORD pid)
{
    EDR_COMMAND_HEADER hdr{ EDR_COMMAND_MAGIC, EDR_CMD_KILL_PROCESS, sizeof(DWORD) };
    std::vector<BYTE> packet(sizeof(hdr) + sizeof(DWORD) + EDR_SIGNATURE_SIZE);
    memcpy(packet.data(), &hdr, sizeof(hdr));
    memcpy(packet.data() + sizeof(hdr), &pid, sizeof(pid));
    SignPacket(packet.data(), sizeof(hdr) + sizeof(DWORD),
               packet.data() + sizeof(hdr) + sizeof(DWORD));  // BCryptSignHash

    DWORD unused = 0;
    DeviceIoControl(g_device, EDR_IOCTL_KILL_PROCESS,
                    packet.data(), (DWORD)packet.size(), nullptr, 0, &unused, nullptr);

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d2fa120006ff95d.webp)
}
```

* * *

## 6\. 安全工程：驱动加固、验证与签名

EDR 驱动跑在别人电脑的内核里，它自己就是攻击面。这一层解决三个问题： **谁能碰我（访问控制）、我怎么证明命令可信（签名校验）、我怎么保证自己不闯祸（测试验证与签名加载）** 。

### 6.1 访问控制与命令签名

**第一道门：设备对象 ACL。** 用 `IoCreateDeviceSecure` 创建设备，SDDL 只放行 SYSTEM 与管理员组——普通进程连句柄都打不开：

```c
DECLARE_CONST_UNICODE_STRING(EdrDeviceName, L"\\Device\\MyEdr");
DECLARE_CONST_UNICODE_STRING(EdrDeviceLink,  L"\\DosDevices\\MyEdr");

// GA = GENERIC_ALL；只给 SYSTEM 和管理员
UNICODE_STRING sddl = RTL_CONSTANT_STRING(L"D:P(A;;GA;;;SY)(A;;GA;;;BA)");

status = IoCreateDeviceSecure(DriverObject, 0, &EdrDeviceName,
                              FILE_DEVICE_UNKNOWN, FILE_DEVICE_SECURE_OPEN,
                              FALSE, &sddl, NULL, &g_DeviceObject);
if (!NT_SUCCESS(status)) goto Cleanup;
IoCreateSymbolicLink(&EdrDeviceLink, &EdrDeviceName);
```

**第二道门：命令签名。** ACL 防不住管理员组里的恶意进程，所以驱动还要求：任何控制命令必须携带 EDR 服务用私钥生成的 RSA-2048 签名。内核只保存公钥，做"验签"这一半：

```c
NTSTATUS EdrVerifySignature(PVOID data, ULONG dataSize,
                            PUCHAR signature, ULONG sigSize)
{
    BCRYPT_HASH_HANDLE hash = NULL;
    NTSTATUS status = BCryptCreateHash(g_RsaAlg, &hash, NULL, 0, NULL, 0, 0);
    if (!NT_SUCCESS(status)) return status;

    BCryptHashData(hash, (PUCHAR)data, dataSize, 0);
    UCHAR digest[32];   // SHA-256
    status = BCryptFinishHash(hash, digest, sizeof(digest), 0);
    BCryptDestroyHash(hash);
    if (!NT_SUCCESS(status)) return status;

    // pPaddingInfo=NULL + BCRYPT_PAD_PKCS1 → PKCS#1 v1.5 签名
    return BCryptVerifySignature(g_RsaPubKey, NULL, digest, sizeof(digest),
                                 signature, sigSize, BCRYPT_PAD_PKCS1);
}
```

`g_RsaAlg` / `g_RsaPubKey` 在 DriverEntry 里由 `BCryptOpenAlgorithmProvider` + `BCryptImportKeyPair` 初始化，公钥以 `BCRYPT_RSAPUBLIC_BLOB` 形式编译进驱动。这样即使攻击者拿到了设备句柄、绕过了 ACL，发不出合法签名也改不了任何内核状态。

### 6.2 心跳与自检

信任是双向的：服务端也要确认驱动"还活着、没被搞"。我设计了一个签名心跳命令：服务每 5 秒下发一次，驱动回填健康信息——回调注册状态、缓冲水位、丢弃计数。任何一个数据异常（回调标志位被抹掉、丢弃数突增），服务端立即告警：

```c
typedef struct _EDR_HEALTH {
    ULONG ProcessNotifyRegistered;
    ULONG ObCallbacksRegistered;
    ULONG RegistryCallbackRegistered;
    ULONG RingItemCount;
    ULONG RingLostEvents;
} EDR_HEALTH;

// EdrExecuteVerifiedCommand 中新增分支：
case EDR_CMD_HEARTBEAT: {
    EDR_HEALTH health = { 0 };
    health.ProcessNotifyRegistered    = (g_ProcessNotifyRegistered != 0);
    health.ObCallbacksRegistered      = (g_ObRegistration != NULL);
    health.RegistryCallbackRegistered = (g_CmCookie.QuadPart != 0);
    health.RingItemCount              = g_Ring.ItemCount;
    health.RingLostEvents             = g_Ring.LostEvents;
    RtlCopyMemory(Irp->AssociatedIrp.SystemBuffer, &health, sizeof(health));
    *info = sizeof(health);
    return STATUS_SUCCESS;
}
```

### 6.3 测试验证

驱动出 bug 的代价是整机蓝屏，所以测试是我花时间最多的环节之一：

-   **Driver Verifier** ： `verifier /standard /driver MyEdr.sys` 开启标准测试集（特殊池、池跟踪、IRQL 检查、死锁检测），重启后在测试 VM 里跑完整功能用例。它帮我在开发期抓出两个真实 bug（第 7.5 节详述）：Minifilter PreOp 误用可分页内存、卸载竞态导致回调残留。
-   **静态检查** ：WDK 24H2 起 SDV 已停用，改用 CodeQL（官方查询套件），CI 里跑一遍再提测。
-   **反复装卸压测** ：连续 100 次 `sc stop/start` 卸载重装循环，全程 Driver Verifier 开启，无蓝屏才算通过。

### 6.4 签名与加载

-   **开发调试期** ：自签测试证书签名.sys → `bcdedit /set testsigning on` （测试机需关 Secure Boot），全程在专用 VM 里进行；
-   **发布路线** ：test signing → attestation 签名（EV 证书 + Partner Center）→ 正式场景 HLK/WHQL，这是第 8 节 Roadmap 的一部分。

### 6.5 PatchGuard 红线

x64 下 SSDT/IDT hook、内联补丁内核只读区会触发 PatchGuard 蓝屏。本项目全部能力基于受支持扩展点（第 3 节四类回调 + Minifilter），天然规避红线——这也是第 1 节把"只走官方接口"列为第一原则的原因。

* * *

## 7\. WinDbg 调试实录

这一节记录我用 WinDbg 双机（网络）调试的真实过程。环境：VM 目标机 + 宿主机 WinDbg， `bcdedit /dbgsettings net hostip:<host> port:50000 key:1.2.3.4` ，符号路径 `srv*C:\symbols*https://msdl.microsoft.com/download/symbols` 。

### 7.1 验证驱动加载

补充教训：早期我只看了 `sc query` 显示 RUNNING 就以为万事大吉，结果驱动根本没起来（启动失败但服务状态有延迟），白调试一个下午—— **lm /!drvobj / sc query 三处信息一致才算装对** 。

### 7.2 断点命中 DriverEntry 与回调注册

断点技巧： `DriverEntry` 在加载早期执行，普通 `bp` 可能因模块未加载而下断失败，我用 `bu MyEdr!DriverEntry` 延迟断点——模块一加载自动命中。

### 7.3 断在进程回调里，看真实事件

参数解读：进程回调签名是 `(PEPROCESS, HANDLE ProcessId, PPS_CREATE_NOTIFY_INFO)` ，x64 下三个参数分别在 rcx / rdx / r8。 `dt _PS_CREATE_NOTIFY_INFO @r8` 可以展开 CommandLine、ImageFileName 等字段，与我的事件结构里拷贝出的内容相互印证—— **能对上，才说明拷贝逻辑没有丢字段** 。

### 7.4 验证环形缓冲与用户态消费

验证技巧：先清空控制台输出，再连续启动三个程序（notepad、calc、cmd）——WinDbg 侧两次 `dt` 对比写偏移增量，用户态侧数出恰好三条进程事件，数量与时间戳都对上，链路才算验证完毕。

### 7.5 排错实录：Driver Verifier 抓出的两个真问题

**Bug 1：Minifilter PreOp 中使用可分页内存 → 蓝屏（IRQL 违规）**

现象：开启 Driver Verifier 后，高负载文件操作下偶发 `DRIVER_IRQL_NOT_LESS_OR_EQUAL` 。分析：Minifilter PreOp 回调可能运行在 APC_LEVEL（分页 I/O 路径可达 DISPATCH_LEVEL），此上下文禁止触碰可分页内存，而我在 PreOp 里调用了一个依赖可分页内存的辅助函数。定位过程：`!analyze -v` 指出崩溃地址在我的模块；`!irql` 显示当前 IRQL；回头查源码确认踩了"高 IRQL 触碰可分页内存"的经典红线。修复：事件缓冲与锁全部改为非分页池 + 自旋锁（即第 4.2 节的最终形态），并立下规矩—— **回调路径上只允许 `ExAllocatePool2(POOL_FLAG_NON_PAGED, ...)`** 。

**Bug 2：驱动卸载竞态 → 卸载后回调残留**

现象：反复"安装/卸载"测试后，卸载驱动仍偶发蓝屏。分析：Unload 里注销回调与事件投递之间存在竞态窗口——某个 CPU 上的回调正在写缓冲时，另一条路径把缓冲释放了。修复分三步，顺序写死在 `EdrFilterUnload` 里： **先注销回调（阻断新事件入口）→ 用自旋锁确认无在途写者（回调只在锁内写缓冲，锁可再次获取即写完成）→ 最后释放缓冲和设备** 。此后连续 100 次装卸压测（Driver Verifier 全程开启）无蓝屏。

### 7.6 调试杂记

-   **符号问题** ：驱动加载后 `lm m MyEdr` 若显示 `(no symbols)` ，多半是 PDB 路径没加进符号路径，`.reload /f MyEdr.sys` 强制重载一般能解决；
-   **日志纪律** ： `DbgPrintEx` 在高频回调里开销不小，我在事件回路上全部去掉了打印、只留错误分支—— **调试打印放在高频路径是性能杀手** ，观察事件流交给用户态控制台；
-   **条件断点** ：进程回调每秒触发数十次，普通断点根本没法用； `bp MyEdr!EdrOnProcessNotify ".if (dwo(@rdx) == 目标PID) {} .else {gc}"` 只在目标进程出现时停下；
-   **冻结观察** ：验证回调参数时配合 `!process 0 0` 找到目标 EPROCESS，用 `dt _EPROCESS` 展开字段与回调参数互证。

* * *

## 8\. 总结与展望

### 8.1 已完成闭环

四类回调 + Minifilter 采集 → 非分页池环形缓冲 + IOCTL 双向通道 → 事件归一 + 单事件/序列规则 → 告警与内核执行响应；配套驱动加固（ACL + 签名命令 + 心跳自检）、Driver Verifier 压测与 CodeQL 静态检查、test signing 全流程。整个项目"采集—传输—判定—响应"每一环都有源码级理解，调试过程中踩过的坑（IRQL 违规、卸载竞态、altitude 冲突）全部有记录可讲。

回头看，这个项目最大的收获不是某个模块，而是三句话被真正刻进了肌肉记忆： **回调里只入队** 、 **非分页 + 自旋锁是回调路径的唯一天条** 、 **注销必须与注册严格配对** 。

### 8.2 展望（明确没做 ≠ 不知道，下一步计划）

1.  **网络 WFP** ：用 callout 驱动实现出站连接的观测与阻断，补齐"断网响应"这条腿；
2.  **ETW-TI** ：微软威胁情报 ETW 的正规消费需要 ELAM 签名驱动或 AM-PPL 保护进程，个人项目暂无 ELAM 证书，计划以"用户态 PPL 消费（研究环境）+ 原理实现"的方式呈现；
3.  **BYOVD 情报检测** ：在镜像加载回调里接入公开的脆弱驱动情报数据，比对哈希检测"自带脆弱驱动"的高级套路；
4.  **性能与工程化** ：环形缓冲改为 Section 共享内存零拷贝、事件去重与背压、规则热更新管理面板。

* * *

## 附录：构建环境与部署命令

-   **开发环境** ：Visual Studio 2022 + Windows 11 WDK（24H2 起 SDV 已停用，静态分析用 CodeQL）；
-   **测试环境** ：VMware 虚拟机 + Win10/11 x64 测试机（关闭 Secure Boot、开启测试签名）， **绝不碰日常机器** 。

```bash

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9a424bef707bb2c7.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/42a5fd47c50c2fb4.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44be8391c5159572.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/db8e3afcfe27332b.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c985369743a96127.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/907c5f01dace11da.webp)
:: 测试证书与签名
makecert -r -pe -ss PrivateCertStore -n "CN=MyEdrTest" MyEdrTest.cer
signtool sign /v /s PrivateCertStore /n MyEdrTest /t http://timestamp.digicert.com MyEdr.sys

:: 目标机开启测试签名（管理员 + 重启）
bcdedit /set testsigning on

:: 安装 / 启动 / 停止
RUNDLL32.EXE SETUPAPI.DLL,InstallHinfSection DefaultInstall 132 MyEdr.inf
sc start MyEdr
sc stop  MyEdr

:: Driver Verifier（仅测试机！开完必须重启）
verifier /standard /driver MyEdr.sys
verifier /reset

:: 双机网络调试（目标机执行一次）
bcdedit /debug on
bcdedit /dbgsettings net hostip:192.168.1.10 port:50000 key:1.2.3.4
```

构建走 CI：GitHub Actions 的 windows-2022 runner 安装 WDK 后 `msbuild` 产出驱动与安装包，CodeQL 静态分析作为提测门槛，测试 VM 上的 Driver Verifier 压测作为发布门槛。
