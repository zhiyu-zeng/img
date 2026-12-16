---
title: 【看雪】Dhaedalida 保护壳脱壳：定位 OEP IAT 重建与反 dump 守卫处理及VM指令还原
source: https://bbs.kanxue.com/thread-293914.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-16T19:00:32+08:00
trace_id: c1c1f88c-ba92-4c6c-a58a-083597ff3fbb
content_hash: a4a545193ba206f73d7faa4810178cb181f35880dd98b70c06991e6b8a3e6cc1
status: synced
tags:
  - 看雪
  - 脱壳与加固
  - 模拟执行
series: null
feed_source: 看雪·加壳脱壳
ai_summary: 从磁盘加壳文件完整模拟壳的解包流程，在首次执行 `.text` 时转储，从而确定 OEP（0x910320），并完成 IAT 与延迟导入的重建、PE 结构归位、反 dump 守卫与完整性弹框处理，最后统一解出 VM 译码公式四类，并验证语义与真实执行一致。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-81d4-89d9-e23fa9307094
ioc:
  cves: []
  cwes: []
  hashes:
    - b9b00300008b14080b54080474020f0b
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 从磁盘加壳文件完整模拟壳的解包流程，在首次执行 `.text` 时转储，从而确定 OEP（0x910320），并完成 IAT 与延迟导入的重建、PE 结构归位、反 dump 守卫与完整性弹框处理，最后统一解出 VM 译码公式四类，并验证语义与真实执行一致。
> 
> - **入口与 OEP 判据：** `.text` 虚拟大小约 9.5 MB，磁盘上为 0 字节；代码全在 `.bootp`，磁盘 EP 为 `0x1C7B000`。dump 拿不到解包过程，必须从磁盘起步。OEP 判据不用“调用了某函数”，而用“RIP 首次落入 `.text` 区间”，抓到的地址是 `0x910320`；那里原本的 18 字节 MSVC 入口桩被壳就地抹掉。
> - **IAT 重建：** 壳把 IAT 槽换成能自行计算真实 API 地址的 thunk（`sub/xor/ror/jmp`），因此必须从 OFT 取符号名并拷回 FT，拷贝长度用 `(cnt+1)*8` 带上终止符；当 OFT=0 时退回使用 FT。延迟导入 `INT` 中为 hint/name 的 RVA 不能拷入 `.didat`，否则会跳去执行字符串并导致 `0xC0000005`，应保留原值。结果：普通导入有 46 个描述符、3790 个 thunk，延迟导入有 3 个描述符、15 个 thunk。
> - **解压与守卫：** 真实格式是 `COMPRESSION_FORMAT_XPRESS_HUFF`（0x104），调用前必须先调 `RtlGetCompressionWorkSpaceSize`。`.hpx` 中有 43 处相同守卫，用于检查 `.hpx` 节头 RawData 字段；应把 `ud2` 改为 `nop;nop`。若把 `je` 改成 `jmp`，会错位译码，导致再次崩溃。
> - **结构修复顺序：** 按崩溃点逐步推进处理：先保留延迟 IAT 原值，再改反 dump 守卫，最后把 EXCEPTION、BASERELOC、LOAD_CONFIG、TLS、SECURITY 目录归位并清除 CFG/CET 字段。TLS 回调指向壳入口，加载期必崩；`/GS` 用的 `SecurityCookie` 要保留。
> - **VM 还原：** 30 个取指点对 16 位 opcode 做可逆变换，得到 `handler = 0x140F27240 + idx*8`，落点是代码流中的字节偏移，而不是跳板；归一后仅剩 xor+add 仿射、奇数乘（模逆）、rol、neg/加减四类。imm32 变形值的低 32 位是明文，高 32 位是 `imm*0x22F6C21D` 的校验。最终验证结果为：译码 5/5、重编码 5/5、关键 ADD 结果与动态栈顶逐位一致。

【文章标题】: Dhaedalida 保护壳脱壳  
【文章作者】: StarTrace  
【作者声明】: 只是感兴趣，没有其他目的。失误之处敬请诸位大侠赐教!

样本是 Dhaedalida 加壳的一个 x64 程序xxxSnap。这篇把从磁盘加壳文件一路做到能加载、能启动的 PE 的过程记下来，重点放在三个地方：OEP 怎么定的、IAT 怎么重建的、反 dump 守卫怎么处理的。x64，ImageBase = 0x140000000，下面所有 RVA 都相对它。

工具：IDA + Hex-Rays 做静态，Unicorn 2.x 做模拟执行，另外自己写了个基于 Win32 Debug API 的小调试器做受控运行和硬件断点。

## 磁盘上看不到应用代码

先把节表 dump 出来，有一列很扎眼：

| 节   | VirtualSize | SizeOfRawData |
| --- | --- | --- |
| .text | 0xA132DC | 0   |
| .rdata | 0x2C8434 | 0   |
| .data | 0x7DF50 | 0   |
| .pdata | 0x62A9C | 0   |
| .hpx | 0x1B1630 | 0   |
| .bootp | 0xCD621C | 0xBE0000 |
| .bootc | 0x666 | 0x800 |
| .allm | 0x8AE08 | 0x8B000 |

`.text` 虚拟空间将近 9.5 MB，磁盘上 0 字节；应用代码全被压进 `.bootp` 。磁盘 EP = 0x1C7B000，落在 `.allm` ，那是壳自己的入口。

这就决定了路线：直接把进程 dump 出来是脱不了这层壳的。dump 拿到的是壳已经解包完的状态，解压算法和密钥派生过程都过去了，看不到。必须从磁盘加壳文件起跑，把壳每一步模拟一遍，在它交权给应用的那一刻再 dump。运行后的内存镜像只在后面做结构修复时当参照。

## 壳的启动链

静态反汇编加模拟追踪，把启动链拼出来了：

```
TLS 回调 0x1C7B150
  └─ call 0x1C7B230
       └─ 主解包例程 0x1CA15C8
            ├─ 遍历 PEB 定位主模块和 ntdll
            ├─ FNV-1a 解析 7 个 ntdll API
            ├─ 读同目录 AGENTS.md（2553 字节）算 SHA-256
            ├─ 非标准 HMAC 派生 32 字节，与 CFG 异或得到 stub
            ├─ 调用 stub，返回值参与 OEP 计算
            ├─ FNV 自校验，算交权点
            └─ 解压 .bootp，跳 .text
```

### FNV-1a 解析 API，同时校验自身

壳不写死 API 地址，用 FNV-1a 对函数名做哈希，再跟导出表里的名字哈希比对。同一个哈希函数还用来校验壳自己的代码，递推式就三行：

```c
h = 0x811C9DC5;
for (b in data)
    h = (h ^ b) * 0x01000193;   // 32 位无符号溢出
```

校验覆盖 6 段区域，其中两段是 PE 头里的入口点字段（RVA 0x1A8）和 TLS 目录项（RVA 0x250），期望值 `0x573D1477` 。

这里有个交叉验证很关键：dump 里那个入口字段已经被壳擦成垃圾值 `0xd68e1104` ，把它还原成磁盘原始的 `0x1C7B000` 再算 FNV，结果正好是 `0x573D1477` 。反过来也就证明了磁盘 EP 确实是 `0x1C7B000` 。这个结论后面定 OEP 时还要用。

### 密钥文件和非标准 HMAC

