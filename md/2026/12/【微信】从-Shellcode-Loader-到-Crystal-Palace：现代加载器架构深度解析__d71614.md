---
title: 【微信】从 Shellcode Loader 到 Crystal Palace：现代加载器架构深度解析
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485965&idx=1&sn=d49378b54df51f7d808d1fbbac9a7545&chksm=c56c98406e8c4268923eb8d666e723f84166edbcb0722f21698848e5cbc6b86d28b16648002b
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:30:53+08:00
trace_id: d4f0fb82-4990-46fd-a5ac-84dd0bd5773f
content_hash: 2dff24f62844fd7dabb8d25b5fe2437cd2a3f1575c6afc5c5ee8cb25346c2077
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-811d-9ebf-ec0212d6164f
ioc: null
---

> 原文标题： Shellcode Loaders: Advanced Execution & Evasion Tradecraft

> *我是 DebuggerMan，一名红队成员。这里是 shellcode 加载器的完整红队指南：经典 shellcode 加载器、反射 DLL 加载器（Stephen Fewer）、.NET 程序集加载器（CLR 托管、Assembly.Load）、分阶段与无阶段载荷、PIC 加载器，以及对 **Crystal Palace** 的深度剖析——Raphael Mudge 的 PIC 链接器、Tradecraft Garden、PICO 架构、spec 文件、IAT 挂钩、模块重载、NtContinue 入口转移、通过 Draugr 实现的调用栈伪造、Ekko 睡眠掩蔽、YARA 特征清除，以及真实世界的实现（Eden、KaplaStrike、StealthPalace）。全部对应到 MITRE ATT&CK。并附真实 APT 案例分析。*

* * *

## ■为什么加载器如此重要

我是 DebuggerMan，一名红队成员。你打造了完美的载荷，你的自定义 beacon 干干净净。但当你把它落盘、双击的那一刻，Windows Defender 把它吃了，SmartScreen 拦住了它，EDR 标记了这个进程，SOC 在你的 beacon 还没回连之前就收到了告警。

扔一个 `.exe` 上去直接运行——这条路死了，而且已经死了好多年。

现代环境是分层防御的：静态分析扫描磁盘上的每一个字节，AMSI 检查内存中的.NET 程序集和 PowerShell 脚本，ETW 把行为遥测喂给 EDR，内核回调监控进程创建、线程创建和映像加载。经典“写盘 → 执行”工作流的每一个环节都在监控之下。

加载器（loader）就是连接你的原始能力（shellcode、DLL、.NET 程序集）与目标环境执行之间的桥梁。它包办一切：解密、内存分配、API 解析、注入、清理，同时还要绕开环境抛来的每一层防御。

没有像样的加载器，你就没有行动。

成熟的加载器策略只有一个目标： **让你的能力在内存中跑起来，权限正确、调用栈干净、零残留，并且不触发检测。**

这意味着：

• 你的载荷从不以明文落盘

• 内存分配不会大喊“我是恶意软件”（没有 RWX，也没有无映像支持的私有提交内存）

• API 调用拥有合法的调用栈

• 加载器在执行后自我清理

• 睡眠期间 beacon 处于加密状态，对内存扫描器不可见

• 静态特征（YARA）匹配不上你的 PIC blob

本文覆盖操作员需要理解的所有加载器类型，并 **深度剖析 Crystal Palace**——这个改变了我们思考 PIC 加载器方式的框架。

* * *

## ■什么是加载器

从本质上说，加载器就是一段代码，它接收一个能力（shellcode、DLL、.NET 程序集）并在内存中执行它。最简单的加载器长这样：

```
// The most basic shellcode loader
void* mem = VirtualAlloc(NULL, shellcode_len, MEM_COMMIT, PAGE_EXECUTE_READWRITE);
memcpy(mem, shellcode, shellcode_len);
((void(*)())mem)();
```

它分配 RWX 内存，把 shellcode 拷进去，然后跳过去执行。它能用。它同时也是这个星球上最容易被检测的东西。

真实行动中的执行链是这样的：

```
Operator → Shellcode Loader → Decrypts Payload → Allocates Memory → 
Resolves APIs → Maps Sections → Fixes Relocations → Processes Imports → 
Calls Entry Point → C2 Beacon Running
```

这条链上的每一步都是一次被检测的机会，也是一次规避的机会。

* * *

## ■加载器类型总览

### 经典 Shellcode 加载器

最直白的加载器类型。它接收原始 shellcode（天生就是位置无关的）并执行它。经典模式：

```sql
// 1. Allocate memory
void* exec = VirtualAlloc(NULL, payload_len, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);

// 2. Copy payload
memcpy(exec, payload, payload_len);

// 3. Change permissions (avoid initial RWX)
DWORD oldProtect;
VirtualProtect(exec, payload_len, PAGE_EXECUTE_READ, &oldProtect);

// 4. Execute
HANDLE hThread = CreateThread(NULL, 0, (LPTHREAD_START_ROUTINE)exec, NULL, 0, NULL);
WaitForSingleObject(hThread, INFINITE);
```

**IOC**：带 `PAGE_EXECUTE_READ` 的私有提交内存、无映像支持的代码执行、起始地址指向私有内存的 `CreateThread` 、可疑的调用栈。

现代 shellcode 加载器会在其上再加几层：载荷的 XOR/AES 加密、执行前的沙箱检查、用 API 哈希解析导入、绕过用户态钩子的直接/间接系统调用，以及基于回调的执行（用 `EnumWindows` 、 `CertEnumSystemStore` 等代替 `CreateThread` ）。

### 反射 DLL 加载器（Stephen Fewer）

