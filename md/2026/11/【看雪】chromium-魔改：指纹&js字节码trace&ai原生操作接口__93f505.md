---
title: 【看雪】chromium 魔改：指纹&js字节码trace&ai原生操作接口
source: https://bbs.kanxue.com/thread-293720.htm
source_host: bbs.kanxue.com
clip_date: 2026-11-30T08:38:13+08:00
trace_id: 6c92b50e-bc08-4560-b2a1-199991f514ff
content_hash: d3e3f7aa721547334639ed4b946aec5eea52812687af62dff2cb3da9008ea54e
status: synced
tags:
  - 看雪
  - 反调试
  - 设备指纹
series: null
feed_source: 看雪·逆向工程
ai_summary: 从 Chromium C++ 源码层魔改出一个比 CDP、WebDriver 更隐蔽的浏览器：可配置一致性指纹、原生 JS/WASM 字节码 trace，以及 AI 可直接调用的无痕操作接口。
ai_summary_style: key-points:weak
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 42875244-d011-812d-8f6a-d89500efd15c
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> 从 Chromium C++ 源码层魔改出一个比 CDP、WebDriver 更隐蔽的浏览器：可配置一致性指纹、原生 JS/WASM 字节码 trace，以及 AI 可直接调用的无痕操作接口。
> 
> - **指纹系统：** 通过启动参数控制每个浏览器实例的指纹配置，只复现一种 WebGL 指纹，前提是整套指纹逻辑保持前后一致，避免自相矛盾。
> - **JS trace 设计：** 默认不 trace 任何代码，调用 `__trace_enable()` 后才对当前 renderer 生效；开启后会关闭 JS 字节码优化，用 `__trace_set({script, functionName, isFunctionTrace})` 按文件名后缀和函数名指定目标。
> - **trace 生命周期：** 设置 `isFunctionTrace: true` 可做函数级递归调用树跟踪，false 则只跟踪该函数的字节码；`__trace_clear()` 清目标、`__trace_disable()` 停止写入磁盘、`__trace_records()` 查看结果或 pending 文件。
> - **性能权衡：** 字节码数据量巨大，所以采用双层写入和生产者-消费者模型：先写默认 2G 的内存 buffer，再由独立线程写入 SSD；实测 2G 文件约需 30 秒写完，必须在 `__trace_disable()` 后才会真正停止写入。
> - **AI 原生操作：** 不依赖 CDP/WebDriver，直接调用 Chromium 与 OS 交互的最上层接口；`elements --path` 输出元素可见性、bounds、device_scale_factor、z_order 与可执行动作，`real_mouse move/click` 模拟真实鼠标并内置贝塞尔曲线，号称可过 EdgeOne 验证。
> - **控制台能力：** 提供一系列 IPC，可不开控制台获取其数据、执行指定 JS 操作。

我们从chromium原生c++代码的层面魔改，从而实现以下几个功能：

1.  指纹：这个很好理解，我们要实现一套可配置的指纹系统，能够通过不同的参数启动不同指纹的浏览器实例，这一点和CloakBrowser一样
    
2.  js trace（含wasm）：我们希望可以在浏览器层面直接拿到任意js函数执行的trace，这个trace有两个维度，一个是字节码，一个是函数
    
3.  ai原生操作接口：市面上有playwright和cdp，但是被检测是肯定的，我们希望提供一套独立的接口可以让ai对当前浏览器做任意操作，包括：点击页面、创建tab、访问某个网址、看到当前页面元素、控制台执行一些js函数、看到当前页面加载的资源内容等等
    

## 改造的基本原则

1.  一致性的指纹，这一点很好理解，不赘述。
    
2.  浏览器原生的操作接口：完全无检测痕迹。
    
3.  将js层面的攻防下沉到chromium源码层面，目前已经实现的有：无限debugger、控制台检测、浏览器原生的js函数 trace（包括wasm）等等。
    

## 实际效果

## 指纹：只展示一个webgl，其他的基本大同小异，只需要让整个指纹的逻辑合理即可

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e5a0c1ea541fc806.webp)

## js trace

新增了如下的全局函数：

\__trace_enable()：用于开启trace，网页默认不会trace任何js字节码，只有当在控制台显示调用的这个函数之后才会开启trace，同时当开启了这个函数之后也会默认停止所有js字节码优化，而且此函数只对当前tab生效（当前renderer process生效）。

