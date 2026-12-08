---
title: 【微信】【Rust日报】2026-11-20 Binder - Android 内核中的 C 实现已被 Rust 版本取代
source: https://mp.weixin.qq.com/s?__biz=MzkxMzUzMzIxMw==&mid=2247490508&idx=1&sn=5fa1b53f4ec616fb3323cb229740ea7c&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:26:09+08:00
trace_id: f3d0e296-943b-47dc-ad7f-f53afd3c60d4
content_hash: 3bcf070e3e567ce72a11643358bfd6ab5ee397dae670d441be33221d2fd3db7d
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·开源内核安全修炼（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-8197-a399-d688c940c464
ioc: null
---

【Rust日报】2026-11-20 Binder - Android 内核中的 C 实现已被 Rust 版本取代

### Binder - Android 内核中的 C 实现已被 Rust 版本取代

Kangrejos 2026 的最后一场演讲介绍了 Android Binder 驱动 C 实现的删除。Binder 是 Android 上的主要进程间通信机制，2008 年进入内核，设计源自 BeOS，此后大幅扩展，让进程以尽量低的开销通信，因此也带来了很大的攻击面。Carlos Llamas 宣布 C 代码已经删除，并介绍了替换过程；长期参与 Rust 实现的 Alice Ryhl 则谈到了迁移中最难、也最有意思的部分。

Google 内部负责主动安全研究的红队认为，Binder 是整个操作系统里漏洞密度最高的组件，每行代码对应的 CVE 多于其他任何地方，许多针对 Android 的复杂链式攻击都会经过它，因而它成为移植到 Rust 的明显候选。Binder 也是内核中第一个使用 Rust 的组件。Ryhl 直到 2023 年才公开贴出后来成为 Rust 实现的第一版，而内核的 Rust 实验在 2021 年已经开始，整个工作历时五年多。

Android 运行在超过三十亿台设备上，每一次屏幕触摸、权限检查和跨应用消息都会用到 Binder，全球合计每秒有数千亿次事务。在这种规模下，C 与 Rust 所提供的接口只要有极小差异，就会在某些用例上造成问题和回归。Ryhl 表示，吞吐本身不是关键，尾延迟才是：大多数画面帧的关键路径里都有一次 Binder 事务，平均慢两微秒通常不成问题，但哪怕偶尔慢上二十毫秒，用户就会察觉。两种实现使用的算法相同，吞吐没有大的差别；问题出在 Rust 对锁的处理不同，锁竞争会拉高尾延迟。一次用户报告的回溯显示，Binder 试图获取另一进程持有的 mutex，而该进程被抢占后二十毫秒才继续执行，超过了渲染单帧十六毫秒的预算，这是典型的优先级反转。Ryhl 把尽可能多的操作移到锁外，并把这把锁换成 spinlock，问题随之消失。C 实现里对应的锁本来就是 spinlock。她说自己偏离了 C Binder，而那套实现已经积累了十八年的怪癖。

Rust 实现后来已能满足大多数用例，而 C 实现每次尝试加入新功能仍会产生新的漏洞。Llamas 和 Ryhl 于是决定新功能只加到 Rust 实现上，以便推动切换，也避开 C 实现带来的麻烦。这项做法让 Rust 版本变得比 C 版本更快：Ryhl 引入了一项算法改进，减少了所需的系统调用次数，而这项改动此前被认为对 C 实现来说过于复杂。C 代码删除之后，还会有更多类似改进。另一处困难是 tracepoint。用户本不该依赖大多数内核内部 tracepoint 的存在或行为，但实际上会依赖，因此 Ryhl 必须把 Binder 中已有的 tracepoint 当作驱动 API 的事实部分照搬过来，这甚至延伸到驱动里的一些数据结构。有一个引用计数结构在 Rust 实现中的引用计数略有不同，因为 Rust 代码额外持有了一个指向该结构的指针。

https://lwn.net/Articles/1102982/

### Uni - 经 Scala Native 编译的 HTTP 服务接近 axum 的吞吐，内存约为 JVM 的二十五分之一