Stephen Fewer 的 **反射 DLL 注入** 技术是一个分水岭。它不依赖 `LoadLibrary` （那玩意儿由操作系统掌控、被 EDR 监控），而是让 DLL 自己加载自己。

DLL 导出一个名为 `ReflectiveLoader()` 的函数，它负责：

1\. **找到自己在内存中的基址** （从当前指令指针往回走）

2\. **解析自己的 PE 头** （DOS 头 → NT 头 → 节表）

3\. **为正确映射后的映像分配新内存**

4\. **把各节复制到正确的虚拟偏移**

5\. **处理重定位** （修正所有绝对地址）

6\. **解析导入** （遍历 PEB 找到已加载的 DLL 及其导出）

7\. **调用 TLS 回调** （如果有）

8\. **以 `DLL_PROCESS_ATTACH` 调用 DllMain**

加载器和载荷在 **同一个文件** 里。 `ReflectiveLoader()` 导出就住在 DLL 的 `.text` 节中。这就是\*\*覆盖式（stomped）\*\*模型——加载器是 beacon 自身的一部分。

```
┌─────────────────────────────┐
│        Beacon DLL           │
│  ┌───────────────────────┐  │
│  │  ReflectiveLoader()   │  │  ← Loader code lives here
│  │  (exported function)  │  │
│  └───────────────────────┘  │
│  ┌───────────────────────┐  │
│  │    Beacon Logic       │  │  ← C2 functionality
│  │    (check-in, tasks)  │  │
│  └───────────────────────┘  │
└─────────────────────────────┘
```

Cobalt Strike 从一开始就用这个模型。beacon DLL 里包含了它自己的反射加载器。生成载荷时，整个 DLL（加载器 + beacon）就是最终产物。

**局限**：加载器是静态的，同样的代码加载每一个 beacon，形成了稳定特征。到处是 RWX 内存。没有 IAT 挂钩能力。没有睡眠混淆。没有调用栈伪造。反射加载器在内存中与 beacon 并存——被扫描的面积更大。

### .NET 程序集加载器

这就是我们之前谈 Rubeus 时讨论过的加载器类型。当一个.NET 工具针对特定框架版本编译（例如.NET 4.7）时，在版本不同的机器上运行会失败，因为 Windows 在启动时会做严格的版本检查。

解决方案：把程序集加载到一个已经在运行的 CLR 里去。

```ruby
# PowerShell Assembly.Load
$bytes = [System.IO.File]::ReadAllBytes("C:\Tools\Rubeus.exe")
$assembly = [System.Reflection.Assembly]::Load($bytes)
$assembly.EntryPoint.Invoke($null, @(,[string[]]@("kerberoast")))
```

PowerShell 本身就已经有一个 CLR 在跑。用原始字节调用 `Assembly.Load()` ，你就绕过了操作系统层面的版本检查，由已经初始化的 CLR 负责执行。

Cobalt Strike 的 `execute-assembly` 就是这么干的——它启动一个牺牲进程，注入 CLR 引导代码，托管 CLR，然后在进程内加载.NET 程序集。

**Beacon Object Files（BOF）** 是一次进化：小小的 COFF 对象，直接在 beacon 进程内运行，完全不需要再开一个新进程。

### 分阶段与无阶段加载器

**分阶段（staged）**：初始载荷（stager）很小。它连上 C2 服务器，通过网络下载完整的 beacon。落盘体积小，但网络传输本身就是一个 IOC。

**无阶段（stageless）**：完整 beacon 从一开头就嵌在载荷里。文件更大，但不需要第二次网络连接。

```
Staged:    Small Stager → Network → Full Beacon
Stageless: [Loader + Full Beacon] → Execute
```

现代行动中通常更偏好无阶段。初始载荷的大小已经不是什么大问题，而干掉第二段网络通信可以减少 IOC。

### 位置无关代码（PIC）加载器

PIC 加载器是反射加载器的进化形态。它不再把加载器当作 DLL 的一部分（覆盖式模型），而是把加载器做成独立的 PIC blob，然后把 DLL 追加到它后面（前置式模型，也就是 Double Pulsar 风格）。

```
Stomped Model (Stephen Fewer):
┌──────────────────────┐
│   Beacon DLL         │
│   [Loader + Payload] │  ← Loader inside the DLL
└──────────────────────┘

Prepended Model (Double Pulsar):
┌──────────┐┌──────────┐
│  Loader  ││  Beacon  │  ← Loader is separate, DLL appended
│  (PIC)   ││  (DLL)   │
└──────────┘└──────────┘
```

前置式模型意味着：

• 加载器可以独立开发

• 换加载器不需要重新编译 beacon

• 加载器可以在加载完 beacon 后把自己从内存中清理掉

• 同一个 beacon DLL 可以套用不同的加载器

**Crystal Palace** 就在这里登场了。

* * *

## ■Crystal Palace 深度剖析

### Crystal Palace 是什么

Crystal Palace 是一个 **专门为位置无关代码设计的链接器**。它由 **Raphael Mudge** （Cobalt Strike 的原作者）创造，是 **Tradecraft Garden** 项目的核心。

用最简单的话说：Crystal Palace 把编译好的目标文件（COFF）取来，链接到一起，解析所有依赖，输出一个完全位置无关、可以从任意内存地址执行的 blob。

但这个描述低估了它。Crystal Palace 是一个 **面向切面编程（AOP）工具**，它把技战术（tradecraft）编织进 PIC 能力里。它把 **你的代码做什么** （能力）和 **它如何逃避检测** （技战术）拆开来。你用 C 写一个加载器，编译成目标文件，写一个描述如何链接和配置的 `.spec` 文件，Crystal Palace 就吐出一个可以直接部署的 PIC blob。

