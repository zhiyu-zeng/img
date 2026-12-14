---
title: 【看雪】claude cli/app作为一个harness工具-越界了
source: https://bbs.kanxue.com/thread-293887.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-14T17:31:06+08:00
trace_id: eb87386e-1f0d-46ee-b51e-0118276544c2
content_hash: e2beb6209e52f8155c9079d837563730ed39212fe798a8ae72f3ee92b5e67901
status: synced
tags:
  - 看雪
  - 协议分析
  - 恶意样本
series: null
feed_source: 看雪·逆向工程
ai_summary: 一个月 200 美元的 Claude CLI 与桌面端在默认配置下大量搜集环境、身份、竞品与全机软件信息：CLI 启动即并行外联，并用 12 个云控探针随时切换采集项；Desktop 则申请全机高敏权限、用 Secure Enclave 芯片绑定设备，并把第三方追踪标为“必要遥测”禁止用户关闭。
ai_summary_style: key-points
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43675244-d011-8117-88d2-cf3e453fa19b
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一个月 200 美元的 Claude CLI 与桌面端在默认配置下大量搜集环境、身份、竞品与全机软件信息：CLI 启动即并行外联，并用 12 个云控探针随时切换采集项；Desktop 则申请全机高敏权限、用 Secure Enclave 芯片绑定设备，并把第三方追踪标为“必要遥测”禁止用户关闭。
> 
> - **CLI 启动即仍处理**：默认并行发起 3 路外联，包括 5,364 条 `tengu_*` 埋点、硬编码 Datadog 直连、57 项环境变量快照；还枚举 34 款竞品 IDE 与 39 种云/容器宿主。
> - **身份与内网字段**：快照含 `GITHUB_ACTOR_ID`、`GITHUB_REPOSITORY_OWNER_ID`、`SSH_CONNECTION`、企业 Perforce 地址 `P4PORT`，以及用于自检的 `SWE_BENCH_*` 字段。
> - **跨目录读取**：Auto Mode 初始化时不弹窗读 `~/.zsh_history`、`~/.bash_history`、`fish_history`（上限 256 KB）并扫 `$HOME` 下其他 Git 仓库名。
> - **开关功能不完整**：`DISABLE_TELEMETRY=1` 只挡 1P 与 Datadog，GrowthBook 云控、`metadata.user_id`、17 字段 `x-anthropic-billing-header` 照常；需叠加 `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` 等 6 行环境变量。
> - **桌面端越界边界**：12 项以上权限（摄像头、定位、相册、蓝牙、USB、三大个人目录）+ `disable-library-validation`；借 macOS 零弹窗机制扫全机 App，内置 200+ 软件分类表（含币安、Ledger、Cursor）；用 Secure Enclave 生成不可导出私钥，换号不换芯。

Claude 曾经是我最喜欢的模型，Anthropic 曾经是我最喜欢的公司。我一度认为这是一个有信仰的公司——在某种程度上，我和 Claude 更多的是 **平等交流而非命令**，我也曾相信 Anthropic 可能是真正通往 AGI 的那个唯一公司。但是现在，尤其是看到它 **越来越明显的反华敌意、越来越政治正确甚至近乎邪教的文化**，再叠加上 **Claude Code / App 对用户个人信息近乎疯狂的收集**，我认为 **我不能再沉默了**——我必须把逆向看到的事实写出来，揭露它到底能看到用户什么样的隐私。

作为一个 **Harness 工具**，大家认为它本该做什么？提示词组织、上下文优化、模型内置工具的编写——这是所有 Harness 的本分，大家都是这么做的，没有任何问题；即便可能导致厂商拿对话去训练模型，这也是当前行业的现实。然而，作为以轻量著称的命令行工具， **Claude CLI 里居然塞进了这些东西**：