Uni 用同一套 Scala 代码同时面向 JVM、Scala.js 和 Scala Native。带 HTTP 服务的 RPC 应用不必改写，既可以跑在 JVM 上追求峰值吞吐，也可以编译成自带运行时的原生可执行文件，以降低内存占用并省去 JVM。作者用这个 HTTP 服务做对比：同一接口、同一台机器上，Scala Native 版本的吞吐达到 Rust（axum）的大约 80% 或更高，内存大约只有 JVM 版本的二十五分之一。

在 3.4 KB 响应（50 条 todo）、16 个连接的测试中，吞吐约为：Uni Native 74k 请求/秒，Uni JVM 94k，Rust 89k，Node.js ×16 为 79k，Ruby（Puma）×16 为 45k，Python（FastAPI）×16 为 30k。Rust 使用 axum，每个核心一个 tokio worker；Node.js、Ruby、Python 的 ×16 表示 16 个进程，对应 Uni 的 16 个 worker 线程，内存按全部进程合计。各实现返回相同的 JSON，按 id 排序，1 KB 及以上做 gzip。表中的 Node.js 是普通 Node.js 服务，不是跑在 Scala.js 上的 Uni。小响应上原生版与 JVM 版大体相当，3.4 KB 响应上约为 JVM 吞吐的 80%；两档的内存大约是 25 MB 和 27 MB，JVM 构建则为 590–614 MB 和 650 MB。一天之前，原生服务在小响应上还大约比 JVM 慢 5 倍，在较大响应上大约慢 50 倍。

Scala Native 把 Scala 代码、标准库和依赖经 LLVM 提前编译成一个原生可执行文件，自带小型运行时和垃圾回收器，构建时可在 Immix、Commix 和 Boehm 之间选择。示例里 `Http.server` 在各平台是同一次调用； `derives Weaver` 为类型生成 JSON 和 MessagePack 编解码， `RPCRouter.of[TodoApi]` 把 trait 的方法映射为端点，再由 `RPCDispatcher` 处理，客户端仍通过同一个 `TodoApi` 调用，并在编译期检查。与 Rust 用所有权和借用管理内存不同，这些仍是带垃圾回收的普通 Scala。文章也指出，这组结果里 CPU 和内存占用最低的仍然是 Rust。

https://wvlet.org/uni/blog/native-server-performance

### curl - 维护者评述今秋两份 Rust 重写

curl 长期收到用 Rust 重写自身的请求，有的是玩笑，有的是认真的。2026 年秋这类尝试接连出现：几个月前的 urlx 自称是内存安全、从头实现的 curl 与 libcurl；11 月又有一份 Rust 重写，名字仍叫 curl，并称花费 8600 美元完成。

Daniel Stenberg 认为，把代码写出来从来不是难点。这些重写能在几周内由一组智能体完成，是因为 curl 文档非常完整，已有数百个使用其 API 的开源应用和数千个测试用例，而各类 AI 多年来都在这些代码上训练过。要做的只是把现成的 C 转成 Rust，再打磨到测试通过。在智能体把约 185,000 行 C 转成约 340,000 行 Rust 的三个多星期里，正式的 curl 合并了 300 多个提交，缺陷修复略多于 200 个，还修了若干漏洞。他写道，再过一个月还会再有约 200 个修复，并可能再修几个漏洞，并问这些复刻能否跟上。

他认为，项目能否持续吸引用户，靠的是不断修补、改进和扩展，而这来自用户、贡献者和维护者组成的社区，远超出源码本身或选用哪种语言。难以做出能与 curl 竞争的替代品，主要是因为开发速度、开发团队和社区，而不是因为它用 C 实现。只有 curl 能拿出几十年的 ABI 与 API 稳定性。2026 年迄今确认的 81 个漏洞中，14 个（17.3%）多半是换用 Rust 这类内存安全语言就能避免的错误，其余 67 个在 Rust 实现里仍会存在。他不相信改写成任何语言，相信的是持续的打磨、迭代和重构。

他没有联系过这些重写的作者，只是因为别人贴来仓库链接才知道，也不清楚它们是否不止于概念验证。curl 平均每天约 11 个提交，对方可以跟着转换成 Rust，也可能忽略缺陷报告，或把项目带向别的方向。他祝他们好运，同时表示自己觉得有趣、有些困惑，也很着迷：对方把钱和精力花在了这上面。

https://daniel.haxx.se/blog/2026/11/17/actual-curl-rewrites-in-rust/comment-page-1

