---
title: 【看雪】693 个函数：一次高通 ABL 的全量审计，与七条被推翻的线索
source: https://bbs.kanxue.com/thread-293811.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-08T08:30:50+08:00
trace_id: 133f07b6-a216-46eb-8850-a2eed49d432f
content_hash: 040487b9fd9008db0c06be51557e6fae70f76766a7efad1309250d2c9e335ebb
status: synced
tags:
  - 看雪
  - 漏洞分析
  - 硬件逆向
series: null
feed_source: 看雪·Android安全
ai_summary: 高通 ABL 镜像的 693 个函数全部审计后，未发现可从 fastboot 或普通 Android 应用直接到达的提权链；8 个可疑点最高只到 DoS，7 处“疑似后门”的路径全部被上游条件挡住。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81fc-8a5d-d9e5623c16d3
ioc:
  cves: []
  cwes: []
  hashes:
    - fbd93f0aea6f150e9332bb610a5b5750
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 高通 ABL 镜像的 693 个函数全部审计后，未发现可从 fastboot 或普通 Android 应用直接到达的提权链；8 个可疑点最高只到 DoS，7 处“疑似后门”的路径全部被上游条件挡住。
> 
> - **覆盖即结论强度：** 先扫危险函数只覆盖了 173/693（25%），而且其中 241 个 sink（危险函数调用点）全是误报；改为按地址逐函数全量过完，分四类判定（SAFE 593 / INFO 63 / SUSPECT 8 / LEGACY 29），没有“跳过”档。
> - **公共输入面：** 分发器（`0x57e80`）是一张 42 项 `{name,handler}` 平表，本身无鉴权；`download:` 后紧跟任意命令，handler 即可拿到全可控的缓冲指针与长度，因此所有检查都压在 handler 里。
> - **唯一形态成立的点：** `oem catrb` 分配只取计数低 7 位（≤254 B），写入却用 16 位计数（≤0xFFFF×2），最多约 128 KB 受控堆越界写，且锁定机加 USB 即可触发；但提权需堆布局 groom，仅记为 High，未写复现。
> - **被推翻的关键链：** devinfo magic 命中即跳过 TEE 校验，但写 devinfo 又需先过读 `[0xd3ffd]` 的 flash 门而循环依赖；且本机 `SecurityFlag` bit7=1 走 QSEECOM/RPMB，该分区只是非安全态兜底。
> - **三条教训：** 同一字节有多种寻址编码（立即数搜不到写入点）、形似原语必须验语义（`0x160/0x168/0x1e29c` 分别对应 memcpy/setmem/comparemem）、寄存器极性必须验到跳转方向；全局结构身份必须找到 `str` 初始化点，不能靠用法推断。

> 作者：iskoishi  
> 日期：2026-12-06  
> 标签：Android 安全 / Bootloader / 固件安全 / 逆向工程 / 高通  
> 原创声明：本文为作者原创。

## 摘要

我把一部零售机 ABL（Android Bootloader，高通平台 `abl.elf` ）拆到函数级，693 个函数全部过了一遍，没有漏项。结论是： **没有找到可以从 fastboot 或普通 Android 应用直达的提权链**；8 个可疑点里，5 个是"无鉴权的设计面"（开 UART、导日志、写 NVRAM 单字节），2 个是内存安全问题（一个堆越界写、一个栈溢出），后者都受堆布局或编码限制，属于 DoS 及以下，提权未验证；还剩 1 个数据源不可达，留档而已。

更有价值的是另一面：有七处代码"看起来像后门"——magic 匹配就跳过 TEE 校验、未签名镜像放行、可写的状态分区——追下去全部被上游条件挡住。这七个负结论，连同七次误判，本文一并写出来。

素材全部来自官方公开发布的固件。文中不含可执行的利用代码；两处内存安全问题的复现细节留给厂商核对。

## 一、为什么做全量

起因是社区传言：某机型发布当天就有人解锁 bootloader。bootloader 解锁意味着能刷任意镜像、能改分区，对研究者的诱惑很大。传言最常见的版本是"厂商在 bootloader 里留了后门"。

