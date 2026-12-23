---
title: The Domains of Fuery
source: https://bin.re/blog/advent-of-dgas-day-23/
source_host: bin.re
clip_date: 2026-12-23T21:54:57+08:00
trace_id: 3f1a6dca-d40b-4958-ad6a-d1b5323d77e9
content_hash: ba05bdf255220dc3b18fb5cd26a5bfc1c80a84de19d3aae91453178ba37c80f4
status: synced
tags: []
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43f75244-d011-8154-99bc-ccbe4824428e
ioc:
  cves: []
  cwes: []
  hashes:
    - 3b7aef4f46ac5cb4887e284afaf805280fd50da6ea38cb913af4ab4aa593ce50
    - 4912fce7633e421997ae7e5a4c353275
    - 4a728b3d3fd2aca8a81273d5c8a9fc507aee1e26
    - 7c201cca8e41408b9d15145a300df989
    - b853c03c13dfd2600342910f1f2b8e79
    - bd5c60b22a5b4addbe5eb64d08c17b1c
  domains:
    - belong43.chastiserbridoons.top
    - epanadiplosis5.misdateswampanoag.cyou
    - iahfi.visbxskagt.com
    - nascapi33.pyrgocephalybuoyantly.cyou
    - neednt36.imbanfennici.top
    - recondole3.compositesclosetful.xyz
    - stacher8.disequilibrationaproctous.top
    - teetotums12.unfoggybreathily.cyou
    - unpenetratively10.blepharorrhaphyjunefish.xyz
  tools: []
  techniques: []
---

Advent of DGAs - Day 23

Today I am investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | b853c03c13dfd2600342910f1f2b8e79 |
| SHA1 | 4a728b3d3fd2aca8a81273d5c8a9fc507aee1e26 |
| SHA256 | 3b7aef4f46ac5cb4887e284afaf805280fd50da6ea38cb913af4ab4aa593ce50 |
| File size | 1,019,904 bytes |
| Format | PE32 Windows GUI executable, managed |
| Architecture | x86 (I386, 32-bit required) |
| Language | Likely C# (compiler-generated display classes) |
| Runtime | .NET Framework 4.5 target, CLR 4 metadata |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/3b7aef4f46ac5cb4887e284afaf805280fd50da6ea38cb913af4ab4aa593ce50) |

It produces domains like these

-   `postbellum41[.]karakurtsoffione[.]digital`
-   `epanadiplosis5[.]misdateswampanoag[.]cyou`
-   `recondole3[.]compositesclosetful[.]xyz`
-   `grumness11[.]orologicalaccomplishing[.]today`
-   `nascapi33[.]pyrgocephalybuoyantly[.]cyou`
-   `teetotums12[.]unfoggybreathily[.]cyou`
-   `unpenetratively10[.]blepharorrhaphyjunefish[.]xyz`
-   `dietaries4[.]permeatedicelanders[.]today`
-   `invoke6[.]escrimesesquipedal[.]digital`
-   `let[.]mebeyourfriend[.]digital`
-   `if[.]youwannabemylover[.]life`
-   `typhlologies25[.]malleoincudaloverstates[.]today`
-   `neednt36[.]imbanfennici[.]top`
-   `stacher8[.]disequilibrationaproctous[.]top`
-   `belong43[.]chastiserbridoons[.]top`
-   `iahfi[.]visbxskagt[.]com`

Even though the domain look like produced by a DGA, they all appear in a single table in the native payload, down to the spelling of each compound word. The executable also contains the code that decides when to move from one name to the next.

