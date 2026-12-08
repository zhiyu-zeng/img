---
title: 【微信】Tor Browser曝高危漏洞：恶意网站点击一次即可获取用户真实IP地址
source: https://mp.weixin.qq.com/s?__biz=MjM5NTc2MDYxMw==&mid=2458624654&idx=3&sn=798a28ca968f34b34b9d1c2cffbb6689&chksm=b0a3e6ce985452aaf0f4971cc8e5262f847542dadb5038c1766f52ee11145a8b410551c57837
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T00:58:55+08:00
trace_id: dc0c7a78-aebf-44a1-9691-197d33e92b4d
content_hash: 3c496094b6ac60bab8f60419540c56297e05ef00d73f9a4027ff283485c3982e
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·看雪学院（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81b4-a9e5-cc25d0e8887f
ioc:
  cves:
    - CVE-2026-92027
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

据安全公司 Calif 于 2026 年 11 月 26 日发布的研究，Tor Browser 存在一项可能导致用户真实公网 IP 地址泄露的安全漏洞。 **攻击者通过构造恶意网页，在用户点击一次后，即可诱导浏览器绕过 Tor 网络发起直接连接，从而获取用户的公网 IP 地址。**

研究人员 Carlos Roque 在 Linux 系统上，使用默认配置的 Tor Browser 15.0.22 成功复现了这一攻击。

正常情况下，Tor Browser 会通过多个中继节点转发网络流量，目标网站看到的是 Tor 出口中继节点的 IP 地址，而不是用户实际使用的公网 IP。

但 Calif 的研究发现，在特定条件下，浏览器虽然能够正常通过 Tor 网络加载恶意网页，却可能同时发起一条绕过 Tor 网络的独立连接。接收这条连接的服务器便能够获取连接来源的公网 IP 地址。

需要注意的是，仅仅打开恶意网页并不足以触发此次攻击。根据研究人员的测试，用户还需要进行一次点击操作。

此次泄露的地址取决于用户的网络环境，可能是家庭网络的公网 IP，也可能是 VPN 服务器的 IP。仅凭该地址本身，并不能直接确定用户的真实身份。

此次攻击链涉及漏洞编号 CVE-2026-92027，属于 Gecko 浏览器引擎中的内存安全漏洞。

该漏洞类型为 Use-After-Free（释放后使用），即程序在释放某块内存后，仍然继续使用该内存区域。

在 Calif 的演示中，研究人员利用这一漏洞作为攻击链的起点，最终诱导浏览器建立绕过 Tor 网络的直接连接。整个过程不需要破解 Tor 加密机制，也不需要控制 Tor 中继节点。

研究人员测试的对象是 Tor Browser 15.0.22（Linux，默认配置）。

根据 Tor Project 发布的版本记录，官方已于 2026 年 9 月 15 日推出 Tor Browser 15.0.23。该版本升级至 Firefox 140.16.0 ESR。

Calif 在研究中确认，升级至 15.0.23 后，其演示的攻击方式已无法继续生效。此次研究于 11 月 26 日公开，距离官方发布修复版本已超过两个月。

截至研究披露时，没有已确认的证据表明该漏洞已被用于真实攻击活动。

对于仍在使用 Tor Browser 15.0.22 的用户，建议升级至适用于当前平台的最新稳定版本，而不是仅停留在 15.0.23。

用户可以通过浏览器内置更新功能，或访问 Tor Project 官方下载页面获取最新版本。

此外，官方在 9 月发布的更新说明中还提到了一项独立的 Windows 安装程序问题：由于代码签名证书过期，部分全新安装可能出现安全警告。但浏览器自动更新使用的是另一套签名密钥，该问题与此次 IP 地址泄露漏洞无关。

如果旧版安装程序仍然出现签名警告，建议重新从 Tor Project 官方渠道下载，不要直接绕过签名验证。
