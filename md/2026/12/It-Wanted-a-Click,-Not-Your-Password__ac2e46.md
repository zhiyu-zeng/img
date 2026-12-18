---
title: It Wanted a Click, Not Your Password
source: https://f4n6.co.uk/it-wanted-a-click-not-your-password/
source_host: f4n6.co.uk
clip_date: 2026-12-18T11:06:45+08:00
trace_id: a5a6cf0e-6b86-4bd3-846b-2107f4566bef
content_hash: c80ef8b9c616362b798bf4eb5b1191282e2df6a3284d82db95245783d8a2ca20
status: synced
tags: []
series: null
feed_source: f4n6·恶意软件分析
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43a75244-d011-81dd-8619-dbea688e035e
ioc: null
---

*Dissecting a Netflix-branded spam blast that impersonates a billing notice and launders its links through Google.*

I open junk mail for a living, so a "your Netflix payment failed" email normally gets triaged in about four seconds. This one survived longer because the From line was wrong in an interesting way. `Payment-Declined <dsbujxgzxupzdt.04782829939711@ibjwyd.7qphhi.9689rg.us>`. Three levels of random subdomain on a `.us`, and that whole domain has no A record and no MX. It exists only to send.

The body is the standard Netflix payment-failure template: red header bar, "Your Netflix Subscription Has Expired Today!", a Subscription ID of `F1020160-US`, and an "Update my payment details" button. Rendered with `<marquee>` and `<font>` tags. The CSS contains `border-width:px`, `border-radius: 12007px`, and a `font` tag carrying a `font-family` attribute, which is not a thing.

So: spam. The part that matters is what it does after you click.

## The envelope is wearing someone else's coat

The message reached Gmail through Sailthru. The relay chain in the headers runs `nj1-madbrick.flt` → `njmta-53.sailthru.com` → `dailybeast-a.sailthru.com` → `orgetter.shop` → `mx.google.com`. Sailthru is the Daily Beast's mail platform. The spammer is riding a publisher's sending reputation, not Netflix's, and not their own.

SPF passes, which means nothing. It passes for `evaluation-vectorization-dataset.learnhub1392.gravitself.com`, because the spammer controls that domain's DNS and said so. SPF answers "did this IP have permission to send for this envelope domain", not "is this sender trustworthy". Reporters keep conflating the two. Don't.

There is also ARC-Seal and ARC-Message-Signature with `d=google.com`, which trips people up: those signatures were added by Gmail on receipt. Google seals everything it accepts, including mistakes. It is a chain-of-custody record, not a verdict.

Two more tells sit in the part headers. `Content-Type: multipart/report; report-type=delivery-status`, except there is no `message/delivery-status` part inside; the parts are `multipart/related` and `multipart/alternative`. And one part declares `Content-Transfer-Encoding: 8bit+`, where the token should be `8bit`. Hand-assembled template, roughly tested.

## The click chain

Nothing in the email points at `netflix.com`, or at `divists.us.com`, or at anything meaningful. Every anchor and both images point at Google Cloud Storage objects.

```bash
http://storage.googleapis[.]com/cxwc015wc15w/ncxbnvwcb.html#/zerzrzer.html?syv=1x16b11a94f5cfed_vl_fresh...
http://storage.googleapis[.]com/redirect34/34.html#/96/8200/96248/UfotkdxQsM.jpg
```

Fetch the first one and it is a single line of JavaScript:

```javascript
document.location.href = 'http://azerzezra.divists.us[.]com/'+window.location.href.split('#')[1];
```

The second is the same trick with a different host, `outaster.uk.com`.

Walk the chain and it goes like this. `divists.us.com` returns 302 (hosted at 85.120.226.128, AS9009 M247, Bucharest) to `www.hr8aue4a.com/9H86SQ5/HHN93XK/?sub1=...&sub2=...&sub3=...`, which returns 204 No Content. Zero bytes. The image path resolves to a 3048-byte PNG behind a cheap cPanel box at GTHost Frankfurt.

