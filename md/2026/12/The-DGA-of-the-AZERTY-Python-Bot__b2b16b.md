---
title: The DGA of the AZERTY Python Bot
source: https://bin.re/blog/advent-of-dgas-day-18/
source_host: bin.re
clip_date: 2026-12-23T10:31:53+08:00
trace_id: aa5fa478-852f-4966-84db-58a7178396ed
content_hash: 5d32ff644de1f6241d68f46fd0089ad20aecbd26caaa8a8d65703f7ebdabf0ed
status: synced
tags:
  - 恶意样本
  - 协议分析
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: 该 DGA 使用硬编码的 35 字符 AZERTY+数字种子，按位置逐字符替换，固定生成 1191 个 .com 域名，结果与时间和主机无关。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43f75244-d011-8146-8ad5-de41141609fc
ioc:
  cves: []
  cwes: []
  hashes:
    - 0754e2ce009761c916090820d064a0fdc5a3f12760eb7a4c10149c31bbdcc3a4
    - a447cc2c0afc61243c0136168b1768be3159df34
    - b9de8513ff936a2773f161018f286b1d
  domains:
    - 1zertyuiopqsdfghjklmwxcvbn123456789.com
    - 2zertyuiopqsdfghjklmwxcvbn123456789.com
    - 3zertyuiopqsdfghjklmwxcvbn123456789.com
    - 4zertyuiopqsdfghjklmwxcvbn123456789.com
    - 5zertyuiopqsdfghjklmwxcvbn123456789.com
    - 6zertyuiopqsdfghjklmwxcvbn123456789.com
    - 7zertyuiopqsdfghjklmwxcvbn123456789.com
    - 8zertyuiopqsdfghjklmwxcvbn123456789.com
    - 9zertyuiopqsdfghjklmwxcvbn123456789.com
    - a1ertyuiopqsdfghjklmwxcvbn123456789.com
    - a2ertyuiopqsdfghjklmwxcvbn123456789.com
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 该 DGA 使用硬编码的 35 字符 AZERTY+数字种子，按位置逐字符替换，固定生成 1191 个 .com 域名，结果与时间和主机无关。
> 
> - **样本与解包：** 18.7MB 的 PyInstaller 封装 PE32 程序，运行时为 CPython 3.10；归档条目 `bot` 指向一个 4735 字节的 zlib 流，解压后得到 7410 字节的 marshal 对象，保留了源文件名 `bot.py`。
> - **生成逻辑：** `doms` 以种子 `azertyuiopqsdfghjklmwxcvbn123456789` 开头，外层遍历每个位置、内层把该位置替换成种子中的任意其他字符，因此每次运行得到的顺序完全一致。
> - **数量与形态：** 共 1+35×34=1191 个候选；二级域长为 35 个字符，字符集为小写字母和数字 1–9，后缀 `.com`，匹配正则 `^[a-z1-9]{35}\.com\.?$`。
> - **选服验证：** 网络错误或 HTTP 状态不是 200 时继续遍历；收到 200 后将响应体按 Base64 解码作为签名，用脚本内嵌证书的 RSA 公钥按 PKCS#1 v1.5 与 SHA-256 验证挑战，验证异常即触发自毁。
> - **后续动作：** 验证通过后 POST `/rapport` 并向 `/fall_back` 请求，取出 `url` 字段，反转义斜杠后拼入 PowerShell 脚本下载并执行文本；GET 禁用 TLS 校验、每轮间隔 15 分钟。

Advent of DGAs - Day 18

Today I’m investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `b9de8513ff936a2773f161018f286b1d` |
| SHA1 | `a447cc2c0afc61243c0136168b1768be3159df34` |
| SHA256 | `0754e2ce009761c916090820d064a0fdc5a3f12760eb7a4c10149c31bbdcc3a4` |
| File size | 18,768,299 bytes |
| Format | Windows PE32, PyInstaller |
| Architecture | x86, 32-bit |
| Language | Python application with a native bootloader |
| Runtime | CPython 3.10 |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/0754e2ce009761c916090820d064a0fdc5a3f12760eb7a4c10149c31bbdcc3a4) |

It produces domains like these