我一开始也按"找后门"的思路做：扫危险函数（ `memcpy` 、 `sprintf` 、 `strcpy` ）、看谁没检查长度。做了一轮，命中 241 个"疑似 sink"，逐个看完全部是误报。

问题出在覆盖率上。那时候我手里有一个 693 个函数的清单，把"已审"的账算了一下： **真正逐函数看过上下文的只有 173 个，25%**。剩下的 520 个里，有 241 个被标成"SINK 已看，非深挖"——这个标签本质上等于没看。

所以改了做法：不挑函数，按地址顺序全量过。693 个，一个不剩。

这个决定花了两个星期，但它是这篇文章能写出来的唯一原因。 **安全审计的结论强度，取决于分母，不取决于最漂亮的那个样本。**

## 二、素材与判定口径

### 2.1 素材

| 项   | 值   |
| --- | --- |
| 镜像  | `abl.elf` （OS4.0.29，madrid 平台） |
| 文件大小 / md5 | 335,888 B / `fbd93f0aea6f150e9332bb610a5b5750` |
| 压缩  | LZMA @ `0x3078` ，解压后 1,093,832 B |
| 解析约定 | `file_off = VA + 0xb8` （本固件特性，先验证再用） |
| 函数总数 | 693 |

顺带纠正一个我自己早前的错误：OS2.0.6 的 `abl.elf` （208,896 B，md5 `bb9962ca…` ）和 OS4.0.29 **不是** 同一份代码。前者解压 897,224 B，搜不到 `SECINFO-BOOT!`，也没有 `oem catrb` ，是更早的分支。版本差异会直接决定漏洞在不在，别拿一个版本的结论套另一个。

### 2.2 判定口径

693 个函数，每个必须落到四类之一：

-   **SAFE**：读过完整函数，调用约定清楚，无可控输入到达危险原语。593 个。
-   **INFO**：有可疑形态但不构成缺陷（死代码、只读、需要不存在的调用者）。63 个。
-   **SUSPECT**：有可论证的缺陷，需要单独成文。8 个。
-   **LEGACY**：早期已有专档的函数，不重复判定。29 个。

这套口径的关键是 **没有"跳过"这一档**。审不动就写"审不动，原因是什么"，而不是留空——留空会在下一次统计里变成"已覆盖"。

### 2.3 工具

都是自己写的，AArch64 用 capstone：

-   `rawdis.py` / `fn.py` ：按 VA 切片反汇编，识别函数边界（这个镜像没有符号表，边界靠 `stp x29,x30` 序言 + `ret` + 调用图交叉校验）。
-   `coverage.py` ：台账。解析各批次报告的表格，算覆盖率， `next 20` 直接吐下一批待审函数。
-   `check_batch.py` ：校验子代理交上来的报告——条数、判定分布、有没有重复 VA。子代理会偷懒，这个脚本是防它的。
-   `taint3.py` ：污点传播。源是 42 个 fastboot handler 的 `x0/x1/x2` ，遇到 `bl` 做寄存器失效，栈槽用括号感知的解析。它只作旁证，不作结论——原因见第六节。

## 三、攻击面地图

### 3.1 分发器

ABL 的 fastboot 命令表是一张 `{name_ptr, handler}` 的平表，步长 `0x10` ，从 `0xc99d0` 开始，共 42 项。分发器在 `0x57e80` ：

```python
57e8c  cbz  x20, 错误
57e90  ldr  x1, [x20, #8]      ; name
57e98  ldr  w2, [x20, #0x10]   ; name_len
57e9c  bl   0x32c0             ; AsciiStrnCmp
57ea0  cbnz x0, 0x57e88        ; 下一个
57eb0  ldr  x8, [x20, #0x18]   ; handler
57eb4  ldr  x1, [x10, #0x38]   ; arg1 = [0x108060] 下载缓冲
57ebc  ldr  w2, [x10]          ; arg2 = [0x108028] 已收字节数
57ec0  blr  x8
```

两个细节值得记住：

1.  **handler 的第二个参数是"上一次 download 收到的字节数"，第一个参数是下载缓冲指针。** 也就是说， `download:` 之后紧跟的任何命令，都能拿到一段攻击者完全可控的数据和长度。这是所有 handler 的公共输入面。
2.  分发器本身没有任何鉴权分支。它不是"忘了检查解锁状态"——它就是一张路由表。检查必须在 handler 里，而 handler 有 42 个。

