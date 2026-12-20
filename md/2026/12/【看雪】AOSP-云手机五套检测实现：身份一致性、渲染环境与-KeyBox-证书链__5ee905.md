---
title: 【看雪】AOSP 云手机五套检测实现：身份一致性、渲染环境与 KeyBox 证书链
source: https://bbs.kanxue.com/thread-293954.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-20T14:17:46+08:00
trace_id: 71b4ff10-3254-4946-8f6c-e45ec6cec280
content_hash: 0e61ee4c10b1d860d6dc6815bf16fb228423b0d6601406a2a42576eec104ab5a
status: synced
tags:
  - 看雪
  - 设备指纹
  - KeyBox
series: null
feed_source: 看雪·Android安全
ai_summary: 要让 AOSP Cuttlefish 同时通过五套检测，关键是让构建期属性、bootconfig、bionic 拦截、SELinux CIL、Vulkan ICD 与 KeyBox 证书链在同一台“raven”上自洽，而不是靠单个 hook。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43c75244-d011-81e4-8b3e-fa01ac25f399
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 要让 AOSP Cuttlefish 同时通过五套检测，关键是让构建期属性、bootconfig、bionic 拦截、SELinux CIL、Vulkan ICD 与 KeyBox 证书链在同一台“raven”上自洽，而不是靠单个 hook。
> 
> - **身份必须构建期固定：** `android.os.Build` 在 zygote 预加载，运行时 setprop 无效，需在 product 层覆盖整套 `ro.build.*`、`ro.product.*` 并固定 BUILD_USERNAME/HOSTNAME/NUMBER/DATETIME，且 `security_patch` 不会由 fingerprint 推导。
> - **app 侧二次取证：** bionic 对 app uid（≥10000）把 `ro.hardware*`、`ro.board.platform=vsoc_arm64` 改写为 raven/gs101/mali；对 qemu/goldfish 路径返回 `ENOENT`，对 `/proc/bootconfig`、`cmdline` 等做等长替换后经 memfd 返回；同时过滤 `goldfish_battery.ko`、改名 Vulkan ICD 为 `vulkan.raven.so`。
> - **execmem 关联项：** 把 SwiftShader 放到宿主侧（客机仅 ANGLE），避免最终 CIL 出现 `allow system_server self (process (execmem))` 这条 Hunter 命中路径；硬件档 gfxstream 会暴露 Mali 渲染器，不能用于验收。
> - **KeyBox 只改用户态证据：** keystore2 用内置 KeyBox 私钥重签叶子证书接 Google 根，等长改写 RootOfTrust（locked/Verified、verifiedBootKey 用自有 AVB 公钥 SHA-256），并按包名 allowlist 定向处理，失败回退真实链；不改变真实 bootloader/TEE。
> - **时序与冷启动：** Duck 报 TEE 时序是因 RKPD 走网络（中位 967ms vs 11ms，比值 86.8），对检测器 UID 跳过 RKPD 后转 CLEAR；所有改动需关 resume 冷启动验证，且不能以 shell uid 或镜像 md5 作为判据。

公众号：R逆向

> 被测环境：Android 15（BP1A.250505.005）aarch64（ARM 64 位）Cuttlefish（Android 官方虚拟设备），宿主为 ROCK 5T / Debian 12 / KVM（Linux 虚拟化），客户机使用独立 GKI（Generic Kernel Image，通用内核镜像）6.6 内核。下面的“通过”仅指 Hunter、Sentry、Duck Detector、KeyAttestation、Native Test 在本地跑出的结果，截图对应 2026-09-19 的镜像。

五套检测并没有一个共同的“总开关”。它们从不同层取证：Java 侧读取 zygote（Android 派生应用进程的父进程）缓存的 `Build` ，native 侧读 Android property service 与 bionic（Android 的 C 运行库），内核侧看 `/proc` 、 `/sys/module` ，渲染层看 GL/Vulkan，安全模块看最终 SELinux CIL（编译后的策略中间语言）和 KeyMint 硬件密钥服务返回的证书链，Duck 还会测证书调用耗时。通过检测的关键不是加一个 hook，而是让这些读取面对同一台 `raven` 给出自洽结果。

```
构建期 Build / product props ─┐
bootconfig / kernel modules ──┤
app-uid property view ────────┼──> 一致的 Pixel 6 Pro / raven 身份
SELinux CIL / Vulkan ICD ─────┤
GL_RENDERER / sensor name ────┘

KeyMint → KeyBox 重签 → RootOfTrust 对齐 → Google 根 + locked
```

