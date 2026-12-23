---
title: The DGA of Mewsei
source: https://bin.re/blog/advent-of-dgas-day-22/
source_host: bin.re
clip_date: 2026-12-23T10:34:09+08:00
trace_id: bd50c22c-0fd6-465e-9773-5b6ecb3bed5b
content_hash: 69208bca61ebb3bf2f90061dd744eb77be234752829198bc5f0dcfe61e6a69a2
status: synced
tags:
  - 恶意样本
  - DGA
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: Mewsei（NionSpy，版本 4.1.9.1）是一种 TID-A 类型、与时间无关的算术型 DGA：它用字符串“42”作为种子，驱动 Microsoft CRT 的 32 位线性同余 PRNG，生成 8–15 位的元音与辅音成对标签，并拼接 `no-ip[.]org` 后缀。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43f75244-d011-819d-a47b-d3b694fd3e94
ioc:
  cves: []
  cwes: []
  hashes:
    - 2b81d0a28ca0c4943d11be849a047168
    - 63f209115717b6e12d47d831d38c5ff96a441691e48798a9493902a9fdbe2435
    - e74efc47b0411b20d6b9d2cbbc8f9d97e1d50862
  domains:
    - afevereqibage.no-ip.org
    - afguuviqawaf.no-ip.org
    - bepuniipirpu.no-ip.org
    - ddns.net
    - dixutudufa.no-ip.org
    - doanusfise.no-ip.org
    - no-ip.org
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Mewsei（NionSpy，版本 4.1.9.1）是一种 TID-A 类型、与时间无关的算术型 DGA：它用字符串“42”作为种子，驱动 Microsoft CRT 的 32 位线性同余 PRNG，生成 8–15 位的元音与辅音成对标签，并拼接 `no-ip[.]org` 后缀。
> 
> - **样本信息：** 样本为 x86 的 Win32 PE，大小 180,749 字节，静态链接 MSVC 运行库，MD5 为 2b81d0a28ca0c4943d11be849a047168。
> - **种子与 PRNG：** 配置从字符串表中解码得到，每条记录带字节异或密钥、长度和指针；种子字符串“42”被解码成整数，并传给 srand。每次取随机数时，状态按 `state = 214013*state + 2531011`（32 位）推进，返回值取高 16 位的 15 位。
> - **标签生成：** 先做一次抽取，得到长度 `8 + rand()%8`；随后每两个字符构成一对，先抽取决定元音和辅音的先后顺序（由 `rand() & 0x100` 决定），再分别用 `%5` 和 `%18` 从 `aeiouy`、`bcdfghklmnpqrstvwxz` 中取值；由于除数与数组长度不符，`y` 和 `z` 永远不会出现，而且相邻两对之间可能出现相同类别的字符。
> - **探测节奏：** 候选域名逐个解析，没有间隔等待；一轮结束后如果没有成功回复，就休眠 30 秒再重新开始整个序列。原文正文称尝试上限为 64，而分类表和 Python 复现代码使用 128 个候选；这是原文中一处不一致的细节。
> - **与 Symmi 的差异：** 算法结构、PRNG 以及 `y`/`z` 不可达等索引问题都与 Symmi 相同；差别在于种子被固定为 42，不再混入日历值，并且后缀为 `no-ip[.]org`，每轮都会产出同一确定序列；文中提供了用 Python 复现该序列的脚本。

Advent of DGAs - Day 22

Today I am investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `2b81d0a28ca0c4943d11be849a047168` |
| SHA1 | `e74efc47b0411b20d6b9d2cbbc8f9d97e1d50862` |
| SHA256 | `63f209115717b6e12d47d831d38c5ff96a441691e48798a9493902a9fdbe2435` |
| File size | 180,749 bytes |
| Format | Windows PE32 executable |
| Architecture | x86 |
| Language | Native C-style code. Exact source language unknown |
| Runtime | Statically linked Microsoft Visual C runtime. Exact compiler version unknown |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/63f209115717b6e12d47d831d38c5ff96a441691e48798a9493902a9fdbe2435) |

It produces domains like these

-   `afevereqibage[.]no-ip[.]org`
-   `afguuviqawaf[.]no-ip[.]org`
-   `bepuniipirpu[.]no-ip[.]org`
-   `dixutudufa[.]no-ip[.]org`
-   `doanusfise[.]no-ip[.]org`

The malware is *Mewsei / NionSpy* with an internal version string of `4.1.9.1`.

## Domain Generation Algorithm

