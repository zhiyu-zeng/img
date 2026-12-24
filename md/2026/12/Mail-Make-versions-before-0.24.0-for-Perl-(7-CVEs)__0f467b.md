---
title: Mail-Make versions before 0.24.0 for Perl (7 CVEs)
source: https://seclists.org/oss-sec/2026/q4/1292
source_host: seclists.org
clip_date: 2026-12-24T08:23:44+08:00
trace_id: 45496bcb-b373-4016-95ed-9e64f7de6fbb
content_hash: 6013e8c38df2f60fb7dfcbae97a9d52d6981b7689af7c60986bc4374ff5a0140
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
notion_page_id: 44075244-d011-8153-8039-cdeab76fa26f
ioc:
  cves:
    - CVE-2026-149784
    - CVE-2026-149785
    - CVE-2026-149786
    - CVE-2026-149787
    - CVE-2026-149788
    - CVE-2026-149789
    - CVE-2026-149790
  cwes:
    - CWE-116
    - CWE-212
    - CWE-378
    - CWE-436
    - CWE-459
    - CWE-73
    - CWE-88
    - CWE-918
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Mail-Make versions before 0.24.0 for Perl (7 CVEs)

* * *

*From*: Robert Rothenberg <rrwo () cpansec org>  
*Date*: Wed, 23 Dec 2026 00:48:13 +0000  

* * *

