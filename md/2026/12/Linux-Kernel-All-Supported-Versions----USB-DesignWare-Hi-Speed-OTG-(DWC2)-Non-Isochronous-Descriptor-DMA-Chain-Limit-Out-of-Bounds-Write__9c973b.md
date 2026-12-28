---
title: Linux Kernel All Supported Versions -- USB DesignWare Hi-Speed OTG (DWC2) Non-Isochronous Descriptor-DMA Chain-Limit Out-of-Bounds Write
source: https://seclists.org/fulldisclosure/2026/Dec/85
source_host: seclists.org
clip_date: 2026-12-28T09:46:33+08:00
trace_id: 289e5fc6-d46f-4c3e-9e1b-4e78ed60b419
content_hash: 3dcf4177e93320120ffea80884ebdc832bb0d47826b50018d2f41a2e6b778733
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
notion_page_id: 44475244-d011-81d0-83af-fd92ebd1ad1a
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- USB DesignWare Hi-Speed OTG (DWC2) Non-Isochronous Descriptor-DMA Chain-Limit Out-of-Bounds Write

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Sun, 27 Dec 2026 23:50:20 +0000  

* * *

````swift
The Linux kernel -- versions 6.1.0<=6.1.196, 6.6.0<=6.6.166, 6.12.0<=6.12.123, 6.18.0<=6.18.71, 7.3.0<=7.3.11, and 
7.4.0 -- Universal Serial Bus (USB) DesignWare Hi-Speed OTG (DWC2) gadget (peripheral-mode) driver computes how much 
data a single, non-isochronous Descriptor Direct Memory Access (DDMA) transfer may carry on a sixty-four-entry 
descriptor chain via two distinct methodologies that disagree, allowing an out-of-bounds write.

Impact
A USB gadget function driver -- or an out-of-tree/vendor gadget function -- that queues a single contiguous (`num_sgs 
== 0`) non-isochronous `usb_request` whose length falls in the gap between the chain's true descriptor capacity and 
`dwc2_gadget_get_chain_limit()`'s inflated figure -- 32,704 bytes wide for `mps = 512` high-speed bulk/interrupt 
endpoints, `(4,161,536, 4,194,240]` bytes, and narrower but still present for every other standard, power-of-two `mps` 
-- drives `dwc2_gadget_fill_nonisoc_xfer_ddma_one()` to compute `hs_ep->desc_count = 65` and write a sixty-fifth, 
eight-byte descriptor entry (`hs_ep->desc_list[64]`) immediately past the end of the real, fixed 512-byte, 
sixty-four-entry DMA-coherent `desc_list` allocation.  This results in an out-of-bounds write into DMA-coherent memory 
that the controller hardware itself also reads as its descriptor chain, triggered by the size of a transfer that the 
driver itself queues in its own normal gadget-mode descriptor-DMA data path.  Ultimately, this does not require a 
malformed USB packet, attacker-side protocol violation, or race window -- only a DWC2 controller instance operating in 
descriptor-DMA peripheral mode with a function driver willing to queue an unusually large single contiguous bulk or 
interrupt transfer rather than chunking it well below the four-megabyte range that most gadget function drivers use in 
practice (it should be noted that `FunctionFS` splits transfers exceeding `PAGE_SIZE` into 4,096-byte scatter-gather 
segments when `gadget->sg_supported` is enabled, bypassing this single-buffer path).

