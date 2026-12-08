---
title: "The Name Becomes a Number: How Data Brokers Turn Pseudonyms Into a Legal Loophole"
source: https://garrettstimpson.ca/posts/2026/12/07/data-broker-id-substitution-loophole/
source_host: garrettstimpson.ca
clip_date: 2026-12-09T01:41:20+08:00
trace_id: f653e220-aa16-48d8-9036-8c48c8bef181
content_hash: 15d368087c3c3e32ccd3049666ac2165d9c282372ef952919508d03ccf69c817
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
notion_page_id: 43075244-d011-81a0-af5f-ea7e901e6197
ioc: null
---

There is a specific move in the data broker playbook that deserves more attention than it gets. A broker holds a profile on you: your name, your address, your income bracket, your purchase history, your health interests, your kids’ ages. Then, before selling that profile, the broker deletes your name and replaces it with an identifier: a hashed email, a device ID, a “RampID”, a “Universal ID”. The pitch to buyers is that the data is now pseudonymous, privacy-safe, and clean of regulated personal information. The pitch to regulators, when they come asking, is that the broker can no longer tell who you are, so privacy laws should not apply.

The catch is that the identifier is not anonymous in any meaningful sense. It is a key. The broker, or the broker’s identity graph, can reverse it back to your name in one lookup. The people who are completely unaware of this arrangement are the data subjects themselves, the one party the laws were written to protect.

## The legal frame, briefly

Under the GDPR, “personal data” is any information relating to an identified or *identifiable* natural person (Art. 4(1)), and Recital 26 says it does not matter whether identification is direct, via the name, or indirect, via an identifier. Pseudonymization is defined at Art. 4(5): replacing name and other identifiers with a pseudonym, while keeping a mapping key somewhere so re-identification remains possible with additional information. The GDPR treats pseudonymized data as personal data. That has been the orthodox reading since 2018.

In the US, the CCPA/CPRA defines personal information to include anything that is “reasonably capable of being associated with” a particular consumer, and it explicitly lists “identifiers such as a unique personal identifier, online identifier, IP address, email address”. Hashed emails and device IDs are squarely inside that definition. The state laws that followed, in Virginia, Colorado, Connecticut, Texas and elsewhere, copied the same “reasonably linkable” logic.

So the law is not obviously confused. The confusion is manufactured, and it is manufactured at the layer where the identifier lives.

## The trick, concretely

Here is the pattern, stripped to its essentials.

1.  The broker ingests your raw identity data from loyalty programs, warranty cards, data-management platforms, app SDKs, public records scrapes, and other brokers.
2.  It normalizes your email (lowercase, trim) and hashes it, typically with a plain unsalted SHA-256. The resulting hex string is a “hashed email” or HEM.
3.  It sells audience segments keyed on the HEM, or on a proprietary wrapper like a RampID (LiveRamp’s resolved identifier) or ID5’s Universal ID.
4.  When an advertiser wants to know who actually converted, or wants to match the segment back to a customer list, the identity graph resolves the HEM or ID back to a person, because the graph holds the mapping. That is the entire business model of identity resolution: the ID is valuable *because* it reverses.

Hashing is where the sleight of hand is thickest. A cryptographic hash is one-way in the mathematical sense, so brokers describe HEMs as irreversible. But email addresses are not high-entropy secrets. They come from a small, guessable space: first name plus last name plus a handful of major domains. Anyone who wants to reverse a HEM does not break SHA-256, they hash the guesses and look up the match. LiveRamp itself, in its own published material on hashed emails, concedes the point: HEMs offer “perceived privacy” rather than actual anonymity, because they are deterministic, stable identifiers that can be matched and re-associated. The perceived privacy is the product being sold.

Device IDs and mobile ad IDs are even weaker as pseudonyms. A MAID is a stable per-device identifier. It is not a pseudonym for a person in any real sense; it is a handle for a person’s pocket. Tying a MAID to a household and then to a name is a solved problem that entire companies exist to perform.

## Why the trick works against the law

The reason this survives contact with regulators is structural, not technical.

**Jurisdictional arbitrage.** A broker operates from a state or country with no comprehensive privacy statute, or with one that lacks a private right of action. The data it holds on residents of Virginia or Brazil never physically sits anywhere with a strong regulator attached. Cross-border enforcement against a data broker is slow, diplomatic, and rare, so the default outcome is that the broker simply never receives the DSAR it was supposed to honor.

**The “we cannot identify them” defense.** When a regulator does come knocking, the broker points at the ID column and says: this row is not about an identifiable person, so the deletion request, the access request, and the accuracy complaint all dissolve. The burden of proof then lands on the individual or the regulator to demonstrate re-identifiability, which requires evidence that sits inside the broker’s own systems. It is a defense that is expensive to defeat by design.

**The perspective dodge.** This is the part that got a genuine legal upgrade recently, and it deserves its own section.

## The 2025 CJEU ruling: a door left ajar

