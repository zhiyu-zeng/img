---
title: 【微信】层层加密的多阶段木马分析
source: https://mp.weixin.qq.com/s/8qPJ8zBxQcatBTa4rdl8Ug
source_host: mp.weixin.qq.com
clip_date: 2026-12-04T03:37:16+08:00
trace_id: 6580c74f-520e-44dc-9a39-a4a8185f0e53
content_hash: 59aa2ebcad35b5976d4cf2291fa0763d292386db91c2f6c5415883e283403d9e
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 30
  succeeded: 30
  failed_urls: []
notion_page_id: 42b75244-d011-8173-94a0-d84574cfddcd
ioc:
  cves: []
  cwes: []
  hashes:
    - 00ca641e845c14b492649221a77683ec5aa6c25364555f82e6b83e9f7de392cc
    - 0e5679370e389cc7002cd09601a1f11d5f1d5b9bd9f4b19333414fb3749f2964
    - 2a074ec51ad2875d3a1eae0c64f09e7993e34c534917349a553aea854adffd3f
    - 56fee9b0f91a6af0c49dbbf0ab0bf1fa7a045f438be839c65dac5f067d2c79c5
    - 634765b4abec302eff20944c2c68812cd0179f59fd37539b830113191205f0d4
  domains: []
  tools: []
  techniques: []
---

**安全研究站** *2026年12月1日 22:47*

PS：文章中有一部分是AI写的，shellcode那块我也没看~懒了，丢给AI弄的，所以如果AI 味道比较重或者IOC有问题别在留言区叭叭我，有的关注都不关注的别来我这找存在感来，我也没收费，爱看看，不爱看关掉就完了

## 简介

最近寻思使用Reforge做一些样本分析的工作，所以让AI搓了个样本狩猎的工具，支持查看趋势、按家族/标签/类型列样本等过滤、查看样本详情、自动下载并解压重命名（防误触）等等，大概就是这么个东西：

![image-20261124172919435](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8e1335e438f7b677.png)

image-20261124172919435

大家知道比较多的还是银狐，所以就在 MalwareBazaar 上按标签筛了下——这个样本挂的就是 **ValleyRAT** 标签。挑了个个头小的，想着分析起来简单些，但是没想到啊，一层又一层的。。。每拆一层都想着，分析都分析了，整完吧，应该没啥别的花活了吧，结果发现这人简直就是魔鬼。。。

先对这个样本做个简介吧，这是一个很典型的多阶段攻击样本，样本自身资源段里藏着一块加密数据，解开后是两个文件：

-   冒充 Synaptics 组件的加载器 `alfvmpmqq.exe` ；
    
-   AES 加密的 shellcode `fudptxel.wpp` ；
    

加载器给自身提权、写 Run 键持久化，解密 `.wpp` 后先致盲 AMSI 与 ETW，再把一段只在内存中存在的 shellcode 送进 RWX 内存执行，这段 shellcode 最终连接 C2 `134.122.155.105:443` ，下载真正的Payload并执行。

## 一、样本初探

用Reforge打开后第一眼非常普通：306KB 的 PE x64，MSVC 编译， **没加壳**——入口、函数、字符串都摊在明面上，不设防的样子。

第一个反常出现在元数据页：段表里 `.rsrc` 段占了 **183,808 字节**——一个资源段吃掉了整个文件六成的体积，而标准资源（图标、版本信息）根本用不了这么大，里面八成藏着东西。

![段表：.rsrc 高达 183,808 字节](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e11c73f096664387.png)

段表：.rsrc 高达 183,808 字节

没壳 + 资源段占六成体积，两个特征凑在一起，基本就能断定是个释放器，从入口 main 开始拆就完了

## 二、第一阶段：释放器分析

### 1\. 敏感 API 的加密与动态解析

main 一上来先注册窗口类 `CtrlNotifySink` 。伪代码里这个字符串赋给局部变量 v6 之后就再没出现过，整个函数也没有 `CreateWindowExA` 和消息循环，看着像一段死代码：

![main 伪代码：CtrlNotifySink 赋给 v6 后再无下文](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2357e702051b988b.png)

main 伪代码：CtrlNotifySink 赋给 v6 后再无下文

对照反汇编看实际流程： `CtrlNotifySink` 的地址被写进栈上 WNDCLASSEX 结构体的类名字段，然后整个结构体的地址作为参数传给 `RegisterClassExA` ——字符串是通过结构体带进 API 的，这条数据流反编译器不会标出来，单看伪代码很容易误判成死代码。不过注册完窗口类之后确实没有下文了，窗口始终没建，注册这一步唯一的作用就是让进程看起来像个 GUI 程序，应付自动化检测。

![image-20261126152759467](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fd3576af7ebf13f7.png)

image-20261126152759467

接着 main 生成一个随机数种子：以 `GetTickCount` 返回值为底存进全局变量；注册表能打开的话，再把 `"Explorer"` 值的首字节 **加** 进去——注意是加法不是异或。旁边还有两个看着像参与的：APPDATA 路径的文件属性被存进了另一个全局变量，之后再没露过面；进程 PID 调完 `GetCurrentProcessId` 返回值就直接被扔了，压根没进种子，不过无所谓，光时间戳就够让这个种子每次运行都不一样了。至于这个种子后面喂给了谁，伪代码里追不出下文，先记着这个全局变量。

种子生成完，main 开始解第一个字符串 "kernel32.dll"。模块名没有明文出现在文件里，而是拆成三个 4 字节常量、直接写在指令中，运行时先写到栈上，再由一个循环把每个字节和 0xAC 异或还原，在反汇编里是这样：

