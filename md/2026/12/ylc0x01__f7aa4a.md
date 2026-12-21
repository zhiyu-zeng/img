---
title: ylc0x01
source: https://www.cnblogs.com/ylc0x01/p/23179163
source_host: www.cnblogs.com
clip_date: 2026-12-21T10:28:42+08:00
trace_id: 5aa18a3c-aa17-4fcc-bbe1-cc7f876c289f
content_hash: 86881aa6e34cdf581d66335a26f47fc235855a4086ba8e9f2d3b9416e9fc0b93
status: synced
tags:
  - 协议分析
  - 游戏安全
series: null
feed_source: ylc0x01·Android逆向/加固
ai_summary: 游戏客户端与服务器之间的 `:10516` 应用层协议是未加密的 SFS2X 二进制协议；登录请求可逐字段重建，业务与入站载荷则由会话密钥 XOR 和 zlib 保护，这些均可离线复现，并通过两次真实联网门禁。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43d75244-d011-817c-b425-c7f83734bc3b
ioc:
  cves: []
  cwes: []
  hashes:
    - 25b0580e19f1c508dd1cda2a358204e0
    - 74a9d4c411d5a116a5fc1140be24a3e21b17565d32e3863a2e7f620e5314c16f
    - b7084d4a04d5a98787801c63d9faa60f
    - df0b8b7ab5a75e84f8f7cfccd0a5d165
    - e01684719c1bec876c10bb124a6d65aa
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 游戏客户端与服务器之间的 `:10516` 应用层协议是未加密的 SFS2X 二进制协议；登录请求可逐字段重建，业务与入站载荷则由会话密钥 XOR 和 zlib 保护，这些均可离线复现，并通过两次真实联网门禁。
> 
> - **帧格式：** 1 字节 flags + 2 字节大端长度 + body；TCP 字节流须做连接级缓冲（半帧/粘包），需处理 `0x01`（c2s）/`0x80`（s2c）。
> - **两条消息族：** 登录请求为明文 SFS 对象（1358 B，51 叶子 + 3 容器）；业务请求 `params` 为 XOR 密文；入站帧体为 zlib 压缩 SFS，业务载荷在 `p.p.rlQW45Y`。
> - **会话密钥：** 取登录响应 `p.p.id` 中 `_` 前的 P，`key = lowerhex(MD5(P))`（32 ASCII），`params[i] XOR key[i%32]`；该 key 在登录响应后才激活。
> - **五类生成字段（已闭合可复算）：** `signCode`（APK 证书 DER 的 Arrays.hashCode + MD5）、`SecurityCode`、`cc`、`newbasekey`（登录链按键名 UTF-8 排序拼值；业务链 `_xxx_+cmdBaseTime+固定串`）、`baseActiveKey`（AES-128-ECB + Base64）。
> - **验收与基线：** `--verify` 11 项 ALL PASS；入站解码 152/152 帧；两条业务链复算 66/66；基线 tag `xxx-stage6-poc-baseline-v1`；剩余 GAP 为 `buildCode` 来源、跨账号/版本外推与服务端风控。

## XXX 客户端协议分析

> **目标**： `com.xxx.xxx.xx` （XXX，Elex）客户端 ↔ 游戏服务器 `:10516` 的 **应用层协议**  
> **产出**：帧格式、载荷编码、字段来源与生成算法、闭环验证方式、冻结基线、最小 POC 及其门禁  
> **一句话**：这是一个 **未加密的 SFS2X 二进制协议**；登录请求明文可逐字段重建，业务请求与全部入站载荷用 **会话密钥 XOR + zlib** 保护，密钥与若干字段由客户端本地算法生成，已可 **离线完整复现** 并在 **两次真实联网实验** 中通过端到端门禁。

* * *

## 0\. 证据链（Evidence → Finding → Path）

| 环节  | 内容  |
| --- | --- |
| **Evidence（采集）** | PCAP 抓包（ `xxx10516` 、 `p5` ）+ Frida 原始命令样本（45 条）+ 本机 IDA 静态分析 + 黑盒复算脚本 |
| **Finding（结论）** | 帧格式 / 载荷编码 / 54 字段来源 / 8 类生成算法 / 会话密钥闭环 / 入站解码链 |
| **Path（可复现路径）** | `tools/*.py` （参考实现与验收）+ 冻结基线 tag + POC（E0–E4 门禁） |
| **边界** | 结论 **限当前账号/版本/服务器**； **不外推**； **不宣称** 通用客户端 |

* * *

## 1\. 协议栈与传输层

### 1.1 网络走向

| 项   | 观测  |
| --- | --- |
| 传输  | **TCP**，明文（**非 TLS**） |
| 端口  | **10516** （登录/业务同一端口） |
| 服务器 | `xxxxxxxx.xxx.xxxxxxx.com:10516` 、 `xxxxx-xxx.xxxxxxx.com:10516` |
| 主样本 | `xxx10516.pcap` ： **320,913 B / 882 包 / 约 76 秒** （采集环境与工具见《逆向.md》） |
| 明文边界 | 本文所有结论 **仅覆盖 `10516` 链路** （该链路非 TLS）； **不** 外推到 APK 的 HTTPS/WSS 通道 |

### 1.2 应用帧格式

