---
title: The DGA of CvMega
source: https://bin.re/blog/advent-of-dgas-day-16/
source_host: bin.re
clip_date: 2026-12-23T10:30:59+08:00
trace_id: 70bd181c-c4e7-4048-9a68-3eea6bc8f778
content_hash: 05665b87567baccf5048c1e0741ddbef9b509e8de09a1564add68c685b9e346a
status: synced
tags: []
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43f75244-d011-8106-950d-f3574c6d80c6
ioc:
  cves: []
  cwes: []
  hashes:
    - 093d6c0e14b3b8b7aeb993bdbacf71edcf2ee641
    - 2aa03251fbe9f66108ccb2bcbd9db824
    - 2bf1b732c5ee25351ada2137b08c66ae0bc0bd75ccadb913760ee3dd54aa5240
  domains:
    - 0avxwqpqjtwkq21.3utilities.com
    - 29dpwljuqt9ih4v.bounceme.net
    - 2nvweq9sk4l2o91.freedynamicdns.org
    - 2qpw74fskwl4qe1.freedynamicdns.org
    - 2yqwpnfskfl2qlo.hopto.org
    - 2yqwpnfskfl2qlo.webhop.me
    - 3utilities.com
    - 3wljf82qhtyeqow.webhop.me
    - 8jfdbwglwi6ns92.hopto.org
    - 91kdy4fjnqtphj2.myftp.org
    - bounceme.net
    - ddnsking.com
    - freedynamicdns.org
    - hopto.org
    - kqpw8tj2qtph2l9.top
    - mqlw8tj29dlqt91.bounceme.net
    - mqlw8tj29dlqt91.top
    - myftp.org
    - vviukjdsjnj25i5.hopto.org
    - vviukjdsjnj25i5.top
    - vviukjdsjnj25i5.webhop.me
    - webhop.me
  tools: []
  techniques: []
---

Advent of DGAs - Day 16

Today I’m investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `2aa03251fbe9f66108ccb2bcbd9db824` |
| SHA1 | `093d6c0e14b3b8b7aeb993bdbacf71edcf2ee641` |
| SHA256 | `2bf1b732c5ee25351ada2137b08c66ae0bc0bd75ccadb913760ee3dd54aa5240` |
| File size | 2,729,472 bytes |
| Format | PE32 executable,.NET assembly (GUI) |
| Architecture | x86 |
| Language | C#  |
| Runtime | .NET Framework 4 (CLR v4.0.30319) |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/2bf1b732c5ee25351ada2137b08c66ae0bc0bd75ccadb913760ee3dd54aa5240) |

The sample is a small.NET dropper that writes and starts a second.NET assembly. That assembly is a remote-access client which, in its own code, calls itself *CvMega*. The client also sends the User-Agent `cvmega`, uses a mutex beginning with `cvmega`, loads plugins through a type called `CvMega.Plugin` and pins a self-signed certificate issued to `CN=cvmegacorp`.

Its C2 hostnames look algorithmically generated:

-   `2qpw74fskwl4qe1[.]freedynamicdns[.]org`
-   `8jfdbwglwi6ns92[.]hopto[.]org`
-   `0avxwqpqjtwkq21[.]3utilities[.]com`
-   `2nvweq9sk4l2o91[.]freedynamicdns[.]org`
-   `vviukjdsjnj25i5[.]webhop[.]me`
-   `2yqwpnfskfl2qlo[.]hopto[.]org`
-   `mqlw8tj29dlqt91[.]top`
-   `kqpw8tj2qtph2l9[.]top`
-   `91kdy4fjnqtphj2[.]myftp[.]org`
-   `29dpwljuqt9ih4v[.]bounceme[.]net`
-   `2yqwpnfskfl2qlo[.]webhop[.]me`
-   `3wljf82qhtyeqow[.]webhop[.]me`
-   `mqlw8tj29dlqt91[.]bounceme[.]net`

Eight of the tlds are dynamic-DNS zones such as `hopto.org` and `ddnsking.com`, and the other two are the bare top-level domains `top` and `cc`.

## Unpacking

The original sample is almost nothing but payload. Nearly all of its 2.7 MB is one string literal in the.NET user-string heap, the `#US` stream where the compiler stores every string constant from the source code. The string is Base64 text stored as UTF-16. The `Main` method decodes it, XORs every byte with `0x90` (144) and, unless `C:\Windows\Media\mppr.exe` already exists, writes the result to a temporary file ending in `.exe` and starts it.

```csharp
private static void Main(string[] args)
{
    byte[] array = Convert.FromBase64String("3coAkJ<snip>");
    if (!File.Exists("C:\\Windows\\Media\\mppr.exe"))
    {
        string text = Path.GetTempFileName() + ".exe";
        for (int i = 0; i < array.Length; i++)
        {
            byte[] array2 = array;
            int num = i;
            array2[num] ^= 144;
        }
        File.WriteAllBytes(text, array);
        Process.Start(text);
    }
}
```

