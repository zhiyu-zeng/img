---
title: 【看雪】《游戏逆向入门实战（三）：PvZ 植物对象池、血量修改与攻击伤害分析》
source: https://bbs.kanxue.com/thread-293983.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-22T17:23:54+08:00
trace_id: 0a9d14bf-a77b-456a-86d2-0e6dfd74086e
content_hash: 57e7be593d234298311af55d76250e80fdbde90f6d328dc93ab92f97bb7a2d92
status: synced
tags:
  - 看雪
series: 【看雪】《游戏逆向入门实战
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 21
  succeeded: 21
  failed_urls: []
notion_page_id: 43e75244-d011-8196-905d-d34a3f03dfb4
ioc: null
---

> 本文仅供游戏安全技术学习与交流，请勿用于商业用途或破坏游戏平衡。文中涉及的代码仅用于本地单机游戏《植物大战僵尸 v1.2.0.1073》的逆向练习。

一. 使用工具：

1\. Cheat Engine(CE)

2\. Visual Studio 2019

3\. IDA

二. 目标：

1\. 使用C++实现一个修改植物攻击力以及血量的控制台程序

**三. 思路：**

1\. 已知了植物index的获取位置，猜测在种植植物时会通过植物id来初始化植物对象

2\. 在index位置下内存访问断点，断点成功后查看附近代码，找到真正创建植物对象时调用的函数

3\. 分析植物对象结构信息

**四. 实操与踩坑:**

在上一篇获取了一个0x3c大小的植物卡槽结构，是在调用sub_49BB30函数时传入的参数。所以这次我们依旧断在这里，获取到植物id ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53ea012af080b513.webp)

我这是里选择了土豆地雷作为选择的植物。在index位置0x36701A0C+0x20位置下内存访问断点，然后直接进入游戏并种植土豆地雷，

但是当前植物的index并没有被访问。那这有两种可能，一种是创建植物对象没有使用index，而是用了其他方式来计算index的值去创建植物对象，还有一种可能是被拷贝走了一份数据

然后在被拷贝的数据中访问了这个index，个人猜测是第二种。

那就重新回过头去看sub_49BB30函数

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fe1ddf8ff1b4d684.webp)

这里只改当前卡槽元素自身，没有把数据塞进别的数组。继续往上看调用者 `sub_49C270`

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d1cfe8b688ce618c.webp)

在上级函数中发现这个函数其实就是一个通过判断点击坐标去做不同的事。如果选择植物

else if ( v26 == 3 ) // 添加植物

{

return sub_49BB30(this, this + 15 \* v25 + 0x2F);// 最后走到这

会走到这里。但是该函数并没有将植物卡牌信息塞进某个board的数组中，所以我们去看看移出植物的函数

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/057c6dfeeaa3c3e8.webp)

可见也没有移出卡牌的操作。。。那既然这里没有处理添加或者移出数组的操作，并且我们刚刚发现了选择植物时的鼠标点击操作，那我们尝试选择好植物后，直接点击

开始游戏，在这里看有没有复制植物卡牌信息到board内的操作。

但是实际操作下来发现，也没有将植物卡牌信息复制到board内的操作(也有可能是我漏掉了)

那换一种思路。我们既然可以通过阳光的增加或者减少来寻找阳光数量指针的动态地址，那我们是不是也可以在种植植物的时候下内存访问断点来看附近有没有初始化

植物对象的操作呢？

再次实操：

在上一篇我们就找到了调用阳光处理的函数了，是在sub_427680中，所以这次我们直接在IDA中交叉引用查看是谁在扣减阳光时调用了这个函数：

最后确认函数为sub_41BC10

关键点截图：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/08708abdb2858edf.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b0659dd7467e6a76.webp) ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9b26cd3ac4b613b1.webp)

确认函数后直接通过动态调试来判断入参内容。以及函数调用约定

函数分析：

1\. 函数调用约定为fastcall，fastcall在32位下传参前两个参数是通过ecx以及edx寄存器进行传参的。其他参数从右到左依次入栈

2\. 确认参数内容 // a1 = 1 植物id

// a2 = 0x1df 未知

// a3 = board指针

// a4 = 怀疑为坐标

// a5 = 怀疑为坐标

3\. 可疑函数分析：

3.1、 sub_418970(board) 该函数通过board+0x150来获取了植物id。

3.2、 sub_427EE0(board, a4)，该函数通过坐标获取了x轴的位置

3.3、 sub_427F30(v9, board, a4, a5) 该函数通过坐标获取了y轴的位置

3.4、 sub_419D00(y, board, x, v9) 该函数使用了x, y轴以及植物id和board对象，猜测可能是创建植物对象函数。但是进入函数观察后发现该函数的返回值并不是一个指针，所以放弃分析

3.4、 sub_429730(v15\[10\], v15\[11\], board) 通过植物索引来获取对应植物的阳光消耗 通过之前分析到的dword_74AA10数组去寻找

3.5、 sub_427680(v17, v16, board) 阳光扣减函数

3.6、 sub_418D70(\_y, board, x, v21\[10\], v21\[11\]) 植物对象创建函数

4\. 关键行为分析：

4.1、函数入口处判断了植物id的合法性。

4,2、在获取了x轴以及y轴坐标后，判断了是否在植物棋盘的范围内if ( x > 8 || y > 5 )

4.3、根据鼠标点击行为处理不同动作 v21 = \*(board + 336); v22 = v21\[12\]; switch ( v22 )

5\. 函数分析结果：

5.1、board+0x150指针指向内容为鼠标点击后的一些信息

5.2、棋盘最终种植的位置是根据棋盘位置的格子来确认的，例如在第二排第三列种植植物他对应的x = 1 y = 2，以0为起始位置

5.3、种植植物时会通过dword_74AA10数组去寻找消耗阳光的地址

5.4、确认最终创建植物对象函数为sub_418D70

再次查看sub_418D70函数:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e9d7b9232e930c30.webp)

函数分析：

1\. 函数调用约定为\__userpurge, 自定义寄存器传参

2\. 确认参数内容 a1: y轴坐标

a2: board

a3: x轴坐标

a4: plantId

a5: 未确认值

3\. 可疑函数分析：

3.1、sub_4299E0((board + 0xC4)) 该函数通过单向空闲链表算法分配了植物对象的空间

3.2、sub_46BE80(y, \_plant, \_x, \__plantId, v17) 该函数初始化了植物对象的成员值

4\. 函数分析结果：

4.1、植物对象分配地址规则为：\[board + 0xC4\] + 0x14C \* 槽位

4.2、植物对象分配算法为单向空闲链表算法，并且在植物对象末尾4字节添加了句柄防悬空设计。设计规则为：空闲槽位的索引 | 世代号 << 16

4.3、plant\[0\]为全局锚点指针，plant\[1\]为board指针

内存分配算法分析：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/850e4495d9b772d8.webp)

**植物对象信息初始化函数详细分析：**

**![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44ec4d41de2bd2c7.webp)**

**![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/843984b3939e501b.webp)**

**![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/76f6b90c9825745a.webp)**

**![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d7e065914c684139.webp)**

植物对象信息初始化分析：

1\. 函数调用约定为\__userpurge，自定义寄存器传参

2\. 确认参数内容: a1 = y轴坐标

a2 = plant对象

a3 = x轴坐标

a4 = plantId

a5 = 未知值

3\. 关键函数分析：

3.1、sub_5EECC0(7) MT19937 32 位随机数生成 & 0x7

3.2、sub_461000(\*plant, dword_74AA08\[9 \* plantId\], 0.0, 0.0, v6\[8\] + 2) 某动画对象初始化

4\. 关键行为分析：

4.1、对象成员对象初始化过程

4.2、\*(&unk_74AA1C + 9 \* plantId) 根据全局植物信息获取行为冷却时间，例如生产阳光/攻击动作间隔

4.3、\*(&unk_74AA18 + 9 \* plantId) 根据全局信息获取植物配置信息

4.4、switch ( plantId ) 根据不同植物id初始化不同动画以及植物特性信息

5\. 函数分析结果：

5.1、植物对象结构数据

plant = 全局锚点

plant + 0x04 = board

plant + 0x1c = y轴坐标

plant + 0x24 = plantId

plant + 0x28 = x轴坐标

