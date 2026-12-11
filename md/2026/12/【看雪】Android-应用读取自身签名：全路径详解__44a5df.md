---
title: 【看雪】Android 应用读取自身签名：全路径详解
source: https://bbs.kanxue.com/thread-293859.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-11T17:36:16+08:00
trace_id: ce6f0311-8fe2-437d-a89c-56bdf2abd7d5
content_hash: ce4dec9ed239f344c860937e3ee09324410cd2797081efb3ea90aa939d483094
status: synced
tags:
  - 看雪
  - Android逆向
  - 设备指纹
series: null
feed_source: 看雪·Android安全
ai_summary: Android 应用读取自身签名只来自三个独立数据源——PMS 内存、APK 文件、TEE 证明证书链；其余所有 API 都是对这三者的封装；而检测 system_server 层伪造，必须借助不经过 PMS 的 APK 读取路径。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-8115-aa74-e8f6dd6284aa
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Android 应用读取自身签名只来自三个独立数据源——PMS 内存、APK 文件、TEE 证明证书链；其余所有 API 都是对这三者的封装；而检测 system_server 层伪造，必须借助不经过 PMS 的 APK 读取路径。
> 
> - **三层数据源：** S1 是 system_server 内存里的 `SigningDetails`，由 `/data/system/packages.xml` 持久化；S2 是磁盘上的 APK 文件，包含 v1 META-INF 与 v2/v3 Signing Block；S3 是 KeyMint 签发、内含 `AttestationApplicationId` 的证书链。S3 的包名与签名摘要也是 keystore2 向 PMS 查询得到，源头仍是 S1。
> 
> - **应用进程最底层仅两类系统调用：** 一是 `ioctl(BINDER_WRITE_READ)`，用于向 PMS 或 keystore2 要数据；二是 `openat/read/pread64/mmap`，用于读 APK。Java API、手动 transact、libbinder、裸 ioctl 最终都落到同一个 svc。
> 
> - **同源局限：** 路线 A（Java API）与路线 B（手动 transact）读取同一份 system_server 内存，只能发现应用进程内的 Java 层或 libbinder 层 hook，无法发现 system_server 被注入并修改返回值的情况；只有路线 C（自解析 APK 并做完整验签）能发现 PMS 层被 spoof。
> 
> - **只取证书不可信：** 必须先做 v2/v3 完整校验——对 ZIP 的三个区域分块计算摘要并与 `signed_data.digests` 比对，用 signer 公钥验签，再与自己期望的证书 SHA-256 比对；否则“换内容、保留证书”的 APK 会骗过只取不解验的读取。
> 
> - **推荐架构：** 客户端分别采集 P1（PMS 路径）、P2（APK 路径）和 P3（attestation 证书链）的原始数据并上传，不在本地做 `if(a==b)` 判断（该分支最易被 patch）；由服务端验链并交叉比对这三者，不一致的组合还能反推被攻击的层次。

> 范围：应用进程读取 **自己 App 签名** 的所有路径，从 Java API 一直到 svc / ioctl / 内存。  
> 基准：AOSP Android 12 ~ 14。类名、事务码、字段顺序随版本变化，文中凡是"版本相关"之处都会标注。  
> 代码为示例骨架，用于加固与自检场景，落地前请对目标版本核对。

* * *

## 0\. 总览：只有三个独立数据源

不管上层 API 看起来有多少种，签名数据的 **源头** 只有三类：

| #   | 数据源 | 所在位置 | 谁在读 |
| --- | --- | --- | --- |
| S1  | **PMS 内存** （ `PackageSetting` / `AndroidPackage` 的 `SigningDetails` ） | system_server 进程内存，由 `/data/system/packages.xml` 持久化 | Java API、手动 transact、裸 ioctl、堆缓存、binder mmap 区 |
| S2  | **APK 文件** （META-INF v1 + APK Signing Block v2/v3/v3.1） | 磁盘 `/data/app/~~xxx/pkg-xxx/base.apk` | `openat/read/mmap` 、 `getPackageArchiveInfo` 、已有映射 |
| S3  | **TEE/StrongBox 签发的证书链** （内含 `AttestationApplicationId` ） | KeyMint（硬件），由 keystore2 转发 | Keystore Attestation（须服务端验证） |

> 注意：S3 里的"包名+签名摘要"也是 keystore2 向 system_server 查 PMS 得来的， **数据源头仍是 S1**，区别是它经过硬件签名封装，应用进程无法篡改。

### 读取手段 × 数据源 对照

```python
                        S1 PMS内存      S2 APK文件      S3 Attestation
Java API                    ✔
手动 transact(Java)         ✔
手动 transact(native)       ✔
裸 ioctl(/dev/binder)       ✔                               ✔(对keystore2)
Java 堆缓存/Binder mmap     ✔
openat/read/pread64                         ✔
mmap 后读内存                               ✔
已有 base.apk 映射                          ✔(通常不完整)
getPackageArchiveInfo                       ✔(进程内解析)
fs-verity 度量                              ✔(只是摘要，不是证书)
```

### 应用进程能用的"最底层"只有两类 svc

1.  `ioctl(fd, BINDER_WRITE_READ, ...)` —— 向 system_server / keystore2 要数据
2.  `openat / read / pread64 / mmap` —— 读 APK

其余都是这两类的包装，或"读别人已经读进来的内存"。

* * *

## 1\. 数据源头：PMS 如何得到签名（理解一切的基础）

```python
APK 文件 (S2)
 └─ ApkSignatureVerifier.verify()                  frameworks/base/core/java/android/util/apk/
     ├─ ApkSignatureSchemeV3Verifier               读 Signing Block, ID 0xf05368c0 (v3) / 0x1b93ad61 (v3.1)
     ├─ ApkSignatureSchemeV2Verifier               读 Signing Block, ID 0x7109871a
     ├─ ApkSignatureSchemeV4Verifier               读 .apk.idsig（增量安装）
     └─ verifyV1Signature() → StrictJarFile/StrictJarVerifier   读 META-INF/*.RSA|DSA|EC
 └─ ParsingPackageUtils.getSigningDetails()        (Android 10 及以前: PackageParser.collectCertificates)
 └─ PackageSetting.signatures (PackageSignatures)  services/core/java/com/android/server/pm/
 └─ Settings.writeLPr() → /data/system/packages.xml
```

