---
title: 【看雪】C/C++ 转 Python 写 PE 工具记录（0）：pe_common 与 RVA/File Offset 换算踩坑
source: https://bbs.kanxue.com/thread-294085.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-30T09:22:47+08:00
trace_id: 2990dd85-2e11-4a7e-b7cd-0ff2e32b32a5
content_hash: 413805d6da8b10ea9c3bfa5af30bada14c6c1f1e3a1336f0721e5ccc08984476
status: synced
tags:
  - 看雪
series: 【看雪】C/C++ 转 Python 写 PE 工具记录
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44675244-d011-8181-9f3c-d5a6570f8477
ioc: null
---

> 说明：本文为个人学习复盘，代码自己手写并实测通过，正文文字经 AI 润色整理。

以前习惯用 C/C++ 写 PE 拉伸和底层代码，最近想用 Python 慢慢攒一套轻量分析工具，顺便练一下 Python。第一个文件是公共模块 `pe_common.py` ，不直接调现成换算，自己把底层读写、对齐和 RVA / 文件偏移双向转换写了一遍，记一下今天踩过的几个坑。

* * *

## 1\. Python 语法踩的几个坑

-   **`struct.unpack_from` 返回的是 `tuple`**：习惯了 C 里 `*(uint32_t*)(buf + off)` ，在 Python 里用 `struct.unpack_from("<I", data, off)` 时忘了加 `[0]` ，直接传 `hex()` 报了 `TypeError` 。不管格式串里有几个字段，它都返回元组，单个整数也得 `[0]` 取出来。另外 Python 支持负索引（从末尾倒数），函数开头得拦一下 `off < 0` 。
-   **`/` 永远出浮点数**：C 里 `8 / 4` 是整数，Python 里 `8 / 4` 是 `2.0` ，做二进制偏移和对齐必须用 `//` 。
-   **`align_up(x, a)`**： `((x + (a - 1)) // a) * a` 。写防呆时手滑写了 `x <= 0` ，把合法的 `0` 也拦了（应该只拦 `x < 0 or a <= 0` ）；算完 `// a` 别忘了最后 `* a` 。
-   **`if __name__ == "__main__":`**：直接跑当前文件时走里面的自测，被别的文件 `import` 时跳过。

* * *

## 2\. PE 硬盘布局 vs 内存布局

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c3b707088402d02b.webp)

三个容易混的概念：

-   **File Offset**：从磁盘文件第 0 字节算起，按 `FileAlignment` （通常 `0x200` ）排列。
-   **RVA**：加载进内存后从 `ImageBase` 算起，内存按分页 `SectionAlignment` （通常 `0x1000` ）展开，隔离 `.text` (R+X)、`.rdata` (R)、`.data` (R+W) 的权限。
-   **VA**：内存绝对地址， `ImageBase + RVA` 。顺便注意节表里的 `VirtualAddress` 存的是 **RVA**，不是 VA。

节表 4 个常用字段按名字记就行——带 `Raw` 看文件（ `PointerToRawData` 、 `SizeOfRawData` ），带 `Virtual` 看内存（ `VirtualAddress` 、 `Misc_VirtualSize` ）。

* * *

## 3\. 双向换算思路和踩过的边界坑

按以前写 PE 拉伸的逻辑反推就好理解：加载时先整块 `memset(0)` ，再按 `SizeOfRawData` 把每个节 `memcpy` 到 `VirtualAddress` 。节内部相对偏移 `delta` 不变，所以：

-   RVA -> 文件偏移： `rva - VirtualAddress + PointerToRawData`
-   文件偏移 -> RVA： `off - PointerToRawData + VirtualAddress`

实际写的时候，主要栽在这 5 个边界上：

1.  **未初始化尾区（ `Misc_VirtualSize > SizeOfRawData` ）**：比如未赋初值的全局数组，只在内存里清零，硬盘文件里没存这段。算出的 `delta` 一旦超过 `SizeOfRawData` ，硬套公式就会越过本节磁盘末尾，必须返回 `None` 。
2.  **差 1 越界（ `>=` 不是 `>` ）**：节大小是 `SizeOfRawData` ，有效节内偏移是 `0 ~ SizeOfRawData - 1` ，所以判越界要用 `delta >= sec.SizeOfRawData` 。用 `>=` 还顺手把 `SizeOfRawData == 0` 也覆盖了（因为前面已经保证 `delta >= 0` ）。
3.  **判空要用 `or` ，且要拦 `PointerToRawData == 0`**：PE 里无磁盘数据的节（比如纯 `.bss` 或畸形节） `PointerToRawData` 为 0，如果漏拦，算 `delta + 0` 会错指到 DOS/PE 头。
4.  **PE 头判断必须严格 `< SizeOfHeaders`**：写 `file_off_to_rva` 时顺手写了 `<=` ，结果真实 PE 里 `SizeOfHeaders` 和 `.text` 的 `PointerToRawData` 往往都是 `0x400` ，会把 `.text` 开头误判成 PE 头。
5.  **畸形节和 Overlay**： `Misc_VirtualSize == 0` 时按 `SizeOfRawData` 算节范围；文件末尾超出所有节的 Overlay 不映射进内存， `file_off_to_rva` 遍历完没命中直接返回 `None` 。

* * *

## 4\. 代码与自测

```python
import struct as st
import pefile as pf


def read_u16(data, off):
    if off < 0:
        raise ValueError("off < 0")
    return st.unpack_from("<H", data, off)[0]


def read_u32(data, off):
    if off < 0:
        raise ValueError("off < 0")
    return st.unpack_from("<I", data, off)[0]


def read_u64(data, off):
    if off < 0:
        raise ValueError("off < 0")
    return st.unpack_from("<Q", data, off)[0]


def align_up(x, a):
    if x < 0 or a <= 0:
        raise ValueError("x < 0 or a <= 0")
    return ((x + (a - 1)) // a) * a


def rva_to_file_off(pe: pf.PE, rva: int):
    if rva < 0:
        return None
    if rva < pe.OPTIONAL_HEADER.SizeOfHeaders:
        return rva
    for sec in pe.sections:
        if sec.Misc_VirtualSize != 0:
            vsize = sec.Misc_VirtualSize
        else:
            vsize = sec.SizeOfRawData
        if sec.VirtualAddress <= rva and rva < sec.VirtualAddress + vsize:
            delta = rva - sec.VirtualAddress
            if delta >= sec.SizeOfRawData or sec.PointerToRawData == 0:
                return None
            else:
                return delta + sec.PointerToRawData
    return None


def file_off_to_rva(pe: pf.PE, off: int):
    if off < 0:
        return None
    if off < pe.OPTIONAL_HEADER.SizeOfHeaders:
        return off
    for sec in pe.sections:
        if sec.PointerToRawData == 0 or sec.SizeOfRawData == 0:
            continue
        if off >= sec.PointerToRawData and off < sec.PointerToRawData + sec.SizeOfRawData:
            return off - sec.PointerToRawData + sec.VirtualAddress
    return None
```

拿一个现成的 x64 PE 样本做了对照测试：入口点 `AddressOfEntryPoint` 和每个节的起始位置，分别和 `pe.get_offset_from_rva()` 、 `pe.get_rva_from_offset()` 做 `assert` 比对加往返验证，全部一致。

下一步准备基于这个模块写 PE 快速体检脚本 `triage.py` 。
