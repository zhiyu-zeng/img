---
title: 【微信】Linux内核惊现潜伏12年高危漏洞：无需认证，远程拿下Root
source: https://mp.weixin.qq.com/s?__biz=MjM5NTc2MDYxMw==&mid=2458624863&idx=2&sn=ebd3d7d8b75c74bda67828f625ffbb42&chksm=b02048d80fde97da9a6e2fac9f0f2e821a274c5d5a2d2da2f023d2acf0251fdde206463041a9
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T00:59:23+08:00
trace_id: 0bf80212-b83e-49b4-be33-a794fd4294d9
content_hash: 75ae24ac8cecef5643550c9d5c72a18f4e9e7bfb34ace1dffc6af827fb6203da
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
notion_page_id: 43075244-d011-8114-9a50-e3bb713ae41d
ioc:
  cves:
    - CVE-2026-99362
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

近日， **Linux 内核 NFS 服务被披露存在一个高危安全漏洞，编号为 CVE-2026-99362，代号 NFS2ROOT，CVSS 评分为 9.8。**

该漏洞可追溯至 2014 年，攻击者在无需身份认证的情况下，通过网络发送特制请求，即可利用漏洞获取目标服务器的 Root 权限。

据 OpenSec 披露，漏洞存在于 Linux 内核内置的 NFS 服务端（nfsd）。攻击需要满足以下条件：系统运行受影响的内核版本、启用了内核 NFS 服务、开放 NFSv4.1 或 NFSv4.2，并且攻击者能够访问 TCP 2049 端口。目标服务器无需直接暴露在互联网中，内网中能够访问该服务的攻击者同样可能发起攻击。

漏洞源于 NFSv4.1 回复缓存处理逻辑。攻击者在未完成身份认证前，可将回复缓存大小设置为零，再发送经过构造的 NFS 请求，诱使内核将 80 字节的回复数据复制到空缓冲区，从而触发堆缓冲区溢出。此次越界写入达 61 字节，其中 40 字节可由攻击者控制。

通过按特定顺序发送正常的 NFS 请求，攻击者还能够破坏内存数据、读取约 3.8 KB 数据、绕过地址空间随机化（ASLR），并在被重新利用的内存区域中放置命令。当连接关闭时，内核会以 Root 权限执行相关命令。OpenSec 已通过实测成功获取 Root 权限。

该漏洞由 2014 年 3 月提交的内核代码变更引入，最早出现在 Linux 3.16，之后持续存在于部分 Linux 发行版及存储设备固件所使用的内核中。

法国国家信息系统安全局（ANSSI）的 Jérémy Jean 于 2026 年 8 月 17 日提交修复方案。OpenSec 则通过其 Antara 系统于 9 月 21 日独立发现该漏洞，并于次日向维护团队提交漏洞利用代码及补丁。相关 CVE 信息和修复代码于 11 月 20 日公布。Linux NFS 服务维护者包括 Chuck Lever 和 Jeff Layton。目前，OpenSec 表示尚未发现该漏洞在实际攻击中被利用的情况。

**修复与缓解建议**

受影响系统应尽快升级至以下修复版本，并重启系统：

使用发行版内核的用户，应以厂商发布的 CVE-2026-99362 安全更新为准，部分发行版可能通过回移补丁修复漏洞，而不改变上述版本号。

暂时无法升级的系统，可限制 TCP 2049 端口的访问，仅允许可信存储网络连接；也可在 /etc/nfs.conf 的 \[nfsd\] 配置段禁用 NFSv4.1 和 NFSv4.2，并重启 NFS 服务。若不需要 NFS 文件共享，可直接停止并禁用相关服务。上述措施不能替代安全补丁，IPv6 访问也需要单独限制。

此外，管理员可通过检查系统日志中的 nfsd4_check_resp_size 警告排查攻击尝试。该日志在每次利用尝试时都会出现，无论攻击是否成功。对于涉及 nfsd4\_\*、svc\_\* 或 call_usermodehelper\* 函数的异常崩溃、内核工作进程启动 Shell，以及同一 IP 短时间内建立大量 NFSv4.1 会话等情况，也应进一步调查。

OpenSec 指出，由于攻击使用正常的 NFS 网络请求，传统网络检测工具可能无法识别。限制网络访问只能降低风险， **彻底修复仍需为所有受影响主机安装安全更新。**
