---
title: 【看雪】AI 逆向实战：某本地生活 App mtgsig 签名与 DFP 指纹全链路还原
source: https://bbs.kanxue.com/thread-294002.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-24T21:04:15+08:00
trace_id: 8f522ad6-4c45-4988-83d4-856f24f0d594
content_hash: 3c942ab12eb287e8121763c7e0d2b8e6b5cac2c12849d7ca488c50f74e4e232a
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
notion_page_id: 44075244-d011-8198-b610-f869828b18aa
ioc:
  cves: []
  cwes: []
  hashes:
    - 04d18d47e6057b7bab822abd47859d054ed4ef3664a871bdf13e91f90c72a6cb
    - 061ffee2895a3f0a2fc95f63e34c14a3e428569c65b0c76d666a42564e2fee53
    - 4a3268447037444d5035596f34774731
    - 68980802f2801c9408c890e4a004ac82
    - 8884692bf96b35ec3cfea357d51816601dd89679bc9b65cf3aeefe73c2dc9865
    - b28abb58702b4dabdc3a23ea96333069
    - d37e339a9ec8713df249ccb6eb191bc17ca3f3a8e3096cb97c0691f2844a5257
  domains: []
  tools: []
  techniques: []
---

目标：某本地生活 App（v12.71.402，Android 15 / arm64-v8a）请求头中的 `mtgsig` v3.0，以及 `a7` 背后 DFP 指纹上报请求的完整生成链路。抓包难点在流量走 native TLS，签名核心又藏在经过控制流平坦化保护的 native 库中，混着白盒 AES、自定义 RC4 和三套等价块密码；上报体还隔着 RSA-1024 会话密钥封装和由 `a10` 选择的 CBC 变体。  
![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cdcbfa94acd8a6c7.webp)  
链路已还原为可离线重算的算法： `mtgsig` 12 个字段与真机抓包逐字节复现，DFP 请求的 `seg1` / `seg2` /169 字段 inner TLV 可在新会话密钥下重新生成，并用完整离线 `mtgsig` 向服务端拿到 HTTP 200、 `code:0` ，响应下发新的 XID、 `interval` 、 `serverTimestamp` 和 `b50Chunk` 。

## 产物与复现

