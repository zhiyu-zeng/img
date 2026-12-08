---
title: 【看雪】UPX原理概述与爱加密so加固 (20年样本)
source: https://bbs.kanxue.com/thread-293817.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-08T08:31:37+08:00
trace_id: 86eba65d-82c7-4837-86ac-33d9faa26292
content_hash: 292614364b0dd02e00b5f383e04b6db56ad03462a882076ac430928213ba9404
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - Android逆向
series: null
feed_source: 看雪·Android安全
ai_summary: UPX v3.96 的压缩与运行时解压原理被系统梳理出来，并针对 2020 年爱加密加固样本（改魔术、加节、异或加密）给出改源码与动态 dump 两条还原路径。
ai_summary_style: key-points
images_status:
  total: 38
  succeeded: 38
  failed_urls: []
notion_page_id: 43075244-d011-8169-bac6-c5ef7abf1229
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> UPX v3.96 的压缩与运行时解压原理被系统梳理出来，并针对 2020 年爱加密加固样本（改魔术、加节、异或加密）给出改源码与动态 dump 两条还原路径。
> 
> - **识别 UPX：** 文件含 `UPX!` 魔术（或改为 `XXX!`）是首要特征；`readelf -S` 节表残缺、`readelf -l` 程序头异常只能作为怀疑依据，因为其他保护方案也会清节。
> - **四阶段结构：** pack1 保留 `xct_off`（首个可执行节所在偏移）前内容并插入一页、修复 dynamic/符号/重定位；pack2 压缩两块内容并前置 `b_info`；pack3 插入 loader 与 6 项数据、压缩 gap 与 PT_LOAD2、改写 init_array 首项指向 loader；pack4 追加 PackHeader 与 overlay_off 供 `upx -d` 使用。
> - **运行时解压：** 第一个 PT_LOAD 的 p_filesz 减小、p_memsz 加一页，第二个 PT_LOAD 整体后移一页；loader 经 init_array 接管，先算出 base 与 hatch，再建新映射、解压、重映射为 RX，最后把 munmap+跳转两条指令搬到 PT_LOAD 尾部执行。
> - **爱加密三处改造：** 魔术改为 `AJM!`；overlay 后填充大量 0 并追加节头表干扰 PackHeader 反向查找；除第二个 PT_LOAD 外数据统一 XOR 0x50，导致原 checksum 必然失败需注释掉校验。
> - **动态 dump 更省事：** 在 linker `dlopen` 与 `call_constructor`（第二次命中）下断，dump 两个 PT_LOAD 后只需把第二个 PT_LOAD 和 dynamic 的 p_offset/文件偏移改成对应虚拟地址，IDA 即可正常解析符号与代码。

**(20** **年样本)**

## 前言

几个月前开始录制upx相关课程，较深入的对upx原理进行了系统的了解，研究的版本是比较老旧的版本v3.96（可能技术已经有些过时），选择这个版本的原因是在课程最后有一个锦上添花的demo演示，演示的demo是使用了爱加密加固的某个app，这个样本是20年左右。说起这个样本比较有意思，当初我被公司外派到济南出差，目的是和多家加固厂商去竞争竞标这个app的加固权，竞争的厂家有梆梆、爱加密、齐安信、360、百度（我当时所在公司）等，最后爱加密毫无意外成为最终胜利者。

当时在过去的一段的时间里，我们的产品竟连很多过检都被pass，什么反调试、资源加密都过不了，毫无理由（当时我们在这方面做了很多，以一个做过正向和逆向的开发者我来说，我不相信这个结果），那竞品分析在当时就显得尤为重要了，就这样这个app因缘巧合的成了首选。这里偏离了今天的话题，只是这个样本确实有些意义。

好，样本的故事讲完了，现在有必要对我的课程做一个广告，请关注我的B站： [https://space.bilibili.com/1332269071?spm_id_from=333.40164.0.0](https://space.bilibili.com/1332269071?spm_id_from=333.40164.0.0)

## 确定一个ELF文件使用了UPX

首先我们需要确定一个ELF使用了UPX，很多CTF项目的ELF首选就是一个改了魔术的UPX“加固”。

### 特征1

文件中包含UPX魔术UPX!，或者修改了魔术的XXX!

未修改魔术图片展示：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/04c745e47ced2d39.webp)

