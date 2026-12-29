---
title: How we traced an AWS intrusion to three CyberStrikeAI hosts
source: https://www.elastic.co/security-labs/threat-command/cyberstrikeai-aws-intrusion-infrastructure
source_host: www.elastic.co
clip_date: 2026-12-29T09:34:55+08:00
trace_id: 1761853b-115c-4c63-be44-029290978375
content_hash: c00f5d8aecc863dfb6f2084bc24f058cc50e599d17871ee07b0a65c5b888d1d7
status: synced
tags: []
series: null
feed_source: Elastic Security Labs
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 44575244-d011-8172-a8d3-d1121a0473a3
ioc:
  cves: []
  cwes: []
  hashes:
    - 42b73880eaf0e3f8347671205a03fd5ba7f3ed743b37f358b9c7de8a5d0af699
    - 48b6daac51377e020e2342583ff69577314d0c5e12079cc7ad1353fa3879762f
    - 5f8a70db75616b6dbdf0ed5cad2a7f0f9b243cc9d3b44df253760156158ec891
    - 765059b5a0849448ac09d5031511881e6a5adb325c5b562db89f93992e62883f
    - 77810cc8245215a9b75595f9199a89b9f1f459d00703f674348498de4f33170d
    - c49bd35ec9dc0eeadfda744b3eb294743d5d243554cda63d365c203f69e04b4c
  domains:
    - 40616.xyz
    - glintlybase.com
    - m2mf5ley1t.com
    - mmfleyc.w2h4vk8or9.com
    - pixoraplus.com
    - plcdn.ttsptq.top
    - urbexahub.com
    - veriloone.com
    - wa.me
    - www.1b7jb9ty.cc
    - www.ewlpbynchzx.cc
  tools: []
  techniques: []
---

