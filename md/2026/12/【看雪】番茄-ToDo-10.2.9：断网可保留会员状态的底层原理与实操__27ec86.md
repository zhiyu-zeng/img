---
title: 【看雪】番茄 ToDo 10.2.9：断网可保留会员状态的底层原理与实操
source: https://bbs.kanxue.com/thread-293838.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-10T09:09:45+08:00
trace_id: 6418e8f1-c9b8-4eab-8e3f-c195a4289ad7
content_hash: 2c7b895f095a5463236c8ca4f883b9c5227df801a9e0d75f70f060489e4a830e
status: synced
tags:
  - 看雪
  - 风控对抗
  - Android逆向
series: null
feed_source: 看雪·逆向工程
ai_summary: 修改本地 SharedPreferences 即可保留会员状态；会员校验只在进入会员或卡密兑换页时联网触发，断网可避免本地配置被重置。
ai_summary_style: key-points:weak
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43275244-d011-81dd-9ef8-e6bd6883bdbb
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> 修改本地 SharedPreferences 即可保留会员状态；会员校验只在进入会员或卡密兑换页时联网触发，断网可避免本地配置被重置。
> 
> - **触发条件：** 会员校验并非冷启动触发。只有进入「我的 - 高级会员 / 卡密兑换」页面才会发起 SeasonCard 网络请求；首页、待办、计时页面都不会校验或清空配置。
> 
> - **清零机制：** 请求成功后若服务端判定无有效会员，业务回调会调用 `addBooleanPreference("isSuperActive", false)` 等逻辑，强制覆写本地 4 项会员 key 为默认值。
> 
> - **断网原理：** 打开会员页时网络不通，请求异常进入失败分支，重置代码不执行，`default.xml` 保持不变，手写会员状态得以保留。
> 
> - **存储位置：** `/data/data/com.plan.kot32.tomatotime/shared_prefs/default.xml`，涉及 `isSuperActive`、`isActive`、`activeDeadline`、`activeCardNumber`、`a_bav_t` 五项；其中 `activeDeadline`、`activeCardNumber` 是空 string 标签，无 `value` 属性，grep `value=` 搜不到。
> 
> - **Hook 要点：** 判定方法 `com.plan.kot32.tomatotime.util.v0.e.OoO()` 底层走 `getAll().get(key)`，只 hook `getBoolean/getString` 捕获不到读取行为，需 hook `getAll()`。
> 
> - **加固限制：** 360-libjgcpkt 变体将 Activity `onCreate` 抽取至壳 so，JNI_OnLoad 用 APK 签名 DER 作解密密钥，重打包签名会返回 `JNI_ERR` 崩溃；但 sp 属沙盒文件，加固不保护，root 直改 xml 即可。调试需 frida ≥ 17.6.1。

> 样本信息： `tomato‑10.2.9 base.apk` ，360 加固 libjgcpkt 变体，包名 `com.plan.kot32.tomatotime` ，versionName `10.2.9.523` ，基于内存脱壳、root 设备对照实验得出全部结论，仅做安全技术研究，请勿用于非法用途。 **重要修正**：SeasonCard 会员校验 **不会冷启动自动触发**； **只有进入会员 / 卡密兑换页面，才会触发 SeasonCard 网络请求**；普通首页、待办页面完全不会触发会员校验与本地 prefs 清空。原报告写的 “冷启动完成后发起” 属于推断偏差，实际触发条件为进入会员相关页面。

## 0 前置结论

该版本 **会员状态完整明文存储在本地 `default.xml`**。

-   普通打开 App，只浏览待办、番茄计时， **不会联网校验会员，不会清空本地会员配置**；
-   **只有点开「我的 - 高级会员 / 卡密兑换」页面时，才会执行 SeasonCard 网络校验**；
-   当该网络请求成功返回后，如果服务端判定无有效会员，业务回调分支会把本地 4 项会员 key 强制重置回默认 false；
-   如果在打开会员页面那一刻网络被阻断，网络请求失败，重置分支不会执行， **手动写入的会员状态就不会丢失**；
-   只要不进入会员页面，哪怕设备全程联网，修改后的会员状态也可以一直维持。

