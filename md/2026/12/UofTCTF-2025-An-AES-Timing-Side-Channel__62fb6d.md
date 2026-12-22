---
title: "UofTCTF 2025: An AES Timing Side-Channel"
source: https://www.da.vidbuchanan.co.uk/blog/uoftctf-timed-aes.html
source_host: www.da.vidbuchanan.co.uk
clip_date: 2026-12-22T10:27:12+08:00
trace_id: 5449c907-5c78-4563-8b56-9514ab460af6
content_hash: d7723c9a3780e254f3885ecbb3354459e8feaa81ae5a2719d2b09b2e5681a16a
status: synced
tags:
  - CTF
  - 密码学
series: null
feed_source: David Buchanan·硬件/软件逆向
ai_summary: AES解密中的逆S盒线性查找循环使执行时间取决于中间值，用300k条ns级计时日志做相关性分析可逐字节恢复末轮密钥，再逆密钥扩展得flag。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43e75244-d011-812a-be3f-c753528199d4
ioc:
  cves: []
  cwes: []
  hashes:
    - "00000000000000000000000000000000"
    - 085c118eefe65786e3b2640d9b4ac16c
    - 222badb8d6be102a111fc6cb89df2359
    - 30eaf0b534f141e11e240c23ec4c2ed0
    - 395a4a646af2d2cb6f8d6f52408d4376
    - 3fd13a5d51624c682ecefc96d8bd6f31
    - 4aedf15dd920135775274a797e8e94a4
    - 5579fd3c041bb1542ad54dc2f26822f3
    - 59db807b6d2ac19a730ecdb99f42e369
    - 6e3b6e206c624d6d313f6f755b633973
    - 74316d316e675f6c33346b735f613373
    - 7f5afe32e7ba46080c54338b78f8a561
    - 818e6a5071fb8be8d2ee113e6f9ff4bb
    - 845e4551e164748c339242f4f0d387c0
    - 8aedb8a424e6b54f623335cd0791a202
    - 9af2e2fef495bd92c7a1d6e198c0e592
    - a486ae81cc81622957840868eac1d8ee
    - a668a522391b0454aed0fedaa67283f5
    - ae3ce1efe517d36569961249192c84b1
    - b80d661f6eb376357facb0fef67393a7
    - f5ca79a098e0b83aebee758374ac96ea
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> AES解密中的逆S盒线性查找循环使执行时间取决于中间值，用300k条ns级计时日志做相关性分析可逐字节恢复末轮密钥，再逆密钥扩展得flag。
> 
> - **漏洞点：** `doSboxInv()` 用256次循环扫描 `sbox[]` 查找值，循环次数取决于输出值大小，而加密用的 `doSbox()` 是直接查表；每次解密调用160次该函数，耗时差为纳秒级。
> - **首轮泄漏位置：** 第一次 `subBytesInv()` 的输入是 `shiftRowsInv(ct ^ expandedKey[10])`，因此 `doSboxInv` 的输入为 `ct[0] ^ expandedKey[10][0]`，其耗时可作为猜测该字节的依据。
> - **攻击方法：** 对 `expandedKey[10]` 的16个字节各遍历256种猜测，计算 `np.corrcoef(times, SBOX_INV[ct[i]^guess])`（Pearson相关），取相关性最强的值；其余159次调用视为噪声。
> - **恢复密钥：** 得到末轮密钥 `085c118eefe65786e3b2640d9b4ac16c`，用 SideChannelMarvels/Stark 的 `aes_keyschedule` 逆向密钥扩展得 K00 = `74316D316E675F6C33346B735F613373`，即 flag 内容。
> - **为何不能直接泄漏 expandedKey[0]：** 猜错最低位只让循环计数差1、相关性分数几乎不变，信号被噪声淹没；而末轮路径上差一位会让 `SBOX_INV[]` 输出完全不同，所以可区分。

I'm returning to my blogging roots with another CTF writeup. My first one since 2018!

I love cryptographic side-channels, but I've never had the chance to write about them in detail. This CTF challenge caught my eye, and I think it makes for an accessible introduction to the concept. The challenge didn't have many solves though - evidently there's a need for more writeups.

Without further ado, the challenge description:

> ### Timed AES
> 
> I made my own AES implementation. To test its performance, I timed the encrypting and decryption operations. However, I noticed that the decryption is a lot slower than the encryption. Help me find out what is wrong.
> 
> Wrap the flag in the uoftctf{} format.
> 
> Author: White