```sql
CVE-2026-149784
  Mail::Make versions from 0.23.0 before 0.24.0 for Perl attach local
  files and internal URLs named in HTML to outgoing mail in
  html_to_inline and url_to_inline

CVE-2026-149785
  Mail::Make versions before 0.24.0 for Perl send mail to addresses
  hidden in a display name in smtpsend

CVE-2026-149786
  Mail::Make versions before 0.24.0 for Perl disclose the Bcc list to
  all recipients of mail signed or encrypted with smime_sign,
  smime_encrypt or smime_sign_encrypt

CVE-2026-149787
  Mail::Make::GPG versions before 0.24.0 for Perl pass recipients
  starting with a dash to gpg as options when fetching keys with
  AutoFetch

CVE-2026-149788
  Mail::Make versions before 0.24.0 for Perl disclose the Bcc list in a
  nested MIME part when a single-part message is rendered before
  another part is added

CVE-2026-149789
  Mail::Make::Entity versions before 0.24.0 for Perl leave an encoded
  copy of every file attachment in the shared temporary directory

CVE-2026-149790
  Mail::Make::Entity versions before 0.24.0 for Perl allow an
  attachment filename to add Content-Type parameters


========================================================================
CVE-2026-149784                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149784

  Distribution:  Mail-Make
      Versions:  from 0.23.0 before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make versions from 0.23.0 before 0.24.0 for Perl attach local
files and internal URLs named in HTML to outgoing mail in
html_to_inline and url_to_inline

Description
-----------
Mail::Make versions from 0.23.0 before 0.24.0 for Perl attach local
files and internal URLs named in HTML to outgoing mail in
html_to_inline and url_to_inline.

Mail::Make is a strict, fluent MIME email builder.

html_to_inline and url_to_inline fetch every image and background URL
in the HTML and attach the content as an inline part. A file:// URL is
read from local disk, and an http:// or https:// URL is fetched from
any host, whatever the origin of the page.

Whoever writes the HTML, such as a page passed to url_to_inline or a
user-authored template passed to html_to_inline, can embed files
readable by the application and responses from internal HTTP services
in the mail.

Problem types
-------------
- CWE-918 Server-Side Request Forgery
- CWE-73 External Control of File Name or Path

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes


========================================================================
CVE-2026-149785                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149785

  Distribution:  Mail-Make
      Versions:  before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make versions before 0.24.0 for Perl send mail to addresses
hidden in a display name in smtpsend

Description
-----------
Mail::Make versions before 0.24.0 for Perl send mail to addresses
hidden in a display name in smtpsend.

Mail::Make is a strict, fluent MIME email builder.

smtpsend takes the envelope recipients from every <...> in the To, Cc
and Bcc headers, and the envelope sender from the first <...> in From,
without parsing the addresses. A header such as "Alice
<attacker () example com>" <alice () example org> names one mailbox, but
smtpsend sends the message to both addresses.

An attacker who chooses the display name of an address, such as in a
sign-up or contact form, can receive copies of mail sent to someone
else and set the envelope sender that receives bounces. Mail clients
show only the intended recipient.

Problem types
-------------
- CWE-436 Interpretation Conflict

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes


========================================================================
CVE-2026-149786                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149786

  Distribution:  Mail-Make
      Versions:  before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make versions before 0.24.0 for Perl disclose the Bcc list to all
recipients of mail signed or encrypted with smime_sign, smime_encrypt
or smime_sign_encrypt

Description
-----------
Mail::Make versions before 0.24.0 for Perl disclose the Bcc list to all
recipients of mail signed or encrypted with smime_sign, smime_encrypt
or smime_sign_encrypt.

Mail::Make is a strict, fluent MIME email builder.

The S/MIME methods serialise the whole message, Bcc header included,
before signing or encrypting it. smtpsend removes Bcc before sending,
but for S/MIME output this changes only a parsed copy of the headers,
and the original bytes are sent.

Problem types
-------------
- CWE-212 Improper Removal of Sensitive Information Before Storage or
  Transfer

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes


========================================================================
CVE-2026-149787                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149787

  Distribution:  Mail-Make
      Versions:  before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make::GPG versions before 0.24.0 for Perl pass recipients
starting with a dash to gpg as options when fetching keys with
AutoFetch

Description
-----------
Mail::Make::GPG versions before 0.24.0 for Perl pass recipients
starting with a dash to gpg as options when fetching keys with
AutoFetch.

Mail::Make is a strict, fluent MIME email builder.

With AutoFetch and KeyServer set, gpg_encrypt and gpg_sign_encrypt run
gpg --locate-keys for each recipient, with no -- before the address. A
value such as --status-file=/path/x () example com is valid local-part
text and can pass an address check.

An attacker who chooses a recipient address can create or truncate
files the application can write, or send the key lookup to a server of
their choice.

Problem types
-------------
- CWE-88 Improper Neutralization of Argument Delimiters in a Command

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes


========================================================================
CVE-2026-149788                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149788

  Distribution:  Mail-Make
      Versions:  before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make versions before 0.24.0 for Perl disclose the Bcc list in a
nested MIME part when a single-part message is rendered before another
part is added

Description
-----------
Mail::Make versions before 0.24.0 for Perl disclose the Bcc list in a
nested MIME part when a single-part message is rendered before another
part is added.

Mail::Make is a strict, fluent MIME email builder.

For a message with one part, as_entity uses the stored part as the top
entity and adds every message header to it, Bcc included. A part added
later, such as with attach, wraps the stored part in a new multipart
entity, and smtpsend removes Bcc only from the new top entity.

Problem types
-------------
- CWE-212 Improper Removal of Sensitive Information Before Storage or
  Transfer

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes


========================================================================
CVE-2026-149789                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149789

  Distribution:  Mail-Make
      Versions:  before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make::Entity versions before 0.24.0 for Perl leave an encoded
copy of every file attachment in the shared temporary directory

Description
-----------
Mail::Make::Entity versions before 0.24.0 for Perl leave an encoded
copy of every file attachment in the shared temporary directory.

Mail::Make is a strict, fluent MIME email builder.

encode_body writes the base64 or quoted-printable encoding of each
attachment read from a file to a new temporary file. The file is
created with mode 0666 less the umask, which is world-readable under
the common umask 022, and is never removed.

Local users can read the attachments an application sends, after the
message has been sent.

Problem types
-------------
- CWE-378 Creation of Temporary File With Insecure Permissions
- CWE-459 Incomplete Cleanup

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes


========================================================================
CVE-2026-149790                                      CPAN Security Group
========================================================================

        CVE ID:  CVE-2026-149790

  Distribution:  Mail-Make
      Versions:  before 0.24.0
      MetaCPAN:  https://metacpan.org/dist/Mail-Make
      VCS Repo:  https://gitlab.com/deguest/Mail-Make


Mail::Make::Entity versions before 0.24.0 for Perl allow an attachment
filename to add Content-Type parameters

Description
-----------
Mail::Make::Entity versions before 0.24.0 for Perl allow an attachment
filename to add Content-Type parameters.

Mail::Make is a strict, fluent MIME email builder.

build copies the filename into the Content-Type name parameter, and a
value already wrapped in double quotes is written unescaped. The
filename "invoice.pdf"; name="invoice.exe" produces a second name
parameter.

An attacker who chooses an attachment filename can add a name or name*
parameter with a different extension, or a charset parameter.

Problem types
-------------
- CWE-116 Improper Encoding or Escaping of Output

Solutions
---------
Upgrade to Mail-Make v0.24.0 or later.

References
----------
https://metacpan.org/release/JDEGUEST/Mail-Make-v0.24.0/changes

```
