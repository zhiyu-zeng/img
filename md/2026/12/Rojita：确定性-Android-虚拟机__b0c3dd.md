---
title: Rojita：确定性 Android 虚拟机
source: https://tsingshui.art/work/rojita/
source_host: tsingshui.art
clip_date: 2026-12-15T19:07:23+08:00
trace_id: eb4c93ed-86b4-4366-9b0a-37786c9f8eed
content_hash: 322a8fa0593b34b734eeb735f75ed1112b8905985936a5d66066470203cdbde0
status: synced
tags: []
series: null
feed_source: 清水·Android/内核逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43775244-d011-8135-bf96-c292ea690bc3
ioc: null
---

## 一、和 Frida 差在哪：为什么要做 DEX 模拟

拿一个 Android 逆向或者协议分析的需求交给 AI Agent，配一台真机外加 Frida，跑上十几轮之后经常会出现一个很有意思的现象： **Agent 会习惯性地一直写动态 Frida Probe，用不断追加 hook 日志的方式逃避真正面对问题。**

原因也很直接。在真机上写一条 `Interceptor.attach` 或者 `Java.use` 实在太便宜了：只要挂上去，App 跑起来必定能打出参数、返回值和调用栈，Agent 马上会觉得自己在稳步推进。看到外层函数入参不对，它懒得把上下文依赖和状态变换真正捋直，而是顺手再往下插三个 Probe。结果真机上系统时钟在走、token 在刷新、异步线程互相插队，日志很快就飘了，于是 Agent 更有理由继续写下一版动态 Probe，永远停在活进程外面打转，始终没有把核心逻辑从真机里真正剥出来独立跑通。

做离线 DEX 模拟执行，相当于把这条逃避路径直接封掉。目标函数放进一个脱离手机环境的确定性虚拟机里以后，藏在真机内存里的前置条件就全藏不住了：

| 对比维度 | 真机 + Frida Hook | Rojita 离线 DEX 模拟 |
| --- | --- | --- |
| 运行方式 | 寄生在活进程外侧拦截、偷看、改参数 | 把 DEX 和 `.so` 单独放进离线沙箱从入口主动跑完 |
| 隐含依赖 | 顺手用着真机现成状态，缺失依赖被盖在黑盒里 | 缺任何静态字段、属性、文件、Binder 或 `.so` 立刻暴露，并用 `SuspectRead` 记在账上 |
| 结果可信度 | 只能证明手机刚才那一瞬间吐过一次这个结果 | 必须把最小输入凑齐，脱离手机随时能算出一样的结果 |
| 对 Agent 的约束 | 写 Probe 成本极低，极易陷入多打日志的原地循环 | 跑不通就是跑不通，逼着 Agent 把每项依赖和状态转换补齐 |

和市面上另外两类方案相比，Unidbg 更偏单独跑 `.so` ，Java 和 C 来回交互时还是要手写大量 Java 假类；QEMU / Cuttlefish 则是整机镜像，既没有方法级切入点，也很难毫秒级回退重跑。Rojita 干的事很明确：用 Rust 在单个进程里实现一台确定性的 Dalvik 虚拟机，把同仓的 ARM64 仿真器 `crates/runidbg` 和时间旅行调试器（TTD）接在同一份状态与时间线上，全部用嵌入式 JS 驱动。

* * *

## 二、怎么用，目前跑到什么效果

日常使用入口集中在四个 CLI 命令： `rojita run <script.js>` 、 `rojita eval <code>` 、 `rojita mcp` （给 Agent 连的 MCP 服务），以及从真机采集环境档案的 `rojita pull-profile` 。

装载上支持 DEX `035` 到 `041` 、单 APK、Split-APK 目录/数组、`.apks` / `.xapk` 归档，以及挂接 `aosp-core` 、 `aosp-boot-full` 或纯 Java 的 `framework-headless.jar` ；碰到被壳改过头校验的 DEX，内置 `src/dex/repair.rs` 可以先做修复。静态检索（ `vm.dex.findClasses` 、 `searchStrings` 、 `findNativeMethods` 、 `xrefs` ）和运行期通过 `InMemoryDexClassLoader` 捕获新加载 DEX（ `vm.dexCaptures()` ）全在同一个会话里。

