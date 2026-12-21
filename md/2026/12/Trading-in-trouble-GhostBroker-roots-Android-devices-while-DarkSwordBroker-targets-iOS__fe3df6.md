---
title: "Trading in trouble: GhostBroker roots Android devices while DarkSwordBroker targets iOS"
source: https://www.eset.com/blog/en/research/trading-trouble-ghostbroker-roots-android-devices-darkswordbroker-targets-ios/
source_host: www.eset.com
clip_date: 2026-12-22T01:15:54+08:00
trace_id: f20a53ab-06b2-4e3d-87e5-a3005d86dfb6
content_hash: cb72d5877d087b54a27522e2118cf1cfce3ed9943f46a6c66712037113d8f545
status: imaged
tags: []
series: null
feed_source: ESET WeLiveSecurity
ai_summary: null
ai_summary_style: null
images_status:
  total: 9
  succeeded: 9
  failed_urls: []
notion_page_id: null
ioc:
  cves:
    - CVE-2025-43520
    - CVE-2026-43284
    - CVE-2026-43499
  cwes: []
  hashes:
    - 59e5a9a65f5d4051fd2ff4b8c54df638a2dd967c
    - 73ae318221cc6b5bb3c872c700f173cf4c6d1bf9
  domains: []
  tools: []
  techniques: []
---

What appears to be an opportunity to grow your investments may instead give cybercriminals control of your smartphone. While investigating AuroraEx, a fraudulent online investment platform, ESET researchers discovered two previously undocumented mobile malware families, which we’ve named GhostBroker (for Android) and DarkSwordBroker (for iOS).

GhostBroker comes bundled with 133 exploit profiles targeting various device models, firmware builds, and kernel versions, including those of recent flagship smartphones. Following successful kernel exploitation, the malware obtains root privileges, allowing it to enable several of Android’s sensitive functionalities without requiring additional interaction from the victim.

Interestingly, GhostBroker misuses two legitimate, publicly available tools: scrcpy to live-stream the contents of the victim’s screen – a technique we first observed in TZRat Android malware – and a modified version of the open-source vitRemote project to remotely interact with the device, performing taps, swipes, key presses, and entering text, among other actions.

The same website also distributes DarkSwordBroker (detected by ESET as iOS/DarkSwordBroker.A), masquerading as a free VPN app named AuraTunnel. Both apps repurpose publicly available exploits to compromise devices and attempt to steal funds. DarkSwordBroker tries to collect keychain data following kernel exploitation and targets the data containers of more than 150 cryptocurrency wallet apps using either kernel exploitation or an alternative sandbox escape.

Notably, both malware families incorporate relatively recent exploitation research: GhostBroker was distributed before the publication of the November 2026 Android Security Bulletin, while DarkSwordBroker reuses a keychain-decryption component documented in October 2026.

> **Key points of this blogpost:**
> 
> -   GhostBroker is a previously undocumented Android malware family distributed directly from the website of AuroraEx, a fraudulent cryptocurrency investment platform that we believe is part of a pig-butchering scam designed to lure victims into investing and to prevent withdrawals.
> -   GhostBroker contains 133 exploit profiles targeting various device configurations, including recent models from Samsung, Google, vivo/iQOO, OPPO, Xiaomi, Redmi, and OnePlus.
> -   The malware exploits two local privilege escalation vulnerabilities – CVE-2026-43499 (GhostLock) and CVE-2026-43284 (Dirty Frag) – to obtain temporary root access, which needs to be regained following a device reboot. To the best of our knowledge, GhostBroker is the first publicly documented Android malware observed in the wild to incorporate an exploit targeting GhostLock.
> -   Following successful exploitation, GhostBroker enables its accessibility service, device administrator privileges, and screen-capture functionality without the victim’s approval – misusing scrcpy for screen mirroring and a modified version of vitRemote for remote control.
> -   The same website distributes DarkSwordBroker, iOS malware masquerading as a free VPN app named AuraTunnel. It incorporates a kernel exploit associated with DarkSword and a modified keychain-decryption component from P7 DarkSword, and targets keychain data and the data containers of more than 150 cryptocurrency wallet apps.

We assess that the campaign is financially motivated and that the distribution of GhostBroker started at the end of October 2026, although the investment platform had already been operating for considerably longer. We believe that AuroraEx is part of a fraudulent cryptocurrency investment scheme commonly referred to as pig butchering. With these malicious apps, however, the threat actors could potentially gain access to funds beyond those deposited into the fraudulent investment platform.

