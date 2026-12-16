---
title: 【看雪】《游戏逆向入门实战（二）：PvZ 金币、植物卡槽内存与指针逆向全解析》
source: https://bbs.kanxue.com/thread-293906.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-16T14:52:02+08:00
trace_id: 652f3d90-d131-47f7-b023-57bdc9f0d51d
content_hash: 4487941cf60992f13592c149da6b27d922adfa262e9d01bd13f5ab7c94d3621f
status: synced
tags:
  - 看雪
series: 【看雪】《游戏逆向入门实战
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 20
  succeeded: 20
  failed_urls: []
notion_page_id: 43875244-d011-81f3-8b35-db9688c7f774
ioc: null
---

> 本文仅供游戏安全技术学习与交流，请勿用于商业用途或破坏游戏平衡。文中涉及的代码仅用于本地单机游戏《植物大战僵尸 v1.2.0.1073》的逆向练习。

一. 使用工具：

1\. Cheat Engine(CE)

2\. Visual Studio 2019

3\. IDA

**二. 目标：**

1\. 使用C++实现一个修改金币控制台程序

2.使用C++实现一个修改植物冷却以及植物消耗控制台程序

**三. 思路：**

1\. 金币基地址寻找思路：

1.1: 进入游戏后打开商店，直接在CE中搜索金币数量

1.2: 消耗金币后再次搜索金币数量，反复次步骤，直到搜索到金币数量的动态地址

1.3: 搜索成功后修改金币数量，确认地址正确

1.4: 在CE中查找此地址的访问内容，通过offset逐级向上寻找，直到找到真正的基地址

2\. 植物卡槽基地址寻找思路 (考虑到动态搜索冷却时间的值不大好寻找，所以没有放弃了这种方式):

1.1: 打开一局游戏，进入选择植物卡片页面选择植物

1.2: 不断选择植物卡牌，每次选择后在CE中搜索选择的卡牌数量，确认已选择卡牌数量地址

1.3: 在选中卡牌数量中下内存写入断点后查看附件代码，寻找卡牌信息是否被加载

整体思路：在选择卡牌的时候程序内部肯定会加载卡牌的信息进入到对局内，只要找到这个信息的加载位置，就可以找到对应的卡槽信息

**四. 实操金币基地址寻找：**

在使用CE搜索金币数量的时候发现输入正确的金币数量，但是却搜索不到对应的值

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0eb025c7c799eda3.webp)

后面尝试修改CE的值类型为全部，再次搜索发现也无功而返，后面在不断的尝试中发现，戴夫的商店销售的物品金币数量个位都是0，最便宜的化肥金币数量为750

银币数量为10，所以尝试了去除个位去搜索，发现果然成功

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/323c8017656d2f73.webp)

这里搜索出来了两个值，逐个修改，得出最终的动态地址为14BAAEA8，在CE中查看是谁访问了这个地址：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a2e8622f707da991.webp)

发现这个地址是根据14BAAE58+0x50偏移得到的，继续搜索14BAAE58的值

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/37da404718c43262.webp)

结果只有一个，直接查看试谁访问了这个内存地址

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/53434424fab36502.webp)

发现0x14BAAE58是由0x026C9EB0+0x950偏移得到的，而我们在上一篇就找到了0x026C9EB0这个地址，他是在PlantsVsZombies.exe+355F28

这个基地址结构下的，所以直接尝试\[\[PlantsVsZombies.exe+355F28 + 0x950\] + 0x50\]

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1b09c386d9dae22f.webp)

发现结果正确，重启游戏后再次确认正确！！

**五. 植物卡槽基地址寻找与踩坑:**

根据卡牌数量依次搜索卡牌数量

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/05902510799736e2.webp)

获取到卡牌数量指针地址后，下内存写入断点，再次选择卡牌。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ea6f89bd5ad70eee.webp)

程序断在了这里，查看栈区调用链，找到函数地址，打开ida搜索该函数地址

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/07eedbef616c09b0.webp)