拿真实现场举例，在离线环境里挂载小红书安装包 `xhs.apk` （9.55.0， `com.xingin.xhs` ，23 个 Provider、104 项权限），不改包、不写网络层桩类，直接调用安装包里原生的 `OkHttp` （ `okhttp/3.14.9.58` ）发 HTTPS 请求：

```javascript
const vm = Rojita.create({ apk: "/Users/tsingshui/rojita/xhs.apk", coreDexDir: "aosp-core" });
vm.net.intercept("https://api.xhs.test/*", {
  status: 200,
  headers: { "Content-Type": "application/json" },
  body: '{"ok":true,"source":"virtualnet"}'
});

const Protocol = vm.use("okhttp3.Protocol");
const list = vm.use("java.util.Collections").singletonList(Protocol.HTTP_1_1);
const client = vm.use("okhttp3.OkHttpClient$Builder").$new().protocols(list).build();
const req = vm.use("okhttp3.Request$Builder").$new()
  .url("https://api.xhs.test/v1/feed?tab=home")
  .header("X-Probe", "rojita-tls")
  .build();

const snap = vm.snapshot();
const resp = client.newCall(req).execute();
console.log(resp.code(), resp.protocol().toString(), resp.body().string());
// 输出: 200 http/1.1 {"ok":true,"source":"virtualnet"} (42,842 DEX steps)

vm.restore(snap);
// 恢复快照后 vm.net.history() 同步退回 []
```

`execute()` 跑完后， `vm.net.history()` 里记录到了完整的明文请求头（ `X-Probe: rojita-tls` 、 `User-Agent: okhttp/3.14.9.58` 、 `Accept-Encoding: gzip` ）。如果故意不指定 `Protocol.HTTP_1_1` ，它还会跟沙箱内 TLS 正常协商出 ALPN `h2` ，走通 `RealConnection.establishProtocol -> startHttp2` 并停在客户端自带混淆线程池类的初始化依赖处——完整走到了原始字节码的真实路径里。

除了 `xhs.apk` ，当前主线 `5764a94` （Apple Silicon Release + `emulator-5554` ）在全量门禁和 E2E 回归上的整体效果如下：

| 测试目标 | 实测结果 |
| --- | --- |
| 全量门禁与 E2E (`scripts/run_e2e.sh`) | 65 / 65 通过（ `gates` 8 项、 `offline` 31 项、 `full-boot` 24 项、 `device` 2 项； `runidbg-zygisk` 14 项通过；706 源文件词法检查 0 违规；Linux ARM64 musl `kvm` 交叉编译通过） |
| `xhs.apk` 9.55.0 (`com.xingin.xhs`) | 离线执行内置 `OkHttp` (`okhttp/3.14.9.58`) HTTPS GET 在 42,842 DEX 步内返回 `200 http/1.1` 并记录完整请求头；10 次 `vm.restore()` 均值 0.1 ms |
| `newpipe.apk` 0.29.3 (`org.schabi.newpipe`) | 离线跑通 `MediaCCC` 与 `PeerTube` 提取链路（含内置 Rhino JS 引擎），两次重复执行固定停在 540,944 DEX 步 |
| 原生分析 (`CryptoProbe`) | Unicorn 与 Apple Hypervisor 执行对齐；扫描 22,011 条 ARX 指令及 AES S-Box； `nativeDecompile` 输出 `verified=true` （ `151 -> 151` 节点） |
| 按需无头 UI (`e2e/ui`) | 布局 + 点击输入 + 推进 3 帧（16,666,667 ns）+ 发包全程 `drawPasses === 0` ；按需渲染出字节一致 PNG 与 `fork(0)` RGBA SHA-256 对比 |
| 设备协同 (`emulator-5554`, SDK 37) | `pull-profile` 0.66 秒抓完 261 个包； `app_process` 录制 6 次 RPC 与 44 条事件后离线重放；应用内抓取后离线复现反事实定位 (`observed=48 -> expected=42`) |

