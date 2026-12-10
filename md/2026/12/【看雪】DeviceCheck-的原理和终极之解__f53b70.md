---
title: 【看雪】DeviceCheck 的原理和终极之解
source: https://bbs.kanxue.com/thread-293841.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-10T09:10:23+08:00
trace_id: e22b315a-d0c6-4db8-91c4-d4122dd8f5c7
content_hash: 64bc1452f86d598d969c0076eb63e7b58ced723e2f27310ad71afcbe0466bf33
status: synced
tags:
  - 看雪
  - iOS逆向
  - 协议分析
series: null
feed_source: 看雪·iOS安全
ai_summary: DeviceCheck token 由“设备证书链签发 + 外层 ECDH/HKDF/AES-GCM 封包”两段流程组成；证书链可缓存复用，但每次外层加密都用新临时密钥，故 token 通常不同。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43275244-d011-810f-8bcb-c31b45cde427
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> DeviceCheck token 由“设备证书链签发 + 外层 ECDH/HKDF/AES-GCM 封包”两段流程组成；证书链可缓存复用，但每次外层加密都用新临时密钥，故 token 通常不同。
> 
> - **两套密钥：** 证书用身份参考密钥（RK，AppleKeyStore token 管理，默认 256 位 EC），token 加密用一次性 AKS 临时密钥；二者不可混为一谈。
> - **证书缓存：** 钥匙串项 `2bit-identity-rk/-combined/-monotonic-clock/...`；叶子证书有效期已消耗 ≥90% 才尝试更新，部分失败可回退旧缓存。请求有效期 262080–525600 秒（约 3–6 天）。
> - **签发链路：** DeviceIdentity → `com.apple.mobileactivationd` 的 XPC（传 `kSecAttrTokenOID` blob，非裸私钥）→ BAA 请求（`RKCertification`/`RKProperties`/`RKPropertiesSignature`，ECDSA-SHA256 签名覆盖序列化属性字节）→ `https://humb.apple.com/humbug/baa`，用 `BAAUCRTRootCA.pem` 校验，ServerDate 取自 HTTP `Date` 头。收集设备字符串不足以复现，仍需 SIK/UIK/UCRT attestation。
> - **加密参数：** P-256 ECDH → HKDF-SHA256（salt/info 空，输出 44 字节 = 32B key + 12B IV）→ AES-256-GCM（空 AAD，16B tag）。明文 = 65B 临时公钥 + 8B double 时间戳 + 4B 链长 + 4B AppID 长 + PEM 链 + UTF-8 AppID，总长 81+N+M，小端无填充。
> - **封包格式：** `版本(2) | tag(16) | 服务端公钥(65) | 临时公钥(65) | 密文长度(4) | 密文`，总长 235+N+M；tag 置于头部、IV 不存储需重派生。本地 Python 实现仅验证内部一致，不等于真机逐字节一致或 Apple 接受。

DeviceCheck token 的生成涉及两条相互衔接的流程：系统先获取与设备身份相关的证书链，再将证书链、应用标识和时间戳封装为加密数据。

其中，证书链可以缓存复用；外层加密则会创建新的临时密钥。因此，即使应用标识和证书链相同，两次生成的 token 通常也不同。

> 本文基于一份 iOS dyld cache 中的 DeviceCheckInternal、DeviceIdentity，以及单独的 mobileactivationd 样本进行静态分析。结论限于这些样本，不代表所有 iOS 版本；网络签发与服务器验收行为没有经过在线验证。两份样本均出现 MobileActivation-834.100.27，但尚未证明属于完全相同的系统构建。

## 阅读说明

文中的代码分为三类，分别在片段前标注：

-   **反编译摘录**：保留 IDA 输出的调用和变量名；它不是 Apple 发布的源代码，类型也可能有推断误差。
-   **整理后的伪代码**：根据反编译结果重命名变量，省略日志、引用计数和部分失败分支，用于解释数据流，不是可直接编译的完整实现。
-   **Python 实现摘录**：取自本地实现或测试文件；片段依赖所在文件的导入、变量及辅助函数。

