---
title: Apple Inc -Stack-Based Out-of-Bounds Read in Mach-O Export	Trie Parsing
source: https://seclists.org/fulldisclosure/2026/Dec/92
source_host: seclists.org
clip_date: 2026-12-30T05:10:19+08:00
trace_id: 951c76b5-bed3-43e1-9dc4-32e4e7703208
content_hash: 428a3c5b4da44428999f8f3acbf0f69303fe32e738685d804d1195f6983d6a75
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
notion_page_id: 44575244-d011-81f6-bbfd-ce24baf84d59
ioc: null
---

## Full Disclosure mailing list archives

## Apple Inc -Stack-Based Out-of-Bounds Read in Mach-O Export Trie Parsing

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Mon, 28 Dec 2026 23:22:10 -0500  

* * *

```objectivec
Description

A stack-based out-of-bounds read was identified in the Mach-O export trie
parsing implementation during security testing.

The mach_o::GenericTrie::recurseTrie() function accessed memory outside the
bounds of the supplied input buffer while processing malformed export trie
data. AddressSanitizer detected a one-byte read beyond the valid stack
allocation and terminated the instrumented process.

The observed behavior is consistent with incomplete boundary validation
during recursive export trie traversal. The precise missing validation
condition requires confirmation against the corresponding source revision.

Technical Evidence

AddressSanitizer reported the following violation.

ERROR: AddressSanitizer: stack-buffer-overflow on address 0x00016b542a21 at
pc 0x0001048be6b0 bp 0x00016b542290 sp 0x00016b542288
READ of size 1 at 0x00016b542a21 thread T0
    #0 0x0001048be6ac in mach_o::GenericTrie::recurseTrie(unsigned char
const*, dyld3::OverflowSafeArray<char, 4294967295ull>&, int, bool&, void
(char const*, std::__1::span<unsigned char const, 18446744073709551615ul>,
bool&) block_pointer) const+0x820 (exports_trie_asan:arm64+0x1000026ac)
    #1 0x0001048bd3b8 in TrieHarness::run()+0x2ac
(exports_trie_asan:arm64+0x1000013b8)
    #2 0x0001048bced0 in main+0x270 (exports_trie_asan:arm64+0x100000ed0)
    #3 0x00018acd7dfc in start+0x1b4c (dyld:arm64e+0x1fdfc)

The sanitizer identified an invalid one-byte read within recurseTrie(). The
stack-buffer-overflow classification indicates that the accessed address
fell outside the bounds of an instrumented stack object.

Mach-O export tries encode exported symbol information through
variable-length node data and child references. Parsing requires the
implementation to validate each referenced node and metadata field against
the input buffer boundaries.

The reported violation indicates that at least one read exceeded the valid
bounds of the instrumented object. The supplied excerpt does not identify
the specific metadata field or offset responsible for the access.
Impact

The demonstrated violation results in termination of the ASan-instrumented
process.

If the same invalid read is reachable through a production Mach-O
processing path, malformed export trie metadata could cause an affected
application to terminate unexpectedly.

The demonstrated impact includes an out-of-bounds read and
sanitizer-detected process termination. Information disclosure, arbitrary
code execution, and production-level denial of service remain unconfirmed.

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
