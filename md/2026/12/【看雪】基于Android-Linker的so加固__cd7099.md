---
title: 【看雪】基于Android Linker的so加固
source: https://bbs.kanxue.com/thread-293931.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-18T10:56:52+08:00
trace_id: 151b4a52-c6d7-42af-a6bd-ad197a611b8c
content_hash: eb9385ae5528b5c3dbfc5fed4d6a03cb2fb034f7d675f7e407cc927aadfbb98c
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - Android逆向
series: null
feed_source: 看雪·Android安全
ai_summary: 基于自定义Linker的360加固样本通过SM4/RC4+zlib加密压缩内部so、抹除ELF魔术与节头表并利用vmp隐藏调用路径，逆向核心在于先还原函数调用轨迹再定位释放逻辑。
ai_summary_style: key-points
images_status:
  total: 45
  succeeded: 45
  failed_urls: []
notion_page_id: 43a75244-d011-811d-b28a-d40291d0c4e8
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 基于自定义Linker的360加固样本通过SM4/RC4+zlib加密压缩内部so、抹除ELF魔术与节头表并利用vmp隐藏调用路径，逆向核心在于先还原函数调用轨迹再定位释放逻辑。
> 
> - **样本结构异常：** libjiagu.so 删减节头表、程序头表含5个PT_LOAD（两段RX、三段RW）、dynamic无 PLT_GOT 且依赖库排最前，导致低版本 IDA 导入导出表为空，可用 Binary Ninja/Ghidra 或 readelf -s --use-dynamic 补救。
> - **执行路径隐藏：** init_array 仅调用 dladdr 取基址存于 0x20c0a8；sub_1ed940 用包名MD5作SM4密钥解密 lbase 起始 0x44 字节并回填，还原出 JNI_OoLoad 函数指针；sub_1ed940 内含 TracePid 反调试。
> - **解密加载链：** sub_16100 起路径清晰，sub_f3b8 从BMP位图取密钥并变种RC4解密，再内联 zlib 解压，sub_dfc0 用0xf1异或还原 phdr/.rel.plt/.rel.dyn/.dynamic 四节，需补回ELF魔术与节头表；最终以自定义soinfo(0x160)完成装载并调用内部so的 JNI_OnLoad。
> - **自加载坑点：** 复制包名与壳 Application 名，在 build.gradle.kts defaultConfig 中强制 so 压缩（legacy packaging），否则从 apk 直接加载使模块名变为 base.apk，导致 sub_15a1c 空指针崩溃。
> - **缺点实证：** 残留旧代码暴露逻辑，如 sub_10498 DynCryptor 含写死密钥与完整解密解压流程、sub_102F4 旧版节异或、sub_53DC 旧 libz 调用；反调试与 hook 检测多已过时。

360加固样本

作者：AngelToms

