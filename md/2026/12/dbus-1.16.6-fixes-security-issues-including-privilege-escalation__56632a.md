---
title: dbus 1.16.6 fixes security issues including privilege escalation
source: https://seclists.org/oss-sec/2026/q4/1038
source_host: seclists.org
clip_date: 2026-12-09T04:35:43+08:00
trace_id: e301fea9-efee-476d-a739-c7c77729d7ee
content_hash: 2bd35cf8df673583c22b4191663b84cb314b1aa433298c99913cff281d4cac59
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
notion_page_id: 43075244-d011-8124-b298-eedfa491382d
ioc:
  cves:
    - CVE-2026-143951
    - CVE-2026-143952
    - CVE-2026-94422
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## dbus 1.16.6 fixes security issues including privilege escalation

* * *

*From*: Simon McVittie <smcv () debian org>  
*Date*: Tue, 8 Dec 2026 17:56:42 +0000  

* * *

```
dbus is the reference implementation of D-Bus, a message bus for
communication between applications and system services.

```

Today's dbus 1.16.6 release fixed two security issues described at [https://gitlab.freedesktop.org/dbus/dbus/-/work_items/595](https://gitlab.freedesktop.org/dbus/dbus/-/work_items/595) (root privilege escalation on at least some systems) and [https://gitlab.freedesktop.org/dbus/dbus/-/work_items/596](https://gitlab.freedesktop.org/dbus/dbus/-/work_items/596) (denial of service).