```haskell
+--------+-----------+---------------------------+
| flags  |  len(BE)  |          body             |
| 1 byte |  2 bytes  |        len bytes          |
+--------+-----------+---------------------------+
```

-   `flags` 观测值： `0x01` （客户端→服务端）、 `0x80` （服务端→客户端）
-   `frame_sha256 = sha256(flags ‖ len_be ‖ body)`
-   TCP 是字节流 ⇒ 必须做 **连接级缓冲** （半帧 / 粘包 / 剩余字节），不能"一 read 一帧"

### 1.3 两条消息族

| 族   | 方向  | 特征  |
| --- | --- | --- |
| **登录请求** | c2s | **明文 SFS 对象** （1358 B 体，51 叶子 + 3 容器） |
| **业务请求** | c2s | `{ p: { p: { params: BYTE_ARRAY, r, c }, a, c } }` ， `params` 为 **XOR 密文** |
| **入站响应** | s2c | 帧体为 **zlib 压缩** 的 SFS；业务载荷封装在 **`p.p.rlQW45Y`** （BYTE_ARRAY）内 |

> 层级要点： `params` 在 **`p.p.params`**； `r` 在 **`p.r`**；命令名在 **`p.c`**； `a` / `c` 在 **顶层**。

**外层控制字段语义**：

| 字段  | 位置  | 观测  | 说明  |
| --- | --- | --- | --- |
| `a` | 顶层  | SHORT，逐命令 **递增** | 请求序号/计数（响应侧亦带 `a` ） |
| `c` | 顶层  | BYTE，观测 `1` / `0` | 通道/类型标记（ `0` = 控制类，如握手/心跳） |
| `p.r` | `p` 下 | INT，观测 `-1` | 业务请求的返回码占位（ `-1` = 不等待/由命令自身表达结果） |
| `p.p.c` | `p.p` 下 | 字符串 | **命令名** （如 `cmd.ping` 、 `login.dataconfig` ） |

* * *

## 2\. 载荷编码（SFS2X 二进制）

### 2.1 编码表

| 记号  | 含义  |
| --- | --- |
| `>` | **大端（网络序）**——多字节整数高位在前 |
| `H` | 2 字节 **无符号** （0–65535） |
| `i` | 4 字节 **有符号** |
| `b` / `h` / `q` | 1/2/8 字节有符号 |
| `f` / `d` | 4/8 字节浮点 |

### 2.2 类型表（本项目实际使用 + 补齐项）

**帧 `[3]` （= `body[0]` ）:**

| tag | 类型  | 「编码」含义 | 实测  |
| --- | --- | --- | --- |
| `0x00` | NULL | **无负载**——tag 后 **没有字节** | `00` |
| `0x01` | BOOL | **1 B** （0/1） | `01 01` |
| `0x02` | BYTE | **1 B** `>b` | `02 fb` （= -5） |
| `0x03` | SHORT | **2 B** `>h` | `03 01 02` （= 258） |
| `0x04` | INT | **4 B** `>i` | `04 00 00 01 02` （= 258） |
| `0x05` | LONG | **8 B** `>q` | `05 00×6 01 02` |
| `0x06` / `0x07` | FLOAT/DOUBLE | **4 / 8 B** 浮点 | `06 3f c0 00 00` （1.5） |
| `0x08` | UTF_STRING | **`>H` 长度 + UTF-8 字节** | `08 00 04 67 61 6d 65` （"game"） |
| **`0x0A`** | BYTE_ARRAY | **`>i` （4 B）长度 + 字节** ★ | `0a 00 00 00 02 01 02` |
| `0x09/0x0B–0x0F` | 定宽数组 | **`>H` 个数 + 定宽元素** （1/2/4/8/4/8 B） | `0c 00 02 00 00 00 01 00 00 01 02` |
| `0x10` | UTF_STRING_ARRAY | **`>H` 个数 + 每项（ `>H` 长度+UTF-8）** | `10 00 02 00 01 61 00 02 62 62` |
| `0x11` | ARRAY | **`>H` 个数 + 每项【自带 tag】** ★ | `11 00 02 04 00 00 00 07 03 00 01` |
| `0x12` | OBJECT | **`>H` 字段数 + 每字段「 `>H` 键名长度 + 键名 + 值(自带 tag)」** | `12 00 01 00 01 61 04 00 00 00 01` |

### 2.3 逐字节读一遍 OBJECT { a: INT 1 }

```java
12 00 01 00 01 61 04 00 00 00 01
│  └─┬─┘ └─┬─┘ │  │  └───┬────┘
│    │     │   │  │      └ 值 4B (>i) = 1
│    │     │   │  └ 值 tag INT(0x04)
│    │     │   └ 键名 'a'
│    │     └ 键名长度 (>H) = 1
│    └ 字段数 (>H) = 1
└ tag OBJECT(0x12)
```

### 2.4 登录请求字段规范

-   **54 节点 = 51 叶子 + 3 容器** （ `p` 、 `p.p` 、 `p.p.device_info` ）
-   叶子 tag 分布： `{UTF_STRING: 44, INT: 5, SHORT: 1, BYTE: 1}`
-   规范指纹： `sha256 = 74a9d4c411d5a116a5fc1140be24a3e21b17565d32e3863a2e7f620e5314c16f`
    -   把 `LOGIN_SPEC` 的 **54 个节点** 各写成一行 `路径|tag|是否容器` ，用换行拼成 **1004 字节** 文本，再取 SHA-256。
    -   规范指纹 = 登录请求「结构规范」的 SHA-256 摘要，当硬门禁用。
