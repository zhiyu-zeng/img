---
title: Approval of actions for Ticket Agents
source: https://blog.ostorlab.co/approval-of-actions-for-ticket-agents.html
source_host: blog.ostorlab.co
clip_date: 2026-12-22T16:14:38+08:00
trace_id: 98b0fb13-ecf5-4b8c-80a3-88b0f4c25da8
content_hash: bd5429d1af938465ff640bed2f87b632566240f2ab33284fac808779d3705058
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43e75244-d011-817a-a1ee-c80b413e741c
ioc: null
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6be8f1d80a3a403f.png)

**Approval of actions for Ticket Agents** lets organisation administrators require human sign-off before an AI remediation Ticket Agent pushes branches, opens pull requests, or writes to external tools. **Approval of actions** defaults to **Run without asking**. Selecting an ask mode pauses gated actions and surfaces **Approvals**, **Approve all**, and **Run history** on the ticket's **Agent** tab.

## Why do remediation Ticket Agents need an approval pause before write actions?

Security teams connect Ticket Agents to source repositories and issue trackers through Model Context Protocol (MCP) servers to draft patches and update remediation records. Without an execution pause and a ticket workspace, automating write access creates three operational gaps:

-   **Unchecked external writes:** Ticket Agents default to running without asking, letting connected repository or tracker tools push branches, open pull requests, or create external records before human review.
-   **Prompt rules versus execution pauses:** System prompts depend on model compliance rather than halting execution, whereas removing write tools forces engineers to copy patches manually.
-   **Hidden execution records:** Each Ticket Agent run uses a hidden scan record omitted from **Scans**, which can sit outside a ticket reviewer's direct scan permissions.

