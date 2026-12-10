---
title: "Wolftrap: What Breaks in wolfSSL When Devices Leave the Default Build"
source: https://blog.byteray.co.uk/blog/wolfssl-251-advisories-review.html
source_host: blog.byteray.co.uk
clip_date: 2026-12-10T08:19:57+08:00
trace_id: aa94180b-ec27-4339-b93d-083f69502820
content_hash: e0bea3aeaa0e7758d1d72b7d23c4b4f655283f8be7e7de16dd4aaddcec57a769
status: synced
tags:
  - 漏洞分析
  - 嵌入式安全
series: null
feed_source: ByteRay
ai_summary: 在 251 个 wolfSSL 漏洞中，6 个 Critical 和 40 个 High 几乎全都位于默认关闭的编译选项之后；但嵌入式设备恰恰会打开这些选项，因此让这些问题进入真实固件。
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43275244-d011-818a-acc5-dcc81dc34717
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 在 251 个 wolfSSL 漏洞中，6 个 Critical 和 40 个 High 几乎全都位于默认关闭的编译选项之后；但嵌入式设备恰恰会打开这些选项，因此让这些问题进入真实固件。
> 
> - **漏洞分布：** 在主要基于 5.9.2 的测试中，共报告 251 个问题，包括 6 个 Critical、40 个 High、72 个 Medium、133 个 Low；默认 Linux 桌面构建表现良好，问题集中在非默认的嵌入式构建开关上。
> - **内存破坏：** 在 46 个 Critical 与 High 中，有 23 个是内存破坏；其中 5 个 Critical 出自同一个错误：使用堆数学库且允许大于 4096 位密钥时，1024 字节的共享密钥被写入 512 字节缓冲区，未认证的攻击者可在握手阶段触发。
> - **可预测随机数：** 缺少硬件随机源的平台会回退到用 `0,1,2,3…` 计数的测试种子，编译器只输出一行 `write a real random seed` 警告；这样同一固件的所有设备每次重启后都会生成相同的随机流，这是第 6 个 Critical。另有 12 个 High 问题涉及 VxWorks 6.x、TI-RTOS、Zephyr、Nucleus、PIC32 使用了时钟或非密码学种子。
> - **认证绕过：** 服务端接受有效会话票据时，会直接把客户端标记为已认证，不记录此前会话是否提交过客户端证书；如果公开端口签发票据、受保护端口要求证书，攻击者就能拿着票据绕过 mTLS，该问题已在 TLS 1.2 和 TLS 1.3 上复现。会话对象复用时残留的会话状态，还可能导致会话被接管，且流量可被解密。
> - **加密误用与修复状态：** 有 6 处重复使用 nonce，或将其置为全零，却仍报告加密成功；其中 5 处位于 OpenSSL 兼容接口，涉及 AES-CCM、ARIA、SM4。相关 Critical 与 High 已在 `master` 修复。建议核查 `--enable-heapmath`、`--enable-c89`、`--enable-staticmemory`、`--enable-opensslextra` 等开关，并为已暴露的设备更换密钥和证书。

When a laptop or a cloud server opens an encrypted connection, OpenSSL or BoringSSL is almost always doing the work. On a small device, where the whole firmware has to fit in a few hundred kilobytes of flash and run without a full operating system, those libraries are too heavy. That is where we keep running into wolfSSL.

If you look inside a home or branch router running OpenWrt, a cellular modem soldered onto a payment terminal or a utility meter, an industrial gateway, or a controller inside a car, wolfSSL is very often the code sitting on the network port. It also shows up on larger systems inside `curl` and MySQL. Even if your own engineers never picked wolfSSL, there is a fair chance you ship it anyway, because it comes tucked inside the radio modules, chip SDKs and board-support packages that product teams buy from their suppliers.

On all of those devices, TLS is the front door. It is the piece of code that checks whether a firmware update came from you or from a stranger, whether a remote command is genuine, and whether traffic on the wire stays private. When we sat down to review wolfSSL, we wanted to see how well that door holds up on the builds that real devices run.

## Where the bugs were hiding

If you download wolfSSL onto a Linux machine and build it with the default settings, you get a clean, well-tested path. When we tested that default build, it held up well. Every one of our six Critical findings and almost all of the forty High ones live behind build options that are turned off by default.

On paper that sounds comforting, until you look at how embedded software gets built. Nobody puts a default desktop build onto a microcontroller or a cellular modem. To make wolfSSL fit a specific board, engineers flip compile-time switches: they turn on drivers for the chip's crypto hardware, swap in a smaller math library or a fixed memory pool, enable a mode for an older C compiler, or turn on the OpenSSL compatibility layer so legacy code keeps compiling.

