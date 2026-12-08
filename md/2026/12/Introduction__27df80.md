---
title: Introduction
source: https://windows-internals.com/outside-in-protection-application-security-in-the-ai-era/?utm_source=rss&utm_medium=rss&utm_campaign=outside-in-protection-application-security-in-the-ai-era
source_host: windows-internals.com
clip_date: 2026-12-09T06:18:12+08:00
trace_id: 418006c2-f3e4-4394-93ca-1c2fa4852059
content_hash: db880e34c4dffc792d255c0728c0f3f8170d676137abefc7b0542916a66cc67c
status: synced
tags: []
series: null
feed_source: Yarden Shafir·Windows Internals
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43075244-d011-8115-83c8-cabeb0c18638
ioc: null
---

When I initially wrote this blog post there was no public information available on outside in protection. By the time of release, this [blog post](https://vespalec.com/blog/outside-in/) was published about it (probably a sign that I should edit a bit faster). There is some overlap in the content, obviously, but I still feel like this post is worth publishing, so here it is.

I don’t want to write about AI. I don’t want to write with AI. I don’t even want to use AI, and I resent the fact I’ll probably have to at some point. I resent even more the fact that once I start using it I will probably regret not using it earlier. But since I do still work in infosec, I can’t entirely ignore AI, as much as I might try. So, I’ll write about something that isn’t directly about AI, but will probably be used to secure AI agents (but not only them).

What this blog post is really about is the Windows security model, its limitations and how Microsoft is trying to improve it (some of it, at least).

The original security model in Windows is not exactly ideal for running potentially dangerous applications. It doesn’t make it easy to have per-app security controls since the security model is built around users and groups, and all the processes running under an interactive user share the same token, and therefore the same permissions. This model was very slightly improved with UAC, then improved a bit more with AppContainers, silos and other sandboxing features. But these solutions are still not perfect, and they have a significant gap when it comes to securing AI agents: they only protect the system from a potentially dangerous app but do nothing to protect the app from potentially dangerous processes running in the system, if those other processes aren’t also sandboxed.

AI agents present a unique challenge. On one hand, AI processes should be treated as dangerous, like browsers, PDF readers, etc. They are vulnerable to prompt injections and many other issues that make them a potential risk. On the other hand, AI agents themselves might be a target for attackers who want to steal data or inject malicious code into them, either to steal personal / professional data or to hide in the noise and avoid detection. This problem isn’t entirely new – browsers are already targeted by attackers looking for cookies, credentials or financial data, but AI agents put a new focus on the issue.

A few Windows changes in 26H2 look like they might be used to solve this, or at least try.

## AppContainer Integrity Level

The first change is that AppContainers no longer have to run with low integrity level. A parent process can use the new `PROC_THREAD_ATTRIBUTE` `ProcThreadAttributeContainmentConfiguration` with the data structure `SE_CONTAINMENT_CONFIGURATION` to create an AppContainer with a custom integrity level:

```cpp
typedef struct _SECURITY_CAPABILITIES
{
  PVOID AppContainerSid;
  PSID_AND_ATTRIBUTES Capabilities;
  ULONG CapabilityCount;
  ULONG Reserved;
} SECURITY_CAPABILITIES, *PSECURITY_CAPABILITIES;

typedef struct _SECURITY_CONTAINMENT_CONFIGURATION
{
  ULONG Size;
  union
  {
    ULONG Flags;
    struct
    {
       ULONG UseDefaultIntegrityLevel : 1;
       ULONG Reserved : 31;
    };
  };
  PVOID ExistingTokenHandle;
  SECURITY_CAPABILITIES SecurityCapabilities;
  ULONG AppContainerIntegrityLevel;
} SECURITY_CONTAINMENT_CONFIGURATION, *PSECURITY_CONTAINMENT_CONFIGURATION;

typedef struct _SE_CONTAINMENT_CONFIGURATION
{
  ULONG Version;
  PSECURITY_CONTAINMENT_CONFIGURATION Configuration;
  PVOID* AppContainerHandleList;
  ULONG AppContainerHandleCount;
} SE_CONTAINMENT_CONFIGURATION, *PSE_CONTAINMENT_CONFIGURATION;
```

A process can create an AppContainer with a custom integrity level by setting `UseDefaultIntegrityLevel` to 0 and `AppContainerIntegrityLevel` to the desired integrity level, as long as it is not higher than the parent process’.

I believe the main reason for this change is to allow some AppContainers more access to the filesystem as well as access to the desktop and UI resources. There are also changes in win32k to make sure UI privilege isolation still works and AppContainers won’t be able to interfere with other processes through UI objects even if they run at Medium IL or higher.

## Anti Tamper

The other new feature is Outside In Protection, also called Anti Tamper (both of these terms are used by Microsoft to describe the same feature, so I will use them interchangeably here as well). It allows restricting the access that a process can get to an object based on the application’s identity. So, two applications with a mostly identical token, that are running under the same user and have the same groups, privileges and integrity level, could receive different access to the same resource because they belong to different applications. This is similar to how process trust SIDs are used to guard protected processes and their resources, but without limiting the protection to processes signed by Windows or AntiMalware.

## Anti Tamper Components

### SID

New anti tamper SIDs uniquely identify applications to allow for per-app access control. These SIDs have a `SID_IDENTIFIER_AUTHORITY` value of `20`, and three of them are initialized for every process that is started with an anti tamper policy: an app identity SID, an app suite SID, and an app instance SID. The first two are calculated from information found in the process token, specifically in its `WIN://SYSAPPID` security attribute (this is why only packaged applications can use anti tamper) and the last one contains an incrementing number that is unique for each process.

As explained by James Forshaw [here](https://www.tiraniddo.dev/2024/06/working-your-way-around-acl.html), `WIN://SYSAPPID` is added to tokens of applications that have an application manifest (usually, but not always, packaged applications) and contains information about a applications identity. It’s primarily used in conditional access checks on files belonging to the application, like this one:

[![](https://windows-internals.com/wp-content/uploads/2026/11/image-1024x557.png)](https://windows-internals.com/wp-content/uploads/2026/11/image.png)

Using System Informer, you can see that `WIN://SYSAPPID` contains (up to) four pieces of information, three strings and one GUID:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/83f276d792e22b4f.png)](https://windows-internals.com/wp-content/uploads/2026/11/image-1.png)

Those four values are, in this order, package full name, app ID, package family name, and dynamic GUID (the last one doesn’t always exist). Until now, the package family name value wasn’t used by anything in the system, so it was ignored by [`RtlQueryPackageClaims`](https://ntdoc.m417z.com/rtlquerypackageclaims), the kernel function that queries the attribute and returns its values. The new `RtlQueryPackageClaimsEx` that was added recently returns all four values:

```
NTSTATUS RtlQueryPackageClaimsEx (
    _In_ PTOKEN Token,
    _Out_writes_bytes_to_opt_(*PackageSize, *PackageSize) PWSTR PackageFullName,
    _Inout_opt_ PSIZE_T PackageSize,
    _Out_writes_bytes_to_opt_(*AppIdSize, *AppIdSize) PWSTR AppId,
    _Inout_opt_ PSIZE_T AppIdSize,
    _Out_writes_bytes_to_opt_(*PackageFamilyNameSize, *PackageFamilyNameSize) PWSTR PackageFamilyName,
    _Inout_opt_ PSIZE_T PackageFamilyNameSize,
    _Out_opt_ PGUID DynamicId,
    _Out_opt_ PPS_PKG_CLAIM PkgClaim,
    _Out_opt_ PULONG64 AttributesPresent
);
```

During process initialization, and if the new process enables anti tamper, the new function `SeSetTokenTamperProtection` is called to create the three new SIDs. It reads the app ID and package family name (ignoring the first and last value) and uses them to calculate two SHA256 hashes: the app identity hash is calculated from the package family name and the app ID, and the app suite hash from the package family name only:

[![](https://windows-internals.com/wp-content/uploads/2026/11/image-3-1024x800.png)](https://windows-internals.com/wp-content/uploads/2026/11/image-3.png)

This screenshot is taken from `SepAppIdentityFromPackageInformation`, which is called by `SeSetTokenTamperProtection` to initialize the app identity and app suite SIDs. The second argument in both `SepAppIdentityFromHash` and `SepAppSuiteFromHash` is unused, which is why it is uninitialized here.

This would make it seem like only packaged applications, which have a `WIN://SYSAPPID` attribute, can be protected by anti tamper (or at least it seemed like that to me at first). But if this attribute is not found, `SepAppIdentityFromPackageInformation` still returns a success status, and `SeSetTokenTamperProtection` follows an alternative path, calling SepAppIdentityFromImageHash instead:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/932392da7560d0fb.png)](https://windows-internals.com/wp-content/uploads/2026/12/Screenshot-2026-12-06-212704.png)

The function calculates the hash of the application’s main image and the file ID that is returned from a call to `ZwQueryInformationFile` with an information class of `FileIdInformation`. Since this is a costly operation, the hash is saved in the file object’s extended attribute `$KERNEL.PURGE.ANTITAMPERIMAGEHASH` for faster access if it’s needed again. When following this code path, the process will not have an app suite SID, but since it is not currently used that doesn’t matter much.

The structure of the app ID and app suite SIDs is very similar: a `SID_IDENTIFIER_AUTHORITY` of `20`, and eight sub-authorities. The first sub-authority identifies the SID origin, and the others contain the first 28 bytes of the calculated hash, keeping the AppContainer package SID convention. In the app suite SID, the “origin” sub-authority is always `5`. In the app identity SID, the “origin” sub-authority will be `1` if it was derived from `WIN://SYSAPPID` data or `2` if derived from the main image hash.

Here is `SepAppIdentityFromHash`, which builds the app ID SID. I will not also show `SepAppSuiteFromHash` because it’s almost identical and it feels redundant:

[![](https://windows-internals.com/wp-content/uploads/2026/12/image-4-1024x755.png)](https://windows-internals.com/wp-content/uploads/2026/12/image-4.png)

The app instance SID is the easiest to explain. It has three sub-authorities, the first one is always 3 and the other two contain an 8-byte number (saved in `SepAntiTamperInstance`) that gets incremented for every new instance SID, making this SID unique for every process.

To summarize, the format of the three SIDs is:

-   App Identity SID: uses the template `S-1-20-[1/2]-A-B-C-D-E-F-G`
-   App Suite SID: uses the template `S-1-20-5-A-B-C-D-E-F-G`
-   App Instance SID: uses the template `S-1-20-3-A-B`

The kernel places those in the `AntiTamperSids` field, which is an array of `SID_AND_ATTRIBUTES`. You can query them with `NtQueryInformationToken` and the new information classes `TokenAppIdentitySid`, `TokenAppInstanceSid` and `TokenAppSuiteSid`.

### ACE

To support the new access checks, outside in protection defines two new types of Access Control Entries (ACEs). `SYSTEM_MANDATORY_APP_ACCESS_ALLOWED_ACE_TYPE` (`22`) corresponds to the structure `SYSTEM_MANDATORY_APP_ACCESS_ALLOWED_ACE` and `SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE` (`23`) corresponds to the structure `SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE`. The structures are nearly identical, containing an `ACE_HEADER`, access mask and SID. Or, in the case of `SYSTEM_MANDATORY_APP_ACCESS_ALLOWED_ACE_TYPE`, two SIDs that have an AND relationship between them. This might not sound too exciting, but it means that it is now possible to only allow a process to have access to a resource if it matches on two identities (for example, a process must run under the user “Bob” and be part of the package “Claude”), which was not possible under the classic Windows security model.

### MACL

MACL, or Mandatory Access Control List is a brand-new type of access control list (ACL), that expands the Windows security model towards having real mandatory access control (MAC).

Windows had some limited form of MAC since Windows Vista, known as [Mandatory Integrity Control](https://learn.microsoft.com/en-us/windows/win32/secauthz/mandatory-integrity-control) (MIC). Since MIC, every process must have an integrity level (stored in its token), which can be untrusted, low, medium, high or system. Other objects can have an integrity level, set in the SACL in their security descriptor, though most of them don’t have to and will have an implicit level of medium as a default. Windows enforces a simple set of rules around integrity levels: a process can’t read or write to a process with a higher integrity level and can’t write to other objects that have a higher integrity level than itself. There is also a “no execute up” policy used for COM classes. So, processes running under the same user account, in the same session and under the same groups, will still have different access to resources if their integrity level is different. The most common example is elevated vs. non-elevated user processes: non-elevated processes run with an integrity level of medium (unless they are sandboxed, in which case it will be low or untrusted), and processes elevated through “run as administrator” run with a high integrity level. It’s better than nothing, but MIC still only adds a bit of additional access control and doesn’t allow setting per-app permissions for applications running with the same integrity level.

Mandatory Access Control was expanded with the introduction of protected processes and trust SIDs, that allow restricting resource access based on protected process configuration. But to run as a protected process, an application has to be signed by Windows or by a verified anti-malware publisher, so this isn’t practical for most applications.

Outside In Protection expands MAC to include application identities. A MACL contains as array of mandatory allowed ACEs that define “rules” for the maximum access allowed to different identities. The MACL is configured by the kernel based on hard-coded rules and can’t be set or modified by the creator of the object, or anyone else for that matter, and they override any permissions that might be granted through an object’s DACL. For example, a process can have a security descriptor where the DACL allows `PROCESS_ALL_ACCESS` to the “Everyone” group. But if that process enables anti tamper and receives a MACL that only allows `SYNCHRONIZE` and `PROCESS_QUERY_LIMITED_INFORMATION` to the interactive user account, any attempt to request other access bits will fail. (this is just an example, I will show the actual access control rules later in this post).

When an object’s security descriptor is constructed, the MACL is built as an independent access control list. But the ACEs in it are then merged with the other ACEs that later form the SACL.

## Initialization

Anti tamper initialization happens at process creation. `PspAllocateProcess` reads the main image’s Image File Execution Options (IFEO) registry key and checks the value `AntiTamperOptions` for a required anti tamper policy. Each value in the enum `SE_ISOLATION_POLICY_OPTION` has two bits in the IFEO key: bit 0 is force enable and bit 1 is force disable. The creator of the new process can also request an anti tamper policy through the attribute `ProcThreadAttributeIsolationConfiguration` with type `SE_ISOLATION_CONFIGURATION`. The supported flags in the `SE_ISOLATION_POLICY_OPTION` enum are:

```
typedef enum _SE_ISOLATION_POLICY_OPTION
{
  SE_ISOLATION_POLICY_OPTION_PROTECTION_ENABLED = 0,
  SE_ISOLATION_POLICY_OPTION_BLOCK_DEBUGGING = 1,
  SE_ISOLATION_POLICY_OPTION_NEVER_INHERIT_FROM_PARENT = 2,
  SE_ISOLATION_POLICY_OPTION_ALLOW_INHERIT_FROM_ANY_IDENTITY = 3,
  SE_ISOLATION_POLICY_OPTION_SHARE_INSTANCE_WITH_CHILDREN = 4,
  SE_ISOLATION_POLICY_OPTION_REQUIRE_SIGNING = 5,
  SE_ISOLATION_POLICY_OPTION_REQUIRE_SIGNED_LIBRARIES = 6,
  SE_ISOLATION_POLICY_OPTION_BLOCK_UI_ACCESS = 7,
  SE_ISOLATION_POLICY_OPTION_BLOCK_EXTERNAL_HOOK = 8,
  SE_ISOLATION_POLICY_OPTION_BLOCK_HANDLE_ACCESS = 9,
  SE_ISOLATION_POLICY_OPTION_BLOCK_WINDOW_MESSAGES = 10,
  SE_ISOLATION_POLICY_OPTION_BLOCK_SYNTHETIC_INPUT = 11,
  SE_ISOLATION_POLICY_OPTION_MAX = 12,
} SE_ISOLATION_POLICY_OPTION, *PSE_ISOLATION_POLICY_OPTION;
```

If an anti tamper policy is requested, the flags are used to populate a `SE_ANTITAMPER_POLICY` structure (it contains the same values as the `SE_ISOLATION_POLICY_OPTION` enum but as bitmasks), inheriting some options from the parent process if needed. Then, `SeSetTokenTamperProtection` creates the anti tamper SIDs (as explained earlier), calculates a hash from them using `RtlSidHashInitialize` and saves it in the `AntiTamperSidHash` field in the token. The policy, instance SID, and a couple of other details get placed in a `SEP_ANTITAMPER_ENTRY` structure, which changed slightly between current builds (`26H2`) and preview builds (`27H2`):

```cpp
/* 26H2 version */
typedef struct _SEP_ANTITAMPER_ENTRY 
{
  RTL_DYNAMIC_HASH_TABLE_ENTRY HashEntry;
  ULONG64 ReferenceCount;
  PVOID AppInstanceSid;
  ULONG AntiTamperId;
  PSE_ANTITAMPER_POLICY Policy;
  PSEP_OBJECT_TYPE_ANTITAMPER_POLICIES ObjectTypePolicies;
} SEP_ANTITAMPER_ENTRY, *PSEP_ANTITAMPER_ENTRY;

/* 27H2 version */
typedef struct _SEP_ANTITAMPER_ENTRY
{
  RTL_DYNAMIC_HASH_TABLE_ENTRY HashEntry;
  ULONG64 ReferenceCount;
  PVOID AppInstanceSid;
  ULONG AntiTamperId;
  PSE_ANTITAMPER_POLICY Policy;
  PSEP_OBJECT_TYPE_ANTITAMPER_MACL ObjectTypeMacls;
} SEP_ANTITAMPER_ENTRY, *PSEP_ANTITAMPER_ENTRY;
```

This structure is saved into a session specific hash map of anti tamper entries, that is indexed by app instance SID and allows the kernel to quickly access the anti tamper policy of an application. The table heads are stored in `g_SessionAntiTamperArray`: it’s an array with 5 entries, allowing one hash map for session `0` and four for interactive sessions. Each anti tamper entry is identified by the instance SID and an anti tamper ID — a unique ID generated for each new policy, and when searching for a policy the kernel uses the app instance SID (or actually, a signature generated from it) as the signature to match on. This anti tamper entry is also linked to the token in the new `AntiTamperEntry` field.

The one field in the entry I haven’t explained yet (besides `ReferenceCount` but I assume that one is obvious) is `ObjectTypePolicies` (or `ObjectTypeMacls` in preview builds). That’s because at this stage, it is not yet initialized. This field contains the access control policy for the application’s objects (processes and threads) and gets initialized when those receive a security descriptor. When the `EPROCESS` object is almost ready, `SeAssignSecurity(Ex2)` is called to create a security descriptor for it. Since the process enables anti tamper, its process and thread objects must be protected and a MACL needs to be initialized. So, `SepGetMandatoryAccessControlList` is called to initialize one.

(For this part of the blog I’ll use the preview version of the structure, the one using `ObjectTypeMacls` and the data structure `SEP_OBJECT_TYPE_ANTITAMPER_MACL`. Mostly because my reverse engineering was primarily done on the preview build binaries and I don’t feel like cleaning up the 26H2 IDB to look nice for screenshots. But the functionality in both versions is very similar so it shouldn’t matter too much.)

`SepGetMandatoryAccessControlList` receives the object whose security descriptor will be set, but it only supports two object types: process and thread. It also receives a security context with the process primary token and impersonation token (if it is currently impersonating). If the token already has a MACL for the current object type set in its anti tamper entry, that will be retrieved and used. But since this is a new process with no existing MACLs, one has to be created with `SepConstructMandatoryAccessControlList`. As I said earlier, the process doesn’t get to choose the access other processes will have to its objects. The policy that will be set in the MACL is hard-coded in the array `SepBaselineObjectTypePolicies`, where each entry is a `SEP_OBJECT_TYPE_ANTITAMPER_POLICY` for a specific object type. At boot, the kernel initializes policies for process and thread object types with `PspSetProcessObjectTypePolicy` and `PspSetThreadObjectTypePolicy`. The policies, which will later be translated to a MACL, contain one or multiple SIDs and the access those will be allowed to the object. For example, here is (most of) `PspSetProcessObjectTypePolicy`:

[![](https://windows-internals.com/wp-content/uploads/2026/11/image-7-1024x834.png)](https://windows-internals.com/wp-content/uploads/2026/11/image-7.png)

A couple of these functions, `SeInitializeObjectTypeUserAppInstancePolicyEntry` and `SeInitializeObjectTypeEnumPolicyEntry`, internally reference placeholder values from `SE_ANTITAMPER_ENUM_SID` that will be replaced by a real SID later:

[![](https://windows-internals.com/wp-content/uploads/2026/11/image-8-1024x700.png)](https://windows-internals.com/wp-content/uploads/2026/11/image-8.png)

So, when a MACL is created for a process or thread that should be protected by anti tamper, this placeholder policy is read from the correct index in `SepBaselineObjectTypePolicies` and used to initialize a MACL, converting each of the entries to an ACE.

## Access Rights

The hard-coded access policy for process objects is:

|     |     |     |
| --- | --- | --- |
| **ACE index** | **SID** | **ACCESS_MASK** |
| 0   | Enum value AntiTamperEnumSidUser + AntiTamperEnumSidAppInstance | 0x1FFFFF  <br>(PROCESS_ALL_ACCESS) |
| 1   | SeProcTrustLiteAntimalwareSid (S-1-19-512-1536) | 0x1C1C11  <br>(SYNCHRONIZE \| WRITE_OWNER \| WRITE_DAC \| PROCESS_QUERY_LIMITED_INFORMATION \| PROCESS_SUSPEND_RESUME \| PROCESS_QUERY_INFORMATION \| PROCESS_VM_READ \| PROCESS_TERMINATE |
| 2   | SeProcTrustLiteWinTcbSid (S-1-19-512-8192) | 0x103D39  <br>(SYNCHRONIZE \| PROCESS_SET_LIMITED_INFORMATION \| PROCESS_QUERY_LIMITED_INFORMATION \| PROCESS_SUSPEND_RESUME \| PROCESS_QUERY_INFORMATION \| PROCESS_SET_QUOTA \| PROCESS_VM_WRITE \| PROCESS_VM_READ \| PROCESS_VM_OPERATION \| PROCESS_TERMINATE |
| 3   | SeAliasAdminsSid (S-1-5-32-544) | 0x101C01  <br>(SYNCHRONIZE \| PROCESS_QUERY_LIMITED_INFORMATION \| PROCESS_SUSPEND_RESUME \| PROCESS_QUERY_INFORMATION \| PROCESS_TERMINATE |
| 4   | SeLocalSystemSid (S-1-5-18) | 0x101D51  <br>(SYNCHRONIZE \| PROCESS_QUERY_LIMITED_INFORMATION \| PROCESS_SUSPEND_RESUME \| PROCESS_QUERY_INFORMATION \| PROCESS_SET_QUOTA \| PROCESS_DUP_HANDLE \| PROCESS_VM_READ \| PROCESS_TERMINATE |
| 5   | Enum value AntiTamperEnumSidUser | 0x101C01  <br>(SYNCHRONIZE \|PROCESS_QUERY_LIMITED_INFORMATION \| PROCESS_SUSPEND_RESUME \| PROCESS_QUERY_INFORMATION \| PROCESS_TERMINATE |
| 6   | SeWorldSid (S-1-1-0) | 0x101000  <br>(SYNCHRONIZE \| PROCESS_QUERY_LIMITED_INFORMATION ) |

And the policy for thread objects is:

|     |     |     |
| --- | --- | --- |
| **ACE index** | **SID** | **ACCESS_MASK** |
| 0   | Enum value AntiTamperEnumSidUser + AntiTamperEnumSidAppInstance: | 0x1FFFFF  <br>(THREAD_ALL_ACCESS) |
| 1   | SeProcTrustLiteAntimalwareSid (S-1-19-512-1536) | 0x1C1843  <br>(SYNCHRONIZE \| WRITE_OWNER \| WRITE_DAC \| THREAD_RESUME \| THREAD_QUERY_LIMITED_INFORMATION \| THREAD_QUERY_INFORMATION \| THREAD_SUSPEND_RESUME \| THREAD_TERMINATE) |
| 2   | SeProcTrustLiteWinTcbSid (S-1-19-512-8192) | 0x101E43  <br>(SYNCHRONIZE \| THREAD_RESUME \| THREAD_QUERY_LIMITED_INFORMATION \| THREAD_SET_LIMITED_INFORMATION \| THREAD_DIRECT_IMPERSONATION \| THREAD_QUERY_INFORMATION \| THREAD_SUSPEND_RESUME \| THREAD_TERMINATE) |
| 3   | SeAliasAdminsSid (S-1-5-32-544) | 0x100843  <br>( SYNCHRONIZE \| THREAD_QUERY_LIMITED_INFORMATION \| THREAD_QUERY_INFORMATION \| THREAD_SUSPEND_RESUME \| THREAD_TERMINATE) |
| 4   | SeLocalSystemSid (S-1-5-18) | 0x100843  <br>( SYNCHRONIZE \| THREAD_QUERY_LIMITED_INFORMATION \| THREAD_QUERY_INFORMATION \| THREAD_SUSPEND_RESUME \| THREAD_TERMINATE) |
| 5   | Enum value AntiTamperEnumSidUser | 0x100843  <br>( SYNCHRONIZE \| THREAD_QUERY_LIMITED_INFORMATION \| THREAD_QUERY_INFORMATION \| THREAD_SUSPEND_RESUME \| THREAD_TERMINATE) |
| 6   | SeWorldSid (S-1-1-0) | 0x100840  <br>( SYNCHRONIZE \| THREAD_QUERY_LIMITED_INFORMATION \| THREAD_QUERY_INFORMATION) |

When a MACL is created, the placeholder anti tamper enum SID values in the policy get translated to real SIDs based on the identity of the process being protected: `AntiTamperEnumSidUser` is translated to the interactive user SID from the process’ token, and `AntiTamperEnumSidAppInstance` gets set to the app instance SID.

So if a process enables anti tamper protection, only another process running under the same interactive user and the same application instance as itself can get full access to it. Another process running under the same user account, or even a process running as admin, system, or a protected process, will only be able to get partial access to the process.

## Access Checks

Object access checks are primarily done in `SeAccessCheck(Ex/WithHint)`. But anti tamper has some additional checks and verifications both before and after the security manager checks. When someone tries to open a handle to a process, the request first goes to `PsOpenProcess` (or `PsOpenThread` if opening a thread handle) which will grant the caller full access if it has `SeDebugPrivilge` … unless the target process is protected by anti tamper:

[![](https://windows-internals.com/wp-content/uploads/2026/12/image-6-1024x355.png)](https://windows-internals.com/wp-content/uploads/2026/12/image-6.png)

So even with `SeDebugPrivilege`, the caller still has to go through all the normal access checks. These happen in the security subsystem, in `SeAccessCheckWithHint`, in this order (this is a high level summary and I’m skipping some of the smaller details so don’t get nitpicky):

1.  Check `PreviousMode`: since kernel mode callers are exempt from access checks, a `PreviousMode` of `KernelMode` automatically allows all access
2.  Test if access checks are even needed, or if the requested access has already been granted or is granted automatically (for example, if the target object has no security descriptor)
3.  Trust level check: if the target object restricts access to non-protected processes, check that the caller has the correct protected process level
4.  Evaluate filtering ACEs: if there are conditional ACEs in the SACL, check if the process matches the condition
5.  Mandatory Integrity Control: check if the process is trying to access an object at a higher integrity level in a way that is not allowed
6.  **Mandatory access check: evaluate the conditions in the MACL**
7.  Check if the requesting process token enables a privilege that grants it the requested access
8.  If this is a LowBox token, check if it has a capability that grants it the requested access
9.  Check if the process’ token is the owner of the target object, as owners get some special access rights — this step includes some changes in recent builds due to the decoupling of AppContainers from integrity level, since AppContainers generally don’t get special owner permissions and this should now cover AppContainers at higher integrity levels as well
10.  Finally, check the DACL

Steps 3-6 are all “blocking” steps: if any of these steps determine that the requesting process doesn’t match the conditions set in the security descriptor, access to the object is denied. This is why, even if the DACL of an object gives full access to “everyone”, a process might be denied access to it if the object is protected by an anti tamper policy. Due to the order of checks even having a powerful privilege like `SeSecurityPrivilege` or `SeTakeOwnershipPrivilege` won’t help, as the request will be denied in step 6 so the token’s privileges will never be checked.

As is the case with all access checks since the Windows security model was created, a process can’t get a handle with only some of the access bits it requested. If any of the requested access bits are denied by any of these steps, the entire request is denied. But if a developer is not sure exactly what access bits it is allowed and want to avoid the trial-and-error, they can request `MAXIMUM_ALLOWED` (`0x02000000`) to receive the maximum access bits that the security descriptor allows them.

After these access checks there is still one more validation step before the caller receives the new handle, done in the process open procedure, `PspProcessOpen`:

[![](https://windows-internals.com/wp-content/uploads/2026/12/image-7-1024x227.png)](https://windows-internals.com/wp-content/uploads/2026/12/image-7.png)

`SeComputeMandatoryDeniedAccess` checks the MACL of the target process and returns the access bits that should be denied to the calling process. `PspProcessOpen` compares those to the access bits that were granted and, if the process was granted any access that should be denied to it, returns a failure code (the new `0xC00001C0` which is used in all anti tamper failure paths and will probably be named in the next released SDK). If the internal `PspBreakOnDeniedProcessOpen` variable is set, it will issue a debug break.

The check here seems to duplicate some of the work already done earlier and will make some of you wonder how can a handle be granted access bits that are denied by the MACL, unless there is a vulnerability in the access checks themselves?

This check mitigates against a process gaining unapproved access to a tamper-protected process by duplicating a handle from a process that has more access (for example, an admin process duplicating a handle from a system process). When calling [`DuplicateHandle`](https://learn.microsoft.com/en-us/windows/win32/api/handleapi/nf-handleapi-duplicatehandle) with flag `DUPLICATE_SAME_ACCESS`, the kernel skips normal access checks and creates a handle with the same access bits as the ones in the handle being duplicated. But process handle duplication still goes through `PspProcessOpen`, so here the kernel checks if the new handle contains access bits that it shouldn’t and if it does, denies the request.

## Additional Restrictions

As you saw in `SE_ISOLATION_POLICY_OPTION`, object access restrictions are just one part of outside in protection. Through other flags, the application can choose to block debugging, require that its binaries and libraries be signed, and restrict access to its UI objects. The last one expands [UI privilege isolation](https://en.wikipedia.org/wiki/User_Interface_Privilege_Isolation) and requires that information about a process anti tamper configuration is exported outside the kernel, to win32k.sys, since UI access is managed there, not in ntoskrnl.exe. While these are also worth some attention, they aren’t really new and this blog post is getting long so I will not go into any more details about them here.

## Examining a Process

Using [this](https://github.com/svespalec/OutsideIn) code by svespalec, I ran notepad.exe with anti tamper protection, then ran a query in a kernel debugger to check which processes in my system have an anti tamper entry:

```
dx @$cursession.Processes.Where(p => ((nt!_TOKEN*)(p.KernelObject.Token.Object & ~0xf))->AntiTamperEntry), d
@$cursession.Processes.Where(p => ((nt!_TOKEN*)(p.KernelObject.Token.Object & ~0xf))->AntiTamperEntry), d                
    [12440]          : Notepad.exe [Switch To]
    [12272]          : Notepad.exe [Switch To]
```

This returned two notepad processes, a parent and a child. Since this feature is very new, I don’t expect to see other processes use it yet, especially not on a virtual machine. Picking one of the two at random, you can see the anti tamper fields:

```yaml
dx @$notepad_token = (nt!_TOKEN*)(@$cursession.Processes[12440].KernelObject.Token.Object & ~0xf)
@$notepad_token = (nt!_TOKEN*)(@$cursession.Processes[12440].KernelObject.Token.Object & ~0xf)                 : 0xffffd00b83f122d0 [Type: _TOKEN *]
    [+0x000] TokenSource      [Type: _TOKEN_SOURCE]
    [+0x010] TokenId          [Type: _LUID]
    [+0x018] AuthenticationId [Type: _LUID]
    ...
    [+0x490] TokenFlags2      : 0x0 [Type: unsigned __int64]
    [+0x490 ( 0: 0)] IsInstaller      : 0x0 [Type: unsigned long]
    [+0x490 ( 1: 1)] IsAgentic        : 0x0 [Type: unsigned long]
    [+0x498] AntiTamperSids   : 0xffffd00b81e969d0 [Type: _SID_AND_ATTRIBUTES *]
    [+0x4a0] AntiTamperSidCount : 0x3 [Type: unsigned long]
    [+0x4a8] AgentIdDescriptor : 0x0 [Type: _SEP_AGENT_ID_DESCRIPTOR *]
    [+0x4b0] AntiTamperSidHash [Type: _SID_AND_ATTRIBUTES_HASH]
    [+0x5c0] AntiTamperEntry  : 0xffffd00b8263e290 [Type: _SEP_ANTITAMPER_ENTRY *]
    [+0x5c8] VariablePart     : 0xffffd00b83f12988 [Type: unsigned __int64]
```

You may notice the new isAgentic flag in the token above. This is related to other security improvements related to AI agents that I might write about in the future.

As expected, this token has three anti tamper SIDs:

```

dx ((nt!_SID_AND_ATTRIBUTES(*)[3])@$notepad_token->AntiTamperSids)->Select(s => s.Sid)
((nt!_SID_AND_ATTRIBUTES(*)[3])@$notepad_token->AntiTamperSids)->Select(s => s.Sid)                
    [0]              : 0xffffd00b81e96a00 [Type: void *]
    [1]              : 0xffffd00b81e96a28 [Type: void *]
    [2]              : 0xffffd00b81e96a3c [Type: void *]

!sid 0xffffd00b81e96a00
SID is: S-1-20-1-2553943859-514488194-1541669832-2383624575-395685212-3702585953-3458844653

!sid 0xffffd00b81e96a28
SID is: S-1-20-3-0-4098

!sid 0xffffd00b81e96a3c
SID is: S-1-20-5-2120849434-3058422726-3794638155-162400387-3658739049-93473334-3639170506
```

To compare the SIDs with another app, I ran notepad++.exe with an anti tamper policy. Since it is not a packaged application, notepad++.exe doesn’t have a `WIN://SYSAPPID` attribute:

[![](https://windows-internals.com/wp-content/uploads/2026/12/image-2-944x1024.png)](https://windows-internals.com/wp-content/uploads/2026/12/image-2.png)

And when I look at its token, it does have anti tamper SIDs, but only two of them (app ID and instance ID):

```
dx @$npp_token = (nt!_TOKEN*)(@$cursession.Processes.Where(p => p.Name == "notepad++.exe").First().KernelObject.Token.Object & ~0xf)
@$npp_token = (nt!_TOKEN*)(@$cursession.Processes.Where(p => p.Name == "notepad++.exe").First().KernelObject.Token.Object & ~0xf)                 : 0xffffe18ec69af060 [Type: _TOKEN *]
    [+0x000] TokenSource      [Type: _TOKEN_SOURCE]
    [+0x010] TokenId          [Type: _LUID]
    [+0x018] AuthenticationId [Type: _LUID]
    ...
    [+0x498] AntiTamperSids   : 0xffffe18ec68eea40 [Type: _SID_AND_ATTRIBUTES *]
    [+0x4a0] AntiTamperSidCount : 0x2 [Type: unsigned long]
    [+0x4a8] AgentIdDescriptor : 0x0 [Type: _SEP_AGENT_ID_DESCRIPTOR *]
    [+0x4b0] AntiTamperSidHash [Type: _SID_AND_ATTRIBUTES_HASH]
    [+0x5c0] AntiTamperEntry  : 0xffffe18ec68edaf0 [Type: _SEP_ANTITAMPER_ENTRY *]
    [+0x5c8] VariablePart     : 0xffffe18ec69af718 [Type: unsigned __int64]

dx ((nt!_SID_AND_ATTRIBUTES(*)[2])@$npp_token->AntiTamperSids)->Select(s => s.Sid)
((nt!_SID_AND_ATTRIBUTES(*)[2])@$npp_token->AntiTamperSids)->Select(s => s.Sid)                
    [0]              : 0xffffe18ec68eea60 [Type: void *]
    [1]              : 0xffffe18ec68eea88 [Type: void *]

!sid 0xffffe18ec68eea60
SID is: S-1-20-2-2486667272-3009226955-2997792241-3107174124-1052367541-3148533276-2492581047

!sid 0xffffe18ec68eea88
SID is: S-1-20-3-0-4099
```

As you can see, there is no app suite SID and the app ID SID has an “origin” sub-authority of `2`, indicating that it was calculated from the image hash. Since all the steps from here will show the same result for a packaged and non-packaged application, I will save you (and me) a few dozen lines of debugger output and only show the anti tamper data for notepad.

So, let’s look at the anti tamper entry of notepad:

```yaml
dx @$notepad_token->AntiTamperEntry
@$notepad_token->AntiTamperEntry                 : 0xffffd00b8263e290 [Type: _SEP_ANTITAMPER_ENTRY *]
    [+0x000] HashEntry        [Type: _RTL_DYNAMIC_HASH_TABLE_ENTRY]
    [+0x018] ReferenceCount   : 1 [Type: __int64]
    [+0x020] AppInstanceSid   : 0xffffd00b8263e2d0 [Type: void *]
    [+0x028] AntiTamperId     : 0x1 [Type: unsigned long]
    [+0x030] Policy           : 0xffffd00b7f86fce0 [Type: _SE_ANTITAMPER_POLICY *]
    [+0x038] ObjectTypeMacls  : 0xffffd00b807ac3f0 [Type: _SEP_OBJECT_TYPE_ANTITAMPER_MACL *]
```

As this is the first process in the system with an anti tamper policy, it gets an ID of `1`. Its policy is not too interesting to look at since the code only enables anti tamper and not any of the additional restrictions, so I’ll move on to the object type MACLs:

```rust
dx @$notepad_token->AntiTamperEntry->ObjectTypeMacls
@$notepad_token->AntiTamperEntry->ObjectTypeMacls                 : 0xffffd00b807ac3f0 [Type: _SEP_OBJECT_TYPE_ANTITAMPER_MACL *]
    [+0x000] IndexMap         [Type: unsigned char [256]]
    [+0x100] EntryCount       : 0x2 [Type: unsigned char]
    [+0x108] ObjectTypeMacl   : 0xffffd00b83ff0fd0 [Type: _ACL * *]

dx (nt!_ACL*(*)[2])@$notepad_token->AntiTamperEntry->ObjectTypeMacls->ObjectTypeMacl
(nt!_ACL*(*)[2])@$notepad_token->AntiTamperEntry->ObjectTypeMacls->ObjectTypeMacl                 : 0xffffd00b83ff0fd0 [Type: _ACL * (*)[2]]
    [0]              : 0xffffd00b7b9a29c0 [Type: _ACL *]
    [1]              : 0xffffd00b7b9a49a0 [Type: _ACL *]

!acl 0xffffd00b7b9a29c0 1
ACL is: 
ACL is: ->AclRevision: 0x2
ACL is: ->Sbz1       : 0x0
ACL is: ->AclSize    : 0xd4
ACL is: ->AceCount   : 0x7
ACL is: ->Sbz2       : 0x0
ACL is: ->Ace[0]: ->AceType: SYSTEM_MANDATORY_APP_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[0]: ->AceFlags: 0x0
ACL is: ->Ace[0]: ->AceSize: 0x38
ACL is: ->Ace[0]: ->Mask            : 0x001fffff
ACL is: ->Ace[0]: ->UserSid         : S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)
ACL is: ->Ace[0]: ->AppSid          : S-1-20-3-0-4098 (no name mapped)

ACL is: ->Ace[1]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[1]: ->AceFlags: 0x0
ACL is: ->Ace[1]: ->AceSize: 0x18
ACL is: ->Ace[1]: ->Mask : 0x001c1c11
ACL is: ->Ace[1]: ->SID: S-1-19-512-1536 (no name mapped)

ACL is: ->Ace[2]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[2]: ->AceFlags: 0x0
ACL is: ->Ace[2]: ->AceSize: 0x18
ACL is: ->Ace[2]: ->Mask : 0x00103d39
ACL is: ->Ace[2]: ->SID: S-1-19-512-8192 (no name mapped)

ACL is: ->Ace[3]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[3]: ->AceFlags: 0x0
ACL is: ->Ace[3]: ->AceSize: 0x18
ACL is: ->Ace[3]: ->Mask : 0x00101c01
ACL is: ->Ace[3]: ->SID: S-1-5-32-544 (Alias: BUILTIN\Administrators)

ACL is: ->Ace[4]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[4]: ->AceFlags: 0x0
ACL is: ->Ace[4]: ->AceSize: 0x14
ACL is: ->Ace[4]: ->Mask : 0x00101d51
ACL is: ->Ace[4]: ->SID: S-1-5-18 (Well Known Group: NT AUTHORITY\SYSTEM)

ACL is: ->Ace[5]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[5]: ->AceFlags: 0x0
ACL is: ->Ace[5]: ->AceSize: 0x24
ACL is: ->Ace[5]: ->Mask : 0x00101c01
ACL is: ->Ace[5]: ->SID: S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)

ACL is: ->Ace[6]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[6]: ->AceFlags: 0x0
ACL is: ->Ace[6]: ->AceSize: 0x14
ACL is: ->Ace[6]: ->Mask : 0x00101000
ACL is: ->Ace[6]: ->SID: S-1-1-0 (Well Known Group: localhost\Everyone)

!acl 0xffffd00b7b9a49a0 1
ACL is: 
ACL is: ->AclRevision: 0x2
ACL is: ->Sbz1       : 0x0
ACL is: ->AclSize    : 0xd4
ACL is: ->AceCount   : 0x7
ACL is: ->Sbz2       : 0x0
ACL is: ->Ace[0]: ->AceType: SYSTEM_MANDATORY_APP_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[0]: ->AceFlags: 0x0
ACL is: ->Ace[0]: ->AceSize: 0x38
ACL is: ->Ace[0]: ->Mask            : 0x001fffff
ACL is: ->Ace[0]: ->UserSid         : S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)
ACL is: ->Ace[0]: ->AppSid          : S-1-20-3-0-4098 (no name mapped)

ACL is: ->Ace[1]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[1]: ->AceFlags: 0x0
ACL is: ->Ace[1]: ->AceSize: 0x18
ACL is: ->Ace[1]: ->Mask : 0x001c1843
ACL is: ->Ace[1]: ->SID: S-1-19-512-1536 (no name mapped)

ACL is: ->Ace[2]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[2]: ->AceFlags: 0x0
ACL is: ->Ace[2]: ->AceSize: 0x18
ACL is: ->Ace[2]: ->Mask : 0x00101e43
ACL is: ->Ace[2]: ->SID: S-1-19-512-8192 (no name mapped)

ACL is: ->Ace[3]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[3]: ->AceFlags: 0x0
ACL is: ->Ace[3]: ->AceSize: 0x18
ACL is: ->Ace[3]: ->Mask : 0x00100843
ACL is: ->Ace[3]: ->SID: S-1-5-32-544 (Alias: BUILTIN\Administrators)

ACL is: ->Ace[4]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[4]: ->AceFlags: 0x0
ACL is: ->Ace[4]: ->AceSize: 0x14
ACL is: ->Ace[4]: ->Mask : 0x00100843
ACL is: ->Ace[4]: ->SID: S-1-5-18 (Well Known Group: NT AUTHORITY\SYSTEM)

ACL is: ->Ace[5]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[5]: ->AceFlags: 0x0
ACL is: ->Ace[5]: ->AceSize: 0x24
ACL is: ->Ace[5]: ->Mask : 0x00100843
ACL is: ->Ace[5]: ->SID: S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)

ACL is: ->Ace[6]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
ACL is: ->Ace[6]: ->AceFlags: 0x0
ACL is: ->Ace[6]: ->AceSize: 0x14
ACL is: ->Ace[6]: ->Mask : 0x00100840
ACL is: ->Ace[6]: ->SID: S-1-1-0 (Well Known Group: localhost\Everyone)
```

As expected, the token has two access control lists, one for process objects and one for thread objects. You can see here that the “placeholder” SIDs get populated with the user and application SIDs at runtime.

And finally, looking at the security descriptor of the process object:

```rust
!process 0n12440 0
Searching for Process with Cid == 3098
PROCESS ffffae85ae5a6080
    SessionId: none  Cid: 3098    Peb: 40e0be6000  ParentCid: 3020
    DirBase: a8b61000  ObjectTable: ffffd00b8222c480  HandleCount: 244.
    Image: Notepad.exe

!object ffffae85ae5a6080
Object: ffffae85ae5a6080  Type: (ffffae85a369ad10) Process
    ObjectHeader: ffffae85ae5a6050 (new version)
    HandleCount: 5  PointerCount: 196531

dx ((nt!_OBJECT_HEADER*)0xffffae85ae5a6050)->SecurityDescriptor & ~0xf
((nt!_OBJECT_HEADER*)0xffffae85ae5a6050)->SecurityDescriptor & ~0xf : 0xffffd00b7d243de0

!sd 0xffffd00b7d243de0 1
->Revision: 0x1
->Sbz1    : 0x0
->Control : 0x8814
            SE_DACL_PRESENT
            SE_SACL_PRESENT
            SE_SACL_AUTO_INHERITED
            SE_SELF_RELATIVE
->Owner   : S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)
->Group   : S-1-5-21-2879756791-890859572-2380426798-513 (no name mapped)
->Dacl    : 
->Dacl    : ->AclRevision: 0x2
->Dacl    : ->Sbz1       : 0x0
->Dacl    : ->AclSize    : 0x5c
->Dacl    : ->AceCount   : 0x3
->Dacl    : ->Sbz2       : 0x0
->Dacl    : ->Ace[0]: ->AceType: ACCESS_ALLOWED_ACE_TYPE
->Dacl    : ->Ace[0]: ->AceFlags: 0x0
->Dacl    : ->Ace[0]: ->AceSize: 0x24
->Dacl    : ->Ace[0]: ->Mask : 0x001fffff
->Dacl    : ->Ace[0]: ->SID: S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)

->Dacl    : ->Ace[1]: ->AceType: ACCESS_ALLOWED_ACE_TYPE
->Dacl    : ->Ace[1]: ->AceFlags: 0x0
->Dacl    : ->Ace[1]: ->AceSize: 0x14
->Dacl    : ->Ace[1]: ->Mask : 0x001fffff
->Dacl    : ->Ace[1]: ->SID: S-1-5-18 (Well Known Group: NT AUTHORITY\SYSTEM)

->Dacl    : ->Ace[2]: ->AceType: ACCESS_ALLOWED_ACE_TYPE
->Dacl    : ->Ace[2]: ->AceFlags: 0x0
->Dacl    : ->Ace[2]: ->AceSize: 0x1c
->Dacl    : ->Ace[2]: ->Mask : 0x00121411
->Dacl    : ->Ace[2]: ->SID: S-1-5-5-0-259984 Unrecognized SID

->Sacl    : 
->Sacl    : ->AclRevision: 0x2
->Sacl    : ->Sbz1       : 0x0
->Sacl    : ->AclSize    : 0xe8
->Sacl    : ->AceCount   : 0x8
->Sacl    : ->Sbz2       : 0x0
->Sacl    : ->Ace[0]: ->AceType: SYSTEM_MANDATORY_LABEL_ACE_TYPE
->Sacl    : ->Ace[0]: ->AceFlags: 0x0
->Sacl    : ->Ace[0]: ->AceSize: 0x14
->Sacl    : ->Ace[0]: ->Mask : 0x00000003
->Sacl    : ->Ace[0]: ->SID: S-1-16-8192 (Label: Mandatory Label\Medium Mandatory Level)

->Sacl    : ->Ace[1]: ->AceType: SYSTEM_MANDATORY_APP_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[1]: ->AceFlags: 0x0
->Sacl    : ->Ace[1]: ->AceSize: 0x38
->Sacl    : ->Ace[1]: ->Mask            : 0x001fffff
->Sacl    : ->Ace[1]: ->UserSid         : S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)
->Sacl    : ->Ace[1]: ->AppSid          : S-1-20-3-0-4098 (no name mapped)

->Sacl    : ->Ace[2]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[2]: ->AceFlags: 0x0
->Sacl    : ->Ace[2]: ->AceSize: 0x18
->Sacl    : ->Ace[2]: ->Mask : 0x001c1c11
->Sacl    : ->Ace[2]: ->SID: S-1-19-512-1536 (no name mapped)

->Sacl    : ->Ace[3]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[3]: ->AceFlags: 0x0
->Sacl    : ->Ace[3]: ->AceSize: 0x18
->Sacl    : ->Ace[3]: ->Mask : 0x00103d39
->Sacl    : ->Ace[3]: ->SID: S-1-19-512-8192 (no name mapped)

->Sacl    : ->Ace[4]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[4]: ->AceFlags: 0x0
->Sacl    : ->Ace[4]: ->AceSize: 0x18
->Sacl    : ->Ace[4]: ->Mask : 0x00101c01
->Sacl    : ->Ace[4]: ->SID: S-1-5-32-544 (Alias: BUILTIN\Administrators)

->Sacl    : ->Ace[5]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[5]: ->AceFlags: 0x0
->Sacl    : ->Ace[5]: ->AceSize: 0x14
->Sacl    : ->Ace[5]: ->Mask : 0x00101d51
->Sacl    : ->Ace[5]: ->SID: S-1-5-18 (Well Known Group: NT AUTHORITY\SYSTEM)

->Sacl    : ->Ace[6]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[6]: ->AceFlags: 0x0
->Sacl    : ->Ace[6]: ->AceSize: 0x24
->Sacl    : ->Ace[6]: ->Mask : 0x00101c01
->Sacl    : ->Ace[6]: ->SID: S-1-5-21-2879756791-890859572-2380426798-1001 (no name mapped)

->Sacl    : ->Ace[7]: ->AceType: SYSTEM_MANDATORY_ACCESS_ALLOWED_ACE_TYPE
->Sacl    : ->Ace[7]: ->AceFlags: 0x0
->Sacl    : ->Ace[7]: ->AceSize: 0x14
->Sacl    : ->Ace[7]: ->Mask : 0x00101000
->Sacl    : ->Ace[7]: ->SID: S-1-1-0 (Well Known Group: localhost\Everyone)
```

You can easily see the MACL in the process security descriptor, following the integrity level in the SACL.

I ran system informer, without loading its driver (since everything is allowed to a kernel driver) and tried to read the memory of notepad.exe:

[![](https://windows-internals.com/wp-content/uploads/2026/12/image-1024x886.png)](https://windows-internals.com/wp-content/uploads/2026/12/image.png)

System informer is running as admin and notepad.exe is running as a regular user process, but outside in protection doesn’t allow read permissions to admin processes, so the read operation fails. As mentioned [here](https://vespalec.com/blog/outside-in/), the “block debugging” flag seems to not be implemented yet so a standard user can use `NtDebugActiveProcess` to debug the process. Allowing `PROCESS_QUERY_INFORMATION` to the user account can also present problems since it allows opening the process token, though duplicating the token (which is required for impersonation) doesn’t keep the anti tamper fields in the new token so the ability to abuse this is very limited. Since so far very few people (to my knowledge) have looked at this feature, I’m sure other researchers will find more gaps in this design in the future.

## Conclusion

As the security landscape gets more complex, so do the defenses. It’s good to see the Microsoft security model get some much needed improvements and while the current model is far from perfect, it may help protect against most standard attacks against AI agents and other apps. Will it protect your system from AI agents? That’s a question for another post.
