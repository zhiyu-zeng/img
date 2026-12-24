---
title: Lemonldap-NG-Portal for Perl (14 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1305
source_host: seclists.org
clip_date: 2026-12-24T08:46:05+08:00
trace_id: 55b20eb6-6b0b-4084-82c0-dd9009a0d52f
content_hash: ed669050618d54f7d7869f278dc8720394f810fb96653151a271f3dcc050ce6c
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
notion_page_id: 44075244-d011-8123-8034-e2257b9555f8
ioc:
  cves:
    - CVE-2023-44469
    - CVE-2026-129497
    - CVE-2026-129498
    - CVE-2026-129499
    - CVE-2026-135672
    - CVE-2026-135680
    - CVE-2026-156971
    - CVE-2026-156972
    - CVE-2026-156974
    - CVE-2026-156975
    - CVE-2026-156976
    - CVE-2026-156977
    - CVE-2026-156978
    - CVE-2026-156981
    - CVE-2026-156982
    - CVE-2026-92289
  cwes:
    - CWE-113
    - CWE-235
    - CWE-288
    - CWE-303
    - CWE-331
    - CWE-347
    - CWE-601
    - CWE-620
    - CWE-625
    - CWE-79
    - CWE-835
    - CWE-863
    - CWE-90
    - CWE-918
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Lemonldap-NG-Portal for Perl (14 CVEs)

* * *

*From*: Timothy Legge <timlegge () cpansec org>  
*Date*: Wed, 23 Dec 2026 16:17:05 -0400  

* * *

```rust
CVE-2026-129497
  Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a Relying
  Party to skip the OpenID Connect and OpenID 2.0 user consent page via
  a confirm parameter in the authorization request

CVE-2026-129498
  Lemonldap::NG::Portal versions from 2.17.0 before 2.21.7, from 2.22.0
  before 2.24.0 for Perl allow stored HTML injection in the logout page
  via frontchannel_logout_uri in OpenID Connect dynamic client
  registration

CVE-2026-129499
  Lemonldap::NG::Portal versions before 2.16.11, from 2.17.0 before
  2.21.7, from 2.22.0 before 2.24.0 for Perl allow server-side request
  forgery via URLs supplied through OpenID Connect dynamic client
  registration

CVE-2026-135672
  Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of a
  mandatory second factor by replaying a second factor login token as a
  registration token

CVE-2026-135680
  Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a CAS service
  ticket to be exchanged for a ticket valid for any other CAS service
  via /cas/proxy

CVE-2026-156971
  Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from
  2.17.0 before 2.21.7, from 2.22.0 before 2.24.0 for Perl accept
  unsigned SAML responses from Identity Providers loaded from
  federation metadata without a matching template

CVE-2026-156972
  Lemonldap::NG::Portal versions from 2.0.2 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow
  unauthenticated LDAP and Active Directory password changes via the
  login form when portalRequireOldPassword is disabled

CVE-2026-156974
  Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow denial of
  service via an infinite loop in LDAP self-registration when a
  submitted name contains an LDAP filter character

CVE-2026-156975
  Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl generate
  predictable one-time tokens from a timestamp and 16 random bits

CVE-2026-156976
  Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of the
  Slave authentication shared secret because the received control
  header is used as a regular expression

CVE-2026-156977
  Lemonldap::NG::Portal versions from 2.0.4 before 2.16.11, from 2.17.0
  before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a PKCE bypass
  via a repeated code_verifier parameter in the token request

CVE-2026-156978
  Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from
  2.17.0 before 2.21.7, from 2.22.0 before 2.24.0 for Perl send the
  one-time authentication token to an external host when certificate
  authentication by Ajax is enabled

CVE-2026-156981
  Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from
  2.17.0 before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow HTTP
  response header injection via the host of the url parameter

CVE-2026-156982
  Lemonldap::NG::Portal versions from 2.21.0 before 2.21.7, from 2.22.0
  before 2.24.0 for Perl allow HTML injection in the Identity Provider
  choice page via the login_hint parameter


========================================================================
CVE-2026-129497                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-129497

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a Relying Party
to skip the OpenID Connect and OpenID 2.0 user consent page via a
confirm parameter in the authorization request

Description
-----------
Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a Relying Party
to skip the OpenID Connect and OpenID 2.0 user consent page via a
confirm parameter in the authorization request.

The consent page is treated as accepted when the authorization request
carries a confirm parameter, either the literal value 1 or a
confirmation stamp generated in another user's session and replayed
within 10 minutes. The portal then records the user's consent for all
requested scopes, offline_access included, even when prompt=consent is
requested, and reuses it for later logins.

A Relying Party can obtain consent the user never gave. Released claims
remain limited to those the administrator configured for that Relying
Party. Only deployments relying on user consent are affected, typically
with third-party Relying Parties.

Problem types
-------------
- CWE-863 Incorrect Authorization

Workarounds
-----------
For deployments that cannot upgrade, disable OpenID Connect dynamic
registration. This prevents unknown Relying Parties from registering
themselves, but does not stop a configured Relying Party from skipping
the consent page.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3822
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1164
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-129498                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-129498

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.17.0 before 2.21.7, from 2.22.0
before 2.24.0 for Perl allow stored HTML injection in the logout page
via frontchannel_logout_uri in OpenID Connect dynamic client
registration

Description
-----------
Lemonldap::NG::Portal versions from 2.17.0 before 2.21.7, from 2.22.0
before 2.24.0 for Perl allow stored HTML injection in the logout page
via frontchannel_logout_uri in OpenID Connect dynamic client
registration.

When oidcServiceAllowDynamicRegistration is enabled, the registration
endpoint requires no authentication and stores frontchannel_logout_uri
unchecked as the logout URL of the new Relying Party. Before 2.21.4 and
in 2.22.0 to 2.22.2 the stored value is read from
backchannel_logout_uri instead. At logout, the portal inserts this URL
unescaped into the front-channel logout iframe of its logout page.

An unauthenticated attacker can inject markup into the logout page,
such as a form that submits data to any host. The default
Content-Security-Policy blocks inline scripts. Dynamic registration is
disabled by default.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Workarounds
-----------
For deployments that cannot upgrade, disable OpenID Connect dynamic
registration.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3827
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7


========================================================================
CVE-2026-129499                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-129499

  Distribution:  Lemonldap-NG-Portal
      Versions:  before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions before 2.16.11, from 2.17.0 before
2.21.7, from 2.22.0 before 2.24.0 for Perl allow server-side request
forgery via URLs supplied through OpenID Connect dynamic client
registration

Description
-----------
Lemonldap::NG::Portal versions before 2.16.11, from 2.17.0 before
2.21.7, from 2.22.0 before 2.24.0 for Perl allow server-side request
forgery via URLs supplied through OpenID Connect dynamic client
registration.

When oidcServiceAllowDynamicRegistration is enabled, the registration
endpoint requires no authentication. The portal stores the
request_uris, jwks_uri and backchannel_logout_uri supplied by the
client and later requests them itself, without filtering internal
addresses. request_uris accepts wildcards and is used in all affected
versions, jwks_uri from 2.18.0 and backchannel_logout_uri from 2.21.4
and 2.22.3.

An unauthenticated attacker can make the portal send requests to
internal hosts. The response body is not returned, but response timing
and error messages can reveal internal services. Dynamic registration
is disabled by default.

Problem types
-------------
- CWE-918 Server-Side Request Forgery

Workarounds
-----------
For deployments that cannot upgrade, disable OpenID Connect dynamic
registration.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3838
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/2998
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11
https://www.cve.org/CVERecord?id=CVE-2023-44469


========================================================================
CVE-2026-135672                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-135672

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of a
mandatory second factor by replaying a second factor login token as a
registration token

Description
-----------
Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of a
mandatory second factor by replaying a second factor login token as a
registration token.

When a second factor is mandatory, a user without a usable one can
register a device before the login completes. The registration flow
reads its token from the lemonldappdata cookie, which the client
writes, and only checks that the token is tied to a pending login. The
one-time token shown in the second factor login form passes that check.

An attacker who knows a user's password can register their own second
factor on that account and then log in with it. The device stays
registered, so later logins only need the password. Only deployments
that require a second factor and enable second factor self-registration
are affected.

Since version 2.0.16, the attack fails when the victim's existing
second factor has an authentication level above the first factor's
level. By default no such level is set.

Problem types
-------------
- CWE-288 Authentication Bypass Using an Alternate Path or Channel

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3855
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1200
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-135680                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-135680

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a CAS service
ticket to be exchanged for a ticket valid for any other CAS service via
/cas/proxy

Description
-----------
Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a CAS service
ticket to be exchanged for a ticket valid for any other CAS service via
/cas/proxy.

Service tickets, proxy-granting tickets and proxy tickets are stored in
the same kind of session and told apart only by the prefix of the
ticket string. /cas/proxy accepts a service ticket as a proxy-granting
ticket, because its error responses are built but not returned, and
issues a proxy ticket for any targetService. The validation endpoints
accept that proxy ticket under an ST- prefix, and their answer lists no
proxy.

A website that receives a service ticket for a logged-in user can
obtain tickets that other CAS applications accept, and log in to them
as that user. Only deployments with the CAS issuer enabled are
affected.

Problem types
-------------
- CWE-863 Incorrect Authorization

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3854
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1199
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156971                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156971

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.16 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl accept unsigned SAML
responses from Identity Providers loaded from federation metadata
without a matching template

Description
-----------
Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl accept unsigned SAML
responses from Identity Providers loaded from federation metadata
without a matching template.

An Identity Provider found in a federation metadata file takes its
options from the template of that federation. When no template matches,
the options are empty, and a missing
samlIDPMetaDataOptionsCheckSSOMessageSignature is read as "do not check
the signature". The same applies to an Identity Provider declared
without this option in a configuration that was not written by the
Manager.

An unauthenticated attacker can post a forged, unsigned response and
log in as any user.

Problem types
-------------
- CWE-347 Improper Verification of Cryptographic Signature

Workarounds
-----------
For deployments that cannot upgrade, declare a federation template with
"Check SSO message signature" enabled.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3872
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/4022
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1223
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1301
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156972                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156972

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.2 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.2 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow unauthenticated
LDAP and Active Directory password changes via the login form when
portalRequireOldPassword is disabled

Description
-----------
Lemonldap::NG::Portal versions from 2.0.2 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow unauthenticated
LDAP and Active Directory password changes via the login form when
portalRequireOldPassword is disabled.

The login form can renew an expired password: an anonymous user submits
a username, an old password and a new one. The LDAP and AD password
modules skip the old password check when portalRequireOldPassword
evaluates to false, so any old password is accepted and the new one is
written. The password form of the authenticated menu is not affected.

An unauthenticated attacker can set the password of any user with a
single POST request. portalRequireOldPassword defaults to 1.

Problem types
-------------
- CWE-620 Unverified Password Change

Workarounds
-----------
For deployments that cannot upgrade, set portalRequireOldPassword to 1.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3881
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1236
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156974                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156974

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow denial of
service via an infinite loop in LDAP self-registration when a submitted
name contains an LDAP filter character

Description
-----------
Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow denial of
service via an infinite loop in LDAP self-registration when a submitted
name contains an LDAP filter character.

The login computed from the submitted names is put unescaped into the
LDAP filter that checks whether it is already used. A name containing a
parenthesis makes the filter invalid, the search error is read as
"login already used", and computeLogin tries the next candidate login
forever. The login is also written unescaped into the DN of the new
entry.

An unauthenticated attacker can block one portal worker per
registration confirmed by mail. Self-registration is disabled by
default, and only its LDAP and Active Directory backends are affected.

Problem types
-------------
- CWE-90 Improper Neutralization of Special Elements used in an LDAP
  Query
- CWE-835 Loop with Unreachable Exit Condition

Workarounds
-----------
For deployments that cannot upgrade, disable self-registration.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3787
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3792
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1139
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156975                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156975

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl generate predictable
one-time tokens from a timestamp and 16 random bits

Description
-----------
Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl generate predictable
one-time tokens from a timestamp and 16 random bits.

With tokenUseGlobalStorage at its default of 0, a token identifier is a
timestamp in seconds followed by a number between 0 and 65535. These
tokens hold the state of logins in progress, including second factor
logins and registrations.

A remote attacker can guess the token of a login in progress. When a
second factor is mandatory, guessing the token of a user who is
registering one lets the attacker register their own device for that
user.

Combined with CVE-2026-135672, the token of any second factor login is
enough.

Problem types
-------------
- CWE-331 Insufficient Entropy

Workarounds
-----------
For deployments that cannot upgrade, set tokenUseGlobalStorage to 1.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3856
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1201
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156976                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156976

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.0 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of the
Slave authentication shared secret because the received control header
is used as a regular expression

Description
-----------
Lemonldap::NG::Portal versions from 2.0.0 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow bypass of the
Slave authentication shared secret because the received control header
is used as a regular expression.

The Slave module trusts HTTP headers set by another SSO in front of the
portal, and can require a control header carrying a shared secret. The
received header value is used as a regular expression matched against
the secret, so a value such as `.*` is accepted.

An attacker who can send requests directly to the portal and knows the
header names can log in as any user. A Slave module restricted to the
addresses of the master with slaveMasterIP is not affected.

Problem types
-------------
- CWE-303 Incorrect Implementation of Authentication Algorithm
- CWE-625 Permissive Regular Expression

Workarounds
-----------
For deployments that cannot upgrade, set slaveMasterIP to the addresses
of the master.

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3873
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1219
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156977                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156977

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.4 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.4 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a PKCE bypass
via a repeated code_verifier parameter in the token request

Description
-----------
Lemonldap::NG::Portal versions from 2.0.4 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow a PKCE bypass
via a repeated code_verifier parameter in the token request.

The token endpoint passes the code_verifier parameter to
validatePKCEChallenge in list context. When the parameter is repeated,
its second and third values replace the stored code challenge and
challenge method, so a request carrying
`code_verifier=x&code_verifier=x&code_verifier=plain` always validates,
even when PKCE is required for the client.

An attacker who intercepts an authorization code issued to a public
client can exchange it for tokens without the code verifier.
Confidential clients are still protected by their secret.

Problem types
-------------
- CWE-235 Improper Handling of Extra Parameters

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3823
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1167
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11
https://www.cve.org/CVERecord?id=CVE-2026-92289


========================================================================
CVE-2026-156978                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156978

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.16 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl send the one-time
authentication token to an external host when certificate
authentication by Ajax is enabled

Description
-----------
Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl send the one-time
authentication token to an external host when certificate
authentication by Ajax is enabled.

After the certificate check, the JavaScript of the portal posts the
login form, token included, to window.location.pathname. For a link
such as https://auth.example.com//evil.example/ that path is
`//evil.example/`, which browsers resolve as another host.

An attacker who gets a user who is not logged in to follow such a link
and click the login button receives the token and can use it to log in
as that user. sslByAjax is disabled by default.

Problem types
-------------
- CWE-601 URL Redirection to Untrusted Site

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3882
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1238
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156981                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156981

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.0.16 before 2.16.11
                 from 2.17.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow HTTP response
header injection via the host of the url parameter

Description
-----------
Lemonldap::NG::Portal versions from 2.0.16 before 2.16.11, from 2.17.0
before 2.21.7, from 2.22.0 before 2.24.0 for Perl allow HTTP response
header injection via the host of the url parameter.

The portal adds the host of the url parameter to the
Content-Security-Policy header. The host is percent-decoded after the
trusted domain check, so a host such as
`app.example.com%2F%0D%0ARefresh:...` puts a line break in the header
value. The default configuration is affected.

An attacker can inject headers into the response of the portal with a
crafted link. FastCGI deployments write the line break as is, while
some web servers refuse the response.

Problem types
-------------
- CWE-113 Improper Neutralization of CRLF Sequences in HTTP Headers

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.16.11, 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3861
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1206
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.16.11


========================================================================
CVE-2026-156982                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-156982

  Distribution:  Lemonldap-NG-Portal
      Versions:  from 2.21.0 before 2.21.7
                 from 2.22.0 before 2.24.0
      MetaCPAN:  https://metacpan.org/dist/Lemonldap-NG-Portal
      VCS Repo:  https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng


Lemonldap::NG::Portal versions from 2.21.0 before 2.21.7, from 2.22.0
before 2.24.0 for Perl allow HTML injection in the Identity Provider
choice page via the login_hint parameter

Description
-----------
Lemonldap::NG::Portal versions from 2.21.0 before 2.21.7, from 2.22.0
before 2.24.0 for Perl allow HTML injection in the Identity Provider
choice page via the login_hint parameter.

The login_hint parameter of an OpenID Connect authorization request is
written unescaped into a hidden field of the Identity Provider choice
page. The page is shown only when the OpenID Connect issuer is enabled
and users choose between several Identity Providers.

An attacker can use a link to the portal to display a fake login form
on the domain of the portal. The default Content-Security-Policy blocks
injected scripts.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Solutions
---------
Upgrade to Lemonldap-NG-Portal 2.21.7 or 2.24.0 or later.

References
----------
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/issues/3878
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/merge_requests/1218
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.24.0
https://gitlab.ow2.org/lemonldap-ng/lemonldap-ng/-/releases/v2.21.7

```