关键代码已直接嵌入正文，阅读文章无需访问作者的本地文件。文中设备字段仅展示字段名称，没有包含实际设备标识值。

## 一、整体结构

本次分析的核心入口是：

```objc
-[DCCertificateGenerator generateEncryptedCertificateChainWithCompletion:]
```

其内部可以分为两个阶段：

```
获取证书链
    │
    ├─ 检查本地缓存
    └─ 必要时通过系统服务请求签发
    ↓
得到 PEM 证书链和参考时间
    ↓
加入 clientAppID
    ↓
ECDH → HKDF-SHA256 → AES-256-GCM
    ↓
返回二进制 token
```

两个关键方法分别是：

```objc
_generateCertificateChainWithCompletion:
_encryptData:serverSyncedDate:error:
```

前者负责获取和整理证书，后者负责加密封包。 **证书使用的身份密钥，与加密 token 使用的临时密钥，是两套不同的密钥。**

### 代码：签发入口如何衔接

**反编译摘录**，来源： `dyld_evidence.txt` ，目标方法 `0x205524258` 。中间省略了 block 初始化的其他字段。

```cpp
v5 = objc_claimAutoreleasedReturnValue(
    +[DCCryptoUtilities identityCertificateOptions](
        &OBJC_CLASS___DCCryptoUtilities, "identityCertificateOptions"));

// v7 是捕获 self 和上层 completion 的 block。
v7[2] = __66__DCCertificateGenerator__generateCertificateChainWithCompletion___block_invoke;
j__DeviceIdentityIssueClientCertificateWithCompletion(a1: 0, a2: v5, a3: v7);
```

`v5` 是 options 字典， `v7` 是签发完成后的处理回调。第一个参数 `0` 表示没有指定回调队列；它并不是设备编号或加密密钥。这个入口把实际身份认证工作交给 DeviceIdentity，证书返回后才进入 PEM 整理和 token 加密。

## 二、证书链如何获取

`_generateCertificateChainWithCompletion:` 构造签发选项，然后调用私有接口：

```objc
DeviceIdentityIssueClientCertificateWithCompletion(
    callbackQueue,
    options,
    completion
);
```

DeviceCheck 传入的回调队列为 `NULL` ，由内部选择默认队列。

分析样本中的主要选项如下：

| 参数  | 内容  |
| --- | --- |
| `Validity` | 随机生成的请求有效期 |
| `KeychainLabel` | `2bit-identity` |
| `KeychainAccessGroup` | `2bit-identity` |
| `IgnoreExistingKeychainItems` | 默认关闭 |
| `OIDSToInclude` | `1.2.840.113635.100.10.1` |
| `scrtAttestation` | 依据 UCRT 支持情况选择 |
| `ReturnReferenceDate` | 开启  |

请求有效期的计算为：

```
Validity = 262080 + arc4random_uniform(263521)
```

对应 **262080～525600 秒，约 3.03～6.08 天**。这是客户端请求的有效期，实际有效期仍应读取最终证书。

当前样本的 UCRT 支持函数直接返回真，因此正常走 UCRT 路径。

### 代码：请求选项与有效期

**整理后的伪代码**，来源： `identityCertificateOptions` （ `0x205523768` ）及 `generateTTL` （ `0x2055239AC` ）。

```objc
uint32_t ttl = 262080 + arc4random_uniform(0x40561);
NSMutableDictionary *options = [@{
    @"Validity": @(ttl),
    @"scrtAttestation": @NO,
    @"KeychainLabel": @"2bit-identity",
    @"KeychainAccessGroup": @"2bit-identity",
    @"IgnoreExistingKeychainItems": @NO,
    @"OIDSToInclude": @[@"1.2.840.113635.100.10.1"]
} mutableCopy];

if (!DeviceIdentityUCRTAttestationSupported()) {
    options[@"scrtAttestation"] = @YES;
}
options[@"ReturnReferenceDate"] = @YES;
```

`arc4random_uniform` 的上界不包含在结果中，因此最大值是 `262080 + 263521 - 1` 。 `ReturnReferenceDate` 要求返回参考时间；它不是要求证书增加一个日期扩展。上述片段省略了内部构建允许的忽略缓存偏好项分支。

