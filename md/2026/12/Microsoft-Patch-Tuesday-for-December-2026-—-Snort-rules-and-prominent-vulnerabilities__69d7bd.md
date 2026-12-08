---
title: Microsoft Patch Tuesday for December 2026 — Snort rules and prominent vulnerabilities
source: https://blog.talosintelligence.com/microsoft-patch-tuesday-for-december-2026/
source_host: blog.talosintelligence.com
clip_date: 2026-12-09T06:17:09+08:00
trace_id: d7248e14-4c07-4f9b-a85f-268480157fa9
content_hash: f245f2c9154f43b52305d032d77d2936d1d0189bf8cabcf6c4d4d0959252cf17
status: synced
tags: []
series: null
feed_source: Cisco Talos
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43075244-d011-8150-a088-c0e2ae95a118
ioc:
  cves:
    - CVE-2026-116709
    - CVE-2026-116711
    - CVE-2026-116713
    - CVE-2026-118121
    - CVE-2026-118158
    - CVE-2026-118281
    - CVE-2026-118284
    - CVE-2026-118743
    - CVE-2026-119973
    - CVE-2026-122199
    - CVE-2026-122200
    - CVE-2026-122201
    - CVE-2026-122202
    - CVE-2026-122203
    - CVE-2026-122205
    - CVE-2026-122206
    - CVE-2026-122208
    - CVE-2026-122209
    - CVE-2026-122212
    - CVE-2026-122213
    - CVE-2026-122214
    - CVE-2026-122215
    - CVE-2026-122216
    - CVE-2026-122217
    - CVE-2026-122218
    - CVE-2026-122219
    - CVE-2026-122272
    - CVE-2026-122273
    - CVE-2026-122275
    - CVE-2026-122277
    - CVE-2026-122284
    - CVE-2026-122514
    - CVE-2026-122804
    - CVE-2026-122819
    - CVE-2026-122849
    - CVE-2026-122904
    - CVE-2026-122916
    - CVE-2026-122920
    - CVE-2026-122940
    - CVE-2026-124096
    - CVE-2026-125152
    - CVE-2026-125494
    - CVE-2026-125524
    - CVE-2026-125526
    - CVE-2026-125557
    - CVE-2026-125601
    - CVE-2026-125602
    - CVE-2026-125604
    - CVE-2026-125605
    - CVE-2026-125609
    - CVE-2026-125610
    - CVE-2026-125611
    - CVE-2026-126507
    - CVE-2026-126515
    - CVE-2026-126517
    - CVE-2026-126520
    - CVE-2026-127936
    - CVE-2026-127956
    - CVE-2026-128000
    - CVE-2026-128173
    - CVE-2026-128272
    - CVE-2026-128276
    - CVE-2026-128282
    - CVE-2026-128283
    - CVE-2026-128287
    - CVE-2026-129192
    - CVE-2026-129196
    - CVE-2026-129197
    - CVE-2026-129198
    - CVE-2026-129199
    - CVE-2026-129200
    - CVE-2026-129208
    - CVE-2026-129209
    - CVE-2026-129210
    - CVE-2026-129212
    - CVE-2026-129213
    - CVE-2026-130095
    - CVE-2026-130098
    - CVE-2026-130134
    - CVE-2026-130143
    - CVE-2026-130146
    - CVE-2026-130183
    - CVE-2026-130196
    - CVE-2026-130198
    - CVE-2026-130210
    - CVE-2026-130217
    - CVE-2026-130228
    - CVE-2026-130243
    - CVE-2026-130273
    - CVE-2026-130297
    - CVE-2026-130298
    - CVE-2026-131664
    - CVE-2026-132566
    - CVE-2026-132569
    - CVE-2026-132572
    - CVE-2026-132575
    - CVE-2026-133300
    - CVE-2026-133375
    - CVE-2026-135327
    - CVE-2026-135332
    - CVE-2026-135352
    - CVE-2026-135353
    - CVE-2026-136561
    - CVE-2026-136562
    - CVE-2026-136582
    - CVE-2026-137217
    - CVE-2026-139922
    - CVE-2026-139934
    - CVE-2026-141661
    - CVE-2026-141666
    - CVE-2026-141670
    - CVE-2026-141671
    - CVE-2026-142730
    - CVE-2026-142731
    - CVE-2026-142747
    - CVE-2026-142748
    - CVE-2026-144365
    - CVE-2026-144366
    - CVE-2026-144367
    - CVE-2026-144368
    - CVE-2026-144369
    - CVE-2026-144371
    - CVE-2026-144372
    - CVE-2026-145321
    - CVE-2026-145328
    - CVE-2026-145330
    - CVE-2026-145693
    - CVE-2026-145700
    - CVE-2026-45477
    - CVE-2026-69515
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

