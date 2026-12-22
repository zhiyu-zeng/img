---
title: 【看雪】第一次真实病毒分析实践：某 Gh0st RAT 样本三层加载链静动态分析记录
source: https://bbs.kanxue.com/thread-293982.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-22T17:01:51+08:00
trace_id: fed234c6-1b68-48fd-b7db-3a2e447c32d3
content_hash: 313659b08a5bafbfe36ce95498f8dcd7658119544c2e3d3321996b3a431187e7
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 11
  succeeded: 11
  failed_urls: []
notion_page_id: 43e75244-d011-811b-a19a-f64cca64d9c4
ioc:
  cves: []
  cwes: []
  hashes:
    - 17f9801d65be021f805609df5b869c45f4c21c1f3d225fa327b8849c8d28b3ff
    - 23c5a5e7de61d1e663705d212819b9c4fd2923d8f9fa90f1b6be171823a5fc81
    - 2413f33538a306d6b189613da842b87791f81103f36d35c15ed3f69aceda9677
    - 7ae2aa3313d9273560bdbd6fd3bbdd3dfaa8b307b73145f2876c6a45416dcca2
    - 978b7cb652938f6b0a8ee274571eae48
    - a945b8e935c458d1900a45ca453b6174
    - b2930338fad806be737dd392270160dc
    - c08e3b6f329c88629e57c99163b31e312a4802981ad6e45bc12929064c454e5f
    - d37199d3abf27a55c992916ccacec052
    - e89915836150421d0cd48b02112a1281
    - f2cb596fc38462082b70f45bab3f0933
    - fcd0a4054eba07a6e2c6697c7e6f116afe494e43cce7ceb99cea6d1ba6faf0b4
  domains:
    - babyyyi.com
  tools: []
  techniques: []
---

> 新人第一次独立做真实恶意样本分析实践，记录从静态初筛、抢抓自删释放物、x64dbg 内存解压提取到 FakeNet-NG 捕获 C2 的全过程。内层涉及 VMProtect 强壳暂未手脱，如有疏漏欢迎各位前辈指正！

* * *

## 0\. 分析环境声明

-   **分析环境**： `Win10 x64（VMware Host-Only 纯断网 + 干净快照）` / **分析工具**： `DIE` 、 `PE-bear` 、 `Procmon` 、 `x64dbg` 、 `FakeNet-NG` 、 `Autoruns`
-   **样本来源**： `[如 MalwareBazaar / 内部应急，附来源哈希链接]`
    -   MalwareBazaar 公开恶意样本库（ `https://bazaar.abuse.ch/sample/fcd0a4054eba07a6e2c6697c7e6f116afe494e43cce7ceb99cea6d1ba6faf0b4/` ，2026-06-28 入库，标记家族： `Gh0st RAT` ）
    -   解压密码 `infected`
-   **报告日期**： `2026-12-22` / **分析人**： `何迪`

* * *

## 1\. 概述（Executive Summary）

-   家族： `Gh0st RAT` （远程控制木马）
-   危害：主要是 **远程控制、命令执行、会话监控与二次载荷下发**。
-   加载与脱壳：经 3 层免杀加载链运行自解压（魔改 Inno Setup → 侧加载 `UvHeeCmu.ct` 读取 PNG `IDAT` 隐写载荷 `CWorsrFn.0B` → `RtlDecompressBuffer` 内存解压出 `VMProtect` 核心 DLL）
-   藏身：疑似将恶意代码注入合法系统进程 `sihost.exe` （PID `4892` ）， `bMJXp7Ms.exe` 启动后自删除（目录仅余加密文件 `olas.ico` ）。
-   持久化：隔离断网环境下 `Autoruns` / `cmd` 核查均未发现启动项、计划任务、服务或 WMI 持久化，研判为接通 C2 控端后再按需下发。
-   C2 地址： `babyyyi[.]com:80` （TCP）
-   **处置建议**：立即断网隔离感染主机，清理释放目录，在边界封禁 `babyyyi[.]com` ，并使用本报告哈希与 YARA 规则全盘排查

* * *

## 2\. 样本基本信息

### 2.1 文件画像

