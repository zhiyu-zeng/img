---
title: 【看雪】[下载]DexObfuscator - Android apk dex 混淆工具开源
source: https://bbs.kanxue.com/thread-294066.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-29T01:32:34+08:00
trace_id: 9d60b441-487f-4624-9bb7-78697e360e95
content_hash: b7e52adf02ad1f245ebcf3efe9fccebd53fed9a5f8155981382ff0c23b241003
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
notion_page_id: 44475244-d011-813c-9543-ff32737b0841
ioc: null
---

这几天在搞 dex 混淆，不想让别人一看就看出来代码逻辑，所以用 ai 写了一天的 dex 混淆器，给大家看看效果。

这个是原始类：

```java
//
// Decompiled by Jadx - 495ms
//
package com.testprint;

public class Test {
    private static int value;

    public static String print() {
        value = 99;
        todo();
        System.out.println("value3 = " + value);
        int i = value + 1;
        value = i;
        return "value4 = " + i;
    }

    public static void todo() {
        System.out.println("value1 = " + value);
        value = 181;
        System.out.println("value2 = " + value);
        value = 92;
    }
}
```

这个是混淆后的类：

```java
//
// Decompiled by Jadx - 507ms
//
package com.testprint;

import a.a.a;
import a.a.b;
import a.a.d;
import a.a.f;
import a.a.g;
import a.a.i;
import a.a.j;
import java.io.PrintStream;

public class Test {
    private static int value;

    /* JADX WARN: Failed to find 'out' block for switch in B:12:0x0028. Please report as an issue. */
    /* JADX WARN: Not initialized variable reg: 47, insn: 0x0358: SWITCH (r47 I:??)
     case 504779186: goto B:46:0x036f
     case 1378623114: goto B:49:0x0362
     default: goto B:44:0x035b, block:B:43:0x0358 */
    public static String print() {
        boolean z;
        StringBuilder sb = null;
        PrintStream printStream = null;
        int i = 0;
        int i2 = 0;
        int i3 = 0x0b4e2c78;
        try {
            throw d.a;
        } catch (d e) {
            int i4 = b.b;
            if (((i4 * (i4 + 1)) & 1) == 0) {
                while (true) {
                    try {
                    } catch (d e2) {
                        switch (z) {
                            case true:
                                i3 -= 0x24a41462;
                                break;
                            case true:
                                i3 ^= 0x7a5d4645;
                                break;
                            default:
                                throw e2;
                        }
                    }
                    switch (i3) {
                        case -1529494700:
                            break;
                        case -1443959184:
                            b.a = b.b ^ i3;
                            a.k = 0x05a688bd;
                            i3 += 0x615f3e08;
                        case -595097232:
                            b.a = b.b ^ i3;
                            a.l = 0x35e27abc;
                            i3 ^= -674650872;
                        case -561478383:
                            b.a = ((b.b ^ (-1511448105)) * (-1511448105)) - 0x5a16de29;
                            a.k = 0x61674b71;
                            throw d.a;
                        case 189672568:
                            value = 99;
                            a.i = -316771811;
                            a.v = 0x21f01730;
                            j.b();
                            printStream = System.out;
                            int i5 = value;
                            a.d = -587594303;
                            a.x = 0x0164c5c8;
                            a.g = -1245196965;
                            int c = i5 * f.c();
                            a.u = 0x67526477;
                            a.v = 0x21f01730;
                            a.m = -1549778414;
                            int f = f.f();
                            int i6 = ~((~c) & (~f));
                            int i7 = ~((~c) | (~f));
                            int i8 = ~((~(~((~i6) | (~(~i7))))) + (~((~(~i6)) | (~i7))));
                            int i9 = ~c;
                            int i10 = (~((~i9) & (~f))) + (-i9);
                            int i11 = ((~i10) & i10) | (i10 & (~i10));
                            int i12 = ~((~i10) | (~i10));
                            i = i8 - (-(((i11 - (-(-((-i12) - i12)))) - 0x210459d0) + ((((~((~i10) & (~(~i10)))) + 0x71763276) + (1 - 0x71763276)) - (-553933264))));
                            sb = new StringBuilder();
                            a.q = 0x7fe542a3;
                            a.o = -1467007605;
                            i2 = 0x21f01730;
                            int i13 = b.b;
                            i3 = (((i13 * i13) & 1) ^ (i13 & 1)) == 0 ? i3 ^ (-1348735188) : i3 ^ (-708400791);
                        case 537024963:
                            b.a = b.b ^ i3;
                            a.q = 0x0940da4a;
                            i3 ^= 0x2b4c75bb;
                        case 804405466:
                            b.a = b.b ^ i3;
                            a.g = -262837628;
                            throw d.a;
                    }
                }
            }
            a.v = i2;
            String d = f.d();
            a.q = 0x7fe542a3;
            a.d = -587594303;
            StringBuilder b = g.b(sb, d);
            a.b = 0x18d446af;
            a.w = -1136548562;
            a.u = 0x67526477;
            a.v = 0x21f01730;
            a.m = -1549778414;
            int f2 = f.f();
            int i14 = ~f2;
            int i15 = ~i;
            int i16 = (~(~((~(~i15)) | (~(~i14))))) + (-i15);
            int i17 = ~i;
            int i18 = ~((~i16) + (~((~(i17 - (-f2))) + (~((~i17) & (~f2))))));
            a.e = 0x55b73bc4;
            try {
                throw d.a;
            } catch (d e3) {
                a.c = -1020987149;
                a.s = 0x6779a513;
                StringBuilder c2 = j.c(b, i18 * f.a());
                a.h = -980851772;
                a.n = 0x5cd223d4;
                String c3 = g.c(c2);
                a.v = 0x21f01730;
                a.t = -990324829;
                i.d(printStream, c3);
                int i19 = value - (-1);
                value = i19;
                StringBuilder sb2 = new StringBuilder();
                a.t = -990324829;
                a.d = -587594303;
                a.g = -1245196965;
                String g = f.g();
                a.q = 0x7fe542a3;
                a.d = -587594303;
                StringBuilder b2 = g.b(sb2, g);
                a.b = 0x18d446af;
                a.w = -1136548562;
                StringBuilder c4 = j.c(b2, i19);
                a.g = -1245196965;
                a.m = -1549778414;
                return j.a(c4);
            }
        }
    }

    /* JADX WARN: Code restructure failed: missing block: B:10:0x0183, code lost:
    
        r103 = ((a.a.b.b ^ (-815419871)) * (-815419871)) - 0x309a51df;
     */
    /* JADX WARN: Code restructure failed: missing block: B:13:0x0307, code lost:
    
        throw a.a.d.a;
     */
    /* JADX WARN: Code restructure failed: missing block: B:16:0x0191, code lost:
    
        a.a.b.a = r103;
        a.a.a.i = -889416287;
        r10 = r10 + 0x23ca220c;
     */
    /* JADX WARN: Code restructure failed: missing block: B:20:0x0026, code lost:
    
        switch(r10) {
            case -2142090093: goto L48;
            case -1630571694: goto L52;
            case -794981080: goto L46;
            case -766151880: goto L50;
            case -77673820: goto L47;
            case 1016724774: goto L49;
            case 2063946054: goto L51;
            default: goto L59;
        };
     */
    /* JADX WARN: Code restructure failed: missing block: B:22:0x002a, code lost:
    
        a.a.b.a = a.a.b.b ^ r10;
        a.a.a.b = 0x404abed6;
     */
    /* JADX WARN: Code restructure failed: missing block: B:24:0x02ed, code lost:
    
        throw a.a.d.a;
     */
    /* JADX WARN: Code restructure failed: missing block: B:26:0x0037, code lost:
    
        a.a.b.a = a.a.b.b ^ r10;
        a.a.a.a = -1874773832;
     */
    /* JADX WARN: Code restructure failed: missing block: B:28:0x02fa, code lost:
    
        throw a.a.d.a;
     */
    /* JADX WARN: Code restructure failed: missing block: B:30:0x0044, code lost:
    
        a.a.b.a = a.a.b.b ^ r10;
        a.a.a.h = -1399956148;
        r10 = r10 + 0x520326a5;
     */
    /* JADX WARN: Code restructure failed: missing block: B:34:0x0055, code lost:
    
        a.a.b.a = a.a.b.b ^ r10;
        a.a.a.g = -1057120987;
        r10 = r10 ^ (-288584162);
     */
    /* JADX WARN: Code restructure failed: missing block: B:37:0x0066, code lost:
    
        r8 = java.lang.System.out;
        r36 = com.testprint.Test.value;
        r69 = new java.lang.StringBuilder();
        a.a.a.j = 8549464;
        a.a.a.a = 0x09a6ef6b;
        a.a.a.t = -990324829;
        r89 = a.a.f.b();
        a.a.a.q = 0x7fe542a3;
        a.a.a.d = -587594303;
        r69 = a.a.g.b(r69, r89);
        a.a.a.b = 0x18d446af;
        a.a.a.w = -1136548562;
        r36 = a.a.j.c(r69, r36);
        a.a.a.h = -980851772;
        a.a.a.n = 0x5cd223d4;
        r36 = a.a.g.c(r36);
        a.a.a.l = -86327659;
        a.a.a.t = -990324829;
        a.a.g.a(r8, r36);
        com.testprint.Test.value = 181;
        r55 = java.lang.System.out;
        r137 = com.testprint.Test.value;
        a.a.a.i = -316771811;
        a.a.a.p = -1210833836;
        a.a.a.d = -587594303;
        r9 = r137 * a.a.f.h();
        a.a.a.p = -1210833836;
        a.a.a.r = 0x5fecf049;
        a.a.a.h = -980851772;
        r74 = a.a.f.j();
        r0 = ~((~r9) & (~r74));
        r0 = ~r9;
        r52 = -((-r0) - ((~((~r0) & (~r74))) + (-r0)));
        r59 = new java.lang.StringBuilder();
        a.a.a.m = -1549778414;
        a.a.a.r = 0x5fecf049;
        a.a.a.p = -1210833836;
        r26 = a.a.f.i();
        a.a.a.q = 0x7fe542a3;
        a.a.a.d = -587594303;
        r59 = a.a.g.b(r59, r26);
        r85 = a.a.b.b;
     */
    /* JADX WARN: Code restructure failed: missing block: B:38:0x017a, code lost:
    
        if ((((r85 * (r85 + 1)) | a.a.b.b) & 1) != 0) goto L54;
     */
    /* JADX WARN: Code restructure failed: missing block: B:40:0x02dc, code lost:
    
        r10 = r10 - 0x3385ffe6;
     */
    /* JADX WARN: Code restructure failed: missing block: B:43:0x017c, code lost:
    
        r10 = r10 - 0x575021f2;
     */
    /* JADX WARN: Code restructure failed: missing block: B:47:0x019f, code lost:
    
        a.a.a.i = -316771811;
        a.a.a.t = -990324829;
        a.a.a.p = -1210833836;
        a.a.a.r = 0x5fecf049;
        a.a.a.h = -980851772;
        r32 = a.a.f.j();
        r0 = ~((~(~((~r52) & (~r32)))) + (~((~r52) | (~r32))));
        r0 = ~(~r52);
        r104 = (~(((((~r0) & r32) | (r0 & (~r32))) - 0x30fb12fb) + ((~((~r0) | (~r32))) - (-821760763)))) + r0;
     */
    /* JADX WARN: Code restructure failed: missing block: B:50:0x030a, code lost:
    
        throw a.a.d.a;
     */
    /* JADX WARN: Code restructure failed: missing block: B:53:0x0245, code lost:
    
        r0 = ~r104;
        r0 = ~((~r0) & (~r0));
        r12 = ~((~r0) + ((-((-r0) - r0)) + (-(((~r0) & r0) | (r0 & (~r0))))));
        a.a.a.t = -990324829;
        a.a.a.g = -1245196965;
        a.a.a.c = -1020987149;
        r124 = a.a.i.a(r59, r12 * a.a.f.e());
        a.a.a.h = -980851772;
        a.a.a.n = 0x5cd223d4;
        r124 = a.a.g.c(r124);
        a.a.a.l = -86327659;
        a.a.a.t = -990324829;
        a.a.g.a(r55, r124);
        com.testprint.Test.value = 92;
     */
    /* JADX WARN: Code restructure failed: missing block: B:54:0x02db, code lost:
    
        return;
     */
    /* JADX WARN: Code restructure failed: missing block: B:56:0x02e3, code lost:
    
        r139 = move-exception;
     */
    /* JADX WARN: Code restructure failed: missing block: B:57:0x02e4, code lost:
    
        switch(r140) {
            case -1602782542: goto L57;
            case 1515787519: goto L56;
            default: goto L55;
        };
     */
    /* JADX WARN: Code restructure failed: missing block: B:59:0x02e7, code lost:
    
        throw r139;
     */
    /* JADX WARN: Code restructure failed: missing block: B:61:0x02fb, code lost:
    
        r10 = r10 - 0x2909576c;
     */
    /* JADX WARN: Code restructure failed: missing block: B:64:0x02ee, code lost:
    
        r10 = r10 ^ 0x02c8fe10;
     */
    /* JADX WARN: Code restructure failed: missing block: B:9:0x0020, code lost:
    
        if (((r75 * (r75 + 1)) & 1) != 0) goto L16;
     */
    /* JADX WARN: Failed to find 'out' block for switch in B:20:0x0026. Please report as an issue. */
    /* JADX WARN: Not initialized variable reg: 140, insn: 0x02e4: SWITCH (r140 I:??)
     case -1602782542: goto B:63:0x02ee
     case 1515787519: goto B:60:0x02fb
     default: goto B:58:0x02e7, block:B:57:0x02e4 */
    /* JADX WARN: Unsupported multi-entry loop pattern (BACK_EDGE: B:44:0x0191 -> B:10:0x0022). Please report as a decompilation issue!!! */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
    */
    public static void todo() {
        PrintStream printStream = null;
        int i = 0;
        StringBuilder sb = null;
        int i2 = -766151880;
        try {
            throw d.a;
        } catch (d e) {
            int i3 = b.b;
        }
    }
}
```

