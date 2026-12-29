---
title: 【看雪】微信聊天记录删了真的就找不到了吗？
source: https://bbs.kanxue.com/thread-294069.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-29T11:27:15+08:00
trace_id: ac7b0b5c-5dd2-426b-a46d-8f8ed48c8330
content_hash: 193eb8df32519f9550214ab86a1ac4deb470564f456606887ea41cdad4d34c5d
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
notion_page_id: 44575244-d011-8121-bbaa-cd60bd7b1457
ioc: null
---

删掉微信聊天记录后想要找回来，有什么办法吗？这里分享一个我的实战：因为一些特殊原因，需要从一台 Android 手机里尽量恢复一段多天前删掉的微信单聊记录。

> 说明：样本来自一台已 Root 的 Android 17 手机（微信 8.0.79 / 3200），数据库与缓存均在机主授权下通过 Root 提取并解密。文中展示的真实聊天记录恢复结果均已打码处理，真实账号和设备标识均已隐去；第三、四节的 FTS5 原理实验脚本，用本地 Python 和自带 FTS5 的 SQLite 即可直接复现。

## 一、先跑常规 SQL：只剩一条记录，顺手踩了个字段坑

手头的材料分两批：一批是之前冻结下来的数据库和配套文件（已做好可正常读取的解密副本），另一批是后来经机主授权、从手机上提取的部分微信缓存。因为两批数据的采集时间不同，分析时不能把它们硬凑成某一秒的完整快照。

拿到解密库后，先跑两条常规 SQL 摸底（真实账号用绑定参数代替）：

```sql
-- 主库
SELECT msgId, isSend, type, createTime, talkerId
FROM message
WHERE talker = :peer;

-- 全文索引库
SELECT docid, entity_id, aux_index, talker, timestamp, subtype
FROM FTS5MetaMessage
WHERE aux_index = :peer;
```

两条查询的执行结果如下（账号与精确年份已打码）：

```
-- 主库 message（共 1 行）
(999229, 1, 1, 1798389541096, None)

-- 全文库 FTS5MetaMessage（共 1 行，账号已打码）
(824695, 999229, 'wxid_****', 'wxid_self****', 1798389541096, 41)
```

主库里大概有 95 万条消息，目标会话只剩这一条；全文库里也能查到对应的一条。主库里这条记录的 `talkerId` 恰好是 `NULL` ，如果一开始拿整数 ID 扫全库，连这唯一的一条都会漏掉。

这里还踩了个字段坑：两张表里都有 `talker` ，但含义不一样。我抽了 40,888 条两边能按消息号对上、会话一致的现存单聊文字做核对：19,282 条发出去的消息，在 FTS 表里 `talker` 填的是本机账号；21,606 条收到的消息， `talker` 才和会话账号一致。拿对方账号去筛 FTS 表的 `talker` ，自己发出去的那一半对话会直接漏掉。

最后核对出的字段映射关系如下（换了微信版本，建议先拿几条现存消息重新验证）：

```
message.talker     ←→  FTS5MetaMessage.aux_index     会话
message.msgId      ←→  FTS5MetaMessage.entity_id     本地消息
                       FTS5MetaMessage.docid         全文文档号
                                  ↕
                       FTS5IndexMessage_content.id
```

## 二、常规页级排查全军覆没：为什么全是零？

常规 SQL 查不到，下一步自然是往下钻到 SQLite 页级别。本次主库页大小是 1,024 字节，页尾有 16 字节保留区；全文库页大小 4,096 字节，保留区 48 字节。

先看主库一张普通表叶页（不含第 1 页那 100 字节的文件头）的布局，后面几步排查都会对照这张图：

```
页内低地址                                             高地址
┌────────┬────────────┬──────────────┬──────────────┬────────┐
│  页头  │ cell 指针区 │ 未分配间隙   │ cell 内容区  │ 保留区 │
│ 8 字节 │ 每项 2 字节 │              │ 含 freeblock │ 16 B   │
└────────┴────────────┴──────────────┴──────────────┴────────┘
                       ↑              ↑
                   8 + 2 × N      页头偏移 5 处的值
```

