---
title: The DGA of MLTBackdoor
source: https://bin.re/blog/advent-of-dgas-day-21/
source_host: bin.re
clip_date: 2026-12-23T10:33:38+08:00
trace_id: d81d9fa2-b39f-4396-9868-d2fd7b46aed4
content_hash: abf9cab7837ef4b502a98e0d75fd5a4934585ca473770b0ff76b7cc5f5a40faa
status: synced
tags:
  - 恶意样本
  - 协议分析
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: "**TL;DR：** MLTBackdoor 的 DGA 用 32 位 LCG 根据日期算出种子，每天生成一个 11 字符加 `.com` 的域名；如果获取日期失败，就使用固定种子 `0x3585FE92`，生成始终不变的 `vjvzc9ycjr7[.]com`。"
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43f75244-d011-81f3-bc12-ecd2c879b43c
ioc:
  cves: []
  cwes: []
  hashes:
    - 2220101b5547ed17d4c453aa039bd5716cddde8d
    - 93d7d2ebd1d30bc28bea7d4635593a22
    - ced6b0f44410f6133ad63b61e04613a8b56cc3338d7b34497540e9541163e7ec
  domains:
    - 1jajqd3qdlt.com
    - 347u3v47jip.com
    - 8hq0z19ax9s.com
    - anmqdjub368.com
    - ce95wnudq0a.com
    - e06g9pfuwxq.com
    - grsbt9gg4bs.com
    - idpm6b1x9o8.com
    - ki5c3dmyfmp.com
    - ma8r3x60nfa.com
    - pvo20zrhtc7.com
    - rnbxzjr3gqs.com
    - t888wlck639.com
    - vjvzc9ycjr7.com
    - xlret7yn0ur.com
    - zrno69io6r7.com
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** MLTBackdoor 的 DGA 用 32 位 LCG 根据日期算出种子，每天生成一个 11 字符加 `.com` 的域名；如果获取日期失败，就使用固定种子 `0x3585FE92`，生成始终不变的 `vjvzc9ycjr7[.]com`。
> 
> - **样本画像：** PE32+ DLL，x86-64，1,203,200 字节，MD5 `93d7d2ebd1d30bc28bea7d4635593a22`；API 几乎全部在运行时解析，导入表基本无用。
> - **定位切入点：** 从控制流平坦化的大函数 `0x18010F400` 中经函数指针表的间接调用入手；由第二参数（宽字符主机名）与第三参数 443 识别出 `WinHttpConnect`，反向追溯到 ASCII 域名的逐字节拷贝循环，进而定位到生成器。
> - **种子计算：** 调用 `GetSystemTime`，把年月日拼成十进制（例：20260613），先执行一次推进 `state = 1664525*state + 1013904223`。
> - **域名生成：** 每步按 `state = (1664525*state + 1013904223) mod 2^32` 推进；取高 16 位对 36 取模，0 到 25 映射为 `a–z`，26 到 35 映射为 `0–9`；重复 11 次后加 `.com`；每次运行只生成一个候选域名。
> - **回退与混淆：** 在获取时间前先写入常量种子 897973906，作为无法解析时间时的回退；部分标签字符由 SSE 寄存器配合 `pcmpgtw` 与 25 比较批量生成，加法被改写为混合布尔算术；正则 `^[a-z0-9]{11}[.]com$`，并给出 Python 复现（支持 `--date`/`--seed`/`--version`）。

Advent of DGAs - Day 21

Today I’m investigating the following MLTBackdoor sample

| Field | Value |
| --- | --- |
| MD5 | `93d7d2ebd1d30bc28bea7d4635593a22` |
| SHA1 | `2220101b5547ed17d4c453aa039bd5716cddde8d` |
| SHA256 | `ced6b0f44410f6133ad63b61e04613a8b56cc3338d7b34497540e9541163e7ec` |
| File size | 1,203,200 bytes |
| Format | PE32+ DLL |
| Architecture | x86-64 |
| Language | Unknown |
| Runtime | Not applicable |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/ced6b0f44410f6133ad63b61e04613a8b56cc3338d7b34497540e9541163e7ec) |