一两周前我的基于android linker的so加固课程已完成录制并已上传至B站，感兴趣的同学可以去 [https://space.bilibili.com/1332269071?spm_id_from=333.40164.0.0](https://space.bilibili.com/1332269071?spm_id_from=333.40164.0.0) 观看。

据我所知，目前好像只有百度和360的自身so保护仍在采用这种方案。题外话，这两家公司我都呆过，当时在职时的代码我都有；只不过手上360的代码还是2014年的，太老旧了和马上要展开讲的样本大相径庭；为什么选择360加固的样本？大家都知道360是做安全出身的公司，在安全研究和技术迭代上确实比非安全公司存在很多优势，技术氛围比较好；它家的样本基本代表了国内比较高层的加固技术，一方面它满足我们课题场景，另一方面我们作技术研究更喜欢探索具有难度和挑战东西，由此了解和学习优秀的安全技术团队是如何做安全保护的。

对于样本无法知道它到底属于哪个版本，目前各个厂商不同时期的样本共存，同厂商同一时期多个版本（什么免费版，个人版，专业版，企业版）共存，这进一步增加了确定样本版本的难度；但确定的是样本肯定不是最新的，为了能让手机跑起来（Android6.0 32位）我找了很多样本，最终某个样本仅包含32位架构的库才满足测试的条件。

## 概述

本文是阐述基于linker加固的so保护，非dex保护课题，当完成被保护so的落地还原逻辑，课题就基本结束了。在展开讲解之前有必要对一些内容进行一下简单描述：

1、 本文只对分析样本流程进行一下概述，不会展示完整的分析过程

2、 虽只是概述，但会列举一些逆向思维和分析思路

3、 会讨论一下逆向的不同“流派”

4、 后续会展示使用frida分析的便利

5、 会总结样本在对抗方面做了哪些，优点

6、 会总结样本存在哪些缺点

## 逆向“流派”

在讲逆向“流派之前”，先介绍一下逆向思维。逆向是由一个目标驱动的，这个目标可以是还原一个算法、还原一段代码逻辑、研究竞品方案、研究固件、漏洞挖掘等；明确目标后可以按照下列顺序展开逆向（更偏向上层）：

1、 静态分析，数据收集

2、 定位，确定更细粒化的目标，锁定要逆向的关键部分

3、 动态追踪（注意这里使用的是追踪，而非调试）

一般开始逆向前，都需要静态分析一下目标文件，收集一些信息；越靠近上层应用的二进制文件包含的安全对抗越多。没有经过混淆或轻度混淆的二进制文件，函数调用关系明确，函数内代码块逻辑清晰，甚至静态分析已经满足你达到你想要的目标。

安全技术在不断升级，对抗静态分析方面也已取得重大成绩，现在完全是百家争鸣，每一个具备安全能力的公司都有自己的实现。为隐藏调用关系，出现了什么跳转表（代理跳转如以前流传的doCommand）、间接调用（间接跳转表，通过索引跳转表 + 一些数学运行 + BL 寄存器或pop pc）、甚至通过vmp隐藏跳转关系（本次样本就具备此类实现）、基于llvm的控制流平坦化实现函数内调用隐藏。

代码块逻辑混淆这一块，基于llvm实现的指令平坦化、虚假控制流、函数内间接跳转、vmp等。

当一个文件经过了重度混淆或者对抗处理后，静态分析会变得失效；逆向被推向了绝路，就只能采用动态追踪的方式进行层层剥皮了，因此目前主要呈现以下三个“流派”（以下是我自己定义的）：

### 古法沉稳硬调派

这是最古老的流派，试想当年逆向Android native没有frida、AI，面对静态分析失效的二进制文件，什么都不说直接挂ida调试；流派心法是一切隐藏的逻辑都会在运行时暴露出来。这个流派具备比较深的汇编能力，即具备真正通过调试把复杂的汇编还原成源代码能力，包括vmp；就是硬碰硬，但缺点是方法笨拙，比较耗血包。

### 敏捷思维frida派

此流派是敏捷思维的代表，frida的出现让此流派的人拥有了玄兵利器；他们不像古法派，我要弄清每个逻辑，他们讨厌繁重的按部就班，而是以跳跃式似无章法的心中有法的方式进行逆向分析；他们的心法是万物皆可hook。流派主打一个快，别人逆三年，我就逆三天；流派缺点：什么还原vmp？算了我放弃。

### 后起新星AI派

AI改变人类生活，AI拉平了人类技术的低线，你不会逆向没关系，只要你会使用AI，AI让此流派的人拥有了他们原本没有或者拥有不多的能力（这里没有任何贬义，我自己也使用AI，AI也让我拥有了我不具备的能力）；流派心法是我不会，AI会。此流派走火入魔者独自拥有一套完整Agent + MCP + 逆向工具 + LLM，甚至模型都是自己训练，AI玩的飞起；此流派信众即使啥也不懂，AI也给他们配备了中高级的buff，缺点是付费信众太耗token。

我自己早前是古法派，每次完成目标都需要很长时间补充血包，19年左右想改入frida派，也曾使用frida完成一些具备难度的任务，但后期远离逆向很长时间，改派未遂；今天的我，如果还想逆向的话，古法50%，AI30%，frida20%。对我来说比较理想的占比是古法20%，frida40%，AI40%（思维转变需要花很长时间锻炼），最后演变成古法10%，frida10%，AI80%。

## 分析思路和流程

### 简单看下样本

#### java层

使用360加固的app会在assets下包含一个libjiagu.so（32位架构），它是本次分析的样本。通过JEB打开加固的app简单的看了下StubApplication，除发现它定义了很多native的桩函数外没什么特别（这些保留的桩，猜测是解析原应用dex得到的所有的函数原型，如果是这样，它从侧面反映了该加固dex的底层实现，大概率是native解释执行 + 部分定制vmp；我B站的课程给大家演示过通过识别桩Application来猜测dex加固底层实现，不过这不是本节课程的内容），入口类字符串全部运行时解密，明白人一下子就可以解密，我反而觉得浪费运行时间，这个能防住啥？建议去掉吧。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2ff0f2d43f612b1c.webp)

