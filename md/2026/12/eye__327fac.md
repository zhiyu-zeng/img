---
title: eye
source: https://cyrus-studio.github.io/blog/posts/%E5%91%8A%E5%88%AB%E7%BA%AF%E6%89%8B%E5%B7%A5%E9%80%86%E5%90%91ida-mcp-+-ai-%E5%AE%9E%E7%8E%B0-so-%E8%87%AA%E5%8A%A8%E5%8C%96%E5%88%86%E6%9E%90/
source_host: cyrus-studio.github.io
clip_date: 2026-12-16T16:15:26+08:00
trace_id: ea9934cb-4b92-49e4-b64b-a6a6dd193202
content_hash: f4b67bbbed053c074933577be018fe9591a6aa7a727a7298f4db78d0d45899e4
status: synced
tags:
  - AI辅助逆向
  - 安全工具
series: null
feed_source: Cyrus Studio·安卓逆向
ai_summary: Hex-Rays 官方 IDA MCP 让 Codex/Claude 直接调用 IDA Pro 分析二进制，但安装失败通常是因为 IDA 9.4 误用了旧版 Python 3.8；切换解释器后即可解决。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43875244-d011-81dd-8889-d98d20d2ace7
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Hex-Rays 官方 IDA MCP 让 Codex/Claude 直接调用 IDA Pro 分析二进制，但安装失败通常是因为 IDA 9.4 误用了旧版 Python 3.8；切换解释器后即可解决。
> 
> - **作用：** 通过 MCP 将 IDA Pro 与 AI 客户端连接，可读取反汇编、反编译伪代码及函数调用/交叉引用。
> - **环境要求：** 需 Git、uv 已加入 PATH，Python 3.11+，IDA 9.4+ 且包含 idalib。
> - **典型报错：** `mcp install` 找不到 `ida-nexus>=0.13.0`，根因是 IDA 9.4 实际仍在调用 IDA 7.7 的 Python 3.8。
> - **修复流程：** 用 `idapyswitch` 指向 `python312.dll`，执行 `create-environment`，经 `doctor` 验证后重新安装 MCP。
> - **Codex 配置：** 使用 `uvx --exclude-newer=1s ida-mcp stdio --agent=codex-desktop`，可在图形界面添加或写入 `.codex/config.toml`。