修改魔术的样本图片展示：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e25c61d6bb524dc8.webp)

### 特征2

ELF（readelf -S）的section显示不正常或者只显示几个节（由此phdr（readelf -l）显示也会不太正常），下面是节头表展示（第二个圈起来的地方实际是使用UPX后主动添加的节，为了适配Android O以上版本，UPX v3.96处理section的逻辑存在bug）：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/18183f3226706116.webp)

下面是程序头表展示：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/42c34c8253a4a5c0.webp)

特征2不严格算是检测UPX的方法，现在很多保护方案都会对ELF做节的清除（还有其他各种手段），特征2首先让我们怀疑它可能是使用了UPX，然后通过特征1去验证猜测。

## UPX原理概述

是否写这篇文章我迟疑了很久，课程都录完了还有必要写文章嘛；重要是我现在实在太懒了，一点不想动脑子；但作为一个技术传播者，虽有些技术已经过时，不过让大家了解过去优秀厂商是怎么保护so的，也不算是一件坏事；至少在你做so保护的时候能多一个选择。我们下面的讲解都是基于arm32位架构，但我们不讲代码，不讲代码，不讲代码。

我们要明确UPX是一个压缩壳（节省文件空间，不节省内存空间），粗略的理解它，主要压缩了原ELF文件具备x权限的部分和其他部分，每个压缩部分需要一个特定的upx结构维护（b_info），压缩完成后一个upx loader会被添加至这个文件，最终压缩后的ELF需借助这个loader释放并实现所谓的“加载”。

### UPX之pack1

UPX压缩总共经历了4个阶段，pack1，pack2，pack3，pack4，我分别用图示和简单的代码给大家介绍一下（讲解过程中可能涉及到部分内容所属错位，但不影响理解UPX原理）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/37da1188891cab3a.webp)

这里有一个特别重要的变量红色的 **xct_off**，着重介绍一下：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5469f933ad264a21.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/78fcea75f0a47fd8.webp)

我们看一个正常的ELF文件，在列出的图片.plt是第一个PT_LOAD段中第一个具备x属性的节，因此v3.96版本得到 **xct_va = xct_off = 0x4d64。**

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/547d4d09d6d82636.webp)

绿色的 **xct_off = xct_off + page_size(低版本android是4k大小, 高版本16k)**

Pack1做了什么：

1、 把原ELF文件 **xct_off** 前内容原封不动拷贝出来

2、 在拷贝出来的文件（大小 **xct_off**）后插入一个页，文件大小变为 **xct_off**

3、 复制原ELF文件的section到新文件的 **xct_off** 后，第一个section的sh_off设置为 **xct_off**

4、 遍历原程序phdr和section表把notes提取出来，放在新文件的section后

5、 在notes后生成一个新的节头表字符串表作为新的节头表的字符串表

6、 插入l_info（12-byte trailer in header for loader）和p_info（12-byte packed program header）；简单说l_info就是记录插入upx loader信息头。

7、 我们知道程序运行需要dynamic，它可以解析出符号表，重定位表等程序运行时依赖的重要信息；dynamic在第二个PT_LOAD，此时新文件第一个段和第二个段之间多了一个页，它导致符号信息、重定位信息错乱， **因此这里要做一件重要的事情，修复这些信息**。

8、 修复Elf头（指向新节头表）和程序头表（主要是PT_LOAD段大小和偏移，dynamic偏移）

至此整个pack1完成，新文件对比旧文件（Elf头、程序头表、符号表、重定位信息都是修复后的），多出的一个页插入了上面提到的内容，这里不在赘述。

### UPX之pack2

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c7dd797c5d66b4cb.webp)

Pack2只做了两件事：

1、 压缩 **原文件xct_off** 之前的内容和 **xct_off** 到第一个PT_LOAD段结尾的内容

2、 在每个压缩块前面插入一个b_info（12-byte header before each compressed block），简单理解b_info就是描述紧邻着它后面的压缩数据的结构体。

注意：pack2的内容是紧挨着绿色 **xct_off** 的，即在pack1输出的数据后面。

