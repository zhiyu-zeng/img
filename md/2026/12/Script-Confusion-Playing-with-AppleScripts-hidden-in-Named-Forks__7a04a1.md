---
title: "Script Confusion: Playing with AppleScripts hidden in Named Forks"
source: https://pberba.github.io/security/2025/11/15/playing-with-hidden-applescripts/
source_host: pberba.github.io
clip_date: 2026-12-21T10:36:43+08:00
trace_id: 825f271c-1641-4304-a716-3e0b7a7b0603
content_hash: 6e34cf81749b7e4b44257e6b40495b191c513cf8d20adcdc465bdbba7a69f100
status: synced
tags:
  - 恶意样本
  - macOS安全
series: null
feed_source: pberba·macOS恶意软件分析
ai_summary: "**TL;DR:** 在 macOS 上，当文件资源叉（resource fork）中存在编译后的 AppleScript 时，`osascript` 会隐式地优先执行这份隐藏脚本；而此时文件正文内容与 MD5 哈希保持不变。"
ai_summary_style: key-points:weak
images_status:
  total: 11
  succeeded: 11
  failed_urls: []
notion_page_id: 43d75244-d011-810a-bffe-f5a6fba25d06
ioc:
  cves: []
  cwes: []
  hashes:
    - 95504cde5ca293ce1085282d58c6caaa
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> **TL;DR:** 在 macOS 上，当文件资源叉（resource fork）中存在编译后的 AppleScript 时，`osascript` 会隐式地优先执行这份隐藏脚本；而此时文件正文内容与 MD5 哈希保持不变。
> 
> - **复现手法：**先用 `osacompile -x -r scpt:128 -o good.scpt bad.scpt`，把恶意编译脚本写入好脚本的 rsrc 资源叉；随后 `md5 good.scpt` 的结果不变，执行 `osascript good.scpt` 却会运行隐藏载荷。可用 `xxd` 等工具进一步查看 `good.scpt/..namedfork/rsrc`。
> - **与传统不同的是：**与此前“资源叉藏载荷”样本不同（如 SentinelOne S1 与 Lazarus 的 RustyAttr），这种用法中的载荷**无需手工提取**，`osascript` 会自动发现并执行，也不必显式引用 `..namedfork/rsrc`。
> - **底层机制：**资源叉是已弃用的旧特性，目前只为了向后兼容而保留，专门文档很少；测试显示，编译脚本始终优先于数据叉。
> - **分析盲区：**通过网页 UI 把 plain 脚本上传到 VirusTotal 时，VirusTotal 只检查数据叉，隐藏载荷会被剥离；`osacompile` 同样优先读取资源叉，因此 IDE 中看到的源码可能并非实际被编译的内容。
> - **任意文件载体：**编译脚本同样可以植入 png 等任意文件的资源叉，然后用 `osascript image.png` 加载执行；脚本也能用 `run script` 或 `load script` 间接加载子脚本。
> - **检测建议：**用 `xattr -r <dir> | grep ResourceFork` 找出含资源叉的文件，再用 `yara rule.yar <file>/..namedfork/rsrc` 扫描其中的资源叉。注意，zip 与 DMG 中的资源叉形态不同，分别为 `__MACOSX/._<file>.scpt` 与 `<file>:rsrc`；`zip` 可能剥离扩展属性，`unzip` 则可保留它们。核心措施仍是监控 `osascript` 和 Script Editor 的行为。

#### Intro to hiding compiled Applescripts in resource forks

