---
title: 【微信】恶意 Chrome 扩展劫持网银会话，暗中篡改转账信息
source: https://mp.weixin.qq.com/s?__biz=MjM5NTc2MDYxMw==&mid=2458625252&idx=3&sn=b8b02e3afd92c4d7104260ef0901e0a9&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-16T22:59:55+08:00
trace_id: 49df3f0c-bdba-4799-a653-17d942330d70
content_hash: d4d2008713c1eec82e98573ea0d48c433d82dc1c781f25dcfaf4519013d27207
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
notion_page_id: 43875244-d011-8174-872c-f9fb6eed1125
ioc: null
---

该攻击利用浏览器扩展与 Windows 恶意程序协同运行，可修改真实网银页面中的交易信息，并通过伪造验证界面获取用户身份认证信息。

意大利反欺诈安全公司 Cleafy 近日披露了一种名为 WalletLink 的恶意浏览器扩展。该工具运行于 Windows 系统的 Chrome 浏览器及兼容浏览器 Edge 中，能够劫持用户的网上银行会话，在用户主动发起转账时，悄悄修改收款账户，部分情况下还会调整转账金额。

根据 Cleafy 的分析，目前该攻击已针对意大利和德国的14款银行应用，涉及个人银行及企业银行业务。

WalletLink 采用典型的浏览器中间人攻击（Man-in-the-Browser）方式。恶意扩展安装后，可以监控浏览器中的 HTTP 请求，并根据当前访问的银行网站匹配相应模块。

当用户发起转账时，扩展能够修改真实银行页面中的收款账户信息，部分模块还会调整转账金额。与此同时，它会同步改写后续页面，使用户看到的交易信息仍然显示为自己原本填写的内容。此外，部分模块还会阻止银行交易回执及 PDF 文件下载，避免相关记录被用户保存。

Cleafy 将其攻击功能归纳为三类：一是 ATS（Automatic Transfer System），直接在真实转账页面中替换 IBAN 或金额，不向用户展示伪造页面；二是 Overlay，通过覆盖真实网页展示伪造界面，诱导用户输入一次性验证码（OTP）等信息；三是针对具体银行应用定制的其他功能。

从技术架构来看，WalletLink 通过浏览器后台服务工作线程（background.js）协调多个组件，并使用 HTTP 和 WebSocket 与 C2 控制端通信。

其组件包括负责读取和改写真实 HTTP 响应的活动标签页调试模块、注入各个网页的 content.js，以及用于维持连接和中继通信的离屏页面（Offscreen Page）。

此外，扩展还通过 Native Messaging 与 Windows 系统中的本地程序通信。相关组件可在浏览器之外运行，并参与 Cookie 导出等操作。部分攻击模块还支持人工操作，攻击者可以通过实时通信通道介入用户的银行会话。

WalletLink 并非通过 Chrome Web Store 分发，因此不经过该商店的扩展审核机制。

攻击者利用 Windows 恶意程序滥用 Chrome 企业策略设置，将扩展安装到浏览器中，使其呈现为由 IT 管理部门批准的扩展。

Cleafy 将这一传播方式与意大利反欺诈公司 D3Lab 此前披露的一起 Native Messaging 后门活动联系起来。该活动中，受害者收到伪装成发票的意大利语邮件，附件表面上是 PDF 文件，实际却是脚本。运行脚本后，系统会安装恶意浏览器扩展及配套程序，使浏览器能够调用 Windows 系统命令。

两家公司的分析发现，相关活动在命名方式、设计以及活动标记方面存在共同特征。

Cleafy 提醒用户关注以下异常迹象：

-   浏览器中出现名称以 Cloud 开头、后接随机字符串的陌生扩展。
    
-   在 chrome://serviceworker-internals/ 中发现与可疑扩展相关的 Service Worker。
    
-   转账信息与通过其他渠道核实的收款人、账户号码或金额不一致。
    
-   收到有关逾期发票的邮件，尤其是包含附件的邮件。
    

如果发现相关扩展，仅删除扩展并不足以完成清理，因为配套程序可能已经安装在 Windows 系统中，并具备执行系统命令的能力。Cleafy 建议对受影响设备进行系统清理或重装，并使用干净设备重置网银密码。

对于银行机构，报告建议通过第二渠道核实收款信息，并在客户新增或修改收款人时实施强客户认证（SCA）。

截至报告发布时，Cleafy 尚未公布该活动涉及的受害者数量及资金损失情况。相关证据主要来自其自身监测，以及与一家客户开展事件响应时检查的设备。报告也未披露攻击者身份或所属国家。
