---
title: The Supermarket Controller With a Critical Bug and No Patch Yet
source: https://garrettstimpson.ca/posts/2026/11/26/danfoss-ak-sm-800a-cve-2026-129713/
source_host: garrettstimpson.ca
clip_date: 2026-11-30T02:28:28+08:00
trace_id: 0d7e0d78-0c03-4fef-9eaa-f38a54d66185
content_hash: 1cccfdcae6292928f00de7c38d8c4f1eca70da45276908ecfb765c2d7385d7b8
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
notion_page_id: 42775244-d011-81b6-82a6-f3d24bb0ed3a
ioc:
  cves:
    - CVE-2026-129713
    - CVE-2026-135736
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

A supermarket can lose more than groceries when refrigeration fails. The controller behind the cold cases also touches alarms, energy use and the systems staff rely on to keep food safe.

On November 24, 2026, CISA disclosed [CVE-2026-129713](https://www.cisa.gov/news-events/ics-advisories/icsa-26-328-03), a critical flaw in the web interface of the **Danfoss AK-SM 8xxA Series**. It affects software **5.4.0 and earlier**, requires no login, and carries a CVSS 3.1 score of **9.8**.

The part that deserves more attention is not just the score. CISA says the vulnerability will be fixed in an **upcoming 5.5.x release**. In other words, the public advisory arrived while operators still needed compensating controls.

## Why almost nobody noticed

A search for the CVE and advisory number produced essentially no independent reporting when I checked. The disclosure landed as an industrial-control advisory, not a familiar Windows or browser alert. That makes it easy to file under specialized infrastructure and move on.

But Danfoss describes the AK-SM 800A as the key system manager in its intelligent ADAP-KOOL refrigeration system for food retail. This is operational technology sitting in ordinary commercial buildings. The vulnerable interface is HTTPS, the attack needs no account, and the vendor’s own guidance warns operators not to expose these devices directly to the internet.

That combination matters more than the category label.

## What the flaw actually allows

CISA describes a **stack-based buffer overflow in an unauthenticated CGI handler**. A remote attacker can send a specially crafted HTTP or HTTPS POST request that causes memory corruption and restarts the web server. CISA says arbitrary code execution with the web server’s privileges is hypothetically possible.

The wording matters. This is confirmed unauthenticated memory corruption with a confirmed availability impact. It is not a public demonstration of reliable remote code execution. CISA says it has received no reports of exploitation targeting this vulnerability.

There is also no safe reason for defenders to send a malicious request to a production refrigeration controller. Inventory and isolation are the immediate jobs.

## The missed problem: disclosure arrived before the fix

Danfoss and CISA did not tell operators to install 5.5.x immediately. They said the vulnerability **will be addressed** in that future branch. Danfoss also plans to remove the option to disable Strict Mode in future releases.

That reveals a second issue. Software 4.0.x and later defaults to Strict Mode, according to Danfoss, but a supervisor can switch the unit back to the weaker Backward Compatible mode. A secure default is useful only while it remains enabled.

Strict Mode should not be treated as proof that a vulnerable unit is patched. CISA lists all AK-SM 8xxA software through 5.4.0 as affected and recommends Strict Mode as a temporary mitigation.

## A safe way to find the units that need attention first

I wrote a small [offline AK-SM 800A fleet triage tool](https://github.com/gary23w/garrettstimpson.ca/blob/main/tools/ak-sm-800a-fleet-triage.py). It does not scan, fingerprint or connect to a controller. It reads a CSV exported from an asset inventory and sorts units using six facts operators should already know:

-   controller name
-   software version
-   management address
-   whether it is internet-exposed
-   whether Strict Mode is enabled
-   whether remote access is VPN-only

Create a CSV like this:

```
name,version,address,internet_exposed,strict_mode,vpn_only
store-014,5.4.0,10.20.14.8,no,yes,yes
store-027,5.3.1,203.0.113.27,yes,no,no
store-unknown,,10.20.44.8,,,
```

Then run:

```bash
python tools/ak-sm-800a-fleet-triage.py inventory.csv -o prioritized.csv
```

The script puts affected, exposed and weakly configured entries first. It also flags missing information instead of silently treating unknown fields as safe. It is a prioritization aid, not a vulnerability scanner and not a replacement for vendor guidance.

## What operators should do now

1.  **Remove direct internet exposure.** CISA and Danfoss both say these controllers should not have public IP addresses or direct internet access.
2.  **Put remote access behind a secure VPN.** Restrict the management interface to authorized administrators and a protected management network.
3.  **Confirm Strict Mode is enabled.** Danfoss recommends Strict Mode. Do not leave the controller in Backward Compatible mode.
4.  **Use strong, unique credentials.** The vulnerability does not require authentication, but credentials still protect the rest of the management surface.
5.  **Inventory every software version.** Treat 5.4.0 and earlier as affected. Record unknown versions as urgent verification work.
6.  **Monitor for the 5.5.x release.** Install the corrected release after Danfoss publishes it and after the organization’s normal operational testing.
7.  **Watch the web tier.** Unexpected web server restarts, unusual POST requests and access from outside approved management networks deserve investigation.

Do not run crash tests against a live store controller. Refrigeration is a physical process, and availability testing can create real operational consequences.

## The bigger lesson

Security teams often organize work by industry. Retail systems go to one team. Building controls go to another. Industrial advisories go into a separate feed. The AK-SM 800A sits in the gap between all three.

The useful response is not another copy of a 9.8 score. It is identifying the window where a critical advisory exists but its promised patch does not, then giving operators a safe way to prioritize compensating controls.

If a controller protects perishable food, its web interface is not just another webpage.

## Keep reading

-   [The Water Utility Software That Shipped a Map of Its Own Customers](https://garrettstimpson.ca/posts/2026/11/23/dorsett-infoscan-water-scada-vulnerabilities/)
-   [The FFmpeg Deband Bug That Can Turn a Live Control Port Into Heap Corruption](https://garrettstimpson.ca/posts/2026/11/24/ffmpeg-deband-cve-2026-135736-zmq/)
-   [Someone in the Next Lane Could Touch Your Trailer Brakes](https://garrettstimpson.ca/posts/2026/11/22/elecbrakes-trailer-brake-controller-bluetooth-flaw/)
