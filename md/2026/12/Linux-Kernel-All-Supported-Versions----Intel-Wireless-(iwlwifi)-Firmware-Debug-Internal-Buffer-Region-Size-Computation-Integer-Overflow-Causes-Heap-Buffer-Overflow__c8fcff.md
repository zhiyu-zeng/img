---
title: Linux Kernel All Supported Versions -- Intel Wireless (iwlwifi) Firmware-Debug Internal-Buffer Region Size Computation Integer Overflow Causes Heap Buffer Overflow
source: https://seclists.org/fulldisclosure/2026/Dec/83
source_host: seclists.org
clip_date: 2026-12-28T09:45:57+08:00
trace_id: 80a5ae38-e6e9-4f1d-9c10-9a9fa1fbccb5
content_hash: b999a445dd4b1de949e06a4380607db6fce834b9862a1371f9aaa8acf93cbc25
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
notion_page_id: 44475244-d011-8107-b93e-c7826412e3b3
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- Intel Wireless (iwlwifi) Firmware-Debug Internal-Buffer Region Size Computation Integer Overflow Causes Heap Buffer Overflow

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Fri, 25 Dec 2026 20:33:36 +0000  

* * *

````rust
The Linux kernel -- versions 6.1.0<=6.1.196, 6.6.0<=6.6.166, 6.12.0<=6.12.123, 6.18.0<=6.18.71, 7.3.0<=7.3.11, and 
7.4.0 -- Intel Wireless (iwlwifi) driver's firmware-debug dump machinery computes the allocation size for an 
`IWL_FW_INI_REGION_INTERNAL_BUFFER` region's dump entry with an unchecked thirty-two-bit addition, allowing an integer 
overflow that then results in a buffer overflow.

Impact
A firmware-debug-configuration `IWL_FW_INI_REGION_INTERNAL_BUFFER` region Tag-Length-Value (TLV) whose 
`internal_buffer.size` field is set close to `U32_MAX` makes the real, unmodified `iwl_dump_ini_mon_smem_get_size()` 
return a tiny wrapped value, causing `iwl_dump_ini_mem_prep()` to `vzalloc()` a correspondingly undersized `vmalloc` 
buffer (one page at minimum) for the dump entry.  The real, unmodified `iwl_dump_ini_mon_smem_iter()` then performs an 
MMIO-sourced read of up to the original, unwrapped `internal_buffer.size` -- up to roughly four gigabytes -- directly 
into that undersized buffer, and the one check in `iwl_dump_ini_mem()` that compares the real write size against the 
real remaining capacity does not run until after this write has already completed.  Because `vzalloc()` backs the 
buffer in `vmalloc` virtual address space -- where adjacent mappings on modern kernels include other `vmalloc` 
allocations and kernel thread stacks (`CONFIG_VMAP_STACK`) -- overflowing past the allocation boundary allows a large, 
attacker-controlled out-of-bounds write across `vmalloc` space and into adjacent kernel stacks.

Importantly, reachability depends entirely on the integrity of a firmware-debug-configuration file that iwlwifi loads 
through the kernel's ordinary firmware-request mechanism from the standard firmware search path, and cannot be 
triggered by an unprivileged local process that lacks control over that search path.  Two avenues reach the vulnerable 
region type, and both share this same precondition: 1) the ordinary iwlwifi firmware image's own embedded debug-info 
TLVs, parsed by `iwl-drv.c`'s firmware-TLV loop at the `IWL_UCODE_TLV_TYPE_DEBUG_INFO`/`IWL_UCODE_TLV_TYPE_REGIONS` 
cases, which call `iwl_dbg_tlv_alloc(drv->trans, tlv, false)` whenever `iwlwifi_mod_params.enable_ini` is set -- and 
`ENABLE_INI` (`iwl-dbg-tlv.h:14`) is that module parameter's own compiled-in default, so this path runs on the ordinary 
firmware blob every iwlwifi install already loads, with no special configuration; and 2) a separate, optional 
`iwl-debug-yoyo.bin` file that `iwl_dbg_tlv_load_bin()` (`iwl-dbg-tlv.c:534-553`) unconditionally probes for and loads 
from the same firmware search path on every normal device probe if present, with identical downstream handling.  Either 
way, an attacker able to plant or corrupt a file on the firmware search path already needs the same tier of access 
(root or control over the initramfs/firmware supply chain) that would let them substitute any other kernel-loaded 
firmware blob.  In other words, the buffer-overflow primitive is very much present, but it is gated behind 
firmware-file integrity rather than remote or unprivileged local reachability.

