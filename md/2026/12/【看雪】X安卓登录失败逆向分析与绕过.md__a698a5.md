---
title: 【看雪】X安卓登录失败逆向分析与绕过.md
source: https://bbs.kanxue.com/thread-294071.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-29T15:45:28+08:00
trace_id: 10fa1d2a-ea59-4762-9140-fdc3f967f7ee
content_hash: 05e445bbcce727a520ca9c6e53e043dcea8820341edbaca717ed2b81258d464e
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 44575244-d011-8146-8a15-dec8bdea9ef3
ioc: null
---

## 背景介绍

事情是这样的，手头有一台搞事情用的垃圾小红米，最近装了google套件，就想着也装一个X来看看外网雷霆言论。下载好了APP，在登录的时候却被拒绝了。

![alt text](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c21ab54f6c024d57.png)

很显然，影响账号登录的原因无外乎网络问题和设备问题，我们首先简单排查下网络问题，在浏览器里直接登录登录：

![alt text](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c7ce7817b29d4d7d.png)

浏览登录X是成功的，所以排除网络问题，那么接下来就是看设备有什么问题了。其实这里本来只需要简简单单面具套餐就行，但是笔者作为一个初学者，还是打算拿他练练手，先分析一波。

## APK静态分析

先从手机上拉取X的APK包，包括1个base apk和3个split apk。。。

```
package:com.twitter.android
versionName=12.54.3-prod.01  versionCode=312543001  minSdk=32  targetSdk=36

base.apk                         169 MB
split_config.arm64_v8a.apk        45 MB
split_config.xxhdpi.apk          587 KB
split_config.zh.apk              2.7 MB
```

老规矩，apktool 解资源、jadx 反编译（17 个 dex）。先干一件事：全局搜索弹窗上的那句“抱歉，目前不允许你登录”——

**搜不到。** 中英文资源里都没有这句话，说明它不是 App 本地写死的，而是服务端下发的文案（后来抓包证实：服务端直接返回一段二进制指令，App 照着弹窗）。到这一步其实就已经能排除“纯端侧判断”了。

顺手翻了一下 Manifest， `<queries>` 里列了 **428 个包名**，一眼扫过去全是熟面孔：

```
com.topjohnwu.magisk      eu.chainfire.supersu       com.koushikdutta.superuser
com.devadvance.rootcloak  de.robv.android.xposed.installer   com.saurik.substrate
com.kingroot.kinguser     com.dimonvideo.luckypatcher        com.genymotion.superuser
com.bluestacks            com.bignox.app             com.microvirt.memu   com.android.ld
com.lexa.fakegps          com.incorporateapps.fakegps.fre     ...
```

root 应用、root 隐藏工具、Xposed、模拟器、Lucky Patcher、假 GPS 一应俱全，明显是某套风控 SDK 在做包名扫描。

### 静态分析挖出来的“设备完整性”组件

继续搜字符串和类，挖出来一堆有意思的东西：

| 组件  | 位置  | 干什么的 |
| --- | --- | --- |
| X 自研 AppAttestation | `com.x.attestation.*` | 给 x.com 请求加 `X-Attest-Token` / `X-Attest-Signature` 头；含硬件 Key Attestation 和 Play Integrity 两条链路 |
| Google Play Integrity | `com.x.playintegrity.*` | cloud project `49625052041` ， `verify_play_integrity_attestation_v2` |
| Sardine MDI | `libsardine-root-checker.so` 、 `com.x.urt.o1` | 检测 Magisk / su / root 类应用 / 隐藏 root 应用 / getprop / mount，产出 `isRooted` ，主要挂在支付流程 |
| Prelude | `so.prelude.android.sdk` 、 `libprelude.so` | 设备完整性/环境信号（ `edge.prelude.dev` ） |
| Verisoul / VeryAI | `libverysdk.so` 、 `org.very.sdk` | 活体检测，身份/支付验证用 |
| Castle SDK | `io.castle.*` + `cas.*` （4.2.2） | 生成 `castle_token` （当时还以为它只是个反爬 token，后来发现它才是真正的主角……） |

重点看 `com.x.attestation` 。它有两个 OkHttp 拦截器，一个管 `X-Attest-Token` ，一个管 `X-Attest-Signature` ：

```kotlin
// com.x.attestation.e —— 给 x.com / twitter.com 请求塞 X-Attest-Token
override fun intercept(chain: Interceptor.Chain): Response {
    val req = chain.request()
    if (!isApiHost(req.url.host)) return chain.proceed(req)
    val user = currentUser ?: anonymousUser
    val cached = tokenStore.b(user)             // 读 SharedPreferences 缓存
    if (cached != null) {
        if (req.url.encodedPath.contains("onboarding/login/actions/username"))
            log("Added attest token for username login")
        return chain.proceed(req.newBuilder().addHeader("X-Attest-Token", cached.token).build())
    }
    return chain.proceed(req)
}
```