Those switches are where the bugs were waiting. Across the codebase we reported 251 issues, tested mainly on wolfSSL 5.9.2: 6 Critical, 40 High, 72 Medium and 133 Low. For a CISO or an engineering lead, the practical question is which of those switches are turned on in the firmware you ship or buy.

## Corrupting memory before anyone logs in

Half of our Critical and High findings, 23 out of 46, are memory corruption bugs. Because wolfSSL is written in C, the library has to measure every piece of incoming network data and keep it inside the space reserved for it. When a check is missing, bytes from the wire spill over into neighboring memory, or the program keeps reading and freeing memory it has already handed back.

In a server application on a modern operating system, that at least gives an attacker a reliable way to crash the service. On an embedded device, the stakes are much higher. Small firmware images often run without address randomization or hardware memory guards, and the TLS library sits right on the network interface. If an attacker finds a way to overwrite memory during the opening handshake, before the device has asked for a password or verified a certificate, they have a direct path toward running their own code on the device.

Five of the six Critical advisories are the same mistake repeated across different parts of the Diffie-Hellman key exchange. On builds that use wolfSSL's heap-based math library and allow keys larger than 4096 bits, the library calculated a shared secret up to 1024 bytes long and wrote it into a buffer that was only 512 bytes wide. Anyone who can reach the TLS port can trigger that 512-byte overflow during the initial handshake, with no credentials at all. We stopped at reproducing the crash; turning it into code execution depends on the target device's memory layout and is harder here because the overflowing bytes are the mathematical shared secret rather than arbitrary text chosen by the attacker.

In another set of three High findings, the attacker does get to choose the exact bytes that overflow. Some embedded toolchains only support C89, the 1989 standard of the C language, and wolfSSL has a compatibility flag for them. Because C89 lacked a length-checked string formatting function, wolfSSL replaces its bounded formatting call with an unbounded one.

