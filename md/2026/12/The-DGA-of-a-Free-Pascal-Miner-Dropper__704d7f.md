---
title: The DGA of a Free Pascal Miner Dropper
source: https://bin.re/blog/advent-of-dgas-day-17/
source_host: bin.re
clip_date: 2026-12-23T10:31:24+08:00
trace_id: 1761fb79-2fd3-4029-adb9-a02ee1a2c009
content_hash: 9ea0020e5bf92b285af94d5379771c368488cc799589cb4cfd66b929674b0425
status: synced
tags:
  - 恶意样本
  - DGA
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: 这些类似 DGA 的随机域名并非 C2，而是 Free Pascal 挖矿木马的沙箱检测探针；它真正的控制信息放在两个硬编码的 Pastebin 死信箱中。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43f75244-d011-8134-ad86-cfdc2e7e2f5c
ioc:
  cves: []
  cwes: []
  hashes:
    - 16ada4b2b191dd9d56ba40bb7ca6deaf
    - 9326581977d70f3a304d4e2fb9b0e1d5bf91bc2a4be889d75dfda7dafda58112
    - a5bd1745466fde08569c9fd6e05b174cefae5a22
  domains:
    - pastebin.com
    - www.4mnkkh40od.com
    - www.ay7axmek36.com
    - www.df7er1tsxx.com
    - www.eqooo82qig.com
    - www.fkl5qylnqv.com
    - www.gzy0pyotml.com
    - www.ixg3slas2b.com
    - www.lucndh3sao.com
    - www.nsh9sqsko3.com
    - www.oeqbtvdcyn.com
    - www.snb4zpkpiv.com
    - www.tysmuhxxgf.com
    - www.vruc4h0jaz.com
    - www.w0q7kjipus.com
    - www.xmkbvlexau.com
    - www.ymbdxusi4o.com
    - www.zt0fxqtzm1.com
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 这些类似 DGA 的随机域名并非 C2，而是 Free Pascal 挖矿木马的沙箱检测探针；它真正的控制信息放在两个硬编码的 Pastebin 死信箱中。
> 
> - **样本与解包：** PE32 Free Pascal 程序，`.text`/`.rdata` 在磁盘上被单 dword 常量 XOR 加密，入口点位于密文内，由 TLS 回调在入口前解密；该密钥也是密文段中出现频率最高的 dword，可据此快速还原。
> - **二级载荷：** 解密后的 `.rdata` 中有一个 333,312 字节 AnsiString 和一个 300 字符密钥，两者逐字节循环 XOR 还原出 Stage 2 挖矿 dropper。
> - **DGA 用途：** `check_fake_dns_wildcard` 最多做 5 次解析，只有 5 次都成功且返回同一 IP 才判定为假 DNS 通配符沙箱；真实网络首次 NXDOMAIN 即通过。域名形如 `www.<10位字母数字>.com`，字符表 62 个混合大小写字符。
> - **随机源与种子：** Free Pascal `Random` 即 MT19937，种子来自 `GetTickCount`（开机毫秒数），无硬编码种子；在 0–1 亿毫秒范围内穷举，唯一命中 3,972,515（约开机 66 分钟）。
> - **真实基础设施：** 以 Firefox 59 UA 访问 `www.google.com` 检测连通性；`pastebin.com/raw/AqndxJKK` 提供版本号、`ruby.zip`/`chrome.zip`/`xminer.zip` 下载链接及大小，版本不等于 12 则用 `corepack.zip` 自更新；`pastebin.com/raw/BxD0N8dx` 首行为 `enabled` 时启动 `ProgramData\miners\` 下的 cpu64/amd64/nvidia/cpu32/amd32，否则结束进程。

Advent of DGAs - Day 17

Today I’m investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `16ada4b2b191dd9d56ba40bb7ca6deaf` |
| SHA1 | `a5bd1745466fde08569c9fd6e05b174cefae5a22` |
| SHA256 | `9326581977d70f3a304d4e2fb9b0e1d5bf91bc2a4be889d75dfda7dafda58112` |
| File size | 688,129 bytes |
| Format | PE32 executable (GUI) with overlay |
| Architecture | x86 |
| Language | Object Pascal |
| Runtime | Free Pascal 3.0.4 RTL, statically linked |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/9326581977d70f3a304d4e2fb9b0e1d5bf91bc2a4be889d75dfda7dafda58112) |

It produces domains like these

-   `www[.]snb4zpkpiv[.]com`
-   `www[.]4mnkkh40od[.]com`
-   `www[.]xmkbvlexau[.]com`
-   `www[.]fkl5qylnqv[.]com`
-   `www[.]vruc4h0jaz[.]com`
-   `www[.]ymbdxusi4o[.]com`
-   `www[.]tysmuhxxgf[.]com`
-   `www[.]oeqbtvdcyn[.]com`
-   `www[.]df7er1tsxx[.]com`
-   `www[.]lucndh3sao[.]com`
-   `www[.]w0q7kjipus[.]com`
-   `www[.]eqooo82qig[.]com`
-   `www[.]nsh9sqsko3[.]com`
-   `www[.]ixg3slas2b[.]com`
-   `www[.]zt0fxqtzm1[.]com`
-   `www[.]ay7axmek36[.]com`
-   `www[.]gzy0pyotml[.]com`

These names look like the output of a classic DGA: ten random alphanumerics under `.com`, a new one every few seconds, none of them registered. However, they are not C2 domains, but come from an anti-analysis check in a Free Pascal cryptocurrency-miner dropper. The infrastructure the dropper actually depends on lives elsewhere. Two Pastebin pastes, hardcoded as raw URLs, act as a dead drop. One holds a configuration with download links for the miner packages and an update; the other is an on/off switch for the miners. The download hosts themselves never appear in the binary.

I found no name for the malware family. The only hit is incidental: Unit 42’s 2020 report on njRAT spreading through Pastebin lists `pastebin[.]com/raw/AqndxJKK`, one of the two paste IDs used here, among the *inactive* URLs of that campaign ([Unit 42](https://unit42.paloaltonetworks.com/njrat-pastebin-command-and-control/)). Nothing in the code resembles njRAT, which is a.NET RAT, so the overlap shows at most that the same paste ID was used by the same actor or recycled. VirusTotal labels were not available for this analysis. The family remains unconfirmed; the most precise description I can give is an unnamed Free Pascal miner dropper packed with a Free Pascal TLS crypter.

## Unpacking

The sample is a Free Pascal program whose code and read-only data are encrypted on disk. The entry point itself lies inside the encrypted range, so the program cannot start without help. That help comes from a TLS callback, which Windows runs before the entry point. The callback is a short stub of plaintext code, padded with junk arithmetic, that XORs every 32-bit word of `.text` and `.rdata` with a single constant:

```c
_DWORD *__stdcall tls_decrypt_text_rdata(int a1, int a2, int a3)
{
  xor_dword_range(result: dword_401000, a2: -232469615, a3: sub_414C00);
  return xor_dword_range(result: dword_417000, a2: -232469615, a3: dword_46B6EC);
}

