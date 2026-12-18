---
title: gracecondition
source: https://gracecondition.github.io/posts/dirtywrap/
source_host: gracecondition.github.io
clip_date: 2026-12-19T00:50:53+08:00
trace_id: bd806e74-6ef8-432e-bf42-db8d559edbdc
content_hash: ff00353b6411971125b297d26403a5d8e1a05ed6740b36ece5871abbef777262
status: synced
tags: []
series: null
feed_source: gracecondition·Apple/XNU
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43a75244-d011-81ea-a641-d765997ab5a9
ioc:
  cves:
    - CVE-2026-145930
    - CVE-2026-43503
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> Note: I reported this bug and wrote the PoC below. The fix is upstream and in stable kernels. Run the PoC only in a disposable VM you own: it changes `/etc/passwd` as the running system sees it.

**PoC:** [github.com/gracecondition/CVE-2026-145930-POC](https://github.com/gracecondition/CVE-2026-145930-POC)

## Backstory

Dirty Wrap grew out of my previous bug, **DirtyClone** (CVE-2026-43503, [JFrog write-up](https://research.jfrog.com/post/dissecting-and-exploiting-linux-lpe-variant-dirtyclone-cve-2026-43503)). `SKBFL_SHARED_FRAG` marks socket buffers whose pages are borrowed, often from the page cache, so code has to copy them before writing in place. In DirtyClone, `__pskb_copy_fclone()` dropped the flag when it cloned a packet, which let in-place decryption write into page-cache pages.

I was bored one day, so I asked Mythos to clone the Linux kernel and find variables that behave like `SKBFL_SHARED_FRAG`. It pointed at `sg.curr` in kTLS. I then dug into what kTLS is and what `sg.curr` is for, and that led to this research. All in all, I had a working LPE in two hours, from asking the question to a finished PoC. The reporting is all public on [lore.kernel.org](https://lore.kernel.org/all/?q=%22tls%3A+set+the+copy+cursor+before+cloning+plaintext%22).

## On kTLS

TLS normally runs in userspace, so sending a file over HTTPS means copying it out of the kernel, encrypting it, and copying it back. kTLS moves the encryption into the kernel: after the handshake, the program hands the session keys to the socket, and `sendfile()` and `splice()` can put page-cache pages straight into a TLS record. The point is speed: the file never makes the round trip through userspace.

Each record is an `sk_msg`, a ring of slots:

-   `sg.start` and `sg.end` bound the used slots.
-   `sg.curr` and `sg.copybreak` mark where the next `sendmsg()` copy goes.
-   `sendmsg()` copies into pages kTLS owns. `splice()` adds the caller’s pages by reference.
-   When new data is contiguous with the last slot, `sk_msg_clone()` grows that slot, so `sg.end` does not move.

## The bug

`tls_sw_sendmsg_locked()` copies plaintext into the open record at `sg.curr` and `sg.copybreak`, “as left by whatever last added to the record.” In the words of the fix: “The copy trusts other paths to leave that cursor in the right state, and they have not.”

Splice a file you can only read into a kTLS socket, then `send()`. The copy starts at an unused slot, wraps the ring, and writes from `sg.start`, which is the spliced page: the file’s page cache. The disk copy never changes.

splice() file pages into the record (page-cache pages, by reference) splice path leaves sg.curr = sg.end,copybreak = 0 sk_msg_clone() grows the last element sg.end does not move send(): copy starts at an unused slot cursor wraps the ring to sg.start memcpy lands in the spliced page \= the file's page cache

The cursor is never re-derived before cloning. `tls_clone_plaintext_msg()` hands the record to `sk_msg_clone()` with the cursor wherever the last writer left it:

```c
static int tls_clone_plaintext_msg(struct sock *sk, int required)
{
	/* ... */
	skip = prot->prepend_size + msg_pl->sg.size;

	return sk_msg_clone(sk, msg_pl, msg_en, skip, len);
}
```

**Figure 1.** `tls_clone_plaintext_msg()` before the fix (excerpt). Nothing between computing `skip` and cloning puts `sg.curr` where the copy will append.

The way in is the one Dirty Frag and DirtyClone used: get a read-only file’s page-cache page into a network buffer by reference, then let the kernel write into it in place. What differs is the guard that failed.

|     | Page gets in by | Written in place by | Guard that failed |
| --- | --- | --- | --- |
| Dirty Frag | `vmsplice()` + `splice()` into a UDP socket | ESP decryption | spliced UDP packets were not marked `SKBFL_SHARED_FRAG` |
| DirtyClone | `vmsplice()` + `splice()` into a UDP socket, then an iptables `TEE` rule clones the packet | ESP decryption | `__pskb_copy_fclone()` dropped the flag on the clone |
| Dirty Wrap | `splice()` into a kTLS socket | kTLS’s `sendmsg()` copy | `sg.curr` was left on the spliced page |

## Exploitation flow

`tls_init()` only checks that the socket is established, and `do_tls_setsockopt_conf()` installs `TLS_TX` keys with no capability check. The kernel needs `CONFIG_TLS` and a loadable `tls` module.

My PoC rewrites the `root` line of `/etc/passwd` in the page cache. It needs an unprivileged user, `/bin/su`, and `root` as the first line of `/etc/passwd`:

1.  **Open the target read-only.** Open `/etc/passwd` and check that it starts with `root:`.
2.  **Make a kTLS socket.** Build a loopback TCP pair and turn on kTLS TX: `TCP_ULP "tls"`, then `TLS_TX` with TLS 1.2 and AES-GCM-128.
3.  **Splice twice into one open record.** Splice the first `first` bytes of `/etc/passwd` through a pipe into the TLS socket with `SPLICE_F_MORE`, which leaves the record open. Then splice 16 bytes from a second TCP socket into the same record.
4.  **Copy.** `send(..., MSG_MORE)` the replacement line. It lands at offset 0 of the cached `/etc/passwd` page. The PoC retries `first` = 64, 80, 96 and 112 until it hits.
5.  **Log in.** `su root` with password `pwned`.

no hit: next split first = 64, 80, 96, 112 open /etc/passwd O_RDONLY loopback TCP pair TCP_ULP tls + TLS_TX splice passwd page into the record SPLICE_F_MORE: record stays open splice 16 bytes from a second socket into the same record send(MSG_MORE) the new root line copy wraps the ring to sg.start \= the spliced passwd page root line rewritten in the page cache (disk untouched) su root, password pwned uid=0(root)

The replacement line is 57 bytes, the md5-crypt of `pwned` with salt `ab`:

```fallback
root:$1$ab$3T0v9BxL929aJ8ZHwU9A2/:0:0:root:/root:/bin/sh
```

The PoC runs `su` before and after the write:

```fallback
[before] /etc/passwd[0:72]: root:x:0:0:root:/root:/bin/bash|...
[*] su root BEFORE poison (expect auth failure):
su: Authentication failure
[after ] /etc/passwd[0:72]: root:$1$ab$3T0v9BxL929aJ8ZHwU9A2/:0:0:root:/root:/bin/sh|...
[+] /etc/passwd root hash poisoned (merge hit at first=64)
[*] su root AFTER poison, password "pwned" (expect root):
---
uid=0(root) gid=0(root) groups=0(root)
ROOTPROOF
```

The write also clobbers the start of the next lines, usually `daemon` and `bin`. It exists only in the page cache: `echo 3 > /proc/sys/vm/drop_caches` as root, or a reboot, restores the file.

## The fix upstream shipped

Mainline `80a141905909` (“tls: set the copy cursor before cloning plaintext”), in 7.4-rc6. Before cloning, it puts the cursor “on the last element with copybreak at its length, or at sg.start when the record is empty, as sk_msg_reset_curr() does”:

```c
static int tls_clone_plaintext_msg(struct sock *sk, int required)
{
	/* ... */
	skip = prot->prepend_size + msg_pl->sg.size;

	if (msg_pl->sg.size) {
		u32 i = msg_pl->sg.end;

		sk_msg_iter_var_prev(i);
		msg_pl->sg.curr = i;
		msg_pl->sg.copybreak = msg_pl->sg.data[i].length;
	} else {
		msg_pl->sg.curr = msg_pl->sg.start;
		msg_pl->sg.copybreak = 0;
	}

	return sk_msg_clone(sk, msg_pl, msg_en, skip, len);
}
```

**Figure 2.** The fix in `tls_clone_plaintext_msg()`: the copy cursor is set where the copy appends, whatever the last writer left.

| Kernel line | Fixed in | Debian |
| --- | --- | --- |
| mainline | 7.4-rc6 |     |
| 7.3 | 7.3.9 | forky/sid 7.3.9-1 |
| 6.18 | 6.18.68 |     |
| 6.12 | 6.12.122 | trixie 6.12.122-1 |
| 6.6 | 6.6.165 |     |
| 6.1 | 6.1.195 | bookworm 6.1.195-1 |

At the time of writing, Red Hat lists no fixed errata.

## If you cannot patch yet

-   **Block the module.** Red Hat’s mitigation is `install tls /bin/true` and `blacklist tls` in `/etc/modprobe.d/`, then a reboot if `tls` is already loaded. This breaks kTLS users; userspace TLS such as OpenSSL is unaffected.
-   **Don’t trust disk hashes.** The bytes change only in memory, so file-integrity tools that read the disk see nothing. Check what the running system sees, and drop caches or reboot after patching.

## Collisions

I reported this bug on November 19. However, Kyle Zeng had already reported it independently and posted the first public patch on October 30. After my report, Juan Agustin Niccolini found it and wrote the fix that landed, on November 23.

2018 · v4.20 · d829e9c4112b sk_msg conversion, cursor not moved c5a595000e26 partial fix Oct 30, 2026 · first public patch (Kyle Zeng) Nov 19 · my report Nov 23 · fix written by Juan Agustin Niccolini:set the cursor before cloning fix in 7.4-rc6 fix in stable kernels Dec 16 · CVE-2026-145930 published

* * *

*Sources: [Dirty Frag](https://github.com/V4bel/dirtyfrag); [DirtyClone on JFrog Security Research](https://research.jfrog.com/post/dissecting-and-exploiting-linux-lpe-variant-dirtyclone-cve-2026-43503); the upstream fix, [`80a141905909`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=80a141905909ae1f46938180e7fb8c7291363c9a); the [Debian tracker](https://security-tracker.debian.org/tracker/CVE-2026-145930); the [CVE record on OpenCVE](https://app.opencve.io/cve/CVE-2026-145930); [Red Hat](https://access.redhat.com/security/cve/cve-2026-145930).*
