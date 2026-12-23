---
title: The DGA of Caphaw
source: https://bin.re/blog/advent-of-dgas-day-13/
source_host: bin.re
clip_date: 2026-12-23T10:29:26+08:00
trace_id: c19fe4cc-ede2-4fa5-941a-b7f0ec75c10c
content_hash: 35171ebb4e336d7d9f299a52f36ff9c00673c2ab33cb08317fa7680ab33d5199
status: synced
tags:
  - 恶意样本
  - DGA
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: "**TL;DR：** Caphaw/Shylock 样本用 MSVC `rand()` 常数，但取状态低 15 位并四舍五入缩放生成随机子域；因父域硬编码，随机前缀能扰乱黑名单，却无法提升抗关停能力。"
ai_summary_style: key-points
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43f75244-d011-817a-81f2-c479a8c5a219
ioc:
  cves: []
  cwes: []
  hashes:
    - 0c9ca12cda1a0df25eaf69e7570132cf4815790e6b543d464c6e2f1b87955f42
    - 3af9cc6f554a18bef6bc25172231cfe5a66ae4e6
    - 97afabcf7bc4e91cc7488f4d4a058bcf
  domains:
    - 1f5f67fqx1kgdt.doks.cc
    - cz4gvbd.doks.cc
    - doks.cc
    - dzrnc7rthx8h2aq3.doks.cc
    - eca.su
    - el1g2pdk.pqe.su
    - ezsmfygo.soks.cc
    - f3p39rbd1.soks.cc
    - grj12jc8jrrmhipg4.doks.cc
    - jaigt38xi.doks.cc
    - lnxqhkb4gb67d7m.soks.cc
    - m8c2msr.soks.cc
    - pqe.su
    - s2k2pix372vew65o.doks.cc
    - s9cqr07rtf2.pqe.su
    - sito.su
    - soks.cc
    - ssbbhcpqe.doks.cc
    - v5bxux43frqx2.doks.cc
    - v712kae2.pqe.su
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** Caphaw/Shylock 样本用 MSVC `rand()` 常数，但取状态低 15 位并四舍五入缩放生成随机子域；因父域硬编码，随机前缀能扰乱黑名单，却无法提升抗关停能力。
> 
> - **硬编码域名：** 先存 32 位种子，后接 XOR 加密串；密钥低字节逐次乘 845、加 577；遇首个零字节停止；组 1 解出 `pqe.su`/`doks.cc`/`soks.cc` 的 `/index.php`，组 2 解出 `sito.su`/`eca.su`，但组 2 的用途没有查清。
> - **配置替换：** 解析 `hijackcfg/urls_server` 里的 `url` 属性后清空列表并换成新 URL，随后重新调初始化器把三个内置 URL 加回，故内置三项永在列表中。
> - **生成算法：** 字母表 `a-z0-9` 在栈上解码；长度由 `randomize_value_by_percent(12,50)` 决定，循环 6–18 次；每次迭代以 36 为界抽一个字符，再拼成 `<label>.<原域名>`。
> - **PRNG 关键差异：** 更新常数 214013/2531011，取**低** 15 位，除以 32767 后乘上界，再由 x87 `fistp` 四舍五入；因可等于上界，索引 36 指向 NUL，追加后标签静默变短，`cz4gvbd.doks.cc` 即两次抽到 NUL。
> - **种子与规模：** 状态为 0 时用 `GetTickCount`（开机毫秒数）播种，15 位状态使每个基础域最多 32768 种标签（其中一次碰撞）；复现脚本以长度抽取后的状态作种子，无参数默认 21247 输出 `1f5f67fqx1kgdt.doks.cc`。

## The DGA of Caphaw / Shylock

Advent of DGAs - Day 13

Today I’m investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `97afabcf7bc4e91cc7488f4d4a058bcf` |
| SHA1 | `3af9cc6f554a18bef6bc25172231cfe5a66ae4e6` |
| SHA256 | `0c9ca12cda1a0df25eaf69e7570132cf4815790e6b543d464c6e2f1b87955f42` |
| File size | 286,208 bytes |
| Format | Windows PE32 executable |
| Architecture | x86 |
| Language | C++ |
| Runtime | Native, Microsoft C++ toolchain (linker version 10.0, MSVCRT imports) |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/0c9ca12cda1a0df25eaf69e7570132cf4815790e6b543d464c6e2f1b87955f42) |