### 证书并非每次重新签发

DeviceIdentity 会先检查钥匙串中的参考密钥和证书缓存。主要缓存项包括：

```sql
2bit-identity-rk
2bit-identity-combined
2bit-identity-monotonic-clock
2bit-identity-server-timestamp
2bit-identity-rtc-reset-count
```

复用前会检查：

-   参考密钥是否符合要求。
-   叶子证书公钥是否与参考密钥匹配。
-   证书扩展是否符合请求的 OID。
-   叶子证书和中间证书是否有效。
-   缓存时间信息与 RTC 状态是否适合继续使用。

样本中，当叶子证书已消耗至少 **90% 的有效期** 时，会尝试更新。部分更新失败路径仍允许返回可用的旧缓存。

这意味着“生成新 token”与“签发新证书”不是同一件事。

### 代码：缓存更新阈值

**反编译摘录**，来源：DeviceIdentity 签发主 block（ `0x1CCFF569C` ）。

```cpp
v94 = j__SecCertificateNotValidAfter(a1: v220[3]);
v95 = j__SecCertificateNotValidBefore(a1: v220[3]);
objc_msgSend(v191[5], "timeIntervalSinceReferenceDate");
if (v96 - j__SecCertificateNotValidBefore(a1: v220[3])
    >= (v94 - v95) * 0.9) {
    // 后续分支尝试更新。
}
```

这里 `v220[3]` 是叶子证书， `v191[5]` 是选定的参考日期。反编译器将浮点返回值显示为 `v96` ；阅读时应将它理解为上一次日期调用返回的时间值。条件比较的是“已经过去的有效期”与“总有效期的 90%”，不是剩余有效期只有 90%。这个片段前面还有密钥、证书有效性和时钟状态检查，不能单独作为完整缓存判定。

## 三、设备身份和参考密钥

需要新证书时，DeviceIdentity 创建参考密钥，简称 RK。

其创建过程使用：

```
SecKeyCreateRandomKey
    ├─ AppleKeyStore token
    ├─ EC key type
    ├─ 默认 256 bit
    └─ 设备相关访问控制
```

普通运行环境下，访问保护使用 `AfterFirstUnlockThisDeviceOnly` 。

框架还查询 `HasPKA` ，根据设备能力及选项决定具体密钥类型。即使选项中出现 `UseSoftwareGeneratedKey` ，也不能据此将 RK 理解成普通、可任意导出的软件私钥：该实现明确使用 AppleKeyStore token 管理密钥。

随后，框架将 RK 的 token blob 传给系统服务：

```
com.apple.mobileactivationd
```

对应 XPC 方法：

```objc
issueClientCertificateWithReferenceKey:options:completion:
```

daemon 根据该 blob 恢复密钥引用，再执行后续身份认证与签发流程。

### 代码：参考密钥与 XPC 边界

**整理后的伪代码**，来源： `createReferenceKeyBlob` （ `0x1CCFEECC8` ）。下例表达普通环境下的默认分支。

```objc
SecKeyRef rk = SecKeyCreateRandomKey((__bridge CFDictionaryRef)@{
    (__bridge id)kSecAttrIsPermanent: @NO,
    (__bridge id)kSecAttrTokenID: (__bridge id)kSecAttrTokenIDAppleKeyStore,
    (__bridge id)kSecAttrKeyType: (__bridge id)kSecAttrKeyTypeECSECPrimeRandom,
    (__bridge id)kSecAttrKeySizeInBits: @256,
    (__bridge id)kSecAttrAccessControl: (__bridge id)accessControl
}, &error);
```

`kSecAttrIsPermanent = NO` 描述这次密钥创建操作；上层随后仍会把参考密钥和相关证书保存到自己的缓存。不能由这一项推断整个流程不持久化密钥。

**整理后的伪代码**，来源：签发主 block 及 XPC block（ `0x1CCFF8E58` ）。

