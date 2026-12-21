---
title: "sirius: a Python infostealer hidden inside UPXisFIRE's \"YOUR VERY FIRST CRACKME\""
source: https://0xblack.dev/research/sirius-crackme-infostealer/
source_host: 0xblack.dev
clip_date: 2026-12-21T10:46:21+08:00
trace_id: ce5063c6-7dde-46ea-a948-06d1e506fcf4
content_hash: e39a21e19acc243a170a64525fb7e5dd334c3edd123fd012d6fb60efccb6663b
status: synced
tags: []
series: null
feed_source: 0xblack·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-81dd-98c1-fc91d3e1d55c
ioc:
  cves: []
  cwes: []
  hashes:
    - 1c51b465cc262040f84ccb861132a1a86750cf075a0b393e290cb3826b5fa4a8
    - 1e41e314025b0bc61ff1be0dbc827480
    - 26bbaa6f4a94e540eb3bc9c467c2028b1fdeb1d4829453605299534fb3312ad9
    - 28253993141d6889df4471b8b50f3a2dc48d628dd9d223955352c129510a4be4
    - 2b501abfdcee16263dbe1724195cb47829c072ebf90dc1856372551b6c45f20d
    - 31f0ff9368f012cdccd1228b643fa27bacd67558c64c8d05ee4baa01f95bcc1d
    - 36a203b6f5e4275ff301ac41ed827f678c879b66
    - 55b54549d24987c7a1ff2d28a6e17381
    - 5fc56ce0a2a67994890541b223cb82660b8a5142185942bebf503e79a0432933
    - 606c7bd70412acf6c937fb82c2f1ebf3d7c3a922d8d8f50c742faf741625696f
    - c8353306e877b2b7fa99bb0579fd08d51eb64203c49d6cfd178812df98936cb7
    - c835ebcd0745ccfa0749d64ecb5411d867bf2092
    - c8d9d3f1d5817d081b541b537b6c6f8c
    - edd8bc2e9bce333aac7c2b83b7c67a4d
    - f0d05c1dd5ba1ed096c85a04a8275fec
  domains:
    - api.ipify.org
    - discord.com
  tools: []
  techniques: []
---

Static analysis of two crackmes.one submissions by UPXisFIRE that pose as beginner crackmes and carry a hidden Python infostealer called sirius, triggered when a flag is submitted.

## Summary

Two crackmes uploaded to crackmes.one by **UPXisFIRE**, “YOUR VERY VERY FIRST CRACKME (good luck)” and “YOUR VERY FIRST CRACKME (good luck) (reupload)”, are not crackmes in the usual sense. Both are Python programs compiled into Windows executables, and both carry two hidden Python payloads that together form an infostealer. The payloads call themselves `sirius` (`V.1.0.8` in the Nuitka build, `V.1.0.10` in the PyInstaller build) and send what they collect to a Discord webhook.

The crackme part is real enough to look convincing: a console UI with a big “CRACKME” banner, an “ENTER THE FLAG HERE” prompt, and “FLAG ACCEPTED” / “wrong” replies. The submitted flag is also what the loader uses to unlock the first hidden payload, so the theft starts when the victim submits the correct flag.

Everything below comes from static analysis. The samples were never executed.

## Sample information

| Field | Sample A | Sample B |
| --- | --- | --- |
| crackmes.one title | YOUR VERY VERY FIRST CRACKME (good luck) | YOUR VERY FIRST CRACKME (good luck) (reupload) |
| Author | UPXisFIRE | UPXisFIRE |
| File | `UPXisFIRE_YOUR_VERY_VERY_FIRST_CRACKME_6b251be24ab951a9999dafdd.exe` | `UPXisFIRE_reupload_YOUR_VERY_FIRST_CRACKME_6b252fffc0ad374eab08228c.exe` |
| Size | 3,928,576 bytes | 6,209,771 bytes |
| SHA-256 | `c8353306e877b2b7fa99bb0579fd08d51eb64203c49d6cfd178812df98936cb7` | `5fc56ce0a2a67994890541b223cb82660b8a5142185942bebf503e79a0432933` |
| SHA-1 | `36a203b6f5e4275ff301ac41ed827f678c879b66` | `c835ebcd0745ccfa0749d64ecb5411d867bf2092` |
| MD5 | `55b54549d24987c7a1ff2d28a6e17381` | `c8d9d3f1d5817d081b541b537b6c6f8c` |
| Format | PE32+ x86-64 console, UPX packed | PE32+ x86-64 console, PyInstaller onefile |
| Inner build | Nuitka onefile (CPython 3.12) | PyInstaller (CPython 3.12) |
| PE timestamp | 2026-12-18 14:13:33 (UTC+3) | 2026-12-18 16:01:31 (UTC+3) |
| Signature | none | none |
| sirius version | `V.1.0.8` | `V.1.0.10` |
| Hidden payloads | d0, d1 | d0, d1 |

