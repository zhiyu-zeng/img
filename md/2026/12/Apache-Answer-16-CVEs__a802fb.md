---
title: "Apache Answer: 16 CVEs"
source: https://seclists.org/oss-sec/2026/q4/1375
source_host: seclists.org
clip_date: 2026-12-29T09:37:53+08:00
trace_id: 26fa829c-d9a0-4147-a67c-32393cb90a7b
content_hash: ecc8ec30577a3fe2d716b1815936a300ce7b7a7b3b67231f2509688becfcf9d1
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-81c4-9973-e2332dbe408d
ioc:
  cves:
    - CVE-2026-107919
    - CVE-2026-108040
    - CVE-2026-108513
    - CVE-2026-113376
    - CVE-2026-113462
    - CVE-2026-115681
    - CVE-2026-119463
    - CVE-2026-119530
    - CVE-2026-120402
    - CVE-2026-123643
    - CVE-2026-128823
    - CVE-2026-128840
    - CVE-2026-134938
    - CVE-2026-136737
    - CVE-2026-137361
    - CVE-2026-156475
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## Apache Answer: 16 CVEs

* * *

*From*: Solar Designer <solar () openwall com>  
*Date*: Mon, 28 Dec 2026 20:49:08 +0100  

* * *

```yaml
Hi,

Enxin Xie sent us 16 messages disclosing CVEs in Apache Answer early on
December 28.  I felt this was too many to accept as-is, so I asked for
them to be combined into one posting.  I just ended up taking care of it
myself, see below.

Alexander


Subject: CVE-2026-107919: Apache Answer: Improper Authorization in
 Collection Bookmarks Enables Hidden Question Metadata Disclosure 
Date: Mon, 28 Dec 2026 04:01:49 +0000

Severity: low 

Affected versions:

- Apache Answer through 2.0.3

Description:

Authorization bypass through User-Controlled key vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An authenticated user can supply the identifier of a hidden or pending question to bookmark it and disclose its title 
and associated metadata through the personal collection endpoint without authorization.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Hama1cco (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-107919

---

Subject: CVE-2026-108040: Apache Answer: Profile Top Answers Disclose
 Restricted Question Titles 
Date: Mon, 28 Dec 2026 04:02:14 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Exposure of sensitive information through metadata vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An unauthenticated attacker can query a user's top-answer profile endpoint to disclose the titles of hidden and deleted 
questions that the user has answered.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Hama1cco (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-108040

---

Subject: CVE-2026-108513: Apache Answer: Unauthorized Question Following
 Allows Restricted Follow State Modification 
Date: Mon, 28 Dec 2026 04:02:39 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Authorization bypass through User-Controlled key vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An authenticated user can supply the identifier of a hidden, pending, or deleted question to create a follow 
relationship and modify its follower count without authorization.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Zer0Gate (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-108513

---

Subject: CVE-2026-113376: Apache Answer: AI semantic search exposes hidden
 and deleted content 
Date: Mon, 28 Dec 2026 04:03:00 +0000

Severity: moderate 

Affected versions:

- Apache Answer 2.0.1 through 2.0.3

Description:

Exposure of sensitive information through metadata vulnerability in Apache Answer.



This issue affects Apache Answer: from 2.0.1 through 2.0.3.



When AI chat and a VectorSearch plugin are enabled, semantic search did not enforce content visibility checks, allowing 
authenticated users to retrieve hidden, pending, or deleted question and answer content.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Javier García Herrera (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-113376

---

Subject: CVE-2026-113462: Apache Answer: Restricted Question Metadata
 Disclosure Through Follower Notifications 
Date: Mon, 28 Dec 2026 04:03:29 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Exposure of sensitive information through metadata vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



Insufficient visibility checks during notification delivery could allow users who previously followed a question to 
receive notifications disclosing its metadata after they are no longer authorized to access it.




Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Omar Mousa – Red Team & Security Researcher (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-113462

---

Subject: CVE-2026-115681: Apache Answer: Restricted Question Metadata
 Disclosure Through User-Controlled List Authorization 
Date: Mon, 28 Dec 2026 04:04:14 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Authorization bypass through User-Controlled key vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



Insufficient validation of user-controlled question list parameters could allow authenticated users to access titles, 
description excerpts, and author information of hidden questions, and unauthenticated users to access the same 
information for pending questions on public sites with content moderation enabled.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

하태훈_2184 (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-115681

---

Subject: CVE-2026-119463: Apache Answer: Session Token Exposure Through
 Authentication Redirect URLs 
Date: Mon, 28 Dec 2026 04:04:36 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Use of GET request method with sensitive query strings vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



Authentication callbacks exposed long-lived session tokens in redirect URL query strings, allowing disclosure through 
URL logging, browser history, or client-side URL collection.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

CN_CoreSteb (AtmoSeq) (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-119463

---

Subject: CVE-2026-119530: Apache Answer: Missing authorization exposes
 pending and rejected revision content through timeline details 
Date: Mon, 28 Dec 2026 04:04:56 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Authorization bypass through User-Controlled key vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An authenticated user can access the content of pending or rejected revisions through timeline details without 
revision-review authorization.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Jason Leng (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-119530

---

Subject: CVE-2026-120402: Apache Answer: Missing visibility checks expose
 hidden question excerpts through search plugins 
Date: Mon, 28 Dec 2026 04:07:40 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Exposure of sensitive information through metadata vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An unauthenticated user can obtain titles and excerpts of hidden questions through search-plugin results that are not 
revalidated against the current visibility state.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Javier García Herrera (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-120402

---

Subject: CVE-2026-123643: Apache Answer: Improper visibility filtering
 exposes pending question metadata in public answer profiles 
Date: Mon, 28 Dec 2026 04:08:00 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Exposure of sensitive information through metadata vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An unauthenticated user can obtain metadata for pending questions through public answer-profile listings that do not 
enforce the parent question's visibility state.

Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

ruimya (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-123643

---

Subject: CVE-2026-128823: Apache Answer: Concurrent notification
 configuration updates can terminate the service 
Date: Mon, 28 Dec 2026 04:08:35 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Missing synchronization vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An authenticated user can trigger a service termination by racing notification configuration updates with notification 
delivery that concurrently accesses an unsynchronized shared map.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

姬珏 (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-128823

---

Subject: CVE-2026-128840: Apache Answer: User-controlled notification
 webhooks can initiate unintended outbound requests 
Date: Mon, 28 Dec 2026 04:08:54 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Server-Side request forgery (SSRF) vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An authenticated user could configure an official notification integration to send a server-side request to an 
unintended destination.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

姬珏 (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-128840

---

Subject: CVE-2026-134938: Apache Answer: Personal reputation history can
 disclose restricted content 
Date: Mon, 28 Dec 2026 04:09:13 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Authorization bypass through User-Controlled key vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An unauthenticated request for a user's reputation history could expose details of content that was hidden, pending 
moderation, or deleted.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

mionorn124 (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-134938

---

Subject: CVE-2026-136737: Apache Answer: Badge award history can disclose
 restricted question titles 
Date: Mon, 28 Dec 2026 04:09:46 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Exposure of sensitive information through metadata vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



An unauthenticated user could obtain the titles and associated metadata of restricted questions through badge award 
history due to insufficient content visibility checks.

Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

EZO Labs Security (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-136737

---

Subject: CVE-2026-137361: Apache Answer: Personal Vote History Can Disclose
 Restricted Question and Answer Content 
Date: Mon, 28 Dec 2026 04:17:10 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Exposure of sensitive information through data queries vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



Insufficient visibility checks in personal vote history could allow authenticated users to access restricted question 
or answer content associated with their previous votes.




Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Aditay Kumar (adityasunny06) (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-137361

---

Subject: CVE-2026-156475: Apache Answer: Private Mode Content Remains
 Accessible After User Center Account Suspension or Deletion 
Date: Mon, 28 Dec 2026 04:17:29 +0000

Severity: moderate 

Affected versions:

- Apache Answer through 2.0.3

Description:

Missing critical step in authentication vulnerability in Apache Answer.



This issue affects Apache Answer: through 2.0.3.



In private mode, insufficient account status validation allows users with existing sessions to continue accessing 
private content after their accounts have been suspended or deleted in the integrated User Center.



Users are recommended to upgrade to version 2.0.4, which fixes the issue.

Credit:

Dartagnan Ossama (OssamaStar53) (reporter)

References:

https://answer.apache.org
https://www.cve.org/CVERecord?id=CVE-2026-156475

```
