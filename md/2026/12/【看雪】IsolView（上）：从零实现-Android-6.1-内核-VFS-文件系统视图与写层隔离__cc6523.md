---
title: 【看雪】IsolView（上）：从零实现 Android 6.1 内核 VFS 文件系统视图与写层隔离
source: https://bbs.kanxue.com/thread-293891.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-14T20:15:24+08:00
trace_id: 6a8b4ca7-a6c5-44ee-9668-b576e235e514
content_hash: 2231e005a0d644bfb8a3f5d559629eabbe1546a98cc20a3ffc708fcb8d03a4f5
status: synced
tags:
  - 看雪
  - Android逆向
  - 内核
series: 【看雪】IsolView
feed_source: 看雪·Android安全
ai_summary: IsolView 用自定义内核 VFS（fs/isolview）在独立 mount namespace 中接管 `/`、`/data`、`/proc`、`/storage`，实现“目录树即白名单”的文件系统视图与写层隔离，而非依赖系统调用 Hook 或现成 OverlayFS。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43675244-d011-818d-8467-f2002ee0936b
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> IsolView 用自定义内核 VFS（fs/isolview）在独立 mount namespace 中接管 `/`、`/data`、`/proc`、`/storage`，实现“目录树即白名单”的文件系统视图与写层隔离，而非依赖系统调用 Hook 或现成 OverlayFS。
> 
> - **切入时机：** 在 `__sys_setresuid()` 完成 `commit_creds()` 后调用 `isolation_handle_setid()`，通过父/祖父进程名（zygote64、`zygote_next`、`webview_zygote`、init）识别 Zygote 子进程，内核只做命名空间切换与策略连接，不执行任何 mount。
> - **属性区 VMA 重指：** Zygote 预映射的 `/dev/__properties__/*` 共享映射在换 ns 后会读到旧 inode，需遍历 VMA、换 `vm_file` 与 `vm_ops` 并 `zap_page_range_single()` 强制缺页重载。
> - **数据分层：** `iso_node` 仅存路径边（红黑树，rename 零级联），`iso_object` 存身份与状态，`inode->i_private` 指向后者；状态机为 ABSENT/BASE/DELTA/BASE_DELTA/GONE，T0 快照内容只读（返回 `-EROFS`）且名称不可变，新建对象分配 `ISO_INO_SYNTH_BASE`（1<<32）以上合成 ino。
> - **三源路由与出口一致性：** 内容走 EROFS（`erofs_iget`）、独立 F2FS 写层或 Live/Forward 委托；`st_dev`、`mnt_id`、statfs、uname、SELinux 标签均由采集值与统一谓词 `isolation_view_reader()` 门控回放，并用 Unicode 12.1 casefold 归位阻断零宽字符路径逃逸。
> - **性能：** Android 14 / Linux 6.1.172 真机 153 万次配对测试中，复用 fd 读 4 KiB 与 mmap 基本无损耗，写层目录枚举反超宿主（0.44×），open/create/mkdir 等元数据操作约 1.5–1.85×，混合负载 1.508×。

