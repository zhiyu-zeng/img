---
title: Triage Findings From GitHub Pull Request Comments
source: https://blog.ostorlab.co/github-pr-comment-triage.html
source_host: blog.ostorlab.co
clip_date: 2026-12-12T01:49:20+08:00
trace_id: 73eea2c7-913a-474a-ac57-66270a89ea2d
content_hash: ebdce5c350d2a56229b98eb1af307e0da20517b902151c744f513b209bcece79
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43375244-d011-81cd-b1a2-f598bc33e4e4
ioc: null
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44db71ddfa178bb7.png)

**GitHub pull request comment triage** lets developers and security engineers dismiss or reopen findings inside GitHub code review. Reply `/false_positive`, `/exception`, or `/open` with an optional reason to a line comment from **Ostorlab Security Scanner**. With custom ticket aggregation configured, Ostorlab isolates that finding in a dedicated ticket, logs the author and reason, and recomputes scan risk.

[Watch the GitHub pull request comment triage walkthrough](https://blog.ostorlab.co/static/videos/changelog/2026/december-9/github-pr-comment-triage.mp4).

GitHub pull request comment triage in 22 seconds: reply on the finding line comment in GitHub and inspect the split ticket marked False Positive in Ostorlab. Demonstration data.

## Why does pull request security review stall when triage leaves GitHub?

Inline pull request security comments catch risky code before merge, yet reviewing a false positive or an accepted risk stalls when developers must leave GitHub for another dashboard. During review, a scan can flag a test key in a fixture file or a cipher mode kept inside a compatibility test helper.

Handling that decision outside the pull request breaks code review for three mechanical reasons:

-   **Context switching interrupts review:** The reviewer who knows whether a flagged line is test data sits in the GitHub diff. Opening another console, finding the scan, and locating the ticket interrupts review.
-   **Shared tickets group multiple occurrences:** Without per-finding isolation, changing a ticket status updates every grouped occurrence of that vulnerability type rather than the single line under review.
-   **Repeated comments create noise:** When dismissed findings remain in pull request comments, later commits repost the same warning and keep raising the scan risk rating.

To configure inline commands on your repositories, [read the GitHub pull request comment triage setup guide](https://docs.ostorlab.co/integrations/github/?utm_source=blog&utm_medium=article&utm_campaign=github-pr-comment-triage-launch#triage-a-finding-from-its-pull-request-comment).

## What does GitHub pull request comment triage do?

**GitHub pull request comment triage** turns slash-command replies on **Ostorlab Security Scanner** line comments into audited, single-finding ticket updates in Ostorlab. Collaborators with repository write access reply under the scanner's line comment, and **Ostorlab Security Scanner** posts the updated ticket key on the same thread.

Each reply starts with one of three slash commands or an accepted case-insensitive alias, followed by an optional reason:

| Primary command | Accepted variants (case ignored) | Effect in Ostorlab |
| --- | --- | --- |
| `/false_positive <reason>` | `/false-positive`, `/falsepositive`, `/fp` | Moves that finding to a dedicated **False Positive** ticket and recomputes scan risk. |
| `/exception <reason>` | `/exc` | Moves that finding to a dedicated **Exception** ticket for accepted risk and recomputes scan risk. |
| `/open <reason>` | `/reopen`, `/re-open`, `/re_open` | Reopens a **False Positive** or **Exception** finding to **Open** and recomputes scan risk. |

For example, a reviewer can reply on a flagged line comment with any of the commands below:

```
/false_positive test fixture key, not packaged in production builds
/exception accepted for internal test harness cipher check
/open recheck after refactoring the encryption helper
```

## How does GitHub pull request comment triage isolate one finding and update scan risk?

GitHub delivers each new review-comment reply over a signed webhook to Ostorlab. Ostorlab checks repository permissions and ticket aggregation, splits that finding into a dedicated ticket, recomputes scan risk, and confirms the ticket key on GitHub.

flowchart TB A\["Collaborator replies /false_positive, /exception, or /open on a scanner line comment"\] --> B\["Signed GitHub webhook verifies HMAC-SHA256, author write access, and repository match"\] B --> C\["Custom ticket aggregation splits that finding by DNA into a dedicated ticket"\] C --> D\["Ticket history and organisation audit log record GitHub login, PR link, and reason"\] D --> E\["Scan risk rating recomputes and later PR scans skip dismissed findings"\] classDef brand fill:#0b2b36,stroke:#438cb2,color:#ffffff,stroke-width:1px; class A,B,C,D,E brand;

Six safeguards keep **GitHub pull request comment triage** scoped to the targeted finding and authorised reviewers:

-   **Hidden marker and signed webhook:** Each line comment posted by **Ostorlab Security Scanner** carries a trailing hidden vulnerability identifier. GitHub signs comment webhook deliveries with HMAC-SHA256 (`X-Hub-Signature-256`).
-   **Parent comment and repository check:** Ostorlab verifies that **Ostorlab Security Scanner** authored the parent comment and confirms that the finding belongs to a GitHub scan of that repository.
-   **Repository write-access check:** Ostorlab checks the commenter's GitHub collaborator permission. Collaborators with `Admin`, `Maintain`, or `Write` access can update findings, while `Read` or `Triage` roles receive a refusal reply.
-   **Single-finding split by DNA:** With custom aggregation in **Ticket Aggregation Settings**, Ostorlab splits that finding's DNA (the fingerprint matching the same finding across scans) into a dedicated ticket. Sibling occurrences keep their existing ticket and status.
-   **Ticket history and audit log:** Both the ticket timeline and **Audit Logs** record the commenter's `@<login>` GitHub handle, the pull request link, and the optional reason.
-   **Risk recomputation and comment suppression:** Ostorlab recomputes each linked scan's risk rating without **False Positive** and **Exception** findings. Subsequent pull request scans preserve the dismissed status and skip commenting on that finding.

## How do you triage a finding from a GitHub pull request comment?

You can dismiss or reopen an inline finding during pull request review in four steps, illustrated on the `com.example.triage` project from the documentation:

1.  **Open the scanner's line comment.** When an Ostorlab GitHub Actions workflow finishes scanning a pull request, **Ostorlab Security Scanner** comments on affected lines. In Figure 1, the scanner flags `Cipher.getInstance("AES/ECB/PKCS5Padding")` in `CryptoUtil.java` as `Cryptographic Vulnerability: Insecure mode`.
2.  **Reply with a slash command.** In the reply box under that line comment, enter `/false_positive`, `/exception`, or `/open` (or `/fp`, `/exc`, `/reopen`) with an optional reason. In Figure 1, the author replies `/false_positive test`.
3.  **Read the ticket key on the thread.** **Ostorlab Security Scanner** replies on the same review thread with the updated status and ticket key, here `Marked as false positive in Ostorlab (1ai-7).`.
4.  **Inspect the dedicated ticket in Ostorlab.** Open **Remediation > Tickets** to view ticket `#1ai-7` (Figure 2). The ticket carries the **False Positive** badge, records the split from ticket `1ai-5`, and logs the GitHub login, pull request URL, and reason.

![Ostorlab Security Scanner comment on CryptoUtil.java with a /false\_positive reply and ticket confirmation](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/57c33ca83e6fdeb9.png "Figure 1: Replying /false_positive on a line comment posted by Ostorlab Security Scanner and receiving the ticket confirmation on the thread. Demonstration data.")

Figure 1: Replying /false_positive on a line comment posted by Ostorlab Security Scanner and receiving the ticket confirmation on the thread. Demonstration data.

![Ostorlab ticket #1ai-7 for com.example.triage marked False Positive after splitting from grouped ticket 1ai-5](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8119205ab2837c7d.png "Figure 2: Dedicated ticket #1ai-7 in Ostorlab marked False Positive after splitting from ticket 1ai-5. Demonstration data.")

Figure 2: Dedicated ticket #1ai-7 in Ostorlab marked False Positive after splitting from ticket 1ai-5. Demonstration data.

## What do the scanner replies on the pull request thread mean?

Every recognised command reply on a line comment posted by **Ostorlab Security Scanner** returns either a status confirmation or a refusal explaining what to do:

| Reply from Ostorlab Security Scanner | Meaning and next step |
| --- | --- |
| `Marked as false positive in Ostorlab (<KEY>).` | Finding moved to ticket `<KEY>` as **False Positive**; scan risk recomputed. |
| `Marked as exception in Ostorlab (<KEY>).` | Finding moved to ticket `<KEY>` as **Exception**; scan risk recomputed. |
| `Marked as reopened in Ostorlab (<KEY>).` | Dismissed finding on ticket `<KEY>` returned to **Open**; scan risk recomputed. |
| `@<login> needs write access to this repository to triage Ostorlab findings.` | Commenter lacks `Admin`, `Maintain`, or `Write` access on GitHub. Ask a collaborator with write access to reply. |
| `Triage from pull request comments only changes one finding with custom ticket aggregation, which this organisation does not use. Please triage this finding in Ostorlab.` | Custom ticket aggregation is off. Configure **Ticket Aggregation Settings** under **Remediation > Settings**, or triage in Ostorlab. |
| `This finding is already marked as false positive in Ostorlab.` | Ticket already holds the requested status (same pattern for `exception`). |
| `This finding is not dismissed in Ostorlab: there is nothing to reopen.` | `/open` applies to **False Positive** or **Exception** findings; active findings need no change. |
| `This finding has no ticket in Ostorlab yet. Please try again once the scan is processed.` | Post-processing has not created the ticket yet. Reply again in a few minutes. |
| `This finding could not be found in Ostorlab.` | Finding is not from a GitHub scan of this repository. Triage in Ostorlab. |

## What do you need before using GitHub pull request comment triage?

Check three prerequisites and review the scope limits before using **GitHub pull request comment triage**:

-   **GitHub App and workflow:** Install the **Ostorlab Security Scanner** GitHub App with **Read & Write** pull request access and **Metadata** access. Pair the app with an Ostorlab GitHub Actions workflow (`Ostorlab/ostorlab_actions`) on pull requests.
-   **Repository write access:** The commenter needs the `Admin`, `Maintain`, or `Write` role on that GitHub repository.
-   **Configured custom ticket aggregation:** Configure ticket aggregation under **Remediation > Settings** (**Ticket Aggregation Settings**, enabled by default on new organisations; see [how ticket aggregation works](https://docs.ostorlab.co/tutorials/how_ticket_aggregation_works.html?utm_source=blog&utm_medium=article&utm_campaign=github-pr-comment-triage-launch)). Without custom ticket aggregation, changing status affects the whole ticket, so the scanner refuses the command.
-   **Supported replies:** Triage processes new human replies starting with a command on a line comment from **Ostorlab Security Scanner**. Bot replies, edited comments, non-command replies, and summary comment replies are ignored.
-   **Platform and status limits:** Commands do not mark findings **Fixed**, edit priority or custom risk rating, or assign tickets. Forked pull requests are not scanned because GitHub withholds secrets, and commands do not cover GitLab, Bitbucket, or Azure DevOps.
-   **Plan coverage:** **GitHub pull request comment triage** comes with Ostorlab's GitHub integration, needing no add-on, no AI provider, and zero scan credits per reply.

## How do you get started with GitHub pull request comment triage?

Install the [Ostorlab Security Scanner GitHub App on GitHub Marketplace](https://github.com/marketplace/ostorlab-security-scanner) and review your grouping rules in [Ticket Aggregation Settings](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=github-pr-comment-triage-launch) under **Remediation > Settings**. Then reply `/false_positive`, `/exception`, or `/open` on a pull request line comment.

For workflow YAML templates and setup steps, [read the GitHub pull request comment triage guide](https://docs.ostorlab.co/integrations/github/?utm_source=blog&utm_medium=article&utm_campaign=github-pr-comment-triage-launch#triage-a-finding-from-its-pull-request-comment). To see the other eleven updates shipped in the same release window, [read the December 9, 2026 changelog](https://blog.ostorlab.co/changelog-2026-12-09-december.html).

## Frequently asked questions

### Does dismissing one finding on a pull request dismiss other findings of the same vulnerability type?

No. **GitHub pull request comment triage** isolates the single finding you replied to:

-   Custom ticket aggregation splits that finding's DNA into a dedicated remediation ticket.
-   Sibling findings of the same vulnerability category in other files or assets keep their existing ticket and status.
-   If custom ticket aggregation is not configured, the scanner refuses the command rather than changing the shared ticket.

### Does Ostorlab Security Scanner comment on a dismissed finding again on later commits?

No. Once a finding is marked **False Positive** or **Exception**, subsequent pull request scans suppress that finding:

-   Later scans match the finding by DNA and preserve its **False Positive** or **Exception** ticket status.
-   **Ostorlab Security Scanner** omits **False Positive** and **Exception** findings from both the pull request summary table and inline review comments.
-   Reply `/open` (or `/reopen`) on the thread to make the finding active again.

### Can a contributor without repository write access dismiss or reopen findings from comments?

No. **Ostorlab Security Scanner** checks the commenter's GitHub collaborator permission before changing any ticket:

-   Collaborators with the `Admin`, `Maintain`, or `Write` role on the GitHub repository can dismiss or reopen findings.
-   Replies from accounts with `Read` or `Triage` access receive `@<login> needs write access to this repository to triage Ostorlab findings.` and leave the ticket unchanged.

### Can GitHub pull request comment triage mark a finding as Fixed or run outside GitHub?

No. **GitHub pull request comment triage** covers dismissal and reopening on GitHub pull request line comments:

-   Commands set **False Positive**, **Exception**, or **Open**; marking a ticket **Fixed**, editing priority, or running **Verify Fix** happens in Ostorlab or on later scans.
-   Slash commands apply to GitHub pull requests using **Ostorlab Security Scanner** and do not apply to GitLab, Bitbucket, or Azure DevOps.

Tags:

[GitHub](https://blog.ostorlab.co/tag/github.html), [Pull Request Security](https://blog.ostorlab.co/tag/pull-request-security.html), [DevSecOps](https://blog.ostorlab.co/tag/devsecops.html), [Vulnerability Triage](https://blog.ostorlab.co/tag/vulnerability-triage.html), [Source Code Security](https://blog.ostorlab.co/tag/source-code-security.html), [CI/CD](https://blog.ostorlab.co/tag/cicd.html)