Examples
Sample Code
`dwc2_gadget_get_chain_limit()` returns the chain's advertised total capacity as `DEV_DMA_NBYTES_LIMIT * 
MAX_DMA_DESC_NUM_GENERIC` -- the raw, unrounded per-descriptor hardware field limit (`DEV_DMA_NBYTES_LIMIT`, which is 
defined as `0xffff`) multiplied by the fixed descriptor-chain length (`MAX_DMA_DESC_NUM_GENERIC`, defined as `64`).  
The function that actually fills each descriptor, `dwc2_gadget_fill_nonisoc_xfer_ddma_one()`, instead asks 
`dwc2_gadget_get_desc_params()` for the real per-descriptor byte limit, which rounds `DEV_DMA_NBYTES_LIMIT` down to a 
multiple of the endpoint's `wMaxPacketSize` (`mps`) with `desc_size -= desc_size % mps;` -- a rounding step that is 
never applied in `dwc2_gadget_get_chain_limit()`.

Since 65535 -- that is to say, `0xffff` -- is odd, no standard USB bulk or interrupt `wMaxPacketSize` (e.g., 8, 16, 32, 
64, 512, or 1024 -- all powers of two) divides it evenly, so this rounding always discards some bytes per descriptor on 
real hardware configurations and `dwc2_gadget_get_chain_limit()`'s un-rounded total, as such, always overstates the 
chain's true byte capacity by some margin.  For the common high-speed bulk/interrupt case, `mps = 512`, the real 
per-descriptor limit is `65535 - (65535 % 512) = 65535 - 511 = 65024` bytes (`127 * 512`), so the chain's true 
sixty-four-descriptor capacity is `65024 * 64 = 4,161,536` bytes, while `dwc2_gadget_get_chain_limit()` reports `65535 
* 64 = 4,194,240` bytes -- a 32,704-byte phantom capacity.  `desc_list`, the array the descriptors are actually written 
into, is allocated at exactly the real fixed size -- `desc_num * sizeof(struct dwc2_dma_desc)` with `desc_num = 
MAX_DMA_DESC_NUM_GENERIC = 64` and `struct dwc2_dma_desc` an eight-byte, `__packed` `{ u32 status; u32 buf; }` -- a 
fixed 512-byte DMA-coherent buffer that lacks space for a sixty-fifth entry.  `dwc2_hsotg_start_req()` uses the 
inflated `dwc2_gadget_get_chain_limit()` value as `maxreq`, the ceiling below which a request's length is passed 
through to the descriptor fill code unmodified.  Ultimately, `dwc2_hsotg_ep_queue()` only validates request length 
against descriptor-DMA limits for isochronous endpoints (`hs_ep->isochronous`), while bulk, interrupt, and control-IN 
endpoints -- though a host-initiated control transfer's `SETUP` packet limits `wLength` to a 16-bit maximum of 65,535 
bytes, meaning `EP0 IN` can only reach the vulnerable range if a gadget function driver internally queues an oversized 
`usb_request` -- lack the necessary checks, so nothing upstream of `dwc2_gadget_fill_nonisoc_xfer_ddma_one()` rejects a 
transfer length in the vulnerable window.

Importantly, this code is identical across all versions examined.

```c
/* Lines 725-746 */
static unsigned int dwc2_gadget_get_chain_limit(struct dwc2_hsotg_ep *hs_ep) {
        const struct usb_endpoint_descriptor *ep_desc = hs_ep->ep.desc;
        int is_isoc = hs_ep->isochronous;
        unsigned int maxsize;
        u32 mps = hs_ep->ep.maxpacket;
        int dir_in = hs_ep->dir_in;

        if (is_isoc)
                maxsize = (hs_ep->dir_in ? DEV_DMA_ISOC_TX_NBYTES_LIMIT :
                                           DEV_DMA_ISOC_RX_NBYTES_LIMIT) *
                                           MAX_DMA_DESC_NUM_HS_ISOC;
        else
                maxsize = DEV_DMA_NBYTES_LIMIT * MAX_DMA_DESC_NUM_GENERIC;   /* 0xffff * 64, NOT rounded to mps */

        /* Interrupt OUT EP with mps not multiple of 4 */
        if (hs_ep->index)
                if (usb_endpoint_xfer_int(ep_desc) && !dir_in && (mps % 4))
                        maxsize = mps * MAX_DMA_DESC_NUM_GENERIC;

        return maxsize;
}
```
Code snippet from `drivers/usb/dwc2/gadget.c`, showing the unrounded max size calculation

```c
/* gadget.c:765 -- computes the REAL per-descriptor limit, rounded DOWN to a multiple of mps */ static u32 
dwc2_gadget_get_desc_params(struct dwc2_hsotg_ep *hs_ep, u32 *mask) {
        const struct usb_endpoint_descriptor *ep_desc = hs_ep->ep.desc;
        u32 mps = hs_ep->ep.maxpacket;
        int dir_in = hs_ep->dir_in;
        u32 desc_size = 0;

        if (!hs_ep->index && !dir_in) {
                desc_size = mps;
                *mask = DEV_DMA_NBYTES_MASK;
        } else if (hs_ep->isochronous) {
                /* <<REDACTED>> */
        } else {
                desc_size = DEV_DMA_NBYTES_LIMIT;
                *mask = DEV_DMA_NBYTES_MASK;

                /* Round down desc_size to be mps multiple */
                desc_size -= desc_size % mps;
        }

        /* Interrupt OUT EP with mps not multiple of 4 */
        if (hs_ep->index)
                if (usb_endpoint_xfer_int(ep_desc) && !dir_in && (mps % 4)) {
                        desc_size = mps;
                        *mask = DEV_DMA_NBYTES_MASK;
                }

        return desc_size;
}
```
Snippets from `drivers/usb/dwc2/gadget.c`, lines 765-775 and 783-799, showing that the calculation is rounded down here

```c
/* Lines 801-822, 853-855 */
/* gadget.c:801 -- the real descriptor-count/fill loop, which trusts hs_ep->desc_count with no bound check */ static 
void dwc2_gadget_fill_nonisoc_xfer_ddma_one(struct dwc2_hsotg_ep *hs_ep,
                                                 struct dwc2_dma_desc **desc,
                                                 dma_addr_t dma_buff,
                                                 unsigned int len,
                                                 bool true_last)
{
        int dir_in = hs_ep->dir_in;
        u32 mps = hs_ep->ep.maxpacket;
        u32 maxsize = 0;
        u32 offset = 0;
        u32 mask = 0;
        int i;

        maxsize = dwc2_gadget_get_desc_params(hs_ep, &mask);   /* the REAL, rounded per-descriptor limit */

        hs_ep->desc_count = (len / maxsize) +
                                ((len % maxsize) ? 1 : 0);
        if (len == 0)
                hs_ep->desc_count = 1;

        for (i = 0; i < hs_ep->desc_count; ++i) {
                (*desc)->status = 0;
                /* ... descriptor fields written here ... */
                (*desc)++;
        }
}
```
Code snippets from `drivers/usb/dwc2/gadget.c`, lines 801-822 and 853-855 showing the fill-loop, which trusts 
`hs_ep->desc_count` without the bounds check and the ensuing overflow

```c
if (using_desc_dma(hsotg) && ep_type == USB_ENDPOINT_XFER_ISOC)
        desc_num = MAX_DMA_DESC_NUM_HS_ISOC;      /* 256, but not in our path */
