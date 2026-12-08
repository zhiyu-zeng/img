---
title: 【微信】微信小程序 AI 自动化渗透测试平台
source: https://mp.weixin.qq.com/s?__biz=MzAwMjA5OTY5Ng==&mid=2247531411&idx=1&sn=ba336495481258629c75d3a7e15464f8&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:14:45+08:00
trace_id: 7c3628a1-86bd-4540-aba3-be8797e0bb5c
content_hash: 51fc2fd48722822fdeadd60c903edc5abcf78aa8b2891db9e798820ed95c8dd4
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·乌雲安全（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81bc-8182-ff1e2fac4685
ioc: null
---

介绍

Minihunt 是一个面向授权安全测试场景的微信小程序渗透测试平台：Frida + CDP 驱动微信 PC 版运行时，像真实用户一样操控小程序，由 AI Agent 按标准渗透流程完成「信息搜集 → 漏洞测试 → 报告产出」全链路。

> 仅限对已获得书面授权的目标小程序进行安全测试使用。

## 目录结构

```bash
minihunt/
├── main.py                  # 引擎入口：Frida 附加微信、CDP 调试通道启动
├── webapp_server.py         # Web 控制台入口（127.0.0.1:8800）
├── 启动Minihunt.bat         # 一键启动（管理员权限）
├── src/                     # 核心引擎
│   ├── engine.py            #   调试引擎主控（Frida 注入 + CDP 代理）
│   ├── navigator.py         #   页面导航与逻辑层注入
│   ├── wxapkg.py            #   wxapkg 解密解包
│   ├── proxy_capture.py     #   HTTPS 抓包代理（进程级透明捕获）
│   ├── wxapi_audit.py       #   wx.* API Hook 审计
│   └── cloud_audit.py       #   云函数调用审计
├── webapp/                  # AI 渗透平台
│   ├── ai/agent.py          #   AI Agent 主循环 + 56 个内置工具注册
│   ├── ai/providers.py      #   多模型路由（OpenAI/Anthropic/Ollama）+ 重试退避
│   ├── pentest/             #   功能点登记册 / 渗透画板 / 报告引擎
│   ├── skills.json          #   18 项漏洞测试方法论技能库
│   └── frontend/            #   Web 控制台前端
├── wmpf-offset-extraction/  # 微信新版框架偏移提取工具与逆向方法论
├── frida/config/            # 多版本 WMPF 偏移配置
└── docs/                    # 文档与截图
```

## 核心能力

### 真实操控引擎

-   **真实用户级操控：点击、输入、滚动、跳转一应俱全，直读页面内部数据，挖出界面上看不到的入口**
-   **全流量抓包：HTTPS 加密流量完整记录请求与响应，AI 基于真实报文判断**
-   **反编译分析：自动解包提取页面与接口清单，727+ 条敏感信息规则扫描泄露**
-   **微信版本自适应：自动识别微信版本匹配配置，新版本可用配套工具快速适配**

## AI 渗透 Agent

### 上下文管理

-   **压缩交接：水位达阈值自动压缩旧历史为摘要，逐字保留测试关键信息**
-   **截断保护：上下文窗口超过水位线自动提醒沉淀笔记、防止压缩截断工具返回信息**
-   **Skill 灵活装卸：漏洞方法论正文不常驻上下文，对应功能点联想加载、测完即卸载**

### 长任务管理

-   **计划驱动：开工建任务清单，逐项打勾推进，进度以计划表为准**
-   **卡死检测：同一操作原地重复自动告警，强制换策略；断连自动熔断恢复**
-   **覆盖闭环：计划表、登记册、报告三方对账，漏测项无处藏身**

### Agent 内置工具（56 个）

AI 渗透 Agent 可调用的全部内置工具，按测试阶段分组：