下面按实际排查顺序，把试过的几个方向逐一摊开。

### 1\. 先查主库的 freelist（空闲页）

SQLite 删除大量数据后，整页腾出来的空间不会立刻还给操作系统，而是挂进一条叫 `freelist` 的空闲链里。文件头偏移 32 处记录了第一个主干页（trunk page）的页号，每个主干页里又存着下一主干页的页号和一批空闲数据页（leaf page）的页号。常规取证最先扫的就是这批页。

用下面这段脚本沿主干链把所有空闲数据页的有效区扫一遍：

```python
def scan_freelist(db_path):
    with open(db_path, "rb") as f:
        hdr = f.read(100)
        page_size = int.from_bytes(hdr[16:18], "big")
        if page_size == 1:
            page_size = 65536
        reserve = hdr[20]
        usable = page_size - reserve
        trunk = int.from_bytes(hdr[32:36], "big")

        trunk_cnt = leaf_cnt = nonzero_cnt = 0
        while trunk:
            trunk_cnt += 1
            f.seek((trunk - 1) * page_size)
            page = f.read(page_size)
            next_trunk = int.from_bytes(page[0:4], "big")
            n_leaves = int.from_bytes(page[4:8], "big")
            for i in range(n_leaves):
                leaf = int.from_bytes(page[8 + 4*i : 12 + 4*i], "big")
                leaf_cnt += 1
                f.seek((leaf - 1) * page_size)
                if any(f.read(usable)):
                    nonzero_cnt += 1
            trunk = next_trunk
        return trunk_cnt, leaf_cnt, nonzero_cnt
```

主库实测输出：

```
wechat_EnMicroMsg.db: (60, 14639, 0)
```

整条空闲链合计 14,699 页，去掉 60 个管理用的主干页，剩下 14,639 个空闲数据页的有效区全是 `00` ，什么也查不到。

### 2\. 再查活跃消息页里的 freeblock（空闲块）

整页空闲链没东西，下一步去查还在使用的消息页。B-tree 页里删掉某几条记录时，腾出来的碎片空间会挂到页内的 `freeblock` 链表上。页头偏移 1 处记录了第一个空闲块的偏移，每个空闲块前 4 字节存着下一块偏移和本块长度，后面才是原本的数据区。

遍历目标表的叶页，用下面这个函数跳过 4 字节块头统计剩余字节：

```python
def scan_freeblocks(page, pgno, reserve):
    h = 100 if pgno == 1 else 0
    if len(page) < h + 8 or page[h] != 0x0D:
        return 0, 0, 0
    usable = len(page) - reserve
    fb = int.from_bytes(page[h+1:h+3], "big")
    blocks = total_bytes = nonzero_bytes = 0
    while fb:
        next_fb = int.from_bytes(page[fb:fb+2], "big")
        size = int.from_bytes(page[fb+2:fb+4], "big")
        if size < 4 or fb + size > usable:
            raise ValueError("invalid freeblock")
        payload = page[fb+4 : fb+size]
        blocks += 1
        total_bytes += len(payload)
        nonzero_bytes += sum(1 for b in payload if b != 0)
        fb = next_fb
    return blocks, total_bytes, nonzero_bytes
```

遍历主库 `message` 叶页后的汇总输出：

```
message: leaves=452433, freeblocks=1938, fb_bytes=443074, fb_nonzero=0
```

一共 1,938 个 freeblock，跳过块头共 443,074 字节，结果还是全零。

### 3\. 再查全文索引库的空闲页和表差集

主库的两条空闲链表都空了，接着去查负责本地搜索的全文索引库。先跑一遍 `scan_freelist` ，967 个空闲数据页照样全零。

接着怀疑是不是删消息时只删了元数据表、漏删了全文内容表，于是拿 `FTS5MetaMessage` 和 `FTS5IndexMessage_content` 做双向差集：