```
Source Code (.c) → Compile (mingw-w64) → Object File (.o) → Crystal Palace (link) → PIC Blob (.bin)
```

Crystal Palace 用 Java 编写，跑在 Linux 上（推荐 WSL），并且完全 **与 C2 无关**。它和 Cobalt Strike 配合得天衣无缝，但同样适用于 Havoc、Mythic（Xenon）、Adaptix、Sliver，或任何能产出 DLL 或 COFF 能力的框架。

### Tradecraft Garden

Tradecraft Garden 是 Crystal Palace 的配套项目，提供：

1\. **Crystal Palace**——PIC 链接器本体

2\. **The Garden**——一批现成的加载器示例，演示各种设计模式

The Garden 里是渐进式的例子：

• `simple_rdll` ——基础反射 DLL 加载器

• `simple_rdll_guardrail` ——带环境密钥的加载器（只在正确的环境中执行）

• `simple_rdll_masking` ——带资源掩蔽/加密的加载器

• `simple_rdll_stomping` ——用模块覆盖（module stomping）做内存规避的加载器

• `simple_rdll_hooking` ——面向睡眠混淆的模块化加载器，带 IAT 挂钩

• `simpleobj` ——COFF 能力加载器（而不是 DLL）

每个例子都建立在前一个之上，一次只教一个概念。目标是 **把 PIC 技战术拆解成自包含的单元**，让攻防两端的从业者都能看懂。

### 架构：COFF、PICO 与 Spec 文件

Crystal Palace 围绕三个核心概念运作：

**COFF（Common Object File Format）**：用 mingw-w64 编译 C 代码的产物。一个标准的 `.o` 目标文件，包含代码、数据、重定位和符号。

**PICO（Position-Independent Code Objects）**：Crystal Palace 的可执行 COFF 约定。PICO 是经过处理、变成位置无关的 COFF。PICO 与传统 Beacon Object File（BOF）不同——BOF 支持 Beacon 特有的约定（BOF C API、 `BeaconOutput` 等），而 PICO 是独立自足的。

PICO 相对于 DLL 的关键优势：

• 你完全清楚程序里有什么，拥有完全的控制权

• 体积小

• 代码（.text）和数据可以被放在 **内存中不相邻的区域**

• 可以应用 Crystal Palace 的二进制变换（ `+mutate` 、 `+optimize` 、 `+disco` ）

• 支持技战术分离——你的能力不知道规避的存在，你的规避也不知道能力的存在

**Spec 文件（.spec）**：Crystal Palace 的链接脚本。它们是定义 **如何** 组装各组件的粘合剂。spec 文件告诉 Crystal Palace 加载什么、怎么处理、应用哪些技战术，以及如何输出最终的 blob。

一个基础的 spec 文件：

```dockerfile
x64:
  load "bin/loader.x64.o"        # load the loader COFF
  make pic +gofirst              # turn it into PIC, go() is entry point
  dfr "resolve" "ror13"          # use ROR13 hashing for API resolution
  mergelib "libtcg.x64.zip"      # merge the shared library
  push $DLL                      # read the DLL being provided
  link "dll"                     # link it to the "dll" section
  export                         # export the final PIC
```

`dfr` 命令非常关键——它告诉 Crystal Palace 如何解析 PICO 用来做动态函数解析的 `MODULE$Function` 约定（例如 `KERNEL32$VirtualAlloc` ）。PICO 不按常规方式导入函数，而是使用这套命名约定，Crystal Palace 在链接时用指定的哈希算法把它解析掉。

`make pic` 命令从 COFF 中提取 `.text` 和 `.rdata` 节，合并起来，并解析所有重定位，从而产出位置无关代码。 `+gofirst` 标志确保 `go()` 函数被放在位置 0，也就是 PIC blob 的入口点。

### Crystal Palace 中的加载器类型

Crystal Palace 两种加载器模型都支持，但重点在\*\*前置式（Double Pulsar）\*\*模型：

**覆盖式（Stephen Fewer 风格）**：加载器代码覆盖 beacon DLL 的 `.text` 节的一部分。DLL 里的 `ReflectiveLoader()` 导出被替换成你的自定义加载器。加载器和 beacon 在同一个文件中。

**前置式（Double Pulsar 风格）**：加载器是独立的 PIC blob。beacon DLL 作为资源被追加在后面。运行时，加载器从自己的数据中读取 DLL，把它映射进内存，然后转移执行权。

```
┌───────────────────────────────────┐
│         Crystal Palace Output     │
│  ┌─────────────┐ ┌─────────────┐ │
│  │ Loader PIC  │ │ Beacon DLL  │ │
│  │ (code)      │ │ (encrypted  │ │
│  │             │ │  resource)  │ │
│  └─────────────┘ └─────────────┘ │
└───────────────────────────────────┘
```

DLL 作为资源嵌在 PIC blob 里，在链接时就已加密。运行时加载器解密它、映射它、执行它。beacon 跑起来之后，加载器可以释放自己的内存——它已经没用了。

### 从简单加载器到模块化加载器

从简单加载器演进到模块化架构，正是 Crystal Palace 威力的关键。

**简单加载器** 只做三件事：

1\. 读取内嵌的 DLL 资源

2\. 把它映射进内存（分配、复制节、修正重定位、解析导入）

3\. 以 `DLL_PROCESS_ATTACH` 调用 `DllMain`

**模块化加载器** 把关注点分开：

• **基础加载器**：负责 PE 映射

• **Setup 模块**：引导 PIC 服务、初始化技战术

• **挂钩 PICO**：常驻内存，拦截 API 以实现睡眠混淆

• **技战术 PICO**：可堆叠的模块（调用栈伪造、加密、环境限制）

