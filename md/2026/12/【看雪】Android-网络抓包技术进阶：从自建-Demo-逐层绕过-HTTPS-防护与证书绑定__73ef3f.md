---
title: 【看雪】Android 网络抓包技术进阶：从自建 Demo 逐层绕过 HTTPS 防护与证书绑定
source: https://bbs.kanxue.com/thread-294093.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-30T17:21:49+08:00
trace_id: d3670cae-bf81-4674-a439-070389e57fbf
content_hash: ea68bb87ecc3f1415ff037d9e6c3964531df2cc7f5857154286942ccd15f47ed
status: synced
tags:
  - 看雪
  - 协议分析
  - Frida
series: null
feed_source: 看雪·Android安全
ai_summary: 从自建 Demo 逐层加防护再逐层绕过，梳理 Android 抓不到 HTTPS 包时的排查顺序与绕过手段：代理不走流量、证书不被信任、SSL Pinning、直连 Socket 各有对应解法。
ai_summary_style: key-points
images_status:
  total: 63
  succeeded: 0
  failed_urls:
    - upload/attach/202612/1040522_CYKYP5TV5Y52ZSS.webp
    - upload/attach/202612/1040522_ZSKXDQSJ4G62XBM.webp
    - upload/attach/202612/1040522_7FSJ84DJKQD6RHV.webp
    - upload/attach/202612/1040522_WQMURZXPF5QH6YJ.webp
    - upload/attach/202612/1040522_FQSEQ3CSVYQJF25.webp
    - upload/attach/202612/1040522_YVXMGEYV6FKX4QD.webp
    - upload/attach/202612/1040522_35SQBHT344A8RCN.webp
    - upload/attach/202612/1040522_V5MYA7GGEXMKQXN.webp
    - upload/attach/202612/1040522_QA4T4XQZJU7URMY.webp
    - upload/attach/202612/1040522_KJPWVSF2QSGPZ4D.webp
    - upload/attach/202612/1040522_5DCUPH3QUYMENCQ.webp
    - upload/attach/202612/1040522_HYWHNPWQ8ADYPFF.webp
    - upload/attach/202612/1040522_4C5NZWRP2HQ47J6.webp
    - upload/attach/202612/1040522_NN5977Q3FC59FW7.webp
    - upload/attach/202612/1040522_HP93ZBDUHDGW5J2.webp
    - upload/attach/202612/1040522_83ZKWHDCHVCPE7Y.webp
    - upload/attach/202612/1040522_Q47DDU63M2Q58ZQ.webp
    - upload/attach/202612/1040522_T73KVSP9968KJ9N.webp
    - upload/attach/202612/1040522_TBSCVR8ECG3SHC6.webp
    - upload/attach/202612/1040522_4GPD9B2QEN2TENF.webp
    - upload/attach/202612/1040522_6W5WDX5TVP39MCJ.webp
    - upload/attach/202612/1040522_6APW4FNQVCZV4GC.webp
    - upload/attach/202612/1040522_BYHGFHBD9KV76D9.webp
    - upload/attach/202612/1040522_VGTTSUWVMZ2EVFH.webp
    - upload/attach/202612/1040522_E3FKUTD9XG6D2WT.webp
    - upload/attach/202612/1040522_2K8G5ATJ3DKWY2M.webp
    - upload/attach/202612/1040522_E8F7MSZ8FXSHNBX.webp
    - upload/attach/202612/1040522_D863FNT79TXWRMY.webp
    - upload/attach/202612/1040522_883XGA9EC29FGBM.webp
    - upload/attach/202612/1040522_GC4WJNCNZWBW3QW.webp
    - upload/attach/202612/1040522_TMPY23G5ZE3U84B.webp
    - upload/attach/202612/1040522_7B8GMJ7DC9SJ33G.webp
    - upload/attach/202612/1040522_YNU6HXM9U84FBXP.webp
    - upload/attach/202612/1040522_RSA7QTKFY2PPSFK.webp
    - upload/attach/202612/1040522_H4HDGC58GB3G5K3.webp
    - upload/attach/202612/1040522_P3WWRW3YFV5J835.webp
    - upload/attach/202612/1040522_CVMRNDDYV7YVUAC.webp
    - upload/attach/202612/1040522_B5447B3THK7ECHR.webp
    - upload/attach/202612/1040522_BEEERBXTRMRUB3S.webp
    - upload/attach/202612/1040522_BG92GGEXBM6N53P.webp
    - upload/attach/202612/1040522_DE5828B6AHWJ37Z.webp
    - upload/attach/202612/1040522_J8X8ZKPM3KY4CZE.webp
    - upload/attach/202612/1040522_3GSDGHYYNAFXHBU.webp
    - upload/attach/202612/1040522_9ASXKTGBQHUZCKM.webp
    - upload/attach/202612/1040522_X27FQF8QAP4BQWX.webp
    - upload/attach/202612/1040522_YNJ43PY88SFQYYP.webp
    - upload/attach/202612/1040522_7FGQNUUADK75P6S.webp
    - upload/attach/202612/1040522_4PSKYCFPFANAEUH.webp
    - upload/attach/202612/1040522_GFCDAYRFMF5A7YU.webp
    - upload/attach/202612/1040522_BK3HCPD3W665NWF.webp
    - upload/attach/202612/1040522_GR2B7CGWP64BA86.webp
    - upload/attach/202612/1040522_UYYYC4GEH8XE7HN.webp
    - upload/attach/202612/1040522_2QPH2NSD8FCK7NS.webp
    - upload/attach/202612/1040522_HPVPPFVW42KRGGY.webp
    - upload/attach/202612/1040522_6V96RU7W5NDQQB3.webp
    - upload/attach/202612/1040522_TZ6Y99AKA4HGBTA.webp
    - upload/attach/202612/1040522_UHESF658678AFGU.webp
    - upload/attach/202612/1040522_WHTENG9F4KSDYR9.webp
    - upload/attach/202612/1040522_JBAVTNB7YP2FV8V.webp
    - upload/attach/202612/1040522_RBMK2PK54C2T8HR.webp
    - upload/attach/202612/1040522_6GFYZRMPMTY2SM6.webp
    - upload/attach/202612/1040522_XJTGB3RWZ7YTZMQ.webp
    - upload/attach/202612/1040522_2JXKDX57K226Z5W.webp
notion_page_id: 44675244-d011-8132-8fda-d253b1cc061f
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 从自建 Demo 逐层加防护再逐层绕过，梳理 Android 抓不到 HTTPS 包时的排查顺序与绕过手段：代理不走流量、证书不被信任、SSL Pinning、直连 Socket 各有对应解法。
> 
> - **代理失效根源：** 流量能否被抓到，首先取决于系统代理是否生效。OkHttp 默认使用 `ProxySelector.getDefault()`（`DefaultProxySelector`），而 Android 在 `ActivityThread.handleBindApplication` 中通过 `ConnectivityService.getProxyForNetwork()` 获取 Wi-Fi 代理配置并写入系统属性，因此设置 Wi-Fi 代理即可抓包。
> - **Socket 直连绕过代理：** `SSLSocketFactory.createSocket(host,443)` 会依次调用 `InetAddress.getAllByName()` 和 `getaddrinfo()`，把 host 解析成 IP 后直连，全程没有读取任何代理配置；因此 Wi-Fi 代理抓不到，只能改用 VPN/Brook（`txthinking/brook`，Go 编写的跨平台 MITM 抓包工具）在网络层引流。
> - **证书信任：** Android 7.0 及以后系统默认不信任用户证书，必须把证书写入系统区 `/system/etc/security/cacerts/`。先用 `openssl x509 -inform DER -subject_hash_old` 计算旧式哈希，再把证书重命名为 `<hash>.0`，然后执行 `adb push` 推送、`mount -o remount,rw /system` 挂载、`chmod 644` 设置权限并设置 `chown root:root`；也可以使用 Magisk 的 `trustusercerts` 模块。
> - **Pinning 绕过：** OkHttp 的 `CertificatePinner.check$okhttp()` 可由 Frida 直接返回而绕过；自定义 `TrustManager` 可在 `SSLContext.init()` 处遍历匿名类后 Hook `checkServerTrusted`；native 例子用 `Interceptor.attach` 替换 `mbedtls_ssl_conf_verify` 的回调指针，并把 `pin_state.matched` 置为 1。
> - **通用明文 Hook 点：** Java 层可 Hook `SSLSocket/SSLEngine/HttpsURLConnection` 的读写、`OkHttp` 的 `RealConnection.connectTls()`；Native 层可 Hook OpenSSL/BoringSSL、mbedtls、wolfSSL 的 `SSL_write/SSL_read`、`mbedtls_ssl_write/read` 作为总入口。