The next stage is the CvMega client itself, a 1 MB.NET assembly. Its symbols are renamed (`Class1`, `GClass28`, `smethod_0`), and most methods are flattened into a state machine. A state variable passes through chains of opaque additions and XORs and is then dispatched through a `switch` on its value modulo a small number. Strings are not encrypted, so the domain lists can be found with a simple string search. Understanding how they are used, however, means unwinding the state machine.

## The Domain Generation Algorithm

There are two notable network requests:

1.  The first sends a plain `GET` to the bare host and closes the response; it serves as a reachability probe.
2.  The second builds the registration request: a *“connect”* command with a hardware ID, the privilege level, `user@machine`, the installed antivirus, the Windows version, the client version and the worker ID.

Both requests are called from exactly one place, a method in `Class1` that the startup code calls last and that runs for the lifetime of the process. There we also find the DGA:

```csharp
for (;;)
{
    try
    {
        string text = "https://"
            + Class1.list_1[random.Next(Class1.list_1.Count)]
            + "."
            + Class1.list_0[random.Next(Class1.list_0.Count)];
        ...
    }
    catch
    {
    }
    ...
}
```

Unflattened, the method is a two-level loop. As long as no host is selected, the inner loop builds a candidate URL and calls the probe and then the registration helper. Any exception in either call is swallowed and the loop builds the next candidate at once, with no delay. Once both request succeed, the outer loop polls the host for tasks, runs them and sleeps 60 seconds. If polling fails with a `WebException` whose status is a name-resolution failure, a connection failure, a secure-channel failure or a timeout, the URL is cleared and the next iteration selects a new host.

The `Random` object is created once, locally in this method, with the parameterless constructor and is used for nothing else. On.NET Framework that constructor seeds the generator with `Environment.TickCount`, the milliseconds since boot.

The two lists (`list_0` and `list_1`) are filled in the static constructor of the same class, which makes them the only source of C2 hosts in the client. `list_0` holds the suffixes in this order:

-   `hopto[.]org`
-   `3utilities[.]com`
-   `bounceme[.]net`
-   `ddnsking[.]com`
-   `gotdns[.]ch`
-   `freedynamicdns[.]org`
-   `myftp[.]org`
-   `webhop[.]me`
-   `top`
-   `cc`

The second list (`list_1`) holds 26 labels of fifteen lowercase letters and digits. The last of these appears twice, so there are 25 distinct labels and that one is drawn twice as often as the others. 25 labels and 10 suffixes give exactly 250 possible hostnames.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d68385fa6d1923c.png) ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d68385fa6d1923c.png)

The tld list mixes two kinds of names that behave quite differently. For the eight dynamic-DNS zones, a hostname such as `vviukjdsjnj25i5[.]hopto[.]org` is a record that an account holder creates at the provider; it can be repointed within minutes and costs nothing. For `top` and `cc`, the same label becomes a registrable second-level domain, `vviukjdsjnj25i5[.]top`, which has to be bought from a registrar. A sinkholing or takedown effort therefore has to deal with up to ten different organisations for each label.

## Python Reimplementation

Strictly speaking this is not a DGA, since nothing is computed: hostnames are drawn from a fixed set.

