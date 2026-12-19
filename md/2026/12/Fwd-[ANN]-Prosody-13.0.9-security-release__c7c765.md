---
title: "Fwd: [ANN] Prosody 13.0.9 security release"
source: https://seclists.org/oss-sec/2026/q4/1250
source_host: seclists.org
clip_date: 2026-12-19T08:52:54+08:00
trace_id: 82020721-f087-43e8-865c-6f6eacd2fe2d
content_hash: ea32b4d7de058fc0dcfd789ac465defe8421447e5d14f04ecbddb497c23c8c95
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
notion_page_id: 43b75244-d011-817b-8447-dd588d9b8ccb
ioc: null
---

## oss-sec mailing list archives

## Fwd: \[ANN\] Prosody 13.0.9 security release

* * *

*From*: Sam James <sam () gentoo org>  
*Date*: Fri, 18 Dec 2026 23:19:01 +0000  

* * *

```sql
-------------------- Start of forwarded message --------------------
From: Matthew Wild <mwild1 () gmail com>
Date: Fri, 18 Dec 2026 15:45:01 +0000
Subject: [ANN] Prosody 13.0.9 security release
To: prosody-announce () googlegroups com

Hi folks,

We are pleased to announce the release of Prosody 13.0.9.

This is a security release for our stable 13.0 branch. We apologise for
the Friday release, yet again close to upcoming holidays, but as
previously noted, we believe it is more important to make fixes
available as soon as practical these days.

The issues fixed in this release are overall much less severe than in
our previous 13.0.8 release, however we still urge everyone to upgrade as soon
as possible. We have not exhaustively examined every issue to determine
potential impact.

This release includes some fixes for DANE (a DNSSEC-based authentication
method for s2s which is disabled by default). If you have DANE enabled,
this release makes DANE validation stricter, to prevent potential
downgrade attacks. We don’t expect any issues, but theoretically some
previously-reachable servers could become unreachable, e.g. if their
nameservers return errors in response to TLSA record lookups.

A bug was found and fixed in SQL storage, which prevented per-account
MAM configuration from applying. These preferences are candidates for
being deprecated these days - we recommend that if your client supports
MAM configuration, you should always set it to “always”. However if you
have rules stored in the database which were previously inactive due to
this bug, they will begin applying after the upgrade to 13.0.9, and this
could surprise people.

Another change in this release which has the potential for breaking
things is that we now opportunistically bump the default
tls_profile_version to 5.8, so that post-quantum algorithms (PQC) will
be negotiated by default. When we first introduced this option in 13.0.7
we said that the default value would be pinned to 5.7 for the lifetime
of the stable branch (our trunk builds have used version 6.0 as the
default for some time). However, recent speculation suggests that using
PQC may be necessary to avoid conventional but weaker algorithms. TLS
profile version 5.8 supports PQC, but it requires OpenSSL 3.5+ or
Prosody will fail to accept connections. Most systems have OpenSSL 3.5
these days, but some older systems may not. If you are unsure, simply
run prosodyctl check config and it will tell you if your setup is
lacking PQC.

The bump to TLS profile 5.8 also drops DHE support, although practically
all clients and servers should support ECDHE by now.

As noted previously, if you want to always receive the latest TLS
profile and care less about compatibility, you can set
tls_profile_version = "latest". Conversely, if you want to preserve the
behaviour of 13.0.8 and earlier, set tls_profile_version = "5.7" to keep
PQC disabled.

A summary of changes since the previous release:

Security

-   mod_mam: Fix stripping of stanza-id in all outbound copies of a
    stanza
-   DANE: Fail connections if TLSA lookup is bogus or fails
-   MUC: Don’t allow self-registration into members-only MUCs when
    unaffiliated registration enabled
-   mod_external_services: Enforce external_service_access option on
    credential fetch
-   net.resolvers.service: Keep separate state per basic resolution
-   util.stanza: Correctly serialize reserved xml-names namespace
-   util.stanza: Reject 0x14-0x1F control characters in built stanzas
-   util.stanza: Forbid U+FFFE and U+FFFF in character data of
    constructed stanzas
-   mod_user_account_management: Reject empty password change
-   net.http.server: send_file: Close file and abort response on
    failures
-   MUC: Prevent responder modification of original id attribute in
    relayed iqs
-   mod_http_file_share: Strict validation of file size/type, and store
    only the validated forms
-   mod_limits: Bucket IPv6 addresses correctly
-   mod_auth_ldap: Add empty password check for bind mode

Fixes and improvements

-   util.startup: Bump tls_profile_version to 5.8 if OpenSSL supports it
-   net.resolvers.basic: Fix combining A+AAAA records of unequal lengths
-   util.sqlite3: Don’t truncate return list from transactions
-   util.ringbuffer: Fix writing past Lua stack for large ranges
-   mod_smacks: Keep hibernation watchdog when resumption fails (thanks
    isaxmpplady)
-   mod_s2s: Advertise the post-auth stanza size limit in bidi handshake

Minor changes

-   certmanager: Skip and warn about certs that fail to load during
    scanning
-   prosody,-ctl: Add lua-any metadata expressing Lua version preference
-   prosodyctl: Hide plugin installer commands when LuaRocks not
    installed
-   prosodyctl: Show message on attempt to use plugin installer without
    LuaRocks installed
-   prosodyctl: Mark indices for command order
-   util.pubsub: Forbid creation of node with empty name
-   util.prosodyctl.check: Warn if configured TLS profile or OpenSSL
    doesn’t support PQC
-   rostermanager: Fix empty roster version assignment (off-by-one)
-   util.prosodyctl.shell: Fix prosodyctl shell exit code on unexpected
    disconnect
-   util.adminstream: Bypass default 10KB limit
-   util.json: Don’t raise error on unexpected types in __hash/__array
-   util.datamanager: Don’t overwrite files we can’t open when appending
-   MUC: Fix cache logic
-   mod_cron: Add error handler to runner
-   mod_legacyauth: Fix module name
-   mod_component: Fix field name
-   mod_admin_adhoc: Fix shutdown command
-   mod_cloud_notify: Pass triggered watchdog to mod_smacks callback
-   mod_admin_shell: Delay shutdown to allow sending success response to
    admin
-   mod_admin_shell: Fix printing of role names in user:role()
-   mod_admin_shell: Don’t pretty-print stanzas in runners, fixing
    debug:async()
-   MUC: Don’t respond to error stanzas sent to non-occupants (thanks
    Martin)
-   mod_register_limits: Fix compatibility with register_blacklist
    option
-   mod_storage_sql: Fix map_store:set_keys() when removing non-string
    keys
-   mod_storage_sql: Fix map store get() converting false to nil for
    non-string keys
-   mod_storage_sql: Fix returning k/v pairs with ‘false’ values
-   moduleapi: Don’t break in-flight iqs on id conflict
-   mod_presence: Don’t send roster push for outbound subscribed when
    item hasn’t changed
-   mod_storage_sql: Don’t return “” user from users()
-   mod_roster: Purge roster from cache after account deletion
-   mod_s2s: Don’t allow certificate validators to skip s2s_secure_auth
    policy checks

# Download

As usual, download instructions for many platforms can be found on our
download page: https://prosody.im/download

If you have any questions, comments or other issues with this release,
let us know! https://prosody.im/discuss

-- 
You received this message because you are subscribed to the Google Groups "Prosody announcements" group.
To unsubscribe from this group and stop receiving emails from it, send an email to prosody-announce+unsubscribe () 
googlegroups com.
To view this discussion, visit 
https://groups.google.com/d/msgid/prosody-announce/CAJt9-x5GR9JNuRQLvr0emdsj_4NXMuiN1bhY-MQb2%3DfYHRYaFQ%40mail.gmail.com.
-------------------- End of forwarded message --------------------
```

**Attachment: [signature.asc](https://seclists.org/oss-sec/2026/q4/att-1250/signature_asc.bin)**  
*Description:*
