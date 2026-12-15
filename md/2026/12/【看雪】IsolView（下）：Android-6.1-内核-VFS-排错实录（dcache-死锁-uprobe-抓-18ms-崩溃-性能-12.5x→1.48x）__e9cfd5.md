---
title: 【看雪】IsolView（下）：Android 6.1 内核 VFS 排错实录（dcache 死锁 / uprobe 抓 18ms 崩溃 / 性能 12.5x→1.48x）
source: https://bbs.kanxue.com/thread-293900.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-15T12:34:57+08:00
trace_id: 9bb21686-fa42-4ea5-be8b-baeade574d16
content_hash: a50c3b8ab7cf9295a1111525e83f3680331cfa66a4c91d22603f5f20a96a22d1
status: synced
tags:
  - 看雪
  - Linux安全
  - 内核
series: 【看雪】IsolView
feed_source: 看雪·Android安全
ai_summary: 自研内核 VFS 文件系统 IsolView 在 Android 6.1 真机落地时，通过底层追踪工具集，逐一攻克 dcache 哈希环死锁、18ms 进程早夭、inode 代际复用与写层性能退化四大内核深水区问题。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43775244-d011-815b-a445-cfce65856365
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 自研内核 VFS 文件系统 IsolView 在 Android 6.1 真机落地时，通过底层追踪工具集，逐一攻克 dcache 哈希环死锁、18ms 进程早夭、inode 代际复用与写层性能退化四大内核深水区问题。
> 
> - **dcache死锁根因：** 对已在哈希链中的负 dentry 在 create/mkdir/symlink 完成点误用 `d_add`，造成 hlist 2-环，`__d_lookup` 在毒桶内死循环烧核并触发 RCU stall；改用 `d_instantiate` 后双插计数从 121 归 0。
> - **排错关键手段：** `/proc/PID/stack`、KASAN/MTE、SLUB 调试、kprobe 记账全部失效，最终靠 `sysrq-trigger l` 拉全核栈定位到 `__d_lookup`，再以 kprobe 监控 `__d_rehash/___d_drop/__d_move` 三个写链入口定案。
> - **18ms早夭真相：** 应用并非卡死 10 秒，而是切入视图后 18ms 因 selinux_android_setcontext 失败而 `abort()`；用 uprobe 埋进 libc `abort` 与 libart `Runtime::Abort` 抓 `ustring` 遗言，随后按序 rbind `/sys`、`/dev`、`/apex`、`/vendor` 等活体挂载修复启动链。
> - **inode代际化：** 旧 `NODE_GONE` 对象复活时复用带 `S_DEAD` 的缓存 inode，导致子项查找被 `IS_DEADDIR` 直接拒；通过分配新合成 ino、`iget5_locked` 匹配键升级为 `(obj, ino)` 二元组、`.` 与 evict 守卫，实现“复生=新生”。
> - **性能优化：** 同名反复建删 p50 达 12.5×，根因是私建文件永久留树与热路径频繁 `kmalloc` 拼路径；改为 detached + RCU 延迟释放、栈上 `iso_rel_into` 构造路径后降至 1.48×，mkdir 从 8.9× 降到 1.7×。