![Microsoft Patch Tuesday for December 2026 — Snort rules and prominent vulnerabilities](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6e6fcae36d0b6b3e.png)

Microsoft has released its monthly security update for December 2026, which includes 1330 vulnerabilities affecting a range of products, including 108 that Microsoft marked as "critical."

Microsoft notes that 2 of the vulnerabilities disclosed this month have been exploited in the wild.

[*CVE-2026-145693*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145693) in Microsoft Exchange Server is described by Microsoft as follows: Improper neutralization of input during web page generation ('cross-site scripting') in Microsoft Exchange Server allows an unauthorized attacker to perform spoofing over a network. It has a CVSS base score of 9.3. Microsoft says a security update is forthcoming; its [*Exchange Team mitigation guidance*](https://techcommunity.microsoft.com/blog/exchange/addressing-the-exchange-server-december-2026-vulnerability-cve-2026-145693/4579588) describes the available interim measures.

[*CVE-2026-139934*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-139934) is an elevation of privilege vulnerability in Azure API Management. Incorrect authorization in Azure API Management allows an unauthorized attacker to elevate privileges over a network. It has a CVSS base score of 9.8.

Out of 108 "critical" vulnerabilities, 79 are remote code execution (RCE) vulnerabilities.

Microsoft considers exploitation of the following vulnerabilities more likely.

[*CVE-2026-130134*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130134) is a remote code execution vulnerability in Microsoft Office Visio. Incorrect type conversion or cast in Microsoft Office Visio allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

Microsoft identified vulnerabilities in Windows Hyper-V: [*CVE-2026-116709*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-116709), [*CVE-2026-118284*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118284), [*CVE-2026-122203*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122203), [*CVE-2026-122272*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122272), [*CVE-2026-122200*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122200), [*CVE-2026-122209*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122209), [*CVE-2026-128272*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128272), [*CVE-2026-125611*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125611), [*CVE-2026-144368*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144368) and [*CVE-2026-144367*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144367).

[*CVE-2026-116709*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-116709) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-118284*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118284) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-122203*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122203) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-122272*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122272) is a remote code execution vulnerability in Windows Hyper-V. Concurrent execution using shared resource with improper synchronization ('race condition') in Windows Hyper-V allows an authorized attacker to execute code locally. Microsoft lists Use After Free. It has a CVSS base score of 7.0.

[*CVE-2026-122200*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122200) is a remote code execution vulnerability in Windows Hyper-V. Heap-based buffer overflow in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-122209*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122209) is a remote code execution vulnerability in Windows Hyper-V. Release of invalid pointer or reference in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-128272*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128272) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-125611*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125611) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. Microsoft lists Untrusted Pointer Dereference. It has a CVSS base score of 7.0.

[*CVE-2026-144368*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144368) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges over a network. It has a CVSS base score of 8.0.

[*CVE-2026-144367*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144367) is an elevation of privilege vulnerability in Windows Hyper-V. Heap-based buffer overflow in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-122215*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122215) is a remote code execution vulnerability in Windows Cryptographic Services. Double free in Windows Cryptographic Services allows an authorized attacker to execute code locally. It has a CVSS base score of 8.2.

Microsoft identified vulnerabilities in Microsoft Office SharePoint: [*CVE-2026-130196*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130196), [*CVE-2026-136562*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-136562) and [*CVE-2026-136561*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-136561).