```kotlin
// com.x.attestation.s0 —— X-Attest-Signature
override fun intercept(chain: Interceptor.Chain): Response {
    val req = chain.request()
    if (!isApiRequest(req) || path == "/1.1/jot/client_event") return chain.proceed(req)
    val userKey = if (loggedIn) userId else guestId           // 已登录用 userId，未登录用 guest id
    val body = req.body?.let { Buffer().also { b -> it.writeTo(b) }.readByteArray() } ?: return chain.proceed(req)
    val digest = MessageDigest.getInstance("SHA-256").digest(body)
    val sig = keystore.sign("twitter-android-keystore-alias-$userKey", digest)   // SHA256withECDSA, Base64(NO_WRAP)
    val keyId = Base64_NO_WRAP(UTF8(trustedDeviceId + "-" + userKey))
    return chain.proceed(req.newBuilder().addHeader("X-Attest-Signature", "$keyId.$sig").build())
}
```

硬件密钥的生成也看了一眼（ `com.x.attestation.o1` ）：

```kotlin
val kpg = KeyPairGenerator.getInstance("EC", "AndroidKeyStore")
val spec = KeyGenParameterSpec.Builder("twitter-android-keystore-alias-$userKey", PURPOSE_SIGN)
    .setDigests("SHA-256")
    .setAttestationChallenge(nonce)     // nonce 来自 GraphQL GenerateAttestationNonce
    .build()
kpg.initialize(spec); kpg.generateKeyPair()
```

对应的 GraphQL 接口也抓到了：

```graphql
mutation GenerateAttestationNonce { generate_attestation_nonce { nonce } }
mutation VerifyAndroidAttestationKeysMutation($certificate_chain_base64, $attestation_public_key_base64, $key_identifier, $uuid) {
  verify_android_key_attestation(...)
}
mutation ExchangeClientDataForAttestationTokenMutation($client_data_base64, $signed_client_data_hash_base64, $key_identifier) {
  exchange_android_attestation_for_token(...) { token expires_in }
}
mutation GenerateAttestationTokenV2($account_id, $attestation_object, $signed_attestation_object, $device_id, $user_agent) {
  verify_play_integrity_attestation_v2(...) { token expires_in }
}
```

另外还有两个 SharedPreferences 缓存： `hardware_attestation_token_cache.xml` 和 `app_attest_token_cache.xml` ，分别对应硬件 Key Attestation 和 Google Play Integrity 两条路。看 Android Keystore 用 EC + `setAttestationChallenge` 这一套，基本可以确定是在做硬件密钥证明，而且证书链里的 `RootOfTrust` 会带上 verified boot 状态（orange / unlocked）这种信息，服务端一眼就能看见。

到这一步的判断是： **客户端负责采集证据，服务端负责校验并签发 `X-Attest-Token`**，登录被拒应该是服务端风控的结果。但具体是哪一个校验挂的，还得动态跑一下。

## Frida 动态分析：把登录流程扒一遍

Frida 环境就不细说了：把 `frida-server-17.18.0-android-arm64` 推到 `/data/local/tmp/fsrv` ，su 跑起来，本地用 17.18.0 的 frida。写了个 hook 脚本（最终版是 `frida_test/hook_attest12.js` ），主要挂这些点：

-   `okhttp3.internal.http.RealInterceptorChain.proceed` —— 看所有发往 x.com / twitter.com 的请求和响应
-   `com.x.attestation.p0` （Play Integrity coordinator）的 `h()/a()/b()/g()` —— 看状态机原因和重试
-   `com.x.attestation.o0` 、 `com.x.repositories.attestation.c.d` —— 看实际提交给 `verify_play_integrity_attestation_v2` 的 5 个参数
-   `com.google.android.play.core.integrity.k.a(n)` —— 看 `requestExpressIntegrityToken`
-   `com.x.android.auth.impl.r.h()` —— 看 Google Credential Manager 拿到没拿到 Google ID token

然后直接用 root 权限的 `input tap` 去点界面复现：点 Google 按钮 → 弹出 Play Services 账号选择器（ `screenshots/02_app_google_picker.png` ）→ 点账号。

日志里能看到：

```
[GOOGLE_CRED] r.h() start
[GOOGLE_CRED] r.h() -> Success(value=GoogleSsoResult(idToken=<redacted>))
[REQ] POST https://jf.x.com/onboarding/actions/sso?ssoType=google&token=...&castle_token=...
```