![Click chain diagram: the email points at two Google Cloud Storage objects, which redirect by JavaScript fragment to a throwaway router domain. The router sends click tokens to an Everflow affiliate tracker returning 204 with no content, and unsubscribe tokens to an OptOutSystem preference centre. A second shim routes the only remote image to outaster.uk.com, which serves a 412 by 37 pixel PNG reading "Unsubscribe here".](https://storage.ghost.io/c/3c/c9/3cc9221c-3833-4967-a2f1-a72d36cbcaff/content/images/2026/12/diagram-click-chain-1.png)

Figure 1. Every hop observed in a live request. Dashed elements were not tested; the opt-out token shares the unsubscribe path by name only.Figure 1. Every hop observed in a live request. Dashed elements were not tested; the opt-out token shares the unsubscribe path by name only.

The shim is the clever part, and the reason this email is interesting at all. Gmail's image proxy and any link-reputation scanner see `storage.googleapis.com`, which is about as trusted as a domain gets. The actual host, a throwaway `.us.com`, rides in the URL fragment, and browsers never transmit fragments to the server. Google logs nothing, sees nothing, and the operator can swap hosts between blasts without touching the email. Two `document.location.href` one-liners and your reputation problem is outsourced to Google.

## The picture that says "Unsubscribe here"

The only remote asset in the message, the thing that proves somebody rendered it, is that image. It is not a logo.

```
file: PNG image data, 412 x 37, 8-bit/color RGBA
Content-Type: image/jpeg        (it is not a JPEG)
Last-Modified: Sun, 06 Dec 2026 09:02:49 GMT
```

Open it and it says *Unsubscribe here*, underlined. Four hundred and twelve by thirty-seven pixels of those two words, flattened into a graphic so no mail client can re-font it and no text scan can read it. The extension doesn't even matter: `UfotkdxQsM.png`, `UfotkdxQsM.jpg` and `unsubscribe.png` all return the same bytes, while a name the platform doesn't know 302s to `/index.html`. The domain behaves like a small, normal, British-looking website. That is the point of it.

## Where the money is

`hr8aue4a.com` is neither a host nor a landing page. Its root says `<title>Performance Marketing Platform</title>` and responses carry `x-eflow-request-id`: it is a custom-branded tracking domain on Everflow, an affiliate click tracker. The whole hop is ad-tech plumbing that advertises itself to nobody.

The money flow behind it is a closed loop: the address arrives without consent, the click leaves without a purchase.

Figure 2. Both loops are the product. The break is this specimen; the rest is the general shape.

Then look at the click parameters:

```
?sub1=rezrezrz__e4a057lb423a28bc77332
&sub2=yv0l2|M21unJj=|k4fhh|4fd0p7|1efcmjg||||LJy4|BT|1ddq7fl
&sub3=p3y2AzVkZJR5ATL1L2MyMS92oS9zpzImnUMfKmOfZwD=
```

`sub1` and `sub2` are affiliate attribution slots, the network's record of which mailer and which list segment earned the click. `sub3` base64-decodes to exactly 32 bytes, the shape of an HMAC-SHA256 signature binding those parameters so a middleman can't append his own `sub` and steal credit. This is not a hobbyist's mail merge.

I tested two of the click tokens, one of them never used before, with a full Chrome header set, a cookie jar and a referrer. Both ended at that 204. There is no HTML, therefore no form, therefore nowhere to type a password. The unsubscribe token (`1x1Uns…`) goes somewhere else entirely: `candlesoapferndiner.com`, an OptOutSystem preference centre. Also no login.

## The Return-Path is a confession

The envelope sender gives the game away:

```
Return@evaluation-vectorization-dataset.learnhub1392.gravitself.com
```

"dataset" is the word list brokers use for product. `learnhub1392` is one numbered hub in a series. `_vl_fresh` in the token refers to fresh data, as against aged. `gravitself.com` carries a wildcard certificate, an A record at 185.83.147.247 that answered nothing over HTTPS, and an MX pointing at itself. It shares Namecheap nameservers with `divists.us.com` and `outaster.uk.com`, so the sending identity and both landing hosts belong to one operator.

That numbering is the business model. Buy a dataset, send it from `learnhub1392`, and when the reputation sours, mint `learnhub1393`. Domain rotation spreads the complaints around so no single identity collects enough to get blocked. It is why the From line looks like a cat walked on the keyboard.

## What the tool got right, and where it drowned

I ran the message through a phishing-tracker pipeline seeded from the raw `.eml`. It parsed the RFC 5322 source, pulled 13 markers from the headers and body (several parsed deterministically, the rest model-extracted), generated 36 queries across urlscan, urlquery, SearXNG, certificate transparency and Wayback, and passed its own integrity checks.

It found 246 candidates, of which 245 were noise and one was a false high. The single high-confidence hit was `mymeta-orchestra.firebaseapp.com`, a "Welcome to Orchestra" login page with no relationship to Netflix, complete with a drafted takedown notice addressed to nobody.

The cause matters. The seed contained `storage.googleapis.com`, and pivoting on a shared multi-tenant domain is a trap. Every bucket on earth answers to that hostname, so the corpus filled with `stayhere`, `unicajaesbeta`, `wo-payments-prod-logo` and other strangers. The tool was correct and useless at the same time.

The other gap is structural. Passive OSINT cannot see the operator's actual infrastructure, because it exists only inside a JavaScript redirect. None of `divists.us.com`, `outaster.uk.com` or `hr8aue4a.com` appear in the corpus, because no scanner executed the one-liner. I added them by hand after walking the chain with curl. Any pipeline seeded from email should be told to resolve those shims, or its best IOCs never enter the corpus.

## Telling them apart

|     | Affiliate spam | Credential phishing |
| --- | --- | --- |
| Wants | a click, an open, a lead | a password |
| Domain naming | random words; brand appears nowhere in the URL | lookalike (`netflix-billing.com`) |
| Form | none, or an email signup | login form |
| Exit | tracker with `sub` params and an HMAC | `POST /login` to the attacker |
| Payoff | fractions of a cent per click | your account |

Phishing needs the URL bar to reassure the victim, so it buys lookalike domains. This blast hides its domains, so it buys throwaways and points at Google instead. The same instinct flags both, wrong brand on the envelope, but only one of them is asking you for something.

## Postscript

The funniest detail: the campaign is currently broken. Everflow returns 204 to its own clicks, so whoever pays per click is paying for traffic that lands on a blank page, and whoever pays per conversion has earned nothing from me. The creative is a fake Netflix notice, the destination is dead, and the unsubscribe link is a PNG of two words. A whole industry in one message.

No malware. No credentials. Just a business model, wearing a red header bar.
