---
title: 【微信】黑客囤积数百GitHub账号数月，集中散播Mops Stealer窃密程序
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352817&idx=3&sn=f87725d4040a776c15d7d0aa963a8a9f&chksm=bc4a920ce1384222820d893b0939fd31ca63f9c11ebded69dcd2561d26f4283a7eef91ed97de
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:00:02+08:00
trace_id: 03efc1bc-a949-484e-a195-dfc4a12c1079
content_hash: e4256c25cc0be07ed1c89848659441004ea4092cb83ffa2f49873a8091d72f78
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·FreeBuf（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8163-9abd-e63641acf44f
ioc: null
---

软件供应链安全企业Socket发布报告称，攻击者利用休眠数月的GitHub账号，通过虚假游戏作弊器、破解软件传播近期出现的窃密程序Mops Stealer。

本次分析作者、Socket研究员Brian Baskin写道：“我们总共在350余个账号下发现了超过3500个恶意代码仓库。”

Socket将这些诱饵分为220个家族，并称上述统计数字只是已发现的最低值。可追溯注册时间的账号几乎都在2026年6月至9月间批量创建，之后闲置了约两个月时间。

Part01

休眠账号集中激活

22小时内上传95%恶意仓库

这些账号在11月24日至25日集中活跃，约95%的恶意仓库都在这22小时的窗口内上传。攻击者通过脚本自动fork（即复制其他代码仓库），峰值时每分钟可生成162个fork副本。

本次活动中的账号互相复制内容超过3400次，部分原始诱饵仓库在一天内就获得了206个star。攻击者每小时自动提交commit，制造项目处于活跃开发状态的假象。11月25日，还有4个注册时间更早的账号加入活动，这些账号可能已被攻击者劫持。本次攻击活动没有利用任何新型漏洞，靠的是规模化布局和长期蛰伏。

Part02

下载链接旁附解压密码

绕过自动化安全扫描

所有恶意仓库都使用相同模板，README文件填充了无意义的技术文本，同时配套搭建了GitHub Pages站点。下载链接隐藏在加密文本中，只有脚本在访客浏览器内运行时才会解码显示。

click链接的访客会得到一个约5MB大小的ZIP压缩包，压缩包密码为“2026”，就显示在链接旁边。Socket分析认为，设置密码是为了阻止自动化扫描工具打开压缩包检测内容。

压缩包内是用Rust语言编写的Windows安装程序。程序运行后会关闭部分Windows防护机制，获取更高权限。完成提权后，程序会释放恶意加载器。

加载器随后连接攻击者的C2服务器，按需拉取额外恶意组件。该恶意软件会检测虚拟机常用的设备驱动，同时对代码做混淆处理。这类反分析机制可以延缓安全人员的分析进度。

Part03

窃密范围覆盖多类凭证

AI编码工具成目标

除了游戏作弊器、Roblox执行器，诱饵还包括本地AI工具、模拟器、加密货币交易机器人，部分诱饵还提供土耳其语、波兰语、德语、巴西葡萄牙语版本，针对不同地区用户。

窃密程序安装后，会窃取浏览器数据、加密货币钱包、密码管理器数据、双因素认证扩展信息、Discord和Telegram数据，以及VPN、远程访问凭证。

游戏玩家的Steam数据，以及Epic Games、Riot Games、Battle.net、Rockstar Games Social Club的保存登录凭证都会被窃取。AI编码工具用户的用户目录下，Claude、Codex、Gemini的完整文件夹也会被窃密程序全盘窃取。

Part04

平台处置后仍有残留

数千恶意副本在线

Socket下载的104份诱饵压缩包内，全部是同一个安装程序。GitHub的计数数据显示，Socket可监测到的压缩包至少已有2446次下载，不过该数字不代表实际感染数量。

Socket追踪该活动的过程中，GitHub已在持续移除恶意仓库。扫描结束时，平台已下架112个恶意仓库，封禁150余个账号，但当时仍有数千份恶意副本留在平台上。为方便防御方开展检测，Socket还公开了本次攻击的IOC。

Brian Baskin提醒：“GitHub上的star、fork和近期提交记录不能证明项目真实可信，因为本次活动中这三类指标都是攻击者在几小时内伪造出来的。”

Mops Stealer本身一直在迭代变种。近几个月来，它曾伪装成虚假libcurl.dll传播，也曾通过虚假AI coding skills传播。本次活动中，它藏在游戏诱饵背后通过Rust存根程序投递，其C2基础设施也已经轮换了多个域名。预计攻击者在未来几周、几个月内还会使用新账号、新诱饵再次发起活动。

参考来源：

Hackers stockpiled hundreds of GitHub accounts for months before flooding the site with malware

https://www.helpnetsecurity.com/2026/12/09/github-infostealer-campaign-mops-stealer/
