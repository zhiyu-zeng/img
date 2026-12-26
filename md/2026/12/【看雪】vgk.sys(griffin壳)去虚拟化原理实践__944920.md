---
title: 【看雪】vgk.sys(griffin壳)去虚拟化原理实践
source: https://bbs.kanxue.com/thread-294030.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-26T18:49:57+08:00
trace_id: 89b02a47-9b9c-4e58-8e49-a5629bbd3c36
content_hash: 9acac1a0e9e1568c9774e2f20f0599f7e03d911196b88d37f78d544615633fd5
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 34
  succeeded: 34
  failed_urls: []
notion_page_id: 44275244-d011-81f7-a915-d0c9c55d1da8
ioc: null
---

一年前，一直以为对于AI来说， **两个虚拟化(软件虚拟化/硬件虚拟化)是很大的挑战。**

-   软件虚拟化防止AI逆向，因为AI没有训练过我们的vm的专属指令集，再加上vm引擎自己的代码又经过各种mba/sub/fla/bcf 混淆膨胀，所以理论上应该很难搞定，还是需要人的相关知识储备而非许愿。
-   硬件虚拟化代表了极高的开发门槛以及扎实的底层储备知识，AI 就算写了很简单的个bug(比如host 向guest nmi注入的时间窗有些竞态)，几十分钟后，出现卡死/死机，都无法下手排查。

但是一年后我彻底错了，AI爹无情平推所有行业，只要接上相关tools/skills/mcp，一切都不是问题。这无疑超出了我作为碳基小模型的上下文了。

现在AI文章一大堆，全是AI自己的黑话，信息密度极高，没有人味，就像是给AI写给AI看的。完全没有读下去的欲望。所以我时常在想，AI时代写文章记笔记是否还有意义。

这个问题我现在还没有答案，因为AI的出现好像让我自己的工作都没有意义了，还记得那是一个炎热的夏天，我怀着对二进制安全的热爱进入这个行业。

以前的学网编，可以手搓一个http的client 和 server，现在让我手写个hello world，我去import头文件的时候都有点陌生。

以前学linux的时候，学各种bash命令，什么管道/正则，不说敲的飞起，但是至少还是能看懂的，当时记得在图书馆，配linux虚拟机环境都配了一整天，结果还没搞定，气的晚上都没吃饭。现在好像这种配环境这种事情，给AI大人一个bash或者psl，他几分钟就能做出来花。

所以AI越来越强，技术越来越廉价，我学的东西真的还有意义吗，我认为有的，如果说一切都没有意义，那自己就可以赋予它任何意义。并且无论是从结果和过程来讲，对我来说都很有价值。就比如我在古法学习的时候，搭建linux的虚拟机环境，我搭建了好几天，最终成功了，其实无论是过程中的进展和最终成功，我都很开心。AI出现，可能削减了部分 **中间过程**，让你一键许愿成功，最终写了一个过去几乎不可能完成的项目，我觉得项目跑起来的时候，还是很自豪的（所以有人说用AI和赌博很类似）。

这个文章涉及到到的项目也是我用了很大成本的token才跑出来的，当然过程中我也有参与，不过只是在指明大方向。最终花了2~3个周末把vgk和javelin的所有东西都给devirt了，虽然并不完美，但是拿到AI的分析报告，也学习了很多之前没有了解到的知识。

但是我对于AI使用的方法还不算很了解，只知道是类似引导符号执行的方法，所以回到前言，记笔记到底还有没有意义，我不知道，但是这个笔记是为了让我了解一下" **中间过程** "，体验一下欣赏沿途风景的美好。（也当作AI训练的语料吧

## 技术路线

## 静态引导符号执行

devirt的技术路线是通过 **静态引导符号** 执行，在符号执行引擎开始的时候设置好所有寄存器符号和初始栈符号，把所有寄存器符号执行的结果用dag表示，\*\*一旦出现访存符号/br指令的时候，就emit IR，从而希望消除掉vmcontext/vmstack/vip等虚拟机的概念，并且自动去掉一些混淆。\*\*这里IR 其实使用啥都无所谓了，因为AI写代码没成本，所以我直接让AI去使用了LLVM IR，但是这里也没用remill，完全是AI自己去基于Capstone写了python脚本，然后根据x86汇编直接转换成LLVM的IR。

