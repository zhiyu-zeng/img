---
title: "Fwd: krb5-1.22.4 is released"
source: https://seclists.org/oss-sec/2026/q4/1159
source_host: seclists.org
clip_date: 2026-12-15T18:19:10+08:00
trace_id: 22de5504-2b3d-4300-9a3e-c07d5322140c
content_hash: 8738268b5963827561fd6caed4f2b50a4e34aa9b97d9ccb4978e564017b54528
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43775244-d011-8116-8cbf-cca74e6cbe52
ioc:
  cves:
    - CVE-2026-131917
    - CVE-2026-131918
    - CVE-2026-137717
    - CVE-2026-138338
    - CVE-2026-144713
    - CVE-2026-144714
    - CVE-2026-144716
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Fwd: krb5-1.22.4 is released

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Mon, 14 Dec 2026 23:26:07 +0000  

* * *

```sql
-------------------- Start of forwarded message --------------------
Date: Mon, 14 Dec 2026 15:54:24 -0500
To: kerberos-announce () mit edu
From: "Greg Hudson" <ghudson () mit edu>
Subject: krb5-1.22.4 is released

The MIT Kerberos Team announces the availability of MIT Kerberos 5
Release 1.22.4.  Please see below for a list of some major changes
included, or consult the README file in the source tree for a more
detailed list of significant changes.

RETRIEVING KERBEROS 5 RELEASE 1.22.4
====================================

You may retrieve the Kerberos 5 Release 1.22.4 source from the
following URL:

            https://kerberos.org/dist/

The homepage for the krb5-1.22.4 release is:

            https://web.mit.edu/kerberos/krb5-1.24/

Further information about Kerberos 5 may be found at the following
URL:

            https://web.mit.edu/kerberos/

and at the MIT Kerberos Consortium web site:

            https://www.kerberos.org/

Major changes in 1.22.4 (2026-12-14)
====================================

This is a bug fix release, correcting another batch of security issues
discovered with the aid of large language models.

* Fix a loophole allowing a bypass of the account lockout mechanism
   [CVE-2026-138338].

* Fix a KDC bug allowing clients to bypass the TGS checksum
   [CVE-2026-131918].

* Fix a name matching issue in kadmind that could allow unauthorized
   access to the incremental propagation service [CVE-2026-144716].

* Fix an auth_to_local matching bug that could allow impersonation by
   a rogue KDC in a connected realm [CVE-2026-144713].

* Prevent a ping-pong denial of service attack against kadmind using
   the password change service [CVE-2026-131917].

* Prevent a stack exhaustion denial of service attack against the KDC
   involving a large number of padata requests [CVE-2026-137717].

* Prevent a memory exhaustion denial of service attack against the KDC
   involving a large number of components in a cross-realm TGS name
   [CVE-2026-144714].

* Prevent self-service password changes using alias names.

* Fix a build failure introduced by the previous patch release on
   older platforms where libc does not have secure_getenv().

* Fix a build failure against OpenSSL 4.

* Fix a caching issue for user-to-user tickets.

* Fix a bug preventing fallback from a replica KDC to the primary KDC
   when acquiring an initial credential with a keytab.

_______________________________________________
kerberos-announce mailing list
kerberos-announce () mit edu
https://mailman.mit.edu/mailman/listinfo/kerberos-announce
-------------------- End of forwarded message --------------------
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1159/signature_asc.bin)**  
*Description:*