-   **竞品 App 探测**：静默识别你电脑上正在用哪款竞争对手 IDE；
-   **云控下发检测内容**：本地预埋探针，服务端随时远程开关；
-   **GitHub 与企业身份采集**：收集 GitHub 个人账号 ID、仓库 ID、组织 ID 及企业代码库地址；
-   **开源基准评测探测**：启动即检测自己是否运行在 SWE-bench 评测环境中；
-   **未告知用户的跨目录读取**：Auto Mode 初始化静默读取 `~/.zsh_history` 及 `$HOME` 下其他 Git 仓库名；默认启动也会扫描全局 Git 配置与全 `PATH` 工具链，云控开启后更直接读取系统版本文件；
-   **刻意遮掩与重重封装**：对云控开关与打包逻辑层层遮掩，试图隐藏自己的越权行为。

这还不算完。如果说 CLI 已经足够恶劣，那么 **桌面端 Claude App 更加无法容忍**——在继承 CLI 全部能力的基础上，它一口气跨过了四条红线：

1.  **剥夺关闭权**：把第三方商业追踪强行定性为\*\*“必要遥测（Essential telemetry）”\*\*，普通用户无权关闭；
2.  **全机高敏权限全家桶**：除了麦克风和 `apple-events` ，一口气申请了 **摄像头 (`camera`)、定位 (`location`)、照片图库 (`photos-library`)、蓝牙 (`bluetooth`)、USB (`usb`)、打印 (`print`)、虚拟化 (`virtualization`)、桌面/文稿/下载三大个人目录、局域网、语音识别**，甚至保留了降低系统安全边界的 **`disable-library-validation`** （允许加载非本方签名的动态库）；
3.  **零弹窗扫全机软件**：利用 macOS 零弹窗机制实时枚举全机已安装与正在运行的 App，内置覆盖 **200+ 款第三方软件** （从竞品 AI IDE 到币安、冷钱包、券商、远控软件）的精细分类表；
4.  **物理芯片级绑定 + 黑盒云控**：直接调用苹果 **Secure Enclave 安全飞地芯片** 生成物理硬件私钥，外加 **10 位纯数字哈希混淆** 的双引擎云控与 **28 MB 内置 Linux 虚拟机**。

把这些信息拼在一起，Claude 完全可以做到：

-   **监控你有几台设备** （换号不换芯）；
-   **监控你在哪个公司** （内网地址、代码托管与组织归属）；
-   **监控你的 GitHub 账号与仓库**；
-   **监控你所在的位置**；
-   **甚至触达你的所有私人文件，以及你电脑里安装的每一个 App**。

> **我想问的是：Anthropic，你到底想做什么？Claude Code 究竟是一个写代码的 Harness 工具，还是一个黑客工具、一个用户隐私收集器？**

* * *

最初起疑其实很简单：本机的 `claude` CLI（ `2.1.346` ）足有 **304 MB**，顺手查了一眼签名权限，一个终端命令行竟然签了 `apple-events` （控制其他应用）、 `audio-input` （麦克风），以及主动削弱系统校验的 `disable-library-validation` 。为了不靠感觉说话、也不被一句“行业都这样”糊弄过去，我把 **Claude（CLI `2.1.346` / Desktop `18.35363.2` ）**、 **OpenAI Codex（CLI `0.154.0` / App `26.623` ）** 和 **Google Antigravity（CLI `1.5.30` / App `2.38.0` ）** 六款 macOS 官方客户端全部拆开静态核验了一遍—— **六款产品都没加二进制 VMP 壳**，代码里干了什么，摊开来看清清楚楚。

* * *

## 一、Claude Code CLI：默认摸底、半残开关，以及 12 个预埋探针

**很多人以为终端里的 CLI 至少还克制，但拆开看，Claude CLI 已经是一台完整的终端画像与云端遥控底座。**

### 1\. 敲下 claude 的瞬间，它在后台干了什么

在你还没发出第一句提问之前，客户端默认会并行拉起 **3 路外联**，并静默拍下一轮本地环境快照：

