---
title: The DGA of Gutenberg
source: https://bin.re/blog/advent-of-dgas-day-19/
source_host: bin.re
clip_date: 2026-12-23T10:32:23+08:00
trace_id: 937621a3-8818-4298-99b4-2b7fd3501bf4
content_hash: 75ed7e4247e5bb54299e61832c3e3a6895debae904debe3541fa1a086151e965
status: synced
tags:
  - 恶意样本
  - 协议分析
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: "TL;DR: 一个 .NET 下载器利用《海底两万里》HTML 文本按当前秒和毫秒步进取字符生成 35 位域名，只有用 2021 年 11 月 Wayback 存档的旧版语料才能复现。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43f75244-d011-8130-9a7e-ca921dfc1b22
ioc:
  cves: []
  cwes: []
  hashes:
    - 3ebf2c50285b78f54fbe8c44e386bcc7593aa6751dfdc8220e7b5b89da1ee292
    - ba10a9d3fc2bfe0ef65c9ff067fd51e4fedcd4ee
    - bcaec3171d118dfbbd02a2842d98c99a
  domains:
    - aalaartawhldhhotisltsdchrrhkienrgat.com
    - aalathaovmececorneuotphefnrikshosas.com
    - aalbutnstwmdeafamcebeesrlieatysteee.com
    - aaleatleexuoaxiejlshanhhrenfenalttp.com
    - aalletfgpfsetrmiadldneiwsadsgdowsah.com
    - aalmcenpcfnpiomrogulresrryteetesnra.com
    - aalmtscogghrlanhaptritetdgclwlaeahl.com
    - aalprwhhotnordwitloddneacgesotinass.com
    - adelsbdtfdnedegnbpaositouvihvttnefa.com
    - aetgriijsibnsrlneinndauoenewfnrvgkn.com
    - afraooirrataeutheflnaihcsaetitloroy.com
    - afrdpouoceietaatuncwaalidwbronrhdlr.com
    - afreibsiibdesbabihaoiadwuiaumeowltt.com
    - hreaesrepisapaorsegdhdiasfeevivezhh.com
    - tacedrdtcaerooistareehhcsohfldiemio.com
    - tadhrisissldorlgssfpgafchatwelssnnh.com
    - taeewgeehangepragnyfilbambipersmtod.com
    - taneientuvceeetttmhtienalttpiwknoar.com
    - taoepvnriafhwatnttagieushtfeinrowiv.com
    - taottiapieratrdrfteinalgerliyemoait.com
    - tatnbamcilbnretviaaaoaaeahbarkdcnci.com
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> TL;DR: 一个 .NET 下载器利用《海底两万里》HTML 文本按当前秒和毫秒步进取字符生成 35 位域名，只有用 2021 年 11 月 Wayback 存档的旧版语料才能复现。
> 
> - **样本概况：** PE32 .NET GUI 程序（11,776 字节，C#，.NET Framework 4.6.1），仅做一件事——从服务器下载命令并执行；程序集名为 `Malware`，仅有 ConfuserEx 混淆而无字符串加密与 anti-tamper。
> - **DGA 流程：** 先解析 `gmail.com` 做联网检测，失败则直接退出；随后下载 gutenberg.org 的 2488-h.htm，定位锚点 `1866 was marked by`，按步长 `3×秒+3` 前进，再往后再取一个字符，若为字母则保留大小写追加，共取 35 个字符后拼接 `.com`；越界则抛异常返回 null。
> - **毫秒部分可预测：** 命中非字母时用 `3×毫秒+3` 重新取步长并循环重试；Windows 系统时钟每 15.625 ms 跳一次，因此相邻种子差值恒为 15 或 16，每个域名实际由「秒 + 相位(0–124) + 起始 tick(0–63)」三个小数字唯一确定。
> - **语料版本漂移：** 现行线上页面只能复现 21 个域名中的 6 个；改用 Wayback 于 2021-11-28 的版本后，20 个域名被精确复现（相位集中在 50–53），说明当年投放时用的是旧版页面。
> - **域名特征：** 秒数决定域名前缀（51 → `Ta`，43 → `aal`，29 → `afr`），类型为 TDN 非常规算法，语料不变就永不按日期轮换，每日 331,019 个唯一域名，正则 `^[A-Za-zè]{35}\.com$`，字符池中含 `è`。

