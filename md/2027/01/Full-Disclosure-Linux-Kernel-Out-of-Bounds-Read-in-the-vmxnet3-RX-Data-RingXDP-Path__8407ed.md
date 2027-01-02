---
title: "Full Disclosure: Linux Kernel Out-of-Bounds Read in the vmxnet3 RX Data-Ring\tXDP Path"
source: https://seclists.org/fulldisclosure/2027/Jan/3
source_host: seclists.org
clip_date: 2027-01-02T23:58:50+08:00
trace_id: 58e46431-aad2-40cc-a83a-d40a25f6896b
content_hash: fbfbfaa2dde33fa011404c8efe58889a36904bed810b557715da64d8b73040ce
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
notion_page_id: 44975244-d011-815c-83b2-e3714895ebd6
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel Out-of-Bounds Read in the vmxnet3 RX Data-Ring XDP Path

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Tue, 29 Dec 2026 23:46:48 -0500  

* * *

```haskell
*Affected code*

   - drivers/net/vmxnet3/vmxnet3_drv.c:1729–1740
   - drivers/net/vmxnet3/vmxnet3_xdp.c:335–365

*Description*

When an RX completion uses the VMXNET3 data ring and XDP is enabled,
vmxnet3_rq_rx_complete() passes the completion’s rcd->len to
vmxnet3_process_xdp_small() without validating it against
rq->data_ring.desc_size.

The helper uses that length as the source copy size:

xdp_prepare_buff(&xdp, page_address(page), rq->page_pool->p.offset,

                 len, false);

xdp_buff_clear_frags_flag(&xdp);



/* Must copy the data because it's at dataring. */

memcpy(xdp.data, data, len);

A completion length larger than the selected data-ring entry can make this
copy read beyond that entry. The supplied KUnit test exercises the
RX-completion-to-helper path with rcd->len set to 129 for a 128-byte
descriptor and triggers KASAN’s slab out-of-bounds report.

*Vulnerable caller*

The XDP branch passes rcd->len directly to the helper:

rxDataRingUsed =

        VMXNET3_RX_DATA_RING(adapter, rcd->rqID);

len = rxDataRingUsed ? rcd->len : rbi->len;



if (rxDataRingUsed && vmxnet3_xdp_enabled(adapter)) {

        struct sk_buff *skb_xdp_pass;

        size_t sz;

        int act;



        sz = rcd->rxdIdx * rq->data_ring.desc_size;

        act = vmxnet3_process_xdp_small(adapter, rq,

                                        &rq->data_ring.base[sz],

                                        rcd->len,

                                        &skb_xdp_pass);

The later non-XDP data-ring path checks the same length before copying:

if (rxDataRingUsed && adapter->rxdataring_enabled) {

        size_t sz;



        BUG_ON(rcd->len > rq->data_ring.desc_size);



        ctx->skb = new_skb;

        sz = rcd->rxdIdx * rq->data_ring.desc_size;

        memcpy(new_skb->data,

               &rq->data_ring.base[sz], rcd->len);

}

Because the XDP branch returns before reaching this code, that check does
not protect the XDP copy.

*Evidence*

The test enters through vmxnet3_rq_rx_complete() and reaches
vmxnet3_process_xdp_small(). KASAN reports a 129-byte read beginning 128
bytes into a 256-byte allocation. The read therefore crosses the allocation
boundary into the KASAN redzone.

[    2.021225] BUG: KASAN: slab-out-of-bounds in
vmxnet3_process_xdp_small+0x144/0x2a0

[    2.021320] Read of size 129 at addr ffff00000d4cd280 by task
kunit_try_catch/203

[    2.021348]

[    2.021414] CPU: 0 UID: 0 PID: 203 Comm: kunit_try_catch Tainted: G
D  N   7.4.0-g204d9a62039b-dirty #4 PREEMPT(full)

[    2.021447] Tainted: [D]=DIE, [N]=TEST

[    2.021455] Hardware name: linux,dummy-virt (DT)

[    2.021471] Call trace:

[    2.021486]  show_stack+0x1c/0x28 (C)

[    2.021510]  dump_stack_lvl+0x78/0x90

[    2.021528]  print_report+0x118/0x5dc

[    2.021557]  kasan_report+0xd4/0x13c

[    2.021576]  kasan_check_range+0x104/0x1ac

[    2.021595]  __asan_memcpy+0x40/0x98

[    2.021612]  vmxnet3_process_xdp_small+0x144/0x2a0

[    2.021645]  vmxnet3_rq_rx_complete+0x5f8/0x51cc

[    2.021667]  vmxnet3_production_oversized_data_ring_len+0x8c0/0xd2c

[    2.021685]  kunit_try_run_case+0x144/0x3bc

[    2.021705]  kunit_generic_run_threadfn_adapter+0x84/0xf0

[    2.021725]  kthread+0x374/0x430

[    2.021743]  ret_from_fork+0x10/0x20

[    2.021773]

[    2.021794] Allocated by task 203:

[    2.021943]  kasan_save_stack+0x40/0x68

[    2.022021]  kasan_save_track+0x24/0x50

[    2.022043]  kasan_save_alloc_info+0x44/0x58

[    2.022057]  __kasan_kmalloc+0xbc/0xc0

[    2.022071]  __kmalloc_noprof+0x1a0/0x444

[    2.022087]  kunit_kmalloc_array+0x30/0x7c

[    2.022102]  vmxnet3_production_oversized_data_ring_len+0x5ac/0xd2c

[    2.022117]  kunit_try_run_case+0x144/0x3bc

[    2.022132]  kunit_generic_run_threadfn_adapter+0x84/0xf0

[    2.022157]  kthread+0x374/0x430

[    2.022172]  ret_from_fork+0x10/0x20

[    2.022204]

[    2.022240] The buggy address belongs to the object at ffff00000d4cd200

[    2.022240]  which belongs to the cache kmalloc-256 of size 256

[    2.022283] The buggy address is located 128 bytes inside of

[    2.022283]  allocated 256-byte region [ffff00000d4cd200,
ffff00000d4cd300)

[    2.022300]

[    2.022347] The buggy address belongs to the physical page:

[    2.022627] page: refcount:0 mapcount:0 mapping:0000000000000000
index:0x0 pfn:0x4d4cd

[    2.022779] flags: 0x3fffe0000000000(node=0|zone=0|lastcpupid=0x1ffff)

[    2.022958] page_type: f5(slab)

[    2.023176] raw: 03fffe0000000000 ffff000009801b40 dead000000000100
dead000000000122

[    2.023195] raw: 0000000000000000 0000000000080008 00000000f5000000
0000000000000000

[    2.023241] page dumped because: kasan: bad access detected

[    2.023254]

[    2.023264] Memory state around the buggy address:

[    2.023389]  ffff00000d4cd200: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
00 00

[    2.023419]  ffff00000d4cd280: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
00 00

[    2.023456] >ffff00000d4cd300: fc fc fc fc fc fc fc fc fc fc fc fc fc fc
fc fc

[    2.023476]                    ^

[    2.023512]  ffff00000d4cd380: fc fc fc fc fc fc fc fc fc fc fc fc fc fc
fc fc

[    2.023523]  ffff00000d4cd400: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
00 00

[    2.023548]
==================================================================

[    2.032260] Kernel panic - not syncing: KASAN: panic_on_warn set ...

[    2.033137] Kernel Offset: 0x375963600000 from 0xffff800080000000

[    2.033296] PHYS_OFFSET: 0xfff1000040000000

[    2.033380] CPU features: 0x0,00000000,12000040,00200000,0800821b

[    2.033497] Memory Limit: none

[    2.033872] ---[ end Kernel panic - not syncing: KASAN: panic_on_warn
set ... ]---

qemu-system-aarch64: terminating on signal 15 from pid 337907 (timeout)


Ron Edgerson
Vulnerability Researcher & Exploit Developer

CVE Research | Binary Exploitation | Application & Systems Security
Responsible Disclosure • Proof-of-Concept Development

🌐 https://github.com/ob1sec
🔗 https://www.linkedin.com/in/ronedgerson1
<https://linkedin.com/in/yourhandle>
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
```