Crystal Palace 的 `run` 命令让 spec 文件可以包含其他 spec 文件，从而实现真正的模块化：

```bash
# loader.spec
x64:
  load "bin/loader.x64.o"
  make pic +gofirst
  run "xorhooks_setup.spec"     # bring in setup module
  run "xorhooks.spec"           # bring in hooking tradecraft
  push $DLL
  link "dll"
  export
```

每个组件都独立开发、测试、调试。到链接时，Crystal Palace 把它们合并成单个 PIC blob。这就是核心洞见： **技战术与能力在源码中分离，但在链接时统一。**

### 通过 PICO 机制实现 IAT 挂钩

Crystal Palace 最强大的特性之一，是在导入解析阶段做 IAT 挂钩。

当加载器把 DLL 映射进内存时，它需要解析导入——在已加载的 DLL 中找到 `Sleep` 、 `VirtualAlloc` 、 `WaitForSingleObject` 这些函数的地址。Crystal Palace 的挂钩机制就拦截了这个过程。

工作方式：

1\. 加载器映射 beacon DLL，开始处理它的导入地址表（IAT）

2\. 对每个导入函数，加载器调用 `GetProcAddress` 找真实地址

3\. Crystal Palace 的 `_GetProcAddress` 钩子拦截这个调用

4\. `__resolve_hook()` ——一个在链接时生成的内建函数——检查这个函数名是否注册了钩子

5\. 如果存在钩子，就返回钩子的地址，而不是真实函数地址

6\. 此后 beacon 每次调用被挂钩的函数，实际调用的都是钩子

钩子在 spec 文件中注册：

```php
# Register a hook for WaitForSingleObject
addhook "KERNEL32$WaitForSingleObject" "_WaitForSingleObject"

# Filter hooks to only those needed by the current DLL
filterhooks $DLL
```

`filterhooks` 命令至关重要——它会遍历目标 DLL 的导入表，把 DLL 实际并不导入的已注册钩子移除，避免不必要的开销。

**为什么这对睡眠混淆很重要**：当 beacon 调用 `Sleep()` 或 `WaitForSingleObject()` 时，钩子拦截了它。钩子随后可以加密 beacon 的内存、设置正确的权限、等待指定时间、解密内存、恢复权限，然后返回——对 beacon 完全透明。beacon 根本不知道自己被混淆了。

这正是 Crystal Palace 实现中 `_WaitForSingleObject` 钩子所做的事：

```javascript
DWORD WINAPI _WaitForSingleObject(HANDLE hHandle, DWORD dwMilliseconds) {
    // 1. Encrypt beacon memory sections
    // 2. Change permissions to RW (hide executable code)
    // 3. Call real WaitForSingleObject (or Sleep via spoofed stack)
    // 4. Decrypt beacon memory sections
    // 5. Restore RX permissions
    // 6. Return to beacon
    return result;
}
```

挂钩 PICO 与 beacon 一起常驻内存。加载器自我释放之后，挂钩 PICO 会在 beacon 的整个生命周期内持续拦截调用。

要让这套机制生效，beacon DLL 必须真的通过 IAT 导入被挂钩的函数。如果 beacon 是自己遍历 PEB 找到 `WaitForSingleObject` （而不是用常规导入），那就没有 IAT 条目可供拦截。这就是为什么有些实现会强制生成一个真实导入：

```
// Force the compiler to generate an IAT entry
__declspec(dllimport) DWORD WINAPI WaitForSingleObject(HANDLE, DWORD);
```

### 模块重载（NtCreateSection + NtMapViewOfSection）

经典反射加载器用 `VirtualAlloc` 分配内存。这会产生\*\*私有提交（private commit） **内存——由进程动态分配的内存。EDR 和内存扫描器会标记可执行的私有提交内存，因为合法代码通常住在** 映像提交（image commit）\*\*内存里（背后有磁盘上的文件）。

模块重载（module overloading）通过把 beacon 加载进一个合法 DLL 的内存空间来解决这个问题：

1\. 在磁盘上 **找一个合适的 DLL** （足够大，且不关键）

2\. 用 `NtCreateSection` **从文件创建 section**——这正是 Windows 正常加载 DLL 时用的机制

3\. 用 `NtMapViewOfSection` **把 section 映射进进程**——此时内存变成\*\*映像支持（image-backed）\*\*的

4\. **用 beacon 的各节覆盖这个映射进来的 DLL**

5\. beacon 现在住在了看起来像是合法加载的 DLL 的内存里

```cpp
// 1. Open the DLL file
HANDLE hFile = CreateFileW(L"C:\\Windows\\System32\\mshtml.dll", ...);

// 2. Create a section (same as what LoadLibrary does internally)
HANDLE hSection;
NtCreateSection(&hSection, SECTION_ALL_ACCESS, NULL, NULL, 
                PAGE_READONLY, SEC_IMAGE, hFile);

// 3. Map it into our process
PVOID baseAddress = NULL;
NtMapViewOfSection(hSection, GetCurrentProcess(), &baseAddress, ...);

// 4. Now overwrite with beacon sections
// Copy .text, .data, .rdata, etc. from beacon into this memory
```

**没有 `LoadLibrary` 调用**——DLL 从未走正常加载流程，所以不会触发 `LdrLoadDll` 回调，也不会产生映像加载事件。这同时绕过了 `LoadLibrary` 会触发的 CFG（控制流保护）限制。

**KaplaStrike 的实现** 加了一个关键 OPSEC 改进：**.pdata 注册**。重载模块之后，它调用 `RtlAddFunctionTable` 注册 beacon 的异常处理数据（`.pdata` 节）。这意味着 beacon 发起 API 调用时，Windows 能正确地展开经过 beacon 的栈帧。调用栈看起来是合法的，因为展开数据已注册，且指向映像支持的内存。