变成LLVM IR之后就很简单了，直接使用llvm后端编译成bin，就是devirt之后的成品了，当然IR可能还是有一些混淆没去干净，这一步还可以自己写pass来进行特殊的优化。

技术路线就是上述这种，看起来似乎很通用，实际确实很通用，一般来说只需要做到对vm出现的mba进行化简，就真的可以做到所有vm都能devirt两下了。

但是对于vgk/javelin用到的Griffin壳，其实还是非常麻烦的，我从devirt进度0-60%只花了一个晚上，但是从60%-90%花了我4个周的周末时间，因为Grffin的vm还不像传统的栈机vm，他是寄存器机，也没有专门handler，是流式内联的，并且handler的mba应该是参考了loki mba，非线性mba化简起来非常非常慢，只能用simba那种，先用随机数猜是不是，如果不同，才能上z3，而且上z3也经常unsat或者超时，无法证明是mba常量。

这种我叫做 **静态引导符号执行**，和动态符号执行的区别就是控制流到底是怎么恢复的。

正常的Concolic或者一些trace，再去使用Triton去解分支，这个方法是纯静态的，cfg恢复是靠不动点和路径约束去做的。

## griffin vm分析

前面提到了，griffin 和传统的vmp/tmd不太一样，首先他就不是栈机，AI认为是寄存器机，但是我更偏向有点像x86去模拟x86的虚拟机。 **主要强度在于指令膨胀和mba，以及里面的一些小trick** s，比如每个handler都有密钥，还有一些点函数的概念，点函数没有通过校验。前一个handler算错密钥，可能会影响几百个handler之后的控制流。

总之griffin 应该很大程度上参考了这个论文：https://www.usenix.org/conference/usenixsecurity22/presentation/schloegel

**而符号执行虽然通用，但是还是需要处理mba和一些混淆的，不然纯靠z3硬解不现实，所以我们还是需要分析一下griffin vm的整体架构，从而做到对症下药，在符号执行devirt引擎里面做patch。**

里面的点函数 / 非线性mba 都和griffin的vm 有异曲同工之妙

![image-20261226133214512](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fe1f4fd90dd6f5c5.png)

一般来说，有 `grfn0/1` section的就可以认为是griffin壳了，但是这个本身也可以定制，比如上面是 `vgk.sys` 的

