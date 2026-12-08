---
title: Anthropic Post-Quantum Cryptography Breakthrough
source: https://www.vulncheck.com/blog/anthropic-post-quantum-cryptography-breakthrough
source_host: www.vulncheck.com
clip_date: 2026-12-09T04:41:35+08:00
trace_id: 85eddf8f-df13-49ec-ad54-38febb2f19a7
content_hash: f89d3a6b213b8c142cd80fdf6a975b3af47e0da575a53edcce3c83481ffcba60
status: synced
tags: []
series: null
feed_source: VulnCheck·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43075244-d011-8192-93c3-da693614d577
ioc: null
---

## Intro

The past few months in the maths world of AI proofs have been a bit crazy. We've had:

-   A [proof of the Riemann Hypothesis](https://en.wikipedia.org/wiki/Alp%C3%B6ge%27s_proof_of_the_Riemann_hypothesis).
-   A [solution to the Navier-Stokes equation](https://openai.com/index/navier-stokes-solution/).
-   Multiple proofs for [Valiant's conjecture](https://en.wikipedia.org/wiki/VP_vs._VNP_problem), that VP is not equal to VNP.

This is only a small list of some of the well-known ones; there are many [more](https://en.wikipedia.org/wiki/List_of_mathematical_discoveries_made_with_artificial_intelligence). On the first of December 2026, the only entry on the Wiki page I just linked is on cryptanalysis. Rumours were flying that Anthropic had broken RSA or Diffie-Hellman, or come up with a new prime factoring algorithm.

![Meme: "Okay, it's happening! Everyone, stay calm!"](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d53f2fc38ab2d347.jpg)

Fortunately, as is often the case with these claims, it was mostly hype. Kind of.

The short story is that they have [found a theoretical weakness](https://github.com/anthropics/formal-math/blob/main/lattices/README.md) in a quantum-resistant algorithm called [ML-KEM](https://en.wikipedia.org/wiki/ML-KEM) (Module-Lattice-Based Key-Encapsulation Mechanism). Should we panic? Na! The attack wouldn't finish before the heat death of the universe.

But it does highlight that it isn't a flawless algorithm and needs improvement. This is unsurprising, as these new algorithms haven't faced as much scrutiny as algorithms like RSA, DHE, ECDHE, and SHA-256 over the past few decades.

## Lattice-Based Cryptography

This blog will not go into details about ML-KEM algorithms. There are plenty of exceptionally clever mathematicians out there who still remember what a cyclotomic ring is, or what the lattice problem is. I haven't studied maths since 2013 and, at most, it rings a bell.

All we can say here is that lattice-based algorithms are a separate class from classical ones, such as Elliptic Curve Diffie-Hellman, which rely on number-theory problems rather than geometric problems in hundreds of dimensions.

![Meme: "Lattices and cyclotomic rings? I have no memory of this place"](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/13b9e14487db206b.png)

## CIRG Response

The [Cryptography Incident Review Group (CIRG)](https://cirg.org/) released a [report](https://cirg.org/statements/1) saying that even with 2^1000 quantum operations, you wouldn't be able to crack ML-KEM-512. This is realistically a lower bound.

What does this mean? Let's pretend we have a quantum computer that can do as many quantum operations per second as [LineShine](https://en.wikipedia.org/wiki/LineShine), currently the fastest known supercomputer, does classical ones: about 2.3 × 10^18 per second (2.3 exaFLOPS). That's a very generous assumption. Real quantum hardware is nowhere near that speed, and one quantum operation is not the same as one floating-point operation. But let's do the maths anyway.

2^1000 is about 1.07 × 10^301 operations. Divide that by 2.3 × 10^18 operations per second, and you get about 4.7 × 10^282 seconds, or 1.5 × 10^275 years.

The universe is about 13.8 billion years old, so that's 1.1 × 10^265 times the age of the universe.

![Meme: "It's been 1.5 × 10^275 years"](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9226029dcc884943.jpg)

## SHA3 is still secure though…

Anthropic, being responsible cyber citizens, didn't immediately release their findings. After [giving certain people early access to read the paper](https://scottaaronson.blog/?p=10405), one of these people decided to tweet about it and even shared the SHA3 hash of the title.

Well, someone decided to guess the input, using all the juicy cryptographic words they could think of. Lo and behold, they [cracked it](https://gchq.github.io/CyberChef/#recipe=SHA3\('256'\)&input=UXVhc2ktcG9seW5vbWlhbCBxdWFudHVtIGFsZ29yaXRobXMgZm9yIGludGVncmFsIGxhdHRpY2VzIGFuZCBtb2R1bGUgbGF0dGljZXMgb2Ygc21hbGwgcmFuayBvdmVyIHBvd2VyLW9mLXR3byBjeWNsb3RvbWljIHJpbmdz), to reveal the catchy title `Quasi-polynomial quantum algorithms for integral lattices and module lattices of small rank over power-of-two cyclotomic rings`.

![Laughing man in a suit and tie](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d15f81c41f9e5ca.png)

By the time the paper was published, the title had been changed to `Galactic quasi-polynomial quantum algorithms for integral and module lattices`. A [galactic algorithm](https://en.wikipedia.org/wiki/Galactic_algorithm) is one that's great on paper but would never be practical to run, which is a much less panic-inducing way to put it.

## Conclusion

This breakthrough, alongside recent major mathematical findings like the proof of the Riemann hypothesis, is reshaping how researchers view future possibilities.

Think about the algorithms in the past that have had theoretical attacks found, which have laid the groundwork for making them achievable. For instance, in 2005 [Wang's team](https://link.springer.com/chapter/10.1007/11535218_2) showed SHA-1 collisions could be found in about 2^69 operations instead of the expected 2^80. That was a theoretical result, far too expensive to run. Refinements brought the cost down, and in 2017 Google and CWI Amsterdam published the first real collision (" [SHAttered](https://security.googleblog.com/2017/02/announcing-first-sha1-collision.html) "), using about 2^63 computations, roughly 6,500 CPU-years plus 110 GPU-years. By 2020 a more dangerous chosen-prefix collision (" [SHA-1 is a Shambles](https://eprint.iacr.org/2020/014.pdf) ") had been demonstrated, costing approximately $45,000 in rented GPUs.

Perhaps ML-KEM might be the next victim. Only time will tell. The only thing we know for certain in cryptography is that a perfectly executed [one-time pad](https://en.wikipedia.org/wiki/One-time_pad) will always be unbreakable.

![Keep calm and use post-quantum cryptography](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c5992c8b980f73d2.jpg)

## About VulnCheck

VulnCheck's research team tracks internet-facing exposure and exploitation activity using our [Target Intelligence](https://www.vulncheck.com/product/target-intelligence) and [Initial Access Intelligence](https://www.vulncheck.com/product/initial-access-intelligence) datasets.

Sign up for the VulnCheck community today to get free access to our [VulnCheck KEV](https://console.vulncheck.com/browse/kev), enjoy our comprehensive [vulnerability data](https://console.vulncheck.com/browse), and request a trial of our [Target Intelligence](https://www.vulncheck.com/product/target-intelligence), [Initial Access Intelligence](https://www.vulncheck.com/product/initial-access-intelligence), and [Exploit & Vulnerability Intelligence](https://www.vulncheck.com/product/exploit-intelligence) products.
