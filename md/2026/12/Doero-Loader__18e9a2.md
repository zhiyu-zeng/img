---
title: Doero Loader
source: https://research.openanalysis.net/doero/loader/amadey/vidar/2026/12/30/doero-loader.html
source_host: research.openanalysis.net
clip_date: 2026-12-31T07:55:43+08:00
trace_id: 5580c28b-8737-4da4-8af1-4974c30bde1f
content_hash: bea210b6462162a6f1842a78381f91def278deeb17fd8a478a3b647a066bab77
status: synced
tags: []
series: null
feed_source: OALabs·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44675244-d011-815b-a967-eeff19edca4e
ioc:
  cves: []
  cwes: []
  hashes:
    - 06f806cbac880a3da0bdc8ede66a3b6d9b5b4f07e60569a5fc715576fb98f88b
    - 186381e2dbb46e53a3c1be732c454b04c64fdba23889911f2fbd6d35dab1577c
    - 19262739450ccb7668d2fb239b15cd457c847f168db38b1c0f9f3da39e861247
    - 298604c42121409272567e333eaf2de261248a693716838085b043de61c56228
    - 2a0ea1c95ae36ee55a4fec1625b43a9e896930512c735d283298684c4f0b1719
    - 3ce5f16266e37228f4129bd106138426253d3536423854005a0863517fda0bd9
    - 43e39d41bdc739884109b2f0c3937a563cd51cbd16c80afd681249fff6381c76
    - 7ffa42b7cf133813e203e3d566f46461e9ea753652580609bcb139fc067a80c7
    - 80ab87794b266e5c34ab40bf218cf729c2aabce29bf41552eddcadccd49c7066
    - 88485e16e2b47fdee1d395c2b926e5b266a586fc9799ce9d40a296618476e5e7
    - aeeac56ee2f75fe5bbbe4a936dd942d7b6d153a4c1491175e81a847a03c941dc
    - d4fc0a8feac9a865073fe089e2016609e9b7456bf022ebf7efbc4ef769c95b7c
    - dbc0d7546b385d189e70be289d0b101516a790d5a1c7380bbe35193d4fe28aee
    - ede09f7f83255213c10483f2a03f4d2747c769033366b355e392d61e2b2b47b6
    - f01eaa0d8abd8932d6ffbaf997c9db7dda27dbdc51bb8868f354527cb2bec978
    - f99df05ab98bebe3616cf3ae40df37f660d10504ce49628b3bd74b0074812b2a
  domains:
    - launch-individual.club
    - prostyshkatest.live
  tools: []
  techniques: []
---

## Overview

Doero Loader is a small x64 C++ program that asks its server for a list of programs, downloads them and starts them. The list is filtered by country, which fits a pay-per-install service. We found no public reporting on it as of 2026-12-30.

On 2026-12-30, the server was online and delivered four programs, among them Warden Stealer.

### Name

The samples hold no name. We named the loader after one of its request paths, `/doero?param=`.

## Samples

| SHA256 | Component | Build ID |
| --- | --- | --- |
| `06f806cbac880a3da0bdc8ede66a3b6d9b5b4f07e60569a5fc715576fb98f88b` | Packed loader | `MCNzId6nj4gWFmIiPE9X` |
| `3ce5f16266e37228f4129bd106138426253d3536423854005a0863517fda0bd9` | Loader, unpacked | `MCNzId6nj4gWFmIiPE9X` |
| `88485e16e2b47fdee1d395c2b926e5b266a586fc9799ce9d40a296618476e5e7` | Packed loader | `p1GxsEI9RBtHv5as1Dmw` |
| `19262739450ccb7668d2fb239b15cd457c847f168db38b1c0f9f3da39e861247` | Loader, unpacked | `p1GxsEI9RBtHv5as1Dmw` |
| `43e39d41bdc739884109b2f0c3937a563cd51cbd16c80afd681249fff6381c76` | Packed loader | `aptdyGvc6qbn0hloFE6d` |
| `186381e2dbb46e53a3c1be732c454b04c64fdba23889911f2fbd6d35dab1577c` | Loader, unpacked | `aptdyGvc6qbn0hloFE6d` |
| `aeeac56ee2f75fe5bbbe4a936dd942d7b6d153a4c1491175e81a847a03c941dc` | Packed loader | `GgiMBWhcDGtoRZ62Wrl1` |
| `7ffa42b7cf133813e203e3d566f46461e9ea753652580609bcb139fc067a80c7` | Loader, unpacked | `GgiMBWhcDGtoRZ62Wrl1` |
| `ede09f7f83255213c10483f2a03f4d2747c769033366b355e392d61e2b2b47b6` | Loader | `JXGWwd2Nmlp691SHhIIS` |
| `298604c42121409272567e333eaf2de261248a693716838085b043de61c56228` | Loader | `uwnCyi3noMJXk1ERG0aq` |