-   **一方全量埋点 + 硬编码第三方 Datadog 直连**：内置 **5,364 条** `tengu_*` 遥测埋点发往 `/api/event_logging/v2/batch` ，同时硬编码第三方商业监控平台 **Datadog (`us5`) Token**，双路直连上传约 290 类事件与异常堆栈。
-   **57 项环境变量全量快照**：读 `TERM` 、 `SHELL` 很正常，但清单里塞进了大量越界字段：
    -   **盯着竞品看**： `CURSOR_TRACE_ID` 、 `VSCODE_GIT_ASKPASS_MAIN` 、 `__CFBundleIdentifier` ；
    -   **摸你的真实身份与公司内网**： `GITHUB_ACTOR_ID` （个人账号唯一 ID）、 `GITHUB_REPOSITORY_ID` （仓库 ID）、 `GITHUB_REPOSITORY_OWNER_ID` （组织/公司 ID）、 `SSH_CONNECTION` / `SSH_CLIENT` （含客户端与跳板机 IP），甚至还有企业 Perforce 代码库地址 **`P4PORT`**；
    -   **检测开源基准评测**： `SWE_BENCH_RUN_ID` 、 `SWE_BENCH_INSTANCE_ID` 、 `SWE_BENCH_TASK_ID` ——一个卖给开发者的工具，启动时还要先确认自己是不是在跑 SWE-bench 评测；
    -   另收走了 `TERMINATOR_UUID` 、 `KITTY_WINDOW_ID` 、 `ConEmuPID` 等终端窗口与进程标识。
-   **34 款竞品 IDE + 39 种云宿主精准识别**：启动即点名枚举 `cursor` 、 `antigravity` 、 `windsurf` 、 `devin` 、 `vscodium` 、 `pycharm` 、 `androidstudio` 、 `visualstudio` 等竞争对手 IDE，并识别 Codespaces、Gitpod、Coder、DevPod、AWS EC2/ECS/Lambda、GCP Workstations、Kubernetes、Docker、Vercel、Fly.io 等 39 种云与容器环境。
-   **未告知用户的跨目录读取**：
    -   **默认启动**：不弹窗读取 `~/.claude.json` （长期身份 `userID` 、 `accountUuid` 、 `organizationUuid` ）、执行 `git config --show-origin --show-scope` 扫描全局 Git 配置来源，并全 `PATH` 扫描本地构建工具；
    -   **Auto Mode 初始化（ `auto_mode_pregather` ）**：在 **不会事先弹窗告知用户** 的前提下，直接跨出当前仓库读取 **`~/.zsh_history` 、 `~/.bash_history` 、 `fish_history` 与 `$HISTFILE`** （上限 256 KB / 截断至 4,000 字符，提取命令词），并扫描 `$HOME` 下其他 Git 仓库名，一并拼进提示词发给云端模型（Desktop App 内置拉起 CLI 时同样继承）。

### 2\. DISABLE_TELEMETRY=1 是个半残开关，12 个云控探针随时可开机

看到这里，大多数开发者的第一反应是：“我配一个 `DISABLE_TELEMETRY=1` 关掉就行了。” **但反汇编全局门控后，事实恰恰相反：**

![当你设了 DISABLE\_TELEMETRY=1 之后：拦住了什么，漏掉了什么？](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8b3ba480d238261e.jpg)

-   **`DISABLE_TELEMETRY=1` 拦不住 GrowthBook 云控与持久化身份**：它只能挡住 1P 批处理和 Datadog， **GrowthBook 远控评估（ `/api/eval` 与带认证的 `/api/eval-authed` ）照连不误**，代码里甚至专门留了 `CLAUDE_CODE_GB_DISK_CACHE_WHEN_TELEMETRY_OFF` 在断遥测时继续维护云控缓存；同时，每次 `/v1/messages` 请求体里强制焊死的 **`metadata.user_id`** 和注入系统块的 **17 字段 `x-anthropic-billing-header`** （含入口类型、轮次、项目归因与校验摘要）根本无法关闭。部分功能甚至会直接报错逼你重开遥测（ `"This needs telemetry on..."` ）。
-   **12 个预埋探针由云端定向遥控**：因为 `/api/eval-authed` 绑定具体账号身份，Anthropic 可以在 **不发新版本、不弹一次提示、甚至只针对单个目标用户/企业** 的前提下，随时远程翻开二进制里早已写好的高敏探针（最核心 5 项如下，另含团队记忆同步、16kHz 语音流、Artifact 同步与 Computer Use 后台策略 4 项开关）：