```objc
NSDictionary *attributes = CFBridgingRelease(SecKeyCopyAttributes(rk));
NSData *referenceBlob = attributes[(__bridge id)kSecAttrTokenOID];

NSMutableDictionary *requestOptions = [options mutableCopy];
requestOptions[@"AppID"] = callingProcessSigningIdentifier;
[proxy issueClientCertificateWithReferenceKey:referenceBlob
                                     options:requestOptions
                                  completion:reply];
```

`proxy` 连接到 `com.apple.mobileactivationd` 。跨进程传递的是 `kSecAttrTokenOID` 对应的数据，不是从私钥对象导出的裸标量。 `callingProcessSigningIdentifier` 来自进程代码签名信息，后文会与 token 中的 `clientAppID` 区分。

### 需要哪些设备信息

分析到的 BAA 请求构造代码读取了以下信息：

| 字段  | 用途  |
| --- | --- |
| `UniqueChipID` | 芯片唯一标识，写入请求属性 |
| `ChipID` | 芯片型号标识 |
| `BoardId` | 主板标识 |
| `SecurityDomain` | 安全域信息 |
| `SerialNumber` | 设备序列号 |
| `BuildVersion` | 以 `OsBuildVersion` 写入请求属性 |
| `UniqueDeviceID` | 用于网络请求的设备标识头 |
| `HasPKA` | 影响密钥创建方式 |

除了这些字段，还依赖系统身份材料，包括 SIK、UIK 和 UCRT。

**收集设备型号、序列号等字符串，并不足以完整复现证书签发。** 流程还需要系统密钥生成的 attestation 和签名。

## 四、向 Apple 请求签发

在分析到的 daemon 样本中，正常 UCRT 路径要求设备处于已激活状态，并能取得 UCRT。

随后，它构造 BAA 请求。主要内容包括：

```
RKCertification
RKProperties
RKPropertiesSignature
```

其中：

-   `RKCertification` 携带参考密钥的 attestation。
-   `RKProperties` 是 XML plist 编码的设备属性及签发参数。
-   `RKPropertiesSignature` 是 RK 对属性块生成的 ECDSA-SHA256 签名。

样本中默认请求地址为 `https://humb.apple.com/humbug/baa` 。请求使用 HTTP POST，内容类型为 `application/xml` 。此处是静态代码中的地址，不代表已验证当前服务状态。

成功响应需要经过多项处理：

1.  检查 HTTP 状态。
2.  从响应体解析两张证书。
3.  从 HTTP `Date` 头解析服务器时间。
4.  使用本地 BAA 根证书校验返回证书链。

正常 UCRT 路径使用 `BAAUCRTRootCA.pem` 作为本地校验材料。校验成功后，daemon 返回证书 DER 数组、响应状态和服务器时间。

DeviceIdentity 再将 DER 转换为证书对象，并确认叶子证书公钥与 RK 匹配。

这些接口也受到调用进程和私有 entitlement 检查，不能视为普通应用可以直接调用的通用签发接口。

### 代码：设备属性为什么不能随意替换

**整理后的伪代码**，来源： `create_baa_info` （ `0x1CCFEF100` ）。只展示普通路径的数据依赖； `properties` 还包含其他已整理的字段。

```objc
properties[@"UniqueChipID"] = [gestalt copyAnswer:@"UniqueChipID"];
properties[@"ChipID"] = [gestalt copyAnswer:@"ChipID"];
properties[@"BoardId"] = [gestalt copyAnswer:@"BoardId"];
properties[@"SecurityDomain"] = [gestalt copyAnswer:@"SecurityDomain"];
properties[@"SerialNumber"] = [gestalt copyAnswer:@"SerialNumber"];
properties[@"OsBuildVersion"] = [gestalt copyAnswer:@"BuildVersion"];

NSData *propertyData = [NSPropertyListSerialization
    dataWithPropertyList:properties
                  format:NSPropertyListXMLFormat_v1_0
                 options:0
                   error:&error];

CFDataRef signature = SecKeyCreateSignature(
    rk, kSecKeyAlgorithmECDSASignatureMessageX962SHA256,
    (__bridge CFDataRef)propertyData, &cfError);
```

