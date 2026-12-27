---
title: "The Console That Handed Out Its Own SSH Key: facileManager, Platypush and libopenapi-validator"
source: https://garrettstimpson.ca/posts/2026/12/26/facilemanager-platypush-libopenapi-validator-three-obscure-critical-flaws/
source_host: garrettstimpson.ca
clip_date: 2026-12-27T08:55:40+08:00
trace_id: a95540a4-9897-4d13-8b4b-87e48b8cc7cd
content_hash: 4e589be8dc5411a1d210d9e895401579eac6c9e98ed6716ba0128eefbe24bac5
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
notion_page_id: 44375244-d011-8128-baa2-c40bc075c618
ioc:
  cves:
    - CVE-2026-159152
    - CVE-2026-159153
    - CVE-2026-159159
    - CVE-2026-159160
  cwes:
    - CWE-22
    - CWE-287
    - CWE-306
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Vulnerability coverage clusters around the same names: Cisco, Fortinet, Ivanti, Microsoft, the appliances on every perimeter. The bugs that sit unpatched longest are rarely those. They are in the self-hosted tools a small team installed once and forgot, the ones with no PSIRT, no KEV deadline, and a fix that ships as a git tag rather than a security bulletin.

On December 24, 2026, three of those landed within seconds of each other in the CVE feed: a network management console that would hand out its own SSH private key to anyone who asked, a home-automation server that would read any file on disk for anyone who asked, and a Go library that decides whether an API request is allowed to be authenticated at all. None is in CISA KEV. None has a public exploitation report. All three are fixed, and all three are the kind of thing you find out about only if you are watching the right repositories.

## At a Glance

| CVE | Product | Class | CVSS 3.1 | Fixed In |
| --- | --- | --- | --- | --- |
| **CVE-2026-159152** | facileManager <= 6.0.10 | Missing Authentication (CWE-306) | 10.0 | 6.0.11 |
| **CVE-2026-159153** | Platypush <= 1.4.1 | Path Traversal (CWE-22) | 9.8 | 1.4.2 |
| **CVE-2026-159159** | libopenapi-validator < 0.16.3 | Authentication Bypass (CWE-287) | 9.1 | 0.16.3 |
| **CVE-2026-159160** | libopenapi-validator < 0.16.3 | Authentication Bypass (CWE-287) | 9.1 | 0.16.3 |

All four CVE records were published **2026-12-24**. None appears in the CISA Known Exploited Vulnerabilities catalog as of catalog version 2026.12.23.

## facileManager: the installer endpoint that returned the private key

facileManager is a web console for managing DNS, DHCP, firewall and wifi servers from one place. One of the ways it pushes changes to those servers is over SSH, using a key pair the console generates and stores. The research writeup from CWA Security is blunt about the consequence: “Anyone who could reach a facileManager console could download the SSH key it uses to manage servers, with no login, and use it to take full control of every server managed over SSH.”

The flaw is in the client-installer branch of `admin-servers.php`, which runs **before any session check**. Its only gate is `verifyAccount($_SERVER['HTTP_AUTHKEY'])`, and the account key it checks against is the constant default `default` - inserted by `install.php`, hard-coded in the client installer, and never changed by anything in the code or the interface. For `?ssh=<name>` the handler returns `getOption('ssh_' . sanitize($_GET['ssh']))` with no restriction on the name, so `?ssh=key_priv` returns the stored `ssh_key_priv` option. Real clients only ever ask for `ssh=user` and `ssh=key_pub`, and the Settings page deliberately never displays the private key.

**Who is affected.** facileManager 6.0.10 and earlier, where an administrator has generated the SSH key pair (Settings > General > SSH Key Pair > Generate) and installed managed servers with the SSH update method. SSH is one of three documented update methods and is not the default; the key pair only exists once someone generates it. The attacker needs network access to the console and to SSH on at least one managed server, and no account.

**Fix.** Upgrade to 6.0.11. The advisory credits Adam Palmer of CWA Security, reported independently and jointly with innocentito. The CVE record carries CVSS 3.1 10.0 (`AV:N/AC:L/PR:N/UI:N/S:C/C:H/I:H/A:H`) and CVSS 4.0 10.0; the GitHub advisory scores it 9.0 because it rates attack complexity High.

**What to do beyond patching.** If the console was reachable from anywhere you did not control, treat the SSH key as compromised: regenerate the key pair and rotate the authorized key on every managed server. Those servers are usually the ones running DNS, network addressing and firewalls.

## Platypush: any file, then any command

Platypush is a self-hosted home-automation platform with a web panel and an HTTP API that can run actions on the machine it is installed on. Its web server can share folders - a photo folder for an image carousel, for example - through the `resource_dirs` option, and the documentation says the folder must be explicitly exposed “for security reasons”, implying containment. The code that served those folders did not enforce it.

The route `GET /resources/<path>` has no `@authenticate` decorator. It finds the configured folder matching the start of the requested path, appends every remaining path component except the last to that folder’s absolute path, and then checks containment with a plain `startswith()` on the **un-normalised** string. `/srv/photos/../../etc` passes. `send_from_directory()` then only protects the final file name, not the directory it was given. The WSGI layer decodes `%2f` into `/`, so `..%2f` sequences walk out of the shared folder.

