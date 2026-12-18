---
title: "Hide and Sid: the packer that hides everything except its own name"
source: https://starlabs.sg/blog/2026/12-hide-and-sid-the-packer-that-hides-everything-except-its-own-name/
source_host: starlabs.sg
clip_date: 2026-12-18T20:24:52+08:00
trace_id: da83b0d6-cb2a-49fb-a0cf-7d0d3c942d54
content_hash: 65218abc3195c6fe6214b44e4278106bb134e6acf8312c7bb7457041589b1ede
status: synced
tags:
  - Android逆向
  - 脱壳与加固
series: null
feed_source: STAR Labs·漏洞研究
ai_summary: 56 个 Android 样本全部套用同一个“Sid”商业加固壳：外壳只留下统一签名与文件命名，脱掉壳后可见五个以上恶意家族，而它们的归属信息都藏在 stage-2。
ai_summary_style: key-points
images_status:
  total: 32
  succeeded: 32
  failed_urls: []
notion_page_id: 43a75244-d011-8194-8221-f38719343d72
ioc:
  cves: []
  cwes: []
  hashes:
    - 09b79dbfcb50bcb06415542744150709401e5d003711328b6b1a83b3dde16668
    - 0db59287a7607e72e9fac1668f2e7fed6e99a29026c66ba3e3854f88359876fb
    - 166fc5eb5363f4ab65fc153bc2accb8689cd557a4e3a81dc3411f920605bc725
    - 182165acaaffaf7058704f8b277e3fc046cfc76bcdad97ded864a549dc89e5bd
    - 1a220325c37d79c49216f91ea62be07c908af70fd4602b873a0d7b0dbe104aa1
    - 22b61a80303aebb052a197891e472a53a2ed581de230937bbbe48adc8d58c7f6
    - 25c70f5e2c8664dcdef8b81619904ee45cfca570a5868a11a10440feaacb9606
    - 269665c718e95d505c8dc8963fa36436b20444a1a976baa8eb7379812df78910
    - 2945a6d056f78d97efa7ec308f77df59b077b3351e31fe844ab22469c7e7b5ab
    - 2bdcacab545c6eb0f6c0a8e3cdf886b9ff81bec0a235099334478d61118c49b0
    - 2e01716485808eee98956e2c8a4d6b5300a1be9b80fd6614e038a08eea16bff0
    - 3037a774d04b2dfd4ab6c5eb6f2860a70da31ea5fb160a8c8784dbf84cd2076f
    - 313c5ead9afc88745f07625be0f1e709cae964e4234fe4d27f4c5a6e7bcbfa01
    - 3bb0e82af1f2842a8710880bcbcf00cf15c53a884861b583d1f8404a15a511b1
    - 3d0658e38c21da41bc1711725af7d701a62c2f303c46550da62c1cdaf0f34892
    - 43798ab742092aefccd59740837b1a62ecd60dd61b0af37261dd09b9e58155b1
    - 492682f877607ee99df2ddd2bd5953fd727bdf6e19d397de9dbbafd582bcad75
    - 49d82842c568e8e9827c43de89c518e175229de05b1018525713de12dd95293c
    - 4b5583d5adf3a593264844bbd912874dbd555e511cf88bfed57fefe795924327
    - 52cbf2c85347697e3fce661db4ca5eaeab7355c43b8195590e01a4322372cff9
    - 538e1e53dc966165e11b35fbfb43303fd6eb8610037b11ea1c36a96ac9cd025a
    - 57e2cd05079f2d756df5afc1dac1e025e071453cfce33510713b136e1618429b
    - 5a87d693fafd192d74da619231d08c65fdbdcbb7500e5f8902bd8c01c453fec8
    - 5c63a294d48df4be875981f953ea5a015837c008133c47c63fcbc8cc55109511
    - 614bfc008c7ca7c0a7664d0fbfdf66940ec229d9cdf8366b407950c4d2f2ac37
    - 67b766c24210f67517fc5fc60cb8912cb7a90bb0266e7907d39d57673403b964
    - 6bee786a1b3038fcba3e33b8f4c492c2dfcedb8ed38b42ad07df47fa59e59136
    - 737e2ed87a519e94287d3ba958c1599126addddd228c774100fc37184f6524e4
    - 75b70835891227899114b91e494c60d27f2fa10a01401f0966836501dd180bf8
    - 7a57b6006b667140c779b923764eac741b37161085fda7bcc41df308af66bee5
    - 7ed5f77d292a30206fa807a9f2829ff0fe9a93fa0e449523e9d8398bc7a1eb64
    - 80a1757de90ae7eff1db2c6e3b78ba58f87020e12e786c6b2d815c1cb151c442
    - 83b6e19bc5b8e1c7775cb50a69dc6c889a70a3c78ff9f28532f6eb914f335173
    - 84a0a49eee298b6ad78f8ecf310ac0fcb42c0404d08436705497b5bc6ea7427f
    - 861768f259f6c1fa972fca9f26b7c1cfddcac872b2813009e975ca54e0272292
    - 864190aba4fb24c8e02e7c8b9fa5a5d72ec721537784775e9e9abaab5a596e82
    - 8947e5788eb4fa02d8b2e23cee1784105da2afb5716c65457d731800c93542f5
    - 901fbae934dc609f5e3624c517958f1caaa0c68b373616be9061f5685fe04759
    - 97c2dae0e31eb55f7f6a1c4a798f4e94aef50ff307b0aff2b3438db738e33260
    - 99233707bf9278d4b20cbd885fdc1e8b2bb5ea99740b36692b0be94abbb6f13c
    - 9c0bd2d25d1b08aa7a4dca6726989900dc5bb82008f31b2771ed628330295e7b
    - 9f3efdeeb1279092035aaf84fa1344cc0613731a7374d5c0a96ba7ba6391662a
    - a132cdf2cf6683aaf6f07d8ff7070389b1bed99761314ef1bcafffea35616965
    - a3444b42987d0ecfe8cb1d33a48d7c5c7ff9a5eab37a81591f8794d7d96b6cf3
    - a556ad420db451d42e8b7ed74defb214853f24c1a21097c2759a2852e5f0f8d9
    - a5862d983e5cb90fdb82081b04cd255aa57864a1595f78f46acd8edd0b1b72c4
    - a5b0ddad6d02a2d58d94a3c722efd68ffe2f8cb11a31614681c7ee880922a665
    - a68703be4812314baa17460076ea0ba9afb68fff5f73a7a91e1b0b7173f24861
    - a80f6a88436b67a7ad0e7e99aac7cadc868cef7a9f09e5ae977e9aad9379898f
    - a85bf8149c454fd680fbfd58ac9b37e337c6ed14a8f053c8507aa3312df03b73
    - aac2e133ef9f3f3c6b39d4f469ed6f0e82dc2c4d9812182ef84f95611e2af94b
    - adc4d89a71ec584f4f6051782f8ad37083db2f955af4fefcd4ff85a73f2302b1
    - aed1b29434c625cdfeab58fd5665efcbcb8b6b8353425cbae220d6b140623d00
    - b242683445a1139dadfcba4627e1a996ac855e7eb2f5ad3b14593eac1d89658d
    - b67d34bf3cb739ea308138ffc779dd2bc32704095913816d86bc69447d32b5fb
    - b7fcadb82c9ee0bf873c9c1b670285c22814b69201d01fe640cb2e409131b7f1
    - bea7f8e959dc81d60c42726bc036b15d58ca61766905d4bcf9914053ba87f5a6
    - c3b0c1c3189733580472a8f09aa9b64f3ea2b2ce626d3c23f729162f1f9fb4e0
    - c48b0c984452b8beaec21572b2cf60716c66e4c14953bae64c6d35be91f37689
    - c8f132dc2d4c7f53f8cb5d66f58449c803fdea2a49269d0c62d8225659b4f4da
    - cfd31271e9d33fbff536f87f693ea219006ab8d0b8af5a63891a28bd436a479b
    - de3edf070b0fd54935c78c3b8a8ea79670e6c64609a8b4a4c86e52fdad15f415
    - e2b69f988c9b09ef4d3982c172581d5df9ffd6df6b914483b155f56fe0e01700
    - e5029af6240118c1df3e39bf9a33e62b51ba4f12ed8ebc9221c5851a67045131
    - ec32d939ed8ae8069141fbf221750feec72dc61627538384e6e0d3813f4f5cba
    - ef256f0171889a5f5c29548a433b7c12006a47fb638dbf838029e524b8974d61
    - f10c623e8f94ced3af4f58f7d9afe886f294e421e9081d4516218984344455ee
    - f1b4a6fc02f76cfa9c83b901258fe542fcc6071433a593845b8e63b4f89cbb91
    - fa490c231cc819628f9fc85e6d54503ec10cead8120e853efe5108a7c3f08373
    - fc70cf1a3947db84b41d56191675cce9686d5e5fee633a50492b059859450951
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 56 个 Android 样本全部套用同一个“Sid”商业加固壳：外壳只留下统一签名与文件命名，脱掉壳后可见五个以上恶意家族，而它们的归属信息都藏在 stage-2。
> 
> - **识别特征：** 所有样本的签名证书主体都是 `CN=SID FUD, OU=Security, O=SID`，并带有 `lib/<abi>/libsid_<8位hex>.so`、默认包中的 8 个 `Sid*` 类以及 `META-INF/SID_FUD.SF/.RSA`；三者中任一命中即可归入同一类。
> - **脱壳方法：** 要挑出真正载荷，不能看名字、扩展名或所在目录，而应遍历 `assets/` 下的文件，跳过有已知文件头的文件，计算前 8KB 的香农熵并选最高者（≥7.97），且不设文件大小下限，因为载荷从 113KB 到 11.4MB 不等。
> - **外层解密：** Blowfish/CBC 取载荷前 8 字节作 IV，AES-256/CBC 则取前 16 字节作 IV；密钥硬编码在加载器中，解出的 stage-2 为 APK 或 dex，并通过 `InMemoryDexClassLoader` 在该进程中从内存加载，不写入磁盘。部分样本会套两层 Sid，需要递归检查。
> - **防护表现：** `SidSandboxCheck.isEmulator()` 确实可用，会检查 qemu、goldfish 等特征；但 `SidAntiRoot` 的两个分支都返回 false，`SidNativeBridge` 指向的 .so 只是几百字节的假库，因此不应据此误判为真实能力。
> - **壳下家族：** 包括 Groklem 套接字远控、playremove 的 `com.connectivitychecker` 短信窃取程序（C2 为 `ben10-playremove.in`，按 `X-App-Id` 区分活动）、7 个 Firebase 项目、多个 Telegram 和 Cloudflare Worker 机器人，以及 18 个 BT 银行木马（统一 `/yaarsa/private/` 路径与相同 PBKDF2 参数）。

