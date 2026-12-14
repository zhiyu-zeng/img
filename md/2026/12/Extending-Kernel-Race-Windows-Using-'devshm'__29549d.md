---
title: Extending Kernel Race Windows Using '/dev/shm'
source: https://faith2dxy.xyz/2025-11-28/extending_race_window_fallocate/
source_host: faith2dxy.xyz
clip_date: 2026-12-14T11:07:47+08:00
trace_id: c225f777-c243-4f13-b5e5-9f8ca4d190bd
content_hash: 8a15d70ccf3afea226f2f481f1c43183f7c85348093ce7615dff5505070132ff
status: synced
tags:
  - Linux安全
  - 内核
series: null
feed_source: Faith·Android内核漏洞研究
ai_summary: 在往 /dev/shm 的映射触发缺页时，punch hole 进行中的 `shmem_fault()` 会调用 `shmem_falloc_wait()` 阻塞等待完成；因此可借它把内核竞态窗口拉长到远超常规缺页的量级。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43675244-d011-8116-9dab-c04eb34f09d1
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 在往 /dev/shm 的映射触发缺页时，punch hole 进行中的 `shmem_fault()` 会调用 `shmem_falloc_wait()` 阻塞等待完成；因此可借它把内核竞态窗口拉长到远超常规缺页的量级。
> 
> - **核心原语：** 先用 `open("/dev/shm/", O_TMPFILE|O_RDWR)` 打开 tmpfs 临时文件，再用 `fallocate()` 预分配物理页，并以 `MAP_SHARED` 映射；此后由 `shmem_fallocate()` 处理该文件的 fallocate 调用。
> - **阻塞条件：** `FALLOC_FL_PUNCH_HOLE | FALLOC_FL_KEEP_SIZE` 会先置 `inode->i_private`，再调用 `unmap_mapping_range()` 解映射、调用 `shmem_truncate_range()` 释放页，最后 `wake_up_all()` 唤醒等待者；期间若发生缺页，`shmem_fault()` 检测到 `i_private` 非空，就会休眠等待。
> - **前置要求：** 目标竞态窗口内必须存在对用户态地址的访问（如 `copy_from_user` 或 `copy_to_user`）；在线程 T1 进入窗口的同时，于 T2 发起 hole punch，就能让 T1 在窗口内睡眠，从而显著提高命中率。
> - **分配策略：** 用 `fallocate()` 预分配可让分配失败以 `errno` 返回，而非在缺页时触发无法从用户态处理的 OOM；Ubuntu 25.04（6.14.11）上单次最大 64MB，PoC 通过两次 fallocate 的对比，演示出访问停滞时间（ns）的差异。
> - **来源说明：** 该技巧并非首创，此前 Starlabs 关于 file-based DirtyCred 容器逃逸的文章已有覆盖。

