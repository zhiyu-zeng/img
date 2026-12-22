---
title: "SCHUTZWERK-SA-2026-001: Remote Code Execution in Novalys Visual Guard through .NET Deserialization"
source: https://seclists.org/fulldisclosure/2026/Dec/47
source_host: seclists.org
clip_date: 2026-12-22T15:28:49+08:00
trace_id: 77bcbb6e-c567-46a2-a097-ca1c30b50f6e
content_hash: ecdb71a7f6d820fc70fac45294700c9740094cf4831cd2815c08129aca87f6ff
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
notion_page_id: 43e75244-d011-8197-87c0-c3e64a9577cc
ioc:
  cves:
    - CVE-2026-1955
    - CVE-2026-1956
  cwes:
    - CWE-502
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## SCHUTZWERK-SA-2026-001: Remote Code Execution in Novalys Visual Guard through.NET Deserialization

* * *

*From*: Jan Hüber via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Mon, 21 Dec 2026 15:50:33 +0100  

* * *

```
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA512

Remote Code Execution in Novalys Visual Guard through .NET Deserialization
==========================================================================
```

Novalys Visual Guard before 2024.9 uses the.NET BinaryFormatter to deserialize data retrieved from tables of the Visual Guard repository database. An attacker with write access to one of these tables can inject a malicious serialized payload, which the Visual Guard Runtime deserializes at application startup or during authentication. This results in arbitrary code execution on the client machine of every user who starts an application

```
secured with Visual Guard. Any database user with the basic application role
```

'vg_BasicAccess' has write access to the table 'dbo.vg_Credentials', which is sufficient for exploitation. In version 2024.9, the BinaryFormatter code path only remains in the legacy migration DLL (which is intended to be used only during migration procedures);

```yaml
systems become affected again if the DLL is present in clients.

Metadata
========

* Affected product: Visual Guard
* Affected version: < 2024.9
* Vendor: Novalys
* Problem type(s): CWE-502 Deserialization of Untrusted Data
* CVE ID: CVE-2026-1955
* CVE URL: https://www.cve.org/CVERecord?id=CVE-2026-1955
* CVSS 4.0 score: 8.9
* Advisory URL: https://www.schutzwerk.com/en/blog/schutzwerk-sa-2026-001/
* Vendor release notes:
https://docs.visual-guard.com/docs/update-list/update-list-visual-guard-2024-9/

Details
=======
```

The Visual Guard Runtime loads serialized data (e.g., 'repositoryData') directly from database tables (e.g., 'dbo.vg_Repository') during application startup and deserializes it using the.NET BinaryFormatter without any validation, sanitization, or schema

```
enforcement.
```

The.NET BinaryFormatter is known to be vulnerable to remote code execution due to its support for dynamic object creation, reflection, and unbounded deserialization of arbitrary payloads. When an attacker writes a maliciously crafted serialized payload to a database table, the application will deserialize it at runtime, triggering execution of

```
arbitrary code.
```

Exploitation requires write permissions to a database table containing serialized data that is deserialized by the client application during execution. Depending on the table with the malicious serialized data, the exploit is triggered at different points during the execution of the application. The database column 'repositoryData' in the table 'dbo.vg_Repository' is read at application startup, so the exploit is triggered immediately, before the victim has authenticated. However, write access to this table may be restricted depending on the database configuration. The table 'dbo.vg_Credentials' is always writable for database users with the basic application role 'vg_BasicAccess' and can therefore be used to attack users during authentication. The permissive configuration

```
of this role is tracked separately as CVE-2026-1956.
```

Visual Guard version 2020 was found to only support the.NET BinaryFormatter and is therefore vulnerable. In Visual Guard version 2024 before 2024.9, serialization is done using an XML formatter by default. However, the.NET BinaryFormatter is still used as an automatic fallback mechanism if a BinaryFormatter payload is found in a database entry,

```
making these versions vulnerable as well.

Risk
====
```

This vulnerability allows an attacker with write access to the database to inject malicious serialized payloads that execute arbitrary code on the client machine. It is a second-order deserialization attack in which the database acts as the delivery mechanism. The impact includes full compromise of the client environment, potential privilege

