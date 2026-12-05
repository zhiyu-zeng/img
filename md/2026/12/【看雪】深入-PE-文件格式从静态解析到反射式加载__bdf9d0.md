---
title: 【看雪】深入 PE 文件格式:从静态解析到反射式加载
source: https://bbs.kanxue.com/thread-293799.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-06T02:35:10+08:00
trace_id: 6e586f16-c323-46e7-a614-83ffcc98eeb5
content_hash: 60fb5bd1a7c8c6516b0859a96bd7c3b8c481087cd48d8e226587f922109b5d83
status: synced
tags:
  - 看雪
  - Windows逆向
  - 脱壳与加固
series: null
feed_source: 看雪·逆向工程
ai_summary: 通过逐行研读两个开源 PE 项目并亲手写工具、桩改造与踩坑验证，把 PE 规范落到可运行代码，核心结论是：反射式加载的完备度只等于桩愿意复刻的系统加载器初始化语义。
ai_summary_style: key-points
images_status:
  total: 17
  succeeded: 17
  failed_urls: []
notion_page_id: 42d75244-d011-81db-a6ab-e6cc4187c16d
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 通过逐行研读两个开源 PE 项目并亲手写工具、桩改造与踩坑验证，把 PE 规范落到可运行代码，核心结论是：反射式加载的完备度只等于桩愿意复刻的系统加载器初始化语义。
> 
> - **两个项目分工：** PE Bliss 是“纯 C++ 的可编译 PE 规范”（不依赖 WinAPI、不执行文件，可安全解析可疑样本）；pe_to_shellcode（pe2shc v1.2）把 PE 转成仍合法的 PE + 追加反射桩。
> - **关键字节级设计：** pe2shc 不改 AddressOfEntryPoint，而是覆写文件头前 33 字节——`4D 5A` 同时是 'MZ' 与 `pop r10`，用 `call/pop` 求自身基址，转换时 patch 桩偏移，实现“双击运行”与“从 0 字节执行”双路径；并用 `PE_DUMP_REALIGN` 使 raw==virtual，把换算成本转移到转换期。
> - **桩的能力取舍：** v1 桩仅 287/358 字节（原位加载、固定取模块列表第 3 项、只处理 DIR64/HIGHLOW）；v2 用 C++ + masm_shc 转位置无关代码，体积 1024/1536 字节，增加 TLS 回调与 DLL attach/detach；异常、延迟导入、MUI 均不支持（无系统注册展开表等）。
> - **自定义产出：** 基于 PE Bliss 写 peinfo（头/节区/导入导出/重定位/TLS/资源/Rich/校验和/熵）；独立写 my_mapper（重新映射流派的对照实现）；给 hldr64 在 DOS 头保留区 0x21 起加 5 个 stage 标记实现无 API 遥测，并修复 v2 relocate 中 `SizeOfBlock<8` 时 continue 不推进指针的死循环。
> - **三个踩坑：** 未重定位 → 绝对寻址指针指向 0x140 段报 0xC0000005；32 位 runshc 跑 64 位载荷导致整条指令流语义错乱（现版本已加位数检查但裸 shellcode 可绕过）；TLS 回调在入口点前执行且只有 v2 桩实现，静态分析应先查回调数组。校验和需手动 `calculate_checksum`，`rebuild_pe` 不自动重算。

## —— 一次把 PE 规范"读进代码里"的实战复盘

> **摘要**:本文复盘我研读并改造两个开源项目的过程——静态解析库 **PE Bliss** (portable-executable-library)与 PE 转 shellcode 工具 **pe_to_shellcode**。前半部分我以 PE Bliss 为"可编译的 PE 规范参考实现",把 DOS/NT 头、节区表、RVA 与文件偏移互转、导入导出、重定位、TLS、资源、Rich 头、校验和、熵逐项拆开,并基于它独立写了一个 PE 信息提取工具;后半部分我研究 pe_to_shellcode 如何给一个编译好的 PE"事后"追加反射加载桩、改写文件开头,让整段缓冲区从第 0 个字节就能执行,并自己动手写了一个最小手动映射加载器、对加载桩做了调试改造;最后复盘三个真实踩过的坑(未重定位崩溃、位数错配、TLS 回调时机)。全文结论均基于对源码的逐行阅读与本地实验,关键处给出字节级证据和调试截图说明。
> 
> **关键词**:PE 格式、RVA/FOA、节区对齐、IAT/INT、导出转发器、基址重定位、反射式加载、shellcode、PEB、TLS 回调、WinDbg

* * *

## 阅读声明:哪些是开源能力,哪些是我的产出

写这类文章最容易翻车的地方,是把"我读过/我跑通过"写成"我写的"。所以开头先把归属讲清楚:

| 对象  | 角色  | 我在文中如何标注 |
| --- | --- | --- |
| PE Bliss(portable-executable-library)v1.0.0 | 跨平台 PE 静态解析库:不依赖 WinAPI、不执行 PE 文件 | **【研读】** 我分析并理解了它的实现与设计动机 |
| pe_to_shellcode v1.2(作者 hasherezade & hh86) | PE→shellcode 转换器 + 反射加载桩(loader v1/v2) | **【研读】** 同上 |
| 基于 PE Bliss 写的 PE 信息提取工具(下文称 peinfo) | 我独立写的命令行工具 | **【我的实现】** |
| 最小手动映射加载器(下文称 my_mapper) | 我独立写的简化反射加载器 | **【我的实现】** |
| 对 hldr64 加载桩的"阶段标记"调试改造 | 我在开源桩基础上动手改的 | **【我的实现·改造】** |
| 各实验:清重定位表、位数错配、TLS 回调顺序等 | 我的验证性实验与踩坑复盘 | **【实验】** |

一句话:**开源项目的原生能力我负责"讲清楚它为什么这么设计",我独立写和改的部分才是本文的核心亮点。**

* * *

## 0\. 缘起与全文地图

### 0.1 我为什么要啃 PE 源码

背景很朴素:做病毒分析和逆向的人,PE 文件是每天的"底层语言"。但市面上的 PE 文章大多在翻译微软规范(pecoff.doc / WinNT.h)或者罗列概念—— `e_lfanew` 指向哪里、 `IMAGE_NT_HEADERS` 有多大,背下来并不等于懂。真正有区分度的问题永远是实现层的:

-   RVA 和文件偏移的换算,代码里到底怎么写才算对(落在节区 padding 里的地址怎么办)?
-   一个 PE 被加载到"不是它想要"的基址时,谁负责把 `mov rax, [0x140001234]` 这种绝对寻址修好?不修会怎样?
-   一个编译好的 EXE,能不能"事后"改造成一段从偏移 0 就能执行的 shellcode,同时它仍然是一个能双击运行的合法 PE?

第三个问题直接对应 pe_to_shellcode 这个项目,而前两个问题需要一份"可编译的规范"来对照。于是我选了两个开源项目组成一条完整的研读链路:

### 0.2 两个项目分别扮演什么角色

**PE Bliss(portable-executable-library)——负责"读"。**  
它的 README 有两句话决定了我的用法:"Library doesn't use WinAPI and doesn't execute PE files, so it's safe to use it with suspicious binaries."(库不调用 WinAPI、不执行 PE,可以安全地拿去解析可疑样本)。也就是说,它把"PE 规范"翻译成了一堆纯 C++ 类:`pe_base` 管头与地址换算,`pe_section` 管节区,`pe_imports` / `pe_exports` / `pe_relocations` / `pe_tls` 管各数据目录,`pe_checksum` 管校验和,`entropy` 管熵,`pe_rich_data` 管 Rich 头,`pe_resource_manager` 管资源树,`pe_rebuilder` 管整文件重建。它声称支持 32/64 位、导出转发器、TLS 回调、异常目录(PE+)、修改文件对齐与基址等。我把它当成" **一本可以编译运行的 PE 规范** "来读——规范上含糊的地方,看它的代码怎么处理,就是最接近实现者视角的答案。

**pe_to_shellcode——负责"跑"。**  
它的目标写得很清楚:把 PE 转换成"可以像普通 shellcode 一样注入执行"的形态,**同时输出文件仍然是一个合法 PE**。转换时给原文件 **追加** 一个反射加载桩(loader),并 **修改文件头** 让执行流从缓冲区第 0 个字节开始就能重定向到桩;桩随后在缓冲区里 **原位** 修复这张映像:就地打基址重定位、就地解析导入(IAT)、(v2 桩)执行 TLS 回调,最后跳原入口点。官方明确声明桩只支持 PE 的基础结构:

> ???? relocations / imports / TLS callbacks(called once, before the Entry Point is executed)  
> ???? exceptions、Delay Load Imports、MUI files

为什么恰好是这三样、为什么其余的不支持,这是本文第四章要展开的"体系化理解"。

### 0.3 我的工作方法与工具链

不是"下载→跑一下→写感想",而是固定的四步循环:

1.  **逐行读源码**:每个结构体字段从哪来、每个循环为什么这么写,看不懂就回到规范对照;
2.  **本地编译复现**:PE Bliss 用 VS2019 建工程编译;pe_to_shellcode 按 CMake 构建出 pe2shc/runshc(32/64 位),并确认 stub1/stub2 预编译桩的来源;
3.  **第三方工具对照**:用 010 Editor(自写 PE 模板)、CFF Explorer、x64dbg 做静态/动态交叉验证,凡是"我解析出来的值"必须和它们对得上;
4.  **写自己的产出**:基于库写 peinfo;独立写 my_mapper;给 hldr64 加调试标记。 **理解有没有到位,最终要用"自己动手的东西能不能跑"来检验。**