The malware produces domains like these:

-   `ki5c3dmyfmp[.]com`
-   `anmqdjub368[.]com`
-   `zrno69io6r7[.]com`
-   `pvo20zrhtc7[.]com`
-   `e06g9pfuwxq[.]com`
-   `347u3v47jip[.]com`
-   `t888wlck639[.]com`
-   `idpm6b1x9o8[.]com`
-   `8hq0z19ax9s[.]com`
-   `xlret7yn0ur[.]com`
-   `ma8r3x60nfa[.]com`
-   `ce95wnudq0a[.]com`
-   `1jajqd3qdlt[.]com`
-   `rnbxzjr3gqs[.]com`
-   `grsbt9gg4bs[.]com`

The sample is discussed in [this blog post by Zscaler](https://www.zscaler.com/blogs/security-research/technical-analysis-mltbackdoor). The post does not show the DGA, but Zscaler Threatlabz published the DGA in their [GitHub repo](https://github.com/ThreatLabz/tools/blob/main/mltbackdoor/dga.py). The DGA matches my analysis, but does not include the fallback seed path.

## The Domain Generation Algorithm

### Finding the DGA

MLTBackdoor resolves almost all of its API functions at runtime, so the import table doesn’t tell you much. The easiest way in is from the network side: find the call that opens the C2 connection and work backwards from its arguments. To find the network call in the big, control-flow-flattened function at `0x18010F400` seems impossible:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8321b0e1a4bdace3.png) ![Control flow flattened function](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8321b0e1a4bdace3.png)

But there is an indirect call through a function-pointer table. Its arguments give it away as `WinHttpConnect`: the second argument is a wide-character hostname buffer, and the third is the port 443:

```cpp
...
    *((_WORD *)szDomain + nDomainIndex) = 0;
    LOWORD(v0) = 443;
    qword_18014CD98 = (*((__int64 (__fastcall **)(__int64, _QWORD *, __int64, _QWORD))&xmmword_18014CD40 + 1))(
...
```

Right before the call, the code writes the terminating null into the wide buffer. Just above that is a small loop that copies an ASCII string byte by byte into that buffer. Following that ASCII string back to where it is written leads straight to the domain generator.

### Seeding

The seed comes from a short helper. It receives a function pointer to `GetSystemTime` which it runs. Then reads the year, month and day and combines them into a single decimal number. For June 13, 2026, this gives `20260613`. Before returning, the helper advances the seed by one step of the random number generator described in the next section:

```cpp
unsigned int __fastcall seeding(void (__fastcall *GetSystemTimeFn)(LPSYSTEMTIME), unsigned int *seed)
{
  unsigned int result; // eax
  SYSTEMTIME date; // [rsp+20h] [rbp-18h] BYREF

  date = 0;
  GetSystemTimeFn(a1: &date);
  result = 1664525 * (10000 * date.wYear + 100 * date.wMonth + date.wDay) + 1013904223;
  *seed = result;
  return result;
}
```

### Generating the Domain

The random number generator is a classic linear congruential generator (LCG) with the well-known constants:

```
state = (1664525 * state + 1013904223) mod 2^32
```

Each character comes from the upper 16 bits of the current state, reduced modulo 36:

-   values 0–25 become `a` – `z`
-   values 26–35 become `0` – `9`

The process repeats eleven times then the top level domain `.com` is appended.

The compiler (and the obfuscator) make the DGA impossible to read for a human. Part of the label is computed in SSE registers, several characters at once, with a `pcmpgtw` against 25 choosing between the letter and the digit base. The remaining characters go through ordinary scalar code that does exactly the same thing. On top of that, simple operations are rewritten as mixed boolean-arithmetic expressions; for example, the `+ 1013904223` is expressed as a combination of `and`, `or` and `add`.