本文是 [**《IsolView（上）：从零实现 Android 6.1 内核 VFS 文件系统视图与写层隔离》**](https://bbs.kanxue.com/thread-293891.htm) 的姊妹篇。

> **为什么非要自己写内核 VFS，而不是做普通 Hook？** 传统的 syscall / LSM 黑名单拦截面对 stat、maps、mountinfo、statfs、SELinux xattr 等海量观测出口时天然顾头不顾尾；IsolView 选择直接以“目录树即白名单”构建自研内核文件系统（ `fs/isolview` ），配合只读快照、独立增量写层以及可配置的实时透传 / 按名拦截规则灵活控制视图内可见内容，从 VFS 根源保证视图干净与多出口语义一致。
> 
> 上篇讲了整体架构与设计原理，这一篇专门复盘真机（Android 6.1 ARM64，SELinux Enforcing）落地过程中最棘手的几次内核深水区硬仗——现场一片空白、常规调试工具全废时，如何退回最底层的内核机制一刀定案。本文仅聚焦于 Linux VFS 与 Android 存储语义实验研究。

* * *

## 战役一：dcache 哈希链圈狩猎记——常规侦测器全废后的正面一击

这是整个项目里最折磨人、也最有侦探味的一场硬仗，跨了 7 个内核构建、约 10 轮刷机才彻底结案。

### 1\. 绝境开局：无 WARN、无 Oops、延迟发病、随机受害

对隔离视图执行 rename 压测时，系统并不会当场崩溃。可过了几十秒甚至几分钟，各种毫不相干的进程（mv、stat、mkdir 甚至系统的 batterystats）开始随机卡死，紧接着 dmesg 刷屏 RT throttling 和 RCU expedited stall，整机 UI 假死（万幸 adb 往往还留着一口气）。

最让人窒息的是它的 **三层隐身**：

1.  **静默**：内核全程零 `WARN_ON` 、零 `BUG` 、零 Oops，没有任何现场遗书；
2.  **散射**：受害进程和肇事操作在外观上毫无因果，像有人往水里投了毒，谁路过谁倒下；
3.  **历史免疫**：早期的“建文件 → 查同名文件”测试跑了无数遍全绿，直到引入大规模异名遍历才突然引爆。

### 2\. 常规武器，逐一报废

一开始按常规思路一步步查，结果手里的调试武器几乎全灭：

-   **`/proc/PID/stack` 失效**：看 `/proc/PID/stat` 的 stime（5 秒暴涨 480 tick ≈ 96% 烧核），明明是内核态死循环，但直接读 `/proc/PID/stack` 吐出的全是 `event_class_br_fdb_add` 这类垃圾符号——用户态触发的栈展开器在紧循环上直接断裂。
-   **KASAN/MTE 焊死**：打开 `CONFIG_KASAN_HW_TAGS=y` 也没用，设备树 bootargs 带了 `arm64.nomte` ；强行忽略后开机直接挂死（ABL 报 `MTE S:0 NS:0` ，EL2/EL3 固件根本不放行），硬件内存检测路线彻底止损。
-   **SLUB 调试拒写**： `/sys/kernel/slab/dentry/*` 即使 root + Permissive 也返回 `EACCES` ，而且双 dput 落到复用对象上时，SLUB 两头都抓不到现行。
-   **kprobe 生死簿全盘否证**：退一步自己写 kprobe 盯死 `__d_alloc` 、 `dentry_kill` 、 `dget` 、 `dput` ，用 `trace_pipe` 流式落盘对账。结果跑完完整毒发窗口：同址双杀（kills > allocs）0 例，死后摸（UAF 引用操作）0 例，60 次覆盖 drop 对应 60 个独立受害者，引用计数账本干净得像教科书。

到这一步，所有基于“找内存越界 / 找双杀 / 找 UAF”的常规推断全部证伪。

### 3\. 换视角，一击毙命

先解决“病灶在哪”：绕开失灵的 `/proc/PID/stack` ，直接用 **`echo l > /proc/sysrq-trigger`** 从 IRQ 侧强行拉全核实弹栈。五次随机冻结，五次栈顶指向同一个函数：

-   `proc_fill_cache → d_hash_and_lookup → __d_lookup`
-   `readlinkat → lookup_fast → __d_lookup`
-   `openat → path_openat → __d_lookup`

单核死锁在 **`__d_lookup` 的 dcache 哈希桶遍历循环** 里，顺带卡死 `rcu_read_lock` 段触发 RCU stall；再配四臂二分（纯真盘 rename 净、视图无覆盖 rename 净、视图覆盖 rename + 异名遍历必冻），范围收紧到了极点。

接下来是整场战役最痛快的转折——既然“谁生谁死（引用计数面）”完全清白，那就 **不再猜侧影，直接盯死“谁写坏了哈希链指针”**。翻一遍 VFS 源码，整个内核里写 `d_hash` 链表的入口一共只有三个函数： `__d_rehash` 、 `___d_drop` 、 `__d_move` 。

我们在三处挂上极简 kprobe 写状态机，只查一件事： **同一 dentry 是否连续两次 `__d_rehash` 而中间没有 `___d_drop` （双插不摘）**。

首个压测窗口跑完，终端直接吐出铁证：

```
double_insert = 121   （60 轮 rename 压测 × 每轮 2 次创建，分毫不差）
调用栈：__d_rehash ← d_add ← isolview_create / isolview_mkdir
```

### 4\. 根因与收口：一个 VFS 动词的契约误用

真相简单得让人拍大腿——Linux VFS 对 `d_add` 和 `d_instantiate` 有铁一样的契约分工：

| 场景  | dentry 进入时的状态 | 正确动词 | 旧代码误用 |
| --- | --- | --- | --- |
| `->lookup` 未命中完成 | 新分配，未入哈希链 | `d_add` （实例化 + `__d_rehash` ） | `d_add` ✓ |
| `->create / mkdir / symlink` 完成 | **已在哈希链中** （lookup 先挂成了负 dentry） | **d_instantiate** （只绑 inode，不动链） | `d_add` ✗ |

`d_add` = `d_instantiate` + `__d_rehash` 。对一个已经在哈希桶链表里的负 dentry 再次执行 `hlist_add_head` ，直接造出一个 **hlist 2-环**：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a1405f329c1eea15.webp) >

