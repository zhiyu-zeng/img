---
title: 【看雪】某洲游戏辅助八宝洲详细原理剖析
source: https://bbs.kanxue.com/thread-293948.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-19T19:11:14+08:00
trace_id: 14bb1178-877f-442a-a15d-65b0c6d1ed70
content_hash: 5288c2d6fc0e7590f91c5f61b178444a8aaea853ab4cffec464d4e0bc9d6ce69
status: synced
tags:
  - 看雪
  - 游戏安全
  - 内核
series: null
feed_source: 看雪·Android安全
ai_summary: 这套 Android 游戏辅助由 Java 界面进程、`:runtime` 服务和 `libbabao_payload.so` 原生核心三层组成，运行时用 `su -c` 拉起原生进程，再连接内核模块 `nb9` 实施透视与自瞄。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43b75244-d011-8171-8f83-dd9bef932eb5
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 这套 Android 游戏辅助由 Java 界面进程、`:runtime` 服务和 `libbabao_payload.so` 原生核心三层组成，运行时用 `su -c` 拉起原生进程，再连接内核模块 `nb9` 实施透视与自瞄。
> 
> - **启动与鉴权链：** `SplashActivity` 延迟 400ms 跳 `MainActivity`，登录按钮最终调用 `mg.j("babao.VERIFY", card)`，经 `startForegroundService` 拉起 `BabaoService`；原生核心校验 SHA-256 后带 `--verify-only` 执行，`sub_367FD8` 发 `action="validate"` 请求到 `verify.by520a.com`，通过 `sub_3725F0` 验证 JWT、RSA 签名后才进入 `HomeActivity`。
> - **运行会话：** `HomeActivity` 的 `mg.j("babao.RUN","")` 转成 `action="activate"`，并追加 `--owner-pid`、`--cpu-mask`；`sub_36CC84` 启动心跳，`sub_31477C` 进入主悬浮窗循环，通过 `ioctl` 与内核模块交互。
> - **驱动刷入：** 驱动以 `rt-drivers.index` + `rt-drivers.tar.xz` 双资产存储，先按 `uname -r` 匹配内核版本，再解 XZ、逐 512 字节读 TAR 头定位 `drivers/RT/6.1.sh`，校验长度与 SHA-256 后交 `TerminalActivity` 执行。
> - **内核模块能力：** `nb9` 挂钩 `ioctl`，请求号 `601` 读写进程内存、`603` 按模块基址查询（`get_module_base` 遍历 VMA 比对文件名）、`618` 查状态；遍历对象、用名称池和长度派生的 XOR key 还原类名、读取骨骼变换矩阵并投影到虚拟视点，构成透视算法主体。
> - **其余功能：** 自瞄通过读骨骼、算屏幕中心偏差并以模拟触摸或陀螺仪输入修正视角；“解密”另起进程抓 UDP 包做 XTEA-CBC 解封装，但结果未接入人物解析且动态密钥不完整。

***本文仅限安全研究与学习交流，严禁将本文内容用于任何商业或非法用途，本文涉及的代码及资源版权归原权利人所有，侵删。***  
***文中涉及到的所有数据和地址都已经脱敏处理不涉及任何敏感真实的数据和偏移地址。***

`AndroidManifest.xml` 设置入口为 `com.example.myapplication.SplashActivity` 。

```python
android:name="com.example.myapplication.SplashActivity"
<action android:name="android.intent.action.MAIN"/>
<category android:name="android.intent.category.LAUNCHER"/>
```

跟进 `SplashActivity` ，分析 `onCreate(...)` 主要是启动了一个400毫秒的延迟任务 `ik1.run()` 。

```python
public final void onCreate(Bundle bundle) {
    public final Handler G = new Handler(Looper.getMainLooper()); 
    super.onCreate(bundle);
    
    设置内容视图
    设置状态栏透明、导航栏黑色      
    加粒子背景 kk1                  
    findViewById 绑定 7 个控件          

    this.G.postDelayed(new ik1(this, 0), 400L); // handler.postDelayed(要执行的任务, 延迟毫秒数)
}
```

跟进 `ik1.run()` 分析，使用三元运算进入了 `MainActivity.class` 。

```python
Class cls = z ? MainActivity.class : IntroActivity.class;
// 三元运算符选目标页面。
// z == true  → cls = MainActivity.class   （登录页）

splashActivity.startActivity(new Intent(splashActivity, (Class<?>) cls));
// 从当前上下文，打开目标 Activity
```

打开 `MainActivity.onCreate()` ，里面有：

```python
setContentView(R.layout.activity_main);
```

接着打开资源：

```python
res/layout/activity_main.xml
```

里面可以看到这样的内容：

```python
<EditText
    android:id="@+id/et_username"
    android:hint="请输入卡密"/>

<androidx.appcompat.widget.AppCompatButton
    android:id="@+id/btn_login"
    android:text="登录"/>
```

**从登录按钮找到保存它的字段。**  
回到 `MainActivity.onCreate()` ，搜索 `R.id.btn_login`

```python
View viewFindViewById8 =findViewById(R.id.btn_login);

viewFindViewById8.getClass();

this.F = (Button) viewFindViewById8; // R.id.btn_login → MainActivity.F
```

继续看 `F` 的使用，可以找到：

```python
int i2 = 2;
Button button4 = this.F;

button4.setOnClickListener( // 点击监听器
    new dr0(this, i2)
);

public dr0(MainActivity mainActivity, int i) { // dr0 的构造方法
    this.d = i; // d = 2
    this.e = mainActivity; // e = 当前 MainActivity
}
```

跟进函数的 `onClick()` 。

```python
public final void onClick(View view) {
    int i = this.d;
    MainActivity mainActivity = this.e;

    switch (i) {
        case 0:
            // 退出相关操作。
            return;
        case 1:
            // 协议相关操作。
            return;
        default: // i = d = 2 进入
            mainActivity.t();
            return;
    }
}
```

