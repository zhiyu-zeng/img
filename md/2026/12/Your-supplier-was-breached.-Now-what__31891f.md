---
title: Your supplier was breached. Now what?
source: https://www.eset.com/blog/en/business-topics/prevention-and-awareness/supplier-data-breach-response/
source_host: www.eset.com
clip_date: 2026-12-22T01:05:24+08:00
trace_id: 2c36ec65-935e-4fec-b56a-d1d0509840d7
content_hash: 5f83b75ed50c317a9e7556946cc710c105cbc1a61996aa7bb6bb0884d0921a83
status: synced
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-813a-8931-c1b0ff0ebb68
ioc: null
---

The setup: You work for a small B2B Security-as-a-Service (SaaS) developer firm and just got an email from one of your suppliers saying their software stack got compromised recently, with breached data containing some of yours. While an investigation is underway, there’s no mention of just how affected you are: no mention of leaked IP, employee credentials, or related information.

At this point, you might assume the worst. The wait is excruciating. However, the worst move is to respond in a moment of passion, such as by forcefully engaging with the affected supplier and pushing them to give you preemptive results. The thing is, this supplier had likely been dependable up until now, and really, a breach can happen to anyone.

So, what should you actually do? Our five-step guidance can help you respond while your supplier investigates. Read on to discover more.

> **Key points of this article**:
> 
> -   Supplier breaches can affect your data, accounts, systems, integrations, and services, so the first step is to verify the notice and map the relationship and exposure from your side.
> -   An effective response combines proportionate protective action with investigation, helping contain confirmed risks without needlessly disrupting unaffected operations.
> -   Clear communication, reliable records, and a post-incident review can turn a supplier breach into stronger access controls, dependencies, procurement decisions, and future resilience.

## Trouble travels

