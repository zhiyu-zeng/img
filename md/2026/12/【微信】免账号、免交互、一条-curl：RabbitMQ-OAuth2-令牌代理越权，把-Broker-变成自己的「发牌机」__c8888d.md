---
title: 【微信】免账号、免交互、一条 curl：RabbitMQ OAuth2 令牌代理越权，把 Broker 变成自己的「发牌机」
source: https://mp.weixin.qq.com/s/sU73AkQlPrmrcHLLsxxIWQ
source_host: mp.weixin.qq.com
clip_date: 2026-12-03T21:29:18+08:00
trace_id: 8decc87e-eb7b-4f7d-b16e-02436518b60a
content_hash: c31c65ca05ac2da8617ebb59925db29f638aabe52de329892d3e0d13661f3212
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 42b75244-d011-816f-aa04-f2385634048c
ioc:
  cves: []
  cwes:
    - CWE-306
  hashes: []
  domains: []
  tools: []
  techniques: []
---

**网络安全007** *2026年12月1日 17:56*

**一句话摘要：Broker 被当成了「无门槛代持密钥的发牌机」。** 缺陷不在身份提供方，而在 RabbitMQ 把这条换牌路由忘记加认证，还顺手替调用方补上了自己那份最机密的密钥。

2026 年 11 月 27 日，RabbitMQ 项目在 GitHub Security Advisories 上发布了一则严重（Critical）级别公告：编号 GHSA-cfvg-5q96-8mhm，官方 CVSS v4 评分 9.1，漏洞类型 CWE-306（关键功能缺少认证）。

它的问题点不在协议实现、不在密码学，也不在反序列化，而是管理插件里一个本不该对外开放的 HTTP 路由。在按官方文档正常配置了 OAuth2 单点登录的部署上，任何能访问 15672 端口的匿名请求，都可以让 Broker 用它自己的 confidential client 密钥去身份提供方换一张令牌，而这张令牌的 scope 由请求方自行填写。

拿到令牌后，攻击者既能用它打满管控面（查询、创建持久化管理员账号），也能把同一串 JWT 塞进 AMQP 0-9-1 的 SASL PLAIN 口令位继续握手，从而对所有 vhost 的队列执行读取、伪造与清空。

01　你猜：RabbitMQ 为什么会自己管令牌

RabbitMQ 是典型的「一个进程两套门面」架构：AMQP 0-9-1（以及 MQTT / STOMP 等）监听面负责业务消息流，管理插件在 15672 上同时提供 Web UI 与 /api 管理接口。企业里最常见的做法是开启 `auth_backends.1 = oauth2` ，把用户体系整体交给企业 IdP：登录管理界面时跳转到 IdP 走授权码流程，拿到 JWT 后由 RabbitMQ 校验签名与 scope，再把 scope 映射成 RabbitMQ 自己的 tags 与 vhost 权限。

管理界面本身是个跑在浏览器里的单页应用。让 SPA 直接持有 confidential client 的 `client_secret` 显然不安全，于是官方文档给出的方案里，管理插件内置了一个「令牌端点代理」：浏览器把换取令牌所需的表单参数交给 Broker，由 Broker 在服务端补上客户端密钥后转发给 IdP 的 token 端点，再把响应回传给前端。这个代理的路径形如 `/js/oidc-oauth/token-endpoint/<resource-server-id>` 。

设计意图很合理：密钥不进浏览器。问题在于——这条路径本身，谁都能调。它前面没有任何认证，却持有整个部署里最机密的那把钥匙。

02　漏洞速览

|     |     |
| --- | --- |
| 漏洞名称 | RabbitMQ OAuth2 未授权令牌获取漏洞 |
| 漏洞编号 | GHSA-cfvg-5q96-8mhm（官方公告截至发稿未见同步分配的 CVE 编号） |
| 披露时间 | 2026-11-27（公告由 michaelklishin 发布，报告注明借助 AI 辅助完成） |
| 漏洞类型 | CWE-306　Missing Authentication for Critical Function（关键功能缺少认证） |
| CVSS 评分 | 官方 **9.1 Critical** （CVSS v4：AV:N / AC:L / AT:P / PR:N / UI:N，受影响系统机密性与完整性 High、可用性 None） |
| 受影响版本 | `` >= 4.4.0, < 4.4.1｜`>= 4.3.3, < 4.3.8`｜`>= 4.2.9, < 4.2.13` `` |
| 修复版本 | **4.4.1｜ **4.3.8** ｜ **4.2.13** （4.2.13 仅通过企业支持渠道提供）** |
| 利用前提 | 启用 rabbitmq_management 与 rabbitmq_auth_backend_oauth2；管理端口网络可达；IdP 对该客户端授予了管理员级 scope |
| PoC / EXP | 已公开 |
| 在野利用 | 暂未发现 |

需要特别强调一条：公告明确指出， **受影响配置就是官方文档里的那一套** （oauth2 backend 已启用、IdP 侧配置了 resource server、 `management.oauth_client_secret` 已设置），不涉及任何运维配错。也就是说，照着文档把 SSO 配得越标准，落在这个漏洞的打击半径内就越准。