### 3.2 全部 42 条命令

| 命令  | handler | 类别  |
| --- | --- | --- |
| `flash:` | `0x59420` | 写分区 |
| `erase:` | `0x5b82c` | 擦分区 |
| `set_active` | `0x5749c` | 分区槽位 |
| `flashing get_unlock_ability` | `0x5be04` | 解锁  |
| `oem unlock` | `0x5be64` | 解锁  |
| `oem lock` | `0x5c080` | 解锁  |
| `oem catrb` | `0x5c118` | AVB 索引 |
| `boot` | `0x5c664` | 启动  |
| `oem enable-charger-screen` | `0x5c82c` | 显示  |
| `oem disable-charger-screen` | `0x5c8a4` | 显示  |
| `oem off-mode-charge` | `0x5c91c` | 充电  |
| `oem select-display-panel` | `0x5caa8` | 显示  |
| `oem set-hw-fence-value` | `0x5cf64` | NVRAM |
| `oem set-display-op-mode` | `0x5d14c` | NVRAM |
| `oem set-gpu-preemption` | `0x5d320` | NVRAM |
| `oem device-info` | `0x5d4f8` | 信息  |
| `oem hwid` | `0x5d63c` | 信息  |
| `oem ramdump` | `0x5d70c` | 调试  |
| `oem fbreason` | `0x5d830` | 信息  |
| `oem poweroff` | `0x5d8d4` | 电源  |
| `oem getguid` | `0x5d92c` | 信息  |
| `oem edl` | `0x5da60` | 下载模式 |
| `oem dm-verity-enforcing` | `0x5dbe0` | AVB |
| `oem lkmsg` | `0x5dc84` | 日志  |
| `oem lpmsg` | `0x5dd0c` | 日志  |
| `oem uefilog` | `0x5dd94` | 日志  |
| `continue` | `0x5dee4` | 启动  |
| `reboot` | `0x5df94` | 电源  |
| `oem uart-enable` | `0x5dff4` | 调试  |
| `oem idmgr-get-token` | `0x5e22c` | 解锁  |
| `oem idmgr-set-auth-token` | `0x5e464` | 解锁  |
| `oem idmgr-check-auth-token` | `0x5e77c` | 解锁  |
| `oem shouhoujiance` | `0x5e7f0` | 日志/诊断 |
| `reboot-bootloader` | `0x5eb5c` | 电源  |
| `getvar:` | `0x5ebb4` | 变量  |
| `download:` | `0x5ef04` | 传输  |
| `oem audio-framework` | `0x5f208` | 音频  |
| `none` / `unknown` | `0xc2144` / `0x79b36` | 占位  |
| `snapshotted` / `merging` / `cancelled` | `0x657fa` / `0x639aa` / `0x7c00e` | 快照状态 |

42 项里，真正处理攻击者数据的只有十几条。其余是状态查询、电源控制、占位符。审计资源应该按"处理数据的条数"分配，不是按"命令条数"。

### 3.3 原语语义表

这张表是后面所有结论的地基，也是我踩坑最多的地方。同一个镜像里，长得像 `memcpy` 的东西有五种：

| VA  | 真实语义 | 契约  |
| --- | --- | --- |
| `0x3840` | `memcpy(dst, src, n)` | 无重叠检查 |
| `0x24b0` | **`AsciiStrnLenS(str, max)` ，不是拷贝** | 返回 `min(strlen, max)` ，是长度 |
| `0x2664` | 双源双限拷贝 | 内部取 `min(dstMax, srcMax)` ，契约在调用方 |
| `0x2188` | `Ucs2StrCpy(dst, dstMax, src, srcMax)` | **dstMax 单位是字符** （×2 字节） |
| `0x40f0` | `AsciiSPrint(dst, size, fmt, …)` | size 单位是 **字节** |
| `0x3688` | `AsciiToUcs2(src, dst)` | **没有 dstMax**，写 `2*(strlen+1)` |
| `0x160` / `0x168` / `0x1e29c` | `CopyMem` / `SetMem` / `CompareMem` | 三者形态接近，混了必错 |