-   **顺序即线上顺序**；两份样本的（路径,类型）序列 **完全一致**

**握手响应字段（ `flags=0x80` ，体 77 B）**：

| 字段  | 观测值 | 说明  |
| --- | --- | --- |
| `p.ct` | `1000001` | 与历史逐字节相同 ⇒ 疑为 **协议常量** |
| `p.ms` | `1000000` | 同上（非当前时间；跨会话不变） |
| `p.tk` | 32 hex | **会话令牌**，每次握手都不同（唯一逐字节差异项） |
| `a` / `c` | `0` / `0` | 控制类标记 |

**登录响应的 `p.p.id` 结构（ `P_N` ）**：

```toml
p.p.id = "<32 hex P>_<十进制 N>"         # 例 b7084d4a04d5a98787801c63d9faa60f_41
key    = lowerhex(MD5(P))                # 用 "_" 之前那段
# N 被解读为索引/轮次标记；本项目已验证"用 P 计算 key"成立，N 的具体语义未使用
```

* * *

## 3\. 采集轮次：哪一轮证明了什么

> **轮次命名对齐（与《逆向.md》一致）**： `core_*` = 动作抓包； `P2/P3…` = Frida 实验轮次；  
> `RUN-001/RUN-002` = 脱离原始 APK 的 PoC 运行； `L1–L3/S0/S5a` = 工具通道与候选点门禁轮。  
> 下表按 **协议要素** 重排，只保留与协议结论直接相关的轮次。

| 轮次/素材 | 内容  | **证明了什么** | 判据  |
| --- | --- | --- | --- |
| `sess_full2` 等早期会话 | 原始请求/响应 | **`sig` 规则** （ `MD5(U + t + K)` ） | 复算 **5/5** |
| `runs_p3/*/nd_*.json` （45 条） | Frida 抓取的 **内层明文** （ `in_hex` ） | **内层 SFS 编解码** （含 NULL/数组补齐后仍成立） | 解码+重编码 **逐字节一致 45/45** |
| `xxx10516` （p17/p18 等） | 完整登录握手 PCAP | **选址** （host 集合 / port 段 / steps 顺序） | 已解释部分通过（组合规则未闭合 ⇒ 维持 PARTIAL） |
| `xxx10516` API 证书 | `base.apk` → `META-INF/BNDLTOOL.RSA` → DER 433 B | **`signCode` 来源与算法** | 复算 = 样本 ✓ |
| `xxx10516` / `p5` | 登录请求明文 1358 B | **登录请求体可逐字段重建** | 两轮 **逐字节一致** |
| `xxx10516` | 登录响应 `p.p.id` | **会话密钥来源** （ `key = lowerhex(MD5(P))` ） | `params` 解密 **96/96** |
| `p5` | 登录 **前** 段的 `params` | **密钥切换时序** （旧 key ⇒ 解不开，属 `PREVIOUS_KEY_MISSING` ） | 前段失败 / 后段 126 成功 ⇒ 反向印证 |
| `xxx10516` / `p5` | 全部入站帧（120+119）+ 153 个 `rlQW45Y` 内层 | **`newbasekey` / `baseActiveKey` 非服务端下发** | 搜索 **0 命中** |
| `xxx10516` / `p5` + 45 条原始命令 | 字段值 | **业务命令 `newbasekey` 规则** （ `_xxx_ + cmdBaseTime + 固定串` ） | **66/66** |
| 上述全部 | —   | **入站解码链**： `XOR(key,相位0) → zlib → SFS` | **152/152 帧** （含曾失败的单帧） |

> **"0 命中 ≠ 否证"** 的用法：入站搜索 0 命中只能说明 **这两份样本的全量入站帧** 中不含该字段名，故判定为 **客户端生成** （而非服务端下发）。

* * *

## 4\. 字段来源分类（51 叶子）

| 类别  | 数量  | 字段（示例） | 处置  |
| --- | --- | --- | --- |
| **GEN** （已定位生成规则） | **5** | `signCode` 、 `SecurityCode` 、 `cc` 、 **`newbasekey`**、 **`baseActiveKey`** | 可离线复算 |
| **GEN_LIMITED** | 1   | `_xxx_` | 需外部种子（ `seed_rem` ） |
| **EXT_MISSING** | 1   | `buildCode` | 外部必填（两条已知写入路径，成员来源未定位） |
| **EXT_DEVICE** | 13  | `deviceId` 、 `gaid` 、 `parseRegisterId` 、 `device_info.*` | 外部提供（设备绑定） |
| **EXT_ACCOUNT** | 7   | `gameUid` 、 `un` 、 `zn` 、 `uuid` 、 `serverId` 、 `gmUid` 、 `pw` | 外部提供（账号绑定，原文不入档） |
| **EXT_SESSION** | 1   | `cmdBaseTime` | 服务器同步时间（机制已定，取值外部） |
| **CONST** | 23  | 版本/渠道/区域/语言/平台类 | 常量  |
| **合计** | **51** |     |     |

