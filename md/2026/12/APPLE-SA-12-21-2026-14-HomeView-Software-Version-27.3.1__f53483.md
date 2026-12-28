---
title: APPLE-SA-12-21-2026-14 HomeView Software Version 27.3.1
source: https://seclists.org/fulldisclosure/2026/Dec/72
source_host: seclists.org
clip_date: 2026-12-28T09:43:39+08:00
trace_id: 72184876-5f86-4f7d-a9cc-133b5f2640cc
content_hash: ed427b86cac0ec1da472f4abe65908ca8d4eafcefcb55badc644336a81ead812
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
notion_page_id: 44475244-d011-8188-8002-eee53f43bbd7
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

## APPLE-SA-12-21-2026-14 HomeView Software Version 27.3.1

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:58:45 -0500  

* * *

```scala
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-14 HomeView Software Version 27.3.1

HomeView Software Version 27.3.1 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150294.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: Apple HomeView
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

WebKit
Available for: Apple HomeView
Impact: A website may be able to determine a user's IP address with
Private Relay turned on
Description: An information disclosure issue was addressed with improved
state management.
WebKit Bugzilla: 336615
CVE-2026-145443: Talal Haj Bakry and Tommy Mysk of Mysk Inc. @mysk_co

Apple HomeView automatically installs software updates by default.
Instructions on how to manually install Apple HomeView software
updates are available at https://support.apple.com/149085.

To check the software version on your Apple HomeView, open the
Settings app and choose General > About.

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoeYACgkQ4Ifiq8DH
7PW7UQ//TAHqqNBbe/AnSbf8YdJUlc5/yYV1LwWQaLNi9JQn9KWCzo5K1C9tF5Z8
r+MzIDTe85yhJCibt+a6uOSYFxfAGNGzl3xqZEIHBUzBr3vUKB4jp7JI5wFyu7RD
W9FzUBg1pgZ2CyHrU43SF3w8vMgP+qjye5XXga8PMHEoKL9CQGnDeRXF2DY55eY2
Nu8iV7cnsFzMMu4KH178zmJ7NdDojcHhydMiLA1i0fVWB3riBTuu4rxFkDLSNE8n
Mlo5ebXYvwlS5qtFIFPAm2qELyPh7u71avrQiYYZTumxWl5I2vJPHLGQVw1WZQNC
v40mD7WMutC0QcWAkrDOOmTpa3ZRaaFoXMLznGoO68r0tXI/rYhWCnGUnTAPfW9y
sQUwACtgJMcE8VbG+lg0x7RpLVHY8DKKMd5M78VqmBi/Avn7CIMJsVn3+aHgPGea
RXwk9yilRcoAjWfajs0BH0ol5FBKeNyOMKXpDkWiZLtT1OQ98wF64r2XmPLHIHgZ
4v6ohPIkG/l0TEfVt9vzOP5crNoT9h/TplGiCgyxcKPiQYGzTEqWVSKBBhNB+6+J
ws2oCut+Lnv7knWU2yMKfs/jiJGsDZhK5kvsa4KoaKnWtLR421A3nM3S3+MGVXDp
XItHzA/YdVbMFKzpe54PqikivuIe+bCRXd5npEdAdUbQNrCKUP0=
=sk+u
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-14 HomeView Software Version 27.3.1** *Apple Product Security via Fulldisclosure (Dec 21)*
    -   <Possible follow-ups>
    -   [APPLE-SA-12-21-2026-14 HomeView Software Version 27.3.1](https://seclists.org/fulldisclosure/2026/Dec/77) *Apple Product Security via Fulldisclosure (Dec 21)*