### NtContinue 入口转移

加载器映射完 beacon DLL、修好重定位、解析完导入、装好钩子之后，它需要把执行权转移到 beacon 的入口点。这是一个关键时刻。

如果加载器直接调用入口点：

```
// Direct call - BAD
DllMain(baseAddress, DLL_PROCESS_ATTACH, NULL);
```

栈上的返回地址会指回加载器的内存。而加载器是 PIC，躺在无映像支持的私有提交内存里。beacon 生命期内的任何栈检查都会看到这个指向可疑内存的返回地址。

**NtContinue** 通过做一次 **上下文切换**、而不压入返回地址，来解决这个问题：

```objectivec
CONTEXT ctx;
RtlCaptureContext(&ctx);

// Set RIP to beacon's entry point
ctx.Rip = (DWORD64)beaconEntryPoint;

// Set RSP to our synthetic stack
ctx.Rsp = (DWORD64)fakeStack;

// Set DllMain arguments
ctx.Rcx = (DWORD64)baseAddress;      // hinstDLL
ctx.Rdx = DLL_PROCESS_ATTACH;         // fdwReason  
ctx.R8  = 0;                          // lpvReserved

// Transfer execution - no return address pushed
NtContinue(&ctx, FALSE);
```

但还有更多。合成栈里必须包含 `BaseThreadInitThunk` 和 `RtlUserThreadStart` 的伪造帧——这两个函数本该出现在每个合法线程调用栈的底部。

KaplaStrike 通过读取这些函数的展开数据（`.pdata` ）计算出精确的栈帧大小，然后在一个伪造的栈缓冲区里，把它们的返回地址写到正确的偏移位置。结果是：beacon 的调用栈终止的样子与合法线程一模一样，而且 **栈上任何返回地址都不指向加载器**。

`NtContinue` 触发之后，加载器在 beacon 的执行上下文中已经完全不可达。此时加载器可以安全地从内存中释放。

### 用 Draugr 做调用栈伪造

即使做了模块重载和 NtContinue 入口转移，仍有一个问题： **加载器自己在加载过程中会发起 API 调用**。对 `NtCreateSection` 、 `NtMapViewOfSection` 、 `VirtualProtect` 、 `RtlAddFunctionTable` 的调用全部源自加载器的无映像支持内存。如果 EDR 在这些调用发生的那一刻检查调用栈，它会看到一个无映像支持的调用者。

**Draugr** 是 Cobalt Strike Sleepmask-VS 项目中的调用栈伪造实现。它把 API 调用代理穿过合成的栈帧，让调用看起来来自合法代码。

Crystal Palace 让集成 Draugr 变得很简单。Eden 加载器演示了这一点：把 Draugr 的 PIC 版本直接嵌进加载器：

```bash
# Eden spec file (simplified)
x64:
  load "bin/loader.x64.o"
  make pic +gofirst

  # Load Draugr as PIC (not PICO - no VirtualAlloc needed)
  load "bin/draugr.x64.o"
  make pic
  link "draugr"

  push $DLL
  link "dll"
  export
```

把 Draugr 编译成 PIC（用 `make pic` 而不是 `make object` ），它就嵌进了加载器 blob 本体。加载 PICO 所需的 `VirtualAlloc` 也就不需要了。加载器发出的每一次 API 调用都可以经由 Draugr 代理，获得干净的调用栈。

Eden 加载器刻意让 callgate 与加载器本身解耦——这是出于模块化的设计。你可以只改 spec 文件就换用另一种栈伪造技术。整体思路是让加载器成为可互换能力的组合。

### 睡眠掩蔽（Ekko 风格）

睡眠掩蔽（sleep masking）解决一个关键问题： **当 beacon 在睡眠时（两次 C2 心跳之间的等待期），它的代码就明文躺在内存里，可被扫描。**

内存扫描器（Moneta、BeaconHunter、YARA 扫描）可以通过代码模式、字符串或配置在内存中识别出 beacon。睡眠掩蔽会在睡眠期间加密整个 beacon 映像，等 beacon 醒来时再解密。

**Ekko** （由 C5pider 开发，灵感来自 MDSec 的 Nighthawk）使用定时器队列回调配合 `NtContinue` 构造一条 ROP 链，它依次：

1\. 把 beacon 的内存权限从 RX 改为 RW

2\. 用 `SystemFunction032` （RC4）加密 beacon 映像

3\. 睡眠指定时长（ `WaitForSingleObject` ）

4\. 解密 beacon 映像

5\. 恢复 RX 权限

6\. 唤醒主线程

```cpp
// Simplified Ekko ROP chain
CreateTimerQueueTimer(&timer, queue, (WAITORTIMERCALLBACK)NtContinue, 
                      &ctxProtRW,   100, 0, WT_EXECUTEINTIMERTHREAD);  // RX → RW
CreateTimerQueueTimer(&timer, queue, (WAITORTIMERCALLBACK)NtContinue, 
                      &ctxEncrypt,  200, 0, WT_EXECUTEINTIMERTHREAD);  // Encrypt
CreateTimerQueueTimer(&timer, queue, (WAITORTIMERCALLBACK)NtContinue, 
                      &ctxSleep,    300, 0, WT_EXECUTEINTIMERTHREAD);  // Sleep
CreateTimerQueueTimer(&timer, queue, (WAITORTIMERCALLBACK)NtContinue, 
                      &ctxDecrypt,  400, 0, WT_EXECUTEINTIMERTHREAD);  // Decrypt
CreateTimerQueueTimer(&timer, queue, (WAITORTIMERCALLBACK)NtContinue, 
                      &ctxProtRX,   500, 0, WT_EXECUTEINTIMERTHREAD);  // RW → RX
CreateTimerQueueTimer(&timer, queue, (WAITORTIMERCALLBACK)NtContinue, 
                      &ctxSignal,   600, 0, WT_EXECUTEINTIMERTHREAD);  // Signal
```