`packages.xml` 片段（证书为 DER 十六进制）：

```xml
<package name="com.example.app" codePath="/data/app/~~xxx/com.example.app-yyy" ...>
  <sigs count="1" schemeVersion="3">
    <cert index="12" key="3082..."/>
  </sigs>
  <pastSigs ...>   <!-- v3 签名轮换历史 -->
</package>
```

对应代码： `PackageSignatures.readXml/writeXml` 、 `Settings.readPackageLPw` 。

**关键事实**：

-   开机时 PMS 从 `packages.xml` 读回 `signingDetails` ， **已有的包默认不重新验签 APK**；仅当 APK 的 mtime/版本变化才重新 `collectCertificates` 。另外还有 `/data/system/package_cache/` （PackageCacher）缓存。
-   因此 **PMS 里的值 与 APK 文件里的值 在被 spoof 的环境下可能不一致**，这是多路交叉校验的理论基础。

* * *

## 2\. 路线 A：Java API（S1）

### 2.1 调用方式

```kotlin
// Android 9+ (API 28)：推荐 GET_SIGNING_CERTIFICATES
fun readSigViaJava(ctx: Context): List<ByteArray> {
    val pm = ctx.packageManager
    val pi = if (Build.VERSION.SDK_INT >= 33) {
        pm.getPackageInfo(
            ctx.packageName,
            PackageManager.PackageInfoFlags.of(PackageManager.GET_SIGNING_CERTIFICATES.toLong())
        )
    } else {
        @Suppress("DEPRECATION")
        pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNING_CERTIFICATES)
    }
    val si = pi.signingInfo ?: return emptyList()
    val sigs = if (si.hasMultipleSigners()) si.apkContentsSigners   // 多签名者
               else si.signingCertificateHistory                    // 含轮换历史，最后一个是当前
    return sigs.map { it.toByteArray() }                            // X.509 DER
}

// 旧字段（已废弃，存在 Janus/Master Key 时代的历史问题）
@Suppress("DEPRECATION")
fun readSigLegacy(ctx: Context): Array<Signature> =
    ctx.packageManager.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNATURES).signatures

fun sha256(b: ByteArray) = java.security.MessageDigest.getInstance("SHA-256").digest(b)
```

### 2.2 只返回比较结果的接口（同样来自 S1）

```kotlin
pm.checkSignatures(pkg1, pkg2)            // SIGNATURE_MATCH = 0
pm.checkSignatures(uid1, uid2)
pm.hasSigningCertificate(pkg, certBytes, PackageManager.CERT_INPUT_RAW_X509)   // API 28+
pm.hasSigningCertificate(uid, certBytes, PackageManager.CERT_INPUT_SHA256)
```

服务端对应 `PackageManagerServiceUtils.compareSignatures` 、 `SigningDetails.hasCertificate` 。  
优点：不暴露原始证书；缺点：依然是 S1，比较逻辑在 system_server。

### 2.3 完整调用链（应用进程 → system_server）

```python
context.getPackageManager()
 → ContextImpl.getPackageManager()
 → ActivityThread.getPackageManager()
       IBinder b = ServiceManager.getService("package");           // 一次 binder 调用 (handle 0 = servicemanager)
       sPackageManager = IPackageManager.Stub.asInterface(b);
 → new ApplicationPackageManager(ctx, sPackageManager)             // 字段 mPM

ApplicationPackageManager.getPackageInfo(pkg, flags)
 → getPackageInfoAsUser(pkg, flags, userId)
 → getPackageInfoAsUserCached(...)       // Android 11+：PropertyInvalidatedCache（sPackageInfoCache）
        ├─ 命中缓存 → 直接返回进程内存里的 PackageInfo，不进 binder
        └─ 未命中 → mPM.getPackageInfo(pkg, flags, userId)
 → IPackageManager.Stub.Proxy.getPackageInfo                       // AIDL 生成代码
        data.writeInterfaceToken("android.content.pm.IPackageManager");
        data.writeString(pkg); data.writeLong(flags) /*Android 13+ long，之前 int*/; data.writeInt(userId);
        mRemote.transact(TRANSACTION_getPackageInfo, data, reply, 0);
        reply.readException();
        result = PackageInfo.CREATOR.createFromParcel(reply);
 → BinderProxy.transact
 → android_util_Binder.cpp : android_os_BinderProxy_transact   (JNI)
 → BpBinder::transact → IPCThreadState::transact
       → writeTransactionData → waitForResponse → talkWithDriver
 → ioctl(binder_fd, BINDER_WRITE_READ, &bwr)                       // ★ svc #0
```

### 2.4 缓存层说明

| 缓存  | 位置  | 失效机制 | 影响  |
| --- | --- | --- | --- |
| `PropertyInvalidatedCache` （ `ApplicationPackageManager.sPackageInfoCache` ，Android 11+） | 应用进程 Java 堆 | 系统属性 `cache_key.package_info` 变化（ `PackageManager.invalidatePackageInfoCache()` ） | 命中时 **不产生 binder**，拿到的是上次 binder 取回的拷贝 |
| `ApplicationPackageManager.sStringCache` 等 | 应用进程 | \-  | 只缓存字符串，与签名无关 |
| `PackageInfo` 对象本身 | 调用方持有 | \-  | 自己持有的对象不会自动更新 |

"对比缓存是否一致"的正确做法： **缓存值 vs 一次绕开缓存的真实 binder 值** （例如走路线 B 的手动 transact），而不是比较两次缓存读取。

### 2.5 system_server 侧（数据真正所在）

```python
IPackageManager.Stub.onTransact
  case TRANSACTION_getPackageInfo: 读 Parcel → this.getPackageInfo(...)
→ PackageManagerService.IPackageManagerImpl.getPackageInfo            (Android 14)
→ snapshotComputer().getPackageInfo(...)                              // ComputerEngine
→ getPackageInfoInternal(...)
     · Binder.getCallingUid()                  // 来自 IPCThreadState，由内核 binder 驱动填，应用无法伪造
     · filterAppAccess(...)                    // Android 11+ 包可见性过滤
     · AndroidPackage pkg / PackageSetting ps
→ PackageInfoUtils.generate(...)
→ PackageInfoWithoutStateUtils.generateWithoutComponentsUnchecked(...)
     if (flags & GET_SIGNATURES)           pi.signatures  = 从 pkg.getSigningDetails() 转
     if (flags & GET_SIGNING_CERTIFICATES) pi.signingInfo = new SigningInfo(pkg.getSigningDetails())
→ PackageInfo.writeToParcel(reply)         // 序列化，沿原路返回
```

