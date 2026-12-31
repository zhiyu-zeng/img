---
title: 【看雪】客户端底层迁到 Rust 之后，逆向到底变了什么——以接口签名和 MQTT 长连接为例
source: https://bbs.kanxue.com/thread-294104.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-31T14:04:28+08:00
trace_id: 3ab17f33-e29d-41af-a1ee-c8377e1f3e61
content_hash: 4975bd85419a638d4b83851a921cb1ca27128fd97d7407758c5c4fa78cfa2cd4
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 44775244-d011-81df-a27c-dd60452590b0
ioc: null
---

> 说明：本文基于自己公司 App 的授权安全评估整理，文中涉及的包名、类名、so 名、域名、密钥、路径和抓包样本均已脱敏或替换。仅讨论移动端安全测试与防护思路，请勿用于未授权的第三方应用。

## 引子

自己公司 App 的客户端底层核心代码已经用 Rust 重写了一遍，和几年前完全不是一个路子了。以前大部分逻辑都在 Java/Kotlin 层，jadx 打开基本能看个七七八八，签名在哪个拦截器里、加密调了哪个类、网络请求走的哪个 OkHttp 拦截器，顺着调用栈都能摸出来。现在的情况是：Activity 和 UI 还是 Kotlin，但签名、加密、MQTT 长连接、甚至一些网络底层，都挪到了 Rust 写的 so 里，Java 层只剩一层薄薄的调用代码。

一开始我还是按老习惯来：jadx 搜关键字、objection hook 方法、抓包改参数。结果发现很多地方行不通了：

-   Java 层搜 `sign` ，搜出来的是个空壳方法，真正的算法压根不在 dex 里；
-   Frida 挂上拦截器，发现它只往请求里塞了几个公共参数，签名在后面的 native 层算的；
-   抓包想解密 MQTT over TLS，按以前的办法装证书、hook `libssl` ，完全没反应，因为底层用的是 rustls，静态编进 so 了，根本不走系统 OpenSSL。

这篇文章就把这两个月碰到的几个事串起来讲讲：客户端迁到 Rust 之后，逆向到底哪些地方变了、哪些老办法还能用、哪些得换思路。Rust 客户端逆向涉及的面很多，这篇只挑自己实际碰到的两个案例来讲，一个是接口签名，一个是 MQTT 长连接的 TLS 抓包。

## 先看 Rust 代码在 Android 上怎么跑

在讲逆向之前，得先知道 Rust 模块在 App 里长什么样。现在比较常见的做法是用 **uniffi** 把 Rust 代码暴露给 Kotlin。

大概流程是这样：Rust 侧写核心逻辑，在函数上加 `#[uniffi::export]` ，编译成 `.so` ；然后 uniffi-bindgen 根据 so 自动生成一份 Kotlin 胶水代码，比如：

```bash
cargo ndk -t arm64-v8a build --release
uniffi-bindgen generate --library ./libdemo_core.so --language kotlin --out-dir ./src
```

生成的 Kotlin 文件里，看起来就像普通类一样有方法可以调，Android 工程师把 so 和这些 Kotlin 文件一起打包进 APK 就行，基本的 FFI 细节都被屏蔽掉了。真正跨语言边界的地方，是 so 里导出的若干 C ABI 函数，以及 uniffi 生成的那层 JNI 桥接。

这对逆向有两个直接影响。

第一， **Java 层能看到的东西少了**。算法的入口还在，但只是一个调用 native 方法的壳，点进去看不到实现。以前靠 jadx 按类名、方法名、字符串定位的做法，能定位到“调用了哪个库”，定位不到“算法怎么算的”。

第二， **so 通常被裁剪过**。Rust 在 `Cargo.toml` 里可以配 `strip = true` ，编译时把符号表和调试信息都去掉。我们看到的对比是同一个库，不 strip 五十多兆，strip 完四兆多，体积小了一个数量级，代价就是 IDA 打开满屏的 `sub_xxxx` ，没有函数名可看。Rust 标准库本身会带一些符号，关键字还能搜到，但业务函数名基本都没了。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/654afd1632d9cbb4.webp)

