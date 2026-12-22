---
title: Sony's Camera BootROM Backdoor
source: https://www.da.vidbuchanan.co.uk/blog/sony-backdoor.html
source_host: www.da.vidbuchanan.co.uk
clip_date: 2026-12-22T10:31:45+08:00
trace_id: 165f5a67-3434-4488-b4f0-c8557946757f
content_hash: 70273e3d7dc68e326d666d549d36a7decc63979174fb06378f79dc85702e999a
status: synced
tags:
  - 硬件逆向
  - 漏洞分析
series: null
feed_source: David Buchanan·硬件/软件逆向
ai_summary: Sony相机BootROM的串行启动后门可让物理接触者绕过32位认证，在EL3执行任意代码，且无IOMMU与安全启动链。
ai_summary_style: key-points
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43e75244-d011-81c4-b956-e93db2a06b4b
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Sony相机BootROM的串行启动后门可让物理接触者绕过32位认证，在EL3执行任意代码，且无IOMMU与安全启动链。
> 
> - **硬件隔离缺失：** 相机运行EOL Linux 4.9内核，无IOMMU，恶意外设可通过DMA访问物理内存。
> - **启动链无签名：** eMMC主要分区仅加密不验签，固件解密密钥可由bootrom/loader中的派生算法还原，同型号设备密钥相同。
> - **串行启动后门：** 外部配件口RX接入Mira/Cetus bootrom，4kHz握手+48000 baud UART；认证码仅32位、明文存于eMMC且同型号通用，并存在认证绕过。
> - **利用路径：** CFExpress转M.2转PCIe加FPGA伪装NVMe设备实施DMA，获取root shell；解包libInfraSKD.so还原固件更新密钥，并提交至fwtool。
> - **持久化能力：** bootrom转储后实现fastboot payload，可备份/恢复eMMC分区、定制固件并从多数变砖场景恢复；C2PA签名密钥仅靠混淆保护。