Both PE timestamps are from the day the samples were reviewed, so the builds are recent.

## Packaging

### Sample A: UPX over Nuitka onefile

The file as uploaded has the classic UPX layout. `UPX0` has no raw data and `UPX1` holds the compressed image, and the import table is the small stub UPX leaves behind:

text

```text
Sections:
Idx Name          Size      VMA               LMA               File off  Algn
  0 UPX0          0003f000  0000000140001000  0000000140001000  00000200  2**2
  1 UPX1          003be800  0000000140040000  0000000140040000  00000200  2**2
  2 .rsrc         00000800  00000001403ff000  00000001403ff000  003bea00  2**2

KERNEL32.DLL (4)
    LoadLibraryA, ExitProcess, GetProcAddress, VirtualProtect
msvcrt.dll (1)
    exit
SHELL32.dll (1)
    SHGetFolderPathW

$ upx -l sample_a.exe
   File size         Ratio      Format      Name
   3981824 ->   3928576   98.66%    win64/pe     sample_a.exe
```

UPX saves almost nothing here (98.66%), which fits a Nuitka onefile image whose payload is already compressed. After `upx -d` the inner file is a normal Nuitka onefile bootstrapper: a small `.text`, a large high-entropy `.rdata` holding the embedded archive, and the `NUITKA_ONEFILE_*` environment variable names.

text

```text
Sections (after upx -d):
  0 .text         00020400
  1 .data         00000160
  2 .rdata        003a8558     <- onefile payload, entropy 8.00
  3 .eh_fram      00000004
  4 .pdata        00000930
  5 .xdata        00000aa0
  6 .bss          00028ce0
  ...

KERNEL32.DLL (59)
msvcrt.dll (48)
SHELL32.dll (2)   CommandLineToArgvW, SHGetFolderPathW

strings: NUITKA_ONEFILE_START, NUITKA_ONEFILE_PARENT, NUITKA_ONEFILE_DIRECTORY,
         NUITKA_ONEFILE_RANDOM, NUITKA_ONEFILE_TIME_US, NUITKA_ORIGINAL_ARGV0
```

The onefile archive contains `python312.dll`, `_ispponkvptj.dll` (the compiled program, export name `_nuitka_temp.dll`), `_bz2.pyd`, `_ctypes.pyd`, `_lzma.pyd`, `libffi-8.dll` and `vcruntime140.dll`. There is no version resource. The program’s Python is compiled to C by Nuitka, so the original modules had to be recovered from Nuitka’s constant blobs inside `_ispponkvptj.dll` rather than from `.pyc` files.

### Sample B: PyInstaller onefile

Sample B is not UPX packed. It is a PyInstaller onefile executable with a version resource:

text

```text
CompanyName      = Blue Games 29
FileDescription  = YOUR VERY VERY FIRST CRACKME
FileVersion      = 1.0.0.0
InternalName     = _6de43f7b54
LegalCopyright   = (C) 2026 Blue Games 29
OriginalFilename = YOUR VERY VERY FIRST CRACKME.exe
ProductName      = YOUR VERY VERY FIRST CRACKME
```

The CArchive table of contents:

text

```text
PyInstaller CArchive cookie at 0x5ec093, python 312, pylib python312.dll
name                                       type comp    packed  unpacked
struct                                     m    1          233       289
pyimod01_archive                           m    1         2778      4826
pyimod02_importers                         m    1        13580     32114
pyimod03_ctypes                            m    1         2722      6130
pyimod04_pywin32                           m    1          917      1614
pyiboot01_bootstrap                        s    1         1110      1921
_xyqsdtlhl                                 s    1         1619      2466
AI IS NOT ALLOWED.txt/AI IS NOT ALLOWED.txt b    1           30       190
VCRUNTIME140.dll                           b    1        59650    120400
_bz2.pyd                                   b    1        46636     86896
_ctypes.pyd                                b    1        59533    127480
_hashlib.pyd                               b    1        31479     68976
base_library.zip                           b    1       396645   1333717
libcrypto-3.dll                            b    1      1856009   5231472
libffi-8.dll                               b    1        23195     39696
python312.dll                              b    1      2548450   6945272
unicodedata.pyd                            b    1       419262   1140592
pyi-contents-directory _internal           o    0            0         0
PYZ.pyz                                    z    0       430651    430651

PYZ.pyz modules (38), non-standard ones:
  _bnttlttupdd   _ezpvebvft   _mzqhuamxeivk   _ooaopzrk
  _qepszqencn    _suoygcpqmz  _uotjoostge     _wcvplxass
```