`0x24b0` 这一条尤其致命。我有一版污点引擎把它当"带容量限制的拷贝"，结果一批调用点的结论是反的。改过来之后，同一个引擎对已知漏洞的回归才恢复正常。

## 四、八个可疑点

按严重度排，但请看每一条的"实际影响"那一栏——标题党式的"高危"在这里没有意义。

### 4.1 oem catrb：未认证的堆越界写（High，提权未验证）

这是全镜像里唯一一个我认为"形态成立、影响未定"的点。

命令的语义是清理 AVB 回滚索引。它先读一段由 `download:` 送进来的数据，把每个字节转成两位 ASCII hex 存进堆缓冲，再拿这张表去比对 devinfo 里的索引。

问题在分配和写入的宽度不一致：分配量只取了计数值的低 7 位（有效范围 ≤ 254 字节），写入循环用的却是完整的 16 位计数（≤ 0xFFFF × 2 字节）。两者差出来的部分，就是最多约 128 KB 的堆越界写，内容受输入控制（每个字节只能表达 4 bit，因为转成了 hex）。

触发不需要解锁状态：分发器不查，handler 全链没有 `[0xd3ffd]` 检查。所以"锁定机 + 物理 USB + fastboot"就能到。

**为什么只给 High 不给 Critical**：确定性的是 DoS（越界写穿到 pool 头就是崩溃）。要变成提权，得在 ABL 的 pool 上做 groom，让越界区覆盖一个可被后续消费的结构——这一步我没有做，也不打算在没有厂商参与的设备上做。所以文里不写复现步骤。

### 4.2 oem uefilog：UCS2 转换栈溢出（中）

handler 在 `0x5dd94` ，把用户串转成 UCS2 存进栈缓冲，走的是 `0x3688` ——没有目标容量的那个。同族 28 个调用点我全查了，只有这一个没做长度钳制。

能写 `2*(strlen+1)` 字节，栈上余量远小于此。但两个限制把影响压到了 DoS：转换结果必须是合法 UCS2（ASCII 输入天然满足，所以这条其实不构成阻碍），以及 PAC/栈 cookie 的实际状态——本镜像的 canary 初值是写死的常量，且镜像里没有设置 PAC 密钥的指令，理论上可绕。真要做代码执行，还得先过 4.1 那样的堆布局问题。

写出来是因为它是"典型缺陷"，不是因为它好用。

### 4.3 五条"无鉴权的设计面"

这些不是内存安全，是权限模型问题。它们的共同点是：handler 里确实没有解锁状态检查，也确实产生了副作用。区别只在副作用够不够狠。

| 命令  | 副作用 | 实际影响 |
| --- | --- | --- |
| `oem uart-enable` | 打开 UART 并强制重启 | 调试面暴露，需要物理接触；可作为后续攻击的辅助 |
| `oem shouhoujiance` | 导出 blackbox 日志 | 信息泄露，量大时可拖垮（4 KB 读 + 块数×0x1000 分配） |
| `oem set-hw-fence-value` | 写 NVRAM，值 0/1 | 低   |
| `oem set-display-op-mode` | 写 NVRAM，白名单 4 值 | 低   |
| `oem set-gpu-preemption` | 写 NVRAM，值 0/1 | 低   |

我把它们归为"设计面"而不是漏洞：厂商显然认为这些命令在锁定状态下可用是合理的（否则会加检查）。但"没加检查"和"故意不加"在二进制里长得一模一样，所以只能如实记录，让厂商自己认领。

### 4.4 0x42b08：TLV 解析栈溢出（INFO，数据源不可达）

一个经典形态：记录里有一个 1 字节的长度字段， `memcpy` 到一个只剩 0x40 字节余量的栈缓冲，最大越界 191 字节，能覆盖保存的 `x19` – `x30` 。

看着很香。但数据源追不到：唯一有内容的路径要求 SECINFO 校验失败（正常设备必过），失败分支用的缓冲 `0xda177` 在全镜像里 **没有任何写入点**，恒为 0。长度 0， `memcpy` 不执行。

留档，因为"这个函数有 bug"和"这个 bug 能被打到"是两件事。

