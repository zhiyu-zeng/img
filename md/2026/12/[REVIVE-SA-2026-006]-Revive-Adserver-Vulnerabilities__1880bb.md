---
title: "[REVIVE-SA-2026-006] Revive Adserver Vulnerabilities"
source: https://seclists.org/fulldisclosure/2026/Dec/49
source_host: seclists.org
clip_date: 2026-12-22T15:29:48+08:00
trace_id: 34fc569f-e00e-4b11-aa06-6109ce713ac5
content_hash: 88927bae482c9f432c9d9e679d04edf1d04035adde23c5efda3f506e3529559f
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
notion_page_id: 43e75244-d011-814a-9ffa-d9d30d9a0b30
ioc:
  cves:
    - CVE-2026-133205
    - CVE-2026-133206
    - CVE-2026-138271
    - CVE-2026-138272
    - CVE-2026-93702
    - CVE-2026-93703
    - CVE-2026-93704
    - CVE-2026-93705
    - CVE-2026-93706
  cwes:
    - CWE-200
    - CWE-284
    - CWE-639
    - CWE-79
    - CWE-91
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## \[REVIVE-SA-2026-006\] Revive Adserver Vulnerabilities

* * *

*From*: Matteo Beccati <php () beccati com>  
*Date*: Thu, 17 Dec 2026 08:20:30 +0100  

* * *

```yaml
========================================================================
Revive Adserver Security Advisory                     REVIVE-SA-2026-006
------------------------------------------------------------------------
https://www.revive-adserver.com/security/revive-sa-2026-006
------------------------------------------------------------------------
Date:                  2026-12-16
Risk Level:            Medium
Applications affected: Revive Adserver
Versions affected:     <= 6.1.0
Versions not affected: >= 6.1.1
Website:               https://www.revive-adserver.com/
========================================================================


========================================================================
1. Cross-agency tracker access and takeover through tracker-edit.php
========================================================================
```

Vulnerability Type: CWE-639: Authorization Bypass Through User-Controlled Key

```ruby
CVE-ID:                CVE-2026-138272
Risk level:            Medium
CVSS Base Score:       5.4
CVSS Vector:           CVSS:3.0/AV:N/AC:L/PR:L/UI:N/S:U/C:L/I:L/A:N
------------------------------------------------------------------------

Description
-----------
```

HackerOne community member Philip Sørensen reported that a legacy code path in the tracker properties page loaded a tracker using the ID of the advertiser supplied in the request, while only access to that advertiser was checked. A manager could therefore view the name, description and settings of a tracker belonging to another agency, and by saving the form, rename it and move it under one of their own advertisers, removing it from the other agency's interface. Access to conversion data of another agency was not demonstrated.

```
Resolution
----------
```

The legacy code path has been removed, and saving the tracker properties now only uses the tracker and advertiser IDs that passed the access checks.

```swift
References
----------
https://hackerone.com/reports/4247648
https://github.com/revive-adserver/revive-adserver/commit/0ed0220f5
https://cwe.mitre.org/data/definitions/639.html


========================================================================
2. Reflected XSS in adlayer invocation colour settings
========================================================================
Vulnerability Type:    CWE-79: Cross-site Scripting
CVE-ID:                CVE-2026-93702
Risk level:            Medium
CVSS Base Score:       4.7
CVSS Vector:           CVSS:3.0/AV:N/AC:H/PR:N/UI:R/S:C/C:L/I:L/A:N
------------------------------------------------------------------------

Description
-----------
```

HackerOne community member mohamed ahmed reported that the colour swatches in the layer-style settings of the adlayer invocation code reflected the backcolor and bordercolor request parameters without escaping. A logged-in user opening a crafted link to the invocation page of an interstitial zone could execute attacker-controlled JavaScript in the administration interface. Interstitial zones can no longer be created through the user interface, but may exist on upgraded installations or be created through the API.

```
Resolution
----------
```

The colour swatches now HTML-escape the reflected values, in the same way as the corresponding input fields.

```swift
References
----------
https://hackerone.com/reports/4249532
https://github.com/revive-adserver/revive-adserver/commit/4818b07b6
https://github.com/revive-adserver/revive-adserver/commit/09467e4d5
https://cwe.mitre.org/data/definitions/79.html


========================================================================
3. XML injection in VAST delivery of Inline Network Video Ad banners
========================================================================
Vulnerability Type:    CWE-91: XML Injection
CVE-ID:                CVE-2026-138271
Risk level:            Medium
CVSS Base Score:       4.3
CVSS Vector:           CVSS:3.0/AV:N/AC:L/PR:L/UI:N/S:U/C:N/I:L/A:N
------------------------------------------------------------------------

Description
-----------
```

HackerOne community member Ahmet Komut (ahmet41) reported that the VAST wrapper generated for Inline Network Video Ad banners placed the banner's Ad Network VAST URL inside a CDATA section without escaping CDATA terminators. An advertiser user allowed to modify their own banners could add elements to the VAST response served in a publisher's zone. A crafted TrackingEvents block could be selected in place of the ad server's playback tracking URLs, suppressing its video event records and directing tracking requests to an attacker-controlled endpoint. The additional impression tracker URLs of these banners, which only managers can edit, were affected in the same way. This is an incomplete fix for CVE-2026-133206, which covered the other VAST banner types.

```
Resolution
----------
```

The Ad Network VAST URL and the additional impression tracker URLs of Inline Network Video Ad banners now have CDATA terminators split, in the same way as the other VAST banner types, so they remain data within the XML document.

