---
title: "Apache ActiveMQ: 17 CVEs"
source: https://seclists.org/oss-sec/2026/q4/1374
source_host: seclists.org
clip_date: 2026-12-29T09:37:37+08:00
trace_id: 2ef86e2c-ef67-4301-856d-0ebad38f6ce3
content_hash: a81adfc70b3e0b6737864a5670d8f4bf1ca808233855bea265082cbfbd35a66e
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
notion_page_id: 44575244-d011-8104-9d80-e9e9f3103b98
ioc:
  cves:
    - CVE-2026-111821
    - CVE-2026-142467
    - CVE-2026-147401
    - CVE-2026-148904
    - CVE-2026-148953
    - CVE-2026-148989
    - CVE-2026-149112
    - CVE-2026-149118
    - CVE-2026-149146
    - CVE-2026-151796
    - CVE-2026-151800
    - CVE-2026-151882
    - CVE-2026-153094
    - CVE-2026-154290
    - CVE-2026-154292
    - CVE-2026-154346
    - CVE-2026-155805
    - CVE-2026-158212
  cwes:
    - CWE-674
    - CWE-863
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Apache ActiveMQ: 17 CVEs

* * *

*From*: Solar Designer <solar () openwall com>  
*Date*: Mon, 28 Dec 2026 20:36:05 +0100  

* * *