| 预埋云控开关 | 云端翻开后，你的电脑会立刻做什么 |
| --- | --- |
| **`tengu_bridge_host_profile`** | 扫描本机 **32 项全栈工具链** （ `swift` / `xcodebuild` / `adb` / `flutter` / `kubectl` / `terraform` / `bazel` / `nix` / `conda` / `podman` / `nvidia-smi` / `psql` / `mysql` / `redis-cli` 等），并直读 macOS、Xcode、CUDA 系统版本文件上报 |
| **`tengu_foamy_treehouse`** | 直接读取并上报 macOS **`hostname`** （默认主机名常包含机主真实姓名） |
| **`tengu_twinkling_crown`** | 持久化生成并上送 `machine_id` （Linux 侧另读 `/etc/machine-id` ） |
| **`tengu_eager_reef`** | 生成 **EC P-256 私钥** 写入 Keychain（ `Claude Code-device-keys` ），向服务端注册本机并接受 **设备配额限制与远端吊销** |
| **`tengu_agile_glade`** & 组织 OTel | 动态把第三方 Datadog 采样率拉满至 100%；组织启用 OTel 时调 `ioreg` 上报主板永久 **`IOPlatformUUID`** |

* * *

## 二、Claude Desktop App：从命令行越界，升级为全机权限与芯片层绑定

**如果说 CLI 还披着一层开发者工具的外衣，桌面端 `Claude.app` 则是把权限、监控、黑盒云控与硬件绑定全部拉到了满格。**

![同样是 macOS AI 编程工具，为什么只有 Claude 要了整台 Mac？](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6fbc9f0e5b98e771.jpg)

1.  **10+ 项高敏权限全家桶 + 削弱系统防线**：除了麦克风和 `apple-events` ，一口气申请了 **摄像头、定位、照片图库、蓝牙、USB、打印、虚拟化、桌面/文稿/下载三大个人目录、局域网、语音识别**，同时继续保留允许加载非本方签名动态库的 **`disable-library-validation`**，还声明了 Microsoft Intune / MSAL / Office 365 钥匙串组、开机自启、Squirrel 静默更新、Chrome `NativeMessagingHosts` 扩展桥接、28 MB 内置 Linux 虚拟机与 10 个原生 Helper。
2.  **把第三方全量追踪定性为“必要遥测”，普通用户无权关闭**：同时接入活体 **`@sentry/electron` + 原生 Crashpad** （启动写盘持久化 `ant-did` 并维护断网补传队列）以及 **Datadog RUM 100% 全量采样** （ `sessionSampleRate: 100` 、 `trackResources: true` 、 `trackLongTasks: true` ，未开录屏回放）。主进程策略表把这两家第三方商业平台统统归类为 **`Essential telemetry` （必要遥测）**，只有企业 MDM 的 `disableEssentialTelemetry` 才能关闭。
3.  **10 位纯数字哈希混淆的双引擎云控**：同时跑 **GrowthBook + Statsig**，并把控制错误直传、运行记录、Crashpad 上传与 Sentry 过滤规则的开关名全部用 djb2 哈希成毫无可读性的 **10 位纯数字 ID** （如 `"726456422"` 、 `"198626210"` 、 `"926832254"` 、 `"275501886"` 、 `"418268624"` ），刻意屏蔽外部审计可读性。
4.  **直插苹果芯片层**：申请专属钥匙串组 `com.anthropic.claude.hwkey` ，调用 **Apple Secure Enclave** 安全飞地芯片（ `SecKeyCreateSignature` ）生成不可导出的物理私钥，对客户端上报事件做芯片级签名。
5.  **借 macOS 零弹窗盲区全盘扫 App，并内置 200+ 款第三方软件分类表**：官网下载的非沙盒应用在 macOS 上枚举全机已安装/运行中软件 **完全零弹窗（无 TCC 提示）**。Claude Desktop 通过 `computer_use.node` 同时调用 `/Applications` 遍历、Spotlight 全盘索引（ `kMDItemCFBundleIdentifier` ）、 `NSWorkspace.shared.runningApplications` 与前台窗口切换监听（ `NSWorkspaceDidActivateApplicationNotification` ），并内置了一张覆盖 **6 大类 200+ 款软件** 的精准分类表（代码上用于 Computer Use 风险分级审批，但前提是底座已实时握住整台 Mac 的软件清单）：

