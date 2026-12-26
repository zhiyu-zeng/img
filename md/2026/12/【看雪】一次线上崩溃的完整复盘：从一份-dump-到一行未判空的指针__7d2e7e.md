---
title: 【看雪】一次线上崩溃的完整复盘：从一份 dump 到一行未判空的指针
source: https://bbs.kanxue.com/thread-294021.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-26T13:51:46+08:00
trace_id: 7edb63c6-5b85-4710-b635-44d6226f4104
content_hash: 7ff99c316e1e1468ac47a4170726b55936d119b47460d84460ff058dc83cd298
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 44275244-d011-815c-b997-d04e3a0ad390
ioc: null
---

## 引子

那天凌晨两点，值班群弹出客户现场告警：一个教育行业客户端在「导出学生记录」这个动作上偶发崩溃。现场工程师在客户机器上怎么点都不复现，只带回两个东西：一句「程序已停止工作」，和一份任务管理器抓下来的 minidump。

打开 dump 之前，我先在本地开发机挂着调试器跑了一遍同样的功能，把「异常是怎么走到调试器手里的」看清楚。后来证明这半小时没白费——它让我对 dump 里的每个字段都有了画面感。

* * *

## 一、异常是怎么走到调试器手里的

程序跑起来，功能一点，崩了。但「崩了」不准确——准确说法是：CPU 执行到坏指令触发访问违例，然后 **异常在每一次抛出时，先被送到调试器，而不是先给程序自己**。完整链路（图 1）是：

> 坏指令 → `KiDispatchException` （内核异常统一入口）→ 它先查目标进程的 `EPROCESS->DebugPort` 是否为空 → 不空，说明「有调试器订阅了它」→ 走转发链 `DbgkForwardException → DbgkpSendApiMessage → DbgkpQueueMessage` ，把异常塞进调试对象的消息队列 → **同时挂起目标进程所有线程** （出错线程进入等待、挂起计数加一）→ 调试器侧 `WaitForDebugEvent` 取到事件，屏幕打出 `Access violation - code c0000005 (first chance)` 。

两个词值得记住。第一，first chance（首次机会）：调试器是异常分发链的第一站，比程序自己的 SEH 更靠前；调试器看完现场，用 `ContinueDebugEvent` 交还控制权并表态—— `DBG_CONTINUE` 是「我处理了」， `DBG_EXCEPTION_NOT_HANDLED` 是「我不处理，交回程序自己的异常链」；程序也没接住，才轮到二次机会（second chance），再没人管进程才终止。第二，异常只是九类调试事件之一——异常、线程/进程的创建与退出、DLL 加载/卸载、调试字符串、系统错误，调试器本质是「内核的事件订阅者」。还有一处细节值得单独说：为什么通知事件的同时要把线程全挂起来？因为调试器要检查的是一个静止的现场——寄存器、内存、调用栈，线程只要还在跑，这些值每一微秒都在变，读出来的东西没有意义。挂起再经 ContinueDebugEvent 解冻，这个「取信—回执」的循环就是调试器的灵魂。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/384477e1017266b9.webp)

本地复现时，崩的正是 `mov dword ptr [rax],2Ah` ，而 rax 是 0。但现场复现不了，真正的证据链必须从 dump 里建。我关掉调试器，打开客户带回的 dump。

* * *

## 二、dump 里的四块拼图与三问定位

打开 dump 第一件事是 `!analyze -v` 。它给的不是答案，是「结论骨架」——四块拼图（图 2）：

```python
FAULTING_IP:  crash!Crash+1a [crash.cpp @ 6]
              mov dword ptr [rax],2Ah
EXCEPTION_RECORD:  ExceptionCode c0000005
                   ExceptionInformation[0]=1   ← 写
                   ExceptionInformation[1]=0   ← 地址 0
Attempt to write to address 0000000000000000
STACK_TEXT:  00 crash!Crash+0x1a [crash.cpp @ 6]
             01 crash!main+0x32  [crash.cpp @ 12]
FAILURE_BUCKET_ID: NULL_POINTER_WRITE_c0000005_crash.exe!Crash
```

四段各验证一件事：FAULTING_IP 回答「崩在哪条指令」；EXCEPTION_RECORD 回答「怎么崩的」—— `ExceptionInformation[0]=1` 是写、 `[1]=0` 是目标地址为 0；STACK_TEXT 回答「谁调过来的」；分类桶只是事故指纹。我的习惯是逐段验证自洽：桶说 NULL_POINTER_WRITE，异常记录说「写、地址 0」，故障指令确实是写指令——互相印证，结论先信一半。这里要专门强调读写位：同一个 0xC0000005，读空指针和写空指针是两种病——读空多半是「结构体指针为空的成员访问」，写空多半是「没判空直接落数据」，排查方向完全不同，所以这一位绝不能只看异常码本身。

