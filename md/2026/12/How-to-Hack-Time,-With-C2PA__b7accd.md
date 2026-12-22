---
title: How to Hack Time, With C2PA
source: https://www.da.vidbuchanan.co.uk/blog/hacking-time.html
source_host: www.da.vidbuchanan.co.uk
clip_date: 2026-12-22T10:30:01+08:00
trace_id: 6bb19c9b-b37b-4bd2-9e48-881d61d071f7
content_hash: 0b9b52997e1f66751f8cbeb8eaf05cd9ef5d724fb59e071ed14a49740ab02b18
status: synced
tags:
  - 协议分析
  - 密码学
series: null
feed_source: David Buchanan·硬件/软件逆向
ai_summary: C2PA 规范的 exclusions（排除区间）机制允许签名覆盖空字符串，因此可在时间戳签发后任意篡改图片，令“可信时间”证明形同虚设。
ai_summary_style: key-points
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43e75244-d011-81aa-9936-cde0f6c17cdf
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> C2PA 规范的 exclusions（排除区间）机制允许签名覆盖空字符串，因此可在时间戳签发后任意篡改图片，令“可信时间”证明形同虚设。
> 
> - **C2PA 的双签名结构：** 一个 manifest 通常包含 claim 签名（声明拍摄内容、GPS、时间）和 TSA 时间戳签名；后者通过 RFC 3161 由第三方服务器签发，本用于证明数据在特定时间点之前已存在。
> - **漏洞根源：** C2PA 允许声明任意字节范围不参与哈希计算。恶意签名者可以把整段文件排除，得到对空串的合法哈希 `47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=`（如何获取见 `openssl sha256 -binary /dev/null | base64`），再随意修改文件内容而不破坏任何签名。
> - **PoC 要点：** 作者先拍了一张彩票照片并取得真实可信时间戳，事后用 `c2patool -d` 可见 `exclusions` 覆盖 `start:0 / length:3995383`（整个文件长度），再改成开奖后的中奖号码——当前所有 C2PA 校验工具均未报警。
> - **该问题并非新发现：** Neal Krawetz 在 2025 年 6 月的 C2PA 缺陷清单中已指出“大范围排除区间”问题；本文的新角度是签名者**故意**使用大排除范围，而非偶然。
> - **难以简单修复的原因：** 排除机制本身有正当用途，例如 PNG 每块 CRC32 需在嵌入签名后修正，否则形成循环依赖；作者主张应按文件格式显式规定可排除区域，并由校验器强制执行。另注：Google Pixel 10 改用“设备端可信时间戳”，作者对此高度怀疑。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b495bf1aa2d456b6.jpg)

