---
title: "Re: Use-After-Rebirth: A Past-Life LPE Bug Class in TCP/IP"
source: https://seclists.org/oss-sec/2026/q4/1213
source_host: seclists.org
clip_date: 2026-12-16T14:00:24+08:00
trace_id: 098a9bf8-d53f-4659-b61c-40e8abf41ab7
content_hash: 948fb5fa2442872e92c4fde53da8112e74b05af8cf4024b883b90be2c27ca17d
status: synced
tags:
  - 内核
  - 漏洞分析
series: null
feed_source: oss-security·漏洞披露
ai_summary: 针对 CVE-2026-143204 和 CVE-2026-143466 这两个 TCP/IP 本地提权漏洞，作者在 Rocky Linux 10 上共享了一个基于 BPF LSM 的临时缓解工具 uar-guard；它会在危险的 socket 状态转换发生前直接返回 EPERM，但它不是修复，仍需尽快安装官方内核。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8117-a48f-eaa893aeadaa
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
> 针对 CVE-2026-143204 和 CVE-2026-143466 这两个 TCP/IP 本地提权漏洞，作者在 Rocky Linux 10 上共享了一个基于 BPF LSM 的临时缓解工具 uar-guard；它会在危险的 socket 状态转换发生前直接返回 EPERM，但它不是修复，仍需尽快安装官方内核。
> 
> - **拦截的转换：** CVE-2026-143204 覆盖两段路径：先调用 connect()，再调用 connect(AF_UNSPEC)，然后调用 listen()；另一段是先 listen()，再 shutdown()，然后 connect()。CVE-2026-143466 则是在 setsockopt 中传入 SOL_IPV6/IPV6_ADDRFORM。
> - **实现要点：** 用 fentry/tcp_disconnect 配合 BPF_MAP_TYPE_SK_STORAGE，为每个 socket 记录 F_DISCONNECTED、F_LISTENER 等标志；在 lsm/socket_listen、socket_connect、socket_setsockopt 这三个 hook 中，根据这些标志判定是否拒绝调用。
> - **为何在调用前拒绝：** 作者早期版本先执行 syscall，再对调用者发 SIGKILL；这种做法可被绕过：子进程执行完转换后被杀死，父进程仍持有该 socket。现在改为在调用前拒绝，因此危险状态根本不会产生。
> - **root 策略：** 初始 PID namespace 中的 root 只会被记录并上报，不被拒绝，以免破坏包脚本或 root 服务；容器内（自有 PID namespace）的 root 则会被拒绝。sk_storage 会随 socket 释放，不会通过 accept() 继承，因此不残留状态。
> - **限制：** 需启用 LSM 列表中的 bpf 并具备 BTF（Rocky/RHEL 10 默认开启，其他发行版可能需加 lsm=...,bpf）；仅在加载器运行时生效，且启动时存在挂载前的窗口；会像上游修复一样误伤真正使用这些转换或 IPV6_ADDRFORM 的软件，因此建议先以 report-only 模式运行；仅在 Rocky Linux 10.3 / 6.12.0-264.24.1.el10_3 上测试，未针对公开 PoC 验证。

## oss-sec mailing list archives

## Re: Use-After-Rebirth: A Past-Life LPE Bug Class in TCP/IP

* * *

*From*: Mineyuki KIMOTO <tadwgpai () gmail com>  
*Date*: Wed, 16 Dec 2026 13:14:05 +0900  

* * *