-   `1zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `2zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `3zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `4zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `5zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `6zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `7zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `8zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `9zertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `a1ertyuiopqsdfghjklmwxcvbn123456789[.]com`
-   `a2ertyuiopqsdfghjklmwxcvbn123456789[.]com`

I could not find a malware family so I use *“AZERTY Python Bot”* as a descriptive name.

## Unpacking

The common substring beginning with `ertyuiop` is long enough to make a useful search term. Searching for the shared sequence of letters and digits in the Windows executable yields no match in ASCII or UTF-16LE. The first useful clue comes from a PyInstaller error message about extracting a script. Its cross-reference leads to the bootloader loop that walks the archive directory, selects script entries and reads the Python code objects they contain.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1bd7201fad61d850.png) ![The PyInstaller bootloader selects script entries for extraction and unmarshalling.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1bd7201fad61d850.png)

The PyInstaller archive starts just beyond the last PE section. A short record at the end of the file identifies the Python runtime and gives the location of the archive directory. Among the files is `bot`, which points to a 4735-byte zlib stream.

Decompressing that stream yields a 7410-byte object in Python’s marshal format. Its metadata preserves the source filename `bot.py`, the function names and the source line numbers.

## Domain Generation Algorithm

### The Algorithm

In `main_logic`, the bot takes a label from `doms`, appends `[.]com` and passes the resulting hostname to `requests.get` as part of the URL for `/verify`. The nearby call to `random.randint` supplies the four digits in the `AUTH` challenge. The hostname is already complete by then.

The code that builds `doms` starts with a 35-character string (named `base` in Python):

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/422dbe8c9005d7aa.png) ![The seed mmediately precedes the code object for the list comprehension.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/422dbe8c9005d7aa.png)

The inner loop from `main_logic.<locals>.<listcomp>` on line 93 of `bot.py`, disassembled from the recovered CPython 3.10 bytecode shows the DGA:

```text
LOAD_FAST          2 (c)
LOAD_DEREF         0 (base)
LOAD_FAST          1 (i)
BINARY_SUBSCR
COMPARE_OP         3 (!=)
POP_JUMP_IF_FALSE  6        # Skip this c if it equals base[i]
LOAD_DEREF         0 (base)
LOAD_CONST         0 (None)
LOAD_FAST          1 (i)
BUILD_SLICE        2
BINARY_SUBSCR               # base[:i]
LOAD_FAST          2 (c)
BINARY_ADD                  # base[:i] + c
LOAD_DEREF         0 (base)
LOAD_FAST          1 (i)
LOAD_CONST         1 (1)
BINARY_ADD
LOAD_CONST         0 (None)
BUILD_SLICE        2
BINARY_SUBSCR               # base[i+1:]
BINARY_ADD                  # base[:i] + c + base[i+1:]
LIST_APPEND        3
```

In pseude-code this becomes:

```text
base ← "azertyuiopqsdfghjklmwxcvbn123456789"
doms ← [base]

for i from 0 through length(base) − 1:
    for c in base:
        if c = base[i]:
            continue
        label ← base[:i] + c + base[i+1:]
        append label to doms

for label in doms:
    yield label + ".com"
```

The DGA just generates permutations of the `base` string. In total there are 1 + 35*34 = 1191 candidate domains: Each of the 35 positions accepts 34 other characters, and the unchanged seed appears once.

The DGA is time-independent an each run generates the same domains in the same order.

### How the Bot Selects a Server

The bot moves to the next candidate domain after a network error or an HTTP status other than 200. A 200 response triggers a second check. The bot decodes the response body as a Base64 signature and verifies it against the exact challenge it sent. It takes the RSA public key from a certificate embedded in the script and checks the signature using PKCS#1 v1.5 and SHA-256.

The GET disables TLS certificate verification. The application itself checks whether the server can sign the challenge. If signature verification raises an exception, the script calls its self-destruction routine. A server that returns an ordinary HTML page with status 200 can therefore send the bot down a different path from a server that times out.

A valid signature ends the search. The bot sends a report to `/rapport` and requests a download location from `/fall_back` on the same host. The response to that second POST can supply a new hostname in a field called `url`. The bot extracts a quoted URL, unescapes its slashes and inserts it into a PowerShell script that downloads and evaluates text.

After a normal pass, the outer loop sleeps for 15 minutes. A successful signature cuts the search short, and cached answers can reduce the number of DNS queries.

## Python Reimplementation

Run `python3 dga.py` to print one complete pass in the sample’s order.

```python
#!/usr/bin/env python3
"""Print one pass of the domain candidates from the embedded bot."""

import argparse

DEFAULT_SEED = "azertyuiopqsdfghjklmwxcvbn123456789"


def domains(seed: str):
    """Yield the original label, then each one-character substitution."""
    yield seed + ".com"
    for index, original in enumerate(seed):
        for replacement in seed:
            if replacement != original:
                yield seed[:index] + replacement + seed[index + 1:] + ".com"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-s", "--seed", default=DEFAULT_SEED,
                        help="base label and replacement alphabet")
    args = parser.parse_args()
    for domain in domains(args.seed):
        print(domain)


if __name__ == "__main__":
    main()
```

## Characteristics

These properties apply to the embedded seed. The regular expression filters by shape. Testing membership in the generated set requires one more comparison.

| Property | Value |
| --- | --- |
| Type | Deterministic single-character substitution |
| Seeding | Independent of time and host |
| Generation scheme | Original label followed by every single-character substitution |
| Seed | Hardcoded AZERTY sequence followed by digits 1–9 |
| Domain change frequency | Fixed across days |
| Unique domains | 1,191 per pass and across repeated passes |
| Sequence | Position first, then seed order |
| Wait time between domains | No deliberate delay between attempts. Each GET uses a two-second timeout setting. |
| Top-level domains | `[.]com` |
| Second-level characters | Lowercase Latin letters and digits 1–9 |
| Regex | `^[a-z1-9]{35}\.com\.?$` after lowercasing |
| Second-level domain length | 35 characters |

## References

-   [VirusTotal record for the submitted file](https://www.virustotal.com/gui/file/0754e2ce009761c916090820d064a0fdc5a3f12760eb7a4c10149c31bbdcc3a4)

## About this post

-   [December 18, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Unpacking](#unpacking)
-   [Domain Generation Algorithm](#domain-generation-algorithm)
    -   [The Algorithm](#the-algorithm)
    -   [How the Bot Selects a Server](#how-the-bot-selects-a-server)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