壳读 exe 同目录的 `AGENTS.md` ，先卡长度精确等于 2553 字节，再算 SHA-256 当密钥。派生用的是 HMAC-SHA256 的变形：ipad 那半边是标准的 `K ^ 0x36` ，opad 不是标准的 `K ^ 0x5c` ，而是把整个 ipad 块再异或 `0x6a` ：

```c
ipad = K ^ 0x36            // K 先补到块长
opad = ipad ^ 0x6a         // 变形点在这里
D    = SHA256(opad || SHA256(ipad || m))
```

这个变体我用离线复算和模拟执行逐字节对过，一致。文件里的内容是一堆面向 AI 工具的提示注入文本，壳只是把它当二进制密钥材料喂进 SHA-256，里面写了什么跟脱壳无关。

### stub 指令和交权点计算

派生分两种模式。mode=2 生成的摘要跟 CFG 里预置的值逐字节相符，说明算法走对了。mode=1 生成 32 字节摘要，再跟 CFG+0x114 处的 32 字节异或，得到一段 6 字节有效指令加 26 字节填充的 stub：

```
mov eax, 0xA8138B23
ret
```

stub 写进新分配的页直接调用，返回值 `0xA8138B23` 当常数参与入口计算：

```
RVA = 0x573D1477 ^ 0xA8138B23 ^ 0xFEE93F54 = 0x1C7A000
```

算出的 `0x1C7A000` 是壳第二阶段的落点，也就是 `.bootc` 首字节，还不是应用 OEP。

### 解压用的是 XPRESS_HUFF

第三阶段 `0x14183C7E0` 调 `RtlDecompressBufferEx` ：

```
CompressionFormat = 0x104
  = COMPRESSION_FORMAT_XPRESS_HUFF (4) | COMPRESSION_ENGINE_MAXIMUM (0x100)
压缩源   0x346942 字节
解压目标 0x43CC1C 字节，落地 0x14183C600
调 RtlDecompressBufferEx 前必须先调 RtlGetCompressionWorkSpaceSize
拿工作区大小并分配，否则返回 0xC00000E8（invalid parameter）
```

我一开始拿运行后 dump 判断成 LZNT1，错了。dump 里 `.bootp` 从 `0x183C600` 往后已经被解压数据覆盖，看着像 LZNT1 解压态。只有从磁盘加壳文件出发完整模拟这次调用，才能确定真实格式是 XPRESS_HUFF。输入源决定结论，这点在别的样本上也一样。

### 交权藏在两条假跳转后面

解压完跳到 RVA `0x910320` ，这才是应用原始入口。dump 里这个位置已经被壳覆盖成 5 字节跳板：

```
140910320  E9 CB A9 61 00    jmp 0x140F2ACF0     ; 跳回 .hpx 收尾例程
```

收尾例程用两种伪装转移控制权：

```
call [rsp+0x188]            ; -> __security_init_cookie (0x140910FE8)

; 跳进 CRT 主函数用 ret 伪装：把 __scrt_common_main_seh 地址压栈
ret                         ; -> 0x1409101AC，看着像函数返回
```

模拟执行里我用"首次进入 `.text` "当交权判据，抓到的时刻就是 RVA `0x910320` ，随即转储整幅映像、重建 PE 头。转储产物 30,433,280 字节，EP 设成 `0x910320` 。把它的 `.text` 跟运行后内存镜像逐页比对，2580 个页面全部一致。

## 定位 OEP：调试思路的三次修正

OEP 这个地方值得单独写，因为我的判断改了三次，过程本身就是一套通用的调试方法。

**第一次**，按 CRT 函数引用关系推。 `__scrt_common_main_seh` （0x9101AC）在启动链最前面，看起来像最早的可执行入口，先把它当 OEP。

**第二次**，全镜像搜对 `__security_init_cookie` 和 `__scrt_common_main_seh` 的直接 call，都是 0 处。正常情况下 MSVC 入口桩里应该有两条 call/jmp，一条都没有，说明桩被壳覆盖了，而且覆盖它的代码不在 `.text` 里——壳在私有内存里临时构造了这段转移。

**第三次**，把 FNV 自校验那边的结论接过来。既然磁盘 EP 是 `0x1C7B000` ，而 dump 里 `0x910320` 处是 `E9 CB A9 61 00` 这条跳回壳的 jmp，那 `0x910320` 就是被覆盖的入口桩槽位。于是 OEP 定在 `0x910320` ，那 18 字节 MSVC 标准入口代码被壳就地抹掉了。

这三次修正背后的方法是一样的： **静态特征搜不到，就说明代码被运行时改写过；被改写的位置可以从壳自己的校验常量反推；反推出来的地址再用动态执行验证。**

Unicorn 里不要按"某个函数被调用"来判 OEP——CRT 函数地址也是壳跳转链的一环，很容易抓错。我把判据设成" RIP 第一次落进 `.text` 区间"：

```python
TEXT_LO, TEXT_HI = BASE + 0x1000, BASE + 0xA15000

def hook_block(uc, addr, size, user):
    if TEXT_LO <= addr < TEXT_HI and text_entry is None:
        ret = qword(uc.mem_read(uc.reg_read(UC_X86_REG_RSP), 8))
        print("首次进入 .text:", hex(addr), "[rsp]=", hex(ret))
        text_entry = addr
        uc.emu_stop()
```

壳代码全在 `.hpx` /`.bootp` /`.bootc` 这些私有节，应用代码在 `.text` ，第一次执行 `.text` 就是交权的瞬间，这个判据不依赖任何具体函数地址。

模拟抓到之后，再用真实调试器复核一遍。在 `0x910320` 、 `0x910FE8` 、 `0x9101AC` 下硬件执行断点，逐个命中，说明这条链是通的。写调试器时有个细节：判断栈上的值是不是真的函数返回地址，不能只看它落在映像范围内，得看它前面那条指令是不是 `call` 。我一开始把栈里所有指向映像的值都当返回地址，回溯出一堆假链。改成只认"前一条是 call"的返回地址之后，才抓到干净的两层：

```toml
[rsp+0x178] ret=0x1407B94A4  <= call 0x1407B9640   (mfc140u.dll，处理 "Sig=" 字符串)
[rsp+0x308] ret=0x14017B51A  <= call 0x140179750   (VM 保护函数 #1)
```

## 模拟执行环境搭建

按节表把磁盘文件映射进 Unicorn： `SizeOfRawData` 为 0 的节保留零初始化内存，等壳运行时写；壳数据节写磁盘原始字节。栈单独映射在高地址，另外构造 TEB/PEB/LDR，让壳的 PEB 遍历能找到主模块和 ntdll。

Unicorn 不提供系统服务，壳调的 API 都得打桩。实际用到的 7 个 ntdll API：

```
NtAllocateVirtualMemory   NtProtectVirtualMemory   NtFreeVirtualMemory
NtOpenFile                NtReadFile               NtClose
NtFlushInstructionCache
```

打桩有两个地方要处理对：

一是 FNV 解析 API 要能解析出东西。我从磁盘上真实 System32 的 DLL 里读导出名，在模拟内存里造了 18 个假模块，每个都有合法的 PE 头、导出目录，导出表里每个名字对应一个只有一条 `ret` 的 thunk，再把假模块挂进伪造的 LDR 模块链表。壳按 FNV 哈希找到名字时，拿到的是这些 thunk 地址，hook 到 thunk 上就能按 API 名返回伪造结果。