再用「三问」钉死：

-   崩在哪： `u .` 确认就是 `mov dword ptr [rax],2Ah` ；
-   哪个指针为空：`.frame 0` 切回崩溃帧， `dv` 列出 `p = 0x0000000000000000` ——判据干脆：寄存器为 0 且指令是 `[寄存器]` 形态；
-   谁传进来的：`.frame 1` 切到调用者 `crash!main+0x32` ， `dv` 一看，main 自己的局部变量 p 也是 NULL。

根因闭环：main 读配置失败没判空，把空指针传给 Crash，Crash 解引用写 0x2A。修复一行： `if (p == NULL) return;`。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bf8c11ae6891c51d.webp)

按说可以收工了。但这份 dump 刚打开时，`!analyze -v` 里的源码行号其实是 **错的**——这件事逼我把符号系统从头捋了一遍。

* * *

## 三、符号：行号飘了之后，才知道匹配有多严

刚打开 dump 时， `dv` 报错说需要私有符号，STACK_TEXT 的行号也对不上。原因不复杂：调试能力被符号分成三级——

-   只有导出符号：栈上全是裸地址， `dv` 罢工，等于读机器码；
-   公有 PDB：能看到 `crash!Crash+0x1a` 这种「函数 + 偏移」，看不到行号和变量；
-   私有 PDB + 源码：匹配成功、源码路径可达，才显示 `crash!Crash+0x1a [crash.cpp @ 6]` ， `dv` 才吐出 `p = 0x00000000` 。

当时机器上放着一个「看着像」的 crash.pdb，是上一个版本的产物。反直觉的事实是： **调试器不是按文件名找 PDB 的**。PE 调试目录里写着一张「借书条」，格式叫 RSDS，内容是 GUID、Age、文件名三样：

```python
Format: RSDS, {36515FB5-6E3B-4C2A-9D7E-…}, 2, crash.pdb
```

文件名只是书名，GUID+Age 才是版次编号——符号服务器按「文件名 / GUID+Age / pdb」三层目录寻址，三要素全对上，这份 PDB 的行号和偏移才可信；放错版本比没符号更糟：函数名大致还对，行号全飘，你会信它。为什么要两个编号而不是一个？GUID 标识「这一次构建」，Age 记录「这个 PDB 被原地增量更新过几次」——同一次构建里每做一次增量更新，GUID 不变、Age 加一，两者合起来才精确锁定到某一次编译，缺一个都会出现「看起来匹配、实则错位」的假象。

排查永远是三步：`!sym noisy` 打开逐路径日志（快递物流追踪）→ `.reload -f crash.exe` 强制重载 → `!chksym crash` 校验是否同一次编译。日志一开，file not found 卡在哪条路径、是路径写错还是版本不符，一目了然。符号路径我习惯写 `srv*C:\symbols*https://msdl.microsoft.com/download/symbols` —— `srv*缓存*服务器` 的语义就是「先查缓存、没有再下载、下载完落地」。换上 GUID+Age 匹配的私有 PDB 后，行号归位，第一现场才真正坐实。

* * *

## 四、第二次事故：ebp 被 AAAA 盖掉之后

修复上线太平了两周，第二个事故来了——另一个模块，客户又只带回一份 dump。这次 `k` 让我头皮一紧：

```python
00 crash_stack!ProcA+0x1f
WARNING: Frame IP not in any known module. Following frames may be wrong.
01 41414141
```

只有一层，后面全是垃圾——自动回溯断链了。要说清「断」在哪，得先说栈回溯的原理：调用栈不是调试器记的日志，而是它在 **停下的这一刻** 顺着栈里「 `[ebp]` 指向上一个 ebp、 `[ebp+4]` 是返回地址」这对相邻格子爬出来的链表——ebp 只是路标，返回地址才是目的。

这次路标被砸了：ProcA 里没查长度的 `strcpy` 越界写，把保存的「main 的 ebp 副本」从 `0x0012ffc0` 盖成 `0x41414141` （四个 'A'）。自动回溯读 `[ebp]` 得到它，再读 `0x41414141+4` ——无效，链断。 **但返回地址本身还在栈上**，只是路标没了。这也是为什么自动回溯默认走 ebp 链：正常编译的函数都遵守「帧指针不动、返回地址就在它上面四字节」的约定，顺着链爬又快又准；只有链被破坏时才退化成扫栈——扫描是兜底，不是首选。

