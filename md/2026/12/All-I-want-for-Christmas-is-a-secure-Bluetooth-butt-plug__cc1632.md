---
title: All I want for Christmas is a secure Bluetooth butt plug
source: https://www.pentestpartners.com/security-blog/all-i-want-for-christmas-is-a-secure-bluetooth-butt-plug/
source_host: www.pentestpartners.com
clip_date: 2026-12-23T15:14:08+08:00
trace_id: faca2f4f-3ffa-4beb-9bd4-5b4676cbe7dd
content_hash: 0fedb4a618ea8f30f1899750905653fb430d61efa4a365b1e4376a272691c17d
status: synced
tags: []
series: null
feed_source: Pen Test Partners·IoT/硬件
ai_summary: null
ai_summary_style: null
images_status:
  total: 12
  succeeded: 12
  failed_urls: []
notion_page_id: 43f75244-d011-812c-92c2-d2e6f5dc84f0
ioc: null
---

It wouldn’t be Christmas at Pen Test Partners without investigating the security of something slightly weird.

So, naturally, we’re back looking at Bluetooth butt plugs.

The device I’ve been looking at is the LoveSpouse App-Controlled range, a set of sex toys controlled through the LoveSpouse app.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b0b9b3ed322c73cc.png)

They attract a hefty price tag on EU and US sites! Luckily they’re a lot cheaper directly from China…

I was interested in how the device communicated with the app and how it established who was allowed to control it.

It wasn’t quite what I expected.

## TL;DR

-   The toys I tested used Bluetooth advertising to receive instructions, without authenticating who sent them.
-   I was able to operate the device using independent Bluetooth hardware without pairing or using the manufacturer’s app.
-   There’s a radio controlled version that uses the ISM band!
-   For an intimate device, the lack of authentication raises serious concerns around consent.
-   My Flipper PoC should show how easy it is to control devices in the wild.

## What’s in the box?

The devices I got were from the LoveSpouse App-Controlled range, I noticed from analysis of the APK that whilst they had different product codes, they all communicated using the exact same functions in the code. This suggested they were all the same hardware under-the-hood. A good indicator we’d find something interesting if we pulled them apart.

I picked up a couple of different models, all app controlled. Here is one pink and one black:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ab47e97e486f35da.png)

First order of business: void the warranty…

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a46b90eb6bdcc668.png)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/775177f1a6c26cb0.png)

Very interesting internals, no BLE chips that look familiar to me, just a single IC which must be both app and radio stuff rolled into one. A closer look:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/765b6757aeb4a06e.jpg)

C043759 and 2312HAGD turn nothing up on Google (yes I still use Google) and a 16 pin SOIC is unusual for a Bluetooth IC. There’s a 24MHz crystal on board, so I think this is actually a single-chip 2.4G receiver, not necessarily a full Bluetooth chip.

So how are they controlling it from a mobile app?!

## What’s happening over the air?

It must be Bluetooth, right? When looking at a modern Bluetooth device, I’d normally expect to see a connection being established, with the app interacting with the device through its BLE Generic Attribute Profile (GATT) services and characteristics.

However, when activating one of the vibration modes through the LoveSpouse app, all I could see were advertising packets.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/39c9da300f095328.jpg)

Looking a little closer, there was some interesting manufacturer specific data within one of these packets.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5be509b0fb7e3d48.jpg)

BLE advertising is typically used to announce the presence of a device or broadcast small amounts of information. This all happens without establishing a typical Bluetooth connection and in this case, it was being used to send instructions to the butt plug.

An interesting design choice! Why do this? Well, it means we don’t need fancy transmit hardware, we use the phone’s Bluetooth modem as a glorified GFSK transmitter.

I mean really, this is textbook hacking, using something in unintended ways. Can we be mad when devs hack systems into working? Well that depends…

## Is it encrypted, encoded, or secure in any way?

The structure of the advertising data wasn’t immediately obvious, so I started to try and identify potential packet structures. Advertising packets get two parts, AD1 and AD2, in our case they were like this:

```
 02 01 06    0e  ff  ff00  6db643ce97fe427c  e49c6c  
└─ AD#1 ─┘ └─── AD#2: Manufacturer Specific Data ───┘
```

The toys support several operating modes so I triggered several commands for each mode, extracted the advertising data and compared what changed. Once we had that data the packet fields became clearer:

|     |     |
| --- | --- |
| **Bytes** | **Meaning** |
| 02 01 06 | **AD#1 – Flags.** len 2, type 0x01, value 0x06 (LE General Discoverable, BR/EDR not supported). |
| 0e  | **AD#2 length** = 14 bytes follow. |
| ff  | AD type 0xFF = Manufacturer Specific Data. Just 1s baby! |
| ff 00 | **Company ID**, little-endian 0x00FF. Not a real SIG-assigned ID, the toy doesn’t check it, so we can make it up, right!? |
| 6d b6 43 ce 97 fe 42 7c | **8-byte fixed prefix** (the same in every packet) |
| e4 9c 6c | **3-byte command key** ( this is the only part that changes) |

I identified 10 modes including an off command, which gave me a healthy set of command keys. I suspected this was actually a short command with a trailing checksum:

|     |     |
| --- | --- |
| **Command** | **3-byte key** |
| **Off** (stop) | e5 15 7d |
| Mode 1 | e4 9c 6c |
| Mode 2 | e7 07 5e |
| Mode 3 | e6 8e 4f |
| Mode 4 | e1 31 3b |
| Mode 5 | e0 b8 2a |
| Mode 6 | e3 23 18 |
| Mode 7 | e2 aa 09 |
| Mode 8 | ed 5d f1 |
| Mode 9 | ec d4 e0 |

## Controlling the butt plug

Those of you who read my previous blog, [Start hacking Bluetooth today](https://www.pentestpartners.com/security-blog/start-hacking-bluetooth-low-energy-today-part-1/), might remember my BLE shell on Nordic dev kits. This seemed like a good opportunity to get it out again.

I wanted to establish whether I could operate the device independently of the LoveSpouse app. I first tried directly sending the same advertising data I just sniffed in Wireshark like so:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f1dff38ac71b6d9a.png)

The result?

The butt plug lit up, started vibrating, and promptly rolled off my desk and under a dusty cabinet.

Perhaps not the most sophisticated test environment, but it worked… It’s also possible to do the same with a dev board and nRFConnect but it’s a lot of mungery requiring the packet to be split for endianness fixes of different packet parts.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b9f0ab784704e514.png)

I also experimented with custom firmware on a Nordic development board, removing the need for the phone or manufacturer’s software altogether.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed5848798fbe82e6.png)

This allowed me to press the DK buttons and have any toy spring into life!

## So what?

The significant finding here wasn’t simply that I could operate the device without the LoveSpouse app. I didn’t need an account, a paired phone or an established trusted connection to, well, anything.

The device itself wasn’t authenticating the source of the instructions it received.

Given the intended use of these devices, that’s a fairly significant oversight.

## Disclosure fail

I first contacted LoveSpouse’s customer support team in August 2026, following up on several occasions between then and December. I also attempted to reach them through various social media channels.

The result? Nothing.

Despite several months of trying, I’ve yet to receive a response to a single email, tweet or post.

Given the nature of these devices and the potential implications for user consent, we felt it was important to make both existing and prospective customers aware of the risks, particularly after several months of unsuccessful attempts to engage with the manufacturer.

## Disclosure timeline

-   **August 2026:** Initial contact with LoveSpouse’s customer support team to report the security findings.
-   **August to December 2026:** Multiple follow-up emails sent, alongside attempts to establish contact through social media.
-   **December 2026:** No acknowledgement or response received from LoveSpouse. Findings disclosed publicly.

## What about the Flipper Zero?

Of course, I couldn’t resist having a look at this with a Flipper Zero. If we can flipper these, that gives us a much more realistic picture of the risks of having these toys completely unauthenticated.

The flipper’s Bluetooth chip isn’t the most capable, but advertising is one of the things it can actually do. I spent a painful amount of time drawing pixel art and a few hours later I have a working app so I can go ‘buttdriving’ and trigger devices on the go. Here’s a sneak preview of the control screen:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45336432a3abfa1c.png)

## Take it further?

At this point in a research journey I want to see how far I can reasonably push things, so I think I’ll get some more devices to let me do a nice ‘buttdriving’ demo – set up a line of toys, walk down the line and trigger them all. Like a mini representation of what would happen if someone took a flipper out for a walk around real users of these devices.

As my mother always told me, I am smart, but I’m not that smart. Cue a significant wait and the accompanying Aliexpress bill and I receive 5 brand new (hopefully) unused toys with their own remotes… wait remotes? What? These are app controlled.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9d844d0cc234c821.png)

Bother, they’re remote controlled only. I have bought the wrong ones.

So how do these work? Well, they’re probably radio, so a quick bit of gut-instinct flippering and I could control these with almost no effort:

Seems to me something the app should 100% do, so I rolled another routine in to send the Sub-GHz control messages alongside the BLE advertisements. Flipper is free to use as many peripherals in an app as you like.

Lo and behold my buttdriver now supports Sub-GHz radio controlled toys too.

But Sam, you didn’t show us the full buttdriving demo. Fear not, here it is. In this video I set the power really low (-40 dBm), then drive two 2.4G toys and one 433MHz toy at the same time. Then raise the power and turn them all off with one click:

## How much of a problem is this?

The interesting thing about this device is that the absence of a conventional Bluetooth connection isn’t necessarily a problem in itself.

It’s the absence of authentication. The device has no reliable way of distinguishing between instructions from an authorised controller and those from another transmitter.

Someone using a connected sex toy might be perfectly comfortable giving their partner control of it. That doesn’t mean they’ve consented to somebody else controlling it.

Worse still? Not a single response from the manufacturer when I tried to disclose.

No surprises that the accompanying application also included a whole swathe of application level security issues, which we will break down in a separate blog post in the new year. Again, no response from any contact listed in the mobile app.

## Conclusion

Bluetooth advertising can be a perfectly legitimate way of communicating with connected devices. However, when it’s used to send control instructions, manufacturers need to consider how those instructions are authenticated. Using secrets unique to each device, and protecting against the replay of previously transmitted instructions would all help address the underlying security problem.

It’s particularly important to consider the context in which a product is used. The consequences of a security vulnerability aren’t always about compromised accounts, stolen credentials, or exposed personal information.

Sometimes, it’s simply about who gets to press the button.

As for what I’d like for Christmas?

A little authentication would be nice.

Merry Christmas!
