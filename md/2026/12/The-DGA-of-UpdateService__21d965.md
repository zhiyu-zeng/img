---
title: The DGA of UpdateService
source: https://bin.re/blog/advent-of-dgas-day-14/
source_host: bin.re
clip_date: 2026-12-23T10:30:05+08:00
trace_id: 47d3fedd-a2ba-46c0-a18f-9814b13d4b05
content_hash: c2f415cb03ea5f6fc7916e09f444492775652bafb282240756df5e814b547475
status: synced
tags:
  - 恶意样本
  - 协议分析
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: "`UpdateService`（.NET 恶意样本）的备用 DGA 以硬编码种子 `us` 加当日 UTC 零点时间戳做 SHA-1，每天生成一个 40 位十六进制标签、各配 `.com/.net/.org` 共 3 个域名。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43f75244-d011-817e-a4fb-ed1c4ab6377f
ioc:
  cves: []
  cwes: []
  hashes:
    - 668119e15c1ddb15bd2633936e37ec2592b033be
    - bb323d822f4797fc84845f12fb29bc96ee70e65b
    - c7b8f240f0a811438fa582f292183584
    - d0b812020b03561f0dd2330f9e419ac6bad3cd7d0762626bfd1248e8900f07d1
  domains:
    - administradoresdefincas.org
    - bb323d822f4797fc84845f12fb29bc96ee70e65b.com
    - bb323d822f4797fc84845f12fb29bc96ee70e65b.net
    - bb323d822f4797fc84845f12fb29bc96ee70e65b.org
    - bsmn.ru
    - familleorth.com
    - gadgets77.ru
    - hram-voin.ru
    - k35e061fe90493acc9471b2b046454bc7c32d251.com
    - k35e061fe90493acc9471b2b046454bc7c32d251.net
    - k35e061fe90493acc9471b2b046454bc7c32d251.org
    - podaroklubimoy.ru
    - pokolenie62.ru
    - xomyk.ru
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> `UpdateService`（.NET 恶意样本）的备用 DGA 以硬编码种子 `us` 加当日 UTC 零点时间戳做 SHA-1，每天生成一个 40 位十六进制标签、各配 `.com/.net/.org` 共 3 个域名。
> 
> - **样本本身：** PE32 .NET C#（CLR v2.0），367KB，自称 UpdateService v1.5.1.0、"Update Solutions, Inc."，用 Dotfuscator 评估版混淆（CJK 重命名、控制流平坦化、字符串加密），无壳无嵌入载荷。
> - **域名来源有三：** ①启动时从 `ServerURL` 用户配置读取 32 条加密 URL（首次用 Fisher–Yates 打乱后写入 `user.config`，16 台被入侵 CMS 主机各两条，路径伪装成 WordPress/Joomla/OpenCart 文件，且都以 `?url=` 结尾）；②C2 在 JSON 响应中通过 `servers` 字段整体替换并落盘，可使客户端持久迁移；③兜底的 DGA。
> - **DGA 流程：** 将 UTC 零点转成 64 位 Unix 时间戳，与字符串 `us` 写入缓冲 → SHA-1 → 40 位小写 hex；如果首位是数字，则替换为 `'a' + (时间戳各位数字之和 mod 26)`，保证首字符为字母且长度不变（不增加熵）。
> - **验证：** 2018-06-17 时间戳 1529193600、位数和 36、36 mod 26=10，`3…` 变 `k35e061fe…`；06-16 为 `bb323d82…` 无需替换。哈希输入无计数器，故每天仅一组标签。
> - **行为与特征：** TDD-H-N 型，每日更换；遍历完服务器列表失败三遍后才用 DGA，`.com→.net→.org` 顺序，失败间隔 5 秒、超时 10 秒；正则 `^[a-z][0-9a-f]{39}\.(com|net|org)$`。原文附有可指定日期与种子的 Python 复现脚本。

Advent of DGAs - Day 14