**外部必填（实现时由调用者提供）**： `buildCode` 、设备值、账号值、 `cmdBaseTime` 、 `seed_rem` （ `_xxx_` 用）。

* * *

## 5\. 字段算法：数据流转图 + 伪代码 + 汇编依据

**依据分级（全文统一）**

| 级别  | 含义  |
| --- | --- |
| 🟢 **反编译已定位** | 有 **函数名 + 地址 + 关键指令**，且复算通过 |
| 🟡 **公式 + 复算验收** | 公式经多轮样本逐值复算通过，但 **本次未附反编译片段** |

> 说明：伪代码 **以「已验收的实现」为准确层** （ `xxx_ref.py` ， `--verify` 11 项 ALL PASS），  
> 并在每节标注其 **汇编对应**。标 🟡 者表示我 **没有** 把反编译逐条贴出，而非"没有函数"。

### 5.1 sig（请求签名）🟢

U = 请求 URL（含 uuid）

拼接 U + t + K

t = 时间戳字符串

K = 「@z4LugUwrDN0MqOJtzmHPK7Ss-k4taAUOZh1M3Yu9」（libgame.so 内常量）

MD5（16B 摘要）

小写 hex 展开（32 字符）

sig

**伪代码**

```toml
sig = lowerhex( MD5( U + t + K ) )
K   = "@z4LugUwrDN0MqOJtzmHPK7Ss-k4taAUOZh1M3Yu9"      # 41 字符，从 libgame.so 提取
```

**汇编依据**

| 环节  | 函数/地址 | 证据  | 验收  |
| --- | --- | --- | --- |
| MD5 完成 | **`sub_16AD114`** | `sub_16ACB58` （final/padding）+ `sub_16ACC64(16, a1+88, out)` ⇒ 取 16B 摘要 | —   |
| **小写 hex 展开** | **`sub_16ACC64(n16, bytes, out)`** | 按 `0123456789abcdef` **逐字节高/低位展开**，输出 `2*n16` 字符 ⇒ **确认小写** | —   |
| 常量 `K` | `libgame.so` 内字符串 | 提取后复算命中 | **5/5** |

### 5.2 signCode（APK 签名派生）🟢

APK PackageInfo.signatures 首项  
→ certDER（433 B）

Arrays.hashCode（byte 数组）  
h = 31*h + (signed)b

lowerhex(certDER)

「%x.」 % h + 「.」 + lowerhex(certDER)

MD5

signCode（32 hex）

**伪代码** （对应 `xxx_ref.sign_code_apk` ）

```powershell
h = 1
for b in certDER:                      # b 为【有符号】字节
    h = (31 * h + (b if b < 128 else b - 256)) & 0xFFFFFFFF
signCode = lowerhex( MD5( ("%x." % h) + certDER.hex() ) )
```

**汇编依据**

| 环节  | 函数/地址 | 证据  | 验收  |
| --- | --- | --- | --- |
| 写入者 | **`Java_org_cocos2dx_ext_Native_nativeAPKCode`** | 登录组装点把该值取到请求里 | —   |
| MD5 update / final | **`sub_16AC870`** / **`sub_16AD114`** | `0x16ad458 BL sub_16AC870` 、 `0x16ad464 BL sub_16AD114` 、 `0x16ad468 BL sub_2C80550` | —   |
| 取配置 | `sub_2C80550` （配置层单例，getter `vtable+0x20` ） | 键 **`theSignCode`** | —   |
| 结果  | —   | `base.apk` 的 `BNDLTOOL.RSA` 证书（433 B）⇒ **`df0b8b7ab5a75e84f8f7cfccd0a5d165`** （与登录样本一致） | **✅ 复算命中** |

### 5.3 SecurityCode 🟡

cmdBaseTime

拼接 cmdBaseTime + SEC_CONST + game_uid

SEC_CONST = e01684719c1bec876c10bb124a6d65aa（32 字符，登录组装点内常量）

game_uid

MD5

SecurityCode（32 hex）

**伪代码**

```
SecurityCode = lowerhex( MD5( cmdBaseTime + "e01684719c1bec876c10bb124a6d65aa" + game_uid ) )
```

**汇编依据（🟡：常量位置已定位，具体计算函数未贴）**

| 环节  | 证据  |
| --- | --- |
| 常量  | `SEC_CONST` 位于 **登录组装点** 上下文（ `sub_B330EC` 内常量） |
| 写入调用 | `sub_2CD93EC(obj, "<键>")` 从对象按键取值写入请求 |
| 验收  | 固定向量 + 从 PCAP 重新提取 **2/2** 通过 |

### 5.4 cc 🟡

CC_CONST = 25b0580e19f1c508dd1cda2a358204e0

拼接四段

getVersionName()  
JNI org/cocos2dx/ext/Device.getVersionName

cmdBaseTime

game_uid

MD5

cc（32 hex）

**伪代码**

```
cc = lowerhex( MD5( "25b0580e19f1c508dd1cda2a358204e0" + getVersionName() + cmdBaseTime + game_uid ) )
```

**汇编依据（🟡）**

| 环节  | 证据  |
| --- | --- |
| `getVersionName()` | JNI `org/cocos2dx/ext/Device.getVersionName()` ； **取值与样本 `appVersion` 同值** |
| 验收  | 向量 + PCAP **2/2** （ `12.05.0` 轮： `6361c7b0…` / `fedd8d58…` ） |

