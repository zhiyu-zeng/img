---
title: "The patching dilemma: Which vulnerabilities should your business fix first?"
source: https://www.eset.com/blog/en/business-topics/prevention-and-awareness/patching-dilemma-which-vulnerabilities-should-business-fix-first/
source_host: www.eset.com
clip_date: 2026-12-22T01:17:39+08:00
trace_id: 2f5ead31-54f5-444a-be28-b44a5e6cd046
content_hash: 1d0904736b79294fe70356e7ab22fdebeed5012643561d1923bb9e6e49ef0b6e
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43d75244-d011-8197-9c32-d298997be634
ioc: null
---

One of the notable cybersecurity trends of 2026 is, without question, the escalating number of vulnerabilities being discovered by frontier AI models. The key question that this raises is how cybersecurity teams are supposed to keep up with patching them.

At [Black Hat Europe 2026](https://blackhat.com/europe/) last week a presenter from CYE, an exposure management company, touted the concept of a distinct method of scoring vulnerabilities called Contextual Prioritization Scoring System (CPSS). Rather than scoring a vulnerability based on technical severity, a CPSS result comes from a calculation that includes the following:

-   Business impact: What does the attack path reach, and how does it matter to the business?
-   Risk removed: How much risk does the fix take away, and across how many attack paths?
-   Compliance: Does a regulation, audit or contract require the fix?
-   Economics: What does it cost in money, effort and disruption to the business?
-   Likelihood: For fixes aimed at specific assets, is there a real attack path, and does a validated control already block it?
-   Exploitability: CPSS assumes the issue is exploitable, if not today then tomorrow.

The huge increase in the discovery of vulnerabilities is a major headache for all cybersecurity teams, large and small. For context, November 2026 had close to 6 times the number of CVE notifications to November 2025.

While many [patch management](https://www.eset.com/blog/en/business-topics/cloud-and-application-security/what-is-vulnerability-management-process-lifecycle-best-practices/) systems automate deployment for standard operational devices such as endpoints, things get more complicated when you consider unique environments that require operational certainty of compatibility prior to patching. For example, a hospital with dedicated systems to manage or operate an MRI scanner needs to know that the scanner will remain operational post update. Similarly, a financial institution needs to be certain that its trading system will remain operational during market hours. There are so many scenarios where patching may affect business or service outcomes.

## What needs patching first?

Prioritizing patching based on variables that consider additional metrics specific to the business seems like a sound idea. Take the example above of an MRI scanner: if it’s not connected to the internet and operates standalone, does it need patching as soon as the fix is released? Maybe not. If the device or software is beyond the reach of the attack path, then the urgency to patch, even what is deemed a critical vulnerability, can be relaxed. At the same time, the hospital may have a more pressing need to patch a less severe vulnerability in its internet-facing systems.

> *READ ALSO:* [*Why a CVSS score of 7.5 may be a 'perfect' 10 in your organization*](https://www.eset.com/blog/en/home-topics/cybersecurity-protection/black-hat-europe-2024-cvss-score-75-10-your-organization/)

It’s also important to note that not all vulnerabilities are of the same interest to cybercriminals, as far from all security loopholes provide the access needed to compromise a system and unleash an attack. A recent [blog post](https://www.microsoft.com/en-us/security/blog/2026/11/02/exploited-vulnerabilities-common-data-driven-analysis-real-world-attacks/) published by Microsoft stated that just 1 in 200 of vulnerabilities is used in an attack. Meanwhile, AI modeling is also being used to create exploits, and while a single vulnerability may not provide the functionality needed by a cybercriminal, combining it with another may give them precisely the access that they need.

The issue is complex, and the concept of a business prioritized solution such as CPSS has merit, even if companies only deploy it partially. Working out a score for every CVE and asset in a business is probably unrealistic, which is why the CYE team has created a [CPSS calculator](https://cpss.ai/) if you want to give it a try.

## When patching is a business decision

A cyber resilience plan needs to take into account which systems the business depends on, and what the consequences of their disruption would be. As any cybersecurity professional will tell you, start with an audit – know what it is that you have so you can sufficiently protect it. If the next few columns of data include the attack path, business risk ranking and potential downtime costs, then prioritization of patching could be a relatively simple task.

What this proposed scoring system highlights is the continued importance of cybersecurity to the smooth operation of any business, regardless of size and business sector. An efficient cybersecurity team [is a business enabler](https://www.eset.com/blog/en/business-topics/prevention-and-awareness/what-cybersecurity-actually-does-for-your-business/).

[![ESET\_VAPM banner](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3fa14730453e3912.png)](https://www.eset.com/us/business/solutions/vulnerability-patch-management/)