The entry script is `_xyqsdtlhl`, and every application module has a random lowercase name. The bundled file `AI IS NOT ALLOWED.txt` contains that line ten times:

text

```text
AI IS NOT ALLOWED
AI IS NOT ALLOWED
AI IS NOT ALLOWED
...
```

The same string shows up in the crackme code, where it is printed in a loop, and it is also present inside the Nuitka DLL of sample A.

## The crackme front end

The host program is obfuscated: identifiers are random, and strings are stored encrypted and decoded at runtime by index. After decoding, the host strings include the UI text, command-line options and debugger checks:

text

```text
'YOUR VERY VERY FIRST CRACKME'
'CRACKME'
'ENTER THE FLAG HERE'
'FLAG ACCEPTED'
'wrong  %d/%d'
'--keys'
'--quit-after'
'_b785d560.txt'
'_b1de9285.dat'
'IsDebuggerPresent'
'CheckRemoteDebuggerPresent'
'NtQueryInformationProcess'
'ReadProcessMemory'
'PebBaseAddress'
'InheritedFromUniqueProcessId'
'gettrace'
'getprofile'
'd0'
'd1'
'exec'
'marshal'
```

The flag check compares the input with `hmac.compare_digest`. When the check passes and a callback is registered, the callback receives the entered text. The entry script registers that callback, and the callback hands the text to the payload loader. So the hidden code runs on a correct flag submission, not at program start.

The two file names `_b785d560.txt` and `_b1de9285.dat` are read from the folder next to the executable. What they contain or change was not established.

`--keys` and `--quit-after` are parsed from `sys.argv`. Their purpose was not established either.

## How the hidden payloads are embedded

The payloads are not separate files in the bundle. They are stored as encrypted byte blobs inside compiled modules of the host program:

-   **Sample B (PyInstaller):** `_qepszqencn` holds two groups of five blobs. `_suoygcpqmz` holds encrypted tables, and `_uotjoostge` ties the blob modules and tables together.
-   **Sample A (Nuitka):** the same layout appears under different random names. `mpwunvycsby` holds the blobs and `wmrbdelqrt` / `ynxhbxo` hold the tables.

text

```text
Sample B, blob sizes (bytes)
  _qepszqencn group 1:  47, 4213, 20541, 16944, 8015
  _qepszqencn group 2:  9905, 9780, 1708, 9581, 11889

Sample A, blob sizes (bytes)
  mpwunvycsby: 943, 9395, 3305, 5254, 2567, 4584, 12834, 8471,
              3092, 5524, 11839, 4784, 10803, 5125, 4817
```

The loader rebuilds each payload as Python bytecode in memory and runs it with `exec` in its own namespace. Nothing is written to disk as a `.py` or `.pyc` file as far as the code shows. The decryption and unpacking steps are left out here on purpose.

Two loader functions handle the two payloads. The first one takes the submitted flag, derives key material from it, recovers payload **d0** and runs it. It also puts a callback into d0’s namespace:

text

```text
_ooaopzrk :: _wbswhiopgl   (loads and runs d0)
  ...
  234  LOAD_ATTR    strip
  270  LOAD_ATTR    upper
  306  LOAD_ATTR    encode
  368  LOAD_ATTR    digest            ; sha256 of the normalised flag
  516  LOAD_CONST   71 ; str -> b'd0'
  526  CALL         _zdluwmdch        ; recover d0
  ...
  882  CALL         _akpaucqoqcp      ; build the d1 callback
  918  STORE_SUBSCR                   ; store it in d0's namespace
  984  LOAD_CONST   81 ; str -> b'exec'
 1002  LOAD_FAST    _rabjyyszdij      ; d0 code object
 1014  CALL                           ; exec(d0, namespace)
```

The callback recovers payload **d1** and runs it, but only when it gets a dict that has an `id` field and when the debugger check passes:

text

```text
_ooaopzrk :: _iekzrrtrzxr   (d1 callback)
    6  LOAD_FAST    _ugjfmxfax
    8  POP_JUMP_IF_FALSE  to 114
   20  CALL         isinstance        ; account info must be a dict
   66  LOAD_CONST   54 ; str -> b'get'
   94  LOAD_CONST   55 ; str -> b'id'  ; ... and must carry an id
  112  POP_JUMP_IF_TRUE   to 116
  114  RETURN_CONST 0
  ...
  214  CALL         _exjrbzmw         ; debugger check, bail out if debugged
  224  RETURN_CONST 0
  226  CALL         _zdluwmdch        ; recover d1
  254  LOAD_CONST   56 ; str -> b'd1'
  ...
  438  LOAD_CONST   61 ; str -> b'exec'
  460  CALL                           ; exec(d1, namespace)
  514  CALL         get(entry)        ; look up d1's entry function
  614  CALL                           ; call it with d0's data and sender
```