The Android app, detected by ESET as Android/GhostBroker, has never been available on Google Play. As an App Defense Alliance partner, we nevertheless shared our findings with Google. Android users are automatically protected against known versions of this malware by [Google Play Protect](https://support.google.com/googleplay/answer/2812853?hl=en), which is enabled by default on Android devices with Google Play services.

## Victimology

Given the limited number of detections in our telemetry and the invitation-only nature of the AuroraEx investment platform, we believe that the campaign may be relatively targeted, with potential victims approached individually through social engineering rather than via indiscriminate malware distribution.

The Chinese-language elements identified in the campaign, including the user interface of the malicious iOS app, suggest that Chinese-speaking users may be among the primary targets of the scam, with its operators subsequently expanding their activities to target Western victims. However, we were unable to establish the geographical distribution or number of victims.

## Campaign overview

On November 2 nd, 2026, we discovered a malicious Android app on VirusTotal, where it had first been submitted on October 30 th, 2026. The app masquerades as an investment app named AuroraEx and is signed with a unique developer certificate created on October 20 th, 2026.

Further investigation led us to the GhostBroker distribution website – auroraex\[.\]info, shown in Figure 1 – which offers the malicious Android application package (APK) file for download at auroraex\[.\]info/media/android.apk.

![Figure 1. AuroraEx website distributing the malicious Android and iOS apps](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e82118664f6983d0.png "Figure 1. AuroraEx website distributing the malicious Android and iOS apps")

Figure 1. AuroraEx website distributing the malicious Android and iOS apps

The website also offers the malicious iOS app, AuraTunnel, for download as an IPA file, but provides no installation instructions. We discuss its possible installation methods in the *[iOS DarkSwordBroker analysis](<#iOS DarkSwordBroker analysis>)* section. Our earliest recorded appearance of the iOS sample dates to October 29 th, 2026, the day app availability was announced on the AuroraEx platform.

### Investment platform

AuroraEx presents itself as an online trading platform offering investment opportunities in cryptocurrencies, foreign exchange (forex), commodities, and precious metals.

The investment platform predates the distribution of GhostBroker by more than a year. According to WHOIS records, the auroraex\[.\]info domain was registered on April 3 rd, 2025, while the earliest announcement we retrieved from the platform dates back to May 19 th, 2025.

A screenshot available on [archive.org](https://web.archive.org/web/20250717043208/http:/auroraex.info/) shows that the website was active at least as early as July 2025. Note the absence of the Download option in Figure 2 compared to Figure 1, suggesting that the platform was initially accessible exclusively via web browser.

![Figure 2. AuroraEx website in February 2026](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/33321845f427a250.png "Figure 2. AuroraEx website in February 2026, prior to the introduction of the mobile app download option")

Figure 2. AuroraEx website in February 2026, prior to the introduction of the mobile app download option

Introduced in October 2026, the Android app essentially acts as a thin client – an app that displays the investment website rather than implementing the trading functionality itself. However, as we explain later in this blogpost, this is not its only functionality.

#### Registration and deposits

During our investigation of the AuroraEx platform, we discovered that registering a regular account requires a promotion code, suggesting that registration is by invitation only. This is not uncommon among fraudulent investment platforms, where potential victims are approached via social media or messaging apps and persuaded to invest their funds. Without a valid promotion code, we were unable to register a regular account and fully explore the platform’s functionality.

However, the Android app allows users to create a demo account, enabling us to examine some of the platform’s functionality. In the demo account, the only deposit method we identified was Tether (USDT), a cryptocurrency commonly referred to as a stablecoin because its value is intended to remain pegged to that of the US dollar. The interface offers no direct fiat currency deposit option, instead instructing users to deposit USDT via the TRON blockchain (TRC-20), as shown in Figure 3.

![Figure 3. AuroraEx deposit interface requesting USDT via the TRON blockchain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e490d580c36c41cd.png)

Figure 3. AuroraEx deposit interface requesting USDT via the TRON blockchain

Cryptocurrency transactions generally cannot be reversed by the sender once confirmed on the blockchain. Although USDT transactions on the TRON blockchain can be traced using publicly available tools such as [TRONSCAN](https://tronscan.org/), identifying the individuals controlling the receiving wallets and recovering the transferred funds can be considerably more difficult.

While the scope of the AuroraEx investment scam remains unknown, the requirement for a promotion code may limit the number of potential victims.

#### (Il)legitimacy of the investment platform

At the bottom of its website, AuroraEx displays a Money Services Business (MSB) registration number: these are issued by the US Financial Crimes Enforcement Network ([FinCEN](https://www.fincen.gov/)). Although the number appears to be genuine, MSB registration does not authorize a company to operate as a forex broker in the United States. In fact, [FinCEN explicitly states](https://www.fincen.gov/msb-registration-web-site/) that inclusion in its registry does not constitute government endorsement or certification of a business’s legitimacy.

On October 19 th, 2025, [BrokersView](https://www.fastbull.com/brokersview/brokers/auroraex), a platform providing information about forex brokers, published its assessment of AuroraEx. While it confirmed that the MSB registration number was assigned to AuroraEx Limited, it could not find the company registered with the US [National Futures Association](https://www.nfa.futures.org/) (NFA), a self-regulatory organization overseeing the US derivatives industry, including retail forex trading.

BrokersView concluded that AuroraEx appears to be a scam – an assessment predating the distribution of GhostBroker and DarkSwordBroker by approximately a year.

#### AuroraEx announcements

During our investigation, we discovered that announcements published by the operators of AuroraEx could be retrieved via the platform’s publicly accessible application programming interface (API) at api.auroraex\[.\]top/api/v1/site/gonggao (gonggao means announcement in Chinese).

The earliest retrieved announcement, dated May 19 th, 2025, suggests that the platform was already operating at that time. The announcements provide additional insight into its operation, including:

-   Mandatory identity verification, also referred to as Know Your Customer (KYC), requiring users to submit photographs of identity documents and, in some cases, videos of themselves holding these documents.
-   Changes to cryptocurrency deposit and withdrawal procedures, including the replacement of previously assigned USDT deposit addresses.
-   Repeated suspensions of withdrawals, attributed to maintenance, system upgrades, or security concerns.
-   The introduction of, and subsequent upgrades to, an alleged AI-powered trading system.
-   An upcoming event named the AuroraEX 2027 Global User Summit.
-   Alleged cyberattacks resulting in financial losses.
-   The introduction of mobile apps and the announced discontinuation of the web version.

All retrieved announcements are provided in *[Appendix A](<#Appendix A>).*

Following an alleged optimization of the platform’s AI smart recognition system, for example, users were informed that they had been assigned new cryptocurrency deposit addresses. Their withdrawal addresses had reportedly also been reset, requiring users to register their wallet addresses again, with withdrawal attempts being automatically rejected in the meantime.

In an announcement published on October 13 th, 2026, the operators claimed that the AuroraEX 2027 Global User Summit would take place in Bangkok, Thailand, in January 2027 and attract approximately 10,000 attendees. However, we were unable to find any independent information corroborating the event and believe that it is fictitious, announced as part of the scam to lend credibility to the investment platform.

#### Transition from web to mobile

Of particular interest are the announcements revealing how the operators attempted to persuade users to install their mobile apps.

On October 14 th, 2026, the operators announced the upcoming release of their app on both Google Play and the App Store. Then less than two weeks later, on October 26 th, they claimed that a hacker attack had resulted in losses associated with the platform’s alleged AI-powered trading system, prompting the suspension of withdrawals. However, the operators reassured users that they had backups of the platform’s data and that users would not ultimately lose their funds.

In a subsequent announcement, the operators claimed that the hackers had carried out a retaliatory attack following an unsuccessful attempt to steal users’ funds. As a solution, they announced that they were upgrading the platform to a dedicated mobile app, which would supposedly eliminate the risk of further attacks. The app was to be made available directly from the AuroraEx website within 72 hours.

On October 29 th, the operators announced that the app was available for download directly from their website rather than from the official app stores, as originally announced. The announcement also instructed users to contact customer support if they encountered difficulties downloading or installing the app.

The following day, allegedly due to concerns regarding the security of users’ funds, the operators announced the discontinuation of the web version. When attempting to log in via a web browser, users are/were presented with the announcement shown in Figure 4.

![Figure 4. Announcement instructing AuroraEx users to install the mobile app](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4e27776b15a7ff23.png)

Figure 4. Announcement instructing AuroraEx users to install the mobile app following the announced discontinuation of the web version

After installing the Android or iOS app, users were instructed to contact customer support and provide additional information to recover their account data before they could resume trading and withdrawing funds.

Interestingly, although the announcement stated that the web version would be shut down at midnight that day, we saw the same announcement on three consecutive days, with the website still accessible.

We believe that the alleged security incidents, suspension of withdrawals, and announced discontinuation of the web version were most likely pretexts to persuade users to install one of the malicious apps by making its installation appear necessary to regain access to their funds.

#### Timeline of the mobile malware campaign

Although AuroraEx appears to have been operating since at least May 2025, we assess with medium confidence that the distribution of GhostBroker started at the end of October 2026, based on the following observations:

-   The validity period of the signing certificate used to sign the malicious APK file starts on October 20 th, 2026.
-   The Last-Modified HTTP response header returned by the distribution server indicates that the IPA file was last modified on October 29th, 2026, at 11:30:42 UTC, and APK file was last modified on October 29th, 2026, at 11:30:45 UTC (see Figure 5), suggesting that it may have been made available for download around that time.
-   Approximately five minutes later, the operators announced that the mobile app was available for download.
-   On October 30 th, the malicious APK file was first submitted to VirusTotal.

![Figure 5. Last-Modified HTTP response header](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d33c0eb8b1879a60.jpg "Figure 5. Last-Modified HTTP response header indicating when the GhostBroker APK file was last modified")

Figure 5. Last-Modified HTTP response header indicating when the GhostBroker APK file was last modified

At the time of our investigation, the announcement concerning the availability of the mobile app could still be retrieved via the aforementioned API. As shown in Figure 6, its created_at field contains a Unix epoch timestamp of 1793273757, corresponding to October 29 th, 2026, at 11:35:57 UTC.

![Figure 6. AuroraEx announcement](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ea43e49b55e663cd.png "Figure 6. AuroraEx announcement informing users that the mobile app was available for download, published approximately five minutes after the last modification timestamp of the GhostBroker APK file")

Figure 6. AuroraEx announcement informing users that the mobile apps were available for download, published approximately five minutes after the last modification timestamp of both the APK and IPA files.

An overview of events surrounding the AuroraEx campaign is provided in Table 1.

*Table 1. Timeline of the AuroraEx investment platform and mobile malware campaign*

| **Date (UTC)** | **Event** |
| --- | --- |
| April 3 rd, 2025 | Distribution domain auroraex\[.\]info registered. |
| May 19 th, 2025 | Earliest retrieved announcement from the AuroraEx API. |
| July 17 th, 2025, 04:32 | Archived screenshot shows the website without a mobile app download option. |
| October 19 th, 2025 | BrokersView concludes that AuroraEx appears to be a scam. |
| October 20 th, 2026, 23:14 | APK signing certificate generated. |
| October 29 th, 2026, 11:30 | Last modification timestamp of the GhostBroker APK and DarkSwordBroker IPA files. |
| October 29 th, 2026, 11:35 | Mobile app availability announced; Android and iOS apps made available for  <br>download. |
| October 30 th, 2026, 04:08 | Web version discontinuation announced; users instructed to install the app. |
| October 30 th, 2026, 12:26 | GhostBroker APK file first submitted to VirusTotal. |
| November 2 nd, 2026 | ESET researchers discover GhostBroker and begin their analysis. |

#### Pig butchering

Based on our findings, we believe that AuroraEx exhibits characteristics of a fraudulent cryptocurrency investment scheme commonly referred to as [pig butchering](https://www.ic3.gov/PSA/2022/psa221003). In such schemes, victims are persuaded to invest in a fraudulent platform, where they may be presented with fictitious profits to encourage further investments, only to subsequently encounter difficulties withdrawing their funds.

The repeated restrictions on withdrawals, alleged hacker attacks, and announced discontinuation of the web version may indicate preparations for an exit scam – a situation in which the operators of an investment platform disappear with their users’ funds.

In the case of AuroraEx, however, the threat actors appear to have taken this type of investment fraud a step further. By distributing an Android app capable of exploiting kernel vulnerabilities to obtain root privileges and remotely control compromised devices, the operators could potentially gain access not only to funds deposited into AuroraEx but also to funds held in other financial services, such as banking and cryptocurrency wallet apps. The iOS malware could similarly give the threat actors access to sensitive cryptocurrency wallet data.

In the following sections, we describe the exploits and malicious functionality implemented in the Android and iOS apps.

## Android GhostBroker analysis

Although GhostBroker and DarkSwordBroker are distributed via the same website, their malicious functionality differs significantly. We focus on GhostBroker here and discuss the DarkSwordBroker iOS malware in the following section.

Once launched, GhostBroker displays the AuroraEx investment platform, seemingly providing the functionality advertised on its distribution website. In the background, however, the malware attempts to root the device. We believe that the main objectives of GhostBroker are to spy on victims, obtain their credentials, and ultimately steal their funds.

### Exploitation of Android kernel vulnerabilities

One of the most interesting aspects of GhostBroker is its ability to root Android devices without requiring additional interaction from the victim once the malicious app is launched. Rooting an Android device involves gaining elevated, administrator-level privileges, allowing an app to circumvent security restrictions that would otherwise limit its functionality.

Under normal circumstances, Android apps run within an [application sandbox](https://source.android.com/docs/security/app-sandbox), which isolates individual apps from one another and restricts their access to system resources. To circumvent these restrictions, GhostBroker incorporates exploits targeting vulnerabilities in the Linux kernel, which constitutes the foundation of the Android operating system. These publicly available exploits appear to originate from community rooting projects on GitHub rather than having been developed by the threat actors themselves.

During our analysis, we identified exploits targeting two local privilege escalation vulnerabilities in the Linux kernel:

-   [CVE-2026-43499](https://www.cve.org/CVERecord?id=CVE-2026-43499), commonly referred to as [GhostLock](https://nebusec.ai/research/ionstack-part-2/), affecting the Linux kernel’s locking mechanisms.
-   [CVE-2026-43284](https://www.cve.org/CVERecord?id=CVE-2026-43284), one of the vulnerabilities collectively referred to as [Dirty Frag](https://www.microsoft.com/en-us/security/blog/2026/05/08/active-attack-dirty-frag-linux-vulnerability-expands-post-compromise-risk/), affecting the networking subsystem of the Linux kernel and exploited by the publicly available DFRoot rooting tool.

Both vulnerabilities can allow an app already running on a vulnerable device to elevate its privileges. Their exploitation does not require the victim to manually root the device. Both vulnerabilities are addressed in the [November 2026 Android Security Bulletin](https://source.android.com/docs/security/bulletin/2026/2026-11-01.html), specifically under the November 5 th, 2026 security patch level. Coincidentally, the bulletin was published on November 2 nd, 2026, the day we discovered GhostBroker.

GhostLock had already been [addressed in the upstream Linux kernel](https://www.cve.org/CVERecord?id=CVE-2026-43499) several months before the fix appeared in the [November 2026 Android Security Bulletin](https://source.android.com/docs/security/bulletin/2026/2026-11-01). To the best of our knowledge, GhostBroker is the first publicly documented Android malware observed in the wild to incorporate a GhostLock exploit.

### Targeted Android devices

Upon launch, GhostBroker fingerprints the device to determine its model, device codename, and kernel version. The malware comes bundled with a configuration file named backends.json, containing 133 exploit profiles intended for various device configurations.

Note that this figure does not represent 133 distinct vulnerabilities or smartphone models. Multiple profiles may target different firmware builds or kernel versions of the same device, while some profiles are not tied to a particular device model.

The device configurations targeted by GhostBroker include models from the following vendors:

-   Google, including devices from the Pixel 10 family,
-   OPPO,
-   OnePlus,
-   Redmi
-   Samsung. including the Galaxy S25 series and Galaxy Z Fold7
-   Xiaomi, including the Xiaomi 17T Pro,
-   vivo and its iQOO brand, including the iQOO Neo13.

A more comprehensive overview of the targeted devices and kernel versions is provided in [*Appendix B*](#Appendix B).

Successful exploitation depends on the device model, firmware build, kernel version, and whether the relevant vulnerability has been patched.

### Temporary root access

The purpose of the exploits incorporated into GhostBroker is to obtain temporary root access to the victim’s device. Since the root privileges obtained through exploitation do not survive a device reboot, the malware needs to exploit the device again to regain them. During our analysis, we did not identify any additional malicious payloads capable of persisting independently of the installed app following a device reboot.

Following successful exploitation, GhostBroker uses its root privileges to enable three functionalities without requiring the victim’s approval: accessibility services, device administrator privileges, and screen capture.

From the victim’s perspective, however, the app merely displays the AuroraEx investment platform.

### Abuse of accessibility services

Once GhostBroker successfully roots the device, it generates a shell script named prov.sh, which performs several operations with root privileges, including:

-   enabling GhostBroker’s accessibility service,
-   authorizing screen capture via the PROJECT_MEDIA app operation, an Android mechanism that controls whether an app is allowed to capture the device’s screen,
-   activating GhostBroker’s device administrator privileges, making the malware more difficult to uninstall,
-   adding GhostBroker to the battery optimization exemption list, reducing the likelihood of Android restricting its background activities, and
-   dumping the device’s boot partitions, most likely to verify that root access was successfully obtained.

Android accessibility services are designed to assist users with disabilities by allowing apps to read and interact with elements displayed on the screen. However, as [we have observed](https://www.welivesecurity.com/en/eset-research/promptspy-ushers-in-era-android-threats-using-genai/) in [numerous](https://www.welivesecurity.com/en/eset-research/arid-viper-poisons-android-apps-with-aridspy/) [Android malware families](https://www.welivesecurity.com/2020/05/22/insidious-android-malware-gives-up-all-malicious-features-but-one-gain-stealth/), these services can also be abused to obtain sensitive information, enter text, and perform gestures on behalf of the victim.

Unlike Android malware that relies on social engineering to persuade victims to manually enable accessibility services, GhostBroker can enable its own service without displaying the corresponding confirmation dialog following successful kernel exploitation.

Interestingly, GhostBroker’s remote-control functionality is derived from [vitRemote](https://github.com/vitvu/vitRemote), a legitimate, open-source project published on October 14th, 2026, originally designed to allow users to control their Android devices via a web browser over a local network. The threat actors modified its functionality to remotely control compromised devices over the internet.

However, to effectively interact with the device, the operators also need to see what is displayed on its screen.

### Screen mirroring using scrcpy

To capture the contents of the victim’s screen, GhostBroker misuses [scrcpy](https://github.com/Genymobile/scrcpy), a popular, open-source tool designed to mirror and control Android devices from a computer. While scrcpy itself provides both functionalities, GhostBroker uses it for screen mirroring, with remote input being handled by the modified version of vitRemote.

GhostBroker is not the first Android malware we have observed abusing scrcpy for covert screen mirroring: we previously documented this technique in [TZRat Android malware](https://www.eset.com/blog/en/research/silent-takeover-new-android-malware-secretly-streams-screens/).

The malware contains a shell script named sup_scrcpy.sh, designed to maintain the availability of its screen-mirroring component by monitoring it at five-second intervals and restarting it if it stops running or becomes unresponsive.

Although scrcpy does not normally require root access, GhostBroker’s implementation relies on the root privileges obtained through kernel exploitation. This allows the malware to capture screen content without displaying the screen-sharing confirmation dialog or the standard MediaProjection screen-sharing indicator.

Furthermore, since the screen-mirroring component runs outside the main app’s lifecycle, screen mirroring can continue even if the app is force-stopped. Rebooting the device terminates the running component, but as long as GhostBroker remains installed, it can attempt to exploit the device again. Uninstalling the app removes its bundled scrcpy component.

If GhostBroker fails to obtain root privileges, it can fall back to [Android’s MediaProjection API](https://developer.android.com/media/grow/media-projection), a legitimate screen-capture mechanism that normally requires the user’s approval.

### Remote control of compromised devices

By combining the functionality of two publicly available tools – scrcpy for screen mirroring and a modified version of vitRemote for remote control – GhostBroker enables its operators to monitor and remotely interact with compromised Android devices in real time, as illustrated in Figure 7.

![Figure 7. Overview of GhostBroker’s screen-mirroring and remote-control functionality](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/660a19799359592d.png "Figure 7. Overview of GhostBroker’s screen-mirroring and remote-control functionality")

Figure 7. Overview of GhostBroker’s screen-mirroring and remote-control functionality

GhostBroker receives instructions from its operators via a hardcoded WebSocket command and control (C&C) endpoint, wss://relay.168\[.\]bot. The supported commands allow the operators to:

-   simulate key presses,
-   perform taps and swipes,
-   enter text,
-   adjust the device’s volume,
-   take screenshots, and
-   enable and disable screen mirroring.

The combination of screen mirroring and remote control allows the operators to monitor victims’ activities and interact with apps installed on their devices.

This functionality is particularly concerning in the context of mobile banking and cryptocurrency wallet apps, as the operators could potentially obtain login credentials, PINs, and one-time authentication codes.

Although financial apps typically implement additional security mechanisms, passwords and PINs intercepted by the malware could subsequently be reused by its operators during a remote-control session. Biometric authentication, such as fingerprint authentication, cannot be intercepted in the same manner.

Depending on the security mechanisms implemented by individual apps, the operators could potentially access victims’ accounts and perform unauthorized transactions directly from compromised devices, stealing funds other than those deposited into the fraudulent AuroraEx investment platform.

### iOS DarkSwordBroker analysis

Unlike its Android counterpart, DarkSwordBroker – the iOS malware distributed via the AuroraEx website – masquerades as a free VPN app named AuraTunnel. Interestingly, the app actually does provide functional VPN capabilities. Its user interface is shown in Figure 8.

![Figure 8. AuraTunnel splash screen (left) and homepage (right)](https://web-assets.esetstatic.com/blog/2026/12-26/ghostbroker/figure-8.png "Figure 8. AuraTunnel splash screen (left) and homepage (right)")

Figure 8. AuraTunnel splash screen (left) and homepage (right)

At the time of our analysis, AuraTunnel – the iOS app containing DarkSwordBroker – was available for download from auroraex\[.\]info as an unsigned [IPA file](https://developer.apple.com/documentation/xcode/distributing-your-app-to-registered-devices/) – an application package file format for iOS, similar to the APK file format for Android.

Interestingly, the AuroraEx website provides no instructions on how to install the app and iOS does not automatically install IPA files. However, as mentioned in the *[Transition from web to mobile](<#Transition from web to mobile>)* subsection of the *[Campaign overview](<#Campaign overview>)*, the operators explicitly encourage users experiencing difficulties downloading or installing the mobile app to contact customer support. We therefore believe that iOS users may be guided through the installation process via this channel.

Depending on the iOS version, installing the app on a non-jailbroken device would be possible using third-party sideloading tools, such as Sideloadly or TrollStore. Apps signed using a free Apple developer account are subject to a [seven-day validity period](https://developer.apple.com/help/account/basics/about-your-developer-account). TrollStore, on the other hand, allows apps to remain installed without this time limitation but supports a considerably narrower range of iOS versions.

Both the app’s C&C server and its bundled free VPN endpoint – 82.21.81\[.\]164:13300 – are hosted within the same autonomous system (AS152179), operated by a hosting provider in Singapore. This suggests that the VPN service may be part of the same operation, although the shared hosting provider alone does not establish common control of the infrastructure.

Unlike GhostBroker, which provides its operators with remote access to compromised Android devices, the iOS sibling DarkSwordBroker primarily focuses on collecting and exfiltrating sensitive data.

### Exploitation and device compatibility

Similar to GhostBroker, DarkSwordBroker incorporates publicly available exploitation code to circumvent operating system security restrictions.

Upon launch, DarkSwordBroker schedules an initial network handshake containing the device’s OS version and a device identifier, and performs compatibility checks based on the device’s hardware model and OS version. Depending on the results, the malware attempts kernel exploitation, and employs a sandbox escape technique to access other apps’ data without exploiting the kernel, or skips its main data collection routine. These three execution paths are illustrated in Figure 9.

![Figure 9. Overview of the three execution paths implemented in DarkSwordBroker](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2706385651a7b8fa.png "Figure 9. Overview of the three execution paths implemented in DarkSwordBroker")

Figure 9. Overview of the three execution paths implemented in DarkSwordBroker

Note that the device models and OS versions described in the following subsections reflect the compatibility checks implemented in the malware and do not necessarily imply successful exploitation of every listed configuration. We did not independently test exploitation across patched and unpatched iOS configurations.

#### Execution path 1: Kernel exploitation

In the first execution path, the app attempts to exploit a [use-after-free vulnerability](https://cwe.mitre.org/data/definitions/416.html) – a memory safety issue that occurs when a program accesses previously freed memory.

During our analysis, we found that the kernel exploit closely matches the implementation of [CVE-2025-43520](https://nvd.nist.gov/vuln/detail/CVE-2025-43520) in [DarkSword](https://cloud.google.com/blog/topics/threat-intelligence/darksword-ios-exploit-chain/), an iOS exploit chain publicly documented in March 2026 by Google Threat Intelligence Group, in collaboration with iVerify and Lookout. Apple addressed this vulnerability in iOS and iPadOS versions 18.7.2 (released on November 5 th, 2025) and 26.1 (released on November 3 rd, 2025).

Interestingly, in October 2026, iVerify researchers [documented a previously unseen variant](https://www.iverify.com/blog/darksword-variant-threat-research) that they named P7 DarkSword, which exhibits several similarities to DarkSwordBroker, particularly regarding the extraction of cryptocurrency wallet data and on-device keychain decryption. As we explain in the *[Data collection and exfiltration](<#Data collection and exfiltration>)* section, the keychain is the only type of collected data that DarkSwordBroker explicitly attempts to decrypt.

The compatibility checks implemented in the malware cover iPhone models ranging from the iPhone 12 to the iPhone 16 Pro Max, as well as iPads equipped with M1-M4 chips, running iOS or iPadOS versions 17.0-17.7.x, 18.0-18.7.1, or 26.0-26.0.1.

Following successful kernel exploitation, the malware attempts to inject code into three system processes:

-   SpringBoard, which manages the home screen and other user interface elements.
-   configd, which handles system configuration, including network settings.
-   securityd, which handles security services, including access to the keychain.

The code injection mechanism involves the abuse of thread exception handling and appears to be intended to circumvent sandbox restrictions within these processes, allowing the malware to access otherwise protected data.

Interestingly, the malware’s code also contains a reference crediting opa334, the developer behind the [Dopamine](https://github.com/opa334/Dopamine) jailbreak project, suggesting that some components may originate from publicly available jailbreak research. Given the similarities to DarkSword, DarkSwordBroker may incorporate code derived from multiple projects, although the precise origin of individual components remains unclear.

#### Execution path 2: Accessing app data without kernel exploitation

In the second execution path, DarkSwordBroker attempts to access data stored in other apps’ containers without exploiting the kernel. The compatibility checks for this path cover the previously mentioned devices running iOS or iPadOS versions 26.0.2-26.6.1 or iOS 27 beta builds, as well as newer devices equipped with A19-series or M5 chips and running OS version 26 or later.

With the introduction of the iPhone 17 lineup and iPhone Air, Apple introduced [Memory Integrity Enforcement (MIE)](https://security.apple.com/blog/memory-integrity-enforcement/), a hardware- and software-based security mechanism designed to mitigate memory corruption attacks, including those targeting the kernel. This technology is available on devices equipped with [A19 and M5 processors or later](https://support.apple.com/en-ie/guide/security/sec8b776536b/1). The presence of MIE on devices equipped with A19 and M5 processors or later may explain why DarkSwordBroker implements an alternative exploitation mechanism for newer hardware, although we were unable to verify whether MIE prevents this particular kernel exploit from working.

For this alternative path, DarkSwordBroker incorporates code based on a publicly available sandbox escape proof of concept named bad_query, published by a developer using the handle forcequitOS.

The malware impersonates Apple’s [MobileHouseArrest service](https://libimobiledevice.org/docs/libimobiledevice/latest/house__arrest_8h.html), which facilitates access to app data from a connected computer. The malware attempts to circumvent app container isolation by abusing private container-management interfaces and employing path traversal – a technique that allows access to files or directories outside an intended directory.

By abusing the access-control mechanism of containermanagerd (the system daemon responsible for managing app containers), the malware attempts to gain unauthorized access to data belonging to other apps.

Although we were unable to identify a CVE associated with this sandbox escape, according to [its developer](https://x.com/forcequitOS/status/2097812978900910495), bad_query was patched in iOS 26.7 RC (release candidate).

Interestingly, in November 2026, the same developer publicly released a successor named worse_query, targeting more recent OS versions, and subsequently [reported](https://x.com/forcequitOS/status/2122399115212681431) that it had been patched in iOS 27.3 beta 2. However, our findings concerning DarkSwordBroker relate to bad_query, not its successor.

Note that the first two execution paths are not mutually exclusive. Both can lead to the collection and exfiltration of data belonging to targeted apps. On devices running iOS 26 or later, AuraTunnel can also attempt container data collection following unsuccessful kernel exploitation.

#### Execution path 3: Unsupported device configurations

In the third execution path, DarkSwordBroker skips its main data collection routine if the device’s hardware model and operating system version do not meet its compatibility requirements. The conditions include devices running:

-   iOS or iPadOS 17.8 or later within the 17.x release series.
-   iOS or iPadOS 18.7.2 or later within the 18.x release series.
-   iOS or iPadOS 26.6.2 or later within the 26.x release series.

The code also accounts for configurations involving MIE-capable hardware running an operating system version earlier than 26.

By skipping its malicious routine on unsupported configurations, the malware appears to reduce the risk of unsuccessful exploitation and potentially crashing the device, which could alert the victim to its presence. However, the initial network handshake mentioned previously may still be attempted.

### Data collection and exfiltration

The data targeted by DarkSwordBroker includes the system keychain and data belonging to cryptocurrency wallet apps and Apple Notes. While keychain collection and decryption rely on successful kernel exploitation, the malware can attempt to collect data belonging to targeted apps via either exploitation mechanism.

The privileges obtained through exploitation do not persist across a device restart or system update; the malware attempts exploitation again when the app is subsequently launched.

#### Keychain data collection and decryption

Following successful kernel exploitation, DarkSwordBroker attempts to collect the system keychain database (keychain-2.db), its associated write-ahead logs, and the device keybag (device.kb) via the compromised system processes.

However, since [keychain protection](https://support.apple.com/en-euro/guide/security/secb0694df1a/web) involves device-specific cryptographic keys, obtaining these files does not necessarily allow their contents to be decrypted offline.

DarkSwordBroker incorporates a modified copy of the keychain-decryption component of the P7 DarkSword variant, as [documented in October 2026](https://thehackernews.com/2026/10/p7-darksword-ios-exploit-kit-adds.html).

By executing code within the securityd process, the malware attempts to abuse Apple’s AppleKeyStore service to decrypt keychain entries on the compromised device itself. The results are filtered for entries associated with cryptocurrency wallets and Apple Notes and staged for subsequent upload to the C&C server in a file named keychain_c2_dump.json.

#### Cryptocurrency wallet and Apple Notes data

In addition to keychain data, DarkSwordBroker targets the data containers of more than 150 cryptocurrency wallet apps, including Trust Wallet, MetaMask, Coinbase, Phantom, Rabby, Cake Wallet, and imToken, as well as Apple Notes.

Depending on how individual apps store and protect their data, the collected information could include sensitive data such as cryptocurrency wallet recovery phrases and private keys. However, unlike with the keychain data, we did not identify functionality designed to decrypt the collected app data.

DarkSwordBroker is designed to compress the collected app data and upload it, along with any collected keychain data, to its C&C server.

Considering the apps targeted by DarkSwordBroker and its attempts to decrypt relevant keychain entries, we believe that the malware’s main objective is cryptocurrency theft.

Similar to GhostBroker, DarkSwordBroker illustrates how threat actors can repurpose publicly available exploitation code and legitimate security research for malicious purposes. We have no evidence that the developers of the original projects are involved in this campaign.

## Removing the malware

While removing GhostBroker or DarkSwordBroker should prevent further malicious activity, it does not undo any data theft that might have already occurred. Given the financial motivation behind both malware families, we recommend that potentially affected users change their passwords using a trusted device, use 2FA/MFA, if available, review their financial transactions for unauthorized activity, and, where applicable, transfer their cryptocurrency assets to a newly created, uncompromised wallet. The following sections describe how to remove the malicious apps from Android and iOS devices.

### Android

Since GhostBroker only gains temporary root privileges and needs to exploit the device again following a reboot, removing the malicious app and subsequently restarting the device should prevent GhostBroker from continuing its malicious activities. During our analysis, we did not identify any additional payloads capable of independently persisting outside of the installed app.

However, before uninstalling GhostBroker, users should first deactivate its device administrator privileges. To do so, navigate to Settings → Security → Device admin apps, locate the app named AURORAEX, and deactivate it. Subsequently, navigate to Settings → Accessibility, locate the accessibility service named vitRemote remote control, and disable it. Note that the exact location of these settings may differ depending on the device manufacturer and Android version.

Once both functionalities have been disabled, users can uninstall the app and restart their devices.

We also recommend that users install the latest available security updates. Both vulnerabilities exploited by GhostBroker are addressed by the November 5 th, 2026 security patch level; users should check whether this or a later patch level is available for their device. The availability of security updates varies by device model and manufacturer.

### iOS

As with GhostBroker, during our analysis of DarkSwordBroker we did not identify mechanisms that would allow its malicious code to independently persist outside of the installed app. Removing the app should therefore prevent further malicious activity.

To uninstall the app named AuraTunnel, touch and hold its icon on the home screen, select Remove App, and then Delete App. If the app was installed using a third-party signing tool that required the installation of a developer profile, we also recommend removing the corresponding profile by navigating to Settings → General → VPN & Device Management.

To protect against the vulnerabilities exploited by DarkSwordBroker, we recommend installing the latest available iOS software updates via Settings → General → Software Update.

## Conclusion

ESET researchers have discovered two previously undocumented mobile malware families – GhostBroker for Android and DarkSwordBroker for iOS – distributed by the fraudulent investment platform AuroraEx. The campaign appears to take pig butchering to another level: instead of relying solely on persuading victims to deposit cryptocurrency, the operators attempt to compromise their devices, potentially gaining access to funds held elsewhere.

GhostBroker is a rare example of Android malware bundling kernel exploits to silently elevate its privileges. By abusing scrcpy and a modified version of vitRemote, it enables its operators to monitor and remotely control compromised devices. DarkSwordBroker, the iOS malware distributed alongside GhostBroker, in an app named AuraTunnel, takes a different approach, attempting to collect sensitive data, including keychain and cryptocurrency wallet data.

Despite their different functionalities, both apps illustrate how publicly available exploits and legitimate tools can be repurposed for financial crime. We advise users to exercise caution when approached with investment opportunities, avoid installing apps from untrusted sources, and keep their mobile devices up to date.

## IoCs

A comprehensive list of indicators of compromise (IoCs) and samples can be found in [our GitHub repository](https://github.com/eset/malware-ioc/tree/master/darkswordbroker_ghostbroker).

### Files

| **SHA-1** | **Filename** | **Detection** | **Description** |
| --- | --- | --- | --- |
| 59E5A9A65F5D4051FD2FF4B8C54DF638A2DD967C | ios.ipa | iOS/DarkSwordBroker.A | iOS DarkSwordBroker malware. |
| 73AE318221CC6B5BB3C872C700F173CF4C6D1BF9 | android.apk | Android/Spy.GhostBroker.A  <br>Android/Exploit.CVE-2026-43499.I  <br>Android/Exploit.CVE-2026-43499.A  <br>Android/Exploit.CVE-2026-43284.D  <br>Android/Exploit.CVE-2026-43499.E  <br>Android/Exploit.CVE-2026-43499.F | Android GhostBroker malware. |

### Network

| **IP** | **Domain** | **Hosting provider** | **First seen** | **Details** |
| --- | --- | --- | --- | --- |
| 82.21.80\[.\]108 | admin.168\[.\]bot  <br>relay.168\[.\]bot | GLOBAL COMMUNICATION NETWORK LIMITED | 2026-10-27 | iOS DarkSwordBroker and Android GhostBroker C&C server. |
| 82.21.81\[.\]164 | a.168\[.\]bot | GLOBAL COMMUNICATION NETWORK LIMITED | 2026-10-01 | iOS DarkSwordBroker VPN service IP. |
| 104.21.44\[.\]126 | auroraex\[.\]info | Cloudflare, Inc. | 2025-05-08 | Distribution website of iOS DarkSwordBroker and Android GhostBroker. |
| 172.67.190\[.\]29 | h5.auroraex\[.\]net | Cloudflare, Inc. | 2025-05-06 | AuroraEx login web interface. |

## MITRE ATT&CK techniques

This table was built using [*version 20*](https://attack.mitre.org/resources/versions/) of the MITRE ATT&CK framework for Android**.**

| **Tactic** | **ID** | **Name** | **Description** |
| --- | --- | --- | --- |
| **Initial Access** | [T1476](https://attack.mitre.org/versions/v20/techniques/T1476) | Deliver Malicious App via Other Means | GhostBroker is distributed directly from the fake trading platform's website. |
| **Execution** | [T1623.001](https://attack.mitre.org/versions/v20/techniques/T1623/001) | Command and Scripting Interpreter: Unix Shell | After gaining root, GhostBroker executes staged shell scripts: prov.sh and sup_scrcpy.sh. |
| [T1603](https://attack.mitre.org/versions/v20/techniques/T1603) | Scheduled Task/Job | A 15-minute AlarmManager re-runs the exploit if the root died. |
| **Persistence** | [T1624.001](https://attack.mitre.org/versions/v20/techniques/T1624/001) | Event Triggered Execution: Broadcast Receivers | A boot receiver re-runs the exploit chain and restarts screen streaming after every reboot or app update. |
| **Privilege Escalation** | [T1404](https://attack.mitre.org/versions/v20/techniques/T1404) | Exploitation for Privilege Escalation | GhostBroker silently and temporarily roots the device using exploit profiles for CVE-2026-43499 and CVE-2026-43284. |
| [T1626](https://attack.mitre.org/versions/v20/techniques/T1626) | Abuse Elevation Control Mechanism | Using shell scripts GhostBroker silently enables Accessibility services, MediaProjection, and battery optimization exemption. |
| [T1626.001](https://attack.mitre.org/versions/v20/techniques/T1626/001) | Abuse Elevation Control Mechanism: Device Administrator Permissions | As root, GhostBroker silently sets itself as active device admin. |
| **Defense Evasion** | [T1575](https://attack.mitre.org/versions/v20/techniques/T1575) | Native API | GhostBroker can execute kernel exploit native binaries. |
| [T1541](https://attack.mitre.org/versions/v20/techniques/T1541) | Foreground Persistence | Screen capture runs as a MediaProjection foreground service. |
| [T1629.001](https://attack.mitre.org/versions/v20/techniques/T1629/001) | Impair Defenses: Prevent Application Removal | Device admin must be manually deactivated before the app can be uninstalled. |
| **Credential Access** | [T1417.002](https://attack.mitre.org/versions/v20/techniques/T1417/002) | Input Capture: GUI Input Capture | The live screen stream exposes everything typed, and is displayed to the operator in real time. |
| **Discovery** | [T1426](https://attack.mitre.org/versions/v20/techniques/T1426) | System Information Discovery | The malware fingerprints the device (model, codename, kernel release) to select a matching exploit profile. |
| **Collection** | [T1453](https://attack.mitre.org/versions/v20/techniques/T1453) | Abuse Accessibility Features | The accessibility service can read activity content and enter text into focused fields. |
| [T1513](https://attack.mitre.org/versions/v20/techniques/T1513) | Screen Capture | The device screen is live-streamed to the operator via scrcpy or MediaProjection. |
| **Command and Control** | [T1663](https://attack.mitre.org/versions/v20/techniques/T1663) | Remote Access Software | The operator has full remote control of the device. |
| [T1481.002](https://attack.mitre.org/versions/v20/techniques/T1481/002) | Web Service: Bidirectional Communication | WebSocket carries input operator commands and outputs screen video. |

This table describing DarkSwordBroker’s techniques was built using [*version 20*](https://attack.mitre.org/resources/versions/) of the MITRE ATT&CK framework for iOS**.**

| **Tactic** | **ID** | **Name** | **Description** |
| --- | --- | --- | --- |
| **Initial Access** | [T1476](https://attack.mitre.org/versions/v20/techniques/T1476) | Deliver Malicious Application via Other Means | The iOS app is distributed as an unsigned IPA directly from the operator's website (auroraex\[.\]info/media/ios.ipa), never via the App Store – it, for example, impersonates Apple's MobileHouseArrest system service in its bundle identifier, which the App Store would never approve, so it is sideload-only. |
| [T1660](https://attack.mitre.org/versions/v20/techniques/T1660) | Phishing | Victims reach the download through the same pig-butchering social-engineering pipeline as the Android app: a fake investment platform and a fabricated “hacker attack” narrative that pushes the app. |
| **Execution** | [T1623](https://attack.mitre.org/versions/v20/techniques/T1623) | Command and Scripting Interpreter | An embedded JavaScript payload runs inside securityd to dump keychain items, and the kernel read/write primitive is exposed to JavaScript through a native bridge, letting operator-supplied scripts execute with kernel-level access. |
| [T1575](https://attack.mitre.org/versions/v20/techniques/T1575) | Native API | The exploit chain and harvest logic are native code invoked from the app's launch routine — before the user touches anything, while the splash screen is still showing. |
| **Privilege Escalation** | [T1404](https://attack.mitre.org/versions/v20/techniques/T1404) | Exploitation for Privilege Escalation | A kernel use-after-free in socket handling is exploited to map physical memory via IOSurface and gain kernel read/write — defeating pointer authentication via a signing gadget and patching the app's own sandbox profile directly in kernel memory to escape the sandbox. |
| [T1631](https://attack.mitre.org/versions/v20/techniques/T1631) | Process Injection | Code is injected into three system processes — SpringBoard, configd, and securityd — by hijacking their thread exception ports and feeding them synthetic guard exceptions. |
| **Defense Evasion** | [T1655](https://attack.mitre.org/versions/v20/techniques/T1655) | Masquerading | On devices where the kernel exploit is blocked, the app impersonates Apple's MobileHouseArrest service and abuses private container-manager APIs with path traversal, tricking containermanagerd into minting access tokens for arbitrary apps' data folders; outwardly, the whole app masquerades as a legitimate free VPN. |
| [T1627](https://attack.mitre.org/versions/v20/techniques/T1627) | Execution Guardrails | The attack only runs on tested device/iOS combinations; on anything else, it aborts cleanly and leaves no trace, never risking a crash on an untested build. |
| [T1633.001](https://attack.mitre.org/versions/v20/techniques/T1633/001) | Virtualization/Sandbox Evasion: System Checks | Hardware and OS fingerprinting (hw.machine, hw.cpufamily, hw.cpusubtype, iOS version) gates which attack path runs, including the fail-closed abort. |
| **Credential Access** | [T1634.001](https://attack.mitre.org/versions/v20/techniques/T1634/001) | Credentials from Password Store: Keychain | The entire system keychain database (keychain-2.db) and its write-ahead logs are copied together with the keybag file (device.kb) holding the decryption keys – making the dump fully readable offline; a JavaScript payload inside securityd dumps keychain items directly as well. |
| **Discovery** | [T1426](https://attack.mitre.org/versions/v20/techniques/T1426) | System Information Discovery | On launch, the app fingerprints the device's hardware model and CPU identifiers and its iOS version to select one of three attack paths; entitlement self-checks report each victim's signing path to the panel. |
| [T1420](https://attack.mitre.org/versions/v20/techniques/T1420) | File and Directory Discovery | The implant locates the data containers of more than 150 cryptowallet apps plus Apple Notes, using kernel access or forged container tokens. |
| **Collection** | [T1409](https://attack.mitre.org/versions/v20/techniques/T1409) | Stored Application Data | The data containers of 150+ cryptowallet apps (seed phrases, private keys) and Apple Notes are harvested – normally impossible under iOS sandboxing – then tarred and compressed for upload. |
| **Exfiltration** | [T1646](https://attack.mitre.org/versions/v20/techniques/T1646) | Exfiltration Over C2 Channel | The compressed loot – keychain, keybag, wallet containers, Notes – is uploaded in batches to the operator's panel (admin.168.bot), which assigns each phone a tracking ID that survives reinstalls. |

## Appendix A

AI tools were used to assist in compiling the appendices, including generating the explanatory notes in this appendix.

**Show Appendix A**

| **Timestamp (UTC)** | **Announcement text** | **Note** |
| --- | --- | --- |
| **2025-05-19 15:06** | Dear AuroraEX Group users: In order to further improve service security, protect the security of your account and funds, and respond to relevant regulatory requirements, AuroraEX Group has updated the account KYC security mechanism. During the internal upgrade, some users did not upload photos of the front and back of their ID cards and photos of them holding their ID cards when they were doing KYC certification. According to regulatory requirements, they will now need to re-do KYC certification. Users who have already uploaded photos do not need to re-complete them. Please complete the certification in a timely manner to avoid affecting the normal use of your account. Certification operation guide: Log in to your AuroraEX account and enter "Me - KYC Certification"; Upload photos of the front and back of your ID card and photos of you holding your ID card (must be clear, non-reflective, and unobstructed) according to the prompts; Other information must also be filled in truthfully; After submission, the system will complete the review within 1-2 working days. Notes: Upload a valid ID (ID/passport/driver's license, etc.); Please ensure that the ID is valid and the information is true and complete; The ID photo must match the ID number information you fill in; The platform will strictly encrypt and store your identity information for compliance review only; If the authentication fails, please check whether the photo meets the requirements, or contact customer service for processing; Users who have not completed the authentication will not be able to withdraw cash, transfer money, etc. Please complete the authentication as soon as possible! Thank you for your continued support and trust! We will continue to provide you with safer and more efficient services. If you have any questions, please contact online customer service for consultation. AuroraEX Group Limited | **KYC/ID-harvest mandate** – forces victims to upload ID-card photos (front/back/holding) under "regulatory requirements" pretext; withdrawal blocked until completed. Earliest feed entry – platform operational since May 2025. |
| **2025-05-22 15:13** | Dear AuroraEX Group users: In order to further enhance the security of your account and funds, we are pleased to announce that AuroraEX officially supports Google Authenticator from April 1, 2025. This is a two-step verification tool that provides additional security for your account and ensures that your funds are more secure. How does Google Authenticator protect your funds? Two-factor authentication: Google Authenticator enhances account security through two-factor authentication (2FA). In addition to your regular password, you also need to enter the dynamic verification code generated by Google Authenticator to complete the login. This means that even if someone obtains your password, they cannot access your account without the dynamic verification code. Dynamic verification code: The verification code generated by Google Authenticator is automatically updated every 30 seconds, and each generated verification code is unique. This dynamic verification code mechanism greatly reduces the risk of being cracked and effectively prevents unauthorized access. Prevent phishing attacks: Using Google Authenticator can prevent phishing attacks. Even if you accidentally leak your password, attackers still cannot log into your account without the dynamic verification code, thus protecting your funds. Enhanced transaction security: When making important transactions or transfers, you will be asked to enter a verification code generated by Google Authenticator to further verify your identity. This mechanism ensures that only real account holders can perform fund operations and prevents unauthorized fund transfers. How to enable Google Authenticator? Download the application: Search for "Google Authenticator" in your mobile app store and download it. Log in to your account: After entering the platform, go to the account settings page. Enable two-step verification: Select "Enable Google Authenticator" in the security settings. Scan the QR code: Open the Google Authenticator application and use the scanning function in the application to scan the QR code provided by the platform. Enter the verification code: Enter the verification code generated by the application to complete the binding. Note: Please keep your mobile phone safe to prevent others from accessing your Google Authenticator application. After enabling Google Authenticator, you need to scan the QR code provided by the platform with the verification code generated by the application every time you log in to the platform. If you change your phone, please update the binding information in time. We believe that after the introduction of Google Authenticator, your account and funds will be more secure. Thank you for your continued support of the platform! If you have any questions, please feel free to contact our customer service team. | **False legitimacy** – 2FA marketing to appear professional and security-conscious; ironic, given the platform later ships a RAT that watches 2FA codes on screen. |
| **2025-05-22 15:18** | Dear AuroraEX Group users: In order to further improve your account security and ensure the stable and safe use of funds, AuroraEX Group has now upgraded the account withdrawal security mechanism. We have launched the withdrawal address binding function to prevent potential risks and ensure the safety of your funds. From now on, all users must complete the withdrawal address binding before withdrawing. This will effectively prevent unauthorized fund transfers and ensure the security of your account. The operation steps are as follows: 1. Log in to your AuroraEX Group account. 2. Go to the "Account Settings" page and find the "Withdrawal Address Binding" option. 3. Enter and confirm your withdrawal address information. 4. The system will confirm your identity through email verification. 5. After completing the binding, you can withdraw normally. Important reminder: When setting the default TRC20 withdrawal address, please make sure that the default wallet address is the TRC20 address of the trading platform you are currently using. Please make sure that the default wallet address of your TRC20 address is correct. Withdrawals can only be sent to your default TRC20 wallet address. Only one withdrawal address is allowed per account. If you need to change it, you need to submit a verification request and pass a security audit. After binding the withdrawal address, all withdrawal operations will only be sent to this address. Please confirm this address to ensure the safety of your funds. Due to the addition of this feature, users need to reset the withdrawal password and rebind the key. All verification codes and emails are sent via noreply@mail.auroraex\[.\]info. Other email addresses are phishing websites, please ignore them. AuroraEX Group is committed to providing you with a safe and reliable trading environment. This security upgrade is an important measure for us to ensure the safety of user funds and resist external risks. Thank you for your understanding and cooperation. If you have any questions or need help, please feel free to contact the AuroraEX Group customer support team. AuroraEX Group Limited — The world's leading on-site trading platform. Always protect the safety of your funds! | **Withdrawal friction #1** – TRC20/USDT-only withdrawal binding; one address per account, changes require "security audit" – building the lock-in mechanism later used to block exits. |
| **2025-06-16 09:02** | Blockchain is a decentralized digital ledger system that records transactions across multiple computers. This technology ensures transparency and decentralization of data, making it resistant to modification. Blockchain forms the backbone of cryptocurrencies and is increasingly being adopted across various sectors due to its potential to eliminate intermediaries and enhance process efficiency. This blockchain news section covers a broad spectrum of the blockchain world. We bring you the latest blockchain news across different applications of this technology, including its use in finance, education, fashion, and more. You'll discover how companies, such as Mastercard, are betting big on blockchain… *(generic filler "educational" content)* | **Filler content** – copy-paste "what is blockchain" educational post; padding to make the platform look like a real financial portal. |
| **2025-06-17 15:14** | Dear AuroraEX users: In response to the regulatory authorities to strengthen the risk management and compliance requirements of financial institutions, to further protect the security of your account funds and strengthen account information management, our platform will upgrade and optimize the withdrawal password change process from now on. If you need to change your withdrawal password, please follow the following process: 1. Contact customer service: Please contact our platform customer service staff through the official customer service channel (online customer service entrance: platform APP / official trading webpage \[Live Support\] section) to explain your need to change the withdrawal password. 2. Submit identity verification materials. ID card photo: Please provide a clear photo of the front and back of the ID card to ensure all information on the ID card (including name, ID number, validity period, etc.) is clear and identifiable, without obstruction or alteration. Photo of holding ID card: Take a photo holding your ID card. The photo must clearly show your facial features and all information on your ID card, and the ID card content must be in the same frame with the face and in a coordinated proportion. Handwritten instructions and handheld video: Handwrite an explanation material, the content must include the request to change the withdrawal password, the operation date, and your signature; record a video holding the explanation material and the ID card, the video must clearly show your face, the content of the explanation material and the ID card information, the recording process is coherent and without editing, and the duration is recommended to be controlled within 10-30 seconds. Warm Tips: 1. All submitted materials are only used for identity verification for this withdrawal password change. Our platform will strictly follow the relevant provisions of the "Personal Information Protection Law" to encrypt, store and manage your personal information to ensure information security. 2. Please ensure that the submitted materials are authentic, valid, clear and complete, and must be consistent with the ID card materials uploaded when you completed KYC. If the review fails due to non-compliance with the requirements, it may affect the progress of your withdrawal password change. 3. The withdrawal password is effective immediately after it is successfully changed. Thank you for your understanding and support of our platform! If you encounter any problems during the operation, you can contact our customer service staff at any time, we will serve you wholeheartedly! AuroraEX Group Limited | **ID-harvest escalation** – changing your own withdrawal password now requires ID photos + holding-ID photo + handwritten note + selfie video to "customer service." Maximum personal-data extraction under compliance theater. |
| **2025-06-18 07:14** | Dear AuroraEX users: In response to the regulatory authorities to strengthen the risk management and compliance requirements of financial institutions, to further protect the security of your account funds and strengthen account information management, our platform will upgrade and optimize the withdrawal address change process from now on. If you need to change your withdrawal address, please follow the following process: 1. Contact customer service: Please contact our platform customer service staff through the official customer service channel (online customer service entrance: platform APP / official trading webpage \[Live Support\] section) to explain your need to change the withdrawal address. 2. Submit identity verification materials. ID card photo: Please provide a clear photo of the front and back of the ID card to ensure all information on the ID card (including name, ID number, validity period, etc.) is clear and identifiable, without obstruction or alteration. Photo of holding ID card: Take a photo of yourself holding your ID card. The photo must clearly show your facial features and all information on your ID card, and the ID card content must be in the same frame and proportion with the face. Handwritten instructions and handheld video: Handwrite an explanation material, the content must include the request for changing the withdrawal address, the operation date, and your signature; record a video holding the explanation material and the ID card, the video must clearly show your face, the content of the explanation material and the ID card information, the recording process is coherent and without editing, and the duration is recommended to be controlled within 10-30 seconds. Warm Tips: 1. All submitted materials are only used for identity verification for this change of withdrawal address. Our platform will strictly follow the relevant provisions of the "Personal Information Protection Law" to encrypt, store and manage your personal information to ensure information security. 2. Please ensure that the submitted materials are authentic, valid, clear and complete, and must be consistent with the ID card materials uploaded when you completed KYC. If the review fails due to non-compliance with the requirements, it may affect the progress of your change of withdrawal address. 3. It takes one week to review and process your request after submitting the application for changing the withdrawal address. Thank you for your understanding and support of our platform! If you encounter any problems during the operation, you can contact our customer service staff at any time, we will serve you wholeheartedly! AuroraEX Group Limited | **Withdrawal friction #2** – same ID-photo/video demands for address changes, plus a **one-week review delay** – another exit-blocking mechanism disguised as security. |
| **2025-06-19 11:45** | Dear AuroraEX users: In order to further improve the security of the platform and protect the security of your account and funds, we have optimized and adjusted the login password modification process. The relevant matters are now announced as follows: 1. New process for modifying login password. When you need to modify your login password, the original "Change login password" and "Forgot password" buttons have changed their functions. After clicking the button, the system will automatically jump to the contact customer service page. You can also directly click the "Live Support" button on the platform interface to actively contact our customer service team. When contacting customer service to apply for a login password modification, you need to provide the following information to the customer service staff: Photos of the front and back of your ID card: Please make sure the photo is clear and the information on the ID card is complete and recognizable. Photo of holding your ID card: The photo must clearly show the front image of you holding your ID card, and the information on the ID card and your face must be clearly visible. Handwritten instructions and handheld video: handwritten instructions, including the request to change the login password, the date of operation, and the signature of the applicant; record a video holding the instructions and the ID card, and clearly show the applicant's face, the contents of the instructions, and the ID card information. The recording process should be coherent and without editing. The duration is recommended to be controlled within 10-30 seconds. 2. Why this adjustment is made: As the network security situation becomes increasingly complex, we are always committed to providing you with a safer and more reliable service environment. The optimization of the login password modification process aims to strictly confirm the identity of the account holder by adding manual review links, minimize the risks of account theft and password malicious tampering, and effectively protect your personal information and assets. 3. Precautions: Please be sure to take photos and videos in a safe and private environment to avoid personal information leakage. The information provided to the customer service must be true, accurate and clear, and must be consistent with the ID card information uploaded when you completed KYC. If the review fails due to unclear or incorrect information, it may affect the progress of your password change application. After receiving your application and related information, the customer service staff will review and process it as soon as possible. After the review is passed, we will contact you… *(continues with contact/review boilerplate)* | **Control escalation** – even password recovery is routed through "customer service" with full ID/video demands; removes any self-service path that would let victims retain control of their accounts. |
| **2025-06-20 10:46** | Dear AuroraEX Users: In order to better give all users a good start at AuroraEX, and to reward you for helping and sharing with your new friends, AuroraEX is now officially launching the Share and Win LOVE 100% winning rate — you can get USD bonus. The rules are as follows. How to Get LOVE: 1. New users who complete KYC will get 1 LOVE. 2. Old users who successfully share — new friends complete the first trade — will get 1 LOVE. 3 Love Exchange 1 Hope, 8 Love Exchange 1 Dream, 100% winning rate. 1 LOVE: 2, 5, 10, 20, 50, 200. 1 HOPE: 8, 10, 20, 50, 100, 500. 1 DREAM: 20, 50, 100, 200, 500, 1000. Share with love, Create our future. Dear AuroraEX users, let's help everyone around us with love, let's spread love to every corner of the world! AuroraEX, Creating Better Life! | **MLM/recruitment hook** – "Share and Win" referral lottery rewards victims for recruiting friends and family; spreads the scam through the victims' own social graph. |
| **2025-08-11 12:36** | Dear Users: To further enhance your deposit experience on the AuroraEX platform and simplify the operational process, after careful research and testing by our platform's technical team, we are pleased to announce that starting from 11 August 2025, the platform will optimise the deposit process by removing the Google Authenticator code verification requirement during the deposit process (from wallet transfer to assets). Previously, the Google Authenticator code served as a security verification measure in the deposit process, playing a role in safeguarding user funds. However, we have received feedback from some users indicating that this verification step added complexity and time costs to the deposit process. After a comprehensive assessment and technical upgrades, the platform has decided to remove this verification step to balance user experience and fund security. It is important to note that the removal of the Google Authenticator code requirement does not mean a reduction in the platform's security level. We will continue to safeguard your fund security through enhanced account login security verification, transaction password protection, and monitoring of abnormal operations. Additionally, we will not remove the Google Authenticator code requirement for the withdrawal process. If you encounter any abnormalities during use, please contact our customer service team at any time, and we will address the issue promptly. This optimisation of the deposit process is aimed at providing you with more convenient and efficient services. Thank you for your continued trust and support of our platform. If you have any questions, please feel free to contact us via the platform's online customer service or official email \[support@auroraex\[.\]info\]. This announcement is hereby made. AuroraEX, 11 August 2025 | **Asymmetric security** – 2FA removed for *deposits* (money in = easy) but kept for *withdrawals* (money out = hard). Classic scam-platform asymmetry. |
| **2025-08-30 09:07** | Dear Users: To optimize our internal platform architecture, enhance system security and operational efficiency, and provide you with a smoother, more reliable service experience, the platform will undergo internal upgrade maintenance on September 1, 2025. Specific arrangements are as follows: Maintenance Period: September 1, GMT+8 \[00:00-06:00\], estimated duration of 6 hours. Impact Scope: During maintenance, AuroraEx platform and related services (including trading operations, account inquiries, etc.) will be temporarily unavailable. We sincerely apologize for any inconvenience caused. We will expedite the upgrade process and strive to resume services ahead of schedule. Please plan your operations accordingly and stay tuned to subsequent platform notifications. For inquiries, please contact our official customer service channels. Thank you for your understanding and support! AuroraEx Limited, August 30, 2025 | **Routine maintenance cover** – first of many "upgrade/maintenance" announcements; establishes the pattern later abused to freeze withdrawals. |
| **2025-09-01 12:59** | Dear Users: To foster global user interaction and showcase the platform's value, we are now collecting self-produced videos sharing your experiences using our platform. Outstanding submissions will be featured in our global user showcase window, and participants will receive exclusive rewards. Details are as follows: 1. Submission Content: Create content based on authentic usage experiences, including but not limited to: insights on frequently used features, assistance provided by the platform, optimization suggestions, and related interesting stories. 2. Video Requirements: Format: Self-recorded video with stable, clear visuals and noise-free audio, lasting 30 seconds to 3 minutes. Content: Authentic and positive, compliant with laws, regulations, and platform rules. Originality: Plagiarism is strictly prohibited; participants bear full responsibility for any infringement. 3. Submission Method: Send completed videos to the platform's customer service channel (Online Support Portal). Simultaneously send: "Your Full Name + Platform Account" for verification and follow-up contact. 4. Screening & Display: Specialized staff will screen submissions based on authenticity, clarity, and other criteria. Approved videos will be featured on the platform homepage, event pages, etc. 5. Reward System: Users who participate in the video collection campaign as required and have their videos approved will receive 1 Heart reward. Rewards will be distributed within 7 business days and can be used for platform-hosted lottery events. 6. Important Notes: Submission constitutes consent for non-commercial display of the video by the platform. The platform reserves final interpretation rights. For inquiries, please contact customer service. We look forward to your contributions! AuroraEX, Creating a Better Life! AuroraEX Limited, September 1, 2025 | **Testimonial harvesting** – collects user "positive experience" videos (with full name + account) for promotional material; builds social proof for recruiting. |
| **2025-11-18 12:28** | Dear AuroraEX Users: Hello everyone! Today, some users reported experiencing server access lag and slow loading issues. We immediately conducted a technical investigation and are now providing the following detailed explanation: Upon verification, this server instability stems from a global-scale lag in Cloudflare's service, not from any issues within AuroraEX's own technical architecture or service deployment. As a leading global provider of cybersecurity and acceleration services, Cloudflare currently supports over 50% of the world's websites, including prominent platforms like X.com and ChatGPT. This outage represents an industry-wide disruption. Relevant technical teams are urgently addressing the issue, and normal operations are expected to resume shortly. Please be assured: This Cloudflare outage will not impact your AuroraEX account in any way. We have implemented multiple security mechanisms to ensure the integrity and safety of account information and fund data. All transaction records and asset balances remain unaffected by this outage. You can rest assured. Should you encounter persistent abnormalities during use, please report them through official customer service channels. We will follow up in real-time and provide assistance. We appreciate your understanding and support, and sincerely apologize for any inconvenience caused. AuroraEX Official Team, November 18, 2025 | **Blame-shifting pattern** – outage blamed on Cloudflare; never the platform's fault. Prefigures the "hacker attack" narrative of October 2026. |
| **2025-12-22 14:34** | Dear AuroraEX Platform Users: To maintain a healthy and orderly operating environment for the platform, protect the legitimate rights and interests of all users, and prevent malicious commission fraud and other illegal activities from harming the interests of the platform and legitimate users, the platform has decided to add an account balance threshold mechanism for commission payment. The relevant details are as follows: I. Mechanism Content: From the effective date of this announcement, users with an account balance below $25 USD will not be eligible for commission payments. Only when the account balance reaches or exceeds $25 USD will the platform calculate and pay the corresponding commission. II. Purpose of Implementation: This new mechanism aims to combat malicious commission fraud, prevent abnormal increases in platform operating costs and disruption of the commission payment system due to illegal activities, thereby protecting the commission rights of compliant users and ensuring a long-term stable cooperative relationship between the platform and its users. III. Effective Date: The new mechanism will officially take… *(effective-date boilerplate continues)* | **Referral-commission squeeze** – commissions only paid on balances ≥ $25; pressures referral earners to keep money (and recruits' money) inside the platform. |
| **2025-12-25 15:53** | Dear AuroraEx Users: Today, some users reported being unable to access web pages. After investigation, we provide the following explanation: This issue is not attributable to AuroraEX's technology or deployment. It stems from a global service disruption at Amazon Web Services (AWS) – specifically, a DNS resolution failure preventing devices from locating target service addresses. As the world's leading cloud computing platform supporting over 50% of global websites (including Snapchat, Reddit, etc.), this represents an industry-wide outage. We are closely monitoring the situation and maintaining real-time communication with AWS officials. Relevant teams are working diligently to resolve the issue, which will be addressed as soon as possible. Please rest assured. Special Note: This anomaly does not affect the security of your AuroraEx account information or funds. We maintain a robust security framework that comprehensively protects user data and assets. Rest assured. We sincerely apologize for any inconvenience caused by this disruption. We will provide updates on service restoration progress. For inquiries, please contact our official customer service. Thank you for your understanding and support! AuroraEx Official Team, December 25, 2025 | **Blame-shifting pattern #2** – outage now blamed on AWS; identical template to #904. Confirms a playbook of externalizing all problems. |
| **2026-02-06 06:06** | Dear AuroraEx Platform Users: To further optimize the platform's funds service experience, enhance user fund security, and improve the efficiency of fund transfers, the AuroraEx platform is currently conducting a systematic funds system upgrade. During the upgrade, the platform will fully promote all upgrade processes to ensure a smooth and orderly completion. Please be patient; no additional operations are required during this period. This upgrade will not affect the security of your existing funds or related rights. This upgrade will be completed within 24 hours. Once the funds system upgrade is fully completed, the platform will issue a successful upgrade notification through official channels as soon as possible, informing users of the specific details regarding the resumption of normal operations. We sincerely apologize for any inconvenience caused during the upgrade and thank you for your continued trust, understanding, and support of the AuroraEx platform! AuroraEx Platform Announcement, February 6, 2026 | **"Funds system upgrade" #1** – vague 24-hour funds-system upgrade; start of the recurring upgrade pretext that escalates into the withdrawal freeze. |
| **2026-02-12 12:27** | Dear AuroraEx Users: To optimize service experience and enhance fund security, our platform is undergoing a comprehensive upgrade of its funds system. The relevant details are as follows, and we kindly ask for your understanding: I. The core of this upgrade is the introduction of an AI system for fund management. After the upgrade, deposits and withdrawals will be smoother and more efficient for all users, further improving ease of use and processing efficiency. II. To ensure the security of user funds, this upgrade will generate new wallet addresses for all users. This is a normal upgrade operation and requires no additional action from users. Please rest assured. III. We sincerely apologize to new users for the inability to deposit funds today. Deposits will be available again tomorrow. Please be patient and thank you for your understanding and support. IV. Generating new wallet addresses takes time. We will expedite the process and ensure completion within 24 hours, notifying all users immediately. This upgrade aims to provide safer and more convenient funds services. If you have any questions during the upgrade, please contact our official customer service at any time. Thank you for your understanding and support. We will continue to improve service quality. This announcement is hereby made. AuroraEx, February 12, 2026 | **"AI" narrative enters** – AI system introduced for "fund management"; all wallet addresses regenerated. First appearance of the AI theme later used to zero out balances. |
| **2026-02-13 07:48** | Dear AuroraEx Users: The full optimization of the AI smart recognition system is now complete. Deposits have returned to normal. Please note that a new deposit address has been generated for this optimization; please do not deposit through the old address. The AI system has reset all withdrawal addresses. Please re-bind your wallet address. For users currently attempting to withdraw funds, the system will automatically reject your withdrawal. Please re-bind your withdrawal wallet address before proceeding. Withdrawals will arrive in your wallet within 1-3 business days! Thank you for your understanding and support. We will continue to improve our service quality. AuroraEx is with you! AuroraEx, February 13, 2026 | **Withdrawal reset** – AI "resets" all withdrawal addresses; pending withdrawals auto-rejected. Victims must re-bind before withdrawing – friction that strands funds. |
| **2026-03-06 14:57** | Dear Auroraex Global Users: Hello! First of all, we sincerely thank you for your continued trust and support of the Auroraex platform. Recently, due to a surge in the number of Auroraex users worldwide, the order volume for EXC products experienced an explosive increase today, leading to a brief server delay. This may have affected the user experience for some users, for which we sincerely apologize. To ensure service stability and improve the user experience, we kindly remind all users to maintain a stable and smooth network environment to avoid exacerbating operation delays due to network fluctuations. Currently, the platform's technical team has immediately activated the emergency response mechanism and is working diligently to repair and upgrade the server, continuously optimizing system capacity to quickly resolve the delay issue and restore normal service. Any further progress regarding server repair and upgrades will be announced to all users through official channels as soon as possible. Please pay attention to official announcements and there is no need to worry excessively. Once again, we sincerely apologize for any inconvenience caused by this server delay. Thank you for your understanding, patience, and support! Auroraex Platform Operations Team, March 6, 2026 | **Growth narrative** – "surge in global users" framing; flatters victims into believing the platform is thriving and popular. |
| **2026-06-29 11:05** | With the comprehensive upgrade of AuroraEX's AI technology, all AuroraEX users will enjoy a brand-new service experience. To better optimize AI margin utilization for the majority of users, the requirements for Charity Captains will change effective July 1, 2026. Charity Captain Personal asset requirement: $500. Commission: Level 1 (10%), Level 2 (7%), Level 3 (3%). Monthly total return of $200+. Please be advised. | **MLM tier formalized** – "Charity Captain" recruitment rank with $500 asset requirement and 3-level commissions; classic pyramid-structure vocabulary. |
| **2026-07-15 14:29** | Dear AuraraEX users: Due to a recent surge in global users, the platform will be conducting a dedicated upgrade and maintenance of the wallet system to optimize its smooth operation and comprehensively improve overall service quality and user experience. All preparations are now complete. The specific upgrade schedule and related precautions are as follows: I. Upgrade Time: The upgrade will officially begin at 23:00 GMT+8 today (upgrade will commence 1 hour later). The upgrade is expected to take 6-12 hours. II. Functional Impact: 1. During the system upgrade and maintenance period, all users are advised not to perform deposit or withdrawal operations to avoid any abnormal asset transactions. 2. This upgrade only affects deposit and withdrawal functions. Manual trading and AI functions will remain unaffected. III. Subsequent Notifications: After the system upgrade and debugging are completed, the platform will issue a recovery notification as soon as possible. Deposit and withdrawal functions will be restored to normal operation simultaneously. This system upgrade aims to optimize the platform's capacity and ensure stable operation for a large number of users in the future. We apologize for any inconvenience caused during the upgrade. Thank you for your understanding, cooperation, and support! AuraraEX Platform Operations Team | **Wallet "upgrade" freeze** – deposits and withdrawals suspended 6–12 hours; trading (losses) continue. Rehearsal for the October freeze. |
| **2026-07-15 20:34** | Dear AuroraEX Users: We are pleased to inform you that the AuroraEX payment system has been successfully updated. 1. Your USDT deposit address has been updated; please do not use the old address for deposits. 2. Users worldwide can now make deposits and withdrawals as normal. 3. Due to the system upgrade, your earlier withdrawal requests have been temporarily cancelled. Please resubmit them; this will not affect your ability to withdraw… *(continues with reassurance boilerplate)* | **Deposit-address swap #2** – USDT deposit address changed again; pending withdrawals cancelled. Repeated address rotation is a known scam-platform pattern. |
| **2026-08-08 07:31** | The AuroraEX AI Intelligent Trading System will undergo a comprehensive upgrade, aiming to provide users with a more accurate and comprehensive intelligent trading service. Upgrade Details: 1. The system will tailor trading opportunities based on the user's account level and available funds, with corresponding differentiated return rates. 2. After meeting specified conditions, the AI Intelligent Trading function will operate normally even on weekends. Detailed rules will be announced separately next week. Upgrade Time: GMT+8 August 8, 2026, 18:00 - August 9, 2026, 00:00. This system upgrade does not require manually disabling the AI program, and the entire upgrade process will not affect your account's AI trading function. We sincerely thank all users for their long-term trust and strong support. The platform will continue to optimize and iterate various functions to strive to create a stable and high-quality trading experience for everyone. AuroraEX Group | **AI-trading hype** – "differentiated return rates" by account level; the fake profit engine is being tuned to reward bigger deposits. |
| **2026-08-12 13:48** | 1\. The AI's profit chart is only for daily reference; you can think of it as a minimum profit target. AuroraEX will not discriminate against any trader, so please rest assured. 2. The AI technology department is currently conducting expedited testing, and the AI will be available as soon as possible this weekend. Please stay tuned. 3. All official AuroraEX information is subject to official announcements. Do not believe any rumors. If you have any questions, please contact AuroraEX's official online customer service. Thank you for your support and understanding of AuroraEX. AuroraEx Group Limited | **Expectation management** – profit chart framed as a "minimum profit target"; psychological priming for guaranteed-gains thinking. |
| **2026-08-13 11:43** | After multiple rounds of testing, our AI technology department has confirmed that the AI is available on weekends. However, due to insufficient server computing power, we can only initially offer it to those who are truly committed to and supportive of the group's development. 1. If you are a CEO or higher, please contact customer service or your leader to register for Saturday's AI trading. 2. Once your account balance reaches $3500, the AI system will automatically capture Saturday's trades. We promise to continue working to enhance the AI's functionality and provide better service in the future. Thank you for your support and understanding of AuroraEX. | **Deposit pressure** – weekend AI trading gated behind $3,500 balance / "CEO" rank; artificial scarcity to push victims to deposit more. |
| **2026-08-31 15:39** | Dear AuraraEX Users: Due to the recent surge in global user numbers, in order to optimize platform performance and comprehensively improve service quality and user experience, we will be conducting a dedicated upgrade and maintenance of the wallet system. All preparations are complete. The specific upgrade arrangements and precautions are as follows: I. Upgrade Time: The upgrade will officially begin today at 00:00 (GMT+8) and is expected to take 6 to 12 hours. II. Functional Impact: 1. During the system upgrade and maintenance period, users are advised to suspend deposit and withdrawal operations to avoid asset transaction anomalies. 2. This upgrade only affects deposit and withdrawal functions; manual trading and AI functions will not be affected. III. Subsequent Notifications: After the system upgrade and debugging are completed, the platform will issue a recovery notification as soon as possible. At that time, deposit and withdrawal functions will be restored to normal simultaneously. This system upgrade aims to optimize the platform's capacity and ensure stable service for our users in the future. We sincerely apologize for any inconvenience this may cause during the upgrade and thank you for your understanding, cooperation, and support! AuraraEX Platform Operations Team | **Wallet "upgrade" freeze #2** – identical template to #9816; the "surge in users → wallet upgrade" cycle repeats monthly. |
| **2026-09-01 05:23** | Dear Users: Due to some users' wallet address information not being updated, the platform will be undergoing a system upgrade. The technical department anticipates the upgrade will take approximately 20 minutes to complete. During the upgrade, deposit and on-chain address related functions will be temporarily affected. Please refrain from depositing funds to avoid asset anomalies. The system will automatically restore all services after the upgrade is complete, and all functions will be available normally. We apologize for any inconvenience this may cause and thank you for your understanding and support. AuroraEX Platform Operations Department | **Address-update pressure** – blames *users* for not updating wallet addresses; deposits paused 20 minutes. |
| **2026-09-01 05:41** | Dear AuroraEX User: We are pleased to inform you that the AuroraEX funding system has been updated. 1. Your USDT deposit address has been updated. Please do not use your old address to deposit funds. 2. Currently, users worldwide can deposit and withdraw funds normally. Thank you for your support and understanding of AuroraEX. | **Deposit-address swap #3** – third address rotation in the feed; each swap risks stranding funds sent to old addresses. |
| **2026-09-07 12:39** | Dear AuroraEX Users: We have received feedback from users in some regions experiencing login problems. Our technical team has determined that this issue is caused by local network conditions, and the platform service itself is functioning correctly. Suggested Solutions: 1. Clear your device's browser cache; 2. Try logging in again after switching to a different network environment. AI trading is stable and unaffected by this login issue. Trading can be executed normally. Please rest assured. We will continue to monitor network access conditions in various regions. Thank you for your understanding and support. | **Blame-shifting pattern #3** – login problems blamed on "local network conditions"; possibly regions beginning to block the platform. |
| **2026-10-08 07:35** | Dear AuroraEX Users: Following continuous optimization by our technical team, the AI trading feature has been upgraded. Effective immediately, AI trading access is being extended to more eligible users, allowing them to experience our intelligent AI trading services. Access Rules: Account balance ≥ 2,500: AI trading available once on Saturdays. Account balance ≥ 3,500: AI trading available on both Saturdays and Sundays (access granted for both days). Eligible users are advised to keep the AI feature enabled during the weekend trading period. Thank you for your continued support and trust in our platform! We will continue to refine and optimize the AI system, leveraging intelligent algorithms to create ongoing value for our users. If you have any questions, please contact online customer support or your local CEO Office. | **Final deposit push** – AI access tiers ($2,500/$3,500) widened one last time; maximizes balances before the October losses are "discovered." |
| **2026-10-13 06:31** | Dear Partners, Users, and Friends: As the new year dawns, we gather momentum and move forward together. AuroraEX Group is proud to officially announce that the AuroraEX 2027 Global User Summit will be held from January 14–16, 2027 (Thursday to Saturday) at IMPACT Muang Thong Thani, Bangkok, Thailand. Spanning three days and expected to welcome 10,000 attendees, this global user summit will be the largest offline event in AuroraEX's history. The three-day program features a main-stage summit, breakout forums, interactive exhibition zones, executive meet-and-greets, a global community celebration night, and a grand lucky draw finale. We will engage in deep, face-to-face conversations with global users, partners, and industry peers on topics including global financial markets, AI-driven trading, digital assets, and multi-asset allocation. Time: January 14, 2027 (Thursday) – January 16, 2027 (Saturday). Venue: IMPACT Muang Thong Thani, Bangkok, Thailand. Venues: Challenger Exhibition Center (Main Stage & Exhibition), IMPACT Arena (Grand Ceremony & Lucky Draw), Grand Diamond Ballroom (Gala Dinner). Format: Main Summit + Breakout Forums + Exhibition & Interaction + Community Celebration + Grand Lucky Draw + Closed-Door Gala Dinner. Audience: AuroraEX global users, partners, industry professionals, and media (registration and approval required). Detailed event information and registration details will be released soon. Please stay tuned. | **Fabricated credibility event** – a fake "2027 Global User Summit" in Bangkok with 10,000 attendees; pure legitimacy theater, announced 13 days before the "hacker attack." |
| **2026-10-14 07:27** | Dear Users: 1. Why have we been using the web version? We dedicated our entire R&D effort to training our AI trading engine. Now that the AI is fully developed, our technical team is rolling out the mobile app, which will soon be available on Google Play and the App Store. 2. Fund System Upgrade (Oct 14 – Oct 16; 3 days total): To ensure the security of funds following… *(continues with upgrade schedule and service-status details)* | **App narrative begins** – first mention of the mobile app; falsely promises Google Play/App Store availability (it was never published there). Coincides with the first "fund system upgrade." |
| **2026-10-17 07:14** | Dear Users: 1. Fund System Upgrade Completed: The comprehensive upgrade of our fund system, conducted from October 14 to October 16, has been successfully completed. The system's security architecture has been fully enhanced, providing a more robust foundation for the upcoming app launch and the processing of fund transactions. 2. Resumption of Withdrawals: Following the upgrade, the withdrawal function will officially resume next Monday (October 19). Users will then be able to initiate withdrawals as usual, with no additional action required. 3. App Launch Progress: The app is currently undergoing final testing and optimization. We anticipate a launch within the next 1–2 weeks, with the app becoming available on both Google Play and the App Store. Our technical team is working diligently to ensure a high-quality release. Throughout the upgrade period, registration, deposits, manual trading, and AI-driven trading remained fully operational. Thank you for your patience and trust. AuroraEX Group · October 17, 2026 | **Withdrawals "resume" Oct 19** – the promised resumption; deposits and AI trading never stopped. Sets the stage for the second freeze. |
| **2026-10-20 05:53** | Dear Users: Recently, potential security risks were identified during the testing of the wallet system. To fully safeguard users' asset security following the upcoming APP launch, our technical team will conduct a comprehensive improvement and upgrade of the wallet system. 1. Upgrade Schedule: This wallet system upgrade will last for two days, specifically from October 20 to October 21 (2 days total). 2. Service Status During the Upgrade: ⚠️ Withdrawal function will be suspended. Please do not attempt to make any withdrawals to avoid unexpected issues. ✅ Registration / Deposit / Manual Trading / AI Trading → All operating normally. Withdrawal function will be automatically restored once the upgrade is complete. No additional action is required on your part. We apologize for any inconvenience caused and appreciate your understanding and support. AuroraEX Group · October 20, 2026 | **Withdrawal freeze #2** – one day after "resumption," withdrawals suspended again for a "wallet system upgrade"; deposits still welcome. |
| **2026-10-22 11:06** | Dear AuroraEX Users: I. Completion of Funds System Upgrade: The funds system upgrade, conducted from October 20 to October 22, has been completed. This upgrade encompassed the security architecture and the clearing and settlement modules, establishing a more robust foundation for the upcoming launch of our mobile app and future financial transaction processing. II. Resumption of Withdrawals: Withdrawal channels are scheduled to resume on October 23, 2026. Once restored, users may submit withdrawal requests following the existing procedure; no additional actions are required. III. Mobile App Launch Progress: The mobile app is currently in the final stages of testing. We look forward to its release soon; the exact launch date will depend on the app store review process. Throughout the upgrade period, registration, deposits, manual trading, and AI-powered automated trading remained fully operational. Thank you for your patience and trust. AuroraEX Group · October 22, 2026 | **Second "resumption" promised** – withdrawals to resume Oct 23; note the shift to "app store review process" language, quietly walking back the store-launch promise. |
| **2026-10-26 17:31** | Dear AURORAEX Users: As our platform's profile and influence has grown rapidly, AURORAEX has drawn the attention of certain hacker groups, resulting in ongoing malicious attacks and harassment. We are issuing this announcement to provide an update on the situation and the measures we are taking: 1. Regarding Today's Losses: The losses incurred tonight by our AI system were the result of a hacker attack — not standard trading activity or a system malfunction. We have complete backups of all data, and there will be no actual loss of user assets; please rest assured. 2. Regarding the Suspension of Withdrawals: The hackers initially attempted to steal user funds. To ensure security, we proactively locked our fund management system, which has temporarily disabled withdrawals. While this action successfully blocked the hackers, they have since intensified their attacks. Our security team is working tirelessly to address the situation. 3. Data Security: All user data has been fully backed up, and the security of your assets remains uncompromised. 4. App Launch and Recovery Plan: We are currently fast-tracking the development of our app, which will be officially launched within 72 hours. Upon launch, all data will be restored to its state prior to the losses, all funds will be fully recovered, and withdrawal functionality will be restored. We sincerely apologize for any inconvenience this may cause and appreciate your understanding and patience. Further updates will be provided through our official channels, so please stay tuned. The AURORAEX Team, October 27, 2026 | **The "hacker attack" pivot** – AI-trading losses blamed on a fabricated hacker attack; withdrawals "proactively locked"; app promised within 72 hours as the recovery vehicle. The exit scam goes live. |
| **2026-10-27 06:10** | Following our successful prevention of a hacker attempt to steal user assets from the platform yesterday, the attackers launched a retaliatory strike, resulting in significant losses on orders placed yesterday. We understand your concerns and wish to prevent any unnecessary disputes; therefore, we are issuing this announcement: 1. We are upgrading our web-based platform to a dedicated mobile app to completely eliminate the risk of hacker attacks. The app will be available for download on our official website within 72 hours. Please keep an eye on our official site: https://auroraex\[.\]info/download.html 2. We will restore the data affected by yesterday's significant losses, ensuring that no users suffer any financial loss. 3. Once the data has been restored, withdrawal services will resume as normal. | **Herding to the APK** – "retaliatory strike" narrative; victims directed to auroraex\[.\]info/download.html within 72 hours. Note: download from *their website*, not app stores as previously promised. |
| **2026-10-29 11:35** | The app upgrade is complete. Investors may now download and install the app from the official website: https://auroraex\[.\]info/download.html. After downloading, please contact customer service to submit the required information and request data recovery. Once your data has been recovered, you will be able to resume trading and process withdrawals. As this is the initial launch of the app, please contact customer service promptly if you encounter any issues during the download or installation process. | **Malware declared "ready"** – posted ~5 minutes after the APK appeared on the server (11:30 UTC upload → 11:35 announcement). "Data recovery" via customer service = second-stage social-engineering hook. **This is the key corroboration for the campaign timeline.** |
| **2026-10-30 04:08** | Due to concerns regarding platform fund security, we are discontinuing the web version. Please download and install the app from our official website as soon as possible: https://auroraex\[.\]info/download.html. Once you have installed the app, please contact customer service to submit the required information for data recovery. After your data has been restored, you will be able to use the AI trading and withdrawal functions as usual. The web version will be shut down tonight at 00:00. We sincerely apologize for any inconvenience this may cause. Contact Support: https://chat.auroraex\[.\]net/chat.html | **Forced migration** – auto_popup: 1 (auto-opens for every visitor): web version killed at midnight; the only way to "recover funds" is installing the trojanized APK. Victims are now locked into the malware channel. |

## Appendix B

**Show Appendix B**

| **#** | **Vendor** | **Device** | **Codenames** | **Kernel versions** | **Backend** | **Matching models / notes** |
| --- | --- | --- | --- | --- | --- | --- |
| 1   | Samsung | Galaxy S25 series (S25/S25+/S25 Ultra/S25 Edge family) | —   | 6.6.98 | rmg | SM-S9310/B/N/Q/U/U1/W/Z, SC-51F, SCG31, SM-S936B/N/U/U1/W, SM-S937B/N/U/U1/W, SM-S9380/B/N/Q/U/U1/W/Z, SC-52F, SCG32 |
| 2   | Samsung | Galaxy S25+ (China) | pa2q | 6.6.98 | rmg | SM-S9360 |
| 3   | Samsung | Galaxy S25 Edge (China) | psq | 6.6.98 | rmg | SM-S9370 |
| 4   | Samsung | Galaxy Z Fold 7 | q7q | 6.6.98 | rmg | SM-F966U, SM-F966U1, SM-F966B |
| 5   | Samsung | Galaxy S24 Ultra | e3q | 6.1.145 | rmg | SM-S928U1, SM-S928W, SM-S928B, SM-S9280 (China), SM-S928U |
| 6   | Samsung | Galaxy S24+ | e2s | 6.1.157 | rmg | SM-S926B |
| 7   | Samsung | Galaxy S24 | e1s | 6.1.157 | rmg | SM-S921B, SM-S921N |
| 8   | Samsung | Galaxy S24 FE | r12s | 6.1.157 | rmg | SM-S721B |
| 9   | Samsung | Galaxy S23 Ultra | dm3q | 5.15.189 | rmg | SM-S918B, SM-S9180/N/Q/U/U1/W |
| 10  | Samsung | Galaxy S23 (base) | dm1q | 5.15.153 | rmg | SM-S911U1 (display notes "tracefs/MCAST route" variant) |
| 11  | Samsung | Galaxy A56 5G | essi | 6.6.102 | rmg | SM-A5660/B/E/S/U1/W |
| 12  | Samsung | Galaxy A36 5G | a36xq | 6.6.46 | rmg | SM-A366W |
| 13  | Samsung | Galaxy A53 5G | a53x | 5.10.237 | rmg | SM-A536E |
| 14  | Samsung | Galaxy Tab S9 | gts9 | 5.15.189 | rmg | SM-X710 |
| 15  | Google | Pixel 8a | akita | 6.1.157-android14 | pixel | —   |
| 16  | Google | Pixel 10 | blazer | 6.6.118-android15 | pixel | —   |
| 17  | Google | Pixel 6a | bluejay | 6.1.145, 6.1.157-android14 | pixel | two firmware-build payloads |
| 18  | Google | Pixel 9a | caiman | 6.1.157-android14 | pixel | —   |
| 19  | Google | Pixel 7 Pro | cheetah | 6.1.157-android14 | pixel | —   |
| 20  | Google | Pixel 9 Pro | comet | 6.1.157-android14 | pixel | —   |
| 21  | Google | Pixel 10 Pro (XL class) | cubs | 6.12.69-android16 | pixel | —   |
| 22  | Google | Pixel Fold | felix | 6.1.157-android14 | pixel | —   |
| 23  | Google | Pixel 10a-class | frankel | 6.6.118-android15 | pixel | —   |
| 24  | Google | Pixel 10 Pro XL class | grizzly | 6.12.69-android16 | pixel | —   |
| 25  | Google | Pixel 8 Pro | husky | 6.1.157-android14 | pixel | —   |
| 26  | Google | Pixel 10 Pro class | kodiak | 6.12.69-android16 | pixel | —   |
| 27  | Google | Pixel 9 Pro XL | komodo | 6.1.157-android14 | pixel | —   |
| 28  | Google | Pixel 7a | lynx | 6.1.157-android14 | pixel | —   |
| 29  | Google | Pixel 10-class | mustang | 6.6.118-android15 | pixel | —   |
| 30  | Google | Pixel 6 | oriole | 6.1.157-android14 | pixel | —   |
| 31  | Google | Pixel 7 | panther | 6.1.124, 6.1.157-android14 | pixel | two firmware-build payloads |
| 32  | Google | Pixel 10-class | rango | 6.6.118-android15 | pixel | —   |
| 33  | Google | Pixel 6 Pro | raven | 6.1.157-android14 | pixel | —   |
| 34  | Google | Pixel 8 | shiba | 6.1.157-android14 | pixel | —   |
| 35  | Google | Pixel 9-class | stallion | 6.1.157-android14 | pixel | —   |
| 36  | Google | Pixel Tablet | tangorpro | 6.1.99, 6.1.157-android14 | pixel | two firmware-build payloads |
| 37  | Google | Pixel 9a-class | tegu | 6.1.157-android14 | pixel | —   |
| 38  | Google | Pixel 9-class | tokay | 6.1.75, 6.1.157-android14 | pixel | two firmware-build payloads |
| 39  | Google | Pixel 10-class | yogi | 6.12.69-android16 | pixel | —   |
| 40  | vivo/iQOO | iQOO Neo11 / Neo13 / Neo10Pro+ / Z10TurboPro / X200U | —   | 6.6.89-android15-8-g1f71897ac249 | cn-preload | payloads/cn/g1f71897ac249.so |
| 41  | vivo/iQOO | iQOO Z10Turbo / X200 (b57) / Neo10Pro (b57) | —   | 6.6.89-android15-8-gb57af212129c | cn-preload | payloads/cn/gb57af212129c.so |
| 42  | vivo/iQOO | iQOO 13 (India) / Neo10 Global | —   | 6.6.89-android15-8-g97a9aaefab9a | cn-preload | payloads/cn/g97a9aaefab9a.so |
| 43  | vivo/iQOO | iQOO Neo10 Pro (MT6991) | —   | 6.6.89-android15-8-gf2c960562dc8 | cn-preload | payloads/cn/gf2c960562dc8.so |
| 44  | OPPO | OPPO K15 Pro+ (PMG110, MT6991) | —   | 6.6.118 (OS 16.0.9.400) | cn-preload | payloads/cn/oppo-pmg110.so |
| 45  | Xiaomi | Xiaomi 17T Pro | warhol | 6.12.38 (OS 3.0.304.0) | cn-preload | payloads/cn/xiaomi-warhol.so |
| 46  | Xiaomi | Xiaomi 14T | XIG07 | 6.1.138 (OS 3.0.7.0) | cn-preload | payloads/cn/xiaomi-xig07.so |
| 47  | Redmi | Redmi K40 | alioth (SM870) | 4.19.157-perf | cn-preload | payloads/cn/k40.so |
| 48  | OnePlus | OnePlus Pad 3 | OPD2415 | 6.6.118 (OS 16.0.9.400) | cn-exec | libcnpad3.so |

Plus the two model-independent backends (not device-specific):

| **Backend** | **Profiles** | **Coverage** |
| --- | --- | --- |
| **ghostlock** | 75  | Matches on **exact kernel release** string rather than device model — covers *any* device (any vendor) running one of ~75 kernel builds: 5.10.x (Android 12, 1 build), 5.15.x (Android 13, 7), 6.1.x (Android 14, 26), 6.6.x (Android 15, 33), 6.12.x (Android 16, 13) — mostly generic GKI (Generic Kernel Image) builds |
| **dfroot (fallback)** | generic | Attempts the XFRM/IpSecManager-based exploit (CVE-2026-43284 "DirtyFrag") on **any device** whose fingerprint didn't match a profile, up to 3 retries per boot; success marked by the /dev/df device node |

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/706791cfcddfe0ba.png)](https://www.eset.com/int/business/services/threat-intelligence/?utm_source=welivesecurity.com&utm_medium=referral&utm_campaign=wls-research&utm_content=trading-trouble-ghostbroker-roots-android-devices-darkswordbroker-targets-ios&sfdccampaignid=7011n0000017htTAAQ)
