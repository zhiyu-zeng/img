---
title: "rsyslog: TLS (OpenSSL driver): wildcard permitted peers match other certificate subject fields, letting non-permitted peers connect (GHSA-cgw2-vc9c-p4g9)"
source: https://seclists.org/oss-sec/2026/q4/1301
source_host: seclists.org
clip_date: 2026-12-24T08:27:22+08:00
trace_id: c5a31f7d-0f1d-4b65-ac06-b6dd881c5321
content_hash: 2be7df69cb2ba7bda46494f0948b696151990b83145aa588b15dfaa19b37f0a5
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
notion_page_id: 44075244-d011-812c-bfd5-ea9f5571c201
ioc: null
---

## oss-sec mailing list archives

## rsyslog: TLS (OpenSSL driver): wildcard permitted peers match other certificate subject fields, letting non-permitted peers connect (GHSA-cgw2-vc9c-p4g9)

* * *

*From*: rgerhards () adiscon com  
*Date*: Wed, 23 Dec 2026 08:02:04 -0800  

* * *

```swift
Hello,

rsyslog has published the following security advisory(ies).

Fix: https://github.com/rsyslog/rsyslog/commit/90227d14985a6c1f7a6ae4a3e0e834b7aa2911e9

GHSA-cgw2-vc9c-p4g9: TLS (OpenSSL driver): wildcard permitted peers
match other certificate subject fields, letting non-permitted peers
connect
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-cgw2-vc9c-p4g9

### Summary

With the OpenSSL network stream driver (`StreamDriver.Name="ossl"`)
and `StreamDriver.AuthMode="x509/name"`, rsyslog compared wildcard
`PermittedPeer` entries such as `*.example.net` not only with the
certificate's host names but also with its complete subject text. A
certificate from a trusted CA whose subject merely ends in the
permitted domain in another field (for example an e-mail address,
organizational unit or locality) was accepted although none of its
names is permitted. `StreamDriver.PrioritizeSAN="on"` did not prevent
this. The GnuTLS driver is not affected; it had a related flaw that
was fixed in GHSA-2j6x-gq6h-q426.

### Impact

A TLS peer that holds a certificate from a CA the rsyslog instance
trusts, but whose name is not in the permitted-peer list, can be
accepted as a permitted peer. On a TLS receiver (imtcp, imdtls) it can
then send log records that are accepted as coming from an authorized
sender, so forged entries end up in the logs. On a TLS sender (omfwd)
a server with such a certificate would be accepted as the configured
destination. Certificates from untrusted CAs are still rejected.
Severity: Moderate.

### Worst case

- **Maximum impact:** forged log records from a peer that the
permitted-peer list should reject, or (sender side) logs delivered to
a server that should be rejected.
- **Checked and ruled out:** No memory corruption and no crash in the
affected code (ASan build). Certificate chain validation is unchanged,
so a certificate that does not chain to a trusted CA is still refused.
No effect on fingerprint (`x509/fingerprint`) or `x509/certvalid`
modes.
- **Not checked:** The sender side (omfwd) was confirmed by code
review only, not by a test run. wolfSSL builds of the OpenSSL driver
were not tested.

### Who is affected

- **Default configuration:** not affected. No TLS listener or sender
is configured by default, and the GnuTLS driver is the usual default
TLS driver.
- **Required for exposure:** the OpenSSL driver
(`StreamDriver.Name="ossl"` or `DefaultNetstreamDriver="ossl"`),
`StreamDriver.AuthMode="x509/name"`, at least one `PermittedPeer`
entry containing `*`, and a CA that issues certificates to parties who
should not be permitted (for example user, device or e-mail
certificates from a company CA).
- **Settings that do NOT protect:** `StreamDriver.PrioritizeSAN="on"`
does not help: the subject text was compared before the subject
alternative names. Requiring client certificates does not help: the
attacker has a valid certificate from the trusted CA. Strict
certificate validation does not help for the same reason.
- **Not affected:** the GnuTLS (`gtls`) and mbed TLS drivers;
permitted-peer entries without `*`; `x509/fingerprint`,
`x509/certvalid` and `anon` modes.
- **How to check:** `grep -rniE 'ossl|PermittedPeer|AuthMode'
/etc/rsyslog.conf /etc/rsyslog.d/`. You are exposed only if the same
input or action uses `ossl`, `x509/name` and a `PermittedPeer` value
containing `*`.

### Workarounds / mitigations

- **List exact peer names instead of wildcards.** Replace
`*.example.net` with the explicit host names of the permitted peers.
  *Why it works:* entries without `*` are compared exactly and never
match a whole subject text.
  *Limit:* none for this issue.
  *Side effect:* every new peer must be added to the list.
  *Checked:* tested by us.
- **Use the GnuTLS driver.** Set `StreamDriver.Name="gtls"` for the
affected inputs and actions.
  *Why it works:* the GnuTLS driver does not compare wildcard entries
with the subject text.
  *Limit:* requires the fix for GHSA-2j6x-gq6h-q426 (8.2612.0 or later).
  *Side effect:* OpenSSL-only options (for example some cipher or CRL
settings) have to be translated to their GnuTLS equivalents.
  *Checked:* tested by us.
- **Use a dedicated CA for syslog peers.** Trust only a CA that issues
certificates to log peers.
  *Why it works:* the attacker then cannot obtain a certificate from a
trusted CA.
  *Limit:* peers holding certificates from that CA can still pass a
wildcard check with other subject fields.
  *Side effect:* a separate CA has to be operated.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** internal audit, confirmed independently by a scanner
and two external reports.

### Detection

No reliable indicators. Accepted connections are not logged with the
matched permitted-peer entry. With debug logging, the line
`net_ossl_chkpeername: checking - peername '/...'` shows the subject
text of each peer; a subject whose host names are outside the
permitted list but that was "permitted to talk" indicates this issue.

### Patches

Fixed in 8.2612.22 (daily stable). Versions up to and including
8.2612.21 are affected; the behaviour is present in every release we
checked back to 8.1901.0.

After the update, wildcard entries are matched only against the
subject alternative names and the common name. Configurations whose
wildcard entries matched only through other subject fields (for
example `*.com` matching `DC=example.com`) will reject those peers;
entries that list a complete subject exactly keep working.

### References / Credits

- Fix: https://github.com/rsyslog/rsyslog/pull/8311
- Related: GHSA-2j6x-gq6h-q426 (same class in the GnuTLS driver)

Found independently by:
- Rainer Gerhards of Adiscon using Claude Code (Claude Mythos 5.2,
reasoning effort high), first known report 2026-11-16
- Anthropic (Claude OSS Scan, ANT-2026-PJCGIZ1C), first known report 2026-11-23
- Tyler Graves (@NotACop38) using Hermes Agent (claude-opus-5-5),
first known report 2026-12-19
- carfeii using Claude Code (claude-opus-5-5), first known report 2026-12-21

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-23: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog <= 8.2612.21
Fixed in: daily stable 8.2612.22
Severity: Medium, CVSS 3.1 5.9 (CVSS:3.1/AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:H/A:N)
Credits: @NotACop38

Regards,
the rsyslog security team
(sent automatically by the rsyslog release system)

```