### 2026 年编程语言排名 - JavaScript 居首，Rust 在 GitHub 上增长明显

RedMonk、Stack Overflow 和 GitHub 三份排名都把 JavaScript 放在第一，Python 为第二。Java、PHP 和 C# 也都进入前十，具体名次因调查而异。

Rust 在 Stack Overflow 排到第 12，在 RedMonk 排到第 20。尽管名次不算靠前，它仍是 GitHub 上今年增长相当明显的三种语言之一。

Stack Overflow 以往的调查曾设有「最想使用的技术」类别，Rust 在该类别连续七年位居首位。

https://www.dice.com/career-advice/rust-ai-and-the-rankings-the-state-of-programming-in-2026

### Symposium - 引导 AI agent 使用当前 Rust 与库的工具链

Nicholas Matsakis（Rust 语言主要设计者之一、Amazon 高级首席工程师）介绍了 Symposium 和 Agent Client Protocol（ACP）。Symposium 是一套面向 agent 的工具链，用来引导 AI agent 按当前的 Rust 生态写代码，例如推荐 Rust 2024 和最新的 crate 版本，并允许 crate 作者编写 skills，说明自己的库应当如何使用。

它要解决的是大语言模型跟不上语言和库更新的问题：agent 常常使用过时的库版本或较旧的 Rust edition，编造并不存在的 API，或生成无法编译的代码。开发者可以把 skills 直接放进 crate，让 agent 读到最新的用法说明。

ACP 提出 agent 与客户端之间的标准化通信方式，使不同 agent 和前端工具能够互操作，而不再依赖各厂商各自的实现。同一介绍中还提出了 battery packs，用来为一组推荐库提供最佳实践，例如一套带倾向性的网络服务包。

https://techgig.com/news/ai/rust-ai-matsakis-introduces-symposium-acp-for-developer-tools/136011258

### port-anything - 检查重写后的命令行程序是否仍与原程序行为一致

port-anything 用来确认一个程序被重写之后，行为是否仍与它要替换的原程序一致。它读取参考程序的 `--help` ，推断命令行规格并生成测试用例（默认 500 条，可用 `--budget` 增加），在沙箱里把参考实现与一个或多个候选实现并排运行，比较退出码、stdout、stderr 和文件变化，按 flag 给出匹配率，并为每处差异提供最小复现。 `compare` 无需额外配置；每个用例还会把参考程序再跑两遍，用来识别不确定的输出。该工具用 TypeScript 编写，需要 Node 22.15+。

v0.1 只覆盖可以用管道运行的非交互命令行程序，输入包括 argv、stdin、环境变量和输入文件。需要终端的程序（TUI、交互提示）、网络服务和 GUI 暂不在范围内。测试全程走管道、不分配终端，因此输出会随是否检测到终端而变化的程序，只按其非终端模式接受测试。目前以 Linux 为主；macOS 可以把全部 fixture 复制进沙箱，或在容器模式下运行。项目仍处于早期，v1.0 之前命令、文件格式和退出码都可能变化。

作者先用它对比了六个 GNU coreutils 与 uutils、busybox、toybox，以及 jq 与 jaq、gojq，发现 11 处此前无人报告的差异（已发布运行中 8 处，更早的原型运行中 3 处）；其中 9 处已在相关项目的 main 分支上修复或改动，1 处已经发布。另一组结果看的是 Ubuntu 26.04：该版本用 Rust 重写的 uutils 替换 GNU coreutils，26.04.1 更新后附带 uutils 0.10.0（4 月发布时为 0.8.0，这次没有测），并把 GNU coreutils 9.7 保留为 `gnu*` 。对照当前的 GNU coreutils 9.12，作者对 27 个工具各生成约 2000 条用例，覆盖各个 flag、边界值、非法 UTF-8 和不常见的 flag 组合，用三个种子、在 en_US.UTF-8 下，比较了 Ubuntu 的 uutils 0.10.0、uutils 0.12.0、uutils main 以及 Ubuntu 自带的 GNU 9.7。分数是某个工具各 flag 上用例一致比例的平均，一致指退出状态、stdout、stderr 和被改动的文件都相同，且为三次不同种子运行的平均。