Examples
Sample Code
As shown below, `iwl_dump_ini_mon_smem_get_size()` lacks the overflow guard its structurally equivalent siblings in the 
same file carry, with `check_add_overflow()`/`check_mul_overflow()` being leveraged across the siblings.  
`iwl_dump_ini_mon_smem_get_size()` reads `size = le32_to_cpu(reg->internal_buffer.size)` -- a field taken verbatim from 
a `struct iwl_fw_ini_region_tlv` that originates in a firmware-debug-configuration TLV, without an upper bound of any 
kind -- then computes `size += sizeof(struct iwl_fw_ini_monitor_dump) + sizeof(struct iwl_fw_ini_error_dump_range)` 
(seventy-two bytes combined) as a plain, unchecked `u32` `+=` at lines 1124-1125.  A `reg->internal_buffer.size` close 
to `U32_MAX` then wraps this sum to a small value.

It should be noted that versions prior to 7.4.0 lack the guards such that the asymmetry is introduced specifically in 
the pinned v7.4.0 tree, where a hardening pass added `check_add_overflow()`/`check_mul_overflow()` to three of the four 
structurally similar functions but missed `iwl_dump_ini_mon_smem_get_size()`.  On the five older trees, the identical 
unchecked-addition overflow is present in `iwl_dump_ini_mon_smem_get_size()` exactly as it is in 7.4.0, where this is 
not simply sibling asymmetry, but, rather, an integer overflow into a buffer overflow across all of the types in 
question.

Moreover, upstream callers fail to perform any validation, as well -- `iwl_dbg_tlv_alloc_region()` 
(`drivers/net/wireless/intel/iwlwifi/iwl-dbg-tlv.c`), the function that parses a region TLV out of a firmware-debug 
configuration and decides whether to accept it, validates the region `id` (`>= IWL_FW_INI_MAX_REGION_ID`) and `type` 
(`<= IWL_FW_INI_REGION_INVALID || >= IWL_FW_INI_REGION_NUM`) and, for the sibling `IWL_FW_INI_REGION_DRAM_BUFFER` type, 
validates `dram_alloc_id` against `ARRAY_SIZE(trans->dbg.fw_mon_ini)` -- but for `type == 
IWL_FW_INI_REGION_INTERNAL_BUFFER` (line 244), it stores `le32_to_cpu(reg->internal_buffer.size)` into 
`trans->dbg.imr_data.sram_size` (lines 247-248) without any range or sanity check whatsoever, keeping the raw TLV 
(`*active_reg = kmemdup(tlv, tlv_len, GFP_KERNEL)`), itself, verbatim, such that said unvalidated field is what 
`iwl_dump_ini_mon_smem_get_size()` later reads.  This was confirmed across all reviewed versions of the kernel.

That the allocation that follows trusts the overflowed, and, as such, wrapped `get_size()` result completely means that 
when `iwl_dump_ini_mem_prep()` (`fw/dbg.c:1348,1350,1355`) computes `size = ops->get_size(fwrt, reg_data)`, it rejects 
only `size < sizeof(*header)` -- a valiant attempt but simply too late -- and allocates `entry = vzalloc(sizeof(*entry) 
+ sizeof(*tlv) + size)`.  A wrapped, tiny `size`, therefore, produces a correspondingly undersized `vzalloc` allocation.

The allocation's real size is then ignored completely: `iwl_dump_ini_mon_smem_iter()` (`fw/dbg.c:360-374`) sets 
`range->range_data_size = reg->internal_buffer.size` at line 369 -- the *original*, unwrapped TLV field, not the 
wrapped `get_size()` output -- and at lines 370-371 calls `iwl_trans_read_mem_bytes_no_grab(fwrt->trans, addr, 
range->data, le32_to_cpu(reg->internal_buffer.size))`, an MMIO-sourced read of that same original, potentially 
multi-gigabyte size, written directly into `range->data` -- a pointer that sits inside the undersized `vzalloc()` 
allocation.  `iwl_trans_read_mem_bytes_no_grab()` (`iwl-trans.h:948-953`) is a thin wrapper that divides the byte count 
by four and calls `iwl_trans_read_mem_no_grab()` (`iwl-trans.c:574-580`), which in turn calls 
`trans->ops->read_mem_no_grab(trans, addr, buf, dwords)` without a bounds check of its own -- the real transport 
backing this call trusts the caller's length completely.

