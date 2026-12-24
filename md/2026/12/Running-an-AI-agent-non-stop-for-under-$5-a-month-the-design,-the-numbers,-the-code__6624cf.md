---
title: "Running an AI agent non-stop for under $5 a month: the design, the numbers, the code"
source: https://garrettstimpson.ca/posts/2026/12/24/central-intake-non-stop-ai-agent-under-5-dollars-a-month/
source_host: garrettstimpson.ca
clip_date: 2026-12-25T04:30:08+08:00
trace_id: 46fd722f-d1aa-44d1-b34b-9bf27fa8a571
content_hash: e8e2d24987eabe47f18b382f4eea808ba3aabf72d52526e21d2adafb972e2a48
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
notion_page_id: 44075244-d011-8169-acbb-dc49cdc81176
ioc: null
---

## Abstract

An agent that runs all day spends most of its money on two things: text the model read a moment ago, and checks that find nothing. [Killing the n²](https://garrettstimpson.ca/posts/2026/12/23/killing-the-n2-polynomial-behind-always-on-ai-agent/) worked out the math of avoiding both and left the measurements for later. These are the measurements, with the design and code to try it yourself. “Central intake” is just the name for the one place all the model requests go through.

The example is an agent that never stops. It checks five things every half hour, does one 100-step job a day and answers 20 messages a day. At Cloudflare’s list prices for DeepSeek V4.1 Flash, that costs:

|     | A month |
| --- | --- |
| A plain agent loop | US$150.41 |
| With central intake | US$2.62 |
| With central intake, if every run finds the provider’s cache empty | US$4.64 |

That is 97% to 98% less. The parts behind it work with real models today. A 40-report job fell from US$0.2152 to about US$0.027, 87% less, with the same correct answer. Loops that watch for changes woke the model on 2.2% of their looks. Recall answered 39 of 39 questions where a plain chat window got 9.

The monthly totals are calculated from those list prices and the token sizes measured in our tests. Your own total depends on how big your requests are, and `month.mjs` lets you put in your own numbers. A budget governor holds the ceiling either way: set it to US$5 and work that would go over waits its turn, while the watching carries on.

You can try it in a few minutes. Section 11 has the complete code, about 400 lines with no dependencies, and 16 tests that run without a provider or a key. Section 10 is a brief you can paste to a coding agent.

Three kinds of number appear here. **Live** means real models answered. **Calculated** means the code in this paper worked it out. **Arithmetic** means a formula applied to either.

*This text was drafted with AI help from measured notes. The code was extracted from this page and run before posting.*

## 1\. The system

Central intake is the one place every model request passes through. An agent’s app talks to the intake, and the intake talks to the model providers.

```sql
  targets: files, folders, ports, pages
              |
        [ i-love-gary ]      looks without a model, wakes on change
              |
        [ agent + held net ] keeps its summary still between jumps
              |
  ============ central intake ============
    reads run ahead     answers a known opening with no model
    order               what never changes goes first
    short tool list     only where nothing is cached
    budget governor     the month cannot pass its limit
    pacing and lanes    spreads starts over time and providers
  ========================================
        |             |             |
    provider A    provider B    your hardware
```

Each part goes after a different cost, so the savings multiply:

| Part | What it does to the polynomial | Theory |
| --- | --- | --- |
| Order and caching | the square term is multiplied by r | Result 1 |
| Held net and recall | the square term goes to 0 | Results 2 to 4 |
| Reads run ahead | fewer calls: n becomes n - a·H(s) | Result 5 |
| Short tool list | a smaller front, only when r is near 1 | Result 6 |
| i-love-gary | runs per day reach a finite limit | Result 7 |
| Pacing | same cost, no repeating bursts | Result 8 |

Here r is the price of repeated input as a share of new input.

## 2\. The price list decides the design

These are [Cloudflare Workers AI](https://developers.cloudflare.com/workers-ai/platform/pricing/) list prices per million tokens, read on 24 December 2026:

| Model | New input | Repeated input | Output | r   |
| --- | --- | --- | --- | --- |
| DeepSeek V4.1 Flash | $0.30 | $0.006 | $1.20 | 0.02 |
| GLM-5.3 Flash | $0.15 | $0.03 | $0.50 | 0.20 |
| gpt-oss-120b | $0.35 | none listed | $0.75 | 1   |
| Llama 3.3 70B fast | $0.293 | none listed | $2.253 | 1   |
| DeepSeek V4 Pro | $1.32 | $0.044 | $3.96 | 0.03 |
| GLM-5.3 | $1.40 | $0.26 | $4.40 | 0.19 |

With q for the price of output as a multiple of new input, every run costs

```
bill = r·input + (1 - r)·fresh + q·output
```

where fresh is input the provider has not just read. On DeepSeek V4.1 Flash one output token costs as much as 4 new input tokens or 200 repeated ones. So the order of work is: stop buying text twice, stop making needless calls, then write less.

## 3\. The caching network

A provider gives the repeated price only for the opening a request shares with an earlier one. One changed character near the top makes everything after it new. Four rules keep the opening intact.

**Order by odds of change per token.** If part i has s tokens and changes between calls with chance p, sort by `p / (s·(1 - p))`, lowest first. A large part that rarely changes goes first. A small part that changes often goes last. For independent parts this order is optimal, and the tests check it against every permutation of 200 random cases.

**The clock stays put.** The time and any per-turn guidance sit right behind the message that opened the turn, not at the very end. If they follow the newest message, they move at every step, and everything between the old place and the new one is bought again.

**Go back to the same place.** Every request of one account and model carries the same affinity key, because a cache only helps on the machine that holds it.

**The held net.** Long jobs need a bounded summary, called the net. The obvious way is to lay it out again for each call with the newest facts on top. That is the expensive way, because the net and everything behind it is new every time. Instead, lay it out once, let new steps pile up behind it word for word, and lay it out again only when the pile is about as large as the net:

```
c(g) = 1 + (1 - r)(K - 1 + b)/g + r·g/2 + r·(K - 3/2 + b)
g*   = √( 2(1 - r)(K - 1 + b) / r )
```

b is the size of the net in steps, K the number of recent steps kept whole, and g the number of calls between jumps. With K = 2, b = 11 and r = 0.02, a net rebuilt at every call costs 13.0 steps of input per call. Held for 11 calls it costs 2.41, and at the best jump of 34 calls, 1.92.

**Live.** One task, same model and same build: read 40 reports one at a time, then rank every site and add up a total.

|     | Requests | Repeated input | Cost |
| --- | --- | --- | --- |
| Net rebuilt every call | 62  | 52.6% | US$0.2152 |
| Net held | 46  | 93.9% and 95.2% | US$0.0339 and US$0.0288 |
| Net held, clock fixed in place | 46  | 95.2% to 96.3% | US$0.0250 to US$0.0310 |

Every run in the table got the ranking and the total right. The last row averages US$0.0274, which is 87% less. At 60 reports, two of three held runs finished correctly. The third ran into a limit on reply length.

## 4\. Compression that doesn’t rewrite

The intake does not paraphrase text to make it shorter. It chooses what to send.

**Recall.** In a long chat, only the newest messages are sent whole. Older lines come back when the question points at them. Each word is worth one unit shared among the lines that hold it, so rare words point hard and common words hardly at all. A second step follows the found lines to their neighbours. The recalled lines go behind the recent messages, where they cannot disturb the cached opening.

**Live**, 39 questions over three 60-message chats: 39 of 39 right with recall and 9 of 39 without. Average input fell from 12,921 to 7,234 tokens a turn.

**The short tool list.** An agent with 50 tools sends tens of kilobytes of definitions with every request. On a model with no cache discount, tools the account doesn’t use go out as a name and one sentence. If the model reaches for one, it is asked again with the full list. **Live**, on a model with no discount: about 40% cheaper once the account’s tools were learned, and 20 of 20 tasks right.

On a model with a deep discount the same trick costs more than it saves, because editing the list makes the whole request new. The held net flips the other way: with no discount, g\* falls to about zero and holding only makes requests longer. **One intake needs opposite rules for different models.** The table in section 8 shows it.

## 5\. The i-love-gary loop

The name spells the algorithm: **I** dle **L** ook, **O** nly **V** erified **E** vents, then **G** ate, **A** nswer, **R** eport, **Y** ield.

An ordinary agent loop asks the model “has anything changed?” every few minutes, all day, and pays for each “no”. This loop answers that question itself.

1.  **Idle look.** The app takes a print of the target: a file’s bytes, a folder’s names, sizes and times, a page’s status code, whether a port is open, whether a program runs. No model is involved.
2.  **Only verified events.** The print is compared with the one from the last look the model *answered*.
3.  **Gate.** The model is woken for four reasons only: the first look, a change, a full day since its last answer, or three failed looks in a row.
4.  **Answer.** The agent runs, and is told why it was woken and what it found last time.
5.  **Report.** Its last line is `LOOP: CHANGED`, `QUIET` or `DONE`, with a few words on what it found.
6.  **Yield.** The loop sets its next look. An interval the person chose is kept. A loop that sets its own pace doubles its wait while things are quiet, up to 32 times, and snaps back on news.

Four details make it safe to leave alone for months:

-   **No change is lost.** The stored print moves only after an answer. If the model is busy or fails, the next look still differs and asks again.
-   **A failed look is never “unchanged”.** Three in a row wake the model.
-   **Ticks never overlap**, and three runs without an answer pause the loop instead of burning money.
-   **Every loop has a lifetime**, seven days unless told otherwise, so nothing runs forever by accident.

If changes arrive at a rate of λ a day, then however often the loop looks, the model runs at most

```
λ / (1 - e^(-λ))   times a day
```

At one change a day that is 1.58 runs, whether it looks every five minutes or every second. An ordinary five-minute loop makes 288.

**Live.** Four loops made 546 looks over their first day. 16 reached the model, and 4 of those were first looks. After that, 2.2% of looks woke it. The test is planned to run for seven days.

A look sees only what it is pointed at. Something that changes and changes back between two looks is missed, and a page whose text changes behind the same status code needs a better print.

## 6\. Reads run ahead

A repeated task tends to open with the same reads. When two runs in a row opened the same way, the intake answers the third opening itself with those reads and asks no model. The model starts with the results in front of it. Every fifth time it is left alone, so an outdated plan gets noticed.

If a run is ordinary with chance s, this covers `(4/5)·s³` of runs: 69% at s = 0.95 and 10% at s = 0.5.

The second form is a list. A model reading report 1, 2, 3 will want 4, so the intake adds the next reads to the ones it asked for, and never more than it has already followed.

Only tools that read are ever run ahead. Commands never are. Plans hold tool names and arguments, never results, and belong to one account.

**Live**, four loops: 20 of 24 eligible ticks were opened by the intake. Provider calls per tick fell from 4.1 to 3.5, and all 32 answers were right. The money saved is small, about 6% a tick, because those calls were mostly repeated text. What it buys is time and room under the provider’s limits.

## 7\. Dispersal across inference

A loop can be cheap and still fail, if it wakes in the same second as everyone else’s. The load gets spread out in four ways.

**By gate.** Take a million five-minute loops at 7 model calls a run. Ungated, that is 1.4 million calls a minute. Gated at one change a day it is about 7,700. This is the largest effect by far.

**By phase.** Each loop gets its own second inside its interval, worked out from its id, so it is the same after a restart. In the tests, 100,000 loops spread over 300 seconds land between 230 and 450 a second. Without a phase they could all land in one.

**By spacing.** A provider allows a number of starts in any 60 seconds. A burst that fills the window frees it all at once a minute later and repeats, which is the polynomial z⁶⁰ - 1 from the theory. Once half the window is used, the pacer hands out starts evenly. At 300 a minute, that is one every 0.2 seconds.

**By lane.** With several providers, each account has a home lane, because that is where its text is cached. It moves only when the wait at home is long and another lane is sooner. In the tests, 3,000 calls at once over three lanes finish almost three times sooner than over one, and an account under no pressure never moves. Moving has a price: the new lane reads the whole request at full price the first time.

Retries need the same care. When a provider is full, wait the time it names plus a second or so of your own, different for each account. If everyone waits exactly 15 seconds, the crowd simply returns together.

**Dispersal creates no capacity.** The example agent makes 7,458 calls a month. A million of them need about 173,000 starts a minute on average, down from 1.29 million without the gate, and someone has to supply that.

## 8\. What it costs, model by model

**Calculated** with `month.mjs`, for the non-stop agent of the abstract, with 2% of looks finding a change:

| Model | Plain loop | Caching only | i-love-gary only | Both | Both + held net | Same, always cold |
| --- | --- | --- | --- | --- | --- | --- |
| DeepSeek V4.1 Flash | $150.41 | $19.15 | $29.29 | $8.53 | **$2.62** | **$4.64** |
| GLM-5.3 Flash | $74.65 | $21.07 | $14.56 | $6.08 | **$3.91** | **$4.74** |
| gpt-oss-120b | $171.86 | $171.86 | $33.61 | $33.61 | $36.68 | $36.68 |
| Llama 3.3 70B fast | $152.90 | $152.90 | $29.53 | $29.53 | $32.11 | $32.11 |
| DeepSeek V4 Pro | $654.45 | $84.77 | $127.72 | $37.62 | $12.13 | $20.90 |
| GLM-5.3 | $695.23 | $186.26 | $135.63 | $55.13 | $34.30 | $42.14 |

Two models land under US$5. No single part gets there alone. The model with the lowest price for new input is not the cheapest at the end, because once the intake works, the price of repeated input matters more.

How often things change matters less than you might expect. On DeepSeek V4.1 Flash with a warm cache:

| Looks that find a change | 0%  | 2%  | 5%  | 10% | 20% |
| --- | --- | --- | --- | --- | --- |
| A month | $2.40 | $2.62 | $2.94 | $3.48 | $4.57 |

**The governor.** An average doesn’t help you in a bad month, so the budget arrives as a steady trickle, each call reserves its worst case before it starts, and what it didn’t use goes back. When the trickle runs dry, model work waits its turn. The looks cost nothing and never stop. In the tests, a deliberately greedy agent given US$5 spends between $4.80 and $5.00 in 30 days and is never refused, only delayed.

### At scale

**Arithmetic**, model cost only:

| Non-stop agents | Plain loop, a month | Central intake, warm to cold | Saved |
| --- | --- | --- | --- |
| 1   | $150 | $2.62 to $4.64 | about $146 to $148 |
| 1,000 | $150,410 | $2,620 to $4,640 | about $146,000 to $148,000 |
| 1,000,000 | $150.4 million | $2.6 to $4.6 million | about $146 to $148 million |

For long jobs alone, using the live 40-report runs: a million such jobs cost US$215,200 with a net rebuilt at every call and about US$27,400 with the held net, a saving of about US$188,000.

### On your own hardware

Everything above pays a provider’s list price. Someone running their own GPUs at scale can expect to pay much less, and there is a public figure to check that against. DeepSeek [published one day of its own serving](https://github.com/deepseek-ai/open-infra-index/blob/main/202502OpenSourceWeek/day_6_one_more_thing_deepseekV3R1_inference_system_overview.md) in February 2025: 608 billion input tokens, 342 billion of them from cache, and 168 billion output tokens, on an average of 226.75 nodes of 8 GPUs. At $2 a GPU-hour that cost $87,072.

At the DeepSeek V4.1 Flash list prices, the same tokens would cost about $283,000. So that fleet ran at under a third of the list price, on rented GPUs. If owned GPUs came to $1 an hour with power, hosting and wear included, it would be under a sixth. The models differ, so read this as a scale and not a quote.

```
cost of one agent = node price per hour / 3600 × node seconds it uses / share of time the node is busy
```

From the published throughput, one non-stop agent needs somewhere between 220 and 855 node seconds a month, depending on how nearly free the cached tokens are. That is $0.99 to $3.80 on a $16-an-hour node, and half that at $8.

The last term is the catch. A node at that price costs about $11,500 a month whether it works or not. At $2.86 an agent (the same workload at list price), that takes about 4,000 non-stop agents to match. Below that, renting by the token wins. Above it, your own hardware does, and the intake helps twice: it cuts the work, and dispersal keeps the machines evenly busy.

## 9\. What has been shown, and what to try next

**Live, with real models:** the held net, the clock’s place, recall, the short tool list, reads run ahead, and the loop’s gate. All of these run in Agent Garrett today, along with even pacing and overflow to a second provider.

**In this paper’s code only:** the monthly governor, the loop phase and the lanes with patience. They are tested here and are not a description of the live service.

**Open, and good places to start:**

-   Run the routine for a full month and compare the bill with the calculation. That has not been done yet.
-   Put in your own request sizes. Everyday requests are larger than the test ones, so expect a higher total until yours are trimmed. The governor keeps the month inside its budget in the meantime by making work wait.
-   Measure your provider’s cache. In one probe an opening was still held after 45 minutes and another was gone after 30, which is why the table has a cold column.
-   Try other kinds of work. Answer quality was checked on the tasks described here.

So “non-stop” means the agent never stops watching, and thinks when there is something to think about. A model that generates text around the clock will not fit in US$5.

### What may be new

Prompt caching, speculative tool calls, deferred tool loading and checking before calling a model all exist elsewhere. [PASTE](https://arxiv.org/html/2603.18897) runs predicted tool calls early to save time. [Don’t Break the Cache](https://arxiv.org/html/2601.06007) measures how prompt layout affects caching. [TokenPilot](https://arxiv.org/pdf/2606.17016) stabilises the opening of a request. The findings below did not turn up in a short search of published work, which is not proof that nobody has them:

-   **Tidying up can cost more than never tidying.** With a summary rebuilt at every call, simply letting the conversation grow was cheaper for any run under about 1,200 calls (K = 2, b = 11, r = 0.02).
-   **Reordering a summary isn’t enough.** Sorting it oldest first saved about 43% in replay, against 84% for holding it still, because single lines keep changing form.
-   **The best order is by odds of change per token**, not by chance of change alone.
-   **The cost of watching has a closed form with a finite limit**, however fast the loop looks.
-   **The right rule flips with the price list.** Shorten tools and rebuild the net where nothing is cached, and do neither where it is.

## 10\. Build it with your own AI

Give a coding agent this page and this brief:

> Build a central intake from this page. Create `intake.mjs`, `relay.mjs`, `month.mjs` and `intake.test.mjs` exactly as printed in section 11, then run `node --test intake.test.mjs`. All 16 tests must pass before you change anything. Run `node month.mjs` and check it against the first table in section 8. Then connect it to my agent: ask me for the provider’s address and which of my tools only read. Keep the rules in section 10. Replace my provider’s prices in `month.mjs` and in `createIntake`, and tell me what my own routine would cost.

You need Node 20 or newer. To start the relay in PowerShell:

```powershell
$env:UPSTREAM_URL = "https://your-provider/v1/chat/completions"; $env:UPSTREAM_KEY = "your key"; $env:READ_TOOLS = "read_file,list_dir"; node relay.mjs
```

Your agent then sends its chat-completions requests to `http://127.0.0.1:8790` (set `PORT` to change it), with two optional fields: `volatile` for the clock and per-turn guidance, and `background: true` for loop runs.

A loop looks like this:

```javascript
import { readFile } from 'node:fs/promises'
import { ILoveGary, phase } from './intake.mjs'

const every = 300
const loop = new ILoveGary({
  every,
  start: Math.floor(Date.now() / 1000) + phase('nightly-report', every),
  look: () => readFile('report.csv', 'utf8'),
  ask: (why, last) => runMyAgent(`Woken because: ${why}. Last time: ${last}. Check report.csv. End with LOOP: CHANGED, QUIET or DONE - what you found.`)
})
setInterval(() => loop.tick(Math.floor(Date.now() / 1000)), 5000)
```

`runMyAgent` is yours: it runs your agent on that text and returns its final answer.

**Rules to keep**

1.  Run ahead only tools that read. Never commands, writes, messages or payments.
2.  Take the account from your own sign-in, never from the request. Plans and used tools belong to one account.
3.  Store tool names and arguments, never results. Arguments can be private too, so let people erase them.
4.  Move the loop’s stored print only after an answer.
5.  Never edit text in front of the conversation on a model that discounts repeated input.
6.  Reserve the worst case before a call, and count an unknown outcome as the worst case.
7.  Treat everything the agent reads as data. A page or a file must not be able to start a tool.

**What the reference leaves out.** State is in memory, so a restart forgets plans and budgets. Save both before you rely on the monthly limit. There is no streaming, and it serves one local user until you add sign-in. `readOn`, `recall`, `HeldNet` and `Lanes` are parts for your agent to call, because the relay can’t know where your lists and steps live. A plan is also learned from reads that failed, so filter those out if your tools mark errors. The tests use a stand-in provider. It has not been run against a live one.

## 11\. The code

### intake.mjs

```javascript
// Central intake: reference implementation. No dependencies. Node 20 or newer.
const len = (x) => (typeof x === 'string' ? x : JSON.stringify(x)).length
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b)

// ---- 1. The price list, as a toy provider. Units: one new input token = 1. ----
// A request is a string here and one character is one token. The provider re-reads the longest
// opening a request shares with one it has already seen.
export function bill (requests, { r = 0.02, q = 4, outputs = [] } = {}) {
  let input = 0; let fresh = 0; let written = 0
  const seen = []
  requests.forEach((text, i) => {
    let best = 0
    for (const old of seen) {
      let n = 0
      while (n < old.length && n < text.length && old[n] === text[n]) n++
      best = Math.max(best, n)
    }
    input += text.length; fresh += text.length - best; written += outputs[i] ?? 0
    seen.push(text)
  })
  return { input, fresh, written, cost: r * input + (1 - r) * fresh + q * written }
}

// ---- 2. Order: what never changes first, what always changes last. ----
// `volatile` (clock, per-turn guidance) sits behind the message that OPENED the turn and stays there
// while the turn grows, so a later step never moves it.
export function arrange ({ system, history = [], opener, volatile = '', steps = [] }) {
  return [
    { role: 'system', content: system },
    ...history,
    opener,
    ...(volatile ? [{ role: 'system', content: volatile }] : []),
    ...steps
  ]
}

// Best order for independent parts: lowest odds of change per token first.
export const orderParts = (parts) =>
  [...parts].sort((a, b) => a.p / (a.size * (1 - a.p)) - b.p / (b.size * (1 - b.p)))

// ---- 3. The held net: a bounded summary that moves in jumps. ----
// render(oldSteps) must return a string of bounded size. It is called only at a jump.
export class HeldNet {
  constructor ({ render, hold = 32000, keep = 2 }) {
    Object.assign(this, { render, hold, keep, net: '', from: 0, jumps: 0 })
  }

  view (steps) {
    if (steps.length < this.from) { this.net = ''; this.from = 0 } // a new turn
    const loose = steps.slice(this.from, Math.max(this.from, steps.length - this.keep))
    if (loose.reduce((n, s) => n + len(s), 0) > this.hold) {
      this.from = steps.length - this.keep
      this.net = this.render(steps.slice(0, this.from))
      this.jumps++
    }
    return { net: this.net, rounds: steps.slice(this.from) }
  }
}

// How many calls to hold a net of b rounds (b = net size / round size, K = rounds kept).
export const bestJump = ({ K = 2, b = 0, r = 0.02 }) => Math.sqrt(2 * (1 - r) * (K - 1 + b) / r)

// ---- 4. Recall: rare words point at old lines, and those lines point at others. ----
const STOP = new Set(('a an and are as at be but by did do does for from had has have how i in is it its me my of on or ' +
  'our so that the their them then there they this to was we were what when where which who why will with you your').split(' '))
const words = (t) => [...new Set((t.toLowerCase().match(/[\p{L}\p{N}]+/gu) ?? []).filter((w) => !STOP.has(w)))]

export function recall (lines, question, { most = 8, chars = 1600, wide = 32, narrow = 6 } = {}) {
  const held = new Map()
  const of = lines.map(words)
  of.forEach((ws, i) => ws.forEach((w) => held.set(w, [...(held.get(w) ?? []), i])))
  const asked = words(question).slice(0, 32)
  const score = new Map()
  for (const w of asked) {
    const at = held.get(w) ?? []
    if (at.length <= wide) for (const i of at) score.set(i, (score.get(i) ?? 0) + 1 / at.length)
  }
  const top = Math.max(0, ...score.values())
  const first = [...score].filter(([, s]) => s >= top / 2).sort((a, b) => b[1] - a[1] || b[0] - a[0]).slice(0, 8)
  const next = new Map()
  for (const [i] of first) {
    const links = new Map()
    for (const w of of[i].filter((w) => !asked.includes(w) && w.length >= 4).slice(0, 48)) {
      const at = held.get(w)
      if (at.length <= narrow) for (const j of at) if (j !== i) links.set(j, [...(links.get(j) ?? []), w])
    }
    for (const [j, by] of links) {
      if (by.length >= 2 || of[j].some((w) => asked.includes(w))) next.set(j, Math.max(next.get(j) ?? 0, by.length))
    }
  }
  const order = [...first.map(([i]) => i), ...[...next].sort((a, b) => b[1] - a[1]).map(([j]) => j)]
  const out = []; let used = 0
  for (const i of new Set(order)) {
    const cost = Math.min(320, lines[i].length)
    if (out.length < most && used + cost <= chars) { out.push(i); used += cost }
  }
  return out.sort((a, b) => a - b).map((i) => lines[i].slice(0, 320))
}

// ---- 5. Reads run ahead: a repeated task opens with the reads it needed last time. ----
// Store tool names and arguments only, never results. Only tools on your own read-only list.
export class Plans {
  constructor ({ audit = 5 } = {}) { this.audit = audit; this.map = new Map() }
  open (key) {
    const p = this.map.get(key)
    if (!p?.confirmed) return null
    p.uses++
    return p.uses % this.audit === 0 ? null : p.reads // every fifth use the model is left alone
  }

  settle (key, reads, helped = false) {
    const p = this.map.get(key) ?? { reads: null, confirmed: false, uses: 0 }
    if (helped) { if (!same(reads, p.reads)) p.confirmed = false } else p.confirmed = same(reads, p.reads) && reads.length > 0
    p.reads = reads
    this.map.set(key, p)
  }
}

// A model working down a list gets the next items with its own request, never more than it has followed.
export function readOn (list, asked, { most = 24 } = {}) {
  const at = [...new Set(asked)].map((x) => list.indexOf(x))
  if (at.length < 2 || at[0] < 0 || at.some((n, i) => n !== at[0] + i)) return []
  return list.slice(at.at(-1) + 1).slice(0, Math.min(at.length, most))
}

// ---- 6. A short tool list, only for models that give no discount for repeated text. ----
export function leanTools (tools, { used = new Set(), text = '', r = 1 } = {}) {
  if (r < 0.5) return { tools, cut: new Set() } // cached: any edit makes the whole request new
  const cut = new Set()
  const out = tools.map((t) => {
    const f = t.function
    if (used.has(f.name) || new RegExp(`\\b${f.name}\\b`).test(text)) return t
    cut.add(f.name)
    const first = (f.description ?? '').split(/(?<=[.!?])\s/)[0]
    return { type: 'function', function: { name: f.name, description: `${first} Call it to see its parameters.`, parameters: { type: 'object', properties: {} } } }
  })
  return len(out) <= 0.8 * len(tools) ? { tools: out, cut } : { tools, cut: new Set() }
}

// ---- 7. The loop: look without a model, wake on change, slow down when quiet. ----
export class Watch {
  constructor ({ full = 86400, blind = 3 } = {}) { Object.assign(this, { full, blind, seen: undefined, at: -Infinity, misses: 0 }) }
  // print: any string that is equal while nothing changed, or null when the look failed.
  why (now, print) {
    if (this.at > -Infinity && now - this.at >= this.full) return 'full'
    if (print === null) return ++this.misses >= this.blind ? 'blind' : null
    this.misses = 0
    if (this.seen === undefined) return 'first'
    return print !== this.seen ? 'changed' : null
  }

  // Call this only when the model ANSWERED, so a failed run never loses a change.
  answered (now, print) { if (print !== null) this.seen = print; this.at = now; this.misses = 0 }
}

// Wait before the next tick of a loop that sets its own pace: double while quiet, snap back on news.
export const nextDelay = ({ base = 300, quiet = 0, min = 60, max = 21600 }) =>
  Math.min(max, Math.max(min, base * 2 ** Math.min(quiet, 5)))

// i-love-gary: Idle Look, Only Verified Events: Gate, Answer, Report, Yield.
// look() returns a print of the target and uses no model. ask(why, last) runs the agent and returns its answer,
// whose last line is `LOOP: CHANGED | QUIET | DONE - <what it found>`.
export class ILoveGary {
  constructor ({ look, ask, every = 0, life = 7 * 86400, start = 0, ...gate }) {
    Object.assign(this, { look, ask, every, ends: start + life, due: start, gate: new Watch(gate), quiet: 0, fails: 0, runs: 0, checks: 0, last: '', state: 'active' })
  }

  // Call it whenever you like. It returns the state, and `due` says when it next has something to do.
  async tick (now) {
    if (this.state !== 'active' || now < this.due || this.busy) return this.state
    if (now >= this.ends) return (this.state = 'expired')
    this.busy = true // ticks never overlap
    try {
      this.checks++
      const print = await Promise.resolve().then(this.look).catch(() => null) // idle look
      const why = this.gate.why(now, print) // gate: only a verified event passes
      if (why) {
        this.runs++
        const answer = await Promise.resolve().then(() => this.ask(why, this.last)).catch(() => '') // answer
        const said = /^LOOP: (CHANGED|QUIET|DONE)\b(?! \|)(?: - )?(.*)$/m.exec(answer ?? '') // report
        if (!answer) {
          if (++this.fails >= 3) this.state = 'paused'
        } else {
          this.gate.answered(now, print)
          this.fails = 0
          this.quiet = said?.[1] === 'QUIET' ? this.quiet + 1 : 0
          this.last = said?.[2] || answer.slice(0, 400)
          if (said?.[1] === 'DONE') this.state = 'done'
        }
      }
      const base = this.every || 300 // yield: a fixed pace is kept as asked, except after failures
      this.due = now + (this.fails ? Math.min(21600, base * 2 ** this.fails) : this.every || nextDelay({ quiet: this.quiet }))
    } finally { this.busy = false }
    return this.state
  }
}

// ---- 8. The governor: the month cannot cost more than the budget. ----
// Money arrives at a steady rate. A call reserves its worst case and gives back what it did not use.
export class Budget {
  constructor ({ month = 5, burst = 0.1, days = 30 }) {
    Object.assign(this, { rate: (month - burst) / (days * 86400), burst, left: burst, at: 0, spent: 0 })
  }

  fill (now) { this.left = Math.min(this.burst, this.left + (now - this.at) * this.rate); this.at = now }
  // Returns 0 when the call may start, or the seconds to wait. Never drops work.
  reserve (now, worst) {
    if (worst > this.burst) throw new RangeError('one call may cost more than the burst')
    this.fill(now)
    if (this.left < worst) return Math.ceil((worst - this.left) / this.rate)
    this.left -= worst; this.spent += worst
    return 0
  }

  settle (worst, actual) { this.left = Math.min(this.burst, this.left + worst - actual); this.spent += actual - worst }
}

// ---- 9. Pacing: at most `limit` starts in any 60 seconds, evenly spaced once half are used. ----
export class Pacer {
  constructor (limit) { this.limit = limit; this.starts = [] }
  peek (now) {
    this.starts = this.starts.filter((t) => t > now - 60)
    const n = this.starts.length
    let at = now
    if (n >= this.limit / 2) at = Math.max(at, this.starts[n - 1] + 60 / this.limit)
    if (n >= this.limit) at = Math.max(at, this.starts[n - this.limit] + 60)
    return at
  }

  next (now) { const at = this.peek(now); this.starts.push(at); return at }
}

// ---- 10. Dispersal: loops spread over time and over providers. ----
// A loop's own second inside its interval, the same after every restart. Use it as ILoveGary's `start`.
export function phase (id, every) {
  let h = 2166136261
  for (const c of id) h = Math.imul(h ^ c.codePointAt(0), 16777619)
  h ^= h >>> 16; h = Math.imul(h, 0x85ebca6b); h ^= h >>> 13
  return (h >>> 0) % every
}

// Several providers, each with its own limit. An account stays on its home lane, where its text is cached,
// and moves only when the wait there is longer than `patience` seconds and another lane is sooner.
export class Lanes {
  constructor (limits, { patience = 10 } = {}) { this.lanes = limits.map((n) => new Pacer(n)); this.patience = patience }
  start (id, now) {
    const home = phase(id, this.lanes.length)
    const waits = this.lanes.map((lane) => lane.peek(now))
    const best = waits.indexOf(Math.min(...waits))
    const lane = waits[home] - now > this.patience && waits[best] < waits[home] ? best : home
    return { lane, at: this.lanes[lane].next(now) }
  }
}
```

### relay.mjs

```javascript
// The intake as a relay in front of any chat-completions API that supports tools.
// UPSTREAM_URL=https://.../chat/completions UPSTREAM_KEY=... READ_TOOLS=read_file,list_dir node relay.mjs
import http from 'node:http'
import { createHash } from 'node:crypto'
import { pathToFileURL } from 'node:url'
import { Budget, Pacer, Plans, arrange, leanTools } from './intake.mjs'

const hash = (x) => createHash('sha256').update(JSON.stringify(x)).digest('hex')
const calls = (m) => m?.tool_calls ?? []
const ask = (c) => ({ name: c.function.name, arguments: c.function.arguments })

export function createIntake ({ upstream, reads, price = { input: 0.30, cached: 0.006, output: 1.20 }, limit = 300, month = 5, now = () => Date.now() / 1000, sleep = (s) => new Promise((resolve) => setTimeout(resolve, s * 1000)) }) {
  const readable = new Set(reads)
  const accounts = new Map()
  const pacer = new Pacer(limit)
  const cost = (u = {}) => {
    const cached = u.prompt_tokens_details?.cached_tokens ?? 0
    return ((u.prompt_tokens - cached) * price.input + cached * price.cached + u.completion_tokens * price.output) / 1e6
  }

  // `account` must come from your own authentication, never from the request body.
  return async function complete (account, { volatile = '', background = false, ...body }) {
    if (!accounts.has(account)) {
      const budget = new Budget({ month }); budget.at = now()
      accounts.set(account, { plans: new Plans(), used: new Set(), budget })
    }
    const { plans, used, budget } = accounts.get(account)
    const msgs = body.messages
    const open = msgs.findLastIndex((m) => m.role === 'user')
    const steps = msgs.slice(open + 1)
    const made = steps.flatMap(calls)
    const key = hash([msgs[open].content, body.tools])
    const offered = new Set((body.tools ?? []).map((t) => t.function.name))
    const free = (body.tool_choice ?? 'auto') === 'auto' && body.parallel_tool_calls !== false

    // Reads run ahead: no model, no charge.
    if (!steps.length && free) {
      const plan = plans.open(key)
      if (plan?.every((c) => readable.has(c.name) && offered.has(c.name))) {
        const run = hash([account, key, now(), Math.random()]).slice(0, 12)
        return { ahead: true, choices: [{ index: 0, finish_reason: 'tool_calls', message: { role: 'assistant', content: null, tool_calls: plan.map((c, i) => ({ id: `ahead_${run}_${i}`, type: 'function', function: c })) } }] }
      }
    }

    const messages = msgs[0].role === 'system'
      ? arrange({ system: msgs[0].content, history: msgs.slice(1, open), opener: msgs[open], volatile, steps })
      : [...msgs.slice(0, open + 1), ...(volatile ? [{ role: 'system', content: volatile }] : []), ...steps]

    const send = async (tools) => {
      const request = { ...body, messages, ...(tools ? { tools } : {}), max_tokens: body.max_tokens ?? 4096 }
      // Bytes are an upper bound on tokens for text; every one is priced as new.
      const worst = (Buffer.byteLength(JSON.stringify(request)) * price.input + request.max_tokens * price.output) / 1e6
      for (let wait; (wait = budget.reserve(now(), worst)) > 0;) await sleep(wait)
      if (background) await sleep(Math.max(0, pacer.next(now()) - now()))
      let paid = worst // an unknown outcome counts as the worst case
      try {
        const answer = await upstream(request, hash([account, body.model]).slice(0, 32))
        if (answer.usage) paid = cost(answer.usage)
        return answer
      } catch (error) {
        if (error.status) paid = 0 // the provider refused it, so nothing ran
        throw error
      } finally { budget.settle(worst, paid) }
    }

    const lean = leanTools(body.tools ?? [], { used, text: String(msgs[open].content), r: price.cached / price.input })
    let answer = await send(body.tools && lean.tools)
    if (calls(answer.choices[0].message).some((c) => lean.cut.has(c.function.name))) {
      for (const c of calls(answer.choices[0].message)) used.add(c.function.name)
      answer = await send(body.tools) // it reached for a shortened tool: ask again with the whole list
    }
    const reply = calls(answer.choices[0].message)
    for (const c of reply) used.add(c.function.name)

    // The opening of a run ends at the first step that is not a read.
    const plain = made.every((c) => readable.has(c.function.name))
    if (plain && !(reply.length && reply.every((c) => readable.has(c.function.name)))) {
      plans.settle(key, made.map(ask), made.some((c) => c.id.startsWith('ahead_')))
    }
    return answer
  }
}

export const overHttp = (url, key) => async (request, affinity) => {
  const res = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json', authorization: `Bearer ${key}`, 'x-session-affinity': affinity }, body: JSON.stringify({ ...request, stream: false }) })
  if (!res.ok) throw Object.assign(new Error(`upstream answered ${res.status}`), { status: res.status })
  return res.json()
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const complete = createIntake({ upstream: overHttp(process.env.UPSTREAM_URL, process.env.UPSTREAM_KEY), reads: (process.env.READ_TOOLS ?? '').split(',').filter(Boolean) })
  const port = Number(process.env.PORT ?? 8790)
  http.createServer(async (req, res) => {
    const reply = (status, value) => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(value)) }
    try {
      let raw = ''
      for await (const part of req) if ((raw += part).length > 8e6) return reply(413, { error: 'too large' })
      reply(200, await complete('local', JSON.parse(raw))) // one local user; add authentication before you share it
    } catch (error) { reply(error.status ?? 400, { error: error.message }) }
  }).listen(port, '127.0.0.1', () => console.log(`intake on http://127.0.0.1:${port}`))
}
```

### month.mjs

```javascript
// One non-stop agent for a month at Cloudflare Workers AI list prices (US$ per million tokens, read 2026-12-24).
import { HeldNet, bill } from './intake.mjs'

export const PRICES = { // new input, repeated input (null: none listed, so it is paid in full), output
  'DeepSeek V4.1 Flash': [0.30, 0.006, 1.20],
  'GLM-5.3 Flash': [0.15, 0.03, 0.50],
  'gpt-oss-120b': [0.35, null, 0.75],
  'Llama 3.3 70B fast': [0.293, null, 2.253],
  'DeepSeek V4 Pro': [1.32, 0.044, 3.96],
  'GLM-5.3': [1.40, 0.26, 4.40]
}

// The routine: 5 targets looked at every 30 minutes, 20 typed messages a day, one 100-step job a day.
const DAYS = 30; const CHECKS = 240; const TARGETS = 5; const TYPED = 20
const SMALL = { front: 7300, step: 220, out: 97 }
const JOB = { front: 12281, step: 440, out: 144, calls: 100, net: 8000, hold: 8000 }

let mark = 0
const text = (n) => { const id = `<${++mark}>`; return id + '.'.repeat(Math.max(0, n - id.length)) }
const front = new Map([[SMALL, text(SMALL.front)], [JOB, text(JOB.front)]])

function run (shape, calls, hold) {
  const steps = []; const all = []
  const net = new HeldNet({ render: (old) => text(Math.min(JOB.net, 300 * old.length)), hold })
  for (let k = 0; k < calls; k++) {
    const v = net.view(steps)
    all.push(front.get(shape) + v.net + v.rounds.join(''))
    steps.push(text(shape.step))
  }
  const { input, fresh } = bill(all)
  return { input, fresh, out: calls * shape.out, front: shape.front }
}

export function month ([input, cached, output], { caching, watching, held, cold, changed = 0.02 } = {}) {
  const again = caching && cached !== null ? cached : input
  const price = (x) => {
    const fresh = x.fresh - (cold ? 0 : x.front) // a warm run finds its front still held by the provider
    return (fresh * input + (x.input - fresh) * again + x.out * output) / 1e6
  }
  const runs = watching ? TARGETS + (CHECKS - TARGETS) * changed : CHECKS // one full look a day each, plus changes
  return DAYS * (runs * price(run(SMALL, 7, Infinity)) + TYPED * price(run(SMALL, 4, Infinity)) + price(run(JOB, JOB.calls, held ? JOB.hold : 0)))
}

export const CASES = {
  neither: {},
  caching: { caching: true },
  'i-love-gary': { watching: true },
  both: { caching: true, watching: true },
  'held net': { caching: true, watching: true, held: true },
  'all cold': { caching: true, watching: true, held: true, cold: true }
}

if (process.argv[1]?.endsWith('month.mjs')) {
  console.log('US$ a month'.padEnd(20) + Object.keys(CASES).map((h) => h.padStart(12)).join(''))
  for (const [name, p] of Object.entries(PRICES)) {
    console.log(name.padEnd(20) + Object.values(CASES).map((c) => month(p, c).toFixed(2).padStart(12)).join(''))
  }
}
```

### intake.test.mjs

```javascript
import test from 'node:test'
import assert from 'node:assert/strict'
import { Budget, HeldNet, ILoveGary, Lanes, Pacer, Plans, Watch, arrange, bestJump, bill, leanTools, nextDelay, orderParts, phase, readOn, recall } from './intake.mjs'
import { createIntake } from './relay.mjs'

const near = (a, b, by) => assert.ok(Math.abs(a - b) <= by, `${a} is not within ${by} of ${b}`)
function dice (seed) { return () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296 } }
let mark = 0
const text = (n) => { const id = `<${++mark}>`; return id + '.'.repeat(n - id.length) }

test('caching: P(10) = 102,500 and Pr(10) = 14,300', () => {
  let s = text(8000); const all = []
  for (let k = 0; k < 10; k++) { all.push(s); s += text(500) }
  assert.equal(bill(all).input, 102500)
  near(bill(all).cost, 14300, 1e-6)
  near(bill(all, { r: 1 }).cost, 102500, 1e-6)
})

test('the clock keeps its place while a turn grows', () => {
  const base = { system: 'S', opener: { role: 'user', content: 'go' }, volatile: 'clock 12:00' }
  const a = JSON.stringify(arrange(base)).slice(0, -1)
  const b = JSON.stringify(arrange({ ...base, steps: [{ role: 'assistant', content: 'one' }] }))
  assert.ok(b.startsWith(a))
})

test('order: odds of change per token beats every other order', () => {
  const rnd = dice(7)
  const fresh = (ps) => { let keep = 1; let sum = 0; for (const x of ps) { keep *= 1 - x.p; sum += x.size * (1 - keep) } return sum }
  const perms = (xs) => xs.length < 2 ? [xs] : xs.flatMap((x, i) => perms(xs.toSpliced(i, 1)).map((p) => [x, ...p]))
  for (let n = 0; n < 200; n++) {
    const parts = Array.from({ length: 4 }, () => ({ size: 1 + rnd() * 1000, p: 0.01 + rnd() * 0.9 }))
    near(fresh(orderParts(parts)), Math.min(...perms(parts).map(fresh)), 1e-6)
  }
})

test('held net: 13.0 rounds a call when rebuilt, 2.41 when held for 11 calls', () => {
  const round = 500; const net = 11 * round
  const run = (hold) => {
    const held = new HeldNet({ render: () => text(net), hold, keep: 2 }); const steps = []; const all = []
    for (let k = 0; k < 222; k++) { steps.push(text(round)); const v = held.view(steps); all.push(v.net + v.rounds.join('')) }
    const tail = all.slice(-111) // ten whole cycles of 11 calls, after one call that warms the provider
    return (bill(tail).cost - bill(tail.slice(0, 1)).cost) / 110 / round
  }
  near(run(0), 13.0, 0.05)
  near(run(10 * round), 2.41, 0.05)
  near(bestJump({ K: 2, b: 11 }), 34, 0.5)
})

test('recall: a rare word finds the line, and the line finds its neighbour', () => {
  const lines = ['The vault disk is the Kestrel archive unit.', 'Kestrel archive password hint is blue heron.', ...Array.from({ length: 200 }, (_, i) => `Status note ${i}: the disk was fine.`)]
  const got = recall(lines, 'what is on the vault disk?')
  assert.ok(got.includes(lines[0]) && got.includes(lines[1]))
  assert.ok(got.length <= 8 && got.join('').length <= 1600)
  assert.deepEqual(recall(lines, 'zebra'), [])
})

test('reads run ahead cover 4/5 of s cubed', () => {
  for (const [s, ] of [[0.95, 0.686], [0.5, 0.1]]) {
    const plans = new Plans(); const rnd = dice(11); let hit = 0; const runs = 200000
    for (let i = 0; i < runs; i++) {
      const plan = plans.open('k'); const usual = rnd() < s
      if (plan && usual) hit++
      plans.settle('k', usual ? ['a', 'b'] : ['a', 'b', `odd${i}`], Boolean(plan))
    }
    near(hit / runs, , 0.01)
  }
})

test('a list is read on, never further than it was followed', () => {
  const files = Array.from({ length: 30 }, (_, i) => `r${i}`)
  assert.deepEqual(readOn(files, ['r0']), [])
  assert.deepEqual(readOn(files, ['r0', 'r1', 'r0', 'r2']), ['r3', 'r4', 'r5']) // a look back does not end the list
  assert.deepEqual(readOn(files, ['r0', 'r5']), [])
  assert.deepEqual(readOn(files, files.slice(0, 28)), ['r28', 'r29'])
})

const tool = (name) => ({ type: 'function', function: { name, description: `Does ${name}. ${'More detail. '.repeat(40)}`, parameters: { type: 'object', properties: { x: { type: 'string' } } } } })
test('short tool list only where nothing is cached', () => {
  const tools = ['a1', 'b1', 'c1', 'd1'].map(tool)
  assert.equal(leanTools(tools, { r: 0.02 }).tools, tools)
  const lean = leanTools(tools, { r: 1, used: new Set(['a1']), text: 'use b1' })
  assert.deepEqual([...lean.cut], ['c1', 'd1'])
  assert.equal(lean.tools[0], tools[0])
})

test('watch: 1.58 runs a day at one change a day, however often it looks', () => {
  const rnd = dice(3); const days = 20000; const every = 300; const w = new Watch(); let state = 0; let runs = 0
  for (let t = 0; t < days * 86400; t += every) {
    if (rnd() < 1 - Math.exp(-every / 86400)) state++
    if (w.why(t, String(state))) { runs++; w.answered(t, String(state)) }
  }
  near(runs / days, 1.58, 0.03)
})

test('watch: a failed run loses no change, and three failed looks wake the model', () => {
  const w = new Watch(); w.answered(0, 'a')
  assert.equal(w.why(1, 'b'), 'changed'); assert.equal(w.why(2, 'b'), 'changed')
  w.answered(2, 'b')
  assert.deepEqual([w.why(3, null), w.why(4, null), w.why(5, null)], [null, null, 'blind'])
  assert.deepEqual([0, 1, 5, 9].map((quiet) => nextDelay({ quiet })), [300, 600, 9600, 9600])
})

test('budget: a month of greedy work stays under US$5', () => {
  const b = new Budget({ month: 5 }); const rnd = dice(5); let calls = 0
  for (let t = 0; t < 30 * 86400;) {
    const wait = b.reserve(t, 0.02)
    if (wait) { t += wait; continue }
    b.settle(0.02, 0.0002 + rnd() * 0.001); calls++; t += 1
  }
  assert.ok(b.spent <= 5 && b.spent > 4.8, String(b.spent)); assert.ok(calls > 6500, String(calls))
})

test('pacer: never over the limit, and a newcomer never waits for the next minute', () => {
  const p = new Pacer(300); const at = Array.from({ length: 2000 }, () => p.next(0))
  for (let i = 300; i < at.length; i++) assert.ok(at[i] - at[i - 300] >= 60 - 1e-6)
  near(at[1500] - at[1499], 0.2, 1e-6)
})

test('relay: learns a task in two runs, opens the third itself, stays cached', async () => {
  const sent = []
  const upstream = async (request) => {
    sent.push(JSON.stringify(request.messages))
    const done = request.messages.at(-1).role === 'tool'
    const message = done ? { role: 'assistant', content: 'ok' } : { role: 'assistant', content: null, tool_calls: [{ id: `m${sent.length}`, type: 'function', function: { name: 'read_file', arguments: '{"path":"a"}' } }] }
    return { choices: [{ index: 0, message }], usage: { prompt_tokens: 100, completion_tokens: 10 } }
  }
  const complete = createIntake({ upstream, reads: ['read_file'] })
  const run = async (account = 'one') => {
    const messages = [{ role: 'system', content: 'S' }, { role: 'user', content: 'check a' }]; let ahead = false
    for (;;) {
      const answer = await complete(account, { model: 'm', volatile: 'clock', tools: [tool('read_file')], messages })
      ahead ||= Boolean(answer.ahead)
      const { message } = answer.choices[0]; messages.push(message)
      if (!message.tool_calls) return ahead
      for (const c of message.tool_calls) messages.push({ role: 'tool', tool_call_id: c.id, content: 'data' })
    }
  }
  assert.deepEqual([await run(), await run(), await run()], [false, false, true])
  assert.equal(sent.length, 5) // 2 + 2 + 1
  assert.ok(sent[1].startsWith(sent[0].slice(0, -1)))
  assert.equal(await run('two'), false) // one account never sees another's plans
})

test('i-love-gary: looks 2,016 times in a week and asks only when something is there', async () => {
  let state = 'up'; let asked = []; let fail = 0
  const loop = new ILoveGary({
    every: 300,
    look: () => state,
    ask: (why) => { asked.push(why); if (fail-- > 0) throw new Error('model busy'); return `It is ${state}.\nLOOP: CHANGED - ${state}` }
  })
  for (let t = 0; t < 7 * 86400; t += 300) {
    if (t === 90000) { state = 'down'; fail = 1 } // the first answer to the change fails; the change must survive
    await loop.tick(t)
  }
  assert.ok(loop.checks >= 2014)
  assert.deepEqual(asked, ['first', 'full', 'changed', 'changed', 'full', 'full', 'full', 'full', 'full'])
  assert.equal(loop.last, 'down')
  assert.equal(await loop.tick(8 * 86400), 'expired')
})

test('i-love-gary: DONE ends it, three empty answers pause it, an echoed format line is no report', async () => {
  const one = new ILoveGary({ look: () => 'x', ask: () => 'LOOP: DONE - finished' })
  assert.equal(await one.tick(0), 'done')
  const two = new ILoveGary({ look: () => 'x', ask: () => '' })
  for (let t = 0; t < 1e5 && two.state === 'active'; t += 60) await two.tick(t)
  assert.equal(two.state, 'paused'); assert.equal(two.runs, 3)
  const three = new ILoveGary({ look: () => 'x', ask: () => 'LOOP: DONE | QUIET' })
  assert.equal(await three.tick(0), 'active')
})

test('dispersal: 100,000 five-minute loops land evenly, and lanes share a burst', () => {
  const second = new Uint32Array(300)
  for (let i = 0; i < 100000; i++) second[phase(`loop-${i}`, 300)]++
  assert.ok(Math.max(...second) < 450 && Math.min(...second) > 230, `${Math.min(...second)} to ${Math.max(...second)}`) // 333 on average
  assert.equal(phase('loop-1', 300), phase('loop-1', 300))
  const finish = (limits) => { const l = new Lanes(limits); let end = 0; for (let i = 0; i < 3000; i++) end = Math.max(end, l.start(`a${i}`, 0).at); return end }
  assert.ok(finish([300, 300, 300]) < finish([300]) / 2.8)
  const calm = new Lanes([300, 300]); const homes = new Set()
  for (let t = 0; t < 600; t += 60) homes.add(calm.start('me', t).lane)
  assert.equal(homes.size, 1) // no pressure, no move: the cache stays warm
})
```

## References

1.  “Killing the n²: the polynomial behind an AI agent that never sleeps”, 23 December 2026.
2.  “Gary’s 4tope and the natural geometry of persistent conversation”, 12 October 2026.
3.  Cloudflare, [Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/), read 24 December 2026.
4.  DeepSeek, [DeepSeek-V3/R1 Inference System Overview](https://github.com/deepseek-ai/open-infra-index/blob/main/202502OpenSourceWeek/day_6_one_more_thing_deepseekV3R1_inference_system_overview.md), February 2025.
5.  [Act While Thinking: Accelerating LLM Agents via Pattern-Aware Speculative Tool Execution](https://arxiv.org/html/2603.18897).
6.  [Don’t Break the Cache: An Evaluation of Prompt Caching](https://arxiv.org/html/2601.06007).
7.  [TokenPilot: Cache-Efficient Context Management for LLM Agents](https://arxiv.org/pdf/2606.17016).
