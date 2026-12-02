---
title: 【看雪】新手的初代PairIP 脱壳分析过程
source: https://bbs.kanxue.com/thread-293740.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-02T08:23:16+08:00
trace_id: 49bcc8df-392e-4a85-8ab0-74cab7ac453d
content_hash: 42f487dd1b0db7076bd41a39f31d729f42929d13888a9c170d0559000dd6813e
status: synced
tags:
  - 看雪
  - Android逆向
  - 脱壳与加固
series: null
feed_source: 看雪·加壳脱壳
ai_summary: PairIP（早期入口替换型壳）脱壳只需把 Manifest 的 application 名改回真实入口，但脱壳后仍要单独破解 Activity 内的授权校验。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42a75244-d011-8157-b998-f94d23678846
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> PairIP（早期入口替换型壳）脱壳只需把 Manifest 的 application 名改回真实入口，但脱壳后仍要单独破解 Activity 内的授权校验。
> 
> - **壳的落点：** 壳挂在 `com.pairip.application.Application` 上，因 Application 是进程中第一段被执行的 App 代码，且构造器阶段拿不到 Context，故校验写在 `attachBaseContext`。
> - **真实入口推导：** 壳类 `.super` 指向的 `com.demo.pairiplab.RealApplication` 即原始入口；因为壳必须继承真实类并显式 `super.xxx()`，父类逻辑才会执行，全程只有一个对象、父类方法不会自动调用。
> - **脱壳操作：** apktool 反编译后把 Manifest 中 `android:name` 换成 `RealApplication`，壳类沦为死代码，其 `System.loadLibrary("pairipcore")` 不再执行；Activity 的 `android:name` 不能动。
> - **第二道门：** 授权校验位于 `MainActivity.onCreate()` → `LicenseClient.checkAndPrompt()` → `isLicensed()`，与入口无关；改入口只影响第一个 new 谁，碰不到 Activity。
> - **smali 坑：** 方法为 `.locals 0`，参数寄存器 p0 被当临时变量，故应改 `const/4 p0, 0x0` 为 `0x1`，照提示写 v0 会回编译报错；改 smali 先看 `.locals`。

学 Android 逆向有一阵了，PairIP（Google Play 的自动完整性保护）一直只是听过的名词。最近拿到一个叫 PairIPLab 的靶场，它模拟的是 PairIP 早期 / 轻量版（只有入口替换 ，没有 VM 虚拟化），正好拿来把 “壳为什么能被脱” 这件事从头到尾想清楚。这篇文章记录我整个分析过程，包括中间踩的坑和想错的地方，希望对同样在入门的人有帮助。

靶场对应的开源项目是 SafaSafari/bypass_libpairipcore，网上很多讲这个的文章都是直接甩步骤，我这里尽量把每一步 “为什么” 讲明白。

## 1\. 靶场长什么样

先不看源码，把 APK 当黑盒。aapt 看 Manifest：

```
aapt dump xmltree PairIPLab.apk AndroidManifest.xml
E: application (line=9)
  A: android:name(0x01010003)="com.pairip.application.Application"
```

壳的入口类 `com.pairip.application.Application` 反编译出来只有几行：

```swift
.class public Lcom/pairip/application/Application;
.super Lcom/demo/pairiplab/RealApplication;

.method protected attachBaseContext(Landroid/content/Context;)V
    invoke-super {p0, p1}, Lcom/demo/pairiplab/RealApplication;->attachBaseContext(Landroid/content/Context;)V
    const/4 v0, 0x1
    sput-boolean v0, Lcom/pairip/application/Application;->pairipShellExecuted:Z
    invoke-static {p1}, Lcom/pairip/SignatureCheck;->initAndVerify(Landroid/content/Context;)V
    return-void
.end method
```

## 2\. 壳为什么站在 Application 上

Android 启动一个 App 的顺序是固定的：zygote fork 进程 → 系统解析 Manifest 里 `<application android:name="...">` 指向的类 → 实例化它 → 调 `attachBaseContext()` → 调 `onCreate()` → 之后才轮到 Activity。

`Application` 是整个进程里第一段被执行的 App 代码。壳要抢在所有业务逻辑前面做校验，只有这一个落脚点。

壳的代码放在 `attachBaseContext` 而不是构造器里，是因为构造器阶段拿不到 Context—— `getPackageManager()` 这些都要 Context。 `attachBaseContext` 是拿到 Context 之后最早的一刻。

## 3\. 真实入口为什么一定藏在 extends 后面