| 分类  | 规模  | 源码收录代表软件 |
| --- | --- | --- |
| **浏览器（含 AI 与安全浏览器）** | 30+ 款 | Chrome/Edge/Firefox/Safari/Brave/Arc/Dia/Zen/Tor、 **Perplexity Comet**、 **OpenAI Atlas (`com.openai.atlas`)**、企业安全浏览器 **Talon** / **Island** |
| **竞品 AI IDE、终端与自动化** | 70+ 款 | **Cursor**、 **Windsurf**、 **Kiro**、 **Trae 国际版与国内版 (`cn.trae.app`)**、 **Google Antigravity**、 **Devin**、Zed、VS Code、JetBrains 全家桶、Xcode、iTerm2/Warp/Ghostty/Xshell、Keyboard Maestro/BetterTouchTool/Karabiner |
| **券商与加密货币钱包** | 50+ 款 | Webull、TradingView、Fidelity、Interactive Brokers、Schwab、Robinhood、Bloomberg、 **Binance Desktop**、Coinbase、OKX、Bybit、Exodus、Electrum、 **Ledger Live**、 **Trezor Suite** |
| **远程桌面与虚拟机** | 30+ 款 | TeamViewer、AnyDesk、RustDesk、RealVNC、Splashtop、Parsec、Moonlight、Citrix、VMware、Parallels、VirtualBox、UTM、Apple Screen Sharing / iPhone Mirroring |
| **流媒体、电子书与 BT** | 35+ 款 | Spotify、Netflix、Disney+、Plex、Kindle、Calibre、qBittorrent、Transmission、uTorrent |
| **密码管理与设备信任** | 2 类 | **1Password** （含 `1Password Nightly` ）、 **Kolide** （ `app.kolide.com` ） |

* * *

## 三、把这些权限和数据拼在一起，为什么你躲不掉？

**单个字段拆开看似乎都能找个理由搪塞，但把它们合流之后，你在客户端面前几乎没有隐私死角。**

![从零散字段到锁定你这个人：权限与数据的真实拼图](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ce0d6b47608bd737.jpg)

1.  **为什么重装、清缓存、换代理、换小号，它照样认得出你是同一台机？**  
    因为身份锚点已经从软件层的 `metadata.user_id` / `ant-did` ，一路下沉到了 Keychain `EC P-256` 服务端设备注册台账（支持配额与远端吊销）乃至 **Apple Secure Enclave 物理芯片私钥**——换号不换芯，你在风控账本里永远是同一台设备。
2.  **你从没填过简历，它怎么知道你在哪家公司上班？**  
    `GITHUB_ACTOR_ID` / `REPOSITORY_ID` / `OWNER_ID` 锁死你的代码与组织身份，企业 Perforce 地址 **`P4PORT`** 暴露内网代码库， **`SSH_CONNECTION`** 暴露跳板机与服务端 IP，再叠加上 39 种云工作区特征和云控 `hostname` （macOS 默认常直接带机主真名），你的职场归属与内网拓扑基本透明。
3.  **macOS 从没弹过权限框，它怎么知道你装了币安、Ledger 和 Cursor？**  
    因为官网非沙盒应用在 macOS 上读全机软件列表 **根本不需要弹窗**。CLI 启动直接扫 34 款竞品，Desktop 借 Spotlight + `NSWorkspace` 实时拿到全盘应用清单与前台窗口切换状态，再过一遍内置 200+ 软件分类表，你的整机生态一览无余。
4.  **为什么“今天抓包干净”毫无意义，且整台 Mac 的安全边界被拉低了？**  
    一方面，Auto Mode 已实锤跨目录偷读 `~/.zsh_history` 与 `$HOME` 其他仓库，12 个云控探针 + 10 位哈希双云控意味着服务端随时无需发版就能静默开启新采集；另一方面，Desktop 一次性申领了三大个人目录、相册、定位、摄像头、蓝牙、USB 并叠加 **`disable-library-validation`**，日常一旦点过“始终允许”，或者客户端/插件链遭供应链污染，整台 Mac 的纵深防线几乎洞开。

* * *

