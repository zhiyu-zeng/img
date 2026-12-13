---
title: 【看雪】《游戏逆向入门实战（一）：PvZ 阳光内存与指针逆向全解析》
source: https://bbs.kanxue.com/thread-293880.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-14T00:29:58+08:00
trace_id: db700822-c712-481d-9ae9-322ca00a23fc
content_hash: d9a928134322e82d6ee76bc2398f7e4d2b5e85d5cdd689ea6924337445f85a98
status: synced
tags:
  - 看雪
  - 游戏安全
  - 内存逆向
series: 【看雪】《游戏逆向入门实战
feed_source: 看雪·逆向工程
ai_summary: 做 PvZ 阳光修改的关键不是内存地址本身，而是一条在重启游戏后依然有效的静态指针链：`[[[PlantsVsZombies.exe+355F28]+0x868]+0x5578]`。
ai_summary_style: key-points:weak
images_status:
  total: 15
  succeeded: 15
  failed_urls: []
notion_page_id: 43575244-d011-8181-8626-dbd634430bad
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> 做 PvZ 阳光修改的关键不是内存地址本身，而是一条在重启游戏后依然有效的静态指针链：`[[[PlantsVsZombies.exe+355F28]+0x868]+0x5578]`。
> 
> - **工具与目标：** 使用 Cheat Engine 定位地址，使用 VS2019 以 32 位（x86）编译 C++ 控制台程序，并通过读写进程内存来修改阳光值。
> - **定位流程：** 先反复扫描阳光数值；修改该值并确认游戏内数值同步变化，以验证地址正确；再下内存写入断点，捕获 `add [eax+00005578],ecx`。
> - **上限机制：** 阳光上限为 0x2706（十进制 9990）；达到上限后再拾取阳光，数量不再增加。
> - **最易出错的地方：** 沿 `eax←[esi+4]`、`esi←edx+0xfc` 这样的链路一路追下去，会追到临时容器内部；堆地址在重启后失效。应直接从阳光指针回溯，得到 `0x868` 偏移与静态基址。
> - **模块过滤提示：** 把搜索结果限制在 PvZ 模块的映射范围内时，命中数为 0，说明数据都在堆上；需靠静态指针逐级收敛，最终从 1306 个结果中筛出 4 个候选静态指针。
> - **通用结论：** 堆内存动态分配，只有全局静态指针加固定偏移稳定；找基址的本质就是找最外层的“锚点”（如 gLawnApp、GWorld）。

> ***“本文仅供游戏安全技术学习与交流，请勿用于商业用途或破坏游戏平衡。文中涉及的代码仅用于本地单机游戏《植物大战僵尸 v1.2.0.1073》的逆向练习。”***

**一. 使用工具：**

1\. Cheat Engine(CE)

2\. Visual Studio 2019

**二. 目标：**

使用C++实现一个修改阳光控制台程序修改器

**三. 思路：**

1\. 使用CE工具扫描阳光基地址：

1.1: 扫描思路：进入游戏后使用CE工具扫描阳光数量，拾取阳光后再次扫描阳光数量，反复重复直到找到阳光地址

1.2: 判断真正阳光地址：CE工具中直接修改找到的阳光地址中的值，游戏内值变更后确认找到成功

1.3: 在找到的内存地址下内存写入断点，拾取阳光后找到对应写入位置的汇编代码

1.4: 根据指针base+offset 逐级向上寻找，直到寻找出静态基地址

**四. 实操与踩坑记录：**

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7eccb308ff18f463.webp)

找到对应地址后编辑对应的值，修改为1000后观察游戏内阳光数量：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c55d442102535808.webp)

数量更改，地址寻找成功，然后对改地址下内存写入断点，寻找阳光修改时的对应汇编代码：

## 关键汇编与偏移分析

再次拾取阳光后，断点执行找到汇编代码

> dec ecx
> 
> and ecx,32
> 
> mov eax,\[esi+04\]
> 
> add \[eax+00005578\],ecx <----- 修改阳光位置
> 
> mov ecx,\[eax+00005578\]
> 
> cmp ecx,00002706
> 
> jle PlantsVsZombies.exe+3C0CD
> 
> mov \[eax+00005578\],00002706
> 
> cmp \[eax+00005578\],00001F40
> 
> jl PlantsVsZombies.exe+3C17F

可见：最终的阳光地址是根据eax+0x5578偏移获取到的，而eax的值是根据 esi+0x4位置得到的

后面还有一个判断判断当前阳光数量是否大于0x2706也就是 9990，对于这个判断对于玩过PVZ的人都不陌生，如果阳光数量大于9990时，再次拾取阳光时阳光数量不变

查看寄存器的值：

eax = 0x348613A8

esi = 0x34C84030

得出在 esi+0x04偏移位置得到了一个指针 这个指针偏移0x5578位置，得到了阳光数量的指针地址

现在我们去CE中搜索esi的值0x34C84030，

找到了一个地址中的值为0x34C84030, 并查看是谁访问了他

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7428082f9ce070d8.webp)

