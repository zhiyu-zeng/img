---
title: Pwn2Own Tokyo 2026 – Grizzl-E Smart 40A
source: https://blog.compass-security.com/2026/12/pwn2own-tokyo-2026-grizzl-e-smart-40a/
source_host: blog.compass-security.com
clip_date: 2026-12-09T01:38:39+08:00
trace_id: fd064e00-7262-4820-9879-728b254caf3c
content_hash: 777a9ace258198e1834cee824e8565a5fc6d17ac84a0e94a96bd63ff2a9a5e60
status: synced
tags: []
series: null
feed_source: Compass Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43075244-d011-815d-a0b2-f7b67ad87b86
ioc:
  cves: []
  cwes: []
  hashes:
    - ec275befa4a2eaa1f584db20f65ff16e4bca2ee7cfac9242de0af0651a178dde
  domains: []
  tools: []
  techniques: []
---

## Overview

In the previous post [Pwn2Own Tokyo 2026 – Alpine iLX-F511](https://blog.compass-security.com/2026/11/pwn2own-tokyo-2026-alpine-ilx-f511/), we covered our exploit against the Alpine IVI. Here, we look at the Grizzl-E Smart 40A charger, which we targeted for Pwn2Own Automotive 2026 in Tokyo. The latest available firmware at the time of our research and the competition was GWM-07.029.1-03_GCW-10.22-05.7.

Out of the box, the charger broadcasts its own Wi-Fi network and hosts a small local web server. To set it up, one creates an account in the manufacturer’s mobile app, connects the phone to the charger’s Wi-Fi, and uses the app to provide the charger with home Wi-Fi credentials so it can reach the Internet. From then on, the app talks to a cloud server, and the cloud server relays commands to the charger over a persistent WebSocket connection that the charger keeps open. Through this channel, users can set a charging schedule, change the maximum current, and so on. Users who’d rather not use the mobile app can instead point a PC at the charger’s Wi-Fi and configure it directly through the local web server. This local interface not only exposes the Wi-Fi setup, but also allows changing the charger’s Wi-Fi password and downloading logs.

## Analysis

When analyzing a hardware target for Pwn2Own, it’s always a priority to obtain its firmware. United Chargers does not provide an official Grizzl-E firmware download on their website. Thus, we looked at the firmware update mechanism in the mobile app. The app showed that an update was available, and we didn’t want to waste this chance to either get the backend URL to download the firmware ourselves or to capture the transmitted bytes. So, we started to analyze how the mobile app communicates with the charger.

When the user performs an action in the app, the app sends a message to a cloud server. That cloud server holds open a persistent WebSocket connection to the charger and acts as an Open Charge Point Protocol (OCPP) backend, translating app actions into OCPP messages that get pushed down the WebSocket. OCPP itself is the open standard for communication in the EV charging industry. Because the protocol is open and the Grizzl-E Smart was originally designed to interoperate with third-party apps and backends, the local web server also exposes a setting to point the charger at a different OCPP backend entirely.

To analyze the exact messages sent from the backend to the charger, we decided to MitM the WebSocket connection using mitmproxy and DNS redirection. Luckily for us, the charger does not verify the certificate, so we could intercept the WebSocket messages. Triggering a firmware update from the mobile app produced the following OCPP message from the backend to the charger. OCPP frames follow a `[MessageTypeId, UniqueId, Action, Payload]` structure; the payload here carries the firmware location:

```json
[2,"3d0a3194-9301-4e9d-bd86-301ecb69648a","UpdateFirmware",{"location":"<IP>/files/GWM-07.029-03_GCW-10.22-05.7.bin","retrieveDate":"2025-10-30T17:03:24.564Z"}]
```

The location field had no scheme, so we assumed HTTP(S) and curled it, which timed out. A quick nmap scan of the same host showed an FTP service available instead. The URL contained no credentials, so we tried anonymous FTP login and to our surprise, got straight in. This way, we got our hands on the charger’s firmware.

The Grizzl-E firmware is based on ESP-IDF version 4.4.4 ([link](https://github.com/espressif/esp-idf/tree/v4.4.4)).

```
$ file GWM-07.029.1-03_GCW-10.22-05.7.bin 
GWM-07.029.1-03_GCW-10.22-05.7.bin: ESP-IDF application image for ESP32, project name: "GrizzlyEsp", version 159d3c3-dirty, compiled on Jul  9 2025 09:22:05, IDF version: v4.4.4-dirty, entry address: 0x400814F4
```

We can thus use `esptool` on the firmware to retrieve some information:

```yaml
$ esptool.py image-info GWM-07.029.1-03_GCW-10.22-05.7.bin
[CUT BY COMPASS]

Application Information
=======================
Project name: GrizzlyEsp
App version: 159d3c3-dirty
Compile time: Jul  9 2025 09:22:05
ELF file SHA256: ec275befa4a2eaa1f584db20f65ff16e4bca2ee7cfac9242de0af0651a178dde
ESP-IDF: v4.4.4-dirty
Minimal eFuse block revision: 0.0
Maximal eFuse block revision: 0.0
Secure version: 0
```

The ESP32 uses the Xtensa instruction set, which Ghidra supports out of the box. Now, if you just open the firmware in Ghidra without any extra steps, you are going to have a bad time analyzing it. Unlike PE or ELF files, ESP32 firmware has no header describing its memory layout. That layout is documented in the chip’s datasheet, and Espressif has helpfully captured it as System View Description (SVD) files (https://github.com/espressif/svd/tree/main/svd). A Ghidra plugin, SVD-Loader-Ghidra (https://github.com/leveldown-security/SVD-Loader-Ghidra), loads those files and imports the peripheral structs and memory map, so register accesses decompile as GPIO.out instead of raw addresses. It also helps to import known ESP32 ROM function names from this gist ([link](https://gist.github.com/jmswrnr/3095b39f8b1f3631489a5db75a275875)). This write-up by jmswrnr covers the full Ghidra setup and was very helpful: [link](https://jmswrnr.com/blog/hacking-a-smart-home-device#ghidra-setup). Even with all this in place, reversing Xtensa is not really fun. Telling OS code apart from custom code is tedious, and strings and function calls hide behind layers of indirection that take time to untangle.

Nevertheless, after some time we found the web server function handlers:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ec25d402927fae30.png)](https://blog.compass-security.com/wp-content/uploads/2026/06/image-15.png)

## Vulnerability

Did you spot the vulnerability? Maybe you missed it because we ranted a bit about how annoying it is to reverse Xtensa. We didn’t have it 100% confirmed yet, but before diving deeper into the firmware, there was something we had to test.

Recall that the Grizzl-E charger allows changing the OCPP backend. Looking at the HTTP POST request that sets the backend, it turned out that the URL can be changed to any arbitrary host, with no credentials required.

The HTTP request to change the backend:

```yaml
POST /ocpp HTTP/1.1
Host: 10.0.0.12
Content-Length: 101
Accept-Language: en-US,en;q=0.9
User-Agent: Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36
Content-Type: application/x-www-form-urlencoded
Accept: */*
Origin: http://10.0.0.12
Referer: http://10.0.0.12/
Accept-Encoding: gzip, deflate, br
Connection: keep-alive

"ocppUrl=wss%3A%2F%2F10.0.0.43%2Focpp1.6%3Fstation%3D&authKey=0123456789abcdef0123&stationId=Compass"
```

The HTTP response:

```
HTTP/1.1 200 OK
Content-Type: text/html
Content-Length: 0
```

The latest firmware added a password prompt before configuration changes to the OCPP backend setting. But a look at the JavaScript shows the password check is only called from the client-side:

```javascript
sendReq('/check-password', (data) => {
  const { status } = data;
	if (status === 201) {
		_el('id01').style.display = 'block';
	} else if (status === 401) {
		alert('Invalid password');
	}
}
```

The server returns HTTP status codes `201` or `401` and the client then either reveals the config UI or shows an alert. Nothing actually gates the POST to `/ocpp`. Even if the check were server-side, the password was trivially recoverable from the firmware.

With backend changes effectively unauthenticated, the next question was what we could do with a malicious backend.

What if we host our own OCPP server and push an OCPP 1.6 `UpdateFirmware` command to the charger? Will the charger then connect to the URL via FTP, log in as anonymous, and install the firmware provided?

Two open questions remain: whether the firmware URL is whitelisted, and whether the firmware is signed.

To test this, we “quickly” vibe-coded an OCPP backend and pointed the Grizzl-E’s config at it. Through OCPP we sent the `UpdateFirmware` command, pointing at an FTP server hosting the firmware we had grabbed earlier. Within seconds, our FTP server received a connection and the Grizzl-E installed the update. Success!

Installing the legitimate firmware worked. The next question was whether we could install modified firmware. It is still faster to just try it rather than reverse the verification logic. We changed one character in an HTML file inside the firmware and pushed it to the charger. This time, the update failed.

That doesn’t necessarily mean signature verification. It could also mean that we had broken a checksum. Time to RTFM the ESP32 documentation. The docs show that ESP32 firmware images carry a checksum and a digest (validation hash). See [link](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-reference/system/ota.html). Knowing this, we (AI) wrote a Python script to recalculate both. We modified the same byte as before, recalculated the digest and CRC checksum, hosted the result on our FTP server, and sent the `UpdateFirmware` command again. This time, the charger downloaded and installed the modified firmware without error. No cryptographic signature check: we can install arbitrary firmware on the charger!

To prepare for Pwn2Own, we built a modified firmware where the `/log` page displays the Compass Security logo. Any other modification would work just as well, including fully custom ESP32 firmware. With this, our entry for the Grizzl-E was basically finished. The only issue: any other team analyzing the Grizzl-E would find this too. The vulnerability was extremely obvious, so we kept hunting for deeper bugs.

## Dead Ends and Side Quest

In our search for more bugs, we spent some time looking at the HTTP handlers in more detail. Two things caught our eyes.

The first was a function that URL-decodes received data. The pseudo-code looks like this:

```powershell
/* void url_decode_inplace(char *s) {
       size_t w = 0, extra = 0;
       for (;;) {
           size_t r = w + extra;
           char c = s[r];
           if (c == '\0') break;
           if (c == '%') {
               char h = s[r + 1], l = s[r + 2];
               int hi = (h >= 'A' && h <= 'F') ? h - 0x37 :
                        (h >= 'a' && h <= 'f') ? h - 0x57 : h - '0';
               int lo = (l >= 'A' && l <= 'F') ? l - 0x37 :
                        (l >= 'a' && l <= 'f') ? l - 0x57 : l - '0';
               s[w++] = (char)((hi << 4) | lo);
               extra += 2;
           } else if (c == '+') {
               s[w++] = ' ';
           } else {
               s[w++] = c;
           }
       }
       s[w] = '\0';
   }
*/
```

Did you spot the subtle off-by-one out of bounds read? If the last character is a `%` or a `%X`, the function will read one or two bytes past the end of the string. For inputs such as:

```
"%"
"%A"
"abc%"
"abc%A"
```

the function reads beyond the terminating `\0`. It’s a real bug, but we couldn’t find a way to weaponize it.

The handling of the firmware update URL was more interesting. The OCPP `UpdateFirmware` action carries a location field, which the handler passes through several functions on its way to the FTP client. We found two unbounded copies along that path. The first is in the function that stores the URL after parsing it out of the JSON message. The decompiled code is essentially:

```cpp
void store_firmware_url_and_date(int struct_base, char *url, char *date) {
    strcpy(struct_base + 0x0E14, url);              // no bounds check
    memcpy(struct_base + 0x4FC4, date, 0x24);       // fixed size, fine
}
```

The destination at `struct+0x0E14` is a 64-byte field in a global struct. The URL itself comes straight from `json_get_value`, with no length validation anywhere. A long enough location string walks straight off the end of the URL field and into adjacent struct members, including parameters used to spawn the FTP download task.

The second bug shows up later, when the FTP task picks up the stored URL and parses out the hostname. It calls `strchr(url, '/')` to find the separator, computes `hostname_len = slash_ptr - url_start`, and then:

`strncpy(stack_buf, url, hostname_len);    // hostname_len is attacker-controlled`

The destination is a stack buffer in a function with a 64-byte stack frame `(entry a1, 0x40)`. The length bound is the hostname length itself, derived directly from the URL. A URL with a hostname longer than 64 bytes overflows into the parent frame.

The firmware has no stack canaries, no ASLR, and no NX enforcement. On paper, it’s a super easy stack overflow. In practice, it’s Xtensa…

Xtensa uses windowed registers, return addresses live in the register window and only get spilled to the stack on a window-overflow exception, so a textbook stack overflow doesn’t quite apply. The overflow has to be deep and large enough to corrupt a spilled return address, and the spill happens at a different point in the call chain than the overflow itself. There’s documentation for all of this, but very little public material on exploiting it. In the short time we had before the competition we also did not find any way to attach a debugger to the firmware. We spent a while trying to land PC control with nothing but crash register state and educated guesses but didn’t get there. So, for the competition we decided to stick with the firmware installation primitive we already had working.

## STM Analysis

At Pwn2Own, the EV charger category included a $10,000 add-on prize for “Charging Connector Protocol/Signal Manipulation.” The rules required the entry to gain code execution on the charger and use that code execution to manipulate the protocol or signals on the charging connector. Our firmware-install primitive from the previous section gave us code execution on the ESP32. However, the ESP32 doesn’t drive the charging connector signals; a separate STM chip does. We wanted to try for the add-on, so we went looking for a way to get code execution on the STM as well.

The STM chip handles the electrical signals, including the maximum current. Its firmware ships as a binary blob embedded inside the ESP32 firmware. The two chips communicate over SPI, and on boot, the ESP32 compares the firmware name on the STM against the name of the blob it carries, and if they differ, flashes the blob to the STM. We confirmed with a logic analyzer that the STM version string is transmitted during boot:

[![](https://blog.compass-security.com/wp-content/uploads/2026/06/image-16-1024x376.png)](https://blog.compass-security.com/wp-content/uploads/2026/06/image-16.png)

The charger’s maximum current is configured with three DIP switches.

[![](https://blog.compass-security.com/wp-content/uploads/2026/06/image-19-768x1024.png)](https://blog.compass-security.com/wp-content/uploads/2026/06/image-19-scaled.png)

The STM firmware reads them and reports the value to the vehicle over the pilot wire, and to the ESP32 over SPI. The pilot wire is the control channel between charger and vehicle. The charger uses it to signal the maximum current the vehicle is allowed to draw.

We identified the STM as an STM32F730x8 and used its datasheet to build a Ghidra loader that maps the memory sections and registers. Then, to find which GPIO pins read the DIP switches, we traced the connections from the switches to the STM. They land on PC7, PC8, and PC9. After some reverse engineering of the firmware, we identified the function responsible for announcing the maximum current on the pilot wire based on those pins.

```java
undefined4 read_max_current(int param_1,undefined4 param_2,undefined4 param_3,undefined4 param_4)
{
  int iVar1;
  int *switch_pos;
  byte bitfield;
  
  (&DAT_00001901)[param_1] = 0;
  iVar1 = HAL_GPIO_ReadPin(&GPIOC,0x100);
  bitfield = iVar1 == 0;
  iVar1 = HAL_GPIO_ReadPin(&GPIOC,0x80);
  if (iVar1 == 0) {
    bitfield = bitfield | 2;
  }
  iVar1 = HAL_GPIO_ReadPin(&GPIOC,0x40);
  if (iVar1 == 0) {
    bitfield = bitfield | 4;
  }
  if (bitfield == 0) {
                    /* 16000 */
    switch_pos = &INT_00003e80;
  }
  else if (bitfield == 2) {
    switch_pos = (int *)32000;
  }
  else if (bitfield < 2) {
    switch_pos = (int *)24000;
  }
  else {
    switch_pos = (int *)40000;
  }
  set_max_current(&task_struct_master_evse,switch_pos);
  FUN_08003f64(&task_struct_master_evse,switch_pos);
  return param_4;
}
```

Because the ESP32 firmware has no signature verification, and the STM firmware ships as a blob inside it, we can embed any STM firmware we want. For the add-on, our plan was to patch `read_max_current` to ignore the DIP switches and instead always announce 40 A.

The original assembly loads 16,000 (16 A in milliamps) into r6:

`08004cee 4f f4 7a 56     mov.w      r6,#0x3e80`

Our patched version will load 40,000 instead:

`08004cee 49 f6 40 46     movw      r6, #40000`

For the competition, we agreed with the organizers that the judges would set the physical DIP switches to 16 A, and our firmware would announce 40 A regardless.

Patching the function isn’t enough on its own though. Recall that the ESP32 only reflashes the STM if the version string in the embedded blob differs from what’s currently on the STM. So, we also bumped the version string in the blob.

Modifications break the STM’s firmware checksum. Unlike the ESP32, the STM has no public documentation describing its image format, so there was no shortcut this time. After an annoyingly long reversing session, we figured out it’s a CRC16 over the whole image, except for bytes `0x200-0x300`, which hold the header (firmware version string, firmware length, and the checksum itself).

With that in hand, we wrote a script to recompute the checksum after any modification.

With the patched function, bumped version string, and recomputed checksum in place, the chain runs end to end. On the next boot after our OCPP-triggered ESP32 update, the ESP32 detects a new STM version, flashes the modified blob, and the STM communicates to the vehicle it could pull 40 A regardless of how the switches are set. Signal manipulation achieved.

## Competition

As with the Alpine, we were drawn second for the Grizzl-E. While initially disappointed, overall we were pretty happy, as there were a lot of attempts against this charger.

Our attempt against the Grizzl-E took place just a few hours after the Alpine attempt on the same day, so we were already at the venue. During our rigorous testing in the office, we found out that the firmware update can only succeed when the charger is not actively charging a car. Because we opted for the Charging Connector Signal Manipulation add-on, the ZDI initially connected the charger to a “fake car” to measure the initial current. We made sure it was disconnected again before we started our attempt. After that, everything went smoothly. The firmware update over Wi-Fi at the venue was a lot slower than what we had experienced at home, so we got a little nervous, but luckily, after a few minutes, the exploit succeeded. This exploit won us $25,000 and 4 Master of Pwn points.

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a1fa0cace0ac61c1.png)](https://blog.compass-security.com/wp-content/uploads/2026/06/image-17.png)

After the disappointing outcome the year before (see part 1), we were very happy to leave Pwn2Own Automotive with $35,000 USD and 6 Master of Pwn points, our best result across any competition we’ve entered. Afterwards, we used our time in Tokyo to chat with other contestants and see a bit of the city. A great experience, and definitely worth the long, exhausting sessions over the Christmas holidays.
