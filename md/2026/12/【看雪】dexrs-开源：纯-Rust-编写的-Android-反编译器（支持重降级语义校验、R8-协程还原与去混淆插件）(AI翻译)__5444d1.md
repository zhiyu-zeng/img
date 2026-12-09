---
title: 【看雪】dexrs 开源：纯 Rust 编写的 Android 反编译器（支持重降级语义校验、R8 协程还原与去混淆插件）(AI翻译)
source: https://bbs.kanxue.com/thread-293839.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-09T22:28:19+08:00
trace_id: 58e85df8-7bc0-4ebf-a7b7-1bfa7a89d47e
content_hash: f31c7761b437bc1ee5b5d48fa77a08cf212be2a27e0cdadd3f13859025d37af6
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43175244-d011-8116-80ab-c077647455ad
ioc: null
---

> **说明**：本文由作者英文原稿经 **AI 翻译** 并按国内 Android 逆向术语校对，所有输出与数据均基于当前主分支实测。
> 
> **项目地址**：https://github.com/Arsylk/dexrs （Apache-2.0 协议）

* * *

## 一、简介与主要特性

**`dexrs`** 是一个用安全 Rust（Rust 1.85+，核心库全部 `#![forbid(unsafe_code)]` ，仅在文件映射层封装 `memmap2` 含一处 `unsafe` ；运行时仅 4 个外部依赖： `memmap2` 、 `miniz_oxide` 、 `sha2` 、 `rayon` ）从零实现的 Android DEX / APK 反汇编器、静态分析引擎与 Java / Kotlin 反编译器。

主要特性：

-   **DEX / APK 解析与精确反汇编**：零拷贝支持 DEX `035–041` 与 Multidex APK；指令解码与 `dexdump -d` 一致，支持可回编的 `baksmali` 风格 smali 输出及 `--offsets` 指令偏移标注。
-   **Java 与原生 Kotlin 双目标反编译（ `--target java|kotlin` ）**：支持 `kotlin.Metadata` 解码、不靠类名的 R8 运行时角色识别、Kotlin 协程状态机还原（含循环、 `try/catch` 及 `suspendCoroutine` 系列）、4 类 R8 优化逆转（合并 Continuation、outline 外提、枚举拆箱、内联访问器），以及 Jetpack Compose 样板消除（可用 `--compose-plain` 关闭）。
-   **独立回降语义校验（ `--verify off|report|enforce` ）**：把最终输出的 AST 独立回降（re-lower）回 SSA IR 与原始字节码做等价比对，校验失败自动降级（ `expr -> stmt -> SSA IR -> smali` ），不静默输出语义跑偏的伪代码。
-   **内置零开销去混淆插件**：默认编入 `string-decrypt` （IR 层常量/加密折叠 + 反射去间接化，JCE/ `BigInteger` 走隔离 `java.base` 子进程，绝不加载 APK 字节码）与 `smart-naming` （基于继承树与上下文智能命名），运行时通过 `--plugins` 按需启用，编译期可用 `--no-default-features` 裁掉；未启用时输出逐字节无影响。
-   **确定性批处理与编辑器索引**：用确定性步数预算替代真实时间超时（1 线程与 16 线程导出逐字节一致，畸形 DEX 零 panic）； `export --nav` 可选生成精确 UTF-16 跨引用索引 `nav.jsonl` 。

* * *

## 二、构建与快速上手

环境要求： **Rust 1.85+** （可选：本机具备 **JDK 17+** 可启用 `string-decrypt` 的 `Cipher` / `Mac` / `BigInteger` 折叠，无 JDK 时自动跳过而不报错）。

```bash
git clone https://github.com/Arsylk/dexrs.git
cd dexrs
cargo build --release -p dexrs --bin dexrs
```

常用命令：

```bash
# 1. 查看 APK / DEX 概要与校验结果
./target/release/dexrs info app.apk

# 2. 反汇编单个类为可回编 smali（--offsets 附加 DEX code-unit 偏移）
./target/release/dexrs disasm app.apk --class com.example.Auth --offsets

# 3. 启用字符串解密与智能命名插件反编译单个类
./target/release/dexrs decompile app.apk --class com.example.Auth \
  --plugins string-decrypt,smart-naming \
  -P string-decrypt.min-sdk=21

# 4. 全量导出为 Kotlin（无法证明等价的单元自动回退 Java）并生成导航索引
./target/release/dexrs export app.apk -o ./out \
  --target kotlin --nav --progress=json

# 5. 查看内置插件与全部 -P 参数
./target/release/dexrs plugins
```

