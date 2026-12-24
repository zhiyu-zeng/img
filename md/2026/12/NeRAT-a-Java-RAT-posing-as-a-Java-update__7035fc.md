---
title: "NeRAT: a Java RAT posing as a Java update"
source: https://rogueauthority.org/java-rat-rdp-spread-nerat
source_host: rogueauthority.org
clip_date: 2026-12-24T10:51:31+08:00
trace_id: 37e627cb-5e5d-4776-b4c4-98218cd46f1d
content_hash: 0c2dcc7a52e94d2ce71f17b6e8ed1f60f5b1e52854497eb3f1e94aa360816323
status: synced
tags: []
series: null
feed_source: Rogue Authority·恶意软件分析
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44075244-d011-81f4-9a7b-ee634616793d
ioc:
  cves: []
  cwes: []
  hashes:
    - 10858bca9cfe68ef1461358d5743f9cd286f9c4151e6d998deeff42becf47c88
    - 825904a32c4417803bb70ebf65e360cca9212f16276e9fd1ad674c4dfd107a3a
  domains: []
  tools: []
  techniques: []
---

[Back to Blog](https://rogueauthority.org/blog)

**About this post:** Thanks to MalwareHunterTeam for flagging this sample. This analysis and write-up were produced by Claude (Opus 5.5), working as an agent in Claude Code on a REMnux analysis VM. Tools used: CFR, Procyon, Malcat, a sandboxed Java runtime with a test server, ANY.RUN, Triage and Censys.

## TL;DR

`Client_build.jar` is a 12 MB Java archive that presents itself as Oracle’s Java runtime. Its code calls itself NeRAT. It is a remote access trojan (RAT) and stealer with about 60 commands and a Russian-language operator interface. One of those commands, `rdpSpread`, lets the operator copy the RAT to the computer of someone connected to the infected machine over Remote Desktop with their local drives shared. It runs only when the operator sends it, and a marker file stops it from running again once it has worked.

-   **Command and control (C2):** TLS to `v.nginx[.]at:2025` (`62.60.226[.]164`). In a public sandbox run the server accepted the client and kept the session alive.
-   **Control:** hidden desktop (hVNC), screen, webcam, microphone, keylogger, shell, file manager, download-and-run, operator-supplied Java code and a reverse proxy.
-   **Theft:** browser passwords and cookies, about 30 wallet extensions, desktop wallets, Discord, Telegram, FileZilla and cloud credential files, plus a clipboard clipper for 11 cryptocurrencies.
-   **Persistence:** a hidden `javaupd.dat`, two scheduled tasks named after Edge and Xbox tasks, Run/RunOnce values and a Startup script.
-   **Defense evasion:** it exits when Task Manager or an analysis tool starts and relaunches when it closes. With Kaspersky installed it switches to a restricted "compatibility mode".

## Posing as a Java update

The archive’s manifest gives the title `Java(TM) Platform SE Runtime` and the vendor `Oracle Corporation`. The installed copy follows the same theme: `%LOCALAPPDATA%\Oracle\Java\jre\javaupd.dat`, started by `javaw.exe`. On a machine with Java installed, that process does not stand out.

The code is obfuscated. All text and many numbers are encrypted, and some malicious classes sit in folders named after the legitimate Netty networking library, such as `io.netty.util.hvnc`. Once decrypted, the strings name the project: the respawn mutex is `Global\NeRATRespawn` and the build tag is `JOSKIY4`. Messages to the operator are in Russian, for example "Неизвестный пакет, обновите бота." ("Unknown packet, update the bot.").

![How Client\_build.jar installs itself, connects to its server and reacts to analysis tools.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/31390ca51f948725.png)

***Image:** How Client_build.jar installs itself, connects to its server and reacts to analysis tools.*

## Persistence

On first run the JAR copies itself to `javaupd.dat`, hides the folder and file with `attrib +h +s`, and relaunches from the copy. It then registers several ways to start again ([Persistence, TA0003](https://attack.mitre.org/tactics/TA0003/)):

-   **Scheduled tasks** ([Scheduled Task, T1053.005](https://attack.mitre.org/techniques/T1053/005/)): `MicrosoftEdgeUpdate\EdgeUpdate` at logon, and `XblGameSave\XblGameSaveUTask` every 15 minutes. With admin rights the second task runs every 5 minutes at the highest privilege level. Both names copy genuine Windows tasks ([Masquerade Task or Service, T1036.004](https://attack.mitre.org/techniques/T1036/004/)). The action, `javaw -jar …\javaupd.dat`, gives them away.
-   **Registry run keys** ([Registry Run Keys / Startup Folder, T1547.001](https://attack.mitre.org/techniques/T1547/001/)): a Run value `XblGameSave` and a RunOnce value `MSEdgeAutolaunch`.
-   **Startup folder** (same technique): a hidden `MsEdgeAutoLaunch.vbs`.

The code also contains Linux persistence (a systemd user service, a desktop autostart entry and an `@reboot` cron job) and a macOS LaunchAgent. This build targets Windows. JNA, the library it uses to call operating-system functions, needs a native helper for each platform, and the build kept only the Windows helpers. On our Linux test system the client installed its persistence and then crashed before connecting.

## What the operator can do

The client talks to its server over TLS with a simple framed protocol. Its first message lists the user name, antivirus, operating system, Java version, CPU, admin rights, a machine ID and the build tag. After that the server sends a ping every five seconds and the client answers. We confirmed this exchange against our own test server.

Its roughly 60 commands fall into these groups:

| Group | Commands |
| --- | --- |
| Remote control | hidden desktop (hVNC), screen streaming, screenshots, screen recording, input blocking |
| Surveillance | webcam, microphone, system audio, keylogging ([Keylogging, T1056.001](https://attack.mitre.org/techniques/T1056/001/)), active window, clipboard |
| Browser control | starts Chrome, Edge or Brave headless with remote debugging and relays the DevTools connection, so the operator can use the victim’s logged-in browser |
| Running code | shell, one-shot commands, download-and-run (`.jar`, `.sh` or other files), compile-and-run of Java source (needs a full JDK) |
| Network | reverse proxy through the victim’s connection |
| Theft | stealer log, 11-coin clipboard clipper |
| Spreading | `rdpSpread` |
| Disruption | text-to-speech, random sounds, CD tray, wallpaper, mouse and display manipulation, hiding the taskbar |
| Client management | restart, uninstall, shut down the computer |

## The rdpSpread command

Remote Desktop can share the connecting computer’s drives with the remote session. With that option on, the visitor’s `C:` drive appears inside the session as `\\tsclient\C`. Programs in the session can read and write it with the visitor’s permissions. Administrators often turn the option on to copy files to servers.

The `rdpSpread` command uses that share ([Lateral Movement, TA0008](https://attack.mitre.org/tactics/TA0008/); [Taint Shared Content, T1080](https://attack.mitre.org/techniques/T1080/)). When the operator sends it, the client:

1.  Stops if it is in Kaspersky compatibility mode, or if a marker file `.spread_done` exists in its install folder.
2.  Stops unless `\\tsclient\C` exists and is readable at that moment.
3.  Lists `\\tsclient\C\Users\` and skips Default, Default User, Public and All Users.
4.  For every other profile with a writable Startup folder, copies its installed copy (or the running JAR) there as `MsEdgeUpdate.dat` and adds `MsEdgeAutoLaunch.vbs`, which runs `javaw -jar MsEdgeUpdate.dat` without a window. Profiles that already hold both files are counted but not written again.
5.  If the count is above zero, creates `.spread_done` and reports `RDP Spread: <N> user(s) infected` to the operator.

The next time that user logs on to their own computer, the Startup script runs the RAT, provided Java is installed there. We found this behaviour in the code; it was not triggered in any sandbox run.

![The rdpSpread command, step by step, from the operator's command to the files on the visitor's computer.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8b1b8ae834d1a4f2.png)

***Image:** The rdpSpread command, step by step, from the operator’s command to the files on the visitor’s computer.*

## How this compares with the Qts backdoor

We described a similar feature in a backdoor we called Qts, the second payload of the [signed IEProc Golden Gh0st RAT chain](https://rogueauthority.org/signed-ieproc-apt-q27-golden-gh0st-rat). Both use the same mechanism: write into the Startup folders under `\\tsclient\C\Users\` and wait for the visitor’s next logon. They differ in when and how they do it.

|     | Qts backdoor (IEProc chain) | NeRAT |
| --- | --- | --- |
| Trigger | Automatic, at start-up and on every Remote Desktop connection | Only when the operator sends `rdpSpread` |
| Where it runs | Windows Server only; skipped on workstations | No check for the Windows edition |
| Finding the drive | Keeps checking `\\tsclient\C` to `\\tsclient\G` for about 50 seconds after each connection, but only writes to `C:` | One check of `\\tsclient\C` when the command arrives |
| What it copies | Three files (signed Tencent program, malicious DLL, data file) to `\\tsclient\C\ProgramData\`, plus a `QtsUpdater.lnk` shortcut in each Startup folder | The JAR itself plus a VBScript launcher, both in each Startup folder |
| Needs on the visitor’s PC | Nothing extra | Java |
| Repeats | Checks again on every new connection | Once; the `.spread_done` marker blocks later runs |

The Qts backdoor spreads by itself whenever an administrator connects with drive sharing on. NeRAT leaves the timing to the operator, who has to send the command while such a session is open, and its copy only runs on computers with Java installed.

## The stealer and the clipper

The stealer command builds a zipped log with:

-   **Browser data:** Chromium and Firefox passwords and cookies. Chrome’s App-Bound Encryption ties the cookie key to the browser. The code has five ways to recover that key, including asking Chrome’s elevation service, injecting a helper DLL into the browser, and a headless browser session. In this build the helper DLL and the Java code use different shared-memory names, so the injection method does not work as shipped. The other four remain.
-   **Wallets:** about 30 browser wallet extensions (MetaMask, Phantom, Rabby, OKX, Keplr, Trust, Coinbase, TON and others) and desktop wallets (Exodus, Atomic, Electrum, Bitcoin Core, Monero, Wasabi and more), plus a word list for finding seed phrases in files.
-   **Other accounts and files:** Discord tokens, Telegram Desktop sessions, FileZilla saved servers, PuTTY data, `.aws`, `.kube/config`, `.docker/config.json`, `.ovpn`, `.kdbx`, `.env` and certificate stores.

The clipper watches the clipboard for addresses of 11 cryptocurrencies (BTC, LTC, ETH, BNB, SOL, TRX, TON, XMR, XRP, DOGE and ADA) and replaces them with the operator’s. The server supplies the replacement addresses, so they are not in the file.

## Defense evasion

The client has two behaviours that fall under [Defense Evasion, TA0005](https://attack.mitre.org/tactics/TA0005/).

A background thread runs `tasklist` in a loop and compares the result with about 60 tool names, including Task Manager, Process Explorer, Process Hacker, Autoruns, Wireshark, Fiddler, IDA, Ghidra, x64dbg and dnSpy ([Process Discovery, T1057](https://attack.mitre.org/techniques/T1057/)). When one appears, the client tells the operator ("Обнаружен …, выключаюсь…", "Detected …, shutting down"), starts a hidden PowerShell watchdog and exits. The watchdog waits until none of the tools are running and starts the RAT again. If someone opens Task Manager, the process disappears until Task Manager is closed.

The client also checks the installed antivirus. If it is Kaspersky, it reports "started in antivirus compatibility mode, aggressive actions disabled". In that mode it uses a simpler Startup-folder install, skips its periodic persistence check and `rdpSpread`, and refuses stealer runs, webcam and microphone unless the operator’s account has an all-permissions role.

## Infrastructure

The C2 name `v.nginx[.]at` resolved to `62.60.226[.]164`, in AS214351. The address is on the Spamhaus DROP list. `cdn.nginx[.]at` and `web.nginx[.]at` point to the same address. In a public sandbox run the server accepted the client and answered its pings but sent no commands during the session.

## What we couldn’t see

-   **Operator activity:** the observed session carried only keep-alive messages. We don’t know which commands the operator uses, what they download or which clipper addresses they set.
-   **Traffic content:** Java’s own TLS implementation encrypted the sandbox traffic, and we could not decrypt it. Its timing matches the protocol we confirmed locally.
-   **Delivery:** we only had the JAR, so we don’t know how it reaches victims.
-   **Family:** NeRAT is the name in the code. We found no public reporting under that name or for these indicators.

## Advice

**For everyone:**

-   Don’t run `.jar` files you weren’t expecting. Java updates come only from the Java updater or Oracle’s website.
-   If you don’t need Java, uninstall it. This RAT cannot run without it.

**For defenders:**

-   Turn off Remote Desktop drive sharing where it isn’t needed. The Group Policy setting is "Do not allow drive redirection". Administrators can also clear Drives under Local Resources in their Remote Desktop client.
-   Hunt for `javaw -jar` pointing at `.dat` files, especially `%LOCALAPPDATA%\Oracle\Java\jre\javaupd.dat`, and for the tasks `MicrosoftEdgeUpdate\EdgeUpdate` or `XblGameSave\XblGameSaveUTask` with a Java action.
-   Check administrators’ Startup folders for `MsEdgeUpdate.dat` and `MsEdgeAutoLaunch.vbs`, and alert on `javaw.exe` or `wscript.exe` writing to Startup folders under `\\tsclient\`.
-   Block `v.nginx[.]at` and `62.60.226[.]164`, and alert on outbound connections to TCP port 2025.
-   Treat any host where this ran as fully compromised. Rotate browser, cloud and SSH credentials and move funds out of wallets that were on it.

## IOCs

| Type | Indicator | Note |
| --- | --- | --- |
| SHA256 | `10858bca9cfe68ef1461358d5743f9cd286f9c4151e6d998deeff42becf47c88` | Client_build.jar (also written as javaupd.dat, MsEdgeUpdate.dat, jusched.dat) |
| SHA256 | `825904a32c4417803bb70ebf65e360cca9212f16276e9fd1ad674c4dfd107a3a` | embedded Chrome App-Bound Encryption helper DLL (`%TEMP%\abe_inject_*.dll`) |
| Domain | `v.nginx[.]at` | C2  |
| IP:port | `62.60.226[.]164:2025` | C2 (TLS) |
| Domain | `cdn.nginx[.]at`, `web.nginx[.]at` | same IP as the C2 |
| File | `%LOCALAPPDATA%\Oracle\Java\jre\javaupd.dat` | main install (hidden) |
| File | `…\Start Menu\Programs\Startup\MsEdgeAutoLaunch.vbs`, `jusched.dat` | Startup persistence |
| File | `…\Start Menu\Programs\Startup\MsEdgeUpdate.dat`, `MsEdgeAutoLaunch.vbs` | written to visitors’ computers by `rdpSpread` |
| File | `%LOCALAPPDATA%\Oracle\Java\jre\.spread_done` | `rdpSpread` has run on this host |
| Scheduled task | `\MicrosoftEdgeUpdate\EdgeUpdate`, `\XblGameSave\XblGameSaveUTask` | action `javaw -jar …javaupd.dat` |
| Registry | `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\XblGameSave` (HKLM when admin), `…\RunOnce\MSEdgeAutolaunch` | persistence |
| Mutex | `Global\NeRATRespawn` | watchdog |
| Linux | `~/.config/systemd/user/java-jre-update.service`, `~/.config/autostart/java-updater.desktop` | persistence |

## Closing

NeRAT is a broad RAT and stealer that hides behind Oracle’s name. Its `rdpSpread` command gives the operator a manual, one-time way to reach the computer of someone who connects to an infected machine over Remote Desktop. It is the second malware we have analysed that copies itself through Remote Desktop drive sharing, after the [Qts backdoor in the IEProc chain](https://rogueauthority.org/signed-ieproc-apt-q27-golden-gh0st-rat). In both cases, turning off drive redirection where it isn’t needed stops the copy.