The only check that could catch the mismatch between the real write length and the real allocation runs too late to 
matter -- `iwl_dump_ini_mem()` (`fw/dbg.c`) computes `free_size = entry->size - sizeof(*tlv)` at line 1404 (itself 
derived from the same, possibly wrapped, `get_size()` output), calls `range = ops->fill_mem_hdr(...)` at line 1405 and 
checks `WARN(header_size > free_size, ...)` at line 1415 -- both *before* any range is filled -- but then, inside the 
per-range loop, calls `range_size = ops->fill_range(fwrt, reg_data, range, i)` at line 1426 (this is the call into 
`iwl_dump_ini_mon_smem_iter()`, where the real, unbounded MMIO read into the undersized buffer already happens) and 
only afterwards checks `WARN(range_size > free_size, "range_size %d > free_size %d", ...)` at line 1435.  
Unfortunately, by the time that said check runs, `iwl_dump_ini_mon_smem_iter()` has already returned and its write has 
already completed.

While not important, it should be noted for completeness that in 6.1.196, 6.6.166, 6.12.123, and 6.18.71, the 
`fill_range` operation's function-pointer signature in `struct iwl_dump_ini_mem_ops` carries an additional `u32 
range_len` parameter, which is the real remaining buffer capacity -- the same value `free_size` holds at the call site 
-- that would, in principle, let a `fill_range` implementation self-bound its own write, but 
`iwl_dump_ini_mon_smem_iter()` on those four versions accepts that parameter and never once reads it.

```c
static u32
iwl_dump_ini_mon_smem_get_size(struct iwl_fw_runtime *fwrt,
                               struct iwl_dump_ini_region_data *reg_data)
{
        struct iwl_fw_ini_region_tlv *reg = (void *)reg_data->reg_tlv->data;
        u32 size;

        size = le32_to_cpu(reg->internal_buffer.size);
        if (!size)
                return 0;

        size += sizeof(struct iwl_fw_ini_monitor_dump) +
                sizeof(struct iwl_fw_ini_error_dump_range);   /* unchecked u32 +=; wraps near U32_MAX */

        return size;
}

static u32 iwl_dump_ini_mon_dbgi_get_size(struct iwl_fw_runtime *fwrt,
                                          struct iwl_dump_ini_region_data *reg_data)
{
        struct iwl_fw_ini_region_tlv *reg = (void *)reg_data->reg_tlv->data;
        u32 size = le32_to_cpu(reg->dev_addr.size);
        u32 ranges = iwl_dump_ini_mem_ranges(fwrt, reg_data);

        if (!size || !ranges)
                return 0;

        if (check_add_overflow(size,
                               (u32)sizeof(struct iwl_fw_ini_error_dump_range),
                               &size) ||
            check_mul_overflow(ranges, size, &size) ||
            check_add_overflow(size,
                               (u32)sizeof(struct iwl_fw_ini_monitor_dump),
                               &size))
                return 0;