* * *

## 三、实际输出效果

### 1\. 重度反射 + BigInteger 混淆：AliCrackme_1.apk（5,578 行 -> 61 行）

`k2015.a1.Check` 使用了大量字节数组异或、 `BigInteger` 除法解码字符串和链式反射调用。不启插件时反编译长达 **5,578 行**：

```java
byte[] arr = new byte[]{0x21, (byte) 0xA1, 0x74, (byte) 0xFE, 0x5E, ...};
arr[1] -= arr[12];
BigInteger bigInteger = new BigInteger(arr);
Class<?> cls = Class.forName(new String(
    bigInteger.divide(BigInteger.valueOf((long) (arr[11] + 60))).toByteArray(), "UTF-8"));
Method method = cls.getMethod(..., null);
method.setAccessible(true);
char[] arr3 = (char[]) method.invoke(str, new Object[0]);
```

启用 `--plugins string-decrypt,smart-naming -P string-decrypt.min-sdk=21` 后，直接收敛为 **61 行** 可通过 `javac` 重新编译的 Java 代码：

```java
/*
 * dex-rs deobf: 32 folds; strings: "9527", "4680", "1290"
 */
public static boolean check(String str1) {
    MathContext mathContext = MathContext.DECIMAL64;
    long j1 = (long) Integer.parseInt(str1);
    BigDecimal bigDecimal1 = BigDecimal.valueOf(0L, 0);
    BigDecimal bigDecimal2 = BigDecimal.valueOf(4L, 0);
    if (System.out == null) {
        return "9527".equals(str1);
    }
    int i = 1;
    String str2 = str1;
    String str3 = null;
    long j2 = j1;
    BigDecimal bigDecimal3 = bigDecimal1;
    while (i < 1001) {
        str3 = str2.toString();
        BigDecimal bigDecimal4 = bigDecimal3.add(bigDecimal2.divide(BigDecimal.valueOf((long) i, 0), mathContext), mathContext);
        BigDecimal bigDecimal5 = bigDecimal4.add(bigDecimal2.divide(BigDecimal.valueOf((long) -(i + 2), 0), mathContext), mathContext);
        j2 += (long) i;
        i += 4;
        bigDecimal3 = bigDecimal5;
    }
    str2.hashCode();
    long j3 = bigDecimal3.scaleByPowerOfTen((int) (7L + (1L + j2) * j2 * (2L + j2) % 6L)).longValue();
    return j3 % 1000000L + 124750L == j2;
}
```

### 2\. Kotlin 协程状态机还原（--target kotlin）

原始 Java 视角下的 `CoroutinesKt.applySuspend` 是一整套 `ContinuationImpl` 状态机样板：

```java
// 传统 Java 反编译视角（摘要）
CoroutinesKt$applySuspend$1 cont;
if (p2 instanceof CoroutinesKt$applySuspend$1 && (cont.label & Integer.MIN_VALUE) != 0) {
    cont.label -= Integer.MIN_VALUE;
} else {
    cont = new CoroutinesKt$applySuspend$1(p2);
}
Object res = cont.result;
Object suspended = IntrinsicsKt.getCOROUTINE_SUSPENDED();
switch (cont.label) {
    case 0: ResultKt.throwOnFailure(res); cont.L$0 = f; cont.I$0 = x; cont.label = 1; ...
    case 1: ... ResultKt.throwOnFailure(res); cont.I$1 = i; cont.label = 2; ...
    case 2: ... return Boxing.boxInt(i + ((Number) res).intValue());
}
```

使用 `--target kotlin` （默认开启 `--verify enforce` ）后，直接还原为通过等价性校验的 Kotlin 代码（附同测试集中 `suspendCoroutine` 与 `iterator` / `yield` 的还原效果）：

```kotlin
suspend fun applySuspend(x: Int, f: suspend (Int) -> Int): Int {
    var i = (f.invoke(x) as Number?)!!.toInt()
    return i + (f.invoke(x + 1) as Number?)!!.toInt()
}

suspend fun await(): Int {
    return suspendCoroutine<Int> { continuation2 ->
        parked = continuation2
    }
}

fun countdown(from: Int): Iterator<Int> {
    return iterator({
        var i = from
        while (i > 0) {
            yield(i)
            i--
        }
    })
}
```

* * *

## 四、关键实现机制