明白了这两点，后面的事情就好理解了：逆向的重心从“读 Java 代码”变成了“面对一个无符号的 native 二进制，从字符串、常量、调用边界和运行时行为反推逻辑”。

## 案例一：接口签名“消失”在 Java 层

### 现象

抓包看请求，有两个地方和签名有关：请求体里有个 `__sign__` 字段，32 位十六进制；请求头里还有 `x-client-signature` ，格式是 `v1-<32位十六进制>` 。用代理改一个业务参数，服务端立刻返回签名错误。

按经验，先看 Java 层有没有统一拦截器。jadx 搜 Retrofit 的 `OkHttpClient` 构建处，能看到两个客户端实例，一个普通 OkHttp，一个带 Spark 之类的拦截器。搜 `__sign__` 和 `x-client-signature` 也能搜到几个类，看起来像是签名逻辑。但仔细看代码就发现问题：这些类只是加了几个公共参数，把签名类型塞进 request 的 tag 里，后面调了一个 native 方法就结束了，没有 MD5、没有排序拼接。

再往深了看，客户端做了双栈：根据一个版本开关决定走 Java 网络栈还是 native 网络栈。当前版本走的是 Rust 编译的 so，通过 uniffi 调进去。抓包看 UA 也印证了这点：native 栈的 UA 末尾会带一个自定义后缀，和 Java 栈不一样。也就是说， **真正算签名的地方在 so 里，Java 层看到的只是参数预处理**。

### 静态分析：没有符号表，从字符串开始

拿到 so，先看体积和结构。几十兆的 so，符号表已经剥掉，函数名全是地址。不过实际打开 IDA 会发现并不是所有名字都没了：uniffi 生成的跨语言导出函数、一些 Rust 库的符号还会以特定前缀保留下来，比如 `uniffi_xxx_checksum_method_xxx` 、 `core::ptr::drop_in_place` 、 `rumqttc::...`，这些名字本身就能说明模块用了 uniffi 和哪些 crate；真正的业务内部函数才彻底变成 `sub_xxxx` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9930a77bef2973b5.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f3d197fcf2f36373.webp)

还好 Rust 编译出来的二进制里会保留很多有用的字符串：

-   `body_sig.rs` 这类 panic 信息里的源文件名，能说明有个专门的签名中间件；
-   模板字符串，比如头名生成用的格式串、 `v1-{}` 这种前缀；
-   错误提示，比如 `"DebuggerAttached"` 、 `"invalid signature"` ；
-   看起来像密钥的长串。注意不要看见长串就认定是密钥，也可能是 base64 表、常量表或者某种配置，后面要靠调用上下文验证。

光有字符串还不够，得知道“谁引用了这些字符串”。在 ARM64 里，把字符串地址加载到寄存器一般用 `ADRP` + 加偏移的指令组合。没有符号表的时候可以写个小脚本扫一遍 so，把每条 `ADRP` 解码出来，再看后面几条指令里有没有对同一寄存器的 `ADD/LDR` ，把“页地址 + 页内偏移”还原成完整地址，最后筛出引用目标字符串的函数地址。

这个过程里踩了个小坑：一开始按常见映射关系算虚拟地址，结果读出来的 rodata 全是乱码。后来解析 ELF 的 program header，发现这个 so 的 `.text` 段和文件偏移之间有个固定的偏移差， `RO` 段和 `text` 段的映射规则不一样，修正之后才对上。

顺着引用找到几个可疑函数，IDA 反编译进去看，算法其实不复杂，两轮 MD5：

-   第一轮把请求参数整理后拼成字符串，尾部拼上 AppKey，算一个中间结果 `h1` ；
-   第二轮把 `h1` 和一个 32 位的十六进制串 `X` 拼起来再算 MD5，得到最终的 `__sign__` 。

这里有几个细节是静态看伪代码很容易看错的。参数拼接的顺序是按 key 的字节序 **降序**，不是升序；拼法是 `k:v` 直接用空串连起来，没有 `&` 也没有 `=` ；参与签名的参数比想象中多，几个 `__` 开头的公共参数也在里面，只把 `__sign__` 自己排除了。还有一个更坑的地方：代码里有个字段叫 `serverTimestamp` ，getter 叫 `get_online_timestamp` ，名字看意思像是时间戳，但动态 hook 打出来发现它在一次会话里是固定不变的 32 位十六进制，后来才知道那是服务端下发的会话令牌。这就是 **反编译误读 + 命名误导** 叠在一起，光看静态代码很容易得出错误结论。