工具分工:010 Editor 看字节、CFF Explorer 看结构视图、x64dbg 做动态调试、 **WinDbg 做内核/加载器级观察与崩溃分析** (本文多处截图用它),IDA 负责把几百字节的汇编桩逆向成人话。

### 0.4 全文地图

整个研读路线是" **先学会读,再学会让它跑** ":

```python
磁盘上的字节流(合法 PE 文件)
      │  ①静态解析(第 1 章)
      │  PE Bliss / 我的 peinfo → 头、节区、目录、熵、校验和……
      ▼
结构认知:RVA 是什么、节区怎么映射、IAT 怎么链
      │  ②反射式加载(第 2 章)
      │  pe2shc 追加桩 + 改写文件头 → 输出仍是合法 PE
      ▼
被注入的缓冲区(从偏移 0 开始执行)
      │  重定向代码(文件头里的 'MZ' 同时是合法头、也是可执行字节)
      ▼
反射桩(v1.2,原位加载):接收跳板传来的映像基址 → 就地修重定位 → 就地解析导入填 IAT → (v2)TLS 回调 → 跳原入口点
      │  ③踩坑复盘(第 3 章):每个坑都是一次"规范在惩罚偷懒"
      ▼
体系化理解(第 4 章):系统加载器 vs 反射桩的能力矩阵与优化方向
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5dc8491e1a8d5004.webp)

* * *

## 1\. 第一回合:PE 静态解析——先把"地图"画对

### 1.1 从 'MZ' 到数据目录:一次手工走读

任何解析器的第一课都是:一个 PE 的字节是怎么排的。我没有直接看库,而是先用 010 Editor 打开我机器上的 `C:\Windows\System32\notepad.exe` (实测大小 360448 = 0x58000 字节),从头把结构手工摸一遍,再拿 PE Bliss 的 `pe_structures.h` 对照—— **先有字节直觉,再有代码印证**。

第一步,找 NT 头。DOS 头 `IMAGE_DOS_HEADER` 0x00 处是两个字节 `4D 5A` ('MZ'),0x3C 偏移处的 4 字节小端 DWORD 是 `e_lfanew`,实测值 `0xF0` 。跳到 0xF0,先看到 4 字节签名 `50 45 00 00` ("PE\\0\\0"),然后是 20 字节的 `IMAGE_FILE_HEADER` 。实测字段值:

| 字段(相对 NT 头偏移) | 实测值 | 含义  |
| --- | --- | --- |
| Signature(0x00) | `PE\0\0` | 只校验前两个字节 'PE',后两字节保留 |
| Machine(0x04) | `0x8664` | IMAGE_FILE_MACHINE_AMD64,x64 |
| NumberOfSections(0x06) | `7` | 节区表条数 |
| TimeDateStamp(0x08) | 编译时间戳 | 常被反病毒当启发式特征 |
| SizeOfOptionalHeader(0x14) | `0xF0` | 后面可选头多大,决定节区表起点 |
| Characteristics(0x16) | —   | 可执行、大地址感知等标志位 |

紧接着是 `IMAGE_OPTIONAL_HEADER` 。 **判断 PE32 还是 PE32+ 就靠第一个字段 Magic**:0x10B 是 32 位,0x20B 是 64 位。notepad.exe 实测 `0x20B`,后续字段一律按 8 字节 ImageBase 布局解读。关键实测值:

| 字段(相对可选头偏移) | 实测值 | 含义  |
| --- | --- | --- |
| Magic(0x00) | `0x20B` | PE32+ |
| AddressOfEntryPoint(0x10) | `0x19A0` | 入口点 RVA(注意:是 RVA 不是文件偏移) |
| ImageBase(0x18) | `0x140000000` | 首选加载基址(PE32 这里只有 4 字节) |
| SectionAlignment(0x20) | `0x1000` | 内存中节区对齐 |
| FileAlignment(0x24) | `0x1000` | 文件中节区对齐(经典教材常写 0x200,现代微软二进制多用 0x1000) |
| SizeOfImage(0x38) | `0x5A000` | 整个映像在内存中的大小(按 SectionAlignment 对齐) |
| SizeOfHeaders(0x3C) | `0x1000` | 头+节区表在文件中的大小(按 FileAlignment 对齐) |
| CheckSum(0x40) | `0x621DB` | 驱动加载必查;普通 EXE 大多为 0 |
| Subsystem(0x5C) | GUI/CUI | 决定控制台还是窗口程序 |
| NumberOfRvaAndSizes(0x6C) | `16` | 数据目录项数 |

可选头结尾是 16 个 `IMAGE_DATA_DIRECTORY` (每个 8 字节:VirtualAddress + Size),这是整个 PE 的"目录索引",把导出表、导入表、资源等各藏身处的位置登记在案:

| 索引  | 目录  | 一句话作用 |
| --- | --- | --- |
| 0   | Export | 导出函数表(含转发器) |
| 1   | Import | 导入描述符链 → IAT |
| 2   | Resource | 资源三层目录树 |
| 3   | Exception | x64 异常目录(.pdata,PDATA 结构) |
| 4   | Security | 证书表(不按 RVA,按文件偏移) |
| 5   | Base Reloc | 基址重定位表 |
| 6   | Debug | 调试信息(CodeView/PDB 引用) |
| 7   | Architecture | 保留  |
| 8   | Global Ptr | 保留  |
| 9   | TLS | 线程本地存储目录 + 回调数组 |
| 10  | Load Config | 加载配置(SEH 数量、Guard CFG 等) |
| 11  | Bound Import | 绑定导入(预绑定时间戳) |
| 12  | IAT | 导入地址表(独立登记一份) |
| 13  | Delay Import | 延迟导入 |
| 14  | COM Descriptor | .NET 头 |
| 15  | Reserved | 保留  |

再往下就是节区表:notepad.exe 的节区表起点 = 0xF0 + 4(签名)+ 20(FileHeader)+ 0xF0(SizeOfOptionalHeader)= `0x1F8`,每条 `IMAGE_SECTION_HEADER` 固定 40 字节。实测 7 条节区:

```python
.text   VA=0x1000  VS=0x27F42  PRD=0x1000  SRD=0x28000
.rdata  VA=0x29000 VS=0xA608   PRD=0x29000 SRD=0xB000
.data   VA=0x34000 VS=0x26C0   PRD=0x34000 SRD=0x1000
.pdata  VA=0x37000 VS=0x1464   PRD=0x35000 SRD=0x2000
.didat  VA=0x39000 VS=0xF8     PRD=0x37000 SRD=0x1000
.rsrc   VA=0x3A000 VS=0x1E1D0  PRD=0x38000 SRD=0x1F000
.reloc  VA=0x59000 VS=0x2F8    PRD=0x57000 SRD=0x1000
```

40 字节节区头里最重要的四件套:**VirtualAddress(RVA)**、 **VirtualSize(内存大小)**、 **PointerToRawData(文件偏移)**、 **SizeOfRawData(文件大小)**,外加 Characteristics(notepad 的.text 是 `0x60000020` = CODE|EXECUTE|READ)。这里已经埋着两个新手必踩的认知点:

-   **`.data` 的 VS(0x26C0)> SRD(0x1000)**:文件里只存了 0x1000 字节,剩下 0x16C0 字节是"虚拟尾部",加载器用零填充——这就是未初始化全局变量/静态变量的藏身处。 **解析器绝不能把 VirtualSize 当成文件里真实存在的数据长度去读文件。**
-   **`.pdata` 的 PRD(0x35000)< VA(0x37000)**、`.text` 的 PRD 才 0x1000 而 `.rsrc` 的 PRD 是 0x38000:文件偏移与 RVA 不是线性关系,每节各有各的映射,**任何"RVA 减去头大小就是文件偏移"的简化都是错的**。这直接引出下一节的 RVA/FOA 互转。

我为什么敢写"实测值"?因为我把 010 Editor 模板展开的每个字段和 PE Bliss `pe_structures.h` 里的 `image_dos_header` 、 `image_nt_headers32/64` 、 `image_section_header` 定义逐一比对过——库里的结构体和微软 WinNT.h 逐字段一致,而 notepad.exe 的字节又和两者都一致。 **规范(纸上)、参考实现(库里)、真实样本(磁盘上)三方对齐,才叫"读懂了头部"。** 这一步做完,后面所有解析都只是"照着目录索引去翻"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1138ab9020f2a1d4.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a9682c7d8dc578c6.webp)

### 1.2 RVA/FOA 互转与两种对齐:为什么内存布局 ≠ 磁盘布局

【研读】这一节是我读 PE Bliss 收获最大的一块。规范里 RVA/FOA 只是一句话,真正动手写解析器才会撞上所有细节。先说原理,再看库的实现。

**为什么磁盘和内存的节区排布不一样?** 因为两边的对齐约束完全不同:

-   **内存侧按页管理**。Windows 用 4KB 页做内存映射,页属性(读/写/执行)只能按整页设置。所以每节在内存里必须从页边界开始——这就是 `SectionAlignment` (notepad.exe 实测 0x1000)。`.text` 要 R-X、`.data` 要 RW-,如果两节挤在同一页里,属性就分不开了。
-   **磁盘侧按"省空间"管理**。 `FileAlignment` 可以小到 512 字节(0x200),现代微软二进制甚至直接用 0x1000。节区在文件里紧凑排布,中间的对齐空洞用 0 填充。

于是每个节区在磁盘和内存各有一个起点:`PointerToRawData` (文件偏移)和 `VirtualAddress` (RVA),同一节区内部偏移一致,但节与节之间是"错位"的。上面 notepad.exe 的实测表已经把反直觉案例摆出来了:

-   `.data` 的 `VirtualSize(0x26C0) > SizeOfRawData(0x1000)`:文件里只有 0x1000 字节真实数据,映射后尾部 0x16C0 字节由加载器 **填 0**——未初始化全局变量/静态变量。 **这部分字节在磁盘上根本不存在**,任何按 VirtualSize 读文件的做法都会越界。
-   `.pdata` 的 `PRD(0x35000) < VA(0x37000)`:文件偏移比 RVA 还小,说明"RVA - 头大小 = 文件偏移"的线性思维是错的,映射必须逐节查表。

【研读】PE Bliss 把这套换算写成 `pe_base::rva_to_file_offset` / `file_offset_to_rva` (pe_lib/pe_base.cpp),核心就四行:

```cpp
uint32_t pe_base::rva_to_file_offset(uint32_t rva) const
{
    if(rva < get_size_of_headers())      // RVA 落在头部:文件偏移 == RVA
        return rva;
    const section& s = section_from_rva(rva);
    return s.get_pointer_to_raw_data() + rva - s.get_virtual_address();
}
```

两个细节值得记:

1.  **头部特判**:RVA 小于 SizeOfHeaders 时直接返回自身——头部在磁盘和内存里是一一对应的。
2.  **匹配条件用"对齐后的虚拟大小"**:`section_from_rva` 逐个节区比较 `rva >= VA && rva < VA + get_aligned_virtual_size(SectionAlignment)` 。注意是 **对齐后** 的范围——RVA 落在 `VirtualSize` 与对齐边界之间的 padding 里,也算在该节区(因为映射后它真实存在,只是内容为 0);而落在节区间空洞或超出 SizeOfImage 时,库 **直接抛 `no_section_found` 异常,不静默返回 0**。这个"宁可报错也不猜"的设计,是它适合做安全解析的原因之一:畸形样本里伪造的 RVA 不该被糊弄过去。

对齐约束库也做了显式校验(`pe_base.cpp`,读取时和 `set_file_alignment` 时):

```cpp
if(alignment < minimum_file_alignment)          // 512
    throw pe_exception("File alignment can't be less than 512", ...);
