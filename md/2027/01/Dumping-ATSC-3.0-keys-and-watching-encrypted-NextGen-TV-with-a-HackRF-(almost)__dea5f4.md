---
title: Dumping ATSC 3.0 keys and watching encrypted NextGen TV with a HackRF (almost)
source: https://xusheng.dev/posts/atsc3-hackrf/
source_host: xusheng.dev
clip_date: 2027-01-01T10:04:06+08:00
trace_id: d7d32a9e-6994-4ae6-b741-845dfcabc974
content_hash: 9cb56b7e0a6375fd321f8a52dc471bf86fc11475844adf9ffe641328483c7146
status: synced
tags:
  - 广播加密
  - ATSC 3.0
series: null
feed_source: Xusheng Li·Windows/软件逆向
ai_summary: "**作者利用 Android 漏洞取得 root 权限，从预置的离线组许可证中解出 192 个 ATSC 3.0 权益密钥，再用 HackRF 从空口信号一路解调到解码播放，但无法维持连续直播。**"
ai_summary_style: key-points:weak
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 44875244-d011-813f-ae16-de165e43279d
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> **作者利用 Android 漏洞取得 root 权限，从预置的离线组许可证中解出 192 个 ATSC 3.0 权益密钥，再用 HackRF 从空口信号一路解调到解码播放，但无法维持连续直播。**
> 
> - **切入原因：** 作者因 HDCP 2.x 研究收到一条 Reddit 评论“下一个公共服务是 ATSC 3.0 密钥”，开始研究 NextGen TV 的 DRM 实现。
> - **广播版 Widevine 方案：** 发射端向所有接收机广播同一信号，接收机无需每次联网申请许可证；ADTH 盒子自带 24 份离线组许可证，每份含 8 个加密权益密钥，共 192 个密钥 ID，换台时无需请求许可。
> - **凭据封装：** TEE 安全存储中的 ATSC 私有凭据名为 `widevineatscprivatecert`，配置路径标为 `WIDEVINE_ATSC_PRIVATE_CERT`，启动时以包装形式存入 `atsccert.bin`；作者确认索尼电视与 GTMEDIA X1 固件里的 192 个 ID 完全一致，但包装密文因厂商而异。
> - **ADTH 路线与限制：** 作者将调用者 UUID 替换为白名单值后，TEE 的 Widevine TA 命令返回了 128 字节明文 keybox（已用 Google 配置服务器验证），但该 keybox 并非解锁 ATSC 私有凭据的密钥，相关操作依赖 TEE 内的另一个设备级密钥，未能取出。
> - **突破口：** 另一台可 root 的 ATSC 3.0 电视上，未攻破 TEE 就解密了 ATSC 私有记录；用于打开 TEE 配置记录的 AES 密钥已在公开 GitHub 密钥列表中，最终解开全部 192 个明文权益密钥并通过认证校验。
> - **交叉验证：** GTMEDIA 固件附带的加密测试片段（约 2 秒、来自 *Mathis Court*）被其中一个密钥成功解密。
> - **HackRF 实验：** 因本地无 ATSC 3.0 电台，作者三次驱车 1 小时前往奥兰多，搭建从采样、解调、纠错、封包恢复、媒体组装到解密播放的链路；三天后能恢复可播放的音视频，但性能不足以支撑不间断直播，因此标题用“almost”。

I stumbled across ATSC 3.0 almost by accident and ended up dumping 192 entitlement keys and building a HackRF setup that could receive, decode, and decrypt encrypted broadcasts.

## How I got into ATSC 3.0