To configure human sign-off today, [open AI Agents in Ostorlab](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=ticket-agent-approval-launch) or [read the Approve the actions of an AI agent tutorial](https://docs.ostorlab.co/tutorials/approve_agent_actions.html?utm_source=blog&utm_medium=article&utm_campaign=ticket-agent-approval-launch).

## What does Approval of actions for Ticket Agents do?

**Approval of actions for Ticket Agents** is a per-agent setting under **Agents > AI Agents** paired with a dedicated **Agent** tab on Ostorlab remediation tickets. Administrators choose whether each Ticket Agent executes risky actions autonomously or pauses for an authorised teammate on the ticket to decide.

Under **Agent Details** in the Ticket Agent form, **Approval of actions** offers three modes governing gated actions and 24-hour timeouts:

| Mode in **Agent Details** | GraphQL value | Behaviour on gated actions |
| --- | --- | --- |
| **Run without asking** | `AUTO_APPROVE` | Default on new and existing Ticket Agents; executes risky actions autonomously without creating approval requests. |
| **Ask me, block if no answer** | `FAIL_CLOSED` | Pauses up to 24 hours; if nobody answers before timeout, the action does not run. |
| **Ask me, run if no answer** | `FAIL_OPEN` | Pauses up to 24 hours; if nobody answers before timeout, proceeds on the agent's judgment. |

Target-scope questions follow a stricter rule in both ask modes. If nobody answers within 24 hours whether a target is in scope, the agent treats it as out of scope. Administrators can set **Approval of actions** on custom agents or **Agent templates** (**Vulnerability Fixing**, **Fix Verification**, **Vulnerability Triage**, and **Compliance**).

## How do requests pause execution and surface on the ticket Agent tab?

When a Ticket Agent in an ask mode reaches a gated action, Ostorlab records the request on the ticket run, notifies eligible teammates, and pauses the run until someone answers on the ticket page.

flowchart TB A\["Admin sets Approval of actions: Ask me, block if no answer or Ask me, run if no answer"\] --> B\["Ticket Agent runs on a ticket and reaches a gated write, destructive, or ambiguous action"\] B --> C\["Ticket header shows Waiting for your answer + in-app warning and 5-language email"\] C --> D{"Decision in Agent > Approvals within 24 hours?"} D -- "Approve / Approve all" --> E\["Agent runs the action and repeats it on the same target in that run"\] D -- "Deny or Send reply" --> F\["Action does not run; agent respects refusal or reconsiders with your guidance"\] D -- "No answer (24h timeout)" --> G\["Block-if-no-answer skips the action; Run-if-no-answer proceeds except on target-scope questions"\] classDef brand fill:#0b2b36,stroke:#438cb2,color:#ffffff,stroke-width:1px; class A,B,C,D,E,F,G brand;

Four mechanisms control how requests are raised, scoped, routed, and shown on the ticket:

-   **Selective request triggers:** The agent asks before external writes, destructive actions, or out-of-scope targets, and when context is missing. **Approval of actions** does not pause routine read calls.
-   **Same-action, same-target repeat scope:** Approving a request authorises repeats of that action on the same target during that run. Another action, target, or run asks again.
-   **Ticket Agent tab and header chip:** Tickets where an agent is assigned or has run show **Agent** between **Conversations** and **Scans**. Waiting requests add a **Waiting for your answer** header chip.
-   **Ticket-scoped notifications:** Active **admin** and **user** members with ticket access receive an English in-app warning and a localised email (`en`, `fr`, `es`, `ja`, `zh-hans`) linking to `?tab=agent`. Notifications throttle to 10-minute intervals per user and ticket.

## How do you configure Approval of actions and answer a Ticket Agent request?

Configure human sign-off on a remediation agent, such as a **Vulnerability Fixing** agent patching `acme/payments-api`, in five steps:

1.  **Open AI Agents.** Under **Automation & AI** in the left navigation, expand **Agents** and select **AI Agents** to view **My agents** and **Agent templates**.
2.  **Select an ask mode.** Click **New Agent**, **Use template**, or **Edit**. Under **Approval of actions** in **Agent Details**, choose **Ask me, block if no answer** or **Ask me, run if no answer**.
3.  **Save the agent.** Confirm **AI Model** (**Model key** or **Prepaid**), optional **Memory**, **Skills**, **MCP Servers**, and **When it runs** (**Rules**), then click **Create Agent** or **Save Changes**.
4.  **Open the ticket Agent tab.** Open the `?tab=agent` link from the notification email, or open the ticket showing **Waiting for your answer**, and select **Agent > Approvals**.
5.  **Answer or approve all.** Expand **Show details** if needed, then click **Approve** or **Deny**, or click **Add a message**, type guidance in **Message to the agent (optional)**, and click **Send reply**. For multiple cards, click **Approve all** and confirm in **Approve all waiting requests?** (Figure 1).

![Approve all waiting requests confirmation modal with Cancel and Approve all buttons](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8ad1a38891cde02d.jpg "Figure 1: The Approve all waiting requests? confirmation dialog in Approvals, letting an authorised admin or user approve every waiting request together. Demonstration data.")

Figure 1: The Approve all waiting requests? confirmation dialog in Approvals, letting an authorised admin or user approve every waiting request together. Demonstration data.

Typing inside **Message to the agent (optional)** disables **Approve** because approvals take no message. **Deny** sends your text as **Reason**, while **Send reply** sends guidance without approving the action.

## What do request groups, status chips, and Run history columns mean on the Agent tab?

Inside **Agent**, the sidebar switches between **Approvals** (10-second polling) and **Run history** (15-second polling). Each group, chip, and column shows current state and actions:

| Section or label | Where it appears | Meaning and reviewer action |
| --- | --- | --- |
| **Waiting for your answer** | Header chip and top of **Approvals** | Pending requests on a running agent that polled within the last 90 seconds; ready for **Approve**, **Deny**, **Send reply**, or **Approve all**. |
| **No longer waiting** | Middle of **Approvals** | Pending requests whose run ended or whose agent has not polled for more than 90 seconds; answers are disabled because the agent stopped waiting. |
| **Approved** / **Denied** / **Replied** | **History** in **Approvals** | Completed decisions showing denial text under **Reason** and guidance under **Reply**. |
| **Cancelled** | **History** in **Approvals** | Timed-out requests; shown as **Cancelled** on the ticket **Agent** tab (and **Timed out** on a scan's **Approvals** tab). |
| **Run history** | Ticket **Agent** sidebar | Lists 20 runs per page (**Load older runs**) with **Run ID**, **Agent**, **Status** (**Queued**, **Running**, **Completed**, **Failed**, **Stopped**, **Unknown**), timestamps, **Error**, and **Scan**. |
| **View scan** | **Scan** column in **Run history** | Opens the compact **Agent execution** view (`?ticketAgentRun=true`) via ticket access; **Completed** confirms execution rather than vulnerability remediation. |

## What plans, permissions, and scope limits apply to Approval of actions for Ticket Agents?

**Approval of actions for Ticket Agents** and the ticket **Agent** tab are included with no add-on and no extra configuration fee for organisations with Ticket Agents enabled. Runs use a BYOK **Model key** (zero scan credits spent) or **Prepaid** Ostorlab models (reserving scan credits and refunding unused scan credits on completion). Five rules cover the default mode, permissions, API surface, notifications, and audit trail:

-   **Default mode on agents:** **Approval of actions** defaults to **Run without asking** (`AUTO_APPROVE`), so existing Ticket Agents run autonomously until an administrator edits them.
-   **Role permissions and ticket access:** **Admin** members manage Ticket Agents. Signed-in **admin** and **user** members with ticket access answer requests without direct hidden-scan access, while **reader** members view without answer permissions.
-   **GraphQL versus MCP, Copilot, and API keys:** GraphQL exposes `approvalMode`, `ticketHumanInputRequests`, and `answerHumanInputRequest`. API keys cannot answer requests, and `ai_remediation_*` MCP and Ostorlab Copilot tools omit `approval_mode` and human input tools today.
-   **Notification privacy and channels:** Notification emails omit agent-written text, bypass email opt-out while a run waits, throttle to 10 minutes per user and ticket, and skip Slack.
-   **Audit log and summary cards:** Each **Approve**, **Deny**, **Send reply**, and **Approve all** action writes an organisation audit log entry on the ticket. **Approval of actions** is edited in the Ticket Agent form rather than shown on the summary card.

## How do you get started with Approval of actions for Ticket Agents?

Sign in as an organisation administrator and [configure Approval of actions on a Ticket Agent in Ostorlab](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=ticket-agent-approval-launch) under **Agents > AI Agents**. Choose **Ask me, block if no answer** or **Ask me, run if no answer** before enabling repository or tracker write rules.

For request-answering details and GraphQL examples, [read the Approve the actions of an AI agent tutorial](https://docs.ostorlab.co/tutorials/approve_agent_actions.html?utm_source=blog&utm_medium=article&utm_campaign=ticket-agent-approval-launch) and [review the Ticket Agent setup guide](https://docs.ostorlab.co/ai_agents/ticket_agent.html?utm_source=blog&utm_medium=article&utm_campaign=ticket-agent-approval-launch). To explore all 14 updates from this release window, [read the Early December 2026 changelog](https://blog.ostorlab.co/changelog-2026-12-09-december.html).

## Frequently asked questions

### Does Approval of actions pause existing Ticket Agents automatically?

No. **Approval of actions** defaults to **Run without asking** (`AUTO_APPROVE`), keeping existing remediation workflows unchanged until an administrator opts in:

-   Existing and newly created Ticket Agents run without pausing unless edited under **Agents > AI Agents**.
-   Selecting **Ask me, block if no answer** or **Ask me, run if no answer** in **Agent Details** and clicking **Save Changes** enables pauses on future runs.

### Who can answer an approval request on a remediation ticket?

Signed-in **admin** and **user** members who can access the ticket can answer waiting requests in **Agent > Approvals**:

-   Authorisation checks ticket visibility (including Owner-Based RBAC ticket scope) rather than requiring direct access to the hidden execution scan.
-   Members with the **reader** role view **Approvals** and **Run history** without answer controls, and API keys cannot call `answerHumanInputRequest`.

### What happens if nobody answers a Ticket Agent request within 24 hours?

Each waiting request pauses that action for up to 24 hours before applying the agent's configured **Approval of actions** mode:

-   **Ask me, block if no answer** (`FAIL_CLOSED`) skips the gated action and lets the run finish its remaining tasks.
-   **Ask me, run if no answer** (`FAIL_OPEN`) proceeds on the agent's judgment, except on target-scope questions, which default out of scope in both modes.

### Can API keys, MCP tools, or Ostorlab Copilot configure or answer Ticket Agent approvals?

No. Answering requests requires an interactive signed-in user session, and programmatic configuration is currently scoped to GraphQL:

-   GraphQL supports `approvalMode` on Ticket Agent queries and mutations, `ticketHumanInputRequests(ticketKey)`, and `answerHumanInputRequest` for signed-in **admin** and **user** sessions.
-   API keys cannot answer approval requests, and `ai_remediation_*` MCP tools and Ostorlab Copilot tools do not expose `approval_mode` or human input requests yet.

Tags:

[Ticket Agents](https://blog.ostorlab.co/tag/ticket-agents.html), [Approval of actions](https://blog.ostorlab.co/tag/approval-of-actions.html), [AI Agents](https://blog.ostorlab.co/tag/ai-agents.html), [Remediation](https://blog.ostorlab.co/tag/remediation.html), [AppSec](https://blog.ostorlab.co/tag/appsec.html)