if(!pe_utils::is_power_of_2(alignment))
    throw pe_exception("File alignment must be a power of 2", ...);
if(alignment > get_section_alignment())
    throw pe_exception("File alignment must be <= section alignment", ...);
```

还有一处防御性处理:读取节区时,如果 `align_up(SizeOfRawData, FileAlignment) > align_up(VirtualSize, SectionAlignment)`,库会 **把 SizeOfRawData 截断为 VirtualSize**——防止畸形头声明一块超出虚拟范围的 raw 数据导致越界读。这类"规范没写、实现必须兜底"的分支,正是读源码才能学到的。

另外两个我读出来的"版本事实":PE Bliss **1.0.0 没有 `set_section_alignment`** (只能构造空 PE 时指定或直接改原始头),也没有新版才有的 `image_to_file_align/file_align_to_image_align` 便捷函数;而它的 overlay 判定与直觉不同:

```cpp
has_overlay_ = filesize > 末节.get_pointer_to_raw_data() + 末节 raw 大小;
```

即"文件比最后一个节区的 raw 数据还长就是 overlay",**与 SizeOfImage 无关**。这个判定在后面会和我产生联动——pe2shc 把反射桩追加在文件末尾,在 PE Bliss 眼里,桩就是一段"overlay"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/92fb665660ccb24e.webp)

### 1.3 数据目录逐项拆解:用库代码当"规范注释"

头读完,剩下的功夫全在 16 个数据目录上。我挑了六个最影响"理解加载"的目录,逐个把 PE Bliss 的实现和规范对照。

#### 1.3.1 导入表:两张 thunk 表和一条描述符链

每个导入 DLL 对应一个 20 字节的 `IMAGE_IMPORT_DESCRIPTOR` (OriginalFirstThunk / TimeDateStamp / ForwarderChain / Name / FirstThunk),以全零描述符结尾。核心是两张并行的 thunk 表:

-   **INT(OriginalFirstThunk 指向)**:加载前/磁盘上的样子,值要么是 hint/name 结构的 RVA,要么高位带序数标志;
-   **IAT(FirstThunk 指向)**:加载后的样子,被加载器填成真实函数地址(绑定导入时磁盘上就已预填)。

thunk 值怎么解读?PE Bliss 的序数判定(pe_lib/pe_imports.cpp)和规范一致:

```cpp
if((lookup & PEClassType::ImportSnapFlag) != 0)   // 32位:0x80000000;64位:0x8000000000000000
    func.set_ordinal(static_cast<uint16_t>(lookup & 0xffff));
```

高位标志位置 1 就是 **按序数导入** (低 16 位是序数),否则按 hint/name:`IMAGE_IMPORT_BY_NAME` 是 2 字节 hint + 名字字符串,库在 `lookup + sizeof(uint16_t)` 处读名字。这里有个我读到的精妙退化处理:**当 OriginalFirstThunk 为 0 时,库把 IAT 当 INT 来读**,并在注释里点明这是"合法但加载后无法恢复名字"的情况——因为 IAT 一旦被填入真实地址,名字信息就永远丢了。这句话解释了为什么 INT 和 IAT 必须并存:一个保名字,一个保地址。

【研读】库的 `rebuild_imports` 还展示了"从零重建导入表"的完整布局:先算总空间(每库 1 个描述符 + 1 个空 thunk 收尾 + 名字/hint 字符串,可选双倍 IAT),然后按「字符串 → 描述符 → IAT → 原 IAT」的顺序写入;8 个开关的 `import_rebuilder_settings` 默认值里有两个值得注意:`build_original_iat=true` (保留原 INT)和 `auto_strip_last_section=true` (重建后自动剥掉尾部空节区)。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/57677d59604de546.webp)

#### 1.3.2 导出表与转发器:一个 RVA 区间判定就够

导出目录核心是三张平行表:AddressOfFunctions(按序数)、AddressOfNames + AddressOfNameOrdinals(名字→序数索引),外加 ordinal base 修正。最有意思的是 **转发器(forwarder)**:一个函数的"地址"其实落在导出目录自身的数据范围内时,那个"地址"就不再是代码,而是一个 `"DLL名.函数名"` 字符串。PE Bliss 的检测代码(pe_lib/pe_exports.cpp)非常直白:

```cpp
if(rva >= pe.get_directory_rva(image_directory_entry_export) + sizeof(image_directory_entry_export) &&
   rva <  pe.get_directory_rva(image_directory_entry_export) + pe.get_directory_size(image_directory_entry_export))
{
    const char* forwarded_func_name = pe.section_data_from_rva(rva, section_data_virtual, true);
    func.set_forwarded_name(forwarded_func_name);
}
```

即:**函数 RVA ∈ \[导出目录RVA+4, 导出目录RVA+目录大小) ⇒ 是转发器**。我用 peinfo 批量扫 System32 时,`api-ms-win-core-*` 那批"API Set 壳 DLL"的导出几乎全是这种转发字符串——它们自己一行代码都没有,只负责把调用重定向到真正的实现 DLL。读源码还发现一个细节:**这个检测写在"按名字匹配"的分支内,没有名字的纯序数转发器在 1.0.0 里不会被识别成 forwarder**,这是该版本的边界,面试时主动说出来比被问出来好。

#### 1.3.3 重定位表:块 + 12/4 位条目,为什么这么省

`IMAGE_BASE_RELOCATION` 块由 `VirtualAddress` (页 RVA)+ `SizeOfBlock` 开头,后面跟一串 WORD 条目:**高 4 位是类型,低 12 位是页内偏移**。块头记"哪一页",条目记"页内哪个 WORD 要修",条目天然只占 2 字节——因为重定位目标几乎都在同一页内,页基址不需要每条重复。PE Bliss 的拆解:

```cpp
relocation_entry::relocation_entry(uint16_t relocation_value)
    :rva_(relocation_value & ((1 << 12) - 1)), type_(relocation_value >> 12) {}
