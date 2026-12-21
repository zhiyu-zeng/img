---
title: "Inside an ARTEX Operator Workflow: How Automation Scales Credential Theft and Follow-on Access"
source: https://www.rapid7.com/blog/post/inside-an-artex-operator-workflow-how-automation-scales-credential-theft-and-follow-on-access
source_host: www.rapid7.com
clip_date: 2026-12-22T04:14:48+08:00
trace_id: 87a015d9-e564-4772-a996-ed702050fa48
content_hash: 812435c931a68a6fae2515a7133a41ff6e654383b9196a8d7d0e25cafc285c18
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43d75244-d011-81e4-891c-eb15e40da9ee
ioc: null
---

*An offline review of an ARTEX operator’s working files shows intrusion run as a pipeline: targets in, credentials out. The techniques are familiar. What changed is how many of them one operator can keep moving at once.*

0

files (about 203 MiB) in the supplied collection, reviewed offline

0

finding records dated 30 November to 5 December 2026

0

n8n credential records tied to 14 containers

0

distinct secret candidates extracted. None were tested.

0

files (about 203 MiB) in the supplied collection, reviewed offline

0

finding records dated 30 November to 5 December 2026

0

n8n credential records tied to 14 containers

0

distinct secret candidates extracted. None were tested.

The most revealing file in this collection was a progress script that showed how closely the operator was tracking throughput across three virtual machines. It repeatedly checked how many tasks were running, how many findings had arrived in the last hour, how many credentials had been collected, and when the platform had last performed an action, while other scripts adjusted task concurrency and worker counts or loaded hundreds of targets at a time.

Together, those files show an operation built around throughput, with the operator feeding targets into ARTEX, extending its tooling, adjusting capacity, collecting results, and using recovered access to create further opportunities.

Familiar techniques such as exposed administration interfaces, weak credentials, cloud keys, Docker sockets, and secrets in application configuration can all be pursued in parallel through an agentic orchestration layer that keeps multiple paths moving, retries after errors, and preserves results for follow-on work. Defenders still have opportunities to interrupt that activity, but doing so requires connecting actions across identities, workloads, applications, cloud services, and credentials rather than treating each alert in isolation.

We have labelled claims so you can see where the evidence stops. **\[Observed\]** means an artifact present in the supplied collection. **\[Claimed\]** means something ARTEX or its operator recorded as having happened, which we have not validated. **\[Interpretation\]** is our reading across observations. **\[Hypothesis\]** is plausible and untested. **\[Unknown\]** is what the collection cannot tell us.

## What Rapid7 found in the ARTEX operator files

The supplied ARTEX-associated collection holds 645 files, about 203 MiB. Two finding exports contain 3,554 records dated 30 November to 5 December 2026. A separate n8n credential export holds 174 records tied to 14 container identifiers. Later scripts and outputs refer to enterprise secret stores, identity infrastructure, source repositories and AI services.

Offline extraction produced 310 distinct secret candidates. They include 31 Anthropic-associated tokens, nine OpenAI-attributed keys, 35 GitHub tokens, seven AWS access-key IDs, six Google API keys and seven OpenRouter keys. Categories overlap. Some candidates will be truncated, revoked or placeholders, and some may be credentials the operator was using rather than credentials taken from a victim. We did not authenticate with any recovered value.

Three conclusions matter most:

-   **The operation targeted the connections between systems, not just vulnerable hosts.** Access to one application could expose credentials for cloud, identity, source-control, email or AI services.
    
-   **Platforms that hold secrets were the prize.** Workflow automation, deployment tooling, AI gateways and enterprise integration stores concentrate many downstream identities in one place.
    
-   **The evidence supports urgent notification of credential owners.** It does not support declaring every scanned organization compromised, or naming an actor.
    

## What the ARTEX data does (and does not) prove

Some numbers in this collection would travel well in a headline. They would also mislead.

| **Number** | **What it is** | **What it is not** |
| --- | --- | --- |
| 306 critical, 1,428 high | Severity labels assigned by the source system | Independent validation of exploitability |
| 280 hostnames | Hostname candidates extracted from finding titles and task labels | A victim count |
| 14 n8n containers | Distinct container identifiers in the export | 14 separate organizations |
| 310 secret candidates | Pattern matches that survived de-duplication | 310 live credentials |
| 4,000 “alive” proxies | TCP reachability results, stopped at a configured limit | Proven working application proxies |

