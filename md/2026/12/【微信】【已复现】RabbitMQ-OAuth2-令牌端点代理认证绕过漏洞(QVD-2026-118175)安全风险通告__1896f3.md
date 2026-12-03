---
title: 【微信】【已复现】RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)安全风险通告
source: https://mp.weixin.qq.com/s/VQUFXpua1_3cPNVnsV6fTw
source_host: mp.weixin.qq.com
clip_date: 2026-12-03T08:03:57+08:00
trace_id: 58bb9091-1557-4168-bf82-3e7128aab778
content_hash: 508304ae1b278b675e85b4ad0ace3a5b48a43b8c449cd4675ebf4f8792f182ae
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
notion_page_id: 42b75244-d011-81fd-a335-e369a77d33a3
ioc: null
---

**奇安信 CERT** *2026年12月1日 15:23*

● 点击↑蓝字关注我们，获取更多安全风险通告

* * *

|     |     |     |     |
| :--- | :--- | :--- | :--- |
| **漏洞概述** |     |     |     |
| **漏洞名称** | RabbitMQ OAuth2 令牌端点代理认证绕过漏洞 |     |     |
| **漏洞编号** | QVD-2026-118175 |     |     |
| ****公开时间**** |     | ****使用量级**** | 万级  |
| **奇安信评级** | **高危** | **CVSS 3.1分数** | **9.8** |
| **威胁类型** | 身份认证绕过 | **利用可能性** | ****高**** |
| **POC状态** | **已公开** | **在野利用状态** | 未发现 |
| **EXP状态** | **已公开** | **技术细节状态** | **已公开** |
| **危害描述：** 攻击者成功利用该漏洞后，可获得以下能力，以 broker 自身 confidential client 身份铸造任意 scope 的 JWT；接管管理面，创建持久化管理员账户、修改用户与权限、查看和操作全部 vhost、队列、交换器与绑定；以 RabbitMQ 节点权限进一步访问内部网络、配置文件和下游系统，形成横向移动跳板。 |     |     |     |

**01**

**漏洞详情**

**\>** **\>** **\>** **\>**

**影响组件**

RabbitMQ 是广泛使用的开源消息队列与流处理中间件，支持 AMQP 0-9-1、AMQP 1.0、MQTT 等多种协议。其管理插件（rabbitmq_management）提供 Web 管理界面和 HTTP API，常用于集群监控、用户与权限管理、队列与交换器运维。RabbitMQ 4.x 支持通过rabbitmq_auth_backend_oauth2 接入 OAuth2/OpenID Connect 单点登录。

**\>** **\>** **\>** **\>**

**漏洞描述**

近日，奇安信CERT监测到官方修复RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)，该漏洞允许未认证的远程攻击者通过管理插件的 token 代理接口，以 broker 配置的 confidential client 身份向 IdP 申请管理员令牌，从而绕过身份认证并完全接管 RabbitMQ。目前该漏洞PoC和技术细节已公开。鉴于该漏洞影响范围较大，建议客户尽快做好自查及防护。

**\>** **\>** **\>** **\>**

**利用条件**

1、管理插件已启用，且攻击者可访问管理端口（默认 15672/TCP）；

2、已按官方文档配置 OAuth2/SSO 管理集成，启用了 rabbitmq_auth_backend_oauth2，并配置了 management.oauth_client_secret；

3、IdP 向该 confidential client 授予管理员 scope（官方 OAuth2 参考配置中的常见做法）。

**02**

**影响范围**

**\>** **\>** **\>** **\>**

**影响版本**

4.4.0 <= rabbitmq-server < 4.4.1

4.3.3 <= rabbitmq-server < 4.3.8

4.2.9 <= rabbitmq-server < 4.2.13

**03**

**复现情况**

目前，奇安信CERT已成功复现RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)，截图如下：

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/10f79c315e76bafd.png)

**04**

**受影响资产情况**