**结论**： `signatures` / `signingInfo` 是 system_server 内存对象的 **Parcel 拷贝**，并非"应用里存的数据"。

### 2.6 可被谁影响

-   Hook `getPackageInfo` 、 `ApplicationPackageManager` 、 `IPackageManager.Stub.Proxy` 、 `BinderProxy.transact` （Xposed/LSPosed/Frida）
-   替换 `ActivityThread.sPackageManager` / `ApplicationPackageManager.mPM` 为动态代理
-   注入 system_server 修改返回值（如 FakeSignature 类模块）

* * *

## 3\. 路线 B：手动 Binder 调用（S1，绕开应用进程内 Java 层）

三个层次，越往下越难被应用内 hook 拦截。

### 3.1 层次 B1：Java 里手动 transact

```java
public static PackageInfo getPackageInfoRaw(String pkg, long flags, int userId) throws Exception {
    // 1) 拿 binder（也可以绕开 ServiceManager 类，见 B2/B3）
    Class<?> sm = Class.forName("android.os.ServiceManager");
    IBinder pm = (IBinder) sm.getMethod("getService", String.class).invoke(null, "package");

    // 2) 事务码：FIRST_CALL_TRANSACTION + 方法在 IPackageManager.aidl 中的序号，每个版本不同
    //    可以反射读 hidden 字段（受 hidden API 限制），或按版本硬编码/表驱动
    Class<?> stub = Class.forName("android.content.pm.IPackageManager$Stub");
    java.lang.reflect.Field f = stub.getDeclaredField("TRANSACTION_getPackageInfo");
    f.setAccessible(true);
    int code = f.getInt(null);

    Parcel data = Parcel.obtain(), reply = Parcel.obtain();
    try {
        data.writeInterfaceToken("android.content.pm.IPackageManager");
        data.writeString(pkg);
        data.writeLong(flags);        // Android 13+ 为 long；更老版本是 writeInt
        data.writeInt(userId);
        pm.transact(code, data, reply, 0);
        reply.readException();
        if (reply.readInt() != 0) {   // 非空标记
            return PackageInfo.CREATOR.createFromParcel(reply);
        }
        return null;
    } finally {
        data.recycle(); reply.recycle();
    }
}
```

要点：

-   `flags` 的位宽、参数顺序必须与目标版本 AIDL 完全一致，否则服务端抛异常或读错位。
-   绕开了 `ApplicationPackageManager` （含缓存）与 `IPackageManager.Stub.Proxy` ，但仍经过 `BinderProxy.transact` 、JNI、libbinder。

### 3.2 层次 B2：Native 用 libbinder

```cpp
#include <binder/IServiceManager.h>
#include <binder/Parcel.h>
using namespace android;

sp<IBinder> pm = defaultServiceManager()->getService(String16("package"));
Parcel data, reply;
data.writeInterfaceToken(String16("android.content.pm.IPackageManager"));
data.writeString16(String16(pkgName));
data.writeInt64(flags);
data.writeInt32(userId);
status_t st = pm->transact(code, data, &reply, 0);
// 之后 reply.readExceptionCode()，再手工解析 PackageInfo
```

`BpBinder::transact` 以下与 Java 路径同一套代码（ `IPCThreadState → ioctl` ）。NDK 没有公开 libbinder，通常用 libbinder_ndk（AIBinder\_\*）或自行 dlopen。

### 3.3 层次 B3：自己 ioctl(/dev/binder)（不依赖任何 libbinder）

流程：

```python
1. fd = openat("/dev/binder", O_RDWR|O_CLOEXEC)           // 实际常是 binderfs 软链，应用域允许
2. ioctl(fd, BINDER_VERSION, &ver)                         // 校验 ver.protocol_version == BINDER_CURRENT_PROTOCOL_VERSION
3. mmap(NULL, 1MB-8KB, PROT_READ, MAP_PRIVATE, fd, 0)       // 必须！驱动用它接收回复数据
4. 向 handle 0（servicemanager）发 transaction，getService("package")
      - Android 11+ servicemanager 为 AIDL：interface token = "android.os.IServiceManager"，getService code 对照该版本 aidl
      - 回复里是 flat_binder_object(BINDER_TYPE_HANDLE)，其中 handle 即 PMS 在本进程的引用号
      - 需 BC_ACQUIRE / BC_INCREFS 持有引用
5. 构造 binder_transaction_data，BC_TRANSACTION，ioctl(BINDER_WRITE_READ)
6. 循环读：BR_NOOP → BR_TRANSACTION_COMPLETE → BR_REPLY，解析 reply buffer
7. 用完 BC_FREE_BUFFER 归还缓冲区
```

骨架（省略错误处理，仅展示关键结构）：