Today I’m back to 360 Netlabs DGA Github and looking at [issue 47](https://github.com/360netlab/DGA/issues/47). It has this sample:

| Field | Value |
| --- | --- |
| MD5 | `c7b8f240f0a811438fa582f292183584` |
| SHA1 | `668119e15c1ddb15bd2633936e37ec2592b033be` |
| SHA256 | `d0b812020b03561f0dd2330f9e419ac6bad3cd7d0762626bfd1248e8900f07d1` |
| File size | 369,664 bytes |
| Format | PE32 executable (GUI),.NET assembly |
| Architecture | x86 (i386) |
| Language | C#  |
| Runtime | .NET Framework, CLR v2.0.50727 |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/d0b812020b03561f0dd2330f9e419ac6bad3cd7d0762626bfd1248e8900f07d1) |

And is said to produces domains like these

-   `bb323d822f4797fc84845f12fb29bc96ee70e65b[.]com`
-   `bb323d822f4797fc84845f12fb29bc96ee70e65b[.]net`
-   `bb323d822f4797fc84845f12fb29bc96ee70e65b[.]org`
-   `k35e061fe90493acc9471b2b046454bc7c32d251[.]com`
-   `k35e061fe90493acc9471b2b046454bc7c32d251[.]net`
-   `k35e061fe90493acc9471b2b046454bc7c32d251[.]org`

The sample calls itself `UpdateService`, version 1.5.1.0, and its version resource names *“Update Solutions, Inc.”* as the company. It is protected with an evaluation build of Dotfuscator, which renames every type and method to CJK glyphs, flattens control flow into switch-based state machines and encrypts all string literals. Beyond that there is no packing: no embedded payload, no resources and no overlay.

## Source of the Domains

The malware has three sources for its domains:

1.  the hardcoded server list
2.  server lists pushed by the C2, and
3.  the domain generation algorithm

### Source 1: the hardcoded server list

The in-memory server list is filled during start-up from a user-scoped.NET application setting called `ServerURL`, defined on a class derived from `ApplicationSettingsBase`. On first run the setting is empty. The initialisation routine then builds a `StringCollection` of 32 encrypted literals, shuffles it in place with a Fisher–Yates shuffle driven by a freshly seeded `System.Random`, and assigns it to the setting. A helper that calls `SettingsBase.Save` then writes the setting to the per-user `user.config` file. As a result, every installation keeps its own random but stable order of servers and does not need to decode the list again:

```csharp
StringCollection stringCollection = new StringCollection
{
    CpuId.b("≉㡋㩍⁏桑筓祕㱗⡙╛㵝ୟաᅣཥ౧ཀྵɫ䁭\u036f\u1771孳ŵࡷ坹ᕻၽ\ue37f\uee81\uf183\ue285\ued87黎ꎋ\ue48d\ue38f붑\ue093ﾕ\uf697\ue399\uf19bﶝ얟趡풣쪥\udda7충얫삭쎯鶱쎳욵\udcb7펹\uddbb튽꾿ꗁ럃\ue9c5ꋇ막\ue3cbꋍ뿏뗑䀘ꛕ냗\uaad9\ue3dbꯝ鋟軡\ud9e3", num6),
    CpuId.b("≉㡋㩍⁏桑筓祕㱗⡙╛㵝ୟաᅣཥ౧ཀྵɫ䁭\u036f\u1771孳ŵࡷ坹ᕻၽ\ue37f\uee81\uf183\ue285\ued87黎ꎋ\ue48d\ue38f붑\ue093ﾕ\uf697\ue399\uf19bﶝ얟趡풣쪥\udda7충얫삭쎯鶱쎳욵\udcb7펹\uddbb튽꾿ꗁ럃\ue9c5ꋇ막\ue3cbꟍ뻏듑믓\uf8d5꣗닙곛\ue1dd闟郡裣\udbe5", num6),
    CpuId.b("≉㡋㩍⁏桑筓祕⽗ⵙ⭛灝\u135fᙡţ፥٧\u0e69५ᵭѯݱ\u1073ή\u1777呹ṻ᭽꽿\uf581\uf483ꮅ\ue187\ue489\uef8b\ue28d\ue58f\uf691\uf193\ue595랗\uf099\uef9b놝풟쮡쪣\udfa5얧즩즫膭삯\udeb1솳통톷풹쾻醽뎿닁ꇃ\uaac5\ua4c7꧉\ua4cbꯍ돏맑뇓ꓕ\uf7d7맙꿛귝쿟軡诣臥웧髩蓫黭쿯蟱蛳髵엷", num6),
    <snipped>
};
eval_嬆.eval_嚴(stringCollection, eval_姊.eval_嚴);
Config.Default.ServerURL = stringCollection;
```

