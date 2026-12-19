---
title: 【看雪】Windows 内核驱动 Fuzz 实战：kAFL + 结构感知（CLFS 与 bindflt 两例）
source: https://bbs.kanxue.com/thread-293950.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-19T21:54:45+08:00
trace_id: 3afbdb24-58d4-44f4-bca3-b20ed6e6fdbb
content_hash: 4ff3ee2bcea7c1ebe330036a924230881708ae7ab362893a68da4b8579105d7d
status: synced
tags:
  - 看雪
  - 漏洞分析
  - Frida
series: null
feed_source: 看雪·二进制漏洞
ai_summary: 用 kAFL 与自研结构感知 harness 在 Win11 24H2（26100.10253）上 fuzz `clfs.sys` 与 `bindflt.sys`：前者只撞到已知未修的 CVE-2024-6768，后者找到三类崩溃（其中两类为内核越界读）但均需管理员权限，重点在于走通“fuzz→定位→确认→定级”全链路。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43b75244-d011-81de-9ab5-d4ddcd7600e9
ioc:
  cves:
    - CVE-2022-37969
    - CVE-2023-28252
    - CVE-2024-6768
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 用 kAFL 与自研结构感知 harness 在 Win11 24H2（26100.10253）上 fuzz `clfs.sys` 与 `bindflt.sys`：前者只撞到已知未修的 CVE-2024-6768，后者找到三类崩溃（其中两类为内核越界读）但均需管理员权限，重点在于走通“fuzz→定位→确认→定级”全链路。
> 
> - **结构感知是前提：** 直接对 `.blf` 做字节变异只有 0.33% 能进解析（CRC 即挡死）；加上 8626 个字段表、CRC 重算、多容器模板与多字段联动后通过率升至 51~59%，edges 爬到 4,519、函数覆盖 31.5%→48.0%。
> - **环境硬条件：** Intel PT 必须物理机（嵌套虚拟化不可用）；UAC 未关会导致 `EnumDeviceDrivers()` 全返回 0、覆盖率卡在 1 edge；输入须写进 guest 的 ImDisk 内存盘 `R:`，因为 kAFL 快照会吞掉磁盘写、而 CLFS 用无缓冲 I/O 读不到。
> - **CLFS 归因：** crash 为 `0xC1F5/0x3A/0xC8`，对应 `CClfsLogFcbPhysical::FlushLog` 等待 200 次不收敛，与 Fortra 的 CVE-2024-6768 一致；给 QEMU 打 panic stub 补丁即可在 kAFL 内直接取得 bugcheck 参数；删掉 `SetEndOfLog` 触发点后从 `ADVANCE/FLUSHTOLSN` 仍打同一 bug，说明应按签名过滤而非删 op。
> - **bindflt 成果：** 23 分钟跑出 2.17M exec / 4,025 edges / 28 个 crash，24 个可复现，分 A（`OptLen/OptOff` 未校验致 `memmove` 越界读）、B（`Total=0` 无符号下溢）、C（忽略校验返回值致空指针）三类，崩溃点与公开 PoC 不同且版本更新。
> - **适用边界：** 需管理员/内核态入口、依赖跨轮状态、强并发竞态（快照重放时序不稳定）的场景都很难做；“能崩”不等于“有价值”，还要过权限、影响、是否已知三关。

## 摘要

本文记录了用 kAFL 搭配自研的结构感知 harness，在 Windows 11 24H2 的 2026 年 12 月更新版本（OS build 26100.10253）上，分别对 CLFS 驱动 `clfs.sys` 和绑定筛选器驱动 `bindflt.sys` 做覆盖率引导 fuzzing 的过程。CLFS 侧撞到的是已知且未修复的 CVE-2024-6768（并发操作把 FlushLog 的等待循环打超时，触发 0xC1F5 蓝屏），bindflt 侧找到三类崩溃、其中两类是内核越界读，但需要管理员权限才能触发；两边安全影响都有限，文章重点是把“从 fuzz 到定位、确认、定级”的整条路走通，并记下每一段遇到的问题和解法。

本文较长，可以直接让 AI 总结

* * *

## 1\. 背景

### 1.1 为什么 fuzz CLFS 与 bindflt

