---
title: APPLE-SA-12-21-2026-4 iPadOS 17.7.12
source: https://seclists.org/fulldisclosure/2026/Dec/62
source_host: seclists.org
clip_date: 2026-12-22T16:09:22+08:00
trace_id: 3c681621-3134-49d0-9770-3258c0a2a524
content_hash: 4b8ad0361d4d3587355dfc868a2f25fe5595a044c958ebf675c67bd5179dfb9f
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
notion_page_id: 43e75244-d011-817c-92ce-cd3fd64ef5ac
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

## APPLE-SA-12-21-2026-4 iPadOS 17.7.12

* * *

*From*: Apple Product Security via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 17:55:01 -0500  

* * *

```sql
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA256

APPLE-SA-12-21-2026-4 iPadOS 17.7.12

iPadOS 17.7.12 addresses the following issues.
Information about the security content is also available at
https://support.apple.com/150284.

Apple maintains a Security Releases page at
https://support.apple.com/100100 which lists recent
software updates with security advisories.

boringssl
Available for: iPad Pro 12.9-inch 2nd generation, iPad Pro 10.5-inch,
and iPad 6th generation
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
* The version after applying this update will be "iPadOS 17.7.12".

All information is also posted on the Apple Security Releases
web site: https://support.apple.com/100100.

This message is signed with Apple's Product Security PGP key,
and details are available at:
https://www.apple.com/support/security/pgp/

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCAAdFiEEhjkl+zMLNwFiCT1o4Ifiq8DH7PUFAmspoOwACgkQ4Ifiq8DH
7PW31RAAnl/MsTESOTRTLM7HkoH6jv7uBcFO+L1kItaE6oE/33d/Pp7ukGh37wD9
0D6Zv7g9QgKC4DLVpniONbrAjUKJ6WhU38kK01PUfWswXv/nx74jBnW47f4a+FCA
fDMWZ69Obh8SPHMGYhPH5I9x3b14h+ZkHZreUISSQEK66D/gBVqahkvqn83eJsPd
ozjKbJE3olpussVpokZifah8MzjhxGm+wLJ/ezudtSTjuvddwB8TpOoeBJBk8grH
/a4BhDUUR9u2sfYneF72wq4ai9HMHfjanMiBvzq1kFh86HAQF6Z7/8gB3fZ7ph8C
jA+UBeXTmwuOHTcCU/24bwe3lOkRVzgcbH2i+iQ+WMC3+ktQpK78xgG9lMzx9HVs
qFJfE0akXrCX3wXQUCaZOV7AOVVkVJcS9gdg4aDHHDLz4x1ieYOtJTbi93WiTXr0
jOk6WmMTMGrD3sxrlJVKUEkZriDMl6KoS0imtD1w7W06/PRnsVKrOYwJ4kZisOTJ
Q2/jWBTkjEUUPUXl6Iq66b0VXpwmU2Orbh+1gyGVPBJbYA/Ohx1FShn3WgdHX007
7TZvukz9bMaJv/nS4Q+WuijO4MOuRvTNFqo4qTmiLc+Ylnlo/TFxtBvORe04jUQB
UT5PnqvbrHdLTtAkfzPLA+BOJaUCs6FL4WO2i4/aeIRhxjr7gD0=
=adHL
-----END PGP SIGNATURE-----

_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```