```yaml
Hi,

Christopher L. Shannon sent us 17 disclosures in Apache ActiveMQ (and
related subprojects) on December 26.  I felt this was too many to accept
as-is, so I asked for them to be combined into one posting.
Unfortunately, Chris was unavailable to do so.  I ended up taking care
of it myself today, see below.

Alexander


Subject: CVE-2026-142467: Apache ActiveMQ KahaDB, Apache ActiveMQ All,
 Apache ActiveMQ: Remote denial of service via multibyte durable
 subscription identifiers 
Date: Sat, 26 Dec 2026 17:15:44 +0000

Severity: important 

Affected versions:

- Apache ActiveMQ KahaDB before 5.19.13
- Apache ActiveMQ KahaDB 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Improper validation of durable subscription identifiers in the KahaDB persistence store in Apache ActiveMQ Classic 
allows a remote client with permission to create durable topic subscriptions to cause a broker-wide denial of service. 
The broker checks the combined client ID and subscription name by Java string length rather than modified UTF-8 encoded 
byte length. Multibyte identifiers can therefore pass validation while exceeding the persistence format’s 65,535-byte 
limit. Attempting to persist such a subscription triggers an I/O exception that, under the default I/O error-handling 
configuration, shuts down the broker.



This issue affects Apache ActiveMQ KahaDB: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 6.4.1, which fixes the issue.

Credit:

Erik Pearson (Tomitribe) (finder)

References:

https://www.cve.org/CVERecord?id=CVE-2026-111821
https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-142467

---

Subject: CVE-2026-147401: Apache ActiveMQ Client, Apache ActiveMQ OpenWire
 Legacy, Apache ActiveMQ All, Apache ActiveMQ: Unbounded OpenWire Throwable
 Cause-Chain Recursion Before Authentication 
Date: Sat, 26 Dec 2026 17:16:10 +0000

Severity: moderate 

Affected versions:

- Apache ActiveMQ Client before 5.19.13
- Apache ActiveMQ Client 6.0.0 before 6.4.1
- Apache ActiveMQ OpenWire Legacy before 5.19.13
- Apache ActiveMQ OpenWire Legacy 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Apache ActiveMQ's OpenWire decoder does not limit recursion when decoding nested exception causes (CWE-674). A remote 
peer that can connect to an OpenWire endpoint can trigger a StackOverflowError before broker authentication, causing 
the broker to close the offending connection. 



This issue affects Apache ActiveMQ Client: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ OpenWire Legacy: 
before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: 
before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

Mauricio Urizar,  DeepSecurity.pe Research Team (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-147401

---

Subject: CVE-2026-148953: Apache ActiveMQ Client, Apache ActiveMQ All,
 Apache ActiveMQ: Deserialization Allowlist Bypass via Dynamic Proxy
 Interfaces 
Date: Sat, 26 Dec 2026 17:17:31 +0000

Severity: moderate 

Affected versions:

- Apache ActiveMQ Client before 5.19.13
- Apache ActiveMQ Client 6..0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

A deserialization allowlist bypass in the activemq-client component of Apache ActiveMQ Classic allows an attacker able 
to supply a crafted serialized messageto bypass trusted-package restrictions on dynamic proxy interfaces. 
ClassLoadingAwareObjectInputStream.resolveProxyClass() validates only the generated proxy class, without validating 
each declared interface. By combining a non-public interface from a trusted package with an otherwise disallowed public 
interface, an attacker can cause the generated proxy to pass the trusted-package check. When an application 
deserializes the payload through ObjectMessage or ObjectStreamWireFormat, this can introduce proxies implementing 
disallowed interfaces and trigger interface initialization. Impact depends on the interfaces and initialization code 
present on the receiving application's classpath.



This issue affects Apache ActiveMQ Client: before 5.19.13, from 6..0.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 6.4.1, which fixes the issue.

Credit:

MiniMax Cyber (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-148953

---

Subject: CVE-2026-148989: Apache ActiveMQ Client, Apache ActiveMQ Broker,
 Apache ActiveMQ All, Apache ActiveMQ: TLS client authentication bypass
 following an initial handshake failure 
Date: Sat, 26 Dec 2026 17:18:02 +0000

Severity: important 

Affected versions:

- Apache ActiveMQ Client before 5.19.13
- Apache ActiveMQ Client 6.0.0 before 6.4.1
- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Apache ActiveMQ contains a startup-ordering and error-handling flaw in its blocking SSL transport. The transport can 
start processing protocol commands before the initial TLS handshake completes. If the handshake subsequently fails with 
a Java Error, such as an OutOfMemoryError, cleanup may not stop command processing. A remote attacker able to trigger 
this condition could bypass TLS client-certificate authentication on connectors configured with needClientAuth=true, 
potentially accessing or consuming messages subject to the broker’s additional authentication and authorization 
controls.



This issue affects Apache ActiveMQ Client: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ Broker: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 5.19.3, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 
5.19.3, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

ozgun kultekin, wakefield (wakefield.co) (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-148989

---

Subject: CVE-2026-148904: Apache ActiveMQ KahaDB, Apache ActiveMQ All,
 Apache ActiveMQ: KahaDB durable subscription key collisions allow
 unauthorized subscription deletion and message disclosure 
Date: Sat, 26 Dec 2026 17:16:20 +0000

Severity: moderate 

Affected versions:

- Apache ActiveMQ KahaDB before 5.19.13
- Apache ActiveMQ KahaDB 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Apache ActiveMQ’s KahaDB persistence store uses an ambiguous encoding for durable subscription identities. An 
authenticated client authorized to create a durable subscription can cause KahaDB to treat two distinct subscription 
identities as the same. When unsubscribing, the client can delete another client’s durable subscription on a topic for 
which it has no permissions, permanently preventing delivery of messages pending for that subscription. When attaching 
to a durable subscription on a topic it is authorized to read, the client can receive messages pending for another 
client’s durable subscription, even if it is not authorized to use that subscription’s client ID.



This issue affects Apache ActiveMQ KahaDB: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

Mike Gropp (SolaSec) (finder)
maxi from mala fama (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-148904

---

Subject: CVE-2026-149112: Apache ActiveMQ JAAS, Apache ActiveMQ All, Apache
 ActiveMQ: LDAP Authentication Bypass When the User Search Filter Is
 Missing or Empty 
Date: Sat, 26 Dec 2026 17:18:47 +0000

Severity: moderate 

Affected versions:

- Apache ActiveMQ JAAS before 5.19.13
- Apache ActiveMQ JAAS 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Apache ActiveMQ  may accept unauthenticated clients when a broker uses LDAPLoginModule or EncryptableLDAPLoginModule 
with a missing or empty userSearchMatching setting. The login module ignores a failed authentication result and accepts 
the client-supplied username without verifying the client’s LDAP credentials. This can grant access to operations that 
require only an authenticated connection. The bypass does not grant LDAP groups or, by itself, bypass destination ACLs 
that require group membership.



This issue affects Apache ActiveMQ JAAS: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 5.19.13, 
from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

Vulness Security Team (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-149112

---

Subject: CVE-2026-149118: Apache ActiveMQ HTTP, Apache ActiveMQ OSGi,
 Apache ActiveMQ All, Apache ActiveMQ: Unauthenticated remote code
 execution via WebSocket subprotocol handling 
Date: Sat, 26 Dec 2026 17:19:09 +0000

Severity: critical 

Affected versions:

- Apache ActiveMQ HTTP 5.14.0 before 5.19.13
- Apache ActiveMQ HTTP 6.0.0 before 6.4.1
- Apache ActiveMQ OSGi 5.14.0 before 5.19.13
- Apache ActiveMQ OSGi 6.0.0 before 6.4.1
- Apache ActiveMQ All 5.14.0 before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ 5.14.0 before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Apache ActiveMQ does not sufficiently restrict transport-factory selection during WebSocket subprotocol negotiation. A 
remote, unauthenticated attacker with access to an enabled WebSocket (WS or WSS) connector can submit a crafted HTTP 
upgrade request that causes the broker to invoke unintended transport factories and load attacker-controlled broker 
configuration. This may lead to arbitrary code execution with the privileges of the broker process. The vulnerable 
processing occurs before broker authentication and authorization, so those controls do not prevent exploitation. A WS 
or WSS connector must be enabled and reachable to be exploitable; WebSocket transport is disabled by default in the 
standard broker configuration.



This issue affects Apache ActiveMQ HTTP: from 5.14.0 before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ Broker: 
from 5.14.0 before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: from 5.14.0 before 5.19.13, from 6.0.0 before 
6.4.1; Apache ActiveMQ: from 5.14.0 before 5.19.13, from 6.0.0 before 6.4.1.




Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

Kimheng Lim (scarface) (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-149118

---

Subject: CVE-2026-149146: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: Read authorization bypass in wildcard durable topic
 subscriptions 
Date: Sat, 26 Dec 2026 17:19:32 +0000

Severity: important 

Affected versions:

- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Apache ActiveMQ Classic can fail to enforce a topic’s read permissions when attaching a newly created topic to a 
wildcard durable subscription or when reactivating an existing wildcard durable subscription. As a result, an 
authenticated subscriber can receive messages from topics it is not authorized to read.




This issue affects Apache ActiveMQ Broker: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Fix and mitigation: Users are recommended to upgrade to version 5.19.13 or 6.4.1. These releases check the active 
subscriber’s read permissions before attaching its subscription to a newly created topic. To mitigate the reactivation 
case, enable and configure the opt-in WildcardAuthorizationPlugin. Deny wildcard topic subscriptions where they are not 
needed. Where they are required, allow only patterns for which the subscriber’s role is authorized to read every 
matching topic, including topics created later. The plugin is not enabled automatically on upgrade.

Credit:

Dickson Wu (SEAL & CertiK) (finder)
Kailin Liu (finder)
Found by Tomas Pavelka (tomas.pavelka () broadcom com), Broadcom, with Claude Opus 5.5 (Anthropic), a coding agent. 
(finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-149146

---

Subject: CVE-2026-153094: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: Incorrect Write Authorization for Wildcard Destinations 
Date: Sat, 26 Dec 2026 17:22:10 +0000

Severity: important 

Affected versions:

- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Incorrect authorization in Apache ActiveMQ Classic allows an authenticated client with limited write permissions to 
publish messages outside its authorized destination scope. When a client publishes to a wildcard destination, the 
broker’s built-in authorization maps accept a write grant that overlaps the requested pattern without requiring the 
grant to cover the entire pattern. The broker then routes the message using the full pattern, potentially delivering it 
to consumers on queues or topics the client is not authorized to write to.




This issue affects Apache ActiveMQ Broker: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

F1Security Team HLML (@HLMLSAMDO) (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-153094

---

Subject: CVE-2026-154346: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: Write authorization bypass for composite destinations
 with SimpleAuthorizationMap 
Date: Sat, 26 Dec 2026 17:23:21 +0000

Severity: important 

Affected versions:

- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.0.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Incorrect Authorization (CWE-863) in Apache ActiveMQ Classic allows an authenticated user to publish messages to 
destinations they do not have write permission for. This issue affects brokers configured with `SimpleAuthorizationMap` 
backed by a plain `DestinationMap`. When authorizing a publish to a composite destination, the broker can accept a 
write grant for one component without verifying write permission for every component. The standard 
`DefaultAuthorizationMap` is not affected by this issue.



This issue affects Apache ActiveMQ Broker: before 5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.0.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 6.4.1, which fixes the issue.

Credit:

Ugur Celik (ucsurf) (finder)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-154346

---

Subject: CVE-2026-155805: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: A producer can keep writing to a destination after its
 write permission was withdrawn 
Date: Sat, 26 Dec 2026 17:25:48 +0000

Severity: low 

Affected versions:

- Apache ActiveMQ Broker 5.0.0 before 5.19.13
- Apache ActiveMQ Broker 6.0.0 before 6.4.1
- Apache ActiveMQ All 5.0.0 before 5.19.13
- Apache ActiveMQ All 6.0.0 before 6.4.1
- Apache ActiveMQ 5.0.0 before 5.19.13
- Apache ActiveMQ 6.0.0 before 6.4.1

Description:

Incorrect Authorization vulnerability in Apache ActiveMQ Broker.



For a producer that is registered with a destination, the broker keeps the destination of its first message and 
delivers the following messages there, without comparing it with the destination that each message names. The write 
permission is checked for the destination named in the message. A message can therefore be stored in a destination 
other than the one that was authorized.



An authenticated user with a client that builds the OpenWire commands itself can use this to keep writing to a 
destination after the write permission for it has been withdrawn. This works as long as the connection stays open and 
the user may still write to some other destination. The JMS client does not send such messages. The user cannot write 
to a destination for which it never had write permission, and read permissions are not affected.



This issue affects Apache ActiveMQ Broker: from 5.0.0 before 5.19.13, from 6.0.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13, or 6.4.1, which fixes the issue. The broker now delivers each 
message to the destination that it names.

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-155805

---

Subject: CVE-2026-154292: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: Blocking I/O transport does not enforce needClientAuth 
Date: Sat, 26 Dec 2026 17:30:04 +0000

Severity: low 

Affected versions:

- Apache ActiveMQ Broker 6.4.0 before 6.4.1
- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ All 6.4.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ 6.4.0 before 6.4.1
- Apache ActiveMQ before 5.19.13

Description:

Incorrect configuration of blocking transports (ie configured via ssl://, mqtt+ssl://, etc) in ActiveMQ server 
transports in Apache ActiveMQ 6.4.0 and 5.19.12 on all platforms allows connections without client certificate to 
establish connection.

Non-blocking transports (aka "nio" are not impacted)




This issue affects Apache ActiveMQ Broker: from 6.4.0 before 6.4.1, before 5.19.13; Apache ActiveMQ All: from 6.4.0 
before 6.4.1, before 5.19.13; Apache ActiveMQ: from 6.4.0 before 6.4.1, before 5.19.13.




Users are recommended to upgrade to version 6.4.1, or 5.19.13, which fixes this issue.

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-154292

---

Subject: CVE-2026-151800: Apache ActiveMQ, Apache ActiveMQ Broker, Apache
 ActiveMQ All: Authenticated user can resolve other users prepared XA
 transactions 
Date: Sat, 26 Dec 2026 17:32:31 +0000

Severity: low 

Affected versions:

- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.4.0 before 6.4.1
- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.4.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.4.0 before 6.4.1

Description:

Insufficient securing of transient resources in activemq-broker in Apache ActiveMQ on all platforms allows 
authenticated user access other user's prepared transactions when the attacker is also able to obtain the inflight 
transaction ids.






This issue affects Apache ActiveMQ: before 5.19.13, from 6.4.0 before 6.4.1; Apache ActiveMQ Broker: before 5.19.13, 
from 6.4.0 before 6.4.1; Apache ActiveMQ All: before 5.19.13, from 6.4.0 before 6.4.1.



Users are recommended to upgrade to version 5.19.13 or 6.4.1, which fixes the issue.

Credit:

Harsh Banshpal <harshban.air () gmail com> (reporter)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-151800

---

Subject: CVE-2026-158212: Apache ActiveMQ, Apache ActiveMQ Broker, Apache
 ActiveMQ All: ConnectionId takeover kills connections before
 authentication completes 
Date: Sat, 26 Dec 2026 17:30:40 +0000

Severity: low 

Affected versions:

- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.4.0 before 6.4.1
- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.4.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.4.0 before 6.4.1

Description:

Connection take over by connectionId in ActiveMQ Broker in Apache ActiveMQ versions before 6.4.1 and 5.19.13 on all 
allows an to close other client connections values via spoofing connectionIds in connection attempts. Active 
connectionIds must be known to the attacker.




This issue affects Apache ActiveMQ: before 5.19.13, from 6.4.0 before 6.4.1; Apache ActiveMQ Broker: before 5.19.13, 
from 6.4.0 before 6.4.1; Apache ActiveMQ All: before 5.19.13, from 6.4.0 before 6.4.1.






Users are recommended to upgrade to version 6.4.1 or 5.19.13, which fixes this issue.

Credit:

Rin Le <rin () secuwall com> (reporter)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-158212

---

Subject: CVE-2026-151796: Apache ActiveMQ Broker, Apache ActiveMQ, Apache
 ActiveMQ All: ActiveMQ unlimited open transactions may exhaust the heap 
Date: Sat, 26 Dec 2026 17:31:29 +0000

Severity: low 

Affected versions:

- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.4.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.4.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.4.0 before 6.4.1

Description:

Memory exhaustion in activemq-broker in Apache ActiveMQ in versions before 6.4.1 and 5.19.13 on all platforms allows 
authenticated application to exhaust memory resources by opening transactions.




This issue affects Apache ActiveMQ Broker: before 5.19.13, from 6.4.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, 
from 6.4.0 before 6.4.1; Apache ActiveMQ All: before 5.19.13, from 6.4.0 before 6.4.1.






Users are recommended to upgrade to version 6.4.1 or 5.19.13, which fixes this issue by allowing for the configuration 
of broker-wide limits and per-connection limits.

Credit:

hrbjtwf () 126 com (reporter)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-151796

---

Subject: CVE-2026-151882: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: ActiveMQ Local transaction ids are not bound to the
 owning connection 
Date: Sat, 26 Dec 2026 17:36:35 +0000

Severity: moderate 

Affected versions:

- Apache ActiveMQ Broker before 5.19.13
- Apache ActiveMQ Broker 6.4.0 before 6.4.1
- Apache ActiveMQ All before 5.19.13
- Apache ActiveMQ All 6.4.0 before 6.4.1
- Apache ActiveMQ before 5.19.13
- Apache ActiveMQ 6.4.0 before 6.4.1

Description:

Insufficient prevention of cross-user access to resources in activemq-broker in Apache ActiveMQ before 6.4.1 or 5.19.13 
on all platforms allows authenticated client to access another user's local transactions when the ephemeral local 
transaction ids are obtained.






This issue affects Apache ActiveMQ Broker: before 5.19.13, from 6.4.0 before 6.4.1; Apache ActiveMQ All: before 
5.19.13, from 6.4.0 before 6.4.1; Apache ActiveMQ: before 5.19.13, from 6.4.0 before 6.4.1.



Users are recommended to upgrade to version 6.4.1 or 5.19.13, which fixes this issue.

Credit:

Vulness <vulness.ai () gmail com> (reporter)

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-151882

---

Subject: CVE-2026-154290: Apache ActiveMQ Broker, Apache ActiveMQ All,
 Apache ActiveMQ: Connector SSL context switched during adminstrative
 operation 
Date: Sat, 26 Dec 2026 17:40:23 +0000

Severity: important 

Affected versions:

- Apache ActiveMQ Broker 6.4.0 before 6.4.1
- Apache ActiveMQ All 6.4.0 before 6.4.1
- Apache ActiveMQ 6.4.0 before 6.4.1

Description:

A stronger security context may be inadvertently lost in Apache ActiveMQ server in Apache ActiveMQ 6.4.0 on all 
platforms may lead to unintentional dropping of stricter TLS client requirements when a connector is stopped and 
started using an administrative operation via JMX or Jolokia, such as mandatory two-way mtls required and allow lower 
security connections to establish.




Users are recommended to upgrade to version 6.4.1 which fixes this issue.

References:

https://activemq.apache.org/
https://www.cve.org/CVERecord?id=CVE-2026-154290

```