> 声明：本文仅用于授权安全测试与学习研究，目标为自建 Demo 与公开测试站点。上篇：《Android 网络抓包原理》。

基于对《01. Android 网络抓包原理》的理解，大家对 HTTPS 抓包的基本原理已经有了清晰的认知：Charles 作为中间人代理，通过动态签发证书完成 TLS 握手，从而解密 HTTPS 流量。我们也知道了 Android 7.0 之后系统不再默认信任用户证书，以及 SSL Pinning、双向认证等概念。

但知道"是什么"和解决"为什么抓不到"之间，还有一段实战的距离。接下来，我们将从自己编写的一个简单的 Demo App 入手，亲手为它添加一层又一层的网络防护，然后一层一层地攻破它。你会亲眼看到：

-   为什么加了这行代码，Charles 就抓不到了？
-   为什么那个 App 明明用了 OkHttp，流量却根本不经过代理？
-   为什么证书已经信任了，握手还是失败？

## 一、浏览器请求抓包

### charles安装与配置

安装与激活都很简单，这里就不多赘述了，按照下面方式安装与激活就可以了，我们先不安装根证书，直接抓https的包，看看会发生什么。

> [charles安装与配置](https://cloud.tencent.com/developer/article/1969260)
> 
> [Charles 官网（下载）](https://www.charlesproxy.com/)

### 手机浏览器未安装证书抓https包时的表现

我们用 `https://www.zhihu.com` 来演示，下面是他正常请求时候的样子

![⚠️ 图片托管失败 · 图片描述](#web-clip-image-hosting-failed)

接下来我们为手机配置wifi代理，代理到我们主机的ip和端口

然后在Charles的SSL proxying 配置如下，抓取所有443端口的请求

使用手机内置浏览器访问

```
https://www.zhihu.com
```

请求此网址后会弹出一个安全警告

我们点击 `查看证书`

可以发现这个是charles为 `*.zhihu.com` 动态生成的证书，读过上篇的一定知道，动态证书在TLS握手阶段会去验证是否可信，由于我们没有安装根证书，所以这里TLS握手会被拒绝连接，此时查看charles，发现一个 `http://www.zhihu.com` 的请求被拒绝了。

返回上个弹窗，接下来我们点击继续

可以看到可以正常进入知乎页面了

返回 `charles` 查看抓包情况

如图所示，在我们手动点击了“继续前往”之后， `http://www.zhihu.com` 的 HTML 页面确实可以正常访问了。然而，仔细观察页面会发现，所有的网站图片、样式统统无法显示。再看 Charles 的左侧抓包列表，密密麻麻全是属于 `static.zhihu.com` 的红色 `unknown` 失败记录。这又是怎么回事呢？有人可能会纳闷：“Charles 动态生成的不是 `*.``zhihu.com` 的泛域名证书吗？既然已经覆盖了图片域名，而且我都点过继续了，为什么图片还是加载不出来？” 要解开这个谜团，我们需要重新审视一下我们刚才点击“继续”时，浏览器底层到底做了什么？

翻阅了一下 Chromium 官方的 [Web 平台安全指南](https://chromium.googlesource.com/chromium/src/+/refs/tags/128.0.6613.5/docs/security/web-platform-security-guidelines.md) (Web Platform Security guidelines)，以下内容解释了我们遇到的上述情况：

> “Communicating site identity and security indicators should only be done through browser-controlled UI.”（传递网站身份和安全指标只能通过浏览器控制的 UI 进行。）

-   浏览器有极度严格的权限分级。涉及到“安全、信任、证书”的信息，只有浏览器系统本身（即有权弹窗的主线程）才有资格处理，任何网页或后台代码都无权插手。

> “Interstitials (e.g., SSL error pages) are shown in the content area but are browser controlled committed navigations.”（拦截页（例如 SSL 错误页面）虽然显示在内容区域，但它们是由浏览器控制的已提交导航。）

-   我们看到的那个带有“继续访问”按钮的巨大警告页（官方称为 Interstitials），它的本质是一个页面级导航（Committed Navigation）。这就解释了为什么只有你刷新、跳转 `https://www.``zhihu.com` 主页这种“大动作”才能激发出这个弹窗，并获得你手动点击继续的机会。

> “Security state and site identity are state tracked by the browser and it is difficult (at best) to show this information inside the content area in a trustworthy way.”（安全状态和网站身份是由浏览器跟踪的状态，极难在内容区域内以可信的方式显示这些信息。）

-   这就解释了为什么不给子资源（静态图片、Ajax 等）提供弹窗的初衷。如果允许后台异步加载的资源在内容区随意触发安全提示，恶意脚本就能极其轻松地伪造弹窗来欺骗用户，因此浏览器出于安全设计，对后台资源执行静默拦截。

因此，当 `static.zhihu.com` 的图片请求被 Charles 拦截并返回假证书时，浏览器底层网络库检测到不可信，但由于它是个子资源，无法向 UI 线程申请弹窗，直接在 TLS 握手阶段把连接切断。这就是我们看到的红色 `unknown` 的原因。

## 二、添加根证书

保存证书文件到指定目录

将证书文件推到手机

```bash
adb push charles.cer /sdcard/Download
```

安装证书

再次访问 `https://www.zhihu.com`

所有内容都正常加载了，抓包也正常了

## 三、APP内的请求抓包

此时我们使用我们编写的一个 `Demo APP` ，内部会发起两种网络请求，分别是 `http` 和 `https` ：

```java
protected void onCreate(Bundle savedInstanceState) {
     // 此处省略1w行代码...
    // HTTP 请求测试
    btnHttpTest.setOnClickListener(v -> {
        String httpUrl = "http://httpbin.org/get";
        sendRequest(httpUrl, "HTTP");
    });

    // HTTPS 请求测试
    btnHttpsTest.setOnClickListener(v -> {
        String httpsUrl = "https://httpbin.org/get";
        sendRequest(httpsUrl, "HTTPS");
    });
}


private void sendRequest(String url, String protocol) {
    Request request = new Request.Builder()
            .url(url)
            .build();

    httpClient.newCall(request).enqueue(new Callback() {
        @Override
        public void onFailure(Call call, IOException e) {
            Log.e(TAG, protocol + " 请求失败: " + e.getMessage());
            runOnUiThread(() -> Toast.makeText(MainActivity.this, protocol + " 请求失败: " + e.getMessage(), Toast.LENGTH_SHORT).show());
        }

        @Override
        public void onResponse(Call call, Response response) throws IOException {
            if (response.isSuccessful() && response.body() != null) {
                String responseBody = response.body().string();
                Log.d(TAG, protocol + " 响应内容: " + responseBody);

                try {
                    JSONObject json = new JSONObject(responseBody);
                    String message = protocol + " 请求成功\n" +
                            "状态码: " + response.code() + "\n" +
                            "URL: " + json.optString("url", "N/A");
                    runOnUiThread(() -> Toast.makeText(MainActivity.this, message, Toast.LENGTH_SHORT).show());
                } catch (JSONException e) {
                    String message = protocol + " 请求成功\n状态码: " + response.code();
                    runOnUiThread(() -> Toast.makeText(MainActivity.this, message, Toast.LENGTH_SHORT).show());
                }
            } else {
                String errorMsg = protocol + " 请求失败，状态码: " + response.code();
                Log.e(TAG, errorMsg);
                runOnUiThread(() -> Toast.makeText(MainActivity.this, errorMsg, Toast.LENGTH_SHORT).show());
            }
        }
    });
}
```

无论请求成功或者失败，都会打印日志并弹 `toast` 提示，现在尝试对这两种请求进行抓包。

首先是 `http` 请求，可以看到

查看抓包情况

都是正常的，接下来抓 `https`

我们看到提示请求失败，查看抓包情况

看过上一篇的都知道，这个是因为Android 7.0（API 24）起，Google 对普通应用修改了默认信任策略，不再信任用户证书了，那么这种情况怎么办？是不是就没法抓包了？

## 四、添加系统证书

其实我们只要能够让导入的证书在系统证书目录下，就能够解决证书不被信任的问题。当然有个前提就是手机需要 `Root`,接下来我们先看下用户证书和系统证书存放的位置。如下表：

| 类型  | 路径  | 说明  |
| --- | --- | --- |
| **用户证书** | `/data/misc/user/0/cacerts-added/` | 通过"设置→安全→加密与凭证→安装证书"手动安装的 CA 证书 |
| **系统证书** | `/system/etc/security/cacerts/` | 系统预置 + 需要 root 才能写入的信任证书 |

我们实际查看证书在手机上的样子

在系统中的文件原本的样子

```bash
ls -la /data/misc/user/0/cacerts-added/
```

这里我们可以看出来，证书文件在系统中并非是以证书的名称存储的，而是类似hash一样的字符串。系统证书也一样

```bash
ls -la /system/etc/security/cacerts/
```

这样看来，我们必须要先知道这个证书文件的 `hash` ，才能进行下一步，以我们上面导入的证书为例，可以执行下面指令查看证书的 `hash`

```bash
openssl x509 -inform DER -subject_hash_old -in charles.cer | head -1
```

这里得出的 `hash` 值与上面查看用户证书中第二个证书的 `hash` 一样，此时我们将此证书文件重命名为 `4e1fabca.0`

```bash
mv charles.cer 4e1fabca.0
```

推送至手机

```bash
adb push /sdcard/Download
```

挂载分区可写

```bash
mount -o remount,rw /system
```

将刚才推送的证书复制到系统证书目录下

```bash
cp  /sdcard/Download/4e1fabca.0 /system/etc/security/cacerts/4e1fabca.0
```

设置权限

```bash
## 设置正确权限
chmod 644 /system/etc/security/cacerts/4e1fabca.0
chown root:root /system/etc/security/cacerts/4e1fabca.0
```

重启手机，然后可以看到证书在系统证书中了

此时再次请求 `https` ，查看抓包情况。

至此我们就可以抓取APP中的 `https` 的包了，当然关于用户证书复制也有现成的工具，例如使用 `Magisk` 的 `trustusercerts` 模块，他会自动将用户证书复制到系统证书目录下。这里就不详细说明了，可以查看下面文章，安装就可以了。

> [`Magisk`](https://mobile.sqlsec.com/3/2/) [的](https://mobile.sqlsec.com/3/2/) [`trustusercerts`](https://mobile.sqlsec.com/3/2/) [模块安装](https://mobile.sqlsec.com/3/2/)

## 五、使用Socket发送的https请求抓不到包

接下来我们换一种请求方式，看看目前的抓包方式是否还有效。

```java
private void sendSocketHttpsRequest(String host, String path) {
    new Thread(() -> {
        SSLSocket sslSocket = null;
        try {
            SSLSocketFactory factory = (SSLSocketFactory) SSLSocketFactory.getDefault();
            sslSocket = (SSLSocket) factory.createSocket(host, 443);

            // 发送 HTTP 请求
            BufferedWriter writer = new BufferedWriter(
                    new OutputStreamWriter(sslSocket.getOutputStream()));
            writer.write("GET " + path + " HTTP/1.1\r\n");
            writer.write("Host: " + host + "\r\n");
            writer.write("Connection: close\r\n");
            writer.write("\r\n");
            writer.flush();

            // 读取响应
            BufferedReader reader = new BufferedReader(
                    new InputStreamReader(sslSocket.getInputStream()));
            String line;
            String statusLine = null;
            boolean firstLine = true;
            while ((line = reader.readLine()) != null) {
                Log.d(TAG, "Socket HTTPS 响应: " + line);
                if (firstLine) {
                    statusLine = line;
                    firstLine = false;
                }
            }

            String message = "Socket HTTPS 请求成功\n" + (statusLine != null ? statusLine : "无响应");
            runOnUiThread(() -> Toast.makeText(MainActivity.this, message, Toast.LENGTH_LONG).show());

        } catch (Exception e) {
            Log.e(TAG, "Socket HTTPS 请求失败: " + e.getMessage(), e);
            runOnUiThread(() -> Toast.makeText(MainActivity.this,
                    "Socket HTTPS 请求失败: " + e.getMessage(), Toast.LENGTH_SHORT).show());
        } finally {
            if (sslSocket != null) {
                try {
                    sslSocket.close();
                } catch (IOException e) {
                    Log.e(TAG, "关闭 Socket 失败", e);
                }
            }
        }
    }).start();
}
```

使用 `Socket` 来发送 `https` 请求

可以看到可以请求成功，日志也有具体的响应打印

再看我们的 `charles`

什么都没有抓到，这是为什么呢？为什么之前的 `okhttp` 发送的请求可以抓到，而这里的我们就抓不到了。下面我们先搞清楚为什么 `okhttp` 的请求在设置wifi代理之后就能抓到，搞清楚这个之后，再看为什么直接通过 `socket` 发送的就抓不到。

## 六、OkHttpClient 初始化源码分析

回顾一下我们使用okhttp发送请求的代码，首先我们会初始化一个 `OkHttpClient`

```java
httpClient = new OkHttpClient();
```

看看他构造函数

```java
constructor() : this(Builder())
```

无参的次构造函数委托给了主构造函数，传入一个 `Builder` ，我们看下 `Builder` 中都有什么

```java
internal var dispatcher: Dispatcher = Dispatcher()  // 请求调度器，控制异步请求的并发策略（最大并发数、每个 host 最大连接数等）
internal var connectionPool: ConnectionPool = ConnectionPool()  // 连接池，复用 HTTP 连接，避免每次请求都重新 TCP 握手
internal val interceptors: MutableList<Interceptor> = mutableListOf() // 应用拦截器，在 OkHttp 核心逻辑之前执行（只调用一次）
internal val networkInterceptors: MutableList<Interceptor> = mutableListOf() // 网络拦截器，在网络层执行（重定向/重试时会多次调用）
internal var eventListenerFactory: EventListener.Factory = EventListener.NONE.asFactory()  // 事件监听器工厂，用于监听请求生命周期事件（DNS 开始、连接开始、TLS 握手等），主要用于监控和调试
internal var retryOnConnectionFailure = true  // 连接失败时是否自动重试（默认 true）
internal var authenticator: Authenticator = Authenticator.NONE  // 服务端认证器，当服务器返回 401 时，自动添加认证头重试
internal var followRedirects = true // 是否跟随 HTTP 重定向（如 301、302）（默认 true）
internal var followSslRedirects = true // 是否跟随 HTTP↔HTTPS 之间的重定向（默认 true）
internal var cookieJar: CookieJar = CookieJar.NO_COOKIES // Cookie 容器，管理 Cookie 的存取（默认 NO_COOKIES 不存任何 Cookie）
internal var cache: Cache? = null // HTTP 响应缓存，按 HTTP 缓存语义缓存响应到磁盘
internal var dns: Dns = Dns.SYSTEM // DNS 解析器，将主机名解析为 IP（默认 Dns.SYSTEM 用系统 DNS）
internal var proxy: Proxy? = null // 搭理设置
internal var proxySelector: ProxySelector? = null // 代理选择器
internal var proxyAuthenticator: Authenticator = Authenticator.NONE // 代理认证器，当代理返回 407 Proxy Authentication Required 时，自动添加代理认证头
internal var socketFactory: SocketFactory = SocketFactory.getDefault() // TCP Socket 工厂，创建底层 TCP 连接 
internal var sslSocketFactoryOrNull: SSLSocketFactory? = null // SSL Socket 工厂，用于 HTTPS 连接（null 时使用系统默认）
internal var x509TrustManagerOrNull: X509TrustManager? = null // 信任管理器，决定信任哪些证书（抓包绕过 SSL 校验就是改这个）
internal var connectionSpecs: List<ConnectionSpec> = DEFAULT_CONNECTION_SPECS // 连接规格，定义 TLS 版本、加密套件等（如只允许 TLS 1.2）
internal var protocols: List<Protocol> = DEFAULT_PROTOCOLS // 支持的协议列表（如 HTTP/1.1、HTTP/2）
internal var hostnameVerifier: HostnameVerifier = OkHostnameVerifier // 主机名验证器，TLS 握手后验证证书域名是否匹配
internal var certificatePinner: CertificatePinner = CertificatePinner.DEFAULT // 证书固定，将特定公钥绑定到域名，防止 CA 伪造攻击
internal var certificateChainCleaner: CertificateChainCleaner? = null // 证书链清理器，从完整的证书链中提取信任的根证书链
internal var callTimeout = 0 // 整个请求（含重试+重定向）的超时
internal var connectTimeout = 10_000 // TCP 连接建立超时
internal var readTimeout = 10_000 // 读取数据超时（两个数据包之间最长间隔）
internal var writeTimeout = 10_000 // 发送数据超时 
internal var pingInterval = 0 // WebSocket/HTTP-2 心跳间隔，保持连接活跃
internal var minWebSocketMessageToCompress = RealWebSocket.DEFAULT_MINIMUM_DEFLATE_SIZE // WebSocket 消息压缩阈值，消息大于此值才压缩
internal var routeDatabase: RouteDatabase? = null  // 路由黑名单，记录连接失败的路由，下次优先尝试其他路由
```

通过对上面的属性分析后可以知道，和代理相关的属性主要是 `proxy` 和 `proxySelector` ，而我们 `Builder()` 中

默认将 `proxy` 和 `proxySelector` 设为了 `null` ，然后在接下来 `OkHttpClient` 的处理过程如下

```typescript
@get:JvmName("proxy") val proxy: Proxy? = builder.proxy

@get:JvmName("proxySelector") val proxySelector: ProxySelector =
    when {
      // Defer calls to ProxySelector.getDefault() because it can throw a SecurityException.
      builder.proxy != null -> NullProxySelector
      else -> builder.proxySelector ?: ProxySelector.getDefault() ?: NullProxySelector
    }
```

如果设置了我们显式设置了 `proxy` 就使用 `proxy` ，如果没有设置则使用 `ProxySelector.getDefault()` ，那么让我们看下 `ProxySelector` ，首先它类加载的时候会执行下面一段代码

```java
static {
    try {
        Class var0 = Class.forName("sun.net.spi.DefaultProxySelector");
        if (var0 != null && ProxySelector.class.isAssignableFrom(var0)) {
            ProxySelector var1 = (ProxySelector)var0.newInstance();
            theProxySelector = var1;
        }
    } catch (Exception var2) {
        theProxySelector = null;
    }

}
```

实例化 `DefaultProxySelector` 对象

```java
public DefaultProxySelector() {
}
```

然后赋值给\* `theProxySelector` \*,我们后续通过 `ProxySelector.getDefault()` 得到的正是这个 `DefaultProxySelector`

初始化 `OkHttpClient` 之后，我们继续看发送请求的时候是如何处理代理相关逻辑的

```java
httpClient.newCall(request).enqueue(new Callback() {});
```

首先我们使用之前创建好的 `client` 和 `request` ，创建一个 `RealCall`

```java
override fun newCall(request: Request): Call = RealCall(this, request, forWebSocket = false)
```

然后进入异步队列 `enqueue`

```java
override fun enqueue(responseCallback: Callback) {
  check(executed.compareAndSet(false, true)) { "Already Executed" }

  callStart()
  client.dispatcher.enqueue(AsyncCall(responseCallback))
}
```

然后在 `dispatcher` 中继续入 `readyAsyncCalls` 的队

然后调用 `promoteAndExecute`

```java
private fun promoteAndExecute(): Boolean {
  this.assertThreadDoesntHoldLock()

  val executableCalls = mutableListOf<AsyncCall>()
  val isRunning: Boolean
  synchronized(this) {
    val i = readyAsyncCalls.iterator()
    while (i.hasNext()) {
      val asyncCall = i.next()

      if (runningAsyncCalls.size >= this.maxRequests) break // Max capacity.
      if (asyncCall.callsPerHost.get() >= this.maxRequestsPerHost) continue // Host max capacity.

      i.remove()
      asyncCall.callsPerHost.incrementAndGet()
      executableCalls.add(asyncCall)
      runningAsyncCalls.add(asyncCall)
    }
    isRunning = runningCallsCount() > 0
  }

  for (i in 0 until executableCalls.size) {
    val asyncCall = executableCalls[i]
    asyncCall.executeOn(executorService)
  }

  return isRunning
}
```

迭代 `readyAsyncCalls` 队列中的调用加入到 `executableCalls` 队列中，最后依次执行 `asyncCall.executeOn(executorService)` ，将 `asyncCall` 交给线程池中去执行， `asyncCall` 中真正执行的 `run` 方法如下

```java
override fun run() {
  threadName("OkHttp ${redactedUrl()}") {
    var signalledCallback = false
    timeout.enter()
    try {
      val response = getResponseWithInterceptorChain()
      signalledCallback = true
      responseCallback.onResponse(this@RealCall, response)
    } catch (e: IOException) {
      if (signalledCallback) {
        // Do not signal the callback twice!
        Platform.get().log("Callback failure for ${toLoggableString()}", Platform.INFO, e)
      } else {
        responseCallback.onFailure(this@RealCall, e)
      }
    } catch (t: Throwable) {
      cancel()
      if (!signalledCallback) {
        val canceledException = IOException("canceled due to $t")
        canceledException.addSuppressed(t)
        responseCallback.onFailure(this@RealCall, canceledException)
      }
      throw t
    } finally {
      client.dispatcher.finished(this)
    }
  }
}
```

其中返回值 `response` 是通过 `getResponseWithInterceptorChain` 得到的，进一步查看此方法

```java
val interceptors = mutableListOf<Interceptor>()
interceptors += client.interceptors
interceptors += RetryAndFollowUpInterceptor(client)
interceptors += BridgeInterceptor(client.cookieJar)
interceptors += CacheInterceptor(client.cache)
interceptors += ConnectInterceptor
if (!forWebSocket) {
  interceptors += client.networkInterceptors
}
interceptors += CallServerInterceptor(forWebSocket)
val chain = RealInterceptorChain(
    call = this,
    interceptors = interceptors,
    index = 0,
    exchange = null,
    request = originalRequest,
    connectTimeoutMillis = client.connectTimeoutMillis,
    readTimeoutMillis = client.readTimeoutMillis,
    writeTimeoutMillis = client.writeTimeoutMillis
)
```

构造了一个拦截器链，其中看到 `ConnectInterceptor` 和连接相关的连接器，因为后续没有特别复杂的逻辑，这里直接贴出调用链

```java
    拦截器链开始
     │
     ▼
  RetryAndFollowUpInterceptor.intercept()
     │  :66  call.enterNetworkInterceptorExchange(request, newExchangeFinder=true)
     │         │
     │         ▼  RealCall.kt:237
     │      new ExchangeFinder(..., createAddress(request.url), ...)
     │                              └─ 此时 address 被装好（含 proxy / proxySelector）
     │
     │  :76  realChain.proceed(request)
     ▼
  BridgeInterceptor → CacheInterceptor → ConnectInterceptor.intercept()   // 链式调用到连接拦截器
     │  okhttp3/internal/connection/ConnectInterceptor.kt:30
     │  val exchange = realChain.call.initExchange(chain)
     ▼
  RealCall.initExchange()                             // 仅做状态检查 + 转发
     │  RealCall.kt:247
     │  val codec = exchangeFinder.find(client, chain)   ← 第255行
     ▼
  ExchangeFinder.find() → findHealthyConnection() → findConnection()
     │  ExchangeFinder.kt:69 / :180
     │
     │  ① 先从连接池找：connectionPool.callAcquirePooledConnection(address, ...)
     │       └─ address  在这里第一次被用上（ExchangeFinder.kt:180）
     │
     │  ② 池里没有 → 创建 RouteSelector：
     │       RouteSelector(address, routeDatabase, call, eventListener)  ← :202
     ▼
  RouteSelector(address, ...)                         // ★ 代理选择的核心
     │  RouteSelector.kt:55
     │  resetNextProxy(address.url, address.proxy)
     │      └─ RouteSelector.kt:98
     │
     │  选择代理的优先级（resetNextProxy 内部 selectProxies()）：
     │    if (address.proxy != null) → 用手动指定的单一 proxy       :101
     │    else → address.proxySelector.select(uri) 拿一组代理列表   :108
     ▼
  RouteSelector.nextProxy() → 返回 Proxy             // RouteSelector.kt:125
     ▼
  new Route(address, proxy, inetSocketAddress)         // 组装成一条路由
     ▼
  RealConnection.connect(route, ...)                   // 真正按代理建 Socket
     │  ExchangeFinder.kt:226
```

整个链路中两个关键的点，一个是 `RetryAndFollowUpInterceptor` 中 调用 `RealCall` 的 `enterNetworkInterceptorExchange` 方法然后调用的 `createAddress`

```java
private fun createAddress(url: HttpUrl): Address {
  var sslSocketFactory: SSLSocketFactory? = null
  var hostnameVerifier: HostnameVerifier? = null
  var certificatePinner: CertificatePinner? = null
  if (url.isHttps) {
    sslSocketFactory = client.sslSocketFactory
    hostnameVerifier = client.hostnameVerifier
    certificatePinner = client.certificatePinner
  }

  return Address(
      uriHost = url.host,
      uriPort = url.port,
      dns = client.dns,
      socketFactory = client.socketFactory,
      sslSocketFactory = sslSocketFactory,
      hostnameVerifier = hostnameVerifier,
      certificatePinner = certificatePinner,
      proxyAuthenticator = client.proxyAuthenticator,
      proxy = client.proxy,
      protocols = client.protocols,
      connectionSpecs = client.connectionSpecs,
      proxySelector = client.proxySelector
  )
}
```

这里可以看到这里的路由选择器正式 `OkHttpClient` 中的 `proxySelector` ，这个上面已经知道，这里不设置的话，默认是 `DefaultProxySelector` ，后续在整个调用过程中，最终执行 `address.proxySelector.select(uri)` ，这里就是 `DefaultProxySelector` 中的 `select` 方法。首先在 `DefaultProxySelector` 中有这样一个二维数组

```java
static final String[][] props = new String[][]{{"http", "http.proxy", "proxy", "socksProxy"}, {"https", "https.proxy", "proxy", "socksProxy"}, {"ftp", "ftp.proxy", "ftpProxy", "proxy", "socksProxy"}, {"socket", "socksProxy"}};
```

`select` 方法中会根据不同的协议读取不同的配置，获取host关键代码如下

```java
for (i=0; i<props.length; i++) {
    if (props[i][0].equalsIgnoreCase(proto)) {
        for (j = 1; j < props[i].length; j++) {
            phost =  NetProperties.get(props[i][j]+"Host");
            if (phost != null && phost.length() != 0)
                break;
        }
```

逐个按照协议匹配，如果匹配成功了则依次获取 `https.proxyHost` 、 `proxyHost` 、 `socksProxy` 的值，知道不为空为止，接下来会校验请求的host（注意不是代理的host）是否走代理

```java
    if (shouldNotUseProxyFor(nprop.pattern, urlhost)) { // 如果匹配则不走代理
            return Proxy.NO_PROXY;
    }
```

下面是默认不走代理的配置

```java
static class NonProxyInfo {
    static final String defStringVal = "localhost|127.*|[::1]|0.0.0.0|[::0]";
    String hostsSource;
    Pattern pattern;
    final String property;
    final String defaultVal;
    static NonProxyInfo ftpNonProxyInfo = new NonProxyInfo("ftp.nonProxyHosts", (String)null, (Pattern)null, "localhost|127.*|[::1]|0.0.0.0|[::0]");
    static NonProxyInfo httpNonProxyInfo = new NonProxyInfo("http.nonProxyHosts", (String)null, (Pattern)null, "localhost|127.*|[::1]|0.0.0.0|[::0]");
    static NonProxyInfo socksNonProxyInfo = new NonProxyInfo("socksNonProxyHosts", (String)null, (Pattern)null, "localhost|127.*|[::1]|0.0.0.0|[::0]");

    NonProxyInfo(String var1, String var2, Pattern var3, String var4) {
        this.property = var1;
        this.hostsSource = var2;
        this.pattern = var3;
        this.defaultVal = var4;
    }
}
```

`port` 的相关代码如下：

```java
var4 = NetProperties.getInteger(DefaultProxySelector.props[var1][var2x] + "Port", 0);  // 首先尝试匹配上面host命中的配置
if (var4 == 0 && var2x < DefaultProxySelector.props[var1].length - 1) {  // 匹配失败尝试匹配此协议下的所有配置
    for(int var13 = 1; var13 < DefaultProxySelector.props[var1].length - 1; ++var13) {
        if (var13 != var2x && var4 == 0) {
            var4 = NetProperties.getInteger(DefaultProxySelector.props[var1][var13] + "Port", 0);
        }
    }
}
if (var4 == 0) {
    if (var2x == DefaultProxySelector.props[var1].length - 1) { // 非配置协议按照socket默认端口
        var4 = DefaultProxySelector.this.defaultPort("socket");
    } else {
        var4 = DefaultProxySelector.this.defaultPort(var2); // 已配置协议按照当前协议的默认端口
    }
}
```

具体处理逻辑为：

1.  首先尝试匹配上面host命中的配置
2.  匹配失败尝试匹配此协议下的所有配置
3.  仍然配置失败未配置协议的为socket默认端口，已配置协议的为当前协议的默认端口

其中无论是 `host` 还是 `port` 都是通过 `NetProperties` 获取的，看下 `NetProperties` 中的处理逻辑

```java
System.getProperty(var0, props.getProperty(var0));
```

首先从内存中的配置表获取，如果获取失败则获取自身的属性配置，那么内存中代理相关的配置是如何被加入到配置表中呢？我们从APP启动时开始入手，在启动的核心类 `ActivityThread` 中有代理相关的配置如下

```java
// frameworks/base/core/java/android/app/ActivityThread.java
private void handleBindApplication(AppBindData data) {
    // ... 其他初始化代码 ...
    
    // 获取 ConnectivityService 的 Binder 引用
    IBinder b = ServiceManager.getService(Context.CONNECTIVITY_SERVICE);
    if (b != null) {
        IConnectivityManager service = IConnectivityManager.Stub.asInterface(b);
        try {
            // 1. 跨进程调用 ConnectivityService 获取当前默认代理
            final ProxyInfo proxyInfo = service.getProxyForNetwork(null);
            
            // 2. 将代理信息写入 System Property
            Proxy.setHttpProxySystemProperty(proxyInfo);
        } catch (RemoteException e) {}
    }
    
    // ... 继续创建 Application、ContentProvider 等 ...
}
```

`ConnectivityService` 中的 `getProxyForNetwork` 是如何处理的呢？我们获取到的代理信息到底是从哪里来的？处理的源码如下：

```java
      public ProxyInfo getProxyForNetwork(Network network) {
4151          final ProxyInfo globalProxy = mProxyTracker.getGlobalProxy();  // 获取全局代理，如果已设置了，将直接返回
4152          if (globalProxy != null) return globalProxy;
4153          if (network == null) {
4154              // Get the network associated with the calling UID.
4155              final Network activeNetwork = getActiveNetworkForUidInternal(Binder.getCallingUid(),
4156                      true);  // 当前应用的活动的网络
4157              if (activeNetwork == null) {
4158                  return null;
4159              }
4160              return getLinkPropertiesProxyInfo(activeNetwork);
4161          } else if (queryUserAccess(Binder.getCallingUid(), network.netId)) {
4162              // Don't call getLinkProperties() as it requires ACCESS_NETWORK_STATE permission, which4163              // caller may not have.
4164              return getLinkPropertiesProxyInfo(network);
4165          }
4166          // No proxy info available if the calling UID does not have network access.
4167          return null;
4168      }
```

处理流程如下：

（1）获取全局代理，这个是设备级别的全局的网络代理，如果有配置则直接返回这个全局代理，它属于 Android 系统的全局设置（Global Settings），一旦设定，其代理策略默认会应用到整台设备的所有网络连接（包括所有 Wi-Fi 和蜂窝移动网络），由于此配置项属于 `Settings.Global` ，其安全级别非常高，一般应用无法修改它。

（2）如果没有设置全局配置，则会获取当前应用默认的活跃网络，然后通过当前活跃的网络获取代理配置。

`getLinkPropertiesProxyInfo` 中的源码如下

```java
4175      private ProxyInfo getLinkPropertiesProxyInfo(Network network) {
4176          final NetworkAgentInfo nai = getNetworkAgentInfoForNetwork(network);
4177          if (nai == null) return null;
4178          synchronized (nai) {
4179              final ProxyInfo linkHttpProxy = nai.linkProperties.getHttpProxy();
4180              return linkHttpProxy == null ? null : new ProxyInfo(linkHttpProxy);
4181          }
4182      }
```

通过上面可以看出，最后的 `httpProxy` 是在 `NetworkAgentInfo` 中的 `linkProperties` 内，那么 `NetworkAgentInfo` 中的 `linkProperties` 是如何设置的？当用户在手机 Wi-Fi 设置界面上手动修改代理并点击保存时，Settings 应用通过 `WifiManager` 触发跨进程调用，交由 Wi-Fi 核心服务层的 `com.android.server.wifi.WifiConfigManager#addOrUpdateNetworkInternal()` 方法处理：

这些方法内部通过 `existingConfig.setIpConfiguration(config.getIpConfiguration())` ，将外部传入的代理信息（Host、Port）合并进系统运行时的 `WifiConfiguration` 对象的 `mIpConfiguration` 字段中，并将其放入内存 Map `mConfiguredNetworks` 里。然后会调用配置存储的方法 `WifiConfigManager.saveToStore(boolean forceWrite)` 持久化到 `/data/misc/wifi/WifiConfigStore.xml` 文件中

当手机连上该 Wi-Fi 并启动网络配置时，底层的网络控制组件（如 `IpClient` ）会读取上述保存的 Wi-Fi 代理配置，并将其注入到一个全新的 `LinkProperties` 实例中。随后，该实例作为参数回调给 Wi-Fi 状态机：

绑定完成后，状态机调用 `mNetworkAgent.sendLinkProperties(lp)` ，通过底层异步通道（ `AsyncChannel` ）将带有代理的 `lp` 对象向 `ConnectivityService` 发送 `EVENT_NETWORK_PROPERTIES_CHANGED` 消息。

`ConnectivityService` 收到 Wi-Fi 模块上报的链路属性后，开始更新网络常驻对象：

至此，Wi-Fi 代理成功变为 `NetworkAgentInfo` 内存结构体的一部分。后续 `OkHttp` 请求时就会使用到这里的代理配置。这也是为什么我们配置了wifi代理后， `OkHttp` 的流量能够正常走代理。

## 七、为什么直接使用Socket请求wifi代理就失效了

先从我们的代码看起

```java
SSLSocketFactory factory = (SSLSocketFactory) SSLSocketFactory.getDefault();
sslSocket = (SSLSocket) factory.createSocket(host, 443);
```

我们在创建 `socket` 的时候传入了 `host` 和端口，最终会调用到 `socket` 中

```java
public Socket(String host, int port)
    throws UnknownHostException, IOException
{
    // Android-changed: App compat. Socket ctor should try all addresses. http://b/30007735
    this(InetAddress.getAllByName(host), port, (SocketAddress) null, true);
}
```

这里有将我们传入的 `host` 转为 `InetAddress` ，我们看下内部实现

```java
public static InetAddress[] getAllByName(String host)
    throws UnknownHostException {
    // Android-changed: Resolves a hostname using Libcore.os.
    // Also, returns both the Inet4 and Inet6 loopback for null/empty host
    return impl.lookupAllHostAddr(host, NETID_UNSET).clone();
}
```

这里的 `impl` 是

```java
private static InetAddress[] lookupHostByName(String host, int netId)
        throws UnknownHostException {
    BlockGuard.getThreadPolicy().onNetwork();
    // Do we have a result cached?
    Object cachedResult = addressCache.get(host, netId);  // 解析缓存
    if (cachedResult != null) {
        if (cachedResult instanceof InetAddress[]) {
            // A cached positive result.
            return (InetAddress[]) cachedResult;
        } else {
            // A cached negative result.
            throw new UnknownHostException((String) cachedResult);
        }
    }
    try {
        StructAddrinfo hints = new StructAddrinfo();
        hints.ai_flags = AI_ADDRCONFIG;
        hints.ai_family = AF_UNSPEC;
        // If we don't specify a socket type, every address will appear twice, once
        // for SOCK_STREAM and one for SOCK_DGRAM. Since we do not return the family
        // anyway, just pick one.
        hints.ai_socktype = SOCK_STREAM;
        InetAddress[] addresses = Libcore.os.android_getaddrinfo(host, hints, netId);
        // TODO: should getaddrinfo set the hostname of the InetAddresses it returns?
        for (InetAddress address : addresses) {
            address.holder().hostName = host;
            address.holder().originalHostName = host;
        }
        addressCache.put(host, netId, addresses);
        return addresses;
    } catch (GaiException gaiException) {
        // If the failure appears to have been a lack of INTERNET permission, throw a clear
        // SecurityException to aid in debugging this common mistake.
        // http://code.google.com/p/android/issues/detail?id=15722
        if (gaiException.getCause() instanceof ErrnoException) {
            int errno = ((ErrnoException) gaiException.getCause()).errno;
            if (errno == EACCES || errno == EPERM) {
                throw new SecurityException("Permission denied (missing INTERNET permission?)", gaiException);
            }
        }
        // Otherwise, throw an UnknownHostException.
        String detailMessage = "Unable to resolve host \"" + host + "\": " + Libcore.os.gai_strerror(gaiException.error);
        addressCache.putUnknownHost(host, netId, detailMessage);
        throw gaiException.rethrowAsUnknownHostException(detailMessage);
    }
}
```

`Libcore.os.android_getaddrinfo` 最终会调用系统的 `getaddrinfo()` ， `getaddrinfo` 成功返回后，会将每个地址（IPv4和IPv6）解析并封装成 Java 的 `InetAddress` 对象，这里面只是做了域名解析的工作，随着连接链路一路追，直至调用最后的系统的连接，期间并未有代理相关的处理逻辑

综上所述，因为这类请求在与服务器通信时直接使用的是域名解析后的ip地址直连，并没有处理代理相关的逻辑，所以我们配置代理的方式进行抓包会失效，针对于这种情况，我们除了 `charles` 这类中间人代理抓包工具外，还有类似于 `VPN` 的网络抓包工具。

## 八、Brook 抓包工具

### 简介

Brook是一个由Go语言编写的跨平台、可编程网络工具，以强大的代理和抓包（网络数据包捕获）能力著称。它在GitHub上拥有近1.5万星标，是一个广受欢迎的开源项目。

**主要功能**

-   网络代理：支持创建Socks5代理、VPN服务等，可帮助实现网络流量的转发与管理。
-   中间人抓包 (MITM)：这是其核心功能之一，能够拦截并分析设备与服务器之间的加密流量，常用于调试和分析App的API通信。
-   跨平台支持：Brook可在Windows、macOS、Linux、Android、iOS等多个平台上运行，尤其在Android 14等新系统上兼容性良好。
-   可编程与灵活性：作为一个“可编程”工具，Brook提供了灵活的配置选项，适合有特定网络分析需求的开发者。

### 使用

手机安装 Brook（可在 GitHub 搜索 `txthinking/brook` 获取官方版本）。

电脑上打开 `charles` ，设置 `socket` 代理

`socket` 代理的端口为 `8889`,配置 `Brook` App的转发规则

使用 `socket` 发起请求

然后查看抓包情况

可以成功抓到。

## 九、抓包攻防

### 不走代理配置

在使用 `OkHttpClient` 的时候，可以配置不走代理，如下

```java
// 初始化不走代理的 HTTPS 客户端
// Proxy.NO_PROXY 会忽略系统代理设置（如 VPN/抓包工具 Charles/Fiddler 的代理）
noProxyHttpClient = new OkHttpClient.Builder()
        .proxy(Proxy.NO_PROXY)
        .connectTimeout(15, TimeUnit.SECONDS)
        .readTimeout(15, TimeUnit.SECONDS)
        .build();
```

这种情况下发送的网络请求，无法通过 `charles` 抓取

尝试使用VPN抓包

可以正常抓包

### 证书绑定（Certificate Pinning / SSL Pinning）

证书绑定是一种增强 HTTPS 安全性的技术，通过在客户端硬编码或预置服务器证书/公钥信息，防止中间人攻击（MITM）和伪造证书。具体实现可以参考下面的代码

```java
private static final String POSTMAN_ECHO_PIN =
        "sha256/mYpuLoYDo4xIEJRj2q8c6eDwOoUuqZHK87HemrAY/v4=";
CertificatePinner pinner = new CertificatePinner.Builder()
        .add("postman-echo.com", POSTMAN_ECHO_PIN)
        .build();
pinnedHttpClient = new OkHttpClient.Builder()
        .proxy(Proxy.NO_PROXY)
        .certificatePinner(pinner)
        .build();
```

在没有设置代理抓包时，可以正常请求

因为代码中设置了\* `NO_PROXY` \*，所以我们使用VPN抓包工具，进行抓包

查看 `charles` 抓包的情况，抓包失败。

在介绍了证书绑定的原理与实现后，我们自然会思考一个问题：既然证书绑定能够有效阻止中间人抓包工具通过伪造证书来窃听 HTTPS 通信，那么攻击者是否就束手无策了呢？事实上，证书绑定并非不可逾越的屏障。由于证书校验逻辑最终是在客户端代码中执行的，只要攻击者能够控制运行环境——例如在已 root 或越狱的设备上，或者通过动态调试手段——就可以通过 Hook 技术拦截并篡改证书校验过程，强制让校验结果返回"通过"，从而绕过证书绑定的保护。接下来，我们将探讨常见的 Hook 绕过方案及其防御思路。

### Frida 证书绑定绕过

#### 3.1 OkHttpClient SSL Pinning 绕过

通过代码可以看出，证书绑定主要是和 `CertificatePinner` 类有关

```java
CertificatePinner pinner = new CertificatePinner.Builder()
        .add("postman-echo.com", POSTMAN_ECHO_PIN)
        .build();
```

我们进一步查看下源码，首先在 `CertificatePinner` 中有个成员变量

```java
135    private final Map<String, Set<ByteString>> hostnameToPins;
```

我们在构造的时候，调用了 `add`

```java
245      public Builder add(String hostname, String... pins) {
246        if (hostname == null) throw new IllegalArgumentException("hostname == null");
247  
248        Set<ByteString> hostPins = new LinkedHashSet<>();
249        Set<ByteString> previousPins = hostnameToPins.put(hostname, unmodifiableSet(hostPins));
250        if (previousPins != null) {
251          hostPins.addAll(previousPins);
252        }
253  
254        for (String pin : pins) {
255          if (!pin.startsWith("sha1/")) {
256            throw new IllegalArgumentException("pins must start with 'sha1/': " + pin);
257          }
258          ByteString decodedPin = ByteString.decodeBase64(pin.substring("sha1/".length()));
259          if (decodedPin == null) {
260            throw new IllegalArgumentException("pins must be base64: " + pin);
261          }
262          hostPins.add(decodedPin);
263        }
264  
265        return this;
266      }
```

最终保存的就是一个 `hostname` 和其对应的 `sha1` 签名。同时 `CertificatePinner` 提供了验证的方法

```java
150    public void check(String hostname, List<Certificate> peerCertificates)
151        throws SSLPeerUnverifiedException {
152  
153      Set<ByteString> pins = findMatchingPins(hostname);
154  
155      if (pins == null) return;
156  
157      for (int i = 0, size = peerCertificates.size(); i < size; i++) {
158        X509Certificate x509Certificate = (X509Certificate) peerCertificates.get(i);
159        if (pins.contains(sha1(x509Certificate))) return; // Success!
160      }
161  
162      // If we couldn't find a matching pin, format a nice exception.
163      StringBuilder message = new StringBuilder()
164          .append("Certificate pinning failure!")
165          .append("\n  Peer certificate chain:");
166      for (int i = 0, size = peerCertificates.size(); i < size; i++) {
167        X509Certificate x509Certificate = (X509Certificate) peerCertificates.get(i);
168        message.append("\n    ").append(pin(x509Certificate))
169            .append(": ").append(x509Certificate.getSubjectDN().getName());
170      }
171      message.append("\n  Pinned certificates for ").append(hostname).append(":");
172      for (ByteString pin : pins) {
173        message.append("\n    sha1/").append(pin.base64());
174      }
175      throw new SSLPeerUnverifiedException(message.toString());
176    }
```

此检验方法，通过 `hostname` 进行匹配，如果匹配成功了会直接 `return` ，匹配失败则会抛出异常。所以我们只要hook这里，让此 `check` 什么都不做就能够绕过证书绑定。

```java
function main() {
    Java.perform(() => {
        var CertificatePinner = Java.use("okhttp3.CertificatePinner");
        CertificatePinner["check$okhttp"].overload(
            'java.lang.String', 
            'kotlin.jvm.functions.Function0'
        ).implementation = function (hostname, cleanChain) {
            console.log("[+] Bypass check$okhttp -> " + hostname);
            // 直接返回，不抛 SSLPeerUnverifiedException
            return;
        };

    });
}
```

再次发送请求

请求成功后，再次查看抓到的包

不同版本的 `OkHttpClinet` 的SSL pinning 绕过有所区别，可以参考下面

| Hook 目标 | 适用场景 | 原理  |
| --- | --- | --- |
| `CertificatePinner.check(String, List)` | OkHttp 3.x 默认 | 拦截证书列表校验，直接返回不抛异常 |
| `CertificatePinner.check(String, Certificate)` | 单证书重载 | 同上  |
| `CertificatePinner.check(String, Certificate[])` | 证书数组重载 | 同上  |
| `CertificatePinner.check$okhttp()` | OkHttp 4.x Kotlin 内部方法 | Hook Kotlin 编译后的内部方法 |
| `OkHttpClient.Builder.certificatePinner()` | 构建时拦截 | 在设置 CertificatePinner 时传入 null 移除绑定 |
| `TrustManagerImpl.verifyChain()` | Android 7+ 系统层 | 返回未验证的证书链，跳过系统校验 |
| `SSLContext.init()` | 通用兜底方案 | 替换为自定义的空 TrustManager |

#### 3.2 SSLSocketSSL Pinning 绕过

下面是使用 `SSLSocket` 编写的证书绑定代码

```java
// 2) 包装一层做 SPKI pin 校验
X509TrustManager pinningTm = new X509TrustManager() {
    @Override
    public void checkClientTrusted(X509Certificate[] chain, String authType)
            throws CertificateException {
        systemTm.checkClientTrusted(chain, authType);
    }

    @Override
    public void checkServerTrusted(X509Certificate[] chain, String authType)
            throws CertificateException {
        // 先走系统校验
        systemTm.checkServerTrusted(chain, authType);
        // 再校验 SPKI pin（chain[0] 是 leaf）
        byte[] spki = chain[0].getPublicKey().getEncoded();
        byte[] hash;
        try {
            hash = MessageDigest.getInstance("SHA-256").digest(spki);
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new CertificateException("SHA-256 不可用", e);
        }
        String pin = "sha256/" + Base64.encodeToString(hash, Base64.NO_WRAP) + "=";
        if (!POSTMAN_ECHO_PIN.equals(pin)) {
            throw new CertificateException(
                    "Certificate pin mismatch: expected " + POSTMAN_ECHO_PIN
                            + ", got " + pin);
        }
        Log.d(TAG, "SocketPin 校验通过: " + pin);
    }

    @Override
    public X509Certificate[] getAcceptedIssuers() {
        return systemTm.getAcceptedIssuers();
    }
};

// 3) 构造 SSLContext，注入 pinning TrustManager
SSLContext sslContext = SSLContext.getInstance("TLS");
sslContext.init(null, new TrustManager[]{pinningTm}, new SecureRandom());
```

这里证书绑定的是一个匿名的内部类，所以在我们 `hook` 前需要搞清楚此类在内存中的实际名称，所以需要从使用这个匿名类开始，找到对应类后再 `hook` 内部的 `checkServerTrusted` 方法，具体脚本如下：

```javascript
var SSLContext = Java.use("javax.net.ssl.SSLContext")
        SSLContext['init'].implementation = function(km, tms, random) {
            for (var i = 0; i < tms.length; i++) {
                var tm = tms[i];
                console.log("    TrustManager[" + i + "] class: " + tm.$className);
                var TrustManager = Java.use(tm.$className);
                TrustManager['checkServerTrusted'].implementation = function (arg1, arg2) {
                    // console.log("[+] checkServerTrusted -> " + arg1);
                    return;
                }
            }
            this['init'](km, tms, random);
        }
```

运行脚本，再次发包

也能够正常抓包

#### 3.3 nativeSSL Pinning

对于不同的使用技术，绕过点也不一样，下面以 `mbedtls` 为例：

```java
/* 信任模型：pin 是唯一信任锚；OPTIONAL 让没装 CA bundle 时握手也能跑完，
   真正的通过/拒绝由 pin_verify_cb 决定。 */
mbedtls_ssl_conf_authmode(&conf, MBEDTLS_SSL_VERIFY_OPTIONAL);
mbedtls_ssl_conf_rng(&conf, mbedtls_ctr_drbg_random, &ctr_drbg);
mbedtls_ssl_conf_verify(&conf, pin_verify_cb, &st);
```

上面 `SSL` verify交给了自定义的 `pin_verify_cb` 来实现，查看内部实现

```java
/* mbedTLS verify callback：每个证书都会被调一次。
 * 我们只关心 depth==0（leaf），其它层把 NOT_TRUSTED 标志清掉。 */
static int pin_verify_cb(void *p_vrfy, mbedtls_x509_crt *crt,
                         int depth, uint32_t *flags) {
    struct pin_state *st = (struct pin_state *) p_vrfy;

    if (depth != 0) {
        /* 没装 CA bundle，非叶子证书会带 BADCERT_NOT_TRUSTED；
           OPTIONAL 模式下无所谓，但为了 *flags 干净还是清掉 */
        *flags &= ~MBEDTLS_X509_BADCERT_NOT_TRUSTED;
        return 0;
    }

    /* 取 leaf SPKI DER。mbedtls_pk_write_pubkey_der 把结果写到 buf **尾部** */
    unsigned char derbuf[1024];
    int ret = mbedtls_pk_write_pubkey_der(&crt->pk, derbuf, sizeof(derbuf));
    if (ret < 0) {
        LOGE("pk_write_pubkey_der 失败: -0x%04x", -ret);
        *flags |= MBEDTLS_X509_BADCERT_OTHER;
        return 0;
    }
    unsigned char *spki = derbuf + sizeof(derbuf) - ret;
    size_t spki_len = (size_t) ret;

    /* SHA-256 */
    unsigned char hash[32];
    const mbedtls_md_info_t *md = mbedtls_md_info_from_type(MBEDTLS_MD_SHA256);
    if (mbedtls_md(md, spki, spki_len, hash) != 0) {
        *flags |= MBEDTLS_X509_BADCERT_OTHER;
        return 0;
    }

    /* 调试：打印当前 leaf 实际的 pin base64 */
    unsigned char pinout[64];
    size_t pinout_len = 0;
    mbedtls_base64_encode(pinout, sizeof(pinout), &pinout_len, hash, 32);
    LOGD("leaf 实际 SPKI sha256 base64 = %.*s", (int) pinout_len, pinout);

    if (memcmp(hash, st->pin, 32) == 0) {
        st->matched = 1;
        *flags = 0;   /* 清掉一切 BADCERT_*（含 NOT_TRUSTED） */
        LOGI("✓ pin 匹配");
    } else {
        st->matched = 0;
        *flags |= MBEDTLS_X509_BADCERT_OTHER;
        LOGE("✗ pin 不匹配");
    }
    return 0;
}
```

其中最重要的就是 `st->matched = 1;`因为在后续也是通过这个来确定 `pin` 是否检查通过

此例中的绕过思路主要是替换 `mbedtls_ssl_conf_verify(&conf, pin_verify_cb, &st);`中的 `pin_verify_cb` 函数，使其直接将 `matched` 赋为1

```java
var addr = Module.findExportByName("libnativehttps.so", "mbedtls_ssl_conf_verify");
    if (!addr) {
        console.error("[-] mbedtls_ssl_conf_verify not found");
        return false;
    }
    
    var fakeCb = new NativeCallback(function(p_vrfy, crt, depth, flags) {
        // struct pin_state layout: pin[32] + matched(int)
        p_vrfy.add(32).writeInt(1);
        flags.writeU32(0);
        return 0;
    }, 'int', ['pointer', 'pointer', 'int', 'pointer']);
    
    Interceptor.attach(addr, {
        onEnter: function(args) {
            args[1] = fakeCb;
            console.log("[+] Verify callback replaced");
        }
    });
```

最终运行效果

抓到的包为

至此我们发现，如果由自定义的方式去做的 `SSL Pinning` 的话，我们就需要逆向分析其处理过程，显然是费时费力的，有时候我们抓包就是为了了解APP的数据交互详情，所以有没有一些通用的 `hook` 点，让我们能够抓取到请求的明文信息即可。

## 十、HTTPS明文通用hook点

HTTPS 在 TLS 加密后传输，必须在加密前/解密后拦截，即 SSL/TLS 层或应用层。

### Java端

| Hook 点 | 类/方法 | 说明  |
| --- | --- | --- |
| **标准 HttpsURLConnection** | `javax.net``.ssl.HttpsURLConnection.getOutputStream()` | 应用层写入明文 |
|     | `javax.net``.ssl.HttpsURLConnection.getInputStream()` | 应用层读取明文 |
| **SSLSocket** | `javax.net``.ssl.SSLSocket.getOutputStream()` | SSL Socket 明文出口 |
|     | `javax.net``.ssl.SSLSocket.getInputStream()` | SSL Socket 明文入口 |
| **SSLEngine** | `javax.net``.ssl.SSLEngine.wrap()` | 明文 → TLS 密文 |
|     | `javax.net``.ssl.SSLEngine.unwrap()` | TLS 密文 → 明文 |
| **OkHttp + TLS** | `okhttp3.internal.connection.RealConnection.connectTls()` | TLS 握手点 |
|     | `okhttp3.internal.http1.Http1Codec.readResponse()` | HTTP/1.x 响应读取 |
|     | `okhttp3.internal.http2.Http2Codec.readResponseHeaders()` | HTTP/2 响应头 |
| **自定义 TrustManager** | `X509TrustManager.checkServerTrusted()` | 证书校验点，可 dump 证书 |
| **KeyManager** | `X509KeyManager.chooseClientAlias()` | 客户端证书选择 |

### C/C++ 端 (Native)

| so 文件 | 函数  | 获取内容 | 说明  |
| --- | --- | --- | --- |
| **`libssl.so`** / **`libcrypto.so`** （系统 OpenSSL/BoringSSL） | `SSL_write()` | **明文请求体** | 加密前的 HTTP 请求 |
|     | `SSL_read()` | **明文响应体** | 解密后的 HTTP 响应 |
|     | `BIO_write()` / `BIO_read()` | 中间层数据 | BIO 链层，可能在 SSL 之上或之下 |
|     | `SSL_connect()` / `SSL_do_handshake()` | 握手信息 | 客户端握手发起，可 dump 证书 |
|     | `SSL_get_peer_certificate()` | 对端证书 | 获取 X509 证书对象 |
| **`libmbedtls.so`** （App 自带或系统） | `mbedtls_ssl_write()` | **明文请求体** | 加密前明文 |
|     | `mbedtls_ssl_read()` | **明文响应体** | 解密后明文 |
|     | `mbedtls_ssl_handshake()` | 握手信息 | 包含证书交换过程 |
|     | `mbedtls_ssl_get_peer_cert()` | 对端证书 | 获取 peer 证书链 |
| **`libwolfssl.so`** （App 自带） | `wolfSSL_write()` | **明文请求体** | 类似 OpenSSL |
|     | `wolfSSL_read()` | **明文响应体** | 类似 OpenSSL |
|     | `wolfSSL_get_peer_certificate()` | 对端证书 | 获取 X509 对象 |
| **`libgnutls.so`** （App 自带，Android 极少） | `gnutls_record_send()` | **明文请求体** | 记录层发送（加密前） |
|     | `gnutls_record_recv()` | **明文响应体** | 记录层接收（解密后） |
|     | `gnutls_handshake()` | 握手信息 | TLS 握手过程 |
|     | `gnutls_x509_crt_export()` | 证书数据 | 导出证书用于分析 |
| **App 自身 so** （ `libnative.so` 等，静态链接 SSL 库时） | 上述各库的对应函数 | **明文/证书** | 函数实际在 App so 内，需确认基址+偏移或符号 |
| **`libc.so`** （系统 Bionic） | `connect()` | 目标地址 | 获取 IP:Port，用于流量关联 |
|     | `getaddrinfo()` / `gethostbyname()` | 域名解析 | 获取请求目标域名 |
|     | `send()` / `recv()` | **密文流量** | TLS 加密后的数据，分析价值低 |
|     | `write()` / `read()` | **密文流量** | 通用 fd 操作，同上 |

* * *

## 结尾小结

-   抓不到包时按顺序排查：流量有没有到代理 → 证书是否被信任（系统区/用户区）→ 是否 `NO_PROXY` → 是否 SSL Pinning（OkHttp/SSLSocket/Native）→ 协议/长连接/加固。
-   直连 Socket 不走系统代理，需要 VPN/Brook 等网络层引流；代理抓不到时可以退回到 Java/Native 的明文 Hook 点。
-   客户端防护无法做到绝对不可绕过，防守应结合 Native 校验、运行时检测、加固与服务端风控。
