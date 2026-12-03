---
title: 【微信】佛系白帽的硬功夫：用 favicon 哈希和 Server 头把厂商资产圈出来
source: https://mp.weixin.qq.com/s/x_6UumEPM8yIgLuEQsz2XA
source_host: mp.weixin.qq.com
clip_date: 2026-12-03T10:25:35+08:00
trace_id: 2cb4b66d-d893-4eda-b431-47c93c8b5f11
content_hash: 389e7be77cfec6395a00fdb3cad5b3ef09a7852318b13113cd4e2b1a28ede732
status: synced
tags:
  - 微信
  - 网络空间测绘
  - 信息收集
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: 用 favicon 的 mmh3 哈希与 Server 响应头等指纹交叉检索，把全网同源资产收敛成厂商专属清单。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 42b75244-d011-8113-8d1a-d0881aeafbbc
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 用 favicon 的 mmh3 哈希与 Server 响应头等指纹交叉检索，把全网同源资产收敛成厂商专属清单。
> 
> - **哈希口径：** Shodan 对 favicon 原始字节先做 base64 编码再算 mmh3，得到有符号 32 位整数，负数符号不能丢。
> - **检索字段：** Shodan 用 `http.favicon.hash:<hash>`，FOFA 用 `icon_hash`，ZoomEye 用 `iconhash`，Censys 有对应字段；多平台结果取并集可补漏。
> - **案例规模：** `Server: JDWS` 与 favicon 哈希 `-1216359276` 各自命中两千余条，交叉后接近该厂商完整暴露面。
> - **手工复验：** 工具报 404 可能因 UA 或路径被污染，换 UA、换路径、跟重定向再验；误报常藏未授权入口。
> - **对抗与纪律：** AI 已把 favicon 聚类流水线化；防守需隐藏版本号并治理 JA4 等底层指纹；进后台先关 Burp 爬虫，避免越界操作。

**今木信息安全** *2026年12月1日 17:30*

很多人以为"佛系白帽"就是不争排名、挖到就挖到、挖不到也不急。这只说对了一半。真正能长期佛系的，往往是有硬功夫兜底——一套稳定的信息收集方法论，让他不靠运气也能持续产出。这篇讲的就是这套功夫里最轻、最容易被忽略的两手：favicon 哈希和 Server 响应头指纹。

先立个判断：信息收集的产出差异，不在用了多少自动化工具，而在你能不能从一堆通用结果里，圈出"只属于这家厂商"的那部分资产。自动化工具跑出来的 **子域名、IP、端口**，全网谁都能跑出来；真正拉开差距的是 **业务指纹**——那些厂商自己都没意识到、却全网唯一能定位到它的小特征。

## 一、为什么自动化工具会"骗人"

先看一个真实场景。用工具对一个目标做 **子域名收集**，工具返回一堆 404。按常理，404 就是不存在，直接跳过。但手工去测，发现那台服务器其实是活的，只是对工具的 User-Agent 或路径返回了 404。顺着这个误报点手工跑目录，最后挖出一个 **未授权访问**。

这说明两件事。

### 判定维度太窄

多数工具只看状态码和响应长度，把 404 当成统一结论。但很多 **WAF**、反爬网关、甚至业务自身的路由规则，会对不同来源的请求区别对待：对爬虫 UA 返回 404，对真实浏览器返回 200；对根路径返回 404，对特定子路径返回内容。工具的"404"是一个 **被污染的信号**。

### 手工收集建立的是业务理解

你在手动翻页面、看响应、点接口的过程中，会自然理解这家厂商的 **业务结构、运营模式、技术栈**。这些理解没法从工具的输出里获得，却直接决定了你后面往哪个方向挖。 **手工收集的价值不是"更慢"，而是"更懂"**。

### 一个可复现的对照做法

\# 自动化：拿到的是一串无差别结果

subfinder -d target.com -o subs.txt

httpx -l subs.txt -status-code -title -o live.txt

\# 手工：对一个"工具说 404"的地址，换个姿势再验一次

curl -s -o /dev/null -w "%{http_code}\\n" https://host/ # 默认 UA