一把钥匙解开了全部诡异现象：

-   **为什么“建 → 查同名”历史免疫？** 命中查找在环上第一次比对到 B 就直接返回了，根本不绕圈；
-   **为什么异名查找会随机烧死任意进程？** 只要任意进程查一个不匹配的名字且哈希落进毒桶， `__d_lookup` 就在 B ↔ A 上死循环到天荒地老。

**修复**：把 `fs/isolview/namei.c` 中 create / mkdir / symlink 完成点的三行 `d_add(dentry, inode)` 全部改回 `d_instantiate(dentry, inode)` 。复跑同一探针，双插计数（ `double_insert` ）瞬间从 121 归 0，60 轮覆盖压测与大规模异名遍历一次全绿。

> **附带的工具链避坑笔记（给写 kprobe 的同学）**：
> 
> -   kprobe 写 `+0(%x0)` 抓的是解引用后的值（dentry 头 8 字节 flags+seq），不是指针本身；要抓指针应写 `$arg1` ；
> -   ARM64 6.1 下 `dentry.d_lockref.count` 在 lockref union 的 +4 偏移（即 `dentry+92` ，而非 `+88` 的自旋锁位）；
> -   对 `__d_alloc` 这种热函数挂 kretprobe 必须显式加大 maxactive（如 `r256:`），默认约 18 会静默漏报出生，导致复用地址被误判成双杀。

* * *

## 战役二：“10 秒假挂死”破案——进程 18ms 蒸发，两条 uprobe 逼出遗言

### 1\. 绝境现场：无界面、无日志、无 tombstone、连进程都“隐形”

第一次把真实 Android 应用切入隔离视图时，点击图标毫无反应，10 秒后 AMS 冰冷地打印一句 `failed to attach` 。

想查现场，结果常规调试手段再次全军覆没：

-   没有 tombstone，没有 Java crash 日志；
-   在宿主侧跑 ps、pidof、看 `/proc/<pid>` ， **完全找不到这个子进程**；
-   自己用 NDK 编了 `process_vm_readv` 读内存、硬件断点、perf callchain、simpleperf，要么报错找不到进程，要么根本抓不到用户态栈。

一时间连我们自己都怀疑：是不是 `isolation_switch_mntns` 换根产生了什么诡异副作用，把进程从宿主 `/proc` 里变“隐形”了？

### 2\. 剥开假象，用 uprobe 在自身上下文听遗言

直接核源码（ `pid.c` 、 `proc/base.c` ）确认零可见性钩子，再给 `isolation_switch_mntns` 补 6 行诊断日志——实证换根干干净净，毫秒级返回 0。

紧接着 kprobe 捕到两条关键信号： `complete_signal(sig=6)` （SIGABRT）和 `exit_group(1)` ， `rt_tgsigqueueinfo` 的 lr/pc 落在 bionic `libc.so` 的 `abort()` 里。