因此点击登录按钮，会调用 `MainActivity.t()` 。  
**跟进com.example.myapplication.MainActivity：**

```python
public final void onLoginClick() {
    State state = BabaoService.A;

    // 读取并清理输入
    String card = cardInput.getText().toString();
    card = removeInvisibleCharacters(card);
    card = trimWhitespace(card);

    // 输入时校验字符与长度
    if (card.length() > 0 && !matchesCardFormat(card)) {
        shakeLoginCard();
        cardInput.setError("请输入 10–64 位完整卡密");
        return;
    }

    // 校验协议勾选
    if (!agreement.isChecked()) {
        showAgreement();
        return;
    }

    // 原生程序运行中且在等卡密：直接交付
    if (state.busy && state.waitingKey) {
        if (!connection.submitKey(card)) {
            cardInput.setError("请输入完整卡密并等待连接");
        }
        return;
    }

    loginButton.setEnabled(false);
    loginButton.setText("登录中...");

    // 请求后台开始验证任务
    if (!connection.startTask("babao.VERIFY", card)) {
        loginPending.set(false);
        loginButton.setEnabled(true);
        loginButton.setText("登录");
        showStatus(BabaoService.A.status);
    }
}
```

`MainActivity.t()` 负责安排登录流程；真正的在线授权验证在原生核心里完成—— `startTask("babao.VERIFY", card)` 。  
对应原型为 `mgVar3.j("babao.VERIFY", string2)` 。  
进入 `mg.j` 分析。

```python
boolean j(String action, String card) {
    if (!this.h) { // 首份服务状态快照未到
        this.i = new e11(action, card); // 暂存任务
        return true;
    }

    this.j = card;              // 暂存卡密，暂不入 Intent
    this.l = BabaoService.A.j;  // 旧任务编号
    this.m = null;              // 待关联的新任务编号
    this.k = action;            // 本次任务类型

    Intent intent = new Intent(activity, BabaoService.class)
            .setAction(action);
    intent.putExtra("babao.PROMPT_KEY", promptKey); // 是否提示输入卡密
    intent.putExtra("babao.SU_BINARY", suBinary); // su 可执行文件路径
    intent.putExtra("babao.CPU_MASK", cpuMask); // CPU 亲和性掩码

    activity.startForegroundService(intent); // 跨进程启动服务
    return true;
}

// 界面进程：绑定服务并注册监听
bindService(
        new Intent(activity, BabaoService.class),
        serviceConnection,
        Context.BIND_AUTO_CREATE
);

// 连接成功
public void onServiceConnected(ComponentName name, IBinder iBinder) {
    mgVar.f = new Messenger(iBinder); // 保存跨进程通道
    mgVar.i(1, new Bundle());         // 消息 1：注册监听
}

// 消息 3：服务端状态快照
void handleMessage(Message message) {
    mgVar.h = true; // 首份状态已收到
    BabaoService.A = readState(message.getData());

    if (mgVar.i != null && !BabaoService.A.a) {
        mgVar.j(mgVar.i.action, mgVar.i.card); // 补发暂存任务
    }
}
```

在静态代码里是找不到 `mg.j()` 直接写代码去调用 `BabaoService.onStartCommand()` 的地方，因为这是 **跨进程的组件通信**。  
界面调用了系统的 `startForegroundService` 。 **Android 操作系统** 接收到了这个请求，看参数找到目标类 `BabaoService` 。系统在底层负责拉起 `:runtime` 进程，并把装满数据的 `Intent` 传给 `BabaoService` 的 `onStartCommand()` 方法。

```python
// :runtime 进程：服务接收任务
public int onStartCommand(Intent intent, int flags, int startId) {
    String action = intent.getAction();

    suBinary = readSuBinary(intent);
    cpuMask = readCpuMask(intent);
    busy = true;
    currentAction = action;
    currentTaskId = System.nanoTime(); // 本地任务编号

    synchronized (stateLock) {
        parser = new NativeOutputParser();
    }

    startForeground(1401, buildNotification()); // 提升到前台防杀
    publishSnapshot();                          // 回发状态给界面

    boolean promptKey = intent.getBooleanExtra("babao.PROMPT_KEY", false);
    executor.execute(new rg(0, this, action, promptKey)); // 耗时任务交给线程池
    
    return START_NOT_STICKY;
}
```

executor.execute() -> 交给线程池，线程池会分配一个后台线程，去执行 `rg` 的 `run()` 方法。  
`rg.run()` 最终会执行 `rg.a()` 函数。

```python
class rg implements Runnable {
    String action; // 本次任务类型babao.VERIFY
    boolean promptKey; // 是否加 --prompt-key

    @Override
    public void run() {
        // 读清单并校验原生核心
        PayloadMetadata meta = readPayloadMetadata(); // assets/babao_payload.json
        File core = findNativePayload();              // libbabao_payload.so

        if (!core.isFile()) fail("内置程序不存在");
        if (core.length() != meta.bytes) fail("文件长度不符");
        if (!sha256(core).equals(meta.sha256)) fail("文件校验不符");

        // 按任务类型拼参数
        String modeArgs = "";
        if ("babao.VERIFY".equals(action)) modeArgs = " --verify-only";
        else if ("babao.CONFIG".equals(action)) modeArgs = " --license-config";
        if (promptKey) modeArgs += " --prompt-key";

        // 拼 Root 命令，先打印 PID，再 exec 原生核心
        String cmd =
                "printf '__BY_PID__=%s\\n' \"$$\"\n" +
                "exec " + shellQuote(core.getAbsolutePath()) +
                " --launcher --verbose" + modeArgs;

        // su -c 启动，合并 stderr 到 stdout
        Process p = new ProcessBuilder(service.suBinary, "-c", cmd)
                .redirectErrorStream(true)
                .start();

        // 解析 PID，其余交给 NativeOutputParser
        try (BufferedReader r = new BufferedReader(
                new InputStreamReader(p.getInputStream()))) {
            String line;
            while ((line = r.readLine()) != null) {
                if (line.startsWith("__BY_PID__=")) {
                    long pid = Long.parseLong(line.substring("__BY_PID__=".length()));
                    // 记录 pid
                } else {
                    service.parser.parse(line);
                }
            }
        } catch (Exception e) {
            fail("读取原生进程输出失败");
        }
    }

    // readPayloadMetadata()：读取 assets/babao_payload.json 的 version/project/sha256/bytes
    // findNativePayload()：定位 nativeLibraryDir/libbabao_payload.so
    // sha256(File)：计算文件 SHA-256
    // shellQuote(String)：单引号安全转义
    // fail(String)：抛 IllegalStateException
}
```