```swift
CVE-2026-143951, dbus#595: privilege escalation via forged replies
==================================================================

If a system service uses libdbus as client library for the D-Bus system
bus and makes a method call, a local attacker can predict the serial
number of its method call and send a forged reply as a unicast signal
message with a `REPLY_SERIAL` header.

This vulnerability is specific to libdbus clients, but it does not depend
on whether the system bus is implemented by `dbus-daemon --system`,
dbus-broker or some other implementation.

System services that use client libraries that are implemented by using
libdbus, such as QtDBus, dbus-python and dbus-glib, should be assumed
to be equally vulnerable.

* Affected versions: < 1.16.6 (all older versions should be assumed vulnerable)
* Fixed versions: >= 1.16.6
* Estimated CVSS score: CVSS:3.1/AV:L/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:H

Impact
------

The impact is service-dependent. In services that use polkit to control
access to security-sensitive functionality, a local attacker can use this
vulnerability to grant access to any method that is protected by polkit,
causing a service-dependent impact that will often be privilege escalation
or a loss of integrity and confidentiality.

Ubuntu's `com.ubuntu.SoftwareProperties` service (`software-properties-common`)
was the example used by the reporter, and in this system service, the
vulnerability can be exploited for a privilege escalation to root by
bypassing polkit authorization. There are probably other services for
which this has a similarly serious impact.

Solution
--------

Fixed in dbus 1.16.6 by commits:

* 331584ed `message: Add a method to get the REPLY_SERIAL only if really a reply`
* af82fe27 `connection: Only method returns and errors can match a pending call`

Related hardening also present in 1.16.6:

* 6cd3ad15 `bus-connection: Only treat method returns and errors as requested replies`
    (resolves a related denial-of-service, dbus#596)
* e0dcffee `message: Expand docs for dbus_message_get_reply_serial()`
* fb051095 `bus-connection: Use the actual message type in a debug message`
* af6ca47e `bus-dispatch: In test code, check message type as well as reply serial`
* 5ea33b20 `bus: Make it more obvious that signals are never requested replies`
* dcc7b1fa `bus-connection: Document bus_connections_check_reply() calling convention`

Automated test coverage (tests will not pass unless both dbus#595 and
dbus#596 are fixed):

* 3ab72903 `test: Add some test coverage for calling a method`
* fe056196 `test: Add test coverage for forging replies using signals`

Mitigations
-----------

System services that make D-Bus method calls via client libraries that
are not based on libdbus, such as GLib's GDBus or libsystemd's sd-bus,
are not believed to be vulnerable to this.

If a sandboxed client process can only access the system bus via an
instance of xdg-dbus-proxy where [CVE-2026-94422][] has been fixed, then it
cannot be used as the attacker.
Older xdg-dbus-proxy releases (before 0.1.9) are not a mitigation unless
CVE-2026-94422 has been patched.

Workarounds
-----------

Place untrusted services and users in a sandbox that does not have
access to the D-Bus system bus, typically `/run/dbus/system_bus_socket`
or `/var/run/dbus/system_bus_socket`.

Or prevent vulnerable system services from being run, for example
by masking their systemd units or making their main executable file
temporarily non-executable.

Timeline
--------

* 2026-12-01: Initial private report
* 2026-12-03: Patches made available to OS vendors
* 2026-12-08: Coordinated disclosure

References
----------

The canonical location for the upstream advisory is
<https://gitlab.freedesktop.org/dbus/dbus/-/work_items/595>.

This vulnerability is related to [CVE-2026-94422][],
which was a sandbox escape for sandboxed client processes whose access to
a D-Bus message bus is mediated by xdg-dbus-proxy,
and [CVE-2026-143952][] (dbus#596),
a denial of service in `dbus-daemon --system`.
All three vulnerabilities involve crafted `METHOD_CALL` or `SIGNAL`
messages with the `REPLY_SERIAL` header that is usually only found in
`METHOD_RETURN` and `ERROR` messages.

[CVE-2026-94422]: https://github.com/flatpak/xdg-dbus-proxy/security/advisories/GHSA-2cgv-pwcq-wvpq
[CVE-2026-143952]: https://gitlab.freedesktop.org/dbus/dbus/-/work_items/596

Acknowledgements
----------------

Reported by Ryosuke Iwahashi, Ikotas Labs.
Fixes developed by Simon McVittie and Philip Withnall.
CVE ID allocated by Red Hat Product Security Support.

CVE-2026-143952, dbus#596: dbus-daemon denial of service via forged replies
===========================================================================

If a system service makes a method call on a D-Bus system bus implemented
by `dbus-daemon --system`, a local attacker can predict the serial number
of its method call and send a forged reply as a unicast signal message with
a `REPLY_SERIAL` header. Even if the system service correctly ignores that
forged reply, the dbus-daemon will behave as though the expected reply
was already received, and therefore will not deliver the legitimate reply.

This vulnerability is specific to `dbus-daemon --system` and is not
believed to affect other implementations such as dbus-broker, but affects
all clients regardless of whether they were implemented using libdbus,
GDBus, sd-bus or some other library.

* Affected versions: < 1.16.6 (all older versions should be assumed vulnerable)
* Fixed versions: >= 1.16.6
* Estimated CVSS score: CVSS:3.1/AV:L/AC:L/PR:L/UI:N/S:U/C:N/I:N/A:H

Impact
------

A local attacker can prevent the success or error reply to D-Bus method
calls from being received, leading to a service-dependent denial of
service (loss of availability). Typically the service would wait for
a reply for an arbitrary time, often 25 seconds, and then report a
timeout error.

Solution
--------

Fixed in dbus 1.16.6 by commits:

* 331584ed `message: Add a method to get the REPLY_SERIAL only if really a reply`
* 6cd3ad15 `bus-connection: Only treat method returns and errors as requested replies`

Note that these overlap with the fixes for the more serious vulnerability
CVE-2026-143951 (dbus#595).

Automated test coverage (tests will not pass unless both dbus#595 and
dbus#596 are fixed):

* 3ab72903 `test: Add some test coverage for calling a method`
* fe056196 `test: Add test coverage for forging replies using signals`

Mitigations
-----------

This vulnerability is specific to `dbus-daemon --system`. Systems that use
a different implementation for the D-Bus system bus, such as dbus-broker,
are believed to be unaffected (unlike the related vulnerability dbus#595).

If a sandboxed client process can only access the system bus via an
instance of xdg-dbus-proxy where [CVE-2026-94422][] has been fixed, then it
cannot be used as the attacker.
Older xdg-dbus-proxy releases (before 0.1.9) are not a mitigation unless
CVE-2026-94422 has been patched.

Workarounds
-----------

Place untrusted services and users in a sandbox that does not have
access to the D-Bus system bus, typically `/run/dbus/system_bus_socket`
or `/var/run/dbus/system_bus_socket`.

Timeline
--------

* 2026-12-01: Discovered by dbus maintainers while investigating dbus#595
* 2026-12-03: Patches made available to OS vendors
* 2026-12-08: Coordinated disclosure

References
----------

The canonical location for the upstream advisory is
<https://gitlab.freedesktop.org/dbus/dbus/-/work_items/596>.

This vulnerability is related to [CVE-2026-94422][],
which was a sandbox escape for sandboxed client processes whose access to
a D-Bus message bus is mediated by xdg-dbus-proxy,
and [CVE-2026-143951][] (dbus#595),
a privilege escalation vulnerability in `libdbus`.
All three vulnerabilities involve crafted `METHOD_CALL` or `SIGNAL`
messages with the `REPLY_SERIAL` header that is usually only found in
`METHOD_RETURN` and `ERROR` messages.

[CVE-2026-94422]: https://github.com/flatpak/xdg-dbus-proxy/security/advisories/GHSA-2cgv-pwcq-wvpq
[CVE-2026-143951]: https://gitlab.freedesktop.org/dbus/dbus/-/work_items/595

Acknowledgements
----------------

Discovered by dbus maintainers while investigating a separate
vulnerability reported by Ryosuke Iwahashi, Ikotas Labs.
Fixes developed by Simon McVittie.
CVE ID allocated by Red Hat Product Security Support.

--
Simon McVittie, Collabora Ltd. / Debian

```
