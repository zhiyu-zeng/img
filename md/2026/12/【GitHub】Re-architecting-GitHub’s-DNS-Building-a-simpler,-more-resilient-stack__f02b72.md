---
title: "【GitHub】Re-architecting GitHub’s DNS: Building a simpler, more resilient stack"
source: https://blog.github.com/engineering/architecture-optimization/re-architecting-githubs-dns-building-a-simpler-more-resilient-stack/
source_host: blog.github.com
clip_date: 2026-12-29T09:36:27+08:00
trace_id: cb4aa039-c168-46de-b499-333db8c1f9a7
content_hash: 00452870946dd6d93790fb70d17834aa63cb7d88c060eef8b36e9cab654b926f
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 44575244-d011-81d8-8a48-d030397d89de
ioc: null
---

When an internal DNS lookup failed at GitHub, identifying the root cause wasn't always straightforward. A problem in the resolver, authoritative DNS server, or record synchronization system could produce similar symptoms, making troubleshooting difficult and recovery more complicated than it needed to be.

GitHub's infrastructure has evolved significantly over the years. What began in a small number of bare-metal data centers has expanded into Azure as the platform has grown and its infrastructure needs have become more complex. As our footprint expanded, maintaining a reliable and scalable DNS infrastructure became increasingly important. Our existing DNS architecture, built around multiple independently operated components, introduced operational complexity and dependencies that made failures harder to diagnose and changes more difficult to manage.

To address these challenges, the Edge Foundation team set out to simplify GitHub's internal DNS architecture. We rebuilt the stack using PowerDNS, consolidating multiple DNS components into a more cohesive platform where each host can serve queries from locally available records. Before routing production traffic to the new stack, we validated its behavior against real production queries, comparing responses and observing performance under realistic workloads.

In this post, we'll explore the challenges with our legacy DNS architecture, the design decisions and trade-offs behind our new system, Excelsior, and the techniques we used to validate and deploy it safely.

## Initial problem

The Edge Foundation team operates several critical parts of GitHub’s front door, including DNS, CDN, edge networking, and GitHub Pages. The DNS architecture was fragile because a single lookup could depend on three different DNS systems, each with a distinct responsibility.