Advent of DGAs - Day 19

Today I’m investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `bcaec3171d118dfbbd02a2842d98c99a` |
| SHA1 | `ba10a9d3fc2bfe0ef65c9ff067fd51e4fedcd4ee` |
| SHA256 | `3ebf2c50285b78f54fbe8c44e386bcc7593aa6751dfdc8220e7b5b89da1ee292` |
| File size | 11,776 bytes |
| Format | PE32 executable (GUI),.NET assembly |
| Architecture | x86 (AnyCPU, prefer 32-bit) |
| Language | C#  |
| Runtime | .NET Framework 4.6.1 |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/3ebf2c50285b78f54fbe8c44e386bcc7593aa6751dfdc8220e7b5b89da1ee292) |

It produces domains like these

-   `HreaesrepisapaorsegdhdIasFeevivezhh[.]com`
-   `TacedrDtcaerooIstAreehhcsohfldiemio[.]com`
-   `TadhrisissldorlgsSFpgafchatwelssnnh[.]com`
-   `TaeewgEehangepragnyfIlBambipersmtod[.]com`
-   `Taneientuvceeetttmhtienalttpiwknoar[.]com`
-   `Taoepvnriafhwatnttagieushtfeinrowiv[.]com`
-   `TaottiApieratrdrfteinalgerliyemoait[.]com`
-   `TatnbamcilbnretviaaaoaaeaHbarkdcnCi[.]com`
-   `aalaartawhldhhotisltsdchrrhkienrgat[.]com`
-   `aalathaovmececorneuotphefnrIkshosas[.]com`
-   `aalbutnstwmdeafamcebeesrlieatysteee[.]com`
-   `aaleatleexuoaxiejlshanhhrenfenalttp[.]com`
-   `aalletfgPfsetrmiadldneiwsadsgdowsaH[.]com`
-   `aalmcenpcfnpiomrogulresrryteetesnra[.]com`
-   `aalmtsCogghrlanhaptritetdgclwlaeahl[.]com`
-   `aalprwhhotnordwitloddneacgesotinass[.]com`
-   `adelsbdTfdnedegnbpaositouvihvttneFa[.]com`
-   `aetgriijsibnsrlneinndauoenewfNrvgkn[.]com`
-   `afraooirrataeutheFlnaihcsaetitloroy[.]com`
-   `afrdpouoceietaatuncwaalidWBronrhdlr[.]com`
-   `afreibsiibdesbabihaoiadwuiaumeowltt[.]com`

The sample is a tiny.NET program with one job: It downloads a command from a server and runs it. I could not find a malware family name, the assembly is literally named `Malware` (version 1.0.0.0). For reasons that become clear later, I just named the sample *Gutenberg*.

## The Domain Generation Algorithm

The sample is not packed, but protected with ConfuserEx. Luckly, ConfuserEx’s string encryption and anti-tamper features are not used and every string literal is in plain text.

First, the malware does a `gmail.com` lookup as an online check. If the sample cannot reach Gmail on port 443, it exits before generating anything. Only after that check does it start generating domains. For that it first downloads the following page:

```
https://www.gutenberg.org/files/2488/2488-h/2488-h.htm
```

This page hosts a complete translation of Jules Verne’s book *“Twenty Thousand Leagues Under the Seas”*. The response is read as UTF-8 into one string, with line endings untouched. The DGA then works on the downloaded HTML as follows:

1.  It finds the first occurrence of `1866 was marked by`, the opening of chapter one
    
    > THE YEAR 1866 was marked by a bizarre development, an unexplained and downright inexplicable phenomenon that surely no one has forgotten.
    
    and uses that index as the starting position.
    
2.  It reads the current second and derives a *stride* as `3 × second + 3` characters.
    
3.  For each of 35 characters of the domain to be generated, it advances the position by one stride and reads the character one further stride ahead. If that character is a letter (`char.IsLetter`), it is appended to the second level domain as-is, keeping its case.
    
4.  If it is not a letter, the generator takes a fresh `DateTime.Now`, replaces the stride with `3 × millisecond + 3`, and reads again from the same position. It repeats this until it hits a letter. The new stride then stays in effect for the following characters.
    