| 层级 / 角色 | 文件名 | 大小  | 类型 / 架构 | 壳 / 核心特征 |
| --- | --- | --- | --- | --- |
| 第 1 层（外层） | `sample.exe` | `16.66 MiB` | `PE32 / GUI` | 魔改 Inno Setup（导出名 `SetupLdr.e32` ），熵值 `7.99027` |
| 第 2 层（启动器） | `bMJXp7Ms.exe` | `136.00 KiB` | `PE64 / GUI` | 伪装 `cscript.exe` / 假时间 `2065-07-03` ，熵值 `7.22181` ，启动后自删 |
| 第 2 层（加载 DLL） | `UvHeeCmu.ct` | `5.34 MiB` | `PE64 / DLL` | 改后缀带签名，异常节区 `.5dx` ，仅导 `LocalAlloc` / `LocalFree` |
| 第 2 层（隐写载荷） | `CWorsrFn.0B` | `10.16 MiB` | `PNG（317×180）` | 上千个 8 KB `IDAT` 块切片藏密文，熵值 `7.99995` |
| 第 2 层（伴生密文） | `olas.ico` | `1.00 MiB` | `Binary（NOEXEC）` | 假冒 `.ico` 纯密文，熵值 `7.99986` |
| 第 3 层（核心载荷） | `unpacked.exe` | `10.19 MiB` | `PE64 / DLL` | 内存解压导出，真编译 `2026-06-13` ， `VMProtect(new)` + `.d8Um` |

从内存打包出的 `unpacked.exe` ，实为 PE64 DLL

### 2.2 哈希指纹

| 文件名 | MD5 | SHA256 |
| --- | --- | --- |
| `sample.exe` | `b2930338fad806be737dd392270160dc` | `fcd0a4054eba07a6e2c6697c7e6f116afe494e43cce7ceb99cea6d1ba6faf0b4` |
| `bMJXp7Ms.exe` | `d37199d3abf27a55c992916ccacec052` | `23c5a5e7de61d1e663705d212819b9c4fd2923d8f9fa90f1b6be171823a5fc81` |
| `UvHeeCmu.ct` | `a945b8e935c458d1900a45ca453b6174` | `17f9801d65be021f805609df5b869c45f4c21c1f3d225fa327b8849c8d28b3ff` |
| `CWorsrFn.0B` | `978b7cb652938f6b0a8ee274571eae48` | `2413f33538a306d6b189613da842b87791f81103f36d35c15ed3f69aceda9677` |
| `olas.ico` | `e89915836150421d0cd48b02112a1281` | `c08e3b6f329c88629e57c99163b31e312a4802981ad6e45bc12929064c454e5f` |
| `unpacked.exe` | `f2cb596fc38462082b70f45bab3f0933` | `7ae2aa3313d9273560bdbd6fd3bbdd3dfaa8b307b73145f2876c6a45416dcca2` |

* * *

## 3\. 整体执行流程图

```
[第1层] sample.exe (16.66 MiB, 魔改 Inno Setup / SetupLdr.e32)
   │
   ▼ 释放临时解压器 %TEMP%\is-*.tmp\sample.tmp
   ▼ 释放至混淆目录 %LOCALAPPDATA%\Local\assembly\dl3\SIhNa\VFTv0\ (大写 I 混淆)
   ├── mVNbc\bMJXp7Ms.exe  (136 KiB, 伪装 cscript.exe, 启动后自删; 观察到拉起 msconfig.exe 疑似 UAC 绕过)
   ├── mVNbc\UvHeeCmu.ct   (5.34 MiB, 改后缀带签名 PE64 DLL, 异常节区 .5dx)
   ├── mVNbc\CWorsrFn.0B   (10.16 MiB, 伪装 317x180 PNG, 内含上千个 8KB IDAT 高熵密文块)
   └── 211pa\olas.ico       (1.00 MiB, 假图标纯密文, 熵 7.99986)
         │
         ▼ bMJXp7Ms.exe 导入表加载 UvHeeCmu.ct (DllMain 先行)
         ▼ UvHeeCmu.ct 调用 CreateFileW 读取 CWorsrFn.0B -> VirtualAlloc(0xA30A00)
         ▼ 调用 ntdll!RtlDecompressBuffer(0x102, LZNT1) 内存解压
         │
[第3层] unpacked.exe (10.19 MiB, 内存导出实为 PE64 DLL / VMProtect(new) + .d8Um 节区)
         │
         ▼ 疑似内存注入 (T1055) 合法系统进程 sihost.exe (PID 4892)
         ▼ TCP SYN_SENT 外联 C2: babyyyi[.]com:80
```

