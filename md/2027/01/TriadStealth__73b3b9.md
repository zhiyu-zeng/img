---
title: TriadStealth
source: https://research.openanalysis.net/triadstealth/infostealer/screenconnect/2026/12/31/triadstealth.html
source_host: research.openanalysis.net
clip_date: 2027-01-01T03:42:21+08:00
trace_id: 60c5d4b2-12b0-4a00-90bc-4234be333a10
content_hash: 698840249eb9bbda04cb1e5045d2719cc6e0fc93224298b0fc2b6b0b9c2e863c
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
notion_page_id: 44775244-d011-8197-a424-dd1324918661
ioc:
  cves: []
  cwes: []
  hashes:
    - 2641dc4e6a3cbfa266f6cb10eaf1a05935b92ccd0015441494ef5cf296ab6dee
    - c693971a011bf636bec0a586dfad087bc974172021f140f82004b6d98b4dcf85
  domains: []
  tools: []
  techniques: []
---

## Overview

TriadStealth is an information stealer written in.NET Framework. It collects documents, Firefox cookies, browsing history, crypto wallet addresses, recovery phrases and card numbers, and sends them to a PHP server. The operator can run commands on the infected machine and install ScreenConnect on it. Its code for browser passwords and for Chrome and Edge cookies does not work. We found no public reporting on it as of 2026-12-31.

### Name

The developer's code is in the namespace `TriadStealth.Worker`. A triad is a group of three, which matches the three roles of the malware: `brain`, `guardianA` and `guardianB`.

## Samples

| SHA256 | Description |
| --- | --- |
| `c693971a011bf636bec0a586dfad087bc974172021f140f82004b6d98b4dcf85` | Stealer |

The original file name is `winmgmt.exe`. The version information claims "Windows Management Instrumentation" from Microsoft Corporation, version 10.0.19041.1, but the file is unsigned. The libraries Newtonsoft.Json and System.Data.SQLite are embedded with Costura. The code is not obfuscated and contains its debug messages.

## Analysis

### Copies and roles

Without administrator rights, the malware starts itself again and asks for them. It stops if the user refuses. With administrator rights, it copies itself to three locations and starts each copy with a role, for example `--role=guardianA`:

| Role | Path | Task |
| --- | --- | --- |
| `brain` | `%PROGRAMDATA%\Microsoft\Windows\Update\svchost32.exe` | Steals data, runs commands and restarts the guardians |
| `guardianA` | `%PROGRAMDATA%\Microsoft\Windows\Update\taskeng.exe` | Checks every 5 seconds and restarts `brain` and `guardianB` |
| `guardianB` | `%LOCALAPPDATA%\Temp\Update\taskhostsvc.exe` | Checks every 5 seconds and restarts `brain` and `guardianA` |

The first copy keeps running with the role `worker` and does the same work as `brain`. The folder names imitate Windows Update. `taskeng.exe` is the name of the Windows Task Scheduler engine, and `svchost32.exe` imitates `svchost.exe`.

The malware has no code that starts it again after a reboot.

### Stolen data

| Field | Data |
| --- | --- |
| `system_info` | Computer name, user name, hardware ID and public IP address (from `api.ipify.org`) |
| `keylogs` | Keystrokes with the window title |
| `artifacts` | Files smaller than 256 KB from the desktop, documents and downloads folders, up to three at a time. `.exe`, `.dll`, `.mp4`, `.zip` and `.rar` files are skipped |
| `cookies` | Chrome, Edge and Firefox |
| `passwords` | Chrome, Edge and Firefox, for all users of the machine |
| `credit_cards` | Card numbers in `.txt` files |
| `software_credentials` | Passwords and tokens in `.json` files in the folders of Slack, Discord and Telegram Desktop, in `%LOCALAPPDATA%\Programs` and in the documents folder |
| `click_swaps` | Up to 50 addresses from the Chrome and Edge history of the last day |
| `wallet_data` | Bitcoin, Ethereum and Litecoin addresses and a recovery phrase from text files |
| `clipper_addresses` | The same three types of address again |
| `windows_logins` | Windows logon sessions with user name, type and server |

The names `clipper_addresses` and `click_swaps` suggest a clipper and a function that replaces links. This build has code for neither and never opens the clipboard.

Several functions fail:

-   **Chrome and Edge passwords:** The browsers encrypt passwords with AES-GCM. The malware uses AES-CBC with the 12-byte nonce as the IV..NET requires a 16-byte IV and raises an error, so no password is sent.
-   **Firefox passwords:** The malware reads the fields `usernameValue` and `encryptedValue` from `logins.json`. [Firefox](https://raw.githubusercontent.com/mozilla/gecko-dev/master/toolkit/components/passwordmgr/storage-json.sys.mjs) calls them `encryptedUsername` and `encryptedPassword`, so no password is sent.
-   **Chrome and Edge cookies:** The malware reads `Default\Cookies`. Current versions keep the file in `Default\Network\Cookies`. The malware also decrypts cookies with DPAPI only, the format that Chrome used before version 80.
-   **Recovery phrases:** The malware checks phrases against a built-in BIP39 word list and the BIP39 checksum. Its list lacks 54 of the 2,048 official words and contains 18 words that are not official. The gaps shift the word numbers, so the checksum is wrong for most phrases. About 4% of valid 12-word phrases and 0.2% of valid 24-word phrases pass.
-   **Keylogger:** Windows calls a low-level keyboard hook through the [message loop](https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelkeyboardproc) of the thread that installed it. This thread has no message loop and sleeps about 15 seconds between rounds. Keystrokes typed during the sleep are lost.

### Commands

The malware asks the server for commands about every 15 seconds.

| Command | Action |
| --- | --- |
| `shell`, `exec` | Run a command with `cmd.exe` and return the output |
| `screenconnect` | End every process named `winmgmt`, then start a ScreenConnect client that was downloaded to `C:\Temp\winmgmt.exe`. The default address is `hxxp://31.57.147[.]211/winmgmt.exe` |
| `update` | Download a new version, copy it over the running file and restart. Windows does not allow a running program to be overwritten, so the command returns an error |

The ScreenConnect client has the same file name as the malware.

### C2

The malware contacts the server over HTTP without TLS.

| Path | Use |
| --- | --- |
| `/c2/get_key.php` | Get the encryption key |
| `/c2/api.php?action=register` | Register the machine |
| `/c2/api.php` | Send data and heartbeats |
| `/c2/get_commands.php?hwid=` | Get commands |
| `/c2/update_command.php` | Send the result of a command |

Registration, heartbeats and stolen data are sent as JSON with two fields, `hwid` and `data`. The hardware ID is the SHA256 hash of the computer name followed by the MAC address of the first active network adapter. The `data` field is encrypted with XOR and then with AES-256-CBC. Both keys are derived from the key that the server sends. If the server does not send one, the malware uses a key in its code. This Python code decrypts the field:

```python
import base64
from hashlib import sha256
from Crypto.Cipher import AES
from Crypto.Util.Padding import unpad

FALLBACK = b"2641dc4e6a3cbfa266f6cb10eaf1a05935b92ccd0015441494ef5cf296ab6dee"

def decrypt(data, key=FALLBACK):
    raw = base64.b64decode(data)
    aes = AES.new(sha256(key).digest(), AES.MODE_CBC, raw[:16])
    xor = sha256(key + b"XOR").digest()
    return bytes(c ^ xor[i % 32] for i, c in enumerate(unpad(aes.decrypt(raw[16:]), 16)))
```

The server sends its key in plain text, so recorded traffic that includes the key can be decrypted. Command results are sent in plain text.

## IOCs

### Network

| Indicator | Description |
| --- | --- |
| `31.57.147[.]211` | C2  |
| `hxxp://31.57.147[.]211/c2/api.php` | Registration, data and heartbeats |
| `hxxp://31.57.147[.]211/c2/get_key.php` | Encryption key |
| `hxxp://31.57.147[.]211/c2/get_commands.php` | Commands |
| `hxxp://31.57.147[.]211/c2/update_command.php` | Command results |
| `hxxp://31.57.147[.]211/winmgmt.exe` | Default address of the ScreenConnect client |

### Host

| Indicator | Description |
| --- | --- |
| `%PROGRAMDATA%\Microsoft\Windows\Update\svchost32.exe` | Copy of the malware |
| `%PROGRAMDATA%\Microsoft\Windows\Update\taskeng.exe` | Copy of the malware |
| `%LOCALAPPDATA%\Temp\Update\taskhostsvc.exe` | Copy of the malware |
| `--role=brain`, `--role=guardianA`, `--role=guardianB` | Command line arguments |
| `%LOCALAPPDATA%\Temp\Update\worker.log` | Log file |
| `C:\Temp\worker_fallback.log` | Log file, used when the first cannot be written |
| `C:\Temp\winmgmt.exe` | ScreenConnect client |
| `%TEMP%\update_<GUID>.exe` | Downloaded update |
| `%TEMP%\temp_<GUID>.sqlite` | Copy of a browser database |
| `Global\WinSvc_Sess_Worker_<process ID>` | Shared memory for keystrokes |

## References

-   [Costura.Fody](https://github.com/Fody/Costura), the tool that embeds the libraries
-   [BIP39](https://github.com/bitcoin/bips/blob/master/bip-0039.mediawiki), the standard for recovery phrases, and its [English word list](https://github.com/bitcoin/bips/blob/master/bip-0039/english.txt)
-   [LowLevelKeyboardProc](https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelkeyboardproc), Microsoft documentation on keyboard hooks
-   [storage-json.sys.mjs](https://raw.githubusercontent.com/mozilla/gecko-dev/master/toolkit/components/passwordmgr/storage-json.sys.mjs), the Firefox code that writes `logins.json`