5.  After 35 letters it appends the tld `.com`. If the position runs off the end of the page, an exception makes the generator return null.
    

The page is HTML, not plain text, so the stride regularly lands on whitespace, punctuation and markup. Letters inside tag and attribute names count too. Mixed case comes straight from the book: capitals appear where the stride hits a proper noun or a sentence start.

This structure explains the shape of the domains: For a given second, the first characters are fully deterministic: second 51 always yields `Ta` before its first non-letter, second 43 yields `aal`, and second 29 yields `afr`. Running the generator over the downloaded page for all 60 second values possible reproduces exactly these prefixes. Everything after the first non-letter depends on the millisecond, which is where the domains in each group diverge.

### Why the Milliseconds are Predictable

At first sight the millisecond re-seed looks like it makes the algorithm unreproducible: any of 1'000 values could be picked at every non-letter. Allowing that freedom, almost any 35-letter string can be “explained”.

Yet, the observed domains fit a much narrower pattern. Solving for the re-seed values with the fewest assumptions produced sequences like 53, 69, 84, 100, 115, 131; so consecutive steps of 15 or 16 ms.

That is the Windows system timer. On a default system `DateTime.Now` advances 64 times per second, in steps of 15.625 ms, and returns the same value until the next tick ([Lippert](https://learn.microsoft.com/archive/blogs/ericlippert/precision-and-accuracy-of-datetime)). The generator’s loop runs in microseconds, so in practice two things hold:

1.  all re-seeds within one call see the same millisecond value until the timer ticks;
2.  a re-seed that lands on a non-letter re-reads the very same character, so the generator spins until the next tick, then retries with a millisecond value 15 or 16 higher.

Because 15.625 ms equals 125/8 ms, every millisecond value the sample can observe has the form

Here *phase* (0–124) is the timer’s position relative to the whole second, and *tick* (0–63) counts ticks within the second. Each domain is therefore fixed by three small numbers: the second, the timer phase, and the tick at which the first re-seed happens.

### The Corpus Changed

With the current gutenberg.org file, this model reproduced only 6 of the 21 domains. The failing ones followed the pattern for a dozen or more characters and then broke on a letter mismatch. Inserting about six characters at a fixed point in the page repaired the failures, which pointed to an older edition of the file rather than a wrong model. The Wayback Machine holds six distinct versions of the URL. The edition archived in *November 2021* reproduces 20 domains exactly, with phases between 50 and 53:

| Domain | Second | Phase | Start tick | Re-seed milliseconds |
| --- | --- | --- | --- | --- |
| `adelsbdTfdnedegnbpaositouvihvttneFa[.]com` | 26  | 51  | 19  | 303, 318, 350, 365 |
| `afreibsiibdesbabihaoiadwuiaumeowltt[.]com` | 29  | 51  | 51  | 803, 818, 834, 850, 865, 881, 897, 912, 928, 943, 990 |
| `afrdpouoceietaatuncwaalidWBronrhdlr[.]com` | 29  | 52  | 26  | 412, 428, 475, 506, 522, 537, 553 |
| `afraooirrataeutheFlnaihcsaetitloroy[.]com` | 29  | 51  | 35  | 553, 568, 584, 615, 647 (one extra tick) |
| `HreaesrepisapaorsegdhdIasFeevivezhh[.]com` | 37  | 51  | 52  | 818, 834, 850, 865, 881, 912, 959 |
| `aaleatleexuoaxiejlshanhhrenfenalttp[.]com` | 43  | 52  | 0   | 22, 53, 69, 84, 100, 115 |
| `aalprwhhotnordwitloddneacgesotinass[.]com` | 43  | 52  | 7   | 115, 147, 178, 194, 225, 240, 256, 272, 303, 319, 334, 350 |
| `aalathaovmececorneuotphefnrIkshosas[.]com` | 43  | 52  | 22  | 350, 365, 381, 397, 412, 428, 444, 490 |
| `aalmtsCogghrlanhaptritetdgclwlaeahl[.]com` | 43  | 52  | 30  | 490, 506, 522, 537, 553, 584, 600, 615 |
| `aalbutnstwmdeafamcebeesrlieatysteee[.]com` | 43  | 52  | 38  | 631, 647, 662, 678, 694, 709, 725, 740, 756, 772 |
| `aalmcenpcfnpiomrogulresrryteetesnra[.]com` | 43  | 52  | 49  | 772, 787, 819, 850, 881, 897 |
| `aalaartawhldhhotisltsdchrrhkienrgat[.]com` | 43  | 52  | 57  | 897, 912, 928, 944 |
| `aalletfgPfsetrmiadldneiwsadsgdowsaH[.]com` | 43  | 52  | 60  | 944, 959, 975, 6, 22, 37, 53, 69, 84, 100 |
| `aetgriijsibnsrlneinndauoenewfNrvgkn[.]com` | 46  | 52  | 14  | 225, 256, 272, 287, 303, 319, 334, 350, 381, 397, 412, 428 |
| `Taneientuvceeetttmhtienalttpiwknoar[.]com` | 51  | 52  | 3   | 53, 69, 84, 100, 115, 131 |
| `Taoepvnriafhwatnttagieushtfeinrowiv[.]com` | 51  | 52  | 8   | 131, 147, 178, 209, 225, 240, 256, 272, 287, 303, 319 |
| `TaottiApieratrdrfteinalgerliyemoait[.]com` | 51  | 52  | 20  | 319, 334, 350, 365, 381, 412, 459, 475, 490, 506 |
| `TadhrisissldorlgsSFpgafchatwelssnnh[.]com` | 51  | 52  | 31  | 522, 537, 553, 569, 584 |
| `TatnbamcilbnretviaaaoaaeaHbarkdcnCi[.]com` | 51  | 52  | 37  | 584, 600, 615, 631, 647, 662, 678, 709, 740, 756, 772 |
| `TacedrDtcaerooIstAreehhcsohfldiemio[.]com` | 51  | 52  | 46  | 772, 787, 819, 834, 850, 865, 881, 897 |
| `TaeewgEehangepragnyfIlBambipersmtod[.]com` | 51  | 52  | 57  | 928, 944, 959, 990, 6, 22, 37, 53, 69, 84, 115, 147 |

The last column lists the millisecond values actually used, in order. Gaps of 31 or more milliseconds are ticks skipped because they landed on a non-letter.

## Python Reimplementation

The reimplementation below needs a saved copy of the corpus, check my [Domain Generation A?lgorithms GitHub Page](https://github.com/baderj/domain_generation_algorithms/gutenberg) for a copy.

```python
#!/usr/bin/env python3
import argparse
import os

DEFAULT_SEED = "1866 was marked by"
DEFAULT_CORPUS = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                              "corpus", "2488-h_wayback_20211128135109.htm")
LABEL_LEN = 35
TICKS_PER_SECOND = 64


def load_corpus(path):
    # HttpWebResponse + StreamReader(UTF-8).ReadToEnd(): CRLF kept verbatim.
    with open(path, "rb") as f:
        return f.read().decode("utf-8")


def tick_ms(phase, tick):
    return ((phase + 125 * tick) // 8) % 1000


def generate(corpus, anchor, second, phase, tick):
    n = len(corpus)
    k = 3 * second + 3
    pos = anchor
    label = []
    while len(label) < LABEL_LEN:
        pos += k
        if pos + k >= n:
            return None                       # IndexOutOfRange -> DGA returns null
        c = corpus[pos + k]
        if not c.isalpha():
            for _ in range(TICKS_PER_SECOND):  # spin until the clock yields a letter
                ms = tick_ms(phase, tick)
                if pos + 3 * ms + 3 < n and corpus[pos + 3 * ms + 3].isalpha():
                    k = 3 * ms + 3
                    c = corpus[pos + k]
                    break
                tick += 1
            else:
                return None
        label.append(c)
    return "".join(label) + ".com"


def main():
    ap = argparse.ArgumentParser(description="sample-0.bin Gutenberg-text DGA")
    ap.add_argument("-c", "--corpus", default=DEFAULT_CORPUS,
                    help="saved 2488-h.htm (default: 2021-11-28 Wayback copy)")
    ap.add_argument("-s", "--seed", default=DEFAULT_SEED,
                    help="anchor string searched in the corpus (default from sample)")
    ap.add_argument("--second", type=int, choices=range(60), metavar="0-59",
                    help="DateTime.Now.Second at generation (default: all)")
    ap.add_argument("--phase", type=int, choices=range(125), metavar="0-124",
                    help="timer phase (default: all; the observed run used 50-53)")
    ap.add_argument("--tick", type=int, choices=range(TICKS_PER_SECOND), metavar="0-63",
                    help="timer tick at first re-seed (default: all)")
    ap.add_argument("--count", action="store_true", help="only print the number of domains")
    args = ap.parse_args()

    corpus = load_corpus(args.corpus)
    anchor = corpus.find(args.seed)
    if anchor < 0:
        ap.error("seed string not found in corpus")

    seconds = range(60) if args.second is None else [args.second]
    ticks = range(TICKS_PER_SECOND) if args.tick is None else [args.tick]

    seen = []
    known = set()
    phases = range(125) if args.phase is None else [args.phase]
    for q in phases:
        for s in seconds:
            for t in ticks:
                d = generate(corpus, anchor, s, q, t)
                if d and d not in known:
                    known.add(d)
                    seen.append(d)
    if args.count:
        print(len(seen))
    else:
        for d in seen:
            print(d)


if __name__ == "__main__":
    main()
```

## Characteristics

| property | value |
| --- | --- |
| type | TDN (time-dependent, non-deterministic). The generation scheme fits neither the arithmetic nor the wordlist class: characters are copied from a downloaded text |
| seeding | time-dependent: current second, then current millisecond at each non-letter |
| generation scheme | character selection from an external corpus (Project Gutenberg HTML) at strides of `3 × seed + 3` |
| seed | hardcoded anchor sentence `1866 was marked by` plus the time of day |
| domain change frequency | never by date; changes only when the corpus file changes |
| unique domains (per day) | 331,019 with the 2021-11-28 corpus (same pool every day) |
| sequence | one domain per attempt, chosen by the clock at that moment; no ordered list |
| wait time between domains | none; paced by DNS and TCP timeouts; loop continues while second < minute |
| top level domains | `.com` |
| second level characters | upper- and lowercase letters taken verbatim from the corpus, including `è` in 896 pool domains |
| regex | `^[A-Za-zè]{35}\.com$` |
| second level domain length | 35  |

## References

-   [VirusTotal: sample 3ebf2c50…1ee292](https://www.virustotal.com/gui/file/3ebf2c50285b78f54fbe8c44e386bcc7593aa6751dfdc8220e7b5b89da1ee292)
-   [Wayback Machine: the 2021-11-28 edition of the corpus](https://web.archive.org/web/20211128135109/https://www.gutenberg.org/files/2488/2488-h/2488-h.htm)
-   [Project Gutenberg: Twenty Thousand Leagues Under the Seas](https://www.gutenberg.org/ebooks/2488)
-   [Eric Lippert: Precision and accuracy of DateTime](https://learn.microsoft.com/archive/blogs/ericlippert/precision-and-accuracy-of-datetime)
-   [Plohmann et al.: A Comprehensive Measurement Study of Domain Generating Malware (USENIX Security 2016)](https://www.usenix.org/conference/usenixsecurity16/technical-sessions/presentation/plohmann)
-   [ConfuserEx](https://github.com/yck1509/ConfuserEx)
-   [Trend Micro Threat Encyclopedia: Trojan.Win32.SNOJAN.A](https://www.trendmicro.com/vinfo/us/threat-encyclopedia/malware/trojan.win32.snojan.a)
-   [Kaspersky Threats: Trojan.Win32.Snojan](https://threats.kaspersky.com/en/threat/Trojan.Win32.Snojan.ddlu/)
-   [FortiGuard Encyclopedia: W32/Snojan.SYL!tr](https://www.fortiguard.com/encyclopedia/virus/7388765)

## About this post

-   [December 19, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [The Domain Generation Algorithm](#the-domain-generation-algorithm)
    -   [Why the Milliseconds are Predictable](#why-the-milliseconds-are-predictable)
    -   [The Corpus Changed](#the-corpus-changed)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
