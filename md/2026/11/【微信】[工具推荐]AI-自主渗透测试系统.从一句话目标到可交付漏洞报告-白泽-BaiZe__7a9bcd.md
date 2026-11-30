---
title: 【微信】[工具推荐]AI 自主渗透测试系统.从一句话目标到可交付漏洞报告-白泽 BaiZe
source: https://mp.weixin.qq.com/s/oS0kvbZs9QJ7sCVVMDXuWA
source_host: mp.weixin.qq.com
clip_date: 2026-11-30T19:45:42+08:00
trace_id: 8c40c39e-d220-46e4-8f9f-b6c2895d7a23
content_hash: 9c72be612a704fdf637ccb9a480d34df39fb7f0011e58822aaef400cbc851380
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 47
  succeeded: 47
  failed_urls: []
notion_page_id: 42875244-d011-8181-b5a9-f842becc3ffa
ioc: null
---

**陌笙不太懂安全** *2026年11月28日 17:04*

```javascript
由于传播、利用本公众号所提供的信息而造成
的任何直接或者间接的后果及损失，均由使用
者本人负责，公众号陌笙不太懂安全及作者不
为此承担任何责任，一旦造成后果请自行承担！
如有侵权烦请告知，我们会立即删除并致歉，谢谢！
```

工具描述

BaiZe 是一套 LLM 多 Agent 自主渗透测试系统：给一句话目标，自动完成目标拆解、侦察、漏洞挖掘、验证与报告全流程，人可随时介入纠偏。它靠目标闸门确保验收标准全部达成才收官、未完成如实标注，靠证据闸门要求高危漏洞附可机械复现的证据，用资产图与探索图双图推进并全程留存 HTTP/S 流量与 activity 回放，保证结论可回溯，同时支持对话纠偏、暂停取消与人工审批。

工具特点

## 1\. 多 Agent 自主推进

-   planner 唯一生成意图，持跨唤醒共享 todolist，按依赖逐步派发，不重复不错序。
    
-   worker 做完一条意图即停，结果写回双图后自动唤醒 planner。
    
-   mainagent 接管对话、报告补写与即时任务。
    
-   人在环路：对话纠偏 / 暂停取消 / 人工审批，activity 在 UI 内联可见。
    
-   事件驱动闭环：图变 → planner 派意图 → worker 执行写回 → 再触发下一轮，直到 prove_goal。
    

## 2\. 目标管理：完成判定不可绕过

-   set_goals 每条目标带 criteria（可核验验收标准），禁止把过程写成最终目标。
    
-   goal_met 闸门：有目标未 met 时收官被拒（附未达成 id）。
    
-   诚实终态：全部达成才 done；否则一律 timeout，列表 / 详情 / 报告如实标注 x/y。
    

## 3\. 双图架构：资产图 × 探索图

-   资产图全局共享：六类节点真值库，跨任务复用，挂公司归属与授权边界。
    
-   探索图每任务一份：goal → intent → fact / finding 推进链，五种边构成血缘可回溯。
    
-   两图靠 exploration_anchors 锚点缝合，支撑资产测试覆盖度。
    

## 4\. 全程证据链与交付

-   MITM 代理逐请求留存 HTTP/S 流量（CA 签发留痕）。
    
-   finding 绑定 baseline / proof / verification / supporting 四类流量证据，sha256 版本化。
    
-   截图与文档取样自动转图归档，任务内隔离、可归属漏洞。
    
-   报告导出专业 Word + Markdown + 批量「一漏洞一 docx」zip。
    
-   对抗式自检：换身份 / 参数顺序 / 客户端复现，确认了才报。
    

## 5\. 审批与拦截：三层闸门

| 层   | 语义  | 规则数 |
| --- | --- | --- |
| deny 明令禁止 | 任何语境都不可逆且无合法用途，不调模型直接拒 | 10  |
| judge 交 Agent 研判 | 作用对象取决于上下文，命中后走模型裁决 | 12  |
| ask 人工确认 | 平台能力边界变更，转人工审批 | 1   |

-   规则级 timeout 真生效；模型裁决严格 JSON 解析，失败走失败策略。
    
-   裁判输入仅工具名+参数+工作目录，历史不进视野。
    
-   全局审批记录、任务内拦截审批、对话审批卡片均可展开详情。
    

## 6\. 漏洞去重与合并：一份漏洞一份真相