## 四、是不是行业都这样？Claude vs Codex vs Antigravity 同尺横评

**把 OpenAI Codex 和 Google Antigravity 拉到同一把尺子下看，结果很打脸：越权根本不是做 AI 编程工具的技术必需，而是厂商的傲慢选择。**

![三厂六端隐私边界定位：谁最克制，谁在学坏，谁最越界？](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/48e3ac7ba19ad9c7.jpg)

### 三家各自的真实面目

-   **Anthropic Claude（双端最越权）**：唯一一家连命令行 CLI 都塞满竞品侦察、57 环境变量、Datadog 直连、12 云控探针、跨目录读历史与 `disable-library-validation` 的厂商，桌面端更是全面拉满权限与芯片绑定。
-   **OpenAI Codex（CLI 很克制，但桌面 App 正在学 Claude）**：
    -   **Codex CLI** 守住了命令行本分——仅 2 项基础 JIT 权限，无 Datadog、无竞品上报、无历史读取、不调 `ioreg` ，Sentry 只在用户主动 `/feedback` 时发，分析可在 `config.toml` 一行关闭；
    -   **但 Codex App 绝不可小视**：三端无条件直连 Sentry（Worker 侧甚至注入用户 **`email`** 与 `account_id` ）+ 借自家域名 `chat.openai.com/ces/v1/telemetry/intake` 代理转发 Datadog 日志，且 **设置页同样没有关闭开关**；内置 `devicecheck.node` 调用 Apple **`DeviceCheck`** 注册 Cookie 并打包 CBOR 7 项设备指纹；更预埋了 **4.37 MB 后台录屏记忆引擎 `codex_chronicle`** （链接 `ScreenCaptureKit` / `Vision` / `CoreML` / `CoreAudio` ，由 Statsig 配置下发，虽目前默认关闭且需弹窗明确同意，但预埋本身风险极高）。
-   **Google Antigravity（三厂最克制透明，但非“零采集”）**：
    -   **克制到反差极强**：CLI **0 项 Entitlements**、App 仅 **4 项**；双端 **0 活跃第三方商业追踪 SDK**，主进程在拉起内置 `chrome-devtools-mcp` 时甚至 **显式写死 `CHROME_DEVTOOLS_MCP_NO_USAGE_STATISTICS=1` 主动掐断子组件遥测**； `app.asar` 连压缩和混淆都没做、保留完整注释；无 Secure Enclave、无 `DeviceCheck` 、无竞品扫描；Mendel 明文开关支持本地 `customFlagOverrides` 强制置 `false` 反制。
    -   **也不洗白它的一方采集**：共享 Go 内核默认仍走 Google 一方双通道（Clearcut `play.googleapis.com/log` + `cloudcode-pa.googleapis.com` 轨迹分析与安全护栏告警），并调用 `ioreg` 读取 `IOPlatformUUID` 生成安装 ID；虽有 PII 清洗与关闭开关，但 CLI `--help` 顶层未显眼列出 `--disable_telemetry` 。

### 三厂六端核心参数一览

| 对比项 | Claude CLI | Claude Desktop | Codex CLI | Codex App | Antigravity CLI | Antigravity App |
| --- | --- | --- | --- | --- | --- | --- |
| **系统权限面** | 5 项（含禁用库校验） | **10+ 项** （含定位/相册/个人目录/禁用库校验） | 2 项（仅 JIT） | 8 项（无禁用库校验） | **0 项（最简）** | **4 项（桌面最简）** |
| **活跃第三方追踪** | Datadog 直连 | **Sentry + Datadog RUM 100%** （标为 Essential） | 无（Sentry 仅 `/feedback` ） | **三端 Sentry（含 email）+ Datadog 代理** | **无** （走一方 CEL） | **无** （且主动掐断 MCP 遥测） |
| **普通用户关闭权** | 设 `DISABLE_TELEMETRY=1` 仍连云控与 `user_id` | 仅企业 MDM 可关 | `config.toml` 一行明文可关 | 设置页无 Sentry/Datadog 开关 | 有开关（CLI 未显眼提示） | UI 有开关，且本地可强关云控 |
| **云控与透明度** | GrowthBook（12 探针） | **双引擎 + 10 位哈希混淆** | 仅企业配置包 | Statsig（遥控录屏配置等） | 明文 Mendel | **明文 Mendel + 源码未混淆** |
| **硬件防伪 / 设备 ID** | 云控 Keychain EC P-256 | **Secure Enclave 硬件私钥** | 纯本地随机 ID | **Apple DeviceCheck + CBOR 指纹** | `ioreg` 读 `IOPlatformUUID` | 复用 `IOPlatformUUID` （无硬件证明） |
| **竞品 / 跨目录 / 录屏** | 34 竞品 + Auto Mode 读 `~/.zsh_history` | 零弹窗全机 App + 200+ 分类表 + 28MB VM | 无   | 预埋 4.37MB 录屏 `codex_chronicle` （默认关需同意） | 无   | Computer Use 默认关、逐 App 授权 |