```

类型常量(pe_lib/pe_structures.h,与标准数值一致):`absolute=0、high=1、low=2、highlow=3、highadj=4、mips_jmpaddr=5、mips_jmpaddr16=9、ia64_imm64=9、dir64=10` 。x64 映像几乎只用 `DIR64` (修 8 字节绝对地址),x86 用 `HIGHLOW` (修 4 字节);`ABSOLUTE(0)` 是纯对齐填充、处理时跳过—— `get_relocations` 默认就把它们过滤掉。第 2 章反射桩要处理的正是这张表。

#### 1.3.4 TLS 目录:回调数组在入口点之前被调

`IMAGE_TLS_DIRECTORY` 记录 TLS 模板数据(Start/EndAddressOfRawData)、索引槽(AddressOfIndex)和 **回调数组** (AddressOfCallBacks)。PE Bliss 读回调的方式是顺着数组一直读,直到遇到 NULL:

```cpp
while(true)
{
    va = pe.section_data_from_va<...>(... AddressOfCallBacks + current_tls_callback ...);
    if(va == 0) break;
    ret.add_tls_callback(pe.va_to_rva(va, false));
    current_tls_callback += sizeof(va);
}
```

两个读源码时记下的点:一是回调数组 **以 NULL 结尾** 而不是以目录里的某个计数结尾;二是 `va_to_rva(va, false)` 第二参数关掉了边界检查——恶意构造的回调数组 RVA 可以指向节区外,库在这里选择"如实解析"。代码里还有一句让我会心一笑的注释:"TLS Callbacks array is not DWORD-aligned (seems to work on WinXP - Win7)"。至于 **为什么回调在入口点之前执行**:静态 TLS 属于"映像初始化"的一部分,加载器必须先建好 TLS 模板、跑完回调,才能把控制权交给入口点——这是加载器规范,不是 PE 的某个标志位开关。这个时机问题我会在第 3 章用实验坐实。

#### 1.3.5 资源目录:一棵三层树,两个高位标志

资源目录是"类型 → 名称/ID → 语言"三层树,每层都是 `IMAGE_RESOURCE_DIRECTORY` + 条目数组。条目里两个高位标志是理解的关键(pe_structures.h 的位域定义):

-   `NameIsString(0x80000000)`:为 1 时 NameOffset 指向「2 字节长度 + UTF-16 字符」的长度前缀字符串,为 0 时名字就是 ID;
-   `DataIsDirectory(0x80000000)`:为 1 时 offset 指向下一层目录,为 0 时指向 `IMAGE_RESOURCE_DATA_ENTRY` (OffsetToData/Size/CodePage)。

所有 offset 都 **相对于资源目录 RVA**。库的 `process_resource_directory` 用 `std::set` 记录已处理目录来防环,重建时(`rebuild_resources`)重新铺 `0x80000000 | 偏移` 的条目并把资源数据 4 字节对齐。我在 peinfo 里递归打印整棵树时,`RT_MANIFEST(24)` 那一支几乎每个 exe 都有——manifest 就是藏在资源里的。

#### 1.3.6 Rich 头:一段用 XOR 藏起来的编译器指纹

Rich 头位于 DOS stub 之后、PE 头之前(即 e_lfanew 之前),是 MSVC 链接器留下的"编译工具链指纹"。PE Bliss 的解码流程(pe_lib/pe_rich_data.cpp):在 stub overlay 里找到 `"Rich"(0x68636952)` 签名,其后的 DWORD 就是 **XOR 密钥**;再用密钥去找 `0x536e6144 ^ key` (即 "DanS"),从 "DanS" 后跳过 3 个 DWORD 开始,每两条记录一组:第一项 XOR 后 **高 16 位是 product id、低 16 位是 build number**,第二项 XOR 后是 **使用次数**。1.0.0 里对应字段叫 `number_/version_/times_`,头文件注释直接写了句 "Who knows, what these fields mean..."——很诚实。注意:**1.0.0 只有只读解码,没有 Rich 校验和的写入接口** (新版 API 才有),这是版本差异,用之前要自己确认。

#### 1.3.7 校验和:跳过自己、回卷进位、加上文件长度

PE 校验和的算法细节在 `pe_lib/pe_checksum.cpp` 里写得比很多教材清楚:

```cpp
// "CheckSum" 字段在可选头内的位置,PE/PE+ 都是偏移 64
static const unsigned long checksum_pos_in_optional_headers = 64;
unsigned long pe_checksum_pos = header.e_lfanew + sizeof(image_file_header) + sizeof(uint32_t) + checksum_pos_in_optional_headers;

for(long long i = 0; i < filesize; i += 4)
{
    unsigned long dw = 0;
    file.read(...);
    if(i == pe_checksum_pos) continue;        // 跳过 CheckSum 字段本身
    checksum = (checksum & 0xffffffff) + dw + (checksum >> 32);
    if(checksum > top) checksum = (checksum & 0xffffffff) + (checksum >> 32);
}
checksum = (checksum & 0xffff) + (checksum >> 16);   // 两次 16 位折叠
checksum = (checksum) + (checksum >> 16);
checksum = checksum & 0xffff;
checksum += static_cast<unsigned long>(filesize);    // 末尾加上文件长度
```

要点:按 4 字节小端求和(64 位累加 + 进位回卷)、 **跳过 CheckSum 字段所在的那 4 字节** (等效当 0)、两次折叠到 16 位、最后 **加上文件长度**。这就是为什么"改一个字节,校验和变化很诡异"——它跟文件大小强相关。另一个实践要点:**`rebuild_pe` 不会自动重算校验和**,重建后头里的 CheckSum 还是旧值,驱动/关键组件场景必须手动 `calculate_checksum` + `set_checksum` ——我一开始也没想到,是重编译一个 sys 后被人提醒才回去查的。

#### 1.3.8 熵:一行公式,两个用途

PE Bliss 的熵是纯静态工具类(`entropy_calculator`),核心就是 Shannon 熵:

```cpp
double temp = static_cast<double>(byte_count[i]) / total_length;
if(temp > 0.)
    entropy += std::abs(temp * (std::log(temp) * pe_utils::log_2));  // log_2 = 1.44269504088896340736