It produces domains like these

-   `1f5f67fqx1kgdt[.]doks[.]cc`
-   `lnxqhkb4gb67d7m[.]soks[.]cc`
-   `el1g2pdk[.]pqe[.]su`
-   `f3p39rbd1[.]soks[.]cc`
-   `v712kae2[.]pqe[.]su`
-   `jaigt38xi[.]doks[.]cc`
-   `ssbbhcpqe[.]doks[.]cc`
-   `dzrnc7rthx8h2aq3[.]doks[.]cc`
-   `cz4gvbd[.]doks[.]cc`
-   `grj12jc8jrrmhipg4[.]doks[.]cc`
-   `s2k2pix372vew65o[.]doks[.]cc`
-   `m8c2msr[.]soks[.]cc`
-   `s9cqr07rtf2[.]pqe[.]su`
-   `v5bxux43frqx2[.]doks[.]cc`
-   `ezsmfygo[.]soks[.]cc`

These hostnames are built from two independent parts:

1.  The registered domains `doks[.]cc`, `soks[.]cc` and `pqe[.]su` are hardcoded in the executable as XOR-encoded strings.
2.  The random-looking third level domains in front of them are generated at request time by a RNG with unpredictable seeding.

The DGA is not new. Virus Bulletin described the same prefix generator in its 2015 analysis of Caphaw ([The Pluginer – Caphaw](https://virusbulletin.com/virusbulletin/2015/02/paper-pluginer-caphaw)). However, this sample differs from the published pseudocode in two important details:

-   It takes its random value from the *low* 15 bits of the generator state instead of the high bits.
-   An off-by-one in the character selection can pick the string terminator, which silently shortens the label. One of the fifteen hostnames above triggered that edge case twice.

The sample is not packed. The request builder, the encoded URL records and the generator are all present in the original executable. The obfuscation is basic: strings are stored as XOR-encrypted records, the alphabet for the labels is built on the stack and decoded with a single-byte XOR, and Windows APIs are resolved at runtime by hash.

## Source of the Domains

### The Hardcoded URLs

Following the domains backwards starts at the request wrapper. It hands a base URL to a hostname builder, passes the result through request preparation, and sends it with `POST`. If the request fails, the wrapper advances to the next URL in its candidate list. That list is filled by an initializer that decodes three string records, checks that each result is non-empty, and appends it to the list.

Each record begins with a 32-bit seed followed by the encrypted string. The decoder XORs every byte with the low byte of a running key and then advances the key with a multiply-and-add step (multiplier 845, increment 577). Decoding stops at the first decoded zero byte. The stop condition is worth noting if you want to carve the records statically: each record reserves more space than its string needs, and the bytes after the terminator are not meaningful.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1143d5039a334cec.png) ![The initializer decodes the three embedded bootstrap URLs and appends them to the candidate list.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1143d5039a334cec.png)

Decoding all records of the same type yields two groups of URLs, each loaded by its own initializer into a separate list:

| Group | Decoded URLs |
| --- | --- |
| 1   | `hxxps://pqe[.]su/index.php`, `hxxps://doks[.]cc/index.php`, `hxxps://soks[.]cc/index.php` |
| 2   | `hxxps://sito[.]su/index.php`, `hxxps://eca[.]su/index.php` |

The first group accounts for every registered domain in the hostname list above. The second group has no counterpart among those hostnames, and I did not establish when the sample selects it.

The hardcoded list is only the starting point. The sample also parses an XML configuration and reads the `url` attribute of every `url_server` element under `hijackcfg/urls_server`. When it accepts the first of these URLs, it clears the current list, adds the supplied URLs, and then calls the initializer again to put the three embedded URLs back. Virus Bulletin shows such a configuration delivered over C2 with newer server URLs. Base domains can therefore change at runtime without a new build. The embedded three, however, always remain on the list.

### The Domain Generation Algorithm

The DGA receives one of the URLs. On its generation branch it first decodes the character set: the lowercase letters `a` to `z`, followed by the digits `0` to `9`. It then randomly picks the hostname length and then one character per iteration. The scheme, the new label, a dot, and the remainder of the original URL are concatenated, so for example `hxxps://doks[.]cc/index.php` becomes `hxxps://cz4gvbd[.]doks[.]cc/index.php`.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7c4d2f0a85c15485.png) ![The hostname builder: stack-decoded alphabet, length draw, character loop, and the dot used to splice the label into the URL.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7c4d2f0a85c15485.png)

