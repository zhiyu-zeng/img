---
title: 【微信】内核亲自执行了 U 盘发来的命令，还是 root
source: https://mp.weixin.qq.com/s/_sq_FoxDLVgAIVgDmeoEhw
source_host: mp.weixin.qq.com
clip_date: 2026-12-04T06:38:41+08:00
trace_id: d484ef4e-3c17-4573-8cbb-c8909efb2b11
content_hash: d1af079534a07910fc6465f7d2c29f2f0be4eece74c6dd0198be403260c0333f
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42b75244-d011-8187-806d-fdba2063270d
ioc:
  cves:
    - CVE-2026-98232
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

**二道情报贩子** *2026年12月1日 23:23*

一块构造过的USB设备接进Linux设备的USB口，内核在自动扫描阶段读它自述的参数，其中一处长度字段没有校验。Drivesec的研究者把这处疏漏推成了完整的利用链，设备拔出时，内核执行设备指定的命令，身份是root。从插入到拿到权限不到一分钟，系统里没有登录动作，界面上也不会跳出确认框。

漏洞编号CVE-2026-98232，11月30日公开，影响Linux6.5及之后版本的内核，修复版本为6.6.158、6.12.112、6.18.54、7.2.8和7.3主线。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f11b9f02fce80f06.jpg)

## 2shell潮里的物理版

今年以2shell、4shell命名的漏洞集中出现，PHP2Shell、Java4Shell、wp2shell、KindaRails2Shell，攻击面都在远程服务上，攻击者发一个构造好的请求过去。usb2shell把这套思路搬到物理口，递过去的东西从网络包换成了硬件。

远程漏洞要求网络能通到目标，物理漏洞要求人走到机器跟前。后者听起来门槛更高，可是车机与车载远程信息单元、电动车充电桩、POS终端、自助服务机、机上娱乐系统、工业HMI、智能家居中枢，这些设备的USB口常年露在外面，多数还无人值守。

## 三个条件同时成立才算暴露

内核在6.5或之后，并且没有打上修复补丁；USB mass storage支持可用，usb-storage或uas编译进内核或者能被自动加载；有人能接触到它的USB口。三条都占，这台机器就在攻击面内。

触发点是设备扫描，此时用户空间的程序还看不到这块盘，也不需要mount，界面上不会出现确认步骤。

设备驱动在枚举阶段必须解析对方自述的描述符和参数，此时用户态程序尚未介入，权限检查也不会在这一层发生，内核默认对面是一块守规矩的硬盘。usb2shell利用的正是这一点。

Android的情况不同。6.6及之后的Android内核同样会走到这段代码，设备也能拿回一段内核栈内容，但Drivesec检查过的构建版本，包括Android GKI和三星Galaxy A16的出货内核，带有编译器层面的边界检查，越界写被限制在缓冲区内，拿到root这一步不成立。

## 问题在CDL的长度校验

CDL（Command Duration Limits，命令持续时间限制）在Linux6.5进入内核，作用是给SCSI设备的一条命令设定运行上限。内核扫描新接入的SCSI设备时，设备只要自述为ATA设备并声明支持CDL，内核就会调用scsi_cdl_enable()，把设备的一个mode page（模式页）读进64字节的栈缓冲区，再写回设备。

设备回复里的长度字段没有任何校验：

len = min_t(size_t, sizeof(buf),

data.length - data.header_length -

data.block_descriptor_length); /\* 可回绕为64 \*/

buf_data = buf + data.header_length +

data.block_descriptor_length;/\* 可指向buf之外 \*/

data.length这些字段由设备填写，减法先下溢，size_t回绕之后min_t算出的len仍是64，buf_data的偏移可以越过64字节缓冲区的末尾。设备因此能让内核把栈上的最多64字节发回来，还能在指定偏移清掉一个字节。

栈是内核处理这次调用时临时存放数据的地方，返回地址、局部变量、指向内核结构的指针都在其中。泄漏一段栈，内核的内存布局就暴露在外。

## 泄漏、清除、触发

