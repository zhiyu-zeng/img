---
title: 【微信】LingJing(灵境) V2 Windows安装教程
source: https://mp.weixin.qq.com/s/kLQWWcS6KgpeUtuGHL1USg
source_host: mp.weixin.qq.com
clip_date: 2026-11-29T02:29:23+08:00
trace_id: 53bacee7-0db3-4654-87b3-cad01adb5b77
content_hash: a6d7dca8c2f65875633e81429b5eeee5b48a8ef614f38f1a195b1021d50d5882
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 9
  succeeded: 9
  failed_urls: []
notion_page_id: 42675244-d011-816d-baab-f176f71d78e3
ioc: null
---

**深灵奇境** *2026年11月26日 21:17*

QUOTE

Windows 上的失败，几乎都落在同一个位置——网卡没装上，路由没起来。

Windows 版以压缩包形式分发：解压、放到固定目录、装一次网卡、手动起一次路由，走完这几步就能正常下载靶机；中间还能顺手建个桌面快捷方式。没有安装向导，所有配置都在平台内部完成。

麻烦的地方在于系统会先拦两道：杀毒软件可能直接删掉主程序，UAC 授权没给到，网卡就装不上。下面把这两道坎和后面的完整流程一起说清楚。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/4243e3953d06a6d1.png)

本文会持续更新：新增的注意事项、修补后的截图，都会同步到文末「阅读原文」的最新版本里。

本文看点

01

解压与放置

02

安装网卡与路由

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

安装包名为 LingJing.zip，解压后主程序为 LingJing.exe，没有安装向导。

02

INSTALL

### 安装

必需的动作只有三个：把文件夹放到干净路径、装网卡、起路由；中间的桌面快捷方式是可选项。三步都完成后，平台才具备下载靶机的能力。

STEP 01解压与放置

把 LingJing.zip 完整解压，把得到的文件夹放到一个固定且路径简洁的位置，例如 D:\\LingJing。

由于程序尚未做数字签名，Windows 自带的 Defender 或第三方杀毒软件可能拦截，甚至直接把 LingJing.exe 删掉。遇到这种情况，先把解压目录加入杀毒软件的信任列表／白名单，再从隔离区恢复文件后继续。

STEP 02创建桌面快捷方式可选

不想每次都去安装目录里翻，就右键 LingJing.exe → 发送到 → 桌面快捷方式；也可以把它固定到「开始」菜单。

建好之后，日常启动不必再翻安装目录。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/c6793219d209cb3f.jpg)

— 右键 LingJing.exe → 发送到 → 桌面快捷方式

STEP 03安装 LingJing 网卡

首次使用前必须先装 LingJing TAP 网卡。网卡不需要单独的安装程序，直接在平台内完成。

双击 LingJing.exe 启动灵境，点击界面中的「安装网卡」按钮。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/f8727dd0a1ca2a0d.png)

— 点击界面中的「安装网卡」按钮

点击后系统会弹出授权窗口（UAC 用户账户控制），选择「是」完成授权，网卡随即开始安装。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/0397f44e6cc634fa.png)

— 确认网卡安装的 UAC 授权弹窗，选「是」

如果点「安装网卡」后既没有弹窗、也没有任何反应，说明平台此刻没有管理员权限。

处理方式：完全退出灵境平台，右键 LingJing.exe → 以管理员身份运行，进入平台后再点一次「安装网卡」即可。

STEP 04启动灵境路由

网卡安装完成后，在平台内手动启动一次灵境路由。若弹出权限授权窗口，请一路放行（选择「是」／「允许」）。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/589c3a9e00e2e2a7.png)

— 手动启动灵境路由，并放行弹出的授权窗口

当路由指示灯变为绿色，说明路由已启动正常，可以进行后续操作。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/1ad2cb7a477f5984.png)

— 路由启动正常，指示灯为绿色

03

GET STARTED

### 使用

登录之后还有三件事：确认账号、拉取靶机库、启动路由再下载。顺序错了，下载队列会直接报失败。

STEP 01登录账号

点击界面左下角的头像区域完成登录。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/700d0d5a6c97d68b.png)

— 登录入口在左下角的头像区域

STEP 02加载靶机库

登录后如果「靶机库」里没有任何数据，点击搜索框左侧的刷新按钮重新拉取列表。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/8f5e432528f2dbd4.png)

— 点击搜索框左侧的刷新按钮重新拉取靶机列表

STEP 03下载靶机

下载靶机之前，先启动灵境路由，等指示灯变成绿色再开始。路由没起来或状态异常，下载会直接失败。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/9dc4dbb5280c4d95.png)

— 路由未就绪时，下载队列会显示「失败」

队列里出现「失败」，并提示「服务端未返回可下载资源」，说明请求已经到了服务端，但没有拿到可下载的资源。先回头看路由状态，指示灯变绿之后重新下载即可。

04

FAQ

### 常见问题

下面七个问题，按出现频率从高到低排。绝大多数卡住的情况，都能在这里找到对应的一条。

解压后 LingJing.exe 消失或被拦截

原因：程序尚未数字签名，被杀毒软件误判

处理：把解压目录加入杀软白名单，从隔离区恢复文件后重新解压

点「安装网卡」后无弹框、无反应

原因：平台未获得管理员权限，无法安装网卡与驱动

处理：完全退出平台，右键 LingJing.exe →「以管理员身份运行」，重新点击「安装网卡」

网卡安装中授权被拒，或提示驱动未签名

原因：未通过 UAC 授权，或系统驱动策略较严格

处理：以管理员身份重新运行平台并再次安装，授权窗口选「是」

路由指示灯不是绿色

原因：路由未启动、授权弹窗被拒，或被安全软件拦截

处理：手动启动灵境路由，授权弹窗一律放行；必要时暂时关闭实时防护后重试

靶机库列表为空

原因：账号未登录，或数据尚未拉取

处理：确认已登录，点击刷新按钮

下载队列提示「失败／服务端未返回可下载资源」

原因：灵境路由未启动，或连接异常

处理：启动灵境路由，确认指示灯为绿色后重试

双击无反应，或启动后闪退

原因：程序被拦截，或路径中含中文、空格

处理：右键「以管理员身份运行」；把程序移到简洁路径后重试

文档会一直更新下去，点击文末「阅读原文」获取最新版本。

END
