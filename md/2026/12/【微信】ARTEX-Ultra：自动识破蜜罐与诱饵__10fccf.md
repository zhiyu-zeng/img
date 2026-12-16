---
title: 【微信】ARTEX Ultra：自动识破蜜罐与诱饵
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486168&idx=1&sn=2642cf1b43241fdacbb9d1f3a3694932&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:09:21+08:00
trace_id: 7d82d41b-5e85-43bd-b6cf-2cb14697c86e
content_hash: f3a027e82eac75adaf0ee759909c1a58e657a7d9263441679c50e00aa9b4b496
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
notion_page_id: 43875244-d011-81f1-8be6-da13a4faa21b
ioc: null
---

ARTEX Ultra 是 markmini1234 开源的自主渗透测试平台，AGPL-3.0 协议。2026 年 12 月 6 日创建，截至 2026 年 12 月 15 日 797 star、451 fork、831 次提交、0 个 release。

血统写在 README 里：基于国产开源项目 Autumn-27/ARTEX，经 jiwoochris 的英文版 artex-global 衍生。

Ultra 在引擎外面加了一层安全运行时。Go 后端加 Next.js 前端，单个二进制内嵌界面，数据存 PostgreSQL。界面支持英、韩、中、西、日五种语言。

## 引擎做什么

多个 LLM agent 自主跑完整渗透流程：拆解目标、执行真实工具、把资产和漏洞累积成图。

探索图和资产图双图结构。planner 是唯一的意图生产者，维护多轮共享 todolist 形成攻击链，worker 并行执行，默认每个任务 3 个。

Ultra 加的部分针对 agent 自身被攻击的场景：恶意仓库、投毒依赖、劫持 agent 的网页、假凭据诱饵、工具描述与实际行为不符。

## 安全运行时

工具调用策略门：每次调用先评估。命令文本信号、活跃 IOC、检测规则、任务范围漂移合并成一个可解释的裁决，升级为 restrict、pause、quarantine。单个弱信号不拦截。

凭据隔离：启动时把带密钥的环境变量从进程环境里摘掉，agent 的 shell 里跑 env 读不到 LLM 密钥。

威胁情报源的 token 用 AES-256-GCM 加密存，密钥文件在数据库外，权限 0600。

威胁情报中枢：情报源登记许可证和信任等级。Sigma、YARA、Suricata、STIX 2.1、MISP、TAXII 导入先进隔离区，规则版本不可变，审批后才能激活。

YARA 和 Suricata 只做清单管理，没有引擎执行它们。

出站白名单：enforce 模式下代理在拨号前拒绝白名单外的主机。

紧急停止：管理员一个动作冻结全部工具调用、暂停任务、吊销所有会话。

审计：工具调用、模型调用、任务状态变化进哈希链事件表，可导出 JSONL 或 CSV，篡改能定位到具体行。

蜜罐与诱饵识破：目标评估模块对资产指纹、可疑路径、隐藏状态字段打分，识别已知欺骗产品和蜜罐特征。

判定为蜜罐或诱饵时暂停后续调用，等人工审批，不继续往陷阱里投入工具调用。

不可信内容检测配合这一层：工具返回结果里扫提示注入、凭据诱饵、外泄请求。命中就给任务打污点标记，下一次调用升级审查。

对抗安全实验室：19 个内置无害场景测提示注入、凭据诱饵、恶意仓库、供应链、MCP 范围漂移，跑真实风险引擎判定。

## 部署

Docker Compose 起步：克隆仓库，复制.env.example 为.env 设数据库密码，docker compose up -d，浏览器开 8787 端口。

首次访问在 /setup 设管理员密码，要填启动日志里打印的 setup token，防止实例被先到的人认领。默认只绑 127.0.0.1。

注意镜像来源：compose 拉的是上游 jiwoochris/artex-global 的镜像，Ultra 还没发自己的 release，应用内自更新检查也指向这个上游命名空间。README 写明首个 release 后才迁到 markmini1234 名下。

LLM 密钥填 Anthropic 或 OpenAI 的，也能接 OpenAI 兼容端点和本地模型网关。输出语言靠提示指令强制，模型越弱漂移越明显，README 建议用强模型。

## 局限

README 自述验证状态：Go 全量测试套件还没全绿，server 包有后台任务清理竞态。

完整 Docker 镜像构建和对真实 ArtexPot 的端到端运行未验证。0 个 release，部署靠自己构建或用上游镜像。

仓库建了 9 天，831 次提交、451 fork，增速不寻常。部署前自己核一遍代码和出站连接，不要直接接真实环境和真实密钥。

README 开头有大段滥用警告，提到 2026 年 10 月韩国媒体报道上游 ARTEX 被用于针对韩国金融机构的个人数据泄露，调查进行中。

定位写明只供授权环境和防御检测建设。只对自己拥有或已获书面授权的目标使用，靶场用 Juice Shop、DVWA 这类故意脆弱的应用。

## 参考链接

仓库：https://github.com/markmini1234/ARTEX-Ultra