```sql
SELECT count(*) AS meta_without_content
FROM FTS5MetaMessage AS m
WHERE NOT EXISTS (
    SELECT 1 FROM FTS5IndexMessage_content AS c WHERE c.id = m.docid
);

SELECT count(*) AS content_without_meta
FROM FTS5IndexMessage_content AS c
WHERE NOT EXISTS (
    SELECT 1 FROM FTS5MetaMessage AS m WHERE m.docid = c.id
);
```

全文库空闲链与两张表的核对输出：

```
wechat_FTS5IndexMicroMsg.db: (1, 967, 0)
meta_rows: 787100
content_rows: 787100
meta_without_content: 0
content_without_meta: 0
```

查到这里，按常规思路基本以为没戏了。

### 4\. 直接暴力扫原文件行不行？

很多人看到这里会问：解密副本都在手里，为什么不直接用 `strings` 或正则对整个数据库文件做暴力扫描？

暴力扫在前期可以用来快速摸底，看库里或缓存里还有没有目标微信号、特定关键词的影子，但靠它恢复已删聊天记录基本行不通：

1.  **对后面最核心的 FTS5 旧倒排索引无效**。倒排索引不是把原句连着存的，而是按词项字典序拆散存放；相邻词项做了前缀压缩，磁盘上很多词连完整明文都不是；微信还开了 `prefix='1 2 3 4 5'` ，块里混着大量前缀碎片。就算暴力扫撞出一个词，也看不出它属于哪条 `docid` 、在句子里排第几位、有没有删除标记，拼不回原话。
2.  **对主库、WAL 和 MMKV 缓存极易误报**。完整微信号、草稿、图片 OCR 文字确实可能是连续明文，暴力扫能撞出命中，但不按 B-tree 根页、SQLite 记录头（ `serial type` ）和 MMKV 有效区边界去校验，很容易把其他表的数据、已经覆盖失效的旧草稿、回滚事务里的 WAL 旧帧，甚至相邻字段的字节拼串当成正文。第七节里就有一个多读 1 字节撞出假 `docid` 的例子。

### 5\. 转向未分配间隙：终于在活跃页里看到残留

回头看前面的表叶页布局图，除了 `freelist` 和 `freeblock` ，页里还有第三块空闲区叫 **未分配间隙** （unallocated space），夹在 cell 指针数组末尾和 cell 内容区开头之间，不在上面任何一条链表里。

用下面这个函数提取普通表叶页的未分配间隙：

```python
def leaf_gap(page, pgno, reserve):
    h = 100 if pgno == 1 else 0
    if len(page) < h + 8 or page[h] != 0x0D:
        return b""
    n = int.from_bytes(page[h+3:h+5], "big")
    end = int.from_bytes(page[h+5:h+7], "big") or 65536
    start = h + 8 + 2 * n
    if not start <= end <= len(page) - reserve:
        raise ValueError("invalid cell boundaries")
    return page[start:end]
```

遍历时要从目标表的根页顺着 B-tree 往下走，不要全文件见着首字节 `0x0D` 就当成消息叶页。补查这一处后，脚本终于打出了非零命中：

```
message: nonzero_gaps=10870, target_hits=1, hit_positions=[(1379860, 61)]
FTS5MetaMessage: leaves=13435, target_hits=3
```

汇总主库、溢出页和全文库的检查结果如下：

| 检查范围 | 实际结果 |
| --- | --- |
| 主库 message 的 452,433 张表叶页 | 10,870 张的未分配间隙里还有非零字节 |
| 在这些间隙里搜索完整目标账号 | 命中 1 张页 |
| 沿活动记录追踪 623,442 张溢出页 | 33,867 个末页有尾部余量，只有 3 个尾部存在非零字节，合计 97 字节 |
| 全文库 FTS5MetaMessage 的活动叶页间隙 | 3 张页命中完整目标账号 |