\__trace_set({script:"test.js",functionName:"targetFunction", isFunctionTrace: true})： 这个函数用于设置要trace的函数，script参数后缀匹配当前tab的文件名，functionName参数指定要trace的函数，isFunctionTrace参数用于区分是函数trace还是字节码trace，如果是函数trace就是对当前函数内部所有函数调用以及递归的函数调用的trace，如果是字节码trace就只trace当前函数的字节码执行。

\__trace_clear()：用于清空函数trace目标。

\__trace_disable()：关闭函数trace，trace的时候考虑到字节码可能非常巨大所以采取了两层写加生产消费者的模式，trace会先写内存buffer，再由单独的现成把数据写入磁盘（最好是SSD），buffer默认2G。所以只有当调用了\__trace_disable()之后才会真正关闭磁盘文件的写入，实测下来2G的字节码文件大概30秒左右能写完。

\__trace_records()：显示当前这次trace的结果文件，如果结果文件还没写完会显示pending。

每个函数效果如下：

\__trace_enable()

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/d70e16d9c62d3ee5.webp)

\__trace_set()

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/ab1e2ccff1a85340.webp)

\__trace_disable()

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/a825d3c33406596a.webp)

\__trace_records()

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/856414a7bc90b9ff.webp)

trace结果

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/ebd2c5b236d17bb9.webp)

如果是函数级别的trace会把整个递归调用树中的函数全部打出来，这里就不再赘述了。

## 原生浏览器操作：这个功能的意义在于可以通过控制台“看”“操作”浏览器，同时不依赖cdp以及webdriver，所以可以做到完全无痕

这里我们用edge one检测作为例子，测试网站： [Security Verification](https://bs.yanwan.store/run4/index.php?_eov=1)

### 获取页面元素：

elements --path c:\\ele.json

结果如下，结果中包含了所有已经显示已经未显示的元素，包括是否visible都已经表明，已经显示的元素的长宽以及位置也都标清楚了，同时标明了当前网页的缩放比，可以直接计算出网页中元素的可操作部分

{

"id": 2,

"ok": true,

"result": {

"bounds_coordinate_space": "visual_viewport_blink_pixels",

"device_scale_factor": 1.25,

"element_count": 3,

"elements": \[

{

"actions": \[

"click"

\],

"bounds": {

"height": 88,

"width": 1715,

"x": 175,

"y": 266

},

"disabled": false,

"dom_id": 16,

"focusable": false,

"id": "e1",

"node_type": "container",

"tabbable": false,

"text": "确认您是真人",

"z_order": 5

},

{

"actions": \[

"focus"

\],

"bounds": {

"height": 88,

"width": 413,

"x": 175,

"y": 266

},

"disabled": false,

"dom_id": 18,

"focusable": true,

"id": "e2",

"node_type": "iframe",

"tabbable": true,

"text": "确认您是真人",

"z_order": 18

},

{

"actions": \[

"click"

\],

"bounds": {

"height": 34,

"width": 34,

"x": 191,

"y": 293

},

"disabled": false,

"dom_id": 7,

"focusable": false,

"id": "e3",

"node_type": "container",

"tabbable": false,

"z_order": 7

}

\],

"input_coordinate_space": "root_view_dip",

"mode": "actionable_elements",

"scroller_count": 0,

"scrollers": \[\],

"title": "Security Verification",

"url": "https://bs.yanwan.store/run4/index.php?\_eov=1",

"viewport": {

"height": 825,

"width": 1536,

"x": 0,

"y": 0

},

"viewport_coordinate_space": "dip"

},

"type": "response"

}

### 鼠标移动

real_mouse move --x 166.4 --y 248

### 鼠标点击

real_mouse click

注意这里的鼠标移动和鼠标点击都是直接模拟整个chromium最上层于os交互的接口，所以理论上是完全模拟真实操作的，同时不经过cdp于webdriver，所有检测痕迹全部没有，同时还在move接口中增加了默认的贝塞尔曲线，完全拟人。

结果：这里edge one直接过，跳转太快没截到图。。。。

### 获取控制台数据

这里同样提供了一系列的跟控制台有关的ipc调用，可以再不开控制台的前提下直接获取控制台数据

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5770c835e53d96bc.webp)

这里接口较多就不一一演示了。

### 控制台执行接口

这个是为了能在不开启控制台的前提下通过ipc直接在控制台执行指定的操作，也有丰富的接口

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/30685a2681fd656c.webp)

* * *

## 评论

> **yaoqianshuj · 6 楼**
> 
> > [mb_rjdrqvpa](https://bbs.kanxue.com/user-932635.htm) 那发帖意义？广告？
> 
> 确实可能是广告，是不是也有可能是等完善了就开源出来？
