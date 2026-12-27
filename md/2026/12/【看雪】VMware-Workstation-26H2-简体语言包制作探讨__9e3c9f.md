---
title: 【看雪】VMware Workstation 26H2 简体语言包制作探讨
source: https://bbs.kanxue.com/thread-294047.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-27T18:14:55+08:00
trace_id: e36a0208-655d-4039-b4dc-e9c680e8dfd9
content_hash: 39b61eb15175f786605f2ac77c0f31f1fac870fce33104ffbdd041e8126ceaf0
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 4
  failed_urls:
    - upload/tmp/767964_BNKPXPJFBG4CNU8.webp
notion_page_id: 44375244-d011-81a9-a65f-f9a4164fbe2c
ioc: null
---

> 本文围绕一件事展开探讨：26.5.0 安装包没有简体中文，借助 AI 辅助、只用传统工具自制一份个人自用语言包时，究竟会遇到哪些格式问题，又该如何划定合法边界。全文不依赖任何专用分析平台，只使用 Python 标准库脚本、VMware 自带工具与官方旧版资源对照；不分发任何官方资源，也不提供修改官方程序的步骤。安装目录统一写作 `<VMWARE_DIR>` 。

* * *

## 一、起因

VMware Workstation 26H2（安装包版本号 26.5.0，下文称 26.5.0）发布后，界面语言里没有简体中文，只保留了英文、法文、西班牙文和日文。对习惯中文界面的用户来说，日常使用不方便。

于是有了一个很直接的想法： **用 AI 辅助写脚本，基于本机已经安装的软件自带文件，自己整理一份仅供个人使用的简体中文语言包。** 这里的「自带文件」指的是安装包里现成的西文词库和资源 DLL，以及早期官方版本曾提供的中文资源——全部从本机合法安装环境里读取，不去下载来源不明的第三方资源包。

思路看着简单：拿一套中文词条，把界面资源补齐，再让程序按 `zh_CN` 读取。可第一版跑起来，冒出来四个问题：

1.  编辑菜单里的「首选项」显示不对，右侧 `Ctrl+P` 提示没了，点它也没正常反应；
2.  有些对话框能弹出来，但「确定」「取消」按钮点了像没点一样；
3.  界面文字有截断、串行的情况；
4.  主界面和首选项已经是中文了， **虚拟网络编辑器却还是英文**。

把现象归一下类就很清楚：前个问题出在 **文件格式** 上——只替换了文字，没处理文字外面的结构信息；第四个根本不是翻译问题，词条其实全翻了，是语言标识没有正常下去。

于是排查就按程序读取语言数据的顺序来：先词库，再资源，最后语言选择逻辑。整篇文章也按这个顺序写。

![⚠️ 图片托管失败 · 图片描述](upload/tmp/767964_BNKPXPJFBG4CNU8.webp)