主库命中的唯一那张页（第 1,379,860 页偏移 61）上，残留着完整账号 `wxid_****` ，按残存的记录头和字段布局往回推，能定位到一条 `msgId = 909***` 、 `type = 47` 的表情消息，表情本身的内容没在这里取回。虽然只有一条，但也说明空闲页全零并不等于库里没有残留。

### 6\. 微信到底开没开 secure_delete？

单凭事后快照，只能确认哪些区域被清零、哪些地方还有残片，没法反推删除发生时微信每个写连接具体用了什么参数。在 Mac 上打开副本查 `PRAGMA secure_delete` ，读到的只是当前 SQLite 环境的设置，不会记录手机上当时写库时的历史配置；页重用或其他清理过程也可能留下大片全零。

更重要的是，SQLite 里有两个名字只差一个符号的配置项，管的事情不在同一层：

-   核心层的 `secure_delete` （下划线）
-   FTS5 虚拟表的 `secure-delete` （连字符）

下面写个小脚本跑一遍，可以直接看到两者的区别。

## 三、30 行 Python 复现 FTS5 的删除逻辑

实验里全程开启普通 SQLite 的 `secure_delete` ，分两组对照：一组用 FTS5 默认配置，另一组打开 FTS5 自己的 `secure-delete` 。

表里只插一行，固定 `rowid = 7` ，内容是 `red blue red` 。让 `red` 出现两次，方便后面直接手算词位。注意插入和删除要拆成两次独立提交，我们要观察的是已经写入旧段的索引后来怎么被删，塞在同一个事务里中间状态会被直接合并。

```python
import sqlite3

def experiment(secure, text):
    db = sqlite3.connect(":memory:")
    db.execute("PRAGMA secure_delete = ON")
    db.execute("CREATE VIRTUAL TABLE notes USING fts5(body, detail=full)")
    if secure:
        db.execute("INSERT INTO notes(notes, rank) VALUES('secure-delete', 1)")
    db.commit()

    def inspect(stage):
        hits = db.execute(
            "SELECT count(*) FROM notes WHERE notes MATCH 'red'"
        ).fetchone()[0]
        blocks = [b for (b,) in db.execute(
            "SELECT block FROM notes_data WHERE id > 10 ORDER BY id"
        )]
        print(stage, "MATCH =", hits, "blocks =", len(blocks))
        for b in blocks:
            print(b.hex(" "))
        return blocks

    db.execute("INSERT INTO notes(rowid, body) VALUES(7, ?)", (text,))
    db.commit()
    before = inspect("insert")
    db.execute("DELETE FROM notes WHERE rowid = 7")
    db.commit()
    inspect("delete")
    db.execute("INSERT INTO notes(notes) VALUES('optimize')")
    db.commit()
    inspect("optimize")
    db.close()
    return before

print("SQLite", sqlite3.sqlite_version)
a = experiment(False, "red blue red")
b = experiment(False, "RED,   Blue red!")
print("same index blocks:", a == b)
if sqlite3.sqlite_version_info >= (3, 42, 0):
    experiment(True, "red blue red")
```

脚本跑在 `:memory:` 内存库里，真实样本库不要执行里面的删除和 `optimize` 。过滤条件 `id > 10` 只是在这个极小例子里排除了 FTS5 的特殊记录，面对大型索引不能当通用判断条件。

本机 Python 链接的 SQLite 版本是 3.53.4，第一轮输出如下：

```
insert MATCH = 1 blocks = 1
00 00 00 16 05 30 62 6c 75 65 07 02 03 01 03 72 65 64 07 04 02 04 04 09

delete MATCH = 0 blocks = 2
00 00 00 16 05 30 62 6c 75 65 07 02 03 01 03 72 65 64 07 04 02 04 04 09
00 00 00 13 05 30 62 6c 75 65 07 01 01 03 72 65 64 07 01 04 08

optimize MATCH = 0 blocks = 0
```

看 `delete` 之后输出的第一行十六进制，它和 `insert` 刚插完时的那一行完全一致，一个字节都没变，但此时用 `MATCH` 查询命中数已经是 0。