* * *

## 三、为什么只用 JS，以及怎么兼容 Code Mode

很多模拟器和调试器到最后都容易变得很臃肿：一边维护一套 YAML/TOML 配置文件来声明类路径、Hook 点和系统属性，另一边再维护一批 CLI 子命令或者交互式提示符，写着写着人自己都记不住参数名。

Rojita 反过来把交互砍到只剩下嵌入式 JavaScript（ `rquickjs` ）。选 JS 的原因很实际：动态分析本来就是写一段短代码、构造几个参数、注册几个回调、跑完过滤结果的活。拿 JS 直接编排比配任何声明式格式都顺手；同时为了避免 Dalvik 64 位 `long` 或自增 `ObjectId` 在 JS `number` 超过 `2^53` 时丢精度，涉及 64 位值的读写统一给了 `BigInt` 接口。至于此前曾经试水过的交互式终端 CLI 模式，后来也直接删掉了——脚本和 REPL 本质上不该维护两套习惯。

更重要的是，这个选择天然契合大模型的 **Code Mode**。Rojita 的 MCP Server（整个实现 `src/script/mcp.rs` 一共只有 315 行）对外没有暴露四五十个细碎工具，只注册了两个工具：

```rust
fn tools() -> Value {
    json!({"tools":[
        {"name":"search_api","description":"Search the JavaScript API reference by topic and keyword..."},
        {"name":"execute","description":"Evaluate JavaScript in the persistent session. S and $last survive between calls."}
    ]})
}
```

拆成几十个 MCP Tool 的常见后果，是模型每轮先在长长的 Schema 里挑花眼，然后跨工具传递 `ObjectId` 、二进制缓冲或轨迹切片极其别扭。只留 `search_api` 和 `execute` 以后， `search_api` 负责按主题（ `vm` 、 `dex` 、 `net` 、 `binder` 、 `ttd` 、 `unifiedSlice` 、 `experiment` 、 `explore` 、 `ui` 等）检索直接编译进二进制的 `rojita.d.ts` 接口说明书；所有真正动作全部落进 `execute` 背后同一个持久不关机的 `rquickjs` 会话里（单行允许最大 16 MiB，带超时和步数中断保护）。

在连续几轮调用之间，建好的虚拟机实例、快照句柄和轨迹对象存在共享状态袋 `S` 上，最近一次返回则缓存在 `$last` 里，输出太长被截断时下一轮不用重跑，直接对 `$last` 切片过滤即可。结果就是人类在命令行拿 `rojita run` 写的脚本，和 AI 在 MCP 里跑的代码，用的完全是同一套 API。

* * *

## 四、性能怎么样

先看在当前主线 `5764a94` 上（Apple Silicon 宿主机 Release 编译）跑基准测试得到的一组实测数字：

| 基准场景 | 实测耗时 / 吞吐 |
| --- | --- |
| Core 模式冷启动 / 热启动 | 冷启动 5.811 ms / 热启动 2.227 ms |
| Full-boot 模式冷启动 / 热启动 | 冷启动 18.418 ms / 热启动 2.028 ms |
| 整数紧循环 `tightLoop` （520 万步） | 9,454 万 ~ 1.15 亿 DEX steps/s |
| 持续新建对象 `objectChurn` （210 万步） | 2,210 万 ~ 2,258 万 DEX steps/s（全量 GC 一次回收 318,001 对象、保留 23 对象） |
| 小红书 `xhs.apk` 连续 `vm.restore(snap)` | 10 次平均每次 0.1 ms |

纯解释器没有做 JIT 却能跑到每秒上亿步、毫秒级启动和零点几毫秒回滚，主要靠三个地方省出来的开销：

1.  启动挂载的是懒解析索引，不去把几万个用不到的 DEX 类和字符串一次性全展开。
2.  字节码按方法首次调用时才拆成紧凑的扁平数组 `Arc<CachedMethod>` ，同时在解释器里用 `CachedMethodRef` 、 `CachedFieldEntry` 和 `dispatch_cache` 把类继承链查表、参数标签解析与字段槽位提前缓存好，跑循环的时候没有多余分配和锁竞争。
3.  快照采用 64 对象一页的写时复制结构，只克隆 `Arc` 页表。

