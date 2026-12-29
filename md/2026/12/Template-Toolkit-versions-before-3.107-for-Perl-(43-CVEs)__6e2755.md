---
title: Template-Toolkit versions before 3.107 for Perl (43 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1380
source_host: seclists.org
clip_date: 2026-12-29T10:21:47+08:00
trace_id: a139f636-7a97-48ef-8bca-69510aaf7b45
content_hash: 6c1214146e3e3cd0f4d5b48429aa0c4169635b31e9c0d8dc2701745f4ba50cfb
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
notion_page_id: 44575244-d011-8137-b2a5-fa664804f69c
ioc:
  cves:
    - CVE-2026-155543
    - CVE-2026-155544
    - CVE-2026-155545
    - CVE-2026-155546
    - CVE-2026-155547
    - CVE-2026-155548
    - CVE-2026-155549
    - CVE-2026-155550
    - CVE-2026-155551
    - CVE-2026-155552
    - CVE-2026-155553
    - CVE-2026-155554
    - CVE-2026-155555
    - CVE-2026-155556
    - CVE-2026-155557
    - CVE-2026-155560
    - CVE-2026-155561
    - CVE-2026-155563
    - CVE-2026-155564
    - CVE-2026-155567
    - CVE-2026-155600
    - CVE-2026-155601
    - CVE-2026-155602
    - CVE-2026-155603
    - CVE-2026-155605
    - CVE-2026-155606
    - CVE-2026-155607
    - CVE-2026-155608
    - CVE-2026-155609
    - CVE-2026-155610
    - CVE-2026-155611
    - CVE-2026-155612
    - CVE-2026-155613
    - CVE-2026-155614
    - CVE-2026-155615
    - CVE-2026-155616
    - CVE-2026-155617
    - CVE-2026-155618
    - CVE-2026-155619
    - CVE-2026-155621
    - CVE-2026-155623
    - CVE-2026-155624
    - CVE-2026-155684
  cwes:
    - CWE-1023
    - CWE-1287
    - CWE-1333
    - CWE-176
    - CWE-180
    - CWE-22
    - CWE-367
    - CWE-375
    - CWE-407
    - CWE-416
    - CWE-460
    - CWE-470
    - CWE-471
    - CWE-488
    - CWE-621
    - CWE-705
    - CWE-706
    - CWE-749
    - CWE-770
    - CWE-789
    - CWE-79
    - CWE-835
    - CWE-843
    - CWE-862
    - CWE-914
    - CWE-915
    - CWE-94
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Template-Toolkit versions before 3.107 for Perl (43 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Mon, 28 Dec 2026 22:38:37 +0000  

* * *

```rust
CVE-2026-155543
  Template::Stash::Context versions before 3.107 for Perl allow request
  data to call class methods and run Perl by assigning to a member of a
  string

CVE-2026-155544
  Template::Provider versions before 3.107 for Perl allow reading files
  outside INCLUDE_PATH on Windows and Cygwin via backslash
  parent-directory elements in a template name

CVE-2026-155545
  Template::Plugin::Datafile versions before 3.107 for Perl allow
  templates to read Perl package variables via PerlIO layers in the
  encoding option

CVE-2026-155546
  Template::Plugin::Assert versions before 3.107 for Perl expose one
  request's template variables to later templates via the assert
  virtual methods

CVE-2026-155547
  Template::Document versions before 3.107 for Perl allow templates to
  plant blocks in cached templates that run in other users' pages via
  blocks()

CVE-2026-155548
  Template::View versions before 3.107 for Perl allow templates to run
  Perl with EVAL_PERL disabled via unchecked base and map view options

CVE-2026-155549
  Template::VMethods versions before 3.107 for Perl expose and delete
  private members via a key argument to the item, exists, defined,
  delete and sort virtual methods

CVE-2026-155550
  Template::Directive versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled via a hash with a variable first key
  in a CALL directive

CVE-2026-155551
  Template::Stash::XS versions before 3.107 for Perl return an object's
  hash field in place of a method's error when the error quotes Perl's
  missing-method text

CVE-2026-155552
  Template::Parser versions before 3.107 for Perl allow cross-site
  scripting into other templates via a DEBUG directive honoured without
  DEBUG_DIRS

CVE-2026-155553
  Template::Filters versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled via a PerlIO layer in the redirect
  filter binmode option

CVE-2026-155554
  Template::Stash::XS versions before 3.107 for Perl build malformed
  UTF-8 strings when the list join virtual method joins UTF-8 items
  with a byte separator

CVE-2026-155555
  Template::Stash::XS versions before 3.107 for Perl read freed memory
  when a list held in a template variable is used as a variable name

CVE-2026-155556
  Template::Context versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled by passing a macro reference to
  INCLUDE

CVE-2026-155557
  Template::Plugin::Filter versions before 3.107 for Perl allow a
  template to replace the html filter for later requests via
  install_filter()

CVE-2026-155560
  Template::VMethods versions before 3.107 for Perl allow CPU
  exhaustion via a regular expression built from the size argument of
  the chunk virtual method

CVE-2026-155561
  Template::Namespace::Constants versions before 3.107 for Perl allow a
  constant value containing a backslash to run Perl with EVAL_PERL
  disabled

CVE-2026-155563
  Template::Stash versions before 3.107 for Perl leak one request's
  variables into later requests via a key in imported data that
  replaces the stash parent link

CVE-2026-155564
  Template::Plugin::String versions before 3.107 for Perl allow
  templates to run Perl with EVAL_PERL disabled by freeing the string
  text during replace()

CVE-2026-155567
  Template::Directive versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled via a double-quoted string with
  nothing to interpolate

CVE-2026-155600
  Template::Plugin::Scalar versions before 3.107 for Perl expose
  private stash members to templates via a method name with a colon
  prefix

CVE-2026-155601
  Template::Directive versions before 3.107 for Perl let the string
  Template::Iterator in FOREACH data make template processing fail

CVE-2026-155602
  Template::Plugin::Date versions before 3.107 for Perl do not restore
  the process locale when strftime() dies in format()

CVE-2026-155603
  Template::Plugins versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled when a chained plugin provider
  declines a plugin

CVE-2026-155605
  Template::Provider versions before 3.107 for Perl serve a cached
  template from outside a per-request INCLUDE_PATH when the requested
  name spells its relative path

CVE-2026-155606
  Template::Directive versions before 3.107 for Perl leak one request's
  variables into later requests when LAST or NEXT is used inside a
  MACRO

CVE-2026-155607
  Template::Stash::XS versions before 3.107 for Perl store
  auto-vivified hashes under a mis-encoded UTF-8 key, so data written
  for one name is read under another

CVE-2026-155608
  Template::Directive versions before 3.107 for Perl let a list item
  with import or loop keys take over later items and the loop iterator
  in short-form FOREACH

CVE-2026-155609
  Template::Plugin::String versions before 3.107 for Perl allow regular
  expression denial of service via the pop() and shift() argument

CVE-2026-155610
  Template::Parser versions before 3.107 for Perl allow a template file
  name containing a line feed to run Perl with EVAL_PERL disabled

CVE-2026-155611
  Template::VMethods versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled via a use after free in the list
  sort method

CVE-2026-155612
  Template::Directive versions before 3.107 for Perl loop forever when
  NEXT inside TRY or CATCH skips the last FOREACH item

CVE-2026-155613
  Template::VMethods versions before 3.107 for Perl allow memory
  exhaustion via unbounded counts in the list first, last and slice
  methods

CVE-2026-155614
  Template::Filters versions before 3.107 for Perl allow templates to
  write files outside OUTPUT_PATH via a redirect file name that changes
  after its check

CVE-2026-155615
  Template::Stash versions before 3.107 for Perl allow templates to run
  Perl with EVAL_PERL disabled via a hash slice of the root stash

CVE-2026-155616
  Template::Exception versions before 3.107 for Perl allow CPU
  exhaustion via an exception type ending in many dots in
  select_handler

CVE-2026-155617
  Template::Plugin::Dumper versions before 3.107 for Perl allow
  templates to run Perl with EVAL_PERL disabled via a Sortkeys code
  reference

CVE-2026-155618
  Template::Stash::Context versions before 3.107 for Perl allow
  templates to run Perl with EVAL_PERL disabled by overwriting the
  _CLASS stash member

CVE-2026-155619
  Template::Parser versions before 3.107 for Perl allow templates to
  run Perl with EVAL_PERL disabled via a quoted BLOCK name containing a
  newline

CVE-2026-155621
  Template::Stash::XS versions before 3.107 for Perl read freed memory
  when a macro called by the list join virtual method frees the list
  being joined

CVE-2026-155623
  Template::Directive versions before 3.107 for Perl allow templates to
  write private object members and run Perl with EVAL_PERL disabled via
  compiled BLOCK subs that accept any object as their context

CVE-2026-155624
  Template::Plugin::Filter versions before 3.107 for Perl allow
  templates to run Perl with EVAL_PERL disabled via an object passed to
  merge_config()

CVE-2026-155684
  Template::Provider versions before 3.107 for Perl allow memory
  exhaustion via an unbounded cache of missing template names

========================================================================
CVE-2026-155543                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155543

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::Context versions before 3.107 for Perl allow request
data to call class methods and run Perl by assigning to a member of a
string

Description
-----------
Template::Stash::Context versions before 3.107 for Perl allow request
data to call class methods and run Perl by assigning to a member of a
string.

Template::Stash::Context is an experimental stash, selected with the
STASH option, that lets templates choose list or scalar context.

_assign() treats any value that is not a hash or a list as an object, a
plain string included. An assignment to a member of a string therefore
calls that member as a class method of the package the string names,
with the assigned value as its argument. Where request data supplies
the string, the member name and the assigned value, it chooses the
class, the method and the argument.

A remote user can call Template::Document->new() and run arbitrary Perl
with EVAL_PERL disabled.

Problem types
-------------
- CWE-470 Use of Externally-Controlled Input to Select Classes or Code

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/c17742d64393f30723eb0124884a9667b0b65dba.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-2958-9jwr-62mw
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155544                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155544

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Provider versions before 3.107 for Perl allow reading files
outside INCLUDE_PATH on Windows and Cygwin via backslash
parent-directory elements in a template name

Description
-----------
Template::Provider versions before 3.107 for Perl allow reading files
outside INCLUDE_PATH on Windows and Cygwin via backslash
parent-directory elements in a template name.

Template::Provider loads and compiles templates for Template Toolkit.

With the RELATIVE option off, the default, fetch() and load() refuse a
template name containing ../ but treat a backslash as an ordinary
character. On Windows and Cygwin a name such as ..\secret.txt passes
that check and is joined to an INCLUDE_PATH directory as a path to its
parent.

An attacker who controls a template name can read files outside
INCLUDE_PATH through INSERT, or have them processed as templates
through process(), INCLUDE, PROCESS or WRAPPER.

Problem types
-------------
- CWE-22 Improper Limitation of a Pathname to a Restricted Directory

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/972ffb44dda5055d97dc5787b7529300d59c063b.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-2c4g-765f-jmq2
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155545                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155545

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Datafile versions before 3.107 for Perl allow
templates to read Perl package variables via PerlIO layers in the
encoding option

Description
-----------
Template::Plugin::Datafile versions before 3.107 for Perl allow
templates to read Perl package variables via PerlIO layers in the
encoding option.

Template::Plugin::Datafile constructs records from a simple data file.

new() places the encoding option inside an :encoding() layer of the
open() mode without checking it. A value such as UTF-8):scalar( closes
that layer early and adds a :scalar layer, which reads the Perl package
variable named by the file name instead.

A template author can print package variables the application never
passed to the template, such as keys or passwords loaded at startup.

Problem types
-------------
- CWE-914 Improper Control of Dynamically-Identified Variables

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/0af0ace5881cf3dd27ff0925901c50ef6ab96e44.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-2g93-wm27-9xh9
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155546                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155546

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Assert versions before 3.107 for Perl expose one
request's template variables to later templates via the assert virtual
methods

Description
-----------
Template::Plugin::Assert versions before 3.107 for Perl expose one
request's template variables to later templates via the assert virtual
methods.

Template::Plugin::Assert traps undefined values in templates.

load() installs the hash and list assert virtual methods for the whole
process, as a closure over the variables of the request that first
loads the plugin. Every later assert result, in any template the
process renders, carries those variables.

A template author can read the variables of that earlier request, such
as another user's account data or session tokens.

Problem types
-------------
- CWE-488 Exposure of Data Element to Wrong Session

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/4dc03e5499c239fd6a32028554d4c9e22b9242b1.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-2h6x-322w-4pvj
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155547                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155547

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Document versions before 3.107 for Perl allow templates to
plant blocks in cached templates that run in other users' pages via
blocks()

Description
-----------
Template::Document versions before 3.107 for Perl allow templates to
plant blocks in cached templates that run in other users' pages via
blocks().

Template::Document is the compiled template object, which the provider
caches and shares between requests.

blocks() returns the document's own table of named blocks rather than a
copy, and a template can call it on a cached document, for example one
fetched through a VIEW. Processing the document puts that table ahead
of the providers when names are looked up, so an entry a template adds
replaces the template of that name.

A template author can make every later page that processes the cached
document run a block of their choosing, with that request's variables
in scope.

Problem types
-------------
- CWE-375 Returning a Mutable Object to an Untrusted Caller

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/f64d1fc98fe179d2823eeef278b1872e2c84403c.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-2vqr-wq3m-f39c
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155548                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155548

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::View versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via unchecked base and map view options

Description
-----------
Template::View versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via unchecked base and map view options.

Template::View implements the VIEW directive. Each view keeps its
Template::Context as a private member.

_init() checks only that base is true before copying its data member
into the new view's data, and uses map as given. A template can supply
another view object as that data member, or as map, and so read that
view's private members, including its Template::Context.

A template author can call the perl filter through that context and run
arbitrary Perl with the permissions of the rendering process.

Problem types
-------------
- CWE-1287 Improper Validation of Specified Type of Input

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/a62e5c22019c69fcbfc35cf42f12390104286aef.patch
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155549                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155549

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::VMethods versions before 3.107 for Perl expose and delete
private members via a key argument to the item, exists, defined, delete
and sort virtual methods

Description
-----------
Template::VMethods versions before 3.107 for Perl expose and delete
private members via a key argument to the item, exists, defined, delete
and sort virtual methods.

Template::VMethods implements the virtual methods of template
variables.

Template Toolkit hides members whose names start with _ or . from
templates. The hash methods item, exists, defined and delete, and the
field arguments of the list sort method, do not apply that rule to a
key passed as an argument. The check in item compares against a copy of
the private-name pattern taken before it is set, so it never matches.

Where a template passes a request value as the key, a remote user can
read, test for or delete private members of application data, and sort
rows by a private field.

Problem types
-------------
- CWE-862 Missing Authorization

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/f2945d016b40536c71f94f29dcaf6b73ad70e394.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-43f3-qr9f-qr93
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155550                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155550

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl allow templates to
run Perl with EVAL_PERL disabled via a hash with a variable first key
in a CALL directive

Description
-----------
Template::Directive versions before 3.107 for Perl allow templates to
run Perl with EVAL_PERL disabled via a hash with a variable first key
in a CALL directive.

Template::Directive generates the Perl code for template directives.

call() emits the compiled CALL expression as the start of a Perl
statement. For a hash such as { $title => 1 }, Perl parses the opening
brace as a bare block, so a following / starts a pattern match that
swallows the opening quote of the next string literal, and the rest of
that literal compiles as Perl.

A template author can run arbitrary Perl with the permissions of the
rendering process.

Problem types
-------------
- CWE-94 Improper Control of Generation of Code

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/3e0c0b7d130d7aad9f2626b62e0e3b9e2c9e791a.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-5f92-hvgr-6m4x
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155551                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155551

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::XS versions before 3.107 for Perl return an object's
hash field in place of a method's error when the error quotes Perl's
missing-method text

Description
-----------
Template::Stash::XS versions before 3.107 for Perl return an object's
hash field in place of a method's error when the error quotes Perl's
missing-method text.

Template::Stash::XS is the default XS implementation of the Template
Toolkit variable store.

When a method called from a template dies with a string, the stash
treats the method as missing if Perl's missing-method text appears
anywhere in the error. Nothing checks whether the class defines the
method, and the stash falls back to the object's hash entry of the same
name.

A remote user who passes that text to a method which quotes its
argument in an error gets the field the method guards, or undef where
there is none, instead of the error.

Problem types
-------------
- CWE-1023 Incomplete Comparison with Missing Factors

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/9f0bcdc1691c4af2b5d3b51442cdbaef53d6dd96.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-5p7c-r7cm-5pjm
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155552                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155552

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Parser versions before 3.107 for Perl allow cross-site
scripting into other templates via a DEBUG directive honoured without
DEBUG_DIRS

Description
-----------
Template::Parser versions before 3.107 for Perl allow cross-site
scripting into other templates via a DEBUG directive honoured without
DEBUG_DIRS.

Template::Parser compiles template documents into Perl code.

The manual says DEBUG directives are ignored unless the DEBUG_DIRS
option is set, but [% DEBUG on %] turns DEBUG_DIRS on in the parser
even when it was not configured. The provider reuses that parser, so
every template the same Template object compiles afterwards prints the
stored DEBUG format before each directive, outside any filter.

A template author can insert markup or script into other authors' pages
that the html filter does not escape.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/a566ea2fc95efde6ec1effcaa12a8460000550de.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-64c6-qh9h-92j5
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155553                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155553

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Filters versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via a PerlIO layer in the redirect filter
binmode option

Description
-----------
Template::Filters versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via a PerlIO layer in the redirect filter
binmode option.

Template::Filters provides the post-processing filters for template
blocks.

The redirect filter passes its binmode option to binmode() unchecked. A
:scalar layer naming a package variable, such as the one holding the
prefix the code generator writes before every output statement, sends
the redirected text into that variable instead of the file.

A template author can plant Perl that runs in every template the
process compiles afterwards, including other users' pages.

Problem types
-------------
- CWE-914 Improper Control of Dynamically-Identified Variables

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/0af0ace5881cf3dd27ff0925901c50ef6ab96e44.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-6r47-wc8g-3qjv
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155554                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155554

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::XS versions before 3.107 for Perl build malformed
UTF-8 strings when the list join virtual method joins UTF-8 items with
a byte separator

Description
-----------
Template::Stash::XS versions before 3.107 for Perl build malformed
UTF-8 strings when the list join virtual method joins UTF-8 items with
a byte separator.

Template::Stash::XS is the default XS implementation of the Template
Toolkit variable store.

list_dot_join() appends the separator as raw bytes after a UTF-8 item
has upgraded the result, so a separator byte above 0x7F leaves the
joined value flagged as UTF-8 but malformed.

Where request data supplies the items or the separator, substr on the
result can copy heap memory from before the string into the page, and
the trim and collapse virtual methods never return.

Problem types
-------------
- CWE-176 Improper Handling of Unicode Encoding

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/7ffb53cba3c5de55d875d79331be37d4bbab6bcb.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-746p-x5x2-r4wx
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155555                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155555

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::XS versions before 3.107 for Perl read freed memory
when a list held in a template variable is used as a variable name

Description
-----------
Template::Stash::XS versions before 3.107 for Perl read freed memory
when a list held in a template variable is used as a variable name.

Template::Stash::XS is the default XS implementation of the Template
Toolkit variable store.

When a template variable holding a list is used as a variable name,
do_getset() walks that list as the identifier and passes the argument
lists in it to each lookup without holding a reference. A macro called
during the lookup can assign to the variable and free arguments still
in use, such as the separator list_dot_join() is appending.

A template author can print freed heap memory, including heap pointers,
into the page.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/7ffb53cba3c5de55d875d79331be37d4bbab6bcb.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-7f4v-2965-p478
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155556                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155556

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Context versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled by passing a macro reference to INCLUDE

Description
-----------
Template::Context versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled by passing a macro reference to INCLUDE.

Template::Context is the runtime context in which templates are
processed.

process() treats any code reference as a compiled template and calls it
with the live Template::Context. A template can create a reference to
one of its own macros, and INCLUDE of that reference binds the macro's
argument to the context.

Through the context a template author can turn EVAL_PERL back on and
run arbitrary Perl with the permissions of the rendering process.

Problem types
-------------
- CWE-749 Exposed Dangerous Method or Function

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/b4accc640430bd57e8d5c28296e9cb65fdcf4bf4.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-8373-2hvw-wg7w
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155557                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155557

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Filter versions before 3.107 for Perl allow a
template to replace the html filter for later requests via
install_filter()

Description
-----------
Template::Plugin::Filter versions before 3.107 for Perl allow a
template to replace the html filter for later requests via
install_filter().

Template::Plugin::Filter is the base class for filter plugins.

install_filter() is meant for a filter plugin's own init() but can be
called from any template that loads the plugin. It registers a
pass-through filter under any name, replacing an existing filter such
as html or uri, and the replacement stays in place for later requests
on the same Template object.

A template author can disable html escaping in other authors' pages, so
user data printed through the filter becomes cross-site scripting.

Problem types
-------------
- CWE-749 Exposed Dangerous Method or Function

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/4a8bf5a73188cf38decb8d62e98d357328a2f19d.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-8hmm-cj78-822p
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155560                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155560

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::VMethods versions before 3.107 for Perl allow CPU exhaustion
via a regular expression built from the size argument of the chunk
virtual method

Description
-----------
Template::VMethods versions before 3.107 for Perl allow CPU exhaustion
via a regular expression built from the size argument of the chunk
virtual method.

Template::VMethods implements the virtual methods for template
variables.

text_chunk() interpolates its size argument into a regular expression
quantifier without checking that it is a number. A size such as
1}(.*){12}x{1 closes the quantifier and appends a pattern that never
matches, so the engine tries every split of the text, and run time
grows exponentially with the repeat count.

A remote user who supplies the size can stall the rendering process for
minutes per request.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/5fc1fa76e3ac0426edbfeff99c750f113bc3c6e5.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-9g7h-grfp-667w
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155561                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155561

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Namespace::Constants versions before 3.107 for Perl allow a
constant value containing a backslash to run Perl with EVAL_PERL
disabled

Description
-----------
Template::Namespace::Constants versions before 3.107 for Perl allow a
constant value containing a backslash to run Perl with EVAL_PERL
disabled.

Template::Namespace::Constants folds CONSTANTS values into templates at
compile time.

ident() writes each folded value into the generated Perl as a
single-quoted literal, escaping single quotes but not backslashes. A
value containing \' ends the literal early, and the rest of the value
is compiled as Perl. A template can also build such a value from any
constant through a folded virtual method, such as replace().

Whoever supplies a CONSTANTS value, and any template author, can run
arbitrary Perl with the permissions of the rendering process.

Problem types
-------------
- CWE-94 Improper Control of Generation of Code

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/7d83b3282ba84a5091c7d8e55c8c7c2d30dde55a.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-c3mx-4mqr-v9w2
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155563                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155563

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash versions before 3.107 for Perl leak one request's
variables into later requests via a key in imported data that replaces
the stash parent link

Description
-----------
Template::Stash versions before 3.107 for Perl leak one request's
variables into later requests via a key in imported data that replaces
the stash parent link.

Template::Stash holds the variables of a template.

The stash keeps the link to its parent as the _PARENT member of the
same hash that holds the variables, and restores that parent at the end
of each process() call. update(), the import virtual method and the
short FOREACH form, which imports each item, copy every key of a hash
into the stash, _PARENT included.

An attacker who supplies a data record with a false _PARENT value keeps
that request's stash, with its variables, as the base for later
requests on the same Template object. Any other non-stash value makes
every later process() call die.

Problem types
-------------
- CWE-915 Improperly Controlled Modification of Dynamically-Determined
  Object Attributes

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/396aeabe754f485f09180baf1565855dd22e7297.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-cjhm-389j-72rh
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155564                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155564

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::String versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled by freeing the string text during
replace()

Description
-----------
Template::Plugin::String versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled by freeing the string text during
replace().

Template::Plugin::String is an object oriented interface for string
manipulation.

replace() substitutes in place in the object's text member. When the
search argument is a String object with a macro as its output filter,
that macro runs during the substitution and can delete the text member,
so the replacement is written into freed memory that Perl may have
reused for another value.

A template author can overwrite a value such as a plugin factory entry
and so run arbitrary Perl with the permissions of the rendering
process.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/5f7c54ff723eec47d9eef9354c2dd0ebb84296db.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-f25m-rhf2-qw23
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155567                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155567

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl allow templates to
run Perl with EVAL_PERL disabled via a double-quoted string with
nothing to interpolate

Description
-----------
Template::Directive versions before 3.107 for Perl allow templates to
run Perl with EVAL_PERL disabled via a double-quoted string with
nothing to interpolate.

Template::Directive generates the Perl code for template directives.

quoted() returns no Perl term for a double-quoted string that yields no
items, such as "$". The operator and operand that follow are joined
onto the preceding generated code, so "$" / '...' compiles to a Perl
pattern match on the single-quoted text, and a (?{ }) block in it runs
as Perl.

A template author can run arbitrary Perl with the permissions of the
rendering process.

Problem types
-------------
- CWE-94 Improper Control of Generation of Code

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/3e0c0b7d130d7aad9f2626b62e0e3b9e2c9e791a.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-fmc3-frh9-p276
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155600                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155600

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Scalar versions before 3.107 for Perl expose private
stash members to templates via a method name with a colon prefix

Description
-----------
Template::Plugin::Scalar versions before 3.107 for Perl expose private
stash members to templates via a method name with a colon prefix.

Template::Plugin::Scalar calls object methods in scalar context.

The stash refuses private names, those starting with an underscore or a
dot, as written. AUTOLOAD then strips everything up to the last :: from
the method name and reads that stash entry without checking it again,
so scalar.$n with n set to ':_PARENT' returns the _PARENT member. That
is the base stash every request starts from.

A template author can change the variables that later requests on the
same Template object see, including other users' requests.

Problem types
-------------
- CWE-180 Incorrect Behavior Order: Validate Before Canonicalize

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/330ed319c5d64f79060bf2948f322f4f85b53c01.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-g4cf-9p8w-8536
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155601                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155601

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl let the string
Template::Iterator in FOREACH data make template processing fail

Description
-----------
Template::Directive versions before 3.107 for Perl let the string
Template::Iterator in FOREACH data make template processing fail.

Template::Directive generates the Perl code for template directives.

The code generated for FOREACH uses the list value as an existing
iterator when UNIVERSAL::isa() reports it as a Template::Iterator. That
is also true of the class name as a plain string once the class is
loaded, which any earlier FOREACH does, so the string is called as an
iterator object and the loop dies.

An attacker who stores the string Template::Iterator in a value that a
template loops over, such as a form field, makes that page fail for
every visitor until the value is removed.

Problem types
-------------
- CWE-843 Access of Resource Using Incompatible Type

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/d95d879483daffd0f34c8a9124181dcb916894a0.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-gc4q-76xh-8568
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155602                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155602

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Date versions before 3.107 for Perl do not restore
the process locale when strftime() dies in format()

Description
-----------
Template::Plugin::Date versions before 3.107 for Perl do not restore
the process locale when strftime() dies in format().

Given a locale, format() switches the whole process to it before
formatting and switches back afterwards, with nothing to catch an error
in between. An all-digit time too large for localtime(), such as a
nanosecond timestamp, leaves the date empty, so strftime() dies before
the switch back.

A remote user who supplies such a time can leave the process in the
template's locale for every later request it serves, changing date,
format filter and case filter output for other users.

Problem types
-------------
- CWE-460 Improper Cleanup on Thrown Exception

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/7253323c7d85da055a4d2b86a7e5f5edc9071238.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-hc49-8gjx-5g8m
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155603                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155603

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugins versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled when a chained plugin provider declines a
plugin

Description
-----------
Template::Plugins versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled when a chained plugin provider declines a
plugin.

Template::Plugins loads plugins for the USE directive.

fetch() puts the Template::Context at the front of the caller's
argument list before it knows whether it can serve the request, and
leaves it there when it declines. When LOAD_PLUGINS chains two
providers and the first declines, the second adds the context again.
The plugin then receives it in place of the template's first argument,
so the template can read the private context back from the plugin.

A template author can use that context to run arbitrary Perl with the
permissions of the rendering process.

Problem types
-------------
- CWE-471 Modification of Assumed-Immutable Data (MAID)

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/8f850d97b262bda6d4299cde6858c7e7cb51fb2a.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-jj4c-pxm7-24cw
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155605                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155605

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Provider versions before 3.107 for Perl serve a cached
template from outside a per-request INCLUDE_PATH when the requested
name spells its relative path

Description
-----------
Template::Provider versions before 3.107 for Perl serve a cached
template from outside a per-request INCLUDE_PATH when the requested
name spells its relative path.

Template::Provider loads and compiles templates for Template Toolkit.

_fetch() caches each compiled file template under its path, the
INCLUDE_PATH directory joined with the name, and _fetch_path() looks a
requested name up in that cache before searching the INCLUDE_PATH. With
a relative directory such as tenants/alice, that cache key is also a
valid template name.

Where an application reuses one Template object and picks a relative
INCLUDE_PATH per request, such as per tenant, a user who controls the
template name can render another tenant's templates once they are
cached.

Problem types
-------------
- CWE-706 Use of Incorrectly-Resolved Name or Reference

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/b55f4ee1930ce73c77511355c5c1a5adcc71878e.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-jxpg-wpfc-wgcx
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155606                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155606

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl leak one request's
variables into later requests when LAST or NEXT is used inside a MACRO

Description
-----------
Template::Directive versions before 3.107 for Perl leak one request's
variables into later requests when LAST or NEXT is used inside a MACRO.

Template::Directive generates the Perl code for template directives.

A MACRO body is compiled into an eval between calls that localise and
restore the variable stash. A LAST, NEXT or BREAK in the body becomes a
Perl loop jump that leaves the eval and the macro before the stash is
restored. process() then restores only one level, so the context stays
on the request's stash.

Later requests on the same Template object see the earlier request's
variables, such as a signed-in user's name or CSRF token, wherever they
do not set them themselves.

Problem types
-------------
- CWE-705 Incorrect Control Flow Scoping

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/081b1d42476ef5dc6d6465b7eacbf545475a7517.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-mjjc-rj22-3r9q
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155607                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155607

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::XS versions before 3.107 for Perl store auto-vivified
hashes under a mis-encoded UTF-8 key, so data written for one name is
read under another

Description
-----------
Template::Stash::XS versions before 3.107 for Perl store auto-vivified
hashes under a mis-encoded UTF-8 key, so data written for one name is
read under another.

Template::Stash::XS is the default XS implementation of the Template
Toolkit variable store.

When an assignment such as notes.$name.text = value creates the
intermediate hash, dotop() stores it without marking the key as UTF-8.
A non-ASCII key is stored under its UTF-8 bytes read as Latin-1
characters, a different key that ordinary lookups miss. The hash slice
fetch has the same omission.

Where a template keys shared data by a user name, a user who registers
the Latin-1 spelling of another user's name can read what the template
stored for that user.

Problem types
-------------
- CWE-176 Improper Handling of Unicode Encoding

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/2d7208f701aea08b8c2423f20fb448addcbd31ec.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-mwhq-j2w2-qv59
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155608                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155608

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl let a list item with
import or loop keys take over later items and the loop iterator in
short-form FOREACH

Description
-----------
Template::Directive versions before 3.107 for Perl let a list item with
import or loop keys take over later items and the loop iterator in
short-form FOREACH.

Template::Directive generates the Perl code for template directives.

The short form [% FOREACH list %] copies each hash item's keys into the
loop's variables by looking up import on the stash, which finds a
variable named import before the hash method. The loop iterator is set
only once, before the first item. An item with an import key therefore
stops every later item being imported, and an item with a loop key
replaces the iterator.

A user who can add an item with chosen keys to such a list can repeat
it in place of every later row and set the loop.count and other
iterator values printed on the page.

Problem types
-------------
- CWE-621 Variable Extraction Error

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/6bdc36436be5f779c9346ca33ebfdc004d513bc3.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-p8j5-3qcc-92w2
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155609                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155609

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::String versions before 3.107 for Perl allow regular
expression denial of service via the pop() and shift() argument

Description
-----------
Template::Plugin::String versions before 3.107 for Perl allow regular
expression denial of service via the pop() and shift() argument.

Template::Plugin::String is an object-oriented interface for string
manipulation.

pop() and shift() are documented to remove a literal suffix or prefix,
but interpolate their argument unquoted into a substitution, so it is
matched as a regular expression.

A remote user who supplies that argument can cause catastrophic
backtracking that exhausts CPU in the rendering process.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/5fc1fa76e3ac0426edbfeff99c750f113bc3c6e5.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-q4g8-wv85-6xrc
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155610                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155610

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Parser versions before 3.107 for Perl allow a template file
name containing a line feed to run Perl with EVAL_PERL disabled

Description
-----------
Template::Parser versions before 3.107 for Perl allow a template file
name containing a line feed to run Perl with EVAL_PERL disabled.

Template::Parser compiles template documents into Perl code.

location() writes the template's file name unescaped into the #line
comment emitted before each directive, which the default FILE_INFO
option enables. A line feed in the name ends the comment, so the rest
of the name is compiled as Perl. With directive debugging on, _parse()
also writes the name unescaped into a single-quoted string, where a
quote breaks out the same way.

Someone who can name a file that the application later renders as a
template can run arbitrary Perl with the permissions of the rendering
process.

Problem types
-------------
- CWE-94 Improper Control of Generation of Code

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/7d83b3282ba84a5091c7d8e55c8c7c2d30dde55a.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-q69r-g675-m78m
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155611                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155611

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::VMethods versions before 3.107 for Perl allow templates to
run Perl with EVAL_PERL disabled via a use after free in the list sort
method

Description
-----------
Template::VMethods versions before 3.107 for Perl allow templates to
run Perl with EVAL_PERL disabled via a use after free in the list sort
method.

Template::VMethods implements the virtual methods that templates call
on variables.

list.sort reads items from the caller's live list without holding a
reference to them. Sorting a String plugin object runs its output
filter, where template code can splice the remaining items out of the
list and free them while the sort still uses them. Several other list
methods and the List and URL plugins share this pattern.

A template author can crash the rendering process, or place the
Template::Context in a freed slot and use it to run arbitrary Perl.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/fb88a5679051400a4e33bdc79152c606794fde9d.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-q95v-7fh4-gwqc
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155612                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155612

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl loop forever when
NEXT inside TRY or CATCH skips the last FOREACH item

Description
-----------
Template::Directive versions before 3.107 for Perl loop forever when
NEXT inside TRY or CATCH skips the last FOREACH item.

Template::Directive generates the Perl code for template directives.

The generated FOREACH loop ends when its error variable holds the
end-of-list status that NEXT fetches from the iterator. TRY and
anonymous BLOCK declare their own variable of the same name, so a NEXT
inside them stores that status where the loop never sees it. On the
last item the body runs again with an undefined item, and FOREACH has
no iteration limit.

A remote user who makes the last item take such a NEXT, for example
with a date that fails to format, can hold the rendering process in an
endless loop.

Problem types
-------------
- CWE-835 Loop with Unreachable Exit Condition

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/55436e0425678f028976b9bd7317be15b87a580d.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-qc69-f5q8-7fq5
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155613                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155613

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::VMethods versions before 3.107 for Perl allow memory
exhaustion via unbounded counts in the list first, last and slice
methods

Description
-----------
Template::VMethods versions before 3.107 for Perl allow memory
exhaustion via unbounded counts in the list first, last and slice
methods.

Template::VMethods implements the virtual methods that templates call
on variables.

first and last use their count, and slice its bounds, directly as a
Perl slice range without limiting them to the size of the list. The
result is padded with undef to the requested size, so memory grows with
the number rather than with the list.

A remote user whose number reaches one of these methods, such as a page
size, can exhaust memory and end the process with an out of memory
error that no eval can catch.

Problem types
-------------
- CWE-789 Memory Allocation with Excessive Size Value

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/85a637282c3f4df1c6e30a87a657a07b94aa79e6.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-qf3r-6w6p-79vf
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155614                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155614

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Filters versions before 3.107 for Perl allow templates to
write files outside OUTPUT_PATH via a redirect file name that changes
after its check

Description
-----------
Template::Filters versions before 3.107 for Perl allow templates to
write files outside OUTPUT_PATH via a redirect file name that changes
after its check.

Template::Filters implements the post-processing filters for template
blocks, including redirect, which writes the output of a FILTER block
to a file below OUTPUT_PATH.

The redirect filter rejects a file name containing ../ when the filter
is created, but reads the name again only after the FILTER block has
run. A name with overloaded stringification, such as a String plugin
object or the error exception in a CATCH block, can be extended inside
the block, so the name opened is not the name checked. INSERT and USE
check and then read their names in the same way.

A template author can create or overwrite any file the rendering
process can write, with chosen content.

Problem types
-------------
- CWE-367 Time-of-check Time-of-use (TOCTOU) Race Condition

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/2ead39ae185a95e500f9bc45348a675edecc678f.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-r5r5-3w5x-x8vg
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155615                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155615

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via a hash slice of the root stash

Description
-----------
Template::Stash versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via a hash slice of the root stash.

Template::Stash is the store for template variables.

The hash slice branch of _dotop lacks the check that keeps virtual
methods off the root stash, so a list used as a top-level variable name
slices the stash itself. The slice returns a MACRO's code reference
uncalled, and PROCESS of that reference calls it with the live
Template::Context. The XS stash reaches the same code through getref.

A template author can use the context to turn EVAL_PERL back on and run
arbitrary Perl, also in later requests on the same Template object.

Problem types
-------------
- CWE-749 Exposed Dangerous Method or Function

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/4b039aeb1c84cca9ae3adc0a086ad405d3312f1e.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-r776-vqq6-mhgc
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155616                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155616

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Exception versions before 3.107 for Perl allow CPU exhaustion
via an exception type ending in many dots in select_handler

Description
-----------
Template::Exception versions before 3.107 for Perl allow CPU exhaustion
via an exception type ending in many dots in select_handler.

Template::Exception is the exception class behind THROW, TRY and CATCH.

To find the closest CATCH handler, select_handler strips the last
dotted element from the exception type with a regex until a handler
matches. Each trailing dot costs one pass, and each pass rescans the
letters before the dots from every start position, so the cost is cubic
in the length of the type.

A remote user whose value becomes part of a thrown exception type can
tie up the rendering process for seconds of CPU per request.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/54428e4fbf5e8059be84cf7c12af0ee04269814b.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-w2v4-hv3v-gcqc
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155617                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155617

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Dumper versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled via a Sortkeys code reference

Description
-----------
Template::Plugin::Dumper versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled via a Sortkeys code reference.

Template::Plugin::Dumper is the plugin interface to Data::Dumper.

The plugin passes every option, Sortkeys and Freezer included, to the
Data::Dumper object unchecked, and get_dump_obj returns that object to
the template. Data::Dumper calls a code reference given as Sortkeys
with each hash it dumps, so a template-made closure used to dump the
plugin itself receives the plugin's private Template::Context.

A template author can use that context to turn EVAL_PERL back on and
run arbitrary Perl in the rendering process.

Problem types
-------------
- CWE-1287 Improper Validation of Specified Type of Input

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/a62e5c22019c69fcbfc35cf42f12390104286aef.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-wc32-rfvm-c9q9
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155618                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155618

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::Context versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled by overwriting the _CLASS stash
member

Description
-----------
Template::Stash::Context versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled by overwriting the _CLASS stash
member.

Template::Stash::Context is an alternative variable stash that lets
templates choose list or scalar context.

The stash reads and writes an object as a raw hash when its class
matches the _CLASS member. That member sits among the template
variables, and a macro argument such as _CLASS = 'Template::Context'
replaces it inside the macro. A template can then read the private
members of other objects and set EVAL_PERL on the live
Template::Context.

A template author can run arbitrary Perl through the perl filter, in
the current request and in later requests on the same Template object.

Problem types
-------------
- CWE-915 Improperly Controlled Modification of Dynamically-Determined
  Object Attributes

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/4daf61031094d6e289eb8866778c4752f75bc1e5.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-wh88-w5gg-xhpj
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155619                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155619

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Parser versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via a quoted BLOCK name containing a
newline

Description
-----------
Template::Parser versions before 3.107 for Perl allow templates to run
Perl with EVAL_PERL disabled via a quoted BLOCK name containing a
newline.

Template::Parser compiles template documents into Perl code.

The grammar strips the quotes from a quoted BLOCK name with a pattern
that does not match across a newline, so a name containing one keeps
its quotes. The name is then written unescaped between single quotes in
the generated Perl, for a BLOCK inside a VIEW and in compiled template
files, so the text after the inner quote runs as Perl code.

A template author can run arbitrary Perl with the permissions of the
rendering process.

Problem types
-------------
- CWE-94 Improper Control of Generation of Code

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/7d83b3282ba84a5091c7d8e55c8c7c2d30dde55a.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-whhm-pm88-c24p
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155621                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155621

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Stash::XS versions before 3.107 for Perl read freed memory
when a macro called by the list join virtual method frees the list
being joined

Description
-----------
Template::Stash::XS versions before 3.107 for Perl read freed memory
when a macro called by the list join virtual method frees the list
being joined.

Template::Stash::XS is the default XS implementation of the Template
Toolkit variable store.

When a dotted variable such as page.tags.join is evaluated, the list is
held only by its parent hash. list_dot_join() calls any code reference
found among the list items, and a macro passed in that way can delete
the list from its parent, freeing it. The loop then keeps reading the
freed list and its element array.

A template author can crash the rendering process or write freed heap
memory into the page.

Problem types
-------------
- CWE-416 Use After Free

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/aa3d8ecc1368a8ad27b96538769198739ceee4d4.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-x5h9-43rf-9mp7
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155623                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155623

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Directive versions before 3.107 for Perl allow templates to
write private object members and run Perl with EVAL_PERL disabled via
compiled BLOCK subs that accept any object as their context

Description
-----------
Template::Directive versions before 3.107 for Perl allow templates to
write private object members and run Perl with EVAL_PERL disabled via
compiled BLOCK subs that accept any object as their context.

Template::Directive generates the Perl code for template directives.

The sub compiled for each template and BLOCK checks only that its
context argument is true. A template can call one of its own blocks
through template.blocks with a View object in place of the
Template::Context, choosing the stash the block uses. Variables the
block sets are then stored directly in an object of the template's
choosing, bypassing accessors and the private-member rule.

A template author can overwrite private members of application objects,
or set EVAL_PERL on the live Template::Context and run arbitrary Perl
through the perl filter.

Problem types
-------------
- CWE-1287 Improper Validation of Specified Type of Input

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/b4accc640430bd57e8d5c28296e9cb65fdcf4bf4.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-xh5m-3p64-h3rj
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155624                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155624

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Plugin::Filter versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled via an object passed to
merge_config()

Description
-----------
Template::Plugin::Filter versions before 3.107 for Perl allow templates
to run Perl with EVAL_PERL disabled via an object passed to
merge_config().

Template::Plugin::Filter is the base class for plugin filters.

merge_config() checks only that its argument is true before copying it
as a hash, and templates can call it. Passing the plugin object itself,
as in f.merge_config(f), returns an unblessed copy that includes the
private _CONTEXT member, the live Template::Context.

A template author can use that context to load a new Template engine
with EVAL_PERL enabled and run arbitrary Perl with the permissions of
the rendering process.

Problem types
-------------
- CWE-1287 Improper Validation of Specified Type of Input

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/a62e5c22019c69fcbfc35cf42f12390104286aef.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-xj42-3qfr-f8v3
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder

========================================================================
CVE-2026-155684                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-155684

  Distribution:  Template-Toolkit
      Versions:  before 3.107
      MetaCPAN:  https://metacpan.org/dist/Template-Toolkit
      VCS Repo:  https://github.com/cpan-authors/Template2

Template::Provider versions before 3.107 for Perl allow memory
exhaustion via an unbounded cache of missing template names

Description
-----------
Template::Provider versions before 3.107 for Perl allow memory
exhaustion via an unbounded cache of missing template names.

Template::Provider loads and compiles templates.

Each template name that is not found is added to a negative cache, and
an entry is only removed when the same name is requested again.
CACHE_SIZE does not apply to this cache. With COMPILE_DIR or
COMPILE_EXT set, each missing name also adds an entry to the cache of
compiled file paths, which is never pruned.

A remote user who can choose the name of an included template, as in
INCLUDE $page, can grow the memory of a persistent process without
bound by requesting distinct missing names.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Template-Toolkit 3.107 or later.

References
----------
https://github.com/cpan-authors/Template2/commit/9c002666d9790c1d99335bb793a25f0f5602f10d.patch
https://github.com/cpan-authors/Template2/security/advisories/GHSA-rjxc-9fvq-794q
https://metacpan.org/release/ATOOMIC/Template-Toolkit-3.107/changes

Credits
-------
Anthropic's OSS Scanner, finder
```