这是因为 FTS5 默认不会在删除时直接修改旧段，而是往后续新段里写一条删除标记。查询时，新段里的删除标记会盖住旧索引项，直到后续触发段合并（比如 `optimize` ），过期词项才会被清掉。在合并发生之前，站在 SQLite 核心层的角度看，旧段仍是影子表里的有效记录，没有被普通表删除，核心层的 `secure_delete` 自然不会去清它。

前面把空闲页翻了一遍却没找到这些数据，原因就在这里。

## 四、手拆 24 字节段叶块，把词序还原出来

这里拆的是 `notes_data.block` 里的 FTS5 段叶块，和前面 1,024 字节的 SQLite 数据库页不是同一层，两层各有页头，偏移不能混用。

把插入后生成的 24 字节块按字段拆开。例子里的数字都很小，每个 varint 恰好只占 1 字节：

```
偏移    字节                  含义
00      00 00 00 16           4 字节页头，页尾索引从 0x16 开始
04      05 30 62 6c 75 65     首个键，长度 5，ASCII 为 0blue
0a      07 02 03              blue 的文档号、长度标志、位置
0d      01 03 72 65 64        复用上个键的 1 字节，再追加 red
12      07 04 02 04           red 的文档号、长度标志、位置
16      04 09                 两个键从偏移 4 和 4+9=13 开始
```

### 1\. 为什么排在前面的是 blue？

倒排索引按词项字典序存放，原句里的先后顺序要读后面的位置列表。第一个键里的 `30` 是 ASCII 字符 `'0'` ，代表主词项索引；下一个键复用了前一个键的 1 字节前缀（ `'0'` ），拼上 `red` ，完整键是 `0red` 。

### 2\. 怎么从 03、02、04 还原词序？

在这个单列、保留完整位置的例子里，紧跟文档号后面的整数记作 `v` ：

```
位置列表占用字节数 = v >> 1
是否带删除标志     = v & 1

第一个词位 = 第一个位置整数 - 2
后续词位   = 上一个词位 + 当前整数 - 2
```

看 `blue` 的 `07 02 03` ：文档号 7，位置列表长度 1 字节，删除位 0，词位是 3 - 2 = 1。

看 `red` 的 `07 04 02 04` ：文档号 7，位置列表占 2 字节，第一个词位是 2 - 2 = 0，第二个词位是 0 + 4 - 2 = 2。

| 词位  | 0   | 1   | 2   |
| --- | --- | --- | --- |
| 词项  | red | blue | red |

再看 `delete` 之后新增的块：两个词项后面的文档信息都变成了 `07 01` （文档号 7，位置列表长度 0，删除位 1）。旧段保留着完整的词项和位置，新段只负责通知查询器忽略它。

### 3\. 打开 FTS5 的 secure-delete 会怎样？

第三轮实验打开 FTS5 自己的 `secure-delete` 再删除，输出如下：

```
delete MATCH = 0 blocks = 1
00 00 00 04
```

同样是零命中，数据块里只剩 4 字节空页头，旧词项已经不见了。这个配置项从 SQLite 3.42.0 开始提供。实验反映的是上游标准 SQLite 在极简数据上的表现，微信内置的 SQLite 版本、自定义分词器和合并历史可能不同，不能从一个实验反推微信的全部编译参数。

### 4\. 字面上能还原到什么程度？

脚本里把第二次的输入换成了 `RED, Blue red!`，带大写、逗号、连续空格和感叹号。运行结果是：

```
same index blocks: True
```

两句不同的原文经过默认分词器后，落盘的索引块完全一样。就算所有词位都找齐了，单靠倒排索引也还原不出原来的大小写、标点和空格。整理结果时，我把原始正文和索引重建文字分开标注，不混在一起。

## 五、回到微信真实库：从 34,280 个孤立 docid 筛到 4,308 条

真实样本的 `sqlite_master` 里，微信这张全文表的定义如下：

