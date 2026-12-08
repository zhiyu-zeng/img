---
title: 【微信】AI 攻击工具开始长期潜伏？NVISO 揭示 ARTEX 与 ZQAgent 后门
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247485972&idx=1&sn=ec287220df77760ba7c3d5263ba96939&chksm=c56e657a2238c490c894914ef2cd0d125ee2c565cf718061648ed5776581598bbfb260ea0ba7
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:31:28+08:00
trace_id: cec3efda-d9d8-43f8-a7a3-3d08f90affb9
content_hash: 33bd50bb4ca2e5b674067f59a5c2a96c78845176531b197ad3921a34f41543d4
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-8151-9498-f15d5c2f81cd
ioc:
  cves: []
  cwes: []
  hashes:
    - 0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f
    - a49f43d0ae373cb35df2cb7a5542bc58234764dad15a628d28a5c67fc6834357
  domains:
    - bloonspace.com
  tools: []
  techniques: []
---

原文标题： ARTEX leads to persistent ZQAgent backdoor

过去几个月里，NVISO 处置了越来越多借助 ARTEX 这类攻击方大语言模型（LLM）工具发起的入侵事件。多家业内同行也\[证实了\] https://cloud.google.com/blog/topics/threat-intelligence/artex-and-friends-enter-agentic-offensive-frameworks \[1\] 这类活动的增长，其中由 LLM 驱动的工具在漏洞利用和凭据滥用方面表现尤为突出。迄今为止，LLM 驱动的入侵大多保持着相对固定的攻击链，通常只要隔离其初始访问入口，再大规模吊销已泄露和已暂存的凭据，就能实现遏制。

再加上 LLM 带来的速度和噪音，这类入侵往往给人一种"快打快抢"的感觉，很少能留下超出已收集、已暂存凭据之外的长期立足点。然而，在最近的一次事件响应工作中， **NVISO 观察到 ARTEX 部署了 ZQAgent——一款新型后门，为操作者提供了在目标环境中长期驻留的能力。由 LLM 驱动的工具使用持久化后门，偏离了它们目前"自主作业"的特征，我们认为这更可能是操作者专门下达的指令所致。**

在传统后门部署行动中，LLM 的使用目前仍\[十分少见\] https://www.crowdstrike.com/en-us/blog/vapor-panda-uses-artex-to-scale-global-campaign/ \[2\]；但我们看不出有什么理由，LLM 的使用不会在不久的将来蔓延到这些历史上更"常规"的行动中。

ZQAgent 这个名字来自 ARTEX 留下的痕迹，它是一款新型隐蔽后门，为攻击者提供了各类常见能力，例如任意代码执行、文件系统操作、网络隧道等。NVISO 在比利时观察到了 ZQAgent 的部署，最初位于 `/tmp/zqa/systemd-timesyncd` ；\[类似样本\] https://www.virustotal.com/gui/file/0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f \[3\],\[4\] 则来自中国台湾地区。在事件响应过程中，NVISO 确认所有已知样本都配置为使用 `37.122.150[.]15` 和 `bloonspace[.]com` 作为命令与控制（C2）服务器；我们目前将该基础设施关联到 FOG0003。

根据 Team Cymru 提供的网络情报，研究人员推测 FOG0003 可能还曾在亚洲地区使用 ZQAgent，相关活动可能涉及部分政府机构及人权组织。上述信息属于网络威胁情报分析，具体受影响范围仍有待进一步确认。

为阻碍检测，ZQAgent 会把自身在内存中迁移到一个临时的匿名文件，因此在进程列表中显示为文件名 `/memfd:a (deleted)` ，这一点在前文提到的公开样本中也能看到。

ZQAgent 分配的临时匿名文件。

ZQAgent 的公开样本，显示为 "memfd:a (deleted)"。

把自身复制到临时匿名文件之后，后门会以一个独立进程（detached process）的形式重新启动，并伪装成 \[`dbus-daemon` 工具\] https://linux.die.net/man/1/dbus-daemon \[5\]。

经过命令行伪装，ZQAgent 呈现出下面这个伪造的进程，并且不再与原可执行文件存在关联。

`/usr/bin/dbus-daemon --session --address=systemd: --nofork --nopidfile --systemd-activation --syslog-only   `

其他运行时规避策略还包括：对配置项进行动态加密，只在需要评估时才临时解密；以及使用多层网络加密（例如 ChaCha20 的若干变体）。

ZQAgent 为操作者提供了种类繁多的能力。下面这些操作码（operation code）构成了 ZQAgent 的绝大部分功能。