> 版权归作者所有，如有转发，请注明文章出处： [https://cyrus-studio.github.io/blog/](https://cyrus-studio.github.io/blog/)

## 一、Hex-Rays IDA MCP

**Hex-Rays IDA MCP** 是 Hex-Rays 官方推出的 IDA Pro MCP 服务，能够通过 MCP 协议将 IDA Pro 与 AI 助手（如 Codex、Claude）连接起来。

它能让 AI 能够直接调用 IDA 的分析能力，读取反汇编代码、反编译伪代码、查询函数调用关系和交叉引用等，辅助理解二进制程序的内部逻辑，提高软件逆向分析效率。

相关链接：

-   IDA MCP 文档： [https://docs.hex-rays.com/add-ons/mcp](https://docs.hex-rays.com/add-ons/mcp)
    
-   项目地址： [https://github.com/HexRaysSA/ida-mcp](https://github.com/HexRaysSA/ida-mcp)
    
-   IDA Pro 9.4 下载安装地址： [https://bbs.kanxue.com/thread-293045.htm](https://bbs.kanxue.com/thread-293045.htm)
    

方案如下：

-   IDA Pro 9.4：负责加载和分析 SO 文件。
    
-   Hex-Rays IDA MCP：提供 IDA 的 MCP 接口。
    
-   Codex：作为 AI 客户端，调用 MCP 工具。
    
-   Python 3.11+：运行 MCP Server 及相关组件。
    

## 二、安装前检查环境

打开 PowerShell，先检查以下工具。

1.  检查 Git、uv、Python

```bash
git --version
uv --version
py -0p
```

官方项目要求：

| 组件  | 要求  |
| --- | --- |
| Git | 已安装并加入 PATH |
| uv  | 已安装并加入 PATH |
| Python | 3.11+ |
| IDA | 9.4+，包含 idalib |

uv 是一个用 Rust 编写的 Python 包管理器和项目管理工具。如果还没有安装 uv，可以执行：

```
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

## 三、安装 Hex-Rays IDA MCP

官方提供了自动安装方式，推荐直接使用。

在 PowerShell 执行：

```
uvx ida-hcli mcp install
```

## 四、解决环境冲突问题

```
(anti-app) PS D:\> uvx ida-hcli mcp install
Installed 32 packages in 1.82s
Warning: IDA's Python environment is not the recommended setup.
  warning IDA's Python is not a virtual environment: D:\App\IDA_Pro\IDA_Pro_7.7\python38\python.exe
Run `uvx ida-hcli ida python doctor` for details and fixes.
To skip this check: `uvx ida-hcli plugin --no-python-environment-check install <name>`
Error: pip failed: No matching distribution found for ida-nexus>=0.13.0. Set HCLI_DEBUG=1 to see the output of pip.
Aborted.
```

从报错来看，是 **HCLI 在安装 IDA MCP 相关组件时，无法找到 \*\* ida-nexus>=0.13.0** 这个 Python 包的可安装版本。\*\*

在 PowerShell 执行：

```
uvx ida-hcli ida python explain-environment
```

这个命令会显示 HCLI 如何选择 IDA 安装目录、版本以及 Python 解释器。

输出如下：

```
(anti-app) PS D:\> uvx ida-hcli ida python explain-environment
Installed 32 packages in 653ms
Known IDA installations
  D:\App\IDA Professional 9.4  (v9.4)

Selected installation
  install dir: D:\App\IDA Professional 9.4  (via C:\Users\17759\AppData\Roaming\Hex-Rays\IDA Pro\ida-config.json)
  # IDA 9.4 识别正确

Architecture and version
  ida binary: D:\App\IDA Professional 9.4\ida.exe
  binary arch: x86_64  (via ida.exe binary header)
  platform: windows-x86_64
  ida version: 9.4  (via Windows registry)

Python environment
  $VIRTUAL_ENV: not set
  $IDAPYTHON_VENV_EXECUTABLE: not set
  idat probe: success
    sys.prefix: D:\App\IDA_Pro\IDA_Pro_7.7\python38
    sys.base_prefix: D:\App\IDA_Pro\IDA_Pro_7.7\python38
    sys.executable: D:\App\IDA Professional 9.4\idat.exe
    $VIRTUAL_ENV: None
    $IDAPYTHON_VENV_EXECUTABLE: None
    sys.version_info: 3.8
  python exe: D:\App\IDA_Pro\IDA_Pro_7.7\python38\python.exe  (via derived from idat probe)
  # IDA 9.4 启动后，Python 却指向旧版
  
IDAPython virtualenv
  none detected

Python version
  final python exe: D:\App\IDA_Pro\IDA_Pro_7.7\python38\python.exe
  probed version: 3.8  (via running python.exe)
  HCLI interpreter: 3.10  (via C:\Users\17759\AppData\Local\uv\cache\archive-v0\9TnEXjAHOX67We0w\Scripts\python.exe)
  # HCLI 自身的 Python 是 3.10
  # 这个 Python 是 uv 为 HCLI 创建的运行环境，不等于 IDA 使用的 Python。
  
To use a virtualenv with IDA, run `uvx ida-hcli ida python create-environment`, or check the current setup with `uvx ida-hcli ida
python doctor`.
To change IDA's Python, use idapyswitch to point at a different interpreter.
Warning: Python 3.8 has reached end-of-life. Many IDA plugins may not support it. Consider upgrading to a newer Python and using
idapyswitch to point IDA at it.
```

IDA 9.4 已经被 HCLI 正确识别，但是它实际启动时使用的 Python 仍然是 IDA 7.7 的 Python 3.8。

## 1\. 查看本机 Python 版本

```
(anti-app) PS D:\> py -0p
 -V:3.12 *        D:\App\python\python.exe
```

满足 IDA MCP 要求的 Python 3.11+。

## 2\. 切换 IDA 9.4 的 Python DLL

```
& "D:\App\IDA Professional 9.4\idapyswitch.exe" -s "D:\App\python\python312.dll"
```

这会修改 IDA 使用的 Python DLL 注册配置，不会修改 IDA 7.7 的 Python 环境。

## 3\. 创建 IDA 专用虚拟环境

切换成功后，执行：

```
uvx ida-hcli ida python create-environment
```

HCLI 会根据 IDA 当前注册的 Python 3.12 创建独立虚拟环境，并配置 IDAPYTHON_VENV_EXECUTABLE 让 IDA 使用它。

## 4\. 验证环境

```
uvx ida-hcli ida python doctor
```

理想情况下应该看到：

```yaml
IDA installation
  directory: D:\App\IDA Professional 9.4 (via C:\Users\17759\AppData\Roaming\Hex-Rays\IDA Pro\ida-config.json)
  version: 9.4
  platform: windows-x86_64
  user directory ($IDAUSR): C:\Users\17759\AppData\Roaming\Hex-Rays\IDA Pro

IDA's Python
  interpreter: D:\App\python\python.exe (via derived from idat probe)
  interpreter version: 3.12
  IDA's embedded Python: 3.12
  virtual environment: none
  pip: available
  site-packages: writable
  $IDAPYTHON_VENV_EXECUTABLE: not set
```

## 5\. 重新安装 MCP

最后再执行：

```
uvx ida-hcli mcp install
```

输出如下：

```rust
(anti-app) PS D:\> uvx ida-hcli mcp install
Warning: IDA's Python environment is not the recommended setup.
  warning IDA's Python is not a virtual environment: D:\App\python\python.exe
Run `uvx ida-hcli ida python doctor` for details and fixes.
To skip this check: `uvx ida-hcli plugin --no-python-environment-check install <name>`
Installed plugin: ida-mcp==20261028.0.3
No supported agent command found on PATH (claude, codex, copilot, pi, or omp).
Add the following to your agent's MCP configuration, then restart it:
{
  "mcpServers": {
    "ida": {
      "command": "uvx",
      "args": [
        "--exclude-newer=1s",
        "ida-mcp",
        "stdio"
      ]
    }
  }
}
```

warning 提示 IDA’s Python is not a virtual environment 只需要重启一下 PowerShell 和 IDA 即可。

## 五、Codex 桌面版 + IDA MCP

让 Codex 通过 MCP 操作 IDA Pro，分析.so 文件。

## 方式一：通过图形界面配置

1.  进入 **Settings（设置）**。
    
2.  找到 **MCP servers**。
    
3.  点击 **Add server**。
    

[![word/media/image1.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b69ffec4d99fe8ed.png)](data:image/png;base64,inline-181862B)

填写以下配置

[![word/media/image2.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/77cc289808d34f82.png)](data:image/png;base64,inline-100906B)

Arguments：

```
--exclude-newer=1s
ida-mcp
stdio
--agent=codex-desktop
```

## 方式二：直接修改配置文件

也可以编辑：

```
%USERPROFILE%\.codex\config.toml
```

添加：

```toml
[mcp_servers.ida]
enabled = true
command = "uvx"
args = [
    "--exclude-newer=1s",
    "ida-mcp",
    "stdio",
    "--agent=codex-desktop"
]
```