![⚠️ 图片托管失败 · 图片描述](https://bbs.kanxue.com/upload/tmp/767964_BNKPXPJFBG4CNU8.webp)

* * *

## 二、先把法律和合规边界说清楚

这类话题很容易「好心办坏事」，所以先把范围划明白，再谈技术：

-   **权利归属**：Broadcom、VMware、Workstation 及相关名称、标识、软件和资源文件归权利人所有。本文只在指称该软件时使用这些名称， **不代表官方，未经授权，也不构成背书**。
-   **不分发任何受保护资源**：本文不提供成品语言包，不提供从旧版提取的中文词库或 DLL，也不引导读者去下载第三方资源包。所有分析对象仅限本机已合法安装的软件自带文件，整理结果仅供个人学习研究，不传播、不商用。
-   **不提供修改官方程序的步骤**：文中会解释「虚拟网络编辑器为何仍是英文」的成因和字节差异，属于原理记录； **不提供修改官方 DLL 的命令、脚本、参数、补丁工具或成品文件**。修改商业软件可能违反最终用户许可协议（EULA）及所在地区法律，是否进行、后果如何，需自行评估并承担全部责任。
-   **不涉及授权绕过**：讨论范围限于界面语言数据的读取逻辑，与授权验证、许可校验、序列号、技术保护措施无关。
-   **删除机制**：若权利人对内容有异议，可通过发布平台联系作者删除。

后文涉及 `vmwarebase.dll` 的章节，只讲「怎么查明的」，不讲「如何修改」。

* * *

## 三、所用工具清单

整套流程没有引入任何专用分析平台，也没有安装第三方库，工具就四类：

| 工具  | 具体用途 |
| --- | --- |
| **Python 3 标准库脚本** | `pe_res.py` 解析 PE 头、节区和资源目录； `build_vmsg.py` 生成词库； `pe_localize.py` 按槽重建 `RT_STRING` 并做往返自检； `build_final.py` 组装最终 DLL；若干 `diag_*.py` 负责差异定位 |
| **VMware 自带 `dictionaryTool.exe`** | 用 `-q print` 校验词库语法、导出字典用于逐条对照 |
| **官方版本资源作参照** | 当前 26.5.0 西班牙文词库与 DLL 作「键集合、占位符、控制转义、控件布局」基准；早期 17.6.4 中文资源与 26.0.1 增量作中文译文来源 |
| **Windows 自带工具** | 服务状态查看、进程占用核对，以及启动后的界面截图比对 |

选这套工具的原因很实在： **每一步都能留下看得见的文本产物**——词库统计、差异清单、指纹比对结果、引用命中列表，逐行可查、可复核。脚本由 AI 辅助编写，但每个结论都要靠工具输出验证，避免AI凭空想象。

* * *

## 四、先弄清语言包由哪几部分组成

动手前先看界面文字从哪来。它不是单个大文件，而是三层：

| 层次  | 对应文件 | 作用  |
| --- | --- | --- |
| 词库  | `<VMWARE_DIR>\messages\<locale>\vmware.vmsg` | 菜单、提示的文字， `键 = "值"` 形式，共 7055 条；首行必须是 `.encoding = "UTF-8"` |
| 界面资源 | `vmui-<locale>.dll` 、 `vmappsdk-<locale>.dll` | 对话框布局、按钮位置、字符串表，决定界面「怎么摆」 |
| 语言开关 | `%APPDATA%\VMware\preferences.ini` 中的 `pref.locale = "zh_CN"` | 决定去读哪一套词库和资源 |

程序启动的顺序是：先读语言开关确定 `locale` ，再按 `locale` 找词库取文字，同时加载对应的资源 DLL 摆放对话框。三层里任何一层没接上，界面就会出问题——这也是排查顺序的依据。

先记一个容易踩的细节：`.encoding = "UTF-8"` 不能删。删掉后 `dictionaryTool.exe` 会按 GBK 猜测中文编码，直接报出一片解码错误。

* * *

## 五、问题一：菜单的 Ctrl+P 提示消失，「首选项」点不动

### 现象

「首选项」这一项显示不对，右侧快捷键提示 `Ctrl+P` 没了，点上去也不正常。相同位置的英文版、西班牙文版都正常。

### 原因：把控制指令当成了普通字符

拿当前版本西班牙文词库作基准，这一条是：

```
msg.vmui.menu.edit.prefs = "P&referencias...|09Ctrl+P"
```

`|09` 不是普通文本，而是 vmsg 的 **控制转义**，代表一个制表符。菜单渲染时靠它把左边的菜单名和右边的快捷键提示分到两列。

vmsg 常用控制转义只有几个，含义各不相同：

```python
|09 —— 制表符，菜单里把名称和快捷键提示分到两列
|0A —— 换行
|22 —— 双引号字符
|7C —— 一个真正的竖线字符
|23 —— 一个真正的 # 字符
```

要分清 `|7C` 和 `|09` / `|0A` ：前者表示「输出一个竖线字符」，后两者表示「执行一个排版动作」。长得像，语义完全不同。

最初生成脚本时，为了「安全」把所有竖线一律转义：

```python
def escape_value(v):
    return v.replace('|', '|7C').replace('"', '|22').replace('\r', '').replace('\n', '|0A')
```

问题就在这里：译文里本来就有的合法 `|09` ，被二次转义成了 `|7C09` 。程序读到的不再是「制表符 + `Ctrl+P` 」，而是「一个竖线 + 文字 `09Ctrl+P` 」。列分隔没了，快捷键映射跟着错乱，一次污染 **1169 条** 词条：

```
官方西文 : P&referencias...|09Ctrl+P
出错初版 : 首选项(&R)...|7C09Ctrl+P
修正之后 : 首选项...|09Ctrl+P
```

多行提示中的 `|0A` 同样被改成了 `|7C0A` ，换行一并丢失，修复后如下图所示：  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/132781197de0544e.webp)
  