手动重建三步。第一步，扫栈找「落在代码段里的值」：

```python
0:000> dps 0x0012ff74 L20
0x0012ff88  00401105 crash_stack!main+0x15
0x0012ffc4  77e79b1f kernel32!BaseThreadInitThunk+0x10
```

`dps` 把每个值都试着匹配成符号，代码段地址一眼能从垃圾里认出来，再用 `ln` 反查确认落在哪个函数体内。第二步，反算帧指针：返回地址与 ebp 的固定关系是「返回地址 − 4 = ebp」，main 的 ebp = `0x0012ffc4 − 4 = 0x0012ffc0` 。第三步，手工喂参逼调试器按我给的状态重新爬：

```python
0:000> k = 0x0012ffc0 0x0012ff80 0x00401105
00 crash_stack!ProcA+0x1f
01 crash_stack!main+0x15
0a kernel32!BaseThreadInitThunk+0x10
```

整条链回来了。想当场抓「谁写坏那一格」，对坏格下硬件写断点 `ba w4 0x0012ff84` 重跑，断点停在 strcpy 的写循环里。这次根因是超长字符串没查长度——和第一次的「未判空」是同一类病：对输入的不信任不够。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d59127e7a64fcee3.webp)

* * *

## 五、IDA 里的收尾：把结构体还原出来，把修复写对

修第二次事故时，我要确认崩溃路径上那个配置结构体在什么条件下产出空指针。这次动的是 IDA。反汇编里看到：

```
mov  eax, [ebx+0]
mov  ecx, [ebx+4]
movzx dx, word [ebx+0Ch]
mov  esi, [ebx+10h]
```

判据一条： **同一个基址出现多个不同的常量偏移，是结构体**； `[base+index*scale]` 才是数组。再细看： `[ebx+4]` 被传给 strlen，推断 `char*` ； `[ebx+0Ch]` 用 16 位访问，推断 `short` ；+0Ch 跳到 +10h 中间空两字节，是对齐填充。据此建出：

```python
Student:  id int / name char* / score int / grade short / (填充2字节) / next Student*
偏移:     +0        +4            +8          +0Ch          +0Eh           +10h
```

`Alt+Q` 一整套上去， `[ebx+10h]` 变成 `[ebx+Student.next]` ，整段可读。别急着套： `array[20]` 编译后也是 `[base+80]` ，常量索引会伪装成字段，要结合上下文分辨。

这一路还有几个工具排着用上：先套 FLIRT 签名批量认名静态链接的库—— `vc32rtf Applied 501` 意思是「认出 501 个库函数，就是 501 个不用你逆的」；它的原理是拿库函数的开头字节做模式匹配，所以它只重命名还叫 dummy name 的函数， **先套签名、后手工命名**，顺序反了白套。交叉引用回答「谁用了谁」：站在变量上按 `X` ，一处写、十三处读是全局配置，全是取地址则进了某张表；后缀 `j/p/o/r/w` 对应跳转、调用、取地址、读、写。常量推断把裸数字翻译成人话： `41h` 显示成 `'A'` 、散落的魔数建枚举后 `cmp eax, 2` 变成 `cmp eax, CONNECTED` 。最后动态对照：静态里 `call eax` 查不到目标，因为间接调用的目标是运行时才知道的，交叉引用根本没有依据去建立这条边；下断点命中时 eax 指向 `kernel32!HeapAlloc` ，落定。IDA 答「可能」，调试器答「实际」；对不上时，改静态、信动态。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b32a8f0ae206cbad.webp)

* * *

## 六、方法论沉淀

两次事故、三种现场（一次 live、两份 dump），最后沉淀成五句话：

1.  异常是订阅事件，不是广播——调试器在 DebugPort 上订阅，内核每次异常先通知它；读懂首次/二次机会，就读懂了谁在替谁兜底。
2.  异常码和桶是分类标签，不是诊断结论——四块拼图逐段验证自洽，再用三问落成可引用的因果链。
3.  符号的匹配严到版次编号一级——GUID+Age+文件名全对上，行号和变量才可信；排查永远是 noisy → reload → chksym。
4.  栈回溯爬的是返回地址，不是 ebp——路标断了路还在；dps 扫栈、返回地址减四、k = 喂参，三招把链捞回来。
5.  静态给结构，动态给事实——结构体推断、签名、交叉引用都是「猜」，断点下的真实值才能把猜变成证据。

回头看，两次根因分别是「没判空」和「没查长度」——都是对输入的不信任不够。工具能让我从一份 dump 走到那一行代码，但把「不信任输入」刻进肌肉记忆，才是这次复盘真正想留下的东西。
