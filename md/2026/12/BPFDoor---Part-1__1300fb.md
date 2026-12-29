---
title: BPFDoor - Part 1
source: https://haxrob.net/bpfdoor/bpfdoor-past-and-present-part-1/
source_host: haxrob.net
clip_date: 2026-12-29T10:35:07+08:00
trace_id: 2fa257ba-a89e-4428-a48b-f520fe3b0d09
content_hash: 99a662e7358fc00d5c14ec84e5623530bc0a8574b43bb70fba31141f0b01f827
status: synced
tags: []
series: null
feed_source: haxrob·Linux恶意软件分析
ai_summary: null
ai_summary_style: null
images_status:
  total: 25
  succeeded: 25
  failed_urls: []
notion_page_id: 44575244-d011-818f-b352-e66fbabf636a
ioc:
  cves: []
  cwes: []
  hashes:
    - b2d3c212e71ddbaf015d8793d30317e764131c9beda7971901620d90e6887b30
    - e08028d5582f14b3f810a299330318119deb03a8d6e3ffac43cb7782a1f8c25e
    - ebffd115918f6d181da6d8f5592dffb3e4f08cd4e93dcf7b7f1a2397af0580d9
  domains: []
  tools: []
  techniques: []
---

> This is the first part on a series of posts on the BPFDoor malware. In Part 2 we look at evasive changes in samples reported in a significant telecommunication company’s breach - along with IoCs.

In this post we follow breadcrumbs sprinkled across the Internet’s past in an attempt to understand `BPFDoor` potential code origin which span almost 20 years ago. We also uncover a fork or early version which appeared in the wild in 2016

Refer to the following timeline of events described:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/21ccdaf6a569fc24.webp)

A timeline spanning almost 20 years

