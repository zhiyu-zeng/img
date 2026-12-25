---
title: "No File, No Path, Still Running: Inside Linux Fileless Execution"
source: https://mrn1gativ3.github.io/posts/filelessexec/
source_host: mrn1gativ3.github.io
clip_date: 2026-12-25T10:30:26+08:00
trace_id: 7847757e-711a-4261-9ec8-f3b5ceccd048
content_hash: 943dd13b96ff1aa3e17f296bdc32f673827cb9617c70b6be98c98cf34d5a70d7
status: synced
tags:
  - Linux安全
  - 内核
series: null
feed_source: MrN1gativ3·Linux恶意软件/堆利用
ai_summary: Linux 无文件执行依靠 `memfd_create()` + `execveat(AT_EMPTY_PATH)` 把 ELF 直接从内存 inode 启动，磁盘全程不参与——内核在乎的是 inode 而非文件。
ai_summary_style: key-points
images_status:
  total: 16
  succeeded: 16
  failed_urls: []
notion_page_id: 44175244-d011-8106-bdbe-e15fd5c66766
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Linux 无文件执行依靠 `memfd_create()` + `execveat(AT_EMPTY_PATH)` 把 ELF 直接从内存 inode 启动，磁盘全程不参与——内核在乎的是 inode 而非文件。
> 
> - **机制本质：**"无文件"指加载前不落任何持久化 ELF 到块设备文件系统；内核拿到的"文件"由 tmpfs/shmem 匿名 inode 支撑，仅无 dentry/路径。
> - **三步系统调用：** `memfd_create(name, MFD_CLOEXEC)` 建容器 → `write()`/`sendfile()`（socket 场景内核态拷贝）/`mmap()+memcpy()` 填充 ELF → `execveat(fd, "", ..., AT_EMPTY_PATH)` 跳过路径解析直接按 fd 执行。
> - **内核路径：** `do_execveat_common()` → `do_open_execat()` 短路路径解析 → `search_binary_handler()` 命中 `load_elf_binary()`，映射 PT_LOAD 段；`MFD_CLOEXEC` 关闭 fd 不影响运行，因 VM 映射各自持有 inode 引用。
> - **取证特征（POC 实测）：** `ps` 无路径；`lsof`/`maps` 全段为 `/memfd:payload (deleted)`、设备 `0,1`、无 libc/ld.so；`status` 中 `RssFile≈0`、`RssShmem` 高、`Name: memfd:payload`。
> - **孤儿模式更隐蔽：** loader 建 memfd 后 fork 子进程并立刻退出，子进程被 `systemd --user` 收养（PPid 指向 subreaper），但内存特征与直接执行完全一致，检测只需认 memfd 模式。

## Where It All Started

Honestly, I’m not even sure how I ended up here.

It started with process injection on Linux something I was poking at in my spare time between work. One thing led to another, and at some point I searched online and stumbled across something called Linux fileless malware. I’d heard of fileless attacks on Windows, but Linux? That caught my attention. I thought I knew what it meant. Run something without dropping a file. Simple.

Except it wasn’t.

The more I read, the more questions I had. Where do the bytes actually live if there’s no file? What does the kernel think is happening? Which syscall actually triggers execution and why does it matter which one? I’d answer one question and three more would show up. That’s usually the sign that something is worth digging into properly.

The articles I found were good but incomplete most covered one angle, one technique, one tool. Nobody had written the thing I actually wanted to read: a complete walkthrough of how this works at the kernel level, from the first syscall to a fully running in-memory process, with explanations for what’s happening at each step and why.

So I wrote it myself.

This series is the result of a few months of going through kernel source code, running experiments, and building a mental model that finally felt solid. It’s not a malware analysis and it’s not a threat intel report. It’s just me trying to understand something properly and documenting what I found the mechanics, the internals, and why this technique is considerably more interesting than the one-line definition suggests.

## Wait, What Is “Fileless” Actually?

The term *fileless* is a little misleading. It doesn’t mean there’s no file involved at all it means no persistent ELF binary is ever written to a block-device-backed filesystem before it runs.

To understand why that matters, think about how a normal binary executes: you compile it, it sits on disk as a file, the kernel opens that file, reads the ELF headers, maps the segments into memory, and runs it. The file on disk is the starting point for everything.

Fileless execution cuts that starting point out entirely. The payload never touches the HDD or SSD instead it lives in RAM from the moment it exists. The kernel is handed a reference to that chunk of memory as if it were a regular file, and it launches the process straight from there.

