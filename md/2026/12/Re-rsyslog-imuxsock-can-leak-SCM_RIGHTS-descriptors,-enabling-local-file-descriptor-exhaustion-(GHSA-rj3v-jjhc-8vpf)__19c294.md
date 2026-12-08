---
title: "Re: rsyslog: imuxsock can leak SCM_RIGHTS descriptors, enabling local file-descriptor exhaustion (GHSA-rj3v-jjhc-8vpf)"
source: https://seclists.org/oss-sec/2026/q4/1040
source_host: seclists.org
clip_date: 2026-12-09T04:36:43+08:00
trace_id: dcaa2d53-8367-4eb4-9bf3-9cad1c6dc0a1
content_hash: 3232ed05309aa3ee0e0090ab0d47dbea64847fd01520917735f282856cc1ea38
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
notion_page_id: 43075244-d011-8154-b32e-ec66d9679def
ioc:
  cves:
    - CVE-2026-146719
    - CVE-2026-146720
  cwes:
    - CWE-775
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Re: rsyslog: imuxsock can leak SCM_RIGHTS descriptors, enabling local file-descriptor exhaustion (GHSA-rj3v-jjhc-8vpf)

* * *

*From*: Rainer Gerhards <rgerhards () adiscon com>  
*Date*: Tue, 8 Dec 2026 10:20:24 -0800  

* * *

```yaml
Hello,

an update on GHSA-rj3v-jjhc-8vpf / CVE-2026-146719 (imuxsock: received
SCM_RIGHTS descriptors are not closed).

The fix, and the patch shared in advance with the distros list on
2026-11-27, is incomplete. A datagram without payload can still carry
SCM_RIGHTS descriptors, and the fixed code skipped ancillary data for
such zero-length datagrams. A local sender can therefore still exhaust
rsyslogd's file descriptors.

Because the first patch may already be part of distribution packages,
the residual issue is tracked separately:

GHSA-vfwf-5gm9-68mv / CVE-2026-146720
https://www.google.com/url?q=https://github.com/rsyslog/rsyslog/security/advisories/GHSA-vfwf-5gm9-68mv&source=gmail&ust=1796840422546000&sa=E

The complete fix consists of two commits, both merged on 2026-12-01 and
included in the 2026-12-02 daily stable and in rsyslog 8.2612.0:

1. imuxsock: close received SCM_RIGHTS descriptors
https://www.google.com/url?q=https://github.com/rsyslog/rsyslog/pull/8149&source=gmail&ust=1796840422546000&sa=E
2. imuxsock: close SCM_RIGHTS descriptors on zero-length datagrams
https://www.google.com/url?q=https://github.com/rsyslog/rsyslog/pull/8150&source=gmail&ust=1796840422546000&sa=E

Distributors who have already applied the first patch should add the
second one; the source part is attached.

Credits for spotting the gap: cubic (AI code review).

Rainer Gerhards
rsyslog project

On Tue, Dec 01, 2026 05:30 PM, rgerhards () adiscon com wrote:

```

