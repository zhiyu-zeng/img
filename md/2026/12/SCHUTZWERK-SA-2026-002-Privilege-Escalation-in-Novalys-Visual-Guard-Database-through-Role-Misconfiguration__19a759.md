---
title: "SCHUTZWERK-SA-2026-002: Privilege Escalation in Novalys Visual Guard Database through Role Misconfiguration"
source: https://seclists.org/fulldisclosure/2026/Dec/79
source_host: seclists.org
clip_date: 2026-12-28T09:44:48+08:00
trace_id: f20fbfe7-ed12-401a-8714-494db26c3bed
content_hash: c8d51727c27c7cf908ce9f37b7a175a8bcc95fc68cc59b970893826a953a2fa5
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
notion_page_id: 44475244-d011-81bd-a2ef-efbb74ebccc5
ioc:
  cves:
    - CVE-2026-1955
    - CVE-2026-1956
  cwes:
    - CWE-732
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## SCHUTZWERK-SA-2026-002: Privilege Escalation in Novalys Visual Guard Database through Role Misconfiguration

* * *

*From*: Jan Hüber via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Tue, 22 Dec 2026 16:38:59 +0100  

* * *

```
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA512

```

Privilege Escalation in Novalys Visual Guard Database through Role Misconfiguration

```
===================================================================================

```

Novalys Visual Guard before 2024.9 grants the database role 'vg_BasicAccess', which is intended to provide basic access for application users, full create, read, update and delete (CRUD) permissions on sensitive tables of the Visual Guard repository database, including 'dbo.vg_Credentials' and 'dbo.vg_UserProfileValues'. In deployments where applications access the repository database directly (Basic Mode), any database user with this role can read the password hashes of all users and modify or delete the credentials and profile data of other users, which allows privilege escalation. Because the 'Data' field of 'dbo.vg_Credentials' is deserialized by the Visual Guard application, this write access can also be used to exploit CVE-2026-1955. Version 2024.9 removes direct table access, but the stored procedures that replace it do not restrict users to their own

```
records, so a residual risk remains.

Metadata
========

* Affected product: Visual Guard
* Affected version: < 2024.9
* Vendor: Novalys
```

\* Problem type(s): CWE-732 Incorrect Permission Assignment for Critical Resource

```
* CVE ID: CVE-2026-1956
* CVE URL: https://www.cve.org/CVERecord?id=CVE-2026-1956
* CVSS 4.0 score: 8.9
* Advisory URL: https://www.schutzwerk.com/en/blog/schutzwerk-sa-2026-002/

Details
=======

```

The 'vg_BasicAccess'\[0\] role, designed to provide basic access to application users, is configured with full CRUD (Create, Read, Update, Delete) privileges on sensitive tables such as 'dbo.vg_Credentials' and 'dbo.vg_UserProfileValues'. This includes access to

```
stored password hashes and user identity data.

Risk
====

```

Due to the absence of row-level security, any database user who is assigned the

```
'vg_BasicAccess' role can:

```

\* Read, modify, or delete all entries in the 'dbo.vg_Credentials' table, including hashed

```
  user credentials.
```

\* Modify the 'Data' field within 'dbo.vg_Credentials', a field that is deserialized in the

```
  Visual Guard application.
* Alter user profile values such as usernames and email addresses.

```

In the worst case, when chained with CVE-2026-1955, an attacker can achieve remote code execution (RCE) by injecting malicious serialized objects into the 'Data' field within

```
'dbo.vg_Credentials'.

Solution/Mitigation
===================

```

Update to Visual Guard version 2024.9 or later. This version removes direct table access for the 'vg_BasicAccess' role and thereby partially mitigates the vulnerability. However, a residual risk of privilege escalation remains, as the stored procedures that replace the direct table access lack Row-Level Security (RLS) and do not prevent users from modifying

```
records belonging to other users.

```

If Visual Guard is deployed with direct repository access (Basic Mode), full mitigation requires the implementation of Row-Level Security to ensure that users can only modify

```
their own records.

```