```sql
CREATE VIRTUAL TABLE FTS5IndexMessage USING fts5(
    content, tokenize='mmSimple', prefix='1 2 3 4 5'
);
```

和实验相比，这里多了自定义分词器 `mmSimple` 和五档前缀索引。普通桌面版 SQLite 没注册 `mmSimple` ，直接查虚拟表会报找不到分词器。前面第二节跑过 `FTS5MetaMessage` 和 `FTS5IndexMessage_content` 的双向差集，两边都是 0，但那只能说明当前表的 ID 集合一致；要看旧段里还剩什么，得直接解析影子表 `FTS5IndexMessage_data` 。

从段叶块里拆出词项、解开前缀压缩并过滤掉 `prefix='1 2 3 4 5'` 前缀索引的核心逻辑如下：

```python
def read_varint(buf, pos):
    val = 0
    for i in range(9):
        b = buf[pos + i]
        if i == 8:
            return (val << 8) | b, pos + 9
        val = (val << 7) | (b & 0x7F)
        if not (b & 0x80):
            return val, pos + i + 1

def iter_leaf_terms(block):
    pgidx_off = int.from_bytes(block[2:4], "big")
    pos, off, offsets = pgidx_off, 0, []
    while pos < len(block):
        delta, pos = read_varint(block, pos)
        off += delta
        offsets.append(off)

    prev = b""
    for i, start in enumerate(offsets):
        end = offsets[i + 1] if i + 1 < len(offsets) else pgidx_off
        if i == 0:
            n_prefix = 0
            n_suffix, p = read_varint(block, start)
        else:
            n_prefix, p = read_varint(block, start)
            n_suffix, p = read_varint(block, p)
        term = prev[:n_prefix] + block[p : p + n_suffix]
        prev = term
        doclist = block[p + n_suffix : end]
        if term.startswith(b"0"):  # 只要主词项，跳过 1~5 字节前缀索引
            yield term[1:].decode("utf-8", "replace"), doclist
```

把前面第四节的 24 字节块喂给 `iter_leaf_terms` ，输出就是干净的主词项和对应文档列表：

```
('blue', '07 02 03')
('red',  '07 04 02 04')
```

实战解析整个 `FTS5IndexMessage_data` 时，还要顺手补齐三件事：一是区分结构记录、叶块和其他辅助记录；二是处理跨块续页（页头前 2 字节标记了本页延续自上一页的残余 doclist，不能从每页开头重新读词）；三是对缺少当前元数据的 `docid` ，分别保存带词位的旧词项、带删除标记的词项及各自段号，同一词位撞出不同词项时保留冲突，缺位留空。如果换到多列索引或带历史更新版本的库，还要额外处理列号切换和版本隔离，段号本身也不能当时间戳用。

顺着这套逻辑把整份 `FTS5IndexMessage_data` 跑完，汇总输出如下：

```toml
orphan_docids   = 34280
max_positions   = 650 (docid=818628)
seg8_candidates = 4308 (empty_positions=27)
```

一共扫出 34,280 个已经没有当前元数据、却还留着旧词项和词位信息的文档号，其中最长的一条连续词位有 650 个。

### 先拿现存消息给解析器考试

怎么确认解析器没在瞎拼？最便宜的办法是拿没删的消息做对照：重建阶段只喂倒排词项和位置，拼完再和 `_content.c0` 里的原文逐字比对。

我挑了样本里 `docid >= 720000` 、 `subtype = 41` 且内容非空的现存记录，按 `docid % 37` 的余数切出两组互不重叠的样本（第二组是整理本文时补跑的）：

| 校验组 | 对照条数 | 重建串逐字一致 | 比例  |
| --- | --- | --- | --- |
| 余数为 0 | 2,003 | 1,586 | 79.2% |
| 余数为 1 | 2,003 | 1,568 | 78.3% |

这组比例测的只是：在手里这批仍有原文的记录上，解析器能否拼出逐字相同的字符串。对于已删除的消息，原本一共有多少条、有多少旧段早已被合并清掉，我们都不知道，不能拿这组数字当成微信删除消息恢复率。

