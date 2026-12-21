---
title: "From RGB to RCE: Hacking a Wireless Keyboard Over the Air"
source: https://spaceraccoon.dev/from-rgb-to-rce-wireless-keyboard/
source_host: spaceraccoon.dev
clip_date: 2026-12-22T04:21:29+08:00
trace_id: 54926dc7-e2f9-4a3d-b778-e8dba3ea4542
content_hash: d74e98f81a0cab58f5a8f057a717f7c5607e8b8dea7c924a7ad2b520db52b939
status: synced
tags: []
series: null
feed_source: spaceraccoon·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43d75244-d011-819f-bdc8-e85c04fabb5b
ioc:
  cves: []
  cwes: []
  hashes:
    - 2b7e151628aed2a6abf7158809cf4f3c
  domains: []
  tools: []
  techniques: []
---

We trust wireless keyboards implicitly as “dumb” hardware, but they’re a lot smarter (and more vulnerable) than we think. At the 2026 Off By One conference, I presented a fully remote attack chain against a mass-market wireless mechanical keyboard, taking an attacker in radio range to passive keystroke recovery, keystroke injection into the host, and code execution on the keyboard’s own microcontroller.

## How a Wireless Keyboard Reaches the Host

A modern wireless keyboard talks to a host in one of two ways: over Bluetooth Low Energy using the HID-over-GATT profile, or over a 2.4 GHz wireless link to a USB dongle.

The wireless link is usually built on Nordic Semiconductor’s Enhanced ShockBurst (ESB), a lightweight wireless protocol. The keyboard is the transmitter (a PTX, in ESB terms) and the dongle is the receiver (a PRX). Meanwhile, the dongle enumerates to the host as a typical USB Human Interface Device (HID) peripheral.

The keyboard sends a HID report packet wrapped in the ESB protocol to the dongle, which is then unwrapped and relayed by the dongle to the host. The host has no way to tell a HID report relayed by the dongle from one that originated anywhere else on that ESB radio link. As such, the wireless link holds most of the critical security assumptions.

![The structure of an ESB packet carrying an encrypted HID report, showing the length and CRC fields that bound the payload.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/01463009335aec61.webp)

## The Link and Its Encryption

