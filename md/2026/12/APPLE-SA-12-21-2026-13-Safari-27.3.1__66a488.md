---
title: APPLE-SA-12-21-2026-13 Safari 27.3.1
source: https://seclists.org/fulldisclosure/2026/Dec/71
source_host: seclists.org
clip_date: 2026-12-22T16:12:32+08:00
trace_id: 5efe3d5b-c494-4fd7-afd6-ab75660b8f38
content_hash: 3299409844e1ae54e86dc76f9f32f8cfd4db56e70e4232d3df2aaf3eda7b3369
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
notion_page_id: 43e75244-d011-819d-aac0-d16a08b6e08d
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

## APPLE-SA-12-21-2026-13 Safari 27.3.1

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:58:27 -0500  

* * *

```python
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-13 Safari 27.3.1

Safari 27.3.1 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150293.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: macOS Sequoia and macOS Tahoe
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

WebKit
Available for: macOS Sequoia and macOS Tahoe
Impact: A website may be able to determine a user's IP address with
Private Relay turned on
Description: An information disclosure issue was addressed with improved
state management.
WebKit Bugzilla: 336615
CVE-2026-145443: Talal Haj Bakry and Tommy Mysk of Mysk Inc. @mysk_co

Safari 27.3.1 may be obtained from the Mac App Store.

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspodMACgkQ4Ifiq8DH
7PXiDw/+OPdnjrrZvrIzUXXjBuCC6dNE8Par+NnA4KrQDU1HA+H5DJhbebVtm2U7
/8JV3L/RFP+6qwtpTHUy0hKNN3y/XpJKJ0KYQD2hO3oDxCxeFDI3cuu72VKJzGSf
Ngl6FbS/tBpBvIK3tDb5ulnAdnk6air48zer0L37O8Sqw6urGv9yyvCDcK0H/LGo
jSOs8BC6Nc15qxcodh0913hfXuzT3jb0L8IjSd1wv8mhwoJd26vrBwnqpGwPxEO0
T9I0grIpqtj8AmWTNo0BG7STp4QwgdfaNIZDGCW0HfSQd5UGR7EZSn+u6GbFUT+v
ogeo7sfpBsOO1ShET33Yrs/G3HZeLSZKiy3jIv1tPvSMNf2kDFuqx3ZiegsjYtRa
t9oMoGJRWovLdXsNUQrI6d6EuBJ4ISC1NoRc8c/x/RDzTFEG5nnOVgzzG1Z8DYEu
h95MBtjMTFoGdtxH79a3oqx2cQC2gRXPFcofWEJSjDAlwSEt2JLi1mPjBmEjQTJX
RT+/hk53YXSkEQXWsr/cKahp4luNisk+Pxh9TCCtrBkbPKDmfxkJ7QXPmkkIkmc9
AU0iGN9ErgZUKNsGvADPCm1YAfhB7bA7fvLWhQXI0+oMGNAJXpWxBloYndpKpvoe
XqUZk1D3HZBVyy4UUndzZGRiugudEEv1+cG+pv/CU5VYfx/8zzQ=
=ShkL
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-13 Safari 27.3.1** *Apple Product Security via Fulldisclosure (Dec 21)*
