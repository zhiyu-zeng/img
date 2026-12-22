---
title: APPLE-SA-12-21-2026-5 macOS Golden Gate 27.3.1
source: https://seclists.org/fulldisclosure/2026/Dec/63
source_host: seclists.org
clip_date: 2026-12-22T16:09:55+08:00
trace_id: 29072589-f0b8-4783-acf6-4ee0d139d56b
content_hash: 5e44686256f61a7ccf23ad3092550a2cb2a3fc317bf107661625673411ae61e9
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
notion_page_id: 43e75244-d011-81da-bc0d-cde7faaabe07
ioc:
  cves:
    - CVE-2026-114015
    - CVE-2026-145443
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## APPLE-SA-12-21-2026-5 macOS Golden Gate 27.3.1

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:55:18 -0500  

* * *

```scala
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-5 macOS Golden Gate 27.3.1

macOS Golden Gate 27.3.1 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150285.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: macOS Golden Gate
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

WebKit
Available for: macOS Golden Gate
Impact: A website may be able to determine a user's IP address with
Private Relay turned on
Description: An information disclosure issue was addressed with improved
state management.
WebKit Bugzilla: 336615
CVE-2026-145443: Talal Haj Bakry and Tommy Mysk of Mysk Inc. @mysk_co

macOS Golden Gate 27.3.1 may be obtained from the Mac App Store or
Apple's Software Downloads web site:
https://support.apple.com/downloads/

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoQMACgkQ4Ifiq8DH
7PUCmhAAk/0POfKAiAVBleJ96udXGi0oyZ6sRZBOkgidfQrBnGbqVtvhfM0OTAFc
PbZ3uqPyAqMyxTeRwmvdR7Wxy0sQO3rs0bnUQvoWEVfJFZsIkhmOWf534DkbbKR2
qUFFaEbdaaU0vvWLJDXIi48r3oRknn3UVCPjrb9/h11PjHxvqT7L7nNbq97jHUKY
wvChwHXLYK8t/XGe4SZXQP3Pq3sJgf9Ylh6e6NVeDP7qu/3g1afxr0/fpKUE+ZDE
xaIUQP3X4VTLolLKyPO9XwLSqmawh0q3lAkaZQqTaLwpWWveR+ohQZZLOAa8XDiu
b2puhDz5WatXe/qACtwo9s/UGQ9KfKwdSapV17dbhPt7EuqlWPncEgrL6FxBVONv
19wSP0ZusXyfJ523oeYQGO2x1YYJqyg3nPzvGQt2UXNA3CTDx0OqMvTDZA+/hOgJ
JDXzTEs3cfmIb7huTfTdBllyr/zmrVOT24HiYJiKQ0GAVxCs4sy2Vb5ZOR3VvT6O
2Cihjq+Ga6c+4UisW7arndL+naz1UMvu+4wfEUusHnfF89V4Smy/ICtR/wgdZX4F
STNO7yKbvsaqRHwRHSLUcHZ5IQVywIfr1whQ0WeH7xjAneFlvILYW4OCcF2eLSRj
175tM1T3ID2Uv86YUgctk0rlWTgR2X0guDZxAoxL7v9ebBUHzpk=
=6s3k
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-5 macOS Golden Gate 27.3.1** *Apple Product Security via Fulldisclosure (Dec 21)*