The four unpacked files were compiled on 2026-12-21 and have the same code. Only the build ID and the server are different.

The last two files are older. They were compiled on 2026-05-24, are not packed and use a third server. The first of them was uploaded to UnpacMe on 2026-06-09. They use the same request paths, XOR key and download folder.

The packed files are written in Go and have self-signed certificates with the names "Frost Motion", "Granite Systems" and "Apex Vector Industries". The certificates are fake: no certificate authority checked these names.

Intelligence from our partners at the [Loader Insight Agency](https://loaderinsight.agency/) (LIA) shows that the first packed file was [delivered by Amadey and Vidar](https://loaderinsight.agency/?p=payload_view&hash=06f806cbac880a3da0bdc8ede66a3b6d9b5b4f07e60569a5fc715576fb98f88b) on 2026-12-30.

## Analysis

### Config

The config is two plain text strings: the build ID and a comma-separated list of servers. The server field is 100 characters long and is filled up with the letter `Q`, which the loader removes. This lets the operator change the server without compiling the loader again.

### C2

The loader sends two requests to each server, until both are answered. It tries the list up to five times.

```
http://<server>/list?param=<build ID>
http://<server>/doero?param=<build ID>
```

Both answers are JSON, XORed with `0x1b`. They have the same format:

| Field | Meaning |
| --- | --- |
| `list` | The programs |
| `u` | Download URL |
| `t` | URL to request after the program was started, probably to count installs |
| `i` | Install only in these countries |
| `e` | Do not install in these countries |
| `w` | Weight |
| `g` | URL to request at the end, probably to count installs. Read from the `/list` answer only |

The country comes from `api.myip.com`.

The loader first takes the `/doero` list, picks one program that is allowed in the country, at random by weight, and starts it. If that does not work, it starts every allowed program in the `/list` answer.

### Installed programs

On 2026-12-30, `/list` returned the same four programs for all four December build IDs, without a country filter. `/doero` returned an empty list. Only `g` was different for each build. The build IDs from May 2026 got empty lists.

| File | SHA256 | Program |
| --- | --- | --- |
| `bundle.exe` | `2a0ea1c95ae36ee55a4fec1625b43a9e896930512c735d283298684c4f0b1719` | Warden Stealer, C2 `dynastin[.]mom` |
| `install1.exe` | `80ab87794b266e5c34ab40bf218cf729c2aabce29bf41552eddcadccd49c7066` | AvisLoader, controlled over the Tox peer-to-peer network |
| `rrras.exe` | `f99df05ab98bebe3616cf3ae40df37f660d10504ce49628b3bd74b0074812b2a` | A downloader that adds Microsoft Defender exclusions and installs [WalletsAll Stealer](https://research.openanalysis.net/walletsall/stealer/clipper/keylogger/2026/12/30/walletsall-stealer.html) |
| `ggqqmmiixx.exe` | `d4fc0a8feac9a865073fe089e2016609e9b7456bf022ebf7efbc4ef769c95b7c` | A downloader that runs a PowerShell script, which installs [ValetiStealer](https://research.openanalysis.net/valetistealer/stealer/clickfix/2026/12/30/valetistealer.html) |

The PDB path of `rrras.exe` is `C:\Users\danar\source\repos\stuchi\x64\Release\stuchi.pdb`. We found [118 more files from this developer](https://research.openanalysis.net/danar/coach/downloader/loader/clipper/ransomware/2026/12/30/danar.html).

### AvisLoader

`install1.exe` is a new version of AvisLoader, which [Varonis described in September 2026](https://www.varonis.com/blog/meet-avisloader-a-windows-loader-built-to-outlast-a-takedown). It has no C2 server. The operator is a Tox contact, and the loader reaches this contact through public Tox nodes. It can run commands, manage files, download programs and inject them into other processes.

The strings are encrypted with AES, with one key for each string. This build uses its own AES tables instead of the standard ones. The config holds the version `v1.3.2`, the build name `install1` and the Tox ID of the operator.

Two builds of version `v1.1` from September 2026 have the same Tox ID, so they belong to the same operator:

| SHA256 | Build name | Delivered by (LIA) |
| --- | --- | --- |
| `f01eaa0d8abd8932d6ffbaf997c9db7dda27dbdc51bb8868f354527cb2bec978` | `build-01` | [Vidar](https://loaderinsight.agency/?p=payload_view&hash=f01eaa0d8abd8932d6ffbaf997c9db7dda27dbdc51bb8868f354527cb2bec978) |
| `dbc0d7546b385d189e70be289d0b101516a790d5a1c7380bbe35193d4fe28aee` | `build-05` | [Amadey](https://loaderinsight.agency/?p=payload_view&hash=dbc0d7546b385d189e70be289d0b101516a790d5a1c7380bbe35193d4fe28aee) |

### Download server

The server `31.76.87[.]109` shows the content of its folders. Next to the four programs, it had 21 more EXE files:

| Files | Program |
| --- | --- |
| 12  | Warden Stealer |
| 4   | Remus |
| 4   | Doero Loader, the four packed files in this post |
| 1   | `javaw.exe` from OpenJDK, not malicious |

### Downloads

Programs are saved in the folder `Screenshot album` in the user's Documents folder, with a random name of 24 characters and the extension `.exe`.

Two digits in the download URL change how the file is saved:

| Digit in the URL | Effect |
| --- | --- |
| `7` | The icon of the program is replaced with a random `.ico` file found on the machine |
| `9` | The file is inflated. The loader adds random pieces of the `.exe` and `.dll` files in `System32` and `Program Files`, about 35 MB, and then 750 to 900 MB of zero bytes |

Both make each copy of the file different, and many security products do not scan files of this size.

## IOCs

### Network

| Indicator | Description |
| --- | --- |
| `ivnora[.]website` | C2  |
| `uvnexo[.]website` | C2  |
| `neuralpulsecore5[.]sbs` | C2 of the May 2026 builds |
| `94.183.224[.]11` | Address of both December C2 domains |
| `hxxp://62.60.226[.]140/files/unique3/file.exe` | Loader download |
| `hxxp://31.76.87[.]109/files/` | Download server |
| `95.85.239[.]146:3000` | Requested at the end, probably to count installs |
| `dynastin[.]mom` | C2 of Warden Stealer |
| `B7FEA12F31037C9038CC56E4FA83BD63BC01DBF1598631A2AD9852EA3BB9E06902279837C3EC` | Tox ID of the AvisLoader operator |
| `hxxp://62.60.226[.]140/files/logn/rop.exe` | AvisLoader download, September 2026 |
| `hxxp://91.92.242[.]236/files-129312398/files/file_2a246d5665a195b1.exe` | AvisLoader download, September 2026 |
| `hxxps://launch-individual[.]club/inittochka` | PowerShell script of `ggqqmmiixx.exe` |
| `hxxp://185.166.152[.]139:5001/pill.exe` | Download of `rrras.exe` |
| `hxxps://prostyshkatest[.]live/download/6b0kkXX6/pill.exe` | Download of `rrras.exe` |

### Host

| Indicator | Description |
| --- | --- |
| `Documents\Screenshot album\` | Download folder |
| `Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.38` | User agent |
| `Global\AvisLdr` | Mutex of AvisLoader |