也可以正常点击打开了  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3f499c57d69a29bf.webp)

### 为什么AI写的校验器没有找出问题

反直觉的地方是：拿 `dictionaryTool.exe -q print` 检查出错那版词库， **7055 行全部通过，0 错误**。

因为 `|7C09` 在语法上完全合法：它是一个转义竖线，后面跟着 `09Ctrl+P` 这串普通文字。校验器只判断「写得合不合规矩」，不判断「是不是原来想表达的意思」。

所以结论是： **语法通过不等于语义正确。** 只要涉及控制转义和 `%s` / `%d` 占位符，必须拿源语言词库逐条对齐。

### 修正规则

改法分三步，都在 `build_vmsg.py` 里完成：

1.  `align_placeholders(zh, es)` ：保证中文译文中 `printf` 占位符的顺序和数量与当前版本一致；
2.  `align_escapes(zh, es)` ：把控制转义序列与当前版本逐条对齐，多余的尾部换行补回或删去；
3.  `escape_value(v)` ：先识别已有的 `|XX` ，只处理真实换行和没转义的裸引号，绝不动合法转义。

```python
CTRL_ESC  = re.compile(r'\|(?:09|0A|0D|7C|23)', re.I)
QUOTE_ESC = re.compile(r'\|22', re.I)

def escape_value(v):
    v = v.replace('\r', '').replace('\n', '|0A')
    return QUOTE_ESC.sub('\x00', v).replace('"', '|22').replace('\x00', '|22')
```

对齐之后： `|09` 42 处、 `|0A` 1394 处、 `|7C` 102 处、 `|23` 9 处，与官方西文完全一致； `|7C09` 归零， `dictionaryTool print` 仍是 7055 行 0 错误。

> 小结：改带转义的文本，先分清「动作指令」和「字面字符」，再拿源语言逐项对照，不能一视同仁地全转义。

* * *

## 六、问题二：字符串表读串截断、串行

词库修好后，接下来看 DLL 里的字符串表。这部分用 `pe_res.py` 手写解析，用 `pe_localize.py` 按槽重建。

### 结构事实

Windows 资源中的 `RT_STRING` （类型编号 6）按组存放，每组 16 个槽位，每槽格式固定：

```
[2 字节字符数][UTF-16LE 字符数据，不带结尾 NUL]
```

字符串前面这个小数字写明本槽实际有几个字符，槽位之间 **没有分隔符**。程序全靠它判断一段在哪里结束、下一段从哪里开始。

### 出错原因

中文往往比西文短。最初生成 DLL 时图省事，用了「按原长度覆盖 + 补 `00 00` 」：短中文写进原位，空出的字节补零， **但那个 2 字节字符数仍留着旧值**。

程序照旧数字往下读，就把补进去的零、甚至下一槽的内容一起读了进来，表现为文字截断或串行。实测「长度前缀与实际内容不一致」的位置有 **14 处**。

### 修正方法

按槽位重建，而不是补零： `parse_string_block()` 读出 16 个槽位的真实字符数和文本，替换后由 `build_string_block()` 按新字符数重新写前缀，再同步更新整个资源块大小与 `IMAGE_RESOURCE_DATA_ENTRY.Size` 。

写入前加一道自检 `roundtrip_ok()` ：把资源「解析一遍 → 按解析结果重新拼回 → 与原文件逐字节比对」，完全相等才说明解析器真懂这块结构，才允许落盘；对不上的块直接跳过。