紧接着 App 就弹出“抱歉，目前不允许你登录。”（ `upload/attach/202612/895251_Y799K3DYXXH55C7.png` ）。把响应体抓出来，是 **70 字节** 的 `text/plain` 二进制（不是 JSON）：

```
HTTP/2 200 OK
Content-Type: text/plain

hex: 3b0000000001d7060169150000000001130e24e68ab1e6ad89efbc8ce79baee5898de4b88de58581e8aeb8e4bda0e799bbe5bd95e3808201024f4b9642326b03000000010000
```

中间那段 UTF-8 解出来就是 **“抱歉，目前不允许你登录。”**，后面跟着按钮文本“OK”。完整报文在 `evidence/sso_responses.txt` 。

同一时间还观测到两件事：

1.  **硬件 Key Attestation 居然是正常的**： `exchange_android_attestation_for_token` 返回 200， `hardware_attestation_token_cache.xml` 里有服务端签发的 JWT：

```json
{
  "os": "ANDROID",
  "accountId": "<redacted-accountId>",
  "versionNumber": "12.54.3",
  "osVersionNumber": "21091116AC/13.",
  "osPlatform": "TwitterAndroid",
  "deviceModel": "21091116AC",
  "clientIdentifier": "<redacted-uuid>",
  "keyId": "<redacted-keyId>",
  "publicKey": "<redacted-publicKey>",
  "expiresAt": "<redacted>"
}
```

2.  **Play Integrity 路径一直在报错**： `verify_play_integrity_attestation_v2` 返回 GraphQL 214：

```json
{"data":{},"errors":[{"code":214,...,"message":"BadRequest: Validation Failed","path":["verify_play_integrity_attestation_v2"]}]}
```

对应的 `app_attest_token_cache.xml` 一直是空的（12 月 25 号、我们还没装 Frida 之前就是空的）。当时的第一反应是：“破案了，Play Integrity 没过，所以登录被拒”。——这个判断后来被证伪了，先按下不表。

为了搞清楚 Google 凭据和 Google 流程的区别，我把网页版登录也抓了一遍。

## 网页版登录对照：抓 Chrome 的包

手机 Chrome 支持 DevTools 远程调试，直接 `adb forward tcp:9222 localabstract:chrome_devtools_remote` ，用 Python 的 `websocket-client` 连 CDP 的 `Network` 域，不需要装任何证书就能录到明文请求。

流程是这样的：

1.  打开 `x.com/i/jf/onboarding/web?mode=login` ，点 Google Identity Services 渲染的“通过 Google 继续操作”按钮（它在 iframe 里，坐标不太好点，最后按 iframe 按钮的中心点才点中）。
2.  弹出 Google OAuth 弹窗：

```
https://accounts.google.com/v3/signin/accountchooser?...&client_id=49625052041-kgt0hghf445lmcmhijv46b715m2mpbct.apps.googleusercontent.com&display=popup&gis_...
```

截图： `screenshots/05_web_google_picker.png` 。选账号 → 同意授权 → 中间还跳到 `/v3/signin/challenge/pk` 要通行密钥（测试时把屏幕锁取消了，passkey 用不了，改点“更多验证方法 → 点按手机或平板电脑上的是”过掉）→ `POST https://accounts.google.com/gsi/transform` 。

3.  回到 X 网页后提交：

```bash
POST https://jf.x.com/onboarding/web/actions/begin_signup_sso?sso_provider=google HTTP/1.1
Host: jf.x.com
Content-Type: application/x-www-form-urlencoded
authorization: Bearer <web bearer，和 App 的不是同一个>
x-client-transaction-id: <网页 JS 算的>
x-csrf-token: <ct0>
x-twitter-active-user: yes
x-twitter-auth-type: OAuth2Session

passkey_session_token=<uuid>&google_sso={"clientId":"49625052041-kgt0...","client_id":"49625052041-kgt0...","credential":"<Google ID Token>","select_by":"..."}&$castle_token=<410 字符>
```

4.  200 之后直接 `GET https://x.com/home` ，登录成功（ `upload/attach/202612/895251_ZYZXU8TA38C68C9.png` ）。

App 和网页版放一起对比下：