[Unbound](https://www.nlnetlabs.nl/projects/unbound/about/) acted as the recursive resolver and caching layer. It received DNS queries, reused cached answers when possible, and forwarded requests that required authoritative resolution.

[NSD](https://www.nlnetlabs.nl/projects/nsd/about/) served as the intermediary authoritative nameserver. It answered for configured zones and provided a layer between the resolvers and the hidden primary.

[PowerDNS](https://www.powerdns.com/) was the hidden primary and source of authoritative DNS data. It held the canonical zone information from which the serving layer obtained updates.

Public DNS added another layer. We use [Amazon Route 53](https://aws.amazon.com/route53/) and [NS1](https://www.ibm.com/products/ns1-connect) as external authoritative providers for internet-facing zones, giving us redundancy outside our own infrastructure. However, each provider had its own API, configuration model, propagation behavior, and monitoring surface. Keeping records synchronized between the two made public DNS changes harder to validate and troubleshoot.

The challenge was not any one system in isolation, but the handoffs between them. A failed resolution could originate in the cache, the intermediary serving layer, the authoritative source, or the synchronization path connecting them. That made incidents harder to diagnose and recovery more dependent on understanding the behavior and configuration of all three systems.

![Legacy DNS infra](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5dc1ac4f7f902ba7.png)

## Excelsior

Code-named after the *Excelsior* class starship, our new internal DNS architecture standardizes the entire stack on [PowerDNS](https://www.powerdns.com/). PowerDNS provided every DNS role we needed within one product family; the [PowerDNS Recursor](https://www.powerdns.com/powerdns-recursor) replaced Unbound for recursive resolution and caching, while the [PowerDNS Authoritative Server](https://doc.powerdns.com/authoritative/index.html) replaced NSD and the previous authoritative PowerDNS layer.

This consolidation allowed us to replace three separately operated systems with a single, coherent platform and reduce the required footprint to one machine per deployment. It also gave us access to [**dnsdist**](https://www.powerdns.com/powerdns-dnsdist), PowerDNS’s DNS-aware traffic-management layer.

![Excelsior Architecture](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c18a3c2acae24787.png)

## Validating Excelsior with dnstap

[dnstap](https://dnstap.info/) was central to how we validated Excelsior. Before moving production traffic, we used its shadowing capability to duplicate real DNS queries and send a copy to the new PowerDNS stack while the existing stack continued to provide the client-facing response. Because the shadow response was never returned to the requester, we could exercise Excelsior with representative production traffic without putting availability at risk.

![Shadowing](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e25da1a651dd2901.png)

This let us compare the behavior of the old and new paths, identify response differences, and observe latency and resource usage under realistic load. Shadowing gave us evidence that the consolidated stack behaved correctly and could handle production demand before we made it authoritative for live queries. The result was a simpler architecture with fewer handoffs, more consistent observability, and a safer, data-driven path to cutover.

![Shadowing metrics](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c24598cf743cbc22.png)

## Moving beyond zone transfers

Traditional DNS replication relies on full or incremental zone transfers—AXFR and IXFR—to copy zone data from a primary authoritative server to its secondaries. We chose not to make zone transfers the foundation of Excelsior because they would preserve the same primary-and-secondary hierarchy we were trying to remove. That model requires transfer permissions, notifications, serial-number coordination, and explicit knowledge of which servers own or consume each zone. It also keeps state distribution tied to the availability and connectivity of designated authoritative hosts. The lack of observability made us fly blind because we had no insight into which zones were up to date.

Instead, every Excelsior host runs the same authoritative stack and receives the same replicated state. A host does not need to locate a primary or request a transfer before it can serve a zone. This makes each machine independently useful and removes the special-purpose transfer path from normal state synchronization.

## Replicating PowerDNS state with Lightning Stream

To distribute state across Excelsior hosts, we chose [**Lightning Stream**](https://github.com/PowerDNS/lightningstream), an open source PowerDNS tool that synchronizes PowerDNS Authoritative LMDB databases through shared object storage. Its multi-writer model allows any instance to publish changes while all instances converge on an eventually consistent global view of DNS data.

![Average record propagation speed](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a67d6ea1876ae5aa.png)

The original implementation was built around S3-compatible storage, but Excelsior needed to use Azure Blob Storage. To close that gap, we [contributed](https://github.com/PowerDNS/simpleblob/pull/114) an Azure backend to [**Simpleblob**](https://github.com/PowerDNS/simpleblob), the PowerDNS Go library that provides a common interface for object-storage operations. We then integrated that backend into Lightning Stream, enabling it to use Azure Blob Storage without embedding provider-specific storage logic in the synchronization engine.

With the Azure backend in place, Lightning Stream reads changes from each host’s local LMDB database and stores snapshots in a shared Blob Storage container. Other Excelsior hosts retrieve and merge those snapshots into their own databases. DNSSEC keys and other authoritative state move with the database, so every host can reach the same view without direct server-to-server zone transfers.

Blob Storage is a durable coordination point, not part of the DNS query path. Each host answers queries from its local database and can continue serving during a temporary storage interruption. Contributing the Azure support upstream also avoided a permanent internal fork and made the same storage option available to other Lightning Stream users.

## Keeping the recursor in sync

Replicating the authoritative database solves only part of the problem. The recursor must also know which zones are available locally and should be sent to the authoritative service. We built the Zone Updater to manage that relationship explicitly. The service polls the PowerDNS Authoritative REST API, compares the available authoritative zones with the recursor’s current configuration, and detects additions or removals.

When the zone set changes, the Zone Updater rewrites the [recursor’s *forward-zones*](https://doc.powerdns.com/recursor/settings.html#forward-zones) configuration so queries for those zones are directed to the local authoritative server. The recursor can then reload the targeted configuration without relying on AXFR or IXFR to discover and copy the zone. Lightning Stream distributes the zone data; the Zone Updater makes that data reachable through the query path. Separating those responsibilities gives us a more observable and controlled synchronization model than using zone transfers for both state movement and server coordination.

Our full client path can be visualized as such:

![Client-Flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f35fc06492bbe160.png)

## Take this with you

Excelsior gives us a simpler and more resilient foundation for internal DNS. By consolidating recursive, authoritative, and traffic-management roles within the PowerDNS ecosystem, we reduced the number of systems and handoffs involved in each query. Moving away from zone transfers removed the operational coupling between primary and secondary servers, while Lightning Stream and Azure Blob Storage gave us a durable, Azure-native way to replicate DNS data. The Zone Updater completes the design by keeping recursor routing aligned with the zones available on each host.

Together, these changes make the DNS stack easier to deploy, validate, observe, and recover. Each host can serve from local state, updates move through well-defined paths, and fewer specialized components need to be coordinated during routine changes or incidents.

The post [Re-architecting GitHub’s DNS: Building a simpler, more resilient stack](https://blog.github.com/engineering/architecture-optimization/re-architecting-githubs-dns-building-a-simpler-more-resilient-stack/) appeared first on [The GitHub Blog](https://blog.github.com/).