通过执行文件进入 `libbabao_payload.so` 。  
前面分析中在 `rg.a()` 中 `babao.VERIFY` 从最开始Java层传入到so层变为 `--verify-only` 。

```python
 if ("babao.VERIFY".equals(action)) 
     modeArgs = " --verify-only";
```

IDA打开 `libbabao_payload.so` ，交叉引用 `--verify-only` 跟进 `sub_31F82C` 。  
`sub_31F82C` 是这里的原生命令分发函数，要看解析后的标记传给谁。

```python
bool ok = sub_36AA74(
    context,       // 保存身份、网络、授权等数据的上下文对象
    configOnly,    // 是否只读取配置
    promptKey,     // 是否要求输入新卡密
    verifyOnly     // 是否只验证——babao.VERIFY
);
```

`sub_36AA74` 会处理身份初始化、配置请求，以及缓存卡密等逻辑。

```python
initClientIdentity(context);             // 首次生成 client_id，保存在 /data/local/tmp/by-channel-gate
requestAndVerifyConfig(context);         // 请求并校验项目配置

// 省略只读配置、其他授权模式及失败处理
if (needKeyInput) {
    card = sub_36A234(...);              // 输出“请输入卡密”，等待从 stdin 读取一行
} else {
    card = cachedCard;                   // 使用缓存卡密，后面仍要联网验证
}

action = verifyOnly ? "validate" : "activate";
sub_367FD8(...);                         // 构造授权请求，处理返回结果
```

跟进 `sub_367FD8` 。本次启动带了 `--verify-only` ，卡密验证请求里的 `action` 取 `validate` ，主要字段如下：

```python
{
  "protocol": 2,
  "action": "validate",
  "project": "by520",
  "client_id": "本机保存的身份标识",
  "version": "2.2.0",
  "timestamp": "当前时间",
  "nonce": "本次请求生成的随机值",
  "key": "卡密",
  "device_label": "BY Android"
}
```

继续看 `sub_367FD8` 里的网络调用。收到响应后，程序会调用 `sub_3725F0` 检查返回的 JWT。

```python
// Host 为 verify.by520a.com，检查 TLS 证书和主机名
sub_3532CC("/license/api.php", ...);

// 验证签名算法和 RSA 签名，核对签发者、项目、client_id、请求关联信息、有效时间和授权动作
sub_3725F0(...);
```

需要绑定频道时，原生程序先发起 `check` ，必要时通过 `challenge` 获取验证码和频道信息。

```python
check → challenge → Java 弹窗显示验证码和频道 → 等待后再次 check
```

验证通过后，原生程序会尝试保存卡密，并输出下面两行文字。

```python
[验证通过] 卡密与频道检查完成（不占用在线名额）。
[有效期] ...
```

`--verify-only` 模式下，原生程序输出结果后退出。  
回到 `rg.a()` ，继续看 `completed` 在哪里赋值。

```python
int exitCode = process.waitFor();
completed = exitCode == 0 && !stopping && !parser.failed; // 本次任务正常结束
```

服务再次通过消息类型 `3` 把快照发给界面。跟进 `mg.g()` 里的 `this.e.f(snapshot)` ，回到 `MainActivity.onCreate()` 找到 `this.e` 对应的回调。

```python
this.K = new mg(
    this,
    new i(..., "renderNativeLogin", ...) // 保存到 mg.e
);
```

打开 `i` 里处理 `MainActivity` 的分支。本次 `babao.VERIFY` 任务结束后，登录页会同时判断 `completed` 和 `verified` 。

```java
if (snapshot.running && snapshot.verified) {
    activity.v(snapshot);           // 已经在运行
    return;
}

if (!snapshot.action.equals("babao.VERIFY")) return;

updateLoginControls(snapshot);

if (!snapshot.busy) {
    loginPending.set(false);        // 对应 MainActivity.t() 里的 compareAndSet(false, true)

    if (snapshot.completed && snapshot.verified) {
        activity.v(snapshot);       // 任务正常结束，并且收到验证通过的提示
    }
}
```

**进入 `MainActivity.v()` ，找到跳转到主页的代码。**

```java
saveExpiryDisplayData(snapshot.expiry);
saveOrRemoveRememberedCard();       // “记住卡密”控制登录页回填，原生缓存单独保存

Intent intent = new Intent(this, HomeActivity.class);
intent.putExtra("native_verified", true);
intent.putExtra("expires", snapshot.expiry); // 来自 ng.a() 解析的 [有效期]

startActivity(intent);
finish();
```

打开 `HomeActivity` ，跟进运行按钮的点击事件。这里再次调用 `mg.j()` ，任务类型换成了 `babao.RUN` 。

```java
mg.j("babao.RUN", ""); // 本次没有从界面传入新卡密
```

回到 `rg.a()` ， `RUN` 不再拼接 `--verify-only` ，另外带上服务进程的 PID 和 CPU 配置。

```
--owner-pid <服务进程 PID>
--cpu-mask <配置值>
```