The number of iterations comes from a helper that receives 12 (the mean length) and 50 (a max percentage change), which I named `randomize_value_by_percent`: it varies 12 by up to 50 percent, so the loop runs between 6 and 18 times. Each iteration asks the generator for an index into the alphabet, using the alphabet’s string length of 36 as the bound, and appends the selected character to the label.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45e3201f73954ad5.png) ![The label loop: one PRNG draw per iteration, bounded by the alphabet length, and an append per draw.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45e3201f73954ad5.png)

### The Random Number Generator

The RNG helper keeps a single 32-bit state that the whole process shares. It updates the state with the multiplier 214013 and the increment 2531011. These are the constants of the Microsoft C runtime’s `rand()`, but that is where the similarity ends. `rand()` returns bits 16 to 30 of the state; this helper masks the *low* 15 bits immediately after the update. It then divides that value by 32,767, multiplies by the requested bound, and converts the result to an integer with the x87 `fistp` instruction. With the default control word, `fistp` rounds to nearest rather than truncating.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9082f92336debfe2.png) ![The PRNG helper. IDA shows the update constants reduced modulo 2^15 because only the low 15 bits survive the mask.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9082f92336debfe2.png)

IDA’s decompilation in the screenshot looks odd at first. The stored state uses the familiar constants, but the returned value is computed as

```
(17405 * v1 - 24893) & 0x7FFF
```

These are the same constants reduced modulo 2 15. Since the mask keeps only the low 15 bits, and the low bits of a product and a sum depend only on the low bits of the operands, the decompiler is free to simplify. It also has a practical consequence for the reimplementation: the effective state is only 15 bits wide, so at most 32,768 different labels can be produced per base domain.

Virus Bulletin’s pseudocode describes the high-bit variant. Substituting it for the code in this sample changes every character, so their formula cannot be used to reproduce these hostnames. Whether this is a difference between builds or an inaccuracy in the paper, I did not check.

The two other details, rounding and bound, interact in an interesting way. Because the result is rounded rather than truncated, the scaled value can reach the bound itself. So for character draws, it can produce index 36 which is one past the last digit and points to the alphabet’s terminating NUL byte. The append helper treats its argument as a C string, so appending a NUL adds nothing. The loop still consumes the draw and continues. The first and last index each have only half the probability of the others, so the letter `a` and the empty append are each about half as likely as any other character.

This edge case explains `cz4gvbd[.]doks[.]cc`. The RNG picked 9 as the length, but two consecutive draws selected the NUL byte, leaving only seven visible characters.

### Seeding

The state starts as zero. When the RNG finds a zero state, it seeds it from `GetTickCount`, which returns the milliseconds since boot. Since the same generator also serves other random draws in the process, the state the builder sees depends on what else ran before. Hence, the resulting hostnames are not predictable in advance.

## Python Reimplementation

The reimplementation does not try to reconstruct the uptime seed or the draws made elsewhere in the process. Instead, it takes the effective 15-bit state right after the length draw as its seed. From that state, the length and the complete label follow deterministically. Every supplied hostname corresponds to exactly one such state. The script prints a single hostname and performs no network activity.

```python
import argparse

ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789"
MASK = 0x7FFF


def _scaled(state: int, bound: int) -> int:
    # The denominator is odd, so no scaled value lands exactly on a half.
    return (state * bound + MASK // 2) // MASK


def replay_label(state_after_length: int) -> str:
    """Replay a label from the state immediately after the length draw."""
    state = state_after_length & MASK
    length = 6 + _scaled(state, 12)
    label = []
    for _ in range(length):
        state = (214013 * state + 2531011) & MASK
        index = _scaled(state, len(ALPHABET))
        # Index 36 selects NUL. The sample appends an empty C string.
        label.append(ALPHABET[index:index + 1])
    return "".join(label)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "-s", "--seed", type=lambda value: int(value, 0), default=21247,
        help="effective PRNG state immediately after the length draw",
    )
    parser.add_argument("--base-domain", default="doks.cc")
    args = parser.parse_args()
    print(f"{replay_label(args.seed)}.{args.base_domain}")


if __name__ == "__main__":
    main()
```