(500pts, 4 solves)

You can get a copy of the challenge data here: [https://github.com/UofTCTF/uoftctf-2025-chals-public/tree/master/timed-aes](https://github.com/UofTCTF/uoftctf-2025-chals-public/tree/master/timed-aes)

### The Challenge

There are a few files in the download zip:

```
Archive:  /home/david/Downloads/aes.zip
  Length      Date    Time    Name
---------  ---------- -----   ----
 43950712  01-05-2025 03:48   out
    15653  12-12-2024 04:40   aes.c
      283  12-12-2024 04:42   aes.h
     3191  01-04-2025 17:33   chall.c
---------                     -------
 43969839                     4 files
```

`chall.c` is a CLI program that lets the user AES encrypt or decrypt messages of their choice, using a key loaded from `flag.txt`. We don't have `flag.txt`, but we *do* have `out`, which is a log of someone else using the program. Presumably, the flag was loaded as the key, at the time.

The log looks like this:

```yaml
1. Encrypt
2. Decrypt
3. Exit
> 1
Input the message to encrypt (in hex): 845E4551E164748C339242F4F0D387C0
Result: 4AEDF15DD920135775274A797E8E94A4
Encryption took 5423.000000 ns
> 1
Input the message to encrypt (in hex): 8AEDB8A424E6B54F623335CD0791A202
Result: A486AE81CC81622957840868EAC1D8EE
Encryption took 4026.000000 ns
> 1
Input the message to encrypt (in hex): 395A4A646AF2D2CB6F8D6F52408D4376
Result: 818E6A5071FB8BE8D2EE113E6F9FF4BB
Encryption took 3681.000000 ns
> 2
Input the message to decrypt (in hex): AE3CE1EFE517D36569961249192C84B1
Result: A668A522391B0454AED0FEDAA67283F5
Decryption took 48345.00 ns
[...]
```

It's a big file, and there are 300,000 total encrypt/decrypt operations logged. It still doesn't give us a key, but we *do* get to know the plaintext and ciphertext for each operation - and crucially, the time it took to execute, with nanosecond precision.

In the world of side-channel exploits, these sorts of logs are often called "traces" (if this were a hardware attack, a "trace" might be a graph of power consumption over time).

In a secure AES implementation, the timing information wouldn't tell us anything important. But this is a CTF challenge, and (spoiler alert) the implementation is insecure - and the timing information can be used to recover the key, and the flag.

### Lies, damned lies

Cryptography engineers love to talk about "constant time" implementations. On a modern computer though, nothing is truly constant-time. If you run a command like

|     |     |
| --- | --- |
| ```<br>1<br>2<br>3<br>4<br>``` | ```<br>time openssl enc -aes-128-ecb \<br>-K 00000000000000000000000000000000 \<br>-in <(echo secret) \<br>-out /dev/null<br>``` |

you'll probably get a different duration on each run. But that doesn't mean openssl is broken!

When we say "constant time", what we *really* mean is that the **execution time is not dependent on any information that's supposed to stay secret**. The wall-time of the openssl command's execution is variable, but none of those variations have anything to do with the value of the key, or the plaintext (except for its length, which could be mitigated by padding it to a fixed length). Or at least, that's the idea.

Clever tools like [TIMECOP](https://www.post-apocalyptic-crypto.org/timecop/) exist to help audit software for timing side-channels, but for this CTF we can just use our eyes.

### Code Review

Back to the challenge. We're looking for code that might take a different amount of time to execute, depending on the value of the key (since that's the secret we're trying to extract). The challenge description hints that **de** cryption is probably buggy, because you'd expect a correct implementation to have similar performance in both encrypt and decrypt modes. AES decryption is ["just"](https://www.todepond.com/wikiblogarden/better-computing/just/) the inverse of the encryption process, so any structural differences between the two ought to stick out.

If you're new to AES internals, check out the ["high level description" section on Wikipedia](https://en.wikipedia.org/wiki/Advanced_Encryption_Standard#High-level_description_of_the_algorithm) too (you don't need to understand G F (2 8) arithmetic for this, btw).

This is your last chance to review the code to see if you can spot the bug for yourself, because I'm about to tell you.

.

.

.

.

.

Ok, here's the bug:

|     |     |
| --- | --- |
| ```<br>1<br> 2<br> 3<br> 4<br> 5<br> 6<br> 7<br> 8<br> 9<br>10<br>``` | ```cpp<br>u_int8_t doSbox(u_int8_t num){<br>    return sbox[num];<br>}<br><br>u_int8_t doSboxInv(u_int8_t num){<br>    for (size_t i = 0; i < 256; i++)<br>    {<br>        if (sbox[i] == num) return i;<br>    }<br>}<br>``` |

The `doSbox()` function (used during **en** cryption) is typical\*, but `doSboxInv()` not so much.

The number of loop iterations will depend on the output value, i.e. the sbox-inverse of the input. The time differences will be on the order of nanoseconds, and we don't get to time the function individually (it gets called many times on each decryption), but that's fine because

a) we have nanosecond-precision timing information from the logs (all 300k of them)

b) we have the power of statistics on our side

