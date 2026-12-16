---
title: "Realtime Linux Beyond PREEMPT_RT: A Gentle Introduction to Xenomai"
source: https://sigma-star.at/blog/2026/12/xenomai-intro/
source_host: sigma-star.at
clip_date: 2026-12-17T02:06:59+08:00
trace_id: b57817bf-4c69-4ff5-b54c-e83ed063c319
content_hash: 28b370c5c27c1468b9a9c731ee3d59ddce08e40e2fb64014aa91cf9f4d9f53ff
status: synced
tags: []
series: null
feed_source: sigma star·嵌入式/TrustZone
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43875244-d011-81e4-af00-fd4aebf80b0d
ioc: null
---

PREEMPT_RT has been part of the mainline kernel since Linux v6.12. So is realtime on Linux a solved problem now? For many projects, yes. But PREEMPT_RT is not the only way to turn Linux into a realtime operating system.

In this post we give a gentle introduction to Xenomai [1](#fn:1). It takes a different route and puts a second, small realtime kernel next to Linux. We explain how this dual-kernel approach works, how to get a first program running, and where it differs from PREEMPT_RT. Both Xenomai and PREEMPT_RT have pros and cons. Depending on your use case, one or the other gives better results. The important point is that you know about both.

## What Does Realtime Actually Mean?

A realtime operating system is *deterministic*. It meets its deadlines, every time, within a bound you can reason about. A typical metric is the wakeup latency. It’s the delay between an external event, such as a hardware interrupt, and the point in time where the affected thread gets a CPU and runs. In short: how long does a realtime application need to react to an event?

Realtime is *not* about being fast in terms of throughput. In a throughput benchmark, a realtime system is often slower on average than a regular one, but the worst-case reaction time is predictable.

Linux is a general-purpose operating system and mostly optimizes for throughput. It also implements the POSIX realtime extensions, such as `SCHED_FIFO`. But on a kernel in its default configuration, that’s just the API. Unless you enable PREEMPT_RT, the kernel doesn’t guarantee any timing, so you get “soft realtime” at best.

## Ways to Teach Linux Realtime

Linux was never meant for realtime workloads. When it became popular as an operating system for embedded systems, the need for realtime emerged. Over time, two approaches have prevailed.

The first is the so-called co-kernel or dual-kernel approach. A tiny kernel sits in front of the Linux kernel. It decides whether a hardware event belongs to the realtime workload or to the non-realtime one, which is Linux. This allows strict prioritization of realtime threads over everything else. Xenomai follows this approach.

The second approach turns Linux itself into a realtime system. It makes sure that the kernel doesn’t get in the way of realtime workloads by blocking or by disabling interrupts in critical code paths. This is the way PREEMPT_RT took.

## PREEMPT_RT in a Nutshell

PREEMPT_RT pushes Linux’s preemption to the maximum. The core idea: if the kernel can preempt running code at *any* point in time, a high-priority thread never has to wait long for the CPU.

To get there, interrupt handlers run as regular kernel threads, so the CPU scheduler can prioritize them just like any other thread. The kernel developers greatly reduced the number of sections that disable interrupts or preemption. The sections that remain became much shorter. That took a lot of work over the years, including the redesign of whole drivers and even subsystems. Spinlocks become RT mutexes, which have owners and support priority inheritance. On top of that come optimizations all over the kernel, from RCU to the scheduler.

It took about 25 years of work until the last pieces landed in mainline with v6.12. Today you enable `CONFIG_PREEMPT_RT` on a vanilla kernel, and that’s it.

PREEMPT_RT works fine, but a single misbehaving driver can ruin the realtime characteristics. For example, when a driver on your embedded system disables interrupts for too long, the scheduler can no longer run a realtime thread in time. Out-of-tree drivers from a vendor are the usual suspects. Mainline drivers usually behave correctly.

## Xenomai: The Alien Implanted into Linux

The “Xeno” in Xenomai comes from the Ancient Greek ξένος (xénos), which means “alien” or “foreigner”. The “mai” is there to make it sound pleasant and has its origin in the French language. Xenomai doesn’t try to make Linux a realtime kernel. It tames Linux instead. From an application’s point of view, it still feels like programming for Linux.

Xenomai places its own realtime kernel, called Cobalt, inside the Linux kernel and lets it run side by side with Linux.

Both kernels share the same hardware, so somebody has to decide who gets to handle an interrupt first. That’s the job of the interrupt pipeline. It’s what makes realtime happen on a Xenomai system.

### The Interrupt Pipeline

Interrupts are *the* event source of a computer. Even the timer tick is an interrupt, and without it the scheduler can’t switch threads. Linux has many critical regions that disable interrupts for a while. During such a region nothing else happens on that CPU, no matter how urgent it is. For a general-purpose OS that’s fine, but for realtime it’s a problem. This is exactly why PREEMPT_RT puts so much effort into keeping these regions short. Xenomai, on the other hand, lets Linux do whatever it wants. It makes sure that the interrupts that drive the realtime workload always reach the Cobalt core, so realtime threads get the CPU in time.

The interrupt pipeline achieves this by splitting interrupt processing into two stages. Every interrupt goes to the *out-of-band* stage first, where Xenomai lives. Only when Xenomai has nothing to do does the interrupt flow on to the *in-band* stage, which is Linux.

The trick is that in-band code can no longer really disable interrupts. When Linux calls a function such as `local_irq_disable()`, the pipeline only *virtually* disables interrupts for Linux. It logs incoming interrupts and replays them once Linux enables interrupts again. So Linux’s critical regions keep working, and it doesn’t lose events. Xenomai still receives every interrupt right away and can provide realtime.

The following diagram shows the way of an interrupt through the pipeline.

![Flowchart of an interrupt passing the out-of-band stage before it reaches the in-band stage](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/20ac57773f4ccfe9.svg)

Figure 1: The way of an interrupt through the interrupt pipeline.

This also takes care of the misbehaving driver from the PREEMPT_RT section. On Xenomai, a Linux driver that keeps interrupts disabled for too long can’t ruin the realtime performance. For the out-of-band stage, interrupts are still enabled, so Xenomai keeps reacting in time. Only Linux stalls until the driver enables interrupts again.

The interrupt pipeline is generic, and Xenomai is just one possible user sitting on top of it. The old implementation is the I-pipe patch, which speaks of the head stage (Xenomai) and the root stage (Linux). The current implementation is Dovetail [2](#fn:2), which uses the terms out-of-band and in-band. You need to know both vocabularies, because you’ll meet both in documentation and mailing list threads.

### Xenomai’s Vocabulary

A Xenomai system has two sides: a realtime side and a Linux side. There are several names for them. Which one you meet depends on the layer you look at and on the age of the document.

-   **Head stage** and **root stage**: the realtime and the Linux side in I-pipe, the old interrupt pipeline.
-   **Out-of-band** and **in-band**: the same two sides in Dovetail, the current interrupt pipeline.
-   **Primary domain** and **secondary domain**: Xenomai’s own names for the realtime and the Linux world.
-   **Hardened** and **relaxed**: the state of a thread. A hardened thread runs in the primary domain, a relaxed one in the secondary domain.

### Two Worlds: Primary and Secondary Domain

With Xenomai, a system has two worlds: a realtime one and a non-realtime one. Xenomai calls them the primary and the secondary domain. In Dovetail’s terms, that’s out-of-band and in-band.

The two worlds are very close to each other. Xenomai is not a hypervisor, and Cobalt and Linux share a lot of code. A Xenomai application is a regular Linux process, but under the control of Xenomai’s CPU scheduler. It’s common to have realtime and non-realtime threads in the same process, sharing one address space. This makes it easy to exchange data between both worlds. A realtime thread controls the critical workload, while the threads on the Linux side handle management and other jobs, such as driving the user interface.

![Cobalt core and Linux kernel side by side on top of the interrupt pipeline, with realtime and Linux threads in user space](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a1e047c2fed89e89.svg)

Figure 2: A typical Xenomai 3 system.

Threads can move between both worlds, and this is the most important thing to understand about Xenomai. As long as a realtime thread stays in the primary domain, all is good. But a realtime thread must only use Xenomai services. If it uses a Linux service, Xenomai migrates it to the secondary domain. There, Linux schedules it, and the realtime guarantee is gone.

In practice this means: no Linux system calls in your realtime code path. To make that possible, Xenomai brings its own set of services:

-   Its own system calls
-   Its own CPU scheduler
-   Its own device drivers, needed when a realtime workload involves interfaces such as SPI or CAN buses
-   IPC to talk to other threads, both realtime and regular Linux ones

So the goal of every Xenomai developer is to stay in the realtime world.

## Catching Domain Switches

An involuntary switch to the secondary domain is easy to miss, because the program keeps running. Xenomai can report such switches. On request, a realtime thread receives a signal, `SIGDEBUG`, whenever it switches to the secondary domain [3](#fn:3). The signal carries the reason for the switch, for example:

-   The thread used a Linux system call
-   A page fault occurred
-   The thread ran away in a busy loop and the watchdog stepped in
-   A priority inversion happened

In the signal handler you can print a backtrace and abort. That turns every involuntary loss of realtime into a hard error that points to the guilty line of code.

This gives you a clear rule: as long as a thread stays in the primary domain, Xenomai guarantees realtime. A thread that never receives `SIGDEBUG` never left it. Here Xenomai differs from PREEMPT_RT, where no such boundary exists. A realtime thread on PREEMPT_RT can use every Linux system call, and the kernel doesn’t tell you which of them hurt your latency. So it’s often not clear whether your code path is still realtime-safe.

PREEMPT_RT’s answer to this problem is Runtime Verification (RV) [4](#fn:4). Its monitors watch a running system and report code paths that are bad for realtime. But RV is quite new, and its monitors can add overhead.

## Building a Xenomai System

You need two source trees: a Linux kernel with the Dovetail patches [5](#fn:5) and Xenomai itself [6](#fn:6). The script `prepare-kernel.sh` hooks the Cobalt core into the kernel tree.

```terminal
$ git clone -b v7.2-dovetail-rebase https://gitlab.com/Xenomai/linux-dovetail.git
$ git clone -b v3.3.2 https://gitlab.com/Xenomai/xenomai3/xenomai.git
$ cd linux-dovetail
$ ../xenomai/scripts/prepare-kernel.sh
$ make defconfig
$ make -j `nproc`
```

When you boot this kernel, look for two messages in the kernel log.

```terminal
[    0.081817] IRQ pipeline enabled
[    0.556421] IRQ pipeline: high-priority Xenomai stage added.
```

The first one says that the interrupt pipeline is ready. The second one says that Xenomai registered itself as the out-of-band stage.

Next comes the userspace part, which contains the libraries and a few tools.

```terminal
$ cd ../xenomai
$ scripts/bootstrap
$ ./configure
$ make -j `nproc`
$ make install
```

By default everything ends up in `/usr/xenomai`. So add `/usr/xenomai/bin/` to your `PATH` and `/usr/xenomai/lib/` to the search path of `ld.so`. Or pass an alternative path using `--prefix` to `configure`. Among the installed tools are `/usr/xenomai/bin/latency` and `/usr/xenomai/demo/cyclictest`, which are good first smoke tests.

## Hello World

Xenomai offers more than one userspace API. It calls them skins:

-   Alchemy, Xenomai’s own API
-   POSIX
-   VxWorks
-   pSOS

The VxWorks and pSOS skins exist to ease porting applications from these systems. For new code, you’ll use Alchemy or POSIX.

Here is a Hello World that uses the Alchemy skin. It creates a realtime thread with priority 50, starts it, and waits for it to finish. Alchemy calls its threads tasks, hence the `rt_task_` prefix.

```c
#include <alchemy/task.h>

static RT_TASK hello_task;

static void hello(void *arg)
{
    rt_printf("Hello from Xenomai!\n");
}

int main(int argc, char *argv[])
{
    int err = rt_task_create(&hello_task, "hello_task", 0, 50, T_JOINABLE);
    if (err)
        return err;

    err = rt_task_start(&hello_task, &hello, NULL);
    if (err)
        return err;

    rt_task_join(&hello_task);
    return 0;
}
```

The tool `xeno-config` knows the compiler and linker flags for each skin.

```terminal
$ gcc -o hw $(xeno-config --alchemy --cflags --ldflags) -Wall hw.c
$ ./hw
Hello from Xenomai!
```

The same program with the POSIX skin looks like any other pthreads program.

```c
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>

static void *hello(void *arg)
{
    printf("Hello from Xenomai!\n");
    return NULL;
}

int main(int argc, char *argv[])
{
    pthread_t thread;
    struct sched_param param;
    pthread_attr_t attr;

    pthread_attr_init(&attr);
    pthread_attr_setinheritsched(&attr, PTHREAD_EXPLICIT_SCHED);
    pthread_attr_setschedpolicy(&attr, SCHED_FIFO);
    param.sched_priority = 50;
    pthread_attr_setschedparam(&attr, &param);

    int err = pthread_create(&thread, &attr, hello, NULL);
    if (err)
        return err;

    pthread_join(thread, NULL);

    return 0;
}
```

There is nothing Xenomai-specific in this source file. The difference comes from the build.

```terminal
$ gcc -o posix-hw $(xeno-config --posix --cflags --ldflags) -Wall posix-hw.c
$ ./posix-hw
Hello from Xenomai!
```

The flags from `xeno-config --posix` tell the linker to wrap the POSIX calls. So `pthread_create()` ends up in Xenomai’s library, and Cobalt schedules the new thread instead of Linux.

## Designing a Xenomai Application

First, be sure which parts of your application need realtime and which don’t. This matters for PREEMPT_RT too, but with Xenomai the strict separation between primary and secondary domain has immediate consequences. It’s just as important to understand which threads need Linux functionality and which don’t. A thread in the primary domain must not use Linux system calls, so everything that depends on them belongs in a non-realtime thread. File access, logging, and networking over the Linux stack are typical examples. Once you know which part does what, think about the hardware the realtime part has to interact with. If the application talks to a bus such as CAN, for example, make sure that Xenomai has a CAN driver for your device. You can’t use the Linux driver.

When it’s settled which threads run as realtime threads and which ones are regular Linux threads for housekeeping, it’s time to set up the communication between them. Xenomai offers a rich set of IPC mechanisms. Two commonly used ones are `XDDP` and `IDDP`. `XDDP` exchanges data between realtime and non-realtime threads, `IDDP` between realtime threads. You can also use custom mechanisms, such as lock-free shared memory.

The following diagram shows a typical layout. One realtime thread talks to the CAN bus through the RTDM device `rtcan0` and passes its data on to a second realtime thread via `IDDP`. A Linux thread exchanges data with the second realtime thread via `XDDP` and serves a TCP socket.

![Two realtime threads connected via IDDP, one of them using rtcan0, and a Linux thread connected via XDDP that uses a TCP socket](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/21fec2bd2f1961b4.svg)

Figure 3: A typical Xenomai application.

Another aspect is choosing a suitable skin. The default choice should be POSIX. Xenomai also offers selectors that state whether your C code calls the Xenomai or the Linux implementation of a function. For example, `__RT(ioctl(fd, ...))` makes sure that you use the Xenomai variant of the `ioctl()` system call and call into the Cobalt core. `__STD(ioctl(fd, ...))`, on the other hand, uses the Linux version. You choose which version is the default at build time using `xeno-config`.

## Device Drivers

A realtime thread must not call into Linux, and that includes Linux device drivers. So Xenomai has its own realtime-capable drivers, built on RTDM, the Real-Time Driver Model [7](#fn:7). Drivers exist for many Ethernet, CAN, UART, and SPI devices. With UDD, you can also write a driver in userspace.

Most RTDM drivers are stripped-down copies of the matching Linux drivers. That’s the weak spot of the design. Somebody has to port every driver, and then keep the copy in sync with its Linux original. This is a huge maintenance burden. Before you choose Xenomai, check whether drivers for your hardware exist.

Xenomai 4 has a better answer to this problem. With EVL, regular Linux drivers can gain an out-of-band mode, so nobody has to duplicate them. More on that in the outlook below.

## Xenomai vs. PREEMPT_RT in Latency Numbers

When it comes to latency numbers, `cyclictest` [8](#fn:8) usually comes into play. It measures the wakeup latency and is a common tool to judge the realtime characteristics of a system. Xenomai offers a POSIX skin and `cyclictest` is well written, so it’s also available for Xenomai. That makes a direct comparison of the results tempting.

We’re not big fans of comparing Xenomai and PREEMPT_RT on pure latency numbers. But people often ask for such a comparison, so we did one anyway.

We ran the measurement on an NXP i.MX8M Mini EVK, an ARM64 system. Both PREEMPT_RT and Xenomai used Linux 7.2.0. In both cases `cyclictest` ran its tests on CPU 3. We isolated this CPU from the rest of the system to avoid unwanted interference. Besides `cyclictest`, no other workload ran, so the system was mostly idle.

-   Kernel command line: `console=ttymxc1,115200 root=/dev/mmcblk1p2 rootwait rw mitigations=off isolcpus=3 nohz_full=3 rcu_nocbs=3 irqaffinity=0-2`
-   cyclictest command line: `cyclictest -m -a 3 -p99 -l100000000 -i200 -h400 -q > hist.dat`

![cyclictest latency histogram of PREEMPT\_RT and Xenomai](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2dcc18ea275a967.png)

Figure 4: Wakeup latency of PREEMPT_RT and Xenomai measured with cyclictest.

The plot shows the wakeup latency of 100,000,000 samples. Both PREEMPT_RT and Xenomai show good results, without any outliers. The worst case is 26 microseconds for PREEMPT_RT and 13 microseconds for Xenomai. We’d like to highlight that these numbers don’t show that Xenomai responds faster in general. They show that this system has no obvious latency problem. Your realtime application most likely has a different workload than `cyclictest`. So benchmark *your* workload, including the interaction with devices and with other threads and processes. That’s where the two approaches differ, and where either PREEMPT_RT or Xenomai comes out ahead. In our experience, Xenomai is more resilient to disturbances but less flexible than PREEMPT_RT.

### Xenomai’s Clock Gravity

The attentive reader might notice that most of Xenomai’s `cyclictest` latencies are close to zero microseconds. Short latencies are desirable, but these results are too good to be true. To interpret them correctly, you need to know about a significant difference between PREEMPT_RT and Xenomai.

When a program on PREEMPT_RT (or any Linux) asks a timer to fire at time `T`, Linux guarantees that the timer will not fire before `T`. Xenomai handles this differently and tries hard to fire the timer exactly at `T`. To achieve this, it anticipates the delay `X` that hardware and kernel inflict and programs the timer to `T` minus `X` instead of `T`. Xenomai calls this anticipation the *gravity* of the clock [9](#fn:9).

`cyclictest` arms a timer and measures how much later it fires. So the gravity applies, and it explains why most samples are close to zero. Rerunning the same measurement with the gravity set to zero changes the results slightly and brings the latencies closer to PREEMPT_RT.

![cyclictest latency histogram of PREEMPT\_RT and Xenomai with zero gravity](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ad685db300bdf6b6.png)

Figure 5: Wakeup latency of PREEMPT_RT and Xenomai with the gravity set to zero.

## Outlook: Xenomai 4

Everything in this post so far applies to Xenomai 3. Its successor, Xenomai 4 [10](#fn:10), builds on EVL Core [11](#fn:11), a minimal re-implementation of the Cobalt core with new ideas and fresh code. EVL is not compatible with Xenomai 3. Applications use it through `libevl`, a C API, or through `revl`, a Rust API.

EVL has no driver model of its own. Instead, regular Linux drivers can gain an out-of-band mode. So nobody has to duplicate drivers anymore, which lowers the maintenance burden a lot. For existing applications, Xenomai 4 offers a POSIX API on top of `libevl` that brings back the Xenomai 3 “feeling”.

The following diagram compares the software stacks of both versions.

![Software stacks of Xenomai 3 with Cobalt and Xenomai 4 with EVL, both on top of Dovetail](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ae374bf1cadfe29a.svg)

Figure 6: Xenomai 3 and Xenomai 4 side by side.

## Summary

-   PREEMPT_RT is fine, *and* it’s mainline. For most projects it’s the right first choice.
-   Xenomai runs a second kernel next to Linux. The interrupt pipeline makes sure it always sees interrupts first.
-   The dual-kernel approach lets your realtime code bypass Linux completely. As long as a thread stays in the primary domain, Linux can’t delay it, and neither can a misbehaving Linux driver.
-   Depending on the design of your realtime application, Xenomai can give you better results. Xenomai also tells you when you leave the realtime world.
-   The price is high: a patched kernel, separate drivers, and an API of its own. Sometimes it’s worth it.
-   There are more ways to achieve realtime than the obvious one, so think outside the box.

It’s also important to know that both approaches share a common enemy: latencies that come from the hardware. System management interrupts (SMI), shared CPU caches, and CPU sleep states hurt Xenomai just like they hurt PREEMPT_RT. A co-kernel can’t help you there.

1.  [xenomai.org](https://www.xenomai.org/) [↩](#fnref:1 "return to article")
    
2.  [Dovetail documentation](https://v4.xenomai.org/dovetail/) [↩](#fnref:2 "return to article")
    
3.  With the POSIX skin, `pthread_setmode_np()` and the `PTHREAD_WARNSW` flag turn on this notification. [↩](#fnref:3 "return to article")
    
4.  [Runtime Verification](https://docs.kernel.org/trace/rv/runtime-verification.html) [↩](#fnref:4 "return to article")
    
5.  [gitlab.com/Xenomai/linux-dovetail](https://gitlab.com/Xenomai/linux-dovetail) [↩](#fnref:5 "return to article")
    
6.  [gitlab.com/Xenomai/xenomai3/xenomai](https://gitlab.com/Xenomai/xenomai3/xenomai) [↩](#fnref:6 "return to article")
    
7.  [RTDM API documentation](https://doc.xenomai.org/v3/html/xeno3prm/group__rtdm.html) [↩](#fnref:7 "return to article")
    
8.  [rt-tests](https://git.kernel.org/pub/scm/utils/rt-tests/rt-tests.git) [↩](#fnref:8 "return to article")
    
9.  [autotune(1)](https://doc.xenomai.org/v3/html/man1/autotune/index.html) [↩](#fnref:9 "return to article")
    
10.  [Xenomai 4 documentation](https://v4.xenomai.org/overview/) [↩](#fnref:10 "return to article")
     
11.  [EVL Core](https://v4.xenomai.org/core/index.html) [↩](#fnref:11 "return to article")