## TL;DR

We unpacked 56 Android samples and every one of them was wrapped in the same packer. It signs its own name on every sample: `Sid`. The samples have different package names, lures and first-seen dates, but each one carries a `libsid_<hex>.so` library, a set of `Sid*` classes and a signing certificate whose common name is `SID FUD`.

`Sid` is probably sold as a service and does not care what it wraps. It packs two samples of one socket RAT (DEVIL and “Service Girls”, both [Groklem](https://starlabs.sg/blog/2026/11-groklem-an-android-banker-that-rents-grok-to-read-your-texts/) underneath), Firebase, HTTP, Telegram and Cloudflare-Worker SMS stealers, and a banker that calls itself `BT`.

![How a Sid sample is unwrapped and where attribution comes from: outer crypto to stage-2 in memory, then per-family string crypto to the C2, then the shared secret or endpoint that names the operator](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/08a4669d986da12b.svg)

## 1\. Finding the cluster

The signing certificate. Every sample carries one certificate with subject `CN=SID FUD, OU=Security, O=SID, L=Unknown, C=XX`, serial `0xed14546fdca0e429`, valid from 21 July 2026 to 21 July 2027, sha256 `a3444b42987d0ecfe8cb1d33a48d7c5c7ff9a5eab37a81591f8794d7d96b6cf3`. “FUD” is crimeware slang for fully undetectable. This is not the shared Android debug certificate, and in our collection it signs only `Sid` samples. jadx-gui shows it under APK signature:

![jadx-gui APK signature view of the DEVIL sample aac2e133: valid v2 and v3 signatures, Signer 1 subject CN=SID FUD, OU=Security, O=SID, L=Unknown, C=XX, serial 0xed14546fdca0e429, valid Jul 21 2026 to Jul 21 2027, SHA-256 fingerprint A3 44 4B 42 … 6B 6C F3](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5e96d0dce4509c80.png)

Of the 56 samples, 55 use it for all three signature schemes (v1 JAR, v2 and v3). The exception is the AXIS sample `c8f132dc`. Its ZIP contents are byte-for-byte the same as the other AXIS sample, `a5b0ddad`, including `META-INF/SID_FUD.SF` and `META-INF/SID_FUD.RSA`. Only the APK Signing Block differs: in `c8f132dc` the v2 and v3 signatures were redone with a different certificate, subject `CN=np, OU=np, O=np, L=南京, ST=江苏, C=中国`, valid 2021 to 3020, SHA-256 fingerprint `492682f877607ee99df2ddd2bd5953fd727bdf6e19d397de9dbbafd582bcad75`.

The `np` certificate also signs six unrelated families in our collection (Bapps, Velora, GhostX eChallan, Mirax, SurxRat and Telegram Phish Proxy), so it says nothing about `Sid` or the operator. A hunt that reads only the v2/v3 signer misses this sample, but the YARA rule in section 8 still catches it through the JAR signature files.

![jadx-gui APK signature view of c8f132dc: v2 and v3 signer CN=np, OU=np, O=np, L=南京, ST=江苏, C=中国, SHA-256 49 26 82 F8 … 82 BC AD 75](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2cfc5fc0645c7049.png)

![The same APK in jadx-gui with META-INF/SID\_FUD.RSA open: the v1 JAR signature, whose raw certificate still carries the SID FUD, Security, SID, Unknown, XX subject](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2811390a2d4cef97.png)

The loader classes. The outer `classes.dex` is a thin loader with eight classes in the default package: `SidAntiRoot`, `SidAntiTamper`, `SidFileless`, `SidLowSlow`, `SidNativeBridge`, `SidNetworkEvasion`, `SidSandboxCheck` and `SidStringDecrypt`. `SidFileless` has one method, `executeInMemory`, which hands the decrypted stage-2 to `InMemoryDexClassLoader`:

![jadx-gui on aac2e133: the defpackage node expanded to the eight Sid\* classes, and SidFileless.executeInMemory(Context, byte\[\]) calling new InMemoryDexClassLoader(ByteBuffer.wrap(bArr), context.getClassLoader())](https://starlabs.sg/blog/2026/images/SID-FUD-fig33-sid-classes.png)

The files. Every sample ships `lib/<abi>/libsid_<8 hex>.so` (the hex differs in each sample), which is a decoy (section 4), and an `assets/` tree with 17 to 35 tiny junk files (`dmpN_<hex>.so`, `d0_<hex>.so`, `d1_<hex>.so` and random names) plus one encrypted payload of 113 KB to 11.4 MB. The payload has a random name, a misleading extension (`.cfg`, `.png`, `.raw`, `.bin`, `.so`, `.dat`) and sits under a nested random directory.

The package names are random and shaped `com.<4>.<4>.<4>` (for example `com.utqq.hfmb.zcgr`) and the stage-2 gets a new random one.

Any one of the certificate, the `libsid_[0-9a-f]{8}\.so` name or the `Sid*` classes is enough to find the cluster (section 8). Under the packer are a DEVIL RAT sample, Indian bank, government and shopping lures (UCO Bank, AXIS, Bank of India, PM KISAN, m-Parivahan, RTO e-Challan, BILL UPDATE, Bigbasket, Jio Mart), Latin-American accessibility bankers (CLARO/CNT/TIGO “5G”, SALUD), a binance crypto-OTP stealer, and a few other skins (Lock, System Service, CUSTOMER SUPPORT, SEXY CHAT, Flashlight, Service Girls, w8premiumyt).

## 2\. Layer 0: the stub and the chaff

Everything in the APK apart from the loader is there to slow down an analyst or trip up automated unpackers.

Most generic Android unpackers do not reverse each packer. They guess which file is the payload and try a few ciphers on it. The usual guesses are:

1.  **the largest file in `assets/`**;
2.  **a file whose name or extension looks like code**: `*.dex`, `*.jar`, `*.zip`, `*.so`, or names like `payload`, `data`, `classes`;
3.  **skip what looks like media or config**: `*.png`, `*.jpg`, `*.webp`, `*.xml`, `*.json`, `*.cfg`;
4.  **native libraries first**, because that is often where the real decryptor lives.

`Sid` has something against each of these. This is the `assets/` and `lib/` listing of the DEVIL sample:

![Every entry under assets/ and lib/ in the DEVIL sample, largest first: one 7.46 MB entropy-8 blob with a .bin extension under a five-level random path, the loader dex, one real image and page, two 443/523-byte libsid ELF stubs, and 20+ junk files of 10 to 63 bytes, including fake .so files that are not ELF](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b4b7929eb4dc055c.png)

-   Guess 1 works here, since the payload is the largest file, but it sits among junk files of 10 to 63 bytes with random names in random folders.
-   Guess 2 is what most of the junk is for. The `assets/dmpN_<hex>.so` files carry a `.so` extension but are 14 to 16 bytes of random data, not ELF. The real payload is called `t2d6b7d40.bin` here, `kf8975bdc.cfg` in a UCO sample, and `me308497a4e.png` in another.
-   Guess 3 fails because several samples name the payload `.png` or `.cfg`, so an unpacker that skips images and config files never tries to decrypt it.
-   Guess 4 leads to the `libsid_<hex>.so` stub (section 4), which is a 443-byte ELF with no real code.

What works on `Sid` is to pick the payload by its bytes instead of its name, extension or folder. The measure is [Shannon entropy](https://en.wikipedia.org/wiki/Entropy_\(information_theory\)): how evenly a file uses the 256 possible byte values, in bits per byte, on a scale from 0 to 8. A file of one repeated byte scores 0. Text and code score around 4 to 5 (DEVIL’s `classes.dex` and `assets/m.html` both score 4.22 over their first 8 KB). Compressed or encrypted data uses every byte value about equally and scores close to 8. The DEVIL payload scores 7.98.

Two things make this reliable:

-   A file of n bytes cannot score above log2(n). A 15-byte junk file tops out at 3.9 whatever is in it, so the junk files never come close.
-   Real compressed files score high too. DEVIL’s real image `assets/gp.png` scores 7.84, and the ART profile `assets/dexopt/baseline.prof` in `166fc5eb` scores 7.28. But both start with a real file header (`89 50 4E 47` for PNG, `pro\0` for the profile), while the `Sid` payload starts with random bytes, because its first 8 or 16 bytes are the cipher IV. Skipping files that start with a known header removes them.

So the recipe is: for every file under `assets/`, skip it if it starts with a known media, archive, ELF or ART-profile header, compute the entropy of its first 8 KB, and take the highest score. Then try the two outer ciphers from section 3 on it, and accept the result only if it starts with `PK\x03\x04` (an APK) or `dex\n`. In Python:

```python
import math, sys, zipfile

def entropy(data):
    counts = [0] * 256
    for b in data:
        counts[b] += 1
    return -sum(c / len(data) * math.log2(c / len(data)) for c in counts if c)

MAGIC = (b"\x89PNG", b"\xff\xd8\xff", b"GIF8", b"RIFF", b"PK\x03\x04", b"\x7fELF", b"dex\n", b"pro\x00")
z = zipfile.ZipFile(sys.argv[1])
candidates = []
for name in z.namelist():
    if name.startswith("assets/"):
        head = z.open(name).read(8192)
        if head and not head.startswith(MAGIC):
            candidates.append((round(entropy(head), 2), name))
for score, name in sorted(candidates, reverse=True)[:3]:
    print(score, name)
```

On all 56 samples the payload came out on top with a score of 7.97 or higher, and nothing else in `assets/` scored above 5.91. Do not add a size cutoff. The payloads range from 113 KB (`25c70f5e`) to 11.4 MB.

## 3\. Layer 1: the fileless loader (two outer-crypto variants)

The loader decrypts that asset to a stage-2 APK and loads it from memory with `SidFileless.executeInMemory(byte[])`, without writing it to disk:

```fallback
new InMemoryDexClassLoader(ByteBuffer.wrap(stageTwoBytes), context.getClassLoader())
```

There are two outer ciphers. Both take their key from a 64-character hex string in the loader.

(a) Blowfish/CBC/PKCS5 (the India and DEVIL samples). From DEVIL’s `MainActivity.b_fc70(byte[])`:

```gdscript3
key  = hexdecode("84a0a49eee298b6ad78f8ecf310ac0fcb42c0404d08436705497b5bc6ea7427f")  # 32 bytes
IV   = payload[0:8]       # Blowfish block is 8 bytes; IV is prepended to the ciphertext
ct   = payload[8:]
plain = Blowfish(key, CBC, IV).decrypt(ct)   # PKCS5-stripped, gives a stage-2 APK (PK\x03\x04)
```

(b) AES-256/CBC/PKCS5 (the Latin-America samples and several newer India ones). Here `IV = payload[0:16]` and `ct = payload[16:]`. Many of them share the key `b7fcadb82c9ee0bf873c9c1b670285c22814b69201d01fe640cb2e409131b7f1` across unrelated operators, so the key comes with the builder.

![The DEVIL loader in jadx: the Blowfish key constant, IV taken from the first 8 bytes of the asset, and the decrypt feeding executeInMemory](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d59d6c81ae320050.png)

`Sid` can also wrap itself. In `737e2ed8` the stage-2 is another complete `Sid` APK (its own `libsid_b46a1932.so`, decoys and entropy-8 asset), and only the second layer holds the banker. If you automate the unpacking, check every stage-2 for `Sid` again.

The loader hides its own strings with `SidStringDecrypt.decrypt`: AES/ECB/PKCS5 over Base64, with the key in a static field. In some samples the anti-analysis strings are in plain text.

## 4\. The anti-analysis kit

`Sid` ships a set of anti-analysis classes. In the DEVIL sample:

-   `SidSandboxCheck.isEmulator()` works. It checks `System.getProperty("ro.kernel.qemu")`, `Build.HARDWARE` in { `goldfish`,`ranchu` }, `Build.PRODUCT` in { `sdk`,`vbox86p` }, `Build.MODEL` in { `Emulator`,`Android SDK` }, and `Build.FINGERPRINT` containing `generic`. Any match returns true.
-   The loader also has `SidSandboxCheck.isDebuggerConnected()`, `SidAntiTamper.verifySignature(ctx)` (a MessageDigest over the signing cert), `SidNetworkEvasion` (`getSimState()`, `getNetworkOperator()` and `isRoaming()`, to bail out on lab devices with no SIM or on roaming) and `SidLowSlow.randomDelay()` (`Thread.sleep(random()*...)`, to outlast sandboxes with a time limit).
-   `SidAntiRoot.checkSuBinary()` tests `/system/bin/su`, but the compiled method returns `false` on both branches, so it never detects root in this sample.
-   `SidNativeBridge` declares `initNative`, `checkEnvNative`, `decryptNative(byte[], byte[])` and `loadNative()`, and `loadNative()` calls `System.loadLibrary("sid_<hex>")`. But the shipped `libsid_<hex>.so` is a few hundred bytes with a single junk string (`gynrH`). It is a decoy. The real decryption is the Java Blowfish/AES code in section 3.

## 5\. Layer 2: the payloads and their string crypto

The decrypted stage-2s are SMS stealers (READ/RECEIVE/SEND_SMS, often with READ_CONTACTS/READ_CALL_LOG), socket RATs, or a banker. Their strings are hidden in four ways.

StringFog XOR. The decoder does `Base64.decode(s)` then `data[i] ^= key[i % len(key)]`. In the earliest India samples the key comes from case 1 of the packed-switch in `Ba.a()`, reached through a lazy wrapper (`Vk.a` set to `new vl(new Ba(1))`). That case is the string `"73,41,88,31,112"`, split and parsed to bytes. Running the key over the config constants gives `https://ben10-playremove.in/`. Some samples call the same decoder `Tk.a`.

![The ben10 StringFog decode: Base64 then XOR with \[73,41,88,31,112\], recovering ben10-playremove.in](https://starlabs.sg/blog/2026/images/SID-FUD-fig02-ben10-stringfog.png)

Byte-array XOR plus flattened control flow (the BT banker, section 6f). Every string is built as `X.a(byte[] data, byte[] key)` from two `fill-array-data` arrays, decoded as `data[i] ^ key[i % len(key)]`. The config values that matter sit in static initializers that are control-flow flattened: each state is an Arabic-character string whose `hashCode()`, XORed with a few constants, selects the next `sparse-switch` case. jadx cannot decompile these methods (section 6f). The resolved values feed a `PBKDF2WithHmacSHA1(password, salt, 65536, 128)` key and an AES/CBC IV that decrypt the host list. The password, salt and IV are the same in every BT banker sample we have.

Char-table (the Firebase samples). A class holds a `short[]` table and getters that XOR a slice of it with a per-field constant, `chr(table[start + i] ^ key)`. In the Jio Mart samples the table and getters live in a `Keys` class (`getFirebaseUrl()`, `getProjectId()`, `getAdminEmail()`, `getGoogleApiKey()`). In the AXIS samples each class carries its own table and every call site passes `(table, start, length, key)` as constants. Re-implementing the decoder gives the full Firebase config, including `gesck92jxsks` and `kusal@playremove.tg`.

![The Keys char-table in jadx: a short\[\] table and the per-field getters that XOR slices of it](https://starlabs.sg/blog/2026/images/SID-FUD-fig03-jewel-keys.png)

![The decoder re-implemented in Python, reproducing the Firebase URL, project id, apiKey, appId, and the kusal@playremove.tg admin email](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8c766beb8e0db975.png)

Plain strings. The Groklem samples (DEVIL and Service Girls) keep their C2 values as plain string constants, spread over a config class, a Telegram helper and an AI client (section 6a).

## 6\. C2s by family (verified source to sink)

For every sample in this section we followed the C2 value in the stage-2 from the constant that holds it to the call that uses it: a socket connect, an HTTP request, a Firebase write or a Telegram API call. The families are grouped by how they talk to their operator.

(a) Groklem socket RAT: DEVIL and Service Girls.

DEVIL (`aac2e133`, app label “Credit card moto service”) and Service Girls (`1a220325`) have different lures, hosts and ports, but the same stage-2 code: both keep almost everything in a package named `z9q4n3k8x1m7`, and 2,619 of DEVIL’s 2,664 classes there have the same names in Service Girls.

DEVIL’s socket settings are in `z9q4n3k8x1m7.kl1`:

![DEVIL’s config class kl1 in jadx: relay\_token (a JWT), relay\_url 103.211.56.91, web\_site\_link fliopmonsoon.shop/public/, getLastDaysSms\_for\_AI and is\_ai\_is\_run, mainip 103.211.56.91, mainport 8710, and side-channel ports 8711 to 8716](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91bfad171f22dd30.png)

-   The command channel is a raw TCP socket to `mainip` `103.211.56.91` on `mainport` `8710`.
-   Each feature has its own socket on the same host: `scren_redrport` 8711, `sc_cast_serverPort` 8712, `camSERVER_PORT` 8713, `folder_SERVER_PORT` 8714, `micserverPort` 8715 and `hvnc_port` 8716.
-   `web_site_link` is `https://fliopmonsoon.shop/public/`.
-   `relay_url` is `103.211.56.91`, the same as `mainip`, and nothing else reads it.

`relay_token` is a JWT whose payload decodes to `{"a":74, "b":"c01f5a38...", "e":1839281520, "l":"DEVIL-LRJK-BAV7-2BHG-7QBC", "u":"ERROR1200"}`. `kl1.kxAuth(socket)` writes the token and a newline as the first bytes on a socket, unless the field is empty or still holds the builder placeholder `KXRELAYTOKENPLACEHOLDER`:

![jadx view of kl1.kxAuth(Socket): getRelayToken(), return if null, empty or equal to “KXRELAYTOKENPLACEHOLDER”, otherwise write relayToken + “\\n” to socket.getOutputStream() and flush](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/403f4c9e1060b278.png)

`d1.c`, which opens the command socket, calls it straight after `socket.connect`, and the feature sockets (`lu`, `bi`, `h10`, `wb0`, `no0`) do the same:

![jadx view of d1.c: new Socket, socket.connect(new InetSocketAddress(kl1.z().get(), serverPort), 8000), kl1.kxAuth(socket), then on success sh1.a(“Client : " + kl1.i() + " Connection successful!”)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/29d4b91cb51cf20a.png)

So every DEVIL socket starts with the same token line, which can be matched on the network (section 8). The `l` claim reads like a key, but nothing in the code we have checks it, so we do not know what it is for.

Two more C2 values sit outside `kl1`:

-   `z9q4n3k8x1m7.r60` is the AI client: `BASE_URL = "http://64.90.7.98:8898/v1/"`, path `chat/completions`, `DEFAULT_MODEL = "grok-4.20-0309-non-reasoning"`.
-   `z9q4n3k8x1m7.sh1` is a Telegram helper with bot `8553877588:AAG9UwJChYy4-Leli-uShCILk-Eu0vvOtRE` and chat `-1003942066290`. Its callers pass connection status only (“Client: Connection successful!”, “Connection failed: ”, “Retrying connection in 15 seconds…”), and it wraps each line as a `MianSocket` log entry. Stolen data does not go through it.

![jadx view of DEVIL’s sh1: BON = “8553877588:AAG9UwJ…” and CID = “-1003942066290”, a() formatting a “LOG / MianSocket” message, and b() posting JSON with chat\_id CID to https://api.telegram.org/bot8553877588:…/sendMessage](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/84619b98abd2e04a.png)

Service Girls’ config class `ms0` has the same fields, with the same misspellings (`Blcak_screen_on_off`, `runfor_deley`, `is_Pngrab_run_for_time`, `getLastDaysSms_for_AI`) and the same defaults:

![Service Girls’ config class ms0 in jadx: the same field layout as DEVIL’s kl1, with mainip 45.154.96.23, mainport 9999, target\_dropper\_pkgname com.mentorship.national.govt, and the side-channel ports 5058, 5055, 5150, 5059, 5000, 8888](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6b6f792f462bead3.png)

Here `mainip` is `45.154.96.23` and `mainport` is `9999`, and `fa0.c` connects to them. Service Girls matches the [Groklem](https://starlabs.sg/blog/2026/11-groklem-an-android-banker-that-rents-grok-to-read-your-texts/) samples we wrote up earlier on every point we can check:

-   the same port set: commands on 9999, `hvnc_port` 8888, `scren_redrport` 5058, `sc_cast_serverPort` 5055, `camSERVER_PORT` 5150, `micserverPort` 5000, `folder_SERVER_PORT` 5059;
-   `target_dropper_pkgname = "com.mentorship.national.govt"`;
-   the `Main_Socket` log tag;
-   an AI client calling `https://api.x.ai/v1/chat/completions` with model `grok-4.20-0309-non-reasoning`;
-   a Telegram helper with chat id `58898125`.

The Telegram helper is `we1`, and in this sample it cannot send anything:

![jadx view of Service Girls’ we1: BON = “Bot Token” and CID = “58898125” as static constants, and b() opening new URL(“https://api.telegram.org/botBot Token/sendMessage”) with chat\_id CID](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f8c9cd850e9cc13.png)

`BON = "Bot Token"` is the template placeholder, so the request goes to the literal `https://api.telegram.org/botBot Token/sendMessage` and there is no bot to report. Like DEVIL’s `sh1`, it only forwards `MianSocket` log lines, and an `off_tg` setting turns it off.

DEVIL is the same code with four changes: its own ports (8710 to 8716), the relay token sent at the start of every socket (`kxAuth` does not exist in Service Girls), AI calls that go to the operator’s own endpoint at `64.90.7.98:8898` instead of `api.x.ai` (same model name), and a real bot token in the Telegram helper.

(b) playremove: one operator, one code base, 19 samples. We call this operator playremove, after the `ben10-playremove.in` domain its stealer talks to and the `kusal@playremove.tg` admin address in its Firebase samples. It is the largest cluster in the set.

The stealer. 17 samples carry the same stage-2 code package, `com.connectivitychecker`. It steals SMS and call logs, and it can send SMS, forward SMS, set call forwarding and run USSD codes on command. Its REST endpoints are relative paths on one base URL:

-   `GET /api/devices/config` with headers `X-App-Id` and `X-Customer-Id` (same value), plus `Authorization: Bearer <device key>` once it has one
-   `api/devices/register`, `api/heartbeat`, `api/checks/`
-   `api/sms/store`, `api/sms/fetch/batch`, `api/call-logs/upload`
-   `api/sms/send/status`, `api/sms/forward/ack`, `api/call-forward/status`, `api/ussd/status` (acks for operator-triggered actions)

![The connectivitychecker REST surface in jadx: the /api/devices/\* and /api/sms/\* endpoints, the X-App-Id header, and the Bearer auth](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/10e656d10849a929.png)

The base URL comes from one constant, the same in all 17 samples:

```fallback
U0.g = Vk.Y( Tk.a("IV0sbwNzBnd9FScYaDIAJUghbRUkRi56XiBHdw"), '/' )
     = Base64 decode, XOR [73,41,88,31,112], trim trailing '/'
     = https://ben10-playremove.in
S0.j:  GET U0.g + "/api/devices/config"
```

In 8 samples the same constant is also decoded inside a coroutine worker (`Ga.j`). The only value the server hands out at runtime is the per-device Bearer key (`device_api_key`), which `/api/devices/config` returns.

In jadx the host looks like a runtime value, because jadx fails on `U0.<clinit>`, the one method that sets it, and prints `Method not decompiled` in its place. Here is what jadx shows for class `U0`:

![jadx code view of U0: the static block is replaced by “Method dump skipped, instructions count: 288” and throw new UnsupportedOperationException(“Method not decompiled: defpackage.U0.():void”), while the method below builds g + “/” + str with X-App-Id APP-D18C-G677-UCO](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2aa125ebc59967ff.png)

The Smali tab for the same class shows what the decompiler could not:

![jadx Smali view of U0.: const-string v2 “IV0sbwNzBnd9FScYaDIAJUghbRUkRi56XiBHdw”, invoke-static LTk;->a, const/16 0x2f (’/’), invoke-static LVk;->Y, sput-object v2, LU0;->g](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4b6eca6626a61960.png)

The `const-string`, the `Tk.a` call and the `sput-object` into `U0.g` are in plain sight. When jadx cannot show where a field is set, read the Smali before treating the value as runtime. The second trap was `assets/s.bin` (AES, key `SHA-256(packageName)`). It decrypts, but all it holds is an `AppVerifier` anti-tamper class.

![The s.bin dead end: it decrypts with SHA-256(packageName) to an AppVerifier anti-tamper class, not to the C2 config](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/62a8ec7b7dfd2dfc.png)

The campaign tag. The `X-App-Id` value is a plaintext constant, and it splits the 17 samples by lure better than package names do:

| X-App-Id | samples | lures |
| --- | --- | --- |
| `APP-D18C-G677-UCO` | 12  | UCO Bank KYC, and the PM-KISAN re-skins (`22b61a80`, `3037a774`, `901fbae9`) |
| `APP-R9WG-CHS5-RTO11` | 3   | m-Parivahan (`864190ab`), RTO e-Challan (`a80f6a88`), `3bb0e82a` |
| none in plaintext | 2   | BILL UPDATE (`5a87d693`), Bank of India KYC (`49d82842`) |

The PM-KISAN samples are re-skinned UCO samples and still carry the UCO tag.

A deeper wrapper. `49d82842` is a connectivitychecker sample buried three layers deeper than the rest:

1.  `Sid` (Blowfish) gives a stage-2 that is itself another dropper. We call it Cyomivlkw, after its loader class. The same dropper delivers other families in our collection too.
2.  The Cyomivlkw stage decrypts asset `kqqqhzedWsiQ` with AES-256-CBC (key `adc4d89a...`, IV = first 16 bytes) and gets `com.mobile.core.service.MyActivity`.
3.  `MyActivity.L0` passes asset `DhCiUG...` to `Vault.open`, a two-layer XOR vault. CRLX v1: body XOR `sha256(KEY || "|crlx-v1")` XOR IV1. Then SVLT v2: body XOR `KEY` XOR IV2, with `KEY = e5029af6...`. The result is a zip holding `base.apk`.
4.  `base.apk` (`c48b0c98...`, label “Bank of India Kyc”) is `com.connectivitychecker`, with the same `U0` constant and the same host.

The Firebase banker. Two samples use the `Keys` char-table instead: `bea7f8e9` and `cfd31271` (both “Jio Mart”). `Keys.oYZIkgxK(start, end, key)` returns `chr(table[i] ^ key)` over a 164-entry `short[]`. The getters decode to `https://gesck92jxsks-default-rtdb.firebaseio.com`, project `1075533416123`, admin `kusal@playremove.tg`. `MyApplication.onCreate` feeds them to `FirebaseOptions.Builder` and then `initializeApp`. `SmsReceiver` pushes each SMS to `Mansoor/<deviceId>/sms_logs`, and an SMS-forwarding number sits at `config/smsForwardingNumber`. The `playremove.tg` admin address is what links this Firebase backend to the `ben10-playremove.in` stealer.

(c) Firebase Realtime Database operators. These samples write stolen SMS to a Firebase Realtime Database (RTDB) that the operator owns, with `setValue` or `push`. One Firebase project can hold several RTDB instances, so we group them by project number, which can also be reported to Google.

| Firebase project (number) | RTDB instance(s) | apiKey / appId | lure / operator |
| --- | --- | --- | --- |
| 337686384168 | gudu-rain, boiapayush, bfhfjfjfjjf-67770, xjfihrjeoue (+ Telegram bot `7712484168:...`) | AIzaSyDyUEkcmPvzpvCdNnypswfoMXaM1WLsWPw / 1:337686384168:android:980ecb8121dff5c0c6af1d | PM KISAN YOJNA |
| 963352168634 | rajcourierservicelimited | AIzaSyAEdcohJ3AA09GTnMJpWyJyU4XhK7lIcdA / 1:963352168634:android:0b649404b00f5b5ecc1a83 | CUSTOMER SUPPORT |
| 1043909511037 | adminnewpanel | AIzaSyBMZaoS9kiz0T0rA1xNW0N34vBdA51SsJE / 1:1043909511037:android:5d7b7127e0ed6edc0bae14 | RTO Traffic Challan |
| 129466069158 | bigbasket2-72b56, codexbigbasket1 (secondary project 5397688073) | AIzaSyABEu5Urf-pj9pfNtOekNvzHc1VTg-5fzQ / 1:129466069158:android:6847ff39feafd0db508467 | Bigbasket |
| 565031006576 | ggag-7488f | AIzaSyA8ZnovrimSKSKKVXDkN9wYddC0Pt8qVrU / 1:565031006576:android:c49153e685c10e4524dfb5 | SEXY CHAT |
| 1075533416123 | gesck92jxsks | AIzaSyBCdi35X_EImT2Z9LcM4emT13qu8B0iYbw / 1:1075533416123:android:79cb094a3a2e0a327c8b9e | playremove banker (admin [kusal@playremove.tg](mailto:kusal@playremove.tg)) |
| 53053262618 | exam-schluco (bucket exam-schluco.firebasestorage.app) | AIzaSyCJbaxYdoRCABNHYCBJv0a1_CSfVTpfDis / 1:53053262618:android:e390399e6818cefeaffaa3 | binance crypto-OTP stealer (`52cbf2c8`) |
| 752918682869 | babu-15 (project id server-001-4cec4) | AIzaSyBu1Ygcb9-DAx5zbkiN3GQ7sq07R2bFygI / 1:752918682869:android:a523c2361a5afe2f7df9bc | AXIS Credit Card (`a5b0ddad`, `c8f132dc`) |

Both AXIS samples decrypt to the byte-identical stage-2 (`com.agvt.qytv.okpa`), so it is one payload wrapped twice. Its strings use the per-call-site char-table from section 5:

![AXIS AppPreferences in jadx: a short\[\] table and a static block that sets HARDCODED\_FIREBASE\_URL, FIREBASE\_API\_KEY, FIREBASE\_APP\_ID, FIREBASE\_PROJECT\_ID, FCM\_SENDER\_ID and FIREBASE\_STORAGE\_BUCKET from (table, start, length, key) calls](https://starlabs.sg/blog/2026/images/SID-FUD-fig15-axis-appprefs.png)

![The same calls decoded: (9, 43, 1771) gives https://babu-15-default-rtdb.firebaseio.com, then the API key, app id, project id server-001-4cec4, sender 752918682869 and the storage bucket](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/50f666fc4604845f.png)

`MyServices.ensureFirebaseAppInitialized` feeds these values to `FirebaseOptions.Builder` and `initializeApp`. `SmsReceiver` reads `getOriginatingAddress()` and `getMessageBody()` and writes them with `FirebaseDatabase.getInstance(url).getReference(...).setValue(...)`. The same sample uploads old SMS, the installed-app list and phished card data and sends gallery photos to Cloudinary using credentials it reads at runtime from an `admin_config` node in the same database.

(d) Telegram Bot API. Three bots, and in every sample the token and the chat id are hardcoded in the stage-2.

System Service (`e2b69f98`) is a RAT that its operator controls through Telegram. `MonitorService` holds the token and the chat id as constants:

![jadx view of MonitorService: BOT\_TOKEN 8223300236:AAF3b4Q…, CHAT\_ID 8666625131, POLL\_INTERVAL\_MS 8000, and the getUpdates, sendMessage, sendPhoto, sendDocument, sendAudio and getFile URLs built on BASE\_URL](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0c6b1ee9bf03e0f8.png)

It polls `/getUpdates` every 8 seconds and runs commands typed into the chat: `/status`, `/contacts`, `/camera`, `/frontcam`, `/location`, `/files`, `/sms`, `/audio`. Results go back to the chat the command came from, or to the hardcoded `CHAT_ID` if the update has no chat id:

![jadx view of handleUpdate: chatId is taken from message.chat.id and falls back to CHAT\_ID, then the text is matched against /status, /alive, /contacts, /camera, /frontcam](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/69548a27fd567834.png)

w8premiumyt (`99233707`) keeps its bot in a JSON file inside the stage-2, `assets/logo.json`. `MainActivity`, `UploadService` and `W8AccessibilityService` all read it:

![jadx view of MainActivity.onCreate: getAssets().open(“logo.json”), then config.getString(“bot\_token”) into botToken and config.getString(“chat\_id”) into chatId](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bbfe95fd929944b4.png)

![assets/logo.json in jadx: bot\_token 8819640969:AAF8vy…, chat\_id 8354850124, and switches for SMS, contacts, call log, storage, location, background front camera and microphone at 30-second intervals](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/36089466f18137a0.png)

The same file turns on SMS, contacts and call-log theft, and front-camera, microphone and location capture every 30 seconds.

PM KISAN (`a132cdf2`, `fa490c23`) writes SMS to Firebase (section 6c) and also sends a device report to Telegram. The bot list is `res/raw/Loda`, byte-identical in both samples:

![res/raw/Loda in jadx: chatIDs \[“7438329471”\], tokens \[“7712484168:AAGlbi…”\], workSuccess 1](https://starlabs.sg/blog/2026/images/SID-FUD-fig25-pmkisan-loda.png)

![jadx view of MyService: after updateDataToFirebase and insertMessages, AdminInfo.fromJsonFile(R.raw.Loda) gives getTokenChatMap(), and every entry goes to TelegramBotUtils.sendMessage(key, value, str2, …)](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/62153ae2af76ab5f.png)

| bot token | chat id | where it is stored | lure |
| --- | --- | --- | --- |
| 8223300236:AAF3b4QNahVJgEIRm3Y86wDrnVYGFbzn7Q8 | 8666625131 | `MonitorService` constants | System Service (`e2b69f98`) |
| 8819640969:AAF8vyGeIbyPsl8sskLiHLmn6Nc_Rqbf2xw | 8354850124 | `assets/logo.json` | w8premiumyt (`99233707`) |
| 7712484168:AAGlbiVYuf8WH5ElQaD9G5uAaDgRMcuXrQg | 7438329471 | `res/raw/Loda` | PM KISAN (`a132cdf2`, `fa490c23`) |

(e) Cloudflare Worker relay. The Flashlight sample (`25c70f5e`, stage-2 `com.rpuz.mjnd.mvby`, operator redx-hack) is another Telegram command bot, with commands such as `/sms`, `/contact`, `/gmail` and `/open`. `TelegramService.loadConfigFromAssets` reads the bot token `8319429458:AAECoRwjiTsIQnhl24HhcxHrCRZkbD9xENs` and chat id `8342612082` from `assets/token.json`:

![jadx view of TelegramService: the /gmail, /contact, /sms and /open command handlers, then loadConfigFromAssets reading getAssets().open(“token.json”) into botToken and allowedChatId](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e574a69398dd82d3.png)

Every Bot API call goes through `https://proxy.redx-hack.workers.dev?url=` with the real `api.telegram.org` address URL-encoded in the `url` parameter, so the phone never talks to Telegram directly. The poll request is `PROXY_PREFIX + URLEncoder.encode("https://api.telegram.org/bot" + botToken + "/getUpdates?offset=" + ...)`, and commands are only accepted from the configured chat:

![jadx view of the poll loop: a GET to PROXY\_PREFIX + URLEncoder.encode(…), then for each update handleCommand runs only if allowedChatId is empty or equals the sender’s chat id](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/870b95fd932f8b0e.png)

(f) The BT banker. These 18 samples are Android bankers that put their own name and version in their config, `BT-v3.4.1` to `BT-v4.7.4`, so we call the family BT. They read SMS, log keystrokes, capture the lock-screen PIN and stream the screen with MediaProjection. They come in two groups. 11 Latin-American samples (`BT-v3.4.1`) use SALUD (Colombia’s MinSalud) and CLARO, CNT and TIGO “5G” (Ecuadorian and regional telcos) as lures. 7 samples with the app label “Lock” carry `BT-v4.5.5`, `v4.6`, `v4.6.1` or `v4.7.4`.

The host list. Every BT sample hides its hosts the same way. The host list is `ly.a(holder.hosts)`, and `ly` is plain AES/CBC with a PBKDF2 key, but every string in it is a byte-array pair:

![jadx view of the Lock config cipher class ly: the cipher and KDF names are mb0.a(byte\[\], byte\[\]) pairs, cipher.init(i, d(), new IvParameterSpec(e(ge.E0))), and a(str) = AES decrypt of Base64(str)](https://starlabs.sg/blog/2026/images/SID-FUD-fig17-bt-ly-pbkdf2.png)

The password, salt, IV, host list and panel path all come from static initializers that jadx cannot decompile, the same failure as `U0` above:

![jadx view of the Lock holder class: the static block is “Method not decompiled: com.qaes.mxzx.cumd.teacherlymbntadfoyiychw.()”, and the getter below it is a while(true) switch on (("…".hashCode() ^ 637) ^ 557) ^ 337) ^ -1079710648](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9bbb7b299fcbd9d6.png)

So we read the Smali of the two static initializers instead. The code only builds strings: it decodes `fill-array-data` byte pairs with the XOR helper, joins the pieces with `StringBuilder`, strips junk with `s.replace(junk, "")`, and picks the next block from a `sparse-switch` on `String.hashCode()`. The values we recovered, and the decrypted host list for each sample:

![Values read from the Smali, and the decryption output: for 614bfc00 the password 4814780584699673, salt 2894356330652558, IV 2230209522049090, host ciphertext IbnRcjQim5+fcr065MBrQg==, panel path /yaarsa/private/, and the decrypted host 181.215.242.52; then the host lists of the other Lock samples, 0db59287 on 108.165.179.68, and the Latin-American control sample on 69.169.107.33](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e41bb17a3a689b7f.png)

The same method on a Latin-American sample reproduced `69.169.107.33`, which we had already decrypted by hand:

![The Latin-American banker config: PBKDF2WithHmacSHA1 with a fixed password and salt over 65536 iterations, then AES/CBC, decrypting to 69.169.107.33](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/21118d1f6b6cba18.png)

How the host is used. The config class (`sc` in the Latin-American sample `7a57b600`, `ge` in `614bfc00`, `cc` in `0db59287`) builds three URLs from that host list:

-   `b()` returns `http://<host>/yaarsa/private/yarsap_80541.php`. The banker POSTs its device JSON there to register.
-   `c()` returns the WebSocket command channel from a `<` -separated list, opened with OkHttp’s `newWebSocket`.
-   `a()` returns `http://<host>/yaarsa/private/log_error.php`. Only the crash handler uses it.

The registration method in the Latin-American sample, `w.y()`, is another method jadx cannot decompile. Its Smali shows `sc.b()` going into `new URL` and `openConnection`:

![jadx Smali view of w.y()Z in 7a57b600: invoke-static sc->b()Ljava/lang/String;, new-instance java/net/URL, URL->(String), URL->openConnection()](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d43f8548957fe2a7.png)

The reply goes to `w.s()`, which sets the WebSocket address. In jadx every string in it is still a byte-array pair:

![jadx view of w.s(String) in 7a57b600: str.startsWith(m70.a(…)), a JSONObject built from the reply, optString calls with encoded names and defaults, then sc.c = optString, sc.d = b2, and z()](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1a774f0af7f9d7a3.png)

With the strings decoded it reads:

![The BT flow decoded for 7a57b600: sc.a() builds …/log\_error.php for the crash handler xu.b(), sc.b() builds …/yarsap\_80541.php for the registration POST in w.y(), and w.s() takes a Conf: reply and sets sc.c to the reply’s sk field, default ws://195.160.221.203:8080/, or to ws://<red\_ip>:8080/ when the red\_ip setting exists, then calls z() to open the WebSocket](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8b02192a71e3121b.png)

So the Latin-American samples register with `69.169.107.33`, but unless the panel’s reply carries an `sk` field, they take commands over `ws://195.160.221.203:8080/`. All 11 Latin-American samples carry that default. In the Lock samples the default is the placeholder `ws://127.0.0.1:8080/`, and when the reply has no `sk` or `ad` field the banker uses `ws://<host>:8080/` with the first host in the decrypted list whose panel answers.

`log_error.php` is not a C2 endpoint. The only class that requests it is a `Thread.UncaughtExceptionHandler` that posts crash reports:

![jadx view of xu in 7a57b600: public class xu implements Thread.UncaughtExceptionHandler, and b(String, String) opening new URL(sc.a()) and POSTing the error](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/94d2219526520ad5.png)

## 7\. Operator and family map

We split the operators by the exfil endpoint they own, by shared config secrets and by code base.

F1, Groklem socket RAT (2 samples, at least 2 operators). DEVIL (`103.211.56.91:8710`, `fliopmonsoon.shop`, a Telegram bot for connection logs, an AI endpoint at `64.90.7.98:8898`, relay token with `l` claim `DEVIL-LRJK-BAV7-2BHG-7QBC`) and Service Girls (`45.154.96.23:9999`). The code is the same and the infrastructure is not, so we count two operators.

F2, playremove (19 samples, the largest operator). 17 `com.connectivitychecker` samples on `ben10-playremove.in`, split into two campaigns by `X-App-Id` (`APP-D18C-G677-UCO`, `APP-R9WG-CHS5-RTO11`), plus 2 Firebase samples on `gesck92jxsks` whose admin is `kusal@playremove.tg`. One sample (`49d82842`) arrives through a Cyomivlkw dropper and a CRLX vault inside `Sid`, so this operator uses more than one packer. Lures: UCO Bank, Bank of India, m-Parivahan, RTO e-Challan, BILL UPDATE, PM KISAN, Jio Mart.

F3, Firebase SMS-stealer operators (section 6c), keyed on the project number: PM KISAN (`337686384168`, four RTDB instances plus a Telegram bot), CUSTOMER SUPPORT (`963352168634`), RTO Traffic Challan (`1043909511037`), Bigbasket (`129466069158`), SEXY CHAT (`565031006576`), the binance crypto-OTP operator (`53053262618`, `exam-schluco`), and AXIS (`752918682869`, `babu-15`). We count each project number as a separate operator.

F4, Telegram and Cloudflare-Worker operators. The System Service bot (`8223300236`, chat `8666625131`), the w8premiumyt bot (`8819640969`, chat `8354850124`), and redx-hack (`proxy.redx-hack.workers.dev` with bot `8319429458`, chat `8342612082`), which fronts Telegram through a Worker to hide the endpoint. The tokens and chat ids all differ, so we count at least three operators.

F5, BT banker (18 samples). The 11 Latin-American samples register with `69.169.107.33` and take commands from `195.160.221.203:8080` by default. The 7 Lock samples use `181.215.242.52`, `160.191.14.167`, `103.118.183.25`, `139.84.133.62`, `144.31.223.202` and `108.165.179.68`. Every sample has the same PBKDF2 password, salt and IV and the same `/yaarsa/private/` panel path. That could be one operator running several panels, or one kit sold with its defaults left in. The binaries cannot tell these apart, so we keep them as one family.

Counting by what each operator owns (a host, a Firebase project number, a bot token, a campaign tag, a relay token or a shared config secret), the operators are at least two Groklem customers, one large India operator (playremove), seven Firebase-only operators told apart by project number, three Telegram operators and the BT banker operator or operators.

## 8\. Detection and hunting

### Hunting in an APK collection

Two things in a `Sid` APK can be matched without unpacking anything, because they are stored uncompressed: the file names in the ZIP directory and the APK signing block. The rule below uses both. `Sid_Packer_Cert` matches the `SID_FUD` JAR signature files, or the `CN=SID FUD` name inside a v2/v3 signing block. `Sid_Packer_Layout` matches the decoy library name.

```fallback
rule Sid_Packer_Cert
{
    meta:
        description = "APK signed by the Sid packer: SID_FUD JAR signature files or CN=SID FUD in the v2/v3 signing block"
        cert_sha256 = "a3444b42987d0ecfe8cb1d33a48d7c5c7ff9a5eab37a81591f8794d7d96b6cf3"
    strings:
        $jar_sf   = "META-INF/SID_FUD.SF"
        $jar_rsa  = "META-INF/SID_FUD.RSA"
        $sigblock = "APK Sig Block 42"
        $cn       = { 06 03 55 04 03 (0C | 13) 07 53 49 44 20 46 55 44 }   // OID 2.5.4.3 (CN), "SID FUD"
    condition:
        uint32(0) == 0x04034B50 and (($jar_sf and $jar_rsa) or ($sigblock and $cn))
}

rule Sid_Packer_Layout
{
    meta:
        description = "APK carrying the Sid decoy native library name"
    strings:
        $lib = /lib\/[a-z0-9_-]{3,16}\/libsid_[0-9a-f]{8}\.so/
    condition:
        uint32(0) == 0x04034B50 and $lib
}
```

We ran both rules over the 364 files in our samples folder. Each rule matched all 56 samples in this post and three more `Sid` samples that are not in it. Nothing else matched.

If your tooling parses dex (androguard, jadx, a sandbox report), two more checks work: the eight `Sid*` classes in the default package and a call from `SidFileless.executeInMemory` to `InMemoryDexClassLoader`. They cannot be matched with YARA on the raw APK, because `classes.dex` is compressed inside the ZIP.

### What not to anchor on

-   The contents of `libsid_<hex>.so`. It is a few hundred bytes with one junk string and nothing in it is stable enough to match.
-   The asset names and extensions. They are random in each sample.
-   The anti-root check. It always returns `false` (section 4).
-   The shared AES-256 outer key `b7fcadb8...`. It comes with the builder and is shared by unrelated operators.
-   Ad and SDK domains in the banker samples. They come from bundled libraries and resources, not from the C2 code.

### Network

-   BT banker: an HTTP POST to a bare IP for `/yaarsa/private/yarsap_80541.php`, followed by a WebSocket to port 8080 on a bare IP. Crash reports go to `/yaarsa/private/log_error.php` on the same host. The paths are the same in all 18 samples.
-   playremove: `GET /api/devices/config` with an `X-App-Id: APP-XXXX-XXXX-<tag>` header (`APP-D18C-G677-UCO`, `APP-R9WG-CHS5-RTO11`). The header stays the same if the host changes.
-   DEVIL: a TCP session whose first line is the relay token, starting `eyJhIjo3NCwi`, to a high port on a bare IP. Plain HTTP `POST /v1/chat/completions` to `64.90.7.98:8898`.
-   Service Girls and other Groklem samples: a long-lived raw TCP session to port 9999 with side sockets on 5000, 5055, 5058, 5059, 5150 and 8888, and TLS to `api.x.ai` from a phone that has no reason to use it.
-   redx-hack: requests to `proxy.redx-hack.workers.dev?url=` carrying a URL-encoded `api.telegram.org` address.
-   The bot tokens in section 9 can be reported to Telegram and the Firebase project numbers to Google.

## 9\. IOC tables

### Family anchor

-   Signing cert: `a3444b42987d0ecfe8cb1d33a48d7c5c7ff9a5eab37a81591f8794d7d96b6cf3` (`CN=SID FUD, OU=Security, O=SID, L=Unknown, C=XX`, serial `0xed14546fdca0e429`), present in all 56 samples, not the Android debug cert.
-   Re-signing certificate on `c8f132dc` (v2/v3 block only, ZIP contents identical to `a5b0ddad`): `492682f877607ee99df2ddd2bd5953fd727bdf6e19d397de9dbbafd582bcad75` (`CN=np, OU=np, O=np, L=南京, ST=江苏, C=中国`). Also signs unrelated families in our collection, so it is not a `Sid` or operator anchor.
-   File names: `lib/<abi>/libsid_<8 hex>.so`, `META-INF/SID_FUD.SF`, `META-INF/SID_FUD.RSA`.

### Confirmed C2s (ingested, verified source to sink)

-   HTTP: `ben10-playremove.in` (playremove connectivitychecker, 17 samples; campaign tags `APP-D18C-G677-UCO`, `APP-R9WG-CHS5-RTO11`).
-   BT banker, registration `http://<ip>/yaarsa/private/yarsap_80541.php` and WebSocket `ws://<ip>:8080/`: `69.169.107.33` (Latin-American samples, registration), `195.160.221.203:8080` (Latin-American samples, default WebSocket), `181.215.242.52`, `160.191.14.167`, `103.118.183.25`, `139.84.133.62`, `144.31.223.202`, `108.165.179.68` (Lock, 7 samples).
-   Firebase RTDB: the section 6c hosts, keyed by projects `337686384168`, `963352168634`, `1043909511037`, `129466069158`, `565031006576`, `1075533416123` (gesck92jxsks / playremove, 2 samples, root `Mansoor/`), `53053262618` (exam-schluco / binance), `752918682869` (babu-15 / AXIS, 2 samples).
-   Groklem: `103.211.56.91:8710` and side channels 8711 to 8716 (DEVIL), `45.154.96.23:9999` (Service Girls), AI proxy `http://64.90.7.98:8898/v1/chat/completions` (DEVIL).
-   Telegram (token / chat id): `8553877588:...` / `-1003942066290` (DEVIL), `8223300236:...` / `8666625131` (System Service), `8819640969:...` / `8354850124` (w8premiumyt), `7712484168:...` / `7438329471` (PM KISAN), `8319429458:...` / `8342612082` (redx-hack).
-   Cloudflare Worker: `proxy.redx-hack.workers.dev` (redx-hack).
-   DEVIL web relay `fliopmonsoon.shop/public/`; relay token `l` claim `DEVIL-LRJK-BAV7-2BHG-7QBC`.

### Keys and secrets (for unpacking, not blocking)

-   BT banker config: PBKDF2WithHmacSHA1 password `4814780584699673`, salt `2894356330652558`, 65536 iterations, 128-bit; AES/CBC IV `2230209522049090`.
-   Cyomivlkw stage key `adc4d89a71ec584f4f6051782f8ad37083db2f955af4fefcd4ff85a73f2302b1`.
-   CRLX/SVLT vault key `e5029af6240118c1df3e39bf9a33e62b51ba4f12ed8ebc9221c5851a67045131` (`49d82842`).

### Unpacked stages (full sha256)

| sample | stage | sha256 |
| --- | --- | --- |
| aac2e133 | stage-2 (DEVIL / Groklem) | 75b70835891227899114b91e494c60d27f2fa10a01401f0966836501dd180bf8 |
| 1a220325 | stage-2 (Service Girls / Groklem) | b67d34bf3cb739ea308138ffc779dd2bc32704095913816d86bc69447d32b5fb |
| 182165ac | stage-2 (connectivitychecker) | f10c623e8f94ced3af4f58f7d9afe886f294e421e9081d4516218984344455ee |
| 49d82842 | base.apk (connectivitychecker, after Cyomivlkw + CRLX) | c48b0c984452b8beaec21572b2cf60716c66e4c14953bae64c6d35be91f37689 |
| 614bfc00 | stage-2 (BT banker) | 9c0bd2d25d1b08aa7a4dca6726989900dc5bb82008f31b2771ed628330295e7b |
| 0db59287 | stage-2 (BT banker) | ef256f0171889a5f5c29548a433b7c12006a47fb638dbf838029e524b8974d61 |
| 7a57b600 | stage-2 (BT banker, Latin-American) | 7ed5f77d292a30206fa807a9f2829ff0fe9a93fa0e449523e9d8398bc7a1eb64 |
| a5b0ddad, c8f132dc | stage-2 (AXIS, identical) | 2bdcacab545c6eb0f6c0a8e3cdf886b9ff81bec0a235099334478d61118c49b0 |

### Samples (full sha256)

| sha256 | package | lure | C2 / status |
| --- | --- | --- | --- |
| aac2e133ef9f3f3c6b39d4f469ed6f0e82dc2c4d9812182ef84f95611e2af94b | com.mtov.vnre.rtfx | Credit card moto service | Groklem/DEVIL: 103.211.56.91:8710, fliopmonsoon.shop |
| 4b5583d5adf3a593264844bbd912874dbd555e511cf88bfed57fefe795924327 | com.utqq.hfmb.zcgr | UCO Bank KYC Update | ben10-playremove.in |
| 864190aba4fb24c8e02e7c8b9fa5a5d72ec721537784775e9e9abaab5a596e82 | com.gjzu.waiu.vide | m-Parivahan | ben10-playremove.in |
| a80f6a88436b67a7ad0e7e99aac7cadc868cef7a9f09e5ae977e9aad9379898f | com.esgb.ayyv.wdiq | RTO e-Challan | ben10-playremove.in |
| 5a87d693fafd192d74da619231d08c65fdbdcbb7500e5f8902bd8c01c453fec8 | com.hvat.uzob.srsj | BILL UPDATE | ben10-playremove.in |
| 166fc5eb5363f4ab65fc153bc2accb8689cd557a4e3a81dc3411f920605bc725 | com.vzwk.rnru.dgmb | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| 182165acaaffaf7058704f8b277e3fc046cfc76bcdad97ded864a549dc89e5bd | com.bbkd.beor.vvim | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| 269665c718e95d505c8dc8963fa36436b20444a1a976baa8eb7379812df78910 | com.ihdl.umnr.cvnx | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| 80a1757de90ae7eff1db2c6e3b78ba58f87020e12e786c6b2d815c1cb151c442 | com.stkg.xvqv.crpr | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| 8947e5788eb4fa02d8b2e23cee1784105da2afb5716c65457d731800c93542f5 | com.xwbg.flvv.ylkj | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| a85bf8149c454fd680fbfd58ac9b37e337c6ed14a8f053c8507aa3312df03b73 | com.zirc.iyvr.prrv | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| a556ad420db451d42e8b7ed74defb214853f24c1a21097c2759a2852e5f0f8d9 | com.avyr.uvyz.xhks | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| 67b766c24210f67517fc5fc60cb8912cb7a90bb0266e7907d39d57673403b964 | com.zdwq.izhj.lhil | UCO Bank KYC Update | ben10-playremove.in (connectivitychecker REST) |
| 22b61a80303aebb052a197891e472a53a2ed581de230937bbbe48adc8d58c7f6 | com.eysa.xiyj.rkvx | UCO Bank / PM KISAN | ben10-playremove.in (connectivitychecker REST) |
| 3037a774d04b2dfd4ab6c5eb6f2860a70da31ea5fb160a8c8784dbf84cd2076f | com.bwqt.hufn.nhqd | UCO Bank / PM KISAN | ben10-playremove.in (connectivitychecker REST) |
| 3bb0e82af1f2842a8710880bcbcf00cf15c53a884861b583d1f8404a15a511b1 | com.rewb.lxyo.dacv | PM KISAN (farmer lure) | ben10-playremove.in (connectivitychecker REST) |
| 901fbae934dc609f5e3624c517958f1caaa0c68b373616be9061f5685fe04759 | com.qgjo.byef.lpsn | PM KISAN (farmer lure) | ben10-playremove.in (connectivitychecker REST) |
| bea7f8e959dc81d60c42726bc036b15d58ca61766905d4bcf9914053ba87f5a6 | com.fmtm.rqfj.lxlf | Jio Mart (skin) | gesck92jxsks RTDB (proj 1075533416123, playremove) |
| 52cbf2c85347697e3fce661db4ca5eaeab7355c43b8195590e01a4322372cff9 | com.pggb.ocet.lval | binance (crypto-OTP) | exam-schluco RTDB (proj 53053262618) |
| c3b0c1c3189733580472a8f09aa9b64f3ea2b2ce626d3c23f729162f1f9fb4e0 | com.rhuh.dtjz.fyuh | PM KISAN YOJNA | gudu-rain RTDB (proj 337686384168) |
| a132cdf2cf6683aaf6f07d8ff7070389b1bed99761314ef1bcafffea35616965 | com.xnkr.xvfx.livo | PM KISAN YOJNA | proj 337686384168 + bot 7712484168 |
| fa490c231cc819628f9fc85e6d54503ec10cead8120e853efe5108a7c3f08373 | com.goyj.rjrq.ksiw | PM KISAN YOJNA | proj 337686384168 + bot 7712484168 |
| 83b6e19bc5b8e1c7775cb50a69dc6c889a70a3c78ff9f28532f6eb914f335173 | com.cnzz.jmhz.pjbq | PM KISAN YOJNA | xjfihrjeoue RTDB (proj 337686384168) |
| aed1b29434c625cdfeab58fd5665efcbcb8b6b8353425cbae220d6b140623d00 | com.xvjy.xbyu.npmm | CUSTOMER SUPPORT | rajcourierservicelimited (proj 963352168634) |
| b242683445a1139dadfcba4627e1a996ac855e7eb2f5ad3b14593eac1d89658d | com.yisy.uvec.fhan | RTO Traffic Challan | adminnewpanel (proj 1043909511037) |
| 538e1e53dc966165e11b35fbfb43303fd6eb8610037b11ea1c36a96ac9cd025a | com.hrsj.uhfv.ulyu | Bigbasket | proj 129466069158 |
| 2945a6d056f78d97efa7ec308f77df59b077b3351e31fe844ab22469c7e7b5ab | com.rnyn.yppn.whar | Bigbasket | proj 129466069158 |
| 43798ab742092aefccd59740837b1a62ecd60dd61b0af37261dd09b9e58155b1 | com.xctm.uqyx.dvry | Bigbasket | proj 129466069158 |
| 313c5ead9afc88745f07625be0f1e709cae964e4234fe4d27f4c5a6e7bcbfa01 | com.wdqp.bvyz.jxmn | Bigbasket | proj 129466069158 |
| 5c63a294d48df4be875981f953ea5a015837c008133c47c63fcbc8cc55109511 | com.ucqd.rqgs.qeys | SEXY CHAT | ggag-7488f (proj 565031006576) |
| a5b0ddad6d02a2d58d94a3c722efd68ffe2f8cb11a31614681c7ee880922a665 | com.leam.pwkp.lqnq | AXIS Credit Card | babu-15 RTDB (proj 752918682869) |
| c8f132dc2d4c7f53f8cb5d66f58449c803fdea2a49269d0c62d8225659b4f4da | com.leam.pwkp.lqnq | AXIS Credit Card | babu-15 RTDB (proj 752918682869), same stage-2 as a5b0ddad |
| cfd31271e9d33fbff536f87f693ea219006ab8d0b8af5a63891a28bd436a479b | com.dflb.ddfq.fmze | Jio Mart - Shopping | gesck92jxsks RTDB (proj 1075533416123, playremove, root Mansoor/) |
| e2b69f988c9b09ef4d3982c172581d5df9ffd6df6b914483b155f56fe0e01700 | com.oglf.ykgk.ppuw | System Service | Telegram 8223300236 |
| 25c70f5e2c8664dcdef8b81619904ee45cfca570a5868a11a10440feaacb9606 | com.rpuz.mjnd.mvby | Flashlight | proxy.redx-hack.workers.dev + bot 8319429458 |
| 99233707bf9278d4b20cbd885fdc1e8b2bb5ea99740b36692b0be94abbb6f13c | com.aarv.qdvs.qiif | w8premiumyt | Telegram 8819640969 |
| 7a57b6006b667140c779b923764eac741b37161085fda7bcc41df308af66bee5 | com.xeuz.idri.tblg | CLARO 5G | 69.169.107.33, ws 195.160.221.203:8080 |
| 861768f259f6c1fa972fca9f26b7c1cfddcac872b2813009e975ca54e0272292 | com.ftes.pogi.rbqg | CNT 5G | 69.169.107.33, ws 195.160.221.203:8080 |
| 2e01716485808eee98956e2c8a4d6b5300a1be9b80fd6614e038a08eea16bff0 | com.gmmf.ijhc.oyxg | TIGO 5G | 69.169.107.33, ws 195.160.221.203:8080 |
| a5862d983e5cb90fdb82081b04cd255aa57864a1595f78f46acd8edd0b1b72c4 | com.jwsr.gxfn.gkqq | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| f1b4a6fc02f76cfa9c83b901258fe542fcc6071433a593845b8e63b4f89cbb91 | com.ecdc.evoi.xxpi | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| fc70cf1a3947db84b41d56191675cce9686d5e5fee633a50492b059859450951 | com.phta.uixl.ukbd | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| 57e2cd05079f2d756df5afc1dac1e025e071453cfce33510713b136e1618429b | com.wxuo.kgmi.gikw | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| 09b79dbfcb50bcb06415542744150709401e5d003711328b6b1a83b3dde16668 | com.xoac.ahbk.zqin | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| de3edf070b0fd54935c78c3b8a8ea79670e6c64609a8b4a4c86e52fdad15f415 | com.edbw.yhow.yqba | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| 3d0658e38c21da41bc1711725af7d701a62c2f303c46550da62c1cdaf0f34892 | com.ccvg.cfik.dlif | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| 6bee786a1b3038fcba3e33b8f4c492c2dfcedb8ed38b42ad07df47fa59e59136 | com.ylxy.rwmc.metg | SALUD | 69.169.107.33, ws 195.160.221.203:8080 |
| 737e2ed87a519e94287d3ba958c1599126addddd228c774100fc37184f6524e4 | com.smod.pmra.tlum | Lock | 160.191.14.167 (BT-v4.7.4, `Sid` inside `Sid`) |
| 614bfc008c7ca7c0a7664d0fbfdf66940ec229d9cdf8366b407950c4d2f2ac37 | com.ncuw.ltum.uvcf | Lock | 181.215.242.52 (BT-v4.6.1) |
| 97c2dae0e31eb55f7f6a1c4a798f4e94aef50ff307b0aff2b3438db738e33260 | com.tmpr.zzcu.mtxj | Lock | 160.191.14.167 (BT-v4.7.4) |
| 9f3efdeeb1279092035aaf84fa1344cc0613731a7374d5c0a96ba7ba6391662a | com.swil.wsdv.sbqb | Lock | 103.118.183.25, 139.84.133.62 (BT-v4.6) |
| a68703be4812314baa17460076ea0ba9afb68fff5f73a7a91e1b0b7173f24861 | com.dxvm.vgvg.ecue | Lock | 144.31.223.202 (BT-v4.6.1) |
| ec32d939ed8ae8069141fbf221750feec72dc61627538384e6e0d3813f4f5cba | com.jqre.kffr.bxed | Lock | 144.31.223.202 (BT-v4.6.1) |
| 0db59287a7607e72e9fac1668f2e7fed6e99a29026c66ba3e3854f88359876fb | com.gedn.niez.fjxu | Lock | 108.165.179.68 (BT-v4.5.5) |
| 1a220325c37d79c49216f91ea62be07c908af70fd4602b873a0d7b0dbe104aa1 | com.gnnd.zsqx.hfgr | Service Girls | Groklem: 45.154.96.23:9999 |
| 49d82842c568e8e9827c43de89c518e175229de05b1018525713de12dd95293c | com.dfjy.qwdd.qjgw | Bank of India Kyc | ben10-playremove.in (`Sid` > Cyomivlkw > CRLX vault > connectivitychecker) |

## 10\. Conclusion

The 56 samples share one signing certificate (`CN=SID FUD`), one decoy library name, one set of `Sid*` classes and one way of hiding the payload: an encrypted asset with a random name, picked out by its entropy, decrypted with Blowfish or AES using a key that sits in the loader, and loaded in memory. Getting from the APK to the stage-2 takes the key from section 3 and the recipe from section 2.

Under the packer, the samples split into five groups: 19 playremove samples (17 connectivitychecker stealers on `ben10-playremove.in` and 2 Firebase samples on `gesck92jxsks`), 18 BT banker samples that talk to seven panel hosts (plus the WebSocket server `195.160.221.203:8080` for the Latin-American ones), 14 Firebase SMS stealers across seven projects, 3 Telegram or Cloudflare Worker bots and 2 Groklem RAT samples. The packer says nothing about who runs a sample. That comes from the stage-2.
