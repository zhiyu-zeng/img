---
title: 【微信】派拓网络警告PAN-OS遭在野利用，可触发防火墙崩溃
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352885&idx=4&sn=b43edf492cbb7c42f926625a78aa0c5b&chksm=bcbfa8279151457b1c539881d7c3c3ed7f5124daa10eec74ba2dd411f5207498af5007faf16b
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:00:39+08:00
trace_id: 8600a67b-a6fe-462e-8cd7-2b3e1104239a
content_hash: f53ad67182d04b14e72b55d57b64b8f04b9f52f395f9bd6b68916fe57c40e6dc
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
notion_page_id: 43875244-d011-8188-af60-d516655e1835
ioc:
  cves:
    - CVE-2026-0342
    - CVE-2026-0343
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

派拓网络（Palo Alto Networks）表示，目前已观测到针对高危PAN-OS漏洞CVE-2026-0342的在野利用尝试，攻击者利用该漏洞可强制防火墙重启并进入维护模式。

该公司在12月9日发布的安全公告中指出，此轮利用的目标是未打补丁、未部署缓解措施的设备。厂商为该漏洞给出的CVSS评分为8.3，响应优先级标记为最高级，但未披露目前有多少利用尝试成功得手。

漏洞的成因是PAN-OS在实现安全断言标记语言（SAML）单点登录流程时，存在数字签名校验不当问题。SAML是通用身份认证标准，允许业务服务直接信任身份提供商的登录校验结果，无需重复验证用户身份。

攻击者无需持有合法账号，即可通过该漏洞触发拒绝服务，或诱导防火墙向内部服务发送未授权请求。反复发起利用可导致防火墙进入维护模式，中断其承载的正常网络服务。只要设备配置并启用了SAML认证配置文件，该漏洞就会产生影响，涉及PA系列、VM系列防火墙，以及虚拟版、M系列Panorama管理设备。

受影响的配置文件范围包括GlobalProtect门户与网关、防火墙或Panorama管理界面、强制网络门户（Captive Portal）以及认证策略规则绑定的SAML配置。此前因GlobalProtect漏洞排查过VPN配置的团队，还需检查上述其他服务的配置。仅限制管理面访问，无法阻断其他启用SAML的服务带来的暴露风险。

Cloud NGFW不受该漏洞影响。Prisma Access默认搭载的威胁签名防护规则可缓解CVE-2026-0342风险。派拓网络表示，仍需更新软件版本的Prisma Access客户可联系支持团队或客户经理安排升级。

Part01

在野利用可致防火墙崩溃

多版本修复补丁已发布

针对12月披露的两个漏洞，官方已发布的修复版本包括PAN-OS 12.2.4-h5、12.1.11-h1、11.2.16-h4、11.1.16-h8、10.2.18-h16。部分分支还有额外的修复构建版本，包括12.1.10-h7、11.2.7-h26，其余多个热修复补丁预计于12月16日推送。

管理员应参照厂商发布的版本对照表确认自身运行的具体版本，不要默认近期安装的任意更新都能同时修复两个漏洞。运行已停止支持版本的设备，应迁移至仍在支持周期内的已修复版本。

如果暂时无法安装补丁，派拓网络建议在所有启用SAML的服务上，将当前生效的SAML配置文件替换为非SAML认证方式。

官方给出的管理面访问指引还提出，应避免将管理接口暴露在公共互联网。将管理界面、强制网络门户的访问权限限制为受信任的内部IP地址可降低暴露面，但仅能作为部分缓解措施，无法完全封堵风险。

订阅了Threat Prevention服务的用户，可将内容版本升级至9183-10399及以上，启用ID为510056、510059、510060的防护规则。这些规则的生效需要开启SSL解密功能。

Part02

另一漏洞可获取root权限

暂未监测到在野利用

派拓网络在第二份公告中披露了漏洞CVE-2026-0343，拥有网络访问权限的认证管理员可利用该漏洞，以设备最高权限root执行任意代码。

与前述SAML漏洞不同，该漏洞无需特殊配置即可触发，但攻击者必须先获取管理员账号权限。厂商将该漏洞评级为中危，目前暂未监测到恶意利用案例，Cloud NGFW与Prisma Access均不受影响。与今年10月披露的另一个PAN-OS root代码执行漏洞的防护思路一致，将管理面访问限制在加固的跳板机上，可有效降低该漏洞的利用风险。

派拓网络表示，CVE-2026-0343目前暂无公开的临时规避方案，Threat Prevention规则ID 510058仅能提供有限的防护覆盖。对于运行受影响版本的团队，当前首要任务是立即缓解SAML服务的暴露风险，同时安装可同时修复两个漏洞的版本更新。

参考来源：

Palo Alto Networks Warns of Active PAN-OS Exploit Attempts That Could Crash Firewalls

https://cybersecuritynews.com/pan-os-exploit-crash-firewalls/
