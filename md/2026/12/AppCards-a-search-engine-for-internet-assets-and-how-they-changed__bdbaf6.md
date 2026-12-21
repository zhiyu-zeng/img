---
title: "AppCards: a search engine for internet assets and how they changed"
source: https://blog.ostorlab.co/appcards.html
source_host: blog.ostorlab.co
clip_date: 2026-12-21T18:52:58+08:00
trace_id: 578eaf68-8031-4b1b-b039-5ce0e18b3b3a
content_hash: 75eee7c833acbabd3cde4c7b64bd465268f360caf994874a0aa12280964279fc
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43d75244-d011-81f5-a035-fb7e4880ec53
ioc:
  cves:
    - CVE-2021-44228
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f38cdecadee8d709.png)

**AppCards is a free search engine for internet assets and how they changed.** Search a domain, IP, ASN, mobile app or CVE and see what it is today plus every change behind it. A DNS lookup answers in a second: today, one address. Ask where that domain pointed two years ago, or on which day it changed, and the answer is usually gone, because a lookup only tells you about the moment you ask.

The past is often the part that matters. An alert is a month old. A certificate was replaced. A server moved to another network. To judge an asset you need to know what it is today and what it was before.

Today we are opening [AppCards](https://appcards.ostorlab.co/?utm_source=blog&utm_medium=referral&utm_campaign=appcards-launch&utm_content=launch-article).

## What a lookup of today does not keep

-   **Only the present.** Most lookups answer for the moment you ask. Yesterday's record is not kept.
-   **One layer at a time.** A registration lookup knows nothing about certificates. A DNS tool knows nothing about the apps that call a host.
-   **No trail.** Copied output rarely says which source produced it or when.
-   **No shared result.** Two people checking the same asset repeat the same work and may read different values.

## What AppCards is

**AppCards is a free public search engine that shows what is publicly known about an internet asset today and how that data changed over time.** Enter a domain, an IPv4 or IPv6 address, an ASN, an Android, iOS or HarmonyOS app, or a CVE. You get one card plus a timeline to go back through its earlier days.

A card younger than 24 hours opens directly from the stored collection. If the asset is new, or the card is older than 24 hours, collecting its public data typically takes under 2 minutes, and the card is then shared with every later visitor.

```
  search an asset ──▶ its card today ──▶ go back in time ──▶ see what changed
   domain, IP, ASN,     what is known      pick an earlier     added, removed
   app or CVE           and its source     day                 or changed
```

Three things hold for every card:

-   **History that is kept.** Each collection is stored, so you can open the card as it was on an earlier day and see what was added, removed or changed.
-   **A source on every value.** Each section says where its data came from and when it was observed.
-   **Shared facts only.** A card never shows who asked for it, and never contains anything from a customer's own scans.

## Follow one domain back in time

Take our own domain. Open [https://appcards.ostorlab.co/cards/domain/ostorlab.co](https://appcards.ostorlab.co/cards/domain/ostorlab.co). Today it resolves to one address, and the timeline on the card runs back to 2015.

Pick a day in 2018 on the timeline. The card reloads as it was on that day, and the address record shows a different address: `5.196.22.220`.

Now step forward, change by change. On 4 July 2019 the card marks that address as removed and `164.132.45.228` as added. That is the day the domain moved. The URL carries the day, so the view can be pasted into a ticket and the next person sees the same record: [https://appcards.ostorlab.co/cards/domain/ostorlab.co?at=2019-07-04](https://appcards.ostorlab.co/cards/domain/ostorlab.co?at=2019-07-04).

> Values as shown on the card on 14 December 2026.

## What an app, IP, ASN or CVE card shows

**Mobile app card.** Search a Google Play or App Store app by name, or enter its id, for example [https://appcards.ostorlab.co/cards/android/com.whatsapp](https://appcards.ostorlab.co/cards/android/com.whatsapp). The card shows the store page, the package and its signing certificate, the data the store listing declares next to the data the code can reach, permissions, libraries and SDKs, and the servers named in the code. Each server links to its own domain or IP card.

**IP address and ASN cards.** Open [https://appcards.ostorlab.co/cards/ip/8.8.8.8](https://appcards.ostorlab.co/cards/ip/8.8.8.8). The card shows who is behind the address and where it is, the ranges it belongs to, the network that announces it, the names that resolve to it, the apps whose code calls it, the public lists it appears on, and the services public records attribute to it, taken from the source the section cites rather than from any scan of the host. The network links to its ASN card, for example [https://appcards.ostorlab.co/cards/asn/15169](https://appcards.ostorlab.co/cards/asn/15169), with its announced ranges, RPKI status and peers.

**CVE card.** [https://appcards.ostorlab.co/cards/cve/CVE-2021-44228](https://appcards.ostorlab.co/cards/cve/CVE-2021-44228) shows the description, CVSS scores and vectors, the weakness, the EPSS exploitation probability with its 30-day trend, the CISA KEV entry when there is one, affected products and versions, vendor fixes, references and the NVD change history.

## What each card covers

| Card | Sections |
| --- | --- |
| Domain | Website, timeline, infrastructure, email, reputation |
| IP address | Who and where, address space, names and apps, what it runs, reputation |
| ASN | Identity, address space, connectivity |
| Android and iOS app | Store page, maker and build, your data, device access, inside the code, network |
| HarmonyOS app | AppGallery store listing |
| CVE | Overview, affected products, references, history |

## What AppCards does not do

-   It covers public assets only. Private and reserved addresses, networks and names are refused.
-   Public cards are built from passive checks on public data; AppCards runs no port scan and no vulnerability check. Those run in the Ostorlab platform, on assets their owner has verified there.
-   It gives no security score or verdict on a company.

## Questions and answers

**Is AppCards free?**  
Yes. There is no account and no plan.

**Which assets can I search on AppCards?**  
Domains, IPv4 and IPv6 addresses, ASNs, Android apps on Google Play, iOS apps on the App Store, HarmonyOS apps on AppGallery, and CVE ids.

**Where does AppCards get its data?**  
From public sources such as domain and IP registries, DNS, certificate transparency logs, routing data, app store listings, the app packages the stores publish, NVD, FIRST EPSS and CISA KEV. Each section of a card names its own source.

**How fresh is an AppCards card?**  
Each section shows when it was observed. A card younger than 24 hours opens directly from the stored collection; once it is older than that, opening it starts a new collection, typically finished in under 2 minutes, and the earlier values stay in its history.

**How far back does AppCards history go?**  
It depends on the asset. AppCards records changes from the first time a card is built. For domains and IP addresses, it also loads older public records where they exist, such as past certificates, DNS records and web archive snapshots, so their timelines can run back years. A mobile app's timeline starts with its first card.

**Does AppCards scan my servers?**  
No. AppCards never touches a host. Public cards are built from passive checks on public data, and no port scan or vulnerability check runs from it. Active scans run in the [Ostorlab platform](https://ostorlab.co/?utm_source=blog&utm_medium=referral&utm_campaign=appcards-launch&utm_content=launch-article), on assets their owner has verified there.

**Can anyone see that I searched for an asset on AppCards?**  
No. A card never shows who asked for it.

**Is AppCards the same as App Vetting in the Ostorlab platform?**  
No. App Vetting is part of the platform and scores mobile apps. AppCards is a separate public site that shows public facts and gives no score.

## Try it

Go to [appcards.ostorlab.co](https://appcards.ostorlab.co/?utm_source=blog&utm_medium=referral&utm_campaign=appcards-launch&utm_content=launch-article), search one of your own domains, and go back through its timeline. No account is needed. The site is available in English, French, Spanish, Chinese and Japanese.

When you need active testing of your own assets, such as mobile app scans, web and API scans or attack surface monitoring, that is what the [Ostorlab platform](https://ostorlab.co/?utm_source=blog&utm_medium=referral&utm_campaign=appcards-launch&utm_content=launch-article) is for.
