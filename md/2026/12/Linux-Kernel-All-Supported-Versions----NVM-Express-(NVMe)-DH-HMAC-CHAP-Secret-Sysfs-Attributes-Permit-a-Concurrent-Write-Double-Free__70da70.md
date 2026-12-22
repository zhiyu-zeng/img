---
title: Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Secret Sysfs Attributes Permit a Concurrent-Write Double Free
source: https://seclists.org/fulldisclosure/2026/Dec/57
source_host: seclists.org
clip_date: 2026-12-22T16:07:05+08:00
trace_id: cb1f4cfd-3345-47a8-8378-01a0f72d3212
content_hash: 7a0136bdf07a34f654f2789de23dfcb6fcb0fd7b7ab2c9b623ef7f09e953eb4a
status: synced
tags: []
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-8188-bfc1-d762ac429f53
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Secret Sysfs Attributes Permit a Concurrent-Write Double Free

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Tue, 22 Dec 2026 03:19:12 +0000  

* * *

````rust
The Linux Kernel's -- versions <=7.3.10, <=6.18.69, <=6.12.123, <=6.6.166, <=6.1.196 -- NVM Express (NVMe) sysfs 
attribute handlers for the host- and controller-side Diffie-Hellman Hash-based Message Authentication Code Challenge 
Handshake Authentication Protocol (DH-HMAC-CHAP) authentication secrets read, free, and reassign the stored secret 
pointer without holding a lock, while the kernel's sysfs/kernfs layer does not, itself, serialise concurrent writes to 
the same attribute made through distinct open file descriptions.

Impact
Two local, privileged -- the attribute is admin-write-only on every tracked version, so this requires `CAP_SYS_ADMIN` 
or equivalent -- processes writing to the same controller's `dhchap_secret`/`dhchap_ctrl_secret` sysfs attribute at the 
same time, through two distinct open file descriptions (ordinary concurrent shell `echo` redirections satisfy this), 
can race the free-and-reassign sequence and cause the kernel to free the same heap object twice, corrupting the SLUB 
allocator's freelist on a production (non-KASAN) kernel or to read a freed object through the paired show handler.  The 
operation requires administrative privilege already, so this is a privilege-escalation-adjacent local Denial-of-Service 
/ memory-corruption primitive for an already-privileged user or a compromised management agent, not a remote or 
unprivileged attack surface.  The real double-free and the real use-after-free read were each independently captured 
against the actual kernel function running its real code path and real allocator, on all five currently tracked 
versions.

Examples
Sample Code
The secret pointer is read, freed, and reassigned without holding a lock, while the paired show handler also 
dereferences the same pointer without a lock.  `ctrl->dhchap_auth_mutex` is taken a few lines further down, but only 
around the unrelated `ctrl->host_key` swap, never around `opts->dhchap_secret` itself -- an important asymmetry.

Importantly, while the `dhchap_secret_store()` and `dhchap_secret_show()` methods and gated `DEVICE_ATTR_ADMIN_RW` are 
named the same on every one of versions in question (6.1.196, 6.6.166, 6.12.123, 6.18.69, and 7.3.10) -- they are 
identically named and leveraged the same permission mode across all five -- v6.1.196 does so inside of 
`drivers/nvme/host/core.c`, lines 3873-3905 for `dhchap_secret_store`, rather than a separate `sysfs.c`, the way that 
the others do (because said version lacks said file).  Ultimately, for the purposes of this write-up, the code is 
identical across the versions, even if not in the same file.

