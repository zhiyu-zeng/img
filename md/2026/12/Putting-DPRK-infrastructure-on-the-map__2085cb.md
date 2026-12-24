---
title: Putting DPRK infrastructure on the map
source: https://research.veryserious.systems/dprk-infrastructure-mapped/
source_host: research.veryserious.systems
clip_date: 2026-12-24T11:01:24+08:00
trace_id: e6fd36ad-86c9-4fc9-b46b-0514d52b6306
content_hash: d0ee40dd4bb786af41bc2442c31b4f91949574b7452feb696855f54740acd1f2
status: synced
tags: []
series: null
feed_source: Very Serious·威胁研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 44075244-d011-81a0-a5ad-d527f16cebe3
ioc: null
---

## The short answer

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e6d338a878902186.png)

Putting DPRK infrastructure on the map

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/177e3d80ba69875b.png)

The 63 servers we attribute to DPRK actors sit in Western commercial cloud: the United States (27), the United Kingdom (18), France (6), Germany (3), then the Netherlands, Finland, Japan, Russia, the UAE and Italy. The only Korean server is one LG DACOM box in *South* Korea, a Kimsuky host.

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/438d411e54aa07f1.png)

Putting DPRK infrastructure on the map

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ba5becbb5e11dd8.png)

Putting DPRK infrastructure on the map

By hosting network:

| #   | Network | Indicators | Servers | Carries |
| --- | --- | --- | --- | --- |
| 1   | Evoxt Sdn. Bhd. | 18  | 18  | UNC5342, PolinRider |
| 2   | Hivelocity | 10  | 7   | WaterPlum |
| 3   | RouterHosting / Cloudzy | 9   | 8   | WaterPlum |
| 4   | Tier.Net Technologies | 8   | 8   | WaterPlum, PolinRider, UNC5342 |
| 5   | Advin Services | 6   | 2   | OverLord |
| 6   | 1337 Services GmbH | 5   | 2   | UNC5342 |
| 7   | Cloudflare, Inc. | 4   | front (3) | Moonstone Sleet, OverLord |
| 8   | Hetzner Online | 4   | 4   | WaterPlum, UNC5342 |
| 9   | Virtuo | 3   | 3   | PolinRider, UNC5342 |
| 10  | M247 | 3   | 3   | WaterPlum |
| 11  | Amazon.com | 2   | 2   | PolinRider, WaterPlum |
| 12  | Google Cloud | 2   | 2   | Moonstone Sleet, PolinRider |
| 13  | LG DACOM | 1   | 1   | Kimsuky AI/LLM |

The Indicators column counts every domain and IP; the Servers column counts distinct boxes (one server, not the box plus every domain pointing at it). Ranked by distinct servers:

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dadd59b366638103.png)

Putting DPRK infrastructure on the map

Three findings:

1.  **Evoxt holds the most servers.** Counted as distinct servers, Evoxt (AS149440), a Malaysian budget VPS provider, carries 18 of the 63 DPRK boxes, the largest single origin concentration in the set, chiefly PolinRider and UNC5342. It is the most common choice when a campaign rents a raw box rather than a CDN front.
2.  **Cloudflare fronting is minimal.** Only 4 of the 106 DPRK domains sit behind Cloudflare: OverLord's `.ink` panels and two Moonstone Sleet names. The rest of the live domains resolve straight to raw budget-VPS boxes on Evoxt, Hivelocity, Cloudzy and Tier.net.
3.  **84 of the 106 DPRK domains no longer resolve.** Wiped repo domains, cleaned farm portals, typo domains that never existed. The dataset records DNS resolution, not server uptime, so it shows which domains are dead, not whether the servers behind them are still up.

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7706bd440861d4d2.png)

Putting DPRK infrastructure on the map

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4ef141320a93ab31.png)

Putting DPRK infrastructure on the map

![Putting DPRK infrastructure on the map](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6a47f0b1f7dd761b.png)

Putting DPRK infrastructure on the map

* * *

## How to read the dump

-   **Attribution.** Every indicator here is DPRK-attributed from veryserious investigations.
-   **Observation windows** are when *we* saw the indicator, not first or last activity. Domains created before we started watching show short windows.
-   **Status** for domains = live DNS resolution as of 2026-12-01/02. 84 of the 106 DPRK domains are NXDOMAIN, registered-then-dropped or expired. Registration does not equal resolution: several suspended/hold domains still exist at the registrar.