[*CVE-2026-130196*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130196) is a remote code execution vulnerability in Microsoft Office SharePoint. Deserialization of untrusted data in Microsoft Office SharePoint allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-136562*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-136562) is a remote code execution vulnerability in Microsoft Office SharePoint. Heap-based buffer overflow in Microsoft Office SharePoint allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-136561*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-136561) is a remote code execution vulnerability in Microsoft Office SharePoint. Heap-based buffer overflow in Microsoft Office SharePoint allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-132569*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-132569) is a remote code execution vulnerability in Microsoft Exchange Server. Heap-based buffer overflow in Microsoft Exchange Server allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-142748*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142748) is a remote code execution vulnerability in.NET Framework. Improper control of generation of code ('code injection') in.NET Framework allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-122273*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122273) is a remote code execution vulnerability in Windows App Client for Windows Desktop. Use after free in Windows Remote Desktop allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-135353*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-135353) is a remote code execution vulnerability in Windows OLE. Out-of-bounds write in Windows OLE allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-118743*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118743) is an elevation of privilege vulnerability in Microsoft Copilot. Server-side request forgery in Microsoft Copilot allows an authorized attacker to elevate privileges over a network. It has a CVSS base score of 9.6.

Microsoft considers exploitation of the following vulnerabilities less likely.

[*CVE-2026-142731*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142731) is an elevation of privilege vulnerability in DirectX. Use after free in Windows DirectX allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

Microsoft identified vulnerabilities in Microsoft Office Visio: [*CVE-2026-129213*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129213), [*CVE-2026-130095*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130095), [*CVE-2026-130098*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130098), [*CVE-2026-141661*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141661) and [*CVE-2026-122804*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122804).

[*CVE-2026-129213*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129213) is a remote code execution vulnerability in Microsoft Office Visio. Out-of-bounds read in Microsoft Office Visio allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-130095*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130095) is a remote code execution vulnerability in Microsoft Office Visio. Use after free in Microsoft Office Visio allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-130098*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130098) is a remote code execution vulnerability in Microsoft Office Visio. Use after free in Microsoft Office Visio allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-141661*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141661) is a remote code execution vulnerability in Microsoft Office Visio. Out-of-bounds write in Microsoft Office Visio allows an authorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-122804*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122804) is a remote code execution vulnerability in Microsoft Office Visio. Stack-based buffer overflow in Microsoft Office Visio allows an unauthorized attacker to execute code locally. It has a CVSS base score of 7.8.

Microsoft identified vulnerabilities in Windows Hyper-V: [*CVE-2026-126520*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126520), [*CVE-2026-118281*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118281), [*CVE-2026-119973*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-119973), [*CVE-2026-122201*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122201), [*CVE-2026-122212*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122212), [*CVE-2026-122216*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122216), [*CVE-2026-122218*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122218), [*CVE-2026-125609*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125609), [*CVE-2026-128282*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128282), [*CVE-2026-129197*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129197), [*CVE-2026-144372*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144372), [*CVE-2026-118121*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118121), [*CVE-2026-122217*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122217), [*CVE-2026-122214*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122214), [*CVE-2026-122277*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122277), [*CVE-2026-122275*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122275), [*CVE-2026-126507*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126507), [*CVE-2026-129199*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129199), [*CVE-2026-125605*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125605), [*CVE-2026-125610*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125610), [*CVE-2026-126517*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126517), [*CVE-2026-125601*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125601), [*CVE-2026-116713*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-116713), [*CVE-2026-116711*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-116711), [*CVE-2026-145330*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145330), [*CVE-2026-144369*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144369), [*CVE-2026-144371*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144371) and [*CVE-2026-135327*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-135327).

[*CVE-2026-126520*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126520) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-118281*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118281) is an elevation of privilege vulnerability in Windows Hyper-V. Improper handling of length parameter inconsistency in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 8.2.

[*CVE-2026-119973*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-119973) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 8.2.

[*CVE-2026-122201*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122201) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.8.