多数工具几乎完全一致：cat、tac、tr、paste、seq、sha256sum、expr 和 printf 在各构建上都在 99%–100%。差距主要在边界输入。uutils main 已经补上几处最大的差异：相对 GNU 9.12，从 0.10.0 到 main，head 从约 66% 到 98%，cut 从 67% 到 99%，comm 从 57% 到 95%，fmt 从 90% 到 97%；Ubuntu 26.04 自带的 0.10.0 还没有这些修复。GNU 自身也在变：Ubuntu 的 GNU 9.7 在 head、cut 上离 9.12 的距离与 uutils 相近，tail 上更远（约 50%，uutils 为 96%），因为 9.12 对一些 header 的引号处理不同，并新增了 flag。main 上剩下的大多是 locale 排序、非法 UTF-8 和超过 2^63 的数字，sort、uniq、ls、split、nl 和 numfmt 大约在 83%–91%。wc 约为 59%，是因为多数用例加了 `--debug` ，uutils 会多打印一行；去掉这些用例后，各构建在 97%–99.5%。Ubuntu 26.04 上现在就能碰到、且已在 0.12.0 修复的两处是：在 en_US.UTF-8 下，对系统 `sort` 排好序的两个文件执行 `comm -12` 会报 "file 1 is not in sorted order"；在家目录直接运行 `ls` ，大写文件名按字节序排在前面，而不是按 locale 排序。这些用例是生成的边界输入，不是真实脚本，低分表示不寻常输入上有差异，并不表示日常脚本会出错；有些工具可区分的命令行很少，不同种子之间的分数可能差不少。

https://github.com/karolkulesza/port-anything

https://github.com/karolkulesza/port-anything/tree/main/showcases/ubuntu-uutils

### Nixpkgs - 为安全让约五百到一千个 Rust 包无法按原方式构建

一位 NixOS/Nixpkgs 维护者合并的 PR 直接破坏了大约 500 到 1000 个包，并传递性地影响了 Nixpkgs 里的大部分包。较大的包大多已在测试分支修好，进入滚动发布后整体影响有限，但较少使用的包仍然很多。

这么做是为了安全。Rust 打包里常见的做法，是把 C 库 vendor 进 crate，再编译并静态链接。发行版很难确认它是否真的链进最终二进制，也很难更新和追踪这些源码。Nixpkgs 和其他发行版一样，按锁定的依赖构建：crate 若数月或数年不更新，就会继续使用 lockfile 里当时的库。程序若通过 `aws-lc` 、 `openssl` 这类库访问网络，问题更突出。它们是相对复杂的 C 和 C++，并不以安全著称，终端用户却很难自行更新。

例如一个用 `reqwest` 取数据的小工具， `reqwest` 依赖 `aws-lc` 。原生库出现 CVE 后，由库作者维护的 `aws-lc` crate 会很快更新，但用户要拿到补丁，仍须应用作者更新 lockfile 并发布新版本。多数作者并不会为依赖中的安全问题更新应用；若改由每个用户自己监控全部 Rust 包，很多人甚至不知道程序是用 Rust 写的。近期 Zstd 有过 CVE，不少 crate 还 vendor 了 TLS 证书，可能因此受到 eMudhra 的影响。

另一条路是链接系统库。Linux 上通常由发行版提供， `pkg-config` 告诉 `rustc` 如何链接，发行版更新库之后用户就受保护。但没有统一方式让 crate 使用 `pkg-config` ，维护者只能读源码：有的先探测再静默回退到源码构建；有的用 feature 在 vendor 链接和系统链接之间切换；有的允许强制走 `pkg-config` ，探测失败则构建失败；有的无条件链接原生库。前几种的环境变量和 feature 各不相同，随手维护时往往会继续用 vendor 的源码。无条件链接时虽有 build-script 覆盖，但很脆弱，很多情况下不起作用。文中建议 crate 作者改用 `system-deps` ：API 统一，发行版维护者可以强制链接发行版提供的库，作者也可以提供自行构建的回退。

https://blog.rsmyth.net/breaking-nixpkgs.html

\--

From 日报小组 Mike

社区学习交流平台订阅：

-   Rustcc论坛: 支持rss
    
-   微信公众号：Rust语言中文社区
    

友情赞助：

-   laomachat.com：老马识途，前沿模型，聚合接入
