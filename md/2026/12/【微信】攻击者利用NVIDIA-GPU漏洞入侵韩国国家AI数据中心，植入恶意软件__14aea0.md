---
title: 【微信】攻击者利用NVIDIA GPU漏洞入侵韩国国家AI数据中心，植入恶意软件
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352679&idx=4&sn=f6b2d7000c634d82463789ab86d13ede&chksm=bc944229dfde542e36b5b046678d4c4aaccf3836820596240f7da2eb528acb2c5d9b32db23e8
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:08:46+08:00
trace_id: 1b116acf-b762-4e11-a19c-efabac0ef149
content_hash: 0f939cfa1c4a06c8f6ed8af01ec8844d416c64a8bfafaceb3fda6b1a5d1d7633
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
notion_page_id: 43075244-d011-812c-bb46-e21ffd0957d9
ioc: null
---

NHN Cloud通报，攻击者利用NVIDIA GPU驱动漏洞入侵位于光州的韩国国家AI数据中心，在部分虚拟机监控程序上植入了恶意软件。

调查人员发现，受影响系统上运行的部分客户虚拟服务器曾与外部地址通信。截至2026年12月7日，该公司尚未确认发生个人数据泄露。

据Chosun Biz报道，目前已知的首次入侵尝试发生在当地时间11月29日凌晨5点25分左右。NHN Cloud于12月5日确认入侵事件，12月6日发布公告对外披露。

公告证实，外部人员未经授权访问相关云服务，并植入了恶意代码。

Part01

漏洞源于NVIDIA GPU驱动

感染可波及虚拟机监控层

NHN Cloud表示，攻击者利用该NVIDIA GPU驱动漏洞获取了容器访问权限。容器是专门用于运行应用的隔离环境。

后续调查人员在部分虚拟机监控程序上发现了恶意软件。虚拟机监控程序是一种软件层，部署在物理服务器上，负责运行和管理虚拟服务器。

NHN Cloud未说明攻击者如何从容器突破隔离到达虚拟机监控层，也未公布受影响的客户系统总数。

这两个层级的风险等级存在本质差异：容器仅承载单个应用，而虚拟机监控程序可管理同一台物理主机上的多台虚拟服务器。一旦该层被感染，风险范围将远大于攻击者最初攻入的单个容器。

Cyber Security News此前曾报道过多个NVIDIA GPU驱动漏洞，这类漏洞可被攻击者利用执行任意代码或提升系统权限。目前NHN Cloud尚未公布本次光州数据中心入侵事件涉及的驱动版本，也未披露对应的CVE编号。

现有通报显示，攻击者的初始访问入口是GPU驱动，而非NVIDIA Container Toolkit。根据NVIDIA官方安装文档，GPU驱动与该工具包属于相互独立的组件。

Cyber Security News此前也报道过NVIDIA Container Toolkit的相关安全漏洞，但NHN Cloud的公告未表明本次事件与这些漏洞存在关联。

NHN Cloud已锁定两个与本次入侵相关的外部IP地址：84.32.70.155和66.165.226.43。据《京乡新闻》报道，该公司呼吁发现与上述任一地址存在通信流量的客户主动联系，将协助客户核实、分析相关访问记录。

匹配到相关流量可以帮助确定哪些系统需要进一步排查，但无法单独证明通信传输的具体内容，也无法证实是否有个人数据流出内部网络。

Part02

运营方已完成初步处置

数据泄露范围仍待核实

NHN Cloud表示，目前已完成首轮应急处置。公司已封堵所有攻击路径及关联IP地址，隔离入侵涉及的系统。同时，工作人员已安装对应安全补丁，并全量更换了所有身份认证凭证。

据《亚洲商业日报》报道，NHN Cloud已就本次入侵事件向韩国互联网与安全局（KISA）报备。公司正逐一通知受影响客户，同时开通了专门的赔偿申请通道。

目前调查工作仍在推进，尚未厘清完整入侵路径与全部受损范围。NHN Cloud未公开本次发现的恶意软件名称，也未将攻击归因于特定黑客组织。

对客户而言，目前已确认的事实边界十分清晰。调查人员在部分虚拟机监控程序上发现恶意软件，同时检测到部分虚拟服务器存在对外通信痕迹，但尚未确认有个人信息被窃取。

尚未确认数据泄露，不代表没有数据流出网络。目前仍待查明的问题是，哪些客户系统与上述外部地址建立了通信，以及这些通信是否传输了数据、传输了何种数据。

参考来源：

Hackers Exploit NVIDIA GPU Flaw to Breach South Korea's AI Data Center and Install Malware

https://cybersecuritynews.com/nvidia-gpu-flaw-korea-data-center/