#### so文件

通过系统工具readelf可以查看一个ELF文件的节头表、程序头表、dynamic等；你也可以使用工具010Editor通过ELF模板查看一个ELF文件的各个部分。使用readelf工具查看样本，不难发现样本对节头表做了删减，对程序头表做了处理，对dynamic也做了删减和重排。

节头表：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7dbf991e6ecaf813.webp)

程序头表（它的程序头表比较有意思，存在5个PT_LOAD段，一般情况编译器只生成两个，第一个RX权限，第二个RW权限；这5个PT_LOAD中第一、三个拥有RX权限，其他拥有RW权限，可以认为它包含两个代码段.text节、两个data节等）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/32ce4aa88df0d674.webp)

dynamic（只截取部分，不存在PLT_GOT，依赖库排在最前）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/04e200faaedf001a.webp)

这种处理会产生哪些影响？我使用的逆向工具是IDA6.9（高版本应该可以，低版本解析ELF方式存在局限），使用同版本或者低于此版本的ida在打开样本后导入导出表是空的（这里就不截图了），这会增加静态分析难度。

还好可以借助其他开源工具如 **binary ninja** 或者 **ghidra**，它们都能正确识别函数符号并关联函数地址。当然你也可以通过readelf -s –use-dynamic 来查找想要的符号地址，用该符号地址去ida上查看相关代码，只是这方方式太笨拙了。

我为使ida能够识别出符号，用代码方式手动修复（代码不可借鉴）了一个版本（上传代码也包含了这部分代码），修复后的文件ida能够正常识别出所有符号（方便静态查看），毕竟调试还是需要使用ida的。

#### 修复ELF节的思路

我的源码提供了两个不同方法对libjiagu.so和抠出的so（被保护的）的section的修复实现。

第一种修复代码不可借鉴，但思想可以借鉴，它的核心思想是，如果一个ELF文件的节被破坏或者抹掉了，除确定的节外（根据已有信息可以真正修复的），其他节完全可以胡编乱造（名字都可以），但需要满足所有节必须覆盖所有内存（意思是所有节必须覆盖所有段覆盖的内存），节落入哪个段，就和段拥有一样的属性。使用此方法修复的section肯定和原ELF的section不一样，但低于6.9版本的ida也能识别符号关联符号。

第二种方法的思想具备一般性，思维可复制，即结合ELF程序头表和dynamic来修复section。代码基本通用（脱出来的so保留了shstrtab，源码需要按照它的顺序修复section），即使ELF完全抹掉了section，也可以自己构造shstrtab，然后确定各个section顺序，稍修改代码前面部分就可以实现section的修复。

#### 函数调用轨迹（Function Call Trace）

弄清函数调用轨迹或函数调用序列很重要，它是执行一段逻辑的时序，知道了调用序列，就可以对so文件进行动静态分析。搞清任意函数内部的控制流也十分重要（这不是本文要讨论的话题）。

首先粗糙的函数调用序列可通过静态分析so文件得到一个大致梳理，基于这些梳理，如通过静态分析就能得到想要还原的逻辑，那逆向任务基本可以宣告结束了。然而如今安全对抗已经到了一个很高层次，想通过静态分析得到结果几乎不可能，必须基于梳理进行动态分析。

基于已收集信息发散推敲得到更完整的调用序列，慢慢展开最终把整个逻辑还原。古法派采用硬调（debug）方式，当程序走向不在明确，古法派使用逆向工具动态调试（在最后一个明确的函数设置断点），通过追踪程序走向得到下一个代码块或函数；在回溯动静态结合（经验很重要，不是所有程序都需要严格仔细的调试）。敏捷派通过Frida Stalker（我非专业frida了解有限）+ 其他敏捷技巧实现call trace构建。

Function Call Trace是你的蓝图，是你的导航，它指示出你下一步需要关注的点。

### 自己加载so

#### 控制壳so生命周期

一个完整的app（即使不加固）体积很大，加固后还需控制（追踪时机）调试时机；有些同学为方便逆向分析会对加固包进行重打包，这引来一个新问题，签名验证。

了解加固的同学都知道，加固app执行路径很单一，首先执行壳dex的Application，它会加载壳so，壳so（不管使用哪种加固）负责“释放”原dex（这里释放加了引号，这样描述不具备准确性，只是方便阐述当前问题），最后调用原dex Application转交控制权。