这里签名覆盖的是序列化之后的属性字节。修改字典内容或改变序列化结果，都需要重新计算签名；同时，RK 本身还要由系统身份密钥进行 attestation。普通路径最终将属性数据和签名分别放入 `RKProperties` 、 `RKPropertiesSignature` 。

### 代码：服务器时间和证书数量校验

**整理后的伪代码**，来源：daemon 的响应处理函数 `sub_10001F0E8` 。 `decodePEMCertificates` 是为阅读起的描述性名称，对应样本中的 `sub_10001509C` ；不是公开 API 名称。

```objc
NSString *dateHeader = responseHeaders[@"Date"];
NSDate *serverDate = [formatter dateFromServerString:dateHeader
                                         withError:&error];
NSArray *certificatesDER = decodePEMCertificates(body, "CERTIFICATE", &error);
if (!serverDate || certificatesDER.count != 2) {
    // 返回错误。
}
// 此后还要完成 BAA 根证书校验，成功才构造以下结果。
NSDictionary *result = @{
    @"RKCertification": certificatesDER,
    @"ServerResponseCode": @200,
    @"ServerResponseDate": serverDate
};
```

服务器时间取自响应头，而不是从 leaf 的 `NotBefore` 或 `NotAfter` 推算。返回的数组只有 leaf 和 intermediate；校验时使用的根证书不随此数组一起交给 DeviceCheck。

## 五、证书链与参考时间如何整理

回到 `DCCertificateGenerator` ，证书生成回调接受两种结果：

```
[叶子证书, 中间证书]
```

或者：

```
[叶子证书, 中间证书, NSDate]
```

前两项经 `SecCertificateCopyData` 导出 DER，再转换为 PEM。两个 PEM 块之间插入一个换行符，最终形成要加密的证书链数据。

第三项存在时必须是 `NSDate` ；缺失时使用设备当前日期。

参考时间也可能由缓存推算：

```
参考时间 =
    缓存的服务器时间
    + 当前单调时钟
    - 缓存时的单调时钟
```

具体是否采用这一计算，取决于自动时间状态、缓存是否完整及 RTC reset count 等条件。

因此， `serverSyncedDate` 并不意味着每次生成 token 都会重新访问服务器。

### 代码：PEM 的整理与字节保真

**整理后的伪代码**，来源：证书整理回调 `0x205524314` 。下面的 `pemBlock` 表示从实际字节缓冲构造的 NSData，省略了分配和错误检查。

```objc
for (NSUInteger i = 0; i < 2; ++i) {
    NSData *der = CFBridgingRelease(SecCertificateCopyData(certificates[i]));
    NSData *body = [der base64EncodedDataWithOptions:1];
    // pemBlock = BEGIN 行 + body + END 行。
    if (i != 0) {
        [chain appendBytes:"\n" length:1];
    }
    [chain appendData:pemBlock];
}
```

选项 `1` 对应 Base64 的 64 字符折行选项。复现时应关注实际字节，包括 Base64 内部的换行形式、证书块间的换行以及末尾是否有换行。把 PEM 读成字符串再统一换行，可能改变加密输入；因此本地实现直接保留输入字节。

**反编译摘录**，来源：DeviceIdentity 签发主 block。

```cpp
v89 = objc_msgSend(v88, "dateByAddingTimeInterval:", v175[3] - v173);
```

在该分支里， `v88` 是保存的服务器日期，后两个值分别是当前和缓存的单调时钟。这个差值用于推进参考日期；其他分支可能选择设备当前日期。缓存日期内部使用的 Apple reference date 与 token 的 Unix 时间不是同一个 epoch，后续通过 NSDate 的转换接口衔接。

## 六、Token 的加密算法

`_encryptData:serverSyncedDate:error:` 使用：

```
P-256 ECDH
    ↓
HKDF-SHA256
    ↓
AES-256-GCM
```

### 1\. 创建临时密钥

每次加密创建一把新的 AKS 临时密钥，并取得其 65 字节公钥：

```
04 || X[32] || Y[32]
```

这里使用未压缩 EC 公钥表示。

