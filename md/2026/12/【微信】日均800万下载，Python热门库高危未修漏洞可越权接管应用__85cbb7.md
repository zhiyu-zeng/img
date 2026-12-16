---
title: 【微信】日均800万下载，Python热门库高危未修漏洞可越权接管应用
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352902&idx=2&sn=c2e05a740a551dd7e83bce81d2df0667&chksm=bc1ef3fa73c622b8816a81bbc7d394877ccc8c690a60e2624c1d789219d816590e87ffa26507
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:01:02+08:00
trace_id: 081e109d-ea41-4f9b-bd17-7c5e1fcef91d
content_hash: c24edf8fde8844f95fadc65c5efe26945b2dff44d4d949b2e73067498223cab2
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
notion_page_id: 43875244-d011-8129-8cc2-d2b05f0d1d1e
ioc: null
---

2026年12月10日，Trail of Bits与OpenAI的安全研究人员披露，Python库orjson存在严重漏洞，攻击者可利用这些漏洞在Python应用中执行代码或绕过访问控制。两支团队已在测试中分别独立验证了代码执行效果。

双方在联合披露公告中表示，orjson原项目尚未发布修复补丁，开发者只能选择替换该库，或使用临时修复的分支版本。

Trail of Bits估算，目前约有3000个软件包直接依赖orjson，间接依赖的软件包达17000个。该库日均下载量约为800万次。这一数字仅体现其分发覆盖范围，不代表实际受影响的应用规模。

此前报道另一款 Python JSON Logger 组件漏洞时已说明：若仅对直接安装的软件包开展审查，依赖项引入的安全风险极易被遗漏。

Part01

orjson漏洞波及Python应用

可触发代码执行与权限绕过

代码执行漏洞出现在序列化环节，也就是库将Python对象转换为JSON格式的过程中。如果应用将不可信数据传入存在漏洞的编码器，就会面临风险。这一点很关键：如果安全审查仅关注传入的JSON数据，就会漏掉另一半风险——应用在构建响应、或向其他服务发送数据时，如何处理用户可控的数据。

访问控制问题出现在反向流程中，也就是orjson读取JSON数据的环节。OpenAI在演示中展示，解析器会将一枚非管理员用户持有的JSON Web Token错误判定为授予管理员权限，而这枚Token的签名校验完全合法。

整个过程中签名验证环节并未报错，而是解析器返回了错误的权限结果，应用会基于这一错误结果做出权限判定。研究人员还发现，解析器的缓存会在不同操作间留存，导致这一错误判定结果会影响同一工作进程处理的后续请求。

这些漏洞与7月披露的FastJson漏洞存在明显区别：后者影响Java应用，且披露时已出现在野利用。本次orjson的漏洞披露仅基于研究场景的演示验证，目前尚未确认有针对生产系统的真实攻击。

Part02

多个orjson版本受影响

暂无官方补丁需及时迁移

受影响的版本包括orjson 3.13.0、全部3.12.x与3.11.x版本，最早可追溯至3.10.6。更早的版本也可能存在风险，因此降级版本并非可靠的规避方案。Trail of Bits早在8月6日就首次联系了项目维护者。

根据披露的时间线，后续官方发布的3.12.0和3.13.0版本，均未修复此前上报的漏洞。Trail of Bits建议开发者优先切换到Python内置的json模块，或在符合应用需求的场景下评估使用pydantic_core。部署前必须充分测试替代方案。

举例来说，标准json编码器返回的是文本类型而非字节类型，原有依赖字节返回值的代码需要做对应调整。Python官方文档同时建议，限制传入的不可信JSON数据大小，避免过度消耗CPU与内存资源。

无法立即完成迁移的团队，可以使用meteorjson——这是一个保留了orjson 3.13版本接口的修复分支。Trail of Bits计划在2027年5月31日前为该分支修复已确认的安全漏洞，但不承诺在此日期之后提供维护支持。

完成替换后，需要检查已安装的依赖树，确认没有其他软件包在生产环境中保留了原始版本的orjson。部署前要运行完整的测试套件，重点验证权限校验逻辑与响应格式是否正常。

参考来源：

Python Library With 8 Million Daily Downloads Has Unpatched Flaws Allowing Hackers to Take Over Apps

https://cybersecuritynews.com/python-json-library-orjson-flaws/