```cpp
// 代码分析
int __userpurge sub_49BB30@<eax>(_DWORD *a1@<eax>, int *a2)
{
  int result; // eax
  int v4; // edx
  int v5; // ecx
  int v6; // ebx
  int v7; // edx
  int v8; // ecx
  int v9; // ecx
  _DWORD *v10; // esi
 
  result = a1[843];                             // result应该是个全局的数据
  if ( a1[847] != *(_DWORD *)(*(_DWORD *)(result + 348) + 36) )// (result + 348) + 36 这是全局的卡槽数量  a1[847]是当前卡槽内的数量
  {
    v4 = *a2;
    a2[2] = a1[845];
    v5 = a1[845] + 25;
    a2[5] = a2[1];
    a2[3] = v5;
    a2[4] = v4;
    v6 = a1[843];
    a2[6] = *(_DWORD *)(*(_DWORD *)(v6 + 348) + 8) - a1[16] + sub_427E20(v6, a1[847]);
    v7 = *(_DWORD *)(*(_DWORD *)(a1[843] + 348) + 12) - a1[17];
    a2[9] = 0;
    a2[7] = v7 + 8;
    a2[10] = a1[847];
    v8 = a1[848];
    ++a1[846];
    ++a1[847];
    *(_BYTE *)(v8 + 100) = 0;
    v9 = a1[842];
    a1[849] = -1;
    (*(void (__thiscall **)(int, int))(*(_DWORD *)v9 + 216))(v9, dword_7535BC);
    result = a1[843];
    if ( a1[847] == *(_DWORD *)(*(_DWORD *)(result + 348) + 36) )
    {
      *(_BYTE *)(a1[40] + 34) = 0;
      v10 = (_DWORD *)(a1[40] + 36);
      *v10 = dword_7DCA98;
      v10[1] = dword_7DCA9C;
      result = dword_7DCAA0;
      v10[2] = dword_7DCAA0;
      v10[3] = dword_7DCAA4;
    }
  }
  return result;
}
```

并没有发现明显的访问数组的操作。。感觉数据链断掉了, 但也不是一无所获，获取到了卡槽数量的动态地址，算是个意外收获吧

> 对应汇编代码：
> 
> .text:0049BB30 push ebp
> 
> .text:0049BB31 mov ebp, \[esp+4+arg_0\]
> 
> .text:0049BB35 push esi
> 
> .text:0049BB36 mov esi, eax
> 
> .text:0049BB38 mov eax, \[esi+0D2Ch\]
> 
> .text:0049BB3E mov ecx, \[eax+15Ch\]
> 
> .text:0049BB44 mov edx, \[esi+0D3Ch\]
> 
> .text:0049BB4A cmp edx, \[ecx+24h\] <-------- 这里获取全局卡槽数量的动态地址
> 
> ; 最终的卡槽数量获取公式：\[\[\[PlantsVsZombies.exe+355F28 + 0x868\] + 0x15c\] + 0x24\], 但是看起来不是全局的，我也没去确认

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bc56921509c27602.webp)

重新思考，如果选择卡牌后会调用这个函数，那传入的参数肯定有一个值对应了这个卡牌的信息, 所以我们这次直接在修改卡槽数量的函数调用处下断点

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/88ba0957c5ed9cc4.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2c318fbb401cd6e8.webp)

观察多次调用对比每次选择不同卡牌时调用该函数时的堆栈，发现参数2值固定为0x0019FD14，而参数1是由eax传入的this指针。

因为我选择植物卡牌的时候是按照顺序去选择的，而参数2的值每次都比上一次的值多了0x3c(60字节)，那就说明这是一个数组，每次偏移0x4c去取对应的卡牌

再次选择位置跨越比较远的的卡牌，确认这是全部的卡牌数组。

事情变得明了了，再次连续选择不同的卡牌观察传入的内存，判断哪个值是植物的索引  
![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac31b23368986490.webp)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8a81f3f09c9b8278.webp)

多次选择后确认 植物卡槽地址+0x20偏移位置为植物的索引id，反过头观察49BB30函数，发现该函数内部并没有使用0x20这个偏移地址，也就是没有获取这个值

那我们直接在CE中查看哪里访问了这个地址

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3375d9fdfdd1d0db.webp)

发现了这里使用了这个值在0x9A7ED这个偏移位置取了植物索引id (因为后面两条的调用次数较多，所以优先考虑第一条去查看)，查看一下此处的汇编代码：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/16551fecf1950bb1.webp)