03　根因：三处代码叠加，缺一环都炸不起来

官方公告直接给出了 v4.4.0 tag 上的源码位置，这条链的严谨之处在于三处缺陷必须同时成立：

-   **路由未挂认证上下文。** `deps/rabbitmq_management/src/rabbit_mgmt_dispatcher.erl:52-55`
    
    注册 token-endpoint 路由时不带认证上下文，整条代理链路对匿名请求直接开放。
    
-   **处理器没有实现授权回调。** `deps/rabbitmq_management/src/rabbit_mgmt_oauth_token_proxy.erl:88-131`
    
    中的 `handle_token` 与 `forward_token_request` 读取未认证的请求体并原样转发；所有受保护的管理资源都实现了 `is_authorized/3` 回调，唯独这个模块没有实现，因此它不在鉴权覆盖范围内。
    
-   **自动补投客户端密钥。**
    
    同文件的 `inject_client_secret` （v4.4.0 的 125-131 行）：只要调用方没提供 `client_secret` ，就把配置里的 `management.oauth_client_secret` 追加进请求体；而调用方给出的其余表单参数——包括 `scope` ——原样中继。
    

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6c910f05b4c17b3a.png)

图 1　三处缺陷的定位与官方修复要点（源码行号摘自公告 v4.4.0）

把这三段串起来读，结论非常直白：RabbitMQ 在一个匿名可达的 HTTP 入口上，充当了一个「已认证」的 confidential OAuth2 client，并且允许调用方自由填写 scope。只要 IdP 对该客户端签发了管理员级 scope（官方 OAuth2 指南里的参考配置就是如此），换回来的就是一张签过名的、带 `administrator` 语义的合法令牌——它不是伪造的，也不是绕过校验的，而是 IdP 正儿八经签发的。

**官方修复（PR #17937，随 4.4.1 发布）** 新增 check_grant_type，把代理可中继的授权类型收紧到 authorization_code 与 refresh_token，匿名方再也无法借 client_credentials / password 让 Broker 代持密钥换牌。报告中另有两项被单独 triage、不计入本公告：伪造 code / refresh_token 中继的 IdP 侧责任，以及令牌校验时的 iss 断言（已列入 backlog）。

04　攻击链路：从一条 curl 到全量队列

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4847ebbefc69c661.png)

图 2　匿名请求如何被 Broker「代为签名」成管理员令牌，并横向穿透管控面与数据面

官方公告给出的四步验证过程全程只用 curl，测试环境是官方镜像 `rabbitmq:4.4.0-management` （Erlang/OTP 29.1.2）。

**第一步：不带任何凭据换令牌。** 没有 Authorization 头，也没有 client_secret，只填 `grant_type` 和公开的 `client_id` ：

curl -s -X POST "http://HOST:15672/js/oidc-oauth/token-endpoint/rabbitmq" \\ -d "grant_type=client_credentials" -d "client_id=my_spa_client"

返回 200，body 里就是 `{"access_token":"eyJ...","token_type":"Bearer",...}` 。值得注意的是 IdP 侧的请求日志：这条请求看起来来自 Broker，密钥也由 Broker 注入——从 IdP 的视角看，这是一次完全合法的机密客户端调用。也就是说，IdP 的审计日志不会报警，异常点被 Broker 这层「代理」洗白了。

**第二步：证明权限真的够。** 把令牌带上打管理接口：

curl -s "http://HOST:15672/api/whoami" -H "Authorization: Bearer <token>"

响应 200， `{"name":"...","tags":["administrator"],"is_internal_user":false}` 。复现中，匿名换取到的令牌 scope 直接是 `rabbitmq.tag:administrator` 加上 configure / read / write 的全通配，判据即「whoami 返回的 tags 含 administrator」。

**第三步：写操作落地，形成持久化。** 创建一个新的管理员账号：

curl -s -X PUT "http://HOST:15672/api/users/poc" \\ -H "Authorization: Bearer <token>" -H "content-type: application/json" \\ -d '{"password":"Poc12345678!","tags":"administrator"}'

官方验证结果为 201 Created；复现中对应 PUT 创建后门管理员返回 204，随后用新账号访问 GET /api/overview 得到 200，确认可以登录。到这一步，攻击者已经不依赖那张临时令牌了——一个不属于任何人的管理员账号被永久写进了 Broker 的用户表。

**第四步：跨监听面，打穿数据面。** 把同一串 JWT 放进 AMQP 0-9-1 的 SASL PLAIN 口令位（ `\x00user\x00<jwt>` ）对 AMQP 端口发起握手，握手正常完成，随后 declare / publish / consume / purge / delete 在所有 vhost 上全部可用。这一步能成立的原因在代码里也写清了： `deps/rabbitmq_auth_backend_oauth2/src/rabbit_auth_backend_oauth2.erl:433-442` 会从 password 属性读取令牌，而受众（audience）校验只负责解析出 resource server，并不与该令牌被签发时面向的监听面绑定——一张「管平台的牌」因此在「传消息的门」上同样有效。

