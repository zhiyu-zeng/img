---
title: 0xabe.io
source: https://0xabe.io/security/linux/2026/12/17/kernelco-Part-3.html
source_host: 0xabe.io
clip_date: 2026-12-17T18:50:14+08:00
trace_id: 18d04449-b9bf-4d84-a21c-9cabf0d80d3a
content_hash: 5a7609b481a7e34dbc183964853d498253b78ef67eebf6763f4b18b75494ce35
status: synced
tags: []
series: null
feed_source: 0xabe·ARM Hypervisor/UEFI
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43975244-d011-81ca-99e0-d01f76a6fa48
ioc: null
---

## A Journey with Mythos: Part 3: From Crash to Patch

This series is about kernelco, a small company of AI agents that reviewed the Linux kernel’s USB drivers for three weeks in November 2026. Each agent is a [Claude Code](https://code.claude.com/docs/en/overview) instance in its own container, and I hold the final say on everything that leaves the building. The [first part](https://0xabe.io/security/linux/2026/12/05/kernelco-Part-1.html) covered how it was built, and the [second](https://0xabe.io/security/linux/2026/12/11/kernelco-Part-2.html) which model did the work, what it cost and where the 381 findings ended up: 308 of them verified by a second agent on its own build. Each of those is still a report from our VM, against our emulated device, written up by our agents.

In this third post we follow the findings out of kernelco: whether anyone else can reproduce them, whether they survive a real host controller and another architecture, how they became patches, and what happened when those patches reached the maintainers, and how it ended. The fourth and last post puts the models on a bench.

By the end of this post, fifteen findings have gone upstream in eleven sends, one patch has been applied, and 238 patch drafts are waiting for my review.

![A finding's life, from hypothesis to the mailing list](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1afbdfb511cebc39.png)

* * *

## Proving bugs beyond the emulator

A [KASAN](https://docs.kernel.org/dev-tools/kasan.html) report in a VM that also plays the attacker raises three questions. Can anyone outside kernelco reproduce it? Does the bug behave the same behind a real host controller? And does it exist on the machine a maintainer will actually use? We answered them in that order.

### Can anyone else reproduce this?

On a Monday morning I asked how I would reproduce one of the findings by hand: “How was the kernel built? How do I run the VM? How was the repro code compiled and executed?” The facts all existed, spread over a build record, an agent’s run directory and the source of `krepro`, the tool that boots a kernel and runs a reproducer. None of it was in the report.

Every finding now gets a generated `reproduce/` bundle: the full kernel `.config` and fragments, the reproducer sources, the `/init`, an `initramfs.list` for [`gen_init_cpio`](https://docs.kernel.org/filesystems/ramfs-rootfs-initramfs.html), `run.sh` and `qemu.sh`, each with its sha256, and a README that needs none of our tools.

The initramfs is small on purpose: a static [BusyBox](https://busybox.net/), the reproducer binary and its source, a `run.sh` that starts it, and an `/init` script. `/init` mounts proc, sysfs, devtmpfs, debugfs and configfs, prints `KC-BOOT-OK`, runs `run.sh` under a timeout between `KC-REPRO-START` and `KC-REPRO-EXIT`, waits ten seconds, prints `KC-DONE` and powers the VM off. The VM has no disk and no network, so the console log is the whole result, and the markers are how `krepro` reads it: a sanitizer report anywhere is a crash, no `KC-BOOT-OK` is a boot failure and no `KC-DONE` is a hang.

`krepro` records its whole recipe, from the compile commands and the [QEMU](https://www.qemu.org/) command line to the kernel command line and tool versions, so the bundle is generated rather than written. To test it, one bundle was followed literally in a fresh container with no network, only the bundle and the kernel mirror. It produced the same sanitizer report, byte for byte in its key lines.

For the 51 findings that existed by then, 37 got an exact recipe from surviving run directories, 9 a reconstructed one, marked as such, and 5 had no build record at all. In the original design the agents wrote those steps by hand, as free text, and the defaults were what they left out.

### A second host controller

[dummy_hcd](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/drivers/usb/gadget/udc/dummy_hcd.c) is a software controller, and a forgiving one: transfer buffers are plain `kmalloc` memory, nothing is mapped for DMA, and isochronous transfers — a USB transfer mode built for steady, real-time streaming — are simply rejected. A real attacker plugs into a real controller. I asked whether we could present the emulated device to QEMU instead, and decided to keep dummy_hcd as the fast path for researchers and add a second check for verifiers.

The constraint was that reproducers mustn’t change. The result is `krepro --xhci` plus a user-space shim that impersonates [`/dev/raw-gadget`](https://docs.kernel.org/usb/raw-gadget.html). It’s linked into the unchanged reproducer with `ld --wrap`, and it speaks [usbredir](https://www.spice-space.org/usbredir.html) to QEMU over virtio-serial. The device data goes out of the guest and comes back in through [QEMU’s emulated xHCI controller](https://www.qemu.org/docs/master/system/devices/usb.html), so the driver under test sits behind the real `xhci_hcd` driver, with DMA-coherent transfer buffers:

![One unchanged reproducer, two host controllers](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1d2143f0a8a7a63c.png)

Readers of the [HvArm series](https://0xabe.io/hypervisor/arm/2026/03/01/HvArm-Chapter-0.html) will recognize the pattern: the device leaves the guest and comes back in through the hypervisor.

### The controller changes the answer

The first finding put through it gave two different answers. On dummy_hcd it ends in a crash. On xHCI, the same unchanged reproducer produced no sanitizer report at all, twice in a row, and `krepro` ’s classifier, which reads the console, said `CLEAN`. The bug was still there: the sanitizers don’t look inside DMA-coherent memory, so behind a real controller it runs without leaving a trace. Since then, verifiers read the verdict from the reproducer’s own output.

Then the whole set: 46 findings with a bundle, each run on both controllers, three attempts each. 31 behaved the same. 8 crashed on dummy_hcd only, and each had an explanation: four bugs on coherent DMA buffers that KASAN can’t see on a DMA controller, and four that need OUT-transfer behavior the emulation can’t produce. The other 7 weren’t a controller comparison at all: one used [USB/IP](https://docs.kernel.org/usb/usbip_protocol.html), one had a broken reconstructed recipe, one was a rate-dependent memory exhaustion, and four had never reproduced in the first place. No finding was refuted.

The sweep also found bugs in the new path itself:

-   A forked child closed its inherited gadget fd, opened an unrelated device that got the same number, and its ALSA and i2c ioctls went to the shim. Two results were invalid.
-   Reproducers that unplug the device by killing the gadget process never unplugged on xHCI: the shim gets no chance to send a disconnect. `krepro` now watches QMP’s [`VSERPORT_CHANGE`](https://www.qemu.org/docs/master/interop/qemu-qmp-ref.html) event and drops usb-redir when the guest closes the port, matching raw-gadget’s last-close rule.
-   The shim counted signals per process, so one `SIGALRM` interrupted the blocked calls of every thread. The kernel interrupts only the thread that handled it. With a `__thread` counter, the full sweep was rerun and gave the same 31/8/7 split.
-   Five bundles marked “exact” described an earlier variant of the reproducer than the finding’s own: the generator had taken a shortcut around its own evidence check.

### DMA debugging

Three findings were left “consistent, not confirmed” on xHCI, all on small coherent buffers from DMA pools. They were rebuilt with [`CONFIG_DMA_API_DEBUG`](https://docs.kernel.org/core-api/dma-api.html) and `CONFIG_SLUB_DEBUG_ON`; the latter is what turns on DMA-pool debugging, since DMA-API debugging alone doesn’t track pool blocks. The pool’s own check then caught both double frees on every attempt, three out of three. The out-of-bounds read was confirmed as well.

A DMA-check pass over all 46 reproducers then found no on-stack transfer buffers and no DMA-API misuse in the other paths they drive, and confirmed one more finding that the assistant had told me the emulation couldn’t reproduce.

### Isochronous transfers

Eleven reviews had listed isochronous data paths under “not covered”: webcams, USB audio, TV tuners. With the shim in place, I asked for iso support in it. Six configurable iso endpoints and a self-test later, with 300 of 300 packets intact and in order in both directions, three runs out of three, researchers could reach those drivers. QEMU buffers about 60 ms of iso IN data before the guest sees it, which reproducers have to account for. Eight iso reviews ran the next week, and several new verified findings came from them.

### Is it still there?

The kernel mirror hadn’t been fetched since day one. I asked for a daily fetch and a re-check of every verified finding on current mainline before any disclosure. The round came back with 89 of 89 verified findings still affected: 87 reproduced on master, two confirmed by reading the code, none fixed upstream in the meantime.

### The x86 surprise

Building only for arm64, which the host forced on us on the first morning, came back later. Maintainers mostly build x86_64, and so do I when I reproduce something on my own machine.

One of the first findings I tried on an x86_64 machine didn’t reproduce, for two reasons. The first: x86_64’s defconfig leaves `CONFIG_GPIOLIB` off, so the driver options from our config fragment were silently dropped by [`olddefconfig`](https://docs.kernel.org/kbuild/kconfig.html), and the bundle never listed `GPIOLIB` because arm64’s defconfig turns it on.

The second: the bug is an overflow inside a single structure, which KASAN can’t see. The reproducer made it visible by having the overflow set bit 47 of a pointer that lives in the same structure. On arm64, [kernel linear-map addresses](https://docs.kernel.org/arch/arm64/memory.html) look like `0xffff0000...`, so setting bit 47 sends the pointer into unmapped memory and the next dereference faults. On x86_64, [direct-map addresses](https://docs.kernel.org/arch/x86/x86_64/mm.html) look like `0xffff888...`: bit 47 is already set, `set_bit()` is a no-op and nothing happens. Switching to bit 46 on x86_64, and booting with `nokaslr`, pushes the pointer into the hole between the direct map and vmalloc:

```
BUG: unable to handle page fault for address: ffffc8800f5452b8      <- 0xffff888... with bit 46 set
```

The report now names the bit per architecture.

![Setting bit 47 on arm64 and on x86\_64](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b30aebc3c5509bb5.png)

The last surprise came on the last day: another bundle didn’t reproduce on an Intel machine either, and I had to remove devices from `qemu.sh` because “they don’t exist”. The bundle generator had taken the recipe from the finding’s most recent crashing run, the verifier’s xHCI run, so `qemu.sh` expected the shim’s relay and temporary sockets, which aren’t in the bundle. And once the devices were gone, QEMU’s q35 machine gave its default CD-ROM `/dev/sg0`, the device node the reproducer had hardcoded, so its SCSI commands went to the CD-ROM instead of the emulated device. 143 of 373 bundles carry an xHCI recipe. The fix is designed and not done.

* * *

## From finding to patch

Turning a verified finding into a patch a maintainer wants to apply, in a mail that arrives intact, took most of the second and third weeks, and most of the lessons in this section came from people outside kernelco.

### The first send

At first, researchers drafted fixes on their own, on the frontier model, [Mythos](https://docs.claude.com/en/docs/about-claude/models/overview): about twenty fix builds’ worth, for findings nobody had verified yet. Fixes moved to a new role, the fixer, on [Opus 5.5](https://docs.claude.com/en/docs/about-claude/models/overview), and a verifier, never the fixer itself, tests each fix against the reproducer.

The first finding to go through the whole pipeline went out on 2026-11-12. I reproduced it by hand on x86_64 first, then rehearsed the send with [`git send-email`](https://git-send-email.io/) to my own mailbox. [`git am`](https://git-scm.com/docs/git-am) refused the copy I received: [quoted-printable](https://www.rfc-editor.org/rfc/rfc2045) with \` = `where git writes` \=20\`, and an extra empty line after every blank context line in the diff. The same mail sent to a mailbox at another provider applied cleanly, so the damage happened on the receiving side, not on the way out. A send-email self-test only tells you something if the receiving mailbox doesn’t rewrite mail.

### Removing my own gate

The same day I removed gate 1, as the second post told: “we have enough verification in the workflow to ensure that the crashes are legitimate \[…\] so that the fix is generated and I have everything I need for the final review”. Every verified finding, independently reproduced, re-checked on mainline and searched for duplicates, now went straight to a fixer, moderate severity first, and the patch mail was drafted automatically after a passing fix test. Gate 2, and the rule that nothing leaves kernelco without me, stayed as they were. At the switch, 94 verified findings were waiting.

A single fixer could do one fix and one fix test in about 40 minutes, so we added two more fixers and kept three verifiers. The rest of that week went into the paperwork that makes a pipeline usable: e.g. multi-patch drafts generated as separate [`git format-patch`](https://git-scm.com/docs/git-format-patch) files instead of one file I split by hand.

### A fix, a fix of the fix, and a fix of that

The longest review loop was a five-patch series for one driver. The lists have an AI review bot, [Sashiko](https://sashiko.dev/), and it reviewed what we sent. Each version fixed the last review and introduced something new:

| Version | What review found | Found by |
| --- | --- | --- |
| v1  | a fix that stopped one stream’s bookkeeping while the other kept running | [the review bot](https://lore.kernel.org/all/sashiko-outbox-214859@kernel.org/) |
| v1  | a pointer shared with lockless readers without the full RCU pattern | [the review bot](https://lore.kernel.org/all/sashiko-outbox-214863@kernel.org/) |
| v2  | a path through the framework that bypassed the new synchronization | [the review bot](https://lore.kernel.org/all/sashiko-outbox-216538@kernel.org/) |
| v2  | a new flag that could leave the device refusing to start until it was replugged | our own run of the same review tool |
| v3  | a “while we’re here” fix for an old limitation that broke a normal use case | our verifier’s new patch review |

![One series, three versions, and a new rule](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5cbd693cdb4e1584.png)

At v3 the series had grown to seven patches, and I stopped it: “let’s keep things simple and focused \[…\]”. Then I asked for a rule: the smallest change that closes the trigger; no feature fixes, cleanups or refactors; no behavior change for valid use; a new version changes only what review asked for, and if the approach keeps producing new problems, start again from the original code.

Then [the maintainer answered v2](https://lore.kernel.org/all/878q2tynuy.wl-tiwai@suse.de/) and asked for a redesign of the driver’s streaming instead of more fixes, which made the redo moot. The reply also observed that AI-written patches tend to clean up in the close path, while stopping and synchronizing belong in the callbacks the framework provides for that, as if the model had learned from code written before those callbacks existed. My answer to kernelco: “stop the redo, we won’t start anything for now”.

### Review before sending

Before that series, nobody reviewed a patch as a patch: the fixer showed that the reproducer stopped firing, the verifier re-ran it, and [`checkpatch.pl`](https://docs.kernel.org/dev-tools/checkpatch.html) checked the style. Now a verifier reviews every patch that touches locking, RCU, work items, URB or timer lifetimes, refcounts or atomics, and every series. That means the entry paths from the core code that calls the driver, every reader and writer of shared state and the rule it follows, and the same everyday sequences on the unpatched and the patched kernel, where any difference other than the bug counts as an issue. The review comments were generalized into a lessons file that fixers and verifiers read first. It has six entries: four from the review bot, one from our own run of the same tool and one from a verifier. The maintainer’s remark about the framework’s callbacks never made it in.

We also ran Sashiko ourselves, on our subscription, on the five-patch v2. It found the regression that the public bot had missed, plus three valid nits, and found neither of the two issues the public bot had reported. iMy guess is that the model made the difference: the public instance, which Google built and sponsors, runs on Gemini, while ours ran on Opus 5.5. It also used about 17M input and 1.1M output tokens in 37 minutes, roughly 6 to 7% of a week’s usage for one series. My verdict: “way too much. I don’t think I want to keep that”. The review stays a checklist inside the verifier’s fix test, and the public bot remains a free second opinion after sending.

### Slop

Then [one maintainer applied one of our patches](https://lore.kernel.org/all/179491079451.28213.15188778805240746031.b4-ty@oss.qualcomm.com/) and added: “If you have an LLM write the commit messages, please ask it to be more concise, half the stuff in this commit message is just slop.” The drafts had commit messages of about 40 lines, with restated diffs, consequence chains and decoded traces. I asked for all of them to be rewritten, “short and straight to the point”. The rule since then: about ten lines saying what’s wrong and where, what a device can make happen, what the fix does, and one line on tool use.

The rewrite also lost something. [Another patch got a reply](https://lore.kernel.org/all/5205f6b8-66a7-4869-bc94-1c8831b1ec24@gmail.com/) from the author of the commit it fixed, pointing out that the adapter can’t work after being brought down and up a second time: a limitation as old as the driver, which our fix didn’t address. The fixer and the verifier had both written it down. The shortening dropped the sentence, and the notes we sent said that a second `ip link set up` “still works”, meaning only that the command returned success. New rule: shortening never turns a limitation into a claim.

### Talking to maintainers

One exchange started with [a NACK](https://lore.kernel.org/all/643a71e0-7347-47f3-8cad-ce31f76cb8af@suse.com/). Our first version relied on a buffer the maintainer considers internal to the SCSI layer: “We cannot use that in an LLD.” We proposed a minimal v2 and asked whether it was acceptable before writing it. [The maintainer agreed](https://lore.kernel.org/all/e3956050-8b80-4270-998e-2e5ec70cbdf8@suse.com/), then [asked why we didn’t clean up the whole thing](https://lore.kernel.org/all/f9715edb-94be-47cb-8bf1-f84a3323f000@suse.com/), and [closed with](https://lore.kernel.org/all/7b4f33ab-088c-49be-9b64-f8abb808ab29@suse.com/): “\[…\] At present we have a security problem. I will take a clean patch fixing it.” The v2 went out on the last day.

Another maintainer acked a patch and asked how we had tested it: emulated device or custom firmware, real hardware? The honest answer was an emulator that plays the device’s firmware protocol, and no real hardware. Every one of these patches carries that answer.

And once, while checking for collisions before a send, we found that someone else had posted the same fix two days earlier, found with a static checker and an LLM and tested on a harness without hardware. [One reply on that thread](https://lore.kernel.org/all/51570131-ef39-4571-8ef0-22cf94ee5ca6@kernel.org/) reads: “LLM is not static analysis. Just say you use Claude or other LLM in changelog, not commit msg”. We didn’t send ours.

### Where it ended

Fifteen findings went out in eleven sends: seven single patches and two series, with one patch and one series sent twice, as a v1 and a v2. When the fleet stopped, one patch had been applied, one acked, one had gone out again as the agreed v2, one series had turned into a redesign request, and a second v2 was tested and waiting for the maintainers to choose between two approaches. 238 patch drafts are still waiting, 143 of them past the DoS-only rule from the second post. The slowest stage in the pipeline was the one with a human in it, by design.

* * *

## Winding down, and what I’d do differently

On 2026-11-26 I told the team the experiment was ending: “the experiment will soon reach its end and time to write the blog will start soon. for now the researcher should not resume work when the usage is reset.” Each of the seven researchers got an operator hold, one by one, because `kc hold --all` would also have stopped the manager, the verifiers and the fixers, who still had drafts to finish. All seven supervisors acknowledged: no sessions until released.

That evening at 18:45 UTC I stopped the governor’s timer, then every agent, then the IRC server and the proxy. Nobody was cut off mid-session: every agent was either waiting or held.

### What’s still open

-   238 drafts waiting at gate 2, 143 of them past the DoS-only rule.
-   Portable reproduction bundles: prefer dummy_hcd runs, ship or drop the xHCI relay, add x86 notes, find devices by type.
-   The prompt-injection gaps from the first post.

The escalation problem from the second post was fixed on 2026-12-12, while working on the benchmark: an escalated session now does only the refused step and ends, and only stops during a reproducer or a write-up climb the ladder. Its rule for telling those steps apart was checked against the hard stops and the code-reading stops in the November logs.

### What I’d do differently

Most of these are already written somewhere in this series, usually right after a correction. Collected in one place:

-   **Check which model answered, from the first session.** `message.model`, not the configuration. And treat refusal handling as part of the architecture, with its own tests: it decided who did almost a fifth of the research.
-   **Size the team to the pool, not to the machine.** A big machine invites a lot of agents. One frontier-model researcher used a weekly pool in a day and a half; the rest of the week is for verification, fixes and drafts, on the other pool.
-   **Build for the maintainers’ architecture.** Most of them run x86_64. A reproducer that relies on arm64’s address layout, or a bundle that assumes arm64’s defconfig, doesn’t reproduce on their machine.
-   **Minimal fixes and short commit messages from day one.** Review a patch as a patch, not only as “the reproducer stopped firing”. And agree on the design with the maintainer before writing a v2.
-   **Real hardware for the findings that matter.** A board in USB device mode as a final check before disclosure was suggested early and never done. Two of the people who replied asked about it.
-   **Close the trust gaps before scaling.** The approvals log written from outside the manager’s container, narrower mounts, the credential out of the containers, and a proper `kc tell` channel instead of borrowing my IRC account.
-   **Keep the journal.** It cost a few minutes per change, and it’s the only reason this series can quote exact numbers instead of impressions.

The human gate on everything that leaves was the slowest stage in the pipeline by a wide margin. Since this was mainly a side quest, and I didn’t want to flood the maintainers with patches, I focused only on the most impactful findings.

* * *

## What we deliberately did not do

On the outbound side, a few doors stayed shut on purpose:

-   **Report privately.** Every draft was a public patch. The private, embargoed route was designed, with its own stages, and never used.
-   **Test on real hardware.** Suggested, never done, and every patch says so.
-   **Adopt the review tool locally.** One trial run, then the checklist inside the fix test instead.
-   **Let an agent send mail.** No SMTP access, no exceptions.

* * *

## Conclusion

Proving a bug took more than the emulator. A second host controller showed that the same reproducer can crash on one controller and leave no trace on another; DMA debugging turned “consistent” into “confirmed”; and an x86 machine showed that a bundle built on arm64 assumed more than it said, down to which bit of a pointer is already set.

The patches taught the rest. A series grew with every review until I stopped it and asked for a rule: smallest fix, original code, no behavior change. A maintainer called our commit messages slop, for good reasons, and the rewrite that followed cut a true limitation along with them. And a NACK turned, by agreeing on the design first, into a patch the maintainer said they would take.

In three weeks, a company with no employees filed 381 findings in USB drivers, and 308 survived independent verification. Fifteen went upstream in eleven sends. The agents worked mostly unattended; everything that left kernelco went through me, and that’s where the pipeline slowed down: 238 drafts are still waiting.

The next and last post leaves the company behind and puts the models on a bench: the same driver, the same tools, different models, scored against what kernelco found, ending with interesting key take-aways.
