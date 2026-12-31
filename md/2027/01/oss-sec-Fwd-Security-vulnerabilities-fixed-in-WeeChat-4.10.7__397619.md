---
title: "oss-sec: Fwd: Security vulnerabilities fixed in WeeChat 4.10.7"
source: https://seclists.org/oss-sec/2026/q4/1423
source_host: seclists.org
clip_date: 2027-01-01T05:57:44+08:00
trace_id: cab37bc5-45ad-40d1-bd5f-70d5cb06afda
content_hash: 071e7c8dfd079bc14d49c51f02993985a82ae99ca0257d407464e9d72b5ace76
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
notion_page_id: 44775244-d011-81c4-af23-cb70e0b63738
ioc: null
---

## oss-sec mailing list archives

## Fwd: Security vulnerabilities fixed in WeeChat 4.10.7

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Thu, 31 Dec 2026 14:09:59 +0000  

* * *

```sql

-------------------- Start of forwarded message --------------------
Date: Thu, 31 Dec 2026 14:17:12 +0100
From: Sébastien Helleu <flashcode () flashtux org>
To: weechat-security () nongnu org
Subject: Security vulnerabilities fixed in WeeChat 4.10.7

Hi all,

32 security vulnerabilities have been fixed in WeeChat 4.10.7, which was
released on December 31, 2026:

- WSA-2026-36: [Relay] Denial of service with partial messages received in many small parts from a relay client.
- WSA-2026-37: [Relay] Denial of service with a big websocket frame received in many small parts from a relay client or 
a remote relay.
- WSA-2026-38: [Relay] Crash and memory disclosure with a server mask in command PASS received from a relay client.
- WSA-2026-39: [Relay] Crash and memory disclosure with an invalid pointer in command hdata received from a relay 
client.
- WSA-2026-40: [Guile] Crash with a string that can not be converted in a callback of a Guile script.
- WSA-2026-41: [PHP] Crash when a hashtable with a NULL value is converted to an array in a PHP script.
- WSA-2026-42: [Xfer] Use after free and high CPU usage when DCC ACCEPT is received twice for a resumed file.
- WSA-2026-43: [IRC] High CPU usage when the IRC server restarts a SCRAM SASL authentication many times.
- WSA-2026-44: [IRC] High CPU usage when many IRC batches are pending.
- WSA-2026-45: [IRC] Certificate fingerprint of IRC server not enforced when TLS verification is disabled.
- WSA-2026-46: [Relay] High CPU usage when a relay client sends many requests in a single message ("api" protocol).
- WSA-2026-47: [Relay] Relay clients that can not be disconnected when several messages are received at once after a 
disconnection.
- WSA-2026-48: [Relay] Many passwords can be tried in a single connection with command PASS received from a relay 
client ("irc" protocol).
- WSA-2026-49: [Relay] Freeze and memory exhaustion when a line with a big line number is received from a remote relay 
in a buffer with free content.
- WSA-2026-50: [Relay] Memory leak for each HTTP request with parameters received by a relay with "api" protocol, 
before authentication.
- WSA-2026-51: [Relay] Memory leak for each websocket connection to a relay with header "Sec-WebSocket-Protocol", 
before authentication with "weechat" and "irc" protocols.
- WSA-2026-52: [Relay] High CPU usage when headers "Accept-Encoding" or "Sec-WebSocket-Extensions" are repeated in an 
HTTP request received by a relay, before authentication.
- WSA-2026-53: [Script] Deletion of user scripts and files with a script name containing a comma, a space or a control 
char, or starting with "-" in the scripts repository file.
- WSA-2026-54: [Core] High CPU usage and freeze of WeeChat with many strings having the same hash in hashtables, like 
IRC message tags or HTTP parameters received by the relay.
- WSA-2026-55: [Core] Evaluation of the value of variables in conditions with a sub-expression between parentheses 
followed by text.
- WSA-2026-56: [Logger] Path traversal in log file name with buffer local variables.
- WSA-2026-57: [Core] Injection of options in configuration files with lines longer than 16 KB.
- WSA-2026-58: [Core] Out-of-bounds read in bars when bar item content contains bar item markers.
- WSA-2026-59: [Core] Out-of-bounds read in bar item "buffer_nicklist" when the color of a nick or group is an option 
that is not a color.
- WSA-2026-60: [Core] Out-of-bounds write when a merged buffer is changed to a buffer with free content.
- WSA-2026-61: [Core] Use after free and memory leak when a group of merged buffers is merged into another buffer.
- WSA-2026-62: [Relay] Execution of WeeChat commands by a client of an "irc" relay with a crafted channel name in a 
PRIVMSG message.
- WSA-2026-63: [Relay] A client of an "irc" relay can send messages to another IRC server than the one of the relay.
- WSA-2026-64: [Relay] Execution of code by a malicious remote relay when a completion is made in a remote buffer.
- WSA-2026-65: [Relay] Local execution of commands bound to keys by a malicious remote relay.
- WSA-2026-66: [Relay] Execution of code by a client of a "weechat" relay with an info, bypassing the restriction on 
commands.
- WSA-2026-67: [Relay] Execution of system commands by a relay client with text sent to an exec buffer, bypassing the 
restriction on commands.

For more information, see the security page:
https://weechat.org/doc/weechat/security/

-- 
Sébastien Helleu

web: weechat.org / flashtux.org
irc: FlashCode @ irc.libera.chat

-------------------- End of forwarded message --------------------
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1423/signature_asc.bin)**  
*Description:*
