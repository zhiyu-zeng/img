---
title: 【微信】黑客可能利用伪装成可信代理的VMcloudor后门控制国内Linux云服务器
source: https://mp.weixin.qq.com/s/jM6dR0eo-EpDK3ECbuYdtg
source_host: mp.weixin.qq.com
clip_date: 2026-12-01T19:25:06+08:00
trace_id: 99a3e0b2-da81-4a46-9dc6-830f687b6791
content_hash: afdd78e9c2c6c6e95a175f6e410930c26efdbd2d24fada85f46b5d31995c8fa9
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42975244-d011-815a-85d7-db17bf72cdb8
ioc: null
---

**暗镜** *2026年11月29日 07:00*

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72de9b66ceb0de21.png)

一种新发现的 Linux 植入程序 Vmcloudoor 会感染中国云平台（ 主要是阿里云） 上的虚拟机，同时也攻击腾讯和华为。

研究人员目前只有辅助模块，但它仍然具备主要功能。第二个模块“核心”则用于执行从命令与控制（C2）服务器获取的命令。

在腾讯服务器上，它会查找 /usr/local/qcloud 和 tat_agent 目录。在华为服务器上，它会查找 /usr/local/uniagent 和 telescope 目录。然后，它会从四个隐藏配置文件中选择一个。这些配置文件使用虚假名称，例如 AliyunSysAssist、YunJingSysAssist 和 UniAgentSys。备用配置文件使用 /dev/shm/.ov2/ 和进程名称 kworker/0:2H。该植入程序会重命名自身进程以与之匹配，这样管理员就不太可能终止看起来像是受信任代理的进程。.helper.lock 文件可以阻止多个实例同时运行。

配置信息来自.cfg 文件或 OSS_V2\_\* 环境变量。必须提供 url_key 值才能计算信标哈希值，否则程序将退出。如果没有配置，恶意软件会从 Gitee 代码库获取存储桶信息。这些信息指向 oss-cn-beijing.aliyuncs.com 上的 top-sec 存储桶。它从不验证 HTTPS 证书。它将机器 ID 和选定的 MAC 地址的 MD5 值组合成一个代理 ID。然后，它请求一个对象，该对象的键结合了五分钟时间戳和 url_key、代理 ID 和时间的哈希值。每一轮投票都会检查当前、上一和下一时间戳，从而形成一个 15 分钟的时间窗口。

Exatrack 的研究人员表示 ，该恶意软件启动时会检查特定厂商的目录和进程。在阿里巴巴平台上，它会查找诸如 /usr/local/aegis 之类的路径以及诸如 AliYunDun 之类的进程。为了保持同步，植入体从阿里云网站读取日期标头，如果漂移超过 60 秒，则重置系统和硬件时钟。默认情况下，该对象返回 404。研究人员推测，操作员会监视存储桶日志中的新受害者，然后为特定主机上传有时限的任务。该 Gitee 代码库使用了一个临时账户，其提交历史记录显示存在安全漏洞。三个不同的身份都提交过代码。响应类型字段用于选择操作。类型 1 运行命令，类型 2 推送文件，类型 3 导出文件，类型 8 将植入体设置为空闲状态，类型 9 返回机器清单。

结果通过 HTTP PUT 请求发送到已签名的 URL。文件传输需要绝对路径，且文件大小不得超过 100 MB。库存报告 security_env 值为 EDR、AV 或 clean，sec_hit 值为找到的第一个产品的名称。检测列表涵盖 Elkeid、CrowdStrike、SentinelOne、Carbon Black、Cylance、Tanium、Sophos、奇虎360 和腾讯云京。建议的轮询延迟时间取决于检测结果：清洁状态下为 10 秒，AV 状态下为 120 秒，EDR 状态下为 300 秒。此值仅供操作者参考，植入体本身并不强制执行。

核心代码嵌入在二进制文件中。它监听名为 hpgoc2.oss.v2.core 的本地套接字，但它从不调用 accept 方法。它可以阻止诸如 ssh、python、nmap、netcat 和 tcpdump 之类的危险工具，以及诸如 rm -rf 之类的破坏性模式。这些分别是 test9527、thor8848和 hpgoc2-deploy（电子邮件域为 hpgoc2.local）。

最新的提交将 oss-accelerate.aliyuncs.com 上的存储桶从 top-sec 移动到 assist-logs。提交信息中引用了“ADR 0018”，这表明需要采用结构化的开发实践。新版本与第一个版本共享 88% 的代码，主要更改了轮询周期和超时时间。

研究人员评估认为，作者很可能是一名中国渗透测试人员，可能正在组织红队演练。阿里巴巴、腾讯和华为云上的安全人员应注意类似代理进程、意外的 /dev/shm/.ov2 目录、OSS_V2\_\* 变量以及来自服务器的异常 OSS 或 Gitee 流量。

相关IOC

op-sec.oss-cn-beijing.aliyuncs\[.\]com assist-logs.oss-accelerate.aliyuncs\[.\]com hxxps://gitee\[.\]com/watch_dog_auth/plus