```c
#include <linux/android/binder.h>
#include <stdint.h>
#include <string.h>

/* 见第 8 节的 raw_syscall 实现 */
extern long sys_openat(int dfd, const char *p, int fl, int mode);
extern long sys_ioctl(int fd, unsigned long req, void *arg);
extern long sys_mmap(void *a, size_t l, int pr, int fl, int fd, long off);

#define BINDER_VM_SIZE ((1024 * 1024) - (4096 * 2))

struct bctx { int fd; void *map; };

int binder_open(struct bctx *c) {
    c->fd = (int)sys_openat(-100 /*AT_FDCWD*/, "/dev/binder", 02 /*O_RDWR*/ | 02000000 /*O_CLOEXEC*/, 0);
    struct binder_version v = {0};
    sys_ioctl(c->fd, BINDER_VERSION, &v);                       // 期望 protocol_version == 8
    c->map = (void *)sys_mmap(0, BINDER_VM_SIZE, 1 /*PROT_READ*/, 2 /*MAP_PRIVATE*/, c->fd, 0);
    return 0;
}

/* 发送一次 transaction 并等待 BR_REPLY；返回 reply 在 mmap 区中的指针 */
int binder_transact(struct bctx *c, uint32_t handle, uint32_t code,
                    const void *data, size_t dlen,
                    const binder_size_t *offs, size_t olen,
                    void **reply, size_t *rlen)
{
    struct {
        uint32_t cmd;
        struct binder_transaction_data tr;
    } __attribute__((packed)) wr = {0};

    wr.cmd = BC_TRANSACTION;
    wr.tr.target.handle = handle;
    wr.tr.code = code;
    wr.tr.flags = 0;                                // 同步调用
    wr.tr.data_size = dlen;
    wr.tr.offsets_size = olen;
    wr.tr.data.ptr.buffer  = (binder_uintptr_t)data;
    wr.tr.data.ptr.offsets = (binder_uintptr_t)offs;

    uint32_t readbuf[256];
    struct binder_write_read bwr = {0};
    bwr.write_buffer = (binder_uintptr_t)&wr;  bwr.write_size = sizeof(wr);
    bwr.read_buffer  = (binder_uintptr_t)readbuf; bwr.read_size = sizeof(readbuf);

    for (;;) {
        if (sys_ioctl(c->fd, BINDER_WRITE_READ, &bwr) < 0) return -1;
        bwr.write_size = 0; bwr.write_consumed = 0;      // 只写一次

        uint8_t *p = (uint8_t *)readbuf, *end = p + bwr.read_consumed;
        while (p < end) {
            uint32_t cmd = *(uint32_t *)p; p += 4;
            switch (cmd) {
            case BR_NOOP: case BR_TRANSACTION_COMPLETE: break;
            case BR_REPLY: {
                struct binder_transaction_data *tr = (void *)p; p += sizeof(*tr);
                *reply = (void *)tr->data.ptr.buffer;   // 位于 mmap 区
                *rlen  = tr->data_size;
                return 0;   // 记得稍后发 BC_FREE_BUFFER(tr->data.ptr.buffer)
            }
            case BR_DEAD_REPLY: case BR_FAILED_REPLY: return -2;
            default: return -3;   // 其余命令按需处理
            }
        }
        bwr.read_consumed = 0;
    }
}
```

Parcel 头部（ `Parcel::writeInterfaceToken` ，Android 10+）需手工拼：

```python
int32  strict mode policy   (默认 0x80000000 | ... 取决于 StrictMode，通常写 STRICT_MODE_PENALTY_GATHER)
int32  work source uid       (默认 -1)
int32  'SYST' = 0x53595354
String16 interface descriptor    // int32 长度(字符数) + UTF-16 + 0 结尾 + 4 字节对齐
... 方法参数 ...
```

回复解析： `int32 exception code (0=无异常)` → `int32 非空标记` → `PackageInfo` 的 `writeToParcel` 字段序列 → 嵌套 `SigningInfo → SigningDetails → Signature[]` 。字段顺序需对照目标版本 `PackageInfo.writeToParcel` / `SigningDetails.writeToParcel` ，工作量最大。

### 3.4 Binder 驱动内部（drivers/android/binder.c）

```python
ioctl(BINDER_WRITE_READ)
 → binder_ioctl → binder_ioctl_write_read → binder_thread_write
     处理 BC_TRANSACTION → binder_transaction()
        · 以 handle 在当前 binder_proc 的 refs 中找 binder_ref → binder_node → 目标 binder_proc
        · 把 data 拷贝到目标进程 mmap 的缓冲区（唯一一次拷贝）
        · 记录 sender_euid / sender_pid（内核填，不可伪造）
        · 放入目标线程 todo 队列并唤醒
 → binder_thread_read 返回 BR_TRANSACTION_COMPLETE / BR_REPLY
```

system_server 的 binder 线程收到 `BR_TRANSACTION` 后：  
`IPCThreadState::executeCommand → BBinder::transact → JavaBBinder::onTransact → Binder.execTransact → IPackageManager.Stub.onTransact → PMS` 。

### 3.5 A 与 B 的关系

```python
  A: Java API                          B: 手动 transact / ioctl
      │                                     │
 ApplicationPackageManager             自己拼 Parcel
 IPackageManager.Proxy                      │
 BinderProxy / libbinder              (libbinder 或直接 ioctl)
      └──────────────┬──────────────────────┘
                     ▼
         ioctl(BINDER_WRITE_READ)       ← 同一个 svc
                     ▼
              binder 驱动
                     ▼
    system_server: IPackageManager.Stub.onTransact
                     ▼
        PMS → Computer → PackageSetting / AndroidPackage → SigningDetails
```

A 与 B 读的是 **同一份 system_server 内存**，差别仅在应用进程内谁构造请求。对比 A 与 B 只能发现 **应用进程内（Java 层/libbinder 层）被 hook**，发现不了 system_server 内被改。

* * *

## 4\. 路线 C：读 APK 文件（S2）

### 4.1 拿到 APK 路径

```kotlin
ctx.packageCodePath                       // base.apk 完整路径
ctx.applicationInfo.sourceDir             // 同上
ctx.applicationInfo.splitSourceDirs       // split_config.*.apk 数组（可能为 null）
```

其他来源：

-   `/proc/self/maps` 中 `base.apk` 的映射
-   `/proc/self/fd/*` 中已打开的 apk fd（ `readlink` ）
-   典型路径： `/data/app/~~<random>/<pkg>-<random>/base.apk`

### 4.2 方式 C1：用系统代码在进程内解析（不走 PMS）

```kotlin
// 在应用进程内直接解析 APK，不经过 PMS binder
val pi = ctx.packageManager.getPackageArchiveInfo(
    ctx.packageCodePath, PackageManager.GET_SIGNING_CERTIFICATES)
val certs = pi?.signingInfo?.apkContentsSigners
```

内部走 `PackageParser.parsePackage → collectCertificates → ApkSignatureVerifier.verify` ，会真正 **验签**，比"只取证书"可靠。但仍在 Java 层，可被 hook。

### 4.3 方式 C2：自己解析 v1（META-INF）

```kotlin
fun readV1Certs(apkPath: String): List<ByteArray> {
    val out = mutableListOf<ByteArray>()
    java.util.zip.ZipFile(apkPath).use { zf ->
        zf.entries().asSequence()
            .filter { it.name.startsWith("META-INF/") &&
                      (it.name.endsWith(".RSA") || it.name.endsWith(".DSA") || it.name.endsWith(".EC")) }
            .forEach { e ->
                zf.getInputStream(e).use { ins ->
                    // CertificateFactory 能直接解析 PKCS#7 SignedData
                    val cf = java.security.cert.CertificateFactory.getInstance("X.509")
                    cf.generateCertificates(ins).forEach { out += it.encoded }
                }
            }
    }
    return out
}
```

