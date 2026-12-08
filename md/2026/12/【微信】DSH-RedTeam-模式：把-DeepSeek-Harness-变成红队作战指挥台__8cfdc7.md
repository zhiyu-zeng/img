---
title: 【微信】DSH RedTeam 模式：把 DeepSeek Harness 变成红队作战指挥台
source: https://mp.weixin.qq.com/s?__biz=MzAwMjA5OTY5Ng==&mid=2247531064&idx=1&sn=dd2ae2ce8bfce8d37f4153ea9d35f80a&chksm=9bcf1561916f932d5c4844e721f8802976d608844b5d879571f42cc48d7d7e281a1858f07dad
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:13:18+08:00
trace_id: 3c3c6b24-1c5e-4468-a151-9c8d5213da61
content_hash: 5b321f2da530f594589618a154dc015a072b421028de9b0928737cfdef33f33e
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
notion_page_id: 43075244-d011-811f-b5ea-ee7a7eef9c83
ioc: null
---

## DSH RedTeam 模式

把 DeepSeek Harness（DSH）变成一台 **红队作战指挥台**： 只发一个靶标单位名称，主会话拉起一支执行智能体团队（信息收集 → 资产梳理 → 漏洞发现 → 漏洞利用 → 内网渗透）， 所有发现实时落进本机 SQLite 事实库，并在界面右侧栏的常驻控制台里可视化。 **仅限已获授权的攻防演练 / 渗透测试使用。** 本仓库是智能体编排与事实库的工程实现， **不包含任何漏洞利用代码**；使用者须自行确保对目标拥有书面授权。 **56 个 `redteam_*` 工具 · 14 个随包技能（+9 个攻击链技能见工具箱附件） · 9 个控制台页签 · 22 张事实库表** `dsh plugin --profile web add dsh-redteam-mode` 装完 **重启一次 `dsh web`**，在界面助手栏选预设 **红队模式**，直接发靶标单位名称即可开工。 首次启动会自动装好预设与 14 个随包技能，不需要手动拷文件。bash "$DSH_HOME/redteam/setup.sh" --check # 体检：缺什么一眼看清bash "$DSH_HOME/redteam/setup.sh" # 装齐工具 + 引导填 FOFA_KEY / VPS前置：DSH 能正常 `dsh web` 启动；Node.js ≥ 22.13（依赖内置 `node:sqlite` ）。 请跑在 **专供演练的 Kali 虚拟机** 里，不要跑在日常办公机/宿主机上。 **一套角色分工**：主会话只做指挥（计划、派活、核对落库、汇报），动手的活全部委派给信息收集 / 资产梳理 / 漏洞发现 / 漏洞利用 / 内网渗透五个执行角色，同一靶标 **最多 3 个并发**。： `redteam_preflight` 逐个技能体检，缺 key、缺 VPS、缺工具一次性说清，补不齐就说降级方案。：严格对齐《突破入侵类得分规则（合并版）》的 **8 类 25 项**；上限、权限取高只计一次、 同一资产加端口只算一次全由服务端判定，自建账号不计分。凭据里说不清归属的 Web 站点 （后台、管理端、运营平台、自研业务系统）按「控制 Web 应用系统」兜底计分，不因看不出是邮箱/OA 而漏记。 **右侧常驻控制台**：资产测绘（带发现时间）/ 当前测试 / 会话隧道 / 智能体 / 漏洞战果 / 攻击链 / 得分目标 / 报告 / 知识库 / 技能库，共 **9 个页签**，每个带未读红点。 **面板跟着会话走**：多会话并行时不用手动挑靶标——左侧切到哪个会话，右侧就显示 **那个会话绑定的靶标** （子智能体会话自动归到父会话；没绑过的会话回落到最后一次绑定的靶标）； 知识库页签同源，默认筛到当前会话的靶标，一键可回到全库。：按攻击链顺序编排，每条成果都有可粘贴进 Burp/Yakit 的报文或可直接跑的命令、成功判定标准与证据索引，并 **嵌入证据截图** （现场截图与记录生成的证据摘录分开标注，同一得分点取 3 张代表图）； 缺项标「复现链不完整」，不是悄悄放过。 **技能库 14 个随包**：FOFA 测绘、被动收集、子域与端口流水线、nuclei、目录爆破、服务与 Web 指纹识别等，每个技能带 **可用性判定** （缺什么直接点名）。攻击链技能（凭据攻击、WebShell、 反弹 Shell、suo5 / chisel / frp 隧道、内网横向）在 Release 附件的工具箱里按需取用。 **数据只在本机**：全部落在 `$DSH_HOME/redteam/` ，无遥测、无上报、无云端同步。面板右上角常驻 **版本号 + 一键更新** （检测到有智能体在跑会拦住）。完整说明、56 个工具清单、开发与发版流程见 docs/详细文档.md。

https://github.com/Jueze-2019/dsh-redteam-mode/