核心逻辑都隐藏在壳so中，只要控制了壳so就能达到分析的目的；控制了壳so的生命周期，就能控制调试时机，这会让调试轻松容易，同时排除其他干扰（有些非传统加固的加固技术，可能同时加载多个so，启动的线程有时会导致线程切换）；更进一步控制了壳so，你完全可以通过ida脚本实现自动化（脚本中添加关注的断点）；如果启动时attach进程，你还需要唤醒jdwp，就不能完全自动化了。

#### 如何控制壳so

我是怎么实现自己加载libjiagu.so的？方法很简单：1，从加固包中提取出libjiagu.so，2，创建一个Android project（通过Android studio），项目包名必须和加固包相同（这么做是有原因的，后面在阐述）3，创建一个和壳Application名字一样的Application（包名也需一致）作为项目的application，4，创建一个包含按钮的主MainActivity，点击按钮执行加载libjiagu.so；基本以上步骤就可以实现对壳so的控制，运行时可能会报错，如果因缺少什么，就陆续添加什么。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f9c37f4c463bc2fc.webp)

#### 此方式的坑点

此方式存在一个坑点，新版Android Studio实现代码会启用so加载优化（高版本android），我讲解linker加载so流程课程时有提到，高版本加载so支持从压缩包（apk）中直接加载（不用落地）；加载后模块名形如/data/xxx/base.apk而非/data/xxxx/libxxx.so，这会导致我的程序总崩溃在sub_15a1c（报空指针异常，后面在阐述），经过反复确认最终按如下方式修复：在项目build.gradle.kts中android节点下defaultConfig中添加打包方式为过去遗留方式（也就是so需要压缩，加载之前需落地；新打包方式so不压缩，可以实现通过zip偏移直接读取文件）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7e747550776e7963.webp)

### 重要分析流程

本节正式进入本篇文章核心部分，这里会慢慢地给大家揭开内部so如何被保护的面纱。再次强调逆向核心思想的其中一个Function Call Trace，它是你旅途的导航，它指引你下一步的方向。导航缺失时需要停下来收集整理。

起点init_array包含了一些代码，但不会被执行（判断off_20bee0是否等于0x1234），这里仅调用了dladdr获取libjiagu.so的基址保存在 **0x20c0a8** 处（内存地址为base + 这个值），直接略过。后续截图可能来自ida、binary ninja（ninja映射的PT_LOAD段最小从0x10000开始，导致看到的地址比实际大0x10000）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/87b6a8a0099451f0.webp)

#### JNI_OnLoad到JNI_OoLoad

不得不夸一下ninja，反汇编生成的伪代码非常好（我对变量进行了重命名），一目了然；JNI_OnLoad先执行了sub_1ed940, 执行成功返回0，会调用sub_1ed840，sub_1ed940执行失败JNI_OnLoad返回-1，流程结束。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a8e17a5856dff5e8.webp)

##### 还原执行路径

sub_1ed940中做了什么呢？这是壳so送给我们的 **第一个对抗** -隐藏下一步执行路径。在阐述sub_1ed940逻辑之前，先看一下即将调用的sub_1ed840部分伪代码，代码中我用红色方框圈起来的地方是一个函数指针，它通过lbase（0x20c0a8，看上面init_array）+ 0x10获得（解密正确数据执行JNI_OoLoad）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/14f875a575d23399.webp)

但你静态查看文件得到的地址（灰色底色部分）明显有问题，它不在任何段中，无法定位到函数（数据在文件中的偏移是0x4000, 第一个PT_LOAD段开始映射文件内容的地址）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/552fccb116099c02.webp)

因此为确保后续sub_1ed840能顺利执行，sub_1ed940必须还原出执行路径，为节省篇幅对该函数执行逻辑简单描述：

1、 获取包名，计算包名md5

2、 获取签名md5（这里给开发这段程序的程序员一个建议，我猜测你想使用它做sm4的key或者iv，但最终你的程序没有使用这个变量，而是两个值都搞成了包名的md5）

3、 通过稍作修改的sm4解密从lbase开始长度为0x44的数据

4、 解密后的数据计算了base64，但没见使用，行为未知

5、 把解密后的数据回填至lbase起始，长度为0x44大小的内存位置（内存操作略）