真相瞬间反转： **进程根本不是卡死了 10 秒，而是在切入视图后的第 18ms 就自己 `abort()` 早夭了**；视图内缺少完整的 crash dump 运行环境，连 `debuggerd_dispatch_pseudothread` 都跟着走 `fatal() → __dl__exit(1)` 自尽，所以没留 tombstone，AMS 只是在原地空等 10 秒！所谓的“宿主 `/proc` 隐形”，不过是 18ms 闪逝的观测投影。

但难题依然摆在面前：进程只活 18ms，所有从外部 attach 或跨进程读内存的工具根本来不及动手。 **怎么知道是谁调了 `abort()` ，报错信息又是什么？**

换个思路：外部抓不到，那就 **把探针直接埋进共享库，在进程断气前的自身上下文里让它把遗言吐出来**——uprobe 触发在任务自身上下文，配合 `ustring` （底层走 `copy_from_user_nofault` ），不需要任何跨进程权限，也不受 18ms 寿命限制：

```bash
# 1. 在 libc.so 的 abort() 入口抓返回地址 x30（低 12 位页内偏移不受 ASLR 影响，结合 zygote64 maps 立刻算出调用方）
echo 'p:app_abort /apex/com.android.runtime/lib64/bionic/libc.so:0x7aef0 ret=%x30' > /sys/kernel/tracing/uprobe_events

# 2. 命中 libart.so 的 art::Runtime::Abort(const char*) 后，直接取第一个参数 msg 字符串
echo 'p:app_rt_abort /apex/com.android.art/lib64/libart.so:0x9bfee8 msg=+0(%x0):ustring caller=%x30' > /sys/kernel/tracing/uprobe_events
```

两条命令下去，点击图标，ftrace 原封不动吐出了完整的死亡遗言：

```
JNI FatalError called: (...) frameworks/base/core/jni/com_android_internal_os_Zygote.cpp:2193:
selinux_android_setcontext(...) failed
```

### 3\. 顺藤摸瓜，逐轮清场

有了精准坐标，剩下就是降维打击。顺着 libselinux 子调用继续挂 uprobe（getcon → context_parse → seapp_context_lookup → setprocattr）：

-   `getcon()` 正常拿到 `"u:r:zygote:s0"` ；
-   seapp 域映射正常算出 `"u:r:untrusted_app_34:s0:..."` ；
-   唯一失败点卡在 setprocattr 内部（openat 探针 0 命中，说明死在写入 `/proc/self/attr/current` 之前的 selinuxfs 校验段）。

一针见血： **视图内 `/sys` 没有活体挂载，导致 selinuxfs 动态节点不可用**。

给 `/sys` 补上 `rbind` 后，setcontext 立刻返回 0。随后每轮单变量补齐活体绑定，tombstone 复活后一路平推完启动链上剩余的真实依赖：

1.  `rbind /sys` → 修复 `selinux_android_setcontext` ；
2.  `rbind /dev` → 复活 logd 与 Java FATAL 日志；
3.  `rbind /apex` → 修复 JNI 库 dlopen 与 crash_dump64（tombstone 复活）；
4.  活绑 `/proc/sys/kernel/random/boot_id` → 修复 `BinderObserverConfig` 空串断言（采集表该节点 `nid=0` 无捕获内容，后来内核侧补齐了 `nid=0` 洞读直穿 live 兜底）；
5.  `rbind /vendor` → 修复 Gralloc5 加载 `mapper.pixel.so` 失败；
6.  `bind /data/fonts` → 修复 libhwui 校验 `NotoColorEmoji.ttf` 的 `FS_VERITY_FL` 位失败。

至此，目标应用在 SELinux Enforcing 模式下完整拉起，丝滑进入主界面。

* * *

## 战役三：S_DEAD 陈尸 inode 与“复生 = 新生”代际化重构

### 1\. 诡异现象：rm -rf 后同名 mkdir 返回 0，目录却是个“半死空壳”

写路径跑通后，回归测试踩出一个让人摸不着头脑的序列：

