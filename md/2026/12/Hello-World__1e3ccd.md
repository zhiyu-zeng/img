---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/21884794
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:36:49+08:00
trace_id: 67cc0d1b-b22a-4356-9139-69b18d3ba487
content_hash: b45256fefce2323eea923ef48ecf2d930022b1bd4263c07c8db3531b74dfe2c5
status: synced
tags: []
series: null
feed_source: xtyuns·Android逆向/JSVMP
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-81b0-8d1b-f7fe9c432e0f
ioc: null
---

关闭 Spdy, 强制走 Http

```kotlin
XposedHelpers.findAndHookMethod(
    "mtopsdk.mtop.global.SwitchConfig"
,
    classLoader,
    "isGlobalSpdySwitchOpen"
,
    object : XC_MethodHook() {
        @Throws(Throwable::class)
        override fun beforeHookedMethod(param: MethodHookParam) {
            super.beforeHookedMethod(param)
        }

        @Throws(Throwable::class)
        override fun afterHookedMethod(param: MethodHookParam) {
            super.afterHookedMethod(param)
            param.result = false
        }
    }
)
```

注:  
MTOP: Mobile Taobao Open Platform(API 网关)  
ALSC: Alibaba Local Services Company  
InstantRun: 阿里热修复方案

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/21884794](https://www.cnblogs.com/xtyuns/p/21884794)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(44) 评论(0) 收藏
