---
title: The DGA of Chihi
source: https://bin.re/blog/advent-of-dgas-day-20/
source_host: bin.re
clip_date: 2026-12-23T10:32:51+08:00
trace_id: 1a157f5b-17b9-4eb5-83c1-29f682ed6cbe
content_hash: 1440bc7abcadec6fc904746f54f04b9829f96b98d12b7bb692e5ee74516a9964
status: synced
tags:
  - 恶意样本
  - DGA
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: Chihi/SaleStat 是一类 Android 恶意样本：它把一份经 AES 加密的种子还原为纯确定性、与时间无关的 100 个 .cc 域名（形式为 base36 种子加上 i² 倍首字符偏移）。
ai_summary_style: key-points
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43f75244-d011-8135-a4a6-f2a028e8c211
ioc:
  cves: []
  cwes: []
  hashes:
    - 3cf894c1be27ad8cbb6637f8b44b39f3
    - 423fc262a903b8535a9cc596b3f51a2254b791b1
    - 86276ee9e66228f1b1151e57c56e29a6
    - a46780a24111f056d95f955462606901
    - b1ef0da3fc4e5290006f3bfaa57af6f743497ac379ff432a5b3faf098d2d0055
  domains:
    - 749e6c4428.cc
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Chihi/SaleStat 是一类 Android 恶意样本：它把一份经 AES 加密的种子还原为纯确定性、与时间无关的 100 个 .cc 域名（形式为 base36 种子加上 i² 倍首字符偏移）。
> 
> - **样本与脱壳：** APK 含一个 DEX，以及 ARM64、ARMv7 各一对 native 库；DEX 中缺席的方法由原生表登记类名和方法名，再通过 JNI 包装进入随包携带的原生字节码解释器。
> - **种子解密链：** 密钥取字符串 `ota.host.a46780a24111f056d95f955462606901` 的原始 MD5 摘要 `3cf894c1be27ad8cbb6637f8b44b39f3`；种子先 Base64 解码，再 gunzip，最后用 AES-CFB 解密，得到 `e1944fa207`。
> - **生成算法：** `domain(i) = base36(int(seed,36) + i² × (ord(seed[0])+1)) + ".cc"`，i 取 0–99；i=0 时原样返回种子，因此已知域名可反推种子。
> - **特征归类：** Plohmann 分类为 TID-A（时间无关确定性算术），每个种子固定产出 100 个域名，顶级域固定为 `cc`，本种子形态匹配 `^[0-9a-z]{10}\.cc$`，无日期或随机输入。
> - **复现与来源：** 原型代码来自 Synthient 存档的 `lib_autorun` AAR 中的 Kotlin 类 `HostManager`；文中附有 Python 复现（base36 编码加线性偏移枚举），默认种子即上述 APK 种子。

## The DGA of Chihi / SaleStat

Advent of DGAs - Day 20

Today I’m investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `86276ee9e66228f1b1151e57c56e29a6` |
| SHA1 | `423fc262a903b8535a9cc596b3f51a2254b791b1` |
| SHA256 | `b1ef0da3fc4e5290006f3bfaa57af6f743497ac379ff432a5b3faf098d2d0055` |
| File size | 919026 bytes |
| Format | Android APK with an APK Signing Block |
| Architecture | Android DEX with ARM64 and ARMv7 native libraries |
| Language | JVM-language code compiled to DEX, with native ARM code |
| Runtime | Android Runtime and a bundled native bytecode interpreter |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/b1ef0da3fc4e5290006f3bfaa57af6f743497ac379ff432a5b3faf098d2d0055) |