> 小结：凡是带长度前缀、无分隔符的紧凑结构，改内容必须同步改长度；补零不能代替重排。

* * *

## 七、问题三：对话框能弹出来，按钮却点不动

这一类最让人摸不着头脑：界面出来了，但「确定」「取消」点了像没点一样，首选项里的树和输入框也歪了。

### 结构事实

对话框资源 `RT_DIALOG` （类型编号 5）不是一整块文本，而是一个对话框头后面跟着若干控件模板。每个控件的菜单名、类名、标题都是 UTF-16 字符串， **这些字符串的长度直接决定下一个控件从哪个字节开始**。

所以把英文标签换成更短的中文再补 `00 00` ，和上一节表面相似，后果却更重：变长结构中间多出来的 `00 00` 会被 Windows 当成新的字符串数据读走，从那里开始，后面每个控件的 ID、坐标、窗口类全部错位。按钮还在，但已经不是原来那个按钮。

有一条日志能帮助确认不是代码逻辑坏了：日志里已经打出 `MenuButtonClicked: 10204` ，说明点击消息确实送到了程序。 **消息到了却没有正确响应**，问题就在资源模板。

### 修正方法：先验证结构同构，再整块替换

逐字节改变长模板风险高，补零又必然出错。所以换了个保守思路： **不逐个改控件，而是考虑整块采用官方旧版（17.6.4）的中文对话框资源——前提是先用脚本证明它和新版结构完全一致。**

`diag_fp.py` 里的做法是给每个对话框算一份「结构指纹」：

```python
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Fingerprint dialog structure by stripping UTF-16 text and NUL padding."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pe_res import PEFile
from diag_struct import skeleton

ROOT = r'C:\VMware\VMware Workstation\messages'
REF = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ref')

def fp(d):
    s = skeleton(d)
    # collapse runs of zero words to one marker, strip trailing zeros
    out = []
    last_zero = False
    for i in range(0, len(s) - 1, 2):
        w = s[i] | (s[i+1] << 8)
        if w == 0:
            last_zero = True
        else:
            if last_zero:
                out.append(0)
                last_zero = False
            out.append(w)
    while out and out[-1] == 0:
        out.pop()
    return out

for es_rel, ref_name in [('es/vmappsdk-es.dll', 'base_17.6.4_vmappsdk-zh_CN.dll'),
                         ('es/vmui-es.dll', 'base_17.6.4_vmui-zh_CN.dll')]:
    a = PEFile(os.path.join(ROOT, es_rel))
    b = PEFile(os.path.join(REF, ref_name))
    ra = {(p[0], p[1]): (off, sz) for p, off, sz, cp, lang in a.resources()}
    rb = {(p[0], p[1]): (off, sz) for p, off, sz, cp, lang in b.resources()}
    print('===', es_rel)
    for t in (4, 5):
        same, diff = [], []
        for k in sorted(k for k in ra if k[0] == t):
            if k not in rb:
                diff.append((k[1], 'missing')); continue
            o1, s1 = ra[k]; o2, s2 = rb[k]
            f1, f2 = fp(a.d[o1:o1+s1]), fp(b.d[o2:o2+s2])
            if f1 == f2:
                same.append(k[1])
            else:
                diff.append((k[1], len(f1), len(f2)))
        print(' type', t, 'SAME:', len(same), same)
        print('       DIFF:', len(diff), diff)
```

1.  `skeleton()` 按 UTF-16 逐字扫描，把所有可打印字符（中文、西文、标点）统一归零为 `0x0000` ，保留控件 ID、坐标、样式、类标志等结构字段；
2.  把连续的零字压成一个标记，抽出剩余非零字作为指纹；
3.  只有当本机 26.5.0 西文对话框与官方 17.6.4 中文对话框的指纹 **长度相同、逐项相等** （只放行字体点大小 `8 ↔ 9` 这一处差异），且旧版资源不大于新版时，才整块替换；
4.  同步更新资源大小、清零 PE 校验和； `RT_MENU` （菜单资源）完全不动，因为菜单文字已经由 vmsg 管理。