前后翻了翻，发现没有使用这个索引的地方，索性直接去ida中看看，这里发现了一个小技巧，因为在找这个0x9BA8C偏移地址的代码是在哪个函数内的时候

发现往上翻去找函数地址比较麻烦，并且也不想去计算基地址和偏移的情况下，那我们可以直接在代码附件找一找有没有call指令，如果有call指令我们可以直接搜被call的函数

这样我们去ida中只需要搜索这个函数就可以了，然后去交叉引用去找这个函数被哪里调用了，再对比一下附近的汇编代码，就可以找到函数的地址啦

通过ida中的反编译发现了一段有意义的代码：

```cpp
          for ( j = 0; j < 49; ++j )
          {
            if ( j == 40 )
              v21 = *(_DWORD *)(*(_DWORD *)(*(_DWORD *)(this + 3368) + 2384) + 488) > 0;
            else
              v21 = sub_460F00();
            if ( v21 )
            {
              v22 = *(_DWORD *)(this + 60 * j + 224);
              if ( v22 == 2 || !v22 )
              {
                v28 = (float)*(int *)(this + 60 * j + 192);
                v25 = (float)*(int *)(this + 60 * j + 188);
                sub_49D260(
                  a2,
                  v25,
                  v28,
                  *(_DWORD *)(this + 60 * j + 220),
                  *(_DWORD *)(this + 60 * j + 240),
                  0.0,
                  255,
                  1,
                  0);
              }
            }
          }
```

通过这里可以看出，他循环了49次，而PvZ中的植物数量一共就有48个基础植物+1个模仿者。而他在循环遍历的时候还使用了索引id，所以暂时

认为这是个遍历卡牌池的操作。

那直接查看sub_49D26这个函数内部都干了什么,