A report by Synthient [Chihi: Long Live the Installer](https://synthient.com/blog/chihi-long-live-the-installer) calls this malware *Chihi* aka *SaleStat* of version 15 and mentions a Domain Generation Algorithm with this example domain given:

-   `749e6c4428[.]cc`

[Malpedia’s BADBOX entry](https://malpedia.caad.fkie.fraunhofer.de/details/apk.badbox) provides context for the broader Android device ecosystem. Chihi/SaleStat is the more precise identification for this build.

## Unpacking

Inside the APK, ZIP decompression yields one DEX file and two pairs of native shared objects, each pair serving a different Android ABI:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eb7807fd48780a3e.png) ![Proportional extraction diagram for the APK and its five code components](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eb7807fd48780a3e.png)

Decompression exposes the code containers. Recovering the protected methods takes another step. Some DEX methods are ordinary bytecode, while others appear as native declarations. Their class initializers pass a group number to the shared registration routine. That routine recovers the class and method names from native tables and registers a corresponding set of JNI wrappers. Each wrapper passes a method body and operand resolver to the companion interpreter. Reconstructing those bindings connects the Java-side names to the native bytecode, making it possible to follow data through methods whose DEX bodies are absent.

The ARM64 libraries expose both sides of that boundary. One contains the wrappers and their protected bytecode, and the other provides the interpreter. The ARM32 build preserves matching bytecode for the sampled preference readers and selector. VirusTotal also lists a dropped object whose MD5 matches the ARM32 wrapper library, and Droidy lists the native module by name. These are separate observations from the static archive layout and help establish which extracted files matter to the analysis. [VirusTotal Behavior](https://www.virustotal.com/gui/file/b1ef0da3fc4e5290006f3bfaa57af6f743497ac379ff432a5b3faf098d2d0055/behavior)

## The Domain Generation Algorithm

The DGA has two parts which come from two places.

1.  This APK holds the input, an encrypted seed.
2.  A separate Chihi library, `lib_autorun`, which Synthient archived, shows how a seed becomes domains.

We follow the seed from the DEX to its plaintext, and then through the library’s generator.

### Seeding

The DGA reads an embedded default seed. This seed is encrypted with AES, whose key and IV lie in the same DEX:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/770afcc744b16fcb.png) ![Hex view of stage-1.bin showing the Base64 seed blob, the key phrase and the IV byte array](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/770afcc744b16fcb.png)

To decrypt the seed the key is the raw MD5 digest of `ota.host.a46780a24111f056d95f955462606901`: `3cf894c1be27ad8cbb6637f8b44b39f3`.

The seed is then base64-decoded, unzipped and then AES decrypted in CFB mode, with the MD5 hased key and the IV from the config:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8690d2f256c5c655.png) ![CyberChef recipe From Base64, Gunzip, AES Decrypt (CFB) turning the blob into e1944fa207](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8690d2f256c5c655.png)

Synthient reports the same seed for this package. [Synthient’s seed table](https://synthient.com/blog/chihi-long-live-the-installer#domain-generation-algorithm) MD5 serves only to derive the AES key. Despite the name `randomDomainMD5`, no hash appears in the domain generation algorithm itself.

### The Algorithm

The APK decrypts the seed but does not contain the code that turns it into domains. Synthient’s [archived](https://github.com/synthient/public-research/blob/main/2026/11/Chihi/code-rebooter-lib_autorun.zip) version of the Chihi `lib_autorun` SDK does. The AAR’s `classes.jar` contains the Kotlin class `io.github.lib_autorun.host.HostManager`. Its entry point reads the seed in the same way as the APK:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/12efa9068e72c983.png) ![Bytecode of getSlaveAvailableHost reading getRandomDomainMD5 and decrypting it with the same key phrase](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/12efa9068e72c983.png)

The coroutine starts one job for each index from 0 to 99. The jobs run on the I/O dispatcher, and none waits for another.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/524ab9ecbba56a88.png) ![Bytecode of the coroutine creating IntRange(0, 99) and launching one job per index](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/524ab9ecbba56a88.png)

Each job calls `buildDomain(seed, i)`, the whole generator:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ba47ff28ba0fff15.png) ![Bytecode of buildDomain: index mod 100, squared, times first char plus one, incrementString, append .cc](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ba47ff28ba0fff15.png)

This computes `inc = i² × (seed[0] + 1)`, then `incrementString(seed, inc) + ".cc"`

`incrementString` treats the label as a base-36 counter with the digits `0–9a–z` and adds 1 to it `inc` times. A switch on the rightmost character does the work. `9` becomes `a`. `z` becomes `0` and carries into the next character to the left. Any other character moves up by one. A carry past the leftmost character prepends `1`:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/313edc6042a3df3a.png) ![Bytecode of incrementString showing the lookupswitch on ‘9’ and ‘z’ and the carry logic](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/313edc6042a3df3a.png)

Repeating *"+1, with carry"* `inc` times is the same as base-36 addition, so the generator reduces to one line:

```
domain(i) = base36( int(seed, 36) + i² × (ord(seed[0]) + 1) ) + ".cc"
```

The generator uses no date and no random number. One seed always yields the same 100 domains.

### Example