注意：仅 v2/v3 签名的 APK（minSdk ≥ 24 且关闭 v1） **没有 META-INF 证书**。

### 4.4 方式 C3：native 直接 svc + 自己解析 Signing Block（v2/v3/v3.1）

格式回顾：

```python
[ ZIP entries ... ][ APK Signing Block ][ Central Directory ][ EOCD ]

APK Signing Block:
   uint64  size_of_block            (不含本字段自身)
   repeated: uint64 pair_len | uint32 id | value[pair_len-4]
   uint64  size_of_block            (与开头相同)
   char[16] "APK Sig Block 42"

id: 0x7109871a = v2   0xf05368c0 = v3   0x1b93ad61 = v3.1   0x6dff800d = source stamp

v2 value : length-prefixed sequence of signers
 signer   : signed_data | signatures | public_key        （均为 uint32 长度前缀）
 signed_data: digests | certificates | additional_attributes
v3 的 signer 在 signed_data 内多了 minSdk(u32) maxSdk(u32)，signer 末尾也有 minSdk/maxSdk
```

示例（读文件 + 定位 + 取第一个证书，使用第 8 节的裸 syscall； `sha256()` 请用你自己的实现或 BoringSSL）：

```c
#include <stdint.h>
#include <string.h>

extern long sys_openat(int, const char *, int, int);
extern long sys_pread64(int, void *, size_t, long);
extern long sys_lseek(int, long, int);
extern long sys_close(int);

static uint32_t rd32(const uint8_t *p){ return p[0]|(p[1]<<8)|(p[2]<<16)|((uint32_t)p[3]<<24); }
static uint64_t rd64(const uint8_t *p){ return rd32(p) | ((uint64_t)rd32(p+4) << 32); }

typedef struct { uint64_t off; uint32_t len; } span_t;

/* 返回 0 成功；cert 为证书 DER 在文件内的偏移和长度 */
int apk_find_first_cert(const char *path, span_t *cert, uint32_t *scheme_id)
{
    int fd = (int)sys_openat(-100, path, 0 /*O_RDONLY*/ | 02000000, 0);
    if (fd < 0) return -1;
    long fsize = sys_lseek(fd, 0, 2 /*SEEK_END*/);

    /* 1) 找 EOCD：从尾部向前，最多 64KB+22 */
    uint8_t tail[65536 + 22];
    size_t n = fsize < (long)sizeof(tail) ? (size_t)fsize : sizeof(tail);
    sys_pread64(fd, tail, n, fsize - n);
    long eocd = -1;
    for (long i = (long)n - 22; i >= 0; i--)
        if (rd32(tail + i) == 0x06054b50) { eocd = i; break; }
    if (eocd < 0) return -2;
    uint32_t cd_off = rd32(tail + eocd + 16);

    /* 2) 校验魔数并定位 Signing Block */
    uint8_t hdr[24];
    sys_pread64(fd, hdr, 24, cd_off - 24);
    if (memcmp(hdr + 8, "APK Sig Block 42", 16) != 0) return -3;
    uint64_t blk_size = rd64(hdr);
    uint64_t blk_start = cd_off - blk_size - 8;
    uint64_t pairs_off = blk_start + 8;
    uint64_t pairs_end = cd_off - 24;

    /* 3) 遍历 ID-value，优先 v3.1 > v3 > v2 */
    static const uint32_t pref[] = { 0x1b93ad61, 0xf05368c0, 0x7109871a };
    for (int k = 0; k < 3; k++) {
        uint64_t p = pairs_off;
        while (p < pairs_end) {
            uint8_t h[12];
            sys_pread64(fd, h, 12, p);
            uint64_t plen = rd64(h);
            uint32_t id   = rd32(h + 8);
            if (id == pref[k]) {
                uint64_t v = p + 12;            /* value 起点 */
                /* signers 序列: u32 总长 | { u32 signer_len | signer } ... */
                uint8_t b[16];
                sys_pread64(fd, b, 8, v);       /* u32 signers_len, u32 signer0_len */
                uint64_t s0 = v + 8;            /* signer0 起点 */
                sys_pread64(fd, b, 4, s0);      /* u32 signed_data_len */
                uint64_t sd = s0 + 4;           /* signed_data 起点 */
                sys_pread64(fd, b, 4, sd);      /* u32 digests_len */
                uint32_t dlen = rd32(b);
                uint64_t certs = sd + 4 + dlen; /* certificates 序列起点 */
                sys_pread64(fd, b, 8, certs);   /* u32 certs_len, u32 cert0_len */
                cert->len = rd32(b + 4);
                cert->off = certs + 8;
                *scheme_id = id;
                sys_close(fd);
                return 0;
            }
            p += 8 + plen;
        }
    }
    sys_close(fd);
    return -4;
}
```

读出 `[cert->off, cert->off+cert->len)` 即证书 DER，再算 SHA-256。

### 4.5 必须"验"，不能只"取"

只取出证书就信会被" **换内容、保留证书** "的 APK 骗过。要抵抗，需要完整做 v2/v3 校验：

1.  对 ZIP 的三个区域（entries、central directory、EOCD(offset 字段按规范置换)）按 1MB 分块计算摘要，并组成顶层摘要；
2.  与 `signed_data.digests` 中的值比对；
3.  用 signer 的 `public_key` 验 `signatures` 对 `signed_data` 的签名；
4.  再用你 **编译进代码里的期望证书 SHA-256** 比对证书。

开销与完整读文件相当。

### 4.6 syscall 链

```python
Java:  ZipFile / FileInputStream / RandomAccessFile
        → libcore.io.Linux (JNI) → bionic open/read/pread64/mmap → svc
native: libc open/read/mmap → svc            (可被 PLT/GOT/inline hook)
native: 自己 svc #0                          (绕开 libc hook)
        → 内核 VFS → f2fs/erofs/ext4 → page cache → fs-verity(apk-verity) 校验 → block 层
```

* * *

## 5\. 路线 D：Keystore Attestation（S3，须服务端验证）

### 5.1 为什么值得单列

返回的叶子证书扩展（OID `1.3.6.1.4.1.11129.2.1.17` ）里含 `AttestationApplicationId` ，该扩展由设备证明密钥 **签名**。应用拿到的是 **不可伪造的字节串**，信任建立在服务端对证书链的验证上，而不是本地比较。

