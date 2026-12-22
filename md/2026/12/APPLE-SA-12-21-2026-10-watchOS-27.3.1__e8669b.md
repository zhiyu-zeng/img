---
title: APPLE-SA-12-21-2026-10 watchOS 27.3.1
source: https://seclists.org/fulldisclosure/2026/Dec/68
source_host: seclists.org
clip_date: 2026-12-22T16:11:30+08:00
trace_id: 91754363-ef5b-4f53-932a-229efe9edb1d
content_hash: f7b36f4771b1f8c8862977875d83e07b5640f3fc30b6252f67d87cf95705a356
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
notion_page_id: 43e75244-d011-8192-ad1b-df0db6580de1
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

## APPLE-SA-12-21-2026-10 watchOS 27.3.1

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:57:23 -0500  

* * *

```sql
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-10 watchOS 27.3.1

watchOS 27.3.1 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150290.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: Apple Watch Series 9 and later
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

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoXsACgkQ4Ifiq8DH
7PU6lA//bgWO7HnF2NIoKR25hJPNVQNJgUeajN6IUwEvSqmPAiFNM2hHy8k8enfn
S8vlYcyxHdtU2tu11gaJdHy9VraJK2tD2TsM9K+VvADJLCG4xsiHQE53+edyOrhB
zjH2Z1HIk5CVtdBzZHz7mVbVzbudhOsHqrBJU1ZijGC8eddcZo58hBSWCbYo11Dn
XT+tk6239XAD7KAcuXs5d+dTkvji02VtMGOjK9Wx/frYXRCLZlkz9YAAuXH6f1gh
b4AdrSmI1khcYexmvdYEh4GDH5FgHIIgUP9/27xhTH7hktlMgG1L+7mAnNNTKUab
c+zxeHTEUDEqtstjI3QhOeDElzrRAPz406L6iJOftK5YZv2xSIQQTkU1Yy6tdh/U
S+8MuRE92eADlun2l2KyhW90tqRlxRVKwf0joO5tsTq8Gc+uu3mxHtcljm/H2JG1
ZGaOP64gNPXZz6NOnBrm9mu5kYQgr/rIi2yiR7mTW3IkAsMidOnYX3DhT4zZ6GsK
JsS4UkVbQiGuscUIPmxFRJSoj5GNKlX2v95zQn50Q3nUXrEu6d0mFEyIZxVslCy+
HlvmgDuxgSOHDnerbP89dUYc/VC0fEWpPL+qyL1GFu3ndpEqI5q0BkM51tyjbAx4
F9e3zwAM/ZYEJz2ERuJX2GgjXrnze/I1UgXzJXkPgmEovgjxdqY=
=dC4Y
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-10 watchOS 27.3.1** *Apple Product Security via Fulldisclosure (Dec 21)*