> **项目定位与开源地址**：IsolView 是一个面向 Android 6.1 GKI 内核的文件系统视图与写层隔离实验项目，现已全栈开源： [https://github.com/BaoMaoCat/isolview](https://github.com/BaoMaoCat/isolview) （内核、补丁与配套工具采用 GPL-2.0-only，配套 Android 管理端 `android-app/` 采用 AGPL-3.0-only，Releases 同时提供预览 APK；不装 APK 纯用 Shell 脚本也可完整复现）。项目聚焦于 Linux VFS、Mount Namespace 与 Android 存储语义的分层实验， **不构成硬件或虚拟化级别的强安全边界，也不针对任何第三方应用的风控或检测机制提供绕过支持**。

* * *

## 一、背景：为什么自己写一个内核 VFS，而不是做 Hook？

在 Android 上实现“给目标应用一个独立、干净且写层分离的文件系统视图”，最直觉的路线通常有两条：

1.  **系统调用 / LSM 黑名单拦截**：在 openat、statx、getdents64、readlinkat 等路径上按规则隐藏或重定向路径。
    -   **硬伤**：Linux 文件系统的观测出口极多——stat 的 `st_dev` / `st_ino` 、 `/proc/self/maps` 的设备号、statx 与 `/proc/self/fdinfo` 的 `mnt_id` 、 `/proc/self/mountinfo` 的挂载树、statfs 的容量与 `f_type` 、SELinux 扩展属性等。单点 Hook 很难维持多出口之间的一致性，且黑名单天然容易漏网。
2.  **现成的 OverlayFS 堆叠**：
    -   **硬伤**：Android 根文件系统与 `/data` 、 `/storage` 、 `/proc` 、 `/sys` 混合了只读分区、F2FS（带 casefold/fscrypt）、FUSE、procfs/sysfs 等多种语义，直接套 OverlayFS 既无法只暴露“白名单视图”，也很难优雅处理 `/proc/<pid>` 这种既要动态透传、又要拦截个别命名空间身份文件的混合场景。

因此，IsolView 选择了第三条路—— **“视图即根（View-as-Root）” + 自定义内核 VFS（ `fs/isolview` ）**：

-   在独立的 mount namespace 中，用自定义的 isolview 超级块直接接管 `/` 、 `/data` 、 `/proc` 、 `/storage` 等挂载点，最后 `mount --move` 成为该命名空间的根文件系统。
-   **目录树即白名单**：以离线采集的干净基准快照表（ `#ISOL_ENTRIES v2` ，下称 T0 快照）在内核态构建内存红黑树， **在树中的路径才存在，不在树中的路径天然返回 `ENOENT`**。
-   **三层叠加**：只读快照层（EROFS）+ 独立增量写层（Delta）+ 实时委托层（Live/Forward），再配合内核态的轻量身份回放钩子，让所有 VFS 出口共享同一份数据源。

* * *

## 二、整体架构总览

整个系统分为 **用户态装配控制面** 与 **内核态执行面** 两部分：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/67ff3e585d5cb5d1.webp)

下面逐一拆解其中的核心内核机制。

* * *

## 三、进程接入：Zygote 特化触发与属性区 VMA 重指

### 1\. 为什么在 \__sys_setresuid() 切入？

Android 应用进程都是由 Zygote fork 出来，随后在特化阶段执行 setgroups → setresgid → setresuid 降权到目标 App 的 UID。我们在 `kernel/sys.c` 的 `__sys_setresuid()` 完成 `commit_creds()` 之后挂入 `isolation_handle_setid(uid)` ：

-   **精准识别 Zygote 子进程** （ `kernel/isolation.c` ）：检查 `current->real_parent->comm` 是否为 `main` （zygote64）、 `zygote_next` 或 `webview_zygote` ，且祖父进程为 init（PID 1）或另一 Zygote，排除同名无关进程。
-   **不在内核态做 mount**：用户态高权限进程提前在独立 mount namespace 中完成全部挂载，并写入 `/proc/isolation/ns` 注册。内核触发路径只做策略连接（ `isolation_ns_get(uid)` ）与命名空间切换（ `isolation_switch_mntns()` ），直接调用 `switch_task_namespaces()` 并同步重设 `fs->root` 和 `fs->pwd` 。因为没有任何 mount 系统调用，完全不会触碰 SELinux kernel 域的能力限制。

### 2\. 一个极易忽略的细节：/dev/\__properties\_\_ 继承 VMA 重指

在 Android 中，Zygote 启动时会提前以 `MAP_SHARED` 映射 `/dev/__properties__/*` 共享内存属性区，子进程 fork 后直接继承这些 VMA。如果只切换 mount namespace，会出现一个隐蔽的分裂：

-   进程通过 `open("/dev/__properties__/...")` 看到的是新命名空间里的文件；
-   但通过 Bionic `property_get` 直接读继承的 VMA，读到的仍是旧命名空间的真实 inode！

因此在 `fs/namespace.c` 的 `isolation_switch_mntns()` 末尾，加入了 `isolation_remap_prop_vmas()` ：

```c
VMA_ITERATOR(vmi, mm, 0);
for_each_vma(vmi, vma) {
    struct file *of = vma->vm_file, *nf;
    /* 只读共享映射在 do_mmap 中可能清掉 VM_SHARED，需检查 VM_MAYSHARE */
    if (!of || !(vma->vm_flags & VM_MAYSHARE))
        continue;
    snprintf(full, sizeof(full), "/dev/__properties__/%.*s",
             (int)nlen, of->f_path.dentry->d_name.name);
    if (kern_path(full, LOOKUP_FOLLOW, &np))
        continue;
    if (np.dentry->d_inode == of->f_path.dentry->d_inode) {
        path_put(&np);
        continue;
    }
    nf = dentry_open(&np, O_RDONLY, current_cred());
    /* 关键：vm_ops 必须随新文件一起更换，否则 shmem_vm_ops 套在非 shmem 文件上会在缺页/shrink 时类型混淆 panic */
    vma_start_write(vma);
    vma->vm_ops = NULL;
    vma->vm_file = nf;
    if (call_mmap(nf, vma)) { /* 失败回滚 */ ... }
    fput(of);
    zap_page_range_single(vma, vma->vm_start, vma->vm_end - vma->vm_start, NULL);
}
```

