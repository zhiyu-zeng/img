---
title: 【微信】NGINX曝出新型漏洞，无需登录即可泄露服务器内存
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352885&idx=3&sn=ea223d6b189a8cee4f7a31efabe48651&chksm=bc4de77e1396c5c2e597a5bad59664d1d9a8b90b0ca36171554f447e3833227503d24e234909
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:00:16+08:00
trace_id: 7eefb58b-a047-47ca-975d-77741b9a658e
content_hash: 6c05ac9c169581a33a409a7ecdc8ecd12743dd82f4a6e1a4163418f230d005da
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·FreeBuf（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-811c-8b69-e03477581fcd
ioc:
  cves:
    - CVE-2026-141133
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

2026年12月9日，F5披露NGINX Plus与NGINX开源版存在一处安全漏洞，远程攻击者无需登录即可读取Web服务器的内存数据。

该漏洞编号为CVE-2026-141133，影响核心HTTP模块ngx_http_core_module。并非所有运行受影响版本的服务器都会面临风险，内存信息泄露的触发取决于NGINX构建文件路径的方式，以及最终生成的路径值是否会返回给客户端。

派拓网络（Palo Alto Networks）Unit 42团队的memN0ps向F5上报了该漏洞，获得F5官方致谢。根据安全公告，漏洞存在于NGINX处理Web流量的数据平面，属于信息泄露问题。目前未发现管理平面面临暴露风险，攻击者也无法通过该漏洞执行任意代码。

Part01

路径处理逻辑存在缺陷

可泄露工作进程内存

NGINX依靠root和alias两个配置指令，确定磁盘上的文件查找路径。这两个配置项支持使用变量，不必强制设置固定路径。

F5指出，当配置使用的变量包含空字符时就会触发漏洞。路径复制流程会将空字符识别为路径终点，NGINX遇到空字符时会停止复制路径内容，但仍保留原始路径长度，导致为路径存储预留的部分内存区域未被写入内容。

如果服务器向客户端返回 `$document_root` 变量值，响应内容就可能夹带这段未写入区域的字节。这些字节来自NGINX工作进程的内存空间，这类进程专门负责处理Web请求。F5目前尚未明确可能泄露的具体数据范围。

另外，今年 7 月还披露过一起与 NGINX 切片模块相关的内存信息泄露漏洞，不过它所需的触发配置和本次 12 月的漏洞不一样，两者不能混为一谈。

Part02

多个版本受漏洞影响

补丁尚未覆盖全部分支

根据NGINX安全公告列表，开源版稳定分支1.30.9、主线分支1.31.11已集成漏洞修复，此前的1.30.8、1.31.10版本均受漏洞影响。针对NGINX Plus，F5已在37.0.10.1、37.3.2.1版本中修复漏洞，R33至R36分支暂无可用补丁，使用这些版本的用户需要升级到已打补丁的版本。

本次公告也覆盖了Cyber Security News今年10月NGINX补丁报道中提到的多款关联产品，本次12月发布的是更新版本的补丁。涉及产品及对应修复版本包括：NGINX Instance Manager 2.25.2、F5 WAF for NGINX 5.14.6或5.16.4、NGINX Gateway Fabric 2.9.2、NGINX Ingress Controller 5.8.2或2026-lts-r13。

目前受影响的NGINX App Protect WAF分支暂无修复补丁。F5明确标注BIG-IP、F5OS、NGINX One Console不受该漏洞影响。

Part03

配置调整可降低风险

升级版本才能根治漏洞

管理员需要同时核查当前部署的版本和运行中的配置。优先排查对外暴露、通过变量构建文件路径的服务器，确认是否存在响应内容暴露 `$document_root` 的情况。

F5在安全公告中建议，避免在root或alias配置中使用可能包含空字符的变量。如果固定路径能满足业务需求，在准备升级补丁期间，可以先改用固定路径，消除变量带来的风险。

调整配置只能降低暴露风险，升级到已修复版本才能从根源解决漏洞。对于使用无补丁旧分支的用户，应当规划升级到已修复的分支，不要默认未列入公告的版本就是安全的。F5表示，对于已结束技术支持的版本，官方不会开展漏洞影响评估。

参考来源：

New NGINX Vulnerability Could Expose Web Server Memory to Hackers Without Login

https://cybersecuritynews.com/nginx-vulnerability-expose-memory/
