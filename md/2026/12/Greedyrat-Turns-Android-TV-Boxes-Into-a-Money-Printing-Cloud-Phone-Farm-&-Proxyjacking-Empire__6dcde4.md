---
title: Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire
source: https://blog.xlab.qianxin.com/greedyrat-turns-android-tv-boxes-into-a-money-printing-cloud-phone-farm-proxyjacking-empire/
source_host: blog.xlab.qianxin.com
clip_date: 2026-12-07T13:01:00+08:00
trace_id: bed7fb40-2164-418a-8ce2-ef5b9113f8d0
content_hash: c0bf75e41594d6cb7c0c0bc721b4162da49d13b253f093811afc70d32dae6e11
status: synced
tags:
  - 恶意样本
  - 风控对抗
series: null
feed_source: 奇安信XLab·僵尸网络逆向
ai_summary: XLab 发现名为 GreedyRat 的 Golang 僵尸网络，把约 45 万安卓电视盒子变为可出租的代理和云手机资源农场，累计获利超 200 万元人民币。
ai_summary_style: key-points
images_status:
  total: 34
  succeeded: 34
  failed_urls: []
notion_page_id: 42f75244-d011-81e7-a538-ee41c9b57f38
ioc:
  cves: []
  cwes: []
  hashes:
    - 006fece581e0f7bcda30cf662d96e092
    - 018a3721541d468479898024cd8cfcb4
    - 046c07a326c3082e2bb55646f9b974d3
    - 098f6cc681c16c20b5193a7b0fd71787
    - 146361fa6cfe223075a27c6042ff6af9
    - 1854049810505dcb195db370dc009413
    - 193181003a68a00b15b5c374096030c3
    - 1d6b6bc611b801b0e3c647e5027bd9bf
    - 1db2b8ba7460b55ebea8920d2814b7bf
    - 2069d6ebaf6a251e11051c567a419e04
    - 2382f609b909114c0d296d5a0d67c90e
    - 34ec448ef683d06f2713dbb97c0d98bb
    - 3efc4ac4029f4f97a8ba17ce4f76973f
    - 438fd3e4cac34ec2a42d78b3819f70bc
    - 45ee3caf8a79f326e2f5f76c0f5281bb
    - 4789f655e4601d9ca8aeaa02108e8f89
    - 48133dc0d27b85acc095417862ad43cd
    - 54ff9dbeb34986dbec3fe1359c7ea51e
    - 5efb9fcaa809bab39d9e0e0845f9913a
    - 60381886d84b71cc0b36a52dd65a2691
    - 625538a22c61716c30f2b85aca9bea2d
    - 64ee0deade44193f41115b3de292b47b
    - 67dcd12526c5de4ab827ff89878147ec
    - 6bbc6e975670a6505fa0eeac25ecc592
    - 75e6a3776941451a708466cdf1427953
    - 8cb1fec9ed703da04081606176036a1e
    - 8e60afea37eb4a8f3c12421fa3b36c07
    - 92ecc57d3a87ac7640084cafcac6eed3
    - 94e296261b1226c575e618047bbf1b80
    - 98c858fdedc7f042a620288b27ad70d2
    - 9a33dac2952da554cbc5231152fe2408aff3b9176bfd1fad92414764602cc4db
    - 9a3dc263fdc3f8be651a649b9b47067a
    - 9bf7549c1b67c9ae241e2363ad5b6a1d
    - 9f2be0086f44fc39aa142b2ed074ba45
    - a05bb20423c25131ca4c8d4f322f94a8
    - a82c2625b3320397b1affc34ac02c89c
    - ace611a43de1a9a49fcbfcf7c806dab1
    - b21ff935ca3cbd6c804a88910f3c7796
    - b302b67f310b489c9e4ce41e20b150d5
    - b4d36fb0858fedda7413779e9f714be3
    - b6585a910889d484b9a5a594bafca17d
    - b7b548e1abec0784f6b2d480a7db26b4
    - b8c3fbbd95771252955b9de3f9861ce3
    - baf451864e657ffbda8a2a45c45f775b
    - bea5c5b0da0d8a004162f045bcf1b108
    - c11404284954899f9eb1e143d6dccf48
    - c1804a8d3445fb23e9b91fde941027fa
    - cb179cd018c041348be41cd19c82bf40
    - cbdcd80c8c8785339c8186c4bca81414
    - d3f2e5a937ebd02a676ef386657100d3
    - d555dbab9da61921641fc5e6ca337f7d
    - d774c5f0f9b457b23cd802901d04256c
    - dcb065bc9754c1334796d985680214de
    - ef007965ee0a0523e9d852aab171631c
    - f49955bb22a0dd9315d5dc84a47f9f4a
    - f7ee480a643f869e00a67e8d61d5890a
  domains:
    - a.linesso.com
    - a.linksox.com
    - ab.goldsdk.com
    - aibigdatausa.com
    - dfa.tg56789.com
    - i.sdklabs.net
    - iot.pansy.pw
    - nas-lh.com
    - oss.aibigdatausa.com
    - s.aibigdatausa.com
    - y.linesdks.com
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> XLab 发现名为 GreedyRat 的 Golang 僵尸网络，把约 45 万安卓电视盒子变为可出租的代理和云手机资源农场，累计获利超 200 万元人民币。
> 
> - **规模与时间线：** 2026 年 9 月单账号观测到全球活跃感染节点超 45 万、97.9% 为住宅 IP，累计采集 66 万 MAC；C2 域名 `iot.pansy[.]pw` 最早 2022 年 11 月解析，推断潜伏至少 4 年。
> - **变现方式：** 每台设备植入 6–8 个（共 15 种）带宽共享 SDK（Pawns.app、Repocket、Honeygain 等），单价约 $0.20/GB；单账号 8 个月赚 1.15 BTC（约 56 万元），7 个钱包合计约 3 BTC。
> - **云手机能力：** 通过 QEMU 与 Docker+Redroid 双路线在真实设备内虚拟安卓实例，配合 cellc 与 `build.simulation.cellXXX.prop` 伪造 MAC/IMEI/AndroidID 等指纹，支持无障碍服务注入 JS 做自动化养号。
> - **技术特征：** Downloader 用硬编码 ECDSA 公钥验签 JSON 配置后下载主程序；主程序经 MQTT（`38.46.222.130:1884`，弱口令 mqtt/2d4c3b504ce79c05）接收 24 条明文指令，用 chroot+挂载命名空间+tmpfs 分槽部署 SDK 并自愈重启。
> - **传播与处置：** 感染渠道之一是官方固件升级（如 A95X_F3_AIR），2026 年 11 月 9 日核心基础设施 `aibigdatausa` 已被接管，但攻击者仍可经升级通道重新下发 C2。

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d4effdc6762346d.png)

