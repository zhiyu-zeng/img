---
title: "Use-After-Rebirth: A Past-Life LPE Bug Class in TCP/IP"
source: https://seclists.org/oss-sec/2026/q4/1056
source_host: seclists.org
clip_date: 2026-12-10T04:16:37+08:00
trace_id: 78d93e66-07d6-4e15-b7dc-08c252fb3036
content_hash: 3d70877fd34b4a34d9730382b8f86b993bd53ce310194ec58486ed0557510623
status: synced
tags:
  - Linux安全
  - 内核
series: null
feed_source: oss-security·漏洞披露
ai_summary: Linux TCP/IP 栈存在“Use-After-Rebirth”漏洞类，socket 在角色或地址族切换后被复用，可被无命名空间本地提权与容器逃逸。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43175244-d011-8101-889c-e30c482818b0
ioc:
  cves:
    - CVE-2026-143204
    - CVE-2026-143466
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Linux TCP/IP 栈存在“Use-After-Rebirth”漏洞类，socket 在角色或地址族切换后被复用，可被无命名空间本地提权与容器逃逸。
> 
> - **核心成因：** 同一 socket 换角色/换地址族后沿用旧状态的指针或队列，形成 UAF 等内存破坏。
> - **CVE-2026-143204：** 监听与已连接角色间复用（`listen()+shutdown()+connect()`、`connect()+connect(AF_UNSPEC)+listen()`），Ubuntu 公开 PoC 利用乱序队列 UAF；修复提交 8cc3aef0cb19 在 socket 出哈希时记录状态并阻断这些转换。
> - **CVE-2026-143466：** `IPV6_ADDRFORM` 将 IPv6 socket 转为 IPv4 后再作监听，子 socket 继承父进程旧 IPv6 状态指针，父释放后子访问即 UAF；修复提交 31c5ea8a3296 直接移除该转换。
> - **影响面：** 无需用户命名空间即可触发，可在 Linux 服务器提权、容器逃逸；CVE-2026-143204 还能让三星 Galaxy S26 Ultra（One UI 9.5 beta）上的 untrusted_app 域获取 root。
> - **兼容代价：** 两个修复都改变 UAPI 行为，依赖上述状态转换或 `IPV6_ADDRFORM` 的应用须重写。

## oss-sec mailing list archives

## Use-After-Rebirth: A Past-Life LPE Bug Class in TCP/IP

* * *

*From*: Hyunwoo Kim <imv4bel () gmail com>  
*Date*: Thu, 10 Dec 2026 02:00:25 +0900  

* * *

```swift
Hi,

The embargo agreed with the linux-distros () vs openwall org
maintainers has expired, so I am posting this report.

Use-After-Rebirth is a class of vulnerabilities in the Linux
kernel's TCP/IP stack that arise when a socket is reused after a
change in role or address family. This report covers
CVE-2026-143204 and CVE-2026-143466.

These vulnerabilities can be triggered without a user namespace
and can be exploited for local privilege escalation on Linux
servers and container escape. CVE-2026-143204 also enabled root
access from the untrusted_app domain on a Samsung Galaxy S26 Ultra
running One UI 9.5 beta.

CVE-2026-143204 concerns TCP socket reuse between listener and
connected roles. The listen() + shutdown() + connect() and
connect() + connect(AF_UNSPEC) + listen() transitions can lead to
multiple memory safety bugs. The public Ubuntu PoC exploits one
such bug, a use-after-free in the out of order queue. Upstream
commit 8cc3aef0cb19 records the socket state when it is unhashed
and blocks these transitions.

CVE-2026-143466 involves IPV6_ADDRFORM converting an IPv6 socket
to IPv4. If the socket is later reused as a listener, a child
inherits a pointer to the parent's old IPv6 state. The child
accesses that state after the parent is freed, causing a
use-after-free. Upstream commit 31c5ea8a3296 removes the
IPV6_ADDRFORM conversion.

Both fixes change UAPI behavior. Applications that rely on these
transitions or on IPV6_ADDRFORM conversion must be rewritten.

For detailed technical information and subsequent updates, please see:
https://github.com/V4bel/UAR


Best regards,
Hyunwoo Kim

```

* * *

### Current thread:

-   **Use-After-Rebirth: A Past-Life LPE Bug Class in TCP/IP** *Hyunwoo Kim (Dec 09)*
