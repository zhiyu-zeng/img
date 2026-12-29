---
title: EmbedHealth
source: https://research.openanalysis.net/embedhealth/viewbot/bot/dotnet/amadey/2026/12/28/embedhealth.html
source_host: research.openanalysis.net
clip_date: 2026-12-29T13:31:05+08:00
trace_id: 44c4f4fc-7e09-4f75-b6e0-2318eed1d403
content_hash: c8825c4590958f65d8c7a2df18673eb9606783b8e69a9beeca4d2e991e1a7d32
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
notion_page_id: 44575244-d011-81a4-a5c9-ec3d135f0680
ioc:
  cves: []
  cwes: []
  hashes:
    - 192725e0c2fb97926aa6a926a0f2057b74dcb3e4cfd0a1f58fe0a0f199fb0403
    - 2887fd41bd5c87b945b02a4bf76038cf
    - 2a48fb6c0b6c17c353539495618cb674cbd0ef99a6eee0995edd875b9319d220
    - 3ff2518b6d4f187f688bbfd07697ed951e51e184fff5ec829a42862e24d55540
    - 4988bce8f555c18bed84659c87dcd00461c62537c3fd752ecc9ff3947eb9b562
    - 6380dd145845864eace231b5fe1eca21d10bae377f7093eab284f9f40bc090fc
    - 64a6755891cc2e4f027b410c0804e1c4de4b24e4389541358cf84e56274b9610
    - b85e46c5d1ce3cbba160129822211da52384222f63d694ec6f37d6af18c668b5
    - bc7462c7ddd2602eaa268154aff8a4765bc76e89574a8107ccd2c9fe83820a87
    - c54b9bdc27d082cd95fe137c942841f2948c1d75f0827fa1aa52b1a35f73e015
    - e7757058fe8526b2bd73d5d361608036e37a456b
    - fd584d2624f3732a330c46101bb967b9f3949d323001e44f7a01b4de363ddc85
  domains: []
  tools: []
  techniques: []
---

## Overview

EmbedHealth is a Windows bot that opens Kick.com streams in hidden player windows on infected machines. Builds first seen in August 2026 add a watchdog, a SYSTEM service that repairs the bot, and an installer that gives the operator a remote shell. We found no public reporting on it as of 2026-12-28.

The malware is written in.NET 8 and its log messages are partly in Turkish. All ten builds use the same C2 address and the same self-signed certificate.

The player is absent from all ten builds, so our description of it comes from the Agent code that controls it.

### Name

EmbedHealth is the developer's own name for the project. Six of the ten builds still contain the PDB path from the machine they were compiled on, and all six paths sit under an `EmbedHealth` project folder:

| Builds | PDB path |
| --- | --- |
| Agent 2.7.2.4 (both) | `C:\Users\denem\Desktop\EmbedHealth-SigningLab\source\update-bridge\bin\Release\net8.0\win-x64\native\EmbedHealth.Agent.pdb` |
| Seed 2.9.7 | `C:\Users\denem\Desktop\EmbedHealth-SigningLab\builds\EmbedHealth-2.9.7-FINAL-20260805T013513Z\work-release\seed-installer\bin\Release\net8.0-windows10.0.19041.0\win-x64\native\EmbedHealth.Seed.pdb` |
| Bootstrap (all three) | `C:\Users\denem\Desktop\EmbedHealth\newpc-bootstrap\obj\Release\net8.0\win-x64\EmbedHealth.Bootstrap.pdb` |

The other four builds use the same name in their namespaces, file names and signing certificate. The paths also show:

-   **One Windows account.** All six builds were compiled under the username `denem`. This looks like a shortened form of `deneme`, Turkish for "test", which fits the Turkish log messages.
-   **Internal component names.** Agent 2.7.2.4 is `update-bridge`, Seed is `seed-installer` and Bootstrap is `newpc-bootstrap`. By default, the cohort ID that Bootstrap sends to the C2 also starts with `newpc-`.
-   **Build date.** The Seed folder is stamped 2026-08-05 01:35 UTC. Amadey was delivering that build the same day.

### Components

| Component | Role |
| --- | --- |
| Agent | Installs the bot, takes tasks from the C2 and controls the hidden players |
| Supervisor | Restarts the Agent and reports crashes and security events |
| Rescue | LocalSystem service that restores missing components |
| Seed | Installer that carries Rescue |
| Bootstrap | Downloads and repairs the Agent, and runs operator commands |