The decoded list contains two URLs for each of 16 hosts:

| Host | Example URL path |
| --- | --- |
| `dryckguiden[.]se` | `/wp-includes/js/tinymce/plugins/wpdialogs/js/log.php?url=` |
| `www.steundestudio[.]be` | `/wp-includes/js/tinymce/plugins/spellchecker/css/log.php?url=` |
| `hram-voin[.]ru` | `/wp-log.php?url=` |
| `pokolenie62[.]ru` | `/wp-content/plugins/revslider/admin/assets/images/sources/info.php?url=` |
| `administradoresdefincas[.]org` | `/wp-includes/class-wp-log.php?url=` |
| `mebel-proxy[.]com[.]ua` | `/wp-admin/wp-log.php?url=` |
| `gadgets77[.]ru` | `/index.php?route=product/category&path=8&url=` |
| `www.dorothea-seeber[.]de` | `/wp-includes/pomo/info.php?url=` |
| `babybwell[.]co[.]uk` | `/wp-includes/log.php?url=` |
| `podaroklubimoy[.]ru` | `/admin/servis/sale/info.php?url=` |
| `copter66[.]hu` | `/plugins/system/logout/info.php?url=` |
| `xomyk[.]ru` | `/libraries/cms/schema/changeitem/log.php?url=` |
| `bsmn[.]ru` | `/system/logs/log.php?url=` |
| `uamix[.]com[.]ua` | `/sass/ie/log.php?url=` |
| `familleorth[.]com` | `/info?url=` |
| `86.110.118[.]135` | `/system/log.php?url=` |

Every URL ends in `url=`, and the request loop appends the path to it. The actual endpoint is therefore a script on the listed host that receives `/update/check` or `/update/getbundles` as a query parameter. The path names imitate WordPress core files, a vulnerable slider plugin, OpenCart routes and Joomla libraries. My assessment is that most of these are small relay scripts planted on compromised CMS installations rather than attacker-registered domains.

### Source 2: server lists pushed by the C2

The check-in response is JSON. Its handler looks for, among other keys, `interval`, `mod` (module descriptions), `update` and `servers`. When `servers` is present, its array replaces the in-memory list. The handler then clears the `ServerURL` setting and writes the current list back. The 32 hardcoded URLs are therefore only the bootstrap list: an operator who reaches the client once can move it to completely different infrastructure, and the change survives restarts. Domains obtained this way cannot be recovered from the binary. This explains why the 360netlab sandbox run saw a mix of ordinary domains over several months, not only the hosts in this sample.

### Source 3: the domain generation algorithm

The fallback DGA sits in the same class as the request loop. A wrapper calls it with the current UTC date (`DateTime.UtcNow.Date`) and caches the result until the date changes. The generator works as follows:

1.  It converts the date, which is always midnight, to seconds since the Unix epoch as a signed 64-bit integer.
2.  It writes the string `us` into a ten-byte buffer with a `BinaryWriter`. The eight little-endian bytes of the timestamp follow.
3.  It hashes the buffer with `SHA1CryptoServiceProvider` and formats the digest as 40 lowercase hex characters.
4.  If the first character is a digit, it replaces it with the letter `'a' + (s mod 26)`, where `s` is the sum of the decimal digits of the timestamp. Labels that start with `a` – `f` are left alone.
5.  It builds three URLs, `http://<label>.com/index.php?url=`, then `.net` and `.org`, from a TLD list decoded in the class constructor. The request loop appends the path as for the other servers.

The following snippet shows the DGA’s hash input: the seed characters `u` and `s`, followed by the eight bytes of the midnight timestamp:

```csharp
BinaryWriter binaryWriter = new BinaryWriter(memoryStream);
try
{
    binaryWriter.Write('u');
    binaryWriter.Write('s');
    binaryWriter.Write(BitConverter.GetBytes(timestamp));
    ...
}
```