这是我觉得这个靶场最有价值的一个点。壳类 `.super` 指向 `com.demo.pairiplab.RealApplication` ，这个类名就是被顶掉的真实入口。

为什么是 “一定”？站在写壳的人的角度想：他要把 Manifest 的 `android:name` 改成自己的类，同时不能让 App 自己的初始化逻辑丢失。如果不继承真实类，系统 `new` 的只有壳， `RealApplication.onCreate()` 永远不会被调，App 直接残废。所以他只能让壳 `extends RealApplication` ，然后在 `attachBaseContext` / `onCreate` 里先干私活，再 `super.xxx()` 把父类逻辑接回来。继承机制决定了他没有第二条路。

我一开始在这里犯了个概念错误：以为 `new` 子类会先造出一个独立的父类对象。实际上全程只有一个对象，父类构造器只是在这个对象上把 “父类那部分” 初始化一遍。而且父类的 `attachBaseContext` / `onCreate` 并不会 “自动” 执行 —— 系统只调一次，调到的是对象实际类型（壳）的版本，父类版本要靠壳里显式写 `super.onCreate()` 才会跑。为了验证这一点我写了个 20 行的 Java 小程序，三种情况一目了然：

```css
壳 继承 + 调 super：
  [Shell] 先做签名校验、加载 .so
  [RealApplication] attachBaseContext 跑了
  [Shell] onCreate，准备放行
  [RealApplication] onCreate 跑了

壳 继承 但不调 super：
  [Shell] 做校验，然后不管父类了
  [Shell] onCreate，不调 super          ← 父类一行都没跑

脱壳后直接 new 真实类：
  [RealApplication] attachBaseContext 跑了
  [RealApplication] onCreate 跑了
```

所以对任何加壳 App，推理链是固定的： **Manifest 的 `android:name` 指向谁，谁就是第一个跑的壳；壳类 `extends` 谁，谁就是加壳前的真实入口； `lib/` 里不认识的 `.so` 和 `assets/` 里的随机名文件，用来确认是哪家壳。**

## 4\. 第一刀：改 Manifest

知道了真实入口是 `com.demo.pairiplab.RealApplication` ，apktool 反编译后把 Manifest 里那一行换掉：

```
<application android:name="com.demo.pairiplab.RealApplication" ...>
```

系统下次启动就去 `new` RealApplication 本身。壳类还留在 dex 里，但没有任何人再去实例化它，就是一段死代码。它里面的 `System.loadLibrary("pairipcore")` 自然也不会执行。

这里要注意： `<activity android:name="com.demo.pairiplab.MainActivity">` 那一行别动，那是界面，不是入口。

## 5\. 第二刀：为什么脱了壳还要改授权校验

装上第一版之后横幅是黄的：`.so` 没加载了，但一启动还是弹 “Google Play 授权校验”。我一开始的疑问是 “入口都换成真实类了，为什么还有东西拦我”。

原因是这两道门根本不在一条路上。壳挂在 `Application` 上，而授权校验挂在 `MainActivity.onCreate()` 里：

```
进程启动
  → new Application（壳）→ 签名校验            ← 第一道门，改 Manifest 解决
  → MainActivity.onCreate()
      → LicenseClient.checkAndPrompt()
          → isLicensed() 返回 false → 弹窗      ← 第二道门，和壳无关
```

不管入口是壳还是 RealApplication，界面都得创建， `onCreate` 都得跑。改入口只影响 “进程第一个 new 谁”，碰不到 Activity 里的任何一行。严格说，第一步叫 “脱壳”，第二步叫 “破解业务逻辑”，靶场把两个叠在一起，就是让人亲手验证 “脱壳不等于绕过所有校验”。

找这个点的方法是从现象倒推：JADX 全局搜弹窗标题里的 `LicenseClient` → 定位到 `showLicenseDialog()` → 往上看谁调它 → `checkAndPrompt()` → 里面的 `if (isLicensed())` → 点进去发现是写死的 `return false` 。三个可以下手的位置里，改 `isLicensed` 返回 true 最干净，所有调用方都受益。

smali 这里有个坑。靶场提示写的是 `const/4 v0, 0x1; return v0` ，但实际方法是：

```
.method public static isLicensed(Landroid/content/Context;)Z
    .locals 0
    const/4 p0, 0x0
    return p0
.end method
```

`.locals 0` 说明没开任何 v 寄存器，编译器把参数寄存器 p0 当临时变量用了。照着提示写 `v0` 回编译直接报错。正确改法是 `0x0` → `0x1` ，寄存器保持 p0。 **改 smali 先看 `.locals`**

**`最后就通过了`**