## 一、设备身份：为什么要改构建期，而不是运行时 setprop

`android.os.Build` 在 zygote 预加载，应用进程启动后直接继承这份缓存。App 读到的 `Build.FINGERPRINT` 不会经过运行时设置的 libc getter，所以只在运行时改 `__system_property_get` 或 `ro.*` 不够；必须在镜像构建时生成正确的属性。

产品 overlay（product make target）使用 `aosp_cf_arm64_raven` ，保留公共 aarch64 Cuttlefish 设备树，但把品牌、型号、设备和指纹固定到 Pixel 6 Pro / raven。 `PRODUCT_DEVICE` 仍写 `cf_arm64` ，因为这个变量用于挂本目录的 BoardConfig/sepolicy；对 app 可见的 `ro.product.device` 会由后面的 product 属性改成 `raven` ：

```go
PRODUCT_NAME := aosp_cf_arm64_raven
PRODUCT_DEVICE := cf_arm64
PRODUCT_BRAND := google
PRODUCT_MANUFACTURER := Google
PRODUCT_MODEL := Pixel 6 Pro
PRODUCT_DEFAULT_DEV_CERTIFICATE := device/radxa/rock5t/certs/releasekey

CF_ARM64_RAVEN_FINGERPRINT := google/raven/raven:15/BP1A.250505.005/13360847:user/release-keys
BUILD_FINGERPRINT := $(CF_ARM64_RAVEN_FINGERPRINT)
```

这里有两个容易漏掉的层次：

-   `BUILD_FINGERPRINT` 负责各分区的 `ro.<partition>.build.fingerprint` 。
-   主 `ro.build.fingerprint` 由 init 使用 `ro.product.*` 、 `ro.build.type/tags` 组合生成，所以还要在 product 分区覆盖完整属性组。

最终产品属性设置如下：

```
PRODUCT_PRODUCT_PROPERTIES += \
    ro.build.fingerprint=google/raven/raven:15/BP1A.250505.005/13360847:user/release-keys \
    ro.build.id=BP1A.250505.005 \
    ro.build.display.id=BP1A.250505.005 \
    ro.build.version.security_patch=2026-09-05 \
    ro.build.flavor=raven-user ro.build.type=user ro.build.tags=release-keys \
    ro.product.name=raven ro.product.device=raven \
    ro.product.system.name=raven ro.product.vendor.name=raven \
    ro.product.vendor.device=raven ro.product.odm.name=raven ro.product.odm.device=raven
```

构建环境同时固定 `BUILD_USERNAME` 、 `BUILD_HOSTNAME` 、 `BUILD_NUMBER` 、 `BUILD_DATETIME` ，取值要与目标 fingerprint 对应的 build ID 保持一致，避免 `Build.DATE/HOST/ID` 出现另一套来源。不要在 vendor 分区重复声明已经被 Cuttlefish 声明的 `ro.*` ：同一个键出现两套声明会因 sysprop uniqueness 直接编译失败。 `ro.build.version.security_patch` 是独立属性，不由 fingerprint 或 build date 自动推导。

结果是：Hunter 的 DeviceBaseInfo 和 `getprop` 看到 `Pixel 6 Pro / raven / BP1A.250505.005 / 2026-09-05` ，而不再是 `aosp_cf_arm64_phone` 或 test 构建。

## 二、二次取证：清掉 Java 属性之外的模拟器线索

Java 属性只是第一层。下表中的 `goldfish` 、 `ranchu` 是 AOSP 模拟器驱动/渲染器代号， `vsoc_arm64` 是 Cuttlefish 的虚拟平台名。这些面如果暴露 Cuttlefish、goldfish、ranchu 或测试权限，即使指纹完全正确，Hunter 仍会报模拟器风险。