二是文件读取桩要把 `AGENTS.md` 的内容按壳拼出的路径注进模拟内存。壳拼路径用的是 LDR 里主模块的 FullDllName，所以那个字段要填真实 exe 的绝对路径，不然壳找不到密钥文件。

### 两处等价加速

壳对 12 MB 数据逐字节算 SHA-256，逐指令模拟会跑出几千万基本块，太慢。两处替换，都不是取巧，语义逐字节验过：

第一，把全局基本块钩子换成只挂在 `.text` 区间的指令钩子，省掉每个基本块的 Python 回调开销。

第二，用原生实现替换 `SHA256_Update` / `SHA256_Final` 。壳的 SHA-256 上下文布局是固定的：

```
+0x00  state[8]      // 8 个状态字
+0x20  buffer[64]
+0x60  count (dword)
+0x68  total (qword)
```

按这个布局直接读写状态，压缩函数照标准实现：

```python
def sha_compress(state, block):
    w = list(struct.unpack(">16I", block))
    for i in range(16, 64):
        s0 = rotr(w[i-15], 7) ^ rotr(w[i-15], 18) ^ (w[i-15] >> 3)
        s1 = rotr(w[i-2], 17) ^ rotr(w[i-2], 19) ^ (w[i-2] >> 10)
        w.append((w[i-16] + s0 + w[i-7] + s1) & 0xFFFFFFFF)
    a, b, c, d, e, f, g, h = state
    for i in range(64):
        S1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
        ch = (e & f) ^ (~e & g)
        t1 = (h + S1 + ch + K[i] + w[i]) & 0xFFFFFFFF
        S0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
        maj = (a & b) ^ (a & c) ^ (b & c)
        t2 = (S0 + maj) & 0xFFFFFFFF
        h, g, f = g, f, e
        e = (d + t1) & 0xFFFFFFFF
        d, c, b = c, b, a
        a = (t1 + t2) & 0xFFFFFFFF
    return [(x + y) & 0xFFFFFFFF for x, y in zip(state, (a,b,c,d,e,f,g,h))]
```

跟 `hashlib` 对过，包括 55/56/63/64/65 字节这些填充边界，结果一致。

## 重建OEP

壳已经自己调过 `__security_init_cookie` ，其实不补入口点代码也能启动。但静态工具认不出入口，所以按 MSVC `/GS + SEH` 的固定形态把 18 字节补回去。

```python
def build_entry_stub(rva_slot):
    out = b'\x48\x83\xEC\x28'                     # sub rsp, 0x28
    rel = RVA_SECURITY_INIT_COOKIE - (rva_slot + len(out) + 5)
    out += b'\xE8' + struct.pack('<i', rel)       # call __security_init_cookie
    out += b'\x48\x83\xC4\x28'                    # add rsp, 0x28
    rel = RVA_SCRT_COMMON_MAIN_SEH - (rva_slot + len(out) + 5)
    out += b'\xE9' + struct.pack('<i', rel)       # jmp __scrt_common_main_seh
    return bytes(out)
```

反汇编形态：

```
140910320  sub     rsp, 28h
140910324  call    __security_init_cookie       ; 0x140910FE8
140910329  add     rsp, 28h
14091032D  jmp     __scrt_common_main_seh       ; 0x1409101AC
```

写入要幂等，只在这两个条件同时成立时才动，避免重复跑或者误伤别的版本：

```python
if ep_rva != RVA_STUB_SLOT:            # 只认 0x910320
    return False, "skip"
if cur[:5] == SHELL_STUB_HEAD:         # 还是壳跳板 E9 CB A9 61 00
    img[ep_rva:ep_rva+18] = stub
elif cur[:len(stub)] == stub:          # 已经是重建桩
    return False, "already"
else:
    return False, "unknown, skip"
```

## IAT 重建

这块是脱壳里最容易出错的一步，单独详细写。

### 壳把 IAT 改成了什么

交权点转储出来，看 IAT 槽，里面全是壳区的地址，不是 API 地址。反汇编 `.bootp` 里一个典型的槽：

```
140FA000  movabs rax, K1        ; 常数 1
140FA00A  movabs r10, K2        ; 常数 2
140FA014  sub    rax, r10
140FA017  xor    rax, r10
140FA01A  ror    rax, 0x11
140FA01E  jmp    rax             ; -> 真实 API
```

每个槽都在运行时现算出真实的 API 地址。这些 thunk 依赖壳在内存里建立的上下文，脱壳重启后那片内存没了，所以 IAT 必须自己重建。

### 为什么从 OFT 取，不能信 IAT 里的内容

先看导入描述符的结构：

```c
struct IMAGE_IMPORT_DESCRIPTOR {
    DWORD OriginalFirstThunk;   // +0x00 -> INT/OFT，符号名表，壳没动
    DWORD TimeDateStamp;        // +0x04
    DWORD ForwarderChain;       // +0x08
    DWORD Name;                 // +0x0C -> DLL 名字符串 RVA
    DWORD FirstThunk;           // +0x10 -> IAT，壳改的就是这里
};
```

OFT 和 FT 在加载前指向同一份 thunk 数组，内容都是"按名/按序"的引用。加载器把 FT 槽逐个重写成 API 地址，OFT 保持原样当备份。壳改写的是 FT（也就是 IAT），OFT 它没碰——所以 OFT 是完好的符号名表，照它拷回 FT 就行。

这点很要紧： **校验必须从 OFT 取符号名，不能按 IAT 里的内容判断。** 交权点的 IAT 已经被壳填成自解析地址，看着几千个槽全"异常"，按 IAT 判断会把正常槽全误判掉。

thunk 项本身分两种：

```c
if ((thunk >> 63) == 1)              // 最高位为 1
    ordinal = thunk & 0xFFFF;        // 按序号导入
else
    name_rva = (thunk & 0x7FFFFFFF) + 2;   // 按名字导入，+2 跳过 Hint 字段
```

`+2` 是跳过 `IMAGE_IMPORT_BY_NAME` 结构开头的 2 字节 Hint，名字字符串从 +2 开始。

### 重建算法

来自 `hs_make_runnable.py` 的 `rebuild_iat()` ：

```python
def rebuild_iat(image):
    desc = image.rva_to_off(ImportDirectory.RVA)
    while True:
        oft, ts, fc, name, ft = read_five_dwords(desc)
        if oft == 0 and name == 0 and ft == 0:      # 全 0 = 描述符数组结束
            break
        src = oft if oft else ft                     # 优先 OFT；OFT=0 才退回 FT
        cnt = 0
        while qword(image, src + cnt * 8) != 0:      # 数到 0 结尾
            cnt += 1
        image[ft : ft + (cnt + 1) * 8] = image[src : src + (cnt + 1) * 8]
        desc += 20                                   # 一个描述符 20 字节
    return
```

几个容易踩的点：

1.  拷贝长度是 `(cnt + 1) * 8` ，那个 `+1` 把结尾的 0 一起拷过去，不然加载器读不到终止符。
2.  `src` 要兜底。规范允许 OFT 为 0，这时 FT 兼作 INT，所以写 `oft if oft else ft` 。
3.  必须数到 0 才停，不能按固定长度拷，每个 DLL 的导入项数量都不一样。

重建前后对比 IAT 第一个槽：

```
重建前 IAT[0] = 壳自解析伪地址（指向 .bootp）
重建后 IAT[0] = OFT 名表里的 hint/name RVA
```

