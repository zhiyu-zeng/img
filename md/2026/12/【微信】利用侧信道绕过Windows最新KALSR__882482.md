---
title: 【微信】利用侧信道绕过Windows最新KALSR
source: https://mp.weixin.qq.com/s?__biz=MjM5NTc2MDYxMw==&mid=2458625316&idx=1&sn=65bd82ff6d6f29ca5f7d464c7931102d&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-16T23:00:34+08:00
trace_id: 090e1d28-96aa-4f78-bc90-58839163b931
content_hash: 5d5db00ba804dfb1ceb012c670210c261909bed7ec1367f14f5e89d728c1d93e
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·看雪学院（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8109-a757-cee8296b75a7
ioc: null
---

**1\. 什么是KALSR**

## Windows 自 64 位版本（Win7+）起引入KASLR。开机时，ntoskrnl.exe 不再被加载到固定地址，而是加载到一个随机化的虚拟基址上。

这样做的目的很简单：假设攻击者手握一个内核信息泄露漏洞或任意读写原语，如果事先不知道内核代码或数据的地址，漏洞利用的成功率就会大打折扣，因为攻击者根本不知道该往哪个地址写、该跳转到哪段 gadget。

KASLR 的强度本质上取决于「这个随机基址有多难被猜到」。这里有一个关键细节：KASLR 只在页级随机化偏移，不随机化子页级偏移。Windows 7 上内核与 HAL 加载在连续 2MB 页上（随机 4KB 起始偏移）；Windows 10 改用 4KB 页，为随机化的驱动位置增加了更多熵。因此，攻击者只要先定位哪些页被映射到物理内存，再确定目标驱动实际使用了哪些地址，就能反推出加载基址。

**2\. 内核防护体系与地址翻译基**

## 2.1 操作系统的防御措施简介

现代操作系统依赖多层硬件特性来阻止控制流劫持：NX / WX阻止对可执行页的写访问，封堵代码注入。SMEP使得内核态下RIP不得指向用户空间。SMAP禁止内核访问用户空间数据。KALSR让所有地址不可预测，使ROP-chain难以构造。

这些防护中，KASLR 的安全假设是攻击者拿不到地址信息。但即使操作系统自身不泄露地址，CPU 微架构层面（prefetch 指令）仍会泄露这些信息。

## 2.2 四级页表

在 x64 上，虚拟地址到物理地址的翻译使用 4 级页表（Intel）：PML4把 48 位虚拟地址空间分成 512 个各 512GB 的区域。每项PDPT控制一个 1GB 区域（可直接映射 1GB 大页，或指向 PD）。每项PD控制一个 2MB 区域（可直接映射 2MB 大页，或指向 PT）。每项PT控制一个 4KB 页。

地址翻译所涉及的最低层级称为translation level。CPU 为不同level设有专门的 TLB 与分页缓存（PML4E / PDPTE / PDE cache），用于加速翻译与权限检查，prefetch 会泄露地址解析在哪一级结束，这是攻击的物理基础。

**3\. prefetch 指令的两个致命弱点**

prefetch 是软件预取提示性指令（Intel 上为 prefetcht0/t1/t2/nta/w，ARMv8-A 上为 PRFM），用来提前把某地址的数据搬进缓存，CPU 可以选择忽略，有两个可被利用的性质：

## 1：计时差异

prefetch 的执行时间随 CPU 内部缓存与地址翻译状态而变化，可被直接测量，且与权限级别、访问权限无关。Intel 手册表示，预取未映射到物理页的地址可能带来不确定的性能损失；ARM 则保证 prefetch 不会产生与从同一用户进程直接加载该地址造成不同等的效果。但在两种平台下，计时差异都足够确定、可以利用。

## 2\. 无权限检查

prefetch不做任何权限检查：即使目标地址是不可访问的内核地址，也不会触发Page Fault，而是被静默处理或照常取进缓存。因此攻击者可以对EX页、不可访问的内核内存、甚至未映射地址进行预取。Intel 只是建议软件预取不用于不被用户进程管理或拥有的地址，但实践中并未阻止。

## 3\. 计时测量技术

在 Intel 上，由于乱序执行，需要精心设计指令序列才能精确测量目标指令：

测量内存访问时间（长时间测量）为rdtscp cpuid mfence，测量 prefetch（要得到准确的最小/中位延迟，防止重排）为cpuid rdtscp mfence  
prefetch 不会被 rdtscp 或任何内存屏障串行化，只能被 cpuid 串行化。

**4\. 两个攻击原语**

## 4.1 translation-level oracle

translation-level oracle判断某虚拟地址的页是否 present，以及它究竟在哪一级页表结束。原理：prefetch 解析地址时按固定流程查找，每一步引入不同计时：缓存查找-->TLB 查找-->PDE 缓存查找-->PDPTE 缓存查找--->PML4E 缓存查找。

流程会尽可能早地中止，因此不同结束层级产生不同执行时间。

因此，先在被攻击系统上校准prefetch 执行时间，再测任意地址的 prefetch 时间，反推它在哪一级结束。由于 prefetch 忽略权限，对整个地址空间运行此流程还能获得所有内核页的映射信息。

## 4.2 address-translation oracle

验证两个虚拟地址是否映射到同一物理地址，有两种实现：

1.Flush+Reload 变体：Flush 可访问地址p，prefetch 不可访问地址q，Reload p，若 q 与 p 映射到同一物理地址，会命中缓存、耗时更短。  

2.Evict+Prefetch 变体：驱逐地址 p 执行目标函数/系统调用， prefetch p。若该调用用到了与 p 同物理地址的某地址，就会更快。与前者不同，这里 q 对攻击者未知，攻击者学到的是地址 p 被该调用使用。