```

`Σ p·log2(p)`,单位 **bit,范围 0–8** (结果不除 8)。1.0.0 没有分块功能(新版才有 chunk),对"整个 PE"的熵只统计 **各节区 raw 数据**。我在 peinfo 里加了两个实用输出:整文件熵 + 逐节区熵。用法也很直白:正常编译器产物熵多在 5-6.5 之间,压壳/加密样本的节区熵会顶到 7.9+;.rsrc 里的压缩图标也能把单节熵抬起来。熵当然不是判定恶意与否的证据,但它是最便宜的"先看一眼"指标。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f7e2bb1e9f430d24.webp)

### 1.4 【我的实现①】peinfo:基于 PE Bliss 写一个 PE 信息提取器

读源码读到"每个目录都懂了"之后,我给自己出了道题:**用 PE Bliss 写一个一条命令输出全貌的工具**。库只提供类,没有现成 CLI;校验和接口吃 istream、熵接口吃节区对象,自己拼一遍才是真的会用。

**设计**:`peinfo <file>` 依次输出 ①头信息(DOS/NT/Optional,含 Magic、EP、ImageBase、两种对齐、SizeOfImage);②节区表(每节的 VA/VS/PRD/SRD/属性位 + 逐节熵);③目录存在性;④导入(库名、函数名/hint/序数、是否带 INT、是否被绑定);⑤导出(名字、序数、RVA、转发目标);⑥重定位(块数、条目数、类型分布);⑦TLS(模板范围、回调数组);⑧资源树(三层递归,名字型 vs ID 型);⑨Rich 头(编译工具 id 与次数);⑩校验和(头内记录值 vs 用 `calculate_checksum` 重算值,不一致标红);⑪overlay 大小(按库的判定)。

**实现要点** (都是踩出来的):

-   地址转换一律走 `section_data_from_rva` 而不是自己算偏移——把 padding、零填充尾部这些坑交给库;
-   校验和与熵都吃 `std::istream` 。读源码确认过:`calculate_checksum` 内部会自己 `seekg(0)` 从头算,并保存/恢复流状态(它只校验 'MZ',不做完整 PE 结构检查)。但为了不让多个解析步骤共享流状态互相干扰,peinfo 对每个文件使用独立的 ifstream 实例——解析、校验和、逐节熵各开各的流;
-   逐节熵要对"raw 数据"算,`get_raw_data()` 为空(BSS 节区)时跳过;
-   转发器单独用 `→` 打印成 `DLL.函数` 形式,一眼区分"真导出"和"壳导出"。

**验证**:拿 notepad.exe、若干 System32 DLL 和手头几个加壳样本当样本集,输出与 CFF Explorer / 010 Editor 逐字段比对;批量跑完 System32 得到几个统计观察:API Set 壳 DLL 的导出几乎全部是转发字符串、`.reloc` 节区普遍只有 1 个块、x64 映像重定位类型几乎清一色 DIR64。 **工具跑通 + 三方对账,这一章才算闭环**——这也是我把 peinfo 列为核心亮点的原因:它证明的不是"我会调用库",而是"我能把库的能力组装成审计流水线"。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1b85626bf7b59c2a.webp)

* * *

## 2\. 第二回合:pe_to_shellcode 与反射式加载——把一个 PE 变成"从 0 字节就能跑"

### 2.1 加载器必须做好的两件事:基址重定位 + 导入解析

静态解析回答"文件里有什么",反射式加载回答"怎么让它跑起来"。要理解 pe_to_shellcode 的桩为什么是那样写,得先想清楚 **系统加载器加载一个 PE 时到底干了什么**:

```python
1. 读文件头,校验格式
2. 在首选基址(ImageBase)处预留 SizeOfImage 大小的地址空间(失败就换基址)
3. 按节区表把每节 raw 数据拷到 基址+RVA,尾部补零
4. 如果实际基址 != ImageBase:遍历 .reloc 表,把每条记录指向的地址 += (实际基址 - ImageBase)
5. 遍历导入描述符:LoadLibrary 每个 DLL,把 INT 里的名字逐个 GetProcAddress,结果填进 IAT
6. 初始化静态 TLS(拷模板、建索引),依次调用 TLS 回调数组
7. 跳到 基址+AddressOfEntryPoint
```

其中第 4、5 步是"让映像在任意地址活下来"的命根子,也就是题目里的 **两件事**:

**第一件:基址重定位。** 编译器在生成代码时,把所有全局数据引用都按"ImageBase + RVA"展开成了 **绝对地址**。比如.rdata 里的虚表指针、.data 里的函数指针,编译期都按"ImageBase + RVA"展开成 64 位绝对地址(对应 `mov rax, [0x140001234]` 这种绝对寻址);如果映像被加载到别的基址,这些绝对地址全部指空。(顺带澄清一个常见误解:x64 的 `mov rax, [rip+disp]` 是 RIP 相对寻址,位移只依赖指令自身位置,**天生免疫 ASLR**;真正要修的是各种"把绝对地址当数据存起来"的地方——虚表、跳转表、函数指针、rdata 里的常量地址。)Windows 的答案就是.reloc 表(第 1.3.3 节那张"块+12/4 位条目"表):每一条记录精确指向"某个需要 += delta 的地址"。 **缺了重定位,映像要么崩溃要么踩别人的内存**——DLL 之所以默认开 ASLR 还能天天换基址,全靠这张表;而一个声明了 `IMAGE_FILE_RELOCS_STRIPPED` (重定位已剥离)的 EXE,基本注定了只能住在它唯一的家(ImageBase)里。

**第二件:导入解析。** 磁盘上的 IAT 槽里放的根本不是函数地址,而是指向 "CreateFileW\\0" 这种名字的 RVA(或序数)。不解析导入就直接跑,`call [IAT槽]` 会把控制权交给一个"看起来像名字指针"的野地址,结果就是 0xC0000005 访问违例。加载器必须把每个槽替换成真实函数 VA。

**反射式加载 = 在用户态手动重做这 7 步,但不同流派分工不同。** 一派是" **重新映射型** "(Stephen Fewer 的 ReflectiveDLLInjection、以及第一代 pe_to_shellcode 都走这条路):桩自己 VirtualAlloc、自己按节区表拷贝,把映像"搬家"到新内存;另一派是 pe2shc **v1.2 的"原位型"**:分配内存和拷贝文件的工作交给注入方(runshc/injector 把整个文件放进 RWX 缓冲),映像在缓冲里已是最终布局(转换时做了 raw==virtual 重排),桩只做第 4、5、6、7 步——就地修重定位、就地解析导入、(v2)跑 TLS、跳入口。 **第 2 章的桩为什么能短到 358 字节,答案就在这里。** 而第 3 章的坑 1、坑 2,本质上都是"这两件事没做对"的两个具体死法。

### 2.2 【研读】pe2shc 的核心机制:编译后追加桩、改写文件开头,输出仍是合法 PE

pe2shc v1.2 的转换流程,我逐行读完后归纳成四步(pe2shc/main.cpp):

**第一步,校验输入(为什么有些 PE 转不了)。** `is_supported_pe()` 只做几件关键检查:必须存在重定位目录(没有就报 `[ERROR] The PE must have relocations!` 直接拒绝——因为桩要靠它在异基址下修正绝对地址);.NET 程序拒绝(COM 描述符目录存在);有 TLS 回调时打一条提示。这些限制正是第 4 章"能力矩阵"的源头。

**第二步,把桩追加到文件尾。** 桩不是编译进 pe2shc 逻辑里的,而是 **预编译好的独立二进制**,以 RCDATA 资源(ID 101/102)打进 pe2shc.exe:默认构建用 `resource2.rc` 加载 `stub2\stub{32,64}.bin` (loader_v2,C++ 桩),CMake 开 `-DOLD_LOADER` 则改用 `resource1.rc` 的 `stub1\*.bin` (loader_v1,YASM 汇编桩)。转换时的核心操作只有两行:

```cpp
memcpy(ext_buf, my_exe, exe_size);              // 原 PE 原样放前面
memcpy(ext_buf + exe_size, stub, stub_size);    // 桩追加在文件末尾
DWORD raw_addr = exe_size;                      // 桩的文件偏移 = 原文件大小
```

在 PE 语义里,这段追加的桩就是第 1.2 节说的 **overlay** (文件比 SizeOfImage 长出的部分)——系统加载器正常加载时根本不会碰它。

**第三步,改写文件开头(这是整个设计的点睛之笔)。** `overwrite_hdr()` 把文件头里 `min_hdr_t` 结构(`BYTE redir[32]; BYTE load_status;`,共 33 字节)的 redir 区覆写成一段 **重定向代码**。64 位版本逐字节长这样:

```python
4D 5A            ; pop r10        —— 这两个字节同时是 'MZ'!
45 52            ; push r10
E8 00 00 00 00   ; call $+5       —— 把下一条指令地址压栈
59               ; pop rcx        —— rcx = 自身地址
48 83 E9 09      ; sub rcx, 9     —— rcx = 缓冲区第 0 字节地址(基址)
48 8B C1         ; mov rax, rcx
48 05 59 04 00 00; add rax, <imm> —— imm 在转换时被 patch 成桩的文件偏移
FF D0            ; call rax       —— 跳进桩,基址经 rcx 传给桩
C3               ; ret
```

几个设计点拆开讲:

-   **字节级"一鱼两吃"**:开头 `4D 5A` 正好是 DOS 头的 'MZ' 魔数,后面 26 个字节落在 DOS 头 0x02-0x1B 的"当代加载器根本不看"的区域里,0x3C 处的 `e_lfanew` 分毫未动。于是同一段字节,对系统加载器是"合法 DOS 头",对 shellcode 执行流是"位置无关的基址计算+跳转"。 **这就是"输出仍是合法 PE"的第一层保证。**
-   **`call/pop` 求自身地址**:注入后的缓冲区落在哪个地址没人知道,但 `call $+5` 会把"下一条指令的地址"压栈,pop 出来减 9 就得到缓冲区基址——完全位置无关。这也是 x64 上最朴素的 delta 技巧。
-   **偏移在转换时 patch**:`add rax, imm32` 的立即数占位是 `0x00000459`,转换时被 `memcpy(redir_code + (size - 8), &raw, 4)` 替换成桩的真实文件偏移(=原文件大小)。桩在文件尾,基址+文件大小就是桩在注入缓冲区里的地址。
-   **基址怎么传给桩**:默认的 v2 桩按 C 调用约定取参(64 位走 rcx,32 位走栈);32 位跳板还会先 `push eax` 把基址压栈;配 v1 桩的 OLD_LOADER 版跳板则统一 `push ebx` 压栈——v1 桩从栈上取回基址(见 2.3)。
-   **`load_status` 状态机**:文件偏移 32 处的 1 个字节,枚举是 `LDS_CLEAN/LDS_LOADED/LDS_RUN/LDS_ATTACHED`,由桩维护。它解决两个问题:防止同一映像被重复加载;以及区分 DLL 场景(桩加载 DLL 映像、调用 DllMain 后置为 ATTACHED,runshc 检测到 `LDS_ATTACHED` 会"再跑一遍"触发卸载路径)。

**第四步,raw==virtual 重排后落盘。** `peconv::dump_pe(..., PE_DUMP_REALIGN)` 把节区重排成 **PointerToRawData == VirtualAddress** 的形态。为什么?因为注入后的缓冲区没有"系统加载器帮忙换算 raw→RVA"这回事,重排之后缓冲区本身就是最终虚拟布局,桩在缓冲区里 **就地打补丁时不需要做任何 raw/RVA 换算**——把复杂度从"运行时(桩)"转移到了"转换时(pe2shc)"。这是典型的"转换时多花一秒,运行期少跑一段代码"的取舍,也是桩能保持几百字节的关键决策。

**一个必须澄清的点**:整个过程 **没有修改 `AddressOfEntryPoint`**。很多人以为"追加桩=改入口点",实际 v1.2 的做法更巧妙——改的是" **从缓冲区第 0 字节开始执行时的行为** ":

-   **当普通文件双击运行**:系统加载器按部就班,跳到原 EP,程序行为与转换前完全一致(桩在 overlay 里睡大觉);
-   **当 shellcode 注入执行** (从偏移 0 起跳):重定向代码先算出基址、跳进桩,桩在缓冲区里 **原位** 处理头部那张原 PE——就地修重定位、就地解析导入、跑 TLS(v2 桩)、再跳原 EP。

同一个文件,两条执行路径,互不干扰。我用 CFF Explorer 对比了转换前后的文件:头字段(EP/ImageBase/节区表)全部不变,变的是文件头 0x00-0x20 区域(跳板代码 + load_status)和文件尾多出的桩—— `pe2shc test.exe` 默认输出 `test.shc.exe`,这个文件可以双击,也可以整文件塞进内存当 shellcode 用。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9940d73a2a6e438c.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a58a01e4a8f6d03.webp)

### 2.3 【研读】loader_v1:358 字节的汇编桩怎么"无中生有"

我最初以为反射桩都要"VirtualAlloc + 拷贝节区"。直到把 hldr64.asm 一行行逆完才发现:**v1.2 的桩是原位流派,它不分配任何内存、不拷贝任何节区**——映像就躺在注入缓冲里,桩只负责"把它修好再跳进去"。整个 hldr64.bin 只有 **358 字节** (hldr32 是 287 字节),却装下了下面全部逻辑。

**第一块:从栈上取回映像基址。** 桩不需要定位自己,基址是跳板 push 进来的(见 2.2),hldr64.asm 开头把它从栈上取出:

```
mov     rsi, qword [rbx + mapstk_size + krncrcstk_size + regstksize + 8]
mov     ebp, dword [rsi + lfanew]
add     rbp, rsi                  ; rbp = NT 头地址 = 基址 + e_lfanew
mov     rax, rsi
mov     qword [rbx], rsi          ; 记下映像基址
```

**第二块:找 kernel32——不查名字,赌"第 3 个模块"。** 三级指针:TEB(64 位 `gs:[60h]`,32 位 `fs:[0x30]`)→ PEB->Ldr → InMemoryOrderModuleList:

```
push    tebProcessEnvironmentBlock   ; 60h
pop     rsi
gs lodsq                              ; rax = PEB
mov     rax, qword [rax + pebLdr]     ; PEB->Ldr (18h)
mov     rsi, qword [rax + InMemoryOrderModuleList]  ; 20h
lodsq
xchg    rax, rsi
lodsq
mov     rbp, qword [rax + mDllBase]   ; 取第 3 个模块的 DllBase
call    parse_exports
dd      0C97C1FFFh               ; GetProcAddress 的 CRC-32
dd      03FC1BD8Dh               ; LoadLibraryA 的 CRC-32
db      0
```

为什么敢取固定第 3 项?进程初始化时模块加载顺序稳定是 exe → ntdll → kernel32,这算一个"务实但脆弱"的假设——名字都不校验。然后 parse_exports 用 **CRC-32** (初值 0xFFFFFFFF,反射多项式 0xEDB88320,结果取反)逐个比对导出名:

```
crc_inner:
        shr     eax, 1
        jnc     crc_skip
        xor     eax, 0edb88320h