else
        desc_num = MAX_DMA_DESC_NUM_GENERIC;      /* 64 and the target path */

if (using_desc_dma(hsotg) && !hs_ep->desc_list) {
        hs_ep->desc_list = dmam_alloc_coherent(hsotg->dev,
                desc_num * sizeof(struct dwc2_dma_desc),  /* 64 * 8 = 512 bytes, exactly */
                &hs_ep->desc_list_dma, GFP_ATOMIC);
        ...
}
```
Snippet from `drivers/usb/dwc2/gadget.c`, lines 4159-4168, showing the fixed sixty-four-entry buffer (of 512 bytes)

```c
struct dwc2_dma_desc {
        u32 status;
        u32 buf;
} __packed;
```
Code snippet from `drivers/usb/dwc2/hw.h`, lines 828-831, giving the structure's shape

Dynamic Testing
To test this, calls were made directly to the DWC2 gadget's non-isochronous DMA setup function with a transfer size 
intended to make it write a 65th descriptor into space allocated for 64.  The tests were run with both DMA-coherent and 
KASAN-instrumented buffers to demonstrate and detect the out-of-bounds write.  `hs_ep->desc_count` was 65 in both 
passes and the KASAN report fired at `desc_list + 64` (`ff11000004c24600`), "0 bytes to the right of allocated 512-byte 
region [ff11000004c24400, ff11000004c24600)" -- the exact 65th, eight-byte `struct dwc2_dma_desc` slot immediately past 
the real, fixed 64-entry array, written by the real, unmodified `dwc2_gadget_fill_nonisoc_xfer_ddma_one()` with no 
simulation, extraction, or modification of the vulnerable code.

```text
[   16.275281] dwc2_oob: sizeof(struct dwc2_dma_desc)=8 MAX_DMA_DESC_NUM_GENERIC=64 DEV_DMA_NBYTES_LIMIT=0xffff
[   16.275419] dwc2_oob: real per-descriptor limit for mps=512 is 65024 (DEV_DMA_NBYTES_LIMIT rounded down to mps 
multiple); real_size=512 bytes
[   16.275445] dwc2_oob: chosen len=4193792 -> expected desc_count = ceil(len/real_per_desc_limit) = 65
[   16.330225] dwc2_oob: real dwc2_gadget_config_nonisoc_xfer_ddma resolved at ffffffffc02e3900
[   16.337911] dwc2_oob: [pass1 real-dma] desc_list=ff11000004c58000 dma_handle=0x0000000004c58000 size=512 bytes; 65th 
entry (desc_list+64)=ff11000004c58200 is 8 bytes past the end of the real allocation
[   16.339429] dwc2_oob: [pass1 real-dma] returned alive; hs_ep->desc_count=65 (65 expected) -- no KASAN report is 
expected here because dma_alloc_coherent()/alloc_pages() buffers are tracked by KASAN only at page granularity and this 
write stays inside the same page
[   16.340223] dwc2_oob: [pass2 kasan-slab] desc_list=ff11000004c24400 size=512 bytes (kmalloc, identical real size); 
65th entry (desc_list+64)=ff11000004c24600 is the address the real driver code is about to write past the end of this 
allocation
==================================================================
BUG: KASAN: slab-out-of-bounds in dwc2_gadget_fill_nonisoc_xfer_ddma_one+0x70e/0x930 [dwc2] Write of size 4 at addr 
ff11000004c24600 by task insmod/96