整体为单向静态编译逆向管线，所有核心变换都在 SSA IR 与结构化 AST 上完成：

```rust
APK / DEX (mmap 零拷贝，DEX 035–041 / Multidex)
  -> 字节码解码 & 跨 DEX 符号/继承树/交叉引用 (附内置 android.jar 类型集)
  -> 单一 SSA IR (确定性步数预算，无真实时间超时)
       ├─ [可选] IR 层静态反混淆 (string-decrypt: 常量/加密折叠 + 反射去间接化)
       └─ [可选] IR 层 Kotlin 协程状态机反转
  -> 类型推断 -> 支配树控制流结构化 -> Java / Kotlin 语法恢复 & 可读性整理
  -> 独立 AST -> SSA 回降语义校验 (--verify) -> 输出 .java / .kt / 源码映射 .map / nav.jsonl
```

1.  **回降等价校验（ `--verify` ）**：将最终待输出的编译单元从 AST 独立回降回 SSA IR（补回内联字段初始化、Lambda、默认参数桥接和非空检查），对回降 IR 和原始参考 IR 做同一套保语义规范化（保留 NaN 浮点规则、统一 `switch` / `if` 链、按解析后声明比对成员），再沿控制流和异常边做基于模拟关系的等价性校验。在 8 类 AST 语义变异测试（1,886 个 Java/Kotlin 变异用例）中检出率 **100%**； `enforce` 模式下不通过的方法自动降级并标明原因。
2.  **抗 R8 混淆的 Kotlin / Compose / 协程还原**：不靠类名，而是按字节码形状和不可混淆字符串定位运行时角色（例如 `Intrinsics.areEqual` 按空判断+ `equals` 方法体匹配；Compose `Composer` 按在至少 16 个静态方法末尾以 `[X, int+, int*]` 出现且入口调用 `X.(I)X` 的唯一类型锚定；被 R8 改名的 `CancellableContinuationImpl` / `probeCoroutineSuspended` / `intercepted` 同样按结构找回）。协程反转在类型推断前的 IR 层删除状态机分发边与早退边，校验器则直接对照反转前的原始 IR 复核：被删边对应的不可达块严格匹配、全程序交叉引用证明 `L$0` / `I$0` 溢出字段外部无人读取、剩余代码中 `Continuation` 对象仅合法用于挂起调用。无法证明精确还原的单元会整单元回退为 Java 或降级对应方法，不向 `.kt` 泄漏残缺状态机。
3.  **安全隔离的静态反混淆（ `string-decrypt` ）**：先扫全程序 `<clinit>` 提取只写一次的密钥数组与字符池，再用受步数预算和 `min-sdk` 语义守卫约束的求值器折叠常量与解密调用（Dalvik/ART 与 OpenJDK 存在版本行为分歧时保守拒绝），并把反射调用链改写为直接调用/字段读写。涉及 `Cipher` / `Mac` / `BigInteger` 时通过 JSON 协议发给隔离的 `java.base` 子进程求值， **绝不加载 APK 字节码**。
4.  **壳体掏空方法体识别**：对于被加壳抽取为空壳的构造函数，或塞入 ART 校验器必然拒收的垃圾指令的方法体，单独标出 `/* dex-rs: body removed by the packer */` ，不与正常反编译失败混为一谈。

* * *

## 五、实测表现与工具对比

### 实测数据

-   **格式与反汇编**：测试集及 700 万条真实 APK 指令上与 `dexdump -d` 100% 一致， `smali` / `baksmali` 往返 100% 一致。
-   **大型包导出速度**：151 MB / 112,887 类 / 700 万指令（10 DEX）的生产 Kotlin APK，16 线程导出约 **52 秒** （ `--verify off` ；开启 `--verify report` 约 `+13%` ， `--verify enforce` 约 `+27%` ），1 线程与 16 线程产物 0 字节差异； `--nav` 额外开销 `< 10%` 。
-   **321 个加壳/混淆 APK 静态语料库** （>639 万方法，静态分析其中可见 DEX 与壳体代码）：纯 Java 回退率 **`0.079%`** （单个壳家族最高 `0.190%` ），Kotlin 模式 **`0.409%`**，分流 `5,343` 个被壳掏空/校验器拒收的方法体， **0 崩溃、0 超时**。
-   **Kotlin 协程与重编译**：测试集协程反转率 **`97.8%` （88/90）**，151 MB 重度 R8 生产 APK 安全反转 **`47.29%` （5,291 / 11,187）** 且 `20,710` 个 `.kt` 文件 **0 例残缺状态机泄漏**；20 组 Kotlin 测试集在 `kotlinc 2.4.21` 下方法重编译率 **`76.3%` （d8） / `76.1%` （R8）**，执行等价对比（6,483 次调用） **0 行为差异**。