```bash
References
----------
https://hackerone.com/reports/4246200
https://github.com/revive-adserver/revive-adserver/commit/d376dbe0d
https://github.com/revive-adserver/revive-adserver/commit/0b4b339e7
https://www.cve.org/CVERecord?id=CVE-2026-133206
https://cwe.mitre.org/data/definitions/91.html


========================================================================
4. Report scope field lists all agencies' websites to advertiser users
========================================================================
```

Vulnerability Type: CWE-200: Exposure of Sensitive Information to an Unauthorized Actor

```ruby
CVE-ID:                CVE-2026-93704
Risk level:            Medium
CVSS Base Score:       4.3
CVSS Vector:           CVSS:3.0/AV:N/AC:L/PR:L/UI:N/S:U/C:L/I:N/A:N
------------------------------------------------------------------------

Description
-----------
```

HackerOne community member Salvador Aguilar reported that the website list of the report scope field was not filtered for advertiser users whose banners were not linked to any zone. Such users were shown the names and IDs of the websites of all agencies, which were also accepted as report scope, writing their names into the generated spreadsheets. No statistics of other agencies were disclosed. This is an incomplete fix for CVE-2026-133205.

```
Resolution
----------
```

The website list now ignores the default zone link of banners, so that advertiser users only see the websites their banners or campaigns are linked to.

```swift
References
----------
https://hackerone.com/reports/4260588
https://github.com/revive-adserver/revive-adserver/commit/28a0fd769
https://www.cve.org/CVERecord?id=CVE-2026-133205
https://cwe.mitre.org/data/definitions/200.html


========================================================================
5. Zone deletion and banner activation permissions not enforced in the API
========================================================================
Vulnerability Type:    CWE-284: Improper Access Control
CVE-ID:                CVE-2026-93705
Risk level:            Medium
CVSS Base Score:       4.3
CVSS Vector:           CVSS:3.0/AV:N/AC:L/PR:L/UI:N/S:U/C:N/I:L/A:N
------------------------------------------------------------------------

Description
-----------
```

The Revive Adserver development team found that the API did not enforce some of the permissions that managers can grant or deny to advertiser and website users. A website user could delete zones of their website while the zone deletion permission was denied, and an advertiser user allowed to modify banners could activate or deactivate them while the corresponding permissions were denied. Only objects belonging to the user's own account were affected.

```
Resolution
----------
```

The API now enforces the zone deletion, banner activation and banner deactivation permissions in the same way as the administration interface.

```swift
References
----------
https://hackerone.com/reports/4264891
https://github.com/revive-adserver/revive-adserver/commit/188b8c6b5
https://cwe.mitre.org/data/definitions/284.html


========================================================================
6. Cross-agency entity moves through automatic account switching
========================================================================
Vulnerability Type:    CWE-284: Improper Access Control
CVE-ID:                CVE-2026-93706
Risk level:            Medium
CVSS Base Score:       4.2
CVSS Vector:           CVSS:3.0/AV:N/AC:H/PR:L/UI:N/S:U/C:L/I:L/A:N
------------------------------------------------------------------------

Description
-----------
```

HackerOne community member Ryotaro Imamura reported that users linked to accounts of more than one agency could have the access checks of a single request performed against different accounts, as the active account was automatically switched to the one owning each checked object. A manager also linked to a read-only advertiser or website account of another agency could move banners, campaigns and zones between agencies, and copy the delivery rules of a banner onto banners and campaigns of any agency on the installation, including agencies they had no access to. The names of the destination campaigns were also disclosed. The same applied to some API methods.

```
Resolution
----------
```

The active account can now be switched automatically only during the first access check of a request, and only to an account of the type required by the page or API method. The banner move and delivery rule copy actions now always check access to the destination, and moving a zone requires a manager account.

```swift
References
----------
https://hackerone.com/reports/4275437
https://github.com/revive-adserver/revive-adserver/commit/a8077750c
https://cwe.mitre.org/data/definitions/284.html


========================================================================
7. Cross-agency channels can be used in banner delivery rules
========================================================================
Vulnerability Type:    CWE-284: Improper Access Control
CVE-ID:                CVE-2026-93703
Risk level:            Low
CVSS Base Score:       3.1
CVSS Vector:           CVSS:3.0/AV:N/AC:H/PR:L/UI:N/S:U/C:L/I:N/A:N
------------------------------------------------------------------------

Description
-----------
```

HackerOne community member mohamed ahmed reported that the channels referenced in a banner's delivery rules were not validated when saved. A manager could reference a channel belonging to another agency in the delivery rules of their own banner, and then use anonymous delivery requests to infer, one condition at a time, the targeting rules of that channel. References to non-existent channels were also accepted. Modification of other agencies' data was not possible.

```
Resolution
----------
```

Banner delivery rules now only accept the channels available for the banner, i.e. the ones of its agency and of the websites it is linked to, both in the user interface and through the API.

```
References
----------
https://hackerone.com/reports/4250617
https://github.com/revive-adserver/revive-adserver/commit/e91155925
https://github.com/revive-adserver/revive-adserver/commit/20151a92f
https://github.com/revive-adserver/revive-adserver/commit/7e68a4239
https://cwe.mitre.org/data/definitions/284.html


========================================================================
Solution
========================================================================

```

We recommend updating to the most recent 6.1.1 version of Revive Adserver, or whatever happens to be the current release at the time of reading this security advisory.

```

========================================================================
Contact Information
========================================================================

The security contact for Revive Adserver can be reached at:
<security AT revive-adserver DOT com>.

Please review https://www.revive-adserver.com/security/ before doing so.


--
Matteo Beccati
On behalf of the Revive Adserver Team
https://www.revive-adserver.com/



_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
```