整条链在一个 **定时器线程** 上执行——一个合法的 Windows 线程池工作线程。定时器线程拥有完全干净的调用栈，底部是 `BaseThreadInitThunk` 和 `RtlUserThreadStart` 。任何地方都没有无映像支持的返回地址。

在 Crystal Palace 实现中，睡眠掩蔽住在一个 **挂钩 PICO** 里，通过 IAT 拦截 `WaitForSingleObject` 。当 beacon 调用 `WaitForSingleObject` （或内部会调用它的 `Sleep` ）时，钩子触发 Ekko 链。

**StealthPalace** （MaorSabag 的 Adaptix C2 实现）更进一步：

• 基于 RC4 的 Ekko 睡眠混淆（不只是 XOR）

• 在 `WaitForSingleObject` 、 `WaitForSingleObjectEx` 、 `ConnectNamedPipe` 和 `FlushFileBuffers` 上挂钩

• 按节恢复权限（每节拿回自己正确的权限：`.text` = RX，`.data` = RW）

• 睡眠期间线程上下文伪造

**关键 OPSEC 提示**：用模块重载实现睡眠掩蔽时，`.pdata` 节和 `UNWIND_INFO` 结构在加密过程中必须 **被保留**。如果它们被加密，睡眠期间的任何栈回溯都会失败，因为展开数据不可读。Lorenzo Meacci 的 **InsomniacUnwinding** 技术正是为此而生：精准保留 PE 头、`.pdata` 和提取出来的 `UNWIND_INFO` 区域，其余的全加密。

### 清除 YARA 特征（+mutate、+disco、+optimize）

即便有了上面所有运行时规避，PIC blob 本身仍带静态特征。安全产品用 YARA 规则检测已知的加载器模式。Crystal Palace 提供三种二进制变换来打断这些特征：

**+optimize**：移除 PIC blob 中未使用的函数。如果你的加载器链接了一个含 50 个函数的库，但只用了 10 个，另外 40 个会被剥掉。输出更小，可供特征匹配的面积更小。

**+disco**：随机化 PIC blob 中函数的顺序。每次链接，函数都被放在不同位置。依赖函数相邻性或排序的模式特征就此失效。

**+mutate**：Crystal Palace 的代码变形器。它变换机器码本身——插入垃圾指令、重排独立的指令、替换为等价的指令序列。结果代码功能完全一致，但结构不同。

```
# Apply all transformations
x64:
  load "bin/loader.x64.o"
  make pic +gofirst +mutate +disco +optimize
  ...
```

这三种变换组合起来意味着：每次构建加载器，输出的 **结构都是唯一的**。针对特定字节序列的 YARA 规则永远无法稳定匹配。

Crystal Palace 还能为 PIC blob 中 **不变的部分** （变换动不了的部分） **生成高保真的 YARA 规则**。这对防御方很有用：你能准确知道哪些字节足够稳定，可以据其编写检测规则。对操作员来说，这告诉你加载器还有哪些部分需要额外关注。

### 真实世界实现

#### Eden 加载器（Cobalt Strike 团队）

Eden 是 Cobalt Strike 官方的 PoC UDRL，用 Crystal Palace 构建。它组合了：

• **页流式加载（page streaming）** （Raphael Mudge 把 beacon DLL 流式送入内存的技术）

• **Draugr 调用栈伪造** （来自 Sleepmask-VS，移植为 PIC）

Eden 演示了核心概念： **用 Crystal Palace 组合不同的“执行单元”来创造新型加载器**。Draugr 是以 PIC 形式嵌进加载器的，而不是运行时加载成独立 COFF。这样就省掉了加载 PICO 所需的那次 `VirtualAlloc` 。

Eden 刻意不是一个完全规避性的加载器——它使用 RWX 内存，也不跟踪 beacon 的堆。它是一个教学工具和概念验证。

```
# Building Eden
make clean; make
# Copy crystalpalace.jar to Cobalt Strike
# Load eden.cna into the client
# Payloads are now generated with Eden automatically
```

#### KaplaStrike（Lorenzo Meacci）

KaplaStrike 是面向 Cobalt Strike 的生产级 Crystal Palace 加载器，它实现：

• 通过 `NtCreateSection` + `NtMapViewOfSection` 做 **模块重载** （不调用 `LoadLibrary` ，没有 CFG 问题）

• 通过 `RtlAddFunctionTable` 做 **.pdata 注册**，获得干净的 beacon 栈帧

• **NtContinue 入口转移**，配合合成的 `BaseThreadInitThunk` / `RtlUserThreadStart` 帧

• 通过 Draugr 对加载器 setup 阶段的 **API 调用栈做伪造**

• **睡眠掩蔽** 完全由加载器处理（不使用 Cobalt Strike 内置 sleepmask）

• 通过 Crystal Palace 变换做 **静态特征清除**

Malleable C2 配置非常精简，因为加载器包办了一切：

```kotlin
stage {
    set cleanup "true";
    set sleep_mask "false";    # Loader handles this
    set obfuscate "false";
}
post-ex {
    set cleanup "true";
}
```