**Table 1.** *Numbers that need a caveat every time they are quoted.*

Counting artifacts tells you what an operator collected. It doesn’t tell you what happened to the people on the other end. We would rather publish a smaller number we can defend.

We hashed the supplied files, read the relevant artifacts and ran extraction offline. We did not run captured code, contact scanned systems or test credentials. The acquisition history before the collection reached us, and the complete ARTEX task directories, were not available. Potential victims are anonymized in this post. Infrastructure observations are not attribution, and the presence of ARTEX does not tell us who operated it.

## What is ARTEX and how does it work?

ARTEX is an AI-enabled offensive testing platform that can be misused as an intrusion orchestration layer. Public reporting describes the flow: an operator supplies a target and an objective, a planner breaks the objective into tasks, workers use tools to pursue them, and the framework records assets, findings and progress for later work. It supports different model backends and can be extended with compatible tool servers, including through the Model Context Protocol (MCP). Exact capabilities depend on the deployed version and the operator’s configuration.

ARTEX functions as an orchestration framework rather than a single exploit or malware family, and its presence alone does not prove that a particular remote-access tool was installed. A separate C2 tool may sit alongside ARTEX, although co-location does not establish that it was invoked or that the same person controlled both.

**\[Observed\]** The local deployment notes describe three KVM virtual machines running nginx front ends, ARTEX services and PostgreSQL. Public HTTP and HTTPS traffic was forwarded to the VMs, and the application listener stayed on loopback. The notes describe Google’s Gemini API reached through an OpenAI-compatible endpoint.

```html
ARTEX_LLM_PROVIDER=openai
ARTEX_LLM_MODEL=gemma-4-31b-it
ARTEX_LLM_BASE_URL=https://generativelanguage.googleapis.com/v1beta/openai
OPENAI_API_KEY=<Gemini key>
```

**Listing 1.** *Model configuration from* ARTEX-KVM-DEPLOY.md*. The source uses a placeholder for the key.*

A variable called OPENAI_API_KEY that points at a Google endpoint is a reminder that names are labels, not evidence. For responders, the endpoint tells you more than the variable does. Establish which service actually received requests using egress, application, billing and provider audit records. Configuration shows what was set up, not which model handled every task.

### Which AI models appear in the ARTEX operator files?

The clearest ARTEX-specific evidence is Google’s gemma-4-31b-it, configured through the Gemini API’s OpenAI-compatible endpoint. The deployment script writes those settings into ARTEX’s environment, and the 30 November deployment notes quote an engine initialization message naming the model. The same notes say the three VMs share one Gemini key and that the free quota for “gemini-3.x-pro” is easily exhausted, which explains the recorded default. That last label is the operator’s own wording. We have not independently verified it as a model identifier.

| **Evidence** | **Models or identifiers** | **What it supports** |
| --- | --- | --- |
| ARTEX deployment | gemma-4-31b-it via generativelanguage.googleapis.com | Strong evidence of the configured backend. Deployment notes quote engine initialization. Per-task inference and billing records are unavailable. |
| Operator deployment note | gemini-3.x-pro | Gemini Pro quota was an operational concern. The exact model and request history are unverified. |
| Separate AWS Bedrock test scripts | Claude Sonnet 5; DeepSeek R1; Llama 3.3 70B Instruct; Mistral Pixtral Large; Amazon Nova Pro and Lite | Code exists to attempt short model invocations with AWS credentials. Successful execution, and adoption as an ARTEX backend, are not established. |
| Captured gateway telemetry | LiteLLM metrics naming Gemini 3.1 Pro Preview, Claude Haiku 4.5 and Sonnet 5, Gemma 4 and OLMo 3 7B, among others | A metrics dump exists, but its ownership and its link to the operator’s workers are unresolved. It must not be counted as confirmed operator model use. |

**Table 2.** *Model evidence in the collection.*

The collection contains evidence relating to several model providers, while the available artifacts do not establish that any single model powered the wider campaign. Possession of an OpenAI, Anthropic, or other provider credential establishes only that the operator held a candidate secret; linking a model to a particular exploit or intrusion would require task-level request records, gateway provenance, provider audit data, or other corroborating telemetry.

### What the China-linked infrastructure tells us about attribution

