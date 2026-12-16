---
title: "Pickle attacks: how threat actors use AI models and PyInstaller for stealthy code execution"
source: https://securelist.com/python-pickle-exploitation/122317/
source_host: securelist.com
clip_date: 2026-12-17T00:11:31+08:00
trace_id: 8e260a7a-eb66-4d4c-b137-4b80511b2f5e
content_hash: f31ff1d3ac24ec4df1878b4298661090f3cfb7a5a1485eaa5e603a16feaecb53
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 17
  succeeded: 17
  failed_urls: []
notion_page_id: 43875244-d011-8103-b7f2-ce25ef00b6b0
ioc:
  cves: []
  cwes: []
  hashes:
    - 024165b73797e5231a8802bb3cb96175
    - 0577dc67598587cb042f3f2e3f4b611d
    - 07b9e2b8be3bd690683ef0647c3b2034
    - 10c50c794103cacdf73e9197dcd21cb3
    - 129d8504b6c2dcacc2d58ad24183f28e
    - 1d5a933bd2e5c0ffbaa1bba5a8085f3a
    - 23304394a31721b54db7265c5c53e75f
    - 24299f5060a6236ff88ab2057f37ccae
    - 2b5748d1ee64a2ae2197e6e512eba7aa
    - 3f6a7475cce2dc7d19bc393f4eb86207
    - 44b8d4c1ec0c96876eb2c88a0e2b746f
    - 46d511a60a1877e1a26684338cf6a3d1
    - 49f1336d3e739947e825df8db0031376
    - 68f8bf43cf72cdb0ef78ec6b21607b9f
    - 78aed7b0705ee345f927d96f0e2c6f81
    - 7a430925ec0a659f10951ab1afd77267
    - 8f7f73004a1b6831ac40a18dd8394a7d
    - 991b5a9910dd0897672f677135a9ee6e
    - a4be55834e30d708806f414431c8d2a6
    - acb196b12da39568e5260b54aa98440e
    - ae1b5a9a2ab8ee6cdd4c6f24f1f4105f
    - afaa2a54406b645e140a72cc6ede8fd2
    - c2b8a998030188c68cbd3da27d83bde4
    - c498087e04e8d188f659e3afd4a3b94e
    - cdc3d3710199eac37ec8711a0b22498d
    - d0171ad9a0a2c3da0eaa361be90a53c4
    - d227f21791eed8e6c65d206c61897f01
    - d41d8cd98f00b204e9800998ecf8427e
    - d9d8f097970610f8c1cb654f2fa2cda4
    - ea5927f1d03a5e9cf1f4d140e9987fa1
    - ed16139dace781005041578ae0d760ef
    - f11e538c403c773b86b774e06542f846
    - f27b50de271e886b0ab2eb426144be4d
    - f874aa1036dfe0cf6d9968e11943b012
    - f984e24930ed6fb4f94be93c60c84a48
  domains: []
  tools: []
  techniques: []
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d1461a93f6dae19.jpg)

The pickle serialization format is popular with Python developers for good reason. First, pickle is part of Python’s standard library, so developers don’t need to add third-party dependencies, and integrating it into any project is straightforward. It can also serialize virtually any object in a Python application: from simple numbers and strings to complex custom classes, abstract syntax trees, and graphs. That versatility makes pickle useful for quickly saving intermediate results, caching data, and sharing state across processes and machines.

Under the hood, pickle uses a stack machine. It writes a sequence of instructions, or operations, to a file. During deserialization, those instructions are executed to reconstruct the original objects in memory. Each instruction specifies an action, such as creating an object, setting a reference, or calling a method. This lets pickle rebuild even Python’s most exotic dynamic constructs without an explicit data schema.