For `e1944fa207` the first character is *e* (101), so the multiplier is 102. Index 0 adds nothing and returns the seed unchanged. Index 1 adds 102, which is `2u` in base 36: `07 + 2u = 31`, so the last two characters become `31`. The next screenshot shows the first few and the final 2 iterations:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2369dd4339c15f2.png) ![Terminal output listing index, increment, base-36 increment and resulting domain for the APK seed](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2369dd4339c15f2.png)

The example domain from the introduction comes from the same scheme. `749e6c4428[.]cc` is the index-0 candidate of a different seed, `749e6c4428`. The index 0 makes it trivial to recover seeds from domains, as the seed always corresponds to the second level domain name of the first generated domain.

## Python Reimplementation

The reference implementation enumerates the family generator’s 100 candidates offline, with the decoded APK seed as the default.

```python
#!/usr/bin/env python3
"""Enumerate the 100 Chihi lib_autorun candidates for one seed, offline."""

import argparse
import string

ALPHABET = string.digits + string.ascii_lowercase
DEFAULT_SEED = "e1944fa207"
DOMAIN_COUNT = 100


def encode_base36(value: int, width: int) -> str:
    digits = []
    while value:
        value, digit = divmod(value, len(ALPHABET))
        digits.append(ALPHABET[digit])
    return "".join(reversed(digits)).zfill(width)


def domains(seed: str):
    """Yield candidates in index order for a lowercase base-36 seed."""
    if not seed or any(char not in ALPHABET for char in seed):
        raise ValueError("seed must contain only lowercase ASCII letters and digits")
    base = int(seed, 36)
    multiplier = ord(seed[0]) + 1
    for index in range(DOMAIN_COUNT):
        offset = index * index * multiplier
        yield encode_base36(base + offset, len(seed)) + ".cc"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-s", "--seed", default=DEFAULT_SEED,
                        help="lowercase base-36 seed (default: %(default)s)")
    args = parser.parse_args()
    try:
        for domain in domains(args.seed):
            print(domain)
    except ValueError as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
```

## Characteristics

The characteristics below describe the generator in the archived library, using the seed extracted from this sample where applicable. The classification uses the Plohmann taxonomy. [A Comprehensive Measurement Study of Domain Generating Malware](https://www.usenix.org/system/files/conference/usenixsecurity16/sec16_paper_plohmann.pdf)

| Property | Value |
| --- | --- |
| Type | TID-A, time-independent deterministic arithmetic |
| Seeding | Time-independent |
| Generation scheme | Quadratic index increment added to a base-36 seed |
| Seed | Encrypted configuration value, `e1944fa207` for this APK |
| Domain change frequency | Fixed per seed, no daily rotation |
| Unique domains | 100 per seed |
| Sequence | Index order in enumeration, asynchronous probing in the archived client |
| Wait time between domains | No serial delay between candidate jobs. The archived task has a three-minute initial delay and a three-second probe timeout. |
| Top-level domains | `cc` |
| Second-level characters | ASCII digits and lowercase letters |
| Regex | `^[0-9a-z]{10}\.cc$` for this seed’s output shape. The exact seed produces a much narrower set. |
| Second-level domain length | 10 for this seed. A carry can extend other seeds by one character. |

## References

-   [Chihi: Long Live the Installer](https://synthient.com/blog/chihi-long-live-the-installer)
-   [VirusTotal Behavior for SaleStat v15](https://www.virustotal.com/gui/file/b1ef0da3fc4e5290006f3bfaa57af6f743497ac379ff432a5b3faf098d2d0055/behavior)
-   [Synthient’s archived lib_autorun build](https://github.com/synthient/public-research/blob/main/2026/11/Chihi/code-rebooter-lib_autorun.zip)
-   [H713 projector reverse-engineering notes](https://github.com/florentineprinzessinzusachsen/badbox-h713-projector)
-   [Malpedia BADBOX entry](https://malpedia.caad.fkie.fraunhofer.de/details/apk.badbox)
-   [A Comprehensive Measurement Study of Domain Generating Malware](https://www.usenix.org/system/files/conference/usenixsecurity16/sec16_paper_plohmann.pdf)

## About this post

-   [December 20, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Unpacking](#unpacking)
-   [The Domain Generation Algorithm](#the-domain-generation-algorithm)
    -   [Seeding](#seeding)
    -   [The Algorithm](#the-algorithm)
    -   [Example](#example)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.

Malpedia

For more information about the malware in this blog post see the [Malpedia entry on BADBOX](https://malpedia.caad.fkie.fraunhofer.de/details/apk.badbox).
