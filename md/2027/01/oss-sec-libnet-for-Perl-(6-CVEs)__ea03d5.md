---
title: "oss-sec: libnet for Perl (6 CVEs)"
source: https://seclists.org/oss-sec/2026/q4/1421
source_host: seclists.org
clip_date: 2027-01-01T05:38:00+08:00
trace_id: 912d3132-2451-487d-bb7e-f2b76f50c669
content_hash: 0fbba84671b498a40973f918df541f0006d8fbd8546aca5ed52867e4218b941a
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
notion_page_id: 44775244-d011-81b6-af8f-de929388dd87
ioc:
  cves:
    - CVE-2026-140091
    - CVE-2026-160808
    - CVE-2026-160809
    - CVE-2026-160810
    - CVE-2026-161207
    - CVE-2026-93469
  cwes:
    - CWE-250
    - CWE-319
    - CWE-349
    - CWE-427
    - CWE-636
    - CWE-770
    - CWE-88
    - CWE-940
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## libnet for Perl (6 CVEs)

* * *

*From*: Stig Palmquist <stig () stig io>  
*Date*: Thu, 31 Dec 2026 15:27:04 +0100  

* * *

```sql
CVE-2026-93469
  Net::Cmd versions before 3.16 for Perl buffer server responses of any
  size in memory

CVE-2026-140091
  Net::FTP versions before 3.18 for Perl accept an active mode data
  connection from any peer

CVE-2026-160808
  Net::FTP versions from 1.28 before 3.19 for Perl accept plaintext
  replies sent before the TLS handshake as TLS replies in starttls

CVE-2026-160809
  Net::NNTP versions from 3.03 before 3.19 for Perl continue in
  plaintext after a failed TLS handshake in new

CVE-2026-160810
  Net::SMTP versions before 3.19 for Perl allow ESMTP parameter
  injection via an envelope address containing >

CVE-2026-161207
  Net::Config versions from 1.0607 before 3.19 for Perl run the user's
  .libnetrc file as Perl code in a set-gid process


========================================================================
CVE-2026-93469                                       CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-93469

  Distribution:  libnet
      Versions:  before 3.16
      MetaCPAN:  https://metacpan.org/dist/libnet
      VCS Repo:  https://github.com/steve-m-hay/perl-libnet

  Distribution:  perl
      Versions:  from 5.7.2 before 5.45.5
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


Net::Cmd versions before 3.16 for Perl buffer server responses of any
size in memory

Description
-----------
Net::Cmd versions before 3.16 for Perl buffer server responses of any
size in memory.

getline collects data until a line ending arrives, response keeps every
line of a multiline reply, and read_until_dot keeps every line up to
the terminating dot when called without a filehandle. None of them has
a size limit. The timeout only measures inactivity, so it does not stop
a server that keeps sending.

A malicious server can exhaust the memory of a client built on
Net::Cmd, such as Net::SMTP, Net::FTP, Net::POP3 or Net::NNTP.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Workarounds
-----------
Install libnet 3.16 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to libnet 3.16 or later.

References
----------
https://github.com/steve-m-hay/perl-libnet/commit/3b6f054bfee28c62983e0069eb32f7775ab7df19.patch
https://github.com/steve-m-hay/perl-libnet/commit/a6caebda645065b2135fcb7e35f7e7f00489b0eb.patch
https://metacpan.org/release/SHAY/libnet-3.16/changes

Timeline
--------
- 2026-10-24: Version 3.16 released with fix.

Credits
-------
Jitka Plesnikova, reporter


========================================================================
CVE-2026-140091                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-140091

  Distribution:  libnet
      Versions:  before 3.18
      MetaCPAN:  https://metacpan.org/dist/libnet
      VCS Repo:  https://github.com/steve-m-hay/perl-libnet

  Distribution:  perl
      Versions:  from 5.7.2 before 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


Net::FTP versions before 3.18 for Perl accept an active mode data
connection from any peer

Description
-----------
Net::FTP versions before 3.18 for Perl accept an active mode data
connection from any peer.

In active mode the client listens on a port and uses the first
connection that arrives for the transfer. It does not check that the
connection comes from the FTP server.

A local user, or a remote host that can reach the port, can connect
before the server does. They can then supply the contents of a
downloaded file or receive an uploaded one.

Passive mode, the default since libnet 1.21, is not affected.

Problem types
-------------
- CWE-940 Improper Verification of Source of a Communication Channel

Workarounds
-----------
Install libnet 3.18 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to libnet 3.18 or later.

References
----------
https://github.com/steve-m-hay/perl-libnet/commit/bf71d9dbde01d489549d2a9cf679bfda71fe596e.patch
https://metacpan.org/release/SHAY/libnet-3.18/changes

Timeline
--------
- 2026-12-12: Version 3.18 released with fix.

Credits
-------
Todd Rinaldo, reporter


========================================================================
CVE-2026-160808                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160808

  Distribution:  libnet
      Versions:  from 1.28 before 3.19
      MetaCPAN:  https://metacpan.org/dist/libnet
      VCS Repo:  https://github.com/steve-m-hay/perl-libnet

  Distribution:  perl
      Versions:  from 5.21.5 through 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


Net::FTP versions from 1.28 before 3.19 for Perl accept plaintext
replies sent before the TLS handshake as TLS replies in starttls

Description
-----------
Net::FTP versions from 1.28 before 3.19 for Perl accept plaintext
replies sent before the TLS handshake as TLS replies in starttls.

starttls does not discard replies received before the handshake, so
later commands take them as their own. It also ignores a failure to
turn on encryption for data connections.

A network attacker can append an error line to the server's plaintext
reply to AUTH TLS. starttls then returns true but leaves data
connections unencrypted, and login can return true without sending the
password.

Problem types
-------------
- CWE-349 Acceptance of Extraneous Untrusted Data With Trusted Data

Workarounds
-----------
Install libnet 3.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to libnet 3.19 or later.

References
----------
https://github.com/steve-m-hay/perl-libnet/commit/73c12a844d33d58feb61bde9aa92bd879376e6ce.patch
https://metacpan.org/release/SHAY/libnet-3.19/changes

Timeline
--------
- 2026-12-24: Version 3.19 released with fix.


========================================================================
CVE-2026-160809                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160809

  Distribution:  libnet
      Versions:  from 3.03 before 3.19
      MetaCPAN:  https://metacpan.org/dist/libnet
      VCS Repo:  https://github.com/steve-m-hay/perl-libnet

  Distribution:  perl
      Versions:  from 5.21.7 through 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


Net::NNTP versions from 3.03 before 3.19 for Perl continue in plaintext
after a failed TLS handshake in new

Description
-----------
Net::NNTP versions from 3.03 before 3.19 for Perl continue in plaintext
after a failed TLS handshake in new.

With the SSL option, new connects to the server and then starts TLS. If
the handshake fails on the last host tried, new keeps the open socket
and returns an unencrypted connection instead of an error. authinfo
then sends the user name and password in plaintext.

A network attacker can make the handshake fail and answer in place of
the server to obtain the credentials and to read or modify articles.

Problem types
-------------
- CWE-636 Not Failing Securely
- CWE-319 Cleartext Transmission of Sensitive Information

Workarounds
-----------
Install libnet 3.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to libnet 3.19 or later.

References
----------
https://github.com/steve-m-hay/perl-libnet/commit/d8aee46c020b5fb497b07f437ad819a775033443.patch
https://metacpan.org/release/SHAY/libnet-3.19/changes

Timeline
--------
- 2026-12-24: Version 3.19 released with fix.


========================================================================
CVE-2026-160810                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160810

  Distribution:  libnet
      Versions:  before 3.19
      MetaCPAN:  https://metacpan.org/dist/libnet
      VCS Repo:  https://github.com/steve-m-hay/perl-libnet

  Distribution:  perl
      Versions:  from 5.7.2 through 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


Net::SMTP versions before 3.19 for Perl allow ESMTP parameter injection
via an envelope address containing >

Description
-----------
Net::SMTP versions before 3.19 for Perl allow ESMTP parameter injection
via an envelope address containing >.

Methods such as mail and recipient put the address in angle brackets
without checking it for >. The server reads whatever follows that
character as ESMTP parameters. No line break is needed.

Example:

  $smtp->mail('user () example org> AUTH=<admin () example org');
  # MAIL FROM:<user () example org> AUTH=<admin () example org>

An attacker who supplies a sender or recipient address can set
parameters that the application did not, such as AUTH to name another
submitter or NOTIFY to suppress bounce messages.

Problem types
-------------
- CWE-88 Improper Neutralization of Argument Delimiters in a Command

Workarounds
-----------
Install libnet 3.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to libnet 3.19 or later.

References
----------
https://github.com/steve-m-hay/perl-libnet/commit/95901cad53bd9e9812f9ebefa0802b00a0ab87c8.patch
https://metacpan.org/release/SHAY/libnet-3.19/changes

Timeline
--------
- 2026-12-24: Version 3.19 released with fix.


========================================================================
CVE-2026-161207                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-161207

  Distribution:  libnet
      Versions:  from 1.0607 before 3.19
      MetaCPAN:  https://metacpan.org/dist/libnet
      VCS Repo:  https://github.com/steve-m-hay/perl-libnet

  Distribution:  perl
      Versions:  from 5.7.2 through 5.45.6
      MetaCPAN:  https://metacpan.org/dist/perl
      VCS Repo:  https://github.com/Perl/perl5


Net::Config versions from 1.0607 before 3.19 for Perl run the user's
.libnetrc file as Perl code in a set-gid process

Description
-----------
Net::Config versions from 1.0607 before 3.19 for Perl run the user's
.libnetrc file as Perl code in a set-gid process.

When loaded, Net::Config runs .libnetrc from the home directory of the
user. It skips the file if the real and effective user IDs differ, but
does not compare the group IDs.

A local user can run arbitrary code with the group privileges of a
set-gid Perl program that loads Net::Config, directly or through a
module such as Net::FTP or Net::SMTP.

Problem types
-------------
- CWE-250 Execution with Unnecessary Privileges
- CWE-427 Uncontrolled Search Path Element

Workarounds
-----------
Install libnet 3.19 or later into your @INC include path, so it takes
precedence over the vulnerable core module shipped with Perl.

Solutions
---------
Upgrade to libnet 3.19 or later.

References
----------
https://github.com/steve-m-hay/perl-libnet/commit/886d11f7907a787af00d2b6b0fc2dfc2ff29467c.patch
https://metacpan.org/release/SHAY/libnet-3.19/changes

Timeline
--------
- 2026-12-24: Version 3.19 released with fix.


```
