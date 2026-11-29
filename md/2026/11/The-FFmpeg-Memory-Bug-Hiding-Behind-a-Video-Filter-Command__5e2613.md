---
title: The FFmpeg Memory Bug Hiding Behind a Video Filter Command
source: https://garrettstimpson.ca/posts/2026/11/24/ffmpeg-deband-cve-2026-135736-zmq/
source_host: garrettstimpson.ca
clip_date: 2026-11-30T01:28:25+08:00
trace_id: 2e057022-66ea-47b9-8ff7-adac2f3978d9
content_hash: 0f56649e6d969f444bbdf53f8922c53d5c87b9e134eb2c418a2f890bc4dc1e45
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42775244-d011-81eb-a8ce-c33f40402559
ioc:
  cves:
    - CVE-2026-135736
    - CVE-2026-83844
  cwes: []
  hashes:
    - 24ad423d908cd595c983b6c503ddb0ee94901ba2
  domains: []
  tools: []
  techniques: []
---

A video filter should not be able to turn a control message into heap corruption…….

That is what can happen in vulnerable FFmpeg builds when the `deband` filter receives a runtime command that enables an option called `coupling`. The command changes how the filter walks image planes after FFmpeg has already chosen a pixel format and configured their sizes.

The new vulnerability record describes a crash and possible code execution. The less obvious part is how that command might arrive. FFmpeg can accept filter commands from a script, but it also has a ZMQ filter designed to receive them over a socket. In the affected releases I checked, that socket defaults to every network interface and has no command authentication of its own.

That does **not** make every FFmpeg installation remotely exploitable. The ZMQ path exists only when several specific conditions line up. But it creates a network-reachable case that operators of long-running media pipelines should check now.

## What was published

