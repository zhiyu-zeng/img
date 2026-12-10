---
title: Back Button
source: https://www.rapid7.com/blog/post/ai-fraud-stolen-data-strengthening-christmas-scams
source_host: www.rapid7.com
clip_date: 2026-12-11T02:56:54+08:00
trace_id: 2e44b691-d8d4-4632-87e1-6f0f9655d65f
content_hash: 8565206b2b63059ab90c013e3ff68e7ac5bcee0933af086d2e97d19b77d2e949
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43275244-d011-81a3-a26a-d2b647e3d276
ioc: null
---

This post isn’t really for cybersecurity professionals. You’ve seen all of this before, and you’ll probably spend half of December explaining it to relatives anyway. It’s for everyone else, because Christmas is better spent arguing over dinner plans than arguing with the bank after a very convincing “booking verification” message turns out to be fraud.

Names, email addresses, phone numbers, loyalty details, travel dates, and booking histories give scammers enough real context to make a message feel familiar, while generative AI makes it easier to turn that information into polished, personalized content quickly and at scale. With good data, good timing, and better automation behind it, a fraudulent message can land in the middle of an already busy December looking remarkably similar to the genuine updates, offers, and confirmations people are expecting.

Recent incidents have put more customer information into circulation at exactly the point in the year when people are receiving more legitimate communication from retailers, couriers, travel companies, and payment providers. [Woolworths](https://www.theguardian.com/business/2026/dec/09/woolworths-customers-refunded-for-online-orders-amid-second-cyber-attack-this-month) said information relating to as many as 14 million customers may have been accessed, potentially including names, addresses, email addresses, phone numbers, dates of birth, and Everyday Rewards numbers. Days later, data claimed to include more than 10 million Woolworths customer records was reportedly being offered for sale online, while Woolworths said payment information, passwords, and transaction histories were not part of the affected database.

## How stolen customer data becomes convincing Christmas fraud

Data breaches are often discussed in terms of what was taken, with names, email addresses, phone numbers, dates of birth, loyalty numbers, and booking histories sometimes treated as less serious than passwords or payment information. For someone trying to impersonate a business, however, those details can provide exactly the context needed to make a fraudulent message feel legitimate.

That risk became very tangible when a Rapid7 employee recently received a WhatsApp message containing their name, the hotel they had booked, their arrival and departure dates, and the booking reference, before asking them to “verify” the reservation through a link. The message arrived a few weeks after reports of a possible cybersecurity incident involving Iberostar, which had warned customers that unauthorized parties may have accessed information linked to hotel bookings, including names, email addresses, stay dates, and properties booked. The full scope and route of the reported compromise had not been confirmed publicly.

![Copy\_of\_Untitled\_Design\_(2358\_x\_2556\_px).png](https://www.rapid7.com/cdn/images/blt9cc4cdb8002e9b2b/6b1984649759bacdda710d1b/Copy_of_Untitled_Design_\(2358_x_2556_px\).png)

With that level of detail in hand, a scammer does not need to guess whether someone has a hotel booking, where they are staying, or when they are due to arrive. The message can be built around something real, which gives the recipient fewer obvious reasons to question it and makes the request itself the part that deserves closer scrutiny.

“On its own, a name and an email address look harmless. Add a booking reference, the hotel and the arrival date, and the scammer no longer has to sell you a story, because you already believe it. The message is built around something real that you were expecting. December makes it worse, because we're all waiting for parcels, refunds and travel confirmations, and we click faster. AI removes the old giveaways like clumsy spelling and awkward phrasing, and it lets one stolen dataset become thousands of personalized messages in any language. So how professional or personal a message looks tells you very little. Look at what it asks you to do. If you didn't start the contact and it wants you to verify, pay or log in, open the company's app or website yourself, or call the number on your booking. Breached data gives the attacker the opening line, and you decide what happens next." Christiaan Beek, VP of Rapid7 Intelligence

![Rapid7](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/10/f89feb53c668b828.svg)

## How AI makes holiday scams easier to personalize and scale

Generative AI has reduced the time and effort required to turn stolen information into convincing communications, particularly when criminals are working with large datasets containing customer names, contact details, booking histories, or loyalty information. Those records can be used to generate personalized messages, translate them into different languages, match the tone of the company being impersonated, and produce polished content without many of the spelling mistakes or awkward phrases people have traditionally associated with scams.

The same tools can also help create convincing websites, images, customer service responses, and increasingly realistic voice content, allowing one dataset to support several different forms of fraud. The information provides credibility, while AI helps criminals process and reuse it at a scale that would previously have required far more manual effort.

## Recent cyberattacks can fuel follow-on scams long after the breach

A steady stream of cybersecurity headlines over the past few days has included Nestlé investigating a possible cybersecurity incident after two separate extortion groups [published claims](https://rakeshkrish.medium.com/nestle-targeted-by-emperador-the-cabal-ransomware-c5a8b3bf2abc) relating to the company within days of each other, Woolworths taking online services offline while investigating further suspicious activity following its customer-data breach, and LG Energy Solution suspending production across factories globally after detecting an external cyberattack. The groups targeting Nestlé have alleged access to corporate, employee, and customer information, although Nestlé has not confirmed the scale or nature of the claimed data theft.
