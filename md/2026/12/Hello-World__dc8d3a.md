---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/20634815
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:36:29+08:00
trace_id: ff80d695-3cb6-48a8-b5ca-a137abd98276
content_hash: 4c283fa36293f5caa3ac58958f05317a8309256358b721638542c13d9219c97e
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
notion_page_id: 43e75244-d011-81a0-ac09-e535b19c36c1
ioc: null
---

结论：Android 14+ 不可重用

原因： [需要为每个 MediaProjection 捕获会话征得用户同意](https://developer.android.com/about/versions/14/behavior-changes-14?hl=zh-cn#media-projection-consent)  
详情: [Reusing media projection Intent on Android 14](https://stackoverflow.com/questions/76804553/reusing-media-projection-intent-on-android-14)

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/20634815](https://www.cnblogs.com/xtyuns/p/20634815)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(47) 评论(0) 收藏
