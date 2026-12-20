---
title: "Keep Calm and 'CyberArmor' On: the Key's in the Door"
source: https://starlabs.sg/blog/2026/12-keep-calm-and-cyberarmor-on-the-keys-in-the-door/
source_host: starlabs.sg
clip_date: 2026-12-20T20:49:36+08:00
trace_id: e268c786-154d-41f9-a5f4-3160eded45d4
content_hash: 82893dd8c21be3b20693951d5469ef92cca6002919c518c4c3f896575d28a4c9
status: synced
tags:
  - 恶意样本
  - 脱壳与加固
series: null
feed_source: STAR Labs·漏洞研究
ai_summary: "TL;DR: 五个采取巴西诱饵的样本均用开源加固工具 CyberArmor 打包，KEK 明文存于 libcyberarmor.so，所以一个脚本就能解开所有 dex。"
ai_summary_style: key-points
images_status:
  total: 28
  succeeded: 28
  failed_urls: []
notion_page_id: 43c75244-d011-8113-8c52-c296e4bc5ffb
ioc:
  cves: []
  cwes: []
  hashes:
    - 00112233445566778899aabbccddeeff0f1e2d3c4b5a69788796a5b4c3d2e1f0
    - 015a616bc9429c1c9be6eaef0f4c46e37ccfaa36af49a475df529977e6906e36
    - 0d894d32341dadfe00ec44125c00671a8806878b50c190b9e2f32c2ede2f6bbd
    - 21e41d688988803be751468f4a19129f335e7adee76184ac59df2b7134e22f2f
    - 3e79ebd1aa98bae867a57772733d094eae1bf308d870226971ef975838cf5bf0
    - 454e8d8aeb7245bbe4b7013b97fa37799bf30cddb813fe768c7f1197ef30447e
    - 496e9428fd21beca6b7208a723999382cb4c745c6ac499b74338aa75a7a82e9b
    - 5295146148fc1e9ed94fcab0f3385d4c89c01cf307cb06a8a9a56f9983d0bd0b
    - 55b165f3386241d983450e87cb55f27c61792f088435d0a4a57cbb5fffb1a895
    - 73a47798e2eaf799c00291ab85e535eca2a1a1178b274e0f6359430322cfbf45
    - 8c59e67e601f23916cf5be81c32ad12067ba8701e4dc3e8f9da1279205974465
    - 98f00bd4536c3760bb524b68213bc21deab4d85f14cbba362df8616b328800ee
    - 9d516b85ff0d7a95c00b7c770955ce41b83d89fd8934fbed2045a7989b099abd
    - b335ebc1451f19cc3c47d62950a77bf13f6cc544e94acee4c8234d0a9405776d
    - bc6b4d3a8ec07c11eb9eb9beb49fb02548fe5e791239c82ffb9146b36d8d0c0a
    - ca1b0b1e5ec0de4b454b21763100a55a
    - d03bd3bcab7a415de57292f2d73d0239c664425b996f40d0da1c71f0157848ac
    - ddd3793df756b888b9d7d4394391a94408724f7286734ea439eb67e692ba0fc8
    - de9c6aa1e76d9da100e70d19eb75156b033d561bc4d2afb6eedd24d8a70b3df7
    - e0a644a612df6d3839906f26f4f2f7e7dc0efeb2c955579d94bfab7165b7c99b
    - e6c07270108bb36b41921b16908248d540be8683363e45fa78e7ec9d72463380
    - ed370a57eaf8fe1b0337746b1b022735d993f7b4626bfbf08b6a516364a22e74
    - fe8faaed094331b755c3ba5c55ab3dcac36a284df62d1f196d8fe59d5b464a96
  domains:
    - intranet-pontodecoleta.renovabrasil.ru
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> TL;DR: 五个采取巴西诱饵的样本均用开源加固工具 CyberArmor 打包，KEK 明文存于 libcyberarmor.so，所以一个脚本就能解开所有 dex。
> 
> - **打包方式：** 这五个样本共用同一个 KEK `73a47798…bf45`，而 CyberArmor 每次打包都会随机生成新 KEK；`guard.*` 项全部关闭，只用于加密 dex 和资源。固定标记 `CA1B0B1E…A55A` 后紧跟 32 字节 KEK。
> - **解密链：** 先读取 libcyberarmor.so 中的 KEK，再解 `assets/cyberarmor.payload`（`CAP1` | 长度 | 被 KEK 包裹的 DEK | 主体），从而得到 DEK；DEK 解开 dex 容器 `CADX`（含 4 个 dex），资源密钥为 SHA-256(DEK‖“cyberarmor-assets”)。
> - **投放链：** 投递器先用 XOR+HKDF+AES-GCM 解出两个 dex，再用 AES-CBC 加 GZIP 解出 base.apk，并交给 PackageInstaller 安装；该安装阶段与 RatHat 等无关家族共用。
> - **归因：** 注册消息中 `BTVR` 的值为 `BT-v4.5.6`，样本还包含 `itype=Slr_client`、默认值 `BTMOB`；面板路径为 `/yaarsa/private/`，与公开 BTMOB 报告一致，五个 C2 均位于巴西。
> - **检测：** 应检查 `base.apk`，而非投递器；匹配标记、payload、libcyberarmor.so、`StubApp`；作者附 YARA 规则与 `cyberarmor_unpack.py`。