| 项目  | App（被拒） | 网页版（成功） |
| --- | --- | --- |
| 接口  | `jf.x.com/onboarding/actions/sso?ssoType=google&token=<ID Token>&castle_token=<2950字符>` | `jf.x.com/onboarding/web/actions/begin_signup_sso?sso_provider=google` ，参数在 form body |
| Google ID Token | aud `49625052041-g0p3...`（Android client），azp `...-tao66...` | aud/azp `49625052041-kgt0...`（Web GIS client） |
| 身份  | sub `<redacted-sub>` ， `<redacted-email>` | 完全一样 |
| castle_token | URL query，2950 字符 | body 里 `$castle_token` ，410 字符 |
| X-Attest 头 | `X-Attest-Token` + `X-Attest-Signature` | **没有** |
| 其他  | App Bearer、 `X-Client-UUID` 、 `x-jf-v=JP-5` | Web Bearer、 `x-client-transaction-id` 、 `x-csrf-token` 、 `OAuth2Session` |

同一个 Google 账号网页能登，App 不能登，账号和网络都没问题。App 走的是原生接口，多带了一套设备相关的头（ `X-Attest-*` 、 `castle_token` ），问题就出在这一块。

## 上 Magisk 快乐套餐：Shamiko + PlayIntegrityFork

既然怀疑是设备状态被识别（解锁 Bootloader + Magisk），那就试试社区的标准套餐：隐藏 root + 伪装 bootloader 状态。

不过先看一眼“案发前”的设备状态：

```
ro.boot.verifiedbootstate = orange       ← 解锁 BL
ro.boot.flash.locked      = 0
ro.boot.vbmeta.device_state = unlocked
/product/bin/su -> ./magisk
package:com.topjohnwu.magisk
```

操作步骤（都是命令行搞定的）：

1.  打开 Zygisk： `magisk --sqlite "UPDATE settings SET value=1 WHERE key='zygisk'"`
2.  配 DenyList（注意 **不要开强制**，Shamiko 要求 DenyList 只是名单）：

```
com.twitter.android
com.google.android.gms（含 com.google.android.gms.unstable 进程）
com.android.vending
```

3.  装模块：
    -   **Shamiko v1.2.5 (414)**： `zygisk_shamiko` ，对 DenyList 里的应用隐藏 Magisk / Zygisk / 模块挂载和痕迹；
    -   **PlayIntegrityFork v19** （osm0sis）： `playintegrityfix` ，Zygisk 模块；装完跑它的 `action.sh` （autopif4）从 Google 开发者页面抓了一份 Pixel 10 Canary 指纹生成 `custom.pif.prop` ：

```toml
MANUFACTURER=Google
MODEL=Pixel 10
FINGERPRINT=google/frankel_beta/frankel:CANARY/ZP11.261120.006/17159518:user/release-keys
SECURITY_PATCH=2026-12-05
```

4.  `adb reboot` 。重启那会儿 adb 有一段时间没回来，还以为 bootloop 了，后来成功进系统（模块生效）。

重启后再看属性，PIF 的 `service.sh` 已经用 `resetprop` 把一堆属性改成了“正常锁定设备”该有的值：

```toml
ro.boot.verifiedbootstate = green
ro.boot.flash.locked      = 1
ro.boot.vbmeta.device_state = locked
ro.boot.veritymode        = enforcing
sys.oem_unlock_allowed    = 0
ro.debuggable = 0    ro.secure = 1
ro.build.tags = release-keys    ro.build.type = user
```

然后重新走一遍登录—— **进去了**， `current_user_id=<redacted-userId>` （用户名 `<redacted>` ）。

![alt text](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac1bf93dbe497361.png)

好，现在有意思的来了：再抓一次包，看看和之前到底哪里不一样。

| 对比项 | 修改前（失败） | 修改后（成功） |
| --- | --- | --- |
| 接口  | `POST jf.x.com/onboarding/actions/sso?ssoType=google&token=...&castle_token=...` | 完全一样 |
| Google ID Token | 1109 字符，aud `...-g0p3...` | 完全一样 |
| 请求头 | `X-Attest-Token` (736)、 `X-Attest-Signature` (169)、 `X-Client-UUID` 、 `Trusted-Device-ID` 等 | **完全一致** |
| `castle_token` | 2950 字符，sha256 `<redacted-sha256>` ，头 `<redacted>` | 2944 字符，sha256 `<redacted-sha256>` ，头 `<redacted>` |
| SSO 响应 | **70 字节** → “抱歉，目前不允许你登录。” | **294 字节** → 成功 |
| `verify_play_integrity_attestation_v2` | 214 Validation Failed | **还是 214 Validation Failed** |

成功响应 294 字节解出来：

```javascript
{"oAuthToken":"<redacted>",
 "username":"<redacted>","userID":"<redacted>","isLogin":true}
... complete
```

结论有点出乎意料：

-   请求里 **唯一内容变化** 的字段是 URL 里的 `castle_token` ；
-   `X-Attest-Token` / `X-Attest-Signature` 前后完全一致（所以它不是决定因素）；
-   `verify_play_integrity_attestation_v2` 在成功登录时 **照样 214** （之前的怀疑正式作废）；
-   `castle_token` 从 2950 字符变成了 2944 字符，sha256 也变了——但它是给服务端用的密文，肉眼看不出来里面变了啥。

