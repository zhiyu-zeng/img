---
title: 【微信】微软NemesIIS漏洞遭大规模利用；NGINX曝出新型漏洞 | FreeBuf周报
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352902&idx=3&sn=8027ebb4150657168daed0abb4622afc&chksm=bc077ac88f000dda3c759b689d03adb2a354a3325b7ba97992f3fcd91b8ce1a9b8319cb88664
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:01:11+08:00
trace_id: 3c6b62f3-b146-410a-91b8-e97c13807421
content_hash: 016ec20c05b37af059b10faa3742a9958b73905800d018c3bd430bc989f9f83d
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
notion_page_id: 43875244-d011-814b-b72b-c6f9abb0e943
ioc:
  cves:
    - CVE-2026-141133
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## 微软NemesIIS漏洞遭大规模利用；NGINX曝出新型漏洞 | FreeBuf周报

🦠 微软NemesIIS高危漏洞补丁发布数小时，即遭大规模利

🔐 NGINX曝出新型漏洞，无需登录即可泄露服务器内存

🚓 Kubernetes披露两个高危漏洞，可执行代码并窃取集群Secrets

🪞 Linux两周发布超2300份CVE公告，含存在9年的TCP端口劫持漏洞

🚛 LG新能源遭遇网络攻击，全球15家电池厂暂停生产

📡 美国FBI发布AI攻击防御指引，先自动响应再人工复核

🛡️ 美国NSA要求AI实验室暂停AI密码研究，正酝酿更严格管控措施

📦 Exchange 0Day漏洞遭在野利用，针对Outlook网页邮箱用户

🐚 iPhone商业间谍软件UltraMob潜入App Store，六个月未被发现

🪟 派拓网络警告PAN-OS遭在野利用，可触发防火墙崩溃

### 微软NemesIIS高危漏洞补丁发布数小时，即遭大规模利用

微软IIS高危逻辑漏洞NemesIIS补丁发布数小时即遭大规模利用，无需认证发构造HTTP请求即可RCE，已致超1400家机构1600台服务器被窃凭证并部署webshell、挖矿和提权工具；须立即打补丁重启并加强检测。

### NGINX曝出新型漏洞，无需登录即可泄露服务器内存

NGINX曝CVE-2026-141133信息泄露漏洞，未登录攻击者可读取服务器内存，特定变量路径配置可触发。请尽快升级已修复版本并规避风险配置。

Kubernetes披露两个高危漏洞，可执行代码并窃取集群Secrets  
K8s曝两高危漏洞：可代码执行或窃取令牌访问全集群Secrets；未现野利用，官方已修复，须同步升级apiserver与controller-manager。

## Linux两周发布超2300份CVE公告，含存在9年的TCP端口劫持漏洞

## Linux曝潜伏9年TCP端口劫持漏洞，本地无权限用户可劫持他人监听端口，需升级修复；两周2300余CVE公告系修复分配进度，非漏洞激增。

## LG新能源遭遇网络攻击，全球15家电池厂暂停生产

## LG新能源遭网络攻击，预防性暂停全球15家工厂生产，7家已复产、8家待检分阶段重启；攻击类型未明疑为勒索软件，供应链影响取决于复产与库存。

## 美国FBI发布AI攻击防御指引，先自动响应再人工复核

## FBI首次认可AI攻击应自动响应：吊销凭证、隔离系统等核心遏制先自动执行，事后再人工复核；因AI攻击极快，人工审核易失守，并警示勿依赖IP、禁止主动反击。

## 美国NSA要求AI实验室暂停AI密码研究，正酝酿更严格管控措施

## NSA拟收紧AI密码研究，要求头部企业暂停并获许可、发现先送审。专家批不切实际恐损美优势，两家美企设防但反对停工。

## Exchange 0Day漏洞遭在野利用，针对Outlook网页邮箱用户

## 微软证实Exchange高危XSS漏洞正被利用，攻击者可借特制邮件在OWA会话执行代码读发邮件；仅本地Exchange SE受影响，须立即启用缓解措施，旧版应迁移，并警惕功能异常。

iPhone商业间谍软件UltraMob潜入App Store，六个月未被发现  
意大利Robco的UltraMob伪装MySupport混入App Store六个月，借钓鱼站和快捷指令激活，窃取麦克风、位置、通讯录、照片及WhatsApp数据，苹果已下架。
