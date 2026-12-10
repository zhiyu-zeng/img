---
title: "Breaking HDCP 2.x -- Part 1: Keys in the Firmware"
source: https://binary.ninja/2026/12/10/breaking-hdcp-2x-keys-in-the-firmware.html
source_host: binary.ninja
clip_date: 2026-12-11T07:59:07+08:00
trace_id: 5aac6551-4d2b-4cbf-b80f-1feb759742a4
content_hash: 2650d719b594722b70840dc3513121f1759a933f22caebf7bdc5ebb9ec2efc27
status: synced
tags:
  - 漏洞分析
  - 硬件逆向
series: null
feed_source: Binary Ninja Blog
ai_summary: HDCP 2.x 的接收端私钥被公开泄露：31 个品牌、303 款显示器使用的 12 组接收端身份及其私钥全部暴露，漏洞研究者在实物上验证了这些密钥可用，识别出全局常量 LC128，并在开发板上完整解密了受保护的 HDMI 视频。
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43275244-d011-8165-80cf-ff55b809947e
ioc:
  cves:
    - CVE-2023-33107
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> HDCP 2.x 的接收端私钥被公开泄露：31 个品牌、303 款显示器使用的 12 组接收端身份及其私钥全部暴露，漏洞研究者在实物上验证了这些密钥可用，识别出全局常量 LC128，并在开发板上完整解密了受保护的 HDMI 视频。
> 
> - **泄露规模：** 从 814 个公开固件镜像中检出 12 个接收端身份及其对应私钥，覆盖 31 个品牌的 303 款机型（三星 71 款、LG 68 款、华硕 27 款），原因疑似多家机型共用同一 scaler 或 HDCP 接收芯片及预置凭据。
> - **验证方式：** 使用 HDMI 15、16、17 引脚的转接板与逻辑分析仪抓取握手过程；Pixio PX278 Wave 与三星 U32J590 确认使用泄露身份，LG 27GR83Q-B 使用的证书不同。
> - **获取 LC128：** 在 OnePlus 7 Pro（GM1915）的 TEE 应用 `dxhdcp2` 中利用 `VerifyFile` 做逐字节前缀比对，最多每字节尝试 256 次即可穷举 16 字节；用改编的 CVE-2023-33107 漏洞提权约耗时 5.5 小时；事后发现该常量存在于 627 个固件文件中。
> - **解密演示：** 因 AMD 官方 HDCP IP 需授权，改为在 ZCU104 上用 FPGA 从头实现，耗时 24 小时以上；12 个密钥均可认证，并用 `Ks ⊕ LC128` 解密 Sintel 帧，Safari 下 4K Netflix 亦可捕获。
> - **后续风险：** DCP 的吊销列表（SRM）从未启用；即便吊销，已售出显示器难以安全更换私钥，且部分固件升级仅校验 CRC32 而无签名验证。