The fourth step is the only unusual part. With a plain hex digest, roughly five labels in eight would start with a digit. The extra step guarantees an alphabetic first character, presumably to avoid hostnames that some software rejects or that look like numbers, and it does so without changing the label’s length. Because the replacement letter depends only on the date, it gives the generator no extra entropy. 17 June 2018 shows the effect: the timestamp is 1529193600, its digits sum to 36, 36 mod 26 is 10, and the leading `3` of the digest becomes `k`. A generated label therefore starts with any letter `a` – `z`, but its remaining 39 characters are always hex. That combination makes the domains easy to recognise.

This snippet below shows replacing a leading digit:

```csharp
stringBuilder[0] = (char)(97L + timestamp_digit_sum % 26L);
```

There is no counter in the hash input, so the generator produces exactly one second level domain per day and three domains in total.

## Python Reimplementation of the DGA

The script below generates the domains for a given UTC date. It uses the sample’s seed `us` by default and prints the three domains the sample would try that day.

```python
#!/usr/bin/env python3
import argparse
import hashlib
import struct
from datetime import date, datetime, timezone

TLDS = ["com", "net", "org"]


def label_for(day, seed):
    timestamp = (day - date(1970, 1, 1)).days * 86400
    data = seed.encode("utf-8") + struct.pack("<q", timestamp)
    label = hashlib.sha1(data).hexdigest()
    if "0" <= label[0] <= "9":
        digit_sum, rest = 0, timestamp
        while rest > 0:
            digit_sum += rest % 10
            rest //= 10
        label = chr(ord("a") + digit_sum % 26) + label[1:]
    return label


def generate(day, seed):
    label = label_for(day, seed)
    return [f"{label}.{tld}" for tld in TLDS]


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("-d", "--date", help="UTC date YYYY-MM-DD (default: today, UTC)")
    parser.add_argument("-s", "--seed", default="us", help="seed characters (default: us)")
    args = parser.parse_args()
    if args.date:
        day = datetime.strptime(args.date, "%Y-%m-%d").date()
    else:
        day = datetime.now(timezone.utc).date()
    for domain in generate(day, args.seed):
        print(domain)


if __name__ == "__main__":
    main()
```

Running `python3 dga.py -d 2018-06-17` prints `k35e061fe90493acc9471b2b046454bc7c32d251.com`, followed by the same label under `.net` and `.org`. The SHA-1 of `us` plus the timestamp 1529193600 begins with `35e061fe…`. The leading `3` is a digit, so it is replaced by `k` as described above. Running the script with `-d 2018-06-16` gives the `bb323d82…` label, which already starts with a hex letter and therefore stays unchanged.

## Characteristics

| property | value |
| --- | --- |
| type | TDD-H-N |
| seeding | time-dependent (UTC date) |
| generation scheme | hashing (SHA-1 of seed and timestamp, hex digest) |
| seed | hardcoded `us`, combined with the Unix timestamp of UTC midnight |
| domain change frequency | every day |
| unique domains (per day) | 3 (one label, three TLDs) |
| sequence | sequential: `.com`, `.net`, `.org`; used only after three failed passes over the stored server list |
| wait time between domains | 5 seconds after each failed attempt, 10-second request timeout |
| top level domains | `.com`, `.net`, `.org` |
| second level characters | first character `a` – `z` (hex letter, or a substituted letter if the digest starts with a digit); remaining 39 characters lowercase hex |
| regex | `^[a-z][0-9a-f]{39}\.(com\|net\|org)$` |
| second level domain length | 40  |

## References

-   [360netlab DGA issue #47: “From PDNS: A fix length of 40, hexadecimal notation, tlds:\[com, net, org\]”](https://github.com/360netlab/DGA/issues/47)
-   [360netlab DGA repository: suspicious DGA from PDNS and sandbox](https://github.com/360netlab/DGA)
-   [VirusTotal: d0b81202…00f07d1](https://www.virustotal.com/gui/file/d0b812020b03561f0dd2330f9e419ac6bad3cd7d0762626bfd1248e8900f07d1)

## About this post

-   [December 14, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Source of the Domains](#source-of-the-domains)
    -   [Source 1: the hardcoded server list](#ZgotmplZ)
    -   [Source 2: server lists pushed by the C2](#ZgotmplZ)
    -   [Source 3: the domain generation algorithm](#ZgotmplZ)
-   [Python Reimplementation of the DGA](#python-reimplementation-of-the-dga)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