The sample arrived as a.NET application called *Gratitude Journal*. Its final payload is a Windows executable with Delphi runtime artifacts and a Synapse HTTP client. I identify that payload as *Fuery*. A [MalwareBazaar record for another Fuery submission](https://bazaar.abuse.ch/sample/12991ee152aeccaadf10634e11017eab2ecf13b3853272a46a7f7e8c5dec2507/) lists our final executable among the files recovered by UnpacMe. The same record includes a Triage configuration extract beginning with the same five base URLs in the same order.

## Unpacking

The interesting part of the loader is the relationship between the two images in its resources. One image supplies a small assembly. That assembly knows how to read the other image, which carries a much larger payload.

The original executable registers a handler for resource resolution. When the application requests the protected resources, the handler reads a large embedded array. Each byte is XORed with a value that advances with its position and wraps after 256 values. The result is a raw DEFLATE stream. Inflating it recovers a managed DLL containing the application’s form resources, including a bitmap called `Clear` and a PNG called `aRCUcp`.

The first image measures 124 by 123 pixels. Three color channels per pixel give it room for 45,756 bytes; the form asks for 45,056. The reader takes the red, green and blue components of each pixel, working down one column before moving right.

The form loads the resulting assembly from memory and instantiates its first type. The new assembly calls itself *TurboBoost*. Its constructor passes three strings into a helper before setting up the game interface. Two of those strings decode from hexadecimal to a resource name and a short token. This is how the code in *TurboBoost* finds its way back to the journal’s resource assembly.

```csharp
// TurboBoost.GameForm
// Token: 0x06000015 RID: 21 RVA: 0x0000352C File Offset: 0x0000172C
public static void Justy(string instance, string vis, string util)
{
	GameForm.ConvertProc();
	instance = GameForm.ExecuteRandomProc(instance);
	vis = GameForm.ExecuteIterableProc(vis);
	GameForm.ProcessOrderedProc(GameForm.ProcessProc(GameForm.Mist(GameForm.ReadProc(GameForm.PerformAlphabeticProc(instance, util)), vis)));
	GameForm.ProcessAdaptableProc();
}
```

The second reader removes 150 pixels from the right and bottom edges of a square image. It visits the remaining pixels in columns again, this time keeping all four components. Serializing each color as a little-endian integer puts blue first and alpha last. The first integer gives the payload length, so the reader can ignore the unused pixels at the end. A repeating XOR transform recovers a third managed DLL, named *Vertical Bars*.

*Vertical Bars* contains a web client and a reference to a file download method:

```csharp
// VerticalBars.Networking.GeneralClient
// Token: 0x060001C2 RID: 450 RVA: 0x0000DDFC File Offset: 0x0000BFFC
public static byte[] SendConnectedIterator(byte[] info, string b)
{
	byte[] array = IteratorFieldArgument.TraverseControllableStream(OrderedCheckerIterator.TraverseControllableStream(OrderedCheckerIterator.TraverseAdvancedFormatter), b, IteratorFieldArgument.IterateAutomatedEditor);
	int i = 0;
	int num = 0;
	if (<Module>{005eae57-b6c5-437a-9b27-18c0cd000f70}.m_4912fce7633e421997ae7e5a4c353275.m_7c201cca8e41408b9d15145a300df989 != 0)
	{
		num = 0;
	}
	for (;;)
	{
		switch (num)
		{
		case 1:
			goto IL_0066;
		}
		while (i <= info.Length)
		{
			info[i % info.Length] = RegGateway.TraverseControllableStream((VisualDriverIterator.TraverseControllableStream((int)(info[i % info.Length] ^ array[i % array.Length]), VisualDriverIterator.ExcludeInspector) - DecoratorPredicate.TraverseControllableStream(info[(i + 1) % info.Length], DecoratorPredicate.PlayChecker) + 256) % 256, RegGateway.GetNextJoinedError);
			i++;
		}
		num = 1;
		if (<Module>{005eae57-b6c5-437a-9b27-18c0cd000f70}.m_4912fce7633e421997ae7e5a4c353275.m_bd5c60b22a5b4addbe5eb64d08c17b1c == 0)
		{
			num = 1;
		}
	}
	IL_0066:
	Array.Resize<byte>(ref info, info.Length - 1);
	return info;
}
```

The resulting native executable matches the independently unpacked Fuery payload. The diagram below summarizes the unpacking:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e49258631837774e.png) ![Five binary layouts showing how the two images in the resource assembly feed different stages](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e49258631837774e.png)

## Source of the Domains

At the HTTP call site the client supplies a method and a complete URL. The method is POST. Working backwards from the URL argument leads to a routine that appends the single character `t` to a base URL. The trailing slash is already part of the stored string. For example, the first entry becomes `hxxp://let[.]mebeyourfriend[.]digital/t`.

The selector obtains that base URL by dereferencing a pointer. The adjacent pointers lead to further strings, each with its own length field. Following the table in memory order gives 58 complete HTTP URLs. They sit together in the executable’s code section, while the pointers live in its data section:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6638964322026e7c.png) ![The first UTF-16LE URL and its neighbors. Five unnumbered hosts precede the numbered sequence.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6638964322026e7c.png)

The loop starts with a count of 58. A failed candidate advances the pointer by one entry and reduces the count by one. On the request path, the client tests the HTTP operation’s return value and requires a status of 200. It processes the response body before comparing the result with `SUCCESS`. An empty result or a different value takes the next-entry branch. A successful comparison copies the original base URL into a global variable and ends the search. The client can then use that base for other requests without carrying the test suffix forward.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/301844d87bf94325.png) ![The selector loads the table, constructs the probe and either saves the current base URL or advances to the next pointer.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/301844d87bf94325.png)

The global also changes what happens on subsequent passes: A populated value lets the selector return immediately. The HTTP failure path clears that value, which makes another search possible. If the loop exhausts the list, it reports failure to its caller. The outer worker waits on an event with a 30-second timeout. There is no corresponding pause in the branch between adjacent table entries.

## References

-   [Original sample on VirusTotal](https://www.virustotal.com/gui/file/3b7aef4f46ac5cb4887e284afaf805280fd50da6ea38cb913af4ab4aa593ce50)
-   \[MalwareBazaar · Fuery submission with Triage configuration and UnpacMe child hashes\]\[bazaar\]
-   \[Breakglass Intelligence · Hunting SmokeLoader’s “InsureFlow Pro” and the Fuery backup domains\]\[bg\]
-   [ANY.RUN · Independent sandbox report with the same 58 URLs](https://any.run/report/b48212fbb88fe59813f71e4f55d85b8549a02c090bd3879e44df6f5095d577c9/6ac4bb8f-3b58-4c08-93b5-400cf84ba686)
-   [Malware Bazaar entry](https://bazaar.abuse.ch/sample/12991ee152aeccaadf10634e11017eab2ecf13b3853272a46a7f7e8c5dec2507/)
-   [BreakingGlass entry](https://intel.breakglass.tech/post/hunting-smokeloader-s-insureflow-pro-unmasking-a-dual-family-c2-operation-with-raft-protocol-obfuscation)

## About this post

-   [December 23, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
