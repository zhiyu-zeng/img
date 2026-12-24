---
title: Five offensive security predictions for 2027
source: https://xbow.com/blog/offensive-security-predictions-2027
source_host: xbow.com
clip_date: 2026-12-24T08:28:43+08:00
trace_id: da56acb1-f54d-4249-89f7-48294070dee6
content_hash: 9d0909d0d804544345abd751d93c1a7b12a1359b31b9647560df0da6d20436f8
status: synced
tags: []
series: null
feed_source: XBOW·漏洞利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 7
  succeeded: 7
  failed_urls: []
notion_page_id: 44075244-d011-814f-b4e8-c959e04b637e
ioc: null
---

Oege de Moor and Nico Waisman share five predictions for offensive security in 2027, what to do before mid-year, and answers to your webinar questions.

* * *

Our CEO and founder Oege de Moor and our CISO Nico Waisman closed out the year with an unscripted discussion on what AI-powered offense will look like in 2027.

**The key takeaways**

**2026 changed the laws of physics for offensive security**

The cost of finding and exploiting a vulnerability falls with the cost of software engineering, which drops 22% a month. Attackers no longer need a bug that works everywhere. They can afford one built for you.

**What to do before mid-2027:**

-   Test every current application and every release continuously, not once a year.
-   Merge security and engineering so fixes ship without delay.
-   Ship security fixes on their own, do not bundle with feature updates.
-   Assume breach and build containment now.

## Five predictions for offensive security in 2027

### 1\. Severe incidents continue through mid-2027, then defenders catch up