到了 ARM64 `.so` 侧， `crates/runidbg` 支持运行时切换双后端：需要逐条记录汇编轨迹、算内存掩码或者停在半路 `forkNative` 时用 `unicorn` ；如果不需要逐指令 trace、单纯想快速跑过大段原生计算，macOS Apple Silicon 下可以直接 `vm.native.setBackend('hypervisor')` 切进 `Hypervisor.framework` 跑硬件虚拟化（Linux 侧对应实现了 `KVM` 后端，已通过交叉编译检查）。

性能边界也很清楚：几百万步以内的 APK 方法调用、加解密协议链路和序列化基本都在几十毫秒内跑完；真要碰到纯 Java 层做几亿次死循环算力运算的情况，软件解释器还是干不过真机 ART 的 JIT。

* * *

## 五、整体架构设计

上面这些使用方式和性能数字背后，整套系统的内部拼装关系大概长这样：

```rust
flowchart LR
  JS["JS / 2-Tool MCP (rquickjs)"] --> VM["Dalvik VM"]
  JS --> SO["runidbg (ARM64 .so)"]
  VM --> SHARED["共享底座: 虚拟时钟 / EnvProfile / VFS / VirtualNet / VirtualBinder / android_sys / UiState"]
  SO --> SHARED
  VM -->|"DEX 事件"| TTD["TTD Engine (Checkpoints + Delta Log)"]
  SO -->|"JNI / 内存 / 寄存器事件"| TTD
  VM -->|"未命中本地 HLE"| EXT["ExternalBridge: JS Stub -> HLE -> .jtape"]
  EXT -->|"设备在线且未命中"| ADB["app_process (ADB RPC)"]
  ADB -->|"录制回写"| EXT
```

### 解释器控制流：显式 Work 栈与单线程协作调度

普通解释器遇到「Java 调 Rust HLE，HLE 又回头调 Java」的情况（例如 `Binder.transact` 转进 `onTransact` 、 `Parcel.writeParcelable` 、或者 `SQLiteOpenHelper.onCreate` ），最直觉的写法是在 Rust 函数里直接递归再进一遍解释循环。但这么写一旦在回调中途要暂停、打快照或者切走线程，宿主机栈帧上的 Rust 局部变量完全没法保存。

Rojita 在 `src/vm/interp.rs` 里不允许 HLE 直接递归进解释器，而是把 Java 栈帧（ `Frame` ）与待恢复的 Rust 回调点全部摊平进虚拟机自己的显式一维 `Work` 栈里。HLE 需要调用 Java 时只往栈顶压入新 `Frame` 和一个状态枚举 `LibraryContinuation` ：

```rust
#[derive(Clone)]
pub(super) enum LibraryContinuation {
    Forward,
    ParcelWrite,
    BinderTransact(usize),
    MacKey,
    CipherKey { encrypt: bool },
    OpenDatabase { db: Value, version: i32 },
    Box(String),
}
```

回调帧执行完毕或抛出异常回到这一层，解释循环就接着按 `LibraryContinuation` 往下推。整个运行控制流随时都是一个纯内存数据结构，可以直接复制进快照。

多线程也做了同样确定性取舍。 `src/vm/interp/scheduler.rs` 让所有 `Thread` 、 `Executor` 、 `Future` 和 `Handler` 共用一块单调递增的纳秒虚拟时钟 `elapsed_ns()` ，遇到阻塞和延迟投递就打包存成 `ParkedTask` 主动让出执行权。更巧的是调度器顺带把每一次多选一记录成 `Decision { step, alternatives, choice }` 并开放了 `set_schedule(choices)` ——这样后续做反事实对比时，连异步任务切换顺序也能像普通参数一样重放控制（ `e2e/counterfactual` 里测过 `schedule verified [1]` ）。

### Java 与.so 共用同一份世界，先避开 AOSP 混跑坑