In short: d0 runs after a correct flag, and d1 runs only if d0 calls back with account data that has an `id`. d1 is handed d0’s sender, so d1 has no webhook of its own. Neither d1 copy contains a webhook URL.

## Anti-analysis

The host checks for debuggers and Python tracing before it lets the payloads load:

text

```text
_ezpvebvft :: _bttbtfvb
   38  LOAD_CONST  1 ; str -> b'gettrace'                 ; sys.gettrace()
   98  LOAD_CONST  2 ; str -> b'getprofile'               ; sys.getprofile()
  282  LOAD_CONST  6 ; str -> b'IsDebuggerPresent'
  576  LOAD_CONST 13 ; str -> b'CheckRemoteDebuggerPresent'
  ...              ; NtQueryInformationProcess, ReadProcessMemory on the PEB
```

If a debugger is found, `_exjrbzmw` reports it and the d1 callback returns without doing anything. A related helper returns a different value when a debugger is present, and that value feeds into how the payloads are loaded. The exact effect of that on d0 was not confirmed statically. No VM or sandbox checks (VM registry keys, sandbox process names) were found in the decoded strings.

## Persistence

No persistence mechanism was found. The decoded strings of the host and of d0/d1 contain no Run keys, Startup folder, scheduled tasks, services or WMI subscription strings. Persistence cannot be fully ruled out from static strings alone, but nothing points to it.

## Payload d0: Discord account stealer

d0 is the part that goes after Discord accounts. Its decoded strings show what it imports and what it targets:

text

```text
'base64' 'ctypes' 'hashlib' 'hmac' 'json' 'os' 're' 'sys' 'time' 'zlib' 'pathlib'
'hk/mix/v3'
'hk/layer/v3'
'aes: bad key length %d'
'crypt32'  'CryptUnprotectData'
'kernel32' 'CreateFileW' 'ReadFile' 'CloseHandle'
'snappy: declared size too large'
'snappy: truncated copy'
'block: unknown codec %d'
'.ldb' '.sst' '.log'
```

### Where it looks for tokens

text

```text
'APPDATA'  'LOCALAPPDATA'
'discord'  'discordptb'  'discordcanary'  'discorddevelopment'  'Lightcord'
'chrome'      'Google'          'Chrome'          'User Data'
'chrome-beta' 'Google'          'Chrome Beta'     'User Data'
'chromium'    'Chromium'        'User Data'
'edge'        'Microsoft'       'Edge'            'User Data'
'brave'       'BraveSoftware'   'Brave-Browser'   'User Data'
'vivaldi'     'Vivaldi'         'User Data'
'yandex'      'Yandex'          'YandexBrowser'   'User Data'
'opera'       'Opera Software'  'Opera Stable'
'operagx'     'Opera Software'  'Opera GX Stable'
'Local Storage'  'leveldb'
'Local State'
'os_crypt'  'encrypted_key'  'DPAPI'
'v10'  'v11'
```

It reads the Chromium `Local State` file, base64-decodes `os_crypt.encrypted_key`, removes the `DPAPI` prefix and calls `CryptUnprotectData` to get the browser master key. It then looks for `v10` / `v11` encrypted values. Chromium LevelDB files (`.ldb`, `.sst`, `.log`) are read directly, and the embedded Snappy decompressor unpacks LevelDB blocks, so the database files can be read even while the browser has them open. `CreateFileW` / `ReadFile` through ctypes suggests the files are opened in a way that tolerates locks, but that was not confirmed.

Token patterns it searches for:

text

```text
(mfa\.[A-Za-z0-9_-]{80,90}|[A-Za-z0-9_-]{23,28}\.[A-Za-z0-9_-]{6}\.[A-Za-z0-9_-]{27,40})
([A-Za-z0-9_-]{18,28}\.[A-Za-z0-9_-]{6}\.[A-Za-z0-9_-]{27,40})
dQw4w9WgXcQ:([A-Za-z0-9+/=]{60,})
```

The third pattern is the prefix Discord uses for tokens encrypted by the desktop client.

### What it asks Discord for

Each candidate token is checked against `https://discord.com/api/v9/users/@me` with a Chrome User-Agent. For a working token, d0 queries the account’s own API endpoints:

text

