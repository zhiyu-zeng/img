---
title: "MobileSec #2: 8 ways into your iPhone, Telegram and Binance say update iOS, and an app recording your mic without permission"
source: https://amin.benarieb.com/newsletter/2/
source_host: amin.benarieb.com
clip_date: 2026-12-05T08:14:22+08:00
trace_id: 52fc2225-ea1d-4fb1-8851-d034e299d444
content_hash: 8647410e3765eb0cbf58e5e77a1d5407adeeda8cd2e67b5bf869d64e8dd63c3c
status: synced
tags: []
series: null
feed_source: Amin Benarieb·移动安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 42d75244-d011-817b-9ef4-eda2cea14be0
ioc:
  cves:
    - CVE-2026-114938
    - CVE-2026-65339
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[security](https://amin.benarieb.com/tags/security/) [liveness](https://amin.benarieb.com/tags/liveness/) [biometrics](https://amin.benarieb.com/tags/biometrics/) [mobile](https://amin.benarieb.com/tags/mobile/) [ios](https://amin.benarieb.com/tags/ios/) [android](https://amin.benarieb.com/tags/android/)

This issue is a bit late: I spent the time building PoCs for the CVEs instead of writing.

November was busy. A hacked A/B testing tool served iPhone exploits on the websites of Zoom, HSBC and the BBC, and Telegram and Binance started telling users on old iOS to update. Meta found an iOS bug that let any app record the mic with no orange dot. And Colorado’s digital ID app leaked passports of 100,000 people.

## Mobile

### 8 ways an exploit kit reaches your iPhone (two are new)

![Confiant&#x27;s map: MoldyRoost ad domains reached 47 countries, led by Hong Kong](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3502071679cf2483.webp)

The big story of the month was the [Optimizely hack](https://www.stepsecurity.io/blog/optimjack-optimizely-hosted-scripts-crypto-clipper-card-skimmer). Through a flaw in the signup flow, an attacker wrote their own JavaScript into customers’ A/B testing scripts, and on November 16 that code spent most of a day on the websites of 178 companies, including Zoom, HSBC and the BBC.

For every visitor, the script [swapped crypto wallet addresses](https://www.stepsecurity.io/blog/optimjack-optimizely-hosted-scripts-crypto-clipper-card-skimmer) (you copy an address, paste it to send money, and a different one gets pasted — it’s easy to miss, so always double-check the address before you send). And not only on copy: it rewrote addresses right in the page text, in form fields, and in links and images.

It also [stole bank cards](https://blog.report-uri.com/worlds-largest-brands-infected-with-malware-via-optimizely/) from checkout forms: number, expiry date and CVV. It didn’t take the name or address, but it doesn’t need them: number, expiry date and CVV are enough to pay at many online stores.

And for iPhones on older iOS versions, the script also loaded exploits to hack the phone itself. That means the attacker breaks out of the browser and gets to data outside it. In earlier campaigns, for example, DarkSword [pulled Notes and the list of installed apps](https://zimperium.com/blog/inside-coruna-and-darksword-chains-from-web-lures-to-ios-exploitation), and Coruna [stole crypto wallet seed phrases](https://cloud.google.com/blog/topics/threat-intelligence/coruna-powerful-ios-exploit-kit).

These exploits aren’t new. Researchers identified them as Coruna (iOS 13–17.2.1) and DarkSword (iOS 18.4–18.7), the kits I wrote about in [issue #0](https://amin.benarieb.com/newsletter/0/). What’s new is the delivery through Optimizely. And now there’s one more route, [MoldyRoost](https://blog.confiant.com/p/moldyroost-a-malvertising-machine): the attackers simply bought ads on 480+ domains, and the page behind the banner picked an exploit for the visitor’s iOS version.

Here are all the known ways these kits have reached iPhones:

-   compromised websites shown to selected victims (Ukraine): [GTIG](https://cloud.google.com/blog/topics/threat-intelligence/coruna-powerful-ios-exploit-kit)
-   fake crypto exchanges: [GTIG](https://cloud.google.com/blog/topics/threat-intelligence/coruna-powerful-ios-exploit-kit)
-   old ad and analytics scripts on abandoned domains: [iVerify](https://www.iverify.com/blog/malvertising-coruna-darksword-iphone-exploits)
-   Instagram ads: [iVerify](https://www.iverify.com/blog/malvertising-coruna-darksword-iphone-exploits)
-   hacked online stores: [iVerify](https://www.iverify.com/blog/malvertising-coruna-darksword-iphone-exploits)
-   a compromised npm package: [Zimperium](https://zimperium.com/blog/inside-coruna-and-darksword-chains-from-web-lures-to-ios-exploitation)
-   the Optimizely script on 178 companies’ websites: [Report URI](https://blog.report-uri.com/worlds-largest-brands-infected-with-malware-via-optimizely/)
-   MoldyRoost’s purchased ads on 480+ domains: [Confiant](https://blog.confiant.com/p/moldyroost-a-malvertising-machine)

For iOS, all 8 routes end at the same door: WebKit. And on an iPhone you can’t pick another one: Chrome and Firefox there are WebKit under a different icon. Apple has allowed other engines in the EU since iOS 17.4, but [Mozilla says](https://blog.mozilla.org/en/mozilla/internet-policy/apple-ios-browser-engine-rules/) the conditions are unworkable, and nearly three years in, not one non-WebKit browser has shipped. To be fair, another engine wouldn’t have helped here: if the chain fails in Chrome or Firefox, MoldyRoost simply reopens the page in Safari.

The delivery channel keeps changing, but the holes stay the same, and Apple has patched all of them. The kits’ own code [says](https://blog.report-uri.com/worlds-largest-brands-infected-with-malware-via-optimizely/) iOS 26.3+ and 18.7.3+ are patched, and for devices that stay on iOS 18, Apple [pushed](https://support.apple.com/en-us/126793) the DarkSword fixes again in iOS 18.7.7. None of these kits is known to work on an up-to-date iPhone.

Some apps now warn users on old iOS versions themselves. On November 28, Telegram founder Pavel Durov [said](https://x.com/durov/status/2126453172403355908) Telegram is sending an “Update iOS” message to everyone on older iOS versions.

![Telegram&#x27;s "Update iOS to protect your phone" message](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/36fbc41ea353a2ad.webp)

The same day, CZ (Changpeng Zhao, the founder of Binance) [said](https://x.com/cz_binance/status/2126567714625880064) that users on iOS 18.4–18.7 now get a DarkSword warning. It shows up in Binance apps, Trust Wallet, CoinMarketCap and other apps in their ecosystem.

![The DarkSword warning in the Binance app](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/17f39b7712ff2830.webp)

If you see one of these, update through Settings → General → Software Update, not through a link in a message. Fake update prompts are an old trick: the Android trojan Hirudo from [issue #0](https://amin.benarieb.com/newsletter/0/) [used them](https://www.threatfabric.com/blogs/hirudo-from-fake-updates-to-patched-banking-apps) to get onto phones.

### No permission, no orange dot, still recording (CVE-2026-65339)

The rumors and fears many people had turned out to be true (in a way). Meta Red Team X published a write-up of [CVE-2026-65339](https://rtx.meta.security/exploitation/2026/11/09/CVE-2026-65339.html), a bug that let any app record from the microphone without permission. The bug was in audiomxd, the iOS audio daemon: before letting an app use the mic, it checked an identity token that the app passed in itself, instead of checking who was actually calling. So an app could simply claim to be someone who had mic access. I reproduced it on an iPhone 12 (iOS 26.0.1) and on iPadOS 26.5, and the orange dot never showed up. On an iPhone 17e (iOS 26.3) and an iPhone Duo (iOS 27.1) it didn’t work, and I couldn’t get it to record in the background either. I wish I could share it, but I believe it’s not responsible, even with the bug patched — not everyone’s updated yet.

![My proof-of-concept app for CVE-2026-65339: microphone permission is denied, yet it can record](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/09182c465c51cf52.webp)

One more reason to update: this bug is fixed in [iOS 26.6.1](https://support.apple.com/en-us/148282) and [18.7.11](https://support.apple.com/en-us/149225).

If we speculate a bit: in theory, some apps could have recorded you this way, but the risk for them is huge. Get caught once and you’re out of the App Store forever. One-off apps and app clones, of course, could do such nasty things. But I’d be more afraid of smart TVs: check out what @log4j on X [claims to have found](https://x.com/log4j/status/2113014142600953868) inside a Samsung TV (not independently confirmed yet), or just read [the article](https://www.malwarebytes.com/blog/privacy/2026/10/samsung-tvs-without-mics-may-listen-through-soundbars-researcher-says) by Danny Bradbury. Or smart speakers and voice assistants: Google [paid $68M](https://techcrunch.com/2026/01/26/google-pays-68-million-to-settle-claims-its-voice-assistant-spied-on-users/) to settle claims that its assistant recorded people who never said the wake word. Apple [paid $95M](https://www.techradar.com/pro/apple-to-pay-usd95-million-after-siri-unintentionally-recorded-private-convos) over the same thing with Siri. And Amazon Alexa now [sends every voice request](https://techcrunch.com/2025/03/15/amazons-echo-will-send-all-voice-recordings-to-the-cloud-starting-march-28/) to the cloud, with no local voice processing.

Of course, I mean listening for marketing. State spying, Pegasus-style spyware and tapped calls are a different story:)

## Biometrics

### Selfies in everyday apps

TikTok and Google both want your face in their databases. TikTok [taps Jumio](https://www.biometricupdate.com/202611/tiktok-taps-jumio-for-biometric-verification-in-ai-likeness-detection-rollout) to verify creators for its new opt-in tool that finds unauthorized AI likenesses. Google keeps [rolling out](https://blog.google/security/selfie-video-a-secure-private-and-convenient-way-to-sign-in/) selfie video sign-in for account recovery: it popped up for me while I was writing this issue:D Google says hardware signals confirm the video comes from a real camera “on supported devices”; TikTok describes no liveness check at all. Back in July, Reality Defender [enrolled a deepfaked face](https://www.realitydefender.com/insights/red-teaming-googles-new-selfie-video-sign-in) in Google’s flow twice out of two tries. Turns out liveness checks, and catching presentation and injection attacks (PAD/IAD), aren’t easy after all.

![Google&#x27;s "Add a selfie for sign-in" screen](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f2e9bf3df2d64169.webp)

Meanwhile, iOS 27.3 beta 2 [adds Unlock with Front Camera](https://www.engadget.com/2318489/iphone-duo-gets-face-unlock-with-the-latest-ios-27-beta/) to the iPhone Duo, which has no TrueDepth camera. So there’s no 3D depth check like Face ID’s. Apple itself warns it “provides convenience” and “isn’t as secure as Touch ID or Face ID”. Here’s a [video of how it works](https://x.com/milesabovetech/status/2122397440380911689).

Apple Pay, saved passwords and locked apps still ask for Touch ID. But anyone it lets in sees your messages, photos, mail and every app without its own lock, and [Tom’s Guide](https://www.tomsguide.com/phones/iphones/iphone-duo-gets-facial-unlock-thanks-to-ios-27-3-beta-but-its-not-full-face-id-heres-everything-you-need-to-know) suspects a similar-looking face might be enough. So far, the only public spoof attempt, a photo, didn’t fool it.

![The "Unlock with Front Camera" setup screen on an iPhone Duo](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e19237c27926da4.webp)

### Stolen IDs

Colorado’s digital ID app, myColorado, has been [offline since November 18](https://mycolorado.gov/), when the state’s security alerts caught someone inside the app’s Amazon cloud. About 100,000 of its 2.1 million users had their uploaded documents exposed: photos and PDFs of passports, vehicle registrations and insurance cards. The state hasn’t said how the attacker got in. The same week, [Java](https://www.tenable.com/blog/java4shell-cve-2026-114938-frequently-asked-questions-about-openjdk-rce-vulnerability), [NGINX](https://www.wiz.io/blog/nginx-http2-rce-vulnerabilities) and [PHP](https://thehackernews.com/2026/11/php-warns-of-critical-security-flaws.html) shipped fixes for critical RCEs, though nothing links them to this breach. Add Colorado’s own IT office [admitting](https://www.biometricupdate.com/202611/colorado-digital-id-breach-puts-states-technology-overhaul-in-the-spotlight) to shipping code by hand and a fragile stack from deferred maintenance, and here we are:/

And it’s not the only one this year: [Revolut](https://techcrunch.com/2026/09/12/revolut-confirms-customer-data-breach-through-fake-government-requests/) handed customers’ passports and driver’s licenses, possibly selfies too, to scammers posing as a government agency; [IDScan.net](https://www.helpnetsecurity.com/2026/09/11/idscan-net-data-breach-153-million-drivers-licenses/), a company that checks IDs, was breached, and 153 million driver’s license scans went up for sale; a [fake UK visa site](https://securityaffairs.com/192809/security/a-fake-uk-visa-site-left-100000-passports-wide-open-then-sent-lawyers-instead-of-a-fix.html) and a [Japanese hotel check-in system](https://techcrunch.com/2026/05/15/a-hotel-check-in-system-left-a-million-passports-and-drivers-licenses-open-for-anyone-to-see/) left passports and selfies in open Amazon buckets.

Stolen IDs like these can end up in verification flows. Veriff’s [Identity Fraud Report](https://www.veriff.com/reports/identity-fraud-report) says 31% of the fraudulent documents it caught started as a real person’s genuine ID, and about 9% of documents rejected for fraud showed up again at another business, roughly four weeks later. Veriff calls these “zombie identities”. It’s vendor data, but it’s exactly why a real ID alone proves nothing.

## Before You Go

-   CocoaPods Trunk goes [read-only on December 2](https://blog.cocoapods.org/CocoaPods-Specs-Repo): existing pods will still install, but no new versions can be published, security fixes included. If a dependency you ship still lives only on CocoaPods, it’s time to move it to SPM.
-   A Samsung daemon mistook an app for the system: Calif [rooted a stock Galaxy S26](https://calif.io/research/oempocalypse-part-2) from an app with zero permissions. Just like the audio daemon on iOS. Fixed in Samsung’s August and September updates.
-   Telegram’s new bot widgets run JavaScript right on your phone. A day after someone showed an RCE, Telegram moved the engine into a sandbox, and two days later [NebuSec got out of it](https://nebusec.ai/research/telegram-widget-hardening/) on Android anyway, by two different paths. Give it a month before someone builds an exploit kit around it.
-   Backdoor in iCloud? A UK tribunal [ruled](https://investigatorypowerstribunal.org.uk/wp-content/uploads/2026/11/OPEN-Judgment-Apple-Inc.-and-Privacy-Int.-Ors.pdf) that the Home Office can no longer refuse to confirm it served Apple a technical capability notice, the secret order reportedly demanding access to encrypted iCloud backups. Apple already [pulled Advanced Data Protection](https://macrumors.com/2025/02/26/advanced-data-protection-uk-need-to-know) for UK users over this order. Outside the UK, you can still turn it on. For photos alone, self-hosted [Immich](https://immich.app/) is an option.

* * *

That’s it for #2. Forward it to a colleague who’d find it useful, and reply with what you’d like me to cover next:)

See you in #3.
