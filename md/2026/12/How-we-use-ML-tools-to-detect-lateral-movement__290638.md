---
title: How we use ML tools to detect lateral movement
source: https://securelist.com/ml-algorithm-for-detecting-lateral-movement/122219/
source_host: securelist.com
clip_date: 2026-12-11T20:35:38+08:00
trace_id: 93ed7850-af5c-4a9d-bf39-645b95e2844d
content_hash: f131c6b06ec94cc3347e2d92cb8f09ba2fbb51a6b5ab130d58c16fdd1d52771e
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 43375244-d011-81a1-9c2e-e244fad1c688
ioc: null
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0aea0e954926cbf6.jpg)

## Introduction

Lateral movement is a MITRE ATT&CK tactic ([TA0008](https://attack.mitre.org/tactics/TA0008/)) where attackers move between compromised systems within the same network. At this stage, the attackers already have a valid compromised account, which they use to access other, potentially more interesting hosts in the victim’s infrastructure. To stay hidden, attackers may rely on legitimate tools for lateral movement, such as RDP, SMB, WinRM, or WMI. Administrators, service accounts, and regular users all use these same tools, so telling a malicious logon apart from a legitimate one is a difficult detection problem.

That is why we decided to develop our own ML-based approach to detecting lateral movement. Our SOC and Data Science teams ran this experiment together, working side by side at every stage of the research. In this post, we share our experience building the ML model, what worked and what did not, and the final solution we arrived at and integrated into our analysts’ workflows.

## First steps: naive algorithm

An MDR service covers many different infrastructures, each with its own approaches to IT administration. This makes it hard to create correlation rules for detecting lateral movement. What makes this tactic distinctive is a large number of logon events across many hosts, over either a long or a short period of time. In this situation, simple, non-tailored correlation rules would generate a huge number of alerts, so we decided to develop an approach that looks for anomalies in logon events.

We started with two ML hypotheses:

1.  New IP addresses: out of all the IP addresses a user logs on from, we track new ones that the user has not logged on from before.
2.  New hosts: out of all the hosts a user logs on to, we track new ones that the user has not logged on to before.

We searched Windows events with IDs 4624 (successful logon) and 4625 (failed logon). From these events, we selected only network logons, that is, events with a LogonType value of 3 or 10.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/be271b4c31360278.png) ![Sample Windows events with IDs 4624 and 4625](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e5142201d10f14d.png) ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/be271b4c31360278.png) ![Sample Windows events with IDs 4624 and 4625](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e5142201d10f14d.png)

*Sample Windows events with IDs 4624 and 4625*

Key fields for detection:

-   Name of the computer being logged on to (Computer)
-   Username (TargetUserName)
-   Unique user identifier (TargetUserSid)
-   IP address (IpAddress)
-   Logon type (LogonType)
-   Name of the host the logon comes from (WorkstationName)

### Detection algorithm

We decided to start simple and split events into three types, depending on whether the IP address and the target host were new:

-   The user logs on to an unknown host from a known IP address.
-   The user logs on to a known host from an unknown IP address.
-   Both the source IP address and the target host are unknown.

These events can be reduced to two types of anomalies: “known account + unknown host” and “unknown IP address + known account”. Events where both parameters were unknown fell into both categories but were not duplicated, since we looked at the statistics for each account separately. Once we had collected statistics on the anomalies, we began analyzing them. We started with a naive approach: treat any event with previously unseen parameters as suspicious. We ran into difficulties right away: our telemetry records about 60 million successful logons per day from more than 2 million accounts, and we need to track all of them and regularly process them in real time. Examining and analyzing each logon event individually would take a huge amount of resources, and we would not be able to keep up with this volume of events.

Clearly, handling such a large data stream requires optimizing how the data is collected. Aggregation helped here: it let us group events instead of examining each one separately. We can build aggregates:

1.  By time. This grouping lets us fine-tune the detection granularity and decide how to collect historical statistics and select anomalies.
2.  By user. Note that an account can be defined in different ways. We will discuss this in more detail later.
3.  By IP address and the host being logged on to.

