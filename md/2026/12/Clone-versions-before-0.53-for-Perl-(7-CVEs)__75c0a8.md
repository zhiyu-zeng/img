---
title: Clone versions before 0.53 for Perl (7 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1224
source_host: seclists.org
clip_date: 2026-12-17T08:17:03+08:00
trace_id: 71eb627f-bc20-4ca2-8261-e91292de55bc
content_hash: 3004f5f3e7b46da75ac1185cdb80e587b7b12504a0c7cbce173c5fbada1d17e8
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
notion_page_id: 43975244-d011-811e-9373-d002f83abee8
ioc:
  cves:
    - CVE-2026-151077
    - CVE-2026-151078
    - CVE-2026-151079
    - CVE-2026-151080
    - CVE-2026-151081
    - CVE-2026-151082
    - CVE-2026-154483
  cwes:
    - CWE-401
    - CWE-416
    - CWE-770
    - CWE-835
    - CWE-843
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Clone versions before 0.53 for Perl (7 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Wed, 16 Dec 2026 22:28:28 +0000  

* * *

```sql
CVE-2026-151077
  Clone versions before 0.53 for Perl leave data held in
  threads::shared arrays shared with the clone, so writes to the clone
  change the original

CVE-2026-151078
  Clone versions before 0.53 for Perl give new data a stale clone when
  a tied FETCH frees data already cloned and the new data reuses its
  address

CVE-2026-151079
  Clone versions from 0.48_07 before 0.53 for Perl read freed memory
  when a tied FETCH changes the hash being cloned

CVE-2026-151080
  Clone versions from 0.50_01 before 0.53 for Perl allow memory
  exhaustion by copying a scalar held in many slots once per slot past
  the recursion limit

CVE-2026-151081
  Clone versions from 0.48_02 before 0.53 for Perl loop until memory is
  exhausted when cloning a threads::shared hash that refers to itself

CVE-2026-151082
  Clone versions from 0.48_02 before 0.53 for Perl leak memory when
  cloning data with weak reference cycles dies part way

CVE-2026-154483
  Clone versions before 0.53 for Perl read freed memory when a tied
  FETCH run during the clone unties the variable being cloned


========================================================================
CVE-2026-151077                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151077

  Distribution:  Clone
      Versions:  before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions before 0.53 for Perl leave data held in threads::shared
arrays shared with the clone, so writes to the clone change the
original

Description
-----------
Clone versions before 0.53 for Perl leave data held in threads::shared
arrays shared with the clone, so writes to the clone change the
original.

Clone recursively copies Perl data structures.

An element of a threads::shared array, or a shared element passed to
clone directly, is read through a proxy. clone does not copy the hash,
array or object such an element refers to, so the clone refers to the
shared original. Past the recursion limit, an element of a shared array
is kept in the clone as the proxy itself, which does not keep the array
alive.

Writes through the clone change the shared original in every thread.
Once the shared array is freed, the clone reads and writes freed
memory.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/adf1763e7e0489d89b94447846dcba46f7199af9.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes


========================================================================
CVE-2026-151078                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151078

  Distribution:  Clone
      Versions:  before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions before 0.53 for Perl give new data a stale clone when a
tied FETCH frees data already cloned and the new data reuses its
address

Description
-----------
Clone versions before 0.53 for Perl give new data a stale clone when a
tied FETCH frees data already cloned and the new data reuses its
address.

Clone recursively copies Perl data structures.

clone records each copied source by its address and holds a reference
to the copy but not to the source. If perl code run during the clone,
such as a tied FETCH, frees a recorded source, data allocated later at
the same address is given the earlier clone.

The clone can hold another record's data, or a value of another type
where the source has a hash or scalar. A FETCH that frees a container
clone is still walking may also cause reads of freed memory.

Problem types
-------------
- CWE-843 Access of Resource Using Incompatible Type ('Type Confusion')
- CWE-416 Use After Free

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/6c161f28dc6042f53ca70f51c9322e19d2c94bf9.patch
https://github.com/cpan-authors/Clone/commit/ed7b74102f606615c73b88f53c90f466caa839d0.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes


========================================================================
CVE-2026-151079                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151079

  Distribution:  Clone
      Versions:  from 0.48_07 before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions from 0.48_07 before 0.53 for Perl read freed memory when
a tied FETCH changes the hash being cloned

Description
-----------
Clone versions from 0.48_07 before 0.53 for Perl read freed memory when
a tied FETCH changes the hash being cloned.

Clone recursively copies Perl data structures.

clone copies a hash by walking its entries and cloning each value
before it reads the entry's key. Cloning the value can run a tied
FETCH. A FETCH that clears or rebuilds the source hash frees the entry
and its key before they are read. From version 0.50, past the recursion
limit, a FETCH that lists the hash restarts the walk, which then never
ends.

The copy can get a key read from freed memory or a value stored under
the wrong key, or the process can crash.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/45908c94f2a2ac419b6641316024954ae1c3230d.patch
https://github.com/cpan-authors/Clone/commit/ad0e419e2115349566671f9bbb12a252f91feeb4.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes


========================================================================
CVE-2026-151080                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151080

  Distribution:  Clone
      Versions:  from 0.50_01 before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions from 0.50_01 before 0.53 for Perl allow memory
exhaustion by copying a scalar held in many slots once per slot past
the recursion limit

Description
-----------
Clone versions from 0.50_01 before 0.53 for Perl allow memory
exhaustion by copying a scalar held in many slots once per slot past
the recursion limit.

Clone recursively copies Perl data structures.

Past the recursion limit, clone copies each plain scalar without
checking whether it has already copied it. A scalar held in N slots
becomes N separate scalars, and the clone no longer shares it the way
the source does.

A structure holding one large string in many slots makes a clone many
times its size, which can exhaust memory.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/aec34eb53035bb530cde1878ffca38cc913c3f03.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes


========================================================================
CVE-2026-151081                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151081

  Distribution:  Clone
      Versions:  from 0.48_02 before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions from 0.48_02 before 0.53 for Perl loop until memory is
exhausted when cloning a threads::shared hash that refers to itself

Description
-----------
Clone versions from 0.48_02 before 0.53 for Perl loop until memory is
exhausted when cloning a threads::shared hash that refers to itself.

Clone recursively copies Perl data structures.

clone reads threads::shared data through its tie, and each read of a
shared reference returns a new proxy. Copied data is recorded by
address, so a shared hash met again is never recognised and a cycle
through shared data is followed without end.

Problem types
-------------
- CWE-835 Loop with Unreachable Exit Condition ('Infinite Loop')

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/8eb659c4a14d43fdf2bb8242c85e01094f9b255f.patch
https://github.com/cpan-authors/Clone/commit/4098992e7899418318bc654b0f1ba618f54b3784.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes


========================================================================
CVE-2026-151082                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-151082

  Distribution:  Clone
      Versions:  from 0.48_02 before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions from 0.48_02 before 0.53 for Perl leak memory when
cloning data with weak reference cycles dies part way

Description
-----------
Clone versions from 0.48_02 before 0.53 for Perl leak memory when
cloning data with weak reference cycles dies part way.

Clone recursively copies Perl data structures.

clone makes each weak reference in the copy strong and weakens them all
once the copy is complete. If the clone dies part way, for example in a
tied FETCH, that step never runs, so a cycle that is weak in the source
is strong in the partial copy and is never freed.

Each failed clone leaks its partial copy, so repeated failures can grow
memory without bound.

Problem types
-------------
- CWE-401 Missing Release of Memory after Effective Lifetime

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/60221640fcd0379ec1fbf79b6bdd4134324b2713.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes


========================================================================
CVE-2026-154483                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-154483

  Distribution:  Clone
      Versions:  before 0.53
      MetaCPAN:  https://metacpan.org/dist/Clone
      VCS Repo:  https://github.com/cpan-authors/Clone


Clone versions before 0.53 for Perl read freed memory when a tied FETCH
run during the clone unties the variable being cloned

Description
-----------
Clone versions before 0.53 for Perl read freed memory when a tied FETCH
run during the clone unties the variable being cloned.

Clone recursively copies Perl data structures.

To copy a tied variable, clone clones its tie object and then goes on
reading the variable's tie magic. Cloning the tie object can run perl
code, such as the FETCH of a tied scalar it refers to. If that code
unties the variable, perl frees the magic and clone reads freed memory,
which can crash the process.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Clone 0.53 or later.

References
----------
https://github.com/cpan-authors/Clone/commit/0909f37bdc27891dee80a72cd0d0ddd66892d338.patch
https://metacpan.org/release/ATOOMIC/Clone-0.53/changes

```