### 5.2 客户端

```kotlin
fun getAttestationChain(challenge: ByteArray): List<ByteArray> {
    val alias = "sig_attest_key"
    val kpg = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
    val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN)
        .setAlgorithmParameterSpec(java.security.spec.ECGenParameterSpec("secp256r1"))
        .setDigests(KeyProperties.DIGEST_SHA256)
        .setAttestationChallenge(challenge)        // 服务端下发的随机数，防重放
        // .setIsStrongBoxBacked(true)             // 可选
        .build()
    kpg.initialize(spec)
    kpg.generateKeyPair()

    val ks = java.security.KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
    return ks.getCertificateChain(alias).map { it.encoded }   // [leaf, intermediate..., root]
}
```

### 5.3 底层链路

```python
应用  --ioctl(BINDER_WRITE_READ)-->  keystore2   generateKey / getKeyEntry（带 challenge）
keystore2 --binder--> system_server: KeyAttestationApplicationIdProviderService
      .getKeyAttestationApplicationId(uid)
         → 内部 PackageManager.getPackageInfoAsUser(..., GET_SIGNING_CERTIFICATES)   ← 回到 S1
         → 对该 uid 下每个包生成 { 包名, 版本, 证书SHA-256[] }，序列化为 ASN.1
keystore2 --> KeyMint (TEE/StrongBox): Tag::ATTESTATION_APPLICATION_ID + challenge
KeyMint 用设备证明密钥签发证书链
keystore2 --binder reply--> 应用：证书链
```

应用侧只发起了一次对 keystore2 的 binder ioctl；中间"keystore2 ↔ system_server ↔ TEE"与应用进程无关， **应用无法改动**。

### 5.4 服务端验证要点

```python
1. 证书链逐级验签，根必须是 Google 公布的 Attestation Root（或设备厂商根），检查吊销列表
2. 叶子证书扩展 1.3.6.1.4.1.11129.2.1.17 → KeyDescription
     attestationChallenge  == 你下发的 challenge（一次性，防重放）
     attestationSecurityLevel / keymasterSecurityLevel ∈ {TrustedEnvironment, StrongBox}
     softwareEnforced / teeEnforced 中 tag 709 = attestationApplicationId
3. AttestationApplicationId ::= SEQUENCE {
       package_infos      SET OF SEQUENCE { package_name OCTET STRING, version INTEGER },
       signature_digests  SET OF OCTET STRING        -- 签名证书的 SHA-256
   }
   → 比对包名 + 签名摘要是否为你的发布签名
4. 可附带检查 rootOfTrust（verifiedBootState == Verified, deviceLocked == true）
```

### 5.5 局限

-   源头仍是 PMS：若 system_server 里的签名被篡改，attestation 一般也会"忠实地证明被篡改后的值"。
-   它主要防"应用侧伪造/传输篡改"，并证明设备环境（Verified Boot）。
-   需要服务端，且有网络和延迟成本。

* * *

## 6\. 路线 E：读内存（"读别人已经读进来的数据"）

内存路线不是第三类 svc，而是 **绕开你自己发起的 openat/ioctl**，让对手难以在调用点拦截。

### 6.1 已映射的 base.apk

ART/AssetManager 会 `mmap` base.apk 的部分区域（dex/oat/vdex、resources.arsc、central directory 等）：

```python
/proc/self/maps 示例
7a12000000-7a12400000 r--p 00000000 fc:0e 123  /data/app/~~xx/com.example-yy/base.apk
```

**重要事实**：这些映射 **通常只覆盖需要的区域**，Signing Block 和 EOCD 往往 **不在映射内**。必须先检查映射范围是否覆盖 `[blk_start, file_end)` ，覆盖不到就没法直接读。

遍历 maps（用裸 syscall，避免 libc hook）：

```c
#include <stdio.h>   /* 仅演示 sscanf；实际可手写解析 */

typedef struct { uintptr_t lo, hi; uint64_t off; } vma_t;

int find_apk_vmas(const char *apk_suffix, vma_t *out, int max)
{
    int fd = (int)sys_openat(-100, "/proc/self/maps", 0, 0);
    static char buf[1 << 16];
    long n = sys_read(fd, buf, sizeof(buf) - 1);  buf[n] = 0;
    sys_close(fd);

    int cnt = 0;
    for (char *line = strtok(buf, "\n"); line && cnt < max; line = strtok(NULL, "\n")) {
        uintptr_t lo, hi; unsigned long off; char perm[5];
        if (sscanf(line, "%lx-%lx %4s %lx", &lo, &hi, perm, &off) != 4) continue;
        if (perm[0] != 'r') continue;
        size_t L = strlen(line), S = strlen(apk_suffix);
        if (L >= S && strcmp(line + L - S, apk_suffix) == 0) {
            out[cnt++] = (vma_t){ lo, hi, off };
        }
    }
    return cnt;
}
```

### 6.2 全进程扫描 Signing Block 魔数

只要有任何可读映射里包含了 Signing Block，就能找到：

```c
/* 魔数在运行时拼出，避免在本进程代码段里留下可被扫到的字面量造成误报 */
static void make_magic(char out[16]) {
    const char *a = "APK Sig ", *b = "Block 42";
    memcpy(out, a, 8); memcpy(out + 8, b, 8);
}
/* 遍历所有 r 映射，memmem(out, 16)；注意排除自身扫描缓冲区与 maps 解析缓冲区 */
```

命中后向前取 `size_of_block` 即可按 4.4 节解析 ID-value。

### 6.3 自己 mmap 再读（"读内存"形式的读文件）

```c
long fd = sys_openat(-100, apk_path, 0, 0);
long sz = sys_lseek(fd, 0, 2);
uint8_t *m = (uint8_t *)sys_mmap(0, sz, 1 /*PROT_READ*/, 2 /*MAP_PRIVATE*/, fd, 0);
/* 之后对 m[] 的访问只触发缺页，不再有 read/pread 系统调用 */
```

读取点从"每次 syscall"变为"普通内存访问"，对基于 syscall 拦截的手段更难介入；但 mmap 本身那一次仍可被拦。

### 6.4 Java 堆里的签名对象

只要进程内有人调用过 `getPackageInfo(GET_SIGNING_CERTIFICATES)` ，堆里就有 `Signature[]` 、 `SigningInfo` 、 `PackageInfo` 的 `byte[]` 。

