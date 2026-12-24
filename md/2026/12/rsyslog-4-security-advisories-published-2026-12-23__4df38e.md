---
title: "rsyslog: 4 security advisories published 2026-12-23"
source: https://seclists.org/oss-sec/2026/q4/1302
source_host: seclists.org
clip_date: 2026-12-24T08:27:39+08:00
trace_id: a94b9177-c60a-4633-8fbc-26783745fce5
content_hash: a8c4593784d364702201bc353e7cac9883b4dd71d7428a0cef837f0e940ec96a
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
notion_page_id: 44075244-d011-81af-81c4-dc2b1588c6d2
ioc: null
---

## oss-sec mailing list archives

## rsyslog: 4 security advisories published 2026-12-23

* * *

*From*: rgerhards () adiscon com  
*Date*: Wed, 23 Dec 2026 08:34:07 -0800  

* * *

```sql
Hello,

rsyslog has published the following security advisory(ies).

Fix: https://github.com/rsyslog/rsyslog/commit/14174a2dba322b7b0f6c4b0bd71f1b8f2428327c

GHSA-35qq-c6rv-vjmp: TCP inputs: malformed octet counts let a remote
peer stop message reception for all senders
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-35qq-c6rv-vjmp

### Summary

When a TCP peer sends an invalid octet count, the rsyslog TCP inputs
reported one or two error messages for every malformed frame and kept
the session open. A peer that repeats very short malformed frames
keeps the input's worker threads busy with producing error messages,
so messages from all other senders to that input are no longer
processed. imtcp is affected in its default framing mode; imptcp and
imhttp contain the same pattern.

### Impact

Any host that can open TCP connections to an affected listener can
stop reception for all other senders of that input with little
traffic. No authentication is needed on a plain TCP listener. While
the attack runs, messages from other senders wait in the network
buffers or are lost if the sender does not retry. Severity: Moderate.

### Worst case

- **Maximum impact:** the TCP input stops processing messages of all
senders during the attack and for some time afterwards; the error
messages also use log space and, depending on timing, memory.
- **Checked and ruled out:** No crash and no memory corruption; the
daemon keeps running and other inputs keep working. No disclosure or
change of log data.
- **Not checked:** Strong memory growth under other timing conditions
was reported to us but did not occur in our tests. imgssapi uses the
same code and was not tested.

### Who is affected

- **Default configuration:** not affected as long as no TCP input is
configured. A plain imtcp listener with default parameters is
affected.
- **Required for exposure:** an imtcp or imptcp listener reachable by
the attacker, or an imhttp input with
`supportoctetcountedframing="on"`.
- **Settings that do NOT protect:** `internalmsg.ratelimit` does not
help, because it is applied after the messages were produced. TLS
without client authentication does not help, because any peer can
connect.
- **Not affected:** imudp, imuxsock, imrelp and imjournal.
- **How to check:** `grep -rnE
'imtcp|imptcp|imhttp|InputTCPServerRun|InputPTCPServerRun'
/etc/rsyslog.conf /etc/rsyslog.d/`: any active TCP input reachable
from untrusted hosts is exposed.

### Workarounds / mitigations

- **Restrict who can connect.** Allow only known log senders with a
firewall or, for imtcp, the `allowedSender` parameter.
  *Why it works:* connections from other hosts are refused before any
data is read.
  *Limit:* a permitted sender can still trigger the problem.
  *Side effect:* new senders must be added to the list.
  *Checked:* not tested.
- **Require client certificates (imtcp with TLS).** Use
`StreamDriver.AuthMode="x509/name"` with a permitted-peer list.
  *Why it works:* peers are checked before log data is processed.
  *Limit:* a permitted peer can still trigger the problem.
  *Side effect:* every sender needs a certificate.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner.

### Detection

Large numbers of `Framing Error in received TCP message` entries from
the same peer in rsyslog's own messages.

### Patches

Fixed in 8.2612.23 (daily stable of 2026-12-23). The fix is
https://github.com/rsyslog/rsyslog/pull/8320. All earlier versions
that contain the component are affected. The same reporting code is
present in imtcp in every release we checked back to 8.24.0 and in
imptcp back to 5.10.1.

After the update, rsyslog reports octet-count framing errors once per
session (imhttp: once per request). Parsing is unchanged.

### References / Credits

Found by Anthropic (Claude OSS Scan, ANT-2026-IE35H6GH), first known
report 2026-11-23.

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-23: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog < 8.2612.23
Fixed in: daily stable 8.2612.23
Severity: Medium, CVSS 3.1 5.9 (CVSS:3.1/AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:N/A:H)

GHSA-mmhq-m3r7-g5fm: Timestamps: overlong fractional seconds inject a
raw character into log output and can stop rsyslog with ommongodb
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-mmhq-m3r7-g5fm

### Summary

rsyslog did not limit the number of digits in the fractional seconds
of a received timestamp. With several hundred digits, an internal
counter overflowed and one character chosen by the sender, for example
a line feed or a quote, was written into the formatted timestamp. With
the MongoDB output ommongodb in its default mode, a smaller number of
digits caused a division by zero that ends rsyslogd.

### Impact

Anyone who can send syslog messages to rsyslog can split a log record
into two lines or break a JSON record with a single message, although
rsyslog normally escapes control characters in received messages. If
ommongodb is used without a template, a single message stops rsyslogd,
so logging stops until the service is restarted. Severity: Moderate.

### Worst case

- **Maximum impact:** rsyslogd terminates (only with ommongodb in
default mode); otherwise one unescaped character per message in the
timestamp field, which can confuse programs that read the logs line by
line or as JSON.
- **Checked and ruled out:** Only one character per timestamp can be
chosen and it is followed by digits, so a complete forged record
cannot be written this way in a file. No access outside a buffer was
seen in the timestamp code with AddressSanitizer and
UndefinedBehaviorSanitizer builds.
- **Not checked:** How other programs that receive forwarded logs
handle the injected character. The MongoDB crash was tested with a
protocol stand-in, not with a real MongoDB server.

### Who is affected

- **Default configuration:** not affected by remote senders, because
no network input is configured by default. Once a network input with
the default parsers is enabled, the default file format
(`RSYSLOG_FileFormat`) is affected.
- **Required for exposure:** an input that accepts messages from the
attacker, and an output that writes the sender's timestamp with
fractional seconds (for example `RSYSLOG_FileFormat`,
`RSYSLOG_ForwardFormat`, or `date-rfc3339` in a template). For the
crash: ommongodb without a template.
- **Settings that do NOT protect:**
`parser.escapeControlCharactersOnReceive="on"` (the default) does not
help, because the character is created later, when the timestamp is
formatted. TLS only limits who can send.
- **Not affected:** templates that use only the time of reception
(`timegenerated`) or timestamps without fractional seconds, such as
`RSYSLOG_TraditionalFileFormat`.
- **How to check:** `grep -rnE 'ommongodb|imtcp|imudp|imptcp|imrelp'
/etc/rsyslog.conf /etc/rsyslog.d/`: an input reachable from untrusted
hosts is exposed to the character injection; an additional ommongodb
action without `template=` is exposed to the crash.

### Workarounds / mitigations

- **Use the time of reception.** Use `timegenerated` instead of
`timereported`/`timestamp` in templates, or
`RSYSLOG_TraditionalFileFormat`.
  *Why it works:* the sender does not control this value or its precision.
  *Limit:* does not prevent the ommongodb crash.
  *Side effect:* the sender's own time stamp or its precision is lost.
  *Checked:* not tested.
- **Give ommongodb an explicit template.** Set `template=` on the
ommongodb action.
  *Why it works:* the defective conversion runs only in the default mode.
  *Limit:* does not prevent the character injection in other outputs.
  *Side effect:* the document layout must be defined in the template.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner.

### Detection

Log lines that break off directly after `HH:MM:SS.` in the timestamp.
With ommongodb: rsyslogd ends with SIGFPE (floating point exception),
visible in the systemd journal.

### Patches

Fixed in 8.2612.23 (daily stable of 2026-12-23). The fix is
https://github.com/rsyslog/rsyslog/pull/8321. All earlier versions
that contain the component are affected. The defective formatting code
is present in every release we checked back to 5.10.1, the ommongodb
part back to 6.6.0.

After the update, at most nine fractional digits are evaluated and
further digits are dropped. Timestamps with more digits that were
rejected before are now accepted. In addition, UTC output of short
fractions is corrected (`.5` is written as `.500000`, before as
`.000005`).

### References / Credits

Found by Anthropic (Claude OSS Scan, ANT-2026-VXWB8O8O), first known
report 2026-11-23.

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-23: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog < 8.2612.23
Fixed in: daily stable 8.2612.23
Severity: Medium, CVSS 3.1 6.5 (CVSS:3.1/AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:L/A:H)

GHSA-w4vm-9m2m-m27j: imptcp: the $AllowedSender TCP list is ignored,
so excluded hosts can deliver messages
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-w4vm-9m2m-m27j

### Summary

The legacy directive `$AllowedSender TCP` restricts which hosts may
send messages to rsyslog over TCP. The imtcp input enforces it, but
the imptcp input never checked the list and did not say so. Hosts that
the administrator excluded could connect to an imptcp listener and
their messages were stored.

### Impact

A host that is not on the allowed-sender list can deliver log messages
through an imptcp listener, for example forged entries. No
authentication and no address spoofing is needed. The real address of
the sender is still recorded. Severity: Moderate.

### Worst case

- **Maximum impact:** log messages from excluded hosts are accepted
and processed like messages from permitted hosts.
- **Checked and ruled out:** No memory corruption and no crash. The
attacker cannot read or change stored logs and cannot hide the sender
address.
- **Not checked:** Nothing relevant.

### Who is affected

- **Default configuration:** not affected. Neither imptcp nor an
allowed-sender list is configured by default.
- **Required for exposure:** an imptcp TCP listener reachable by the
attacker, and `$AllowedSender TCP` as the only restriction.
- **Settings that do NOT protect:** `$AllowedSender TCP` itself does
not help for imptcp. The `allowedSender` parameters of imtcp and imudp
apply only to those inputs. RELP listeners (imrelp) do not evaluate
`$AllowedSender TCP` either, and this update does not change that:
restrict them with a firewall or with TLS and permitted peers.
- **Not affected:** imtcp, imudp and imgssapi, which check their
lists; imptcp listeners on Unix sockets, where the list has no
meaning.
- **How to check:** `grep -rnE
'AllowedSender|imptcp|InputPTCPServerRun' /etc/rsyslog.conf
/etc/rsyslog.d/`: exposed if both an imptcp listener and
`$AllowedSender TCP` are present.

### Workarounds / mitigations

- **Filter with a firewall.** Allow only the permitted hosts to reach
the imptcp port.
  *Why it works:* other hosts cannot connect.
  *Limit:* none for this issue.
  *Side effect:* the list has to be maintained in the firewall.
  *Checked:* not tested.
- **Use imtcp instead of imptcp.** Replace the listener by imtcp with
its `allowedSender` parameter.
  *Why it works:* imtcp checks each connection before it reads data.
  *Limit:* none for this issue.
  *Side effect:* imptcp-only options are not available.
  *Checked:* tested by us.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner.

### Detection

Messages received through imptcp whose `fromhost-ip` is not on the
allowed-sender list.

### Patches

Fixed in 8.2612.23 (daily stable of 2026-12-23). The fix is
https://github.com/rsyslog/rsyslog/pull/8322. All earlier versions
that contain the component are affected. imptcp does not check the
list in any release we looked at, back to 5.10.1.

After the update, imptcp refuses TCP connections from hosts that are
not on the `$AllowedSender TCP` list and logs the refusal. Check the
list before the update: senders that are missing on it could deliver
through imptcp until now and will be refused.

### References / Credits

Found by Anthropic (Claude OSS Scan, ANT-2026-97PIPRAJ), first known
report 2026-11-23.

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-23: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog < 8.2612.23
Fixed in: daily stable 8.2612.23
Severity: Medium, CVSS 3.1 5.3 (CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:N/I:L/A:N)

GHSA-4r6j-94jf-j2j3: RainerScript: calling a ruleset whose first
statement was optimized away can stop rsyslog
Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-4r6j-94jf-j2j3

### Summary

When rsyslog loads its configuration, it removes statements that have
no effect, for example an action with `config.enabled="off"`. If such
a statement was the first one in a ruleset, a `call` to that ruleset
could keep pointing to the removed statement. The next message that
reached the `call` then used freed memory: rsyslogd crashed or
silently lost the messages for that ruleset.

### Impact

Where the configuration contains such a `call`, any sender whose
message reaches it can stop rsyslogd with an ordinary message. This
matters if the `call` is normally not reached, for example because it
depends on a rarely used program name; otherwise the problem shows up
with regular messages. Severity: Moderate.

### Worst case

- **Maximum impact:** rsyslogd terminates and logging stops until it
is restarted; or messages for the affected ruleset are lost without an
error.
- **Checked and ruled out:** We found no way for a sender to control
the content of the freed memory.
- **Not checked:** Whether the freed memory could be used for code
execution under special conditions; platforms other than Linux with
glibc.

### Who is affected

- **Default configuration:** not affected. The default configuration
contains no `call`.
- **Required for exposure:** a `call` to a ruleset that has no queue
of its own and whose first statement has no effect (disabled action,
action whose module fails to load, a single `continue`, or an `if`
that never does anything), if that ruleset is processed after its
caller. For calls from the default ruleset this is always the case.
- **Settings that do NOT protect:** `compatibility.defaults.secure`
has no influence. TLS and allowed-sender lists only limit who can
send. The configuration check `rsyslogd -N1` does not report the
problem.
- **Not affected:** `call_indirect`; called rulesets with their own
queue; rulesets whose first statement is active.
- **How to check:** search the configuration for `call` statements
(`grep -rnE '^[[:space:]]*call ' /etc/rsyslog.conf /etc/rsyslog.d/`)
and look at the first statement of each called ruleset.

### Workarounds / mitigations

- **Remove the inactive first statement.** Delete or comment out a
disabled action or other statement without effect at the start of a
called ruleset.
  *Why it works:* nothing is removed at startup, so the `call` stays valid.
  *Limit:* must be repeated when statements are disabled later.
  *Side effect:* None known.
  *Checked:* not tested.
- **Give the called ruleset its own queue.** Set for example
`queue.type="linkedList"` on the ruleset.
  *Why it works:* messages are then handed over through the queue and
the stale reference is not used.
  *Limit:* none for this issue.
  *Side effect:* the ruleset runs asynchronously, so changes to the
message are not visible to the caller.
  *Checked:* not tested.

### Exploitation status

- **Known exploited:** No.
- **Publicly disclosed before the fix:** No.
- **Found by:** scanner.

### Detection

rsyslogd ends with SIGSEGV shortly after a message for a rarely used
ruleset; or an output file of a called ruleset stays empty although
matching messages arrive.

### Patches

Fixed in 8.2612.23 (daily stable of 2026-12-23). The fix is
https://github.com/rsyslog/rsyslog/pull/8323. The defect was
introduced in 8.33.0; versions from 8.33.0 up to the fixed version are
affected.

After the update, a `call` always uses the current first statement of
the ruleset.

### References / Credits

Found by Anthropic (Claude OSS Scan, ANT-2026-GLYKPJXO), first known
report 2026-11-23.

Analysis: Rainer Gerhards of Adiscon.

### Revision history

- 2026-12-23: Initial publication.

### Contact

Questions about this advisory and new vulnerability reports: see
SECURITY.md in rsyslog/rsyslog (GitHub private vulnerability reporting
or security () adiscon com). Please do not post exploit details in public
issues.

Affected: rsyslog >= 8.33.0, < 8.2612.23
Fixed in: daily stable 8.2612.23
Severity: Medium, CVSS 3.1 5.9 (CVSS:3.1/AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:N/A:H)

Regards,
the rsyslog security team
(sent automatically by the rsyslog release system)

```
