---
title: 【看雪】iOS 设备信息收集与风控（一）：硬件时间参数、设备标识与卸载重装关联
source: https://bbs.kanxue.com/thread-294031.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-26T20:19:14+08:00
trace_id: 994eac2a-e25c-46a3-b3b0-053a3268564d
content_hash: 5fcf81d14a2c99a0b5b0c6b922aff2574e98eee94ce6ebedc861872d0d754e52
status: synced
tags:
  - 看雪
series: 【看雪】iOS 设备信息收集与风控
feed_source: 看雪·iOS安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44275244-d011-8144-a14c-e985b5819a2f
ioc: null
---

平时做 iOS 逆向或者搞客户端风控的朋友应该都有体会，这几年苹果把沙盒权限收得越来越紧，早年那套读硬件号的路子基本全堵死了。那现在端上到底还能采到什么东西？采上去的这些字段在服务端又是怎么配合着抓改机和群控的？

这里不聊具体哪家 App，单把现在主流 iOS 风控里常见的采集项、判定逻辑和底层实现代码顺一遍。内容比较多，准备分五篇慢慢写：

1.  硬件时间参数、设备标识与卸载重装关联（本篇）
2.  Apple DeviceCheck 与 App Attest 硬件证明实战
3.  越狱、重签、动态注入与反调试检测
4.  网卡穿透、抓包识别与真机脚本检测
5.  上报防篡改设计、常见工程坑与风控策略整理

这篇先从最基础的硬件参数、系统时间和设备标识聊起。

* * *

## 一、iOS 16 / 17 之后陆续失效的几个老字段

拆协议或者翻以前的老文章时，经常能看到下面这几个字段。不过在 iOS 17 及之后的非越狱沙盒里，它们基本已经废了，逆向的时候看到协议里留着空位或者填着固定占位符，不用在上面浪费时间：