Five BTMOB RAT samples from December 2026, all with Brazilian lures, hide the RAT behind [CyberArmor, an open-source Android APK hardening toolkit on GitHub](https://github.com/VexoraWebServices/CyberArmor) (MIT license, v0.1.0). The packed APKs match the format the tool produces. The one thing a normal run of the tool would not produce is the key handling, covered in “One KEK in five samples” below.

CyberArmor uses envelope encryption, the same scheme described in [Google Cloud’s envelope encryption guide](https://docs.cloud.google.com/kms/docs/envelope-encryption). A data encryption key (DEK) encrypts the app’s dex files with AES-256-GCM. A key encryption key (KEK) encrypts, or “wraps”, the DEK. The wrapped DEK sits in the APK next to the encrypted dex files, and the KEK sits in the native library `libcyberarmor.so`, right after a fixed 16-byte marker. So every packed APK carries all the keys needed to decrypt itself. Figure 1 shows the bytes, taken from sample de9c6aa1.

![Byte layout of the KEK in libcyberarmor.so, the payload file, the decryption steps and the inflated dex container](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6402c6af23c699aa.png) *Figure 1. Where CyberArmor keeps its keys, with the real bytes from de9c6aa1.*

## Samples

| sample | dropper label | C2  | first seen |
| --- | --- | --- | --- |
| 3e79ebd1 | CARTAO DE TODOS | 45.158.8.80 | 2026-12-19 |
| de9c6aa1 | Resgate De Pontos Banco Do Brasil Livelo | 151.243.236.126 | 2026-12-19 |
| 55b165f3 | Quinto andar. | 138.255.160.138 | 2026-12-20 |
| fe8faaed | PipocaPlay | 191.234.192.224 | 2026-12-15 |
| 015a616b | POSTO DE COLETA ML | 109.111.45.169 | 2026-12-18 |

Full SHA-256 hashes of each dropper and its `base.apk` are in the IOCs section.

The rest of this post follows de9c6aa1 from the APK a victim installs down to the C2. The other four samples were unpacked the same way.

The dropper only drops `base.apk`. None of the CyberArmor files are in the dropper itself. They only appear once the dropper’s installer stage has decrypted and extracted `base.apk`, so the detection rules at the end match `base.apk`, not the dropper.

```fallback
de9c6aa1.apk (dropper)
  rse.safz.Utqox        decrypts two dex files from its assets            Figures 2-5
  ...Bfesetyyd          decrypts a 5.3 MB asset into base.apk, installs it Figures 6-8
base.apk (CyberArmor)
  com.cyberarmor.stub.StubApp   KEK unwraps the DEK, DEK decrypts 4 dex   Figures 9-15
BTMOB RAT (4 dex files)
  oy / py / je / e0     encrypted config, C2 151.243.236.126              Figures 16-21
```

Class names such as `Utqox`, `Bfesetyyd`, `oy` and `je` are random names chosen by the obfuscator. They mean nothing and change between samples. We use them only to point at the class in the screenshots.

## Stage 1: the dropper’s dex loader

The dropper’s `Application` class is `rse.safz.Utqox`. It holds four byte arrays: `XK`, `K1`, `K2` and `NM`. `master()` XORs `K1` and `K2` with `XK` to build a 32-byte master key, `s()` decodes strings with the same `XK`, and `sk()` returns the constant 146 (Figure 2). `NM` decodes to two asset names, `9bn8ufymsth5c.idx` and `ntyswxphgfxz7.idx`.

![Utqox: the XK, K1, K2 and NM arrays, sk() returning 146, s() and master()](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b9d56ebad152dd55.png) *Figure 2. `Utqox` fields, `sk()`, `s()` and `master()`.*

`load()` reads each asset named in `NM` and passes it to `pull()` with the master key and the label 104 (Figure 3).

![Utqox.load(): s(NM).split("\\n"), master(), pull(asset, master, 104), unmask()](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/26e2fb0ae54a9e06.png) *Figure 3. `Utqox.load()`.*

`pull()` splits each asset into a 16-byte salt, a 12-byte IV and the ciphertext. The AES key is `hkdf(master, salt, 104)`, which is `HMAC-SHA256(HMAC-SHA256(salt, master), [104, 1])`. It decrypts with `AES/GCM/NoPadding`, using the salt plus the byte 104 as additional authenticated data. The first output byte is a flag. The rest goes through `dicto()`, which XORs every byte with 146 and swaps its two halves (nibbles). If bit 0 of the flag is set, the result is inflated (Figure 4).

![Utqox: mac(), hkdf(), dicto(), inflate() and pull()](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3ee31526bcb1b06d.png) *Figure 4. `hkdf()`, `dicto()`, `inflate()` and `pull()`.*

The output is two dex files: 4,716 bytes and 57,752 bytes. The second one contains the installer stage. 55b165f3 and 015a616b use the same loader. The `Application` class has the same name and the two decrypted dex files have the same hashes in all three samples (Figure 5).

![Terminal: the three droppers declare rse.safz.Utqox as their Application class and decrypt to the same two dex files](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/104495d87ce902eb.png) *Figure 5. The same loader and the same decrypted dex files in de9c6aa1, 55b165f3 and 015a616b.*

## Stage 2: the installer

The installer is an `Activity` named `com.mobile.core.service.Bfesetyyd`. The name is random, like the others. It has three fields that matter (Figure 6):

-   `B` and `C`, two 32-byte arrays. `w0()` XORs them into the AES key `21e41d688988803be751468f4a19129f335e7adee76184ac59df2b7134e22f2f`.
-   `D`, a `char[]` that spells the asset name `DhCiUGsApaAMJBHMSJpfmXGxZAMgIeBzHRsATUirjjtaVa`.
-   `L` and `M`, encrypted data and UI strings.

![Bfesetyyd fields B, C, D, L and M](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c185751d6898cfd9.png) *Figure 6. `Bfesetyyd` fields.*

`L0()` opens the asset named by `D`, skips a short header, reads a 16-byte IV, decrypts the rest with `AES/CBC/PKCS5Padding` under the `w0()` key, gunzips it, checks for a zip header and returns the `base.apk` entry (Figure 7).

![Bfesetyyd.L0(): getAssets().open(new String(D)), AES/CBC/PKCS5Padding with w0(), GZIPInputStream, then the base.apk entry](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a84b4e714860c32f.png) *Figure 7. `Bfesetyyd.L0()` decrypts the asset into `base.apk`.*

`T()` installs it with a `PackageInstaller` session: `openWrite("base.apk")`, `fsync`, then `commit` (Figure 8). The same installer code and the same AES key also show up in unrelated droppers in our collection, including RatHat droppers from November 2026, so this stage is a shared dropper builder and not part of BTMOB.

![Bfesetyyd.T(): PackageInstaller session, openWrite(“base.apk”), commit](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5f9ee09c9fb4c9b6.png) *Figure 8. `Bfesetyyd.T()` installs `base.apk`.*

## Stage 3: CyberArmor

### What CyberArmor is

The README describes CyberArmor as a hardening toolkit in the same class as 360 Jiagu. It takes the dex files out of a built APK, encrypts them behind a native stub loader, points the manifest at the stub, adds optional runtime checks and re-signs the APK. The tool is not malicious, so a match on the rules below means “packed with CyberArmor”, not “malware”.

The installed `base.apk` sets `android:name="com.cyberarmor.stub.StubApp"` in its manifest (Figure 9) and carries `assets/cyberarmor.payload`, `assets/cyberarmor.properties`, `assets/cyberarmor/enc/` and `lib/<abi>/libcyberarmor.so`.

![base.apk manifest: application android:name = com.cyberarmor.stub.StubApp](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/136ee2b93a20d452.png) *Figure 9. The `base.apk` manifest points at the CyberArmor stub.*

### Settings

`assets/cyberarmor.properties` is plain text (Figure 10). This sample packs 4 dex files. Every `guard.*` option is `false`: no signature check, no anti-debug, anti-ptrace, root, emulator or reverse-engineering tool checks, no screen-capture block. The operator used CyberArmor only to encrypt the dex files and the assets. `guard.protectedAssets` lists the BTMOB resource files that were moved into `assets/cyberarmor/enc/`. The guards are also off in 3e79ebd1 and 55b165f3, which pack 3 and 17 dex files.

![assets/cyberarmor.properties: dexCount=4, every guard set to false, protectedAssets list](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f23e20bc409e4405.png) *Figure 10. `assets/cyberarmor.properties` in de9c6aa1.*

### The stub

`StubApp` loads `libcyberarmor.so` and declares its native methods (Figure 11). The one needed for unpacking is `nativeUnwrapDek(byte[])`. Most of the others back the guards that are switched off here. The asset hook is the exception: it hands the app the decrypted assets.

![StubApp: native methods including nativeUnwrapDek, and System.loadLibrary(“cyberarmor”)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e11eda03d3dd7921.png) *Figure 11. `StubApp` native methods.*

`decryptPayload()` reads the payload in the order shown in part 2 of Figure 1 (Figure 12):

1.  Read 4 bytes and drop them. This is the `CAP1` magic. The stub never checks it.
2.  Read a big-endian length and that many bytes: the wrapped DEK, always 60 bytes.
3.  Read a length and the body.
4.  `nativeUnwrapDek()` returns the DEK, or the stub throws `"DEK unwrap failed"`.
5.  The key for the protected assets is `SHA-256(DEK || "cyberarmor-assets")`.
6.  The body goes through `aesGcmDecrypt(DEK, body)` and `inflate()`.
7.  The result is a 4-byte magic (`CADX`, also not checked), a count, then `count` entries of `length | dex`.

![StubApp.decryptPayload(): magic skipped, wrapped DEK, nativeUnwrapDek, SHA-256(DEK + “cyberarmor-assets”), inflate(aesGcmDecrypt(…)), count/length loop](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8dedcebe40ed86f2.png) *Figure 12. `StubApp.decryptPayload()`.*

`aesGcmDecrypt()` is `AES/GCM/NoPadding` with the first 12 bytes as the IV and a 128-bit tag. `injectDex()` wraps each dex in a `ByteBuffer`, calls `dalvik.system.DexPathList.makeInMemoryDexElements` through reflection (or falls back to `InMemoryDexClassLoader`) and adds the result to the app’s `dexElements` (Figure 13). The decrypted dex files never touch the disk.

![aesGcmDecrypt() with AES/GCM/NoPadding and a 12-byte IV; injectDex() through makeInMemoryDexElements](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d665247b5dc6fc51.png) *Figure 13. `aesGcmDecrypt()` and `injectDex()`.*

### The KEK

`nativeUnwrapDek` is AES-256-GCM with the KEK stored in the native library. In the CyberArmor source, `shell-native/src/cyberarmor_shell.cpp` declares it as a 48-byte array with the marker first and a placeholder after it:

```c
volatile uint8_t g_kekBlob[48] = {
    0xCA, 0x1B, 0x0B, 0x1E, 0x5E, 0xC0, 0xDE, 0x4B, 0x45, 0x4B, 0x21, 0x76, 0x31, 0x00, 0xA5, 0x5A,
    // 32-byte placeholder KEK (overwritten per build):
    0x00,0x11,0x22,0x33,0x44,0x55,0x66,0x77,0x88,0x99,0xAA,0xBB,0xCC,0xDD,0xEE,0xFF,
    0x0F,0x1E,0x2D,0x3C,0x4B,0x5A,0x69,0x78,0x87,0x96,0xA5,0xB4,0xC3,0xD2,0xE1,0xF0};
```

When it packs an APK, the tool finds the marker and overwrites the next 32 bytes with the KEK. The marker stays. In de9c6aa1 the symbol table still names `g_kekBlob` (48 bytes at virtual address `0xe59a0`), the third `LOAD` segment maps file offset `0xe39a0` to that address, and at `0xe39a0` the file holds the marker followed by the KEK. Using those 32 bytes as the AES-GCM key unwraps the DEK. The DEK decrypts the body, and the body inflates to `CADX` with 4 dex files (Figure 14).

![Terminal: readelf shows g\_kekBlob, od dumps the marker and KEK at 0xe39a0, and the unpack run prints the DEK, the asset key, CADX and 4 dex files](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/749bd9f124a93203.png) *Figure 14. The KEK in `libcyberarmor.so` and the unpack of de9c6aa1.*

### One KEK in five samples

All five samples use the same KEK, `73a47798e2eaf799c00291ab85e535eca2a1a1178b274e0f6359430322cfbf45`. Each one has its own DEK and a different packing time (Figure 15), so this is not one APK packed once and reused.

![Terminal: five samples, five payload timestamps, five different DEKs, one KEK](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1fc23749b375b854.png) *Figure 15. Same KEK, different DEK, different packing time.*

That should not happen. CyberArmor makes a new random KEK every time it packs an APK, and it has no option to set your own:

```kotlin
val kek = AesGcm.newKey()   // 32 random bytes, new on every run
```

The KEK is also not the placeholder from the source (`00 11 22 33 ...`). So the operator changed the packer, or reused one packed library with their own script. Either way, the KEK ties the five samples together.

### Unpacker

We are sharing the unpacker we used: `cyberarmor_unpack.py` at the end of this blog post. It needs only `pycryptodome`, works on any CyberArmor v0.1.0 APK whatever the KEK, writes out the dex files and decrypts the protected assets.

```python
MARKER = bytes.fromhex("CA1B0B1E5EC0DE4B454B21763100A55A")

def gcm_open(key, blob):
    iv, ct, tag = blob[:12], blob[12:-16], blob[-16:]
    return AES.new(key, AES.MODE_GCM, nonce=iv).decrypt_and_verify(ct, tag)

so  = apk.read("lib/arm64-v8a/libcyberarmor.so")
kek = so[so.find(MARKER) + 16:][:32]
p   = apk.read("assets/cyberarmor.payload")
n   = struct.unpack(">I", p[4:8])[0]
m   = struct.unpack(">I", p[8 + n:12 + n])[0]
dek = gcm_open(kek, p[8:8 + n])
inner = zlib.decompress(gcm_open(dek, p[12 + n:12 + n + m]))   # "CADX" | count | (len | dex)...
asset_key = hashlib.sha256(dek + b"cyberarmor-assets").digest()
```

```fallback
$ python3 cyberarmor_unpack.py base.apk out/
```

## Stage 4: BTMOB RAT

### The config

The decrypted dex files are BTMOB RAT. Its config class, `oy` in this sample, holds Base64 strings, the lure name `"Banco Do Brasil"` in plain text, and the encrypted C2 list in field `l` (Figure 16).

![oy: k = “Banco Do Brasil”, l = the encrypted C2 list](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6e29f7126f2d4ffe.png) *Figure 16. The BTMOB config class.*

`py.a()` decrypts these strings: Base64, then `AES/CBC/PKCS5Padding` with a key from `PBKDF2WithHmacSHA1(je.F0, je.G0, 65536, 128)` and the IV `je.E0` (Figure 17). The cipher and KDF names are hidden with `qb0.a(data, key)`, a plain repeating XOR.

![py: Cipher.getInstance(qb0.a(…)), SecretKeyFactory.getInstance(qb0.a(…)), PBEKeySpec(je.F0, je.G0, 65536, 128), IvParameterSpec(je.E0)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2615050bbaa714b9.png) *Figure 17. `py` decrypts the config strings.*

### How the C2 is used

`je.a()` decrypts `oy.l`, splits it on a one-byte separator, resolves each host with `je.d()` (`InetAddress.getByName`), builds a URL from two XOR strings around the host and returns the first URL that answers (Figure 18). `e0.v()` walks the same host list, checks the HTTP panel the same way and then builds the WebSocket URL from two more XOR strings (Figure 19).

![je.a(): py.c().a(oy.l).split(…), d(str), URL prefix + host + path, first reachable one wins](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6e79aac220efd668.png) *Figure 18. `je.a()` builds the HTTP panel URL.*

![e0.v(): for each host in py.c().a(oy.l).split(…), check the HTTP panel with r0.t0(), then build the socket URL](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c8de598138a22102.png) *Figure 19. `e0.v()` builds the WebSocket URL.*

Decoding the XOR strings from Figures 17 to 20 and running the AES step on `oy.l` gives (Figure 21):

-   password `je.F0` = `4814780584699673`, salt `je.G0` = `2894356330652558`, IV `je.E0` = `2230209522049090`;
-   `oy.l` = `151.243.236.126<`, and the separator is `<`;
-   the HTTP check URL `http://151.243.236.126/yaarsa/private/log_error.php`;
-   the WebSocket URL string `ws://151.243.236.126:8080/<`.

![je field a = qb0.a(…)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/126744b6f6e7d924.png) *Figure 20. `je.a`, an XOR-hidden string.*

![Terminal: the XOR strings and the PBKDF2/AES step give BT-v4.5.6, the KDF parameters, 151.243.236.126 and both C2 URLs](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6569a50a19cff5e2.png) *Figure 21. The decoded config of de9c6aa1.*

## Is it really BTMOB?

We think so, for three reasons.

**The registration message matches Cyble’s description.** When the RAT registers a device it builds a JSON object with the device details and sends it to the panel. One of the fields is `BTVR`, filled with `je.a` (Figures 22 and 23), and `je.a` decodes to `BT-v4.5.6` (Figure 21). This matches [Cyble’s first report on BTMOB RAT](https://cyble.com/blog/btmob-rat-newly-discovered-android-malware/), which found the string `BTMOB` and the version `BT-v2.5` in the request body of a BTMOB sample. The number after `BT-v` is most likely the BTMOB version. 55b165f3 carries `BT-v4.6.1` and 015a616b `BT-v4.6`.

![lvummsjnbtlugbpmneb.q(): JSONObject with device fields, BTVR = je.a, sent with e0.w(context).i()](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb6811c58eb347bd.png) *Figure 22. The registration message in de9c6aa1.*

![Terminal: the decoded JSON keys, including BTVR](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cbc9c55c65091dfb.png) *Figure 23. The keys of the registration message.*

**The literal `BTMOB` is in the code.** In 3e79ebd1 another message to the panel sets `itype` to `Slr_client` and `conk` to the stored setting `red_k` (Figures 24 and 25). The default for `red_k` is the field `pgiwpxvkjho.ezxnkpvvmicmojm`, and the class’s static initializer fills that field with the return value of a method that returns `"BTMOB"` (Figures 26 and 27). `Slr` likely stands for SpySolr. [Cyble reports](https://cyble.com/blog/btmob-rat-newly-discovered-android-malware/) that BTMOB grew out of SpySolr, which is itself based on Craxs RAT, and that BTMOB was first announced on the SpySolr Telegram channel. The getter `nz.b(context, key, default)` is a plain `SharedPreferences.getString(key, default)`:

```fallback
nz.b(Context, String, String) -> String
    invoke-static   nz->h(Context)
    sget-object     nz->a SharedPreferences
    invoke-interface SharedPreferences->getString(String, String)
    return-object
```

![3e79ebd1: JSONObject with itype and conk, conk = nz.b(context, “red\_k”, pgiwpxvkjho.ezxnkpvvmicmojm)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dacc04db3dbd1d8b.png) *Figure 24. A panel message in 3e79ebd1.*

![Terminal: the decoded keys itype = Slr\_client and conk = red\_k](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b5cdf282802a9160.png) *Figure 25. The keys of the 3e79ebd1 message.*

![3e79ebd1: a method that returns “BTMOB”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d2f0f247c00497d.png) *Figure 26. The method that returns `"BTMOB"`.*

![Terminal: the static initializer stores that return value in ezxnkpvvmicmojm](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/27bca951b8ce1870.png) *Figure 27. The static initializer stores `"BTMOB"` in the default field.*

**The panel paths match.** All five samples talk to `/yaarsa/private/` (`log_error.php`, and `yarsap_80541.php` in the samples that carry it), the same panel path seen in [public sandbox runs of BTMOB](https://any.run/malware-trends/btmob/), and they share the same PBKDF2 password, salt and IV.

[Public reporting](https://www.bleepingcomputer.com/news/security/inside-the-underground-business-of-btmob-rat/) says BTMOB is sold as a service and that its full source code was offered for sale in 2025. We cannot confirm that from the samples, so the name likely identifies the code, not one operator.

## Who is targeted

The lures point to users in Brazil:

-   The dropper labels are Portuguese names of Brazilian brands: CARTAO DE TODOS, Banco do Brasil and Livelo, QuintoAndar, a Mercado Livre collection point (“POSTO DE COLETA ML”), and PipocaPlay. All five are written with look-alike characters (Cyrillic letters, Roman numerals and others) instead of plain Latin letters, so a simple name match does not catch them (Figure 28).
-   The de9c6aa1 config names “Banco Do Brasil” (Figure 16), and its in-app WebView opens the bank’s public website.
-   All five C2 IP addresses geolocate to Brazil (ip-api.com lookup, 2026-12-20).

![Terminal: the five dropper labels as stored, and with the look-alike characters mapped to ASCII](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/736e81dac9f1a919.png) *Figure 28. Dropper labels. Left: as stored in the APK. Right: look-alike characters mapped to ASCII.*

A lure shows who the operator wants to reach, not who was actually infected. [ESET has also reported BTMOB detections in Brazil](https://www.welivesecurity.com/en/malware/btmob-stealthy-rat-burrowing-deep-android-devices/).

## Conclusion

The operator did not write their own packer. They took CyberArmor, a public hardening tool, switched off all of its runtime checks and used it only to encrypt the RAT’s dex files and assets. That hides BTMOB from a quick look at the APK, but not from analysis: the KEK ships inside the APK, right after a fixed marker, so one short script unpacks every sample.

What defenders can take from this:

1.  Scan `base.apk`, not the dropper. The dropper only carries an encrypted copy, and its installer stage is shared with unrelated families such as RatHat.
2.  The marker `CA 1B 0B 1E 5E C0 DE 4B 45 4B 21 76 31 00 A5 5A` finds any CyberArmor-packed APK. A match means “packed with CyberArmor”, not “malware”.
3.  The shared KEK `73a47798...bf45` links new samples to this set. CyberArmor makes a new KEK on every run, so seeing this one again points to the same packing setup.

## Detection

Good things to match on:

-   the KEK marker `CA 1B 0B 1E 5E C0 DE 4B 45 4B 21 76 31 00 A5 5A` in an ELF file. It is part of the tool’s design, so it survives renaming the stub package unless someone also changes the native source and the patcher;
-   the APK entries `assets/cyberarmor.payload` and `lib/<abi>/libcyberarmor.so`;
-   the payload header `CAP1` followed by a big-endian 60;
-   the stub class `Lcom/cyberarmor/stub/StubApp;`.

Poor things to match on: the guards (all off here), the C2 (it belongs to the RAT, not the packer) and the dropper (the CyberArmor layer is encrypted inside it).

The rules below cover the packed APK, the native library, the payload file and the stub dex, plus one rule for the KEK shared by these five samples. They detect all five CyberArmor-packed APKs, along with their libraries, payload files and stub dex files. We also ran them on 318 unrelated files from the same week, including the droppers and other packers, to check for false positives. None of those matched.

```gdscript3
/*
   CyberArmor Android packer (github.com/VexoraWebServices/CyberArmor, MIT, v0.1.0)
   Seen in front of BTMOB RAT samples with Brazilian lures, December 2026.
   CyberArmor is a public hardening tool: a match means "CyberArmor-packed" file.
*/

rule CyberArmor_Packed_APK
{
    meta:
        description = "APK hardened with CyberArmor (stub, native library and payload entries present)"
        author = "STAR Labs ACT C2 Tracker"
        date = "2026-12-20"
        reference = "https://github.com/VexoraWebServices/CyberArmor"
    strings:
        $zip     = { 50 4B 03 04 }
        $n_pay   = "assets/cyberarmor.payload"
        $n_prop  = "assets/cyberarmor.properties"
        $n_enc   = "assets/cyberarmor/enc/"
        $n_so    = /lib\/(arm64-v8a|armeabi-v7a|x86|x86_64)\/libcyberarmor\.so/
        // KEK marker, visible because the library is stored uncompressed
        $kek_mk  = { CA 1B 0B 1E 5E C0 DE 4B 45 4B 21 76 31 00 A5 5A }
        // stored payload: "CAP1" + BE u32 60 (length of the wrapped DEK)
        $cap1    = { 43 41 50 31 00 00 00 3C }
    condition:
        $zip at 0 and $n_pay and $n_so and (1 of ($n_prop, $n_enc, $kek_mk, $cap1))
}

rule CyberArmor_Native_Shell
{
    meta:
        description = "libcyberarmor.so (KEK marker plus StubApp JNI exports)"
        author = "STAR Labs ACT C2 Tracker"
        date = "2026-12-20"
        note = "The 32 bytes after the marker are the KEK (g_kekBlob[16..47])"
    strings:
        $kek_mk = { CA 1B 0B 1E 5E C0 DE 4B 45 4B 21 76 31 00 A5 5A }
        $jni1   = "Java_com_cyberarmor_stub_StubApp_nativeUnwrapDek"
        $jni2   = "Java_com_cyberarmor_stub_StubApp_nativeInstallAssetHook"
        $jni3   = "Java_com_cyberarmor_stub_StubApp_nativeRegisterProtectedAsset"
        $sym    = "g_kekBlob"
    condition:
        uint32(0) == 0x464C457F and ($kek_mk or 2 of ($jni*) or ($sym and 1 of ($jni*)))
}

rule CyberArmor_Payload_Blob
{
    meta:
        description = "assets/cyberarmor.payload: CAP1 header, 60-byte wrapped DEK, then the encrypted dex container"
        author = "STAR Labs ACT C2 Tracker"
        date = "2026-12-20"
    condition:
        uint32be(0) == 0x43415031 and uint32be(4) == 60 and uint32be(68) == filesize - 72
}

rule CyberArmor_Stub_Dex
{
    meta:
        description = "CyberArmor StubApp bootstrap dex"
        author = "STAR Labs ACT C2 Tracker"
        date = "2026-12-20"
    strings:
        $c1 = "Lcom/cyberarmor/stub/StubApp;"
        $c2 = "Lcom/cyberarmor/stub/CyberArmorAssets;"
        $s1 = "cyberarmor-assets"
        $s2 = "DEK unwrap failed"
        $s3 = "cyberarmor.properties"
        $s4 = "nativeUnwrapDek"
    condition:
        uint32(0) == 0x0A786564 and 1 of ($c*) and 2 of ($s*)
}

rule CyberArmor_BTMOB_Shared_KEK
{
    meta:
        description = "libcyberarmor.so carrying the KEK shared by the BTMOB samples in this post"
        author = "STAR Labs ACT C2 Tracker"
        date = "2026-12-20"
    strings:
        $kek = { CA 1B 0B 1E 5E C0 DE 4B 45 4B 21 76 31 00 A5 5A
                 73 A4 77 98 E2 EA F7 99 C0 02 91 AB 85 E5 35 EC
                 A2 A1 A1 17 8B 27 4E 0F 63 59 43 03 22 CF BF 45 }
    condition:
        $kek
}
```

## IOCs

Samples:

| file | sha256 |
| --- | --- |
| 3e79ebd1 dropper | `3e79ebd1aa98bae867a57772733d094eae1bf308d870226971ef975838cf5bf0` |
| 3e79ebd1 base.apk (CyberArmor) | `98f00bd4536c3760bb524b68213bc21deab4d85f14cbba362df8616b328800ee` |
| de9c6aa1 dropper | `de9c6aa1e76d9da100e70d19eb75156b033d561bc4d2afb6eedd24d8a70b3df7` |
| de9c6aa1 base.apk (CyberArmor) | `ed370a57eaf8fe1b0337746b1b022735d993f7b4626bfbf08b6a516364a22e74` |
| 55b165f3 dropper | `55b165f3386241d983450e87cb55f27c61792f088435d0a4a57cbb5fffb1a895` |
| 55b165f3 base.apk (CyberArmor) | `ddd3793df756b888b9d7d4394391a94408724f7286734ea439eb67e692ba0fc8` |
| fe8faaed dropper | `fe8faaed094331b755c3ba5c55ab3dcac36a284df62d1f196d8fe59d5b464a96` |
| fe8faaed base.apk (CyberArmor) | `0d894d32341dadfe00ec44125c00671a8806878b50c190b9e2f32c2ede2f6bbd` |
| 015a616b dropper | `015a616bc9429c1c9be6eaef0f4c46e37ccfaa36af49a475df529977e6906e36` |
| 015a616b base.apk (CyberArmor) | `454e8d8aeb7245bbe4b7013b97fa37799bf30cddb813fe768c7f1197ef30447e` |

CyberArmor files, the same in all five samples:

| item | sha256 / value |
| --- | --- |
| libcyberarmor.so (arm64-v8a) | `e0a644a612df6d3839906f26f4f2f7e7dc0efeb2c955579d94bfab7165b7c99b` |
| libcyberarmor.so (armeabi-v7a) | `5295146148fc1e9ed94fcab0f3385d4c89c01cf307cb06a8a9a56f9983d0bd0b` |
| stub classes.dex | `e6c07270108bb36b41921b16908248d540be8683363e45fa78e7ec9d72463380` |
| KEK | `73a47798e2eaf799c00291ab85e535eca2a1a1178b274e0f6359430322cfbf45` |
| installer AES-256-CBC key | `21e41d688988803be751468f4a19129f335e7adee76184ac59df2b7134e22f2f` |

de9c6aa1 stages:

| stage | sha256 |
| --- | --- |
| dropper | `de9c6aa1e76d9da100e70d19eb75156b033d561bc4d2afb6eedd24d8a70b3df7` |
| loader dex 0 (`9bn8ufymsth5c.idx`) | `d03bd3bcab7a415de57292f2d73d0239c664425b996f40d0da1c71f0157848ac` |
| loader dex 1 (`ntyswxphgfxz7.idx`, installer) | `9d516b85ff0d7a95c00b7c770955ce41b83d89fd8934fbed2045a7989b099abd` |
| base.apk (CyberArmor) | `ed370a57eaf8fe1b0337746b1b022735d993f7b4626bfbf08b6a516364a22e74` |
| BTMOB dex 0 | `8c59e67e601f23916cf5be81c32ad12067ba8701e4dc3e8f9da1279205974465` |
| BTMOB dex 1 | `496e9428fd21beca6b7208a723999382cb4c745c6ac499b74338aa75a7a82e9b` |
| BTMOB dex 2 | `bc6b4d3a8ec07c11eb9eb9beb49fb02548fe5e791239c82ffb9146b36d8d0c0a` |
| BTMOB dex 3 | `b335ebc1451f19cc3c47d62950a77bf13f6cc544e94acee4c8234d0a9405776d` |

BTMOB config constants: PBKDF2WithHmacSHA1, password `4814780584699673`, salt `2894356330652558`, 65536 iterations, 128-bit key, AES/CBC/PKCS5Padding, IV `2230209522049090`, host separator `<`, panel path `/yaarsa/private/`, WebSocket `ws://<host>:8080/`.

C2: `151[.]243[.]236[.]126`, `138[.]255[.]160[.]138`, `45[.]158[.]8[.]80`, `191[.]234[.]192[.]224`, `109[.]111[.]45[.]169`.

Lure page: 015a616b opens `hxxps://intranet-pontodecoleta[.]renovabrasil[.]ru/registro/` in its WebView, a fake Mercado Livre collection-point registration page. The bank site that de9c6aa1 opens is the real one and is not an indicator.

**cyberarmor_unpack.py**

```python
#!/usr/bin/env python3
"""
Static unpacker for APKs hardened with CyberArmor
(https://github.com/VexoraWebServices/CyberArmor, v0.1.0).
  Author: Jacob Soo
  Copyright (c) 2026

  python3 cyberarmor_unpack.py hardened.apk outdir/

Writes the original dex files and the decrypted protected assets to outdir/.
Needs pycryptodome (pip install pycryptodome).

Format (see the post for the byte layout):
  libcyberarmor.so   g_kekBlob = 16-byte marker | 32-byte KEK
  cyberarmor.payload "CAP1" | u32 BE len | wrapped DEK | u32 BE len | body
  wrapped DEK        AES-256-GCM(KEK):  IV(12) | ciphertext(32) | tag(16)
  body               AES-256-GCM(DEK):  IV(12) | ciphertext | tag(16), then zlib
  inflated body      "CADX" | u32 BE count | count x (u32 BE len | dex)
  enc/ assets        AES-256-GCM(SHA-256(DEK || "cyberarmor-assets")): IV(12) | ct | tag(16)
"""
import hashlib
import os
import struct
import sys
import zipfile
import zlib

from Crypto.Cipher import AES

MARKER = bytes.fromhex("CA1B0B1E5EC0DE4B454B21763100A55A")
# placeholder KEK in shell-native/src/cyberarmor_shell.cpp before the packer patches it
PLACEHOLDER = bytes.fromhex("00112233445566778899AABBCCDDEEFF0F1E2D3C4B5A69788796A5B4C3D2E1F0")


def gcm_open(key, blob):
    iv, ct, tag = blob[:12], blob[12:-16], blob[-16:]
    return AES.new(key, AES.MODE_GCM, nonce=iv).decrypt_and_verify(ct, tag)


def find_kek(apk):
    for name in apk.namelist():
        if name.startswith("lib/") and name.endswith("/libcyberarmor.so"):
            so = apk.read(name)
            at = so.find(MARKER)
            if at >= 0:
                return so[at + 16:at + 48], name, at
    raise SystemExit("no libcyberarmor.so with the KEK marker")


def main(path, outdir):
    os.makedirs(outdir, exist_ok=True)
    apk = zipfile.ZipFile(path)
    kek, so_name, at = find_kek(apk)
    print(f"KEK      {kek.hex()}  ({so_name} @ 0x{at:x})")
    if kek == PLACEHOLDER:
        print("         (unpatched placeholder KEK)")

    p = apk.read("assets/cyberarmor.payload")
    n = struct.unpack(">I", p[4:8])[0]
    wrapped = p[8:8 + n]
    m = struct.unpack(">I", p[8 + n:12 + n])[0]
    body = p[12 + n:12 + n + m]

    dek = gcm_open(kek, wrapped)
    print(f"DEK      {dek.hex()}")

    inner = zlib.decompress(gcm_open(dek, body))
    count = struct.unpack(">I", inner[4:8])[0]
    off = 8
    for i in range(count):
        size = struct.unpack(">I", inner[off:off + 4])[0]
        dex = inner[off + 4:off + 4 + size]
        off += 4 + size
        out = os.path.join(outdir, f"classes{i if i else ''}.dex")
        open(out, "wb").write(dex)
        print(f"dex {i:<4} {size:>9}  {hashlib.sha256(dex).hexdigest()}")

    akey = hashlib.sha256(dek + b"cyberarmor-assets").digest()
    prefix = "assets/cyberarmor/enc/"
    for name in apk.namelist():
        if name.startswith(prefix) and not name.endswith("/"):
            out = os.path.join(outdir, "assets", name[len(prefix):])
            os.makedirs(os.path.dirname(out), exist_ok=True)
            open(out, "wb").write(gcm_open(akey, apk.read(name)))
    print(f"assets   written under {outdir}/assets/")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    main(sys.argv[1], sys.argv[2])
```
