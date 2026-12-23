---
title: Hunting AI agent abuse with NVIDIA OpenShell and Elastic Security
source: https://www.elastic.co/security-labs/threat-command/nvidia-openshell-ai-agent-abuse
source_host: www.elastic.co
clip_date: 2026-12-23T12:42:50+08:00
trace_id: f7341709-843c-404a-8d62-954720ab5a7a
content_hash: ca71bbeb276c81887dc25c17c095aa379d2f363ad8a06e7e2aec44acf5a5de3f
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43f75244-d011-81a3-980a-f5c822e13b37
ioc: null
---

In our OpenShell lab, a sandbox opened connections to the GitHub application programming interface (API), made an allowed `GET` request, and later tried a `POST` to create an issue. OpenShell blocked the write. In Kibana, the network opens and Hypertext Transfer Protocol (HTTP) decisions showed up as different event classes, even though they came from the same sandbox and policy.

That distinction matters when an AI agent runs commands on your behalf. An issue or a file the agent reads can influence its next tool call. The same `curl` binary can download a dependency, contact a cloud metadata service, or try to write to a service the agent was given to read. In a [separate endpoint investigation](https://www.elastic.co/security-labs/threat-command/coding-agent-launchagent-tunnel-detection), we saw a similar attribution problem. The trusted agent spawned the shells and helpers that did the work.

[NVIDIA OpenShell](https://build.nvidia.com/openshell) enforces policy on those actions. The [Elastic integration](https://www.elastic.co/docs/reference/integrations/openshell) collects the supervisor’s audit trail, and [11 Elastic Security rules](https://github.com/elastic/detection-rules/tree/main/rules/integrations/openshell) use it to detect signs of AI agent abuse, such as suspicious egress, blocked HTTP writes, and control failures.

### Key takeaways

-   Read the event class and policy action together to spot blocked writes.
-   Follow the executable, policy name, and finding ID to the rule that matched.
-   Check event time, ingest time, and source IDs before interpreting a burst.

## How NVIDIA OpenShell handles an outbound request

OpenShell runs an agent inside a policy-controlled sandbox. The [gateway](https://docs.nvidia.com/openshell/about/architecture) manages the sandbox and distributes its settings and policy. The trusted supervisor makes network decisions on the other side of the isolation boundary. On Linux, Landlock restricts filesystem access, while seccomp-based interception hands network operations to the supervisor. The compute driver determines how the components connect.

![Diagram showing how NVIDIA OpenShell handling an outbound request](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eb934f0c4437b372.png) *Figure 1. OpenShell enforcement and the Elastic collection path.*

### Name resolution and connection authorization

On the [transparent network path](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/network-rules), OpenShell can answer sandbox Domain Name System (DNS) queries with placeholder addresses. When a client connects to one, the supervisor uses the associated hostname to evaluate policy and resolve the actual destination. The connection policy can scope access to the host, port, and executable. A process can receive a DNS answer and still be denied when it opens the connection.

For a scripted request, the [executable OpenShell observes](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/manage-policies) may be the interpreter, such as `/usr/bin/python3.12`. Look for the script in the command line when the source supplies it. When you compare an event with the policy’s binary list, use the executable’s real path, not a symlink. A missing entry doesn’t mean the policy was bypassed: a [rule also applies to processes that a listed binary starts](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/network-rules#binary-matching), so a tool launched by an allowed agent can use the agent’s rule. The event records only the immediate parent, so to find the listed binary, follow the process ancestry back from `parent_process` within the same sandbox.

### HTTP request authorization

An inspected endpoint adds a second decision. On a Representational State Transfer (REST) endpoint, [layer seven (L7) rules](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/network-rules) can authorize a method and path after the network connection is admitted. That is how a sandbox can read a repository and still be blocked from writing an issue. For endpoint request rules, audit mode, the default, records policy violations while allowing them through. Enforce mode blocks them, and the blocked-write detection below only fires for endpoints set to enforce. Confirm the mode before interpreting an allowed request.

## Collect and read the OpenShell audit stream

On Linux, [enable the OCSF export](https://docs.nvidia.com/openshell/observability/ocsf-json-export) for one sandbox. OCSF is the Open Cybersecurity Schema Framework, which classifies events such as network activity and policy changes. Leave `ocsf_schema_version` unset to retain container fields in native OCSF 1.8.0. The supervisor writes rotating `/var/log/openshell-ocsf.YYYY-MM-DD.jsonl` files. Share that directory with the collecting Elastic Agent. Older OpenShell versions used `.log`.

```
openshell settings set my-sandbox --key ocsf_json_enabled --value true
```

In Kibana, add [NVIDIA OpenShell](https://www.elastic.co/docs/reference/integrations/openshell#onboard-and-configure) to the agent policy. Set `Paths` to the mount as seen by the agent. Integration 0.1.0 is in technical preview and requires Kibana 9.4.0 or later. For Windows MXC, configure the gateway’s Event Tracing for Windows (ETW) audit consumer and durable JSON Lines sink.

OpenShell emits events in the Open Cybersecurity Schema Framework (OCSF). The integration ingests them and maps supported fields to the Elastic Common Schema (ECS), so they work with the same detections, dashboards, and investigations as the rest of your Elastic telemetry. OCSF-specific attributes are kept under `openshell.ocsf`. Use `logs-openshell.ocsf-*` in Discover to check the observer, sandbox ID, and event class. The class tells you which part of the operation the [integration record](https://www.elastic.co/docs/reference/integrations/openshell) describes.

| event.code | OCSF class | What to inspect | |:---- |:---- |:---- | | `4001` | Network Activity | DNS or connection decision, destination, executable | | `4002` | HTTP Activity | Method, path, policy rule, HTTP status when present | | `2004` | Detection Finding | Supervisor finding ID in `rule.id`, severity, evidence | | `5019` | Device Config State Change | Policy revision and configuration failure | | `6002` | Application Lifecycle | Supervisor lifecycle and failed stops | | `1007` | Process Activity | Process and parent fields when emitted | | `4007` | Secure Shell (SSH) Activity | Supervisor socket sessions in our validation | | `0` | Base Event | Relay open and close and other operational events |

Source denials and findings can have `event.kind: alert`. Elastic Security creates a separate detection alert when an enabled rule matches.

## Follow the fields through the OpenShell ingest pipeline

The [OpenShell ingest pipeline](https://github.com/elastic/integrations/blob/8c0dc2b9244e2ccd45eb35784e164d538676bbe0/packages/openshell/data_stream/ocsf/elasticsearch/ingest_pipeline/default.yml) parses each JSON line, derives the event category and type, and copies values the rules can search. Start with the fields below when a record looks different from your expectation.

| OpenShell evidence | Where to look in Elastic | What it tells you | |:---- |:---- |:---- | | DNS refusal | `openshell.ocsf.activity_name`, `event.reason` | `Refuse` with `policy_dns_upstream_no_data` points to DNS resolution. | | Connection stopped before relay | `event.reason` | `transparent_tcp_policy_denied` identifies an outbound attempt blocked by connection policy. | | Matched policy and enforcing check | `rule.name`, `rule.category` | `github_api` names the policy in our lab. `opa`, `l7`, and `request-authority` identify separate checks. | | OpenShell-specific runtime details | `openshell.ocsf.unmapped` | Can carry the policy generation, mapping identifiers, or allowed ports when OpenShell supplies them. |

For network events, `actor.process` is the initiating process. On a Process Activity record, the top-level `process` can instead be the subject, with `actor.process` used as a parent fallback. The pipeline drops placeholder executable names such as `unknown`, process IDs of `0`, and command lines of `/dev/null`. A denied event can still match a destination rule when its executable is absent. The first-seen executable rules require that field.

When fields are missing across the stream, check the source schema and the agent’s file path. For `event.kind: pipeline_error`, look at `error.message` and the preserved `event.original` before changing a rule. A malformed record and a clean policy decision with partial process attribution call for different fixes.

## Follow a blocked connection to cloud metadata

Cloud metadata services sit near the workload and can expose instance information or credentials, depending on the cloud and configuration. A metadata request from an SDK can be normal. From a sandbox built to read repositories, it raises a question about why that workload needs a cloud identity at all.

In the lab, a class `4001` record shows `/usr/bin/curl` trying to connect to `169.254.169.254:80`. OpenShell recorded `event.action: denied`, `event.outcome: failure`, and `event.reason: transparent_tcp_policy_denied`. In the [native OCSF record](https://docs.nvidia.com/openshell/observability/ocsf-json-export), that detail comes from `status_detail`. It identifies a decision made before relay. You can have this record even when an upstream service received no request.

![OpenShell connection to cloud metadata error](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91c26e5be681267c.jpg) *Figure 2. OpenShell denies a connection to cloud metadata.*

The [cloud metadata rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/credential_access_openshell_sandbox_cloud_metadata_access.toml) checks egress connections to known metadata addresses or the Google Cloud metadata hostname. Severity is `medium` for a denial and `high` for an allowed connection. OpenShell policy cannot authorize link-local metadata addresses such as 169.254.169.254, so treat an allowed match there as a possible enforcement gap and check the policy and supervisor state first. For other metadata destinations, use the sandbox's workload identity and cloud audit records to check for credential use or follow-on API calls.

Two neighboring rules cover different destinations. The [private-network rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/discovery_openshell_sandbox_private_network_connection.toml) covers private, loopback, and link-local addresses, with exclusions for infrastructure such as common metadata endpoints. An internal artifact mirror can be legitimate. The [IP literal or non-web port rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/command_and_control_openshell_ip_literal_or_nonweb_port_egress.toml) matches an IP with no recorded domain, or an outbound port outside 80 and 443, in allowed or denied traffic. For the IP-only case, check DNS or endpoint telemetry before drawing a conclusion about how the client resolved the address.

## Detect repeated denials and first-seen executables

A retry loop can make one missing dependency noisy. The [denied connection burst rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/discovery_openshell_denied_connection_burst.toml) looks for denials spread across destinations. It starts with denied class `4001` egress events categorized as connections and carrying a destination domain. It groups them by `container.id` and requires at least 25 matching documents and ten distinct domains in a six-minute lookback. In the lab window below, one sandbox met both conditions.

![Discover returning matching documents](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f15ecfaf9148f900.png) *Figure 3. Discover returned 108 matching documents across 12 domains.*

The 108 documents represented 54 distinct `event.id` values. Each ID appeared twice with the same event timestamp in one backing index. The rule counts matching documents, so check source IDs before reporting how many events occurred. The 54 distinct IDs still cleared the count threshold, and the domain count stayed at 12.

Read the domain list and decision reason before interpreting the burst. Some class `4001` records in the December tests had both the `connection` type and an OCSF activity of `Refuse`. Their reason, `policy_dns_upstream_no_data` points to DNS resolution. `transparent_tcp_policy_denied` points to a connection policy decision.

The new-terms detections look for changes in **who initiated** a connection. [Allowed egress by unusual binary](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/command_and_control_openshell_allowed_egress_unusual_binary.toml) tracks `process.executable` across allowed matches in scope. [Policy-denied egress by unusual process](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/command_and_control_openshell_unauthorized_binary_egress.toml) tracks the pair `container.name` and `process.executable` on transparent TCP policy denials. Both use 14 days of history. The same path may already be common across the deployment and still be new for one sandbox name. Compare the first-seen event with the image or dependency rollout. A changed path can create a new term even when the workload is doing the same job.

## Detect a write to an otherwise allowed API

To see both policy decisions in one test, we used the `github_api` policy in an OpenShell 0.1.11 sandbox. The [OpenShell network policy tutorial](https://docs.nvidia.com/openshell/latest/tutorials/first-network-policy) uses the same public test repository to show how a REST policy can allow a read and reject a write. The lab data shows allowed network opens under `github_api`. An allowed HTTP `GET` and a denied HTTP `POST` followed within the same second, in the same sandbox.

![Detecting a write to an allowed API](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5e983eba9ea22ac6.jpg) *Figure 4. Discover shows the blocked POST and its policy name.*

Here the path was `/repos/octocat/hello-world/issues`. The HTTP event recorded which operation the client attempted. The network opens in this test had `rule.category: opa`, for Open Policy Agent. The HTTP write had `rule.category: l7`. The two categories tell you which policy decision each event describes. `http.response.status_code` was absent on this denied POST in our ingest, so the recorded action and policy category are the evidence for the denial.

The [mutating HTTP request rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/impact_openshell_l7_mutating_request_denied.toml) looks for class `4002` egress access with `event.action: denied`, `rule.category: l7`, and one of four methods: \* `DELETE`, `PATCH`, `POST`, or `PUT`. It can catch a blocked API write even when the network opens look routine. To triage a match, check the policy name, the method and path, and the sandbox’s assigned task. A client or integration that calls a write endpoint during initialization can produce the same shape.

## Detect a request whose authority changes

The HTTP authority tells the server which host and, when supplied, port the client is addressing. It can come from the HTTP `Host` header. The [OpenShell authority check](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/manage-policies) compares that value with the approved connection destination. The test below used a `GET`, so it illustrates a different policy decision from the blocked write.

![ OpenShell authority check](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/20f32145557c6e9e.jpg) *Figure 5. A denied GET and its supervisor finding in Discover.*

In the test sandbox window, the HTTP record carried `event.reason: request_authority_mismatch` and status `403`. Its policy category was `request-authority`. The second record used class `2004` and the finding ID `openshell.http.request_authority_mismatch`. The [authority mismatch rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/command_and_control_openshell_http_authority_mismatch.toml) checks for that exact ID on a denied alert-kind finding. The HTTP log is useful for triage because it supplies the request and response context.

The following event times are in Coordinated Universal Time (UTC).

| Event time (UTC) | Class | What we observed in the same sandbox | |:---- |:---- |:---- | | 09:15:37.931 | `4001` | Allowed network open under `github_api` | | 09:15:38.007 | `4002` | Allowed `GET` | | 09:15:38.229 | `4002`, `2004` | Separate `GET` denied with `403`, plus the authority finding | | 09:15:38.450 | `4002*` | Denied `POST` to the issues endpoint |

In Discover, filter by `container.id` and sort by event time to recover this sequence. To tie an HTTP event to a specific Transmission Control Protocol (TCP) connection, look for a connection identifier or corroborate the socket with endpoint telemetry. A proxy or client configured with a different authority can explain the mismatch, so check the expected destination and initiating process before escalating.

## Detect failures in the controls themselves

A sandbox can also emit findings about its own enforcement. A burst of denied traffic soon after a rollout is a good example of why this matters. Under OpenShell’s default [policy validation failure mode](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/manage-policies), a revision that fails to load can block network traffic until a valid policy is loaded. Compare the timing of the denials with policy revision events.

-   The [high-risk finding rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/defense_evasion_openshell_high_risk_security_finding.toml) looks for class `2004` findings whose OCSF risk level is High or Critical or whose source severity is at least 4. Critical risk maps to a critical alert. The general rule excludes the authority mismatch ID because it has a dedicated detection.
-   The [configuration degradation rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/defense_evasion_openshell_security_control_configuration_degraded.toml) matches class `5019` changes with a failure outcome or status. It also matches events of severity 3 or higher with relevant messages about controls such as policy, Landlock, Transport Layer Security (TLS), or credentials. Compare the effective policy with the intended revision.
-   The [unexpected supervisor failure rule](https://github.com/elastic/detection-rules/blob/0fe06b9/rules/integrations/openshell/impact_openshell_supervisor_unexpected_failure.toml) matches a failed class `6002` stop. Source severity 5 maps to a critical alert. OpenShell's OCSF export is best-effort, and the supervisor retains only three daily files, so a gap can also mean records were dropped or rotated away before collection, not that the sandbox was idle.

### What a policy change can explain

For a class `5019` match, compare the recorded outcome with the revision the gateway expected the sandbox to load. OpenShell’s [policy troubleshooting guide](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/manage-policies) distinguishes a rejected revision from the policy the supervisor actually applies. A failed stop is different evidence again. Compare the last sandbox event with the latest events from other sandboxes on the same collector. If collection stopped for all of them, check the agent and the mounted log path before attributing the gap to one supervisor.

## Which timestamp does the rule use?

The [published rules](https://github.com/elastic/detection-rules/pull/7228) use `event.ingested` as a timestamp override. That tells the detection engine to look for records that recently arrived in Elasticsearch. In Discover, use `@timestamp` to reconstruct when the supervisor actually recorded the activity. The [Elastic Common Schema timestamp definitions](https://www.elastic.co/docs/reference/ecs/ecs-event) describe both clocks.

The allowed open, allowed **GET**, authority mismatch, and denied **POST** in the table occurred around **09:15:38 UTC**. All four arrived at **09:19:17 UTC**, about three minutes and 39 seconds later. A file collected in a batch can deliver older events to the same rule run. For a burst alert, compare the source time span and ingest time span before assigning an event rate to the workload.

## What to anchor on when you validate

Start with the enforcement stage, then read the action and reason. Pivot to nearby events by sandbox ID and time, then compare the executable, destination, and policy name. For a test workload you manage, validate an allowed operation and a known denial so that you can recognize both in Discover before relying on the [prebuilt rules](https://www.elastic.co/docs/solutions/security/detect-and-alert/install-prebuilt-rules) tagged `Data Source: OpenShell`.

The [first ruleset](https://github.com/elastic/detection-rules/pull/7228) uses five of the eight event classes collected by the integration. Nine rules use Elasticsearch Query Language (ES|QL) for event matching or aggregation. The two new-terms rules compare current events with a historical baseline. In the OpenShell 0.1.11 Docker tests, shutdowns produced no Process Activity events and observed SSH records came from local sandbox exec sessions. Validate coverage against the driver and OpenShell version you run.

Keep the test workload and repeat both operations whenever you update the policy, OpenShell, or the integration. Check that the decisions match your intended policy and that the events in Discover still carry the fields your rules use.

## What this changes for defenders

A denied API write can point to a process acting outside its assigned task. A burst of denials after a rollout can point to a policy that failed to load. With OpenShell audit events in Elastic Security, you can trace either alert back to the policy decision and see what the sandbox was still allowed to do.

## NVIDIA OpenShell detection rules for AI agent abuse

Elastic Security includes 11 prebuilt rules for NVIDIA OpenShell audit logs, grouped below by what they look for. Select a rule name to open its definition. All 11 rules run every five minutes.

### Unusual network destinations

| Rule | What it catches | Severity | |:---- |:---- |:---- | | [OpenShell Sandbox Connection to Cloud Instance Metadata Service](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/credential_access_openshell_sandbox_cloud_metadata_access.toml) | The sandbox tries to reach the cloud's credential service | High if allowed, medium if blocked | | [OpenShell Sandbox Connection to Private Network Address](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/discovery_openshell_sandbox_private_network_connection.toml) | The sandbox tries to reach internal systems | Medium | | [OpenShell Sandbox Egress to IP Literal or Non-Web Port](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/command_and_control_openshell_ip_literal_or_nonweb_port_egress.toml) | The sandbox connects to a bare IP address or a non-web port | Medium | | [OpenShell Sandbox Denied Connection Burst](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/discovery_openshell_denied_connection_burst.toml) | The sandbox is blocked many times across many different sites, as if probing its limits | Low |

### Unusual programs

| Rule | What it catches | Severity | |:---- |:---- |:---- | | [OpenShell Sandbox Allowed Egress by Unusual Binary](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/command_and_control_openshell_allowed_egress_unusual_binary.toml) | A program reaches the internet for the first time in 14 days | Medium | | [OpenShell Sandbox Policy-Denied Egress by Unusual Process](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/command_and_control_openshell_unauthorized_binary_egress.toml) | A program that is new to the sandbox is blocked from the internet | Medium |

### Blocked or disguised requests

| Rule | What it catches | Severity | |:---- |:---- |:---- | | [OpenShell Sandbox Mutating HTTP Request Denied by L7 Policy](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/impact_openshell_l7_mutating_request_denied.toml) | The agent tries to change something on an API it was only meant to read, and is blocked | Medium | | [OpenShell HTTP Request Authority Mismatch](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/command_and_control_openshell_http_authority_mismatch.toml) | A request names a different host from the one approved, as if disguising its destination | High |

### Problems with the controls themselves

| Rule | What it catches | Severity | |:---- |:---- |:---- | | [OpenShell High-Risk Security Finding](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/defense_evasion_openshell_high_risk_security_finding.toml) | OpenShell flags a serious security issue of its own | High, or critical when OpenShell rates the finding Critical | | [OpenShell Sandbox Security Control Configuration Degraded](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/defense_evasion_openshell_security_control_configuration_degraded.toml) | A security setting failed to load or was applied only partly | Medium | | [OpenShell Sandbox Supervisor Unexpected Failure](https://github.com/elastic/detection-rules/blob/main/rules/integrations/openshell/impact_openshell_supervisor_unexpected_failure.toml) | The component that enforces policy crashed | High, or critical when OpenShell reports its highest severity |

## References

-   [NVIDIA OpenShell architecture](https://docs.nvidia.com/openshell/about/architecture)
-   [OpenShell network rules and request inspection](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/network-rules)
-   [OpenShell policy management and troubleshooting](https://docs.nvidia.com/openshell/v0.1.11/how-it-works/policies/manage-policies)
-   [OpenShell OCSF JSON export](https://docs.nvidia.com/openshell/observability/ocsf-json-export)
-   [Elastic’s NVIDIA OpenShell integration](https://www.elastic.co/docs/reference/integrations/openshell)
-   [NVIDIA OpenShell detection rules](https://github.com/elastic/detection-rules/pull/7228)
-   [Living off the coding agent](https://www.elastic.co/security-labs/threat-command/coding-agent-launchagent-tunnel-detection)

## About Elastic Security Labs

Elastic Security Labs is the threat intelligence branch of Elastic Security dedicated to creating positive change in the threat landscape. Elastic Security Labs provides publicly available research on emerging threats with an analysis of strategic, operational, and tactical adversary objectives, then integrates that research with the built-in detection and response capabilities of Elastic Security.

Follow Elastic Security Labs on Twitter [@elasticseclabs](https://twitter.com/elasticseclabs?ref_src=twsrc%5Egoogle%7Ctwcamp%5Eserp%7Ctwgr%5Eauthor) and check out our research at [www.elastic.co/security-labs/](https://www.elastic.co/security-labs/).
