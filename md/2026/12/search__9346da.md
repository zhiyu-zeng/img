---
title: search
source: https://kb.cert.org/vuls/id/691395
source_host: kb.cert.org
clip_date: 2026-12-09T04:31:06+08:00
trace_id: 2a813221-1eb8-44aa-a5b0-ae3e9d08104c
content_hash: d659c35095a9961421ef8072b446405923d58956bb8abda44599160071330976
status: synced
tags: []
series: null
feed_source: CERT/CC·漏洞公告
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-8100-98cd-e3c9a00d6ff7
ioc:
  cves:
    - CVE-2026-120505
    - CVE-2026-120506
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

### Overview

Heap-based buffer overflow vulnerabilities have been identified in multiple versions and releases of the orjson package. An attacker with the ability to influence data structures or values passed to `orjson.dumps()` can exploit these vulnerabilities by providing specially crafted nested arrays or NumPy float64 arrays to the affected versions of orjson. Successful exploitation could allow the attacker to cause denial-of-service through memory corruption and in some cases achieve code execution.

### Description

orjson is a performance-focused Python library for serializing Python objects as RFC-compliant JSON. It is distributed through PyPI and can be integrated into Python applications as a drop-in replacement for the standard library’s `json` module or used directly for JSON serialization.

**Heap Out-of-Bounds Write Vulnerabilities**: Two distinct vulnerabilities in affected versions of `orjson` can cause heap out-of-bounds writes during `orjson.dumps()` serialization:

1.  **Unchecked Array-Closing Writes (CVE-2026-120505)** - The compact serializer contains an out-of-bounds write vulnerability that can be triggered by serializing nested JSON arrays. The serializer checks the output buffer’s remaining capacity before writing each closing `]` character. However, these checks are implemented using `debug_assert!`, which is compiled out in release builds. Consequently, the serializer may write beyond the allocated heap buffer when processing sufficiently deep array nesting.
    
2.  **Under-Reservation for NumPy float64 Arrays (CVE-2026-120506)** - The `NumpyF64Array::write` implementation contains an out-of-bounds write vulnerability that can be triggered by serializing a NumPy `float64` array whose encoded output crosses an allocation boundary. The function reserves only `size_of::<f64>()`, eight bytes, for each element, even though the JSON text representation of a float64 value can require up to 24 bytes. Because the function does not perform a capacity check before writing each element, this under-reservation may cause data to be written beyond the allocated heap buffer.
    

### Impact

An attacker who can influence data passed to `orjson.dumps()` can trigger these vulnerabilities using specially crafted nested structures or by using NumPy `float64` serialized arrays. Exploitation depends on how the affected application uses orjson, including the serialization options and data types it supports. Successful exploitation can cause heap memory corruption, resulting in an application crash or denial of service. The reporter has also demonstrated the potential for remote code execution, which could compromise the confidentiality, integrity, and availability of an affected system.

### Solution

As of this disclosure, the vendor has not responded to multiple contact attempts or released patches to address these vulnerabilities. Note: several versions are impacted as published in PyPI and in the releases, see CVE records for details. CERT/CC recommends that organizations using orjson take the following mitigation steps:

**Interim Mitigations:**  
\- Implement strict input validation and sanitization for any data passed to `orjson.dumps()`, particularly data originating from untrusted sources  
\- Limit the depth of nested data structures before serialization (enforce a maximum nesting depth of less than 200 levels)  
\- For applications using NumPy serialization, validate array sizes and values before passing them to orjson with `OPT_SERIALIZE_NUMPY`  
\- Consider switching to alternative JSON serialization libraries that have addressed similar memory safety issues until patches are available  
\- Deploy orjson with minimal privileges and within sandboxed environments to limit the impact of potential exploitation

Users should monitor the orjson GitHub repository (https://github.com/ijl/orjson) for future security updates and apply patches immediately when they become available. Reporter has also created a fork [https://github.com/trailofbits/meteorjson/](https://github.com/trailofbits/meteorjson/) as well as the PyPi package [https://pypi.org/project/meteorjson](https://pypi.org/project/meteorjson) which attempts to resolve this issue.

### Acknowledgements

Thank you to Alexis Challande of Trail of Bits (alexis.challande@trailofbits.com) and OpenAI researchers for independently discovering and reporting these vulnerabilities. This document was written by Vijay Sarvepalli.

### Vendor Information

691395

[Expand all](#)

### Unknown

### Other Information

|     |     |
| --- | --- |
| **CVE IDs:** | [CVE-2026-120505](https://www.cve.org/CVERecord?id=CVE-2026-120505) [CVE-2026-120506](https://www.cve.org/CVERecord?id=CVE-2026-120506) |
| **API URL:** | [VINCE JSON](https://kb.cert.org/vuls/api/691395/) \| [CSAF](https://kb.cert.org/vuls/api/691395/csaf/) |
| **Date Public:** | 2026-12-08 |
| **Date First Published:** | 2026-12-08 |
| **Date Last Updated:** | 2026-12-08 17:39 UTC |
| **Document Revision:** | 1   |
