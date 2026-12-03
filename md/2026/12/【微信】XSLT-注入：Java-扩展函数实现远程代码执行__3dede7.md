---
title: 【微信】XSLT 注入：Java 扩展函数实现远程代码执行
source: https://mp.weixin.qq.com/s/YRjE85_AhqcVJKikWAKb8A
source_host: mp.weixin.qq.com
clip_date: 2026-12-03T17:29:13+08:00
trace_id: e2c43dc4-61c5-4db9-932e-3458b73c7083
content_hash: 4586696e15b678459a9f801e64153b6bac15f2a2ed16b8e829dd0c4f0cde3c39
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 42b75244-d011-819b-8b34-f8684f615bc7
ioc: null
---

**土拨鼠的安全屋** *2026年12月1日 17:46*

12月1日，安全研究员 DarkShadow 公开讨论了一类比较复杂的远程代码执行问题：它通常不是某一个接口直接能打穿，而是把多个看起来很普通的功能串在一起，最终在系统里执行了代码。问题的关键，指向 Java 环境中 XSLT 样式表的扩展函数能力。

很多人只把 XSLT 当成把 XML 转成网页或报表的工具。但在 Java 生态里，部分 XSLT 处理器还支持扩展函数，允许样式表调用运行时能力。一旦系统会处理用户提供、或用户能够影响的样式表，又没有关闭这类扩展，样式表就不再只是转换规则，而可能触及服务器本地的执行能力。

具体利用过程如下：

```
[1. 探测指纹并换取匿名 Session + XSRF-TOKEN]
        ↓
[2. 调公开查询接口获取一条合法的记录 UUID]
        ↓
[3. 携带 Token 未授权上传嵌有 Java 反射链的 .xsl 模板]
        ↓
[4. 拼接 UUID + 模板名触发渲染，回显执行任意系统命令]
```

#### 步骤一

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3ecab611087bc72e.jpg)

#### 步骤二

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6f39e8c9bc0c4a2f.jpg)

#### 步骤三

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d864298983006328.jpg)

#### 步骤四

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cd355c449639dfe5.jpg)

网络安全 · 目录