plant + 0x40 = 植物血量

plant + 0x54 = 特殊计时(比如土豆地雷)

plant + 0x58 = 植物行为冷却时间

plant + 0x5c = 行为周期上限

以及一些动画什么的巴拉巴拉的一堆初始化

得出以上信息后，直接在CE中监控sub_418D70函数调用获取plant对象指针，通过监控plant+0x58位置的值来查看发射豌豆的过程

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/595690d8f3d59eb1.webp)

通过观察发现。每次发射豌豆时执行 mov \[esi+0x58\], ecx位置代码，并且在发射之前每次会判断两次间隔时间，0x32以及0x19，现在直接去IDA中找到对应反编译代码：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2c0acb2038e51502.webp)

可以看出该函数显示自减了行为cd，然后根据不同植物id去执行不同的行为，而如果豌豆射手在攻击时就会进入到default内去调用，

查看sub_46D240函数

```cpp
char __userpurge sub_46D240@<al>(_DWORD *plant@<esi>, int y, int a3)
{
 
  v19 = sub_475AA0(a3, plant, y);               // 无僵尸目标
  if ( !v19 )
    return 0;
     
                                                               // 有僵尸目标
v11 = a1[38] 对应头部动画对象;if (v11 && sub_482780(v11, "anim_shooting")){
    sub_4827D0(v11, 20);
    *(v11 + 8) = 35.0;
    *(v11 + 16) = 3;
    sub_482740(v11, "anim_shooting");
 
    plant[36] = 35; // Plant + 0x90
    return 1;}
```

函数分析：

1\. 函数调用约定为\__userpurge，自定义寄存器传参

2\. 函数参数内容 a1 = plant

a2 = y

a3 = 0

3\. 可疑函数分析：

3.1、sub_475AA0(a3, plant, y)，判断y轴是否有僵尸出现

3.2、sub_46E160() 这个函数应该是加载射击动画

3.3、sub_4752E0(plant, v19, y, \*&a3) 根据函数调用链来看，这个函数很像是真正的生成发射子弹逻辑，因为其他判断位置都是对比植物id然后去加载，而他是直接加载动画去调用

直接进入sub_4752E0函数内部看一看:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4bd83b88a051be9e.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53ae6a8969fe7f2c.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3aa4943df0e9a44c.webp)

函数分析： 根据已知植物id去检查switch (plantId)中是否有符合豌豆射手0的内容，

观察发现

v14 = v5\[2\] + plant + 24; // 初始化值？

v15 = v5\[3\] + a3a\[0\] - 33;

在这里初始化了两个值v14,以及v15，那往下看看有没有什么地方用到了他们俩

sub_419370(v5\[1\], v14, v15, v5\[8\] - 1, y, v38); 这里还传入了v38这个值，往上翻一翻，

case 0: // 豌豆射手

case 7: // 双发豌豆

case 18: // 三线射手

case 28: // 双向豌豆

case 40: // 机枪豌豆

case 52:

v38 = 0;

那这里可能是子弹类型？

往下翻了一下发现这个函数调用用到了这两个函数，进入到函数内部看看，发现果然有初始化的过程，喜出望外.jpg

```cpp
int *__userpurge sub_419370@<eax>(int eax0@<eax>, int a1, int a2, int a3, int a4, int a6)
{
  int *v6; // esi
 
  v6 = sub_429AC0((eax0 + 224));
  sub_47BB30(a4, v6, a1, a2, a3, a6);
  return v6;
}
```

函数分析：

1\. 函数调用约定为\__userpurge，自定义参数

2\. 函数参数分析: a1 = board

a2 = v14

a3 = v15

a4 = plant\[8\] - 1

a5 = y

a6 = 子弹类型？

3\. 关键函数分析：

3.1、sub_429AC0((eax0 + 224)) ；

也是链表去分配对象内存，board+0xE0+0x90 + 0x94 \* 槽位，末尾依旧有句柄。

3.2、sub_47BB30函数初始化了一些值。

4\. 函数分析结果：

该函数并没有初始化子弹的攻击力，但是如果a6参数是子弹类型，被写入在了子弹对象的0x5c偏移位置