结果：46 个导入描述符、3790 个 thunk 重建完成。

### 延迟导入的坑

延迟导入是单独一套结构，我一开始栽在这：

```c
struct IMAGE_DELAYLOAD_DESCRIPTOR {
    DWORD Attributes;
    DWORD DllNameRVA;
    DWORD ModuleHandleRVA;
    DWORD ImportAddressTableRVA;     // IAT
    DWORD ImportNameTableRVA;        // INT
    DWORD TimeDateStamp;
    DWORD UnloadIAT;
    DWORD Reserved;
};                                   // 共 32 字节
```

我把 INT 里的 hint/name RVA 拷进 `.didat` 的 IAT 槽，跑起来直接 `0xC0000005` ，崩在 `0xCB84CA` 。查那个地址，是字符串 `InternetCrackUrlW` —— `call [slot]` 直接跳到 API 名字字符串上执行去了。

原因是普通 IAT 和延迟 IAT 的绑定时机不一样：

-   普通 IAT 加载时会被 loader 重绑定，拷进去的 INT 值无所谓，loader 会覆盖成真地址；
-   延迟 IAT loader 不绑定，靠第一次调用时的延迟解析 thunk。

交权点转储里这些槽已经是壳填好的延迟解析 thunk，指向 `.text` 里 `lea rax,[rip+...]` 的包装。正确做法就是 **保留原值，不重建**。把 `keep_delay_iat=True` 打开之后，崩点从 `0xCB84CA` 推进到 `0xF271BC` 。延迟导入一共 3 个描述符、15 个 thunk（WININET.dll 9、icu.dll 1、dwmapi.dll 5）。

### 验证IAT重建是否正确

静态数完不算数，得看运行时。进 wWinMain 之后读 IAT 槽：

```toml
0x140A1C750 = 0x7FFD5F432DB0     ; wWinMain 槽，loader 已重绑定成真 API
0x140A1BC40 = 0x7FFD5F18DC50     ; MFC thunk，同样被正确填充
```

槽里是系统 DLL 里的真实地址，说明重建的 OFT 名表被 loader 正确解析了。

## 数据目录和 PE 结构修复

交权点转储的代码是完整的，但好几个数据目录还指向壳节，直接加载会炸。逐项归位：

| 目录  | 壳劫持值 | 修复值 | 依据  |
| --- | --- | --- | --- |
| EXCEPTION | 0x1CA2DD8 / 0x62FF4 | 0xD5C000 / 0x63000 | 恢复真实.pdata，33633 条记录 |
| BASERELOC | 0x1D05DCC / 0x3C | 0xDCC000 / 0x177EC | 恢复真实.reloc（327 块） |
| LOAD_CONFIG | 0xFA2000 / 0x94 | 0xBF09F0 / 0x140 | 壳截断成 0x94 塞进自己节里 |
| TLS | 0x1CA2D70 / 0x28 | 0 / 0 | 回调指向壳入口，加载期必崩 |
| SECURITY | 0xE08EF0 / 0x2938 | 0 / 0 | 指向壳节，清零 |

真实加载配置里 `SecurityCookie = 0x140CFCEC0` ，跟 `__security_cookie` （RVA 0xCFCEC0）一致。 `GuardFlags` 同时置了 `CF_FUNCTION_TABLE_PRESENT` 和 `CET_NO_INDIRECT_JMP` ，却没置 `CF_INSTRUMENTED` ，函数表还指向伪造地址——一组自相矛盾的配置，加载器据此启用控制流防护后会用假表校验间接调用，崩 `0xC000001D` 。处理办法是清掉 CFG/CET 那几个字段（GuardCFCheckFunctionPointer、GuardCFDispatchFunctionPointer、GuardCFFunctionTable、GuardCFFunctionCount、GuardFlags）， `SecurityCookie` 保留， `/GS` 栈保护还要用。

##运行脱壳后的文件：崩点推进法

产物过完 14 项结构校验，早期版本一执行就崩。我的做法是每修一层就跑一次，看崩点往哪推进，用崩点定位下一层问题——比一次性猜多个原因靠谱。

| 层次  | 崩点  | 问题  | 处理  |
| --- | --- | --- | --- |
| 1   | 0xCB84CA | 延迟 IAT 被覆盖成 API 名字符串 | 保留交权点原值 |
| 2   | 0xF271BC | 43 处反 dump 守卫 ud2 | ud2 → nop;nop |
| 3   | 加载期 | CFG 假表、目录、TLS | 归位、清零、清 CFG |

### 反 dump 守卫

`.hpx` 里有 43 处完全相同的守卫（RVA 从 `0xE3C42E` 到 `0xF29D7E` ），反汇编：

```
mov   ecx, 0x3B0
mov   edx, [rax+rcx]        ; rax = ImageBase，来自 gs:[0x60] -> PEB -> [+0x10]
or    edx, [rax+rcx+4]      ; 读 .hpx 节头 SizeOfRawData / PointerToRawData
je    short skip
ud2                         ; 非 0 就崩
```

原始保护态下 `.hpx` 只有内存映像、没有磁盘数据，这两个字段确实是 0。脱壳产物为了让加载器装入 VM 字节码，把它们填成 `0x1B2000 / 0xDE4000` ，于是 43 个守卫全触发。

守卫的完整字节模式 16 字节， `ud2` 在偏移 +14：

```python
pat = bytes.fromhex('b9b00300008b14080b54080474020f0b')
#                    b9 b0 03 00 00  mov ecx, 0x3b0
#                    8b 14 08        mov edx, [rax+rcx]
#                    0b 54 08 04     or  edx, [rax+rcx+4]
#                    74 02           je  +2
#                    0f 0b           ud2   <-- offset +14
while (i := data.find(pat, off)) >= 0:
    data[i+14:i+16] = b'\x90\x90'      # ud2 -> nop;nop
    off = i + 1
```

为什么改 `ud2` 不改 `je` ：把 `je 74 02` 改成 `jmp EB 02` ，跳转目标会落在下一条 `mov eax,[rax-0x208]` 指令的中间，译码错乱，在 `0xF271C9` 再崩一次。 `ud2 → nop;nop` 让程序不管条件成立与否都平滑落到后续逻辑，没这个问题。

### 调试器怎么写

受控运行我用 Win32 Debug API：复制产物到隔离目录， `CreateProcess` 带 `DEBUG_PROCESS | DEBUG_ONLY_THIS_PROCESS` 启动， `WaitForDebugEvent` 循环收事件，记录 first/second chance 异常，异常现场 `GetThreadContext` 读寄存器和栈，再枚举这个 pid 的顶层窗口判断有没有真的起 GUI。

x64 的 CONTEXT 结构偏移是这里最容易错的地方：

```toml
CONTEXT_DEBUG_REGISTERS = 0x100010
CTX = CONTEXT_AMD64 | CONTROL | INTEGER | SEGMENTS | DEBUG_REGISTERS | FLOAT = 0x10001F
Dr0 = 0x48    Dr1 = 0x50    Dr2 = 0x58    Dr3 = 0x60    Dr7 = 0x70
Rip = 0xF8    Rsp = 0x98    Rax = 0x78    Rcx = 0x80
```

我一开始把 Dr 寄存器偏移和 `CONTEXT_DEBUG_REGISTERS` 常量写错了（Dr7 写到了 0x60，那是 Dr3），硬件断点根本没生效，得出"崩在 OEP 之前"的错误结论。改对之后实测链路完全正常：