```text
https://discord.com/api/v9/users/@me
/users/@me/connections
/users/@me/guilds
/users/@me/billing/payment-sources
/users/@me/billing/subscriptions
/users/@me/billing/invoices
/entitlements/gift-codes
/users/@me/billing/gift-codes
/users/@me/entitlements/gift-codes
/users/@me/channels
/users/@me/relationships
/guilds/%s/webhooks
/channels/%s/messages?limit=50
```

From the responses it keeps these fields:

text

```text
'account' 'id' 'email' 'phone' 'token' 'token_sig' 'connections' 'guilds'
'billing' 'gift_codes' 'dms' 'friends' 'webhooks' 'bot_tokens' 'cred_files' 'live'
```

So besides the token, email and phone number, it collects linked accounts, server list (marking servers the victim owns or administers), payment sources with billing address, subscriptions, invoices, gift codes, DM and friend lists, and webhook URLs with their tokens from servers the victim manages. `bot_tokens` matches the second regex above, which also fits bot token format. `cred_files` probably refers to browser credential files that d0 lists (`Login Data`, `Login Data For Account`, `Web Data`, `Cookies` and the Firefox `logins.json` / `key4.db`); whether their contents are decrypted was not confirmed.

text

```text
'Network/Cookies' 'Cookies' 'Login Data' 'Login Data For Account' 'Web Data'
'History' 'Bookmarks' 'Preferences' 'Top Sites' 'Local State'
'Mozilla' 'Firefox' 'Profiles'
'logins.json' 'key4.db' 'cookies.sqlite' 'places.sqlite' 'prefs.js'
```

### Invite creation

One function in d0 goes further than stealing. It lists the victim’s servers, picks ones where the account has permissions or is the owner, lists their channels, and creates an invite:

text

```text
'/users/@me/guilds'
'permissions'
'owner'
'/guilds/%s/channels'
'/channels/%s/invites'
'POST'
'max_age'
'max_uses'
'code'
'username'  -> 'sirius'
'content'   -> '%s  https://discord.gg/%s'
'allowed_mentions' -> 'parse'
```

It then builds a message with username `sirius` and the text `%s https://discord.gg/%s`. The message is passed to the same HTTP sending helper that posts to the webhook, so the invite links most likely end up in the attacker’s webhook. That destination was not confirmed by running it.

### The report

d0 builds a Discord embed:

text

```text
'title'      'session captured'
'source'
'account'
'id'
'email'      'not set'
'phone'      'not set'
'token'      '```%s```'
'sirius '
'footer'
'thumbnail'  'https://cdn.discordapp.com/avatars/%s/%s.png?size=128'
'embeds'
'username'   'sirius'
```

## Payload d1: host harvesting

d1 collects information about the machine and files from it. It only runs when d0 hands over account data with an `id`.

### Host profile

text

```text
'user' 'host' 'domain' 'os' 'processor' 'cores' 'home' 'cwd' 'time'
'USERNAME' 'COMPUTERNAME' 'USERDOMAIN' 'OS' 'PROCESSOR_IDENTIFIER'
'cpu_count' 'getwindowsversion'  '%d.%d.%d'
'GlobalMemoryStatusEx'  'ram_gb' 'ram_free_gb'
'GetSystemMetrics'      'screen' '%dx%d'
'(?i)(api[_-]?key|apikey|token|secret|password|access[_-]?key|auth)'
'env_secrets'
'CreateToolhelp32Snapshot' 'Process32FirstW' 'Process32NextW'   '%d\t%s'
'OpenClipboard' 'GetClipboardData' 'GlobalLock'
'gdi32' 'GetDC' 'CreateCompatibleDC' 'CreateCompatibleBitmap' 'StretchBlt' 'GetDIBits'  'BM'
'https://api.ipify.org'
```

This gives username, computer name, domain, Windows version, CPU, RAM, screen size, environment variables whose names look like secrets, the process list, clipboard text, a screenshot saved as BMP, and the public IP from `api.ipify.org`.

### Credential files

text

```text
.ssh/id_rsa  .ssh/id_ed25519  .ssh/id_ecdsa  .ssh/id_dsa  .ssh/config  .ssh/known_hosts
.aws/credentials  .aws/config
.config/gcloud/credentials.db  .config/gcloud/access_tokens.db
.config/gcloud/application_default_credentials.json
.kube/config  .docker/config.json
.git-credentials  .gitconfig  .config/gh/hosts.yml
.azure/accessTokens.json
.claude/.credentials.json  .claude.json
.bash_history  .zsh_history  .python_history
.netrc  .npmrc  .pypirc  .vault-token
Microsoft/Windows/PowerShell/PSReadLine/ConsoleHost_history.txt
FileZilla/recentservers.xml  FileZilla/sitemanager.xml  FileZilla/filezilla.xml
WinSCP.ini
Steam/config/loginusers.vdf  ssfn*  config/config.vdf
```