1.  在视图写层里 `mkdir foo` → `touch foo/a` → **成功**；
2.  `rm -rf foo` → 再新建同名 `mkdir foo` → **返回 0（成功）**；
3.  往新的 foo 里 `touch foo/b` → **恒返 `ENOENT`**；
4.  执行 `ls -la foo` ，竟然只输出 `total 0` ， **连 `.` 和 `..` 都没有**。

更诡异的是挂上 kprobe 追踪调用链： `isolview_mkdir` 复活逻辑跑得完完整整，没有报任何错；而紧随其后的 `touch foo/b` ， **压根没有进入 `isolview_create`**，在踏进我们自己的文件系统之前就被内核凭空拦杀。

### 2\. 三证定罪：撞上 VFS 的单向门 S_DEAD

不用瞎猜，直接掀 `fs/namei.c` 源码，两行代码直接定案：

-   `vfs_rmdir()` 在目录删除时会给旧 inode 打上 **`S_DEAD`** 标志（ `dentry->d_inode->i_flags |= S_DEAD` ）；
-   `__lookup_hash()` 在查找子项前先查 `IS_DEADDIR(dir)` ，只要 `S_DEAD` 在， **无条件直接返回 `-ENOENT`**，根本不会调用下层文件系统的 `->create` 。

新目录 foo 身上怎么会挂着旧目录的 `S_DEAD` ？  
原来 IsolView 早期为了支持“删除后继续服务已打开的僵尸 fd（fstat / ftruncate / xattr）”，让 `NODE_GONE` 留树不摘除；同名 mkdir 复活时复用了同一个 `iso_object` 。而 `isolview_iget` （ `iget5_locked` ）当时 **只按 `inode->i_private == obj` 匹配**，直接把缓存里那个贴着 `S_DEAD` 封条的陈尸 inode 捞出来还给了新目录！

### 3\. 拒绝权宜之计：三处改动实现“复生 = 新生”真机同构

最省事的修法是在复活时把 `S_DEAD` 清掉（第一版验证补丁确实能过 touch 测试）。但冷静一想，清 flag 只是在硬拗 VFS 契约——在真实文件系统上，删除再重建同名目录/文件，拿到的必须是一个 **全新的 inode** （新 ino、新 `i_mapping` 、无 `S_DEAD` ），而先前打开的僵尸 fd 依然锚定在旧 inode 上，继续读旧内容、看旧 ino。

把所有消费面（ `file->private_data` 、detached fstat 的 `d_fsdata` 面戳、目录快照列表）盘清之后，发现只需要动三处核心逻辑，就能把“半活僵尸”一刀升级成\*\*“复生 = 新生”的代际化快照模型\*\*：

1.  **`fs/isolview/delta.c` （ `__delta_bind` ）**：当 `NODE_GONE` 节点被复活时，分配全新的合成 ino，并把 `obj->inode` 置 NULL（把旧 inode 留给可能存在的僵尸 fd，不再去碰它的 `i_mapping` ）：

```c
if (revive && obj->state == NODE_GONE) {
    obj->ino = ISO_INO_SYNTH_BASE +
               atomic64_inc_return(&info->new_ino);
    obj->inode = NULL;
}
```

2.  **`fs/isolview/inode.c` （ `isolview_iget_test` ）**： `iget5_locked` 匹配键升级为 `(obj, ino)` 二元组，彻底拒绝复用陈代 inode：

```c
static int isolview_iget_test(struct inode *inode, void *data)
{
    const struct isolview_iget_key *key = data;

    return inode->i_private == key->obj && inode->i_ino == key->ino;
}
```

3.  **`.` 与 `evict_inode` 守卫**：`.` 的 ino 取 `file_inode(file)->i_ino` （出生快照值）； `isolview_evict_inode` 仅在 `obj->inode == inode` 时才清空指针，防止旧僵尸 fd 关闭时误摘新一代的活 inode。

改完复测：rm → 重建同名后，旧 fd 继续 `cat <&3` 读出旧内容、fstat 显示旧 ino，新路径拿到新 ino 且正常建文件，与真机孤儿语义 **逐面同构**。

* * *

## 战役四：性能优化实录——同名反复建写删从 12.5× 退化打到 1.48×

### 1\. 反常信号：同一个文件名越删越慢，换个名立刻满血