During the [MOVEit attacks of 2023](https://www.techradar.com/pro/security/the-moveit-breach-may-well-have-been-the-biggest-cyberattack-of-the-year), attackers exploited vulnerabilities in the file-transfer software to steal information from organizations around the world, offering a modern example of how far supply-chain attacks can reach. Worse yet, some of the victims were themselves suppliers or service providers, extending the consequences to businesses even further down the chain.

And yes, there are several ways a supplier incident can reach your business. For example:

-   Customer records could be exposed in a hosted application.
-   A compromised support account could provide access to your environment.
-   An unavailable service could interrupt work even where no data theft has been confirmed.

Regarding our intro story, it could be that one of our firm’s cloud suppliers got breached, so really, trouble can come from all directions.

These risks are compounded by today’s anything-as-a-service (XaaS) landscape and the growing use of AI coding tools, which can introduce [unforeseen elements](https://www.computerweekly.com/news/366651377/Are-AI-coders-more-trouble-than-theyre-worth) into codebases and create additional vulnerabilities. In other words, expect more trouble in the future.

## Step one: Verify the notice

Now, before you do anything, the first good step is to verify that breach notice. In an age where [homoglyph attacks](http://www.eset.com/blog/en/business-topics/cloud-and-application-security/phishing-is-now-more-dangerous-than-ever-businesses-need-new-tools/#obfuscation-techniques) and [spearphishing](https://www.eset.com/blog/en/business-topics/threat-landscape/what-is-spearphishing-eset-research/) are so widespread, [no email should be trusted](https://www.welivesecurity.com/en/scams/data-breach-alert-might-be-trap/) based on one or two reads or an attachment that might say: “Read this.”

Playful exaggeration aside, start by confirming that the notification is genuine through a channel you already trust, like placing a call to the supplier’s account manager.

> During said call, you could ask the supplier to identify what’s affected, the relevant period, and which of your accounts or records are involved. Where it cannot yet confirm the scope, ask what remains under investigation and when it expects to provide another update.

Once you’ve verified the notice, it’s time to start your own incident response. Name an owner, a person who should track, coordinate, and make sure that important incident-related updates reach the right people.

Put differently, try to avoid incessantly long email and Teams comment chains where the responsibility is on everyone, but also, no one. Who this might be depends on your organization’s structure: an IT manager or external security provider may coordinate the response in a smaller business, while a larger organization may have a designated incident lead working under the CISO’s oversight.

> **How much does an initial notice say?**
> 
> Initial breach notices are usually rather vague. They’re a reflection of an incomplete investigation, after all. So, oftentimes, they include basic details like what happened, how, some basic mitigations, and a promise for a follow-up.

## Step two: Map the exposure

There’s a lot that can be done on your end to verify the likely impact radius of a supplier breach. So even while your partner’s investigation is ongoing, you can:

1.  Map the relationship
2.  Establish what sort of data the supplier holds
3.  Verify the supplier’s access rights in your systems (if applicable)
4.  Reconfirm your set expectations regarding the supplier’s delivery

This way, you can set a simple working record that confirms the terms, identifies what remains unknown for the supplier, and maps the actions you can take to secure your systems for any likely fallout, with haste.

## Step three: Match protective action to exposure

Responding to a supplier breach differs from handling a breach of your own systems, although those systems may also be at risk. Except here you can still take some preventive steps while the supplier investigates. Doing so proportionally, matching your response to your likely exposure, can easily save you time and effort.

Here are a few suggested areas to check and strengthen:

### Accounts and credentials

Start with accounts linked to the affected supplier or service. If passwords may have been exposed, reset them and check whether the same credentials were reused elsewhere in your business. Also, review active sessions and revoke those that could allow continued unauthorized access, as a password change alone may not end every existing session.

Where available, check sign-in records for unfamiliar activity and review whether the affected accounts still need their current permissions. There, prioritize privileged accounts and enable multifactor authentication wherever possible.

### Connected systems and supplier access

Next, check how the supplier connects to your environment:

-   **Identify the connections**, including integrations, service accounts, API keys, and remote support access.
-   **Establish what each connection can access** and whether it falls within the suspected scope of the incident.
-   **Check dependencies before making changes**. Identify which workflows rely on the connection and agree on a safe workaround.
-   **Address credible risks**. Work with the relevant owners to restrict or temporarily suspend access or rotate potentially exposed keys and tokens.
-   **Keep relevant logs** so your team can investigate possible misuse and support future resilience efforts and compliance-related tasks.

### Personal or confidential business information

If the supplier holds personal data, source code, or other confidential business information, establish which records may be involved and what their exposure could mean for your business and those affected. Bring in the relevant legal, privacy, and business teams early to assess contractual commitments and any applicable notification obligations, including under [GDPR](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/gdpr-breach-cost/) or [NIS2](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/nis2-eu-cybersecurity-explained/) where relevant. Above all, do not assume that the supplier’s notification fulfills your own responsibilities.

At the same time, involve your communications colleagues, such as Public Relations (PR), as early as possible so they have enough time to prepare for potential external communications. Coordinate closely on what can be shared externally, clearly separating confirmed exposure from information still under investigation.

### Billing and commercial data

If needed, alert your finance team if the affected supplier holds invoices, payment details, or commercial correspondence. That information could make a [fraudulent payment request](https://www.eset.com/blog/en/business-topics/threat-landscape/what-is-business-email-compromise-bec/#how-a-bec-attack-works) look convincing, especially if it refers to a genuine order or outstanding invoice.

Verify every request to change bank details or redirect payments through an established contact person, rather than via details supplied in the request itself. However, if a suspicious change has already been processed, contact your bank promptly and preserve the relevant correspondence for investigation.

## Step four: Avoid unnecessary disruption

Continuing from above, every resilience-related decision has operational consequences. You’re actively dedicating IT resources (small companies especially) to security; therefore, something will have to go on ice. Or will it?

Again, it’s a question of proportionality. Before doing anything rash, such as suspending a technology integration or moving to an alternative service, you must have the implications mapped, including needed workarounds. For example, moving sensitive files into a personal email account because the approved transfer service is unavailable can create another problem while the first is still being investigated.

The MOVEit response illustrates why protective action, and investigation, must go hand in hand. At the time, [ESET advised organizations](https://www.eset.com/blog/en/business-topics/threat-landscape/moveit-vulnerabilities-navigation/) to patch the vulnerability while also checking for indicators of compromise and reviewing logs for possible data theft. So, while fixing a weakness can prevent further exploitation, only an investigation is able to establish whether damage has already occurred.

That difference matters greatly for continuity, as it allows organizations to protect affected systems without needlessly disrupting unaffected operations.

## Step five: Communication is key

What often gets forgotten in the conversation regarding incident response is that beyond legal, there’s also a massive role for PR. Since there’s a high likelihood that employees and customers may hear about a supplier incident before your business has a chance to do anything, PR exists to brave the waves and set the stage for your response. You really don’t need a perfect explanation; an initial factual update is often sufficient while the investigation continues.

In it, include:

-   What has been confirmed
-   What your company is doing about it at the moment
-   Whether the recipient of said response needs to do anything
-   A clear indication of when and where the next update might come

Note: Avoid making claims that are based solely on assurances from the supplier’s side. You need to draw your own short conclusion. Also, don’t misdirect. A statement that systems are secure again does not automatically resolve any open questions, and in case that’s not true, you could face possible regulatory penalties or legal action.

> **Hold your horses**
> 
> PR should not get ahead of the investigation. The pressure to reassure stakeholders can be intense, but premature claims can create a second crisis. Blackbaud Inc., for example, said attackers had not accessed certain sensitive data, only to later discover they had. The SEC ultimately imposed a $3 million penalty over [misleading disclosures](https://www.sec.gov/newsroom/press-releases/2023-48).

Beyond this, keep every single notice and correspondence in a specific archive. Such records will make it easier for future audits, but also for lessons learned, since [every incident serves to boost resilience](https://www.eset.com/blog/en/business-topics/compliance-and-regulations/incident-response-survival-steps/) in some way.

## After the final update

Eventually, the supplier will announce that its investigation has concluded. However, before closing your own response, check that the findings answer the questions relevant to your business and that agreed actions have been completed.

Then, look beyond the breach itself. Did the supplier provide timely and useful updates, explain the impact on your business, and follow through on its commitments? Was their final report informative enough? Bring that experience into the next renewal or procurement discussion. Price and features matter, but so does knowing what support your business can expect when something goes wrong.

> Smaller organizations may not have all this expertise in-house. Visibility across accounts, systems, and supplier connections, combined with access to incident-response and security specialists, can help them identify where action is necessary, and avoid disrupting unaffected operations.
> 
> A platform such as [**ESET PROTECT**](https://www.eset.com/us/business/protect-platform/) and its [**ESET MDR**](https://www.eset.com/us/business/services/managed-detection-and-response/) security service can help bring these capabilities together in one place.

## Conclusion

A breach notice is an uncomfortable way to discover how much your business depends on another organization. So, turn that experience into practical improvements before the next email arrives.

Sure, you cannot control every supplier’s security, but our article’s five steps can help you make your own business better prepared to assess the impact and act faster and with more confidence when the next notice arrives.

## FAQ: Supplier breach notice steps

**What should you do first after receiving a supplier breach notice?**

Verify that the notice is genuine through a trusted channel, such as a known account manager or established support contact. Then ask what happened, when it occurred, what data or services may be affected, and when the supplier expects to provide its next update.

**How can you assess your exposure while the supplier is still investigating?**

Map the relationship from your side. Identify the data the supplier holds, the accounts and access rights it has, the systems and integrations it connects to, and the services your operations depend on. Record what is confirmed, what remains unknown, and which actions are available to you.

**Should you immediately disconnect a breached supplier?**

Not necessarily. Restriction or disconnection may be justified when evidence indicates a serious risk, but indiscriminate action can disrupt essential services and encourage unsafe workarounds. Assess the exposure, operational consequences, and available alternatives before making the change.

**How can an organization respond without unnecessarily disrupting operations?**

Apply proportionate controls to the accounts, systems, data, and integrations most likely to be affected. Pair remediation with investigation so that stronger containment measures are directed by evidence, allowing unaffected operations to continue where it is safe to do so.

**What should an initial communication about the incident include?**

State what has been confirmed, what the organization is doing, whether employees or customers need to take action, and when the next update will be provided. Avoid repeating unverified assurances or claiming that systems are secure before the evidence supports that conclusion.

**When can you close your response to a supplier breach?**

Close the response only after the supplier’s findings answer the questions relevant to your business and your own agreed actions are complete. Use the final review to remove unnecessary access, update contacts and workarounds, document lessons learned, and reconsider whether the supplier relationship still meets your resilience needs.
