---
title: 【看雪】IPA-Decrypt：从 App Store 原包下载到离线 FairPlay 解密的实现
source: https://bbs.kanxue.com/thread-293705.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T08:23:43+08:00
trace_id: 5fd67dfd-4ecb-430c-b8c5-0bca3d8b2603
content_hash: 9ecfd9e1bfa74f3ecb413f65bfb89492fbc162279a6a894a59a6a4c557bf3878
status: synced
tags:
  - 看雪
  - iOS逆向
  - 脱壳与加固
series: null
feed_source: 看雪·iOS安全
ai_summary: IPA-Decrypt 提供了一条不依赖越狱设备的离线 FairPlay 解密路径：先下载或导入原始 IPA 并完整保留，再用与目标 IPA 许可证匹配的凭据解密本地副本。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42a75244-d011-81b6-bd57-f8a85a9854b3
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> IPA-Decrypt 提供了一条不依赖越狱设备的离线 FairPlay 解密路径：先下载或导入原始 IPA 并完整保留，再用与目标 IPA 许可证匹配的凭据解密本地副本。
> 
> - **凭据匹配逻辑：** 账户标签只调整候选顺序，不排除其他凭据；是否成功由 IPA 内 SINF 与实际许可证校验决定，改标签无法让不匹配凭据通过。
> - **三类凭据来源：** 16 字节 `credential.bin`（或其 32 位十六进制）、越狱设备经 USB tunnel/SSH 提取（按真实内容去重）、Apple Silicon Mac 本机恢复的 FairPlay 模型；Mac 模型与 iOS 16 字节凭据格式不同，不可互换或粘贴到十六进制导入框。
> - **免越狱路线：** 在“FairPlay 凭据”中选“从这台 Mac 提取模型”，指定已安装的兼容 iOS 应用，管理员授权后提取并验证；默认扫描 `/Applications`、`~/Applications`，验证通过仅对当次任务有效。
> - **工程构成：** SwiftUI 界面，App Store 下载走 Go ipatool 的 C bridge（公开目录查询与私有下载协议分离），TestFlight 用独立登录逻辑（NativeStoreLogin/WebKit/AppleAuth）。
> - **构建与限制：** 校验入口为 `scripts/verify-dependencies.py`、`test.sh`、`build.sh macos|ios`；macOS 版需 Apple Silicon + macOS 15+、ad-hoc 签名未公证，iOS 为未签名 IPA，密码以明文 JSON 保存，解密产物仍需重新签名。

### 前言

做 iOS 逆向或安全研究时，拿到一个 App Store 应用的 IPA 只是第一步，真正用于静态分析通常还需要处理 FairPlay 加密。

常见方案是使用 bagbak、frida-ios-dump 等工具，在越狱设备上启动目标应用，再从运行中的进程提取解密后的内容。这条路线很成熟，但依赖设备、系统版本、Frida 环境和目标应用的运行状态。手头没有合适的越狱设备时，第一步就会卡住。

IPA-Decrypt 尝试了另一种流程：

**先取得未经修改的原始 IPA，再对本地副本进行离线解密。**

它不替代 Frida，也不做运行时分析，主要解决原包下载、凭据管理、许可证匹配、FairPlay 解密和结果导出这一段流程。

项目地址：

https://github.com/Re13orn/IPA-Decrypt  
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0fdc3526d17f3c52.webp)

### 一、整体处理流程

整个任务可以概括为：

```
选择账户、来源和版本
        ↓
取得下载元数据与授权
        ↓
下载并保存原始 IPA
        ↓
检查可用凭据
        ↓
根据 IPA 内的 SINF 和真实许可证匹配凭据
        ↓
解密本地副本并记录验证结果
        ↓
导出原始包或解密后的 IPA
```

这里有两个设计目标。

第一， **原始包始终保留**。下载或导入 IPA 后，程序先保存完整原包，再尝试处理副本。即使凭据不匹配或者解密失败，也不会因为处理失败而丢失原始文件。

第二， **不能仅凭账户名称判断凭据是否可用**。账户标签只影响候选顺序，真正决定是否继续处理的是凭据内容与目标 IPA 许可证的匹配结果。

### 二、macOS 与 iOS 端的结构

界面层主要使用 SwiftUI，macOS 侧还包含 AppKit 的侧栏和账户窗口。

App Store 下载部分使用 Go ipatool 的 C bridge，并分别构建平台需要的原生依赖。公开的应用目录查询与私有下载协议分开处理：搜索、链接规范化和详情展示由 `AppCatalog.swift` 等代码负责，真正需要认证的下载仍回到原有的账户与下载流程。

TestFlight 使用独立的账户和登录逻辑，涉及 NativeStoreLogin、WebKit runtime 与 AppleAuth，没有简单复用 App Store 的会话恢复流程。

macOS 端还包含从越狱设备提取凭据的链路：

```
Swift
  → 内置 Python
  → USB tunnel / SSH
  → iOS 原生助手
  → 提取、校验并去重
```

USB 方式同样需要设备提供 SSH 服务，并不是插上数据线就一定能直接读取。

### 三、凭据管理不是简单的“账户绑定”