```cpp
int __cdecl sub_49D260(int a1, float a2, float a3, int a4, int a5, float a6, int a7, char a8, char a9)
{
  int v9; // edi
  int v10; // eax
  int v11; // ebp
  double v12; // st7
  double v13; // st7
  double v14; // st7
  double v15; // st7
  int v16; // eax
  int v17; // eax
  int v18; // eax
  int v19; // eax
  int v20; // eax
  int v21; // eax
  float v23; // [esp+14h] [ebp-F4h]
  float v24; // [esp+28h] [ebp-E0h]
  float v25; // [esp+28h] [ebp-E0h]
  float v26; // [esp+28h] [ebp-E0h]
  int v27; // [esp+28h] [ebp-E0h]
  float v28; // [esp+2Ch] [ebp-DCh]
  float v29; // [esp+2Ch] [ebp-DCh]
  int v30; // [esp+2Ch] [ebp-DCh]
  float v31; // [esp+30h] [ebp-D8h]
  float v32; // [esp+30h] [ebp-D8h]
  float v33; // [esp+30h] [ebp-D8h]
  char v34; // [esp+37h] [ebp-D1h]
  float v35; // [esp+38h] [ebp-D0h]
  int v36; // [esp+3Ch] [ebp-CCh] BYREF
  void *v37; // [esp+40h] [ebp-C8h]
  float v38; // [esp+44h] [ebp-C4h]
  float v39; // [esp+48h] [ebp-C0h]
  float v40; // [esp+4Ch] [ebp-BCh]
  float v41; // [esp+50h] [ebp-B8h]
  float v42; // [esp+54h] [ebp-B4h]
  float v43; // [esp+58h] [ebp-B0h]
  float v44; // [esp+5Ch] [ebp-ACh]
  int v45; // [esp+60h] [ebp-A8h] BYREF
  void *v46; // [esp+64h] [ebp-A4h]
  int v47; // [esp+74h] [ebp-94h]
  unsigned int v48; // [esp+78h] [ebp-90h]
  _BYTE v49[128]; // [esp+7Ch] [ebp-8Ch] BYREF
  int v50; // [esp+104h] [ebp-4h]
 
  v9 = a4;
  if ( a4 == 48 && a5 != -1 )
    v9 = a5;
  if ( a7 != 255 )
  {
    v10 = sub_55BBB0(a7, a7, a7);
LABEL_8:
    sub_592880(v10);
    sub_592910(1);
    goto LABEL_9;
  }
  if ( a6 > 0.0 )
  {
    v10 = sub_5CA5A0(128, 128, 128, 255);
    goto LABEL_8;
  }
LABEL_9:
  if ( a4 == 48 )
  {
    v11 = 0;
  }
  else if ( v9 == 40 || v9 == 44 || v9 == 41 || v9 == 46 || v9 == 47 || v9 == 45 || v9 == 42 || v9 == 43 )
  {
    v11 = 1;
  }
  else
  {
    switch ( a4 )
    {
      case '7':
        v11 = 3;
        break;
      case '6':
        v11 = 4;
        break;
      case '8':
        v11 = 5;
        break;
      case '9':
        v11 = 6;
        break;
      case ':':
        v11 = 7;
        break;
      default:
        v11 = a4 != 59 ? 2 : 8;
        break;
    }
  }
  if ( *(float *)(a1 + 16) <= 1.0 )
  {
    sub_527E00(dword_752DB4, a2, a3, v11, 0, *(float *)(a1 + 16), *(float *)(a1 + 20));
  }
  else
  {
    v24 = *(float *)(a1 + 20) * 0.5;
    v23 = v24;
    v25 = 0.5 * *(float *)(a1 + 16);
    sub_527E00(dword_752E40, a2, a3, 0, 0, v25, v23);
  }
  v26 = 0.5;
  v34 = 1;
  v28 = 5.0;
  v31 = 8.0;
  switch ( v9 )
  {
    case 23:
      v26 = 0.30000001;
      v28 = 12.0;
      v12 = 22.0;
LABEL_112:
      v31 = v12;
      break;
    case 35:
      v26 = 0.55000001;
      v28 = 0.0;
      v12 = 9.0;
      goto LABEL_112;
    case 47:
      v26 = 0.25999999;
      v28 = 6.0;
      v12 = 22.0;
      goto LABEL_112;
    case 26:
      v28 = 9.0;
      v12 = 13.0;
      goto LABEL_112;
    case 4:
      goto LABEL_110;
    case 31:
LABEL_111:
      v12 = 12.0;
      goto LABEL_112;
    case 10:
    case 30:
    case 6:
    case 15:
    case 17:
    case 12:
    case 21:
    case 46:
    case 25:
    case 22:
    case 19:
LABEL_110:
      v26 = 0.40000001;
      v28 = 8.0;
      goto LABEL_111;
    case 41:
    case 42:
      v26 = 0.44999999;
      v28 = 7.0;
      v12 = 14.0;
      goto LABEL_112;
    case 43:
      v26 = 0.44999999;
      v28 = 8.0;
      v12 = 13.0;
      goto LABEL_112;
    case 37:
      goto LABEL_61;
    case 34:
      v26 = 0.40000001;
      v28 = 13.0;
      v12 = 14.0;
      goto LABEL_112;
    case 32:
      v26 = 0.40000001;
      v28 = 15.0;
      v12 = 14.0;
      goto LABEL_112;
    case 39:
    case 44:
      v26 = 0.34999999;
      v28 = 18.0;
      v12 = 19.0;
      goto LABEL_112;
    case 11:
      v26 = 0.40000001;
      v28 = 10.0;
      v12 = 15.0;
      goto LABEL_112;
    case 28:
      v26 = 0.44999999;
      v12 = 12.0;
      v28 = 12.0;
      goto LABEL_112;
    case 27:
      v26 = 0.40000001;
      v28 = 8.0;
      v12 = 17.0;
      goto LABEL_112;
    case 29:
      v12 = 8.0;
      v26 = 0.5;
      v28 = 6.0;
      goto LABEL_112;
    case 18:
LABEL_61:
      v26 = 0.5;
      v28 = 5.0;
      v12 = 10.0;
      goto LABEL_112;
    case 40:
      v12 = 8.0;
      v26 = 0.5;
      v28 = 2.0;
      goto LABEL_112;
    case 60:
    case 61:
    case 63:
      v26 = 0.34999999;
      v28 = -3.0;
      v12 = -7.0;
      goto LABEL_112;
    case 62:
      v26 = 0.34999999;
      v28 = -8.0;
      v12 = -12.0;
      goto LABEL_112;
    case 64:
    case 65:
    case 69:
    case 71:
      v26 = 0.34999999;
      v28 = -3.0;
      v12 = -10.0;
      goto LABEL_112;
    case 66:
      v26 = 0.30000001;
      v28 = 1.0;
      v12 = -1.0;
      goto LABEL_112;
    case 67:
      v26 = 0.33000001;
      v28 = -7.0;
      v12 = -9.0;
      goto LABEL_112;
    case 68:
      v26 = 0.34999999;
      v28 = -3.0;
      v12 = -5.0;
      goto LABEL_112;
    case 74:
      v26 = 0.40000001;
      v28 = -12.0;
      v12 = -17.0;
      goto LABEL_112;
    case 70:
      v26 = 0.23;
      v28 = 12.0;
      v12 = 3.0;
      goto LABEL_112;
    case 73:
      v26 = 0.23;
      v28 = 4.0;
      v12 = 3.0;
      goto LABEL_112;
    case 54:
    case 55:
    case 56:
    case 57:
    case 58:
    case 59:
      v34 = 0;
      break;
  }
  if ( *(_DWORD *)(dword_755F28 + 2332) == 39 && (v9 == 3 || v9 == 1 || v9 == 38) )
  {
    v28 = 16.0;
    v31 = 34.0;
  }
  if ( v9 == 50 )
  {
    v26 = v26 * 0.75;
    v28 = 52.0;
    v13 = 58.0;
  }
  else
  {
    if ( v9 != 72 )
      goto LABEL_123;
    v26 = 0.37;
    v28 = -18.0;
    v13 = -38.0;
  }
  v31 = v13;
LABEL_123:
  v29 = *(float *)(a1 + 16) * v28;
  v32 = v31 + 1.0;
  v33 = v32 * *(float *)(a1 + 20);
  if ( v34 )
    sub_49CEE0(a2, a3, a4, v29, v33, v26);
  if ( a6 > 0.0 )
  {
    v35 = a6 * 68.0;
    v14 = v35;
    if ( v35 <= 0.0 )
      v15 = v14 - 0.5;
    else
      v15 = v14 + 0.5;
    sub_5924D0(a1);
    v50 = 0;
    v16 = sub_5CA5A0(64, 64, 64, 255);
    sub_592880(v16);
    sub_592910(1);
    sub_5939F0((int)a2, (int)a3, 50, (int)v15 + 2);
    sub_527E00(dword_752DB4, a2, a3, v11, 0, *(float *)(a1 + 16), *(float *)(a1 + 20));
    if ( v34 )
      sub_49CEE0(a2, a3, a4, v29, v33, v26);
    v50 = -1;
    sub_5926D0(v49);
  }
  if ( a8 )
  {
    v48 = 7;
    v47 = 0;
    LOWORD(v46) = 0;
    v50 = 1;
    if ( *(_DWORD *)(dword_755E0C + 2152) && (unsigned __int8)sub_4296E0(*(_DWORD *)(dword_755E0C + 2152)) )
    {
      if ( a9 )
      {
        v17 = sub_429730();
        v18 = sub_5F0E70((int)&v36, (wchar_t *)aD_5, v17);
        LOBYTE(v50) = 2;
      }
      else
      {
        v19 = sub_475FE0();
        v18 = sub_5F0E70((int)&v36, (wchar_t *)L"%d+", v19);
        LOBYTE(v50) = 3;
      }
      sub_40D0E0(v18, 0, -1);
      LOBYTE(v50) = 1;
      sub_401330(&v36);
    }
    else
    {
      v20 = sub_475FE0();
      v21 = sub_5F0E70((int)&v36, (wchar_t *)aD_5, v20);
      LOBYTE(v50) = 4;
      sub_40D0E0(v21, 0, -1);
      LOBYTE(v50) = 1;
      if ( LODWORD(v42) >= 8 )
        operator delete(v37);
    }
    v27 = 32 - (*(int (__thiscall **)(int, int *))(*(_DWORD *)dword_752EC0 + 28))(dword_752EC0, &v45);
    v30 = (*(int (__thiscall **)(int))(*(_DWORD *)dword_752EC0 + 4))(dword_752EC0) + 54;
    if ( 1.0 == *(float *)(a1 + 16) && 1.0 == *(float *)(a1 + 20) )
    {
      sub_526FC0(
        a1,
        &v45,
        (int)((double)v27 + a2),
        (int)((double)v30 + a3),
        dword_752EC0,
        0,
        dword_7DCAA8,
        dword_7DCAAC,
        dword_7DCAB0,
        dword_7DCAB4);
    }
    else
    {
      unknown_libname_35(&v36);
      v36 = *(int *)(a1 + 16);
      v39 = 0.0;
      v42 = 0.0;
      *(float *)&v37 = 0.0;
      v40 = *(float *)(a1 + 20);
      v43 = 0.0;
      v38 = (double)v27 * *(float *)(a1 + 16) + a2;
      v41 = (double)v30 * *(float *)(a1 + 20) + a3;
      v44 = 1.0;
      if ( *(float *)(a1 + 16) > 1.799999952316284 )
        sub_592970(0);
      sub_527340(a1, dword_752EC0, &v36, &v45, &dword_7DCAA8);
      sub_592970(1);
    }
    if ( v48 >= 8 )
      operator delete(v46);
  }
  return sub_592910(0);
}
```