| 读取面 | 原始信号 | 实现修改 | 最终状态 |
| --- | --- | --- | --- |
| bootconfig | `androidboot.hardware=cutf_cvm` | 在 `BoardConfig.mk` 过滤原值并写入 `androidboot.hardware=raven` | `/proc/bootconfig` 与 property 一致 |
| app 侧 raw property | `ro.hardware*` 、 `ro.board.platform=vsoc_arm64` 、 `ro.hardware.egl=emulation` 、 `ro.hardware.hwcomposer/audio=ranchu/goldfish` 、build device/description、序列号 | `cf_app_hide.h` 对 app uid（应用进程的用户 ID，普通应用通常 ≥10000）改写为 `raven` / `gs101` / `mali` / `0` 等固定值；系统服务保留真值 | HAL（硬件抽象层）/init 正常，app 看不到 Cuttlefish 命名 |
| 文件与 `/proc` 读结果 | `qemu_pipe` 、 `goldfish_pipe` 、 `/qemud` 等路径； `/proc/cmdline` 、 `/proc/bootconfig` 、 `/proc/cpuinfo` 、 `/proc/tty/drivers` 中的 Cuttlefish 字段 | `bionic` 的 `open()/stat()` 对 qemu/goldfish 路径返回 `ENOENT` （路径不存在）；对上述只读文件先读入内存，再做等长替换（如 `cutf_cvm→raven` 、 `cuttlefish→gs101` 、 `goldfish→generic` 、 `vsoc_arm64→raven` 、 `orange→green` 、 `unlocked→locked` ），通过内存文件描述符 memfd 返回 | app 的路径和 `/proc` 读结果也不再出现原线索 |
| 电池模块 | `/sys/module/goldfish_battery` | 从 `BOARD_VENDOR_KERNEL_MODULES` 过滤 `goldfish_battery.ko` | 模块不再加载；通信所需的 `goldfish_pipe/sync/address_space` 保留 |
| Vulkan ICD（驱动入口） | 映射里出现 `vulkan.ranchu.so` | mesa3d 补丁把 gfxstream ICD 安装为 `vulkan.raven.so` ，并设置 `androidboot.hardware.vulkan=raven` | Duck 不再命中 ranchu ICD |
| SELinux | `shell/dumpstate → su` 等 transition | 删除 adbd/init 与 shell/dumpstate 的 su transition | 以最终 `plat_sepolicy.cil` 为准 |
| 传感器 / JIT（即时编译） | 合成传感器 vendor 名、ART 的 JIT 缓存路径 | sensor vendor 改为 `Google` ，缓存隔离目录改名为 `raven` | 减少模拟器特征 |

这里的过滤虽然编译进 Android C 库 bionic、没有外部注入，但它仍是 app-uid 范围内的运行时读写拦截，并不是纯静态属性替换。 `adb shell` 的 uid 不在 app 范围，仍可能看到原始值；验证时必须从真实 app 进程同时读 Java `Build` 、libc property、路径和 `/proc/bootconfig` ，不能拿 shell 输出当最终结果。

### GPU 与 execmem 是 Hunter 的关键关联项

验收镜像使用 `gfxstream_guest_angle_host_swiftshader` ：客机只跑 ANGLE（把 OpenGL ES 转到 Vulkan 的图形兼容层），SwiftShader（CPU 软件渲染器）放在宿主侧。这不是单纯为了掩盖 `GL_RENDERER` 。软件 GPU 若留在客机，需要给 `system_server` 开放匿名可执行映射，最终 CIL 会出现 `allow system_server self (process (execmem))` ，正好落入 Hunter 的模拟器检测路径。

把 SwiftShader 移到宿主后，客机不需要该权限，GL_RENDERER 也不再暴露 `Android Emulator` 或 Mali。最终验收以 CIL 中不存在对应 execmem 规则、运行时 renderer 为 `ANGLE/SwiftShader` 为准。硬件档 `gfxstream` 会暴露 `Android Emulator OpenGL ES Translator (Mali-G610)` ，只适合开发调试，不应拿它参加这轮验收。

## 三、KeyAttestation：证书链为什么能显示 Google 根且保持 locked

这部分最需要区分“真实安全能力”和“用户态可见结果”。KeyBox 是证书链及对应私钥材料；实现并不改变真实 bootloader/TEE（可信执行环境），而是在 keystore2（Android 密钥服务）生成密钥时接管 KeyMint 返回的证书链：

