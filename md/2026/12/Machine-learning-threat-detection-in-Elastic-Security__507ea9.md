---
title: Machine learning threat detection in Elastic Security
source: https://www.elastic.co/security-labs/blog/machine-learning-threat-detection
source_host: www.elastic.co
clip_date: 2026-12-09T02:18:36+08:00
trace_id: 3fb2dec6-def3-45fe-99ef-415b21b7b338
content_hash: 0a8faf148ee37436ccac13a8505fdede472df5c63a382cc9e4c424d274bb957d
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 18
  succeeded: 18
  failed_urls: []
notion_page_id: 43075244-d011-812e-9f68-dea04575ea44
ioc: null
---

Elastic Security has seven prebuilt machine learning (ML) integrations, wired to 60 detection rules that are mapped to [MITRE ATT&CK](https://attack.mitre.org/). Prebuilt anomaly detection jobs run alongside them. The jobs learn what normal looks like for each user and host in your environment and then flag the deviations. Supervised classifiers take a different route, scoring each event as malicious or benign. You can enable the jobs from the Elastic Security app or install an entire integration with one `/security-ml-integrations` command in [Claude Code](https://code.claude.com/) or [Cursor](https://cursor.com/). Neither path asks you for training data.

In this blog post, we cover what ships and how to read the results in Anomaly Explorer and Discover. And we look at how to tune the jobs and rules when your environment disagrees with the baseline.

## Key takeaways

By the end of this post, you’ll have a better understanding of:

-   The ML-based security detections available in Elastic Security.
    
-   How to configure and enable ML detections in your environment.
    
-   How anomaly detection jobs and supervised models are used to identify potentially malicious or unusual activity.
    
-   How ML detections work together with detection rules.
    
-   How to tune ML detections for your specific environment.
    

## Machine learning in Elastic Security

Elasticsearch provides a variety of ML capabilities that can be used to build security detections. The two main types of ML models currently used in Elastic Security detections are [anomaly detection models](https://www.elastic.co/docs/explore-analyze/machine-learning/anomaly-detection) and [supervised models](https://www.elastic.co/docs/explore-analyze/machine-learning/data-frame-analytics/ml-dfa-overview), such as classifiers and regression models. While *anomaly detection* identifies deviations from learned behavioral patterns, *supervised models* use labeled training data to recognize specific types of activity. Let's look at how each approach works.

### How anomaly detection models work

Anomaly detection uses unsupervised ML to establish a baseline of normal behavior from historical data and to identify activity that deviates from that baseline. Unlike traditional detection rules that rely on predefined conditions or static thresholds, anomaly detection models learn what’s typical for an environment and flag unusual patterns.

Elastic provides a variety of [anomaly detection functions](https://www.elastic.co/docs/explore-analyze/machine-learning/anomaly-detection/ml-functions), each designed to identify different types of unusual behavior. Some commonly used functions in security detections include:

-   **`high_count`****:** Detects unusually high event counts within a given time period, such as a sudden increase in failed authentication attempts that may indicate a brute-force attack.
    

-   **`high_sum`****:** Detects unusually high aggregate numeric values, like an unexpected increase in outbound `network.bytes` that may indicate potential data exfiltration.
    
-   **`rare`****:** Identifies values or events that occur infrequently, such as a user executing a process rarely observed in the environment.
    
-   **`high_info_content`****:** Detects unusually high information content in string fields, like unexpected or highly variable command line arguments.
    

Anomaly detection jobs can also use partitioning to establish separate behavioral baselines for entities like users or hosts. For example, an IT administrator may routinely access multiple servers, while a human resources (HR) employee typically interacts with a smaller set of systems. By partitioning on `user.name`, each user's activity is evaluated against their own historical baseline rather than a shared baseline.

*Population analysis* identifies entities behaving differently from their peers. For example, a host transferring significantly more outbound data than other hosts may be identified as anomalous, even if its activity doesn’t represent a significant deviation from its own historical behavior.

Partitioning and population analysis can be combined to compare entities within separate populations. For example, partitioning by `host.os.type` and using `host.name` as the population field allows hosts to be compared against other hosts running the same operating system.

The following detector configuration illustrates all three approaches (partitioning, population analysis, and a combination of the two):

{ "detectors": \[ { "function": "high_count", "partition_field_name": "user.name" }, { "function": "high_sum", "field_name": "source.bytes", "over_field_name": "host.name" }, { "function": "high_sum", "field_name": "source.bytes", "over_field_name": "host.name", "partition_field_name": "host.os.type" } \] }

Here, `partition_field_name` establishes individual behavioral baselines, while `over_field_name` compares entities against their peers. Combining both enables population analysis within separate partitions, allowing hosts to be compared against others running the same operating system. The traffic examples assume that `source.bytes` represents outbound traffic in the analyzed dataset.

### How supervised models work

Elastic supports supervised ML models that can be trained directly on the Elastic Stack, as well as pretrained models that can be imported using the Python package [Eland](https://www.elastic.co/docs/reference/elasticsearch/clients/eland).

So far, for security detections, we’ve primarily shipped classification models. These models are trained on labeled datasets using tree-based algorithms and are designed to classify incoming events into categories, such as malicious or benign.

For pretrained models, we use an ingest pipeline to identify the events that the model was trained to analyze and to extract the required features from each event. For example, a model trained on Windows process events can first filter for `host.os.type: windows` and `event.category: process`. The pipeline then extracts relevant features from the process event, such as `process.name`, `process.parent.*`, and `process.command_line`, and passes them to the pretrained model for inference.

In our security use cases, the model generates a prediction of whether the event is malicious (1) or benign (0), along with a prediction probability. This allows the model to evaluate incoming events in real time and to provide a security signal that can be used as part of a detection.

To learn more about supervised models and inference in Elasticsearch, refer to:

-   [Cooking up machine learning models: A deep dive into the supervised learning pipeline](https://www.elastic.co/blog/machine-learning-models-supervised-learning-pipeline)
    
-   [Accessing machine learning models in Elastic](https://www.elastic.co/search-labs/blog/elastic-machine-learning-models)
    

## What ML detections does Elastic Security offer?

The ML detections available in Elastic Security are delivered primarily through prebuilt ML jobs and Security ML integration packages. The main difference between prebuilt ML jobs and Security ML integrations is the scope and level of customization they provide.

### Prebuilt ML jobs

[Prebuilt ML jobs](https://www.elastic.co/docs/reference/machine-learning/ootb-ml-jobs-siem) are designed to identify general behavioral anomalies across a range of security data sources, including Windows and Linux events, authentication logs, network telemetry, and cloud service logs. These jobs use anomaly detection to identify patterns, like unusual authentication activity or rare process executions, as well as abnormal network behavior. You can find examples of the available prebuilt jobs in the [Elastic documentation](https://www.elastic.co/docs/reference/machine-learning/ootb-ml-jobs-siem).

### Security ML integrations

[Security ML integrations](https://www.elastic.co/docs/reference/machine-learning/ootb-ml-jobs-siem#security-integrations-jobs), on the other hand, are designed around specific security use cases. They combine ML jobs or pretrained models with additional assets, such as ingest pipelines and transforms, to preprocess security telemetry and to extract features required for detection. They allow us to build more targeted detections while handling the data preparation required for the individual use case.

As of [Elastic Security 9.6](https://www.elastic.co/security-labs/blog/elastic-security-9-6-release-highlights), we have six Security ML integrations available in general availability (GA) and one in technical preview:

**Integration**

**Status**

**Mechanism**

[Data Exfiltration Detection (DED)](https://www.elastic.co/docs/reference/integrations/ded)

GA

Anomaly detection jobs

[Lateral Movement Detection](https://www.elastic.co/docs/reference/integrations/lmd)

GA

Anomaly detection jobs

[Privileged Access Detection](https://www.elastic.co/docs/reference/integrations/pad)

GA

Anomaly detection jobs

[Living off the Land Attack Detection](https://www.elastic.co/docs/reference/integrations/problemchild)

GA

Supervised classifier plus anomaly detection on model output

[Domain Generation Algorithm Detection](https://www.elastic.co/docs/reference/integrations/dga)

GA

Supervised classifier plus anomaly detection on model output

[Network Beaconing Identification](https://www.elastic.co/docs/reference/integrations/beaconing)

GA

Elasticsearch transform plus query-based rules

[Security for AI](https://www.elastic.co/docs/reference/integrations/security_ai)

Technical preview

Supervised classifier plus anomaly detection on model output

## How do ML models work with detection rules?

*Static detection rules* identify known attack patterns, while *ML detections* complement them by identifying anomalous behavior and patterns learned from telemetry, providing additional signals for threat detection and investigation.

ML jobs and integrations work together with [Elastic Security detection rules](https://www.elastic.co/docs/solutions/security/detect-and-alert) to turn ML results into actionable security alerts. The detection rules consume anomaly detection results or supervised model predictions and generate alerts when the results meet a defined threshold.

For anomaly detection models, we use [detection rules of `type machine_learning`](https://www.elastic.co/docs/solutions/security/detect-and-alert/machine-learning). These rules evaluate the anomaly score produced by the ML job and generate an alert when it reaches or exceeds the configured threshold. For example, a rule with a threshold of 70 generates an alert for anomaly scores greater than or equal to 70. For supervised models, we use query-based detection rules. These rules evaluate the model's prediction and typically generate an alert when an event is classified as malicious with a high prediction confidence.

The following figure summarizes the overall detection workflow:

![Elastic Security detection workflow: anomaly detection jobs and supervised models feeding machine learning rules](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ff15137a7d89a733.png)

### MITRE ATT&CK and ATLAS coverage by integration

The following table summarizes the MITRE ATT&CK and [MITRE Adversarial Threat Landscape for Artificial-Intelligence Systems (ATLAS)](https://atlas.mitre.org/) tactics and techniques that the prebuilt detection rules for each Security ML integration map to:

**Security ML integration**

**Rules**

**ATT&CK / ATLAS tactics**

**Key techniques**

Data Exfiltration Detection (DED)

7

-   Exfiltration (TA0010)
    
-   Command and Control (TA0011)
    

-   Exfiltration Over C2 Channel (T1041)
    
-   Exfiltration Over Physical Medium (T1052)
    
-   Exfiltration Over Other Network Medium (T1011)
    
-   Non-Standard Port (T1571)
    

Lateral Movement Detection

11

-   Lateral Movement (TA0008)
    
-   Collection (TA0009)
    

-   Exploitation of Remote Services (T1210)
    
-   Remote Services (T1021)
    
-   Lateral Tool Transfer (T1570)
    
-   Data from Network Shared Drive (T1039)
    

Privileged Access Detection

21

-   Privilege Escalation (TA0004)
    
-   Persistence (TA0003)
    
-   Initial Access (TA0001)
    
-   Defense Evasion (TA0005)
    
-   Discovery (TA0007)
    

-   Valid Accounts (T1078)
    
-   Exploitation for Privilege Escalation (T1068)
    
-   Account Manipulation (T1098)
    
-   Abuse Elevation Control Mechanism (T1548)
    
-   Four others, each in a single rule
    

Living off the Land Attack Detection

7

-   Defense Evasion (TA0005)
    

-   Masquerading (T1036)
    
-   System Binary Proxy Execution (T1218)
    

Domain Generation Algorithm Detection

4

-   Command and Control (TA0011)
    

-   Application Layer Protocol (T1071)
    
-   Dynamic Resolution (T1568)
    

Network Beaconing Identification

2

-   Command and Control (TA0011)
    

-   Application Layer Protocol (T1071)
    
-   Web Service (T1102)
    

Security for AI

8

-   Credential Access (TA0006)
    
-   Defense Evasion (TA0005)
    
-   Execution (AML.TA0005)
    
-   Defense Evasion (AML.TA0007)
    
-   Exfiltration (AML.TA0010)
    
-   Impact (AML.TA0011)
    
-   Credential Access (AML.TA0013)
    

-   Brute Force (T1110)
    
-   Unsecured Credentials (T1552)
    
-   Obfuscated Files or Information (T1027)
    
-   AI Agent Tool Invocation (AML.T0053)
    
-   Large language model (LLM) Jailbreak (AML.T0054)
    
-   LLM Data Leakage (AML.T0057)
    
-   Cost Harvesting (AML.T0034)
    
-   LLM Prompt Injection (AML.T0051)
    
-   Unsecured Credentials (AML.T0055)
    
-   LLM Prompt Obfuscation (AML.T0068)
    

The MITRE mappings in the table above show the behaviors that each detection is designed to surface, not complete coverage of a technique. They come from the prebuilt rules in the [elastic/detection-rules repository](https://github.com/elastic/detection-rules/tree/main/rules/integrations) (rule counts and mappings as of October 2026) and can change over time, so refer to the rules themselves for the current mappings.

## Installing ML detections in Elastic Security

Elastic Security ML detections need a Platinum or Enterprise subscription and ML nodes. Enable the prebuilt anomaly detection jobs straight from the Security app, and install the Security ML integrations separately.

### Enabling prebuilt anomaly detection jobs

In the Security app, navigate to **Security** → **Detection rules (SIEM)**. Open the dropdown next to **Settings**, and select **ML job settings**:

![Elastic Security Detection rules (SIEM) page with the Settings menu open and ML job settings highlighted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/33e603853cddb008.png)

From the **ML job settings** page, locate the prebuilt ML job that you want to run and enable it using the toggle:

![ML job settings flyout in Elastic Security showing prebuilt anomaly detection jobs with Run job toggles](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ad0740dfb9063309.png)

Once the job is running, you can enable its corresponding detection rule. Alternatively, you can filter the detection rules using the `Rule Type: ML` tag and select the rule you want to enable:

![Elastic Security detection rules filtered by the Rule Type: ML tag to show machine learning detection rules](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/878520073163cab1.png)

From the rule details, you can also start the underlying ML job using the **Machine Learning job** toggle:

![Unusual Windows Username ML detection rule in Elastic Security with anomaly score threshold 50 and job toggle](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c822ab858a1f82fd.png)

Note: ML jobs included in Security ML integration packages must be installed separately through the Machine Learning app before their associated detection rules can be enabled. These jobs are created as part of the package's ML module setup, so they don't exist until the module is installed and configured.

### Installing Security ML integrations with an agent skill

Previously, installing Security ML integrations required manually configuring multiple assets, including ML jobs, transforms, ingest pipelines, and detection rules. Depending on the integration, this could involve more than 10 steps. With the new [security-ml-integrations](https://github.com/elastic/agent-skills/tree/main/skills/security/ml-integrations) agent skill, much of this process can now be automated, making installation faster and easier.

The skill works with compatible agent runtimes, such as Claude Code and Cursor. To get started, follow the installation instructions in the `security-ml-integrations` skill [README](https://github.com/elastic/agent-skills/blob/main/skills/security/ml-integrations/references/README.md). Once configured, invoke `/security-ml-integrations` in your agent interface and select the Security ML integration that you want to install:

![Claude Code running the security-ml-integrations skill to pick an Elastic Security ML package to install](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cebb08172276791a.png)

The agent first checks the prerequisites, including whether the [Elastic CLI](https://www.elastic.co/docs/reference/elastic-cli/cli/quickstart) is installed and configured and whether the required environment variables are set. If anything is missing, it provides instructions to complete the setup. The agent then gathers the necessary information and generates an installation plan. Upon confirmation, it proceeds with installing and configuring the assets required by the selected integration:

![Agent install plan for the Elastic Security DGA machine learning integration with preflight checks and steps](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f0e8e5a6f31333d.png)

You can also customize which installation steps the agent executes. For example, in the screenshot above, I instructed the agent to complete all four planned steps. You could also ask it to execute only the first two steps or select specific steps based on your requirements:

![Agent summary confirming the DGA ML job, datafeed and four Elastic Security detection rules are installed](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cf5c76fff86eedca.png)

### Installing Security ML integrations manually

If you prefer not to use an agent skill, you can still install Security ML integrations manually. The installation steps are available in the **Overview** section of each integration in the Elastic UI, as well as in the integration's official documentation:

![Data Exfiltration Detection integration Overview page in Kibana with manual installation steps and assets](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/749ec466193205c9.png)

## Reading ML detection results

Once the ML jobs or models and their corresponding detection rules are enabled, you can investigate the results through the Machine Learning app and Elastic Security alerts.

### Investigating anomaly detection results

For anomaly detection jobs, the Machine Learning app provides visibility into detected anomalies and their severity scores, as well as the entities contributing to them. Navigate to **Machine Learning** → **Anomaly Detection** → **Manage jobs**:

![Anomaly Detection Jobs page in the Kibana Machine Learning app listing prebuilt Elastic Security ML jobs](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6f66fae80afd8bc9.png)

Locate the job that you want to investigate, and select the option to open it in **Anomaly Explorer**:

![Elastic Security data exfiltration ML jobs with the option to open a job in Anomaly Explorer](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2ddda9aa1e415bde.png)

An Anomaly Explorerwindow opens, with anomaly timeline analysis and anomalies identified by the ML job:

![Anomaly Explorer showing data exfiltration anomalies, scores and source.bytes influencers in Elastic Security](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c66b38965c83b97e.png)

Anomaly Explorer provides a timeline of detected anomalies, along with their severity scores and influencers. *Influencers* are fields or entities that contribute to the anomalies identified by the job. For example, the `ded_high_sent_bytes_destination_port_ea` job identifies unusual outbound data transfer volumes associated with destination ports. Anomaly Explorer displays these anomalies and their associated influencers, helping analysts understand which entities contributed to the unusual activity:

![Expanded anomaly in Anomaly Explorer with score 95, high\_sum function and the influencers behind it](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44fa1cea5e9696f6.png)

You can expand an anomaly to inspect its details, including the detector results and contributing influencers. To investigate the underlying events, open the **Actions** menu for the anomaly and select **View in Discover**:

![Anomaly Explorer Actions menu with View in Discover selected to inspect the events behind the anomaly](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e423aca54bae2953.png)

When an anomaly meets the threshold configured in its corresponding ML detection rule, Elastic Security generates an alert. For example, a Data Exfiltration Detection (DED) rule configured with an anomaly score threshold of 75 generates alerts for qualifying anomalies with scores of 75 or higher. You can investigate these alerts in the Security app, where you can examine the anomaly score and job details, as well as influencer field names and values, to understand what triggered the detection.

### Investigating supervised model predictions

For supervised models, inference results are written directly to the event documents in Elasticsearch.

For example, the [Living off the Land Detection integration](https://www.elastic.co/docs/reference/integrations/problemchild) uses the ProblemChild model to classify Windows process events and enriches them with fields such as `problemchild.prediction` and `problemchild.prediction_probability`. You can inspect these fields in Discover to understand the model's classification and associated prediction probability:

![Discover showing problemchild.prediction and prediction\_probability from the Elastic Security ML model](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ad7768a78a76c210.png)

Similar to anomaly detection, supervised model predictions can be used by detection rules to generate security alerts. You can investigate these alerts in the Security app and examine the original event fields alongside the model predictions to understand why the event was flagged:

![Elastic Security alert from a supervised model showing problemchild prediction 1 and probability 0.99](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ba4355f73c1de118.png)

## Tuning ML detections to reduce false positives

ML detections are designed to work across a wide range of environments, but behavioral patterns can vary significantly between organizations. Activity that appears unusual or suspicious in one environment may be entirely legitimate in another, potentially resulting in false positives. To reduce noise and improve detection quality, ML detections can be tuned at two levels: the ML job or data processing level and the detection rule level.

### Tuning anomaly detection jobs

For anomaly detection jobs, one approach is to modify the job's datafeed query to exclude known benign activity from analysis. For example, if a DED job repeatedly identifies legitimate outbound traffic to a specific `destination.ip` as anomalous, you can update the datafeed query to exclude that destination.

To modify an ML job's datafeed, navigate to **Machine Learning** → **Anomaly Detection** → **Manage jobs**. Locate the job, and select **Edit job**:

![Anomaly Detection Jobs list in Kibana with the Edit job option open for a data exfiltration ML job](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bcc2b163ee30d685.png)

Select the **Datafeed** section, and update the query with the appropriate filters. Then, save your changes. In Kibana, you cannot edit a running datafeed's query directly; the datafeed must be stopped before **Edit job** → **Datafeed** allows query changes and then restarted after saving:

![Editing the datafeed query of an Elastic Security data exfiltration anomaly detection job in Kibana](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d7f0dc3f429ed2b7.png)

Keep in mind that excluding events at the datafeed level prevents them from being analyzed by the ML job, which can affect the model's learned baseline and future anomaly results.

### Tuning detection rules

Alternatively, you can tune the corresponding detection rule by adding exceptions for known benign activity. Since ML detection rules generate alerts from anomaly records rather than source events, exception fields must be available in the anomaly results to be used for matching. These typically include fields configured as detector `partition`, `by`, or `over` fields, as well as configured `influencers`.

For example, you can add an exception for a known benign `process.name` or `destination.ip` if that field is present in the anomaly result. This helps reduce alert noise while allowing the underlying ML job to continue analyzing the activity. Rule-level exceptions are particularly useful for pretrained supervised models that cannot be directly tuned, provided the fields needed for exception matching are available in the resulting alerts.

For query-based detection rules, commonly used with pretrained supervised models, you can adjust the rule query or configure exception lists to filter known benign activity. While tuning at the ML job level changes which data the model analyzes, detection rule-level tuning controls which results generate security alerts without affecting the underlying ML analysis. For more details on tuning detection rules and managing exceptions, refer to the following documentation:

-   [Tune detection rules](https://www.elastic.co/docs/solutions/security/detect-and-alert/tune-detection-rules)
    
-   [Manage detection rules](https://www.elastic.co/docs/solutions/security/detect-and-alert/manage-detection-rules)
    
-   [Add and manage exceptions](https://www.elastic.co/docs/solutions/security/detect-and-alert/add-manage-exceptions)
    

## When to use ML detections alongside detection rules

ML detections complement traditional detection rules by identifying unusual behavior and potentially malicious activity that may otherwise go unnoticed. With prebuilt anomaly detection jobs and Security ML integrations, Elastic Security makes it easier to incorporate ML-powered detections without building models from scratch.

By understanding how these detections work and investigating their results, as well as tuning them for your environment, you can reduce false positives and improve detection quality. You can also get more value from ML-powered security detections.

## About Elastic Security Labs

Elastic Security Labs is the threat intelligence branch of Elastic Security dedicated to creating positive change in the threat landscape. Elastic Security Labs provides publicly available research on emerging threats, with an analysis of strategic, operational, and tactical adversary objectives, and then integrates that research with the built-in detection and response capabilities of Elastic Security.

Follow [Elastic Security Labs on X](https://twitter.com/elasticseclabs?ref_src=twsrc%5Egoogle%7Ctwcamp%5Eserp%7Ctwgr%5Eauthor), and check out our research at [Elastic Security Labs](https://www.elastic.co/security-labs/).