## Samples

| SHA256 | Component | Version | First seen by LIA |
| --- | --- | --- | --- |
| `4988bce8f555c18bed84659c87dcd00461c62537c3fd752ecc9ff3947eb9b562` | Agent | 2.3.1 | [2026-08-01](https://loaderinsight.agency/?p=payload_view&hash=4988bce8f555c18bed84659c87dcd00461c62537c3fd752ecc9ff3947eb9b562) |
| `192725e0c2fb97926aa6a926a0f2057b74dcb3e4cfd0a1f58fe0a0f199fb0403` | Agent (NativeAOT, UPX) | 2.7.2.4 | [2026-08-03](https://loaderinsight.agency/?p=payload_view&hash=192725e0c2fb97926aa6a926a0f2057b74dcb3e4cfd0a1f58fe0a0f199fb0403) |
| `bc7462c7ddd2602eaa268154aff8a4765bc76e89574a8107ccd2c9fe83820a87` | Agent (NativeAOT, UPX) | 2.7.2.4 | [2026-08-03](https://loaderinsight.agency/?p=payload_view&hash=bc7462c7ddd2602eaa268154aff8a4765bc76e89574a8107ccd2c9fe83820a87) |
| `c54b9bdc27d082cd95fe137c942841f2948c1d75f0827fa1aa52b1a35f73e015` | Agent | 2.7.7 | [2026-08-03](https://loaderinsight.agency/?p=payload_view&hash=c54b9bdc27d082cd95fe137c942841f2948c1d75f0827fa1aa52b1a35f73e015) |
| `2a48fb6c0b6c17c353539495618cb674cbd0ef99a6eee0995edd875b9319d220` | Agent | 2.7.10 | [2026-08-05](https://loaderinsight.agency/?p=payload_view&hash=2a48fb6c0b6c17c353539495618cb674cbd0ef99a6eee0995edd875b9319d220) |
| `b85e46c5d1ce3cbba160129822211da52384222f63d694ec6f37d6af18c668b5` | Agent | 2.7.12 | [2026-08-04](https://loaderinsight.agency/?p=payload_view&hash=b85e46c5d1ce3cbba160129822211da52384222f63d694ec6f37d6af18c668b5) |
| `fd584d2624f3732a330c46101bb967b9f3949d323001e44f7a01b4de363ddc85` | Seed, carries Rescue 1.0.7 | 2.9.7 | [2026-08-05](https://loaderinsight.agency/?p=payload_view&hash=fd584d2624f3732a330c46101bb967b9f3949d323001e44f7a01b4de363ddc85) |
| `6380dd145845864eace231b5fe1eca21d10bae377f7093eab284f9f40bc090fc` | Bootstrap | 2.12.8 | [2026-08-08](https://loaderinsight.agency/?p=payload_view&hash=6380dd145845864eace231b5fe1eca21d10bae377f7093eab284f9f40bc090fc) |
| `64a6755891cc2e4f027b410c0804e1c4de4b24e4389541358cf84e56274b9610` | Bootstrap | 2.13.0 | [2026-08-08](https://loaderinsight.agency/?p=payload_view&hash=64a6755891cc2e4f027b410c0804e1c4de4b24e4389541358cf84e56274b9610) |
| `3ff2518b6d4f187f688bbfd07697ed951e51e184fff5ec829a42862e24d55540` | Bootstrap | 2.13.1 | [2026-08-09](https://loaderinsight.agency/?p=payload_view&hash=3ff2518b6d4f187f688bbfd07697ed951e51e184fff5ec829a42862e24d55540) |

The installers are 20 to 84 MB because most of them bundle the.NET runtime.

## Analysis

### Delivery

Intelligence from our partners at the [Loader Insight Agency](https://loaderinsight.agency/) (LIA) shows that all ten builds were delivered by [Amadey](https://loaderinsight.agency/?p=amadey) in August 2026. The oldest build, Agent 2.3.1, was [also delivered by GCleaner](https://loaderinsight.agency/?p=payload_view&hash=4988bce8f555c18bed84659c87dcd00461c62537c3fd752ecc9ff3947eb9b562). Each date in the Samples table links to the LIA record for that build.

The Amadey payload URLs follow this pattern:

```
http://91.92.242[.]236/files-129312398/files/file_<16 hex>.exe
```

### Agent

This section describes version 2.7.7. The Agent installs itself under `%LOCALAPPDATA%\EmbedHealth`, starts at logon through a scheduled task or a Run key, and adds its own signing certificate to the user's `TrustedPublisher` store.

It polls the C2 for a list of channels and runs up to five Electron players, each with a hidden window and its own browser profile. Kick channel links are rewritten to load the embedded player muted:

```
https://player.kick.com/<channel>?autoplay=true&muted=true
```

The C2 supplies a minimum and maximum for how long each player runs and for the delay before it restarts. The Agent picks random values in those ranges. It also queries Kick's channel API and reports the live viewer count back to the C2.

Updates come from the C2 and are checked against an RSA public key in the config. The Agent also reads the Defender and AppLocker event logs and reports what it finds, which tells the operator when a build is being blocked.

### Rescue

Rescue runs as the service `EmbedHealthRescue` under LocalSystem. It polls about once a minute for a signed manifest and restores the Agent and Supervisor if they are missing or their hashes do not match. Removing only the Agent leaves this service in place to restore it.

### Bootstrap

Bootstrap polls the C2 every 30 seconds and accepts these commands:

| Command | Action |
| --- | --- |
| `run-shell` | Runs a PowerShell or `cmd` command and returns the output |
| `reinstall-agent` | Downloads and installs the Agent again |
| `collect-logs` | Uploads recent Agent logs |
| `reboot` | Schedules a reboot |
| `self-terminate` | Removes some of its persistence and exits |

With `run-shell`, the operator can run any code as the logged-in user.

A class named `DefenderEvasion` deletes the Mark of the Web from the EXE. If the EXE was started from a folder such as Downloads, the Desktop or Temp, the class copies it to `%LOCALAPPDATA%\EmbedHealth\Bootstrap` and relaunches it from there. Bootstrap also sends the C2 the names and status of installed antivirus products.

Bootstrap 2.13.1 persists through a Run key, a VBS file in the Startup folder, a scheduled task and the `Load` registry value. It re-checks all four every five minutes. It also keeps spare copies of itself under names that look like system tools (see Host below). `self-terminate` leaves the `Load` value and the spare copies behind.

## IOCs

### Network

| Indicator | Notes |
| --- | --- |
| `186.240.144[.]82` | C2 for all builds, `https://<C2>/api` |
| `91.92.242[.]236` | Download server for all ten builds |
| `/files-129312398/files/file_<16 hex>.exe` | Amadey payload path on that server |
| `/api/bootstrap/pending-actions?probeId=` | Bootstrap command poll |
| `/api/bootstrap/command-result` | Bootstrap command output |
| `/api/rescue/recovery-manifest` | Rescue manifest poll |
| `Fleet-Agent/<version>` | Agent User-Agent, 2.7.7 and 2.7.10 (`EmbedHealth-Agent/2.0` in 2.3.1) |
| `EmbedHealth-Supervisor/1.0`, `EmbedHealth-Rescue/1.0`, `EmbedHealth-Bootstrap/<version>`, `EmbedHealth-Bootstrap-Daemon/<version>` | Other User-Agents |

### Host

| Artefact | Value |
| --- | --- |
| Install folder | `%LOCALAPPDATA%\EmbedHealth` |
| Service | `EmbedHealthRescue` |
| Scheduled tasks | `EmbedHealth Test Agent`, `EmbedHealth Bootstrap Daemon`, `EmbedHealth Recovery` |
| Run values (HKCU) | `EmbedHealth Test Agent`, `EmbedHealth-Bootstrap` |
| `Load` value | `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Windows`, points to `eh-winlogon-load.cmd` |
| Startup file | `EmbedHealth-Bootstrap.vbs` |
| Spare copy | `C:\Users\Public\EmbedHealth\bootstrap-cache.exe` |
| Spare copy | `%LOCALAPPDATA%\Microsoft\Diagnostics\HealthCheck\healthcheck.exe` |
| Spare copy | `%LOCALAPPDATA%\Packages\SystemHealth\svc-monitor.exe` |

### Certificate

| Field | Value |
| --- | --- |
| Subject | `CN=EmbedHealth Fleet Agent` (self-signed) |
| SHA1 | `e7757058fe8526b2bd73d5d361608036e37a456b` |
| Serial | `2887fd41bd5c87b945b02a4bf76038cf` |