We chose these three types of aggregates because they were convenient for filtering in this particular study, but it’s worth noting that the system allows other fields to be added. For example, if you add the relevant fields to the aggregate, you can filter the collected data by source host name (WorkstationName), country, or logon success.

### Finding anomalies

Aggregates helped us optimize data collection, and we began collecting a history of the IP addresses and target hosts for a specific account over a set period. In our experiment, a history of several months worked well. Then, every few minutes throughout the day, we checked these values for novelty: we queried the event store, built an aggregate of the hosts logged on to during those minutes, and checked whether each host was known for that account. If it was, no suspicious behavior was recorded. If it was a new host, it was flagged as an anomaly. We collected history and ran checks in the same way to detect logons from anomalous IP addresses. As expected, this still-naive approach produced a huge number of anomalies.

This approach detected about 187,000 anomalies over the eight days of the experiment, so we decided to try optimizing the detection logic. We started adding various filters. For example, excluding domain controllers cut false positives by a third – the algorithm now flagged 121,000 anomalies on the same sample. We tried to identify VPN subnets, which turned out to be a non-trivial task in itself. However, excluding the cases where we could identify them through known networks had little effect on the total number of alerts. We also excluded accounts with a short history from the sample, which left us with 104,000 anomalies. Recalculating the anomaly threshold proved to be the most effective method. When we set the threshold to three or more new IP addresses or hosts per day, we got fewer than a hundred anomalies over eight days. That is a reasonable number of alerts that won’t overwhelm analysts.