写标准库支持时早期踩过一个典型的坑：曾经尝试在挂着真 `aosp-core` DEX 的同时，让 Rust HLE 偷偷接管一部分常用基础类。结果跑到 `StringBuilder` 或 `Enum` 时，真实 AOSP 字节码会按自己的字段布局去读写内部状态（比如枚举的 `ordinal` 、 `name` 或内部数组），而 Rust HLE 在私有映射表里存了一套替代状态，真字节码读过来当场对不上号。

清理这类双轨冲突后，架构把边界划死：只要挂载了 `aosp-core` / `aosp-boot-full` ，标准容器、三方库（ `OkHttp` 、 `Rhino` 等）全跑真实 DEX，Rust HLE 只留给底层原语和系统边界，同时支持按类名跳过无关 `<clinit>` 。

向下这一层， `crates/runidbg` 和 Dalvik VM 彻底共用同一套状态：

1.  同源画像与系统外设： `EnvProfile` 与 `VFS` 共同生成 `/proc/self/{cmdline,exe,status,cpuinfo,maps}` 以及原生进程 `environ` 块（恒定 `TracerPid:\t0` ，无注入 traces）；传感器、 `MotionEvent` 、 `MediaDrm` 、 `AssetManager` 和离屏 `EGL/GLES` 全部统一收在 `crates/runidbg/src/android_sys/` 里同时给 Java 和 NDK 跳板调用。
2.  默认断网的内存 `VirtualNet` 与双哈希 CA 目录：Java 侧 `Socket` / `SSLEngine` / Conscrypt 与原生 `socket` 全走同一套 `rustls` 状态机，UDP 443 确定性回 `ECONNREFUSED` 逼退 QUIC 回落到 TCP HTTPS；需要连真实服务器时再通过 `vm.net.allowLive` 按域名放通并 `exportRoutes()` 。为了让原版 `OkHttp` 和 BoringSSL 不改包就信任虚拟机自签 P-384 根证书， `src/vm/hle_std/net/tls/certificates.rs` 同时计算 OpenSSL/BoringSSL 新旧两版目录哈希，把根证书挂到虚拟 `/system/etc/security/cacerts/<hash>.0` ：

```rust
pub(crate) fn x509_subject_hash_old(cert_der: &[u8]) -> Option<String> {
    let (_, cert) = x509_parser::parse_x509_certificate(cert_der).ok()?;
    let digest = md5::Md5::digest(cert.subject().as_raw());
    let val = u32::from_le_bytes([digest[0], digest[1], digest[2], digest[3]]);
    Some(format!("{val:08x}"))
}

fn vm_ca_cacerts_paths(cert_der: &[u8]) -> (&'static str, &'static str) {
    static CA_PATHS: std::sync::OnceLock<(&'static str, &'static str)> = std::sync::OnceLock::new();
    *CA_PATHS.get_or_init(|| {
        let old_h = x509_subject_hash_old(cert_der).expect("generated root has an X.509 subject");
        let new_h = x509_subject_hash(cert_der).expect("generated root has a canonical X.509 subject");
        let old_path: &'static str =
            Box::leak(format!("/system/etc/security/cacerts/{old_h}.0").into_boxed_str());
        let new_path: &'static str =
            Box::leak(format!("/system/etc/security/cacerts/{new_h}.0").into_boxed_str());
        (old_path, new_path)
    })
}
```

3.  动态 `$Stub` 反射的 `VirtualBinder` 与五级 `.jtape` 退路： `src/vm/hle_std/binder/aidl.rs` 首次碰到某个接口描述符时直接去当前类路径里的 `L...$Stub;` 反射所有 `TRANSACTION_*` 静态字段按 `link_epoch()` 缓存，Java 侧服务查询和原生 `/dev/binder` `ioctl` 共用同一张 `VirtualBinder` 路由表，私有接口用 `vm.binder.intercept` 拦截即可。再遇到本地实在没补的冷门 Framework 调用， `ExternalBridge` 会依次走过 JS Stub → Builtin HLE → `.jtape` 顺序回放 → 真机 `app_process` 四原语 RPC（同时写回 `.jtape` 实现后续拔线永久回放）→ 可选 Deep Stub 五级链路。

