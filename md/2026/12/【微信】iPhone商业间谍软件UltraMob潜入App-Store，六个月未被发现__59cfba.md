---
title: 【微信】iPhone商业间谍软件UltraMob潜入App Store，六个月未被发现
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352616&idx=3&sn=f5215734046eacb9186822622efca68e&chksm=bc8afe50b02ba4e71ada3793b63a85931a82f077fb93b4db70f60bfa930ab042ce572656ba82
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:07:42+08:00
trace_id: 3f683e6d-5a27-41b8-aedc-1e2b19432b90
content_hash: a9c2f1c057cc00aed8d157f22588810430491dcb69485aa2ba0993c37765d689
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
notion_page_id: 43075244-d011-81cb-9f91-dce7486cde37
ioc: null
---

Part01

UltraMob伪装工具应用

潜伏App Store六个月

意大利数字权利组织Osservatorio Nessuno的最新研究发现，一家此前未被公开曝光的意大利间谍软件厂商Robco SpA，将间谍软件应用混入了苹果App Store，且在长达六个月的时间里未被检测到。

这款名为UltraMob的间谍软件以MySupport的名称在应用商店上架，目标是意大利iPhone用户。Sensor Tower的统计数据显示，开发者MKV Srls于2026年3月31日发布了该应用，其下载量不足5000次，目前已从App Store下架。

Osservatorio Nessuno将UltraMob归因于Robco SpA，并将MKV Srls认定为该厂商在App Store使用的一次性发布身份。两家公司通过共同的管理人员与Makrovision Srl存在关联。

MySupport在App Store介绍页面中声称，能够帮助用户了解网络和通话出现异常的原因。页面还列出了显示附近基站、获取技术信息等功能，宣称这些功能可以用于识别信号覆盖或信号质量方面的问题。

Part02

依托钓鱼网站传播借

快捷指令激活恶意逻辑

此次攻击活动的基础设施分为钓鱼门户和间谍软件域名两部分。钓鱼网站分别仿冒意大利移动运营商Very Mobile、TIM、沃达丰、WindTre、Lyca Mobile和Kena Mobile的官方站点。

调查评估发现，这些网站均复制了合法支持页面，并额外添加两个按钮，提供名为“Smart Scan”的程序下载或安装入口。

用户点击其中任意一个按钮，都会下载包含安卓版间谍软件的APK文件，从而被诱导侧载该应用。至少有一个钓鱼页面还提供操作指引，要求受害者关闭Google Play Protect、允许安装未知来源应用，并最终授予该应用无障碍权限。

另一处钓鱼域名仿冒了意大利乐透官网Lotto Italia，页面内嵌有iOS快捷指令链接。运行该快捷指令后，系统会调用MySupport应用（包名com.mkv.MobAssistance），提取两个值：指向间谍软件C2后端的URL，以及加密的设备标识符deviceID。

Osservatorio Nessuno的分析显示，默认状态下deviceID为空。向C2 URL发送请求后，服务器会返回布尔值false，快捷指令随即终止运行。

MySupport还允许用户输入激活码，解锁“Pro”版本。解锁后，每次启动快捷指令都会转入另一条执行路径：先检查deviceID是否非空，再通过WebSocket通道建立C2连接。

完成激活码兑换后，应用还会将唯一的APNs设备令牌发送至C2服务器，使攻击者能够向受害者手机推送通知。

研究人员推测，这套激活机制旨在避免感染所有安装该应用的用户。攻击者很可能通过电话、短信等其他渠道，将激活码交给选定的目标。目前，攻击者具体如何引导受害者下载并运行快捷指令仍不明确，研究人员推测，这一步骤可能包含在应用的设置或激活流程中。

Part03

诱导授权窃取多类数据

滥用权限实现持久驻留

该间谍软件通过WebSocket通道执行恶意操作，包括开启手机麦克风、追踪位置、收集联系人列表、访问所有照片和视频，以及读取WhatsApp聊天记录。

2026年9月30日发布的MySupport 1.1.7版本还嵌入了名为bad_query的iOS沙箱逃逸漏洞利用代码，用于访问WhatsApp数据。该漏洞于2026年8月公开，仅影响运行iOS 26.0至26.6.1、iOS 27.0 beta 4版本的iPhone，目前已被苹果修补。

为避免被操作系统挂起，该应用会循环播放一段无声MP3文件，从而维持后台录音。手机解锁后，录音会自动停止。在攻击的最后阶段，所有收集到的数据都会被发送至攻击者控制的服务器。

iOS权限机制要求，已安装的应用必须先获得用户明确同意，才能访问敏感数据。MySupport则借助看似无害的功能，诱导用户授予所需权限。

在Osservatorio Nessuno记录的授权流程中，“音频测试”功能会播放一段包含数字的音频，并要求用户跟读，借此获取麦克风权限。“联系人去重”和“图片去重”等功能则申请访问联系人与照片库。获得授权后，应用会将相关数据窃取并发送给间谍软件运营者。

