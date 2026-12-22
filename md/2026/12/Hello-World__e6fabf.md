---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/19839463
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:35:09+08:00
trace_id: eb2247d6-dea8-4c29-a983-aa3abc310ff6
content_hash: f874cfe3c3700e1449471d33f2f752b509aa8dbfb67eef30f857a0d3d851ac0a
status: synced
tags:
  - 风控对抗
  - 设备指纹
series: null
feed_source: xtyuns·Android逆向/JSVMP
ai_summary: 一个风控 SDK 的环境检测逻辑通过三部分判定：检查可疑包（root 或群控脚本类应用）、设备指纹属性是否命中黑名单，以及是否存在 x86 翻译层；命中后返回分级风险码。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-811d-bb0e-e2d6d29d236d
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一个风控 SDK 的环境检测逻辑通过三部分判定：检查可疑包（root 或群控脚本类应用）、设备指纹属性是否命中黑名单，以及是否存在 x86 翻译层；命中后返回分级风险码。
> 
> - **风险包名清单：** 逐一对 30 余个包名调用 `getPackageInfo` 进行探测，范围覆盖 root 类包（Magisk、KernelSU、APatch、SuperSU、KingRoot 等）、自动化与群控类包（AutoJS、按键精灵、触摸精灵、自动点击器、Appium/uiautomator、STF），以及 xposed 检测工具。
> - **设备属性采集：** 读取 30 余项 `ro.*` 与 `gsm.version.baseband` 系统属性，包括 build id、fingerprint、board、bootloader、verifiedbootstate、CPU ABI 列表、安全补丁和构建日期等，用于构建设备画像。
> - **模拟器判定逻辑：** 先用 `libhoudini.so` 探测是否存在 x86 翻译层，命中则返回 3；随后汇总 fingerprint、device、model、brand、name、manufacturer、hardware、cpu.abi 等属性，统一转为小写，再用 `generic`、`unknown`、`emulator`、`vbox`、`genymotion`、`goldfish`、`x86`、`x64` 做多关键字匹配，命中则返回 2，全部未命中返回 0。
> - **混淆手法：** 拼接属性时执行编码或变换（`transform`），以增大静态分析的难度。
> - **延伸阅读：** 作者引用了看雪论坛《某大厂风控引擎SDK设备指纹和环境检测分析》。

checkRiskApp

```
getPackageInfo, pkg=com.topjohnwu.magisk
getPackageInfo, pkg=me.weishu.kernelsu
getPackageInfo, pkg=me.bmax.apatch
getPackageInfo, pkg=eu.chainfire.supersu
getPackageInfo, pkg=com.koushikdutta.superuser
getPackageInfo, pkg=com.noshufou.android.su
getPackageInfo, pkg=com.kingroot.kinguser
getPackageInfo, pkg=com.kingo.root
getPackageInfo, pkg=com.smedialink.oneclickroot
getPackageInfo, pkg=com.zhiqupk.root.global
getPackageInfo, pkg=com.shuame.rootgenius
getPackageInfo, pkg=com.sigma_rt.totalcontrol
getPackageInfo, pkg=jp.co.cyberagent.stf
getPackageInfo, pkg=com.er.run
getPackageInfo, pkg=org.autojs.autojs
getPackageInfo, pkg=org.autojs.autoxjs
getPackageInfo, pkg=com.touchsprite.android
getPackageInfo, pkg=com.gibb.easyclick
getPackageInfo, pkg=com.hamibot.hamibot
getPackageInfo, pkg=com.cyjh.mobileanjian
getPackageInfo, pkg=com.stardust.scriptdroid
getPackageInfo, pkg=com.github.uiautomator
getPackageInfo, pkg=com.github.uiautomator.test
getPackageInfo, pkg=io.appium.settings
getPackageInfo, pkg=io.appium.unlock
getPackageInfo, pkg=com.x0.strai.frep
getPackageInfo, pkg=com.rise.automatic.autoclicker
getPackageInfo, pkg=com.truedevelopersstudio.automatictap.autoclicker
getPackageInfo, pkg=com.nx.icefox
getPackageInfo, pkg=com.stardust.xscript
```

## 采集的系统属性

SystemProperties