### UPX之pack3上

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0b8794e6c772889d.webp)

整个pack3的图片比较大，我们把它分成两张图片，pack3的上部分主要做了两件事：

1、 插入6项数据（32位为24bytes），数据项含义请看图示

2、 插入upx loader，更新pack1中的l_info结构

### UPX之pack3下

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a1513a2f9e234e04.webp)

pack3的下部分主要做了以下几件事：

1、 把原文件第一个PT_LOAD和第二个PT_LOAD之间的gap压缩，写入新文件upx loader后

2、 正常情况下，一个ELF只有两个PT_LOAD段，因此只有1中描述的压缩gap + 压缩的第二个PT_LOAD段尾到文件尾的内容（但UPX源码包含多个PT_LOAD段的解析，即可以包含多个gap）；在最后一个压缩块后插入一个空的b_info作为压缩块结束的标志（仅填写UPX maigc）

3、 写入偏移大于红色 **xct_off** 的其他PT_LOAD段（两个PT_LOAD段的情况，这里就写入PT_LOAD2，但PT_LOAD2里包含重定位项指向的内存需要修复的已得到修复、dyanmic各个tag也已被修复，总之该修复的都修复了）

注意：如果一个ELF文件使用UPX压缩，UPX压缩程序计算出的压缩率不合格，UPX程序会退出并给出提示；但出于保护ELF文件的目的我们修改了UPX源程序，让它即使压缩率不合格也进行压缩并输出，这个时候在最后一个b_info(压缩块结束标志)和3描述的内容之间会被填充0；我上面提到过UPX是压缩壳，节省文件空间，不节省内存空间；如果压缩率特别大（原PT_LOAD1的文件空间未被占满），后面紧挨着第二个PT_LOAD段，文件自然就小了，但是如果压缩率不合格，压缩前后文件大小基本变化不大。

4、 修复原init_array（没有UPX创建，UPX v3.96认为一般编译器会预留几个空槽位，我们不讨论它的严谨性和存在的bug）第一项指向upx loader地址

5、 修复第一个PT_LOAD的p_filesz（压缩了，占用文件空间变小），修复第二个PT_LOAD的p_offset（起始位置发生了变化）

### UPX之pack4

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/282ef358f594baa9.webp)

Pack4做的事情比较简单，在pack3内容后面插入一个PackHeader，在PackHeader后面插入一个overlay_off（见pack1，实际指向p_info）， pack4插入的数据应用场景是静态解压（upx -d）时使用。

## 压缩前后对比

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/80c86952ccdaa465.webp)

上图简单的对压缩前后的文件进行了比较，完全相同的数据只有第二个PT_LOAD（简单的认为相同吧；偏移不一样）；图示也展示了压缩目标在第一个PT_LOAD；压缩后的文件尾部没有节头表信息；压缩率合格的文件比原文件要小很多。

## 运行时解压

我这里对运行时解压做一个简单的介绍，想了解详细内容的可以去观看我发布的视频。

首先需要明确以下一些内容：

讲解运行时解压，我们需要站在运行时视图，即linker加载和映射ELF的视图，主要看PT_LOAD

1、 文件被压缩第一个PT_LOAD的p_filesz减小，p_memsz增加了1个页大小

2、 第二个PT_LOAD，满足压缩率的情况下，p_offset减小，p_vaddr增加了一个页大小, p_filesz和p_mem_sz大小不变

3、 UPX_loader在第一个PT_LOAD内，除第二个压缩块（第一个PT_LOAD中偏移大于 **xct_off** 到第一个PT_LOAD尾）外，其他压缩块不参与运行时，除第一（没办法它在第二个压缩块前面）、第二个压缩块linker不会加载其他压缩块。

4、 Linker加载使用UPX压缩的ELF和原ELF在内存中的视图对比，逻辑上仅仅是看到第一个PT_LOAD变大了一个页；第一个PT_LOAD多了一个页的大小，导致相邻的第二个PT_LOAD整体后移一个页。

我们来看一下对比图：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aa90f07ac68402eb.webp)

上图给我们展示了原ELF和使用UPX压缩后的ELF加载到内存中的视图对比，验证了我们上面提到的4，asl_delta是一个页大小，通过前面讲解的pack2、pack3流程可知 **upx_data** 包含第一个、第二个压缩块，部分upx loader依赖数据项和upx loader。