**5\. 两种攻击**

## 5.1 绕过 SMAP/SMEP（ret2dir）

利用内核/管理程序中的物理 direct map 做暴力搜索：2MB 页每 1GB 物理内存仅 512 种可能，4KB 页为 262144 种。跑address-translation oracle 2^14–->2^17 次（次数越多假阴性越低、耗时越长），在 i5-3230M / i7-4790 / i5-5200U 上假阴性率 7–13%。拿到与某用户页同物理地址的内核地址后，即可做 ret2dir 绕过 SMEP/SMAP。Linux direct map 位于0xffff880000000000。Windows 没有 direct map，故此攻击不适用于 Windows。

## 5.2 绕过KASLR（Windows 7/10/11）

kalsr.asm中最核心的三段（sideChannel/sideChannelHint/sideChannelAmd）结构几乎一致，可抽象为：

```
序列化（mfence 或 lfence）
rdtscp                  ; 读时间戳计数器 → start
序列化
prefetchXXX [addr]      ; 对目标地址执行 prefetch（提示类型可切换）
序列化
rdtscp                  ; 读 end
return end - start
```

rdtscp序列化程度较高，能保证相对顺序，减少乱序执行带来的噪声。同时Intel 路径用mfence全屏障框住测量区间，AMD 路径改用lfence（AMD 官方推荐的时序序列化方式），因为 Zen 架构上lfence的噪声更小。而且prefetch 的提示类型可切换：prefetchnta（不污染缓存）、prefetcht2（拉入 L2）、prefetcht0（拉入各级缓存）、prefetchw（为写准备），以及完全不用 prefetch作为噪声基线。不同微架构对它们的响应不同。

内核镜像ntoskrnl在内存中是一整块连续映射的区域（.text/.data/.pdata 等 section），而它前后的内核地址空间里则散布着大量未映射的空洞。于是整个思路就清晰了：

-   在 32 GB 窗口内，以 1 MB为步长（KernelAddrJump = 0x100000）切出32768个槽位（Range = 0x8000）。
    
-   对每个槽位执行多次 prefetch 计时并累加，得到一张延迟—地址曲线。
    
-   绝大多数槽位是空洞，它们的延迟构成"基线"；而内核镜像对应的那一小段连续槽位，延迟显著偏离基线，在曲线上呈现为一个清晰的高原（plateau）。
    
-   找到这段高原的起点，就得到了ntoskrnl的基址。
    

因为映射页快还是慢在不同 CPU 上可能相反，只有相对基线显著不同这一事实是稳定的。于是我们不做绝对判断，而是用统计方法找显著偏离众数/中位数的连续段。

### 1.Intel 路径

get_nt_base()是 Intel 部分。

流程如下：首先维护两张静态表speed\[\] 和 addrs\[\]（各 32768 项）。外循环跑 0x100+5轮，前 5 轮做预热（warm up TLB与prefetcher），不计入统计。内层对每个槽位地址累加计时，最后除以0x100求平均。

然后求整个分布中出现次数最多的延迟作为平均速度（众数，即空洞基线），取base_speed1 = avg/5，base_speed2 = avg/10\` 作为阈值。

最后从低地址往高地址扫，找连续 12 个槽位都低于avg - base_speed2，且这 12 个的平均值低于avg - base_speed1的位置，这个位置就是内核镜像的起点，直接返回0xfffff80000000000 + i \* 0x100000。

### 2\. AMD 路径

AMD 部分同样跑amd_passes+amd_warmup轮，每次调用前完全重新初始化speed\[\]（使用memset），保证两次读数可以诚实比较。

基线为整条 32 GB 曲线的中位数，用一个可收缩的值（amd_k_hi=6 递减到amd_k_lo的 MAD 倍数）扫描曲线，寻找连续低于阈值的高原段（最短amd_win_min个槽位）。取均值最低的那个连续段作为内核镜像，返回low_kernel_base + best_start \* kernel_addr_jump\`。

side_channel_amd与 Intel 版唯一实质区别是：用lfence取代mfence做时序序列化（Zen 上更精确）。

### 3 CPU 厂商识别

汇编里用cpuid读 leaf 0 的厂商字符串，据此返回 0/1/2。默认自动选择引擎，也支持--force-intel，--force-amd手动指定。

### 4 自检与地面真值

这是为了调试加上的功能，阅读代码可以很简短判别是否输出正确结果。

**6\. 其他应用**

1.监控内核活动：用 Evict+Prefetch 监视内核代码/驱动中已知虚拟地址是否被使用，从而监控系统与硬件接口活动。

2.特权地址上的 Rowhammer：Evict+Prefetch 比 Evict+Reload 更快，可直接瞄准内核页表等结构。

**7\. 结论**

prefetch 侧信道是一类通用攻击，源于 prefetch 指令硬件设计上的根本缺陷：既泄露翻译/缓存计时，又不做权限检查。它让未提权的本地攻击者完全绕过对地址信息的访问控制，进而击败 SMAP、SMEP 与内核 KASLR，在原生与虚拟化环境中同样有效。

对 Windows 而言，攻击者只需在用户态用 prefetch 计时扫描驱动区、定位内核镜像与驱动的加载基址，就能为内核 ROP 攻击提供精确地址，使 KASLR 形同虚设。

**8\. 说在最后**

Intel的机器已经跑通了，但笔者只在AMD的机器上偶尔复现成功，如果有改进措施，欢迎留言讨论

CPU: Intel(R) Core(TM) Ultra 7 255H

\*本文为看雪论坛优秀文章，由 TurkeybraNC 原创，转载请注明来自看雪社区