```python
import argparse

SUFFIXES = [  # Class1.list_0
    "hopto.org", "3utilities.com", "bounceme.net", "ddnsking.com",
    "gotdns.ch", "freedynamicdns.org", "myftp.org", "webhop.me",
    "top", "cc",
]

LABELS = [  # Class1.list_1, 26 entries, "2nvweq9sk4l2o91" appears twice
    "vviukjdsjnj25i5", "wwuttenwgyui3s1", "vvuuunwwgyuigi2",
    "8jfdbwglwi6ns92", "vvu8ghu9oij25i4", "91kdy4fjnqtphj2",
    "z8hd74jqpxt19zq", "7xqmvqlqtn5sjr3", "3wljf82qhtyeqow",
    "0avxwqpqjtwkq21", "mqlw8tj29dlqt91", "xqpw71fnqtwe81v",
    "7nvweq9tqyweo91", "q9dpwljfqt9qh4v", "tyqwpnfqht82qlo",
    "vqpw74fqnzqtqe1", "kqpw8tj2qtph2l9", "2nvweq9uqywio91",
    "29dpwljuqt9ih4v", "2yqwpnfuht8iqlo", "2qpw74fskwl4qe1",
    "2nvweq9sk4l2o91", "29dpwljsel2h4tv", "2yqwpnfskfl2qlo",
    "2qpw74fskf22qe1", "2nvweq9sk4l2o91",
]


class NetFrameworkRandom:
    """System.Random (.NET Framework / legacy seeded algorithm, Knuth subtractive)."""

    MBIG = 2147483647
    MSEED = 161803398

    def __init__(self, seed: int):
        seed_array = [0] * 56
        subtraction = self.MBIG if seed == -2**31 else abs(seed)
        mj = self.MSEED - subtraction
        seed_array[55] = mj
        mk = 1
        for i in range(1, 55):
            ii = (21 * i) % 55
            seed_array[ii] = mk
            mk = mj - mk
            if mk < 0:
                mk += self.MBIG
            mj = seed_array[ii]
        for _ in range(4):
            for i in range(1, 56):
                seed_array[i] -= seed_array[1 + (i + 30) % 55]
                # C# int32 wrap-around
                seed_array[i] = (seed_array[i] + 2**31) % 2**32 - 2**31
                if seed_array[i] < 0:
                    seed_array[i] += self.MBIG
        self.seed_array = seed_array
        self.inext = 0
        self.inextp = 21

    def _internal_sample(self) -> int:
        inext = self.inext + 1
        if inext >= 56:
            inext = 1
        inextp = self.inextp + 1
        if inextp >= 56:
            inextp = 1
        ret = self.seed_array[inext] - self.seed_array[inextp]
        if ret == self.MBIG:
            ret -= 1
        if ret < 0:
            ret += self.MBIG
        self.seed_array[inext] = ret
        self.inext, self.inextp = inext, inextp
        return ret

    def next(self, max_value: int) -> int:
        return int(self._internal_sample() * (1.0 / self.MBIG) * max_value)


def all_hostnames():
    seen = []
    for label in LABELS:
        for suffix in SUFFIXES:
            host = f"{label}.{suffix}"
            if host not in seen:
                seen.append(host)
    return seen


def pick_sequence(tick_count: int, attempts: int):
    rnd = NetFrameworkRandom(tick_count)
    for _ in range(attempts):
        label = LABELS[rnd.next(len(LABELS))]
        suffix = SUFFIXES[rnd.next(len(SUFFIXES))]
        yield f"{label}.{suffix}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("-s", "--seed", type=int, default=None,
                        help="Environment.TickCount when the C2 loop created its Random "
                             "(no fixed seed in the sample; omit to list all 250 hostnames)")
    parser.add_argument("-n", "--attempts", type=int, default=10,
                        help="number of connection attempts to replay with --seed (default 10)")
    args = parser.parse_args()

    if args.seed is None:
        for host in all_hostnames():
            print(host)
    else:
        for host in pick_sequence(args.seed, args.attempts):
            print(host)


if __name__ == "__main__":
    main()
```

## Characteristics

| property | value |
| --- | --- |
| type | TDN-W (random combination of two hardcoded word lists; seed from uptime) |
| seeding | time-dependent, non-deterministic: `System.Random()` seeded with `Environment.TickCount` |
| generation scheme | combination of hardcoded lists: random label × random suffix |
| seed | none in the sample; system uptime in milliseconds when the C2 loop starts |
| domain change frequency | never; new pick after every failed attempt, same host kept while polling works |
| unique domains (per build) | 250 (25 unique labels × 10 suffixes), fixed for all time |
| sequence | random, with replacement |
| wait time between domains | none after a failed probe or registration; 60 s between polls of a working host |
| top level domains | `hopto.org`, `3utilities.com`, `bounceme.net`, `ddnsking.com`, `gotdns.ch`, `freedynamicdns.org`, `myftp.org`, `webhop.me` (dynamic DNS), `top`, `cc` (bare TLDs) |
| second level characters | `[0-9a-z]`, hand-edited strings; one label listed twice and therefore drawn twice as often |
| regex | `^[0-9a-z]{15}\.(hopto\.org\|3utilities\.com\|bounceme\.net\|ddnsking\.com\|gotdns\.ch\|freedynamicdns\.org\|myftp\.org\|webhop\.me\|top\|cc)$` |
| second level domain length | 15 (label; one level below the dynamic-DNS zone or the TLD) |

## References

-   [VirusTotal](https://www.virustotal.com/gui/file/2bf1b732c5ee25351ada2137b08c66ae0bc0bd75ccadb913760ee3dd54aa5240)
-   [Dr.Web: Trojan.Siggen32.18578](https://vms.drweb.com/virus/?i=31927134)
-   [Dr.Web: Trojan.Siggen32.18390](https://vms.drweb.com/virus/?i=31912966)
-   [Elastic Security Labs: Invisible miners: unveiling GHOSTENGINE’s crypto mining operations](https://www.elastic.co/security-labs/invisible-miners-unveiling-ghostengine)
-   [Hive Pro: When Trust Turns Toxic: Exploiting Avast Drivers in BYOVD Attacks](https://hivepro.com/threat-advisory/when-trust-turns-toxic-exploiting-avast-drivers-in-byovd-attacks/)
-   [CrowdStrike: Falcon Prevents Multiple Vulnerable Driver Attacks in Real-World Intrusion](https://www.crowdstrike.com/en-us/blog/falcon-prevents-vulnerable-driver-attacks-real-world-intrusion/)

## About this post

-   [December 16, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