### 从 34,280 个文档号收窄到 4,308 个

34,280 是整个账号扫出来的无元数据文档总量。收窄到目标会话时，有三类独立线索落在了同一组旧索引上：

-   目标会话留着一条草稿，和某条重建出来的句子一字不差，而且在所有缺失元数据的文档里，这句话只出现过一次。
-   目标相关的业务记录里留着 28 个精确的本地消息号，其中几条在旧索引里能和对应的业务词项、邻近时间对上。
-   手机缓存里带着目标账号的几个消息号，恰好落在相邻存活索引记录之间的缺号区间。

顺着这些线索查下去，这批记录的删除标记集中在当前快照的 8 号段里，一共 4,308 个文档号。旧词项集合和删除标记里的词项集合逐条相符，其中 27 条只剩下空白词位。下面是从解析结果里抽出的几条真实恢复样例（正文关键部分和日期年份已打码）：

```
docid   原段  删除段  词位检查  左邻参考时间      右邻参考时间      按词位重建文字（已打码）
824219  12    8       连续(4)   12-27 15:02:00    12-27 15:24:41    来打██
824220  12    8       连续(4)   12-27 15:02:00    12-27 15:24:41    我打██
824222  12    8       连续(4)   12-27 15:02:00    12-27 15:24:41    我不██
```

可以看到，每一条都能还原出旧词项所在的原段（12 号段）、写入删除标记的段（8 号段）、词位是否连续，以及左右相邻现存记录的参考时间窗口，但本身并不带 `talker` 字段。

做到这里我特意做了次反向校验：把相邻消息号的跨度限制在 100 以内，掺进其他会话的缓存消息号一起测。结果在重叠集合里，除了 15 个目标消息号，还出现了 2 个非目标会话的消息号。

所以“落在同一个删除段”只能当粗筛条件。就算在里面拼出了几段语意连贯的长文，也不能把同段里剩下的几千条全算到这一个人头上；换一份快照也不能直接照着第 8 段去找。

## 六、合并转发、图片库和 MMKV 里的线索

折腾完倒排索引回过头看，最没争议的几批证据，反而不用去拆 FTS5。

### 1\. 合并转发 XML 里留着原消息副本

主库现存的几条合并转发记录，外层会话不是目标私聊，跑 `WHERE talker = :peer` 扫不到它们。但展开 `recorditem` 里的内层 XML，里面的层级很规整：

```xml
<recordinfo>
  <datalist>
    <dataitem>
      <fromnewmsgid>原消息号</fromnewmsgid>
      <datasourceid>来源标识</datasourceid>
      <sourcetime>原消息时间</sourcetime>
      <datadesc>消息正文</datadesc>
    </dataitem>
  </datalist>
</recordinfo>
```

三份转发合计 115 项，按 `fromnewmsgid` 去重后剩 68 项，其中 66 条是文字，2 个是图片引用。结合 `datasourceid` 和本机用户名映射表，还能对上发送方向。这里要留两套时间：外层是转发时间，内层才是原消息时间；同一条消息被转发多次时只计一次。

### 2\. 图片表查出来是空的，旧页和 WAL 里还有记录

手机上的图片检索库 `image_query_table.db` ，拿目标账号直接查 `ClsLabelInfo` 表返回 0 行。但对库文件和对应的 WAL 做原始字节的记录结构扫描，能翻出带完整会话字段的旧记录（WAL 里的旧帧可能来自回滚或未提交的事务，不能直接当活跃数据看）。

逐条核对记录头、字段长度、消息号、时间、路径和识别状态，按消息号去重后共 208 项：202 项通过关联校验，其中 51 项带图片 OCR 文字（例如在 `db@7901368` 位置恢复出一条关联 `wxid_****` 、 `msg_id = 987***` 的记录，OCR 文本为 `██先进单位` ）；另 6 项有缺损或字段冲突，只留位置记录，不采信文字。

