---
title: APPLE-SA-12-21-2026-6 macOS Tahoe 26.7.5
source: https://seclists.org/fulldisclosure/2026/Dec/64
source_host: seclists.org
clip_date: 2026-12-22T16:10:14+08:00
trace_id: 75bc6c5a-d5eb-4939-bf63-da45481c85c3
content_hash: 4e77751c20ec7a71e784d7e88e0b21526a9b6c178b7b599fba826fc3341159df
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
notion_page_id: 43e75244-d011-8196-8d3d-f2ebce9b49bd
ioc:
  cves:
    - CVE-2026-114015
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## APPLE-SA-12-21-2026-6 macOS Tahoe 26.7.5

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:55:49 -0500  

* * *

```swift
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-6 macOS Tahoe 26.7.5

macOS Tahoe 26.7.5 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150286.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: macOS Tahoe
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

macOS Tahoe 26.7.5 may be obtained from the Mac App Store or
Apple's Software Downloads web site:
https://support.apple.com/downloads/

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoSMACgkQ4Ifiq8DH
7PX4EA/7BhDaC3Gb0dU+2c+VRsVLNIaXUFgFsogVcFE9MqiFOuzGlRYy3ZZK/Dgh
l2N3a9JA31VmJpIOUSUwe1a22rE05TxdGS9vF4MnMmOp2dAPJj3A0yXbzurNjhrB
KmdAQClOhtgCVfEbIJq4PwhzQGAjM/NltJ2kOWbYVQFZmzsJMCx2Tz8nYEfoCHBt
Mtk9OmAgP42TKaZ0XRbNf8IHBrPkLfqPMvaFjmbyC1QZ4gvbM9dk1QGyVK0/OVhT
Q30nAAD3tneb/Vvp/DkkxEQ9XjclDTNTchZBG6GOtwPxSSXHfSGQV2QTpc2oIxhB
4Vl0JgVvk8WfH3Lmdne8VSc68C0UB2MQyFKLgRIqdnltp7ZfV/1QJbUwoWAKfj6e
dnMAed1i/A3TunITl2asfIuKKCMBe2K4IxNzTXrc/ZX7JIEVzkvqKasb/ZQbQ39J
jW+4W2MuH9celylRcV0GSEifORnDkbisMMKoE9B3WGLPtVsKCRvjnx5dlt2LkhrH
gQWESq20GMbLhHFUJJ0iPVj2WyEPBH7eetRLdE/AQdIMrZz+hW1TZmKAF9d119sh
NJWOhfD2uS8ZwLWzRa8ilFs/4rBaihb07yy6FTZ4ZVUjgcTOS3lJJOyxKOZ3Na+h
mDdBq/SEDiJiq6nz+X7wYgaUP55yQnPCOmRpab0yTg1MNWiUf2U=
=p51t
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-6 macOS Tahoe 26.7.5** *Apple Product Security via Fulldisclosure (Dec 21)*
