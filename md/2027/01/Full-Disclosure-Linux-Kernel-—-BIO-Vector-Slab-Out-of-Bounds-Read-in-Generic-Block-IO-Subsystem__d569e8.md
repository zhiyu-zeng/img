---
title: "Full Disclosure: Linux Kernel — BIO Vector Slab Out-of-Bounds Read in Generic Block I/O Subsystem"
source: https://seclists.org/fulldisclosure/2027/Jan/2
source_host: seclists.org
clip_date: 2027-01-02T23:58:36+08:00
trace_id: a6ed77f2-7b49-422f-a30b-3d1a95d8e20b
content_hash: e90b2557f5e4b7279df232d323a5b21b04e40c5715c695b28e3e9d40777cc49c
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
notion_page_id: 44975244-d011-81a9-9238-efa06b28fa0d
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel — BIO Vector Slab Out-of-Bounds Read in Generic Block I/O Subsystem

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Tue, 29 Dec 2026 23:40:49 -0500  

* * *

```objectivec
*Description*

A slab out-of-bounds read was identified in the generic Linux kernel block
I/O subsystem during KASAN-enabled kernel testing. The invalid memory
access occurred in mp_bvec_iter_page() while bio_split_io_at() processed
BIO vector entries during ext4 filesystem writeback. KASAN detected an
eight-byte read immediately beyond a 4,096-byte allocation belonging to the
biovec-max slab cache. The affected functions reside in
architecture-independent Linux kernel source files shared across multiple
processor architectures. The observed violation occurred on ARM64, although
other architectures using the same code may also be affected.

*Kernel Version* — 7.4.0-g204d9a62039b

*Affected Source Code*

*File* — include/linux/bvec.h
*Function* — __bvec_iter_bvec()

static __always_inline const struct bio_vec *

__bvec_iter_bvec(const struct bio_vec *bvecs,

                 const struct bvec_iter iter)

{

    return bvecs + iter.bi_idx;

}

The helper resolves the current BIO vector address using the iterator
index. Its interface does not include the allocation capacity and therefore
relies on valid caller-maintained iterator state.

*File* — include/linux/bvec.h:133
*Function* — mp_bvec_iter_page()

static __always_inline struct page *

mp_bvec_iter_page(const struct bio_vec *bvecs,

                  const struct bvec_iter iter)

{

    return __bvec_iter_bvec(bvecs, iter)->bv_page;

}

*The reported out-of-bounds read occurs at the **->bv_page** dereference.*

The operation retrieves a pointer-sized field from the selected BIO vector.
The eight-byte access reported by KASAN is consistent with the pointer
width on the tested ARM64 configuration.


*Calling Context*

*File* — block/blk-merge.c:398
*Function* — bio_split_io_at()

bio_for_each_bvec(bv, bio, iter) {

    if (bv.bv_offset & start_align_mask ||

        bv.bv_len & len_align_mask)

        return -EINVAL;



    /* Additional segment processing */

}

BIO vector retrieval occurs as part of the iteration machinery before the
loop body evaluates alignment constraints.

The alignment checks validate vector properties. They do not independently
validate the vector allocation boundary.

*Evidence*

BUG: KASAN: slab-out-of-bounds in

mp_bvec_iter_page work/linux/include/linux/bvec.h:133 [inline]



BUG: KASAN: slab-out-of-bounds in

mp_bvec_iter_bvec work/linux/include/linux/bvec.h:159 [inline]



BUG: KASAN: slab-out-of-bounds in

bio_split_io_at+0x9c4/0xaec

work/linux/block/blk-merge.c:398



Read of size 8 at addr fff0000005b03200

by task kworker/u8:4/522

*Allocation Boundary*

The buggy address belongs to the object at fff0000005b02200

which belongs to the cache biovec-max of size 4096



The buggy address is located 0 bytes to the right of

allocated 4096-byte region

[fff0000005b02200, fff0000005b03200)

*Property*

*Value*

Slab cache

biovec-max

Allocation size

4,096 bytes

Allocation start

fff0000005b02200

Allocation end

fff0000005b03200

Read address

fff0000005b03200

Read size

8 bytes

The invalid read begins exactly at the exclusive end of the allocation. The
entire eight-byte access falls outside the identified slab object.


*Kernel Call Trace*

mp_bvec_iter_page() [inline]

mp_bvec_iter_bvec() [inline]

bio_split_io_at+0x9c4/0xaec

bio_split_rw_at() [inline]

bio_split_rw+0x2f8/0x474

__bio_split_to_limits() [inline]

blk_mq_submit_bio+0x16b0/0x2020

__submit_bio+0x94/0x894

submit_bio_noacct_nocheck()

submit_bio_noacct()

submit_bio()

ext4_io_submit+0xec/0x194

ext4_do_writepages+0xbcc/0x2578

ext4_writepages+0x338/0x4f0

do_writepages+0x244/0x510

__writeback_single_inode+0xd8/0x800

wb_writeback+0x380/0x4fc

wb_workfn+0x6a4/0x950

The fault was detected in a kernel writeback worker during ext4 BIO
submission through the block multiqueue subsystem.

*Technical Analysis*

The BIO vector structure contains the following fields.

struct bio_vec {

    struct page *bv_page;

    unsigned int bv_len;

    unsigned int bv_offset;

};

The associated iterator maintains the following state.

struct bvec_iter {

    sector_t bi_sector;

    unsigned int bi_size;

    unsigned int bi_idx;

    unsigned int bi_offset;

} __packed __aligned(4);

The bi_idx field selects the current BIO vector, while bi_size tracks the
remaining byte count.

The vector access helper assumes that the index and backing array remain
valid throughout iteration. A nonzero remaining byte count alone does not
guarantee that the selected vector resides within the allocated array.

KASAN reported that the address used to retrieve bv_page was outside the
allocated slab object.

The diagnostic does not establish whether the originating defect involves
an inconsistent iterator, invalid vector pointer, or earlier memory
corruption.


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
