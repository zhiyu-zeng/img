---
title: 【看雪】AI 逆向分析实战：某购物 App 请求jdgs参数还原
source: https://bbs.kanxue.com/thread-293975.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-21T23:21:54+08:00
trace_id: 09aafcef-f9bf-4e1a-9c37-182a9ec219d7
content_hash: 31c24e433478ca5c0adc8efa5bcb3ed96903546914751b8be508ce1aa92cbab2
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·iOS安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-81c5-8a19-f112b2f7f414
ioc:
  cves: []
  cwes: []
  hashes:
    - 044834f674b0b1f7e06865565517a4d1e32159dfc84170caff4b37fdbdb9373f
    - 66a1b84b39803955c3f8769e516ee0c984a472779cfe48ff39f51644a810aa7b
    - 6cf34597f42814f421288440104342a17035d425
    - 8e85be58c1c372ac29fe7bfa80d8ddcbd04a4032c7b51c1c026d67c55b1ab23f
    - af69ec96e20ce070277989d813e2e312088dde675c6d9c00b1bd6128f4087064
    - b380a0276b24a832fc178af0f19761065ff84d41f8529c351501c09121a12de0
    - c0206185306d380c0157ad2dee96f392
    - ec736ff071ad02ca690c1dce61228159
    - f89652bcc3c97e2695a005e15567e69c2429a029041bb8fcfffb8f82581f9467
  domains: []
  tools: []
  techniques: []
---

目标：某购物 App（bundle ID 已打码）16.2.50（build 171288）的 `jdgs` 请求头。签名核心藏在自建 VM（VMP 风格）里：类名和 selector 被随机化，b5/b6 是多段哈希嵌套，b4 是 RC4 + zlib 的环境密文，签名 bodyData 也不是最终 HTTP body。