From the kernel’s perspective the execution looks completely normal it’s reading an ELF, setting up memory regions, mapping segments. The only difference is that the “file” it’s reading from is backed by RAM, not a block device. And that one difference is exactly why legacy disk-scanning tools never see it there’s nothing on disk to scan.

![Diagram contrasting a normal file-backed binary with fileless execution, where the payload is created and executed from RAM without ever being written to disk](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6450c58dfc71c177.png)

## The Three System Calls Behind Fileless Execution

The whole trick comes down to three syscalls. First, `memfd_create()` creates an anonymous file that lives purely in RAM no path, no disk backing, just a file descriptor pointing at a chunk of memory.

The `MFD_CLOEXEC` flag is worth understanding here: it closes the file descriptor the moment `execveat()` fires, but that doesn’t kill the payload. The fd and the inode are two completely different things when `execveat()` fires, `load_elf_binary()` maps the PT_LOAD segments from that inode into the new process’s virtual address space, and those VM mappings hold their own reference to the inode. So the process keeps running fine with the fd gone. The inode only gets freed once the process exits and those mappings get torn down no disk trace ever, no memory trace after exit.

Second, you fill the fd `write()` if the payload is already in a buffer, `sendfile()` if it’s coming over a socket, or `mmap()` + `memcpy()` if it’s already mapped somewhere in memory. Doesn’t matter which one you pick, the bytes land in RAM-backed page cache either way block device never comes into the picture.

Third, `execveat(fd, "", ..., AT_EMPTY_PATH)` fires it the empty pathname combined with `AT_EMPTY_PATH` tells the kernel to skip pathname resolution entirely and just operate on the fd directly. Three syscalls, three jobs: create the container, fill it, run it disk never enters the picture at any step.

```jsx
 // fileless execution  three syscalls, zero disk

// ── 1. memfd_create() ─────────────────────────────────────────────────
fd = memfd_create("payload", MFD_CLOEXEC)

// ── 2. fill the fd with the ELF payload ──────────────────────────────
write(fd, elf_buf, size)            → payload already in a buffer
sendfile(fd, socket_fd, size)       → payload arriving on a socket
mmap(fd) + memcpy(elf_buf) + munmap → payload already mapped

// ── 3. execveat() ─────────────────────────────────────────────────────
execveat(fd, "", argv, envp, AT_EMPTY_PATH)
```

![Flow of the three syscalls: memfd\_create allocates the anonymous file, write/sendfile/mmap fills it with the ELF bytes, then execveat with AT\_EMPTY\_PATH runs it](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f131fcffcf6fbcde.png)

## From Userspace to Kernel: Breaking Down Each System Call

#### memfd_create(name, flags):: creating the anonymous container

> `memfd_create()` is the foundation of the whole technique. When you call it, the kernel allocates an anonymous inode on an internal tmpfs/shmem filesystem. It’s a real file from the kernel’s perspective — it has an inode, it has page cache pages, it participates in the VFS but it has no path. There’s no directory entry pointing at it anywhere in the filesystem tree. The only handle to it is the file descriptor the syscall hands back.
> 
> The `name` argument is purely cosmetic. It shows up as `memfd:<name>` under `/proc/<pid>/fd/` and in `/proc/<pid>/maps` which is actually worth knowing from a detection standpoint but it has no effect on how the file behaves and it doesn’t create any filesystem presence. You can pass an empty string and nothing breaks.
> 
> The `flags` argument is where the meaningful decisions are. `MFD_CLOEXEC` is the one you almost always want it marks the fd close-on-exec, so it gets automatically closed when `execveat()` fires and the new process image takes over, meaning the raw memfd handle never leaks into the child.
> 
> `MFD_ALLOW_SEALING` enables the file sealing API, which lets you lock down the file’s properties for example calling `fcntl(fd, F_ADD_SEALS, F_SEAL_WRITE)` after writing the payload prevents any further modifications to the file contents. From a tradecraft perspective that’s interesting because a sealed, read-only memfd is harder to tamper with mid-execution and it can also make the payload look more “legitimate” since sealed memfds share characteristics with files loaded by the dynamic linker.
> 
> The resulting fd behaves exactly like a regular file descriptor in every way that matters you can `fstat()` it, `ftruncate()` it, `read()` / `write()` it, and most importantly `mmap()` it and pass it to `execveat()`. The only thing you can’t do is find it by walking the filesystem.

* * *

#### write() / sendfile() / mmap()+memcpy():: filling the container