* * *

## Attributed Campaigns (DPRK)

### OverLord — 49 indicators

Forged-commit droppers + live console. Delivery via three GitHub repos; C2 resolved from a public GitLab dead-drop; infrastructure on Advin (both boxes) behind a Cloudflare panel.

| Indicator | Campaign(s) | Window (our obs) | Status | ASN / Hoster | Country | rDNS / resolves to |
| --- | --- | --- | --- | --- | --- | --- |
| `albedorb.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `animocacouncil.xyz` | OverLord | 2026-11-03.. 2026-11-03 | LIVE | AS22295 ADVIN - Advin Services LLC | United States | 208.84.100.64 |
| `api.chestsoi.ink` | OverLord | 2026-11-03.. 2026-11-03 | LIVE | Cloudflare (front) | Canada | 172.67.142.90 |
| `api.fallgganata.ink` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `api.gaganata.ink` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `aztecbuilders.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `boytalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `buildwithknexus.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `bullishtalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `celestiatalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `chestsoi.ink` | OverLord | 2026-11-03.. 2026-11-03 | LIVE | Cloudflare (front) | Canada | 172.67.142.90 |
| `d2stradeapp.ink` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `dashboard.gaganata.ink` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `dymensionhires.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `eignecloudhires.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `espresssotalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `fallgganata.ink` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `gaganata.ink` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `geoveral.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `groundvy.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `icagllmbt.space` | OverLord | 2026-11-03.. 2026-11-04 | LIVE | AS206216 ADVIN-AS Advin Services LLC | Germany | 193.160.32.10 |
| `initiatalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `inv2motus.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `inv2scroller.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `inv2surge.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `joinaxelar.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `joinfuel.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `lineahires.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `loadtrace.delivery` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `mantle2council.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `mercortalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `metiscouncil.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `minatalents.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `movementhires.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `nadirva.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `oslcouncil.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `pixelground.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `rdcouncil.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `ritualbuilders.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `ritualhires.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `shiptrace.delivery` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `somniabuilders.network` | OverLord | 2026-11-03.. 2026-11-03 | LIVE | AS22295 ADVIN - Advin Services LLC | United States | 208.84.100.64 |
| `soniccouncil.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `swathely.space` | OverLord | 2026-11-03.. 2026-11-03 | LIVE | AS22295 ADVIN - Advin Services LLC | United States | 208.84.100.64 |
| `terraverro.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `veriearth.space` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `workwithbera.xyz` | OverLord | 2026-11-03.. 2026-11-03 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `193.160.32.10` | OverLord | 2026-11-03.. 2026-11-03 | tracked IP | AS206216 ADVIN-AS Advin Services LLC | Germany | 193.160.32.10 |
| `208.84.100.64` | OverLord | 2026-11-03.. 2026-11-03 | tracked IP | AS22295 ADVIN - Advin Services LLC | United States | 208.84.100.64 |

### PolinRider — 16 indicators

Ethereum dead-drop campaign: npm wave (12 hijacked releases) + Python wave (375-repo loader). Stage host on Evoxt:443 plaintext; C2 rotated from the wallet ledger.

| Indicator | Campaign(s) | Window (our obs) | Status | ASN / Hoster | Country | rDNS / resolves to |
| --- | --- | --- | --- | --- | --- | --- |
| `23-27-13-72.ip.evoxt.io` | PolinRider | 2026-11-24.. 2026-11-24 | LIVE | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 23.27.13.72 |
| `260120.vercel.app` | PolinRider | 2026-11-29.. 2026-11-29 | LIVE | AS16509 AMAZON-02 - Amazon.com, Inc. | United States | 216.198.79.67 |
| `cdecli-agent.cdebase.dev` | PolinRider | 2026-11-06.. 2026-11-06 | LIVE | AS396982 GOOGLE-CLOUD-PLATFORM - Google… | United States | 35.231.104.87 |
| `1.5.75.75` | PolinRider | 2026-11-05.. 2026-11-06 | tracked IP | AS4725 ODN - SoftBank Corp. | Japan | 1.5.75.75 |
| `103.179.143.219` | PolinRider | 2026-11-05.. 2026-11-06 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 103.179.143.219 |
| `166.88.134.75` | PolinRider | 2026-11-05.. 2026-11-06 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 166-88-134-75.ip.evoxt.io |
| `166.88.73.46` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 166-88-73-46.ip.evoxt.io |
| `181.214.149.147` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 181.214.149.147 |
| `193.247.144.38` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 193-247-144-38.ip.evoxt.io |
| `23.27.13.135` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 23-27-13-135.ip.evoxt.io |
| `23.27.13.72` | PolinRider | 2026-11-05.. 2026-11-06 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 23-27-13-72.ip.evoxt.io |
| `23.27.20.187` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 23-27-20-187.ip.evoxt.io |
| `45.137.198.133` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS212477 ROYALE-AS RoyaleHosting BV | The Netherlands | hosted-by.royalehosting.net |
| `91.218.183.174` | PolinRider | 2026-11-29.. 2026-11-29 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 91-218-183-174.ip.evoxt.io |
| `95.135.181.151` | PolinRider | 2026-11-05.. 2026-11-06 | tracked IP | AS399486 VIRTUO - 12651980 CANADA INC. | France | 95.135.181.151 |
| `95.135.181.84` | PolinRider | 2026-11-13.. 2026-12-01 | tracked IP | AS399486 VIRTUO - 12651980 CANADA INC. | France | 95.135.181.84 |

### UNC5342 — 25 indicators

BSC dead-drops + ss\_\* RAT. Recurring Evoxt trio plus spot boxes; includes the fake SecurityTrails panel (see lookalikes).

| Indicator | Campaign(s) | Window (our obs) | Status | ASN / Hoster | Country | rDNS / resolves to |
| --- | --- | --- | --- | --- | --- | --- |
| `198-105-127-210.ip.evoxt.io` | UNC5342 | 2026-11-23.. 2026-11-23 | LIVE | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 198.105.127.210 |
| `23-27-202-27.ip.evoxt.io` | UNC5342 | 2026-11-23.. 2026-11-23 | LIVE | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United States | 23.27.202.27 |
| `cdn.node-js.dev` | UNC5342 | 2026-11-02.. 2026-11-03 | LIVE | AS210558 services-1337-gmbh 1337 Servic… | France | 2.58.56.142 |
| `ctx.chat` | UNC5342 | 2026-11-04.. 2026-11-04 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `manager.securitytrails.pro` | UNC5342 | 2026-11-02.. 2026-11-02 | LIVE | AS210558 services-1337-gmbh 1337 Servic… | France | 2.58.56.216 |
| `mgmt.securitytrails.pro` | UNC5342 | 2026-11-02.. 2026-11-02 | LIVE | AS210558 services-1337-gmbh 1337 Servic… | France | 2.58.56.216 |
| `node-js.dev` | UNC5342 | 2026-11-02.. 2026-11-02 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `securitytrails.pro` | UNC5342 | 2026-11-02.. 2026-11-02 | LIVE | AS210558 services-1337-gmbh 1337 Servic… | France | 2.58.56.216 |
| `135.181.231.25` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS24940 HETZNER-AS Hetzner Online GmbH | Finland | 135.181.231.25 |
| `136.0.9.8` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 136-0-9-8.ip.evoxt.io |
| `154.91.0.15` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 154.91.0.15 |
| `166.88.134.62` | UNC5342 | 2026-11-02.. 2026-11-06 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 166-88-134-62.ip.evoxt.io |
| `166.88.167.93` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 166-88-167-93.ip.evoxt.io |
| `166.88.4.2` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 166-88-4-2.ip.evoxt.io |
| `166.88.54.158` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 166-88-54-158.ip.evoxt.io |
| `181.214.149.148` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 181.214.149.148 |
| `198.105.127.210` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 198-105-127-210.ip.evoxt.io |
| `2.56.123.203` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP |     | United States | 2.56.123.203 |
| `2.58.56.216` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS210558 services-1337-gmbh 1337 Servic… | France | 2.58.56.216.powered.by.rdp.sh |
| `202.155.8.17` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS398256 AS-ULTAHOST - Ultahost, Inc. | United States | 202.155.8.17 |
| `23.27.13.43` | UNC5342 | 2026-11-02.. 2026-11-06 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 23-27-13-43.ip.evoxt.io |
| `23.27.20.143` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United Kingdom | 23-27-20-143.ip.evoxt.io |
| `23.27.202.27` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS149440 EVOXTSDNBHD-AS-AP - Evoxt Sdn.… | United States | 23-27-202-27.ip.evoxt.io |
| `89.19.222.25` | UNC5342 | 2026-11-02.. 2026-11-02 | tracked IP | AS202799 SYSECT SYSECT D.O.O. | Russia | 89.19.222.25 |
| `95.135.181.15` | UNC5342 | 2026-11-02.. 2026-11-06 | tracked IP | AS399486 VIRTUO - 12651980 CANADA INC. | France | 95.135.181.15 |

### WaterPlum — 79 indicators

Contagious Interview npm cluster. Hivelocity static-IP fleet + Cloudflare fronts + a Microsoft/socket.io lookalike layer.

| Indicator | Campaign(s) | Window (our obs) | Status | ASN / Hoster | Country | rDNS / resolves to |
| --- | --- | --- | --- | --- | --- | --- |
| `104.225.126.216.static.cloudzy.com` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `168.224.126.216.static.cloudzy.com` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `23-227-202-244.static.hvvc.us` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.202.244 |
| `23-227-202-52.static.hvvc.us` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.202.52 |
| `23-227-203-192.static.hvvc.us` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.203.192 |
| `23-227-203-204.static.hvvc.us` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.203.204 |
| `431163.monovm.com` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `54.167.88.167.static.cloudzy.com` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `658vowser.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `71.237.126.216.static.cloudzy.com` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `access.megainfo.store` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.202.244 |
| `aqrab.153.75.88.118.sslip.io` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS198983 TornadoDatacenter Joseph Hofma… | United Arab Emirates | 153.75.88.118 |
| `bekbpromo.info` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `elviscode.xyz` | WaterPlum | 2026-10-11.. 2026-10-11 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `etxhsocket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `ew2lv.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `ex5jg.cn` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `goldenmatch.pics` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.202.51 |
| `hip.fr-1.ibcs` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `jsonspack.com` | WaterPlum | 2026-10-11.. 2026-10-11 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `kxhinl3.ru` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `ldber.com` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `linuxsocket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `logsocket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `oneplah.com` | WaterPlum | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `ossocket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `paralead.net` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 216.126.225.104 |
| `paris-vpn.mooo.com` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS41745 FORTIS-AS Ilia Baikov | France | 45.140.167.218 |
| `public-announcement.qicnj.com` | WaterPlum | 2026-11-10.. 2026-11-10 | LIVE | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23.227.202.244 |
| `sizesocket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `sk4oh.ly` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `uvtu.tk` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `vuwoner.com` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `w2lv.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `wrdpaer.com` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x20code.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x20error.me` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x20form.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x20path.ru` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x20socket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x20x.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x22.app` | WaterPlum | 2026-11-09.. 2026-11-09 | LIVE | AS16509 AMAZON-02 - Amazon.com, Inc. | United States | 76.223.54.146 |
| `x22ari.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x22chrome.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x22firefofari.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x22opera.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x22socket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `x22vmn.app` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `zlfqocket.io` | WaterPlum | 2026-11-09.. 2026-11-09 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `138.201.125.58` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS24940 HETZNER-AS Hetzner Online GmbH | Germany | static.58.125.201.138.clients.your-server.de |
| `138.201.140.23` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS24940 HETZNER-AS Hetzner Online GmbH | Germany | static.23.140.201.138.clients.your-server.de |
| `144.172.104.196` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 196.104.172.144.static.cloudzy.com |
| `146.70.253.107` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS9009 M247 M247 Europe SRL | France | 146.70.253.107 |
| `147.124.202.210` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 147.124.202.210 |
| `147.124.202.213` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 147.124.202.213 |
| `147.124.202.225` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 147.124.202.225 |
| `153.75.88.118` | WaterPlum | 2026-10-11.. 2026-10-11 | tracked IP | AS198983 TornadoDatacenter Joseph Hofma… | United Arab Emirates | 153.75.88.118 |
| `153.75.89.4` | WaterPlum | 2026-10-11.. 2026-10-11 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | The Netherlands | 153.75.89.4 |
| `167.88.167.54` | WaterPlum | 2026-10-11.. 2026-10-11 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 54.167.88.167.static.cloudzy.com |
| `216.126.224.168` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 168.224.126.216.static.cloudzy.com |
| `216.126.224.220` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 220.224.126.216.static.cloudzy.com |
| `216.126.225.104` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 104.225.126.216.static.cloudzy.com |
| `216.126.237.71` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 71.237.126.216.static.cloudzy.com |
| `217.148.142.113` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS9009 M247 M247 Europe SRL | United States | 217.148.142.113 |
| `23.227.202.24` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-202-24.static.hvvc.us |
| `23.227.202.244` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-202-244.static.hvvc.us |
| `23.227.202.51` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-202-51.static.hvvc.us |
| `23.227.202.52` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-202-52.static.hvvc.us |
| `23.227.203.192` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-203-192.static.hvvc.us |
| `23.227.203.204` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-203-204.static.hvvc.us |
| `23.227.203.247` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS29802 HVC-AS - HIVELOCITY, Inc. | United States | 23-227-203-247.static.hvvc.us |
| `38.92.47.157` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 38.92.47.157 |
| `38.92.47.175` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 38.92.47.175 |
| `45.140.167.218` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS41745 FORTIS-AS Ilia Baikov | France | ib.systems |
| `45.43.11.199` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS397423 TIER-NET - Tier.Net Technologi… | United States | 45.43.11.199 |
| `45.61.150.31` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS14956 ROUTERHOSTING - RouterHosting LLC | United States | 31.150.61.45.static.cloudzy.com |
| `5.253.43.122` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP |     | Italy | 5.253.43.122 |
| `88.218.0.78` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS9009 M247 M247 Europe SRL | United Kingdom | 88.218.0.78 |
| `95.216.37.186` | WaterPlum | 2026-11-09.. 2026-11-09 | tracked IP | AS24940 HETZNER-AS Hetzner Online GmbH | Finland | static.186.37.216.95.clients.your-server.de |

### Moonstone Sleet — 11 indicators

Small tracked set: mixed Sakura-Japan, Google Cloud and dead domains.

| Indicator | Campaign(s) | Window (our obs) | Status | ASN / Hoster | Country | rDNS / resolves to |
| --- | --- | --- | --- | --- | --- | --- |
| `bestonlinefilmstudio.org` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `blockchain-newtech.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | LIVE | AS9370 SAKURA-B - SAKURA Internet Inc. | Japan | 160.16.200.77 |
| `ccwaterfall.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | LIVE | AS396982 GOOGLE-CLOUD-PLATFORM - Google… | United States | 34.41.139.193 |
| `chaingrown.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `defitankzone.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `detankwar.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | LIVE | Cloudflare (front) | Canada | 172.67.144.249 |
| `freenet-zhilly.org` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `matrixane.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `mingeloem.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `pointdnt.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | DEAD/NXDOMAIN |     |     | DEAD/NXDOMAIN |
| `starglowventures.com` | Moonstone Sleet | 2026-11-10.. 2026-11-10 | LIVE | Cloudflare (front) | Canada | 104.21.59.219 |

### Kimsuky AI/LLM — 1 indicator

Single IP (LG DACOM, South Korea) from the AI/LLM recruiting-ops tracking.

| Indicator | Campaign(s) | Window (our obs) | Status | ASN / Hoster | Country | rDNS / resolves to |
| --- | --- | --- | --- | --- | --- | --- |
| `112.216.9.171` | Kimsuky AI/LLM | 2026-11-09.. 2026-11-09 | tracked IP | AS3786 LGDACOM-KR - LG DACOM Corporation | South Korea | 112.216.9.171 |

* * *

## Method

This article serves largely as a knowledge base of active or recently-active DPRK infrastructure as it relates to campaigns [veryserious.systems](https://veryserious.systems/?ref=research.veryserious.systems) is currently tracking. All IP's & Domains have been observed serving or participating in campaigns between October - December 2026.

Data was collected using [veryserious.systems](https://veryserious.systems/?ref=research.veryserious.systems) threat-actor tracking platform, which aims to be in closed-access beta by early 2027.