服务端公钥来自获取到的公钥资源；获取失败时，分析样本会使用内置 fallback 公钥。

### 2\. 计算共享秘密

临时私钥与服务端公钥进行 ECDH。

在该方法中，AKS 返回缓冲区的前两个字节被跳过，剩余部分用于 HKDF。静态代码能确认这一偏移，但该方法本身没有解析这两个字节的编码含义。

其他密码库返回的通常是原始 ECDH 共享秘密，不能直接照搬“跳过两个字节”的操作。

### 3\. 派生加密参数

HKDF 参数为：

| 参数  | 值   |
| --- | --- |
| Hash | SHA-256 |
| IKM | ECDH 共享秘密 |
| Salt | 空   |
| Info | 空   |
| 输出长度 | 44 字节 |

输出分为：

```
前 32 字节：AES-256 key
后 12 字节：GCM IV
```

时间戳和 App ID 都不参与密钥派生，它们是后续被加密的内容。

### 代码：HKDF 输出的切分

**Python 实现摘录**，来源： `devicecheck_token.py` 。

```python
def derive_key_iv(shared_secret):
    """Input is raw ECDH Z, without the AKS response's two-byte wrapper."""
    material = HKDF(
        algorithm=hashes.SHA256(), length=44, salt=b"", info=b""
    ).derive(shared_secret)
    return material[:32], material[32:]
```

这段函数的输入已经是原始 ECDH 共享秘密。空 salt 在 HKDF 提取步骤中的处理符合 HKDF 的约定；输出的 44 字节是一次派生结果，再拆成 key 和 IV。不能分别调用两个独立的 HKDF、各取 32 和 12 字节来替代这一布局。

临时公钥和共享秘密的对应实现为：

```python
qe = public_key_bytes(ephemeral_private_key.public_key())
qs = public_key_bytes(server_key)
z = ephemeral_private_key.exchange(ec.ECDH(), server_key)
key, iv = derive_key_iv(z)
```

`exchange` 返回原始共享秘密，因此没有 AKS 路径中的 `+2` 偏移。临时私钥默认由 P-256 随机生成；固定临时私钥仅用于可重复的本地测试，不能作为日常生成模式，因为它会使同一服务端公钥下的 key 和 IV 重复。

### 4\. 明文布局

设证书链长度为 `N` ，UTF-8 编码的 App ID 长度为 `M` ：

| 偏移  | 长度  | 内容  |
| --- | --- | --- |
| `0x00` | 65  | 临时公钥 |
| `0x41` | 8   | Unix 时间戳，double |
| `0x49` | 4   | 证书链长度 `N` |
| `0x4D` | 4   | App ID 字节长度 `M` |
| `0x51` | N   | PEM 证书链 |
| `0x51 + N` | M   | UTF-8 App ID |

数值字段使用样本平台的 little-endian 表示，字段之间没有对齐填充。

时间戳来自 `timeIntervalSince1970` ，单位是秒，保留小数部分。

明文总长度为：

```
81 + N + M
```

随后使用 AES-256-GCM 加密，AAD 为空，认证标签长度为 16 字节。

### 代码：明文打包

**Python 实现摘录**，来源： `generate_token` 。这里 `app_id` 已通过 `client_app_id.encode("utf-8")` 编码。

```python
plaintext = (
    qe + struct.pack("<dII", timestamp, len(certificate_chain), len(app_id))
    + certificate_chain + app_id
)
```

`<dII` 中， `<` 指定小端且不使用本机对齐填充， `d` 为 8 字节 double，两个 `I` 为各 4 字节无符号整数。因此 65 字节公钥之后的固定字段正好占 16 字节，载荷从 `65 + 16 = 81` 开始。

App ID 长度必须使用 UTF-8 编码后的字节数，而不是 Python 字符串的字符数。这个差异在非 ASCII 输入上会直接影响解析。

本地命令行默认取时间的代码为：

```python
timestamp = time.time() if args.timestamp is None else args.timestamp
```

它提供当前 Unix 秒数，但没有实现设备端的服务器时钟同步和缓存推算。默认当前时间是工具的接口选择，不代表与系统生成路径在所有时钟条件下都一致。