### 5.5 newbasekey 🟢（两条链：登录 / 业务命令）

业务命令链

登录链

命令对象（已写入字段）

遍历容器 a1+56  
节点存【字段名】池索引

sub_2CD4428(池, idx) → 字段名

排除键名 newbasekey

按字段名 UTF-8 字节序排序  
sub_9631A4 / sub_96067C(比较器)

sub_2CD2AC0 按键回查【字段值】  
\__String 原文 / \__Integer %d / CCBoolean true|false

顺序拼接

追加 NBB_CONST（32 字符）

MD5 → 小写 hex

newbasekey

内层明文 {\_xxx\_, cmdBaseTime}

按键名序拼接 + NBB_CONST

**伪代码**

```python
# 登录链（哈希时点的直接 p.p 标量字段，排除 newbasekey / region）
keys  = sorted(字段名, key=utf8_bytes, 排除 "newbasekey")
src   = "".join(value_text(fields[k]) for k in keys) + "2FdVk1+1PKAesqBfgKtv/rnW7hiYFcA="
newbasekey = lowerhex(MD5(src))

# 业务命令链（心跳等）
newbasekey = lowerhex(MD5(_xxx_ + cmdBaseTime + "2FdVk1+1PKAesqBfgKtv/rnW7hiYFcA="))

value_text: bool → "true"/"false"；str → 原文；int → 十进制
```

**汇编依据** （本会话逐函数核过）