```
; wWinMain 体命中
rcx = ImageBase (hInstance)
[rsp] = 0x1409102B2        ; invoke_main 里的 call 返回地址

; VM 保护函数 #1 命中并返回
call  @ 0x14017B515        ; -> 0x140179750
rax  = 1                   ; 返回值
[rsp] = 0x14017B51A
test eax, eax
je    success_branch
```

三层都修完之后，进程 `exit code = 0` ，没有 `0xC000001D` / `0xC0000005` / `0xC0000409` 。VM 函数那部分字节码和执行环境没动，返回值 1 是真实执行的结果。

## VM 语义恢复

前面把脱壳产物做到能启动，走的是绕开 VM 区的路子：那几个函数被壳抽走了原始机器码，换成私有字节码，运行时交给一段解释器执行。这一节把解释器本身挖开——它怎么取指、怎么译码、每条字节码落到哪段 handler、handler 又是什么语义。目标是把"字节码 → 原始语义"这条还原链路打通，并且证明还原出来的东西是对的。

分析对象是 VM#1 的解释器，入口 `0x140F26FF0` ，另两个实例 `0x140F28800` / `0x140F29BC0` 是同一套模板、只差栈帧大小。字节码和解释器都在 `.hpx` ，平铺布局下 RVA 就是文件偏移。工具是 capstone 静态反汇编加 Unicorn 动态 trace，还原器和公式表在.workbuddy-ai/tmp 下。

### 解释器寄存器模型

先把解释器的寄存器约定定下来，后面所有 handler 都按这套读写：

| 寄存器 | 角色  |
| --- | --- |
| rsi | VPC，指向当前字节码 |
| rbp | VM 操作数栈指针，向低地址生长 |
| rdi | VM 上下文基址， `vmreg[n] = [rdi+n]` ， `[rdi+0x38]` 是二级分发表 |
| rbx | 解释器代码基址，固定 `0x140F26FF0` |
| rax | 译码暂存， opcode 经变换后算 handler 索引 |

入口 `0x140F26FF0` 开 `0x2E0` 字节私有栈帧，把 16 个易失寄存器逐个 `XOR imm64` 后写进 rsp 上的影子槽，出口 `0x140F27B80` 再逆回来。VM 上下文 `rdi = rsp+0x178` ， `rbp` 初值也是它。

```
140F26FF0  lea  rsp,[rsp-0x2E0]
140F27067  mov  rax,rdi
140F2706A  xor  rax,[rip+0x16CF]        ; rdi XOR imm64
140F27071  mov  [rsp+0x238],rax         ; 存影子槽
...
140F271FA  xor  rax,[rip+0x1527]
140F27201  lea  rdi,[rsp+0x178]         ; rdi = VM 上下文基址
140F27209  mov  rbp,rdi                 ; VM 栈从上下文基址开始
```

`_vmframe.bin` 是从交权现场 dump 的 1632 字节影子区，126 个 qword 非零——这就是影子槽的实物证据。

### 取指与译码：不是跳转表，是译码即跳转

每条 VM 指令开头都要取 2 字节 opcode，把它变换成 handler 索引。我扫了整个 handler 区，找到 **30 个取指点**，每个后面跟一套不同的变换链：

```
; 取指点 0x140F2725E
movzx eax, word [rsi]
lea   rsi, [rsi+2]
xor   ax, 0x1332
add   ax, 0x5564
shl   rax, 3
lea   rdx, [rbx+rax+0x250]
jmp   rdx                     ; handler = 0x140F27240 + idx*8

; 取指点 0x140F27356
movzx eax, word [rsi]
lea   rsi, [rsi+2]
imul  eax, eax, 0xF249
movzx eax, ax
mov   rdx, [rdi+0x38]         ; 二级表基址
lea   rcx, [rdx+rax*8]
jmp   rcx                     ; handler = [rdi+0x38] + idx*8
```

分发基址 `rbx+0x250 = 0x140F27240` ，二级表 `[rdi+0x38]` 在入口也被设成同一个值。所以两条路最终都是 `handler = 0x140F27240 + idx*8` 。

这里有个坑我一开始踩了：把 `0x140F27240 + idx*8` 当指针表去读，读出来全是 `mov rax,[rbp]` 、 `imul rdx,rcx,...` 这种拼不完整的片段。原因是 **落点不是跳板地址，而是直接落进代码流的字节偏移**—— `idx*8` 常常落在某条指令的中间，靠错位执行让线性反汇编全是乱指令。取指点自身也不在 8 字节网格上（比如 `0x140F2725E - 0x140F27240 = 0x1E` ，除不尽 8），进一步说明这是把代码当字节数组随机跳，不是规规矩矩的表。

### 30 组译码公式全集

这是整个 VM 最核心的资产。每个取指点一组公式，都是对 16 位 opcode 的可逆变换，输出 handler 索引 `idx` ：

| 取指点 | 译码公式 f(op) |
| --- | --- |
| 0x140F2725E | ((op ^ 0x1332) + 0x5564) & 0xFFFF |
| 0x140F27298 | ((op ^ 0x0E7D) + 0x5F7D) & 0xFFFF |
| 0x140F272F6 | ((op ^ 0x7FBF) + 0x7A83) & 0xFFFF |
| 0x140F27356 | (op \* 0xF249) & 0xFFFF |
| 0x140F273B8 | (-op + 0x3C1D) & 0xFFFF |
| 0x140F27412 | ((((op ^ 0x854F) - 1 - 0x3B77) - 1)) & 0xFFFF |
| 0x140F2744F | (op \* 0x3843) & 0xFFFF |
| 0x140F274BA | 见下方逆推链，xor/inc/sub/inc/dec/inc/add/inc |
| 0x140F27528 | (((((((op - 0x2A45) ^ 0xED5D) ^ 0xE31A) - 1) - 0x4A30) - 0x88B3)) & 0xFFFF |
| 0x140F2759F | (op \* 0x6F13) & 0xFFFF |
| 0x140F27603 | ((op ^ 0x29E1) + 0xC53E) & 0xFFFF |
| 0x140F2766F | ((op ^ 0x7FBF) + 0x7A83) & 0xFFFF |
| 0x140F276CD | ((((op+1-1) ^ 0x89CC) + 0x8642 + 0x3D5C)) & 0xFFFF |
| 0x140F2771F | 见下方逆推链，inc/sub/xor/xor/dec |
| 0x140F277D0 | (op \* 0xF249) & 0xFFFF |
| 0x140F27819 | ((op ^ 0x1332) + 0x5564) & 0xFFFF |
| 0x140F2787A | rol16(op, 0xB) |
| 0x140F278DE | 见下方逆推链，inc/xor/inc/inc/dec |
| 0x140F27931 | rol16(op, 0xF) |
| 0x140F27995 | rol16(op, 6) |
| 0x140F279F4 | (op \* 0x7D31) & 0xFFFF |
| 0x140F27A57 | rol16(op, 6) |
| 0x140F27A9A | 同 0x140F274BA |
| 0x140F27AE8 | rol16(op, 9) |
| 0x140F27B4F | rol16(op, 9) |
| 0x140F27E0C | rol16(op, 2) |
| 0x140F27E5C | ((op ^ 0xFB1B) + 0x9758) & 0xFFFF |
| 0x140F27ECE | (op \* 0xE687) & 0xFFFF |
| 0x140F27F23 | (op \* 0x3843) & 0xFFFF |
| 0x140F27F7C | 见下方逆推链，sub/add/inc/dec/sub/xor/inc |