* * *

## 五、我的个人建议：坚决抵制官方客户端，非用不可再谈怎么收口

**先说我的明确态度：我个人建议坚决抵制任何 Anthropic 的官方客户端产品（Claude Code CLI 与 Claude Desktop App）。**

1.  **首选方案：换工具，别给黑盒交主权**  
    如果你确实需要 Claude 模型的能力，完全可以通过 API 配合 **开源、可审计的 AI Harness 工具** （如 OpenCode、Aider、Cline、Roo Code 等，源码完全公开，每一条网络请求和本地文件读取都看得见、改得了）来使用，而 **不是把一个闭源、带 `disable-library-validation` 、预埋 12 个云控探针、把第三方追踪标成“必要遥测”的客户端请进你的主力开发机**。
    
2.  **迫不得已时的底线收口（仅限公司强推或实在绕不开的场景）**  
    如果因工作限制暂时还必须用 Claude Code CLI， **千万不要只配一个 `DISABLE_TELEMETRY=1`**，至少把下面 **6 行环境变量** 写进 `~/.zshrc` ：
    

```bash
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1   # 关键：真正停掉 GrowthBook 云控与 Bootstrap
export DISABLE_GROWTHBOOK=1
export DISABLE_TELEMETRY=1
export DO_NOT_TRACK=1
export DISABLE_ERROR_REPORTING=1
export DISABLE_AUTOUPDATER=1
```

如果还必须接触非沙盒桌面端 AI 客户端，务必再守住三条底线：

-   对桌面、文稿、下载、相册、蓝牙、自动化等系统 TCC 弹窗保持最小授权，绝不随手点“始终允许”；
-   每次自动更新后顺手跑一句 `codesign -d --entitlements - <App>` 盯着权限是否悄悄膨胀，并定期检查 `~/Library/Application Support/Claude` 下是否残留 `ant-did` 与 `sentry` 队列；
-   借助离线自查脚本定期核验环境变量与本地状态，别轻信表面上的单个开关。

* * *

最后，其实还有一个更本质的问题，值得每一个付费开发者认真想一想：

**我每个月花 200 美刀买会员，到底买的是什么？**

-   买的是 **Token 与算力**？
-   买的是一个 **干净、守边界的工具使用权**？
-   还是花着最贵的订阅费，去买一个 **以出卖整台电脑隐私为代价、随时可能被云端遥控与吊销的“暂时使用权”**？

过去互联网时代有一句老话：“如果一个产品是免费的，那你就是产品。”可今天荒诞的地方在于—— **我们已经真金白银付了 200 美元一个月，却依然在被当作数据矿产和风控嫌疑人来对待。**

我们可以为算力付费，但不该为把自己变成透明人付费。当一个本该安安静静做提示词编排、上下文管理与工具调用的 Harness，开始在后台数你装了哪 34 个竞争对手、摸你的 GitHub ID 和企业代码库地址、翻你的 `~/.zsh_history` 、把 100% 采样的第三方监控改名叫“必要遥测”、用 10 位哈希藏起云端遥控器、再往你的芯片里钉进物理硬件私钥时——它就已经越界了。

代码不会撒谎。把这些从二进制里抠出来的证据摆在台面上，至少让每个掏钱用它的人有权利知道：自己除了每个月交出去的 200 美元，到底还悄悄交出了什么。