        return size;
}
```
Snippets from `drivers/net/wireless/intel/iwlwifi/fw/dbg.c`, lines 1113-1128 and 1131-1151 of 7.4.0 (the other versions 
lack the second method, but the first is identical across versions), including an unchecked `u32 +=` that wraps near 
`U32_MAX`, juxtaposed with the sister `IWL_FW_INI_REGION_DBGI_SRAM`, which is properly guarded

```c
static int iwl_dbg_tlv_alloc_region(struct iwl_trans *trans,
                                    const struct iwl_ucode_tlv *tlv)
{
        ...
        if (type == IWL_FW_INI_REGION_DRAM_BUFFER) {
                u32 alloc_id = le32_to_cpu(reg->dram_alloc_id);

                if (alloc_id <= IWL_FW_INI_ALLOCATION_INVALID ||
                    alloc_id >= ARRAY_SIZE(trans->dbg.fw_mon_ini)) {
                        IWL_ERR(trans, "WRT: Invalid dram_alloc_id %u for region %u\n",
                                alloc_id, id);
                        return -EINVAL;
                }
        }

        if (type == IWL_FW_INI_REGION_INTERNAL_BUFFER) {
                trans->dbg.imr_data.sram_addr =
                        le32_to_cpu(reg->internal_buffer.base_addr);
                trans->dbg.imr_data.sram_size =
                        le32_to_cpu(reg->internal_buffer.size);
        }
        ...
        *active_reg = kmemdup(tlv, tlv_len, GFP_KERNEL);
        ...
}
```
Code snippet from `drivers/net/wireless/intel/iwlwifi/iwl-dbg-tlv.c`, which is identical across all six reviewed 
versions, showing that the sibling region type is bounds-checked but `IWL_FW_INI_REGION_INTERNAL_BUFFER` is not, with 
the raw TLV being kept, verbatim

```c
static int iwl_dump_ini_mon_smem_iter(struct iwl_fw_runtime *fwrt,
                                      struct iwl_dump_ini_region_data *reg_data,
                                      void *range_ptr, int idx)
{
        struct iwl_fw_ini_region_tlv *reg = (void *)reg_data->reg_tlv->data;
        struct iwl_fw_ini_error_dump_range *range = range_ptr;
        u32 addr = le32_to_cpu(reg->internal_buffer.base_addr);

        range->internal_base_addr = cpu_to_le32(addr);
        range->range_data_size = reg->internal_buffer.size;
        iwl_trans_read_mem_bytes_no_grab(fwrt->trans, addr, range->data,
                                         le32_to_cpu(reg->internal_buffer.size));

        return sizeof(*range) + le32_to_cpu(range->range_data_size);
}
```
Snippet from `drivers/net/wireless/intel/iwlwifi/fw/dbg.c`, lines 360-374 of 7.4.0 (the other versions call 
`iwl_trans_read_mem_bytes()`, which has the same semantics, and also receive an unused `u32 range_len` parameter that 
this method never reads), showing the unwrapped TLV field and an unbounded MMIO-sourced write

```c
        free_size = entry->size - sizeof(*tlv);
        range = ops->fill_mem_hdr(fwrt, reg_data, header, free_size);
        ...
        header_size = range - (u8 *)header;
        if (WARN(header_size > free_size, ...))
                goto out_err;
        free_size -= header_size;

        for (i = 0; i < le32_to_cpu(header->num_of_ranges); i++) {
                int range_size = ops->fill_range(fwrt, reg_data, range, i);

                if (range_size < 0) { ... }

                if (WARN(range_size > free_size, "range_size %d > free_size %d",
                         range_size, free_size)) {
                        ...
                        goto out_err;
                }
                free_size -= range_size;
                range = range + range_size;
        }