CPU: 0 UID: 0 PID: 96 Comm: insmod Tainted: G           O       6.12.123-dirty #11
Hardware name: QEMU Standard PC (Q35 + ICH9, 2009), BIOS 1.17.0-1.amzn2023 04/01/2014 Call Trace:
 <TASK>
 dump_stack_lvl+0x68/0xa0
 print_report+0xcb/0x610
 kasan_report+0xca/0x100
 dwc2_gadget_fill_nonisoc_xfer_ddma_one+0x70e/0x930 [dwc2]
 dwc2_gadget_config_nonisoc_xfer_ddma+0x2eb/0x3d0 [dwc2]
 dwc2_oob_init+0x48e/0xff0 [trig]
 do_one_initcall+0xc1/0x3e0
 do_init_module+0x22e/0x6c0
 load_module+0x4a0e/0x6290
 __do_sys_init_module+0x1b3/0x1f0
 do_syscall_64+0xc1/0x1e0
 entry_SYSCALL_64_after_hwframe+0x77/0x7f
 </TASK>

Allocated by task 96:
 kasan_save_stack+0x24/0x50
 kasan_save_track+0x14/0x30
 __kasan_kmalloc+0x7f/0x90
 dwc2_oob_init+0x401/0xff0 [trig]
 do_one_initcall+0xc1/0x3e0
 do_init_module+0x22e/0x6c0
 load_module+0x4a0e/0x6290
 __do_sys_init_module+0x1b3/0x1f0
 do_syscall_64+0xc1/0x1e0
 entry_SYSCALL_64_after_hwframe+0x77/0x7f

The buggy address belongs to the object at ff11000004c24400  which belongs to the cache kmalloc-512 of size 512 The 
buggy address is located 0 bytes to the right of  allocated 512-byte region [ff11000004c24400, ff11000004c24600)

Memory state around the buggy address:
 ff11000004c24500: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
 ff11000004c24580: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
````

> ```bash
> ff11000004c24600: fc fc fc fc fc fc fc fc fc fc fc fc fc fc fc fc
> ```

````bash
                   ^
 ff11000004c24680: fc fc fc fc fc fc fc fc fc fc fc fc fc fc fc fc
 ff11000004c24700: fc fc fc fc fc fc fc fc fc fc fc fc fc fc fc fc 
==================================================================
```
dmesg proof of the out-of-bounds write (all tested kernels behaved similarly)

Suggested Fix
Make `dwc2_gadget_get_chain_limit()` use the same, correctly rounded per-descriptor size the fill code actually relies 
on, instead of the raw `DEV_DMA_NBYTES_LIMIT` constant -- e.g. `maxsize = dwc2_gadget_get_desc_params(hs_ep, &mask) * 
MAX_DMA_DESC_NUM_GENERIC;` for the non-isochronous case -- so the chain-limit calculation and 
`dwc2_gadget_fill_nonisoc_xfer_ddma_one()`'s own descriptor-count arithmetic agree on how many bytes the 
sixty-four-descriptor chain can truly hold. As a defence-in-depth independent of that fix, add an explicit bound in 
`dwc2_gadget_fill_nonisoc_xfer_ddma_one()` (or its caller) that rejects or splits any transfer whose computed 
`desc_count` would exceed the endpoint's real allocated `desc_num` (`MAX_DMA_DESC_NUM_GENERIC`), rather than trusting 
the chain-limit precomputation in `dwc2_hsotg_start_req()` as the only guard against an oversized descriptor count.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