-   DecryptHub 文章： [https://decrypthub.com/p/ai-app-mtgsig-dfp-3e842e](https://decrypthub.com/p/ai-app-mtgsig-dfp-3e842e)
-   分析所用 Skill（通用逆向分析方法论）： [https://decrypthub.com/resources/reverse-engineering-analysis](https://decrypthub.com/resources/reverse-engineering-analysis)
-   GitHub 案例仓库： [https://github.com/taisuii/reverse-engineering-cases/tree/main/android/meituan-mtgsig-dfp](https://github.com/taisuii/reverse-engineering-cases/tree/main/android/meituan-mtgsig-dfp)
-   工具： [https://github.com/decrypthub/AndroidDecryptHub](https://github.com/decrypthub/AndroidDecryptHub) （ADH，MIT，真机运行时取证明文抓包）

```bash
cd android/meituan-mtgsig-dfp
pip install pycryptodome
python test_request.py
```

```
HTTP 200 code 0 result_len 178
```

`test_request.py` 先用抓包样本向服务端换到一个 XID，再用本机模板生成新的 DFP body 和完整 `mtgsig` 发请求。

## 抓包：hook native TLS 明文边界

用 ADH 的 `capture_controls` 在目标进程 native TLS 明文边界挂 `native.SSL_write` / `native.SSL_read` GOT hook，再用 `http_exchanges` 按连接重组 HTTP/1.1 chunked 或 HTTP/2 帧。 `action=discover` 取 `runtimeToken` 和 revision 后 `apply` 两个 TLS hook，再分页拉 `http_exchanges mode=full` ：122 个去重交换中 25 个带 `mtgsig` ，43 次出现全部解析成功，另存 18 条原始样本。

## 入口调用链与 native 结构

Java 层只把请求描述对象通过 getter 交给 native，不参与密码学计算。签名库只导出 `JNI_OnLoad` （文件偏移 `0x40970` ），2,509,248 字节，`.text` 约 `0x40000..0x187df4` ，约 4574 个函数；具体入口如下。

```bash
业务请求（OkHttp/Retrofit）
  │
  ▼
CandyInterceptor ──► MTGuard.requestSignatureForBabelV4
  │                      │
  │                      ▼
  │            CommonCandyInterceptor.getRequestSignature
  │                      │
  │                      ▼
  │            IIVTQYOSF(Context, URI, body, ...)
  │              └─ IIVTQYOSF$1：getFinalUri/getHost/getPostContent/
  │                 getUserAgent/isPost/getContentType
  │                      │
  │                      ▼
  │            ShellBridge.main3(120, [IIVTQYOSF$1])   // Java → native
  │                      │
  │                      ▼
  │            签名 native 库 ShellBridge.main
  │              ├─ .PIC：AES-128-CBC → zlib → 688B 配置 JSON
  │              ├─ a5/a9：环境/指纹 JSON → deflate → 加密
  │              ├─ a2：HMAC-SHA1(key36,msg) → 白盒 AES → 混合
  │              ├─ a7：读取缓存 DFP XID（xid_id）
  │              └─ 汇总 a0..a10,x0
  │                      │
  ▼                      ▼
请求头 removeHeader+addHeader("mtgsig", headerMap)
```

`BaseReporter.postSyncRetrofit` 自身只带 `Content-Type` 和空 headers， `mtgsig` 是 `oknv` 包装链里的拦截器在最后重新加上的，所以只抓 Reporter 层看不到外发头。两条路径最终都经 `IIVTQYOSF` 和同一套签名入口，进入下图：

```go
BaseReporter.postSyncRetrofit
  │
  ▼
callFactory("oknv") → tunnel.b.get(authority+path)
  ├─ OkHttp3 路径 → Ok3CandyInterceptor → IIVTQYOSF
  └─ NVNetwork 路径 → NVCandyInterceptor → IIVTQYOSF
                         │
                         ▼
              ShellBridge.main3(120, CandyBaseMaterial)
                         │ 返回 header map：mtgsig, network_lib, M-TraceId...
                         ▼
              POST https://<redacted-host>/api/<dfp>
                         │
                         ▼
              200 {"code":0,"data":{"result":"1:...","interval":30,
                   "serverTimestamp":...,"b50Chunk":"<3×16hex>"}}
                         │
                         ▼
              缓存 xid_id / xid_expired_time / xid_report_interval
                         └─ 下一次请求签名的 a7 = "1:" + base64url(XID)
```

## 算法结构：a5、a2、a9、a10 与 a7

```bash
输入：请求方法/路径/query/body、时间、设备/进程状态、抓包快照
  │
  ├─ a5  环境 JSON J → deflate → custom_RC4(a1/a3/a4 派生 key) → base64 → a5
  │
  ├─ a9  指纹 JSON P → deflate → CRC32 取 S → key16 → CBC_PKCS7
  │      变体：AES-128-CBC / custom 0xB4 / custom 0xBC → a9 = S + base64(ct)
  │
  ├─ a2  规范请求串 + 字段 JSON → HMAC-SHA1(key36) → 白盒 AES → 16B 混合 → a2
  │
  ├─ a10 bionic srand(time(0)); n = rand()%254+1 → "6,<n>,1.1.1"
  │
  └─ a7  缓存 XID → "1:" + base64url(37B 固定头 + 95B XID 体)
  │
  ▼
输出：mtgsig = {a0,a1,a3,a4,a5,a6,a7,a8,a9,a10,x0,a2}
```

### a5：从错误猜测回到 custom RC4

一开始静态字符串里有 AES T 表、SHA-256 IV、CRC32 表，我先把 a5 当成标准加密组合去试，结果对不上。真正的入口在 native 的 deflate 路径：hook `deflate` 的 GOT 槽，把 `z_stream` 的输入和输出都截下来，才拿到 a5 的明文是一段环境 JSON，包含包名、版本、进程启动时间、传感器列表、调用计数 `b2` ，每次请求 `b24` 等字段还会变化。6 组同调用配对里， `zlib.decompress` 后的明文与 native 输入逐字节一致。

加密不是 AES，而是 custom RC4 包住 deflate；key 由 `a1/a3/a4` 拼接后和 `MASK` 异或派生：

```python
MASK = bytes.fromhex("b28abb58702b4dabdc3a23ea96333069")
T = (str(a1) + str(a3) + str(a4)).encode()
K[i] = T[i] ^ MASK[i % 16]

# 自定义 RC4 KSA：比标准实现多了 + i
j = 0
for i in range(256):
    j = (j + S[i] + K[i % len(K)] + i) & 0xff
    S[i], S[j] = S[j], S[i]
# PRGA 与标准 RC4 相同
```

这里踩的坑是 native zlib 的压缩流：最初看到长度和 Python `zlib.compress(..., 9)` 一致，就以为字节也相同；对比后发现 Python 默认写出的 zlib header 第二字节是 `0xda` ，而 native 写 `0x9c` 。把第二字节改成 `0x9c` 后，5/5 配对样本的 a5 和解压前 a9 压缩流逐字节一致。

### .PIC 配置层

签名库启动后先解一块 528 字节的 `.PIC` 数据，AES-128-CBC，key `68980802f2801c9408c890e4a004ac82` ，IV 是 ASCII `0102030405060708` 。密文 PKCS#7 padding 为 `0x0c` ，解出 516 字节 zlib 流，再解压得到 688 字节 JSON：里面有 `k0.k1..k6` 、 `a0/a6/a7` 各 48 字节、 `a9` 32 字节和包名等字段。关键线索是 `k0.k3="$MXMYBS@HelloPay"` ，其中 `k3[1:9]="MXMYBS@H"` 后面正好成了 a9 的 key 固定后缀； `k0.k1/k2` 之类的固定串也与 `a2` 白盒表里的派生材料对应。

### a2：把 HMAC 证据接到白盒 AES

`a2` 的起点曾被认为是随机种子生成器。真机 hook `+0x6ee20` 时看到它写入 20 字节 `SC` ，于是先按“随机数/PRNG”理解；继续在 `0x6ee20` 入口和返回处抓参，拿到 36 字节 key 和 1779 字节 message，再用 Python `hmac.new(key, msg, sha1).digest()` 算出的结果正好等于 `SC` 和抓包里的 20 字节缓冲。 `0x6ee20` 的语义到此从“种子生成”改成了 **HMAC-SHA1**。

key36 不是固定值：

```python
A2_HMAC_KEY_BASE = bytes.fromhex(
    "7b2b010d2071505514557b59604458530e04440e2227494354515e380c5a7e5e172e1810")
key36[i] = A2_HMAC_KEY_BASE[i] ^ (int(a10.split(",")[1]) & 0xff)
```

规范 message 也在真机上校准过一次。最初拿 query 的原始顺序去算 HMAC 总是差一位，换成 `/component/top` 真机请求、在 `0x6ee20` 直接 hook 到实际 message 后，发现 query 需要按 key 排序并保留原始 percent-encoding；并且 GET 请求即使输入了 body 也不拼进 message。最终格式为：

```
METHOD + " " + path + " " + sorted_query + (非 GET 的 body)
       + compact_json(fields_without_a2)
```

字段顺序固定为 `a0,a1,a3,a4,a5,a6,a7,a8,a9,a10,x0` ，最后再输出 `a2` 。5 组随机真实抓包样本、5 组 clean pair、hmac_probe 和 2 组直接 Frida 实时签名都逐字节复现。

`SC` 的后半段不直接进 `a2` ，真正参与混合的是 `SC[0:8]` 与 `T1[0:8]` ，其中 `T1 = AES-128-ECB(K2, SC[:16])` 。这个 AES 不是标准库调用，而是 `+0x149410` 的 masked T-table 白盒实现：9 轮 masked T-table 加最终 S-box，ShiftRows 在 `+0x149284` ，mask 辅助函数在 `+0x149374/+0x1493c4` ，表基址由 `+0x8ee90` 取到。把 0x88000 字节表 dump 出来后，按 `O=0xac00+r*0x4000+g*0x1000-0xc00+k*0x400` 还原每轮状态，再反 ShiftRows 掉回 10 轮标准 AES key schedule，得到

```
K2 = 4a3268447037444d5035596f34774731  (ASCII "J2hDp7DMP5Yo4wG1")
```

最终 16 字节 `a2` 的混合公式只用到 `SC[0:8]` 、 `T1[0:8]` 和 a5 明文里的 `b2` ：

```python
S[i] = (SC[i] + T1[i]) & 0xff
a2[0..7] = S[i] ^ bytes.fromhex("2a221bf067b269a6")[i]
a2[8+j] = bytes.fromhex("213ec112cf66beb2")[j] ^ XOR_i(S[i] & MASKS[j][i])
a2[8] ^= b2 & 0xff
a2[9] ^= b2 & 0xff
```

这套公式用 128 个单比特探针和 8 个随机组合覆盖 136/136，再用 5 组真机随机样本全部命中； `a2` 此前观察到的 6 个固定位，也是 `MASKS` 中 `0x7e/0xbd/0xdb` 掩码造成的，不是随机性缺失。

### a9 与 a10：CRC32、三套块密码和 bionic rand

`a9` 的明文是另一段指纹 JSON 的 deflate 流 `P` ，主进程里通常 664–676 字节。算法是：

```python
S = "%08x" % zlib.crc32(P)
key16 = bytes(a ^ b for a, b in zip(S.encode() + b"MXMYBS@H", MASK))
ct = CBC_PKCS7(P, key16, IV=b"0102030405060708")
a9 = S.encode() + base64.b64encode(ct)
```

之前把 `a9` 的“6 字节头 + 密文”当成独立二进制结构，后来发现 `base64.b64decode(a9)` 实际等于 `base64_decode(S)` 的 6 字节加后续密文；所谓 6 字节头只是 8 位 hex 的 Base64 解码结果。

运行时 CBC 实测有三套等价实现：标准 AES-128-CBC、自定义 128 位密码（固定 B0/B1 S 盒、key schedule `0x118b70` 、block `0x11959c` 、CBC `0x11a6b8` ，setup `0x118ac8` 用 `w4` 选择 `p1=0xB4/0xBC` 表种）。扫描 106 个保存的签名样本， `aes_cbc` 30 条、 `custom_b4` 26 条、 `custom_bc` 50 条，0 条失败；子进程里的 288 字符短 `a9` 也逐字节重编码回去了。运行时怎样在三者间选择还未逐条件确认，但任意样本都能解码并重编码。

`a10` 是 `"6,<n>,1.1.1"` ， `n = bionic rand() % 254 + 1` ，种子来自 `srand(time(0))` 。同一进程内多次签名 `n` 不变，跨进程变化。用抓到进程的启动时间和 bionic `rand/srand` 映射复算，live 两例 `a4=1797918206→n=57, seed=1797918198` 和 `a4=1797918522→n=238, seed=1797918513` 都命中。

### a7：服务端签发的缓存 XID

`a7` 长这样： `"1:" + base64url(132 字节)` 。132 字节不是随机密文，而是 `37B 固定 TLV 头 + 95B XID 体` ：

```
03 04                         # 2B 固定头
00 00 00 1b                   # BE32=27
06 "KMS" ... 03 08 01         # 27B 元数据（固定 16B 串 + 标志）
00 00 00 5f                   # BE32=95
<95B XID 体>
```

同进程调用 `MainBridge.main1(57, ["xid_id"])` 返回的缓存 XID 与 `MTGuard.requestSignatureForBabelV4` 输出的 `a7` 逐字节相等；本地 fallback `MainBridge.main1(48, [])` 返回的是 108 字符标准 Base64，格式不同。DEX 层里 `Xid.deserialization` 先走 `MainBridge.main1(57)` ，取不到才走 `SyncStoreManager.getXid → DfpSharedPref.getXid/CIPStorage` ，再没有才调 `buildLocalXid` 。

实测 `POST https://<redacted-host>/api/<dfp>` ：请求体 2673 字节， `Content-Type: application/octet-stream` 。外层是 `MTG\n + u32le(1) + u32le(payload_len) + u32le(CRC32)` ；payload 是自定义 TLV，字符串内容 nibble-swap，字段 `fingerPrintData` （2604 字符 = `base64(128B)` + `base64(1824B)` ）、 `encryptVersion="3"` 、 `src="0"` 。服务端返回 200 JSON，字段长度和写入关系如下：

| 响应字段 | 观测  | 用途  |
| --- | --- | --- |
| `data.result` | 178 字符 `1:`+132B | 新 XID，与 `xid_id` 同构 |
| `interval` | 30  | 对应本地 `xid_report_interval=30` |
| `serverTimestamp` | 毫秒时间戳 | 响应时间 |
| `b50Chunk` | 3 段 16-hex 用 `-` 连接 | 用途尚未确认 |

本地 `xid_expired_time` 约等于写入时 `now + interval*60*1000` ； `xid_id` 被下一次签名的 `a7` 原样引用。把响应 JSON 写进 `xid_id` 的精确 native 函数没有单独 hook 到，但响应 `result` 、DEX 读取链和签名中的 `a7` 三处格式和取值已对上。

## DFP 指纹：从 4003 到 code:0

### 先解释为什么旧重放全是 4003

拿到 2673 字节旧请求后，原样重放、加上离线生成的新鲜 `mtgsig` （分别用快照 XID 和响应 XID 作 `a7` ）、改 `encryptVersion=0/1/2/4` ，甚至换 `MainBridge.main1(44)` 的 1536 字节密文重切 `fingerPrintData` ，服务端都回 `{"code":4003,"msg":"fingerprint data decrypt error"}` 。当时误以为 `mtgsig` 缺字段或 DFP 与服务端会话状态绑定；这些猜测都不对。

根因要到 2026-12-24 才拆开： `fingerPrintData` 是两段串起来的，第一段是 RSA 封装的会话密钥，第二段是由 `mtgsig.a10` 决定变体的 CBC 密文；旧请求来自另一个会话，用旧 body 改 `a10` 会立刻让变体不匹配，而只换 `encryptVersion` 或 `a7` 又改不了密文本身。

### 抓一次完整的新上报

完整 DFP 上报有约 30 分钟冷却，而且进程里缓存着未过期的 `xid_expired_time` 、以及 CIP 里的 `xid_id` 、 `dfp_last_update_time` 、 `dfp_last_report_v2` 。开始抓包时每次启动 App 都没有发出完整请求，后来在进程启动后通过 `MainBridge.main1(58, ["xid_expired_time", String(Date.now()-1000)])` 把过期时间置成过去，并删掉 CIP 中的四个状态键，约 18 秒后拿到完整请求； `GET_REPORT_FLAG` 当时返回 26。这次样本的请求体是 6641 字节， `seg1` 128 字节、 `seg2` 4800 字节， `seg2` 使用 `custom_b4` ，会话密钥是 16 字节随机值（hook 取得后用于复算，不写入样本）。

### seg1：被 libcrypto hook 漏掉的 RSA

`seg1` 128 字节是 RSA-1024 密文。随机 16 字节会话密钥 `K` ，先 XOR 固定掩码：

```python
MASK = bytes.fromhex("b28abb58702b4dabdc3a23ea96333069")
base = bytes(k ^ m for k, m in zip(K, MASK))
seg1 = pow(int.from_bytes(base, "big"), 65537, RSA_N).to_bytes(128, "big")
```

`RSA_N` ：

```
d37e339a9ec8713df249ccb6eb191bc17ca3f3a8e3096cb97c0691f2844a5257
8884692bf96b35ec3cfea357d51816601dd89679bc9b65cf3aeefe73c2dc9865
061ffee2895a3f0a2fc95f63e34c14a3e428569c65b0c76d666a42564e2fee53
04d18d47e6057b7bab822abd47859d054ed4ef3664a871bdf13e91f90c72a6cb
```

一开始在 `libcrypto` /系统 RSA 符号上挂 hook，命中次数是 0。想了很久才意识到，这个 App 的 RSA 走的是签名库内嵌的 MIRACL 实现： `libmtguard+0x14dfc4` 是 `powmod` ，调用点在 `0x71750` ，外层包装 `0x7167c/0x71888/0x8bce4` ，16 字节输入在 `0x8bce4` 前生成。把 hook 改到 `0x71750` 并在返回时取结果，五个不同样本的 `seg1` 全部由 `pow(base, 65537, RSA_N)` 精确复现，同时反推出每次的 `K` 。

### seg2 与 inner：变体选择器藏在 a10 里

`seg2` 的明文是一个 169 字段的 inner TLV，外层同样用 `MTG\n` 头： `u32le(1) + u32le(len) + u32le(CRC32)` ，字段名从 `m20` 到 `m327` 。解码/重编码器已经写好，能把 inner 解成字段表再逐字节写回；观察到的动态差异字段包括 `m29/m43/m55/m60/m117/m131/m150/m217/m315/m320/m324` 。 `m150` 是当前毫秒时间戳， `m315` 比 `m150` 早约 937ms； `m324` 是 34 字符 ASCII hex，形式为 `16B.hex() + "00"` ——起初往这个位置塞 16 字节原始二进制，服务端直接 4003，改成合法 34 字符 hex 才被接受。

对 `inner` 先做 zlib（native 压缩流），再走 CBC + PKCS#7，key 就是 `K` ，IV 是 ASCII `0102030405060708` 。真正的坑是 CBC 变体不是固定选 AES：它由请求头 `mtgsig.a10` 的中间数字 `n % 3` 决定，而且在同一请求里必须和 body 一致：

| `a10` 中间数 `n % 3` | `seg2` 块密码 | 服务端结果（对应变体） |
| --- | --- | --- |
| 2   | 标准 AES-128-CBC | `code:0` |
| 1   | 自定义 128-bit 密码 `p1=0xB4` | `code:0` |
| 0   | 自定义 128-bit 密码 `p1=0xBC` | `code:0` |

这套映射不是猜的：固定 body 为三种候选密文，分别配 `a10="6,n,1.1.1"` （ `n=2..7` ）去请求 `/api/<dfp>` ，每个 `n` 只有一种变体返回 `code:0` ，另外两种都是 4003。此前“AES 路径不行”的误判，其实是因为当时用的 `a10` 中间数 `n=136` ， `136%3=1` 对应 `custom_b4` ，拿 AES 密文配 `custom_b4` 头当然被拒。

这里还有一个精确度边界： `inner` 的 zlib 压缩流并不保证和 native 压缩器逐字节相同，Python 的合法流解压后 inner 一致，服务端也接收；但 a5/a9 那两个指纹 JSON 的压缩流在补上 `78 9c` header 修正后能逐字节一致，两处不能混为一谈。

### 闭环验证

`dfp_offline.py` 把上面的步骤封装成 `seg1_for_key` 、 `seg2_encrypt` 、 `build_body` ； `test_request.py` 发请求用的就是这组函数。

闭环验证时，用新随机 `K` 、当前时间对应的 `a10` （一次运行是 `6,164,1.1.1` ， `164%3=2` 走标准 AES-CBC）、刷新 `m150/m315/m324` 后的 inner，以及 `offline_sign.sign_offline` 生成的完整离线 `mtgsig` （ `a4` 当前秒， `a7` 用 bootstrap 取回的有效服务器 XID）向 `/api/<dfp>` 发请求，拿到 `HTTP 200 {"code":0,...}` ，服务端返回新的 `result` XID、 `interval=30` 、新的 `serverTimestamp` 和 `b50Chunk` 。早先只带 `{a0,a1,a3,a10,x0}` 的最小头也返回过 `code:0` ，那只是该端点的一次行为观测，没有拿它推导“其他字段不校验”；闭环验收用的是完整 `mtgsig` 和本机真实模板。

至此 `fingerPrintData` 的本地生成链路完整通了：

```bash
inner：169 个 TLV 字段（m20..m327），来自本机模板并按真机字段格式刷新
  │  MTG envelope：MTG\n + u32le(1) + u32le(len) + u32le(CRC32) + payload
  ▼
zlib deflate(P)
  ├─ seg2：CBC_PKCS7(variant, K, IV="0102030405060708", P)
  │          variant = f(a10.n % 3)（取值见上表）
  └─ seg1：base = K XOR MASK；RSA_1024(base, e=65537, N) → 128B
  ▼
fingerPrintData = base64(seg1) + base64(seg2)
  ▼
外层 TLV：fingerPrintData / encryptVersion="3" / src="0"
  ▼
POST /api/<dfp> → 200 code:0
  → result（新 XID）/ interval=30 / serverTimestamp / b50Chunk
  → 写回 xid_id 等状态 → 下一次 a7
```

## VMP 静态反虚拟化与动态验证代价

签名库大量函数入口是控制流平坦化形态：函数开头 `bl 0x41d0c` ，分派器读调用点后面的内嵌 u32 offset 表跳入 handler，handler 结尾把下一个 state 放回 `x0/w0` 再跳回分派点；另一类 `+0x168000` 是 VM 外部调用桥，从伪栈读寄存器参数并以 `blr x9` 调 `memcpy/malloc/自定义函数` ，返回后按 `w4` 类型码写回。静态反虚拟化脚本用 capstone + pyelftools 扫描 `bl 0x41d0c` 、解析内嵌表、对 handler 做常量传播和分支恢复，得到 415 个分派点/函数、4658 个状态、4227 个有转移状态、9738 条转移、0 个 unresolved 状态，另有 40 条指针表二次间接跳转的分支目标落在 `b <dispatch_site>` 且静态无法确定 `x0` 。

过程中有一个静态解析的坑：最初 `resolve_switch_targets` 对 `ldrsw+add+br` 跳转表按 256 项无界扫描，会越过当前表读到相邻下一张跳转表，例如 `0x1f0d38` 实际 45 项，紧邻 `0x1f0dec` 的另一张表；按相邻已知表基址截断后，转移边数从 10529 降到 9738，未知分支从 106 降到 40。a9 encrypt `0x148d48` 单独解析为 8 状态、11 转移、0 unresolved。这还不是完整 VM 指令语义级的反编译，密码学公式仍是由动态 hook、白盒表 dump 和状态级 CFG 互相交叉验证得出的。

动态侧也付出过代价：Frida 挂在 `libmtguard` 的桥和多个 helper 上做组合 hook 时，进程会崩溃或被系统冻结；减少到单点轻量 hook、避免 `malloc` / `std::string` 这类热函数后稳定下来。ADH 设备操作账本到 1024 条会报 `LEDGER_FULL` ，要先备份并归档 `/data/adb/adh/device-rpc/operations.json` 再重启 daemon 重连；ADH Host 停止时仍可用直接 Frida 作为签名 oracle，但主进程和 `:PinProcess` 子进程的 `a9` 格式不同，验收要取主进程。

本文仅展示研究逆向分析学习过程，如有侵权请邮件联系 [decrypthubsupport@gmail.com](mailto:decrypthubsupport@gmail.com) 删除
