---
title: "Week of December 21, 2026: Run Two New Scans, Save Scan Templates, and 8 More Updates"
source: https://blog.ostorlab.co/changelog-2026-12-28-december.html
source_host: blog.ostorlab.co
clip_date: 2026-12-29T09:38:46+08:00
trace_id: e5a55ace-35e4-4c7a-8f30-89c6d11bb3f2
content_hash: 4433a7c9201f2247066d31e9967af5571f5bb8e9eb6ed112e741c697f92b5f80
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 44575244-d011-8112-a801-faf8cb8548be
ioc:
  cves:
    - CVE-2026-142621
    - CVE-2026-156569
    - CVE-2026-157031
    - CVE-2026-157324
    - CVE-2026-157325
    - CVE-2026-157914
    - CVE-2026-159562
    - CVE-2026-159627
    - CVE-2026-159628
    - CVE-2026-159658
    - CVE-2026-160086
    - CVE-2026-160087
    - CVE-2026-160550
    - CVE-2026-160567
    - CVE-2026-160651
    - CVE-2026-160694
    - CVE-2026-160697
    - CVE-2026-78035
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/df734e16066d2293.png)

You can now audit Infrastructure as Code across your repositories and discover subsidiary assets with AI ownership reasons. You can also launch **Scan templates** across multiple targets and let anyone verify your attestation letters. Those are four of the 11 updates here. This update covers 21 to 28 December and follows [the Week of December 12, 2026 changelog](https://blog.ostorlab.co/changelog-2026-12-21-december.html).

[Watch what you can now do, in 53 seconds](https://blog.ostorlab.co/static/videos/changelog/2026/december-28/changelog-2026-12-28-december_launch.mp4).

What you can now do, in 53 seconds. Product screens show demonstration data.

Start with the two new scan profiles: **Infrastructure as Code Scan** and **Attack Surface Agentic Discovery Scan**. Then explore reusable **Scan templates**, live scan edits, scheduled repository monitoring and public attestation verification at **ostorlab.co/verify**. Each of the 11 numbered sections below explains what you can now do and where to find it.

Scans you can now run: 1 to 2 of 11

## 1\. Audit Terraform, Kubernetes and CI workflows in your repositories with Infrastructure as Code Scan

You can now run **Infrastructure as Code Scan** on any connected Git repository or uploaded source archive under **Scanning > New Scan**.

[Watch the Infrastructure as Code Scan walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-28/iac-repository-scan.mp4).

Static Infrastructure as Code scanning across repositories in 22 seconds. Demonstration data.

The scan checks cloud templates, container manifests and CI workflows alongside hardcoded secrets in one static pass:

flowchart LR A\["Connect repository or upload source archive"\] --> B\["Select Infrastructure as Code Scan"\] B --> C\["Audit Terraform, Kubernetes, CloudFormation, Bicep, Docker, Ansible and CI"\] C --> D\["Inspect format badges and syntax-highlighted code snippets"\]

-   **Nine infrastructure and CI formats:** checks **Terraform**, **Kubernetes**, **AWS CloudFormation**, **Azure Bicep**, **Dockerfile**, **Docker Compose**, **Ansible**, **GitHub Actions** (including unpinned third-party action references) and **GitLab CI**, paired with secret detection.
-   **Format badges and highlighting:** finding code snippets display the matching technology icon and colour **Terraform** and **Bicep** syntax directly in the console. You can also filter **Scanning > Scans** by **Infrastructure as Code Scan**.
-   **Plan coverage:** available on paid plans that cover repository scanning, with bundled knowledge-base entries in OXO `v2.33.0`.

Start an **Infrastructure as Code Scan** from **Scanning > New Scan** in [report.ostorlab.co](https://report.ostorlab.co/).

## 2\. Discover subsidiary domains, apps and repositories with Attack Surface Agentic Discovery Scan

You can now launch **Attack Surface Agentic Discovery Scan** to find domains, IP addresses, mobile apps and Git repositories belonging to your subsidiaries, brands and acquired companies.

[Watch the Attack Surface Agentic Discovery Scan walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-28/agentic-discovery-scan.mp4).

AI-backed subsidiary discovery and ownership reasons in 22 seconds. Demonstration data.

![Attack Surface Discovery showing the Discovered Assets table with a Reason column and an open side panel explaining why com.bolt is linked to bolt.com](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/76d686261b1ffa77.png "Figure 1: Discovered Assets displays a Reason column, decodes repository names, and explains ownership links under Why it is here. Demonstration data.")

Figure 1: Discovered Assets displays a Reason column, decodes repository names, and explains ownership links under Why it is here. Demonstration data.

*Click any candidate in Discovered Assets to read why it was linked to your confirmed domains before you Confirm or Exclude it. Demonstration data.*

-   **AI ownership discovery:** starting from confirmed domains, an AI agent and discovery agents (`amass` and sibling TLD checks) find assets DNS chains miss. Run it once in **New Scan** or schedule it under **Scanning > Monitoring**.
-   **Ownership reasons and repository confirmation:** **Attack Surface > Discovery > Discovered Assets** adds a **Reason** column and a **Why it is here** side-panel breakdown. Discovered repositories on **GitHub**, **GitLab**, **Bitbucket** and **Azure DevOps** display their clean `owner/repo` name and save directly as repository assets when confirmed.
-   **New-asset emails and fingerprint search:** administrators receive an email when discovery finds new candidates. Expanded **Fingerprints** cells also add an instant name-or-version search box whenever a cell lists more than seven entries.
-   **Asset page updates:** asset pages now show **Open tickets**, **Asset History** lists the recorded changes, and the **Graph Map** legend stays pinned.

![Asset Inventory table with an expanded Fingerprints cell filtering 110 fingerprints down to 30 matches for firebase](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/86edd73ea6d1b280.png "Figure 2: Filter expanded asset fingerprint lists in place by library name or version. Demonstration data.")

Figure 2: Filter expanded asset fingerprint lists in place by library name or version. Demonstration data.

Read the updated [Automated Attack Surface Discovery guide](https://docs.ostorlab.co/attacksurface/automated_discovery.html).

Scan templates, live edits, monitoring and attestations: 3 to 6 of 11

## 3\. Save reusable Scan templates and launch them across multiple targets at once

You can now save your scan settings under **Scanning > Scan templates** and launch one scan per target across a batch of URLs, networks, apps or repositories.

The template keeps your settings separate from the targets you pick on each run:

flowchart LR A\["Save profile, scanner, credentials, NFC cards, prompts, AI effort and window"\] --> B\["Click Start a scan on Scanning › Scan templates"\] B --> C\["Paste URLs or CIDRs, pick apps or repos, or drop files"\] C --> D\["One scan starts per target with per-row status and retry"\]

-   **Settings summary and kept copies:** each **Scan templates** row summarises its asset type, profile, scanner, credentials, NFC cards, prompts, AI effort, guardrails, window and tags. If a library credential, hardware card or prompt is deleted later, the template retains its own copy (**Kept by the template**).
-   **Multi-target launch and Duplicate:** click **Start a scan** on a template to paste URLs, APIs or CIDRs, pick store apps or repositories, or drop multiple files. You can also click **Duplicate** on any scan, or manage templates via `list_scan_templates`, `get_scan_template`, `create_scan_template`, `update_scan_template` and `delete_scan_template`.

Open **Scanning > Scan templates** in [report.ostorlab.co](https://report.ostorlab.co/) or see the [MCP server guide](https://docs.ostorlab.co/api/mcp.html).

## 4\. Edit a running scan's configuration or execution window, and set hours on a week timeline

You can now edit credentials, guardrails, prompts or allowed weekly hours on an active scan, and configure **Execution window** schedules on a compact seven-day timeline.

![The Execution window step showing Nights + weekends selected across a seven-row Monday to Sunday timeline in Europe/Paris](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fdc12f980b58a760.png "Figure 3: Pick Nights, Weekends, or Nights + weekends, or drag custom ranges across the seven-day Execution window timeline. Demonstration data.")

Figure 3: Pick Nights, Weekends, or Nights + weekends, or drag custom ranges across the seven-day Execution window timeline. Demonstration data.

*Pick a preset or drag across Monday to Sunday on the compact week timeline, or switch to Edit as list for exact times. Demonstration data.*

-   **Edit active scans with versioned History:** click **Edit** on a queued or running scan to update credentials, guardrails, prompts, proxy, QPS or URL filters and restart with **Configuration history**. Modified library credentials flag their newer version, deleted ones stay as **Kept by the scan**, and `get_scan_configuration` / `update_scan_configuration` work in MCP and Copilot.
-   **Change or remove hours without restarting:** click **Edit hours** on a queued, running or paused scan (or call `update_scan_execution_window` and `remove_scan_execution_window`) to adjust or clear its schedule while keeping progress. The **Execution window** step replaces the tall calendar with **Nights**, **Weekends**, **Nights + weekends** and **Custom** on a seven-row timeline that automatically merges overlapping blocks.

![The Execution window dialog open on a running web scan with Nights selected in Africa/Casablanca alongside Remove hours and Save](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/39eed7016b05621a.png "Figure 4: Change or remove the execution window of a running or paused scan without losing scan progress. Demonstration data.")

Figure 4: Change or remove the execution window of a running or paused scan without losing scan progress. Demonstration data.

Open any active scan under **Scanning > Scans** in [report.ostorlab.co](https://report.ostorlab.co/) to edit its configuration or hours.

## 5\. Monitor code repository branches on a schedule, use scan credits in monitoring rules, and rescan repositories

You can now schedule recurring **Monitoring** rules on Git repository branches, pay for **Multi-Asset** monitoring rules with prepaid **scan credits**, and **Rescan** finished source-code scans.

Both repository and **Multi-Asset** rules take the **Guardrails** step, and **Multi-Asset** rules can also run on prepaid scan credits:

flowchart LR A\["Scanning › Monitoring: pick Code Repository and branch"\] --> B\["Choose Source Code Fast Scan or Agentic Deep Scan"\] B --> C\["Set cron schedule, Guardrails, and BYOK key"\] C --> D\["Each run scans the branch's latest commit"\]

-   **Code Repository monitoring rules:** choose **Code Repository** when creating a rule under **Scanning > Monitoring** (or call `create_schedule_rule` over MCP) and pick a repository and branch. On every cron tick, Ostorlab resolves and scans the latest commit on that branch.
-   **Guardrails and scan credits on monitoring rules:** both repository and **Multi-Asset** monitoring rules now include the **Guardrails** step (approval mode, vulnerability scope, blocked IPs and instructions). **Multi-Asset** rules can also run on **Cybermodels** prepaid scan credits as well as BYOK keys, pausing automatically if the wallet balance drops too low.
-   **Source-code Rescan:** **Rescan** (and `create_rescan` over MCP) now re-runs non-Verify-Fix repository scans on the configured branch, tag or commit, and re-runs uploaded source-archive scans on the stored archive.

Create a repository rule under **Scanning > Monitoring** in [report.ostorlab.co](https://report.ostorlab.co/).

## 6\. Generate Agentic Deep Scan attestation letters and verify them publicly at ostorlab.co/verify

You can now generate an **Attestation letter** package from any reviewed **Agentic Deep Scan** and let customers or auditors verify it without an account at [ostorlab.co/verify](https://ostorlab.co/verify).

![The public ostorlab.co/verify page showing the Letter of Attestation seal, the ATT-7F3K-9QX2 identifier field, and the optional Add your PDF copies check](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d01b990601b99dbb.png "Figure 5: Auditors and customers can verify an attestation letter identifier and check PDF SHA-256 fingerprints at ostorlab.co/verify.")

Figure 5: Auditors and customers can verify an attestation letter identifier and check PDF SHA-256 fingerprints at ostorlab.co/verify.

*Enter the letter identifier or drop your PDF copies on ostorlab.co/verify to confirm authenticity and check that no file was altered.*

-   **In-console generation:** on finished **Agentic Deep Scan** runs once Ostorlab's security team reviews the findings, open **PDF > Attestation letter** and click **Generate letter**. The dialog builds three documents issued by **Ostorlab Compliance**: the **Attestation letter**, **Validation record** and **Engagement documentation**, together with a verification link.
-   **Public verification and PDF hash check:** at [ostorlab.co/verify](https://ostorlab.co/verify), anyone can enter the `ATT-XXXX-XXXX` identifier or scan the QR code to confirm the letter is **Valid** or **Revoked**. Visitors can also inspect the tested target and dates, print a dated verification record, and hash PDF copies in the browser against Ostorlab's issued files.

Check an identifier at [ostorlab.co/verify](https://ostorlab.co/verify) or review sample deliverables on the [Pentest audit evidence page](https://ostorlab.co/pentest-audit-evidence).

Deep scan maps and compliance workflows: 7 to 8 of 11

## 7\. Replay the Architecture map, scan mobile backends directly, and simulate NFC cards on Android and iOS

You can now explore **Agentic Deep Scan** findings on a connected **Architecture** map with in-map replay, start scans from mobile **Backends**, and simulate **NFC** cards on Android apps and, from this week, uploaded iOS `.ipa` files.

![Full-screen Architecture connected map showing networks, hosts, services, repositories, accounts and datastores linked across a demo scan](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0908c22bdc3cf730.png "Figure 6: The redesigned Architecture tab packs connected systems into a readable map and replays each exploration step in place. Demonstration data.")

Figure 6: The redesigned Architecture tab packs connected systems into a readable map and replays each exploration step in place. Demonstration data.

*Hover any card on the Architecture map to highlight its links, or press Play to step through agent actions at 1x to 8x speed. Demonstration data.*

-   **Connected Architecture map and shared links:** the **Architecture** tab packs discovered systems without overlapping cards, replays agent steps with outcome-coloured arrows, and exports JSON or Markdown. Public shared scan links now also display **Agentic Deep Scan** sections (**Activity**, **Risks**, **Architecture** and report tabs) while masking test credentials and proxy secrets.
-   **Mobile Backend API calls and Scan menu:** on mobile scan overviews, each discovered backend host counts the API calls the app sent to it and links to the IDE. Each row also adds a **Scan** menu to open **New Scan** or **Pentest** pre-filled with that host.
-   **NFC simulation on Android and iOS, and Juice Shop sample:** the NFC tags, badges and smart cards you save under **Scanning > Hardware** reach app screens that wait for a physical tap. Android APK and Google Play scans mark NFC apps with **Detected in this app** and can use built-in cards, and the same simulation now also runs on uploaded iOS `.ipa` files on **Full Scan** and **On-premise Scan**, alongside WireGuard iOS traffic interception. **Learning Center** also adds an **OWASP Juice Shop** Web **Agentic Deep Scan** sample report.

Explore the new sample scan under **Learning Center** in [report.ostorlab.co](https://report.ostorlab.co/).

## 8\. Track compliance across standards from your scan results, sync existing tickets to Jira, and get software end-of-life warnings

**Compliance** maps your open tickets and recorded evidence to standards such as ISO/IEC 27001, and its review queue takes you from one control to the next with **Save and next**. You can also inspect Ticket Agent queues on your dashboard, sync existing tickets to **Jira**, and receive software end-of-life alerts.

![The redesigned Compliance evidence drawer on ISO/IEC 27001:2022 showing four implementation choices, Markdown proof fields, and Save and next](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d054d35c74ba6bb8.png "Figure 7: Filter controls needing attention and use Save and next to record versioned compliance evidence without leaving the review queue. Demonstration data.")

Figure 7: Filter controls needing attention and use Save and next to record versioned compliance evidence without leaving the review queue. Demonstration data.

*Filter standards and controls needing evidence, then click Save and next to advance straight to the next gap. Demonstration data.*

-   **Compliance explorer and Standards guide:** **Compliance > Standards** and **Status** separate standard discovery, control search and an unresolved review queue with **Save and next** and unsaved-draft protection. Read the new [Compliance Standards and Regulations guide](https://docs.ostorlab.co/compliance/) for the complete workflow.
-   **Agents dashboard and inline ticket edits:** **Dashboard > Agents** surfaces live Ticket Agent runs, longest queue waits and 24-hour activity, paired with `list_human_input_requests` and `answer_human_input_request` over MCP. **Remediation > Tickets** adds inline row editing, and vulnerability tables collapse linked tickets by status.
-   **Jira bulk sync and GitHub PR comments:** **Integrations > Jira** adds **Send existing tickets to Jira** with completion notifications. **GitHub** PR scan comments place new findings at the top, match locked dependency versions and secrets on exact diff lines, and report stopped or failed scans.
-   **Software end-of-life warnings:** a daily check compares fingerprinted software releases on internal and acquisition assets against `endoflife.date`. It sends in-app and email warnings **90 days** and **30 days** before end of life.

![The Dashboard AI agents view showing Working, Needs attention, Queued with longest wait times, and a 24-hour Run activity chart](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8191736399ab867a.png "Figure 8: Track live Ticket Agent runs, oldest queued jobs, failure messages, and 24-hour run activity from the dashboard. Demonstration data.")

Figure 8: Track live Ticket Agent runs, oldest queued jobs, failure messages, and 24-hour run activity from the dashboard. Demonstration data.

See the [Compliance Standards guide](https://docs.ostorlab.co/compliance/) and the [Jira integration guide](https://docs.ostorlab.co/integrations/jira/).

Public intelligence, scan coverage and research: 9 to 11 of 11

## 9\. Get emailed when a new AppCards card is ready

You can now request an email on [AppCards](https://appcards.ostorlab.co/) when a new card finishes building.

-   **One-time email when a card is ready:** when you look up an uncached domain, IP, ASN or mobile app while its scan runs, click **Notify me**. AppCards sends one localised email once the card and its historical snapshots are ready, without creating an account or storing your address in the browser.

Look up any domain, IP, ASN, mobile app or CVE on [AppCards](https://appcards.ostorlab.co/).

## 10\. Get 848 CVEs checked automatically and 24 more web technologies fingerprinted

Your web, network and attack-surface scans now check **848 CVEs** automatically, up from 805 on 21 December, 715 on 9 December, 619 on 27 November and 400 on 17 November. [Asteroid](https://github.com/Ostorlab/agent_asteroid) (`v3.199.0`), our open-source exploit agent, added 43 remote CVE checks in seven days, and [WhatWeb](https://github.com/Ostorlab/agent_whatweb) (`v2.0.115`) added **24 web technology fingerprints** (239 custom plugins in the repository).

![Bar chart showing Asteroid remote CVE checks rising from 400 on November 17 to 619 on November 27, 715 on December 9, 805 on December 21, and 848 on December 28, 2026](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cf7411c5503fa083.svg "Figure 9: Remote CVEs checked automatically by Asteroid during a scan. Source: Ostorlab/agent_asteroid v3.199.0 coverage table, checked December 28, 2026")

Figure 9: Remote CVEs checked automatically by Asteroid during a scan. Source: Ostorlab/agent_asteroid v3.199.0 coverage table, checked December 28, 2026

-   **933 unique CVEs covered:** 848 remote CVE checks plus 85 offline inventory CVE checks in `v3.199.0`. Beyond those CVE checks, Asteroid includes 3 Ruby GHSA assessments and an Adminer NUL-byte check (`GHSA-ppcf-545x-q33p`). New remote checks cover Gitea (`CVE-2026-78035`), authentik (`CVE-2026-160086`), EMQX Neuron (`CVE-2026-159658`), Webmin (`CVE-2026-156569`), Lucee (`CVE-2026-157914`), Redis Commander (`CVE-2026-157031`), sshpiper (`CVE-2026-160651`), Conquest DICOM (`CVE-2026-160550`), OpenCOOP (`CVE-2026-160567`) and Leed (`CVE-2026-160697`).
-   **24 WhatWeb fingerprints and Semgrep:** scans recognise Gitea, Webmin, Lucee, Redis Commander, ComfyUI, Portkey AI Gateway, HarnessRouter, Alerta, gpt4free, OpenDeepWiki, OpenCOOP, Platypush, facileManager, Pinry, Xiu and Ycode. They also detect Tapflow, Ikaros, OSHMI, Mouthful, m3u editor, Leed, Daily Stock Analysis and local-content-share, while Semgrep (`v3.2.9`) suppresses 11 false-positive patterns across Go, Python, Django, SAML and Docker Compose.

Browse the full coverage tables in [Ostorlab/agent_asteroid](https://github.com/Ostorlab/agent_asteroid) and [Ostorlab/agent_whatweb](https://github.com/Ostorlab/agent_whatweb).

## 11\. Read our latest research: 48 CVEs, 13 advisories and 50 deep dives

Since 21 December, Ostorlab Research has published **5 new disclosures** (4 CVEs and 1 GitHub security advisory). From 7 October to 25 December, we disclosed **61 vulnerabilities** across **22 open-source projects**: **48 CVEs** and **13 advisories** (12 GitHub advisories and 1 Firecracker disclosure). That total is up from 56 disclosures across 21 projects on 21 December. New disclosures cover **BusyBox** `httpd` (`CVE-2026-157324`) and `wget` (`CVE-2026-157325`), **Dropbear** (`CVE-2026-159627`, `CVE-2026-159628`), and **qpdf** (`GHSA-944v-4qhg-2g4m`).

![Bar chart of the 61 published 2026 disclosures by CVSS severity: 2 Critical, 14 High, 41 Medium, 3 Low, and 1 with no published CVSS score](https://blog.ostorlab.co/static/img/changelog/2026/december-28/research-by-severity.svg "Figure 10: The 61 published 2026 disclosures by CVSS severity. Source: Ostorlab Research (ostorlab.co/research), checked December 28, 2026")

Figure 10: The 61 published 2026 disclosures by CVSS severity. Source: Ostorlab Research (ostorlab.co/research), checked December 28, 2026

Every record is listed on the [research page](https://ostorlab.co/research), together with a separate **Already reported** ledger that grew from 5 to **6** bugs with a **Grafana** contact-point secret exposure report.

From 21 to 28 December we also published **50** [deep dives](https://blog.ostorlab.co/category/deep-dive.html) on newly disclosed vulnerabilities. Highlights include Grafana SQL Expressions RCE (`CVE-2026-142621`), Argo CD repo-server RCE via symlinks (`CVE-2026-159562`), authentik authentication bypasses (`CVE-2026-160086` and `CVE-2026-160087`), and ITfoxtec SAML2 signature bypass (`CVE-2026-160694`).

New articles:

-   [Track Compliance Across 151 Standards From Scan Results](https://blog.ostorlab.co/compliance-tracking.html): how **Compliance > Standards** and **Status** map open remediation tickets and versioned control evidence across 151 frameworks and 14,178 controls.
-   [Approval of actions for Ticket Agents](https://blog.ostorlab.co/approval-of-actions-for-ticket-agents.html): how **Ask me, block if no answer** and **Ask me, run if no answer** gate external Ticket Agent actions from the ticket **Agent** tab.

Explore all disclosures on [ostorlab.co/research](https://ostorlab.co/research) or browse our [vulnerability deep dives](https://blog.ostorlab.co/category/deep-dive.html).

## What your plan does now

That was 11 updates. You can audit cloud and CI configs with **Infrastructure as Code Scan** and find subsidiary assets with **Attack Surface Agentic Discovery Scan**. You can also launch **Scan templates** across multiple targets, edit active scans and weekly timelines, monitor repository branches, verify attestation letters at **ostorlab.co/verify**, and run 848 automatic CVE checks.
