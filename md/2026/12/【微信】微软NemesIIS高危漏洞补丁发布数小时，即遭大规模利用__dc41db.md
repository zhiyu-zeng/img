---
title: 【微信】微软NemesIIS高危漏洞补丁发布数小时，即遭大规模利用
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352817&idx=1&sn=6c3e68bbfaa0c983beca2c7fe589cdff&chksm=bcb6c899adaa7a6abf8b192a4ea13bd5124dc2d23930896ed5c8209e4b471697f4ab717c433b
source_host: mp.weixin.qq.com
clip_date: 2026-12-16T23:59:40+08:00
trace_id: eedc928a-bcbd-4c9d-9ac6-43609b7b67fd
content_hash: b81968d195dfa9a38e731c3b38122c59606ee8679322303da32a185c94a4b7e1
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
notion_page_id: 43875244-d011-81c4-ae4e-c0de4b40e349
ioc:
  cves:
    - CVE-2026-142748
    - CVE-2026-145705
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

微软IIS Web服务器平台存在一处已修复的逻辑漏洞，目前攻击者已利用该漏洞窃取凭证，部署webshell、挖矿程序与提权工具。

该漏洞编号为CVE-2026-142748，名为NemesIIS。攻击者无需身份认证，仅需发送一个构造的HTTP请求，就可以在运行ASP.NET应用的微软IIS服务器上执行代码。

近期Apache、Nginx等其他Web服务器修复的RCE漏洞多源于内存损坏，而本次IIS漏洞为逻辑错误，利用难度大幅降低。攻击者无需绕过操作系统内存防护机制，且在默认配置下就可以成功利用。

该漏洞影响Windows Server 2012至2025版本上搭载.NET Framework的ASP.NET，不影响ASP.NET Core。由于漏洞存在于平台层面，即使企业未托管自定义ASP.NET站点，也面临风险。运行在该技术栈上的微软Exchange、远程桌面门户及其他产品，都可能被攻击者利用。

Searchlight Cyber安全研究员Adam Kues在OpenAI Daybreak项目的模型协助下发现了该漏洞，他于12月2日将漏洞上报给微软，微软在6天后发布补丁，将其纳入12月补丁星期二（Patch Tuesday）的更新包中。本次补丁星期二共修复1329个CVE漏洞，单月修复数量超过微软2020年创下的1261个的年度历史纪录。

安全厂商Huntress的托管检测与响应平台监测到，约1437家机构的1579台服务器出现恶意命令执行行为，攻击始于12月9日。watchTowr的研究人员则观测到，漏洞细节公开后数小时内，攻击者就从无害探测测试，转向无差别的批量扫射利用。

攻击者投放的载荷类型多样，从用于确认代码执行的无害数学计算请求，到尝试下载第二阶段恶意软件的攻击载荷都有。随着更可靠的PoC漏洞利用代码公开，代码执行尝试的成功率正在稳步上升。

NemesIIS是AI辅助漏洞发现缩短补丁与利用窗口的最新案例。Adam Kues在技术报告中写道：“以往逆向工程非常耗时耗力、难度极高，现在却几乎毫无门槛”。他原本计划推迟公布漏洞技术细节，给企业留出更多打补丁的时间，但在安全厂商GreyNoise通报该漏洞已出现野外利用后，最终决定公开相关细节。

Part02

攻击进入后利用阶段

已出现勒索攻击前置迹象

Huntress在调查首批事件时发现，攻击者最初会通过whoami、hostname、ipconfig、tasklist、netstat、net user等探测命令确认代码执行权限，当时还没有横向移动或投放载荷的迹象。但在后续更新的通报中，Huntress确认攻击者已开展多种后利用活动，包括部署webshell、挖矿程序、提权工具，以及窃取凭证。

恶意请求来自多个IP地址，无法归因到特定威胁行为者。有攻击者通过脚本批量扫描大量服务器，搜寻云凭证与应用密钥，尝试获取AWS IAM凭证、IMDSv2令牌、GCP服务云令牌以及Azure托管身份令牌。

挖矿活动至少来自两个不同的攻击团伙。在其中一起事件中，攻击者在域控制器上投放PowerShell反弹shell后，检查了端点安全产品的回滚快照设置。Huntress指出，这类操作是部署勒索软件的常见前置动作。

Part03

仅打补丁不足以清除风险

需配套检测与缓解措施

企业应当首先为所有面向互联网的IIS服务器安装微软12月安全更新，包括托管微软Exchange（OWA）、远程桌面Web访问（RD Web Access）、WSUS、思杰（Citrix）门户的服务器，安装完成后必须重启系统。在服务器重启前，存在漏洞的.NET Framework组件会一直留在内存中，补丁无法生效。

Huntress表示：“如果服务器默认开启了IIS角色但并未实际托管应用，应当停止或禁用W3SVC服务，彻底消除相关风险。”通过日志中的HTTP状态码无法可靠判断漏洞是否被成功利用。

数据显示，128次漏洞利用请求中，有66次返回500错误，47次返回200响应。404错误同样具有误导性：攻击者会尝试访问多个WinSxS组件文件夹，这些文件夹路径因服务器版本而异，部分请求会返回404，但这并不代表服务器已经安装补丁。

如果服务器出现被利用的迹象，应当立即将其从网络隔离，保留IIS日志与临时输出文件，扫描排查新增文件（包括webshell）、新增账户以及可疑计划任务。

同时建议企业修复iis2bleed漏洞（CVE-2026-145705）。该漏洞是IIS中存在的另一处独立缺陷，可导致ASP.NET机器密钥泄露，同样已在微软12月累积更新中修复。所有确认遭NemesIIS利用的服务器，都应当重新生成ASP.NET机器密钥。

安全厂商VulnCheck针对无法立即安装补丁的服务器提出了临时缓解方案。研究人员认为该漏洞利用依赖旧版路径处理机制，企业可通过在web.config中将配置开关 `Switch.System.IO.UseLegacyPathHandling` 设为 `false` 禁用该机制。不过这项修改可能导致旧版应用运行异常，部署前必须先进行测试。

Akamai、Cloudflare与微软已经部署了Web应用防火墙规则，拦截已知的漏洞利用模式。安全研究员Kevin Beaumont写道：“企业不需要采购AI工具来检测这类攻击，也不需要用AI对抗AI。只要落实基础安全控制措施：及时处置IIS服务器发出的告警，按流程安装补丁就可以”。

同时在补丁发布后数小时内就完成了补丁逆向分析，还发布了面向Microsoft Defender for Endpoint的威胁狩猎查询规则，用于检测潜在的后利用活动，并称NemesIIS是“首个真正具备影响力的AI辅助发现漏洞”。

参考来源：

Critical Microsoft ‘NemesIIS’ flaw exploited broadly hours after patch

https://www.csoonline.com/article/4258791/critical-microsoft-nemesiis-flaw-exploited-broadly-hours-after-patch.html
