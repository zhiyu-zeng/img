---
title: "The Scarcity Was the Product: What Black October Actually Broke"
source: https://garrettstimpson.ca/posts/2027/01/01/the-scarcity-was-the-product-black-october-vulnerability-economy/
source_host: garrettstimpson.ca
clip_date: 2027-01-02T09:33:03+08:00
trace_id: 7ba05482-b0a1-441f-ac3a-ee531f4bc09f
content_hash: 7aeccfb9af445fd63aa9499f8fed30ce86ac1fa553bbfb09684a688b495c3458
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44975244-d011-814d-8b80-df99e5d36c86
ioc:
  cves:
    - CVE-2026-109618
    - CVE-2026-109619
    - CVE-2026-110264
    - CVE-2026-111497
    - CVE-2026-97631
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Every story about Black October has been told the same way: AI found a lot of bugs, attackers moved fast, defenders are overwhelmed. That framing is true and it is also the least interesting thing about it. The interesting thing is what the panic revealed about the accounting underneath the whole industry.

For thirty years, vulnerability discovery was the scarce input in security. Finding a bug was hard. Finding a bug in something that mattered, in something with enough deployment to be worth an attacker’s time, was harder still. Almost every institution the industry built was a rationing mechanism for that scarcity. Bug bounty payouts were priced against the cost of finding a bug yourself. CVSS existed to decide which of a small number of findings deserved attention first. CISA KEV existed to force a patch deadline on the handful of bugs that were being exploited right now. Coordinated disclosure timelines existed because a researcher who found something rare had leverage and the vendor needed time. The CVE numbering authority existed to give each rare find a name.

All of that is machinery for allocating a scarce good. In October 2026 the good stopped being scarce. Nothing else was rebuilt.

## What actually happened, on the record

The month earned the name. On October 17, a researcher reported that the private keys for eight intermediate certificate authority certificates operated by the Indian trust provider eMudhra were cryptographically weak, generated with insufficient randomness during an April 2025 key-generation ceremony. Chrome blocked the affected public keys through CRLSet and Mozilla pushed revocations through OneCRL, both without requiring a browser restart. eMudhra said none of the intermediates had issued end-entity certificates and found no evidence of an infrastructure breach.

On October 21, PHP shipped an emergency fix for the pair now called PHP2Shell, CVE-2026-109618 and CVE-2026-109619. Wiz, whose researchers found it with AI assistance, called it among the most severe vulnerabilities discovered in PHP and arguably in software history. Some estimates put 70 percent of sites on the internet at risk. The same day, GitLab released fixes for CVE-2026-110264, a CVSS 10.0 flaw allowing unauthenticated remote code execution on self-managed instances across twelve years of releases, and patches landed for CVE-2026-111497, an out-of-bounds write in Google’s Brotli decoder that reached Node.js, Firefox and Thunderbird. On October 22, TianoCore disclosed CVE-2026-97631, a buffer overflow in the EDK II PXE base code driver that executes before the operating system loads. LiteLLM was compromised in a supply chain attack.

The exploitation curve Cloudflare’s Matthew Prince described is the part that should be carved into a wall. Cloudflare saw thousands of attempts against the PHP flaws in the ten hours before the announcement. That became tens of thousands in the forty-five minutes after it, hundreds of thousands within two hours, and millions by the time he posted. Before disclosure there were already thousands. That is not a window of opportunity. That is a window that had already closed.

## The quotes, and what they were actually saying

The reaction quotes from that week are usually read as doom. Read them again as an accounting problem.

Sam Altman: “I no longer think we’re going to be able to patch all bugs.” Jason Clinton, Anthropic’s deputy chief information security officer, predicted a “vulnerability tsunami” and said “there won’t be enough time to patch critical infrastructure.” Marc Benioff called it a “code red.” Matthew Prince said “it’s going to feel like the sky is falling” and that the next two years would be “incredibly, incredibly, incredibly fraught.”

Every one of those statements is about *patching capacity*, not about discovery. Not one of them says the bugs are harder. They say there are more of them than there are hours in which to fix them. That is a supply chain problem in the literal sense, and the industry has no vocabulary for it because for thirty years the bottleneck sat on the other side of the ledger.

The CNBC piece in December used the phrase the industry had been avoiding: the “open secret” that AI attacks are overwhelming the firms meant to stop them. By then the framing had shifted from “AI finds bugs” to “the firms cannot absorb them.” Those are different sentences.

## The other end of the same month

Then look at December, from the maintainer’s chair. The Guardian’s December 20 piece is the most useful document of the year for understanding what the flood does to the people at the bottom of the funnel.

Daniel Stenberg, principal maintainer of curl, described the arc precisely. In 2025 the problem was slop reports: AI-generated findings just technical enough to be plausible and, in the end, nonsense. Then around February 2026 the models got better at writing reports, and the problem inverted. “So now we don’t have that problem at all,” he said. “But instead, we have an even worse problem.” The reports now contain real vulnerabilities.

His numbers: “Yesterday morning, we got 45 new ones. If we spent four hours each, that’s like four full work weeks in just one go.” On the work itself: “It’s a chore, like cleaning toilets.”

HackerOne’s chief executive Kara Sprague put the same thing in market terms. “There’s more valid findings, but those more valid findings are arriving on top of low-quality reports, not instead of them.” She called the resulting backlog “exposure debt”: known-but-unfixed vulnerabilities. HackerOne’s platform saw 90,000 valid reports over the trailing twelve months, up 11 percent year over year and 33 percent since 2021.

Robin Bender Ginn of the OpenJS Foundation, on reports to the Node.js security team: “It’s increased sevenfold, but the team is the same size.”