直接动态监控子弹对象的0x5c偏移位置，看看哪里访问了这块内存

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/384daf6cec86b4bb.webp)

经过观察发现有好几个地方访问了这个地址。直接查去看看附近的汇编代码

```cpp
  (sub_47D140)(a1);
  v4 = *(a2 + 0x17);
  if ( v4 == 6 && a1 && ((v5 = a1[9], v5 == 22) || v5 == 12 || (v6 = a1[54], v6 == 1) || v6 == 3)
    || v4 != 3 && v4 != 5 && v4 != 6 )
  {
    if ( a1 )
    {
      v7 = sub_47C620();
      sub_54D560(v7, a1, dword_74A918[3 * v4]);
    }
  }
```

发现在这里调用到了sub_54D560函数，而 dword_74A918位置就很可疑，很像是取攻击力的值。

直接去查看内存带入v4的值为0，直接去看0x74A918地址的值

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dbc7a4ae2ee6415b.webp)

发现值为0x14，很符合豌豆的攻击力为20，直接修改他看看情况

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7931e7a03ee7759e.webp)

发现僵尸被一击必杀！

**五. 代码编写:**

```cpp
// 修改血量
void PlantHpFeature(const ProcessMemory& mem, DWORD value) {
 
    uint32_t boardAddr = 0;
    uint32_t kBoardChain[2] = { 0x355F28, 0x868 };
 
    if (!mem.ReadPtrChain(kBoardChain, boardAddr, 2)) {
        return;
    }
 
    uint32_t plantObjPooladdr = 0xc4 + boardAddr;
 
    uint32_t maxSlot = 0;
 
    if (!mem.Read(plantObjPooladdr + 0x4, maxSlot)) {
        return;
    }
 
    uint32_t plantArray = 0;
 
    if (!mem.Read(plantObjPooladdr, plantArray)) {
        return;
    }
 
    for (int i = 0; i < maxSlot; ++i) {
 
        uint32_t plantObjAddr = plantArray + 0x14c * i;
 
        uint32_t handle = 0;
        if (!mem.Read(plantObjAddr +0x148, handle)) {
            continue;
        }
 
        if ((handle & 0xffff) == i && handle) {
            mem.Write(plantObjAddr + 0x40, value);
        }
 
    }
}
 
// 修改攻击力
void PlantDamageFeature(const ProcessMemory& mem, DWORD value, int type) {
    /*
        type = 0 普通豌豆子弹
        type = 1 冰豌豆子弹
        type = 4 胆小菇，小喷菇，海蘑菇子弹
        type = 8 尖刺子弹
        type = 2 卷心菜子弹
        type = 10 玉米粒子弹,不包含黄油子弹
        type = 3 西瓜子弹
        type = 5 冰西瓜子弹
        type = 11 玉米加农炮子弹
    */
    uint32_t plantDamageTable = mem.baseAddr + 0x34A918;
 
    int test = 0;
    mem.Read(plantDamageTable + type * 0xc, test);
 
    printf("%d\n", test);
    mem.Write(plantDamageTable + type * 0xc, value);
 
}
```

**六. 总结：**

三篇文章写下来感触还是挺深的。

第一篇还停留在用 Cheat Engine 动态搜数值、找阳光地址；到后面开始结合 IDA 和动态调试做动静分析，一步步拆出全局锚点、植物定义表、卡槽结构、Plant 对象池，甚至子弹对象和伤害表。整个过程下来，最直观的感受就是：游戏运行时内存完全暴露在用户机器上，客户端数据本身是非常脆弱的。只要攻击者熟悉指针链、对象结构，阳光、金币、冷却、血量、攻击力这些都能被改写。哪怕加了一些反调试或简单校验，也大多只是提高门槛，并不能真正阻止本地篡改。

既然通过这三篇理解了一些攻击思路，下一步就准备反过来尝试做一个 MiniAntiCheat 反作弊项目：从调试器检测、进程与 DLL 注入检测、代码段/IAT 完整性校验，到异常线程/窗口监控、内存修改检测，再往后尝试内核级进程保护和行为监控。攻防两条线结合着走，才算真正摸到游戏安全的门道。

*完整代码在：https://gitee.com/liu-scar/PvZ*
