---
title: Track Compliance Across 151 Standards From Scan Results
source: https://blog.ostorlab.co/compliance-tracking.html
source_host: blog.ostorlab.co
clip_date: 2026-12-24T01:23:46+08:00
trace_id: 7624398a-0b82-487a-a852-52f69b84e128
content_hash: 239333d5352a88cab9ff7a7e4ca041da350d23e228fafe29af5b4cbeb72d4a64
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
notion_page_id: 43f75244-d011-81d3-a63d-c03e7726c36f
ioc: null
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ddccfdfca1fab0c5.png)

**Compliance** in Ostorlab lets organisations select the frameworks they follow under **Compliance › Standards** and track every control under **Compliance › Status**. Ostorlab maps open remediation tickets across 151 standards spanning 73 ISO country codes and 14,178 controls, assigns each control an explicit state, and keeps versioned evidence history.

## Why do security scans and compliance audits drift out of sync?

Application security teams track findings in tickets while governance, risk, and compliance teams maintain checklists in external spreadsheets. Preparing for an audit across disconnected tools creates three operational gaps:

-   **Disconnected tickets and trackers:** Engineers open and close tickets daily, while spreadsheets go stale and hide which open vulnerabilities block a regulatory clause.
-   **Per-scan tags ignore triage and choice:** Static tags on one scan show unchosen frameworks, ignore tickets triaged as **Fixed**, **False Positive**, or **Exception**, and skip procedural controls.
-   **Overwritten attestations lose history:** Editing a cell overwrites who reviewed a control, when the attestation changed, and which proof URL backed earlier reviews.