The difference with modern keyboards, compared to the [MouseJack](https://www.bastille.net/research/vulnerabilities/mousejack) -era generation in 2016, is that the link is encrypted. For performance and speed, one common implementation is encryption using AES in counter (CTR) mode where a keystream block is generated with AES and XORed against the HID report packet. Unfortunately, not all keyboards implement the encryption securely.

The first weakness is key selection. In the case of my keyboard, the 128-bit AES key baked into the firmware was `2b7e151628aed2a6abf7158809cf4f3c`. If that looks oddly familiar, it’s the example key printed in the [FIPS-197 AES specification](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.197-upd1.pdf). It is, for practical purposes, a public constant, but that hasn’t stopped some vendors from using it as their secret key.

Another weakness was counter block reuse. In CTR mode, the nonce/counter must never be reused under the same key, or the keystream repeats. The keyboard’s firmware initialized the counter block mostly from fixed values, with the only variable part being a cleartext per-message 7-bit counter. That leaves only 128 possible distinct keystreams that are reused across every packet.

The third weakness was that the plaintext is largely known. The firmware wrote a fixed `0xaa55` magic as the first two bytes of the encrypted region and the HID report bytes are zero in the vast majority of reports (a keyboard is idle most of the time).

Combining these three weaknesses is required for this attack because unlike typical software-based cryptographic attacks, you don’t get a neat ciphertext handed to you (in which case, just knowing the key is sufficient). Instead, you have to sniff bitstreams over the air using a wireless radio (in my case, a Seeed Studio XIAO nRF52840 radio). Due to the inherent margin of error in hardware (especially wireless), it’s not clear how you should dissect the bitstream into neat ESB packets.

![The Seeed Studio XIAO nRF52840 board used to sniff and inject over the 2.4 GHz link.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/504d3d671f8f78b1.webp)

However, because the ESB packet includes plaintext length and CRC bytes that can be used to check that the packet is well-formed, it’s possible to use them to bruteforce and validate all possible offsets in the bitstream, confirm the most likely values, and then exploit the cryptographic weaknesses to decrypt the HID reports wrapped in the ESB packets.

So far so good, but still a MouseJack-type wireless-sniffing attack. I wanted to try harder and run shellcode on the keyboard itself. To do this, I needed another protocol.

## An Unauthenticated Config Protocol Over the Air

Like a lot of modern keyboards, my keyboard supported the VIA protocol, a configuration protocol for remapping keys, editing macros, and so on. The VIA protocol was designed for a physical wired cable and wraps VIA packets in raw HID packets, so the trust model is based on physical access.

![The keyboard’s VIA configuration app, with tabs for key bindings, lighting effects, macro recording, and other settings.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/89ac77c49005c8e3.webp)

The problem was that the keyboard’s 2.4 GHz handler also used the same raw HID handler as the physical input handler, which parses any wrapped VIA packets:

```c
// radio receive -> message queue -> worker thread
void via_worker(void) {
    uint8_t buf[32];
    while (k_msgq_get(&via_msgq, buf, K_FOREVER) == 0) {
        via_set_path(VIA_PATH_24G);
        raw_hid_receive(buf, 32);   // no auth check: a radio frame is a config command
    }
}
```

There was no check that the frame came from the paired dongle or the physical cable. As such, anyone who could land a correctly-encrypted frame on the wireless link could also send VIA packets and perform supported configuration actions: read device state, dump the stored keymap, remap keys, rewrite macros, and more.

Since the wireless vector for VIA was not officially supported, I needed a little bit of creativity to reach this code path. The keyboard was an ESB transmitter, so it mostly talked and only listened in a brief window right after each of its own transmissions, waiting for the dongle’s acknowledgement (a HID acknowledgement report packet). By racing this window, I could also inject VIA-in-raw HID-in-ESB packets. Because we already recovered the per-counter keystream off-air, encrypting the forged command is trivial.

![A “trade offer” meme: the attacker gives decrypted HID input reports and receives encrypted raw HID / VIA command output reports.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c10b8c2498611ab6.webp)

The VIA protocol implementation included several useful opcodes for exploit primitives. The `dynamic_keymap_get_buffer` (0x12) and `dynamic_keymap_set_buffer` (0x13) opcodes read and stored keymap data in an EEPROM, which made it a good staging area for shellcode. However, `dynamic_keymap_get_buffer` could also be exploited to achieve an out-of-bounds write.

The opcode handler took an offset and a size, copied that many bytes into a reply region inside the worker’s 32-byte stack buffer, and sent them back. The catch was that only the *source* read was bounded against the EEPROM size. The *destination* write wasn’t bounded at all:

```c
case id_dynamic_keymap_get_buffer: {          // 0x12
    uint16_t offset = (command_data[0] << 8) | command_data[1];
    uint8_t  size   = command_data[2];        // attacker-controlled, up to 255
    uint8_t *src = ... ;
    uint8_t *data = &command_data[3];         // dest is inside the 32-byte stack buffer
    for (uint8_t i = 0; i < size; i++)        // size <= 28
        *data++ = (offset + i < ee_size) ? eeprom_read_byte(src++) : 0x00;
    break;
}
```

So a single frame copied up to 255 bytes into a 32-byte stack buffer. Walking the worker’s stack frame, the saved return address sat exactly 36 bytes above where the copy started, so write indices 36 to 39 landed precisely on the saved return address. As with any low-compute hardware, there were basically zero mitigations like stack canaries. When the worker finished and returned, it popped the overwritten bytes straight into the program counter.

There was one indirection to deal with: `get_buffer` copied bytes it *read from the keymap*, not bytes the attacker placed directly on the stack. So the exploit was two parts. First, a bounded `set_buffer` staged the target address into the keymap memory region. Then the unbounded `get_buffer` read the keymap back over the saved return address, and on return the program counter was attacker-controlled.

At this point, I could build most of the exploit with an AI agent against an emulator running the keyboard’s RTOS firmware, but this bumped against an interesting issue. The emulator I was validating against was single-threaded, so it handled faults differently than the hardware, which only became clear when I began actual testing against the hardware. This required some back-and-forth as I relayed the observed hardware outputs to the agent, and was an interesting learning point with AI-driven hardware hacking.

There was also one microcontroller-level mitigation in the way. The firmware was built with the ARM Memory Protection Unit (MPU) enabled, which marked parts of memory as execute-never. The moment the return popped a program counter inside the RAM memory address range and the core tried to fetch an instruction there, the MPU raised a fault.

Bypassing this was pretty straightforward, using classic return-oriented programming to switch the MPU control register `MPU_CTRL` off; writing zero to it disabled the MPU. So the final chain loaded a few registers, performed a write-what-where to store zero into `MPU_CTRL`, then jumped back to the real payload.

Now I was running shellcode on the keyboard. While bare metal shellcode can’t give something like a reverse shell, there are many other fun alternatives with hardware., I wanted to demonstrate that I was actually running shellcode on the keyboard microcontroller itself, and not just doing a MouseJack-style keystroke injection/sniffing. By writing to GPIO-mapped memory that controlled the keyboard’s LED indicators in a loop, I produced a smooth RGB rainbow running across the LEDs. Since the overwritten bytes were located in RAM and not in non-volatile memory, I could simply restart the keyboard to bring it back to normal operation.

## Conclusion

Hacking hardware is fun but sobering because it reveals how many “dumb” hardware features we take for granted actually rest on fairly sloppy code. Long firmware patch cycles (if they even happen at all) make it even harder to secure hardware. At the same time, it’s empowering to be able to unlock the full capabilities of your hardware (my keyboard only flashed primary colors previously) and also secure it yourself.