[*CVE-2026-122212*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122212) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-122216*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122216) is an elevation of privilege vulnerability in Windows Hyper-V. Concurrent execution using shared resource with improper synchronization ('race condition') in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-122218*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122218) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-125609*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125609) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.2.

[*CVE-2026-128282*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128282) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.7.

[*CVE-2026-129197*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129197) is a remote code execution vulnerability in Windows Hyper-V. This issue in Windows Hyper-V allows an authorized attacker to execute code locally. Microsoft lists Use After Free. It has a CVSS base score of 7.5.

[*CVE-2026-144372*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144372) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-118121*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118121) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-122217*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122217) is an elevation of privilege vulnerability in Windows Hyper-V. Improper authentication in Windows Hyper-V allows an unauthorized attacker to elevate privileges over a network. Microsoft lists Use of Uninitialized Resource. It has a CVSS base score of 8.1.

[*CVE-2026-122214*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122214) is a remote code execution vulnerability in Windows Hyper-V. Heap-based buffer overflow in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 7.5.

[*CVE-2026-122277*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122277) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-122275*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122275) is an elevation of privilege vulnerability in Windows Hyper-V. Heap-based buffer overflow in Windows Hyper-V allows an unauthorized attacker to elevate privileges over a network. It has a CVSS base score of 8.1.

[*CVE-2026-126507*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126507) is a remote code execution vulnerability in Windows Hyper-V. Concurrent execution using shared resource with improper synchronization ('race condition') in Windows Hyper-V allows an authorized attacker to execute code locally. Microsoft lists Untrusted Pointer Dereference. It has a CVSS base score of 7.5.

[*CVE-2026-129199*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129199) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-125605*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125605) is a remote code execution vulnerability in Windows Hyper-V. Off-by-one error in Windows Hyper-V allows an authorized attacker to execute code locally. Microsoft lists Heap-based Buffer Overflow. It has a CVSS base score of 7.5.

[*CVE-2026-125610*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125610) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-126517*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126517) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-125601*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125601) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-116713*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-116713) is an elevation of privilege vulnerability in Windows Hyper-V. Null pointer dereference in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.2.

[*CVE-2026-116711*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-116711) is a remote code execution vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to execute code locally. It has a CVSS base score of 8.2.

[*CVE-2026-145330*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145330) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 8.2.

[*CVE-2026-144369*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144369) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges over a network. It has a CVSS base score of 8.0.

[*CVE-2026-144371*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144371) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an unauthorized attacker to elevate privileges over a network. It has a CVSS base score of 9.0.

[*CVE-2026-135327*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-135327) is an elevation of privilege vulnerability in Windows Hyper-V. Use after free in Windows Hyper-V allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.8.

[*CVE-2026-130143*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130143) is a remote code execution vulnerability in Microsoft PowerPoint. Use after free in Microsoft PowerPoint allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-130228*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130228) is a remote code execution vulnerability in Microsoft PowerPoint. Heap-based buffer overflow in Microsoft PowerPoint allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

Microsoft identified vulnerabilities in Microsoft Office Excel: [*CVE-2026-130210*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130210), [*CVE-2026-122940*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122940), [*CVE-2026-129208*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129208), [*CVE-2026-129209*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129209), [*CVE-2026-129210*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129210), [*CVE-2026-129212*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129212), [*CVE-2026-130146*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130146), [*CVE-2026-130183*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130183), [*CVE-2026-130198*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130198), [*CVE-2026-130217*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130217) and [*CVE-2026-133375*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-133375).

[*CVE-2026-130210*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130210) is a remote code execution vulnerability in Microsoft Office Excel. Heap-based buffer overflow in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-122940*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122940) is a remote code execution vulnerability in Microsoft Office Excel. Heap-based buffer overflow in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-129208*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129208) is a remote code execution vulnerability in Microsoft Office Excel. Heap-based buffer overflow in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-129209*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129209) is a remote code execution vulnerability in Microsoft Office Excel. Use after free in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-129210*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129210) is a remote code execution vulnerability in Microsoft Office Excel. Out-of-bounds read in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-129212*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129212) is a remote code execution vulnerability in Microsoft Office Excel. Use after free in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-130146*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130146) is a remote code execution vulnerability in Microsoft Office Excel. Heap-based buffer overflow in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-130183*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130183) is a remote code execution vulnerability in Microsoft Office Excel. Null pointer dereference in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-130198*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130198) is a remote code execution vulnerability in Microsoft Office Excel. Untrusted pointer dereference in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-130217*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130217) is a remote code execution vulnerability in Microsoft Office Excel. Use after free in Microsoft Office Excel allows an unauthorized attacker to execute code locally. It has a CVSS base score of 7.8.