curl -s -o /dev/null -w "%{http_code}\\n" -A "Mozilla/5.0" https://host/ # 换 UA

curl -s -o /dev/null -w "%{http_code}\\n" https://host/admin/ # 换路径

三段 curl 的结果往往不一致。工具只会告诉你第一行，手工能看到三行之间的差异。这个差异就是 **线索**。

## 二、favicon 哈希：一个图标的全网定位

favicon 是浏览器标签页上那个 16×16 的小图标。绝大多数公司会把它做成统一品牌资产， **在所有子域名、测试环境、CDN 边缘、甚至内部系统上复用同一个图标文件**。这带来一个直接后果：同一个 favicon 文件的哈希值，能把这些散落在全网、彼此没有链接关系的资产串起来。### 哈希怎么算

Shodan 把 favicon 的哈希做成了可检索字段。核心算法是 **MurmurHash3** （即 `mmh3` 这个 Python 库），对 favicon 文件的 base64 编码求哈希。关键在编码这一步：不是直接对字节求哈希，而是先把 favicon 的原始字节做一次 **base64 编码**，再对编码结果求 mmh3。这是 Shodan 的历史口径，写错这一步算出来的值就对不上。

这里有个容易踩的坑： `mmh3.hash()` 返回的是 **有符号 32 位整数**，所以 favicon 哈希经常是负数（比如 `-1216359276` ）。查的时候负号不能丢， `http.favicon.hash:-1216359276` 和 `http.favicon.hash:1216359276` 是完全不同的两个查询。不同语言实现 mmh3 时符号处理不一致——有的返回无符号值，Python 的 `mmh3.hash` 默认返回有符号值，对不上时先确认符号口径。

import mmh3

import requests

import codecs

def favicon_hash(url: str) -> int:

r = requests.get(url, timeout=10)

\# Shodan 口径：对 favicon 原始字节做 base64 编码后再求 mmh3 哈希

return mmh3.hash(codecs.encode(r.content, "base64"))

print(favicon_hash("https://example.com/favicon.ico"))

拿到这个整数后，直接在 Shodan 搜：

http.favicon.hash:<得到的负数>

一个真实案例：某电商厂商的后台服务器响应头里有 `Server: JDWS` 这个 **自定义标签**，favicon 哈希为 `-1216359276` 。在 Shodan 搜 `http.favicon.hash:-1216359276` ，返回两千多条结果；再搜 `Server: JDWS` ，返回两千七百多条。两条查询各自都能定位到一批只属于这家厂商的资产，交叉之后基本就是它的完整暴露面。

### 为什么有效

这个手法为什么有效，拆开看有三个原因：

| 原因  | 机制  |
| --- | --- |
| favicon 复用 | 品牌资产被复制到 dev/staging/CDN/内部系统，一处部署处处同源 |
| Shodan 持续索引 | 每个带 favicon 的 HTTP 响应， `http.favicon.hash` 都被当成可检索字段存下来 |
| MurmurHash3 确定性 | 同样的字节输入永远得到同样的哈希，跨域名跨 IP 都能对上 |

有一个实测数据能说明这套手法的命中规模：拿一个厂商的 favicon 哈希去 Shodan 搜，单条查询返回的结果动辄上千——上面那个案例是两千多条。这意味着一个被复用的图标，能一次性暴露整个组织在公网上的同源资产，包括那些 DNS 枚举、证书透明日志都覆盖不到的内部测试域名。

### 要留意的地方

favicon 哈希定位到的不一定是主站， **恰恰是那些不在授权范围里、被遗忘的测试环境和旧版本服务**。这些往往没上认证、跑着老版本、是真正的 **低垂果实**。常见 favicon 位置不止根目录，还有 `/favicon.png` 、 `/assets/favicon.ico` 、 `/static/favicon.ico` 等，遇到根路径取不到图标时挨个试一遍，或者用 `curl -sL` 跟重定向。

## 三、Server 头与响应头指纹：比 favicon 更细的一层

favicon 是"图标文件"维度的指纹，Server 头是"服务软件"维度的指纹。两者定位能力不同：favicon 更接近 **品牌资产**，Server 头更接近 **技术栈资产**。