## 七、最终 Token 格式

该样本输出版本 2 的二进制封包：

| 偏移  | 长度  | 内容  |
| --- | --- | --- |
| `0x00` | 4   | 版本号 `2` |
| `0x04` | 16  | GCM tag |
| `0x14` | 65  | 服务端公钥 |
| `0x55` | 65  | 临时公钥 |
| `0x96` | 4   | 密文长度 |
| `0x9A` | 可变  | 密文  |

总长度为：

```
235 + 证书链字节长度 + App ID 的 UTF-8 字节长度
```

这里有三个容易混淆的细节：

-   **GCM tag 位于头部**，并非追加在密文末尾。
-   **IV 不单独存储**，接收方需要通过共享秘密重新派生。
-   **该方法返回二进制 NSData**；Base64 是二进制数据之外的传输表示。

### 代码：把 GCM 标签放回头部

**Python 实现摘录**，来源： `generate_token` 。

```python
sealed = AESGCM(key).encrypt(iv, plaintext, b"")
ciphertext, tag = sealed[:-16], sealed[-16:]
return struct.pack("<I", 2) + tag + qs + qe + struct.pack("<I", payload_len) + ciphertext
```

`AESGCM.encrypt` 返回的是 `ciphertext || tag` ，而目标格式要求 tag 放在版本号之后。因此代码先拆分，再按目标布局拼接。GCM 不增加明文 padding， `payload_len` 等于密文长度；外层固定头为 `4 + 16 + 65 + 65 + 4 = 154` 字节。

第三个参数 `b""` 是空 AAD，说明外层头部没有直接作为附加认证数据传入该调用。不要将“空 AAD”理解成明文载荷没有完整性保护：载荷仍由 GCM tag 认证。

## 八、App ID 绑定的边界

流程中存在两种 App ID，来源不同。

证书签发请求里的 `AppID` 来自调用进程的代码签名标识；加密载荷里的 `clientAppID` 来自 `DCContext.clientAppID` 。

本次分析没有证明证书本身已经绑定最终 token 中的 `clientAppID` ，也没有揭示服务器如何对二者执行关联校验。因此，不能仅根据客户端封包格式推导服务器的完整身份验证规则。

可以确认的是：载荷中的 App ID、时间戳和证书链都受到 GCM 认证保护。直接修改密文中的这些字段，会破坏认证标签。

### 代码：Base64 输入只解码一层

**Python 实现摘录**，来源： `devicecheck_token.py` 。

```python
def decode_certificate_chain_base64(value):
    """Decode Base64 of the entire PEM chain; preserve decoded bytes exactly.

    ASCII whitespace in the outer Base64 is allowed. Invalid characters and
    malformed padding are rejected. This does not parse the PEM certificates.
    """
    if isinstance(value, str):
        try:
            value = value.encode("ascii")
        except UnicodeEncodeError as exc:
            raise ValueError("Certificate-chain Base64 must be ASCII") from exc
    if not isinstance(value, bytes):
        raise TypeError("Certificate-chain Base64 must be str or bytes")
    compact = value.translate(None, b" \t\r\n\v\f")
    if not compact:
        raise ValueError("Certificate-chain Base64 is empty")
    try:
        return base64.b64decode(compact, validate=True)
    except binascii.Error as exc:
        raise ValueError(f"Invalid certificate-chain Base64: {exc}") from exc
```

这个入口接受的是“整个 PEM 证书链的 Base64”，不是单张证书 DER 的 Base64。 `translate` 只移除外层编码文本里的 ASCII 空白；解码结果中的 PEM 换行不会被修改。 `validate=True` 拒绝非法 Base64 字符和错误 padding，但不会验证证书内容、签名或有效期。

因此有三种不同表示需要区分：证书 DER、包装 DER 的 PEM，以及为传输整个 PEM 链而增加的外层 Base64。只有最后一层在这里被解码。

## 九、复现能够验证什么

本次研究已实现本地 Python 封包程序，支持 PEM 或整段 PEM 的 Base64 输入，并通过了字段布局、独立密钥派生、加解密往返和篡改检测测试。