1.  用内置 KeyBox 的私钥重签 App 叶子证书，接上 KeyBox 的三级链，直到 Google 根证书。
2.  等长原地改写 RootOfTrust（认证记录中的启动状态结构）： `deviceLocked=TRUE` 、 `verifiedBootState=Verified` 。
3.  把 `verifiedBootKey` 改为自有 AVB（Android Verified Boot）公钥的 SHA-256，把 `verifiedBootHash` 对齐 `ro.boot.vbmeta.digest` ，避免“已锁定但 AVB 字段全 0”的矛盾。
4.  init 侧对齐 `verifiedbootstate=green` 、 `vbmeta.device_state=locked` 、 `flash.locked=1` 。这个修改会影响 adbd 原有的 unlocked 判断，因此 `daemon/main.cpp` 改为优先读取 `ro.adb.secure` ，否则故意切到 green 后会重新要求 ADB（Android Debug Bridge，调试桥）授权。
5.  按 UID 对应的包名定向处理，不全局替换，也不读 keystore 无法访问的 `/data/system/packages.list` 。
6.  任意一步失败回退真实链，避免把 keystore 弄崩。

KeyBox 配置位于 `/system_ext/etc/security/attestation_keybox.{xml,conf}` ，额外目标清单是 `device/radxa/cf_arm64/cf_arm64_keybox_targets.conf` 。目标包名为 `com.zhenxi.hunter` 、 `anti.rusda` 、 `com.eltavine.duckdetector` 、 `io.github.vvb2060.keyattestation` 、 `icu.nullptr.nativetest` ；少一个就会让对应 App 拿到真实解锁链。清单本质上是 allowlist：名单外应用会看到真实解锁状态，不能把这个结果理解成“整机所有应用都被认证”。

产品层还单独设置 `PRODUCT_NAME_FOR_ATTESTATION=raven` 、 `PRODUCT_DEVICE_FOR_ATTESTATION=raven` 、 `PRODUCT_BRAND_FOR_ATTESTATION=google` 、 `PRODUCT_MODEL_FOR_ATTESTATION=Pixel 6 Pro` 、 `PRODUCT_MANUFACTURER_FOR_ATTESTATION=Google` ，使证书字段和 product 属性不会退回 `cf_arm64` 。

另外， `remote_provisioning.tee.rkp_only` 要设为 `0` 。默认值 `1` 会让设备在无网时等待 RKPD（Remote Key Provisioning Daemon），KeyBox 链还没接管就已经失败；这是已声明的 `ro.*` ，运行时 `setprop` 无效，必须在产品层设置。

## 四、Duck 的 TEE 时序为什么单独处理

只把证书链换掉，Duck 仍可能报 `[DANGER] TEE · TIMING_DETECTED` 。原始报告数据是：

-   `medianRkpPath=967.770ms`
-   `medianAttestKeyPath=11.148ms`
-   比值 `86.812` ，差值 `956.622ms`
-   判据： `delta ≥ 120ms && delta ≥ 3 × MAD` （中位绝对偏差），样本 12 对

根因是 RKPD 请求走远端网络，响应慢或失败；本地 ATTEST_KEY（本地证明密钥路径）则几乎立刻返回。在 `keystore2/src/remote_provisioning.rs` 对检测器 UID 跳过 RKPD 后，两个路径不再出现数量级差异，日志会显示 `keybox_spoof: skip RKPD for uid ...`。GMS（Google Mobile Services，Google 移动服务）/Play 商店进程仍保留真实 RKP（Remote Key Provisioning）路径，不是把所有 App 的远程证明都禁掉。

修完后 Duck 的 TEE 从 Danger 变为 `[✔ CLEAR]` ，但总体仍显示 Warning；警告项是 `persist.sys.usb.config=adb` ，属于 ADB 调试状态，不是模拟器特征。

## 五、五套检测分别如何通过

统一验收条件是：Hunter、Sentry、Duck 以“无异常/Danger”为主，KeyAttestation 看证书链和 locked，Native Test 必须看屏幕上的 `Normal` ；隐身 GPU 档与验收数据不能混用。

### Hunter：107 项，高风险 0

Hunter 没有找到模拟器高危项，原因是前面几条链路同时消失：Java `Build` 与 raw property 为 raven； `/proc/bootconfig` 不再声明 `cutf_cvm` ； `goldfish_battery` 未加载；最终 CIL 没有 guest SwiftShader 带来的 `execmem` ；Vulkan 与传感器特征被替换。报告显示检测 107 项、高风险 0、未评估 3、超时 1，DeviceBaseInfo 为 Pixel 6 Pro + raven 指纹。