### 动态验证：Frida 仍然好用，只是要懂 Rust 的 ABI

静态分析得出算法之后，必须拿真实样本验证一遍。Frida 在 native 层仍然是最顺手的工具， `Interceptor.attach` 挂在 `base + offset` 上，可以打印入参和返回值。麻烦的地方在于，Rust 编译后的调用约定和 C 不太一样，要能看懂几个常见形态：

1.  **返回 `String` 的函数**：通常不是直接返回一个指针，而是通过调用者传进来的 `sret` 指针写结果。Rust 的 `String` 一般是三字长结构（ptr、cap、len），具体布局在不同版本和优化级别下可能不同，需要结合汇编确认。
2.  **返回 `Result<String, Error>` 的函数**：会多一个 tag 或者 niche 字段表示 Ok/Err。动态 hook 的时候如果直接按 `char*` 读参数，很可能读到的是结构体字段而不是字符串。
3.  **字符串读取**：Rust 的 `&str` 是 ptr + len，不带 `\0` ，所以不能用 `readCString` ，要按 `ptr.readUtf8String(len)` 读。

下面这段是自己用的 hook 片段，大意是对几个可疑函数分别挂上入参和返回值打印：

```javascript
var base = Process.findModuleByName("libdemo_core.so").base;

function readStr(p, len) {
    if (p.isNull() || len <= 0 || len > 65536) return null;
    return p.readUtf8String(len);
}

// 第一轮签名构造
Interceptor.attach(base.add(0x21B218), {
    onEnter: function (args) {
        // sret 和参数位置按实际反编译结果调整
        this.sret = ptr(this.context.x8);
    },
    onLeave: function () {
        // 从 sret 读返回的 String
    }
});
```

实战中更有用的不是 `onEnter` 打印参数，而是 hook 中间过程，比如 `md5_update` 这种会把原始数据喂给哈希函数的点。在 MD5 update 上挂一下，能看到喂进去的明文长什么样，比猜排序规则靠谱得多；再对参数写入函数挂一下，能看到最终塞进请求体的字段名和值。几轮下来，完整的签名原文、排序方式、第二轮拼接的 `X` 从哪儿来，就都对上了。

### 离线验证与闭环

最后我把抓到的一条真实请求原样存下来，写个 Python 脚本按还原的算法离线算一遍，和抓包里的 `__sign__` 对比，一致之后再改再加上第二层 `x-client-signature` 一起验证。两层都通了之后，就可以在测试环境里改业务参数、重算签名、构造请求了。

顺带还解决了一个问题： `X` 是服务端下发的，每次会话会变。抓包看到它来自一个检查类接口，响应是 Base64 字符串，解出来其实是 AES 加密的 JSON，密钥就在 so 里某个字符串附近。把响应解密拿到 `data.timestamp` ，和 Frida 打出来的 `X` 对上，整个链路就闭环了。到这一步，改参数重放已经不需要一直挂着 Frida 了。

### 这件事和纯 Java 签名有什么不一样

回头看，算法本身没有变得更复杂，两轮 MD5 放到 Java 里半小时就能逆出来。变的是成本分布：

-   定位成本高了：要在没有符号的 so 里靠字符串交叉引用找函数，还要识别 Rust 的字符串和结构体布局；
-   验证成本高了：Rust 返回值约定、泛型和内联让 hook 点不好找，经常得先读汇编确认调用约定；
-   但工具成本没变：Frida、IDA、抓包、离线比对这套方法完全通用，只是对汇编和 ABI 的要求高了一截。

## 案例二：MQTT 长连接，老的 TLS 解密套路失灵

第二个例子更有意思。某个功能用了 MQTT over TLS 的长连接，要做安全测试就得先能解密流量。以前的做法很成熟：Root 设备把代理 CA 装成系统证书，抓包工具做中间人，如果 App 做了证书绑定再考虑 hook 系统库。结果这次按老流程走完，抓包工具直接报错：

