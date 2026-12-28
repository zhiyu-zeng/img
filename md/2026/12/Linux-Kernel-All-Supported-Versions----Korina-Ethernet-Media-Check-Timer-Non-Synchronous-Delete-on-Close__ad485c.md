---
title: Linux Kernel All Supported Versions -- Korina Ethernet Media-Check Timer Non-Synchronous Delete on Close
source: https://seclists.org/fulldisclosure/2026/Dec/81
source_host: seclists.org
clip_date: 2026-12-28T09:45:23+08:00
trace_id: 74ebc428-a80d-4c61-99d0-b96f289d0dc8
content_hash: 4c194ffa8a0689fb138b09c90cfc11b56dd0fee9615193d152e07d08a5e4bb5b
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
notion_page_id: 44475244-d011-8140-9f0b-f0c591127c00
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- Korina Ethernet Media-Check Timer Non-Synchronous Delete on Close

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Fri, 25 Dec 2026 00:35:41 +0000  

* * *

````r
The Linux kernel's -- versions 6.1.0<=6.1.196, 6.6.0<=6.6.166, 6.12.0<=6.12.123, 6.18.0<=6.18.71, 7.3.0<=7.3.11, and 
7.4.0 -- Korina Ethernet driver's `korina_close()` routine deletes its own `media_check_timer` with the asynchronous 
delete primitive (`del_timer()` on 6.1.y/6.6.y/6.12.y, renamed `timer_delete()` in 6.15 and beyond, including 6.18.y, 
7.3.y, and 7.4.y) on its teardown path, immediately followed in the same function by the synchronous 
`cancel_work_sync(&lp->restart_task)` for a sibling work item, demonstrating that the synchronous idiom was known but 
not used for this timer.

Impact
A media-check timer callback (`korina_poll_media()`) already dispatched to the timer softirq when `korina_close()` runs 
may still be executing, or about to execute, when the non-synchronous delete returns.  Since `korina_poll_media()` 
dereferences `lp->phy_dev` and `lp->dev` and re-arms `&lp->media_check_timer` via `mod_timer()`, a concurrent or 
re-armed callback can run against freed `korina_private` / `net_device` memory if the device is unbound or unloaded 
immediately after `korina_close()` completes.  Importantly, Korina is a MIPS-platform embedded Ethernet controller for 
MikroTik RouterBOARD 500 / IDT RC32434 reference hardware (`depends on MIKROTIK_RB532 || COMPILE_TEST` in Kconfig) and 
exploitation requires physical or logical control sufficient to trigger a rapid interface down/up or device-unbind 
cycle on that platform (particularly on Symmetric Multiprocessing (SMP) or preemptible builds).

Examples
Sample Code
`korina_close()` deletes its own `media_check_timer` with the asynchronous primitive, then proceeds to disable 
interrupts, abort in-flight Direct Memory Access (DMA), disable NAPI, synchronously cancel a different work item, free 
the descriptor rings, and release both interrupt lines -- without waiting for an in-flight `korina_poll_media()` 
callback to drain or preventing it from re-arming the timer.

```c
static int korina_close(struct net_device *dev)
{
                struct korina_private *lp = netdev_priv(dev);
                u32 tmp;

                del_timer(&lp->media_check_timer);

                disable_irq(lp->rx_irq);
                disable_irq(lp->tx_irq);
                korina_abort_tx(dev);
                ...
                korina_abort_rx(dev);
                ...
                napi_disable(&lp->napi);
                cancel_work_sync(&lp->restart_task);
                korina_free_ring(dev);
                free_irq(lp->rx_irq, dev);
                free_irq(lp->tx_irq, dev);
                return 0;
}
```
Snippet from `drivers/net/ethernet/korina.c`, where it is identical across all tracked versions other than `del_timer` 
being renamed `timer_delete` -- `cancel_work_sync` sits five lines below the non-synchronous timer delete, in the same 
function, demonstrating the asymmetry is an omission rather than a deliberate choice

Dynamic Testing
Korina is a MIPS-platform driver, which was not available for testing, so the below demonstrates the underlying 
timer-API race that the use-after-free relies on, via the generic kernel property.  To do this, testing called the real 
`timer_setup()`, `mod_timer()`, and `del_timer()`/`timer_delete()` primitives that `korina.c` calls -- giving a timer 
callback a fifty-millisecond busy wait (`mdelay`, valid in softirq context) to widen its in-flight window -- while the 
main thread called the real non-synchronous delete against it, demonstrating the issue.

```text
DEMO_TIMER: del_timer() returned 0 (0 == the timer was not pending because it was already executing/had already fired 
-- del_timer_sync() / timer_delete_sync() is the only primitive that guarantees the callback has fully drained before 
returning)
```
`del_timer()` / `timer_delete()` returning `0` for a timer that has already started running demonstrates the exact 
non-synchronous delete behaviour this race depends on: the primitive does not provide any guarantee that the callback 
has finished executing before the caller proceeds with teardown

Suggested Fix
Replace `del_timer(&lp->media_check_timer)` (`timer_delete(...)` on 6.18.y/7.3.y/7.4.y) with 
`del_timer_sync(&lp->media_check_timer)` (`timer_delete_sync(...)` on 6.18.y/7.3.y/7.4.y) in `korina_close()`, 
mirroring the synchronous idiom the function already applies to `restart_task`, so that any running media-check 
callback drains completely and cannot re-arm the timer during teardown.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
