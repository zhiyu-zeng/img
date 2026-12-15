---
title: Reversing random stealer
source: https://blog.ghozt.ninja/2025/12/13/malware/
source_host: blog.ghozt.ninja
clip_date: 2026-12-15T10:37:58+08:00
trace_id: a7ef1812-32cc-4baa-ac02-37e5583bc382
content_hash: 1a1a886ec54586c05322b6c308ec68aecb77a9fe313f52dac66795375c5d31a6
status: synced
tags:
  - 恶意样本
  - .NET逆向
series: null
feed_source: ghozt·恶意软件逆向
ai_summary: 分析随机下载的 MalShare 样本后，我们确认这是一个 .NET 窃密木马（疑似 Reline/RedLine 变种）：它先经过自定义三阶段加密壳，再窃取浏览器、Discord 等数据，最后通过 WCF 外传。
ai_summary_style: key-points
images_status:
  total: 8
  succeeded: 8
  failed_urls: []
notion_page_id: 43775244-d011-81a2-9e3f-e16ec11365d3
ioc:
  cves: []
  cwes: []
  hashes:
    - 53d04c3483df08e8b3450f4c6cfa9b3d084f819249b14403e63efc9e1a6deb16
    - a0804279a18850ce7af0683da3539c3b74585815fc4ef548576359efc656cf8f
    - a5f31a46902955162fc83931a0a549e8
    - d787276563a424bdee4035d346263524a959bce936bb6c0f5424ebd214d9cabe
    - f0373657a39b505f247d834f9f82390f
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 分析随机下载的 MalShare 样本后，我们确认这是一个 .NET 窃密木马（疑似 Reline/RedLine 变种）：它先经过自定义三阶段加密壳，再窃取浏览器、Discord 等数据，最后通过 WCF 外传。
> 
> - **样本指纹：** 文件是 1.5 MB 的 PE32 控制台程序（MD5 `f0373657a39b505f247d834f9f82390f`），`.rsrc` 段占了 539 KB，熵值 7.8，明显是加密载荷；此外，实际连接的 C2 IP 与公开 VT 情报不完全一致。
> - **资源解密流程：** 程序跳过类型为 0xa 的资源（遍历 0x3e8 到 0x2329），按 `headerSize/blockSize/keySize/encryptedSize` 解析头部，然后用 16 字节块反转（换位）、按 `base=(i+key[i%keySize])%256` 生成的动态替换表求逆、32 字节密钥 XOR 这三步，还原出 .NET 载荷。
> - **载荷特征：** 用 ilspycmd 反编译后，发现 190 条字符串均为 AES-CBC（PKCS7）加密，且密文反转后再解密；密钥和 IV 由 Base64 编码再经 XOR 得到（Key `OFhBENNkSFZaYyg2w6yQi5Mrqn7ypiPXDrim64w/FM0=`，IV `w0EfpMUF62taB/d5TPeCXQ==`）。
> - **窃取目标：** 浏览器（Login Data/Web Data/Cookies、Firefox key3/4.db）、Discord LevelDB Token、Telegram tdata、加密钱包（wallet.dat、MetaMask、Coinbase）、Nord/Proton/OpenVPN 配置、FileZilla、Steam；同时通过 WMI 枚举 CPU/GPU/磁盘/进程，并检测杀软与 QEMU/RDP 沙箱。
> - **外传与驻留：** 压缩数据后经 WCF 二进制协议发往 `net.tcp://185.172.128.70:3808`；另有一个伪装成 `qemu-ga` 的 .NET 空循环程序被写入启动目录，作为休眠后门。

