---
title: 【微信】新型usb2shell漏洞披露，恶意USB可获取Linux root权限
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352198&idx=4&sn=2b4ea1d71a3bd211aef6182013199fc7&chksm=bc92ecac66e0cb8d7841bc1f27f2d8a5a4bbed8839bbb984beac4ac47ef0113305e80ef4ef84
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:03:51+08:00
trace_id: d48318bd-9211-4e09-8b80-42fa0187ef54
content_hash: c06f4f327161ee06297203dd4a09d86c5c9e0a2fe91740f6d59f70690a1f78b0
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
notion_page_id: 43075244-d011-8160-b585-f2e852c5eaf8
ioc:
  cves:
    - CVE-2026-98232
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

恶意USB设备可让未打补丁的Linux系统以root权限执行命令，root是操作系统的最高访问权限层级。

该漏洞名为usb2shell，编号CVE-2026-98232，触发时机为Linux内核自动检测新接入的USB存储设备时。整个利用过程不需要用户登录系统、打开文件或挂载驱动器，但攻击者需要物理接触设备的USB端口。

这种利用条件使得usb2shell对配备外露USB端口的Linux设备威胁尤其大，包括自助服务终端、支付终端、电动汽车充电桩和工业控制面板。

此前传播的Retadup USB蠕虫需要用户在Windows系统上打开恶意快捷方式才能触发，usb2shell则不同，它会在应用层读取设备内容前直接攻击操作系统。仅禁用自动挂载功能无法阻止内核扫描接入的USB设备。

Drivesec研究人员Z3r0n37和Alberto247发现了该问题，并于2026年11月30日在公开的usb2shell漏洞披露报告中公布了相关细节。

研究人员本次公布的是内核漏洞及对应的PoC，并非新发现的恶意软件毒株。团队在开启内存布局保护的标准Debian内核环境下，成功演示了root命令执行效果。本次披露未发现相关受害案例，也未监测到在野利用攻击。

Part01

漏洞源于内核校验缺失

单字节写入可实现提权

该漏洞存在于Linux内核的SCSI存储代码中，是Linux 6.5版本新增命令时长限制（Command Duration Limits）功能时引入的。该功能允许系统为特定存储命令设置执行超时时间。

设备初始扫描阶段，内核会读取USB设备上报的信息，但未对部分上报的长度字段做合法性校验。这一缺陷最终可导致最多64字节的内核内存泄露，以及目标缓冲区外1字节的越界写入。

Debian环境下的演示恰好说明1字节越界写入的危害：结合内存泄露问题，研究人员足以在测试系统上实现root命令执行。

这种利用并非每次都能成功，研究人员前两次尝试未造成系统崩溃但利用失败，第三次才成功。与多数需要本地软件访问权限的Linux内核提权漏洞不同，usb2shell不需要攻击者提前拥有用户账户或shell权限。

Cynthion USB设备（左）对原生Debian 6.12.22+bpo-amd64内核发起攻击（来源：usb2shell）

Android平台受影响范围更小。Drivesec检测发现，在Android通用内核镜像和三星Galaxy A16的系统构建版本中，编译器内置的边界检查阻止了越界写入，但内存泄露问题仍然存在。

此前报道的Cellebrite Linux USB利用工具针对的是另一组用于解锁Android手机的漏洞，与usb2shell无关，研究人员并未演示通过该漏洞获取Android root权限。

Part02

6.5及以上版本受影响

多重防护方案可缓解

只要设备满足三个条件就存在风险：运行6.5及以上版本的未打补丁Linux内核、通过usb-storage或uas模块支持USB大容量存储、存在攻击者可物理接触到的USB端口。

Drivesec列出各内核分支首个修复版本分别为6.6.158、6.12.112、6.18.54、7.2.8，以及主线版本7.3。上游修复代码于9月9日提交，Linux CVE编号管理机构于10月6日正式公布该漏洞编号。

管理员在判断系统是否存在漏洞前，应先查看所用发行版或设备厂商的安全公告。厂商可能会向后移植修复补丁，即在不升级到披露中所列上游版本号的前提下，为旧内核分支打上修复代码。

对于嵌入式设备，要核实设备实际运行的固件版本，优先排查USB端口对外开放、客户、访客或外部人员可接触到的设备。

如果暂时无法安装补丁，Drivesec建议在不需要USB存储功能的系统上禁止加载usb-storage和uas驱动。如果系统仍需使用经批准的USB外设，可以通过USBGuard或默认拒绝的USB授权策略，阻止未授权设备被内核扫描。

其他通过USB传播的恶意软件活动体现的是可移动介质带来的另一类风险，但针对usb2shell的防护核心，是在内核探测设备前就阻断未授权设备的访问路径。

Part03

入侵指标

注意：文中涉及的IP地址和域名均已做去激活处理（例如将.替换为\[.\]），防止意外解析或点击。仅可在MISP、VirusTotal或自身SIEM等受控威胁情报平台内恢复原始地址。

参考来源：

New USB2shell Attack Lets Hackers Gain Root Access with a Malicious USB

https://cybersecuritynews.com/new-usb2shell-attack/