![Source excerpt from wolfSSL's types.h. A comment reads: snprintf not available for C89, so remap using macro. The line below defines the length-limited formatting call as plain sprintf and leaves the length out.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/41cb0f477ff7c91d.png)

Figure 1. The C89 substitution in wolfSSL 5.9.2. The highlighted line takes a length and does not pass it on, so the limit the calling code asked for is never applied.

On a C89 build, whenever an application formats a certificate or a certificate request into text for a log file or a management page, wolfSSL copies fields from that certificate into a small 80- or 129-byte stack buffer with no length check at all. An attacker who sends a certificate with a 200-character name writes straight past the buffer and across the program's stack, choosing both the length and the contents of what gets overwritten. We reproduced all three.

We saw the same class of memory hazard in three other places that real deployments rely on:

-   **External session caches.** When a server keeps TLS sessions in its own database or cache and hands them back to wolfSSL as clients reconnect, three bugs caused wolfSSL to free a session the application was still holding. A returning client needs no credentials to ask for a session ID, and doing so made the server read and free that memory a second time.
-   **Fixed memory pools.** On boards that run without a general-purpose heap, wolfSSL allocates from fixed pools set aside at boot. In two findings, a client asking for a specific hostname, or a server sending a long value in a session ticket, caused wolfSSL to hand pool memory back to the wrong allocator when the connection closed, corrupting the pool or crashing the process.
-   **Network traffic inspection.** wolfSSL includes a sniffer mode that security tools use to decrypt and inspect live TLS traffic. One of the Critical key-exchange overflows and two High out-of-bounds reads live in that sniffer, where someone on a monitored connection can crash the process watching the link.

## Devices that wake up with the same keys

Even if an attacker never touches a memory bug, TLS is only as strong as the random numbers used to generate its keys. On a list of embedded platforms where wolfSSL did not have a built-in hardware random source to call, it fell back to a test function that fills the seed buffer with `0, 1, 2, 3` and so on.

![Source excerpt from wolfSSL's random.c. A compiler warning reads: write a real random seed, just for testing now. Below it, a loop fills the seed buffer with the counter value.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a81d2da9d8def1fd.png)

Figure 2. The placeholder in wolfSSL 5.9.2. The highlighted loop fills the random seed with a counting sequence, and the warning above it was the only signal to the person building the software.

When you compile that build, the compiler prints a single warning line buried in the build log and produces a working binary. The device passes functional tests, connects over TLS, and looks healthy. Underneath, every device running that firmware wakes up after every reboot with the exact same random stream. We built two binaries and watched them produce identical output byte for byte. This is the sixth Critical advisory.

Think about what happens if an attacker notices that in a shipped product before the vendor does. They do not need to send a malicious packet or trigger a crash that might set off an alarm. By compiling the same open-source code on their own laptop, they know the sequence of numbers every device in that fleet will ever generate. They can decrypt recorded traffic and impersonate devices or servers silently.

Twelve more High advisories cover a quieter version of the same problem on specific embedded operating systems, including VxWorks 6.x, TI-RTOS, Zephyr, Nucleus and Microchip PIC32 builds without the hardware generator enabled. On those platforms, wolfSSL seeded its generator from a system clock, a boot tick counter, or a non-cryptographic generator. If an attacker knows roughly when a device booted or connected, the number of possible seeds drops small enough to guess offline.

Reporting this to wolfSSL meant they could turn that silent fallback into a hard build error, so future builds stop instead of shipping with a counting loop. For devices already in the field, though, a software update is only half the fix: any certificate or long-term key generated on a device with a predictable seed has to be treated as known and replaced.

## Walking past the client certificate check

Many connected products rely on mutual TLS, where the server demands a client certificate before it will talk to a device. It is how a cloud backend knows it is talking to a real payment terminal, vehicle gateway or factory controller rather than a random scanner on the internet.

To save time on repeat connections, TLS lets a server hand out an encrypted session ticket so a returning client can resume without running the full handshake again. When wolfSSL accepted a valid ticket, it marked the client as authenticated right away, without recording whether that earlier session had ever presented a client certificate.

![Source excerpt from wolfSSL's tls.c. After a session ticket is accepted, a comment reads: SERVER: ticket is peer auth. The next line marks the peer as authenticated.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c57c748208d7dcbd.png)

Figure 3. The server code that accepts a session ticket in wolfSSL 5.9.2. The highlighted lines mark the client as authenticated because the ticket was valid.

In any setup where a server issues tickets on an unauthenticated endpoint, such as a public status or enrollment port, and accepts them on a port that requires a client certificate, an attacker can grab a ticket from the public port and walk straight past the certificate check on the protected one. We reproduced this on both TLS 1.2 and TLS 1.3. Worse, if the application asks wolfSSL whether the client's certificate verified, wolfSSL answers yes.

A second finding hits servers that reuse a connection object from one client to the next instead of allocating a fresh one each time, a common pattern on memory-constrained boards. wolfSSL left pieces of the previous client's session state inside the reused object. The next client to connect could resume the earlier client's session without credentials, and the resulting connection used keys that anyone watching the wire had enough information to calculate. Had an attacker found either of these in a deployed fleet, they could have reached internal management interfaces that the operator believed were locked behind device certificates.

## Encryption that reuses its one-time values

Modern authenticated ciphers such as AES-GCM and AES-CCM have one strict rule: the nonce, a one-time value mixed into each encrypted message, must never repeat under the same key. If it repeats, someone capturing traffic on the network can compare messages to recover what was sent and can forge new messages that pass the integrity check.

We found six places where wolfSSL either reused the previous nonce or left it as all zeros while telling the calling program that encryption succeeded. Five of them sit in the OpenSSL compatibility interface, affecting AES-CCM, ARIA and SM4 when an application encrypts more than one message with the same cipher object or passes an empty initialization vector. The sixth is in wolfSSL's optional multi-threaded mode, where outgoing records could leave the machine with an unpopulated nonce. Normal single-threaded TLS connections do not go through that compatibility interface, so the exposure is in applications that call those encryption functions directly to protect stored data or custom protocols.

## The findings to look at first

The table lists the findings above and the other High ones we would check first. Each row links to an advisory with the affected configuration and the fix or workaround.

| Finding | What it allows | Advisory | Status |
| --- | --- | --- | --- |
| Oversized key exchange on builds with the alternative maths library | Memory corruption before authentication. Crash confirmed. | [BYTERAY-2026-0293](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0293.html) to 0297 | Patched on `master` (`0293` – `0296`, [PR #11345](https://github.com/wolfSSL/wolfssl/pull/11345); see [0297](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0297.html) for sniffer details) |
| Placeholder random seed | The same predictable keys on every device | [BYTERAY-2026-0298](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0298.html) | Patched on `master` ([PR #12065](https://github.com/wolfSSL/wolfssl/pull/12065)) |
| Weak random seeds on twelve embedded platforms | Guessable keys | [BYTERAY-2026-0325](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0325.html) to 0336 | Patched on `master` for `0325`, `0331` – `0333` ([PR #12065](https://github.com/wolfSSL/wolfssl/pull/12065)); see advisories for per-platform details |
| Session ticket accepted in place of a client certificate | Access without a certificate | [BYTERAY-2026-0304](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0304.html) | Patched on `master` ([PR #11600](https://github.com/wolfSSL/wolfssl/pull/11600)) |
| Leftover session on a reused server connection | Takeover of the previous client's session, with readable traffic | [BYTERAY-2026-0307](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0307.html) | Patched on `master` ([PR #11600](https://github.com/wolfSSL/wolfssl/pull/11600)) |
| Repeated or all-zero value in authenticated encryption | Message recovery and forgery | [BYTERAY-2026-0319](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0319.html) to 0324 | Patched on `master` for `0320` – `0324` ([PR #11594](https://github.com/wolfSSL/wolfssl/pull/11594), [PR #11649](https://github.com/wolfSSL/wolfssl/pull/11649)); see [0319](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0319.html) for threaded-crypt details |
| Certificate printing in C89 builds | A long value in a certificate overflows the stack of the program that prints it | [BYTERAY-2026-0308](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0308.html) to 0310 | Patched on `master` ([PR #11682](https://github.com/wolfSSL/wolfssl/pull/11682), [PR #11606](https://github.com/wolfSSL/wolfssl/pull/11606)) |
| Session cache frees a session the application still holds | Use of freed memory when a client resumes a session | [BYTERAY-2026-0299](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0299.html) to 0301 | Patched on `master` ([PR #11460](https://github.com/wolfSSL/wolfssl/pull/11460)) |
| Pool memory released to the wrong owner | A remote crash and memory corruption, triggered by the hostname a client asks for or by a server's session ticket | [BYTERAY-2026-0302](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0302.html), [0303](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0303.html) | Patched on `master` ([PR #11606](https://github.com/wolfSSL/wolfssl/pull/11606)) |
| Traffic inspection tool reads past its buffer | A crash of the monitoring process | [BYTERAY-2026-0312](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0312.html), [0314](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0314.html) | Patched on `master` ([PR #11589](https://github.com/wolfSSL/wolfssl/pull/11589)) |
| Compressed record handling | A peer writes about 17 KB past a buffer. | [BYTERAY-2026-0337](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0337.html) | Patched in 5.9.4 ([PR #11186](https://github.com/wolfSSL/wolfssl/pull/11186)) |
| Silicon Labs secure chip support | Memory corruption while a certificate is being read | [BYTERAY-2026-0220](https://pop.byteray.co.uk/advisory/BYTERAY-2026-0220.html) | Patched on `master` ([PR #11530](https://github.com/wolfSSL/wolfssl/pull/11530)) |

## Why finding these before an attacker matters

Every bug in this post was sitting in public source code. Anyone with the patience to read the non-default branches or fuzz the embedded build flags could have found them too.

When an attacker reaches bugs like these first, they do not file advisories. A pre-authentication overflow in a key exchange or certificate parser becomes a quiet way into an edge router or an industrial gateway. A counting-loop random seed or a clock-based seed lets someone sit on a network link and decrypt device traffic for months without sending a single suspicious packet. A session-ticket flaw lets an outsider walk into a management interface that every architecture diagram says is locked behind client certificates.

We reported all of these findings to wolfSSL before publishing so their engineers could fix the code upstream. The Critical and High findings highlighted above are patched on wolfSSL `master` (ahead of the next stable release), with the exact pull requests and commits linked in each advisory.

For a CISO or a product security team, upstream patches are the start of the job rather than the end of it. On a cloud server, picking up a library fix takes an afternoon. In embedded systems, wolfSSL sits inside chip SDKs, cellular module firmware and board-support packages that may only ship updates once or twice a year. Once fixes land in a public repository, anyone reading the commits can see what was broken, while devices in the field are still running last year's firmware.

If you build or buy connected hardware, here is what we suggest taking to your engineering team and your suppliers:

-   **Find out where wolfSSL lives in your stack,** including inside third-party radio modules, bootloaders and vendor SDKs, and check which version is compiled in.
-   **Pull the exact compile flags for each build.** Options such as `--enable-heapmath`, `--enable-c89`, `--enable-staticmemory` or `--enable-opensslextra` decide which advisories apply to you.
-   **Search your build logs for `write a real random seed`** and check how your platform's seed function is wired up. If a device ever generated keys from a weak or placeholder seed, a firmware update is not enough; those keys and certificates need to be replaced.
-   **Check how session tickets and client certificates interact** on your servers. Until you have the fix, keep separate ticket keys for endpoints that require a client certificate and endpoints that do not.
-   **Ask your suppliers when upstream fixes reach their releases.** Each advisory on our tracker lists the exact configuration it needs and its current status.

All 251 advisories are on [pop.byteray.co.uk](https://pop.byteray.co.uk/?vendor=wolfSSL).