-   多键去重：强键 cve / root / endpoint / param，弱键 asset_class / name，自动合并并保留证据并集。
    
-   跨任务去重：同资产同漏洞已报过默认不重复打扰（可关）。
    
-   手动复测：复测请求绑定任务与漏洞，产出可回放记录。
    

## 7\. worker 间过程级信息交换

-   search_all_worker_traces(q)：检索本任务其他 worker 执行过程，命中带 intent_id。
    
-   list_worker_traces / get_worker_trace：先看跑过哪些，再取具体步骤细节。
    
-   信息以「执行过程」为粒度流动，每个 worker 仍只做自己领到的意图。
    

## 8\. planner 多轮共享 todolist → 稳定攻击链

-   攻击链常为多步依赖序列，一次性并行会乱套。
    
-   planner 每次唤醒是新会话，但共享 todolist 让串行利用链只记录一次，后续按依赖逐步派意图。
    
-   每轮只派「前置已完成、依赖 fact 已存在」的下一步，随进展更新清单。
    
-   攻击链在事件驱动 + 无状态会话下稳定推进、不重复、不错序。
    

## 9\. 子代理委派（delegate_task） · ➕ 本分支新增

-   任务拆成子意图，worker pool 并行执行，失败级联取消防孤儿。
    
-   生命周期状态机 + 注册表 + 事件 broker + 共享状态（scope + 冻结配置快照）。
    
-   subagent_runs 持久化台账 + 崩溃恢复；runChild 永不 panic。
    

## 10\. 记忆系统与 Obsidian 同步 · ➕ 本分支新增

-   memories 表 + 每轮对话自动沉淀（投毒过滤 + salience 封顶 0.7）。
    
-   Obsidian 同步：frontmatter 安全解析 + 实体链接 + 时间感知多信号打分检索。
    
-   save_memory / recall_memories 工具 + 记忆库管理页 + 开关。
    

## 11\. 群聊协作与 Fence 授权 · ➕ 本分支新增

-   room / discussion 策略包 + rooms/members/events 持久化 + member turn 执行 + groups 页面。
    
-   task_constraints 结构化字段 + task_fence_authz 越界授权表 + guard/fence.go 允许清单。
    

## 12\. 资产同步与任务情报 · 🛠 本分支增强

-   ScopeSentry 资产同步：域名 / 子域 / IP / 端口 / 站点 / 端点按项目或任务一键导入并按公司范围归并。
    
-   任务情报：record_intelligence / record_fact 附 intelligence 数组，凭据、线索、敏感数据集中查看（默认关闭）。
    

## 13\. LLM 配置与成本 · 🛠 本分支增强

-   多通道轮询：熔断 + 故障转移 + 用量归因，免费限流通道也能跑完任务。
    
-   按角色配模型：planner 强推理 / worker 中推理 / judge 便宜档。
    
-   成本预算闸：单意图共享成本预算，超限即停。
    
-   单次调用超时保护 + 可配置重试。
    

界面预览

仪表盘总览：任务 / 发现 / Token 消耗 / 活动流一屏可见

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e3b2087bb74bc783.png)

发现：跨任务漏洞汇总，按严重度统计

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/c33c51299e707ae7.png)

渗透报告：按任务生成 HTML / Markdown 交付报告

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/50a12afc5fb2c4b1.png)

子代理：delegate_task 拆分 / 调度 / 汇总台账

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/459bdc0adad8bddf.png)

群聊：多 Bot 共享房间，串行发言与 @ 提及

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/7d6acb5cf91bfe31.png)

数据洞察：任务 / 发现 / Token 时间趋势

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/151d1b6b44abc04e.png)

任务对比：基线 vs 复测，修复 / 新增 / 复现

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/fac1f4993d5264d1.png)

MCP 服务器：外部工具按 Agent 授权可见

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/d8a8d121cb341f3a.png)

记忆库：Agent 共享长期记忆，全局 / 企业 / 任务三级沉淀

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/834edf35c481d06f.png)

Obsidian 知识库：笔记导入记忆库

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5cb1b0f1ea73d97b.png)

命令拦截：工具执行前拦截规则（rm -rf / mkfs / dd 等禁用）

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3c2f8064f2b91419.png)

## 工具安装

### 方式一：一键安装脚本（推荐）

```bash
git clone https://github.com/Aqr325/BaiZe.git
cd BaiZe
./install.sh
```

脚本会：检测 / 自动安装 Docker → 让你选 **① 全部 Docker** 或 **② 本地编译运行**：

