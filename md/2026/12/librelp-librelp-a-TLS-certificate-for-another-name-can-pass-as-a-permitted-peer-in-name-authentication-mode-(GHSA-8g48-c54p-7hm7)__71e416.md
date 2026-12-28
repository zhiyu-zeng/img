---
title: "librelp: librelp: a TLS certificate for another name can pass as a permitted peer in name authentication mode (GHSA-8g48-c54p-7hm7)"
source: https://seclists.org/oss-sec/2026/q4/1358
source_host: seclists.org
clip_date: 2026-12-28T23:59:18+08:00
trace_id: 90bf0ee8-790c-4149-8501-e9dada742056
content_hash: a0a90f302a8d221cac3c837db97ad2772613cac22afb7c7fd334ee2be8dd7684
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
notion_page_id: 44475244-d011-81b2-a48e-d99cb9bb3b22
ioc:
  cves:
    - CVE-2026-146718
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## librelp: librelp: a TLS certificate for another name can pass as a permitted peer in name authentication mode (GHSA-8g48-c54p-7hm7)

* * *

*From*: rgerhards () adiscon com  
*Date*: Mon, 28 Dec 2026 04:03:03 -0800  

* * *

```swift
Hello,

librelp has published the following security advisory(ies).

Fix: https://github.com/rsyslog/librelp/commit/cee80cd6b0b0b6005e50a81db348067d6863c3e9

GHSA-8g48-c54p-7hm7: librelp: a TLS certificate for another name can
pass as a permitted peer in name authentication mode
Advisory: https://github.com/rsyslog/librelp/security/advisories/GHSA-8g48-c54p-7hm7

### Summary

When librelp checks TLS peers by name (`tls.authmode="name"`), it took
the common name (CN) from the first `CN=` text anywhere in the
certificate subject, even inside another field such as the
organizational unit. A peer with a certificate from a trusted CA could
therefore pass as a permitted peer although its certificate was issued
for another name. In rsyslog this affects the RELP input imrelp and
the RELP output omrelp, with GnuTLS and with OpenSSL.

**Why we publish over the holidays:** We normally do not publish
security advisories over the holidays. We are doing so here because
the reporter maramadany (Mohammed al-Ramadany), who reported the issue
on December 24, announced in the report that they would publish when a
fix is available or 7 days after the report, whichever comes first.
Seven days after the report is December 31. No date was agreed with
us.

### Impact

The attacker needs a certificate from a CA that the librelp side
trusts, and that CA must have signed a subject field whose text the
attacker could choose. With such a certificate, a false sender can put
messages into the log of a RELP server under the identity of a
permitted sender. A false server can receive the messages of a RELP
client, if the attacker can also redirect the client's connection.
Certificates from untrusted CAs are still rejected.

Severity: Low. This is our overall rating. We would normally handle
this issue as hardening, without an advisory, because a CA that signs
freely chosen subject fields can often issue a certificate for the
permitted name as well. We publish an advisory with a CVE because the
issue was about to become public. We give no CVSS score, because the
score does not take into account how unusual such a CA is. The same
flaw in rsyslog (CVE-2026-146718) was rated Moderate from its CVSS
score; the difference is in the rating method, not in the flaw.

### Worst case

- **Maximum impact:** forged log messages accepted from a peer that
the permitted-peer list should reject, or log messages delivered to a
false server.
- **Checked and ruled out:** A certificate from a CA that is not
trusted is rejected, and so is a certificate for another name without
the additional text. The flaw is a wrong comparison of names; we found
no memory error in it, so we see no crash and no code execution.
- **Not checked:** Which certificate authorities sign such subject
fields. We do not know of a public CA that does.

### Who is affected

- **Default configuration:** not affected. rsyslog opens no RELP
listener by default, and TLS with name checking must be configured.
- **Required for exposure:** TLS (`tls="on"`), `tls.authmode="name"`,
at least one name in `tls.permittedPeer`, and a trusted CA that signs
subject fields as the applicant wrote them. This is typical for a CA
that is also used for other purposes.
- **Settings that do NOT protect:** Changing the TLS library does not
help, because GnuTLS and OpenSSL are both affected. Requiring client
certificates does not help, because the attacker has a valid
certificate. Permitted peers without wildcards do not help, because
the forged name matches exactly.
- **Not affected:** `tls.authmode="fingerprint"`, connections without
TLS, and librelp releases before 1.1.2. A CA that only its
administrator uses, and that sets all subject fields itself, gives an
attacker no suitable certificate.
- **How to check:** Run `grep -rniE
"imrelp|omrelp|tls.authmode|tls.permittedpeer" /etc/rsyslog.conf
/etc/rsyslog.d/`. You are exposed only if a RELP input or action uses
`tls.authmode="name"`. The installed version is shown by `dpkg -l
'librelp*'` or `rpm -q librelp`.

### Workarounds / mitigations

- **Check peers by fingerprint.** Set `tls.authmode="fingerprint"` and
list the certificate fingerprints in `tls.permittedPeer`.
  *Why it works:* the whole certificate is compared, not a name in it.
  *Limit:* none known for this issue.
  *Side effect:* the list must be updated whenever a peer gets a new
certificate.
  *Checked:* tested by us.
- **Use a CA only for RELP peers.** Set `tls.caCert` to a CA that
issues certificates only to your RELP systems and sets the subject
itself.
  *Why it works:* the attacker cannot get a certificate from a trusted CA.
  *Limit:* the defect remains; whoever can get a certificate with a
chosen subject field from this CA can still use it.
  *Side effect:* a separate CA has to be operated.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** internal audit, confirmed independently by scanners
and two external reports.

### Detection

No reliable indicators known. librelp does not log which name of a
certificate matched. In the certificates issued by your CA, look for
subjects that contain the text `CN=` inside another field.

### Patches

Fixed in librelp 2.0.2. Affected are releases 1.1.2 to 2.0.1 with
GnuTLS and 1.4.0 to 2.0.1 with OpenSSL. We tested 1.11.0 and 2.0.1;
the statement for the other releases is based on their source code.

After the update, a certificate with more than one CN no longer
matches by CN; a matching DNS name in the certificate still works. A
CN is still accepted when the certificate also contains DNS names.
With GnuTLS, the release also rejects DNS names that contain a NUL
byte, as was already the case with OpenSSL.

### References / Credits

Related: GHSA-2j6x-gq6h-q426 (CVE-2026-146718), the same flaw in the
GnuTLS driver of rsyslog.

Found independently by, in the order of the first report:
- Rainer Gerhards of Adiscon using Claude Code (Claude Mythos 5.2,
reasoning effort high), first known report 2026-11-16
- enclave.ai (AI security platform, model not stated), first known
report 2026-11-26
- Rainer Gerhards of Adiscon using OpenAI Codex (gpt-6-astra,
Daybreak, effort medium), first known report 2026-12-08
- Tyler Graves (@NotACop38) using Hermes Agent v1.1.0
(claude-opus-5-6), first known report 2026-12-24, 18:19 UTC
- Mohammed al-Ramadany (@maramadany), used AI, tool and model not
stated, first known report 2026-12-24, 19:21 UTC; announced
publication when a fix is available or 7 days after the report
(December 31), which is why this advisory was published on December 28

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-28: Initial publication. Date chosen because of the
publication announced by maramadany, see Summary.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/librelp (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: librelp >= 1.1.2, <= 2.0.1
Fixed in: 2.0.2
Severity: Low
Credits: @NotACop38, @rgerhards

Regards,
the rsyslog security team
(sent automatically by the rsyslog release system)

```