On July 14, 2026, the **XLab Cyber Threat Insight and Analysis System** captured a suspicious ELF sample named "daemon12138". Our investigation began with an unusually conspicuous piece of network infrastructure embedded in the sample: `aibigdatausa[.]com`. Not only did the domain show query volumes in the tens of millions in DNS telemetry, its external popularity had also placed it in Cloudflare's global Top 20K. Its composition (ai, bigdata, usa) was distinctive as well, clearly riding the current AI and big data wave. The convergence of these three signals on a single domain drew our attention to the scale and nature of the activity behind it. Our analysis confirmed that the ELF sample is a new type of botnet targeting Android Box devices, one that turns large numbers of compromised Android Boxes into a commercialized, distributed network resource infrastructure. Unlike traditional botnets, it embeds the official SDKs of commercial bandwidth monetization platforms such as Pawns and Repocket, feeding residential network resources obtained without device owners' authorization into a mature traffic trading ecosystem. It also offers residential proxies and **cloud phone services** to outside customers, **forming a multi-channel resource monetization system**. Because it greedily stuffs 6–8 monetization SDKs into every compromised device, we named this threat **GreedyRat**.

Over 4 months of tracking, we captured 8 email addresses that GreedyRat had registered on bandwidth monetization platforms and used the platforms' statistics to quantify the scale of infection. Taking September 28, 2026 as an example, there were **more than 450,000 active infected nodes worldwide**, 97.9% of which had residential IPs, and **we have collected more than 660,000 MAC addresses in total**. Infected devices include TV box models such as the T95MAX, T95N, MXQ PRO, A95X F3, and HK1 RBOX, as well as the hy320 projector (TXCZ firmware).

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/153980b7f8706c88.jpg)

Using the characteristics of the first sample as leads, we carried out an in-depth source-tracing analysis and uncovered more related samples and infrastructure. The earliest activity of the in-the-wild samples captured so far dates back to August 2023, but XLab's PassiveDNS data shows that the C2 domain they use, `iot.pansy[.]pw`, began resolving as early as November 2022. **We therefore infer that GreedyRat has been lurking and active for at least 4 years.**

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d482aabf154986f8.png)

We classify GreedyRat as a new type of botnet because it differs from traditional samples in both its monetization model and its functionality. In terms of monetization, GreedyRat implants bandwidth-sharing programs at scale to carry out proxyjacking. We believe the industry has underestimated the revenue that such "low technical barrier" monetization can generate: once the number of compromised devices reaches a certain level, the financial return is considerable. Take the Pawns.app platform as an example: in just 8 months, from January 23 to September 7, 2026, a single account earned 1.15 BTC, equivalent to about RMB 560,000, or an average of about RMB 70,000 per month. Given that GreedyRat implants 6–8 similar monetization SDKs in parallel on each compromised device, a linear estimate at the same level of revenue, combined with other channels such as ad clicking, residential proxies, and gray-market cloud phone services, puts the attackers' monthly income on the order of RMB 500,000. Across the associated accounts we continuously monitor, cumulative observed revenue has exceeded RMB 2 million.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/52a390bb57f6ed0d.png)

GreedyRat also goes beyond traditional botnets in functionality: in addition to common features such as proxy forwarding, DDoS, and ad click fraud, it supports cloud phones via two technical approaches, QEMU and Docker. Attackers can deliver customized images or Android build property files to virtualize a phone inside an infected device, serving underground activities such as promotion abuse, fake engagement and review manipulation, account farming, and financial fraud. This is **the first time the industry has observed a cloud phone farm being built on a massive number of compromised real devices**.

On November 9, 2026, We partnered with relevant agencies, and they successfully took over a core infrastructure asset, **aibigdatausa**. The attackers temporarily lost control, which mitigated the harm from GreedyRat to some extent. **But the fight is far from over**: one of GreedyRat's important infection vectors is the Android box upgrade channel, so the attackers can update their C2 at any time, push new samples through the upgrade channel, and regain control of the devices. Given that mainstream security vendors have yet to recognize GreedyRat as a threat, and that detection rates for its samples and infrastructure are extremely low, we decided to write this article to share intelligence with the security community and help protect cybersecurity together.

## Multi-Channel Monetization System

GreedyRat's most direct means of monetization is abusing commercial SDKs such as Pawns and Repocket to plug victims' network resources into a mature, market-based trading system, selling their network bandwidth without the device owners' knowledge. In effect, this turns large numbers of infected Android Boxes into distributed digital assets that continuously generate revenue.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fdd9c0a658a7a9fb.png)

Such platforms have become quite popular in recent years. They claim to let users earn "passive income", but their business is essentially a residential proxy network. In total, we captured the following 15 different proxy SDKs, with an average of 6 to 8 implanted on each infected device.

| Bitping | EarnFM | Honeygain | Pawns.app |
| --- | --- | --- | --- |
| repocket | Packetsdk | castarsdk | onlinesdk |
| traffmonetizer | speedshare | Infatica SDK | Geonode SDK |
| Antgain | mystnoeds | bridge-edge |     |