`sub_31F82C` 解析 `babao.RUN` 后，传给 `sub_36AA74` 的 `verifyOnly` 为 `false` 。这次走 `activate` ，建立运行会话后启动心跳。

```python
sub_36AA74
    → sub_367FD8    发送 activate 请求
    → sub_36CC84    启动心跳，更新运行授权状态
    → 后续初始化
    → sub_31477C    进入主悬浮窗的创建和绘制流程
```

跟进 `sub_31477C` ，主页启动的主菜单由 `libbabao_payload.so` 创建。

```python
sub_329988(...);  // 初始化系统图形 API

// sub_316A14 → sub_32AAF8 → sub_32B4D4，取得绘制用的 Surface
Surface surface = createOverlaySurface("BYOverlay");

while (shouldKeepRunning()) {
    if (!sub_36C148(...)) break; // 检查会话活动状态、停止标记和本地运行期限

    updateDisplayState();
    processInput();
    drawFrame(surface);
    presentFrame(surface);
}

destroyOverlaySurface(surface);
```

服务进程的 `ng.a()` 识别到主启动输出中的 `[4/4]` 后，将运行状态更新为菜单已就绪。

## 内核驱动加载与原理剖析

在 JADX 中搜索主页上的 `驱动刷入` 和 `仅 RT 驱动 · 按内核选择` ，步入 `oe0` 和 `bc0.a()` 。  
`bc0.a()` 的 JADX 代码反编译不完整，这里阅读其 Smali，找到读取驱动列表时用到的两个文件。

```python
rt-drivers.index      // 驱动索引，记录有哪些驱动、路径、长度和哈希
rt-drivers.tar.xz     // 驱动归档，保存实际的驱动脚本
```

`bc0.a()` 里创建的 `bd0` 对象将索引处理成下列格式。

```python
DriverAssetEntry entry = new DriverAssetEntry(
    type,              // RT
    version,           // 界面显示的版本
    assetPath,         // drivers/RT/6.1.sh，归档内的路径
    fileName,          // 6.1.sh，提取后的文件名
    uncompressedSize,  // 3400796，解压后的字节数
    sha256,            // 索引中记录的完整摘要
    archiveAsset       // rt-drivers.tar.xz
);
```

继续看驱动选项绑定的监听器，进入 `cc0.onTouch()` 。按下时处理动画，手指抬起后才开始检查选中的版本。

```python
if (event.getAction() == MotionEvent.ACTION_UP) {
    String kernelVersion = homeActivity.v(); // 读取当前内核版本
    int matchLevel = HomeActivity.w(entry.version, kernelVersion);

    if (kernelVersion != null && !isBlank(kernelVersion) && matchLevel == 0) {
        showMessage("驱动与当前内核不匹配");
        return true;                         // 已取得版本，并且明确不匹配
    }

    // 继续提取选中的脚本
}
```

`HomeActivity.v()` 查询内核版本的命令。 `HomeActivity.w()` 取出版本开头的数字，按完整数字前缀或主版本系列判断匹配程度。

```python
uname -r 2>/dev/null   # 输出内核版本，忽略错误输出
```

**回到 `cc0.onTouch()` ，跟进 `entry.assetPath` 的使用位置。** 程序先解压 XZ 数据，再逐项读取 TAR 文件头，直到路径和索引里的 `drivers/RT/6.1.sh` 一致。

```python
File output = new File(cacheDir, entry.fileName);
File temporary = new File(cacheDir, entry.fileName + ".part");

InputStream archive = assets.open(entry.archiveAsset);
InputStream tar = openXzDecompressionStream(archive);

while (hasNextTarEntry(tar)) {
    // 读 512 字节 TAR 头
    byte[] headerBytes = readFully(tar, 512); // 每个文件头占 512 字节

    TarHeader header = new TarHeader();
    header.path = parseString(headerBytes, 0, 100);   // 路径字段
    header.size = parseOctal(headerBytes, 124, 12);   // 文件大小：偏移 124，长度 12，八进制
    header.typeflag = headerBytes[156];               // 类型字段

    if (!header.path.equals(entry.assetPath)) {
        skipEntry(tar, header);            // 跳过当前文件及对齐填充
        continue;
    }

    if (!header.isRegularFile()) fail();
    if (header.size != entry.uncompressedSize) fail();

    String hash = copyAndCalculateSha256(tar, temporary, header.size);
    if (!hash.equals(entry.sha256)) fail();

    promoteTemporaryFile(temporary, output); // 校验通过后改名，改名失败则复制
    break;
}
```

脚本校验通过后， `cc0.onTouch()` 构造命令列表，通过 `Intent` 交给 `TerminalActivity` 。

```python
Intent intent = new Intent(activity, TerminalActivity.class);
intent.putStringArrayListExtra("shell_commands", commands);
intent.putExtra("driver_install", true); // 终端页按驱动安装任务处理
activity.startActivity(intent);
```

打开 `TerminalActivity.onCreate()` ，跟进 `shell_commands` ，执行终端任务的是 `w5.run()` 的 `case 20` 。

```python
TerminalActivity.onCreate()
    → y(...)
    → w(...)
    → 新线程执行 w5.run()
    → case 20
    → w5.b()
```

`w5.b()` 通过 `ProcessBuilder` 启动外部进程，终端页负责显示输出和接收输入。

```python
// w5.b()，只保留终端读取输出的部分
Process process = builder.redirectErrorStream(true).start(); // 合并标准输出和错误输出
InputStream output = process.getInputStream();
```

`6.1.sh` 自解压。

```python
6.1.sh
├── Shell 文本          // 检查当前 UID 和指定的 Telegram 缓存文件
├── #BINARY        
└── ARM64 加载器        // 使用 Root 权限
    └── nb9 模块数据     // 加载成功后由内核管理
```