一堆 `inc/dec` 连着写，净效果往往互相抵消（ `inc;dec` 、 `inc;dec` ），这是故意塞垃圾指令干扰静态阅读。把净效果化简后，30 组公式只 fall 成四类： **xor+add 仿射**、 **纯乘（奇数模逆）**、 **位旋转 rol**、 **neg/加减组合**。

### 还原公式：从 handler 索引反解 opcode

还原要的是逆运算： `idx = f(op)` 已知，求 `op = f⁻¹(idx)` 。每一步都可逆：

| 正向算子 | 逆算子 |
| --- | --- |
| `x XOR k` | `x XOR k` （自逆） |
| `(x + k) & 0xFFFF` | `(x - k) & 0xFFFF` |
| `(x - k) & 0xFFFF` | `(x + k) & 0xFFFF` |
| `INC x` | `DEC x` |
| `DEC x` | `INC x` |
| `NEG x` | `NEG x` （自逆） |
| `ROL16(x, n)` | `ROR16(x, n)` |
| `(x * k) & 0xFFFF` | `(x * k⁻¹) & 0xFFFF` ，k 为奇数 |

乘法能逆是因为模数是 2¹⁶，只有奇数与它互素。五个乘子全是奇数，模逆都存在：

```
0xF249⁻¹ = 0x9FF9    0x3843⁻¹ = 0xD46B    0x6F13⁻¹ = 0xB31B
0x7D31⁻¹ = 0xBBD1   0xE687⁻¹ = 0xFF37     验证：k * k⁻¹ & 0xFFFF = 1
```

逆函数的实现方式是把变换链 **倒序** 执行、每步换成逆算子。以取指点 `0x140F2725E` 为例：

```python
def decode(op):                    # 正向：opcode -> 索引
    v = op & 0xFFFF
    v = (v ^ 0x1332) & 0xFFFF
    v = (v + 0x5564) & 0xFFFF
    return v

def encode(idx):                   # 还原：索引 -> opcode
    v = idx & 0xFFFF
    v = (v - 0x5564) & 0xFFFF      # add 的逆，倒序第一步
    v = (v ^ 0x1332) & 0xFFFF      # xor 的逆
    return v
```

### 还原器实现（Python）

把 30 组公式编码进字典，正向/逆向各实现一遍，再对真实字节码逐点译码：

```python
M = 0xFFFF
SCHEMES = {
    "F2725E": [("xor",0x1332),("add",0x5564)],
    "F27298": [("xor",0x0e7d),("add",0x5f7d)],
    "F27356": [("imul",0xf249)],
    "F27412": [("xor",0x854f),("dec",None),("sub",0x3b77),("dec",None)],
    "F27931": [("rol",0xf)],
    "F27ECE": [("imul",0xe687)],
    # ... 30 组全部录入
}
FWD  = {"xor":lambda a,k:a^k, "add":lambda a,k:(a+k)&M,
        "sub":lambda a,k:(a-k)&M, "inc":lambda a,k:(a+1)&M,
        "dec":lambda a,k:(a-1)&M, "neg":lambda a,k:(-a)&M,
        "rol":lambda a,k:((a<<k)|(a>>(16-k)))&M, "imul":lambda a,k:(a*k)&M}
INV  = {"xor":lambda a,k:a^k, "add":lambda a,k:(a-k)&M,
        "sub":lambda a,k:(a+k)&M, "inc":lambda a,k:(a-1)&M,
        "dec":lambda a,k:(a+1)&M, "neg":lambda a,k:(-a)&M,
        "rol":lambda a,k:((a>>k)|(a<<(16-k)))&M,
        "imul":lambda a,k:(a*pow(k,-1,1<<16))&M}

def decode(name, op):
    v = op & M
    for kind, k in SCHEMES[name]:
        v = FWD[kind](v, k)
    return v                       # idx

def encode(name, idx):             # 还原公式
    v = idx & M
    for kind, k in reversed(SCHEMES[name]):
        v = INV[kind](v, k)
    return v                       # opcode

def handler(name, op):
    return 0x140F27240 + decode(name, op) * 8
```

C++ 版本同构，模拟器数组换成模板函数：

```cpp
constexpr uint16_t M = 0xFFFF;
uint16_t decode(Scheme s, uint16_t op) {
    uint16_t v = op;
    for (auto &step : s.fwd) v = step.fn(v, step.k);
    return v;
}
uint16_t encode(Scheme s, uint16_t idx) {   // 还原
    uint16_t v = idx;
    for (auto it = s.fwd.rbegin(); it != s.fwd.rend(); ++it)
        v = inv(it->fn, it->k, v);
    return v;
}
// 奇数模逆（牛顿迭代，模 2^16）：x_{n+1} = x_n * (2 - k*x_n)
uint16_t modinv_odd(uint16_t k) {
    uint16_t x = 1;
    for (int i = 0; i < 5; ++i) x = (uint16_t)(x * (2 - k * x));
    return x;                       // k 为奇数时 5 次迭代收敛
}
```

### handler 样式表：把机器码归类成指令语义

译码只是定位到 handler，真正的语义要看 handler 机器码。把各 handler 入口反汇编后，归出这几类样式：

**样式一：寄存器 XOR 立即数后入栈** （handler `0x140F27798` ）

```
140F27798  movzx eax, byte [rsi]       ; 操作数长度/变体字节
140F2779B  xor  al, 0xD5
140F2779D  add  al, 0xDF
140F277A6  xor  al, 0x6B               ; 三步解出 vmreg 槽号
140F277AC  mov  ecx, [rsi+1]           ; 32 位立即数
140F277AF  imul rdx, rcx, 0x22F6C21D   ; 立即数变形
140F277B6  shl  rdx, 0x20
140F277BA  or   rcx, rdx
140F277BD  mov  rdx, [rdi+rax]         ; 取 vmreg[slot]
140F277C1  xor  rdx, rcx               ; XOR 立即数
140F277C4  lea  rsi, [rsi+5]           ; VPC += 5
140F277C8  lea  rbp, [rbp-8]
140F277CC  mov  [rbp], rdx             ; 结果入 VM 栈
```

槽号混淆和 opcode 译码是同一套路： `slot = ((len ^ 0xD5) + 0xDF) ^ 0x6B` ，三步全可逆。

**样式二：VM 栈写回内存** （handler `0x140F27710` ）

```
140F27710  mov  rax, [rbp]            ; 地址（栈顶）
140F27714  mov  rdx, [rbp+8]          ; 值
140F27718  mov  [rax], rdx            ; 写内存
140F2771B  lea  rbp, [rbp+0x10]       ; 弹两个槽
```

对应原始语义 `mov [addr], value` 。

**样式三：栈值当索引跳字节码子程序** （handler `0x140F27240` ）

```
140F27240  mov  rax, [rbp]
140F27244  lea  rbp, [rbp+8]
140F27248  lea  rsi, [rbx+rax*8+0x128E]   ; 改 VPC -> VM CALL
```

**样式四：栈值写入 vmreg** （handler `0x140F279C0` ）

