---
title: Android DEX 加固小记：混淆之后，业务代码还剩多少
source: https://www.cnblogs.com/bytehidden/p/23914654/android-dex-hardening-code-obfuscation
source_host: www.cnblogs.com
clip_date: 2026-12-11T10:44:33+08:00
trace_id: a75ae6b6-15cd-4877-93c9-d253a33d5745
content_hash: c63ecd58c34bb303563fa404f0f6622f695486819f827816543e56f73ff14b80
status: synced
tags: []
series: null
feed_source: 字节暗面·Android逆向/加固
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-8185-9796-f7ec32e5d2ba
ioc: null
---

假设一个 APP 已经做完 R8 混淆，打开 APK，看到的类名和方法名都是字母组合。继续搜索“授权已过期”这段提示，却又能找到相关方法，沿着调用关系读到授权状态的判断。这个场景里，名称已经变了，分析仍然可以继续。

这也是我看 DEX 加固时更关注方法体的原因。能不能认出原来的类名是一件事，授权分支和请求签名还能读到多少，是另一件事。

## 从字符串找到方法，混淆效果才具体起来

DEX 保存了编译后的类定义、方法字节码和字符串。JADX 根据这些内容还原代码，接口地址、异常文案和调用关系，都可以成为定位入口。

R8 会裁剪、优化代码并缩短名称，但它不负责 DEX 加密。一个方法改名以后，如果内部仍然读取授权状态、比较结果并返回不同提示，业务逻辑依旧有迹可循。

因此，看到混淆过的名称，还得继续读方法实现。JADX 输出不完整时，可以查看 Smali，确认字节码还保留了什么。只停在反编译窗口的显示结果上，容易漏掉仍然可分析的内容。

## 业务代码藏起来后，分析会转向加载过程

DEX 加密会改变这条直接阅读代码的路线。原始代码作为加密载荷保存，启动时由壳恢复，再交给 ClassLoader 加载。包内可读的部分可能主要剩下壳的初始化代码。

这时可以从 `AndroidManifest.xml` 中的 `Application` 配置开始，沿 `attachBaseContext()` 和 JNI 调用，找载荷在哪里被读取、恢复后进入哪个加载器。文件特征需要和读取过程对应，高熵也可能来自压缩。

`DexClassLoader` 从文件路径加载代码， `InMemoryDexClassLoader` 则可以从内存缓冲区加载 DEX。后者减少了明文落盘，但如果完整 DEX 被一次性恢复出来，缓冲区也就成了提取目标。

Frida 可以用来观察 ClassLoader 和业务类的加载情况，再沿加载过程定位解密入口。拿到恢复后的内容，仍要回到最初关心的方法：如果授权判断和签名计算又能直接读出来，这部分业务逻辑的暴露就很具体了。

## 数量统计容易把判断带偏

DEX 多不等于业务代码暴露得多，分包和第三方 SDK 都会影响数量。方法标识也不等于方法体： `method_ids_size` 包含外部引用，需要结合 `class_defs` 、 `class_data` 和方法的 `code_off` 查看实现。

其中， `native` 、 `abstract` 方法的 `code_off` 为零是正常情况。把这些方法和解析错误都算作“代码被隐藏”，统计结果就会失真。

沿着前面的分析路线，更实用的记录是把业务代码、壳代码和 SDK 分开，写清哪些关键方法可以直接读取，哪些在运行时恢复后可以读取。解析遇到问题，就记录失败位置和原因。

检查时可以留下这几项：

-   名称与实现分开看，记录关键方法的实际可读性。
-   用字符串和调用关系追踪业务位置，检查信息残留。
-   将载荷文件与恢复、加载过程对应起来。
-   单独记录方法引用、方法体和解析失败的情况。

* * *

> 本文由字节暗面整理，相关讨论可搜索「字节暗面 Android 代码保护」。

posted @ [字节暗面](https://www.cnblogs.com/bytehidden) 阅读(10) 评论(0) 收藏
