---
title: Siestazzz
source: https://www.cnblogs.com/Siestazzz/p/19027384
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:46:31+08:00
trace_id: 5a3735e6-1cc3-4a71-8160-172d7cfb612f
content_hash: db8f563e2e46e6c84e581af18d83e9abee9cabb68adb58979817e5f926397053
status: synced
tags: []
series: null
feed_source: Siestazzz·Android逆向/加固
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43e75244-d011-8141-98e3-fb83d1e9e315
ioc: null
---

Arduino现在提供的package.json中只包含2.x版本的stm32，旧版本的json文件为 [https://raw.githubusercontent.com/stm32duino/BoardManagerFiles/master/STM32/package_stm_index.json](https://raw.githubusercontent.com/stm32duino/BoardManagerFiles/master/STM32/package_stm_index.json)

具体使用方法为：File-Preferences，然后将链接填到Addtional boards manager URLS中

![image-20250807185634957](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72dcb8c9e1b726b1.png)

确认之后在开发板的选项中可以搜到对应的版本

![image-20250807185726291](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6763d98770c64422.png)

如果这里直接install的话大概率是安装不了，我设置了代理也是慢的不行，这里使用直接下载的方法

我们需要手动下载以下5个文件，并放到C:\\Users\\用户名\\AppData\\Local\\Arduino15\\staging\\packages目录中

![image-20250807190438406](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/039a24ef74a3056c.png)

这些文件的下载链接在上面提到的链接里都有，具体应该下载哪个版本可以先在ide里install，他会显示具体需要的版本，然后在json里搜索就行，均下载完之后直接install即可完成安装

![image-20250807190615560](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4caf3360b533a987.png)

本文作者：Siestazzz

本文链接：https://www.cnblogs.com/Siestazzz/p/19027384

版权声明：本作品采用知识共享署名-非商业性使用-禁止演绎 2.5 中国大陆 许可协议 进行许可。

posted @ [Siestazzz](https://www.cnblogs.com/Siestazzz) 阅读(188) 评论(0) 收藏
