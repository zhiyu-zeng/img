---
title: "BenchProctor 2026.12.23: Scorer 3.0.0, broken-check vulnerable cases, and C/C++ sanitizer verification"
source: https://seclists.org/oss-sec/2026/q4/1306
source_host: seclists.org
clip_date: 2026-12-24T08:46:22+08:00
trace_id: f9f4ea34-9d2c-48a7-9351-2e9432225bb1
content_hash: d38e757d34ca235b4d1ea84de0eec41f260b633cba3ee17dbce9c1c346e07397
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
notion_page_id: 44075244-d011-814b-afac-d2738ace954b
ioc:
  cves: []
  cwes: []
  hashes:
    - 49e8cfde2dc2124bfd9a9c929b52175a99961c2d66138432796d1386b80bff2c
    - c02a3b32da91d67677f9350b3dd329a828c0cb47ad3003653e2118146717d586
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## BenchProctor 2026.12.23: Scorer 3.0.0, broken-check vulnerable cases, and C/C++ sanitizer verification

* * *

*From*: John CodeRealityLabs <info () coderealitylabs com>  
*Date*: Thu, 24 Dec 2026 05:38:59 +0700  

* * *

```sql
Hello,

This is a follow-up to the November 16 announcement of BenchProctor, an
Apache-2.0 SAST benchmark corpus with deterministic SARIF 2.1.0 scorers.
Release 2026.12.23 is now published at:

https://github.com/TheAuditorTool/BenchProctor

Release 2026.12.23 replaces 2026.12.15 (archived whole in
archive/2026.12.15.zip) and represents a substantial expansion over
2026.11.16: 34,370 standalone cases (17,185 vulnerable, 17,185 safe) across
11 languages, 21 framework targets, 46 API-generation folders (legacy, LTS,
modern), and 33 weakness classes at 35 cases per side, plus 416 two-service
applications across 6 service graphs in 5 languages (5,991 labeled flows:
1,660 vulnerable, 4,331 safe), including C++ memory-safety backends.

Key changes in 2026.12.23:

1. Scorer 3.0.0
Both standard-library Python scorers remain unchanged from 2026.12.15 (same
files and SHA-256 hashes):
score_standalone.py:
49e8cfde2dc2124bfd9a9c929b52175a99961c2d66138432796d1386b80bff2c
score_apps.py:
c02a3b32da91d67677f9350b3dd329a828c0cb47ad3003653e2118146717d586
Scoring measures category-averaged and flat TPR, FPR, Youden's J, CWE
family matching, and naming precision. Per SARIF 2.1.0, results without a
kind field count as findings regardless of level.

2. Vulnerable cases with broken or misapplied checks, and 1:1 pairing
Every vulnerable standalone case now pairs with a safe case on the exact
same source, path, and sink (17,185 of 17,185). Across the vulnerable set,
2,676 cases run a bypassable check (such as an open-ended pattern,
incomplete filter, or late cap), 6,602 run a valid check on a different
request value while the tainted value reaches the sink, and 7,907 run no
check. All invented identifiers now draw from a single neutral pool across
both sides, resolving the 2026.12.15 identifier leakage documented in
Changelog.md (no invented name appears in 5 or more files of one side of a
class and zero of the other). Leave-one-out Youden's J for a sink-only rule
is negative across all injection classes (-1.00 to -0.25 standalone; -1.00
to -0.16 in applications).

3. C/C++ sanitizer verification and ground-truth audit
All 3,920 C and C++ standalone cases (modern and legacy) were built with
AddressSanitizer, UndefinedBehaviorSanitizer, and LeakSanitizer and
executed against extreme inputs, with C cases also run through GCC
-fanalyzer. Zero safe cases triggered a sanitizer report. Dynamic sanitizer
floors across the 70 vulnerable cases per memory class: 70/70 divide by
zero and null dereference, 69/70 use after free, 59/70 memory leak, 54/70
double free, 52/70 heap overflow and format string, 48/70 buffer overflow
and buffer over-read, 47/70 integer overflow, and 22/70 uninitialized
variable (Clang 18 static analyzer flagged 70/70 vulnerable C++
uninitialized-variable cases and 0/70 safe). Six open-source scanners
(bandit, gosec, Psalm, Semgrep, opengrep, and Bearer) were also run over
the release, with 13,861 cross-class findings on safe cases screened.

Full defect accounting for 2026.12.15 (including the 19 safe standalone
cases and 6 safe application flows that were exploitable) is recorded in
Changelog.md. Reporting procedures and contributor verification are
documented in Contributing.md and Credits.md. Ground-truth disputes, scorer
misses, and false-label reports from analyzer maintainers are welcome.

John
BenchProctor maintainer, Code Reality Labs
```
