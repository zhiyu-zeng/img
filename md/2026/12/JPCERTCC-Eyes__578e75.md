---
title: JPCERT/CC Eyes
source: https://blogs.jpcert.or.jp/en/2026/12/kimsuky.html
source_host: blogs.jpcert.or.jp
clip_date: 2026-12-09T04:28:14+08:00
trace_id: fe426752-8151-4cc3-b163-dd92958e294e
content_hash: 1736877197eb7aee7150521aff98913ee3286759260899e3eb90fa2d05c89460
status: synced
tags: []
series: null
feed_source: JPCERT/CC Blog EN
ai_summary: null
ai_summary_style: null
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43075244-d011-817d-951a-c6398ee9047b
ioc:
  cves: []
  cwes: []
  hashes:
    - 0f40af41fed8afa2cdf929137feda6adc693d1a7c48cd44396bde3a3130e46a8
    - 322353355ad6d3adfc486ad268a630a6d160882c0ab2e76ea35a3907d4fab513
    - 39479e33254781c0716f4a205676986d8c6242fa6e7846d31a8f3b75ea4f365a
    - 4b0ce33807da81f69dccb8d4c58456d3990b9fa5ee7c9a5c617e9880883c6d41
    - 50e2e8c73fb0329ac0ce26796fadff7d0270e419680ead7b66a729bc4ae36e11
    - 6502bf0b73202c633b82513e13fa9654f8c5ac14a3b20aced73aaa437175b653
    - 71a926da2998ea4052aafaf5a933858b193eae21c7a1d705ad4c233a827a1e39
    - 72676932ca5fb1bfdf74b265479d16be53adb5f0a7e5798916da48c9fa2653a3
    - 7964a27511ee4d0c4ffe1921f59e9129be31caddef21bf0aa37d004c64936b2c
    - 7da540e25c30aa36d1c5187547c9c7b1cfd44f8c1aa09d1db6816b3f45167a5b
    - 9dd4fee647b62d02ade742ee453f80d6ea8fadbbcdcb56991e332f417960c98e
    - b9ad79eaf7a4133f95f24c3b9d976c72f34264dc5c99030f0e57992cb5621f78
    - fc2d46b472354eeae5fa0731355b22e7a3e13b1bcaccf3a1af0b892e7b6950c3
  domains: []
  tools: []
  techniques: []
---

In October 2026, JPCERT/CC observed attacks by a threat group known as Kimsuky targeting organizations in Japan. This article examines the details of these attacks.

## Attack overview

In the observed attacks, spear-phishing emails with spoofed sender information were sent to the targets. The emails included a link to a cloud storage service hosting a compressed archive.

Extracting the downloaded archive revealed a shortcut (LNK) file with a PDF icon. Executing this shortcut file leads to malware infection. Figure 1 illustrates the subsequent infection process.

![flow](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4e58486f7044f6e1.png)

`Figure 1: Infection process after the shortcut file is executed`

The following section describes each stage of this process.

## Infection process

Once the shortcut file is executed, a VBS file is downloaded from an external source and run via cmd.exe. Figure 2 shows this VBS file.

![downloader1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb63bf1c75f8b3ef.png)

`Figure 2: Downloaded VBS file`

This VBS file then retrieves a bat file from an external source and executes it. Figure 3 shows the downloaded bat file.

![downloader2](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3a2d1a5fb7c1a381.png)

`Figure 3: Downloaded bat file`

The bat file downloads and displays a PDF as a decoy document. It then copies the VBS file to the Startup folder so that it runs automatically.

Once configured to run automatically, the VBS file periodically downloads and executes a bat file from an external source. The contents of this periodically downloaded bat file are changed only at specific times. When modified, the bat file begins downloading files from a new location. Figure 4 shows the modified batch file.

![downloader3](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d8a30c0df6c28f2.png)

`Figure 4: Modified bat file`

The modified bat file downloads and executes another bat file, shown in Figure 5.

![downloader4](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/50585cafb21fb74e.png)

`Figure 5: Newly downloaded bat file`

When executed, this bat file downloads six files. It then loads bimage.vmd (Figure 6) as an XML configuration file for Task Scheduler. This registers a task to run the VBS file shown in Figure 7, which was downloaded at the same time.

![xml](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/07e931dec658e567.png)

`Figure 6: Excerpt from the XML configuration file for Task Scheduler`

