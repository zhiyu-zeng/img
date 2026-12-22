---
title: APPLE-SA-12-21-2026-11 watchOS 26.6.2
source: https://seclists.org/fulldisclosure/2026/Dec/69
source_host: seclists.org
clip_date: 2026-12-22T16:11:51+08:00
trace_id: 278a4e91-a374-41e6-b7d2-71e4ff098dbb
content_hash: 931446c51961b34e32a31ddfd25e234d13d02256b4af9665fde88f6fa6189204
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
notion_page_id: 43e75244-d011-81b1-a96f-f155afe4ed8a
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

## APPLE-SA-12-21-2026-11 watchOS 26.6.2

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:57:37 -0500  

* * *

```sql
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-11 watchOS 26.6.2

watchOS 26.6.2 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150291.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: Apple Watch Series 6, Apple Watch Series 7, Apple Watch
Series 8, Apple Watch SE (2nd generation), and Apple Watch Ultra
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

Instructions on how to update your Apple Watch software are
available at https://support.apple.com/kb/HT204641

To check the version on your Apple Watch, open the Apple Watch app
on your iPhone and select "My Watch > General > About".

Alternatively, on your watch, select "My Watch > General > About".

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoYwACgkQ4Ifiq8DH
7PWgNw//bSCSFYTea0CBkUrzumd2Vu+FoxpDYzNzYhaLvYc+fZKYGPjc5z6a8WG9
cAek+zy7qDeIH/mav7NEPp6ODrf3J16OXJFFIufYJLx9hviGJI5QV//Jj2XCGG0i
i+ayJZjCRA5J4Dl9mVoxDWumgpquAJ5bDC3n4kJ6qpQ1fyp0RGRiMFuULH1hAI2y
EcLfpg1nsA93IGTZA5Yi7u8XfYJUDhghkwyDyyrBtySOg7Z20YhZ4TXfFRoceZpE
OtaDwZL8RQw/2u7cXyJIZZS1uvpC9ZdoGwbgHKxYLUkMEYr519G11fwBUIvVyalx
3yzu+cG58KFQmGjSNOrpyF77YJB5AkkSAWnxaaBg+JhheWg1G/x8I+VP+FwCOWbA
DP0pa6YsUljJksmOf0MMladKcv1rX342Yd8Sc7IiQTnqhF1IHXomLe4lnSusOYyi
IySq/GVNG8U3DMPu+gJbGjI0YEEJ3VNDgV4nvmjRXwvUBX0Ewt3BnSeV8Sbxde2N
pbwB3EBAYnkVH8mSZzTCZ37OGxldNtfA+ItEtbeKtNJhGo1p2wNgM1fTv74yg6Z1
Ww0lwe2JMgy4UgnZJxyiU/WFUgS2VQaAyIx7e5dLzM+8I60/s0hu3eEC1TQB6qGC
vwqXfGdhr0OwIr4oBrqE7HPrg6MEQGjakhLigpbmr6kXDptYnEY=
=JCQN
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-11 watchOS 26.6.2** *Apple Product Security via Fulldisclosure (Dec 21)*