* * *

## 4\. 核心技术分析

### 4.1 静态初筛与外层特征（sample.exe）

-   **查壳与熵值**：外层为 `PE32 GUI` （Delphi 11 编译， `16.66 MiB` ），整体信息熵 **`7.99027`** （已加壳 99%），提示 `Strange overlay` （附加数据）。
-   **魔改安装包特征**：导出表模块名为 **`SetupLdr.e32`**，导入表含 `kernel32.dll` 、 `user32.dll` 、 `advapi32.dll` 等常规库， **无 `ws2_32.dll` / `wininet.dll` 等网络 API**；用 `InnoExtractor` 静态拆包时报错“非官方/修改过的 Inno Setup 版本”，确认外层为魔改 Inno Setup。
-   **关键证据**：

![图01](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e0259ce7238af77.png)

![图02](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5327c700931d5814.png)

![图03](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3fcb190d79bcc3af.png)

### 4.2 动态释放与行为链（4 件套与隐写）

-   **进程树与视觉混淆路径**： `Procmon` 显示 `sample.exe` 经临时解压器 `sample.tmp` （ `%TEMP%\is-*.tmp\` ）向 **`%LOCALAPPDATA%\Local\assembly\dl3\SIhNa\VFTv0\`** （大写 `I` 混淆）释放 **4 件套** （体积合计 `≈16.63 MiB` ，与外层 `16.66 MiB` 吻合）：
    -   **`bMJXp7Ms.exe` （ `136 KiB` ）**：伪装 `cscript.exe` / 假时间 `2065-07-03` ，仅导入 `UvHeeCmu.ct` ，启动后 **自删除**；进程树中观察到其拉起 **`msconfig.exe` / `mighost.exe`** 并重新启动新实例（**疑似 UAC 绕过提权 `T1548.002`**）。
    -   **`UvHeeCmu.ct` （ `5.34 MiB` ）**：改后缀并带签名的 **`PE64 DLL`**，含异常自定义节区 **`.5dx`** （ `2.3 MB` ，熵 `7.31` ）；`.rsrc` 中含 Unicode 字符串 `IpRlFSfxIM.exe` （疑似原始/伪装文件名）；静态导入表仅含 `LocalAlloc` 与 `LocalFree` ，推断运行期动态解析系统 API。
    -   **`CWorsrFn.0B` （ `10.16 MiB` ）**：文件头实为 **`317×180` PNG**，但内含上千个 **`0x200c`** 字节（ `8192+12` ）的高熵 **`IDAT`** 数据块（总熵 **`7.99995`**），属于 **PNG `IDAT` 切片隐写**。
    -   **`olas.ico` （ `1.00 MiB` ）**： `DIE` 显示 `Binary` 纯密文（熵 **`7.99986`**），非真图标。
-   **关键证据**：

![图04](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72c4a455c1f1f8de.png)

![图05](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed308fe163f22ce2.png)

### 4.3 逆向脱壳与核心载荷画像（x64dbg）

-   **实锤 `UvHeeCmu.ct` 先行读取 `CWorsrFn.0B`**：在 `x64dbg` 加载 `bMJXp7Ms.exe` 并下断 `CreateFileW` / `VirtualAlloc` ，捕获返回地址位于 `uvheecmu.hhmRSLVw1PT+1553CA` ， `RCX` 指向 `CWorsrFn.0B` （只读打开），随后栈上出现精确文件大小 **`0xA28B12`** （ `10,652,434` 字节）。
-   **内存解压导出第 3 层核心 DLL**： `VirtualAlloc` 申请 **`0xA30A00` （ `10.19 MiB` ）** 缓冲（返回 `RAX = 0000020E8A320000` ），随后调用 **`ntdll!RtlDecompressBuffer(0x102)`** （ `LZNT1` 最大压缩）将其直接解压进该内存；停在 `cmp eax, 0` （ `RAX = 0` ）并切换 `ASCII` 视图可见完整 `MZ` / `PE64` 头，用 `savedata` 导出为 `unpacked.exe` 。
-   **`VMProtect(new)` 强壳与 14 个占位 DLL**： `unpacked.exe` 实为 **`PE64 DLL`** （编译时间 **`2026-06-13`**，早于入库 15 天），受 **`VMProtect(new)`** 保护（节区 `.d8Um` ，熵 `7.96` ）；其导入表含 **14 个 DLL 且每个仅 1 个占位函数** （典型 VMP 特征），暴露出 **`WS2_32.dll` （C2 Socket）、 `fwpuclnt.dll` （防火墙）、 `WTSAPI32.dll` （终端会话）、 `IPHLPAPI.DLL` 、 `SETUPAPI.dll` （网络/硬件枚举）、 `USER32/ADVAPI32/SHELL32`** 等核心远控能力。
-   **关键证据**：

![图06](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/215c79c7fe78bd20.png)

![图07](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d0a59b19eea453bb.png)

![图08](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb21f1c6c1f6685d.png)

![图09](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f67b57d8ac261313.png)

### 4.4 网络通信、C2 与进程注入

-   **C2 域名与端口**：在关闭 `x64dbg` 避开反调试后，通过 **`FakeNet-NG`** 在隔离断网 VM 捕获 `svchost.exe (2376)` （系统 `Dnscache` 代发）高频解析 **`babyyyi[.]com`**；再用 `netstat -ano` 捕获唯一对外 `SYN_SENT` 连接指向 `FakeNet-NG` 默认假 IP **`192.0.2.123:80`**，锁定 C2 为 **`babyyyi[.]com:80` （TCP）**。
-   **注入宿主进程**：执行 `tasklist /fi "pid eq 4892"` 查出发起外联的为合法 Win10 系统界面进程 **`sihost.exe` （PID `4892` ）**，高度疑似将远控外联载荷 **内存注入 `sihost.exe` （ `T1055` ）** 以隐蔽通信。
-   **关键证据**：

```
DNS: svchost.exe (2376) -> Received A request for domain 'babyyyi[.]com'
TCP: 169.254.103.56:51541 -> 192.0.2.123:80  SYN_SENT  PID 4892
PID: 4892 -> sihost.exe (Shell Infrastructure Host)
```

### 4.5 持久化与反分析排查

-   **持久化排查**：通过 **`Autoruns`** （ `Logon` / `Scheduled Tasks` / `Services` / `WMI` ）与命令行（ `reg query` 、 `schtasks` 、 `Startup` 目录）逐项核查， **未发现新增恶意持久化项** （均为微软 / VMware 默认项）。研判样本在断网未接通真实 C2 控端前采用“ **纯内存上线优先、按需下发驻留** ”策略。
-   **反调试实证（ `T1622` ）**：使用 `bpdll ws2_32.dll` 拦住加载点并下断 `getaddrinfo` / `connect` / `WSAConnect` 后，程序在 `000001A0695583EA` 处触发 `C0000005` 异常， `Shift+F9` 交还程序后仍升级为 **第二次异常** （栈顶返回地址被写入非法值 `798366BF934CCC29` ），实锤内层 **`VMProtect`** 反调试保护触发崩溃。
-   **关键证据**：

![图10](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9a0e67534f650512.png)

![图11](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e6327bb01d18f04.png)

* * *

## 5\. IOC 失陷指标清单

| 类型  | 指标值（Defang 处理） | 说明  |
| --- | --- | --- |
| SHA256（第 1 层） | `fcd0a4054eba07a6e2c6697c7e6f116afe494e43cce7ceb99cea6d1ba6faf0b4` | `sample.exe` （魔改 Inno Setup） |
| SHA256（第 2 层） | `23c5a5e7de61d1e663705d212819b9c4fd2923d8f9fa90f1b6be171823a5fc81` | `bMJXp7Ms.exe` （启动器，启动后自删） |
| SHA256（第 2 层） | `17f9801d65be021f805609df5b869c45f4c21c1f3d225fa327b8849c8d28b3ff` | `UvHeeCmu.ct` （改后缀恶意 PE64 DLL） |
| SHA256（第 2 层） | `2413f33538a306d6b189613da842b87791f81103f36d35c15ed3f69aceda9677` | `CWorsrFn.0B` （PNG `IDAT` 隐写载荷） |
| SHA256（第 2 层） | `c08e3b6f329c88629e57c99163b31e312a4802981ad6e45bc12929064c454e5f` | `olas.ico` （伴生加密密文） |
| SHA256（第 3 层） | `7ae2aa3313d9273560bdbd6fd3bbdd3dfaa8b307b73145f2876c6a45416dcca2` | `unpacked.exe` （内存导出核心 PE64 DLL） |
| 域名 / 端口 | `babyyyi[.]com:80` | C2 回连地址（TCP） |
| 文件路径 | `%LOCALAPPDATA%\Local\assembly\dl3\SIhNa\VFTv0\` | 释放目录 |
| 注册表 / 服务 / 计划任务 | 本次断网环境下未观察到 | 研判为接通 C2 后按需下发 |
| 宿主进程 / 互斥体 | `sihost.exe` （高度疑似注入目标）；互斥体本次未采集 | 外联宿主进程 |
| 异常节区 / 特征字符串 | `.5dx` / `.d8Um` / `UvHeeCmu.ct` / `IpRlFSfxIM.exe` | 静态检测特征 |

* * *

## 6\. MITRE ATT&CK 映射表

| 战术阶段 | 技术编号 | 技术名称 | 本样本对应实证 |
| --- | --- | --- | --- |
| Defense Evasion | `T1027` | Obfuscated Files or Information | 魔改 Inno Setup + `.5dx` 异常节区 + PNG `IDAT` 切片隐写 `CWorsrFn.0B` + `VMProtect(new)` |
| Defense Evasion | `T1036.005` | Match Legitimate Name or Location | `bMJXp7Ms.exe` 伪装 `cscript.exe` ； `SIhNa` 路径与 `.ct` /`.ico` 伪装后缀 |
| Privilege Escalation | `T1548.002` | Bypass User Account Control | 进程树观察到 `bMJXp7Ms.exe` 拉起 `msconfig.exe` 并重拉新实例（疑似，未证实具体参数） |
| Defense Evasion | `T1055` | Process Injection | `netstat` + `tasklist` 捕获合法系统进程 `sihost.exe` （PID `4892` ）发起 `babyyyi[.]com:80` 外联（高度疑似） |
| Defense Evasion | `T1622` | Debugger Evasion | `x64dbg` 拦截 `ws2_32.dll` 触发 `C0000005` 第二次异常，栈顶返回地址被污染为 `798366BF934CCC29` |
| Command & Control | `T1071.001` | Application Layer Protocol: Web Protocols | `FakeNet-NG` 截获 DNS `babyyyi[.]com` ， `netstat` 捕获 TCP `80` 端口 `SYN_SENT` |

* * *

## 7\. YARA 检测规则（草案）

```bash
rule Gh0stRAT_fcd0a405_Loader {
    meta:
        description = "Detects Gh0st RAT loader artifacts from sample fcd0a405"
        author = "HeDi"
        date = "2026-12-22"
        reference = "SHA256: fcd0a4054eba07a6e2c6697c7e6f116afe494e43cce7ceb99cea6d1ba6faf0b4"
    strings:
        $dll = "UvHeeCmu.ct" ascii wide
        $res = "IpRlFSfxIM.exe" ascii wide
        $sec = ".5dx" ascii
        $png_f = "CWorsrFn.0B" ascii wide
    condition:
        uint16(0) == 0x5A4D and 2 of them
}
```

-   **误报验证**： `待验证（建议在虚拟机内使用 yara64.exe 扫描 C:\Windows\System32 确认 0 误报后更新状态）`

* * *

## 8\. 应急处置与防御建议

1.  **隔离主机**：第一时间断网，阻断 C2 通信与二次下发，必要时备份数据后重装。
2.  **清理与排查持久化**：清除释放目录 `%LOCALAPPDATA%\Local\assembly\dl3\SIhNa\VFTv0\` 及可疑文件（重点关注残留 `olas.ico` ），复查 `Run` 键、计划任务、服务及 `WMI` 。
3.  **网络侧封堵**：在防火墙 / DNS / 网关封禁 `babyyyi[.]com` ，重点监测系统进程（如 `sihost.exe` ）异常外联。
4.  **规则扫查**：使用 §5 哈希与 §7 YARA 规则在终端 / EDR 全盘排查。

* * *

## 9\. 分析边界与附录

-   **分析边界说明**：受限于内层 `VMProtect(new)` 强壳及纯断网隔离环境，本次未进一步还原内层远控指令分发表、互斥体名称、 `olas.ico` 解密内容、 `msconfig.exe` 具体提权参数及联网后的二次下发持久化行为。