The platforms use the network bandwidth of compromised devices through the SDKs and quote $0.20 per 1 GB of traffic. Although the unit price is low, once the number of devices reaches a certain scale, the revenue from this low-barrier form of monetization is considerable.

For example, in July 2026, 100,000 nodes on the pawns platform generated $4,500 in one month.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/94dce30718feb2c8.jpg)

For example, from July to October 2026, three months of revenue on the repocket platform exceeded $20,000.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/270721862afff391.png)

The cumulative revenue of the associated accounts we continuously monitor has exceeded RMB 2 million, most of which has been withdrawn in Bitcoin. Currently, the 7 wallets controlled by the GreedyRat gang hold about 3 BTC in total.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/18dbf48df358bae3.png)

GreedyRat supports both cloud phones and proxy forwarding. Attackers typically resell such capabilities to downstream underground groups, but our analysis of GreedyRat's infrastructure revealed that this gang chose a different path: it has productized its proxy and cloud phone capabilities and offers them directly to customers for profit. This means that the gang not only controls the infected devices but has also built its own complete chain from capability packaging and customer engagement to service delivery, running the botnet itself as a sustainable "business" rather than acting merely as a capability supplier.

-   Proxy website: `https[:]//s.aibigdatausa[.]com`  

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb48d5a25652fb1d.png)
    
-   Cloud phone service: `http[:]//149.28.91[.]84:80`  

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eb3c29c57cf6c0cb.png)
    

Even more notably, the gang operates its own Android box sales platform, with a blunt and brazen selling point: "Other people's boxes only cost you money; our boxes make you money." Selling box hardware brings in a profit while also allowing GreedyRat to be preinstalled on devices at the source, killing two birds with one stone.

-   Box product service: `https[:]//nas-lh[.]com`  

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b4f6500b8d322b0a.png)
    

## Scale and Distribution

We do not yet have an accurate figure for the scale of GreedyRat infections, as the 450,000 nodes mentioned above were observed from a single account only. On this basis, we conservatively characterize it for now as **a botnet with more than 100,000 daily active nodes**. Its infections have spread across the globe, and the top 10 countries by DNS requests are:  
Brazil 19.4%, South Africa 7.5%, Colombia 6.3%, Venezuela 5.3%, Argentina 5.2%, Spain 4.4%, United States 4.2%, Ecuador 4.1%, Uzbekistan 3.1%, Chile 2.5%.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/33eecf2d47eedbd3.png)

Interestingly, the United States does not rank near the top in number of infections, yet it ranks first in bandwidth contributed, and the corresponding revenue is also far ahead. This is consistent with the current state of the residential and mobile proxy IP market: US IPs are usually among the most expensive and most sought-after categories. They have higher success rates in scenarios such as account registration, ad verification, and risk control evasion, so their revenue per unit is significantly higher than that of other regions.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2b374ea42c8f089a.png)

## Devices and Propagation Channels

Through open-source intelligence, we confirmed that one of GreedyRat's propagation channels is the official upgrade channel. In 2025, a user on `XDA Forums` found that their A95X F3 Air device would automatically download the firmware upgrade package `A95X_F3_AIR_M-9.0.0-202502281521`, which contained the daemon12138 sample. We have not yet reproduced this process, so for now we cannot determine whether the vendor's server was compromised or the vendor itself is operating GreedyRat.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/374bc40e8927dece.png)

The A95X is not the only infected device. Through command tracking, we captured a batch of the attackers' accounts on traffic monetization platforms. The statistics on the pawns.app platform include not only totals and IPs but also a unique DeviceName field, which is in fact the device's MAC address.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/11bece6cb8444bff.jpg)