在此段代码中可以看到a4的值就是植物的索引参数，那我们重点排查哪里使用了这个参数，但是在使用了这个参数的位置并没有发现有什么地方使用index来计算偏移地址，

因为ida中可能会出现识别参数缺失的情况，所以我这面直接使用CE动态跟踪了这段代码。

最终在sub_475FE0函数中找到了使用index来计算偏移的地址

```cpp
int __usercall sub_475FE0@<eax>(int a1@<eax>, int a2@<edx>)
{
  int v2; // ecx
  int result; // eax
 
  v2 = *(_DWORD *)(dword_755E0C + 2332);
  if ( v2 != 20 && v2 != 24 )
    goto LABEL_13;
  switch ( a1 )
  {
    case 7:
      return 1000;
    case 10:
      return 500;
    case 23:
      return 250;
    case 54:
      return 100;
    case 55:
      return 200;
  }
LABEL_13:
  switch ( a1 )
  {
    case '8':
    case '9':
      result = 0;
      break;
    case ':':
    case 'E':
      return 100;
    case ';':
      return 1000;
    case '<':
    case 'J':
      result = 50;
      break;
    case '=':
    case '>':
      result = 75;
      break;
    case '?':
    case 'A':
    case 'B':
      result = 125;
      break;
    case '@':
    case 'D':
      result = 150;
      break;
    case 'C':
    case 'F':
      result = 175;
      break;
    case 'G':
      return 200;
    case 'H':
      result = 350;
      break;
    case 'I':
      result = 300;
      break;
    default:
      if ( a1 != 48 || a2 == -1 )
        result = dword_74AA10[9 * a1];   <------------------在这计算偏移
      else
        result = dword_74AA10[9 * a2];   <------------------
      break;
  }
  return result;
}
```

