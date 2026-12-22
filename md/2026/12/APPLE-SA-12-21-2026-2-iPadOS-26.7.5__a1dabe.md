---
title: APPLE-SA-12-21-2026-2 iPadOS 26.7.5
source: https://seclists.org/fulldisclosure/2026/Dec/60
source_host: seclists.org
clip_date: 2026-12-22T16:08:19+08:00
trace_id: 8429dfd5-69a6-421a-ade7-283948e30798
content_hash: bf9d7db564898b87a9a72db777f5cf37d7bca2c438989aed633f86b1542e0d39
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
notion_page_id: 43e75244-d011-8134-b693-d95e85ba7346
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

## APPLE-SA-12-21-2026-2 iPadOS 26.7.5

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:54:24 -0500  

* * *

```sql
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-2 iPadOS 26.7.5

iPadOS 26.7.5 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150282.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: iPad Pro 12.9-inch 3rd generation, iPad Pro 11-inch 1st
generation, iPad Air 3rd generation, iPad 8th generation, and iPad mini
5th generation
Impact: An attacker in a privileged network position may be able to
intercept network traffic
Description: A certificate validation issue was addressed with improved
certificate validation.
CVE-2026-114015: Substrate, with subsequent reports from OpenAI Codex
Security - Jeffrey Crowell, Tyler Nighswander with Anthropic Research,
Katherine Joan Leaver

This update is available through iTunes and Software Update on your iOS
device, and will not appear in your computer's Software Update
application, or in the Apple Downloads site. Make sure you have an
Internet connection and have installed the latest version of iTunes from
https://www.apple.com/itunes/

iTunes and Software Update on the device will automatically check
Apple's update server on its weekly schedule. When an update is
detected, it is downloaded and the option to be installed is presented
to the user when the iOS device is docked. We recommend applying the
update immediately if possible. Selecting Don't Install will present the
option the next time you connect your iOS device.

The automatic update process may take up to a week depending on the
day that iTunes or the device checks for updates. You may manually
obtain the update via the Check for Updates button within iTunes, or
the Software Update on your device.

To check that the iPhone, iPod touch, or iPad has been updated:

* Navigate to Settings
* Select General
* Select About.
* The version after applying this update will be "iPadOS 26.7.5".

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoL4ACgkQ4Ifiq8DH
7PW/kw//Zk1TdDD9PDgV2jHSKMbQt3NLjqo0d1pvYdoAsha30sZtN5t9qGZcrTp8
7eBVm80he6a82qhWxZVuLPcbjTr1PfhTZAAIF4UvGQpdSzMrEnnulCc8/PwEsywF
Qc/qm4hMB6+IDWRPxsbcCUkzm2voYIrJzYME3J9VBT45J12ZiSYk7E39L90ZV1e+
4ZnJd3Wg8gmH/MwR3fkDoangic0sdq5rIYCKBpXYLNIKg74bbZipq+WqSfRARKDw
dmc7Xa9iff649VkZiEfoazhinC+Erknj41aS2e2NLjWRJDifpHMZ0RmWg5c2dNPT
n2XPOwJFSe3TULYsy8slyjCnGyptPSKxIP7+j3WK4oC75wRqZ6Zguwc2kIWyKPEk
b3WEE9D9wMGQlRai+SbZZHB9Byv4hAqkNCmXhq66CJa/HCjgzvVsjo1s79mbeySt
EGi+1+egCTgNCEMW7nlSLXA3x2aAijqkWOVSezbYo9asjcBdPtsN28NS+ykXD864
wgHKXRvD+EZKl+ZwmUzY6MUKws+d6w9++IugMHrj8xXRhEaXdQMQe+0bdcNipMiD
sF2soWJ/I4R8eLH/OJMluqA3B3VHIHx2ls7pLVICg/otw8IsTn2+nx51/tqIaNAs
HEGOtgr+pFlFwVCgrXy+x5jQ2JdoSG04CWFwZJjbsywpLio/N9o=
=ShTh
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```
