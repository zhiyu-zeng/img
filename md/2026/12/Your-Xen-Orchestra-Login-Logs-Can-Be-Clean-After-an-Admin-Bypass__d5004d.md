---
title: Your Xen Orchestra Login Logs Can Be Clean After an Admin Bypass
source: https://garrettstimpson.ca/posts/2026/11/27/xen-orchestra-empty-token-auth-bypass-cve-2026-133469/
source_host: garrettstimpson.ca
clip_date: 2026-12-04T20:11:25+08:00
trace_id: 7a36888c-1bfa-49dd-aa40-e7c9115de835
content_hash: d235dfaa6688f0878eecdc241e307c95f4a9b3c226883fdd90416af4e0c97f4d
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
notion_page_id: 42c75244-d011-811c-a57b-cfbe9109e741
ioc:
  cves:
    - CVE-2026-133469
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

If Xen Orchestra is exposed to the internet, stop reading for a minute and remove that exposure.

There is an authentication bypass being actively exploited against Xen Orchestra and Xen Orchestra Appliance. It does not require a stolen password. It does not require a valid token. According to Vates, a successful request may leave **no Xen Orchestra log showing the unauthenticated access**.

That last part is the reason I am writing this.

A lot of people will install the update, look at the application login history, see nothing unusual and move on. That is not enough here. Patching closes the hole. It does not prove nobody used it before you patched.

