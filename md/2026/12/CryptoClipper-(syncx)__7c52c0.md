---
title: CryptoClipper (syncx)
source: https://research.openanalysis.net/cryptoclipper/clipper/solarisloader/amadey/2026/12/30/cryptoclipper.html
source_host: research.openanalysis.net
clip_date: 2026-12-31T07:55:12+08:00
trace_id: 67da257b-a1de-411a-84eb-89288fcf04db
content_hash: 72710c54e2f2e3c14e4923eb6691fcc8230758a33bfafc14dc01bd1cb22a4c2d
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
notion_page_id: 44675244-d011-8177-8fc0-e3a51ba9d7f5
ioc:
  cves: []
  cwes: []
  hashes:
    - 0138c8a96d08e3006a777d19dd8d4c6cd57803ae
    - 023410b25f7ebfb9b32b223b2987e7edabb14257
    - 092187a763279fc182803c63e650fb689a9c9c59
    - 0ed62c84b2754bea49798c41f39cd07359f96a90
    - 105cebca271b5f7fdfeaf176f5f9912ca271bf4a
    - 2792618264a4fbab73b5e2d58aedcf3b83f44b8f
    - 2a831489e6e1188a1718b790b41399e9e4a47cb3
    - 3d35336415be919d4d74fe22d42e22933a256ba2e2091b5c5819a3c54d0328c1
    - 434738e115bed43ad819404cd68ffb1baef20872
    - 504546fd7933339d272752794dd4bf389569cab657a8460077dea0d3b2da304c
    - 595ba12751e0e9bf048e2a1df0450d744426d8a21afe3ed14eb273e010c351ca
    - 5a3f8c17e24d91267baa3355c80f6ebd419f128bd463fe2c8519b7483acc77ed
    - 5cdc99ebbf3e86b0968751ec5441bd1c969216f6
    - 69517d5b8e89c181b03bffd86675afa89c26d468
    - 84886ea83d95dd527bf19f1d8ca2d3df5838c6e4
    - 8bcc0a083d704c3ed8261c4767f173efd51a2115
    - a0c09564b80e87bbe9ded41edac10ecb58d97283e5d02b60d013dce1997af9c2
    - a847c012c2811df302560a4110052aface9f98a14917eef7e0b31752939a4e0b
    - b8c32c5519fe253876ba9c20a17027cf4f7e9824
    - bcc53772903a7d2e843f492e061c4316f8873ad0
    - beb6116b28fd050e4dbe03a9f5269fee2c84f39d
    - c1315324e7d907e97d7d4c43f03c0829d365966a
    - c51bc8eec82d4df8d5908e84f0346431511b06262d41cf5312efdd65a567132c
    - d62618e33bfb74f02074ac9832c34b63bcd3bfef92a8d8039bd5c11c4269461c
    - ddc4085cd2192e65b8b9866cf03f207eb08cb3e5
    - e45cb5cb53fe71f55435f5fb93cf144c48ee9029
    - e96a425390723930e86dc14889a3a039f63dbd569a324fb6fa18eaa07dc11cb4
    - ea243301deaf31de7cbb69eb69a1f0d47a2b5df4
  domains: []
  tools: []
  techniques: []
---

## Overview

CryptoClipper is a clipboard hijacker written in C++ for 64-bit Windows. When the victim copies a cryptocurrency address, it replaces the address with one of the operator's that starts with the same characters. We found no public reporting on it as of 2026-12-30.

### Name

The operator distributes the file as `CryptoClipper.exe`. That name is generic, so we add `syncx`, from the mutex `Global\msv78runid-syncx59401`, which is the same in every build we have.

