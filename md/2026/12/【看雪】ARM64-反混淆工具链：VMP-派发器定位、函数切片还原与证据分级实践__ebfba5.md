---
title: 【看雪】ARM64 反混淆工具链：VMP 派发器定位、函数切片还原与证据分级实践
source: https://bbs.kanxue.com/thread-293947.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-19T17:12:37+08:00
trace_id: dd8bd5b7-b982-48e6-b86f-fe4f68d5f221
content_hash: 3e3fc076e31e4cdd9195b291845631c76c880b0a011ee6197c26fb83777ee574
status: synced
tags:
  - 看雪
  - Android逆向
  - 脱壳与加固
series: null
feed_source: 看雪·逆向工程
ai_summary: "**核心原则：先用结构证据证实、再谈语义，无法证实就保持 `unknown` 或跳过，绝不为了“成功率”强行 Patch 或编造结论。**"
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 0
  failed_urls:
    - fig1_vmp_dispatch.png
    - fig2_ollvm_patch.png
    - fig3_slice_restore.png
notion_page_id: 43b75244-d011-814d-a6c1-ec7c3a9e008d
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **核心原则：先用结构证据证实、再谈语义，无法证实就保持 `unknown` 或跳过，绝不为了“成功率”强行 Patch 或编造结论。**
> 
> - **工具链组成：** 一个面向 ARM64 ELF64 `.so` 的 MIT 开源 Python 3.10+ 工具链，包含 VMP 派发器静态扫描（`vmp_detect.py`）、函数切片识别与物理还原（`slice_rebuild.py` / `unsplit_patch.py`）、OLLVM 间接 BR 的 miasm 符号执行 Patch（`auto_patch_ollvm.py`）、Frida 动态事件采集、部分语义 IR 与 Unicorn 受控等价验证。
> - **证据分级：** 每项结论都附带来源标签——`static_only` / `static_and_dynamic` / `dynamic_only` / `static_decode_only` / `unknown`；IR 显式写入 `partial=true`、`not_original_source=true`，不冒充源码或完整 CFG。
> - **Patch 安全边界：** 仅改写 `BR`/`BRAA`/`BRAB`，且目标集合必须恰好为一个值；存在多目标、空目标或互相矛盾的常量目标时直接跳过或拒绝导入；目标若为下一条指令则写成 `NOP`，并按 4 字节对齐与 ±128MB 范围校验重新编码。
> - **验证口径：** `runtime_verify.py` 用退出码 0/1/2/3 区分 `pass`/`fail`/`inconclusive`/`error`，比较 `X0` 与双方所有被写内存字节；跑不起来、超时、跳到外部符号一律不算通过。
> - **实测数据：** 35 份真实 SO 基线中 19 份派发表成立（结构级结论，非“已完整还原”），续跑 35/35 命中缓存；sgmain 相对偏移跳表入度 62、去重 handler 69 个；metasec 指针表 48 handler、10 条未知指令；OLLVM 样本改写 205 处；切片还原新增 RX 段 `0x31A000`（约 282 KiB）。

> 使用说明：看雪发帖页（ `bbs.kanxue.com/thread-create-4.htm?type=2` ）支持 Markdown 编辑与“上传 MD”。发帖时可以从本文的 `## 一、` 开始导入正文，标题、分类和标签按下文建议填写。
> 
> 本文引用的三张成果图均来自真实 ARM64 SO 的分析或 Patch 结果：
> 
> -   `fig1_vmp_dispatch.png` ：VMP 相对偏移跳表与 handler 枚举；
> -   `fig2_ollvm_patch.png` ：OLLVM 控制流平坦化 Patch 前后对照；
> -   `fig3_slice_restore.png` ：函数切片物理还原后的新 RX 段与分支重定向。
> 
> 注意：看雪“上传 MD”通常不会自动上传本地图片。导入正文后，需要在编辑器中将这三张图重新上传，并替换对应的图片地址。三张图片与本文件放在同一目录，本地预览可以直接显示。

## 分类 / 标签建议

-   版块： **软件安全** → 技术文章 / 原创
-   标签： `ARM64` 、 `反混淆` 、 `VMP` 、 `OLLVM` 、 `静态分析` 、 `开源`

* * *

## 一、项目是什么

这是一个面向 **ARM64 ELF64 `.so`** 的反混淆工具链，目标可以概括成一句话：

> **找到混淆点，尽可能还原结构，并把每一项结论所依赖的证据讲清楚。**

项目目前把以下几类能力串在了一起：

| 方向  | 已实现的能力 | 输出或结论的边界 |
| --- | --- | --- |
| VMP 静态分析 | 定位疑似派发器，识别指针 handler 表、相对偏移跳表，枚举可达 handler | 属于结构级分析，不等于 VM 字节码和语义全部恢复 |
| OLLVM 控制流平坦化 | 使用 miasm 符号执行求间接跳转目标，对唯一、无冲突的 BR 目标进行 Patch | 多目标和冲突目标会跳过，不为提高数量强行改写 |
| 函数切片 | 识别碎片函数、共用尾块，生成逻辑函数清单，并可把切片物理搬入新 RX 段 | 遇到无法确定的间接控制流或不安全入口会报错或跳过 |
| 动态 Trace | 提供 Frida handler / BR 事件采集器，输出 NDJSON | 代码和离线格式已验证，作者当前环境尚未完成真机采集 |
| 部分语义 IR | 合并静态 handler、指令解码与可选动态命中次数 | 永远标记为部分 IR，不是源码，也不是完整 CFG |
| 运行等价验证 | 使用 Unicorn 比较原始 / Patch SO 的 `X0` 和全部被写内存字节 | 只代表指定入口、指定参数和受控执行环境，不代表完整 App 等价 |

项目地址：

