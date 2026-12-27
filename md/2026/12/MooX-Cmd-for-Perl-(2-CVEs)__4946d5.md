---
title: MooX-Cmd for Perl (2 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1350
source_host: seclists.org
clip_date: 2026-12-27T08:57:24+08:00
trace_id: 956b90c6-e65f-42e4-aa4b-abc2282de8c1
content_hash: e715218a15510e4afcbc1a904a985650056c3b46ccc3789fd8cb4a1aa6792698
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
notion_page_id: 44375244-d011-815d-bdc1-fb8fd9dbd898
ioc:
  cves:
    - CVE-2026-160349
    - CVE-2026-160350
  cwes:
    - CWE-230
    - CWE-88
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## MooX-Cmd for Perl (2 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Sat, 26 Dec 2026 22:12:36 +0000  

* * *

```sql
CVE-2026-160349
  MooX::Cmd versions before 1.002 for Perl drop empty command line
  arguments, so an option given an empty value takes the next argument
  as its value

CVE-2026-160350
  MooX::Cmd versions before 0.009 for Perl allow argument injection via
  white space in a command line argument


========================================================================
CVE-2026-160349                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160349

  Distribution:  MooX-Cmd
      Versions:  before 1.002
      MetaCPAN:  https://metacpan.org/dist/MooX-Cmd
      VCS Repo:  https://github.com/Getty/p5-moox-cmd


MooX::Cmd versions before 1.002 for Perl drop empty command line
arguments, so an option given an empty value takes the next argument as
its value

Description
-----------
MooX::Cmd versions before 1.002 for Perl drop empty command line
arguments, so an option given an empty value takes the next argument as
its value.

MooX::Cmd is an easy Moo way to build command organized CLI apps.

new_with_cmd joins @ARGV with spaces and splits the result on white
space before the command classes parse their options. An empty string
leaves only an extra space, so it disappears and the arguments after it
move up one place. With `report --owner '' --dry_run`, the owner option
is set to "--dry_run" and the dry_run flag is not set.

An attacker who can supply an empty value to an application that passes
it to such a command can change the value of that option and suppress
the argument that follows it.

Problem types
-------------
- CWE-88 Improper Neutralization of Argument Delimiters in a Command
- CWE-230 Improper Handling of Missing Values

Solutions
---------
Upgrade to MooX-Cmd 1.002 or later.

References
----------
https://metacpan.org/release/GETTY/MooX-Cmd-1.002/changes
https://github.com/Getty/p5-moox-cmd/commit/b58702dbaa08f06d9694a8517031de42b8861ec1.patch


========================================================================
CVE-2026-160350                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160350

  Distribution:  MooX-Cmd
      Versions:  before 0.009
      MetaCPAN:  https://metacpan.org/dist/MooX-Cmd
      VCS Repo:  https://github.com/Getty/p5-moox-cmd


MooX::Cmd versions before 0.009 for Perl allow argument injection via
white space in a command line argument

Description
-----------
MooX::Cmd versions before 0.009 for Perl allow argument injection via
white space in a command line argument.

MooX::Cmd is an easy Moo way to build command organized CLI apps.

new_with_cmd joins @ARGV with spaces, without quoting, and splits the
result on white space before it looks for a subcommand and the command
classes parse their options. A single argument that contains white
space becomes several. With `report --owner 'bob --admin'`, the owner
option is set to "bob" and the admin flag is set.

An attacker who can supply an argument value to an application that
runs such a command can add options or select a different subcommand,
even when the application passes the arguments as a list without a
shell.

Problem types
-------------
- CWE-88 Improper Neutralization of Argument Delimiters in a Command

Solutions
---------
Upgrade to MooX-Cmd 0.009 or later.

References
----------
https://metacpan.org/release/REHSACK/MooX-Cmd-0.009/changes
https://github.com/Getty/p5-moox-cmd/commit/0abd26c7a29d6b2d9b225af320891f224194996a.patch

```
