---
title: 【看雪】深入探究BYOVD：如何在内核层加载未签名驱动
source: https://bbs.kanxue.com/thread-293727.htm
source_host: bbs.kanxue.com
clip_date: 2026-11-30T08:39:10+08:00
trace_id: b50ebfcc-66db-4fee-8e58-64ce1ca7cd62
content_hash: d701f1ea59c3c231299ce87d98404df2584ccf42093717bcea91761a275dd9ab
status: synced
tags:
  - 看雪
  - Windows逆向
  - 漏洞分析
series: null
feed_source: 看雪·逆向工程
ai_summary: BYOVD 借助合法签名漏洞驱动（iqvw64e.sys）绕过 DSE，从而在内核层加载未签名驱动：先把系统 DSE 关掉，再走标准 SCM 路径注册。
ai_summary_style: key-points:weak
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42875244-d011-8140-8aa5-ea5c438eccd1
ioc:
  cves:
    - CVE-2015-2291
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> BYOVD 借助合法签名漏洞驱动（iqvw64e.sys）绕过 DSE，从而在内核层加载未签名驱动：先把系统 DSE 关掉，再走标准 SCM 路径注册。
> 
> - **核心思路：** 攻击者不自写驱动，而是利用持有有效签名的第三方漏洞驱动，从用户模式提升至内核模式；难点不在代码，而在绕过杀软对易受攻击驱动的拦截。
> - **环境与目标：** Windows 11 25H2（26200），火绒 6.0.12.3 开启“漏洞驱动拦截”，选用对应 CVE-2015-2291 的 iqvw64e.sys；2012 年及之前发布的老驱动本身可被系统放行。
> - **改名加 SCM：** 将 iqvw64e.sys 改名为 Nal.sys，绕过按文件名拦截；再用 CreateServiceW（SERVICE_KERNEL_DRIVER、SERVICE_DEMAND_START）和 StartServiceW 直接与服务控制管理器交互安装，并兼容 ERROR_SERVICE_ALREADY_RUNNING。
> - **关闭 DSE 的代价：** 需定位 ci（代码完整性）并改写状态，但 PatchGuard 会定时校验，因此窗口不能长开，否则会蓝屏。
> - **校验分层：** 关闭 DSE 后，未签名驱动和证书过期驱动均可注册，但证书被吊销的驱动仍被拦截，说明吊销机制独立于 DSE。
> - **与 kdmapper 对比：** 思路同源，差别在于 kdmapper 额外做手动映射，把驱动直接写入内核内存；本实验未做手动映射，只走标准服务加载。

1.  背景介绍  
    Windows 驱动程序签名强制（Driver Signature Enforcement，简称 DSE）是微软在操作系统内核层面设置的一道安全闸门。它的核心目的在于：只允许经过数字签名验证的驱动程序被加载并运行，从而把恶意或未经授权的驱动挡在内核之外，防止其破坏系统稳定、窃取数据或篡改安全机制。

这项机制最早可以追溯到 Windows Vista。自那时起，基于 x64 架构的 Windows 版本便要求所有在内核模式下运行的软件——包括驱动程序——必须持有有效数字签名方可加载。换句话说，DSE 就是内核世界的一张"准入证"，没有它，任何驱动都别想踏进内核半步。

## BYOVD 思路与实验环境

2.  技术背景  
    本次实验的核心技术是 BYOVD（Bring Your Own Vulnerable Driver，自带易受攻击驱动）。  
    它的思路颇为巧妙：攻击者并不需要自己编写一个恶意内核驱动——那样做既容易被查杀，又需要签名。相反，攻击者转而利用第三方合法驱动程序中已知的漏洞，借力打力，从用户模式（User Mode）一路攀升至内核模式（Kernel Mode），攫取系统最高权限。  
    之所以可行，关键在于"信任"二字。这些被利用的驱动程序通常持有有效的数字签名，操作系统和安全软件天然信任它们。攻击者正是搭了这趟"信任便车"，绕过内核级安全防护，把合法驱动变成自己进入内核的跳板。
3.  系统环境  
    本次实验基于 Windows 11 25H2（版本号 26200），在此之前的系统版本基本都能通用。实验环境中安装了火绒安全软件 6.0.12.3，并已开启"漏洞驱动拦截"功能。
4.  技术实现  
    本次实验选用的驱动是 iqvw64e.sys，对应漏洞 CVE-2015-2291。  
    按照目前微软的驱动加载策略，2012 年及之前发布的老驱动可以在操作系统中正常加载，系统本身不会拦截。但现实往往没那么理想——对主流杀毒软件而言，拦截这些易受攻击驱动几乎是家常便饭。火绒的漏洞驱动拦截一开，这条路就被堵上了。  
    不过我们仍然可以通过与 SCM（服务控制管理器）直接握手的方式安装驱动。这里的一个小技巧是把 iqvw64e.sys 改名为 Nal.sys，借壳过关：

```python
svc = CreateServiceW(scm, kNalSvcName, kNalSvcName, SERVICE_ALL_ACCESS,
                     SERVICE_KERNEL_DRIVER, SERVICE_DEMAND_START,
                     SERVICE_ERROR_NORMAL, bin.c_str(),
                     nullptr, nullptr, nullptr, nullptr, nullptr);
if (!svc) {
    DWORD e = GetLastError();
    LOG("    [drv] CreateService failed: %lu\n", e);
    if (outErr) *outErr = e;
    CloseServiceHandle(scm);
    return false;
}
LOGS("    [drv] service created\n");

BOOL ok = StartServiceW(svc, 0, nullptr);
DWORD e = GetLastError();
if (!ok && e == ERROR_SERVICE_ALREADY_RUNNING) ok = TRUE;
if (!ok) {
    SERVICE_STATUS ss{};
    if (QueryServiceStatus(svc, &ss) && ss.dwCurrentState == SERVICE_RUNNING) ok = TRUE;
}
LOG("    [drv] StartService: ok=%d err=%lu\n", (int)ok, e);

if (outErr) *outErr = e;
CloseServiceHandle(svc);
CloseServiceHandle(scm);
return ok != FALSE;
```

## 改名加 SCM 注册驱动

通过 SCM 直接注册驱动后，接下来就是与 Nal 驱动"握手"：定位 ci（Code Integrity，代码完整性）的位置，然后调用驱动直接改写相关状态，把 DSE 关掉。  
这里有一个必须留意的坑，PatchGuard会定时校验。窗口不能一直打开，否则会触发蓝屏。  
DSE 关闭之后，通过 SCM 注册未签名驱动便水到渠成。但有意思的是，驱动的注册其实存在两方面的校验：

1.  签名是否过期  
    2.签名是否被吊销  
    实验发现：关闭 DSE 后，正常注册未签名驱动，或者注册签名有效但证书已过期的驱动，都是可行的；唯独证书被吊销的驱动，依然会被拦截下来。这说明吊销机制是一道独立于 DSE 的防线，并不因 DSE 关闭而失效。
    
## 与 kdmapper 的差异

2.  结尾  
    至此便完成了全部流程，从技术实现的角度看，这可以算作是简易版的 kdmapper，思路一致，都是借漏洞驱动关闭签名校验、为后续驱动铺路；区别在于，kdmapper 还会做手动映射（Manual Mapping），把驱动直接映射进内核内存、不经过标准服务加载流程，而本次实验走的是标准的 SCM 注册路径，没有手动映射这一步。