Settings for the malware come from a decoded string table. Each record supplies a byte key, a length and a pointer to encoded bytes. The decoder XORs every byte of the value with the record’s key and adds a terminating zero. For instance, this shows the decoded DGA domain suffix in the debugger:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c5281e90b27fb389.png) ![Decoded top level domain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c5281e90b27fb389.png)

The seed is stored the same way as a string “42”. The DGA first converts it to an integer and initializes the thread-local CRT random state with it. Mewsei uses a shared unsigned 32-bit linear congruential PRNG state. Each draw advances that state with the Microsoft CRT multiplier and increment, then returns 15 bits from the high word.

Mewsei generates and probes candidate domains one at a time. A pass ends after the first accepted reply or after the configured attempt limit, which is 64 in our case. The malware does not pause when resolving domains. When all 64 attempts fail, it sleeps for 30 seconds and tries again.

The first random draw for a domains sets its length to 8 plus the remainder modulo 8 (so labels are 8 to 15 characters). The next draw selects the order of the alphabets for each pair, whether to pick vowels or consonants first. Two more draws index the two alphabets, or one if the output ends halfway through a pair.

The stored arrays contain the vowels `aeiouy` and consonants `bcdfghklmnpqrstvwxz`. The active branch uses divisors of five and eighteen, leaving `y` and `z` unreachable. Each complete pair contains one vowel and one consonant, but adjacent characters from different pairs can come from the same alphabet. The generated label is lowercase and the code appends the decoded `no-ip[.]org` suffix.

```c
char *__usercall GenerateRandomLabelWithSuffix@<eax>(unsigned int a1@<eax>, const char *a2, char a3)
{
  unsigned int v4; // eax
  size_t v5; // esi
  char *v6; // ebx
  unsigned int i; // esi
  unsigned int j; // esi
  size_t v9; // edi
  unsigned int v10; // edi
  int v11; // ebx
  char *v12; // esi
  unsigned int v13; // edi
  const char *v15; // [esp+Ch] [ebp-10h]
  const char *v16; // [esp+10h] [ebp-Ch]
  char *v17; // [esp+14h] [ebp-8h]
  unsigned int v18; // [esp+18h] [ebp-4h]
  int k; // [esp+28h] [ebp+Ch]

  v4 = 0;
  if ( (a3 & 2) != 0 )
  {
    if ( a2 != nullptr )
      v4 = strlen(a2);
    v5 = v4 + 16;
    do
      v6 = (char *)malloc(Size: v5);
    while ( v6 == nullptr );
    for ( i = 0; i < 2; v6[i - 1] = aBcdfghklmnpqrs[rand() % 0x13u] - 32 )
      ++i;
    for ( j = 2; j < 6; v6[j - 1] = rand() % 10 + 48 )
      ++j;
    v6[j] = 0;
    if ( a2 != nullptr )
LABEL_36:
      strcat(v6, a2);
  }
  else
  {
    if ( a2 != nullptr )
      v4 = strlen(a2);
    v18 = a1;
    if ( a1 > 260 - v4 )
    {
      v18 = 259 - v4;
      a1 = 259 - v4;
    }
    v9 = a1 + v4 + 4;
    do
      v17 = (char *)malloc(Size: v9);
    while ( v17 == nullptr );
    if ( (rand() & 0x100) != 0 )
    {
      v15 = "bcdfghklmnpqrstvwxz";
      v16 = "aeiouy";
    }
    else
    {
      v15 = "aeiouy";
      v16 = "bcdfghklmnpqrstvwxz";
    }
    v10 = 0;
    v11 = 0;
    if ( a1 != 0 )
    {
      do
      {
        if ( v11 == 2 )
        {
          if ( (rand() & 0x100) != 0 )
          {
            v15 = "bcdfghklmnpqrstvwxz";
            v16 = "aeiouy";
          }
          else
          {
            v15 = "aeiouy";
            v16 = "bcdfghklmnpqrstvwxz";
          }
          v11 = 0;
        }
        v12 = (char *)(&v15)[v11];
        ++v10;
        ++v11;
        v17[v10 - 1] = v12[rand() % (unsigned int)("bcdfghklmnpqrstvwxz" != v12 ? 5 : 18)];
      }
      while ( v10 < v18 );
      a1 = v18;
    }
    v6 = v17;
    if ( (a3 & 1) == 0 )
    {
      *v17 -= 32;
      v13 = 1;
      for ( k = 0; v13 < a1; ++v13 )
      {
        if ( k == 3 && (rand() & 0x100) != 0 )
          v6[v13] -= 32;
        ++k;
      }
    }
    v6[a1] = 0;
    if ( a2 != nullptr )
      goto LABEL_36;
  }
  return v6;
}
```

