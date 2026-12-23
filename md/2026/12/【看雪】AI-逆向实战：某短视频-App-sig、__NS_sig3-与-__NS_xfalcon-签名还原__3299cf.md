---
title: 【看雪】AI 逆向实战：某短视频 App sig、__NS_sig3 与 __NS_xfalcon 签名还原
source: https://bbs.kanxue.com/thread-293995.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-23T22:12:38+08:00
trace_id: 3f0038b4-6f75-4a77-afb6-b6dd24dec49c
content_hash: 6dfe6d4d0a12d07278e1305c387e1d1c457c31a25e8877b29a4b1c8a25d80b41
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43f75244-d011-8133-9487-ef0a59797b12
ioc:
  cves: []
  cwes: []
  hashes:
    - 22eb4780e3d2bb812cd359eaac729710
    - aadd850e33d48b08c72e88c93c309e0e
  domains: []
  tools: []
  techniques: []
---

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bcf389fd17955a62.webp)  
目标：某短视频 App（v14.11.30.51813）主 API `/rest/...` 接口的三个请求签名参数 `sig` 、 `__NS_sig3` 与 `__NS_xfalcon` 。 `sig` 的明文规则在 Java 层可读，但盐藏在 `libcore.so` 的解密逻辑里； `__NS_sig3` 进入安全 SDK 的 native 库，函数被控制流平坦化混淆，同一输入每次输出都不同； `__NS_xfalcon` 则在一个 LLVM bitcode KVM 中执行，前缀由固定 ChaCha20 生成、摘要使用自定义 IV 的 BLAKE2s。

三个参数都已还原为纯 Python 离线算法：离线样本 `sig` 12/12、 `__NS_sig3` 20/20、 `__NS_xfalcon` 22/22 全部通过；用抓到的真实请求从 PC 重放时，离线生成的 `__NS_sig3` 与 `__NS_xfalcon` 返回 `{"result":1,...}` ，篡改或删除 `sig3` 、 `sig` 均返回 `{"result":50,"error_msg":"签名验证失败"}` 。

## 产物与复现