-   `ApplicationInfo` 、 `LoadedApk` **不含签名**，不要去那里找。
-   `sPackageInfoCache` （PropertyInvalidatedCache）可能缓存了带签名的 `PackageInfo` ，取决于此前谁用什么 flags 查过。
-   枚举堆需要 hidden API（如 `VMDebug.getInstancesOfClasses` ）或自行扫描 ART 堆。
-   本质是"读缓存"，可信度等同路线 A。

### 6.5 Binder mmap 区

PMS 回复到达后，Parcel 数据躺在你 `/dev/binder` 的 mmap 区，直到 `BC_FREE_BUFFER` 。可读，但只是同一份 PMS 回复的另一个读取位置，无新增信息。

### 6.6 他人进程内存（普通 App 基本不可行）

| 目标  | 手段  | 普通 App |
| --- | --- | --- |
| system_server | `/proc/<pid>/mem` 、 `process_vm_readv` 、 `ptrace` | 不能（uid 隔离 + SELinux neverallow） |
| 其他 App | 同上  | 不能  |
| zygote | 同上  | 不能  |

### 6.7 局限

1.  mmap 是文件页的直接视图；若下层（内核/文件系统/mount）给的就是假数据，读内存也是假。
2.  对手在 mmap 建立时（hook `mmap` 、userfaultfd、Frida 内存断点）即可替换内容。
3.  堆里的对象可能是被 hook 之后塞入的，也可能过期。
4.  依赖 ART/libziparchive 内部布局，随版本变化大。
5.  **没有新的独立数据源**：APK 映射 = S2，堆签名对象 = S1。

* * *

## 7\. 补充：fs-verity 度量（S2 的内核级摘要）

Android 11+ 对 APK 启用 apk-verity。可获取文件的 Merkle 树根摘要，用于判断 **文件整体是否被改** （不是证书）。

```c
#include <linux/fsverity.h>
#include <sys/ioctl.h>

int measure_apk(int fd, uint8_t out_digest[64], uint16_t *alg, uint16_t *len)
{
    struct { struct fsverity_digest d; uint8_t buf[64]; } x = {0};
    x.d.digest_size = 64;
    if (sys_ioctl(fd, FS_IOC_MEASURE_VERITY, &x) < 0) return -1;   // ENODATA 表示该文件未启用 verity
    *alg = x.d.digest_algorithm;   // 1=SHA-256, 2=SHA-512
    *len = x.d.digest_size;
    memcpy(out_digest, x.d.digest, x.d.digest_size);
    return 0;
}
```

可把摘要上传服务端，与已知发布版本的 apk-verity 摘要比对。

* * *

## 8\. 底层：裸 svc 实现（绕开 libc hook）

arm64 系统调用号（ `include/uapi/asm-generic/unistd.h` ）：

| 调用  | 号   | 调用  | 号   |
| --- | --- | --- | --- |
| ioctl | 29  | openat | 56  |
| close | 57  | lseek | 62  |
| read | 63  | pread64 | 67  |
| mmap | 222 | munmap | 215 |
| readlinkat | 78  | newfstatat | 79  |

```c
#include <stdint.h>
#include <stddef.h>

static inline long raw_syscall6(long nr, long a0, long a1, long a2, long a3, long a4, long a5)
{
    register long x8 __asm__("x8") = nr;
    register long x0 __asm__("x0") = a0;
    register long x1 __asm__("x1") = a1;
    register long x2 __asm__("x2") = a2;
    register long x3 __asm__("x3") = a3;
    register long x4 __asm__("x4") = a4;
    register long x5 __asm__("x5") = a5;
    __asm__ volatile("svc #0"
                     : "+r"(x0)
                     : "r"(x8), "r"(x1), "r"(x2), "r"(x3), "r"(x4), "r"(x5)
                     : "memory", "cc");
    return x0;            /* 失败时返回 -errno（-4095..-1） */
}

long sys_openat(int dfd, const char *p, int fl, int mode) { return raw_syscall6(56, dfd, (long)p, fl, mode, 0, 0); }
long sys_close(int fd)                                   { return raw_syscall6(57, fd, 0,0,0,0,0); }
long sys_lseek(int fd, long off, int wh)                 { return raw_syscall6(62, fd, off, wh, 0,0,0); }
long sys_read(int fd, void *b, size_t n)                 { return raw_syscall6(63, fd, (long)b, n, 0,0,0); }
long sys_pread64(int fd, void *b, size_t n, long off)    { return raw_syscall6(67, fd, (long)b, n, off, 0,0); }
long sys_ioctl(int fd, unsigned long rq, void *a)        { return raw_syscall6(29, fd, rq, (long)a, 0,0,0); }
long sys_mmap(void *a, size_t l, int pr, int fl, int fd, long off)
                                                         { return raw_syscall6(222, (long)a, l, pr, fl, fd, off); }
```

注意：

-   32 位 ARM 使用 `svc #0` + `r7` 放系统调用号，号码表不同。
-   编译器可能把 `svc` 内联位置暴露在固定模式里，容易被扫描 `0xD4000001` （ `svc #0` 的机器码）后 patch；可做多份实现、混淆、运行时生成等，但这只是抬高成本。
-   裸 svc 绕开的是 **libc/PLT/inline hook**， **不绕开** 内核级 hook、seccomp 改写、ptrace、二进制插桩直接改 `svc` 指令。

* * *

## 9\. 全景：各层次的 hook 点

```python
应用 Java 代码
  ├─ Xposed/LSPosed/Frida hook：getPackageInfo、ApplicationPackageManager、Proxy、BinderProxy.transact
  ├─ 替换 ActivityThread.sPackageManager / mPM
  ▼
JNI（android_util_Binder.cpp、libcore.io.Linux）
  ├─ hook JNI 函数、RegisterNatives 表
  ▼
libbinder / bionic libc
  ├─ PLT/GOT hook、inline hook（open/read/mmap/ioctl/transact）
  ▼
svc #0（用户态到内核的边界）                ← 应用侧最低点
  ├─ seccomp-bpf (TRAP)、ptrace(PTRACE_SYSCALL)、插桩改写 svc 指令
  ▼
内核 syscall 入口
  ├─ KernelSU / Magisk 内核模块、kprobe / eBPF、修改 syscall table / VFS
  ▼
VFS → 文件系统（f2fs/erofs/ext4）→ page cache → dm-verity/fs-verity → block
  ├─ overlay、bind mount、mount namespace（同路径返回不同文件）
  ▼
Binder 驱动 → system_server（PMS 内存）
  ├─ 注入 system_server 修改返回值（FakeSignature 类）
  ▼
Keystore2 → KeyMint(TEE)              ← 应用侧无法伪造，只能靠服务端验证
```