_DWORD *__usercall xor_dword_range@<eax>(_DWORD *result@<eax>, int a2@<ebx>, _DWORD *a3@<edi>)
{
  do
    *result++ ^= a2;
  while ( result != a3 );
  return result;
}
```

Because the key is a full dword and the sections contain many all-zero dwords, the key is also the most frequent dword in the encrypted sections, which is a quick way to recover it without disassembling the stub.

The result, which I call stage 1, is the same file with both sections decrypted in place. It is a small loader. Its decrypted `.rdata` holds a Free Pascal AnsiString of 333,312 bytes, followed almost immediately by a 300-character random string. The loader passes both to a routine that XORs the first with the second, byte by byte and repeating the key.

The output is a complete PE file, Stage 2, the miner dropper.

The illustration below shows the chain to scale. The top bar is the original file with its two encrypted sections, the plaintext TLS stub between them and the overlay at the end. The vertical grey areas mark the in-place decryption into stage 1, where the embedded payload and its key become visible inside `.rdata`. The payload region maps onto stage 2 below, which is drawn with its own sections and the two locations that matter for the rest of this post: the alphabet of the probe names and the Pastebin URLs.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/de4b8305b8baa08e.png) ![Unpacking chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/de4b8305b8baa08e.png)

## The Domain Generation Algorithm

### What it is used for

The final payload imports `gethostbyname` once. Its only caller is a small helper that resolves a name and returns the first IPv4 address as a string, or an empty string on failure. That helper in turn has a single caller, a function I renamed `check_fake_dns_wildcard`. It runs a loop of at most five iterations. Each iteration builds a name, resolves it and stores the answer. If a lookup fails, the function returns false at once. Only when all five lookups succeed does it compare the addresses, and it returns true only if all five are identical.

```c
bool __cdecl check_fake_dns_wildcard()
{
  bool wildcardDetected; // bl
  void *jumpBuffer; // eax
  unsigned int probeNumber; // esi
  unsigned int compareIndex; // esi
  int exceptionCode; // [esp-4h] [ebp-54h]
  char *probeDomain; // [esp+8h] [ebp-48h] BYREF
  char *resolvedIPv4; // [esp+Ch] [ebp-44h] BYREF
  _BYTE savedRegisters[24]; // [esp+14h] [ebp-3Ch] BYREF
  _BYTE exceptionFrame[12]; // [esp+2Ch] [ebp-24h] BYREF
  char *firstIPv4; // [esp+38h] [ebp-18h] BYREF
  char *probeIPs[5]; // [esp+3Ch] [ebp-14h] BYREF

  fpc_initialize_managed(value: probeIPs, typeinfo: &ipv4_array_typeinfo);
  firstIPv4 = nullptr;
  probeDomain = nullptr;
  resolvedIPv4 = nullptr;
  jumpBuffer = fpc_push_exception_frame(kind: 1, env: savedRegisters, frame: exceptionFrame);
  exceptionCode = fpc_setjmp(env: jumpBuffer);
  if ( exceptionCode == 0 )
  {
    wildcardDetected = true;
    probeNumber = 0;
    do
    {
      ++probeNumber;
      build_www_random_com(length: 0xAu, domain: &probeDomain);
      resolve_first_ipv4(domain: probeDomain, ipv4: &resolvedIPv4);
      fpc_ansistr_assign(dest: &probeIPs[probeNumber - 1], src: resolvedIPv4);
      if ( probeIPs[probeNumber - 1] == nullptr )
      {
        wildcardDetected = false;
        goto LABEL_10;
      }
    }
    while ( probeNumber < 5 );
    fpc_ansistr_assign(dest: &firstIPv4, src: probeIPs[0]);
    compareIndex = 1;
    while ( fpc_ansistr_compare(lhs: firstIPv4, rhs: probeIPs[compareIndex++]) == 0 )
    {
      if ( compareIndex >= 5 )
        goto LABEL_10;
    }
    wildcardDetected = false;
  }
LABEL_10:
  fpc_pop_exception_frame();
  FPC_ANSISTR_DECR_REF(value: &probeDomain);
  FPC_ANSISTR_DECR_REF(value: &resolvedIPv4);
  fpc_finalize_managed(value: probeIPs, typeinfo: &ipv4_array_typeinfo);
  FPC_ANSISTR_DECR_REF(value: &firstIPv4);
  if ( exceptionCode != 0 )
    fpc_reraise();
  return wildcardDetected;
}
```

The logic only makes sense as a sandbox test. On a real network, a random name under `.com` gets NXDOMAIN, the first lookup fails and the check passes after a single query. In a sandbox that answers every query with the address of its own fake server, all five lookups succeed and all five return the same address. The program never connects to the names, and it does not care what they resolve to, only whether the answers look like a catch-all resolver.

### How the algorithm works

The name builder concatenates `www.`, a ten-character random string, and `.com`:

```c
void __usercall build_www_random_com(unsigned int length@<eax>, char **domain@<edx>)
{
  void *v3; // eax
  int v4; // [esp-4h] [ebp-44h]
  char *value[5]; // [esp+8h] [ebp-38h] BYREF
  _BYTE env[24]; // [esp+1Ch] [ebp-24h] BYREF
  _BYTE frame[12]; // [esp+34h] [ebp-Ch] BYREF

  value[0] = nullptr;
  v3 = fpc_push_exception_frame(kind: 1, env, frame);
  v4 = fpc_setjmp(env: v3);
  if ( v4 == 0 )
  {
    value[1] = "www.";
    random_alnum_string(requestedLength: length, outString: value);
    value[2] = value[0];
    value[3] = ".com";
    fpc_ansistr_concat_multi(a1: 0);
  }
  fpc_pop_exception_frame();
  FPC_ANSISTR_DECR_REF(value);
  if ( v4 != 0 )
    fpc_reraise();
}
```

The random string comes from a helper that I renamed `random_alnum_string`. For each character it calls the Free Pascal runtime function `Random(62)`, adds one and indexes a 62-character Pascal short string `alnumAlphabetPascal`, whose first byte holds the length:

```c
void __usercall random_alnum_string(unsigned int requestedLength@<eax>, char **outString@<edx>)
{
  void *jumpBuffer; // eax
  unsigned int targetLength; // esi
  unsigned int charsGenerated; // ebx
  char alphabetIndex; // al
  int exceptionCode; // [esp-4h] [ebp-3Ch]
  char *charString; // [esp+Ch] [ebp-2Ch] BYREF
  _BYTE savedRegisters[24]; // [esp+14h] [ebp-24h] BYREF
  _BYTE exceptionFrame[12]; // [esp+2Ch] [ebp-Ch] BYREF

  charString = nullptr;
  jumpBuffer = fpc_push_exception_frame(kind: 1, env: savedRegisters, frame: exceptionFrame);
  exceptionCode = fpc_setjmp(env: jumpBuffer);
  if ( exceptionCode == 0 )
  {
    fpc_ansistr_assign(dest: outString, src: nullptr);
    targetLength = requestedLength;
    if ( requestedLength != 0 )
    {
      charsGenerated = 0;
      do
      {
        ++charsGenerated;
        alphabetIndex = fpc_Random_n(upperBound: 62);
        fpc_char_to_ansistr(ch: alnumAlphabetPascal[(alphabetIndex + 1)], codePage: 0, outChar: &charString);
        fpc_ansistr_concat(dest: outString, prefix: *outString, suffix: charString, codePage: 0);
      }
      while ( targetLength > charsGenerated );
    }
  }
  fpc_pop_exception_frame();
  FPC_ANSISTR_DECR_REF(value: &charString);
  if ( exceptionCode != 0 )
    fpc_reraise();
}
```

The alphabet is a scrambled mix of upper case, lower case and digits:

```
iHRYg79zJXaGw1CF5K0d3vZobhAlx6StUBnjOIMpe2yVuPr4sL8DqmQTkEcWNf
```

Because the alphabet contains upper-case letters, the program passes mixed-case names such as `www.SnB4zpKpIv.com` to the resolver. DNS is case-insensitive, and the list at the top shows the names in lower case as they were logged.

### The RNG and its seed

The random number generator is Free Pascal’s `Random` which uses MT19937. The seed is set by `Randomize`, which on Windows simply stores the result of `GetTickCount`, the number of milliseconds since boot. There is no date, no counter and no hardcoded seed.

### Recovering the seed from the observed names

Since the seed is a 32-bit tick count, it can be searched. For each candidate value I seeded MT19937, generated the first 260 ten-character strings and counted how many of the seventeen observed names appear among them. Across all tick counts from zero to 100 million milliseconds, roughly 28 hours of uptime, exactly one seed reproduced all of the names from the introduction: `3'972'515` or about 66 minutes after boot.

### The domains the dropper does use

The hostnames that matter are hardcoded in plain text in the final payload. The main loop checks for connectivity by fetching `www.google.com` with a fixed Firefox 59 User-Agent. It then downloads two raw Pastebin pastes.

-   The first, `pastebin[.]com/raw/AqndxJKK`, is a line-based configuration that must end with the line `end`. The first line is a version number, which triggers a self-update through a file called `corepack.zip` if it differs from 12. The following lines are download URLs for `ruby.zip`, `chrome.zip` and `xminer.zip`, each followed by a number that is parsed as a 64-bit integer and most likely holds the expected file size; any remaining lines go into a list.
-   The second paste, `pastebin[.]com/raw/BxD0N8dx`, controls the miners: if its first line reads `enabled`, the dropper starts executables named `cpu64.exe`, `amd64.exe`, `nvidia.exe`, `cpu32.exe` and `amd32.exe` from `ProgramData\miners\` with arguments taken from the paste; otherwise it kills them:

In summary, the sample has three distinct sources of hostnames: random DGA names generated at runtime for sandbox detection, which are the domains listed at the top; two hardcoded hostnames, `www.google.com` for connectivity and `pastebin.com` for the dead drop; and an unknown set of download and pool hosts that is delivered through the pastes.

## Python Reimplementation

```python
import argparse