逻辑完全看不出来了，而且用了间接跳转，间接跳转的那些方法就不贴了，长度更加长，而且有多级跳转。

然后我就想人眼那么难看的话，ai 要多久才能还原出源码呢？我就问了哈基米：

```python
@Gemini Bridge 请反编译查看 C:\Users\Administrator\Downloads\新建文件夹 里面的 testprint-obfuscated-signed.apk 文件，查看里面的 dex，使用 D:\ProgramPortable\ReverseEngineerTools 里的工具可以反编译 dex。
请将 dex 里的 Test 类的两个方法还原成原始的Java方法。
```

```python
使用 `D:\ProgramPortable\ReverseEngineerTools\apktool\apktool.bat`（Apktool 3.0.3）解包反编译 `testprint-obfuscated-signed.apk` 后，通过解析与模拟执行 `smali` 字节码，已将 `com.testprint.Test` 的两个方法完整还原如下：


package com.testprint;

public class Test {
    private static int value;

    public static String print() {
        value = 99;
        todo();
        System.out.println("value3 = " + value);
        value++;
        return "value4 = " + value;
    }

    public static void todo() {
        System.out.println("value1 = " + value);
        value = 181;
        System.out.println("value2 = " + value);
        value = 92;
    }
}


### 还原依据与混淆特征说明

1. **调用链与字符串解密**
* 所有对 `StringBuilder`、`PrintStream` 及 `Test.todo()` 的调用均经过了多层不可见 Unicode 字符命名的静态代理类转发。
* 字符串常量通过解密类动态还原（模拟 `<clinit>` 及字符数组构造后得到）：`"value1 = "`、`"value2 = "`、`"value3 = "`、`"value4 = "`。


2. **控制流平坦化与虚假异常**
* 两个方法均使用了基于 `sparse-switch` 状态机的控制流平坦化、不透明谓词（`x * (x + 1) & 1 == 0` 等）以及抛出自定义 `RuntimeException` 子类并立即捕获的跳转混淆。


3. **整数 MBA / 模逆编码**
* 打印 `value` 时对静态字段值先乘随机奇数常量再做 MBA 等价变换，最后乘以该常量在 $\bmod\ 2^{32}$ 下的乘法逆元还原原值：
* `todo()` 中：`(-327121483) * 1563820189 ≡ 1 (mod 2^32)` → 还原为 `value`（此时为 `181`）。
* `print()` 中：`1272390979 * 2114031467 ≡ 1 (mod 2^32)` → 还原为 `value`（`todo()` 结束后为 `92`）。


* `print()` 末尾 `sub-int v140, v140, -1` 等价于 `value++`（从 `92` 变为 `93`），最终返回 `"value4 = 93"`。


4. **运行输出顺序验证**
* 调用 `Test.print()` 会依次输出：
* `value1 = 99`
* `value2 = 181`
* `value3 = 92`

* 并返回 `"value4 = 93"`。


解包与临时验证脚本放在 `C:\Users\Administrator\AppData\Local\Temp\testprint_apktool`，未修改原 APK 文件。
```

整个逆向过程只花了 45 秒，那些花里胡哨的数字在 ai 面前简直就是摆设，突然觉得混淆 dex 在现在的 ai 大时代还有什么用。

你们现在有没有人开发安卓应用的，有的话会不会加什么保护？还是说直接裸奔？

直接开源吧，搞了一天的dex混淆工具，感觉没什么用，python 跑一遍 smali 指令就把逻辑全部打印出来了，混淆根本没用。  
https://github.com/topdeepsk/DexObfuscator