For example, the state 9221 makes the length helper request nine draws. The resulting indices are 2, 25, 30, 6, 36, 36, 21, 1 and 3, which spell `c`, `z`, `4`, `g`, nothing, nothing, `v`, `b` and `d`:

```bash
python3 dga.py --seed 9221 --base-domain doks.cc
```

The output is `cz4gvbd[.]doks[.]cc`. Without arguments, the script uses state 21247 and prints the first hostname in the list, `1f5f67fqx1kgdt[.]doks[.]cc`.

## Characteristics

| property | value |
| --- | --- |
| type | TDN-A-N |
| seeding | time-dependent, non-deterministic: `GetTickCount` (uptime in milliseconds) |
| generation scheme | arithmetic: LCG with the MSVC `rand()` constants, low 15 bits, rounded scaling |
| seed | system uptime; the effective state is 15 bits |
| domain change frequency | a new label for every prepared request |
| unique domains | 32,767 distinct labels per base domain (one collision across the 32,768 states) |
| sequence | random |
| wait time between domains | none in the generator; the request loop moves to the next base URL after a failure |
| top level domains | subdomains of `doks.cc`, `soks.cc`, `pqe.su`; further base URLs can be supplied by configuration |
| second level characters | `a-z0-9`; `a` is drawn at half the rate of the other characters |
| regex | `^[a-z0-9]{4,18}\.(doks\.cc\|soks\.cc\|pqe\.su)$` |
| second level domain length | 6 to 18 draws, 4 to 18 visible characters |

## Closing Thoughts

Caphaw’s generator is a good example of how little it takes to defeat hostname-based blocklists. The operator does not need to predict or register anything: three wildcard domains and a cheap random prefix make every request look unique. Unlike a classic DGA, however, the defender loses nothing important. The parent domains are fixed, hardcoded and recoverable by decoding a handful of records, so the random part adds noise but no resilience against takedowns. The 2014 court action, which listed the parent domains directly, shows this.

From a reverse-engineering point of view, the sample is a reminder not to trust published pseudocode over the instructions at hand. The high-bit versus low-bit difference and the reachable NUL byte are both small. Each one alone is enough to make a reimplementation fail on real data.

## References

-   [VirusTotal: 0c9ca12cda1a0df25eaf69e7570132cf4815790e6b543d464c6e2f1b87955f42](https://www.virustotal.com/gui/file/0c9ca12cda1a0df25eaf69e7570132cf4815790e6b543d464c6e2f1b87955f42)
-   [DGA repository, work item 430](https://git.bin.re/baderj/dga/-/work_items/430)
-   [Malpedia: Shylock (aka Caphaw)](https://malpedia.caad.fkie.fraunhofer.de/details/win.shylock)
-   [Virus Bulletin: The Pluginer – Caphaw](https://virusbulletin.com/virusbulletin/2015/02/paper-pluginer-caphaw)
-   [ESET WeLiveSecurity: Caphaw – attacking major European banks with Webinject plugin](https://www.welivesecurity.com/2013/02/25/caphaw-attacking-major-european-banks-with-webinject-plugin/)
-   [BAE Systems: The Merchant of Venice marches on Italy](https://baesystemsai.blogspot.com/2014/03/the-merchant-of-venice-marches-on-italy.html)
-   [Court order in the Shylock domain seizure, E.D. Va. 1:14-cv-00811](https://cases.justia.com/federal/district-courts/virginia/vaedce/1%3A2014cv00811/306813/59/0.pdf)

## About this post

-   [December 13, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Source of the Domains](#source-of-the-domains)
    -   [The Hardcoded URLs](#the-hardcoded-urls)
    -   [The Domain Generation Algorithm](#the-domain-generation-algorithm)
    -   [The Random Number Generator](#the-random-number-generator)
    -   [Seeding](#seeding)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [Closing Thoughts](#closing-thoughts)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.

Malpedia

For more information about the malware in this blog post see the [Malpedia entry on Shylock](https://malpedia.caad.fkie.fraunhofer.de/details/win.shylock).