ALPHABET = "iHRYg79zJXaGw1CF5K0d3vZobhAlx6StUBnjOIMpe2yVuPr4sL8DqmQTkEcWNf"
MASK = 0xFFFFFFFF


class FpcRandom:
    """Free Pascal RTL Random (MT19937, genrand_MT19937 / sgenrand_MT19937)."""

    N, M = 624, 397

    def __init__(self, randseed: int):
        mt = [randseed & MASK]
        for i in range(1, self.N):
            mt.append((1812433253 * (mt[i - 1] ^ (mt[i - 1] >> 30)) + i) & MASK)
        self.mt = mt
        self.mti = self.N

    def genrand(self) -> int:
        mt = self.mt
        if self.mti >= self.N:
            for k in range(self.N):
                y = (mt[k] & 0x80000000) | (mt[(k + 1) % self.N] & 0x7FFFFFFF)
                mt[k] = mt[(k + self.M) % self.N] ^ (y >> 1) ^ (0x9908B0DF if y & 1 else 0)
            self.mti = 0
        y = mt[self.mti]
        self.mti += 1
        y ^= y >> 11
        y ^= (y << 7) & 0x9D2C5680
        y ^= (y << 15) & 0xEFC60000
        y ^= y >> 18
        return y

    def random(self, l: int) -> int:
        # Random(l: longint): high dword of the 64-bit product genrand * l
        return (self.genrand() * l) >> 32