[The chaos phase Oege predicted in September 2025](https://xbow.com/blog/the-chaos-phase-ai-cybersecurity-threats-2025) is here. Expect severe incidents over the next six to seven months. Expect the wave to slow in the second half of 2027. Defenders hold one advantage: they test a system before attackers ever see it. Over the next six months, organizations will assume they will be breached and put controls in place to contain the impact. The current panic we are experiencing will become a catalyst for better security. The problem we are facing as an industry is political as much as technical. As Halvar Flake says: offense has technical problems, defense has political problems. Getting ready in spite of the political and technical obstacles is a decision for boards and the C-suite.

### 2\. Security and engineering become one team

The split between security and engineering teams can't last the AI transformation. A vulnerability has to be fixed the moment someone finds it, and that doesn't happen when the two teams sit apart.

Engineering has to encode its processes in an automated software factory that tests every security fix. When a security engineer ships a fix and something else breaks, the automated testing strategy failed. The flip side: with LLMs, security people who never had time to code now write and ship fixes themselves or via controlled agents.

### 3\. Custom exploits get built for your environment

Attackers used to focus on popular open-source components. One exploitable bug paid off across thousands of targets.

That model is over. An exploit unique to one environment no longer costs too much to find. When a well-known vulnerability has no universal exploit, our playbooks find working exploits on the specific instances in a customer's portfolio. New public research from December 2026 ([OpenAI’s Dynamic Weird Machine Programming](https://openai.com/index/dynamic-weird-machine-programming/)) starts from a basic exploit and adapts it to each target by leaking memory.

For attackers, every environment is now worth attacking, and developing custom exploits is economically feasible.

### 4\. The $40,000 Chrome chain costs $2,000 by August 2027

The cost of finding vulnerabilities tracks the cost of software engineering tasks, which falls 22% a month. At that rate, the work behind [our Chrome full chain](https://xbow.com/blog/xbow-built-a-chrome-full-chain-exploit) costs $2,000 by August 2027.

![Estimated cost of a Chrome full chain exploit](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/89d89be68c0b480c.webp)

That doesn't mean defenders will find every bug. It brings bugs nobody could find before into scope for defenders and attackers.

### 5\. The annual pentest is dead (officially!)

Engineering teams ship new versions daily, often several times a day. Every version needs testing to the same standard. Attackers now have the capacity to hit every system, all the time.

**The only way to stay ahead of these relentless attacks is to test continuously. The occasional pentest was never enough, it is now officially dead.** Expect best practices to shift to continuous first, standards and regulatory requirements will follow.

## Your questions, answered live

### Is it just AI behind the recent wave of incidents?

AI is the trigger. But many recent incidents weren't breaches. They came from hurried patching that went wrong. Several high-profile incidents in the news started when a team bundled security fixes with feature updates. Our recommendations:

-   **Never bundle security fixes with general updates.**
-   Ship small, incremental fixes, one at a time.

### Will continuous offensive security replace annual pentests, or will organizations need both?

Continuous testing replaces the annual test (see prediction 5). It does not replace pentesters.

There is a ceiling above what AI does on its own, where human expertise and business context take over. Pentesters were overloaded before AI arrived, with engineering teams asking for tests ahead of every release. AI handles the routine vulnerabilities and frees them for creative work. Our playbooks let teams encode what they know about their own business, so testing targets the vulnerabilities they care about.

The bug bounty community has moved fast. We drew criticism when we climbed [the top on HackerOne in 2025](https://xbow.com/blog/xbow-on-hackerone-whats-next). Today almost nobody at a bug bounty activity hacks without AI.

### As finding and exploiting bugs approaches zero cost, what becomes scarce for attackers, and should defenders focus there?

The premise is only half right. Cheaper discovery doesn't exhaust the supply of bugs. It opens a new class of vulnerabilities nobody could reach before (see prediction 4). Don't assume every bug will cost nothing to find.

### What skills will security teams need in 2027 that they didn't need a year ago?

Know what AI can do. Experiment with it, learn what attackers will use against you, and use AI to build mitigations.

Then focus where you hold a unique advantage. Use a platform like XBOW to find everything routine and generic. Add the knowledge only you have about your organization to discover deeper levels. Think of XBOW as a pentesting operating system that teams build on.

### Does XBOW have a defensible moat for its core business?

The moat has three parts.

First, model selection. Models raise both the floor and the ceiling. We evaluate every new model continuously and blend them by task. Customers tell us they don't have time to evaluate each new model for cyber capability. We do it for them.

Second, safety in production. Teams should test in development and staging, but nothing replaces testing production. That requires confidence the agent won't break customer-facing systems, and we have invested heavily there.

Third, price. The capability has to come at a reasonable cost.

Staging rarely mirrors production, so most customers want production testing despite the risk. We QA each model in a lab first, then move it step by step closer to environments that match customer production. Some customers set out to build their own agent and come back once they see the safety and support work an enterprise deployment takes. It works in the lab. Real life is a different story.

### Will AI replace cybersecurity professionals?

Absolutely not. The need for cybersecurity professionals is greater now than at any time in history. Software engineering went the same way. Companies expected AI to shrink engineering teams. They found they needed more people to grow faster.

## Questions we didn't get to during the live session

Five questions came in after time ran out on our live webinar. We promised answers, so here they are!

### We already struggle to fix the vulnerabilities we know about. How will AI help fix them, not just find more?

Start with what is actually exploitable, not every finding. Then fix fast. A unified security and engineering pipeline, with an automated software factory that tests every fix, lets teams ship security fixes alone and in small increments. Generative AI also lets security engineers write those fixes themselves instead of waiting in the engineering queue.

### With AI making it easier to build our own security agents, what should teams build and what should they buy?

Build where you hold a unique advantage: knowledge of your own organization, encoded as playbooks on top of a platform. Buy what is routine, and what is hard to run at enterprise scale: continuous model evaluation, safe testing in production and support. Customers who built their own agent found the gap between the lab and production. It is tempting to build everything in-house. Building is fun, but continuously optimizing and maintaining require full time teams. Evaluate which projects are worth maintaining over time and which will be better when you partner with the best provider.

### In black-box testing, how does XBOW make sure it has crawled every URL and tested every API?

No black-box test can prove it reached every URL. What matters is how well the map covers what's exposed, and how quickly it keeps up.

From a single URL, XBOW maps applications, endpoints, parameters and auth flows on its own. In one engagement, it found hundreds of endpoints where the team expected 15 to 30. Teams can upload API specs or source code, and XBOW attacks every endpoint they list. Run it on every release, and test production too, because staging rarely matches production.

### Are we at the dawn of a return to offline environments and office LANs?

No. Pulling systems offline is security by obscurity, and AI ends that. Attackers can now afford to go after every system, all the time, and an air gap only slows them until someone plugs in a laptop.

The better move is to assume breach. Test every system before attackers see it, contain the damage when one falls, and fix fast. Isolation can still make sense for a few critical systems, but it can't be the default for a business that ships every day.

### When XBOW's agents reach full compromise, how often is sensitive data readable in the clear versus encrypted or tokenized at the field level? Should defenders assume the application layer will fall and invest in protecting the data itself?

We don't publish a breakdown of what our agents find after a full compromise. Although since it’s not uncommon for attackers to gain SYSTEM level or application level access, it is fair to assume they will gain access to readable data.

On the second question, yes. Assume the application layer will fall at some point, and plan for what an attacker reaches next. Encrypting or tokenizing sensitive fields limits the damage. But don't move all your investment there. Defenders hold one real advantage: they can test applications before attackers see them. Protect the data, and keep closing the holes that lead to it.

## Watch the full recording

![Oege de Moor](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49d4c77d530d47a9.webp)

Thanks to everyone who joined and sent questions at the busiest time of year for security teams. [The full recording is here](https://xbow.com/webinars/offensive-security-2027-predictions).
