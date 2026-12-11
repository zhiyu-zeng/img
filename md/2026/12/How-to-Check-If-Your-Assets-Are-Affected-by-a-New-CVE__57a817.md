---
title: How to Check If Your Assets Are Affected by a New CVE
source: https://blog.ostorlab.co/check-if-assets-affected-by-new-cve.html
source_host: blog.ostorlab.co
clip_date: 2026-12-12T00:49:15+08:00
trace_id: 6807c5b8-95ed-4549-9a3f-f7df8496b3db
content_hash: 11aa2e8bdbdfa08139db5f641106a2de50107be713519fcb7d9fa2bd3e5779d3
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43375244-d011-813d-8800-c6a268d8b3a2
ioc:
  cves:
    - CVE-2023-4966
    - CVE-2024-21762
    - CVE-2024-27198
    - CVE-2024-4577
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6507cd1e6d1b3fcc.png)

To check whether internet-exposed assets are affected by a new CVE, pick an advisory with an active detection in the Ostorlab **Threat Center** and run a **Special CVE Scan**. Ostorlab executes the detections for the selected CVEs against your URLs, APIs, IP ranges, or discovered attack surface and reports findings under **Vulnerabilities**.

[Watch the video](https://blog.ostorlab.co/static/videos/2026-11-30_special_cve_scan/special_cve_scan_launch.mp4).

Targeted CVE verification from setup to result: pick Web Special CVE Scan, select detectable Threat Center CVEs, start the scan, and read Vulnerabilities and Scanned CVEs. The 48-second demo tests CVE-2023-4966 and CVE-2024-21762 on www.montaurel.example and reports CVE-2023-4966.

## Why is checking exposed assets for a newly disclosed CVE hard?

When a high-severity CVE lands in an advisory feed, vulnerability management and SOC engineers receive one urgent question: which of our internet-facing endpoints, APIs, or network ranges are vulnerable? Answering that question accurately runs into three operational bottlenecks:

-   **Full scans test unrelated vulnerability classes:** A **Full Web Scan** or **Full Network Scan** crawls pages, enumerates services, and runs broad injection and configuration suites before finishing.
-   **Version banners miss patches and backports:** Passive header or fingerprint matching flags hosts by version string without testing whether the vulnerability appears in the live service response.
-   **Manual target lists miss discovered hosts:** Checking known production domains leaves out subdomains, API endpoints, and IP addresses tracked in external attack surface discovery.

To test live targets for specific advisories today, [filter detectable advisories in the Threat Center](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=special-cve-scan-launch) or [read the Special CVE Scan guide](https://docs.ostorlab.co/tutorials/cve_scan.html?utm_source=blog&utm_medium=article&utm_campaign=special-cve-scan-launch).

## Which scan profile checks web apps, APIs, networks, or an attack surface for one CVE?

**[Special CVE Scan](https://blog.ostorlab.co/special-cve-scan.html?utm_source=blog&utm_medium=article&utm_campaign=special-cve-scan-launch)** is a family of three targeted profiles paired with a direct **Scan** action on **Threat Center** advisories. Instead of crawling an application or running unrelated checks, each profile dispatches Ostorlab's active detections for the Threat Center CVEs you choose.

The table below maps each external asset scope to its **Special CVE Scan** profile:

| Scan profile | External assets covered | How targets are supplied | When to choose it |
| --- | --- | --- | --- |
| **Web Special CVE Scan** | Web applications and web APIs | Enter URLs or domains | Verify specific web endpoints or API hosts |
| **Network Special CVE Scan** | Network hosts and perimeter ranges | Enter IPv4/IPv6 addresses or CIDR ranges | Verify gateway IPs, firewalls, or subnets |
| **Attack Surface Special CVE Scan** | Discovered domains, links, API schemas, and IPs | Streamed from your discovered inventory | Check discovered external assets without typing targets |

## How does targeted CVE verification work from advisory to finding?

Targeted CVE verification connects **Threat Center** advisories that carry an active detection to a **Special CVE Scan** profile. The scan overview then records requested scope under **Scanned CVEs** and findings under **Vulnerabilities**.

flowchart TB A\["Threat Center advisory with active detection"\] --> B\["Choose Web, Network, or Attack Surface Special CVE Scan"\] B --> C\["Dispatch active detections for the selected CVEs"\] C --> D\["Inspect Scanned CVEs and reported Vulnerabilities"\] classDef brand fill:#0b2b36,stroke:#438cb2,color:#ffffff,stroke-width:1px; class A,B,C,D brand;

Three rules govern what the scan runs and what it skips:

-   **Detection gating in the Threat Center:** Turn on **Detection Available** alongside **Affecting My Assets** in the **Threat Center** to list advisories that match your inventory and have an active detection.
-   **Disabled alerts without a check:** Advisories without a CVE ID or active detection disable **Scan** (*No detection is available for this alert yet.*). They are also omitted from **Select the CVEs**.
-   **Batch verification without web crawling:** One scan accepts multiple targets and multiple detectable CVEs, skipping application crawling and unrelated checks from a **Full Web Scan** or **Full Network Scan**.

## How do you verify a real Threat Center CVE step by step?

You can verify `CVE-2024-4577` (PHP-CGI Argument Injection on Windows) and `CVE-2024-27198` (TeamCity Authentication Bypass) from the **Threat Center**, on chosen endpoints, or across your discovered attack surface.

### Step 1: Check matched assets directly from the Threat Center alert

Starting from a **Threat Center** advisory removes manual target entry when Ostorlab has correlated the product with your inventory:

1.  Open **Threat Center** in the navigation menu and turn on **Affecting My Assets** and **Detection Available**.
2.  Locate the advisory (for example, `CVE-2024-4577`) and click **Scan** on the alert card to open **Scan Impacted Assets**.
3.  Tick the matched domains or IP addresses (such as `vulnbank.org`) and click **Scan**.

![Threat Center alert card for CVE-2024-4577 with the Scan Impacted Assets dialog listing vulnbank.org](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6b25a1bb70433f91.png "Figure 1: Starting a targeted check for CVE-2024-4577 from Scan Impacted Assets. Demonstration data.")

Figure 1: Starting a targeted check for CVE-2024-4577 from Scan Impacted Assets. Demonstration data.

Ostorlab creates one **Web Special CVE Scan** titled `Verify CVE-2024-4577` for selected domains and one **Network Special CVE Scan** titled `Verify CVE-2024-4577` for selected IP addresses. Selecting a mobile application in **Scan Impacted Assets** starts a full mobile scan because mobile applications have no **Special CVE Scan** profile.

### Step 2: Test specific URLs, APIs, or IP ranges in one run

Use **Scan** in the top bar to supply explicit endpoints or verify several advisories together, such as testing `vulnbank.org` and `ci.vulnbank.org` for `CVE-2024-4577` and `CVE-2024-27198`:

1.  **Choose the asset type and targets.** Click **Scan** in the top bar and pick **Web App**, **Web API**, or **Network**. Enter targets one per line (`vulnbank.org`, `ci.vulnbank.org`, or `198.51.100.0/24`) and click **Continue**.
2.  **Pick the targeted profile.** Select **Web Special CVE Scan** or **Network Special CVE Scan** and click **Continue**; SBOM, UI prompts, and custom checks steps are omitted.

![Scan Profile step on Start New Scan with Web Special CVE Scan selected for vulnbank.org and ci.vulnbank.org](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/759d339ad61f7a8c.png "Figure 2: Selecting Web Special CVE Scan for two web targets. Demonstration data.")

Figure 2: Selecting Web Special CVE Scan for two web targets. Demonstration data.

1.  **Pick detectable CVEs.** In **Select the CVEs**, filter **Threat Center CVEs** and tick `CVE-2024-4577` and `CVE-2024-27198`. Selected items show as chips above the list (click **Clear** to reset) and under **Threat Center CVEs** in **Scan Settings**.
2.  **Set optional controls and launch.** Click **Continue**, optionally choose an on-premises **Scanner**, adjust **Advanced Settings**, **Tags**, or **Execution window**, and click **Start scan**.

![Select the CVEs step with CVE-2024-4577 and CVE-2024-27198 ticked and shown under Threat Center CVEs in Scan Settings](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/147a6bd47f907ceb.png "Figure 3: Picking CVE-2024-4577 and CVE-2024-27198 in Select the CVEs. Demonstration data.")

Figure 3: Picking CVE-2024-4577 and CVE-2024-27198 in Select the CVEs. Demonstration data.

### Step 3: Check your discovered external attack surface without a target list

When an advisory affects services that could run on any subdomain or perimeter IP, run **Attack Surface Special CVE Scan** on your discovered inventory:

1.  Click **Scan** in the top bar, choose **Attack Surface**, and click **Continue** in **Confirm Targets**.
2.  Select **Attack Surface Special CVE Scan** in **Scan Profile** and click **Continue**.
3.  Tick advisories in **Select the CVEs**, optionally set a request rate in **Advanced Settings** or add **Tags**, and click **Start scan**.

![Attack Surface Special CVE Scan summary showing Scanned CVEs chips above Scan Summary](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3bd654680da2df00.png "Figure 4: Scanned CVEs and Scan Summary on a completed Attack Surface Special CVE Scan. Demonstration data.")

Figure 4: Scanned CVEs and Scan Summary on a completed Attack Surface Special CVE Scan. Demonstration data.

The profile streams discovered domains, links, API schemas, and IP addresses present when the run starts. Run an attack surface discovery scan beforehand if new external assets have not been inventoried yet.

## How do you read Scanned CVEs and Vulnerabilities after the scan finishes?

Open the finished run from **Scans** in the top bar to review the requested CVE scope alongside any confirmed findings on your targets.

![Completed Web Special CVE Scan on vulnbank.org and ci.vulnbank.org showing CVE-2024-4577 and CVE-2024-27198 under Scanned CVEs and a Critical finding for CVE-2024-4577 under Vulnerabilities](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/599fe24c7c07048d.png "Figure 5: Scanned CVEs lists both requested advisories while Vulnerabilities reports CVE-2024-4577 on vulnbank.org. Demonstration data.")

Figure 5: Scanned CVEs lists both requested advisories while Vulnerabilities reports CVE-2024-4577 on vulnbank.org. Demonstration data.

The scan overview separates requested scope from reported findings in two sections:

| Section on the scan page | What it displays | How to interpret it |
| --- | --- | --- |
| **Scanned CVEs** | Count badge and clickable chips for the selected Threat Center CVEs | Click a chip to open its advisory; saved before dispatch to record requested scope, not per-target execution |
| **Vulnerabilities** | Assets where a selected CVE detection matched, with risk rating and evidence | Open the finding to inspect response evidence and remediation steps |

Keep three operational boundaries in mind when closing an advisory check:

-   **No matching finding:** In Figure 5, `CVE-2024-27198` has no finding reported. Check scan completion, scan errors, target reachability, and detection applicability before concluding an asset is unaffected.
-   **Re-testing after remediation:** **Special CVE Scan** runs cannot be rescanned from the scan page or added to a monitoring rule. Launch a new scan with the same CVEs after patching.
-   **Full vulnerability assessment:** **Special CVE Scan** checks exclusively the selected CVEs. Run **Full Web Scan** or **Full Network Scan** to assess broader vulnerability categories.

## What do you need before verifying a CVE across your assets?

Check three prerequisites before starting a **Special CVE Scan**:

-   **Plan entitlement:** **Web Special CVE Scan** uses your **Full Web Scan** plan, and **Network Special CVE Scan** uses your **Full Network Scan** plan (one slot per asset). **Attack Surface Special CVE Scan** requires an attack surface scan plan.
-   **Separate web and network runs:** URLs and IP addresses cannot be mixed in one web or network scan. Run one scan per target family or use **Attack Surface Special CVE Scan**.
-   **Active Ostorlab detection:** At least one **Threat Center** advisory with a CVE ID and an active detection must be selected.

## How do you start checking your assets for a new CVE?

To verify an advisory on external endpoints, [open the Threat Center and scan matched assets](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=special-cve-scan-launch) or start a **Special CVE Scan** from **Scan** in the top bar. For full reference steps, [read Scan Assets for Specific CVEs in the documentation](https://docs.ostorlab.co/tutorials/cve_scan.html?utm_source=blog&utm_medium=article&utm_campaign=special-cve-scan-launch) and [review the Special CVE Scan launch overview](https://blog.ostorlab.co/special-cve-scan.html?utm_source=blog&utm_medium=article&utm_campaign=special-cve-scan-launch).

## Frequently asked questions

### Does a CVE listed under Scanned CVEs with no finding prove my asset is safe?

No. **Scanned CVEs** records the CVEs requested when the scan was created, not proof that every detection ran against every target:

-   Confirm the scan reached `Done` without scan errors.
-   Confirm the target endpoint or port was reachable from the scanner.
-   Confirm the detection applies to the exposed service and protocol.

### Can I check multiple newly disclosed CVEs in one scan?

Yes. In **Select the CVEs**, tick multiple detectable **Threat Center** advisories in a single **Web Special CVE Scan**, **Network Special CVE Scan**, or **Attack Surface Special CVE Scan**:

-   Each selected CVE appears as a chip above the checklist and under **Threat Center CVEs** in **Scan Settings**.
-   URLs and IP addresses still require separate web and network scans.

### How do I tell whether Ostorlab already has an active detection for a new CVE?

Check the **Detection Available** filter in the **Threat Center** or search **Select the CVEs** when creating a scan:

-   In **Threat Center**, turning on **Detection Available** hides advisories that do not have an active check yet.
-   On an advisory without a check, **Scan** is disabled and shows *No detection is available for this alert yet.*

### Can I check mobile applications with a Special CVE Scan?

No. Mobile applications do not have a **Special CVE Scan** profile:

-   Selecting a mobile application in **Scan Impacted Assets** starts a full mobile scan.
-   **Attack Surface Special CVE Scan** streams discovered domains, links, API schemas, and IP addresses, not mobile applications.

Tags:

[Vulnerability Management](https://blog.ostorlab.co/tag/vulnerability-management.html), [Special CVE Scan](https://blog.ostorlab.co/tag/special-cve-scan.html), [Threat Center](https://blog.ostorlab.co/tag/threat-center.html), [Attack Surface](https://blog.ostorlab.co/tag/attack-surface.html), [Web Security](https://blog.ostorlab.co/tag/web-security.html), [Network Security](https://blog.ostorlab.co/tag/network-security.html)
