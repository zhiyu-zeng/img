---
title: Apache Pinot 1.6.1 fixes 24 vulnerabilities including code execution and authorization bypasses
source: https://seclists.org/oss-sec/2026/q4/1229
source_host: seclists.org
clip_date: 2026-12-17T15:53:50+08:00
trace_id: dbace538-748d-4ab5-b407-1aeee28cb5ec
content_hash: d31e342da6d0d7140861f09d19aa6d2dbc7c1cf8ebd4482589beec46df48a7b7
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
notion_page_id: 43975244-d011-81e1-ba0a-cb47a795a16e
ioc:
  cves:
    - CVE-2026-136456
    - CVE-2026-136583
    - CVE-2026-138348
    - CVE-2026-138349
    - CVE-2026-138350
    - CVE-2026-138351
    - CVE-2026-138352
    - CVE-2026-138353
    - CVE-2026-140126
    - CVE-2026-140134
    - CVE-2026-140135
    - CVE-2026-140173
    - CVE-2026-140174
    - CVE-2026-140181
    - CVE-2026-140182
    - CVE-2026-140183
    - CVE-2026-140184
    - CVE-2026-140191
    - CVE-2026-144415
    - CVE-2026-145481
    - CVE-2026-145482
    - CVE-2026-148700
    - CVE-2026-148701
    - CVE-2026-149217
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Apache Pinot 1.6.1 fixes 24 vulnerabilities including code execution and authorization bypasses

* * *

*From*: xiangfu () apache org  
*Date*: Thu, 17 Dec 2026 00:35:27 -0600  

* * *