脚本执行中还会询问是否跳转频道。  
检查通过并执行完加载器后，脚本把加载器的退出码交回终端。

```python
ret=$?     # 先保存加载器的退出码
# 中间清理临时加载器文件，已经加载的模块仍由内核管理
exit $ret
```

## nb9内核模块-6.1

内核模块包含 206 个有实际代码的函数符号。  
下面是主要功能：

| 功能  | 已定位的关键函数 | 作用  |
| --- | --- | --- |
| 初始化与清理 | `init_module` 、 `hook_module_cleanup` | 建立运行环境，退出时回收资源 |
| 上下层通信 | `my_sys_ioctl_replace` | 接收、分派用户态请求 |
| 进程与内存 | `rw_get_mm` 、 `read_process_memory` 、 `write_process_memory` | 找到进程地址空间，执行内存访问 |
| 映射文件查询 | `get_module_base` | 根据文件名寻找进程中的映射区域 |
| 触摸输入 | `shushu_touch_init/handle/destroy` | 接入触摸设备，维护按下、移动、释放状态 |
| 传感器处理 | `gyro_register` 、 `gyro_handler_pre` | 在传感器发送路径处理事件数据 |
| Hook、断点等基础设施 | `hook` 、 `install_hw_bp` 、 `install_brk_bp` 等 | 改变调用路径、捕获执行事件 |

下面主要分析 **上下层通信、进程与内存、映射文件查询** 三个主要功能即可。

### 上下层通信

**`nb9` 拦截的是 `ioctl` 系统调用的处理路径。** `install_ioctl_hook()` 负责建立拦截关系， `my_sys_ioctl_replace()` 是模块自己接收并分派请求的函数。

```python
libbabao_payload.so
    └─ 发起 ioctl 请求
        └─ nb9 的 my_sys_ioctl_replace()
            ├─ 模块识别的请求    进入对应的处理分支
            └─ 其他请求          交给之前保存的原处理函数
```

`ioctl` 的第二个参数是请求号，用来区分操作。

```python
long dispatch(request_number, user_argument)
{
    switch (request_number) {
    case 601: // 进程内存读取
        return handle_memory_read(user_argument);
    case 603: // 模块基址查询
        return handle_mapping_query(user_argument);
    case 618: // 驱动状态查询，用于连接探测
        return handle_status_query(user_argument);
    // 其他受支持请求……
    default:
        return original_ioctl_handler(...);
    }
}
```

主要功能就是请求 `601` 其主要布局如下：

```python
struct ReadRequest {
    int32_t pid; // 偏移 0：pid
    // ARM64 布局中这里有 4 字节对齐空隙。
    uint64_t address;  // 偏移 8：address
    uint64_t buffer; // 偏移16：buffer
    uint64_t size; // 偏移24：size
};
```

### 进程与内存

内存读取的第一项工作，是把 PID 变成一个可使用的进程地址空间。PID 只是一个编号。模块需要先找到相应任务，再获得它的地址空间信息，才能解释“这个地址在这个进程里映射到了哪里”。  
对应函数是 `rw_get_mm` 。

```python
// rw_get_mm() 涉及的几个对象，省略结构体成员
struct pid;            // 内核管理的进程标识
struct task_struct;    // 描述任务
struct mm_struct;      // 描述任务使用的用户虚拟地址空间
```

中间还会释放不再需要的 PID、task 引用。  
拿到 `mm` 后， `read_process_memory()` 真正的读内存。  
主路径为：

```python
检查参数
 → 取得目标 mm
 → 按 4KB 页边界拆分请求
 → 虚拟地址转物理页
 → 复制数据到调用方缓冲区
 → 处理下一块
 → mmput 释放引用
```

其中还有 `lockfree_va_to_pa` 做虚拟地址转换。

### 映射文件查询

在游戏进程的“内存地图”里，需要按名字查出某个库的起始地址，这是是后面“算偏移、顺指针找坐标”的起点。  
游戏里的关键数据，往往相对于某个.so（比如 libexample.so）有固定偏移。但时Android 有 ASLR（地址空间随机化），以及不同机型、版本、加载顺序也会影响地址。因此必须先运行起来，在目标进程的实际内存映射里找到这个.so 现在在哪  
在内核模块中对应的函数是 `get_module_base()` 。  
核心流程：

```python
根据 PID 找到任务
  → 取得 mm
  → 遍历 VMA
  → 看这个区域是否关联文件
  → 取得文件路径及文件名
  → 比较名称
  → 返回第一个匹配区域的起始地址
```

看函数里的 `d_path` 、 `strrchr` 和 `strcmp` 。对照它们处理的字符串，可以看出最后比较的是文件名。

```python
// 两个目录中各有一个同名文件
const char *a = "/example/a/libexample.so";
const char *b = "/example/b/libexample.so";

const char *nameA = strrchr(a, '/') + 1;  // 取最后一个斜杠后面的文字
const char *nameB = strrchr(b, '/') + 1;  // 示例路径中都含有斜杠

bool samePath = strcmp(a, b) == 0;         // false，目录不同
bool sameName = strcmp(nameA, nameB) == 0; // true，文件名相同
```

## 透视

再次声明 ***文中涉及到的所有数据和地址都已经脱敏处理不涉及任何敏感真实的数据和偏移地址。***

首先要找到游戏模块映射。

```python
struct ModuleRequest {
    uint64_t pid; // 进程
    const char* basename; // 模块文件名
    uint64_t base; // 查询结果
};

ModuleRequest q = {uint32_t(pid), "libXX4.so", 0, 0};
if (ioctl(0, 603, &q) != 0 || q.base == 0)
    return false;                        // 603 == 0x25B
```

603就对应上面分析的内核的映射文件查询功能  
接下来沿指针链读取对象、位置和虚拟视点。  
先定义三个符号：