### Wallets, messengers, VPN and apps

text

```text
Exodus/exodus.wallet      Electrum/wallets       atomic/Local Storage/leveldb
Jaxx Liberty              WalletWasabi/Client/Wallets
Bitcoin/wallets  Litecoin/wallets  Dogecoin/wallets  DashCore/wallets  Zcash/wallets
Sparrow/wallets  .sparrow/wallets  Monero  Armory
Telegram Desktop/tdata
Microsoft/Wlansvc/Profiles/Interfaces          (saved Wi-Fi profiles)
OpenVPN/config  WireGuard/Data/Configurations  NordVPN  ProtonVPN
Authy/Local Storage/leveldb
Dropbox  Battle.net/Account  EpicGamesLauncher  Riot Games
Roblox  Roblox Studio
.claude  .codex  .cursor  .letta  .config/gh  Claude  ChatGPT  OpenAI  Claude Code  DeepSeek
Code/User/globalStorage
.env  .env.*  credentials.json  secrets.json  auth.json
```

Browser wallet extensions, by extension ID:

text

```text
nkbihfbeogaeaoehlefnkodbefgpgknn   MetaMask
bfnaelmomeimhlpmgjnjophhpkkoljpa   Phantom
acmacodkjbdgmoleebolmdjonilkdbch   Rabby Wallet
hnfanknocfeofbddgcijnmhnfnkdnaad   Coinbase Wallet
egjidjbpglichdcondbcbdnbeeppgdph   Trust Wallet
dmkamcknogkgcdfhhbddcghachkejeap   Keplr
```

For these it looks under `Local Extension Settings` and `Local Storage/leveldb`.

### Documents

d1 walks `Desktop`, `Documents`, `Downloads` and the OneDrive folders, skipping `.git`, `node_modules` and `$RECYCLE.BIN`, and picks files by extension or by keywords in the name:

text

```text
.txt .pdf .doc .docx .xls .xlsx .csv .rtf .md .json .xml .ini .cfg .conf .log
.sql .kdbx .key .pem .pfx .p12 .ovpn .rdp .ppk .wallet .dat .bak .env
.py .js .lua .ps1 .bat

pass wallet seed recovery backup key token account discord roblox steam
secret 2fa mail code note cookie
```

### Output files

d1 builds ZIP archives by hand (`PK\x03\x04`, `PK\x01\x02`, `PK\x05\x06`) and names them `part-%s-%d.zip`. Inside, collected files are grouped under `creds`, `apps` and `docs`, and it adds:

text

```text
'host.json'        public_ip, process_count, clipboard_chars, files, file_count
'processes.txt'
'clipboard.txt'
'screen.bmp'
'harvest-%s.json'  account, id, email, phone, token, token_sig, live, host
```

Its entry function takes the account data and a sender from d0, builds `harvest-<id>.json` and the ZIP parts, and sends them through that sender.

## Exfiltration

d0 talks to the network through `winhttp.dll` via ctypes:

text

```text
'winhttp'
'WinHttpOpen' 'WinHttpConnect' 'WinHttpOpenRequest' 'WinHttpSetTimeouts'
'WinHttpAddRequestHeaders' 'WinHttpSendRequest' 'WinHttpReceiveResponse'
'WinHttpQueryHeaders' 'WinHttpQueryDataAvailable' 'WinHttpReadData' 'WinHttpCloseHandle'
'POST' 'GET'
'sleep' 'sleep'
```

Files are uploaded as `multipart/form-data` with the webhook username set to `sirius`:

text

```text
--%s\r\nContent-Disposition: form-data; name="payload_json"\r\nContent-Type: application/json\r\n\r\n{"username": "sirius"}\r\n--%s\r\nContent-Disposition: form-data; name="file"; filename="%s"\r\nContent-Type: %s\r\n\r\n
multipart/form-data; boundary=%s
```

The webhook URL is not stored in plain text. It was recovered during analysis, and both builds use the same one:

text

```text
hxxps://discord[.]com/api/webhooks/1575126394915000472/[REDACTED]
```

The only other outbound URL found is `https://api.ipify.org` in d1, used to learn the public IP.

## V.1.0.8 vs V.1.0.10

|     | Sample A (Nuitka) | Sample B (PyInstaller) |
| --- | --- | --- |
| sirius version string | `V.1.0.8` | `V.1.0.10` |
| d0 marshalled code | 76,897 bytes | 77,047 bytes |
| d0 SHA-256 | `606c7bd70412acf6c937fb82c2f1ebf3d7c3a922d8d8f50c742faf741625696f` | `26bbaa6f4a94e540eb3bc9c467c2028b1fdeb1d4829453605299534fb3312ad9` |
| d1 marshalled code | 68,219 bytes | 68,179 bytes |
| d1 SHA-256 | `2b501abfdcee16263dbe1724195cb47829c072ebf90dc1856372551b6c45f20d` | `1c51b465cc262040f84ccb861132a1a86750cf075a0b393e290cb3826b5fa4a8` |
| Webhook | same | same |

