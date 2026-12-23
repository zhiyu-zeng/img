---
title: "Scylla Cloud Breach: Jenkins Credentials to Customer Data"
source: https://blog.ostorlab.co/scylla-cloud-breach-jenkins-credentials.html
source_host: blog.ostorlab.co
clip_date: 2026-12-24T01:29:58+08:00
trace_id: 5ac5d999-f758-4418-8cd4-4eb3fb0dabad
content_hash: e5c6cd27442125358d357d4ada091d06abc61444e0c5032d2a20b0aa9dc7ee47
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
notion_page_id: 43f75244-d011-81a4-935f-ff7620a9966f
ioc: null
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a2edf82b59bab671.png)

## TL;DR

-   An SSRF flaw in an internet-facing build monitor let an attacker take a Jenkins administrator token. NebuSec's report says the token let the attacker decrypt every credential Jenkins stored.
-   Scylla Cloud is the only affected service. The attacker reached its production control plane and read customer data; ScyllaDB notified 11 customers of a data breach, and Enterprise and open source are not affected.
-   No CVE or CVSS score has been published for the incident. ScyllaDB confirms the intrusion, and the incident is not in CISA KEV as of December 23, 2026.
-   Rotate every database user password, remove unknown roles and allow-list entries, and audit your cloud logs. See "How do I fix it?" for the steps.

## Am I affected?

You are exposed only if you use the managed Scylla Cloud service. The incident did not involve the ScyllaDB database engine, and self-managed deployments are outside it.

-   You are a Scylla Cloud customer, including a trial account or a bring-your-own-account (BYOA) deployment.
-   Your cluster's allow-list, security groups or cloud roles may have been used between December 16, 2026 and December 19, 2026.

If you have not received a direct notice from ScyllaDB, it says it found no evidence for your environment, but its general guidance still applies.

| Product | Affected | Status |
| --- | --- | --- |
| Scylla Cloud | Yes; every customer was notified, and 11 were told of a data breach | Portal and API restored December 20, 2026; ScyllaDB rotated managed credentials |
| Scylla Cloud BYOA | Yes; the attacker opened sessions through cross-account roles | Review CloudTrail for the December 16, 2026 21:11 to December 17, 2026 07:28 UTC window |
| ScyllaDB Enterprise | No  | Not involved |
| ScyllaDB Open Source | No  | Not involved |

Check the database roles and users on each cluster:

```
cqlsh -e "LIST ROLES;"
cqlsh -e "LIST USERS;"
```

The output lists every role and login. Roles named `scylla_*` belong to ScyllaDB and were rotated. ScyllaDB says a user named `scylla_user` is not one of these managed roles and should be deleted if you did not create it: run `DROP ROLE scylla_user;`.

For a BYOA deployment, search CloudTrail in every region for the Scylla Cloud role during the incident window:

```sql
for region in $(aws ec2 describe-regions --query 'Regions[].RegionName' --output text); do
  aws cloudtrail lookup-events \
    --region "$region" \
    --start-time 2026-12-16T00:00:00Z \
    --end-time 2026-12-18T10:00:00Z \
    --lookup-attributes AttributeKey=Username,AttributeValue=ScyllaCloud \
    --max-results 50 \
    --output json
done
```

The command uses ScyllaDB's wider review window, December 16, 2026 00:00 to December 18, 2026 10:00 UTC, which contains NebuSec's narrower window in the table. The filter matches the role session name AWS records in the event. If your session name differs, replace `ScyllaCloud` with the name from a known Scylla Cloud event in your CloudTrail history. An empty result does not clear the account on its own. Exclude ScyllaDB's control-plane addresses `18.158.243.142` and `3.221.205.29` when you review the results.

## How do I fix it?

There is no customer-side patch for this incident. ScyllaDB remediated the service, and each Scylla Cloud customer must rotate its own database users and review its cloud access.