OCR 扫出来的字可能是聊天截图、票据、海报，甚至是图里第三个人说的话。即使图片发在目标会话里，也不能直接把图片上的字算给发送者，标注成图片识别结果即可。

### 3\. MMKV 有效区外的草稿，和容易看走眼的文件名

MMKV 采用顺序追加写入，文件头记录当前有效区长度；旧键被清空或重写后，历史记录可能还留在有效区之外。查目标草稿时，我把有效区边界、键长、值长和内部序列化结构拆开验，发现这条草稿就在有效区之外，后面紧跟着同键的空值覆盖记录。如果只做字符串搜索，很容易把早被清掉的历史草稿误读成当前草稿，甚至误读成已发送消息。

另一个容易看走眼的文件是 `message_batch_revoke` 。里面能列出 70 个目标批次键，但去另一个处理状态缓存里核对，带明确撤回语义的提示去重后只有 11 条；某次发图一次选了 4 张照片，同一秒里就在这个文件里留下了 4 个连续批次键。直接按文件名理解业务含义，很容易统计出一堆根本没撤回过的记录。

## 七、排查中差点误判的三个坑

**第一个坑：账号后面多读了一个字节，差点误认成发送者。**

在发送者索引里，我先后碰到三次“账号后面紧跟 3 个字节，拼起来正好是个候选 `docid` ”的情况，一开始以为能敲定谁说了哪句话。回头查 SQLite 记录头，发现对应整数字段的 serial type 是 `02` ，实际只占 2 个字节，我把相邻结构的 1 个字节拼进去了。三个命中全部排除。

**第二个坑：拿前后两条现存消息推算中间消息的精确时间。**

有一段拼出 650 个词位的长文，它左右紧挨着的两条现存 FTS 记录，本地消息号是相邻整数，中间没有空号；整组候选里还有 26 条出现了左右时间逆序。最后展示时，我保留两侧时间，只按左邻日期归组、同一天从早到晚排列，作为阅读辅助，不拿它证明双方每一句的先后顺序。

**第三个坑：把翻出来的页号当成翻出了旧正文。**

全文库的回滚日志前 512 字节全零，按“4,096 字节页 + 页号 + 校验字段”的布局扫描，能划出 127 个候选记录，对应 110 个不同页号；按当前副本的 `dbstat` 映射，其中 28 个位置和消息有关。但这些页的历史归属、校验和以及原事务都无法确认，一条也没计入可采信原文。

主库旁边的 `.li` 能按表名、页数、页号完整读到文件尾，适合辅助定位叶页；`.sm` 只看了头部和结构，没核对具体版本，两份文件同样没计入恢复正文。本次分析只到文件和数据库页这一层，没有提取裸分区，也没测手机上的 TRIM 状态，对已释放的闪存块不做判断。

## 八、总结

回到标题：微信聊天记录删了真的就找不到了吗？就这次实战来看，能找回来一部分，而且最关键的线索往往不在被清零的空闲页里，而在那些还在正常运转的模块（全文索引影子表、合并转发、图片检索库、MMKV 缓存）里。如果以后做客户端删除功能的回归测试，记得把插入和删除分两次提交，顺手把影子表和各类衍生缓存一起验一遍。

* * *

### 参考资料

-   [SQLite 文件格式](https://www.sqlite.org/fileformat2.html) ：B-tree 页、空闲链、记录序列类型和回滚日志的官方布局说明。
-   [SQLite PRAGMA secure_delete](https://www.sqlite.org/pragma.html#pragma_secure_delete) ：核心层清理行为及对虚拟表的限制。
-   [FTS5 的 secure-delete 设置](https://www.sqlite.org/fts5.html#the_secure_delete_configuration_option) ：删除标记、段合并逻辑与版本兼容性。
-   [FTS5 数据结构](https://www.sqlite.org/fts5.html#fts5_data_structures) ：文档列表、位置列表、段页和页尾索引的底层编码。
