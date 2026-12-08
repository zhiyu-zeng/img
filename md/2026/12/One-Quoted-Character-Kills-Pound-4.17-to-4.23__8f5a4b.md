---
title: One Quoted Character Kills Pound 4.17 to 4.23
source: https://garrettstimpson.ca/posts/2026/12/06/pound-connection-header-oob-read/
source_host: garrettstimpson.ca
clip_date: 2026-12-09T01:40:45+08:00
trace_id: 44ace443-f69c-4741-9b84-4a1dcfa11adb
content_hash: 8d300ecf1831e6a71c95e57756f0aa5f1daeb352eef92a1ad37c8f6194a0d4de
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-815e-b7bc-d7c0e4e7fcb1
ioc:
  cves:
    - CVE-2026-142692
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Pound is the kind of infrastructure software that never makes the news: a small, single-binary HTTP/HTTPS reverse proxy and load balancer, part of the GNU project, maintained by Sergey Poznyakoff (the GNU who also keeps tar, mailutils, and a pile of other grey-beard infrastructure alive). It does not have a marketing department. It does not have a logo. What it does have is a couple of decades of deployments: people put Pound in front of two or three backend web servers because it is one binary, one config file, and it handles TLS termination without ceremony. If you have never heard of it, that is the point. Nobody writes about it, which is exactly why this bug is worth writing about.

## The bug

CVE-2026-142692, reported by French researcher John Jean of Wargan, fixed in Pound 4.24 (October 13, 2026) and assigned a CVE on December 3. It is an integer underflow leading to a heap out-of-bounds read in the list-valued HTTP header parser in `src/http.c`. The affected versions are 4.17 through 4.23, and the trigger is a single, ordinary HTTP request. No authentication. No path traversal. No weird HTTP method. A header.

List-valued headers like `Connection` and `Via` are parsed by a set of length-computing helpers. The top-level walker, `field_segment_len`, walks the header value character by character looking for commas (element separators) and quotes:

```c
/* pound 4.23, simplified shape of the loop */
while (i < flen) {
    if (fstr[i] == ',')
        break;
    else if (fstr[i] == '"')
        i += field_string_len(fstr, flen);   /* BUG */
    else
        i++;
}
```

When the walker hits a double quote, it is supposed to skip over the entire quoted string by calling `field_string_len` on the *remainder* of the header, starting at the quote. The bug is that it calls it on the *whole* header instead: base pointer `fstr`, full length `flen`. The returned length is the length of a quoted string starting at position 0, but the walker then adds that length to an index `i` that is already somewhere in the middle of the header. The result: `i` can be advanced past the end of the header buffer, and the loop’s own `i < flen` guard can no longer save it because the comparison itself operates on a length that no longer matches the pointer being dereferenced. Under the hood the length arithmetic underflows, and the parser happily reads off the end of the heap allocation.

The fix, commit `4c5a5156129244c15415484abab37e37efbc1da`, is the two-argument correction you would guess if you stared at the code for thirty seconds:

```c
i += field_string_len(fstr + i, flen - i);
```

That is the entire patch, plus a THANKS entry for the reporter. One line. This is what most real-world vulnerabilities look like: not a clever cryptographic flaw, but a function called with the wrong arguments, on a code path added in 4.17 and never audited again.

## What it gets an attacker

The impact is a crash of the worker process handling the request. Pound’s architecture means this is worse than a single dropped connection: John Jean’s advisory notes that when the worker dies, every long-lived connection it was proxying, every user’s HTTP keep-alive session, every in-flight request on that listener, goes down with it. Send the request once per second and you keep the front door flapping permanently. It is unauthenticated, trivially scriptable, and leaves the service in a crash-restart loop that looks like instability rather than an attack.

For an internet-facing Pound instance, that is a full availability kill. Pound’s typical user, a small shop running a web app behind a one-binary proxy, has no redundant failover tier in front of it. Pound IS the front door.

The trigger is a header element like `x"` in the Connection header:

```
GET / HTTP/1.1
Host: target
Connection: x"

```

The unpaired opening quote sends the walker into `field_string_len` with mismatched arguments, and the mis-indexed skip walks off the buffer. One request. No payload, no shellcode, no auth. I have not included a full crash PoC script here; the advisory and the patch diff give anyone what they need to reproduce it against their own lab instance in minutes, and there is nothing else to it.

## Why nobody noticed

The advisory went up on johnjean.io on October 29, 2026, the fix shipped in the 4.24 release notes as the word “Bugfix”, and the CVE record landed December 3. Between those dates, essentially nothing was written about it. Compare that to the wall-to-wall coverage any nginx or HAProxy parsing bug receives within hours.

Pound sits in the blind spot of the security press: old, GNU-adjacent, no vendor PR machine, and small enough per-installation that nobody thinks of it as “critical infrastructure” even though the deployments that do run it depend on it completely. The pattern keeps repeating across this whole class of software, Gammu, Pound, the last three posts on this site, and it is the reason I keep writing these up. The obscurity of a package is not a property of the risk; it is a property of the attacker’s target list. Anything that terminates TLS for a small business and has a CVE from six weeks ago with no press coverage is a gift to whoever goes looking.

## Who is exposed

-   Anyone running Pound 4.17 through 4.23 with an HTTP(S) listener reachable from the internet. That is the default deployment shape: Pound in front, backends on localhost.
-   Internal-facing Pound instances are exposed to anything that can reach the listener, which on a flat corporate network is nearly everything.
-   Versions before 4.17 are NOT affected by this specific bug; the vulnerable code path was introduced in the 4.17 header-parser rework.

## Fix and mitigation

1.  **Upgrade to Pound 4.24 or later.** This is a one-line fix; there is no configuration workaround that fully blocks it, because the parser runs before any header filtering you could express in the config.
2.  **If you cannot upgrade immediately**, put a filtering reverse proxy or WAF rule in front that rejects requests containing a double quote in list-valued headers (`Connection`, `Via`). Quoted strings are legal in those headers per RFC 9110 but vanishingly rare in practice; dropping them is safe operationally and closes the trigger.
3.  **Reduce blast radius**: run Pound with a supervisor (systemd `Restart=always`, which most distro packages already do) so a crash costs seconds rather than a dead front door, and monitor worker restart counts, a worker that restarts once a second is this exact attack or its twin.
4.  **Detection**: a request containing `"` in the Connection header reaching your Pound listener is either a broken client or this exploit. Either way it is worth an alert. Pound’s own logs will show the worker exiting abnormally; pair that with the absence of a corresponding backend request and you have a clean detection signature.