```python
U64(a)：读取地址a处8字节，解释成64位无符号整数
U32(a)：读取地址a处4字节，解释成32位无符号整数
F32(a)：读取地址a处4字节，解释成32位浮点数
```

八宝洲的相关成功路径可以整理为：

```c
R = U64(B + 0x204601F0); 

L = U64(R + 0xF8);

A        = U64(L + 0x98);
count    = U32(L + 0xA0); 
capacity = U32(L + 0xA4); 

P = U64(A + index * 8);

Q = U64(P + 0x180);

x = F32(Q + 0x168);
y = F32(Q + 0x16C);
z = F32(Q + 0x170);
```

此外，真实代码把数组描述一次读出 16 字节，把位置一次读出 12 字节；上面拆开是为了让每个字段的位置更清楚。  
**下面详细解释：**  
一、 先搞懂三个符号（U64、U32、F32）  
这就好比你去读内存，得先决定用多大口径的杯子去舀水：

-   **`U64(a)`**：去地址 `a` ，读 **8个字节**，当成一个大数字。通常是存“地址（指针）”。
-   **`U32(a)`**：去地址 `a` ，读 **4个字节**，当成一个整数。通常是存“数量/容量”。
-   **`F32(a)`**：去地址 `a` ，读 **4个字节**，当成小数（浮点数）。通常是存“坐标”。

1.  找到游戏的“总部”

```python
R = U64(B + 0x10000000);
```

`B` 是你查到的游戏核心库的起点（总部大楼）。游戏辅助拿着专门的“门牌号”（偏移量 `0x10000000` ）在总部大楼里找，拿到了一个叫 `R` 的地址。

2.  找到“人事档案室”

```python
L = U64(R + 0xF8);
```

顺着刚才的楼层索引（ `R` ），人事档案室在 `0xF8` 房间。走过去，发现 `L` 就是“档案室的大门”。

3.  找到“员工名册”和“当前人数”

```python
A        = U64(L + 0x98);
count    = U32(L + 0xA0); // 数量
capacity = U32(L + 0xA4); // 容量
```

进了档案室，你首先找到了员工名册（ `A` ）放在哪。然后你又看到了这期名册印了多少本（ `count` ，当前有几个敌人），以及名册最多能印多少本（ `capacity` ，最大容量）。如：“当前登记在册 12 人，最大容量 50 人”。

4.  点名，找到具体的“某个敌人”

```python
P = U64(A + index * 8);
```

`index` 是你要找的第几个敌人（比如 0 是第一个，1 是第二个）。因为每个敌人的地址占 8 个字节（64位），所以用 `index * 8` 。你在名册上翻到第 `index` 页，拿到了这个敌人的“个人档案盒（ `P` ）”。如：要找第 3 个敌人。翻到花名册的第 3 页，上面写着他的档案盒存放在 `P` 柜子。

5.  打开敌人的“身体属性面板”

```python
Q = U64(P + 0x180);
```

光有档案盒还不够，游戏把敌人的实际模型数据（血量、坐标等）存在了另一个地方。你顺着档案盒（ `P` ），加上偏移量 `0x180` ，找到了这个敌人的“实体对象（ `Q` ）”。如：“XX的真实肉体在 `Q` 号房间”。

6.  拿到目标：X、Y、Z 坐标

```python
x = F32(Q + 0x168);
y = F32(Q + 0x16C);
z = F32(Q + 0x170);
```

终于到了 `Q` 房间！在房间里分别读取 3 个位置的浮点数（小数）。  
\- `0x100` 读出来是 **X** 坐标。  
\- `0x200` 读出来是 **Y** 坐标。  
\- `0x300` 读出来是 **Z** 坐标。  
进了 `Q` 号房间，拿尺子量出了他离地面的高度（Z）、离东墙的距离（X）、离南墙的距离（Y）。 **拿到这三个数，辅助的“透视”和“自瞄”就有数据支撑了。**  
游戏对象里存的不是类名字符串，而是一个数字编号；程序拿这个数字编号去“名称字典”里查，经过查页、找条目、读长度、读字节、再按长度算 key 做 XOR 解码，最后还原出能看懂的类名字符串。

```python
uint32_t nameId = Read<uint32_t>(object + 0x1C); // 从对象里读一个 4 字节的“名称标识”

uint64_t block = Read<uint64_t>(namePoolBase + ((nameId >> 15) & 0x1FFF8) + 0x38); // sub_323E44：用 nameId 找名称页

uint64_t entry = block + 2 * uint64_t(nameId & 0x3FFFF); 
uint16_t header = Read<uint16_t>(entry); // // 在页内找条目，读 2 字节条目头

size_t length = header >> 6;
string name = ReadNameBytes(entry + 2, length); // sub_349940：从条目头取长度，再读名称字节
```

把读到的每个名称字节都和同一个 key 异或，得到解码后的名称字符串。

```python
uint32_t n = uint32_t(length);
uint32_t n16 = uint16_t(n);
uint8_t key;
switch (n16 % 9) {
case 0: key = uint8_t((((n & 0x1F) + n) | 0x7F) + 0x80); break;
case 1: key = uint8_t((((n ^ 0xDF) + n) | 0x7F) + 0x80); break;
case 2: key = uint8_t((((n | 0xCF) + n) | 0x7F) + 0x80); break;
case 3: key = uint8_t(((33 * n) | 0x7F) + 0x80); break;
case 4: key = uint8_t(((n + (n16 >> 2)) | 0x7F) + 0x80); break;
case 5: key = uint8_t((3 * n - 123) | 0x7F); break;
case 6: key = uint8_t(((((4 * n) | 5) + n) | 0x7F) + 0x80); break;
case 7: key = uint8_t(((((n16 >> 4) | 7) + n) | 0x7F) + 0x80); break;
case 8: key = uint8_t((((n ^ 0x0C) + n) | 0x7F) + 0x80); break;
}
for (size_t i = 0; i < length; ++i)
    name[i] ^= key;                      // 同一条名称里的各字节使用同一个key
```