> Once you’ve got the memfd fd, you need to get the ELF payload bytes into it. There are three realistic ways to do this and the right choice depends on where the payload is coming from.
> 
> `write(fd, buf, size)` is the straightforward option. If you’ve already got the ELF bytes in a userspace buffer decoded from a base64 blob, decrypted from an XOR’d array embedded in the binary, downloaded and sitting in a heap allocation you just write them in. Internally the kernel copies the bytes from your userspace buffer into the page cache pages backing the memfd inode. Simple, and there’s nothing wrong with it for most use cases.
> 
> `sendfile(memfd, src_fd, offset, size)` is the cleaner option when the payload is arriving over a network socket or being read from another file descriptor. `sendfile()` is a kernel-to-kernel copy it moves data directly between two file descriptors without pulling the bytes through userspace at all. No intermediate buffer, no extra copy. If you’re writing a dropper that downloads the payload over a TCP connection and drops it straight into a memfd, `sendfile()` is the right call because it keeps the entire data path in the kernel.
> 
> `mmap()+memcpy()` is the option when the payload is already mapped somewhere in memory say you’ve received it as a shared memory segment or you’re reflectively loading it from inside a running process. You `mmap()` the memfd with `PROT_READ|PROT_WRITE` and `MAP_SHARED`, `memcpy()` the payload into the mapped region, then `munmap()` the mapping. The bytes end up in the same page cache pages either way.
> 
> Regardless of which method you pick, the result is identical from the kernel’s perspective: the memfd’s inode now has page cache pages populated with a valid ELF image, those pages are backed by tmpfs/shmem, and there’s no block device involved anywhere in the chain. The page cache pages will never get written back to disk because there’s no backing store to write them back to they’re anonymous, they live and die in RAM.

* * *

#### execveat(fd, “”, argv, envp, AT_EMPTY_PATH):: firing it

> `execveat()` is the syscall that actually runs the in-RAM ELF. To understand it properly you need to understand the two arguments that make this whole technique work: the empty string pathname and the `AT_EMPTY_PATH` flag.
> 
> Normally `execveat(dirfd, pathname, ...)` resolves `pathname` relative to `dirfd` it’s essentially a directory-relative `execve()`. But when you pass an empty string `""` as the pathname and set `AT_EMPTY_PATH` in the flags, the semantics change entirely: the kernel operates directly on `fd` itself rather than resolving any path. That’s the crucial detail. No pathname lookup, no dentry walk, no VFS traversal to a block device the kernel just takes the file descriptor and runs it.
> 
> Internally `execveat()` hits `SYSCALL_DEFINE5(execveat, ...)` in `fs/exec.c` and immediately calls `do_execveat_common()`, which is the shared core behind the entire `execve()` / `execveat()` family. The first thing `do_execveat_common()` does is call `do_open_execat()` to get a `struct file *` for the target. With a normal `execve()` this is where the pathname gets resolved down to an inode but because `AT_EMPTY_PATH` is set and `fd` is a valid file descriptor, `do_open_execat()` short-circuits the pathname resolution entirely and just returns the file object already backing `fd`, which is your memfd’s anonymous tmpfs inode. No block device anywhere in that path.
> 
> `do_execveat_common()` then allocates and fills a `struct linux_binprm` this is the bookkeeping struct that carries everything the exec machinery needs: the file pointer, the new credentials, the argument and environment strings copied from userspace, and flags. It reads the first few bytes of the file (the magic bytes) into the binprm’s buffer so binary format handlers can identify the file type.
> 
> From there it calls `search_binary_handler()`, which walks the registered binfmt handlers asking each one “can you handle this?” For a standard ELF payload, `binfmt_elf` ’s `load_elf_binary()` claims it.
> 
> That’s where the real execution setup happens: `load_elf_binary()` parses the ELF header and program headers, calls `flush_old_exec()` to tear down the calling process’s old address space (the point of no return), sets up the new `mm_struct`, maps each PT_LOAD segment from the memfd into the new address space, handles the dynamic linker (`ld.so`) if the binary is dynamically linked, sets up the stack with argv/envp, and finally calls `start_thread()` to set the instruction pointer to the ELF entry point and hand control to the new process image.
> 
> The entire path from `execveat()` down to the entry point never touches a block device. The PT_LOAD segments are mapped directly from the memfd’s page cache pages into the process address space same mechanism as mapping any file, just without the block-device-backed inode at the other end. From this point on the process runs normally. The only forensic tell is in `/proc/<pid>/exe`, which resolves to `memfd:<name> (deleted)` rather than a real filesystem path and that’s exactly what detection tooling keys on.

![Kernel call path from execveat through do\_execveat\_common to load\_elf\_binary, mapping the PT\_LOAD segments directly from the memfd’s page cache](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ffdb724e5929731.png)

## Observing Fileless Execution With POC