![an\_vbs](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a8363cc7b367b925.png)

`Figure 7: VBS file registered as a scheduled task`

When the scheduled task runs, the VBS file executes a PowerShell script placed on the system. The PowerShell script then launches AnyDesk, allowing the attacker to control the system remotely. Figure 8 shows the PowerShell script executed by the scheduled VBS file.

![an\_ps1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2939b3cfe123c6a3.png)

`Figure 8: Excerpt from the PowerShell script executed by the scheduled VBS file`

## Related attacks

Attacks using similar TTPs have also been reported in South Korea \[1\]. In addition to shortcut files such as the one described here, documents containing suspicious embedded objects have been reported as an initial compromise vector in attacks that use AnyDesk for remote control \[2\]. Because attackers abuse various file formats, users should remain cautious when opening suspicious files.

## In closing

Kimsuky has been observed abusing remote access tools in attacks targeting organizations in Japan. Recent reports describe the abuse of Chrome Remote Desktop as well as AnyDesk, the tool discussed in this article \[1\]. As attacks involving the abuse of remote access tools may continue to occur, users should remain alert to such threats.

## References

\[1\]ENKI：동북아시아를 노리는 Kimsuky의 원격 제어 도구 악용 공격 분석  
https://www.enki.co.kr/jp/media-center/blog/inside-kimsuky-s-abuse-of-legitimate-remote-control-tools-across-northeast-asia

\[2\]AhnLab：論文ファイルに偽装したマルウェアの配布に注意(Kimsuky グループ)  
https://asec.ahnlab.com/jp/88519/

## Appendix A：IoC Network

-   103.65.234\[.\]235
-   103.77.242\[.\]187
-   13.140.166\[.\]117
-   160.187.147\[.\]119
-   85.155.224\[.\]121
-   124.46.130\[.\]180
-   https\[:\]//api.github\[.\]com/repos/bormanye/chseirfkks/
-   https\[:\]//api.github\[.\]com/repos/pcy55/asai/
-   https\[:\]//github\[.\]com/bormanye/chseirfkks/
-   https\[:\]//gitlab\[.\]com/kickball12/bahubali/

## Appendix B：IoC File

| Content | Filename | Hash（SHA256） |
| --- | --- | --- |
| Malicious ZIP | 米中首脳会談への日本側の錯乱症.zip | 6502bf0b73202c633b82513e13fa9654f8c5ac14a3b20aced73aaa437175b653 |
| Malicious LNK | 米中首脳会談への日本側の錯乱症.lnk | 39479e33254781c0716f4a205676986d8c6242fa6e7846d31a8f3b75ea4f365a |
| Downloader1 | project.vbe | 322353355ad6d3adfc486ad268a630a6d160882c0ab2e76ea35a3907d4fab513 |
| Downloader2 | tmp.bat | fc2d46b472354eeae5fa0731355b22e7a3e13b1bcaccf3a1af0b892e7b6950c3 |
| Downloader2 | tmp.bat | 72676932ca5fb1bfdf74b265479d16be53adb5f0a7e5798916da48c9fa2653a3 |
| Downloader3 | tmp.bat | 71a926da2998ea4052aafaf5a933858b193eae21c7a1d705ad4c233a827a1e39 |
| Downloader4 | any.bat | 7da540e25c30aa36d1c5187547c9c7b1cfd44f8c1aa09d1db6816b3f45167a5b |
| Loader Script | default_an.vbs | 4b0ce33807da81f69dccb8d4c58456d3990b9fa5ee7c9a5c617e9880883c6d41 |
| Loader Script | default_an.ps1 | 9dd4fee647b62d02ade742ee453f80d6ea8fadbbcdcb56991e332f417960c98e |
| Schtasks Config | bimage.vmd | 50e2e8c73fb0329ac0ce26796fadff7d0270e419680ead7b66a729bc4ae36e11 |
| AnyDesk Config | service.conf | 7964a27511ee4d0c4ffe1921f59e9129be31caddef21bf0aa37d004c64936b2c |
| AnyDesk Config | system.conf | 0f40af41fed8afa2cdf929137feda6adc693d1a7c48cd44396bde3a3130e46a8 |
| AnyDesk（※） | default_an.exe | b9ad79eaf7a4133f95f24c3b9d976c72f34264dc5c99030f0e57992cb5621f78 |

※Note: AnyDesk is remote access software developed by AnyDesk Software GmbH.