这两年 AI 很强，读代码、找漏洞点的能力让人印象深刻，但我注意到 fuzzing 并没有因此退出舞台。Google Project Zero 的 [《Fuzzers vs. AI: Comparing Fuzzilli and BigSleep on JavaScript Engines》](https://projectzero.google/2026/10/fuzzing-v-AI.html) 统计了 2026 年 4–9 月两套系统在 V8 上报告的漏洞：BigSleep（LLM agent）45 个、Fuzzilli（fuzzer）37 个，重叠只有约 25%；专门的复现实验里重叠约 60%。结论是两者互补、建议都跑。AI 更像是在“理解代码”，fuzz 则是在真实执行里撞出意外状态——两边找到的漏洞往往不是同一批。看完之后我就想自己试一次，看看在 Windows 内核这种黑盒、结构化输入密集的地方，fuzz 能走到哪一步。

选目标时我给自己划了三条线：输入要是结构化的二进制（有解析器可挖）、用户态能通过 API 把输入喂进去、有公开的 CVE / 补丁 / 分析可以对照（既能验证 harness，也能判断是不是新的）。按这个标准最后定了两个目标：

-   **`clfs.sys`**：通用日志文件系统（Common Log File System）。用户态用一组 CLFS API 创建、读写 `.blf` 日志文件，解析全在内核里——典型的“结构化二进制解析器”，而且普通用户就能操作；历史上出过不少 CVE（2022-37969、2023-28252 等）。
-   **`bindflt.sys`**：绑定筛选器驱动（bind filter），容器 / MSIX / App-V / WSL 的 bind mount 都走它；2026 年集中出了多个 CVE（UAF、堆溢出、越界读），入口是 `\BindFltPort` 的 batch 消息（“头 + 自描述偏移/长度”），很适合结构感知 fuzzing；公开资料只有一份盲变 PoC，想看看覆盖率引导能走多远。不过它的大部分操作需要管理员，安全影响天然受限。

### 1.2 为什么选 kAFL：QEMU-NYX + Intel PT + 快照 + 可结构感知

Fuzzer 选了 kAFL（基于 QEMU-NYX）。理由主要有几点：

-   **快照 + 快速 reload**：Windows 启动一次要几分钟，kAFL 的 fast_vm_reload 会把完整的内存和设备状态保存下来，每条输入执行完直接回滚，fuzz 速度才上得去。
-   **Intel PT 覆盖率**：在 guest 里用 PT trace 做边覆盖引导，不需要重新编译目标；配合自研 guest agent，可以直接在 guest 里调用驱动 API。
-   **可以自带 agent**：Windows 上没法像 Linux 那样直接喂 syscall，我们写了一个 in-guest agent（payload 协议 + 多种模式 + 持久页统计），通过 kAFL 的 hypercall 机制拿输入、上报覆盖率和 hprintf。
-   **结构感知**：payload 是我们自定义的二进制格式（mode + flags + ops + blob），kAFL 的变异器在种子基础上做 havoc；种子和字段表由我们按真实的 `.blf` / 消息结构生成。

### 1.3 目标与路线

整条路线大致是：搭靶场（Win11 24H2 镜像 + kAFL + agent）→ 给目标设计输入模型和种子 → 跑 → 看覆盖率、补种子和字段后再跑 → 崩溃后在 VMware 里的 Windows 虚拟机（Win11 24H2）上用 ptest 复现、看 minidump → 回 IDA 找根因。

* * *

## 2\. KAFL环境搭建

动手 fuzz 之前，先把靶场搭起来，从一台 Ubuntu 到“kAFL 能跑通官方 Windows 示例”；后面 CLFS / bindflt 的工作都是在这个基础上改的。

### 2.1 主机与 kAFL 安装

| 项目  | 配置  |
| --- | --- |
| 宿主系统 | Ubuntu 24.04.3 LTS |
| CPU / 内存 | 24 核 / 62 GB（i9-12900HX，支持 Intel PT） |
| kAFL | `/data/kAFL/kafl` ，版本 `v0.9.1-17-gb939b03` |
| 定制内核 | `6.8.0-nyx+` （带 Intel PT / Nyx 支持） |

安装依赖：

```bash
sudo apt install -y build-essential git cmake ninja-build pkg-config \
  python3 python3-pip python3-venv \
  libelf-dev libelf1 libglib2.0-dev libpixman-1-dev \
  zlib1g-dev libcapstone-dev libgtk-3-dev \
  nasm flex bison qemu-utils ntfs-3g nbd-client mingw-w64 unzip
```

装好后 `source /data/kAFL/kafl/env.sh` ， `kafl --help` 能看到帮助就算好了。

**一个硬限制：Intel PT 必须物理机。** kAFL 的覆盖率来自 Intel PT，而 PT 需要 CPU 和定制 KVM 的支持。我最早想省事，在虚拟机里跑 kAFL、把宿主机的 Intel PT 透传进去，试下来没能成功（嵌套虚拟化下 PT 基本不可用）。最后还是换到带 Intel PT 的物理机上才跑起来。要复现的话，先确认 CPU 支持 Intel PT、且是物理机。

其他几条环境上的坑：

-   kAFL 的 `kvm_intel` 在反复起停大量 VM 后可能失效（ `Cannot allocate main ToPA buffer` ），只能重启宿主解决；
-   `/tmp` 会随重启清空，重要产物都放 `/data/` ；
-   每次 `qemu-img snapshot -c` 都会让镜像变大。

### 2.2 Windows 11 24H2 镜像制作

第一种想法是用 Packer 做无人值守安装，Win11 在安装阶段各种崩（WinPE 崩溃重启、强制关机丢注册表写入……），折腾了一天没结果，最后改成 **手工装 + 图形界面**：

-   在 VMware 里新建虚拟机：BIOS（MBR）、SATA/AHCI 磁盘、4 vCPU、8 GB 内存、100 GB 单文件 vmdk、不装 VMware Tools；
-   用 Win11 24H2 的 ISO 装系统（"这台电脑无法运行 Windows 11" 用 `LabConfig` 注册表绕过），版本选专业版，建本地账户；
-   装完先做几件事：关休眠/快速启动、关 VBS/内存完整性/Hyper-V、 `bcdedit /set testsigning on` ；
-   把 vmdk 拷到 Ubuntu， `qemu-img convert` 转成 qcow2，再用普通 QEMU 验证能启动（ `-cpu host` 、 `if=ide` ）。这一步要赶在装 agent 之前做——装完自动登录和 agent 自启之后，普通 QEMU 就起不来了（见 2.4）。

这里有个小细节：装的时候用的 ISO 并不是最新版（是 24H2 的 jan-2025 版，build 26100.2894），装完联网让 Windows Update 把补丁打全，才升到我们最终用的 **26100.10253** （2026-12 更新）。所以如果手头只有老一点的 24H2 镜像，也可以装完再联网打补丁升级到最新，不用特意去找最新 ISO。升到最新之后再把 Windows Update / Defender 关掉，减少干扰。

NVMe/PVSCSI 的磁盘会 0x7B 蓝屏（要选 SATA/AHCI）； `qemu64` CPU 模型缺指令集，要用 `-cpu host` ；VBS 没关会直接把宿主带崩； `testsigning` 要重启后才生效。

镜像里还要放 driver 和 agent：因为这台 VM 没网，用一块 2 GB 的 FAT32 盘当"共享盘"把文件塞进去，在 guest 里跑 `prepare-guest.ps1` （导证书、注册驱动服务、写 Startup 启动项、配自动登录），重启后验证：

```
sc query kAFLvulnerabledriver   :: STATE: 4 RUNNING
bcdedit /enum {current}         :: testsigning Yes
```

**最关键的坑是 UAC**：Win11 默认开 UAC，自启的 agent 是非提权进程， `EnumDeviceDrivers()` 返回的驱动基址全是 0，提交给 kAFL 的 PT 范围就变成了空页，日志报 `libxdc error: empty filter configuration` ，覆盖率永远停在 1 edge。离线把 `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\EnableLUA` 改成 0 之后才正常。

### 2.3 设置 RDP、SSH、免密与自动登录

这台 VM 没有网，但需要能远程操作和自动化测试，所以配了两套远程入口：

-   **RDP**：注册表把 `fDenyTSConnections=0` 、 `TermService` 设为自启、关防火墙；QEMU 启动时加端口转发 `hostfwd=tcp::33389-:3389` ，然后用 Windows 的 `mstsc` 连 `localhost:33389` 。这一步主要用来装机、看桌面、手动改配置。
-   **SSH**：把 `OpenSSH-Win64` 放进镜像，guest 里执行 `install-sshd.ps1` 并 `sc.exe config sshd start= auto` ；把公钥放到管理员专用的 `C:\ProgramData\ssh\administrators_authorized_keys` ，用 `icacls` 收紧权限。之后就能直接 `ssh test@host` 跑 ptest 和循环测试，不用再点 RDP。
    -   两个小坑：PowerShell 里 `sc` 是 `Set-Content` 的别名，要写 `sc.exe` ；管理员账号的公钥不是放 `~/.ssh/authorized_keys` 。
-   **自动登录**：kAFL 启动后要自己进桌面、把 agent 跑起来，所以在 Winlogon 里配了 `AutoAdminLogon / DefaultUserName / DefaultPassword` ，这一步和 SSH 一起由 `prepare-guest.ps1` 完成。

### 2.4 镜像交给 kAFL 之后，普通 QEMU 就起不来了

镜像一旦配好自动登录和 agent 自启（这些都是给 kAFL 准备的），再用普通 QEMU 去启动它，就会在开机一会儿之后冻住。原因不在镜像：agent 自启后会执行 ring3 的 `VMCALL` （Nyx hypercall），而普通 QEMU 不认识这个 hypercall，VM 就停在那里了。

所以这张镜像只能用 `kafl fuzz` （kAFL 的 QEMU-NYX）来跑；想验证它是否正常，也只能用 `kafl fuzz` 看 2.6 的三条标准。如果确实要用普通 QEMU 看桌面或调试，就得先把 agent 自启关掉，或者用没装 agent 的原始镜像。

### 2.5 打快照

镜像层面的状态用 `qemu-img` 管理：

```bash
qemu-img snapshot -c <名字> win11.qcow2     # 打快照
qemu-img snapshot -l win11.qcow2            # 列出
qemu-img snapshot -a <名字> win11.qcow2     # 回滚
```

我的用法是：先给"装好 SSH/自动登录/agent"的干净状态打一个基础快照，之后每改一版 harness（agent 二进制、种子、驱动文件）就在镜像里更新文件、再打一个新快照；快照会让镜像逐渐变大，但回滚很快，试坏一版可以立刻退回去。

还有一条更现实的原因： **QEMU 经常是被强行打断的**。在 kAFL 这套打过补丁的 KVM 下，Windows 基本没法干净关机（正常关机经常卡住，日志里是 `KVM: unknown exit reason 113` ），大多数时候只能直接 `pkill` / `kill -9` 把 qemu 杀掉。这种强杀随时可能让镜像里的 NTFS 变脏、甚至把文件系统写坏，所以我们的习惯是—— **改镜像之前先打快照，试完不管好坏都留一份能回滚的快照**；真坏了就 `qemu-img snapshot -a` 回到上一个，再不行用 `ntfsfix -d` 清脏标志。

两点注意：离线改镜像前要确保没有 QEMU 在用（否则 `qemu-nbd` 会因写锁打不开）；非正常关机后 NTFS 可能带脏标志，挂载前先 `ntfsfix -d` 。

另外 kAFL 运行时还有一层自己的"快照"（ `fast_vm_reload` ，把内存/设备状态存在每个 workdir 的 `snapshot/` 下），和镜像快照不是一回事。

### 2.6 用官方示例跑通验证

最后一步是拿 kAFL 自带的 Windows 示例验证整条链路。复制 `examples/windows_x86_64` → `windows_x86_64_win11` ，改 `kafl.yaml` （ `qemu_memory: 8192` 、 `qemu_image` 指向我们的 `win11.qcow2` 、 `qemu_extra` 留空），用 mingw 编译 agent 并放进镜像，然后：

```bash
source /data/kAFL/kafl/env.sh
cd /data/kAFL/kafl/examples/windows_x86_64_win11
kafl fuzz -w /tmp/kw11 --seed-dir seeds
```

判断"跑通了"的三条硬标准：

1.  `stats.csv` 里 `edges > 1` 且持续增长；
2.  日志里没有 `ignoring invalid range register 0 (NULL page)` ；
3.  日志里没有 `libxdc error: empty filter configuration` 。

正常会看到 `Worker-00 Entering fuzz loop..`，stats 里 exec/s 在几千、edges 在几十，崩溃样本落在 `corpus/crash/` 下。到这一步，"镜像 → guest → agent → hypercall → PT 覆盖率 → 崩溃回传"这条链路就通了；后面 CLFS / bindflt 的 harness 都只是在这个骨架上换 target。

### 2.7 kAFL 与内存盘：为什么输入要放在 R:

搭好 kAFL 之后，第一个让人摸不着头脑的现象是：在 guest 里把 `.blf` 写好、再让 CLFS 打开，稳定报 `6612` （日志损坏）——但用普通 `ReadFile` 去读同一个文件，内容明明是对的。

追下来是 kAFL 和 CLFS 的一个交互问题：CLFS 打开日志用的是 `FILE_NO_INTERMEDIATE_BUFFERING` （无缓冲 / direct I/O），会绕过 NTFS 缓存直接读块设备；而 kAFL 的 `fast_vm_reload` 每轮把 VM（内存 + 磁盘脏页）恢复到快照状态，磁盘写只被“脏页追踪”记录下来、 **并不真正落进 qcow2**。于是 guest 里 `WriteFile` 看起来成功、 `ReadFile` 也能读到，但 CLFS 的无缓冲读看到的是旧数据或半截数据，于是判定日志损坏。换缓存模式、换盘、换写入方式都没用——问题不在缓存，而是快照层把写入吞掉了。

解决办法是在 guest 里起一个 **ImDisk 内存盘（ `R:`）**：写进内存盘的数据存在 guest 内核内存里，CLFS 的无缓冲读读的是同一份内存，不存在“缓存 vs 磁盘”的分裂。后面 CLFS 的 `.blf` / 容器都放在 `R:\` 下，就是这么来的。

ImDisk 本身也有个坑：驱动文件要 **离线** 放进镜像、注册服务后 **优雅关机** 再打快照，否则强杀 qemu 后注册表和文件可能没落盘，开机发现服务没了、 `R:` 建不起来（又回到 `cfail 3` 路径不存在）。

* * *

## 3\. fuzz CLFS——撞上已知漏洞

### 3.1 CLFS 与攻击面

CLFS（Common Log File System）是 Windows 的通用日志系统，内核驱动是 `clfs.sys` ，用户态 API 在 `clfsw32.dll` 里（ `CreateLogFile` 、 `CreateLogMarshallingArea` 、 `ReadLogRecord` 等），TxF、注册表事务这类功能都依赖它。选它是因为它是典型的“结构化二进制解析器”：输入就是一个 64KB 的 `.blf` 加若干容器文件，解析全在内核里，用户态几条 API 就能把任意字节喂进去；历史上也是 LPE 常客（CVE-2022-37969、CVE-2023-28252 等）。

`.blf` 固定 64KB，按块组织，每块带 CRC（块头 0x0C 的校验字段清零后对整块算 CRC32）：

| 块   | 偏移  | 大小  | 内容  |
| --- | --- | --- | --- |
| 0   | 0x0000 | 0x400 | 控制块 |
| 1   | 0x0400 | 0x400 | 控制块影子（ControlRecordShadow） |
| 2   | 0x0800 | 0x7A00 | 日志块 |
| 3   | 0x8200 | 0x7A00 | 日志块／影子 |
| 4   | 0xFC00 | 0x200 | restart 区 |
| 5   | 0xFE00 | 0x200 | restart 区（续） |

容器文件（ `*.blf.container` ）存真正的日志数据；`.blf` 里以 UTF-16 写死了容器路径（约 7272 处），所以模板必须在同一目录下生成。LSN 是 64 位，标识“容器 + 块 + 记录”的位置，restart 区和 client context 里的一串 base/last/next LSN 串起整个日志状态。

攻击面： `CreateLogFile` （打开并解析 `.blf` ）、 `GetLogFileInformation` 、 `CreateLogMarshallingArea` 、 `ReadLogRecord` / `ReadNextLogRecord` 、 `ReserveAndAppendLog` 、 `FlushLogBuffers` 、 `AdvanceLogBase` 、 `SetEndOfLog` 、 `AddLogContainer` / `RemoveLogContainer` 、archive/scan……目标版本是 Windows 11 24H2 26100.10253 的 `clfs.sys` 。

### 3.2 盲 fuzz 没结果

最初的 harness 只有两个入口：mode0 的固定 8 步 API 流程，和 mode2 的 13 个 op 脚本——参数、调用顺序、日志状态都不会变。跑了几轮，函数覆盖停在 31.5%（421/1338），crash 一直是 0。

原因挺明显：kAFL 只知道“字节进、覆盖出”，它不知道 `.blf` 有结构、每块带 CRC；对 `.blf` 做随机字节变异，绝大多数在打开时就因校验失败被弹回，只有 **0.33%** 的变异能进到解析。

解决办法是把“结构”从 kAFL 手里拿回来，塞进 payload 里：

-   **字段表**：把 `.blf` 里可改的字段挑出来（块头、control/shadow、restart 区、LSN 链、client 上下文……），最初 86 个，后来按“覆盖空洞”补到 **8626 个** （覆盖 65536 字节的 52.6%；5.5% → 29.1% → 52.6%）。payload 里每个字段一个槽，改哪个由 kAFL 决定，但改完仍是合法结构；
-   **CRC 修复**：改完字段后重算 6 个块的 CRC。不做的话 0x2000 ~~0x8000 的日志块一改就 `6612` ，做了就能继续解析——“改字段但不破坏校验”，通过率从 0.33% 提到 \*\*51~~ 59%\*\*；
-   **模板**：1/4/8 容器三套（容器路径写死在 `.blf` 里，必须在同目录生成），再加 mode8 的任意偏移补丁，覆盖 record body / restart 区；
-   **多字段联动**：payload 尾部 16 组 `(idx, value)` 让一次改 2~16 个字段，能验证 LSN 链这类跨字段一致性；
-   **更多 op + 并发**：op 从 13 加到 47 个（覆盖 38 个 `clfsw32` API 和 7 个 `clfsmgmt` API）；mode6 让 8/16 个线程同时跑 `OPEN → MARSHAL → APPEND → ADVANCE/SETEND → CLOSE` ， `SLEEP` 打散时序。

这些做完，run24 第一次出了 11 个 crash（全是 mode6 并发），edges 后来也爬到 3,575 / 4,519。

### 3.3 crash 归因

run24 的 11 个 crash 都是 8 线程 mode6 的输入，序列形如 `OPEN(share=R|W) → MARSHAL → APPEND → SETEND → CLOSE` 。kAFL 只记了 `exit_reason=crash` ，不带任何细节。这时有两个方向：把 payload 拿到另一台 VMware 里的 Win11 24H2 虚拟机上用 ptest 复现看 minidump，或者直接在 kAFL 里想办法。

**那台 VMware 虚拟机的 dump 先给了答案** （WinDbg 里 `!analyze -v` ）：两次蓝屏都是

```python
0x0000c1f5 (0x3a, 0xc8, 0xffff..., 0x0)
```

**IDA 里看 `CClfsLogFcbPhysical::FlushLog`** （0x14000e210）：

```c
v16 = v9 + 1; ... v17 = v16 < 0xC8;
if (v16 == 200) { if (v53 & 8) { ... } v17 = 0; }
if (!v17) KeBugCheckEx(0xC1F5u, 0x3Au, v16, (ULONG_PTR)this, 0);
```

也就是：FlushLog 刷盘时反复等日志 LSN 收敛，最多 200 次（0xC8），等不到就 `0xC1F5/0x3A` ；第三个参数 0xC8 就是计数，第四个是 FCB 指针。和 dump 完全对上。

**kAFL 这边怎么拿参数**：QEMU 的 panic 处理只写一句 `PANIC IN KERNEL MODE!`，寄存器一个不剩。于是给 QEMU 打了补丁：agent 会用 `SUBMIT_PANIC` 把 KeBugCheck/KeBugCheckEx 的地址交给 kAFL，kAFL 把这两个地址的入口改写成一段 26 字节的 panic stub（原本会 `mov rcx,0` 再 vmcall）；把这条改成保留 rcx，handler 里再把 rdx/r8/r9 读出来打印。重编后复现，得到：

```python
[KAFL-PANIC] rcx=0xc1f5 rdx=0x3a r8=0xc8 r9=0xffffaf02b04f5000
```

参数、计数、FCB 指针全部对得上。再和 [Fortra 的 CVE-2024-6768](https://github.com/fortra/CVE-2024-6768) 一对：同一个 `FlushLog` 里的 `KeBugCheckEx(0xC1F5, 0x3A, ...)` ，`.blf` 的 `lsnOwnerPage` （0x1c10）被改成非法值导致状态不可收敛，微软没有修。我们这版 `clfs.sys` 里同样有 `mov edx,3Ah; mov ecx,0C1F5h` （文件偏移 0xE565 ）。

结论： **不是新 bug，是 CVE-2024-6768**。

### 3.4 过滤了触发点，换个入口又撞上

确认是已知漏洞后想绕开它继续找别的，于是在 `OP_SETEND` 里加了个判断：LSN 为 0 就不调 `SetEndOfLog` （原来 crash 输入里都带 SETEND）。run25~run30 确实安静了一阵（0 crash）。

但 run31 又出了 3 个 crash，SETEND 因 LSN=0 被过滤，触发点换成 ADVANCE / FLUSHTOLSN—— **同一个 FlushLog、同一个 0xC1F5/0x3A/0xC8**。也就是说只删一个触发点没用，根子是并发把日志状态打不自洽了；要绕开应该在崩溃分类那一层按 bugcheck 签名过滤，而不是删 op。

### 3.5 小结

CLFS 这一章：47 个 op / 8 种模式的 harness，字段表 8626、CRC 修复、模板、并发；跑了若干轮，edges 最高 4,519，函数覆盖 31.5% → 48.0%；最后确认抓到的是 CVE-2024-6768，不是新漏洞。整条链路（fuzz → 触发 → 定位 → 确认）走通了，也留下了“给 kAFL 抓 panic 参数”的方法。

* * *

## 4\. fuzz bindflt——越界读 / 信息泄露

### 4.1 bindflt 与 admin 限制

bindflt（Bind Filter， `bindflt.sys` ）是 Windows 的绑定筛选器驱动，容器 / MSIX / App-V / WSL 的 bind mount 都走它；2026 年它集中出了好几个 CVE（UAF、堆溢出、越界读），公开资料里只有一份 core-jmp 的 `struct_fuzz.c` （盲变 `\BindFltPort` 的 batch 消息），在 25H2 26100.8655 上打出了 `0x50` 。我们想试试覆盖率引导 + 结构感知能不能走得更远。

入口主要有三类： `\BindFltPort` 的端口消息（Type 0/2/4/6/8/10 分别进 store / remove / batch store / batch remove / getmap / track）、几个 FSCTL（ `SetLayerRoot 0x90394` 等）、以及文件操作回调（管理员建好链接后，普通用户对映射路径做文件操作也会进驱动）。

这里有个前提决定了最后的安全影响： **端口连接和 `BfSetupFilter` / `CreateBindLink` 都需要管理员**。我们专门在 VMware 里的 Win11 虚拟机上建了个标准用户 `low` 验证过：用它的令牌跑 ptest， `\BindFltPort` 直接被拒（ `rc=-1` ）、 `BfSetupFilter` 返回 `0x80070005` ；只有文件操作（mode 5）能跑（ `rc=0` ），但管理员建链接之前它也没有入口。所以后面找到的崩溃都需要 admin 权限。

### 4.2 消息结构怎么喂 → 种子与结构

bindflt 的输入全是“带自描述偏移和长度”的二进制消息，盲变基本进不去：消息头 8 字节 `{Type, Size}` ， `Size` 必须等于总长度；store 的 body 里是一堆 `{Off, Len}` （ `OptOff/OptLen` 、 `VirtOff/VirtLen` 、 `TgtOff/TgtLen` ）和异常数组；batch 的数组起点相对 `body+32` ，条目 32 字节、内含 4 对 `{len, off}` ；路径不是字符串而是 container root id： `{u16 total, u16 used, u16 max, wchar[]}` ，要满足 `total = 6 + max` 、 `used ≤ max` 等不变量。

所以 harness 按结构分了好几种模式：

| mode | 输入  | 做什么 |
| --- | --- | --- |
| 0   | 原始 port 消息 | 直接发 |
| 1   | FSCTL | DeviceIoControl |
| 2   | 原始消息 + 不变量修复 | 自动修 Size / Total / root id |
| 3   | 字段表（69 个 store 字段） | 字段级变异 |
| 4   | 多线程 | `{nthreads, iters}` + 消息（对齐公开 PoC 的 8 线程） |
| 5   | 文件操作 21 种 | CreateFile / Write / Read / SetInfo / Find / … |
| 6   | 多步消息序列 | create → write → remove … |
| 7~10 | 后面加的 | 多线程文件操作 / 文件操作字段槽 / 序列 / 多线程不同操作（低权限专项） |

种子第一轮 187 个（消息、batch、多线程、文件操作……），后面低权限专项加到 222 个。两个工程细节：工作目录要放 `R:\kafl\bindfuzz` （kAFL 快照会吞磁盘写，原因同 2.7），并且要和 `C:\kafl\bindfuzz` 等长——这样消息里的路径可以等长替换而不破坏 root id 的 `total/max` ；另外给 `bindflt.sys` + `fltmgr.sys` 各提交一个 PT range（只支持 0/1 两个），过滤器和它上面那层 FLTMGR 才能一起看到。

一轮 23 分钟跑下来： **2,169,366 exec / 4,025 edges / 28 个 crash / 462 corpus**。

### 4.3 28 个 crash 怎么归类 → A/B/C 根因

28 个 crash 里 24 个能在 VMware 的 Win11 虚拟机上复现（同样的 ptest + minidump 流程，dump 用 WinDbg 看），归成 3 类：

| 类   | 数量  | Bugcheck | 位置  | 根因  |
| --- | --- | --- | --- | --- |
| A   | 21  | 0x50 PAGE_FAULT | `bindflt.sys` +0x5DA6/0x5E12/…（都在 memmove 里） | 可选名字段 `OptLen/OptOff` 未校验 → 越界读 |
| B   | 2   | 0x50 | `BfpValidateBatchedMappingConfig` +0x23D82 | `Total=0` 下溢 → 越界读 |
| C   | 1   | 0x3B (0xC0000005) | `BfpGetMappingContext` +0x7C | 忽略校验返回值 → 空指针解引用 |

**A 类** 是主力： `BfStoreVirtualizationMapping` 用 Optional 名的两个字段直接拼 UNICODE_STRING（ `v13 = *(u16*)(a1+32)` 当 Length、 `v35 = a1 + *(u32*)(a1+36)` 当 Buffer），完全没做边界检查，随后 `BfpInitializeContainerRootId` 里的 `memmove(dst, source, len)` 就变成了“从消息体 + OptOff 读 OptLen 字节”。比如 `00246` 的 `OptLen=65280` 、 `OptOff=0xF40000` ；把这一步单独抽出来（ `v246_s0` ）在 VMware 虚拟机上能单独复现，只留没 Opt 的那步（ `v246_s2` ）就不崩。另外 4 个没复现的 payload 都是 `OptOff=0` ——读的是消息体自己（页已映射），本质是同一个 bug。

**B 类**：batch 的 `Total=0` 时 `Total-32` 无符号下溢成 `0xFFFFFFE0` ，后面的 `MapArrOff/ExcArrOff` 检查全过，于是 `*(a1 + 0x80000000 + 32)` 读到一个没映射的地址，0x50（minidump 里 P3 = `bindflt.sys+0x23D82` ，就是 `BfpValidateBatchedMappingConfig+0x82` ）。

**C 类**： `Total=0` 但两个 root 合法， `BfStore...` 先用输入长度做校验通过；后面 `BfpGetMappingContext` 调用 `BfpValidateVirtualizationRoot` 失败，但 **返回值被忽略**，用的 `v32` 还是 0 → 读 `[0+2]` → 0x3B。

### 4.4 与公开 PoC 对比 / 影响

公开的 `struct_fuzz.c` 打的是 `BfValidateShortName+0x23783` （25H2 26100.8655），而我们是 A 类在 memmove、B 类在 `BfpValidateBatchedMappingConfig` ——不是同一个崩溃点；而且这次是 `26100.10248` ，比公开验证的版本还新。

影响上：因为都要管理员，按我们的理解，需要管理员权限的问题通常不算安全边界——它能造成的是拒绝服务（蓝屏），OOB 读理论上还能带出内核内存信息，但前提已经是管理员、价值有限。我们也试过把面缩到“低权限能碰到的文件操作”专门 fuzz（222 种子、多线程、受限令牌），没找到崩溃。

### 4.5 小结

bindflt 这一章：2.17M exec、4,025 edges、28 个 crash，24 个复现、归为 3 类根因（其中两类是内核越界读），崩溃点与公开 PoC 不同；但都需管理员、安全影响有限。收获是结构感知在“消息 + 偏移 + 长度”这类驱动上同样有效，以及“先判权限、再谈价值”。这几个崩溃未提交 MSRC，因为需要管理员的本地 DoS/越界读，影响有限

* * *

## 5\. 覆盖率与迭代：怎么越挖越深

### 5.1 覆盖率怎么导

fuzz 停了之后，用 kAFL 自带的 cov 把 corpus 里每个输入重放一遍、拿到 PT trace 再解码：

```bash
source /data/kAFL/kafl/env.sh
cd /data/kAFL/kafl/examples/clfs_x86_64
kafl cov -w /tmp/clfs_run31 --input /tmp/clfs_run31 -r -p 1
```

几个坑：

-   **必须 `-r`**：复用 fuzz 时的 snapshot，否则重新 boot 一次、KASLR 变了，IP0 对不上，trace 全是空的；
-   **IP0 要填**：agent 在 guest 里用 `RANGE_SUBMIT` 把 `clfs.sys` 的范围交给了 host，但这条不写进 `config.yaml` ；config 里 `IP0: null` 的话 cov 直接报 `No trace region configured!`。我们的办法是起一个 probe run，让 agent 把实际 base 打出来（ `[*] range submit: fffff80160dc0000-fffff80160e4e000` ），再把这段写进配置/命令行；
-   **会很慢**：corpus 里那些大 payload（字段表、多线程）产生的 PT trace 单条能到 40MB 以上，938 个输入合起来 1.6GB；cov 跑了快一个小时还卡在最后 20 多条。最后我们是拿 540 条较小的 trace（<2MB）算的覆盖——所以下面的函数覆盖只能算 **下界**。

trace 出来之后就是两步：用 IDA 导出的函数表（1338 个函数）把地址映射到函数；再用 `edges_uniq.lst` / `coverage.csv` 看整体。

### 5.2 覆盖率怎么读：哪些函数到了，哪些没到

我们主要看两个数：

-   **`edges`**：kAFL bitmap 里被置位的边数（ `stats.csv` 的最后一列），跑的时候实时看；run31 是 4,519；
-   **函数覆盖**：把 trace 里的地址减掉本次的 clfs 基址、加回 IDA 的 `0x140000000` ，落到 1338 个函数上： **642/1338 = 48.0%**。

按类看（run31 那批 trace）：

| 类   | 覆盖  |
| --- | --- |
| CClfsLogFcbPhysical | 152 |
| CClfsRequest | 51  |
| CClfsBaseFile / CClfsBaseFilePersisted | 39 / 36 |
| CClfsManagedLog | 36（之前是 0/48） |
| CClfsLogFcbVirtual | 29（之前是 0/62） |
| CClfsContainer / CClfsAuthContainer | 31 / 24 |

这些数字的意义： `CClfsManagedLog` 、 `CClfsLogFcbVirtual` 之前是完完全全 0，说明对应的入口（管理 client、multiplexed 日志）根本没走到；后面靠它们涨起来，才说明新增的 API/种子生效了。剩下的未覆盖里，很多不是“没测到”，而是 **根本不可达**——1338 这个分母包含大量内核调用方 / 管理路径（比如 `CClfsKernelMarshallingContext` 、 `CClfsManagedLogClient` 、 `CClfsHashIoNode` 这些），普通用户态 API 很难碰。

所以更合理的口径是“已覆盖 / 用户态可达”，这个我们没算（要用 IDA 从 API 入口做调用图反推），是以后可以补的。

### 5.3 从覆盖缺口到下一轮 fuzz

覆盖不是看完就完了，主要是用来决定下一轮加什么。举一个我们真实用上的闭环：

```python
看覆盖：CClfsManagedLog 0/48、CClfsLogFcbVirtual 0/62
找入口（IDA）：CClfsManagedLog 只能由 CClfsManagedLogCollection::AddNewManagedLog 创建；
            CClfsLogFcbVirtual::AllocateFcb 被 CClfsLogFcbPhysical 构造函数调用 → 要 multiplexed 日志
补 harness：加 7 个 clfsmgmt 管理 API（op 38-44）+ OP_OPENCLIENT（log:...::s，multiplexed）
           + 对应种子
再跑 → 看新覆盖：ManagedLog 36 个、Virtual 29 个（从 0 开始）
```

同样的事也发生在字段表上：看到 905 个字段只覆盖 5.5% 的字节，就按“覆盖空洞”补到 8626（52.6%）；看到 4/8 容器模板没覆盖面，就用 mode8 给它们生成全字段种子。

对应到“覆盖率引导 + 结构感知”的分工： **kAFL 用边覆盖指路** （哪里新、往哪里变异）， **结构感知负责扎得进去** （让变异后的字节还能通过校验、走到深层）。两者缺一个都不行——只有结构没有覆盖引导，就是在固定字段上瞎试；只有覆盖引导没有结构，就是 3.2 里那个 0.33%。

* * *

## 6\. 总结与展望

### 6.1 这套方法适合什么、不适合什么

两轮跑下来，我觉得 kAFL + 结构感知这套东西的适用面挺清楚：

**适合**：

-   输入是结构化的二进制（`.blf` 、消息、记录），有明确的 API 入口——比如文件系统 / 过滤驱动 / 解析器；
-   能在用户态构造输入（几条 API / `DeviceIoControl` / 文件操作），不需要特殊硬件；
-   有公开的版本、补丁或已知 CVE 可以对照——既能验证 harness，也能判断“是不是新的”；
-   有符号（PDB）和 minidump 可看，崩溃能落到函数/偏移。

**不适合（或很费劲）**：

-   入口在内核态、或需要管理员/系统服务/容器环境（bindflt 的 port、CLFS 的 managed 日志），普通用户触达不到；
-   强并发/竞态类的问题——kAFL 的快照重放让时序很不稳定：同一批 crash payload 在 VMware 虚拟机上后来试了几百次都没再复现（只在早先撞到过两次 0xC1F5）；
-   输入太大/太深（我们的 trace 到了 40MB），覆盖率又慢又贵；
-   依赖跨轮状态的场景——每个 round 都是从快照恢复，状态不会保留（这也是我们最后转向“单轮内多线程”的原因）。

另外也要认清： **“能崩”不等于“有价值”**——这两轮的结果分别是已知未修的 CVE 和需要管理员的 bug，真要变成安全边界内的漏洞，还得过“权限、影响、是否已知”这三关。

### 6.2 如果继续：躲开已知 bug、换目标、AI × 结构感知

-   **躲开已知 bug**：与其删 op，不如在崩溃分类这一层过滤——给 QEMU 打的 panic 补丁已经能拿到 bugcheck 码和参数，按签名（ `0xC1F5/0x3A` 之类）忽略即可；或者在测试版本上把已知 CVE 修掉。
-   **换目标**：优先挑“普通用户能触发”的入口——NPFS 的文件操作面、其它 minifilter、或网络协议解析；我们其实已经把 bindflt 的低权限文件操作面单独 fuzz 过一轮（222 个种子、多线程、受限令牌），可惜没找到崩溃。
-   **AI × 结构感知**：这轮最大的感受是 AI 和 fuzz 是互补的（1.1 说的 Project Zero 那篇）。AI 可以拿来看 IDA 反编译、挑“哪些字段没校验”“哪些函数还没覆盖”，直接生成种子、字段表、op 序列；fuzz 负责真实执行验证，找那些“读代码看不出来”的状态不一致。下一轮如果做，我会先让 AI 从调用图/反编译里生成“未覆盖函数的入口假设”，再交给 fuzzer 去撞。还有一个原因就是fuzz不花token。

仅用于安全研究，请勿用于非法用途。

* * *
