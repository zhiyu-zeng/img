---
title: CHI for Perl (5 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1291
source_host: seclists.org
clip_date: 2026-12-24T08:23:14+08:00
trace_id: 5dfecc93-0247-4916-bcef-d67393c5e174
content_hash: ea9d7da2910f824da75d46ee4f7b3fda13826bcdd6ab8b3142ef41d6d390c25a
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
notion_page_id: 44075244-d011-8192-9433-c02631d672e8
ioc:
  cves:
    - CVE-2026-140322
    - CVE-2026-140323
    - CVE-2026-140324
    - CVE-2026-140325
    - CVE-2026-140326
  cwes:
    - CWE-176
    - CWE-362
    - CWE-379
    - CWE-672
    - CWE-770
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## CHI for Perl (5 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Wed, 23 Dec 2026 00:28:26 +0000  

* * *

```sql
CVE-2026-140322
  CHI::Driver::File versions before 0.62 for Perl can return another
  key's cached value when forked processes write to the cache
  concurrently

CVE-2026-140323
  CHI::Driver versions before 0.62 for Perl leave cache entries valid
  after expire when the key is a reference, contains wide characters or
  is too long

CVE-2026-140324
  CHI::Driver::Memory versions before 0.62 for Perl allow memory
  exhaustion via lookups of missing keys in a size-limited cache

CVE-2026-140325
  CHI::Driver::File versions before 0.62 for Perl allow local users to
  read or plant cached values via a shared default directory

CVE-2026-140326
  CHI::Driver versions before 0.63 for Perl allow different keys to
  share a cache entry via inconsistent UTF-8 encoding in transform_key


========================================================================
CVE-2026-140322                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-140322

  Distribution:  CHI
      Versions:  before 0.62
      MetaCPAN:  https://metacpan.org/dist/CHI
      VCS Repo:  https://github.com/jonswar/perl-chi


CHI::Driver::File versions before 0.62 for Perl can return another
key's cached value when forked processes write to the cache
concurrently

Description
-----------
CHI::Driver::File versions before 0.62 for Perl can return another
key's cached value when forked processes write to the cache
concurrently.

CHI::Driver::File is the file-based cache driver for the CHI caching
interface.

Each value is written to a temporary file and then renamed into place.
The temporary name comes from a UUID and a counter held in memory, and
a process that has already written to a File cache passes both on when
it forks, so its children generate the same sequence of names. Two
children storing different keys in the same directory at the same time
can write to one temporary file, which is then renamed to only one of
the keys. Neither set() call reports an error.

In a preforking application, a user can be served another user's cached
data, such as a session or an authorization result.

Problem types
-------------
- CWE-362 Concurrent Execution using Shared Resource with Improper
  Synchronization

Workarounds
-----------
For deployments that cannot upgrade to CHI 0.62, do not write to or
clear a File cache before forking worker processes.

Solutions
---------
Upgrade to CHI 0.62 or later.

References
----------
https://github.com/jonswar/perl-chi/commit/0c8ed4cb03abb76711d2b7f077274e5010bed95e.patch
https://metacpan.org/release/ASB/CHI-0.62/changes


========================================================================
CVE-2026-140323                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-140323

  Distribution:  CHI
      Versions:  before 0.62
      MetaCPAN:  https://metacpan.org/dist/CHI
      VCS Repo:  https://github.com/jonswar/perl-chi


CHI::Driver versions before 0.62 for Perl leave cache entries valid
after expire when the key is a reference, contains wide characters or
is too long

Description
-----------
CHI::Driver versions before 0.62 for Perl leave cache entries valid
after expire when the key is a reference, contains wide characters or
is too long.

CHI::Driver is the base class for all CHI cache drivers.

Entries are stored under a transformed key: references are serialized,
strings with characters above 0xFF are encoded as UTF-8, and keys
longer than max_key_length (248 for the File driver) are digested.
expire() finds the entry by its transformed key but writes the new
expiration time back under the original key, so the stored entry is
unchanged. By default a failed write is only logged. The busy_lock
option of get() has the same fault. The RawMemory driver is not
affected, because it updates the stored object directly.

An application that revokes a cached session or permission with
expire() continues to accept it until its original expiration time.

Problem types
-------------
- CWE-672 Operation on a Resource after Expiration or Release

Workarounds
-----------
For deployments that cannot upgrade to CHI 0.62, use remove() instead
of expire() to invalidate entries.

Solutions
---------
Upgrade to CHI 0.62 or later.

References
----------
https://github.com/jonswar/perl-chi/commit/d25d57a10831b18b0f3a3f29c9117f351119f01a.patch
https://metacpan.org/release/ASB/CHI-0.62/changes


========================================================================
CVE-2026-140324                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-140324

  Distribution:  CHI
      Versions:  before 0.62
      MetaCPAN:  https://metacpan.org/dist/CHI
      VCS Repo:  https://github.com/jonswar/perl-chi


CHI::Driver::Memory versions before 0.62 for Perl allow memory
exhaustion via lookups of missing keys in a size-limited cache

Description
-----------
CHI::Driver::Memory versions before 0.62 for Perl allow memory
exhaustion via lookups of missing keys in a size-limited cache.

CHI::Driver::Memory is the in-process memory cache driver for the CHI
caching interface.

When max_size or is_size_aware is set, fetch() records a last-used time
for every key looked up, whether or not the key is in the cache. The
record holds the full key, does not count towards max_size, and is not
deleted by clear(). The RawMemory driver inherits the same code.

An attacker who can choose the keys that an application looks up, such
as session identifiers or URLs, can grow the memory of the process
without limit.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to CHI 0.62 or later.

References
----------
https://github.com/jonswar/perl-chi/commit/0a0cfc752e8e9a405aeda5fecf0bd9564fa1eabf.patch
https://metacpan.org/release/ASB/CHI-0.62/changes


========================================================================
CVE-2026-140325                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-140325

  Distribution:  CHI
      Versions:  before 0.62
      MetaCPAN:  https://metacpan.org/dist/CHI
      VCS Repo:  https://github.com/jonswar/perl-chi


CHI::Driver::File versions before 0.62 for Perl allow local users to
read or plant cached values via a shared default directory

Description
-----------
CHI::Driver::File versions before 0.62 for Perl allow local users to
read or plant cached values via a shared default directory.

CHI::Driver::File is the file-based cache driver for the CHI caching
interface.

When root_dir is not set, the cache is kept in chi-driver-file under
the system temporary directory, the same path for every user.
Directories and files are created with modes 0775 and 0666 before the
umask is applied, and an existing directory is used without checking
who owns it.

A local user can read the values cached by another user's application
where the umask permits it. A local user who creates the directory
first can also choose the values that the application reads from its
cache.

Problem types
-------------
- CWE-379 Creation of Temporary File in Directory with Insecure
  Permissions

Workarounds
-----------
For deployments that cannot upgrade to CHI 0.62, set root_dir to a
directory that only the application's user can access.

Solutions
---------
Upgrade to CHI 0.62 or later.

References
----------
https://github.com/jonswar/perl-chi/commit/eac12a3fd95a17c061a36a437f645481d0c6f506.patch
https://metacpan.org/release/ASB/CHI-0.62/changes


========================================================================
CVE-2026-140326                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-140326

  Distribution:  CHI
      Versions:  before 0.63
      MetaCPAN:  https://metacpan.org/dist/CHI
      VCS Repo:  https://github.com/jonswar/perl-chi


CHI::Driver versions before 0.63 for Perl allow different keys to share
a cache entry via inconsistent UTF-8 encoding in transform_key

Description
-----------
CHI::Driver versions before 0.63 for Perl allow different keys to share
a cache entry via inconsistent UTF-8 encoding in transform_key.

CHI::Driver is the base class for all CHI cache drivers.

A key is encoded as UTF-8 only when it contains a character above 0xFF,
and any other string is used unchanged. A key with such a character
therefore maps to the same entry as the Latin-1 string made of its
UTF-8 bytes. For example, U+0121 and the two-character string U+00C4
U+00A1 are the same key.

Where keys are built from user-chosen strings such as account names, an
attacker who picks a colliding name can read or overwrite another
user's cached data.

Problem types
-------------
- CWE-176 Improper Handling of Unicode Encoding

Workarounds
-----------
For deployments that cannot upgrade to CHI 0.63, encode every key as
UTF-8 before passing it to CHI.

Solutions
---------
Upgrade to CHI 0.63 or later. Clear persistent caches or switch to a
new namespace before upgrading.

References
----------
https://github.com/jonswar/perl-chi/commit/8c988a9da5a62db9c64c9cd9ef57f751560ec941.patch
https://metacpan.org/release/ASB/CHI-0.63/changes

```
