---
title: "Glucose in the Air: Breaking CGMs Over Bluetooth"
source: https://blog.doyensec.com/2026/12/14/breaking-cgms-over-bluetooth.html
source_host: blog.doyensec.com
clip_date: 2026-12-17T11:00:58+08:00
trace_id: 1da1f0f4-bbb7-452e-bd76-adff8bfb3d29
content_hash: f29ea5827e4644e22369e7d342eede6161570c732e3b2e281094bdd83814875f
status: synced
tags: []
series: null
feed_source: Doyensec·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 24
  succeeded: 24
  failed_urls: []
notion_page_id: 43975244-d011-81b2-9149-cc10279ce307
ioc: null
---

We’re back home, after our **“Glucose in the Air: Wireless Medical IoT Without a Trust Anchor”** presentation at [Black Hat Europe](https://blackhat.com/europe/briefings/schedule/#glucose-in-the-air-wireless-medical-iot-without-a-trust-anchor-56647). In [Part 1](https://blog.doyensec.com/2026/12/10/glucose_intro.html) we introduced the Continuous Glucose Monitor (CGM) ecosystem, the four sensors we tested, and the threat model we used to test them. In this blog post we cover the technical details of the design and implementation bugs we discovered.

As a quick reminder, the [Libre 3 Plus](https://www.freestyle.abbott/en-us/products/freestyle-libre-3.html) and the [Dexcom G7](https://www.dexcom.com/g7-cgm-system) held up well, with only informational findings. The [Sinocare iCan i3](https://www.icancgm.com/products/ican-i3) and the [Sibionics GS3](https://www.sibionicscgm.com/products/sibionics-gs3-cgm-continuous-glucose-monitoring-system) did not. Between the two, we reported fifteen vulnerabilities. For brevity, this post focuses on the findings with the greatest impact on patients, from the Bluetooth link through to the vendors’ cloud infrastructure.

If you prefer slides, you can find the deck from our Black Hat Europe talk [here](https://doyensec.com/resources/Glucose_in_the_Air_Wireless_Medical_IoT_Without_a_Trust_Anchor.pdf).

## Same Recipe, Two Vendors

As covered in Part 1, the Bluetooth SIG publishes the [Continuous Glucose Monitoring Profile](https://www.bluetooth.com/specifications/specs/cgmp-1-0-2/) (CGMP) and its companion CGM Service (CGMS), which together define the standard characteristics. CGMs can reuse them, and Sinocare does: readings arrive on *CGM Measurement*, commands go through the *CGM Specific Ops Control Point*, and stored history is fetched through the *Record Access Control Point* (RACP). But what travels over them is proprietary: encrypted payloads and vendor-specific opcodes. Sibionics doesn’t: its sensor doesn’t expose the standard CGM service at all, and runs everything through its own custom one. The interesting part is what vendors build **on top** of the standard.

Sinocare and Sibionics went with almost the same recipe:

1.  **BLE “Just Works” pairing.** It can encrypt the link, but it authenticates nobody and doesn’t protect against a man-in-the-middle (MITM). Both sensors use LE Legacy Pairing with Just Works, which offers no protection against a passive listener: anyone with a cheap BLE sniffer dongle can follow the connection in Wireshark, and if the link is encrypted, capturing the pairing is enough to derive the keys.
2.  **A proprietary application-layer protocol** to make up for it, with its own authentication handshake and its own encryption.
3.  **The algorithms and the keys for that protocol ship inside the Android app**, so every install carries them.

The security of the entire platform relies on the secrecy of the hardcoded key. It’s the security equivalent of hiding the car key on the tire:

![A car key resting on top of a tire inside the wheel arch](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/60ec096133f96d3a.jpg) *Security by obscurity, visualized*

Once we extract the keys and rebuild the protocol, we end up with an unofficial client. And since the vulnerable sensors have no way to check who’s connecting, like a PIN printed on the applicator or a key exchanged with an NFC tap, the sensor can’t tell our client apart from the official app. That’s the thread connecting every finding below.

## Step Zero: Getting Past the Packers

Both apps are wrapped in commercial packers: **NetEase Yidun** (Sibionics) and **SecNeo**, also known as Bangcle (Sinocare). Opening the APKs in JADX gives you mostly loader and wrapper code, while the real application logic stays encrypted on disk.

![JADX tree of the Sibionics APK showing the netease.nis.wrapper package](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/10cf4ba0d8ce1f29.png) ![JADX tree of the Sinocare APK showing the secneo.apkwrapper package](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6cda50e98ade6300.png)

Packers protect code at rest, but the code still has to run. Our Frida script, based on [dexDump.js](https://github.com/enovella/fridroid-unpacker), hooks the Android Runtime function that loads DEX files into memory (`OpenCommon`, in `libdexfile.so` on Android 10 and later). Every time the packer hands a decrypted DEX to the runtime, the script checks the `dex\n` magic, reads the file size from the header and dumps the whole file to disk.

NetEase fought back a little. Its anti-debugging checks made the app hang as soon as Frida attached, so before dumping anything our script had to neutralize them. It fakes the `ptrace` calls the packer’s watchdog uses, redirects any thread started from the packer’s native library (`libnesec.so`) to a function that does nothing, and makes `fork` fail:

```javascript
// condensed from our Frida script

// make the packer's ptrace() watchdog believe it succeeded
Interceptor.replace(Module.getGlobalExportByName("ptrace"),
  new NativeCallback(() => 0, 'int', ['int', 'int', 'pointer', 'pointer']));

// neutralize anti-debug threads spawned by the NetEase packer
const noop = new NativeCallback(() => NULL, 'pointer', ['pointer']);
Interceptor.attach(Module.getGlobalExportByName("pthread_create"), {
  onEnter(args) {
    const m = Process.findModuleByAddress(args[2]);
    if (m && m.name.includes("libnesec.so")) args[2] = noop;
  }
});
```

After that, the app ran normally and handed us its own code. For Sibionics, the dump produced eleven DEX files. A few minutes later we had readable (if obfuscated) Java for both apps.

The packers bought the vendors some time, but not much. AI + human expertise make the difference.

## Sibionics GS3

These are the major findings we identified in the Sibionics GS3 system.

### (SIB-Q226-02) Hardcoded RC4 Key in Native Library (libdata-handle-lib2.so)

The recovered Java code didn’t contain the most interesting logic. The authentication handshake and the decoding of glucose packets were delegated over JNI to a native library bundled in the split APK: `libdata-handle-lib2.so`.

Instead of reversing every native function, we started from the outside. We hooked the JNI calls with Frida, dumped their arguments and return values, and mapped each native function to the BLE message it produced or consumed:

![Diagram: the Sibionics app makes native calls through JNI to libdata-handle-lib2.so, passing arguments and getting results and return values back; Frida hooks the JNI layer and dumps the arguments and the return values](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/64d910a786f05c84.svg)

Once we knew which functions handled encryption, Ghidra did the rest. All of them used the same 16-byte RC4 key, sitting in the library’s read-only data:

![Ghidra showing Rc4XorWithKey called with a 16-byte key from the .rodata section of libdata-handle-lib2.so, with the key bytes redacted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8c245d8af214ddcd.png) *The key bytes are redacted, obviously*

The key is global: every GS3 sensor uses it to encrypt the handshake and every glucose packet. Combined with the Just Works link (*SIB-Q226-03*), anyone who captured the initial pairing (and can therefore decrypt the link) can decrypt the measurements, or skip the sniffing entirely and open a connection of their own, as the next finding shows.

### (SIB-Q226-01) Forced Sensor Pairing

With the key and the protocol in hand, we wrote a standalone client that pairs with a GS3 sensor without the official app. The two main ingredients are easy to get:

| Ingredient | Where it comes from |
| --- | --- |
| RC4 key | Hardcoded in the app, identical for every sensor |
| A value derived from the sensor’s MAC address | The sensor uses a fixed device address instead of a rotating resolvable private address, so the address is the same in every advertisement |

Once paired, the client can do everything the official app can, and a bit more:

-   **Read real-time readings** as the sensor produces them
-   **Dump the stored history** since the sensor was activated, days or weeks of data
-   **Change the sensor’s BLE advertisement name.** The official app finds its sensor by the name in its QR code, so a renamed sensor is effectively lost to its owner
-   **Push alert thresholds** to the sensor (we didn’t observe a meaningful effect during testing)
-   **Impersonate the sensor.** With the same static key and no mutual authentication, a fake peripheral advertising the victim’s sensor name and MAC can complete the handshake with the phone and feed it made-up readings

The rename is the easiest one to show. Before our write, the sensor advertises under the name the official app expects to find, `AAC25<redacted>`. Afterwards, the same MAC address shows up as `DOYENSECMOHA`, and the app, which looks for the original name, can’t find its sensor anymore. As far as the patient is concerned, the sensor is simply gone:

*Same MAC, new name. Good luck finding it, official app*

![nRF Connect scan before and after: the sensor advertising as AAC25<redacted>, then as DOYENSECMOHA with the same MAC address](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d307754c37327ed5.png)

In the app, a rename goes through the JNI function `CgmDataHandle.setBleNameJni()`, which calls `v120_set_name` in `libdata-handle-lib2.so`. Here is our reconstruction of that function from its ARM64 disassembly:

```c
// v120_set_name() in libdata-handle-lib2.so (reconstructed from the disassembly).
// The app always calls it with flags = 1, so the packet is always encrypted.
int v120_set_name(int flags, const uint8_t *name, uint8_t name_len,
                  uint8_t *out, uint16_t out_max)
{
    uint8_t pkt[30] = {0};

    if (out == NULL || out_max < 0x12)
        return -2;

    pkt[0] = name_len + 3;                    // length
    pkt[1] = 0x11;                            // "set BLE name" opcode
    pkt[2] = name_len;
    memcpy(&pkt[3], name, name_len);          // the new name, as-is
    pkt[name_len + 3] = -sum(pkt, name_len + 3);  // 1-byte checksum

    if (flags & 1)                            // same global RC4 key as everything else
        Rc4XorWithKey(&DAT_0011f99c, 16, 0, pkt, out, name_len + 4);
    else
        memcpy(out, pkt, name_len + 4);

    return name_len + 4;
}
```

An opcode, the new name and a checksum, encrypted with the same global key as everything else. Nothing in the packet is tied to the user or to the session, so once our client is connected, the sensor accepts it like any other command.

Functions like this one also hint at a different kind of problem: the bounds checks don’t always match what’s actually copied. We didn’t go down the memory corruption path, but after spending some time with this code, we wouldn’t be surprised if both the native library and the sensor firmware had plenty more to give.

### (SIB-Q226-08) Firmware Extraction via SWD

After the software and the radio, we went physical. Once we opened the housing and removed the sensing filament, the GS3 turned out to be a tiny PCB powered by a CR1216 coin cell, built around a Nordic Semiconductor nRF5340 SoC, with a generous set of silkscreen-labeled test pads:

![Front and back of the Sibionics GS3 PCB, showing the CR1216 coin cell and the labeled test pads](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1bb4dd1cb15bf9c.jpg)

Three of those pads stand out: `SWDIO`, `SWDCLK` and `GND`, the Serial Wire Debug interface, labeled on the silkscreen for anyone who opens the case. Manufacturers use it to program and debug the MCU on the production line, and the question is always the same: was it locked before the device shipped? On Nordic chips that’s the job of **Access Port Protection (APPROTECT)**.

We clipped onto the pads and used a Flipper Zero running the [DAP Link app](https://lab.flipper.net/apps/dap_link), which turns it into a standard ARM debug probe. The board didn’t need anything fancier:

![Close-up of the GS3 PCB and its SWD test pads](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c9968200807ea669.jpg) ![Probe wires clipped onto the GS3 SWD pads](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bf32211e7b4fb51e.jpg)

The answer was no. APPROTECT was disabled, OpenOCD found a Cortex-M33 core, and we dumped the full flash:

![OpenOCD output over the Flipper Zero debug probe detecting a Cortex-M33 processor and starting a GDB server](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cf541c27c65ba6a6.png)

We didn’t spend long on the firmware itself, but confirming that it was genuine took one search. The same RC4 key from the Android library is in there, which makes sense, since the sensor needs it too:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9c9a7b76261a359a.png)

For comparison, the Sinocare board also has labeled debug pads, but there the nRF52’s AP lock was engaged and the debugger got nothing:

![OpenOCD output on the Sinocare sensor: nRF52 device has AP lock engaged, debug access is denied](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/10a0b18319a80626.png) *This is what it should look like*

That’s not necessarily the end of the story, though: APPROTECT on some nRF52 chips has been [bypassed with voltage glitching](https://i.blackhat.com/eu-20/Wednesday/eu-20-LimitedResults-Debug-Resurrection-On-nRF52-Series.pdf), a technique we didn’t try on this sensor.

### (SIB-Q226-07) IDOR Leads To Massive Glucose Reading Data Export

This is the only issue we found while analyzing the Sibionics API, and it didn’t need Bluetooth at all. The app retrieves a sensor’s glucose readings from the Sibionics cloud with a request that identifies the sensor only by its `deviceId`, a simple numeric identifier, sent in the JSON body. The backend never checks that the sensor belongs to the logged-in account.

The response is a JSON list of every reading the sensor uploaded: each record has an index, a millisecond timestamp and the glucose value.

As described in Part 1, we kept cloud testing to a minimum, so we only verified this between our own two accounts: logged in as one, we asked for the other account’s device, and got its glucose readings back.

![Burp Suite request and response: a request authenticated as one account, with another account's deviceId, returns that device's glucose readings. Hostname, endpoint path, token and device ID are redacted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/45c8eae5536458e4.png) *Hostname, endpoint path, token and device ID redacted*

This was probably the most straightforward issue of the whole research, and we deliberately limited cloud testing to our own accounts.

**Remediation status:** according to Sibionics, this issue was fixed on the server side in May 2026 (server version 1.1.18.0). We haven’t verified the fix.

## Sinocare iCan i3

These are some of the findings we identified in the Sinocare iCan i3 system.

### (SIN-Q126-03) Hardcoded Cryptographic Keys Allow BLE Traffic Decryption

Once the real DEX files were out of SecNeo, Sinocare’s protocol code was obfuscated but readable. One function stood out quickly: it took 16 bytes from a sensor response and decrypted them with AES-128-CBC, using one of two keys hardcoded right in the class. The Chinese debug string next to it literally means “decryption result”, a pretty good hint that something interesting was happening there.

![Decompiled C3663g.java: a method decrypting 16 bytes of a sensor response with one of two hardcoded AES keys (redacted), logging the result with the label decryption result](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4ac417e6cc349501.png) *Redacted keys, unredacted intentions*

That wasn’t the only one. Authentication, measurements and factory calibration each have their own AES-128 keys, and they’re all in the APK. The rest of the scheme doesn’t help much either:

-   The 16-byte IV is mostly zeros. Only four bytes change per session, and they come from the nonce the sensor sends in plaintext during the handshake
-   After decryption, the glucose bytes go through a second layer: an XOR against static lookup tables, which are also shipped in the app - obfuscation, not cryptography.

So anyone who captured the initial pairing (and can therefore decrypt the link) can decrypt the readings (*SIN-Q126-04*). More importantly for us, the decrypted traffic let us reconstruct the authentication flow message by message.

### (SIN-Q126-02) Sensor Leaks User Id During Failed Authentication Flow

The handshake runs on the standard *CGM Specific Ops Control Point* characteristic, with vendor opcodes. In short: the app asks for a nonce, derives the IV from it, and sends back the account’s **User ID** encrypted with the hardcoded key. The User ID is a 12-digit identifier from the Sinocare account that set up the sensor, stored on the sensor at first use. If it matches, a final verification step opens the channel and readings start flowing.

With the keys already public (well, in the APK), the User ID is the *only* “secret” in this protocol, and twelve digits are too many to guess over Bluetooth. So instead of guessing, we started looking for ways to make the sensor leak it, beginning with the error path: what exactly does the sensor send back when the User ID is wrong?

More than it should. The response carries a status byte, `0x01` for success and `0x02` for a rejected User ID, so far as expected. But after the `0x02`, the sensor also appends the User ID it was expecting, encrypted with the same key that’s hardcoded in the app:

![Sequence diagram: a wrong User ID is rejected, but the sensor returns the expected User ID encrypted; the attacker decrypts it and authenticates with it](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/14cc18fa902c5516.svg)

The app’s code even confirms the intent: the decrypted value from a rejection is stored in a variable called `realUserId`.

![Decompiled C3785x1.java storing the decrypted value from the rejection response as realUserId](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c1959ee443a6ef29.png)

From our client, one failed attempt with an all-zero User ID was enough:

![Terminal: authentication with User ID 000000000000 fails, and the client prints the expected User ID returned by the sensor](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aca138a97e2c0898.png)

### (SIN-Q126-01) Lack of Secure BLE Authentication in the Sinocare iCan i3 Sensor

Chaining the previous two findings gives us everything the official app has: the AES keys from the APK, the User ID from the sensor itself, and the packet format from the decrypted traffic. The result is a full sensor takeover.

![SIN-Q126-03 hardcoded AES keys plus SIN-Q126-02 User ID leak equals SIN-Q126-01 full sensor takeover, with two impacts: glucose data exfiltration and calibration tampering](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b8cc106c72fef569.svg)

The only practical precondition is that the sensor isn’t connected to its phone at that moment, since the sensor only accepts one connection at a time. That happens naturally whenever the phone is out of range or Bluetooth is off. An active attacker could also force a disconnection, for example by jamming.

### Read: Live and Stored Glucose Data

From there, our Python client authenticates and receives a new reading every three minutes, just like the official app:

 Your browser does not support the video tag.

Real-time data is only half of it. After authentication, a request on the sensor’s RACP characteristic makes it stream back every record it has stored since it was installed, in batches, as CGM Measurement notifications. In a single session, a nearby attacker can walk away with days of glucose history:

![Terminal output listing historical glucose records with timestamps and temperature, pulled from the sensor](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4f53a0514bb9688e.png)

### Write: Calibration Tampering

Reading is bad. Writing is worse.

A CGM doesn’t measure glucose directly. It measures an electrical current in the fluid under the skin, and turns it into a glucose value using **calibration parameters** that are specific to each sensor and set at the factory. When a sensor is first set up, the app downloads those parameters from Sinocare’s backend using the sensor’s serial number and writes them to the sensor with a calibration command.

The sensor accepts that command again and again, from anyone who has authenticated. And as we just saw, anyone nearby can authenticate.

We used a regular finger-prick meter as a reference. With the correct calibration, the CGM and the meter agree within the expected margin: 110 mg/dL on the app, 106 mg/dL on the meter.

![Before: the Sinocare app reads 110 mg/dL and the reference finger-prick meter reads 106 mg/dL](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3f4b899793655d12.jpg)

Then we sent calibration values where only two floats were changed. The app went from a steady line to **LOW**, with an out-of-range warning, while the meter read 122 mg/dL:

![After: the Sinocare app shows LOW with an out-of-range warning, while the reference meter reads 122 mg/dL](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/31535b6cd540e40b.jpg)

We also pushed the values the other way. In this recording from a later test, on a different sensor, the readings jump off the top of the chart: the app shows **HIGH** for about an hour, then drops back to plausible values.

 Your browser does not support the video tag.

The altered calibration persists until the correct values are written back. Someone relying on these readings could eat sugar they don’t need, or skip a correction dose they do need. Shifting the values the other way, as in the recording above, could make someone inject insulin they don’t need, or hide a real low. **When a reading drives a treatment decision, integrity is safety.**

The same lack of mutual authentication also allows impersonation: the iCan i3 uses a fixed device address rather than a rotating private one, so a cheap dongle advertising the sensor’s MAC and services can complete the handshake with the phone, using keys the attacker already has, and stream whatever values it likes.

### (SIN-Q126-07) Insecure Direct Object Reference in Measurement Export Endpoint

Sinocare’s cloud had the same class of bug as Sibionics, with a worse twist. The app lets you export your measurements to an Excel file, and the export request identifies the sensor only by its serial number. The backend doesn’t check that the sensor belongs to the requesting account, so changing the serial number returns someone else’s report: the email address tied to the sensor, and every glucose reading since it was activated.

Serial numbers aren’t hard to guess, either: they follow a predictable pattern within the same model and production batch (in our capture, the sensor even broadcast the first eight characters of its own serial number in its BLE scan response). Our two sensors, for example, were both of the format `7BA01 NNNNNN 3A`, where N is a single hexidecimal number.

Again, we only tested this between our own accounts:

![Burp Suite request and response: the export request with a sensor serial number returns an Excel report with the account email and the glucose readings. Hostname, endpoint path, tokens and email address are redacted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/daa4e808e8f0d606.png)

As with Sibionics, our testing was limited to our own accounts, with no substantial dynamic testing beyond normal application usage.

### (SIN-Q126-06) Mobile Application Sends Measurements Without Cloud Sync Consent

The last Sinocare finding is about privacy rather than security. The app has a Cloud Sync switch and a set of consents covering how your health data is stored, processed and shared, including transfers to research and development centers in the United States and China. We switched all of them off:

![Three Sinocare app settings screens with every data consent toggle and the Cloud Sync toggle switched off](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/255704fc1d45ce28.png) *Cloud Sync and every data consent switched off*

Then we restarted the app and watched its traffic through a proxy. It kept uploading glucose measurements to Sinocare’s cloud anyway:

![Burp Suite: the app uploads a glu\_upload event with a glucose value of 6.69 mmol/L to the Sinocare cloud while every consent is off. Phone, message and user identifiers are redacted](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/57272dd492e05d61.png) *A glucose reading uploaded with every consent off (phone, message and user identifiers redacted)*

For health data, this is not a detail. A user who switches off Cloud Sync and every consent expects their readings to stay on their phone, and data protection rules like the GDPR give health data special protection.

## Takeaways

**If you build these devices**, assume your app is public, because it is. Every key, algorithm and protocol detail you put in it will be read. Packers and native code slow people down; they don’t stop them. Anchor trust out of band instead: a PIN printed on the applicator, an NFC tap, something only the person holding the sensor has. Two of the four sensors we tested already do exactly that (see Part 1), so it’s not a technical problem. Treat calibration and configuration writes as safety-critical, and make failure paths boring: a rejected authentication should return nothing useful, and definitely not the secret. And lock the debug port before shipping.

**If you break these devices**, the entry cost is low. Everything in this post was done with JADX, Frida, Ghidra, a Nordic dongle, a Flipper Zero and a bit of LLM magic dust. The real test is rebuilding the protocol in your own client: once the sensor can’t tell your script from the official app, you’ve proven that pairing doesn’t authenticate anyone. Look beyond the read-only functionalities. Error responses and write commands might lead to interesting bugs.

**If you wear or prescribe one**, keep in mind that the BLE attacks shown here require someone within Bluetooth range of the sensor (the cloud bugs don’t, but only the vendors can fix those). If a glucose reading appears inconsistent with expectations or symptoms, follow the manufacturer’s guidance for verifying readings and consult a qualified healthcare professional before making treatment decisions based on potentially unreliable data.

**Disclaimer**: This research is provided for informational and cybersecurity awareness purposes only. It is not medical advice and should not be used to diagnose, treat, or manage any medical condition. Always consult a qualified healthcare professional for medical guidance.

There’s plenty left to explore. CGM readings no longer just end up on a screen: insulin pumps and automated insulin delivery systems act on them. That’s where we think this research goes next.

## Remediation Status

As described in [Part 1](https://blog.doyensec.com/2026/12/10/glucose_intro.html#findings-and-disclosure-timeline), we reported everything to both vendors under a 90-day disclosure deadline, and a European CERT was notified along the way.

Sinocare hasn’t responded since receiving our report, so we have no information about fixes for any of its findings.

After Part 1 was published, Sibionics sent us an [update on its remediation progress](https://blog.doyensec.com/2026/12/10/glucose_intro.html#update-december-11-2026). According to the vendor:

-   Two of the eight reported findings have been fixed: the IDOR covered in this post (*SIB-Q226-07*), fixed on the server side in May 2026 (server version 1.1.18.0), and the internal platform exposed in a public repository (*SIB-Q226-06*), resolved on May 7, 2026
-   An Android app update (version 01.12.00.00) addressing the insecure local storage issue (*SIB-Q226-05*) is scheduled for release on December 15, 2026
-   Firmware fixes are expected to enter a controlled release stage by December 31, 2026, with mass production of sensors running the updated firmware planned for the first quarter of 2027

We haven’t verified any of these claims.

### We hope this research and its disclosure will help manufacturers, users, institutions, and consumer advocacy groups better understand these devices’ cybersecurity risks and ultimately contribute to a healthcare ecosystem we can all trust.

If you’re interested in learning more about securing Healthcare IoT - [contact us @doyensec](mailto:info@doyensec.com)!