This post attempts to mostly avoid what’s already been covered in prior literature. For readers not familiar with `BPFDoor`, the following resources are recommended for prior reading: [Trend Micro](https://www.trendmicro.com/en_us/research/25/d/bpfdoor-hidden-controller.html) (2025), [Sandfly Security](https://sandflysecurity.com/blog/bpfdoor-an-evasive-linux-backdoor-technical-analysis/) (2022), [Elastic](https://www.elastic.co/security-labs/a-peek-behind-the-bpfdoor) (2022).

> This post makes no assertion related to the attribution of BPFDoor’s developer(s) nor attributed threat actor(s).

## Just for fun

Central to this post is `sniffdoor` - the source code is not easy to find. A mirror can be found [here](https://github.com/haxrob/sniffdoor-1.0).

Many early samples of `BPFDoor` found in the wild use the hardcoded password `justforfun`. We also see this in leaked source code:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/23bfd1aa3d3eb1e3.webp)

Pivoting off this phrase, we land back to the year 2011, stumbling on an archived [blog](https://web.archive.org/web/20110117020318/http://blog.cloud-sec.org/), “Just for fun”, also sharing its title with the name of [book](https://www.goodreads.com/book/show/160171.Just_for_Fun) by Linus Torvalds, published in 2001. The domain was registered in 2011:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a34520ba7daf231e.webp)

`BPFDoor` includes a hardcoded epoch [timestamp](https://github.com/haxrob/BPFDoor/blob/main/bpfdoor.c#L224) used for [time stomping](https://attack.mitre.org/techniques/T1070/006/). The date is `October 30, 2008 GMT`

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/21ccdaf6a569fc24.webp)

Notably the most recent samples have retained this code, but never call it.

21 days after this hardcoded date, a program titled “ *Program Just for Fun!*” was published by the developer of `sniffdoor`:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1a0c7abf03657e3.webp)

If you compile and run the [program](https://web.archive.org/web/20090109055131/http://hi.baidu.com/wzt85/blog/item/194d3ad65b0bb12806088b27.html), you will be greeted with an ASCII animation of a tank firing shells across your terminal.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d307a86f45ce6ff9.webp)

Also in 2006, the developer [released](https://web.archive.org/web/20070731041345/http://xsec.org/index.php?module=Releases&type=2) source to `soshell` ([source mirror](https://github.com/haxrob/soshell/))

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cb78dd7f679a9711.webp)

And `sniffdoor` ([cloud-sec.org archive.org](https://web.archive.org/web/20110115035311/http://www.cloud-sec.org/), [archive.org](https://web.archive.org/web/20111128020041/http://lengmo.net/post/187/), [archive.org](https://web.archive.org/web/20250123193554/https://huaidan.org/archives/1157.html)):

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c46666da20928ad9.webp)

Both `sniffdoor` and `BPFDoor` use the `pty` control handling from another program, `bindtty` ([mirror](https://github.com/haxrob/soshell/blob/main/bindtty.c)). While `bindtty` is not dated, there is some code overlap with a kernel rootkit, published in [Phrack #58](https://phrack.org/issues/58/7#article) in 2001 by `sd@fs.cz`.

Timestamps from the obtained `sniffdoor` archive align with the posting date on [forum.eviloctal.com](https://web.archive.org/web/20100912003750/http://forum.eviloctal.com/viewthread.php?tid=29107)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1a0c7abf03657e3.webp)

e08028d5582f14b3f810a299330318119deb03a8d6e3ffac43cb7782a1f8c25e

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/af4ab6b84aa1abc1.webp)

evaloctal.com forum post

The `comment` section in the compiled binaries in the tarball indicate the binary compiled on the Asianux distribution giving a compilation date sometime after [January 23rd 2006](https://blog.csdn.net/weixin_36307834/article/details/116727298):

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d50fe1a8f09eb42f.webp)

As such, we can date `sniffdoor` to be likely developed and released between 2006-2007.

Similarities between `BPFDoor` and `sniffdoor` (v1.0):

-   Sharing the same code for its pseudo terminal handling (taken from [`bindtty`](https://github.com/haxrob/soshell/blob/main/bindtty.c)).
-   Numerous overlapping function names/routines
-   Uses raw sockets to intercept magic / wakeup packets
-   Supports both connect/bind and reverse shells

`BPFDoor` has improved stealth capability and other improvements that’s not present in `sniffdoor`:

-   Uses a `BPF` filter to reduce volume of traffic hitting the process as it looks for magic packets
-   In addition to `TCP` for magic packets, `UDP` and `ICMP` is also supported
-   Payload is encrypted
-   Anti-forensics such as masquerading its process name, time-stomping, overwriting environment variables
-   Injects `iptables` rules in `bind` mode

As an example with `BPFDoor` on the left and `sniffdoor` on the right. Both routines originate their code from `bindtty.c`:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a0b2c0cc9f64c7ef.webp)

BPFDoor (left) and sniffdoor (right)

`BPFDoor` ’s decompiled controller’s `getshell` function overlaps with `sniffdoor` ’s [`getshell_local`](https://github.com/haxrob/sniffdoor-1.0/blob/main/sniffclient/src/client.c#L161). Note that there is no known source for the controller in the public domain at the time of writing.

> 2026-03-27 update: Source code for a recent variant has been identified. Find it here.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8433deb4bb95b99c.webp)

BPFDoor controller (left) and snniffdoor (right)

As `sniffdoor` and `soshell` borrowed code from `bindtty.c`. The `soshell` client source includes a comment that code was also taken from `conntty` which could not be found archived or otherwise.

In the [todo](https://github.com/haxrob/sniffdoor-1.0/blob/main/doc/todo) file of `snniffDoor` ’s code we can see features that would make it’s way into `BPFDoor`:

```plaintext
In future (I hope):
 - Support ICMP,UDP protocol woke up.
 - Make it more stable.
```

Also found are [comments](https://web.archive.org/web/20250123193554/https://huaidan.org/archives/1157.html) on an intention to add process name masquerading - in a dynamic manner - another feature which also made its way into `BPFDoor`

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac94647dfc891698.webp)

An (automated) translation:

> Hide, hide, now the initial plan is to use a fake process name to fool around, making it look like -bash, hehe, then create an LKM to hide it, ideally achieving dynamic hiding.

We see that `BPFDoor` did ‘fake’ it’s process name from by randomly selecting from a [predefined list](https://github.com/haxrob/BPFDoor/blob/main/bpfdoor.c#L842). *(The newest versions removed the random selection, as seen in part 2 of this post)*

An `LKM` would also too eventuate as the [`WNPS`](https://github.com/sode2012/rk/tree/master/WNPS) rootkit - also sharing code overlaps with both `sniffdoor` and the `bpfdoor` client:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/43b7a30e8045b07b.webp)

bfpdoor client

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dd3f153d90965fef.webp)

wnps client

The circumstantial details here provides no evidence in respect to the attribution of the author of `BPFDoor`. The choice of the password `justforfun` for `BPFDoor` is an curious one though. Some possible explanations:

-   The `sniffdoor` developer, `WZT` was the very first initial developer of `BPFDoor`
-   Another developer visited `WZT` ’s blogs, obtained the `sniffdoor` or `soshell` code and was influenced with the phrasing *“Just for fun”* or added the term as password as a means of a false flag (misattribution)
-   The phrasing is a complete coincidence, the developers of `BPFDoor` and `WZT` being Linux enthusiasts, both enjoyed reading Linus’s book, titled “ [Just For Fun](https://archive.org/details/justforfun00linu) ”.
-   Also must be considered is the possibility that `BPFDoor` and `sniffdoor` both borrowed code from a common source other then `bindtty.c`. This code goes back many decades and version/derivates are likely to have been shared amongst individuals and groups.

The `sniffdoor` developer released other (more well known) software in that era, such as the [`adore-ng`](https://github.com/yaoyumeng/adore-ng) rootkit (which was reported to be included in APT 41’s toolset ([Mandiant report](https://services.google.com/fh/files/misc/apt41-a-dual-espionage-and-cyber-crime-operation.pdf), page 47).

> The timing of the development of sniffdoor developer was coincides around the time they were reported to have left the NCPH Group (source, page 203). Notably, some remaining members of NCPH Group became associated to APT 41. Also for interesting reading is this testimony by Adam Kozy.

## NotBPFDoor - An early direct descendent

While testing `YARA` rule sets for `BPFDoor` for part 2 of this post, a very early version of `BPFDoor` was identified. The two samples are not compatible with the observed clients to date: and more notably, does not use a `BPF` filter (as `sniffdoor`). Hence, to differentiate, we give the name - `NotBPFDoor`.

Two samples were uploaded in August 2016, with the initial submitters originating from Hong Kong ([link](https://www.virustotal.com/gui/file/ebffd115918f6d181da6d8f5592dffb3e4f08cd4e93dcf7b7f1a2397af0580d9)). This was before the source code had leaked into the public domain.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6df0b63c029dfb73.webp)

b2d3c212e71ddbaf015d8793d30317e764131c9beda7971901620d90e6887b30

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a5f9a352bffcb0d5.webp)

ebffd115918f6d181da6d8f5592dffb3e4f08cd4e93dcf7b7f1a2397af0580d9

`NotBPFDoor` shares significant code overlap with `BPFDoor`. Although there is extra functionality which has been removed in `BPFDoor` samples:

-   Optional boot persistence mechanism
-   Ability to re-configure it’s process name and password through a configuration menu

Additionally, `NotBPFDoor`:

-   Uses a single password rather then two (to differentiate mode of operation)
-   Uses a semaphore as a mutex lock rather then writing a file to disk

### Initial process name and passwords

A single hardcoded process name is used (`portmap` and `rhnsd`). Later `BPFDoor` samples randomly select from a list of process names. The malware then goes full circle as we will see with the most recent variants revert back to a single process name.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ab072a27fa383f3d.webp)

b2d3c212e71ddbaf015d8793d30317e764131c9beda7971901620d90e6887b30

### Mutex Lock

-   The mutex lock uses libc’s [`semget`](https://man7.org/linux/man-pages/man2/semget.2.html) function to set a semaphore for the process rather then to write a file to disk. The semaphore key is `1433490800` (`0x55715570)` which corresponds to a epoch date of *Friday, June 5, 2015 UTC*. This could hit at the approximate year the code was in development.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5e6538216c6a78e8.webp)

ebffd115918f6d181da6d8f5592dffb3e4f08cd4e93dcf7b7f1a2397af0580d9

If the process abnormally terminates, the semaphore is still held by the kernel, meaning it will have to be manually removed before the process can be started again (unless the system is rebooted)

```plaintext
$ ipcs
...
------ Semaphore Arrays --------
key        semid      owner      perms      nsems
0x55715570 0          root       600        1

$ ipcrm -S 0x55715570
```

### Persistence

A feature that seems to be removed in later `BPFDoor` samples is the ability for maintaining persistence across system reboot. If the `x` flag is used, the file `/etc/profile.d/lang.sh` is checked to contain the string `unset LC_TIME`. It then adds itself to this script which will be run every time a user logs in with a shell.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac94647dfc891698.webp)

### Self Modifying Configuration

The masqueraded process name and password can be configured with the `C` switch. A “start time” and “end time” can also be configured.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/92c463639092e649.webp)

The start/end time options appear to be unused.

Rather then write to an external configuration file, the changed parameters appended to itself, increasing the `ELF` binary file size by 598 bytes. The first 64 bytes is a fixed byte sequence originating from a global in the `.ro` section. If these 64 bytes are not found at the end of itself, then they will be written - followed by 534 bytes of the actual configuration:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a12cfb10033f996b.webp)

The ‘marker’ bytes Shannon entropy: `5.65625`. It’s origin has not been identified.

In one version it looks as if hex encoded bytes were pasted into the source as a string, rather then as as actual byte values (a likely mistake, fixed in the second identified sample)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/891cdbb8fa3ba5f1.webp)

b2d3c212e71ddbaf015d8793d30317e764131c9beda7971901620d90e6887b30

If others would like to have a go at trying to identify what the byte sequence could be, here it is:

```plaintext
4A 8A BA AB A8 80 F7 F0 24 C6 A5 4B 4A B4 0D DD E4 C6 FF 80 75 0E B7 25 7C 95 B2 9A E6 6C A6 87 B2 CC 06 FF 26 D2 3D FF 26 7E 37 1B 10 D3 1B 51 AC 7B 81 60 08 F8 50 EC 05 90 68 4B FF 44 14 8B
```

## An early packet_loop

We see a very early version of the `packet_loop` routine. Only `TCP` is supported and no `setsockopt` with `SO_ATACH_FILTER`. The hardcoded magic bytes are `0x5571`.  
(`BPFDoor` samples have been observed to use `0x7255`, `0x5293` and `0x39393939`).

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/88bb67f69420f77c.webp)

ebffd115918f6d181da6d8f5592dffb3e4f08cd4e93dcf7b7f1a2397af0580d9

In summary, `NotBPFDoor` appears to either an early fork or early version of `BPFDoor` with slightly different functionality.

Next, onto [part 2](https://haxrob.net/linux-malware/bpfdoor-past-and-present-part-2/) where we jump to the year 2025 and look at how the malware has evolved.

## Appendix

## Citations

A list of links referenced in this post series (*This is the only content in which an LLM was used to assist in writing this post*)

-   [Malpedia details on BPFDoor](https://malpedia.caad.fkie.fraunhofer.de/details/elf.bpfdoor)
-   [TechCrunch timeline of SKT data breach](https://techcrunch.com/2025/05/08/a-timeline-of-south-korean-telco-giant-skts-data-breach/)
-   [Boho (KrCERT) samples page](https://boho.or.kr/kr/bbs/view.do?bbsId=B0000133&menuNo=205020&nttId=71735)
-   [Trend Micro BPFDoor research (2025)](https://www.trendmicro.com/en_us/research/25/d/bpfdoor-hidden-controller.html)
-   [Sandfly Security BPFDoor analysis (2022)](https://sandflysecurity.com/blog/bpfdoor-an-evasive-linux-backdoor-technical-analysis/)
-   [Elastic security labs on BPFDoor (2022)](https://www.elastic.co/security-labs/a-peek-behind-the-bpfdoor)
-   [Sniffdoor Mirror](https://github.com/haxrob/sniffdoor-1.0)
-   [Bindtty Mirror](https://github.com/haxrob/soshell/blob/main/bindtty.c)
-   [Archived cloud-sec blog](https://web.archive.org/web/20110117020318/http://blog.cloud-sec.org/)
-   [Just for Fun book on Goodreads](https://www.goodreads.com/book/show/160171.Just_for_Fun)
-   [Archived XSec releases page](https://web.archive.org/web/20070731041345/http://xsec.org/index.php?module=Releases&type=2)
-   [soshell Mirror](https://github.com/haxrob/soshell/)
-   [Archived cloud-sec.org homepage](https://web.archive.org/web/20110115035311/http://www.cloud-sec.org/)
-   [Archived lengmo.net post](https://web.archive.org/web/20111128020041/http://lengmo.net/post/187/)
-   [Archived huaidan.org post](https://web.archive.org/web/20250123193554/https://huaidan.org/archives/1157.html)
-   [Archived eviloctal forum post](https://web.archive.org/web/20100912003750/http://forum.eviloctal.com/viewthread.php?tid=29107)
-   [Mandiant APT41 report](https://services.google.com/fh/files/misc/apt41-a-dual-espionage-and-cyber-crime-operation.pdf)
-   [Archived WickedRose document](https://web.archive.org/web/20110816193119/http://fserror.com/pdf/WickedRose_andNCPH.doc)
-   [AVIEN Malware Defense Guide PDF](https://lira.epac.to/DOCS-TECH/Security/AVIEN%20Malware%20Defense%20Guide%20for%20the%20Enterprise.pdf)
-   [Justice Department APT41 press release](https://www.justice.gov/archives/opa/pr/seven-international-cyber-defendants-including-apt41-actors-charged-connection-computer)
-   [FBI wanted page for APT 41](https://www.fbi.gov/wanted/cyber/apt-41-group)
-   [USCC Adam Kozy testimony](https://www.uscc.gov/sites/default/files/2022-02/Adam_Kozy_Testimony.pdf)
-   [VirusTotal file analysis page](https://www.virustotal.com/gui/file/ebffd115918f6d181da6d8f5592dffb3e4f08cd4e93dcf7b7f1a2397af0580d9)
-   [BPFDoor dump](https://github.com/haxrob/bpfdoor-dump)
-   [Elastic BPFDoor configuration extractor](https://www.elastic.co/security-labs/bpfdoor-configuration-extractor)
-   [Neo23x0 signature-base YARA rule](https://github.com/Neo23x0/signature-base/blob/391a990859091dbc4c21d15db335b371090f606e/yara/mal_lnx_implant_may22.yar)
-   [Archived Just for Fun book on Archive.org](https://archive.org/details/justforfun00linu)
-   [Adore-ng GitHub repository](https://github.com/yaoyumeng/adore-ng)
-   [Archived program details on Baidu blog](https://web.archive.org/web/20090109055131/http://hi.baidu.com/wzt85/blog/item/194d3ad65b0bb12806088b27.html)

Share:
