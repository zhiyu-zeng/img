---
title: 【微信】域控与区域控服务间鉴权：SOME/IP、DDS 与访问控制矩阵
source: https://mp.weixin.qq.com/s/PL_yaLCtc2oFPvPX9xivGg
source_host: mp.weixin.qq.com
clip_date: 2026-12-01T01:45:52+08:00
trace_id: 1233ccb9-1391-465e-bd58-18a1874d2145
content_hash: a626184eb6125ad484eaccf265648d5862f11b4803b14f68cc5058659cba0ede
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 13
  succeeded: 13
  failed_urls: []
notion_page_id: 42875244-d011-81da-a3f7-f6ef34205bce
ioc: null
---

**谈思实验室** *2026年11月28日 17:32*

谈思实验室

获取更多汽车网络安全资讯

**一、从信号矩阵到服务目录：鉴权缺口出现在哪里**

传统 CAN / LIN / FlexRay 网络是面向信号的：报文 ID、周期、数据长度、接收方在设计期的通信矩阵里静态定义，新增一个信号要改全网矩阵并重新做集成测试。安全边界因此比较清楚——网关按白名单转发，接收 ECU 按预定义 ID 解析，一个节点能不能发某条报文，在矩阵里就能查到。

面向服务的架构把这套约束松开了。SOME/IP、DDS 一类中间件用服务发现（Service Discovery）在运行时建立调用关系：提供者广播 OfferService，消费者发 FindService 找服务，再 SubscribeEventGroup 订阅事件或调用方法。服务与 ECU 的对应关系不再是静态表，而是运行时形成的一张「目录」。

原生 SOME/IP 规范定义的是服务发现、事件、RPC 与序列化，没有内置身份认证、报文完整性校验与防重放机制。它跑在车载以太网上默认是明文：报文可被窃听、可被改写、可被重复发送，陌生节点也能尝试订阅。协议本身不提供安全，安全必须在工程配置里一层一层加上去。这正是「服务目录人人可写」这句话的技术含义。

**二、中央计算与区域控制器的信任边界分层**

典型的新一代拓扑是中央 HPC 加若干区域控制器：前舱区、座舱区、后部与动力区各有区域节点，之间以车载以太网（常配 TSN 做确定性调度）作骨干，区域之下仍保留 CAN、LIN 等传统信号网络，由区域控制器做信号与服务的转换。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5a5cc76fec72688b.png)

图 1｜适用于区域架构的车载网络拓扑示意

这带来一个很实际的分层问题：中央 HPC 上跑的是 Adaptive Platform 应用进程，区域控制器上多为 Classic Platform 的静态配置，两侧对「一次调用是否合法」的判断依据并不相同。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4972526fbc40c0e0.png)

一条容易踩的坑是「网关拦住了就等于服务安全」。VLAN 划分、Service ID 白名单、速率限制能挡住相当一部分噪声与扫描，但它们回答的是「这个包来自哪个网段」，不是「这个进程凭什么调用这个高权限方法」。服务级鉴权得单独做。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/17df5553d5510686.jpg)

图 2｜域控制器主板实物

**三、SOME/IP-SD 的服务发现授权与白名单**

SOME/IP 的报文头把「是什么服务」与「是哪一个实例」分开：Message ID 为 32 位，高 16 位是 Service ID，低 16 位是 Method / Event ID；Request ID 为 32 位，高 16 位 Client ID，低 16 位 Session ID；其后是 Protocol Version（通常为 0x01）、Interface Version、Message Type、Return Code，再往后是按 ARXML 接口契约序列化的 Payload。这些字段的具体取值与保留值随 AUTOSAR 版本与供应商实现而变，集成时以所选版本的接口契约为准。

服务发现层的防护，核心是让「谁能往目录里写」变成可配置、可审计的事。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ce1d550892792ceb.png)

图 3｜SOME/IP 服务发现交互流程

这里有两个粒度必须分清：节点级认证回答「这个 ECU 能不能接入网络」，服务级认证回答「这个节点能不能调用这一项服务」。只做前者，等于给所有接入节点发了一张通用的门票；后者才是越权调用真正的闸门。公开研究里被反复复现的一类链路，正是攻击者改掉 Offer 里的 Endpoint 后重发，让客户端把请求送到自己那里——它不需要破解任何密码，只需要服务发现层不校验来源。

**四、方法调用、事件订阅与报文级防护**

服务发现通过之后，调用链仍需要三层独立的保护。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f585c0d8b40fd884.png)

SecOC 给敏感 Method 附加 MAC 与新鲜值，解决的是「报文没被改过、不是旧的」；单靠 MAC 拦不住重放，量产方案一般再叠加单调计数器或时间戳与接收窗口，序列号不在合法窗口内直接丢弃。反序列化入口必须做严格的长度合法性校验——\`Length\` 字段与实际剩余长度不符、Payload 长度越界，是畸形报文触发越界读写或内存耗尽最常见的入口。

传输层方面，TLS 1.3 仅支持 AEAD 套件，车载常见选择是 \`TLS\_AES\_128\_GCM\_SHA256\`（HSM 普遍有 AES 硬件加速，车规主流）、\`TLS\_AES\_256\_GCM\_SHA384\`（更高安全等级、开销略大），以及 \`TLS\_CHACHA20\_POLY1305\_SHA256\`（用于无 AES 硬件加速的外接或低端设备）。认证方向也要写进配置：单向认证只适用于客户端拉取公开数据一类场景，远程诊断、刷写与控车类链路应默认双向认证，否则伪造服务器就能把会话接过去。

事件订阅同样需要分级。服务提供者收到 SubscribeEventGroup 时，应基于订阅者身份判断其是否有权订阅该事件组：诊断工具可以订阅全部事件，普通信息娱乐域节点只应订阅非安全相关事件。把「能连上」直接当成「能订阅」，是 SOA 改造里最常留下的越权口子。

还有一处配置细节值得单独验收：SecOC 密钥同步失败时，系统应降级到只读或拒绝服务，而不是为保证可用性回落到「无验证」模式。回落到无验证，等于前面所有 MAC 与新鲜值配置在故障状态下集体失效。

**五、AUTOSAR AP 的 IAM 与 PEP / PDP 判决链**

Adaptive Platform 把服务鉴权做成了一条显式的判决链：应用发起访问 → PEP（策略执行点）截断控制流 → PEP 通过 Execution Management 与操作系统机制识别请求者身份 → 把 Subject、Resource、Action、Environment 交给 PDP（策略决策点）→ PDP 依据 Manifest 中的 Intents 与 Policy 返回 Allow / Deny → PEP 放行或拒绝并记录。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2b7dd0407562f76.png)

图 4｜AUTOSAR Adaptive Platform 分层架构

这条链里最容易被工程实现绕过的，是 PEP 的位置。AUTOSAR IAM 的工程约束里有几条硬红线：PEP 必须位于对象进程、操作系统或 AP 基础平台进程之一，不得运行在请求者自己的进程里，理由是 Adaptive Application 被视为「可能已被攻陷」，应用不能判决自己的请求，也不能伪造身份或改写策略；运行时要阻止应用绕过 AUTOSAR 定义的 API 直连服务实例；应用不得读取其他应用的权限信息；Policy 不属于 AUTOSAR 元模型、可由实现自定义，但 PDP 必须能同时取得 Intents 与 Policy。

部署层还能看到更具体的工程痕迹：设计期有 \`GrantDesign\` 元类，平台级落为 \`Grant\`；\`ComMethodGrant\` 允许进程执行服务接口方法，\`ComOfferServiceGrant\` 允许进程请求提供服务实例；本地 IAM 需先配置显式 IPC，再由守护进程以启用 IAM 的参数配合扁平策略文件运行，配置文件路径由环境变量决定。这些接口名与文件名对应具体的平台实现，集成时随所选 AUTOSAR 版本与供应商交付物而定。

「Grant 缺失时默认放行还是拒绝」「服务发现与方法调用是否都强制过 PDP」，在不同版本与供应商实现里并不完全一致，需要按项目交付物逐项确认。

**六、DDS Security 的插件链与 Topic 级权限**

当中央计算节点内部采用 DDS 做进程间通信时，鉴权模型与 SOME/IP 不同。DDS Security 把安全能力抽象成四个插件，串成一条信任链。

认证插件在 SPDP 匹配之后，通过内置的 Stateless Message Topic 完成握手；访问控制插件按 Permissions 文档检查 subject 是否被允许在当前 Domain 操作对应 Topic；密码插件才基于协商出的会话密钥保护后续流量。四者顺序不能颠倒，任何一环跳过，后面就失去身份依据。

保护级别要逐字段配置，不能只改一个总开关。常见的三类是 \`NONE\`（无完整性无机密性）、\`SIGN\`（有完整性有来源认证、无机密性）、\`ENCRYPT\`（完整性与机密性都有）。一个高频错误是把 \`data\_protection\_kind\` 设成 ENCRYPT，却把 \`discovery\_protection\_kind\` 留在 NONE——此时 SEDP 端点信息仍可被抓包分析，元数据先漏了。遥测类数据有时 SIGN 已够，机器人控制指令、远程诊断这类数据只签名不加密，在多数安全评估里过不了。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0273c01285acb23a.png)

图 5｜DDS 以数据为中心的发布订阅模型

在 AUTOSAR AP 里，这套机制与平台配置有映射关系：ARXML 中定义的通信安全策略映射为 Governance，服务接口权限映射为 Topic 访问规则，进程身份由 Execution Management 加载为 X.509 证书，证书生命周期（加载、更新、吊销）也由 EM 管理，OTA 场景下可支持证书热更新而无需重启进程。这些映射对应一种具体的集成方案，随所选规范版本与中间件实现而变化。

**七、混合绑定下的策略不一致与桥接风险**

量产平台很少只用一种中间件。一种常见组合是：中央 HPC 与外部传感器 ECU、执行器 ECU 之间走 SOME/IP，利用成熟的 AUTOSAR 生态；SoC 内部进程间走 DDS over Shared Memory 做零拷贝；再由一个控制进程充当 DDS ↔ SOME/IP 桥，透明转发跨域消息。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/515bf4e4213f0753.jpg)

图 6｜车载以太网服务发现与跨域调用示意

桥接点是最容易丢权限的地方。SOME/IP 侧的授权粒度是 Service ID / Method ID 与 ECU 身份，DDS 侧是 Domain / Topic 与 subject 身份，两套策略在桥上翻译时，往往被压成一句「允许转发」。原本在 DDS 侧按 Topic 区分的读写权限，到了 SOME/IP 侧可能合并成一个方法；反过来，SOME/IP 侧按订阅者分级的事件权限，过桥之后也可能变成全员可读。

混合绑定的验收项因此比单协议多一条：不只测「允许的是否通过、拒绝的是否拦下」，还要测「同一主体在两侧的权限是否一致」，以及「一侧吊销之后，另一侧是否在可接受的窗口内同步失效」。

**八、研究结论的适用范围**

公开材料里关于服务发现欺骗、畸形报文 DoS 与未授权服务调用的研究，绝大多数来自实验网络、台架、仿真与原型实现：有针对 SOME/IP 组播 SD 泄露服务与 Endpoint 对应关系、改 Endpoint 重发 Offer 的中间人分析；有按攻击类型、发起时机与报文类别组合出数十种攻击模式并在真实设备上评估服务端欺骗检测的工作；有穷举 SD 状态转移模型后指出可使服务提供或使用失效的 DoS 路径；也有用流量采集与异常检测识别 0-TTL OfferService 撤销合法服务、再重新指向攻击者 Endpoint 的方案。

这些工作证明的是「在给定实现、给定配置、给定网络条件下路径可行」，不等于某款量产车已被这类手法攻击过，也不等于某家车企的 SOA 部署存在已确认漏洞。攻击是否成立，高度依赖实现是否符合 SD 规范、是否部署了白名单与源地址校验、以及服务级鉴权有没有真正生效。把论文里的检出率或攻击成功率直接搬成整车安全指标，会同时越过技术边界与事实边界。

标准与法规在这一层给的是风险管理与可追溯要求：ISO/SAE 21434 与 UN R155 要求对网络安全风险做全生命周期管理，UN R156 与 ISO 24089 要求更新与配置可追溯，功能安全标准要求安全机制与故障反应可论证。它们并不规定某款车必须采用哪一种中间件、哪一种密码套件或哪一种异常检测阈值。具体选型、阈值与降级策略，仍要由 TARA 与集成验证来定。

**九、工程验收项**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/368fb0e542632b34.png)

服务间鉴权最容易失守的地方，不是密码算法不够强，而是整套系统把「能连上」当成了「被授权」。把接入、发现、调用、订阅、桥接、审计这六处各自该回答的问题分开写进配置，再逐项做负向测试，中央计算带来的灵活性才不会同时变成一张谁都能改写的目录。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/71486a9ea46cce7e.jpg)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b580c3251c4e8561.png)

**end**

**专业社群**

**部分入群专家来自：**

**新势力车企：**

特斯拉、理想、极氪、小米、零跑汽车、阿维塔汽车、智己汽车、小鹏、岚图汽车、蔚来汽车、吉祥汽车、赛力斯......

**外资传统主流车企代表:**

大众中国、大众酷翼、奥迪汽车、宝马、福特、戴姆勒-奔驰、通用、保时捷、沃尔沃、现代汽车、日产汽车、捷豹路虎、斯堪尼亚......

**内资传统主流车企：**

吉利汽车、上汽乘用车、长城汽车、上汽大众、长安汽车、北京汽车、东风汽车、广汽、比亚迪、一汽集团、一汽解放、东风商用、上汽商用......

**全球领先一级供应商：**

博世、大陆集团、联合汽车电子、安波福、采埃孚、科世达、舍弗勒、霍尼韦尔、大疆、日立、哈曼、华为、百度、联想、联发科、普瑞均胜、德赛西威、蜂巢转向、均联智行、武汉光庭、星纪魅族、中车集团、潍柴集团、地平线、紫光同芯、字节跳动、......

**二级供应商(500+以上)：**

中科数测、ETAS、BlackDuck、NXP、上海软件中心、Deloitte、奇安信、为辰信安、云驰未来、信长城、泽鹿安全、纽创信安、复旦微电子、天融信、奇虎360、中汽中心、中国汽研、上海汽检、加特兰微电子、浙江大学......

**人员占比**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2a71230319d91491.png)

**公司类型占比**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/191257f34977757e.png)

**文章**

## 不要错过哦，这可能是汽车网络安全产业最大的专属社区！

[关于涉嫌仿冒AutoSec会议品牌的律师声明](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247531034&idx=2&sn=e466ca3e7c2927a91dd9a81be705afe1&chksm=e9273ec1de50b7d7f540ae2e4c255bfb42f842228a87f7dbc65297027a878544a9e796e09cf6&scene=21#wechat_redirect)

[一文带你了解智能汽车车载网络通信安全架构](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247517280&idx=2&sn=8bfafb17871598c9cc0041bc9ee5f65d&chksm=e927c0bbde5049ad8cdb3647f6cdfce00c2db7a7b484941027bb7edf3128e4eaa74d6727dd46&scene=21#wechat_redirect)

[网络安全：TARA方法、工具与案例](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247502093&idx=1&sn=ec4b373a33ca04d79afbb0b0b880bd4e&chksm=e9278dd6de5004c01bdd83ad0dd89c3549c7ae2ceb362959dbcb159324b2593d70bce78d82a9&scene=21#wechat_redirect)

[汽车数据安全合规重点分析](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247519068&idx=1&sn=78c66e13bd8798afd46c766b8f18abe7&chksm=e927cf87de504691c816f78b55daf93bdfb72fc1cb870d926de8b471eb3e1be61058498327b1&scene=21#wechat_redirect)

[浅析汽车芯片信息安全之安全启动](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247512151&idx=1&sn=7fabbeeec206ce615a5a3c574bed4c43&chksm=e927f48cde507d9ab6bfd4b8389b5eafea37586707682bfe60f294feb54e1c36cb07bad4d26d&scene=21#wechat_redirect)

[域集中式架构的汽车车载通信安全方案探究](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247519952&idx=2&sn=709860de942501f20e923d15330ced9a&chksm=e927ca0bde50431df0b47ad1a2da63bf98ee637c9c00482145fbdb8755851b61421357aab4bf&scene=21#wechat_redirect)

[系统安全架构之车辆网络安全架构](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247520446&idx=1&sn=27e10e455264cecb2a1b49d91484d036&chksm=e927d465de505d73c59a6fb4cb066c7c7d07a96ef49a841ffe598c23d28be545c5874dec7de4&scene=21#wechat_redirect)

[车联网中的隐私保护问题](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247521010&idx=1&sn=94ef379e2b877551093a869cf9d4897e&chksm=e927d629de505f3f3cbc102682f7a21a82372108776d3484d8ce619f7db1aae0ab0a001b9b41&scene=21#wechat_redirect)

[智能网联汽车网络安全技术研究](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247521302&idx=1&sn=01e9311cb2c84f3e64902abf5f6e7a9e&chksm=e927d0cdde5059db5fe18c5e27f830bbb6ea6df327088082e7844aa056b05f840ad4cf6e3b5a&scene=21#wechat_redirect)

[AUTOSAR 信息安全框架和关键技术分析](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247521661&idx=1&sn=a72381e326e3a226059954c74698e0dd&chksm=e927d1a6de5058b0297b91ba77fcf34bd3c581476a0790c5e0cfbcbe026b5a7c27d700bfb1ca&scene=21#wechat_redirect)

[AUTOSAR 信息安全机制有哪些？](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247522056&idx=1&sn=bbd03def212d085f533e0301f8c86f18&chksm=e927d3d3de505ac57099d5e42fb6726cf152de9aaa9590b095895874e7a4cc806abc84cc4ebf&scene=21#wechat_redirect)

[Autosar硬件安全模块HSM的使用](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247527177&idx=1&sn=984bfc845ef51ec1f32cd12d37430621&chksm=e9272fd2de50a6c4013f84ed2257f634a505a04a27b4b27c30e5af4492d5fc3b0099216b1f7d&scene=21#wechat_redirect)

[首发!小米雷军两会上就汽车数据安全问题建言：关于构建完善汽车数据安全管理体系的建议](http://mp.weixin.qq.com/s?__biz=MzIzOTc2OTAxMg==&mid=2247519331&idx=1&sn=925d48164f1c7d2d109ee433cde6805b&chksm=e927c8b8de5041aea58f73aed311cdd3bf913bbb73d8e175ac80ae643d944709e06ec418fb52&scene=21#wechat_redirect)
