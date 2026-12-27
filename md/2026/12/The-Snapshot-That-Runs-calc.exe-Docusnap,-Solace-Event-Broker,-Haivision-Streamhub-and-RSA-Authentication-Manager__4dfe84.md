---
title: "The Snapshot That Runs calc.exe: Docusnap, Solace Event Broker, Haivision Streamhub and RSA Authentication Manager"
source: https://garrettstimpson.ca/posts/2026/12/27/docusnap-solace-haivision-rsa-four-obscure-critical-flaws/
source_host: garrettstimpson.ca
clip_date: 2026-12-28T00:16:45+08:00
trace_id: acc7f059-4922-44fe-b9ab-2fd959a6d786
content_hash: 20530fedef45d8789ada1beea952ee87f6fadecbb0be67e6909cc5fe728aeb0c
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
notion_page_id: 44375244-d011-8147-a13b-ffbca9277287
ioc:
  cves:
    - CVE-2026-103052
    - CVE-2026-108172
    - CVE-2026-146900
    - CVE-2026-150062
    - CVE-2026-90436
  cwes:
    - CWE-190
    - CWE-290
    - CWE-502
    - CWE-798
  hashes: []
  domains: []
  tools: []
  techniques: []
---

The KEV feed tells you what is being exploited. It does not tell you what is sitting in a rack in a broadcast truck, a trading floor, or a hospital identity system, waiting for someone to read the vendor’s support portal. This week’s CVE feed had four of those: an IT-documentation server that runs.NET gadgets out of a snapshot file, a message broker whose HTTP parser miscalculates a length, a video contribution appliance whose admin WebSocket trusts a hardcoded JWT value, and an identity server whose token-provisioning service is unauthenticated by design and turned out to be an RCE chain.

All four CVE records were published **December 25-26, 2026**. None is in the CISA Known Exploited Vulnerabilities catalog as of catalog version 2026.12.23 (1,867 entries). None has a public exploitation report. All four are fixed.

## At a Glance

| CVE | Product | Class | CVSS | Fixed In |
| --- | --- | --- | --- | --- |
| **CVE-2026-108172** | Docusnap Server 15 | Insecure Deserialization (CWE-502) | 9.6 (3.1) | 15.0.528.26302 |
| **CVE-2026-146900** | Solace Event Broker | Integer Overflow / Heap Overflow (CWE-190) | 9.9 (4.0) | 10.8.1.638, 10.25.0.435, 10.26.0.9280, 10.26.11.15216 |
| **CVE-2026-150062** | Haivision (Aviwest) Streamhub | Hardcoded Credential (CWE-798) | 9.8 (3.1) | 4.0.0 |
| **CVE-2026-103052** | RSA Authentication Manager | Authentication Bypass (CWE-290) | 9.8 (3.1) | 8.9 P4, 8.8 P5, 8.7 SP2 P8 |

## Docusnap: JSON in, calc.exe out

Docusnap is a German IT documentation and asset-management product: it inventories servers, clients and network gear and stores the results in a central database. Discovery clients - installed on the Docusnap server and on client installations - push their findings to the server’s HTTPS API as “snapshot” files.

RedTeam Pentesting published the full chain on December 8, 2026, and the CVE record followed on December 25. The write-up is worth reading in full, because the two halves of the exploit are each a textbook mistake.