What an unauthenticated attacker gets, per the published proof of concept:

1.  `/etc/passwd` and any other file the Platypush process can read.
2.  `config.yaml`, which holds plugin credentials and API keys.
3.  `main.db`, the SQLite database that stores every live web session token **in plain text**.
4.  Replaying one of those tokens against `POST /execute` with `shell.exec` runs commands on the host as the Platypush user - root in the Docker-style test setup.

Two-factor authentication does not help, because the stolen session was created after the second factor was checked. Sessions do not expire unless the user ticked “remember me”.

**Who is affected.** Platypush 1.4.1 and earlier with `backend.http.resource_dirs` configured. The option is off by default; without it every `/resources/` request returns 404. The attacker needs network access to the web port or its reverse proxy and the name of a shared folder, which is often guessable (`photos`).

**Fix.** Upgrade to 1.4.2 (commit `6909191`), which resolves the full requested path with `os.path.realpath` and checks it is still inside the shared folder with `os.path.commonpath`, so symlinks pointing outside are refused too. If you cannot upgrade immediately, remove `resource_dirs` from the `backend.http` configuration. Because files may already have been read, rotate any credentials in `config.yaml` and log out all web sessions after upgrading. The CVE record scores it 9.8 (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`); the GitHub advisory scores it 8.1 at attack complexity High. Found by Adam Palmer, CWA Security.

## libopenapi-validator: when the validator and the router disagree about the path

pb33f’s `libopenapi-validator` is a Go library that validates an incoming HTTP request against an OpenAPI document. Some applications use its security validation, or its `AuthenticationFunc`, as the authentication gate in front of their router. That only works if the validator and the router agree on which operation a request path selects. They did not.

Two interpretation conflicts were reported, tracked as two CVEs:

-   **CVE-2026-159159 - percent-encoded literal segments.** Literal path segments were compared without percent-decoding. `GET /users/m%65` matched the public `/users/{id}` operation, while Go’s `net/http` ServeMux, gin and gorilla/mux decode the segment and route the request to `/users/me`. The same class of conflict applies to encoded slashes (`/users/5%2Fsecrets`, which gin and gorilla/mux split into three segments), empty segments (`/items//5`) and dot segments (`/users/../secrets`).
-   **CVE-2026-159160 - server base paths without a segment boundary.** With the default path-only matching, a server base path was removed with a plain string-prefix test. With a server URL ending in `/api`, the request `/apistatus` was matched as `/status`, while a router serving at the root ran `/{id}`. `WithStrictServerMatching()` was not affected by this variant.

**Impact.** An unauthenticated request can reach a handler whose OpenAPI operation requires authentication, when the application relies on the validator as its auth gate, the document has a public and a protected operation that one request can reach under different readings of its path, and the router reads the path differently from the validator. The validator also validated parameters and bodies against the wrong operation in these cases.

**Fix.** 0.16.3. The router now resolves the request path as sent and under each normalized reading - over-encoded characters decoded, encoded slashes decoded, empty and dot segments removed - and fails validation with `ambiguousPath` if two readings select different operations. Server base paths are only stripped on a segment boundary. `WithStrictServerMatching()` covers the base-path variant only. The durable mitigation is to enforce authentication in the handler or router middleware for the operation that actually runs, not only in the validator. The GitHub advisory scores it 7.4 (attack complexity High); the NVD record scores it 9.1.

## Why These Three Together

They share a shape that has nothing to do with a particular vendor. Each is a **check that runs in the wrong place or against the wrong string**:

-   facileManager checked an account key that was a constant, on a code path that ran before the session check.
-   Platypush checked containment on a path string before it was normalized, and stored session tokens in a form that made a file read into a login.
-   libopenapi-validator checked a path under one reading and let the router act on another.

None of them is a memory-corruption bug, none needs a exploit chain, and none will show up on a scanner that matches version strings against a KEV feed. The fix for each is a version bump. The exposure is whatever those three tools control: the servers a network console manages, the host a home-automation service runs on, and the authentication boundary of any API that trusted a validator to be the gate.

* * *

*Sources: [CWA Security - facileManager CVE-2026-159152](https://cwasecurity.com/research/facilemanager-ghsa-5v84-fh5m-7446/), [CWA Security - Platypush CVE-2026-159153](https://cwasecurity.com/research/platypush-ghsa-8722-g7jc-8v8r/), [GHSA-jqw8-43g9-626f - libopenapi-validator](https://github.com/pb33f/libopenapi-validator/security/advisories/GHSA-jqw8-43g9-626f), [facileManager fix commit](https://github.com/facileManager/facileManager/commit/fb2c777616b1111c90c07fcfa3aeb41af6fc7c9f), [Platypush fix commit](https://github.com/blacklight/platypush/commit/6909191220f949e8965d0577ecfc37ceb9e6ba9c), [libopenapi-validator 0.16.3 release](https://github.com/pb33f/libopenapi-validator/releases/tag/v0.16.3), NVD CVE records for CVE-2026-159152, CVE-2026-159153, CVE-2026-159159 and CVE-2026-159160.*
