---
title: 【看雪】开源用户态反虚拟机检测--vmveil
source: https://bbs.kanxue.com/thread-294124.htm
source_host: bbs.kanxue.com
clip_date: 2027-01-02T22:21:10+08:00
trace_id: 7e534ab6-1aa7-4aeb-aa19-a47c9f0b609a
content_hash: cf723094e844f880de68edea81d4301c17ef3038731bb7f7b91d859edacefed4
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
notion_page_id: 44975244-d011-81b1-8d55-c5cd888b4172
ioc: null
---

> 项目地址：https://github.com/yunsjxh/vmveil （GPL-3.0，仅限授权环境下的兼容性研究与安全教学）

## 起因

做安全研究的人大概都遇到过这种场景：样本双击没反应，放进调试器里一看，第一件事是查 CPUID、查注册表、查有没有 VBoxGuest.sys，命中任意一条就直接退出。想看看它后面干什么，就得让它相信自己在真机上。

市面上现成的反反虚拟机工具不少，但多少有点"广撒网"的意思：装驱动、改全局配置、或者干脆在 Hypervisor 层做。我想要的东西更窄一点—— **只对注入的那个进程生效，纯用户态，不动系统**。于是有了 VMVeil。

它做的事一句话能说完：把一个 DLL 注进目标进程，把进程里所有能问到"我在哪"的路径全部接管，对虚拟机特征做隐藏或改值。目标自己一行代码都不用改。

## 检测面有多大

反虚拟机检测不是只有 CPUID 一招。做下来发现，VMAware / Pafish / al-khaser 这些工具加起来的检查项有七八十种，大致可以分成几类：

| 层面  | 检测方问什么 | VMVeil 怎么答 |
| --- | --- | --- |
| CPUID | 叶 1 ECX bit31 是否置位；0x40000000 的厂商串 | `int3` + VEH 截 CPUID，清位、清串、改品牌串 |
| 注册表 | VMware / VBox / QEMU 键；BIOS、SystemInformation、ProcessorNameString | 隐藏 / 等长替换 / 改写 |
| 文件与设备 | `\\.\VBoxGuest` 、 `vmhgfs.sys` 、VMware Tools 安装目录 | `NtCreateFile` 层隐藏 |
| 固件  | SMBIOS / ACPI 原始表里的 VMware, Inc. / VBOX | `GetSystemFirmwareTable` 与 ntdll 两条路都盖 |
| 模块 / 窗口 / 进程 / 服务 | vbguest、VMTools、VBoxTray | 枚举层隐藏 |
| 网络  | 虚拟网卡 OUI | 换成 Intel OUI，改网卡描述 |
| 磁盘  | ≤60GB 判虚拟机 | `GetDiskFreeSpaceEx` 与 `IOCTL_DISK_GET_LENGTH_INFO` 两路扩容量 |
| WMI | `Win32_BIOS` 序列号、核数、风扇 / 电压 / 温度类空类别 | 改 `fastprox!IWbemClassObject::Get` 的 vtable |
| 反反调试 | `NtQueryInformationProcess` 、 `NtYieldExecution` 、父进程、Job | 一律报"未调试"，父进程伪造成 explorer |
| 自身  | 注入的 DLL 在模块列表里露馅 | 对进程内可见视图伪装成 `System32\sfc_os.dll` |

坑最多、也最有意思的是 CPUID 这一层。

## 拦 CPUID 为什么不能像普通 API 一样 hook

`__cpuid` 在 Release 下被编译器内联成一条两字节指令 `0F A2` ，没有函数入口可以挂 MinHook。可选的路有三条：

1.  驱动层拦截 CPUID —— 这是最干净的，但 VMVeil 是纯用户态，不碰内核；
2.  TF 单步每条指令去查 —— 太慢，而且 TF 本身是反调试的靶子；
3.  把进程里所有可执行内存中 **指令边界上** 的 `0F A2` 改成 `CC 90` ，让 `#BP` 进 VEH，在 VEH 里执行真 CPUID、按策略改写寄存器、把 RIP 推过两字节。

选了第三条。第一版十行代码就出来了，跑起来处处是坑。

### 不能裸字节扫 0F A2