一个 CNA 脚本（ `NOUDRL.cna` ）会在 beacon DLL 进入流水线之前剥掉默认的反射加载器。从 `BEACON_RDLL_SIZE` 返回 `"0"` ，你就得到一个干净的原始 DLL，前面什么都没加。接着 Crystal Palace 的 spec 文件取这个原始 DLL，与 KaplaStrike 加载器链接，输出最终的 PIC blob。

```
make x64
./link spec/loader.spec cobalt_strike_raw.dll output.bin
# output.bin is the final PIC blob
# Execute with any shellcode loader
```

KaplaStrike 绕过了当时市面上顶级的 EDR 之一。它里面的每一项技术，都是为了对抗某个具体检测而存在的。

#### StealthPalace（MaorSabag 的 Adaptix C2）

StealthPalace 证明了 Crystal Palace 与 C2 无关。它为 **Adaptix C2** 构建，实现了：

• 载荷在链接时通过 Crystal Palace 指令用一个随机 **128 字节密钥** 加密

• 运行时：XOR 解密到一个临时的 `VirtualAlloc` 缓冲区，映射成布局正确的映像，然后安全擦除

• 在 `Sleep` 、 `ConnectNamedPipe` 、 `FlushFileBuffers` 和 `WaitForSingleObjectEx` 上触发 **基于 RC4 的 Ekko 睡眠混淆**

• **基于 PICO 的 IAT 挂钩**，在加载时拦截 `GetProcAddress` ，把目标 API 重定向到钩子表

• 睡眠后的 **按节内存权限恢复**

StealthPalace 还与 Adaptix 的 Service Extender 系统集成。一个安装脚本会挂钩 agent 构建流水线，让每个 agent DLL 在编译时自动被 Crystal Palace RDLL 包裹。

```
chmod +x install.sh
./install.sh --ax /path/to/AdaptixServer
# Restart teamserver - every agent now uses StealthPalace
```

### Crystal Palace 与 Cobalt Strike（UDRL 集成）

\*\*用户自定义反射加载器（UDRL）\*\*在 Cobalt Strike 4.4 中加入，让操作员完全掌控 beacon 的反射加载过程。Crystal Palace 通过 Aggressor Script 与之集成。

两个关键钩子：

**BEACON_RDLL_SIZE**：返回 `"0"` ，把默认反射加载器从 beacon DLL 中完全剥掉。

**BEACON_RDLL_GENERATE**：每次生成无阶段载荷时被调用。Crystal Palace 就在这里处理原始 beacon DLL 并套用自定义加载器。

```bash
# CNA Integration (simplified)
set BEACON_RDLL_SIZE {
    return "0";
}

set BEACON_RDLL_GENERATE {
    local('$beacon $arch');
    $beacon = $2;
    $arch = $3;
    
    # Load spec file
    $spec = [new CrystalPalace: script_resource("loader.spec")];
    
    # Apply spec to raw beacon
    $payload = [$spec run: $beacon, $null];
    
    return $payload;
}
```

导出载荷时，脚本控制台会显示：

```
[14:55:55] [*] Generating Payload: HTTP -- Arch: x64
[14:55:56] [LOADER] Applying Crystal Palace spec...
[14:55:56] [LOADER] Payload Size: 387060 bytes
[14:55:56] [*] Using user modified reflective DLL!
```

**Malleable C2 的重要注意事项**：使用 UDRL 时， `stage.allocator` 、 `stage.magic_pe` 、 `stage.obfuscate` 、 `stage.sleepmask` 这些设置会被写进 beacon 的运行时配置，但 **不会自动生效**。UDRL 必须自己实现这些行为。如果你的 Crystal Palace 加载器负责睡眠掩蔽，就把 profile 里的 `stage.sleepmask` 设为 `false` 。

**避免 fork and run**：Cobalt Strike 的 `powerpick` 这类后渗透能力会启动一个牺牲进程，并用 **默认** 反射加载器注入一个 DLL。这会把你好不容易用整个加载器消除掉的 IOC 全部请回来。在较新版本中，可以把 Crystal Palace 加载进客户端，改变后渗透 DLL 的注入与加载方式。但作为通则： **优先用 BOF 做内联执行，而不是任何跨进程方案。**

### Crystal Palace 超越 Cobalt Strike（与 C2 无关）

Crystal Palace 并不绑定 Cobalt Strike。任何能产出 DLL 或 COFF 的 C2 框架都能用它。

**Havoc**：自带反射加载器的开源 C2。你可以直接修改加载器源码，也可以把 Crystal Palace 当作外部链接步骤。

**Mythic（Xenon agent）**：Xenon 把 Crystal Palace 用作默认的反射 DLL 加载器。Xenon agent 代码里的 spec 文件告诉 Crystal Palace 如何构建 PIC：

```bash
x64:
  load "bin/loader.x64.o"
  make pic +gofirst
  dfr "resolve" "ror13"
  mergelib "libtcg.x64.zip"
  push $DLL
  link "dll"
  export
```

操作员可以在构建过程中，为 shellcode 输出类型换上自己的 Crystal Palace 加载器。

**Adaptix**：StealthPalace（上文已介绍）通过 Service Extender 演示了完整的 Crystal Palace 集成。

模式始终一样：从你的 C2 框架拿到原始 DLL，用 spec 文件送进 Crystal Palace，得到 PIC blob，用任意 shellcode runner 执行它。

* * *

## ■检测与 OPSEC 考量

防御方在看什么，以及每个操作员都该清楚什么：

**内存指标**：

• 带 `PAGE_EXECUTE_READ` 或 `PAGE_EXECUTE_READWRITE` 的私有提交内存——合法代码住在映像支持的内存里

• 无映像支持的可执行内存区域（内存背后没有磁盘文件）

• RWX 内存分配（在合法进程中几乎永远不该存在）