[![Reversing random stealer](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2aac56cc544e2dd6.png)](https://blog.ghozt.ninja/2025/12/13/malware/decrypt.png)

### TL;DR

Reversing a randomly-picked MalShare sample that turned out to be an ambitious.NET stealer:

-   Credential and Discord token theft, encrypted strings and an embedded payload
-   Static analysis with **Binary Ninja**: AMSI bypass, resource loading and payload decryption
-   From a blind, random download all the way to full behaviour, step by step

## Intro

It had been a while since I last took the time to reverse a real malware sample from scratch.  
To avoid getting rusty (and because it’s genuinely fun), I gave myself a simple challenge: grab a completely random malware sample and see how far I could go analyzing it.  
Off to MalShare, random click, download a binary without knowing what I was getting into.  
Spoiler: it wasn’t a crappy crack, it was a fairly ambitious stealer, with password theft, Discord tokens, encryption, and the usual toolkit.  
If you want a more involved stealer, I later went deep on [a StealC infostealer using Heaven's Gate](https://blog.ghozt.ninja/2025/12/21/stealc/ "Reversing a StealC Infostealer").

## Fingerprints

First data points:

```bash
File:  malware
MD5:      f0373657a39b505f247d834f9f82390f
SHA256:   d787276563a424bdee4035d346263524a959bce936bb6c0f5424ebd214d9cabe
Size:   1,570,304 bytes (1.5 MB)
Type:     PE32 executable (console) Intel 80386, for MS Windows
```

At the time this article is written, these identifiers are already known (VT, etc).  
However, the IoCs (especially contacted IPs) do not fully match what I found 👀

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/91502ea66e8553f0.png "IP Virus Total")](https://blog.ghozt.ninja/2025/12/13/malware/ips.png)

## First contact

Let’s open the sample with the best tool (the one and only:binja_love: ). And then:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e43a9baaa54c1b71.png ".rsrc - Binaryninja")](https://blog.ghozt.ninja/2025/12/13/malware/rsrc.png)

.text → 200 KB (Executable code)  
.data → 50 KB (data, ok)  
.rsrc → 539 KB WTF?!

539 KB of resources… In a 1.5 MB console executable… yeah, right.

For reference,.rsrc is supposed to contain legit stuff: icons, Windows dialogs, UI strings, etc. Normally just a few KB, rarely over 100 KB.

Here, we have half a megabyte of data. And looking more closely: no structured icons, no dialogs, no multilingual strings… Just a big binary blob with very high entropy (7.8/8.0).

Almost certainly encrypted.

## Strings & Ciphers

First step: look at the strings, we quickly stumble onto:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/793399eca03279ec.png "Strings - Cipher")](https://blog.ghozt.ninja/2025/12/13/malware/strings.png)

Jackpot!

```javascript
"XOR cipher reversed"
"Substitution cipher reversed"
"Transposition cipher reversed"
"Payload decrypted"
"Payload executed successfully"
"Header parsed - headerSize: %d, blockSize: %d, keySize: %d, encryptedSize: %d"
```

Not subtle at all…

We also notice many anti-debug related strings, plus classic malware stuff (AMSI patch, sandbox detection, etc). The logging is very verbose, they probably forgot to remove debug messages…

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bd27f158fa74ab60.png "AMSI strings")](https://blog.ghozt.ninja/2025/12/13/malware/amsi.png)

With the xrefs, we can identify the method that “decrypts” something:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2aac56cc544e2dd6.png "Decrypt part")](https://blog.ghozt.ninja/2025/12/13/malware/decrypt.png)

This function is fairly large, with many memcpy/malloc, lots of loops, strongly suggesting a “decryption” routine.

Looking at where it’s called, we see another heavy function that (surprise) fetches data from.rsrc before calling decryption…

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/451f54c2d3f4cae5.png "Resource load")](https://blog.ghozt.ninja/2025/12/13/malware/resourceload.png)

Cleaning up all the AMSI, ETW, etc. patching calls, it looks like:

```c
...
for (lpName = 0x3e8; lpName != 0x2329; lpName++)
{
    HRSRC hResInfo = FindResourceA(nullptr, lpName, 0xa);

    if (hResInfo != 0)
    {
        HGLOBAL hResData = LoadResource(nullptr, hResInfo);
        int32_t payload_ptr = LockResource(hResData);
        uint32_t payload_size = SizeofResource(nullptr, hResInfo);

        memmove(buffer, payload_ptr, payload_size);
        decrypt_payload(&output_buffer, &input_buffer);

        // ...execute payload ...
    }
}
```

Clearly, it scans resources for a specific one, checks sizes, decrypts it, and executes the output, classic.

## Decrypt

Now we need to extract and decrypt the payload to understand the malware behavior.  
According to the embedded debug strings, the algorithm is in 3 stages:

-   Transposition cipher reversed
-   Substitution cipher reversed
-   XOR cipher reversed

### Payload extraction

First, we extract the payload.  
The dropper pulls resources of type 0xa.

Using debug strings and size checks, we can infer the header structure:

```
"Header parsed - headerSize: %d, blockSize: %d, keySize: %d, encryptedSize: %d"
```

There’s also a check:

```c
004062fd                            if (_Size u<= 0x31)
004068f1                                GetTempPathA(nBufferLength: 0x104, lpBuffer)
004068f6                                enum PAGE_PROTECTION_FLAGS* eax_118 = &var_ae4
uint32_t
```

From this, we deduce a header like:

-   headerSize: between 8 and 15 bytes
-   blockSize: probably 16
-   keySize: probably 32

The rest looks like key + encrypted data.

Looking inside.rsrc, we quickly find a blob matching the format (right after standard resource structs):

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bab8ace01225139e.png "Raw Payload")](https://blog.ghozt.ninja/2025/12/13/malware/rawpayload.png)

We also see buffers similar to:

```c
struct DataBuffer
{
    uint8_t* begin;
    uint8_t* end;
    uint8_t* capacity;
};
```

Then the 3 decryption steps start.

#### Transposition

This one is simple: data is processed in 16-byte blocks and each block is reversed.

```
Input:  [00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F] [10 11 12 ...]
Output: [0F 0E 0D 0C 0B 0A 09 08 07 06 05 04 03 02 01 00] [1F 1E 1D ...]
```

Easy

#### Substitution

This part is trickier.  
It uses a dynamic substitution table built per-byte using the key.

1.  Compute `base = (i + key[i % keySize]) % 256`
2.  Build table: `table[j] = (base + j) % 256`
3.  Find inverse: `find j such that table[j] == encrypted_byte`
4.  Replace byte with `j`

It’s more obfuscation than encryption.  
Thanks to debug strings, it was much easier to understand:D

#### As simple as a XOR

Final step: classic XOR loop using the 32‑byte key.

#### Let’s decrypt

Running all 3 steps on the extracted payload gives:

```python
def reverse_transposition(data, blockSize):
    result = bytearray()
    pos = 0

    while pos < len(data):
        chunk_size = min(blockSize, len(data) - pos)
        chunk = data[pos : pos + chunk_size]

        # Reverse le chunk
        for i in range(len(chunk) - 1, -1, -1):
            result.append(chunk[i])

        pos += blockSize
    return result
    
def reverse_substitution(data, key):
    result = bytearray(data)
    keySize = len(key)

    for i in range(len(result)):
        key_byte = key[i % keySize]
        base = (i + key_byte) % 256

        sub_table = [(base + j) % 256 for j in range(256)]

        # inverse
        encrypted_byte = result[i]
        for j in range(256):
            if sub_table[j] == encrypted_byte:
                result[i] = j
                break

    return result

def reverse_xor(data, key):
    result = bytearray()
    keySize = len(key)

    for i in range(len(data)):
        result.append(data[i] ^ key[i % keySize])
    return result
```

We indeed get another binary!

```bash
ghozt@maze:~/research/malware$ file output.exe 
output.exe: PE32 executable (console) Intel 80386 Mono/.Net assembly, for MS Windows, 3 sections
```

## .NET stealer

With ilspy we extract the C# code:

```bash
ghozt@maze:~/research/malware$ ilspycmd output.exe -o ./decompiled_dotnet/
```

We quickly notice the strings are obfuscated.  
Still, we can analyze the general behavior: credential theft, Discord token extraction, decrypting Chrome’s password store via DPAPI…

As for the strings, everything is AES‑encrypted with a lightly obfuscated key:

```csharp
public static class Strings
{
    private static readonly string[] Keys = new string[3]
    {
        "Announcers",  
        "FV40ACQFNSomHjU6PAMFBjQ9Hh0MAA1dEDglFTwmcBcNOEFdBj0wAxQoBioWAw8RPBkTXSJfLyAuIUJO",  
        "JRQsKS8AISskJhhcIwEnBjIMSxgPODw+LzstPCcncVc="   
    };

    static Strings()
    {

        Keys[1] = StringDecrypt.Read(Keys[1], Keys[0]);
        Keys[2] = StringDecrypt.Read(Keys[2], Keys[0]);
    }

    public static string Get(int id)
    {
        return Decrypt(Convert.FromBase64String(array[id]));
    }

    private static string Decrypt(byte[] chiperText)
    {
        using Aes aes = Aes.Create();
        aes.Mode = CipherMode.CBC;
        aes.Padding = PaddingMode.PKCS7;

        ICryptoTransform transform = aes.CreateDecryptor(
// AES Key
// AES IV
        );

        using MemoryStream stream = new MemoryStream(chiperText.Reverse().ToArray());
        using CryptoStream cs = new CryptoStream(stream, transform, CryptoStreamMode.Read);
        using StreamReader sr = new StreamReader(cs);

        return sr.ReadToEnd();
    }
}
```

There are 190 encrypted strings.  
All use AES‑CBC, but with a twist: ciphertext is reversed before decryption.

AES keys themselves are XOR’d then Base64‑encoded.

Reproducing the algorithm gives:

```
AES Key: OFhBENNkSFZaYyg2w6yQi5Mrqn7ypiPXDrim64w/FM0=
AES IV:  w0EfpMUF62taB/d5TPeCXQ==
```

And we can decrypt everything!

### Targets and data theft

**Browsers**:

```
Login Data           → Credentials Chrome/Edge/Brave
Web Data            → Autofill, credit cards
Cookies             → Cookies 
moz_cookies         → Firefox
logins.json         → Credentials Firefox
key3.db / key4.db   → Firefox keys
Local Storage       → Tokens
IndexedDB           → Localdataabse
```

**Messaging**:

```
discord\Local Storage\leveldb\     → Discord Tokens
Telegram Desktop\tdata\            → Telegram Sessions
https://discord.com/api/v9/users/@me  →  Discord API
```

**Crypto Wallets**:

```
wallet.dat                         → Bitcoin Core, Litecoin
Coinbase Wallet                    →  Coinbase
MetaMask                           →  MetaMask
```

**VPN**:

```
NordVPN\user.config                
ProtonVPN\                         
OpenVPN Connect\profiles\
```

**Gaming & FTP**:

```
Steam\loginusers.vdf               
FileZilla\sitemanager.xml          →  FTP servers
```

And the big one:

```
net.tcp://185.172.128.70:3808
```

This is the C2 where all stolen data is sent using WCF (Windows Communication Foundation).

### System recon

The malware also collects lots of system info:

```sql
SELECT * FROM Win32_Processor          -- CPU
SELECT * FROM Win32_VideoController    -- GPU
SELECT * FROM Win32_DiskDrive          -- Disques
SELECT * FROM Win32_OperatingSystem    -- OS
SELECT * FROM Win32_Process            -- Processus
```

And detects security products:

```
ROOT\SecurityCenter\AntivirusProduct
ROOT\SecurityCenter\FirewallProduct
```

### Overview

With all strings decrypted, we can reconstruct the complete workflow:

#### Phase 1: Recon

-   System info (CPU, GPU, RAM, disks, OS)
-   Security product detection
-   VM/sandbox checks (QEMU, RDP)
-   Running processes
-   Installed software
-   GeoIP via [https://api.ip.sb/ip](https://api.ip.sb/ip)

#### Phase 2: Data theft

-   Browsers: credentials, cookies, autofill, credit cards
-   Discord: tokens via LevelDB
-   Telegram: tdata folder
-   Wallets: crypto wallet files, extensions
-   VPN: configs for NordVPN/ProtonVPN/OpenVPN
-   FTP: FileZilla
-   Gaming: Steam login data

#### Phase 3: Exfiltration

-   Compress stolen data
-   Connect to C2: net.tcp://185.172.128.70:3808
-   Send via WCF binary protocol

### Persistance

One encrypted Base64 string decodes to another.NET executable, which is written into the Startup folder:

```csharp
using System;
using System.Diagnostics;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Threading;

[assembly: CompilationRelaxations(8)]
[assembly: RuntimeCompatibility(WrapNonExceptionThrows = true)]
[assembly: Debuggable(DebuggableAttribute.DebuggingModes.IgnoreSymbolStoreSequencePoints)]
[assembly: AssemblyTitle("qemu-ga")]
[assembly: AssemblyDescription("")]
[assembly: AssemblyConfiguration("")]
[assembly: AssemblyCompany("")]
[assembly: AssemblyProduct("qemu-ga")]
[assembly: AssemblyCopyright("Copyright ©  2023")]
[assembly: AssemblyTrademark("")]
[assembly: ComVisible(false)]
[assembly: AssemblyFileVersion("1.0.0.0")]
[assembly: TargetFramework(".NETFramework,Version=v4.0", FrameworkDisplayName = ".NET Framework 4")]
[assembly: AssemblyVersion("1.0.0.0")]
internal class Program
{
        private static void Main(string[] args)
        {
                while (true)
                {
                        Thread.Sleep(100000);
                        Console.ReadLine();
                }
        }
}
```

This is likely a dormant backdoor allowing later reattachment.

### Conclusion

This sample appears to be a variant of Reline, a fork of RedLine Stealer that surfaced after the October 2024 takedown.  
It features:

-   Custom packer with simple ciphers (transposition + substitution + XOR)
-   WCF exfiltration instead of SOAP/HTTP
-   Debug strings left in
-   Obfuscated.NET payload

**IoCs Summary**

```yaml
Dropper:
MD5:    f0373657a39b505f247d834f9f82390f
SHA256: d787276563a424bdee4035d346263524a959bce936bb6c0f5424ebd214d9cabe

Payload:
MD5:    a5f31a46902955162fc83931a0a549e8
SHA256: a0804279a18850ce7af0683da3539c3b74585815fc4ef548576359efc656cf8f

C2:
IP:     185.172.128.70
Port:   3808
Proto:  net.tcp://

Keys:
Dropper: 53d04c3483df08e8b3450f4c6cfa9b3d084f819249b14403e63efc9e1a6deb16
AES Key: OFhBENNkSFZaYyg2w6yQi5Mrqn7ypiPXDrim64w/FM0=
AES IV:  w0EfpMUF62taB/d5TPeCXQ==
```
