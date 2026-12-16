---
title: 【微信】【已复现】Dropbear SSH 曝出高危私钥泄露漏洞，OpenWrt 受波及
source: https://mp.weixin.qq.com/s?__biz=Mzk0ODM3NTU5MA==&mid=2247498917&idx=1&sn=259b68d9452b6521be2d3569b63c809f&chksm=c2949198f509b4b4696331b267e67f4d34f0ec7de60339d884ae02b1a48123c21dff60716b6e
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:07:21+08:00
trace_id: 81678685-dd3e-456e-93d7-d26e26d99eb9
content_hash: 40db8e6c55a0ec7fa3ba4406806c739e591911e22ef8b28d9da98aeb8f44ebb4
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·360漏洞研究院（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8150-9755-ef318726b3d5
ioc:
  cves:
    - CVE-2026-146431
  cwes:
    - CWE-208
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Dropbear SSH 曝出高危未授权远程信息泄露漏洞（CVE-2026-146431，CVSS 3.1：8.7）。该漏洞源于 ECDSA 签名过程中的时序侧信道缺陷。在特定条件下，未经身份认证的远程攻击者可能通过观测网络响应时序恢复服务器主机私钥，进而冒充服务器。受影响的 SSH 客户端用户认证私钥亦存在泄露风险。

**利用前置条件：**

-   攻击者能够通过网络访问目标 Dropbear SSH 服务
    
-   目标服务使用 ECDSA 主机密钥，并采用存在时序泄露缺陷的 libtomcrypt
    
-   网络及运行环境满足时序差异观测条件
    

**目前图龙锋已成功复现该漏洞。** 本文包含完整影响范围、正式修复方案、技术原理与复现细节。

|     |     |     |     |
| --- | --- | --- | --- |
| **漏洞概述** |     |     |     |
| 漏洞名称 | Dropbear SSH ECDSA 签名时序侧信道信息泄露漏洞 |     |     |
| 漏洞编号 | CVE-2026-146431 |     |     |
| 公开时间 | 2026-12-09 | POC状态 | **已公开** |
| 漏洞类型 | 信息泄露 | EXP状态 | **已公开** |
| 利用可能性 | 高   | 技术细节状态 | **已公开** |
| CVSS 3.1 | 8.7 | 在野利用状态 | 未发现 |

**01**

**漏洞影响范围**

受影响软件版本：

影响 Dropbear SSH 的以下版本（ECDSA 签名路径）：

2013.62 至 2026.95 之前的全部版本。

链接系统 libtomcrypt（未含 e019291 补丁）的构建同样受影响。

**02**

**修复建议**

**正式防护方案**

根据 Dropbear 2026.95 发布公告与官方补丁，修复 CVE-2026-146431 需升级以下组件：

Dropbear SSH 2026.95 或更高版本（含捆绑 libtomcrypt 修复）。

链接系统 libtomcrypt 的构建：升级含 e019291 补丁的 libtomcrypt（Debian 12 对应 DLA-4985-1）。

OpenWrt：更新 dropbear 包至 2026.95（openwrt/openwrt PR #27374 ）。

应急缓解：将 host key 更换为 Ed25519，或移除 ECDSA host key。

注：只升级 Dropbear 而系统 libtomcrypt 未升级时，时序修复不生效（libtomcrypt v1.18.2 不含 e019291）。

时序攻击为被动观测，服务器日志无法判断是否已被采集；升级后建议轮换曾暴露的 ECDSA host key，并用以下命令自查：

ssh-keyscan -t ecdsa-sha2-nistp256 <主机>

dropbear -V

**03**

**漏洞描述**

CVE-2026-146431 是 Dropbear SSH ECDSA 签名路径的时序侧信道漏洞（CWE-208）。其捆绑的 libtomcrypt 在标量乘法中按随机数 nonce 的最高非零块决定循环起点，nonce 高位为 0 时签名耗时少约 0.3 毫秒。攻击者通过反复建立未认证的 SSH 连接测量签名响应时间，筛出“快”的签名，再经隐藏数问题（HNP）格基求解恢复长期私钥，进而冒充服务器实施中间人攻击，窃取或篡改 SSH 会话数据。

**04**

**漏洞复现**

360漏洞研究院依托图龙锋已成功复现 CVE-2026-146431。环境：Ubuntu 24.04（2 vCPU），以 gcc -m32 构建 Dropbear 2026.94（漏洞版，32 位，28-bit limb），自建 ECDSA P-256 host key。流程：以未认证方式发起 4500 次 SSH 握手（每次在认证前断开），测量 KEX_ECDH_REPLY 响应时间；真值标注显示短 nonce 占约 6.1%（理论 6.25%）、中位快约 360 微秒；验证驱动子采样本次复现第 6 次尝试命中，恢复 host 私钥并通过 d·G 校验。对照组：同条件运行 2026.95 后无时序信号（AUC 约 0.5），无法恢复。

图 1：攻击过程 —— 4500 次未认证 SSH 握手采集（4500/4500 验签通过）与自动格基尝试

图 2：成功恢复 —— 验证驱动子采样第 6 次命中，恢复 ECDSA host 私钥，d·G 等于公钥验证通过

**05**

**时间线**

2026年12月16日，360漏洞研究院发布本安全风险通告。

**06**

**参考链接**

https://cveawg.mitre.org/api/cve/CVE-2026-146431

https://matt.ucc.asn.au/dropbear/CHANGES

**07**

**更多漏洞情报**

“扫描下方二维码，进入公众号粉丝交流群。更多一手网安资讯、漏洞预警、技术干货和技术交流等您参与！”

建议您订阅360漏洞情报服务，获取更多漏洞情报详情以及处置建议，让您的企业远离漏洞威胁。

邮箱：360VRI@360.cn

网址：https://vi.loudongyun.360.net

**“洞”悉网络威胁，守护数字安全**

**关于我们**

360漏洞研究院，隶属于360安全能力中心。其成员常年入选谷歌、微软、华为等厂商的安全精英排行榜，并获得谷歌、微软、苹果史上最高漏洞奖励。研究院是中国首个荣膺Pwnie Awards“史诗级成就奖”，并获得多个Pwnie Awards提名的组织。累计发现并协助修复谷歌、苹果、微软、华为、高通等全球顶级厂商CVE漏洞3000多个，收获诸多官方公开致谢。研究院也屡次受邀在Black Hat，USENIX Security，DEF CON等极具影响力的工业安全峰会和顶级学术会议上分享研究成果，并多次斩获信创挑战赛、天府杯等顶级黑客大赛总冠军和单项冠军。研究院将凭借其在漏洞挖掘和安全攻防方面的强大技术实力，帮助各大企业厂商不断完善系统安全，为数字安全保驾护航，筑造数字时代的安全堡垒。