## Burp 抓包 + 逐字段回退实验

为了确认到底是不是 `castle_token` 这个字段决定的，干脆上 Burp，把请求拦下来逐项改回去试试。

这一步踩了不少坑，记录一下：

1.  **Burp 证书固定**：X 的 OkHttp 固定了 `*.x.com` 、 `*.twitter.com` 、 `*.twimg.com` 等域名，而且还有个自己的 `Twitter-PinningTrustManager` （ `com.x.android.io.impl.c` ，自带 chain 校验和 pin 检查，错误文案 `Didn't find a trust anchor in chain cleanup!` 就是它抛的）。用 Frida 把这几层都绕过：

```javascript
// 1) OkHttp 内部走的是 check$okhttp(String, Function0)
var CP = Java.use('okhttp3.CertificatePinner');
CP['check$okhttp'].implementation = function (host, fn) { /* no-op */ };

// 2) 系统 TrustManagerImpl
var TMI = Java.use('com.android.org.conscrypt.TrustManagerImpl');
TMI.checkServerTrusted.overloads.forEach(function (ov) {
    ov.implementation = function () { return; };
});
TMI.verifyChain.implementation = function (untrusted, anchors, host, authType, ocsp, sct) { return untrusted; };

// 3) X 自定义的 Twitter-PinningTrustManager
var TPT = Java.use('com.x.android.io.impl.c');
TPT.checkServerTrusted.overload('[Ljava.security.cert.X509Certificate;', 'java.lang.String')
    .implementation = function (chain, authType) { /* no-op */ };

// 4) 只在 X 进程内把 x.com 域名指到 Burp（全局代理会把 GMS 也带进来，Google 登录取不到 token）
var PS = Java.use('sun.net.spi.DefaultProxySelector');
var burp = Java.use('java.net.Proxy').$new(Java.use('java.net.Proxy$Type').HTTP.value,
        Java.use('java.net.InetSocketAddress').$new('127.0.0.1', 8080));
PS.select.overload('java.net.URI').implementation = function (uri) {
    var s = String(uri);
    if (/x\.com|twitter\.com|twimg\.com/.test(s)) return Java.use('java.util.Collections').singletonList(burp);
    return this.select(uri);
};
```

2.  **GMS 的 Google 登录被搞挂了**：一开始用 `settings put global http_proxy 127.0.0.1:8080` ，结果 Google Play Services 的账号选择器也走 Burp，Cronet 不认 Burp 的证书，点完账号直接 `Cancelled` （日志里 `ERR_CERT_AUTHORITY_INVALID` ）。改成上面的“只代理 X 进程内的 x.com 域名”才恢复正常。
3.  **手机 Clash 节点抽风**：中途 `谷歌服务[新加坡SG-HY2]` 连 accounts.google.com 老是超时/SSL 中断，GMS 拿不到 Google ID token。在 Mac 上起了个不做 MITM 的 TCP CONNECT 中继（ `frida_test/proxy_relay.py` ，18080 → 本机 7897 代理）， `adb reverse` 进去给 GMS 用，问题解决。

环境通了之后，Burp 里能看到完整的 `jf.x.com` 和 `api.x.com` 明文请求（也顺带确认了 `verify_play_integrity_attestation_v2` 的 214 还在）。

### 实验设计

既然修改前后唯一变化的是 `castle_token` ，那就在 OkHttp 拦截器里实时改 URL 的 `castle_token` 参数，跑三组：

| 实验  | 做法  | 结果  |
| --- | --- | --- |
| 基线对照 | 什么都不改，全新 token | **登录成功** （ `upload/attach/202612/895251_MWYKTP84U4GEGW5.png` ） |
| 改回修改前版本 | 把 `castle_token` 换成修改前的旧值（ `frida_test/old_castle.txt` ，2950 字符，头 `<redacted>` ） | **被拒**，弹“抱歉，目前不允许你登录。”（ `upload/attach/202612/895251_YT8ASX4CJXTK8EF.png` ） |
| 篡改新 token | 保留全新 `castle_token` ，只改最后一个字符 | **同样被拒**，文案一模一样（ `upload/attach/202612/895251_EBVXNU7PGNQM4MG.png` ） |

改回旧 token（被拒）：

![alt text](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/244b9d4dca1b59a9.png)

篡改新 token（同样被拒）：

![alt text](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3bcf363606a3cfea.png)

核心 hook（ `frida_test/castle_revert.js` / `tamper_castle.js` ）：

