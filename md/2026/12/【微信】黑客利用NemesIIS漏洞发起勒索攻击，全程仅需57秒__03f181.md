---
title: 【微信】黑客利用NemesIIS漏洞发起勒索攻击，全程仅需57秒
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651353157&idx=4&sn=3971b9098eee2b85ed6bf14476c68538&chksm=bcd1685ceb769fec0ffe21e12aedec827f938da481c8352032bf8e4c152493f142fcf3983652
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:03:49+08:00
trace_id: ba32201e-c5fa-4898-b932-088aae18ad93
content_hash: e813f61f6a10279714dfe25edf4d10688c2765e254453ac17b07066dd983ff52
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
notion_page_id: 43875244-d011-818c-84a2-c3a6fd9ede85
ioc:
  cves:
    - CVE-2026-142748
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

过去企业在发现入侵活动到攻击者发起全面攻击之间，通常留有一定缓冲时间。但现在这个响应窗口已经缩短到一分钟以内——最新记录的一起NemesIIS攻击显示，黑客从初始漏洞利用到执行勒索软件仅耗时57秒。

威胁攻击者利用近期已修复的微软IIS网页服务器严重漏洞，在获得存在漏洞的Windows服务器访问权限后，不到一分钟就部署了Weaxor勒索软件、加密数百个文件，还尝试清除Windows事件日志。

ColorTokens联邦首席技术官Louis Eichenbaum表示：从初始漏洞利用到执行勒索软件仅耗时57秒，这一事实明确警示，传统网络安全防护方法已经不再适用。随着ARTEX及其他基于Agent的攻击性框架（AOFs）出现，未来这类工具还会不断增多，网络攻击的速度和规模只会持续提升。

这些发现让CVE-2026-142748漏洞的大规模利用态势更趋严峻。微软在12月8日的安全更新中修复了这一严重远程代码执行漏洞，补丁发布不到24小时，就有攻击者开始大规模利用该漏洞攻击面向互联网的Windows服务器。

ThreatDown研究人员Paolo Bacchiocchi和Alessandro Urso表示，通过公司的EDR平台捕获了此次攻击。平台追踪数据显示，攻击者从未经身份验证的Web请求起步，逐步完成勒索软件部署、文件加密，还尝试执行反取证操作。

Part01

Weaxor数秒加密441个文件

EDR成功遏制攻击

12月10日上午8:38，平台检测到首个入站连接，来源IP为103\[.\]96\[.\]1\[.\]40，该IP此前已被标记为NemesIIS漏洞利用攻击源。被攻陷的IIS工作进程w3wp.exe随后启动了多个vbc.exe（Visual Basic编译器）、cvtres.exe（资源转换器）实例，所有进程均持有SYSTEM权限。攻击者滥用ASP.NET编译管道，注入并执行恶意VB.NET代码。

攻击者没有使用传统Web Shell，而是在IIS的临时ASP.NET缓存中编译了一个内存.NET加载器。该加载器可通过后续HTTP请求拉取额外的.NET程序集，直接在内存中执行，这种运行方式能大幅减少磁盘上留下的恶意文件痕迹。

初始入站连接建立57秒后，就标记出高危勒索软件活动。被攻陷的IIS进程启动了一个外观正常的notepad.exe进程，后者随后从Windows System32目录下运行名为svchost.eJqZs.exe的恶意可执行文件。

这个恶意程序伪装成合法Windows服务进程，持有SYSTEM权限，属于Weaxor勒索软件家族。该勒索软件加密文件后会为文件添加.ROX后缀，EDR初始检测时已记录到232个被加密文件，仅过11秒，被加密文件数量就上升至441个。攻击者还尝试清除Windows事件日志以掩盖痕迹，依托行为检测和进程血缘追踪能力，成功遏制了此次攻击。

Part02

NemesIIS遭多类勒索软件利用

攻击量短时间内激增

攻击并非个例。Sophos在独立调查中发现，已有攻击者利用该漏洞投放Weaxor，以及另一种为加密文件添加.sorry后缀的未知勒索软件。

12月8日至13日期间，其MDR团队共为1200多家客户的1600余台IIS服务器排查NemesIIS相关攻击活动。漏洞披露前，日均相关检测量不足10起；12月10日检测量激增，单日就记录到600多起客户案例。

在一起针对软件公司的攻击事件中，攻击者入侵了至少6台IIS服务器后才部署Weaxor勒索软件，与ThreatDown观测到的57秒攻击不同，这起事件中攻击者从初始漏洞利用到执行勒索软件耗时约22小时。Sophos还记录了另一起针对零售企业的攻击，攻击者使用未命名勒索软件，为加密文件添加.sorry后缀。

Qualys威胁研究部门安全研究经理Mayuresh Dani表示，该漏洞无需身份验证即可利用，且攻击速度极快，企业几乎没有人工干预的空间。打补丁只是关上了入口门，无法将已经潜入内部的攻击者清除出去。企业需尽快安装微软12月8日发布的安全更新，限制未打补丁的IIS服务器访问互联网，轮换已暴露的ASP.NET机器密钥和登录凭证，全面排查可能已被攻陷的系统。

除勒索攻击外，NemesIIS漏洞还被用于入侵数十台美国政府服务器，研究人员已将这些入侵活动与AI辅助攻击性框架ARTEX关联起来。

参考来源：

Hackers turn NemesIIS exploit into ransomware attack in 57 seconds

https://www.csoonline.com/article/4261231/hackers-turn-nemesiis-exploit-into-ransomware-attack-in-57-seconds.html
