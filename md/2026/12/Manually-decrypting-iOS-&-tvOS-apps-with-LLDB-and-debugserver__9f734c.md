---
title: Manually decrypting iOS & tvOS apps with LLDB and debugserver
source: https://noh.am/en/posts/decrypting/
source_host: noh.am
clip_date: 2026-12-11T10:56:43+08:00
trace_id: 531cbb7a-4214-4f64-81f9-89ff445c3c53
content_hash: d854e85f4db0ec96aca3fb76f93cc89389629d66cb7aa2c689a860937d3b4a3e
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43375244-d011-81f7-a8da-cf666aff01e9
ioc: null
---

I recently updated my Apple TV to tvOS 26.5 to play around with the newest [palera1n](https://github.com/palera1n/palera1n/releases/tag/v2.3) jailbreak release. I wanted to dump Infuse from the App Store to poke around its internals and see if I could write some custom tweaks for it. Naturally, I reached for [TrollDecrypt-tvOS](https://github.com/straight-tamago/TrollDecrypt-tvOS) but it didn’t managed to decrypt the app. The tool chain just isn’t fully updated for this environment yet.

Without a working automated decryption tool, I had to fall back to the old-school manual method of dumping the app’s decrypted memory at runtime. I initially learned this from a classic [2016 blog post](https://web.archive.org/web/20210123105651/https://kov4l3nko.github.io/blog/2016-03-01-decrypting-apps-from-appstore/), and since it’s getting harder to find modern write-ups on this, I figured I’d document the process.

## Finding the encrypted segments

When you download an app from the App Store, Apple wraps the main executable (and its extensions) in FairPlay DRM. The iOS/tvOS kernel decrypts this memory on the fly when the app is launched. If you try to throw the raw binary into IDA right now, you’ll just see garbage.

First, I pulled the encrypted `.ipa` file from the device via SSH, unzipped it, and used `otool` to find the exact offset and size of the encrypted sections inside the Mach-O binary.

```bash
% otool -l ./Payload/infuse.app/infuse | grep crypt
     cryptoff 1949696
    cryptsize 4096
      cryptid 1
```

The output tells us exactly what we need:

-   `cryptid 1`: The binary is currently encrypted
-   `cryptoff 1949696`: The encryption starts at this byte offset
-   `cryptsize 4096`: The total size of the encrypted chunk

Modern apps aren’t just a single binary though; they have plugins and extensions that are also encrypted. For Infuse, I checked the [Top Shelf](https://developer.apple.com/design/human-interface-guidelines/top-shelf) [extension](https://developer.apple.com/documentation/tvservices/tvtopshelfcontentprovider) too:

```bash
% otool -l ./Payload/infuse.app/PlugIns/tv_shelf.appex/tv_shelf | grep crypt
     cryptoff 73728
    cryptsize 4096
      cryptid 1
```

You can also visually verify this load command (`LC_ENCRYPTION_INFO_64`) using a tool like [MachOView](https://github.com/gdbinit/MachOView):

![MachOView showing the cryptid flag](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4e0fcc6909b02269.png)

![MachOView showing the cryptid flag](https://noh.am/en/posts/decrypting/macho_hu_d62a8dff2be25d8c.webp)

## Dumping the decrypted executable from memory

Since the kernel decrypts the binary when loading it into RAM, our goal is to attach a debugger to the running process, locate the decrypted segment in memory, and dump it straight to our disk.

First, I forwarded a port over USB to talk to the Apple TV using `iproxy`:

```bash
% iproxy 6666 6666
```

Then, I SSH’d into the Apple TV and fired up `debugserver`, telling it to wait for the `infuse` process to launch:

```bash
# debugserver 0.0.0.0:6666 --waitfor=infuse
debugserver-@(#)PROGRAM:LLDB  PROJECT:lldb-16.0.0
 for arm64.
Waiting to attach to process infuse...
Listening to port 6666 for a connection from 0.0.0.0...
Waiting for debugger instructions for process 0.
```

I launched Infuse on the Apple TV using the remote. The app freezes immediately because `debugserver` catches it and halts execution.

Back on my Mac, I fired up `lldb` to connect to the remote session:

```bash
% lldb
(lldbinit) platform select remote-tvos
(lldbinit) process connect connect://localhost:6666
```

Now we need to find out where the app was loaded in memory to defeat ASLR (Address Space Layout Randomization). I used the `image list` command to grab the base address of the main binary.

```bash
(lldbinit) image list infuse
[  0] 7641348F-88DA-314D-97BC-07A65AE77226 0x0000000100108000 /private/var/containers/Bundle/Application/73138C13-4B31-4C17-880B-5CE21ACD0518/infuse.app/infuse (0x0000000100108000)
```

The base address here is `0x0000000100108000`. To find the exact memory location of the decrypted segment, we just add the `cryptoff` we found earlier (`1949696`) to this base address. LLDB is smart enough to handle the math inline, so I dumped exactly `4096` bytes starting from that location into a raw binary file:

```bash
(lldbinit) memory read --force --outfile ./decrypted.bin --binary --count 4096 0x0000000100108000+1949696
```

## Patching the binary

We have the decrypted bytes, but they are just sitting in an isolated file. We need to stitch them back into our original downloaded binary, overwriting the encrypted garbage.

The trusty `dd` command is perfect for this. I piped `decrypted.bin` into the original `infuse` binary, seeking exactly to the `cryptoff` offset.

*Important: You must use `conv=notrunc` so `dd` replaces the bytes in-place without truncating the rest of the executable!*

```bash
% dd if=decrypted.bin of=Payload/infuse.app/infuse bs=1 seek=1949696 conv=notrunc
```

The bytes are patched! But we aren’t done yet. If we try to run this binary on a device, the kernel will see that `cryptid` is still set to `1`. It will try to decrypt our already decrypted segment, turning it back into garbage and crashing the app instantly.

Open the patched `infuse` binary in MachOView, navigate to the `LC_ENCRYPTION_INFO_64` block, double-click the `cryptid` value, and change it from `1` to `0`. Save the file.

## Repeat for the extension

I had to repeat the exact same process for the `tv_shelf.appex` extension. The only difference is telling `debugserver` to `--waitfor=tv_shelf`, triggering the top shelf UI on the Apple TV, and doing the math with its specific base address and offsets.

```bash
(lldbinit) image list tv_shelf
[  0] 1C08EEE5-33E4-36B4-81E3-7BC2659A4273 0x0000000100810000 /private/var/containers/Bundle/Application/BA9E888E-CAFB-4DB0-9161-12F218B2C380/infuse.app/PlugIns/tv_shelf.appex/tv_shelf (0x0000000100810000)
(lldbinit) memory read --force --outfile ./decrypted.bin --binary --count 4096 0x0000000100810000+73728
```

Stitch it back in:

```bash
% dd if=decrypted.bin of=Payload/infuse.app/PlugIns/tv_shelf.appex/tv_shelf bs=1 seek=73728 conv=notrunc
```

Patch the `cryptid` to `0` in MachOView for the extension as well.

## Packing it back up

With the main binary and all extensions fully decrypted and patched, all that was left was to zip the `Payload` folder back into an `.ipa` file:

```bash
% zip -r Infuse_8.4.5_decrypted.ipa Payload
```

This `.ipa` is now DRM-free. You can throw it into IDA Pro to reverse engineer the classes, or install it on any device using TrollStore or your favorite sideloading tool to inject tweaks;)

## Bonus: patching TrollDecrypt-tvOS

As the original issue was that TrollDecrypt-tvOS wasn’t working, I created a fork, fixed the problem and added app extension decryption. If you would prefer to skip the manual process, you can use my patched version here: [https://github.com/NohamR/TrollDecrypt-tvOS](https://github.com/NohamR/TrollDecrypt-tvOS).

## Bonus #2: decrypting 94°

I recently found my old iPad with the games I used to play when I was younger. One of them was “94°”. Sadly, it’s no longer available on the App Store. Luckily, the app was still installed on my iPad.. ![game-folder.jpeg](https://noh.am/en/posts/decrypting/game-folder_hu_e6e20a5f1b864a8.webp)

![game-folder.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ab7ac6d2c8ba5390.jpg)

After jailbreaking the iPad using `Checkra1n` and installing `debugserver`, I was able to SSH and copy the clean files. I then got the decrypted parts in memory:

```
94°.app/94° (cryptid=1 cryptoff=16384 cryptsize=22904832)
94°.app/Frameworks/Localytics.framework/Localytics (cryptid=1 cryptoff=16384 cryptsize=950272)
94°.app/Frameworks/OMSDK_Mopub.framework/OMSDK_Mopub (cryptid=1 cryptoff=16384 cryptsize=98304)
94°.app/Frameworks/ComScore.framework/ComScore (cryptid=1 cryptoff=16384 cryptsize=851968)
94°.app/Frameworks/FBSDKCoreKit_Basics.framework/FBSDKCoreKit_Basics (cryptid=1 cryptoff=16384 cryptsize=49152)
94°.app/Frameworks/Didomi.framework/Didomi (cryptid=1 cryptoff=16384 cryptsize=1556480)
```

```bash
(lldbinit) image list 94°
[  0] 3C85DC9F-3980-3B74-A555-718042667FA6 0x000000010047c000 /var/containers/Bundle/Application/829447EF-8829-41BB-9552-8E05C1ADA6D0/94°.app/94° (0x000000010047c000)
(lldbinit) image list Localytics
[  0] B7A37F53-801B-369F-B8E8-F401CD3D02A1 0x00000001028ec000 /private/var/containers/Bundle/Application/829447EF-8829-41BB-9552-8E05C1ADA6D0/94°.app/Frameworks/Localytics.framework/Localytics (0x00000001028ec000)
(lldbinit) image list OMSDK_Mopub
[  0] E2A6FD8A-1045-3816-A7D7-1ABE24FD8AAA 0x0000000102a9c000 /private/var/containers/Bundle/Application/829447EF-8829-41BB-9552-8E05C1ADA6D0/94°.app/Frameworks/OMSDK_Mopub.framework/OMSDK_Mopub (0x0000000102a9c000)
(lldbinit) image list ComScore
[  0] 9F2312A4-123A-3773-B438-B96AD913A223 0x000000010268c000 /private/var/containers/Bundle/Application/829447EF-8829-41BB-9552-8E05C1ADA6D0/94°.app/Frameworks/ComScore.framework/ComScore (0x000000010268c000)
(lldbinit) image list FBSDKCoreKit_Basics
[  0] D28E6E65-ED2B-3A00-AD55-5E8370A0D270 0x0000000102590000 /private/var/containers/Bundle/Application/829447EF-8829-41BB-9552-8E05C1ADA6D0/94°.app/Frameworks/FBSDKCoreKit_Basics.framework/FBSDKCoreKit_Basics (0x0000000102590000)
(lldbinit) image list Didomi
[  0] 0935477C-E9E7-3B34-B328-5C4152E457BB 0x0000000102380000 /private/var/containers/Bundle/Application/829447EF-8829-41BB-9552-8E05C1ADA6D0/94°.app/Frameworks/Didomi.framework/Didomi (0x0000000102380000)

(lldbinit) memory read --force --outfile ./94°.bin --binary --count 22904832 0x000000010047c000+16384
(lldbinit) memory read --force --outfile ./Localytics.bin --binary --count 950272 0x00000001028ec000+16384
(lldbinit) memory read --force --outfile ./OMSDK_Mopub.bin --binary --count 98304 0x0000000102a9c000+16384
(lldbinit) memory read --force --outfile ./ComScore.bin --binary --count 851968 0x000000010268c000+16384
(lldbinit) memory read --force --outfile ./FBSDKCoreKit_Basics.bin --binary --count 49152 0x0000000102590000+16384
(lldbinit) memory read --force --outfile ./Didomi.bin --binary --count 1556480 0x0000000102380000+16384

dd if=94°.bin of=94°.app/94° bs=1 seek=16384 conv=notrunc
dd if=Localytics.bin of=94°.app/Frameworks/Localytics.framework/Localytics bs=1 seek=16384 conv=notrunc
dd if=OMSDK_Mopub.bin of=94°.app/Frameworks/OMSDK_Mopub.framework/OMSDK_Mopub bs=1 seek=16384 conv=notrunc
dd if=ComScore.bin of=94°.app/Frameworks/ComScore.framework/ComScore bs=1 seek=16384 conv=notrunc
dd if=FBSDKCoreKit_Basics.bin of=94°.app/Frameworks/FBSDKCoreKit_Basics.framework/FBSDKCoreKit_Basics bs=1 seek=16384 conv=notrunc
dd if=Didomi.bin of=94°.app/Frameworks/Didomi.framework/Didomi bs=1 seek=16384 conv=notrunc

zip -r 94°.ipa Payload
```

I was then able to install the app on a recent iPhone!! ![game.jpeg](https://noh.am/en/posts/decrypting/game_hu_db93581e19456aa4.webp)
![game.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f5d83c316433fa20.jpg)