`build_final.py` 的实际结果：

```python
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Final safe zh_CN DLL builder for VMware Workstation 26.5.0.

Strategy (zero hand-patched binary structures):
- Base: official 26.5.0 es DLLs, byte-for-byte, except selected resources.
- RT_DIALOG(5): replace whole resource with official 17.6.4 zh_CN resource ONLY
  when the ordered non-zero structure words (excluding font pointSize) match
  exactly and the official resource is not larger. Controls, IDs, coordinates
  and classes are therefore identical to 26.5.0.
- RT_STRING(6): rebuild via round-trip-verified parser, substituting official
  zh_CN strings slot by slot (with explicit mapping for version differences).
- RT_VERSION(16): set language ID to 0x0804.
- Update IMAGE_RESOURCE_DATA_ENTRY.Size for every changed resource, zero PE
  checksum. RT_MENU(4) is left untouched (menus are already localized via vmsg).
"""
import os, sys, struct, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pe_res import PEFile
from pe_localize import parse_string_block, build_string_block, roundtrip_ok, resource_dataentry_off

def skeleton(d):
    """Bytes with UTF-16LE text runs replaced by NUL words (structure fingerprint)."""
    out = bytearray()
    i = 0
    def ok(w):
        return ((0x20 <= w <= 0x7e) or (0xa0 <= w <= 0xff) or
                (0x2000 <= w <= 0x206f) or (0x3000 <= w <= 0x303f) or
                (0x4e00 <= w <= 0x9fff) or (0xff00 <= w <= 0xffef))
    while i + 1 < len(d):
        w = d[i] | (d[i+1] << 8)
        if ok(w):
            while i + 1 < len(d) and ok(d[i] | (d[i+1] << 8)):
                i += 2
            out += b'\x00\x00'
        else:
            out += d[i:i+2]
            i += 2
    if i < len(d):
        out += d[i:]
    return bytes(out)

ROOT = r'C:\VMware\VMware Workstation\messages'
WORK = os.path.dirname(os.path.abspath(__file__))
REF = os.path.join(WORK, 'ref')
DIST = os.path.join(WORK, 'dist', 'zh_CN')

# Manual overrides for RT_STRING slots where 17.6.4 zh differs from 26.5.0 es
STR_MAP = {
    (6, 2085): {'Error': '错误'},
    (6, 2091): {'Alto': '高'},
    (6, 2100): {'Bajo': '低'},
    (6, 2104): {'Normal': '正常'},
    (6, 2122): {'Memoria': '内存', 'Prioridad': '优先级'},
    (6, 2123): {'Teclas de acceso rápido': '热键', 'Entrada': '输入'},
    (6, 2124): {
        'USB': 'USB',
        'Área de trabajo': '工作区',
        'Pantalla': '显示',
        'Actualizaciones': '更新',
        'Comentarios': '反馈',
        'Máquinas virtuales compartidas': '共享虚拟机',
    },
    (6, 2554): {'Dispositivos': '设备'},
}

def nzwords(d):
    s = skeleton(d)
    return tuple(s[i] | (s[i+1] << 8) for i in range(0, len(s)-1, 2)
                 if (s[i] | (s[i+1] << 8)) != 0)

def patch_version_info(data):
    out = bytearray(data)
    out = out.replace('0x0C0A04b0'.encode('utf-16le'), '0x080404b0'.encode('utf-16le'))
    out = out.replace('0C0A04b0'.encode('utf-16le'), '080404b0'.encode('utf-16le'))
    out = out.replace(b'\x0a\x0c\xb0\x04', b'\x04\x08\xb0\x04')
    return bytes(out)

def build_one(es_path, ref_path, out_path):
    a = PEFile(es_path)
    b = PEFile(ref_path)
    ra = {(p[0], p[1]): (off, sz, lang) for p, off, sz, cp, lang in a.resources()}
    rb = {(p[0], p[1]): (off, sz, lang) for p, off, sz, cp, lang in b.resources()}
    data = bytearray(a.d)
    stats = {'dialog': [], 'str': [], 'skip_dialog': [], 'ver': 0}

    for key, (off, sz, lang) in sorted(ra.items(), key=lambda kv: (str(kv[0][0]), str(kv[0][1]))):
        rtype, rid = key
        if rtype == 16:
            data[off:off+sz] = patch_version_info(data[off:off+sz])
            stats['ver'] += 1
            continue
        if rtype == 6 and key in rb:
            src = a.d[off:off+sz]
            if not roundtrip_ok(6, src):
                print('  skip STR (roundtrip)', key); continue
            slots = parse_string_block(src)
            mp = STR_MAP.get(key)
            if mp is not None:
                new_slots = [(n, mp.get(txt, txt), raw) for n, txt, raw in slots]
            else:
                # generic: official zh by slot index when slot counts match
                o2, s2, _ = rb[key]
                zh_slots = parse_string_block(b.d[o2:o2+s2])
                if len(zh_slots) == len(slots):
                    new_slots = [(n, zt, zraw) for (n, t, raw), (_, zt, zraw) in zip(slots, zh_slots)]
                else:
                    print('  skip STR (slot count)', key, len(slots), len(zh_slots))
                    continue
            blob = build_string_block(new_slots)
            if len(blob) > sz:
                print('  skip STR (larger)', key); continue
            data[off:off+sz] = blob + b'\0' * (sz - len(blob))
            for de in resource_dataentry_off(a, off):
                struct.pack_into('<I', data, de, len(blob))
            stats['str'].append(rid)
            continue
        if rtype == 5 and key in rb:
            o2, s2, _ = rb[key]
            src = a.d[off:off+sz]
            dst = b.d[o2:o2+s2]
            w1, w2 = nzwords(src), nzwords(dst)
            # Only allowed structural difference: font pointSize 8pt vs 9pt
            diffs = [(x, y) for x, y in zip(w1, w2) if x != y]
            same = (len(w1) == len(w2) and all(p in ((8, 9), (9, 8)) for p in diffs))
            if not same:
                stats['skip_dialog'].append(rid)
                continue
            if s2 > sz:
                stats['skip_dialog'].append('larger:%d' % rid)
                continue
            data[off:off+sz] = dst + b'\0' * (sz - s2)
            for de in resource_dataentry_off(a, off):
                struct.pack_into('<I', data, de, s2)
            stats['dialog'].append(rid)

    struct.pack_into('<I', data, a.checksum_off, 0)
    with open(out_path, 'wb') as f:
        f.write(data)
    print(os.path.basename(out_path), 'size', len(data))
    print('  DIALOG replaced:', len(stats['dialog']), stats['dialog'])
    print('  STRING replaced:', len(stats['str']), stats['str'])
    print('  DIALOG skipped:', len(stats['skip_dialog']), stats['skip_dialog'])
    print('  VERSION patched:', stats['ver'])

    # verify resulting PE resource tree
    v = PEFile(out_path)
    n = len(v.resources())
    assert n == len(a.resources()), 'resource count changed'
    for p, o, s, cp, lang in v.resources():
        assert o + s <= len(v.d), 'resource out of bounds'
    print('  verified resources:', n)

def main():
    os.makedirs(DIST, exist_ok=True)
    build_one(os.path.join(ROOT, 'es/vmui-es.dll'),
              os.path.join(REF, 'base_17.6.4_vmui-zh_CN.dll'),
              os.path.join(DIST, 'vmui-zh_CN.dll'))
    build_one(os.path.join(ROOT, 'es/vmappsdk-es.dll'),
              os.path.join(REF, 'base_17.6.4_vmappsdk-zh_CN.dll'),
              os.path.join(DIST, 'vmappsdk-zh_CN.dll'))

if __name__ == '__main__':
    main()
```