dword_74AA10\[9 \* a1\] 从这里可以看出 这是一个结构大小为 4*9=36大小的数据结构

那我们直接去这个地址看看他存了什么0x74AA10

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/437ab1bba2cf6fb2.webp)

第一个值为0x64，对应10进制为100，偏移36个字节看下一个结构值为0x32, 对应10进制的值为50，那基本可以确定这就是植物卡槽的阳光消耗信息

尝试着将他直接改为0

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4a22bd76d61a1332.webp)

发现豌豆射手的阳光消耗果然变了，再来看看第二个参数，0x02EE, 对应10进制的值为750，很可疑，很像是冷却时间，直接改了他，然后进入游戏

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/475ae2abf9e8e2c3.webp)

发现他果然是植物的cd，然后我又尝试看了看其他偏移的数据，但是并没有有用的信息了...

所以修改植物卡牌cd以及消耗阳光数量的公式为

因为ida中的基地址为0x400000, 所以要减去基地址

\*(DWORD\*)(PlantsVsZombies.exe + 0x34AA10 + index \* 0x24)

\*(DWORD\*)(PlantsVsZombies.exe + 0x34AA10 + index \* 0x24 + 4)

**修改金币代码demo （其实和上一篇的代码对比，只改了偏移地址）:**

```cpp
#include <windows.h>
#include <tlhelp32.h>
#include <iostream>
 
 
DWORD GetProcessModuleBase(const wchar_t* moduleName, DWORD pid) {
 
    HANDLE hSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, pid);
 
    if (hSnapshot == INVALID_HANDLE_VALUE) return 0;
 
    MODULEENTRY32W me32;
 
    me32.dwSize = sizeof(MODULEENTRY32W);
 
    if (Module32First(hSnapshot, &me32)) {
 
        do {
            if (_wcsicmp(moduleName, me32.szModule) == 0) {
                DWORD base = (DWORD)me32.modBaseAddr;
                CloseHandle(hSnapshot);
                return base;
            }
        } while (Module32Next(hSnapshot, &me32));
    }
    return 0;
}
 
DWORD GetProcessIdByName(const wchar_t* processName) {
    DWORD pid = 0;
    HANDLE hSnapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (hSnapshot != INVALID_HANDLE_VALUE) {
        PROCESSENTRY32W pe32;
        pe32.dwSize = sizeof(PROCESSENTRY32W);
        if (Process32FirstW(hSnapshot, &pe32)) {
            do {
                if (_wcsicmp(pe32.szExeFile, processName) == 0) {
                    pid = pe32.th32ProcessID;
                    CloseHandle(hSnapshot);
                    return pid;
                }
            } while (Process32NextW(hSnapshot, &pe32));
        }
         
    }
    return 0;
}
 
int main() {
 
    DWORD pid = GetProcessIdByName(L"PlantsVsZombies.exe");
 
    if (!pid) {
        std::cout << "find pid failed" << std::endl;
        return -1;
    }
 
    HANDLE pHandle = OpenProcess(PROCESS_ALL_ACCESS, FALSE, pid);
    if (!pHandle) {
        std::cout << "find process failed" << std::endl;
        return -1;
    }
 
    DWORD base = GetProcessModuleBase(L"PlantsVsZombies.exe", pid);
    DWORD offset = 0x355F28;
    DWORD baseAddr = base + offset;
 
    DWORD ptr1, ptr2, res;
 
    ReadProcessMemory(pHandle, (LPCVOID)baseAddr, &ptr1, sizeof(DWORD), NULL);
 
    ReadProcessMemory(pHandle, (LPCVOID)(ptr1 + 0x950), &ptr2, sizeof(DWORD), NULL);
 
    ReadProcessMemory(pHandle, (LPCVOID)(ptr2 + 0x50), &res, sizeof(DWORD), NULL);
 
    // 修改金币
    DWORD sun = 9990;
    WriteProcessMemory(pHandle, (LPVOID)(ptr2 + 0x50), &sun, sizeof(DWORD), NULL);
 
 
    CloseHandle(pHandle);
    if (res) {
        std::cout << res << std::endl;
        return 0;
    }
    std::cout << "find sun failed" << std::endl;
 
    return -1;
}
```