We collected a total of 660,000 MAC addresses through the platform API. The first 3 bytes of a MAC address are the Organizationally Unique Identifier (OUI). Our OUI statistics show that 83.4% of the MAC addresses are concentrated in the top 4 OUIs. The OUIs ranked 2nd to 4th can all be mapped to specific vendors. Although the top-ranked OUI cannot be traced to a vendor, based on [VOLZA global import and export trade data](https://www.volza.com/p/digital/hsn-code-8517620099/export-data/exports-from-hong-kong/?ref=blog.xlab.qianxin.com), we can determine that it belongs to Android box devices.

| Count | OUI |
| --- | --- |
| 204044 | c4:2a:fe |
| 172043 | cc:f3:05 |
| 126259 | 00:1a:79 |
| 48408 | 68:1d:ef |

The OUI of the A95X F3 Air device mentioned above is precisely the 4th-ranked 68:1d:ef. Combining this with images posted by users, we confirmed infection cases on TV box models such as the T95MAX, T95N, MXQ PRO, A95X F3, and HK1 RBOX, as well as the hy320 projector (TXCZ firmware). Android box users can check whether their device's MAC address belongs to the 4 OUIs listed above. If it does, and the device often lags for no apparent reason, they should be vigilant and use the technical intelligence in this article to further determine whether it is infected with GreedyRat.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9b2a8eea5b6326d6.jpg)

> XLab note:  
> It should be noted that this does not mean the vendors corresponding to these OUIs are involved in GreedyRat. ODM/OEM contract manufacturing and white-label sales are widespread in the box industry. An OUI only points to the registrant of the address block, and there are often multiple layers of separation between it and the actual device brand, manufacturer, and final usage scenario. OUI ownership should therefore not be directly equated with a vendor's knowledge of or participation in malicious activity.

## Technical Analysis

The samples captured so far fall into two categories: the Downloader and GreedyRat itself. The Downloader, as its name suggests, is responsible for downloading and executing GreedyRat. GreedyRat is a new type of botnet targeting Android systems that implants monetization SDKs at scale and supports ad click fraud, proxy forwarding, DDoS, remote command execution, APK installation, cloud phones, and other functions.

## Downloader Analysis

The Downloader samples captured so far can be divided into 3 different channels: david_v1, huang15T_v1, and huang15T_v2. Their functionality is in fact identical. The following analysis focuses mainly on huang15T_v2, whose basic information is as follows:

```
MD5: 45ee3caf8a79f326e2f5f76c0f5281bb
Magic: ELF 32-bit LSB shared object, ARM, version 1 (SYSV), dynamically linked (uses shared libs), stripped
Channel: huang15T_v2
```

The core flow of the Downloader is as follows: it first assembles the download URL, then uses curl to fetch the configuration file, extracts GreedyRat's download address from the configuration, and finally downloads and executes GreedyRat.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2ac079069cd1c32e.png)

To ensure that the configuration file is legitimate, a public key in hexadecimal format is hardcoded in the Downloader. It proceeds to the next download step only after the signature is verified.

```
3059301306072a8648ce3d020106082a8648ce3d03010703420004427adb501ec5ce6310b4b7c38cbb24cc4f3b2167afa12692ce049c51335fb4fa8a695242c10ab9629453d7027907ba2363a2813ff55b7308faeb3e588e27f345

```

Taking https\[:\] [//s.aibigdatausa](https://s.aibigdatausa/) \[.\]com/manifests/huang15T_v2-arm.json as an example, in the configuration file the urls field is GreedyRat's download address, the sha256 field is GreedyRat's hash, and the sig field is the digital signature of the configuration file.

```json


{
  "channel": "huang15T_v2",
  "exp": 2106707588,
  "sha256": "9a33dac2952da554cbc5231152fe2408aff3b9176bfd1fad92414764602cc4db",
  "urls": [
    "https[:]//oss.aibigdatausa[.]com/ray/ray-arm-huang15T_v2"
  ],
  "sig": "MEQCIAEYQr5xJq2nrk6pzXEytMpthcPM83/8Op8Xd08APtgeAiAN/E5l2PwRNahq+Sv0c5TA6xmTbQqSaCBtsTwsObnrZA=="
}

```

## GreedyRat Analysis

The GreedyRat downloaded by the above Downloader is version 1238, which is obfuscated and not easy to analyze. We found that a sample from December 16, 2025, version 1199, is very close to 1238 in functionality, so the following analysis focuses mainly on it.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1bc1babca80f1242.png)

The basic information of the sample is as follows:

```
MD5: 1db2b8ba7460b55ebea8920d2814b7bf
Magic: ELF 32-bit LSB shared object, ARM, version 1 (SYSV), dynamically linked (uses shared libs), stripped
Channel: huangliu_v2
Version: 1199
```

Greedyrat is a botnet written in Golang that targets Android systems. Given its cloud phone capabilities, it can be regarded as a group control client.

When run without arguments, it downloads the latest version of the same channel from the remote server, saves it as `/data/adb/prebuilt/binary`, and starts it in cloudPhone mode. The download address has the format `https://oss.aibigdatausa[.]com/ray/ray-arm-{channel}`.

So far, the following 11 channels have been found.

| baymax | david | huangliu | ota |
| --- | --- | --- | --- |
| rose | rundmax | huang15T | evelyn |
| laoz3528 | hcy3528 | hcy3576 |     |

When started with arguments, it supports modes such as cell, client, cloudPhone32, vmPhone, and dockerVmPhone. Except for dockerVmPhone, which goes through the main_run_dockerVmPhone function, all modes enter main_run_client. The two have similar responsibilities: both start SOCKS5 and HTTP proxies, periodically collect device fingerprints and network location and report them to the remote server, and establish MQTT communication with the C2 `38.46.222.130:1884`, waiting to execute the commands it issues.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3484c81b33a1735b.png)

The main difference is that main_run_client deploys monetization SDKs through wg_dhcp_client_mqtt_RunHideSh, while main_run_dockerVmPhone initializes the Docker environment through main_dockerInit. Below, we dissect the implementation details of Greedyrat from 3 aspects: `SDK deployment for monetization, cloud phone, and network communication`.

| main_run_client | main_run_dockerVmPhone |
| --- | --- |
| wg_dhcp_client_mqtt_InitGermany  <br>**wg_dhcp_client_mqtt_RunHideSh**  <br>wg_proxy_http_StartHttpProxy  <br>wg_dhcp_client_socks5_InitSocks5Client  <br>main_startHeartbeat | wg_dhcp_client_mqtt_InitGermany  <br>**main_dockerInit**  <br>wg_proxy_http_StartHttpProxy  <br>wg_dhcp_client_socks5_InitSocks5Client  <br>main_startHeartbeat |

#### ① SDK Deployment for Monetization

wg_dhcp_client_mqtt_RunHideSh is the entry point for Greedyrat's monetization SDK deployment and scheduling,

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9cf34477a0e9048d.png)

It requests the "HidConfig" configuration file from the remote server, the structure of which is as follows:

| JSON Field | Go Field | Purpose |
| --- | --- | --- |
| `hide` | `Hide string` | Download URL of the hidden main program |
| `hideMd5` | `HideMd5 string` | MD5 checksum for the main program |
| `hideMain` | `HideMain bool` | Whether to hide the main program (possibly controls renaming/disguising/deleting) |
| `runSh` | `RunSh []HideRunSh` | List of hidden services to start |
| `dnsFlag` | `DnsFlag bool` | Whether to enable custom DNS (used together with `hideString.dns`) |

Here, runSh is an array pointing to the various monetization SDKs, and its structure is as follows:

| JSON Field | Go Field | Purpose |
| --- | --- | --- |
| `accountId` | `AccountId string` | C2-side account/task identifier |
| `downloadUrl` | `DownloadUrl string` | Download URL of the service tar package |
| `md5` | `Md5 string` | MD5 checksum for the tar package |
| `runType` | `RunType string` | Slot number, mapped to `systemServer<runType>` |
| `macFlag` | `MacFlag bool` | Whether to use MAC address as the device identifier |
| `logFlag` | `LogFlag bool` | Whether to enable additional logging for this service |
| `buildVersion` | `BuildVersion string` | Build version of the service |
| `hideString` | `HideString string` | Embedded JSON config describing how to extract/start the service |
| `save` | `Save bool` | Whether to persist the service (false = re-fetch on restart) |