名称字符串解码出来以后，程序拿这个类名去判断这个对象到底是谁：是 AI、是靶场目标、是普通角色、是物资、是死亡盒子，还是容器。判断完大类后，人物类还要再读下级状态对象，进一步判断是不是人机、要不要跳过、血量是多少。

```python
bool aiClass = startsWith(name, "NC_BP_DFMCharacter_AI")
            || startsWith(name, "NC_BP_DFMAICharacter");
bool rangeClass = (name == "BP_RangeTargetCharacter_C");
bool character = (name == "NC_BP_DFMCharacter_C") || rangeClass || aiClass;
bool pickup = (name == "NC_BP_InventoryPickup_C");
bool deadBox = (name == "NC_BP_Inventory_DeadBody_C");
bool container = (name.find("SingleItemContainer") != string::npos);

// 人物成功解析路径还使用下级状态对象
uint64_t state = Read<uint64_t>(object + 0x390);
bool bot = aiClass;
if (!aiClass && !rangeClass && state) {
    uint8_t flag = 0;
    bool ok = ReadTarget(state + 0x518, &flag, 1);
    bot = ok && ((flag & 1) != 0);       // 保留读取是否成功和低位条件
}
// 生命值来源
uint64_t attr1 = Read<uint64_t>(object + 0x10E8);
uint64_t attr2 = Read<uint64_t>(attr1 + 0x280);
float health    = Read<float>(attr2 + 0x3C);
float maxHealth = Read<float>(attr2 + 0x54);
if (!finite(health) || !finite(maxHealth) || health <= 0 || maxHealth <= 0)
    continue;
```

物资、死亡盒子和容器读取自己的名称／ID／状态字段，之后也汇入位置、距离和标签绘制。  
**读取位置与骨骼，如何变成世界坐标。**  
对象位置和靶场专用位置，不同对象分支使用不同字段。：

```python
// sub_323CA4：普通位置成功路径。
uint64_t component = Read<uint64_t>(object + 0x180);
Vec3 position = Read<Vec3>(component + 0x168); // x/y/z共12字节
if (!finite(position)) return false;

// sub_32443C：靶场分支采用不同位置入口。
Vec3 rangePosition = Read<Vec3>(component + 0x220);
float rangeHalfHeight = Read<float>(component + 0x5C0);
float rangeRadius     = Read<float>(component + 0x5C4);
// 函数还校验这两个尺寸为正、有限，半高<=1000且半径<=半高。
```

骨骼数组来自哪里：主循环在 `0x31ABB4` 读 `object+0x3D0` 的指针，交给 `sub_3261BC` ， `selectedBuffer` 决定使用两个数组头中的哪一个：

```python
uint64_t mesh = Read<uint64_t>(object + 0x3D0);
uint32_t selectedBuffer = Read<uint32_t>(mesh + 0x794);
if (selectedBuffer > 1) return false;

ArrayHeader bones = Read<ArrayHeader>(mesh + 0x750 + 16 * selectedBuffer);
if (!bones.data || bones.count < 65 || bones.count > 1024
    || bones.capacity < bones.count || bones.capacity > 4096)
    return false;

Transform meshTransform = ReadTransform(mesh + 0x210); // sub_326434
```

变换结构怎样读取与检查： `sub_326434` 实际读 40 字节，转入本地 48 字节、带填充的结构。

```cpp
struct Transform {                      // 本地整理后布局
    float qx, qy, qz, qw;                // +0：旋转四元数，共16字节
    Vec3 translation; float pad0;       // +16：平移，pad不来自输入
    Vec3 scale;       float pad1;       // +32：缩放
};

bool ReadTransform(uint64_t address, Transform& out) {
    uint8_t raw[40] = {};
    if (!ReadTarget(address, raw, sizeof(raw))) return false;
    out = {};
    copy16(&out.qx, raw);                // raw+0..15 -> 四元数
    copy12(&out.translation, raw + 16);  // raw+16..27 -> 平移
    copy12(&out.scale, raw + 28);        // raw+28..39 -> 缩放

    float q2 = out.qx*out.qx + out.qy*out.qy
             + out.qz*out.qz + out.qw*out.qw;
    return finite(out.translation) && finite(out.scale) && finite(q2)
        && q2 >= 0.5f && q2 <= 1.5f;
}
```

四元数、缩放、平移怎样组成矩阵：这是 `sub_32635C` 的具体运算。这里采用与样本相同的行向量矩阵布局，平移在第 4 行。

```cpp
Mat4 ToMatrix(const Transform& t) {
    float x=t.qx, y=t.qy, z=t.qz, w=t.qw;
    float sx=t.scale.x, sy=t.scale.y, sz=t.scale.z;
    Mat4 m = {};

    m[0][0]=(1-2*(y*y+z*z))*sx;
    m[0][1]=2*(x*y+z*w)*sx;
    m[0][2]=2*(x*z-y*w)*sx;

    m[1][0]=2*(x*y-z*w)*sy;
    m[1][1]=(1-2*(x*x+z*z))*sy;
    m[1][2]=2*(y*z+x*w)*sy;

    m[2][0]=2*(x*z+y*w)*sz;
    m[2][1]=2*(y*z-x*w)*sz;
    m[2][2]=(1-2*(x*x+y*y))*sz;

    m[3][0]=t.translation.x;
    m[3][1]=t.translation.y;
    m[3][2]=t.translation.z;
    m[3][3]=1;                         // 齐次位置矩阵的最后一项
    return m;
}
```

实际读哪些骨点，怎样组合：ELF `0x7F100` 处恢复出固定 15 个索引，主循环 `0x31B350` 按 `48*索引` 取条目。