先清页表（ `zap_page_range_single` ），再由后续访问触发缺页从新文件重新加载，彻底消灭“VMA 与路径视图分裂”问题。

* * *

## 四、自定义 VFS fs/isolview 核心设计

### 1\. 数据结构分离：路径边（iso_node）与身份体（iso_object）

早期的简单实现容易把路径名和元数据塞在同一个结构体里，但在处理硬链接、目录别名（如 `/data/user/0` 与 `/data/data` ）和 rename 时，会遭遇“删主名导致 `i_private` 悬垂”和“目录改名需要递归重写子树路径”两大噩梦。

IsolView 借鉴 Unix 目录项与 inode 分离的思想，在 `fs/isolview/isolview.h` 中拆成两层：

-   **`struct iso_node` （路径边）**：只包含 `rb_node` 、 `parent` 、 `name` 与指向身份体的 `obj` 。路径字符串按需向上回溯构造（ `iso_node_rel_dup` ），rename 只需摘挂红黑树节点，零级联开销。
-   **`struct iso_object` （身份体）**：保存采集元数据（ino、nid、mode、uid/gid、四时间戳、dev、label）、子节点红黑树 `children` 、生命周期状态 `state` 、 `delta_d` 绑定、 `fwd` 委托路径以及 `home` （规范边回指）。
-   **`inode->i_private` 绑定 `iso_object`** （而非 `iso_node` ），并且 `bind_lock` 自旋锁专门保护 `delta_d` / `state` / `fwd` 的并发状态迁移（指针切换在锁内完成， `dput` / `path_put` 等可睡眠操作一律在锁外执行）。

### 2\. 单值生命周期与 T0 只读边界

每个 `iso_object` 用单值枚举 `enum node_state` 描述本地状态：

| 状态  | 含义  |
| --- | --- |
| `NODE_ABSENT` | 尚未具备有效身份面（新建前占位） |
| `NODE_BASE` | 仅来自 T0 采集表，元数据与内容均冻结 |
| `NODE_DELTA` | 仅存在于增量层（视图内新建或重建的对象） |
| `NODE_BASE_DELTA` | 来自 T0 采集表且已在 delta 层物化（例如 T0 目录变更属性或承接新建子项） |
| `NODE_GONE` | 曾有 delta 实体但已被删除；保留 `delta_d` 绑定以继续服务已打开的僵尸 fd，且不回落到 base |

这里有一个与通用 OverlayFS 刻意区分的设计—— **T0 快照只读边界**：

-   **T0 内容只读（ `t0_content_ro` ）**：带有 EROFS 内容索引（ `nid != 0` ）的快照文件，在权限检查与物化阶段直接返回 `-EROFS` ，不提供对既有快照文件的覆写或全量 copy-up。
-   **T0 名称不可变（ `t0_name_immutable` ）**：状态为 `NODE_BASE` 或 `NODE_BASE_DELTA` 的既有条目，在 unlink/rmdir/rename/link 中返回 `-EROFS` 。
-   **增量层承接范围**：在 T0 目录（ `nid == 0` ）下新建的文件、目录、符号链接与硬链接落入独立的 delta 宿主目录（ `NODE_DELTA` ），并分配 `ISO_INO_SYNTH_BASE` （ `1ULL << 32` ）以上的合成 ino，与 32 位采集 ino 天然隔离。

### 3\. 三源内容路由

在 `fs/isolview/file.c` 中，文件打开与读写根据节点状态自动分流到三种后端：