def random_alnum_string(rng: FpcRandom, length: int = 10) -> str:
    return "".join(ALPHABET[rng.random(62)] for _ in range(length))


def probe_names(seed: int, passes: int, variant: str):
    rng = FpcRandom(seed)
    for _ in range(passes):
        lookups = 1 if variant == "nxdomain" else 5
        for _ in range(lookups):
            yield "www." + random_alnum_string(rng) + ".com"
        if variant == "nxdomain":
            random_alnum_string(rng)  # name of the random-mutex check


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("-s", "--seed", type=int, default=3972515,
                        help="RandSeed = GetTickCount at start-up (default 3972515, "
                             "recovered from the supplied probe names; the sample has no fixed seed)")
    parser.add_argument("-n", "--passes", type=int, default=128,
                        help="anti-analysis passes to replay; one pass every 3 s (default 128)")
    parser.add_argument("-v", "--version", choices=["nxdomain", "wildcard"], default="nxdomain",
                        help="DNS behaviour: nxdomain = normal resolver (1 probe per pass, default), "
                             "wildcard = fake DNS answering everything (5 probes per pass)")
    parser.add_argument("-l", "--lowercase", action="store_true",
                        help="print names in lowercase as DNS logs usually show them")
    args = parser.parse_args()
    for name in probe_names(args.seed & MASK, args.passes, args.version):
        print(name.lower() if args.lowercase else name)