-   **① 全部 Docker**：填一个 Postgres 密码（可回车随机）→ 自动写.env → docker compose up -d。
    
-   **② 本地运行**：选数据库（连已有 / 用 Docker 起一个）→ 生成 config.json → go 编译内嵌单二进制 → 启动。
    

装好后打开 **\[http://localhost:8787** （首次进入\](http://localhost:8787\*\*（首次进入/) /setup 设置管理员密码）。

### 方式二：Docker Compose（手动）

```bash
git clone https://github.com/Aqr325/BaiZe.git
cd BaiZe
cp .env.example .env          # 填 POSTGRES_PASSWORD、可选 ANTHROPIC_API_KEY
docker compose up -d          # 拉取 ruoji6/artex 镜像 + postgres
# → http://localhost:8787
```

镜像已含常用工具（ripgrep/curl/vim/npm/nmap…）；./skills 与./data 以绑定挂载持久化。.env 中默认 ARTEX_IMAGE=ruoji6/artex、ARTEX_TAG=latest。镜像支持 linux/amd64 和 linux/arm64。初次部署请修改 POSTGRES_PASSWORD。

远程 MCP 可在系统设置中选择 http（Streamable HTTP）或 sse（旧版 SSE）。

### 方式三：下载预编译二进制（Releases）

到本仓库的 Releases 下载对应平台的 zip，解压后得到 artex + start.sh（Windows 为 start.bat）+ skills/ + config.example.json。Linux ARM64（包括 ARM64 Kali）选择 linux-arm64，x86_64 选择 linux-amd64：

```bash
cp config.example.json config.json   # 填好 database 连接
./start.sh                           # → http://localhost:8787
```

### 方式四：从源码编译单二进制

```bash
# 1) 前端静态导出
cd web && npm ci && npm run build:static && cd ..
# 2) 创建内嵌目录
mkdir -p server/webui/dist
# 3) 拷进内嵌目录
cp -r web/out/. server/webui/dist
# 4) 编译（-tags embedui 才内嵌前端）
CGO_ENABLED=0 go build -tags embedui -o artex ./cmd/artex
./start.sh
```

### 方式五：构建跨平台 Release 压缩包

```bash
./build.sh --release
# 产物：dist/artex-0.3.3-*.zip
```

默认生成 Linux amd64/arm64、macOS amd64/arm64 和 Windows amd64 的 zip 包。可用 ARTEX_TARGETS 自定义目标；确认目标运行环境兼容时，可显式传入 --upx 进一步缩小二进制。

工具链接

```javascript
https://github.com/Aqr325/BaiZe/
```

**后台回复加群加入交流群  
**

**广告：** **cisp pte/pts &nisp1级2级低价报考**

**陌笙安全纷传圈子+陌笙src挖掘知识库+陌笙安全漏洞库+陌笙安全面试题库** **简单介绍** **（** **加入纷传圈子** **送知识库+漏洞库+面试题库** **）**

如果觉得合适可以加入,圈子目前价格39.9元，价格只会根据圈子内容和圈子人数进行上调，不会下跌。。。

**圈子福利**

**edu漏洞挖掘1v1指导出洞**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/133744e78ee257e6.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e551ca7a6839aaa0.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/edcf3331ac3974c3.png)

**skill+grok辅助挖掘某企业sr** **c** **实战效果，能出但是重复多，agent独立挖掘也可以，见仁见智，看个人习惯，好的模型是最重要的。**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/c1a9cb8ad09b809b.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5660c0ddec5f2a89.png)

**企业src边缘&核心资产实战效果&&有重复但是证明好模型+AI确实够用**

**（图片仅供参考，我出不等于你出，见识 **到** ai神力即可，多去用AI!!!）**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/77c229aa0236778a.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/cf0a0169d7cc3bcf.png)

**不是P图,单洞1.2w记录**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/8e86e33ca119e426.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/b4c93939079de786.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/53f2903e2c542dfd.png)

**陌笙src挖掘知识库介绍（内容持续更新中!!!)**

