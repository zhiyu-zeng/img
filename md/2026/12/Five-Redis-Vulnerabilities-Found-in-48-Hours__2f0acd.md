---
title: Five Redis Vulnerabilities Found in 48 Hours
source: https://zeroday.cloud/blog/redis-five-cves-overview
source_host: zeroday.cloud
clip_date: 2026-12-03T10:54:28+08:00
trace_id: 4e591cd9-a657-4d7e-b3e2-46aecd4e3536
content_hash: 96c7c49b7f3cdc366d3ec28a92cd196ca4c157fab5c2c90a02a871910688a39d
status: synced
tags: []
series: null
feed_source: ZeroDay.cloud·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42b75244-d011-817a-bf61-f66e37ff129c
ioc:
  cves:
    - CVE-2026-23479
    - CVE-2026-23631
    - CVE-2026-25243
    - CVE-2026-25588
    - CVE-2026-25589
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

At ZeroDay.Cloud 2025, researchers discovered critical Remote Code Execution vulnerabilities in Redis.

## Executive Summary

During the ZeroDay.Cloud competition, security researchers discovered and disclosed five critical vulnerabilities in Redis — one of the world's most widely deployed databases — all within two days of competition. All five vulnerabilities are critical Remote Code Execution (RCE) bugs, enabling threat actors to take over Redis servers when authenticated.

Redis released patches for all five vulnerabilities and [published an official security advisory](https://redis.io/blog/security-advisory-cve202623479-cve202625243-cve-2026-25588-cve202625589-cve-2026-23631/). Self-managed Redis deployments should upgrade as soon as possible.

This blog provides an overview of each CVE and links to several full technical writeups. These detailed reports examine the underlying root causes, specific techniques, and exploitation vectors discovered during the event.

## CVE Overview

### CVE-2026-23479 | Use-After-Free in Unblock Client Flow

**CVSS: 7.7 (High)** **Discovered by:** Xint Code

When a blocked client is evicted while re-executing a blocked command, Redis fails to handle the error returned by `processCommandAndResetClient`. An authenticated attacker can exploit this to trigger a use-after-free condition, potentially leading to RCE.

[Read the comprehensive technical analysis for CVE-2026-23479.](https://zeroday.cloud/blog/redis-cve-2026-23479-deep-dive)

### CVE-2026-25243 | Invalid Memory Access in RESTORE Command

**CVSS: 7.7 (High)** **Discovered by:** Emil Lerner, Joseph Surin

The Redis RESTORE command does not properly validate serialized values. An authenticated attacker can supply a crafted serialized payload to trigger invalid memory access, potentially enabling arbitrary code execution on the Redis server.

[Read the comprehensive technical analysis for CVE-2026-25243.](https://zeroday.cloud/blog/redis-cve-2026-25243-deep-dive)

### CVE-2026-23631 | Lua Use-After-Free via Master-Replica Synchronization

**CVSS: 6.1 (Medium)** **Discovered by:** Yoni Sherez

An authenticated attacker can exploit the master-replica synchronization mechanism to trigger a use-after-free in the Lua scripting engine. This affects replicas where `replica-read-only` is disabled and could lead to RCE. A workaround is to prevent users from executing Lua scripts or avoid using replicas with `replica-read-only` disabled.

[Read the comprehensive technical analysis for CVE-2026-23631.](https://zeroday.cloud/blog/redis-cve-2026-23631-dark-replica)

### CVE-2026-25588 | Invalid Memory Access in RESTORE via RedisTimeSeries

**CVSS: 7.7 (High)** **Discovered by:** Joseph Surin, John Stephenson, Annie Nie

This vulnerability extends the RESTORE command flaw to deployments using the RedisTimeSeries module. An authenticated attacker can craft a malicious serialized payload to trigger invalid memory access and achieve RCE within the Redis server's execution context.

### CVE-2026-25589 | Invalid Memory Access in RESTORE via RedisBloom

**CVSS: 7.7 (High)** **Discovered by:** Daniel Firer

Similar in nature to CVE-2026-25588, this flaw affects the RESTORE command when used with the RedisBloom module. A specially crafted serialized payload can trigger out-of-bounds reads and writes, potentially leading to RCE.

## Wiz Detection and Mitigation Guidance

Wiz customers can use the pre-built query and advisory in the [Wiz Threat Center](https://app.wiz.io/boards/threat-center/wiz-adv-2026-067) to assess the risk in their environment.

Wiz identifies both internal and publicly exposed Redis instances in your environment affected by these vulnerabilities, and alerts you to instances that have been misconfigured to allow unauthenticated access or use weak or default passwords.

## Patched Versions

Redis patched the bugs on May 5, 2026. The fix was shipped across all five maintained release series.

| Release series | Affected versions | Fixed version |
| --- | --- | --- |
| Redis 7.2.x | 7.2.0 – 7.2.13 | 7.2.14 |
| Redis 7.4.x | 7.4.0 – 7.4.8 | 7.4.9 |
| Redis 8.2.x | 8.2.0 – 8.2.5 | 8.2.6 |
| Redis 8.4.x | 8.4.0 – 8.4.2 | 8.4.3 |
| Redis 8.6.x | 8.6.0 – 8.6.2 | 8.6.3 |

For the full Redis advisory, see [here](https://redis.io/blog/security-advisory-cve202623479-cve202625243-cve-2026-25588-cve202625589-cve-2026-23631/).
