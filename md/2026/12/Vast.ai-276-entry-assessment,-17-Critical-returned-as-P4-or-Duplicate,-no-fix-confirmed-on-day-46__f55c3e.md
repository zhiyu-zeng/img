---
title: "Vast.ai: 276-entry assessment, 17 Critical returned as P4 or Duplicate, no fix confirmed on day 46"
source: https://seclists.org/oss-sec/2026/q4/1010
source_host: seclists.org
clip_date: 2026-12-07T07:09:47+08:00
trace_id: c8c37629-e8ac-47e0-a159-4017b663c323
content_hash: 94e02e1d7d226f91f7ce999c5af3a08a480acb96d1fb45dd21fcb954fc1ef6d3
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
notion_page_id: 42e75244-d011-81a8-bc78-d21bceeac8fc
ioc: null
---

## oss-sec mailing list archives

## Vast.ai: 276-entry assessment, 17 Critical returned as P4 or Duplicate, no fix confirmed on day 46

* * *

*From*: security () voidrelic org  
*Date*: Fri, 4 Dec 2026 14:27:08 +0000  

* * *

```bash
An external assessment of Vast.ai's open source release chain and its tenant
isolation was submitted on 2026-10-19: 276 catalogued entries, 111 independent
root causes, 17 rated Critical.

The open source surface matters here because it is what users install: packages on
npm and PyPI that carry the vendor's own tool names, and container images pulled
from public registries by the template catalogue. We found third-party packages
claiming names that correspond to the vendor's CLI and tooling, one of which
instructs users to supply their real platform API key, with further matching names
left unregistered. We found no build provenance across the vendor's published
artefacts: no PEP 740 attestations, no signed images, no digest pinning on
catalogue-referenced images.

Vast.ai's Vulnerability Disclosure Policy commits to initial triage and severity
rating within five business days. That milestone fell on 2026-10-26.

The first per-entry disposition arrived on 2026-11-20, covering the 17 Critical
entries. All 17 were assigned to P4 or to Duplicate. None was validated at
Critical. We contested 14 of the 17 with entry-by-entry factual questions on
2026-11-21. That letter has not been answered.

On 2026-12-01 Vast.ai replied that the assessments "remain unchanged", that it
"has not agreed to the proposed review or disclosure deadlines", and that monetary
rewards are "discretionary and are not guaranteed". No date has been given for the
remaining 259 entries.

As of publication, day 46, no fix has been confirmed to the reporter for any entry.

The record contains the submission dates, the entry counts, the severity
distribution, the per-entry dispositions as issued, the remediation status as known
to us, and the full correspondence (16 messages, redacted):

    https://disclosure.voidrelic.org/vast

Repository, with SHA-256 of every artefact:

    https://github.com/voidrelic-security/voidrelic.org/tree/main/vast

The record contains no customer data, no credentials, no exploitation steps, no
reproduction detail, and no description of any finding's location or mechanism.
Entry-level technical detail is scheduled for 2027-01-17, the ninetieth day after
submission, which is the window the vendor's own policy provides.

voidrelic research
security () voidrelic org

```

* * *

### Current thread:

-   **Vast.ai: 276-entry assessment, 17 Critical returned as P4 or Duplicate, no fix confirmed on day 46** *security (Dec 04)*
    -   [Re: Vast.ai: 276-entry assessment, 17 Critical returned as P4 or Duplicate, no fix confirmed on day 46](https://seclists.org/oss-sec/2026/q4/1011) *Solar Designer (Dec 04)*