为在离线状态下维持正常工具的表象，MySupport内置了超过10万个意大利基站的信息。这些数据包括基站坐标、覆盖范围、无线电类型（GSM、LTE或UMTS），以及MCC和MNC。

UltraMob的安卓版本使用名为com.smart.scan.installer的下载器，负责安装和更新主载荷com.smart.scan。无障碍服务权限则由安装后的第二阶段载荷申请。

获得这些权限后，应用便可读取整个屏幕内容、点击界面元素，并与其他应用交互，从而完全控制设备。谷歌的受限设置机制原本会阻止侧载应用获取无障碍权限，而报告记录的这种下载器安装方式能够绕过该限制。

随后，间谍软件会滥用无障碍服务，为自身授予额外权限，包括读取通知、安装未知来源应用、后台运行、访问文件，以及关闭Google Play Protect。

执行这些操作时，应用会显示虚假的“更新中”界面，并将闹钟、音乐、通知和系统提示的音量调至零，以向用户隐瞒相关行为。

取得全部必要权限后，第二阶段载荷会指示下载器更新com.smart.scan包，安装同名的第三阶段载荷。这一载荷使用与iOS端Agent相同的WebSocket通信通道，同时支持更多功能，包括拍照、截屏、发送文件和自行卸载。

此外，无障碍服务还被用于收集已打开应用的列表、Google快速搜索及Chrome、华为浏览器、三星浏览器、火狐浏览器的网页浏览历史、Gmail消息通知，以及WhatsApp、Telegram和Facebook Messenger中的聊天消息。

Osservatorio Nessuno还发现，无障碍服务与系统悬浮窗权限被用于维持间谍软件的驻留。每当用户尝试卸载、禁用应用或收回权限时，软件就会在屏幕上覆盖透明图层，拦截所有输入操作，仅允许用户点击左上角的返回箭头。

Part04

App Store审核屡遭绕过

事件关联意大利间谍厂商

苹果向404 Media提供的声明确认，该应用包含违反App Store准则的隐藏用户数据收集代码。苹果在发现这些代码后，已将应用从商店下架。

此前，苹果App Store已出现多起恶意应用绕过防护机制的案例。过去一年，卡巴斯基披露的SparkCat和FakeWallet攻击活动，均通过App Store中的虚假应用窃取加密货币钱包助记词。2026年9月，慢雾发现名为FomoPeek的恶意应用。

该应用对外宣称是一款加密货币监控工具，却在后续更新中植入内核利用工具包和C2模块。名为DarkSwordStrategy的工具包针对运行iOS 16.7至18.7.2、26.0至26.1版本的设备，可收集并窃取19款加密货币钱包和笔记应用中的数据。据估计，攻击者利用窃取的助记词，盗走了价值近58万美元的数字资产。

本周，苹果还从App Store下架了19款伪装成Meta广告管理工具的虚假应用，这些应用会非法获取Facebook账户权限。其中，AdCampaign Analytics和Ads Manager Marketing Suite曾连续两天出现在搜索结果的广告位，排名高于Meta官方应用。

这批应用的发布时间为2026年11月18日至30日，采用了相同的审核规避方式：审核阶段展示无害的诱饵功能，通过审核后，再激活由攻击者控制的恶意路径。

安全研究员Hussein Saleh观察到，这些应用会在内置浏览器中打开真实的facebook.com登录页面，借此读取Facebook会话Cookie。

其中一款应用在飞行模式下呈现为无害的商业工具；联网数秒后，同一应用便切换为仿冒Meta广告管理工具的恶意模式。

Robco SpA是意大利众多间谍软件厂商之一。2026年4月，Osservatorio Nessuno曾披露另一款名为Morpheus的侵入式安卓间谍软件。

它同样滥用无障碍服务，通过ADB开启无线调试并执行命令，还能够关闭麦克风和摄像头指示灯、配对额外的WhatsApp设备、截屏，以及录制音视频。

Morpheus伪装成与意大利运营商Fastweb有关的应用，并与意大利公司IPS存在关联。IPS提供合法监听工具，以及其他通信监控分析的“交钥匙”解决方案。据称，攻击者会先故意阻断目标的移动数据连接，再发送短信，诱骗目标安装应用。

根据Osservatorio Nessuno的调查，Morpheus并未使用0Day漏洞，而是依靠精心设计的社会工程话术，以及对多种ROM、设备型号和语言进行的大量适配来实现攻击。

该组织将IPS Intelligence描述为知名的商业监控供应商；据其掌握的信息，这是首次有报告将该公司与间谍软件的分发和运营活动关联起来。

参考来源：

Commercial iPhone Spyware UltraMob Went Undetected on Apple's App Store for Six Months