![XOR 0xAC 栈字符串解密循环，常量与循环次数 0xC 同框](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/958864d89840c92d.png)

XOR 0xAC 栈字符串解密循环，常量与循环次数 0xC 同框

解密过程用下边的py脚本：

```python
ounter(lineounter(lineounter(lineounter(lineounter(line
import struct

dwords = [0xC2DEC9C7, 0x9E9FC0C9, 0xC0C0C882]   # 0x14B4 起三条 mov 的立即数
cipher = b"".join(struct.pack("<I", d) for d in dwords)   # 小端展开 12 字节
print(bytes(b ^ 0xAC for b in cipher).decode())   # -> kernel32.dll
```

这里不得不说有点阴险，导入表里明摆着 `KERNEL32.dll` 和下面一排 API他没用，因为一用就得在代码里写死它的地址，一条引用就够分析时顺藤摸瓜，看出这段代码在找 kernel32、准备解析 API。他异或造一份自己用，代码里只剩几个看着像乱数的常量，不指向任何地方，静态看连它是字符串都猜不到，做这个事是因为他偷偷藏了几个导入表里面没有的且看起来就可疑的 API，防止被人发现，这套写法还不依赖导入表，原样搬进没有导入表的 loader 和 shellcode 里照样能跑。

解出的模块名随后用于 `GetModuleHandleA` 拿句柄，解析的活儿由 `sub_1070` 来干：main 拿着这个句柄前后调了它 15 次，把要用的 15 个 API 逐个解析出来，再挨个判空，任何一个拿不到就直接退出。前面说的偷偷藏 API 就是说这块，15 个名字全是密文，运行时才还原，导入表干干净净，看不出背后用了哪些。sub_1070 的反汇编里有一条关键指令—— `movdqa` 把 16 字节从 0xF530 一次性装进 XMM 寄存器，那 16 字节就是解密的原料：

![sub\_1070 反汇编：movdqa 从 0xF530 装载密钥](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/653f8db5ba5bfe7c.png)

sub_1070 反汇编：movdqa 从 0xF530 装载密钥

sub_1070 的行为不多，手工还原成几行伪代码就是这样：

```c
ounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(line
LPVOID sub_1070(HMODULE hK32, char *cipher, int len) {
    // 1. 用 0xF530 处的 16 字节密钥 "eeeeeeeeeeeeeeee" 逐字节异或
    for (int i = 0; i < len; i++)
        cipher[i] ^= 0x65;              // 'e' = 0x65
    // 2. 解出来的明文就是 API 名，直接查 kernel32 导出表
    return GetProcAddress(hK32, cipher);
}
```

这套隐藏方案里其实有两处密文分开解， `kernel32.dll` 的密文写在栈上，异或 0xAC，解密循环写在 main 里。15 个 API 名的密文放在.rdata 的 0xF410–0xF4F4，异或 0x65，解密循环写在 `sub_1070` 里，每个调用点把密文地址和长度传进去，但是密钥都在解密代码旁边。每个调用点写法都一样，固定四步：mov r8d, 长度 → `lea rdx, [rip+disp]` （指向密文名）→ mov rcx, 句柄 → `call sub_1070` 。顺着 15 个调用点把密文名抄下来，几行 Python 逐个异或就能还原（节选，完整脚本 `decode_api_names_xor65.py` ）：

```python
ounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(line
# (调用点地址, 密文名十六进制)，密文抄自 .rdata
SITES = [
    (0x1542, "2617000411 0023 0C0900 24"),   # 11 字节
    (0x163C, "230C0B0137 00160A 1017 0600 24"),  # 13 字节
    # ...其余 13 条同理
]
for callsite, hexstr in SITES:
    print(hex(callsite), bytes(b ^ 0x65 for b in bytes.fromhex(hexstr)))
```

15 个API全部解出：

![image-20261126181345674](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0f579449d96d8549.png)

image-20261126181345674

这份名单和后面的行为完全对得上：FindResourceA 那一套解资源，CreateFileA/WriteFile/FlushFileBuffers 落盘，CreateProcessA 启动下一阶段。

15 个API里有 7 个 `WriteFile` 、 `FlushFileBuffers` 、 `CloseHandle` 、 `GetProcessHeap` 、 `HeapAlloc` 、 `HeapFree` 、 `GetFileAttributesA` 导入表里其实也有，这是静态链接的 CRT 反正会把这几个写进导入表，想藏也藏不掉。但是攻击代码并没有用导入表那份，后面解资源那段的反汇编里，全是 `call rdi` 、 `call rsi` 这类间接调用，走的是这里解析出来的地址，同一段里的 `GetLocaleInfoA` 、 `GetSystemMetrics` 才是老老实实打导入表的。既然整批解了，后续代码就统一用解析结果，这 7 个导入表里虽然也有，但两个入口指向的是同一个函数。

### 2\. 沙箱与调试器环境检测

main 把 15 个 API 解析完，紧接着连着调了几个环境检测函数 `HeapValidate` 、 `GetSystemMetrics(SM_CXSCREEN)` 、 `GetLocaleInfoA` ，查堆完整性、屏幕分辨率和区域设置；更前面还用 `GetFileAttributesA` 查过 APPDATA 路径。这几个在导入表里都有，调用走的是标准 IAT（ `call qword ptr [rip+…]` 直接指向 IAT 槽位），其中 `GetFileAttributesA` 比较特殊，它既在导入表里，又在那 15 个加密名字里，main 这里用的是导入表那份。攻击者只藏了干活用的那批，探测环境这几个在正常 GUI 程序里太常见，明着用不显眼。这些调用在正常程序里各有各的用途，凑在一个解密器入口处，基本就一个目的，先确认环境没被监控，再动手解密。先解析、后探测的顺序，伪代码里一目了然：