-   GitHub： [https://github.com/potato-list/arm64-deobf-toolkit](https://github.com/potato-list/arm64-deobf-toolkit)
-   工具目录： `JavaScriptAPP逆向公司代码/APP 逆向混淆处理`
-   许可证： **MIT**
-   Python： **3.10+**
-   纯静态公共模块与 VMP 检测：只依赖 Python 标准库
-   miasm 符号执行：需要 `miasm` 、 `pyparsing`
-   Unicorn 受控运行验证：需要 `unicorn`
-   Frida 动态采集：需要 `frida` ，还需要可用的目标设备与 Frida 环境

它不是一个“输入 APK，输出原始源码”的一键脱壳按钮，也不试图制造这种假象。它更像一套面向逆向工程师的分析基础设施：

1.  能证明派发表成立，就输出表位置、目标集合和样本身份；
2.  只能确认部分指令，就只写能够确认的部分；
3.  指令解不出来，就保留 `unknown` 和原始 `.word` ；
4.  动态没有跑到，就明确写 `static_only` ；
5.  受控执行跑不完或跳到外部环境，就返回 `inconclusive` ；
6.  工具自身出错，就返回错误，不能伪装成“非 VMP”或“没有混淆”。

**“没有报错”不等于“还原成功”，“跑起来一次”也不等于“两个 SO 完全等价”。** 这是整个项目最基本的设计原则。

## 二、为什么要重新做一遍

ARM64 逆向脚本并不少，但真正放到多样本、多版本和持续修改的环境里，常见的问题并不是“少识别一条指令”，而是结论无法管理。

| 痛点  | 实际表现 | 本项目的处理 |
| --- | --- | --- |
| 只能跑单个样本 | 换一份 SO 就崩，无法区分“样本没有该结构”和“工具异常” | 批量并行、逐文件超时、异常隔离、独立状态记录 |
| 重复分析成本高 | 每次全量重跑，修改一个参数后又难以复用旧结果 | JSON 缓存与 `--resume` 断点续跑 |
| 旧缓存污染新结论 | 样本、参数或分析逻辑已经变化，仍复用旧结果 | 缓存键同时绑定样本 SHA256、分析参数和分析版本 |
| 结果不可比较 | 上次 20 个候选，这次 17 个，不知道差异来自哪里 | 版本化 JSON、固定报告顺序、样本身份和参数落盘 |
| “成功”口径含糊 | 没抛异常就被写成“已还原” | 静态、动态、未知和不可判定分别标注 |
| Patch 过于激进 | 多目标被随便选一个改成直跳，文件看似变小，实际运行直接崩 | 只接受唯一、无冲突且通过指令校验的目标 |
| 测试产生假通过 | 无依赖测试注入 stub，真实 miasm 用例也在同进程跑到 stub | 真实环境用例放进独立子进程，缺依赖直接失败 |

因此，本轮改造的重点不是“再多猜几种情况”，而是四件事：

-   **可批量**：一份样本失败，不拖垮整批；
-   **可回归**：同一个样本、同一组参数、同一个分析版本，应得到可比较的结果；
-   **可交接**：JSON 不只是给人看，也能被下游工具稳定消费；
-   **边界清楚**：结构级、语义级、动态命中和运行等价不混为一谈。

这里所说的“回归”，不是指每次都必须得到完全相同的文本，而是指：当结果变化时，可以追溯到样本内容、分析参数、分析逻辑版本或运行环境，而不是面对一个无法解释的数字。

## 三、工具链组成与数据流

### 3.1 目录结构

```bash
APP 逆向混淆处理/
├── arm64_common.py              # 公共 ELF64 / ARM64 模块，仅使用标准库
├── 函数切片/
│   ├── vmp_detect.py            # VMP 派发器定位、表解析、语义辅助与批量分析
│   ├── slice_rebuild.py         # 碎片函数切片识别与逻辑函数重建报告
│   ├── unsplit_patch.py         # 把切片物理还原到新 RX 段
│   └── ida_slice_rebuild.py     # IDA 侧辅助脚本
├── 对抗OLLVM混淆/
│   ├── auto_patch_ollvm.py      # miasm 符号执行、任务导入与 BR Patch
│   ├── batch_deobf_all.py       # OLLVM 批量调度与改写
│   ├── funcEngine.py            # 符号执行引擎
│   └── br_funcs.txt             # 函数入口或已解跳转任务列表
├── 动态分析/
│   ├── vmp_dynamic.py           # Frida handler / BR 事件采集，NDJSON 输出
│   ├── vmp_ir.py                # 生成保守的部分语义 IR
│   └── runtime_verify.py        # 原始 / Patch SO 的 Unicorn 受控执行比较
├── tests/                       # 单元、端到端、真实环境与全量样本测试
├── .github/workflows/tests.yml  # 不依赖私有样本的 CI 配置
└── 优化报告.md                   # 本轮工程化改造的完整记录
```

### 3.2 数据如何流动

```text
                        可选：Frida 动态事件
                       vmp_trace.ndjson
                              │
                              ▼
ARM64 ELF64 SO ──► vmp_detect.py ──► vmp.json ──► vmp_ir.py ──► ir.json
     │                  │               │
     │                  │               └──► vmp_dynamic.py 提取 hook 地址
     │                  │
     │                  └──► auto_patch_ollvm.py 可选导入唯一常量目标
     │
     ├──► slice_rebuild.py ──► 切片 / 逻辑函数分析报告
     │          │
     │          └────────────► unsplit_patch.py ──► 新的 patched SO
     │
     └──► auto_patch_ollvm.py / batch_deobf_all.py ──► 新的 patched SO
                                                │
                                                ▼
                                      runtime_verify.py
                              原始 SO 与 Patch SO 受控执行比较
```

图中的箭头代表可以衔接，不代表所有样本都应该把每一步跑一遍。例如：

-   普通非 VMP 样本没必要强行生成 handler IR；
-   多目标 BR 不应为了进入 Patch 阶段而被人为折叠成单目标；
-   函数切片报告和 OLLVM Patch 是不同层面的工作，不应混为同一个“成功率”；
-   没有真机 Trace 时，IR 仍然是合法输出，但证据等级只能是静态等级。

### 3.3 为什么抽取 arm64_common.py

早期多个脚本各自解析 ELF 和 ARM64 位模式，很容易出现“同一个函数在三份代码里有三种边界条件”的问题。现在公共模块统一提供：

-   ELF64 `PT_LOAD` / `PT_DYNAMIC` 解析；
-   section 与 dynamic 两路 `R_AARCH64_RELATIVE` 重定位读取；
-   BSS 区间、代码区间、虚拟地址到文件偏移转换；
-   `B` 、 `BL` 、 `B.cond` 、 `CBZ` 、 `TBZ` 、 `ADR` 、 `ADRP` 、 `LDR literal` 等判定；
-   `BR` 、 `BLR` 、PAC 相关间接跳转、返回与陷阱指令判定；
-   符号扩展和分支目标计算。

公共模块只依赖标准库。可以用禁用 `site-packages` 的方式直接验证：

```bash
python -S -c "import arm64_common; print('ARM64_COMMON_STDLIB_OK')"
```

需要说明的是，OLLVM Patch 侧仍保留部分独立实现，因为它对段元组、Patch 前置条件和历史行为有自己的约束。这里选择“逐步消除重复”，而不是为了形式上统一去冒险改变 Patch 语义。

## 四、环境准备与安装

### 4.1 获取代码

```bash
git clone https://github.com/potato-list/arm64-deobf-toolkit.git
cd "arm64-deobf-toolkit/JavaScriptAPP逆向公司代码/APP 逆向混淆处理"
python --version
```

如果只需要纯静态 VMP 检测和公共 ELF 模块，可以先不安装第三方依赖，直接运行：

```bash
python 函数切片/vmp_detect.py --help
python -m unittest discover -s tests -v
```

### 4.2 按能力安装可选依赖

真实符号执行与函数切片分析：

```bash
python -m pip install miasm pyparsing
```

Unicorn 受控执行验证：

```bash
python -m pip install unicorn
```

Frida 动态采集：

```bash
python -m pip install frida
```

IDA 辅助脚本需要在 IDA 的 Python 环境中运行，不是普通命令行脚本。

本轮优化记录中的完整依赖实测版本为：

| 组件  | 实测版本 |
| --- | --- |
| miasm | 0.1.5 |
| frida | 17.5.0 |
| unicorn | 2.1.4 |

这些版本是本次验证记录，不代表项目只对这三个小版本有效。遇到依赖问题，建议在 Issue 中附上 Python 版本、依赖版本、操作系统和完整错误信息。

### 4.3 输入文件要求

目标应是 **可分析的 ARM64 ELF64 SO**。如果文件仍被整体加密、压缩，或者关键代码页只在运行时解密，那么磁盘文件里根本没有对应明文指令，静态工具不可能凭空恢复。

建议始终遵循以下习惯：

1.  保留原始文件，不让任何 Patch 工具直接覆盖；
2.  记录原始文件 SHA256；
3.  为每一次 Patch 指定新的输出路径；
4.  将分析参数、JSON、Patch 日志和验证结果一起保存；
5.  不要把其他样本的地址、 `br_funcs.txt` 或 hook 偏移直接复制过来。

## 五、核心设计：结论必须带着证据一起走

### 5.1 证据分级

项目把“看见了什么”和“证明了什么”分开表达。部分 IR 中会出现以下等级：

| 标记  | 含义  | 不能推导出的结论 |
| --- | --- | --- |
| `static_only` | handler 来自静态表或相对偏移目标，本次没有动态命中证据 | 不能说明它在本次运行中执行过 |
| `static_and_dynamic` | 同时具有静态来源和本次 Trace 命中 | 只代表本次运行覆盖，不代表所有路径 |
| `dynamic_only` | 静态表未给出，但动态事件补充了该地址 | 不能反推出完整静态派发表 |
| `static_decode_only` | 指令完成静态解码，但本次没有该指令的动态命中 | 不等于动态执行验证通过 |
| `unknown` | 当前指令无法可靠解码，保留原始 opcode / `.word` 信息 | 不根据上下文编造助记符或操作数 |

`static_and_dynamic` 中的“dynamic”也不是“整个 handler 语义已被动态证明”。它表示相应地址或指令在本次采集里命中过，覆盖范围仍以事件记录为准。

### 5.2 部分 IR 不是反编译源码

`vmp_ir.py` 的输出显式包含：

```toml
partial = true
not_original_source = true
ir_version = vmp-partial-aarch64-1
architecture = aarch64
```

它表达的是：

-   当前识别到了哪些 handler；
-   每个 handler 的静态来源是什么；
-   本次 Trace 命中多少次；
-   单 handler 指令上限内解码出了哪些指令；
-   哪些位置仍然是 `unknown` 。

它不表达：

-   完整 VM 字节码语义；
-   完整原始控制流；
-   可重新编译的 C / C++ 源码；
-   与原程序在所有输入下等价的程序。

### 5.3 Patch 只接受可证明的最小改写

OLLVM Patch 的安全规则包括：

1.  只允许改写 `BR` / `BRAA` / `BRAB` 系列；
2.  改写前重新读取原地址上的 32 位指令，确认它确实属于允许范围；
3.  只有目标集合恰好为一个元素时才改写；
4.  多目标、空目标直接跳过；
5.  VMP JSON 中若存在互相矛盾的常量目标，导入阶段就拒绝 Patch；
6.  目标就是下一条指令时，可写成 `NOP` ；否则写成直接 `B` ；
7.  直接 `B` 仍受 ARM64 4 字节对齐与约 ±128MB 编码范围约束；
8.  输入 SO 只读，结果写到显式输出路径。

这套策略会牺牲“Patch 数量”，但能避免最危险的一种情况： **报告看起来漂亮，样本却已经被错误改写。**

### 5.4 四种运行验证结果，而不是简单的 0 / 1

`runtime_verify.py` 的退出码定义如下：

| 退出码 | 状态  | 含义  |
| --- | --- | --- |
| 0   | `pass` | 在本次受控执行中，未发现 `X0` 与双方被写字节的差异 |
| 1   | `fail` | 实际执行并发现了返回值或内存副作用差异 |
| 2   | `inconclusive` | 无法判定，例如非法指令、PAC/BTI、外部控制流或超时 |
| 3   | `error` | 工具、参数或输入错误 |

**跑不起来不是 `pass` ，超时不是 `pass` ，跳到未模拟的外部符号也不是 `pass` 。**

### 5.5 JSON 带版本，缓存带三重身份

单文件、批量和 IR 输出都带 `schema_version` 。静态与批量 JSON 还记录样本 SHA256、分析参数和证据范围。下游工具遇到显式未知的版本会拒绝读取，避免“格式已经变了，旧代码却按旧含义静默解析”。

批量缓存键为：

```
SHA256(样本内容) + 分析参数 + _BATCH_ANALYSIS_VERSION
```

因此以下变化都会使旧缓存失效：

-   文件内容变化，即使文件名没变；
-   分析阈值或其他参数变化；
-   分析逻辑升级、版本号变化。

缓存与报告采用原子写：先写临时文件，再替换目标文件；写入失败时保留旧文件并清理临时文件，尽量避免中断后留下半个 JSON。

## 六、理解工具前，需要先区分几个 ARM64 / ELF 概念

### 6.1 虚拟地址、文件偏移和运行时地址不是一回事

-   **VA / vaddr**：ELF 映像中的虚拟地址；
-   **file_offset**：字节在磁盘文件中的位置；
-   **runtime_address**：模块加载到进程后的实际地址，会受到 ASLR 和模块基址影响。

`vmp_dynamic.py` 使用文件偏移配置 hook，并在事件里同时保留 `module_base` 、 `file_offset` 和 `runtime_address` 。这样做的目的，是让动态事件能够回到同一份本地 ELF 上复核，而不是把一次运行里的绝对地址硬编码到另一台设备上。

### 6.2 为什么不能只信 Section Header

加固文件可能抹除或破坏 section 信息，但系统加载 ELF 时真正关键的是 Program Header 和 `PT_LOAD` 。因此公共解析以加载段为基础，同时支持从 section 或 dynamic 路径读取重定位。

这也是为什么“某个地址在文件里读不到”不一定意味着“运行时没有映射”：需要区分 `p_filesz` 和 `p_memsz` ，尤其要考虑 BSS。

### 6.3 指针表为什么经常全是 0

指针 handler 表在文件里可能并不直接保存最终代码地址，而是依赖 `R_AARCH64_RELATIVE` 重定位。加载后，真实值由模块基址与 addend 共同形成。

如果工具只读文件中的 8 字节值，就可能得到一整张“全 0 表”。正确做法是结合重定位恢复表项；如果表由运行时代码另外填充，则必须明确报告“运行时表”或“静态不可得”，而不是猜地址。

### 6.4 BSS 不能直接按普通文件字节处理

BSS 常常表现为 `memsz > filesz` ：运行时有映射，文件中没有完整字节。符号执行或地址读取若忽略这一点，会把本来应读为 0 的区域误判为越界。

公共 ELF 模块保留 BSS 区间，OLLVM 引擎也处理零填充语义。这类细节不显眼，却经常决定一次静态分析是“目标未知”还是“正常解出”。

### 6.5 ARM64 固定 4 字节指令不代表可以随便搬

函数切片物理还原不是简单复制字节。以下指令都带有相对当前 PC 的编码：

-   `B` / `BL` ；
-   `B.cond` ；
-   `CBZ` / `CBNZ` ；
-   `TBZ` / `TBNZ` ；
-   `ADR` / `ADRP` ；
-   `LDR literal` 。

代码换到新地址后，原立即数可能指向错误位置，或者直接超出编码范围。因此必须重算目标、重编码，并在生成后重新解码复核，而不是只检查文件能否写出。

## 七、VMP 派发器定位：先看结构，再谈语义

### 7.1 三类形态必须分开

| 形态  | 典型结构 | 静态分析重点 |
| --- | --- | --- |
| 指针 handler 表 | 通过表项取得 handler 地址，再 `BR` | 表基址、表项宽度、 `R_AARCH64_RELATIVE` 、目标是否落在代码区 |
| 相对偏移跳表 | `ADRP+ADD` 取表基址， `LDRSW` 读 int32 偏移， `ADD` 后 `BR` | 表基址、偏移基准 PC、索引修正、项数、目标去重 |
| 控制流平坦化 | 状态变量、统一 dispatcher、大量状态块回跳 | 状态传播、间接 BR 的唯一目标、调用与跳转入度 |

另外还要排除普通 C++ 虚调用、正常 `switch` 跳表等情况。 **看到 `BR` 不等于看到 VMP，看到跳表也不等于看到 VM。**

### 7.2 静态扫描大致做什么

`vmp_detect.py` 的分析过程可以概括为：

1.  扫描可执行加载段中的 ARM64 指令；
2.  找到 `BR` 等间接跳转站点；
3.  在块内做寄存器数据流回溯，寻找取 opcode、位段提取、表基址和读表过程；
4.  对指针表应用重定位，对相对偏移表计算实际目标；
5.  检查目标是否对齐、是否属于可执行代码、是否能形成合理的 handler 集合；
6.  统计跳转入度与调用入度，避免漏掉通过 `BL` 回到派发块的线程化形态；
7.  给候选打分、排序，并保留“表可定位”和“表不可定位”的区别；
8.  可选输出 handler 指令模板、角色统计、调用点和字节码相关信息。

handler 语义输出会把指令归一化为模板，辅助观察重复形态，例如派发、条件、运行时调用、VM 栈读写和算术操作。它是 **聚类与人工分析辅助**，不是自动证明某个 handler 等同于某条高级语言语句。

不可解码率也有明确用途：当某个 handler 或整体不可解码比例过高时，可能意味着代码被加密、压成数据、当前解码子集不足，或者扫描已经进入内联数据。工具会提示静态语义到此为止，而不是继续猜。

### 7.3 全量扫描与单点分析

全量扫描：

```bash
python 函数切片/vmp_detect.py --so lib.so --detail --semantics --json vmp.json
```

已知一个疑似 `BR` 地址时，可以单点分析：

```bash
python 函数切片/vmp_detect.py --so lib.so --at 0xA9318 --detail --json vmp.json
```

常用筛选参数：

| 参数  | 默认值 | 用途  |
| --- | --- | --- |
| `--top` | 15  | 输出的候选数量上限 |
| `--min-score` | 4   | 候选最低评分 |
| `--min-indeg` | 2   | 候选最低入度条件 |
| `--sub` | 0   | 对特定表项编码的人工修正；没有证据时不要随意尝试 |
| `--at` | 无   | 只分析指定地址 |
| `--detail` | 关闭  | 输出更详细的候选信息 |
| `--semantics` | 关闭  | 输出 handler 语义辅助信息 |
| `--unflat` | 关闭  | 查看可静态定值的间接跳转信息 |
| `--callers` | 关闭  | 查看调用点相关信息 |
| `--bytecode` | 关闭  | 查看字节码相关辅助信息 |
| `--json` | 无   | 写出结构化结果 |

阈值是分析入口，不是跨样本通用的数学定律。降低阈值可能增加候选，也会增加噪声；提高阈值可能减少误报，也可能漏掉小型派发器。最终仍要结合表结构、入度、目标和样本上下文判断。

### 7.4 为什么“入度”很重要

普通编译器也会为 `switch` 生成跳表和间接跳转。真正有助于区分状态机的线索之一，是有多少基本块会回到这个派发块：

-   普通 `switch` 往往入口较少；
-   平坦化或 VM 状态机可能有几十甚至更多块回跳；
-   线程化派发可能主要通过调用回到派发块，因此只统计直接跳转会漏检。

所以项目把调用入度和跳转入度分开统计。入度仍不是单独充要条件，但它能显著减少“只凭一组指令模式就宣布发现 VMP”的误报。

## 八、真实样本一：sgmain 相对偏移跳表

下图来自 `libsgmainso-6.8.261102.so` 的实际静态分析结果。

![⚠️ 图片托管失败 · VMP 派发表识别](fig1_vmp_dispatch.png)

![⚠️ 图片托管失败 · VMP 派发表识别](https://bbs.kanxue.com/fig1_vmp_dispatch.png)

*图 1：sgmain 的相对偏移跳表。图中给出派发块反汇编、表基址、相对偏移基准、入度以及去重后的 handler 目标。反汇编由 miasm 生成，统计数据来自当次工具运行。*

### 8.1 这次分析实际找到了什么

| 项目  | 实测值 |
| --- | --- |
| 派发块起始 | `0xA92FC` |
| `BR` 站点 | `0xA9318` |
| 表基址 | `0x294DC` |
| 相对偏移计算基准 | `0xA930C` |
| 索引寄存器与修正 | `W8` ，修正 `-16` |
| 跳转入度 | 62  |
| 去重后的 handler 数 | 69  |
| 证据等级 | 全部 `static_only` |

这组指令的语义可以压缩为：

```
ADRP + ADD    得到表基址 0x294DC
LDRSW         按索引读取有符号 int32 表项
ADD           以 0xA930C 为基准计算目标地址
BR            在 0xA9318 进入目标 handler
```

对该样本而言，可以把单个表项的关系理解为：

```
table_entry = int32(table_base + 4 * index_after_adjust)
target      = 0xA930C + table_entry
```

这里展示的是 **该样本已识别的关系**，不是所有 VMP 都共用的固定公式。其他家族可能更换索引宽度、表项宽度、基址来源、修正值，甚至把表放在运行时上下文中。

### 8.2 为什么 62 的入度值得注意

如果只有一个普通 `switch` ，通常很难解释为什么会有这么多块回到同一派发区域。结合读表、相对偏移计算和 69 个去重目标，入度为状态机解释提供了额外结构证据。

但仍然要注意：这证明的是“该候选具有相对偏移跳表派发结构，并且可以枚举目标”。它不证明：

-   69 个 handler 的高级语义已经全部恢复；
-   VM opcode 编码已完全破解；
-   所有 handler 在真实运行中都被执行；
-   可以把结果直接反编译成原始业务源码。

### 8.3 一个真实缺陷：--at 曾经漏掉这张表

此前对同一样本执行：

```bash
python 函数切片/vmp_detect.py --so lib.so --at 0xA9318 --detail --json vmp.json
```

命令退出码为 0，JSON 也成功写出，但候选被标为“无派发特征”，后续 IR 变成了 `handlers=0` 。

根因不是 ARM64 解码失败，而是代码路径不一致：相对偏移跳表识别只写在全量 `scan()` 分支中， `--at` 只调用了 `evaluate()` ，根本没有执行那一步。

修复方式是把公共判定抽成 `probe_rel32()` ，让全量扫描和单点分析共用同一条路径。随后增加端到端测试：

```
vmp_detect.py --at --detail --json
        ↓
静态 JSON 包含 rel32.base = 0x294DC，唯一目标数 = 69
        ↓
vmp_ir.py
        ↓
生成 69 个 handler，全部 static_only，trace_summary.events = 0
```

这个案例说明： **输出文件存在、退出码为 0，都不能替代内容级断言。**

## 九、真实样本二：metasec 指针 handler 表

另一个代表样本是 `libmetasec_ml.so` 。它呈现的是指针 handler 表形态，与 sgmain 的 int32 相对偏移表不同。

| 项目  | 实测结果 |
| --- | --- |
| handler 数 | 48  |
| handler 证据等级 | 全部 `static_only` |
| 未知指令 | 10 条 |
| 动态 Trace | 未接入 |
| 结论层级 | 结构识别与部分指令解码 |

这类样本首先要处理重定位。若只读磁盘表项而不处理 `R_AARCH64_RELATIVE` ，可能误以为表项全为 0；恢复重定位后，才能把表项与代码区 handler 对应起来。

这里的 10 条未知指令也应该按证据理解：

-   它们没有被强行翻译成看似合理的指令；
-   原始 opcode 和 `.word` 信息仍保留；
-   未知可能来自解码覆盖不足、运行时解密、内联数据或其他原因；
-   仅凭静态未知，不能断言它一定是“加密指令”。

对分析者来说，48 个 handler 和 10 条未知指令比一句“已完全还原”更有价值：前者给出了下一步工作的具体位置和范围，后者却掩盖了所有不确定性。

## 十、OLLVM 控制流平坦化：从间接 BR 到直接边

### 10.1 平坦化为什么让反编译结果难读

常见控制流平坦化会把原有基本块拆成状态块，再通过统一派发逻辑选择下一个状态。分析者看到的不再是自然的条件与循环，而是大量状态搬运、比较和间接控制流。

还原的关键不是“删掉所有跳转”，而是回答一个更窄的问题：

> 对某个具体 `BR` ，在当前静态可证明的范围内，目标是否唯一且无冲突？

如果答案为是，才可以把这条间接边改成直接 `B` ；如果目标就是下一条指令，则可改成 `NOP` 。如果存在多个可能目标，就必须保留原样。

### 10.2 miasm 符号执行在这里负责什么

`funcEngine.py` 与相关调度脚本用于沿函数执行语义推进状态，并尝试求出间接 BR 的目标集合。过程中还需要处理：

-   ELF 加载段与地址转换；
-   `R_AARCH64_RELATIVE` 重定位；
-   BSS 零填充；
-   路径、步数和重复访问限制；
-   异常任务单独统计，避免把工具异常当成“静态不可解”。

求值结果不是“一个地址字符串”这么简单，而是一个需要继续做安全筛选的候选集合。

### 10.3 Patch 前后实测对照

下图来自 metasec 样本同一地址区间的真实前后对照。

![⚠️ 图片托管失败 · OLLVM Patch 前后](fig2_ollvm_patch.png)

![⚠️ 图片托管失败 · OLLVM Patch 前后](https://bbs.kanxue.com/fig2_ollvm_patch.png)

*图 2： `0x2A7310` 附近的 OLLVM Patch 前后对照。原始代码包含状态搬运与间接跳转，Patch 后相应位置变成直接跳转或 `NOP` 。该样本本次共改写 205 处，地址范围为 `0x2A7310 - 0x2AA320` 。*

这里最重要的是“同一区间对照”，而不是只展示还原后的漂亮结果。只有同时看到原始指令、Patch 位置和改写字节，才能检查改写是否确实发生在 BR 站点。

“205 处”也只是本次样本、本次分析参数下的改写数量，不应作为其他 SO 的预期值。

### 10.4 单文件 Patch

`auto_patch_ollvm.py` 支持从文本读取两类任务：

```
0x58770
0xcf2f4 (BR)  --->  0xcf2f8
```

第一行表示待分析函数入口；第二行表示已经解出的直接跳转关系。以上只是格式示例， **地址不能照抄到其他样本**。

运行示例：

```bash
python 对抗OLLVM混淆/auto_patch_ollvm.py \
    --so lib.so \
    --txt 对抗OLLVM混淆/br_funcs.txt \
    --out lib.patched.so
```

`--txt` 缺省时使用脚本同目录的 `br_funcs.txt` ， `--out` 缺省时使用工具自己的默认 patched 文件名。实际分析中仍建议显式写出 `--txt` 和 `--out` ，让每次运行的输入输出更清楚。

也可以导入 `vmp_detect.py` 已经证明的常量目标：

```bash
python 对抗OLLVM混淆/auto_patch_ollvm.py \
    --so lib.so \
    --txt 对抗OLLVM混淆/br_funcs.txt \
    --vmp-json vmp.json \
    --out lib.patched.so
```

如果 JSON 中同一个 BR 对应互相冲突的目标，整个导入会拒绝执行；如果目标集合有多个值，则该点跳过，不会随机选一个。

### 10.5 批量调度

```bash
python 对抗OLLVM混淆/batch_deobf_all.py \
    --so lib.so \
    --out lib.all_patched.so \
    --workers 4
```

`--workers` 默认值为 `min(8, os.cpu_count() or 4)` 。批量执行的意义是把符号执行任务拆开并隔离异常，不意味着所有 BR 都一定能解出，更不意味着输出 SO 已自动通过运行验证。

## 十一、函数切片：从“逻辑可读”到“物理还原”

### 11.1 什么是这里所说的切片

某些保护或编译布局会把逻辑函数拆成多个不连续片段，或者让多个入口共用尾块。IDA 等工具可能因此把它们显示成多个不完整函数，交叉引用和控制流也变得零碎。

`slice_rebuild.py` 的结构扫描会关注：

-   栈序言、 `PACIASP` / `PACIBSP` 等可信入口特征；
-   `B` 尾跳边；
-   `BL` 调用目标；
-   无独立栈序言、被尾跳进入、缺少普通调用者的切片候选。

分析结果可以导出“逻辑函数 → 切片序列”和线性化清单，先解决“看懂结构”的问题。

### 11.2 分析模式与 Patch 模式不是一回事

扫描排名较靠前的逻辑函数：

```bash
python 函数切片/slice_rebuild.py --so lib.so --scan-top 20
```

导出指定入口的合并清单：

```bash
python 函数切片/slice_rebuild.py --so lib.so --dump 0x175744
```

指定一个或多个入口，并复用符号执行引擎处理可解的间接 BR：

```bash
python 函数切片/slice_rebuild.py \
    --so lib.so \
    --entry 0x175744 \
    --entry 0x54510 \
    --engine
```

`--outdir` 缺省时为 SO 所在目录下的 `切片分析` ； `--engine-dir` 缺省时指向 `../对抗OLLVM混淆` 。

这些命令生成的是分析产物，不应与已经写出新 SO 的物理 Patch 混为一谈。

### 11.3 物理还原做了什么

`unsplit_patch.py` 的思路是：

1.  从入口收集可达基本块；
2.  以分支目标为 leader 切分并去重；
3.  按逻辑顺序重新排列；
4.  把每个块的 fall-through 显式化，必要时使用条件反转加无条件 `B` ；
5.  在文件末尾追加新的 RX 区域，并复用可用 Program Header；
6.  重写 PC 相对指令，使它们适配新布局；
7.  对超出 `LDR literal` 范围的字面量复制“字面量岛”；
8.  必要时把范围不足的 `ADR` / `ADRP` / `B` / `BL` 展开成更长的指令序列；
9.  重新解码生成结果，验证可静态计算的分支和字面量目标；
10.  把安全入口改写为指向新布局的分支。

工具对以下情况会明确报错、放弃当前入口或跳过，而不是强行搬运：

-   函数体内存在无法静态确定完整块集合的间接跳转；
-   字面量项带有搬走后可能丢失的重定位；
-   分支目标未按 4 字节对齐，可能进入重叠指令或数据；
-   入口既不像可靠函数起点，也不是真实调用目标；
-   生成后的目标无法通过映射、对齐或范围复核。

单入口先试运行：

```bash
python 函数切片/unsplit_patch.py \
    --so lib.so \
    --entry 0x54510 \
    --dry-run
```

确认分析结果后写出新文件：

```bash
python 函数切片/unsplit_patch.py \
    --so lib.so \
    --entry 0x54510 \
    --entry 0x175744 \
    --out lib.unsplit.so \
    --report-json unsplit_report.json
```

批量模式：

```bash
python 函数切片/unsplit_patch.py \
    --so lib.so \
    --batch \
    --out lib.unsplit.so \
    --report-json unsplit_report.json
```

`--min-insns` 默认 8， `--max-insns` 默认 20000， `--max-funcs` 默认 0 表示不限制函数数。 `--allow-unsafe-entries` 会放宽入口安全校验，不建议在不了解具体入口时为了“多还原几个”而打开。

### 11.4 sgmain 物理还原实测

![⚠️ 图片托管失败 · 切片还原](fig3_slice_restore.png)

![⚠️ 图片托管失败 · 切片还原](https://bbs.kanxue.com/fig3_slice_restore.png)

*图 3：sgmain 函数切片物理还原结果。原始文件有 3 个 `PT_LOAD` ，还原后增加到 4 个；新增 RX 段位于 `0x31A000` ，大小为 `0x46810` 字节，约 282 KiB。碎片块按逻辑顺序放入新段，入口与相关分支被重定向，原始代码段仍保留。*

本次结果中还可以看到：

| 项目  | 实测结果 |
| --- | --- |
| 原始 `PT_LOAD` 数 | 3   |
| 还原后 `PT_LOAD` 数 | 4   |
| 新段虚拟地址 | `0x31A000` |
| 新段权限 | RX  |
| 新段大小 | `0x46810` 字节 |
| 扫描到指向新段的分支 | 801 处 |
| 图中示例重定向 | `0x4ED20 → 0x31A000` |

这张图体现的是“代码布局已经发生变化”，不是“所有函数语义都已证明正确”。尤其是批量物理搬移，仍应结合 Patch 报告、目标函数受控执行和后续真机测试判断。

### 11.5 关于三张成果图的来源

三张图都由工具对真实样本的实际输出渲染：

-   反汇编由 miasm 生成；
-   地址、表项、handler 数、Patch 数和段统计来自当次运行；
-   图中内容不是看雪编辑器截图，也不是虚构的示意图；
-   为便于阅读只做了版面排版，没有把未知结果修饰成已知；
-   样本文件本身不随仓库分发。

## 十二、动态 Trace：把“静态表里有”与“这次运行跑到了”分开

### 12.1 采集器做什么

`vmp_dynamic.py` 使用 Frida 在目标进程中附加到已加载模块，对 handler 与 BR 站点安装 hook，输出 NDJSON。每行是一条独立事件，而不是一个大的 JSON 数组。

默认采集寄存器为 `x0` 到 `x8` ，以及 `sp` 、 `lr` 。可以通过 `--reg` 指定其他支持的 ARM64 通用寄存器。

事件包含的主要信息有：

| 字段  | 含义  |
| --- | --- |
| `schema_version` | 事件格式版本 |
| `event` | `handler` 或 `br` |
| `module` / `module_base` | 目标模块与本次运行时基址 |
| `file_offset` | 用于静态关联的 ELF 文件偏移 |
| `runtime_address` | 本次运行中的实际 PC |
| `thread_id` | 触发事件的线程 |
| `registers` | 选定寄存器快照 |
| `target` | BR 事件的运行时目标地址 |
| `target_module_offset` | 当目标仍在当前模块内时，记录相对模块基址的偏移 |

### 12.2 从静态 JSON 自动提取 hook

```bash
python 动态分析/vmp_dynamic.py \
    --process com.example.app \
    --module libtarget.so \
    --so libtarget.so \
    --vmp-json vmp.json \
    --output vmp_trace.ndjson
```

也可以附加到 PID：

```bash
python 动态分析/vmp_dynamic.py \
    --pid 12345 \
    --module libtarget.so \
    --so libtarget.so \
    --vmp-json vmp.json \
    --max-events 10000 \
    --output vmp_trace.ndjson
```

使用 `--vmp-json` 时必须同时提供对应的 `--so` ，因为工具要把静态 VA 转为文件偏移。提取范围包括：

-   `table.handlers` ；
-   `rel32.targets` ；
-   候选中的 `br` 站点。

不会把 `unflat` 的推测候选直接当作已证实 handler。

手工指定 hook 时， `--handler` 和 `--br` 接收的是 **文件偏移**，两者都可以重复：

```bash
python 动态分析/vmp_dynamic.py \
    --process com.example.app \
    --module libtarget.so \
    --handler 0x1234 \
    --handler 0x2345 \
    --br 0x3456 \
    --reg x0,x1,x2 \
    --reg sp \
    --output vmp_trace.ndjson
```

### 12.3 当前验证状态必须说清楚

以上命令展示的是已经实现的 CLI 接口， **不是作者已经完成真机采集的记录**。当前环境没有可用 Android 设备，Frida 本地服务不可连接，因此目前只完成了：

-   采集代码与 CLI；
-   静态 JSON 到 hook 地址的转换逻辑；
-   离线 NDJSON 格式与 IR 关联验证；
-   错误路径和输入约束测试。

因此仓库现有真实样本 IR 均为 `static_only` ，不能宣称已有真机动态证据。

即使以后在真机上跑通，也要注意： **没有命中某个 handler，只能说明这次覆盖没有跑到，不能证明该 handler 永远不可达。**

## 十三、部分语义 IR：让下游知道每个字段从哪里来

### 13.1 纯静态生成

```bash
python 动态分析/vmp_ir.py \
    --so lib.so \
    --vmp-json vmp.json \
    --output ir.json
```

### 13.2 关联动态 Trace

```bash
python 动态分析/vmp_ir.py \
    --so lib.so \
    --vmp-json vmp.json \
    --trace vmp_trace.ndjson \
    --output ir.json
```

`--limit` 控制单 handler 的指令上限，默认 80； `--output -` 表示输出到 stdout。限制指令数是为了控制结果规模，不代表第 80 条之后没有代码。

### 13.3 输出中包含什么

| 层级  | 主要字段 | 用途  |
| --- | --- | --- |
| 文档级 | `schema_version` 、 `ir_version` 、 `architecture` | 标识格式与目标架构 |
| 文档级 | `partial=true` 、 `not_original_source=true` | 防止把部分 IR 当源码或完整 CFG |
| 输入级 | SO 路径、SO SHA256、VMP JSON、可选 Trace 路径 | 绑定本次输入身份 |
| Trace 汇总 | 总事件数、handler 事件数、BR 事件数 | 判断本次动态覆盖规模 |
| handler 级 | VA、文件偏移、静态来源、动态覆盖、证据等级 | 关联静态结构与动态命中 |
| handler 级 | `decode_status` 、 `unknown_instructions` | 量化解码状态与未知数量 |
| 指令级 | VA、文件偏移、opcode、操作类别、反汇编文本 | 保留可审计的指令信息 |
| 指令级 | 目标 VA、动态命中数、证据等级 | 表示控制流线索与本次命中 |

IR 生成器还会校验 NDJSON：每一行都必须是受支持版本的对象， `event` 必须是 `handler` 或 `br` ， `file_offset` 必须是可解析的非负地址。格式错误应直接报错，而不是跳过坏行后生成一个看似完整的结果。

## 十四、Unicorn 受控执行验证：它证明了什么，又没证明什么

### 14.1 基本用法

```bash
python 动态分析/runtime_verify.py \
    --original lib.so \
    --patched lib.patched.so \
    --entry 0x1000 \
    --arg 0 \
    --output verify.json
```

可重复的 `--arg` 用于传入多个参数。其他常用参数：

| 参数  | 默认值 | 含义  |
| --- | --- | --- |
| `--base` | `0x10000000` | 受控映射基址 |
| `--max-instructions` | 100000 | 指令执行上限 |
| `--timeout-ms` | 1000 | 执行超时，单位毫秒 |
| `--output` | 无   | 可选写出 JSON 结果 |

### 14.2 比较内容为什么不只是 X0

早期只比较返回值 `X0` 会出现一种漏判：两个执行过程返回相同值，但其中一个多写了内存。若只看 `X0` ，这种差异会被错误判为通过。

现在比较：

1.  返回寄存器 `X0` ；
2.  原始执行写过的所有字节；
3.  Patch 执行写过的所有字节；
4.  双方写入集合与内容是否一致。

测试中专门覆盖了“返回值相同、内存写入不同必须判 `fail` ”的用例。

### 14.3 四种结果应该如何阅读

-   `pass` ：在当前入口、参数、映射和限制下，实际执行完成且未发现上述差异；
-   `fail` ：实际发现了差异，应优先检查 Patch 和验证输入；
-   `inconclusive` ：本次不能下结论，需要解决外部依赖、指令支持、超时或控制流问题；
-   `error` ：工具或输入本身有误，不是等价性结论。

### 14.4 Unicorn 只证明了一半

它不能自动覆盖：

-   JNI 与 Android Runtime；
-   真实系统调用及其内核副作用；
-   多线程与线程时序；
-   JIT；
-   反调试与自校验；
-   完整文件、网络、设备和框架环境；
-   所有输入组合与所有执行路径。

所以准确表述是：

> **“在指定受控执行条件下，未发现目标函数返回值与被写内存的差异。”**

而不是：

> “两个 SO 已经完全等价。”

## 十五、批量分析、缓存与断点续跑

### 15.1 批量命令

```bash
python 函数切片/vmp_detect.py \
    --batch ./so_dir \
    --jobs 4 \
    --timeout 180 \
    --cache cache.json \
    --json report.json
```

断点续跑：

```bash
python 函数切片/vmp_detect.py \
    --batch ./so_dir \
    --jobs 4 \
    --timeout 180 \
    --cache cache.json \
    --json report.json \
    --resume
```

`--jobs` 默认 1； `--timeout` 对单文件生效。批量实现使用多进程 `spawn` ，结果按原文件顺序回收，避免并发完成顺序导致报告每次排列不同。

### 15.2 单文件状态不能混淆

批量报告至少要区分：

-   正常分析且派发表成立；
-   正常分析但未发现 VMP；
-   单文件超时；
-   工具异常；
-   缓存命中。

尤其不能把异常和超时归入“非 VMP”。否则工具故障会被统计成样本结论，最终得到一份看似稳定、实际误导的报告。

### 15.3 为什么续跑还要绑定分析版本

只按文件路径缓存有一个明显问题：同名文件可能已被替换。只按 SHA256 缓存仍不够，因为分析参数或算法升级后，旧结论未必适用。

当前缓存键把三者放在一起：

```
样本 SHA256：确认分析的是同一份字节
分析参数：确认使用的是同一组阈值和选项
分析版本：确认候选判定与输出逻辑属于同一代实现
```

续跑命中只表示“这项已有相同身份下的结果”，不是“跳过了样本所以不保证正确”。

## 十六、35 份真实样本基线与测试结果

### 16.1 全量样本基线

本轮优化记录中，对来自真实 App 的 35 份 ARM64 SO 进行了全量基线，使用 4 进程、单文件 180 秒超时：

| 指标  | 结果  |
| --- | --- |
| 样本总数 | 35  |
| 派发表成立 | **19** |
| 非 VMP | 16  |
| 工具错误 | 0   |
| 超时  | 0   |
| 结构已还原 | 19 / 35 |
| 缓存续跑命中 | 35 / 35 |

随后使用 `--resume` 复跑，35 项全部命中缓存，结论保持一致。

这里的 **19 / 35 是结构级结论**，含义是派发表成立、handler 可枚举。它不是“19 个 SO 的 VM 已完整翻译”，也不是“35 个 App 已完成脱壳”。

两个代表性样本：

| 样本  | 派发形态 | 输出  |
| --- | --- | --- |
| `libmetasec_ml.so` | 指针 handler 表 | 48 个 handler，全部 `static_only` ，10 条未知指令 |
| `libsgmainso-6.8.261102.so` | 相对偏移跳表 | 69 个 handler，全部 `static_only` ，未接入动态 Trace |

### 16.2 无私有依赖的默认测试

```bash
python -m unittest discover -s tests -v
```

优化记录中的默认环境结果：

```
Ran 38 tests ... OK (skipped=10)
```

跳过的 10 项需要 miasm、Unicorn 或私有样本等外部资源，不是把失败伪装成通过。

### 16.3 完整依赖环境

优化记录中的完整依赖环境结果：

```
Ran 38 tests ... OK (skipped=1)
```

其中验证了：

-   真实 miasm 符号执行基线；
-   metasec 指针表基线；
-   sgmain 相对偏移表基线；
-   `--at → JSON → IR` 端到端链路；
-   sgmain 常量目标接入 OLLVM 导入器；
-   Unicorn 的 `pass` / `fail` / `inconclusive` ；
-   返回值相同但内存写入不同必须判 `fail` 。

唯一跳过项是需要额外开关的 35 样本全量测试；该测试随后单独执行并通过。

真实 miasm 基线还包含一个内容级断言：sgmain 从 `0x94508` 解出 9 处 BR，并验证 `0x9453C -> {0x94540}` 。这类断言比“脚本没有抛异常”更能防止功能静默退化。

### 16.4 CI 的实际状态

`.github/workflows/tests.yml` 配置了 Ubuntu + Python 3.11 / 3.13 的测试命令，不安装 miasm / Unicorn，也不访问私有样本；真实环境用例会自动跳过。

但必须如实说明： **作者只在本地验证过等价命令，GitHub Actions 尚未在外部平台实际触发。** 因而不能把“存在 CI 文件”写成“云端 CI 已全绿”。

## 十七、JSON 契约：为什么“没有候选”也要写文件

### 17.1 单文件静态 JSON

当前格式包含：

| 字段  | 内容  |
| --- | --- |
| `schema_version=1` | 格式版本 |
| `schema="deobf.vmp.static/1"` | 格式名称 |
| `sample.path` / `sample.sha256` | 样本路径与内容身份 |
| `parameters` | `min_score` 、 `min_indeg` 、 `sub` 、 `top` 、 `at` 、 `detail` 、 `unflat` 、 `semantics` 、 `callers` 、 `bytecode` 等参数 |
| `evidence` | `source=static` 、 `partial=true` |
| `candidates` | 候选及其表、目标、入度等分析结果 |

即使没有候选，也会写出 JSON。这样批量调度可以区分：

```
已经正常跑完，但没有候选
```

和：

```
进程没有跑完、输入不存在、工具异常或输出丢失
```

### 17.2 批量 JSON

批量格式使用 `schema="deobf.vmp.batch/1"` ，记录样本集、参数、静态证据范围、逐文件结果和汇总。消费批量结果时，应优先看逐文件 `status` ，不要只读最终计数。

### 17.3 下游兼容原则

`load_br_hints` 能读取部分旧格式，但对显式未知的 `schema_version` 会拒绝。这个策略比“尽量忽略未知字段继续跑”更适合 Patch 场景：格式不确定时，最坏结果应该是停止，而不是写坏 SO。

建议下游程序至少检查：

1.  `schema_version` 是否支持；
2.  样本 SHA256 是否对应当前输入；
3.  证据来源是否满足当前用途；
4.  目标是唯一值、多值候选还是冲突；
5.  是否有超时、异常或部分结果标记。

## 十八、一套推荐的使用顺序

下面是一套偏保守的工作流，不是必须机械执行的唯一顺序。

### 第一步：保存原文件和哈希

保留原始 SO，后续所有输出使用新文件名。静态 JSON 已记录 SHA256，也建议在自己的任务目录里保留独立清单。

### 第二步：先做全量静态扫描

```bash
python 函数切片/vmp_detect.py --so lib.so --detail --json vmp.json
```

先判断是“表成立”“非 VMP”“候选但表不可定位”，还是工具异常，再决定后续路线。

### 第三步：对重点 BR 做单点复核

```bash
python 函数切片/vmp_detect.py --so lib.so --at 0xA9318 --detail --json vmp_one.json
```

这里沿用 sgmain 的示例地址；分析其他 SO 时，必须替换成当前样本中实际存在、需要复核的 BR 地址。

### 第四步：生成部分 IR，先读未知与证据字段

```bash
python 动态分析/vmp_ir.py --so lib.so --vmp-json vmp.json --output ir.json
```

不要只看 handler 总数，还要看静态来源、未知指令和 `trace_summary.events` 。

### 第五步：按结构选择 Patch 工具

-   唯一、无冲突的 OLLVM BR 目标：考虑 `auto_patch_ollvm.py` 或 `batch_deobf_all.py` ；
-   函数切片布局问题：先 `slice_rebuild.py` 出报告，再对可信入口运行 `unsplit_patch.py --dry-run` ；
-   多目标或冲突目标：保留原样，继续分析，不强行 Patch。

### 第六步：对具体入口做受控执行比较

```bash
python 动态分析/runtime_verify.py \
    --original lib.so \
    --patched lib.patched.so \
    --entry 0x1000 \
    --arg 0 \
    --output verify.json
```

若返回 `inconclusive` ，先处理验证环境问题，不要把它计入通过。

### 第七步：多样本时使用批量报告与缓存

批量基线用于观察整体稳定性，单样本深挖用于理解结构，两者互相补充。不要用批量总数代替个案审计，也不要用单个成功样本推断所有 VMP 家族。

## 十九、常见问题排查

| 现象  | 优先检查 | 不应该怎么做 |
| --- | --- | --- |
| 没有候选 | 是否为 ARM64 ELF64、是否真有该类结构、阈值是否过高、批量状态是否异常 | 直接把“无候选”解释为“完全无保护” |
| JSON 有候选但 IR 为 0 handler | 候选是否有 `table.handlers` 或 `rel32.targets` 、工具版本是否一致 | 只看命令退出码和文件是否存在 |
| 指针表全为 0 | `R_AARCH64_RELATIVE` 、dynamic 重定位、是否运行时填表 | 把 0 当成 handler 地址继续分析 |
| 表项不像代码地址 | 表基址、表项宽度、索引与修正、是否诱饵或加密表 | 随意调整 `--sub` 直到出现“好看的地址” |
| 未知指令很多 | 是否进入内联数据、是否运行时解密、当前解码覆盖是否不足 | 根据上下文编造指令文本 |
| Patch 显示多目标跳过 | 多路径是否都是真实可能目标 | 为增加 Patch 数随便选一个目标 |
| 提示“不是 BR 指令” | 地址是否为 VA、是否对应当前 SO、文件是否变化 | 删除校验继续写 |
| 直接 `B` 超出范围 | 源和目标距离、4 字节对齐 | 截断立即数强行编码 |
| 切片物理还原跳过入口 | 入口是否可信、是否有未解 BR、PC 相对目标是否安全 | 默认打开 `--allow-unsafe-entries` 批量硬跑 |
| 缓存没有命中 | 样本 SHA256、参数、分析版本是否变化 | 只按文件名判断是否应该复用 |
| 下游提示未知 schema | 上下游版本是否匹配 | 删除版本检查后按旧结构解析 |
| Frida 无法连接 | 设备、Frida 服务、PID / 进程名、模块是否已加载、连接超时 | 把连接失败写成“动态没有发现事件” |
| Unicorn 返回 2 | 非法指令、PAC/BTI、外部控制流、超时、环境依赖 | 把 `inconclusive` 统计为 `pass` |
| 测试大量跳过 | 可选依赖、私有样本路径、全量测试开关 | 把 skipped 当成真实环境已验证 |

## 二十、几个工程上的坑，可能比某个识别规则更有参考价值

### 20.1 三类派发不能混着判断

指针表、相对偏移表和控制流平坦化可能都以 `BR` 收尾，但表项语义和验证方式不同。普通 `switch` 也会生成类似指令，所以必须结合表结构、目标合法性和入度，而不是靠一段固定指令模板宣布结论。

### 20.2 单点与全量必须共用判定

`--at` 漏掉 rel32 的真实缺陷说明：同一分析能力如果在两个入口各写一份，迟早会漂移。修复应该抽公共判定并加端到端测试，而不是只在出错分支里补一个特判。

### 20.3 测试 stub 会制造“假通过”

无 miasm 环境下注入最小 stub，可以让纯位模式测试继续运行；但真实 miasm 用例若与它在同一进程执行，就可能“看起来通过，实际没有碰到真实引擎”。独立子进程让缺依赖直接失败，避免静默降级。

### 20.4 只比较 X0 会漏掉内存副作用

返回值相同不代表行为相同。运行等价验证必须把双方所有被写字节纳入比较，并加入“返回值相同、写入不同”的反例测试。

### 20.5 BSS 不是文件读取失败的同义词

`memsz` 大于 `filesz` 的区域在运行时合法存在。把 BSS 当普通文件区，会把正常读取误判为越界；完全不校验边界又会掩盖真正的错误。需要按 ELF 映射语义处理。

### 20.6 统计字典的读取也可能污染结果

批量汇总曾使用 `defaultdict` ，读取一个不存在的“去平坦化”键会顺手把它写成 0，导致最终标签集合多出一项。改成 `.get(..., 0)` 后，汇总只包含真实出现过的标签。

这个 bug 不影响某个 handler 的地址，却会影响报告可信度。工程化工具里，统计代码也需要回归测试。

### 20.7 搬代码不是复制字节

函数切片还原最容易被低估的是 PC 相对指令。只复制原机器码，分支、字面量和页地址都可能悄悄改变含义。必须重编码，并在写出前重新解码验证目标。

## 二十一、主要命令速查

### 21.1 VMP 静态分析

```bash
# 全量扫描
python 函数切片/vmp_detect.py --so lib.so --detail --json vmp.json

# 单点分析
python 函数切片/vmp_detect.py --so lib.so --at 0xA9318 --detail --json vmp.json

# 批量分析
python 函数切片/vmp_detect.py --batch ./so_dir --jobs 4 --timeout 180 --cache cache.json --json report.json

# 断点续跑
python 函数切片/vmp_detect.py --batch ./so_dir --jobs 4 --timeout 180 --cache cache.json --json report.json --resume
```

### 21.2 函数切片

```bash
# 扫描排名靠前的逻辑函数
python 函数切片/slice_rebuild.py --so lib.so --scan-top 20

# 导出指定入口
python 函数切片/slice_rebuild.py --so lib.so --dump 0x175744

# 接入符号执行引擎
python 函数切片/slice_rebuild.py --so lib.so --entry 0x175744 --engine

# 物理还原前的 dry-run
python 函数切片/unsplit_patch.py --so lib.so --entry 0x54510 --dry-run

# 写出物理还原 SO 与报告
python 函数切片/unsplit_patch.py --so lib.so --entry 0x54510 --out lib.unsplit.so --report-json unsplit_report.json
```

### 21.3 OLLVM Patch

```bash
python 对抗OLLVM混淆/auto_patch_ollvm.py --so lib.so --txt 对抗OLLVM混淆/br_funcs.txt --out lib.patched.so

python 对抗OLLVM混淆/auto_patch_ollvm.py --so lib.so --txt 对抗OLLVM混淆/br_funcs.txt --vmp-json vmp.json --out lib.patched.so

python 对抗OLLVM混淆/batch_deobf_all.py --so lib.so --out lib.all_patched.so --workers 4
```

### 21.4 动态事件与 IR

```bash
# 接口示例：需要在可用设备和目标进程环境中执行
python 动态分析/vmp_dynamic.py --process com.example.app --module libtarget.so --so libtarget.so --vmp-json vmp.json --output vmp_trace.ndjson

# 纯静态 IR
python 动态分析/vmp_ir.py --so lib.so --vmp-json vmp.json --output ir.json

# 关联动态 Trace 的 IR
python 动态分析/vmp_ir.py --so lib.so --vmp-json vmp.json --trace vmp_trace.ndjson --output ir.json
```

### 21.5 受控运行验证与测试

```bash
python 动态分析/runtime_verify.py --original lib.so --patched lib.patched.so --entry 0x1000 --arg 0 --output verify.json

python -m unittest discover -s tests -v
```

所有脚本都可以通过 `--help` 查看当前版本的完整参数。若文章与本地脚本参数存在差异，以实际代码的 `--help` 为准，并在 Issue 中指出文档需要同步的位置。

## 二十二、能力边界：建议在看源码和运行前先读这一段

1.  **真机动态 Trace 尚未执行。** 当前环境没有可用 Android 设备，Frida 本地服务不可连接； `vmp_dynamic.py` 只完成代码、CLI 与离线格式验证。
2.  **现有真实样本 IR 都是静态证据。** 没有动态 Trace 时不会出现 `static_and_dynamic` 。
3.  **19 / 35 是结构级结果。** 不代表 VM 字节码已完整翻译，也不代表 App 已完整脱壳。
4.  **IR 是部分 IR。** `partial=true` 、 `not_original_source=true` ，不能反编译回原始源码。
5.  **未知指令保持未知。** 不会为了提高“解码率”生成没有依据的文本。
6.  **多目标与冲突目标不参与唯一 BR Patch。** 这是安全边界，不是可通过参数随便关闭的障碍。
7.  **Unicorn 只覆盖受控函数执行。** 不等于完整 Android / JNI / 系统调用 / 多线程 / JIT / 反调试环境等价。
8.  **泛化性仍需更多家族验证。** 35 份样本覆盖两类已实测形态，不能据此推断所有 VMP 变体。
9.  **GitHub Actions 尚未在外部平台实际触发。** 当前只验证了等价本地命令。
10.  **样本、密钥和商业 App 代码不随仓库分发。** 仓库只提供工具、测试与工程文档。
11.  **Patch 写出不等于运行验证通过。** 写出成功只说明文件生成，正确性仍需后续验证。
12.  **静态分析不修改输入 SO。** 所有改写都应落到显式的新输出文件，原文件用于复核。

## 二十三、FAQ

### Q1：这是“一键脱壳”工具吗？

不是。它面向 ARM64 SO 的结构分析、特定 BR Patch、函数切片重建、部分 IR 和受控验证。不同样本需要不同判断，不能保证输入任意 APK 就得到原始代码。

### Q2：19 / 35 是不是说 19 个 VMP 已经完全还原？

不是。19 表示派发表成立、handler 可枚举，是结构级结果。完整语义翻译、VM 字节码解码和源码恢复是更后面的工作。

### Q3：static_only 的结果还有什么价值？

它可以给出派发器位置、表结构、handler 集合、部分指令与未知范围，帮助人工分析和后续动态埋点。但它不冒充“本次运行已执行”。

### Q4：为什么没有把多目标 BR 也改成直接 B？

因为一个直接 `B` 只能表达一个目标。多目标意味着控制流尚未被唯一确定，随便选择会改变程序语义。跳过是正确行为。

### Q5：未知指令是不是一定代表加密？

不是。可能是解码覆盖不足、内联数据、运行时解密或其他原因。工具只记录未知事实，具体原因需要继续验证。

### Q6：动态没有命中某个 handler，能不能删掉它？

不能。动态覆盖只代表本次输入、本次操作和本次路径。未命中不等于永远不可达。

### Q7：Unicorn 返回 pass，能否直接发布 Patch SO？

不能据此直接下结论。 `pass` 只覆盖指定入口、参数和受控环境。仍需要按你的授权测试流程做更完整的功能、兼容性和真机验证。

### Q8：为什么有时分析结果是非 VMP，但文件明显很难逆？

“非 VMP”只表示没有发现本工具针对的 VMP 派发结构，不排除 OLLVM、虚拟调用、加壳、加密、反调试或其他保护。

### Q9：仓库里是否附带文中样本？

不附带。文章中的地址和统计用于展示真实分析结果，不能脱离对应样本直接使用。

### Q10：能否用于商业项目？

代码采用 MIT License，可以在保留版权和许可声明的前提下使用、修改和商用。但使用场景仍必须合法、获得授权，许可证不等于对任何逆向对象的授权。

## 二十四、后续计划

后续工作会继续坚持“先证据、后结论”的方向：

1.  在具备可用 Android 设备与 Frida 环境后，补做真机 Trace 采集，把实际命中的 handler 从 `static_only` 升级为 `static_and_dynamic` ；
2.  补充“动态未命中”的覆盖分析，但仍不把它解释为不可达；
3.  为新的 VMP 家族建立小样本基线，将新形态加入固定回归断言；
4.  增加不依赖私有样本的合成批量测试，进一步覆盖超时与异常隔离路径；
5.  扩展 `runtime_verify.py` 的多入口、多参数组合验证，同时保持“只有实际执行且无差异才判 pass”；
6.  继续补充真实环境中的失败案例，让“为什么没解出来”也能成为可回归的信息。

相比单纯增加一个“支持更多样本”的宣传数字，这些工作更能提高工具长期可用性。

## 二十五、License

项目采用 **MIT License**。

你可以在遵守许可证文本的前提下使用、修改、分发和商用，并保留相应版权与许可声明。具体权利与义务以 MIT License 标准文本为准；正式发布时，仓库也应附上完整许可证文本。

本项目仅用于 **学习研究** 与 **自有或已获明确授权 App 的安全评估**，例如：

-   分析自己产品的加固效果；
-   做兼容性与稳定性排查；
-   研究 ARM64 混淆、VMP 和控制流平坦化的实现原理；
-   在授权范围内验证 Patch 前后的行为差异。

请勿用于破解他人软件、绕过授权与付费、规避版权保护，或其他违反法律法规与平台协议的用途。

使用者需自行承担因使用本项目产生的一切后果。作者不对任何滥用行为负责，也不提供任何针对第三方 App 的“脱壳 / 破解”支持。

如果内容涉及侵权，请联系作者删除。

## 二十七、欢迎反馈与贡献

-   仓库： [https://github.com/potato-list/arm64-deobf-toolkit](https://github.com/potato-list/arm64-deobf-toolkit)
-   欢迎提交 Issue、Pull Request、测试改进和文档纠错。
-   如果你手上有新的 VMP 家族样本，非常欢迎补充 **形态说明**。不需要提供样本本身，描述表项宽度、基址来源、索引方式、目标计算和回跳形态即可。
-   相比只发一句“不支持某样本”，以下信息更有助于定位问题：

```
1. 样本架构与 ELF 类型；
2. 使用的命令和完整参数；
3. 工具版本或 commit；
4. vmp_detect.py 的 JSON 输出，可脱敏；
5. 疑似 BR / handler 的地址与一小段反汇编，可脱敏；
6. 期望结果与实际结果的差异；
7. 如果涉及 Patch，请附跳过原因、冲突信息或验证退出码；
8. 如果涉及依赖问题，请附 Python、miasm / frida / unicorn 版本。
```

尤其欢迎“工具判断错了”的反馈。一个可复现的误报或漏报，往往比单纯增加成功样本更能推动识别逻辑进步。

* * *

*本文同步发布于看雪论坛，转载请注明出处。*

## 附件

- [fig3_slice_restore.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/73e75fe068f553f7.png) （214.14kb，0次下载）
- [fig2_ollvm_patch.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/462d33a578fd5b2b.png) （188.35kb，0次下载）
- [fig1_vmp_dispatch.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/e1688b9336e77f7c.png) （290.38kb，0次下载）