```javascript
var RIC = Java.use('okhttp3.internal.http.RealInterceptorChain');
RIC.proceed.overload('okhttp3.Request').implementation = function (req) {
    var u = String(req.url().toString());
    if (/\/onboarding\/actions\/sso\?ssoType=google/.test(u)) {
        var m = /([?&]castle_token=)([^&]*)/.exec(u);
        if (m && m[2] !== OLD_CASTLE) {          // 回退实验：换成修改前的旧 token
            req = req.newBuilder().url(u.replace(m[0], m[1] + OLD_CASTLE)).build();
        }
        // 篡改对照实验：把 m[2] 的最后一个字符换成 'X'
    }
    return this.proceed(req);
};
```

日志对应：

```
[REWRITE] castle_token replaced: current_len=2950 -> old_len=2950
[TAMPER_CASTLE] last char flipped to X (len=2950)
[GOOGLE_CRED] r.h() -> Success(value=GoogleSsoResult(idToken=<redacted>))
```

同时把成功登录时的 SSO 请求头完整 dump 了一遍，总共 **27 个 header** （ `evidence/sso_headers.txt` ）：

```yaml
Host: jf.x.com
Trusted-Device-ID: <redacted-deviceId>
User-Agent: TwitterAndroid/12.54.3-prod.01 (312543001-r-01) 21091116AC/13 (Xiaomi;21091116AC;Redmi;evergo;0;;1;2015)
X-Client-UUID: <redacted-uuid>
X-Attest-Token: eyJ...<redacted>
X-Attest-Signature: <redacted-signature>
Authorization: Bearer <redacted>
X-Guest-Token: <redacted-guestToken>
Content-Length: 2   （body 是 {}）
```

到这儿可以下结论了： **决定登录成败的是 `castle_token`**，被拒/成功两边的 `X-Attest-*` 头没有任何区别；篡改或换回旧 token 都会落到同一个“抱歉，目前不允许你登录”分支。

## 逆向 castle_token：Castle SDK 到底塞了什么

### 调用链

`castle_token` 来自 Castle SDK（版本 4.2.2， `io.castle.*` 是公开 API， `cas.*` 是混淆后的实现）。X 的封装在 `com.x.castle.*` ：

-   配置： `com.x.castle.impl.a.a(publishableKey)` → `Castle.configure(app, Configuration.Builder().publishableKey(key).applicationLifecycleTrackingEnabled(false).build())` 。
-   key 来自 feature switch： `x_castle_android_production_api_key` ，默认值 **`pk_JCd5PXLQaxvtdFhyrh7URMsHjfNEvf37`** （在 `com/x/jetfuel/actions/castle/a.smali` 里读到）。
-   取 token： `com.x.castle.impl.h.b()` （加锁）→ `Castle.createRequestToken()` ；日志 tag `CastleClient` ： `Castle token result: ok/null/empty/timeout` 。
-   Castle SDK 内部：

```java
Castle.createRequestToken()
  → Castle.access$token()
  → cas.q0.a（内部字段 cas.j0）
  → cas.j0.i()                       // 顺便用 elapsedRealtimeNanos 记录了一下生成耗时
  → cas.j0.h()   [public final native String h()]   // JNI，实现在 libcas.so
```

伪代码大概长这样：

```kotlin
class Castle(...) {
    private val highwind = cas.q0(...)      // 里面有 cas.j0
    fun token(): String? = highwind.j0.i()
    companion object {
        fun configure(app: Application, key: String) { ... }
        fun createRequestToken(): String? = instance?.token()
    }
}

class cas.j0(...) {
    fun i(): String {
        val t0 = SystemClock.elapsedRealtimeNanos()
        val token = h()                     // native（libcas.so）：组包 + 加密 + base64url
        this.m = (SystemClock.elapsedRealtimeNanos() - t0) / 1000   // 生成耗时（微秒）
        return token
    }
    external fun h(): String
}
```

拿到的 token 是 URL-safe Base64（无 padding）的 **密文**：

| 属性  | 实测  |
| --- | --- |
| 旧 token | 2950 字符 → 解码 **2212 字节** |
| 熵   | **7.91 bits/byte** （接近 8，纯密文/随机） |
| 长度  | 每次不一样（运行时抓到过 2011、2939、2950 等），因为里面有传感器/电量/耗时等实时数据 |
| 头部示例 | `LSMtHGbhq9qavXnseW8QQ4Oc...` |

内容没法直接读，加密/签名都在 `libcas.so` 里，只有 Castle 服务端能解开（X 服务端拿到 `castle_token` 后再找 Castle 校验/评分）。 **我们并没有破解 Castle 的加密，也没有伪造 token。**