```
ro.build.id
ro.build.display.id
ro.product.name
ro.product.device
ro.product.board
ro.product.manufacturer
ro.product.brand
ro.bootloader
ro.hardware
ro.boot.verifiedbootstate
ro.product.cpu.abilist
ro.product.cpu.abilist
ro.build.version.incremental
ro.build.version.release
ro.build.version.base_os
ro.build.version.security_patch
ro.build.version.preview_sdk
ro.build.version.codename
ro.build.version.codename
ro.build.version.all_codenames
ro.build.type
ro.recovery_id
ro.build.tags
ro.treble.enabled
ro.build.date.utc
ro.build.user
ro.build.host
ro.boot.container
ro.vendor.build.fingerprint
ro.build.expect.bootloader
ro.build.expect.baseband
gsm.version.baseband
ro.build.characteristics
ro.build.description
ro.product.locale
ro.build.flavor
```

## 模拟器与虚拟化判定逻辑

模拟器检查

```go
__int64 sub_4FDA60()
{
    // =========================================================
    // 1. x86 动态翻译层检测（Houdini）
    // =========================================================
    // libhoudini.so = Intel x86 Android 指令翻译兼容层
    // 常见于：
    //   - Android-x86 系统
    //   - 模拟器（部分版本 BlueStacks / LDPlayer / Genymotion）
    //   - ARM 指令动态转译环境
    //
    // 命中说明：运行环境非原生 ARM 设备
    if (exists("/system/lib/libhoudini.so") ||
        exists("/system/lib64/libhoudini.so"))
        return 3;

    // =========================================================
    // 2. 初始化设备指纹聚合缓冲区
    // =========================================================
    // ctx = 可变字符串/动态 buffer
    // 用于收集多个 system property 组成“设备画像”
    ctx = init_buffer();

    // =========================================================
    // 3. 收集 Android build fingerprint 体系信息
    // =========================================================
    // 这些字段构成 Android 设备唯一标识链：
    // - fingerprint：完整构建签名（最重要）
    // - device/model：设备型号
    // - brand/manufacturer：厂商信息
    // - name：产品代号
    // - hardware：硬件平台
    // - cpu.abi：CPU 架构（arm64/x86）
    //
    // 目的：构造“设备真实性画像”
    if (getprop("ro.build.fingerprint", buf))
        append(ctx, transform(buf));   // transform = 编码/混淆处理（防静态分析）

    if (getprop("ro.product.device", buf))
        append(ctx, transform(buf));

    if (getprop("ro.product.model", buf))
        append(ctx, transform(buf));

    if (getprop("ro.product.brand", buf))
        append(ctx, transform(buf));

    if (getprop("ro.product.name", buf))
        append(ctx, transform(buf));

    if (getprop("ro.product.manufacturer", buf))
        append(ctx, transform(buf));

    if (getprop("ro.hardware", buf))
        append(ctx, transform(buf));

    if (getprop("ro.product.cpu.abi", buf))
        append(ctx, transform(buf));

    // =========================================================
    // 4. 统一归一化（大小写标准化）
    // =========================================================
    // 防止绕过方式：
    //   Emulator / EMULATOR / emulator
    normalize_lowercase(ctx);

    // =========================================================
    // 5. 模拟器 / 虚拟化关键字黑名单检测
    // =========================================================
    // match_any = 多关键字匹配（类似 strstr 集合扫描）
    //
    // 黑名单特征：
    // - generic     → AOSP 默认构建（模拟器常见）
    // - unknown     → 未识别设备
    // - emulator    → Android Emulator
    // - vbox        → VirtualBox
    // - genymotion  → Genymotion
    // - goldfish    → Android Emulator 内核标识
    // - x86 / x64   → 非 ARM 架构（高风险信号）
    //
    // 任意命中即判定为模拟器/虚拟机环境
    if (match_any(ctx,
        "generic",
        "unknown",
        "emulator",
        "vbox",
        "genymotion",
        "goldfish",
        "x86",
        "x64"))
    {
        return 2;   // 模拟器 / 虚拟机 / 非真实设备环境
    }

    // =========================================================
    // 6. 通过检测（可信设备）
    // =========================================================
    // 未命中 Houdini + 未命中黑名单特征
    // 认为运行在正常物理 Android ARM 设备上
    return 0;
}
```

## 延伸阅读

更多细节: [某大厂风控引擎SDK设备指纹和环境检测分析 - 看雪](https://bbs.kanxue.com/thread-280869-1.htm)

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/19839463](https://www.cnblogs.com/xtyuns/p/19839463)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(101) 评论(0) 收藏
