---
title: The Wire Instructions Changed. Who Makes the Call?
source: https://garrettstimpson.ca/posts/2026/12/15/law-firm-wire-instructions/
source_host: garrettstimpson.ca
clip_date: 2026-12-15T20:57:05+08:00
trace_id: 8fa79660-4752-47da-8789-3843cdd1a949
content_hash: a8a5f2c180d4139d43f92e8b7fdcf21f7fdf40216d071f88bd2b9dd700675c26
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
notion_page_id: 43775244-d011-8175-9f25-dd1eb8cf9a33
ioc: null
---

My favourite detail in [Robert Breen’s free Agent Garrett lesson for law firms](https://ynteractive.com/content/agent-garrett-check-suspicious-wire-email-law-firm) is the reason the sender gives for asking the office not to call. They’re travelling. I’d believe that. I’d still hold the wire.

In the exercise, you’re Lena, the office manager at a fictional firm called Ostrander & Vale. A client is due to get their settlement on Friday. On Wednesday, an email arrives with new banking instructions. You want to get that money to someone who’s probably been waiting a long time for it.

Robert and his team at Ynteractive built a practice version of [Agent Garrett](https://agent.garrettstimpson.ca/), the security service I run. In about seven minutes you can listen to the narration, check the message, read the case and set up a watch on the firm’s website. You can do all eight steps without signing up or opening a real client file.

## The part I’d practise with a colleague

Here’s a twist I’d add if you’re doing Robert’s lesson with a colleague. Swap chairs halfway through. It’s Thursday morning, Lena’s off sick and you’re covering her desk. The lawyer handling the file asks whether Friday’s payment is ready.

Which of these notes would you want to find?

> Checked the email. Nothing came up.

Or this one?

> **Wire on hold.** The email asks us to change the destination account. We haven’t reached the client. The lawyer knows. Sam will call at 9 on Thursday using the number we verified when we opened the file.

The first note could be completely accurate. [LAWPRO describes a case](https://www.practicepro.ca/wp-content/uploads/2023/06/Wire-Fraudwatch-Factsheet-June-2023-AODA.pdf) where the instructions came from a law clerk’s genuine email account. The person who sent them could read the replies too.

I’d make sure whoever can release the money knows it’s on hold. Bring in the responsible lawyer and call the client on a number you verified independently of the email. Once you’ve established who you’re speaking with, ask whether they requested the change and verify the payee and banking details. If you can’t verify them, leave the hold in place. Ontario firms can keep [LAWPRO’s wiring funds checklist](https://www.practicepro.ca/practice-aids/checklists/wiring-funds-checklist/) beside the phone.

## How much of the file does Garrett need?

For that handoff, I wouldn’t give Garrett the email at all. I’d open a private chat and give our encrypted harness a small task with the client left anonymous. Here’s a version you can try as written.

> An email says the payee has changed banks and asks us to redirect a payment. The sender says they’re travelling. We’ve put the payment on hold and told the lawyer. We haven’t reached the payee. Draft a short handoff for a colleague. Separate what the sender claims from what we’ve verified. Leave blanks for who will call and when. Don’t contact anyone.

I’d fill in the blanks inside the firm’s own system. The draft needs no names, file number, dollar amount, bank details or signature block. Read it back carefully. If it says *the client changed banks*, it’s already gone a step too far. **The email says the client changed banks.**

The [harness](https://garrettstimpson.ca/posts/2026/12/07/agent-garrett-in-eight-slides/#5-the-ai-harness) controls which tools Garrett can use in your workspace. We [encrypt data in transit and at rest](https://garrettstimpson.ca/posts/2026/12/12/agent-garrett-encrypts-everything/). Your account still identifies you, and our hosted model processes what you type. That’s why I’d start with a blank message instead of pasting in a whole thread and trying to find every detail to delete.

When you do need to investigate, **Message checks** brings the evidence, warning signs and follow-up steps together in a private case. There’s a trade-off here. Leave out the sender’s domain and Garrett can’t check its history. Include it and an outside service may receive it. Names and phone numbers can also survive automatic filtering. Keep the original in the firm’s approved system and review [what the check shares](https://agent.garrettstimpson.ca/privacy) before deciding what your firm can submit.

## Why Robert ends on the firm’s website

Turn the call around. Your client gets an email that looks like it came from your office. They do exactly what you taught them and go looking for your phone number. What will they find?

On a site you manage, [Website Watch](https://garrettstimpson.ca/posts/2026/10/16/how-to-use-agent-garrett/#6-add-a-website-to-website-watch) can check for text you expect to see. I’d use the office number on the contact page. If it disappears, I want somebody to know. I’d also give clients a number to save when we first meet, so they already have it when a strange email arrives.

Robert, thank you for making this free and for adding the narration. I can show someone where every button is in the software I built. You gave them a desk to sit at, a Friday deadline and a client they don’t want to let down. That’s a much better way to teach it.