语义全部对齐后，我们在 12 月 13 日跑了一轮全量原生系统调用基准测试（18 组配对、1,534,000 次计时操作）。绝大部分读写都贴近原生（pread 4 KiB 1.000×、mmap 1 MiB 0.959×），唯独揪出一个极其扎眼的异常：

-   对 **同一个固定文件名** 反复建写删（ `data_create4K` ），视图 p50 从第 1 轮的 125.7 µs 一路飙升到第 18 轮的 986.5 µs（中位 576.396 µs，高达宿主的 **12.549×**）， `data_mkdir` 也飙到 213.095 µs（8.898×），而宿主纹丝不动。

立刻上三组对照专项（每批 300 次、连续 10 批）剥离变量：

-   **每次新文件名**：稳如泰山，始终 52.6–55.9 µs；
-   **32 个文件名轮换**：始终 60.2–64.6 µs；
-   **单一固定文件名**：从 64.5 µs 涨到 126.9 µs；同目录换个新名瞬间回落到 70.4 µs，切回原名立刻又弹回 129.2 µs。

数据直接指明了靶心：不是全局内存泄漏，而是精确发生在\*\*“固定同名反复删除/复用” **和** 写层热路径\*\*上的结构性退化。

### 2\. 精准动刀：真回收 + 热路径去堆分配

顺着上一节（战役三）的 `NODE_GONE` 留树设计往里看，两处病灶一目了然：

1.  **私建普通文件没必要永久留树占位**：增量层新建的普通文件（没有对应 Base 快照需要遮蔽），原先删除时依然留着 `NODE_GONE` 占红黑树槽位，等 `umount` 才统一收尸，反复同名建删导致同一路径上的对象与代际状态持续累积负担；
2.  **热路径频繁 `kmalloc` 拼路径**：写层打开、创建、重命名路径每次都在堆上动态分配相对路径字符串，拉高了所有短操作的固定开销。

于是我们在后续迭代（对应仓库 run-101 基准）中对 `fs/isolview/` 动了两刀：

-   **删除后对象真回收（ `detached` + RCU 延迟释放）**：
    -   在 `struct iso_object` 中补齐 `inode_count` 、 `detached` 、 `detached_children` 与 `rcu_head` ；
    -   对无 Base 条目可遮蔽的私建文件，unlink/覆盖路径直接从父目录红黑树摘除并标记 `detached` ；
    -   一旦 `inode_count == 0` 且 `detached_children == 0` （所有旧僵尸 fd 全部关闭），经 `iso_obj_put_inode()` 在锁外释放底层引用，再由 `call_rcu()` 安全回收内存（保证并发 RCU path walk 不断链）。
-   **增量层热路径栈上路径构造（ `iso_rel_into` ）**：
    -   用栈缓冲区直接拼装相对路径替代频繁堆分配，同步收紧 `delta_open` 、 `delta_rename` 的路径解析开销。

### 3\. 复测结果（2026-12-14 run-101 vs 12-13 基线，s 阶段 10 组配对）

| 操作（s 阶段） | 旧视图 p50 (µs) | 新视图 p50 (µs) | 耗时变化 | 旧配对倍数 | 新配对倍数 |
| --- | --- | --- | --- | --- | --- |
| `data_create4K` （同名文件建写删 4 KiB） | 576.396 | **56.153** | **\-90.3%** | 12.549× | **1.479×** |
| `data_mkdir` （同名目录创建与删除） | 213.095 | **36.235** | **\-83.0%** | 8.898× | **1.725×** |
| `data_rename2` （重命名往返两次） | 37.476 | **21.037** | **\-43.9%** | 2.375× | **1.453×** |
| `data_read4K` （写层开读关 4 KiB） | 7.548 | **4.659** | **\-38.3%** | 2.508× | **1.674×** |
| `data_open` （写层打开再关闭） | 6.369 | **3.988** | **\-37.4%** | 2.701× | **1.849×** |
| `data_mix` （混合元数据操作） | 92.895 | **82.703** | **\-11.0%** | 1.573× | **1.508×** |

> 注：run-101 汇总数据采自开发内核测试（不含长时逐轮专项日志，更长时间的轮次趋势仍待后续专项复验），完整汇总 CSV 与对照脚本均已随仓库发布。