用 iOS 动态分析工具 [IOSDecryptHub](https://github.com/decrypthub/IOSDecryptHub) （IDH）在真机上 hook 取中间量，已还原纯 Python 离线算法：15 组真机样本全链路逐字节一致，并在登录流程的 `wsgw_bypass` 上实测到 b5 校验。设备标识、Cookie、token 已打码。

## 产物

-   DecryptHub 文章： [AI 逆向分析实战：某购物 App 请求签名还原](https://decrypthub.com/p/app-jdgs-545150)
-   分析所用 Skill： [通用逆向分析方法论](https://decrypthub.com/resources/reverse-engineering-analysis)
-   GitHub 案例目录： [taisuii/reverse-engineering-cases/ios/jd-jdgs](https://github.com/taisuii/reverse-engineering-cases/tree/main/ios/jd-jdgs) （ `jdgs_repro_jd.py` + `samples/` 下 15 组脱敏样本）
-   工具： [IOSDecryptHub](https://github.com/decrypthub/IOSDecryptHub) （MIT）、 [idh-cli](https://github.com/decrypthub/idh-cli) （MIT）

```bash
cd ios/jd-jdgs
python -I jdgs_repro_jd.py
# Public oracle samples b5 verified: 15
# Synthetic b4/b6 roundtrip verified: True
```

## 抓包里的 jdgs

我是在看这个 App 的网络请求时注意到 `jdgs` 的。它塞在请求头里，值是一段 JSON 字符串，展开是 `b1, b2, b3, b4, b5, b7, b6` 七个字段：

| 字段  | 值或形态 | 我当时能猜到的 |
| --- | --- | --- |
| `b1` | `3e70a034-5048-40a7-96a7-29d8a1edfb06` | AppKey |
| `b2` | `3.0.69_1` | SDK 版本 |
| `b3` | `3.0` | 协议版本 |
| `b4` | 长 base64，每次请求都变 | 设备环境密文 |
| `b5` | 64 位 hex | 请求签名 |
| `b6` | 64 位 hex | 整包校验 |
| `b7` | 13 位数字 | 毫秒时间戳 |

`b5` 和 `b6` 的长度、以及 `b6` 里多半会绑定 `b7` ，都指向哈希签名； `b4` 每次变，不像固定标识，更像带随机因素的加密块。要拆开它们，先得找到生成 `jdgs` 的入口。

这次用的工具是 IOSDecryptHub（IDH）：越狱手机上跑它的 Agent，本地用 Python 调设备接口，在运行中的进程里查类、调方法、下 hook、导出事件。文中 `call(...)` 就是发给 IDH 的操作封装，具体安装和 API 清单看它的 GitHub 即可。

动手前先连上进程。请求 `http://<device-endpoint>/health` ，拿到当前注入的 `bundleId` 和 `processGeneration` （设备端给这次 App 进程实例的编号，App 重启就会变）；再用 `list_loaded_images` 找主二进制，记下 `load_address` 。后面所有地址都写成相对主镜像的偏移（RVA），运行时地址等于 `load_address + rva` ，这样进程重启、ASLR 换基址也不影响。

IDH 有个参数名分裂的小毛病： `objc_call` 、 `hook_inline` 、 `hook_method` 要同时给 `process_generation` 和 `processGeneration` ； `query_events` 、 `get_event` 、 `find_objc_methods` 只认驼峰，多传下划线会报 `unknown argument` 。我在外面包了一层自动补/删的 `call` ：

```python
from idh.device_api import DeviceClient, DeviceError
from idh.models import AppEndpoint

client = DeviceClient(AppEndpoint.from_url("<device-endpoint>"),
                      verify_contract=False, rpc_timeout=60)
G = "<当前 processGeneration>"
NO_PG = set()

def call(op, args=None, proc=True):
    a = dict(args or {})
    if proc:
        a.setdefault("bundleId", "<bundle-id>")
        a.setdefault("processGeneration", G)
        if op not in NO_PG:
            a.setdefault("process_generation", G)
    try:
        return client.call(op, a)
    except DeviceError as e:
        if proc and "process_generation" in str(e.message) and "unknown argument" in str(e.message):
            NO_PG.add(op)
            a.pop("process_generation", None)
            return client.call(op, a)
        raise
```

## 找到负责签名的类

同族 Guard SDK 的签名类一般以 `JDGS_` 开头，后面跟一个随机词。我先试了已知的 `JDGS_pentane` ，在当前 App 里取 `sharedInstance` 取不到——说明这个版本换了类名后缀。既然记不住名字，就不猜了，用 `find_objc_methods` 按前缀和 selector 搜：

```python
call("find_objc_methods", {"class_query": "JDG", "limit": 100})
call("find_objc_methods", {"selector": "signWithUrlString", "limit": 100})
```

结果里只有一个类带着像签名入口的 selector：

```
-[JDGS_epipodialia signWithUrlString:contentType:method:bodyData:uppercaseBD:]
```

`JDGS_epipodialia` 就是负责签名的类，是个单例；名字里的 `epipodialia` 是混淆随机词，没有业务含义。真正有用的是那个 selector： `signWithUrlString:contentType:method:bodyData:uppercaseBD:`，五个参数依次是 URL、contentType、method、bodyData、uppercaseBD。后面调它、hook 它，都得靠“这个随机类名 + 这个 selector”。

同一批结果里还有几个同前缀的 Bridge / Module 类。我重新用 `class_query:"JDGS"` 把 `JDGS_epipodialia` 的方法全拉出来，按 selector 里的 `sign` / `shared` / `sha` / `crypt` / `time` 筛了一遍，拿到了后面要用的方法地址：

| 方法  | 所在类 | RVA |
| --- | --- | --- |
| `signWithUrlString:contentType:method:bodyData:uppercaseBD:` | `JDGS_epipodialia` 实例 | `0x15447c` |
| `_sWUS__paulianist:contentType:method:bodyData:uppercaseBD:` | `JDGS_epipodialia` 实例 | `0x9ab4e0` |
| `_doSha256:` | `JDGS_epipodialia` 实例 | `0x3e7d2c` |
| `_bSPWUC__featherier:contentType:method:body:` | `JDGS_epipodialia` 实例 | `0x9abde8` |
| `maHWP__onosmodium:errCode:` | `JDGB_concertina` 类 | `0x9aa044` |
| `current_time_millis` | `JDGB_concertina` 类 | `0x1d7b30` |
| `commonCryptData:` / `commonCryptData2:` / `createLSignWithParams:ts:` | `JDGB_concertina` 类 | `0x1e8c9c` / `0x1f3328` / `0x4bcc9c` |

这些地址是 `find_objc_methods` 返回的 IMP 地址减去 `load_address` 得来的。表里的 `JDGB_concertina` 是签名桥类： `JDGS_epipodialia` 整理完参数后，会把计算交给它。

与其一头扎进 VM，先试试能不能直接让这个签名方法替我干活。我把它变成 oracle：传入任意 URL 和 body，拿回完整 `jdgs` ：

```python
h = call("objc_call", {
    "class": "JDGS_epipodialia", "class_method": True,
    "selector": "sharedInstance", "retain": True, "retain_ttl_sec": 300,
})["handle_id"]

r = call("objc_call", {
    "handle": h,
    "selector": "signWithUrlString:contentType:method:bodyData:uppercaseBD:",
    "args": [
        "https://api.example.com/api?functionId=probe_jd_08",
        "application/json", "POST",
        {"type": "data", "hex": "e6"}, False,   # 1 字节 NSData：0xE6
    ],
})
# r["result"] 是 NSDictionary 描述，取其中 jdgs 字符串再 json.loads：
# inner = r["result"].split('jdgs = "', 1)[1].rsplit('";', 1)[0]
# jdgs = json.loads(json.loads('"' + inner + '"'))
```

同一输入、同一进程内连签几次，规律很明显： `b1/b2/b3` 固定， `b5` 对同一输入完全不变， `b4/b6/b7` 每次调用都在变。也就是说 `b5` 只由 URL、method、query、body、contentType、uppercase 决定，而 `b4` 和 `b6` 还掺了时间或随机量。问题可以拆成三块：b5 的规范串与哈希链、b6 的输入 JSON、b4 的环境加密。

我又用 `objc_dump_ivars` 看了这个单例的成员变量： `_appkey` 就是 `b1` ， `_eid` 是 116 字符设备标识， `_lid` 是 36 字符 UUID、每进程不同， `_umidT` 47 字符，还有约 80KB 的 `_pwdTable` 和一张 `_logo` PNG。表里没有 `b5` / `b6` 的结果，也没有后面 b4 明文里的 `e6` ，这两个缺口先记着。

## 往 VM 里看：为什么停在 0x2005d8

下一步是弄清楚签名方法内部的调用关系。ObjC 调用走 selector 动态派发，光看 `bl` 不知道目标是谁；我一边反汇编 `signWithUrlString:...`，读 `adrp/ldr` 指向的 selref 解析 selector，一边在可疑方法上装 `hook_method` ，用一次 oracle 触发，看实际调用顺序。两条路对上了同一条链：

```
signWithUrlString:  (rva 0x15447c)
  → _sWUS__paulianist:contentType:method:bodyData:uppercaseBD:  (0x9ab4e0)
  → _doSha256:  (0x3e7d2c)
  → _bSPWUC__featherier:contentType:method:body:  (0x9abde8)
  → +[JDGB_concertina maHWP__onosmodium:errCode:]  (0x9aa044)
      → 0x3e882c → 0x3e88dc（VM 上下文）→ 解释器 0x1f4918
          → native 调用出口 0x2005d8
```

`maHWP__onosmodium:errCode:` 是 VM 的总入口。反汇编它能看到先建 VM 上下文，再进解释器 `0x1f4918` ；继续往解释器里跟，分支和字节码量都大得吓人。我没继续啃字节码，而是注意到一件事：VM 里所有“调原生 helper”的动作都经过同一个出口 `0x2005d8` 。在这里装 `hook_inline` ，就能看到每次签名调了哪些原生函数、寄存器里带了什么：

```python
call("hook_inline", {
    "rva": "0x2005d8", "label": "vminvoke_full",
    "capture_multi": "x0:32,x2:32", "max_hits": 5000,
})
```

一次签名打出了 426 条调用事件、40 个不同的 `x1` 目标地址。 `x1` 是目标函数指针，减去 `load_address` 就得到 RVA：

```python
from collections import Counter
cnt = Counter(
    int(e["payload"]["rawRegisters"]["x1"], 16) - load_address
    for e in events
)
```

按调用次数和出现位置排序，再对高频目标逐个 `disassemble_function` ，很快认出几组关键 helper：

-   第 239、243、247 次调用落在 `0x3ea2e0` 、 `0x3eb448` 、 `0x3ebda0` ；第 407、411、415 次又重复一遍同一组地址。看参数形态：一个吃 `(data, len, out16)` ，一个吃 `(key36, msg16, out32)` 且内部是 HMAC-SHA256，一个吃 `(buf, len, &outLen)` 用 `%02x` 输出十六进制。这明显就是 b5 和 b6 各自的三段计算。
-   第 85、86 次是 RC4 的 KSA / PRGA。
-   第 58、88 次是 base64 helper，几个辅助地址是随机数/杂项。
-   还有些零散目标里有 libz 的 `compressBound` / `compress` 。

几个 helper 的关键参数位置：

| 函数  | RVA | 参数  |
| --- | --- | --- |
| MD5 wrapper | `0x3ea2e0` | `(x0=data, x1=len, x2=out16)` |
| `mix3` （HMAC-SHA256） | `0x3eb448` | `(x0/x1=key36, x2/x3=msg16, x4/x5=out32)` |
| `hexenc` | `0x3ebda0` | `(x0=buf, x1=len, x2=outLenPtr)` ， `%02x` 输出 |
| RC4 KSA | `0x1e9fd0` （VM thunk `0x1e9f38` ） | `(state, key20, 20)` |
| RC4 PRGA | `0x1ea294` （VM thunk `0x1ea100` ） | `(state, in, out, len)` |

反汇编里认出这些参数的几段：

```python
; MD5 wrapper 0x3ea2e0：x2 是 16B 输出
mov x19, x2
mov x20, x1          ; len
mov x21, x0          ; data
...
ldr x8, [x23, x8, lsl #3]
blr x8               ; init / update / final

; mix3 0x3eb448：标准 HMAC 参数顺序
mov x19, x5          ; outLen (32)
mov x20, x4          ; outPtr
mov x21, x3          ; msgLen (16)
mov x22, x2          ; msgPtr
mov x2, x1           ; keyLen (36)
mov x1, x0           ; keyPtr

; hexenc 0x3ebda0
lsl x25, x20, #1     ; 输出长度 2*len
ldrb w26, [x21], #1
mov x0, x23          ; "%02x"
bl #0x102b37e4c

; RC4 PRGA 0x1ea294
ldrb w8, [x21, #0x100]   ; i
ldrb w9, [x21, #0x101]   ; j
...
strb w8, [x19, x22]      ; out[i] = in[i] ^ S[S[i]+S[j]]
```

既然参数形态清楚了，就在这些真实函数入口上抓内存。 `capture_memory` 的 `ptr_arg` / `len_arg` 告诉你哪个寄存器是缓冲、哪个是长度； `mix3` 有多个指针参数，用 `capture_multi` 一次抓六个寄存器附近的内存：

```python
call("hook_inline", {
    "rva": "0x3ea2e0", "label": "md5wrap",
    "capture_memory": {"ptr_arg": 0, "len_arg": 1, "max_bytes": 2048},
    "max_hits": 500,
})
call("hook_inline", {
    "rva": "0x3eb448", "label": "mix3",
    "capture_multi": "x0:48,x1:48,x2:48,x3:48,x4:48,x5:48",
    "max_hits": 500,
})
call("hook_inline", {
    "rva": "0x3ebda0", "label": "hexenc",
    "capture_memory": {"ptr_arg": 0, "len_arg": 1, "max_bytes": 64},
    "max_hits": 500,
})
```

这一段踩的坑比代码本身多。开始图省事在对 import 桩做 inline hook，结果 `objc_call` 直接把 App 打崩（ `TARGET_TERMINATED` ），后来只 hook App 自己的真实函数入口。 `hook_method` 不接受 `label` 参数，传了报 `unknown argument` ； `capture_return:true` 又要求 `post_abi:"fixed-nonvariadic"` 。426 条事件用 `get_event` 一条条取要几分钟，换成 `export_events` 按 `category:"other"` 批量导出才顺畅。 `capture_memory` 的 `max_bytes` 也要提前给够，MD5 输入按 2048 抓，否则长串会被截断。

一次签名的 hook 事件按固定顺序落下： `md5wrap → mix3 → hexenc → md5wrap → mix3 → hexenc` 。按 6 条一组切开，正好是 b5 和 b6 的完整中间量。事件里的内存不是平铺字符串，要按 `payload.rawRegisters` 和 `payload.memory` 取：

```python
def reg(e, k):
    return int(e["payload"]["rawRegisters"][k], 16)

def mem(e, r):
    m = next(x for x in e["payload"]["memory"] if x.get("register") == r)
    return bytes.fromhex(m["hex"])
```

## b5 不是一步哈希

先挑结构最简单的 `probe_jd_08` 走一遍：URL `https://api.example.com/api?functionId=probe_jd_08` ，body 1 字节 `0xE6` ，POST， `application/json` 。把三组 hook 的中间量摊开：

-   `md5wrap` 输入 96 字节： `POST /api functionId=probe_jd_080a3aaee7ccfb1a64f6d7bcd46657c27cb1f4569ae9e7c03445bd6c6fd013109b` （query 和 sha256 之间没有任何分隔符）
-   本地算 `MD5(canon)` = `ec736ff071ad02ca690c1dce61228159`
-   `mix3` 实际收到的 msg16 = `c0206185306d380c0157ad2dee96f392`
-   拿捕获的 `msg16` 算 HMAC-SHA256 得到 `b380a0276b24a832fc178af0f19761065ff84d41f8529c351501c09121a12de0`
-   `hexenc` 实际收到的 32 字节 = `044834f674b0b1f7e06865565517a4d1e32159dfc84170caff4b37fdbdb9373f`

第一眼就对不上： `mix3` 收到的 16 字节不是 `MD5(canon)` 。我猜中间插了一层逐字节映射，用多组 oracle 签名的数据来反解：以每组样本的 MD5 为输入、 `mix3` 的 msg16 为输出，按字节位置枚举 `k` ，让 `kb` 对所有样本一致：

```python
for i in range(16):
    sols = []
    for k in range(256):
        kb = dst[0][i] ^ ((src[0][i] + k) & 0xFF)
        if all((((src[j][i] + k) & 0xFF) ^ kb) == dst[j][i] for j in range(len(src))):
            sols.append((k, kb))
```

16 组样本下每个字节恰好剩两个解，且总是相差 `(0x80, 0x80)` ：

```
((x + k) & 0xff) ^ kb  ==  ((x + (k ^ 0x80)) & 0xff) ^ (kb ^ 0x80)
```

加 128 只翻转最高位，这两个写法其实是同一个字节函数。解出来的映射和同族 Guard VM 3.0 的 `K0` 逐字节等价（ `K0 = K0a‖K0b` ），于是这层映射就是：

```
F2(x)[i] = ((x[i] + K0[i]) & 0xFF) ^ K0[16+i]
```

第二处对不上也一样： `hexenc` 收到的不是 HMAC 原值。用“捕获的 msg16 加捕获的 KEY36 算出的 HMAC”当输入、 `hexenc` 输入当输出，同样枚举，得到另一组 32 字节映射 `T` 。KEY36 不是猜的——它就在 `mix3` 入口的 `x0/x1` 上，hook 直接读出了 36 字节。于是 b5 的完整链路是：

```
b5 = hex( T( HMAC_SHA256( KEY36, F2( MD5(canon) ) ) ) )
```

常量和核心实现：

```python
APPKEY      = "3e70a034-5048-40a7-96a7-29d8a1edfb06"
SDK_VERSION = "3.0.69_1"
PROTO       = "3.0"
KEY36 = bytes.fromhex("1d500704510400701e7601037e6f0700510f1d7f7056051d067d517b5774232757541e04")
K0 = bytes.fromhex("f89652bcc3c97e2695a005e15567e69c2429a029041bb8fcfffb8f82581f9467")
K1 = bytes.fromhex("af69ec96e20ce070277989d813e2e312088dde675c6d9c00b1bd6128f4087064")
K2 = bytes.fromhex("66a1b84b39803955c3f8769e516ee0c984a472779cfe48ff39f51644a810aa7b")
C20 = bytes.fromhex("6cf34597f42814f421288440104342a17035d425")

def _mix(x, a, b):
    return bytes(((x[i] + a[i]) & 0xFF) ^ b[i] for i in range(len(x)))

def F2(x): return _mix(x, K0[:16], K0[16:])
def T(x):  return _mix(x, K1, K2)

def compute_b5(url, body, ctype="application/json", method="POST", upper=False):
    canon = canonical_string(url, body, ctype, method, upper).encode()
    msg = F2(hashlib.md5(canon).digest())
    return T(hmac.new(KEY36, msg, hashlib.sha256).digest()).hex()
```

b6 的输入来自第二次 `md5wrap` ：不是最终 `jdgs` 字符串，而是去掉 `b6` 的 `P` ：

```json
{"b1":"<appkey>","b2":"3.0.69_1","b3":"3.0","b4":"<b4>","b5":"<b5>","b7":"<b7>"}
```

这里写错顺序就会全盘对不上： `P` 必须无空格、字段顺序固定；最终 `jdgs` 的字段序是 `b1,b2,b3,b4,b5,b7,b6` ， `b7` 在 `b6` 前。b6 和 b5 共用 KEY36、F2、T。

## 空 body 带来的意外

普通 JSON 请求用“方法 + path + query + sha256(body)”能对上 b5，我就以为规范串就这么简单。直到换了一个空 body 的探针，b5 怎么算都不对。为了不靠猜，我用 oracle 造了 15 组输入：8 组常规（JSON、form、不同 path、query 排序、编码、uppercase、content-type），7 组边界（POST/GET/DELETE 空 body、GET 带 body、form 空 body、无 query、HEAD）。

逐组对照真实 `canon` ，才发现空 body 根本不是普通分支的退化，而是完全不追加 sha256；form 也不是把摘要拼在 query 后面：

```html
body 非空 + contentType 小写以 application/x-www-form-urlencoded 开头：
  "<METHOD> <PATH> <sha256hex>=&<canonical_query>"   # query 为空时为 "<METHOD> <PATH> <sha>="
body 非空 + 其它 contentType：
  "<METHOD> <PATH> <canonical_query><sha256hex>"
body 为空：
  "<METHOD> <PATH> <canonical_query>"                 # 无 sha256，无 "=&"；query 空时末尾一个空格
```

`uppercaseBD=true` 只把 sha256 hex 转大写；method 始终转大写；host/port 根本不进规范串。

query 的规范化也踩了细节：按 `&` 切段，空段丢掉；每段按 `=` 只取前两部分，多余的 `=` 丢弃；key/value 先 form-url-decode（ `+` →空格， `%XX` 解码），再按保留 `A-Za-z0-9-._` 的规则重新编码，空格变 `+` ，其余 `%XX` 大写；最后把完整的 `key=value` 按字节序排序，用 `&` 连接。无等号的 `flag` 会变成 `flag=` ，重复 key 按完整串排序。

几个抓包核对过的例子：

| 输入  | 抓到的 canon |
| --- | --- |
| `POST /api?functionId=probe_jd_08` ，body `e6` ，json | `POST /api functionId=probe_jd_080a3aaee7ccfb1a64f6d7bcd46657c27cb1f4569ae9e7c03445bd6c6fd013109b` |
| `POST /api?functionId=probe_empty1` ，body 空 | `POST /api functionId=probe_empty1` （无 sha） |
| `POST /api` ，body 空 | `POST /api` （末尾空格） |
| `POST /api?z=hello+world&a=%2f&functionId=probe_jd_10` ，body `a=1&b=2` ，form | `POST /api 8e85be58c1c372ac29fe7bfa80d8ddcbd04a4032c7b51c1c026d67c55b1ab23f=&a=%2F&functionId=probe_jd_10&z=hello+world` |
| `post /api?functionId=probe_jd_12&x=a%26b` ，body `{}` ，json，uppercase=true | `POST /api functionId=probe_jd_12&x=a%26b44136FA355B3678A1146AD16F7E8649E94FB4FC21FE77E8310C060F61CAAFF8A` |

到这一步，15 组样本的 b5 全部对上，仓库里的 `jdgs_repro_jd.py` 也把它们做成了自测。

## b4：另一条支线

b5 跑通后，还剩下 b4。b4 不走 hexenc，而是另一条链：base64 / RC4 / zlib。我在 RC4 KSA `0x1e9fd0` 上装 hook，入口 `(x0=state, x1=key, x2=20)` ，抓 20 字节 key：

```python
call("hook_inline", {
    "rva": "0x1e9fd0", "label": "rc4key",
    "capture_memory": {"ptr_arg": 1, "len_arg": 2, "max_bytes": 20},
    "max_hits": 50,
})
```

用两个不同 `b7` 的签名拿到两把 key，做一个异或：

```
C20[i] = K20[i] ^ LE8(b7)[i % 8]
```

两次得到同一个 20 字节常量：

```
C20 = 6cf34597f42814f421288440104342a17035d425
```

拿它去解任意抓到的 b4，RC4 之后能 zlib 解压成 JSON，就说明 key 对了。明文长这样（字段顺序固定， `e5` 在 `e4` 前面）：

```json
{"e1":"<eid>","e2":"<设备指纹>","e3":1797850795175,"e5":"<umidT>","e4":"<lid>","e6":"<b64>"}
```

`e1` 、 `e4` 、 `e5` 正好和 `objc_dump_ivars` 里的 `_eid` 、 `_lid` 、 `_umidT` 对上； `e2` 是 432 字符的分段设备指纹，同进程多次签名逐段比较，大部分段不变，CPU/内存相关字段每次都会变； `e3` 是 `b7 + δ` ，33 个样本的 δ 落在 `-21043..58803` ，符合 ±65536ms 的均匀抖动； `e6` 一开始在 ivar 里找不到，后来在多次解密里发现它每进程固定 16 字节（base64 24 字符），只能从 b4 解密结果里取。

真正的加密链是：明文 `zlib.compress(..., 9)` ， `K20[i] = LE8(b7)[i % 8] ^ C20[i]` ，RC4 后 base64。这里还踩了个字节坑：Python `zlib.compress(pt, 9)` 的头是 `78 da` ，App 的 b4 解出来却是 `78 9c` ，只差这两个字节，重压缩出来的 b4 就是不一样；改成：

```python
comp = bytearray(zlib.compress(plaintext, 9))
comp[0], comp[1] = 0x78, 0x9C
```

改完再加密，b4 就逐字节还原了。

## 真实请求给的上了一课

离线样本全对上了，但我还没碰过 App 真实请求传给签名方法的东西。给 `signWithUrlString:...` 装 `hook_method` ，等 App 自己发请求：

```python
call("hook_method", {
    "class": "JDGS_epipodialia",
    "selector": "signWithUrlString:contentType:method:bodyData:uppercaseBD:",
    "describe_args": True, "describe_max_bytes": 8192,
    "capture_return": True, "post_abi": "fixed-nonvariadic",
    "max_hits": 100,
})
```

启动后第一条被我看到的是 `getIosDegrade` ：

```toml
arg0 = https://api.example.com/client.action?functionId=getIosDegrade
arg1 = application/x-www-form-urlencoded
arg2 = POST
arg3 = 33 字节 {"lat":"","lng":"","qryType":"0"}
```

可这条请求真正发出去的 HTTP form body 有 1504 字节，里面塞着 `avifSupport/body/build/.../sign/st/...` 几十个公共参数。我把 form 里的 `body` 参数 URL-decode，正好就是那 33 字节 JSON——原来普通接口签的是 `body` 参数解码后的值，不是整段 HTTP body。

但很快又被打脸： `api-ai.example.com` 和 `squnit-api-ai.example.com` 的 `privateTestSub` ，签名器看到的却是：

```toml
arg0 = https://api-ai.example.com/api?functionId=      # functionId 值为空
arg1 = application/x-www-form-urlencoded
arg2 = POST
arg3 = {}                                              # 2 字节
```

网络里实际发出的 URL 明明带着 `functionId=privateTestSub` 。签名器拿到的竟是请求构造过程中的 URL，不是最终 URL。从那以后我就认了：不管算 b5 还是写测试，只用 `hook_method` 看到的 `arg0..arg4` ，绝不拿最终 HTTP 请求反推。

## 只读接口没人验签

算法能算，接下来最直接的问题是：把离线生成的 `jdgs` 换进真实请求里，服务端认不认？我先挑不涉及交易、登录的只读接口，避免搞出副作用。从抓包事件里拿同一条请求的 URL、headers、form body（Cookie 只在本地内存用，不打印也不入仓库），重放时去掉原来的 `Host` 、 `Content-Length` 、 `Accept-Encoding` ，手动设 `Accept-Encoding: identity` ，让 HTTP 库自己算长度、避免压缩响应，然后只改 `jdgs` 做四组对照：原始、离线新签、删掉 jdgs、篡改 b5。

24 个首页/配置类接口跑下来，结果让我有点意外：

| jdgs 变体 | 24 个只读接口的结果 |
| --- | --- |
| 原始 jdgs | 22 个 HTTP 200； `getBubbleInfo` 、 `personinfoBusiness` 返回 403/1 |
| 离线新签 jdgs | 22 个 HTTP 200，业务结果与原始一致 |
| 删除 jdgs | 22 个 HTTP 200，业务结果与原始一致 |
| 篡改 b5 | 22 个 HTTP 200，业务结果与原始一致 |

`truth_player_policy_v2` 和 `wsgw_merge` 的响应里有动态字段，几次请求内容会有变化，但业务 `code` 仍然是成功，并没有因为改 b5 变成签名错误； `getBubbleInfo` 、 `personinfoBusiness` 连同原始 jdgs 都返回 403/1，根本没法拿来区分，排除。

唯一的变化是把 `jdgs` 改成非法 JSON（ `{}` 或 `notjson` ）时，部分接口返回过 `{"code":"600","echo":"signature verification failed"}` 。这说明网关至少会解析这个头；但只要结构合法，删掉或改 b5/b6 都不拦。这些只读接口只是采集/风控参数，不是硬性鉴权，拿它们证明不了离线算法。

中间我还试过把 App 主动推到商品详情页，想触发更多带签名的敏感请求： `showProductWithSku:` 在后台线程直接抛 `NSInternalInconsistencyException` （Call must be made on main thread）；改走 `performSelectorOnMainThread` 后页面又卡在没关掉的登录导航控制器上（ `isBeingDismissed=True` ），根本没跳转。这条路放弃，回去翻登录流程的抓包。

## 登录链路里的突破口

再试登录时 App 已经重启过一轮， `processGeneration` 和主镜像基址都变了，之前装的 hook 全被清空； `list_hooks` 是空的， `get_capture_coverage` 里却还有 `net` 事件。所以这一轮 signer 入参没抓到，只能从网络事件本身取请求头和 body。更早一次登录时，输入手机号后页面提示“网络不佳”，JCap 内容 WebView 连着加载了 4 次验证码页 `app-captcha-v2.html` ；当时抓包开着，但很多 `api.*` 事件的响应 `outLen=0` ，覆盖率显示 Cronet 确实发起了连接却读不到响应体。页面上的表现不能当结论，后面只认能重放的完整请求和响应事件。

这轮登录里抓到了 `POST https://wlogin.example.com/cgi-bin/wlogin/applogin` ，请求头同样带着完整 `jdgs` 。我一开始沿用普通接口的规则去取 form 里的 `body` 参数，b5 对不上；改成对整段 HTTP form body 取 SHA-256，再套 form 的 `=&` 分支，才和抓到的 b5 一致：请求体 1420 字节， `Content-Type: application/x-www-form-urlencoded; charset=utf-8` ，规范串是 `POST /cgi-bin/wlogin/applogin <sha256(body)>=` 。

可它的响应是一层加密信封：HTTP 200，gzip 解压后是 184 字节 base64，base64 再解出 136 字节二进制，不是明文 JSON。我拿抓到的登录请求重放并只替换 `jdgs` ，四个变体在 HTTP 层看起来一模一样：

| 变体  | HTTP | 响应  |
| --- | --- | --- |
| 原始 jdgs | 200 | gzip 后 184 字节 base64 加密包 |
| 随机 `b5` ， `b6` 不改 | 200 | 同样 184 字节加密包 |
| 随机 `b5` + 按算法重算 `b6` | 200 | 同样 184 字节加密包 |
| 删除 `jdgs` 头 | 200 | 同样 184 字节加密包 |

看不到内部错误码，登录接口就没法当验签 oracle。另外重复重放登录请求有触发风控/限流的风险，我只做了少量对照就停手。

真正打开局面的是同一轮登录窗口里的另一条请求： `api.example.com/client.action?functionId=wsgw_bypass` 。它同样带着 `jdgs` ，但返回的是明文 JSON（ `appidStatuscode / code / traceId` ）。用抓到的同一条 3372 字节 form body 重放，结果终于有了区别：

| jdgs 变体 | HTTP | 业务响应 |
| --- | --- | --- |
| 原始 jdgs | 200 | `{"appidStatuscode":...,"code":0,"traceId":"..."}` （99B） |
| 随机 `b5` ， `b6` 不改 | 200 | `{"code":"600","echo":"signature verification failed"}` （53B） |
| 随机 `b5` ，按算法重算 `b6` | 200 | `{"code":"600","echo":"signature verification failed"}` （53B） |
| 删除 `jdgs` 头 | 200 | `{"appidStatuscode":...,"code":0,"traceId":"..."}` （100B） |

第二行是关键对照。如果服务端只验 `b6` 自洽，随机 `b5` 配一个按算法重算的 `b6` 应该能过；实际还是 `600 signature verification failed` ，说明它验的是 `b5` 本身。重算 b6 的请求是这样构造的：

```python
import copy, secrets
bad = copy.deepcopy(sig)
bad["b5"] = secrets.token_hex(32)
bad["b6"] = compute_b6(bad["b4"], bad["b5"], int(bad["b7"]))
```

删掉整个 `jdgs` 头反而又返回 `code:0` （响应 100 字节，原始 99 字节）。所以 `wsgw_bypass` 是“带 jdgs 才验”，不是强制门禁，但已经足够当明文 b5 验签 oracle。

## 走到这里，还差什么

现在 `jdgs_repro_jd.py` 能对 15 组真机样本把 canonical、MD5、F2、HMAC、T、b5、b6 和 b4 解密/重加密全部逐字节复算；普通接口的 `bodyData` 是 form 参数 `body` 解码值，登录 `applogin` 是对整段 form body 签名； `wsgw_bypass` 上实测到了 b5 校验。如果想自己从头走一遍，入口就是仓库里的脚本和样本：先在本地跑 `python -I jdgs_repro_jd.py` 看 15 组 b5 自测，再按上面的顺序装 hook、导出事件，本地有完整事件集时还会跑全链路校验。

但还有几块没闭环。 `wsgw_bypass` 的原始 b5 用“最终 URL + 解码后的 `body` 参数”怎么都复算不出，试过 URL 变体、全参数、原始 form、空 body、content-type 大小写都不行，说明它传给签名器的 URL/bodyData 和普通接口不同；下一步只能在下次登录时用 hook 抓到它的真实 `arg0..arg4` ，对齐规范串后再用离线新签名验证 `code:0` 。 `wlogin/applogin` 的响应是加密的，内部是否校验 b5 未知。再往细里还有： `e2` 动态指纹字段怎么生成、 `e6` 究竟从哪来、 `e3` 抖动用什么随机源、 `KEY36` / `C20` 是编译期常量还是配置下发、 `e4` 什么时候重生——这些都不影响当前离线复算，但还没完全解开。

本文仅展示研究逆向分析学习过程，如有侵权请邮件联系decrypthubsupport@gmail.com删除