```python
Client TLS handshake failed. The client does not trust the proxy's certificate
for xxx.example.com (tlsv1 alert unknown ca)
```

意思很清楚：客户端不认代理的证书。问题是代理 CA 明明已经装进系统证书目录了，其他 App 和同 App 的 HTTP 请求都正常，只有这个长连接不行。

### 第一步：找是谁发起的 TLS

先搜这个域名和端口出现在哪些地方。dex 里没有，最后在一个 Rust 编译的 so 里找到了，旁边还有一串特征字符串，比如 `rustls-native-certs` 、 `/system/etc/security/cacerts` 、 `SSL_CERT_FILE` 、 `SSL_CERT_DIR` 。

看到这几个串就有数了：这个连接不是 Java 的 SSLSocket 发的，是 Rust 侧用 rustls 发起的，并且用 `rustls-native-certs` 去读系统证书目录。继续看字符串还能发现，这个版本的证书加载逻辑只解析 PEM 格式，不认 DER。

问题到这里就基本清楚了：测试机上把用户证书挂进系统目录的模块，挂进去的是 DER 格式文件；Java 的 TrustManager 认 DER，所以 HTTP 请求没问题；Rust 这边按 PEM 解析失败，相当于这个证书根本没装进去。解决办法不复杂：把代理 CA 以 PEM 格式放到它实际读取的系统证书目录，确认权限和文件名没问题，再重启或者让模块重新挂载。

### 第二步：客户端证书和私有 CA

代理这一关过了，新的问题又来了。TCP 连上之后很快断开，抓包只看到一个 ClientHello 和后续的加密数据，MQTT 的 CONNECT 包出不来。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f8ff2f9933ef8572.webp)

排查下来是两层问题叠着：

-   服务端要求客户端证书（mTLS）。抓包工具配置的客户端证书目录是按 SNI 精确匹配文件名的，缺了当前域名对应的那一份，所以代理发给上游时没有带客户端证书；
-   上游服务器证书是一个内部私有 CA 签的，而且服务端只发叶子证书，不发完整链。抓包工具默认要校验上游证书，找不到签发者就主动断开，表现就是客户端侧看似握手成功，几十毫秒后连接被关掉。

定位方法其实很笨但有效：直接拿 openssl 或者 Python 直连上游，带不带客户端证书分别试，带的时候握手成功、连接不断，说明服务端没有挑证书指纹；再检查 mitmproxy 的日志和配置，确认是上游校验失败，把 `ssl_insecure` 打开跳过上游校验就好了。当然这只适合测试环境，别拿去线上用。

### 为什么 hook libssl 这次不管用

解 HTTPS 的时候，大家习惯遇到证书绑定就去 hook `libssl.so` 里的 `SSL_get_verify_result` 或者 `SSL_read/SSL_write` 。这次完全没用，原因是 Rust 的 rustls 是纯 Rust 实现的 TLS， **编译的时候静态链接进业务 so 了**，运行时压根不会加载系统的 `libssl.so` ，自然也没有什么导出符号可 hook。

这是迁到 Rust 之后一个很典型的变化：原来你做 TLS 层面的干预，靠的是系统库或者 Java 层的统一入口，现在每个 Rust 组件都可以自带一套网络栈（rustls、tokio、rumqttc 这样的组合），这些库静态打包进 so，类的名字和方法名都被裁掉，系统层的 hook 点直接消失。想观测流量，要么从代理和证书入手，要么去 hook 这个 so 里的具体函数，要么直接分析协议帧。

### 协议解码也不完全按标准来

拿到明文流量还没完。MQTT 5 的 PUBLISH 报文里，payload 是 gzip 压缩的 JSON。这里有两个细节：

1.  客户端发上去的 gzip 头是非标准的 9 字节（正常 gzip 是 10 字节，少了 OS 字段），用标准 gunzip 解会报 `invalid stored block lengths` 。解决方法是跳过这 9 个字节，拿后面的 deflate 数据自己解压；服务端发回来的是标准 10 字节头，按正常流程解就行。
2.  mitmproxy 的 TCP 消息是按分段回调的，MQTT 帧经常跨段，直接按单条消息解析会失败，必须针对每个 flow 自己缓冲拼帧，再按 MQTT 的剩余长度字段切出完整报文。