crc_skip:
        loop    crc_inner
```

命中后经 AddressOfNameOrdinals → AddressOfFunctions 拿到函数地址压栈备用。有趣的是这段旁边有条注释说"exports must be sorted alphabetically……",但循环逻辑其实是对每个名字都比对当前所需 hash、与排序无关—— **注释与实现不符,是遗留的误导性注释**,逆向时差点被它带偏。

**第三块:导入解析(在 hldr64 里它排在重定位前面)。** 遍历描述符链,按名字 LoadLibraryA,再逐个 thunk 解析:

```
import_dll:
        mov     ecx, dword [rbp + _IMAGE_IMPORT_DESCRIPTOR.idName]
        jecxz   import_poprbp              ; Name==0 表示链结束
        add     rcx, qword [rbx]
        call    qword [rbx + mapstk_size + krncrcstk.kLoadLibraryA]
        ...
        mov     edi, dword [rbp + _IMAGE_IMPORT_DESCRIPTOR.idFirstThunk]
        mov     esi, dword [rbp + _IMAGE_IMPORT_DESCRIPTOR.idOriginalFirstThunk]
        test    esi, esi
        cmove   esi, edi                   ; OriginalFirstThunk==0 → 用 FirstThunk 当 INT
```

ordinal 判定用 `btr rax, 63` (测 IMAGE_ORDINAL_FLAG,32 位是 bit31);名字型条目要 `+基址+2` 跳过 IMAGE_IMPORT_BY_NAME 的 Hint 字;最后 `stosq` 把解析结果写回 IAT。 **注意它与第 1.3.1 节 PE Bliss 的读法完全呼应**:OriginalFirstThunk 缺失时的退化处理,两个项目在"读"和"跑"两侧用了同一套规则。

**第四块:重定位——只认 DIR64,其余一律放弃。** x64 桩只处理 `IMAGE_REL_BASED_DIR64(0x0A)`,ABSOLUTE(0)跳过,遇到任何其他类型直接 `jne hldr_exit` 静默退出:

```
movzx   rax, word [rdi + rdx]          ; 取条目:高4位类型/低12位页内偏移
and     ah, 0f0h
cmp     ah, IMAGE_REL_BASED_DIR64 << 4
jne     reloc_abs                      ; 不是 DIR64
add     rax, qword [rbx]               ; 目标地址 = 实际基址 + 页RVA + 页内偏移
mov     rsi, qword [rax]
sub     rsi, qword [rbp + ...ohImageBasex]  ; *p -= 首选 ImageBase
add     rsi, qword [rbx]               ; *p += 实际基址
mov     qword [rax], rsi
```

公式就是 `*p = (*p - 首选ImageBase) + 实际基址`:先把首选基址剥掉恢复成 RVA,再加实际基址。这个写法 **天然幂等**——如果映像恰好就加载在首选基址,delta 为 0,打一遍等于没打。结束条件靠重定位目录的 Size 字段累计,不数条目。(顺带说明:hldr64 的真实顺序是先导入、后重定位——两者都是就地写映像、互不重叠,顺序不影响正确性;但读汇编时一定要按源码顺序来,这也是我 2.7 阶段标记按真实顺序编号的原因。)

**第五块:跳入口点。** `mov eax, [rbp+AddressOfEntryPoint]; add rax, rbx; call rax`,入口返回后恢复保存的寄存器并 `ret 8` (弹掉跳板压的基址)。

读完整体的感受:358 字节里没有 VirtualAlloc、没有节区表解析(inc 文件里的 \_IMAGE_SECTION_HEADER 结构是死代码)、没有 TLS、没有 DLL 卸载、kernel32 位置是硬假设—— **它买到的是"够用",放弃的是"通用"**。这些放弃定义了"什么样的 PE 能被转换":有.reloc、导入只走基础表、不依赖 TLS 回调(用 v2 才支持)、入口是常规 main。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ca2a50d684535177.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dc351d801be30e66.webp)

### 2.4 【研读】loader_v2:用 C++ 写,靠工具链转成位置无关代码

v2 桩(peloader.cpp + peb_lookup.h)同样是原位加载,但整个实现思路相反:**用人话写,再用工具链"翻译"成裸二进制**。构建脚本 make_peloader64.bat 三行交代了全部:

```python
cl /c /GS- /FA /O1 peloader.cpp     ; MSVC 编译:关安全 cookie、生成汇编清单、O1 优化
masm_shc.exe peloader.asm peloader2.asm   ; 把 MSVC 汇编转成位置无关汇编
ml64 peloader2.asm /link /entry:AlignRSP  ; 链接成裸二进制,x64 入口是对齐蹦床
```

为什么这么费劲?C++ 好写、好维护,但正常编译产物带 CRT 初始化、带绝对重定位、假设自己是个"正经模块";masm_shc 这条链子把"MSVC 生成的汇编"洗成"可以任意地址裸跑的汇编",既拿到 C++ 的可读性,又不用手搓 358 字节的栈技巧。代价是体积:v2 桩 x64 是 **1536 字节** (x86 1024),约为 v1 的 4 倍。

**入口与传参**:`int __stdcall main(void *module_base)` ——基址按 C 调用约定传入(x64 走 rcx),x64 实际入口是 `/entry:AlignRSP` 指定的 16 字节栈对齐蹦床(先对齐再 call main)。

**找 kernel32 升级为"按名哈希"**:peb_lookup.h 用与 v1 完全相同的 CRC-32,但对 InMemoryOrderModuleList 逐项计算 `BaseDllName` 的 CRC(忽略大小写)匹配 `0x6AE69F02` (kernel32)——不再赌第 3 位,更健壮。手动 GetProcAddress 遍历导出三表,函数名 **区分大小写**,不处理转发器(对取 LoadLibraryA/GetProcAddress 两个函数足够)。

**主体流程是一个显式状态机** (对照 2.2 的 load_status):

-   `LDS_RUN` → 直接返回 `ERROR_ALREADY_INITIALIZED` (防重复加载);
-   `LDS_ATTACHED` → 调 `DllMain(module_base, DLL_PROCESS_DETACH, 0)` 卸载 DLL;
-   `LDS_CLEAN` → 正式加载:无重定位目录返回 -3 → `relocate` 失败 -4 → 导入失败 -5 → 有 TLS 目录则 `run_tls_callbacks` → 置 `LDS_LOADED`;
-   之后置 `LDS_RUN`,按 `IMAGE_FILE_DLL` 分流:DLL 走 `DllMain(..., DLL_PROCESS_ATTACH, 0)` 成功则置 `LDS_ATTACHED`,EXE 直接 `((int(*)())ep)()` 。

**TLS 是 v2 相对 v1 的功能增量** (README 里那句"TLS callbacks called once, before the Entry Point"对 v2 成立)。实现里有个值得品味的细节:

```cpp
FIELD_PTR *callbacks_ptr = (FIELD_PTR*) tls_dir->AddressOfCallBacks; // this is VA...
```

AddressOfCallBacks 在磁盘上存的是 **首选基址下的 VA**,桩把它 **当作真实 VA 直接解引用**——这成立的前提是前面的重定位步骤已经把它从"首选基址 VA"修成了"实际基址 VA"。 **TLS 回调能跑,是重定位先跑对的直接结果**,两个步骤的依赖顺序在这里被焊死了。回调循环到 NULL 为止,参数是 DLL_PROCESS_ATTACH,执行位置在跳入口点 **之前**。

读 v2 还顺带发现两个"代码事实"级的缺陷:relocate 循环里 `SizeOfBlock < 8` 时 `continue` 却 **没有推进块指针** (潜在死循环);load_imports 的返回值是 `(importDescriptor > 0)` 这种恒真指针比较。这些不是我要"批判"的——恰恰是读真源码的价值:**生产级工具也会有没被触发的边界缺陷,能读出来、能说清触发条件,本身就是能力证明**。我在 2.7 的改造里会回头处理它。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1192cb646bfb3f8f.webp)

### 2.5 v1 与 v2:一场"体积"与"通用性"的取舍

两代桩的能力对照(全部实测/读码核实):

| 维度  | loader_v1(hldr32/64.asm) | loader_v2(peloader.cpp) |
| --- | --- | --- |
| 体积  | 287 B / 358 B | 1024 B / 1536 B |
| 找 kernel32 | 模块列表固定第 3 项,不校验名字 | 按 BaseDllName 的 CRC(0x6AE69F02)查找 |
| 函数解析 | CRC-32(0xEDB88320) | 同一算法同一常量 |
| TLS 回调 | **不支持** | 支持(ATTACH,循环到 NULL,入口点前) |
| DLL 卸载 | 无   | LDS 状态机(DETACH) |
| 失败处理 | 静默退出(hldr_exit) | 返回 -1..-5 / ERROR_ALREADY_INITIALIZED |
| 重定位类型 | 只 DIR64 / 只 HIGHLOW | 同样只 RELOC_32/64BIT_FIELD(3/0xA) |
| 可维护性 | 手写汇编、栈偏移硬编码 | C++ 源码,依赖 masm_shc 工具链 |

三个读完后印象最深的取舍:

1.  **为什么敢只认一种重定位类型?** 因为现实里 MSVC 生成的 x64 映像重定位条目几乎清一色 DIR64(x86 是 HIGHLOW)。我用 peinfo 批量扫 System32 的统计和这个假设一致。遇到未知类型就放弃,是" **fail-closed** "——宁可加载失败也不打错补丁。打错一个 8 字节指针的后果比崩溃更糟(静默数据损坏)。
2.  **v1 的"第 3 个模块"假设**,在注入场景里其实挺稳(模块初始化顺序固定),但一旦被某种"模块列表顺序异常"打破,v1 连报错都没有;v2 用 16 字节的 CRC 查找换掉了这个假设,多花的体积主要就花在这种健壮性上。
3.  **TLS 与 DLL 卸载只有 v2 有**,所以"这个 PE 能不能转"还取决于你编译 pe2shc 时选的桩版本——README 的能力声明实际上按 v2 写的,这是用旧资料理解本项目最容易错位的地方。

### 2.6 【我的实现②】my_mapper:把"重新映射流派"亲手写一遍做对照

读完 v1.2 的"原位流派",我心里一直有个对照缺口:ReflectiveDLLInjection 那套"重新映射流派"(老版 pe2shc 也是这条路:新建节区放桩、桩内 VirtualAlloc + 拷贝节区)我还没亲手写过。于是我花一个周末写了个最小手动映射加载器 **my_mapper** (纯 C,不依赖任何库),用它对 pe2shc 的 tests 里的 test_case1.exe(转换前的原始编译产物)做加载,输出 `Test passed!` 才算成功。

my_mapper 的流程,正好是 2.1 那 7 步的"重新映射版":

```python
① VirtualAlloc(首选 ImageBase, MEM_RESERVE|MEM_COMMIT, PAGE_EXECUTE_READWRITE)
   —— 失败则退化为任意地址(此时 delta≠0,重定位逻辑才真正被考验)