The d1 string tables are identical in both builds, and the d1 code objects have the same structure. The d0 string tables are also the same apart from the version string, the encrypted string blobs and three obfuscated identifiers:

text

```text
d0 string table diff (identifier strings only)
  V.1.0.8   -> V.1.0.10
  m9ff6f84d7e -> mdf7106fd08
  mffcd052835 -> m6318086848
  mad10e43819 -> m68bece38ca
```

The d0 code objects differ in size and in most function hashes, which is consistent with the obfuscator renaming things and changing the encrypted string data between builds. No capability was found in one d0 that is missing from the other. The version numbers suggest sample B is the newer build, and its PE timestamp is later on the same day.

## Indicators of compromise

### Files

text

```text
Sample A (UPX + Nuitka), sirius V.1.0.8
  SHA-256  c8353306e877b2b7fa99bb0579fd08d51eb64203c49d6cfd178812df98936cb7
  SHA-1    36a203b6f5e4275ff301ac41ed827f678c879b66
  MD5      55b54549d24987c7a1ff2d28a6e17381
  imphash  edd8bc2e9bce333aac7c2b83b7c67a4d   (UPX stub)
  unpacked SHA-256  31f0ff9368f012cdccd1228b643fa27bacd67558c64c8d05ee4baa01f95bcc1d
  unpacked imphash  1e41e314025b0bc61ff1be0dbc827480
  _ispponkvptj.dll SHA-256  28253993141d6889df4471b8b50f3a2dc48d628dd9d223955352c129510a4be4

Sample B (PyInstaller), sirius V.1.0.10
  SHA-256  5fc56ce0a2a67994890541b223cb82660b8a5142185942bebf503e79a0432933
  SHA-1    c835ebcd0745ccfa0749d64ecb5411d867bf2092
  MD5      c8d9d3f1d5817d081b541b537b6c6f8c
  imphash  f0d05c1dd5ba1ed096c85a04a8275fec
```

### Network

text

```text
hxxps://discord[.]com/api/webhooks/1575126394915000472/[REDACTED]
hxxps://discord[.]com/api/v9/users/@me   (and the other /users/@me endpoints above)
hxxps://api[.]ipify[.]org
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36
Webhook username: sirius
```

The Discord API calls go to Discord itself with a stolen token, so they look like normal client traffic apart from coming from Python/WinHTTP rather than the Discord client.

### Strings

text

```text
AI IS NOT ALLOWED            sample B file, and _ispponkvptj.dll in sample A
Blue Games 29                sample B version resource (UTF-16)
_xyqsdtlhl, _qepszqencn, _suoygcpqmz, _uotjoostge, _bnttlttupdd   sample B
mpwunvycsby, wmrbdelqrt, ynxhbxo, _ispponkvptj                    sample A DLL
```

None of the payload strings (`sirius`, `hk/mix/v3`, the webhook) appear in plain text in either uploaded file.

### Host and account artefacts

-   Discord invites created by the victim’s account on servers it owns or administers.
-   Webhook posts with username `sirius`, embed title `session captured`, and attachments named `part-<id>-<n>.zip` or `harvest-<id>.json`.

The ZIP and JSON names are inferred from format strings in d1 and were not observed in traffic.

## MITRE ATT&CK

| ID  | Technique | Evidence |
| --- | --- | --- |
| T1204.002 | User Execution: Malicious File | crackme has to be run, and a flag submitted, by the victim |
| T1027 | Obfuscated Files or Information | random identifiers, encrypted strings, encrypted payload blobs |
| T1027.002 | Software Packing | UPX on sample A, Nuitka/PyInstaller bundling |
| T1140 | Deobfuscate/Decode Files or Information | runtime string decoding, payload recovery in memory |
| T1620 | Reflective Code Loading | payloads rebuilt as code objects and run with `exec` |
| T1622 | Debugger Evasion | `IsDebuggerPresent`, `CheckRemoteDebuggerPresent`, `NtQueryInformationProcess`, `sys.gettrace` |
| T1555.003 | Credentials from Web Browsers | Chromium `Local State` key via DPAPI, browser credential files |
| T1539 | Steal Web Session Cookie | Discord tokens from LevelDB, `Cookies` files listed |
| T1528 | Steal Application Access Token | Discord tokens, cloud CLI and dev tool credential files in d1 |
| T1005 | Data from Local System | SSH keys, wallets, documents |
| T1115 | Clipboard Data | `OpenClipboard` / `GetClipboardData`, `clipboard.txt` |
| T1113 | Screen Capture | GDI capture, `screen.bmp` |
| T1082 | System Information Discovery | OS, CPU, RAM, screen size in `host.json` |
| T1057 | Process Discovery | `CreateToolhelp32Snapshot`, `processes.txt` |
| T1016 | System Network Configuration Discovery | public IP via ipify, Wi-Fi profiles |
| T1560 | Archive Collected Data | ZIP parts built in memory |
| T1071.001 | Application Layer Protocol: Web Protocols | HTTPS via WinHTTP |
| T1567 | Exfiltration Over Web Service | Discord webhook |