## 五、七个被推翻的"后门"

这一节是全文的重点。以下每一处，初看都像厂商留的门。

### 5.1 devinfo 分区信任链：magic 匹配就跳过 TEE

`0x5458` 是 boot 主流程（PE entry `0x1a58` 直接 `b 0x5458` ）。它先从 `0x1b1d4` （ `VBRwDevice` 协议，GUID `8E5EFF91` ）读 0xD10 字节到 `0xd3ff0` ，然后：

```python
5820  bl   CompareMem          ; "ANDROID-BOOT!" vs [0xd3ff0]
5824  cbz  x0, 0x58e4          ; 命中 → 跳过后面整段
58a0  bl   0x1b714             ; （跳过）向 TEE 要解锁状态
58c0  strb w8, [x20, #0xd]     ; （跳过）写 [0xd3ffd]
```

也就是说： **只要分区里的 magic 对、 `+0xD` 是 1，ABL 就按"已解锁"处理，不向 TEE 核实。** 后面 flash 门 `0x59798` 读的正是 `[0xd3ffd]` 。

如果这是终点，那就是个完美后门。它不是，因为写 devinfo 需要先过 flash 门，而 flash 门读的就是 `[0xd3ffd]` ——循环依赖。真正的入口只能是 TEE 说"已解锁"，或者一个能绕过 flash 门的写原语。

还有一层： `RWDeviceState` 的后端由签名 DTB 里的 `SecurityFlag` bit7 决定，bit7=1 走 QSEECOM/RPMB，bit7=0 才落到 devinfo 分区。本机配置是 `0xC4` ，bit7=1。 **devinfo 只是非安全态设备的兜底**，零售机走不到。

这条链在代码层面是真的，在设备层面是死的。区别就在于"谁决定后端"这个变量不在 ABL 里。

### 5.2 boot-order / 未签名 loader

思路：改启动项，让 ABL 去加载一个未签名的镜像。

ABL 里既没有 `BootOrder` ，也没有 `LoadOption` 的处理；它 **根本不调用** `gBS->LoadImage` / `StartImage` （表偏移 `+0xc8` / `+0xd0` ，注意 UEFI 表头有 0x18 字节，早前按 `+0xb0/+0xb8` 算过一版是错的）。normal / fastboot / recovery 三条路最后都汇到 `0x224c8 → LoadImageAndAuthVB2 → avb_slot_verify` ，锁定状态下 fail-closed。

那 `OsIndications` 那套 FW UI 呢？那是 UEFI 侧 DXE 的事，不是 ABL。两者不在一个进程里，也不共享变量服务——ABL 自己实现了一套精简的 UEFI Runtime，只挂了 15 个标准服务，没有私有协议面。

### 5.3 MiToken：密码学闭环

`oem unlock` 的终点是 `VerifyAvbPermission` ，参数由调用方直接传入——看起来很可疑，攻击者传什么就是什么。

追下去：provider 是 `uefi.elf` 里的 `MiTokenDxe` ，验证是 RSA-2048 PKCS#1 v1.5，签名覆盖本机的 GetToken 串（含 16 字节 RNG）。串是一次性的，签名不能重放，也不能离线伪造。失败直接 `ResetSystem(2)` ，中间没有可绕的分支。

这是标准做法，做得也对。

### 5.4 download: 路径：三道检查 + min 记账

`download:` 是所有 handler 的数据来源，也是我最想找洞的地方。

链是： `0x5ef04` handler → 三道检查（长度 ≥ 9、解析溢出置 -1、 `size ≤ max` ）→ `max = 0.75 × 可用内存` ，下限 64 MiB、上限 1.5 GiB、4 KB 对齐 → 分配 → `0x57a2c` 接收时取 `min(剩余, 包长)` 。

分配大小是 `max` ，接收永远不超过 `max` 。 `buffer[len] = 0` 这个惯用法在恰好写满时会越界 1 字节，但没有可观测后果。

**全链无越界。这条线关掉。**

### 5.5 UCS2 全族 28 个调用点

