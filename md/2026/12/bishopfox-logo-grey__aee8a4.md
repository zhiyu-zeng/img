---
title: bishopfox-logo-grey
source: https://bishopfox.com/blog/snowflake-security-assessment-methodology-detections-controls
source_host: bishopfox.com
clip_date: 2026-12-17T08:41:38+08:00
trace_id: d48f6306-6aaa-4fce-8ff5-9ace253416ab
content_hash: 19bcdd709edaa24641296a47212a1fa96ad6663e62885d7e659849e2cd7982e2
status: synced
tags: []
series: null
feed_source: Bishop Fox
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43975244-d011-81cb-b8dc-dd2985a6a618
ioc: null
---

> **
> 
> ##### TL;DR
> 
> **
> 
> -   **The engagement**: Bishop Fox assessed the security of a customer’s Snowflake account. During the work, we found that existing public resources were either defender-focused (threat-hunting guides, blue-team playbooks) or vendor documentation, with little written for a security assessor approaching Snowflake from the outside.
> -   **What we built**: A comprehensive Snowflake security testing methodology and threat model, mapped to MITRE ATT&CK, with threat-hunting queries that work for both offensive validation and defensive monitoring.
> -   **What we found**: Snowflake’s defaults are genuinely strong. Network policies, role-based access control, and least-privilege boundaries kicked in repeatedly during testing. The gap isn’t the platform; it’s how customers configure it.
> -   **Why we’re publishing:** The 2024 Snowflake customer breach campaign made clear that misconfigured customer accounts, not the platform itself, are the path attackers take. We want this guide in the hands of the administrators who defend them.
> -   **Available in English and Spanish.** Making this research accessible to the Spanish-speaking security community was a priority from the start. Publishing in both languages allows us to share what we learned with a broader community of security practitioners.

A request for access to Snowflake usually starts with a good reason. An analyst needs customer data for a report. An application needs to load new records overnight. An administrator grants the permissions, the report runs, and the team moves on. Six months later, the report can still tell you whether the analyst has enough access to do the job. It tells you very little about what *else* that analyst can reach or if that analyst still needs the access.

That is the target question behind many assessments we conduct in customers’ Snowflake environments. If a malicious attacker got ahold of user’s Snowflake credentials, what data could they read? Could they move it outside the account? Where would the customer’s controls stop them?

