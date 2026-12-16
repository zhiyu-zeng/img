---
title: "Apache Wicket: 10 CVEs fixed in 10.13.0 and 11.1.0"
source: https://seclists.org/oss-sec/2026/q4/1207
source_host: seclists.org
clip_date: 2026-12-16T08:50:33+08:00
trace_id: 326866e2-14a7-4193-a014-ece08907779b
content_hash: cfee6026537b1ccb540fb8bbb029e4c7e1142f5b847d823d7b6fa2ef7f39022d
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
notion_page_id: 43875244-d011-817e-914c-eca0246a6d10
ioc:
  cves:
    - CVE-2026-120394
    - CVE-2026-123778
    - CVE-2026-135192
    - CVE-2026-135469
    - CVE-2026-137928
    - CVE-2026-143880
    - CVE-2026-145855
    - CVE-2026-147398
    - CVE-2026-147527
    - CVE-2026-147544
    - CVE-2026-82898
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Apache Wicket: 10 CVEs fixed in 10.13.0 and 11.1.0

* * *

*From*: Emond Papegaaij <papegaaij () apache org>  
*Date*: Tue, 15 Dec 2026 21:31:03 +0100  

* * *

```python
On 15 December the Apache Wicket PMC published 10 security advisories.
All of the issues are fixed in Apache Wicket 10.13.0 and 11.1.0, and we
recommend upgrading. Wicket 9.x and older are end of life and receive no
fixes; several of these issues also affect those releases, as noted per
advisory. Users of those releases should move to Wicket 10 (LTS) or 11.

Apache Wicket: Denial of service through inefficient regular expression
in UrlValidator
CVE-2026-120394 (MEDIUM):
https://lists.apache.org/thread/do1rjb5hn64z4zdv5pxocgkn5zdck1gz
UrlValidator checks the authority part of a URL with a regular
expression that backtracks quadratically when the authority contains no
'@'. A long value submitted to a form field validated by UrlValidator,
including UrlTextField, keeps a request thread busy for minutes to
hours, and repeated requests can exhaust the server's request threads.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
1.4.0

Apache Wicket: XSS via bundle css classes written unescaped into
JavaScript by AutoLabelResolver and AjaxFileDropBehavior
CVE-2026-123778 (HIGH):
https://lists.apache.org/thread/jmghqfw87kdmhg5wxxyossk476dmcpmk
AutoLabelResolver (wicket:for) writes the css classes from the resource
bundle keys AutoLabel.CSS.error, AutoLabel.CSS.required and
AutoLabel.CSS.disabled into JavaScript string literals without escaping
them, and AjaxFileDropBehavior does the same with
AjaxFileDropBehavior.CSS.dragover. Where a party other than the
developer can influence these texts, a single quote in the value leads
to script execution. These places were not covered by the earlier fix
for resource bundle texts written into JavaScript.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
6.13.0

Apache Wicket: The session id is not renewed when a session is signed in
through AuthenticatedWebSession#signIn(boolean)
CVE-2026-135192 (HIGH):
https://lists.apache.org/thread/43xmnbpwoohdjyyv49y2jtddon6cfvxr
AuthenticatedWebSession#signIn(boolean), the documented way to sign a
session in after a persistent ("remember me") or external login, does
not renew the container session id, unlike signIn(String, String). An
attacker who can plant a session id in the victim's browser can take
over the session once it is signed in this way.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
1.4.6

Apache Wicket: Resource isolation does not stop another origin from
sending messages to a WebSocketBehavior
CVE-2026-135469 (LOW):
https://lists.apache.org/thread/5n3kcmt2dflscx6t8zr9tfgs1j8yrznh
The WebSocket handshake never reaches
ResourceIsolationRequestCycleListener, and
WebSocketAwareResourceIsolationRequestCycleListener exempts all
WebSocket messages from its check. Where the browser sends the session
cookie with the handshake, a page on another origin can open a
connection to a page in the user's session and have
WebSocketBehavior#onMessage() process its messages as that user.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; 9.x and older not assessed

Apache Wicket: AjaxDownloadBehavior#markCompleted() sets a cookie whose
name is taken from the request
CVE-2026-137928 (LOW):
https://lists.apache.org/thread/12yxjrl3hz0fnnwhymmj2knlt3tzzglv
AjaxDownloadBehavior#markCompleted() sets a cookie at path / whose name
comes from the wicket-ajaxdownload request parameter. Another site can
navigate a visitor to the resource and overwrite any cookie the browser
holds for the application's host at that path, including the session
cookie, with the value 'complete'.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
8.0.0

Apache Wicket: XML injection via the redirect URL in
WebSocketResponse#sendRedirect
CVE-2026-143880 (LOW):
https://lists.apache.org/thread/m4qvvymxh95c6s5ojvx44hzpmssgvyry
WebSocketResponse#sendRedirect() writes the redirect URL into a CDATA
section of the ajax-response without escaping it. Where an application
redirects during WebSocket processing to a URL it built from
attacker-influenced data that is not URL-encoded, a ']]>' in the URL
injects elements that the Wicket client executes as script.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
7.2.0

Apache Wicket: DiskPageStore deserializes its index file without class
restriction, bypassing page store encryption
CVE-2026-145855 (HIGH):
https://lists.apache.org/thread/v5nqo5c8qpkz0968pm32l98o8dy6y0bm
DiskPageStore deserializes its DiskPageStoreIndex file with an
unrestricted ObjectInputStream, and page store encryption does not cover
the index. Where encryption is enabled to protect a page store folder an
untrusted party can write to, a planted index is deserialized on the
next application start, which with a suitable gadget chain can lead to
code execution.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
9.13.0

Apache Wicket: RENDER authorization and onConfigure() are not applied to
the components of a submitted StatelessForm
CVE-2026-147398 (LOW):
https://lists.apache.org/thread/o35dvsx2r5zdrg7n1zmy1qrnl16w4xjq
On a page instance created for the request itself, as on every
StatelessForm submission, RENDER authorization and onConfigure() are
applied only to the form and its parents, not to the components inside
it. A request can invoke a submitting component, or update the model of
a form component, that the application denied through RENDER or hid or
disabled in onConfigure().
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; 9.x and older not assessed

Apache Wicket: A cross-origin listener invocation is replayed when its
resumption after sign in is intercepted a second time
CVE-2026-147527 (LOW):
https://lists.apache.org/thread/26o27ox64fcx36vbs6ybldvvo0cnm9bd
When the resumption of an intercepted request is itself intercepted
again, for example by a second-factor or terms-acceptance page,
ResourceIsolationRequestCycleListener loses the origin of the request
that chose the URL. A listener invocation chosen by another origin then
runs once in the user's session after they sign in. This is caused by an
incomplete fix for CVE-2026-82898.
Fixed in: 10.13.0, 11.1.0
Affected: 10.12.0, 11.0.0

Apache Wicket: AbstractWebSocketProcessor takes the host of absolute
URLs from the client-supplied wicket-ajax-baseurl parameter
CVE-2026-147544 (LOW):
https://lists.apache.org/thread/d8j2zrpj1hq6k8t9tblqrk65tn31y21b
AbstractWebSocketProcessor takes the base URL of a WebSocket connection
from the client-supplied wicket-ajax-baseurl parameter without replacing
its protocol, host and port. A client can therefore choose the host of
absolute URLs rendered while events of its connection are processed,
which matters where such URLs reach other people, for example by e-mail.
Fixed in: 10.13.0, 11.1.0
Affected: from 10.0.0 before 10.13.0, 11.0.0; unsupported releases from
6.5.0

Thanks,
Emond Papegaaij
on behalf of the Apache Wicket PMC

```