```
Code from `drivers/net/wireless/intel/iwlwifi/fw/dbg.c`, showing lines 1404-1405, 1413-1415, 1422-1428, etc., in 
version 7.4.0, with the others having equivalent code, wherein we can see a check occur (line 1435) after the write has 
already happened (line 1426)

Dynamic Testing
The following is from dynamic testing, showing the integer overflow causing a buffer overflow that, moments later, 
results in overwriting data across `vmalloc` space and into an adjacent kernel stack due to the sheer size that could 
be overwritten.

```text
[    6.048978] F_IWLDBG: iwl_dump_ini_mon_smem_get_size resolved at ffffffffc04204d0, iwl_dump_ini_mon_smem_iter 
resolved at ffffffffc0420ff0
[    6.049687] F_IWLDBG: STEP1 real iwl_dump_ini_mon_smem_get_size() called with reg->internal_buffer.size=0xffffffff 
(4294967295 bytes, the realistic firmware-TLV payload) -> returned 71 (0x00000047) bytes
[    6.049753] F_IWLDBG: STEP1 CONFIRMED -- a 4294967295-byte firmware-TLV internal_buffer.size value made the real 
get_size() return only 71 bytes, a genuine u32-add overflow in the unmodified function
[    6.050009] F_IWLDBG: STEP2 calling the real iwl_dump_ini_mon_smem_iter() with a real 71-byte heap allocation 
(matching step 1's wrapped get_size() output) while reg->internal_buffer.size=4096 bytes (bounded demo value; the 
unbounded run would use 4294967295) -- expect KASAN slab-out-of-bounds
[    6.050450] F_IWLDBG: real iwl_trans_read_mem_bytes_no_grab() reached the stub MMIO op -- asked to write dwords=1024 
(4096 bytes) starting at buf=00000000d2b9672f (addr=0x1000)
[    6.050957] F_IWLDBG_DONE: iter() returned 4108; buffer was only 71 bytes while the real function was asked to write 
4096 bytes into it
...
[    6.062659] Oops: general protection fault, probably for non-canonical address 0x4141414141414141: 0000 [#1] SMP 
NOPTI
[    6.063750] CPU: 0 UID: 0 PID: 39 Comm: kworker/0:2 Tainted: G           O        7.4.0-dirty #5 PREEMPT_{RT,(lazy)}
[    6.064843] Workqueue: events do_free_init
[    6.065650] RIP: 0010:vfree+0xfe/0x230
[    6.067918] RAX: 0000000000000002 RBX: 0000000000000000 RCX: 0000000000000002
[    6.068246] RDX: 4141414141414141 RSI: ff2c869a40000000 RDI: 4141414141414141
...
[    6.112182] RIP: 0010:__is_insn_slot_addr+0x53/0x130
[    6.112669] RAX: 4141414141414141 RBX: 0000000000000000 RCX: ffffffffa8b96378
[    6.112794] RDX: 4141414141414141 RSI: 0000000000000000 RDI: ffffffffa8b795c0
...
[    6.115539] BUG: TASK stack guard page was hit at ff2e4d7f8014bfc8 (stack is ff2e4d7f8014c000..ff2e4d7f80150000)
```
dmesg output showing the buffer overflow after the integer overflow, as well as the resulting `vfree()` GPF and kernel 
stack guard page corruption

Suggested Fix
Guard the addition in `iwl_dump_ini_mon_smem_get_size()` with `check_add_overflow()`, matching the pattern 
`iwl_dump_ini_mon_dbgi_get_size()`, `iwl_dump_ini_mem_get_size()`, and `iwl_dump_ini_mem_block_get_size()` already use 
on the pinned 7.4.0 tree, returning zero (`0`) on overflow exactly as those three do.  This alone would make 
`iwl_dump_ini_mem_prep()`'s existing `size < sizeof(*header)` check reject the crafted region instead of 
under-allocating for it.

Independently, cap `reg->internal_buffer.size` at `iwl_dbg_tlv_alloc_region()` parse time against a real, sane maximum 
(the device's actual internal/SMEM buffer size, the same kind of bound already enforced for the sibling 
`IWL_FW_INI_REGION_DRAM_BUFFER` region's `dram_alloc_id`), so that a malformed or hostile region TLV is rejected before 
`trans->dbg.imr_data.sram_size` is ever set from it, rather than relying solely on arithmetic correctness many call 
sites downstream.

Have `iwl_dump_ini_mon_smem_iter()` bound its own MMIO read length to the real remaining capacity rather than trusting 
`reg->internal_buffer.size` unconditionally.  On 6.1.196 through 6.18.71 the `fill_range` contract already threads a 
`u32 range_len` parameter carrying exactly this information into every implementation -- `iwl_dump_ini_mon_smem_iter()` 
receives it and never reads it on any of those four versions.  That parameter was removed from the `fill_range` 
contract entirely between 6.18.71 and 7.3.11, leaving the post-write `WARN(range_size > free_size, ...)` in 
`iwl_dump_ini_mem()` as the only remaining check on the two newest branches -- restoring a length parameter to 
`fill_range` (or otherwise giving it visibility into `free_size` before it writes) and having 
`iwl_dump_ini_mon_smem_iter()` actually honour it would close this vulnerability at the one place the real write 
happens, independent of whether every `get_size()` sibling is correctly guarded.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````

* * *

### Current thread:

-   **Linux Kernel All Supported Versions -- Intel Wireless (iwlwifi) Firmware-Debug Internal-Buffer Region Size Computation Integer Overflow Causes Heap Buffer Overflow** *Daniel Owens via Fulldisclosure (Dec 27)*
