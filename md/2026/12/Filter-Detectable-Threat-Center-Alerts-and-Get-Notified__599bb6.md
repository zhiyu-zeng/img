---
title: Filter Detectable Threat Center Alerts and Get Notified
source: https://blog.ostorlab.co/threat-center-detection-and-alerts.html
source_host: blog.ostorlab.co
clip_date: 2026-12-17T02:07:42+08:00
trace_id: d1fe3b39-ba84-4080-b404-9d7b7d6bb28b
content_hash: 29accab7caedf94fbdf682d918c30ccd08275e35f752a216725a9b883dc7c654
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43875244-d011-81de-8052-fe46e0b202c4
ioc:
  cves:
    - CVE-2024-4577
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/94521789f1807ca7.png)

The **Detection Available** filter and automatic **Threat Center** alert notifications help security teams act on newly disclosed CVEs in Ostorlab. Turn on **Detection Available** to list advisories Ostorlab can test today with **Special CVE Scan**. When a new advisory matches technologies fingerprinted on your assets, Ostorlab delivers an in-app warning and a localised email.

[Watch the Threat Center Detection Available walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-9/threat-center-detection-available.mp4).

Threat Center Detection Available filtering and Special CVE Scan verification in 24 seconds: filter detectable advisories, pick a CVE, and review Scanned CVEs and Vulnerabilities. Demonstration data.

## Why does manual CVE feed triage delay vulnerability verification?

When a critical CVE advisory drops, vulnerability management and SOC teams must check whether their inventory runs the affected software. An unfiltered advisory feed and passive fingerprint matching slow that response for three mechanical reasons:

-   **Manual visits delay awareness:** Teams learned that an advisory matched their inventory when someone opened the **Threat Center** and toggled **Affecting My Assets**.
-   **Mixed advisories slow triage:** Detectable advisories sat mixed with informational entries whose **Scan** button was disabled (`No detection is available for this alert yet.`).
-   **Passive banners cannot confirm exposure:** Fingerprints identify candidate hosts, yet engineers still need an active check or version review to verify whether a patch mitigates the flaw.