The most impressive hacking stunt from cinema history comes from [Kung Fury (2015)](https://www.youtube.com/watch?v=bS5P_LAqiVg), in which Hackerman hacks time itself. He uses this power to correct historic misdeeds. But what would *I* do with the ability to hack time? Personally I'm more afraid of the butterfly effect, so I'd just go back a few hours to tell myself the winning lottery numbers.

As it happens, that's exactly what I did, according to the cryptographically unforgeable C2PA metadata of this image:

[![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e663c370bfa2b17c.jpg)](https://verify.contentauthenticity.org/?source=https%3A%2F%2Fretr0.id%2Fstuff%2Fnocors%2FPXL_20260828_135842548.jpg)

Yes, you can tell it's photoshopped. I'm not trying to do actual lottery fraud here.

You can verify the C2PA metadata including the timestamp at [https://verify.contentauthenticity.org/](https://verify.contentauthenticity.org/) (if you're reading this in the future, maybe they've introduced mitigations).

You can confirm that those are the winning lottery numbers, shown hours before the draw time, at [https://www.euro-millions.com/results/28-08-2026](https://www.euro-millions.com/results/28-08-2026).

## Background

A typical C2PA manifest contains two signatures. The first is the "claim" signature, and in the case of a camera app the claim might be something like "this is a captured photograph, taken at these GPS coordinates, at this time" (except expressed more formally, per the C2PA spec).

In my [previous article](https://www.da.vidbuchanan.co.uk/blog/android-c2pa.html) I showed that the claim signature is approximately worthless, and we can sign whatever claims we like (at least, we can in the case of flagship C2PA implementations like the Google Pixel Camera app).

But there's usually a second signature, from a Time Stamp Authority (TSA), and this one is more interesting. We don't trust devices to tell their own time, so instead a remote server is consulted, via the [RFC 3161](https://www.rfc-editor.org/info/rfc3161/) protocol. The server sends back a signature that asserts "yes, I saw this hash at this timestamp", and this response is embedded into the C2PA metadata. As long as we trust that the server isn't misbehaving, this proves that the data being signed existed at-or-before the specified timestamp. The TSA acts like an independent witness.

For the Pixel 10, Google [decided](https://security.googleblog.com/2025/09/pixel-android-trusted-images-c2pa-content-credentials.html) that devices can in fact be trusted to tell their own time. I have not evaluated their "on-device trusted time-stamp" implementation yet, but I'm highly sceptical of it.

Despite this, in this article we will not be attacking the TSA: we assume it functions as advertised.

## It's Time-Hacking Time

If the TSA mechanism is secure, how are we going to hack time?

We're going to use my favourite bug class: the **spec footgun**.

The footgun is as follows: C2PA allows for arbitrary "exclusions". These are byte ranges within the file which are excluded from signature calculations. Yup. Really. This is already known (it's literally in the [spec](https://spec.c2pa.org/specifications/specifications/2.4/specs/C2PA_Specification.html)), but for some reason nobody's done anything about it yet.

In fact, Dr. Neal Krawertz explicitly called it out in his " [Big Bulleted List](https://hackerfactor.com/blog/index.php?/archives/1069-The-Big-Bulleted-List.html) " of C2PA flaws published June 2025:

> -   **Large exclusion range.** The manifest typically excludes a very large byte range from the signatures. Any excluded bytes can be altered without detection.

The only new angle here is that a malicious signer can *deliberately* use a large exclusion range, rather than merely doing so incidentally. We can exclude the entire file, to produce an entirely valid signature over an empty string. This allows the file to be tampered with after the fact, without invalidating the signature, *and* without invalidating the TSA's timestamp proof.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/36dc155bf8054afc.jpg) *Time status: Hacked*

So I really did take a picture of *a* lottery ticket, and attach a valid C2PA signature with a valid trusted timestamp. But I crafted the manifest to exclude the whole file, allowing me to photoshop it (poorly) after the numbers were announced, without invalidating any of the signatures.

Using `c2patool -d` to dump the manifest of my PoC file, we can see the important part:

|     |     |
| --- | --- |
| ```<br>1<br> 2<br> 3<br> 4<br> 5<br> 6<br> 7<br> 8<br> 9<br>10<br>11<br>12<br>``` | ```<br>"c2pa.hash.data": {<br>  "exclusions": [<br>    {<br>      "start": 0,<br>      "length": 3995383<br>    }<br>  ],<br>  "name": "jumbf manifest",<br>  "alg": "sha256",<br>  "hash": "47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=",<br>  "pad": []<br>},<br>``` |

`3995383` is the length of the entire file, and `47DE...uFU=` is the hash of an empty string:

```
$ openssl sha256 -binary /dev/null | base64
47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=
```

The claim signature is over that hash, and the timestamp signature is over the claim signature. We're effectively signing nothing at all, but as of today all the C2PA verification tools I can find don't flag anything as unusual.

## Can it be fixed?

Not easily! Sure, it's trivial to detect when the *entire* file has been excluded and report it as invalid, but what if only a small part is excluded? How do you tell whether it's something harmless, or something that could completely change the appearance of the image if modified? (See MD5 hash collision [PoCs](https://github.com/corkami/collisions#jpg) for examples of the latter).

My first draft of this post ended here with "My recommendation is that the exclusion feature should be excluded from the C2PA spec," but it's not that simple!

The main reason exclusions exist in the first place is that certain file formats effectively require it. For example in [PNG files](https://www.da.vidbuchanan.co.uk/blog/hello-png.html), each chunk has a CRC32 checksum, which needs to be corrected after the signature has been embedded into the file. This would create a circular dependency, unless the CRC32 is excluded from the signature's coverage (ignoring clever mathematical tricks that could avoid invalidating the CRC).

With that in mind I think the right solution here is to carefully and explicitly specify which parts of a file are allowed to be excluded, for each supported file format, and require that verifiers enforce these constraints.