**The deserialization.** Docusnap’s `SnapshotBase` configures Json.NET with `TypeNameHandling = TypeNameHandling.Objects`, which lets the JSON itself name the.NET type to instantiate. The server’s `SnapshotSerializationBinder` tries to restrict which types are allowed, but the binder only inspects the outer type name. Wrapping the gadget in a `System.Tuple` 2 `- a type from the .NET core assemblies the binder lets through - puts any type from any assembly inside it, and the nested types are never checked. The researchers' payload nests` System.Diagnostics.Process `and` System.Windows.Data.ObjectDataProvider `and calls` Process.Start(“calc.exe”)\` when the snapshot is deserialized.

**The authentication.** The `/Discovery/UploadSnapshot/{MD5}` endpoint wants HTTP Basic credentials for a discovery client. The password is derived as `MD5("$e(re|777" + UserName + windowsTime + "3")`, where `windowsTime` is the current time in 10-minute buckets and the salt is a constant in the binary. `Check()` accepts any of 32 values around the current bucket, so the attacker can pick an arbitrary discovery ID and compute the matching password. The ID does not have to exist.

**The encryption bypass.** Snapshots are encrypted with per-discovery-ID keys the attacker does not have. But `SnapshotFile.IsCompressed()` - despite the name - returns `!filename.StartsWith("DBG_")`, and the filename is attacker-controlled through the `Content-Disposition` header. Name the upload `DBG_rce.snapshot` and the file is stored and later deserialized without decryption.

One more hurdle: `FileQueuePersistence.CreateOrUpdateSnapshot` looks up the discovery ID in the database before deserializing, so a random ID fails. The researchers got a valid ID from the SignalR `ServerHub.OnGetOnlineDiscoveries` method, which returns connected discovery clients and is reachable with the same forged credentials.

**Who is affected.** Docusnap Server 15 before 15.0.528.26302. The vendor’s release notes for 2026-10-27 carry the fix. The CVE record rates it CVSS 3.1 9.6 (`AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:N`) - note the `PR:L`, because the record counts the forged discovery credentials as a low-privilege login rather than no authentication.

**What to do beyond patching.** The advisory’s own framing is the reason to care: a Docusnap server often holds a highly privileged Active Directory service account. If the API was reachable from an untrusted network, rotate the credentials Docusnap stores and review the discovery-client accounts.

## Solace Event Broker: an underflow in the web-transport parser

Solace Event Broker is the message broker behind a lot of event-driven architecture - software brokers, appliances, and the hosted Solace Cloud. Its web transport carries messages over HTTP and WebSocket for the JavaScript and Web Messaging APIs.

Solace’s advisory (reference SOL-158600, last updated December 14, 2026) describes an **integer underflow in a buffer-length calculation** in the web-transport message parser of the message engine, leading to a heap-based buffer overflow. The NVD record says “integer overflow and resultant heap-based buffer overflow … because of an incorrect length calculation.” The two descriptions differ on the sign of the arithmetic error; the consequence is the same: a remote, unauthenticated attacker can crash the broker (a restart) or, in the NVD’s words, “possibly other impact.”

**Affected versions.** All Solace Event Broker versions before 10.8.1.638, 10.25.0.435, 10.26.0.9280 and 10.26.11.15216 - software brokers, appliances, and Solace Cloud. Solace shipped the fixes on **November 24, 2026**.

**Severity.** CVSS 4.0 9.9 (`AV:N/AC:L/AT:N/PR:N/UI:N/VC:H/VI:H/VA:H/SC:L/SI:L/SA:H`). CVSS 4.0’s `AT:N` and the high confidentiality/integrity/availability marks make this a worst-case score, though the vendor’s own impact statement stops at denial of service.

**Workaround.** Disable the web transport service on all event broker nodes. That also disables the Solace JavaScript API and Web Messaging APIs. Solace notes the web transport service is **disabled by default** in self-managed enterprise brokers, so the exposed population is the one that turned it on. Credit to Mitesh Goplani.

## Haivision Streamhub: a hardcoded value that forges the admin JWT

Streamhub, from Aviwest (now Haivision), is a live-video contribution and distribution platform used in broadcast and remote production: it receives feeds from field encoders and republishes them to studios and CDNs. Its management surface is a WebSocket API.

The CVE record is short: Streamhub before 4.0.0 “allows authentication bypass. A hardcoded value can be used to forge a JWT, allowing for administrative access to Websocket resources on the Streamhub, exposing configuration data and the ability to affect the system.” CWE-798 (Use of Hard-coded Credentials), CVSS 3.1 9.8 (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N`).

That is the whole public record. Haivision’s vulnerability page is behind a JavaScript shell and the vendor has not published a technical write-up; the CVE description is the primary source. The practical reading: if a Streamhub management interface is reachable from a network you do not control, an attacker who knows the hardcoded value can mint an admin token without credentials. There is no partial mitigation short of restricting network access to the management WebSocket.