-   DecryptHub 文章： [https://decrypthub.com/p/ai-app-sig-ns-sig3-2ede00](https://decrypthub.com/p/ai-app-sig-ns-sig3-2ede00) （AI 逆向实战：某短视频 App sig、\__NS_sig3 与 \__NS_xfalcon 签名还原）
-   分析所用 Skill（通用逆向分析方法论，可用它复现同类分析）： [https://decrypthub.com/resources/reverse-engineering-analysis](https://decrypthub.com/resources/reverse-engineering-analysis)
-   GitHub 案例目录： [https://github.com/taisuii/reverse-engineering-cases/tree/main/android/shortvideo-sign-sig3](https://github.com/taisuii/reverse-engineering-cases/tree/main/android/shortvideo-sign-sig3)
-   工具： [https://github.com/decrypthub/AndroidDecryptHub](https://github.com/decrypthub/AndroidDecryptHub) （ADH，MIT，真机 Java hook 与事件捕获）、 [https://github.com/NationalSecurityAgency/ghidra](https://github.com/NationalSecurityAgency/ghidra) （Apache-2.0，反编译 native 库）、 [https://github.com/unicorn-engine/unicorn](https://github.com/unicorn-engine/unicorn) （GPL-2.0，ARM64 仿真核对）

```bash
cd android/shortvideo-sign-sig3
python sig_offline.py --selftest      # 仓库精简公开集 3/3 OK
python sig3_offline.py --selftest     # 20/20 OK
python xfalcon_offline.py --selftest  # 22/22 OK
python verify_live.py --live          # 离线核对抓包请求 + 7 组线上重放对照
python verify_xfalcon_live.py --live  # 全离线 sig/sig3/xfalcon 重放
```

```bash
android/shortvideo-sign-sig3/
  sig_offline.py        # sig 离线计算
  sig3_offline.py       # __NS_sig3 纯离线计算（内嵌压缩表数据）
  xfalcon_offline.py    # __NS_xfalcon 纯离线计算
  verify_live.py        # 抓包校验与线上重放脚本
  verify_xfalcon_live.py# 全离线签名重放脚本
  tools/emu_native.py   # Unicorn 仿真核对脚本（需自备安全库 so）
  samples/              # 脱敏样本与抓包请求
```

## App 里的签名结构

App 未加固（APK 194 MB，32 个 dex），类名做了混淆。分析时按通用逆向分析 Skill 的要求，先用 **App 内调用流程** 看清数据流向，再用 **算法结构** 拆清每步输入输出；下面每个流程都用代码块展开，正文只补流程里没展开的代码、细节和验证结论。

先看一条真实请求 `POST /rest/n/feed/photo/info` 发出时 URL query 里的三个签名项：

```toml
sig          = aadd850e33d48b08c72e88c93c309e0e
__NS_sig3    = 01106543aaa8cb1fc7494a4b540f67b23f797b3854585640
__NS_xfalcon = HUDR_sFnX...==$TE_bfa03d5f...0ff4
```

```
Request（OkHttp：query + form）
  │
  ▼
DynamicParamsInterceptor.intercept
  │
  ▼
pan.s.a(Request, tokenSalt) → ada.k
  │
  ▼
ada.k.a(Request, tokenSalt)
  └─ nbn.h.a 按 body 类型选管线：
     form→nbn.b · json→nbn.c · octet-stream→nbn.i
     multipart→nbn.e · 其它→nbn.a
  │
  ▼
nbn.g.f(Request, tokenSalt)
  ├─ sig（32 hex）
  │    nbn.a.c → CPU.getClock(ctx, plaintext, SDK)
  │    libcore.so：MD5(plaintext + 盐)
  ├─ __NStokensig（仅登录态）
  │    nbn.g.g(sig, tokenSalt) → SHA256(sig + tokenSalt)
  ├─ __NS_sig3（48 hex）
  │    nbn.g.d(sig, path) → nca.p.c(path + sig)
  │    → KSecurity.atlasSign → JNI 0x28b2
  │    → 安全库 native 库（libk***.so）
  └─ __NS_xfalcon（259 字符）
       nbn.b.e(Request)（form）→ nca.p.b(path, path + plaintext)
       → xgs.export.b.a(...) → libk***.so KVM
  │
  ▼
addQueryParameter 写入 URL query（POST 也一样）
  /rest/n/feed/photo/info?...&sig=<32hex>&__NS_xfalcon=<...>&__NS_sig3=<48hex>

主链路之外：
  WeaponSigInterceptor → kaw / kas 请求头
  DFP SDK → MXSec.atlasSign("ztdfp", ...)
```

`tokenSalt` 是登录态盐（未登录时为空）；上面的请求签名流程中， `__NS_xfalcon` 的管线入口按 body 类型分别落在 `nbn.b.e` / `nbn.c.e` / `nbn.i.e` / `nbn.e.e` / `nbn.a.e` ，本次 form 请求走 `nbn.b.e` 。除了流程里列出的四个参数，实验开关打开时 `ada.k.a` 还可能追加 `__NS_sig4_input` ，本次测试未出现。

## sig：明文规则与离线代码

明文在 Java 层拼接、盐在 `libcore.so` 里解密出来，完整流程如下。

```
URL query 参数 + form body 参数
  │
  ▼
过滤 key 以 __NS 开头的参数（以及 sig 本身，重签时）
  │
  ▼
按 Java String.compareTo 排序（区分大小写）
  │
  ▼
每项拼 key=value，直接首尾相接（无 &）
  │
  ▼
plaintext（真实请求例：1883 字符）
  │
  ├─► MD5(plaintext + "382700b563f4") = sig（32 hex）
  │        盐来自 libcore.so：
  │        rodata 0x3570 16B 密文
  │        → 0x142c 8 轮分组解密
  │        → base+0x6088 → "382700b563f4"
  │
  ▼
CPU.getClock(Context, byte[], int)（native）
  0x245c MD5_Init / 0x2480 Update / 0x2840 Final
  Context 仅在 0x1778 做包名校验，不参与哈希
```

对应的离线实现：

```python
import hashlib

SALT = "382700b563f4"

def calc_sig(query_params, form_params=()):
    items = [
        (k, v) for k, v in list(query_params) + list(form_params)
        if k != "sig" and not k.startswith("__NS")
    ]
    items.sort(key=lambda kv: kv[0])
    plaintext = "".join(f"{k}={v}" for k, v in items)
    return hashlib.md5((plaintext + SALT).encode("utf-8")).hexdigest()
```

hook `CPU.getClock` 采到的 12 条真机样本（明文长度 530–3238 字符）全部与这段代码逐字一致。

## \__NS_sig3：先解码 blob

Java 侧 hook 确认 `nca.p.c(String)` 与 `KSecurity.atlasSign(String)` 入参、返回值逐字节相同。 `nca.p.c` 里还维护了一张 18 条路径的跳过表（如 `/rest/system/startup` 、 `/rest/n/system/abtest/config` 、 `/rest/system/keyconfig` 、 `/rest/n/system/realtime/startup` 、直播心跳、配置下发等接口），命中这些路径时不生成 `sig3` / `sig4` ；返回值长度只接受 42 或 48，本版本走 48。

直接把 `atlasSign` 当黑盒，用同一输入连续调用三次得到三个不同值；按下面的 24 字节 blob 布局解掩码后，问题一下子收敛了——只有客户端状态量在变，需要逆向的核心只剩 `hash` 字段。

```python
__NS_sig3（48 hex）= hex(24 字节 blob)

偏移   长度  字段       说明
0-1    2    "AQ"       magic
2-3    2    version    u16 = 0x0027
4-7    4    seed       u32 进程级（srand 首值）
8-11   4    counter    u32 进程内 0x28b2 调用计数
12-15  4    hash       u32 = CRC32(hash2(hash1(input)))
16-19  4    time       u32 Unix 秒（gettimeofday）
20     1    flags      0x00
21     1    0x0d       常量
22     1    0x00       常量
23     1    checksum   1 字节

1) checksum = (-sum(blob[0:23])) & 0xff
2) for i in 0..22: blob[i] ^= checksum ^ i   # byte23 不变
3) sig3 = hex(blob) → 48 位小写 hex

同一输入连续调用：只有 seed / counter / time 在变，hash 只随输入变
  seed=0x397c789e counter=178 time=1797853539 hash=0xbd793824
  seed=0x397c789e counter=179 time=1797853548 hash=0xbd793824
  seed=0x397c789e counter=180 time=1797853551 hash=0xbd793824
```

## 进 native：命令 0x28b2

从 `KSecurity.atlasSign` 往里走，经 bridge 与 middleware 调到 `JNICLibrary.doCommandNative(10418, Object[])` ，进入安全库 `libk***.so` （完整调用链和各函数职责如下）。

```bash
KSecurity.atlasSign(String input)      # input = encodedPath + sig
  │
  ▼
JNICLibrary.doCommandNative(10418, args)   # 命令 0x28b2
  args = [String[]{input}, "d7b7d042-...-d97ff2429c17", -1,
          false, App, null, false]
  args[6]=false → 48 hex 模式；args[1] 是固定 UUID
  │
  ▼
libk***.so
  FUN_00142328 (doCommandNative 分发器，case 0x28b2)
    → FUN_0010a740 (case 0x28b2 入口)
      → FUN_0011e538 (组装前置 48 字节)
          ├─ hash1: FUN_0011e0e8 → FUN_00122dd0 → FUN_001218d0
          │         HMAC 风格 SHA-256（前缀块 b5 / b6）
          ├─ hash2: FUN_0011e298 → FUN_00126320
          │         → FUN_00125280 / FUN_00125c8c
          │         PKCS#7 补齐 → 9 轮置换+查表 → S 盒
          ├─ CRC-32: FUN_00111ffc
          │         poly 0x04c11db7，init/xorout 0xffffffff
          └─ hex 编码: FUN_0013e0f4 → sig3（48 hex）

恒等分支：FUN_00111b14 → FUN_001122f0（args[6]=false 时原样返回 48B）
状态输入：
  JNI_OnLoad(FUN_0014704c): srand(time(NULL)); rand()+1 → seed
  DAT_00172954: counter++（重启归零）
  gettimeofday: time = tv_sec
blob（24B）：
  AQ(2) | version 0x27(2) | seed(4) | counter(4) | hash(4) |
  time(4) | flags 00(1) | 0d(1) | 00(1) | checksum(1)
  checksum = (-sum(blob[0:23])) & 0xff
  blob[i] ^= checksum ^ i（i<23）→ hex(blob)
```

静态分析时遇到两个典型障碍：

-   **控制流平坦化 + 不透明谓词**：关键函数被压平成大状态机，不透明谓词依赖 `DAT_00172c40/44` （运行时均为 0），直接读反编译伪代码很容易绕晕。
-   **调用约定与外部依赖**： `FUN_0011e538` 返回 `std::string` 走 ARM64 `x8` sret（ `x8=输出, x0=flag 对象, x1=flag 字节, x2=0x28b2, x3=字符串, x4=长度` ）。用 Unicorn 仿真时只需 stub 掉 `gettimeofday` 和 `ios_base::init` ，就能直接验证中间层： `FUN_001218d0` （ `hash1` ）和 `FUN_00126320` （ `hash2` ）的输出与 Python 还原结果逐字节一致。

## hash1 与 hash2：离线算法实现

两层哈希与静态表的结构如下。

```sql
hash1：带前缀块的 SHA-256
  x（input 字节）
    → b5（64B）|| x       固定前缀块 b5；总长度 = 512 + 8·|x| bit
    → SHA-256 压缩（标准 IV / K）
    → inner（32B digest）
    → b6（64B）|| inner   固定前缀块 b6；总长度 = 768 bit
    → SHA-256 压缩（标准 IV / K）
    → 32B digest → hash2

hash2：PKCS#7 补齐 + 9 轮查表块变换
  32B（hash1 输出）
    → PKCS#7 补齐（补 16 个 0x10 → 48B，3 个 16B 块独立变换）
    → 每块 9 轮 + 1 次末置换：
       b = b[PERM] → 4 字（大端）各由 4 张 T 表异或
       → 再 PERM → 16 个 S 盒
    → 48B 拼接 → CRC-32 → hash u32（标准 CRC-32，小端写入 blob[12:16]）

常量与表（进程内存 dump，跨重启一致）：
  PERM = [0,5,10,15,4,9,14,3,8,13,2,7,12,1,6,11]
  new[i] = old[PERM[i]]
  T[r*0x4000 + (4j+k)*0x400 + b[4j+k]*4]（u32 小端）
  4 字异或后大端写回 out[4j:4j+4]
  T 表 9×16×256×u32 = 0x24000B；S 表 0xa000B
  b[i] = S[0x9000 + i*0x100 + b[i]]
  合计 188544B，内嵌在 sig3_offline.py
```

核心还原代码如下（省略表加载与标准 SHA-256 压缩函数）：

```python
_PERM = [0, 5, 10, 15, 4, 9, 14, 3, 8, 13, 2, 7, 12, 1, 6, 11]

def hash1(data: bytes) -> bytes:
    _, _, b5, b6 = _tables()
    inner = _sha256_with_prefix(b5, data)   # total_bits = (64 + len(data)) * 8
    return _sha256_with_prefix(b6, inner)   # total_bits = 768

def _cipher_block(block: bytes) -> bytes:
    T, S, _, _ = _tables()
    b = bytearray(block)
    for r in range(9):
        b = bytearray(b[_PERM[i]] for i in range(16))
        out = bytearray(16)
        for j in range(4):
            w = 0
            for k in range(4):
                idx = r * 0x4000 + (4 * j + k) * 0x400 + b[4 * j + k] * 4
                w ^= struct.unpack("<I", T[idx:idx + 4])[0]
            out[4 * j:4 * j + 4] = struct.pack(">I", w)
        b = out
    b = bytearray(b[_PERM[i]] for i in range(16))
    for i in range(16):
        b[i] = S[0x9000 + i * 0x100 + b[i]]
    return bytes(b)

def hash2(digest: bytes) -> bytes:
    padlen = 16 - (len(digest) & 15)
    data = digest + bytes([padlen]) * padlen
    return b"".join(_cipher_block(data[o:o + 16]) for o in range(0, len(data), 16))

def calc_hash(inp) -> int:
    if isinstance(inp, str):
        inp = inp.encode("utf-8")
    return zlib.crc32(hash2(hash1(inp))) & 0xffffffff

def build_sig3(inp, seed=None, counter=1, time_sec=None, version=0x27, flags=0x00) -> str:
    if seed is None:
        seed = seed_from_process_start(int(time.time()))
    if time_sec is None:
        time_sec = int(time.time())
    blob = bytearray(24)
    blob[0:2]   = b"AQ"
    blob[2:4]   = struct.pack("<H", version)
    blob[4:8]   = struct.pack("<I", seed & 0xffffffff)
    blob[8:12]  = struct.pack("<I", counter & 0xffffffff)
    blob[12:16] = struct.pack("<I", calc_hash(inp))
    blob[16:20] = struct.pack("<I", time_sec & 0xffffffff)
    blob[20:23] = bytes([flags, 0x0d, 0x00])
    cs = (-sum(blob[:23])) & 0xff
    blob[23] = cs
    for i in range(23):
        blob[i] ^= cs ^ i
    return blob.hex()
```

`sig3_offline.py --selftest` 跑过 20 条真机样本（含 6 条短输入 oracle、2 条探针、2 条真实请求的 `path + sig` 、8 条同输入连续调用、以及重启后新进程的 1 条样本），20/20 全部通过。

## 真机抓包与线上重放

抓包采样与 8 组重放对照结果如下（另附裸请求作判读基准）。

```sql
请求采集（OkHttp）
  RealInterceptorChain.proceed(Request)
    → 最终 URL：55 个 query 参数（1273 字符）
    → 带 sig / __NS_sig3 / __NS_xfalcon 等参数
  FormBody.<init>(List, List)
    → 完整 26 个字段（body 1213 字节）
    → Builder.add 只到 17 个；其余 9 个构造时直接传入
  POST /rest/n/feed/photo/info
    query + form 还原明文 1883 字符
    MD5(明文 + "382700b563f4") = aadd850e...（与 URL sig 一致）
    calc_hash(path + sig) = 0xfd294218（与抓到的 sig3 hash 一致）
  OkHttp 响应走 QUIC，TLS 层抓不到 → 从 OkHttp 内部取最终 URL 与完整表单
  sig3 blob 解出：version 0x27 · seed 0x588dedee · counter 143 · time 1797859439

PC 重放（urllib POST，Content-Type: application/x-www-form-urlencoded）
  裸请求（不带签名）                           → result=40 被拦
  原始抓包请求                                 → HTTP 200 result=1
  离线 sig3：seed=0x12345678, ctr=1, time=now  → HTTP 200 result=1
  离线 sig3：默认 seed（glibc rand）+ ctr=1 + time=now → HTTP 200 result=1
  离线 sig3 + 离线 __NS_xfalcon（全离线）       → HTTP 200 result=1
  篡改 sig3 末位                               → result=50 签名验证失败
  篡改 blob 内 hash（校验和重算合法）           → result=50 签名验证失败
  篡改 sig                                     → result=50 签名验证失败
  删除 __NS_sig3                               → result=50 签名验证失败

离线 __NS_xfalcon 与抓包值逐字节一致；该接口服务端不校验此字段
```

重放前先确认响应语义：裸请求返回 `{"result":40,"error_msg":"服务器繁忙，请稍后再试。"}` 表示被拦； `result:1` 返回正常业务数据（ `commentPhotoInfo` / `dynamicIconV2` / `commentTopBar` 等）； `result:50` 明确报「签名验证失败」。

关键结论就一条：把 `__NS_sig3` 里的 `hash` 改成错值（即便重新算了合法 checksum）会被拒，而换成离线算出的 `sig3` 并任填 `seed` / `counter` / `time` 都能拿到 `result:1` ，说明服务端确实校验 `hash` 且不校验客户端状态量。

## \__NS_xfalcon：KVM 里的签名

`__NS_xfalcon` 与 `sig` 共用同一份 plaintext，但进入 native 的字节串是 `path + plaintext` （本例 1906 字节）。form 请求从 `nbn.b.e(Request)` 进入：先把 query/form 参数过滤掉 `sig` 与 `__NS*` ，按 key 排序拼成 `key=value` ，再把 `path` 前缀拼上去，交给 `nca.p.b` ；后者通过 `xgs.export.b.a(...)` 把 input 送入 `libk***.so` 。这条链路和 `__NS_sig3` 的 `path + sig` 不同，不能混用。App 内调用流程如下。

```lua
POST /rest/n/feed/photo/info（OkHttp Request）
  query 55 项 + form 26 项；最终 URL 含 sig / __NS_sig3 / __NS_xfalcon
  │
  ▼
nbn.b.e(Request)（form 管线）
  入参：Request
  plaintext = 过滤 sig / __NS*，按 key 排序后拼接 key=value（1883 字符）
  xfalcon 输入 = path + plaintext = 23 + 1883 = 1906 字节
  │
  ▼
nca.p.b(path, path + plaintext) → xgs.export.b.a(...)
  xgs.export.b.a(appkey, "K***", uuid, input, 2096, seqId)
  → JNI 调用；input 长度 1906B，flag=2096
  → 返回字符串即 __NS_xfalcon
  │
  ▼
libk***.so: GNative.b → FUN_001270a4 → FUN_00126698
  取进程内 ctx（0x7190496800）：VM 上下文、arena 基址、符号表 22 项
  把 input 指针与长度压入 VM arena，进入 KVM kste_call
  │
  ▼
KVM kste_call（libk***.so 内的 LLVM bitcode VM）
  ① VM 调 chacha_encrypt：
     固定 key / nonce / 118B 明文 → 固定 165B 前缀（base64）
  ② VM 调 native BLAKE2s 压缩 helper（自定义 IV）→ 摘要 S
  ③ VM 内字节运算：S[:16] → D → 44B 模板 P → checksum K
     → $TE_ 后 90 hex
  │
  ▼
输出：__NS_xfalcon（259 字符）
  HUDR_sFnX...==$TE_<90 hex>
  165 字符固定前缀 + 4 字符标记 + 90 hex（45 字节）
  由 DynamicParamsInterceptor 写入 URL query（POST 也放 query）

对照：__NS_sig3 走另一条链路
  输入是 path + sig（32 hex），不是 path + plaintext；两条链路不要混淆
```

native 入口 `GNative.b → FUN_001270a4 → FUN_00126698` 取得进程内 ctx（0x7190496800）后，把 input 压入 arena 并调用 KVM `kste_call` 。VM 先执行 `chacha_encrypt` 生成固定前缀，再调用库内 native BLAKE2s helper 计算摘要，剩余字节运算在 VM 内完成。这里确实有 VMP，但不是把整段 Java 翻译成 opcode 的常见方案： `libk***.so` 执行的是 LLVM bitcode 风格的 KVM，只有 `chacha_*` 等函数通过 VM 分发，摘要压缩落在库内 native 代码里。我们用 Unicorn 按真机内存快照跑 ARM64 仿真，在 `snprintf("%08x")` 、 `snprintf("%02x")` 、arena 读写和 VM 寄存器更新处下钩子；由于 VM 指针带 `0xb400...` top-byte tag，跟踪时必须同时看 tagged / untagged 两套地址，才能对上写入顺序。

算法结构如下：先拼 165 字符固定前缀，再按 4 字节对齐、64 字（256B）分块做 XOR 折叠，进入自定义 IV 的 BLAKE2s 压缩；摘要 8 个字格式化成 64 个 ASCII hex 字符后，前 16 个字符异或固定 mask 得到 D，把 D 的前 4 字节嵌入 44 字节模板 P，最后用 `K = (-sum(P)) & 0xff` 对 P 逐字节异或、末尾追加 K，hex 后接在 `$TE_` 后面。

```python
输入 input = path + plaintext
  例：真实请求 /rest/n/feed/photo/info + 1883 字符 plaintext = 1906 字节
  │
  ▼
拼接固定前缀：B = input + PREFIX
  PREFIX = HUDR_sFnX...==（165 个 ASCII 字符，libk***.so 内 ChaCha20 固定输出）
  │
  ▼
按小端 u32 补齐到 4 字节倍数 → 按 256B 分块 XOR 折叠
  nwords = ceil(len(B)/4)（例 2071 B → 518 字）
  每 64 字一块，块内按 16 字循环异或
  完整块：t0 = 64,128,...、last=0；最后一块：t0 = nwords、last=1
  │
  ▼
BLAKE2s 压缩函数（自定义 IV）
  IV = [a92157f6, a9a24ff4, 9138d3fd, 2a2193f3,
        2adef3f4, 9876ef16, 9abed34f, 9103de12]
  h = IV; h[0] ^= 0x01010020; v = h || IV; v[12] ^= t0
  last 时 v[14] ^= 0xffffffff
  10 轮标准 BLAKE2s sigma / G 轮函数
  → h[i] = h[i] ^ v[i] ^ v[i+8]
  │
  ▼
8 个 32-bit 字 → 摘要串 S（64 个 ASCII hex 字符）
  S = "".join(f"{w:08x}" for w in h)；例：7ec68d79...
  │
  ├─► D[0..15] = ASCII(S[:16]) XOR MASK
  │     MASK = 22eb4780e3d2bb812cd359eaac729710
  │     取 S 前 16 个 ASCII 字符逐字节异或
  │
  └─► 44 字节模板 P
        HEAD(26B) = 4b54c9ab...df98acba
        + D[0:4]
        + TAIL(14B) = 1eae2859...3efb
        │
        ▼
K = (-sum(P[0..43])) & 0xff
  对 44 字节模板逐字节求和后取负（mod 256）；例 K = 0xee
  │
  ▼
45 字节 tail = [P[i] ^ K for i in 0..43] + [K]
  前 44 字节逐字节异或 K，末字节追加 K；转成 90 个小写 hex 字符
  │
  ▼
输出 = PREFIX + "$TE_" + tail.hex()（259 字符）
  例：HUDR_sFnX...==$TE_bfa03d5f...0ff4（与真机抓包逐字节一致）
```

核心代码（完整常量与实现见 `xfalcon_offline.py` ）：

```python
IV = [0xa92157f6, 0xa9a24ff4, 0x9138d3fd, 0x2a2193f3,
      0x2adef3f4, 0x9876ef16, 0x9abed34f, 0x9103de12]
MASK = bytes.fromhex("22eb4780e3d2bb812cd359eaac729710")
P_HEAD = bytes.fromhex("4b54c9abab77585a3a250077585a3a25000107020037df98acba")
P_TAIL = bytes.fromhex("1eae285989015a563eda7b563efb")

def phase1(data: bytes) -> str:
    b = data + PREFIX
    nw = (len(b) + 3) // 4
    words = unpack_le_u32(b.ljust(nw * 4, b"\0"))
    h = IV[:]
    h[0] ^= 0x01010020
    full = (nw - 1) // 64
    for i in range(full):
        h = blake2s_compress(h, xor_fold(words[i * 64:(i + 1) * 64]), 64 * (i + 1), False)
    h = blake2s_compress(h, xor_fold(words[full * 64:]), nw, True)
    return "".join(f"{w:08x}" for w in h)

def xfalcon(data: bytes) -> str:
    s = phase1(data).encode()
    d = bytes(s[i] ^ MASK[i] for i in range(16))
    p = P_HEAD + d[:4] + P_TAIL
    k = (-sum(p)) & 0xff
    tail = bytes(x ^ k for x in p) + bytes([k])
    return (PREFIX + b"$TE_" + tail.hex().encode()).decode()
```

离线输出与 live 请求的抓包值逐字节一致：`...$TE_bfa03d5f...0ff4` ； `xfalcon_offline.py --selftest` 覆盖了 22 条真机样本（含空串、非 ASCII、跨多块长输入）。它与 `__NS_sig3` 不同的一点是：该接口服务端并不校验 `__NS_xfalcon` （篡改或删除仍能拿到 `result:1` ），所以线上重放只能证明请求链路通，不能证明服务端核验；真正可靠的是离线结果与真机 oracle 完全一致。

## 同链路的其他签名参数

-   **`__NStokensig`**： `nbn.g.g` → `ada.k$d.d(sig, tokenSalt)` ， `sha256Hex(sig + tokenSalt)` ； `tokenSalt` 取自 `QCurrentUser.ME.getTokenClientSalt()` ，未登录为空时不添加。
-   **`kaw` / `kas` 请求头**： `WeaponSigInterceptor.intercept` （classes4）仅对白名单路径生效， `kaw = WeaponHI.g(...)` ， `kas = WeaponHI.a(path + sig3 + kaw, "")` 。
-   **设备指纹表单 `sign`**： `c.b.b` （classes23）把表单参数按 key 排序、跳过空值，将所有 value 直接拼接后调用 `MXSec.getWrapper().atlasSign("ztdfp", "7e46b28a-8c93-4940-8238-4c60e64e3c81", 0, 拼接串)` 。

后两处仅来自反编译，hook 未命中，未做运行时验证。

## 验证与边界

-   **版本依赖**： `sig` 的盐、 `__NS_sig3` 的 188544 字节表数据和 `__NS_xfalcon` 的前缀/自定义 IV/mask/模板常量均对应 v14.11.30.51813，换版本需从新进程内存重新 dump 或核对并重跑 selftest； `tools/emu_native.py` 需自备从设备或 APK 提取的安全库 so。
-   **边界**： `__NStokensig` 、 `WeaponSigInterceptor` 、DFP `sign` 仅来自反编译，未做运行时验证； `__NS_xfalcon` 已用 22 条真机 oracle 与真实抓包验证，但该接口服务端不校验此字段。

本文仅展示研究逆向分析学习过程，如有侵权请邮件联系decrypthubsupport@gmail.com删除