## Detection

The payload strings are encrypted, so rules for the uploaded files have to rely on container and loader artefacts. Rules for payload strings only help on unpacked or memory images.

yara

```gdscript3
rule Sirius_Crackme_PyInstaller_V1010
{
    meta:
        description = "sirius V.1.0.10 infostealer in PyInstaller crackme (UPXisFIRE reupload)"
        date        = "2026-12-18"
        hash        = "5fc56ce0a2a67994890541b223cb82660b8a5142185942bebf503e79a0432933"

    strings:
        $pyi   = "PyInstaller" ascii
        $entry = "_xyqsdtlhl" ascii
        $blob  = "_qepszqencn" ascii
        $tbl   = "_suoygcpqmz" ascii
        $note  = "AI IS NOT ALLOWED" ascii
        $co    = "Blue Games 29" wide

    condition:
        uint16(0) == 0x5A4D and $pyi and 2 of ($entry, $blob, $tbl, $note, $co)
}

rule Sirius_Crackme_Nuitka_DLL
{
    meta:
        description = "Compiled Nuitka program DLL from sirius V.1.0.8 crackme, after onefile extraction"
        date        = "2026-12-18"
        hash        = "28253993141d6889df4471b8b50f3a2dc48d628dd9d223955352c129510a4be4"

    strings:
        $nk   = "<nuitka_module_loader" ascii
        $name = "_ispponkvptj" ascii
        $b1   = "mpwunvycsby" ascii
        $b2   = "wmrbdelqrt" ascii
        $b3   = "ynxhbxo" ascii
        $note = "AI IS NOT ALLOWED" ascii

    condition:
        uint16(0) == 0x5A4D and $nk and 2 of ($name, $b1, $b2, $b3, $note)
}

rule Sirius_Payload_Strings
{
    meta:
        description = "Decoded sirius d0/d1 strings, for unpacked or memory images"
        date        = "2026-12-18"

    strings:
        $v1  = /V\.1\.0\.(8|10)/
        $mix = "hk/mix/v3"
        $lay = "hk/layer/v3"
        $enc = "dQw4w9WgXcQ:"
        $emb = "session captured"
        $zip = "part-%s-%d.zip"
        $hv  = "harvest-%s.json"
        $mp  = "{\"username\": \"sirius\"}"

    condition:
        3 of them
}
```

The uploaded Nuitka file is UPX packed and its onefile archive is compressed, so the first two rules will not match it as uploaded. For that file, use the hash, or unpack it first.

Other detection ideas:

-   Python/WinHTTP processes reading Discord `Local Storage\leveldb` files or browser `Local State` from a process that is not the browser.
-   Outbound requests to `discord.com/api/webhooks/` from a process that is not a browser or Discord.
-   Requests to `api.ipify.org` from an unknown executable.
-   Newly created Discord invites on servers, if the account owner did not create them.

## What to do if you ran it

-   Change the Discord password and enable 2FA, which invalidates old tokens. Check authorised apps, connected accounts and webhooks on servers you manage.
-   Sign out of other sessions in browsers, and change passwords saved in the browser.
-   Treat SSH keys, cloud CLI credentials, wallet seeds and tokens stored in files as exposed, and rotate them.
-   Review recently created invites on servers you administer.

## Conclusion

sirius is a capable stealer hidden behind a beginner crackme. The crackme front end, the “AI IS NOT ALLOWED” message and the two different packagings all serve to make the file look like a reversing challenge rather than malware. The interesting parts are the way the payloads are tied to the flag check and to debugger checks, and the second stage that harvests the host only after a Discord account has been captured.

Both builds share the same webhook and almost the same payload code, so they are the same operator’s work with small rebuilds in between.

## References

-   [crackmes.one](https://crackmes.one/)
-   [MITRE ATT&CK](https://attack.mitre.org/)
-   [Nuitka](https://nuitka.net/)
-   [PyInstaller](https://pyinstaller.org/)

∎