### Server 头为什么是厂商标签

大多数 Web 服务器默认在响应头里带 `Server` 字段，比如 `Server: Apache/2.4.49 (Ubuntu)` 、 `Server: Microsoft-IIS/10.0` 。如果厂商给自己的服务起了个自定义的 Server 名字——比如上面那个 `Server: JDWS` ——那这个字符串本身就是全网唯一的 **厂商标签**，比通用版本号好用得多。在 Shodan 里直接搜：

Server: JDWS

就能把这个标签下的所有资产捞出来。 **自定义 Server 标签的价值在于唯一性**： `Apache/2.4.49` 全网几十万台， `JDWS` 只有这一家在用。

### 还有哪些响应头带指纹

Server 头之外，还有几类响应头同样带指纹信息，可以一起采集：

| 响应头 | 泄露内容 |
| --- | --- |
| `Server` | Web 服务器软件与版本，可能含自定义厂商标签 |
| `X-Powered-By` | 应用框架或脚本语言（PHP / ASP.NET / Express） |
| `X-AspNet-Version` | ASP.NET 具体版本 |
| 自定义头（ `X-CDN` / `X-WAF-Rule` 等） | CDN、WAF、负载均衡产品与厂商 |
| `Via` | 反向代理/缓存节点链路 |

### 指纹叠加收敛

把 favicon 哈希、Server 头、还有这些响应头叠加起来，就能从"某个 IP 是 nginx"这种泛化结论，收敛到"这台服务器属于某家厂商的某个业务"。指纹越叠越准，误报越少。单个维度会有误报——favicon 哈希可能命中用了同一套开源模板的无关站点， `X-Powered-By: PHP/7.4` 更是满大街——但 **三个维度同时命中同一家厂商，基本就能锁死**。

## 四、一套可复现的指纹收集命令链

把上面几手串成一条链，可以直接复制执行。假设目标主站是 `target.com` ：

\# 1. 算 favicon 哈希

python3 -c "import mmh3,requests,codecs;print(mmh3.hash(codecs.encode(requests.get('https://target.com/favicon.ico').content,'base64')))"

\# 2. 拿全量响应头

curl -sI https://target.com

\# 3. 抓 Server 头（用于提炼厂商自定义标签）

curl -sI https://target.com | grep -i "^server:"

\# 4. 拿到的 favicon 哈希 + Server 标签，回 Shodan 检索

\# http.favicon.hash:<hash>

\# Server:<自定义标签>

\# 5. 对 Shodan 结果里的 hostname 去重、验证存活

shodan search --fields ip_str,port,hostnames "http.favicon.hash:<hash>" | awk '{print $3}' | sort -u | httpx -silent -status-code -title

第 5 步里 `shodan search` 需要先装 `shodan` CLI 并 `shodan init <API_KEY>` 。如果没有 Shodan API，也可以用 FOFA、ZoomEye、Censys 的等价字段：

| 平台  | favicon 哈希字段写法 |
| --- | --- |
| Shodan | `http.favicon.hash:<hash>` |
| FOFA | `icon_hash="<hash>"` |
| ZoomEye | `iconhash="<hash>"` |
| Censys | `services.http.response.favicons.shodan_hash:<hash>` |

不同平台的索引覆盖不一样，同一个哈希在不同平台可能返回不同的结果集，建议都跑一遍再并集。 **同一哈希的并集，往往能补出单一平台漏掉的资产**。

### 图标取不到怎么办

favicon 不一定在根路径的 `/favicon.ico` ，很多站点用 PNG 格式，或者放在静态资源目录里。取图标时挨个试：

for p in /favicon.ico /favicon.png /assets/favicon.ico /static/favicon.ico /images/favicon.ico /img/favicon.ico; do

code=$(curl -sL -o /dev/null -w "%{http_code}" "https://target.com$p")

echo "$p -> $code"

done

`curl -sL` 里的 `-L` 是跟重定向——不少站点的 `/favicon.ico` 会 302 到 CDN 或另一个路径，不跟重定向就取到空文件，算出来的哈希是错的。确认取到了真实图标字节再算哈希，否则就是拿一个 404 页面或空响应在算，值毫无意义。

### 结果怎么用

从 Shodan 捞回来的 hostname 列表，下一步不是直接开扫，而是 **先归类**。favicon 哈希命中的资产里，混着三类东西：正式业务、测试/预发环境、以及用了同款模板的无关站点。用 Server 头和 HTML 标题做第二次筛选，把无关站点剔掉；对剩下的 **测试环境** 重点看——它们往往没做鉴权、跑着老版本，是性价比最高的目标。整套流程跑下来，产出从"一堆 IP"变成了"一份按业务归属分好类的清单"。

## 五、克制本身就是产出策略

说回"佛系"这个词。它容易被理解成消极，但放到挖洞这件事上，克制是一套实打实的 **产出策略**，有三条硬道理。

**越界不增加价值**。拿到一个后台地址，和拿下一个 **shell**，对提交来说经常是同一个漏洞。但后者的风险完全不同：写文件、留后门、进内网，每一步都可能踩到法律边界和厂商的底线。很多报告最后被废掉，不是因为洞不真，而是因为动作越界、厂商不认。克制不是道德姿态，是 **报告存活率** 的问题。

**自动化会放大失误**。进了后台或高权限页面，Burp 的 **爬虫** 还在跑，它会把所有带参数的链接挨个请求一遍。后台里"删除""重置""批量操作"这类接口一旦被爬虫触发，就不是挖洞而是事故。所以纪律是： **进后台先关爬虫**。这一条和指纹收集是配套的——收集阶段靠自动化铺面，深入阶段靠手工收着走。

**耐心是复验的别名**。挖不到的时候，最有效的动作不是换工具，是把上一批"工具说 404""工具说没洞"的结果，用手工姿势重新过一遍。前面讲过，误报里藏着被忽略的入口。所谓"耐心点总会挖到"，翻译成工程语言就是： **把自动化结果当线索而不是结论，逐条复验**。

这三条和指纹收集放在一起看，是同一套方法论的两面：自动化负责铺开攻击面，克制负责守住纵深。铺得开、收得住，产出才稳定。这也是为什么真正能"佛系"的人，往往手里有活——他不需要靠越界和焦虑来证明自己。

## 六、AI 的介入：指纹收集正在被自动化，也正在被对抗

指纹收集这类"确定性"工作，正是 AI 最容易吃掉的环节。 **攻防两侧都在动**。

### 攻击侧：从技巧变成流水线

AI 把 favicon 哈希这一套从"手工技巧"变成了流水线。现在有专门的开源工具做这件事——读一个 favicon 文件、算 mmh3 哈希、直接生成 Shodan/FOFA/Censys 的检索式，甚至集群化"同哈希子域名"来反推哪些资产属于同一套应用。 **FavFreak、favirecon** 这类工具就是干这个的：喂进去一串 URL，它批量取图标、算哈希、按哈希聚类，再输出对应平台的 **dork**。原来手工一条条做的活儿，现在一条命令就出结果。

多智能体侦察框架再往上走一层，把 **子域名枚举、favicon 聚类、Google Dork、PDF/XLS 泄露分析** 拆给不同 agent 并行跑，用 CrewAI、LangChain 这类框架编排。侦察从"跑一个脚本"变成了"跑一个 **编排图** "。

更激进的自主渗透 **agent** 已经能在真实漏洞赏金环境里跑通"目标理解 → 攻击面识别 → 利用验证"全流程。有公开数据：一个这类系统登顶过漏洞赏金平台全球榜，运营成本被压到约 18 美元/小时，而人类专家是这个数的三倍以上；还有报告显示约六到七成的研究员已经在测试里用 AI 工具。侦察侧的人工成本在被迅速摊薄，favicon 指纹这一步的 **边际成本已经趋近于零**。

### 防守侧：删 Server 头没那么天真