1.  Change the password of every database user you own, including administrator accounts. Run `ALTER ROLE <name> WITH PASSWORD = '<new-password>';` for each role that can log in, then update every application that uses it. Do not change a `scylla_*` role other than `scylla_user`, because ScyllaDB manages those.
2.  Remove database roles, users and permissions you did not create. Use `DROP ROLE <name>;` for a role that is not yours. Confirm with ScyllaDB support before you drop anything whose purpose you cannot identify.
3.  Remove every address you do not recognize from the cluster allow-list and from the cloud firewall or security groups. Block `43.250.54.169`, `43.250.54.165` and `84.201.5.230` while you investigate.
4.  For BYOA, review the CloudTrail window in "Am I affected?" and remove any IAM user, role, key or policy you did not create. Check security groups, VPC peerings, instances and shared snapshots for changes. Rotate cloud credentials and delegated roles that you configured in Scylla Cloud.
5.  Keep the role's External ID condition as it is. ScyllaDB says the ID alone does not grant access, and a further restriction should go through its support team first.
6.  Review ScyllaDB's direct notice and open a support ticket for your cluster. Ask support to confirm that the cluster administrator passwords were changed, and schedule the node replacement ScyllaDB plans for affected clusters.

For teams that run Jenkins or a small build-status service, fix the design that made this incident possible. Take the service off the public internet, require authentication on every endpoint, and restrict outbound requests to an allow-list of destinations. Never attach a credential to a caller-supplied URL.

Keep CI credentials in a secret manager, and give each pipeline only the access it needs. Revoke a credential at its issuer before you rely on deleting the copy in Jenkins. These steps do not repair Scylla Cloud.

If you cannot rotate a database password immediately, restrict the cluster to known addresses and remove unknown firewall rules. That limits new connections, but it does not revoke a password the attacker already holds. A stolen password still works from an address that remains allowed, and a stolen cloud key still works until its issuer disables it.

## What is the root cause?

The entry point was a small internal service that displayed Jenkins build status. The service was reachable from the internet, and one of its endpoints had a server-side request forgery (SSRF) flaw.

The caller could make the service send a request to a destination the caller chose. The service attached its Jenkins administrator token to that request, so the attacker received the token. NebuSec says the attacker then used the Jenkins script console to decrypt the credentials Jenkins stored, in bulk.

Jenkins has to decrypt a stored credential to use it. The script console runs Groovy in the controller with the rights of the account that holds the token. An administrator token is therefore access to every credential the controller can decrypt. The exposed store was broad: cloud accounts, source code, servers and signing keys, according to the report.

The second cause is a revocation gap. ScyllaDB removed the stolen credentials from Jenkins on December 18, 2026, but the services that had issued them still accepted copies. The attacker returned on December 19, 2026 with credentials that were no longer in Jenkins but were still valid at their issuers.

NebuSec does not publish the build monitor's code, and the service was internal. This section therefore describes the mechanism from its report; there is no public patch or diff to quote.

## How is it exploited?

1.  From December 16, 2026, the attacker probes ScyllaDB's internet-facing services and finds the build monitor. It exploits the SSRF endpoint to make the monitor send its Jenkins administrator token to a server it controls.
2.  With the token, the attacker runs Groovy through the Jenkins script console and decrypts the credentials in the Jenkins store. It clones private GitHub repositories and works through ScyllaDB's separate lab, sandbox and data accounts.
3.  About 17 hours after the first access, at 20:47 UTC on December 16, 2026, the attacker uses a production access key to reach the Scylla Cloud control plane. It reads the database passwords for customer clusters and other platform secrets.
4.  Customer clusters accept connections only from approved addresses. For each target, the attacker adds a firewall rule that admits its own servers, then connects to the cluster on the CQL port and reads data.
5.  The attacker also opens sessions in customer-owned AWS accounts through cross-account roles. It creates a backdoor IAM user, 36 Google Cloud service-account keys and an EKS access entry, rewrites role trust and attaches administrator policies to its identities.
6.  The attacker tampers with test branches, bypasses branch protections and opens a malicious pull request. ScyllaDB stops or reverts the changes before release, and its scan of published release files finds none changed.
7.  ScyllaDB declares the incident on December 18, 2026 and removes the attacker's firewall rules within 21 minutes. The attacker returns on December 19, 2026 with other credentials it had stolen from Jenkins, not the production key ScyllaDB had disabled, and ScyllaDB locks the trust policies of the affected AWS roles. The last confirmed access is at 18:52 UTC that day.

## How does the attack flow?

An internet-facing build monitor leaked a Jenkins administrator token, and that token turned into credentials for the production control plane and customer clusters.