### 与主流工具的定位对比

`dexrs` 不是为了取代成熟交互式 GUI 工具，而是补齐确定性批处理、形式化语义校验和原生 R8 Kotlin 还原：

| 对比维度 | `dexrs` | `jadx` | `JEB` | `GDA` |
| --- | --- | --- | --- | --- |
| **实现与协议** | 安全 Rust，Apache-2.0 | Java，Apache-2.0 | Java，商业闭源 | C++，闭源免费 |
| **交互形态** | 纯 CLI + `nav.jsonl` 导航索引 | 成熟 GUI + CLI + 插件生态 | 商业 IDE 级 GUI / 调试器 | 轻量原生 Windows GUI |
| **Kotlin / 协程** | 原生 `--target kotlin` 、抗 R8 形状识别、IR 级协程反转 | 持续演进中的 Kotlin 支持 | 商业级 Kotlin 与反混淆 | 以 Java 伪代码快速分析为主 |
| **语义正确性保障** | 独立 AST->SSA 回降与模拟等价校验 + 显式降级 | 依靠长期实战积累与社区修复 | 商业团队长期维护 | 快速启发式结构化 |
| **静态反混淆隔离** | IR 层求值 + 隔离 `java.base` 子进程（不加载 APK 类） | 丰富反混淆选项与运行时插件 | 脚本 API 与动态联动 | 内置查壳与静态审计 |

* * *

## 六、局限、边界与后续计划

1.  **纯 CLI，暂无 GUI**：适合批处理、自动化分析管线，或配合 `export --nav` 生成的 `nav.jsonl` 接入外部编辑器（如 Neovim）。
2.  **纯静态分析，不做动态脱壳**：不执行目标 App，无法直接解开加密/抽取壳；需配合内存 dump 工具拿到修复后的 DEX 再输入 `dexrs` 。
3.  **非目标范围**：不做 APK 重打包或 smali 补丁，不支持 `ODEX` / `VDEX` / `CDEX` ，不做 APK 资源解码（不解析 `resources.arsc` 与二进制 `AndroidManifest.xml` ）。
4.  **重度 R8 下的覆盖边界**：本着“不能证明精确就退回”的原则，在 151 MB 重度 R8 生产 APK 上目前仍有约 53% 过于复杂的跨单元/内联协程状态机未能还原（约一半整单元回退为 Java，另一半在 Kotlin 单元内按单方法降级输出，`.kt` 文件保持 0 原始状态机泄漏）；Jetpack Compose 消除目前限定在 Compose 1.7.x 组栈形态，Compose 1.8+ 排在后续适配。
5.  **JCE / `BigInteger` 折叠依赖本机 JDK 17+**：基础字符串、Base64、SHA-2、算术与 `android.*` 折叠全在纯 Rust 内完成；缺少 JDK 时仅跳过 JCE/ `BigInteger` 折叠，不影响主流程。

**后续计划（ToDo）**：

-   基于内容寻址的常驻缓存守护进程
-   按需响应的 LSP 与 MCP 服务（方便接编辑器与 AI Agent，无需全量导出）
-   持久化保存用户的重命名、类型标注与注释
-   单方法延迟调优（目标 `<= 200ms` ）

* * *

## 七、致谢与反馈

特别感谢 **[jadx](https://github.com/skylot/jadx)** 的作者 **[skylot](https://github.com/skylot)** 以及整个 jadx 社区。十多年来 jadx 一直是开源 Android 逆向最重要的基石， `dexrs` 里的 `smart-naming` 与 `string-decrypt` 最初也是从我们自用的 jadx 插件演化而来，项目里对 Dalvik / d8 / R8 各种边角特性的理解都深受 jadx 社区启发。

欢迎看雪的各位师傅拿手头的脱壳 DEX、R8 混淆 Kotlin 包或 CrackMe 实测。遇到奇怪的降级案例、验证器误报/漏判，或值得支持的混淆形态，欢迎直接去 GitHub 提 Issue（附带最小复现或 smali 片段最好）：

**GitHub 仓库**：https://github.com/Arsylk/dexrs