前面提到过，如果按照我的方式控制壳的生命周期，你的项目包名必须是加固包的包名，否则解密出的数据不正确，后续跳转仍会失败，崩溃。

##### sub_1ed940中的反调试

此函数在调用JNI_OoLoad之前，执行了一个反调试检测（检测TracePid），为方便调试我把调用反调试的地方patch了（你也可以这么做）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/84245dc2dcf7e66d.webp)

JNI_OoLoad只有一行代码那就是进入一个黑洞interpreter_wrap_int64_t（看样子像vmp）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6bc5c8ed3b625298.webp)

#### interpreter_wrap_int64_t

忽然被眼前的东西震惊，这到底是个什么东西？看着复杂的代码不得不往vmp方向想，如真是vmp那麻烦了，平坦的路还没走多久，前面直接给你一座珠穆朗玛峰。我迟疑了都搞这么难嘛？都上这么大的强度嘛？这连内部so的影子都没见到就来这个？古法派虽具备逆向它的能力，但也最怕碰见它。我以前调试过vmp那叫一个累呀（以前没办法不得不调，执行逻辑和vmp交织），vmp的出现确让我措手不及，放弃吧。

不能让分析前功尽弃继续前行吧，我进入这个函数随意的调试了一会，记录了一些信息，有精力后续在深入（过于复杂留给后面，毕竟它不影响执行逻辑），这里就贴几张图片吧。

vm_context结构：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8f18d5cba5218565.webp)

消费vmcode：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/db1f9ff79d50857e.webp)

前面指令长度是4字节，每次解码6bit，这是最初进入vm的执行逻辑，我不确定后续是否也是这个逻辑，比较复杂（伪代码都很庞大），解析后还创建内存等，感觉有点像vmp protected的那种感觉，执行过程中会创建结构，然后解出结构，解码代码块，在解释执行这样。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e3dbf51368db9bfb.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d63d83125eb1e607.webp)

##### 思路转换

调用序列是进行下一步的导航，这里导航不见了，但我不想与复杂的vmp做抗争，先跳过这块看看吧。很多时候我们需要转换思路，妥协也不是坏事。

前面自实现加载的坑点即是一个坑，也是一个让我跳出坑的意外（上面有提到）。我在几个导出函数处设置了断点（路径猜想，ida trace比较难），就按了ida的F9，结果程序崩了，几次如此，崩的地方出奇一致的在strstr处。通过回溯定位到了这里sub_15a1c

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/22a611668065dab5.webp)

函数崩在我圈起来的地方（这里fseek实际是strstr，他们使用了函数名混淆替换），我百思不得其解，我发现此函数总是使用获取的模块名/data/xxx/xxx/base.apk和什么telecom、爱加密、libjiagu做对比，静态分析后确认此函数应该是确定加固类型的。修复后执行完这个函数，有路可以继续前行了（庆幸已不在interpreter_wrap_int64_t）调着调着奇妙的走进了sub_16100。

之前隐约感觉sub_15a1c十分眼熟，sub_16100更眼熟，怎么感觉在哪里见过。

##### 重回interpreter_wrap_int64_t

重新在interpreter_wrap_int64_t处下断，观察传入参数谜团解开了。先看结果：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d382c147f6725412.webp)

在看看ida视图(sub_16100就是\__arm_a_1)：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dcf6fa3e2ca01f70.webp)

第三个参数已经包含了接下来要执行的路径，那这个复杂的interpreter_wrap_int64_t到底有什么用？我猜测它具备一定对抗动静态分析能力，同时隐藏执行路径（但隐藏的不够好）

#### 入口sub_16100: \__arm_a_1

很意外前一刻还在打退堂鼓，后一块就容易的走行到了入口函数（而且还是一个导出函数，对于我这样喜欢花大量时间静态分析的人来说简直太好了，我提前就看了我感兴趣的导出函数，我会在我感兴趣的导出函数还没执行前就给它下断）。

从这个函数开始路径就变得清晰了，静态分析基本就能确定函数的下一步走向。我不在

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f4b619a3adf5aa14.webp)

花更多篇幅描述追踪执行路径。

#### 释放内部so

##### 读取数据

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9fbfc0b522787871.webp)

sub_14574是真正释放内部so的开始，源码中直接给出了文件偏移和长度看反汇编代码。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/93bf522815818f17.webp)

执行逻辑里面还包含隐藏调用路径的地方，sub_d330传入参数decrypt_struct第一个结构funcs包含函数指针，后续执行路径中的函数指针会被陆续添加。

