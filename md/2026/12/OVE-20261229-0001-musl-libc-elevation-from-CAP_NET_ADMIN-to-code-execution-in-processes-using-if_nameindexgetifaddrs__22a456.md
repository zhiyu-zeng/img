---
title: "OVE-20261229-0001: musl libc: elevation from CAP_NET_ADMIN to code execution in processes using if_nameindex/getifaddrs"
source: https://seclists.org/oss-sec/2026/q4/1393
source_host: seclists.org
clip_date: 2026-12-30T08:53:53+08:00
trace_id: 3243d50d-0bdf-408c-ade2-515b230abf01
content_hash: 8a64c483ecb58b038e1d8024e38f4398f1136d22a49ffbf519c6f86525db7165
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
notion_page_id: 44675244-d011-81e7-9176-e64467288ac7
ioc: null
---

## oss-sec mailing list archives

## OVE-20261229-0001: musl libc: elevation from CAP_NET_ADMIN to code execution in processes using if_nameindex/getifaddrs

* * *

*From*: Rich Felker <dalias () libc org>  
*Date*: Tue, 29 Dec 2026 19:28:28 -0500  

* * *

```sql
OVE-20261229-0001: musl libc: elevation from CAP_NET_ADMIN to code
execution in processes using if_nameindex/getifaddrs

Overview:

The netlink backend using to implement if_nameindex and getifaddrs in
musl libc does not validate netlink data structures, assuming they
originate from a trusted source (the kernel). However, Linux allows a
process with CAP_NET_ADMIN capabilities to forge netlink packets to
processes with an open netlink socket.


Impact:

By crafting forged netlink packets, an attacker with the CAP_NET_ADMIN
capability can cause a process which calls if_nameindex or getifaddrs
to clobber memory in a controlled manner, potentially obtaining
control over the flow of execution.

In ordinary usage this is expected only to be an escalation from a
compromised network-configuration process, but the impact may be more
complex in certain containerized setups where network configuration
and in-namespace execution are designed as entirely separate privilege
domains.


Affected versions:

The affected code was introduced in version 1.1.4 and affects all
versions up through 1.2.6.


Mitigation:

Affected users should apply the patch, which rejects netlink packets
from non-kernel sources as well as oversides packets the kernel may
have been manipulated to emit.

Other mitigations through kernel policy may be possible but have not
been researched.





Note on vulnerability IDs:

Since MITRE no longer hsa a non-Google-forms-based CVE request
workflow and since it is not clear which if any CNAs are behaving
responsibly in handling the information required to request a CVE, I
will be using Openwall OVEs instead of CVEs for the forseeable future.

OVEs can be obtained by anyone with the click of a button at
https://www.openwall.com/ove/
```

**Attachment: [0001-netlink-guard-against-non-kernel-source-and-or-overs.patch](https://seclists.org/oss-sec/2026/q4/att-1393/0001-netlink-guard-against-non-kernel-source-and-or-overs.patch)**  
*Description:*