```sql
Apache Pinot 1.6.1, released on December 16, 2026, fixes 24
vulnerabilities. We recommend that users of affected versions upgrade to
1.6.1. The most severe issue can allow code execution on Pinot Servers
using the Protobuf codegen decoder.

Download Apache Pinot 1.6.1
https://pinot.apache.org/download/

Before upgrading

* If you use the Protobuf codegen decoder, set
  pinot.protobuf.codegen.decoder.allowed.jar.locations on each consuming
  Server. Allow only locations writable by trusted operators.
* If you use ZooKeeper-backed Basic Auth, rotate any default administrator
  credentials on Controllers, Brokers and Servers. Upgrading does not
  rotate existing passwords. Set a unique initial password for new stores.
* If you use managed materialized views with authenticated Controllers,
  provision a dedicated publisher and configure its credential on Minions
  before upgrading Controllers.

The version ranges below are inclusive. Each link points to the
individual Apache advisory with deployment conditions, mitigations and
credits.

Critical (1)
------------

CVE-2026-138352  (1.2.0 through 1.6.0)
A user who could configure a realtime table and supply a JAR could run
code on Pinot Servers through the Protobuf codegen decoder. No credentials
were needed where the Controller allowed anonymous table and segment
writes.
https://lists.apache.org/thread/72zkz4xl0lq01wsjvocrvbhto9yfdght

Important (9)
-------------

CVE-2026-136456  (1.0.0 through 1.6.0)
With ZooKeeper-backed Basic Auth, unauthenticated callers could read
protected broker metadata or change logging levels.
https://lists.apache.org/thread/mtnd0bzpq2r2qkfx05n6r78m59r0xgst

CVE-2026-136583  (1.3.0 through 1.6.0)
When time-series queries were enabled, callers could read data outside
their table permissions or applicable row filters.
https://lists.apache.org/thread/44swrbgon7xm75rq54fc72339h0lr2jt

CVE-2026-138348  (1.3.0 through 1.6.0)
A caller able to submit time-series plans to a worker configured to
execute the affected expressions could run code as the Pinot Server
process.
https://lists.apache.org/thread/d9mz03wlh1by1hkx490wm7q0r1foggho

CVE-2026-138349  (0.12.0 through 1.6.0)
With ZooKeeper-backed Basic Auth, a non-administrator with access to
account management could create a Controller administrator account.
https://lists.apache.org/thread/g4lnk2wmkv658crjv61hgjwgflflngk7

CVE-2026-138350  (0.10.0 through 1.6.0)
Schema authors could bypass the setting that disables ingestion Groovy
and run code in the ingestion process.
https://lists.apache.org/thread/d0jmbzrjq4464c1qskp9s7m1xc7kprp0

CVE-2026-138351  (0.11.0 through 1.6.0)
Controllers initializing an empty ZooKeeper Basic Auth store without an
explicit password used a predictable administrator password across
components.
https://lists.apache.org/thread/rltx4vbsdkop7f16zhnoy6x78o490zrf

CVE-2026-140135  (1.4.0 through 1.6.0)
Multi-stage queries on logical tables could expose data from backing
tables the caller lacked permission to read.
https://lists.apache.org/thread/qvq9ms6gd23mm2fb4gqfkq67dyl70z37

CVE-2026-140173  (0.11.0 through 1.6.0)
Segment uploaders could cause the Controller to copy files it could read
into deep storage. Reading a copy required access to the destination.
https://lists.apache.org/thread/4mzw0jffg1ljszktrmgoplzkby9txqw9

CVE-2026-148701  (0.10.0 through 1.6.0)
Direct single-stage gRPC queries to a Server could run Groovy code
despite broker or table restrictions.
https://lists.apache.org/thread/cm3lz411gf61p085w68fgthf6grwldzh

Moderate (14)
-------------

CVE-2026-138353  (0.7.0 through 1.6.0)
Single-stage partitioned subqueries could let a user infer information
from a dimension table they lacked permission to read.
https://lists.apache.org/thread/96hm7g0wpts42ds0r99t097901lw045c

CVE-2026-140126  (1.4.0 through 1.6.0)
Multi-stage lookup joins could expose rows hidden by a dimension table's
row-level policy even when the user could read both tables.
https://lists.apache.org/thread/s27h9dmfzbbgzq4qvs6cr6b891j6y3ws

CVE-2026-140134  (1.6.0)
Users who could create or update a materialized view could access data
derived from source tables they could not read.
https://lists.apache.org/thread/5jxzk3tr7z1n4bcygoxs1jphz16w9dfn

CVE-2026-140174  (1.0.0 through 1.6.0)
With a custom authorization provider, time-window deletion could bypass a
segment deletion denial for users with broader table DELETE permission.
https://lists.apache.org/thread/2hz3wrhcqd02pn6325xjxotg3wtgylx2

CVE-2026-140181  (1.4.0 through 1.6.0)
A user allowed to change a logical table could change its mapping without
the required permissions on the referenced physical tables.
https://lists.apache.org/thread/33xgnc7js0950fbcwgpvxowozv7rool5

CVE-2026-140182  (1.3.0 through 1.6.0)
Broker response-store deletions could affect files outside the configured
directory. Remote reachability through the broker HTTP API has not been
established.
https://lists.apache.org/thread/twdxlrx6bd5f8nmsntxd7hd9q99zjkrf

CVE-2026-140183  (0.5.0 through 1.6.0)
Deeply nested archive paths in segment uploads could occupy Controller
workers and delay other requests.
https://lists.apache.org/thread/o56kf4st83x5chrjv6zdj8md7cp6ht4b

CVE-2026-140184  (1.6.0)
With query rewriting enabled, a managed materialized view uploader could
alter the results of source-table queries rewritten to use that view.
https://lists.apache.org/thread/p3qy3d0d2qtchomfk13vq59zh86sfxg4

CVE-2026-140191  (0.11.0 through 1.6.0)
Segment metadata uploads could reveal the existence or size of files
outside authorized storage locations.
https://lists.apache.org/thread/9t7npf3hsz5b5ly8dlcgrnqh7qgh6w1o

CVE-2026-144415  (0.12.0 through 1.6.0)
Schema validation errors could expose table names, types or compatibility
details before Controller authorization.
https://lists.apache.org/thread/gs75jpm58q2yvxsmo1b5qcq05rnwz0c8

CVE-2026-145481  (1.3.0 through 1.6.0)
Batch segment metadata archive extraction could exhaust Controller
resources and interrupt service.
https://lists.apache.org/thread/gl4shfyxpzo76wvr4nzfjt7dybsyxl5s

CVE-2026-145482  (1.6.0 confirmed)
Stored cursor results could disclose data derived from a LOOKUP dimension
table the caller lacked permission to read.
https://lists.apache.org/thread/vhmc6dddvy44fk92vrf832342z5x7bt1

CVE-2026-148700  (1.4.0 through 1.6.0)
Single-stage queries on logical tables could return rows excluded by
policies on the underlying physical tables.
https://lists.apache.org/thread/7ndzoon8wrqc2k2dytz2h4bhm4ko9gxj

CVE-2026-149217  (1.6.0 confirmed)
With built-in Basic Auth, broker SQL routing debug endpoints could expose
server and segment identifiers without valid credentials or table access.
The status of earlier releases is unknown.
https://lists.apache.org/thread/r9v7tsvtn0yb9omxbt8fjyqdw185vlng

We thank the researchers who reported these issues and helped verify the
fixes. The individual advisories list their contributions.

Xiang Fu
Apache Pinot PMC

```