And the institutional responses have been to ration by making the funnel narrower. Nextcloud stopped paying monetary bounties of any kind. Google raised the bar for its top-tier programs in March 2026 and paused product vulnerability reports temporarily for its open-source rewards program on October 1. HackerOne started publishing guidance on handling the volume.

That is the tell. When discovery becomes abundant, the first thing every institution does is make it harder to report. That is a rationing response to a scarcity that no longer exists, and it is the wrong lever, because it charges the cost of the flood to the people who are trying to help.

## The inversion nobody has priced

Here is the claim, stated plainly, because it is the part that is outside the box.

The scarce resource in security was never vulnerability discovery. It was, and still is, *attention to fix*. Discovery was a proxy for it. Because discovery was expensive, it did the filtering for free: a bug that got found was, by construction, a bug worth looking at. Every downstream institution inherited that filter and never had to build its own. CVSS did not decide what to look at, it decided what to look at *first*, and it worked because the candidate set was small. KEV did not create urgency, it ratified urgency that the market had already established. Bounty triage worked because a report arriving at all was evidence of effort.

When discovery becomes cheap, the proxy breaks and every institution downstream of it breaks with it. A report is no longer evidence of anything. It is a claim on a maintainer’s time, submitted at zero marginal cost to the claimant. Forty-five of them arrived at curl in one morning, each one individually real, each one individually worth four hours.

That is not a flood of bad information. It is a flood of *good* information that the receiving institution has no mechanism to decline. And a system where the cost of making a claim is zero and the cost of evaluating it is four hours does not have a triage problem. It has a market failure, and it will resolve the way market failures resolve: the people who bear the evaluation cost stop accepting claims.

Which is exactly what Nextcloud and Google did. They did not fix the problem. They turned off the intake.

## What a repriced system looks like

If discovery is free and attention is expensive, then the correct move is to put the price where the scarcity is. Concretely, four things, none of which requires a new standards body:

**Make the reporter pay the triage cost, in work.** A report should arrive with a reproduction, a reachability argument, and a proposed patch, or it should arrive in a queue that the reporter pays to keep warm. This is not hostility to researchers. It is the same principle as a bug bounty’s “we only pay for the first report”: you are pricing a scarce good, and the scarce good is the maintainer’s next four hours. curl’s own security policy already moved this way. The next step is to make it the norm rather than the exception, and to make the cost explicit rather than a slow ghosting.

**Stop using severity as a proxy for priority.** CVSS measures the properties of a bug in isolation. It says nothing about whether the bug is reachable in your deployment, which is the only question that matters when there are more bugs than hours. The industry has spent a decade arguing about whether CVSS v4 is better than v3.1. That argument is now beside the point. When the candidate set is thousands per month, the only defensible ordering is reachability in the specific system, computed from the specific system, and it cannot be done by a scoring formula that has never seen your architecture. The scoring system was a filter for a world with few candidates. That world is over.

**Treat exposure debt as a balance sheet item, because it is one.** HackerOne has a name for the backlog. What it does not have is a way to make the backlog visible to the people who own the risk. A known-but-unfixed vulnerability is a liability with a known quantity and an unknown date. Every organisation that runs a scanner has this number and almost none of them report it upward. The number that matters is not “how many criticals did we find this quarter.” It is “how many known criticals are we choosing not to fix, and who signed off on that choice.”

**Give the maintainers the money, not the reports.** Bounty programs pay for discovery. Discovery is now the cheap input. If a foundation has budget, the highest-leverage thing it can buy is not another find, it is a maintainer’s afternoon. The OpenJS Foundation’s report volume went up sevenfold with a team of the same size. The gap between those two numbers is the actual vulnerability. It is not a CVE, it does not get a score, and no catalog will ever list it.

## The counterargument, which is good

The obvious objection is that this is just the usual cycle. Every generation of tooling made finding bugs cheaper: fuzzers, static analysis, symbolic execution. Each time, the industry panicked, adapted, and got better. Why is this different?

The honest answer is that this time the change is in the *report*, not in the find. A fuzzer made it cheaper to discover a crash. It did not make it cheaper to write a persuasive, accurate, four-hour-long argument that the crash is a vulnerability, that it is reachable, and that it matters. That step was the filter. The fuzzer output had to pass through a human who understood the system well enough to make the case, and that human was the rationing mechanism.

What changed in February 2026, in Stenberg’s account, is that the models started writing the persuasive report. Not the slop, the real one. The step that used to cost a researcher a week of understanding now costs a prompt. Discovery was never the bottleneck. The bottleneck was the *articulation*, and the articulation is exactly what a language model is good at.

That is why this cycle is different from the fuzzer cycle. The fuzzer automated the part that was already cheap relative to the rest. This automated the part that was doing the filtering.

## What Black October was actually about

The name has stuck, and commentators have started using “Eternal October” for what came after. That is a better description than it sounds. October was not an event. It was the month the industry noticed that the thing it had been rationing was no longer scarce.

The uncomfortable conclusion is that the security industry’s economics were built on a scarcity that AI has now removed, and almost nobody has repriced anything. We still pay for discovery. We still score severity as if the candidate set were small. We still publish catalogs of what to fix first as if the ordering were the hard part. And we still respond to a flood of valid reports by making it harder to report, which charges the cost to the people who were trying to help.

The people who are actually going to absorb this are not the ones quoted in the October stories. They are the maintainers who got 45 reports before lunch and have four hours each to give. The industry’s next decade will be decided by whether it figures out how to pay for those afternoons, or whether it keeps pretending that finding the bug was ever the hard part.

It was not. Fixing it was. It still is.