![Hunter：107 项，高风险 0](https://bbs.kanxue.com/elink@a93K9s2c8@1M7s2y4Q4x3@1q4Q4x3V1k6Q4x3V1k6K6N6r3q4@1K9h3y4Q4x3X3g2V1k6h3y4J5P5i4m8@1K9s2g2T1i4K6u0W2j5$3&6Q4x3V1k6H3M7X3!0V1i4K6u0r3j5i4u0@1K9h3y4D9k6i4y4Q4x3V1k6T1x3h3f1$3x3K6j5J5x3e0j5@1k6h3t1%4j5K6N6U0y4K6y4W2k6X3g2W2y4U0j5I4y4U0t1K6j5e0j5&6x3#2\)9J5k6i4m8F1k6H3%60.%60.)

### Sentry：Security score 100

Sentry 没有需要单独处理的新信号：它读取的 `Build` 、property、内核模块和 SELinux 证据已由前两节统一。Security score 为 100，Warnings & Anomalies 只剩 `ADB Debug` ；这个调试状态不触发它的失败条件。

![Sentry：Security score 100，仅 ADB Debug](https://bbs.kanxue.com/elink@adaK9s2c8@1M7s2y4Q4x3@1q4Q4x3V1k6Q4x3V1k6K6N6r3q4@1K9h3y4Q4x3X3g2V1k6h3y4J5P5i4m8@1K9s2g2T1i4K6u0W2j5$3&6Q4x3V1k6H3M7X3!0V1i4K6u0r3j5i4u0@1K9h3y4D9k6i4y4Q4x3V1k6S2k6o6f1H3j5U0V1#2x3e0R3%4j5$3f1@1y4$3c8S2z5e0y4U0x3e0q4S2z5e0f1^5y4U0c8W2k6U0t1@1y4q4\)9J5k6i4m8F1k6H3%60.%60.)

### Duck：Danger 0，TEE CLEAR

Duck 总体显示 Warning，但导出报告为 Danger 0、Warning 1、Ready 15、Pending 0；唯一警告是 ADB 属性。TEE 已由前述 RKPD 跳转处理变为 CLEAR，Vulkan 也不再暴露 `vulkan.ranchu.so` 。

![Duck：Warning，但 Danger 0，TEE CLEAR](https://bbs.kanxue.com/elink@645K9s2c8@1M7s2y4Q4x3@1q4Q4x3V1k6Q4x3V1k6K6N6r3q4@1K9h3y4Q4x3X3g2V1k6h3y4J5P5i4m8@1K9s2g2T1i4K6u0W2j5$3&6Q4x3V1k6H3M7X3!0V1i4K6u0r3j5i4u0@1K9h3y4D9k6i4y4Q4x3V1j5#2k6U0f1H3j5$3j5K6y4K6l9#2j5U0l9$3x3$3j5%4j5$3f1@1y4o6t1@1k6e0x3%4z5r3t1H3x3r3g2S2y4g2\)9J5k6i4m8F1k6H3%60.%60.)

### KeyAttestation：Google 硬件认证根 + locked

App 看到的是重签后的证书链：Google 硬件认证根、Bootloader locked、TEE 证书链可见。它证明的是当前 keystore 返回链与启动状态自洽， **不证明设备拥有真实 KeyMint TEE**，也不等于能通过服务端 Play Integrity 的硬件证明。

![KeyAttestation：Google 硬件认证根与 locked](https://bbs.kanxue.com/elink@2e9K9s2c8@1M7s2y4Q4x3@1q4Q4x3V1k6Q4x3V1k6K6N6r3q4@1K9h3y4Q4x3X3g2V1k6h3y4J5P5i4m8@1K9s2g2T1i4K6u0W2j5$3&6Q4x3V1k6H3M7X3!0V1i4K6u0r3j5i4u0@1K9h3y4D9k6i4y4Q4x3V1k6V1y4X3k6W2z5h3k6W2j5X3f1&6x3e0f1H3x3$3x3I4y4h3k6V1x3o6l9I4y4r3t1^5x3h3j5@1z5o6N6V1j5W2\)9J5k6i4m8F1k6H3%60.%60.)

### Native Test：屏幕结果为 Normal

Native Test 的结论必须看屏幕，因为结果字由 OpenGL 渲染， `uiautomator dump` 经常抓不到真实状态。测试前确认 `icu.nullptr.nativetest` 在 KeyBox 目标清单里；屏幕显示 `Mean Minotaur -30- / Normal` ，才符合验收要求。

![Native Test：屏幕 OpenGL 结果字为 Normal](https://bbs.kanxue.com/elink@640K9s2c8@1M7s2y4Q4x3@1q4Q4x3V1k6Q4x3V1k6K6N6r3q4@1K9h3y4Q4x3X3g2V1k6h3y4J5P5i4m8@1K9s2g2T1i4K6u0W2j5$3&6Q4x3V1k6H3M7X3!0V1i4K6u0r3j5i4u0@1K9h3y4D9k6i4y4Q4x3V1j5J5z5o6S2W2x3K6k6S2k6r3j5^5k6U0t1H3x3o6p5#2x3r3u0V1y4$3p5J5j5h3t1I4x3U0p5$3x3U0f1J5y4W2\)9J5k6i4m8F1k6H3%60.%60.)

## 六、必须冷启动，否则你改的不是最终镜像

这类修改落在 `system` 、framework、bionic、sepolicy 或产品属性，不能靠运行时 `setprop` 完成。Cuttlefish 如果以 `resume=true` 从旧 userdata 快照恢复，会继续使用旧的 `system.img` ；现象是编译、部署、重启都完成了，但 app 里仍是旧值。验证新镜像必须关闭 resume 冷启动，并通过镜像中的新字符串/符号或最终 CIL 判断，不能只比较镜像 md5；镜像会 strip，md5 不同不代表代码生效。

冷启动会清 userdata，侧载的检测 App 需要重新安装。Hunter 不要作为系统应用安装；它依赖 native 库和完整性校验，系统应用安装方式可能破坏这两项。直接安装到 `/data` 后再跑验收。

## 七、这套实现的边界

-   **本地检测通过不等于服务端认证通过。** KeyBox 重签和 RootOfTrust 对齐只改变用户态可见证据；真实 bootloader/TEE 没被修改，不能把结果外推到 Play Integrity 的 STRONG（设备完整性硬件认证等级）。
-   **KeyBox 目标是 allowlist。** 名单外应用看到真实解锁链；这是“让哪些调用者得到一致答复”的选择。
-   **仍有可观察痕迹。** `goldfish_pipe/sync/address_space` 为主机通信保留， `ro.hardware.virtual_device=1` 仍存在；bionic 只过滤 app uid 走 libc 的读取，裸 syscall 或 native 直读可能绕过；SELinux 只删除了已确认的高风险规则。
-   **客户机内核是预编译 GKI 6.6 + virtual-device 模块。** 当前验证不是自编译内核结果；若改内核，需重做 GKI 构建和全部检测。
-   **截图是时点证据，不是永久证书。** 本文结论严格绑定 2026-09-19 的镜像和对应 App 版本。2026-09-29 复测时，Hunter、KeyAttestation、Native Test 仍通过；Duck 卡在协议页、Sentry 未渲染文字，这两项没有产生可比结果。复现时应重新安装并重跑五套，不能把旧截图当成当前环境的证明。
-   **没有外部注入或 zygote hook。** 改动会编进镜像，但 bionic 中存在 app-uid 级别的运行时属性/路径过滤和 `/proc` 读结果替换；因此“没有动态注入”不等于“完全没有运行时拦截”。若再叠加 Java/JNI/libc hook，Hunter 的耗时判定和进程稳定性都要重新验证。

## 核心改动索引

| 部位  | 作用  |
| --- | --- |
| `aosp_cf_arm64_raven.mk` | Pixel 6 Pro 产品身份、完整 fingerprint、releasekey、KeyBox 与 Native Test 配置 |
| `BoardConfig.mk` | bootconfig 改为 raven、过滤 `goldfish_battery` 、挂 overlay sepolicy |
| `bionic/libc/private/cf_app_hide.h` | app uid 的 qemu/cutf_cvm 属性隐藏 |
| `frameworks/native` | 合成传感器 vendor 改为 Google |
| `external/mesa3d` + Cuttlefish | gfxstream Vulkan ICD 改为 `vulkan.raven` ，写入对应 bootconfig |
| `system/security/keystore2/src/keybox_spoof.rs` | KeyBox 链重签、RootOfTrust 对齐、按 UID 定向 |
| `system/security/keystore2/src/remote_provisioning.rs` | 对检测器 UID 跳过 RKPD，消除 TEE 时序差 |
| `packages/modules/adb/daemon/main.cpp` | 解锁状态属性对齐后，避免 adbd 误判授权状态 |