1.  **Base 层（EROFS 只读委托）**：在 `fs/erofs/inode.c` 中导出 `erofs_iget()` ，IsolView 直接用采集表携带的 nid 拿到 EROFS inode 读取内容。值得一提的是， `isolview_read_iter` 按 EROFS 实际内容长度流式读取，而不是受限于伪装的 `i_size` ——这完美兼容了 procfs “stat 报 0 字节，但 read 流式吐出内容”的特殊语义。
2.  **Delta 层（独立 F2FS 写层）**：打开写层文件时持真 file 存进 `file->private_data` ，read_iter/write_iter/fsync/fallocate/ioctl 直接委托给真文件执行。同时，为了解决 Delta 侧 `O_TMPFILE` 首次硬链接后触发 F2FS fscrypt 报错 `Inconsistent encryption context (-EPERM)` ，我们在 `fs/f2fs/dir.c` 的 `f2fs_init_inode_metadata()` 中为 `i_nlink == 0` 的首次链接补齐了 ACL、SELinux 与 fscrypt 上下文持久化。
3.  **Live/Forward 委托层（正交状态轴 `fwd_state` ）**：  
    与 `node_state` 正交，每个 `iso_object` 还维护委托状态：
    -   `FWD_LIVE` ：完全活体透传（如 `/proc/<pid>` 进程树），读写直接转发用户态 `iov_iter` （同时兼容普通文件的 `.read_iter` 与 procfs 的 `.read` ）。
    -   `FWD_PERM` ：仅借助宿主对象完成权限判定，对外元数据与内容仍保持 T0 冻结值。
    -   `FWD_ALIAS` ：配合 UTF-8 casefold 机制使用（见下文）。
    -   `FWD_DEAD` ：负缓存，确认宿主不存在对应对象后避免重复穿透。

* * *

## 五、身份一致性与边界防护机制

为了让视图内进程在各个内核观测接口上看到逻辑自洽的世界，内核通过一个无锁、原子上下文安全的谓词 `isolation_view_reader()` （RCU 遍历已注册或已挂载的视图 mount namespace 集合）作为统一门控： **视图内读者看到回放值，宿主侧读者永远看到真值**。

### 1\. servelist 与 /proc 身份面按名拦截（Face）

`/proc/<pid>` 必须走 `FWD_LIVE` 才能看到实时进程状态，但 `/proc/self/mountinfo` 、mounts、mountstats 一旦透传，就会把隔离视图内部挂载结构暴露出来。

IsolView 通过 servelist 的 I 行（身份面按名拦截规则）在活体委托区内做 **按 basename 拦截**：命中 mountinfo/mounts/mountstats 时不透传真 procfs，而是伺服规范捕获节点；并且变体 inode 按 `(name, tgid, start_time)` 区分，防止 PID 复用时发生串号。

### 2\. 多出口身份对位

| 观测面 | 集成位置 | 实现机制 |
| --- | --- | --- |
| **st_dev 一致性** | `fs/isolview/inode.c` 、 `fs/proc/task_mmu.c` | 装载期解析 `mntinfo=` 构建 devmap，每个节点记录所属真实挂载的 dev；getattr 与 `/proc/pid/maps` 统一经 `isolview_inode_dev()` 返回该设备号。超级块 `s_dev` 涂装采集值并在 `kill_sb` 入口还原 `anon_dev` 防止释放错号。 |
| **Golden mnt_id** | `fs/stat.c` 、 `fs/proc/fd.c` | statx 与 `/proc/pid/fdinfo` 统一查询 `isolation_golden_mnt_id()` ，与回放 mountinfo 中的 `mnt_id` 严格 1:1 对位。 |
| **statfs 容量与配额** | `fs/isolview/super.c` 、 `fs/quota/quota.c` | `f_type` / `f_fsid` / `f_flags` 恒取采集表 M 行（挂载实例元数据行）；容量字段取宿主实时 statfs 并加回 `/proc/isolation/proj` 登记的外部容器 Project Quota 占用块数（自身写入容量可见，外容器写入隐形）。同时利用 `struct quotactl_ops` 的 KABI 预留槽增加 `resolve_quota_target` ，将 quotactl_fd 转发回真 sb 原生判定。 |
| **uname(2) 回放** | `kernel/sys.c` | `newuname()` 对视图读者调用 `isolation_uts_fill()` 回放 `/proc/isolation/uts` 中预设的 release/version。 |
| **SELinux 无缝融入** | `security/selinux/ss/services.c` 、 `hooks.c` 、 `fs/isolview/xattr.c` | 内核内置 `selinux_fsuse_builtin()` ，无需改写原厂 sepolicy 即可让 isolview 借用 ext4/f2fs 的 `SECURITY_FS_USE_XATTR` 行为；标签由 `ISO_LABEL_T0 / BIRTH / LIVE / SET` 权威序单源裁决，确保 Delta 底层文件自身的域标签不反向污染对外上下文；并在 `hooks.c` 放行新旧 SID 相同的 no-op setxattr。 |