`0x3688` 没有目标容量，所以每个调用点都得自己钳。28 个点：9 处源是常量串，17 处有 `cmp xN, #0x48; b.lo` 守卫（或等价 thunk），1 处没有——就是 4.2 那个。

其中一个点特别像洞： `0x2679c` ，余量恰好 0x90 = 144 字节，写入 0x47 字节的 UCS2 正好 144 字节，canary 刚好不碰。差一个字节就是溢出，但它就是差这一个字节。

### 5.6 secinfo 分区

`0x42b08` 的数据源我一开始怀疑是 secinfo 分区——temp root 能写，那就成了"可写分区 → 栈溢出"。

查完：全镜像里引用 secinfo 的只有 `0x42e2c` 一处； `0x108a10` 是 HwCountry 输出缓冲，`.text` 内没有 store； `0x42b08` 的唯一非零源是 idmanager TA 的响应，TA 在 `tz.mbn` 里，静态不可见。

temp root 写 secinfo，最坏只能翻一个单字节标志，效果是 DoS。不能伪造 secid，也不能伪造 hwlevel。

### 5.7 idmanager 的 RPMB 写

这条路看起来最像"标准利用"：Android root → QSEECom → `rpmbWrite` → 改 auth token → ABL 认账。

查完： `rpmbRead` / `rpmbWrite` 固定读写 sector `0x12` （FastbootFlag），而 auth token 在 sector 0 / 3，区域根本不重叠； `_ecc_validate_raw_data` 强制签名长度 `0x40` ，公钥是编译期常量； `installAuthToken` 把入参当单个 type-0x0b payload，塞不进额外的 TLV。

**改 token 这条路不成立。**

### 5.8 解锁状态链的整体形状

把所有环连起来：

```python
TEE fuse → SCM → 0x1dc28 ReadSecurityState (GUID 77ED108D)
        → 0x1b714 (status & 0x47 == 0x40 → unlocked)
        → 0x58c0 strb w8, [x20, #0xd]     ; [0xd3ffd]
        → 0x1b1d4 SetDeviceUnlock(…, 0xd10)
        → 固件持久化 → 0x59798 flash 门
```

每一环都在 ABL 里，除了第一环。第一环在 TEE，fuse 在更下面。ABL 侧没有任何一处能在"没解锁"的前提下把这根链掰弯。这跟标准 QTI 实现没有结构差异——不是厂商特漏。

## 六、七次误判

全量审计的另一半产出是错误清单。以下七条每一条都让我得出过错误结论，其中三条进了正式报告又被撤回。写出来比藏起来有用。

| #   | 当时的判断 | 实际情况 |
| --- | --- | --- |
| 1   | 字符串 `"capp"` 是命令名 | 指针少加了 `0xb8` ，它其实是 `"EDL"` |
| 2   | `gST + 0x68` 是私有协议方法槽 | 标准 `ResetSystem(ResetType, Status, Size, Data)` ，三处调用全合规 |
| 3   | `[0xd3ffd] == 0` 时直通 EDL | 极性读反了， `cset` 在另一侧 |
| 4   | devinfo 可伪造 → 可解锁 | flash 门禁在读之前，循环依赖；且后端是 RPMB |
| 5   | `0x800` 长度导致栈溢出 | 那是 `SetMem` （memset），不是 `CopyMem` ；且长度是 `0x168` |
| 6   | `w21` 是攻击者可控的索引 | 它来自分区表字段 `[x22+0xc8]` |
| 7   | `[0xd3ffd]` 没有任何 0 写入点 | 用 `[x20, #0xd]` 偏移寻址，搜立即数 `0xffd` 永远搜不到 |

### 6.1 三条硬教训

**一、同一地址有多种寻址编码。** `[0xd3000, #0xffd]` 、 `[0xd3ff0, #0xd]` 、 `adrp + add` 出来的是同一个字节。只按一种形态搜，会得到"没有写入点"这种结论，而它是错的。要么全形态覆盖，要么先做 adrp 回溯算绝对地址。

**二、长得像的原语必须验语义。** `0x160` = `CopyMem` 、 `0x168` = `SetMem` 、 `0x1e29c` = `CompareMem` ，反汇编里都是三个参数一次 `bl` 。混淆一次，结论就反了。