```
escalation, data exfiltration, and system control.

Solution/Mitigation
===================

Update to Visual Guard version 2024.9 or later.

Full remediation additionally requires:
```

\* Complete data migration: Ensure all legacy repositories are migrated to the XML-based

```
format using the migration DLL provided by Novalys.
```

\* Removal of the migration DLL: Upon completion of the migration, the DLL calling the BinaryFormatter is automatically removed. The removal of this DLL should be verified to ensure the insecure BinaryFormatter fallback mechanism is actually disabled. The migration deserializes all BinaryFormatter data within the database, so any malicious payloads already stored there are executed on the migration system. The migration should therefore be performed in a sandboxed environment that is isolated from sensitive data and

```
can be decommissioned upon completion.
```

There is no complete workaround. Until the update and migration are completed, restrict network access to the repository database to the systems that need it, and limit write permissions on tables holding serialized data (e.g. 'dbo.vg_Repository') to administrative accounts. This does not prevent attacks through 'dbo.vg_Credentials', which application

```
users must be able to write to.

Timeline
========

* 2026-01-27 Vulnerability discovered
* 2026-02-05 Requested vendor security contact
* 2026-02-06 Shared technical details with vendor
```

\* 2026-02-24 Response from vendor and coordination of meetings to discuss remediation

```
* 2026-03-09 Meeting to discuss remediation and further timeline
* 2026-06-26 SCHUTZWERK retested intermediate fixes and provided feedback
* 2026-08-24 Retest of a beta version containing additional fixes
```

\* 2026-10-12 Vendor informed SCHUTZWERK of the patch release (version 2024.9)

```bash
* 2026-12-21 Advisory released

Credits
=======

The vulnerability was discovered by:

* Marvin Louis of SCHUTZWERK GmbH
* Jan Hüber of SCHUTZWERK GmbH
-----BEGIN PGP SIGNATURE-----

iQJOBAEBCgA4FiEEgLsg7Oj/wY3LSF87GrXfkTIXLrsFAmspO7AaHGFkdmlzb3Jp
ZXNAc2NodXR6d2Vyay5jb20ACgkQGrXfkTIXLrvAMxAArKiv7kBdK5Q/QfVdqMNU
ygY66zzzCQtcuGEg8SIZObSDRUN7t7dBRZNZ0mW/cmbPhOHrkKdbeqUw4PKqDqC+
oKfvl/RMSVR37BcF8QafdFbl3QRw7sD7Fjq1EOzH0UQfF9MHGw40D3nDfG/cm7tN
EtlFWQ3Bir1jFxN3HJ5fk4syTdLNGvBUtAX9M3WcLR4UMTGJy9bdwoEaZzKXrmac
EIa0lKnUU1Ll3Kmq+u1epxDH1z1I1RI7q/E7UQdoYY4B2UQCAG3WC5KILv8BUgg4
ucKZfKimWbqfBtpHJ+w5R/XPkRE3RXj0goaQC8PWMTk/f6RfimQStWS492o7swL0
1spcacUCoyRdO1N4xQ+VZMqdNbrTL4JHpa63jELwz3F4AqwngN73jSk+ZGwEbmAE
xf/Y+FxSffqIgS3MF2eUx/Jclw1bNAy92k/hsvLwDeXBhOMwWApx9/++V9Y3YQP1
8AV0NfQtt6pnb6eb4c6hNeDCwCbqyySY+dW/VRY5kc2WD7jOQYvJJpS9xZKq8UxW
Iu8tEsGzCJzyG0dn38sEbytBi3yQSthc3NJ6MQTWKC1ibK8wc0KNaimZVy3bx2d5
7kJA8xqFY6ySP/wHvW6oc4hhCVl0hrK0xud3wcx/umGFGHOy7FNouUqNG7bfLoJh
qIMY8tBOW6g4oDLejJhmtNw=
=rPwJ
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

**Attachment: [OpenPGP_signature.asc](https://seclists.org/fulldisclosure/2026/Dec/att-47/OpenPGP_signature_asc.bin)**  
*Description:* OpenPGP digital signature

```
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
```