[*CVE-2026-133375*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-133375) is a remote code execution vulnerability in Microsoft Office Excel. Heap-based buffer overflow in Microsoft Office Excel allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-130273*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130273) is a remote code execution vulnerability in Microsoft Office Outlook. Heap-based buffer overflow in Microsoft Office Outlook allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

Microsoft identified vulnerabilities in Microsoft Exchange Online: [*CVE-2026-131664*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-131664) and [*CVE-2026-128173*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128173).

[*CVE-2026-131664*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-131664) is a remote code execution vulnerability in Microsoft Exchange Online. Heap-based buffer overflow in Microsoft Exchange Online allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-128173*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128173) is a remote code execution vulnerability in Microsoft Exchange Online. Heap-based buffer overflow in Microsoft Exchange Online allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-132566*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-132566) is a remote code execution vulnerability in Windows Kerberos. Out-of-bounds write in Windows Kerberos allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-135332*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-135332) is a remote code execution vulnerability in Microsoft Defender. Heap-based buffer overflow in Microsoft Defender allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

Microsoft identified vulnerabilities in Windows DNS: [*CVE-2026-122206*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122206) and [*CVE-2026-142747*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142747).

[*CVE-2026-122206*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122206) is a remote code execution vulnerability in Windows DNS. Use after free in Windows DNS allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-142747*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142747) is a remote code execution vulnerability in Windows DNS. Use after free in Windows DNS allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-124096*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-124096) is a remote code execution vulnerability in Microsoft Windows Search Component. Heap-based buffer overflow in Microsoft Windows Search Component allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-125604*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125604) is a remote code execution vulnerability in Windows DNS Server. Concurrent execution using shared resource with improper synchronization ('race condition') in DNS Server allows an authorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-128283*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128283) is a remote code execution vulnerability in Microsoft Graphics Component. Integer overflow or wraparound in Microsoft Graphics Component allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-129192*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129192) is a remote code execution vulnerability in Line Printer Daemon Service (LPD). Heap-based buffer overflow in Line Printer Daemon Service (LPD) allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-129200*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129200) is an elevation of privilege vulnerability in Windows CNG Key Isolation Service. Untrusted pointer dereference in Windows CNG Key Isolation Service allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 8.8.

[*CVE-2026-141671*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141671) is a remote code execution vulnerability in Windows Text Shaping. Integer overflow or wraparound in Windows Text Shaping allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

Microsoft identified vulnerabilities in Microsoft Windows Codecs Library: [*CVE-2026-142730*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142730) and [*CVE-2026-122205*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122205).

[*CVE-2026-142730*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142730) is a remote code execution vulnerability in Microsoft Windows Codecs Library. Heap-based buffer overflow in Microsoft Windows Codecs Library allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-122205*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122205) is a remote code execution vulnerability in Microsoft Windows Codecs Library. Heap-based buffer overflow in Microsoft Windows Codecs Library allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-45477*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-45477) is a remote code execution vulnerability in Microsoft Identity manager (MIM). Deserialization of untrusted data in Microsoft Identity Manager (MIM) allows an authorized attacker to execute code over a network. It has a CVSS base score of 7.2.

Microsoft identified vulnerabilities in Microsoft Exchange Server: [*CVE-2026-132572*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-132572), [*CVE-2026-132575*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-132575) and [*CVE-2026-118158*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118158).

[*CVE-2026-132572*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-132572) is a remote code execution vulnerability in Microsoft Exchange Server. Use after free in Microsoft Exchange Server allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