```c
static ssize_t dhchap_secret_store(struct device *dev,
                                struct device_attribute *attr, const char *buf, size_t count)
{
                struct nvme_ctrl *ctrl = dev_get_drvdata(dev);
                struct nvmf_ctrl_options *opts = ctrl->opts;
                char *dhchap_secret;
                /* ... */
                dhchap_secret = kzalloc(count + 1, GFP_KERNEL);
                /* ... */
                memcpy(dhchap_secret, buf, count);
                nvme_auth_stop(ctrl);
                if (strcmp(dhchap_secret, opts->dhchap_secret)) {
                                /* ... */
                                kfree(opts->dhchap_secret);
                                opts->dhchap_secret = dhchap_secret;
                                host_key = ctrl->host_key;
                                mutex_lock(&ctrl->dhchap_auth_mutex);   /* protects host_key only */
                                ctrl->host_key = key;
                                mutex_unlock(&ctrl->dhchap_auth_mutex);
                                nvme_auth_free_key(host_key);
                } else
                                kfree(dhchap_secret);
                /* ... */
}

static ssize_t dhchap_secret_show(struct device *dev,
                                struct device_attribute *attr, char *buf)
{
                struct nvme_ctrl *ctrl = dev_get_drvdata(dev);
                struct nvmf_ctrl_options *opts = ctrl->opts;

                if (!opts->dhchap_secret)
                                return sysfs_emit(buf, "none\n");
                return sysfs_emit(buf, "%s\n", opts->dhchap_secret);
}
```
Code snippet from `drivers/nvme/host/sysfs.c`, verified directly on all five tracked versions

Dynamic Reproduction
Deterministic Fault-Injection Oracle -- Direct Reproduction
Initially, while the code was obviously vulnerable, attempts at triggering and exploiting the issue failed because of a 
probabilistic/scheduling-luck race.  It is important to remember that the DH-HMAC-CHAP secret parser 
(`drivers/nvme/common/auth.c`) rejects any value that is not `DHHC-1:<hash id>:<base64 of the raw secret plus a 
trailing little-endian CRC32>:`, so, to pass through the gate and hit the code in question, you have to both win the 
race and pass that check before `nvme_auth_generate_key()` will ever run and enter the necessary branch containing 
`kfree(opts->dhchap_secret)`.

The following is from a direct run via a deterministic fault-injection oracle with two correctly formatted secrets and 
a one-line, logic-preserving rendezvous -- a kernel completion, not a busy-spin -- that was inserted immediately after 
the real `nvme_auth_generate_key()` call so that both callers reliably reach the free-and-reassign sequence together 
instead of relying on scheduling luck.  This caused the real function to crash on the very next run.  The rendezvous 
instrumentation and the two-thread harness that called the real, kprobe-resolved `dhchap_secret_store()` are the only 
non-stock elements -- everything shown from the `BUG:` line onward is the unmodified kernel function running on its 
real code path and real allocator.  The kernel continued running after this report only because the test boot used 
`kasan_multi_shot=1`, but a default KASAN configuration would stop at the first report and a non-KASAN production 
kernel would not detect the redundant free at all, letting it corrupt the SLUB freelist.

```text
DHCHAP_RACE: pid=83 turn=1 about_to_free=ff11000004d6a800 new_secret=ff11000004d6a900
DHCHAP_RACE: pid=84 turn=2 about_to_free=ff11000004d6a800 new_secret=ff110000055e8600
==================================================================
BUG: KASAN: double-free in dhchap_secret_store+0x335/0x5f0
Free of addr ff11000004d6a800 by task nvme_sysfs_race/83

Allocated by task 82:
kstrdup+0x32/0x60
race_init+0x1de/0xff0 [trig]

Freed by task 84:
kfree+0x111/0x400
dhchap_secret_store+0x335/0x5f0
racer_thread+0xcc/0x170 [trig]

The buggy address belongs to the object at ff11000004d6a800
which belongs to the cache kmalloc-64 of size 64
==================================================================
...
unreferenced object 0xff11000004d6a900 (size 64):
  comm "nvme_sysfs_race", pid 83
  hex dump (first 32 bytes):
    44 48 48 43 2d 31 3a 30 30 3a 71 71 71 71 71 71  DHHC-1:00:qqqqqq
    71 71 71 71 71 71 71 71 71 71 71 71 71 71 71 71  qqqqqqqqqqqqqqqq
```
Serial console capture from a Quick Emulator (QEMU) boot under KASAN and `kmemleak`, showing both the confirmed 
double-free (the object allocated at module init, `ff11000004d6a800`, freed twice -- once by each racing thread) and, 
separately, `kmemleak`'s confirmation that the other racing thread's own newly-allocated secret buffer 
(`ff11000004d6a900`, still holding its plaintext `DHHC-1:00:qqqq...` secret) was never freed nor installed, silently 
dropped by the same race