64字节的内核栈足够推算内核基址，KASLR（内核地址空间布局随机化）因此失效，攻击者拿到真实地址。

清除那一个字节的位置由设备决定。研究者用泄漏出的地址在栈上布置伪造的内核结构，把清除动作导向一次受控的写。

设备拔出时，内核清理这块SCSI设备，清理路径用到前面布好的结构，随即执行设备指定的命令，身份是root。

PoC跑在Cynthion USB设备上，目标是一台装有Debian官方默认6.12.22+bpo-amd64内核的PC，用的是真实USB口，KASLR开启。图1是完整记录，前两次未命中，第三次whoami返回root，uname返回6.12.22+bpo-amd64。

这类利用是概率性的，失败不会触发崩溃，机器上也不会留下panic日志。一块被反复插拔、看起来工作正常的设备，可能已经试过若干次。

## 从发现到公开

8月26日Drivesec团队发现漏洞，8月28日在物理硬件上跑通root命令执行。9月2日私下报告给SCSI维护者，9月4日补丁发到linux-scsi邮件列表，9月9日合入主线，commit为3d676e458fe0。9月25日预留CVE编号，10月6日由Linux CNA发布，11月30日公开细节。

linux-scsi列表上最早报告这个问题的是Sashiko AI Review这套AI代码审查工具，Drivesec团队独立复现、写了补丁，也搭出了完整利用链。工具先看到越界，人把它推成一条可执行的攻击路径。

## 先查内核，再决定升不升

官方给了检测脚本，下载、读一遍、再运行：

curl -fsSLO https://usb2shell.com/tools/usb2shell-check.sh

less usb2shell-check.sh

sh usb2shell-check.sh

检测脚本先读再跑，尤其是这种判断内核状态的工具。脚本报命中也不要直接下结论，发行版和设备厂商经常把修复backport进旧内核而不改版本号，uname显示6.6.x说明不了问题。更直接的办法是查厂商针对CVE-2026-98232的公告，或者在自己的源码树里找3d676e458fe0。

能升级就升到6.6.158、6.12.112、6.18.54、7.2.8或7.3。升级窗口排不开，可以把3d676e458fe0移植进厂商内核，改动只在scsi_cdl_enable()的长度校验。各稳定分支的backport是39491a1ae930、60b0b8ce803e、6233d0b3ef46和99a6e4a9176d，改的都是同一处。

不需要USB存储的设备，不要编译或自动加载usb-storage与uas，攻击面直接消失。必须保留USB的，上白名单，USBGuard或者内核参数authorized_default=0，未授权设备不会进入后续枚举。

物理封堵同样有效。无人值守的机柜、充电桩、自助终端，空闲的USB口封住，或者在固件里关掉对外部USB的支持，代价比推内核补丁低。

## USB口不是低危入口

安全评估习惯把物理接触排在远程攻击之后，理由是得先到现场。usb2shell的演示把这段距离压到一块USB设备加几十秒插拔，从物理口直接到内核态最高权限，不经过账户，也不经过认证。

车机、充电桩、POS终端、工业HMI的生命周期以年计，内核版本定型后很少再动。厂商愿不愿意把补丁backport进三年前的BSP，决定这些设备会不会长期停在一个利用细节已经公开的漏洞上。

一个栈泄漏加一个单字节清除，绕过KASLR这类主流缓解。单字节写经常被当成噪音，这次演示说明它足以撑起一条完整链路。内核里凡是按设备自述长度、自述偏移取数据的地方，都该按不可信输入再查一遍。

资料来源

CVE-2026-98232记录：https://www.cve.org/CVERecord?id=CVE-2026-98232

上游修复：commit 3d676e458fe0《scsi: core: Validate MODE SENSE lengths in scsi_cdl_enable()》

公开报告与演示：https://usb2shell.com/

检测脚本：https://usb2shell.com/tools/usb2shell-check.sh

稳定分支backport：39491a1ae930、60b0b8ce803e、6233d0b3ef46、99a6e4a9176d