### A fixed Fallback Seed

Before the generator even tries to get the date, it stores the fixed value `0x3585FE92` (897973906) in the seed variable. If the time function can’t be resolved, this value is used as the starting state. The result is a single fallback domain that never changes: `vjvzc9ycjr7[.]com`.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ecf42c460079f144.png) ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ecf42c460079f144.png)

Either way, the DGA produces only *one domain per run*.

## Python Reimplementation

Use `--date` generate the domain for a specific date. The default version follows the calendar branch, select `--version fallback` to use the binary’s fixed initial state, with `--seed` available to use a seed different from the one in the analysed sample.

```python
import argparse
from datetime import date

FALLBACK_STATE = 897973906
ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789"
DOMAINS_PER_DAY = 1


def advance(state):
    return (1664525 * state + 1013904223) & 0xFFFFFFFF


def generate(day, seed=FALLBACK_STATE, version="date"):
    """Use the calendar branch or the fixed-state fallback branch."""
    state = seed
    if version == "date":
        state = advance(day.year * 10000 + day.month * 100 + day.day)
    label = []
    for _ in range(11):
        label.append(ALPHABET[(state >> 16) % len(ALPHABET)])
        state = advance(state)
    return "".join(label) + ".com"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-d", "--date", type=date.fromisoformat, default=date.today(),
                        metavar="YYYY-MM-DD")
    parser.add_argument("-s", "--seed", type=lambda value: int(value, 0),
                        default=FALLBACK_STATE, help="fallback state (default: %(default)s)")
    parser.add_argument("-v", "--version", choices=("date", "fallback"), default="date")
    args = parser.parse_args()
    if not 0 <= args.seed <= 0xFFFFFFFF:
        parser.error("--seed must be an unsigned 32-bit integer")
    for _ in range(DOMAINS_PER_DAY):
        print(generate(args.date, args.seed, args.version))


if __name__ == "__main__":
    main()
```

### Characteristics

The classification describes the primary calendar branch. The deterministic, time-independent fallback uses the same label construction.

| Property | Value |
| --- | --- |
| Type | TDD-A-N, time-dependent deterministic arithmetic, with a time-independent fallback |
| Seeding | Calendar day for the primary branch |
| Generation scheme | 32-bit LCG and character selection by residue |
| Seed | Packed Gregorian date followed by one advance, or fixed fallback state |
| Domain change frequency | Daily on the calendar branch, constant on the fallback |
| Unique domains | One candidate per day on a given branch, 40 distinct across the supplied interval |
| Sequence | Deterministic, one candidate per invocation |
| Wait time between domains | No wait inside generation, reconnect interval unverified |
| Top-level domains | `com` |
| Second-level characters | Lowercase ASCII letters and decimal digits |
| Regex | `^[a-z0-9]{11}[.]com$` |
| Second-level domain length | 11  |

## References

-   [ThreatLabz technical analysis of MLTBackdoor](https://threatlabz.zscaler.com/blogs/security-research/technical-analysis-mltbackdoor)
-   [Malpedia family record](https://malpedia.caad.fkie.fraunhofer.de/details/win.mltbackdoor)
-   [Original VirusTotal behavior report](https://www.virustotal.com/gui/file/ced6b0f44410f6133ad63b61e04613a8b56cc3338d7b34497540e9541163e7ec/behavior)

## About this post

-   [December 21, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [The Domain Generation Algorithm](#the-domain-generation-algorithm)
    -   [Finding the DGA](#finding-the-dga)
    -   [Seeding](#seeding)
    -   [Generating the Domain](#generating-the-domain)
    -   [A fixed Fallback Seed](#a-fixed-fallback-seed)
-   [Python Reimplementation](#python-reimplementation)
    -   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.

Malpedia

For more information about the malware in this blog post see the [Malpedia entry on MLTBackdoor](https://malpedia.caad.fkie.fraunhofer.de/details/win.mltbackdoor).
