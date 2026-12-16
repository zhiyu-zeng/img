---
title: 【微信】iPhone新沙箱逃逸0Day漏洞曝光，iOS 15至27.3全版本沦陷
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651353085&idx=1&sn=89f8c565c70a11e9a4934b04171cf095&chksm=bcf58bfe3a44dcf3c6e0109f84fa6449c2e923fa29d0efe7f4a5a04fa4c0ea6e3adeed699bdb
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:02:42+08:00
trace_id: 4958f02a-2580-4fb4-965a-04ffd4ae83c6
content_hash: 753da964bc3860ecc345910b299f19c808338c61ce184444038a74fcbb85594a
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
notion_page_id: 43875244-d011-8167-beb0-e8980a6613e4
ioc: null
---

安全研究员Simon Münch（网名为lostfnm）披露了名为Hotd0g的iPhone新0Day漏洞，该漏洞影响iOS 15.0至iOS 27.3 RC版本，可让恶意应用读取、修改原本受沙箱保护、禁止跨边界访问的其他应用文件。

截至12月14日，苹果尚未针对Hotd0g发布补丁，也未确认对应的CVE编号。目前也没有证据表明攻击者已利用该漏洞攻击iPhone用户。

Part01

漏洞波及多版iOS系统

根源为权限校验机制缺陷

所有iPhone应用都运行在沙箱环境中，沙箱通过一套规则限制应用可访问的文件与系统服务范围。正常情况下，应用仅能读取自身存储目录内的文件，即便两个应用安装在同一台设备上，也无权打开对方的私有文件夹。

当应用需要访问特定文件时，iOS会开放范围严格受限的例外权限。Hotd0g可以绕过系统对这些例外权限的校验机制。Münch定位到漏洞根源在于一个负责运行、同步苹果快捷指令（Apple Shortcuts）的后台服务。

该后台服务负责处理文件书签——即系统保存的文件引用路径，方便应用快速定位目标文件。根据披露信息，该服务的某个模块未校验发起请求的应用是否具备使用对应功能的权限。照片文件共享组件中存在的另一处独立缺陷进一步扩大了漏洞影响范围，让攻击者可以访问该组件原本授权范围之外的文件夹。

Part02

漏洞可读写应用存储

访问边界与验证情况明确

漏洞带来的权限不止于枚举文件夹目录，攻击者可对iPhone的部分应用存储、媒体文件及资源库文件夹进行读写操作。攻击者具体能查看或篡改哪些内容，取决于各应用本地存储的数据类型，以及应用自身对文件的保护强度。

该攻击技术无法访问系统钥匙串、系统隐私控制模块及实时健康数据。该漏洞的风险场景为设备上已安装的恶意应用，并非仅通过打开短信即可触发的远程攻击。

Hotd0g与曾引发币安安全警告的iOS漏洞worse_query相互独立。WQ Files的开发者反馈，iOS 27.3 beta 2版本已修复worse_query，但攻击者仍可在该版本中触发Hotd0g漏洞。

该开发者还在iOS 16、iOS 18.5版本上测试了Hotd0g。这些测试结果验证了Münch公布的受影响版本范围的一部分，但未逐一验证范围内的所有版本。Münch已于2026年7月24日将Hotd0g漏洞上报给苹果，原本标注的秋季修复时间后续从他的上报记录中消失，这一说法来自研究者本人。

苹果此前曾修复过其他应用权限类漏洞，包括一处沙箱应用在用户拒绝麦克风权限后仍可录音的漏洞。但这些历史修复并未覆盖本次披露的文件访问问题。

Part03

官方补丁暂未发布

用户企业可落实临时防护

目前用户可通过避免安装来源不明的应用、经由「设置→通用→软件更新」渠道安装官方更新的方式降低风险。同时需持续关注苹果安全发布页面，留意针对该漏洞的修复公告。

值得注意的是，系统更新可能仅修复其他安全问题而未修补Hotd0g，用户不能仅凭版本号判定设备是否已对该漏洞免疫。对于统一管理iPhone设备的企业来说，在补丁状态尚不明确的阶段，审核工作设备的获批应用清单是切实可行的防护措施。

参考来源：

New iPhone Zero-Day Lets Malicious Apps Access Private Data From Other Apps

https://cybersecuritynews.com/new-iphone-zero-day/
