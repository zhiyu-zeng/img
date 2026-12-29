---
title: Apple Inc - Heap-Buffer Overflow in Mach-O Chained Fixups	Validation
source: https://seclists.org/fulldisclosure/2026/Dec/93
source_host: seclists.org
clip_date: 2026-12-30T05:23:56+08:00
trace_id: 29488da8-4325-4cad-b069-b669695fa660
content_hash: b58f851d787e2178bf78b4b436fd6ca01d63de766f7227401dfcc41914ac116b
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
notion_page_id: 44575244-d011-81f3-a131-d4dc5657641f
ioc: null
---

## Full Disclosure mailing list archives

## Apple Inc - Heap-Buffer Overflow in Mach-O Chained Fixups Validation

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Mon, 28 Dec 2026 23:25:46 -0500  

* * *

```rust
Description

A heap-buffer overflow was identified in the Mach-O chained fixups
validation implementation.

The mach_o::ChainedFixups::validLinkedit() function encountered an access
outside the bounds of a heap allocation while validating chained fixups
metadata.

AddressSanitizer detected the memory-safety violation and terminated the
instrumented process. The supplied diagnostic confirms a heap-buffer bounds
violation, although the excerpt does not establish whether the offending
operation was a read or write.

Technical Evidence

The sanitizer reported the following error.

SUMMARY: AddressSanitizer: heap-buffer-overflow
(chained_fixups_asan:arm64+0x10000294c) in
mach_o::ChainedFixups::validLinkedit(unsigned long long, bool,
std::__1::span<mach_o::MappedSegment const, 18446744073709551615ul>)
const+0xda8
Shadow bytes around the buggy address:
  0x604000000100: fa fa 00 00 00 00 00 00 fa fa 00 00 00 00 00 00
  0x604000000180: fa fa 00 00 00 00 00 05 fa fa 00 00 00 00 00 00
  0x604000000200: fa fa 00 00 00 00 00 05 fa fa 00 00 00 00 00 00
  0x604000000280: fa fa 00 00 00 00 00 07 fa fa 00 00 00 00 00 00
  0x604000000300: fa fa 00 00 00 00 00 00 fa fa 00 00 00 00 00 00
=>0x604000000380: fa fa 00 00 00 00 04[fa]fa fa fa fa fa fa fa fa
  0x604000000400: fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa
  0x604000000480: fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa
  0x604000000500: fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa
  0x604000000580: fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa
  0x604000000600: fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa fa
Shadow byte legend (one shadow byte represents 8 application bytes):

The reported instruction falls within ChainedFixups::validLinkedit(),
identifying the chained fixups validation routine as the location of the
detected violation.

Chained fixups metadata contains offsets and structures used to interpret
pointer fixups within Mach-O images. Validation must account for both the
location of each referenced structure and its complete size relative to the
available backing data.

The ASan classification confirms an out-of-bounds heap access. The full
sanitizer report, including the access type, access size, and allocation
stack, would be needed to determine the precise nature and extent of the
violation.

Impact

The instrumented process terminated after ASan detected the invalid heap
access.

If the same condition is reachable in a production Mach-O validation path,
malformed chained fixups metadata could cause unexpected process
termination.

The supplied excerpt does not establish whether the operation was an
out-of-bounds read or write. Heap corruption, information disclosure, and
arbitrary code execution remain unconfirmed.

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