flowchart LR A\["Internet-facing build monitor"\] --> B\["SSRF: caller chooses the destination"\] B --> C\["Jenkins admin token sent to attacker"\] C --> D\["Script console decrypts stored credentials"\] D --> E\["Production access key"\] E --> F\["Control plane and customer clusters"\] F --> G\["Firewall rules opened and data read"\]

The missing control is at the first step: the build monitor had a credential attached to a request whose destination the caller controlled.

## What can an attacker do?

With the stolen credentials, the attacker could read the database passwords for customer clusters, open a network path to each cluster and read data from it. ScyllaDB notified 11 customers of a data breach, and network metrics show that data left a small number of clusters.

The exposed store also included source code, Terraform state with customer infrastructure objects, production parameters, monitoring CA keys, SSO refresh tokens and CI pipeline tokens. The attacker could open sessions in customer-owned AWS accounts through cross-account roles. It created a backdoor IAM user, 36 Google Cloud service-account keys and an EKS access entry, and attached administrator policies to its identities.

The conditions are a valid credential, a reachable cluster and a network path. A stolen database password did not open a cluster on its own, because the clusters accept connections only from approved addresses. The attacker had to add a firewall rule for each target.

ScyllaDB reports no evidence that customer data was changed, deleted or encrypted. It also says the attacker did not gain host control, and that no published release file changed during the incident window.

## Why does the fix work?

ScyllaDB closed the entry point by isolating the build-monitor host and redeploying the service on internal networking only. The fixed service reads its credentials from managed secret storage instead of holding a Jenkins administrator token.

Locking the trust policies of the affected AWS roles stops a stolen key from starting a session. AWS evaluates the role's trust policy when it creates a session, so a key that is still valid cannot be used while the policy denies the assumption.

Revoking and rotating each credential at its issuer removes the attacker's copy. Deactivating an AWS key, changing a database password, revoking an identity-provider token and restricting a GitHub token each make the stolen value unusable. Deleting the copy in Jenkins does not do that by itself.

ScyllaDB also replaced host keys, rotated database credentials and began replacing customer nodes. NebuSec found no attacker persistence on the Jenkins host or the build-monitor disk snapshot, and it confirmed that the backdoor IAM user's only access key is inactive with deny-all policies.

The investigation continued after the report, so these findings are ScyllaDB's and NebuSec's current assessment. They are not a guarantee that no trace remains on every system.

## How do I check if I was compromised?

No published indicator proves that a particular customer cluster was read. The indicators in this section are source addresses and role activity that the investigators linked to the intrusion. A match is a lead to review, not proof on its own.

-   Search cloud, proxy, VPN and database logs from December 14, 2026, the start date NebuSec recommends, for these addresses:
    -   `43.250.54.169` (primary, December 16, 2026 to December 19, 2026)
    -   `43.250.54.165`
    -   `84.201.5.230`
    -   `193.178.159.151`
    -   `35.150.207.230`
-   In CloudTrail, review activity by the Scylla Cloud role in the window in "Am I affected?" and look for `CreateUser`, `CreateAccessKey`, `CreateRole`, `AttachRolePolicy`, `UpdateAssumeRolePolicy`, `AuthorizeSecurityGroupIngress`, `CreateVpcPeeringConnection`, `RunInstances` and `ModifySnapshotAttribute`.
-   In the identity provider, review failed sign-ins from `193.178.159.151`. NebuSec attributes 724 failed SSO attempts to it and, separately, an 834-attempt password spray on December 16, 2026 from seven other source addresses.
-   On each cluster, check for CQL port connections from `43.250.54.169`, `43.250.54.165` and `84.201.5.230`. Also look for query patterns that look like a full table dump or a search across tables.
-   In the ScyllaDB Cloud portal, confirm that your account password was reset and that your personal API tokens were revoked. ScyllaDB reset every portal password and revoked all personal tokens.

A failed attempt may leave no trace. If none of these checks matches, that does not prove the attacker never reached your environment.

## Timeline