这两个字节可能出现在别人的操作数里： `call rel32` 的偏移、 `[rip+disp]` 的立即数……改到就崩。所以扫描得先反汇编（自己写了个长度反汇编器，只求 x64 指令长度准确），只在真正的指令起点上匹配 `0F A2` 。

### 补丁本身的时序问题

-   **顺序必须"先 CC 后 90"**。另一线程如果正停在原指令上：先撞到 CC 会被 VEH 接住并仿真；反过来会先执行 90（nop）再撞上没人处理的 CC，进程直接死。
-   **打补丁要挂起其他线程**，和 MinHook 一个道理，避免半截字节被取指。
-   **VEH 必须先挂好再打补丁**。
-   **跨页的站点不碰**：低 12 位是 0xFFF 的 CPUID，两个页的保护属性可能不一样，写一个字节就挂了。
-   **自己的模块必须排除**，否则 VEH 里调 `__cpuidex` 生成的 CPUID 又落回自己补丁上，无限递归。

### 一个细节：调用方开着 TF 时撞上 CC

这是后面做壳绕过时才吃透的。VMProtect 的检测里有一项：给线程置 TF（单步标志），然后执行 `rdtsc` / `cpuid` ——真机上 `#DB` 会报在 CPUID 之后（地址 +2），而虚拟机里可能不是。它还会检查 `#DB` 处那个字节是不是 `0x90` 。

VMVeil 的 CC 90 双字节正好要处理这件事：TF 打开时撞到 `CC` ，VEH 里 RIP 只能推到 `site+1` （那个 `0x90` 填充字节），让 CPU 自己单步它，这样 `#DB` 的异常地址正好是 `site+2` ，和真机一致。

特例撞上了真问题，结果刚好对。

## 热升级：让热点 CPUID 不再进内核

`int3` + VEH 一次要走一遍内核异常分发，几微秒。平时无所谓，直到 VMAware 的 TIMER 项出来：它拿另一个核上的软件计数器量 `cpuid` 和 `mfence` 的延迟比，阈值 2.75。走异常路径的 CPUID 延迟是它的几百倍，直接判虚拟机。

解法是 **热升级**：统计每个站点的 VEH 命中次数，超过阈值的站点，把它改造成 5 字节 `JMP` ，跳到一份运行时生成的跳板（ `src/cpuid_tramp.asm` 是模板）：

-   跳板头 41 字节是极短热路径：直接比 leaf / subleaf，命中就把缓存的 4 个寄存器结果装回去，约 10 条指令， **不陷内核、不调真 CPUID**；
-   未命中才走慢路径：调 C 函数算真结果、更新缓存、再回来；
-   布局按 64 字节对齐，热路径和"被覆盖的原指令 + 跳回"挤在同一个缓存行，尽量少取指；
-   跳板里两个 64 位立即数占位符（ `1122334455667788h` 这种），运行时回填成真实地址，整段模板拷走仍然有效。

只有"非壳站点"才允许升级。原因在最后一节。

## 代码是运行时才解密的：持续拦截

一次性扫描只能盖住注入那一刻已经在内存里的代码。壳和 JIT 的套路是：先把代码解密 / 生成到 RW 内存，再 `VirtualProtect` 成可执行——那些 CPUID 在扫描时根本还不存在。

所以又挂了两层：

-   `NtProtectVirtualMemory` / `NtAllocateVirtualMemory` 挂钩，区域一变可执行就把地址入队；
-   后台 worker 线程出队后扫描、补点；
-   可写又可执行（RWX）的区域进"热区"表，每 120ms 复扫一次，最多 50 次（约 6 秒），等它把代码写进来。

还有一层保护：补丁表和 VEH 里的二分查找依赖数组指针稳定，启动时就 reserve 好容量、只在挂起其余线程时插入，避免插入导致的重新分配让指针悬空。

## 和壳的拉锯：loader CRC 与延迟补丁

这是踩得最深的一段。

很多保护器（VMProtect、Themida、Enigma、Obsidium……）的 loader 会对自己段做 CRC。注入时把它们段里的 CPUID 一补，CRC 立刻对不上，壳弹 `File corrupted!` 退出。

