---
title: "Week of December 12, 2026: Watch Agents Work Live, Schedule Execution Windows, and 11 More Updates"
source: https://blog.ostorlab.co/changelog-2026-12-21-december.html
source_host: blog.ostorlab.co
clip_date: 2026-12-24T01:17:04+08:00
trace_id: e560846e-15db-4d43-88fc-158658f50b5e
content_hash: 2c69469eb143578ca401fba1c9a3eedd7716bb1c5eb982bd6a2ec7bd29b4b35d
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 43f75244-d011-813f-a4da-ed9fdb348271
ioc:
  cves:
    - CVE-2026-105519
    - CVE-2026-125632
    - CVE-2026-133146
    - CVE-2026-13403
    - CVE-2026-138352
    - CVE-2026-149826
    - CVE-2026-149829
    - CVE-2026-150738
    - CVE-2026-151151
    - CVE-2026-152646
    - CVE-2026-155660
    - CVE-2026-155920
    - CVE-2026-156015
    - CVE-2026-156125
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/df734e16066d2293.png)

You can now watch every AI agent test risks live during an **Agentic Deep Scan** and re-run finished AI scans in one click. You can also draw weekly scan windows on a calendar, group organisations into **Folders**, and track 151 compliance standards. Those are four of the 13 updates here, and none is an add-on. This update covers 12 to 21 December and follows [the Early December 2026 changelog](https://blog.ostorlab.co/changelog-2026-12-09-december.html).

[Watch what you can now do, in 62 seconds](https://blog.ostorlab.co/static/videos/changelog/2026/december-21/changelog-2026-12-21-december_launch.mp4).

What you can now do, in 62 seconds. Product screens show demonstration data.

Start with live agent visibility, calendar execution windows and multi-organisation **Folders**. Then explore Android NFC simulation, 33 additional compliance frameworks, and shared asset search on **AppCards**. Each of the 13 numbered sections below explains what you can now do and where to find it.

Live agentic scans, schedules and workspaces: 1 to 3 of 13

## 1\. Watch AI agents work live on the Activity tab, track scan credits, and rescan

You can now open the **Activity** tab on any **Agentic Deep Scan** to watch your AI agents test risks in real time. You can also track spent scan credits live and re-run finished AI scans in one click.

[Watch the live Activity and Rescan walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-21/agentic-scan-activity.mp4).

Live agent activity and one-click AI rescan in 22 seconds. Demonstration data.

![The Agents view on the Activity tab showing 19 agents, an expanded terminal command output, and a hover card with the risk and latest step](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6d33bbaefc31afb6.png "Figure 1: The Agents view on the Activity tab displays finished tool calls, command output, and per-agent step status. Demonstration data.")

Figure 1: The Agents view on the Activity tab displays finished tool calls, command output, and per-agent step status. Demonstration data.

*Click any agent in Agents at work to inspect its finished tool calls and command output. Demonstration data.*

-   **Live Activity tab:** while a scan runs, a status bar above the tabs leads straight to **View activity**. The tab refreshes every 15 seconds, counts risks across **Done**, **In progress**, **Queued** and **Errors**, and switches between the risks list and the **Agents** grid.
-   **Tool calls and output:** click `>_` on a risk or pick an agent icon under the screen. You can browse its recent tool calls and click **Show output**.
-   **Live scan credits meter:** prepaid wallet scans now display how many scan credits have been used out of the reserved budget. Once settled, the card shows the refunded scan credits.
-   **Rescan and Multi-Asset API schemas:** **Rescan** is now enabled on finished mobile, web, network and multi-asset **Agentic Deep Scan** runs, **Single Vulnerability Assessment** and **Mobile Shielding Scan**. In **Multi-Asset Agentic Deep Scan**, **Add asset > API** pairs each uploaded OpenAPI or GraphQL schema file with its **API Endpoint** URL.

Open any **Agentic Deep Scan** in [report.ostorlab.co](https://report.ostorlab.co/) to view its **Activity** tab, or read [Set Your Default AI Provider Once for Agentic Scans](https://blog.ostorlab.co/default-ai-provider.html).

## 2\. Draw weekly scan execution windows on a calendar and see the next run time

You can now draw recurring weekly allowed hours on a week calendar in the **Execution window** step, and see when a queued or paused scan will start or resume.

[Watch the weekly execution window walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-21/execution-window-calendar.mp4).

Drawing weekly execution windows and checking Scheduled or Paused start times in 22 seconds. Demonstration data.

![The Execution window step showing a weekly calendar with Mon-Fri overnight blocks and all-day weekend blocks in Europe/Paris](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0fc185e4ecdacdfe.png "Figure 2: Draw multiple weekly blocks such as weeknights plus all weekend in your chosen timezone. Demonstration data.")

Figure 2: Draw multiple weekly blocks such as weeknights plus all weekend in your chosen timezone. Demonstration data.

*Pick Suggested hours or choose Custom to draw multiple weekly blocks on the calendar. Demonstration data.*

-   **Custom weekly schedules:** keep the one-click **Overnight**, **Weekday evenings** and **Working hours** presets, or choose **Custom** to draw blocks across **Mon** to **Sun** in any **Timezone**. **Verify Fix** can reuse the same blocks, and **Fast Web Scan** now preserves execution windows too.
-   **Clear Scheduled and Paused timestamps:** a scan waiting for its window now shows **Scheduled** with its start time (`Scheduled · today 20:00`) instead of looking stuck on **Queued**. A scan paused when its window ends shows **Paused** with its resume time (`Paused · until today 20:00`) in your browser's local timezone.

![The Scans list showing purple Scheduled badges and Paused until today 20:00 badges in the Progress column](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e639aa9c20c62325.png "Figure 3: Scans waiting outside their execution window display their exact start or resume time. Demonstration data.")

Figure 3: Scans waiting outside their execution window display their exact start or resume time. Demonstration data.

*Scans waiting for their allowed hours show when they start or resume directly in the Progress column. Demonstration data.*

Configure an **Execution window** when starting a scan in [report.ostorlab.co](https://report.ostorlab.co/).

## 3\. Group several organisations into Folders to review scans and tickets together

You can now combine multiple organisations into shared **Folders** and inspect their scans and remediation tickets in one view.

[Watch the multi-organisation Folders walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-21/organisation-folders.mp4).

Switching to a shared Folder and grouping scans by organisation in 22 seconds. Demonstration data.

![The workspace switcher with the Folders tab open, listing six multi-organisation folders with Admin and Reader badges](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b179a5104f5e90dc.png "Figure 4: Switch between Organisations and Folders from the top workspace menu or keyboard shortcuts. Demonstration data.")

Figure 4: Switch between Organisations and Folders from the top workspace menu or keyboard shortcuts. Demonstration data.

*Switch between individual Organisations and shared Folders from the top bar. Demonstration data.*

-   **Shared folder roles:** organisation admins click **New folder** under **Folders** and choose which administered organisations belong to it. They can then add teammates as **Admin** or **Reader** members in bulk.
-   **Four scan views in a folder:** open **View tickets** or **View scans** on any folder. A folder's **Scans** list offers **Recent**, **By target**, **By profile** and **By organisation**, merging runs across every included organisation while labelling each scan's organisation.

![A folder Scans table in the By organisation view with Initech Infra expanded above Globex Web and Acme Mobile](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aad5f06513964dfc.png "Figure 5: Group scans across every organisation in a folder by target, scan profile, or organisation. Demonstration data.")

Figure 5: Group scans across every organisation in a folder by target, scan profile, or organisation. Demonstration data.

*Expand any organisation, target or profile group inside a folder to jump straight to its scan runs. Demonstration data.*

Open **Folders** from the navigation drawer in [report.ostorlab.co](https://report.ostorlab.co/).

Scans, mobile hardware and attack surface: 4 to 5 of 13

## 4\. Simulate NFC tags, badges and smart cards during Android app scans

You can now supply simulated NFC tags, office badges and smart cards to Android dynamic scans so the scanner reaches app screens that wait for a physical tap.

flowchart LR A\["Scanning › Hardware: add NDEF tag, card model, or dump"\] --> B\["Android scan form: turn on Simulate NFC"\] B --> C\["App waits for a tap during dynamic scan"\] C --> D\["Scanner presents selected or built-in NFC cards"\]

-   **Reusable NFC card library:** open **Scanning > Hardware** or **Add a card** inside **Simulate NFC** to save cards for your organisation. Build an **NDEF tag** (**Link**, **Text**, **Phone number**, **Email**, **Wi-Fi network**, **Contact**, or **Open an app**), or generate a **MIFARE Classic**, **NTAG / Ultralight**, **ICODE SLIX** or **Smart card** model.
-   **Import captures up to 64 KB:** drag in dumps from **Flipper Zero**, **Proxmark3**, **MIFARE Classic Tool**, an APDU recording or an NDEF file, with an optional hexadecimal **UID**.
-   **Automatic detection and built-in cards:** Android APK and Google Play forms mark NFC apps with **Detected in this app**. Turning on **Simulate NFC** without custom cards selects **Built-in tags and cards**, while iOS NFC, **Bluetooth** and **GPS** show as **Coming soon**.
-   **In your plan:** **Scanning > Hardware** is open to every organisation, and NFC simulation runs with Android dynamic scan profiles at no extra cost.

Open **Scanning > New Scan** in [report.ostorlab.co](https://report.ostorlab.co/) to attach NFC cards to an Android scan.

## 5\. Map external assets without exploit traffic and see open tickets per asset

You can now map your external footprint without exploit probes using **Attack Surface Only Discovery Scan**. You can also inspect open tickets per asset and export matched assets from **Threat Center**.

![The Asset Inventory table showing the Open tickets column by severity and a hover popover listing 25 open and reopened tickets with Out-of-SLO indicators](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e025fc7f88a2e28.png "Figure 6: Hover any asset's Open tickets cell to inspect its open and reopened tickets ordered by urgency. Demonstration data.")

Figure 6: Hover any asset's Open tickets cell to inspect its open and reopened tickets ordered by urgency. Demonstration data.

*Hover the Open tickets column on Attack Surface > Assets or Owners to inspect unresolved tickets and SLO breaches. Demonstration data.*

-   **Discovery without exploit probes:** **Attack Surface Only Discovery Scan** maps subdomains, DNS, WHOIS, mobile stores, public code registries and fingerprints without sending exploit traffic against known CVEs. Attack-surface scan pages summarise covered assets under **Scanned Inventory**, while inventory **Quick Scan** and **Full Scan** dialogs launch follow-up scans.
-   **Open tickets on Assets and Owners:** **Attack Surface > Assets** and **Attack Surface > Owners** add an **Open tickets** column counting open and reopened tickets per severity. A clock icon marks overdue SLOs, and hovering lists the tickets.
-   **Matched-asset CSV export:** in **Threat Center**, **Scan > Matched Assets** now includes an **Export** button to download every matched inventory asset.

See the [Attack Surface scan profiles guide](https://docs.ostorlab.co/tutorials/autodiscovery_scan_profile.html) and the [inventory scanning guide](https://docs.ostorlab.co/tutorials/scan_from_inventory_ng.html).

Compliance, reports, AI agents and integrations: 6 to 10 of 13

## 6\. Track 33 more compliance frameworks, now 151 standards and 14,178 controls

You can now track compliance across **151 standards** and **14,178 controls** in 73 countries under **Compliance > Standards** and **Compliance > Status**, up from 118 on 11 December.

![Bar chart showing compliance standards tracked in Ostorlab growing from 118 on December 11, 2026 to 151 on December 21, 2026](https://blog.ostorlab.co/static/img/changelog/2026/december-21/compliance-standards-growth.svg "Figure 7: Compliance standards tracked in Ostorlab grew from 118 to 151 (+33 frameworks, 14,178 controls). Source: Ostorlab Compliance standards catalogue, checked December 21, 2026")

Figure 7: Compliance standards tracked in Ostorlab grew from 118 to 151 (+33 frameworks, 14,178 controls). Source: Ostorlab Compliance standards catalogue, checked December 21, 2026

-   **AI and cloud frameworks:** new additions include **EU AI Act**, **ISO/IEC 42001:2023**, **NIST AI RMF 1.0**, **Agentic Trust Controls**, **FedRAMP 20x** (Classes A, B, C) and **FedRAMP Rev. 5**. Cloud and privacy additions include **ISO/IEC 27017:2026**, **ISO/IEC 27018:2025**, **ISO/IEC 27701:2025**, **CSA STAR Cloud Controls Matrix v4.1**, **BSI C5:2020** and **US Data Privacy**.
-   **Federal, sector and enterprise baselines:** you can also select **CMMC 2.0**, **NIST SP 800-53 Rev. 5**, **NIST SP 800-171 Rev. 3**, **CIS Critical Security Controls v8.1**, **HITRUST CSF**, **ASD Essential Eight**, **TISAX ISA 6** and **SOX ITGC**.
-   **Asset-matched scans, MCP tools and OXO:** scan pages and **Standards** PDF reports now filter down to the selected standards applicable to the scanned asset. Six compliance tools are documented in the [MCP server guide](https://docs.ostorlab.co/api/mcp.html), and [OXO](https://pypi.org/project/ostorlab/) (`v2.27.1` and later, `v2.30.0` today) bundles the expanded mappings.
-   **In your plan:** Compliance remains included in every organisation's dashboard with no add-on.

Open **Compliance > Standards** in [report.ostorlab.co](https://report.ostorlab.co/) or compare frameworks in [95 cybersecurity regulations compared](https://blog.ostorlab.co/cybersecurity-regulations-compared.html).

## 7\. Download redesigned PDF reports on every new scan, with your logo on the cover

You can now generate PDF reports on every new scan regardless of your plan, rendered with a new Typst layout that places your organisation's logo on the cover.

![The What you receive viewer showing the redesigned dark navy Audit Report cover prepared for VulnBank](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cd705b7447311cd6.png "Figure 8: Redesigned PDF report cover showing report title, overall risk, target, and testing window. Demonstration data.")

Figure 8: Redesigned PDF report cover showing report title, overall risk, target, and testing window. Demonstration data.

*Every report layout now carries its own cover title and displays your organisation's uploaded logo alongside Ostorlab's wordmark. Demonstration data.*

-   **Available on every new scan:** executive summary, full, compliance standards and **Agentic Deep Scan** PDF reports are now enabled on every newly created scan across all plans, Community included.
-   **Client logo and crisp typography:** the default Typst renderer prints your organisation's configured logo on the cover. It also preserves custom CVSS vectors, CJK text and your selected compliance standards.

Preview sample report covers on the [Pentest audit evidence page](https://ostorlab.co/pentest-audit-evidence).

## 8\. See what your Ticket Agents produced, group MCP connections, and purge scan memory

You can now audit every external pull request, ticket or message an AI Ticket Agent delivered on its **Report** tab. You can also group named MCP connections and purge scan memory.

![The Report tab of a Ticket Agent listing created and updated Jira issues, GitHub pull requests, GitLab merge requests and Slack alerts alongside an Actions per day chart](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6def456924cefc40.png "Figure 9: The Report tab summarises external actions recorded by a Ticket Agent over 7, 30, or 90 days. Demonstration data.")

Figure 9: The Report tab summarises external actions recorded by a Ticket Agent over 7, 30, or 90 days. Demonstration data.

*Open any Ticket Agent under Agents > AI Agents to review what its runs created or updated across Jira, GitHub, GitLab and Slack. Demonstration data.*

-   **Default Report tab:** **Agents > AI Agents** opens each agent on **Report** across **7 days**, **30 days** or **90 days**. Each row links to the external item, source ticket and agent run.
-   **Multiple named MCP connections:** connect one Remote, Local process or OXO MCP server several times under distinct names and choose which connection each agent uses. You can also manage agents, skills, memories and connections through the `ai_remediation_*` MCP tools, including **Clear your backlog**.
-   **Purge scan memory:** under **Scanning > Agentic Scans Knowledge**, admins can click **Purge memory** and confirm to clear all stored scan memory, notes and history for the organisation.

![The MCP servers section of the Ticket Agent form showing one Remote MCP server expanded with two named connections, assigner and collector](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f9d3c3c0fc66b693.png "Figure 10: Connect the same MCP server several times with distinct names and pick one connection per agent. Demonstration data.")

Figure 10: Connect the same MCP server several times with distinct names and pick one connection per agent. Demonstration data.

*Group multiple named connections under one MCP server card and pick which credential set the agent uses. Demonstration data.*

See the [Ticket Agent guide](https://docs.ostorlab.co/ai_agents/ticket_agent.html), the [BYOK and Agentic Scans Knowledge guide](https://docs.ostorlab.co/byok/), and the [MCP server guide](https://docs.ostorlab.co/api/mcp.html).

## 9\. Filter scans by profile, filter tickets by multiple assignees, add 50 people at once, and revoke all shared links

You can now slice scan and ticket lists faster, onboard up to 50 teammates in one dialog, and revoke all public scan links in a single action.

flowchart LR A\["Paste up to 50 emails in Organisation › Access › Add people"\] --> B\["Automatic chip split, deduplication and email check"\] B --> C\["Pick one role and submit once"\] C --> D\["Existing accounts added + new addresses invited, with per-email status"\]

-   **Scan Profile filter:** in **Scanning > Scans** (**Filters > Asset > Scan Profile**), filter **Recent**, **By target**, **By profile** and folder **Group** views. Profiles are grouped under **Mobile**, **Web**, **Network**, **Source Code**, **Attack Surface** and **Multi-Asset**.
-   **Multi-assignee ticket filter:** select multiple users or agents at once in **Assigned to** under **Remediation > Tickets**.
-   **Bulk Add people and Revoke all:** paste up to 50 comma-, space- or newline-separated emails in **Organisation > Access > Add people**. Under **Scanning > Shared Access**, revoke every active public report link in one confirmation.

## 10\. Stream finished scan payloads to webhooks with selectable fields and US or EU egress

You can now configure outbound scan webhooks that send the specific payload fields you select, attach custom headers, and egress from **Europe** or the **United States**.

Each delivery sends the scan under `data.scan`, with only the fields you selected (shortened):

```json
{
  "data": {
    "scan": {
      "id": "string",
      "riskRating": "string",
      "finishedTime": "ISO-8601 datetime",
      "progress": "done",
      "kbVulnerabilities": [
        {
          "highestRiskRating": "string",
          "kb": { "id": "string", "title": "string", "riskRating": "string" }
        }
      ]
    }
  }
}
```

flowchart LR A\["Integrations › Webhook: Endpoint, Payload fields, HTTP Headers"\] --> B\["Advanced settings: Send from Europe or United States"\] B --> C\["Test webhook sends X-Ostorlab-Event: webhook.test"\] C --> D\["Every finished scan POSTs JSON payload + retry from delivery log"\]

-   **Field selection and regional egress:** under **Integrations/API > Integrations > Webhook**, pick individual **Payload fields** or groups and add custom **HTTP Headers** such as `Authorization`. Select **United States** under **Send from** for US-allowlisted firewalls, and verify endpoints with **Test webhook** or the `ostorlab` MCP tools.
-   **In your plan:** included on plans with integrations, with no add-on.

Read the new [outbound webhook integration guide](https://docs.ostorlab.co/integrations/webhook/).

Public intelligence, scan coverage and research: 11 to 13 of 13

## 11\. Search shared domains, IPs and networks by common traits on AppCards

You can now search across [AppCards](https://appcards.ostorlab.co/search) to list every indexed domain, IP address or network that shares an ASN, country, open port, technology or certificate, without an account.

[Watch the AppCards Search walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-21/appcards-search.mp4).

AppCards Search and per-port IP website inspection in 22 seconds. Demonstration data.

![AppCards Search finding 74 IP addresses where Network ASN is 13335 and Country is nl or de](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c6d2941204654e01.png "Figure 11: Combine AND and OR conditions or write a query on AppCards Search to find assets sharing a trait. Public data.")

Figure 11: Combine AND and OR conditions or write a query on AppCards Search to find assets sharing a trait. Public data.

*Combine AND and OR conditions, pick an earlier As of date, or switch to Write a query on AppCards Search.*

-   **Visual builder and query syntax:** open [appcards.ostorlab.co/search](https://appcards.ostorlab.co/search) or pick **Find assets that share this value** from the home search box. Filter domains, IP addresses and ASNs, including historical values **As of** an earlier date (mobile app search is not backfilled yet).
-   **Per-port websites, CVEs and reputation:** IP cards add port chips (**Port 80**, **Port 443**, **Port 8443**) switching **Security headers**, **HTTP response** and **Third parties**, plus tag chips. Domain and IP cards also add passive technology-matched **Vulnerabilities**, and ASN cards add a **Reputation** section.

![An AppCards IP card Website section with Port 8443 selected, showing Front page, Security headers, HTTP response and Third parties](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0ccc91802525eddb.png "Figure 12: Switch between open web ports on an IP card to inspect each port's response and third-party hosts. Demonstration data.")

Figure 12: Switch between open web ports on an IP card to inspect each port's response and third-party hosts. Demonstration data.

*Click any port chip in an IP card's Website section to inspect that port's HTTP response and third-party hosts. Demonstration data.*

Try [AppCards Search](https://appcards.ostorlab.co/search) or read the [AppCards launch post](https://blog.ostorlab.co/appcards.html).

## 12\. Get 805 CVEs checked automatically and 38 more web technologies fingerprinted

Your scans now check **805 CVEs** automatically, up from 715 on 9 December, 619 on 27 November and 400 on 17 November. [Asteroid](https://github.com/Ostorlab/agent_asteroid) (`v3.157.0`), the open-source exploit agent that runs these checks, added 90 remote detections in twelve days, and [WhatWeb](https://github.com/Ostorlab/agent_whatweb) (`v2.0.86`) added **38 web technology fingerprints** (215 plugins in the repository).

![Bar chart showing Asteroid remote CVE checks rising from 400 on November 17 to 619 on November 27, 715 on December 9, and 805 on December 21, 2026](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/70690a89a0e93652.svg "Figure 13: Remote CVEs checked automatically by Asteroid during a scan. Source: Ostorlab/agent_asteroid v3.157.0 coverage table, checked December 21, 2026")

Figure 13: Remote CVEs checked automatically by Asteroid during a scan. Source: Ostorlab/agent_asteroid v3.157.0 coverage table, checked December 21, 2026

-   **890 unique CVEs covered:** alongside the 805 remote checks, Asteroid covers 85 offline inventory CVE checks and 3 Ruby GHSA assessments. Recent remote detections cover Snipe-IT (`CVE-2026-156125`), Wallos (`CVE-2026-156015`), `llama.cpp` `ggml-rpc` (`CVE-2026-155920`), Robusta (`CVE-2026-155660`), Apache Jena Fuseki (`CVE-2026-150738`), Apache Pinot (`CVE-2026-138352`) and Microsoft IIS (`CVE-2026-105519`).
-   **38 new WhatWeb fingerprints:** web and attack-surface scans now recognise Snipe-IT, Apache Pinot, Apache Jena Fuseki, Agenta, ToolJet, Wallos, ChurchCRM, XWiki Platform, Mailu and OpenNMS. They also recognise Microsoft Exchange Server and Microsoft SharePoint Server so **Threat Center** advisories match your inventory automatically.

## 13\. Read our latest research: 44 CVEs, 12 advisories and 60 deep dives

Between 7 October and 15 December, Ostorlab Research disclosed **56 vulnerabilities** across **21 open-source projects**: **44 CVEs** and **12 advisories** (11 GitHub security advisories and 1 upstream Firecracker disclosure). That is up from 48 disclosures across 18 projects on 9 December. Newly published disclosures cover **Capacitor** (`GHSA-7h4g-wwcm-g79w`), **Dropbear** (`CVE-2026-151151`), **DjVuLibre** (`CVE-2026-149826` to `CVE-2026-149829`), **PCRE2** (`GHSA-33wj-pvmj-x8j8`) and **Avahi** (`CVE-2026-152646`).

![Bar chart of the 56 published 2026 disclosures by CVSS severity: 2 Critical, 12 High, 38 Medium, 3 Low, and 1 with no published CVSS score](https://blog.ostorlab.co/static/img/changelog/2026/december-21/research-by-severity.svg "Figure 14: The 56 published 2026 disclosures by CVSS severity. Source: Ostorlab Research (ostorlab.co/research), checked December 21, 2026")

Figure 14: The 56 published 2026 disclosures by CVSS severity. Source: Ostorlab Research (ostorlab.co/research), checked December 21, 2026

Every record is listed on the [research page](https://ostorlab.co/research), together with a separate **Already reported** ledger of 5 bugs reported upstream while maintainers were already tracking them.

From 12 to 20 December we also published **60** [deep dives](https://blog.ostorlab.co/category/deep-dive.html) on newly disclosed vulnerabilities. Highlights include the Samba AD DC heap leak to domain takeover (`CVE-2026-125632`), Trellix HX Console zero-day RCE (`CVE-2026-13403`), PingAM registration privilege escalation (`CVE-2026-133146`), and `llama.cpp` `ggml-rpc` out-of-bounds read/write (`CVE-2026-155920`).

New articles:

-   [AppCards: a search engine for internet assets and how they changed](https://blog.ostorlab.co/appcards.html): how shared cards, multi-year timelines and passive public sources map domains, IPs, ASNs, mobile apps and CVEs.
-   [Set Your Default AI Provider Once for Agentic Scans](https://blog.ostorlab.co/default-ai-provider.html): how admins configure **Cybermodels** or **BYOK** defaults across 18 scan forms and modals, with per-scan model overrides.
-   [Filter Detectable Threat Center Alerts and Get Notified](https://blog.ostorlab.co/threat-center-detection-and-alerts.html): how **Detection Available** filtering and five-language alert emails connect new advisories to **Special CVE Scan**.
-   [Triage Findings From GitHub Pull Request Comments](https://blog.ostorlab.co/github-pr-comment-triage.html): how `/false_positive`, `/exception` and `/open` replies on scanner line comments update Ostorlab tickets and audit logs.
-   [How to Audit Web Server and Database Settings Over SSH and WinRM](https://blog.ostorlab.co/audit-web-server-and-database-configurations.html): how **Host Scan** inspects four web servers and six database engines without exposing database passwords on the host.
-   [How to Check If Your Assets Are Affected by a New CVE](https://blog.ostorlab.co/check-if-assets-affected-by-new-cve.html): how to move from a breaking advisory to targeted verification across web, network and attack-surface assets.

## What your plan does now

That was 13 updates. You can watch AI agents work live on **Activity**, draw weekly scan windows on a calendar, group organisations into **Folders**, and simulate NFC cards on Android. You can also track 151 compliance standards, run 805 automatic CVE checks, and download redesigned PDF reports on every plan. None of it is an add-on, and this sixth changelog in ten weeks makes your plan do more.