这些测试证明的是本地实现内部一致，以及封包参数符合已分析的代码。它们不等同于：

-   与真机输出逐字节一致。
-   能替代系统签发有效设备证书。
-   生成的 token 必然被 Apple 接受。
-   已知服务器的时效、重放和设备状态校验规则。

DeviceCheck 的完整信任链跨越设备系统密钥、证书签发服务、应用上下文和服务器验证。外层加密格式可以独立研究与复现，最终身份有效性仍取决于整个链路。

### 代码：从测试服务端独立解密

**测试实现摘录**，来源： `test_devicecheck_token.py` 。测试中 `self.server` 是本地生成的测试服务端私钥，不是 Apple 私钥。

```python
def decrypt_independently(self, token):
    # Derive from the opposite side of ECDH. Independently implement HKDF
    # with HMAC rather than using the production HKDF helper.
    qe = ec.EllipticCurvePublicKey.from_encoded_point(ec.SECP256R1(), token[85:150])
    z = self.server.exchange(ec.ECDH(), qe)
    prk = hmac.digest(bytes(32), z, "sha256")
    t1 = hmac.digest(prk, b"\x01", "sha256")
    t2 = hmac.digest(prk, t1 + b"\x02", "sha256")
    return AESGCM(t1).decrypt(t2[:12], token[154:] + token[4:20], b"")
```

这里从相反方向执行 ECDH：测试服务端私钥结合 token 中的临时公钥，得到相同共享秘密。为避免生成端与验证端共用同一 HKDF 辅助函数掩盖错误，测试使用 HMAC 手动执行提取和扩展。

`t1` 是 HKDF 的第一个 32 字节块， `t2[:12]` 是扩展输出紧随其后的 12 字节。解密前将 token 头部的 tag 移到密文后方，以适配 AESGCM 的输入格式。

解密之后的关键布局断言如下：

```python
self.assertEqual(plain[:65], token[85:150])
self.assertEqual(struct.unpack_from("<dII", plain, 65),
                 (self.timestamp, len(self.chain), len(self.app_id.encode())))
self.assertEqual(plain[81:], self.chain + self.app_id.encode())
```

这些断言检查临时公钥、浮点时间戳、两个长度字段和实际载荷。测试使用占位 PEM 字节即可检验封包过程，因此通过测试并不能证明其中的证书是有效 X.509 证书。要证明与设备实现完全一致，还需要具有相同输入和临时密钥材料的设备侧对照数据。

## 附录：分析定位

以下为本次 IDA 数据库中的虚拟地址，不是通用文件偏移：

| 样本  | 方法或函数 | 地址  |
| --- | --- | --- |
| dyld cache | `+[DCCryptoUtilities identityCertificateOptions]` | `0x205523768` |
| dyld cache | `-[DCCertificateGenerator _generateCertificateChainWithCompletion:]` | `0x205524258` |
| dyld cache | 证书整理回调 | `0x205524314` |
| dyld cache | `-[DCCertificateGenerator _encryptData:serverSyncedDate:error:]` | `0x205524A40` |
| dyld cache | `DeviceIdentityIssueClientCertificateWithCompletion` 实现 | `0x1CCFEE7D8` |
| dyld cache | `createReferenceKeyBlob` | `0x1CCFEECC8` |
| dyld cache | `create_baa_info` | `0x1CCFEF100` |
| 单独 daemon 样本 | `issueClientCertificateWithReferenceKey:options:completion:` | `0x100048F5C` |

反编译结果中的类型和参数可能存在推断误差；关键加密参数与封包字段偏移已结合 ARM64 汇编核对。

## DeviceCheck 的终极之解

原理就是收集证书，利用苹果生成token算法，自动签发token。  
发现已经有一个网站可以解决这个问题：https://dcconsole.xyz/

[#逆向分析](https://bbs.kanxue.com/forum-166-1-189.htm) [#基础理论](https://bbs.kanxue.com/forum-166-1-188.htm) [#系统相关](https://bbs.kanxue.com/forum-166-1-193.htm)