### 把“混淆字符串”扒出来：token 里到底采了什么

`cas` 包里的字符串全被 `Ljm/a;->a(I)Ljava/lang/String;` 藏起来了，静态 grep 根本看不到。做法很土但有效：

1.  Frida hook `jm.a.a(int)` ，记录解密出来的字符串；
2.  在 X 进程里手动调用 `Castle.configure(app, "pk_JCd5PXLQaxvtdFhyrh7URMsHjfNEvf37")` （登录态下 X 平时不一定初始 Castle，不配的话 `createRequestToken()` 返回 null）；
3.  调 `Castle.createRequestToken()` ，把整个过程里解密的字符串全 dump 出来。

一共 dump 出 **364 条字符串**，其中 **132 个 `PRM_*` 信号** （完整清单在 `evidence/castle_prm_signals.txt` ），按类别大概是这样：

**安全 / 完整性相关（重点）：**

-   `PRM_ROOT_DETECTION` 、 `PRM_EMULATOR_DETECTION`
-   verified boot 状态枚举（ `cas.w` ）： `UNKNOWN / GREEN / YELLOW / ORANGE / RED`
-   `PRM_ADB_ENABLED` 、 `PRM_DEVELOPER_MODE` 、 `PRM_DEBUG_MODE` 、 `PRM_DEVICE_UNLOCKED` 、 `PRM_SCREEN_LOCK_ENABLED`
-   反调试/反注入（ `io.castle.highwind.signals.NativeSignals` 的一组 native 方法）： `PRM_BACKTRACE_FINGERPRINT` 、 `PRM_LOADED_LIBS_BUILD_IDS` 、 `PRM_THREAD_SIGNALS` 、 `PRM_SECCOMP_STATUS` 、 `PRM_FOPEN_TIMING_AVG` 、 `PRM_FEATURES_BITMAP` 、 `PRM_PROCESS_NAME` 、 `PRM_ACCESS_FLAGS` 、 `PRM_HOTNESS` 、 `PRM_INIT_TIME_DIFF` 、 `PRM_LAST_TOKEN_DURATION_US` 等
-   `PRM_CERTIFICATEHASH` 、 `PRM_APP_FINGERPRINT` 、 `PRM_BUILD_TYPE` 、 `PRM_VENDOR_SECURITY_PATCH` 、 `PRM_RELEASE_API_LEVEL` 、 `PRM_PROXY`

**设备/硬件**： `PRM_DEVICE_TYPE` 、 `MANUFACTURER` 、 `MODEL` 、 `ARCHITECTURE` 、 `CPUCOUNT` 、 `CPUFAMILY` 、 `CPU_FEATURES` 、 `CPU_IDENTITY` 、 `MAX_CPU_FREQ` 、 `MEMORY` 、 `STORAGE_TOTAL/AVAILABLE` 、 `SCREEN` 、 `DENSITY` 、 `GPU_INFO` 、 `HW_EGL` 、 `HW_PRODUCT` 、 `HW_TARGET` 、 `HW_FINGERPRINT` 、 `SENSOR_COUNT` 、 `SENSOR_AVAILABILITY` 、 `SENSOR_NAME_VENDOR_FINGERPRINT` 、 `CAMERA_*` （分辨率/焦距/能力…）、 `SIM_STATES` 、 `CARRIERNAME` 、 `NETWORK_INTERFACES` 、 `NETWORK_ROAMING` 、 `BOOT_ID` 、 `BOOT_TIME` 、 `BOOT_COUNT` 等

**环境/应用**： `PRM_OS` 、 `OSNAME` 、 `API_LEVEL` 、 `RUNTIME_VERSION` 、 `TIMEZONE` 、 `LANGUAGE` 、 `PREFERRED_LANGUAGES` 、 `USER_AGENT` 、 `APPNAME` 、 `APPVERSION` 、 `INSTALLATIONSOURCE` 、 `PLAY_SERVICES` 、 `WIDEVINE_ID` 、 `WIDEVINE_SECURITY_LEVEL` 、 `WIDEVINE_SYSTEM_ID` 、 `PRM_ANDROID_ID` 等

**动态行为指纹**：加速度计/陀螺仪/地磁（ `MAGNETIC/GYRO/ACCELEROMETER` ）、 `PRM_ACCEL_ENERGY` 、 `PRM_GYRO_ENERGY` 、 `PRM_TIME_TO_FIRST_MOTION` 、 `PRM_MOTION_BURST_COUNT` 、 `PRM_REST_DURATION` 、电池电量/温度/电压/循环、 `PRM_SCREEN_BRIGHTNESS` 、 `PRM_IN_FOREGROUND` 、 `PRM_ACTIVE_TIME` 等