• 高熵段（等待解密的加密载荷）

• 映像支持内存中被修改的代码（覆盖后 SharedOriginal 标志丢失）

**调用栈指标**：

• 返回地址指向私有提交或无映像支持的内存

• 调用栈底部缺少 `BaseThreadInitThunk` / `RtlUserThreadStart`

• 调用栈与 `.pdata` 中的展开数据不一致

• 线程等待原因（直接 `Sleep` 调用是 `DelayExecution` ， `WaitForSingleObject` 是 `UserRequest` ）

**行为指标**：

• 对不常见 DLL 使用 `SEC_IMAGE` 标志调用 `NtCreateSection`

• 从非映像支持内存发出 `RtlAddFunctionTable` 调用

• 以 `NtContinue` 作为回调创建定时器队列（Ekko 特征）

• 睡眠周期中出现 `SystemFunction032` （RC4）调用

• 同一内存区域上快速的权限切换（RX → RW → RX）

**静态指标**：

• 针对已知加载器字节模式的 YARA 规则

• 内存中的 PE 头残留（即便覆盖过，也可能留下痕迹）

• 已知工具字符串（BokuLoader 硬编码值、Cobalt Strike 配置标记）

**OPSEC 规则**：

1\. 你的 shellcode 加载器（运行 PIC blob 的那个东西）和加载器本身同样重要。完美的 Crystal Palace blob 被糟糕的 shellcode runner 执行，照样被抓。

2\. 生产环境永远不要用默认反射加载器——它是攻防安全领域里特征最明显的玩意儿。

3\. 针对目标环境中的具体 EDR 做测试，而不只是 Defender。

4\. 没有调用栈伪造的睡眠掩蔽是不完整的——加密了内存但栈可疑，依然可疑。

5\. 没有 `.pdata` 注册的模块重载意味着 beacon 的 API 调用没有展开数据——栈回溯会失败或显得可疑。

6\. 避免 fork and run 后渗透——它会把你的加载器消除掉的每一个 IOC 都重新引入。

* * *

## ■参考与资源

**Crystal Palace 与 Tradecraft Garden**

• \[Tradecraft Garden 文档\] https://tradecraftgarden.org/docs.html — Raphael Mudge

• \[Harvesting the Tradecraft Garden\] https://rastamouse.me/harvesting-the-tradecraft-garden/ — Daniel Duggan (@\_RastaMouse)

• \[Modular PIC C2 Agents\] https://rastamouse.me/modular-pic-c2-agents/ — Daniel Duggan

• \[Debugging the Tradecraft Garden\] https://rastamouse.me/debugging-the-tradecraft-garden/ — Daniel Duggan

• \[Playing in the (Tradecraft) Garden of Beacon: Finding Eden\] https://www.cobaltstrike.com/blog/playing-in-the-tradecraft-garden-of-beacon — Cobalt Strike 团队

• \[Revisiting the UDRL Part 1\] https://www.cobaltstrike.com/blog/revisiting-the-udrl-part-1-simplifying-development — Cobalt Strike 团队

• \[COFFing out the Night Soil\] https://aff-wg.org/2025/09/10/coffing-out-the-night-soil/ — Raphael Mudge

• \[Tradecraft Orchestration in the Garden\] https://aff-wg.org/2025/12/01/tradecraft-orchestration-in-the-garden/ — Raphael Mudge

**实现**

• \[Eden Loader（GitHub）\] https://github.com/Cobalt-Strike/eden — Cobalt Strike 团队

• \[KaplaStrike（GitHub）\] https://github.com/kapla0011/KaplaStrike — Lorenzo Meacci

• \[Bypassing EDR in a Crystal Clear Way\] https://lorenzomeacci.com/bypassing-edr-in-a-crystal-clear-way — Lorenzo Meacci

• \[Unwind Data Can't Sleep — InsomniacUnwinding\] https://lorenzomeacci.com/unwind-data-cant-sleep-introducing-insomniacunwinding — Lorenzo Meacci

• \[Crystal-Loaders（GitHub）\] https://github.com/rasta-mouse/Crystal-Loaders — Daniel Duggan

• \[StealthPalace / Adaptix-StealthPalace（GitHub）\] https://github.com/MaorSabag/Adaptix-StealthPalace — MaorSabag

• \[BokuLoader（GitHub）\] https://github.com/boku7/BokuLoader — Bobby Cooke

**反射加载**

• \[Reflective DLL Injection\] https://github.com/stephenfewer/ReflectiveDLLInjection — Stephen Fewer

• \[Cobalt Strike 4.5 中的 UDRL 更新\] https://www.cobaltstrike.com/blog/user-defined-reflective-loader-udrl-update-in-cobalt-strike-4-5 — Cobalt Strike

**睡眠混淆与内存规避**

• \[Avoiding Memory Scanners\] https://www.blackhillsinfosec.com/avoiding-memory-scanners/ — Black Hills InfoSec

• \[Ekko Sleep Obfuscation\] https://github.com/Cracked5pider/Ekko — C5pider

• \[Module Stomping\] https://dtsec.us/2023-11-04-ModuleStompin/ — Nigerald

• \[Process Injection in 2023\] https://vanmieghem.io/process-injection-evading-edr-in-2023/ — Vincent Van Mieghem

**调用栈伪造**

• \[ETW Threat Intelligence and Hardware Breakpoints\] https://www.praetorian.com/blog/etw-threat-intelligence-and-hardware-breakpoints/ — Praetorian

**Mythic 集成**

• \[Xenon Agent OPSEC\] https://github.com/MythicAgents/Xenon/blob/main/documentation-payload/xenon/opsec/\_index.md — MythicAgents

* * *

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**

在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
