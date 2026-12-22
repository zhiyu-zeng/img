---
title: APPLE-SA-12-21-2026-12 visionOS 27.3.1
source: https://seclists.org/fulldisclosure/2026/Dec/70
source_host: seclists.org
clip_date: 2026-12-22T16:12:14+08:00
trace_id: 5b493af3-4b02-4127-9850-cc5a29006022
content_hash: e046dec01c82b3800412ee3bd662ba3e79bb010e40cbbac9d53ba1fb21048cd6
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
notion_page_id: 43e75244-d011-818b-b308-d04717893855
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

## APPLE-SA-12-21-2026-12 visionOS 27.3.1

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:57:51 -0500  

* * *

```python
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-12 visionOS 27.3.1

visionOS 27.3.1 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150292.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: Apple Vision Pro (all models)
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

WebKit
Available for: Apple Vision Pro (all models)
Impact: A website may be able to determine a user's IP address with
Private Relay turned on
Description: An information disclosure issue was addressed with improved
state management.
WebKit Bugzilla: 336615
CVE-2026-145443: Talal Haj Bakry and Tommy Mysk of Mysk Inc. @mysk_co

Instructions on how to update visionOS are available
at https://support.apple.com/kb/HT214009

To check the software version on your Apple Vision Pro,
open the Settings app and choose General > About.

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspocIACgkQ4Ifiq8DH
7PVeNQ//dWRWStRR4sTujF2tPLKs7FknXr1/CsDlMbCBvXSOLwp2Jl056Zr6hTLG
/KlCzYUY4BW4Rh34lYFgIUqsmpcefIHj32cJeXcKs4BRC0DVZ/iXTd2TBdc3gNu7
NlqJ0pfDex8N580IYNkQtg6hU5wt5ss7XVMcQ1Xvhv1N7k4k4NWeBq2BGsZys+2r
U4oWRkItmeXOqniQ9TpwqWNx7+0ZaWUN14+vWzHSuylr3AzpWZM4htlhkWfGtZUJ
GvK/r0vo+/iXswc+mhLhXBRYGRjvtwhsBnsX0wlzQq3Mw4zLHn8a4+IZAb0A8Qor
Y6hnBMXA9kcCQNVh3qUqH9Ph4ikCGE9SitpgAXBRNhpTVHgAIZLnr2IhOYpVp8UR
hs41Wz6UehMdvtH3K3+MQeX9OkFNFZGYZVob+RNVYAQxe7w9yXfERxLeDRFZVANn
WUo8q0jq2P4FrWKCd3Y3Z2SH5A6G32zlrtNcUQbGfbVw7JZYnZEgWRCu6XMwxR2j
uXMcfURNIgACHovOH/41EIp2ttlgQwRUeLxOaog/8FlHBscJq0NvSM7RSLcV7K+/
OfHjcuOf3NWMEdSUMSHx8rpqXqV5X/kkL7q2EpRdChmqY2nT/q6m4RbbfTfPygU+
nnSYGQPd1x4BIRv5u/QehL0a3ogY3h5TGRoRU4x9nukOK6Fly1o=
=yq1r
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```

* * *

### Current thread:

-   **APPLE-SA-12-21-2026-12 visionOS 27.3.1** *Apple Product Security via Fulldisclosure (Dec 21)*