-   `vmappsdk-zh_CN.dll` ：替换 31 个对话框 + 8 个字符串块；
-   `vmui-zh_CN.dll` ：替换 9 个对话框；
-   资源树条目数（2912 / 64）一条未增未减，40 个对话框全部同构，RT_STRING 长度前缀违规 0 处；
-   另有 9 个新版新增或改版过的向导对话框，指纹对不上， **主动跳过、保留英文**。

宁可少翻几处，也不冒把界面结构改坏的风险。

> 小结：变长结构不能补零凑数；要么先证明结构完全一致再整块替换，要么原样别动。

* * *

## 八、问题四：主界面中文了，虚拟网络编辑器为什么还是英文

前三个问题解决后，主界面和首选项基本全中文，但打开「虚拟网络编辑器」依然是英文。

### 先排除「没翻全」

查了一下， `vmnetcfg.exe` 里共有 220 处界面文本，全部是 `@&!*@*@(msg.vmnetcfg.*)` 这样的消息键引用；而整理的 `zh_CN` 词库里， **这 220 条一条不落都已经是中文**。

所以不是翻译缺漏，是这些词条没有虚拟网络编辑器正常使用。

### 定位原因

这一步没有反编译整个程序，只用了两个很朴素的 Python 脚本：

**第一步，找短语言字符串的 RVA。** 用 `pe_res.py` 读出 `vmwarebase.dll` 的节区表，在 `.rdata` 里搜 `"ja"` 、 `"fr"` 、 `"es"` 、 `"en"` 、 `"zh_CN"` 这几个短字符串，记下各自的 RVA：