```css
140F279C0  movzx eax, byte [rsi]
...        ; 解槽号，同样式一
140F279D0  mov  ecx, [rsi+1]           ; imm32
140F279E1  mov  rdx, [rbp]             ; 栈顶
140F279E5  xor  rdx, rcx
140F279E8  mov  [rdi+rax], rdx         ; 写 vmreg[slot]
140F279EC  lea  rsi, [rsi+5]
140F279F0  lea  rbp, [rbp+8]           ; 弹一个槽
```

汇总成表：

| handler | 关键指令 | 操作数 | 还原语义 | VPC 步进 |
| --- | --- | --- | --- | --- |
| 0x140F27798 | `mov [rdi+rax]` 读、 `xor` 、push | len+imm32 | `PUSH(vmreg[s] ^ imm)` | 7   |
| 0x140F279C0 | `mov [rdi+rax]` 写 | len+imm32 | `vmreg[s] = POP() ^ imm` | 7   |
| 0x140F27710 | `mov [rax],rdx` | 无   | `mov [POP],POP` | 2   |
| 0x140F27240 | `lea rsi,[rbx+rax*8+0x128E]` | 无   | `VM CALL subprog` | 变长  |
| 0x140F27760 | `lea rsi,[rbx+rax+0x128E]` | 无   | `VM JMP subprog` | 变长  |
| 0x140F277D0 | `imul eax,0xF249` | 无   | 二级译码调度 | 2   |

### 立即数变形的还原

handler 里的 imm32 不是原值，经过 `imul rdx,rcx,0x22F6C21D; shl rdx,32; or rcx,rdx` 。拆开看：

```toml
rcx = imm32（零扩展到 64 位）
rdx = imm32 * 0x22F6C21D  (mod 2^64)
rcx = rcx | (rdx << 32)   —— 低 32 位保留 imm32 明文，高 32 位是 imm32*K 的低 32 位
```

所以还原极其简单—— **取低 32 位就是明文**，高 32 位是校验冗余：

```python
def unwrap_imm(v64):
    imm = v64 & 0xFFFFFFFF          # 明文
    check = ((imm * 0x22F6C21D) & 0xFFFFFFFF)
    assert ((v64 >> 32) & 0xFFFFFFFF) == check   # 校验
    return imm
```

这个"低半明文 + 高半校验"结构本身就是还原正确性的内置证据： **任何位的偏移都会让校验失败**。

### 第一条指令的完整还原（可复现）

拿字节码头 `53 af e9 2a 98 59 2d ff` 走一遍，全部可手算复核：

```
1. 取 opcode：word[0xF2827E] = 0xAF53，VPC += 2 -> 0xF28280
2. 走取指点 0x140F27298（动态 trace 确认）：
     0xAF53 ^ 0x0E7D = 0xA12E
     (0xA12E + 0x5F7D) & 0xFFFF = 0x00AB
     idx = 0xAB
     handler = 0x140F27240 + 0xAB*8 = 0x140F27798
3. handler 0x140F27798 解析操作数（字节码从 0xF28280 起）：
     len byte = 0xE9
     slot = ((0xE9 ^ 0xD5) + 0xDF) ^ 0x6B = 0x70
     imm32 = dword[0xF28281] = 0x2D59982A
     变形值 = imm32 | ((imm32*0x22F6C21D)<<32) = 0xD4D210C22D59982A
     语义：PUSH(vmreg[0x70] ^ 0x2D59982A)
     VPC += 5 -> 0xF28285
4. 反解校验：encode(0x140F27298, 0xAB) = 0xAF53 ✓
   imm 校验：0xD4D210C2 == (0x2D59982A * 0x22F6C21D) & 0xFFFFFFFF ✓
```

还原出的第一条原始指令就是一个"把第 0x70 号虚拟寄存器与立即数 0x2D59982A 异或、结果压栈"的操作。字节码里 `9b 60 f0 3e e9` 这种反复出现的 5 字节序列，用同一套公式解出来是同一类操作，说明这是编译器生成的重复模式，不是噪声。

### 还原结果对不对：四重验证

还原算法靠不靠谱，得能证伪。做了四组独立验证：

**1\. 译码公式往返自校验。** 30 组公式，每组取 8 个测试向量（含全 0、全 1、边界值、真实 opcode），验证 `encode(decode(op)) == op` 。240 次全部通过。乘法组额外验证 `k * k⁻¹ & 0xFFFF == 1` 。

**2\. 动态落点反证。** Unicorn 从解释器入口起跑，在取指点 hook 记录 `(取指点, opcode)` 。早期 trace 只抓到第一条就走飞，原因是把 `rdi` 设成了堆上的 VMCTX——入口 `0x140F27201` 实际是 `lea rdi,[rsp+0x178]` ，VM 上下文在栈帧里。按真实语义重设 `rdi=rsp+0x178` 、 `rbp=rdi` 、 `[rdi+0x38]=0x140F27240` ，补上 `gs:[0x60]` 的 PEB hook 后，解释器连续跑完整个函数体，抓到全部 5 条指令。静态公式算出的 handler 与动态 `jmp` 落点 5/5 完全一致。

**3\. 立即数内置校验。** imm32 变形值的高 32 位是低 32 位的 `imm*K` 校验和，取低半还原后回代验算，第一条 `0xD4D210C2` 精确匹配。任一字节解错都过不了这一关。

**4\. 逆运算代回原式。** 把还原出的 `slot=0x70, imm=0x2D59982A` 代回 handler 的编码流程，重算出字节码 `E9 2A 98 59 2D` ，与文件里的原始字节逐字节相同。

### 端到端实战：把还原器接进脱壳机跑样本

公式和算法光能自洽还不够，得接进脱壳流程真跑一遍样本看结果。写了三个脚本，串成一条可复现的验证链，都在 `.workbuddy-ai/tmp/` ：

| 脚本  | 作用  |
| --- | --- |
| `hs_vm_decode.py` | 30 组译码公式的正向/逆向实现 + 往返自校验 |
| `hs_vm_restore.py` | 端到端还原器：Unicorn 抓指令序列 → 公式交叉验证 → handler 反汇编 → 重编码回代 |
| `hs_vm_verify.py` | 语义等价验证：动态执行结果 vs 还原语义复算 |

跑 `hs_vm_restore.py` ，Unicorn 从分发器入口 `0x140F26FF0` 起跑，按入口真实语义布置栈帧和 PEB，hook 三类派发跳转 `jmp rax/rcx/rdx` （ `ff e0/e1/e2` ），抓出这个被保护函数的完整 VM 指令序列：

```
#  取指点       VPC        opcode  公式handler  动态handler  一致
1  0xF27298   0xF2827E   AF53     0xF27798     0xF27798      OK
2  0xF277D0   0xF28285   5AFF     0xF277F8     0xF277F8      OK
3  0xF27819   0xF2828B   B9D4     0xF27490     0xF27490      OK
4  0xF274BA   0xF2828D   A229     0xF27B10     0xF27B10      OK
5  0xF27B4F   0xF28294   9380     0xF27B78     0xF27B78      OK

译码公式命中: 5/5
重编码回代: 5/5 一致, VPC 严格递增
VM 函数体字节码范围: 0xF2827E..0xF28296 (24 字节, 5 条)
```

这里 5 条的落点全部由译码公式独立算出，和动态执行的真实跳转逐条吻合——不是拿动态结果反推公式，而是两套独立方法算出同一个值。第 5 条 `0xF27B78` 是退出例程（保存现场、从 `[rbp]` 取返回地址、重算 VPC 后返回），前 4 条是计算指令。

