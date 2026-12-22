---
title: Siestazzz
source: https://www.cnblogs.com/Siestazzz/p/23077140
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:49:54+08:00
trace_id: 5466ff33-3165-4204-8925-0210c3419f3e
content_hash: d0ae5000daf260e2e22fd7632acac596084766f13cbab987a005e3dc19d4d702
status: synced
tags: []
series: null
feed_source: Siestazzz·Android逆向/加固
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43e75244-d011-812f-ad29-efde99e8c0f8
ioc:
  cves: []
  cwes: []
  hashes:
    - 0b62ab8e9efaf1db48f71baf0cbc9c70
  domains: []
  tools: []
  techniques: []
---

起因是跑安卓漏洞benchmark部分样本需要在真机上跑，但实验室的真机坏了进不了系统所以自己刷机了，顺便记录一下（ ~~感觉自己写的博客越来越像日记了~~ ）

## 刷机过程

总共有两台手机要刷，一台pixel 2xl无法开机，一台pixel 3xl是安卓10没法无线调试需要刷到安卓12，刷机流程大致相同，这里以pixel 2xl为例。

![0b62ab8e9efaf1db48f71baf0cbc9c70](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2cd59bab6a781cfe.jpg)

首先先用sdkmanager下载安卓驱动

```powershell
复制代码sdkmanager "extras;google;usb_driver"
```

fastboot能识别手机之后，查看现在能用的slot，发现b槽坏了只能用a槽

```powershell
复制代码fastboot -s 711KPMZ0567027 getvar current-slot
fastboot -s 711KPMZ0567027 getvar slot-unbootable:b
fastboot -s 711KPMZ0567027 getvar slot-successful:b
```

在https://developers.google.com/android/drivers?hl=zh-cn下载官方镜像后，刷入bootloader

```powershell
复制代码fastboot flash bootloader "D:\WorkSpace\pixel2xl-recovery\firmware\taimen-rp1a.201005.004.a1\bootloader-taimen-tmz30m.img"
fastboot reboot-bootloader
```

输入基带固件

```powershell
复制代码fastboot flash radio "D:\WorkSpace\pixel2xl-recovery\firmware\taimen-rp1a.201005.004.a1\radio-taimen-g8998-00034-2006052136.img"
fastboot reboot-bootloader
```

最后刷入系统固件（这步会清掉用户数据）

```powershell
复制代码fastboot -w update "D:\WorkSpace\pixel2xl-recovery\firmware\taimen-rp1a.201005.004.a1\image-taimen-rp1a.201005.004.a1.zip"
```

刷入完成之后会自动重启，然后就可以正常使用了

## 碎碎念

这次刷机都是gpt直接一把梭的，不到半小时就把两台机刷机并且root了，方便确实是方便，但是中间的过程却完全没有个人体验，所以特地回顾了一下gpt的工作流程，包括其中一些ai遇到的问题也能从中学到一些东西。以往的学习模式都是只要能用就行，但是现在ai的快速发展迅速的扩大了这个能用就行的范围，导致人能在实践过程能学到的东西越来越少，最后变成了完全向黑盒许愿的过程。也许这是未来不可逆转的趋势，但我还是想成为一个知道自己想做什么，知道ai在做什么的人，因此写下了这篇简短的博客。

本文作者：Siestazzz

本文链接：https://www.cnblogs.com/Siestazzz/p/23077140

版权声明：本作品采用知识共享署名-非商业性使用-禁止演绎 2.5 中国大陆 许可协议 进行许可。

posted @ [Siestazzz](https://www.cnblogs.com/Siestazzz) 阅读(29) 评论(0) 收藏