[VulnCheck published CVE-2026-135736](https://www.vulncheck.com/advisories/ffmpeg-4.4-before-9.1-heap-out-of-bounds-write-via-deband-filter-coupling-command) on November 24, 2026. The record covers **FFmpeg 4.4 through versions before 9.1** and classifies the flaw as an out-of-bounds write.

The vulnerable code is in `libavfilter/vf_deband.c`. The record says a runtime `coupling` command can make the filter read and write outside chroma-plane allocations, crashing the process or potentially allowing code execution.

The underlying fix landed in FFmpeg commit `24ad423d908cd595c983b6c503ddb0ee94901ba2` on November 14. FFmpeg 9.1, released November 20, contains the guard and is the first fixed release named by the CVE record.

There is no claim in the CVE record that this flaw is being exploited in the wild. I also did not find a public demonstration of reliable code execution. “Potentially execute code” is the vulnerability record’s impact assessment, not proof of a working exploit.

## The bug is a broken setup-time promise

Planar YUV video does not always give every colour plane the same dimensions. In common 4:2:0 video, the luma plane carries full-resolution brightness data. Each chroma plane is smaller in both directions.

FFmpeg’s normal `deband` path respects those individual dimensions. It loops over each plane using that plane’s own width and height.

The coupled path is different. It evaluates the components together, so its loops use the luma plane’s width and height. That is safe only when every plane has full dimensions, such as YUV 4:4:4 or planar RGB.

The source code recognizes that requirement during initial filter negotiation. When `coupling` is enabled at setup time, FFmpeg restricts the allowed pixel formats to ones without chroma subsampling.

The runtime command breaks that promise:

1.  A graph starts with coupling disabled and accepts a subsampled format such as YUV 4:2:0.
2.  FFmpeg allocates and configures the chroma planes at their smaller dimensions.
3.  A runtime command switches coupling on after format negotiation.
4.  The coupled routine walks all components using the full luma dimensions.
5.  Reads and writes can run beyond the smaller chroma planes.

This is more than a generic “bad file crashes a decoder” bug. The trigger identified in the advisory is a **control-plane command sent to a live filter graph**.

## What the patch actually changes

The fix is short, which makes the failed invariant unusually clear.

After FFmpeg processes a runtime command, the new code checks whether coupling is enabled while either chroma subsampling shift is nonzero. If so, it logs that coupling needs a format without chroma subsampling, turns coupling back off and returns an error.

In other words, FFmpeg 9.1 does not resize the planes or renegotiate the format. It refuses the unsafe state transition.

I compared the `deband` source from FFmpeg 9.0.2 with 9.1. The old `process_command()` accepts the option change and immediately reconfigures the filter. The 9.1 version inserts the subsampling check before reconfiguration. That source comparison matches both the patch description and the affected range in the CVE record.

The patch credits Joshua Rogers of AISLE and says the out-of-array read and write was reproduced in an unmodified FFmpeg build with AddressSanitizer.

## The ZMQ angle

FFmpeg documents multiple ways to send commands to running filters. One is the `sendcmd` filter, which reads commands from the graph or a file. Another is the `zmq` filter, which receives commands through ZeroMQ and brokers them to a target filter.

This matters because the vulnerable operation is itself a runtime filter command.

I reviewed `libavfilter/f_zmq.c` from FFmpeg 9.0.2. Its default bind address is:

```
tcp://*:5555
```

The same source creates a ZMQ reply socket, receives a message, parses a target, command and argument, then passes them to `avfilter_graph_send_command()`. I found no authentication check in that command path.

I also ran a benign listener test against an FFmpeg 9.0.2 build with ZMQ support. With the ZMQ filter present and no custom bind address supplied, the process listened on `0.0.0.0:5555`. That confirms the source-level default in a real process.

### The boundary that headlines could miss

The finding above does **not** mean port 5555 appears whenever FFmpeg is installed. Network reachability requires all of these conditions:

-   FFmpeg was built with libzmq support.
-   The application actively includes the `zmq` filter in its filter graph.
-   The graph contains a vulnerable `deband` filter using a subsampled pixel format.
-   A remote party can reach the ZMQ listener, normally because the default wildcard bind was retained and a firewall or container policy permits access.
-   The FFmpeg version is 4.4 or later but older than 9.1.

If the ZMQ filter is absent, the CVE may still be reachable through another runtime-command mechanism, but it is not a network service by itself. If the listener is bound only to loopback or isolated by a firewall, remote reachability is reduced. If `deband` is not in the graph, this particular command has no vulnerable target.

The important discovery is therefore conditional: **some applications can turn a command-triggered heap corruption bug into a network-reachable control-plane issue without writing their own command server.** Asset scanners that only record “FFmpeg installed” will not tell you whether those runtime conditions exist.

## Who should look now

The highest-priority environments are not ordinary desktop users opening a video once. They are long-running FFmpeg services whose filter graphs can be changed while a stream is active:

-   live transcoding and broadcast pipelines
-   video processing APIs
-   surveillance and monitoring systems
-   containerized media workers
-   interactive filter-testing services
-   internal tools that use ZMQ to tune filters without restarting a stream

An application may bundle FFmpeg rather than install a system package. Check containers, vendor appliances and application directories as well as the operating system package manager.

## What operators should do

1.  **Upgrade to FFmpeg 9.1 or later.** The official download page identifies 9.1 as the current stable release, and the CVE record marks versions before 9.1 as affected.
2.  **Inventory embedded copies.** Run `ffmpeg -version` inside containers and media workers, not only on the host.
3.  **Inspect active filter graphs.** Search service definitions and command lines for both `deband` and `zmq` or `azmq`.
4.  **Check listeners.** Look for TCP port 5555 and confirm which process owns it. Do not assume a nonstandard port is safe.
5.  **Restrict the control plane.** If ZMQ commands are required, bind the listener to loopback or a dedicated management interface and enforce network access controls. Do not expose it directly to untrusted networks.
6.  **Remove the path if it is unused.** Builds that do not need ZMQ command support can omit libzmq integration. Graphs that do not need remote commands should not include the filter.
7.  **Monitor command access.** Treat filter-control messages like administrative operations, because they can change memory-sensitive processing state.

If an immediate upgrade is impossible, disabling runtime commands to `deband`, removing the ZMQ filter and isolating any remaining listener can reduce exposure. Those are temporary controls, not substitutes for the fixed code.

## Why this one matters

The individual ingredients look harmless when reviewed separately. Chroma subsampling is routine. Debanding is cosmetic. Runtime filter commands are a convenience. ZMQ is an optional integration feature.

The security failure appears between them. A format restriction enforced only during setup can be invalidated later by a control message. An optional network command broker can then carry that message farther than the filter author may have expected.

That is the lesson beyond FFmpeg: when software lets a remote control plane mutate a live data plane, every setup-time safety assumption needs to be checked again after every command.

## Keep reading

-   [The Water Utility Software That Shipped a Map of Its Own Customers](https://garrettstimpson.ca/posts/2026/11/23/dorsett-infoscan-water-scada-vulnerabilities/)
-   [Someone in the Next Lane Could Touch Your Trailer Brakes](https://garrettstimpson.ca/posts/2026/11/22/elecbrakes-trailer-brake-controller-bluetooth-flaw/)
-   [The Microsoft Paint “Zero-Click” Bug: What It Actually Is](https://garrettstimpson.ca/posts/2026/11/24/microsoft-paint-zero-click-cve-2026-83844/)

## Sources

-   VulnCheck, [FFmpeg 4.4 before 9.1 Heap Out-of-Bounds Write via deband Filter Coupling Command](https://www.vulncheck.com/advisories/ffmpeg-4.4-before-9.1-heap-out-of-bounds-write-via-deband-filter-coupling-command) (November 24, 2026)
-   CVE Program, [CVE-2026-135736 record](https://www.cve.org/CVERecord?id=CVE-2026-135736) (November 24, 2026)
-   FFmpeg, [commit 24ad423: reject the coupling command for subsampled formats](https://github.com/FFmpeg/FFmpeg/commit/24ad423d908cd595c983b6c503ddb0ee94901ba2) (November 14, 2026)
-   FFmpeg, [FFmpeg Filters Documentation](https://ffmpeg.org/ffmpeg-filters.html)
-   FFmpeg, [Download FFmpeg](https://ffmpeg.org/download.html) (FFmpeg 9.1 released November 20, 2026)
