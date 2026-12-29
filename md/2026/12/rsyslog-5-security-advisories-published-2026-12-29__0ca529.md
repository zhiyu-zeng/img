---
title: "rsyslog: 5 security advisories published 2026-12-29"
source: https://seclists.org/oss-sec/2026/q4/1383
source_host: seclists.org
clip_date: 2026-12-30T02:38:29+08:00
trace_id: ce8b1455-31bc-4088-a0ca-345b2d5e36b4
content_hash: a503b6dbec6208314721c98ca5871123e0ee33b1fd8b3b10b59a744cbe123fa8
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
notion_page_id: 44575244-d011-8161-87bf-cf54a60d6f1e
ioc: null
---

## oss-sec mailing list archives

## rsyslog: 5 security advisories published 2026-12-29

* * *

*From*: rgerhards () adiscon com  
*Date*: Tue, 29 Dec 2026 06:02:08 -0800  

* * *

```swift
Hello,

rsyslog has published the following security advisory(ies).

Fix: https://github.com/rsyslog/rsyslog/commit/bb9ba91adcd25b9720acabc82c1b742dccebb89c

GHSA-wff6-g33m-whhp: imdtls: closed sessions stay open, which can use
a full CPU core and lock out new clients
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-wff6-g33m-whhp

### Summary

When a DTLS peer closed its session, the imdtls input kept the session
open internally until the session timeout. If one more datagram
arrived for that session, the input thread checked the same session
again and again without waiting and used a full CPU core until the
timeout expired (30 minutes by default). Closed sessions also counted
towards the limit of 1024 sessions per input.

### Impact

A host that can complete a DTLS handshake with an imdtls listener can
make rsyslog use one CPU core per affected input for up to the session
timeout, and can repeat this. It can also open and close 1024
sessions; new clients then cannot connect until sessions time out.
Messages from clients that are already connected are still processed.
With `tls.AuthMode="anon"` no certificate is needed.

Severity: Moderate. The CVSS 3.1 base score is 7.5 (High). This is
formally correct, but in practice the issue rarely applies: imdtls is
an optional module that few installations use, and its inputs are
normally reachable only from internal networks. Where it applies, the
attack is easy, but connected clients keep working and a restart of
rsyslogd ends the effect.

### Worst case

- **Maximum impact:** one CPU core per imdtls input is used
permanently as long as the attacker repeats the attack, and new
clients cannot connect during this time.
- **Checked and ruled out:** Reception from DTLS clients that were
already connected continued in our tests. No crash and no memory
corruption were seen.
- **Not checked:** Effect on very small systems with a single CPU core.

### Who is affected

- **Default configuration:** not affected. imdtls is not loaded by default.
- **Required for exposure:** the imdtls module with a listener
reachable by the attacker.
- **Settings that do NOT protect:** A shorter `timeout` only shortens
the effect. `ratelimit` settings do not help, because no messages are
produced.
- **Not affected:** all other inputs, including imtcp with TLS.
- **How to check:** `grep -rn imdtls /etc/rsyslog.conf
/etc/rsyslog.d/`: any active imdtls input is exposed.

### Workarounds / mitigations

- **Restrict who can connect.** Allow only known log senders to reach
the DTLS port with a firewall.
  *Why it works:* other hosts cannot open a session.
  *Limit:* a permitted sender can still trigger the problem; UDP
source addresses can be forged, but a forged sender cannot complete
the handshake.
  *Side effect:* new senders must be added.
  *Checked:* not tested.
- **Require client certificates.** Use `tls.AuthMode="x509/name"` with
a permitted-peer list.
  *Why it works:* sessions of other peers are closed after the
certificate check.
  *Limit:* a permitted peer can still trigger the problem.
  *Side effect:* every sender needs a certificate.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner and external reports.

### Detection

An rsyslogd thread uses 100% of a CPU core although few messages
arrive, and this ends after the session timeout. New DTLS clients
cannot connect although the input is running.

### Patches

Fixed in the daily stable 8.2612.30. The fix is in the public source
code since the publication of this advisory. The first packages that
contain it come after the publication; we expect them on 2026-12-30.
Until you can install one, use the workarounds above.

The defect is present since imdtls was added in 8.2402.0.

After the update, imdtls releases a session as soon as the peer closes it.

### References / Credits

Found independently by:

- Anthropic (Claude OSS Scan, ANT-2026-0ALO632L), 2026-11-23: noted
that closed sessions keep their place
- shoppeeeofshoppeee-png using Antigravity (gemini-4-neon-xhigh) and
DeepSeek (deepseek-v4.1-flash-1214), 2026-12-20
- VVolFYe using Claude Code 2.1.358 (claude-opus-5-6), 2026-12-26

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-29: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog >= 8.2402.0, < 8.2612.30
Fixed in: daily stable 8.2612.30
Severity: Medium
Credits: @shoppeeeofshoppeee-png

GHSA-qm87-cvvw-87vx: imdtls: memory is lost with every DTLS session
when client certificates are checked
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-qm87-cvvw-87vx

### Summary

When the imdtls input checks client certificates, it kept a copy of
the certificate in memory for every DTLS session and never released
it. This also happened when the client was refused because it is not
on the permitted-peer list.

### Impact

A client with any certificate from the configured CA can make the
memory use of rsyslogd grow by opening sessions repeatedly, even if it
is not permitted to log. Normal clients that reconnect cause the same
growth slowly.

Severity: Low. The CVSS 3.1 base score is 4.3 (Medium). This is
formally correct, but in practice the conditions rarely come together:
imdtls is an optional module that few installations use, it must check
client certificates, and the attacker needs a certificate from the CA
of the operator. A restart of rsyslogd frees the memory.

### Worst case

- **Maximum impact:** memory use grows until rsyslogd is restarted; if
memory is limited, new sessions fail and in the end the daemon may be
stopped by the system.
- **Checked and ruled out:** No memory corruption and no access to log
data. A refused client stays refused.
- **Not checked:** Termination by the system because of missing memory
was not tested.

### Who is affected

- **Default configuration:** not affected. imdtls is not loaded by default.
- **Required for exposure:** an imdtls listener with `tls.authMode`
set to `name`, `fingerprint` or `certvalid`, and a client with a
certificate from the configured CA.
- **Settings that do NOT protect:** A permitted-peer list does not
help, because refused sessions are affected too.
- **Not affected:** imdtls with `tls.authMode="anon"` (the default);
imtcp and all other TLS inputs.
- **How to check:** `grep -rniE 'imdtls|tls.authmode'
/etc/rsyslog.conf /etc/rsyslog.d/`: an imdtls input with one of the
listed authentication modes is exposed.

### Workarounds / mitigations

- **Restrict who can connect.** Allow only known log senders to reach
the port with a firewall.
  *Why it works:* other hosts cannot reach the input.
  *Limit:* a permitted sender can still trigger the problem.
  *Side effect:* new senders must be added.
  *Checked:* not tested.
- **Restart rsyslogd regularly.** Plan a restart when memory use has grown.
  *Why it works:* the memory is released when the process ends.
  *Limit:* does not stop the growth.
  *Side effect:* short interruption of reception.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner and external reports.

### Detection

Steadily growing memory use of rsyslogd together with many DTLS
sessions or many refused imdtls peers in rsyslog's messages.

### Patches

Fixed in the daily stable 8.2612.30. The fix is in the public source
code since the publication of this advisory. The first packages that
contain it come after the publication; we expect them on 2026-12-30.
Until you can install one, use the workarounds above.

The defect is present since imdtls was added in 8.2402.0.

After the update, imdtls releases the certificate after each check.
The result of the check is unchanged.

### References / Credits

Found independently by:

- Anthropic (Claude OSS Scan, ANT-2026-0ALO632L), 2026-11-23
- shoppeeeofshoppeee-png using Antigravity (gemini-4-neon-xhigh) and
DeepSeek (deepseek-v4.1-flash-1214), 2026-12-20
- VVolFYe using Claude Code 2.1.358 (claude-opus-5-6), 2026-12-26

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-29: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog >= 8.2402.0, < 8.2612.30
Fixed in: daily stable 8.2612.30
Severity: Low
Credits: @shoppeeeofshoppeee-png

GHSA-x9jx-f564-pv6h: GnuTLS driver: PermitExpiredCerts accepts expired
certificates of unknown issuers
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-x9jx-f564-pv6h

### Summary

The setting `streamDriver.permitExpiredCerts` lets rsyslog accept
certificates that are expired. With the GnuTLS driver `gtls` and the
value `on` or `warn`, rsyslog stopped all further checks once a
certificate was expired. It also accepted expired certificates from an
unknown issuer and revoked ones.

### Impact

Anyone can create an expired certificate with the name of a permitted
peer and connect with it. They can then deliver log messages as that
peer. In the other direction, a forwarding rsyslog accepts a wrong
server with such a certificate and sends its logs there.

Severity: Moderate. The CVSS 3.1 base score is 4.8 (Medium). This is
formally correct, but in practice the issue rarely applies: the
setting is off by default since 8.2012.0 and meant as an exception.
Where it is on, however, the issuer of an expired certificate is not
checked at all, so we do not rate the issue lower.

### Worst case

- **Maximum impact:** log messages are accepted from, or sent to, a
peer that has no certificate from the configured CA.
- **Checked and ruled out:** No memory corruption and no crash.
- **Not checked:** Nothing relevant.

### Who is affected

- **Default configuration:** not affected in 8.2012.0 and later, where
`permitExpiredCerts` is off by default. Older versions accepted
expired certificates when the setting was missing: when sending logs
(`omfwd`) before 8.2012.0, when receiving them (`imtcp`) before
8.2001.0. There, TLS with the `gtls` driver and `x509/name` or
`x509/certvalid` is affected without this setting.
- **Required for exposure:** TLS with the `gtls` driver,
authentication mode `x509/name` or `x509/certvalid`, and
`permitExpiredCerts` set to `on` or `warn`. Before 8.2012.0 also
without the setting, see above.
- **Settings that do NOT protect:** A permitted-peer list by name does
not help, because the name in the certificate can be chosen. `warn`
does not refuse the peer.
- **Not affected:** `permitExpiredCerts="off"`; the setting is missing
and the version is 8.2012.0 or later; `x509/fingerprint`; the `ossl`
driver.
- **How to check:** `grep -rniE 'permitexpiredcerts' /etc/rsyslog.conf
/etc/rsyslog.d/`: exposed if the value is `on` or `warn` and the
`gtls` driver is used. With a version before 8.2012.0, also check TLS
configurations without this setting.

### Workarounds / mitigations

- **Do not permit expired certificates.** Set
`permitExpiredCerts="off"` and renew expired certificates.
  *Why it works:* expired certificates are then refused before any
other decision.
  *Limit:* none for this issue.
  *Side effect:* peers with expired certificates can no longer connect.
  *Checked:* tested by us.
- **Use fingerprints.** Use `x509/fingerprint` with the fingerprints
of the permitted peers.
  *Why it works:* a certificate made by the attacker has another fingerprint.
  *Limit:* none for this issue.
  *Side effect:* the list must be updated when a certificate changes.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** our own review, scanners and external reports.

### Detection

Messages about expired certificates for peers whose certificates are
not expired.

### Patches

Fixed in the daily stable 8.2612.30. The fix is in the public source
code since the publication of this advisory. The first packages that
contain it come after the publication; we expect them on 2026-12-30.
Until you can install one, use the workarounds above.

The defect was introduced in 8.1901.0.

After the update, only the expiry is tolerated. Certificates that are
expired and have another defect are refused.

### References / Credits

Found independently by:

- Rainer Gerhards of Adiscon using Claude Code, 2026-11-16
- Anthropic (Claude OSS Scan, ANT-2026-7I5WPM1T), 2026-11-23
- enclave.ai, 2026-11-26
- sandragutierrez16540321-art using Antigravity (gemini-4-neon-xhigh),
2026-12-20
- VVolFYe using Claude Code 2.1.358 (claude-opus-5-6), 2026-12-26
- Hyeonseok-Good using Claude Code 2.1.358 (claude-opus-5-6), 2026-12-27
- Ievgen Bondarenko (ibondarenko1) using Claude Code 2.1
(claude-opus-5-6), 2026-12-28

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-29: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog >= 8.1901.0, < 8.2612.30
Fixed in: daily stable 8.2612.30
Severity: Medium
Credits: @sandragutierrez16540321-art, @rgerhards

GHSA-6j75-chcv-fv6f: Rate limiter: memory of rsyslogd grows with
messages that cannot be parsed
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-6j75-chcv-fv6f

### Summary

If a message could not be parsed before the rate-limit decision,
rsyslog dropped it without freeing its memory. The memory of rsyslogd
then grows with every such message.

### Impact

Remote senders without login can use up the memory of rsyslogd through
network inputs such as `imudp` and `imtcp` when the reduction of
repeated messages is on. In a test, 10 MB of input left about 625 MB
of memory in use. A local user can do the same through the system log
socket, also in the default configuration.

Severity: Moderate. The CVSS 3.1 base score is 7.5 (High). The
conditions are not rare: a log server with the Ubuntu default
configuration is affected as soon as it receives syslog over the
network. We rate the issue lower than the score because such inputs
are normally reachable only from internal networks, no log data is
disclosed or changed, and a restart of rsyslogd frees the memory.

### Worst case

- **Maximum impact:** denial of service. rsyslogd uses more and more
memory until the system ends it or runs short of memory.
- **Checked and ruled out:** the error does not write outside of
allocated memory (valgrind).
- **Not checked:** every input module. `imuxsock`, `imtcp`, `imudp`,
`imrelp` and `imfile` were tested; other modules that use the common
rate limiter can share the flaw.

### Who is affected

- **Default configuration:** affected since 8.2612.0 where rsyslog
reads the local log socket itself (`imuxsock`). Systems that read the
systemd journal with `imjournal` instead are not affected this way.
- **Required for exposure:** over the network: an input such as
`imudp`, `imtcp`, `imptcp` or `imrelp` (with a rate limit), together
with `$RepeatedMsgReduction on` or a rate limit with a `severity`
threshold. The Ubuntu default configuration turns the reduction on,
but does not open a network input. Local: access to the log socket, or
to a file that `imfile` reads with `needParse="on"` and the same
settings.
- **Settings that do NOT protect:** `ratelimit.interval` and
`ratelimit.burst`. Lists of permitted senders do not protect against
permitted senders, and UDP source addresses can be forged.
- **Not affected:** network inputs without the reduction of repeated
messages and without a severity threshold.
- **How to check:** search the configuration for
`RepeatedMsgReduction`, for `ratelimit(` objects with `severity`, for
network inputs and for `imuxsock`.

### Workarounds / mitigations

- **Set `$RepeatedMsgReduction off` where rsyslog receives messages
from the network.**
  *Why it works:* network messages are then not parsed early.
  *Limit:* does not protect the local log socket, and not a rate limit
with a severity threshold.
  *Side effect:* repeated messages are written individually.
  *Checked:* by code reading.
- **Limit the memory of the service**, for example with `MemoryMax=` in systemd.
  *Why it works:* it protects the rest of the system.
  *Limit:* rsyslogd itself is still ended and restarted.
  *Side effect:* messages in memory can be lost.
  *Checked:* by code reading.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** our own audit, scanner and two external reports.

### Detection

Watch the memory use of rsyslogd. It grows steadily and does not go down.

### Patches

Fixed in the daily stable 8.2612.30. The fix is in the public source
code since the publication of this advisory. The first packages that
contain it come after the publication; we expect them on 2026-12-30.
Until you can install one, use the workarounds above.

### References / Credits

- Rainer Gerhards of Adiscon, with Claude Code (Claude Opus 5.5), 2026-11-07.
- Anthropic (Claude OSS Scan, ANT-2026-C6J6UK95), 2026-11-23.
- VVolFYe, with Claude Code 2.1.358 (Claude Opus 5.6), 2026-12-26.
- Hyeonseok-Good, with Claude Code 2.1.358 (Claude Opus 5.6), 2026-12-27.

### Revision history

- 2026-12-29: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog >= 7.4.0, < 8.2612.30
Fixed in: daily stable 8.2612.30
Severity: Medium
Credits: @VVolFYe, @rgerhards

GHSA-w4rw-gg9r-495f: imhttp, omhttp, omelasticsearch: parallel
processing can crash rsyslogd when repeated messages are reduced
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-w4rw-gg9r-495f

### Summary

The HTTP input module `imhttp` handles requests in several threads
that share one rate limiter without a lock. The output modules
`omhttp` and `omelasticsearch` do the same when they pass failed
messages to a retry ruleset. When the reduction of repeated messages
is on, parallel processing can crash rsyslogd.

### Impact

A client that may post messages to `imhttp` can crash rsyslogd. For
`omhttp` and `omelasticsearch`, a destination server that rejects many
messages can cause the same crash. Logging on that host stops until
rsyslogd is restarted.

Severity: Moderate. The CVSS 3.1 base score is 5.9 (Medium). This is
formally correct, but in practice the conditions rarely come together:
one of three optional modules must be in use, and the reduction of
repeated messages must be on, as in the Ubuntu default configuration.
Where both meet, parallel requests to `imhttp` are enough for a crash
within seconds, so we do not rate the issue lower.

### Worst case

- **Maximum impact:** denial of service. The cause is a use of freed memory.
- **Checked and ruled out:** without the reduction of repeated
messages, the stored message that is freed twice is not used (code
reading).
- **Not checked:** whether the memory error can be used for more than a crash.

### Who is affected

- **Default configuration:** not affected. `imhttp`, `omhttp` and
`omelasticsearch` are optional modules and not loaded by default.
- **Required for exposure:** `$RepeatedMsgReduction on` (the Ubuntu
default configuration sets it), together with an `imhttp` input, an
`omhttp` action with `retry="on"` and `retry.ruleset`, or an
`omelasticsearch` action with `retryfailures="on"`. The two outputs
are exposed only when more than one worker thread runs the action.
- **Settings that protect:** for `imhttp`, authentication on the
endpoint limits the attack to permitted clients.
- **Settings that do NOT protect:** `ratelimit.interval` and
`ratelimit.burst` of the input or action.
- **Not affected:** installations without these modules, or without
the reduction of repeated messages; the two outputs without a retry
ruleset.
- **How to check:** search the configuration for
`RepeatedMsgReduction` and for `imhttp`, `omhttp` and
`omelasticsearch`.

### Workarounds / mitigations

- **Set `$RepeatedMsgReduction off`.**
  *Why it works:* the shared stored message is then not used.
  *Limit:* None known for the crash.
  *Side effect:* repeated messages are written individually.
  *Checked:* by code reading.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner, our own review and external reports.

### Detection

rsyslogd ends with a segmentation fault or an abort while it receives
HTTP requests, or while a destination server rejects messages.

### Patches

Fixed in the daily stable 8.2612.30. The fix is in the public source
code since the publication of this advisory. The first packages that
contain it come after the publication; we expect them on 2026-12-30.
Until you can install one, use the workarounds above.

No configuration change is needed.

### References / Credits

- Anthropic (Claude OSS Scan, ANT-2026-QSORLNXT), first known report 2026-11-23.
- Rainer Gerhards of Adiscon, with Claude Code, 2026-12-13.
- VVolFYe, with Claude Code 2.1.358 (Claude Opus 5.6), 2026-12-26.
- Hyeonseok-Good, with Claude Code 2.1.358 (Claude Opus 5.6), 2026-12-26.

### Revision history

- 2026-12-29: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog >= 8.36.0, < 8.2612.30
Fixed in: daily stable 8.2612.30
Severity: Medium
Credits: @VVolFYe, @rgerhards

Regards,
the rsyslog security team
(sent automatically by the rsyslog release system)

```