| 环节  | 函数  | 证据  |
| --- | --- | --- |
| 调用者 | **`sub_1625B54`** | 组装登录命令后调用 `sub_A52748` ；随后 `sub_1625780` → Java `NetClientManager.login` |
| **主函数** | **`sub_A52748`** | 遍历 `a1+56` 对象树； `*(_DWORD*)v4` = **索引** |
| 池取字符串 | **`sub_2CD4428(pool, idx)`** | `*(char**)(*a1 + 8*idx)` ；越界返回空 `&cond_` |
| 节点构造 | **`sub_2CD5E1C`** | `idx = sub_2CD5964(池, key)` 写入 `node[0]` |
| **池 intern** | **`sub_2CD5964`** | `pthread_mutex_lock` + 分桶 + `strcpy` ； **索引 = `(a1[1]-\*a1)>>3`** （首次 intern 时元素数） |
| 哈希  | **`sub_2CD6514`** | **Jenkins `hashlittle`**：常量 **`0x9E3779B9`** + `switch(len)` 尾部逐字节 `<<24/16/8` |
| 按键回查值 | **`sub_2CD2AC0`** | `__String` 原文 / `__Integer` `%d` / `CCBoolean` \`true |
| **排序** | **`sub_9631A4`** | `std::sort` ；比较器 **`sub_96067C`** = `std::string` `<` （ `memcmp` + 长度） |
| 固定串 | `0x2f9f2e0` | `"2FdVk1+1PKAesqBfgKtv/rnW7hiYFcA="` （**32 字符**） |
| 验收  | —   | 原始命令 **45/45** + 登录 PCAP **2/2** + 业务命令 **66/66** |

### 5.6 baseActiveKey 🟢

cmdBaseTime

拼接（样本 40 B）

字面量 「xxx」

game_uid

pf（渠道，如 market_global）

AES-128-ECB  
key = gw3#2NfklQ=R-w1v

PKCS#7 填充 → 48 B

Base64

64 字符（无 '='）

**伪代码**

```toml
plain = cmdBaseTime + "xxx" + game_uid + pf          # 40 B
ct    = AES128_ECB_PKCS7(plain, key="gw3#2NfklQ=R-w1v")   # 48 B
baseActiveKey = base64(ct)                            # 64 字符
```

**汇编依据**

| 环节  | 函数  | 证据  |
| --- | --- | --- |
| 唯一写入点 | **`sub_9D1CDC`** | 该字段的全部写入集中于此（静态核过） |
| 验收  | —   | **2/2** 逐字节复算；观测印证：两份值 **仅前 16 字符（首个 AES 块）不同** |

### 5.7 会话密钥 key 与请求加密 params 🟢（部分）

登录响应 p.p.id = 「P_N」

取「\_」前段 P

sub_16ACB10(P) → sub_16AD114

MD5(P) → 16 B

小写 hex → 32 字符 ASCII ⇒ key

内层明文（SFS）

params_i = plain_i XOR key\_(i mod 32)

params（BYTE_ARRAY）

**伪代码**

```
P   = login_resp["p.p.id"].split("_")[0]
key = lowerhex( MD5(P) )                      # 32 个 ASCII 字符
params[i] = plain[i] XOR key[i % 32]
```

**汇编依据**

| 环节  | 函数/地址 | 证据  | 验收  |
| --- | --- | --- | --- |
| MD5(P) | **`f22000 BL sub_16ACB10(X26, P)`** → **`f22018 BL sub_16AD114`** | 直接推出 **`MD5(P)`** | —   |
| 时序  | —   | 含 `p.p.id` 的 **登录响应之后** 才激活；此前为 `PREVIOUS_KEY_MISSING` | `xxx10516` **96/96**； `p5` 后段成功、前段为旧 key |
| 发送侧 | `sub_1626834` （ `NetClientAndroid::send` ） | native 发送入口； `0x1626844 = +0x10` （越过入口 `adrp` ，P7 观察点） | —   |

### 5.8 入站业务载荷 rlQW45Y 🟡

s2c 帧体

zlib.inflate → SFS 外层

取 p.p.rlQW45Y（BYTE_ARRAY）

XOR(key, 相位 0)

zlib.inflate

SFS 内层（业务字段）

**伪代码**

```toml
outer = zlib_inflate(frame_body)              # 外层帧体是 zlib
cv    = outer["p.p.rlQW45Y"]                  # BYTE_ARRAY
plain = bytes(cv[i] XOR key[i % 32])          # 同一 key，相位 0
inner = sfs_decode( zlib_inflate(plain) )
```

**汇编依据（🟡）**

| 环节  | 证据  |
| --- | --- |
| 容器字段 | `p.p.rlQW45Y` （BYTE_ARRAY，实测 **8974 B** ⇒ 内层 **2719 字段**） |
| 解码链 | 由 **样本 + 实现** 验证： **152/152 帧** 全部解出 |
| 曾失败单帧 | 根因是 **解码器缺 `NULL(0x00)`**，补齐后通过 |

### 5.9 \_xxx\_ 与 cmdBaseTime 🟡

cmdBaseTime

\*(a1+7120) + time(nullptr) − \*(a1+7128) + 3600×\*(a1+7136)

%ld

\_xxx\_

seed_rem（该轮初始化时刻，外部）

1,000,000 × seed_rem

count（同轮内逐命令自增）

\+ count

\_xxx\_ 十进制串

**伪代码**

```toml
_xxx_       = 1_000_000 * seed_rem + count        # 同轮内逐命令 +1（观测 …000001 → …000087）
cmdBaseTime = "%ld" % ( *(a1+7120) + time(NULL) - *(a1+7128) + 3600 * *(a1+7136) )
```

**汇编依据（🟡）**

| 环节  | 证据  |
| --- | --- |
| 所在函数 | **`sub_9DAAE8`** （请求门面 `CommandBase` ）：同函数内字符串含 `cmdBaseTime` / `_xxx_` / `%.f` / `entryIndex` |
| 语义  | 早期记录中标注为「**未赋予语义**」；后经 **采样拟合** 得 `1e6×seed_rem+count` （**53 条观测**） |
| 边界  | `seed_rem` 依赖该轮初始化时刻 ⇒ **不可从零计算** |

### 5.10 全局输入/输出速查

| 字段  | 输入  | 输出  | 级别  |
| --- | --- | --- | --- |
| `sig` | `U` 、 `t` 、常量 `K` | 32 hex | 🟢  |
| `signCode` | APK `certDER` | 32 hex | 🟢  |
| `SecurityCode` | `cmdBaseTime` 、 `game_uid` | 32 hex | 🟡  |
| `cc` | `getVersionName()` 、 `cmdBaseTime` 、 `game_uid` | 32 hex | 🟡  |
| `newbasekey` （登录） | 哈希时点直接 `p.p` 标量字段（排除自身与 `region` ） | 32 hex | 🟢  |
| `newbasekey` （业务） | `_xxx_` 、 `cmdBaseTime` | 32 hex | 🟢  |
| `baseActiveKey` | `cmdBaseTime` 、 `game_uid` 、 `pf` | 64 字符 | 🟢  |
| `key` | 登录响应 `p.p.id` 前段 `P` | 32 ASCII | 🟢  |
| `params` | 内层明文、 `key` | BYTE_ARRAY | 🟢  |
| `rlQW45Y` 内层 | `key` 、外层载荷 | 业务字段树 | 🟡  |
| `_xxx_` | `seed_rem` 、 `count` | 十进制串 | 🟡  |
| `cmdBaseTime` | 服务器同步时间 + 三个内部偏移 | 十进制串 | 🟡  |

## 6\. 闭环过程（如何一步步闭合）

PCAP 抓包（:10516 明文）

帧切分 flags/len/body

识别两条消息族  
登录明文 / 业务加密

登录 51 叶子逐字节重建

登录响应 p.p.id

key = MD5(P 前段)

业务请求 params 解密 96/96

入站 rlQW45Y  
XOR → zlib → SFS（152/152 帧）

字段生成器闭合  
signCode / SecurityCode / cc / newbasekey / baseActiveKey

11 项验收 ALL PASS

冻结基线 tag

最小 POC E0–E4

**逐步判据（含失败收敛）**：

| 步   | 关键判据 | 转折点 |
| --- | --- | --- |
| 帧解析 | 45/45 逐字节往返 | 补齐 `NULL(0x00)` 与数组 `0x09/0x0B–0x10` （原判失败实为 **解码器缺类型**） |
| 字段重建 | 两轮 1358 B 全等 | 修 `gmLogin` 数值取值 bug（曾把 tag 当值） |
| 密钥  | 96/96 解密 | 发现 `p.p.id` 在 **s2c 连接**、 `params` 在 **c2s 连接** ⇒ 须合并方向 |
| `newbasekey` | 2/2 + 45/45 + 66/66 | 三次误判收敛：① 把池中 **字段名** 当值；② 固定串长度 23→ **32**；③ **哈希时点** 字段集（多算了后加的 `region` ） |
| `baseActiveKey` | 2/2 | 旧结论"输入 14 B（包名）"系 **把相邻临时变量错连**；实际 `cmdBaseTime+"xxx"+game_uid+pf` = **40 B** ⇒ 48 B 密文 ⇒ 64 字符，自洽 |
| 入站解码 | 152/152 | 单帧失败根因 = 解码器缺 `NULL` 类型（非密钥/分片） |

* * *

## 7\. 冻结基线

| 项   | 值   |
| --- | --- |
| **git tag** | `xxx-stage6-poc-baseline-v1` （附注 tag，指向 `c713260` ） |
| **参考实现** | `osb_hook_driver/tools/xxx_ref.py` （sha256 `a6466287…` ） |
| **构造器** | `xxx_build_login.py` （sha256 `430260a5…` ；SPEC 硬门禁 `74a9d4c4…` ） |
| **POC** | `xxx_offline_poc.py` |
| **验收（全退码 0）** | `xxx_ref --verify` **11 项 ALL PASS**； `xxx_build_login --verify` ； `--e0` 11 项； `--selftest-runpath` 38 项； `--replay` （发送字节与证据逐字节一致） |
| **金样本** | `xxx10516.pcap` md5 `80ca00e0…` ； `p5.pcap` md5 `e5baeeb9…` |

* * *

## 8\. 最小 POC（E0–E4）与门禁

### 8.1 目标与范围（用户收紧）

> **单账号、单版本、单服务器的一次性实验性脱机验证；通过后才进入工程化。**  
> 不做：多账号/批量、重试/重连/容错、通用抽象、跨版本兼容、自动有状态业务操作。

### 8.2 门禁定义

| 门禁  | 判据（**不靠猜**） |
| --- | --- |
| **E0** | 离线预检 11 项：① **不建立连接（静态断言）** ②握手体与历史一致 ③两份金样本逐字节重建 ④登录响应可解且含 `p.p.id` ⑤ `params` 解密链 ⑥ **key 激活时序** （ `ID_RESP` 早于 `PARAMS_REQ` ）⑦心跳配对规则（按已确认字段）⑧SPEC 硬门禁 ⑨输入完整性 ⑩ **显式输入与公式一致（不覆盖）** ⑪业务命令 `newbasekey` 规则 |
| **E1** | **完整解码** 握手响应且含 `p.ct` / `p.ms` / `p.tk` （**非仅看头部长度**） |
| **E2** | 登录响应 **核对目标账号与服务区** + 无 `error` / `*.err` 字段 |
| **E3** | `init` 载荷 **含目标账号 + 初始化业务字段** （有效字段 ≥20）⇒ **仅 `{success:true}` 不通过**； **等待期发送次数必须为 0** |
| **E4** | **三次心跳各自配对** （命令名 `cmd.ping` 匹配）； **业务 push 只存证、不计配对、不判失败**；超时/断流即停 |

### 8.3 安全默认（全部在建立连接前判定）

```
--run 需同时满足：--allow-network → --i-understand-risk → --values → --save
（缺少任一即拒绝；replay 为纯离线，不建连）
```

### 8.4 实验结果

| 运行  | 结果  |
| --- | --- |
| **RUN-001** | E0/E1/E2 PASS； **E3 FAIL（判据过窄）**；E4 未执行 ⇒ **PARTIAL** |
| **RUN-002** | E0/E1/E2/ **E3 PASS**； **E4 = 心跳配对 3/3** （ `push.server.action` 正确跳过）； **程序异常退出（ `ok4` NameError，退出码 5）** ⇒ E4 结论来自 **证据复判** |
| **协议实验** | ★ **PASS_OBSERVED** （登录、初始化、三次心跳窗口内会话保持成立； **限此次账号/版本/服务器**） |
| **离线 replay** | 用 RUN-002 收发字节 + 假 socket 跑完整 `run()` ： **退码 0**、E4 记录 3/3、正常关闭（**不新增联网证明**） |

### 8.5 replay 的两条保护（Review 后加固）

| 编号  | 风险  | 处置  |
| --- | --- | --- |
| **P1** | 可覆盖原始证据 | 运行前拒绝 `--save` 与证据/输入 **同路径或别名** （ `realpath` + `samefile` ）⇒ 实测退码 1 |
| **P2** | 不校验发送字节 | `sendall` 与证据 **tx 序列逐字节比对**；不一致 ⇒ **最终退码 6**，并把 `{tx_consistent, flow_rc, final_rc, mismatch}` 写入日志； **明确声明** 该情形下 replay **只证明流程收口**，不作发送一致性证明 |

* * *

## 9\. 未闭合 / 外推边界（GAP）

| GAP | 说明  |
| --- | --- |
| `buildCode` | 两条已知写入路径（命令注册 `"105294"` / `ParseServerList` ），成员来源未定位 ⇒ 外部必填 |
| `p5` **旧 key** | 对应登录响应不在抓包窗口内 ⇒ 不可得（不影响结论） |
| **服务端风控/接受性** | 仅 2 次实验、1 账号； **未** 验证多账号、跨版本、长期稳定性、封禁策略 |
| `_xxx_` 种子 | `seed_rem` 依赖该轮初始化时刻 ⇒ 不可从零计算 |
| 选址组合规则 | 策略笛卡尔积 ≠ 实测次数 ⇒ 维持 PARTIAL |
| **证明范围** | replay 仅证流程收口； `PASS_OBSERVED` 是 **观测性** 结论， **非** 形式化证明 |

* * *

## 10\. 复现方法

```bash
cd osb_hook_driver/tools

