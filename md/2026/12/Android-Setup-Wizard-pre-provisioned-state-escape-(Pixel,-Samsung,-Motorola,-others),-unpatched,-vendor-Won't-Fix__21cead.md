---
title: Android Setup Wizard pre-provisioned state escape (Pixel, Samsung, Motorola, others), unpatched, vendor Won't Fix
source: https://seclists.org/fulldisclosure/2026/Dec/3
source_host: seclists.org
clip_date: 2026-12-07T08:58:54+08:00
trace_id: 74af277f-c1d0-4330-81ac-0fcf7f39ffb8
content_hash: 0bf1d8ad56dfa8379f335a5a9d28d1edda2515200944ca77c174a63acc9b1091
status: synced
tags:
  - 漏洞分析
  - Android安全
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: Android 全新或恢复出厂设备可在初始化配置前被交互式接管：三条相互独立的入口向量都能在设备处于未配置状态时打开浏览器、安装 APK、进入桌面，重启后应用仍会保留，界面正常回到 Welcome 界面，但会误导下一位使用者。Google 将报告评为 Moderate 并 Won't Fix，暂无 CVE。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42f75244-d011-81c8-a31e-da4d1192e27b
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Android 全新或恢复出厂设备可在初始化配置前被交互式接管：三条相互独立的入口向量都能在设备处于未配置状态时打开浏览器、安装 APK、进入桌面，重启后应用仍会保留，界面正常回到 Welcome 界面，但会误导下一位使用者。Google 将报告评为 Moderate 并 Won't Fix，暂无 CVE。
> 
> - **核心问题：** 设备处于 `user_setup_complete=0`、`device_provisioned=0` 状态时，仍能获得交互访问，且全过程无需 root、解锁 bootloader、ADB 或开发者选项。
> - **三条入口向量：** ① 扫描无效的 EMM 配置二维码，从注册失败页经"Help & feedback"和分享菜单进入 Chrome；② 通过"使用另一台设备设置"在配置前设置锁屏，再经快捷设置进入桌面；③ 使用被 PUK 锁定的 SIM 卡时，配置过程中出现锁屏，结果相同。
> - **实测影响：** 在封条完好或二手转售的设备上预置应用并藏入 Private Space 或工作资料；无需解锁 bootloader 即可持久绕过运营商锁定；在已锁 FRP 的 FRP 设备上实现部分绕过；配置前进入维修模式。
> - **影响范围：** 在 Android 14–17 上测试了 Pixel、三星（One UI 7/8）、摩托罗拉、TCL、一加、索尼、Nothing、Oppo；向量 1 位于共享配置代码中，在所有提供二维码注册的设备上复现，2026 年 11 月在零售版 Pixel 11 Pro Fold 与 Galaxy Z Fold 8 上仍可复现。
> - **处置与缓解：** 2025-07 至 2026-11 期间，多条 VRP 报告分别以 Duplicate、Won't Fix（NSBC/Infeasible）关闭；建议无论设备是否开封，首次使用前均自行恢复出厂设置，并且不要把停在 Welcome 界面的设备视为干净。

## Full Disclosure mailing list archives

## Android Setup Wizard pre-provisioned state escape (Pixel, Samsung, Motorola, others), unpatched, vendor Won't Fix

* * *

*From*: Major Johnson <majorjayyy1 () gmail com>  
*Date*: Thu, 26 Nov 2026 09:31:03 -0800  

* * *

```sql
Hi all,

I'm publishing research on escaping the Android Setup Wizard (OOBE) before
a device is provisioned. Google closed my report as Won't Fix, and current
retail devices are still affected.

Summary
On a new or factory-reset device, three independent entry vectors leave the
device in a pre-provisioned state (user_setup_complete=0,
device_provisioned=0) with interactive access. From there, APKs can be
installed and run, permissions granted, and the launcher reached. The apps
survive a reboot, and the device returns to a normal-looking Welcome screen
with no warning to the next user. No root, bootloader unlock, ADB or
developer options are needed.

Entry vectors
1. Invalid EMM provisioning QR code: the enrollment failure page leads
through Help & feedback and the share sheet to Chrome.
2. "Set up using another device": a lock screen can be set before
provisioning, giving Quick Settings and then the launcher.
3. PUK-locked SIM: the lock screen appears during setup, with the same
result.

Demonstrated impact
- Apps implanted before setup on sealed or resold devices, hidden in
Private Space or a work profile
- Persistent carrier-lock circumvention without unlocking the bootloader
- Partial FRP bypass on an FRP-locked device
- Repair Mode access before setup

Affected (tested)
Google Pixel, Samsung (One UI 7 and 8), Motorola, TCL, OnePlus, Sony,
Nothing and Oppo, Android 14 through 17. Vector 1 sits in shared
provisioning code and reproduced on every device I tested that offers QR
enrollment. It last reproduced in November 2026 on a retail Pixel 11 Pro
Fold and Galaxy Z Fold 8.

Timeline
2025-07-29 Vector 1 reported to Google Android VRP (434909818)
2025-08-13 Vector 2 reported (438558569), later closed as Duplicate
2025-08-19 Vector 3 reported (439921166), closed Won't Fix (NSBC)
2025-09-15 Combined report filed (444763720), closed as Duplicate
2026-11-25 434909818 rated Moderate, closed Won't Fix (Infeasible). I told
Google I would publish.
2026-11-26 Public disclosure

No CVE has been assigned.

Mitigation
Factory-reset any new, used or refurbished device yourself before first
use, even if it arrives sealed. An app installed before setup survives a
reboot but not a factory reset. Resellers and IT teams shouldn't treat a
device sitting at the Welcome screen as proof that it's clean.

The full write-up, with reproduction steps, QR payloads, tested builds and
the vendor correspondence, is here:
https://github.com/Majorjayyy1/android-preprovision-escape

Major Johnson IV
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

```