### 解压流程

我们需要依赖pack2和pack3

1、 init_array第一个函数指针指向的是upx loader的地址，upx loader首先接管程序

2、 看pack3流程图，通过保存的数据，可以用保存“从起始偏移到此的长度”项所在的内存地址 - “从起始偏移到此的长度”项的值得到该ELF被加载的基址base；获取第一个压缩块结构体b_info偏移 + base得到第一个压缩块结构体b_info（后面的介绍为了方便，我省略了+ base操作）；获得原ELF第一条指令执行的地址这里命名为 **hatch（通过压栈保存，最后通过pop pc弹出给pc寄存器，完成切换回用户代码）**。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f3d2011da01061b0.webp)

3、 b_info结构保存着和它相邻的压缩块的解压后大小、压缩块大小等信息；第一个压缩块没有用途，直接通过计算跳过到第二个b_info，第二个压缩块是我们需要的数据

4、 在执行还原之前我们需要解决一个问题，我们先看一下最终还原后的视图

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/66a1ee51bf94ade8.webp)

上图是使用UPX压缩的ELF刚刚被映射进内存和执行完upx loader还原ELF后的对比视图；从图片中可以看到，在执行还原逻辑时，内存中的upx_data（上面有描述）会被解压后的数据覆盖，而upx_data包含upx loader；为防止upx loader被覆盖，必须提前把upx loader剩余代码拷贝到其他地方继续执行。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8fd96e8a78002ccf.webp)

5、 建立新内存映射，拷贝 **xct_off** 所在页数据、压缩数据（第二个压缩块），upx loader剩余代码（decompressor、f_unfilter、f_supervise）到映射页，跳转到upx loader新代码f_supervise处继续执行（这之前先刷新指令cache）。

6、 f_supervise首先重映射第一个PT_LOAD段从 **xct_off** 到第一个PT_LOAD尾（+W），后面数据还原和解压都是基于这片内存区域。

7、 还原 **xct_off** 所在页数据（前面拷贝出去的）、解压压缩块、替换hatch（这里的hatch有别于前面提到的 **hatch**，这里的hatch包含两条重要的指令，一条是对5执行解除内存映射，第二条是跳转到用户 **hatch**）、执行f_unfilter，修改6重映射内存的属性回RX。

8、 这里是不是可以执行用户的 **hatch** 了，并不是；7提到过hatch第一条指令是解除对5创建的内存映射(munmap)，如果解除了5创建内存的映射，那upx loader中跳转到用户 **hatch** 的指令就丢失了；因此这里得对7的替换hatch做一个说明，为了防止跳转之前upx loader最后的指令被破坏，最后这两条hatch指令会被拷贝到还原后的解压数据的后面，也就是第一个PT_LOAD尾（一般两个PT_LOAD之间都会有gap，因此这种方式没有问题）；这个在上面的图示有有体现。

9、 跳转到hatch，执行munmap和跳转到用户 **hatch** （用户第一条指令处）

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5eb006a6277388d9.webp)

## 静态时解压

静态时解压（是我给起的称谓）是非运行时利用upx -d命令执行文件解压；下面对静态时解压流程做一个简单介绍：

1、从文件末尾向前搜索UPX PackHeader（通过魔术UPX!），PackHeader后的数据就是overlay_offset；这么做的原因是对齐会导致最后的4字节不一定是overlay_offset； PackHeader中包含当前使用UPX版本信息、平台架构、压缩方法、压缩等级、压缩大小、解压后大小、以及一些校验值。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/64e4200bb749abd9.webp)

2、解压第一个压缩块（pack2中有讲，它是完整的原ELF从文件偏移0到 **xct_off** 的数据）

3、解压第二个压缩块（原ELF文件 **xct_off** 后到第一个PT_LOAD结尾的数据）

4、解压第一个gap（原ELF文件第一、第二个PT_LOAD之间的gap）

5、 解压第二个gap(正常情况下标准ELF文件就两个PT_LOAD段，UPX程序生成两个gap)，第二个gap是原ELF文件第二个PT_LOAD尾到文件尾的内容