ZQAgent 的操作码及对应能力。

ZQAgent 的持久化分为两部分，同时利用系统服务和 cron 定时任务，并且对所有暂存产物都做了时间戳篡改（time-stomping）。启用持久化后，ZQAgent 会把自身以攻击者指定的文件名复制到下列任一位置：

• 若为其他用户，复制到 `$HOME/.local/share/%s`

随后 ZQAgent 会创建关联的服务，并在 `ExecStart` 语句中引用上述暂存的二进制文件。服务定义会暂存到下列任一位置：

• 若为其他用户，为 `$HOME/.config/systemd/user/%s.service`

• 若未定义 `HOME` 环境变量，则为 `/tmp/.config/systemd/user/%s.service`

`systemctl [--user] daemon-reload   systemctl [--user] enable %s.service   `

当不是以 `root` 运行时，ZQAgent 还会调用 \[`loginctl enable-linger`\] https://man7.org/linux/man-pages/man1/loginctl.1.html \[6\]，确保自己能在普通用户会话结束后继续存活。

`SHELL=/bin/sh   PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin   @reboot root %s >/dev/null 2>&1   `

过去几个月里，NVISO 处置了多起由 LLM 驱动的入侵。像 ARTEX 这类工具造成的失陷，往往呈现出较为固定的攻击路径：初始访问通常通过漏洞利用或凭据泄露实现，剩余的攻击路径则是对配置错误以及残留凭据的快速滥用。虽然 LLM 确实会部署一些自制产物，但这些产物通常是为了降低横向移动的复杂度（例如内部 Web shell、SSH 凭据等）。这类相对常见的攻击路径，通常只要隔离初始访问入口就能遏制，从而给响应人员留出足够时间吊销已泄露或已暂存的凭据、清理残留产物。

**然而，最近观察到 LLM 驱动的入侵中出现了新型后门的部署，这让人对这些 LLM 攻击路径的演化感到担忧。像勒索软件或间谍活动这类传统的网络行动，将会从这种做法中获得巨大收益；我们认为没有理由 LLM 的使用不会蔓延到这些行动中去。**

迄今为止，勒索软件对人类操作者而言仍是一项耗时的活动，而这又因为初始访问缓慢、提权和横向移动复杂而雪上加霜。这些耗时环节往往对成熟组织有利，为它们留出了足够的遏制和根除威胁的时间。就间谍活动而言，过去要识别并攻陷专用设备需要投入大量精力。但最近的趋势表明，LLM 有可能把\[从入侵到勒索的时间（time-to-ransom）从数小时\] https://www.huntress.com/cybersecurity-101/topic/time-to-ransom \[8\] 压缩到几分钟，而间谍行动则有望覆盖更广的攻击面。

过去几个月里，LLM 已经改变了攻防成本分摊的平衡，而许多组织尚未做出反应。这些新的、高性价比的攻击者能力，要求组织必须激进地强化自身防护态势。最值得注意的是， **组织需要大幅加固其边界（例如加强分段隔离、强制实施资产安全遥测、部署外部攻击面管理（EASM）等），并大幅缩短响应时间。** 历史上不太受待见的方案，比如自动化资产隔离，如今随着攻击者的速度超越人类反应速度，又重新回到了考虑范围之内。

