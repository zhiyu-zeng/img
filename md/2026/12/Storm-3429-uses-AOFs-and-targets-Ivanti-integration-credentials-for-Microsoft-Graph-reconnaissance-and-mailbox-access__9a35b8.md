---
title: Storm-3429 uses AOFs and targets Ivanti integration credentials for Microsoft Graph reconnaissance and mailbox access
source: https://www.microsoft.com/en-us/security/blog/2026/12/22/storm-3429-aofs-targets-ivanti-integration-credentials-microsoft-graph-reconnaissance-mailbox-access/
source_host: www.microsoft.com
clip_date: 2026-12-24T08:20:15+08:00
trace_id: 4bb8990e-162e-4a60-a87a-3404e5a967f3
content_hash: 7c2662fd01a2be91573dedb065224aa2d08aa078b531eacece002c77f3f27085
status: synced
tags: []
series: null
feed_source: Microsoft Security Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44075244-d011-8152-b64e-e2689cc5fe26
ioc: null
---

Since December 18, 2026, Microsoft Defender Experts investigated a campaign targeting Ivanti’s service principals and application integrations normally created under Microsoft Entra ID tenants. [Ivanti has confirmed](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) that a database storing credentials that customers shared with Ivanti IT Service Management (ITSM) was accessed, and it has suspended its ITSM cloud environments while it investigates. Microsoft tracks this activity as Storm-3429, a designation for the threat actor responsible for this emerging cluster of activity and we assess that the actor used an agentic offensive framework (AOF) to automate it.

During this campaign, Defender Experts observed Storm-3429 sign in to the Entra ID tenants and, in many cases, map users, roles, and applications through Microsoft Graph, along with managed devices where the application’s permissions allowed it. Additionally, the threat actor searched mailboxes for passwords and secrets and retrieved selected messages. In some tenants, it also added client secrets and certificates to other applications and later signed in with them, and where the compromised applications had access to Azure resources, it retrieved storage account keys and Azure Kubernetes Service (AKS) cluster credentials.

Organizations should investigate and remove any unauthorized access because the affected applications are registered in their own Microsoft Entra ID tenants and cannot be disabled or have their credentials rotated by Ivanti. Microsoft Perception, our multi-agent security system, coordinates specialized security agents through ready-to-use playbooks to help defenders assess and reduce exposure to AOF-driven attacks, accelerate investigation and response, and prioritize remediation while keeping humans in control. The hunting queries, response guidance, and Microsoft Defender XDR alerts in this blog can help identify and remediate this activity.

## Attack chain overview

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b8eb952f4ffc3b11.webp)

Figure 1: Storm-3429 attack chain: Compromised Ivanti credentials enabled reconnaissance, persistence, Azure credential access, and email collection.

1.  Credential exposure: Ivanti reports that a database containing credentials that customers shared with Ivanti ITSM was accessed.
2.  Initial access: The actor signs in to Microsoft Entra ID as organizations’ Ivanti integrations by using their client secrets, from rotating cloud-hosted IP addresses. No user sign-in or multifactor authentication prompt is involved.
3.  Discovery: Microsoft Graph requests list tenant details, users, groups, directory roles, applications and service principals, and, where the application had Microsoft Intune permissions, managed devices.
4.  Persistence: The actor adds client secrets and certificates to other applications and service principals, then signs in with them.
5.  Azure credential access: Where the applications had access to Azure resources, the actor retrieved storage account keys and AKS cluster admin credentials and tried to list Key Vault secrets, keys, and certificates.
6.  Collection: The actor searches mailboxes for credential terms and retrieves selected messages by ID.

## Campaign timeline

The following timeline combines what Microsoft observed with dates from Ivanti’s security advisory. All times are in UTC.

-   December 18, 2026, 08:13: The earliest successful service principal sign-in Microsoft observed in an affected organization’s tenant, to an application named Ivanti Entra ID Connector.
-   December 18 to 21, 2026: In multiple tenants, the actor adds client secrets and certificates to other applications and in some instances, the actor later signed in with several of the added credentials.
-   December 19, 2026, 22:16 to 20, 2026 01:40: A broader sign-in wave starts and runs for about seven and a half hours, with a concentrated burst between 01:35 and 01:40 on December 20.
-   December 20, 2026: According to [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US), Ivanti begins observing activity in additional environments.
-   December 21, 2026, 03:20: Ivanti publishes its [security advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US), which states that all Ivanti ITSM cloud environments are suspended.

Across affected tenants, the actor typically moved from sign-in to reconnaissance within minutes and, in some tenants, went on to search mailboxes and retrieve messages. What the actor could reach depended on the permissions of each compromised application. For example, it used an Ivanti Entra ID Connector application to enumerate service principals and an Ivanti Service Manager application to inventory devices and Intune configuration.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d1742c31390916c8.webp)

Figure 2. Example sequence in one affected tenant, from service principal sign-in to Azure resource access. Timings vary.

### Initial Access through Ivanti applications

