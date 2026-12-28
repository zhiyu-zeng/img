---
title: 【看雪】AI 逆向实战：某购物 App（iOS）anti-token、设备注册meta_info （外层，不含p*）分析
source: https://bbs.kanxue.com/thread-294059.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-28T16:08:31+08:00
trace_id: c0758214-b33b-4259-844c-f27565c66f10
content_hash: a85cc1ff881f6fb6a01526b9e1f06706bb7f9b131ff82e8266b636b56966683e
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
notion_page_id: 44475244-d011-8105-885a-e698d544b297
ioc: null
---

立项起点很明确：把某购物 App（iOS 15.6，v8.37.0）从首次启动领设备 ID，到携带签名与 `anti-token` 调通登录后接口的整条协议链顺一遍，看哪些能脱离手机跑起来。真正的难点在于 DFP 信封、 `anti-token` 和 `x-p1` 全被包在虚拟机或控制流平坦化里，往后走还撞上了另一套小型风险指纹和商品详情的会话风控墙。

DFP 加密信封、短/长 `anti-token` 与 `rctk` / `rctk-sign` （ `mode=1` ）已做到字节级一致，5 个基础登录后接口可在 PC 调通 HTTP 200；113 字段明文的大多数生成逻辑、 `extra` 明文、小型风险指纹、 `x-p1` 、 `dcheck` 和会话续期链还没拆出来。  
篇幅有限，已经很紧凑了，DFP这块只做外层分析，不包含p\*的分析，技术有点菜全依仗AI，后续再继续拆meta_info 吧。token消耗很大，每个AI逆向项目分析几乎都是按天算的，好在手机多，可以并行分析多个APP，全自动调试，大家感兴趣可以给IDH，ADH，点点star，万分感谢

## 产物与复现