I’ve been collaborating with [sysop_host](https://0x626c6f67.xyz/). He described a technique on [hiding compiled applescripts in a file resource fork](https://0x626c6f67.xyz/posts/hiding-compiled-applescripts/). In this blog, we’ll go through some interesting some implications of this.

## 复现命令与步骤

Below are some commands that will help illustrate the technique. ([For more details see](https://0x626c6f67.xyz/posts/hiding-compiled-applescripts/#resource-forks)).

```bash
echo "do shell script \"echo '<INSERT BAD HERE>'\"" > bad.scpt
echo "do shell script \"echo good\"" > good.scpt              
# 95504cde5ca293ce1085282d58c6caaa
md5 good.scpt

# Compile bad.scpt into the resource fork
osacompile -x -r scpt:128 -o good.scpt bad.scpt 
# Should still be 95504cde5ca293ce1085282d58c6caaa
md5 good.scpt                                   

# Inspect good.scpt (cat, strings, etc)
xxd good.scpt

# Running good.scpt will execute compiled bad.scpt instead
osascript good.scpt
```

The commands above do the following:

1.  Create two scripts `bad.scpt` and `good.scpt`
2.  Compile `bad.scpt` into the resource fork of `good.scpt`
3.  Inpsect the contents of `good.scpt` and see that both the data and the hash are unchanged
4.  If you execute `osascript good.scpt`, the hidden payload is what is executed.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/28aaa696baf8feb4.png)

We can see the the hidden AppleScript in `good.scpt/..namedfork/rsrc`

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7b8dffecd90cfb3b.png)

## 与既有技术的差异

The usage of named forks is not new. S1 has previously analyzed [a sample hides a second payload in the named fork.](https://www.sentinelone.com/labs/resourceful-macos-malware-hides-in-named-fork/). Another similar example is [RustyAttr](https://www.group-ib.com/blog/stealthy-attributes-of-apt-lazarus/), where scripts were stored in the extended attributes. A notable difference between previous examples and this techinque, is that the payload doesn’t need to be extracted from the resource fork or extended attribute. It looks like `osascript` will automatically detect the hidden payload and execute it.

There isn’t a lot of documentation on this. Based on [AppleScript Definitive Guide - Compiled Script File Formats](https://litux.nl/mirror/applescriptdefinitiveguide/applescpttdg2-CHP-3-SECT-5.html#applescpttdg2-CHP-3-SECT-5.1) the use of resource forks is a legacy feature that has been deprecated but supported for backwards compatibility. At the time of writing, our testing finds that the compiled applescript always takes priority over the original file.

With this, we will go through some observations that we’ve had while playing around this this.

#### Example 1: Difference between read vs run

Similar to the example in the introduction, if the data in the file is another AppleScript (plaintext or compiled), this is ignored.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4e18d431f3331747.png)

This can be an interesting gotcha since an analyst can find themselves analyzing some file, not knowing the the real payload is hiding in the resource fork. Moreover, if the analyst tries to upload the `update_plain.scpt` through the VirusTotal over the web UI, only the data fork will be be analyzed and the hidden payload is stripped in the process.

#### Example 2: Difference between read vs compile

## osacompile 的资源叉优先

Something we came across by accident, it looks like even `osacompile` prioritizes the resource fork over the data fork. The file you are inspecting in a text editor or IDE would be different from what is actually compiled by `osacompile`.

In this example, we use the `good.scpt` that already has the hidden applescript.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/059855b861b35d25.png) *The compiled output differs from the source code*

#### Example 3: Hidden in misc files

## 任意文件类型承载

This method extends even to all types of files (images, pdfs, txts, etc). In the example below, if an compiled AppleScript is hidden in the resource fork of an image, then this image can be used to load and run applescripts.

```
osacompile -x -r scpt:128 -o image.png bad.scpt      
osascript image.png
```

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c63bedbbe0d07768.png)

#### Example 4: Loading scripts

This is just an extension of `case 1`. Applescripts can load/run other applescripts using `run script` or `load script -> run`.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/50e0caab4284c9d5.png)

`run script` is used by this sample [31cd….a6c6](https://www.virustotal.com/gui/file/31cd55a2f96f6d760653c28699c18589cf2e7d39a0f257579f587f3dce03a6c6). And if this DMG used this method, the analysis could have missed this since most analysis would have scanned the only data of the files

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a19f90939dffa03a.png)

And in this example, the resource forks were not scanned (well they didn’t have anything)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bd0f14d90a17be60.png)

#### Other notes

Unlike in [S1’s sample](https://www.sentinelone.com/labs/resourceful-macos-malware-hides-in-named-fork/) and [RustyAttr](https://www.group-ib.com/blog/stealthy-attributes-of-apt-lazarus/), malware that would use this technique don’t need to reference the `<file>/..namedfork/rsrc` directly since it’s all done implicitly. However, it’s not rare for compiled AppleScripts to have a resource forks. For example if a compiled AppleScript is created with `Script Editor`, it will have a resource fork. What is probably rare is compiled AppleScripts in resource scripts, but because it’s not common for these to be scanned, it’s hard for me to really say.

## 检测与扫描方法

You can scan files with resource forks by

```
xattr -r <dir> | grep ResourceFork
```

You can try to scan resource fork directly

```
yara rule.yar <file>/..namedfork/rsrc
```

If you are analyzing a zip, use a tool that doesn’t set the extended attributes, like `unzip`.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b706220143a89197.png)

Since the extended attributes are extracted as files, then they can be scanned like regular files. Note that the format of `<file>/..namedfork/rsrc` is different to `__MACOSX/._<file>.scpt` if its in a zipped file and `<file>:rsrc` if its in a DMG.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/303a948963cb1cdf.png)

Be careful how you collect your artefacts. Some CLI tools like `zip` may strip extended attributes from the files while processing the files.

On top of what was suggested in the [previous blog](https://0x626c6f67.xyz/posts/hiding-compiled-applescripts/#detection), I think, this just goes back to monitoring `osascript` and `Script Editor` behavior, and if in the future I encounter a sample where I the behaviour doesn’t match the what in the file, I’ll take a peak and see if there’s anything hinding in extended attributes or the resource fork.
![Pepe Berba](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f747bcb1dcb97dd.png)
