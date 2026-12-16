---
title: How the Elastic InfoSec team collects Linux security telemetry from 2 million containers a day with Auditbeat
source: https://www.elastic.co/security-labs/blog/auditbeat-linux-cloud-server-monitoring
source_host: www.elastic.co
clip_date: 2026-12-17T02:06:08+08:00
trace_id: 959151b8-0493-49db-a91c-bfffeae51d81
content_hash: 13c5f81a975f323dddbf3caedb078cb64fb97e4e8f4e7a76e4810cd78ba46301
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-816a-82e7-d5cf8cba648c
ioc:
  cves:
    - CVE-2026-114938
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

More than two million containers run in [Elastic Cloud](https://www.elastic.co/docs/deploy-manage/deploy/elastic-cloud) in a single day, and the Elastic InfoSec team collects security telemetry from all of them, using [Auditbeat](https://www.elastic.co/docs/reference/beats/auditbeat), with just one binary and config file, along with a certificate. These logs have caught real-world zero-day remote code execution exploits against our cloud services. In one case, a bug bounty researcher found a vulnerability, and our detection rules alerted us before the report arrived. In this blog post, we cover the detections that we run on Auditbeat process, network, and file events, along with how our site reliability engineering (SRE) teams deploy it. We also cover which settings we consider required, and how we filter out the noise before it reaches our cluster. At the end of the post, there’s an example config that you can use as a starting point.

Most Linux systems in any cloud environment are never touched by a person, because services like Terraform, Kubernetes, or a continuous integration (CI) pipeline create and manage them as code. They run for a few hours or weeks, and then they’re replaced by a new one. Nobody is going to log in and manually run an installer, and the teams who manage the systems want everything on the image to be defined in code, including all settings in the security tooling. Collecting security telemetry from these systems is a different problem than protecting a workstation. A system may only exist for a few hours, but you still need to know what’s happening on it. Nearly all Linux detection rules in a security information and event management (SIEM) platform are built on the same types of events, including process executions with their parent process and network connections, along with file activity.

Auditbeat is a lightweight agent from Elastic's [Beats](https://www.elastic.co/docs/reference/beats) family. It runs on a host and collects security events, and it sends them to [Elasticsearch](https://www.elastic.co/docs/reference/elasticsearch). On Linux, it reads process executions, network connections, file access, and user logins from the Linux Audit Framework in the kernel. This is the same source that `auditd` uses, and Auditbeat takes its place. It also monitors directories for file changes and records the hash of each changed file.

At Elastic, our InfoSec team operates as Customer Zero. We run the newest versions of Elastic's products in our own production environment, and we’re the first and most demanding user of everything we ship. We protect our workstations with [Elastic Defend](https://www.elastic.co/docs/solutions/security/configure-elastic-defend), and we’ve been using Auditbeat to monitor our Linux servers and containers for [more than seven years](https://www.elastic.co/blog/elastic-on-elastic-data-collected-to-the-infosec-siem). In addition to the containers in Elastic Cloud, all of our continuous integration and continuous deployment (CI/CD) and core infrastructure Linux systems have Auditbeat installed.

## What Auditbeat lets us detect on Linux servers

An attacker with an exploit that nobody has seen before still has to do something after the exploit works. They start a shell or download a second stage, or they read the credentials on the host. We don't need a signature for the exploit to see any of that, and this is how Auditbeat logs have detected zero-day exploits in our environment.

When building detections using Auditbeat on cloud systems, you have an advantage because deployment scripts almost always manage and run these systems with no human activity. This makes it possible to create a reliable baseline of normal activity, which gives you detection rules that catch human or agent activity on your cloud hosts.

We’ve found recently that this is also an effective way to detect the new agentic red team frameworks. The speed and complexity that worry defenders also make these attacks stand out against your baseline, and they generate a high number of alerts.

### Detecting zero-day exploits with Auditbeat process events

Several years ago, a security researcher participating in our bug bounty program found a zero-day vulnerability that gave them remote code execution within a container. Our [Elastic Security](https://www.elastic.co/docs/solutions/security) [detection rules](https://www.elastic.co/docs/solutions/security/detect-and-alert) that use Auditbeat alerted us, and we could respond and isolate the system before the researcher had submitted the report. We had no knowledge of the vulnerability, but we did know which parent-to-child process relationships are normal on our containers, and the commands that the researcher ran weren’t on that list. Detecting something as simple as a strange parent process of a benign process like `id` can save you from a large-scale incident.

The detection is relatively simple. For each service running in your containers, you query the Auditbeat logs to create a list of known good child processes. Then, you create a detection rule that alerts on any other child process. Do this for any service that processes untrusted data.

Replace the path with the location of your own service and the [`NOT IN`](https://www.elastic.co/docs/reference/query-languages/esql/functions-operators/operators#esql-in-operator) list with the child processes that you see in your own environment. These types of detections also caught our internal testing of the recent Java4Shell vulnerability (CVE-2026-114938) by detecting strange child processes of `java`. We would be blind to this activity without the Auditbeat logs containing the parent process information on each event.

### Detecting payload downloads with curl and wget

Downloading a tool or payload is one of the first things that an attacker does on a compromised host, and they usually do it using `curl` and `wget`. Package managers and CI jobs use the same binaries constantly, which makes these rules noisy. We wrote about how we manage that in [How Elasticsearch ES|QL COMPLETION turns noisy curl and wget rules into high-fidelity cloud security alerts](https://www.elastic.co/security-labs/blog/esql-completion-curl-wget-detection-triage). Those rules use the Auditbeat process events described in this post.

### How Auditbeat sees inside containers and Kubernetes pods

Because the audit framework is part of the kernel and every container on a node shares that kernel, Auditbeat on a host can see the processes and network connections of every container and pod running there. File watches and file integrity monitoring follow the paths in the config, so they cover the files on the host and not the files inside each container. Nothing has to be added to the application images, and the teams who build them don't have to do anything. On Kubernetes, Auditbeat runs as a [DaemonSet](https://www.elastic.co/docs/reference/beats/auditbeat/running-on-kubernetes) with one pod per node. On Docker hosts, it runs as a [container](https://www.elastic.co/docs/reference/beats/auditbeat/running-on-docker) or as a service on the host. The `container.id` field and the [Kubernetes](https://www.elastic.co/docs/reference/beats/auditbeat/add-kubernetes-metadata) or [Docker](https://www.elastic.co/docs/reference/beats/auditbeat/add-docker-metadata) metadata tell us which pod, namespace, or container the activity came from.

### Monitoring AI agent activity on Linux servers

An increasing number of the changes on our systems are now made by AI agents instead of people. An agent that runs commands on a server shows up in the Auditbeat logs the same way a person does. Every command that it runs is a process event, and the session metadata shows the agent as the parent of that command or as its *entry leader* (the process that started the session). That helps us tell the difference between a command that an engineer typed over Secure Shell (SSH) and one that an agent decided to run, and the file events show us what the agent changed.

## Why Auditbeat fits Linux servers that are managed as code

Auditbeat is a single binary that reads a YAML file. It doesn’t need to enroll with a management server before it starts working, and there’s no policy to assign in a console. To get coverage on a new type of system, we give the SRE team that owns it three things:

-   The Auditbeat binary or container image.
    
-   Our `auditbeat.yml` config file.
    
-   The certificate that Auditbeat uses to send logs to our cluster.
    

The team decides how these three things get onto the system. It already has a way to put files on a host and start a service at boot, and Auditbeat fits into whatever that is.

**Platform**

**How the three pieces are delivered**

Kubernetes

A [DaemonSet](https://www.elastic.co/docs/reference/beats/auditbeat/running-on-kubernetes) runs the Auditbeat image on every node. The config is a ConfigMap, and the certificate is a Secret.

Terraform and cloud-init

The package is baked into the machine image or installed from user data, which also writes the config and certificate and enables the service.

Docker

The [official image](https://www.elastic.co/docs/reference/beats/auditbeat/running-on-docker) runs with the config and certificate mounted as volumes.

Ansible, Puppet, Chef

The package is installed, the config is a template, and the service is managed like any other.

We don't send the certificate to the teams as a file. We place it in a secrets vault path, and their deployment scripts read it from there. When we need to update the certificate, we update the vault path instead of manually updating the file on each system.

Following is an example of a user data script for a Debian-based virtual machine (VM):

#!/bin/bash # Install Auditbeat, add the config and certificate, start it on boot. set -euo pipefail AUDITBEAT_VERSION="9.6.0" # use the version you have tested curl -fsSL -O "https://artifacts.elastic.co/downloads/beats/auditbeat/auditbeat-${AUDITBEAT_VERSION}-amd64.deb" curl -fsSL -O "https://artifacts.elastic.co/downloads/beats/auditbeat/auditbeat-${AUDITBEAT_VERSION}-amd64.deb.sha512" # Verify the download before it is installed as root. The script stops here if the check fails. sha512sum -c "auditbeat-${AUDITBEAT_VERSION}-amd64.deb.sha512" dpkg -i "auditbeat-${AUDITBEAT_VERSION}-amd64.deb" install -m 600 /opt/bootstrap/auditbeat.yml /etc/auditbeat/auditbeat.yml # Read the certificate from Vault. Rotating it doesn't require a change to this script. # Assumes VAULT_ADDR is set and the host is already authenticated to Vault. install -d -m 700 /etc/auditbeat/certs for f in ca.crt auditbeat.crt auditbeat.key; do vault kv get -field="$f" secret/CHANGE_ME/auditbeat > "/etc/auditbeat/certs/$f" done chmod 600 /etc/auditbeat/certs/\* # Fail here if the config or certificate is wrong, before the service starts. auditbeat test config -c /etc/auditbeat/auditbeat.yml # Auditbeat manages the audit rules itself, so the auditd service has to be stopped. systemctl disable --now auditd 2>/dev/null || true systemctl enable --now auditbeat

Because the config is a file, it lives in Git and changes go through a pull request (PR) like any other change to the environment. On Kubernetes, the config ships as a versioned Helm chart. CI lints and unit-tests the chart, and we roll out each new version to one environment at a time. We add custom fields to every event so that we can see which team owns each system and which version of the config it’s running.

There are things that Auditbeat doesn’t do. For example, It isn’t an endpoint detection and response (EDR) tool. It also won’t block malware, and it can’t isolate a host. You can't push a new policy to every system from Kibana. On our workstations, we want those features and we use Elastic Defend to get them. On servers that are managed through cloud systems and regularly rebuilt from code, what we need is the telemetry for our SIEM detection rules. Auditbeat gives us that without the overhead of deploying and managing a full EDR agent and management system.

Auditbeat is one of three ways to get this data from an Elastic agent. Which one fits depends on how the systems are managed:

**Auditbeat**

**Elastic Agent (Auditd Manager + File Integrity Monitoring \[FIM\])**

**Elastic Defend**

Process, network, file events

Yes

Yes

Yes

Response (block, isolate)

No

No

Yes

Policy management

Config file in Git

Fleet

Fleet

Enrollment required

No

Yes

Yes

Best fit

Hosts defined entirely in code

Hosts that you manage centrally

Endpoints that need response

The audit rules in this post also work in the [Auditd Manager](https://www.elastic.co/docs/reference/integrations/auditd_manager) integration.

## How the Auditbeat config file works

Everything that Auditbeat does is defined in `auditbeat.yml`. The file has four parts: custom fields, modules, processors, and output. We show each part below, with a short example, and the complete example config is at the end of this post.

### Custom fields: Tag every event with team and config version

\# Custom fields: added to every event fields_under_root: true fields: team: "${AB_TEAM:unknown}" security_group: "${AB_SECURITY_GROUP:unknown}" config: version: "1.0.0"

The first part of the config adds our custom fields to every Auditbeat document. These can be anything you want, and they can be static values or dynamically populated from environment variables. This example adds three fields: `team`, `security_group`, and `config.version`. When an alert fires on a container system, the team that owns it and its security group are already in the document. When we release a new version of the config, a query on the version field shows us which systems are still running an old one.

The values don't have to be static. Auditbeat replaces `${VAR}` in the config with the value of an environment variable when it starts, and `${VAR:default}` sets the default value to use when the variable is missing. In the example above, the team name and a security group field are filled in this way and set to `unknown` if missing. The config file stays the same on every system, and the deployment script supplies the values that are different.

Following is an example for AWS. It reads the security groups from the instance metadata service and sets them in the environment to pass them to the Auditbeat service. Add it to the deployment script before the service is started.

\# Read the security groups from the instance metadata service (AWS IMDSv2). TOKEN=$(curl -fsS -X PUT "http://169.254.169.254/latest/api/token" \\ -H "X-aws-ec2-metadata-token-ttl-seconds: 60") SECURITY_GROUP=$(curl -fsS -H "X-aws-ec2-metadata-token: ${TOKEN}" \\ "http://169.254.169.254/latest/meta-data/security-groups" | paste -sd, -) # Pass the values to the Auditbeat service as environment variables. install -d /etc/systemd/system/auditbeat.service.d cat > /etc/systemd/system/auditbeat.service.d/fields.conf <<EOF \[Service\] Environment="AB_TEAM=platform-sre" Environment="AB_SECURITY_GROUP=${SECURITY_GROUP}" EOF systemctl daemon-reload

A value with commas becomes a list, so an instance with two security groups gets both of them in the `security_group` field. The variables are read when Auditbeat starts. If a value changes on a running system, Auditbeat doesn’t update the field until the service restarts.

For AWS instance tags, you don't need a script. The `add_cloud_metadata` processor adds them as `aws.tags.*` when you allow tags in the instance metadata. This only works on AWS. On other cloud providers, the processor adds the account, region, and instance details, but not labels or tags, so use the environment variable method above for those.

### Auditbeat modules: auditd, file_integrity, and system

\# Modules: what is collected auditbeat.modules: - module: auditd audit_rules: | -a always,exit -F arch=b64 -S execve,execveat -k exec # Processors on a module only see the events of that module. processors: - add_session_metadata: backend: "auto" - module: file_integrity paths: - /etc - module: system datasets: \[host, user, package\]

A [*module*](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-modules) is a data source, and you can choose multiple modules to collect different types of data from each host. The [auditd module](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-module-auditd) subscribes to the Linux Audit Framework in the kernel and reports process executions and network connections, as well as access to the files that we tell it to watch. The [file_integrity module](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-module-file_integrity) watches directories and sends an event with the file hash when a file is created or changed, or if one is deleted.

The auditd module reports what its `audit_rules` ask for. The rules use the same syntax as `auditctl`, so existing audit rules can be copied in. Each rule can have a key, set with `-k`, and Auditbeat adds that key to the event as a tag. This is how you find out which rule created an event when you’re looking for noise.

Auditbeat has three modules, and they’re all useful for monitoring host security. This is how we use each one:

-   **auditd.** It’s in every Auditbeat config we run. It’s the source of the process and network events that our detection rules are built on.
    
-   **file_integrity.** It’s also in every config we run. We point it at system binaries, SSH and sudo settings, cron, and systemd units.
    
-   [**system**](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-module-system)**.** An inventory of the host; that is, who has an account, what’s installed, and what’s running. It has six datasets, and you enable the ones you want:
    

-   [`host`](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-dataset-system-host). The hostname, Internet Protocol (IP) and MAC addresses, operating system (OS) version, and boot time.
    
-   [`user`](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-dataset-system-user). The user accounts and their groups, with an event when an account is added or changed or if one is removed. Set `user.detect_password_changes: true` to also report password changes.
    
-   [`package`](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-dataset-system-package). The installed dpkg or rpm packages, with an event when a package is installed or updated, or if one is removed.
    
-   [`login`](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-dataset-system-login). Successful and failed logins, read from `/var/log/wtmp` and `/var/log/btmp`.
    
-   [`process`](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-dataset-system-process). An event when a process starts or stops, read from `/proc`. This isn’t necessary if the auditd module is collecting these events.
    
-   [`socket`](https://www.elastic.co/docs/reference/beats/auditbeat/auditbeat-dataset-system-socket). Network flows, with byte and packet counts and the process that owns each one. It uses kprobes and isn’t available on ARM. This isn’t necessary if the auditd module is collecting these events.
    

The configs for our infrastructure and CI systems enable three of the datasets (`host`, `user`, and `package`), with password change detection turned on. Each host checks for changes every minute and sends its full list of users and packages once a day. Our configs don’t enable `login`, `process`, or `socket` because we collect the login, process, and network events using the auditd module instead. The system module is optional, and nothing else in this post depends on it.

### Processors: Enrich events, or drop them before they’re sent

\# Processors: what happens to every event before it is sent processors: # Drop Metricbeat's own connections on port 443. - drop_event: when: and: - equals: event.module: "auditd" - equals: event.action: "connected-to" - equals: process.executable: "/usr/share/metricbeat/bin/metricbeat" - equals: destination.port: "443" # Drop PostgreSQL writing to its own data files. - drop_event: when: and: - equals: event.module: "auditd" - regexp: process.executable: '^/usr/lib/postgresql/\[0-9\]+/bin/postgres$' - regexp: file.path: '^/var/lib/postgresql/' # Enrichment processors come after the drop filters, so events that # are dropped are never enriched. add_session_metadata is the exception. # It is set on the auditd module, as shown in the modules example. - add_cloud_metadata: ~

A processor changes or removes an event after a module creates it and before it’s sent. We use processors for two jobs:

-   **Enrichment.** Processors like `add_session_metadata` and `add_cloud_metadata` add the context that our detection rules and analysts need.
    
-   **Dropping noise.** The `drop_event` processor discards events that match a condition, so they never leave the host. This processor is very valuable because it lets you collect and store only what you need to, without wasting money collecting events that you don’t need.
    

Two more processors are worth knowing about when you’re tuning volume:

-   `drop_fields` removes fields from every event, which makes each event smaller.
    
-   `rate_limit` caps the number of events per minute for a key, such as `process.name`. Use it with care, because everything over the limit is dropped.
    

You can set processors in two places. A processor listed under a module only applies to the events of that module, and it runs first. For example, `add_session_metadata` has to be set on the auditd module. The top-level `processors` list applies to every event from all modules, and those processors run in the order that they’re listed.

### Output: Sending events to Elasticsearch or Logstash

\# Output: where the events go and the certificate used to send them output.elasticsearch: hosts: \["https://CHANGE_ME:443"\] ssl.certificate: "/etc/auditbeat/certs/auditbeat.crt" ssl.key: "/etc/auditbeat/certs/auditbeat.key"

The output section tells Auditbeat where to send the events and points to the certificate files that the deployment script wrote to disk. Nothing else in the file is specific to one system, which is why you can use the same config everywhere.

Note: This example sends directly to Elasticsearch, which is the simplest setup for a smaller fleet. Internally, we send to a Logstash cluster with `output.logstash`. Logstash terminates the connections from thousands of hosts, so Elasticsearch only sees a small number of bulk clients, and it gives us one place to enrich events on ingest.

You can list more than one host. Each event is sent to one of them, which balances the load. By default, Auditbeat spreads the events across all the hosts in the list and keeps sending to the others if one becomes unreachable. The hosts have to belong to the same cluster with the same certificate because Auditbeat only allows a single output. (The [Elasticsearch output](https://www.elastic.co/docs/reference/beats/auditbeat/elasticsearch-output) documentation has the details.)

If the output is unreachable, Auditbeat holds the events in a memory queue and sends them when the connection comes back. The default queue holds 3,200 events, and it isn’t circular. By default, when it’s full, the kernel starts to discard new audit events, and Auditbeat logs `kernel lost events`. On kernels older than 3.14, Auditbeat drops the new events itself. The memory queue is also lost when Auditbeat restarts. For systems that have to get through a longer outage, the [disk queue](https://www.elastic.co/docs/reference/beats/auditbeat/configuring-internal-queue) stores pending events on disk, up to a size that you set.

## Session metadata: Adding parent process names to Linux audit events

A raw audit event for a process execution tells you the process ID (PID) and the parent PID. It doesn’t tell you the name of the parent process, and you can't write a detection rule against a PID. Most of the useful Linux detections depend on process relationships. Shells start thousands of times a day on a busy server, but a shell started by the Java process that runs your web application is something you want to look at.

The [add_session_metadata](https://www.elastic.co/docs/reference/beats/auditbeat/add-session-metadata) processor fixes this. It uses extended Berkeley Packet Filter (eBPF) or kprobes to keep a database of every process running on the system. It enriches each event with the details of the parent process and the session leader, as well as details of the process group leader and the entry leader. The *entry leader* is the process that started the session, such as `sshd` or a container runtime, so every command can be traced back to how it got onto the system. The Auditbeat documentation describes this as the data that enables [Session View](https://www.elastic.co/docs/solutions/security/investigate/session-view) in Elastic Security, where an analyst can open an alert and see the full session around it. Session View needs the appropriate Elastic subscription or Elastic Cloud Serverless (Serverless) feature tier, so check that yours includes it.

The processor has to be attached to the auditd module, and it needs audit rules for `execve`, `execveat`, `exit_group`, and `setsid` so that it can follow processes as they start and exit and as they create new sessions.

auditbeat.modules: - module: auditd processors: - add_session_metadata: backend: "auto" audit_rules: | -a always,exit -F arch=b64 -S execve,execveat -k exec -a always,exit -F arch=b64 -S exit_group -a always,exit -F arch=b64 -S setsid

The `auto` backend tries eBPF first, and then kprobes, and falls back to reading `/proc` on systems that support neither.

Note: The documentation says that the current release of this processor is limited to VMs and bare metal environments. We also run it in a DaemonSet on the Kubernetes nodes that host our containers, where it adds session fields to most process events. When Auditbeat itself runs in a container, the processor needs the host PID namespace (`hostPID: true` in a DaemonSet). The kprobes back end also needs the host directory `/sys/kernel/debug` mounted at the same path, and the eBPF back end needs `/sys/fs/bpf`, as well. Without them, `auto` falls back to reading `/proc`. Check the [documentation](https://www.elastic.co/docs/reference/beats/auditbeat/add-session-metadata) for the privileges that each back end needs, and test it on your own container platform before you rely on it.

## Cloud, container, and host metadata that every event should have

Session metadata tells you about the process. The other processors tell you about the system that the process is running on. An alert on a system that only exists for a few hours is hard to investigate if all you have is a machine generated hostname that no longer resolves.

-   [add_cloud_metadata](https://www.elastic.co/docs/reference/beats/auditbeat/add-cloud-metadata) adds the cloud provider, account, region, and instance ID. This is how we find the owner of a system that has already been deleted.
    
-   [add_process_metadata](https://www.elastic.co/docs/reference/beats/auditbeat/add-process-metadata) adds the `container.id` for processes that run inside a container.
    
-   [add_kubernetes_metadata](https://www.elastic.co/docs/reference/beats/auditbeat/add-kubernetes-metadata) uses that container ID to add the pod name, namespace, and labels.
    
-   [add_docker_metadata](https://www.elastic.co/docs/reference/beats/auditbeat/add-docker-metadata) adds the container name, image, and labels on Docker hosts.
    
-   [add_host_metadata](https://www.elastic.co/docs/reference/beats/auditbeat/add-host-metadata) adds the OS, kernel version, and IP addresses of the host.
    
-   Custom `fields` add our own `team` and `config.version` values.
    

## File integrity monitoring on Linux: What changed and who read it

### Monitoring changes to critical system files

The file_integrity module is easy to configure. You give it a list of directories, and it sends an event every time a file in one of them is created or modified, with the hash of the new file, or when one is deleted.. We recommend starting with the following paths:

-   `/bin`, `/sbin`, `/usr/bin`, `/usr/sbin`, and `/usr/local/bin` for replaced or newly added binaries.
    
-   `/etc` with `recursive: true`, which covers `sshd_config`, `sudoers.d`, `pam.d`, `ld.so.preload`, cron directories, and systemd units.
    
-   `/usr/lib/systemd/system` and `/var/spool/cron` for persistence outside of `/etc`.
    
-   `/root/.ssh` for new entries in `authorized_keys`.
    
-   `/home` with `recursive: true` on systems where users or service accounts log in, for their `authorized_keys` files.
    

A rule on these events can be very simple. This [Kibana Query Language (KQL)](https://www.elastic.co/docs/explore-analyze/query-filter/languages/kql) query finds any change to an `authorized_keys` file, for root or for any user under `/home`. The two paths are grouped in parentheses with `or`. The wildcard path isn’t quoted, because KQL only treats `*` as a wildcard outside of quotes:

event.module: "file_integrity" and file.path: ("/root/.ssh/authorized_keys" or /home/\*/.ssh/authorized_keys) and not event.action: "initial_scan"

The query leaves out the `initial_scan` events that the module sends for every file when it starts.

Set `hash_types: [sha256]`. The default is SHA-1, and SHA-256 is what your threat intelligence feeds and other tools will have.

The module has one limitation. The default `fsnotify` back end tells you that a file changed, but not which process or user changed it, and the back end you pick is a tradeoff between attribution and maturity.

**fsnotify**

**kprobes**

**ebpf**

Reports which process changed the file

No

Yes

Yes

Availability

Every host

Needs kernel support

Needs kernel support

Maturity

Default, generally available

Technical preview

Technical preview

Selected by `auto`

Yes

No

No

If the host can’t run it

n/a

File monitoring is off

File monitoring is off

We use `ebpf` or `kprobes` where the host supports it, and set the back end with the `AB_FIM_BACKEND` environment variable rather than changing the config file.

### Detecting processes that read SSH and cloud credential files

The file_integrity module only reports changes. An attacker who steals an SSH key or cloud credentials doesn’t change the file. They read it. To see reads, we use file watches in the auditd module with the read permission added:

audit_rules: | -w /root/.ssh/ -p rwa -k credential_access -w /root/.aws/ -p rwa -k credential_access -w /root/.kube/config -p rwa -k credential_access

These events have an `event.action` of `opened-file`, and they include the full process information, which means that you can alert when the wrong process reads a credential file. `sshd` reading `/root/.ssh/authorized_keys` is normal, but `curl`, `cat`, or a Python script reading `/root/.aws/credentials` is not.

Audit watches don’t support wildcards, so there’s no way to write a single rule for `/home/*/.ssh`. You need one line for each path. On cloud servers, this is less of a problem than it sounds because the credentials that matter usually belong to `root` or `ubuntu` or to a small number of known service accounts. A path that doesn't exist on a system will fail to load, so set `ignore_errors: true` on the module if you use the same config on different types of systems.

Elastic also ships a prebuilt rule for this, [Sensitive Identity File Open by Suspicious Process via Auditd](https://github.com/elastic/detection-rules/blob/main/rules/linux/credential_access_auditd_sensitive_cloud_and_host_identity_file_open.toml). It’s written for the Auditd Manager integration, so add `auditbeat-*` to the index pattern if you want to use it with Auditbeat. Then replace the clause `data_stream.dataset:"auditd_manager.auditd"` in the query with `event.module:"auditd"`. Auditbeat events have no `data_stream.dataset` field, so the rule never matches them without this change. The rule only covers root and cluster paths, so add the paths of any other accounts that you watch to its `file.path` list. The setup guide in the rule has a longer list of Kubernetes and cloud credential paths that are worth watching.

## How to reduce Auditbeat ingest costs with drop processors

Audit rules like the ones above create a lot of events, and most of them have no security value. A monitoring agent connects to the same endpoint every few seconds. A database rewrites its own data files all day. If you send all of that to your cluster, you pay to ingest and store it, and your analysts have to search through it.

Auditbeat can filter these events on the host with the [drop_event](https://www.elastic.co/docs/reference/beats/auditbeat/drop-event) processor. Each `drop_event` has a condition, and an event that matches the condition is discarded before it leaves the system. [Conditions](https://www.elastic.co/docs/reference/beats/auditbeat/defining-processors#conditions) can be combined with `and`, `or`, and `not`, and there are condition types for exact matches, regular expressions, numeric ranges, and IP networks.

How much you save depends on the processor. We can't easily measure the events we never collected, but we can estimate them. A noisy source, like [Metricbeat](https://www.elastic.co/docs/reference/beats/metricbeat), can create thousands of events per minute on a single host. Across every host in our environment, that’s a large number of events, and a single drop processor for it can save thousands of dollars per year in ingest and storage costs.

### Staged rollout: Start with one host of each type

We recommend a staged rollout. Before you deploy Auditbeat widely, deploy it to a single host of each type in your network. For us, that means one allocator, database server, web server, and so on. Review the logs from those hosts, and add drop processors to the config for the noise you find. Then, deploy to the rest.

Managing these filters is similar to managing [event filters](https://www.elastic.co/docs/solutions/security/manage-elastic-defend/event-filters) in Elastic Defend, which we described in [How Elastic Infosec Optimizes Defend for Cost and Performance](https://www.elastic.co/security-labs/blog/how-elastic-infosec-optimizes-defend). The same advice applies here. Start with the noise that’s common to every host of a type, because one filter there removes the most events.

### ES|QL queries to find your noisiest audit events

These three Elasticsearch Query Language (ES|QL) queries find the processes and network connections, as well as the file paths, that produce the most events in your Auditbeat data. We adapted them from our Elastic Defend cost optimization post.

Noisiest event types and processes:

Noisiest network connections:

Noisiest file paths:

### Drop processor examples for common noise sources

-   **Metricbeat shipping metrics to our cluster.** Metricbeat runs on the same systems and connects to our monitoring cluster on port 443 all day. This is the Metricbeat filter from the config section with one more condition: the destination. It only drops the event when everything matches: the executable is Metricbeat, the port is 443, and the destination is inside the IP range of our cluster. If Metricbeat ever connects somewhere else, we still get the event.
    

processors: - drop_event: when: and: - equals: event.module: "auditd" - equals: event.action: "connected-to" - equals: process.executable: "/usr/share/metricbeat/bin/metricbeat" - equals: destination.port: "443" - network: destination.ip: \["203.0.113.0/24"\]

-   **A database modifying its own data files.** An audit watch on a database's data directory shows you when anything other than the database touches those files, but the database itself writes there constantly. The PostgreSQL filter in the config section drops those auditd events when the database executable is the one writing. A different process touching the same files is still logged. The starter config has no watch on that directory, so the filter matches nothing until you add one:
    

audit_rules: | -w /var/lib/postgresql/ -p wa -k db_files

The filter only matches auditd events. For the file_integrity module, use the `exclude_files` setting of the module to exclude a path instead.

-   **Connections to localhost.** Services talking to themselves over the loopback interface are a large part of the network events on most servers.
    

\- drop_event: when: and: - equals: event.module: "auditd" - equals: event.action: "connected-to" - network: destination.ip: loopback

### Common mistakes when writing drop filters

There are a few details that are easy to get wrong when you write a drop filter:

-   **Quote the port number.** At the point where processors run, Auditbeat holds `destination.port` as a string. This is specific to that field. Other fields, such as `process.pid`, are numbers and take a value without quotes. A condition of `destination.port: 443` didn’t match any events, and `destination.port: "443"` did. The field is still a number once it’s indexed, so your queries don't change. Auditbeat doesn’t stop when you get this wrong. It keeps running and logs a warning for each event; the filter never drops anything.
    
-   **Check the module first.** `event.action` is a single value in auditd events and a list in file_integrity events. An `equals` condition logs a warning every time that it’s given a list. Putting `event.module: "auditd"` as the first condition avoids this.
    
-   **Order matters.** Processors run in the order that they’re listed, and processors on a module run before the global ones. We put the drop filters before the enrichment processors so that dropped events don't get enriched first.
    
-   **Dropping isn’t free.** The kernel still generates the event, and Auditbeat still processes it before the filter runs. On most systems, this isn't an issue, but on very high load systems, it could be. For the highest volume noise, it’s better to make the audit rule itself more selective so the event is never created.
    

Warning: Every drop filter is a blind spot. Match on as many fields as you can, and don't drop on the process name alone. An attacker can name their binary `metricbeat`, so match on the full path of the executable and, if possible, require the destination that the real Metricbeat connects to.

Pro tip: Put a comment above every `drop_event` that explains why it exists and links to the ticket or investigation. Six months from now, somebody will need to decide whether it’s still safe.

## A complete Auditbeat config example for Linux cloud servers

This config has everything described in this post: the audit rules, session metadata, file integrity monitoring, system module, drop filters, and enrichment processors. Replace the `CHANGE_ME` values, and update the IP range in the Metricbeat filter. Add the credential paths and drop filters that fit your environment.

\# auditbeat.yml: starter config for Linux cloud servers # Replace every CHANGE_ME value before you deploy. # Custom fields added to every event. Bump config.version with each # change so you can find systems that are running an old config. fields_under_root: true fields: team: "CHANGE_ME" config: version: "1.0.0" auditbeat.modules: # --------------------------------------------------------------- # auditd: process executions, network connections, file access # --------------------------------------------------------------- - module: auditd # Log a warning instead of failing when a watched path does not # exist on this system. Useful when one config is used everywhere. ignore_errors: true # Session metadata has to be attached to the auditd module. processors: - add_session_metadata: backend: "auto" audit_rules: | ## Process executions. All three rules are required for session metadata. -a always,exit -F arch=b64 -S execve,execveat -k exec -a always,exit -F arch=b64 -S exit_group -a always,exit -F arch=b64 -S setsid ## Outbound network connections. a2 is the address length: ## 16 = IPv4, 28 = IPv6. This skips local Unix sockets. ## Do not add "-F success=1" here. Non-blocking connects return ## EINPROGRESS and would be missed. -a always,exit -F arch=b64 -S connect -F a2=16 -k network_connect -a always,exit -F arch=b64 -S connect -F a2=28 -k network_connect ## Changes to users, groups, and sudo permissions. -w /etc/passwd -p wa -k identity -w /etc/group -p wa -k identity ## /etc/shadow also reports reads. The prebuilt rule alerts on them. -w /etc/shadow -p rwa -k identity -w /etc/sudoers -p wa -k identity -w /etc/sudoers.d/ -p wa -k identity ## Reads and changes of credential files. Audit watches do not ## support wildcards, so add one line for each path you care about. -w /root/.ssh/ -p rwa -k credential_access -w /root/.aws/ -p rwa -k credential_access -w /root/.kube/config -p rwa -k credential_access -w /root/.docker/config.json -p rwa -k credential_access -w /root/.config/gcloud/ -p rwa -k credential_access -w /etc/kubernetes/admin.conf -p rwa -k credential_access -w /var/lib/kubelet/kubeconfig -p rwa -k credential_access # --------------------------------------------------------------- # file_integrity: changes to critical files, with hashes # --------------------------------------------------------------- - module: file_integrity paths: - /bin - /usr/bin - /sbin - /usr/sbin - /usr/local/bin - /etc - /usr/lib/systemd/system - /var/spool/cron - /root/.ssh # /home is for systems where users log in. Every directory under a # recursive path gets its own watch, and every file is hashed at startup, # so remove it on hosts with large home directories. - /home recursive: true exclude_files: - '(?i)\\.sw\[nop\]$' - '~$' - '/\\.git($|/)' hash_types: \[sha256\] # Backend. fsnotify works on every host but does not report which # process changed the file. ebpf and kprobes do, and are in technical # preview. There is no automatic fallback: "auto" selects fsnotify, and # a backend the host cannot run turns file monitoring off. Set # AB_FIM_BACKEND on hosts that support one. backend: ${AB_FIM_BACKEND:fsnotify} # --------------------------------------------------------------- # system: an inventory of the host, its users, and its packages. # This module is in beta. Remove it if you do not need it. # --------------------------------------------------------------- - module: system datasets: - host - user - package # How often to check for changes. period: 1m # How often to send the full list of users and packages. state.period: 24h # Report password changes. Auditbeat reads /etc/shadow and keeps # a hash in its data directory, so protect that directory. user.detect_password_changes: true processors: # --------------------------------------------------------------- # Drop filters. These run first so that dropped events are never # enriched. Every filter has a comment that explains why it exists. # --------------------------------------------------------------- # Connections to localhost. The event.module check comes first because # event.action is a list in file_integrity events, and "equals" logs a # warning when it is given a list. - drop_event: when: and: - equals: event.module: "auditd" - equals: event.action: "connected-to" - network: destination.ip: loopback # Metricbeat shipping metrics to our cluster on 443. # Replace the range with the addresses of your own cluster. - drop_event: when: and: - equals: event.module: "auditd" - equals: event.action: "connected-to" - equals: process.executable: "/usr/share/metricbeat/bin/metricbeat" # Quote the port. Auditbeat holds it as a string at this stage. - equals: destination.port: "443" - network: destination.ip: \["203.0.113.0/24"\] # PostgreSQL writing to its own data files. Matches auditd events only, # and only once an audit rule watches that directory. - drop_event: when: and: - equals: event.module: "auditd" - regexp: process.executable: '^/usr/lib/postgresql/\[0-9\]+/bin/postgres$' - regexp: file.path: '^/var/lib/postgresql/' # --------------------------------------------------------------- # Enrichment # --------------------------------------------------------------- - add_host_metadata: ~ - add_cloud_metadata: ~ # Adds container.id to events from processes that run in a container. - add_process_metadata: match_pids: \["process.pid"\] include_fields: \["container.id"\] # Uncomment on Docker hosts. #- add_docker_metadata: ~ # Uncomment when Auditbeat runs as a Kubernetes DaemonSet. # NODE_NAME comes from the pod spec (spec.nodeName). #- add_kubernetes_metadata: # node: ${NODE_NAME} # default_indexers.enabled: false # default_matchers.enabled: false # indexers: # - container: # matchers: # - fields.lookup_fields: \["container.id"\] # ----------------------------------------------------------------- # Output. Swap this for output.logstash or an API key if that is how # your cluster authenticates agents. # ----------------------------------------------------------------- output.elasticsearch: hosts: \["https://CHANGE_ME:443"\] ssl.certificate_authorities: \["/etc/auditbeat/certs/ca.crt"\] ssl.certificate: "/etc/auditbeat/certs/auditbeat.crt" ssl.key: "/etc/auditbeat/certs/auditbeat.key"

The `connect` rules don't filter on `success=1`, which you’ll see in a lot of published audit rule sets. Most modern clients use nonblocking sockets, where `connect` returns `EINPROGRESS` and the kernel records the call as a failure, so that filter would hide most of your real outbound connections. The rules also only cover 64-bit system calls. If your systems allow 32-bit system calls, add matching `arch=b32` rules.

If you run this config in a DaemonSet, Auditbeat sees its own pod's files, not the node's, so a path like `/etc` in the file integrity module or in a file watch points inside the pod. Mount the host directories you want to watch into the pod read-only (for example, under `/hostfs`), and use those paths in the config. File integrity events then report paths with that prefix, so allow for it in your detection rules.

You can check the config before you deploy it:

auditbeat test config -c /etc/auditbeat/auditbeat.yml auditbeat show auditd-rules

## How to get started with Auditbeat on your own Linux servers

You don't need a full EDR on every cloud server to have good detection coverage. One binary and config file, along with a certificate, give us the process and file events that our Linux detection rules are built on, from more than two million containers a day and all of our CI/CD and infrastructure systems. The SRE teams deploy it with the tools they already use, and the drop processors keep the volume low enough that we can afford to run it everywhere.

If you want to try this in your own environment, start with the example config on one host of each type. Run the noise queries after a day, and add your first drop filters. Then, hand the three files to the team that manages your infrastructure. After that, write down which child processes each of your services should have, and alert on everything else. That detection found a zero day for us.

If you don't have a cluster to send the logs to, you can start a free trial of [Elastic Cloud](https://cloud.elastic.co/registration).