> ```swift
> Hello,
> 
> rsyslog has published the following security advisory(ies). The distros
> list was notified in advance.
> 
> Fix: https://github.com/rsyslog/rsyslog/pull/8149
> 
> GHSA-rj3v-jjhc-8vpf: imuxsock can leak SCM_RIGHTS descriptors, enabling
> local file-descriptor exhaustion
> Advisory: https://github.com/rsyslog/rsyslog/security/advisories/GHSA-
> rj3v-jjhc-8vpf
> 
> ## Summary
> 
> On builds where `imuxsock` receives ancillary credentials or timestamps,
> notably Linux builds with `SCM_CREDENTIALS`, it calls `recvmsg()` with a
> control buffer but handles only credential and timestamp control messages.
> 
> A local process able to write to an imuxsock Unix datagram socket can
> attach file descriptors using `SCM_RIGHTS`. The kernel installs the
> delivered descriptors in rsyslogd, but imuxsock does not close them.
> Repeated datagrams can therefore exhaust rsyslogd's file-descriptor limit.
> 
> ## Affected configurations
> 
> - The affected component is `plugins/imuxsock`.
> - The ancillary receive path is present from rsyslog 5.7.1 when the
> relevant credential-processing options are enabled.
> - System-timestamp reception made this path enabled by default on affected
> platforms from rsyslog 5.9.1.
> - The sender must be able to send datagrams to the configured imuxsock
> socket. Sockets created by rsyslog are normally mode `0666`; permissions
> and namespace exposure of externally supplied sockets are
> deployment-specific.
> - Builds without the affected ancillary-data support are not exposed
> through this path.
> 
> ## Technical details
> 
> When credentials or timestamps are requested, imuxsock supplies a control
> buffer to `recvmsg()`. Its ancillary-message loop processes
> `SCM_CREDENTIALS` and `SO_TIMESTAMP`, but does not recognize or release
> descriptors delivered in an `SCM_RIGHTS` message.
> 
> Testing confirmed that eight descriptors attached to one datagram remained
> installed in the receiving process while the log message itself was
> processed normally. The number of datagrams needed for exhaustion depends
> on rsyslogd's current descriptor use and `RLIMIT_NOFILE`.
> 
> No memory corruption is involved.
> 
> ## Impact
> 
> A low-privileged local process can exhaust rsyslogd's file-descriptor
> table. This can prevent rsyslog from opening or reopening output and queue
> files, accepting new connections, or reconnecting network outputs,
> disrupting logging.
> 
> Already-open files, sockets, and connections may continue operating until
> they require a new descriptor. The impact is therefore resource exhaustion
> and logging availability loss, not necessarily an immediate process crash.
> 
> ## Affected versions
> 
> The vulnerable ancillary receive path is present from rsyslog 5.7.1.
> Default timestamp-based exposure on affected platforms begins with rsyslog
> 5.9.1.
> 
> No fixed version has yet been assigned.
> 
> ## Remediation
> 
> The fix closes every descriptor delivered in `SCM_RIGHTS` control messages
> and validates ancillary-message lengths before reading their payloads.
> Truncated ancillary data is handled without trusting incomplete credentials
> or timestamps.
> 
> `MSG_CMSG_CLOEXEC`, where supported, provides defense in depth but does
> not replace closing received descriptors.
> 
> ## Severity
> 
> CVSS:3.1/AV:L/AC:L/PR:L/UI:N/S:U/C:N/I:N/A:H — 5.5 Medium
> 
> CWE-775: Missing Release of File Descriptor or Handle after Effective
> Lifetime.
> 
> ## Credits
> 
> Found by Rainer Gerhards, rsyslog maintainer, during an internal
> AI-assisted review of imuxsock with Claude Code.
> 
> Affected: rsyslog >= 5.7.1
> Fixed in: 2026-12-01 daily stable
> Severity: Medium, CVSS 3.1 5.5 (CVSS:3.1/AV:L/AC:L/PR:L/UI:N/
> S:U/C:N/I:N/A:H)
> Credits: @rgerhards
> 
> Regards,
> the rsyslog security team
> (sent automatically by the rsyslog release system)
> 
> ```

**Attachment: [x2-imuxsock-zerolen-source.patch](https://seclists.org/oss-sec/2026/q4/att-1040/x2-imuxsock-zerolen-source.patch)**  
*Description:*

* * *

### Current thread:

-   [rsyslog: imuxsock can leak SCM_RIGHTS descriptors, enabling local file-descriptor exhaustion (GHSA-rj3v-jjhc-8vpf)](https://seclists.org/oss-sec/2026/q4/959) *rgerhards (Dec 01)*
    -   [Re: rsyslog: imuxsock can leak SCM_RIGHTS descriptors, enabling local file-descriptor exhaustion (GHSA-rj3v-jjhc-8vpf)](https://seclists.org/oss-sec/2026/q4/970) *rgerhards (Dec 01)*
    -   **Re: rsyslog: imuxsock can leak SCM_RIGHTS descriptors, enabling local file-descriptor exhaustion (GHSA-rj3v-jjhc-8vpf)** *Rainer Gerhards (Dec 08)*