而javelin的 `eaac.sys` 用的区段又是 `grfn1*` grfn2\*\`这种

首先前面提到过，griffin是 **纯寄存器机，所有寄存器保存在VMContext里面，并且涉及到VMcontext 的 寄存器轮转**

### enc_flags handler派遣

比如可以看下面的汇编，在进入handler之前，vmentry会在开头拷贝vmcontext到vstack

同时handler头部会使用类似loki mba，解密出来当前handler的 **seed**， **每个handler 有一个enc_flags的入参，经上一个handler传递，handler内使用的vmcontext的常量偏移，以及handler本身执行的原始逻辑，都使用解密后的seed进行加密，这个seed是经过非线性mba和不透明谓词进行混淆的**，同时假装使用了栈上的随机数据来防止数据流分析

![image-20261226133603119](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9d40c2c9979e2a52.png)

handler之间流式handler，依靠handler的 **call rva** + 混淆查表计算出来下一个handler

![image-20261226134049400](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d075beab8cba84fa.png)

call vmentry 这里，拿到的就是这个返回地址，griffin 把这个当作caller id,这个rva实际上是要充当解密下一个handler的密钥的，因为调用点不同，所以vmentry派遣到下一个handler是不同的， **并且根据这个计算next handler**，

回到刚才拿到rva的计算的hash，然后根据这个hash 在做两次hash,两个hash分别当作哈希桶和哈希桶索引，拿到加密后next handler的值

![image-20261226134119379](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5dcb701b1095f5e4.png)

到下一个handler之后，根据上一个hanlder的入参，解密出来当前handler 的 seed

![image-20261226134311233](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6ecc9316919c6d05.png)

这里就体现到了 `enc flags` 的作用了，本质上这个enc_flags要参与控制流运算，来生成这个handler的loki的seed，这个seed会参与后面所有的运算，一旦算错，那么vmcontext的load restore全错。 **(Handler 内的槽位偏移、立即数先由 `enc_flags` 派生种子，再配合模逆元与非线性多项式 MBA 实时解码)**

### vmcontext轮转

并且vmcontext 的布局，每经过一个handler都会shuffle

![image-20261226134401639](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/436a0c9ba53380e6.png)

### jcc

#### sha256点函数

比如原来分支，原始C代码是这样

```c
if (arg_1 == 3) {
    val = 真分支目标值 / 跳转地址;
} else {
    val = 默认分支值;
}
```

在加了grffin vm之后，先生成一个salt，然后在编译期算出来 msg = 3 + salt的32字节值，然后对这个数字进行sha256 hash，生成32字节的数值

其中前28字节当作key1，后4字节当作key_temp， **但是key_temp不明文存储，而是根据跳转分支计算delta**，当作key2(key2 = 地址 - key_temp)

![image-20261226143426607](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9c7e862997aa6b78.png)

然后就跳转到比较前面24个字节的代码，其实就是在比较key1

![image-20261226143619165](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6adb8b36d3b05e10.png)

**如果前24字节都匹配，取出来key2，此时key2 + 计算出来的真sha256最后四字节，就可以算出来目标地址了！**

对于这种，我们的符号执行引擎里面做了如下的兼容，匹配到类似的校验逻辑，直接开始撞库，然后就恢复出来了arg_1 ，从而还原出来if(arg_1 == 常量)的逻辑

![image-20261226150917938](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e02419c1ae8ad168.png)

#### cmov

前面提到了griffin 的handler开头执行了一些操作，比如shuffle或者是enc_flags解密，而不同分支handler的vmcontext布局 和 enc_flags的密钥是完全不同的，对于正常的分支，griffin没有vip，handler末尾只有一个无条件jmp reg，所以使用cmov进行cfg控制是griffin vm常见的作法。

比如下面这种逻辑

```c
if ((unloadFlags & 1) != 0) {
    g_VgkMinifilterMandatoryUnload = 1;
    return 0;               // 真分支 -> Handler 0x1409EA2EB
}
return 0xC01C0010;          // 假分支 -> Handler 0x14025902F
```

griffin不能简单的直接通过vjcc过去，在过去执行，还需要做三件事情

1.  选出真/假分支对应的 **加密跳转目标地址** （存入 `[rsp+0x160]` ）；
2.  选出真/假分支各自需要的 **16 个目标 `VMContext` 洗牌槽位偏移** 与下一块 `enc_flags` ；
3.  在块尾统一用 Loki MBA把 `[rsp+0x160]` 解密进 `rax` ，最后一条 **`jmp rax`** 跳走

比如这个时候r8是真分支的rva(加密的)，r9是假分支的rva

![image-20261226151705402](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/70ef13754525e551.png)

可以看到，通过cmov + test flags，将下一个真正基本块的vmcontext一个槽位切换。

**后面会执行相同的操作14组cmov，切换完成了下一个handler的全部vmcontext槽位和enc_flags**

![image-20261226152005180](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d1a00c8f46006152.png)

切换完成之后，那就直接走到末尾的无条件jmp rax，跳转到下一个handler了：

![image-20261226152200147](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a8c5fceae8f0ac4a.png)

这个符号执行引擎就直接把cmov便达成ite(cond, E_true, E_false)，化简mba就可以自动emit IR了

#### 循环滚动密钥

在循环虚拟化的时候，每次循环增加一圈，循环数i变之外，griffin还会改变当前handler的enc_flags

奇偶循环，使用的不同的enc_flags是不同的

![image-20261226155141413](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/79cf56ce047fe892.png)

这看起来没啥，但是对于符号执行就比较麻烦，因为我们是 **通过不动点合并回边 + Widening** 来恢复循环的

**比如第一遍进入这个循环，末尾handler vjcc执行后发现又重新执行到了这个handler的头部，这就有一个回边，符号执行引擎通过对比两次的引擎状态，就会进行 `Widening` ，拿到循环变量 `i` ，生成一个符号 `%i_loop`**

\*\*然后i = %i_loop，此时i就是符号了，\*\*这样就会触发emit IR，于是就会自动使用LLVM IR 的标准 `for/while` 循环了

但是一旦有这种，这个逻辑就会炸了，因为不止循环变量 `i` 变了，栈上的enc_flags也变了，按照我们引擎的做法，Widening了这个enc_flags成符号。ok，彻底爆炸，因为他本来就是seed常量，后面任何使用这个enc flags进行解密的，全报 `ERROR_MEMORY_MODEL` ，并且就算中间没报没建模的错误，到块尾也是必定失败的，因为next handler 的jmp rax，rax的dag里面一定要通过enc_flags解密。

所以这个需要做兼容，对于一旦出现回边，正常的 `i` 变量可以符号化，但是enc_flags这种同样变换的内容绝对不能符号化，而是有约束符号化，然后再用z3求解

### 内核CET 影子栈兼容

这个就是griffin对于内核的CET影子栈做到兼容，不过现在大部分vm，比如vmp等商业vm也都做了内核CET兼容，倒不是个什么新鲜玩意。

griffin在vmentry的时候，会把call vmentry，调用点压栈当作 `caller_id` ，前面讲enc_flags的时候提到，他需要计算下一个handler

![image-20261226160219866](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53f2785893b63600.png)

这个就导致了，vmexit的时候，不能直接jmp 到下一行，不然后面执行到原生ret的时候影子栈和物理栈不透就#GP了

他设置了一个缓冲，vmexit 跳转jmp rax的时候，重新push，任何执行一次ret，这样就刚好落在了call的下一条jmp rax了。

![image-20261226160410238](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4686656a78791673.png)

这个不会影响符号执行引擎

### 不退vm的外部call调用

传统vm 调用外部call的时候经常需要vmexit，先把栈还原，然后在原生环境里面调用call api，但是griffin不需要的

需要调用外部api的时候，直接调用

![image-20261226160859125](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b0c92674d864bf1a.png)

### 虚拟栈和原生栈混用

**正如上面说的，正常的传统vm，在调用外部call的时候，必须要vmexit，因为虚拟机和原生环境，用的栈是不一样**。这就导致必须先vmexit，把栈还原了，才能开始调用，不然vm里面的栈abi约定和x64下的api完全不一样，不vmexit肯定就炸了。

grffin正是因为混用了自己的虚拟机栈和原生栈（其实我也不是很了解编译原理，但是我感觉这和他的vm架构是寄存器机有关）

![image-20261226163030698](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8e1803bd0b3c2dab.png)

就因为混用，导致我们emit IR的时候就得明确区分，导致是壳自己的vstack，还是业务的真实内存，比如下面的汇编代码

![image-20261226163333019](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ffe0f095c998e682.png)

简而言之，大概就是

1.  某些访存，比如r14，他的dag 里面会出现+- rsp，实际上以及消掉，这个时候不能把他当作访问虚拟栈，必须emit IR
2.  使用混淆，访问虚拟栈故意不走 `rsp+offset` ，而是r14 + r12 == (+456 - 455)\*rsp\`+ 偏移，来进行混淆，变成两个rsp 高倍的寄存器，来进行访问虚拟栈

**所以我们提前建好栈的模型，分解一下这种高倍数访问栈，如果k = 1，验证一下当前的访问，如果落在虚拟栈，那就代表是原生的虚拟栈访问，如果落在比如传递给内核API的rsp上，也要emit IR，不然devirt的时候，传递的参数就消失了**

**如果k = 0，那就说明已经抵消了，必须emit IR**

![image-20261226163732634](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ff507d65d3be9bc7.png)

## devirt全流程

上面的griffin的vm分析，在对符号执行引擎做了专门的特化之后，就可以完整套用静态符号执行进行devirt了

总体架构大概是这样

![image-20261226170855218](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b288f886a2c0c4dc.png)

先扫`.grfn1` 里面的里面的固定vmentry特征，修复`.pdata` 和一些花指令，收集`.text` 往`.grfn1` 的所有E9跳转到list里面，然后对这个list的所有函数开始进行还原

每个工作线程拿到一个vmentry入口的rva，调用 `FunctionLifter` 把函数变成 `LLVM IR`

![image-20261226171620419](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7c103057554deed2.png)

在 `FunctionLifter` 里面，先去初始化了符号执行引擎，初始化各种cpu寄存器的符号

![image-20261226172438212](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/47ade5d3d5ec08c8.png)

![image-20261226172516437](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/763d2a1554ae76c6.png)

符号初始化完毕之后，就可以开始根据基本靠来进行符号执行了

![image-20261226172739197](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e9b1799810b8e414.png)

接下来的关键点就在于，通过基本快逐条取指令 `_step_insn_core` 这个函数，这个函数就是符号执行的关键了

首先使用capstone解密出这条汇编，当然，先要对一些特殊的汇编做兼容，很多其实直接next_va就行了

![image-20261226173838101](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/930dbc7f5bd18eaa.png)

这里面有一部分是专门做了Emit IR的特化， **比如rdtsc，\__rdmsr**，直接去emit 了 一个函数，因为AI认为这个地方是反作弊的检测。

然后就是对于一些最常见的运算指令，比如mov/add/xor进行模拟，这个地方需要做很多特化，就是我们之前在分析griffin vm的时候的一些特性

这里就不在赘述看了，主要是想看两个点， **一个就是常规的运算指令，符号执行对于griffin vm的特化，这个主要是加入z3 去混淆，不然dag会越滚越大，最终z3超时**

eng里面做了专门的优化，下面代码注释都写了

![image-20261226180111470](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8689131a56947b4a.png)

**这个地方，就是每一步运算构造的DAG都会进行化简，防止运算滚雪球**

一个就是jcc指令的符号执行恢复控制流的逻辑（比如这里就做了对于前面说的循环滚动密钥/sha256点函数的特化）

![image-20261226175909486](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/29fe621a9d7a6830.png) ![image-20261226180016092](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/180552e5ca986c62.png)

这个里面的很多，说实话我现在也不是完全清楚，很多都是AI的苦力活，devirt函数失败，排查到底是什么原因，再去逆向反汇编，一个一个找为啥失败。就像打地鼠一样

所以光符号执行这些指令，就给我干到了4000多行python脚本。

符号执行完之后，emit 出来的IR，就可以直接编译exe/sys/dll了，最后还有一点小优化，比如跑个mem2reg，和AI自己写的参考Simba去除mba，产出COFF的.obj文件，然后再原来的bin增加一个 `devirt` 节

-   解析 `.obj` 节表、符号表与重定位表： `COFFParsed`
-   把 `@g_xxx` 重定位回原驱动全局变量、把 `@sub_xxx` 重定位到 `.text` /`.devirt` 目标地址： `link_coff_into_devirt_blob`
-   追加 `.devirt` 新节到 PE 并修正头部，给原函数入口写 5 字节 `E9` 跳转到我们的devitr函数

至此，整个devirt流程完成，比如来看看 `vgk.sys` 的 `DriverEntry devirt` 之后的效果吧

![image-20261226180918889](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b882ee9e061917d3.png)

![image-20261226180925717](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/68658f8760531354.png)

还有点小问题，但是大体上已经是可以看懂了，而且我甚至还没全量devirt，比如有些分支，我是直接因为设置时间预算失败了，收敛成一个 `stub`

![image-20261226181020314](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9a6219fd843a4d44.png)

就算这样， **在我的9950x的全核心上跑了满满一整天**,直接给我cpu的利用率缩略图干成俄罗斯方块了

![image-20261226181336354](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/72a82c2c8cd32e86.png)

这个还是主要是因为z3证明一些东西，确实是比较耗费时间，比如jmp reg的ib的完备性， `add / imul / and / xor` 拼完 Loki 非线性常量 MBA 的瞬间等等

纯z3求解我看就花费了足足20多小时的时间，AI统计是99%时间都在z3的求解上面，但是好像也没啥好办法

griffin vm的非线性mba/handler开头的enc_flags，寄存器轮转，如果不是AI大人做了这么多逆向和符号执行引擎的特化工作，光靠一个人，很难想象工作量有多大。

即便如此，我在订阅了20x哈机密 +10 x的gpt跑，额度也是捉襟见肘，并且耗费了我足足3~4周的周末时间

可见，griffin的vm强度确实是很高的，在抗AI分析上，成本也很高。

## 彩蛋

vgk 在驱动里面留了一些比较有意思的小彩蛋，感觉他们的驱动开发者也是很有意思的人

![image-20261226184404208](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fcb74499ce27349c.png)

![image-20261226184351471](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9059fa4c593bbbe8.png)
