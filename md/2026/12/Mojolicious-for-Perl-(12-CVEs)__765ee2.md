---
title: Mojolicious for Perl (12 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1378
source_host: seclists.org
clip_date: 2026-12-29T10:02:21+08:00
trace_id: 51b3b930-2fd3-4c02-87b1-9634f2765ab6
content_hash: 65828b9dc0cab52c789458762ecc6a2cd75c50bef143406665ab2ecf9ace5728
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
notion_page_id: 44575244-d011-81da-930f-e480ad5536dd
ioc:
  cves:
    - CVE-2026-110271
    - CVE-2026-110274
    - CVE-2026-110276
    - CVE-2026-110277
    - CVE-2026-136273
    - CVE-2026-146559
    - CVE-2026-146560
    - CVE-2026-146562
    - CVE-2026-146563
    - CVE-2026-146564
    - CVE-2026-160284
    - CVE-2026-160285
  cwes:
    - CWE-404
    - CWE-407
    - CWE-444
    - CWE-754
    - CWE-770
    - CWE-79
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Mojolicious for Perl (12 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Mon, 28 Dec 2026 21:04:07 +0000  

* * *

```sql
Mojolicious is a real-time web framework.

CVE-2026-110271
  Mojo::Server::Daemon versions before 9.51 for Perl do not emit the
  finish event of WebSockets when data is sent together with the
  handshake

CVE-2026-110274
  Mojolicious::Static versions before 9.51 for Perl send more data than
  the declared Content-Length for range requests that end at the first
  byte

CVE-2026-110276
  Mojo::DOM versions before 9.51 for Perl write the content of style
  and script elements unescaped where browsers read it as markup,
  allowing cross-site scripting through sanitized HTML

CVE-2026-110277
  Mojo::DOM versions before 9.51 for Perl do not end CDATA sections,
  processing instructions and DOCTYPE declarations where browsers do,
  allowing cross-site scripting through sanitized HTML

CVE-2026-136273
  Mojo::UserAgent versions before 9.54 for Perl accept truncated
  responses as complete when the connection is closed early

CVE-2026-146559
  Mojo::DOM versions from 9.51 before 9.55 for Perl allow CPU
  exhaustion via script, style, title and textarea elements in deeply
  nested HTML

CVE-2026-146560
  Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via
  deeply nested block elements

CVE-2026-146562
  Mojo::Content::MultiPart versions before 9.55 for Perl allow memory
  exhaustion via multipart bodies with many small parts

CVE-2026-146563
  Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via
  large documents matched against :nth-child, :has and sibling
  selectors

CVE-2026-146564
  Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via list
  items and table cells in deeply nested HTML

CVE-2026-160284
  Mojo::DOM versions before 9.53 for Perl allow CPU exhaustion via HTML
  with many unterminated comments or processing instructions

CVE-2026-160285
  Mojo::DOM versions from 4.90 before 9.50 for Perl do not escape the
  content of title and textarea elements, allowing cross-site scripting
  through sanitized HTML


========================================================================
CVE-2026-110271                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-110271

  Distribution:  Mojolicious
      Versions:  before 9.51
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::Server::Daemon versions before 9.51 for Perl do not emit the
finish event of WebSockets when data is sent together with the
handshake

Description
-----------
Mojo::Server::Daemon versions before 9.51 for Perl do not emit the
finish event of WebSockets when data is sent together with the
handshake.

Mojo::Server::Daemon is a non-blocking HTTP and WebSocket server.

Data that arrives with the handshake request is parsed as a new HTTP
request, which replaces the WebSocket as the transaction of the
connection. The WebSocket is then not closed when the connection ends.

A remote client can make an application that frees resources in a
finish handler keep them for every such connection.

Problem types
-------------
- CWE-404 Improper Resource Shutdown or Release

Solutions
---------
Upgrade to Mojolicious 9.51 or later.

References
----------
https://github.com/mojolicious/mojo/commit/d2b9779bb0902a94017f060207cf90eac6d55798.patch
https://metacpan.org/release/SRI/Mojolicious-9.51/changes


========================================================================
CVE-2026-110274                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-110274

  Distribution:  Mojolicious
      Versions:  before 9.51
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojolicious::Static versions before 9.51 for Perl send more data than
the declared Content-Length for range requests that end at the first
byte

Description
-----------
Mojolicious::Static versions before 9.51 for Perl send more data than
the declared Content-Length for range requests that end at the first
byte.

Mojolicious::Static serves static files for Mojolicious applications.

For "Range: bytes=0-0" the response declares a length of 1.
Mojo::Asset::Memory treats an end offset of 0 as no limit, so the whole
asset is sent. Only assets held in memory are affected, such as files
in the DATA section of an application.

A reverse proxy that reuses the connection may read the additional data
as the response to the request of another client.

Problem types
-------------
- CWE-444 Inconsistent Interpretation of HTTP Requests

Solutions
---------
Upgrade to Mojolicious 9.51 or later.

References
----------
https://github.com/mojolicious/mojo/commit/0ecee07b959db5b66e97cd9c211c65588bad70bd.patch
https://metacpan.org/release/SRI/Mojolicious-9.51/changes


========================================================================
CVE-2026-110276                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-110276

  Distribution:  Mojolicious
      Versions:  before 9.51
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions before 9.51 for Perl write the content of style and
script elements unescaped where browsers read it as markup, allowing
cross-site scripting through sanitized HTML

Description
-----------
Mojo::DOM versions before 9.51 for Perl write the content of style and
script elements unescaped where browsers read it as markup, allowing
cross-site scripting through sanitized HTML.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

The content of these elements is stored as raw text and never escaped.
Browsers parse it as markup inside svg and math elements, and also
after strip has removed the surrounding style or script element.

An application that removes unwanted elements from untrusted HTML with
Mojo::DOM does not see the hidden markup, and the output can run
scripts in the browser of a user.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Solutions
---------
Upgrade to Mojolicious 9.51 or later.

References
----------
https://github.com/mojolicious/mojo/commit/44acf866c5fdbf42724d49ebed3f05154991b4ed.patch
https://metacpan.org/release/SRI/Mojolicious-9.51/changes


========================================================================
CVE-2026-110277                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-110277

  Distribution:  Mojolicious
      Versions:  before 9.51
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions before 9.51 for Perl do not end CDATA sections,
processing instructions and DOCTYPE declarations where browsers do,
allowing cross-site scripting through sanitized HTML

Description
-----------
Mojo::DOM versions before 9.51 for Perl do not end CDATA sections,
processing instructions and DOCTYPE declarations where browsers do,
allowing cross-site scripting through sanitized HTML.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

In HTML documents these tokens are read up to a terminator such as
"]]>" and written out unchanged. Browsers end them at the first ">", so
the text after it is markup to a browser but not to Mojo::DOM.

An application that removes unwanted elements from untrusted HTML with
Mojo::DOM does not see the hidden markup, and the output can run
scripts in the browser of a user.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Solutions
---------
Upgrade to Mojolicious 9.51 or later.

References
----------
https://github.com/mojolicious/mojo/commit/44acf866c5fdbf42724d49ebed3f05154991b4ed.patch
https://metacpan.org/release/SRI/Mojolicious-9.51/changes


========================================================================
CVE-2026-136273                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-136273

  Distribution:  Mojolicious
      Versions:  before 9.54
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::UserAgent versions before 9.54 for Perl accept truncated
responses as complete when the connection is closed early

Description
-----------
Mojo::UserAgent versions before 9.54 for Perl accept truncated
responses as complete when the connection is closed early.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

A closed connection is only reported as an error if no status line has
been received. A response cut short in the headers or the body is
returned without an error, even if it is shorter than its
Content-Length or its last chunk is missing.

An attacker who can interrupt the connection, including one protected
by TLS, can make an application use partial data as if it were
complete.

Problem types
-------------
- CWE-754 Improper Check for Unusual or Exceptional Conditions

Solutions
---------
Upgrade to Mojolicious 9.54 or later.

References
----------
https://github.com/mojolicious/mojo/commit/e6d5a54f0eb7209b8895eb135f6428a0c21d85de.patch
https://metacpan.org/release/SRI/Mojolicious-9.54/changes


========================================================================
CVE-2026-146559                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-146559

  Distribution:  Mojolicious
      Versions:  from 9.51 before 9.55
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions from 9.51 before 9.55 for Perl allow CPU exhaustion
via script, style, title and textarea elements in deeply nested HTML

Description
-----------
Mojo::DOM versions from 9.51 before 9.55 for Perl allow CPU exhaustion
via script, style, title and textarea elements in deeply nested HTML.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

For each of these start tags the parser checks the ancestors of the
element for svg and math elements. With many such tags inside deeply
nested elements, parsing takes time quadratic in the size of the
document.

An attacker who supplies HTML to an application that parses it can
block the process for seconds with a document of a few tens of
kilobytes.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.55 or later.

References
----------
https://github.com/mojolicious/mojo/commit/edf6b57c3776d4e2fb54564e91d404c2acf3ada5.patch
https://metacpan.org/release/SRI/Mojolicious-9.55/changes


========================================================================
CVE-2026-146560                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-146560

  Distribution:  Mojolicious
      Versions:  before 9.55
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via deeply
nested block elements

Description
-----------
Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via deeply
nested block elements.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

A start tag of a block element such as div closes an open p element. To
find one, the parser checks every ancestor of the current element, so
parsing takes time quadratic in the nesting depth.

An attacker who supplies HTML to an application that parses it can
block the process for seconds with a document of less than 100
kilobytes.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.55 or later.

References
----------
https://github.com/mojolicious/mojo/commit/edf6b57c3776d4e2fb54564e91d404c2acf3ada5.patch
https://metacpan.org/release/SRI/Mojolicious-9.55/changes


========================================================================
CVE-2026-146562                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-146562

  Distribution:  Mojolicious
      Versions:  before 9.55
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::Content::MultiPart versions before 9.55 for Perl allow memory
exhaustion via multipart bodies with many small parts

Description
-----------
Mojo::Content::MultiPart versions before 9.55 for Perl allow memory
exhaustion via multipart bodies with many small parts.

Mojo::Content::MultiPart parses HTTP multipart content.

An object is created and kept for each part, with no limit on their
number. A body of many empty parts uses several times the memory of a
body of the same size with one part.

A remote client can use large amounts of memory in a server with a
request below the default max_message_size, before it is routed.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.55 or later.

References
----------
https://github.com/mojolicious/mojo/commit/edf6b57c3776d4e2fb54564e91d404c2acf3ada5.patch
https://metacpan.org/release/SRI/Mojolicious-9.55/changes


========================================================================
CVE-2026-146563                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-146563

  Distribution:  Mojolicious
      Versions:  before 9.55
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via large
documents matched against :nth-child, :has and sibling selectors

Description
-----------
Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via large
documents matched against :nth-child, :has and sibling selectors.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

For selectors that depend on the position of an element, the list of
its siblings is built again for every candidate. For ":has" the
descendants of every candidate are searched, and in nested elements
these overlap. Both take time quadratic in the number of elements.

An application that uses such a selector on HTML from an untrusted
source can be blocked for seconds by a small document.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.55 or later.

References
----------
https://github.com/mojolicious/mojo/commit/9a3c3808a86c5affb490d1388f89880249b2343c.patch
https://github.com/mojolicious/mojo/commit/edf6b57c3776d4e2fb54564e91d404c2acf3ada5.patch
https://metacpan.org/release/SRI/Mojolicious-9.55/changes


========================================================================
CVE-2026-146564                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-146564

  Distribution:  Mojolicious
      Versions:  before 9.55
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via list
items and table cells in deeply nested HTML

Description
-----------
Mojo::DOM versions before 9.55 for Perl allow CPU exhaustion via list
items and table cells in deeply nested HTML.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

Start tags such as li, dd, td and tr close an open element of the same
kind. The search for it checks every ancestor up to the enclosing list
or table, or to the root if there is none, so parsing takes time
quadratic in the size of the document.

An attacker who supplies HTML to an application that parses it can
block the process for seconds with a document of a few tens of
kilobytes.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.55 or later.

References
----------
https://github.com/mojolicious/mojo/commit/edf6b57c3776d4e2fb54564e91d404c2acf3ada5.patch
https://metacpan.org/release/SRI/Mojolicious-9.55/changes


========================================================================
CVE-2026-160284                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160284

  Distribution:  Mojolicious
      Versions:  before 9.53
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions before 9.53 for Perl allow CPU exhaustion via HTML
with many unterminated comments or processing instructions

Description
-----------
Mojo::DOM versions before 9.53 for Perl allow CPU exhaustion via HTML
with many unterminated comments or processing instructions.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

For each "<!--" or "<?" the parser searches the rest of the document
for the end of the token. When there is none it treats the "<" as text
and repeats the search at the next one, in time quadratic in their
number.

An attacker who supplies HTML to an application that parses it can
block the process for seconds with a document of a few tens of
kilobytes.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.53 or later.

References
----------
https://github.com/mojolicious/mojo/commit/7ed67420a47db5da7f1c363a6205ebfab35f6d06.patch
https://metacpan.org/release/SRI/Mojolicious-9.53/changes


========================================================================
CVE-2026-160285                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160285

  Distribution:  Mojolicious
      Versions:  from 4.90 before 9.50
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo


Mojo::DOM versions from 4.90 before 9.50 for Perl do not escape the
content of title and textarea elements, allowing cross-site scripting
through sanitized HTML

Description
-----------
Mojo::DOM versions from 4.90 before 9.50 for Perl do not escape the
content of title and textarea elements, allowing cross-site scripting
through sanitized HTML.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

Entities in these elements are decoded when the document is parsed, and
the decoded text is written out unescaped. An escaped end tag such as
"&lt;/title&gt;" becomes a real one, and the text after it becomes
markup.

An application that removes unwanted elements from untrusted HTML with
Mojo::DOM does not see the hidden markup, and the output can run
scripts in the browser of a user.

Problem types
-------------
- CWE-79 Improper Neutralization of Input During Web Page Generation

Solutions
---------
Upgrade to Mojolicious 9.50 or later.

References
----------
https://github.com/mojolicious/mojo/commit/da40b9c04e31a530b05ce285fca322e135b3b780.patch
https://metacpan.org/release/SRI/Mojolicious-9.50/changes



```
