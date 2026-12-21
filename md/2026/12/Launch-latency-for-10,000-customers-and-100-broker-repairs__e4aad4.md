---
title: Launch latency for 10,000 customers and 100 broker repairs
source: https://garrettstimpson.ca/posts/2026/12/21/multi-tenant-llm-inference-scheduling/
source_host: garrettstimpson.ca
clip_date: 2026-12-22T04:20:34+08:00
trace_id: 4454992d-8b23-4d4c-b3c4-a624fafad3a4
content_hash: e64653cb637504a8440a40775e1203c27f3b0f57d5184d15361e4050d361707f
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
notion_page_id: 43d75244-d011-8166-abd2-f796b5aef3a3
ioc: null
---

If you spend all day talking to [Agent Garrett](https://agent.garrettstimpson.ca/), will it still send your opt-out requests? I kept coming back to that question while building the scheduler. A perfectly fair queue can still give you a terrible answer if the thing waiting in line is your entire workspace.

So I made the unit of scheduling **one model call**. A conversation can last all afternoon. It has no claim on the next call until it actually needs one. Ordinary opt-out preparation and mail delivery can continue on their own schedules. A tool that needs the model to decide what to do next still has to wait for that decision.

Two measurements from the local build show why this distinction matters. In a burst of 10,000 synthetic customers, the 95th percentile time to launch fell from **336 ms to 85 ms**. In a separate simulation that offered a million customers all at once, **424 calls** got permission to start in the first minute.

Both results are useful. The first tells me how much time the software adds when capacity exists. The second tells me how many people would still be waiting if I put this much demand behind the same provider budget.

## Where the 85 milliseconds went

The burst had 6,000 Chats, 3,000 Work jobs, 1,000 scam checks and another 100 broker repairs. I started a clock in each caller before grouping requests. A Cloudflare call was ready when its grant came back. An AWS Bedrock call needed a second step. The private Worker had to redeem the reservation for the actual request before it could send anything.

Launch latency for 10,000 customers and 100 broker repairs At the 95th percentile, the previous scheduler took 336 milliseconds. The revised scheduler took 85 milliseconds. A dashed line marks the 200 millisecond target. Launch p95 200 ms goal Previous scheduler 336 Revised scheduler 85 0 ms 380 ms

Each bar covers the same 91 successful starts. The test stops before provider network time or model output.

Here is the whole burst, including the people outside those bars.

| Outcome | Requests |
| --- | --- |
| Cloudflare grant | 20  |
| AWS reservation successfully claimed | 71  |
| Background job saved for later | 4,095 |
| Chat told to try again | 5,914 |
| **Total** | **10,100** |

Only 91 requests had a launch time. Sorting those times and taking the 87th gives the p95. If I mixed in thousands of quick “try again” responses, I could improve the number just by turning more people away.

The 20 Cloudflare starts went to 15 Chats, three Work jobs, one scam check and one repair. All 71 AWS starts went to eligible Chats in this test. The burst sent only scheduling metadata, including a byte count representing a 60 KiB Chat input. Its conservative reservation included room for the answer. There was room for another concurrent call, but too little unreserved token capacity for another request of that size.

That last detail matters. A provider can have free connections and still be full for a particular job.

## Twelve groups can propose a turn. Only one place can spend it

Imagine two Workers looking at the last available start. Both read “one left”. Both send a request. By the time either writes back, the budget has already been exceeded.

I split the scheduling decision in two. Twelve groups of tenants work out who should go next. One SQLite ledger in a Cloudflare Durable Object decides what can actually start. Each group can use the whole remaining budget when the others are idle. The ledger sees the proposals together and checks the shared window, the selected model’s rolling window and, for overflow, the token reservation and active calls.

The groups use a hash of the verified account. If I open twenty workspaces, I still appear as one tenant. A separate hash of the job ticket picks where to save background work. That way thousands of independent repairs can be written across the intake objects even when they belong to the same service account.

Consider a group where Alice submits four Chats, Bob submits one and Carol submits one. With equal ages and no service history, one possible order is

```
Round 1     Alice 1    Bob 1    Carol 1
Round 2     Alice 2
Round 3     Alice 3
Round 4     Alice 4
```

Alice can use the free turns once Bob and Carol are done. While they are waiting, Alice’s queue length buys her no extra turn. Inside the background class, the same idea rotates a tenant’s features. If Alice has ten Work jobs and a scam check, Work has to yield to its sibling.

The ledger reconciles proposals against older waits and recent service. It remembers which group should go first next time when two proposals are tied. It advances that position on an actual grant. A group that proposes a hundred losing candidates has spent nothing.

### What happens when Chat never stops?

When both classes are eligible and backlogged, three Chat starts earn a background turn. Within eligible Cloudflare background starts, shared services such as broker repair and central agent work get a turn at least once in five under contention. An ordinary turn they win already counts. When both services are queued they alternate.

The accounting has to follow the scarce resource. If a repair needs a particular model, completing a cheaper call on a different model cannot clear the turn owed there. The policy is fair by starts. A long generation and a short classification can have very different costs and running times.

There was another subtle failure. A Chat that got a retry response could be asleep when a slot opened. Protect every sleeping caller and the scheduler can leave AWS idle while ready requests are waiting. One early version granted just 286 starts in the million-user burst. I now protect at most one absent Chat turn per group on overflow in a scheduling pass. The other callers keep their age. There is no provider call on behalf of a sleeping user.

## How a repair keeps its place after the Worker returns

Suppose a repair arrives while the scheduler is busy. The code that owns the repair keeps the input and knows how to resume it. The intake needs only enough information to recognize the job, order it and tell the owner when to come back.

Before acknowledging a saved wait, the intake arms a recovery wake and commits a row to its local SQLite journal. A repeated delivery of the same live ticket keeps the original sequence and arrival time. The Worker can now return. It does not have to sit on a connection for five minutes waiting for the repair’s next attempt.

The interesting case is a failure halfway through the transfer.

1.  An intake sends entries 41 through 50 to the ledger in order.
2.  The ledger saves the positions and records that it has processed this intake through 50 in one transaction.
3.  The acknowledgement disappears. The intake still has its copy.
4.  An alarm sends those entries again. The ledger recognizes the sequence and acknowledges 50. The intake can discard its copy.

Now suppose job 47 was cancelled while the first transfer was on its way. The cancellation can reach the ledger first. It leaves a record of the cancelled sequence so that the late transfer cannot bring the job back. If the transfer won the race, cancellation removes the saved position.

That is why I am comfortable retrying the transfer. All it can create is a place in line. Only a live request from the owner can use that place to ask for a grant. A replay after a lost reply cannot run somebody’s prompt twice.

The admin view separates jobs waiting for a model from journal entries waiting to transfer. Adding those figures would double-count a job whenever both sides had it. For each feature I also want to see the oldest wait, how many jobs joined and how many started. If 80 jobs join and 60 start in a minute, the backlog grew by 20 even though the service was busy the whole time.

## Why the first version spent hundreds of milliseconds launching

The previous version sent a small group immediately. During a large burst, that left much of the available capacity for a second, larger group. By the time its grants came back, the same system was busy recording thousands of waits. AWS callers then joined another intake queue to redeem a ticket that already existed at the ledger.

I changed three things.

**Collect enough contenders for the first decision.** A lone request can still leave on the next microtask. A burst gets a short collection window. When 192 contenders have accumulated across the groups, the caller can dispatch them immediately. Each individual group still sends at most 96 operations in one call. After a large early dispatch, the next contenders and the excess journal writes use separate timers. Neither needs to wait for the first provider to finish.

**Write the shared counters once.** Within a synchronous transaction, each decision sees what the previous decision just spent. Starts made in the same millisecond can share a counter update. Each AWS reservation is priced and rounded individually before I sum the amounts. Each successful call still gets its own ticket. I also group consecutive updates to the short-lived waiting records, flushing them before a grant or final refusal can remove one.

**Redeem an AWS ticket at the object that issued it.** The private Worker checks the actual request shape, then asks the ledger to claim the reservation directly. The essential operation looks like this in simplified SQL.

```sql
UPDATE reservations
SET claimed = 1
WHERE ticket = ?
  AND provider = 'bedrock'
  AND claimed = 0
  AND issued_at > ?
  AND input_ceiling >= ?
```

Exactly one changed row permits the call. If two Workers try the same ticket, only the first can change that row. A stale or oversized request gets no permission. If the reply is lost, I cannot tell whether the write committed. I stop there. Retrying an ambiguous claim would trade a latency problem for a correctness problem.

Receipts and cancellations keep their own buffers. That lets an already running request report its usage even if the queue for new admissions is full.

## Repeating the burst

I ran the production admission code locally in workerd with service bindings and SQLite-backed Durable Objects. Each stage used fresh objects and took a status reading before timing. The load generator sent groups of 32 independent requests per caller invocation to amortize local transport. Each request had its own clock and deadline. In the 10,000-customer run, **4,153 admissions overlapped at the peak**. The offered count and measured overlap are different quantities.

| Customers offered | Earlier launch p95 | Revised launch p95 |
| --- | --- | --- |
| 10  | 35 ms | 38 ms |
| 100 | 102 ms | 104 ms |
| 500 | 143 ms | 83 ms |
| 1,000 | 146 ms | 90 ms |
| 2,000 | 205 ms | 87 ms |
| 5,000 | 258 ms | 85 ms |
| 10,000 | 336 ms | 85 ms |

Three more fresh runs at 10,000 customers measured **86, 85 and 88 ms**. Distributing the queue tickets independently of the tenant keys gave **89 ms**. That last run exercises the extra trip to another group when the intake that saved a job and the group that ranks its owner are different.

I added a second timer just for the trip from an AWS grant to the successful claim. I ran the previous implementation again with that timer so I could compare the same stretch of code on both versions.

| Repeat | Earlier claim p95 | Direct claim p95 |
| --- | --- | --- |
| 1   | 188 ms | 28 ms |
| 2   | 125 ms | 28 ms |
| 3   | 127 ms | 28 ms |

The tradeoff shows up when I time **all** acknowledgements in a separate test, including the saved jobs and retry responses. At 10,000 customers the earlier p95 ranged from 166 to 219 ms. The revised runs ranged from 204 to 327 ms. The slowest acknowledgement was 329 ms, inside the existing 750 ms deadline. Some of the later arrivals waited longer while the first group got through.

A different test sends a synthetic message through Chat’s input preparation, account hashing and routing. For AWS I also include signing and arrival at a local stand-in. At 100 simultaneous Chats, four p95 measurements were 181, 195, 181 and 206 ms. That longer path has work left to do. None of these clocks includes a real model producing a first token.

## What a million simulated users actually did

I ran two one-minute simulations against the same scheduling and budget code. The first put every request in at once. The second spread the arrivals across the minute. Each had 600,000 Chats, 300,000 Work jobs, 100,000 scam checks and 10,000 extra repairs from a shared service account.

Each customer had a distinct identity and its own retry history. I used twelve separate SQLite journals and one ledger, a fixed random seed, the same retry policy and four seconds of simulated provider time. The simulator advances in 32 ms steps. It sends the overflow claim on the following step in both versions, so the faster Worker trip cannot create extra virtual capacity.

| First minute | All at once | Paced |
| --- | --- | --- |
| Requests including repairs | 1,010,000 | 1,010,000 |
| Attempts including retries | 6,208,005 | 4,546,414 |
| Calls granted | 424 | 460 |
| Finished by the cutoff | 424 | 451 |
| Still in flight | 0   | 9   |
| Background jobs saved and waiting | 409,995 | 409,995 |
| Chats that exhausted retries | 599,581 | 243,356 |
| Chats still retrying | 0   | 356,189 |
| Missed claims, receipts or cancellations | 0   | 0   |

Five of the 410,000 background jobs started in each test. All the others kept a place. I let the nine in-flight calls in the paced test settle after the minute ended, without admitting more jobs. Both runs finished with every grant accounted for.

There are two very different queues here. In the all-at-once test I saw as many as 263,696 jobs still waiting for transfer from their intake journals at a sampling point. By the end of the minute, that number was zero. **The transfer backlog had drained. The model backlog was still 409,995.** Publishing just the first queue’s depth would have made a heavily overloaded system look healthy.

### Did the shared ledger get faster?

I measured the real time the local machine spent making each scheduling decision for a batch. The ledger measurement starts after the groups have nominated their candidates. It includes checking the waiting positions and provider budgets, issuing grants and updating the ledger.

| Ledger batch p95 | Earlier | Revised |
| --- | --- | --- |
| All at once | 44.61 ms | 23.79 ms |
| Paced | 35.23 ms | 29.67 ms |

Including the group decisions, the revised p95 was 24.48 ms in the burst and 30.33 ms in the paced run. Both are below the simulation’s 32 ms step. The simulation advances virtual time independently of the time spent writing journals, transferring positions and making decisions. It never opened a million live sockets. I would still need a distributed test measuring real arrivals, storage latency, network trips and provider responses before making a production throughput claim.

## The wait I still need to solve

I ran one more test with 5,000 customers and 50 repairs arriving over ten seconds. This time I let Chat use its normal retries and timed each successful request from its **first attempt**. The simulated providers held each call for four seconds.

The median time to launch fell from 12.25 seconds to 11.63 seconds. The p95 went from 42.13 seconds to **42.27 seconds**. Both versions completed 456 calls. Once a request depends on a slot opening and its next retry lining up with that opening, saving a few hundred milliseconds inside the scheduler has very little effect on that tail.

For the next experiment I want two timestamps for every delayed start. When was there first enough capacity for *this particular request*? When did its owner next ask for it? The gap tells me how much time I could recover with better wake timing. The rest tells me how much demand the available models can actually serve.

That brings me back to the person chatting all afternoon. Their opt-out work can keep moving. If a repair needs inference while every suitable model is full, the most useful thing the system can do is remember whose turn it is, return control to the workspace and show exactly how long the repair has been waiting.
