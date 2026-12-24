---
title: Close search modal
source: https://unit42.paloaltonetworks.com/dnssec-insights-acm-ccs-2026/
source_host: unit42.paloaltonetworks.com
clip_date: 2026-12-24T08:21:03+08:00
trace_id: a17f9252-5367-44db-9779-4eb98fcb9884
content_hash: aabfe9e8dfcb2f9228b950294265ae8d2abf4da24616f2ee5fb74a6472f384fa
status: synced
tags: []
series: null
feed_source: Unit 42
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 44075244-d011-81f6-b96c-cac715c88ffd
ioc:
  cves:
    - CVE-2026-11721
    - CVE-2026-44690
    - CVE-2026-52688
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

*With contributions from Zilin Shen, Imtiaz Karim, Elisa Bertino and Zhou Li.*

## Security Gaps Between DNSSEC RFCs

The Domain Name System (DNS) Security Extensions (collectively DNSSEC) let a validating resolver check an answer’s signatures and set the authenticated data (AD) bit, which clients rely on. No single document defines that check. A resolver combines rules from many Requests for Comments (RFCs), while prior formal models analyzed these RFCs in isolation.

Our paper, “ [Mind the Gap: Cross-RFC Formal Analysis Exposes DNSSEC’s Hidden Vulnerabilities](https://doi.org/10.1145/3830454.3846592),” models 10 DNSSEC RFCs together and shows that DNSSEC’s protections can hold within each RFC yet fail where the RFCs meet in the resolver cache. In the main flaw, the registrant of a signed child zone makes vulnerable resolvers return forged answers for nonexistent names in its parent zone, with the AD bit set.

We presented the work to the three groups that can act on it in November 2026 and will continue to present throughout 2027.

-   Security researchers at [ACM CCS 2026](https://www.sigsac.org/ccs/CCS2026/) (November 2026)
-   DNS operators and developers at [DNS-OARC 47](https://indico.dns-oarc.net/event/58/) (November 2026)
-   The standards community that maintains the RFCs at [IETF 127](https://www.ietf.org/meeting/127/) (Nov 2026 - early 2027)

## Findings From Modeling DNSSEC RFCs Together

### A Formal Model Spanning 10 DNSSEC RFCs

Unit 42 conducted this research with Purdue University, University of Texas at Dallas and UC Irvine. After surveying 41 DNSSEC-related RFCs, we modeled 10 in the [SAPIC+](https://sapic-plus.github.io/) protocol language and checked 23 security properties with the [Tamarin](https://tamarin-prover.com/) and [ProVerif](https://bblanche.gitlabpages.inria.fr/proverif/) verifiers. The model tracks freshness and validation state in the cache, where the RFCs in Figure 1 meet.

![Diagram in which signature validation from RFCs 4033–4035, wildcard semantics from RFC 4592 and denial of existence from RFCs 4034 and 5155 feed a shared resolver cache that tracks owner scope, validation state and lifetime. NTA policy from RFC 7646 also acts on the cache, and RFC 8198 aggressive synthesis reads from it.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/14c5fd4f97b7dcf0.png)

Figure 1. DNSSEC RFCs whose rules meet in the resolver cache.

Seventeen properties hold under the modeled assumptions. Of the six that fail, three reproduce known attacks and three are new flaws. One is against integrity and two are against availability.

### Cross-Zone Wildcard Cache Poisoning

A wildcard such as \*.example. answers for nonexistent names, and its RRSIG signature carries a Labels field from which a validator rebuilds the wildcard name. RFC 4034 §3.1.3 bounds Labels only from above and RFC 4035 §5.3.2 rebuilds the name without checking that it stays inside the signer’s zone. RFC 8198 then lets resolvers answer from cached wildcards and from NSEC records, which mark gaps between existing names.

In our testbed, an attacker who controls the signed child zone attacker.test. under test. needs three queries, shown in Figure 2:

-   **Q1 poisons the cache:** The attacker answers www.attacker.test. with 6.6.6.6, signed by attacker.test. with Labels set to 1 and the resolver caches it as the Secure parent wildcard \*.test.
-   **Q2 caches a genuine proof:** A query for a nonexistent sibling returns the parent’s signed NSEC record from attacker.test. to zz.test., which covers nope.test.
-   **Q3 forges the answer:** The resolver answers nope.test. from its cache with 6.6.6.6 and the AD bit set

![Sequence diagram with four parties: a client, a resolver, the attacker's name server for attacker.test, and the parent name server for test. In Q1, the attacker's server returns an A record of 6.6.6.6 signed by attacker.test with Labels set to 1, and the resolver caches a wildcard for the parent zone as Secure. In Q2, the parent returns NXDOMAIN with a signed NSEC record from attacker.test to zz.test, which the resolver caches. In Q3, the resolver answers nope.test with NOERROR, AD=1, and 6.6.6.6 without an upstream query.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/77e4c48f76fdefda.png)

Figure 2. Cross-zone wildcard cache poisoning in three queries.

The attack needs no on-path position, key compromise or misconfiguration. Besides the signed child zone, it needs only a parent NSEC record covering the target name and a resolver with aggressive synthesis, which all four affected resolvers enable by default. Existing parent records stay intact.

### Affected Resolvers and Exposure

| **Resolver** | **Tested version** | **Outcome** | **Fixed release** |
| --- | --- | --- | --- |
| [BIND](https://www.isc.org/bind/) | 9.20.22 | Forged answer with AD=1 | 9.20.26 and 9.21.24 |
| [Knot Resolver](https://www.knot-resolver.cz/) | 6.2.0 | Forged answer with AD=1 | 6.4.1 |
| [PowerDNS Recursor](https://www.powerdns.com/powerdns-recursor) | 5.4.0 | Forged answer with AD=1 | 5.2.12, 5.3.9 and 5.4.4 |
| [Unbound](https://nlnetlabs.nl/projects/unbound/about/) | 1.24.2 | SERVFAIL, or forged answer with AD=0 in a DS variant | 1.25.2 |
| [Technitium](https://technitium.com/dns/) | 14.3.0 | No forged answer | N/A |
| [Hickory DNS](https://github.com/hickory-dns/hickory-dns) | 0.26.0 | No forged answer | N/A |

Table 1. Cross-zone wildcard cache poisoning outcomes by resolver.

Unbound blocked the basic attack, but a variant with an unsupported-algorithm delegation signer (DS) record yielded a forgery marked insecure. Technitium and Hickory DNS do not synthesize from cached wildcards, so N/A marks them as needing no fix.

A scan on May 1, 2026, found that 3,742 of 62,618 validating open resolvers (6.0% of them) synthesized answers from cached NSEC records, although it did not test exploitation.

A scan of all 1,438 top-level domains (TLDs) on Sept. 9, 2026, found 51 that returned the correct parent NSEC record, which shows potential attack vectors for attackers to exploit. NSEC3, outside the attack path we analyzed, was in use at 1,309 of the 1,438 TLDs (91.0% of them), which limits exposure at the top level.

### Two Availability Flaws in Denial of Existence

The other two new flaws make a resolver return NXDOMAIN for existing names. A negative trust anchor (NTA) turns off validation for a zone with broken DNSSEC, as [Cloudflare effectively did](https://blog.cloudflare.com/de-tld-outage-dnssec/) during a.de top-level domain (TLD) outage.

An on-path attacker can inject unvalidated denial records during an NTA. PowerDNS Recursor and Technitium kept using them after the NTA ended, and BIND kept them when the NTA expired, but not when an operator removed it.

The second flaw needs an attacker to supply inconsistent NSEC and NSEC3 proofs for one zone. Those proofs made Knot Resolver — and PowerDNS Recursor after some transitions — deny an existing name. In both flaws, a resolver reuses cached denial records outside the conditions that made them trustworthy.

### Disclosure and Fixes

All four affected vendors confirmed the wildcard flaw and released the fixes in Table 1. The advisories list the following:

-   [CVE-2026-11721](https://www.cve.org/CVERecord?id=CVE-2026-11721) for BIND
-   [CVE-2026-44690](https://www.cve.org/CVERecord?id=CVE-2026-44690) for Unbound
-   [CVE-2026-52688](https://www.cve.org/CVERecord?id=CVE-2026-52688) for PowerDNS Recursor
-   The Knot Resolver fix has no CVE identifier

ISC and PowerDNS each scored the flaw 7.5, High, under CVSS 3.1. Maintainers described the availability flaws as design trade-offs or pointed to existing documentation warnings. We also asked ICANN to help notify operators of NSEC-signed TLDs.

### Feedback From the Standards Community

Our [Internet-Draft](https://www.ietf.org/participate/ids/) on Internet Engineering Task Force (IETF), “ [Signer-Zone Containment for DNSSEC Wildcard Validation](https://datatracker.ietf.org/doc/draft-zhang-dnssec-wildcard-validation/),” would update the following:

-   RFC 4035 so that validators reject a signature whose rebuilt wildcard name lies outside the signer’s zone
-   RFC 8198 so that synthesis uses only data whose validation bound it to its original owner and signing zone

At IETF 127, [our presentation](https://datatracker.ietf.org/meeting/127/materials/slides-127-dnsop-sessa-signer-zone-containment-for-dnssec-wildcard-validation-00) asked the Domain Name System Operations (DNSOP) working group to choose between technical errata and an RFC update.

Two participants said that the change does not fit an erratum. One said, “you have found a gap,” placed it in the specifications rather than the implementations and recommended updating both RFCs. Because our analysis covered NSEC but not yet NSEC3, we agree that changing both RFCs adds defense in depth. At the time of writing, the draft remains an individual submission, and the choice between errata and an RFC update is still under discussion.

At the [IETF’s Usable Formal Methods Research Group (UFMRG)](https://www.youtube.com/watch?v=0IGyCGou1tk&t=1805s), where we [presented the research](https://datatracker.ietf.org/meeting/127/materials/slides-127-ufmrg-dnssecverif-mind-the-gap-cross-rfc-formal-analysis-exposes-dnssecs-hidden-vulnerabilities-00), a participant asked about the order of discovery. Intuition and experience came first, and the model then made the wildcard flaw precise. This outcome included a stated property, a ProVerif counterexample and a fix that removes it.

## Preserving Validation Context Across RFC Boundaries

DNSSEC’s protections can hold within each RFC and still fail where the RFCs meet in the resolver cache. A child zone’s valid signature authenticated data in its parent, and cached denial records outlived the conditions that made them trustworthy.

Because clients act on the AD bit, a forged answer that carries it defeats the purpose of validation. Each RFC that reuses validated data should state the validation context it assumes, and each implementation should enforce it.

The results point to four actions:

-   Resolver operators should upgrade to the fixed releases and keep DNSSEC validation enabled
-   Operators who use NTAs should flush cached denial records for the affected zone whenever an NTA ends, whether an operator removes it or it expires
-   Resolver developers should enforce three conditions:
    -   A signature authenticates only names inside its signer’s zone
    -   Synthesis uses only validated records
    -   Denial proofs for one zone agree
-   Standards contributors can review the Internet-Draft and comment on the DNSOP mailing list

## Additional Resources

![Learn icon](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/4ebde671ada7d2d6.svg)

-   [Mind the Gap: Cross-RFC Formal Analysis Exposes DNSSEC’s Hidden Vulnerabilities](https://doi.org/10.1145/3830454.3846592) – ACM CCS 2026
-   [Extended version of the paper](https://doi.org/10.48550/arXiv.2512.11431) – arXiv
-   [DNSSECVerif formal models and verification scripts](https://github.com/DNSSECVerif/DNSSECVerif) – GitHub
-   [OARC 47 presentation and slides](https://indico.dns-oarc.net/event/58/contributions/1255/) – DNS-OARC
-   [Signer-Zone Containment for DNSSEC Wildcard Validation](https://datatracker.ietf.org/doc/draft-zhang-dnssec-wildcard-validation/) – IETF Datatracker
-   [IETF 127 DNSOP presentation slides](https://datatracker.ietf.org/meeting/127/materials/slides-127-dnsop-sessa-signer-zone-containment-for-dnssec-wildcard-validation-00) – IETF
-   [IETF 127 DNSOP session minutes](https://datatracker.ietf.org/doc/minutes-127-dnsop/) **–** IETF
-   [IETF 127 UFMRG presentation slides](https://datatracker.ietf.org/meeting/127/materials/slides-127-ufmrg-dnssecverif-mind-the-gap-cross-rfc-formal-analysis-exposes-dnssecs-hidden-vulnerabilities-00) – IRTF
-   [IETF 127 UFMRG session minutes](https://datatracker.ietf.org/meeting/127/materials/minutes-127-ufmrg-00) – IRTF
-   [CVE-2026-11721: Cache poisoning possible with label count discrepancy, RRSIG, and wildcards](https://kb.isc.org/docs/cve-2026-11721) – ISC
-   [Unbound security advisory for CVE-2026-44690](https://nlnetlabs.nl/downloads/unbound/CVE-2026-44690.txt) – NLnet Labs
-   [CVE-2026-52688: RRSIGs with too few labels can lead to bypass of DNSSEC wildcard validation](https://doc.powerdns.com/recursor/security-advisories/powerdns-advisory-2026-10.html#cve-2026-52688-rrsigs-with-too-few-labels-can-lead-to-bypass-of-dnssec-wildcard-validation) – PowerDNS
-   [Knot Resolver 6.4.1 release notes](https://www.knot-resolver.cz/documentation/latest/NEWS.html#knot-resolver-6-4-1-2026-07-22), CZ.NIC
-   [RFC 4035: Protocol Modifications for the DNS Security Extensions](https://www.rfc-editor.org/rfc/rfc4035.html) – RFC Editor
-   [RFC 8198: Aggressive Use of DNSSEC-Validated Cache](https://www.rfc-editor.org/rfc/rfc8198.html) – RFC Editor
-   [RFC 7646: Definition and Use of DNSSEC Negative Trust Anchors](https://www.rfc-editor.org/rfc/rfc7646.html) – RFC Editor
-   [When DNSSEC goes wrong: how we responded to the.de TLD outage](https://blog.cloudflare.com/de-tld-outage-dnssec/) – Cloudflare
-   [The Harder You Try, The Harder You Fail: The KeyTrap Denial-of-Service Algorithmic Complexity Attacks on DNSSEC](https://doi.org/10.1145/3658644.3670389) – ACM CCS 2024
-   [Downgrading DNSSEC: How to Exploit Crypto Agility for Hijacking Signed Zones](https://www.usenix.org/conference/usenixsecurity23/presentation/heftrig) – USENIX Security 2023

[Threat Research Center](https://unit42.paloaltonetworks.com/ "Threat Research") [Next: Breaking the Agentic Attack Lifecycle: Tactical Defense Against Agentic Offensive Frameworks](https://unit42.paloaltonetworks.com/defense-against-agentic-offensive-frameworks/ "Breaking the Agentic Attack Lifecycle: Tactical Defense Against Agentic Offensive Frameworks")

Array ( )