But that flexibility and power come with a serious security risk. The instructions in a pickle file can include calls to arbitrary code, which makes loading the file a potential attack vector. An attacker who can plant a malicious pickle file can make the program run an arbitrary Python script and gain access to the file system, the network, or other sensitive resources. That’s why the [official Python documentation](https://docs.python.org/3/library/pickle.html) strongly advises using pickle only in fully trusted environments.

In this article, we look at several malicious pickle files we found in the wild.

## Reverse shells in AI models

On Hugging Face, which hosts both large enterprise solutions and models built by individual users, you can find models that look legitimate, but when one is loaded into memory, the pickle module runs a malicious script. The script connects to the attacker’s remote server and turns the victim’s computer into part of a botnet or a tool for harvesting sensitive data and spying.

One example is an infected model we found (MD5: 24299F5060A6236FF88AB2057F37CCAE, archive name: `star23-baller13.tar.gz`). A brief investigation led us to the model’s author, `star23`, on Hugging Face.

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3fd271910334dd17.png "python-pickle-exploitation1")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15195811/python-pickle-exploitation1.png)

The model is tiny: it has fewer than 10,000 parameters, most likely filled with random data to mimic a legitimate structure. Like most PyTorch models, it comes as an archive – in this case, a gzip-compressed TAR file. When we unpacked it, one file stood out: `data.pkl`.

[![Model structure](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f588adce77e63c3d.png "python-pickle-exploitation2")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15195835/python-pickle-exploitation2.png)

Model structure

Python’s built-in pickletools module shows what happens when `data.pkl` is deserialized: the malicious string is pushed onto the stack first and immediately executed by `builtins.exec`.

[![Instructions containing the malicious script in data.pkl](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f3b57165fb129bda.png "python-pickle-exploitation3")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15195913/python-pickle-exploitation3.png)

Instructions containing the malicious script in data.pkl

After extracting and decoding the malicious string, we found that the script connects to *136.243.156.120\[:\]53252* and passes any commands it receives from that address to a shell, which runs them on the victim’s device.

[![Malicious script found in data.pkl](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4e91763d3b7062df.png "python-pickle-exploitation4")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15195957/python-pickle-exploitation4.png)

Malicious script found in data.pkl

In Unix-like systems, the script opens a socket connection and then uses `os.dup2` to redirect all commands from the server directly to the `sh` shell it starts by calling `pty.spawn`. In Windows, the script does much the same using the `subprocess` library and two helper functions, `s2p` and `p2s`, which pipe data into the `powershell.exe` process it launches.

A review of the author’s other uploads showed they were similarly infected. Our products detect all of these samples, including the one analyzed above, as `Trojan.Python.Agent.gen`.

## Shellcode in PyInstaller files

PyInstaller is a practical, widely used tool that turns a standard Python script into a standalone executable. It lets the developer bundle everything the application needs into a single package: not just the source code but also the Python interpreter, all dependencies, and third-party libraries. Companies typically use this tool to package their Python applications for distribution in a more familiar format.

As with `pickle`, though, attackers can use PyInstaller to build malicious executables, where the same method works just as well. A packaged script may hide malicious code, including code in pickle format, that runs automatically at launch and infects the victim’s device.

For example, a useful utility or game from an unverified source may turn out to be infected, like the sample (MD5: 78AED7B0705EE345F927D96F0E2C6F81) which we’ll examine next. Unpacking reveals the file `cs.pyc`, which contains the malicious payload.

[![Sample structure after unpacking](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b3db43acddbd1604.png "python-pickle-exploitation5")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200210/python-pickle-exploitation5.png)

Sample structure after unpacking

The file contains Python bytecode that loads a Base64-encoded pickle object.

[![Decoding and loading a pickle object in bytecode](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9c702720124bd304.png "python-pickle-exploitation6")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200245/python-pickle-exploitation6.png)

Decoding and loading a pickle object in bytecode

The pickle object itself is decoded with `base64.b64decode` and loaded with `pickle.loads`. Once we decode the original pickle string from Base64, we can analyze its instructions with the `pickletools` module mentioned earlier.

[![Instructions in the loaded pickle object](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a7d395215fa92f43.png "python-pickle-exploitation7")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200430/python-pickle-exploitation7.png)

Instructions in the loaded pickle object

We can see the `builtins.exec` function and a string containing the malicious payload pushed onto the stack.

Decoding the string reveals a script that loads shellcode into the current process’s memory and creates a thread to execute it. The shellcode itself is `Base64` -encoded.

[![Final loader script](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d54da578ff7a54b.png "python-pickle-exploitation8")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200516/python-pickle-exploitation8.png)