`rule FOG0003_ZQAgent_backdoor : FOG0003 ZQAgent TA0011 T1071 T1071_001 {       meta:           author      = "Maxime THIEBAUT (NVISO)"           description = "Detects strings unique to the ZQAgent backdoor"           url         = "https://blog.nviso.eu/2026/11/23/artex-fog0003-zqagent-backdoor/"           sha256      = "0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f"           sha256      = "a49f43d0ae373cb35df2cb7a5542bc58234764dad15a628d28a5c67fc6834357"           created     = "2026-11-15"              strings:           $persist_unknown    = "unknown subcommand (1=install 2=remove 3=check)"           $persist_ok_root    = "autostart installed (cron): %s -> %s (runs at boot, not started now)"           $persist_invalid    = "invalid name (allowed: [A-Za-z0-9_.@-], without .service suffix)"           $persist_remove     = "autostart removed: %s (unit %s, binary %s, cron %s)"           $cnc_header         = "%s %s HTTP/1.1\r\n%sUser-Agent: %s\r\nAccept: */*\r\nConnection: close\r\n%.*sContent-Length: %lu\r\n\r\n"           $process_spoof      = "\x00/usr/bin/dbus-daemon\x00--session\x00--address=systemd:\x00--nofork\x00--nopidfile\x00--systemd-activation\x00--syslog-only\x00\x00"           $override           = "\x00AX_SELF_PATH\x00"           $template_user      = "[Unit]\nDescription=Device event journal daemon\nAfter=default.target\n\n[Service]\nType=simple\nExecStart=%s"           $template_root      = "[Unit]\nDescription=Device event journal daemon\nAfter=multi-user.target\n\n[Service]\nType=simple\nExecStart=%s"           $cron               = "SHELL=/bin/sh\nPATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin\n@reboot root %s >/dev/null 2>&1\n"              condition:           filesize < 10MB and uint32(0) == 0x464c457f and any of them   }      rule FOG0003_ZQAgent_persistence_service : FOG0003 ZQAgent TA0003 T1543 T1543_002 {       meta:           author      = "Maxime THIEBAUT (NVISO)"           description = "Detects the ZQAgent backdoor's persistence service"           url         = "https://blog.nviso.eu/2026/11/23/artex-fog0003-zqagent-backdoor/"           sha256      = "0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f"           sha256      = "a49f43d0ae373cb35df2cb7a5542bc58234764dad15a628d28a5c67fc6834357"           created     = "2026-11-14"              strings:           $head_user  = "[Unit]\nDescription=Device event journal daemon\nAfter=default.target\n\n[Service]\nType=simple\nExecStart="           $head_root  = "[Unit]\nDescription=Device event journal daemon\nAfter=multi-user.target\n\n[Service]\nType=simple\nExecStart="           $tail       = "\nRestart=always\nRestartSec=30\nStandardOutput=null\nStandardError=null\n\n[Install]\nWantedBy=default.target\n"              condition:           filesize < 5KB and any of ($head_*) at 0 and $tail   }      rule FOG0003_ZQAgent_persistence_cron_root : FOG0003 ZQAgent TA0003 T1053 T1053_003 {       meta:           author      = "Maxime THIEBAUT (NVISO)"           description = "Detects the ZQAgent backdoor's persistence cron job"           url         = "https://blog.nviso.eu/2026/11/23/artex-fog0003-zqagent-backdoor/"           sha256      = "0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f"           sha256      = "a49f43d0ae373cb35df2cb7a5542bc58234764dad15a628d28a5c67fc6834357"           created     = "2026-11-14"              strings:           $head = "SHELL=/bin/sh\nPATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin\n@reboot root "           $tail = " >/dev/null 2>&1\n"              condition:           filesize < 5KB and $head at 0 and $tail   }   `

1\. \[https://cloud.google.com/blog/topics/threat-intelligence/artex-and-friends-enter-agentic-offensive-frameworks\] https://cloud.google.com/blog/topics/threat-intelligence/artex-and-friends-enter-agentic-offensive-frameworks

2\. \[https://www.crowdstrike.com/en-us/blog/vapor-panda-uses-artex-to-scale-global-campaign/\] https://www.crowdstrike.com/en-us/blog/vapor-panda-uses-artex-to-scale-global-campaign/

3\. \[https://www.virustotal.com/gui/file/0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f\] https://www.virustotal.com/gui/file/0319739869e1aadb2d598152a0290215c057c8364257f3a84a42164cf863019f

4\. \[https://www.virustotal.com/gui/file/a49f43d0ae373cb35df2cb7a5542bc58234764dad15a628d28a5c67fc6834357\] https://www.virustotal.com/gui/file/a49f43d0ae373cb35df2cb7a5542bc58234764dad15a628d28a5c67fc6834357

5\. \[https://linux.die.net/man/1/dbus-daemon\] https://linux.die.net/man/1/dbus-daemon

6\. \[https://man7.org/linux/man-pages/man1/loginctl.1.html\] https://man7.org/linux/man-pages/man1/loginctl.1.html

7\. \[https://man7.org/linux/man-pages/man5/crontab.5.html\] https://man7.org/linux/man-pages/man5/crontab.5.html

8\. \[https://www.huntress.com/cybersecurity-101/topic/time-to-ransom\] https://www.huntress.com/cybersecurity-101/topic/time-to-ransom

**如果你对网络安全、红队攻防技术充满热情，渴望学习更多实战技巧，例如渗透测试、自动化脚本编写、免杀技术等， 欢迎关注我的公众号**

**在这里，我会持续分享更多高质量的技术文章，与你一同探索网络安全的奥秘，提升实战技能！ 让我们一起在队攻防的道路上，不断精进，突破边界！**