这两个坑都不难，但文档里不写，只能自己抓几次包试出来。做完之后把解析脚本挂成 mitmproxy 的 addon，输出解码后的 JSON，后续分析协议字段就方便了。

## 那到底变了什么

两个案例讲完，回到标题的问题。我的感受是，Rust 并没有让逆向变成不可能，它改变的是 **问题的分布**：

| 环节  | 以前（Java/Kotlin 为主） | 现在（Rust + uniffi + 自研网络栈） |
| --- | --- | --- |
| 找入口 | jadx 搜类名、方法名、字符串 | Java 层只能找到调用壳，要跟到 uniffi/JNI 边界 |
| 读逻辑 | 反编译 dex 看 Java 代码 | 面对无符号 so，读汇编/伪代码，靠字符串、panic 信息、crate 特征定位 |
| 改运行时 | 直接 hook Java 方法、改字段 | Frida 仍可用，但要按 so 偏移挂 hook，懂 Rust ABI 和返回值约定 |
| 解网络流量 | 装系统证书、hook 系统 OpenSSL 或 TrustManager | 可能面对 rustls 等静态链接的网络栈，系统层 hook 无效，得从证书或协议层入手 |
| 协议解析 | 现成插件多，格式相对标准 | 自定义库多，细节可能和标准不完全一致，要自己写解析 |

具体来说，还有几点体会：

**字符串和 panic 信息仍然是宝藏。** Rust 编译默认会带不少源码路径和 panic 信息，虽然 strip 之后函数名没了，但字符串和它所在的位置还能用来反推模块结构。配合交叉引用和运行时 hook，定位函数的效率比纯盲猜高很多。

**FFI 边界反而成了稳定的切入点。** 不管 Rust 内部怎么内联、怎么泛型、怎么用异步运行时，它总要通过 uniffi 或 JNI 导出有限的几个函数给 Kotlin 调。这些导出函数名相对稳定，hook 住它们看参数和返回值，往往比直接去 so 里找算法快。上面签名案例里，一开始就是通过 Java 层那个空壳方法找到 native 入口的。

**Rust 的“难”更多是噪音，不是屏障。** 泛型单态化、trait 动态分发、async 状态机、内联优化会把调用链拉得很长，IDA 里交叉引用一堆，看着比 Java 乱得多。像 MQTT 这类组件， `Client` 发请求、 `EventLoop::poll` 驱动状态机、最后经 `framed.flush → mio → libc::send` 发出去，整条链都编进 so 里，静态看起来就是一大团状态机；所以这类问题我们更多是从证书、流量和协议帧入手，而不是硬啃完整调用链。但核心算法还是那几行：排序、拼接、哈希、加密，逻辑不会因为语言变了而变得不可理解。只要肯花时间，配合动态验证，基本都能还原。

**防守方视角也一样：Rust 提高的是成本，不是安全性。** 只要密钥、算法和会话逻辑放在客户端，就有被还原出来的可能。Rust 化能挡住一部分只会用 jadx 和现成脚本的人，但挡不住愿意读汇编、写 Frida 脚本的人。真正有效的防护仍然是那些老话：密钥不硬编码、关键决策放服务端、签名绑定时间戳和一次性随机数、结合设备指纹和风控评分、做完整性校验和反调试，把这些组合起来提高攻击成本。

## 结尾

这两套东西折腾下来，最大的感受是：逆向的方法论其实一直没变——先抓包确定输入输出，再定位实现位置，静态看逻辑，动态做验证，最后离线对齐结果。变的是每一层用的工具和需要懂的知识：Java 时代要熟 jadx、 Smali、Frida 的 Java API；现在还得能看 ARM64 汇编、懂 ELF 结构、认得 Rust 的返回约定和常见 crate 的特征。门槛确实高了些，但对我们做安全测试和防守的来说，知道这些总比拼“用了 Rust 是不是就安全了”要踏实。

文中涉及的所有分析都在自建 Demo 和授权测试中完成，欢迎看雪的朋友交流指正。
