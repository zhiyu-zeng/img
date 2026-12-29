---
title: IO-Socket-SSL versions before 2.100 for Perl (3 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1390
source_host: seclists.org
clip_date: 2026-12-30T06:18:24+08:00
trace_id: f2a16601-2065-451a-8c9c-9872fa3615dc
content_hash: 09ee5ccbb8e020fc5b77fa01754c28ec9bb4fd59f1e6cfd4ce66af70f4991c05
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
notion_page_id: 44575244-d011-8165-b6e6-eb37ba069424
ioc:
  cves:
    - CVE-2026-161326
    - CVE-2026-161327
    - CVE-2026-161328
  cwes:
    - CWE-401
    - CWE-770
    - CWE-918
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## IO-Socket-SSL versions before 2.100 for Perl (3 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Tue, 29 Dec 2026 22:00:15 +0000  

* * *

```rust
CVE-2026-161326
  IO::Socket::SSL versions from 2.091 before 2.100 for Perl leak memory
  when a TLS handshake error occurs in start_SSL

CVE-2026-161327
  IO::Socket::SSL versions before 2.100 for Perl allow a TLS server to
  trigger OCSP requests to arbitrary URLs via certificates outside the
  verified chain when SSL_OCSP_FULL_CHAIN is set

CVE-2026-161328
  IO::Socket::SSL versions before 2.100 for Perl allow memory
  exhaustion via OCSP responses of unlimited size in resolve_blocking


========================================================================
CVE-2026-161326                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-161326

  Distribution:  IO-Socket-SSL
      Versions:  from 2.091 before 2.100
      MetaCPAN:  https://metacpan.org/dist/IO-Socket-SSL
      VCS Repo:  https://github.com/noxxi/p5-io-socket-ssl


IO::Socket::SSL versions from 2.091 before 2.100 for Perl leak memory
when a TLS handshake error occurs in start_SSL

Description
-----------
IO::Socket::SSL versions from 2.091 before 2.100 for Perl leak memory
when a TLS handshake error occurs in start_SSL.

IO::Socket::SSL provides TLS sockets with the IO::Socket interface.

A handshake error sets the socket's open state to -1, which stop_SSL
treats as an open connection. It returns before freeing the TLS object,
and start_SSL then restores the socket's original class, so the
destructor that would free it never runs.

A remote client can exhaust the memory of a server that upgrades
accepted sockets with start_SSL by repeatedly sending data that is not
TLS.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to IO-Socket-SSL 2.100 or later.

References
----------
https://github.com/noxxi/p5-io-socket-ssl/issues/187
https://github.com/noxxi/p5-io-socket-ssl/pull/189
https://github.com/noxxi/p5-io-socket-ssl/commit/0397bf283eb0ec1c48bfd5c2e87deeede502ec7f.patch


========================================================================
CVE-2026-161327                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-161327

  Distribution:  IO-Socket-SSL
      Versions:  before 2.100
      MetaCPAN:  https://metacpan.org/dist/IO-Socket-SSL
      VCS Repo:  https://github.com/noxxi/p5-io-socket-ssl


IO::Socket::SSL versions before 2.100 for Perl allow a TLS server to
trigger OCSP requests to arbitrary URLs via certificates outside the
verified chain when SSL_OCSP_FULL_CHAIN is set

Description
-----------
IO::Socket::SSL versions before 2.100 for Perl allow a TLS server to
trigger OCSP requests to arbitrary URLs via certificates outside the
verified chain when SSL_OCSP_FULL_CHAIN is set.

IO::Socket::SSL provides TLS sockets with the IO::Socket interface.

ocsp_resolver takes an OCSP URL from every certificate the server sent.
The issuer lookup compares names and key identifiers but not
signatures, so a forged certificate that names a trusted CA as its
issuer is accepted.

A malicious server can make a client that calls resolve_blocking send
an HTTP POST request to any URL, including one on the client's internal
network.

Problem types
-------------
- CWE-918 Server-Side Request Forgery

Workarounds
-----------
For deployments that cannot upgrade to 2.100, do not set
SSL_OCSP_FULL_CHAIN in SSL_ocsp_mode. Only the server's own certificate
is then checked with OCSP.

Solutions
---------
Upgrade to IO-Socket-SSL 2.100 or later.

References
----------
https://github.com/noxxi/p5-io-socket-ssl/issues/186
https://github.com/noxxi/p5-io-socket-ssl/commit/8931aaac0d0581887c2f8a425ccebeaebce5820b.patch
https://github.com/noxxi/p5-io-socket-ssl/commit/6dd2e0ed55c46889596972aa111e0c5a99bc1823.patch
https://metacpan.org/release/SULLR/IO-Socket-SSL-2.100/changes


========================================================================
CVE-2026-161328                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-161328

  Distribution:  IO-Socket-SSL
      Versions:  before 2.100
      MetaCPAN:  https://metacpan.org/dist/IO-Socket-SSL
      VCS Repo:  https://github.com/noxxi/p5-io-socket-ssl


IO::Socket::SSL versions before 2.100 for Perl allow memory exhaustion
via OCSP responses of unlimited size in resolve_blocking

Description
-----------
IO::Socket::SSL versions before 2.100 for Perl allow memory exhaustion
via OCSP responses of unlimited size in resolve_blocking.

IO::Socket::SSL provides TLS sockets with the IO::Socket interface.

The OCSP resolver fetches responses with HTTP::Tiny and sets no
max_size, so the whole response body is read into memory before it is
parsed.

An attacker who controls the OCSP responder, or the network path to one
with an http URL, can exhaust the memory of a client that calls
resolve_blocking.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Workarounds
-----------
For deployments that cannot upgrade to 2.100, pass a max_size argument
to resolve_blocking, such as max_size => 1048576.

Solutions
---------
Upgrade to IO-Socket-SSL 2.100 or later.

References
----------
https://github.com/noxxi/p5-io-socket-ssl/issues/186
https://github.com/noxxi/p5-io-socket-ssl/commit/8931aaac0d0581887c2f8a425ccebeaebce5820b.patch
https://metacpan.org/release/SULLR/IO-Socket-SSL-2.100/changes



```