修改阳光消耗以及植物冷却代码demo (这里只贴了关键循环，循环次数可以自行修改，我这里因为是新存档所以只改了几个):

```cpp
for (size_t index = 0; index < 7; ++index) {
    DWORD gTableAddr = base + 0x34AA10;
    DWORD consumeSun = 0;
    DWORD cd = 0;
    WriteProcessMemory(pHandle, (LPVOID)(gTableAddr + index * 0x24), &consumeSun, sizeof(DWORD), NULL);
    WriteProcessMemory(pHandle, (LPVOID)(gTableAddr + index * 0x24 + 4), &cd, sizeof(DWORD), NULL);
}
```

执行后游戏内截图：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f53d4c5f4791dc03.webp)

**六. 总结:**

相比上一篇找阳光，金币定位其实是顺手的事，因为已经拿到了最外层的全局对象，换个偏移就能摸到。真正花精力的是卡槽cd和阳光消耗(在这个过程还顺带找了一下10卡槽的解锁)：我用CE作切入点，通过动态访问/写入配合IDA静态结构分析，动静结合才把真正的卡槽结构和0x74AA10配置表确认下来。不过这张表里没有植物攻击力和血量，因此判断它只是选卡阶段的基础配置表；真正的伤害, 血量应该是在种下植物时实例化的运行时对象，或者藏在对应的攻击逻辑里。
