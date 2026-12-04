---
title: 【微信】黑客利用伪造的谷歌表格Chrome扩展程序窃取Gmail邮件和验证码
source: https://mp.weixin.qq.com/s/Gkmy8Bn9GOYMBV8MO_tx3Q
source_host: mp.weixin.qq.com
clip_date: 2026-12-04T08:55:41+08:00
trace_id: d552bdaf-109b-426d-9753-bc4c089a3737
content_hash: c0502e716c0a66d614037bb275c727203414b3c4748927260082050902faa40d
status: synced
tags:
  - 微信
  - 恶意样本
  - 风控对抗
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: 针对 Remus Stealer 伪装成 Google Sheets 扩展程序窃取 Gmail 邮件的活动，分析结论是：攻击者宣称的“Gmail 零日漏洞”实际是浏览器被入侵，没有任何经独立验证的邮件服务漏洞。
ai_summary_style: key-points:weak
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42c75244-d011-81fb-b4c8-dec5287e3c5a
ioc:
  cves: []
  cwes: []
  hashes:
    - 2d92fe0b3b918bdbca318879a65bd5a00e63e00b181085afdeed6922c85f90bd
    - 75e5225cb2fca8b62718648e0c663b9003048a19860ae9f0458f7d904220e693
    - e13e019dae958f20d7a252adf64888ab6e6c427622b67c5bf7ae6ffa4a0e25f3
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> 针对 Remus Stealer 伪装成 Google Sheets 扩展程序窃取 Gmail 邮件的活动，分析结论是：攻击者宣称的“Gmail 零日漏洞”实际是浏览器被入侵，没有任何经独立验证的邮件服务漏洞。
> 
> - **传播来源：** Gen Threat Labs 与 Hudson Rock 联合分析；运营方从 2026 年 11 月 8 日起推广该能力，声称修改密码或撤销会话后仍可访问邮箱。
> - **载荷投递：** 由命令控制服务器下发用 ChaCha20 单独加密的配置片段，并用 Base64 和 XOR 额外混淆；解码后，Remus 手动将本地 DLL 映射到自身地址空间，该 DLL 内嵌未加密 ZIP，内含恶意扩展，再由 PowerShell 解压到临时目录。
> - **感染手法：** 枚举 Chrome 用户配置文件，直接篡改 Preferences 与 Secure Preferences：注册扩展、开启开发者模式、重算 HMAC-SHA-256 及 super_mac，并备份原文件、结束 Chrome 进程、事后恢复会话，以规避传统命令行安装。
> - **关键前提：** Chrome 137 起官方版本移除了常被滥用的 `--load-extension` 参数，因此直接篡改配置文件成为主要路径；类似技术可追溯至 2015 年 Kaimi 的 HMAC 研究与 2025 年 Synacktiv 的注入研究。
> - **窃取逻辑：** 扩展在工作线程每 60 秒轮询 Gmail Atom 源，遍历账户索引 0–9，用浏览器现有会话读取未读邮件的标识、发件人、主题、时间与摘要，再通过附件端点获取原始 MIME 并解析正文；数据以 HTTPS POST 外传，失败进入指数退避重试队列，本地存储去重，但该实现不提取附件内容。
> - **风险边界：** 长期驻留会让用户重新登录后邮件持续暴露，但不能证明在凭据有效撤销后仍可无缝检索。

**暗镜** *2026年12月2日 06:00*

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45374e50bcdb9dfb.png)

近期，Remus Stealer 使用伪装成 Google Sheets 的恶意 Chrome 扩展程序拦截 Gmail 邮件，泄露验证码和敏感通信内容。

Gen Threat Labs 为本报告提供的技术分析表明，该恶意软件的开发者所宣称的 Gmail 零日漏洞，实际上是浏览器遭到入侵。运营商于 2026 年 11 月 8 日开始推广该功能，声称即使密码更改和会话撤销，邮箱访问权限也不会被窃取 cookie。Hudson Rock 随后的调查证实了这些说法，但明确指出，没有发现任何经独立验证的 Gmail 漏洞，也没有发现任何受控演示表明，在彻底恢复帐户后，仍能访问漏洞。命令控制服务器会提供使用 ChaCha20 单独加密的配置片段，并使用 Base64 和 XOR 混淆技术对特定值进行额外保护。只有部分已分析的构建版本会包含此模块。解码有效载荷后，Remus 手动将本地 DLL 映射到它自己的地址空间。该 DLL 包含一个未加密的 ZIP 存档访问权限， 其中包含恶意扩展，并使用 PowerShell 将其内容提取到受害者的临时目录中。安装程序会列出 Chrome 用户配置文件，并修改其首选项或安全首选项文件。它会注册已解压的扩展，启用开发者模式，并重新计算 HMAC-SHA-256 完整性值，包括适用的附加 super_mac。

它还会备份原始偏好设置，尝试终止 Chrome 进程，并在修改后恢复之前的浏览器会话。这种方法避免了传统的命令行安装方式。从 Chrome 137 版本开始，谷歌从官方 Chrome 版本中移除了常被滥用的 \`--load-extension\` 参数，这使得直接篡改用户配置文件与这种感染链尤为相关。根据 Gen Threat Labs 的说法 ，拦截功能是通过 Remus 的动态配置实现的，而不是驻留在其核心可执行文件中的。

## 偏好篡改与历史技术脉络

这种底层完整性操纵并非新鲜事。Kaimi 早在 2015 年就记录了 Chrome 的偏好 HMAC 计算，而 Synacktiv 在 2025 年的研究则探讨了通过修改偏好设置（包括域名环境和开发者模式保护）来注入扩展程序的方法。该扩展程序 模仿 Google Sheets， 同时复制其描述信息自 Google Docs Offline。根据提供的分析，其清单请求访问所有 URL 以及存储和警报权限，拦截逻辑在后台服务工作线程中运行。

每分钟，该工作进程都会查询 Gmail 的 Atom 邮件源，查询范围涵盖账户索引 0 到 9。经过身份验证的请求会使用浏览器现有的会话来检索未读邮件的标识符、发件人、主题、时间戳和摘要,然后，它通过 Gmail 的附件查看端点请求每封邮件，获取原始 MIME 内容并解析标头和邮件正文。主题、解码后的文本、发件人详细信息、受害者地址和活动标识符通过 HTTPS POST 请求传输给攻击者。传输失败的消息会进入重试队列，并采用指数退避算法。本地扩展存储会跟踪先前传输的消息，以防止重复窃取。虽然解析器会记录附件文件名，但所分析的实现不会提取附件名称或内容。

持续安装可能会导致受害者重新登录到被入侵的浏览器时邮件暴露；但这并不能证明在有效撤销后可以不间断地检索邮件。

相关IOC

## 样本哈希清单

| SHA-256 哈希 | 描述  |
| --- | --- |
| `2d92fe0b3b918bdbca318879a65bd5a00e63e00b181085afdeed6922c85f90bd` | 雷姆斯的电子邮件拦截模块 |
| `e13e019dae958f20d7a252adf64888ab6e6c427622b67c5bf7ae6ffa4a0e25f3` | 雷姆斯的电子邮件拦截模块 |
| `75e5225cb2fca8b62718648e0c663b9003048a19860ae9f0458f7d904220e693` | 扩展存档 |