外加一堆模拟器检测特征字符串： `/dev/qemu_pipe` 、 `/dev/socket/qemud` 、 `goldfish` 、 `ranchu` 、 `genymotion` 、 `vbox86` 、 `nox` 、 `BlueStacks` 、 `waydroid` 、 `droid4x` 、 `Android SDK built for` 、 `/data/bluestacks.prop` ……

信号采集/序列化的大致结构（静态还原）：

```kotlin
// cas.f0.a(...) —— 采集器，把一堆 PRM_* 包装成 a1(id, value, type)
override fun a(timings: LongArray, ...): c1 {
    val out = ArrayList<a1>()
    out += a1(id = 0, value = androidId, ...)
    out += a1(id = 1, value = nativeSignals._s() shl 3, ...)
    out += a1(id = 2, value = nativeSignals.o(), ...)
    // ... 每个 PRM_* 一个条目（root 检测 / 模拟器 / boot 状态 / 电池 / 传感器 / 相机 / 网络 ...）
    return c1(out)
}
// 序列化：cas.q0.a(String, String, Map) → length-prefix(cas.y0) + 转义(cas.y1) + 组合(cas.e1)
// 最后交给 libcas.so（cas.j0.h）加密 → cas.h.a([B]) 做 Base64
```

### 我们是怎么绕过的

回头看，其实没有改 `castle_token` 本身，而是让 Castle 采集到的信号“变干净”了：

| 修改前（被拒） | 修改后（成功） | 影响到的信号 |
| --- | --- | --- |
| `ro.boot.verifiedbootstate=orange` 、 `ro.boot.flash.locked=0` 、 `ro.boot.vbmeta.device_state=unlocked` 、 `sys.oem_unlock_allowed=1` | PIF 的 `post-fs-data.sh` / `service.sh` 用 `resetprop_if_diff` 改成 `green` 、 `1` 、 `locked` 、 `0` ，外加 `ro.boot.veritymode=enforcing` | verified boot 状态枚举（ `cas.w` GREEN/YELLOW/ORANGE/RED）等 |
| Magisk 的 `/product/bin/su` 、 `/data/adb` 、overlay 挂载对 X 进程可见 | **Shamiko** （Zygisk + DenyList， `com.twitter.android` 在名单里）对 X 进程隐藏 Magisk/Zygisk 挂载和痕迹 | `PRM_ROOT_DETECTION` 等 root/环境检测信号 |
| debug 类属性 | PIF `resetprop` 兜底： `ro.debuggable=0` 、 `ro.secure=1` 、 `ro.build.tags=release-keys` 、 `ro.build.type=user` | `PRM_DEBUG_MODE` 等 |

所以时间线合起来就是：

1.  解锁 BL + Magisk → Castle 采到 root/ORANGE 等风险信号 → `castle_token` 带“脏数据” → X 服务端拒绝 → “抱歉，目前不允许你登录。”；
2.  装 Shamiko + PlayIntegrityFork → 隐藏 root、伪装 boot 状态 → Castle 重新生成 token（密文内容变了）→ X 服务端放行 → 登录成功；
3.  Burp 截获逐项回退验证：旧 token 拒、篡改新 token 拒、全新 token 过 → 确认 `castle_token` 是决定字段。

### 顺带说两句

-   `X-Attest-Token` / `X-Attest-Signature` 这一套（硬件 Key Attestation 以及 Play Integrity 的 `verify_play_integrity_attestation_v2` ）在这台机器上，硬件那条一直能签出 token，Play Integrity 一直 214，但 **两者都不影响本次登录结果**，纯属干扰项；
-   旧 `castle_token` 被拒也不能 100% 排除“过期/一次性失效”的因素，但“改前旧 token 拒、改后新 token 过、两次请求唯一内容差异就是 castle_token、篡改新 token 同样被拒”这组事实足够定位它；
-   `libcas.so` 内部的加密/签名算法没有继续逐指令逆向（也没必要，token 是给 Castle 服务端解的）。

## 收尾

整个流程一句话总结：

> 登录被拒 → 网页版对照排除账号/网络 → 拉 APK 静态分析锁定候选风控组件 → Frida 复现登录抓到 70 字节拒绝报文 → 抓网页版登录做对比 → 上 Shamiko + PlayIntegrityFork 隐藏 root/伪装 boot 状态 → 登录成功 → 重新抓包发现唯一变化是 `castle_token` → Burp 逐项回退/篡改验证 → 逆向 Castle SDK 确认它采集的 `PRM_*` 信号（root 检测、verified boot 状态等）被我们的隐藏/伪装改干净了。