![main 后半段伪代码：动态解析调用表 + 探测](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/446e4c10f17da4b7.png)

main 后半段伪代码：动态解析调用表 + 探测

### 3\. 141KB 资源的解密算法

环境探测过了，main 接着定位那个 141KB 的资源 ，翻译成伪代码大概是 `FindResourceA(0, 961, "NETFXRES")` 。

![image-20261130105709705](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2825b68ec2b1907c.png)

image-20261130105709705

资源本体放在文件的 `.rsrc` 段里，具体位置记在段开头的一张登记表里（起点 `0x1D000` ，最前面的图里有，在工作窗口的信息页也能看到），找到编号 961（文件里是 `C1 03 00 00` ）然后按照这块的布局一顿翻（具体的我懒得写了），最终找到在 `0x1D290` ，141,029 字节，这块会先被拷进一块堆内存，解密就在这份拷贝上做，反汇编里是这样的：

![反汇编：ror4 解密循环](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/19e445addd43a129.png)

反汇编：ror4 解密循环

解密算法：

```apache
ounter(lineounter(line
key      = cipher[0..3];                        // 密钥 = 密文前4字节
plain[j] = ror4(cipher[4+j]) ^ key[j & 3];      // 半字节循环右移再异或
```

跳到十六进制视图的资源起点 0x1D290 看一眼，第一行开头就是这 4 个字节 `8D B2 61 F9` （工具里是小写显示），后面跟着的才是密文：

![十六进制视图：资源开头 4 字节 8D B2 61 F9](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ef701366f9bea45e.png)

十六进制视图：资源开头 4 字节 8D B2 61 F9

### 4\. 解出两个释放文件

解密循环跑完，main 后面跟着的代码负责把解密结果解析成文件：

1.  先读明文开头 4 个字节，知道里面有几个文件
    
2.  一条条往下走，每条先读 2 字节的文件名长度、按长度读出文件名
    
3.  再读 4 字节文件大小、按大小读出文件数据，读完一条接着下一条，读够个数为止。
    

每条就是：2 字节文件名长度 + 文件名 + 4 字节文件大小 + 文件内容，这段代码太长了就不截图了，实际解出来，开头密文 `f8 2b 16 9f` 解出 `02 00 00 00` ，就是 **文件数 = 2**，两个文件接出来就是：

-   **第一个文件**：文件名占 13 字节，就是 **`alfvmpmqq.exe`**，大小 0x00020C00 = **134,144 字节**，数据以 `4D 5A 90 00 03` 开头，就是 MZ 头。这是一个 **完整的内嵌 PE**，也就是说它在初始样本编译那天就已经整体打包在资源里了，不是运行时下载的
    
-   **第二个文件**：文件名占 12 字节，就是 **`fudptxel.wpp`**，6,816 字节，内容看不出任何结构，先记下这个名字。
    

用本地脚本按这套算法把两个文件完整提取出来，提取出来的 `alfvmpmqq.exe` 文件头完好，就是个结构完整的可执行文件，它的编译时间戳是 **2026-10-07 23:16:58**，与释放器自身的编译时间戳 2026-10-07 23:17:00 只差 2 秒，两个文件一批构建、先编载荷再打包塞进资源，时间戳对得上。整块数据的末尾还有一段长度前缀字符串 `14 00 00 00` + **"NVIDIA\\DisplayDriver"**，当时看着像干扰字符串。后文会看到，它其实是落盘时的子目录名。

### 5\. 落盘并启动

落盘的代码紧跟在解析循环后面（ `0x19E2` 到 `0x1D51` ）。上一节末尾那段看着像干扰字符串的 `NVIDIA\DisplayDriver` ，在这里派上用场了，它就是落盘的子目录名。

main 先用 `GetEnvironmentVariableA` 读 `PUBLIC` 环境变量，也就是 `C:\Users\Public` ，这个目录普通用户就能写，不需要管理员权限。读不到就换成写死在 `0xF520` 的 `C:\Users\Public` 。接着连调三次 `wsprintfA` ，三个格式串在 `.rdata` 里都是明文：

```python
ounter(lineounter(lineounter(line
wsprintfA(buf, "%s\",  PUBLIC)                       // 0xF40C -> C:\Users\Public\
wsprintfA(dir, "%s%s", buf, "NVIDIA\DisplayDriver")  // 0xF504 -> ...\NVIDIA\DisplayDriver
wsprintfA(exe, "%s\%s", dir, "alfvmpmqq.exe")        // 0xF50C -> 完整的 exe 路径
```

拼出来的就是 `C:\Users\Public\NVIDIA\DisplayDriver\alfvmpmqq.exe` 。

路径拼好，先拿它去调 `GetFileAttributesA` ，返回 -1 说明文件不存在，这才往下建目录、写文件。文件已经在了的话，这两步全都跳过，直接去启动。所以同一台机器上跑第二遍，硬盘上一个字节都不会重写。它只看 `alfvmpmqq.exe` 在不在，旁边的 `fudptxel.wpp` 就算被删了也不会补回来。