**Fix.** Upgrade to Streamhub 4.0.0 or later. If you cannot, put the management interface behind an allowlist.

## RSA Authentication Manager: CT-KIP is unauthenticated by design

RSA Authentication Manager is the server behind SecurID hardware and software tokens. One of its services is **CT-KIP** (Cryptographic Token Key Initialization Protocol), the protocol that provisions token seed material to end-user clients. The `ctkip-ws` web service is *designed* to face untrusted networks and requires no authentication - that is the protocol’s job, not a bug.

The CVE record (published December 26, 2026) states there is “an unauthenticated remote code execution chain in the CT-KIP web service, a related issue to CVE-2026-90436.” CWE-290 (Authentication Bypass by Spoofing), CVSS 3.1 9.8 (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`).

A caution on that cross-reference: **CVE-2026-90436 is an Apache Axis 1.x unsafe-reflection flaw**, added to CISA KEV on November 18, 2026 with a November 21 deadline. It is not an RSA CVE. The RSA record’s “related issue” wording most likely reflects that the CT-KIP service is built on an Axis stack and that the RSA chain reuses the same class of gadget - but the CVE text does not say so, and the RSA advisory (RSA-2026-21) is behind a JavaScript-only community portal that I could not read. Treat the relationship as unconfirmed.

**Fixed versions.** 8.9 P4, 8.8 P5, and 8.7 SP2 P8. Note the three-branch patch: if you are on 8.7 or 8.8 you do not get the fix by moving to 8.9 alone unless you also take the matching patch level.

**What to do.** Patch to the matching fixed level. Because CT-KIP is internet-facing by design, also review whether `ctkip-ws` needs to be reachable from outside your network at all - RSA’s own deployment guidance has historically allowed restricting it to the client provisioning path.

## The pattern

Four products, four classes, one common thread: each is a trust boundary drawn in the wrong place.

-   Docusnap trusted the type names inside a JSON document and trusted a filename prefix to decide whether to decrypt.
-   Solace trusted a length field in a message header.
-   Haivision trusted a constant embedded in its own firmware.
-   RSA trusted a protocol that was designed to accept unauthenticated provisioning requests.

None of these is memory corruption in a browser, none has a KEV deadline, and none will show up on a scanner that matches version strings against a curated list of headline CVEs. They show up in the vendor’s support portal, in a pentest blog, and in the CVE feed on a Friday afternoon in late December.

## Remediation summary

| Product | Action |
| --- | --- |
| Docusnap Server 15 | Upgrade to 15.0.528.26302; rotate stored AD and discovery credentials if the API was exposed |
| Solace Event Broker | Upgrade to 10.8.1.638 / 10.25.0.435 / 10.26.0.9280 / 10.26.11.15216; or disable the web transport service |
| Haivision Streamhub | Upgrade to 4.0.0; restrict management WebSocket access until then |
| RSA Authentication Manager | Apply 8.9 P4, 8.8 P5, or 8.7 SP2 P8; restrict ctkip-ws exposure |

## Sources

-   RedTeam Pentesting, “Oh snap! Unsafe Deserialization and Authentication in Docusnap,” December 8, 2026 - https://blog.redteam-pentesting.de/2026/docusnap-deserialization/
-   Solace, “CVE-2026-146900 - Web Transport Heap Buffer Overflow (Length Calculation)” - https://solace.com/support/cve-2026-146900-web-transport-heap-buffer-overflow-length-calculation/
-   Haivision vulnerability page - https://support.haivision.com/s/vulnerabilities#target-CVE-2026-150062
-   RSA, “RSA-2026-21: Critical Security Update for RSA Authentication Manager” - https://community.rsa.com/s/article/RSA-2026-21-Critical-Security-Update-for-RSA-Authentication-Manager
-   NVD records for CVE-2026-108172, CVE-2026-146900, CVE-2026-150062, CVE-2026-103052
