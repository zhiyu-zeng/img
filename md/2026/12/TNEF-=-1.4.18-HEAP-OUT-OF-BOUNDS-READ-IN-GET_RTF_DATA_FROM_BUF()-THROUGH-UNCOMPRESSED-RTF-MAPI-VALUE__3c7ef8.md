---
title: TNEF <= 1.4.18 HEAP OUT-OF-BOUNDS READ IN GET_RTF_DATA_FROM_BUF() THROUGH UNCOMPRESSED RTF MAPI VALUE
source: https://www.rcesecurity.com/advisories/cve-2026-103678/
source_host: www.rcesecurity.com
clip_date: 2026-12-28T23:58:38+08:00
trace_id: 3cf9da2d-ebd3-4186-9d19-70d85c0a5d67
content_hash: 3ed817bacf41414991fad2c754acc8dd9e35ee11a3c9bb1c87b68551a06f7038
status: synced
tags: []
series: null
feed_source: RCE Security·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44475244-d011-81a3-a0a2-ed51e9238eb0
ioc:
  cves:
    - CVE-2026-103678
  cwes:
    - CWE-125
  hashes:
    - ea99c969cb1abce5d5e31f865cfe269f089fb0fb
  domains: []
  tools: []
  techniques: []
---

## ADVISORY INFORMATION

-   **Product**: TNEF
-   **Vendor URL**: [https://github.com/verdammelt/tnef](https://github.com/verdammelt/tnef)
-   **CWE**: Out-of-bounds Read \[CWE-125\]
-   **Date found**: 2026-09-23
-   **Date published**: 2026-12-28
-   **CVSSv4 Score**: 8.7 (CVSS:4.0/AV:N/AC:L/AT:N/PR:N/UI:N/VC:H/VI:N/VA:N/SC:N/SI:N/SA:N)
-   **CVE**: CVE-2026-103678

## CREDITS

This vulnerability was discovered and researched by Julien Ahrens from RCE Security GmbH.

## VERSIONS AFFECTED

TNEF version 1.4.18 and below

## INTRODUCTION

TNEF is a program for unpacking MIME attachments of type “application/ms-tnef”. This is a Microsoft only attachment. TNEF stands “Transport Neutral Encapsulation Format”. Due to the proliferation of Microsoft Outlook and Exchange mail servers, more and more mail is encapsulated into this format. The TNEF program allows one to unpack the attachments which were encapsulated into the TNEF attachment. Thus alleviating the need to use Microsoft Outlook to view the attachment.

(from the vendor’s homepage)

## VULNERABILITY DETAILS

The TNEF MAPI RTF parser performs an attacker-controlled out-of-bounds heap read when processing an uncompressed RTF value. A crafted TNEF stream supplied via stdin can make the parser read beyond the RTF value and terminate with a heap-buffer-overflow. When body saving is enabled with `--save-body`, the over-read bytes are copied into the extracted RTF file, potentially disclosing adjacent heap contents, including sensitive data or pointers.

In `src/rtf.c:324-328`, after parsing the 16-byte RTF header, the uncompressed branch copies from the second header field instead of the payload and uses the attacker-controlled uncompressed size without ensuring the source contains that many bytes:

```c
if (magic == rtf_uncompressed_magic) /* uncompressed rtf stream */
    {
        (*out_data) = CHECKED_XCALLOC(unsigned char, (*out_len));
        memmove ((*out_data), data+4, uncompr_size);
    }
```

## PROOF OF CONCEPT

Supply the crafted TNEF stream to an ASAN build of TNEF:

```bash
printf '\x78\x9f\x3e\x22\x00\x00\x01\x03\x90\x06\x00\x24\x00\x00\x00\x01\x00\x00\x00\x02\x01\x09\x10\x01\x00\x00\x00\x14\x00\x00\x00\x10\x00\x00\x00\x00\x10\x00\x00\x4d\x45\x4c\x41\x00\x00\x00\x00\x41\x41\x41\x41\x00\x00' | tnef -K
```

AddressSanitizer reports a heap-buffer-overflow containing `READ of size 4096` at `get_rtf_data`, reached from `parse_file`.

## SOLUTION

The vulnerability was fixed upstream in [https://github.com/verdammelt/tnef/commit/ea99c969cb1abce5d5e31f865cfe269f089fb0fb](https://github.com/verdammelt/tnef/commit/ea99c969cb1abce5d5e31f865cfe269f089fb0fb)

## REPORT TIMELINE

-   2026-09-23: Discovery of the vulnerability
-   2026-09-24: Sent vulnerability details to project maintainer
-   2026-09-26: Maintainer response stating they’ll work on a fix
-   2026-10-01: CVE requested from RedHat (responsible CNA)
-   2026-10-01: RedHat assigns CVE-2026-103678
-   2026-10-01: Maintainer fixes this vulnerability in commit ea99c969cb1abce5d5e31f865cfe269f089fb0fb
-   2026-12-28: Public Disclosure
