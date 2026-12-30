---
title: Mojolicious for Perl (69 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1394
source_host: seclists.org
clip_date: 2026-12-30T10:12:48+08:00
trace_id: 0cbdec6f-5dfc-4cb4-a5a7-4a35621d4b56
content_hash: 79dd9cfddd307e4684d3e0a58cc06647e608cbf6397b1871b38a796996a86279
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
notion_page_id: 44675244-d011-8177-b1c3-d1c71f519a66
ioc:
  cves:
    - CVE-2026-110272
    - CVE-2026-146561
    - CVE-2026-160251
    - CVE-2026-160252
    - CVE-2026-160253
    - CVE-2026-160254
    - CVE-2026-160256
    - CVE-2026-160257
    - CVE-2026-160258
    - CVE-2026-160261
    - CVE-2026-160263
    - CVE-2026-160264
    - CVE-2026-160265
    - CVE-2026-160266
    - CVE-2026-160267
    - CVE-2026-160268
    - CVE-2026-160270
    - CVE-2026-160271
    - CVE-2026-160272
    - CVE-2026-160273
    - CVE-2026-160274
    - CVE-2026-160276
    - CVE-2026-160278
    - CVE-2026-160279
    - CVE-2026-160280
    - CVE-2026-160282
    - CVE-2026-160283
    - CVE-2026-160286
    - CVE-2026-160288
    - CVE-2026-160289
    - CVE-2026-160290
    - CVE-2026-160291
    - CVE-2026-160292
    - CVE-2026-160302
    - CVE-2026-160303
    - CVE-2026-160304
    - CVE-2026-160305
    - CVE-2026-160322
    - CVE-2026-160327
    - CVE-2026-160328
    - CVE-2026-160334
    - CVE-2026-160335
    - CVE-2026-160336
    - CVE-2026-160337
    - CVE-2026-160338
    - CVE-2026-160422
    - CVE-2026-160423
    - CVE-2026-160424
    - CVE-2026-160425
    - CVE-2026-160426
    - CVE-2026-160427
    - CVE-2026-160428
    - CVE-2026-160429
    - CVE-2026-160430
    - CVE-2026-160431
    - CVE-2026-160432
    - CVE-2026-160433
    - CVE-2026-160434
    - CVE-2026-160435
    - CVE-2026-160436
    - CVE-2026-160437
    - CVE-2026-160438
    - CVE-2026-160439
    - CVE-2026-160440
    - CVE-2026-160441
    - CVE-2026-160442
    - CVE-2026-160443
    - CVE-2026-160444
    - CVE-2026-16483
  cwes:
    - CWE-113
    - CWE-116
    - CWE-1284
    - CWE-1286
    - CWE-1333
    - CWE-158
    - CWE-174
    - CWE-177
    - CWE-187
    - CWE-201
    - CWE-295
    - CWE-319
    - CWE-325
    - CWE-346
    - CWE-348
    - CWE-407
    - CWE-409
    - CWE-436
    - CWE-444
    - CWE-488
    - CWE-489
    - CWE-59
    - CWE-601
    - CWE-636
    - CWE-647
    - CWE-674
    - CWE-706
    - CWE-732
    - CWE-754
    - CWE-770
    - CWE-775
    - CWE-835
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Mojolicious for Perl (69 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Wed, 30 Dec 2026 01:32:07 +0000  

* * *

```rust
Mojolicious is a real-time web framework.

CVE-2026-16483
  Mojo::UserAgent versions before 9.55 for Perl do not apply
  max_response_size to decompressed content, allowing memory exhaustion
  via compressed responses

CVE-2026-110272
  Mojo::Message::Request versions before 9.51 for Perl remove a
  SCRIPT_NAME prefix from PATH_INFO under CGI and PSGI even if the
  server has already removed it

CVE-2026-146561
  Mojo::Content::MultiPart versions before 9.56 for Perl allow memory
  exhaustion via deeply nested multipart bodies

CVE-2026-160251
  Mojo::Headers versions before 9.56 for Perl allow HTTP header
  injection via line breaks in values set through the per-header
  methods

CVE-2026-160252
  Mojolicious::Static versions before 9.56 for Perl serve files for
  non-canonical paths, bypassing access checks on the request path

CVE-2026-160253
  Mojolicious versions before 9.56 for Perl route paths that only share
  a prefix with a mounted application to that application

CVE-2026-160254
  Mojo::Cookie::Request versions before 9.56 for Perl read additional
  cookies from the value of a single cookie

CVE-2026-160256
  Mojo::URL versions before 9.56 for Perl render a path that starts
  with two slashes as a link to another host

CVE-2026-160257
  Mojo::Server::Daemon versions before 9.56 for Perl pass requests that
  exceed the header limits to the application without any headers

CVE-2026-160258
  Mojo::UserAgent versions before 9.56 for Perl send proxy credentials
  to the target of a redirect

CVE-2026-160261
  Mojo::UserAgent versions before 9.56 for Perl send proxy credentials
  to the target server when a proxy tunnel is reused

CVE-2026-160263
  Mojo::Message versions before 9.56 for Perl decode form parameters
  with any charset named in the request Content-Type

CVE-2026-160264
  Mojo::Content versions from 9.41 before 9.56 for Perl allow CPU
  exhaustion via requests with a text/event-stream body

CVE-2026-160265
  Mojo::Content versions before 9.56 for Perl allow CPU exhaustion via
  a multipart Content-Type that is matched again on every read of the
  body

CVE-2026-160266
  Mojo::Headers versions before 9.56 for Perl do not count folded
  header lines toward max_lines

CVE-2026-160267
  Mojo::Cookie::Request versions before 9.56 for Perl allow CPU
  exhaustion via Cookie headers with many names without values

CVE-2026-160268
  Mojo::Message::Request versions before 9.56 for Perl allow CPU
  exhaustion via whitespace before the request line

CVE-2026-160270
  Mojo::Content versions before 9.56 for Perl allow HTTP request
  smuggling via a Content-Length sent with a chunked request body

CVE-2026-160271
  Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion via HTML
  with many incomplete start tags

CVE-2026-160272
  Mojo::Message versions before 9.56 for Perl allow memory exhaustion
  via unknown charset names in the Content-Type of form requests

CVE-2026-160273
  Mojo::Headers versions before 9.56 for Perl allow HTTP request
  smuggling via whitespace between a header name and the colon

CVE-2026-160274
  Mojo::Util versions before 9.56 for Perl allow CPU exhaustion via
  long entity names in html_unescape

CVE-2026-160276
  Mojo::UserAgent versions before 9.56 for Perl send cookies for HTTPS
  sites to the HTTP proxy in cleartext

CVE-2026-160278
  Mojo::DOM versions from 9.51 before 9.56 for Perl allow CPU
  exhaustion via HTML with many CDATA sections, processing instructions
  or DOCTYPE declarations

CVE-2026-160279
  Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion via long
  runs of whitespace in attribute values matched by class selectors

CVE-2026-160280
  Mojolicious::Controller versions from 9.39 before 9.56 for Perl
  accept the value of one encrypted cookie under the name of another

CVE-2026-160282
  Mojo::Content versions before 9.56 for Perl merge trailer fields of
  chunked requests into the request headers

CVE-2026-160283
  Mojo::Content versions before 9.56 for Perl allow HTTP request
  smuggling via repeated or malformed Content-Length headers

CVE-2026-160286
  Mojo::Message versions before 9.56 for Perl allow memory exhaustion
  via form bodies with many small parameters

CVE-2026-160288
  Mojo::UserAgent versions before 9.56 for Perl allow memory exhaustion
  via many 1xx informational responses in one read

CVE-2026-160289
  Mojo::UserAgent versions from 9.31 before 9.56 for Perl keep TLS
  certificate verification disabled after the insecure attribute is
  turned off

CVE-2026-160290
  Mojo::UserAgent versions before 9.56 for Perl connect to the local
  host for URLs with the empty bracketed host "[]"

CVE-2026-160291
  Mojo::UserAgent versions before 9.56 for Perl discard response size
  limits and event subscribers when a server sends a 1xx informational
  response

CVE-2026-160292
  Mojo::UserAgent::CookieJar versions from 9.35 before 9.56 for Perl
  save cookie files readable by other users and write them through a
  predictable temporary path

CVE-2026-160302
  Mojo::Server versions from 8.72 before 9.56 for Perl accept the
  X-Forwarded-Proto header from clients that are not trusted proxies

CVE-2026-160303
  Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56
  for Perl share backend cookies between clients in the proxy helpers

CVE-2026-160304
  Mojo::UserAgent::CookieJar versions before 9.56 for Perl allow
  unencrypted responses to replace Secure cookies

CVE-2026-160305
  Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56
  for Perl relay truncated chunked responses as complete in the proxy
  helpers

CVE-2026-160322
  Mojo::IOLoop::Server versions before 9.56 for Perl keep connections
  with an unfinished TLS handshake open without a timeout

CVE-2026-160327
  Mojo::IOLoop versions before 9.56 for Perl do not count unfinished
  TLS handshakes toward the connection limit

CVE-2026-160328
  Mojo::Server::Daemon versions before 9.56 for Perl allow memory
  exhaustion via WebSocket clients that send pings without reading the
  replies

CVE-2026-160334
  Mojo::UserAgent versions before 9.56 for Perl allow memory exhaustion
  via WebSocket servers that send pings without reading the replies

CVE-2026-160335
  Mojo::UserAgent::CookieJar versions before 9.56 for Perl accept
  cookies for a whole top-level domain

CVE-2026-160336
  Mojo::Path versions before 9.56 for Perl treat an escaped slash as a
  path separator, allowing path traversal in generated URLs

CVE-2026-160337
  Mojo::URL versions before 9.56 for Perl do not end the host at a
  backslash, allowing URLs to pass host checks and lead browsers to
  another site

CVE-2026-160338
  Mojolicious::Command::Author::generate::dockerfile versions from 8.65
  before 9.56 for Perl generate a Dockerfile that runs the application
  in development mode

CVE-2026-160422
  Mojo::Exception versions before 9.56 for Perl allow CPU exhaustion
  via long exception messages

CVE-2026-160423
  Mojolicious::Types versions before 9.56 for Perl allow CPU exhaustion
  via malformed Accept headers when the header size limit has been
  raised

CVE-2026-160424
  Mojolicious::Routes::Pattern versions before 9.56 for Perl allow CPU
  exhaustion via long paths matched against routes with several
  placeholders in one segment

CVE-2026-160425
  Mojolicious::Validator versions before 9.56 for Perl allow CPU
  exhaustion via whitespace in values passed to the comma_separated
  filter

CVE-2026-160426
  Mojo::EventEmitter versions before 9.56 for Perl allow CPU exhaustion
  via many one-time subscribers to an event

CVE-2026-160427
  Mojo::UserAgent::CookieJar versions before 9.56 for Perl store an
  unlimited number of cookies, allowing CPU exhaustion

CVE-2026-160428
  Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion when
  selecting, traversing or inserting nodes of large documents

CVE-2026-160429
  Mojo::Path versions before 9.56 for Perl allow CPU exhaustion via
  paths with many empty segments in canonicalize

CVE-2026-160430
  Mojo::Content versions before 9.56 for Perl allow CPU exhaustion via
  chunked bodies with many small chunks

CVE-2026-160431
  Mojo::Message::Request versions before 9.56 for Perl keep the request
  path percent-encoded, allowing access checks on the path to be
  bypassed

CVE-2026-160432
  Mojo::Message::Request versions before 9.56 for Perl decode the
  request path twice under CGI and PSGI, allowing access checks of a
  web server to be bypassed

CVE-2026-160433
  Mojo::Message::Request versions from 9.51 before 9.56 for Perl remove
  the SCRIPT_NAME prefix twice from some request paths under CGI and
  PSGI

CVE-2026-160434
  Mojolicious::Routes::Pattern versions before 9.56 for Perl do not
  escape placeholder values in generated paths

CVE-2026-160435
  Mojo::Date versions before 9.56 for Perl accept years with more than
  four digits, causing later dates to be parsed incorrectly

CVE-2026-160436
  Mojo::UserAgent versions before 9.56 for Perl reuse connections after
  incomplete requests and responses with ambiguous framing

CVE-2026-160437
  Mojo::UserAgent versions before 9.56 for Perl send cookies to the
  wrong host for URLs with a null character in the host name

CVE-2026-160438
  Mojo::Content versions from 9.55 before 9.56 for Perl check the size
  limit of compressed messages only after all received data has been
  decompressed

CVE-2026-160439
  Mojo::JSON versions before 9.56 for Perl allow memory exhaustion via
  long strings in the pure-Perl decoder

CVE-2026-160440
  Mojo::Server::Daemon versions before 9.56 for Perl allow CPU
  exhaustion via many small WebSocket messages

CVE-2026-160441
  Mojo::Transaction::WebSocket versions before 9.56 for Perl allow CPU
  exhaustion via many small compressed messages

CVE-2026-160442
  Mojo::Transaction::WebSocket versions before 9.56 for Perl continue
  to buffer data after a message has exceeded max_websocket_size

CVE-2026-160443
  Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56
  for Perl buffer whole backend responses in memory for HEAD requests
  in the proxy helpers

CVE-2026-160444
  Mojo::IOLoop::Stream versions before 9.56 for Perl allow CPU
  exhaustion via connections that are reset while the stream is paused

========================================================================
CVE-2026-16483                                       CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-16483

  Distribution:  Mojolicious
      Versions:  before 9.55
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.55 for Perl do not apply
max_response_size to decompressed content, allowing memory exhaustion
via compressed responses

Description
-----------
Mojo::UserAgent versions before 9.55 for Perl do not apply
max_response_size to decompressed content, allowing memory exhaustion
via compressed responses.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

The user agent asks for gzip compression and decompresses responses by
default. The size limit is compared only with the number of bytes
received, and the decompressed output has no limit.

A server can exhaust the memory of a client with a small response that
expands to a much larger size.

Problem types
-------------
- CWE-409 Improper Handling of Highly Compressed Data (Data
  Amplification)

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/edf6b57c3776d4e2fb54564e91d404c2acf3ada5.patch
https://metacpan.org/release/SRI/Mojolicious-9.55/changes

========================================================================
CVE-2026-110272                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-110272

  Distribution:  Mojolicious
      Versions:  before 9.51
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message::Request versions before 9.51 for Perl remove a
SCRIPT_NAME prefix from PATH_INFO under CGI and PSGI even if the server
has already removed it

Description
-----------
Mojo::Message::Request versions before 9.51 for Perl remove a
SCRIPT_NAME prefix from PATH_INFO under CGI and PSGI even if the server
has already removed it.

Mojo::Message::Request represents an HTTP request.

Any text at the start of PATH_INFO that matches SCRIPT_NAME is removed,
without requiring a separator after it. With an application mounted at
/app, requests for /app/app/admin and /app/appadmin are both dispatched
to the route for /admin.

A remote client can bypass a path rule for /app/admin in the web server
or a reverse proxy.

Problem types
-------------
- CWE-706 Use of Incorrectly-Resolved Name or Reference

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/4321f03f6a1c60148342ce83cfc5426df813c282.patch
https://metacpan.org/release/SRI/Mojolicious-9.51/changes

========================================================================
CVE-2026-146561                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-146561

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content::MultiPart versions before 9.56 for Perl allow memory
exhaustion via deeply nested multipart bodies

Description
-----------
Mojo::Content::MultiPart versions before 9.56 for Perl allow memory
exhaustion via deeply nested multipart bodies.

Mojo::Content::MultiPart parses HTTP multipart content.

A part with a multipart Content-Type of its own is parsed as nested
multipart content, with no limit on the depth. Each read is passed down
through every open level, and each level keeps its own copy of the data
in a buffer. max_buffer_size is checked for each level separately.

A remote client can make a server use more than 1 GB of memory with a
request of about 2 MB.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160251                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160251

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Headers versions before 9.56 for Perl allow HTTP header injection
via line breaks in values set through the per-header methods

Description
-----------
Mojo::Headers versions before 9.56 for Perl allow HTTP header injection
via line breaks in values set through the per-header methods.

Mojo::Headers holds the headers of an HTTP message.

The methods generated for common headers, such as location,
content_type and content_disposition, store their arguments without the
check for carriage return and line feed that add applies. to_string
writes the values out unchanged.

An application that passes untrusted text to one of these methods lets
an attacker add response headers such as Set-Cookie.

Problem types
-------------
- CWE-113 Improper Neutralization of CRLF Sequences in HTTP Headers

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160252                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160252

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Static versions before 9.56 for Perl serve files for
non-canonical paths, bypassing access checks on the request path

Description
-----------
Mojolicious::Static versions before 9.56 for Perl serve files for
non-canonical paths, bypassing access checks on the request path.

Mojolicious::Static serves static files for Mojolicious applications.

dispatch removes empty, "." and "..." segments and resolves ".." before
it looks up the file. Hooks that run earlier see the path as it was
sent, so a check for /private does not match //private/file.txt or
/.../private/file.txt.

A remote client can read static files that a before_dispatch hook is
meant to protect.

Problem types
-------------
- CWE-647 Use of Non-Canonical URL Paths for Authorization Decisions

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160253                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160253

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious versions before 9.56 for Perl route paths that only share a
prefix with a mounted application to that application

Description
-----------
Mojolicious versions before 9.56 for Perl route paths that only share a
prefix with a mounted application to that application.

Mojolicious is a web framework.

A partial route, the kind Mojolicious::Plugin::Mount creates, matches
its prefix without requiring a separator after it. With an application
mounted at /app, a request for /appadmin is dispatched to its /admin
route.

A remote client can bypass an access check on /app/admin in the host
application or in a reverse proxy.

Problem types
-------------
- CWE-187 Partial String Comparison

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160254                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160254

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Cookie::Request versions before 9.56 for Perl read additional
cookies from the value of a single cookie

Description
-----------
Mojo::Cookie::Request versions before 9.56 for Perl read additional
cookies from the value of a single cookie.

Mojo::Cookie::Request parses and generates HTTP request cookies.

An unquoted cookie value ends at a space or comma, and the text after
it is parsed as another cookie. Browsers send everything up to the next
semicolon as one value. Parsing also stops at text it can not read,
which hides the cookies that follow.

An attacker who can set a cookie from another subdomain can inject a
cookie with a __Host- or __Secure- name, which browsers do not let that
subdomain set, and replace the session of a user.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160256                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160256

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::URL versions before 9.56 for Perl render a path that starts with
two slashes as a link to another host

Description
-----------
Mojo::URL versions before 9.56 for Perl render a path that starts with
two slashes as a link to another host.

Mojo::URL parses and generates URLs.

A URL without a host is written out with its path unchanged, so the
path //example.com/x becomes a reference to the host example.com. In an
application with a wildcard route at the root, url_for, url_with and
redirect_to for the current route produce such a URL from the request
path.

An attacker can craft a link to the application whose response
redirects to, or contains links and form actions for, a host the
attacker chose.

Problem types
-------------
- CWE-601 URL Redirection to Untrusted Site

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160257                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160257

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Server::Daemon versions before 9.56 for Perl pass requests that
exceed the header limits to the application without any headers

Description
-----------
Mojo::Server::Daemon versions before 9.56 for Perl pass requests that
exceed the header limits to the application without any headers.

Mojo::Server::Daemon is a non-blocking HTTP and WebSocket server.

When a request exceeds max_lines or max_line_size, Mojo::Headers stops
parsing before it stores any header. The server logs the error and
dispatches the request anyway.

Behind a reverse proxy the request arrives without X-Forwarded-For, so
remote_address returns the address of the proxy. A client can use this
to pass address checks that trust the proxy.

Problem types
-------------
- CWE-636 Not Failing Securely

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160258                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160258

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl send proxy credentials to
the target of a redirect

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl send proxy credentials to
the target of a redirect.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

The Proxy-Authorization header generated from the proxy URL is stored
in the headers of the request. When max_redirects is set, these headers
are copied to the next request and Proxy-Authorization is not removed.
It reaches the new server if that server is contacted over HTTPS or
without the proxy.

A server that answers a proxied request can redirect it to obtain the
user name and password of the proxy.

Problem types
-------------
- CWE-201 Insertion of Sensitive Information Into Sent Data

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160261                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160261

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl send proxy credentials to
the target server when a proxy tunnel is reused

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl send proxy credentials to
the target server when a proxy tunnel is reused.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

A Proxy-Authorization header is generated from the credentials in the
proxy URL. It is suppressed for the request that opens the tunnel to an
HTTPS server, but not for later requests sent through the same
connection.

A server that receives a second request on a kept-alive connection gets
the user name and password of the proxy.

Problem types
-------------
- CWE-201 Insertion of Sensitive Information Into Sent Data

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160263                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160263

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message versions before 9.56 for Perl decode form parameters with
any charset named in the request Content-Type

Description
-----------
Mojo::Message versions before 9.56 for Perl decode form parameters with
any charset named in the request Content-Type.

Mojo::Message is the base class for HTTP requests and responses.

The charset is read from anywhere in the header, including the quoted
value of another parameter, and any encoding known to Encode is
accepted. With UTF-7, the value "+ADw-script+AD4-" reaches the
application as "<script>".

An attacker can pass a filter in front of the application that reads
the parameters as UTF-8.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160264                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160264

  Distribution:  Mojolicious
      Versions:  from 9.41 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions from 9.41 before 9.56 for Perl allow CPU
exhaustion via requests with a text/event-stream body

Description
-----------
Mojo::Content versions from 9.41 before 9.56 for Perl allow CPU
exhaustion via requests with a text/event-stream body.

Mojo::Content is the base class for HTTP message content.

The body of any message with this Content-Type, requests included, is
parsed as Server-Sent Events. Each read searches the whole buffer for
the end of an event again, up to the max_buffer_size of 256 KiB.

A remote client that sends a body in small pieces can keep a server
process busy. The application does not need to use Server-Sent Events.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160265                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160265

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions before 9.56 for Perl allow CPU exhaustion via a
multipart Content-Type that is matched again on every read of the body

Description
-----------
Mojo::Content versions before 9.56 for Perl allow CPU exhaustion via a
multipart Content-Type that is matched again on every read of the body.

Mojo::Content is the base class for HTTP message content.

The pattern that extracts the multipart boundary is not anchored and
takes time quadratic in the length of a Content-Type that repeats the
word "multipart". When it finds no boundary it runs again each time
more of the body arrives.

A remote client that sends a body in small pieces can keep a server
process busy.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://github.com/mojolicious/mojo/commit/50313c6f8b6d57bfc69437836de3044027269d23.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160266                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160266

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Headers versions before 9.56 for Perl do not count folded header
lines toward max_lines

Description
-----------
Mojo::Headers versions before 9.56 for Perl do not count folded header
lines toward max_lines.

Mojo::Headers holds the headers of an HTTP message.

parse compares max_lines with the number of headers, and a continuation
line is appended to the previous header without adding one. A header
can therefore grow by any number of continuation lines.

A remote client can make a server hold a header of up to
max_message_size, 16 MiB by default, in memory for each connection.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160267                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160267

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Cookie::Request versions before 9.56 for Perl allow CPU
exhaustion via Cookie headers with many names without values

Description
-----------
Mojo::Cookie::Request versions before 9.56 for Perl allow CPU
exhaustion via Cookie headers with many names without values.

Mojo::Cookie::Request parses and generates HTTP request cookies.

The header splitter in Mojo::Util tries several patterns after each
name. When no value or separator follows, each of them scans the rest
of the header before it fails, so parsing takes time quadratic in the
number of names.

A remote client can block a server for seconds with one request inside
the default header limits, on any route that reads a cookie or the
session.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160268                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160268

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message::Request versions before 9.56 for Perl allow CPU
exhaustion via whitespace before the request line

Description
-----------
Mojo::Message::Request versions before 9.56 for Perl allow CPU
exhaustion via whitespace before the request line.

Mojo::Message::Request represents an HTTP request.

A request that begins with a line feed bypasses the max_line_size check
on the start line. extract_start_line then matches a pattern that
backtracks over the leading whitespace, in time quadratic in its
length.

A remote client can block the event loop of a server for seconds with a
few kilobytes of whitespace.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160270                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160270

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions before 9.56 for Perl allow HTTP request
smuggling via a Content-Length sent with a chunked request body

Description
-----------
Mojo::Content versions before 9.56 for Perl allow HTTP request
smuggling via a Content-Length sent with a chunked request body.

Mojo::Content is the base class for HTTP message content.

After a chunked body is decoded, a Content-Length the client sent as a
header or as a trailer field is kept and used to frame the same request
again. A larger value appends the next request on the connection to the
body. A smaller value leaves decoded body bytes behind, and
Mojo::Server::Daemon parses them as the next request.

Behind a reverse proxy that forwards both headers or the trailer
fields, an attacker can send a request the proxy did not inspect.

Problem types
-------------
- CWE-444 Inconsistent Interpretation of HTTP Requests

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/4561daa0658a1ee8350717009c4bdd548be79972.patch
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160271                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160271

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion via HTML
with many incomplete start tags

Description
-----------
Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion via HTML
with many incomplete start tags.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

An unquoted attribute value may contain "<", so the attributes of a
start tag that is never closed are matched through every later tag to
the end of the document. The parser then goes back, treats the "<" as
text and repeats the scan at the next tag. Parse time is quadratic in
the number of such tags.

An attacker who supplies HTML to an application that parses it can
block the process for seconds with a few kilobytes.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://github.com/mojolicious/mojo/commit/50313c6f8b6d57bfc69437836de3044027269d23.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160272                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160272

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message versions before 9.56 for Perl allow memory exhaustion via
unknown charset names in the Content-Type of form requests

Description
-----------
Mojo::Message versions before 9.56 for Perl allow memory exhaustion via
unknown charset names in the Content-Type of form requests.

Mojo::Message is the base class for HTTP requests and responses.

Form parameters are decoded with the charset named in the request
Content-Type. Mojo::Util caches encoding lookups by name and keeps an
entry for a name that does not resolve. The cache is never pruned.

A remote client can grow the memory of a worker without bound by
sending requests with distinct charset names.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160273                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160273

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Headers versions before 9.56 for Perl allow HTTP request
smuggling via whitespace between a header name and the colon

Description
-----------
Mojo::Headers versions before 9.56 for Perl allow HTTP request
smuggling via whitespace between a header name and the colon.

Mojo::Headers holds the headers of an HTTP message.

parse keeps whitespace before the colon as part of the header name, so
"Content-Length : 24" is stored under a name nothing reads. The request
is taken to have no body, and Mojo::Server::Daemon parses the body
bytes as the next request on the connection.

Behind a reverse proxy that honours and forwards such a header, an
attacker can send a request the proxy did not inspect.

Problem types
-------------
- CWE-444 Inconsistent Interpretation of HTTP Requests

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/4561daa0658a1ee8350717009c4bdd548be79972.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160274                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160274

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Util versions before 9.56 for Perl allow CPU exhaustion via long
entity names in html_unescape

Description
-----------
Mojo::Util versions before 9.56 for Perl allow CPU exhaustion via long
entity names in html_unescape.

Mojo::Util provides utility functions for Mojolicious.

An ampersand followed by word characters is matched as an entity name
of any length. The name is looked up by removing one character at a
time until a known entity is left, in time quadratic in its length.
Mojo::DOM decodes every text node and attribute value this way.

An attacker who supplies text or HTML to an application that decodes or
parses it can block the process for a long time with a small input.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160276                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160276

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl send cookies for HTTPS
sites to the HTTP proxy in cleartext

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl send cookies for HTTPS
sites to the HTTP proxy in cleartext.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

The cookie jar is applied to the CONNECT request that opens a tunnel
through the proxy. Cookies for the target site, Secure ones included,
are added to that request, which is sent before TLS starts. A
Set-Cookie header in the reply of the proxy is stored for the target
site.

The proxy operator, or anyone on the path to the proxy, can read
session cookies and set cookies for the site.

Problem types
-------------
- CWE-319 Cleartext Transmission of Sensitive Information

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160278                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160278

  Distribution:  Mojolicious
      Versions:  from 9.51 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::DOM versions from 9.51 before 9.56 for Perl allow CPU exhaustion
via HTML with many CDATA sections, processing instructions or DOCTYPE
declarations

Description
-----------
Mojo::DOM versions from 9.51 before 9.56 for Perl allow CPU exhaustion
via HTML with many CDATA sections, processing instructions or DOCTYPE
declarations.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

In HTML mode each of these tokens is matched up to its long terminator,
such as "]]>", and then cut at the first ">". Parsing resumes after
that ">", so with one terminator at the end of the document every token
scans the rest of it again. Parse time is quadratic in the size of the
document.

An attacker who supplies HTML to an application that parses it can
block the process for a long time with a small document.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160279                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160279

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion via long
runs of whitespace in attribute values matched by class selectors

Description
-----------
Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion via long
runs of whitespace in attribute values matched by class selectors.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

For class selectors and the "~=" attribute operator, Mojo::DOM::CSS
matches the attribute value of each candidate element against a pattern
that backtracks over runs of whitespace, in time quadratic in the
length of the run.

An application that runs such a selector, for example find('.foo'), on
HTML from an untrusted source can be blocked for seconds by one long
class attribute.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160280                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160280

  Distribution:  Mojolicious
      Versions:  from 9.39 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Controller versions from 9.39 before 9.56 for Perl accept
the value of one encrypted cookie under the name of another

Description
-----------
Mojolicious::Controller versions from 9.39 before 9.56 for Perl accept
the value of one encrypted cookie under the name of another.

Mojolicious::Controller is the controller base class of the Mojolicious
web framework.

encrypted_cookie encrypts the value with ChaCha20-Poly1305 and empty
associated data, so the ciphertext is not bound to the cookie name. All
encrypted cookies of an application share one key. signed_cookie
authenticates the name together with the value.

A user can move a value they hold from one encrypted cookie to another,
for example from a display name to a role.

Problem types
-------------
- CWE-325 Missing Cryptographic Step

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/9d3346099fe2e887bac1018b248c771f72bd3fdb.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160282                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160282

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions before 9.56 for Perl merge trailer fields of
chunked requests into the request headers

Description
-----------
Mojo::Content versions before 9.56 for Perl merge trailer fields of
chunked requests into the request headers.

Mojo::Content is the base class for HTTP message content.

The trailer section after the last chunk is parsed into the same header
object as the request headers. No field names are excluded, and the
fields need not be announced in a Trailer header.

A client can add values to headers such as X-Forwarded-For, Cookie and
Authorization that a reverse proxy or filter did not see in the header
section.

Problem types
-------------
- CWE-444 Inconsistent Interpretation of HTTP Requests

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160283                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160283

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions before 9.56 for Perl allow HTTP request
smuggling via repeated or malformed Content-Length headers

Description
-----------
Mojo::Content versions before 9.56 for Perl allow HTTP request
smuggling via repeated or malformed Content-Length headers.

Mojo::Content is the base class for HTTP message content.

A Content-Length that is not a number, including the joined value of
two Content-Length headers, is treated as 0 and the request is
accepted. Mojo::Server::Daemon then parses the body as the next request
on the connection.

Behind a reverse proxy that forwards such a request and frames it by
the first value, an attacker can send a request the proxy did not
inspect.

Problem types
-------------
- CWE-444 Inconsistent Interpretation of HTTP Requests

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/4561daa0658a1ee8350717009c4bdd548be79972.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160286                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160286

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message versions before 9.56 for Perl allow memory exhaustion via
form bodies with many small parameters

Description
-----------
Mojo::Message versions before 9.56 for Perl allow memory exhaustion via
form bodies with many small parameters.

Mojo::Message is the base class for HTTP requests and responses.

body_params splits an application/x-www-form-urlencoded body into
parameters with no limit on their number. Each pair is decoded and kept
as two values, so a body of minimal "a=&" fields uses several times the
memory of a body of the same size with one field.

A remote client can use large amounts of memory in a worker with a
single request below max_message_size.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/b69bbbb54740cdca0603432c76571c12506cf4d0.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160288                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160288

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl allow memory exhaustion
via many 1xx informational responses in one read

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl allow memory exhaustion
via many 1xx informational responses in one read.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

client_read calls itself for each 1xx response left in the data it was
given, with no limit on their number. Many short 1xx responses in one
read drive the recursion until memory runs out.

A server can exhaust the memory of a client that sends it a request.

Problem types
-------------
- CWE-674 Uncontrolled Recursion

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160289                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160289

  Distribution:  Mojolicious
      Versions:  from 9.31 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions from 9.31 before 9.56 for Perl keep TLS
certificate verification disabled after the insecure attribute is
turned off

Description
-----------
Mojo::UserAgent versions from 9.31 before 9.56 for Perl keep TLS
certificate verification disabled after the insecure attribute is
turned off.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

With insecure set, the user agent writes SSL_verify_mode 0 into the
hash held by its tls_options attribute, not into a copy. The setting
stays there when insecure is cleared and applies to every later
connection.

An application that reuses one user agent for an unverified request and
then for verified ones accepts any certificate on the later
connections.

Problem types
-------------
- CWE-295 Improper Certificate Validation

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/3ccf436d2ac46b989e414ea388e5e9a0eefe0a71.patch
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160290                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160290

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl connect to the local host
for URLs with the empty bracketed host "[]"

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl connect to the local host
for URLs with the empty bracketed host "[]".

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

Mojo::URL keeps "[]" as the host. When the user agent connects, the
brackets are removed and the empty address defaults to 127.0.0.1.

An application that checks the host of a URL before fetching it does
not see a loopback address, and the request goes to a service on the
local host.

Problem types
-------------
- CWE-1286 Improper Validation of Syntactic Correctness of Input

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160291                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160291

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl discard response size
limits and event subscribers when a server sends a 1xx informational
response

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl discard response size
limits and event subscribers when a server sends a 1xx informational
response.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

After an unexpected 1xx response the transaction replaces its response
object with a new one. The new object has the default limits and none
of the subscribers attached to the original.

A server can precede its response with a 1xx response to exceed a
max_response_size the application set, and to bypass handlers that
stream or check the body.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160292                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160292

  Distribution:  Mojolicious
      Versions:  from 9.35 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent::CookieJar versions from 9.35 before 9.56 for Perl save
cookie files readable by other users and write them through a
predictable temporary path

Description
-----------
Mojo::UserAgent::CookieJar versions from 9.35 before 9.56 for Perl save
cookie files readable by other users and write them through a
predictable temporary path.

Mojo::UserAgent::CookieJar is the cookie jar of Mojo::UserAgent.

save writes the cookies to the file name with the process id appended
and renames that file into place. The file gets the permissions the
umask allows, commonly 0644, and the write follows a symbolic link at
the temporary path.

Other local users can read the saved cookies. A local user with write
access to the directory can make save overwrite another file.

Problem types
-------------
- CWE-732 Incorrect Permission Assignment for Critical Resource
- CWE-59 Improper Link Resolution Before File Access

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160302                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160302

  Distribution:  Mojolicious
      Versions:  from 8.72 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Server versions from 8.72 before 9.56 for Perl accept the
X-Forwarded-Proto header from clients that are not trusted proxies

Description
-----------
Mojo::Server versions from 8.72 before 9.56 for Perl accept the
X-Forwarded-Proto header from clients that are not trusted proxies.

Mojo::Server is the base class of the Mojolicious HTTP servers.

Setting trusted_proxies turns on reverse_proxy for every connection.
The list is used to evaluate X-Forwarded-For, but "X-Forwarded-Proto:
https" sets the request scheme whoever sent it.

A client that connects to the server directly can make a plaintext
request appear as HTTPS to is_secure, and bypass redirects or checks
that require HTTPS.

Problem types
-------------
- CWE-348 Use of Less Trusted Source

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160303                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160303

  Distribution:  Mojolicious
      Versions:  from 8.18 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56 for
Perl share backend cookies between clients in the proxy helpers

Description
-----------
Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56 for
Perl share backend cookies between clients in the proxy helpers.

Mojolicious::Plugin::DefaultHelpers provides the default helpers of
Mojolicious, including proxy->get_p, proxy->post_p and proxy->start_p,
which forward a request to a backend server.

The helpers send the request with the user agent of the application,
which has one cookie jar for all clients. A cookie the backend sets for
one client is stored there and sent with the proxied requests of
others.

When the backend uses cookies for its sessions, a client can read or
change data in the session of another user.

Problem types
-------------
- CWE-488 Exposure of Data Element to Wrong Session

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160304                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160304

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent::CookieJar versions before 9.56 for Perl allow
unencrypted responses to replace Secure cookies

Description
-----------
Mojo::UserAgent::CookieJar versions before 9.56 for Perl allow
unencrypted responses to replace Secure cookies.

Mojo::UserAgent::CookieJar is the cookie jar of Mojo::UserAgent.

collect checks the domain and path of a new cookie but not whether the
response came over HTTPS. add then replaces a stored cookie with the
same domain, path and name, even one with the Secure attribute.

An attacker who can forge a plain HTTP response for the host can
replace a session cookie, and later HTTPS requests are sent with a
session the attacker chose.

Problem types
-------------
- CWE-346 Origin Validation Error

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160305                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160305

  Distribution:  Mojolicious
      Versions:  from 8.18 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56 for
Perl relay truncated chunked responses as complete in the proxy helpers

Description
-----------
Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56 for
Perl relay truncated chunked responses as complete in the proxy
helpers.

Mojolicious::Plugin::DefaultHelpers provides the default helpers of
Mojolicious, including proxy->get_p, proxy->post_p and proxy->start_p,
which forward a request to a backend server.

When the backend response ends, the helpers write the final chunk to
the client without checking for an error. A response cut short by a
closed connection or a timeout is ended the same way as a complete one.

An attacker who can interrupt the connection to the backend can make
clients and caches accept a truncated response as complete.

Problem types
-------------
- CWE-754 Improper Check for Unusual or Exceptional Conditions

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160322                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160322

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::IOLoop::Server versions before 9.56 for Perl keep connections
with an unfinished TLS handshake open without a timeout

Description
-----------
Mojo::IOLoop::Server versions before 9.56 for Perl keep connections
with an unfinished TLS handshake open without a timeout.

Mojo::IOLoop::Server is the non-blocking TCP server used by the
Mojolicious HTTP servers.

No timer is started when a connection to a TLS listener is accepted.
The inactivity timeout only applies once the handshake has finished, so
a connection that sends nothing, or stops partway through the
handshake, stays open until the client closes it.

A remote client can use up the file descriptors of a server by opening
idle connections.

Problem types
-------------
- CWE-775 Missing Release of File Descriptor or Handle after Effective
  Lifetime

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/2bf8a6436df947ffdde83501c1442ab6d834dfb2.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160327                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160327

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::IOLoop versions before 9.56 for Perl do not count unfinished TLS
handshakes toward the connection limit

Description
-----------
Mojo::IOLoop versions before 9.56 for Perl do not count unfinished TLS
handshakes toward the connection limit.

Mojo::IOLoop is the event loop used by the Mojolicious HTTP servers.

A server stops accepting connections when their number reaches
max_connections. A connection to a TLS listener is only counted once
its handshake has finished, so any number of connections can wait in
the handshake.

A remote client can use up the file descriptors of a server regardless
of the configured limit.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160328                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160328

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Server::Daemon versions before 9.56 for Perl allow memory
exhaustion via WebSocket clients that send pings without reading the
replies

Description
-----------
Mojo::Server::Daemon versions before 9.56 for Perl allow memory
exhaustion via WebSocket clients that send pings without reading the
replies.

Mojo::Server::Daemon is a non-blocking HTTP and WebSocket server.

Each ping frame is answered with a pong frame. The server keeps reading
from a connection while earlier output is waiting to be written, so the
pong frames for a client that does not read them are queued in memory
without a limit.

A remote client that can open a WebSocket can exhaust the memory of the
server.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/38e30cb1e4eb6c1e984a23bc97b9a755b0444fa4.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160334                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160334

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl allow memory exhaustion
via WebSocket servers that send pings without reading the replies

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl allow memory exhaustion
via WebSocket servers that send pings without reading the replies.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

Each ping frame is answered with a pong frame, and the number of pong
frames waiting to be written is not limited. When the server does not
read them, they are queued in memory.

A server can exhaust the memory of a client that opens a WebSocket to
it.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160335                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160335

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent::CookieJar versions before 9.56 for Perl accept cookies
for a whole top-level domain

Description
-----------
Mojo::UserAgent::CookieJar versions before 9.56 for Perl accept cookies
for a whole top-level domain.

Mojo::UserAgent::CookieJar is the cookie jar of Mojo::UserAgent.

collect accepts any Domain attribute that is a suffix of the host name,
including one with a single label. A response from attacker.example can
set a cookie for the domain "example", which is then sent to every host
under it.

An attacker whose server the user agent visits can set cookies for
unrelated sites, for example to make later requests use a session the
attacker chose.

Problem types
-------------
- CWE-346 Origin Validation Error

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160336                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160336

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Path versions before 9.56 for Perl treat an escaped slash as a
path separator, allowing path traversal in generated URLs

Description
-----------
Mojo::Path versions before 9.56 for Perl treat an escaped slash as a
path separator, allowing path traversal in generated URLs.

Mojo::Path represents the path of a Mojo::URL object.

The path is unescaped before it is split on slashes, so "..%2Fadmin"
becomes the two segments ".." and "admin" and is written out as
"../admin". This happens when a relative path is merged into a URL,
even if the value was escaped with url_escape.

An attacker who controls a path segment of a URL that an application
requests can direct the request to a different resource on the same
server.

Problem types
-------------
- CWE-177 Improper Handling of URL Encoding (Hex Encoding)

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160337                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160337

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::URL versions before 9.56 for Perl do not end the host at a
backslash, allowing URLs to pass host checks and lead browsers to
another site

Description
-----------
Mojo::URL versions before 9.56 for Perl do not end the host at a
backslash, allowing URLs to pass host checks and lead browsers to
another site.

Mojo::URL parses and generates URLs.

parse ends the host only at a slash, question mark or number sign.
Browsers also end it at a backslash. For
`https://evil.example\@trusted.example/` the host method returns
trusted.example, and a browser goes to evil.example.

An attacker can use such a URL to redirect users to another site from
an application that checks the host of a URL before redirecting to it.

Problem types
-------------
- CWE-436 Interpretation Conflict
- CWE-601 URL Redirection to Untrusted Site

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160338                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160338

  Distribution:  Mojolicious
      Versions:  from 8.65 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Command::Author::generate::dockerfile versions from 8.65
before 9.56 for Perl generate a Dockerfile that runs the application in
development mode

Description
-----------
Mojolicious::Command::Author::generate::dockerfile versions from 8.65
before 9.56 for Perl generate a Dockerfile that runs the application in
development mode.

Mojolicious::Command::Author::generate::dockerfile is the command that
creates a Dockerfile for a Mojolicious application.

The generated Dockerfile starts the prefork server without a mode, and
the default is development. In this mode the error page for an
exception shows the configuration of the application.

A remote client that can trigger an exception can read secrets from the
configuration, such as the session secret, and use that to forge
session cookies.

Problem types
-------------
- CWE-489 Active Debug Code

Workarounds
-----------
Upgrading does not change a Dockerfile that has already been generated.
Add `-m production` to the prefork command in it and rebuild the image.

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160422                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160422

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Exception versions before 9.56 for Perl allow CPU exhaustion via
long exception messages

Description
-----------
Mojo::Exception versions before 9.56 for Perl allow CPU exhaustion via
long exception messages.

Mojo::Exception provides exceptions with context information.

inspect searches the message for text of the form "at FILE line
NUMBER". From every "at" the pattern scans the rest of the line, so a
message with many incomplete matches takes time quadratic in its
length.

A remote client can block the event loop of an application for seconds
when request data becomes part of an exception message.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160423                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160423

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Types versions before 9.56 for Perl allow CPU exhaustion
via malformed Accept headers when the header size limit has been raised

Description
-----------
Mojolicious::Types versions before 9.56 for Perl allow CPU exhaustion
via malformed Accept headers when the header size limit has been
raised.

Mojolicious::Types manages the MIME types of a Mojolicious application.

In the pattern that detect applies to each item of the header, a tab
matches both the type name and the optional whitespace after it. An
item with a long run of tabs that does not match takes time quadratic
in the length of the run.

A remote client can block the event loop of an application that uses
content negotiation and accepts header lines well above the default
max_line_size of 8 KiB.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160424                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160424

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Routes::Pattern versions before 9.56 for Perl allow CPU
exhaustion via long paths matched against routes with several
placeholders in one segment

Description
-----------
Mojolicious::Routes::Pattern versions before 9.56 for Perl allow CPU
exhaustion via long paths matched against routes with several
placeholders in one segment.

Mojolicious::Routes::Pattern compiles the route patterns of a
Mojolicious application.

A route such as /<year>-<month>-<day> becomes a regular expression with
one greedy group for each placeholder. For a path of repeated
separators that does not match, every way of dividing it between the
groups is tried.

A remote client can block the event loop of an application with such a
route for seconds with a path of 1 to 2 kB.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://github.com/mojolicious/mojo/commit/f755553d10f5d9c56d4c8494b34bb6207b2b15fd.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160425                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160425

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Validator versions before 9.56 for Perl allow CPU
exhaustion via whitespace in values passed to the comma_separated
filter

Description
-----------
Mojolicious::Validator versions before 9.56 for Perl allow CPU
exhaustion via whitespace in values passed to the comma_separated
filter.

Mojolicious::Validator validates request parameters.

The filter splits the value with a pattern that begins with optional
whitespace. In a long run of whitespace without a comma the match is
tried again from every position, in time quadratic in the length of the
run.

A remote client can block the event loop of an application that uses
the filter for seconds with one parameter.

Problem types
-------------
- CWE-1333 Inefficient Regular Expression Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160426                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160426

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::EventEmitter versions before 9.56 for Perl allow CPU exhaustion
via many one-time subscribers to an event

Description
-----------
Mojo::EventEmitter versions before 9.56 for Perl allow CPU exhaustion
via many one-time subscribers to an event.

Mojo::EventEmitter is the event emitter base class of Mojolicious.

A subscriber added with once removes itself when it is called, and
unsubscribe searches the whole list of subscribers to do so. Emitting
an event takes time quadratic in the number of one-time subscribers.

A remote WebSocket client that causes an application to send many
messages with a drain callback can block its event loop for seconds.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160427                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160427

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent::CookieJar versions before 9.56 for Perl store an
unlimited number of cookies, allowing CPU exhaustion

Description
-----------
Mojo::UserAgent::CookieJar versions before 9.56 for Perl store an
unlimited number of cookies, allowing CPU exhaustion.

Mojo::UserAgent::CookieJar is the cookie jar of Mojo::UserAgent.

add compares each new cookie with every cookie already stored for the
domain, and there is no limit on their number. The time to store
cookies is quadratic in their number.

A server that sets many cookies over several responses can block a
client for seconds.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160428                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160428

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion when
selecting, traversing or inserting nodes of large documents

Description
-----------
Mojo::DOM versions before 9.56 for Perl allow CPU exhaustion when
selecting, traversing or inserting nodes of large documents.

Mojo::DOM is an HTML and XML DOM parser with CSS selectors.

Matching a relative selector such as ":has(> p)", stepping through
siblings with next or previous, and inserting nodes found in one
document into another each take time quadratic in the number of
elements.

An attacker who supplies HTML to an application that uses one of these
operations can block the process for seconds with a small document.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160429                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160429

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Path versions before 9.56 for Perl allow CPU exhaustion via paths
with many empty segments in canonicalize

Description
-----------
Mojo::Path versions before 9.56 for Perl allow CPU exhaustion via paths
with many empty segments in canonicalize.

Mojo::Path represents the path of a Mojo::URL object.

canonicalize removes empty and dot segments from the list one at a
time, and each removal can move a large part of the list. The time
taken is quadratic in the number of segments.

An attacker can block an application that canonicalizes untrusted paths
of several hundred kilobytes. Paths within the default header size
limits are not long enough.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160430                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160430

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions before 9.56 for Perl allow CPU exhaustion via
chunked bodies with many small chunks

Description
-----------
Mojo::Content versions before 9.56 for Perl allow CPU exhaustion via
chunked bodies with many small chunks.

Mojo::Content is the base class for HTTP message content.

Removing a chunk header from the buffer takes time proportional to the
data that follows it, so parsing takes time quadratic in the size of a
body made of many small chunks.

A remote client can block the event loop of a server for seconds with a
request below the default max_message_size.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160431                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160431

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message::Request versions before 9.56 for Perl keep the request
path percent-encoded, allowing access checks on the path to be bypassed

Description
-----------
Mojo::Message::Request versions before 9.56 for Perl keep the request
path percent-encoded, allowing access checks on the path to be
bypassed.

Mojo::Message::Request represents an HTTP request.

The path of the request URL is a string as the client sent it, while
the router decodes it before matching. A request for "/%61dmin" is
dispatched to the route for /admin, but its path does not compare equal
to "/admin".

A remote client can bypass access checks that compare the request path
in a hook or an under callback.

Problem types
-------------
- CWE-177 Improper Handling of URL Encoding (Hex Encoding)

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160432                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160432

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message::Request versions before 9.56 for Perl decode the request
path twice under CGI and PSGI, allowing access checks of a web server
to be bypassed

Description
-----------
Mojo::Message::Request versions before 9.56 for Perl decode the request
path twice under CGI and PSGI, allowing access checks of a web server
to be bypassed.

Mojo::Message::Request represents an HTTP request.

PATH_INFO has already been percent-decoded by the web server, but it is
parsed as an encoded path and decoded again. A request for "/%2561dmin"
arrives as "/%61dmin" and is dispatched to the route for /admin.

A remote client can bypass a path rule for /admin in the web server or
a reverse proxy.

Problem types
-------------
- CWE-174 Double Decoding of the Same Data

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160433                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160433

  Distribution:  Mojolicious
      Versions:  from 9.51 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Message::Request versions from 9.51 before 9.56 for Perl remove
the SCRIPT_NAME prefix twice from some request paths under CGI and PSGI

Description
-----------
Mojo::Message::Request versions from 9.51 before 9.56 for Perl remove
the SCRIPT_NAME prefix twice from some request paths under CGI and
PSGI.

Mojo::Message::Request represents an HTTP request.

The prefix is removed from PATH_INFO unless REQUEST_URI starts with
SCRIPT_NAME followed by PATH_INFO. A path with additional slashes or
dot segments does not pass this comparison. With an application mounted
at /app, a request for /app//app/admin is dispatched to the route for
/admin.

A remote client can bypass a path rule for /app/admin in the web server
or a reverse proxy.

Problem types
-------------
- CWE-706 Use of Incorrectly-Resolved Name or Reference

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/f755553d10f5d9c56d4c8494b34bb6207b2b15fd.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160434                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160434

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Routes::Pattern versions before 9.56 for Perl do not
escape placeholder values in generated paths

Description
-----------
Mojolicious::Routes::Pattern versions before 9.56 for Perl do not
escape placeholder values in generated paths.

Mojolicious::Routes::Pattern renders the paths that url_for generates
from routes.

Values are inserted into the path unchanged, including slashes and dot
segments. For a route /user/:id, the value "../admin" gives the path
/user/../admin, which clients resolve to /admin.

An attacker who controls a placeholder value can make links and
redirects of an application point to a different resource.

Problem types
-------------
- CWE-116 Improper Encoding or Escaping of Output

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/28711bc6f697c02254f9ae1aa2e4188085a57214.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160435                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160435

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Date versions before 9.56 for Perl accept years with more than
four digits, causing later dates to be parsed incorrectly

Description
-----------
Mojo::Date versions before 9.56 for Perl accept years with more than
four digits, causing later dates to be parsed incorrectly.

Mojo::Date parses and generates HTTP dates.

parse passes the year to Time::Local, which caches a value for each
month and does not distinguish years that are 65536 apart. After a date
in the year 67562 has been parsed, dates in the same month of 2026 are
65536 years off until the process is restarted.

A remote client can use a header such as If-Modified-Since to make date
comparisons in a server process give wrong results.

Problem types
-------------
- CWE-1284 Improper Validation of Specified Quantity in Input

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/50313c6f8b6d57bfc69437836de3044027269d23.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160436                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160436

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl reuse connections after
incomplete requests and responses with ambiguous framing

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl reuse connections after
incomplete requests and responses with ambiguous framing.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

A connection is kept for later requests even if the response arrived
before the request had been sent completely, or if the response had
conflicting Content-Length headers or malformed chunks. The two ends
can then disagree about where the exchange ended.

A server or intermediary that answers in this way can cause a later
response on the connection to be attributed to the wrong request.

Problem types
-------------
- CWE-444 Inconsistent Interpretation of HTTP Requests

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160437                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160437

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::UserAgent versions before 9.56 for Perl send cookies to the wrong
host for URLs with a null character in the host name

Description
-----------
Mojo::UserAgent versions before 9.56 for Perl send cookies to the wrong
host for URLs with a null character in the host name.

Mojo::UserAgent is a non-blocking HTTP and WebSocket user agent.

The host name is not checked for null characters. The cookie jar
compares the whole name, while the connection is made to the part
before the null character. For "192.0.2.1%00.example.com" the cookies
for example.com are sent to 192.0.2.1.

An attacker who controls a URL or a redirect that the user agent
follows can read cookies stored for another domain.

Problem types
-------------
- CWE-158 Improper Neutralization of Null Byte or NUL Character

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160438                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160438

  Distribution:  Mojolicious
      Versions:  from 9.55 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Content versions from 9.55 before 9.56 for Perl check the size
limit of compressed messages only after all received data has been
decompressed

Description
-----------
Mojo::Content versions from 9.55 before 9.56 for Perl check the size
limit of compressed messages only after all received data has been
decompressed.

Mojo::Content is the base class for HTTP message content.

_decompress inflates everything received in one read and keeps the
output. The decompressed size is compared with max_message_size
afterwards, so one read can produce hundreds of times the limit.

A server can use large amounts of memory in a client with a small
compressed response, even if the client has set max_response_size.

Problem types
-------------
- CWE-409 Improper Handling of Highly Compressed Data (Data
  Amplification)

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160439                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160439

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::JSON versions before 9.56 for Perl allow memory exhaustion via
long strings in the pure-Perl decoder

Description
-----------
Mojo::JSON versions before 9.56 for Perl allow memory exhaustion via
long strings in the pure-Perl decoder.

Mojo::JSON is a JSON encoder and decoder.

The decoder matches a string with a pattern that repeats a group, and
the regular expression engine keeps state for every repetition.
Decoding a 4 MB string takes about 1.5 GB of memory. The pure-Perl
decoder is used when Cpanel::JSON::XS is not installed or
`MOJO_NO_JSON_XS=1` is set.

An attacker who supplies JSON to an application can exhaust its memory
with a small document.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160440                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160440

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Server::Daemon versions before 9.56 for Perl allow CPU exhaustion
via many small WebSocket messages

Description
-----------
Mojo::Server::Daemon versions before 9.56 for Perl allow CPU exhaustion
via many small WebSocket messages.

Mojo::Server::Daemon is a non-blocking HTTP and WebSocket server.

Each write to a WebSocket connection adds its own drain callback. When
a client sends many small messages at once and the application answers
each of them, the callbacks are processed in time quadratic in their
number.

A remote client can block the event loop of a server for many seconds
with a few hundred kilobytes of messages.

Problem types
-------------
- CWE-407 Inefficient Algorithmic Complexity

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160441                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160441

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Transaction::WebSocket versions before 9.56 for Perl allow CPU
exhaustion via many small compressed messages

Description
-----------
Mojo::Transaction::WebSocket versions before 9.56 for Perl allow CPU
exhaustion via many small compressed messages.

Mojo::Transaction::WebSocket implements the WebSocket protocol for the
Mojolicious server and user agent.

server_read processes all frames it has received before it returns.
With compression, each message of a few hundred bytes can expand to
max_websocket_size, 256 KiB by default, and no other connection is
served until all of them have been decompressed.

A remote peer can block the event loop for seconds with about a
megabyte of messages.

Problem types
-------------
- CWE-409 Improper Handling of Highly Compressed Data (Data
  Amplification)

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160442                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160442

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::Transaction::WebSocket versions before 9.56 for Perl continue to
buffer data after a message has exceeded max_websocket_size

Description
-----------
Mojo::Transaction::WebSocket versions before 9.56 for Perl continue to
buffer data after a message has exceeded max_websocket_size.

Mojo::Transaction::WebSocket implements the WebSocket protocol for the
Mojolicious server and user agent.

When a message exceeds the limit a close frame is sent, but later
frames are still parsed and added to the message.

A remote peer that keeps sending continuation frames can use memory
beyond the configured limit.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160443                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160443

  Distribution:  Mojolicious
      Versions:  from 8.18 before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56 for
Perl buffer whole backend responses in memory for HEAD requests in the
proxy helpers

Description
-----------
Mojolicious::Plugin::DefaultHelpers versions from 8.18 before 9.56 for
Perl buffer whole backend responses in memory for HEAD requests in the
proxy helpers.

Mojolicious::Plugin::DefaultHelpers provides the default helpers of
Mojolicious, including proxy->get_p, proxy->post_p and proxy->start_p,
which forward a request to a backend server.

The helpers copy the data they receive from the backend to the response
for the client. The body of a response to a HEAD request is never sent,
so the data stays in memory.

A remote client can exhaust the memory of an application that forwards
large resources by sending HEAD requests.

Problem types
-------------
- CWE-770 Allocation of Resources Without Limits or Throttling

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes

========================================================================
CVE-2026-160444                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-160444

  Distribution:  Mojolicious
      Versions:  before 9.56
      MetaCPAN:  https://metacpan.org/dist/Mojolicious
      VCS Repo:  https://github.com/mojolicious/mojo

Mojo::IOLoop::Stream versions before 9.56 for Perl allow CPU exhaustion
via connections that are reset while the stream is paused

Description
-----------
Mojo::IOLoop::Stream versions before 9.56 for Perl allow CPU exhaustion
via connections that are reset while the stream is paused.

Mojo::IOLoop::Stream is the non-blocking I/O stream used by the
Mojolicious server and user agent.

Write errors are ignored and left for the next read to handle, but a
stream paused with stop is not read. With the EV event loop, a paused
stream that still has data to send is reported as writable again after
each failed write, so the write is repeated without a pause until the
inactivity timeout closes the connection. The poll event loop is not
affected.

A remote client that resets such a connection can keep a server process
busy.

Problem types
-------------
- CWE-835 Loop with Unreachable Exit Condition

Solutions
---------
Upgrade to Mojolicious 9.56 or later.

References
----------
https://github.com/mojolicious/mojo/commit/139a8bdb2bc06bb6b757dd86af85d0814bb28019.patch
https://metacpan.org/release/SRI/Mojolicious-9.56/changes
```