6、 把第二个PT_LOAD按照phdr描述（第二个PT_LOAD）写回解压的文件（同时修复dynamic，恢复user_init、恢复已修改的重定位项对应的重定位数据的信息等）；UPX确实把这个步骤放在了最后；更加容易理解的步骤是先执行5在执行6。

至此整个文件已完全恢复如初。

## UPX观后

这里补充一些内容，让大家加强对UPX的理解：

1、 无论怎么对ELF文件变形，变形后的文件必须能够让linker正常加载

2、 在Android平台linker加载一个so文件需要完成以下重要步骤：

2.1、通过ELF程序头表找到dynamic、解析PT_LOAD计算映射空间、完成映射

2.2、prelink_image，主要完成dynamic解析

2.3、relocate，依据2.2步骤得到的重定位表信息完成重定位

3、UPX压缩后，修复了dynamic的偏移，修复了PT_LOAD各项属性（文件偏移、占用文件大小、占用内存大小等），执行上2.1动作和之前无异

4、dynamic数据并没有被压缩，只是dynamic位置和dynamic tag位置发生变化，UPX执行压缩时已经修复相关数据，可以认为它等同于原ELF的dynamic

5、重定位表项没有被压缩，同时执行UPX压缩时修复了重定位表项和重定位表项指向的重定位数据的相关信息；可以认为它等同于原ELF的重定位数据

由上可以知道UPX压缩后的文件满足linker加载ELF文件的所有条件，它没有破坏原文件的这些信息，linker加载原文件和新文件没区别。

## 爱加密UPX

讲了这么多，应该把UPX重要流程讲清楚了，现在我们进入最后部分，分析一下20年的这个样本。从文章开篇的图片可以知道这个样本在使用UPX时多做了两个处理（其他的需要分析）：

1、 修改UPX魔术UPX!为AJM!

2、 在overlay后面填充了很多0，并在填充数据后面添加了几个节头表信息，最后在节头表信息后面又填充了很多0

我以两种方式教大家遇到UPX压缩的文件，怎么快速还原

### 从源码入手

这种方法就是通过不断的输入upx -d xxx来纠正源码，let’s go在不做修改任何的情况下一步一步测试。

#### 第一次尝试

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/11c55fbecc3e5517.webp)

静态解压时首先执行源码p_unix.cpp的PackUnix::canUnpack方法，此方法会从输入文件的末尾向前移动一定长度去查找PackHeader（通过对比UPX魔术来确定PackHeader的起始位置）；上面提到过，使用了UPX压缩的爱加密so肉眼可见的多做了两个处理（见上面1、2描述），这会导致upx执行解压时找不到PackHeader而报错退出；部分代码展示：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ecb55613753b7e40.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3e73439ed92066e4.webp)

稍微处理一下源码就能解决这两个额外处理；第一修改源码中的魔术为AJM!,第二反向查找魔术把新魔术偏移赋值给PackHeader，如图：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/16e5c4502fb21ac4.webp)

#### 第二次尝试

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ddff599c5de3a98.webp)

不错哦，上面的错误不见了，但很遗憾，我们遇到了新问题；继续回源码中找答案，经分析代码已执行到p_lx_elf.cpp的PackLinuxElf32::unpack方法，代码逻辑首先测试解压第一个压

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7dd0134e672e4123.webp)

缩块（pack2中有讲，它是完整的原ELF从文件偏移0到 **xct_off** 的数据）；解压后从偏移0开始它应该包含一个标准的ELF头，对该ELF头做校验失败会抛出异常并推出。我们增加一些日志输出观察它是否包含正确的ELF头（至少包含ELF magic）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c516ed84b3e3e5d6.webp)

上图前4个字节确实不是ELF魔术，其他信息也不对，同时上图中包含太多的0x50，熟悉加密的同学应该不难猜测，这段数据使用了xor加密，而key就是0x50；我们先写个小程序测试一下，我们取这段数据的前4字节异或0x50看结果是不是ELF魔术。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a912e995b35f9665.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a9b30a55edd6dd78.webp)

从测试程序和程序结果证明了我们的猜测，那我们继续修改源码吧，为方便演示，我们让日志输出缓冲区变小一点（只输出ELF头）。