![it's the meme kid who has the power of god and anime on his side](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/563d4d4a2e91901d.jpg)

\*But it would not pass secure code review! Table lookups are not-constant-time on modern hardware, due to caching etc., but exploiting *that* is much more nuanced and not practical in this context.

A less-insecure implementation would use a separate inverse-sbox lookup table, and a security-hardened implementation wouldn't use lookup tables at all.

### What information do we learn from timing?

Here's a closer look at the AES decryption function from the challenge, with some added comments.

|     |     |
| --- | --- |
| ```<br>1<br> 2<br> 3<br> 4<br> 5<br> 6<br> 7<br> 8<br> 9<br>10<br>11<br>12<br>13<br>14<br>15<br>16<br>17<br>18<br>19<br>20<br>21<br>22<br>23<br>24<br>25<br>26<br>27<br>28<br>29<br>30<br>31<br>32<br>33<br>``` | ```cpp<br>void addRoundKey(u_int8_t *roundKey, u_int8_t *block){<br>    for (size_t i = 0; i < 16; i++)<br>    {<br>        block[i] ^= roundKey[i];<br>    }<br>}<br><br>void subBytesInv(u_int8_t *block){<br>    for (size_t i = 0; i < 16; i++)<br>    {<br>        block[i] = doSboxInv(block[i]); // <- the vulnerable function<br>    }<br>}<br><br>void aesBlockDecrypt(u_int8_t *key, const u_int8_t *enc, u_int8_t *msg){<br>    u_int8_t expandedKey[16 * 11];<br>    keyExpand(key, expandedKey);<br>    memcpy(msg, enc, 16);<br><br>    addRoundKey(expandedKey + 10*16, msg);<br><br>    for (size_t i = 9; i > 0; i--)<br>    {<br>        u_int8_t *roundKey  = expandedKey + 16 * i;<br>        shiftRowsInv(msg);<br>        subBytesInv(msg);  // <- timing leaks happen in here<br>        addRoundKey(roundKey, msg);<br>        mixColumnsInv(msg);<br>    }<br>    shiftRowsInv(msg);<br>    subBytesInv(msg);  // <- and also here<br>    addRoundKey(expandedKey, msg);<br>}<br>``` |

AES-128 has 10 rounds, where the last round is slightly different (and thus happens outside of the loop). There are 10 invocations of `subBytesInv()`, each calling `doSboxInv()` 16 times - so 160 invocations of the leaky function overall.

Recall that the execution logs also tell us the plaintext and the ciphertext values.

When `subBytesInv()` is called for the first time, its input buffer will be `shiftRowsInv(ciphertext ^ expandedKey[10])` (treating expandedKey as an array of 11x 16-byte buffers). `shiftRowsInv()` is just a byte-shuffle and we can ignore it for our purposes.

When `doSboxInv()` is called for the first time, its input will be `ciphertext[0] ^ expandedKey[10][0]`.

The timing leak means that its execution time will be proportional to the integer magnitude of `inverse_sbox[ciphertext[0] ^ expandedKey[10][0]]`. Our immediate goal is to determine the value of `expandedKey[10][0]`, and there are 256 possible values.

We can't know the execution time of one function invocation individually, though - the time information we have is effectively the sum of all 160 invocations (plus the rest of the code, but we can assume that's constant).

### And, Statistics

If we guessed the correct value of `expandedKey[10][0]`, we'd expect the execution of the whole decryption to be statistically *correlated* to the integer magnitude of `inverse_sbox[ciphertext ^ expandedKey[10][0]]`, over all 300000 traces. The 159 other invocations are essentially just random noise, which the correlation function will "ignore".

We'll test all 256 possible values of `expandedKey[10][0]` and see which one produces the strongest correlation. Then, we do the same thing for the other 15 `expandedKey[10]` bytes.

Here's my solution script:

|     |     |
| --- | --- |
| ```<br>1<br> 2<br> 3<br> 4<br> 5<br> 6<br> 7<br> 8<br> 9<br>10<br>11<br>12<br>13<br>14<br>15<br>16<br>17<br>18<br>19<br>20<br>21<br>22<br>23<br>24<br>25<br>26<br>27<br>28<br>29<br>30<br>31<br>32<br>33<br>34<br>35<br>36<br>37<br>38<br>39<br>40<br>41<br>42<br>43<br>44<br>45<br>46<br>47<br>48<br>49<br>50<br>51<br>52<br>53<br>``` | ```python<br>import numpy as np<br><br>SBOX_INV = [<br>    0x52,0x09,0x6A,0xD5,0x30,0x36,0xA5,0x38,0xBF,0x40,0xA3,0x9E,0x81,0xF3,0xD7,0xFB,<br>    0x7C,0xE3,0x39,0x82,0x9B,0x2F,0xFF,0x87,0x34,0x8E,0x43,0x44,0xC4,0xDE,0xE9,0xCB,<br>    0x54,0x7B,0x94,0x32,0xA6,0xC2,0x23,0x3D,0xEE,0x4C,0x95,0x0B,0x42,0xFA,0xC3,0x4E,<br>    0x08,0x2E,0xA1,0x66,0x28,0xD9,0x24,0xB2,0x76,0x5B,0xA2,0x49,0x6D,0x8B,0xD1,0x25,<br>    0x72,0xF8,0xF6,0x64,0x86,0x68,0x98,0x16,0xD4,0xA4,0x5C,0xCC,0x5D,0x65,0xB6,0x92,<br>    0x6C,0x70,0x48,0x50,0xFD,0xED,0xB9,0xDA,0x5E,0x15,0x46,0x57,0xA7,0x8D,0x9D,0x84,<br>    0x90,0xD8,0xAB,0x00,0x8C,0xBC,0xD3,0x0A,0xF7,0xE4,0x58,0x05,0xB8,0xB3,0x45,0x06,<br>    0xD0,0x2C,0x1E,0x8F,0xCA,0x3F,0x0F,0x02,0xC1,0xAF,0xBD,0x03,0x01,0x13,0x8A,0x6B,<br>    0x3A,0x91,0x11,0x41,0x4F,0x67,0xDC,0xEA,0x97,0xF2,0xCF,0xCE,0xF0,0xB4,0xE6,0x73,<br>    0x96,0xAC,0x74,0x22,0xE7,0xAD,0x35,0x85,0xE2,0xF9,0x37,0xE8,0x1C,0x75,0xDF,0x6E,<br>    0x47,0xF1,0x1A,0x71,0x1D,0x29,0xC5,0x89,0x6F,0xB7,0x62,0x0E,0xAA,0x18,0xBE,0x1B,<br>    0xFC,0x56,0x3E,0x4B,0xC6,0xD2,0x79,0x20,0x9A,0xDB,0xC0,0xFE,0x78,0xCD,0x5A,0xF4,<br>    0x1F,0xDD,0xA8,0x33,0x88,0x07,0xC7,0x31,0xB1,0x12,0x10,0x59,0x27,0x80,0xEC,0x5F,<br>    0x60,0x51,0x7F,0xA9,0x19,0xB5,0x4A,0x0D,0x2D,0xE5,0x7A,0x9F,0x93,0xC9,0x9C,0xEF,<br>    0xA0,0xE0,0x3B,0x4D,0xAE,0x2A,0xF5,0xB0,0xC8,0xEB,0xBB,0x3C,0x83,0x53,0x99,0x61,<br>    0x17,0x2B,0x04,0x7E,0xBA,0x77,0xD6,0x26,0xE1,0x69,0x14,0x63,0x55,0x21,0x0C,0x7D<br>]<br><br># parse traces<br>traces = []<br>for trace in open("out").read().split("Input the message to decrypt (in hex): ")[1:]:<br>    inline, outline, timeline = trace.split("\n")[:3]<br>    ciphertext = bytes.fromhex(inline)<br>    plaintext = bytes.fromhex(outline.removeprefix("Result: "))<br>    duration = float(timeline.split(" ")[2])<br>    traces.append((ciphertext, plaintext, duration))<br><br>times = [trace[2] for trace in traces]<br><br>round10key = []<br>for keyi in range(16):<br>    candidates = []<br>    for candidate_key_byte in range(0x100):<br>        expected_times = [<br>            SBOX_INV[ct[keyi] ^ candidate_key_byte]<br>            for ct, pt, _ in traces<br>        ]<br><br>        correlation = np.corrcoef(times, expected_times)[0,1]<br>        candidates.append((correlation, candidate_key_byte))<br><br>    candidates.sort(reverse=True)<br>    print("=======")<br>    print(keyi)<br>    # print top candidates just to check they look sensible<br>    for corr, k in candidates[:4]:<br>        print(corr, hex(k))<br>    round10key.append(candidates[0][1])<br><br>print(bytes(round10key).hex())<br>``` |

