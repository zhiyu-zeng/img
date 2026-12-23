---
title: "Killing the n²: the polynomial behind an AI agent that never sleeps"
source: https://garrettstimpson.ca/posts/2026/12/23/killing-the-n2-polynomial-behind-always-on-ai-agent/
source_host: garrettstimpson.ca
clip_date: 2026-12-24T02:25:13+08:00
trace_id: 5de6ba13-4c80-4be6-a2df-149864d9676b
content_hash: bcbba70ad21f4866edff4705894d108d58da18545c8d042b3bcd6cbcc4cd5c6a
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
notion_page_id: 43f75244-d011-8175-9fbd-c739ef1ed4cc
ioc: null
---

*Work in progress. This is the theory only. It says what the formulas prove and what they leave open. Measurements are left out for now.*

## Abstract

An AI agent resends its conversation at every step, so the tokens it reads grow with the square of the number of steps. This post writes that cost as a polynomial and follows what each part of Agent Garrett’s central intake does to its coefficients. Caching shrinks the square term but cannot remove it. Folding the conversation with the 4tope removes it. Turn prediction lowers the number of steps. Waking on change takes the checking speed out of the bill: as the time between checks goes to zero, the cost of an ordinary loop goes to infinity, while the cost of a watched one settles at a finite number. Pacing changes no cost at all, and a different polynomial shows why it is still needed.

## 1\. The state is a polynomial

Take a session of n model calls. Every call sends a fixed front of S tokens (instructions and tool definitions) and everything said so far, which grows by Δ tokens a step. Call number k, counting from zero, reads S + kΔ tokens. Add them up:

```
P(n) = S·n + Δ·n(n − 1)/2
     = (Δ/2)·n²  +  (S − Δ/2)·n
```

The square is the problem. Ten times more steps means close to a hundred times more tokens once the history outweighs the front.

The session’s cost is then a state with three numbers in it, the coefficients of

```
C(n) = a₂·n² + a₁·n + a₀
```

Everything below is an operation on that state. Some scale a coefficient, one deletes a coefficient, one replaces n, and one multiplies most of the bill by a small number.

Cost is counted in units of one new input token. Output tokens are left out to keep the lines short. They add a term in n and never a term in n².

## 2\. Caching shrinks the square

A provider that has just read the start of a request can charge less to read it again. Let r be that price as a share of the full price. If each request begins with exactly the bytes of the one before, only Δ tokens are new at each step:

```
new tokens      N(n)  = S + (n − 1)·Δ
cached cost     Pr(n) = (1 − r)·N(n) + r·P(n)
```

Read off the square term and it is now r·Δ/2 where it was Δ/2.

**Result 1.** Caching multiplies the coefficient of n² by r. It does not change the degree. As n grows, Pr(n)/P(n) falls toward r and never goes below it.

That is a hard floor. If re-read text costs 2% of new text, caching alone can never save more than 98%, and it only gets near that in long sessions.

The condition matters as much as the formula. “Begins with exactly the bytes of the one before” means a single changed character near the top makes everything after it new. So the intake keeps a fixed order: front first, conversation next, anything that varies last.

## 3\. The 4tope deletes the square

