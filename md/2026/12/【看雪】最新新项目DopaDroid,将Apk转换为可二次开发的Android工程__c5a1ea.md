---
title: 【看雪】最新新项目DopaDroid,将Apk转换为可二次开发的Android工程
source: https://bbs.kanxue.com/thread-293843.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-10T11:46:58+08:00
trace_id: 0960924c-2515-4284-a922-dd253e4b6a4c
content_hash: 45426a43396e9c289593865fa3e5fca7ca09d6c5b3e0e380882020e5d8c07c73
status: synced
tags:
  - 看雪
  - Android逆向
  - 开发工具
series: null
feed_source: 看雪·Android安全
ai_summary: DopaDroid 一条命令即把 APK 转成可用 Android Studio 打开并成功 Gradle 构建的二次开发工程，实现 Java 与 smali 共存的逆向开发流程。
ai_summary_style: key-points
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43275244-d011-8125-88d1-d1d0dfdf9100
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> DopaDroid 一条命令即把 APK 转成可用 Android Studio 打开并成功 Gradle 构建的二次开发工程，实现 Java 与 smali 共存的逆向开发流程。
> 
> - **核心命令：** 通过 `java -jar DopaDroid-cli-1.0.13-all.jar dd app-release.apk` 执行转换，`dd` 子命令完成全部工作。
> - **转换内容：** 解码资源、生成 values XML、处理 AndroidManifest.xml、复制原始文件/assets/lib，并把 dex 翻译为 smali，最后整理成 Android Studio 工程目录。
> - **产物结构：** 生成与原 APK 同名的 `app-release` 文件夹，包含 `app` 模块、`gradle` 目录、`build.gradle.kts`、`settings.gradle.kts`、`gradle.properties`、`gradlew`。
> - **构建验证：** 导入后 Gradle 构建成功（`BUILD SUCCESSFUL in 28s`，再次构建 24s），可直接安装到 Pixel 10 / API 37 模拟器（安装耗时 48 ms）。
> - **混合源码：** `src/main` 下同时存在 `java`（如 `App`、`JniBridge`、`Logger`、`MainActivity`）与 `smali`，并含 `res`、`resources`、`cpp`，便于加代码、改资源与布局。

分享一新的Android 逆向开发工具DopaDroid https://github.com/dopaxio/DopaDroid

先上几张图片后续分享一下入门教程，详细使用教程后面补

1\. 准备好 APK 和一条命令

桌面上有两个文件： `app-release.apk` ，以及 `DopaDroid-cli-1.0.13-all.jar` 。

在终端里执行：

```
java -jar DopaDroid-cli-1.0.13-all.jar dd app-release.apk
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1f55d252d2482f0.webp)

## 2\. 转换完成，旁边多出一个工程目录

`dd` 会解码资源、生成 `values` XML、处理 `AndroidManifest.xml` ，复制原始文件、assets 和 lib，再把 dex 翻译成 smali，最后整理成 Android Studio 工程。

日志最后会给出生成的工程路径，并提示用 Android Studio 打开这个目录：

```
Generated project path: .../testDopaDroid/app-release.
Open this directory in Android Studio.
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/14d3a51aaf77686c.webp)

这时 Finder 里，原来的 APK 旁边已经多了一个 `app-release` 文件夹。

## 3\. 用 Android Studio 打开这个工程

在 Android Studio 欢迎页选择 Open，打开刚生成的 `app-release` 。

打开后，左侧就是一个普通 Android 工程的样子： `app` 模块、 `gradle` 目录，以及 `build.gradle.kts` 、 `settings.gradle.kts` 、 `gradle.properties` 、 `gradlew` 。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/351bcf2e7a3da6fc.webp)

## 4\. Gradle 编译成功

工程导入后会启动 Gradle。这一次的结果是：

```
BUILD SUCCESSFUL in 28s
```

也就是说，这个由 APK 转出来的工程，可以直接走 Android Studio 自己的 Gradle 构建。 ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/22e548cbd7b86bc3.webp)

## 5\. 工程里能看到 Java，也能看到 Smali

展开 `app` 之后，可以看到 `src/main` 下同时有 `java` 和 `smali` 。

`java` 里是 `com.android.boot` 下的源码，例如 `App` 、 `JniBridge` 、 `Logger` 、 `MainActivity` 。旁边还有 `res` 、 `resources` ，以及 `cpp` 目录。

之后加代码、看资源、改布局，都还是在 Android Studio 里做。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/764b082ec5701626.webp)

## 6\. 再编译、装到模拟器，然后继续开发

后面又构建并安装了一次。构建输出里有 `BUILD SUCCESSFUL in 24s` ，右下角提示 `Install successfully finished in 48 ms` 。模拟器用的是 Pixel 10，API 37.0。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a62424357ee504d1.webp)

当然现在是AI Agent时代了，你完全可以把操作交给AI Agent 借助DopaDroid来完成,后续的开发同样也可以叫给AI Agent，Android逆向后的开发会变得更丝滑更流畅包括资源文件修改和各种SDK接入。

[#逆向分析](https://bbs.kanxue.com/forum-161-1-118.htm) [#程序开发](https://bbs.kanxue.com/forum-161-1-124.htm) [#HOOK注入](https://bbs.kanxue.com/forum-161-1-125.htm) [#工具脚本](https://bbs.kanxue.com/forum-161-1-128.htm)