I use [`numpy.corrcoef()`](https://numpy.org/doc/2.1/reference/generated/numpy.corrcoef.html) to measure the statistical correlation. Internally this uses "Pearson product-moment correlation" - I have no idea if that's the best option, but it works.

Running this spits out the value `085c118eefe65786e3b2640d9b4ac16c`, but that's still not a flag.

We've just leaked `expandedKey[10]`, i.e. the last round key. What we actually want is `expandedKey[0]`, or "the" AES key. Fortunately this is trivial, because the AES key schedule is invertible. The [SideChannelMarvels/Stark](https://github.com/SideChannelMarvels/Stark) repo contains a tool to invert the key schedule, like so:

```yaml
./aes_keyschedule 085c118eefe65786e3b2640d9b4ac16c 10
K00: 74316D316E675F6C33346B735F613373
K01: 9AF2E2FEF495BD92C7A1D6E198C0E592
K02: 222BADB8D6BE102A111FC6CB89DF2359
K03: B80D661F6EB376357FACB0FEF67393A7
K04: 3FD13A5D51624C682ECEFC96D8BD6F31
K05: 5579FD3C041BB1542AD54DC2F26822F3
K06: 30EAF0B534F141E11E240C23EC4C2ED0
K07: 59DB807B6D2AC19A730ECDB99F42E369
K08: F5CA79A098E0B83AEBEE758374AC96EA
K09: 7F5AFE32E7BA46080C54338B78F8A561
K10: 085C118EEFE65786E3B2640D9B4AC16C
```

All we have to do now is decode the hex value of K00, and we have the flag:

|     |     |
| --- | --- |
| ```<br>1<br>2<br>``` | ```<br>>>> bytes.fromhex("74316D316E675F6C33346B735F613373")<br>b't1m1ng_l34ks_a3s'<br>``` |

### Why not leak expandedKey\[0\] directly?

While I was writing this up, I thought "huh, wouldn't it be simpler to just leak `expandedKey[0]` directly?" - that way we'd skip the need to invert the key schedule.

Unfortunately, this doesn't work. Well, it almost works. Modifying my script to do this (replacing `SBOX_INV[ct[keyi] ^ candidate_key_byte]` with `pt[keyi] ^ candidate_key_byte`) produces the following result:

|     |     |
| --- | --- |
| ```<br>1<br>2<br>``` | ```<br>>>> bytes.fromhex("6e3b6e206c624d6d313f6f755b633973")<br>b'n;n lbMm1?ou[c9s'<br>``` |

Not the flag, but they're all ASCII characters at least. The high-order bits are mostly-correct while the low-order bits are mostly-incorrect. What's going on?

Let's say we're evaluating a particular `candidate_key_byte` value, but the LSB is wrong. `pt[keyi] ^ candidate_key_byte` will also be off-by-one, and the time it takes the leaky `doSboxInv()` function to execute will be different by only a single loop iteration. Thus, the expected correlation score for an incorrect guess may be very close to that of a correct guess. The timing leak *is* still there, but we'd need extremely high-resolution timing to tell the difference between a nearly-correct key guess and an actually-correct key guess. As-is, the signal gets lost in the noise.

Whereas, with the original leak strategy, getting the LSB off-by-one would completely change the result of `SBOX_INV[]`. Yes, there are a couple of values of `ct[keyi]` for which an off-by-one key guess will produce off-by-one loop timing, but `ct[keyi]` is ~random over the thousands of samples that we have, so most of the time a wrong guess will produce a weak correlation score.

### CTF Meta

As I said, this was my first CTF writeup since 2018. I've still been playing CTFs in the meantime, just wayyyy less consistently (and I even started some writeups but never finished them...). I used to be super competitive about CTFing, and I kinda got burnt out (along with being busier with life™). These days I try to treat CTFs more like a social event than a competitive grind, and I have more fun that way.

Thanks to the UofTCTF organizers for a fun CTF!