Soon after my [HDCP 2.x work got published](https://binary.ninja/2026/12/10/breaking-hdcp-2x-keys-in-the-firmware.html), someone left a [Reddit comment](https://www.reddit.com/r/technology/comments/1yk6vyi/comment/19u33g4rrncn7/) that stuck with me:

> ATSC 3.0 keys next would be a public service.

I had never heard of ATSC 3.0. Honestly, I don’t watch TV these days. But the comment made me curious.

I learned that [ATSC 3.0](https://en.wikipedia.org/wiki/ATSC_3.0), marketed as NextGen TV, is the newer over-the-air television standard intended to succeed ATSC 1.0. It supports better video and audio, and it can also *encrypt* broadcasts. Encryption has become a point of contention. Broadcasters have called for a [faster transition and a tuner requirement](https://www.nab.org/documents/newsRoom/pressRelease.asp?id=7162). They point to better reception, emergency alerts, and content protection. [Consumer groups](https://publicknowledge.org/public-knowledge-urges-fcc-to-ensure-consumers-dont-bear-cost-of-next-gen-tv/) and [device makers](https://www.tvtechnology.com/news/silicondust-urges-fcc-to-do-away-with-drm-rules-for-atsc-3-0-programming) worry about recording, device compatibility, and access to free broadcasts. The [FCC’s rulemaking](https://docs.fcc.gov/public/attachments/FCC-25-72A1.pdf) addresses both the tuner mandate and encryption. ATSC 3.0 signals already reach many people, but the full transition from ATSC 1.0 has been slow, partly because of the DRM dispute.

I don’t have a strong position for or against DRM here. I just wanted to understand how this implementation worked.

## How does Widevine work in broadcast?

The receivers I studied used [Widevine](https://developers.google.com/widevine/drm/overview), the DRM system used by many streaming services. When you watch something on Netflix, for example, your device asks a license server for permission to play it. The server returns a license with encrypted keys. The device’s Widevine implementation uses credentials protected by its trusted execution environment (TEE) to unwrap those keys and decrypt the media. At Widevine Level 1, these sensitive operations stay inside the TEE. Streaming works this way because the device can ask the server for a license.

Broadcast TV is one way. The transmitter sends the same signal to everyone, including TVs without an internet connection. It cannot prepare a separate license each time someone changes channels. At first I couldn’t see how Widevine Level 1 fit into that arrangement.

I bought an [ADTH NextGen TV box](https://adth.com/adth-and-tolka-awarded-first-certification-as-nextgen-tv-upgrade-accessory-receiver/) running Android and used a known Android vulnerability to get root. Its files supplied the missing piece: the box came with 24 offline group licenses. Each contained eight encrypted *entitlement keys*, for 192 key IDs in all. The receiver didn’t need to request a license when changing channels because the licenses were already there.

The licenses were preloaded, but opening them still required a protected credential. The TEE’s secure-storage inventory called the ATSC private credential `widevineatscprivatecert`; the provisioning path labeled it `WIDEVINE_ATSC_PRIVATE_CERT`. At startup, the box obtained a wrapped ATSC credential and saved it in `atsccert.bin`. Android root could read the file, but the credential inside remained wrapped.

After opening a group license, the receiver has the entitlements it needs for broadcast. The signal carries encrypted video and audio, along with an encrypted *content key* for that program. The receiver finds the matching entitlement by key ID, uses it to unlock the content key, and then decrypts the media. Every authorized receiver can follow that path using the same broadcast signal.

I also downloaded firmware for other devices that support encrypted ATSC 3.0, including a Sony TV and a GTMEDIA X1. All 192 entitlement *IDs* matched those in the ADTH files. The wrapped session keys and encrypted entitlement fields, however, differed. It looked as though each vendor had its own encrypted package for the same set of entitlements.

SiliconDust recently added [encrypted ATSC 3.0 playback through HDHomeRun](https://forum.silicondust.com/forum/viewtopic.php?p=411014). That’s interesting progress, but it does not bypass the DRM: the HDHomeRun passes the protected stream to a compatible TV or Android box such as ADTH, which handles decryption.

## Widevine L1 key isn’t enough

I thought the next step would be to extract the receiver’s Widevine L1 keybox. My AI agent found a surprisingly easy way to do it on the ADTH box. The Widevine trusted application had a command that returned the plaintext keybox to an authorized caller, but its caller check relied on a UUID supplied through the normal-world TEE driver. With root and kernel module control, we substituted an allowed caller UUID. A read that had been denied now returned the 128-byte keybox. We checked its format and checksum and compared its fields with the device’s ordinary Widevine API outputs.

![Redacted screenshot of the extracted ADTH Widevine L1 keybox](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/c7ff3d2ddcc79181.png)

I thought the ATSC credential would follow. It didn’t. The keybox was real, and I tested it against Google’s provisioning server, but it wasn’t what unwrapped the ATSC private credential. That operation depended on another device-level secret inside the TEE. My agent and I tried other approaches and made some progress, but we could not get that secret out of the ADTH box.

## An early Christmas gift

After a few days with the ADTH box, I bought an ATSC 3.0-capable TV that I thought might be easier to root. Once it arrived, I set it up and had my agent adapt another existing Android exploit. It got root. I then gave the agent a goal: recover the ATSC 3.0 keys. I went to sleep.

On Christmas Eve morning, I checked the agent’s output and found that it had decrypted the ATSC private record. It hadn’t needed to compromise the TEE. An AES key that opened the staged TEE provisioning record was already in a [public GitHub key list](https://github.com/n0stal6ic/MStarToKeybox/blob/main/keys.txt).

The recovered private key unwrapped the session keys in all 24 group licenses. Their authentication checks passed, and we recovered all 192 plaintext entitlement keys. I got my Christmas present a day early.

![Redacted screenshot of the decrypted ATSC 3.0 entitlement records](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/a4d9817beb5b050c.png)

The GTMEDIA firmware also shipped an encrypted ATSC 3.0 test video. One of the recovered entitlement keys decrypted its roughly two-second segment, producing video from *Mathis Court*. That gave me confidence the key worked beyond the TV it came from.

## Taking a HackRF to Orlando

I could have stopped there or used the ADTH box as the tuner. I wanted to see the whole path from radio signal to picture, so I used a HackRF and decoded and decrypted the broadcast on my MacBook Pro. There is no ATSC 3.0 station where I live, so each field test meant an hour’s drive to Orlando.

My AI agent built a receiver that took HackRF samples through ATSC 3.0 demodulation, error correction, packet recovery, media assembly, decryption, and playback. It took more work than I expected. Across three days of efforts, I recovered playable video and audio from encrypted broadcasts.

![HackRF and MacBook Pro during the Orlando field test, with the video picture removed and the 27 logo retained](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2027/01/362c92d25436eb54.webp)

*AI-edited field photo; the program image was removed.*

The receiver could not yet maintain an uninterrupted live program because of its performance. That’s the *almost* in the title. By the third day, I was tired of the drive and decided against a fourth trip. I’m convinced I can get continuous playback working with more optimization and a few more tokens, but I don’t want to spend my entire holiday on it.

## The broadcast key problem

Broadcast receivers need a way to obtain the keys that decrypt a program, even when the signal is encrypted. That gives an attacker a place to look for those keys. As ATSC 3.0 spreads, there will always be a vendor with loose security, making shared entitlements hard to keep secret. Once exposed, replacing them across receivers and broadcasts would be a major hassle. Is it really worthwhile to have DRM in broadcast TV?