if __name__ == "__main__":
    main()
```

## Characteristics

| property | value |
| --- | --- |
| type | TDN-A (non-deterministic seed from system uptime, arithmetic/PRNG character selection) |
| seeding | time-dependent in the sense of uptime only: `RandSeed := GetTickCount` (ms since boot) at start-up; no calendar input |
| generation scheme | MT19937 (Free Pascal RTL `Random`), `Random(62)` per character into a fixed 62-character alphabet |
| seed | `GetTickCount`; no hardcoded seed (the observed run used 3,972,515) |
| domain change frequency | new name on every pass of the anti-analysis loop, one pass every 3 s |
| unique domains (per day) | up to 28,800 per day on a normal resolver (1 probe per 3-second pass); unbounded under fake DNS, where the loop restarts without delay; repeats practically impossible |
| sequence | sequential draws from one PRNG stream, interleaved with random mutex names |
| wait time between domains | 3 s on a normal resolver; none under fake DNS (five probes per pass, then an immediate restart) |
| top level domains | `.com` |
| second level characters | `[0-9A-Za-z]` (mixed case in the query), uniform over 62 symbols |
| regex | `^www\.[0-9A-Za-z]{10}\.com$` |
| second level domain length | 10  |

## References

-   [VirusTotal: sample-0.bin](https://www.virustotal.com/gui/file/9326581977d70f3a304d4e2fb9b0e1d5bf91bc2a4be889d75dfda7dafda58112)
-   [Unit 42: njRAT Spreading Through Active Pastebin Command and Control Tunnel](https://unit42.paloaltonetworks.com/njrat-pastebin-command-and-control/)

## About this post

-   [December 17, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Unpacking](#unpacking)
-   [The Domain Generation Algorithm](#the-domain-generation-algorithm)
    -   [What it is used for](#what-it-is-used-for)
    -   [How the algorithm works](#how-the-algorithm-works)
    -   [The RNG and its seed](#the-rng-and-its-seed)
    -   [Recovering the seed from the observed names](#recovering-the-seed-from-the-observed-names)
    -   [The domains the dropper does use](#the-domains-the-dropper-does-use)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