```rust
0x4d4fdc -> "ja"       0x4c9edc -> "fr"      0x4be9c4 -> "es"
0x4d4b68 -> "en"       0x4d54e4 -> "zh_CN"
```

**第二步，在 `.text` 里扫 RIP-relative 引用。** x64 指令里 `48 8D 0D xx xx xx xx` 这类 `lea` 用相对偏移指向数据，目标 RVA 的计算公式是：

```
目标 RVA = 当前指令 RVA + 7 + disp32
```

`diag_locale5.py` 遍历 `.text` 所有可能的 RIP-relative 指令，把算出的目标 RVA 与上表比对，命中一批引用。其中 `0x143712` 处的 12 字节最有说服力：

```
原版 : 83 F8 11 75 22 48 8D 0D BE 0C 39 00   ; 比较 0x11，引用 "ja"
对照 : 83 F8 04 75 22 48 8D 0D C6 11 39 00   ; 比较 0x04，引用 "zh_CN"
```

`0x143714` 处的 `cmp eax, 0x11` 对应日文语言号。再看 `lea` 指令： `0x143717` 开始的 7 字节，下一条指令 RVA 是 `0x14431E` ；`.rdata` 节的 `VA - PointerToRawData = 0x1000` ，所以 `文件偏移 = RVA - 0x1000` ：

-   原版 `disp32 = 0x390CBE` → 目标 RVA `0x4D4FDC` → 文件偏移 `0x4D3FDC` ，内容为 `"ja"` ；
-   对照值 `0x3911C6` → 目标 RVA `0x4D54E4` → 文件偏移 `0x4D44E4` ，内容为 `"zh_CN"` 。

`"zh_CN"` 本来就存在于 DLL 内（附近还有 `ja_JP` 、 `zh_Hans_CN` ）。也就是说，这个分支的差异只在比较对象和字符串指针，没有新增字符串，也没有改变文件长度；对应代价是原本用于日文的分支被占用。

顺带记两个容易混淆的点： **RVA 与文件偏移不是同一个数**，两者相差节区的对齐偏移，混用会把不相干的字节当成证据；另外 **LANGID 是 LCID 的低位**，简体中文 `0x0804` 对应 `0x004` ，不在下表列出的映射里。

| 语言号低位 | 映射结果 |
| --- | --- |
| `0x0A` | `es` （西班牙文） |
| `0x0C` | `fr` （法文） |
| `0x11` | `ja` （日文） |
| `0x04` | **无对应项（简体中文）** |

`Locale_GetUserLanguage` 查不到 `0x04` ，传给 `Msg_SetLocaleEx` 的语言标识为空；子组件拿不到有效语言，就退回自带的英文。

