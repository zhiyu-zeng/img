---
title: A requiem for cryptography research
source: https://blog.cryptographyengineering.com/2026/12/24/a-requiem-for-cryptography-research/
source_host: blog.cryptographyengineering.com
clip_date: 2026-12-25T04:35:01+08:00
trace_id: 91d7a83e-e0c9-472c-b944-4c3b065ca505
content_hash: 62dc56aed57a87f542be5e8c0fb0cd0a9d05d841794a2a0d7d3a6f24537a78b7
status: synced
tags: []
series: null
feed_source: Matt Green·密码工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 0
  failed_urls:
    - https://blog.cryptographyengineering.com/wp-content/uploads/2026/12/image-2.png
notion_page_id: 44075244-d011-81bf-9f8c-e05f56251cdd
ioc: null
---

I remember the first time I discovered something surprising about the universe.

It was seventeen years ago, almost exactly to the day, and it was our first holiday in a new house. My daughter was about two months from being born. For some reason, perhaps related to the fact that I was about to have two kids I didn’t know how to support, my brain had decided this moment, around three o’clock on Christmas morning, would be an amazing time to get very busy. I’m good at tricking my brain when it does this, so I figured I could tire it out by making it think about cryptography instead.

By this point in my career I’d published a fair bit of research, most of it either building or breaking something I considered useful. That is to say, I approached cryptographic research as an engineer. Although I’d learned to write my thesis statements in the form of a question about what was possible, I didn’t actually think about my work that way. [Learning](https://link.springer.com/content/pdf/10.1007/0-387-34799-2_2.pdf) [things](https://eprint.iacr.org/2008/032) [about](https://eprint.iacr.org/2020/423) [the](https://arxiv.org/abs/2103.09320) [universe](https://www.boazbarak.org/Papers/nonbb.pdf) [was](https://eccc.weizmann.ac.il/report/1996/007) [something](https://courant.nyu.edu/~dodis/ps/1-source.pdf) [smarter](https://lepo.it.da.ut.ee/~swen/courses/crypto-ii/2008/cleve1986.pdf) [researchers](https://arxiv.org/abs/1401.0348) [did](https://eprint.iacr.org/2001/069).

Nonetheless, my advisor had recently given me a different kind of problem, something from her own time in graduate school. The details don’t matter, and if I explained them to you now you’d laugh. What matters is that, in my humble opinion, the universe didn’t allow for the thing she’d proposed. It involved taking two things that, in any other circumstances, would be impenetrable secret boxes, then placing them together and showing that somehow they could interact. It was very clear to me that no sane universe would permit this. But lying in bed at three in the morning, I had nothing better to do. It might help me sleep.

And then, suddenly, I wasn’t awake in bed because I was anxious. I was awake in bed because I’d realized that *the impossible thing was actually possible*. It was an incredible thing to feel. To be clear, the result itself was small in the scheme of things. But it meant that the universe did not work the way I expected, and — for that night, at least — it seemed like I was the only person who knew.

(As it turned out, I wasn’t. Another research group had beaten us to it by several months. This has had surprisingly little effect on how I remember that night.)

That feeling was better than cocaine.

I like building things. I really do. But the reason I’m still a researcher all these years later is because of nights like that one. I’d give just about anything to have a few more. And now that I have students of my own, I’d even be happy to sleep right through it, and have one of them come to my office the next morning and tell me about what *they* found at three in the morning.

\* \* \*

Two weeks ago, OpenAI released a new model called Astra 6.3. Out of curiosity, I tested it on a follow-up question about that very same research. Five minutes later it spat out an idea that was much more interesting than the original idea from all those years ago. Those two objects I’d found, used in a specific way, might allow a type of general-purpose computation.

Even six months ago I would have dropped everything to work out the details, write that result up and send it to CRYPTO.

Instead, I switched the tab and started working on something else.

\* \* \*

For the past several days I’ve been watching my fellow cryptography researchers grieve on Twitter. Or at least I think that’s what they’re doing. It’s entirely possible that I’m projecting.

I’m pretty sure I know what *I’m* doing.

Over the past three months, advanced AI models have gone from being useful at cryptographic research, to alarmingly competent, and now perhaps even superhuman at some types of research. In the past month alone, we’ve seen news of [undisclosed results that threaten public-key crypto](https://openai.com/index/joint-statement-recent-advances-cryptography/?utm_source=chatgpt.com), disclosed results that [change our](https://scottaaronson.blog/?p=10496) [understanding](https://x.com/ChrisPeikert/status/2127543051232907656) [of](https://www.rdworldonline.com/google-cogentic-ai-integer-factoring-bounds-lean-proofs/) public-key cryptography, and a massive new drop of cryptographic results from Anthropic including some results that are [just, frankly, bizarre.](https://github.com/anthropics/crypto-notes/tree/main/notes/000018-pke-from-three-xors) It’s hard to keep up.

At the very same time, [public frontier models have become](https://bitsofwork.org/cryptoscan.html) reticent about answering questions on topics that brush against the cryptanalysis of deployed cryptographic systems.1 Since cryptanalysis of deployed systems touches a huge amount of mathematical cryptography, [and](https://johnjanik.substack.com/p/so-long-and-thanks-for-all-the-fish) [even ordinary mathematics](https://officechai.com/ai/levent-alpoge-says-the-definition-behind-his-abc-proofs-was-held-back-over-cryptography-fears-apologizes-for-scrambled-lean-code/), this means that researchers are suddenly being bombed from above while being denied access to the tools they might use to fight back. In some cases they can’t even use public models to understand the results that labs are releasing.

![⚠️ 图片托管失败](https://blog.cryptographyengineering.com/wp-content/uploads/2026/12/image-2.png?w=1024)

Astra 6.3 keeping the world safe from knowledge of a theoretical separation result.

I realize how this all feels to researchers. A month ago we were at the front of the pack. In the space of a month, we’re miles behind. What’s a theoretical cryptography researcher who lives in this world supposed to do?

I’ve heard different answers.

One very distinguished researcher I spoke to was optimistic. They agreed that the models might be ahead of us, and that future breakthroughs may come from AI and not from our limited brains. But they were still excited. Humans still needed to understand and translate those results into a form that other humans could understand. If I squint hard enough, I suppose I can see how this future might be appealing.

It occurs to me that I’m going to have a particularly difficult time explaining to the readers of this blog why I wouldn’t want to spend the rest of my career explaining cryptography to people, because I *love* explaining cryptography to people.

I’d just sort of assumed that every once in a while I’d get to be the person who figured some of it out.

Another colleague has devoted their entire career to solving a specific motivating problem. They want to be in the room (metaphorically) when the answer arrives. I’m excited for them, and fearful. I worry that, like the dog who catches the car, they’re going to get their wish. Maybe sooner than they think.

The applied cryptography researchers I’ve spoken to seem more hopeful. There are many problems left for us to solve, perhaps even more than there were a few months ago. And we have amazing tools now to solve them. There are still huge questions: how to publish that research and get credit for it, and what peer-review looks like in a world full of AI slop. But at least for a short while, and assuming you’re motivated to *build things*, I imagine this will be a good time and not a bad one.

But this time probably won’t last forever. And when it’s over, I’m not quite sure what we’re going to do with ourselves.

I’m at least considering the possibility that I’ll need to get an actual hobby.

\* \* \*

Unfortunately, I have a pretty good idea of what I’m going to be doing for the next couple of years.

The same developments that might put me out of business as a cryptography researcher are likely to keep me extremely busy as a computer security researcher.

A few months ago I started [shouting](https://x.com/matthew_d_green/status/2108278850555674975) [to the world](https://x.com/matthew_d_green/status/2108552414978564418) that bad things were coming and we should prepare for them. I had no specific evidence that anyone had broken anything. I had a gut feeling about where the technology was going, and a fair amount of experience with how long it takes to get people to do anything about a cryptographic problem.

I annoyed some people by saying these things. Some have told me that they think I’m less credible because I said them. It’s really hard to hear that, especially as I see some of those things begin to come true.

But I can’t change how I feel.

Speaking as a computer security and cryptography researcher, I think that we’re in for a very bumpy ride over the next year or two. To be clear, I’m not talking about AI taking over the world. I am talking about humans *with* AI doing a lot of damage that our security systems aren’t yet prepared to deal with.

I won’t tell you that I know exactly what will happen in 2027. The fact that I can’t predict what will happen is the whole problem.

But I think it would be useful to try. And the people who I think may be good at that are my fellow researchers. One of the most encouraging conversations I had this fall was with a researcher who told me they had absolutely no idea what was going to happen. What made this conversation remarkable was that, in saying so, they were expressing considerable doubt about the security of a cryptographic protocol they’d spent years of their life designing.

I think you have to spend some time around scientists to appreciate how common this sort of thing is among the very good ones. These are the people I’d like to have in the room when we try to figure out what’s coming next.

Lastly, I think the hard problems ahead of us are deeply human problems.

Suppose we wake up tomorrow morning and discover that we urgently need to replace a piece of cryptography that’s installed on a billion phones. Suppose that by lunchtime an AI has produced a beautiful, formally verified implementation of its replacement. How much of the problem do you think we’ve solved?

Defense still runs on human consensus and communication. As AI gets better at all the other parts, those things stop being a problem, and start being *the* problem.

For the next year or so I hope to spend some of my time thinking about how to deal with these problems, assuming someone will let me. I hope that I won’t be alone. And when that time is over, I hope that traditional cryptography research will still be here.

I have a very modest wish for next Christmas.

I assume that a year from tonight I’ll still be lying awake at three in the morning worrying about one thing or another.

I’d like cryptography to be what I think about to take my mind off it.

*Notes:*

1.  As a digression: I want to defend the labs a bit for the present cryptanalysis blocks. As much as I dislike the result, I do not think the labs are evil or that they’re trying to steal cryptography from researchers. I think they like us and want to help. I’m very hopeful that in the new year, we’ll see reduced blocks and programs for public researchers. I also think that these blocks *can’t* be permanent, since the only way out of this mess is *through*. But that’s another post.
