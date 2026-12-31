---
title: "oss-sec: Qt 5.9 to 6.12.1: TLS certificate check can be bypassed for IPv6 addresses"
source: https://seclists.org/oss-sec/2026/q4/1425
source_host: seclists.org
clip_date: 2027-01-01T05:58:03+08:00
trace_id: fe1e7137-0a3f-4b22-8c49-07361c5e0c16
content_hash: 0e9dccab92f1a5b4af12c623374aef416d974ccbb69931f35b6f7778b670a9ac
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
notion_page_id: 44775244-d011-81d7-9845-de359237f262
ioc: null
---

## oss-sec mailing list archives

## Qt 5.9 to 6.12.1: TLS certificate check can be bypassed for IPv6 addresses

* * *

*From*: Mohammed al-Ramadany <me () subjective work>  
*Date*: Thu, 31 Dec 2026 16:01:08 -0000  

* * *

```sql
Hello,

when a Qt program connects to an IPv6 address, somebody on the network
path can pose as the server. Qt 5.9 to 6.12.1 are affected. There is no
fix yet, but a patch is attached.

All they need is a certificate for an IPv6 address of their own, with
that address in the CN. GlobalSign, DigiCert and SSL.com issue such
certificates, one of each is attached. Let's Encrypt does not, it leaves
the CN empty.

The name check of Qt 6.12.1 accepts all three for ::1 and every other
IPv6 address I tried. QUrl::toAce() turns any IPv6 address into an empty
string, so isMatchingHostname() in qsslsocket.cpp finds the two equal.

In a test with my own CA, Nextcloud's nextcloudcmd sent its user name and
password to such a server.

Qt has known since 24 December (INC-12875). There is no CVE number yet.

Found and tested by AI agents working for me.

Regards,
Mohammed
```

**Attachment: [qt_ipv6_certificate_fix.diff](https://seclists.org/oss-sec/2026/q4/att-1425/qt_ipv6_certificate_fix.diff)**  
*Description:*

**Attachment: [globalsign.pem](https://seclists.org/oss-sec/2026/q4/att-1425/globalsign_pem.bin)**  
*Description:*

**Attachment: [digicert.pem](https://seclists.org/oss-sec/2026/q4/att-1425/digicert_pem.bin)**  
*Description:*

**Attachment: [sslcom.pem](https://seclists.org/oss-sec/2026/q4/att-1425/sslcom_pem.bin)**  
*Description:*

* * *

### Current thread:

-   **Qt 5.9 to 6.12.1: TLS certificate check can be bypassed for IPv6 addresses** *Mohammed al-Ramadany (Dec 31)*