To lower the degree, a request has to stop growing. That is the job of [Gary’s 4tope](https://garrettstimpson.ca/posts/2026/10/12/garys-4tope-persistent-conversation/) \[2\], which treats the conversation as a graph and sends a bounded view of it. The earlier post covers its two recurrences, the longest path that protects the critical chain and the shortest-path tree that orders the view. On a graph where every link points to something older, the longest path takes linear time, although it is NP-hard on graphs in general.

If a request holds the front, a window of recent turns and a fixed budget of B recalled tokens, its size has a ceiling. A sum of n bounded terms is linear.

**Result 2.** With a bounded view, a₂ = 0. The session costs O(n) tokens.

### How the lines are chosen

In hosted chat the graph is built from lines and words. Each stored line is a node, and a word links the lines that contain it. neuron-db holds the word index. Let df(w) be the number of lines holding word w. A word is worth one unit, shared equally among its lines, so a line ℓ scores

```
s₁(ℓ) = Σ 1/df(w)     over words w that are in both the question and ℓ
```

A name that appears in one line gives that line its whole weight. A word found in thirty lines gives each a thirtieth, which is close to nothing.

**Result 3.** The scores add up to q, the number of question words that point anywhere. If the best score is m, fewer than 2q/m lines can score above half of it.

The proof is one line: each word hands out exactly one unit. So a long conversation cannot flood the view with half-relevant lines.

The second step goes outward from the lines just found. Write A for the table with a 1 where word w occurs in line ℓ, and D for the diagonal table of df. In its clean form, following links for h steps is a polynomial in a matrix:

```
M = Aᵀ·D⁻¹·A
score = s₁·(I + M + M² + … + M^(h−1))
```

The intake stops at h = 2, so the working polynomial is I + M. The first term finds lines that share words with the question. The second finds lines those lines point to, which is how a question about “the vault disk” can reach a line that only says “backup drive”.

The code is stricter than the clean form. It ignores words held by too many lines, goes on from the eight strongest lines only, and usually wants two shared words before it trusts a second step. Those cutoffs also bound the work:

```
step 1:  32 words × 32 lines             = 1,024 link visits
step 2:   8 lines × 48 words × 6 lines   = 2,304 link visits
```

Once the index exists, a request takes at most 3,328 link visits, whether the chat has a hundred messages or ten thousand.

The view is then filled strongest first, up to 8 lines and 1,600 characters, with no line over 320. Since 5 × 320 = 1,600, the five lines at the head of the order always fit.

Choosing the best possible set of linked lines under a budget is a knapsack problem with dependencies, and that is NP-complete even when the links form a tree \[1\]. The intake doesn’t try to solve it. It has at most 24 candidates and takes them in order, which is why the five-line guarantee is easy to state. Nothing here needs P = NP or says anything about it.

One footnote: the index is rebuilt for every turn, so reading the old messages again is still quadratic work. It has moved from paid model tokens to a processor scanning text, where it is cheap. It has not vanished.

## 4\. Caching and folding fight each other

Folding changes the text in the middle of a request, and caching wants that text left alone. If the window slid forward every turn, everything after the front would be new every time.

The way out is to move the window in jumps. Keep K turns and let the window grow for g turns before it moves. In units of one turn’s tokens, with the front left out, the average request costs

```
c(g) = 1 + (1 − r)(K − 1)/g + r·g/2 + r(K − 3/2)
```

Moving rarely saves rewrites (the 1/g term) but carries a longer window (the g/2 term). Set the derivative to zero:

```
g* = √( 2(1 − r)(K − 1) / r )
```

**Result 4.** There is one best jump. For K = 3 and r = 0.02 it is 14 turns. With no cache discount (r = 1) it is zero, so the window should move every turn.

Hosted chat jumps about three turns today. The formula says a longer jump would be cheaper on input wherever the discount is that deep. That is a prediction to test, not a finding.

The same algebra says when to fold at all. A growing, cached conversation is cheaper at first, because re-reading is nearly free. Folding wins from request

```
k* = 1 + ( c(g) − 1 + b ) / r          where b = B/Δ
```

With b = 0.8, that is about request 57 at the best jump and 77 at a jump of three. With no cache discount, at a jump of three, it is request 5. Short sessions should grow. Long ones should fold.

## 5\. Turn prediction replaces n

A repeated task usually starts with the same reads. If the last two runs of a task made the same reads, the intake asks the app for them straight away, before it asks the model. The model then starts with the results in front of it. Every fifth time it stays out of the way, so an outdated plan gets noticed.

Suppose a run is ordinary with chance s, independent of the others, and an unusual run needs at least one other read. A run then needs no reading call from the model only when three things line up: the two runs before it were ordinary, it is ordinary itself, and it is not the one in five left alone.

```
H(s) = (4/5)·s³
n′   = n − a·H(s)          a = calls spent only on choosing those reads
```

**Result 5.** Prediction pays with the cube of how regular the task is. At s = 0.95 it fully covers 69% of runs. At s = 0.5 it covers 10%.

The cube is harsh on irregular work, and it should be. Prediction also cannot take n′ below 1, because the model always writes the answer.

## 6\. A shorter tool list, only where caching fails

Some models give no discount for repeated text, so r = 1 and the front is paid in full at every step. There the intake sends the tools an account rarely uses as a name and one sentence. If the model reaches for one of them, it is asked again with the full list.

Let the request be x tokens, let shortening save δ of them, and let e be the chance of having to ask twice. The expected cost is (x − δ) + e·x, so:

**Result 6.** Shortening pays exactly when e < δ/x. The miss rate has to be lower than the share saved.

On a model with a deep discount the same move backfires, because editing the list makes the whole request new. A single rule for every model would be wrong for one kind or the other.

## 7\. Wake on change: infinite checks, finite bill

So far this is the cost of one run. An always-on agent repeats runs forever, and most of them find nothing.

How much does an empty check tell you? If something changes once a day on average and you look every five minutes, one look carries about 0.03 bits. In the worked example below, an ordinary loop reads about a hundred thousand tokens to collect them.

A watched loop looks for itself first. The app compares the target with how it looked last time, which uses no model. The model is called when something differs, or when it has not looked for a whole day. (Three failed looks in a row also wake it. The formula below assumes the target can be read.)

Let changes arrive at random at a rate of λ a day, with a check every τ days. An ordinary loop makes 1/τ runs a day. The watched loop makes

```
R(λ, τ) = (1 − e^(−λτ)) / ( τ·(1 − e^(−λ)) )
```

Now let the checks come faster and faster, so that τ goes to 0:

```
ordinary loop:  1/τ goes to ∞
watched loop:   R goes to λ/(1 − e^(−λ))
```

**Result 7.** The number of model runs has a finite limit however often the agent checks. It is never more than one run a day above the number of changes.

At one change a day the limit is 1.58 runs a day. Checking every hour, every minute or every second gives 1.55, 1.58 and 1.58.

The limit has a history, too. As a series,

```
λ / (1 − e^(−λ)) = 1 + λ/2 + λ²/12 − λ⁴/720 + …
```

and those coefficients come from the Bernoulli numbers, which people first met while adding up powers of whole numbers. The leading 1 is the daily look. The rest is what the world adds.

That is the only sense in which “infinite” holds here. Watching can go on without end at a bounded model cost, plus whatever the computer spends on looking. Thinking without end cannot.

## 8\. Pacing and the polynomial z⁶⁰ − 1

Models are rate limited: at most L starts in any rolling minute. Suppose a backlog fills the window all at once. Each start frees its place exactly 60 seconds later, and the next job takes it at once. If x(t) is the number of starts in second t, then

```
x(t + 60) = x(t)
```

The characteristic polynomial of that recurrence is z⁶⁰ − 1. Its 60 roots all lie on the unit circle, so no wave in the pattern ever dies out.

**Result 8.** While the backlog lasts, a burst repeats every minute. Someone who arrives at a random moment waits 30 seconds on average for the next one, even at the front of the line.

Even pacing hands out starts 60/L seconds apart, which keeps the root z = 1, the constant pattern, and removes the other 59. The next start is then never more than 60/L seconds away. At L = 300 that is a fifth of a second. The intake paces background jobs this way once half the window is in use.

Pacing makes no new capacity. In t minutes no schedule can start more than L·(t + 1) calls. It only changes who waits, and for how long.

## 9\. The whole formula

Let φ be the share of the original bill that goes on checks, and let κ be what a run costs after sections 2 to 6, as a share of what it cost before. Take κ to be the same for checks and for other work. Let ω = τ·R(λ, τ) be the share of checks that still reach the model. Then

```
cost after / cost before = κ · [ (1 − φ) + φ·ω ]
```

| Piece | What it does to the state |
| --- | --- |
| Caching | a₂ becomes r·a₂ |
| 4tope folding | a₂ becomes 0 |
| Turn prediction | n becomes n − a·H(s) |
| Short tool list | S becomes S − δ, only when r is near 1 |
| Wake on change | the checks’ share is multiplied by ω |
| Even pacing | cost unchanged, waiting spread out |

These pieces don’t all act on the same request. Watching belongs to loops, line recall to hosted chat, prediction and the short list to the desktop app’s requests, and pacing to background jobs.

### A worked example

These inputs are chosen for easy arithmetic. They are not measurements.

-   S = 8,000 tokens, Δ = 500, n = 10 calls, r = 0.02
-   a check every five minutes, one change a day
-   checks are 90% of the original bill

```
P(10)  = 102,500
Pr(10) =  14,300                 κ = 0.140
R      = 1.58 runs a day,        ω = 1.58/288 = 0.0055

checks alone:     1 − κ·ω                    = 99.9% less
the whole bill:   1 − κ·[0.1 + 0.9·0.0055]   = 98.5% less
```

The second line is the one to believe. The 10% that was never a check is still there, and it sets a ceiling of 1 − κ(1 − φ) = 98.6%, however good the watching gets. With these inputs, a 98% cut needs checks to be at least 86% of the original bill.

Neither big lever gets there alone. Here caching saves 86%, and watching saves 89.5%. The savings multiply because one lowers the price of a run and the other lowers the number of runs.

## 10\. What the math proves, and what it doesn’t

It proves the shape:

-   caching has a floor of r and leaves the cost quadratic
-   a bounded view makes it linear
-   a watched loop has a finite bill at any checking speed
-   an unpaced window doesn’t settle down while a backlog lasts

It does not prove the inputs. How often things change, how regular tasks are, how much of a request stays cached and how much of a bill is checking are facts about the world, and a formula can’t supply them.

It also rests on assumptions that can fail:

-   Every step is taken to add the same Δ. Real steps vary, and one huge tool result can outweigh ten small ones.
-   Changes are assumed to arrive independently. Real ones come in bursts, which usually helps, since one run can cover several.
-   A check only sees what it looks at. Something that changes and changes back between two looks is missed.
-   The recall results are about cost and count. They don’t say the right line is always found.
-   The provider’s discount lasts only while it still holds the text, and a long quiet spell can lose it. The formula above already charges each run for a cold start.

And it creates no supply. If everyone’s agents wake in the same minute, L is still L.

The next step is to put measured numbers into these formulas and see where they bend.

## References

1.  D. S. Johnson and K. A. Niemi, “On Knapsacks, Partitions, and a New Dynamic Programming Technique for Trees”, *Mathematics of Operations Research* 8(1), 1983.
2.  [Gary’s 4tope and the natural geometry of persistent conversation](https://garrettstimpson.ca/posts/2026/10/12/garys-4tope-persistent-conversation/), 12 October 2026.