To inspect detectable advisories on your inventory today, [filter detectable advisories in the Threat Center](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=threat-center-detection-and-alerts-launch) or [read the Special CVE Scan guide](https://docs.ostorlab.co/tutorials/cve_scan.html?utm_source=blog&utm_medium=article&utm_campaign=threat-center-detection-and-alerts-launch).

## What do the Detection Available filter and Threat Center alert notifications do?

The **Detection Available** filter and automatic **Threat Center** alert notifications pair proactive exposure alerts with server-side filtering in the **Threat Intelligence Center**. Teams get notified when a new advisory matches their fingerprinted inventory, then filter the feed to CVEs ready for **[Special CVE Scan](https://blog.ostorlab.co/special-cve-scan.html?utm_source=blog&utm_medium=article&utm_campaign=threat-center-detection-and-alerts-launch)**.

The table below summarises how the toolbar switches and notifications work together:

| Capability | Where it appears | What it delivers |
| --- | --- | --- |
| **Detection Available** | **Threat Intelligence Center** toolbar (`/o/<org>/threat` and widget) | Filters the feed on the server to CVEs with an active Ostorlab detection. |
| **Affecting My Assets** + **Detection Available** | **Threat Intelligence Center** toolbar (both switches on) | Lists advisories matching fingerprinted assets in your allowed scope that can be scanned today. |
| **Threat Center** alert notifications | Top-bar **Notifications** bell and system email | Sends an in-app warning and an email in **English, French, Spanish, Japanese, or Simplified Chinese**. |

## How do Detection Available filtering and Threat Center alert notifications work?

Publishing a new **Threat Center** alert queues a background correlation job across fingerprinted assets. In the toolbar, **Detection Available** filters the advisory query before the **Affecting My Assets** match and pagination run.

flowchart TB A\["New Threat Center advisory published in Ostorlab"\] --> B\["Background job correlates technology fingerprints across five inventory asset types"\] B --> C\["Affected organisations receive in-app warnings and five-language notification emails"\] C --> D\["Team opens Threat Center and enables Affecting My Assets and Detection Available"\] D --> E\["Launch Special CVE Scan from Scan Impacted Assets or Scan in the top bar"\] classDef brand fill:#0b2b36,stroke:#438cb2,color:#ffffff,stroke-width:1px; class A,B,C,D,E brand;

Five mechanisms govern filtering and notifications:

-   **Server-side filter and intersection:** **Detection Available** filters advisories on the server to CVEs with an active Ostorlab detection before evaluating **Affecting My Assets** and pagination.
-   **Background job on publication:** Publishing a new **Threat Center** alert queues a notification job after database commit without blocking alert creation.
-   **Five fingerprinted asset types:** Correlation compares advisory technology names case-insensitively against fingerprints on internal and acquisition **domains, IPv4 addresses, IPv6 addresses, Android applications, and iOS applications**.
-   **In-app warnings and five-language emails:** Eligible members receive an in-app warning (`New threat affecting your assets: <alert title>`) plus an email in **English, French, Spanish, Japanese, or Simplified Chinese**.
-   **Independent email controls:** Members can turn off emails under **Account > Account Security > Settings** via **Email Notifications** while keeping in-app **Notifications** active. Emails also require organisation notifications to be enabled.

## How do you filter detectable Threat Center alerts and verify affected assets?

Move from a **Threat Center** notification or feed filter to an active **Special CVE Scan** in five steps:

1.  **Open the notification or Threat Center.** Click the warning in **Notifications** (or **View Alert** in the email), or open **Threat Center** under **Command & Telemetry** (the **Threat Intelligence Center** page).
2.  **Turn on Detection Available.** Switch on **Detection Available** next to **Affecting My Assets** in **Threat Intelligence Center** (Figure 1). Enable both switches to intersect them.
3.  **Launch verification from the card.** On a matched advisory with **Scan** enabled (such as `CVE-2024-4577` in Figure 2), click **Scan**. Select domains or IPs in **Scan Impacted Assets** and click **Scan**.
4.  **Or start from Scan in the top bar.** Click **Scan**, pick **Web App**, **Web API**, **Network**, or **Attack Surface**, and choose **Special CVE Scan**. Tick CVEs in **Select the CVEs** (`Threat Center CVEs`) and click **Start scan**.
5.  **Inspect scope and findings.** Open the finished run from **Scans** to review **Scanned CVEs** and confirmed findings under **Vulnerabilities** (Figure 3).

![Threat Intelligence Center toolbar with Detection Available turned on next to Affecting My Assets](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/128613e6c69e5deb.jpg "Figure 1: Turning on Detection Available next to Affecting My Assets in the Threat Intelligence Center toolbar. Demonstration data.")

Figure 1: Turning on Detection Available next to Affecting My Assets in the Threat Intelligence Center toolbar. Demonstration data.

![Threat Center alert card for CVE-2024-4577 with Scan Impacted Assets listing vulnbank.org](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6b25a1bb70433f91.png "Figure 2: Clicking Scan on a detectable Threat Center alert opens Scan Impacted Assets for matched inventory assets. Demonstration data.")

Figure 2: Clicking Scan on a detectable Threat Center alert opens Scan Impacted Assets for matched inventory assets. Demonstration data.

![Completed Web Special CVE Scan showing Scanned CVEs chips and a Critical finding under Vulnerabilities](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/599fe24c7c07048d.png "Figure 3: Reviewing Scanned CVEs and reported Vulnerabilities on a completed Web Special CVE Scan. Demonstration data.")

Figure 3: Reviewing Scanned CVEs and reported Vulnerabilities on a completed Web Special CVE Scan. Demonstration data.

## What do Threat Center filter states and Special CVE Scan results mean?

Empty states and button tooltips in the **Threat Intelligence Center** distinguish missing inventory matches from unavailable detections:

| UI state in Threat Intelligence Center | What it indicates | Next action |
| --- | --- | --- |
| `No alerts with an available detection` | **Detection Available** is on and no advisory in the current query has an active detection. | Adjust the search or click **Clear Filter**. |
| `No alerts affecting your assets` | **Affecting My Assets** is on and no advisory matches allowed owners. | Scan assets for fingerprints, or click **Clear Filter**. |
| `No alerts affecting your assets with an available detection` | Both switches are on and no matched advisory has a detection. | Turn off **Detection Available** to view informational matches. |
| Disabled **Scan** (`No detection is available for this alert yet.`) | The advisory lacks a CVE ID or an active detection. | Review affected versions and mitigations manually. |

On a completed **Special CVE Scan**, the overview separates requested scope from confirmed findings:

| Section on the scan page | What it shows | How to interpret it |
| --- | --- | --- |
| **Scanned CVEs** | Count badge and chips linking to selected **Threat Center** advisories | Saved before dispatch to record requested scope, not per-target execution. |
| **Vulnerabilities** | Assets where a selected CVE detection matched, with evidence and fix | Open each finding to inspect evidence and apply the fix. |

-   **No matching finding:** No finding was reported for that CVE. Check scan completion, errors, reachability, and detection applicability before concluding an asset is unaffected.
-   **Mobile applications:** Mobile applications have no **Special CVE Scan** profile. Selecting one in **Scan Impacted Assets** starts a full mobile scan.

## What plans, asset scope, and delivery limits apply to Detection Available and Threat Center notifications?

**Detection Available** and **Threat Center** alert notifications need no add-on, no AI provider, and no scan credits on any active plan. Running a **Special CVE Scan** uses your **Full Web Scan**, **Full Network Scan**, or attack surface plan, and correlation checks five fingerprinted asset types in active organisations. The limits below govern what is matched, notified, and scanned:

-   **Special CVE Scan plans:** **Web Special CVE Scan** and **Network Special CVE Scan** use **Full Web Scan** and **Full Network Scan** slots (one per asset). **Attack Surface Special CVE Scan** uses an attack surface plan, with zero scan credits.
-   **Matched and excluded assets:** Correlation checks internal and acquisition **domains, IPv4 addresses, IPv6 addresses, Android applications, and iOS applications** in active organisations. `third_party_service` and `rejected` owners, archived organisations, HarmonyOS apps, repositories, and generic nodes are excluded.
-   **Technology match versus proof:** Matching compares fingerprint names case-insensitively and signals potential exposure. Verify exposure with a **Special CVE Scan** or version review.
-   **One-time notification on publication:** Notifications queue once when Ostorlab publishes a new alert, with or without a detection. Editing an alert or fingerprinting an asset later sends no retroactive alert; check **Affecting My Assets**.
-   **Channels and roles:** Alerts deliver in-app and by email (not Slack or webhooks) to `admin`, `user`, and `reader` members (`attack_surface_auditor` excluded) regardless of Owner-Based RBAC scope. **Affecting My Assets** filters to allowed owners. Emails also require organisation notifications to be enabled.
-   **Language fallback and anchors:** Emails fall back to English alert text while translation runs. Links use the English anchor, scrolling to the card in English and opening the top of the **Threat Center** in translated interfaces.
-   **Special CVE Scan boundaries:** URLs and IPs cannot mix in one web or network scan. **Special CVE Scan** runs cannot be rescanned from the scan page or scheduled.

## How do you start filtering detectable advisories in the Threat Center?

Sign in and [open the Threat Center to turn on Detection Available](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=threat-center-detection-and-alerts-launch), then check **Account > Account Security > Settings** to confirm **Email Notifications** matches your preference.

For targeted verification steps across web, network, and attack surface assets, [read the Special CVE Scan guide](https://docs.ostorlab.co/tutorials/cve_scan.html?utm_source=blog&utm_medium=article&utm_campaign=threat-center-detection-and-alerts-launch) and [read the Special CVE Scan launch post](https://blog.ostorlab.co/special-cve-scan.html?utm_source=blog&utm_medium=article&utm_campaign=threat-center-detection-and-alerts-launch). To see all fourteen updates from the same release window, [read the Early December 2026 changelog](https://blog.ostorlab.co/changelog-2026-12-09-december.html).

## Frequently asked questions

### Does a Threat Center alert notification mean my asset is confirmed vulnerable?

No. A **Threat Center** alert notification signals a technology-name match on an inventory asset rather than confirmed exploitability:

-   Correlation compares advisory technology names case-insensitively against fingerprints on internal and acquisition assets.
-   Run a **Special CVE Scan** (when **Detection Available** lists the advisory) or check the deployed version to confirm exposure.

### Do I receive a notification if Ostorlab adds a CVE detection to an older advisory?

No. **Threat Center** alert notifications run once when Ostorlab publishes a new advisory:

-   New advisories trigger notifications at publication whether or not an active detection is attached.
-   Adding a detection later or fingerprinting an asset later sends no retroactive email; check **Affecting My Assets** and **Detection Available**.

### Can I turn off Threat Center emails while keeping in-app notifications?

Yes. Turning off email for your account leaves in-app **Notifications** active.

-   Open **Account > Account Security > Settings** and turn **Email Notifications** off for your account. Email delivery requires both organisation notifications and your **Email Notifications** setting to be on.
-   In-app warnings still appear in **Notifications** for `admin`, `user`, and `reader` members when a new advisory matches organisation assets.

### Which asset types and languages do Threat Center alert notifications support?

**Threat Center** alert notifications correlate five fingerprinted asset types and deliver localised emails in five languages:

-   Matched assets cover internal and acquisition **domains, IPv4 addresses, IPv6 addresses, Android applications, and iOS applications**.
-   Emails render in **English, French, Spanish, Japanese, and Simplified Chinese**, falling back to English while translation runs.