Final loader script

The shellcode downloads the payload from http\[:\]//125.34.198.147/XYFf and executes it.

In addition to samples that store the shellcode directly in the script itself, we found versions that download it from external servers (for example, MD5: AE1B5A9A2AB8EE6CDD4C6F24F1F4105F).

[![Code from the sample that downloads shellcode from external servers](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/297d671103b55a3d.png "python-pickle-exploitation9")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200542/python-pickle-exploitation9.png)

Code from the sample that downloads shellcode from external servers

The script downloads `AES` -encrypted, `Base64` -encoded shellcode from *http\[:\]//114.116.227.194:10000/1.txt* and injects it into the current process’s memory.

## Pickle-based droppers

This group contains pickle files designed primarily to inject and run a malicious payload in process memory, and ultimately infect the system. The payload may be written to disk in advance in encrypted form. In that case, the loader decrypts it at startup and places it in memory. Alternatively, the loader connects to a remote server, retrieves the code, unpacks it, and runs it. Both methods let attackers slip malicious code past traditional file integrity checks.

### First group: shell scripts in pickle files

Samples in this group use os.system to run a shell script that downloads and executes the next stage. These scripts target Linux and don’t pose a threat to Windows systems.

One example is a pickle file (MD5: ED16139DACE781005041578AE0D760EF) that can download a shell script in two ways.

[![Pickle file bytecode ](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0f14097d92abc788.png "python-pickle-exploitation10")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200639/python-pickle-exploitation10.png)

Pickle file bytecode

The script first tries to download the next stage with curl; if that fails, it tries again with Python. The file is downloaded from http\[:\]//5.78.73.122:81/private/bins.sh, saved as `/tmp/.9qi7xr`, and executed immediately. Ultimately, the victim’s computer ends up running a crypto miner from the [PoeLLM](https://www.lumen.com/blog/en-us/canto-incognito-tracking-the-poellm-malware) family.

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9a9e5bfcc452c4b1.png "python-pickle-exploitation11")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200721/python-pickle-exploitation11.png)

### Second group: downloading a Python-based second stage

This group covers pickle files that use the `exec` and `eval` functions to run malicious Python payloads.

The sample with MD5 hash F874AA1036DFE0CF6D9968E11943B012 downloads a malicious Python payload from `*https[:]//eozlys11waso3oz.m.pipedream.net*` and runs it with `eval`.

[![Sample bytecode](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fd33d8b21fd3c68c.png "python-pickle-exploitation12")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200851/python-pickle-exploitation12.png)

Sample bytecode

[![Human-readable version of the payload download code](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/618cd70c35ff89f5.png "python-pickle-exploitation13")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200916/python-pickle-exploitation13.png)

Human-readable version of the payload download code

Another sample, with MD5 hash 07B9E2B8BE3BD690683EF0647C3B2034, runs Python code downloaded from *https\[:\]//tog.re/shuuush*.

[![Bytecode for this sample](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/76b043294c840bf4.png "python-pickle-exploitation14")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15200939/python-pickle-exploitation14.png)

Bytecode for this sample

The sample with MD5 hash 024165B73797E5231A8802BB3CB96175 downloads an executable (.exe) file from *http\[:\]//xj39k2update.pythonanywhere.com/a08d2hd8a2ha8dha22h8a0dda0dja02nmdai* and launches it with `subprocess.Popen`.

[![Code for this sample](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f6512efb2ffee2e.png "python-pickle-exploitation15")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15201008/python-pickle-exploitation15.png)

Code for this sample