In September 2025, the Court of Justice of the European Union decided EDPS v Single Resolution Board (C-413/23 P), and pseudonymization lawyers have been arguing about it since. The ruling affirmed that whether pseudonymized data counts as personal data depends on the *perspective* of the party holding it. If a recipient genuinely cannot use the pseudonymized data to identify anyone, and cannot reasonably get the key, then from that recipient’s perspective the data may not be personal data at all. But for a controller who holds the identification key, the same data remains personal data with the full GDPR attached.

The court got the doctrine right: the party that can reverse the pseudonym cannot use the pseudonym as a shield. But read the incentive landscape it creates. A broker now has a court-sanctioned vocabulary for arguing that its downstream customers, the ones receiving ID-keyed segments, hold non-personal data, while the broker itself quietly remains the keyholder. The data subject experiences no difference whatsoever. Their profile is still sold, still matched, still reversed at the point of conversion. The ruling clarifies who is on the hook, but a broker structured as a keyholding middleman can use it to blur the question of whose data protection obligations apply to which slice of the pipeline.

The EDPB’s pseudonymization guidelines, issued the same year, walk a similar line: pseudonymization reduces risk but does not produce anonymity, and the keyholder’s position is decisive. That is the correct technical reading. The gap between the correct reading and the marketing copy is exactly where the industry operates.

## What reversal actually looks like

It is worth being concrete about how fast the “irreversible” ID becomes a name, because the whole legal argument rests on reversal being hard.

For a hashed email, reversal is a dictionary attack against a guess list. Billions of plausible name-plus-domain combinations can be hashed in advance on commodity hardware, and the lookup is instant. This is not a theoretical weakness; it is the reason the adtech ecosystem can match customer lists to audience segments at all. The same determinism that makes HEMs useful for matching makes them useful for de-anonymization. One property, two uses.

For a proprietary ID like a RampID or an ID5 Universal ID, reversal is not even an attack, it is a product feature. The ID is generated *by* an identity graph that exists to link identifiers to people and households. The “anonymity” of the ID is a matter of which contract tier you have purchased. LiveRamp’s own documentation describes RampID as persistent and people-based, which is another way of saying: it tracks back to a person, on purpose, at scale.

For a device ID, reversal runs through location history. A few nights of a device sleeping at one address is a home address; a home address is a name via public records. This chain has been demonstrated repeatedly in research and in enforcement actions, and it is why the FTC has spent years repeating that hashing and identifier-swapping do not anonymize data. The FTC’s position is blunt: a hashed identifier is still an identifier, and claiming otherwise in a privacy policy is a deceptive practice, not a compliance strategy.

## The asymmetry that makes it work

The uncomfortable truth underneath all of this is informational asymmetry. The data subject does not know which broker holds their profile, which ID was assigned to them, or that the ID exists to be reversed. They cannot submit a DSAR against an identifier they have never seen. Meanwhile the broker’s entire commercial proposition to buyers is that the ID resolves to a real person with real money and real habits. The same record cannot be “a person’s profile” on the sales deck and “non-personal data” in the compliance folder, but that contradiction is precisely what is being sold, and it works because the only party positioned to notice the contradiction is the party with no visibility into either document.

## What would actually close the loophole

-   Treat the keyholder as the controller, everywhere, without perspective games. The CJEU did this for the EU; the logic needs to be codified so that a broker cannot launder personal data by inserting a pseudonymizing hop in its own pipeline.
-   Regulate the mapping, not just the data. The re-identification key is the single point where pseudonymization becomes evasion. Access to the identity graph, and the ability to sell reversal as a service, is the thing that deserves scrutiny.
-   Kill the “perceived privacy” marketing. If an identifier is sold on the basis that it resolves back to a person, the seller has conceded identifiability in writing. Regulators should take those sales decks at their word.
-   Give data subjects a way to find their ID. If a broker must, on request, disclose which identifiers it holds for a person, the asymmetry collapses. A DSAR that returns “we hold no data about you, only ID 3f9a…” is not compliance, it is a refusal with better formatting.

The name-to-ID swap is clever engineering in service of a bad-faith legal theory: that a person stops being a person when you write their name in a different font. The 2025 CJEU ruling, properly read, says the opposite to the only party that matters here: if you hold the key, you hold the obligations. The next few years will show whether regulators enforce that reading, or whether the font change keeps working.

## References

-   CJEU, Case C-413/23 P, EDPS v Single Resolution Board, judgment of 4 September 2025
-   GDPR Arts. 4(1), 4(5), and Recital 26
-   EDPB Guidelines on pseudonymization (2025)
-   CCPA Cal. Civ. Code section 1798.140 (definition of personal information)
-   LiveRamp, “The Trouble with Hashed Emails (HEMs)” (on perceived vs. actual privacy of HEMs)
-   FTC enforcement statements on hashing and de-identification claims (Nomi, Everalbum, and subsequent policy guidance)