### 3\. Casefold / Unicode 零宽字符防逃逸（FWD_ALIAS）

Android 的 `/data/media` （F2FS）与 `/storage/emulated/0` （FUSE）启用了 UTF-8 casefold，不仅忽略大小写，还会剥除 U+200B（零宽空格）等 `Default_Ignorable` 字符。

如果视图树只做普通 `strcmp` ，访问 `Android/\u{200B}data` 这类变体路径时，就可能绕过视图树规范节点，甚至穿透到宿主真实目录，或在 create/rename 时破坏 `EEXIST` 同名语义。

IsolView 在 `fs/isolview/tree.c` 中加载内核 `utf8_load(0x000C0100)` （Unicode 12.1.0），在启用 casefold 的目录下引入 `iso_name_collides()` 归一碰撞判定与 `FWD_ALIAS` 状态：

-   变体路径的权限检查仍可经由自身原始名委托给 live FUSE；
-   但文件内容打开、目录枚举、getattr 与子项查找全部通过 `iso_alias_canon()` 动态归位到视图树中的规范节点，彻底堵死变体路径逃逸与 rm→recreate 绕过。

* * *

## 六、控制面与“视图即根”装配流程

内核通过 `/proc/isolation/` 暴露 6 个控制与观测节点： `config` （16 KiB 共享页，支持 write/mmap）、 `ns` （支持注册/注销及 `!0` /`!<inum>` 强拆）、 `uts` 、 `proj` 、 `status` （ `#ISOL_STATUS v2` 统一读面）和 `events` （256 槽环形事件日志）。

在销毁视图时有一个关键的锁不变式： `/proc/isolation/ns` 注销视图调用 `view_unlink_locked()` 时， **绝不在持有 `isolation_views_lock` 期间调用 `put_nsproxy()`**——因为释放最后一个 nsproxy 引用可能级联触发命名空间卸载 → `isolview_put_super()` → `isolation_view_mnt_ref(-1)` 重入同一把互斥锁导致死锁。因此回收被拆成两段：锁内 `list_del_rcu` 摘链，锁外通过 workqueue 经 `synchronize_rcu()` 后再安全 `put_nsproxy` 并释放。

在用户态（配套 Android 管理台 IsolView），一次完整的确定性装配流程如下：

1.  **前置只读校验**：检查 `/proc/isolation/*` 、基础 EROFS 镜像与 MD5、节点表、目标包 UID 与私有目录，并校验安全边界（禁止将 `/data/local/tmp` 、 `/data/adb` 、 `/data/isolation` 及写层目录活体绑定进视图）。
2.  **强拆旧视图与准备写层**：写入 `!0` 清理残留视图，创建 Delta 目录骨架并执行 chcon。
3.  **建立独立命名空间**： `unshare -m` 启动 holder 进程，通过 nsenter 向 `/proc/isolation/ns` 注册 `self` ，写入 `<uid> <ns_inum>` 策略到 `/proc/isolation/config` 。
4.  **单块 nsenter 视图即根装配**：
    -   `mount --make-rprivate /` ，只读挂载 `base.erofs` ，分别挂载 `/` 、 `/data` 、 `/proc` 、 `/storage` 四个 isolview 实例到 `/mnt/.new` 下；
    -   最小暴露活体绑定：对 `/data/app` 、 `/data/user/0` 、 `/data/user_de/0` 、 `/storage/emulated/0/Android/{data,obb,media}` 仅精准挂载目标包自身目录，不引入无关应用目录；
    -   执行 `mount --move /mnt/.new /` 完成视图即根切换。
5.  **宿主态核验与失败回滚**：从 **宿主命名空间** 读取真实 `/proc/$HOLDER_PID/mountinfo` （避开视图内被拦截回放的 mountinfo），确认实例数与 `/` 已被 isolview 接管；任一步骤失败均由脚本退出钩子（EXIT trap）自动强拆半成品并清理 holder 进程。

* * *

## 七、实测性能基准（Android 14 GKI · Linux 6.1.172）