However, there were still few true positive anomalies at this stage, so we kept researching. We realized we had hit the limits of the algorithm and decided to use an ML model. We chose Isolation Forest, a machine learning algorithm for anomaly detection. Note that the training data for our algorithm had labeling limitations, so we tried several experimental approaches. In the end, we settled on [unsupervised learning](https://en.wikipedia.org/wiki/Unsupervised_learning).

We used one day of account activity as a single observation point. This meant each account could have up to 30 observation points per month, and we looked for anomalies among these points across many users. We tried expanding the feature set, for example, by adding filtering by the number of successful and failed logons. We also introduced the standard score (z-score) method. Instead of looking at the absolute values of features, we looked at how they deviated from the account’s statistics: how typical the current observation (the number of successful or failed logons per day) was for a specific user.

We added various combinations of features, but not all of them improved detection accuracy. For example, the algorithm produced false correlations for failed logons, which led to overdetection. The model flagged not only malicious activity, but also administrator activity or the results of misconfigurations, such as service accounts with passwords that hadn’t been updated. We concluded that making ML algorithms more complex was not a one-size-fits-all solution. We do expect algorithms with more parameters to perform better, but in practice, this approach can hurt both data interpretability and model performance.

## Current version: optimizing hypotheses

To get the best results, we decided to combine the strengths of several approaches: the naive algorithm and the ML hypotheses we came up with later. We still collect the history of a specific account over the available time interval, for example, all hosts it logged on to over several months. Then we separately collect another statistic: the daily number of new hosts for that account (hosts that don’t appear in the collected history). Note that the resulting time series are very sparse because regular users rarely log on to new hosts. What we got were clear, stationary series of zeros with occasional spikes.

[![Logons to new hosts for a single account](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1006f8fa5a12ea4e.png "ml-algorithm-for-detecting3")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08185840/ml-algorithm-for-detecting3.png)

Logons to new hosts for a single account

The example above shows that the sample for this user in May contained a new host only twice. The rest of the time, the user logged on to hosts already in their history.

So, we first collect the account’s history, then build the time series day by day and calculate various statistical metrics from it that we can use to detect anomalies, such as the z-score mentioned earlier. This is the version of the algorithm we use now.

We use a Redis key-value database, with two stores: one for logon history and one for daily statistics. Each account is stored in both to keep our system fast.

[![Service architecture](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ab53a09f4c5c7fbb.png "ml-algorithm-for-detecting4")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08185918/ml-algorithm-for-detecting4.png)

Service architecture

Let’s look at how our algorithm works. It queries telemetry data, gets an aggregated view of new logon events, and checks them against the database. When the detector receives a new value that we haven’t seen before, the daily statistics aggregate counter is incremented, and the value in the history database is updated.

The algorithm then checks the counters and calculates the z-score. If the score is anomalous, the model creates an alert in the IRP (Incident Response Platform) for analysts to investigate. However, integration with the IRP did not happen right away. We’ll explain this in more detail later.

When you use this model, keep in mind a few specifics that we ran into during our work:

-   Sparse data. Many time series consist of zeros, which makes it impossible to calculate the z-score. In these cases, you need a different way to detect anomalies. For example, you can take the ratio to the mean and apply Laplace smoothing – this gives us the relscore.  
      
    RelScore \= X + 1 X ¯ + 1  
    To do this, we assume that we’ve already seen at least one new host value for each account per day, so we can detect deviations for every account.
-   If large outliers have previously made it into the statistics, deviations that we’d want to flag as anomalies may go unregistered, leading to an inflated calculated score. Outliers should be excluded from the score calculation, with the interquartile range (IQR) serving as the acceptable range.
-   Underestimated scores. If the new value under evaluation is included in the statistics for the current day, it’ll skew the sample. Compare:  
    \[1, 0, 0, 2, …, 1, 2, 651\] → **3.74**  
    \[1, 0, 0, 2, …, 1, 2\]+651 → **845.7**  
    As a result, potential anomalies may be missed, so we don’t include the new value in the day being tested.

-   Cumulative counter. Because we aggregate events over time and compare them with values for a fixed time window, we may miss sparse anomalies and attacks that produce only a few deviations over a long period. You can solve this by configuring the aggregation period for a cumulative counter. For example, we can look for anomalies over a week instead of a day, but still check new values every hour.

In general terms, our model now works like this: it looks for deviations in a user’s behavior compared to their historical behavior, specifically in how they log on to hosts. If a user starts frequently logging on to an unusually large number of hosts, which is atypical for that account, this behavior is flagged as an anomaly.

The time series storage lets us flexibly configure data collection and anomaly search parameters, and use the statistics in different ways depending on detection needs. Because our model can be customized, it also helps reduce the workload on analysts: for example, you can configure it to send only one alert per account per time interval.

### Model in the field

Let’s look at how the Data Science team delivered the model’s results to the SOC.

[![First version of anomaly output data (screenshot in Russian)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/255960024e864d21.png "ml-algorithm-for-detecting5")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08190400/ml-algorithm-for-detecting5.png)

First version of anomaly output data (screenshot in Russian)

At first, we received data on suspicious deviations in IP addresses and hosts as an XLSX spreadsheet and analyzed the results manually, checking the telemetry to see whether there was a real anomaly. This approach made sense in the early stages of the experiment: if the results of the initial, naive algorithm had gone straight to the IRP, we would’ve been flooded with anomalies. However, this format did not provide convenient links to events or summary information, so we kept improving the model. We improved the way anomalies were presented and started sending the model’s output directly to the IRP.

[![Report on detected anomalies in IRP](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0429a8b7ac8e4dfd.png "ml-algorithm-for-detecting6")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08190434/ml-algorithm-for-detecting6.png)

Report on detected anomalies in IRP

Now we get links to the relevant events right away: all of the user’s logons in the past 24 hours, anomalous logons, account activity, and so on. The report also contains historical and new IP addresses and hosts, along with their counts. This made the analysts’ work much easier and sped up collecting and sending feedback to the Data Science team.

After moving the model’s output to the IRP, we made several more changes to the detection algorithm:

1.  We stopped identifying accounts by username (TargetUserName) altogether and switched to the unique user identifier (TargetUserSid). The reason is that large infrastructures can have identical usernames, for example, for local accounts or in trusted domains. These names caused collisions: false anomalies that triggered alerts and got in the way of finding suspicious events. We encountered collisions caused by overlapping parts of usernames. For example, when an anomaly was detected for `user`, the statistics also included irrelevant results for `user.1`, `user.2`, and so on. That’s why we switched to the unique identifier, which gives complete accuracy both when generating anomalies and when searching for events.
2.  After switching to the unique user identifier, we stopped collecting failed logon events (4625), since they don’t always contain the TargetUserSid field. In addition, if these events are collected, the algorithm will also trigger on brute-force attacks such as password spraying. So we focused on successful logon events (4624): if an anomaly is confirmed, they show that the account is valid and is being used illegitimately.
3.  We also started collecting Kerberos events 4768 and 4769 (TGT and TGS ticket requests), since they provide more context on IP addresses. Note, however, that Kerberos events and successful logon events must be normalized to the same fields for the detection algorithm to work correctly.
4.  We had to drop IP anomalies, that is, stop collecting logon events from previously unseen IP addresses. The idea seems logical: if a user logs on from a new IP address, it should be flagged as an anomaly. However, this approach only works well in infrastructures with static addresses. In practice, we ran into a huge number of false positives: VPN and DHCP subnets used in various infrastructures, jump hosts, proxy and mail servers, and so on. Every logon to such a server produces a new IP address, and the model flags a false anomaly.

[![Example of an IP anomaly false positive](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/179555abc8827d7b.png "ml-algorithm-for-detecting7")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08190541/ml-algorithm-for-detecting7.png)

Example of an IP anomaly false positive

The screenshot shows that the value history for the account in question contained 145 previously used IP addresses. The algorithm detected nine new ones, all in the same subnet. Our investigation showed that the infrastructure used a VPN subnet and all these addresses belonged to a single host – a typical false positive.

Let’s look at the algorithm’s alert statistics after the move to the IRP.

|     |     |     |     |
| --- | --- | --- | --- |
|     | Before fixes |     | After fixes |
| IP anomalies | Anomalies by name of computer being logged on to (Computer) |
| Total alerts | 829 | 1099 | 878 |
| False positives | 821 | 1068 | 836 |
| True positives | 8   | 31  | 42  |
| Success rate | 0.9% | 2.8% | 4.8% |

Only 0.9% of IP anomaly alerts were true positives. In addition, when the algorithm detected IP anomalies in an account’s activity, it often flagged computer name anomalies for the same account as well. Computer name anomalies had a 2.8% success rate, and after we optimized the algorithm, the share of true positives rose to about 5%. The improvements paid off: there were fewer duplicate alerts and false positives, and the new alerts did a better job of identifying deviations in account behavior.

As a result, we ended up with a detection algorithm tailored to the way our SOC works. Since we constantly share feedback with the Data Science team, we can customize the model to meet specific requirements. This makes the detection approach scalable: for example, we can detect anomalies in other fields as we add more context. For instance, if logon events from external addresses are enriched with country data, the algorithm will register an anomaly whenever the logon country doesn’t match the historical value. The same applies to the WorkstationName field, which contains the name of the host the logon originates from. In one case, an account logged on from a legitimate, previously known IP address, but the source host name was unknown. Data exfiltration was then detected on the target host. The lateral movement detection algorithm can catch these anomalies too, as long as the fields are configured correctly for the specifics of the monitored infrastructure.

## AI pre-investigation

Broadly speaking, anomalous activity is investigated in much the same way every time: the source of the anomaly is identified and matched against the activity of the user whose connections were flagged as anomalous. We decided to use an LLM to process this data as well. This is how we started generating pre-investigations. They appear in the alert card as soon as an anomaly occurs and help analysts weed out large numbers of obvious false positives faster.

Let’s look at an example of how a pre-investigation works. We received an alert about 278 logon events to new hosts, compared with three historical hosts. This is highly suspicious activity.

[![Alert card showing an anomaly in the number of target hosts](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9895c436d2ed660b.png "ml-algorithm-for-detecting8")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08190640/ml-algorithm-for-detecting8.png)

Alert card showing an anomaly in the number of target hosts

The alert card also contains a pre-investigation summary. It states that the user remotely ran a Base64-encoded PowerShell payload and created a memory dump of the lsass.exe process. The suspicion level is 5, the maximum. This means the pre-investigation worked correctly, and analysts can start examining the incident.

[![LLM pre-investigation in the alert card](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/02251fdd2944ebcd.png "ml-algorithm-for-detecting9")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08190713/ml-algorithm-for-detecting9.png)

LLM pre-investigation in the alert card

This method has a few specifics to keep in mind:

-   A single account can generate around a thousand events in just a few hours, so processing them requires gathering the full relevant context. SLAs set strict time limits that demand a fast response, so complex scenarios that involve additional AI agents aren’t suitable for solving this task quickly. That’s why we try to gather the context within the initial query and pay close attention to its accuracy. Since we know the rough response scenario (playbook) from the start, we know in advance what data we may need to make sure the context is complete. A well-tuned query minimizes noise and collects only the data needed for the pre-investigation summary.
-   Since we work with raw telemetry, we need to convert it into a compact, digestible format for the model, which also saves context. To do this, SOC analysts developed a dedicated parser, event2text, that converts events into text. The tool groups duplicate events, selects the required fields by event type or triggered rule, and assembles them into a Markdown file that follows a predefined template. We then send the finished files to the model for analysis.
-   Prioritizing events with hunts. During an investigation, we examine user activity from the period when the anomaly was detected. Some of these events are tagged by detection rules (hunts). If we selected events for analysis at random, we could miss important information. That’s why we first prioritize collecting context for events that triggered detection rules: they’re the most useful for building the pre-investigation summary.

As a result, we get an anomaly description with a pre-investigation that makes it easier to get up to speed on the context and helps analysts handle ML alerts more effectively.

The current system detects anomalies with one of two scores: z-score or relscore. We use these scores to rank the accounts whose activity should be investigated first. We select candidates (the accounts with the highest scores), run a pre-investigation on them, and create alerts. This gave us an idea for making the output even more relevant: use the pre-investigation as the source of an additional score for ranking users. We called this score the LLM score. It works like this: we ask the model to assess how suspicious the anomaly is from the output data and give it an integer score from 1 to 5. Once suspicious accounts are assigned an LLM score, we factor it in when selecting which anomalies the analyst should investigate first.

[![Score re-ranking](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/47377164a66cebef.png "ml-algorithm-for-detecting10")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/08190755/ml-algorithm-for-detecting10.png)

Score re-ranking

By taking the LLM score and suspicion level into account, we can re-prioritize potential alerts before they’re sent to the SOC. This system also lets us apply other ranking criteria, such as filtering by communication protocol.

In practice, our single-parameter model acts as a trigger for investigating suspicious activity. The algorithm provides the necessary context, which can serve as a starting point for investigating a potential incident.

## Takeaways

Attackers use lateral movement to move deeper into a compromised system and gain persistence. We developed our own ML algorithm, based on anomaly detection, to detect this tactic. An optimized version of this algorithm is now used by our SOC team and is integrated with the IRP.

This experiment showed one thing: investigation is becoming more important than detection. ML-powered technology can detect a large number of anomalies, but what matters is interpreting them correctly, and that’s where the future lies. Working with context is moving to the forefront: if you’re building a system like this, it’s important to consider where to aggregate context from and how. Additional criteria, system improvements, and anomalies for other entities: these are all easily scalable approaches. Flexible, custom configuration can make it much easier to detect lateral movement with a high share of true positives.

As the work went on, we realized that how well the SOC and Data Science teams work together has a direct impact on the results of the experiment. Sharing feedback and looking for ways to optimize together are mutually beneficial ways to collaborate. When we build shared processes across teams and understand how each team works, we get better results and find original solutions. This helps us improve the quality of our products.