策略是 **延迟补丁**：节名不是编译器 / 链接器标准节（`.text` `.rdata` `.data` `.pdata` `.rsrc` …）的可执行节，默认都当成壳的段，注入时先不补。等壳自己把它重新 `NtProtectVirtualMemory` 成可写可执行（此时 CRC 已经过了，虚拟机检测还没跑）之后，由前面说的通知机制补上。

`cpuid_defer_sections = auto` 不用写死任何保护器的名字。只认主模块和非 Windows 目录的模块，System32 里那些 `.ndr64` / `PAGE` 之类的系统节不算，免得白占延迟槽位。

## VMProtect 3.5：虚拟机检测是怎么被绕过的

最硬的骨头是 VMProtect。裸 VMware 里跑它加壳的程序，loader 直接弹：

> Sorry, this application cannot run under a Virtual Machine.

把它拆开看，检测逻辑有两段：

1.  `CPUID(1)` 的 ECX bit31 为 1 就继续查 `0x40000000` 是不是 `"Microsoft Hv"` 、 `0x40000003` EBX bit0 是否为 1（Hyper-V 根分区豁免），不是就报错退出；
2.  bit31 为 0 时走 TF 单步那条路，检查 `#DB` 处的字节是不是 `0x90` 。

看起来简单，实际绕的时候发现三个拦路虎：

**一、 `0F A2` 不在普通代码里。** VMP 虚拟化的代码，真正执行 CPUID 的是 `.vmp00` / `.vmp01` 段的 **VM CPUID handler**。按指令边界扫描扫得到，但 cookie 多：`.vmp01` 是文件自带数据的段，混着 LZMA 压缩数据，线性反汇编从这里扫出几十个"假 CPUID"，补上就把暂存数据改坏，loader 报 `Initialization error 2` 。

解决办法是按 handler 模板精确匹配： `0F A2` 之后 56 字节内要有 `81 /5` 的 `sub r/m, imm32` 且立即数是 `0x0C` ，还要有把结果写回 `[r+0C/08/04]` 的 `89 /r` 。这个特征命中的概率约 1e-10 每字节，实测零误报。顺带用" `0x0C` "这个常量也能反推出：VMP 的虚拟 CPUID 结果落在虚拟寄存器的 +0x0C 偏移上。

**二、`.vmp00` 解压期不能碰。** `.vmp00` 在文件里 raw 为 0，运行时解压填充，整个解压期间是 RWX。此时补点等于往正在被解压的压缩流里写字节，数据直接坏。必须等 loader 收尾把它恢复成不可写可执行——也就是前面说的"reset WRITABLE flag"——之后立刻同步扫。为什么是同步？因为 loader 返回后马上跳 OEP，payload 的 main 第一行就调 `VMProtectIsVirtualMachinePresent()` ，后台线程来不及。

于是 `NtProtect` 通知里加了一个同步分支：区域变可执行不可写、且属于壳段时，当场扫完再返回。

**三、CPU 指纹校验。** 这是最难查的一个：补完后进程不是弹 Sorry，而是直接崩， `rip=0` 、 `rax=0DEADC0DE` 。翻 VMP 3.5.1 的源码才明白：每个虚拟化函数入口做 CPU 一致性校验——loader 启动时逐 CPU 调 `__cpuid(1)` 算哈希 `(eax + (ebx & 0xffffff) + OSBuild<<7) ^ loader_data` ，运行时每个函数入口再算一次对比，不一致就 `mov eax, 0DEADC0DE; push 0; ret` 。

而 VMVeil 叶 1 伪装会补齐 EBX\[23:16\] 的逻辑核数，壳自己的原生 CPUID 没被补（在 `.vmp01` 里，没被我们打到），返回真机的 0——两边指纹对不上，崩。

解法很干脆：给壳段里的站点打标记（ `kSiteFlagShell` ），叶 1 伪装时 **不做核数补齐**，也 **不升级成热点跳板** （跳板会绕过 VEH 里同一套逻辑）。改了以后，崩溃消失。

这一轮下来，最终在虚拟机里验证的结果：