Taking an actual captured configuration file fragment as an example, Greedyrat downloads the monetization loader (main_32) and the monetization SDK (inf_v7) according to the configuration, deploys each SDK to an independent systemServer (11) slot, starts and guards the corresponding service, and cleans up slots no longer in use, **thereby achieving remote orchestration and self-healing of multiple services on a single device**.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/075dc8678f1a881e.png)

The whole process can be summarized as follows:

-   Fetch the configuration: send a GET request with channel + deviceID to https\[:\] [//s.aibigdatausa](https://s.aibigdatausa/) \[.\]com/ipfly/api/getHideSh to obtain **HidConfig**
    
-   Download the main program: download hide to /data/adb/prebuilt/main, verifying it with hideMd5
    
-   Start services slot by slot: iterate over runSh and start a goroutine (runAutoHidShByType) for each entry, assigned to the systemServer<type> slot by runType. It is responsible for downloading/extracting the tar, writing.lock and buildVersion, starting a child process with./main reading hideString, and, after the process exits, guarding it by restarting it after a random backoff of 10–20 minutes.
    
-   Clean up unused slots: remove the runType values that appear in runSh from the fixed slot list ("1".."12", etc.) and delete the unused /data/adb/prebuilt/nc/systemServerN directories to keep the environment clean.
    

To maximize revenue, each time a compromised device requests HidConfig, the configuration returned by the server contains 6–8 monetization SDKs, squeezing as much bandwidth as possible out of the device.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/43ef68b0b081db0a.png)

The SDKs we captured belong to the following 15 platforms. Among them, **castarsdk, packetsdk, earnFM, and Honeygain, marked with \*, have already been listed as enforcement targets in the industry**. Beyond these, the most suspicious is onlinesdk, which may become the next target.

| Bitping | EarnFM\* | Honeygain\* | Pawns.app |
| --- | --- | --- | --- |
| repocket | Packetsdk\* | castarsdk\* | onlinesdk? |
| traffmonetizer | speedshare | Infatica SDK | Geonode SDK |
| Antgain | mystnoeds | bridge-edge |     |

The monetization SDKs are launched by the loader (main_32/64). It reads home, plat, pass, dns, aes, bin, start, jar, extra, and env from the hideString field of runsh, verifies the password 123456, and then assembles the chroot root home/plat. It continues only if.lock exists (the slot is activated);

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49a7aee69dc05b92.png)

it then isolates the namespace using unshare(CLONE_NEWNS) + private mounts, mounts /proc, /sys, and /dev under the root, performs chroot + chdir("/"), and writes /etc/resolv.conf according to the configuration. If an AesKey is present, it reads the encrypted Bin, AES-decrypts it to /app/ on tmpfs, and applies chmod 0755; finally, it starts the service with syscall.Exec (if there is no key, Bin is executed directly).

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fb394571435aaa8f.png)

The figure below shows the network connections of our test device after it was infected with GreedyRat. As can be seen, a large number of monetization SDKs are running under the process name systemServerN.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a29f83a5bb00f128.png)

In summary, for the gang behind GreedyRat, profiting through monetization SDKs is undoubtedly one of its core businesses. To this end, it designed a multi-service deployment architecture that is **driven by HidConfig and uses lightweight per-slot containerization**. Under this architecture, the C2 only needs to deliver the URL and MD5 of each service's tar package, and the client automatically downloads and verifies it, then extracts it to the specified systemServerN slot by runType. The design achieves lightweight isolation through chroot and mount namespace, writes the decrypted program to a tmpfs in-memory disk, and starts it directly through syscall.Exec. This mechanism not only supports dynamically adding and removing services by device or account but also automatically cleans up idle slots. While improving deployment flexibility, it makes static analysis more difficult and reduces the risk of its persistence being detected.

#### ② Network Communication

wg_dhcp_client_mqtt_InitGermany is the entry point for GreedyRat's communication with the C2,

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/334ec5363dce19a3.png)

Its core job is to establish a connection with the C2 server and start the subsequent message processing loop. The specific steps are as follows:

1.  **Establish a connection**: call `new_mqtt_germany_client` to connect to the C2 server (`38.46.222.130:1884`), generate a client ID (device identifier), and set parameters such as the heartbeat.
2.  **Subscribe to topics**: after connecting successfully, subscribe to two Topics, `devices/all` (broadcast to all) and `devices/<device ID>` (unicast commands), and get ready to receive commands.
3.  **Register a callback**: deliver received messages to an internal channel.
4.  **Start background tasks**: after the call completes, start two goroutines, responsible for command execution and result reporting respectively.
    -   Take MQTT messages from the channel and hand them to `message_germany_handler`, which parses them and executes the specific `Action` (such as creating a cloud phone, or starting and stopping adbd).
    -   Send `MqttResponse` receipts, returning the execution results to the C2.

Greedyrat's C2 communication is based on the MQTT protocol and uses a hardcoded username and password, `mqtt` and `2d4c3b504ce79c05` respectively.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/94c79a3ce38e1fdd.png)

Commands are transmitted in plaintext and specified by the action field. For example, the command in the figure below is "reloadScript".

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b8d46a0ea3510894.png)

The message_germany_handler function is responsible for parsing and executing the specific Action. Greedyrat supports a total of 24 different commands.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac2fc0ec15647720.png)