目前支持三类凭据来源。

**1\. 导入已有凭据**

可以导入 16 字节的 `credential.bin` ，也可以直接粘贴其 32 位十六进制表示。

**2\. 从越狱设备提取**

macOS 端可以通过 USB tunnel 或 SSH 连接设备，提取支持的来源，并按照真实的 16 字节内容去重。相同内容只保留一份，避免因为来源名称不同而反复尝试。

**3\. 在支持的 Mac 上恢复本地 FairPlay 模型**

这条路线不需要越狱 iPhone，但得到的是 Mac 使用的模型，不是通用的 `credential.bin` 。

需要特别注意：

**Mac FairPlay 模型与 iOS 端使用的 16 字节凭据是不同格式，不能直接转换，也不能把模型粘贴到 iOS 的十六进制导入框。**

保存凭据后，账户标签只用于调整候选优先级，不会排除其他已经保存的凭据。程序会结合目标 IPA 内的 SINF 和实际许可证进行匹配，验证通过后才会把结果标记为成功。

因此，修改账户标签不会改变凭据内容，也不可能让不匹配的凭据通过校验。

### 四、Apple Silicon Mac 上的免越狱路线

如果 Mac 上已经安装了来自 Mac App Store 的兼容 iPhone 或 iPad 应用，可以尝试从本机恢复 FairPlay 模型。

操作流程大致如下：

1.  打开“FairPlay 凭据”。
2.  选择“获取凭据 → 从这台 Mac 提取模型”。
3.  选择一个已安装的兼容应用。
4.  点击“提取并验证模型”。
5.  按 macOS 提示完成管理员授权。
6.  保存验证通过的模型，再进入 IPA 处理流程。

默认会扫描 `/Applications` 、 `~/Applications` 及其子目录，也可以通过“选择其他应用”手动指定位置。

这里不能把“提取成功”理解成“所有 IPA 都能解密”。

模型是否可用取决于本机的 Store 注册状态和目标 IPA 的许可证。使用某一个应用验证通过的模型，不一定适用于另一个 IPA，也不一定适用于通过其他登录来源取得的同一应用。每个新的处理任务仍然需要单独校验。

### 五、一次完整的使用流程

以 App Store 应用为例：

1.  按名称、App ID、Bundle ID 或商店链接搜索应用。公开搜索不要求先登录。
2.  进入应用详情，选择账户、商店区域和可用版本。
3.  准备匹配的凭据：导入文件、从设备提取，或者使用经过验证的 Mac 本地模型。
4.  下载 IPA。程序保存原始包后，自动尝试处理本地副本。
5.  在处理记录中查看匹配和验证结果。
6.  根据用途导出原始 IPA 或解密后的 IPA。

对于已经下载到本地的 IPA，也可以跳过商店搜索，直接导入并选择合适的凭据来源。

### 六、与常见工具的分工

bagbak、frida-ios-dump 等工具更偏向从越狱设备上的运行进程提取内容，适合已经与 Frida 工作流结合的场景。

ipatool 主要解决 App Store 的认证与 IPA 下载，本身不负责完整的 FairPlay 解密流程。

IPA-Decrypt 的重点是把以下几件事放到同一个图形界面里：

-   App Store / TestFlight IPA 下载；
-   可用版本选择；
-   本地 IPA 导入；
-   凭据提取、导入和去重；
-   基于实际许可证的匹配；
-   离线解密与原包保留；
-   原始包和解密结果导出。

它不负责 tweak 注入，也不是签名工具。解密后的 IPA 在安装前仍然需要重新签名。

### 七、验证与构建

Mac 1.0.9 包目前完成了 macOS 15 / arm64 启动、内置 helper 检查，以及在空缓存、禁止网络条件下执行实际 ARM64 proof-engine 的验证；执行后还会再次检查签名。

仓库提供的检查和构建入口包括：

```bash
python3 scripts/verify-dependencies.py
bash scripts/test.sh
bash scripts/build.sh macos
bash scripts/build.sh ios
```

不过，源码压缩包并不等于完整构建环境。原生库和外部运行时资源需要按照构建文档单独准备，尤其是完整登录流程涉及的资源，不能认为 clone 后执行一条命令就必然得到可发布的应用。

### 八、目前已知限制

为了避免把实验结果写成“全平台通用”，目前的限制也列在这里：

-   macOS 版要求 Apple Silicon 和 macOS 15 或更高版本。
-   Mac 构建采用 ad-hoc 签名，尚未公证，首次打开需要经过 macOS 的“仍要打开”流程。
-   iOS 提供的是未签名 IPA，需要自行完成有效签名。
-   iOS 构建已有设备和资源检查，但全新物理设备上的完整首装流程尚未完成验收。
-   TestFlight 使用非公开客户端协议，Apple 调整服务后可能出现兼容问题。
-   Mac 本地模型存在 Store 注册状态和许可证匹配限制，不是通用凭据。
-   保存的密码目前使用本地 JSON，未提供应用层加密，不建议在共享机器上保存真实账户密码。
-   解密产物仍需重新签名，工具本身不完成安装。
-   本项目仅用于安全研究以及你有权访问和分析的应用。