| 常见老字段 | iOS 17 及之后的实际表现 | 现在的常见替代做法 |
| --- | --- | --- |
| `CTCarrier` 的 MCC / MNC、 `allowsVOIP` | 接口废弃后固定返回 `65535` ， `allowsVOIP` 恒为 `1` ，已经看不出插没插卡 | 不再拿它判 SIM 卡，改看蜂窝网卡状态和其他特征 |
| `kern.bootsessionuuid` （ `bootid` ） | 沙盒内直接报 `EPERM` 没权限 | 用 `dyld` 共享缓存的 ASLR 偏移量代替（ [见下文 5.2](#52-%E7%94%A8-dyld-%E5%85%B1%E4%BA%AB%E7%BC%93%E5%AD%98%E5%81%8F%E7%A7%BB%E6%9B%BF%E4%BB%A3-bootid) ） |
| `/var/mobile` 创建时间 | iOS 17 及之后等于系统镜像打包时间，同系统版本的机器全一样 | 改读 `/private/var` 的创建时间拿上次抹机时间（ [见下文 5.1](#51-%E8%B0%83-stat64-%E8%AF%BB%E7%B3%BB%E7%BB%9F%E7%9B%AE%E5%BD%95%E6%8B%BF%E4%B8%8A%E6%AC%A1%E6%8A%B9%E6%9C%BA%E6%97%B6%E9%97%B4) ） |
| `MAC` 、 `IMEI` 、 `ICCID` 、设备名、已装应用列表 | 沙盒完全拦死，老协议里留的字段基本都没写入代码了 | 改用 Keychain 密钥绑定（ [见下文 5.6](#56-keychain-%E8%B7%A8%E5%8D%B8%E8%BD%BD%E5%AD%98%E5%82%A8%E4%B8%8E%E7%A1%AC%E4%BB%B6%E5%AF%86%E9%92%A5%E7%94%9F%E6%88%90) ）、公网 IPv6、抹机时间和苹果硬件证明 |
| `Wi-Fi SSID / BSSID` | 没定位权限和特殊 Entitlement 拿不到（个别第三方支付反欺诈 SDK 绑卡时还会试着调） | 用 `en0` 局域网网段与公网 IPv6 前缀做同网关联 |
| `dyld_debugger_notification` / `gdb_image_notifier` | 近几代系统的 `dyld` 已经删掉或改名了，按老名字找永远是 `0` | 改查 `P_TRACED` 、原始父进程号和线程硬件断点寄存器 |

* * *

## 二、硬件、系统状态和那几个关键的时间戳

单个硬件参数或者某一个时间戳肯定认不出具体哪台手机，但客户端一般都会把下面这三组基础字段采全，放到服务端跟机型规格表、时间差值一起做交叉核对。

### 2.1 处理器、内存与机型信息

| 采集项 | 怎么拿 / 系统接口 | 典型值示例 | 说明与风控用途 |
| --- | --- | --- | --- |
| 机型代号 | `sysctlbyname("hw.machine")` | `iPhone14,7` | 硬件基准型号，跟主板、核数、缓存、屏幕像素是一一绑定的 |
| 主板型号 | `sysctl(CTL_HW, HW_MODEL)` / `sysctlbyname("hw.model")` | `D27AP` | 协议伪造或简单改机时经常漏改，导致跟 `hw.machine` 对不上 |
| CPU 架构与物理核数 | 编译期宏 / `sysctlbyname("hw.physicalcpu")` | `ARM64E` / `6` | 物理核数按机型固定 |
| L1D / L2 缓存大小 | `sysctlbyname("hw.l1dcachesize")` / `"hw.l2cachesize"` | `64 KB` / `4 MB` | 不少改机插件只改机型名、忘了改缓存大小，一对表就穿帮 |
| 物理内存总量 | `NSProcessInfo.physicalMemory` | 约 `5.58 GB` 字节数（扣除了底层保留区，按 512 MiB 向上取整折回 `6 GB` / `8 GB` ） | 跟具体机型严格对应 |
| 进程内存上限与占用 | `task_info(TASK_VM_INFO)` | 可用配额字节与当前已用字节 | 看当前进程实际跑起来的内存开销是否正常 |
| 销售地区与监管型号 | 系统里的地区与监管型号属性（ `RegionCode` / `RegulatoryModelNumber` ） | `CH` / `A2884` （国行） | 用来核对是不是国行机器 |

### 2.2 屏幕、存储、电量与外设状态

| 采集项 | 怎么拿 / 系统接口 | 典型值示例 | 说明与风控用途 |
| --- | --- | --- | --- |
| 屏幕分辨率与显示放大 | `UIScreen.nativeBounds` （物理像素）、 `bounds * scale` （逻辑渲染像素）、 `scale` （倍率） | 物理 `1170×2532` 、逻辑 `390×844` 、倍率 `3` | 默认情况下 `390×3 = 1170` 、 `844×3 = 2532` ，两边相等；如果用户在「设置 → 显示与亮度 → 显示缩放」里开了「放大」模式，物理像素不变，但 `bounds * scale` 会缩水（比如变成 `960×2079` 再由系统拉伸铺满屏幕），一对比就能看出有没有开显示放大 |
| 屏幕亮度与系统音量 | `UIScreen.brightness` 、 `AVAudioSession.outputVolume` | `0.35` 、 `0.5` | 实时状态；机房批量跑任务的手机往往整排都是同一个固定亮度 |
| 磁盘总容量与可用余量 | `NSFileManager.attributesOfFileSystemForPath:` / `statfs` | 总量字节、可用字节（4096 整倍数）、已用百分比 | 每次上报都会重新读，手机正常用着的时候可用空间会一点点变；有些实现还会在初始化时先报个总容量哈希和低存储空间标记 |
| 电量与充电状态 | 打开 `batteryMonitoringEnabled` 后读 `batteryLevel` 、 `batteryState` | `85` （%）、 `0` 未充 / `1` 充着电或满电 | 插线跑脚本的机架设备常年满电且充电状态一直是 `1` |
| 音频输出与麦克风类型 | `AVAudioSession.currentRoute` / `availableInputs` | `0` 扬声器 / `1` 有线 / `2` 蓝牙 | 只看当前音频走哪路外设，不录音 |
| 系统权限状态 | 相机、麦克风、相册、通知、定位、ATT 状态查询 | `0` 未决定 / `1` 拒绝 / `2` 允许 | 只采授权状态码，不读具体内容 |
| 辅助功能开关 | `UIAccessibility` （VoiceOver、SwitchControl、AssistiveTouch 等） | 状态位图 | 辅助判断有没有开无障碍自动化控制 |

### 2.3 系统版本、语言时区与关键时间戳

| 采集项 | 怎么拿 / 系统接口 | 什么时候会变 | 说明与风控用途 |
| --- | --- | --- | --- |
| 系统版本号与系统文件时间 | `kern.osproductversion` 、 `UIDevice.systemVersion` 、 `/System/Library/CoreServices/SystemVersion.plist` 时间戳 | 系统升级前不变 | 核对上报的系统版本信息前前后后能不能对上 |
| 首选语言与时区 | `NSLocale.preferredLanguages` 、 `NSTimeZone` （时区名 + UTC 小时差） | 平时基本不变 | 配合网络出口地区看合不合理 |
| 本机时间与服务端时间差 | `gettimeofday` / `NSDate` 减去首条响应头里的 `Date` | 实时重算 | 查用户有没有手动改过系统时间（ [见下文 5.4](#54-%E7%94%A8%E5%93%8D%E5%BA%94%E5%A4%B4-date-%E6%9F%A5%E6%9C%AC%E6%9C%BA%E6%97%B6%E9%97%B4%E6%9C%89%E6%B2%A1%E6%9C%89%E8%A2%AB%E6%94%B9) ） |
| 墙上开机时刻（ `boottime` ） | `sysctl(CTL_KERN, KERN_BOOTTIME)` | 不重启手机就不变 | 精确到微秒，同一次开机周期里所有请求读出来的都一样 |
| 开机活跃运行秒数（ `uptime` ） | `NSProcessInfo.systemUptime` / `mach_absolute_time()` | 锁屏休眠就停表，亮屏接着走 | 拿墙上流逝时间减去它，就能算出手机开机后累计锁屏睡了多久（ [见下文 5.3](#53-%E7%94%A8%E5%8F%8C%E6%97%B6%E9%92%9F%E5%B7%AE%E5%80%BC%E7%AE%97%E6%89%8B%E6%9C%BA%E7%B4%AF%E8%AE%A1%E7%9D%A1%E4%BA%86%E5%A4%9A%E4%B9%85) ） |
| `/private/var` 创建时间 | 系统调用 `stat64("/private/var")` 的 `st_birthtimespec` | 删 App 重装、重启都不变 | 基本就是这台手机上次点「抹掉所有内容和设置」或刷机恢复完成的那一秒（ [见下文 5.1](#51-%E8%B0%83-stat64-%E8%AF%BB%E7%B3%BB%E7%BB%9F%E7%9B%AE%E5%BD%95%E6%8B%BF%E4%B8%8A%E6%AC%A1%E6%8A%B9%E6%9C%BA%E6%97%B6%E9%97%B4) ） |
| `/var/mobile` 创建时间 | 系统调用 `stat64("/var/mobile")` | 同系统版本都一样 | iOS 17 及之后等于系统镜像打包时间 |
| App 安装时间 | `_NSGetExecutablePath` + `stat64` 读主可执行文件创建时间 | 不删重装就不变 | 记下这次 App 安装落盘的秒数（ [见下文 5.1](#51-%E8%B0%83-stat64-%E8%AF%BB%E7%B3%BB%E7%BB%9F%E7%9B%AE%E5%BD%95%E6%8B%BF%E4%B8%8A%E6%AC%A1%E6%8A%B9%E6%9C%BA%E6%97%B6%E9%97%B4) ） |
| `dyld` 共享缓存偏移量 | 遍历 `_dyld_get_image_vmaddr_slide()` 取出现最多的值 | 不重启手机就不变 | 16 KB 对齐，拿来顶替现在读不到的 `bootid` 当本次开机 ID 用（ [见下文 5.2](#52-%E7%94%A8-dyld-%E5%85%B1%E4%BA%AB%E7%BC%93%E5%AD%98%E5%81%8F%E7%A7%BB%E6%9B%BF%E4%BB%A3-bootid) ） |
| 系统预热启动标记 | 读环境变量 `ActivePrewarm` 及启动到发包的间隔 | 单次进程 | 区分这次冷启动是人点图标打开的，还是 iOS 在后台预热拉起来的 |

* * *

## 三、五类不同保留周期的设备标识

自从有了 ATT 弹窗，用户只要点不跟踪， `IDFA` 就是一串全零；把同一个开发者账号下的 App 全删干净， `IDFV` 也会跟着换。所以现在客户端做设备识别，基本都是把五层不同寿命的标识叠在一起用：

| 层次  | 常见字段或载体 | 怎么拿 / 存在哪 | 卸载重装后 | 重启手机后 | 抹掉整机后 |
| --- | --- | --- | --- | --- | --- |
| 1\. 单次启动 | 进程随机 UUID、沙盒目录 UUID、 `dyld` 滑移量、模块基址 | `NSUUID` 、环境变量 `HOME` / `TMPDIR` 、 `_dyld_get_image_vmaddr_slide` | 变   | 变   | 变   |
| 2\. 单次安装 | 客户端自生成的本地 UUID（多处备份）、安装号、服务端发的 `device_id` 、 `IDFA` （点允许后） | 沙盒文件 + `NSUserDefaults` 、 `ASIdentifierManager` | 变   | 不变  | 变   |
| 3\. 同开发者应用组 | `IDFV` | `UIDevice.identifierForVendor` | 同开发者 App 全删才变，留一个就不变 | 不变  | 变   |
| 4\. 跨卸载保留 | Keychain 记录（设备 UUID、首次激活毫秒时间、风控令牌、ECDSA P-256 密钥对），外加 `/private/var` 抹机秒、同网公网 IPv6 稳定后缀 | `Security.framework` （ `SecItem*` ）、 `stat64` 、 `getifaddrs` | 不变（Keychain 若开了 `synchronizable` 还会跟着 iCloud 跨机走） | 不变  | 本地清空（开了 iCloud 同步的项登回同 Apple ID 可能会回来） |
| 5\. 跨抹机硬件级 | Apple `DeviceCheck` （苹果云端 2-bit）、Apple `App Attest` （硬件芯片证书与签名） | `DCDevice` 、 `DCAppAttestService` | 不变  | 不变  | `DeviceCheck` 的 2-bit 不变； `App Attest` 重新签硬件证书 |

* * *

## 四、这些东西在风控里怎么抓异常

知道了采什么，服务端判定的逻辑其实很实在：

-   **抓粗糙改机和假参数**：每代 iPhone 的机型、主板代号、核数、一二级缓存、物理内存和屏幕像素都是死搭档（比如 `iPhone14,7` 配的一定是 `D27AP` 、6 核、6 GB 内存、 `1170×2532` ）。不少老改机插件只 Hook 了 `hw.machine` ，忘了改 `hw.model` 或者缓存大小，服务端对一下机型表直接就露馅了。
-   **抓批量刷机养号机房**：正常人自己用的手机，上次抹机或激活大都是几个月甚至一两年前的事。如果服务端看到 `/private/var` 的创建秒比这次开机时间 `KERN_BOOTTIME` 只早了十几秒，紧接着几分钟内就开始走注册流程——说明这是一台刚抹完机、连一次重启都没经历过就立马干活的机器，成批出现基本就是刷机机房。
-   **抓 24 小时常亮的手机墙**：真人手机开机跑一天，夜里和揣兜里锁屏休眠的时间加起来少说也有几万秒。但卡在群控机架上一直亮着屏跑任务的机器， `(当前时间 - KERN_BOOTTIME)` 和 `systemUptime` 几乎贴着走，算出来的休眠时间接近 0；要是再配上一直插着电满电、屏幕亮度全天固定不变，很容易按批揪出来。
-   **抓静态抓包重放**：真机开着 App 跑几分钟，磁盘可用字节、 `uptime` 、电量都会有细微波动。要是有人抓了一包历史数据改个外层时间戳反复重发，连续好几包里磁盘余量和 `uptime` 一动不动，服务端很容易识别。
-   **卸载重装拉回老设备**：iOS 删 App 默认不会动 Keychain。客户端第一次跑的时候往 Keychain 里存一个设备 UUID、精确到毫秒的首次激活时间（不少业务还会顺带存下灰度分桶号和风控令牌），用户删掉重装一打开就能把老身份认回来。就算在越狱机上被人手动清了 Keychain，服务端还能靠 `/private/var` 抹机秒、机型、磁盘总字节数加上同网公网 IPv6 后缀把设备重新对上。
-   **防真机 Token 导出跑协议脚本**：灰产很喜欢拿几台真机先把注册和风控跑通，然后把合法的 `device_id` 和风控令牌导出来喂给服务器脚本并发调接口。防这个招数的标准做法是在客户端首次启动时，直接在本地硬件芯片里生成一对 **ECDSA P-256 密钥对** （ [见下文 5.6](#56-keychain-%E8%B7%A8%E5%8D%B8%E8%BD%BD%E5%AD%98%E5%82%A8%E4%B8%8E%E7%A1%AC%E4%BB%B6%E5%AF%86%E9%92%A5%E7%94%9F%E6%88%90) ），把公钥报给服务端跟这枚设备令牌绑死。后面遇到登录、改密、发帖、领券这些关键请求，必须拿本机私钥对请求参数摘要签个名——脚本光偷走令牌、拿不到芯片里的私钥，照样发不出合法请求。

* * *

## 五、采集与存储代码怎么写

### 5.1 调 stat64 读系统目录拿上次抹机时间

直接调高层的 `NSFileManager` 或者 `libc` 的 `stat` 太容易被各种 Hook 插件拦住改返回值了，所以端上一般直接走系统调用号 `338` （ `SYS_stat64` ）去拿 `/private/var` 和主二进制的创建时间。

```c
#include <sys/stat.h>
#include <sys/syscall.h>
#include <mach-o/dyld.h>
#include <limits.h>

typedef struct {
    int64_t factory_reset_sec; // /private/var 创建时间 ≈ 上次抹机秒
    int64_t os_image_sec;      // /var/mobile 创建时间 (iOS 17+ ≈ 系统镜像构建时间)
    int64_t app_install_sec;   // App 主二进制创建时间 ≈ 本次安装秒
} fs_time_anchors_t;

// 注：direct_syscall 为直接发起系统调用的封装，避免走 libc 导出函数被拦
void collect_fs_time_anchors(fs_time_anchors_t *out) {
    struct stat64 st = {0};

    if (direct_syscall(SYS_stat64, "/private/var", &st) == 0) {
        out->factory_reset_sec = st.st_birthtimespec.tv_sec;
    }

    if (direct_syscall(SYS_stat64, "/var/mobile", &st) == 0) {
        out->os_image_sec = st.st_birthtimespec.tv_sec;
    }

    char exec_path[PATH_MAX] = {0};
    uint32_t size = sizeof(exec_path);
    if (_NSGetExecutablePath(exec_path, &size) == 0 &&
        direct_syscall(SYS_stat64, exec_path, &st) == 0) {
        out->app_install_sec = st.st_birthtimespec.tv_sec;
    }
}
```

### 5.2 用 dyld 共享缓存偏移替代 bootid

进程里加载的动态库绝大多数都来自系统共享缓存，它们共用同一个 ASLR `slide` 。直接遍历一遍所有镜像，挑出出现次数最多的那个非零偏移量就行。

```c
#include <mach-o/dyld.h>
#include <stdint.h>

intptr_t get_shared_cache_aslr_slide(void) {
    uint32_t count = _dyld_image_count();
    if (count == 0) return 0;

    intptr_t best_slide = 0;
    int best_votes = 0;

    for (uint32_t i = 0; i < count; i++) {
        intptr_t s = _dyld_get_image_vmaddr_slide(i);
        if (s == 0) continue;

        int votes = 0;
        for (uint32_t j = i; j < count; j++) {
            if (_dyld_get_image_vmaddr_slide(j) == s) votes++;
        }
        if (votes > best_votes) {
            best_votes = votes;
            best_slide = s;
        }
    }
    return best_slide; // 16 KB (0x4000) 对齐，不重启手机就一直不变
}
```

### 5.3 用双时钟差值算手机累计睡了多久

一边用 `sysctl` 取墙上开机时间，一边用 `systemUptime` 取不含休眠的运行秒数，算出来的差值就是开机后累计锁屏休眠的时间。

```objc
#include <sys/sysctl.h>

typedef struct {
    double boot_wall_sec; // 墙上开机时刻
    double awake_sec;     // 开机后累计清醒秒数（休眠不计）
    double sleep_sec;     // 算出来的累计休眠秒数
} boot_sleep_profile_t;

void collect_boot_and_sleep_profile(boot_sleep_profile_t *out) {
    struct timeval boottv = {0};
    size_t len = sizeof(boottv);
    int mib[2] = {CTL_KERN, KERN_BOOTTIME};
    sysctl(mib, 2, &boottv, &len, NULL, 0);

    double now_wall  = [[NSDate date] timeIntervalSince1970];
    double boot_wall = boottv.tv_sec + boottv.tv_usec / 1e6;
    double awake_sec = [[NSProcessInfo processInfo] systemUptime];

    out->boot_wall_sec = boot_wall;
    out->awake_sec     = awake_sec;
    out->sleep_sec     = (now_wall - boot_wall) - awake_sec;
}
```

### 5.4 用响应头 Date 查本机时间有没有被改

每次启动（以及从后台切回前台的时候）拿第一条服务端响应头里的 `Date` 跟手机本地时钟比一下，存个秒级偏差值，后面组包带上就行。

```objc
static volatile int64_t g_clock_skew_sec = 0; // 服务端秒 - 本机秒
static volatile BOOL    g_skew_measured  = NO;

void sec_reset_clock_skew_on_foreground(void) {
    g_skew_measured = NO; // 回前台时重置，重新测一次
}

void sec_on_http_response_headers(NSDictionary *headers) {
    if (g_skew_measured) return;
    NSString *dateStr = headers[@"Date"] ?: headers[@"date"];
    if (dateStr.length == 0) return;

    NSDate *serverDate = parse_rfc7231_http_date(dateStr);
    if (serverDate) {
        int64_t serverSec = (int64_t)[serverDate timeIntervalSince1970];
        int64_t localSec  = (int64_t)[[NSDate date] timeIntervalSince1970];
        g_clock_skew_sec  = serverSec - localSec;
        g_skew_measured   = YES;
    }
}
```

### 5.5 本地标识存三份、读的时候按多数投票

把本地生成的安装 UUID 只放一个地方太容易被清理工具抹掉了。一般会在 `NSUserDefaults` 、 `Library` 、 `Caches` 下各藏一份，读的时候三取二，顺带把丢了或不一致的那份补写回去。

```objc
static NSString *read_slot_file(NSString *path);
static void      write_slot_file(NSString *path, NSString *val);

NSString *sec_read_redundant_id(NSString *key) {
    NSString *v1 = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    NSString *v2 = read_slot_file(slot_path_in_library(key));
    NSString *v3 = read_slot_file(slot_path_in_caches(key));

    NSString *winner = nil;
    if (v1.length && ([v1 isEqualToString:v2] || [v1 isEqualToString:v3])) {
        winner = v1;
    } else if (v2.length && [v2 isEqualToString:v3]) {
        winner = v2;
    } else {
        winner = v1.length ? v1 : (v2.length ? v2 : v3);
    }

    // 哪份丢了或对不上就按多数票写回去
    if (winner.length) {
        if (![winner isEqualToString:v1]) [[NSUserDefaults standardUserDefaults] setObject:winner forKey:key];
        if (![winner isEqualToString:v2]) write_slot_file(slot_path_in_library(key), winner);
        if (![winner isEqualToString:v3]) write_slot_file(slot_path_in_caches(key), winner);
    }
    return winner;
}
```

### 5.6 Keychain 跨卸载存储与硬件密钥生成

第一段往 Keychain 里记下首次激活的毫秒时间，删 App 重装还在；第二段直接在硬件芯片（Secure Enclave）里生成不可导出的 ECDSA P-256 密钥对，用来把设备令牌死死绑在这台真机上。

```objc
#import <Security/Security.h>

// 1. 跨卸载保留的首次激活毫秒时间
int64_t sec_get_or_create_first_launch_ms(NSString *service, NSString *account) {
    NSDictionary *query = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: service,
        (__bridge id)kSecAttrAccount: account,
        (__bridge id)kSecReturnData: @YES,
    };
    CFTypeRef dataRef = NULL;
    if (SecItemCopyMatching((__bridge CFDictionaryRef)query, &dataRef) == errSecSuccess && dataRef) {
        NSString *s = [[NSString alloc] initWithData:(__bridge_transfer NSData *)dataRef
                                            encoding:NSUTF8StringEncoding];
        return [s longLongValue]; // 重装后直接读回老的毫秒值
    }

    int64_t nowMs = (int64_t)([[NSDate date] timeIntervalSince1970] * 1000.0);
    NSData *payload = [[NSString stringWithFormat:@"%lld", nowMs] dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *add = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: service,
        (__bridge id)kSecAttrAccount: account,
        (__bridge id)kSecAttrAccessible: (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        (__bridge id)kSecValueData: payload,
    };
    SecItemAdd((__bridge CFDictionaryRef)add, NULL);
    return nowMs;
}

// 2. 在硬件 Secure Enclave 里创建不可导出的 ECDSA P-256 密钥对
SecKeyRef sec_create_hardware_bound_p256_key(NSData *keyTag) {
    SecAccessControlRef ac = SecAccessControlCreateWithFlags(
        kCFAllocatorDefault,
        kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        kSecAccessControlPrivateKeyUsage,
        NULL
    );
    NSDictionary *attrs = @{
        (__bridge id)kSecAttrKeyType: (__bridge id)kSecAttrKeyTypeECSECPrimeRandom,
        (__bridge id)kSecAttrKeySizeInBits: @256,
        (__bridge id)kSecAttrTokenID: (__bridge id)kSecAttrTokenIDSecureEnclave, // 私钥进硬件芯片，导不出来
        (__bridge id)kSecPrivateKeyAttrs: @{
            (__bridge id)kSecAttrIsPermanent: @YES,
            (__bridge id)kSecAttrApplicationTag: keyTag,
            (__bridge id)kSecAttrAccessControl: (__bridge id)ac,
        },
    };
    CFErrorRef err = NULL;
    SecKeyRef privKey = SecKeyCreateRandomKey((__bridge CFDictionaryRef)attrs, &err);
    if (ac) CFRelease(ac);
    return privKey;
}
```