Do not use Visual Guard in Basic Mode\[1\] with direct database access. Use Private Mode instead, in which applications communicate with the VG Identity Server and do not need

```
direct access to the repository database.

Timeline
========

* 2026-01-28 Vulnerability discovered
* 2026-02-06 Requested vendor security contact
* 2026-02-06 Shared technical details with vendor
```

\* 2026-02-24 Response from vendor and coordination of meetings to discuss remediation

```
* 2026-03-09 Meeting to discuss remediation and further timeline
* 2026-06-26 SCHUTZWERK retested intermediate fixes and provided feedback
* 2026-08-24 Retest of a beta version containing additional fixes
```

\* 2026-10-12 Vendor informed SCHUTZWERK of the patch release (version 2024.9)

```
* 2026-12-22 Advisory released

Credits
=======

The vulnerability was discovered by:

* Marvin Louis of SCHUTZWERK GmbH
* Jan Hüber of SCHUTZWERK GmbH

Footnotes
=========

```

\[0\] [https://docs.visual-guard.com/docs/visualguard/database-roles/vg_basicaccess/](https://docs.visual-guard.com/docs/visualguard/database-roles/vg_basicaccess/) \[1\] [https://www.visual-guard.com/EN/business-application-security/visual-guard-architecture.html](https://www.visual-guard.com/EN/business-application-security/visual-guard-architecture.html)

```bash
-----BEGIN PGP SIGNATURE-----

iQJOBAEBCgA4FiEEgLsg7Oj/wY3LSF87GrXfkTIXLrsFAmsqd28aHGFkdmlzb3Jp
ZXNAc2NodXR6d2Vyay5jb20ACgkQGrXfkTIXLrsS1Q/7BStZbr+dNS6+olSoxaqi
Pbj6xiWt7PY9T8sqLqxvhCh3TTks9MnLN2YZTgpQkQQNlFIuIt2cFNyYlji0iHH8
oJjGBzTL6M86EongTh8D4WAKLZkUPVxKbAZb4FjrahH7bDSIxGiRys9AyTCj4I2S
3WSM+aSAg6I/v2MYyGhsdcHq5zKnTgEHz3f/Wew3+6sb259ezLztlsxo7yF4LLic
ShXL5B/PEropbC8GHab5ou/nLhs381E6aHTw/naRn9x6BilDp7TX+2fPi36Oy9DV
dJEHYCojDpMqXWuLlNrITs0r+syACJDK4t4oB3GARi5xkF7Kxt/mLW90102yBsoC
vaefqckqST19DZpRloBYkpH0Tmrqsa5sQJhJC7QefPnFLQWt7ELsR2+W8t+fTgWi
LiyLdnWTRIrNl9scMMtuRlGumhNM9DyEvY0jyOniddTg0WisPLcWP5dmVhU1xPIp
vcG0H08HwiCRSWuqkENkhozzGHHyaDg2yIH5giTChYZvEeF8K15x5fJuz+lx65hU
Loty8HGP9ZEgASE+AWQditx3jwThXvSR8KwlKETil5iwxKdqRiiuIyF8eNLv85jd
UbGX8KwWQqFclQCZNsjKRttP9jTzpqo+QwOrl01lV70I9Hv59l25MUSqsXZyAI8d
nyIhWOTeqoRtR0mkKmuFzMw=
=gDcv
-----END PGP SIGNATURE-----

--
SCHUTZWERK GmbH, Pfarrer-Weiß-Weg 12, 89077 Ulm, Germany
Zertifiziert / Certified ISO 27001, 9001 and TISAX

Phone +49 731 977 191 0

advisories () schutzwerk com / www.schutzwerk.com

Geschäftsführer / Managing Directors:
Jakob Pietzka, Michael Schäfer

Amtsgericht Ulm /  HRB 727391
Datenschutz / Data Protection www.schutzwerk.com/datenschutz

```

**Attachment: [OpenPGP_signature.asc](https://seclists.org/fulldisclosure/2026/Dec/att-79/OpenPGP_signature_asc.bin)**  
*Description:* OpenPGP digital signature

```
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
```