[*CVE-2026-132575*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-132575) is a remote code execution vulnerability in Microsoft Exchange Server. Use after free in Microsoft Exchange Server allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-118158*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-118158) is a remote code execution vulnerability in Microsoft Exchange Server. Use after free in Microsoft Exchange Server allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-122219*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122219) is a remote code execution vulnerability in Windows GDI+. Heap-based buffer overflow in Windows GDI+ allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-122202*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122202) is a remote code execution vulnerability in Windows Local Security Authority (LSA). Use after free in Windows Local Security Authority (LSA) allows an authorized attacker to execute code over a network. It has a CVSS base score of 7.5.

Microsoft identified vulnerabilities in Windows App Client for Windows Desktop: [*CVE-2026-122213*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122213), [*CVE-2026-122208*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122208) and [*CVE-2026-129196*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129196).

[*CVE-2026-122213*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122213) is a remote code execution vulnerability in Windows App Client for Windows Desktop. Use after free in Windows Remote Desktop allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 7.5.

[*CVE-2026-122208*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122208) is a remote code execution vulnerability in Windows App Client for Windows Desktop. Heap-based buffer overflow in Windows Remote Desktop allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-129196*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129196) is a remote code execution vulnerability in Windows App Client for Windows Desktop. Heap-based buffer overflow in Windows App Client for Windows Desktop allows an unauthorized attacker to execute code over a network. Microsoft lists Integer Underflow (Wrap or Wraparound). It has a CVSS base score of 7.5.

Microsoft identified vulnerabilities in Windows Routing and Remote Access Service (RRAS): [*CVE-2026-122199*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122199) and [*CVE-2026-125602*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125602).

[*CVE-2026-122199*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122199) is a Remote Code Execution vulnerability in Windows Routing and Remote Access Service (RRAS) which allows attacker to gain an unauthorized access to victim's machine. Microsoft lists Use After Free. It has a CVSS base score of 8.1.

[*CVE-2026-125602*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125602) is a Remote Code Execution vulnerability in Windows Routing and Remote Access Service (RRAS) which allows attacker to gain an unauthorized access to victim's machine. Microsoft lists Use After Free. It has a CVSS base score of 8.1.

[*CVE-2026-129198*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-129198) is an elevation of privilege vulnerability in Windows Connected User Experiences and Telemetry. Use after free in Windows Connected User Experiences and Telemetry allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

[*CVE-2026-128287*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128287) is an elevation of privilege vulnerability in Windows SymCrypt. Heap-based buffer overflow in Windows SymCrypt allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.8.

Microsoft identified vulnerabilities in Windows Imaging Component: [*CVE-2026-126515*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126515), [*CVE-2026-141670*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141670) and [*CVE-2026-141666*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141666).

[*CVE-2026-126515*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-126515) is a remote code execution vulnerability in Windows Imaging Component. Use after free in Windows Imaging Component allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-141670*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141670) is a remote code execution vulnerability in Windows Imaging Component. Heap-based buffer overflow in Windows Imaging Component allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.8.

[*CVE-2026-141666*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-141666) is a remote code execution vulnerability in Windows Imaging Component. Heap-based buffer overflow in Windows Imaging Component allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-130297*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130297) is a remote code execution vulnerability in Windows TCP/IP. Heap-based buffer overflow in Windows TCP/IP allows an authorized attacker to execute code locally. Microsoft lists Access of Resource Using Incompatible Type ('Type Confusion'). It has a CVSS base score of 7.5.

[*CVE-2026-145700*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145700) is a remote code execution vulnerability in Microsoft Intune. Heap-based buffer overflow in Microsoft Intune allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-130298*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130298) is an elevation of privilege vulnerability in Windows Network Address Translation (NAT). Use after free in Windows Network Address Translation (NAT) allows an authorized attacker to elevate privileges over an adjacent network. It has a CVSS base score of 7.6.

[*CVE-2026-145328*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145328) is an elevation of privilege vulnerability in Windows Secure Kernel Mode. Heap-based buffer overflow in Windows Secure Kernel Mode allows an authorized attacker to elevate privileges locally. It has a CVSS base score of 7.5.