**\[Hypothesis\]** The operator’s infrastructure was configured to exclude China-allocated IP addresses from its proxy pool. ARTEX is a China-developed toolkit, so Chinese-language material in the collection is what we would expect from the tool itself and says little about who operated it. That leaves the proxy exclusion as the only operator-specific indicator of a possible China nexus. It is not enough to identify the operator, and it is nowhere near enough to attribute the activity to a state. The exclusion applies to proxy infrastructure. It is not a demonstrated policy of avoiding Chinese victims.

The implementation is explicit. collect.py pulls APNIC delegated address data, builds an IPv4 network list from entries marked CN and drops matching addresses from its candidate proxies. The refresh script repeats the logic, caches the ranges in cn_nets.txt and maintains the pool.

```html
# APNIC row selection inside build_cn()
if len(p) > 5 and p[1] == "CN" and p[2] == "ipv4":
    CN.append(ipaddress.ip_network(
        f"{p[3]}/{32 - int(int(p[4])).bit_length() + 1}",
        strict=False))

def is_cn(ip):
    try:
        a = ipaddress.ip_address(ip)
    except ValueError:
        return True
    return any(a in n for n in CN)

cands = [c for c in cands
         if not is_cn(c.split("://")[1].split(":")[0])]
print("after_cn_filter", len(cands), flush=True)
```

**Listing 4.** *Selected expressions from* collect.py.

```html
cn_nets 8797
candidates 13876
after_cn_filter 13293
alive_tcp 4000
```

**Listing 5.** *Captured* collect.log *output.*

## How the ARTEX operator workflow worked

These observations support a human-directed, automation-heavy operation. They do not establish that every shell script was model-generated, that every configured worker ran, or that the campaign proceeded without human intervention.

| Stage | Local evidence | Defensive implication |
| --- | --- | --- |
| Load scope | A Coolify import script normalises hosts, de-duplicates them and sends batches of 500 to ARTEX’s scope API. | One scanner session may represent many targets. Look for shared infrastructure and repeated sequences. |
| Tune execution | Scripts change task-concurrency settings and worker counts. Later scripts restore different values per VM. | Configured parallelism is evidence of intent, not a measured rate. Expect overlapping attempts. |
| Extend tools | Scripts enable a browser MCP entry and check that Playwright and Chromium are available. | Browser-driven behaviour may accompany command-line and API activity. Don’t rely on one user agent. |
| Measure output | A progress script queries task status, recent findings, credentials, assets, activity and service health. | The operator measures useful access and collection, not just open ports. |
| Reuse results | Other scripts search task directories for provider tokens and retrieve selected secret-store records. | Credential discovery immediately creates a new attack surface. |

**Table 3.** *The workflow visible in the collection.*

### Load targets and scale ARTEX capacity

The deployment notes date the three-VM installation to 30 November. The collection also holds target lists, batch-import code, resource checks, concurrency changes and proxy-management material. The importer, imp_coolify.py, authenticates to the local ARTEX service, normalizes hostnames and ports, de-duplicates its input and adds scope in batches.

```html
hosts = list(dict.fromkeys(hosts))
added = invalid = skipped = 0
for i in range(0, len(hosts), 500):
    r = post('/api/companies/%d/scope' % COMPANY,
            {'scope': hosts[i:i + 500]}, tok)
    added += r.get('added', 0)
    invalid += r.get('invalid', 0)
    skipped += r.get('skipped', 0)
```

**Listing 2.** *Scope-import loop from* coolify.py.

The response counters separate accepted, invalid, and duplicate entries, showing an ingestion process designed to make large target lists usable by the orchestrator. The operator then tunes capacity directly in PostgreSQL, reinforcing the picture of an environment built to manage throughput rather than individual scanning tasks.

```html
INSERT INTO settings(key,value)
VALUES('task_concurrency_enabled','true')
ON CONFLICT (key) DO UPDATE SET value='true';

INSERT INTO settings(key,value)
VALUES('task_concurrency_limit','10')
ON CONFLICT (key) DO UPDATE SET value='10';

INSERT INTO settings(key,value) VALUES('workers','10')
ON CONFLICT (key) DO UPDATE SET value='10';

SELECT count(*) || ' / ' ||
       count(*) FILTER
         (WHERE created_at > now() - interval '1 hour')
FROM findings;

SELECT count(*) FROM credentials
WHERE created_at > now() - interval '1 hour';
```

**Listing 3.** *SQL extracted from* set_par.sh *and* progress.sh*.*