### 1\. The Baseline:: What a Normal Process Looks Like

Before you can spot something suspicious you need to know what normal looks like. So let’s start there.

Run `/bin/sleep 500` in one terminal and look at it from another. In `ps aux` you see the full path `/bin/sleep 500`. The command, the binary, the arguments all visible. That’s what a normal process looks like from the outside. The kernel knows exactly where on disk this binary lives and it’s not hiding anything.

![ps aux output for the baseline /bin/sleep 500 process, showing its full filesystem path](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/405b04c3664917a5.png)

Now open `lsof -p <pid>`. The `txt` entry that’s the executable mapped as text points straight to `/usr/bin/sleep` on a real block device. Below it you’ll see the shared libraries it pulled in: `libc.so.6`, `ld-linux-x86-64.so.2`. Every file this process depends on has a real path, a real inode, a real device number.

![lsof output for the sleep process with the txt entry pointing at /usr/bin/sleep on a real block device plus libc and the dynamic loader](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d888aae48f419f3e.png)

Open `/proc/<pid>/maps` and you see the same story. Every memory region is backed by a real file on the filesystem. The kernel mapped those segments directly from disk into memory and there’s a clear trail showing exactly which file backed each region.

![/proc/pid/maps for the sleep process with every memory region backed by a real file on disk](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c0023a5c46b83cce.png)

Finally `/proc/<pid>/status` two fields matter here. `RssFile` is high because most of the process’s resident memory is file-backed. `RssShmem` is zero because nothing came from shared memory. This is what a healthy, traceable process looks like.

Keep these numbers in your head. Everything about to follow is the exact opposite.

![/proc/pid/status for the baseline sleep process showing a high RssFile and RssShmem of zero](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/61b39d6010c94438.png)

### 2\. Demo 1:: Direct Execution

This is the basic case. The loader runs, creates an anonymous file in RAM, writes the payload into it, and calls `execveat()`. The calling process transforms into the payload same PID, completely new image. The loader is gone. The payload is running.

#### What you see in ps

In `ps aux` the process shows up as just `payload` with no path. That’s already wrong every legitimate binary on your system has a path. The absence of a path is the first thing that should catch your eye. If you’re scanning `ps` output and something shows up without a full path it’s worth stopping and looking harder.

![ps aux showing the fileless payload listed as bare payload with no filesystem path](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bdc965d42068dee0.png)

#### What lsof tells you

Run `lsof -p <pid>` against the payload process and the `txt` entry the executable reads `/memfd:payload (deleted)`. Two things stand out immediately. The `(deleted)` suffix means no directory entry ever existed for this file. It was never on the filesystem. And the device is `0,1` that’s the kernel’s anonymous tmpfs, not any real storage device. Compare this directly against the `sleep` process where the same field shows `/usr/bin/sleep` on a real block device.

![lsof output with the txt entry reading /memfd:payload (deleted) on device 0,1 and no shared libraries listed](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3364d58aeefd479f.png)

Notice also what’s completely missing from the lsof output: no `libc.so.6`, no `ld-linux-x86-64.so.2`, none of the shared libraries that show up for every normal process. That’s because our payload is compiled with no libc at all nothing was ever loaded from disk. The dynamic linker never ran. Not a single library was read from storage.

#### What maps tells you

`/proc/<pid>/maps` is the most definitive view. For a normal process every segment has a real filesystem path. For the fileless payload every single segment the text segment, the read-only data, the read-write data, all of it reads `memfd:payload (deleted)` backed by device `00:01`. There is no real path anywhere in that file. The entire process exists only in RAM. No disk scanner will ever find this binary because there is nothing on disk to find.

![/proc/pid/maps with every segment, text, data and bss, mapped from memfd:payload (deleted) on device 00:01](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/244001f5ab1aff6d.png)

#### What status tells you

Two numbers in `/proc/<pid>/status` flip completely compared to a normal process. `RssFile` is near zero almost none of the process’s resident memory is file-backed. `RssShmem` is high the bulk of the process lives in shared memory backed by the anonymous shmem filesystem. The `Name` field reads `memfd:payload` instead of a binary name. These three together high `RssShmem`, near-zero `RssFile`, `memfd:` prefix in `Name` are the programmatic signature you can hunt for across a live system.

![/proc/pid/status with Name memfd:payload, RssFile near zero and RssShmem high, the signature of an in-memory process](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ada065eff892f7f4.png)

### 3\. Demo 2:: The Orphan (The Harder Case)