##### 解密数据

sub_f3b8即\__arm_c_1::\__arm_c_0(struct decrypt_struct\* this)是从decrypt_struct第一个结构funcs计算的函数指针获取的，它的作用是解密解压数据。首先从一段密钥数据中获得密钥（解析bmp位图），然后通过变种的rc4进行解密。

下图展示的是sub_f3b8核心逻辑的伪代码：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/091c2801403ddad5.webp)

###### 生成key

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2718373a1e5a12ff.webp)

###### 变种rc4解密

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f54115d6ddd766b1.webp)

我们看一下解密前后数据，数据长度限制在0x80:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/564b241015b3d0d3.webp)

##### 解压数据

早前14年左右360加固so实现采用了先压缩后加密，那今天是不是也采用这种方式呢？我确认的方法是把解密出的数据前0x80大小给了AI看，AI帮我确定了这个猜测。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/357ef66229541345.webp)

程序内联了zlib的解压逻辑（自己识别要花一些时间），确认了是zlib压缩那就好办了。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ebbc782ed27619f1.webp)

可是解压后的数据都是什么呀，它是ELF嘛？整个文件找不到ELF魔术，但文件末尾也确实看到了抹掉section的节头表字符串表，应该是经过变化的ELF（以前的版本保护到此就结束了）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2e2fdb26ebc2a13a.webp)

###### 异或还原文件前面数据

文件前面数据出现了如此多的F1，经验告诉我这片数据大概率采用了异或加密且异或因子是0xf1。随着调试的深入我们定位到了sub_dfc0是还原这片数据的算法。它的结构如下图所示（图片展示了完整的结构，这里不在赘述）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/919487d5478fb6cb.webp)

sub_dfc0代码是几乎相同的4段重复代码（代码很长，我只截取第一部分解密逻辑）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/560c64fdbae1a9b4.webp)

经过后续分析得到这四块解密数据分别对应该ELF这4个节（"phdr", ".rel.plt", ".rel.dyn", ".dynamic"）。这个函数传入第一个参数是一个结构，解密完成后对结构填入实际的值。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/690a49450f8c0194.webp)

从偏移0xce69开始是真正的elf部分，它的magic（ELF）被填充了0，我们可以通过程序修复ELF头，同时把这四个部分回填，补充修复ELF节后效果：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d199fbb146ad1798.webp)

程序头表：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cfc001f9053e7b7c.webp)

#### 加载内部so

加载so没什么好说的，自定义linker和android linker执行的逻辑差不多；区别是soinfo是自定义的（大小0x160），重定位和符号查找都需要基于该soinfo，这个soinfo并不会被放入linker的全局soinfo链表中，dlsym是自定义或者说内联的。这里给大家后续逻辑的流程图（大家自行使用逆向工具查看，我不在做详细介绍，感兴趣的可以去看我的课程）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/58ad1dab88df8db3.webp)

调用内部so的JNI_OnLoad（在sub_16100:\__arm_a_1的末尾）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/217a4b93771740dd.webp)

至此整个内部so释放和加载流程全部讲解完成，后续逻辑不是这里的课题，不在赘述。

## 换用frida

古法逆向走了一遍感觉好累，换个敏捷思维来试试吧（frida高手勿喷，哈哈）。

### 确定Function Call Trace

思路是使用Friad hook dlopen，确定libjiagu.so加载后，借助Stalker去跟踪你想关注的函数。敏捷思维派才不关注程序完整走向，他们更喜欢在丛林中穿梭探索发现核心逻辑走向。因此trace以及trace结果在敏捷派显得尤为重要。由于作者没深入研究过Stalker，测试过程中包含路径interpreter_wrap_int64_t的trace总失败（暂时不知是因为对抗还是脚本问题）其他路径（sub_14454之后的路径表现良好，它前面包含对抗），我们以sub_14454为例给大家截图展示（trace数据太多，展示部分，调用深度1层）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7a9d51e2aa49339d.webp)

### 部分跟踪展示

Frida可以方便的查看传入参数、函数前后内存变化，在跟踪方面具备非常高的优势。

#### 追踪sub_f3b8解密解压

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0b7612bb9ebea113.webp)

#### 追踪sub_fcd8获取密钥

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6c67a1a20b33ad7d.webp)

#### 追踪sub_ee74解密

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7a871e49b74d303b.webp)