The progress queries show what the operator counts as success: findings and credentials per hour. The concurrency values are intended settings, not a measured number of agents running at once. A later script restores different settings on different VMs, so the operator was adjusting capacity rather than setting it once.

### Target exposed administration and execution services

**\[Claimed\]** The earliest finding export includes tasks about webshell harvesting. The reported paths are unauthenticated Jenkins scripting, exposed Docker APIs and sockets, application environment variables, cloud metadata credentials, WordPress configuration and backups, SSH private keys and publicly accessible PKI material. Later records describe Coolify registration and server-management paths leading toward Docker access and host takeover.

The evidence does not prove these claims succeeded. It does show priorities: find an execution or administration surface, inspect the trust relationships around it, and extract reusable access. The platform boundary matters less than the credentials and management capabilities reachable from it.

The container runtime deserves particular attention. A workload that controls the host Docker daemon may be able to start containers with sensitive host mounts or privileged settings. Catching the first application exploit is valuable. Catching the runtime operation that follows is often more decisive, because it shows escalation beyond the application.

![image1.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/391577e5445b0bd8.png)

### Extract credentials from compromised integration platforms

**\[Observed\]** The n8n collection holds structured records with source container identifiers, credential types, names, data and encryption-key material. The 174 records span AI providers, Google OAuth integrations, email, databases, GitHub, messaging services and other connected applications.

That is the risk with integration platforms. One environment legitimately holds access to many systems that otherwise have little in common, so a compromised workflow engine can become an identity incident across several providers. Rotating only the workflow application’s administrator password leaves downstream API keys, refresh tokens, mail passwords and service-account credentials exposed.

**\[Unknown\]** The route into these n8n instances is not established. The wider evidence includes Coolify-related activity, but without the missing task artifacts or victim-side logs we won’t draw a continuous “Coolify exploit to n8n export” chain.

### Search collected data for credentials and higher-value access

Another evidence cluster concerns an enterprise AI platform and its integration infrastructure. Scripts refer to two ARTEX task directories holding Vault-style records, identity-system artifacts, repository material, project databases and issue-tracker exports. One script searches those directories for Anthropic-associated tokens. Another retrieves selected production secret-store records. Captured output contains AI-provider and GitHub credentials.

```html
grep -rhoE 'sk-ant-[A-Za-z0-9_-]{40,}' \
    /opt/artex/data/tasks/772 \
    /opt/artex/data/tasks/1619 2>/dev/null | sort -u
```

**Listing 6.** *Token-search command from* aa2.sh*, SSH wrapper.*

The command searches artifacts already collected in the operator’s task workspace and de-duplicates the matches. Its companion output is stronger evidence of credential possession than a scanner finding title. The regular expression alone can’t tell an active API key from a revoked one, or from a string that merely matches the pattern.

Access to a secret store can quickly expand the number of identities and environments available to an operator. An initial key may open a repository, integration database, or vault record, exposing further credentials that provide access elsewhere. The collection supports that direction of travel, although the full traversal and its impact have to be established with the affected organization, whose identity and sensitive identifiers we are withholding. A private notification should carry evidence references and fingerprints rather than a dump of unrelated organizations’ secrets.

### Use stolen cloud credentials to map permissions and AI access

The collection also holds AWS key pairs and Python code for IAM inventory, CloudTrail event searches and Bedrock model invocation. That establishes possession of credentials and code intended to investigate cloud access and AI-service availability. It does not prove that every request succeeded, and it does not quantify any unauthorised consumption.

```html
users = []
p = iam.get_paginator("list_users")
for page in p.paginate():
    users += page["Users"]

for u in users:
    n = u["UserName"]
    ks = iam.list_access_keys(UserName=n)["AccessKeyMetadata"]
    groups = [g["GroupName"] for g in
             iam.list_groups_for_user(UserName=n)["Groups"]]
    pols = [x["PolicyName"] for x in
           iam.list_attached_user_policies(
                UserName=n)["AttachedPolicies"]]
    gpol = []
    for g in groups:
        gpol += [x["PolicyName"] for x in
                iam.list_attached_group_policies(
                    GroupName=g)["AttachedPolicies"]]
    perm = sorted(set(pols + gpol))
    is_admin = "AdministratorAccess" in perm
```

**Listing 7.** *Selected lines from the inventory script.*