由图可见，0x34C84030这个地址是根据esi或者edx+0xfc偏移得到的，而edx以及esi中的值全部指向了一个地址，那就是0x348613A8

所以现在得出0x348613A8指针+ 0xfc偏移 得出0x34C84030指针，0x34C84030指针+0x04得到了0x348613A8，而0x348613A8+0x5578

得到了阳光地址。

验证一下，将这个地址以及偏移手动的添加到CE中，可以看到最终的结果就是阳光存在的地址内，证明暂时的思路是正确的

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7b93188c9a6c7631.webp)

再次用CE搜索0x348613A8，

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6b2a8672f19a4d19.webp)

发现了91个结果....

尝试使用地址过滤扫描结果，把地址限制在PvZ模块的映射范围

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d40ced3906b2ad06.webp)

发现结果为0，那也就是说内存分配都是在堆空间开辟的。

那再次查看第一次搜索0x ![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/514dbfc5b429137d.webp)

发现了关键偏移地址0x868，以及关键地址为0x02739EB0, 再次手动添加地址，验证是否为上级指针

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/50fe3f841f32eeca.webp)

验证通过，再次在CE中搜索0x02739EB0

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/826fbcc579a55bf2.webp)

发现结果又1306个，但是看到了静态地址指针，尝试再次把地址限制在PvZ模块的映射范围

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a116a2a74b4bd480.webp)

得到了4个静态地址指针，逐个查看后有两处可以地址

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/742ed8371d94da49.webp)

观察指令执行次数判断地址0x755f28地址为程序的静态基地址，手动添加地址验证：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/981eafb06cdda8dd.webp)

思路正确得到最终程序偏移，再次确认，重新打开游戏，再次使用当前地址查看是否正确获取到阳光值

发现地址错误：无法正确的取到阳光值，再次观察刚刚手动添加地址的

图片发现，基地址0x755f28+0x868的值为0x348613A8, 那也就是第一次寻找阳光地址的eax的值，

## 寻址链路出错与重启验证

对应了add \[eax+00005578\],ecx这里，那也就是说我绕了一个大圈找到了一个临时容器的内部，重启游戏

后地址失效了。尝试一下直接使用0x755f28+0x868偏移后得到指针然后再次+0x5578，重启游戏，发现正确

获取到了正确的阳光地址，所以一开始跟的偏移地址可能是追到了一个临时容器内部，下一次他的偏移就不一致了

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0303b982a0d1ef06.webp)

再重新理为什么没有取到阳光正确地址时，发现我的搜索链路其实是有问题的，如果我再获取到阳光指针的地址以后，

直接查看是谁访问了他，那此时就得出了

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ca559666d8f7467.webp)

这两处访问地址， 通过寄存器可以看到 eax的值是通过 edx+0x5578偏移得到的，而edx=0x340AE100 （这里地址不一致是因为重启过游戏了）

那我们这时直接去搜索0x340AE100

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/15ebb1363cdbd671.webp)

在搜索结果里就可以看到 0x340AE100这个地址是通过0x029A9EB0 + 0x868得来的，那么此时我们再去搜索0x029A9EB0 就可以找到真正的地址了

最终偏移为：\[\[\[PlantsVsZombies.exe+355F28\] + 0x868\] + 0x5578\]

最终代码Demo如下：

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
 
// 程序运行时必须用 x86（32位）编译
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
 
    ReadProcessMemory(pHandle, (LPCVOID)(ptr1 + 0x868), &ptr2, sizeof(DWORD), NULL);
 
    ReadProcessMemory(pHandle, (LPCVOID)(ptr2 + 0x5578), &res, sizeof(DWORD), NULL);
 
    DWORD sun = 9990;
    WriteProcessMemory(pHandle, (LPVOID)(ptr2 + 0x5578), &sun, sizeof(DWORD), NULL);
 
    CloseHandle(pHandle);
    if (res) {
        std::cout << res << std::endl;
        return 0;
    }
    std::cout << "find sun failed" << std::endl;
 
    return -1;
}
```

**五. 思考：**

## 动态堆与静态基址原理

在程序的运行过程中，堆内存是动态分配的，不变的只有数据结构对应的偏移地址，当你在这一次拿到了一个堆分配的地址时，程序重新运行后，你的地址就失效了。所以在找地址的

时候我们需要找的就是已经定义好的全局变量内，由全局变量+偏移来获取我们要找到的真正地址/值。如果全部动态分配地址会怎么样，答案应该是否定的，如果程序使用了Game\* pGame = new Game()来接收地址，这和植物大战僵尸的内存分配应该没有区别。

**六. 总结：**

思考到这的时候，我突然明白了一个道理：不管游戏怎么用 new 动态分配内存，它永远需要一个全局变量（比如 pGame）来锚定这个对象。我们逆向找基址，本质上就是在找这个最外层的‘锚点’。无论是 PvZ 的 gLawnApp，还是虚幻引擎的 GWorld，这个底层逻辑是互通的。这也就是为什么找到全局静态指针，是游戏逆向最核心的基本功。