## Comparison with “Symmi”

The Domain Generation is the same as [The DGA of Symmi](https://bin.re/blog/the-dga-of-symmi/). Both samples use the Microsoft CRT PRNG to generate 8–15-character labels in vowel–consonant pairs. They also share the same indexing quirk that excludes y and z from the output. The difference is in the seed and the candidate list. Todays sample uses `42` directly and tries up to 128 names under `no-ip[.]org`, producing the same sequence on every pass. The published Symmi sample combines 42 with calendar values and tries up to 64 names under `ddns[.]net` per pass.

## Python Reimplementation

```python
#!/usr/bin/env python3
"""Reproduce the offline fallback hostname sequence in stage-0.bin."""

import argparse
from collections.abc import Iterator

VOWELS = "aeiou"
CONSONANTS = "bcdfghklmnpqrstvwx"
SUFFIX = ".no-ip.org"
CANDIDATE_COUNT = 128


def rand_stream(seed: int) -> Iterator[int]:
    state = seed & 0xFFFFFFFF
    while True:
        state = (214013 * state + 2531011) & 0xFFFFFFFF
        yield (state >> 16) & 0x7FFF


def domains(seed: int = 42) -> Iterator[str]:
    random_values = rand_stream(seed)
    for _ in range(CANDIDATE_COUNT):
        length = 8 + next(random_values) % 8
        label = []
        for start in range(0, length, 2):
            alphabets = (VOWELS, CONSONANTS)
            if next(random_values) & 0x100:
                alphabets = (CONSONANTS, VOWELS)
            for alphabet in alphabets[:min(2, length - start)]:
                label.append(alphabet[next(random_values) % len(alphabet)])
        yield "".join(label) + SUFFIX


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-s", "--seed", type=int, default=42,
                        help="initial PRNG seed (default: 42)")
    args = parser.parse_args()
    for domain in domains(args.seed):
        print(domain)


if __name__ == "__main__":
    main()
```

## Characteristics

The taxonomy below uses Plohmann et al.’s definition of arithmetic generation. The leftmost label is generated under a fixed dynamic DNS service domain. [USENIX DGA taxonomy](https://www.usenix.org/system/files/conference/usenixsecurity16/sec16_paper_plohmann.pdf)

| Property | Value |
| --- | --- |
| Type | TID-A, time-independent deterministic arithmetic DGA |
| Seeding | Independent of date, time and host state |
| Generation scheme | 32-bit CRT linear congruential PRNG and pairwise alphabet indexing |
| Seed | Embedded decimal text `42`, decoded and passed to `srand` |
| Domain change frequency | Fixed sequence for this configuration |
| Unique domains per complete pass | 128 at seed 42 |
| Sequence | Deterministic order, restarting on each fallback pass |
| Wait time between domains | No explicit sleep between candidates. A 30-second pause follows the pass |
| Top-level domains | `.org`, always beneath the fixed No-IP suffix |
| Generated label characters | Lowercase `aeiou` and `bcdfghklmnpqrstvwx` in vowel–consonant pairs |
| Regex | The pair-aware DNS filter below captures the label shape |
| Generated label length | 8–15 characters. The second-level label `no-ip` is fixed |

## References

-   [VirusTotal sample reference](https://www.virustotal.com/gui/file/63f209115717b6e12d47d831d38c5ff96a441691e48798a9493902a9fdbe2435)
-   [Microsoft Security Intelligence, Mewsei.B](https://www.microsoft.com/en-us/wdsi/threats/malware-encyclopedia-description?Name=Virus:Win32/Mewsei.B)
-   [McAfee Labs, Taking a Close Look at Data-Stealing NionSpy File Infector](https://www.mcafee.com/blogs/other-blogs/mcafee-labs/taking-a-close-look-at-data-stealing-nionspy-file-infector/)
-   [The DGA of Symmi](https://bin.re/blog/the-dga-of-symmi/)
-   [Plohmann et al., A Comprehensive Measurement Study of Domain Generating Malware](https://www.usenix.org/system/files/conference/usenixsecurity16/sec16_paper_plohmann.pdf)

## About this post

-   [December 22, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Domain Generation Algorithm](#domain-generation-algorithm)
-   [Comparison with "Symmi"](#comparison-with-%22symmi%22)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.

Malpedia

For more information about the malware in this blog post see the [Malpedia entry on MewsSpy](https://malpedia.caad.fkie.fraunhofer.de/details/win.mewsei).