Recently, I came across [this kernelCTF submission](https://github.com/google/security-research/pull/270/commits/70d3f78315e6fcb640d4e78873c1401bbb231b56#diff-61728fd9a1dd5bffb7a7143dc914920e30a9fcef794a3b308193a8d3ab750ba1) where the author mentions a novel technique for extending race windows in the Linux kernel:

![kCTF submission](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6eea0f3dabd0239d.png "kCTF submission")

kCTF submission

I learned afterwards that this isn't a novel technique, as it was covered in [this blog post by Starlabs](https://starlabs.sg/blog/2023/07-a-new-method-for-container-escape-using-file-based-dirtycred/). This blog post also explains a bit more than the kernelCTF submission about how the technique can be used.

However, neither of these two resources were enough for me. I wanted to ***really*** understand how this technique worked... So that's what I ended up doing!

This is going to be a short and simple blog post (mostly for myself) that covers what I learned.

## PoC and TL;DR

Here is a minimal PoC I wrote to showcase this technique on Ubuntu 25.04 (kernel `6.14.11`). Comment out the second `fallocate()` call to see the difference in access times.

```c
#define _GNU_SOURCE
#include <sys/mman.h>
#include <fcntl.h>
#include <stdio.h>
#include <linux/falloc.h>
#include <err.h>
#include <pthread.h>

#define SYSCHK(x) ({            \
    typeof(x) __res = (x);      \
    if (__res == (typeof(x))-1) \
      err(1, "SYSCHK(" #x ")"); \
    __res;                      \
})

#define FALLOC_LEN 64 * 1024 * 1024 // Max on Ubuntu 25.04

pthread_barrier_t barrier;
int ffd;
char *fmap;

void hole_punch() {
    SYSCHK(ffd = open("/dev/shm/", O_TMPFILE | O_RDWR, 0666));
    SYSCHK(fallocate(ffd, 0, 0, FALLOC_LEN));
    SYSCHK(fmap = mmap(NULL, 0x1000, PROT_READ | PROT_WRITE, MAP_SHARED, ffd, 0));

    pthread_barrier_wait(&barrier); // barrier 1
    SYSCHK(fallocate(ffd, FALLOC_FL_PUNCH_HOLE | FALLOC_FL_KEEP_SIZE, 0, FALLOC_LEN));
}

int main(void) {
    pthread_barrier_init(&barrier, NULL, 2);

    pthread_t hole_punch_thread;
    SYSCHK(pthread_create(&hole_punch_thread, NULL, (void*)hole_punch, NULL));

    struct timespec start, end;
    pthread_barrier_wait(&barrier); // barrier 1

    clock_gettime(CLOCK_MONOTONIC, &start);
    volatile char dummy = *(char *)fmap; // Simulated kernel access during hole punch
    clock_gettime(CLOCK_MONOTONIC, &end);

    long long stall_ns = (end.tv_sec - start.tv_sec) * 1000000000LL + (end.tv_nsec - start.tv_nsec);

    printf("Stall time: %lld ns\n", stall_ns);
}
```

The short explanation:

1.  Opening `/dev/shm` and passing the FD to `fallocate()` calls `shmem_fallocate()`.
2.  The `FALLOC_FL_PUNCH_HOLE` flag causes `shmem_fallocate()` to unmap the address range allocated by the first `fallocate()` call, as well as deallocate the actual physical pages back to the system. This takes a not-insignificant amount of time.
3.  If a page fault occurs concurrently during this unmap and deallocation process (for example, when `fmap` is accessed in `main()`), `shmem_fault()` is called.
4.  If `shmem_fault()` notices that `fallocate()` is in the middle of a hole punch, it calls `shmem_falloc_wait()`, which sleeps and waits for the hole punching to finish.

The key is in step 3 and 4. If a kernel thread accesses this mapping and triggers `shmem_fault()` while a hole punch is in progress, it will be forced to sleep. The amount of time it sleeps will be significantly longer than the time taken by any typical page fault, allowing race windows to be extended if the page fault occurs within one.

## Introducing /dev/shm

In Linux, `/dev/shm` is a RAM based filesystem that can be used for low latency temporary file storage. It is also commonly used for IPC through shared memory.

In the context of this blog post, you can treat it like any other file on the system. You can open `/dev/shm`, and map pages from it into your process for reading and writing. The key difference is that page faults and certain system calls are handled by handlers specific to `/dev/shm`.

## Allocating Pages Using fallocate()

Opening `/dev/shm` and mapping a page into memory might look like this:

```c
int ffd = open("/dev/shm/", O_TMPFILE | O_RDWR, 0666);
void *fmap = mmap(NULL, 0x1000, PROT_READ | PROT_WRITE, MAP_SHARED, ffd, 0);
```

At this point, a physical page has not been allocated yet. The allocation will only happen if you attempt to access `fmap`:

```c
// This triggers a page fault, which will allocate a physical page
// for this mapping.
*(int *)fmap = 0;
```

For `/dev/shm`, `shmem_fault()` will be called to handle this page fault, which calls `shmem_get_folio_gfp()`. The comment above `shmem_get_folio_gfp()` tells us all we need to know:

```c
/*
 * shmem_get_folio_gfp - find page in cache, or get from swap, or allocate
```

There are scenarios where the page fault can fail. For example, if the system is out of disk space, the page fault will trigger an OOM error when it fails to allocate a page.

I studied the code in `do_user_addr_fault()` that handles this error, and it seems like such an OOM error cannot be handled from userland at all.

To deal with such situations, the `fallocate()` system call can be used to immediately allocate physical pages for the opened file. If `fallocate()` cannot satisfy the request (for example, there is not enough disk space), it will return an error to the user and set `errno`, which allows the error to be handled much more gracefully from userland.

Note that for `/dev/shm` specifically, `shmem_fallocate()` is used to handle the `fallocate()` system call.

## Deallocating Pages Using FALLOC_FL_PUNCH_HOLE

The `fallocate()` system call can also be used to deallocate the physical pages that were allocated. This is done by passing in the `FALLOC_FL_PUNCH_HOLE` flag, which also requires the `FALLOC_FL_KEEP_SIZE` flag to be set.

Let's take a look at what deallocation does in `shmem_fallocate()`:

```c
static long shmem_fallocate(struct file *file, int mode, loff_t offset,
							 loff_t len)
{
	// [ ... ]

	if (mode & FALLOC_FL_PUNCH_HOLE) {
		// [ ... ]
		inode->i_private = &shmem_falloc; // [ 1 ]
		spin_unlock(&inode->i_lock);

		if ((u64)unmap_end > (u64)unmap_start)
			unmap_mapping_range(mapping, unmap_start, // [ 2 ]
					    1 + unmap_end - unmap_start, 0);
		shmem_truncate_range(inode, offset, offset + len - 1); // [ 3 ]
		/* No need to unmap again: hole-punching leaves COWed pages */

		spin_lock(&inode->i_lock);
		inode->i_private = NULL;
		wake_up_all(&shmem_falloc_waitq); // [ 4 ]
		WARN_ON_ONCE(!list_empty(&shmem_falloc_waitq.head));
		spin_unlock(&inode->i_lock);
		error = 0;
		goto out;
	}

    // [ ... ]
}
```

I've inserted annotations into the code:

-   `[ 1 ]` - `inode->i_private = &shmem_falloc` is set. This signifies to other threads that a hole punch is in progress.
-   `[ 2 ]` - `unmap_mapping_range()` is called to remove all associated page table entries within the memory range provided. This effectively unmaps the pages from all processes.
-   `[ 3 ]` - `shmem_truncate_range()` is called to deallocate and free the allocated physical pages back to the page allocator.
-   `[ 4 ]` - `wake_up_all()` wakes up any other threads that are waiting for the hole punch to finish.

Once the pages have been deallocated, any subsequent access to the mappings will be handled by a page fault the old-fashioned way.

## Blocking Other Threads

As mentioned above, there are scenarios where other threads have to wait for the hole punching to finish before they can continue with whatever it is they were doing. One such scenario happens in `shmem_fault()`!

```c
static vm_fault_t shmem_fault(struct vm_fault *vmf)
{
	// [ ... ]

	/*
	 * Trinity finds that probing a hole which tmpfs is punching can
	 * prevent the hole-punch from ever completing: noted in i_private.
	 */
	if (unlikely(inode->i_private)) { // [ 1 ]
		ret = shmem_falloc_wait(vmf, inode);
		if (ret)
			return ret;
	}

    // [ ... ]
}
```

Remember how `shmem_fallocate()` sets `inode->i_private` to signify that a hole punch is in progress? We can see that `shmem_fault()` handles this exact situation at `[ 1 ]` by calling `shmem_falloc_wait()`. This causes this thread to go to sleep until it is woken up later by `shmem_fallocate()` after the hole punch has finished.

## Extending Race Windows

So far, we've learned the following:

1.  `shmem_fault()` is called to handle page faults for pages mapped via `/dev/shm`.
2.  If physical pages are allocated via `fallocate()`, they can also be deallocated via `fallocate()` using `FALLOC_FL_PUNCH_HOLE`.
3.  If a page fault occurs while page deallocation (via `fallocate()`) is in progress, `shmem_fault()` will sleep.

We can make use of this primitive to extend certain race windows in the Linux kernel. The only pre-condition is that there must be an access to a userspace address inside the race window. This may happen, for example, if the kernel calls `copy_from_user()` or `copy_to_user()` to read from or write to a userspace address.

So, if you find a race condition vulnerability, and you notice that the race window meets this pre-condition, you can do the following to extend it:

1.  Open `/dev/shm` and `fallocate()` the largest amount of memory you're able to (on Ubuntu 25.04, this is 64 MB).
2.  On thread `T1`, trigger the kernel code path that enters the race window.
3.  On thread `T2`, call `fallocate()` with the `FALLOC_FL_PUNCH_HOLE` flag to deallocate the memory you allocated in step 1.

If step 3 triggers right before the call to `copy_to_user()` / `copy_from_user()` inside the race window, `T1` will go to sleep and wait for `T2` to finish. At this point, the race window is extended, and you will have a much higher chance of triggering the vulnerability (which you may or may not have to do from a separate thread).

## Conclusion

The PoC I showed in the [PoC and TL;DR](#poc-and-tldr) section can be adapted for any Linux kernel exploit. Simply replace the access to `fmap` in the `main()` function to whatever causes the kernel to enter the vulnerable race window.

If you have any questions, feel free to DM me on X!
