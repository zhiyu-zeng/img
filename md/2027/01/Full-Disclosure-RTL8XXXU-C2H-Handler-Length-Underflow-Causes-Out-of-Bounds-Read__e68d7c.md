---
title: "Full Disclosure: RTL8XXXU C2H Handler Length Underflow Causes Out-of-Bounds Read"
source: https://seclists.org/fulldisclosure/2027/Jan/4
source_host: seclists.org
clip_date: 2027-01-02T23:59:03+08:00
trace_id: cf76a9cf-fb25-4627-b73f-9bc99dca79db
content_hash: 5aaba91aa9deaa633441b932d1c9a5d80d32e20cabce2f00b9656b0b3539b9c4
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
notion_page_id: 44975244-d011-81e1-9437-d128a53591ed
ioc: null
---

## Full Disclosure mailing list archives

## RTL8XXXU C2H Handler Length Underflow Causes Out-of-Bounds Read

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Tue, 29 Dec 2026 23:50:37 -0500  

* * *

```yaml
*Description*

rtl8723bu_handle_c2h() calculates the dump length as skb->len - 2 without
first checking that the skb contains the two-byte C2H header.With a
one-byte skb, the subtraction produces -1 in the handler’s signed int.
Passing that value to print_hex_dump(), whose length parameter is size_t,
converts it to a very large unsigned value. The dump routine then reads
beyond the skb head allocation while formatting the event. KASAN reports
the invalid read in hex_dump_to_buffer().

*Location*

drivers/net/wireless/realtek/rtl8xxxu/core.c:6359-6400

*Vulnerable code*

static void rtl8723bu_handle_c2h(struct rtl8xxxu_priv *priv,

                                 struct sk_buff *skb)

{

        struct rtl8723bu_c2h *c2h = (struct rtl8723bu_c2h *)skb->data;

        int len;



        len = skb->len - 2;

        ...

        default:

                print_hex_dump(KERN_INFO, "C2H content: ",

                               DUMP_PREFIX_NONE, 16, 1,

                               c2h->raw.payload, len, false);


*Output*

[    1.797640] cfg80211: failed to load regulatory.db

[    1.798698] clk: Disabling unused clocks

[    1.798907] PM: genpd: Disabling unused power domains

[    1.799729] KTAP version 1

[    1.799744] 1..1

[    1.802278]     KTAP version 1

[    1.802302]     # Subtest: rtl8xxxu-c2h

[    1.802480]     # module: rtl8xxxu

[    1.802820]     1..1

[    1.805181]  (null): Unhandled C2H event ff seq 00

[    1.805409] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805428] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805438] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805447] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805455] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805463] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805470] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805478] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805485] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805493] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805500] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805508] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805515] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805523] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805531] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805538] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805546] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805553] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805561] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805570] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805578] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805585] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805593] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805600] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805607] C2H content: 00 00 00 00 00 00 01 00 00 00 00 00 00 00 00 00

[    1.805615] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805622] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805630] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805637] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805644] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805651] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805659] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805666] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805673] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805680] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805688] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805695] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805702] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805710] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805717] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805724] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805731] C2H content: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00

[    1.805783]
==================================================================

[    1.805940] BUG: KASAN: slab-out-of-bounds in
hex_dump_to_buffer+0x910/0xa18

[    1.806407] Read of size 1 at addr ffff00000b4d82c0 by task
kunit_try_catch/61

[    1.806481]

[    1.806917] CPU: 0 UID: 0 PID: 61 Comm: kunit_try_catch Tainted: G
N   7.4.0-g204d9a62039b-dirty #10 PREEMPT(full)

[    1.806989] Tainted: [N]=TEST

[    1.807003] Hardware name: linux,dummy-virt (DT)

[    1.807139] Call trace:

[    1.807234]  show_stack+0x1c/0x28 (C)

[    1.807310]  dump_stack_lvl+0x78/0x90

[    1.807357]  print_report+0x118/0x5dc

[    1.807386]  kasan_report+0xd4/0x13c

[    1.807401]  __asan_report_load1_noabort+0x24/0x30

[    1.807417]  hex_dump_to_buffer+0x910/0xa18

[    1.807434]  print_hex_dump+0x154/0x1f8

[    1.807451]  rtl8723bu_handle_c2h+0x178/0x1d8

[    1.807486]  rtl8xxxu_parse_rxdesc24+0x560/0x70c

[    1.807502]  rtl8xxxu_parser_short_c2h+0x2b4/0x3b4

[    1.807519]  kunit_try_run_case+0x144/0x3bc

[    1.807534]  kunit_generic_run_threadfn_adapter+0x84/0xf0

[    1.807550]  kthread+0x374/0x430

[    1.807574]  ret_from_fork+0x10/0x20

[    1.807651]

[    1.807669] Allocated by task 61:

[    1.807738]  kasan_save_stack+0x40/0x68

[    1.807768]  kasan_save_track+0x24/0x50

[    1.807783]  kasan_save_alloc_info+0x44/0x58

[    1.807795]  __kasan_slab_alloc+0x90/0x94

[    1.807809]  kmem_cache_alloc_node_noprof+0x124/0x3c0

[    1.807837]  kmalloc_reserve+0xcc/0x284

[    1.807870]  __alloc_skb+0x154/0x87c

[    1.807882]  rtl8xxxu_parser_short_c2h+0xb8/0x3b4

[    1.807896]  kunit_try_run_case+0x144/0x3bc

[    1.807908]  kunit_generic_run_threadfn_adapter+0x84/0xf0

[    1.807920]  kthread+0x374/0x430

[    1.807934]  ret_from_fork+0x10/0x20

[    1.807957]

[    1.807987] The buggy address belongs to the object at ffff00000b4d8000

[    1.807987]  which belongs to the cache skbuff_small_head of size 704

[    1.808022] The buggy address is located 0 bytes to the right of

[    1.808022]  allocated 704-byte region [ffff00000b4d8000,
ffff00000b4d82c0)

[    1.808036]

[    1.808078] The buggy address belongs to the physical page:

[    1.808324] page: refcount:0 mapcount:0 mapping:0000000000000000
index:0xffff00000b4d9040 pfn:0x4b4d8

[    1.808470] head: order:2 mapcount:0 entire_mapcount:0 nr_pages_mapped:0
pincount:0

[    1.808505] flags:
0x3fffe0000000240(workingset|head|node=0|zone=0|lastcpupid=0x1ffff)

[    1.808672] page_type: f5(slab)

[    1.808733] raw: 03fffe0000000240 ffff00000a423280 fffffdffc0294110
ffff000009ccd710

[    1.808746] raw: ffff00000b4d9040 0000000200130005 00000000f5000000
0000000000000000

[    1.808779] head: 03fffe0000000240 ffff00000a423280 fffffdffc0294110
ffff000009ccd710

[    1.808791] head: ffff00000b4d9040 0000000200130005 00000000f5000000
0000000000000000

[    1.808802] head: 03fffe0000000002 fffffdffc02d3601 00000000ffffffff
00000000ffffffff

[    1.808813] head: ffffffffffffffff 0000000000000000 00000000ffffffff
0000000000000004

[    1.808845] page dumped because: kasan: bad access detected

[    1.808858]

[    1.808868] Memory state around the buggy address:

[    1.808896]  ffff00000b4d8180: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
00 00

[    1.808923]  ffff00000b4d8200: 00 00 00 00 00 00 00 00 00 00 00 00 00 00
00 00

[    1.808940] >ffff00000b4d8280: 00 00 00 00 00 00 00 00 fc fc fc fc fc fc
fc fc

[    1.808958]                                            ^

[    1.808993]  ffff00000b4d8300: fc fc fc fc fc fc fc fc fa fb fb fb fb fb
fb fb

[    1.809003]  ffff00000b4d8380: fb fb fb fb fb fb fb fb fb fb fb fb fb fb
fb fb

[    1.809021]
==================================================================

[    1.837986] Kernel panic - not syncing: KASAN: panic_on_warn set ...

[    1.838305] CPU: 0 UID: 0 PID: 61 Comm: kunit_try_catch Tainted: G
N   7.4.0-g204d9a62039b-dirty #10 PREEMPT(full)

[    1.838421] Tainted: [N]=TEST

[    1.838463] Hardware name: linux,dummy-virt (DT)

[    1.838518] Call trace:

[    1.838557]  show_stack+0x1c/0x28 (C)

[    1.838628]  dump_stack_lvl+0x38/0x90

[    1.838682]  dump_stack+0x20/0x2c

[    1.838730]  vpanic+0x508/0x598

[    1.838793]  do_panic_on_target_cpu+0x0/0x30

[    1.838879]  check_panic_on_warn+0xb0/0xcc

[    1.839050]  end_report.isra.0+0x94/0xa4

[    1.839213]  kasan_report+0xe0/0x13c

[    1.839380]  __asan_report_load1_noabort+0x24/0x30

[    1.839481]  hex_dump_to_buffer+0x910/0xa18

[    1.839665]  print_hex_dump+0x154/0x1f8

[    1.839834]  rtl8723bu_handle_c2h+0x178/0x1d8

[    1.840014]  rtl8xxxu_parse_rxdesc24+0x560/0x70c

[    1.840203]  rtl8xxxu_parser_short_c2h+0x2b4/0x3b4

[    1.840400]  kunit_try_run_case+0x144/0x3bc

[    1.840560]  kunit_generic_run_threadfn_adapter+0x84/0xf0

[    1.840670]  kthread+0x374/0x430

[    1.840836]  ret_from_fork+0x10/0x20

[    1.841390] Kernel Offset: 0x263d7ec00000 from 0xffff800080000000

[    1.841672] PHYS_OFFSET: 0xfff1000040000000

[    1.841874] CPU features: 0x0,00000000,12000040,00200000,0800821b

[    1.842056] Memory Limit: none

[    1.842595] ---[ end Kernel panic - not syncing: KASAN: panic_on_warn
set ... ]---

qemu-system-aarch64: terminating on signal 15 from pid 377488 (timeout)

The panic follows the KASAN warning because panic_on_warn=1 is set. The
timeout terminates QEMU after the kernel panic.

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