**影响可以拆成三层，且均在测试中被验证：** 其一，用 Broker 自身的机密客户端身份换取任意 scope 的签名 JWT；其二，管控面完全接管，包括执行管理员动作与创建持久化管理员账号；其三，数据面完全接管，所有 vhost 的消息可被读取、伪造与销毁。消息中间件失陷从来不是「一个服务挂掉」这么简单：下游应用可能把攻击者伪造的消息当作合法指令执行，被清空的队列则让对应业务流程静默中断。

05　受影响的到底是哪些资产

受影响的必要条件有三个，逐条对照就能把资产范围收敛出来：管理插件开启且端口可网络访问；配置了 `management.oauth_enabled = true` 与 `management.oauth_client_secret` ；IdP 为该客户端授予了管理员级 scope。三者缺一，风险面会明显缩小，但都不该成为不升级的理由。

公告给出的最小配置形态（值按你的 IdP 替换）大致如下，可以直接拿去比对生产配置：

management.oauth_enabled = true management.oauth_client_id = my_spa_client management.oauth_client_secret = <the confidential client secret> management.oauth_provider_url = https://<idp-host> management.oauth_resource_servers.1.id = rabbitmq auth_backends.1 = oauth2 auth_oauth2.resource_servers.1.id = rabbitmq auth_oauth2.resource_servers.1.oauth_provider_id = default auth_oauth2.oauth_providers.default.issuer = https://<idp-host> auth_oauth2.oauth_providers.default.jwks_uri = https://<idp-host>/jwks.json auth_oauth2.oauth_providers.default.token_endpoint = https://<idp-host>/token

资产自查里有个高频误判值得单说： **管理界面暴露在公网，并不等于已经被入侵。** 前者只是攻击面，后者需要证据。正确做法是先做指纹确认（是否 4.4.0 / 4.3.3-4.3.7 / 4.2.9-4.2.12、是否走了 OAuth2 管理认证），再去翻 IdP 侧的令牌签发日志——重点看签发来源是不是 Broker 自己、grant_type 是不是 client_credentials / password、scope 是否异常抬高；随后核对 RabbitMQ 用户表里有没有来路不明的管理员、队列是否有来源不明的消费与 purge 操作。

06　修复与临时处置

| 处置类型 | 具体动作 |
| --- | --- |
| 按分支升级 | 4.4.x 升至 4.4.1；4.3.x 升至 4.3.8；4.2.x 升至 4.2.13（该版本仅通过企业支持渠道提供，仍在用 4.2.x 的团队需一并评估迁移到受支持分支） |
| 临时缓解一 | 在不影响正常登录流程的前提下评估移除 `management.oauth_client_secret` ：密钥不在，代理就没有可代持的身份。注意这会改变 SSO 登录路径，务必先在测试环境验证 |
| 临时缓解二 | 在管理端口前增设一层认证（反向代理认证、零信任网关、VPN 白名单），确保匿名请求到不了这条路由 |
| 长期加固 | 收紧 IdP 侧客户端的 scope 授予范围，避免任何客户端默认拥有 administrator；对 token 端点的 grant_type 做白名单；让受众（audience）与监听面绑定，避免「一张牌开两扇门」 |
| 应急排查 | 核查 IdP 异常令牌签发记录；核对 RabbitMQ 用户表是否出现陌生管理员；排查队列异常消费与 purge 操作 |

**升级前先做一次快照级取证：** 导出当前用户表与 vhost 权限、留存 IdP 近期令牌签发日志。一旦确认存在异常令牌签发或陌生管理员账号，应把它当作「已发生入侵」来处置——重装 Broker、轮换 `oauth_client_secret` 、在 IdP 侧吊销对应客户端并重新签发，而不是仅仅把版本升上去。

**参考来源**

\[1\]https://github.com/rabbitmq/rabbitmq-server/security/advisories/GHSA-cfvg-5q96-8mhm

本文章仅做网络安全技术研究使用！另利用网络安全007公众号所提供的所有信息进行违法犯罪或造成任何后果及损失，均由 **使用者自身承担负责**，与网络安全007公众号 **无任何关系**，也不为其负任何责任， **请各位自重！** 公众号发表的一切文章如有侵权烦请私信联系告知，我们会立即删除并对您表达最诚挚的歉意！感谢您的理解！ **让我们一起为中国网络安全事业尽一份自己的绵薄之力！**

\---推荐阅读---

[攻防演习系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=4480577090483748870#wechat_redirect)

[技术文章系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=4483666897053253633#wechat_redirect)

[未授权漏洞系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=4483456618323345413#wechat_redirect)

[HW专项系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=4483461171911426059#wechat_redirect)

[应急响应系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=2735815599062548484#wechat_redirect)

[工具推荐系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=4483471065368592394#wechat_redirect)

[漏洞通告系列](https://mp.weixin.qq.com/mp/appmsgalbum?__biz=MzI1NTE2NzQ3NQ==&action=getalbum&album_id=4728706414628405252#wechat_redirect)

写作不易，分享快乐

期待你的 **分享** ● **点赞●在看 **●关注 **●收藏******

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/83ab473b1bb6a41e.png)

漏洞通告系列 · 目录

作者提示: 个人观点，仅供参考