To connect your backlog to your selected frameworks, [open Compliance in Ostorlab](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch) or [review the compliance MCP tools documentation](https://docs.ostorlab.co/api/mcp.html?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch#compliance).

## What does Compliance in Ostorlab do?

**Compliance** in the left navigation drawer (**Compliance › Standards** and **Compliance › Status**) links selected frameworks to live tickets and versioned attestations. Ostorlab evaluates open tickets visible to you alongside saved control evidence.

The catalogue includes 151 standards and 14,178 controls across 73 ISO country codes (108 country-tagged standards and 43 international frameworks). Standards span five industries: **Cross-industry** (51), **Banking** (48), **Gaming** (32), **High tech** (23), and **Healthcare** (9), with 12 standards carrying two industry tags (Figure 1).

![Banking and cross-industry standards make up most of the 151-standard catalogue](https://blog.ostorlab.co/static/img/2026-12-23_compliance_tracking/standards-by-industry.svg "Figure 1: Distribution of the 151 compliance standards across five industries in Ostorlab (12 standards carry two industry tags). Source: Ostorlab standards API, December 22, 2026.")

Figure 1: Distribution of the 151 compliance standards across five industries in Ostorlab (12 standards carry two industry tags). Source: Ostorlab standards API, December 22, 2026.

Representative international and sector frameworks in the 151-standard catalogue include:

| Standard in **Compliance › Standards** | Standard key | Controls | Industry tags |
| --- | --- | --- | --- |
| **ISO/IEC 27001:2022 Annex A** | `ISO_27001_2022` | 93  | **Cross-industry** |
| **NIST Cybersecurity Framework 2.0** | `NIST_CSF_2_0` | 106 | **Cross-industry** |
| **DORA (EU) 2022/2554 and ICT Risk RTS (EU) 2024/1774** | `DORA` | 173 | **Banking** |
| **PCI DSS** | `PCI_STANDARDS` | 63  | **Cross-industry** |
| **NIS2 Directive (EU) 2022/2555 and Implementing Regulation (EU) 2024/2690** | `NIS2` | 62  | **High tech**, **Cross-industry** |
| **GDPR** | `GDPR` | 93  | **Cross-industry** |
| **HIPAA Controls** | `HIPAA_CONTROLS` | 68  | **Healthcare** |
| **SOC 2 Controls** | `SOC2_CONTROLS` | 33  | **Cross-industry** |

Additional frameworks include **CIS Critical Security Controls v8.1** (21 controls), **NIST SP 800-53 Rev. 5** (19), **CMMC 2.0** (12), and **FedRAMP Rev. 5** (11). Cloud and AI baselines include **FedRAMP 20x** (**Class A** 3, **Class B** 40, **Class C** 46), **EU AI Act — cybersecurity** (6), and **ISO/IEC 42001:2023** (5). Frameworks range from 3 controls up to 516 on `KUWAIT_CBK_CORF`.

## How do findings, open tickets, and control evidence combine?

Each vulnerability entry in the Ostorlab knowledge base maps to the controls it affects. **Compliance › Status** joins those mappings with the open remediation tickets you can view and your organisation's latest recorded evidence.

flowchart LR A\["Compliance › Standards: select up to 500 standards"\] --> B\["Visible open or reopen tickets mapped via knowledge base"\] A --> C\["Control evidence: Status, Statement, Link, Owner, Next review"\] B --> D\["Compliance › Status: Failing, Needs evidence, Met by evidence, Passing"\] C --> D A --> E\["Compatible scan Standards tabs and PDF Standards Reports"\] classDef brand fill:#0b2b36,stroke:#438cb2,color:#ffffff,stroke-width:1px; class A,B,C,D,E brand;

Four rules keep control states, ticket triage, and scan views aligned:

-   **Open tickets outweigh evidence:** When any visible `open` or `reopen` ticket maps to a control, that control is **Failing**. Evidence never overrides an open ticket.
-   **Ticket triage updates status immediately:** Moving a ticket to `fixed`, `fixed_verified`, `false_positive`, `exception`, or `closed` clears it from failing counts. Counts follow Owner-Based RBAC ticket visibility, so a control's state is computed only from the tickets your account can see.
-   **Mappings alone never claim a pass:** Without a verified assessment, controls with zero open tickets appear as **Needs evidence** rather than **Passing**, preventing false compliance on unscanned targets.
-   **Scans and PDF reports follow your selection:** Compatible scan **Standards** tabs and **PDF → Standards Report** dialogs list only selected standards supported by that scan profile (**Supported scan profiles**). With no saved selection (after **Clear selection** and **Save**), the **Standards** tab shows an empty state linking to **Compliance › Standards**.

## How do you select standards, review controls, and record evidence?

Pick frameworks under **Compliance › Standards**, review control state under **Compliance › Status**, and save versioned evidence from the control drawer in five steps:

1.  **Open Compliance › Standards.** Select **Compliance › Standards** (`/o/acme/compliance/standards`) and filter the 151 standards with **Search by key, name or description**, **Countries**, **Industry**, and **All** or **Selected**.
2.  **Select and save standards.** Select up to 500 standards, expand **Supported scan profiles** or **Show controls**, and click **Save** (**Cancel** reverts; **Clear selection** empties).
3.  **Review Compliance › Status.** Open **Compliance › Status** (`/o/acme/compliance/status`) for cards sorted by most **Failing** controls, most **Needs evidence** controls, and lowest compliance percentage.
4.  **Drill into controls.** Open `/o/acme/compliance/status/ISO_27001_2022`, filter by **Needs attention**, **Failing**, **Needs evidence**, **Met by evidence**, **Passing**, or **All**, and click a control (Figure 2).
5.  **Save evidence.** Click **Add evidence** or **Update evidence**, set **Status**, Markdown **Statement**, **Link to the proof**, **Evidence owner**, and **Next review**, and click **Save** (Figure 3).

![Control drawer showing a Failing control with linked DEMO open tickets, Load more, evidence metadata, and Previous versions](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d42eceefe01f2ca9.png "Figure 2: The control drawer on a Failing control showing linked open remediation tickets with Load more, current evidence with Evidence owner and Next review, and Previous versions. Demonstration data.")

Figure 2: The control drawer on a Failing control showing linked open remediation tickets with Load more, current evidence with Evidence owner and Next review, and Previous versions. Demonstration data.

![Control drawer evidence form with Status, Markdown Statement, Link to the proof, Evidence owner, and Next review fields](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/feae9dbbee0ac4b1.png "Figure 3: Recording a new version of control evidence with Status, Markdown Statement, Link to the proof, Evidence owner, and Next review. Demonstration data.")

Figure 3: Recording a new version of control evidence with Status, Markdown Statement, Link to the proof, Evidence owner, and Next review. Demonstration data.

On compatible scan pages, the **Standards** tab mirrors your saved selection with **Countries** and **Industry** filters. Controls without findings on that scan display neutral **No mapped findings** badges (Figure 4).

![Scan Standards tab with Countries and Industry filters and neutral No mapped findings badges across selected standards](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4b5fc84d5e6ec69c.png "Figure 4: A compatible scan's Standards tab displaying selected standards, Countries and Industry filters, and neutral No mapped findings badges. Demonstration data.")

Figure 4: A compatible scan's Standards tab displaying selected standards, Countries and Industry filters, and neutral No mapped findings badges. Demonstration data.

## What do the four control states and four evidence statuses mean?

A control is **Failing** while a visible `open` or `reopen` ticket maps to it. With no visible open ticket, it is **Met by evidence** once its latest evidence is **Implemented** or **Not applicable**. Controls without open tickets or qualifying evidence show **Needs evidence**, while **Passing** is reserved for verified per-control assessments. Every standard card displays **X% compliant · N of M controls**, rounding down so `100%` requires every control to be compliant:

| State or evidence status | Where it appears | Rule and compliance effect |
| --- | --- | --- |
| **Failing** | Control status chip and red bar segment | At least one visible `open` or `reopen` ticket maps to the control; never counted as compliant. |
| **Needs evidence** | Control status chip and amber bar segment | Zero visible open tickets, no verified assessment, and no latest **Implemented** or **Not applicable** evidence. |
| **Met by evidence** | Control status chip and teal bar segment | Zero visible open tickets, and latest evidence is **Implemented** or **Not applicable**; counted as compliant. |
| **Passing** | Control status chip and green bar segment | Reserved for verified per-control automated assessments without open tickets or conflicting evidence (`0` emitted as of December 22, 2026). |
| **Implemented** / **Not applicable** | **Evidence** chip in table and drawer | Marks a non-failing control **Met by evidence**; omitting both **Statement** and **Link to the proof** labels the entry self-attested, which still counts as compliant. |
| **Partially implemented** / **Not implemented** | **Evidence** chip in table and drawer | Records remediation progress or gaps while keeping the control in **Needs evidence** (or **Failing** if tickets remain open). |

## What plans, permissions, API tools, and scope limits apply to Compliance?

**Compliance** appears in every organisation's dashboard on `report.ostorlab.co` with no add-on and consumes zero scan credits. Ostorlab covers releases between accredited human assessments and supports audit preparation rather than certifying compliance or replacing mandated assessments. Six rules cover who can change **Compliance**, how to automate it, what is localised, and what it does not do:

-   **Role permissions and RBAC scoping:** **admin** and **user** members (`WRITE` permission) update selections and save evidence. **reader** members (`READ` permission) view standards, tickets, and history read-only, scoped by Owner-Based RBAC. Scanning-scoped API keys (`attack_surface_auditor`, `security_auditor`) hold neither `READ` nor `WRITE`.
-   **GraphQL API and six MCP tools:** GraphQL exposes `standards`, `complianceStatus`, `controlOpenTickets`, `controlEvidenceHistory`, `updateOrganisationStandards`, and `saveControlEvidence` at `https://api.ostorlab.co/apis/graphql_token/` with the `X-Api-Key` header ([GraphQL API documentation](https://docs.ostorlab.co/api/?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch)); the GraphiQL sandbox is at `https://api.ostorlab.co/apis/graphql`. The MCP server exposes `list_standards`, `get_standard`, `get_compliance_status`, `list_control_evidence`, `update_organisation_standards`, and `save_control_evidence`.
-   **Immutable history and concurrency checks:** Saving evidence appends a new version; when `expectedVersion` is provided, the mutation rejects the save if a newer version exists. Each save writes an audit log entry and preserves **Previous versions** even if a user account is deleted.
-   **Five-language localisation:** Standard names, descriptions, control names, control groups, and Compliance UI labels are localised in English, French, Spanish, Japanese, and Simplified Chinese (`en`, `fr`, `es`, `ja`, `zh`).
-   **Scan profiles without a Standards tab:** **Host Scan**, **Web Exhaustive Scan**, **IP Exhaustive Scan**, and the five **Attack Surface** profiles omit the scan **Standards** tab. Open tickets from their findings still feed **Compliance › Status**.
-   **Evidence format and export boundaries:** Evidence accepts sanitized Markdown (up to `20,000` characters) and an `http://` or `https://` URL (up to `2,048` characters, no credentials). File uploads and standalone **Compliance › Status** PDF/CSV exports are not supported.

## How do you get started with Compliance in Ostorlab?

Sign in and [select your compliance standards in Ostorlab](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch) under **Compliance › Standards**. Then open **Compliance › Status** to review failing controls and record versioned evidence.

To query status or save evidence from your editor or AI agents, [review the compliance tools in the MCP Server documentation](https://docs.ostorlab.co/api/mcp.html?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch#compliance). For direct GraphQL calls, POST to `https://api.ostorlab.co/apis/graphql_token/` with the `X-Api-Key` header ([GraphQL API documentation](https://docs.ostorlab.co/api/?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch)).

Query the status of `ISO_27001_2022` with this operation:

```
query ComplianceStatus {
  complianceStatus(standardKeys: ["ISO_27001_2022"]) {
    standard { key }
    failingControlsCount
    compliantControlsCount
    needsEvidenceControlsCount
  }
}
```

Save evidence for control `ISO27001_A_5_1` with this mutation, starting with `expectedVersion: 0`; the `id` returned by the mutation becomes the next `expectedVersion`:

```php
mutation SaveEvidence {
  saveControlEvidence(
    standardKey: "ISO_27001_2022"
    controlKey: "ISO27001_A_5_1"
    status: IMPLEMENTED
    statement: "Access review policy approved by the CISO."
    link: "https://example.com/evidence/access-review"
    owner: "Security team"
    reviewOn: "2026-12-31"
    expectedVersion: 0
  ) {
    evidence { id status createdBy }
  }
}
```

To compare regulations across jurisdictions, [read 95 cybersecurity regulations compared](https://blog.ostorlab.co/cybersecurity-regulations-compared.html?utm_source=blog&utm_medium=article&utm_campaign=compliance-tracking-launch), and [read the Early December 2026 changelog](https://blog.ostorlab.co/changelog-2026-12-09-december.html).

## Frequently asked questions

### Does recording Implemented evidence override a Failing control?

No. Open remediation tickets take precedence over saved evidence so unresolved vulnerabilities remain visible:

-   While any visible `open` or `reopen` ticket maps to a control, its state remains **Failing**.
-   Once mapped tickets move to `fixed`, `fixed_verified`, `false_positive`, `exception`, or `closed`, a latest **Implemented** or **Not applicable** entry marks the control **Met by evidence**.

### Why do controls with zero open tickets show Needs evidence instead of Passing?

A knowledge-base mapping shows which vulnerability classes relate to a control, not whether every in-scope asset was scanned:

-   **Passing** is reserved for verified per-control assessments without conflicting evidence, so controls without open tickets start in **Needs evidence**.
-   Recording **Implemented** or **Not applicable** evidence moves a non-failing control to **Met by evidence**.

### How does selecting standards affect scan pages and PDF reports?

Selecting standards under **Compliance › Standards** restricts scan pages and standards PDF reports to your organisation's chosen frameworks:

-   A scan's **Standards** tab and **PDF → Standards Report** dialog list only selected standards supported by that profile (**Supported scan profiles**).
-   With no selection (or after **Clear selection** and **Save**), scans display an empty state linking to **Compliance › Standards**.

### Can AI agents and automation scripts query compliance status and save evidence?

Yes. Authenticated GraphQL operations and six Ostorlab MCP server tools expose the catalogue, control statuses, and versioned evidence:

-   `READ` credentials (`admin`, `user`, `reader`) call `list_standards`, `get_standard`, `get_compliance_status`, and `list_control_evidence`; scanning-scoped API keys (`attack_surface_auditor`, `security_auditor`) carry no compliance scope and are rejected.
-   `WRITE` credentials (`admin`, `user`) call `update_organisation_standards` and `save_control_evidence`, recording `"API key"` or the user email in **Previous versions**.