指纹收集的对抗也在升级，而且不是简单"删掉 Server 头"那么天真。去掉 Server 头只解决一个字段，攻击者会转向更底层的特征——TLS 握手里的 **JA4** 指纹、HTTP/2 的 SETTINGS 帧、TCP 栈行为，这些比响应头难伪造得多。JA4 值得单独说一句：老旧的 JA3 指纹已经失效，因为主流浏览器为了对抗协议僵化，每次握手会随机化 TLS 扩展顺序，而 JA3 对顺序敏感，同一个浏览器版本每次算出来的值都不一样。JA4 改用排序后哈希，并覆盖 TLS、HTTP/2、证书、TCP、QUIC 多个维度，重新把服务端指纹做稳了。这意味着防守方想靠"删一个头"就隐身，已经不够。防御上真正有效的是三层递进：

| 层级  | 做法  | 效果  |
| --- | --- | --- |
| 基础  | Nginx `server_tokens off` 、Apache `ServerTokens Prod` 、PHP `expose_php=Off` | 去掉版本号，无法直接匹配 CVE |
| 进阶  | headers-more 模块彻底移除或改写 Server 头，WAF 层统一重写响应头 | 去掉软件身份，增加定位成本 |
| 伪装  | 把 Server 头改成无关字符串（如 `Server: Microsoft-IIS/10.0` ），诱使攻击者用错误的 payload | 制造认知偏差，干扰自动化工具 |

三层里，基础层一行配置就能做，进阶层要重编译或上 WAF，伪装层是纯粹的欺骗工程。具体到 Nginx，最常用的两招：

\# 基础：只去掉版本号，Server 头从 "nginx/1.24.0" 变成 "nginx"

server_tokens off;

\# 进阶：headers-more 模块直接改掉整个 Server 头

more_set_headers "Server: Microsoft-IIS/10.0";

`headers-more` 不是 Nginx 内置模块，需要编译时带 `--add-module` 或用发行版自带的扩展包。改完记得 `nginx -t && nginx -s reload` 生效。但别指望这一步能彻底隐身—— `Server` 头改掉后，TLS 握手的 JA4 指纹、HTTP/2 的 SETTINGS 帧参数这些更底层的特征还在，资深攻击者照样能认出你是 nginx。

### 我的判断

favicon 哈希和 Server 头这类"确定性指纹"，对攻击者来说边际成本已经趋近于零，AI 把它彻底商品化了；对防守方来说，靠隐藏单个字段已经拦不住，真正有效的是"伪装 + 底层指纹治理"的组合，把攻击者的 **定位成本** 重新抬上去。这是一场 **情报不对称** 的拉锯，谁先把指纹维度做全，谁就占先手。 **隐藏版本号换不来安全，情报不对称才能**。

## 七、给挖洞者的落地改造点

最后落回工程。如果你想把这套指纹功夫用起来，有五个可以立刻做的改造点。

### 建自己的指纹库

不要每次现算 favicon 哈希，把常见产品的 favicon 哈希和 Server 头标签维护成一个 **字典**，遇到直接匹配。开源工具 FavFreak 就是这个思路，但它的内置字典有限，你自己维护的价值在于覆盖你常挖的目标。 **字典积累到一定程度，侦察就从"现算"变成"查表"**。

### 把"工具 404"当信号，不当结论

任何自动化结果里的 404、超时、空响应，都值得换 UA、换路径、换协议手工复验一次。 **误报里藏着最多被忽略的入口**。

### 指纹叠加交叉验证

单个 favicon 哈希可能命中同厂商的其他业务，也可能命中用了同一套开源模板的无关站点。用 Server 头、 `X-Powered-By` 、HTML 标题叠加，把结果 **收敛到"确实是这家"**。

### 进后台先关爬虫

这点不是技巧是纪律：进了后台或高权限页面，第一时间关掉 **Burp 的爬虫/扫描器**。自动爬取会触发后台的重置、删除、批量操作，捅了娄子不是"挖到洞"而是"出事故"。

### 把"进去"和"拿 shell"分开

拿到后台地址就够提交了，不必非往里钻、更不必拿 shell、写文件。越界的每一步都是给自己的风险，与排名和积分无关。 **克制本身就是这套方法论的一部分**。

文中涉及的技术手段仅用于授权范围内的安全测试。请严格遵守《网络安全法》《数据安全法》等相关法律法规，仅在获得明确授权的目标上开展检测。

安全小知识 · 目录