Microsoft identified vulnerabilities in Microsoft QUIC: [*CVE-2026-135352*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-135352) and [*CVE-2026-139922*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-139922).

[*CVE-2026-135352*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-135352) is a remote code execution vulnerability in Microsoft QUIC. Use after free in Microsoft QUIC allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 9.8.

[*CVE-2026-139922*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-139922) is a remote code execution vulnerability in Microsoft QUIC. Use after free in Microsoft QUIC allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 8.1.

Other critical vulnerabilities

[*CVE-2026-133300*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-133300) is a remote code execution vulnerability in Azure Center for SAP Solutions. Incorrect authorization in Azure Center for SAP Solutions allows an unauthorized attacker to execute code over a network. It has a CVSS base score of 10.0.

[*CVE-2026-69515*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-69515) is an elevation of privilege vulnerability in Azure Portal. Improper input validation in Azure Portal allows an authorized attacker to elevate privileges over a network. It has a CVSS base score of 6.8.

Talos would also like to highlight the following "important" vulnerabilities as Microsoft has determined that their exploitation is "more likely:"

[*CVE-2026-125494*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125494): Windows AppX Deployment Service Elevation of Privilege Vulnerability

[*CVE-2026-128000*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128000): Windows Kernel Elevation of Privilege Vulnerability

[*CVE-2026-122514*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122514): Windows Kernel Elevation of Privilege Vulnerability

[*CVE-2026-122819*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122819): Servicing Stack Updates Elevation of Privilege Vulnerability

[*CVE-2026-122904*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122904): HTTP.sys Information Disclosure Vulnerability

[*CVE-2026-125152*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125152): Windows CoreShell Elevation of Privilege Vulnerability

[*CVE-2026-125524*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125524): Microsoft OneDrive Elevation of Privilege Vulnerability

[*CVE-2026-127936*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-127936): Windows NTFS Elevation of Privilege Vulnerability

[*CVE-2026-127956*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-127956): Windows TCP/IP Elevation of Privilege Vulnerability

[*CVE-2026-130243*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-130243): Microsoft Authenticator Elevation of Privilege Vulnerability

[*CVE-2026-122920*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122920): Windows Kernel Elevation of Privilege Vulnerability

[*CVE-2026-136582*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-136582): Windows Installer Elevation of Privilege Vulnerability

[*CVE-2026-122916*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122916): Windows Narrator Elevation of Privilege Vulnerability

[*CVE-2026-122849*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122849): Windows Kernel Elevation of Privilege Vulnerability

[*CVE-2026-122284*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-122284): Windows Update Stack Elevation of Privilege Vulnerability

[*CVE-2026-137217*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-137217): Servicing Stack Updates Elevation of Privilege Vulnerability

[*CVE-2026-128276*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-128276): Servicing Stack Updates Elevation of Privilege Vulnerability

[*CVE-2026-125557*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125557): Windows Installer Elevation of Privilege Vulnerability

[*CVE-2026-125526*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125526): Windows Shell Elevation of Privilege Vulnerability

[*CVE-2026-144365*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144365): Windows Hyper-V Information Disclosure Vulnerability

[*CVE-2026-144366*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-144366): Windows Hyper-V Information Disclosure Vulnerability

[*CVE-2026-145321*](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-145321): Windows WinHTTP Spoofing Vulnerability

A complete list of all the other vulnerabilities Microsoft disclosed this month is available on its [*update page*](https://msrc.microsoft.com/update-guide/).

In response to these vulnerability disclosures, Talos is releasing a new Snort ruleset that detects attempts to exploit some of them. Please note that additional rules may be released at a future date, and current rules are subject to change pending additional information. Cisco Secure Firewall customers should use the latest update to their ruleset by updating their SRU. Open-source Snort Subscriber Ruleset customers can stay up to date by downloading the latest rule pack available for purchase on [*Snort.org*](https://www.snort.org/).

Snort 2 rule coverage: 1:67552 - 1:67580

Snort 3 rule coverage: 1:301764 - 1:301777
