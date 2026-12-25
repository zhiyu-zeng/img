---
title: Net-Netmask for Perl (13 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1319
source_host: seclists.org
clip_date: 2026-12-25T08:03:16+08:00
trace_id: 14dacadc-fffa-46ef-b6b0-3d297b96f6b4
content_hash: ebf2e068abf5d42755fd6f5cca3fdff0e1c42bda04b14b2e7e940feae4fa4b76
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
notion_page_id: 44175244-d011-813b-963b-c7600e8560ed
ioc:
  cves:
    - CVE-2021-29424
    - CVE-2021-4483
    - CVE-2026-157853
    - CVE-2026-157854
    - CVE-2026-157855
    - CVE-2026-157856
    - CVE-2026-158683
    - CVE-2026-158684
    - CVE-2026-158685
    - CVE-2026-158686
    - CVE-2026-158687
    - CVE-2026-158688
    - CVE-2026-158689
    - CVE-2026-158691
  cwes:
    - CWE-1023
    - CWE-1025
    - CWE-1286
    - CWE-178
    - CWE-185
    - CWE-754
    - CWE-770
    - CWE-777
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Net-Netmask for Perl (13 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Thu, 24 Dec 2026 20:35:45 +0000  

* * *

```sql
CVE-2021-4483
  Net::Netmask versions before 2.0000 for Perl accept IPv4 octets that
  are not decimal numbers in match, findNetblock and range2cidrlist

CVE-2026-157853
  Net::Netmask versions from 1.9104 before 3.000 for Perl accept
  malformed IPv6 addresses and match them against network blocks

CVE-2026-157854
  Net::Netmask versions from 1.9104 before 3.000 for Perl report IPv4
  addresses as contained in IPv6 blocks, and the reverse, because
  contains does not compare the address family

CVE-2026-157855
  Net::Netmask versions from 1.9104 before 3.000 for Perl report
  uppercase IPv6 addresses as outside a block in contains, allowing a
  deny rule to be bypassed

CVE-2026-157856
  Net::Netmask versions from 1.9104 before 3.000 for Perl convert IPv6
  addresses with a dotted-quad tail to a different address, so match
  and findNetblock give wrong results

CVE-2026-158683
  Net::Netmask versions from 2.0001 before 3.000 for Perl remove the
  0.0.0.0/0 entry from a block table when deleteNetblock is called on
  an invalid block

CVE-2026-158684
  Net::Netmask versions before 3.000 for Perl allow memory exhaustion
  when enumerate is called on an invalid block

CVE-2026-158685
  Net::Netmask versions from 1.9104 before 3.000 for Perl accept
  malformed IPv6 addresses in range2cidrlist and return blocks that
  cover unintended addresses

CVE-2026-158686
  Net::Netmask versions from 1.9104 before 3.000 for Perl report stored
  IPv6 blocks as absent in checkNetblock, so a deny list check never
  matches them

CVE-2026-158687
  Net::Netmask versions before 3.000 for Perl allow memory exhaustion
  because checkNetblock adds a table entry for each block it does not
  find

CVE-2026-158688
  Net::Netmask versions before 3.000 for Perl create 0.0.0.0/0 from a
  malformed hexadecimal netmask

CVE-2026-158689
  Net::Netmask versions before 3.000 for Perl accept addresses and
  network blocks with a trailing newline

CVE-2026-158691
  Net::Netmask versions before 3.000 for Perl accept IPv4 addresses
  with trailing dots in match, findNetblock and range2cidrlist


========================================================================
CVE-2021-4483                                        CPAN Security Group
========================================================================

        CVE ID:  CVE-2021-4483

  Distribution:  Net-Netmask
      Versions:  before 2.0000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions before 2.0000 for Perl accept IPv4 octets that
are not decimal numbers in match, findNetblock and range2cidrlist

Description
-----------
Net::Netmask versions before 2.0000 for Perl accept IPv4 octets that
are not decimal numbers in match, findNetblock and range2cidrlist.

Net::Netmask parses, manipulates and looks up IP network blocks.

Each dot-separated field only has to end in a digit and is converted as
a Perl number, so "1e1", " 10" and "+10" all become octet 10, and
10.0.0.0/8 matches "1e1.0.0.1". The constructors reject the same text.
CVE-2021-29424 covers leading zeros in the same fields.

An application that range-checks a string with these functions and then
uses that string accepts text that is not an IPv4 address.

Problem types
-------------
- CWE-1286 Improper Validation of Syntactic Correctness of Input

Solutions
---------
Upgrade to Net-Netmask 2.0000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-2.0000/changes
https://www.cve.org/CVERecord?id=CVE-2021-29424


========================================================================
CVE-2026-157853                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-157853

  Distribution:  Net-Netmask
      Versions:  from 1.9104 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 1.9104 before 3.000 for Perl accept
malformed IPv6 addresses and match them against network blocks

Description
-----------
Net::Netmask versions from 1.9104 before 3.000 for Perl accept
malformed IPv6 addresses and match them against network blocks.

Net::Netmask parses, manipulates and looks up IP network blocks.

The constructors accept any run of hexadecimal digits and colons that
contains two colons. An address with fewer than eight groups and no
"::" is padded with zero groups, so safe_new returns 2001:db8:1::/128
for "2001:db8:1". match and findNetblock do not validate the address
and read each group up to its first character that is not a hexadecimal
digit, so "2001:db8:1::1 any text" matches as 2001:db8:1::1.

An application that validates or range-checks an address from an
untrusted source with the module accepts text that is not an IPv6
address.

Problem types
-------------
- CWE-1286 Improper Validation of Syntactic Correctness of Input

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes

Credits
-------
Jorge Cordova Pelayo, finder


========================================================================
CVE-2026-157854                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-157854

  Distribution:  Net-Netmask
      Versions:  from 1.9104 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 1.9104 before 3.000 for Perl report IPv4
addresses as contained in IPv6 blocks, and the reverse, because
contains does not compare the address family

Description
-----------
Net::Netmask versions from 1.9104 before 3.000 for Perl report IPv4
addresses as contained in IPv6 blocks, and the reverse, because
contains does not compare the address family.

Net::Netmask parses, manipulates and looks up IP network blocks.

The base address and prefix length of the two blocks are compared as
integers. The IPv6 block ::/0 contains every IPv4 address, and
10.0.0.0/8 contains the IPv6 address ::a00:1. match returns false
across address families.

An access list that tests peers with contains admits every IPv4 peer
once it holds a rule for all of IPv6, such as any6 or ::/0.

Problem types
-------------
- CWE-1023 Incomplete Comparison with Missing Factors

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-157855                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-157855

  Distribution:  Net-Netmask
      Versions:  from 1.9104 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 1.9104 before 3.000 for Perl report
uppercase IPv6 addresses as outside a block in contains, allowing a
deny rule to be bypassed

Description
-----------
Net::Netmask versions from 1.9104 before 3.000 for Perl report
uppercase IPv6 addresses as outside a block in contains, allowing a
deny rule to be bypassed.

Net::Netmask parses, manipulates and looks up IP network blocks.

The constructor accepts only lowercase hexadecimal digits in an IPv6
address. contains builds a block from a string argument with the
constructor and does not check the result for an error, so an address
the constructor cannot parse is reported as not contained. For
2001:db8::/32, contains is true for 2001:db8::1 and false for
2001:DB8::1, the same address. match accepts both.

An attacker who controls the text of an address can pass a deny rule
tested with contains by writing the address in uppercase.

Problem types
-------------
- CWE-178 Improper Handling of Case Sensitivity

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-157856                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-157856

  Distribution:  Net-Netmask
      Versions:  from 1.9104 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 1.9104 before 3.000 for Perl convert IPv6
addresses with a dotted-quad tail to a different address, so match and
findNetblock give wrong results

Description
-----------
Net::Netmask versions from 1.9104 before 3.000 for Perl convert IPv6
addresses with a dotted-quad tail to a different address, so match and
findNetblock give wrong results.

Net::Netmask parses, manipulates and looks up IP network blocks.

The pattern that splits off the dotted quad leaves all but the last
digit of its first octet attached to the preceding group. Those digits
are read as hexadecimal and the group grows to five or six digits,
which shifts the groups before it left by 4 or 8 bits. Only an address
with a one-digit first octet is converted correctly. findOuterNetblock,
findAllNetblock and range2cidrlist use the same conversion.

A rule for ::ffff:0:0/96 does not match ::ffff:203.0.113.7, the form in
which a dual-stack socket reports an IPv4 peer. An address outside a
block can also match it.

Problem types
-------------
- CWE-185 Incorrect Regular Expression

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158683                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158683

  Distribution:  Net-Netmask
      Versions:  from 2.0001 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 2.0001 before 3.000 for Perl remove the
0.0.0.0/0 entry from a block table when deleteNetblock is called on an
invalid block

Description
-----------
Net::Netmask versions from 2.0001 before 3.000 for Perl remove the
0.0.0.0/0 entry from a block table when deleteNetblock is called on an
invalid block.

Net::Netmask parses, manipulates and looks up IP network blocks.

new returns an object for input it cannot parse and records the error
in it. That object has the base address and prefix length of 0.0.0.0/0,
and deleteNetblock does not check for the error. safe_new and new2
return undef for the same input.

Untrusted text passed through new to deleteNetblock deletes a stored
0.0.0.0/0 block. Lookups that matched only that block then find
nothing.

Problem types
-------------
- CWE-754 Improper Check for Unusual or Exceptional Conditions

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158684                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158684

  Distribution:  Net-Netmask
      Versions:  before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions before 3.000 for Perl allow memory exhaustion
when enumerate is called on an invalid block

Description
-----------
Net::Netmask versions before 3.000 for Perl allow memory exhaustion
when enumerate is called on an invalid block.

Net::Netmask parses, manipulates and looks up IP network blocks.

new returns an object for input it cannot parse and records the error
in it. That object has a prefix length of 0. enumerate does not check
for the error and builds a list of 2**32 addresses. safe_new and new2
return undef for the same input.

An application that builds a block from untrusted text with new and
enumerates it runs out of memory.

Problem types
-------------
- CWE-754 Improper Check for Unusual or Exceptional Conditions

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158685                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158685

  Distribution:  Net-Netmask
      Versions:  from 1.9104 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 1.9104 before 3.000 for Perl accept
malformed IPv6 addresses in range2cidrlist and return blocks that cover
unintended addresses

Description
-----------
Net::Netmask versions from 1.9104 before 3.000 for Perl accept
malformed IPv6 addresses in range2cidrlist and return blocks that cover
unintended addresses.

Net::Netmask parses, manipulates and looks up IP network blocks.

The endpoints are not validated. An IPv6 endpoint with fewer than eight
groups and no "::" is padded with zero groups, so
range2cidrlist('1:2:3', '1:2:4') returns 1:2:3::/48 and 1:2:4::/128.

An access list built from untrusted range endpoints matches addresses
the endpoints did not name.

Problem types
-------------
- CWE-1286 Improper Validation of Syntactic Correctness of Input

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158686                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158686

  Distribution:  Net-Netmask
      Versions:  from 1.9104 before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions from 1.9104 before 3.000 for Perl report stored
IPv6 blocks as absent in checkNetblock, so a deny list check never
matches them

Description
-----------
Net::Netmask versions from 1.9104 before 3.000 for Perl report stored
IPv6 blocks as absent in checkNetblock, so a deny list check never
matches them.

Net::Netmask parses, manipulates and looks up IP network blocks.

storeNetblock stores an IPv6 block under its base address with a "0"
prefix. checkNetblock looks the block up without the prefix and returns
false for every IPv6 block. findNetblock uses the prefix and finds the
same block.

A deny list tested with checkNetblock lets every listed IPv6 block
through.

Problem types
-------------
- CWE-1025 Comparison Using Wrong Factors

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158687                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158687

  Distribution:  Net-Netmask
      Versions:  before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions before 3.000 for Perl allow memory exhaustion
because checkNetblock adds a table entry for each block it does not
find

Description
-----------
Net::Netmask versions before 3.000 for Perl allow memory exhaustion
because checkNetblock adds a table entry for each block it does not
find.

Net::Netmask parses, manipulates and looks up IP network blocks.

Looking up a block with a base address that is not in the table creates
an empty entry for that address. Nothing removes these entries.

An attacker who can cause lookups of many distinct blocks grows the
table until memory runs out.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158688                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158688

  Distribution:  Net-Netmask
      Versions:  before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions before 3.000 for Perl create 0.0.0.0/0 from a
malformed hexadecimal netmask

Description
-----------
Net::Netmask versions before 3.000 for Perl create 0.0.0.0/0 from a
malformed hexadecimal netmask.

Net::Netmask parses, manipulates and looks up IP network blocks.

A netmask passed as a separate argument is treated as hexadecimal when
"0x" and a hexadecimal digit appear anywhere in it. The whole string is
then converted, and a string that does not start with a hexadecimal
number converts to 0, the netmask of 0.0.0.0/0. safe_new('10.1.2.3',
'x0xffffff00') returns 0.0.0.0/0 without an error.

A rule built from such a netmask covers every IPv4 address.

Problem types
-------------
- CWE-777 Regular Expression without Anchors

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158689                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158689

  Distribution:  Net-Netmask
      Versions:  before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions before 3.000 for Perl accept addresses and
network blocks with a trailing newline

Description
-----------
Net::Netmask versions before 3.000 for Perl accept addresses and
network blocks with a trailing newline.

Net::Netmask parses, manipulates and looks up IP network blocks.

The patterns that validate input end in "$", which also matches before
a newline at the end of the string. safe_new("10.0.0.0/8\n") returns
10.0.0.0/8 and match("10.0.0.1\n") is true. Text on a further line is
rejected.

An application that validates a string with the module and then uses
that string keeps the newline.

Problem types
-------------
- CWE-185 Incorrect Regular Expression

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes


========================================================================
CVE-2026-158691                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-158691

  Distribution:  Net-Netmask
      Versions:  before 3.000
      MetaCPAN:  https://metacpan.org/dist/Net-Netmask
      VCS Repo:  https://github.com/jmaslak/Net-Netmask


Net::Netmask versions before 3.000 for Perl accept IPv4 addresses with
trailing dots in match, findNetblock and range2cidrlist

Description
-----------
Net::Netmask versions before 3.000 for Perl accept IPv4 addresses with
trailing dots in match, findNetblock and range2cidrlist.

Net::Netmask parses, manipulates and looks up IP network blocks.

The address is split on dots and trailing empty fields are dropped, so
"10.0.0.1." and "10.0.0.1...." are read as 10.0.0.1. The constructors
reject the same text.

An application that range-checks a string with these functions and then
uses that string accepts text that is not an IPv4 address.

Problem types
-------------
- CWE-1286 Improper Validation of Syntactic Correctness of Input

Solutions
---------
Upgrade to Net-Netmask 3.000 or later.

References
----------
https://metacpan.org/release/JMASLAK/Net-Netmask-3.000/changes

```