# ① 离线验收（不联网）
python3 xxx_ref.py --verify              # 期望 11 项 ALL PASS，退码 0
python3 xxx_build_login.py --verify      # 硬门禁 + 两轮逐字节 + 缺项拒绝 + 逐字段篡改
python3 xxx_offline_poc.py --e0          # E0 11 项
python3 xxx_offline_poc.py --selftest-runpath   # 38 项反例

# ② 离线 replay（用已有证据，不建连，校验发送字节一致）
python3 xxx_offline_poc.py --replay RUN-002.json --values INPUT.json --save OUT.json

# ③ 联网实验（需显式授权；含真实账号，风险不可逆）
python3 xxx_offline_poc.py --run --allow-network --i-understand-risk \
        --values INPUT.json --host HOST --port 10516 --save RUN-00N.json
```

* * *

## 11\. 与《逆向.md》的交叉引用

| 本文需要的输入 | 出处（《逆向.md》/仓库） |
| --- | --- |
| 采集环境、Frida/IDA/JADX 工具链、libpcap/tcpdump 构建 | **《逆向.md》** 「分析对象和环境」「逆向工具」「构建准备」 |
| 15 轮动作抓包、L1–L3/S0/S5a 实验轮次与 0 命中记录 | **《逆向.md》** 「分析过程和实验轮次」 |
| 证据落盘位置与命名 | **《逆向.md》** 「证据放在哪里」 |
| `params` 生成链静态定位、逐轮记录与门禁 | 仓库 `docs/plans/xxx-params生成链静态定位-2026-09-26.md` 、 `xxx-params生成链逐轮记录与门禁-2026-09-26.md` |
| 两生成器来源与独立复算 | 仓库 `docs/plans/xxx-阶段6-newbasekey与baseActiveKey来源-2026-09-28.md` |
| 阶段 6 归档（基线、POC、门禁、实验记录） | 仓库 `docs/plans/xxx-阶段6-归档-两生成器闭合-2026-09-28.md` |

> 两份文档 **互补不重叠**：逆向文档回答「**怎么拿到、怎么定位**」，本文回答「**协议长什么样、字段怎么算、怎么验证**」。

## 12\. 附录

### 11.1 图表

服务器-10516 客户端复现 服务器-10516 客户端复现 握手（54B，p.p 含 bin/cl/api） 握手响应（77B，p.ct/p.ms/p.tk） 登录请求（1358B 明文，51 叶子） 登录响应（含 p.p.id）⇒ 激活 key = MD5(P 前段) init（rlQW45Y → XOR/zlib/SFS，2719 字段） cmd.ping（\_xxx\_+1，newbasekey = MD5(\_xxx\_+cmdBaseTime+FIX)） cmd.ping（64B）← 配对 1 push.server.action（107B）← 业务帧，跳过不计配对 cmd.ping … 配对 2 / 3

### 11.2 术语

| 术语  | 含义  |
| --- | --- |
| `PASS_OBSERVED` | 在 **现有样本/实验** 范围内观测成立（非形式化证明，不外推） |
| `flow_rc` / `final_rc` | replay 中"流程能否结束"与"含发送一致性校验后的最终退码" |
| `PREVIOUS_KEY_MISSING` | 该帧所用的旧会话密钥不在抓包窗口内（不计算法失败） |
| `rlQW45Y` | 入站业务载荷容器字段名（BYTE_ARRAY） |

### 11.3 一句话结论

> 协议的 **传输与编码层** （帧、SFS2X、zlib、XOR 会话密钥）已完全明确；  
> **字段层** 中 `signCode` / `SecurityCode` / `cc` / `newbasekey` / `baseActiveKey` 五类生成规则 **已闭合且可离线复算**；  
> 剩余 GAP 集中于 **`buildCode` 来源**、 **跨账号/版本外推**、 **服务端风控**。  
> 最小 POC 在两次真实联网实验中达成 **E0–E4 全通过（协议实验 PASS_OBSERVED）**，  
> 并已冻结为基线 `xxx-stage6-poc-baseline-v1` 。

\__EOF\_\_

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/431189b138cb09bc.webp)](https://github.com/YangLuchao/img_host/raw/master/20230418/WechatIMG1940.rl80yvyvkcw.webp)

-   **本文作者：** [ylc0x01](https://www.cnblogs.com/ylc0x01)
-   **本文链接：** [https://www.cnblogs.com/ylc0x01/p/23179163](https://www.cnblogs.com/ylc0x01/p/23179163)
-   **关于博主：** 开盾构机的开发。
-   **版权声明：** 随便用。
-   **声援博主：** 学识浅薄，文笔垃圾，思维混乱，内容轻浮。有不足之处恳请各位不吝赐教，跪谢。

posted @ [ylc0x01](https://www.cnblogs.com/ylc0x01) 阅读(72) 评论(0) 收藏