```python
const int selectedBoneIds[15] = {
    31,30,1,34,6,35,7,36,8,58,62,59,63,60,64
};

Mat4 componentWorld = ToMatrix(meshTransform);
for (int slot=0; slot<15; ++slot) {
    if ((neededBoneMask & (1u<<slot)) == 0)
        continue;                       // 按绘制／选点需求读取，避免无效工作

    Transform bone;
    if (!ReadTransform(bones.data + 48ull*selectedBoneIds[slot], bone))
        continue;

    Mat4 boneMatrix = ToMatrix(bone);
    Mat4 world = Multiply(boneMatrix, componentWorld); // sub_32661C
    Vec3 worldPoint = {world[3][0], world[3][1], world[3][2]};
    worldValid[slot] = finite(worldPoint);
    if (worldValid[slot])
        screenValid[slot] = Project(cameraProjection, worldPoint, screen[slot]);
}
```

矩阵相乘的核心：

```python
// sub_32661C使用NEON计算，改写为便于阅读的标量等价关系。
for (int row=0; row<4; ++row)
    for (int col=0; col<4; ++col)
        result[row][col] = a[row][0]*b[0][col] + a[row][1]*b[1][col]
                         + a[row][2]*b[2][col] + a[row][3]*b[3][col];
```

**按虚拟视点参数投影到屏幕：**  
虚拟视点方向与焦距尺度：主循环 `0x31882C～0x31890C` 把三个角度乘 π/180，调用三次 `sincosf` ，构造三个方向和投影尺度：

```python
float p=camera.angle0 * PI/180.0f;
float y=camera.angle1 * PI/180.0f;
float r=camera.angle2 * PI/180.0f;
float sp=sin(p), cp=cos(p), sy=sin(y), cy=cos(y), sr=sin(r), cr=cos(r);

Projection c;
c.forward = {cp*cy, cp*sy, sp};
c.right   = {sp*sr*cy-sy*cr, sp*sr*sy+cy*cr, -sr*cp};
c.up      = {-(sy*sr+sp*cr*cy), cy*sr-sy*sp*cr, cp*cr};
c.position = camera.position;
c.centerX = screenWidth  * 0.5f;
c.centerY = screenHeight * 0.5f;
c.focal = c.centerX / tan(camera.fovDegrees * 0.0087266f);
c.valid = true;
```

`0.0087266` 是这段中的半角弧度换算近似常量。用宽度一半除以半 FOV 的正切得到焦距尺度：相同横向偏移在深度更大时占用更少像素。

骨点投影的实际公式：这是 `sub_324C8C` ；已用原 ARM64 做离线对照，不再用通用裁剪矩阵示意代替。

```python
bool Project(const Projection& c, const Vec3& world, Vec2& out) {
    out = {0,0};
    if (!c.valid) return false;

    Vec3 d = world - c.position;
    float depth = d.x*c.forward.x + d.y*c.forward.y + d.z*c.forward.z;
    if (!finite(depth) || depth <= 1.0f)
        return false;                   // 样本阈值是1，不只是“<=0”

    float horizontal = d.x*c.right.x + d.y*c.right.y + d.z*c.right.z;
    float vertical   = d.x*c.up.x    + d.y*c.up.y    + d.z*c.up.z;
    out.x = c.centerX + horizontal*c.focal/depth;
    out.y = c.centerY - vertical  *c.focal/depth;
    return finite(out.x) && finite(out.y);
}
```

`dot` 点积在上面展开为三次乘加：得到目标沿虚拟视点某方向的分量。 `out.y` 使用减号，是把虚拟视点上方向转换到屏幕向下增大的 Y 坐标。

人物方框的来源不能与骨骼包围盒混同：普通角色分支还有一段内联的近似人物框计算，见 `0x31A2A0～0x31A448` 。它先取得虚拟视点坐标 `cx/cy/depth` ，再用固定的 100、300 两个垂直增量构造框。

```python
float denominator = tan(camera.fovDegrees * 3.1416f/360.0f)
                  * max(depth, 1.0f);
float hx = screenWidth*0.5f, hy=screenHeight*0.5f;
float centerX = hx + hx*cx/denominator;
float y100 = hy - hx*(cy+100.0f)/denominator;
float y300 = hy - hx*(cy+300.0f)/denominator;

float height = y100-y300;
float width  = height*0.5f;
Rect box = {centerX-height*0.25f, y100, width, height};
```

这里的 `cx/cy` 分别指上面虚拟视点右／上方向的分量，保持了原计算关系。框高正比于投影后 200 世界单位的跨度，框宽是框高一半。

八宝洲使用Blend2D 先把本帧画成同一张图像；FinishFrame 确保图形工作提交/同步完成；然后 CPU、GLES 3 或 Vulkan 后端各自把这张已栅格化的图像送到窗口或交换链。CPU 是锁窗口逐行复制并交换 R/B；GLES 是上传整张纹理画全屏三角形；Vulkan 是写入映射上传缓冲区、复制到交换链图像、屏障转换布局后提交呈现。三者是呈现后端，不是三套重新解释游戏对象的算法。

最后八宝洲根据开关和样式设置，决定给每个目标画不画方框、骨骼线、血条和文字，并用对应颜色、尺寸和位置把这些东西真正画到屏幕上。

## 自瞄

因为篇幅和时间问题，下面描述出主要的原理，待以后补充：

自瞄实现是不停读游戏里的角色和骨骼数据，选出要打的目标部位，算出目标偏离屏幕中心多少，再通过模拟触摸或陀螺仪输入去转动视角，把准星往目标上带。

## 解密

八宝洲的“解密”功能就是——另起一个工作进程去抓 UDP 包，按会话信息和密钥材料做 XTEA-CBC 解密、去封装/解压，成功后只更新计数、长度和摘要，然后清零释放；但是解码结果没有送进人物解析且动态密钥实现不完全，是个残次品。
