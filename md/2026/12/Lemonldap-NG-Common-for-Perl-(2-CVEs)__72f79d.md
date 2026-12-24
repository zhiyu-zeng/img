---
title: Lemonldap-NG-Common for Perl (2 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1304
source_host: seclists.org
clip_date: 2026-12-24T08:45:44+08:00
trace_id: 0701e256-4de1-44f8-927e-3476334e565b
content_hash: eb920d72e72712aeaeccb31f0c08378d95e47983253ce84ba3eab76475b4cce9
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
notion_page_id: 44075244-d011-81c8-8932-f82af8cfb14f
ioc:
  cves:
    - CVE-2026-156973
    - CVE-2026-156983
  cwes:
    - CWE-625
    - CWE-79
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Lemonldap-NG-Common for Perl (2 CVEs)

* * *

*From*: Timothy Legge <timlegge () cpansec org>  
*Date*: Wed, 23 Dec 2026 16:14:39 -0400  

* * *

```sql
CVE-2026-156973
  Lemonldap::NG::Common versions from 2.0.7 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of
  access rules that use varIsInUri because the expected path is matched
  anywhere in the request URI

CVE-2026-156983
  Lemonldap::NG::Common versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow cross-site
  scripting because sendError does not escape error messages in HTML
  error pages


========================================================================
CVE-2026-156973                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156973

  Distribution:  Lemonldap-NG-Common
      Versions:  from 2.0.7 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Common
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Common versions from 2.0.7 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of
access rules that use varIsInUri because the expected path is matched
anywhere in the request URI

Description
-----------
Lemonldap::NG::Common versions from 2.0.7 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of
access rules that use varIsInUri because the expected path is matched
anywhere in the request URI.

varIsInUri is meant for rules such as "each user can only access a path
that contains their login". It searches for the expected path anywhere
in the request URI, query string included, so a request for another
user's path that carries the caller's own path in the query string
satisfies the rule.

Example:

  # user dwho reaches the path reserved for rtyler
  GET /check-auth/rtyler/?x=/check-auth/dwho

An authenticated user can access the resources of other users.

Problem types
-------------
- CWE-625 Permissive Regular Expression

Solutions
---------
Upgrade to Lemonldap-NG-Common 2.16.11, 2.21.7 or 2.24.0 or later. The
2.16.11 release is not on CPAN; it is available from
https://lemonldap-ng.org/download.html.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3891
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1230
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156983                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156983

  Distribution:  Lemonldap-NG-Common
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Common
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Common versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow cross-site
scripting because sendError does not escape error messages in HTML
error pages

Description
-----------
Lemonldap::NG::Common versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow cross-site
scripting because sendError does not escape error messages in HTML
error pages.

sendError writes the error message into the HTML error page unescaped,
and the page is sent without a Content-Security-Policy header. The SAML
logout relay pages of the portal include the value of the relay
parameter in their error message.

Example:

  /saml/relaySingleLogoutPOST?relay=<script>...</script>

An attacker can run scripts on the origin of the portal with a crafted
link when the SAML issuer is enabled, which it is not by default.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Solutions
---------
Upgrade to Lemonldap-NG-Common 2.16.11, 2.21.7 or 2.24.0 or later. The
2.16.11 release is not on CPAN; it is available from
https://lemonldap-ng.org/download.html.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3890
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1222
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11

```