On November 13, 2026, Elastic Threat Command published [56 AWS API calls in 141 milliseconds: Inside an AI-run intrusion](https://www.elastic.co/security-labs/threat-command/cyberstrikeai-aws-cloudtrail-intrusion), which covered a CyberStrikeAI-assisted intrusion into AWS. That post detailed our initial observables, attribution to the tooling, and detection strategies, but did not cover the full extent of our infrastructure investigation and notes. This follow-up shares what we found and how we found it, in hopes it may aid other researchers and defenders with similar investigations. Infrastructure has a short shelf life, so the observables in this article have likely changed since we collected them. The intent is to share our approach to peeking further into the infrastructure, not to hand over a list of live indicators.

## Summary of the CyberStrikeAI infrastructure analysis

We started this investigation from **43.240.29.11**, a SonderCloud VPS in Hong Kong reported for AWS EC2 user-data discovery and enumeration by Elastic Security. Pivoting from that IP across historical service banners, SSH host keys, TLS certificates, and passive DNS expanded the footprint to what appeared to be a three-host cluster (**43.240.29.11**, **43.240.29.28**, and **43.240.29.33**) in **AS133199** (`43.240.29.0/24`). Our analysis suggested that during the same September to early October 2026 window as the AWS activity, these hosts were serving three open-source AI offensive security platforms (**CyberStrikeAI**, **ARTEX**, and **PentAGI**) and two custom Chinese-language LLM chat applications.

We began by analyzing service banners across these hosts. A page title `智能体对话` and the self-signed certificate issuer ***CN=CyberStrikeAI*** showed up on several unrelated machines. Once we stripped away those framework defaults, we were left with the artifacts that seemed specific to this operator. Two shared SSH key fingerprints between **.11** and **.28**, a four-host TLS certificate hash, two custom agent HTML hashes (**\-2051570635** and **1404612584**), a hardcoded API key (*`sk-STRING`*), and 49 shared passive-DNS records.

## Takeaways

-   **43.240.29.11** and **43.240.29.28** both hosted **CyberStrikeAI** (**tcp/8080**), **ARTEX** (`ARTEX 一自主渗透测试控制台`, **tcp/8789**), and **PentAGI** (**tcp/8443**), and were linked by two shared public SSH key fingerprints.
    
-   A second custom agent interface on **43.240.29.11** (tcp/8787, HTML hash -2051570635) embedded a hardcoded bearer token with the prefix `“sk-` ” in the client JavaScript and posted to an OpenAI-compatible `/v1/chat/completions` endpoint.
    
-   Certificate issuer **CN=CyberStrikeAI** and **CN=PentAGI CA** are self-signed framework defaults deployed across hundreds of unrelated servers, while certificate SHA256 C49BD35EC9DC0EEADFDA744B3EB294743D5D243554CDA63D365C203F69E04B4C narrowed down to four hosts.
    

***Again, none of the IoCs described in this article are worth hunting as they have short lifespans and sharing them is not the overall intent or takeaway.***

## Lifting the cover: Inside the agentic offensive framework cluster

### Overview of the three-host cluster

All three addresses sit inside **43.240.29.0/24** under **AS133199** (SonderCloud Limited, Hong Kong) with no PTR records. The services below were observed across the three hosts during late September and early October 2026, collected from [Hunt.io](https://hunt.io/) and [Shodan](https://www.shodan.io/) historical banners.

**IP address**

**Services and artifacts from historical banners**

**Cluster links**

**43.240.29.11**

Reported EC2 user-data source; **CyberStrikeAI** (**8080**), **ARTEX** (**8789**), **PentAGI** (**8443**), `玄机 · 登录` (**8022**), custom agent UI with `sk-STRING` (**8787**), `万彩科技AI` (**8090**), To Lo Club storefront (**3100**) and CMS (**3200**), no-auth SOCKS5 handshake (**1080**), OpenSSH 10.3 (**10022**), MySQL (**13306**)

Shares two SSH keys, the three AI pentest consoles, the **8080** HTTPS redirect, the Next.js build chunk `0fxbo6co5zgx`, and four October 2025 domains with **.28**

**43.240.29.28**

**CyberStrikeAI** (**8080** TLS), **ARTEX** (**8789**), **PentAGI** (**8443**), 玄机 · 登录 (**8022**), 智能体对话 (**8787**), 万彩科技AI (**8090**), To Lo Club storefront (**3100**), no-auth SOCKS5 handshake (**1080**), OpenSSH 10.3 (**10022**)

Bridges **.11** (via SSH keys and storefront build) and **.33** (via identical **8090** HTML hash `1404612584` and 49 passive-DNS domains)

**43.240.29.33**

`万彩科技AI` (**8090**, HTML hash **1404612584**), no-auth SOCKS5 handshake (**1080**), Python 3.10.12 `http.server` (**8181**). Earlier scans showed an Ncat HTTP proxy, repeated observations of port 4444, and a site titled 新时代中国 with an apparent \*.ttpss.top certificate. The Ncat banner and later SOCKS5 handshake support a relay role.

Shares the exact 11,600-byte **8090** application and live DNS resolution for `40616[.]xyz and m2mf5ley1t[.]com` with **.28**

![Shodan host history for 43.240.29.33 showing SonderCloud Hong Kong open ports including 8090 and an Ncat proxy](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e54c7f87c6bbc4d6.png)

***Figure 1: history search for 43.240.29.33 showing 8090 service***

### CyberStrikeAI, ARTEX, and PentAGI on two of the three hosts

Both **43.240.29.11** and **43.240.29.28** showed evidence of running three open-source AI offensive security platforms during September and early October 2026: CyberStrikeAI, ARTEX, and PentAGI.

On **tcp/8080**, both hosts enforced TLS by returning a 62-byte HTTP/1.1 308 Permanent Redirect whenever a client connected over plain HTTP (43.240.29.11 on September 28, 2026, HTML hash `157056642`; **43.240.29.28 on September 19 and 26, 2026**, HTML hash `-240250209`):

HTTP/1.1 308 Permanent Redirect Content-Type: text/html; charset=utf-8 Location: https://43.240.29.11:8080/ Date: Mon, 28 Sep 2026 00:32:30 GMT Content-Length: 62 <a href="https://43.240.29.11:8080/">Permanent Redirect</a>.

Following that redirect over HTTPS led to the HTTP 200 **CyberStrikeAI** console (also observed on **tcp/5800** in Hunt.io).

**Port**

**Service on.11 and.28**

**Observation window**

**Internet-wide prevalence (November 2, 2026)**

**8080** / **5800**

`TLS-HTTPS` 200, title **CyberStrikeAI**

**.28 from September 3,.11 from September 17, last seen October 8 to 9, 2026**

`http.title:"CyberStrikeAI"`: 989 hosts (75 on **8080**)

**8789** / **8799**

HTTP 200, title `ARTEX 一自主渗透测试控制台`

**.28 from September 29,.11 from October 2, last seen October 7, 2026**

`http.title:"ARTEX"`: 906 hosts (four on **8789**)

**8443**

**PentAGI** TLS listener

September 18 to 28, 2026

`ssl.cert.issuer.cn:"PentAGI CA"`: 255 hosts (246 on **8443**)

**8022**

`uvicorn`, HTTP 200, title `玄机 · 登录`

September 28 to October 8, 2026

`http.title:"玄机"`: 199 hosts

**80**

`nginx`, HTTP 200, title `Toonflow`

October 11, 2025 to October 9, 2026

`http.title:"Toonflow"`: 54 hosts

**10022**

`SSH-2.0-OpenSSH_10.3`

September 21 to October 7, 2026

Non-standard high SSH port on both hosts

All three projects appeared to wire an LLM up to local agentic offensive frameworks (AOF), based on the page title or certificate CN on each port listed above. At the time of writing, ARTEX is the subject of an [FBI FLASH](https://www.ic3.gov/CSA/2026/261113.pdf) dated November 13, 2026. That FLASH does not cover CyberStrikeAI or PentAGI. We have also [discussed](https://www.elastic.co/security-labs/threat-command/agentic-offensive-frameworks-detection-artex) some of these frameworks in more detail and have shared how to hunt for behavior by them.

-   [CyberStrikeAI](https://web.archive.org/web/20261010063215/https://github.com/AIPentest/CyberStrikeAI/) is a Go red-team platform built around Eino agents, MCP tool execution, RAG knowledge bases, attack-chain workflows, webshell management, and optional C2 listeners.
    
-   [ARTEX](https://github.com/RuoJi6/ARTEX/tree/e6ec56999175509551a1e43a3ee3b053d0941bd9) (自主渗透测试控制台, or Autonomous Penetration Testing Console; original repository removed by its author in October 2026) was a Go and Next.js application that pairs custom LLM providers with asset graphing, traffic recording, and human-in-the-loop approval for pentest tasks.
    
-   [PentAGI](https://github.com/vxcontrol/pentagi) runs autonomous pentest agents inside Docker sandboxes with access to more than 20 security tools, backed by REST and GraphQL APIs on **tcp/8443**.
    

**Note:** While these three frameworks were active on **43.240.29.11** and **43.240.29.28** during the window of the reported EC2 user-data enumeration, service banners only prove that the consoles were deployed and reachable. Without internal application logs from the VPS or full AWS target request logs, we cannot confirm which console or agent workflow issued the EC2 requests, or how many AWS accounts were impacted.

### Two custom Chinese-language LLM chat interfaces

Alongside the offensive security frameworks, we identified two custom Chinese-language chat interfaces in the cluster. Both returned the server banner `BaseHTTP/0.6 Python/3.10.12`.

In an October 7, 2026 Shodan capture, we identified a single-page application titled `智能体对话` on **43.240.29.11:8787**. Its HTML hash was **\-2051570635**. Hunt.io recorded the same title on **43.240.29.28:8787**, but we did not verify a matching body on that host. The page on.11 displayed the heading `智能体对话` （ `中科大跨媒体` Agent） and offered three model options: auto (query the knowledge base first, then fall back to web search), chengcheng (suspected knowledge base), and web-search.

At the top of the inline <script> block on.11, we found a hardcoded bearer token and an OpenAI-compatible /v1/chat/completions route:

const KEY="sk-STRING", URL="/v1/chat/completions"; const res=await fetch(URL,{method:"POST",headers:{"Content-Type":"application/json","Authorization":"Bearer "+KEY}, body:JSON.stringify({model:document.getElementById("model").value,messages:msgs,stream:true})});

When a user sent a prompt, the page streamed back server-sent events and rendered choices\[0\].delta.content.

![Custom Chinese LLM chat page HTML on 43.240.29.11 port 8787 with redacted sk- bearer token and chat completions route](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/17249728cf968fa4.jpg)

At the time of our investigation, a Shodan search for the full bearer string (redacted here) returned only 43.240.29.11, while a search for the page title `智能体对话` returned several hosts. The JavaScript sent requests to `/v1/chat/completions` on the same host. We did not test the string or identify the upstream model provider. The page heading referenced 中科大 (USTC), but we found no independent evidence linking the deployment to USTC or Zhongke Leinao.

We identified a second custom interface titled `万彩科技AI · 智能对话` on tcp/8090 on two hosts: 43.240.29.28 on September 28, 2026, and 43.240.29.33 on October 3, 2026. Both archived responses contained the same 11,600-byte HTML body (HTML hash `1404612584`).

The stored JavaScript referenced the following routes and features, which we identified without contacting either host:

-   Chat requests to `POST /api/chat` with the JSON fields `mode`, `query`, `history`, `stream`, and `sid`.
    
-   Session routes: `GET /api/sessions`, `GET /api/sessions/<id>`, and `DELETE /api/sessions/<id>`.
    
-   Navigation links to `/admin` (“管理后台 / 统计”) and /studio (“作家工坊”).
    
-   Five modes: auto (knowledge base, then web search), kb, net, writer, and `xuanhuan`. The page labeled `writer` and `xuanhuan` as local fine-tunes.
    

The interfaces on tcp/8787 and tcp/8090 both returned the `BaseHTTP/0.6 Python/3.10.12` server banner, and both pages described an automatic mode that tried a knowledge base before falling back to web search. Those similarities did not establish that the interfaces shared a backend or a developer.

### A shared Next.js storefront template on two of the hosts

**43.240.29.11 (October 6, 2026) and 43.240.29.28 (October 3, 2026)** also served an identical Next.js application on **tcp/3100** titled `To Lo Club｜港式餐飲・生活選品・體驗` (HTML hash **67248997**). The build chunk identifier `0fxbo6co5zgx` appeared on only these two hosts. Together with the two matching SSH host keys and the same services on the same ports, this build is consistent with one backend reachable at two addresses or with VMs cloned from a common image. A companion admin login page ran on **43.240.29.11** **tcp/3200** from September 17 to 23, 2026 (`To Lo Club CMS`, HTML hash **1479868755**, displaying `正在校验登录状态…`). Hong Kong company records, a government dietetic-services listing, and the former toloclub-com\[.\]net domain corroborate To Lo Club as a real business. A developer hosting an unfinished client site is one plausible explanation; the site does not implicate the company in the AWS activity.

The HTML on 3100 set a canonical URL of `hxxps://www[.]toloclub[.]hk` (delegated to `jocelyn.ns.cloudflare.com` and `arnold.ns.cloudflare.com`, with no `A` or `AAAA records on November 2, 2026)`, and was full of placeholder strings that suggested a template waiting on a client to hand over copy:

-   `（示意內容，待客戶提供品牌資料後替換）`
    
-   Flagship address `香港灣仔（實際地址待客戶提供）` and phone `+852 （待提供）`
    
-   Partner location `合作零售點 A` `in` `中環（待確認）` and contact `hello@toloclub[.]hk`
    
-   Form notice `聯繫表單將於後續任務接入，敬請期待。` and placeholder WhatsApp link `hxxps://wa[.]me/85260000000`
    
-   A Facebook link whose title attribute slipped from traditional into simplified Chinese: `Facebook（链接待客户提供）`
    

*wa\[.\]me/85260000000 is a placeholder* phone number. The same number is an [example](https://openclawdir.com/plugins/whatsapp-hkd911) in an OpenClaw plugin config, and we could not tie the storefront to that plugin.

![Shodan banner for the To Lo Club storefront on 43.240.29.11 port 3100 showing Chinese placeholder client content](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7ffd2346a8af54a8.png)

### Operator pivots vs. framework defaults

![Hunt.io public SSH key fingerprints for 43.240.29.11 at SonderCloud Hong Kong, also observed on 43.240.29.28](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/268d440a692739a0.png) ![Hunt.io pivots for 43.240.29.28 listing SSH keys, an x.509 SHA256 on four hosts and CyberStrikeAI issuer CN on 997](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/93c06f1f6f3815c8.png)

Examining the SSH key and TLS artifacts on **43.240.29.28** in Hunt.io gives us a direct host-to-host link inside the cluster. Two public SSH key fingerprints on.28 were also observed on 43.240.29.11:

-   `77810cc8245215a9b75595f9199a89b9f1f459d00703f674348498de4f33170d`
    
-   `765059b5a0849448ac09d5031511881e6a5adb325c5b562db89f93992e62883f`
    

Three more SSH key fingerprints on 43.240.29.28 appeared on two hosts each on October 8, 2026 (`5F8A70DB75616B6DBDF0ED5CAD2A7F0F9B243CC9D3B44DF253760156158EC891`, `42B73880EAF0E3F8347671205A03FD5BA7F3ED743B37F358B9C7DE8A5D0AF699`, and `48B6DAAC51377E020E2342583FF69577314D0C5E12079CC7AD1353FA3879762F`), and one X.509 certificate SHA256 fingerprint appeared on only four hosts on October 9, 2026:

-   `C49BD35EC9DC0EEADFDA744B3EB294743D5D243554CDA63D365C203F69E04B4C`
    

The rest of the certificate and TLS fingerprints on.28 came from default framework configurations. When we inspected certificates on unrelated **CyberStrikeAI** deployments (such as `45.227.255.54:8085`), each install generated its own self-signed certificate with `issuer.CN=CyberStrikeAI` and `subject.CN=CyberStrikeAI`, producing a fresh SHA256 per host while keeping the same CN across installations. CyberStrikeAI stores the generated private key in data/tls/self-signed.pem. The identical certificate points to reused key material or a shared TLS endpoint; independent default installations explain the matching CN, but not the matching fingerprint.

**Artifact on 43.240.29.28**

**Observed host count**

**Pivot value**

X.509 SHA256 `C49BD35E…4B4C`

four hosts (Hunt.io)

High-confidence operator pivot

Public SSH keys (`77810cc8…` and `765059b5…`)

two hosts (**.11** and **.28**)

Confirmed link between **.11** and **.28**

Public SSH keys (`5F8A70DB…`, `42B73880…`, `48B6DAAC…`)

two hosts each (Hunt.io)

High-confidence operator pivot

Issuer / Subject **CN=CyberStrikeAI**

997 on Hunt.io; 69 on Shodan

Product default; do not use alone

Issuer **CN=PentAGI CA**

505 on Hunt.io; 255 on Shodan (246 on **8443**)

Product default; do not use alone

JA4X `2166164053c1_2166164053c1_9a6a0d1d6197`

702 on Hunt.io

Tool-level certificate structure

JARM `3fd21c20d3fd3fd21c43d21c21c43d50c8594d0a42335f3aca21f0ce31ac7c`

794 on Hunt.io; 911 on Shodan (mostly **tcp/443** across unrelated ASNs)

Generic TLS stack fingerprint

### Passive DNS and domain resolution overlap

![dig output showing 40616.xyz and m2mf5ley1t.com resolving to 43.240.29.28, 43.240.29.33 and four more hosts](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f1b6e46a869fda50.png)

Passive DNS records from [AlienVault OTX](https://otx.alienvault.com/) (queried November 2, 2026) tied 43.240.29.28 and **43.240.29.33** together across 49 shared domains out of 55 total on **.28** and 50 on **.33** (including `www.ewlpbynchzx[.]cc`, `www.1b7jb9ty[.]cc`, `mmfleyc.w2h4vk8or9[.]com`, and `plcdn.ttsptq[.]top`). Four additional domains recorded on October 15, 2025 (`veriloone[.]com, pixoraplus[.]com`, `glintlybase[.]com`, and `urbexahub[.]com`) appeared on both 43.240.29.11 and 43.240.29.28, linking.11 into the same DNS history. The four domains were registered at Dynadot in the same second and used the same Cloudflare nameservers. The timing and a separate January batch of generated-looking names suggest automated registration.

Two domains associated with **43.240.29.28** in Hunt.io, **40616\[.\]xyz and m2mf5ley1t\[.\]com**, still resolved as of November 2, 2026 to an overlapping pool that includes both **.28** and **.33**. The pool also included 43.240.29.47,.52,.99, and 103.226.154.109 and.110. Shared traffic distribution could explain the DNS overlap; the identical application on port 8090 is a more specific link.

When we ran read-only connection checks against **.11**, **.28**, and **.33 on November 2, 2026, ports** **80**, **443**, and **8080** on all three hosts accepted the TCP handshake and returned zero bytes to HTTP `GET /` and TLS `ClientHello` before timing out, while the higher management and agent ports (**3100**, **5800**, **8022**, **8090**, **8443**, **8787**, **8789**, **10022**) timed out on TCP connect.

## What the cluster shows about agentic offensive frameworks

Starting from 43.240.29.11, the source of the reported EC2 user-data requests, we identified two related SonderCloud addresses. Across the three addresses, we found evidence of CyberStrikeAI, ARTEX, PentAGI, and two custom LLM chat applications during September and October 2026. Two shared SSH host keys linked.11 and.28. Identical chat-page HTML (hash 1404612584) and 49 shared historical DNS names linked.28 and.33. Our earlier investigation also recorded the same CyberStrikeAI certificate serial number and public key on all three addresses. Only.11 appeared in our AWS telemetry.

For.28, Hunt.io showed four hosts for certificate fingerprint C49BD35E…4B4C and two hosts each for three additional SSH keys. The saved view showed the counts but did not identify the other addresses, so we could not tell from that record whether those matches included.11 or.33.

Elastic Threat Command will keep detecting these AOFs, and the infrastructure behind them deserves the same attention. Off-the-shelf offensive tooling is not new, but custom harnesses and LLMs make it much faster. In the intrusion that started this investigation, the tooling issued 56 AWS API calls in 141 milliseconds. CyberStrikeAI bundles include an optional integration for Pacu, whose ec2_download_userdata module requests EC2 user data through DescribeInstanceAttribute and checks it for secrets. The timing suggests a parallel or adapted implementation, but the calls alone do not identify the tool. These frameworks are open source and they work, so expect them in the hands of both skilled operators and less experienced "agent kiddies."

## References

-   Hunt.io platform: [https://hunt.io/](https://hunt.io/)
    
-   Hunt.io host report for 43.240.29.11: [https://app.hunt.io/ip/43.240.29.11](https://app.hunt.io/ip/43.240.29.11)
    
-   Hunt.io host report for 43.240.29.28: [https://app.hunt.io/ip/43.240.29.28](https://app.hunt.io/ip/43.240.29.28)
    
-   Hunt.io host report for 43.240.29.33: [https://app.hunt.io/ip/43.240.29.33](https://app.hunt.io/ip/43.240.29.33)
    
-   Shodan host 43.240.29.11: [https://www.shodan.io/host/43.240.29.11](https://www.shodan.io/host/43.240.29.11)
    
-   Shodan host 43.240.29.28: [https://www.shodan.io/host/43.240.29.28](https://www.shodan.io/host/43.240.29.28)
    
-   Shodan host 43.240.29.33: [https://www.shodan.io/host/43.240.29.33](https://www.shodan.io/host/43.240.29.33)
    
-   AlienVault OTX IPv4 passive DNS for 43.240.29.11: [https://otx.alienvault.com/indicator/ip/43.240.29.11](https://otx.alienvault.com/indicator/ip/43.240.29.11)
    
-   AlienVault OTX IPv4 passive DNS for 43.240.29.28: [https://otx.alienvault.com/indicator/ip/43.240.29.28](https://otx.alienvault.com/indicator/ip/43.240.29.28)
    
-   AlienVault OTX IPv4 passive DNS for 43.240.29.33: [https://otx.alienvault.com/indicator/ip/43.240.29.33](https://otx.alienvault.com/indicator/ip/43.240.29.33)
    
-   中科类脑: [https://www.leinao.ai/](https://www.leinao.ai/)
    
-   CyberStrikeAI: [https://github.com/AIPentest/CyberStrikeAI](https://github.com/AIPentest/CyberStrikeAI)
    
-   ARTEX: [https://github.com/Autumn-27/ARTEX](https://github.com/Autumn-27/ARTEX)
    
-   PentAGI: [https://github.com/vxcontrol/pentagi](https://github.com/vxcontrol/pentagi)
    

## About Elastic Security Labs

Elastic Security Labs is the threat intelligence branch of Elastic Security dedicated to creating positive change in the threat landscape. Elastic Security Labs provides publicly available research on emerging threats with an analysis of strategic, operational, and tactical adversary objectives, then integrates that research with the built-in detection and response capabilities of Elastic Security.

Follow Elastic Security Labs on Twitter [@elasticseclabs](https://twitter.com/elasticseclabs) and check out our research at [www.elastic.co/security-labs/](https://www.elastic.co/security-labs/).