The Paired Show Handler's Use-After-Free, Confirmed Independently
Following the above, a second probe was constructed that forced the show handler to read the pointer in the one-line 
gap between the free and the reassignment by calling the real `dhchap_secret_show()` synchronously from inside that 
gap.  Importantly, `sysfs_emit()` asserts that the destination buffer is page-aligned, so you must use a real, 
page-aligned buffer (`get_zeroed_page(GFP_KERNEL)`, matching what the `sysfs` core, itself, always supplies).

```text
DHCHAP_RACE: pid=84 turn=1 about_to_free=ff110000044e0a00 new_secret=ff110000044e0b00
DHCHAP_RACE: pid=85 turn=2 about_to_free=ff110000044e0a00 new_secret=ff110000044f6480
==================================================================
BUG: KASAN: double-free in dhchap_secret_store+0x327/0x5b0
Free of addr ff110000044e0a00 by task nvme_sysfs_race/84
...
==================================================================
BUG: KASAN: slab-use-after-free in string+0x2a0/0x320
Read of size 1 at addr ff110000044e0a00 by task nvme_sysfs_race/85
...
vsnprintf+0x7c9/0x1600
vscnprintf+0x12/0x30
sysfs_emit+0xbf/0x120
```
Serial console capture from the same run and the same raced object (`ff110000044e0a00`) as the double-free immediately 
above it: the confirmed double-free fires first and, because the test boot used `kasan_multi_shot=1`, the probe's call 
into the real show handler then dereferences that same already-freed object through the real 
`vsnprintf()`/`sysfs_emit()` path, producing a second, independent KASAN report

```text
BUG: KASAN: double-free in dhchap_secret_store+0x247/0x460   (v6.12.123)
BUG: KASAN: double-free in dhchap_secret_store+0x1d6/0x390   (v6.18.69, first attempt, no rendezvous instrumentation 
needed)
BUG: KASAN: double-free in dhchap_secret_store+0x245/0x460   (v7.3.10)
```
Serial console captures from three separate Quick Emulator (QEMU) boots -- 6.1.196 and 6.6.166 are left as trivial 
exercises for the reader -- each showing a genuine `BUG: KASAN: double-free` attributed to the real 
`dhchap_secret_store()`

Suggested Fix
Both the store and show handlers for `dhchap_secret` and `dhchap_ctrl_secret` must serialise access to the secret 
pointer under a single lock, such that no reader or writer can observe a value that a concurrent writer is in the 
process of freeing.

More specifically, in `drivers/nvme/host/sysfs.c`, add a dedicated mutex to `struct nvmf_ctrl_options` (or reuse 
`ctrl->dhchap_auth_mutex`, widening its scope) guarding `opts->dhchap_secret` and `opts->dhchap_ctrl_secret`.  It 
should protect the entire read-compare-free-reassign sequence in both `_store()` functions and the read in both 
`_show()` functions.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````

* * *

### Current thread:

-   [Linux Kernel All Supported Versions -- NVM Express (NVMe) Fibre Channel Host Controller Initialisation Error Path Operates on an Already-Freed Remote Port Reference](https://seclists.org/fulldisclosure/2026/Dec/56) *Daniel Owens via Fulldisclosure (Dec 21)*
    -   **Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Secret Sysfs Attributes Permit a Concurrent-Write Double Free** *Daniel Owens via Fulldisclosure (Dec 21)*
        -   [Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Authentication Accepts an Unvalidated Controller-Supplied Diffie-Hellman Public Value](https://seclists.org/fulldisclosure/2026/Dec/58) *Daniel Owens via Fulldisclosure (Dec 21)*