The issue is [CVE-2026-133469](https://www.cve.org/CVERecord?id=CVE-2026-133469), tracked by Vates as [VSA-2026-062](https://docs.vates.tech/security-advisories/advisories/2026/vates-sa-2026-062/). Vates published the advisory on November 10 and updated it on November 25 with active-exploitation details. CISA added the flaw to its [Known Exploited Vulnerabilities catalog](https://www.cisa.gov/known-exploited-vulnerabilities-catalog?search_api_fulltext=CVE-2026-133469) on November 25.

## What actually failed

The bug begins with a cookie value that is supposed to identify an authentication token.

Xen Orchestra’s REST cookie parser could decode an empty JSON object and pass that object into the token provider. The provider expected a token ID, but it did not first require that value to be a non-empty string.

The database lookup then treated the empty object like an unfiltered query. Instead of finding the token named by the caller, it could return the first unexpired token in the collection. Xen Orchestra would authenticate the request as that token’s owner.

That is a small type-validation mistake with a very large consequence. Vates says an attacker can bypass authentication and act with administrative privilege. From there, compromise of the Xen Orchestra management plane can lead to code execution on managed pools and full takeover of an XCP-ng node as root.

This is not a theoretical severity label. Vates says the vulnerability is being exploited.

## Why this can spread beyond one web interface

Xen Orchestra is not just another dashboard. It exists to control virtualization infrastructure.

An administrator can manage virtual machines, hosts, pools, backups, storage and supporting credentials through it. That means the useful question is not simply, “Was the Xen Orchestra account accessed?” The useful question is, “What could that Xen Orchestra deployment reach?”

Vates warns that configuration exfiltration and credential harvesting cannot be ruled out after compromise. Its rotation guidance includes backup remotes such as NFS, S3, Azure and SMB, along with root credentials, pool secrets, user accounts, one-time-password secrets, proxy credentials and mail-server passwords.

That is the blast radius people may miss. The vulnerable web request is only the entrance. The management relationships behind it are the real prize.

## The missing log is the story

Vates states this plainly in its detection guidance:

> In the case of a successful exploitation, there is no log to detect unauthenticated access.

The vendor recommends looking for the malicious cookie patterns in captured HTTP traffic instead. That helps only if the right network or reverse-proxy records already exist. If TLS terminated directly at Xen Orchestra and nobody captured the traffic, the original request may be gone.

The indicators published by Vates are also campaign-specific. Finding one is meaningful. Failing to find one does not clear a system, because another attacker can use different infrastructure, names and persistence.

So do not turn this into an indicator scavenger hunt where “no match” means “no compromise.” It does not.

## What Vates saw in the known campaign

Vates says the identified actor initially operated from `91.211.251.112:8001` and a Tor onion service. The advisory also lists additional IP addresses for ingress and egress blocking.

On Xen Orchestra, the vendor recommends searching running virtual machines for a VM named `pivot2`.

On XCP-ng hosts, the published checks include:

-   Virtual machines configured with an `hvm_serial: file` parameter.
-   References to `pivot2` in Xensource logs.
-   `/etc/ld.so.preload`.
-   `/etc/cron.d/zz-ustar2` and `/etc/cron.d/zz-ustar`.
-   Files named `/.ustar5` and `/.ustar6`.

Those names and addresses describe the campaign Vates investigated. They are not a complete detection rule for every possible exploitation attempt.

## What to do now

### 1\. Get Xen Orchestra off the public internet

Vates explicitly recommends that Xen Orchestra not be exposed to the internet. Put it on a dedicated management network and require controlled administrative access through a VPN, bastion or equivalent boundary.

Do this even after updating. A virtualization control plane deserves tighter exposure than an ordinary public application.

### 2\. Install a fixed version

Vates lists these fixed releases:

-   Xen Orchestra `6.10.1` on the latest channel.
-   Xen Orchestra `6.9.2` on the stable channel.
-   `xo-server` package `5.213.1` on latest.
-   `xo-server` package `5.211.2` on stable.

Source installations should be updated to a current fixed revision. The merged [Xen Orchestra pull request #10748](https://github.com/vatesfr/xen-orchestra/pull/10748) fixes the underlying mistake by rejecting non-string and empty authentication token IDs before a database lookup is built.

If you run an older version, do not rely on a web-application firewall rule as the permanent repair. Vates cautions that rules matching the known empty-token representation can be bypassed with other formats.

### 3\. Preserve evidence before cleaning

If the service was reachable from an untrusted network, save what you still have before rebooting, reinstalling or rotating everything:

-   Reverse-proxy, load-balancer, WAF and firewall logs.
-   Packet captures or flow records.
-   Xen Orchestra and XCP-ng logs.
-   VM inventory and configuration.
-   Authentication-token and administrator-account information.
-   Recent configuration, backup-target and credential changes.

Preservation matters because the application may not have recorded the bypass itself. Network and host evidence may be all that remains.

### 4\. Hunt beyond the login screen

Check the campaign indicators from the Vates advisory, but also review actions an administrator could perform:

-   Unexpected VM creation, import, start or deletion.
-   New or changed users and tokens.
-   Unfamiliar storage, backup or remote targets.
-   Changed host or pool configuration.
-   Suspicious outbound connections from the appliance, hosts or newly created VMs.
-   Persistence on XCP-ng hosts, not only inside Xen Orchestra.

A clean Xen Orchestra login list cannot answer those questions.

### 5\. Treat confirmed compromise as an infrastructure incident

Vates recommends rotating all passwords and secrets used by Vates VMS when Xen Orchestra has been compromised. That includes credentials outside Xen Orchestra if the platform could read or use them.

For confirmed compromise, the vendor recommends a full reinstallation because cleanup alone cannot guarantee that every backdoor is gone.

That is inconvenient advice, but it is the honest advice. If an attacker obtained administrative control of the system that manages your hypervisors, deleting one suspicious VM is not a trustworthy recovery plan.

## How obscure is this?

The issue is not secret. It has a vendor advisory, a CVE record, a merged fix and a CISA KEV entry. Yet searches for the exact CVE and advisory number turned up almost no independent reporting outside primary records and vulnerability indexes when I checked on November 27.

That coverage gap matters because a KEV entry tells people to patch, while the vendor’s detection section tells them why patching alone may be insufficient.

The vulnerability was fixed before the public active-exploitation update, which is good. But organizations that updated without investigating their earlier exposure may still need to go back and ask whether their management plane was touched.

## The short version

If you operate Xen Orchestra:

1.  Remove public exposure.
2.  Update to a fixed release.
3.  Preserve network and host evidence.
4.  Hunt for the published campaign indicators and suspicious administrator-level actions.
5.  Rotate reachable secrets if compromise is possible.
6.  Reinstall after confirmed compromise, as Vates recommends.

Most importantly, do not use a clean Xen Orchestra login history as proof that this bug was never exploited.

## Sources

-   Vates, [VSA-2026-062: Empty-object login token (CVE-2026-133469)](https://docs.vates.tech/security-advisories/advisories/2026/vates-sa-2026-062/) (published November 10, updated November 25, 2026)
-   CISA, [Known Exploited Vulnerabilities Catalog entry for CVE-2026-133469](https://www.cisa.gov/known-exploited-vulnerabilities-catalog?search_api_fulltext=CVE-2026-133469) (added November 25, 2026)
-   CVE Program, [CVE-2026-133469](https://www.cve.org/CVERecord?id=CVE-2026-133469)
-   Vates, [Xen Orchestra pull request #10748: validate authentication token IDs](https://github.com/vatesfr/xen-orchestra/pull/10748) (merged November 10, 2026)
-   GitHub Security Advisory, [GHSA-2r3w-c2vx-fv5g](https://github.com/vatesfr/xen-orchestra/security/advisories/GHSA-2r3w-c2vx-fv5g)