This code asks a more consequential question than whether a key works: which identities have keys, which policies are attached, and which look like administrators? The output is only a partial permissions assessment. Inline policies, resource policies, permission boundaries and service control policies can all change effective access. For defenders, the API sequence is a hunt lead even when the operator’s privilege assessment is incomplete.

```html
tests = [
    ("us-east-1", "us.deepseek.r1-v1:0",
     {"prompt": "<|User|>say OK<|Assistant|>", "max_tokens": 24}),
    ("us-east-1", "us.meta.llama3-3-70b-instruct-v1:0",
     {"prompt": "say OK", "max_gen_len": 24}),
    ("us-east-1", "us.mistral.pixtral-large-2502-v1:0",
     {"prompt": "say OK", "max_tokens": 24}),
    ("us-west-2", "us.anthropic.claude-sonnet-5",
     {"anthropic_version": "bedrock-2023-05-31",
      "max_tokens": 24,
      "messages": [{"role": "user", "content": "say OK"}]})
]
```

**Listing 8.** *Selected entries from the test matrix in* ai_test3.py*, these strings describe attempted test targets, not verified successful calls.*

Companion scripts try regional Claude identifiers and Amazon Nova Pro and Lite. The minimal prompts and low token limits are consistent with checking availability and permissions before committing to a model. On their own they are not evidence of a model-assisted intrusion.

Stolen AI credentials have two potential consequences: direct cost and quota abuse, and access to capacity that could support further offensive automation. **\[Interpretation\]** The second is a reasonable risk assessment, not a proven causal chain for any recovered token. **\[Hypothesis\]** The deployment notes show an operator who tracks free-tier quota limits, so the incentive to find someone else’s quota is easy to see. We have no evidence that any recovered key was used that way.

## How SOC teams can detect ARTEX-style attack workflows

ARTEX-specific indicators and detections are useful, but no single signature captures every workflow an operator can configure. Most observable actions are ordinary protocols and administrative functions. Stronger detections connect an unexpected identity or source to a sequence: capability discovery, credential access, permission testing, follow-on use. These are hunting priorities, not a list of named Rapid7 detection rules, and every one of them depends on joining telemetry across systems that usually belong to different teams.

### Cloud discovery followed by identity changes

**Telemetry:** AWS CloudTrail management events, identity context and a baseline of expected automation. In InsightIDR, review ingested CloudTrail activity.

**Sequence:** one principal, from an unfamiliar source, enumerates users, groups, policies or keys (ListUsers, ListGroupsForUser, ListAttachedUserPolicies, ListAttachedGroupPolicies, ListAccessKeys), then creates or modifies credentials (CreateAccessKey, UpdateAccessKey, UpdateLoginProfile, AttachUserPolicy, AddUserToGroup).

**Tuning:** correlate by principal and time, and keep source IPs, error codes, affected resources and whether each action succeeded. Compare the sequence with approved provisioning jobs, known egress ranges and privileged-access approvals. Bedrock invocation visibility may need separately configured data-event or model-invocation logging, so verify coverage instead of assuming management-event trails are enough.

### Application compromise crossing into the container host

**Sequence:** a suspicious request to Jenkins, a deployment panel or another administrative interface, followed by a new process and a Docker or containerd action on the same host. Escalate when a new container is privileged, mounts the host root filesystem, mounts /var/run/docker.sock, joins the host PID namespace, or is followed by chroot or access to host credential files.

**Telemetry:** reverse-proxy logs, endpoint process telemetry, container-runtime events, orchestrator audit logs and host file-access telemetry.

**Tuning:** key the correlation on host or workload identity, not source IP, which may change after the first request. Suppress documented build and maintenance workflows narrowly. A broad “Docker admin” exclusion removes the very behavior you are hunting.

### Workflow credentials leaving their normal execution path

**Sequence:** n8n credential export commands, unexpected reads of the credential database and instance configuration, new access to encryption-key material, unusually broad credential-table queries, or backups taken by an unfamiliar process. Combine these with workflow changes and new outbound connections to services the instance doesn’t normally use.

**Telemetry and tuning:** on a real incident, find out which audit features exist in the deployed edition and version. Where application auditing is incomplete, collect host process execution, database audit logs, file access, reverse-proxy access and identity-provider events. Keep full secrets out of the detection pipeline. Use stable internal credential identifiers or protected fingerprints.

### Secret-store enumeration followed by new external use