| 阶段  | 工具  | 用途  |
| --- | --- | --- |
| **信息搜集** | `get_app_info`<br><br>/ `list_routes` | 小程序基本信息、全量页面路由枚举 |
|     | `get_storage` | 本地缓存读取（token/用户数据常藏身处） |
|     | `static_scan`<br><br>/ `decompile_wxapkg` | 云函数引用静态扫描、wxapkg 解密解包 |
|     | `scan_sensitive` | 敏感信息扫描（密钥/JWT/手机号/身份证等 727+ 规则） |
| **源码分析** | `search_decompiled`<br><br>/ `extract_identifiers` | 反编译产物跨文件搜索、真实字符串字面量提取 |
|     | `read_decompiled_file`<br><br>/ `beautify_code` | 源码分页精读、压缩 bundle 格式化 |
|     | `get_code_context`<br><br>/ `find_references` | 按锚点定位完整函数体、跨文件调用链追踪 |
| **真实操控** | `navigate_to`<br><br>/ `switch_tab` / `navigate_back` | 页面跳转（含 webview 卡栈时的逻辑层直切） |
|     | `ui_snapshot`<br><br>/ `tap_element` / `fill_input` | UI 快照枚举可交互元素、真实点击、表单填写 |
|     | `scroll_page`<br><br>/ `evaluate_js` | 模拟触底加载、渲染层 JS 执行 |
| **状态篡改** | `get_page_state`<br><br>/ `set_page_data` | 读取页面内部 data、setData 语义篡改（绕前端鉴权） |
|     | `get_app_data`<br><br>/ `get_credentials` | globalData 读取、认证凭据三层聚合 |
| **流量测试** | `capture_proxy`<br><br>/ `get_http_captures` | 进程级透明抓包、完整报文下钻 |
|     | `http_request` | 直接发包测试后端（自动带凭证/微信指纹头，可切无凭证模式测未授权） |
|     | `concurrent_request`<br><br>/ `burst_request` | 竞态测试（栅栏同步，一秒内 30-100 个并发包） |
|     | `wx_request`<br><br>/ `replay_api` | 逻辑层上下文重放（加密报文接口的专用通道） |
|     | `capture_cloud`<br><br>/ `call_cloud` | 云函数捕获与参数篡改 |
| **测试闭环** | `registry_add`<br><br>/ `registry_log` / `registry_update_state` | 功能点登记、两段式测试留痕、状态推进 |
|     | `self_check_evidence`<br><br>/ `verify_evidence_semantics` | 动作↔报文对账自检、AI 语义级证据检验 |
| **报告** | `report_finding`<br><br>/ `generate_report` | 实时漏洞上报、四段式报告生成（验收门把关） |
| **任务管理** | `plan_set`<br><br>/ `plan_update` / `save_notes` | 计划表维护、永不被压缩的会话笔记 |
|     | `load_skill`<br><br>/ `release_skill` | 方法论技能按需装卸 |
|     | `reconnect_engine` | Frida 重注入自恢复（断连唯一可靠通道） |

## Web 控制台

主页

对话页

画板页

报告页

### 系统详细介绍请关注博客：https://www.freebuf.com/articles/web/515137.html

## 快速开始

### 1\. 安装依赖

需要 Python 3.10+

```css
pip install -r requirements.txt
```

### 2\. 配置微信路径

编辑根目录 `minihunt_config.json` ， `wechat_exe` 填入微信 PC 版主程序完整路径,`packages_dir` 填入微信小程序包路径

```swift
{"wechat_exe": "C:\\Program Files\\Tencent\\WeChat\\WeChat.exe","packages_dir": "C:\\Users\\用户名\\AppData\\Roaming\\Tencent\\xwechat\\radium\\users\\微信账号\\applet\\packages"}
```

### 3\. 启动

双击 启动Minihunt.bat（需管理员权限）

### 4\. 安装抓包证书

双击 `%USERPROFILE%\.mitmproxy\mitmproxy-ca-cert.cer` 安装到「受信任的根证书颁发机构」，重启系统。

### 5\. 配置 AI 模型

进入「模型列表」接入ai模型（支持Openai/Anthropic/Ollama）。

### 6\. 微信版本更新适配

微信小程序框架（WMPF）会随微信版本不断更新，导致引擎偏移配置失效。系统内置多版本偏移配置自动匹配；若你的微信版本过新无现成配置，使用 `wmpf-offset-extraction/` 提供的提取脚本与逆向方法论，即可自动分析新版框架生成新配置并将提取的偏移量放在 `frida/config/win/addresses.xxxxx.json` ：

```xml
pyt
```

```xml
python extract_offsets.py <flue.dll路径><版本号>

# 例：python extract_offsets.py C:\WeChat\flue.dll 26513
```

示：测试过程会有图像识别操作，请使用可识图的多模态模型！

项目地址

https://github.com/hkl1x/minihunt/
