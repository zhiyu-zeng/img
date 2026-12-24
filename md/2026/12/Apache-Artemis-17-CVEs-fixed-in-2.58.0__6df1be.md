---
title: "Apache Artemis: 17 CVEs fixed in 2.58.0"
source: https://seclists.org/oss-sec/2026/q4/1311
source_host: seclists.org
clip_date: 2026-12-24T11:17:42+08:00
trace_id: 79b67a9a-024a-4492-acc9-3e29f26dfa69
content_hash: 6ba9d3c98a923ddde731e4c05084b03a85b8f019a10aa65bd414327d626015c6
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
notion_page_id: 44075244-d011-819c-80bf-c9bc8201ddcc
ioc:
  cves:
    - CVE-2026-107367
    - CVE-2026-110722
    - CVE-2026-111599
    - CVE-2026-115500
    - CVE-2026-118033
    - CVE-2026-119698
    - CVE-2026-119815
    - CVE-2026-120748
    - CVE-2026-120750
    - CVE-2026-120751
    - CVE-2026-125305
    - CVE-2026-126038
    - CVE-2026-93392
    - CVE-2026-96397
    - CVE-2026-96811
    - CVE-2026-97153
    - CVE-2026-97684
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Apache Artemis: 17 CVEs fixed in 2.58.0

* * *

*From*: Justin Bertram <jbertram () apache org>  
*Date*: Wed, 23 Dec 2026 20:28:57 -0600  

* * *