We found detailed documentation for Snowflake administrators and threat-hunting guides for defenders investigating suspicious activity. However, we found less written for the person sitting where we typically are, with a working login and a customer asking how far it would go, so we developed [a testing methodology and threat model guide](https://bishopfox.com/resources/snowflake-security-testing-guide). Before we get into that, let’s start with understanding the basics of Snowflake.

## What is Snowflake?

[Snowflake](https://www.snowflake.com/en/product/platform/) is a cloud-native data platform that delivers data warehousing, data lakes, data sharing, and analytics as a managed software-as-a-service (SaaS) on top of AWS, Azure, and Google Cloud. Its architecture separates storage from compute: data lives in cloud object storage while independent *virtual warehouses* handle query execution, and access is governed through a hierarchical role-based access control (RBAC) model with first-class support for network policies, masking, and row-level security.

Because Snowflake routinely stores enterprise-scale PII, financials, telemetry, and ML feature sets, an individual customer account often represents one of the highest-value single-target data concentrations in a customer’s environment.

## How Snowflake Works

Four aspects of Snowflake’s architecture shape what we can test when given customer credentials:

1.  **Account as the trust boundary.** A Snowflake account is the customer-scoped tenancy. Everything (users, roles, warehouses, databases, shares) lives inside it. This is the shared responsibility line: Snowflake Inc. secures the platform; the customer secures the account.
2.  **Separation of storage and** compute. Data is stored in managed cloud object storage; virtual warehouses are the compute clusters that execute queries against it. Warehouses can be spun up, suspended, and scaled independently. From a security perspective, compute identity (the warehouse’s owning role) is what matters for authorization, not storage identity.
3.  **Role-based access control, hierarchical.** Privileges are granted to roles. Roles are granted to users (and to other roles). ACCOUNTADMIN, SECURITYADMIN, USERADMIN, SYSADMIN, and PUBLIC are built-in; custom roles inherit via grant chains. Over-privileged custom roles and overly broad grants to PUBLIC are common misconfiguration patterns.
4.  **Authentication methods.** Snowflake supports username/password, MFA, SSO via SAML, SCIM provisioning, key-pair authentication, and OAuth. Snowflake began phasing out password-only auth in Sep 2025 and completed the [Phase 3 block](https://docs.snowflake.com/en/user-guide/security-mfa-rollout) in Oct 2026. This shifts current residual risk from “MFA not enabled” to “service-account key sprawl, SSO claim misconfig, and admin-session network-policy gaps” — the attack surface tested below.

*External identities pass through authentication, network policies, RBAC and virtual warehouses to reach databases and internal stages. Partner data shares bypass that path. COPY INTO to external stages is the exfiltration pivot. External Partner Shares Human Users Service Accounts Snowflake Account — customer trust boundary Authentication password / MFA / SSO key-pair / OAuth Network Policies Hierarchical RBAC ACCOUNTADMIN · SECURITYADMIN SYSADMIN · USERADMIN PUBLIC Virtual Warehouses Databases / Schemas / Tables \+ Masking · Row Policies Internal Stages External Stages S3 · GCS · Azure Blob UI / JDBC / ODBC key-pair / OAuth Data Share COPY INTO · exfiltration pivot External identities pass through authentication, network policies, RBAC and virtual warehouses to reach databases and internal stages. Partner data shares bypass that path. COPY INTO to external stages is the exfiltration pivot. External Partner Shares Human Users Service Accounts Snowflake Account — customer trust boundary Authentication password / MFA / SSO key-pair / OAuth Network Policies Hierarchical RBAC ACCOUNTADMIN · SECURITYADMIN SYSADMIN · USERADMIN PUBLIC Virtual Warehouses Databases / Schemas / Tables \+ Masking · Row Policies Internal Stages External Stages S3 · GCS · Azure Blob UI / JDBC / ODBC key-pair / OAuth Data Share COPY INTO · exfiltration pivot*

*Figure 1*. Snowflake account trust boundary and attack-surface overview.

## Why Snowflake Security Matters

When someone attempts to sign into a Snowflake account, authentication requirements and network policies determine whether they can connect. Once connected, the privileges available to that user determine which data they can access and what they can do with it because companies keep so much data in their Snowflake tenant, it is a high value target. The distinction became especially important in 2024, when attackers began signing into Snowflake customer accounts with stolen credentials.

The [2024 Snowflake customer breach](https://cloudsecurityalliance.org/blog/2025/05/07/unpacking-the-2024-snowflake-data-breach) campaign is the clearest recent illustration. The Mandiant-tracked threat actor UNC5537 used credentials harvested from infostealer logs to authenticate to Snowflake customer accounts, then exfiltrated data at scale. The campaign affected hundreds of organizations; AT&T, Ticketmaster/Live Nation, Santander, and Advance Auto Parts are among those who publicly disclosed related breaches. The common factor wasn’t a Snowflake platform vulnerability though. It was customer accounts configured without MFA and without network policies, against which stolen credentials allowed attackers to exploit this vulnerable configuration.

*-   01
    
    Infostealer-infected developer / contractor laptop
    
    VidarRISEPROLummaC2
    
-   02
    
    Stealer logs listed on underground forums
    
-   03
    
    UNC5537 harvests Snowflake credentials
    
-   04
    
    Snowflake account: password-only
    
    No MFANo network policy
    
-   05
    
    Mass data unload
    
    `COPY INTO` external stage
    
-   06
    
    Extortion / resale: ~165 tenants affected
    
    AT&TTicketmasterSantanderAdvance Auto Partset al.
    *

*Figure 2*. UNC5537 kill chain. Infostealer-harvested credentials → single-factor Snowflake login → mass unload.

## What We Find in Real Engagements

When Snowflake’s platform defaults are properly configured, they are consistently effective:

-   **Network policies worked.** A VPN client dropping which put the IP address outside of the allowlisted range is a constant reminder; access is denied cleanly. No error-message oracle, no partial failure — just rejection.
-   **Bulk exfiltration and encryption tampering were not trivial.** As a standard test user, we cannot get to the primitives an attacker would need without administrative escalation.
-   **Role grants were genuinely tight.** We routinely have to contact our customer Snowflake administrators to run commands that fall outside the roles granted to us. That’s uncommon and notable. A lot of platforms ship with over-granted default roles. Snowflake does not.
-   **The zero-trust model is** **load-bearing, not cosmetic.** Default and customer-managed roles having only the permissions needed for their intended activities is the kind of configuration hygiene that breaks other engagements.

However, what happens and what do we see when Snowflake isn’t properly configured with its defaults? We see the same handful of issues continually show up:

1.  Custom roles that accumulate grants over time. No one remembers why `SALES_ANALYST` has `CREATE STAGE`.
2.  Network policies configured for the account but not enforced on `ACCOUNTADMIN` -scoped sessions.
3.  External stages pointing at S3 buckets in accounts no one recognizes anymore.
4.  Service users that outlived the humans who created them, still running on password auth with a role no one has reviewed in two years.
5.  Grants to PUBLIC that someone added ‘temporarily’ three years ago to debug a shared view, and that effectively made that view world-readable inside the account.

## Prevention & Detection

The following controls are what we recommend and verify on any Snowflake assessment. Most are in the product; none are enforced by default account wide.

### Authentication

-   **Require MFA across all three authentication paths — local, SSO-federated, and service.** Snowflake’s 2026 Phase 3 rollout blocks password-only login platform-wide, but SSO users inherit MFA from the IdP’s assertion (verify at Okta / Entra / Ping) and SERVICE-type users should be on key-pair or OAuth, never password.
-   Use SSO / SCIM for lifecycle management — stale local users are one of the most common findings.
-   Use key-pair authentication for service accounts, rotate the keys, and scope service-account roles narrowly.

### Network policies

-   Apply account-level **and** user-level network policies. Account-level alone is not sufficient for high-privilege roles.
-   Use Snowflake PrivateLink (AWS PrivateLink / Azure Private Link) where the traffic pattern allows — it removes the public endpoint entirely for that account.

### Role design

-   `ACCOUNTADMIN` and `SECURITYADMIN` should have a minimum number of users, each with MFA, and should not be used for day-to-day work.
-   Custom roles should follow least privilege. Grants to `PUBLIC` should be audited on a schedule — `PUBLIC` is automatically granted to every user.
-   Separate the human identity from the role used for elevated actions — role switching rather than role accumulation.

### Data exfiltration controls

-   Restrict `CREATE STAGE`, and especially unmanaged external stages. An attacker-controlled stage is the exfiltration pivot.
-   Monitor COPY INTO <location> statements with `ACCESS_HISTORY`.
-   Apply masking policies and row-access policies for regulated data classes so that even a compromised role is throttled.

### Monitoring queries

[The guide](https://bishopfox.com/resources/snowflake-security-testing-guide) ships dozens of these here are four we lean on first when performing Snowflake assessments, all running against `SNOWFLAKE.ACCOUNT_USAGE` views.

**1\. Password-only logins — the UNC5537 IoC.** Surfaces every successful interactive login that used a password with no second factor. In 2024 this was the entire campaign. Run it weekly.

```sql
SELECT user_name, client_ip, reported_client_type, event_timestamp 
FROM snowflake.account_usage.login_history 
WHERE is_success = 'YES' 
  AND first_authentication_factor = 'PASSWORD' 
  AND second_authentication_factor IS NULL 
  AND event_timestamp >= DATEADD('day', -30, CURRENT_TIMESTAMP()) 
ORDER BY event_timestamp DESC; 
```

**2\. COPY INTO to external destinations — the exfiltration IoC.** Flags any COPY INTO whose target looks like a non-Snowflake URL. Catches external-stage exfiltration and many direct-to-S3/GCS/Azure data endpoints.

```sql
SELECT user_name, role_name, query_text, start_time, rows_unloaded 
FROM snowflake.account_usage.query_history 
WHERE CONTAINS(query_text, 'COPY INTO') 
  AND ( 
       CONTAINS(query_text, 's3://') 
    OR CONTAINS(query_text, 'gcs://') 
    OR CONTAINS(query_text, 'azure://') 
    OR CONTAINS(query_text, 'http') 
  ) 
  AND start_time >= DATEADD('day', -90, CURRENT_TIMESTAMP()) 
ORDER BY start_time DESC; 
```

**3\. Escalation paths to ACCOUNTADMIN / SECURITYADMIN / SYSADMIN.** Walks role-to-role grants to find any role that either directly or through a hop reaches an admin role. Run regularly — this is the cheapest way to catch RBAC drift.

```sql
SELECT 
    r1.grantee_name AS receiving_role, 
    r1.name         AS granted_role, 
    r2.name         AS ultimate_admin_role 
FROM snowflake.account_usage.grants_to_roles r1 
JOIN snowflake.account_usage.grants_to_roles r2 
  ON r1.name = r2.grantee_name 
WHERE r2.name IN ('ACCOUNTADMIN', 'SECURITYADMIN', 'SYSADMIN') 
  AND r1.privilege = 'USAGE' 
  AND r2.privilege = 'USAGE' 
  AND r1.deleted_on IS NULL 
  AND r2.deleted_on IS NULL; 
```

**4\. Non-MFA users still** **logging in (post-mandatory-MFA residual risk).** Find any account that doesn’t have MFA enabled. The only accounts that should still be logging in without MFA are properly-provisioned SERVICE accounts using key-pair / OAuth (which show as has_mfa = 'false' because MFA doesn’t apply). Any PERSON-type result here is a Phase 3 violation; any `SERVICE` result still using password-auth needs immediate migration

```sql
SELECT name, 
       type, 
       has_mfa, 
       default_role, 
       last_success_login, 
       DATEDIFF('day', last_success_login, CURRENT_TIMESTAMP()) AS days_since_login 
FROM snowflake.account_usage.users 
WHERE deleted_on IS NULL 
  AND disabled = 'false' 
  AND has_mfa = 'false' 
  AND last_success_login >= DATEADD('day', -30, CURRENT_TIMESTAMP()) 
ORDER BY last_success_login DESC; 
```

[The full guide](https://bishopfox.com/resources/snowflake-security-testing-guide) includes queries for authentication-method review, brute-force (ATT&CK T1110) detection, anomalous-IP / GeoIP login patterns, password-policy review, network-policy coverage gaps, external-stage URL auditing, data-transfer history review, and persistence detection for admin-role grants — among others. Additional tables covered include `SESSIONS` (long-lived or unusual-client sessions), `ACCESS_HISTORY` (which roles touched which objects), `DATA_TRANSFER_HISTORY`, and `EXTERNAL_ACCESS_HISTORY`.

## How to Use the Snowflake Testing Guide

Security assessors can use the below table to evaluate what a Snowflake role allows and whether its privileges fit its business purpose. Defenders can use the same scenarios to evaluate what Snowflake records and whether their monitoring would flag activity that warrants investigation.

For example, an assessor can identify which tables and views an analyst role can discover and verify which ones it can read. A defender can review Snowflake’s query history for the same activity and consider whether it fits the analyst’s usual reporting work. The table below pairs each use case with an assessment objective and a corresponding defensive check, from selecting scenarios during threat modeling to identifying gaps in detection.

|     |     |     |
| --- | --- | --- |
| **Use case** | **Offensive reader** | **Defensive reader** |
| Threat modeling a Snowflake account | Map attacker paths for engagement scoping | Build baseline monitoring, prioritize controls |
| Enumeration | Harvest accessible objects with least-privilege roles | Detect same enumeration in QUERY_HISTORY |
| Privilege escalation | Abuse grant chains and role activation patterns | Alert on unexpected grant changes |
| Exfiltration | Test COPY INTO to attacker-controlled stage | Detect stage changes and bulk unloads |
| Persistence | Create scheduled tasks / stored procedures | Audit task and procedure creation |
| Detection evasion | Understand which actions are logged and which are not | Close the logging gaps |

## Closing Thoughts

A Snowflake assessment establishes what a role can access at the time of testing. A new grant can change that answer the next day. By scheduling selected queries from the guide, administrators can compare current permissions with the assessment baseline, while defenders can review unusual sign-ins and data transfers for potential indicators of compromise. A change may be expected, but catching it early gives the team a chance to confirm why it was made and whether it still serves a business need.

The guide builds on threat-hunting research that other practitioners have shared publicly. Publishing it in English and Spanish continues that tradition and gives more assessors, administrators, and defenders access to a methodology they can adapt to their own Snowflake environments.

Get the full methodology, MITRE mappings, and hunting queries in the [Snowflake Security Testing Guide](https://bishopfox.com/resources/snowflake-security-testing-guide), and see how [Bishop Fox Cloud Penetration Testing](https://bishopfox.com/services/penetration-testing-services/cloud-penetration-testing) finds the attack paths a stolen credential would take.

![Snowflake Security Testing Guide](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/201b0d683ffc29f7.webp)

![Shad Malloy Headshot](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b3e768e56b7570ac.png)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/a10729e6ade629c7.svg)

Subscribe to our blog

Be first to learn about latest tools, advisories, and findings.