很多人修改 sp 后，首页看会员状态正常，一点开高级会员页面立刻失效，根源就在这里，不是 App 一启动就清除配置。

## 1 逆向关键发现

### 1.1 会员存储位置

存储文件路径：

```
/data/data/com.plan.kot32.tomatotime/shared_prefs/default.xml
```

5 个会员相关键：

表格

| key | 说明  |
| --- | --- |
| `isSuperActive` | 超级会员布尔 |
| `isActive` | 会员激活布尔 |
| `activeDeadline` | 会员截止时间戳 |
| `activeCardNumber` | 会员卡号 |
| `a_bav_t` | 时间戳标记，联网不会被清空 |

> 坑点： `activeDeadline` 、 `activeCardNumber` 是 **空 string 标签，不带 value 属性**，普通 grep 搜 `value=` 会完全搜不到，会误以为不在 xml 中，这是之前分析踩过的观测陷阱。

会员判定核心方法： `com.plan.kot32.tomatotime.util.v0.e.OoO()`

```kotlin
// 真实逻辑：调用getAll()获取整个map，再取key，不是调用getBoolean/getString
return (Boolean) g.f.a.d.a.a.getPreference(StubApp.getString2(7015), false);
// getPreference底层实现：oOooooOoOOO0O0o.getAll().get(str)
```

`getString2(7015)` 对应字符串就是 `isSuperActive` ， **不会单独调用 getBoolean，只会调用 getAll 读取整张 map**，所以只 hook `getBoolean/getString` 是看不到会员读取行为的，必须 hook `getAll()` 才能捕获会员读取流程。

### 1.2 什么时候会员会被清零

1.  App 冷启动、首页、计时页面： **不会调用 SeasonCard 接口**，不会修改 `default.xml` ，本地写好的会员状态可以正常读取，VIP 功能可用；
2.  用户导航至【我的 → 高级会员 / 兑换卡密】页面：触发 `SeasonCard` 网络接口请求，向服务端拉取当前账号会员信息；
3.  网络请求成功返回，但服务端返回无有效会员 → 进入业务 `checkCard` 失败分支，执行 `addBooleanPreference("isSuperActive", false)` 等，覆写本地 xml，会员立刻失效；
4.  如果打开会员页面时网络不通：网络请求异常，失败回调 **不会执行重置 preferences 的代码，本地 xml 保持原样，会员状态保留**；
5.  只要不点开会员页面，就算手机正常联网、做番茄计时、新增待办， **不会触发校验，会员不会消失**。

> 原逆向报告备注：日志被壳吃掉，没有捕获 SeasonCard 业务日志；仅通过代码路径推断：重置逻辑位于 `MainActivity` 、 `CountDownActivity` 、 `CountActivity` 、 `OnlineConfigManager` ， **真正触发该段重置代码的前置条件是 SeasonCard 网络回调，而不是 App onCreate 冷启动**。

### 1.3 加固层面的限制（为什么不能直接重打包）

样本为 360‑libjgcpkt 加固变体：

1.  classes.dex 大部分是加密负载，只有很小一段壳骨架 dex；
2.  79 个业务 Activity 的 `onCreate` 被 **方法抽取** 到壳 so 中，静态 dex 看不到业务逻辑；
3.  JNI_OnLoad 会读取 APK 签名证书 DER 作为解密密钥，直接重打包替换签名会返回 `JNI_ERR` 直接崩溃，重打包路径不可行；
4.  字符串全部使用 `StubApp.getString2(index)` 运行时解密，静态 dex 看不到明文字符串，需要 frida 导出字符串表；
5.  壳 so 内置大量反调试、反 inline‑hook、ptrace 检测，低版本 frida 会造成 Android16 系统 system_server 崩溃，需要使用 frida≥17.6.1 版本进行调试。

> 但 **SharedPreferences 属于应用沙盒文件，不需要修改 APK，root 直接修改 xml 即可绕开加固限制**。加固不保护 /data/data 下面的 sp 文件。

学习ing