-   DecryptHub 文章： [https://decrypthub.com/p/ai-app-anti-token-dfp-1b40f1](https://decrypthub.com/p/ai-app-anti-token-dfp-1b40f1)
-   分析所用 Skill（通用逆向分析方法论）： [https://decrypthub.com/resources/reverse-engineering-analysis](https://decrypthub.com/resources/reverse-engineering-analysis)
-   GitHub 案例目录： [https://github.com/taisuii/reverse-engineering-cases/tree/main/ios/shopping-antitoken-dfp](https://github.com/taisuii/reverse-engineering-cases/tree/main/ios/shopping-antitoken-dfp)
-   工具 IDH（IOSDecryptHub）： [https://github.com/decrypthub/IOSDecryptHub](https://github.com/decrypthub/IOSDecryptHub)

复现脚本、运行命令和预期输出见 GitHub 案例仓库的 README。原始抓包、设备标识、会话状态与明文模板只留本地；文中专有类名、域名、包名、内置密钥和业务头均已脱敏为代称。

## 第一阶段：Hook抓包，分析协议路径

项目启动后的第一步是先拿到明文请求。业务流量走自研 HTTP 语义层，TLS 由系统 SecureTransport 承载，底层只能看到密文帧和心跳通道。

把 IDH 的 `hook_method` 挂到请求对象 `Req` 和响应对象 `Resp` 的 setter（ `setFullUrl:`、 `setHeaders:`、 `setBody:`、 `setMethod:`、 `setStatusCode:`）后，业务明文露了出来。但很快冒出一个反常现象：首次 `setHeaders:` 只有 15–18 个基础头，根本没有签名字段。

顺着请求生命周期往后跟，才看清拦截器 `Req.rewriteRequest` 会再调一次 `setHeaders:`，把风控头和签名头叠上去：

```
首次启动 / 设备注册
  ├─ 本地身份：keychain_id(UUID) / device_id(UUID) / device_id8(8B)
  ├─ MetaLoader.loadMetaInfoWithParammeter:
  │    ├─ DeviceCheck → dcheck（约 3104 字符 base64）
  │    ├─ DFPEngine.PDFPWithParams:extra: → {key(172 b64), data(b64)}
  │    └─ POST /project/meta_info → {reg_id(8), server_time, ext_data}
  └─ 写回本地：ETag=reg_id，reg_id / o_reg_id 回流后续请求与指纹
       │
业务请求 ▼
  ├─ 首次 setHeaders:（基础头 15–18 个）
  │    UA / ETag / APP-CONFIG / X-APP-QUERIES / Cookie / x-app-info
  │    p-proc-time / x-b3-ptracer / x-app-ui / x-client-region
  ├─ Req.rewriteRequest 二次 setHeaders:（最终 21–24 个）
  │    ├─ anti-token       ← RiskTokenMgr(reg_id, device_id8, ts, rand)
  │    ├─ rctk / rctk-sign ← SigHelper → SignEngine(path, ak, query, body)
  │    ├─ x-p1 / x-p-t     ← Endorse → ChanceEndorse（VMP，部分接口携带）
  │    └─ AccessToken / lat ← 登录响应 access_token
  └─ 外发宿主：<host> / <xg_host> / <apm_host> / <meta_host>
```

按这条链路分四步看： `anti-token` 、设备注册的 DFP 外层信封、登录与 `rctk-sign` ，以及后面的商品详情。

先记下启动期最先出现的几条关键接口：

| 路径  | 方法  | 在流程里的角色 |
| --- | --- | --- |
| `/project/meta_info` | POST | 提交 113 字段 DFP 信封，换回 8 字符 `reg_id` 与 `ext_data` |
| `/api/phantom/gbdbpdv/extra` | POST | 二次设备指纹上报（小包复用 meta key，大包新建信封） |
| `/video/config/fjbouedvm/dserubn` | POST | 附加上报（体含 `x_d1` ，头带 `x-d-t: 0` ，响应 `{"sr":""}` ） |
| `/api/server/_stm` | GET | 登录前服务端时间与场景探测 |
| `/api/phantom/_stm` | HEAD | phantom 状态探测 |

## 第二阶段：先拆 anti-token——绕开 341 条平坦化指令

拿到入口后，先挑出镜率最高的 `anti-token` 开刀。静态看 `RiskTokenMgr` 的短/长生成函数（341 / 515 条指令），内部全是拆散的小函数和间接跳转，硬抠控制流平坦化的投入产出比很低。

这里换了个思路：只要它最终调用对称加密，大概率绕不过系统 `CommonCrypto` 。切到事件面直接读加密瞬间的 `keyHex` 、 `ivHex` 、 `inputHex` 和 `outputHex` ，果然立刻抓到了明文边界——短 `1ac` 和长 `1ab` 共用同一把 16 B 内置常量密钥和全零 IV，模式是 AES-128-CBC + PKCS#7，外层 base64 去掉 `=` 填充。

统计全部 52 个短 token 的 `random_number` 时，发现它不是均匀随机数： `17/52` （32.7%）精确等于 `0x7fffffffffffffff` （ `INT64_MAX` ），剩下 35 个的低 7 字节接近均匀（均值 `109.7~149.0` ），唯独最高字节 `byte[7]` 严重左偏（均值 `29.8` ， `[0, 2^63)` 八等分直方图 `[16, 10, 1, 0, 3, 2, 2, 1]` ，KS 检验 `D=0.5484` ）。

`dis-shortrisk` 反汇编里恰好有 10 条 `fmul` 和 10 条 `fsub` ，更像是某种非均匀变换或浮点转 `int64_t` 上溢饱和（ `≥ 2^63` 被钳位成 `INT64_MAX` ）。

长 token 则多了一层 `gzip` + `TMAntiToken` TLV 帧。要与线上 CommonCrypto 明文逐字节对齐，压缩头必须固定为 `1f 8b 08 00 00 00 00 00 00 13` （ `mtime=0, XFL=0, OS=0x13` ）且 zlib level 9：

```python
import base64, struct, zlib
from Crypto.Cipher import AES
from Crypto.Util.Padding import pad

ANTI_KEY = b"<16-byte-key>"            # 二进制内置 ASCII 常量
ANTI_IV = b"\x00" * 16
INT64_MAX = 0x7FFFFFFFFFFFFFFF         # 17/52 样本精确命中该饱和值
LONG_MAGIC = bytes.fromhex("03027b00") # getHeadMarkData 返回的 4B 帧头

def _aes_b64_nopad(raw: bytes) -> str:
    ct = AES.new(ANTI_KEY, AES.MODE_CBC, iv=ANTI_IV).encrypt(pad(raw, 16))
    return base64.b64encode(ct).decode("ascii").rstrip("=")

def make_short_token(reg_id: str, server_time_ms: int, device_id8: bytes,
                     random_number: int = INT64_MAX) -> str:
    # 固定 34B 明文 -> PKCS#7 填充 48B -> base64(无填充) 64 字符 + "1ac" = 67 字符
    plain = (b"\x08\xf0" + reg_id.encode("ascii")
             + struct.pack("<Q", server_time_ms)
             + struct.pack("<Q", random_number)
             + device_id8)
    return "1ac" + _aes_b64_nopad(plain)

def make_long_token(records: list[tuple[int, bytes]]) -> str:
    # 单条记录: u16le(body_len) | 0x01(version) | key_id(u8) | value_len(u8) | value
    payload = b"".join(
        struct.pack("<H", 3 + len(v)) + bytes([1, k, len(v)]) + v
        for k, v in records
    )
    frame = LONG_MAGIC + struct.pack("<H", len(payload)) + payload
    co = zlib.compressobj(9, zlib.DEFLATED, -15)
    raw_def = co.compress(frame) + co.flush()
    gz = (b"\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\x13" + raw_def
          + struct.pack("<II", zlib.crc32(frame) & 0xffffffff, len(frame) & 0xffffffff))
    return "1ab" + _aes_b64_nopad(gz)
```

实测 3 个长 token（均来自 `objc_call` oracle，未抓到实发 HTTP 包）只下发 6 个字段， `getKeyMapValue` 表总计可编码 28 个字段 ID：

```ruby
实测 6 字段顺序：
  0x0a app_version  →  0x18 server_time(u64le)  →  0x01 kernel_version
  0x0e os_version   →  0x19 random_number(u64le) →  0x04 uuid(32B ASCII)

其余常用 ID：
  2:idfv  3:idfa  5:bundle_id  6/28:network_type(_v2)  7:operate_time
  8:gps_enable  9:os  11:connect_type  12/26:mcc(_v2)  13:blue
  15:device_name  16:localized_model  17:user_phone_name  18:sc
  19:cpu_core  20:battery_status  21:battery_level  22:cpu_type  23/27:mnc(_v2)
```

负向对照时，把 `/project/meta_info` 的 `anti-token` 删掉或改坏末字符，服务端依然回 200，所以它不校验这个头。短/长 token 的验证依据是 22 个真机 CommonCrypto 事件样本（19 短 + 3 长）逐字节一致。

解释器本体没做反虚拟化； `random_number` 的非均匀生成式和 `device_id8` （52 个 `1ac` 恒定，与模板各 UUID 及其 MD5/SHA-256 均无直接对应）的来源还没拆出来；长 token 的 3 个样本里 `key_id=4 (uuid)` 匹配 `device_id` （而非 `keychain_id` ），且 3 个值均停在 `INT64_MAX` ，其余 22 个字段 ID 只在映射表里见过。

## 第三阶段：DFP 注册流程分析

`anti-token` 解决后，进度其实只走了一半： `/project/meta_info` 里的 `{key, data}` 信封仍靠真机调用支撑，没法脱离手机。下一步先拆 `DFPEngine.PDFPWithParams:extra:` 的外层加密逻辑。

### 1\. 注册调用链与输入契约

先顺着 `MetaLoader` 把整个注册链路摊平：

```
MetaLoader.loadMetaInfoWithParammeter:
  → MetaLoader.loadMetaInfoWithURL:privateParammeter:deviceToken:startTime:callback:
      ├─ DCDevice.generateTokenWithCompletionHandler → dcheck
      ├─ RiskMgmt.dictForRegIdWithInfo:（6 键：version1/dcheck/scene/aid/aid_empty_type/ip）
      │    └─ DFPEngine.PDFPWithParams:extra:（合并身份键，共 11 键）
      │         └─ 返回 {key: 172 b64, data: b64}
      ├─ POST /project/meta_info
      └─ MetaLoader.handleMetaResponse:error:param:callback:
           ├─ 更新本地 reg_id / server_time
           └─ MetaLoader.handleExtData:params:（消费 7–8 个配置键）
  → MetaLoader.reportExtraInfo:config: → reportExtraFPIfNeeded
      ├─ RiskMgmt.extraDictForRegId → DFPEngine.PDFPExtraInfo / getExtraInfo
      ├─ POST /api/phantom/gbdbpdv/extra（小包：复用 meta key，data 320 B）
      ├─ POST /video/config/fjbouedvm/dserubn（code=0, x_d1）
      └─ DotManager.dotWithScene:text: → POST extra（大包：新 key，data ~47–50 KB）
```

传给 `PDFPWithParams:extra:` 的 11 个键如下；测试发现 `dcheck` 置空时仍能正常产出信封并走通空值分支，离线复现不必伪造 Apple DeviceCheck 签名：

```yaml
keychain_id    : <36 字符 UUID，Keychain 持久化>
device_id      : <36 字符 UUID>
reg_id / o_reg_id : <当前 / 旧 8 字符 reg_id，首装为空>
uid            : <登录后填入，注册前为空>
dcheck         : <DeviceCheck token，约 3104 字符 b64；空值走兜底分支>
scene          : ""      version1 : "2"      aid : ""      aid_empty_type : "3"
ip             : <设备当前 IP>
```

### 2\. 以为藏着 OpenSSL AES，追到底却只有 srand/rand

一开始怀疑 VM 内部调用了二进制静态编入的 OpenSSL `AES_encrypt` ，于是沿 VM helper 调用图逐层展开。结果出乎意料： **整个调用图没有任何加密 API**，所有外部调用最终只落在 `time` 、 `srand` 、 `rand` 、 `sprintf` 这几个基础 libc 符号上。

顺着这条线索盯住生成线程，在 `sprintf` 拼装 `{"key":"%s","data":"%s"}` 前，代码连续调了 `srand(time(NULL))` 和 `rand()` 。

它先吐出 32 字节密钥材料（仅前 16 B 作 AES 密钥），再重播一次 `srand(time(NULL))` 吐出 93 字节非零 PKCS#1 v1.5 填充，用 1024-bit RSA 公钥（ `e=65537` ）封成 `key` ；113 字段表单则用前 16 B 走 AES-128-CBC 零 IV 封成 `data` 。

实现上字节映射用的是 **浮点截断公式** 而不是取低字节，且两次 `srand(time(NULL))` 属弱随机（同秒调用可能复现相同序列）；离线端改用同分布 CSPRNG 也能被服务端正常解密接受：

```python
import base64, secrets
from Crypto.Cipher import AES
from Crypto.Util.Padding import pad

RSA_E = 65537
# 1024-bit 公钥模数 n 从两组 (PS, key32, cipher) 样本反推，SHA-256 前缀 57453e3ec8576437...
RSA_N = int("<1024-bit-rsa-modulus-hex>", 16)

def dfp_rand_bytes_libc(rand_fn, count: int, span: int, offset: int = 0) -> bytes:
    # 实机公式: offset + trunc(f32(f32(rand()) * 2^-31) * span)
    return bytes(offset + int(float(rand_fn()) * (2.0 ** -31) * span) for _ in range(count))

def make_dfp_envelope(plaintext: bytes, key32: bytes = None, ps93: bytes = None) -> dict:
    # 实机：第一次 srand(time(NULL)) 后 32 次 rand() 取 0..254；仅前 16B 参与 AES
    key32 = key32 if key32 is not None else bytes(secrets.randbelow(255) for _ in range(32))
    # 实机：第二次 srand(time(NULL)) 后 93 次 rand() 取 1..254（非零）
    ps93 = ps93 if ps93 is not None else bytes(secrets.randbelow(254) + 1 for _ in range(93))

    # RSA-1024 PKCS#1 v1.5: 00 02 || PS(93B) || 00 || key32(32B) = 128B
    block = b"\x00\x02" + ps93 + b"\x00" + key32
    key_ct = pow(int.from_bytes(block, "big"), RSA_E, RSA_N).to_bytes(128, "big")

    # AES-128-CBC / 全零 IV / PKCS#7 over URL-encoded 113 字段表单
    data_ct = AES.new(key32[:16], AES.MODE_CBC, iv=b"\x00" * 16).encrypt(pad(plaintext, 16))
    return {
        "key": base64.b64encode(key_ct).decode("ascii"),   # 172 字符（含 =）
        "data": base64.b64encode(data_ct).decode("ascii"), # 16 倍数密文的 base64
    }
```

`/project/meta_info` 的请求体把 `{key, data}` 塞进外层紧凑 JSON，服务端回 `reg_id` 、 `server_time` 与 7–8 键 `ext_data` ：

```json
// 请求体（空 dcheck 约 5267 B；带 dcheck 约 9838 B）
{
  "data2": "1",
  "data": "<base64，113 字段指纹密文，4952 字符 / 3712 B>",
  "platform": "iOS",
  "key": "<base64，RSA-1024 密文，172 字符 / 128 B>",
  "collect_begin_time": 1798127000000,
  "aid_collect_duration": 50,
  "collect_end_time": 1798127120000
}

// 响应体（HTTP 200，387–396 B）
{
  "app_info": {"cur_version": "3.40.0", "min_version": "1.0.0"},
  "reg_id": "<8 字符新分配注册 ID>",
  "server_time": 1798128000000,
  "ext_data": {
    "access_type": "1", "access_type_array": "3",
    "extra_access": "0", "extra_access_array": "1,4",
    "phantom_config": "3", "phantom_span": "20,300,1000",
    "racer": "1", "rk": "<配置值>"
  }
}
```

紧随其后的两条 `extra` 请求体都是双层 JSON 字符串 `{"encryptInfo":"{\"key\":\"...\",\"data\":\"...\"}"}` ，响应固定为 `{"server_time":<ms>,"reg_id":null,"ext_data":{}}` （57 B）：

| 场景  | `key` (b64 / raw) | `data` (b64 / raw) | 与 meta 的关系 |
| --- | --- | --- | --- |
| `/project/meta_info` （带 `dcheck` ） | 172 / 128 B | 9368 / 7024 B | 首次生成 |
| `/project/meta_info` （空 `dcheck` ） | 172 / 128 B | 4952 / 3712 B | 明文 3711 B + PKCS#7 1 B |
| `extra` 小包 | 172 / 128 B | 428 / 320 B | 复用本次 meta 的 `key` |
| `extra` 大包 | 172 / 128 B | 62656 / 46992 B | 重新生成独立 `{key, data}` |

### 3\. 113 字段结构：外层信封之外，里层大多还是黑盒

外层 `{key, data}` 信封过了两份真机样本的逐字节核对，里层 113 个设备字段大多还没拆出来。

空 `dcheck` 样本的 113 个 URL-encoded 字段（3711 B，94 非空 + 19 空串）按来源和当前掌握程度如下：

```
1. 持久身份与存储标识（大多未拆采集源；keychain_id 精确落盘路径/键值未审计）
   keychain_id, device_id, install_token, idfa, idfv, sdcard_id,
   memory_id, sys_ud, uuids, identies, inodes, buildInfo, root_mnt_name,
   var_mobile_create_time, boot_time, install_time, update_time, p47, p166

2. 硬件与系统画像（静态属性）
   version, platform_type, dpi, resolution, cpuinfo, sim, device_name,
   user_phone_name, total_memory, total_capacity, kernel_version,
   osversion, app_version, language, time_zone, arch_cnt, sdk_ver, team_id

3. 越狱 / 注入 / 调试检测位（检测逻辑与编码未拆）
   debugger_status, blue_status, blue_status_details, blue_plugin,
   blue_erase, binary_status, binary_status_v2, flybird, touch_sprite,
   rock, bdcheck, emp_chk, apihc, proxy, screen_record, lk_st

4. 动态运行时与网络字段
   timestamp, sequence, local_seq, battery, battery_level, battery_status,
   brightness, available_memory, available_capacity, wifi_name, bssid,
   dns, network_type, network_type_v2, mac, imsi, sno, jsno, cookie

5. 34 个 p* 编号字段（30 非空 + 4 空；生成与校验算法全部黑盒）
   p39, p40, p41(44B), p54, p55, p56(236B), p66(49B), p67(49B), p77(空),
   p79, p86, p95(34B), p96, p99, p100, p101(空), p103, p104..p109(共489B),
   p113(空), p114..p117, p167..p170(空)

6. 注册上下文（PDFPWithParams:extra: 的 11 键合并入末尾）
   dcheck, uid, o_reg_id, keychain_id, device_id, reg_id,
   scene, version1, aid, aid_empty_type, ip
```

在合成实验里，113 字段的实际处理口径是：

-   **29 个字段做格式保持随机化** （含 `keychain_id` 、 `device_id` 、 `install_token` 、 `p56` 、 `p66` 、 `p95` 、 `rock` 、 `bdcheck` 、 `apihc` 等）——只替换了字符形态，各自的生成公式还没拆。
-   **5 个字段动态更新** （ `timestamp` 、 `sequence` 、 `local_seq` 、 `available_memory` 、 `available_capacity` ）， **2 个置空后回填** （ `reg_id` 、 `o_reg_id` ）。
-   **77 个字段原样沿用真机快照模板** （58 非空 + 19 空串），包括 `p104–p109` 等强校验段和多数环境/硬件字段。

提交测试后，服务端给出了三种返回：

| 随机化范围 | 服务端返回 | 观察  |
| --- | --- | --- |
| 只换 25 个核心字段（保留 `keychain_id` 等） | 固定 fallback ID | 接口未将其视作新设备键 |
| 扩展到 29 个字段（补换 `install_token / p166 / keychain_id / device_id` ） | 每次返回不同 8 字符新 `reg_id` | 接口按这组字段分配并回显新 ID |
| 同时随机化 `p104` – `p109` （6 字段合计 489 B，其中 `p109` 占 347 B） | `reg_id` 为空 | 存在未还原的格式或校验约束 |

按这 29 字段组合跑了一轮注册流程测试， `reg_id` 写回 `ETag` 、下次 DFP 的 `reg_id / o_reg_id` 和短 `anti-token` 第 2–9 字节后，二次提交回显了同一个 `reg_id` ：

```
29 字段保格式随机化 + 77 字段沿用模板 + reg_id/o_reg_id 置空
  → 本地 DFP 信封 → POST /project/meta_info → 新 reg_id + server_time + ext_data
  → reg_id + 新本地 device_id8 → 本地生成 1ac/1ab anti-token
  → 将 reg_id 写回 profile → 新 DFP 信封 → POST /api/phantom/gbdbpdv/extra → 200
  → 二次 POST /project/meta_info → 回显与首次相同的 reg_id
```

这条链路验证的是：信封加上这 29 字段组合能从注册口拿到并回显同一个 `reg_id` 。

以下设备注册相关内容仍是黑盒：

-   **`p*` 全段（34 个字段）**：含 `p104–p109` 、 `p56` 、 `p66/p67` 、 `p41` 等的编码与校验逻辑均未拆。
-   **逐项系统采集器**：其余 77 个沿用模板字段的 API 读取方式与组合关系未重建。
-   **空 `dcheck` 的风控权重**：仅验证了注册接口放行，未对照它在登录/商品详情阶段是否降权。
-   **`extra` 小包与大包明文**：320 B 与 ~47–50 KB 明文（大包抓包曾受 65,536 B hook 上限截断）未拆；两条接口只回 `{"server_time":...,"reg_id":null,"ext_data":{}}` ，看不出服务端校验了哪些字段。

## 第四阶段：两张结构图

把前面查到的静态位置和依赖关系整理成两张图，方便往后对照。

### 蓝图一：反编译产物与主二进制底层调用链

静态对象为按需脱壳后的 arm64 主二进制 Mach-O（ `68,380,416 B` ，SHA-256 前缀 `e6dbabf9b57e9eb1` ）。以下 RVA 均剥离 ASLR slide，并在文件字节中逐一验证 `hits=1` ：

```yaml
[设备注册与 DFP]
  MetaLoader.loadMetaInfoWithParammeter:                 RVA 0x0005030c  (18 insns)
    → loadMetaInfoWithURL:...callback:                   RVA 0x009e25a8  (248 insns)
    → handleMetaResponse:error:param:callback:           RVA 0x009e2a64  (106 insns)
    → handleExtData:params:                              RVA 0x000d5ab8  (85 insns)
    → reportExtraFPIfNeeded                              RVA 0x009e330c  (38 insns)
    → reportExtraInfo:config:                            RVA 0x009e33a4  (116 insns)
    → DFPEngine.PDFPWithParams:extra:（自定义 VM，无原生 Crypto API）
        ├─ helper 227  （sprintf 拼装 JSON，110 VM insns）
        ├─ helper 358  （32 × rand() 密钥材料，25 VM insns）
        ├─ helper 353→354→355/356/357（16B 分组密码轮循环，232 轮）
        ├─ helper 387  （93 × rand() PKCS#1 v1.5 填充，172 VM insns）
        │    └─ helper 378（RSA-1024 大数模幂，164 VM insns）
        └─ helper 652  （base64 编码，调用两次，92 VM insns）

[anti-token]
  RiskTokenMgr.longRiskTokenWithUrl:antiIndex:           RVA 0x009f6f34  (515 insns)
  RiskTokenMgr.shortRiskTokenWithUrl:antiIndex:          RVA 0x009f78b4  (341 insns)
  TMAntiToken 帧构建与序列化                             RVA 0x0183e6d8  (207 insns)
  TMAntiToken token 生成总入口                           RVA 0x0183ea14  (278 insns)
  TMAntiToken getAnitTokenWithData:                      RVA 0x0183ee6c  (31 insns)
  TMAntiToken getHeadMarkData（输出 03 02 7b 00）        RVA 0x0183f0c0  (43 insns)
  TMAntiToken getKeyMapValue（28 键映射表）              RVA 0x0183f16c  (159 insns)
    └─ 最终落入系统 CommonCrypto（AES-128-CBC / PKCS#7）

[rctk / rctk-sign]
  Req.rewriteRequest → SigHelper.signatureWithPath:...
    → SignEngine.generateSignatureWithTimestamp:...      RVA 0x00221924
    → SignEngine.generateSignatureString:post:get:mode:  RVA 0x0022222c

[登录与风控头]
  LoginService.prepareLoginParameter:url:authInfo:...    RVA 0x01126184  (88 insns)
  LoginService.addRiskInfo:url:                          RVA 0x01126318  (100 insns)
  LoginService 短信登录构造                              RVA 0x011265f8  (123 insns)
  LoginService.login:authInfo:callback:（QQ 换票）       RVA 0x011267fc  (86 insns)
  Endorse.endorseWithPath:bodyData:headerInfo:           RVA 0x009f61b8  (67 insns)
    → ChanceEndorse VMP 入口（16 KB 跳转表）             RVA 0x0015c000  (>1024 insns)
```

| 模块  | 保护形态 | 观测突破口 | 当前进度 |
| --- | --- | --- | --- |
| `DFPEngine` 信封层 | 自定义 VM（helper 索引表） | 追踪 `time/srand/rand/sprintf` 与 RSA 公钥模幂 | 仅 `{key, data}` 已解；113 字段与 `extra` 明文黑盒 |
| `RiskTokenMgr` | 控制流平坦化 + 拆散小函数 | CommonCrypto 事件层读取明密文与密钥 | 短/长封装已解（22 样本）；解释器未反虚拟化 |
| `SignEngine` | 自定义 IV + 替换表混淆 | Hook `generateSignatureString:post:get:mode:` 实参 | 仅 `mode=1` 已解；其它 `mode` 未覆盖 |
| `ChanceEndorse` | VMP（16 KB 跳转表） | Oracle 固定 `serverTime` 观测雪崩与字节布局 | 黑盒（仅 116 B 结构与类型约束） |
| `encryptedRiskInfoForUrl:` | 登录风险模块 | Hook `LoginService.addRiskInfo:url:` 入参/返回 | 黑盒（仅知输出 1152 字符 / `data` 960 B） |

### 蓝图二：全局算法依赖总览

```text
  本地身份(keychain_id / device_id / device_id8) + 113 字段表单
                          │
                          ▼
              [DFP 信封: srand/rand → key32]
               ├─ key32[0:16] → AES-128-CBC(IV=0) → data (b64)
               └─ key32[0:32] → RSA-1024 PKCS#1   → key  (172 b64)
                          │
                 POST /project/meta_info
                          │
                          ▼
                reg_id(8B) + server_time_ms
                          │
          ┌───────────────┴───────────────┐
          ▼                               ▼
  [anti-token: 1ac / 1ab]       [登录后 AccessToken]
   AES-128-CBC(固定16B, IV=0)            │
   (短:34B / 长:TLV+gzip)                ▼
                               [rctk / rctk-sign]
                                raw + body + "&" + ordered_query
                                → 两阶段自定义 IV SHA-256 (len+0x200)
```

## 第五阶段：登录流程与 rctk-sign

匿名期的信封加密与 `anti-token` 拆完后，下一个目标顺理成章转向登录态接口。先抓完整的短信验证码登录链，拿到了滑块拼图到拿 `access_token` 的全过程：

```css
POST /api/sigerus/mobile/code/request（body 含 fingerprint）
  ├─ 命中风控 → 403 {"error_code":54001, "verify_auth_token":"..."}
  │     └─ /api/phantom/obtain_captcha → H5 滑块拼图
  │          └─ /api/phantom/user_verify（错: code=3002; 对: 重新发起 code/request）
  └─ 通过 → 200 {"mobile_des":"...","need_call":false,...}
       │
       ▼
POST /api/sigerus/login_mobile
  body: ticket / mobile / tel_code / code / support_enhance_type
        device_id / login_app_id=5 / fingerprint({key, data})
  ├─ 错码 → 403 {"error_code":40006,"error_msg":"验证码输入不正确"}
  └─ 正确 → 200 {uid, uin, access_token, acid, mobile_id, ...}
```

测试途中遇到过一个干扰项：所有 `+1` （US）号码连同真机 App 自身请求都稳定返回 `403 / 54011` 。用非法短号 `123` 做了一组极简对照探针，立刻把问题和设备/DFP 解耦—— `CN / HK / JP / CA` 正常进入格式校验返回 `40035` ，唯独 `US / UK` 在格式校验前就被拦成 `54011` ：

| 场景 / 区号 | 响应  | 当前测试出口下的观察 |
| --- | --- | --- |
| 非法短号 `123` （CN / HK / JP / CA） | `40035` | 正常进入格式校验 |
| 非法短号 `123` （US +1 / UK +44） | `403 / 54011` | 格式校验前即被拦截 |
| 合法 US +1 号（真机与合成设备一致） | `403 / 54011` | 排除设备因素；未测海外住宅 IP |
| 同号/同设备重复请求 HK +852 | `54001` → `54011` | 叠加号码/IP 频控 |
| 随机错误 6 位验证码 | `403 / 40006` | 请求构造与指纹信封未被网关先拒 |
| 重复使用已消费的 QQ authInfo | `54016` + `verify_auth_token` | 需重新授权 |

滑块接口 `/api/phantom/user_verify` 的轨迹校验与风险打分逻辑未逆。

登录成功拿到 `access_token` 后，只剩下请求头里的 `rctk` / `rctk-sign` 。把钩子压到 `SignEngine.generateSignatureString:post:get:mode:`（RVA `0x0022222c` ），拆出两处和常见实现不同的两处细节：

-   **双阶段自定义 IV + 长度偏移**：压缩函数和 64 轮 K 常量和标准 SHA-256 一致，但串联两阶段各用独立 8 字 IV（mode=1），且末尾 64 位长度字段写的是 `bitlen + 0x200` 。
-   **query 排序与 POST 实参**：query 不是按 key 排序，而是先把整个 `k=v` 段按字符串排序，再拆出 key/value 各自 `urldecode` 拼回，最后加前导 `&` 接在 `post_bytes` 后；POST 场景下 `setBody:` 快照可能不是最终签名的那份 `NSData` ，必须核对签名入口实参。

```python
import base64, secrets, struct
from urllib.parse import unquote

_IV1 = [0xd55711e7, 0x538e9210, 0x10661aa2, 0xff9230d5,
        0x4fc53fa5, 0x0bc029e5, 0xb341837d, 0xf0634f08]
_IV2 = [0x918d3975, 0x7b84041d, 0x8258030b, 0x68bc3b2f,
        0xd261fb90, 0xdeaba195, 0xbef5002e, 0x5a84c797]
_K = [  # 标准 SHA-256 64 轮常量（运行时经 256B 替换表解码后与标准一致）
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
]

def _rotr(x: int, n: int) -> int:
    return ((x >> n) | (x << (32 - n))) & 0xffffffff

def _sha256_compress(st: list[int], block: bytes) -> list[int]:
    w = list(struct.unpack(">16I", block)) + [0] * 48
    for i in range(16, 64):
        s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3)
        s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10)
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff
    a, b, c, d, e, f, g, h = st
    for i in range(64):
        S1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25)
        ch = (e & f) ^ ((~e & 0xffffffff) & g)
        t1 = (h + S1 + ch + _K[i] + w[i]) & 0xffffffff
        S0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22)
        maj = (a & b) ^ (a & c) ^ (b & c)
        t2 = (S0 + maj) & 0xffffffff
        h, g, f, e = g, f, e, (d + t1) & 0xffffffff
        d, c, b, a = c, b, a, (t1 + t2) & 0xffffffff
    return [(x + y) & 0xffffffff for x, y in zip(st, [a, b, c, d, e, f, g, h])]

def _custom_sha256(iv: list[int], data: bytes) -> bytes:
    st = list(iv)
    msg = data + b"\x80"
    while len(msg) % 64 != 56:
        msg += b"\x00"
    msg += struct.pack(">Q", len(data) * 8 + 0x200)  # 关键差异：bitlen + 0x200
    for off in range(0, len(msg), 64):
        st = _sha256_compress(st, msg[off:off + 64])
    return b"".join(struct.pack(">I", x) for x in st)

def order_query(query: str) -> str:
    if not query:
        return ""
    parts = sorted(query.split("&"))  # 先按完整 k=v 字符串排序，再各自 urldecode
    out = []
    for p in parts:
        if "=" in p:
            k, v = p.split("=", 1)
            out.append(f"{unquote(k)}={unquote(v)}")
        else:
            u = unquote(p)
            out.append(f"{u}={u}")
    return "&".join(out)

def sign_rctk(path: str, access: str, ts_ms: int,
              query: str = "", post: bytes = b"", nonce: str = None):
    nonce = (nonce or secrets.token_hex(16)).upper()
    rctk = (f"rctk_plat=<pkg>.ios&rctk_ver=8.37.0"
            f"&rctk_ts={ts_ms}&rctk_nonce={nonce}&rctk_rpkg=0")
    raw = f"{rctk}&rctk_ak={access or 'logout'}&rctk_path={path}&rctk_post="
    pre = raw.encode("utf-8") + (post or b"")
    ordered = order_query(query)
    if ordered:
        pre += ("&" + ordered).encode("utf-8")
    digest = _custom_sha256(_IV2, _custom_sha256(_IV1, pre))
    return rctk, base64.b64encode(digest).decode("ascii")
```

该公式在合成 oracle、实机 `GET /user/profile/me` 、实机 `POST /api/aquarius/hungary/global/order_list` （1035 B body + 4 参数 query）三类样本上逐字节对齐。

登录态接口必须带 `AccessToken` （等于 `access_token` ）；缺失或篡改会返回 HTTP 424 / `{"error_code":40001}` ，只带同值的 `lat` 不够。在 PC 侧配合本地生成的 `anti-token` 、 `rctk` / `rctk-sign` 和 `AccessToken` ，5 个基础接口全部 HTTP 200：

| 接口  | 方法  | 返回概要 |
| --- | --- | --- |
| `/user/profile/me` | GET | 200 / 715–727 B（ `uid` / `uin` / `app_code` / `nickname` ） |
| `/api/origenes/addresses` | GET | 200 / 14338 B（ `address_list` 、 `region_rules` 32 条） |
| `/api/aristotle/order_list_v4` | GET | 200 / 54 B（ `orders` 、 `server_time` ） |
| `/api/icon/query_top_icon_entry` | POST | 200 / 402 B（图标配置） |
| `/api/express-page-lego/get_config/express_page` | GET | 200 / 94 B（页面配置） |

单头消融时，这 5 个接口删掉 `anti-token` 、 `rctk` 或 `rctk-sign` 照样回 200，服务端只强校验 `AccessToken` 。

## 第六阶段：QQ 换票与商品详情 render 的差异

前面 5 个基础接口都能返回 200，但接着测 QQ 换票和商品详情时，遇到两个卡点。

### 1\. /login 里的 fingerprint 并不是那份 113 字段大 DFP

App 内嵌的是标准 QQ 互联 OpenSDK（ `TencentOAuth` ），没有自定义 QQ 协议。第三方常见的 5 段格式（ `openid|access_token|pay_token|pfkey|auth_time` ）里， `pay_token` 与 `pfkey` 根本不会进 iOS 请求体，实际只取 `open_id` 、 `access_token` 和 `expire_date` ：

```haskell
QQ 登录按钮 → LoginHandler.loginWithProviderType:（providerType = 4）
  → AMLogin.authorizeQQ → TencentOAuth(appId=<qq_app_id>)
  ← scheme tencent<qq_app_id>:// 或 Universal Link <qq_ul_host> 回调
  → VenderHandler.tencentDidLogin → __AUTHORIZATION_RESULT_NOTIFICATION__
  → LoginService.login:authInfo:callback:（4 键：open_id/access_token/expire_date/type=4）
       ├─ appendEnhanceIfNeeded:type:（追加 support_enhance_type=7）
       ├─ prepareLoginParameter:url:authInfo:onError:（补 app_id="12" 与 fingerprint）
       │    └─ addRiskInfo:url: → encryptedRiskInfoForUrl:
       │         （1152 字符 / data 960 B 小型风险指纹，不同于 DFPEngine 4952 B 大 DFP）
       └─ POST https://<host>/login?<uid_param>=<当前uid或0>
            → 200 {uid, uin, access_token, acid}
```

追 `prepareLoginParameter:`（RVA `0x01126184` ）→ `addRiskInfo:url:`（RVA `0x01126318` ）才暴露出第一个盲点：换票接口带的 `fingerprint` 来自独立的 `encryptedRiskInfoForUrl:`，不是注册链的 `DFPEngine` ；如果在旧账号未登出时直接调换票，URL 会带上旧账号标识，风险指纹也会在旧会话上下文里生成。

### 2\. 商品详情 render 的 status=5：还没查清原因

换票拿到的登录态打基础 5 接口全 200，可一旦请求商品详情 `POST /api/oak/integration/render?<uid_param>=<uid>` （依赖推荐流 `/api/caterham/v3/query/personal` 下发的 `_oak_rcto` 、 `_oak_gallery_token` 、 `_oak_gallery` 、 `_oak_list_price_sign` ），两组会话立刻分叉：

| 会话类型 | `render` 返回 | 观察  |
| --- | --- | --- |
| 已有手机号登录态 | 200 / 332–345 KB | 完整 `goods` / `price` / `sku` / `section_list` |
| 10 组测试 QQ 换票（沿用旧设备身份） | 200 / 419 B， `goods.status=5` | 无价格/SKU 占位响应；同 token 切回真机也触发安全验证 |

同批实验还冒出两个风险升级信号：同一设备连续切换多账号后，推荐流返回 `judgement=VERIFY` + `verify_auth_token` ；QQ 换票拿到的 `access_token` TTL 最短数秒即变成 `424 / 40001` ，二进制内存在 `/api/galilei/refresh/token` ，但续期链尚未还原。

这六个变量当时没分开测：

-   **旧设备身份复用**：10 组测试全部沿用了旧手机号账号的 `reg_id` 、 `device_id8` 和 `ETag` ，没有用全新设备做对照。
-   **空 `dcheck` 风险标记**：离线注册传空 `dcheck` 虽能换回 `reg_id` ，但服务端是否会在登录/商品详情阶段据此降权，未验证。
-   **旧会话登录上下文**：换票时携带了旧账号的上下文，风险指纹也在旧登录态下生成。
-   **缺少登录后初始化与续期**： `/api/galilei/refresh/token` 和登录后状态同步链均未还原。
-   **伴随上报通道缺失**：Titan `/d5` 、 `session-ticket` 、WebSocket 探测、 `PMM/APM` 与多条设备画像上报通道未模拟。
-   **账号自身对照**：同一批账号手动在正常客户端上能拿到详情，差在复现链路里，只是上面几项还没逐一排查开。

排查中唯一能排除的是 `x-p1` ：真实 App 请求商品详情时， `endorse` 回调返回的是空 `{}` 。

## 尾声：各模块当前进度

`x-p1` 由 `Endorse.endorseWithPath:bodyData:headerInfo:` 转给 `ChanceEndorse` （16 KB 跳转表 VMP，RVA `0x0015c000` ），base64 解码后固定 116 字节：

```css
[0:6]    ASCII "040102"
[6:42]   36 字符进程内 UUID（重启变化）
[42:74]  32 B：随 path / body / serverTime 雪崩，不随 headerInfo 变
[74:116] 42 B 尾部结构：[97:102] 随 headerInfo 变化；末 4B 含轻微随机
```

`serverTime` 必须是 13 位毫秒字符串（传 `NSNumber` 只得空 `x-p-t` ），固定时主体可复现但末 4 字节仍有随机波动。

iOS 侧各模块实际做到哪一步，按三档列在这里：

| 模块 / 参数 | 状态  | 说明与未解部分 |
| --- | --- | --- |
| `DFPEngine` 信封（ `key` / `data` ） | 外层已对上 | 两次 `srand(time(NULL))` + 浮点截断 + RSA-1024 + AES-128-CBC 零 IV，2 样本逐字节一致 |
| `anti-token` （短 `1ac` / 长 `1ab` ） | 容器已对上（未拆完） | 22 个事件样本逐字节一致、52 个 `1ac` 全数解出； `random_number` 生成式与 `device_id8` 来源未解，解释器未反虚拟化， `1ab` 仅见 oracle（6/28 字段） |
| `rctk` / `rctk-sign` | mode=1 已对上（未拆完） | `mode=1` 三类样本逐字节一致；其它 `mode` 未覆盖，基础 5 接口不强验签 |
| `/project/meta_info` 协议层 | 仅协议已清 | 请求/响应结构与 29 字段分配规律已测；113 字段含义与校验算法未拆 |
| 113 字段 DFP 明文（含 34 个 `p*` ） | 黑盒为主 | 仅 29 个保格式随机化 + 5 动态 + 2 回填，77 个原样沿用模板； `p104–p109` 改即空 ID |
| `extra` 小包 / 大包明文 | 黑盒  | 仅信封与双层 JSON 协议已清；320 B 与 ~47–50 KB 明文生成逻辑未拆 |
| `dcheck` （Apple DeviceCheck） | 黑盒 / 外部依赖 | 确认调 `DCDevice` （未见 App Attest）；空值放行是否影响风控分未对照 |
| `encryptedRiskInfoForUrl:` | 黑盒  | 仅确认 `/login` 中 `fingerprint` 为 1152 字符 / `data` 960 B，算法与字段未拆 |
| `x-p1` / `x-p-t` （ `ChanceEndorse` ） | 黑盒  | 仅测 116 B 结构与 `serverTime` 约束；16 KB 跳转表 VMP 未反虚拟化 |
| `video_config` 的 `x_d1` | 黑盒  | 仅回放抓包体，生成逻辑未拆 |
| `/api/phantom/user_verify` 滑块 | 黑盒  | 仅观察到验证流程与失败码 `3002` ，轨迹校验算法未拆 |
| `refresh/token` 与登录后初始化 | 未分析 | 仅在二进制确认 `/api/galilei/refresh/token` 路径 |
| Titan `/d5` 、WebSocket 与画像上报 | 未分析 | 仅抓到请求或字符串（PMM/APM、 `galen` 、 `social` 、 `aquarius` 等），未模拟 |
| Keychain 精确存储路径与格式 | 未审计 | 仅由参数名与跨重启恒定推断持久化，service/account 与加密细节未查 |

本文仅展示研究逆向分析学习过程，如有侵权请邮件联系 [decrypthubsupport@gmail.com](mailto:decrypthubsupport@gmail.com) 删除