为了评估引入自定义 VFS 的真实开销，我们在真机上进行了多轮原生系统调用配对基准测试（包含 r 阶段 8 组与增加 CPU 预热的 s 阶段 10 组，共 1,534,000 次计时操作，交替执行宿主先/视图先，并附独立宿主复测 767,000 次）。下表为最新一轮（2026-12-14 run-101）s 阶段 10 组配对的核心表现（单位 µs）：

| 操作  | 宿主 p50 | 视图 p50 | 配对倍数 | 说明  |
| --- | --- | --- | --- | --- |
| `data_pread4K` （复用 fd 读 4 KiB） | 0.570 | 0.570 | **1.000×** | 页缓存直通，零损耗 |
| `data_random4K` （随机 pread 4 KiB） | 0.773 | 0.753 | **0.974×** | 与原生持平 |
| `data_pread1M` （pread 1 MiB） | 88.440 | 86.751 | **1.010×** | 接近原生 |
| `data_pwrite1M` （pwrite 1 MiB） | 97.555 | 104.310 | **1.072×** | 接近原生 |
| `data_mmap1M` （mmap 1 MiB 逐页触读） | 79.549 | 69.276 | **0.887×** | 与原生持平 |
| `data_dir64` （写层 64 项枚举） | 26.958 | 11.862 | **0.440×** | 内存红黑树直接遍历，反超宿主 |
| `data_open` （写层打开再关闭） | 2.157 | 3.988 | **1.849×** | 约 1.8 µs 委派开销 |
| `data_read4K` （写层开读关 4 KiB） | 2.727 | 4.659 | **1.674×** | 主要来自 open+close 委派 |
| `data_rename2` （重命名往返两次） | 14.283 | 21.037 | **1.453×** | 树边重挂 + delta 改名 |
| `data_create4K` （同名文件建写删 4 KiB） | 38.758 | 56.153 | **1.479×** | 经对象回收优化后（原 12.5×，详见下篇） |
| `data_mkdir` （同名目录创建与删除） | 20.996 | 36.235 | **1.725×** | 经对象回收优化后（原 8.9×，详见下篇） |
| `data_mix` （查/读/写/改名/删混合） | 55.522 | 82.703 | **1.508×** | 综合元数据操作约 1.51 倍 |

> **测试边界说明**：run-101 汇总数据采自开发内核测试（与仓库补丁的区别仅在于补丁排除了无关的 F2FS 实验改动），测试对象为 UID 0 原生系统调用，未覆盖普通 App 域、冷缓存或并发场景；完整 CSV 原始数据均已公开在仓库 `docs/benchmarks/` 目录下。

* * *

## 八、开源地址与下篇预告

-   **项目仓库（6.1.172 内核源码与补丁、工具链、实测基准数据及 Android 管理端源码）**： [https://github.com/BaoMaoCat/isolview](https://github.com/BaoMaoCat/isolview) （如果觉得有参考价值，欢迎顺手点个 Star 支持一下！）

写一个能编译通过的自定义 Linux VFS 只是第一步，真正把它在 Android 真机（SELinux Enforcing、F2FS fscrypt、Zygote/ART、FUSE casefold）上跑通并压测稳定，踩过的坑才是真正的“深水区”。

在 **下篇《IsolView（下）：自研 Android 内核 VFS 排错与性能优化实录》** 中，我会完整复盘开发过程中最硬核的五次实战战役：

1.  **dcache 哈希链圈狩猎记**：无 WARN、无 Oops、跨进程随机烧核冻结，如何在 KASAN/MTE 被固件封死的情况下，通过 sysrq-l 与 kprobe 写侧观测一击定位 `d_add` vs `d_instantiate` 的 VFS 契约误用；
2.  **“10 秒假挂死”破案**：宿主 `/proc/<pid>` 看不到进程、没有 tombstone，如何用 uprobe 在任务自身上下文抓 x30 和 `art::Runtime::Abort` 报错串，一路追到 `selinux_android_setcontext` 失败；
3.  **`S_DEAD` 陈尸 inode 与代际化快照重构**：rm -rf 后同名 mkdir 成功却建不了文件，从“清 flag 权宜之计”演进到与真机孤儿语义逐面同构；
4.  **性能优化实录**：从 `data_create4K` 同名反复建写删 **12.5× 退化**，经 `detached` + RCU 回收与热路径去堆分配重构，一举打到 **1.48×（耗时降 90.3%）**；
5.  **`LOOKUP_DOWN` 递归栈溢出 Panic** 与若干 Android/SELinux 生态隐蔽坑汇总。