#### 追踪sub_40f4解压

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/39f25427fa4e3dc3.webp)

#### 追踪sub_dfc0异或解密

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f065735ec48de453.webp)

好就展示这么多吧，是不是很羡慕敏捷思维派，目前确实他们的速度是最快的。

## 善用AI

不要小看AI，今天你还小看AI，只能证明你短视，前面说过AI让我们拥有了自己不具备的能力，这种能力给我们带来了质的飞跃，不久将来新星AI派肯定会后来者居上。有AI的协助，逆向时间明显缩短了，节省了很多血包。

### AI帮我做了什么

1、 辅助我一同识别sm4，帮我还原和程序中一样的sm4算法

2、 帮我识别rc4密钥生成方式

3、 帮我确认压缩算法是zlib/libz

4、 和我确认interpreter_wrap_int64_t是vmp（这个我还需要再次确认）

5、 帮我修复ELF节遇到的问题

6、 协助我写和修改frida脚本（有时候它会越改越乱，最后还得自己修复）

7、 分析我看不懂的指令片段，当然还有很多，这里不一一列举了

## 加固优缺点

### 优点

1、 对抗静态分析方面做的非常好

a) 函数末尾垃圾代码（bl inflate）导致逆向工具识别函数尾失败陷入混乱

b) 函数名混淆很多，如open不是open是strcpy，fseek是strstr，迷惑分析者

c) 函数间接调用，但封装的函数属性设置为noreturn，函数被截断（逆向工具迷惑）

d) 程序中包含不执行的垃圾指令、数据或跳转，导致逆向工具很多函数无法还原（不像ollvm实现的控制流平坦化）

e) 抹掉ELF节头表，多个PT_LOAD段，重排dynamic对抗低版本逆向工具

2、 对抗恢复完整的函数调用序列

a) 函数路径加密，动静态都无法得到下一步真实路径

b) 通过函数指针实现跳转（类似跳转表，但比它简单）最终你看到的是bl rx（寄存器）寄存器值需要计算，隐藏了调用路径。

c) 函数内包含动态计算pc的逻辑，让代码块关系变得模糊

d) vmp隐藏函数关系

3、 密钥隐藏，见不到写死的密钥，而是通过运算得到（以前阿里sgavmp指令就藏在伪图片中）

4、 内部so抹掉ELF魔术、抽取了部分节（就这样称谓吧）但不回填，内存dump会失败

5、 可能包含更多，调试时记得，现在记不太清了

### 缺点

1、 具备反调试对抗能力，但大多都已经过时，甚至不能正常工作

2、 加入了很多hook检测，特征检测，感觉没啥太大用途，建议去掉这些碎片化的东西

3、 这个是最重要的，程序中包含很多旧代码，即冗余也暴露了过去的程序逻辑，举例：

a) 写死的key和完整的解密解压逻辑sub_10498: DynCryptor::\__arm_c_0(void)，既然已经通过新方法计算密钥，这段旧代码留着不就暴露了密钥和执行逻辑了嘛，而且这个密钥和计算出来的一致，我静态分析时看到这里包含完整的解密解压逻辑，逻辑清晰密钥可见，下断发现没走这里，但后续调试发现执行的真正逻辑和这里没啥区别。下面是密钥的截图：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3d85a15f95f5e572.webp)

b) 整体用0xf1(xor因子)解压后续的四个节sub_102F4，猜测上一个版本把这四个区域包含大小一同异或

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b70040041c2c9032.webp)

c) 字符串分析时，发现1.2.8忽然脑中闪现这是实现libz解压的常见版本，sub_53DC包含上一个版本调用libz解压的逻辑，间接暴露使用了libz压缩。

删除这些代码吧留着有啥用，即增加代码体积，又暴露程序逻辑，要说是迷惑吧，你暴露的是真代码（又不是伪的构造的），建议删除。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/77ac8ade2e6866f9.webp)

## 完整修复

完整代码地址： [https://github.com/ylcangel/decode_libjiagu](https://github.com/ylcangel/decode_libjiagu)

哪天心情好，哪天在上传。

**本文和相关代码仅用于技术交流，学习研究，否则后果自付！**

[#逆向分析](https://bbs.kanxue.com/forum-161-1-118.htm) [#混淆加固](https://bbs.kanxue.com/forum-161-1-121.htm) [#脱壳反混淆](https://bbs.kanxue.com/forum-161-1-122.htm)