| Command | Description |
| --- | --- |
| `hello` | Heartbeat/ping to check connectivity and device status. |
| `update` | Kills the daemon process and initiates an update/restart sequence. |
| `quit` | Cleans up VM images/files, kills the daemon, and terminates the client process. |
| `openAdb` | Enables remote debugging (`start adbd`). |
| `closeAdb` | Disables remote debugging (`stop adbd`). |
| `listnetworks` | Queries and reports local network interfaces. |
| `port_reverse` | Establishes a reverse port forwarding or tunneling connection. |
| `apk` | Installs a generic APK on the host device. |
| `cmd` | Executes a specified shell command on the host device. |
| `installApk` | Downloads a hardcoded APK and silently installs it, then reports success. |
| `installApkNew` | Downloads an APK from a C2-provided URL and silently installs it. |
| `removeApkNew` | Silently uninstalls a specified APK package. |
| `uninstallApk` | Uninstalls a hardcoded package (`com.setting.service`) and reports back to C2. |
| `run-vm` | Spawns a QEMU virtual machine (using `qemu-system-aarch64`, `.qcow2`, etc.). |
| `run-vm-tag` | Starts a tagged QEMU virtual machine. |
| `run-vm-tag-and-remove` | Starts a QEMU VM, applies a tag, and cleans up temporary files. |
| `run-bridge-vm` | Starts a bridged virtual machine for network intercommunication. |
| `updateImg` | Updates the virtual machine image. |
| `zerotierReset` | Cleans up ZeroTier files and resets the virtual network service. |
| `reloadScript` | Cancels the current hidden shell config and triggers a fresh payload download. |
| `runshLong` | Collects file info from `/data/adb/prebuilt` and reports it to the C2 via HTTP. |
| `cmdNew` | Creates a new CloudPhone (Android container) instance. |
| `cc` | DDoS |
| `cloudPhone` | Main control command for CloudPhone operations. |

We began receiving commands on August 21, 2026, but have received no new commands since October 20. Unfortunately, during the nearly two-month active period, most of the commands received were repetitive operations such as killall -9 systemServer7;reloadScript, with no special commands of substantive analytical value or advanced functionality.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fed082e6ea11a080.png)

#### ③ Cloud Phone Functionality

Among the many commands supported by Greedyrat, cloudPhone is undoubtedly the most worthy of study. It is a highly integrated module for running multiple cloud phone instances and controlling them automatically: through the underlying customized container technology (cellc) or a Redroid Docker environment, it can virtualize multiple isolated Android instances on a single Android host. It supports not only creating, starting, stopping, and destroying containers and silently installing APKs, but also, by means of accessibility service injection and JavaScript script execution, automated UI operations inside cloud phones and group control of web pages. This module is **the core component with which underground gangs carry out large-scale idle farming, fake engagement, and business monetization**.

Supported functions

| Sub-Command | Description |
| --- | --- |
| `cmd` | Executes arbitrary shell commands in the environment and returns the output and exit code. |
| `create` | Creates and initializes a new CloudPhone instance. |
| `restart` | Restarts the CloudPhone instance. |
| `start` | Starts the CloudPhone container, including copying the necessary binary (`cpBinary`) into the container. |
| `stop` | Stops the running CloudPhone container. |
| `drop` | Destroys and removes the CloudPhone container. |
| `reInit` | Re-initializes the CloudPhone environment. |
| `installApk` | Disables Android package verification via `settings`, then silently installs an APK. |
| `unInstallApk` | Uninstalls a specified APK package. |
| `js` | Injects and executes a JavaScript script using Android's accessibility service, then closes the browser. |
| `jsAlone` | Executes a standalone JavaScript script via the accessibility service. |
| `chromeSetting` | Configures the Chrome environment, starts the accessibility service, and polls `127.0.0.1:65532/status` before executing a JS script. |
| `dockerCreate` | Initializes the Docker environment by downloading an APK, running `AppProcess`, creating an `ext4.img`, and writing the device ID. |
| `imageDocker` | Imports a Docker image (`redroid_2025_05_16.tar`) by downloading, verifying its MD5, and triggering `image_import`. |
| `startDocker` | Starts the Redroid Docker container with specific GPU, network, and hardware parameters, and mounts required binaries. |
| `stopDocker` | Stops the running Docker container. |
| `refreshMvSetting` | Refreshes the CloudPhone settings (returns `ok`). |

Two related sets of technologies are used in cloudphone, as follows. Judging from the code, their paths are related (for example, startDocker mounts files into a cell-style directory), but whether they are nested, used side by side, or chosen according to the scenario cannot be fully determined for now, because we did not capture the cellc binary.

-   Docker + Redroid: responsible for downloading, importing, and starting the Android system image, providing a complete Android runtime environment.