-   2026-12-16: The attacker gains initial access through the build monitor and begins working through ScyllaDB's development and test environment.
-   2026-12-16 21:11 UTC to 2026-12-17 07:28 UTC: The window NebuSec gives customers for reviewing cross-account role activity in their own AWS accounts.
-   2026-12-18 about 09:00 UTC: ScyllaDB declares the incident after unexpected security-group entries appear in a customer's cloud account. Containment begins, and the attacker's rules are removed within 21 minutes.
-   2026-12-19: The attacker returns with credentials that were removed from Jenkins but are still valid at their issuers. ScyllaDB locks the affected AWS role trust policies, and the last confirmed access is at 18:52 UTC.
-   2026-12-20: ScyllaDB restores the portal and API at 00:32 UTC, isolates the build-monitor host and redeploys the service on internal networking only. It reverts the tampered test branches.
-   2026-12-21: NebuSec confirms that the backdoor IAM user's access key is inactive with deny-all policies. ScyllaDB marks the incident resolved at 18:08 UTC.
-   2026-12-22: NebuSec publishes its incident report.

![A timeline from the first access through the incident report](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a37f384ae6e76b70.svg "Figure 1: From initial access to the public incident report. Source: ScyllaDB status page and NebuSec report, checked December 23, 2026")

Figure 1: From initial access to the public incident report. Source: ScyllaDB status page and NebuSec report, checked December 23, 2026

## FAQ

### Is this a vulnerability in ScyllaDB?

No. ScyllaDB says the incident started with stolen credentials and the Jenkins build system, not with a flaw in the ScyllaDB database software. NebuSec traces the entry to a flaw in an internal build-monitoring service. ScyllaDB Enterprise and open source are not affected, and no CVE is assigned to the incident.

### Were any ScyllaDB releases tampered with?

No tampered release is known. ScyllaDB says it scanned its published release files and found none changed during the incident window. The attacker tampered with test branches and opened a malicious pull request, but those changes were stopped or reverted before release.

### I use Scylla Cloud. What should I do first?

Change every database user password you own and remove database roles and allow-list entries you did not create. Then review the CloudTrail window for a BYOA deployment and open a support ticket with ScyllaDB. If ScyllaDB contacted you directly, its notice takes precedence over the general guidance.

### Why did the attacker get back in after ScyllaDB deleted the credentials?

Deleting a credential from Jenkins removes one copy. The service that issued the credential still accepts the stolen copy until it revokes or rotates it. ScyllaDB locked the AWS role trust policies on December 19, 2026, and that stopped the attacker from starting new sessions with the stolen keys.

### Is the attacker still in the environment?

ScyllaDB says it has contained the intrusion, and the last confirmed access in the records NebuSec reviewed was at 18:52 UTC on December 19, 2026. NebuSec found no persistence on the Jenkins host or the build-monitor disk snapshot, and the backdoor IAM key is inactive. The investigation continued after the report.

### Does this affect self-hosted ScyllaDB?

No. ScyllaDB says only Scylla Cloud was involved, and that ScyllaDB Enterprise and open source installations are outside the incident. The CI and credential lessons apply to any team that runs a build system, but the data exposure is specific to Scylla Cloud customers.

## References

-   ScyllaDB, "A Letter from Dor Laor on the Scylla Cloud Security Incident", published December 19, 2026, updated December 22, 2026 (checked December 23, 2026): https://www.scylladb.com/2026/12/19/scylla-cloud-security-incident/
-   ScyllaDB status page, "Security Incident", resolved December 21, 2026 (checked December 23, 2026): https://status.cloud.scylladb.com/incidents/8fs1nfq141x0
-   NebuSec, "Investigating the ScyllaDB Cloud Security Incident: CI Credential Theft and Control-Plane Access", published December 22, 2026 (checked December 23, 2026): https://nebusec.ai/research/scylladb-security-incident/
-   CISA, Known Exploited Vulnerabilities catalog, version 2026.12.22, no ScyllaDB entry (checked December 23, 2026): https://www.cisa.gov/known-exploited-vulnerabilities-catalog
-   ScyllaDB documentation, "Role Based Access Control (RBAC)", for role commands such as `LIST ROLES` (checked December 23, 2026): https://docs.scylladb.com/manual/stable/operating-scylla/security/rbac-usecase.html
-   Amazon Web Services, "lookup-events", CloudTrail API reference (checked December 23, 2026): https://docs.aws.amazon.com/awscloudtrail/latest/APIReference/API_LookupEvents.html