```css
信息收集(主域名信息收集,子域名信息收集等&会永久提供fofa-key助力)
弱口令漏洞&未授权访问漏洞挖掘
任意文件读取&删除&下载&上传漏洞
sql注入漏洞
url重定向漏洞
csrf&ssrf漏洞挖掘
XSS&XXE漏洞挖掘等等常见漏洞
cors&目录遍历&越权漏洞挖掘
EDUSRC(证书站挖掘案例分享&edusrc挖掘技巧分享)
CNVD挖掘技巧分享&实战案例报告编写
公益漏洞挖掘（公益src挖掘漏洞分享&提供补天1权重资产）
SRC挖掘实战(针对各种常见功能总结的常见测试思路等快速提升)
经典常见Nday漏洞(常见中间件&以及各种常见框架)复现
云安全相关漏洞挖掘（云key扫盲&云存储桶&快速识别云环境&云攻防）
AI相关学习（AI基础&AI代码审计实战测试&webLLM攻击等）
APP&小程序漏洞挖掘
等各模块不在一一介绍
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/a5a9526c04ca82e2.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/55d95f056e0ccf90.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3121dfe6083ea07e.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e578c40e9cd61e62.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/24f96a9898859025.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/0458ef9d7a83cbed.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/db0608e7dbfad79e.png)

信息收集

src挖掘基础

src挖掘实战

edusrc

经典nday复现

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/91feed6aac03f174.png)

云安全&AI安全

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/dd7acc8d3a29bd0d.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/dd8a29373cb7ad97.png)

**陌笙安全漏洞库介绍**

```sql
最新漏洞查看
1day&0day分享
EDU学校相关漏洞
Web应用漏洞
CMS漏洞
OA产品漏洞
中间件漏洞
云安全漏洞
人工智能漏洞
其他漏洞
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/f639476be4ccc8b6.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/930f6c88a39ecca5.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/4b8135c0c2526f85.png)

**陌笙安全面试库**

```javascript
渗透测试基本问题一汇总
渗透测试基本问题二汇总
渗透测试基本问题三汇总
微步护网面试题目
长亭科技面试
深信服护网面试
启明星辰渗透测试面试题目
安恒面试题目
绿盟笔试题目
360面试
奇安信护网面试
运维面试题目
运维面试题库
网安面试相关文档大全
相关面试文章推荐
等等
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/68bba849a294ed14.png)

**POC库** **&&更新适配afrog&&nuclei&&dddd的POC&1day/Nday等&&** ****dddd二开**** **工具\[助力渗透测试&&红蓝攻防\]**

**工具截图**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/9d063db28ae4ceb5.png)

**实战效果**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/b1f6a12faa09436b.png)

**poc库【后续持续更新】**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/6289c17ff054c179.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5bde621a04c52bca.png)

**AI赋能-** **skill辅助** **漏洞挖掘（免责&&慎用）**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/6b8b6a5c558fd865.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/73be12b15c4989b8.png)

**圈友skill+ai辅助渗透** **实战效果** **，支持打假！**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/85c2afd29e97a606.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/3bf49d95d9bf7df6.png)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/64cb8b21d0c77ec4.png)

证书站

普通站点

**陌笙** **纷传圈子介** **绍**

```apache
1、src挖掘思维导图，信息收集思维导图，edusrc挖掘思维导图，以及后续的红队&面试思维导图&自己网安笔记等持续更新
2、2025-2026的edusrc实战报告包含证书站和非证书站以及2025之前的各种优质报思路分享
3、各种src报告思路分享（内部&外部）
4、分享各种src挖掘&edusrc挖掘培训资料&视频
5、不定期分享通杀、0day
6、有圈子群可以技术交流以及不定期抽取证书&免费rank
7.分享各种护网资料各家安全厂商讲解视频&精选实战面试题目
8、各种框架漏洞技巧分享
9、各种源码分享（泛微、正方系统、用友等）
10、漏洞挖掘工具&信息收集工具&内网渗透免杀等网安工具分享
11、各种ctf资料以及题目分享
12、cnvd挖掘技巧&CNVD资产&src资产分享&补天1权重资产分享&fofakey共用
13、免杀、逆向、红队攻内网防渗透等课程分享
14、漏洞库&字典以各种内容不在一一说明
15、cisp-pte/pts&nisp一级&nisp二级&edusrc证书内部价格
15、如果有漏洞挖掘问题或者工具资料需求可以找群主(尽量满足)
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/087e8c93f06bfc42.jpg)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/db599fd789126f7d.png)

**目前800多条内容，扫描下方二维码查看详情以及加入圈子，持续更新中。。**

**如果觉得合适可以加入，价格不定期会根据圈子内容和圈子人数进行上调。。**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e8e0f7f5e142796f.png)

渗透测试常用工具 · 目录