#### 第三次尝试

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/29483168caf5235e.webp)

又进步了一点，但仍然报错，继续分析源码，在PackLinuxElf32::unpack最后几行（证明解压已经完成）但在checksum校验时失败，经过仔细分析得出结论，爱加密并不是标准的UPX压缩，它对一些压缩块做了加密处理，这个checksum是加密后压缩块的，这会导致你解密后的压缩文件checksum校验失败，而不解密压缩块根本无法还原出原文件；因此只能注释掉这几行无用代码了（后面我会再次验证）。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c09f7df00c674955.webp)

#### 第四次尝试

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8e92916c80c9b6da.webp)

似乎我们成功了，但真的成功了嘛，让我们看看它的节头表：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ec66c8c9a115b0cf.webp)

数据完全对不上呀，连我们解密的第一个压缩块（包含ELF头的部分）都没有还原；问题出在哪里？上面我其实提到过，对ELF头的校验发生在测试解压第一个压缩块，这里测试解压只是做一些校验，并没有真正的解压，我们必须修改真正解压处的代码；好我们继续修改，这里我直接给大家结论，虽整个文件还原涉及很多压缩块（静态时解压已经描述）但除第二个PT_LOAD外其他数据均进行了相同的异或加密。

#### 第五次尝试

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4f5bdb8ca4535e88.webp)

从图示上看这次我们终于成功了。

#### 再看checksum

既然能正确的还原整个文件了，那是不是checksum就可以通过验证了？我们把校验checksum的代码注释去掉测试一下：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f0f98590205da6e.webp)

图示再次验证了我的推测，不明白的可以继续回看我上面的描述，结论是这几行代码必须注释掉，无需校验。

#### 总结一下

对比标准UPX，爱加密主要做了三点更改：

1、 修改UPX魔术

2、 在overlay_off后面添加了一些ELF节，对抗UPX查找PackHeader

3、 对除第二个PT_LOAD外的其他数据均进行了异或加密

#### github代码

[https://github.com/ylcangel/upx-v3.96-ajm](https://github.com/ylcangel/upx-v3.96-ajm)

代码已经上传至github，欢迎大家点赞支持

### 动态dump+修复

方法动态dump+修复要比依据代码修改容易得多，即使你对标准的UPX做了更深层次的魔改也无妨（运行时解压和UPX观后陈述了跳转回用户user_init时，数据已完全解压），我们无需关注算法和实现。

#### dump思路

ida调试，在linker dlopen处下断，通过第一个参数name确定我们需要的库被加载；

在call_constructor下断，当断点第二次进入call_constructor时，UPX loader的代码逻辑已执行完，就可以dump库了（dump内存中的两个PT_LOAD）。

但dump出来的数据使用ida打开是存在问题的，我们分别查看一下dump出来的ELF的程序头表和dynamic，首先是程序头表：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b062b8d3938f4026.webp)

在看看dynamic：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8f0738365e0ac777.webp)

很明显很多数据存在问题，为什么呢？很简单，要理解静态查看ELF使用的是文件偏移，动态查看ELF使用虚拟地址。

ELF被映射进内存是动态视图，第一个PT_LOAD文件偏移和虚拟地址都是0，因此没有问题；第二个PT_LOAD和dynamic（被映射进第二个PT_LOAD）在内存中使用虚拟地址没有问题，但是现在我们要静态查看，需要修复它们的文件偏移。

#### dump后修复

修复思路非常简单，只需要修复第二个PT_LOAD和dynamic的文件偏移为虚拟内存即可。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f30e9069ddb94929.webp)

现在让我们在看看dynamic：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4985390b4a89af34.webp)

dynamic正常了，同时ida打开也正常显示了（这里不截图了），能找到符号表、代码等，可以静态分析了。

至此整个UPX v3.96的原理和20年爱加密样本全部分析完毕，技术无止境，一直在前行！如果想详细学习这方面知识请去我的B站观看视频： [https://space.bilibili.com/1332269071?spm_id_from=333.40164.0.0](https://space.bilibili.com/1332269071?spm_id_from=333.40164.0.0)

**声明：**

**本文和相关代码仅用于学习交流目的，用于其他目的后果自付！**