| 样本  | 加壳选项 | 裸 VM | 注入 VMVeil |
| --- | --- | --- | --- |
| Pack + CheckVM | 打包 + 检测虚拟机 | 弹 Sorry，无输出 | PASS 6/6，程序正常跑完 |
| Pack + CheckVM + CheckDebugger | 全开  | 同上  | PASS 6/6 |
| Pack（仅 SDK 检测） | 仅打包 | `VMProtectIsVirtualMachinePresent()=1` | 返回 0 |

## 其余几层怎么收尾

-   **自身模块隐身**：注入的 DLL 在 PEB LDR、 `GetModuleFileName` 、 `GetMappedFileName` 、 `Module32*` 、 `EnumProcessModules(Ex)` 里都显示成 `System32\sfc_os.dll` ；直接读 LDR / ToolHelp / 内存回溯的检查按白名单系统 DLL 放行。
-   **绕过 Win32 也没用**： `NtOpenKey` 、 `NtCreateFile` 、 `NtQueryValueKey` 、 `NtQuerySystemInformation` 、 `NtDeviceIoControlFile` 这些系统调用层同样隐藏，直接调 ntdll 也逃不掉； `NtQueryDirectoryObject` 顺带藏 Hyper-V 对象。
-   **WMI**：改 `fastprox!IWbemClassObject::Get` 的 vtable 槽 4， `Win32_BIOS` 的序列号 / 厂商 / 型号都能改； `Win32_Fan` 、 `Win32_VoltageProbe` 这类空了就判虚拟机的类别，伪造行；核数和磁盘容量也一起修正。
-   **固件补全**：ACPI 表不只过滤，还过滤 `WAET` 、合成 `WSMT` 、补 FACP 的 PM Profile、给每张表追加实机常见的 PNP 设备标识串——al-khaser 会拿这个和真机对。
-   **反反调试**：调试类查询、 `NtSystemDebugControl` 、内核调试器状态统一报未调试；父进程伪造成 explorer.exe；隐藏 Job 归属； `NtYieldExecution` 报未让出。

## 实测

| 靶子  | 结果  |
| --- | --- |
| VMAware | 46 项检查 0 检出，判 bare metal，5 次重复一致 |
| Pafish x64 | VM 检测项全过；剩 6 条交互式反沙箱项（要真人动鼠标 / 点确认框），不伪造 |
| al-khaser x64 | 原 24 条 BAD 全部转 GOOD；剩 3 条和本机权限 / 交互相关的反沙箱项 |
| VMProtect 3.5.0 | 三种加壳配置均 PASS，见上表 |
| 自带回归 `test_antivm.sh` | 133 PASS ALL PASS |

回归脚本在 `%TEMP%\antivm_test` 里造一套假的虚拟机痕迹（假 `VBoxGuest.sys` 、 `VBoxTray.exe` 进程 / 窗口、注册表键），用 `vmprobe.exe` 采基线，注入后对比，覆盖 host 层、ntdll 层、CPUID 自检、延迟补丁、GUI 拖放等段落。

## 能力边界

说清楚做不到什么，比列清单重要：

-   **纯用户态**。内核驱动、Hypervisor 层的检查（真实 CPUID 时序、MSR、内核结构）改不了。有内核权限的检测方仍然看得到虚拟机。
-   **不改外部进程**。任务管理器里的进程名、磁盘上的驱动文件、注册表的原始数据本身不动，只对注入的进程隐藏。
-   **挡不住代码自校验**。inline hook 会改目标进程里函数的头字节。VMProtect 的 VM 检测能绕过，但注入后 `VMProtectIsValidImageCRC()` 会返回 false（映像被补丁改过）；壳若启用 Loader CRC / Memory Protection，仍可能报 `File corrupted!`。
-   **交互式反沙箱不伪造**。要求真人动鼠标、点弹窗的检查是行为判定，伪造没意义。
-   只支持 x64。

## 最后

VMVeil 的代码量不大，核心是 `src/hooks_cpuid.cpp` （2500 行左右，一半是注释，记着每个坑为什么踩过）。它是个研究工具，不是安全边界，也不是万能钥匙。如果它让你看清某个样本在虚拟机里偷偷查了什么、又是怎么被绕过去的，那就够了。

VMAware效果  
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/a6b109a1257a3a61.webp)
