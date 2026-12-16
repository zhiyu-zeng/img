---
title: 【看雪】内核trace开源
source: https://bbs.kanxue.com/thread-293912.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-16T17:12:50+08:00
trace_id: 18bfda6b-a1d6-444d-8590-bcefa4d6a7aa
content_hash: 32e43c728a07bf41bb4d930d06be0061379e557c0eccac0c86b131c96952f5bc
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43875244-d011-814b-8f10-dd48e9cb0e36
ioc: null
---

**项目地址：https://github.com/SoyBeanMilkx/KernelTrace**

**觉得好用的给我github点点star和follow**

没啥优点，就是很稳，速度还可以，比之前搞的qbdi的快一些，但是非常的稳，真的非常稳

由于是基于KernelPatch开发的，有些符号可能不同内核版本不一样，有问题可以私我修一下

这是gui的一些展示。但是我们应该都是懒狗，直接把cli丢给ai，让ai去trace，去拉日志，去分析就行了

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0ca6c3ae37673061.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91cbe8753b3d3be4.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c8ac670ea17e8322.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2075277c3b1454b.webp) ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/310f6b72d6002559.webp) ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/747704bb026694f2.webp)

* * *

## 评论

> **Yangser · 2 楼**
> 
> 个人仅测试了sgmain的vm和梆梆的JNI_OnLoad

> **Yangser · 13 楼**
> 
> > [A0tem](https://bbs.kanxue.com/user-1060705.htm) 来支持了
> 
> 喵喵喵

> **温泉划水鱼 · 25 楼**
> 
> 已经把自己写的trace放回收站了