建目录是个小循环。把 `C:\Users\Public\NVIDIA\DisplayDriver` 拷一份，从头往后扫，碰到 `\` 就先改成 `\0` ，拿前面这一截去调 `CreateDirectoryA` ，调完再把 `\` 填回去。盘符后面那个 `\` 跳过不算，所以实际调了四次，依次是 `C:\Users` 、 `C:\Users\Public` 、 `C:\Users\Public\NVIDIA` 、 `C:\Users\Public\NVIDIA\DisplayDriver` 。前两个本来就在， `CreateDirectoryA` 会失败，不过返回值它根本不看，真正新建出来的是后两级。

然后对容器里的每个文件走同一套流程，写循环还原成伪代码是这样：

```c
ounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(line
h = CreateFileA(path, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
while (written < size) {
    n = min(size - written, 0x2000);              // 0x1CBA: mov r12d, 0x2000，超过就只写 8192
    if (!WriteFile(h, data + written, n, &done, NULL))
        break;
    written += done;
    Sleep(0);
}
FlushFileBuffers(h);                              // 每个文件写完调一次
CloseHandle(h);
```

`alfvmpmqq.exe` 有 134,144 字节，整块写了 16 次，第 17 次是剩下的 3072 字节。 `fudptxel.wpp` 只有 6,816 字节，一次就写完。

循环里的 `Sleep(0)` 不是真的要睡：参数给 0 只是把当前剩下的 CPU 时间片让出去，有别的线程等着就让它先跑，没有就立刻接着执行，不会停下来等，我也不知道他为啥要写这玩意，可能是copy哪里的祖传代码。。。

`CreateFileA` 的第三个参数是共享模式，意思是这个文件开着的时候，让不让别的程序也打开。释放器填的是 0，谁都不让。所以写文件期间别的程序打不开它，硬要打开只会报共享冲突（错误码 32）。平时删文件时提示"文件已在另一个程序中打开"，撞的就是这个限制，等它 `CloseHandle` 之后就恢复了。最后那个 `FlushFileBuffers` ，是因为 Windows 写文件时先把数据攒在内存缓存里，晚点再存进硬盘，这个调用是让它立刻存。

两个文件都落好，启动就交给 `sub_1220` 了。这个函数自己不解析也不导入任何 API，用到的三个都是 main 解析好以后当参数传进来的： `CreateProcessA` 、 `CloseHandle` 和 `Sleep` 。代码太长了就不截图了，大概就这么几步：

先 `Sleep(500)` 睡半秒，然后调 `CreateProcessA` 把 `alfvmpmqq.exe` 拉起来，工作目录设成刚才那个 `DisplayDriver` 目录。创建标志给的是 `0x1000000` = **CREATE_BREAKAWAY_FROM_JOB**。沙箱常把样本放进 Job 对象里统一管起来，带这个标志，新建的子进程就不挂在这个 Job 下面。不过它只在 Job 允许 breakaway 时才管用，Job 不允许的话 `CreateProcessA` 会直接失败，所以失败以后它还会把标志清零再调一次。重试出来的子进程还在 Job 里，但至少能跑起来。最后把拿到的进程句柄和线程句柄用 `CloseHandle` 关掉就返回了。

被启动的正是 `alfvmpmqq.exe` 。到这里第一级的工作就结束了，接下来看它留下的两个文件里都装了什么。

## 三、第二阶段：加载器分析

顺着执行流，把释放出来的 `alfvmpmqq.exe` （分析时已改为 `.test` 后缀防误运行）导入分析工具。它同样不带壳、导入表完整。

字符串视图先看一圈：Run 键路径、 `fudptxel.wpp` 、 `ChainingModeECB` 都在， `fudptxel.wpp` 再次出现，说明它确实要读取第一级留下的这个.wpp 文件；再看版本信息：InternalName `nttxjte` 、OriginalFilename `mvzamaf.exe` ，两个名字都没任何含义，Copyright 挂的却是 **`Synaptics`**。Synaptics 是触摸板设备大厂，但真正的厂商组件会有对应的数字签名和官方命名，而它一个都没有，伪造的大厂名字、配上乱码式的内部名，版本信息在这台机器上冒充厂商预装组件 的意图很明显。

![加载器字符串视图：IOC 一览](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/685fcdd32bc561dc.png)

加载器字符串视图：IOC 一览

![版本信息：Synaptics 伪装与随机命名](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0108b72efcdf40c0.png)

版本信息：Synaptics 伪装与随机命名

信息页里同样有料：导入表中 ADVAPI32 的 `OpenProcessToken` / `AllocateAndInitializeSid` / `CheckTokenMembership` 正是提权检查的全套 API， `RegOpenKeyExA` / `RegSetValueExA` / `RegEnumValueA` 对应 Run 键持久化。伪代码里才看得到的行为，导入表提前剧透了一遍。段表则中规中矩：七个段，`.rsrc` 25.5KB，伪装的版本信息资源就存在这里。

![加载器导入表：提权与注册表 API 集中可见](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b33e5b72af2c8c95.png)

加载器导入表：提权与注册表 API 集中可见

![加载器段表：.rsrc 25.5KB 存放伪装版本信息](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a0651099bb4fd4fe.png)

加载器段表：.rsrc 25.5KB 存放伪装版本信息

### 1\. UAC 提权重启

main 开头是 `AllocateAndInitializeSid` + `CheckTokenMembership` 判断是否管理员；不是就 ShellExecuteA(0, "runas", 自身) 带 UAC 弹窗重新拉起自己，然后退出当前实例，经典自提权重启：

![main 开头的管理员检查](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/490405ae4a867b0c.png)

main 开头的管理员检查

检查没过就进 `else` ， `runas` 重启那段在这：

![提权检查与 runas 重启](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9d8fee8f0a4f0029.png)

提权检查与 runas 重启

### 2\. Run 键持久化与随机键名

sub_1000 负责持久化：拿到自身路径后直接打开 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` ——伪代码里 `RegOpenKeyExA` 第一个参数是 `-2147483647` ，就是 HKEY_CURRENT_USER，全程没有碰 HKLM；写之前用 `RegEnumValueA` + `lstrcmpiA` 把现有值逐个比对，已经存有自身路径就不再写，重复运行不会留下一堆重复键，写入的值数据就是自身完整路径。这里有个有意思的设计： **Run 键名不是写死的**，而是用 alphabet 字符串 + LCG（ `v35 = v35 * 1103515245 + 12345` ，glibc 风格伪随机）现生成一串随机字母， **每台机器的键名都不一样**。所以静态 IOC 名单里捞不到这个键名，防守时只能靠"Run 键指向 Public 目录"这类组合特征。

![sub\_1000：打开 HKCU Run 键 + alphabet + LCG 随机名](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4051944ce312ab5e.png)

sub_1000：打开 HKCU Run 键 + alphabet + LCG 随机名

### 3\. 读取并 AES 解密 fudptxel.wpp

`GetModuleFileNameA` 拿自身路径 -> `lstrcatA` 拼上 `fudptxel.wpp` -> `CreateFileA` 打开。这个检查有点讲究： **文件不足 0x10（16）字节，连 16 字节整也算，就直接退出**，这个 16 不是随便定的，往下看就明白了。文件读出来后 `VirtualAlloc(0, size, 12288, 4)` 分了块可读写内存：12288 是 `MEM_COMMIT|MEM_RESERVE` ，4 是 `PAGE_READWRITE` ，先把密文整个读进这块缓冲区：

![读取 fudptxel.wpp 并分配内存](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7c6ad0a55a318b7a.png)

读取 fudptxel.wpp 并分配内存

接着走 BCrypt API 解密： `BCryptOpenAlgorithmProvider` -> `BCryptSetProperty("ChainingMode", "ChainingModeECB")` -> `BCryptGenerateSymmetricKey(…, v12, 16, …)` 到这里答案就出来了，v12 指向的正是 **文件头 16 字节**，那就是 AES 密钥；刚才"不超过 16 字节就退出"的检查，其实是在确认密钥存在。解密模式用的是 ECB，没有 IV，同样的明文块永远得到同样的密文块。当然，密钥直接放在密文文件头里，加密强度本来就只够挡"直接打开"，用 ECB 还是 CBC 并不影响这一点。解密完成后还有一步收拾现场：输出缓冲区的内存属性被改成 RWX 备用，原始输入缓冲区随即释放，为稍后直接执行做准备。

![BCrypt AES-ECB 解密，ChainingModeECB 明文可见](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/325d24e67a8ba050.png)

BCrypt AES-ECB 解密，ChainingModeECB 明文可见

### 4\. 内存补丁致盲 AMSI 与 ETW

解密产物是一段 shellcode，但直接执行会被安全软件拦下，所以它先把两道防线破坏掉。同一套手法做两次：模块名和函数名都是栈上用 dword 常量拼出来的，模块名是明文，函数名存的是密文，要过一遍单字节 XOR 循环才解出明文。找模块这步，amsi.dll 普通进程没加载过，调 `LoadLibraryA` 现场装进来；ntdll.dll 每个进程本来就有， `GetModuleHandleA` 一查就有位置。都齐了之后 `GetProcAddress` 查出函数地址 -> `VirtualProtect` 改可写 -> 写补丁 -> 恢复保护。两次除了密钥和长度不同，补丁内容也不一样：

| 目标  | 解码密钥 | 长度  | 补丁内容 | 效果  |
| --- | --- | --- | --- | --- |
| `AmsiScanBuffer`<br><br>（amsi.dll） | 0x11 | 0xE | `31 C0 C3`<br><br>（xor eax,eax; ret） | 永远返回"干净"，AMSI 扫描失效 |
| `EtwEventWrite`<br><br>（ntdll.dll） | 0xD2 | 0xD | `C3`<br><br>（ret） | 直接返回，ETW 事件不再写出 |

AMSI 这一侧的伪代码，从拼模块名到写补丁一屏看全。 `v106 = 1769172321` 就是 `0x69736D61` ，按小端一个字节一个字节读，正好是 "amsi"，俺之前开源的开发者工具箱里面就改了个hash分析的小工具：

![哈希分析工具把 0x69736D61 拆成字节序，小端读出 amsi](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dce19ef90d3afeab.png)

哈希分析工具把 0x69736D61 拆成字节序，小端读出 amsi

![AMSI 致盲与补丁写入](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/14624c5dd3d3aaeb.png)

AMSI 致盲与补丁写入

补丁落地： `VirtualProtect` 之后写入 `mov word ptr [rbx], 0xc031` + `mov byte [rbx+2], 0xc3` ，正是 `31 C0 C3` ，此后 AmsiScanBuffer 一被调用就直接 `ret 0` ：

![写入 xor eax,eax; ret 补丁](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7142e7844c61cdbd.png)

写入 xor eax,eax; ret 补丁

ETW 一侧同样的套路再来一遍： `GetModuleHandleA` （ntdll 栈字符串）之后，第二组栈字符串常量 `0x97a5a697` / `0xa6bcb7a4` / `0xa6bba085` 经 `xor byte ptr [rbp+rax+0x50], 0xd2` 循环解出 `EtwEventWrite` ：

![ETW 栈字符串与 XOR 0xD2 解码循环](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cd4e9a00d3a23893.png)

ETW 栈字符串与 XOR 0xD2 解码循环

顺带一个小细节：两处补丁打完以后，伪代码里还多出 `GetTickCount() ^ 0xC06F4B` 和 `GetCurrentProcessId()` 两个值，算完存起来就没再用过，补丁目标用的还是 `GetProcAddress` 的原始返回值。这两个值是干嘛的没查出来，先如实记着。

### 5\. 创建线程执行 shellcode

两处补丁打完， `CreateThread` 起线程跑解密后的 shellcode，主线程进 `GetMessageA` 消息循环，继续装 GUI 程序：

![CreateThread 执行 shellcode](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b2cac772e318fa9e.png)

CreateThread 执行 shellcode

到这里，alfvmpmqq.exe 的行为全部看清：提权、持久化、致盲、执行，但被 CreateThread 送进内存的那段 shellcode 还没经过任何分析，它才是这条链的终点。AES 解密这层我们在工具外用系统自带的 AES 实现静态解开（PowerShell 的 `System.Security.Cryptography.Aes` ，ECB 模式，密钥取密文头 16 字节），得到 6,800 字节的 **裸 shellcode**，没有 PE 头，只存在于内存中，落盘的永远是加密版本。

## 四、第三阶段：shellcode 分析

裸 shellcode 没有格式头，Reforge暂时还没支持，后面我们改用 Cutter在工具外静态还原。

### 1\. 代码自修改与滚动 XOR 解密

从 0x1EA 的入口开始单步解码，很快撞上两种机制叠加的"自解密壳"：

-   **代码自修改**：代码流里散布着 call 下一条 / pop 寄存器（拿自身地址），随后对附近的 dword 做 add/sub/xor/not/rol/ror 变换，中间混插垃圾指令，每执行完一处，附近几个字节的机器码就变了样；
    
-   **8 个滚动 XOR 循环**：形态统一，xor byte \[基址+rcx\], k + add k, \[基址+rcx\] + `loop` 。密钥逐字节滚动，每个循环覆盖一段区域、各有自己的基址/次数/初始密钥。
    

其中一个循环的反汇编长这样：

![滚动 XOR 解密循环：密钥随解密结果逐字节滚动](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a3e2c7dfd17512a5.png)

滚动 XOR 解密循环：密钥随解密结果逐字节滚动

8 个循环的参数全部从反汇编逐条核对提取。跟踪中有个反直觉的坑值得一提： `k += (c ^ k)` 的更新式让密钥具有 **自同步性**：初始密钥错几位，只污染区域开头 8 字节，后面的解密照样正确。这个特性曾掩盖了两处参数错误，靠两条独立路径（人工逐条 vs 脚本跟踪）比对中间产物 SHA256 才发现。 **教训：壳类样本的中间结果一定要双路径交叉验证。**

### 2\. 原生 TCP/UDP 下载器逻辑

壳脱完，按 0x1EA 入口反编译，代码结构一下子清晰了：

-   **API 解析靠哈希**： `h = h*0x101 + (signed char)c` ，比较取低 31 位。样本里一共埋了 46 个哈希常量：41 个函数名，5 个模块名（kernel32 走 PEB 比对，其余 4 个走目录枚举）。用 `rz-bin -Ej` 静态读系统 DLL 导出表去撞， **全部命中**：kernel32×19、ws2_32×15、user32×4、ntdll×2、shell32×1。一个都没有落空，说明这套哈希就是冲着这些 API 生成的。样本定位模块是两手：先走一遍 PEB→Ldr 模块链表，按模块名哈希比对出 kernel32；其余系统 DLL 再用 `GetSystemDirectoryA` + `FindFirstFileA` 枚举系统目录、按文件名哈希命中后 `LoadLibraryA` ；
    

PEB 走链找 kernel32 的伪代码在这：

![入口函数伪代码：读 gs:\[0x60\] 拿 PEB，走 Ldr 模块链表按哈希找 kernel32](https://mmbiz.qpic.cn/sz_mmbiz_png/En8HrQ4CaZc6pco3qkSDm00ZrgzpZ9vu5ucwoybpdLBojssVGpLlKYlhwsHBQbWzicF5cT0yY2I6NuniaszJleZdku2NO0dNu0tM4DFohzldU/640?wx_fmt=png&from=appmsg&watermark=1#imgIndex=26)

入口函数伪代码：读 gs:\[0x60\] 拿 PEB，走 Ldr 模块链表按哈希找 kernel32

解析出来的调用表是一长串，截一段：

![API 哈希解析调用表（部分）：每个常量解析出一个函数地址存入局部表](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ba8f5ec5c727c89d.png)

API 哈希解析调用表（部分）：每个常量解析出一个函数地址存入局部表

算哈希的函数本身不长，一屏看全：

![哈希函数伪代码：逐字节乘 0x101 累加、btr 清最高位，命中后从导出表换出函数地址](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/09a7e68c4e76c4f5.png)

哈希函数伪代码：逐字节乘 0x101 累加、btr 清最高位，命中后从导出表换出函数地址

-   **配置块** 在偏移 0x1762，由标记字节 `23 40 21 7E 25 26 2B 3D` 定位，10 字节滚动密钥解密出 142 字节配置：C2 地址 `134.122.155.105` 、端口 443、模式 0（TCP 优先）、目录名 `BA504C63000049FF` 、备用参数 `default` 等；
    

0x1762 附近的原始字节，右边 ASCII 列一眼就能看到成串的 `#@!~%&+=` ：

![0x1762 附近原始字节：23 40 21 7E 25 26 2B 3D（#@!~%&+=）作为字段标记反复出现](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bdb7636bbf63c5ce.png)

0x1762 附近原始字节：23 40 21 7E 25 26 2B 3D（#@!~%&+=）作为字段标记反复出现

-   **先查本地缓存**：拼出 `%APPDATA%\BA504C63000049FF\1` （用户级应用数据目录，不是 ProgramData），文件已存在且大于 10,240 字节就直接读入解密执行，不联网，已感染的断网机器它照样能跑；
    
-   **隐藏窗口**：配置开关打开时，从 `GetTopWindow` 起遍历本进程所有窗口，逐个 `ShowWindow(SW_HIDE)` ，连做 4 轮；
    
-   **TCP 工作流**：connect（注意 443 上跑的是裸 TCP，不是 TLS）-> 发送一个字节 `'z'` (0x7A) 握手 -> 接收 \[4字节长度\]\[10字节密钥\]\[数据\] -> 内存中解密执行，同时以加密形式落盘到 `%APPDATA%\BA504C63000049FF\1` （密钥就是配置里的 10 字节 `BA504C6300` ，下次启动直接读缓存）。 **典型的下载器（Downloader）收尾**：下一阶段载荷由 C2 现场下发，本地永远看不到完整payload；
    

发 `'z'` 握手的那段伪代码在这：

![TCP 函数伪代码：0x7A（'z'）写入缓冲后调 API 发出，返回值 ≤ 0 即断开](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5b4dc0d0966b6e1a.png)

TCP 函数伪代码：0x7A（'z'）写入缓冲后调 API 发出，返回值 ≤ 0 即断开

-   **UDP 备用通道**：先发 5 字节握手 `7C 00 00 00 00` （ `|` + 4 字节 0），随后按 409 字节数据报分块传输，每包 = `|` (1B) + 块序号(4B) + 载荷(400B) + 文件总长(4B)，尾部的总长既当收齐判定也当落盘长度；按序号重组，整体最多 15 轮、每轮握手最多重试 10 次；
    
-   **执行第四级**：解密后的代码被当函数直接调用，传入 7 个参数（ `default` 、文件密钥、C2 地址、 `==MAUyNDMx` 、端口、模式、标志），下载器自身不再返回。
    

## 五、ATT&CK 映射

| 战术  | 技术  | 编号  | 本案依据 |
| --- | --- | --- | --- |
| 防御规避 | 解码文件或信息 | T1140 | 资源 ror4、AES-ECB、滚动 XOR 三层解密 |
| 防御规避 | 内嵌载荷 | T1027.009 | 资源内嵌两个文件；.wpp 内嵌下载器 |
| 防御规避 | 混淆文件或信息 | T1027 | API 名 XOR 0x65、栈字符串、代码自修改 |
| 持久化 | Run 启动键 | T1547.001 | Run 键持久化（随机键名，写入 HKCU Run） |
| 提权  | 绕过 UAC | T1548.002 | 以 `runas` 重启自身 |
| 防御规避 | 破坏防御 | T1562.001 | AmsiScanBuffer 补丁 `31 C0 C3` ；EtwEventWrite 补丁 `C3` |
| 防御规避 | 隐藏工件：隐藏窗口 | T1564.003 | `ShowWindow(SW_HIDE)`<br><br>隐藏本进程窗口 |
| 防御规避 | 伪装合法名称或位置 | T1036.005 | 版本信息伪装 Synaptics；窗口类伪装 GUI 程序 |
| 执行  | Native API | T1106 | API 全部动态解析或哈希解析 |
| 防御规避 | 虚拟化/沙箱规避：系统检查 | T1497.001 | 堆完整性、屏幕分辨率、区域设置等环境探测 |
| 发现  | 查询注册表 | T1012 | 读取 `CurrentVersion\Explorer` 值 |
| 命令控制 | 非应用层协议 | T1095 | 443 端口上的裸 TCP/UDP 自定义协议 |
| 命令控制 | 入站工具传输 | T1105 | 从 C2 下载第四级载荷 |

## 六、IOC 清单

**涉及文件（各级样本信息）**

| 级   | 文件  | SHA256 |
| --- | --- | --- |
| 初始样本 | 释放器（306,416 B，MSVC x64） | `00ca641e845c14b492649221a77683ec5aa6c25364555f82e6b83e9f7de392cc` |
| 第二级 | `%PUBLIC%\NVIDIA\DisplayDriver\alfvmpmqq.exe`<br><br>（134,144 B） | `0e5679370e389cc7002cd09601a1f11d5f1d5b9bd9f4b19333414fb3749f2964` |
| 第二级·数据 | `%PUBLIC%\NVIDIA\DisplayDriver\fudptxel.wpp`<br><br>（6,816 B，16 字节密钥 + AES 密文） | `2a074ec51ad2875d3a1eae0c64f09e7993e34c534917349a553aea854adffd3f` |
| 第三级 | fudptxel.wpp AES 解密产物（6,800 B，仅内存） | `634765b4abec302eff20944c2c68812cd0179f59fd37539b830113191205f0d4` |
| 第三级·脱壳后 | 下载器脱壳产物（6,800 B，仅内存） | `56fee9b0f91a6af0c49dbbf0ab0bf1fa7a045f438be839c65dac5f067d2c79c5` |

**网络 IOC**

-   C2： `134.122.155.105:443` （TCP 握手首字节 `0x7A` ；UDP 握手 5 字节 `7C 00 00 00 00` ，数据包恒 409 字节）
    

**主机 IOC**

-   释放目录： `%PUBLIC%\NVIDIA\DisplayDriver\` （内含 `alfvmpmqq.exe` 、 `fudptxel.wpp` ）
    
-   下载落盘： `%APPDATA%\BA504C63000049FF\1`
    
-   持久化：HKCU Run 键（随机字母键名，LCG 1103515245；建议按"指向 Public 目录"组合匹配）
    

**静态特征**

-   资源密钥头： `8D B2 61 F9` （资源数据块前 4 字节，即解密密钥本身）
    
-   API 名解密密钥： `65 65 65 65 65 65 65 65 65 65 65 65 65 65 65 65` （"eeeeeeeeeeeeeeee"，@0xF530）；API 密文名集中区：.rdata 0xF410–0xF4F4
    
-   kernel32.dll 栈字符串常量： `C7 C9 DE C2 C9 C0 9F 9E 82 C8 C0 C0` （XOR 0xAC 即明文）
    
-   配置块标记： `23 40 21 7E 25 26 2B 3D` （@0x1762）
    
-   诱饵窗口类： `CtrlNotifySink` ；落盘子目录名： `NVIDIA\DisplayDriver` （容器尾部，释放时拼接消费）
    
-   内存补丁：XOR 0x11 -> `AmsiScanBuffer` （ `31 C0 C3` ）；XOR 0xD2 -> `EtwEventWrite` （ `C3` ）
    
-   AES 密钥（.wpp 文件头 16 字节）： `A2 57 AE 08 4D 87 7F D2 D3 2A 7F 41 43 23 29 CB`
    
-   第四级文件密钥： `BA504C6300` （配置 +0x1A 处前 10 字节）
    
-   未明参数： `==MAUyNDMx` （非合法 base64，含义未定）
    
-   API 哈希算法： `h = h*0x101 + c` （signed char），比较取低 31 位
    

## 七、检测建议与 YARA

给防守方四条可落地的建议：

1.  **文件侧**：对 `%PUBLIC%\NVIDIA\DisplayDriver\` 下新建的 EXE、以及 `%APPDATA%` 下新建的 16 位 HEX 目录（形如 `BA504C63000049FF` ）里的任何文件告警；
    
2.  **行为侧**：监控 `VirtualProtect` 作用于 `amsi.dll` / `ntdll.dll` 导出函数体的调用序列；Run 键键名随机不可作 IOC，但" **Run 键指向 Public 目录** "的组合可以；
    
3.  **流量侧**：对 `134.122.155.105` 做黑名单匹配；对 TCP 会话首字节为 `0x7A` 的 443 端口流量做特征检测（443 上不是 TLS，别被端口骗了）；
    
4.  **内存侧**：扫描 RWX 私有内存中的配置标记 `23 40 21 7E 25 26 2B 3D` ；检查 `amsi.dll!AmsiScanBuffer` 函数头是否已变成 `31 C0 C3` 。
    

YARA 规则骨架（发布前请在自家环境验证误报率）：

```yara
ounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(lineounter(line
rule MultiStage_Dropper_ror4_AESLoader
{
    strings:
        $res_key    = { 8D B2 61 F9 }
        $decoy_wnd  = "CtrlNotifySink" wide ascii
        $fake_copy  = "Synaptics" wide ascii
        $ecb        = "ChainingModeECB" wide ascii
        $amsi_xor11 = { 80 74 05 50 11 48 FF C0 }  // xor [rbp+rax+0x50],0x11; inc rax
    condition:
        uint16(0) == 0x5A4D and 3 of them
}
```

说明一句：这条骨架稳定命中的是第二级加载器： `Synaptics` 、 `ChainingModeECB` 、AMSI 补丁字节三个特征都在同一个文件里；第一级释放器只带其中两条（资源密钥头和诱饵窗口类），想连它一起覆盖，把条件放宽成 `2 of them` 即可，误报率要另测。

**应急处置** （已中招主机）：

1.  封禁 `134.122.155.105` 出站通信；
    
2.  删除 HKCU Run 键里的随机名值（HKLM 同路径顺手也查一遍，稳妥起见）；
    
3.  删除 `%PUBLIC%\NVIDIA\DisplayDriver\` 和 `%APPDATA%\BA504C63000049FF\` 整个目录；
    
4.  把目录下的文件 `1` 取回留证：用密钥 `BA504C6300` 按 `data[i] ^= (key[idx] % key[0]) + key[1]` 离线解密（密钥索引 idx：第 1 字节用 `key[0]` ，第 i 字节用 `key[(i-1) % 10]` 循环取），就能看到第四级真实载荷，这一步才能确认攻击者最终植入的木马。
    

## 结语

回头看整条攻击链：

-   初始样本的 `.rsrc` 段里， `alfvmpmqq.exe` 和 `fudptxel.wpp` 从编译那天起就打包躺在那块加密资源里
    
-   释放器解密、切分、落盘、启动
    
-   加载器读取旁边的 `.wpp` 文件，AES 解出 shellcode，致盲 AMSI/ETW 后送进内存执行
    
-   最后 shellcode 脱掉自己的壳，联系 C2 下载第四级载荷。 **整个释放、加载过程没有一次网络下载参与，C2 只在最后一步才出现**，所以前三步在断网环境里也能跑完，只有最后的下载那一步离不开 C2。
    

攻击链每一层都在换手法：一层双 XOR + ror4，二层 AES-ECB + AMSI/ETW 致盲 + 随机名持久化，三层代码自修改 + 滚动 XOR + API 哈希。但每一级也都留下了痕迹： `eeeeeeeeeeeeeeee` 密钥、 `ChainingModeECB` 明文、 `0x7A` 握手字节、 `BA504C63000049FF` 目录名。

下载器未能归属已知家族，看起来可能性比较大的是银狐，第四级载荷由 C2 现场下发、样本未自带，最终木马的功能仍然未知

逆向 · 目录