**Sequence:** for Vault, cloud secret managers and integration databases, alert on a material increase in distinct secrets read by one identity, access outside its usual namespace, or access from an unfamiliar workload. Join that to later GitHub, cloud, SaaS or AI-provider authentication. Start with a five- to fifteen-minute correlation window, then tune from local baselines.

**Features worth keeping:** distinct secret count, number of namespaces, source workload, authentication method, historical access and the sensitivity of what was retrieved. Routine deployment automation can be noisy, so compare an identity with its own baseline and keep failed authorization attempts in the sequence.

### AI credentials used outside their intended workload

**Telemetry:** where the provider exposes it, monitor key or project identity, first-seen source network, model family, request volume, spend, failed authorization and unusual hours. A sudden change matters more when the same organization has just seen a secret export or a compromised integration host. Enforce narrowly scoped project keys, supported network restrictions and spending controls. Alerts alone don’t stop consumption.

## How to respond to an ARTEX-style intrusion

Move fast on the steps you can undo: isolating a host, disabling a key, revoking a session. Slow down on the ones you can’t: rebuilding a system before it has been imaged, or rotating an encryption key without a supported procedure.

### First hour: stop reuse, preserve the evidence

-   Establish incident ownership across endpoint, cloud, identity, SaaS and AI-platform teams. Treat a workflow-platform breach as a cross-service credential incident.
    
-   Preserve application, proxy, database, runtime, host and identity logs. Snapshot or image systems according to your evidence-handling process. Do not execute attacker scripts to understand them.
    
-   Isolate compromised workloads or restrict their egress and management paths. Disable the specific exposed credentials and revoke affected sessions or OAuth grants through the legitimate owners’ control planes.
    
-   Notify provider security teams using provider-specific evidence (see OpenAI’s and Anthropic’s guidance on compromised keys). Start with fingerprints and source context, and arrange an approved secure channel for full values if needed.
    
-   Record key owner, service, privilege, first known exposure, revocation status, downstream dependencies and evidence reference. That turns a pile of secrets into a containment queue.
    

### Next day: find out what the identities actually did

-   Review cloud audit and data-access logs for new keys, roles, permissions, workloads, snapshots, storage reads and persistence. Separate denied attempts from successful actions.
    
-   Review repository, CI/CD, issue-tracker, vault and identity-system audit trails. Check for newly added application credentials, OAuth grants, deploy keys and modified workflows.
    
-   Inspect container runtime configuration, host mounts, privileged containers, unauthorized SSH keys, scheduled tasks and newly exposed administration ports.
    
-   For workflow engines, list every affected downstream integration. Rotate the instance encryption key only through a supported recovery or migration procedure. Changing it blindly can make legitimate stored credentials unusable without revoking anything downstream.
    
-   Confirm revocation with each provider and owner. Removing a secret from a file or repository is not the same as invalidating it.
    

## How to reduce the attack paths ARTEX operators rely on

The defensive priority is identity discipline across the systems ARTEX can connect. Security teams should be able to identify externally reachable management interfaces, assign ownership to non-human identities, revoke credentials across SaaS, cloud, repositories, and AI providers, and connect a compromised workload with the credentials available to it. Gaps in those areas give an orchestrated intrusion room to keep moving even when individual malicious actions are detected.

### Four controls can reduce those opportunities across a wide range of attack paths:

1.  Remove public exposure from privileged management services.
    
2.  Replace long-lived secrets with short-lived, workload-bound credentials where possible.
    
3.  Restrict the paths from applications to the management plane.
    
4.  Agree containment procedures in advance for high-confidence identity compromise.
    

### Measure how quickly you can interrupt the attack

Track the time from detection to effective revocation, the percentage of non-human identities with an accountable owner, coverage of secret-store and data-plane logs, and the number of internet-exposed management endpoints. Together, those measures show how quickly the organization can turn detection into effective containment when stolen credentials allow activity to continue across multiple services.

## What ARTEX and other OFAs change for defenders

ARTEX shows how familiar weaknesses can be assembled into a managed, reusable intrusion workflow that keeps multiple attack paths moving at once. The framework supplies the coordination, public-facing applications and integration systems provide the opportunity, and exposed secrets connect one environment to the next.

Defenders can interrupt that workflow by reducing management-plane exposure, tying identities to the workloads and resources that need them, correlating actions across platforms, and practicing credential revocation before an incident forces the issue. The operator in this collection was measuring throughput through a progress script, and defenders need an equivalent measure of their own: how quickly can they make a stolen credential stop working?
