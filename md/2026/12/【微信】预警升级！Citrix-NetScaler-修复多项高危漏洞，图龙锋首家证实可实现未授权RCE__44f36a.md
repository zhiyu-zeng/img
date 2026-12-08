---
title: 【微信】预警升级！Citrix NetScaler 修复多项高危漏洞，图龙锋首家证实可实现未授权RCE
source: https://mp.weixin.qq.com/s?__biz=Mzk0ODM3NTU5MA==&mid=2247498719&idx=1&sn=40ad0706270b6d08fd515be960fd40cb&chksm=c256fcdb9dbba8586c361e4ab617dcc8d440b906011071e0799e586c0b531907881647fe072f
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:21:46+08:00
trace_id: 75c8066e-83a9-425e-baad-09a6f81a9288
content_hash: bb8d8667bbc99b3daac18085d13b13b5ad2960fed2206ad47760c2a12771cfed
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
notion_page_id: 43075244-d011-81e6-b8ab-feb32283b29a
ioc:
  cves:
    - CVE-2026-107413
  cwes:
    - CWE-122
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Citrix NetScaler ADC/Gateway 曝出高危堆缓冲区溢出漏洞（CVE-2026-107413，CVSS 4.0：8.7）。目标设备配置了 SAML 认证操作且相关服务可从网络访问时，攻击者可能无需身份认证即可触发漏洞。

**利用前置条件：**

-   NetScaler ADC 或 NetScaler Gateway 版本低于官方修复版本；
    
-   设备上配置了 SAML 操作（SAML action），即设备作为 SAML 服务提供方（SP）使用；
    
-   攻击者能够通过网络访问该设备的认证相关服务。
    

**目前图龙锋已成功复现该漏洞。** 本文包含完整影响范围、正式修复方案、技术原理与复现细节。

受影响版本：

NetScaler ADC / NetScaler Gateway：14.1 分支低于 14.1-73.57（FIPS 版低于 14.1-73.58 FIPS）

NetScaler ADC / NetScaler Gateway：13.1 分支低于 13.1-64.39（13.1-FIPS / NDcPP 低于 13.1-37.293）

**正式防护方案**

修复版本：

NetScaler ADC / NetScaler Gateway 14.1-73.57 及更高版本（FIPS 版 14.1-73.58 及更高版本）

NetScaler ADC / NetScaler Gateway 13.1-64.39 及更高版本

建议用户立即将 NetScaler ADC / Gateway 升级至 14.1-73.57、13.1-64.39 或更高版本（FIPS 版升级至 14.1-73.58 FIPS，FIPS/NDcPP 版升级至 13.1-37.293），以获取针对该漏洞的安全修复。Citrix 官方明确表示暂无其他完整缓解措施，升级是唯一修复途径。建议优先处置暴露于互联网、配置为 Gateway（SSL VPN、ICA Proxy、CVPN、RDP Proxy）或 AAA 虚拟服务器的设备。

漏洞存在于 NetScaler ADC/Gateway 的 SAML 认证处理流程中。根据 Citrix 官方公告，该漏洞为 SAML 认证过程中的内存溢出（CWE-122：基于堆的缓冲区溢出），官方定级 CVSS v4.0 8.7，官方影响描述为"可能导致不可预测或错误的行为或拒绝服务"。

11月17日， 图龙锋对该漏洞进行了深入的分析和复现，最终结果表明，其实际风险高于官方评级：未授权攻击者需要先伪造登录请求的密文，在解密后，进入反序列化函数，反序列化时可以控制AAA结构体的任意字段。

控制AAA结构体之后，ns_memcpy函数在做内存拷贝时，没有进行边界校验（v188大小由攻击者控制），导致堆越界写。

利用堆越界写的衍生原语可以实现改写全局变量或堆中固定地址的对象(nsppe无ASLR)，控制函数指针，从而实现远程代码执行。

整个攻击过程无需授权，网络可达即可攻击。

360漏洞研究院依托图龙锋已成功复现 CVE-2026-107413，达到远程命令执行效果。

Citrix NetScaler ADC/Gateway SAML 认证内存溢出漏洞复现

**360安全智能体：** 支持该漏洞攻击的智能分析 **。**

**360测绘云 Quake**：默认支持该产品的指纹识别。

**360高级持续性威胁预警系统**：预计 2026年11月23日发布规则更新包，支持该漏洞利用行为的检测。

**360资产与漏洞检测管理系统**：预计 2026年11月23日发布规则更新包，支持该漏洞利用行为的检测。  
**本地安全大脑**：默认支持该漏洞的PoC检测。

2026年11月21日，360漏洞研究院发布本安全风险通告。

https://support.citrix.com/external/article/CTX697305

https://www.cve.org/CVERecord?id=CVE-2026-107413

建议您订阅360漏洞情报服务，获取更多漏洞情报详情以及处置建议，让您的企业远离漏洞威胁。

邮箱：360VRI@360.cn

网址：https://vi.loudongyun.360.net

360漏洞研究院，隶属于360安全能力中心。其成员常年入选谷歌、微软、华为等厂商的安全精英排行榜, 并获得谷歌、微软、苹果史上最高漏洞奖励。研究院是中国首个荣膺Pwnie Awards“史诗级成就奖”，并获得多个Pwnie Awards提名的组织。累计发现并协助修复谷歌、苹果、微软、华为、高通等全球顶级厂商CVE漏洞3000多个，收获诸多官方公开致谢。研究院也屡次受邀在BlackHat，Usenix Security，Defcon等极具影响力的工业安全峰会和顶级学术会议上分享研究成果，并多次斩获信创挑战赛、天府杯等顶级黑客大赛总冠军和单项冠军。研究院将凭借其在漏洞挖掘和安全攻防方面的强大技术实力，帮助各大企业厂商不断完善系统安全，为数字安全保驾护航，筑造数字时代的安全堡垒。