Ivanti IT Service Management (ITSM), [formerly Ivanti Neurons for ITSM](https://hub.ivanti.com/s/article/Ivanti-ITSM?language=en_US), connects to Microsoft 365 and Microsoft Entra ID through applications that each organization registers in its own tenant. The organization creates a client secret for each application and [stores the application’s client ID, tenant ID, and secret in Ivanti ITSM](https://docs.ivanti.com/neurons-for-itsm/admin-user-help/enu/latest/working-with-email-servers). The integrations we saw most often read a support mailbox through Microsoft Graph and turn incoming email into tickets or let analysts and users sign in to Ivanti ITSM with their organization’s accounts through OpenID Connect. [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) lists many other credentials that organizations can store in Ivanti ITSM, including client secrets for other application registrations.

Email integrations use application permissions, so the application signs in as itself, with no user, no interactive sign-in, and no multifactor authentication. Whoever holds the client secret can request an app-only token and reach anything the application is allowed to access: (1) With an application permission such as *Mail.ReadWrite*, that includes every mailbox in the organization unless access is limited, for example with role-based access control (RBAC) for Applications in Exchange Online; and (2) A single sign-on registration that holds only delegated Microsoft Graph permissions, such as *Directory.Read.All*, *User.Read*, and *User.Read.All*, can’t use them to read directory or mail data with an app-only token. If its service principal also holds a Microsoft Entra role or an RBAC for Applications role assignment in Exchange Online, that access works without a user. Be sure to check for both types of application permissions.

Because each organization registers its own copy, every tenant has its own application ID and service principal, and only the Ivanti name and purpose link them. So far, every application Microsoft has identified in this activity is a single-tenant application registered in the customer’s own tenant. Unlike a multitenant application that a vendor controls, only the organization that owns the tenant can rotate, restrict, or disable these registrations.

### Authentication from cloud-hosted infrastructure

The earliest service principal activity we recovered came onDecember 18, 2026, at 08:13 UTC. It started with credential checks against an Ivanti-linked service desk app from a cloud-hosted address. The first confirmed successful sign-in in our telemetry followed at 08:13 UTC, to an Ivanti Entra ID connector app. Over the next few hours, the activity spread to more Ivanti-linked applications, including email and single sign-on applications.

A broader sign-in wave began on December 19 at 22:16 UTC and ran for about seven and a half hours. It came from a pool of 23 IP addresses, all announced by one autonomous system and all geolocating to Hong Kong. The actor spread activity evenly across the pool, using each address against 13 to 24 tenants, which points to automated rotation rather than one main source. Addresses on commercial cloud infrastructure are easy to replace, so don’t rely on IP-based indicators alone to find this activity.

### Few failed sign-ins suggest the actor already had valid secrets

Most of the actor’s sign-in attempts succeeded, which strongly suggests that it held valid client secrets for these applications before the campaign started. Failed attempts included AADSTS7000215 (invalid client secret) and AADSTS7000222 (expired client secret) errors, which fits secrets that organizations had already replaced or that had expired. Even so, repeated failed service principal sign-ins across several applications from the same IP address are a useful early warning sign.

The sign-ins came from scripted HTTP clients, not from Ivanti software. Most used the python-requests/2.31.0 user agent, and Python-urllib/3.12 and curl/7.88.1 also appeared. These user agents are common in scripted tooling and are not unique to this actor, so we do not use them alone to identify this activity.

### Application names seen in this activity

We observed that organizations gave their own registrations display names such as “Ivanti”, “Ivanti Service Manager (ISM)”, “Ivanti ITSM Email”, and “Ivanti Entra ID Connector”. These are not a list of affected Ivanti products, so review every application whose name or purpose relates to Ivanti, and every application whose credentials you stored in Ivanti ITSM.

### Reconnaissance through Microsoft Graph

The actor used each application’s access to run reconnaissance through Microsoft Graph, and it went well beyond the usual user and group enumeration. Shortly after signing in, the actor used each compromised application’s access to map the tenant through Microsoft Graph. What it queried matched each application’s permissions. Alongside users and groups, it read directory roles and the tenant’s applications and service principals. Where the application had Microsoft Intune permissions, it also read the organization’s managed devices and Intune configuration, including application assignments, compliance policies, and deployment metadata.

The following table groups the requests we observed into the six categories that the Microsoft Graph reconnaissance query in the Advanced hunting section uses, so you can compare that query’s results with this activity.

|     |     |     |
| --- | --- | --- |
| **Category** | **What the actor requested** | **What it could reveal** |
| Tenant | Tenant ID, display name, verified domains, country or region code, and creation date | A profile of the organization and its domains. |
| Users | User counts, account status, names, email addresses, user type, licenses, job titles, and departments | Organizational context for individual identities. |
| Groups and directory objects | Group counts, group properties and memberships, and directory object lookups | Relationships between identities and groups. |
| Directory roles | Directory roles, role templates, and role members | Visibility into administrative responsibilities. |
| Applications and service principals | App IDs, owners, status, app role assignments, delegated permission grants, configured API permissions, and credential metadata | Visibility into application permissions and trust relationships. |
| Devices and Intune | Device inventory: device counts, names, operating systems and versions, models, manufacturers, compliance state, last sync time, and user principal name. Intune configuration: apps and their assignments, Win32 app content versions and file metadata, scripts, compliance policies, enrollment configurations, Intune role definitions, and remote assistance partners. | The platforms and hardware represented in the tenant. Which devices checked in recently and their associated users. How software was packaged and assigned. How administrators configured and supported devices. |

Reading credential metadata doesn’t return secret values. Microsoft Graph returns a client secret’s value only once, when the secret is created.

### Persistence through added application credentials

Between December 18 and 21, 2026, we observed the threat actor use existing application secrets to authenticate to Microsoft Entra ID and obtain app-only access tokens. The actor then used those tokens to make Microsoft Graph requests to add credentials to other applications and service principals within the same tenant. Although most requests failed, Microsoft Graph activity logs and Microsoft Entra directory audit logs confirmed successful client secret additions and certificate updates across multiple tenants. In one case, the actor successfully updated certificates after earlier attempts to add credentials failed.

By joining the *SignInActivityId* field in Microsoft Graph activity logs to the UniqueTokenIdentifier field in service principal sign-in logs, we traced nearly all successful changes to tokens issued during the original sign-ins.

The newly added secrets we could verify were set to expire in December 2028, and the certificates in January 2027. We later observed successful sign-ins from attacker-controlled infrastructure to several affected applications. The *ServicePrincipalCredentialKeyId* values in those sign-in records matched the key IDs of the newly added client secrets, which confirms that the actor set up, and used, access that doesn’t depend on the original credentials.

To separate requests made with an added certificate, check the *ClientAuthMethod* field in Microsoft Graph activity logs. It shows 1 for a client secret and 2 for a certificate.

### Mailbox search and message collection

The actor accessed email in two steps: it searched mailboxes for messages of interest and then retrieved the full content of the messages it selected.

In the first step, the actor used the compromised applications to search Microsoft 365 mailboxes through Microsoft Graph. Because these applications held application permissions to read mail, the actor could search mailboxes without signing in as any mailbox owner. It searched for credential-related terms such as password, secret, SQL, VPN, and API key, using requests like the following, where {mailbox} stands for the target mailbox address:

*GET https://graph.microsoft.com/v1.0/users/{mailbox}/messages?$search=”password” OR “secret” OR vpn OR sql OR “connection string” OR “api key” OR “passwd”&$select=subject,from,receivedDateTime,bodyPreview,hasAttachments*

Because the search terms don’t name a message property, Microsoft Graph matches them against the sender, subject, and body of each message. For each result, the request returned the subject, sender, received time, a preview of the body, and whether the message had attachments, which let the actor judge which messages were useful without opening every one. Each result also carried a message ID, which gave the actor a list of messages to retrieve. Because $search is part of the request URL, the search terms are recorded in the RequestUri field of Microsoft Graph activity logs, which the hunting queries in this blog use.

In the second step, the actor requested the selected messages by their message ID, using requests in the form *GET /users/{mailbox}/messages/{message-id}*, and retrieved the message contents, including the full message body. This is where message collection began.

The search terms point to an interest in credentials and access details, such as passwords, secrets, VPN and database details, and API keys, which the actor could use to extend its access. The sequence is consistent with an automated workflow: search broadly, pick specific messages, and then retrieve their contents.

### Activity in Azure

In a subset of affected tenants where the compromised applications also had access to Azure resources, the actor used Azure Resource Manager to discover infrastructure and inspect configuration before it called endpoints that return credentials. Its requests returned storage account access keys, which give full access to the account’s data and can be used to create shared access signature (SAS) tokens, and AKS cluster admin credentials, delivered as a kubeconfig file with cluster-admin access. The actor also listed a role assignment scoped to a Key Vault. Azure Resource Manager also accepted a request from the actor to “run a command on” “start” a virtual machine. We did not observe the command’s output, so we can’t confirm that the command ran.

Observed Azure Resource Manager operations included:

-   POST /subscriptions/{subscription}/resourceGroups/{resource-group}/providers/Microsoft.Storage/storageAccounts/{account}/listKeys
-   POST /subscriptions/{subscription}/resourceGroups/{resource-group}/providers/Microsoft.ContainerService/managedClusters/{cluster}/listClusterAdminCredential
-   GET /subscriptions/{subscription}/resourceGroups/{resource-group}/providers/Microsoft.KeyVault/vaults/{vault}/providers/Microsoft.Authorization/roleAssignments
-   POST /subscriptions/{subscription}/resourceGroups/{resource-group}/providers/Microsoft.Compute/virtualMachines/{virtual-machine}/runCommand

The actor also used scripted clients (python-requests, Python-urllib, and curl user agents) to probe Key Vault and tried to list secrets, keys, and certificates. In Key Vault logs, these requests appear as SecretList, KeyList, and CertificateList operations. List operations return names and attributes, not secret values or private keys. The probing came from the same application identity that later retrieved storage account keys and sent the virtual machine request, which ties the resource discovery to the credential access and execution attempts.

## Microsoft Perception: protect against AI-powered attacks with agentic security

[Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-overview) coordinates specialized security agents to help defenders keep pace with AI-powered attacks. Using ready-to-use playbooks directly in Microsoft Defender, security teams can assess exposure to AOFs, investigate exploitation, and prioritize actions that reduce risk.

-   **Investigate suspicious activity and accelerate response.** Use the Triage alert and Investigate attack playbooks to assess potentially malicious alerts, investigate exploitation of internet-facing applications, and determine the scope of an intrusion. These playbooks help reconstruct attack activity, identify affected assets, and recommend response actions. Investigations can be initiated through Perception or supported incidents in Microsoft Defender.
-   **Translate threat intelligence into actionable protection.** Run the Protect against a threat playbook using a threat analytics profile to evaluate relevant exposures, generate detection recommendations, and identify potential attack paths. The playbook brings together threat intelligence, reconnaissance, detection authoring, and posture prioritization to help defenders turn emerging threat information into targeted security improvements. See [Defending against ARTEX with Microsoft Perception](https://www.microsoft.com/en-us/security/blog/2026/11/29/defending-against-artex-with-microsoft-perception/) for an example of this workflow.
-   **Prioritize remediation where it matters most.** Run the Plan for posture remediation playbook to generate a prioritized remediation plan across clouds, devices, and AI, addressing the highest-risk posture gaps, including exposures targeted by threats like ARTEX.
-   **Uncover potential paths to compromise.** Run the Identify attack paths and Assess identity risks playbooks to understand how attackers could move through your Azure environment after gaining initial access and where identity exposure creates lateral movement risk.

For step-by-step guidance on running playbooks and integrating agentic security into everyday security operations, explore [Work with playbooks in Perception](https://learn.microsoft.com/en-us/security/agentic-security/agentic-security-playbooks) and the [Perception Operations Guide](https://techcommunity.microsoft.com/blog/perception-blog/from-first-alert-to-verified-outcome-how-to-operationalize-microsoft-perception/4580424).

## Mitigation and protection guidance

Microsoft recommends the following actions to investigate this activity and reduce its impact.

#### Investigate

1.  **Identify the applications to investigate.** Use the advanced hunting section of this blog to find service principals and [enterprise applications](https://learn.microsoft.com/entra/identity/enterprise-apps/view-applications-portal) that need investigation. Prioritize applications that connect third-party IT software to Microsoft Entra ID or Microsoft 365, and applications with Microsoft Graph application permissions to read mail or user data. Compare the results with each application’s expected behavior before concluding that it was compromised.
2.  **Review service principal sign-ins.** In the [Microsoft Entra sign-in logs](https://learn.microsoft.com/entra/identity/monitoring-health/concept-sign-ins), review service principal sign-ins from from December 17, 2026, the first activity date in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US), onward. Review successful and failed sign-ins separately, including source IP addresses and the resources accessed. Repeated failed sign-ins to several applications from the same IP address were part of this activity. A sign-in from an unfamiliar IP address or location is a reason to investigate, not proof of compromise.
3.  **Preserve evidence before it ages out.** Microsoft Entra keeps sign-in logs for 7 days with Microsoft Entra ID Free and for 30 days with P1 or P2. Export the Microsoft Entra sign-in and audit logs, Microsoft Purview audit records, and any Microsoft Graph activity logs you need, but do not delay containment while you wait for exports.
4.  **Determine what the application accessed.** Use [Microsoft Graph activity logs](https://learn.microsoft.com/graph/microsoft-graph-activity-logs-overview) to review user enumeration, mailbox searches, and message retrieval by the affected service principal, including request URIs and response status codes. These logs require Microsoft Entra ID P1 or P2 and are available only from the time collection was enabled in diagnostic settings, so earlier activity is not captured. Also review Exchange Online mailbox audit records, including [MailItemsAccessed](https://learn.microsoft.com/purview/audit-log-investigate-accounts) events, and check the affected mailboxes for new inbox rules, forwarding, or delegated permissions.
5.  **Check for persistence across the whole tenant.** In this campaign, the actor added client secrets and certificates to other applications and service principals, not only to the Ivanti integrations, and later signed in with them. Review Microsoft Entra audit logs from December 17, 2026 onward for credentials, owners, app role assignments, or consent grants added to any application or service principal and remove any that you didn’t authorize. Pay particular attention to changes made by an application rather than by a user, and to new client secrets set to expire in December 2028, as Microsoft observed in this campaign.

#### Contain and remediate

6.  **Contain affected applications.** [Disable sign-in for the affected service principal](https://learn.microsoft.com/entra/identity/enterprise-apps/disable-user-sign-in-portal) to stop new tokens from being issued for your tenant. Do not delete the enterprise application as a first step; disabling it stops new sign-ins while keeping its configuration and evidence. Disabling sign-in also stops the integration from working. If your business cannot do without it, reduce the application’s permissions to the minimum it needs and monitor its activity closely until you can disable it. Check Ivanti’s [security advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) for the current status of its ITSM cloud environments before you decide.
7.  **Replace the application’s credentials.** Follow the [compromised and malicious applications investigation playbook](https://learn.microsoft.com/security/zero-trust/security-operations-playbook-compromised-malicious-app) to remove credentials that you did not authorize and replace compromised ones. If the application is registered in your tenant, you can replace its secrets and certificates yourself and then update the integration with the new credential. If it is a multitenant application published by the vendor, the vendor must replace the credential. Before you re-enable the integration or give a new credential to the vendor’s service, confirm with the vendor that the cause of the exposure has been addressed. Access tokens issued before you disable sign-in keep working until they expire, which by default is 60 to 90 minutes for app-only tokens, as described in [Secure app identities](https://learn.microsoft.com/security/saf/scenarios/minimize-damage/ai-enabled-attacks-secure-app-identities). A token lifetime policy can make them last longer. Continue to monitor the service principal’s activity after containment.
8.  **Rotate exposed credentials.** Rotate passwords, keys, and VPN and database credentials found in messages that were accessed or might have been accessed. Where logging gaps prevent reliable scoping, rotate more broadly. Replacing the application’s credentials does not protect credentials that have already been read from mailboxes. Follow Ivanti’s guidance. [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) recommends rotating the credentials stored in Ivanti ITSM, starting with email and collaboration, and identity and access management integrations.

#### Reduce future exposure

1.  **Reduce application permissions.** [Review the permissions granted to enterprise applications](https://learn.microsoft.com/entra/identity/enterprise-apps/manage-application-permissions) and remove any that the integration does not need. Where an application needs mailbox access, limit it to specific mailboxes with [RBAC for Applications in Exchange Online](https://learn.microsoft.com/exchange/permissions-exo/application-rbac). Permissions granted in Microsoft Entra ID and through RBAC for Applications are additive, so remove the matching tenant-wide grant in Microsoft Entra ID; otherwise, the application keeps access to every mailbox.
2.  **Restrict where applications can sign in from.** Conditional Access policies that target users do not apply to service principal sign-ins. For single-tenant applications registered in your tenant, use [Conditional Access for workload identities](https://learn.microsoft.com/entra/identity/conditional-access/workload-identity) to block sign-ins from outside known public IP ranges, or when Microsoft Entra ID Protection detects service principal risk. This requires Workload Identities Premium licenses, and you must select the service principals in the policy as workload identities, because a policy assigned to a group that contains a service principal isn’t enforced for it. It does not apply to third-party SaaS or multitenant applications, or to managed identities. Start in report-only mode to confirm the IP ranges your integration legitimately uses before you enforce the policy.
3.  **Reduce reliance on client secrets.** Where the integration supports it, move application sign-ins away from stored client secrets, shorten credential lifetimes, and remove applications you no longer use after confirming with their owners.

### Microsoft Defender XDR detections

|     |     |     |
| --- | --- | --- |
| **Tactic** | **Observed activity** | **Microsoft Defender coverage** |
| Initial access | Repeated failed sign-ins with application credentials against several applications from the same IP address | Microsoft Defender XDR: Failed service principal sign-ins across multiple applications from a suspicious IP address |
| Initial access | Successful sign-ins with application credentials from IP addresses associated with this activity | Microsoft Defender XDR: Suspicious service principal sign-in from a threat-associated IP address |

These alerts can also be triggered by unrelated activity, so investigate them in context. The absence of an alert doesn’t rule out this activity, so complete the sign-in, audit log, and Microsoft Graph reviews in the guidance above even if no alert fired.

Microsoft Defender Experts MDR has notified affected Defender customers and continues to monitor for related activity.

### Threat intelligence reports

Microsoft customers can use the following reports in Microsoft products to get the most up-to-date information about the threat actor, malicious activity, and techniques discussed in this blog. These reports provide intelligence, protection information, and recommended actions to help prevent, mitigate, or respond to associated threats found in customer environments.

[Microsoft Defender XDR Threat analytics](https://security.microsoft.com/threatanalytics3/60be2058-4745-4053-bd6c-84acb4b10350/overview)

### Advanced hunting queries

**Service principal authentication activity**

Successful service principal sign-ins from IP addresses associated with this activity. Run this query in Microsoft Defender XDR advanced hunting; the EntraIdSpnSignInEvents table requires Microsoft Entra ID P2. The list in this query has the addresses in the indicators of compromise table. As written, the query covers only the current and previous day; to cover this activity, start the time filter on December 17, 2026. A match on an IP address alone doesn’t confirm a compromise.

```sql
let ipIndicators = dynamic([ 
"43.162.217.241",
   "43.162.133.89",
   "119.28.10.96",
   "101.32.76.2",
   "43.132.115.221",
   "43.132.131.52",
   "43.162.132.81",
   "101.32.72.225",
   "43.132.193.105",
   "43.154.207.124",
   "101.32.207.229",
   "43.135.19.148",
   "43.129.162.44",
   "43.132.192.10",
   "101.32.202.214",
   "43.132.198.185",
   "43.135.41.35",
   "43.135.15.21",
   "43.135.87.132",
   "43.159.193.195",
   "129.226.120.225",
   "150.109.104.46",
   "124.156.107.54"
]); 
EntraIdSpnSignInEvents 
| where Timestamp between (startofday(now(-1d)) .. endofday(now())) 
| where IPAddress in (ipIndicators) 
| where ErrorCode == 0 
| summarize SignIns = count(), FirstSeen = min(Timestamp), LastSeen = max(Timestamp), 
    Resources = make_set(ResourceDisplayName, 20) 
    by ServicePrincipalName, ServicePrincipalId, ApplicationId, IPAddress, Country 
| order by FirstSeen asc
```

**Microsoft Graph reconnaissance across several resource categories**

Run this query in Microsoft Defender XDR advanced hunting. It groups GET requests by tenant, application, service principal, and source IP in fixed 30-minute windows. It flags three or more categories, or two or more when one includes Intune management activity.

```sql
GraphAPIAuditEvents
| where Timestamp >= ago(7d) and RequestMethod =~ "GET"
| where isnotempty(ApplicationId)
| extend Status = toint(ResponseStatusCode),
    Path = tolower(extract(@"(?i)/(?:v1\.0|beta)/([^?]+)", 1, RequestUri))
| extend Root = extract(@"^([a-z0-9]+)(?:/|\(|$)", 1, Path)
| extend IsIntune = Root in ("devicemanagement", "deviceappmanagement")
| extend Category = case(
    Root in ("directoryroles", "directoryroletemplates")
        or Path startswith "rolemanagement/directory/", "Directory roles",
    Root in ("applications", "serviceprincipals", "oauth2permissiongrants"),
        "Applications and service principals",
    Root in ("organization", "domains"), "Tenant",
    Root == "devices" or IsIntune, "Devices and Intune",
    Root == "users", "Users",
    Root in ("groups", "directoryobjects"), "Groups and directory objects",
    "Other")
| where Category != "Other"
| summarize FirstSeen = min(Timestamp), LastSeen = max(Timestamp),
    Requests = count(), Successes = countif(Status between (200 .. 299)),
    Errors = countif(Status between (400 .. 599)),
    Categories = make_set(Category, 6), IntuneRequests = countif(IsIntune),
    SamplePaths = make_set(Path, 15)
    by TenantId, ApplicationId, ServicePrincipalId, IpAddress,
       WindowStart = bin(Timestamp, 30m)
| extend CategoryCount = array_length(Categories)
| where CategoryCount >= 3 or (IntuneRequests > 0 and CategoryCount >= 2)
| order by CategoryCount desc, Requests desc
```

**Failed app-only sign-ins to three or more applications from one IP address.**

Run this query in Microsoft Defender XDR advanced hunting; the EntraIdSpnSignInEvents table requires Microsoft Entra ID P2. It finds IP addresses with failed service principal sign-ins to three or more applications, using the error codes for an invalid client secret (AADSTS7000215), expired client secret keys (AADSTS7000222), an application that isn’t in the tenant (AADSTS700016), and a failed client assertion (AADSTS700027). Misconfigured integrations can return the same errors, so check the applications and IP addresses before you act.

```sql
EntraIdSpnSignInEvents
| where IsManagedIdentity == false
| where ErrorCode in (7000215, 7000222, 700016, 700027)
| summarize FailedSignIns = count(),
    ApplicationIds = make_set(ApplicationId, 100),
    ServicePrincipalNames = make_set(ServicePrincipalName, 100),
    ErrorCodes = make_set(ErrorCode),
    Countries = make_set(Country),
    UserAgents = make_set(UserAgent, 20),
    FirstSeen = min(Timestamp),
    LastSeen = max(Timestamp)
    by IPAddress
| extend DistinctApplications = array_length(ApplicationIds)
| where DistinctApplications >= 3
| order by DistinctApplications desc, FailedSignIns desc
```

**Mailbox discovery through Microsoft Graph**

Mailbox searches through Microsoft Graph. Run this query in Microsoft Sentinel or Log Analytics. It needs Microsoft Graph activity logs, which require Microsoft Entra ID P1 or P2 and contain data only from the time you sent them to the workspace through a diagnostic setting. It lists successful mailbox searches and the search terms used. Legitimate mail clients also search mailboxes, so look for terms such as password, secret, or vpn from applications that don’t normally search mail.

```java
let Lookback = 7d;
MicrosoftGraphActivityLogs
| where TimeGenerated >= ago(Lookback)
| where RequestMethod == "GET"
    and toint(ResponseStatusCode) between (200 .. 299)
| extend RawUri = tostring(RequestUri)
| extend DecodedUri = url_decode(RawUri)
| extend Mailbox = extract(
    @"(?i)/users/([^/?]+)/(?:mailfolders/[^/?]+/)?messages",
    1, DecodedUri),
    SearchRaw = extract(
    @"(?i)[?&](?:\$|%24)?search=([^&#]+)",
    1, RawUri)
| extend SearchExpression = url_decode(SearchRaw)
| where isnotempty(Mailbox)
    and isnotempty(SearchExpression)
| project TimeGenerated, AadTenantId, AppId,
    ServicePrincipalId, Mailbox,
    SearchExpression, IPAddress, UserAgent
| order by TimeGenerated desc
```

**Individual message retrieval through Microsoft Graph**

This query finds successful requests for individual messages where the full message body was selected.

```sql
let Lookback = 7d;
MicrosoftGraphActivityLogs
| where TimeGenerated >= ago(Lookback)
| where RequestMethod == "GET"
    and toint(ResponseStatusCode) between (200 .. 299)
| extend RawUri = tostring(RequestUri)
| extend DecodedUri = url_decode(RawUri),
    Path = tolower(url_decode(
        tostring(parse_url(RawUri).Path)))
| extend Mailbox = extract(
    @"(?i)/users/([^/?]+)/(?:mailfolders/[^/?]+/)?messages/",
    1, DecodedUri),
    SelectFields = tolower(url_decode(extract(
    @"(?i)[?&](?:\$|%24)select=([^&#]+)",
    1, RawUri)))
| where Path matches regex @"/messages/[^/]+$"
| where isnotempty(Mailbox)
| where isempty(SelectFields) or SelectFields has "body"
| project TimeGenerated, AadTenantId, AppId,
    ServicePrincipalId, Mailbox, SelectFields,
    ResponseSizeBytes, IPAddress, UserAgent
| order by TimeGenerated desc
```

**Credentials added to applications or service principals by an application**

Run this query in Microsoft Sentinel or Log Analytics with Microsoft Entra audit logs sent to the workspace. It lists client secrets and certificates that were added by an application rather than a signed-in user, with the application that made the change and the object it changed. Automation and some vendor tools also add credentials, so confirm each change with the application owner.

```lua
AuditLogs
| where OperationName == "Add service principal credentials"
    or (OperationName startswith "Update application"
        and OperationName contains "Certificates and secrets management")
| extend InitiatingAppId = tostring(InitiatedBy.app.appId),
    InitiatingAppName = tostring(InitiatedBy.app.displayName),
    InitiatingSpId = tostring(InitiatedBy.app.servicePrincipalId),
    InitiatingUser = tostring(InitiatedBy.user.userPrincipalName)
// Keep changes made by an application, not by a signed-in user
| where isempty(InitiatingUser)
    and (isnotempty(InitiatingAppId) or isnotempty(InitiatingSpId))
| mv-expand Target = TargetResources
| extend TargetName = tostring(Target.displayName),
    TargetId = tostring(Target.id), TargetType = tostring(Target.type),
    ModifiedProps = Target.modifiedProperties
| project TimeGenerated, OperationName, Result, InitiatingAppName,
    InitiatingAppId, InitiatingSpId, TargetType, TargetName, TargetId,
    ModifiedProps, CorrelationId
| order by TimeGenerated desc
```

### MITRE ATT&CK techniques observed

This threat has exhibited use of the following attack techniques. For standard industry documentation about these techniques, refer to the MITRE ATT&CK framework.

**Initial access**

-   [T1199 Trusted Relationship](https://attack.mitre.org/techniques/T1199/) | The actor used credentials that organizations had shared with Ivanti ITSM to connect it to Microsoft 365, turning trusted vendor integrations into a way into their tenants.
-   [T1078.004 Valid Accounts: Cloud Accounts](https://attack.mitre.org/techniques/T1078/004/) | The actor signed in as the integrations’ service principals with valid client secrets (app-only authentication).

**Persistence**

-   [T1098.001 Account Manipulation: Additional Cloud Credentials](https://attack.mitre.org/techniques/T1098/001/) | The actor added client secrets and certificates to other applications and service principals and later signed in with them.

**Credential access**

-   [T1552.008 Unsecured Credentials: Chat Messages](https://attack.mitre.org/techniques/T1552/008/) | The actor searched mailboxes for terms such as “password”, “secret”, “vpn”, and “connection string” to find credentials stored in email.
-   [T1555.006 Credentials from Password Stores: Cloud Secrets Management Stores |](https://attack.mitre.org/techniques/T1555/006/) The actor tried to list secrets, keys, and certificates in Azure Key Vault.

**Discovery**

-   [T1087.004 Account Discovery: Cloud Account](https://attack.mitre.org/techniques/T1087/004/) | The actor used Microsoft Graph to list users and their properties.
-   [T1069.003 Permission Groups Discovery: Cloud Groups](https://attack.mitre.org/techniques/T1069/003/) | The actor used Microsoft Graph to list groups, group members, directory roles, and role assignments.
-   [T1580 Cloud Infrastructure Discovery](https://attack.mitre.org/techniques/T1580/) | The actor used Azure Resource Manager to discover infrastructure and inspect configuration.

**Collection**

-   [T1114.002 Email Collection: Remote Email Collection](https://attack.mitre.org/techniques/T1114/002/) | The actor used the applications’ mail permissions to search mailboxes through Microsoft Graph and retrieve selected messages.
-   [T1119 Automated Collection](https://attack.mitre.org/techniques/T1119/) | The actor’s tooling ran the same keyword searches and message retrieval across many tenants.

### Indicators of Compromise (IOCs)

The following IP addresses are associated with this activity. The description shows whether Microsoft observed the address, whether it also appears in Ivanti’s security advisory, or both. The actor rotated through cloud-hosted addresses, so use the behavior-based hunting queries in this blog as well. A match on an IP address alone doesn’t confirm a compromise; check the application, the sign-in result, and what happened next.

| **Indicator** | **Type** | **Description** |
| --- | --- | --- |
| 43.162.217\[.\]241 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.162.133\[.\]89 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 119.28.10\[.\]96 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 101.32.76\[.\]2 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.132.115\[.\]221 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.132.131\[.\]52 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.162.132\[.\]81 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 101.32.72\[.\]225 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.132.193\[.\]105 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.154.207\[.\]124 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 129.226.120\[.\]225 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft |
| 43.135.41\[.\]35 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.135.19\[.\]148 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.129.162\[.\]44 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.135.87\[.\]132 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.135.15\[.\]21 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.132.198\[.\]185 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.132.192\[.\]10 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 101.32.202\[.\]214 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 124.156.107\[.\]54 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 43.159.193\[.\]195 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 150.109.104\[.\]46 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 101.32.207\[.\]229 | IP address | Service principal sign-ins and Microsoft Graph activity observed by Microsoft; also in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |
| 129.226.67\[.\]248 | IP address | Listed in [Ivanti’s advisory](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident?language=en_US) |

## References

-   [Ivanti IT Service Management Security Incident](https://hub.ivanti.com/s/article/Ivanti-IT-Service-Management-Security-Incident). Ivanti (December 21, 2026).
-   [Beyond patching: Protecting your business against AI-enabled attacks like ARTEX](https://www.microsoft.com/en-us/security/blog/2026/12/11/beyond-patching-protecting-your-business-against-ai-enabled-attacks-like-artex/). Microsoft (December 11, 2026).
-   [Secure app identities](https://learn.microsoft.com/security/saf/scenarios/minimize-damage/ai-enabled-attacks-secure-app-identities). Microsoft Learn.
-   [Securing workload identities with Microsoft Entra ID Protection](https://learn.microsoft.com/entra/id-protection/concept-workload-identity-risk). Microsoft Learn.

### Learn more

For the latest security research from the Microsoft Threat Intelligence community, check out the [Microsoft Threat Intelligence Blog](https://aka.ms/threatintelblog).

To get notified about new publications and to join discussions on social media, follow us on [LinkedIn](https://www.linkedin.com/showcase/microsoft-threat-intelligence), [X (formerly Twitter)](https://x.com/MsftSecIntel), and [Bluesky](https://bsky.app/profile/threatintel.microsoft.com).

To hear stories and insights from the Microsoft Threat Intelligence community about the ever-evolving threat landscape, listen to the [Microsoft Threat Intelligence podcast](https://thecyberwire.com/podcasts/microsoft-threat-intelligence).

Review our documentation to learn more about our real-time protection capabilities and see how to enable them within your organization.  

-   Learn how Microsoft is reimagining the SOC for the agentic era with [ISOC in Microsoft Defender](https://www.microsoft.com/security/blog/2026/09/23/reimagining-the-soc-for-the-agentic-era-in-microsoft-defender/)
-   Learn more about  [securing Copilot Studio agents with Microsoft Defender](https://learn.microsoft.com/en-us/defender-cloud-apps/ai-agent-protection)  
-   Evaluate your AI readiness with our latest [Zero Trust for AI workshop](https://microsoft.github.io/zerotrustassessment/).
-   [Microsoft 365 Copilot AI security documentation](https://learn.microsoft.com/en-us/copilot/microsoft-365/microsoft-365-copilot-ai-security)
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Prompt injection protection in Microsoft Defender for Office 365](https://learn.microsoft.com/en-us/defender-office-365/step-by-step-guides/prompt-injection-protection-defender-for-office-365) – official documentation of the prompt injection protection in Microsoft Defender for Office 365.
-   [How Microsoft discovers and mitigates evolving attacks against AI guardrails | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2024/04/11/how-microsoft-discovers-and-mitigates-evolving-attacks-against-ai-guardrails/)
-   [Manipulating AI memory for profit: The rise of AI Recommendation Poisoning | Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog/2026/02/10/ai-recommendation-poisoning/) – a related example of an AI-era technique observed in email traffic
-   [Defending the inbox against prompt injection attacks | Microsoft Defender for Office 365 Blog](https://techcommunity.microsoft.com/blog/microsoftdefenderforoffice365blog/defending-the-inbox-against-prompt-injection-attacks/4534636) – feature announcement introducing prompt injection protection in Microsoft Defender for Office 365.

The post [Storm-3429 uses AOFs and targets Ivanti integration credentials for Microsoft Graph reconnaissance and mailbox access](https://www.microsoft.com/en-us/security/blog/2026/12/22/storm-3429-aofs-targets-ivanti-integration-credentials-microsoft-graph-reconnaissance-mailbox-access/) appeared first on [Microsoft Security Blog](https://www.microsoft.com/en-us/security/blog).