Demo1 is the straightforward case. The loader runs, transforms into the payload, and you can find it. In the Demo2 scenario what happens. The loader creates the memfd, writes the payload, forks a child, then exits immediately. The child calls `execveat()` and becomes the payload. By the time you start investigating, the loader is already gone from the process table. You’re looking at a process that appears to have come from nowhere. This breaks the most common first step in incident response tracing the process tree backwards. With demo1 you can still see the loader before it transforms. With demo2 the trail is cold before you even started looking.

#### What ps shows you and what it doesn’t

In `ps aux` the orphaned payload looks exactly like demo1. No path, just `payload`, same memory size, same user. There is nothing in this output that tells you the loader is already gone. This is the point. From `ps` alone you cannot tell the difference between a fileless process whose loader is still running and one whose loader has already exited. You need to look deeper.

![ps aux showing the orphaned payload, visually identical to the direct-execution demo with no hint that its loader already exited](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d8f0199cd88121fe.png)

#### The lsof and maps have identical signature

Run `lsof -p <pid>` and you get the same output as demo1. The `txt` entry reads `/memfd:payload (deleted)` on device `0,1`. No shared libraries. No real paths. Run `cat /proc/<pid>/maps` and every segment shows `memfd:payload (deleted)` on `00:01`. There is no way to tell from lsof or maps that the loader behind this process has already exited.

This is an important point for your detection logic. The memory signature of a fileless process is identical regardless of whether it was launched via demo1 or demo2. The technique used to get it running doesn’t change what the running process looks like. You don’t need to know which demo created it you just need to look at what’s in front of you and recognise the memfd pattern.

> ***lsof -p 499271***

![lsof output for PID 499271 showing /memfd:payload (deleted) on device 0,1 with no shared libraries](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/00b52e23404873d9.png)

> ***/proc/499271/maps***

![/proc/499271/maps showing every segment backed by memfd:payload (deleted) on device 00:01](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49290ad81c282098.png)

#### Status where the Orphan story starts

Open `/proc/<pid>/status` and the familiar fields are all there. `Name: memfd:payload`, `RssFile: 4 kB`, `RssShmem: 664 kB`. Same as demo1. But look at `PPid: 15801`. In demo1 the parent was your shell `/usr/bin/zsh`. That makes sense, the loader ran from your terminal and the shell is still sitting there as the parent. The connection is visible.

Demo2 is different. The loader forked a child, handed it the memfd, and exited before the child finished. The child was left without a parent and the kernel handed it to the nearest subreaper which on modern Fedora is `systemd --user`. Run `ps 15801` and you’ll see exactly that. Your session manager quietly adopted the orphan. The loader is completely gone.

![/proc/pid/status for the orphan showing Name memfd:payload, RssFile 4 kB, RssShmem 664 kB and PPid 15801](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dc70bc481435026f.png)

> ***PPID: 15801***

![ps output for PID 15801 showing systemd –user as the subreaper that adopted the orphaned process](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d22d85218dce1154.png)

#### Why it is more sophisticated than Demo1

In demo1 the trail still exists. You can see the loader, trace the parent, ask “what process started this?” and get a meaningful answer. The fileless binary is running but the context around it is intact.

Demo2 goes one step further. The loader deliberately destroys its own evidence before you even start looking. It forks the child, hands off the memfd, and exits all in a fraction of a second. By the time the payload is running there is no loader in the process table, no parent that tells you anything meaningful, no history of how this payload arrived. The origin is gone before the investigation begins.

This is what makes the orphan pattern more sophisticated it separates the act of launching the payload from the evidence of launching it. In demo1 both exist at the same time. In demo2 one is already erased by the time the other is visible. The payload runs just the same either way, but the story of how it got there only exists in demo2 for a few milliseconds before the loader exits and takes it with it.

## What This Research Changed For Me

Honestly, I started this thinking it’d be a weekend thing read a few man pages, write some code, ship a post. Months later I’m knee-deep in kernel source trying to understand why a process with no path on disk can just… run.

The answer turned out to be simpler than I expected: the kernel doesn’t care about files, it cares about inodes. memfd_create gives you one with no dentry attached, execveat runs it by fd, and nothing ever touches the filesystem. Two syscalls. That’s the whole trick.

What actually surprised me was how visible it is once you know where to look. The /proc entries don’t lie RssShmem through the roof, RssFile near zero, memfd: sitting right there in Name. It’s not stealthy in the forensics sense, it just sidesteps every tool that’s looking at the wrong layer.

Part 2 will cover catching this live eBPF at the execveat boundary, before the inode’s gone. No ETA but the research is already done, just needs writing up. Code’s on [GitHub](https://github.com/MrN1gativ3/FilelessExecution-Demo) if you want to run it yourself
