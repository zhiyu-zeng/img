---
title: 【微信】LingJing(灵境) V2 Mac安装使用教程
source: https://mp.weixin.qq.com/s/DCfKQnQXPsu40byCii4m9Q
source_host: mp.weixin.qq.com
clip_date: 2026-11-29T01:29:21+08:00
trace_id: e2dacc07-9092-4e23-8824-d335e37e4650
content_hash: 741c52fbd2dba9281d8fbf07e2e5b5d09d63b286c119d8fa221c062764f91cf4
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 42675244-d011-81f2-bf12-ecbc768641a9
ioc: null
---

**深灵奇境** *2026年11月26日 21:03*

QUOTE

打不开并不等于坏了，macOS 只是替你先做了一次安全判断。

灵境 V2 的 macOS 版本被打包成一个 dmg：拖进「应用程序」，第一次启动时放行一次安全拦截，安装就结束了。真正容易卡住的不是操作复杂度，而是系统弹出的那句「已损坏，无法打开」。

下面按顺序走一遍完整流程：下载、安装、登录、加载靶机库。三处最容易失败的地方都单独拆出来说明，遇到问题可以直接跳到对应小节。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/4243e3953d06a6d1.png)

本文会持续更新：新增的注意事项、修补后的截图，都会同步到文末「阅读原文」的最新版本里。

本文看点

01

下载与安装

02

解除隔离拦截

03

登录与下载靶机

01

DOWNLOAD

### 下载

官方提供两个下载入口：百度网盘适合国内网络，GitHub 用来取最新版本。两个渠道的安装包内容一致，挑一个能打开的即可。

CHANNEL 01

百度网盘

pan.baidu.com/s/14mjUdqHhoSEfVqe2h9VqoQ

提取码：cz94

CHANNEL 02

GitHub

github.com/414aaj/LingJing-V2

项目仓库，可获取最新版本

安装包名为 LingJing.dmg，下载后双击挂载即可，不需要额外的安装程序。

02

INSTALL

### 安装

安装只有三个动作：拖入、解除隔离、授权。前两步在 dmg 窗口里完成，第三步发生在第一次启动的时候。

STEP 01拖入「应用程序」

双击打开 LingJing.dmg，在弹出的窗口里，把左侧的 LingJing.app 拖到右侧的 Applications 文件夹上松开。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/eb25e4f281ca4048.png)

— 把 LingJing.app 拖到 Applications 文件夹上松开

STEP 02处理「已损坏，无法打开」

第一次启动时，如果你看到的是这样一个弹窗，先别急着怀疑安装包。

SYSTEM DIALOG

「LingJing」已损坏，无法打开。你应该将它移到废纸篓。

这是 macOS 对从网络下载、且未签名的应用所做的安全拦截，文件本身并没有损坏。它只表明系统不确定这个包是否可信，不代表包不能用。

请不要点击「移到废纸篓」，选「取消」关掉弹窗即可。

打开「终端」，执行下面这条命令，去掉应用的隔离标记：

bash

sudo xattr -rd com.apple.quarantine /Applications/LingJing.app

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/72d5d238470d1f46.png)

— 拦截弹窗长这样，选「取消」而不是「移到废纸篓」

命令执行完成后，重新启动应用就能正常打开，之后不会再被拦截。

STEP 03授予管理员权限

首次启动时，系统会要求输入管理员密码。这项授权只用于「灵境路由」桥接物理网卡，以及路由的启动控制与进程清理；平台主程序本身并不以管理员权限运行。

03

GET STARTED

### 使用

登录之后还有三件事：确认账号、拉取靶机库、启动路由再下载。顺序错了，下载队列会直接报失败。

STEP 01登录账号

点击界面左下角的头像区域完成登录。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/ccfab592d9ce8e95.png)

— 登录入口在左下角的头像区域

STEP 02加载靶机库

登录后如果「靶机库」里没有任何数据，点击搜索框左侧的刷新按钮重新拉取列表。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/5117c5e9993caa80.png)

— 点击搜索框左侧的刷新按钮重新拉取靶机列表

STEP 03下载靶机

下载靶机之前，先启动灵境路由，等指示灯变成绿色再开始。路由没起来或状态异常，下载会直接失败。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/9dc4dbb5280c4d95.png)

— 路由未就绪时，下载队列会显示「失败」

队列里出现「失败」，并提示「服务端未返回可下载资源」，说明请求已经到了服务端，但没有拿到可下载的资源。先回头看路由状态，指示灯变绿之后重新下载即可。

04

FAQ

### 常见问题

三个高频问题，正好对应前面三处最容易卡住的位置。

启动时提示「已损坏，无法打开」

原因：应用带有 Gatekeeper 隔离标记

处理：执行 xattr 命令解除隔离后重新启动

靶机库列表为空

原因：账号未登录，或数据尚未拉取

处理：确认已登录，点击刷新按钮

下载队列提示「失败／服务端未返回可下载资源」

原因：灵境路由未启动，或连接异常

处理：启动灵境路由，确认指示灯为绿色后重试

文档会一直更新下去，点击文末「阅读原文」获取最新版本。

END