到这里可以确认： **虚拟网络编辑器仍是英文，是语言标识没有传递下去，与词库翻译是否完成无关。**  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e44f772cf8ed497.webp)

### 为什么排查时会遇到「文件被占用」

只关闭虚拟网络编辑器窗口，并不能解除对 `vmwarebase.dll` 的占用，因为常驻服务 `VMAuthdService` （ `vmware-authd.exe` ）也映射了这个 DLL。另外，语言选择在进程启动早期就被缓存，已经打开的进程不会事后自动切换语言。这两点解释了「为什么改不动、为什么看不到变化」，但如前所述，本文只记录原因，不提供针对官方文件的修改步骤。

### 合规的做法

希望官方支持简体中文，最稳妥的途径是通过 Broadcom 官方渠道反馈需求，或在后续版本关注官方语言更新。 `zh_CN` 词库方案只新增自建语言文件、不改动任何官方程序文件，是本次实践中风险最低的做法；涉及官方 DLL 的内容，仅作为理解故障原因的技术记录。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3ffce81cfc93742b.webp)

先在.rdata 找字符串 RVA，再在.text 扫 RIP-relative 引用。\*

* * *

## 九、把这套排查顺序整理成五条经验

回头看，真正省时间的不是某段代码，而是排查顺序。这五条换到别的软件、别的语言包上同样适用：

1.  **语法过了，还要查语义。** AI写的词库校验器只证明格式合规；控制转义与占位符必须拿源语言逐条比对， `|7C09` 这种「语法没报错但意思错了」的字符串从只有对照使用才会发现问题。
2.  **先看日志，再猜代码。** 日志里 `MenuButtonClicked` 已经触发，就不该继续死磕消息循环，应直接检查资源模板。
3.  **先做隔离版本，再逐层放开。** 先做一版最保守的：DLL 全部用官方原版字节，只上词库。故障消失，问题就落在资源改写侧；确认功能正常后，再逐块放开通过结构校验的资源。
4.  **解析器先自检，再写入。** 「解析 → 重建 → 与原文件逐字节相等」这道关过不了，就不碰它；宁可跳过，不可硬写。
5.  **文件被占用时，先找真正的占用者。** 常驻服务也可能映射同一个 DLL，只盯着用户态窗口会白忙活；用系统工具查清占用来源，比反复复制重命名可靠。

* * *

## 十、回到标题：这件事值得怎么看待

把整个过程串起来看，它与其说是「做了个汉化」，不如说是一次 **关于软件本地化边界的实地观察**：

-   官方语言列表的变化是产品决策，用户能做的是通过正式渠道表达需求；自制语言包解决的是个人使用不便，不能替代官方支持，更不能当成可分发的产品。
-   真正花时间的不是翻译本身，而是搞清楚三层格式各自约束了什么： `vmsg` 的转义语义、 `RT_STRING` 的长度前缀、 `RT_DIALOG` 的变长模板。这些规则不写在教程里，只能靠格式文档、逐字节对照和反复自检推出来。
-   借助 AI 辅助写脚本能显著加快速度，但 **脚本输出的每一个数字都要有独立工具复核**：校验器报 0 错误不等于语义正确，结构指纹同构才敢整块替换，这个「先验证再动手」的习惯，比任何一段代码都重要。
-   技术上的「能做到」和法律上的「可以分发」是两回事。理解一个软件怎么读取语言数据，和把它做成可传播的资源包，性质完全不同；本文只停在前者。

## 备注

-   VMware、Broadcom 及相关产品名称与标识归各自权利人所有；本文为独立技术分析记录，与上述权利人无任何关联、授权或背书关系。
-   本文不提供、不分发任何官方软件、语言资源或衍生二进制文件；读者应仅在本机合法安装环境内、以个人学习研究为目的使用文中思路，并自行遵守适用的软件许可协议与当地法律。
-   文中涉及官方二进制的内容仅为故障成因的原理说明，不构成修改建议，亦不提供实施工具或步骤；因自行操作产生的一切后果由使用者自行承担。