奇安信鹰图资产测绘平台数据显示，RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)关联的国内风险资产总数为161420个，关联IP总数为36326个。国内风险资产分布情况如下：

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8e2005376ecf77b0.png)

RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)关联的全球风险资产总数为187879个，关联IP总数为53934个。全球风险资产分布情况如下：

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e910ca0add239888.png)

**05**

**处置建议**

**\>** **\>** **\>** **\>**

**安全更新**

官方已发布安全补丁，请及时更新至最新版本：

rabbitmq-server >= 4.4.1

rabbitmq-server >= 4.3.8

rabbitmq-server >= 4.2.13

下载地址：

https://github.com/rabbitmq/rabbitmq-server

临时缓解措施：

在完成升级前，可采取以下措施降低风险：

1、移除 management.oauth_client_secret：该配置缺失时，代理会因 no_client_secret 拒绝请求；但会影响依赖 confidential client 的 OAuth2 管理登录，需评估业务影响；

2、在管理端口前增加统一身份认证、VPN、堡垒机或 IP 白名单，禁止互联网直接访问 15672/TCP；

3、若管理 UI 不需要 OAuth2/SSO，临时关闭 management.oauth_enabled；

4、在边界设备或 WAF 上限制对 /js/oidc-oauth/token-endpoint/ 的匿名 POST 请求，重点关注 grant_type=client_credentials、grant_type=password 以及异常 scope 参数；

5、对管理端口启用 TLS 并限制来源地址，避免管理 API 直接暴露。

注意：仅修改 OAuth2 client secret 不能消除风险；攻击者仍可通过代理让 broker 使用新 secret 申请令牌。必须升级至安全版本，或在管理端口前增加认证。

**\>** **\>** **\>** **\>**

**产品解决方案**

**奇安信开源卫士已支持**

奇安信开源卫士20261201.1569 版本已支持对RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)的检测。

**奇 **安信网神网络数据传感器系统产品检测方案****

奇安信网神网络数据传感器（NDS5000/7000/9000系列）产品，已具备该漏洞的检测能力。规则ID为：8856，建议用户尽快升级检测规则库至2612011500或以上。

**奇安信天眼检测方案**

奇安信天眼新一代安全感知系统已经能够有效检测针对该漏洞的攻击，请将规则版本升级到3.0.1201.15195或以上版本。规则ID及规则名称：

0x10022B52，RabbitMQ OAuth2 认证绕过漏洞(QVD-2026-118175)。奇安信天眼流量探针规则升级方法：系统配置->设备升级->规则升级，选择“网络升级”或“本地升级”。

**奇安信自动化渗透测试系统检测方案**

奇安信自动化渗透测试系统已经能够有效检测针对该漏洞的攻击，请将插件版本和指纹版本升级到202612042329以上版本。规则名称：RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)。奇安信自动化渗透测试系统规则升级方法：系统管理->升级管理->插件升级（指纹升级），选择“网络升级”或“本地升级”。

**奇安信网站应用安全云防护系统已更新防护特征库**

奇安信网神网站应用安全云防护系统已全局更新所有云端防护节点的防护规则，支持对RabbitMQ OAuth2 令牌端点代理认证绕过漏洞(QVD-2026-118175)的防护。

**06**

**参考资料**

\[1\]https://github.com/rabbitmq/rabbitmq-server/security/advisories/GHSA-cfvg-5q96-8mhm

**07**

**时间线**

2026年12月01日，奇安信 CERT发布安全风险通告。

**08**

**漏洞情报服务**

「奇安信漏洞情报平台」重磅上线，诚邀您来体验：

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/e616a06216d42af4.webp)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/4da2ae667d6d9a86.webp)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e68ca6f03e5cb656.webp)

**奇安信 CERT**

**致力于** 第一时间为企业级用户提供 **权威** 漏洞情报和 **有效** 解决方案。

点击↓，到 **ALPHA威胁分析平台** 订阅更多漏洞信息。