**三、寄存器极性必须验到跳转方向。** `cbz` / `cbnz` / `tbz` / `tbnz` 跳向哪一侧，决定了"检查通过"还是"检查失败"。我在这上面栽了两次，其中一次把"锁定"读成了"解锁"。

### 6.2 一条更贵的教训：用途不能推断身份

`[0x1080a0]` 在镜像里被反复以 `[x8, #0x68]` 的形式调用，看起来像一个自定义协议。我据此写了一整篇分析，结论全错。

它的唯一初始化点在这里：

```python
1ab8  ldr x8, [x19, #0x60]
1ac0  str x8, [x9, #0xb0]   ; [0x1080b0] = gST->BootServices
1ae0  ldr x8, [x19, #0x58]
1ae8  str x8, [x9, #0xa0]   ; [0x1080a0] = gST->RuntimeServices
```

UEFI System Table 的 `+0x58` 是 RuntimeServices， `+0x60` 是 BootServices。 `+0x68` 落在 `EFI_RUNTIME_SERVICES` 的 `ResetSystem` 槽上。

**"某个全局是某结构"必须先找到它的初始化点（ `str` 到该地址），不能靠"用法长得像"推断。** 这条规则后来救回了后面所有批次的判断。

## 七、边界：这份审计没有覆盖什么

一份全量审计报告，最该说清楚的是它的边界。

1.  **TEE 侧不可见。** `tz.mbn` 是签名后的二进制， `idmanager` 、 `uefisecapp` 的内部逻辑只能从 ABL 侧的调用契约反推。任何"TA 返回可控"的假设都没有证据。
2.  **XBL 不在素材里。** OS4.0.29 的镜像集不含 XBL， `uefi_dtb` 的运行时校验者是谁，静态不可达。
3.  **两处内存安全问题没有动态验证。** 我没有在真机上触发 4.1 和 4.2，也没有做堆布局实验。所以它们的严重度是"静态可论证"，不是"已验证可利用"。
4.  **版本边界。** 全部结论基于 OS4.0.29 的 `abl.elf` 。OS2.0.6 是另一份代码，有命令缺失（ `catrb` 、 `idmanager` 、 `uefi*` 系列都不在），不能互推。
5.  **693 个函数是"这个镜像里的函数"。** 间接跳转表（ `blr x8` 型分发）背后的目标，如果不在调用图里，可能没有被计入 693。这类间接面我单独扫过一遍（ `indir_triage.py` ），没有新增可达路径，但这不是形式化证明。

## 八、披露

-   本文基于官方公开发布的固件，全部为静态分析。
-   第 4.1、4.2 两节不含复现步骤、不含偏移序列、不含构造方法。原因不是证据不足——完整的指令级证据（文件、偏移、指令窗口、调用链）在内部档案里，厂商可以核对。
-   没有向任何第三方提供工具、模块或 payload，也没有在非自有设备上执行过任何步骤。

## 九、这轮审计真正的收获

不是那 8 个点。是三个东西：

**第一，分母。** 173/693 和 693/693 是两种不同性质的结论。前者是"我看了我最想看的地方"，后者才是"这个镜像里没有"。

**第二，负结论也是结论。** 七条"看起来像后门"的路，每一条都能写成一个吓人的标题。把它们逐条推翻，价值不低于找到一个洞——因为它把"厂商留后门"这个模糊的怀疑，变成了"这个变量不在 ABL 里"这个具体的事实。

**第三，错误清单。** 七次误判里有三次进了正式报告。审计者的可信度不来自"我没犯过错"，来自"我知道我在哪里犯过错，以及怎么发现的"。

* * *

### 附录：数据

| 项   | 值   |
| --- | --- |
| 函数总数 / 已判定 | 693 / 693 |
| SAFE / INFO / SUSPECT / LEGACY | 593 / 63 / 8 / 29 |
| fastboot 命令 | 42  |
| 独立报告 | 144 份 |
| 主代理逐条复核的 SUSPECT | 8 / 8 |
| 动态验证 | 0   |

工具链（自写，Python + capstone）： `rawdis` / `fn` / `coverage` / `check_batch` / `taint3` / `indir_triage` / `global_writes` 。  
global_writes\`。