### 顺带控好 17 万行代码的可维护性

因为把 Java VM、ARM64 仿真和 TTD 全塞在同一套工程里，仓库很容易膨胀成动不动的巨石文件。目前主线 `5764a94` 坚持了较硬的仓内纪律：源码里不留注释和孤立单测，所有验收直接跑 `scripts/run_e2e.sh` 真实端到端回归，全仓靠一份 119 行的导览图 [`docs/MAP.md`](https://github.com/TsingShui/rojita/blob/main/docs/MAP.md) 索引入口。刚做完的一轮拆分把原本 `src/` 与 `crates/runidbg/src/` 中超过 1,000 行的 52 个巨型文件（最高曾达 4,386 行）全部拆解成细粒度子模块，1,000 行以上的文件数归零（ `src/` 230 文件共 89,054 行， `crates/runidbg/src/` 237 文件共 83,602 行）， `src/` 内的 `.unwrap()` 也从 277 个压缩到 146 个。

* * *

## 六、几个亮眼的技术设计

### 1\. 64 对象 CoW 分页堆、原生检查点缓存和 GC 守卫

`src/vm/heap.rs` 里对象完全脱离宿主机内存地址，按自增 `ObjectId(u64)` 寻址。常规对象池和绑定在库对象上的附属状态 `LibraryPages` 全按 `PAGE = 64` 切成 `Arc` 页表：

```rust
const PAGE: usize = 64;

#[derive(Clone, Default, Debug)]
pub(super) struct LibraryPages(Vec<Arc<VmMap<ObjectId, LibraryState>>>);

impl LibraryPages {
    fn writable(&mut self, id: ObjectId) -> &mut VmMap<ObjectId, LibraryState> {
        let n = Self::page(id);
        if self.0.len() <= n {
            self.0.resize(n + 1, Arc::default());
        }
        Arc::make_mut(&mut self.0[n])
    }
    pub fn changed<'a>(&'a self, other: &'a Self) -> impl Iterator<Item = &'a ObjectId> {
        self.0
            .iter()
            .enumerate()
            .filter(move |(i, p)| !other.0.get(*i).is_some_and(|q| Arc::ptr_eq(p, q)))
            .flat_map(|(_, p)| p.keys())
    }
}
```

打快照只增加引用计数，写入只拷贝单页 64 个对象，比对状态差异用 `Arc::ptr_eq` 以 O(1) 跳过整页未改数据；如果原生侧没有脏写， `src/vm/snapshot.rs` 还会用 `Weak::upgrade` 直接复用上一次捕获的纯内存 `runidbg` Tape 检查点。

为了防止 GC 在快照或回放期间回收对象破坏历史引用， `src/vm/gc.rs` 加了 5 条显式守卫：当 TTD 正在录制、存在活跃快照、存在 TTD 检查点、正在 JNI 原生调用内部或者停在断点处时，GC 直接跳过回收并返回原因（ `e2e/perf` 实测只要调用 `dropSnapshot` 或 `ttd.stop` ，下一轮立刻回收刚才留下的几千个死对象）。

另外，按需无头 UI 的 `UiState` （ `Activity` 、视图树、布局与每帧 `16_666_667` ns 的 `Choreographer` 回调）也是直接存在 `LibraryPages` 里的。平时跑点击交互与联网测试 `drawPasses === 0` ，零光栅化开销；需要对比渲染结果时才输出确定性 PNG/SVG，甚至可以在第 0 步 `fork` 对比两次交互的屏幕 RGBA SHA-256。

### 2\. 跨线程 mpsc 交接实现的 forkNative（停在.so 汇编中途）

TTD 默认每隔 16,384 条 DEX 指令存一个可执行检查点。如果只是在 Java 步边界 `trace.fork(step)` ，还原检查点重跑到目标步数就停住了；但如果想调用 `trace.forkNative(call, anchor)` 停在一次 JNI 调用正中间、某一条 ARM64 汇编之前去改 `x0` 寄存器或写回缓冲区，这时候原生引擎正处在活跃回调栈里，不能直接拆出来。

```rust
flowchart LR
  C0["最近 CheckPoint (VmSnapshot + Work)"] --> W["Branch 专用 Worker 线程"]
  W -->|"重放到 DEX Step 或 ARM64 指令锚点"| HIT["触发 Breakpoint"]
  HIT -->|"mpsc::SyncSender 发送 Box DexVm"| JS["脚本侧修改字段 / 寄存器 / 原生内存"]
  JS -->|"branch.resume() 传回 Box DexVm"| W
  W -->|"继续从中断点向后执行"| DONE["返回新结果与 Edited TTD"]
```

`src/vm/interp/replay.rs` 里的 `Branch` 拉起了一条专用 worker 线程去重放，命中 `Breakpoint` 后就地停住，通过一对 `mpsc` 同步通道把 `Box<DexVm>` 所有权暂时送给脚本修改现场；等脚本调用 `branch.resume()` ，再把 `Box<DexVm>` 传回通道唤醒还捏着完整原生调用栈的 worker 接着跑完。在 `e2e/fusion` 回归中，同一个原返回值 `42` 的 JNI 调用在单次原生执行期内被先后分叉改出 `57` 和 `75` ；同一套轨迹带上 `{ portable: true }` 写盘为 `.jttd` v2 ZIP 后离线重开依然可以再次分叉。

### 3\. 反事实实验（vm.experiment）与单文件最小复现导出

拿到一好一坏两份现场却不知道十几个字段、配置和文件读取里究竟哪个是元凶时， `vm.experiment({ entry, reference }).explain()` 会先对比两者的读取集合缩小候选范围；如果遇到短路分支导致好现场读到的字段在坏现场根本没机会走到，找不到目标时会自动退回全量差异集并配合结果缓存分批回放。

```rust
flowchart LR
  IN["Observed + Reference (Snapshot / Recording)"] --> CAND["对比两条迹线读取集合筛选候选差异"]
  CAND --> FALLBACK{"候选子集命中目标?"}
  FALLBACK -->|"未命中如遇短路分支"| FULL["扩展至全量差异集合"]
  FALLBACK -->|"命中"| VERIFY["CoW 快照分组回放 + 已测子集缓存"]
  FULL --> VERIFY
  VERIFY --> CHECK["验证: repaired / without / reversed / restored"]
  CHECK --> MIN["D8 裁剪无关类与冗余步骤导出最小复现脚本"]
```

下面是从 `e2e/counterfactual` 订单样例实际跑出来的格式报告原文（2 个候选、4 次尝试、2 次缓存命中，确认单改 `currency` 或单改 `region` 都不行，只有一起改才通过，最后还能调 `report.reproducer.minimize({ code: true }).save(...)` 让 D8 把用不着的类一起裁干净导出单文件复现脚本）：

```text
Counterfactual experiment    verified
Observed    "REJECTED"
Reference   "ACCEPTED"

Verified changes
  1. field LOrder; #1 currency    "USD" -> "CNY"
     Without change 1    "REJECTED"
  2. preference #3 region    "US" -> "CN"
     Without change 2    "REJECTED"

Together    "ACCEPTED"
Reversed    "REJECTED"
Restored    "REJECTED"
...
2 candidates, 4 search trials, 2 cached results
```

### 4\. 跨 Java ↔ ARM64 切片、bv_ir 自校验伪 C 与 Z3 符号探索

如果面对的不是报错而是算出来的数字/签名看不懂， `trace.explainFlow()` 把 `src/ttd/mod.rs` 的 17 类时间轴事件连成一张统一数据流图，顺着 Java 字段/数组、JNI 缓冲区标注、NDK 资产读取以及 `runidbg` 汇编迹一直反追到最初的 `inputs` 和缺失环境记录 `SuspectRead` （配合 `vm.heal` 自动做多轮收敛修补）。

命中因果路径的原生函数会进一步触发密码常量扫描与 `nativeDecompile` 。因为基于真实运行轨迹，死分支、间接跳转目标和只读段查找表基址全部已知， `crates/runidbg/src/tracer/decompile/bv_ir.rs` 将 ARM64 汇编抬升成位向量 SSA 图 `BvNode` （支持 `Rbit` / `Clz` / `Extract` / `TableLoad` 与 ARMv8 AES 指令），跑完代数化简、已知比特传播与常量表回填吐出伪 C 之后，还会直接拿跑轨迹时的真实入参重新求值比对寄存器结果，严丝合缝才会标记 `verified = true` （ `e2e/native_analysis` 的 `CryptoProbe` 在扫描 22,011 条 ARX 指令后对 `tea_mix` 输出 `decomp verified=true, nodes=151->151` ）。如果连参考样本都没有，还能直接调 `vm.explore()` 把跨 DEX 和 ARM64 条件的约束交给 Z3 反求能翻过未走分支的输入，并用 `vm.minimizeInput()` 把触发载荷从 128 字节经过 45 轮收缩成 6 字节 `SLICE!`。

* * *

## 七、Agent 实际怎么用 Rojita

回到开头那个核心问题：给 Agent 配上 Rojita 之后，它和拿 Frida 在真机上瞎插 Probe 有什么实质区别？

在典型的工作流里，一个 Agent 连接 `rojita mcp` 后不会一上来盲目瞎猜，整个闭环非常短：

1.  先调 `search_api` 查清对应模块的精确方法签名（比如查 `binder` 、 `net` 、 `unifiedSlice` 、 `explore` ），不靠训练记忆幻觉调用。
2.  在持久会话 `S` 的 `execute` 里把 APK 挂进来，顺手用 `vm.dex` 找目标类和交叉引用，直接开着 `vm.ttd.start()` 跑目标方法。真缺什么环境， `SuspectRead` 和异常栈当场把缺失的属性、文件、Binder 服务或者未初始化静态字段指在明面上，想拿废话日志敷衍都敷衍不过去。
3.  要把缺口收口时，能用 `vm.binder.intercept` / `vm.net.intercept` 给个静态规则的就一行规则解决，确实需要真实 Framework 响应的才临时连一次 `emulator` / 真机录进 `.jtape` ，从此完全离线。
4.  跑出一段结果 `S.trace` 之后，大数据先留在会话状态和 `$last` 里分段过滤，真正要查数据来源就调 `explainFlow()` 和 `nativeDecompile` ，想对比差异就 `vm.snapshot()` / `vm.experiment()` ，卡在分支判断里就直接上 `vm.explore()` ，最终吐出一份不依赖真机、任何人跑 `rojita run` 都能一字不差重现的 JS 脚本。

在 `execute` 会话里几轮接力查问题大概就是下面这样，所有状态跨对话一直活着：

```javascript
S.vm = Rojita.create({ apk: "app.apk", coreDexDir: "aosp-core" });
S.snap = S.vm.snapshot();

S.vm.ttd.start();
const out = S.vm.call("com.example.Auth", "sign", [S.vm.newContext(), "payload"]);
S.trace = S.vm.ttd.stop();
S.flow = S.trace.explainFlow({ limit: 256, cryptoScan: true, decompile: true });
({ out, inputs: S.flow.inputs, suspects: S.flow.suspects, native: S.flow.nativeTransforms });
```

```javascript
// 如果上一轮输出被截断，下一轮直接读 $last 或接着从 S.trace 分叉/自愈，完全不重跑前面步骤
const patch = S.vm.heal(() => S.vm.call("com.example.Auth", "sign", [S.vm.newContext(), "payload"]));
const cCode = $last.native?.[0]?.pseudoCode;
({ patch, cCode });
```

最后也顺带提一下现在明确还做不到的边界：它不是完整桌面或游戏模拟器，按需无头 UI 只用来看布局和测点击链路；单时间轴合作式调度换来了每次重放一字不差，代价是捉不到真机多核弱内存序的硬件竞态；内置 `AndroidKeyStore` 与 Key Attestation 证书链只是软件层的确定性仿真，不能充当芯片级硬件证明；极重型的纯 Java 数值死循环算力慢于 ART JIT，冷门的硬件编解码、完整 WebView 或深度定制厂商服务依然需要靠拦截规则或 `.jtape` 录制来配合跨过去。
