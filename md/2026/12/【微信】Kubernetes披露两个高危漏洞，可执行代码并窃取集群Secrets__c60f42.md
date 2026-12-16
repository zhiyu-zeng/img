---
title: 【微信】Kubernetes披露两个高危漏洞，可执行代码并窃取集群Secrets
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352817&idx=2&sn=1f89369cbb813e07fef2b96bd296e1f7&chksm=bc662bfacc357a8d9ef8f4b03c365e9e8567f0e1e044a997aff7d68c2db78abc32355c85d0cd
source_host: mp.weixin.qq.com
clip_date: 2026-12-16T23:59:51+08:00
trace_id: 8815cffc-27a3-41a2-a555-38e00762681d
content_hash: 3009193c63e0e5cab996378e18297db9b9d46eb232c7b683c5242601aadb46a7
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
notion_page_id: 43875244-d011-8101-a102-c894eaf81504
ioc:
  cves:
    - CVE-2026-124275
    - CVE-2026-126533
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

2026年12月8日，Kubernetes披露两个高危漏洞。已认证攻击者可利用漏洞在kube-apiserver内执行代码，或窃取服务账号令牌，获得全集群Secrets的访问权限。

两个漏洞分别影响不同的控制平面组件，利用所需权限也各不相同。特定条件下漏洞可触发代码执行，但两份安全公告均显示，目前未发现相关野利用活动。

Kubernetes安全响应委员会表示，两个漏洞均由OpenAI发现，Chris Ayoub负责漏洞上报。两份公告列出的修复版本完全一致，运维团队需确认升级范围同时覆盖kube-apiserver与kube-controller-manager组件。

Part01

CVE-2026-124275

可触发崩溃或代码执行

该漏洞CVSS评分为8.0，影响负责处理Kubernetes API请求的核心组件kube-apiserver。漏洞成因是数据竞争问题：多个操作在缺少适当防护的情况下同时访问共享状态，就会触发漏洞。

攻击者要利用该漏洞，需要拥有创建或更新自定义资源定义（CustomResourceDefinition, CRD）、读取对应自定义资源的权限。CRD是Kubernetes的扩展机制，允许团队向集群添加新的资源类型。

该漏洞能否最终实现代码执行，取决于kube-apiserver的具体构建版本与处理器架构。所有受影响版本都可能出现服务崩溃，导致API访问中断。目前没有可靠迹象表明该漏洞已被利用。

管理员应梳理拥有CRD修改权限的账号列表，检查审计日志中是否存在CRD显示列的异常修改。即使集群没有出现崩溃或重启记录，也不能排除遭受攻击的可能。关于限制访问权限的具体操作，可参考Kubernetes集群安全加固指南。

Part02

CVE-2026-126533

可泄露服务账号令牌

该漏洞CVSS评分为8.8，影响kube-controller-manager组件。漏洞出在垃圾收集器检查对象间所有权链接的逻辑中，可导致组件自身的服务账号令牌泄露。

攻击者需要通过身份认证，拥有资源创建权限，且能控制Service、Pod或Node资源。使用标准kubeadm部署的集群均会受影响，因为控制器组件默认使用自身的服务账号令牌运行。

攻击者窃取到令牌后，不仅可以读取全集群Secrets，还能跨命名空间修改或删除集群资源。

运维团队应检查API审计日志，留意来自垃圾收集器的代理请求，或来自该服务账号身份、但源地址不在已知kube-controller-manager主机范围内的请求。

如果发现可疑代理请求，需排查后续一小时内的Secrets读取操作，以及异常的资源修改或删除行为。该服务账号令牌默认有效期为一小时。此前Argo CD的Secrets漏洞相关报道中，曾介绍过Kubernetes Secrets面临的另一类风险。

Part03

漏洞覆盖多版本Kubernetes

官方发布补丁与缓解方案

两个漏洞的影响版本范围一致，覆盖Kubernetes 1.37.0至1.37.3、1.36.0至1.36.7，以及1.35.11及更早的受影响版本。官方已在Kubernetes 1.37.4、1.36.8、1.35.12版本中修复漏洞。使用受影响Go客户端的项目，需将client-go升级至0.37.4、0.36.8或0.35.12版本。

如果暂时无法完成补丁安装，可配置临时准入策略，拦截高风险CRD更新请求，拒绝非法的所有者名称。在正式强制执行所有者名称校验策略前，应先在审计、告警模式下测试运行。

运行已停止支持版本的团队，应参照官方集群升级指南，迁移至仍在维护的版本。

参考来源：

Two Kubernetes Vulnerabilities Could Let Attackers Execute Code and Steal Cluster Secrets

https://cybersecuritynews.com/two-kubernetes-vulnerabilities/