```typescript
Hi,

While waiting for fixed RHEL/Rocky/Ubuntu kernels, I am running a small
BPF LSM stopgap for CVE-2026-143204 and CVE-2026-143466 on a few Rocky
Linux 10 hosts that run untrusted code in podman containers. I have not
seen a published mitigation for CVE-2026-143204 (the IPV6_ADDRFORM
filters posted elsewhere cover only CVE-2026-143466), so I am sharing
it in case it helps others. It is not a fix: please install the fixed
kernel as soon as your distribution ships it.

  https://github.com/paijp/uar-guard

What it does

It refuses with EPERM the transitions named in the advisory, which the
upstream fixes also forbid:

  CVE-2026-143204
    connect() + connect(AF_UNSPEC) + listen()  -> listen() refused
    listen() + shutdown() + connect()          -> connect() refused
  CVE-2026-143466
    setsockopt(SOL_IPV6, IPV6_ADDRFORM)        -> refused

The call is refused before it runs, so the dangerous socket state is
never created, even if the socket is shared with another process. (An
earlier bpftrace version of mine that SIGKILLed the caller after the
syscall could be bypassed that way: a forked child does the transition
and dies, the parent keeps the socket.)

Root in the initial PID namespace is never refused, only reported: it
has nothing to gain, and package scripts or root services should not
break on a false hit. Root inside a container (own PID namespace) is
refused.

The core of the BPF program:

  #define F_DISCONNECTED   1
  #define F_LISTENER       2
  #define F_LISTENER_DISC  4
  /* hist: BPF_MAP_TYPE_SK_STORAGE, __u32 flags per socket */

  SEC("fentry/tcp_disconnect")   /* connect(AF_UNSPEC), shutdown() */
  int BPF_PROG(on_disconnect, struct sock *sk, int flags)
  {
      __u32 *h = bpf_sk_storage_get(&hist, sk, 0,
                                    BPF_SK_STORAGE_GET_F_CREATE);
      if (h) {
          if (*h & F_LISTENER)
              *h |= F_LISTENER_DISC;
          *h |= F_DISCONNECTED;
      }
      return 0;
  }

  SEC("lsm/socket_listen")
  int BPF_PROG(on_listen, struct socket *sock, int backlog, int ret)
  {
      __u32 *h;
      if (ret) return ret;
      h = bpf_sk_storage_get(&hist, sock->sk, 0,
                             BPF_SK_STORAGE_GET_F_CREATE);
      if (!h) return 0;
      if ((*h & F_DISCONNECTED) && (ret = hit(143204)))
          return ret;            /* -EPERM unless root on the host */
      *h |= F_LISTENER;
      return 0;
  }

  SEC("lsm/socket_connect")
  int BPF_PROG(on_connect, struct socket *sock, struct sockaddr *a,
               int len, int ret)
  {
      __u32 *h;
      if (ret) return ret;
      h = bpf_sk_storage_get(&hist, sock->sk, 0, 0);
      return (h && (*h & F_LISTENER_DISC)) ? hit(143204) : 0;
  }

  SEC("lsm/socket_setsockopt")
  int BPF_PROG(on_setsockopt, struct socket *sock, int level,
               int optname, int ret)
  {
      if (ret) return ret;
      return (level == 41 && optname == 1) ? hit(143466) : 0;
  }

hit() reports the event through a ring buffer and returns -EPERM in
enforce mode unless the caller is uid 0 in the initial PID namespace
(nsproxy->pid_ns_for_children->ns.inum == 0xEFFFFFFC). sk_storage is
freed with the socket and not inherited by accept(), so no stale state
carries over to a new socket at the same address.

The repository has a libbpf loader, a systemd unit (watch / enforce
modes, mail on hits and when the program cannot load) and a self-test
that runs each transition harmlessly on 127.0.0.1 as nobody, as host
root and as root in a new PID namespace.

Limits

- Needs bpf in the active LSM list (default on RHEL/Rocky 10; others
  may need lsm=...,bpf) and BTF.
- Protects only while the loader runs; root can stop it, and there is
  a window at boot before it attaches.
- Software that really uses these transitions or IPV6_ADDRFORM gets
  EPERM, as with the upstream fixes. Start in report-only mode.
- Tested only on Rocky Linux 10.3, kernel 6.12.0-264.24.1.el10_3. I
  have not tested it against the public PoC itself, only with the
  transitions.

This was developed with the help of an AI assistant (Claude).
Comments and corrections are welcome.

Regards,
paijp

```