```yaml
The Apache Artemis PMC has published 17 security advisories. All of
the issues are fixed in Apache Artemis 2.58.0, and we recommend
upgrading. Most of them also affect the older Apache ActiveMQ Artemis
releases (2.44.0 and earlier), so if you are still on one of those,
please move to Apache Artemis 2.58.0.

Apache Artemis: Unauthenticated OpenWire DoS using unchecked frame
size allocation
CVE-2026-93392 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-93392
An unauthenticated attacker could cause excessive memory allocation by
sending excessive OpenWire frame size encodings before the connection
authentication stage.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.40.0 through 2.44.0

Apache Artemis: MQTT client-ID injection deletes cross-user durable
subscription state
CVE-2026-96397 (MODERATE):
https://www.cve.org/CVERecord?id=CVE-2026-96397
The MQTT client ID was embedded unescaped in an internal filter, so a
low-privilege, authenticated client could use a crafted client ID to
delete another client's durable subscription record, forcing that
client to resubscribe when reconnecting.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.31.0 through 2.44.0

Apache Artemis: Unauthorized MQTT subscription attempt deletes another
user's subscription queue
CVE-2026-96811 (HIGH):
https://www.cve.org/CVERecord?id=CVE-2026-96811
When an authenticated MQTT client without CONSUME permission tried to
subscribe to another client's existing subscription queue, the broker
correctly denied the request but its cleanup then deleted the queue
and all of its messages.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.29.0 through 2.44.0

Apache Artemis: STOMP decoder denial-of-service
CVE-2026-97153 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-97153
An unauthenticated remote attacker could exhaust broker CPU or memory
by sending a STOMP or CONNECT frame that never terminates, or one with
a very large content-length header value that triggers an integer
overflow.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 1.0.0 through 2.44.0

Apache Artemis: Creating a "shared" queue skips the createAddress
permission check
CVE-2026-97684 (MODERATE):
https://www.cve.org/CVERecord?id=CVE-2026-97684
With automatic address creation enabled (the default), the
createAddress permission was not checked when a client created a
shared queue, so a user with only the createDurableQueue or
createNonDurableQueue permission could create a new address or add a
routing type to an existing one.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 1.0.0 through 2.44.0

Apache Artemis: Authenticated OpenWire compressed-message broker denial of
service
CVE-2026-107367 (LOW):
https://www.cve.org/CVERecord?id=CVE-2026-107367
An authenticated attacker could send compressed OpenWire message
bodies that cause excessive memory allocation when inflated.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 1.0.0 through 2.44.0

Apache Artemis: A refused MQTT CONNECT destroys the persistent subscription
state of the named client ID
CVE-2026-110722 (MODERATE):
https://www.cve.org/CVERecord?id=CVE-2026-110722
When an unauthenticated attacker sent an MQTT CONNECT packet with a
known subscriber's client ID and failed authentication, the broker
removed that subscriber's persistent subscription state, forcing it to
resubscribe when reconnecting.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.24.0 through 2.44.0

Apache Artemis: Privilege escalation via cluster channel
CVE-2026-111599 (HIGH):
https://www.cve.org/CVERecord?id=CVE-2026-111599
A low-privilege, authenticated client could escalate its privileges by
using the Core protocol to capture cluster administrative credentials
during the initial cluster connection handshake.
Affected: Apache Artemis 2.54.0 through 2.57.0

Apache Artemis: XPATH selector XXE allows SSRF and local file disclosure
CVE-2026-115500 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-115500
XML external entity references were not properly restricted in XPATH
selectors, allowing server-side request forgery and local file
disclosure.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.28.0 through 2.44.0

Apache Artemis: Large MQTT packets can exhaust broker memory
CVE-2026-118033 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-118033
An unauthenticated MQTT client could cause the broker to buffer up to
256 MB of heap per connection before authentication occurred.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.21.0 through 2.44.0

Apache Artemis: Password field values not redacted when returning some
management operation results
CVE-2026-119698 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-119698
The getAcceptors, getAcceptorsAsJSON, getConnectors and
getConnectorsAsJSON management operations returned password values
unredacted, so an authenticated management user could discover, for
example, the password for a TLS store used by an acceptor or
connector.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 1.4.0 through 2.44.0

Apache Artemis: Authenticated users can bypass Artemis RBAC for
MBeanServer lifecycle operations via direct JMX
CVE-2026-119815 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-119815
An authenticated user with no management permissions could create and
invoke an MLet MBean over a direct JMX connection (not enabled by
default) to load attacker-controlled classes into the broker JVM.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.4.0 through 2.44.0

Apache Artemis: Unbounded allocation from attacker length/count fields
across the wire & property decoders
CVE-2026-120748 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-120748
Length and count values in TypedProperties and Core
SessionContinuationMessage packets were not checked against the
available buffer size, so an authenticated client could crash the
broker with a small malicious message.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 1.0.0 through 2.44.0

Apache Artemis: ReDoS in address/security-settings wildcard matching
CVE-2026-120750 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-120750
An authenticated client with no permissions on a target address could
supply a crafted address name that caused catastrophic backtracking in
the wildcard matcher, resulting in a denial of service.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.4.0 through 2.44.0

Apache Artemis: Authorization cache race allows revoked permission reuse
CVE-2026-120751 (MODERATE):
https://www.cve.org/CVERecord?id=CVE-2026-120751
A race between an authorization check and a concurrent
security-settings change could leave a revoked permission cached as
granted until the cache entry expired.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.16.0 through 2.44.0

Apache Artemis: Denial of service via forged MQTT user-property count
CVE-2026-125305 (IMPORTANT):
https://www.cve.org/CVERecord?id=CVE-2026-125305
An authenticated client with permission to send to an address consumed
by an MQTT 5 subscriber could forge the internal
mqtt.user.property.exists property on a message sent via any supported
protocol, causing the broker to attempt an oversized array allocation
on delivery.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.21.0 through 2.44.0

Apache Artemis: Incomplete handshake-timeout coverage allows
connection exhaustion
CVE-2026-126038 (MODERATE):
https://www.cve.org/CVERecord?id=CVE-2026-126038
No timeout governed HTTP decoding and aggregation, so an
unauthenticated client that sent only the beginning of an HTTP request
could hold the connection open indefinitely.
Affected: Apache Artemis 2.50.0 through 2.57.0, Apache ActiveMQ
Artemis 2.4.0 through 2.44.0


Justin Bertram
on behalf of the Apache Artemis PMC

```