| entity | downloadurl |
| --- | --- |
| docker | [https://oss.aibigdatausa](https://oss.aibigdatausa/?ref=blog.xlab.qianxin.com) \[.\]com/runapk/app.apk |
| redroid | [https://sh.aibigdatausa](https://sh.aibigdatausa/?ref=blog.xlab.qianxin.com) \[.\]com/redroid_2025_05_16.tar |

app.apk(MD5: 3efc4ac4029f4f97a8ba17ce4f76973f) imports the docker environment through the `org.happy12138` package. The gang behind Greedyrat seems to have a special fondness for the number 12138.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb5467f0b89063b1.png)

-   cellc: responsible for managing the lifecycle of cloud phones. It starts or stops specific instances through the cellc start/stop commands and maintains /data/cells/cellXXX and its writable layer directory, achieving data isolation and independent configuration among multiple cloud phones.

| entity | downloadurl |
| --- | --- |
| cellc | Unknow |
| build.simulation.cell%s.prop | Unknow |

build.simulation.cellXXX.prop is the device spoofing configuration file dedicated to each cloud phone instance, downloaded and written by the program when an instance is created or reset. The file stores the forged device information of the instance (such as MAC, IMEI, Android ID, WiFi SSID, battery level, and latitude and longitude), which is used to override the real device properties at startup, achieving device fingerprint isolation among multiple instances. Although we did not capture the relevant file, a user on the [4pda forum](https://4pda.to/forum/index.php?showtopic=1076564&st=240&ref=blog.xlab.qianxin.com#entry130421904) posted some of the settings, which show that Greedyrat once used the properties of a Xiaomi phone to create a cloud phone.

```toml
ro.custommade.deviceinfo.brand=Xiaomi 
ro.custommade.deviceinfo.build.MANUFACTURER=Xiaomi
ro.custommade.deviceinfo.netinfo.f157h=89860081191835762507,中国移动,89860118841702789626,中国联通, 89860118841705992680,中国联通,898600220917F0010015,中国移动
ro.custommade.prop.ro.bootimage.build.fingerprint=Xiaomi/grus/grus:9/PKQ1.181121.001/V10.2.3.0.PFBCNXM:user/release-keys 
persist.ro.custommade.deviceinfo.androidid=1e88e4a06aaae3f1 
persist.ro.custommade.deviceinfo.imei=862427044466359 
persist.ro.custommade.deviceinfo.cdid=862427044466359 
persist.ro.custommade.deviceinfo.wifi.ssid=SW-AP 
persist.ro.custommade.deviceinfo.mac=D8:CE:3A:CE:5D:D5 
persist.ro.custommade.deviceinfo.batteryLevel=80 
persist.ro.custommade.lo.latitude=30.537568333333336 
persist.ro.custommade.lo.longitude=114.3504 
persist.ro.custommade.lo.altitude=-12.7 
persist.ro.custommade.lo.bearing=344.61 
persist.ro.custommade.lo.angle=15    
```

## Additional Findings

## Unknown Infrastructure

The Codomain system developed by XLab is an analysis tool based on DNS co-occurrence technology. It can monitor and analyze co-occurrence relationships between domains and thereby discover potentially malicious domains or attack activity. With this system, we found that the domain daem12138\[.\]com, registered on October 16, 2026, is associated with s.aibigdatausa\[.\]com. The composition of the domain is clearly related to "daemon12138". Although no related samples have been captured so far, we can still attribute it to GreedyRat's infrastructure with 80% confidence.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/144ea24cef403ade.png)

## Telegram Backdoor

While expanding our analysis from pansy.pw, we found a Telegram APK(MD5:2069d6ebaf6a251e11051c567a419e04) containing malicious code, which downloads an additional payload, `xmws.apk`, from `https://oss.pansy[.]pw`, then loads and executes it.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/711f5e98a6c62e8d.png)

  
xmws.apk(MD5:b7b548e1abec0784f6b2d480a7db26b4) is a backdoor that uses a new C2, `dfa.tg56789[.]com`.

![Greedyrat Turns Android TV Boxes Into a Money-Printing Cloud Phone Farm & Proxyjacking Empire](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d114ff3306dccdf3.png)

## Conclusion

The emergence of GreedyRat marks the evolution of botnets targeting Android Boxes from traditional "attack tools" to "commercialized distributed resource infrastructure". Its core characteristic is that, on a foundation of compromised devices at scale, it carries out proxyjacking by abusing commercial bandwidth monetization SDKs, while building a cloud phone farm via the dual technical approaches of QEMU and Docker, turning massive numbers of real devices into underground computing power that can be delivered to customers. On top of this, it layers services such as ad clicking and residential proxies, building a multi-channel, sustainable underground monetization system.

As for the state of the confrontation, although the core infrastructure aibigdatausa has been taken over, the attackers can still regain control by relying on the Android box upgrade channel. Mainstream security vendors currently lack sufficient recognition of this threat, and detection rates for its samples and infrastructure are extremely low, so the harm is far from eliminated.

Accordingly, we recommend a coordinated response by all parties. Law enforcement agencies should open investigations and pursue cross-border cooperation on the GreedyRat gang's C2 infrastructure, monetization accounts, and wallet fund flows, and crack down in accordance with the law on its large-scale hijacking and illegal monetization. ISPs and network service providers should **shut down, seal, and preserve** the C2 domains, IPs, and cloud phone service endpoints disclosed in this report, **as material for future research into the underground ecosystem and for tracing the flow of funds and resources**. Monetization platforms should establish device-side abuse detection. We also remind users to check whether their device's MAC address belongs to the OUIs mentioned above. The "monetization first, win by scale" form of threat that GreedyRat represents deserves continued attention.

The above is the main body of the intelligence we currently have on the GreedyRat botnet. Some sensitive information, such as **email addresses, wallets, and the complete MAC list**, is not being made public for now. We welcome CERTs (Computer Emergency Response Teams) and law enforcement agencies of all countries to contact us, share intelligence and visibility, and work together to counter this cyber threat. If you are interested in our research or have more leads, please contact us via the [X platform](https://x.com/Xlab_qax?ref=blog.xlab.qianxin.com).

## IOC

#### Downloader Samples

```
98c858fdedc7f042a620288b27ad70d2
046c07a326c3082e2bb55646f9b974d3
45ee3caf8a79f326e2f5f76c0f5281bb    
```

#### Greedyrat Samples

```

Normal Samples

c1804a8d3445fb23e9b91fde941027fa
f49955bb22a0dd9315d5dc84a47f9f4a
a05bb20423c25131ca4c8d4f322f94a8
146361fa6cfe223075a27c6042ff6af9
6bbc6e975670a6505fa0eeac25ecc592
b8c3fbbd95771252955b9de3f9861ce3
018a3721541d468479898024cd8cfcb4
54ff9dbeb34986dbec3fe1359c7ea51e
5efb9fcaa809bab39d9e0e0845f9913a
1db2b8ba7460b55ebea8920d2814b7bf
1854049810505dcb195db370dc009413


Obfucated Samples

2382f609b909114c0d296d5a0d67c90e
cbdcd80c8c8785339c8186c4bca81414
34ec448ef683d06f2713dbb97c0d98bb
dcb065bc9754c1334796d985680214de
b6585a910889d484b9a5a594bafca17d
92ecc57d3a87ac7640084cafcac6eed3 
d555dbab9da61921641fc5e6ca337f7d
8cb1fec9ed703da04081606176036a1e
4789f655e4601d9ca8aeaa02108e8f89
b21ff935ca3cbd6c804a88910f3c7796
64ee0deade44193f41115b3de292b47b    
```

#### SDK Related Samples

```
f7ee480a643f869e00a67e8d61d5890a  main_32
098f6cc681c16c20b5193a7b0fd71787  main_64
    
193181003a68a00b15b5c374096030c3  ant_start
ace611a43de1a9a49fcbfcf7c806dab1  earnfm_start
94e296261b1226c575e618047bbf1b80  geonode_start
60381886d84b71cc0b36a52dd65a2691  honey_start
a82c2625b3320397b1affc34ac02c89c  inf_start
9f2be0086f44fc39aa142b2ed074ba45  moon_start
c11404284954899f9eb1e143d6dccf48  myst_start
d3f2e5a937ebd02a676ef386657100d3  onlink_start
d774c5f0f9b457b23cd802901d04256c  pawns_start
ef007965ee0a0523e9d852aab171631c  tr_start 
    
    
9a3dc263fdc3f8be651a649b9b47067a  ant_v7.tar
9bf7549c1b67c9ae241e2363ad5b6a1d  bitping.tar
b302b67f310b489c9e4ce41e20b150d5  earnfm_v7.tar
8e60afea37eb4a8f3c12421fa3b36c07  geonode_arm64.tar
48133dc0d27b85acc095417862ad43cd  honey_v7.tar
75e6a3776941451a708466cdf1427953  inf_v7.tar
625538a22c61716c30f2b85aca9bea2d  moon_arm.tar
1d6b6bc611b801b0e3c647e5027bd9bf  myst_v7.tar
bea5c5b0da0d8a004162f045bcf1b108  onlink_arm.tar
baf451864e657ffbda8a2a45c45f775b  pawns_v7.tar
b4d36fb0858fedda7413779e9f714be3  tr_arm32v7.tar    
```

#### Prsistence Sript

```
006fece581e0f7bcda30cf662d96e092    
```

#### APK

```
3efc4ac4029f4f97a8ba17ce4f76973f *app.apk
67dcd12526c5de4ab827ff89878147ec *service.apk
b7b548e1abec0784f6b2d480a7db26b4 *xmws.apk
    
```

#### MQTT C2

```
38.46.222[.130:1884
38.147.107[.119:1883
iot.pansy[.pw:1883
emqx.supbox[.net:1883
```

#### Telegram C2

```
dfa.tg56789[.]com    
```

#### Reporter IP

```
158.247[.212.209
```

#### Cldouphone Admin Pannel

```
149.28[.91.84    
```

#### Domain

```
ipfly.supbox[.xyz
dhcp.pansy[.pw    
paimon.alldata[.cc
jp.videoyyy[.com
cp.ketts[.online
r2.supbox[.net    
pub-438fd3e4cac34ec2a42d78b3819f70bc.r2[.dev
pub-cb179cd018c041348be41cd19c82bf40.r2[.dev    
location.pansy[.pw
```

#### SDK Downloader URL

```bash
https://oss.aibigdatausa[.]com/test4/honey_v7.tar
https://oss.aibigdatausa[.]com/test11/on_v7.tar
https://oss.aibigdatausa[.]com/test11/inf_v7.tar
https://oss.aibigdatausa[.]com/test6/moon_arm.tar
https://oss.aibigdatausa[.]com/20261029/earnfm_v7.tar
https://oss.aibigdatausa[.]com/20261103/tr_arm32v7.tar
https://oss.aibigdatausa[.]com/test5/tr_arm32v7.tar
https://oss.aibigdatausa[.]com/test9/earnfm_v7.tar
https://oss.aibigdatausa[.]com/test11/cas_arm.tar
https://oss.aibigdatausa[.]com/test14/repocket_v7.tar
https://ota.aibigdatausa[.]com/test11/myst_v7.tar
https://oss.aibigdatausa[.]com/test6/moon_arm64.tar
https://oss.aibigdatausa[.]com/test11/inf_arm64.tar
https://oss.aibigdatausa[.]com/test11/on_arm64.tar
https://oss.aibigdatausa[.]com/test11/cas_arm64.tar
https://oss.aibigdatausa[.]com/test4/honey_arm64.tar
https://oss.aibigdatausa[.]com/20261009/bridge-edge_arm64.tar
https://oss.aibigdatausa[.]com/20261009/bridge-edge_v7.tar
https://oss.aibigdatausa[.]com/test5/tr_arm64v8.tar
https://oss.aibigdatausa[.]com/20261014/geonode_v7.tar
https://oss.aibigdatausa[.]com/test9/pawns_arm64.tar
https://oss.aibigdatausa[.]com/test9/earnfm_arm64.tar
https://oss.aibigdatausa[.]com/20261029/earnfm_arm64.tar
https://oss.aibigdatausa[.]com/20261014/geonode_arm64.tar
https://oss.aibigdatausa[.]com/20261103/tr_arm64v8.tar
https://oss.aibigdatausa[.]com/20260923/bridge-edge_arm64.tar
https://oss.aibigdatausa[.]com/20261004/bridge-edge_arm64.tar
https://oss.aibigdatausa[.]com/hide/ant_arm64.tar
https://oss.aibigdatausa[.]com/hide/repocket_arm64.tar
https://oss.aibigdatausa[.]com/test14/repocket_arm64.tar

```

#### onlinesdk

```css
a.linesso[.]com/loadon
y.linesdks[.]com/loadon
i.sdklabs[.]net/loadon
ab.goldsdk[.]com/loadon
a.linksox[.]com/loadon    
```