It is not the clipper that was part of SolarisLoader up to version 1.6.8, which [Spamhaus described](https://www.spamhaus.com/resource-center/solaris-loader-a-new-malware-loader/) in June 2026. Its code does not overlap with that of three SolarisLoader samples.

## Samples

| SHA256 | Component | Compiled |
| --- | --- | --- |
| `e96a425390723930e86dc14889a3a039f63dbd569a324fb6fa18eaa07dc11cb4` | Clipper | 2026-12-20 |
| `504546fd7933339d272752794dd4bf389569cab657a8460077dea0d3b2da304c` | Clipper with persistence | 2026-12-20 |
| `c51bc8eec82d4df8d5908e84f0346431511b06262d41cf5312efdd65a567132c` | Loader | 2026-12-20 |
| `3d35336415be919d4d74fe22d42e22933a256ba2e2091b5c5819a3c54d0328c1` | Clipper DLL | 2026-12-20 |
| `a847c012c2811df302560a4110052aface9f98a14917eef7e0b31752939a4e0b` | Loader | 2026-10-09 |
| `d62618e33bfb74f02074ac9832c34b63bcd3bfef92a8d8039bd5c11c4269461c` | Clipper with a server | 2026-08-04 |

The first sample was unpacked from `a0c09564b80e87bbe9ded41edac10ecb58d97283e5d02b60d013dce1997af9c2`. We found 55 files. The clipper builds in them were compiled between 2026-08-04 and 2026-12-20.

Intelligence from our partners at the [Loader Insight Agency](https://loaderinsight.agency/) (LIA) shows that several loaders deliver it:

| Date | Delivered by | File |
| --- | --- | --- |
| 2026-08-04 | dmtbot | `d62618e33bfb74f02074ac9832c34b63bcd3bfef92a8d8039bd5c11c4269461c` |
| 2026-09-23 | StealC v3 | `595ba12751e0e9bf048e2a1df0450d744426d8a21afe3ed14eb273e010c351ca` |
| 2026-10-09 | Amadey | `a847c012c2811df302560a4110052aface9f98a14917eef7e0b31752939a4e0b` |
| 2026-12-21 | SolarisLoader | `504546fd7933339d272752794dd4bf389569cab657a8460077dea0d3b2da304c` |
| 2026-12-23 | SolarisLoader | `e96a425390723930e86dc14889a3a039f63dbd569a324fb6fa18eaa07dc11cb4` |

## Analysis

### Components

| Component | Behavior |
| --- | --- |
| Clipper | Runs without persistence |
| Clipper with persistence | Copies itself to `%APPDATA%` as a hidden system file and adds the Run value `WindowsUpdateSvc`. The file name is one of ten names, such as `svchost`, `winupdate` or `nvtelemetry`, plus three letters |
| Loader | Copies itself to `%APPDATA%\syshost.exe`, adds the Run value `Syshost` and injects the clipper DLL into `explorer.exe` |
| Clipper DLL | The same clipper with a reflective loader |

### Address replacement

The clipper checks the clipboard every 150 milliseconds. It finds addresses with its own matching code and replaces every address in the text, not only text that is a single address.

For each address it picks the operator's address with the longest identical start. It also tries to keep the address type, so a `bc1` address is replaced with a `bc1` address where possible. The end of the address is not compared, so checking the last characters reveals the change.

The clipper leaves the clipboard alone if the text:

-   is longer than about 8190 characters or has more than 8 line breaks
-   contains `Cookie:`, `Set-Cookie`, `<html` or `-----BEGIN`
-   contains `{` and is longer than 400 characters

### Wallets

Each build holds 15 lists of addresses. They are encrypted with XOR and a 32-byte key that is the same in all builds:

```
5A3F8C17E24D91267BAA3355C80F6EBD419F128BD463FE2C8519B7483ACC77ED
```

The 55 files contain 631 different addresses. The XRP address and the BNB address are the same in all of them, which suggests a single operator. The matching code never selects the BNB list, because BNB addresses have the same format as ETH addresses.

### Server

Nine of the files, compiled between 2026-08-04 and 2026-09-01, report each replacement with an HTTP POST request to `hxxp://196.251.107[.]186/auth.php`. The request has the fields `coin`, `chain`, `old`, `new`, `pc`, `user` and `type`. The later builds import no networking functions.

Bitsight lists the same address, and the file `hxxp://196.251.107[.]186/clpr6.exe`, among the indicators in its [Chaos ransomware profile](https://www.bitsight.com/blog/threat-actor-profile-chaos-ransomware-group) of November 2026. The report does not say what the file is, so it is not confirmed that it is this clipper.

[ANY.RUN](https://any.run/malware-trends/solaris/) lists the same IP address as a SolarisLoader C2.

## IOCs

### Network

| Indicator | Description |
| --- | --- |
| `hxxp://196.251.107[.]186/auth.php` | Server for replacement reports, builds up to 2026-09-01 |
| `hxxp://193.178.158[.]57/bin/6d8de2d7e8591c9d_CryptoClipper.exe` | Download |
| `hxxp://193.178.158[.]107//uploads/527f2ea0a0246092_72.php` | Download |
| `hxxp://193.178.158[.]107/bin/d447b25a2b29188d_syshost_loader.exe` | Download |
| `hxxp://193.178.158[.]107/bin/0e419fea238e8c4e_2.exe` | Download |
| `hxxp://62.60.226[.]232/clp.exe` | Download |

### Host

| Indicator | Description |
| --- | --- |
| `Global\msv78runid-syncx59401` | Clipper mutex |
| `Global\{B7E4D9C1-6A2F-4E8B-9C3D-1F5A7E2B8D94}` | Loader mutex |
| `%APPDATA%\syshost.exe` | Loader |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, value `Syshost` | Loader persistence |
| `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, value `WindowsUpdateSvc` | Clipper persistence |

### Wallets

These are the 87 addresses in the clipper that SolarisLoader delivered on 2026-12-23 (`e96a425390723930e86dc14889a3a039f63dbd569a324fb6fa18eaa07dc11cb4`).

```
BTC
1Q1FKrCmmtsVp7ZsvoD98z8eeMgS5xgABd
19aG69WAGxn5QHfKJC2wBEd6XvY23cJgsM
1MZHvU5LuUb2w9wWW7SxyJ6GifWrj7TS3F
13JDKN9LtV8ZHyCxMbGtrqxnzf2W5wtNJr
1GgY8Pc6vLrDtb2vCAhseVURxqmM1meaCj
1PQhnC3ySEkBtTGNL6KvpnC5bfDq2azTPZ
1Gxny1DBNqWgMK5F2bSDQwYSrCFyGMepUF
1CunY9CDT2dPJsjcpbwXG5Wh2tmokJ8cfZ
189FkqFHT4s2MnMchgSjctKQTm8rMZGV22
17UmMfJHwJvH49f3joxidxwSaABWkbvF1D
1PrpgSzPDm23hV2LGiGMHraYoxDXjKCkwW
bc1q9qw7hk6jxpe4fly85nr9p3cegadm4qm6gwqmfy

ETH
0x84886ea83d95dd527bf19f1d8ca2d3df5838c6e4
0x2792618264a4fbab73b5e2d58aedcf3b83f44b8f
0x2a831489e6e1188a1718b790b41399e9e4a47cb3
0x0ed62c84b2754bea49798c41f39cd07359f96a90
0x023410b25f7ebfb9b32b223b2987e7edabb14257
0xbeb6116b28fd050e4dbe03a9f5269fee2c84f39d
0xe45cb5cb53fe71f55435f5fb93cf144c48ee9029
0xea243301deaf31de7cbb69eb69a1f0d47a2b5df4
0xc1315324e7d907e97d7d4c43f03c0829d365966a
0x105cebca271b5f7fdfeaf176f5f9912ca271bf4a
0x8bcc0a083d704c3ed8261c4767f173efd51a2115
0x69517d5b8e89c181b03bffd86675afa89c26d468
0xddc4085cd2192e65b8b9866cf03f207eb08cb3e5
0x5cdc99ebbf3e86b0968751ec5441bd1c969216f6
0x0138c8a96d08e3006a777d19dd8d4c6cd57803ae
0xb8c32c5519fe253876ba9c20a17027cf4f7e9824
0x434738e115bed43ad819404cd68ffb1baef20872
0x092187a763279fc182803c63e650fb689a9c9c59

BNB
0xbcc53772903a7d2e843f492e061c4316f8873ad0

TRON
TMz2959XU7QmzkMPaBtGUKG5nqPV7XmiSN
TYVzcs8ECkE6JYmrK9yCmeoNGEjmpsgpkp
TFtXXNRpbBQZxtg5gxsBATPc2SCRocxEzn
THSG5avBC58Fn6yDB15D8sNMhwoVLox72E
TD1QnBhdWmXcZFx6SmyEwn9W2sxxFytk1V
TME9Szm5iHaZLgkzQKdNxaqhxUN7YwpiKP
TVBGJceVvMA3JhRVn6UVjCNxaPECxaciGW
TEUfdTopgP2h4vTk5GgqzqyiLJUaE7ErJZ
TFVrkjpKvGLxTxWER1PXyyXahYrLqrkPt1
TXJKtT9mT18XnBM7PRpRTfxTkeSPjyaTxT
TGNE8DBB5ukpgNQVT9eikd6LZAB7wViyFx
TAveVbkphbm5ihwGuMyNnu4jd3xPevy5AY
TDndsVGx53bkqfES5gBajKrGh1qAB9iwsC
TQEzJ6sgt4YHTxySuFjosxxb5XA4Pzy5CR
TNoUtxSDt5mtEotfiEtGRvziSNNy1aVNPu
TC57x9jUzcN4t6YduPaH3JSk1HbftCSu2Z
TFZqE7y1V3VJJse1BtFSi9d2KqWnZdNNpv
TKerj5SvwKogvKAvxJ84s5o9UmahEk44sB
TG2eyJ7KEZR6LAotdvN9u1yydmB7u93uQA
TJr42CiC8dZFZEf7erkfok2QbvotgT7Tgy
TReB96HEPDFYyFWDdY6Rrd5sgC9ZtN1diQ
TULqG42FGa5FsCNWZhusFZ8d4yPRu5Rgew
TLyYvmHJRdzXfjpv3uu4ieAw9ASDabHi2d
TE5tV1m4TA5YmQX2SM9Y8885BvpJr4qUZu
TP2vNc9jxoBLX39RwwLb8BB7pVP3LdTkJd
TBJMVyHXbpBixZukJzPQvc1huhMS7nc14n
TEf3avfjjaFbHXhLqs97SMNqe6uZh4tvD9

LTC
LhXqgacczC1XRG1keTFLYrTdh15LGbwwtB
LWR7cJPRT1ah5X8Xfzw2XRnQKWb8Hnugd3
LZ5MD7x6yyPraKNB16YGNCe7E5Fv44ee88
LMXBBFq2tYp5gzzAcBZJgkWbBFnw63g5fz
Lbi3LjmA9kFTH1W1a87UXtUsWvTbVrGEjA
LfPw8WBtRQNKSK5ajhiygPTTkWRLj8ohnD
LPbTGASemACfBktDCDWV8tzo2qfYHy35LA
Lc7HvTbhC3fWgf65AfAYKBDB4ieXWSwuBq
LUqJXNiWXqGWLg7giTRgrfWhYoofPzJANN
LgLwesZ7HjbEPasVM8JenGJsHCML5XxHCZ
LP3RhkSnByQaLJRMxfgizVCYTF5ZXR8ApR

TON
UQCQB8vIK2ToGeS827mKi-LQPwTiqa47reovIaubacv4bu3I

DOGE
D6uhKFbaTJnDjBJSn8czapFHb6Md14gMgp
DS6bgcPhiE5AD5xNxomYh28M29JcbRwSu8
DBWgGAPT2MfwDYA5ZsRayocttxRB8xxjXj

SOL
5CXfr9grd9d493f9GGEzqPJJNsWdFaovbwG36aqCVQNr
9fdwA2gLJ3ivzQSbmhYnh8tx1naiypm88NQfMY6QX63x
Dnz6PEK5NJe8eZZJAYdoxGiqbJaya6GRDT7QafFP9HvD
32aLwV8huGRSQofzx4EpcGa5gFumGFF1dbFsPyQRZ8Yi
8fQD4EdW6YDzN6RADhtjm18au4jxBKtqjYed1vSTJ4CQ
6tset9bn3HSzn5Po9TLqNGdCEtPNXKfRErWQwA5ekYSo
2KcD76vBotR9nszd544tBkPs5fVS4f6dmxtWACWBSguG

XRP
rPdaiaTaSe3aYCk6bocunwW8jiuXP8mG2J

ADA
addr1qxj7lfs2jnjj6wfhdz5w6jenuz7dpx2cpgg58rayh7e3am9tlhy3krlac8c7gtngvjrj9auqzwfgj2mz5yyfupslvckqpxk047

XMR
45DeAMdftbzQpRSjvo4TJKdvaDnyp2uoZhqrhGG1YrRoUGiHhAHpTjyFT76D94UKQBSwW3rvHiubdaYPZPjKGUbVKJY86z5

BCH
qqfkwagmzdu6ykmnz9vtug7279dxx4ykkv7c8e63gc

XLM
GC7CDW5B4QWVAPW67KTJ33OAQJDMXZWYSGJTXI5MCR7KUATBTXZSCQC4

DASH
XcTScFJq7c6XM7iRuRwetamUYJD1hL4byV

ZEC
t1KeCnL558DfXnpAjyySZAsBbxcpQVBVQ2f
```