After breaking [Google's](https://www.da.vidbuchanan.co.uk/blog/android-c2pa.html) [C2PA](https://www.da.vidbuchanan.co.uk/blog/hacking-time.html) [implementation](https://www.da.vidbuchanan.co.uk/blog/c2pa-four.html), I wanted to look at how the "real" cameras were doing it. The cheapest C2PA-supporting camera I could find was the Sony Alpha 7 IV, which was still eyewateringly expensive:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f74e2bd0ff5bf564.jpg)

Despite the initial motivation, this article is less about C2PA and more about the camera as a whole.

Before I dive into the security analysis, a reasonable question to ask is "why does a camera need security in the first place?"

Well, a camera isn't just a camera these days. It has WiFi and Bluetooth, it connects to The Cloud™, and it has a bunch of integrated sensors. Hypothetical camera malware could do a whole host of nasty things, including:

-   Steal your WiFi password.
-   Turn into a covert listening device (via the built-in mics)
-   Encrypt your wedding photos and hold them to ransom.

And when you're using C2PA, you also have a signing key that ought to remain un-stolen. With all that on the line, and with the retail price of these cameras in mind, we can expect top-notch security out of Sony, right?

lol. lmao.

Anyway, here's an overview of all the security there isn't:

-   It runs an EOL Linux [kernel](https://github.com/DavidBuchanan314/Sony-ILCE-7M4-Linux) (4.9).
-   There is no IOMMU, so peripherals can do fun things with DMA.
-   There is no secure boot chain. Most of the eMMC contents are encrypted, but there is no signing or authentication. The encryption key is the same across all cameras of the same model (at least).
-   There *is* a hardware cryptography [engine](https://github.com/DavidBuchanan314/Sony-ILCE-7M4-Linux/blob/main/elpspacc/export/elpspacc.h), but it's just an accelerator. There's no secure enclave or other means of protecting key material.
-   The bootrom has a one-wire serial bootloader "backdoor", with the RX pin routed to the external accessory port. The serial boot mode is protected by an authentication code, but:
    -   The auth code is only 32 bits
    -   The auth code is stored in plaintext on eMMC
    -   The auth code is common across all cameras of the same model (at least)
    -   There's an [auth bypass](https://github.com/DavidBuchanan314/ILCE-7M4-RE/blob/38edb6daf3ab517cce1989eb7c0798cb2ebb9ee2/scripts/push_payload.py#L80-L89) bug

If you're a Sony camera owner (or perhaps even a Sony executive) and any of this concerns you, don't worry, it's all [out of scope](https://hackerone.com/sony?type=team):

> The following submissions are not accepted by Secure@Sony:
> 
> \[...\]
> 
> -   Any product vulnerability that involves device modification or bypassing of security controls inherent to the device in a way that requires ownership, hardware modification, or direct device access

## Research Process

This was a heavily LLM-assisted project, although I tried to stay "in the loop" as much as reasonably possible. My setup was the $20/mo Claude subscription, with the default CLI harness, and no "skills" or subagents. I'd like to think my insights and steering were important to the success of the project, but that might be wishful thinking. I could've achieved the same results in the pre-LLM era, it would've just taken me longer to get there ("weeks" instead of "days").

I don't want this post to be a bunch of "Claude did x, then Claude did y", so I'll try to keep things high level and focus on the human decision points.

The camera is expensive, so I wanted to avoid doing anything with a substantial risk of bricking it. This meant no taking it apart, no physical ROM/eMMC dumps, no live protocol fuzzing, and no fault injection.

For older Sony cameras, you can extract their firmware update files for analysis using [fwtool](https://github.com/ma1co/fwtool.py). But the A7IV is one SoC-generation too new ([BIONZ XR](https://en.wikipedia.org/wiki/Bionz#BIONZ_XR)), and the firmware decryption keys were not publicly known (but you're reading this in the future, so now you can use my [PR'd branch](https://github.com/ma1co/fwtool.py/pull/52)).

On older cameras, you can get a shell on the device via a "service mode" feature, via the [Sony-PCMA-RE](https://github.com/ma1co/sony-pmca-re) project. Again, this did not work on A7IV (at time-of-research).

I considered using fwtool to decrypt a previous-gen camera firmware like the A7III to look for bugs there, but I avoided this because I thought there was a high chance of wasting time on something that turned out to be patched or otherwise not present on the A7IV. I (perhaps mistakenly) assumed that the differences would be substantial, since these previous-gen cameras ran Android.

Instead, I focused on the [GPL-licensed attack surface](https://oss.sony.net/Products/Linux/DI/ILCE-7M4_Ver600.html) (kudos to Sony for making the sources easy to get at). I threw some tokens at it, and a bunch of bugs were identified. However there were no "quick wins", and I didn't think any of the bugs were worth trying to exploit blind.

There was one important finding though, from analysis of the Linux kernel config: There is no IOMMU.

An IOMMU is pretty much the only thing stopping a malicious peripheral from accessing the entirety of the CPU's physical address space.

## Building a Malicious Peripheral

Thanks to the [PCILeech](https://github.com/ufrisk/pcileech) project and the commoditization of compatible hardware by the game cheat industry, performing PCIe DMA attacks is easier than ever.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f5c694ff23b7ef2.jpg)

What you're looking at here is a CFE-A-to-M.2 adapter, chained with an M.2-to-PCIe adapter, with an FPGA card plugged in. All parts are off-the-shelf, and the card in question is a "leetDMA v1.2" that cost me £50. As far as camera accessories go, that's a bargain.

This is a variant of the ["DaMAgeCard" attack](https://ptswarm.com/blog/new-dog-old-tricks-damagecard-attack-targets-memory-directly-thru-sd-card-reader/), but with CFExpress in place of SDExpress. It's even easier with CFExpress, because all the adapters are passive (SDEx needs some kind of mode-switch handshake).

## FPGA Setup

I flashed the stock " [PCIe Squirrel](https://github.com/ufrisk/pcileech-fpga/tree/master/PCIeSquirrel) " firmware to the card. I first tested against a desktop PC with IOMMU disabled, and yup, it worked. So then I plugged it into the camera, and the power LEDs on the M.2 slot lit briefly before an error message about not being able to read the card appeared on the screen.

I expected this. By default, the PCIe Squirrel firmware is pretending to be an Ethernet card, and this camera does not support PCIe Ethernet cards (the kernel config is relatively stripped-down).

So I asked an agent to make it pretend to be an NVMe device instead (which is what a CFExpress card is), and this is what it came up with: [https://github.com/DavidBuchanan314/pcileech-fpga/commit/827b966021da4b2c90976727dc5399c137edc617](https://github.com/DavidBuchanan314/pcileech-fpga/commit/827b966021da4b2c90976727dc5399c137edc617)

This is not complete emulation of an NVMe device, but it's enough for the linux kernel to successfully *probe* it. The NVMe driver eventually times out trying to bind to it (I think?), but that doesn't matter—the PCIe link stays up long enough for DMA shenanigans to take place.

In the past I'd probably have to go on a deep dive of "How PCIe works", "How FPGAs work", and "How NVMe works". LLMs let me skip this step. Is that good? Bad? I don't know, but it's certainly different.

## Getting Root

The camera has a built-in SSH service which is normally used as part of a remote-control system, but it's configured to only allow port-forwarding rather than a shell. So I used DMA to patch it, to give me a root shell.

Once in, I extracted the filesystem for offline analysis.

## Initial Firmware Analysis

These cameras can be updated by dropping a file named `BODYDATA.DAT` on an SD card, and selecting an update option in the settings. The DAT files are signed, so we can't use this procedure to flash our own firmware. More annoyingly, they're also encrypted using a key we don't know.

My objective at this stage was to extract the key so I could PR it to the fwtool project, allowing others to do static firmware analysis without needing DMA hardware.

I asked an agent to figure it out, and it did, although it took some prods from me to get there.

The important part of the key derivation procedure is in a shared library named `libInfraSKD.so`. It's obfuscated using an [obscure commercial packer](https://www.wibu.com/uk/products/protection-suite/axprotector.html). The agent took note of this fairly early in its analysis, and then ignored it and went around in circles chasing down irrelevant rabbit holes for many hours.

As best I can tell, it avoided it because it thought it was related to licensing checks, and Claudes aren't allowed to reverse engineer licensing checks because that would be naughty and immoral and you're a bad person for even thinking about asking it to do that. It *is* related to licensing checks, but it's also related to firmware update decryption, so reversing it was necessary to make progress.

I asked it to write an unpacker, which involved running the binary under QEMU, pulling out the code regions after it had self-decrypted, and reassembling them into a clean ELF.

With the library unpacked, the key derivation algorithm was revealed. The interesting part is that it draws from a 1024-byte "seed" buffer located in an MMIO region, which I think could be eFuses. I didn't know it at the time but the region is also directly after the bootrom, so it could also be part of the mask ROM itself.

A Python reimplementation of the algorithm allowed me to derive the firmware update decryption key, which could be plugged straight into fwtool. I included the key in a [PR](https://github.com/ma1co/fwtool.py/pull/52).

With that, the full camera firmware can be decrypted offline.

## Finding the Root of Trust

At this point, the main thing on my mind was "can I modify the firmware?". Having a *persistent* root shell would be convenient for further research, and firmware mods would be broadly useful for people wanting to add new features to their cameras.

It would be easy in theory to make my DMA-based shell persistent by editing config files, but one wrong move could brick the camera with no way to recover, and I had no idea which partitions might be signed, if any.

I dumped the eMMC `boot0` partition, but it appeared to be encrypted. To learn how to decrypt it I'd need to find the step in the boot process that came before it, which was probably the bootrom.

But at this point in time I knew nothing about the bootrom, so I started by analyzing the firmware update mechanism. I figured that whatever code reflashes `boot0` (or other partitions) might need to deal with the relevant cryptography.

This turned out to be a great idea, not just because it deals with the crypto, but because it effectively provides a map of the hardware, including various coprocessors and peripheral microcontrollers, and how their respective firmwares get flashed.

## Mapping the Hardware

I'm going to break from my vaguely chronological storytelling and just show you how it is:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5ea71acb279f067b.jpg)

The main characters are:

-   Mira, the main CPU (where Linux runs), with 4GB of LPDDR4 stacked on top.
-   Cetus, the coprocessor (where an RTOS runs), with 2GB of LPDDR4 stacked on top.
-   Darwin, a microcontroller in charge of power management and other housekeeping.

Mira and Cetus are connected to each other via PCIe, plus an SPI side-band.

The image sensor and LCD screens (among other things) are driven by Cetus, whereas the SD card slots, WiFi, USB ports etc. are driven by Mira.

Mira boots from the 4GB eMMC, and Cetus boots from the 64MB NOR flash.

I suppose the Mira/Cetus naming is an [astronomical reference](https://en.wikipedia.org/wiki/Mira).

And no, I didn't take apart my camera for this, I bought a faulty motherboard to use as reference.

## Dumping Cetus BootROM

The firmware contains a tool called `spicom`, which is driven by the `nor_loader_writer.sh` script as part of the firmware update process. The help text is informative:

```
Usage : > spicom.elf (ope) (Dst|Entry Address) (file name)
 (ope) operation. 
-----------------------------------
File download                  : d
Hash CHK CMD                   : h
Entry CMD                      : e
 (Dst Address   : operation Download, Hash Check) Destination Memory Address as HEX.
 (Entry Address : operation Entry)                Entry Memory Address as HEX. 
 at Hash Check Command, this parameter is not required.
 (file name) Download File name.
```

Elsewhere in the firmware, the log string `LDR:spi com boot: binary send to bootrom` exists as a clue.

Cetus' bootrom has an SPI boot mode, and `spicom` is a corresponding tool for pushing code and executing it.

If the SPI boot mode is implemented within the bootrom, the bootrom must necessarily be mapped while in this mode, and therefore we can dump it.

The "Hash" command is a 32-bit sum, so checksumming a single byte functions as an arbitrary read primitive.

To infer the ROM base address, I pushed a small payload that wrote the value of `RVBAR_EL3` into SRAM, and then read it out using the checksum primitive. It came back as `0xFFFF0000`, which was indeed the bootrom base address.

Then, I read out the whole bootrom using the same primitive (which took several minutes, even with an optimized reimplementation of spicom)

Later analysis of the dumped ROM revealed that there was actually a memory-read command all along, but since `spicom` doesn't exercise it I couldn't have known.

## Dumping Mira BootROM

Under the assumption that Mira and Cetus probably have a lot in common, I tried reading `/dev/mem` from the same base address and... it worked?

I wasn't expecting this, since bootrom readout protection is table stakes these days. Even the original Gameboy had bootrom readout protection!

## BootROM Analysis

With the bootrom in-hand, I can reverse engineer the full secure boot chain, from the first instruction all the way to Linux.

It turns out there isn't a secure boot chain at all, aside from `boot0` being encrypted with a lightly-obfuscated [key derivation algorithm](https://github.com/DavidBuchanan314/ILCE-7M4-RE/blob/e85e137fc3b88b7cb26e69faa9f1304184678ff7/scripts/parse_emmc_boot0.py#L42-L45).

`boot0` (or rather, a section within it called `loader.bin`) contains a [similar key derivation](https://github.com/DavidBuchanan314/ILCE-7M4-RE/blob/e85e137fc3b88b7cb26e69faa9f1304184678ff7/scripts/parse_emmc_partitions.py#L25-L28), for the key used to decrypt the main eMMC partitions (with AES-XTS).

Knowing the encryption keys and having eMMC write access is all it takes to customize the device's firmware.

But I didn't stop there, since a bad eMMC write could still leave the device in an unbootable state. I already knew about Cetus's SPI boot mode, so I asked an agent if it was also present in Mira. The answer was yes, but it's gated behind some kind of GPIO strap, which would *presumably* require physical access to the motherboard to do anything useful with.

But that wasn't all! As I gave away at the start, there's also a serial boot mode, and this one *isn't* gated behind a GPIO strap.

## The Secret Serial Bootloader

When searching around for the pinout for Sony's proprietary "multi" connector, I found this interesting [table](https://www.studio1productions.com/sony-pinout/) that lists pin 7 as:

> UART RX / Boot Serial In - optional input for serial interface (debug) and boot loader. No Boot Loader.

I have no idea what the source of this is (presumably an old service manual), or what was meant by "No Boot Loader", but the reality of the situation is " ***Yes*** Boot Loader". The pin is routed to both Mira and Cetus, but only Mira's bootrom listens on it at boot.

This "listening" entails checking for a sort of presence-detect dial-tone signal emitted by the host, a 4kHz square wave. If the signal is present, Mira waits several seconds for further communication, otherwise it boots normally.

The rest of the protocol consists of messages sent over 48000 baud UART (bit-banged), each prefixed by a 2kHz "preamble" that signifies the start of a message.

While the UART portion is standard (8-bit, odd parity, 1 stop bit), the dial-tone and preamble are not, so I used an RP2040 to drive it.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b479b6f933a79ea4.jpg)

I sourced the connector from a "VMC-15MR2" AV Cable that I cut open, since it was cheap and had next-day delivery, but you can also find the connectors for sale standalone.

I don't know the precise frequencies Sony intended to be used here; 4kHz, 2kHz and 48000 baud are just the roundest numbers I could find that fit the bootrom's timing constraints.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/01a515066607a5dd.svg) *Timing diagram by Claude*

At a high level, the protocol has several commands:

-   Write memory
-   Set entrypoint
-   Set auth code
-   Finish (and execute the entrypoint if the auth code is correct)

The "normal" way to drive this is presumably to load a payload into memory, specify the entrypoint, send the auth code, and then execute the payload. I implemented this layer in a [python script](https://github.com/DavidBuchanan314/ILCE-7M4-RE/blob/38edb6daf3ab517cce1989eb7c0798cb2ebb9ee2/scripts/push_payload.py#L39-L95) that talks to the RP2040 over USB.

As I mentioned in the intro, the auth code is a 32-bit value stored in plaintext in the eMMC. To make the tool more broadly useful (e.g. against other models that might have different auth codes, or a device with a faulty eMMC), I also implemented an auth bypass exploit.

The "write memory" command has no checks on the destination, so you can write directly onto the stack. You could use this to overwrite a return address to get direct PC control, but I chose to [overwrite](https://github.com/DavidBuchanan314/ILCE-7M4-RE/blob/38edb6daf3ab517cce1989eb7c0798cb2ebb9ee2/scripts/push_payload.py#L80-L89) the reference value of the auth code with a known value, so as to preserve all the original control flow (there's no particular advantage to doing it this way, it just felt cleaner to me).

Now we can execute arbitrary code at EL3, even if the eMMC is damaged or corrupted. So what code should we execute?

## Fastboot

This is the step of the project that LLMs accelerated the most. In the past I'd probably have bodged something slow and simple using a custom UART-based protocol, because writing USB drivers would be too much effort. Instead I asked an agent to write a fastboot-compatible payload (USB drivers and all), and it did.

It did take some fiddling around, using status LED blinks as a debug channel, but we got there in the end.

With [Claude's fastboot payload](https://github.com/DavidBuchanan314/ILCE-7M4-RE/tree/main/payloads/fastboot), we can easily back up and restore eMMC partitions, allowing full firmware customization and the ability to "unbrick" from just about any scenario.

## So what about Sony's C2PA Implementation?

There isn't much to say about it. It's all done in software, and the signing key is protected only via obfuscation. Anyone with physical access to the camera can pull out the signing key plus certificates, in a matter of seconds.

## Other Bugs

In the time since I started this project, others have found pure-software vulnerabilities in the camera's firmware. The most interesting one is a directory traversal in the USB service mode that can be [exploited](https://github.com/Erlla/sony-a7m4-custom-firmware/blob/main/no-fastboot-install/README.en.md) to get root code execution and/or install self-signed firmware updates. It seems multiple people independently discovered it, and in all honesty I completely missed it myself, even with vague hints at its existence.

Since it's a software bug I'm sure Sony will patch it soon enough, but the bootrom backdoor is forever etched into silicon.

The service-mode bug is very user friendly though, since it doesn't require any extra hardware. As a result, a vibrant (if fragmented) modding community has sprung up in the last few months, with people [unlocking](https://github.com/ArcaneLantern) desirable product features like "Open Gate" video recording.

## Newer Sony Cameras

I'm reliably informed that the bootrom backdoor is still present (with some adjustments) on Sony's latest and greatest SoC generation, BIONZ XR2, found in e.g. the Sony A7 V. The XR2 does have some notion of secure-boot, a TEE, and even bootrom readout protection, but it's all trivially subverted by the bootrom backdoor (which, necessarily, happens before the bootrom gets unmapped).

I don't own an XR2-based device, so I'll let the relevant parties publish their findings in due course.

## More Reflections on AI

At the time I was doing this research (which was a couple of months before writing this section), I took pride in being the "human in the loop". It felt important to me, as a matter of retaining intellectual control and understanding over the process.

In subsequent projects, I've experimented with moving myself out of the inner loop more. There is no value in being Claude's LED blink counter and power button presser. In sufficiently ambitious projects it is no longer feasible to understand every detail, so I have to be more selective with my attention.

I don't *like* removing myself from the inner loop, but as the models get more capable, it seems like the only way to get the most out of them. Maybe one day my presence will become entirely unnecessary and I'll have to find something else to do with myself, but until then piloting an unstoppable RE juggernaut is quite a lot of fun.