* * *

## 战役五：短平快高危坑汇总（VFS / SELinux / Android 生态）

最后挑 4 个踩起来非常痛、但看懂后一行就能避开的经典冷坑：

### 1\. LOOKUP_DOWN 类比错位引发的递归栈溢出 Panic

写 `fwd_bind_live()` 解析 `live_root` 下的真实路径时，顺手抄了 `isolation_switch_mntns()` 里的 `LOOKUP_DOWN` 标志。结果 `mount --move` 完成后，视图本身正好挂载在 `live_root` 根 dentry 之上——带 `LOOKUP_DOWN` 会从起点直接下钻进视图自身，造成 **自己绑定自己 → 无限递归委托 → `panic_bad_stack`**。  
**结论**：在 `fwd_bind_live()` 中调用 `vfs_path_lookup()` 必须传 `flags = 0` ，老老实实走旧根子树。

### 2\. App 进程 umask 0077 啃掉内核 vfs_mkdir 的目录权限

为了解决多 UID 共享写层祖先目录问题，内核在自动补全 Delta 祖先目录时（ `delta_mkdir_p` ）切到 `init_cred` 创建 01777 sticky 目录。结果实测建出来的目录权限总是 01700。  
**根因**： `vfs_mkdir` 内部的 `inode_init_owner` 会拿当前进程的 `current->fs->umask` （Android App 默认 0077）做掩码，把 01777 啃成了 01700。  
**修法**： `vfs_mkdir` 之后必须显式调一次 `notify_change(ATTR_MODE)` 强制写入精确模式。

### 3\. ksud sepolicy 的语法“假绿”陷阱

推进到 SELinux Enforcing 时，第一轮注入的十几条 `allow src tgt:class { perm1 perm2 }` 规则全部回显“注入 OK”，但 AVC denial 纹丝不动。  
排查发现：ksud sepolicy 活体注入与开机重放解析器 **只认空格分列语法** （ `allow src tgt class perm` ），带冒号和花括号的规则会被静默丢弃。全部改成逐权限单行空格语法后，Enforcing 立刻全绿。

### 4\. F2FS O_TMPFILE 首次硬链接触发 fscrypt 上下文不一致（-EPERM）

Delta 写层落在启用了 fscrypt 加密的 F2FS 分区上，当应用通过 `O_TMPFILE` 创建匿名临时文件再 `linkat` 挂进目录后，再次打开竟然直接报 `Inconsistent encryption context` （ `-EPERM` ）。  
**根因**： `f2fs_init_inode_metadata()` 面对 `i_nlink == 0` 的已创建 tmpfile 时， `FI_NEW_INODE` 标志早已清除，不会重新走元数据初始化，导致加密上下文与父目录不一致；而且 `fscrypt_set_context()` 底层用 `XATTR_CREATE` 写盘，遇到旧 xattr 直接拒写。  
**修法**：在 `fs/f2fs/dir.c` 中对 `i_nlink == 0` 的首次链接补齐 ACL、SELinux 初始化，并先清空陈旧的 `F2FS_XATTR_NAME_ENCRYPTION_CONTEXT` 再调用 `fscrypt_set_context()` 重写落盘。

* * *

## 结语

回头看整个 IsolView 的开发过程，从最初“以为写个只读目录树就行”，到后来把 dcache 链、inode 代际、fscrypt tmpfile、Unicode casefold 零宽字符、属性区 VMA、SELinux `fs_use` 、RCU 异步回收一路填平，最大的感触是： **Linux VFS 的每一个契约都有它存在的理由，任何试图“走捷径绕开 VFS 语义”的小聪明，最终都会在压测或真实 App 场景里连本带利还回来。**

项目已全栈开源（6.1.172 内核补丁与工具链按 GPL-2.0-only，Android 管理端按 AGPL-3.0-only）： [https://github.com/BaoMaoCat/isolview](https://github.com/BaoMaoCat/isolview) 。如果这两篇实录和源码对你有帮助，欢迎顺手给仓库点个 Star 支持一下，也欢迎各位内核与 Android 底层同好交流指正！