* * *

## 10\. 对抗矩阵

| 对手能力 | A Java | B Binder | C 读APK | D Attestation | E 内存 |
| --- | --- | --- | --- | --- | --- |
| Hook Java 层 `getPackageInfo` | 被骗  | 发现  | 发现  | 发现  | 发现  |
| Hook libbinder / libc | 被骗  | 被骗（裸 ioctl 除外） | 被骗（裸 svc 除外） | 发现  | 视情况 |
| 路径重定向/换成原包 APK | 不受影响 | 不受影响 | 被骗  | 发现  | 被骗  |
| 改写 system_server 中的签名 | 被骗  | 被骗  | 发现  | 通常被骗 | C 同源则发现 |
| 内核级篡改 | 被骗  | 被骗  | 被骗  | 服务端验链可发现 | 被骗  |
| 篡改 APK 内容但保留证书 | 不受影响 | 不受影响 | 做完整验签可发现 | 不受影响 | 做完整验签可发现 |

关键结论：

-   A 与 B **同源**，只能发现应用进程内的 hook。
-   检测 system_server 层 spoof， **必须有不经过 PMS 的数据源**，即 C（读 APK）。
-   D 提供"不可在客户端伪造"的证据，但需要服务端判定；其源头仍是 PMS。
-   E 只是读取位置的变化，用来抬高对手拦截成本。

* * *

## 11\. 推荐方案：三源交叉 + 服务端判定

```python
客户端采集（只上传原始数据，不在本地做 if(a==b) 然后返回布尔值）：
  P1 = SHA256(cert)  来自 PMS（走 B3 裸 ioctl 或 B1，同时记录 A 的结果用于发现 Java 层 hook）
  P2 = SHA256(cert)  来自 APK 文件（C3 裸 svc 解析，并做 v2/v3 完整验签）
  P3 = Attestation 证书链 + challenge
  可选：fs-verity 摘要、apk 路径、v3 轮换历史

服务端判定：
  1. 验 P3 证书链 → 取 AttestationApplicationId.signature_digests
  2. 比较 P1 / P2 / P3 与发布证书（或其轮换链）
  3. 三者一致 → 通过；任一不一致 → 风险分级（不一致的组合本身说明被攻击的层）
        P1≠P2 且 P3==P2  → PMS 层 spoof（system_server 被改，但 keystore 通道取到真值时）
        P2≠发布证书      → APK 被重签
        P1==P2≠P3       → 异常（attestation 伪造或设备不可信）
```

实现要点：

1.  **本地不做最终判定**：本地的 `if (a == b)` 分支本身最容易被 patch。
2.  **v3 轮换**：比较 `signingInfo.signingCertificateHistory` 、 `hasMultipleSigners()` ；APK 侧解析 v3 的 proof-of-rotation（signed data 的 additional attributes 中 ID `0x3ba06f8c` ），否则轮换过的 App 会误报。
3.  **比较 DER 的 SHA-256**，而不是 `Signature.hashCode()` 。
4.  **challenge 一次性**，服务端校验时间窗口。
5.  这是 **提高对手成本**，不是证明；本地检测代码本身也可被静态 patch，最终信任依赖服务端。

* * *

## 12\. 不可读/不实用的路径（备忘）

| 路径  | 内容  | 应用可读性 |
| --- | --- | --- |
| `/data/system/packages.xml` 、 `packages-backup.xml` | 完整签名证书 | 不能（system_data_file，SELinux 拒绝） |
| `/data/system/package_cache/*` | 序列化 Package（含 SigningDetails） | 不能  |
| `/data/system/packages.list` | 包名、uid、seinfo，无证书 | 一般不能 |
| `/system/etc/selinux/*_mac_permissions.xml` | 平台证书→seinfo 映射 | 可读，但与普通 App 签名无关 |
| `dumpsys package <pkg>` | 含签名 | 需 `DUMP` 权限，普通 App 不行 |
| `pm path` / `cmd package` | 路径  | 可得路径，不能直接得证书 |

* * *

## 13\. 版本差异备忘

| 点   | 变化  |
| --- | --- |
| Android 9 (API 28) | 引入 `GET_SIGNING_CERTIFICATES` / `SigningInfo` （v3 轮换） |
| Android 10 | Parcel 头增加 work source uid 与 `'SYST'` 标识 |
| Android 11 | `getPackageInfo` 客户端缓存（PropertyInvalidatedCache）；包可见性过滤；servicemanager 迁移 AIDL；apk-verity |
| Android 12 | v3.1 签名（Android 13 起用于轮换定向）； `PackageParser` 逻辑迁到 `ParsingPackageUtils` |
| Android 13 | `getPackageInfo` 的 flags 变为 `long` （ `PackageInfoFlags` ） |
| Android 14 | PMS 内部拆分到 `Computer` / `ComputerEngine` ；事务码序号变化 |

事务码与 Parcel 字段顺序 **必须对照目标版本的 `IPackageManager.aidl` 、 `PackageInfo.writeToParcel` 、 `SigningDetails.writeToParcel`** 核对，不要跨版本硬编码。

* * *

## 14\. 一页速查

```python
想读 PMS 的签名？           → Java API(A) / 手动 transact(B1,B2) / 裸 ioctl(B3)        同一份数据，最终 ioctl(BINDER_WRITE_READ)
想读文件里的真签名？        → ZipFile / getPackageArchiveInfo(C1,C2) / 裸 svc 解析(C3)  最终 openat+pread64/mmap，需完整验签
想要硬件背书？              → Keystore Attestation(D)                                  服务端验链
想躲开调用点 hook？         → 读已有映射/自己 mmap/扫描魔数/读堆(E)                    只是读取位置不同，不新增数据源
想知道文件是否被改？        → fs-verity 度量                                          摘要，不是证书
想知道 system_server 是否被 spoof？ → 对比 PMS(A/B) 与 APK(C)
想抗内核级对手？            → 服务端综合判定（Attestation + 多路上传）
```