Finally, the sample with MD5 hash 46D511A60A1877E1A26684338CF6A3D1 runs Python code downloaded from *https\[:\]//pastebin.com/raw/sVvZph7V.* This one is a proof of concept created to demonstrate the execution of potentially malicious code. The payload itself is not malicious.

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0d79857fd938487a.png "python-pickle-exploitation16")](https://media.kasperskycontenthub.com/wp-content/uploads/sites/43/2026/12/15201036/python-pickle-exploitation16.png)

## Malicious pickle file statistics for January through November 2026

|     |     |     |
| --- | --- | --- |
| **Month** | **Number of detections triggered on user devices** | **Number of unique malicious pickle files** |
| January | 198 | 29  |
| February | 1361 | 154 |
| March | 322 | 50  |
| April | 249 | 66  |
| May | 301 | 36  |
| June | 319 | 81  |
| July | 1059 | 513 |
| August | 1747 | 599 |
| September | 469 | 133 |
| October | 536 | 128 |
| November | 1026 | 288 |

Our products detect every sample discussed in this article, including those in the statistics, as `Trojan.Python.Agent.gen`.

## Conclusion

Major language model providers are gradually moving away from pickle in favor of safer formats such as JSON and safetensors. Yet our research shows that pickle is still very much part of attackers’ toolkit for building complex code execution chains. That’s why you need to carefully inspect every pickle file you download from a third-party source. The latest versions of Kaspersky home and business products, such as [Kaspersky Premium](https://www.kaspersky.com/premium?icid=gl_sl_kprem-lnk_sm-team_51b5ca323bc979b6) and [Kaspersky Endpoint Security](https://www.kaspersky.com/small-to-medium-business-security/endpoint-advanced?ignoreredirects=true), effectively detect threats in both standalone pickle files and programs packaged with PyInstaller.

## Indicators of compromise

### Reverse shells in AI models

[24299F5060A6236FF88AB2057F37CCAE](https://opentip.kaspersky.com/24299F5060A6236FF88AB2057F37CCAE/results/?icid=gl_sl_post-opentip_sm-team_588bd8317d8367b6&utm_source=SL&utm_medium=SL&utm_campaign=SL) 136.243.156.120\[:\]53252  
[991B5A9910DD0897672F677135A9EE6E](https://opentip.kaspersky.com/991B5A9910DD0897672F677135A9EE6E/results/?icid=gl_sl_post-opentip_sm-team_d2d3e81280af4cfc&utm_source=SL&utm_medium=SL&utm_campaign=SL) 136.243.156.104\[:\]24829  
[129D8504B6C2DCACC2D58AD24183F28E](https://opentip.kaspersky.com/129D8504B6C2DCACC2D58AD24183F28E/results/?icid=gl_sl_post-opentip_sm-team_53755f151accb69b&utm_source=SL&utm_medium=SL&utm_campaign=SL) 136.243.156.104\[:\]27303  
[F984E24930ED6FB4F94BE93C60C84A48](https://opentip.kaspersky.com/F984E24930ED6FB4F94BE93C60C84A48/results/?icid=gl_sl_post-opentip_sm-team_d9f23facb09aa266&utm_source=SL&utm_medium=SL&utm_campaign=SL) 128.204.218.63\[:\]61844  
[D9D8F097970610F8C1CB654F2FA2CDA4](https://opentip.kaspersky.com/D9D8F097970610F8C1CB654F2FA2CDA4/results/?icid=gl_sl_post-opentip_sm-team_c8b2145076781e76&utm_source=SL&utm_medium=SL&utm_campaign=SL) 91.185.189.19\[:\]61844  
[3F6A7475CCE2DC7D19BC393F4EB86207](https://opentip.kaspersky.com/3F6A7475CCE2DC7D19BC393F4EB86207/results/?icid=gl_sl_post-opentip_sm-team_2acab80b7b915d36&utm_source=SL&utm_medium=SL&utm_campaign=SL) 192.248.1.167\[:\]4242  
[F27B50DE271E886B0AB2EB426144BE4D](https://opentip.kaspersky.com/F27B50DE271E886B0AB2EB426144BE4D/results/?icid=gl_sl_post-opentip_sm-team_68ed8e3863a3c7dc&utm_source=SL&utm_medium=SL&utm_campaign=SL) 192.248.1.167\[:\]80  
[EA5927F1D03A5E9CF1F4D140E9987FA1](https://opentip.kaspersky.com/EA5927F1D03A5E9CF1F4D140E9987FA1/results/?icid=gl_sl_post-opentip_sm-team_21a169629ac02169&utm_source=SL&utm_medium=SL&utm_campaign=SL) 192.248.1.167\[:\]4242

### Shellcode in PyInstaller files

#### Stored in the executable script

[78AED7B0705EE345F927D96F0E2C6F81](https://opentip.kaspersky.com/78AED7B0705EE345F927D96F0E2C6F81/results/?icid=gl_sl_post-opentip_sm-team_adcbbaa22829b0de&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//125.34.198.147/XYFf  
[1D5A933BD2E5C0FFBAA1BBA5A8085F3A](https://opentip.kaspersky.com/1D5A933BD2E5C0FFBAA1BBA5A8085F3A/results/?icid=gl_sl_post-opentip_sm-team_c652eaf2396b22bd&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//10.96.137.135/NVXa  
[A4BE55834E30D708806F414431C8D2A6](https://opentip.kaspersky.com/A4BE55834E30D708806F414431C8D2A6/results/?icid=gl_sl_post-opentip_sm-team_32897d68a462ec9c&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//192.168.230.158/XZt7  
[CDC3D3710199EAC37EC8711A0B22498D](https://opentip.kaspersky.com/CDC3D3710199EAC37EC8711A0B22498D/results/?icid=gl_sl_post-opentip_sm-team_765ac80bd7bde364&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//192.168.10.141/QrFT

#### Downloaded from external servers

[AE1B5A9A2AB8EE6CDD4C6F24F1F4105](https://opentip.kaspersky.com/AE1B5A9A2AB8EE6CDD4C6F24F1F4105F/results/?icid=gl_sl_post-opentip_sm-team_0b4846bfd125385b&utm_source=SL&utm_medium=SL&utm_campaign=SL) F http\[:\]//114.116.227.194:10000/1.txt  
[ACB196B12DA39568E5260B54AA98440E](https://opentip.kaspersky.com/ACB196B12DA39568E5260B54AA98440E/results/?icid=gl_sl_post-opentip_sm-team_56b694ab77d6c631&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//114.116.227.194:10000/1.txt  
[AFAA2A54406B645E140A72CC6EDE8FD2](https://opentip.kaspersky.com/AFAA2A54406B645E140A72CC6EDE8FD2/results/?icid=gl_sl_post-opentip_sm-team_8d9986034f08db74&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//47.105.186.146:8080/shell.txt  
[7A430925EC0A659F10951AB1AFD77267](https://opentip.kaspersky.com/7A430925EC0A659F10951AB1AFD77267/results/?icid=gl_sl_post-opentip_sm-team_863fedde807e8e73&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//20.239.69.211:8001/test.html  
[44B8D4C1EC0C96876EB2C88A0E2B746F](https://opentip.kaspersky.com/44B8D4C1EC0C96876EB2C88A0E2B746F/results/?icid=gl_sl_post-opentip_sm-team_e306d5a5d8d49d82&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//47.112.242.70/code.txt  
[2B5748D1EE64A2AE2197E6E512EBA7AA](https://opentip.kaspersky.com/2B5748D1EE64A2AE2197E6E512EBA7AA/results/?icid=gl_sl_post-opentip_sm-team_85a65fcb8c2a84c3&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//42.193.97.228/shellcode.txt  
[8F7F73004A1B6831AC40A18DD8394A7D](https://opentip.kaspersky.com/8F7F73004A1B6831AC40A18DD8394A7D/results/?icid=gl_sl_post-opentip_sm-team_5777f998edc91036&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//8.140.31.4/a.html  
[10C50C794103CACDF73E9197DCD21CB3](https://opentip.kaspersky.com/10C50C794103CACDF73E9197DCD21CB3/results/?icid=gl_sl_post-opentip_sm-team_b20120ba1a6e25da&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//49.234.67.167/d41d8cd98f00b204e9800998ecf8427e.html  
[F11E538C403C773B86B774E06542F846](https://opentip.kaspersky.com/F11E538C403C773B86B774E06542F846/results/?icid=gl_sl_post-opentip_sm-team_bf4824ca76dba590&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//10.26.140.216:80/2.txt  
[49F1336D3E739947E825DF8DB0031376](https://opentip.kaspersky.com/49F1336D3E739947E825DF8DB0031376/results/?icid=gl_sl_post-opentip_sm-team_1b3b74b3f561d09a&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//10.10.10.137:8000/shellcode.bin  
[C498087E04E8D188F659E3AFD4A3B94E](https://opentip.kaspersky.com/C498087E04E8D188F659E3AFD4A3B94E/results/?icid=gl_sl_post-opentip_sm-team_afddfcc604b25c4b&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//192.168.206.150/payload.txt

### Shell scripts in pickle files

[ED16139DACE781005041578AE0D760EF](https://opentip.kaspersky.com/ED16139DACE781005041578AE0D760EF/results/?icid=gl_sl_post-opentip_sm-team_83addc3be4bcdcf9&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//5.78.73.122:81/private/bins.sh  
[0577DC67598587CB042F3F2E3F4B611D](https://opentip.kaspersky.com/0577DC67598587CB042F3F2E3F4B611D/results/?icid=gl_sl_post-opentip_sm-team_fe504d2526991c78&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//43.156.213.200:8899/u6rs/mr3045/cb?m=MARK&calc=42×101  
0 [0D3E394A6772D1CE995CF144B253773](https://opentip.kaspersky.com/00D3E394A6772D1CE995CF144B253773/results/?icid=gl_sl_post-opentip_sm-team_e68bb9db05491565&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//217.76.63.67:81/private/manager  
[68F8BF43CF72CDB0EF78EC6B21607B9F](https://opentip.kaspersky.com/68F8BF43CF72CDB0EF78EC6B21607B9F/results/?icid=gl_sl_post-opentip_sm-team_352c03991926909c&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//217.76.63.67:81/private/manager  
[D0171AD9A0A2C3DA0EAA361BE90A53C4](https://opentip.kaspersky.com/D0171AD9A0A2C3DA0EAA361BE90A53C4/results/?icid=gl_sl_post-opentip_sm-team_dfc582aad3f1d460&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//217.76.63.67:81/private/manager  
[D227F21791EED8E6C65D206C61897F01](https://opentip.kaspersky.com/D227F21791EED8E6C65D206C61897F01/results/?icid=gl_sl_post-opentip_sm-team_c73e3f14b67a61d0&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//217.76.63.67:81/private/manager  
[23304394A31721B54DB7265C5C53E75F](https://opentip.kaspersky.com/23304394A31721B54DB7265C5C53E75F/results/?icid=gl_sl_post-opentip_sm-team_9feb7f47d5e94dad&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//155.94.155.111:81/private/manager  
[C2B8A998030188C68CBD3DA27D83BDE4](https://opentip.kaspersky.com/C2B8A998030188C68CBD3DA27D83BDE4/results/?icid=gl_sl_post-opentip_sm-team_78558dd47cc6b608&utm_source=SL&utm_medium=SL&utm_campaign=SL) http\[:\]//155.94.155.111:81/private/manager

### Downloading a Python-based second stage

[F874AA1036DFE0CF6D9968E11943B012](https://opentip.kaspersky.com/F874AA1036DFE0CF6D9968E11943B012/results/?icid=gl_sl_post-opentip_sm-team_d34bfa4923927db3&utm_source=SL&utm_medium=SL&utm_campaign=SL) https\[:\]//eozlys11waso3oz.m.pipedream.net  
[07B9E2B8BE3BD690683EF0647C3B2034](https://opentip.kaspersky.com/07B9E2B8BE3BD690683EF0647C3B2034/results/?icid=gl_sl_post-opentip_sm-team_cf2eb10a54b99c96&utm_source=SL&utm_medium=SL&utm_campaign=SL) https\[:\]//tog.re/shuuush  
[024165B73797E5231A8802BB3CB96175](https://opentip.kaspersky.com/024165B73797E5231A8802BB3CB96175/results/?icid=gl_sl_post-opentip_sm-team_59e8925681ed77cc) http\[:\]//xj39k2update.pythonanywhere.com/a08d2hd8a2ha8dha22h8a0dda0dja02nmdai  
[46D511A60A1877E1A26684338CF6A3D1](https://opentip.kaspersky.com/46D511A60A1877E1A26684338CF6A3D1/results/?icid=gl_sl_post-opentip_sm-team_ee7deaf238c55b5b&utm_source=SL&utm_medium=SL&utm_campaign=SL) https\[:\]//pastebin.com/raw/sVvZph7V