Back in October, my AI agent accidentally discovered an [HDCP](https://en.wikipedia.org/wiki/High-bandwidth_Digital_Content_Protection) 2.x receiver certificate and its *private key* in a public monitor firmware update. As I dug deeper, the leak expanded to **12 receiver identities and private keys** exposed across **303 models from 31 monitor brands**. I confirmed that retail Pixio and Samsung monitors use leaked identities during an HDCP handshake, then recovered another HDCP secret, `LC128`, by exploiting a OnePlus 7 Pro and its TEE application. Finally, I built a receiver on an [AMD/Xilinx ZCU104 development board](https://www.amd.com/en/products/adaptive-socs-and-fpgas/evaluation-boards/zcu104.html) and decrypted protected HDMI video. This post tells that story and also discusses the impact of my findings.

## A short HDCP recap

HDCP protects the HDMI link between a source, such as a Mac, and a receiver, such as a monitor. The monitor presents a certificate containing a 1024-bit RSA public key and holds the corresponding private key. After authentication and key exchange, both sides have the same 128-bit **session key**, `Ks`. The source then sends encrypted video over the HDMI link, and the receiver decrypts it for display. This happens over the display link even when a streaming service also protects the video by other DRM means.

If you remember hearing that HDCP was already broken, you’re probably thinking of HDCP 1.x: its [master key was published in 2010](https://www.schneier.com/blog/archives/2010/09/master_hdcp_key.html), which allowed valid device keys to be generated. HDCP 2.x uses a different cryptographic design. [Matthew Green analyzed flaws in HDCP 2.1](https://blog.cryptographyengineering.com/2012/08/27/reposted-cryptanalysis-of-hdcp-v2/) in 2012, and [Digital Content Protection LLC (DCP)](https://www.digital-cp.com/), the organization that licenses HDCP and oversees its compliance rules, updated the specification to 2.2 in response. [HDCP 2.3 is the current HDMI revision](https://www.digital-cp.com/hdcp-specifications), and its cryptographic design appears to have withstood the test of time.

## (Public)Private keys

This discovery happened during a different investigation. Many smart TVs use [automatic content recognition (ACR)](https://en.wikipedia.org/wiki/Automatic_content_recognition) to identify what is on the screen and report viewing information to the vendor. After seeing a [discussion of ACR on smart TVs](https://www.youtube.com/watch?v=6IFVTcM28KA), I wondered whether monitors might do something similar and asked ChatGPT to inspect some firmware. It found no such behavior in the images it examined. Instead, it spotted the HDCP identity that started this investigation.

I asked the agent to double-check. The receiver certificate had a valid DCP signature, and the private key matched its public key: this was a working HDCP identity, not a stray string. This is already interesting, because DCP’s [public HDCP license agreement](https://www.digital-cp.com/sites/default/files/licenses/HDCP%20License%20Agreement_March%2014%202024--FOR%20REVIEW%20ONLY.pdf) specifies **US $1 million in liquidated damages** for an adopter’s material breach of its confidentiality agreement.

But just to make sure, I didn’t stop there. I asked AI to download more firmware and hunt for similar leaks. New leaks kept turning up, so I asked it to be *exhaustive* – collect as many publicly available monitor firmware images as it could find and inspect them systematically. The search eventually reached **814 distinct firmware images**. This represented **303 models across 31 brands** and leaked **12 distinct receiver identities and matching private keys**.

Some private keys were sitting adjacent to their certificates. Others took an additional step to uncover. In a Sony INZONE M9 II update, for example, the key was inside an encrypted MStar secure-store record. My agent unpacked a compressed firmware layer, located the record by its format marker, and found the AES constant needed to decrypt it elsewhere in the same public image.

The affected brands include almost every vendor you can think of:

| Vendors or marketed brands | Affected models per brand |
| --- | --- |
| Samsung | 71  |
| LG  | 68  |
| ASUS | 27  |
| Gigabyte / AORUS | 18  |
| KTC | 15  |
| HP, I-O DATA | 13 each |
| MSI | 11  |
| Hansung | 9   |
| CrossOver, Titan Army | 8 each |
| Jichuang | 5   |
| Geekon / ArgentCase, Sony INZONE | 4 each |
| Cooler Master, Dough, InterPixel, Pixio | 3 each |
| Lenovo, ViewSonic, ZOWIE by BenQ, iiyama | 2 each |
| Acer, Alienware, CORSAIR, Dell, Elo, Prism Korea, Z-EDGE, Guanghun, UPERFECT | 1 each |
| **Total** | **303 across 31 brands** |

The leaked receiver identities are listed below. Each receiver certificate also contains a five-byte **Receiver ID**, which we’ve truncated along with the certificate prefix.

| #   | Receiver ID | Certificate SHA-256 prefix | Representative firmware or device |
| --- | --- | --- | --- |
| 1   | `9583…` | `10d8…` | LG 27UP850; Titan Army G27E8S |
| 2   | `39b1…` | `11c2…` | ASUS PA32UCX |
| 3   | `19b2…` | `1e97…` | Gigabyte M27Q; MSI MAG274QRF |
| 4   | `d235…` | `2f75…` | Elo 1302L; Samsung U32J590 |
| 5   | `1636…` | `6dfd…` | CORSAIR XENEON 315QHD165; Gigabyte G24F 2 |
| 6   | `4f5f…` | `7a0a…` | Samsung S60D |
| 7   | `0ec1…` | `b82c…` | Sony INZONE M9 II |
| 8   | `5019…` | `c030…` | LG 34WQ75C family |
| 9   | `b840…` | `c91c…` | I-O DATA LCD-GCU321HXAB |
| 10  | `f65d…` | `f7b5…` | Dough Spectrum One |
| 11  | `3c4e…` | `f8f3…` | Pixio PX278 Wave |
| 12  | `3c9c…` | `bb7e…` | LG G5 TV |

These identities are shared across many model images. A plausible explanation is reuse of the same scaler, HDCP receiver chip, or third-party component with a credential already provisioned in its code or data.

## Checking real HDCP handshakes

Discovering the leaked keys was great, but I wanted to verify that a receiver presented one of the exposed certificates during a live handshake.

This is quite easy to do because I don’t need to decode the video lanes. HDMI uses data lines on pins 15 and 16, with ground on pin 17, for the HDCP handshake. I used an [HDMI pinout breakout](https://www.amazon.com/dp/B0CKN298QF) and a Saleae logic analyzer. To make things even better, macOS would always initiate an HDCP connection even while I was just viewing the desktop, which made the capture easier to set up.

![HDMI breakout between a MacBook and monitor, with pins 15, 16, and 17 connected to a Saleae logic analyzer](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1bde681d385ead40.jpg)

After the capture, I decoded the handshake to see which certificate each monitor presented. A [Pixio PX278 Wave](https://pixiogaming.com/products/px278-wave) and a [Samsung U32J590](https://www.samsung.com/us/monitors/flat/32-uj590-uhd-monitor-sku-lu32j590uqnxza/) presented two leaked identities. Pixio’s security team confirmed that the exposed identity and private key are the ones its monitor actually uses, and said it is working on a fix.

As a small plot twist, an [LG 27GR83Q-B](https://www.lg.com/us/monitors/lg-27gr83q-b-ultragear-monitor) presented a different certificate from the leaked one in its firmware, and LG confirmed that its devices use a different certificate. As I continued my research, I found a way to break its protection and dump the keys from the physical unit. The process isn’t trivial, and we’ll talk more about that in part 2.

I only tested a few monitors. Testing every affected model would be impractical, so I cannot say which other models use the identities found in their firmware. That said, the 12 recovered keys are all valid regardless and, as I show later, can be used to receive and decrypt HDCP-protected video.

I also reported the leaked keys to DCP. DCP acknowledged the report and forwarded it internally, but said it does not discuss testing, compliance, or legal outcomes with outside parties, so it:

> will not be able to answer any questions regarding this matter.

They were also notified about this blog post just prior to publication.

## The missing global constant

I wanted to go further than reading handshakes. Could I build a receiver that uses a recovered identity and actually decrypts protected HDMI video?

While I was looking into this, I found another secret used in HDCP. As mentioned earlier, the source and receiver securely negotiate a session key, `Ks`. However, HDCP 2.x does not use `Ks` directly as the AES key for the media. It first XORs `Ks` with a globally shared 128-bit constant called `LC128`. The result, **`Ks ⊕ LC128`**, is the key used by the content cipher. This became a roadblock to my dream of live decryption.

I first tried the easy route: asking AI to find it in the monitor firmware. After working on the images for a while, it failed to identify the value in any firmware. It even gave a plausible explanation – the value was more likely to have been baked into the crypto hardware. I accepted the analysis, but realized I had been looking at only one end of the cable. The sender must know `LC128` too. I asked AI to inventory the firmware of HDCP source devices and look for a route to discovering `LC128`.

While it is less common to connect a mobile phone to an external monitor, phones usually have the ability to use HDCP. The agent found a promising **OnePlus 7 Pro, model GM1915**, running an Android 11 build from April 2022. The code of a [TEE application](https://en.wikipedia.org/wiki/Trusted_execution_environment) named `dxhdcp2` visibly loads the value of `LC128` and XORs it with the session key. This was my best candidate at the time, so I bought a used OnePlus from eBay.

To interact with the TEE application, I needed root access. The device could be unlocked from the menu, but the TEE application detected the rooted state and refused to run. I restored it to the locked state and asked my agent to get root via an n-day instead. The agent adapted a **CVE-2023-33107** GPU driver exploit and got root in about 5.5 hours, all without intervention.

Even with root, I could not simply dump secure-world memory. The agent found a more interesting route: a `VerifyFile` command in the `dxhdcp2` TEE application. Its normal-world wrapper, named `DxProvisioning_VerifyBufferAgainsSfsFile`, has approximately this signature:

```c
uint32_t DxProvisioning_VerifyBufferAgainsSfsFile(
    void *session, const char *filename,
    const void *expected, uint32_t length);
```

The protected file’s TEE path is `/persist/data/dxhdcp2/dxhdcp2/lc128.dat`. The command reads the caller-selected number of bytes from that file and reports whether they match the supplied buffer. That makes the length an oracle for each prefix. In the sketch below, `VerifyFile` abbreviates the wrapper name. After finding a matching first guess `b0`, I could extend it one byte at a time:

```lua
VerifyFile(session, "lc128.dat", [guess0],             1)  → try 0..255 until match; call it b0
VerifyFile(session, "lc128.dat", [b0, guess1],         2)  → try 0..255 until match; call it b1
VerifyFile(session, "lc128.dat", [b0, b1, guess2],     3)  → repeat through byte 16
```

Each position took at most 256 guesses. I obtained the value of `LC128`!

## The LC128 constant was in the firmware after all

Having the correct answer, I was able to verify whether the earlier AI assessment was correct. With the 16 bytes in hand, I asked the agent to search the monitor firmware corpus again. The exact constant appeared in **627 distinct firmware files**. In **262** of those, the complete DCP public key sat immediately after it. The key was there the whole time, we just failed to detect it.

I then asked my agent to find code references to the value. In an LG 27GN950 firmware image, the agent found an AEON loop that reads the constant and XORs it with the session key, one byte at a time. The relevant decoded instructions are below. `0xA144F8` is the runtime address of the embedded 16-byte `LC128`. `r4` is the byte index, from zero through fifteen.

![Binary Ninja AEON instruction graph showing the LG 27GN950 loop that loads LC128 and XORs it with the session key](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0679d800551077f8.png)

Once the agent implemented AEON instruction lifting for Binary Ninja, I could easily get a decompilation of the same LG 27GN950 loop. It shows each content-key byte being written as the corresponding session-key byte XORed with `LC128`:

![Binary Ninja decompilation of the LG 27GN950 loop showing content\_key\[i\] assigned the session key byte XOR LC128\[i\]](https://binary.ninja/blog/images/hdcp-2x/aeon-lc128-decompilation.png)

I don’t blame AI for not finding `LC128` in the firmware. Confirming it after the fact is easier than discovering it in the first place. Arguably, the lack of good disassembler/decompiler support for the AEON R2 ISA also contributed to it.

I have made the [Binary Ninja plugin](https://github.com/xusheng6/aeon-r2-architecture) for AEON R2 architecutre available on GitHub.

## Building the receiver

Now that I had both the private keys and `LC128`, I was ready to test them. I initially thought something like a Raspberry Pi would suffice since it has an HDMI port. However, I quickly learned that I needed HDMI input, and an SBC usually only has HDMI output. With a bit of searching, I found an AMD/Xilinx ZCU104 development board with the needed HDMI input. A new one costs $1,678 and has an eight-week lead time; thankfully I found a cheaper used board on eBay.

Just load the keys and the job is done, right? Nope. Although the board already has HDCP IP, AMD’s [documentation](https://docs.amd.com/r/en-US/pg351-v-hdmi-rxss1/License-Type) says its use requires a license that AMD only gives to [HDCP adopters](https://www.digital-cp.com/licensee-list). This is not just signed paperwork; it is a license file the code actually checks for. This meant I couldn’t use it.

But I wasn’t bothered – the underlying FPGA hardware was still available, and I just asked my agent to “implement HDCP in FPGA from scratch.” The agent took that on, spending many iterations on FPGA logic, receiver software, simulation, synthesis, timing, and captures. It was a substantial effort and took more than 24 hours of wall time, but at the end of the day, it worked!

Eventually the board authenticated with my MacBook Pro using recovered receiver identities. All 12 leaked HDCP private keys work. More importantly, it captured the encrypted HDMI pixels and decrypted them using the recovered `LC128`. For a recognizable test, I played Blender’s [*Sintel*](https://durian.blender.org/download/) through a Widevine test player in Chrome and recorded frames from the ZCU104. The protected media would normally be blacked out in a regular screenshot.

![A 1920×1080 Sintel frame captured and decrypted by the ZCU104, with Chrome still visible](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/01de4cfd21a38873.jpg)

*Sintel* is released under [Creative Commons Attribution 3.0](https://durian.blender.org/sharing/), © Blender Foundation.

I also confirmed that the setup could capture Netflix video at 4K (3840 × 2160) when I played it in Safari, but we’ll skip that out of an abundance of caution.

## Timeline (selected)

| Date (EST) | From | To  | Note |
| --- | --- | --- | --- |
| 2026-10-10 | Xusheng | DCP | Initial report submitted covering multiple monitor vendors |
| 2026-10-10 | Xusheng | Pixio/LG/ASUS/MSI | Initial report |
| 2026-10-12 | Xusheng | Lightware | Initial report |
| 2026-10-12 | Pixio | Xusheng | Notified that report forwarded internally |
| 2026-10-12 | DCP | Xusheng | Acknowledged report and forwarded to legal and compliance teams |
| 2026-10-12 | Xusheng | Harman / JBL | Initial report |
| 2026-10-13 | Harman / JBL | Xusheng | Requested technical details |
| 2026-10-13 | Xusheng | Harman / JBL | Confirmed full technical details were already provided in initial report |
| 2026-10-13 | LG Electronics | Xusheng | Requested firmware download sources and extraction steps |
| 2026-10-14 | Pixio | Xusheng | Acknowledged report, pulled firmware downloads, and asked about timeline |
| 2026-10-14 | Xusheng | LG Electronics | Provided download URLs, file hashes, offsets, and extraction steps |
| 2026-10-22 | LG Electronics | Xusheng | Assessed keys as unused default data and claimed low risk |
| 2026-10-29 | Xusheng | LG Electronics | Asked for clarification on vendor’s key exposure stance |
| 2026-10-30 | Pixio | Xusheng | Verified handshake capture and proposed solution |
| 2026-11-11 | LG Electronics | Xusheng | Stated production keys are separate, agreed to protect default keys |
| 2026-11-11 | Xusheng | LG Electronics | Reported 3rd exposed key in firmware |
| 2026-11-12 | Xusheng | Samsung | Security report submitted with three exposed keys and live handshake capture data |
| 2026-11-16 | Pixio | Xusheng | Confirmed vulnerability and planned solution |
| 2026-11-25 | LG Electronics | Xusheng | Confirmed vulnerability and planned solution |
| 2026-12-08 | Xusheng | LG Electronics | Reported new exploit dumping active key on monitor firmware |
| 2026-12-09 | Xusheng | DCP | Notified licensing authority of upcoming technical research blog post |

## What happens next?

HDCP has a mechanism for exactly this situation. Its [specification](https://www.digital-cp.com/sites/default/files/specifications/HDCP%20Interface%20Independent%20Adaptation%20Specification%20Rev2_3.pdf#page=69) says DCP can put a compromised receiver identity on a revocation list, which the video source checks during authentication. When I checked DCP’s published [HDCP 2.x revocation message](https://www.digital-cp.com/sites/default/files/resources/HDCP2.SRM), it contained no revoked receiver IDs. It appears the revocation mechanism has never been used before.

Getting an updated list to every source is another challenge. HDCP calls the signed list a *system renewability message* (SRM), and the specification says it can travel with protected content. However, an embedded or rarely updated source may not receive a new SRM promptly, and the HDCP implementation may live deep in its firmware or hardware. Distribution is less direct than updating a browser or operating system.

Even if revocation reaches those sources, it creates a problem for legitimate monitors using a leaked identity: they could lose protected playback – they would no longer work with macOS, and they wouldn’t be able to play Netflix videos. A vendor can provision a new identity securely in newly manufactured units, but replacing one in monitors already in customers’ hands is much harder. Note that replacement involves delivering a new private key, not merely a public certificate. Simply shipping the replacement private key in another downloadable firmware image would let anyone extract it again.

This also made me think about what a secure design would require. Keeping the private key out of public firmware is only the first step. In one firmware image I analyzed, the update process had only CRC32 checks and no signature verification. If a device accepted attacker-modified firmware *and* that firmware could read its private key, the attacker might be able to make the monitor reveal the key, for example through its display or HDMI interface. A sound design needs authenticated updates and a key that ordinary firmware cannot export, with a protected path for using it.

The scale of a leak matters too. If each device had its own secret, a compromise would not affect the vendor’s whole fleet. Building and operating secure provisioning at that scale costs money and engineering effort, which may be especially hard for low-cost displays. I would not be surprised if failures like these eventually prompted an HDCP 3.x redesign that addresses shared secrets and the difficulty of revoking deployed devices. As of December 2026, it is also past time to use something more secure than RSA-1024, especially with all of the chatter about upcoming AI-cryptographic-doom.

Make sure to check back for the follow-up post where we’ll dig into other mechanisms we’ve since discovered that also allow discovery of the keys when they are not in the firmware.