逐 handler 反汇编，4 条计算指令的语义还原如下：

| #   | handler | 反汇编关键片段 | 还原语义 |
| --- | --- | --- | --- |
| 1   | 0xF27798 | `mov rdx,[rdi+rax]; xor rdx,rcx; lea rbp,[rbp-8]; mov [rbp],rdx` | `PUSH(vmreg[slot] ^ imm64)` |
| 2   | 0xF277F8 | `mov eax,[rsi]; dec; add 0xC71E7EB9; add 0x29376253; inc; dec; mov [rbp],rax` | `PUSH(imm32 化简值)` |
| 3   | 0xF27490 | `mov rcx,[rbp]; mov rdx,[rbp+8]; add rdx,rcx; mov [rbp+8],rdx; lahf` | `ADD 栈顶两数, 存 OF` |
| 4   | 0xF27B10 | `mov rdx,[rbp]; xor rdx,rcx; mov [rdi+rax],rdx; lea rbp,[rbp+8]` | `vmreg[slot] = POP() ^ imm64` |

操作数从字节码解析（slot 字节 = 长度字节经 `xor/add/xor` 逆变换，imm32 = 变形值低 32 位，高 32 位是 `imm*0x22F6C21D` 的校验）：

```
VM 函数体字节码: 53 af e9 2a 98 59 2d ff 5a c5 4f 25 10 d4 b9 29 a2 9b 60 f0 3e e9 80 93

#1  op=AF53  slot=0x70  imm64=0xD4D210C22D59982A
#2  op=5AFF  imm32 化简: 0x10254FC5 -> 0x007B30D0
#3  op=B9D4  ADD
#4  op=A229  slot=0x78  imm64=0xDA89FAE0E93EF060
```

### 还原结果和真实执行对不对得上

`hs_vm_verify.py` 做语义等价验证：同一组输入寄存器初值，让两条独立路径算出函数最终状态。

路径 A（动态黑盒）：Unicorn 真跑解释器，在 #1 handler 的 `mov rdx,[rdi+rax]` 处抓到 `vmreg[0x70]=0xD4D210C2BD59882A` 、异或立即数经变形得 `0xD4D210C2D4D210CA` ，在退出 handler `0xF27B78` 入口 dump 最终 VM 栈。

路径 B（静态还原复算）：按 4 条还原语义用 Python 算——

```
#1  PUSH(vmreg[0x70] ^ imm) = 0xD4D210C2BD59882A ^ 0xD4D210C2D4D210CA = 0x0000000090001000
#2  PUSH(imm32)            = 0x00000000007B30D0
#3  ADD(push1 + push2)     = 0x00000000907B40D0
#4  vmreg[0x78] = POP() ^ imm64_4
```

比对结果：

```
#1 还原异或公式 == 动态实算                OK   (0x90001000)
#3 还原ADD结果 == 动态最终栈顶             OK   (0x907B40D0)
译码公式命中 5/5                            OK

关键等式: 动态栈顶 0x907B40D0 == 还原(push1+push2) 0x00000000907B40D0
结论: 3/3 项一致 => 还原算法正确还原示例程序语义
```

`#3` 的 ADD 结果和动态栈顶逐位相等，是这次验证最关键的一条：它说明还原出的语义不仅形似，执行结果和真实 VM 完全一致。 `#4` 是寄存器写回加弹栈，把 `POP() ^ imm` 写进 `vmreg[0x78]` ，栈顶回落到 ADD 结果，这和动态栈状态也对得上。

## 完整性提示框的定位

实测反馈过一个问题：进程不退出，但弹一个模态框——

> could not verify its output components. Please restart... or reinstall the official release.

这应该是完整性自检失败提示。定位过程也是一套从字符串到调用者的调试链。

**第一步，字符串定位。** 字符串在 RVA `0xA42650` （UTF-16LE），原版加壳磁盘文件里不存在，说明被壳加密，交权后才解密到应用层。

**第二步，精确 xref。** 从整个映像里扫 rip-relative 引用模式（ `48/4c 8d/8b` ，ModRM & 0xC7 == 0x05），命中 2 处，都在 `0x18FB00` 函数内（ `0x18FB46` / `0x18FC16` ）。

**第三步，看函数结构。** `0x18FB00` 的流程是：构造 CString → OutputDebugStringW → AfxGetMainWnd → IsWindowVisible → MessageBoxW。唯一的全局写入是开头的 one-shot guard（ `lock cmpxchg @0x18FB15` ）。不改校验结果、不改业务状态，是个纯显示函数。

**第四步，动态抓调用者。** 在 `0x18FB00` 入口下硬件断点，抓到返回地址 `[rsp] = 0x140E45C93` ，落在 `.hpx` VM 区，由 VM 的 `call [rsp+0x4D0]` 间接调进来。所以完整性判定在 VM 解释器内部，判定失败后走这个报告函数弹框。

对照一下路径 A 的判定函数 `0x2D76B0` ，它的 4 个子校验逐个下硬件断点，全部返回 1（通过）。弹框跟路径 A 无关，来自 VM 内部另一条判定链。

校验的对象从同族字符串能看出个大概： `MSIComponentID` （0xA50F58）、 `Could not read OCR language-data component table` （0xA68810 起）、 `The installed update configuration is missing or invalid` （0xBA34F0），加上子校验现场 `cmp eax,4` / `cmp edx,0x2000` 这类计数和阈值比较，指向应用内部"输出/语言组件表"的存在性、数量和边界检查。

### 抑制显示

把错误报告函数入口首字节改掉：

```
; 0x18FB00 入口
; 原:  40    push rbx
; 改为: C3    ret
```

caller 用 `call` 压了返回地址，callee 直接 `ret` 栈平衡是安全的。 `suppress_integrity_dialog()` 固化了这个补丁， `--keep-dialog` 可以恢复原行为做对照。受控实测：基线枚举到 2 个 `HyperSnap 10` 顶层窗口（主窗口 + 错误框），补丁后只剩 1 个主窗口，程序继续跑、不崩。静态字节复核： `[0x18FB00] = 0xC3` 。

## 验证结果

| 项   | 结果  |
| --- | --- |
| 产物大小 | 30,433,280 字节 |
| EP  | RVA 0x910320 |
| .text 逐页比对 | 2580 / 2580 页一致 |
| 结构校验 | 14 / 14 通过 |
| .pdata | 33,633 条记录全部合法 |
| 普通导入 | 46 个描述符 / 3790 thunk |
| 延迟导入 | 3 个描述符 / 15 thunk（保留原值） |
| 启动链 | OEP → cookie → crt → wWinMain 桩 → wWinMain 体，全部命中 |
| VM 函数 #1 | 命中并返回 1，走成功分支 |
| 进程退出 | exit 0，无异常 |
| 可复现性 | GUI 产物与命令行产物逐字节相同（SHA-256 一致） |

14 项校验有判别力：真脱壳产物全过，早期基于 dump 修的产物因为缺 `.hpx` 真实数据而失败。  
无头环境下不显 GUI 是环境限制，原版加壳程序在同样目录、甚至在真实安装目录，也是 `rc=0` 静默退出、不出窗口，跟脱壳质量无关。

加壳文件是商业软件，此文仅供参考，不提供附件。有请大侠斧正