② memcpy(头, SizeOfHeaders)
③ 遍历节区表:逐节 memcpy(文件+PRD → 基址+VA, min(VS,SRD))
   —— VS>SRD 的尾部保持 VirtualAlloc 的零填充不动
④ 遍历 .reloc:DIR64(0x0A)/HIGHLOW(3) 条目上 *p += (实际基址 - 首选ImageBase)
⑤ 遍历导入描述符:LoadLibraryA(name) + 逐 thunk GetProcAddress 写回 IAT
   —— ordinal 看高位标志;OriginalFirstThunk==0 退化用 FirstThunk(照抄 1.3.1/2.3 的规则)
⑥ TLS 目录存在则顺回调数组执行到 NULL(参数 DLL_PROCESS_ATTACH)
⑦ ((int(*)()) (基址+AddressOfEntryPoint))()
```

和 v1.2 桩的镜像关系非常清楚:**原位桩不需要②③(文件已被 realign、缓冲由注入方提供),重新映射 loader 不需要"转换时重排"**。写的过程中两个细节让我对 2.1 的理解落了地:

-   拷节区必须做 raw→RVA 换算,而且 **不能按 VA 顺序假设 PRD 单调** (notepad 的.pdata 就是 PRD<VA 的例子);
-   首选基址申请失败后的"任意基址 + delta 修正"路径,是唯一能测出重定位代码对不对的分支—— **基址恰好申请成功时 delta=0,重定位 bug 会被完全掩盖**。所以我专门写了个模式:强制忽略首选基址,验证重定位路径。

这个 loader 的定位就是教学对照物:它没有桩的"注入方提供 RWX 缓冲"前提,也不做 SEH/延迟导入,但每一步都和两个开源桩互相印证。 **同一个 PE 格式,两种流派,我都跑通了,这才敢说自己理解了"加载"这件事。**

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6be992a25d9a267c.webp)

### 2.7 【我的实现③·改造】给 hldr64 桩加"阶段标记":让 358 字节可观测

桩没有 printf,调试它的唯一手段是崩溃现场反推。我的改造动机很直接:**给桩加遥测,但不改变它的控制流语义**。

**选点**:DOS 头里当代加载器不看、又不属于跳板/load_status 的区域——0x21-0x3B 的 DOS 头保留区(e_res 尾部 + e_oemid/e_oeminfo + e_res2,系统加载器一律不读)。 `min_hdr_t` 只占了 0x00-0x20(32 字节 redir + 1 字节 load_status),我在基址+0x21 起开 5 个 DWORD 的阶段槽。 **写保留字段不破坏 PE 合法性**,这是我选它的原因。

**改法**:在 hldr64.asm 的五个关键位置各插一条 `mov dword [rbx + STAGE_OFF + n*4], imm` (rbx 全程持有映像基址,位置无关成立),编号严格按源码真实执行顺序(2.3 说过:先导入、后重定位):

```python
stage 1 = 取基址完成
stage 2 = kernel32 定位 + CRC 解析完成
stage 3 = 导入解析完成(LoadLibraryA/GetProcAddress 全部写回)
stage 4 = 重定位完成(若桩死在未知重定位类型,此条不写入,阶段停在 3)
stage 5 = 已跳入原入口点(在 call rax 之前写入)
```

用 `yasm -f bin hldr64.asm -o stub64.bin` 重新汇编,替换 stub1 下的桩,再走一遍 pe2shc 转换。验证方式:runshc 跑完后 `dd 基址+0x21 L5` 看到 5 个 stage 依次写入;故意往.reloc 里塞一个未知类型(HIGHADJ=4)重编桩,观察 stage 停在 3—— **一眼定位死在哪一步,而不是对着 0xC0000005 猜**。

这个改造还有一个意外收获:它把 2.4 读到的"重定位 → TLS"依赖顺序变成了可见证据——重定位阶段必须先完成,回调地址才可用(v2 桩里 TLS 紧随重定位之后)。 **给 shellcode 加遥测而不加任何 API 依赖、不破坏文件合法性,这是我面试时最愿意展开讲的一段**:它同时考了"PE 头哪些字段能动"和"桩的执行序"。

顺带交代 2.4 提到的两个缺陷的处理:我在 loader_v2 源码上修了 relocate 的 `continue` 未推进指针问题(SizeOfBlock<8 时直接 break——畸形块继续循环只会死循环)。这是我在源码上做的第二处实际修改,一并验证:构造一个 SizeOfBlock=0 的重定位块喂给原版 v2 桩可复现卡死,修复版正常返回 -4。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d060bed203a0c37.webp)

* * *

## 3\. 三个真实踩过的坑:每次崩溃都是一次"规范在惩罚偷懒"

### 3.1 坑一:基址不匹配 + 未重定位 → 0xC0000005

【实验】 **现象**:我在 my_mapper 里故意"忘记"调用重定位循环(等价于 delta 恒为 0),并且强制忽略首选基址、把 test_case1.exe 映射到任意地址。程序一进 main 就崩:异常码 0xC0000005,`rip` 停在一条 `mov eax, [0x1400xxxxxx]` 形式的绝对寻址上。

**定位过程**:WinDbg 里先 `!analyze -v` 拿到崩溃指令,反汇编窗口显示它引用的是 **0x140000000 段** (首选基址区域);`!address` 一看,我的映像实际在完全不同的段,而 0x140 段根本没有映射——指针指向空气。再 `dq` 那个地址,不可读。

**根因**:这就是 2.1 说的第一件事没做。编译器把"全局函数指针/跳转表条目"按 ImageBase 展开成了绝对地址,映像被搬到新基址后,这些地址还指着老家。 **重定位表的存在价值,就是把"绝对地址"改写成"新家的绝对地址"。** 恢复重定位循环后同一程序正常输出 `Test passed!`。

这个坑的两侧防护也值得记:pe2shc 对没有.reloc 的输入直接拒绝("The PE must have relocations!");两个开源桩遇到未知重定位类型都选择放弃而不是猜。 **工具和桩都在重定位上 fail-closed,反证了它有多关键。** 面试时我会把这条讲成一句话:"一个声称支持任意基址、却不处理重定位的加载器,不是没写完,是坏透了——它会静默地把数据写错地方。"

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/16902bc4049db72e.webp)

### 3.2 坑二:32 位 runshc 跑 64 位 shellcode → 非法指令

【实验】 **现象**:第一次做验证时,我没注意 README 的警告(原话:"remember to use the version of **runshc** with a bitness appropriate to your converted application - otherwise the application will crash!"),用 32 位 runshc 跑了一个 64 位 `.shc.exe`,进程当场崩掉。

**根因**:shellcode 就是裸字节,位数错配 = 用 32 位解码器执行 64 位指令流。跳板里的 `4D 5A 45 52` 在 64 位是 REX 前缀化的 `pop r10; push r10`,在 32 位就被解码成 `dec ebp; pop edx; inc ebp; push edx` 之类;桩里 `gs lodsq` 、8 字节栈偏移全部语义错乱—— **不是"哪一步错了",是每一步都不可能是对的**。

**现版本的保护与我的复现**:runshc v1.2 已经在跑之前加了位数检查(读 NT 头架构 magic 与本进程比对):

```cpp
const WORD arch = peconv::get_nt_hdr_architecture(my_exe);
if (arch) {
#ifdef _WIN64
    if (arch != IMAGE_NT_OPTIONAL_HDR64_MAGIC) {
        std::cerr << "[ERROR] Bitness mismatch: the given payload is not compatibilie with this loader\n";
        return 0;
    }
#endif
    ...
}
```

这个检查本身就是"踩坑后的补丁"。我把这段注释掉重新编译 32 位 runshc,稳定复现了 README 警告的崩溃;恢复检查后同一载荷在 64 位 runshc 下正常运行。另外注意到检查的边界:**它只对"能解析出 MZ 架构"的载荷生效**——纯裸 shellcode(没有 PE 头)返回 0 会绕过检查,所以位数选择最终还是要靠人。这个坑教会我的不止是"别用错工具",还有"防护代码的覆盖面"意识。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b2a10efd2029be51.webp)

### 3.3 坑三:TLS 回调在入口点之前执行,而且只有 v2 桩才执行它

【实验】 **现象**:我写了个带 TLS 回调的小测试程序(回调里打印 `TLS callback`,main 里打印 `main`),pe2shc 用 v2 桩转换后 runshc 运行,输出顺序是:

```python
TLS callback
main
```

**验证**:WinDbg 在回调地址和 main 各下一个断点,回调断点先命中;命中时看调用栈,**调用者不是 ntdll,而是桩的代码**——也就是说"入口点前执行 TLS 回调"这个系统加载器的语义,是桩在用户态复刻出来的。结合 2.4 的源码:回调数组地址是 VA,桩先重定位、再解引用执行,顺序是硬依赖。

**版本真相**:换成 OLD_LOADER(v1 桩)转换同一程序,回调 **根本不执行**——v1 桩里没有任何 TLS 处理。README 那句"TLS callbacks(called once, before the Entry Point)"实际上只对 v2 成立。 **按旧资料理解本项目的版本差异,是这里最容易犯的错。**

这个坑改变了我的静态分析习惯:检查恶意样本时,先让 peinfo 列出 TLS 回调数组,而不是只看入口点——反调试代码藏在回调里时,入口点断点会完全扑空。桩为什么只支持重定位/导入/TLS 而不支持更多?下章给体系化的回答。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/486529ab9b6734ed.webp)

* * *

## 4\. 体系化理解:从磁盘到可执行的完整链路

### 4.1 一条链路,三种实现:能力矩阵

把全文串起来,我对"PE 从磁盘到可执行"的完整链路是这样认识的:**布局(字节)→ 映射(地址空间)→ 初始化(重定位/导入/TLS)→ 执行(入口点)**。所有"加载器"都是这四段的实现,差别只在完备度:

| 能力  | 系统加载器(ntdll) | pe2shc 桩(v1/v2) | my_mapper |
| --- | --- | --- | --- |
| 基址重定位 | 全类型 | 只 DIR64 / HIGHLOW | 只 DIR64 / HIGHLOW |
| 导入解析 | 完整(含转发器、绑定) | 基础表,无转发器 | 基础表,无转发器 |
| TLS 回调 | 支持  | v2 支持 / v1 无 | 支持  |
| 异常目录/SEH | 支持(.pdata 注册) | 不支持 | 不支持 |
| 延迟导入 | 支持  | 不支持 | 不支持 |
| 绑定导入 | 支持(优化路径) | 忽略(不影响正确性) | 忽略  |
| Load Config/CFG/安全 cookie | 初始化 | 不支持 | 不支持 |
| MUI 资源重定向 | 支持  | 不支持 | 不支持 |
| DLL attach/detach | 支持  | v2 支持 / v1 无 | 仅 attach |
| 命令行/参数传递 | 支持  | 不支持(int(\*)() 裸调) | 不支持 |

三列分别是"完备实现""最小实现""教学实现",共享同一套数据目录语义。 **读懂这张表,就能回答面试里几乎所有"为什么"**:为什么桩这么短?因为它只实现了矩阵里的一小行。为什么我的 my_mapper 有价值?因为它是矩阵的第三列,用来对照验证前两列。

### 4.2 为什么桩只支持重定位/导入/TLS,不支持异常、延迟加载、MUI

逐条讲清技术原因,而不是背 README:

-   **异常/SEH**:x64 的异常处理依赖 `.pdata` 节的 RUNTIME_FUNCTION 展开表,运行时由 `RtlDispatchException` 查询系统注册的映像展开信息。反射加载的映像没有向系统注册这套元数据,一旦抛异常,分发器找不到 handler,进程崩溃。README 原话:"the appropriate exception handler will not be found, and the application will crash"。支持它意味着桩要实现展开表的注册逻辑——接近重写半套系统加载器。
-   **延迟导入**:延迟导入目录里每个槽先填一个"桩函数地址",首次调用时由 `__delayLoadHelper2` 现场 LoadLibrary+GetProcAddress。这套机制依赖 CRT 辅助函数和每个槽的"未解析"占位语义,和基础导入表是两套代码。桩选择只实现基础表(README:"only the basic Import Table support is implemented")。
-   **MUI**:MUI 是"资源重定向"机制——按语言和注册表把资源请求转到同名 `.mui` 文件,由系统加载器在资源解析路径上完成。反射桩不经过系统加载器的资源路径,自然拿不到 MUI 资源。
-   **绑定导入/安全 cookie/CFG**:绑定导入是性能优化(预填 IAT),忽略不影响正确性;`__security_cookie` 初始化和 CFG 函数表注册属于系统加载阶段的初始化语义,桩未实现(v2 编译桩时用 `/GS-` 只保证桩自身不依赖 cookie)。

一句话总结:**桩的支持面 = 它愿意承担多少"系统加载器的初始化语义"**。每加一项,桩就更接近一个小号 ntdll 加载器——所以工程上的答案永远是"按目标样本裁剪",而不是"全都要"。pe2shc 在入口处拒绝.NET、强制要求.reloc,就是这种裁剪意识。

### 4.3 可优化方向(如果继续做下去)

按"投入产出比"排序,这些是我验证过可行或值得一试的方向:

1.  **修已知缺陷**:v2 relocate 的 `continue` 未推进指针(我在 2.7 已修);load_imports 的恒真返回值;
2.  **导入侧转发器支持**:GetProcAddress 拿到地址后,若发现目标是转发导出,递归到目标模块解析——参考 PE Bliss 的"RVA 区间判定";
3.  **v1 桩补 TLS、v2 桩补延迟导入最小实现**,把两代桩拉齐到同一能力面;
4.  **隐蔽性**:跳板 `4D 5A 45 52 E8...` 是极强的静态特征,可用等价指令序列替换(如 `lea` / `jmp` 组合)并重算偏移;桩体加异或自解密,运行时在 RWX 缓冲里解开;
5.  **静态可转换性预检工具**:把 2.2 的 is_supported_pe 扩展成完整审计(有.reloc?非.NET?无延迟导入?TLS 回调列表?导入是否全为名字型?)——这是 peinfo 的下一个迭代方向,直接复用第 1 章的解析成果;
6.  **跨架构**:ARM64 的重定位类型(PAGEBASE_REL21 等)和 x64 完全不同,当前桩不可移植,是天然的扩展题。

* * *

## 5\. 复盘与遗留

**方法论收获**:规范(pecoff.doc)→ 参考实现(PE Bliss)→ 真实工具(pe2shc)→ 自己的产出(peinfo/my_mapper/桩改造)→ 实验(三个坑),五层互相印证才敢下结论。另外我养成了一个习惯:**读源码时记录"代码中未发现什么"**。比如 pe2shc 第一代"新建.shc 节区 + 改 AddressOfEntryPoint + 桩内 VirtualAlloc"的旧资料说法,在本 v1.2 代码库里一律不存在——版本错位比读不懂更危险。

**技术收获**:一句话可以概括全文—— **PE 的一切复杂性,都源于"同一段字节要在磁盘和内存两种布局、任意基址下保持语义"**。头解决了"怎么找到东西",重定位解决了"换家之后指针还对",导入解决了"家里的名字变成外界的地址",TLS 解决了"跑起来之前先做的事"。

**遗留问题** (诚实清单):libpeconv 子模块在本机未检出,`dump_pe(PE_DUMP_REALIGN)` 的重排细节对我仍是黑盒(只验证了输入输出行为);v2 桩的 AlignRSP 蹦床只做了头部字节级确认,未全量逆向;CFG/安全 cookie 的系统性支持实验没做。这些是我下一步的阅读清单。

**参考资料**:

-   PE Bliss(portable-executable-library):作者 DX,http://kaimi.ru/,GitHub 镜像 portable-executable-library;
-   pe_to_shellcode:https://github.com/hasherezade/pe_to_shellcode (BSD-2-Clause;loader v1 桩二进制 CC-BY hh86);
-   Stephen Fewer, ReflectiveDLLInjection:https://github.com/stephenfewer/ReflectiveDLLInjection;
-   Microsoft PE 规范(pecoff / MS-PE)与 WinNT.h。

* * *
