---
title: 【微信】sideslip：一个把多项已知规避技术拼进代理 DLL 的 shellcode 加载器
source: https://mp.weixin.qq.com/s?__biz=Mzk2NDg3NTc1Mg==&mid=2247486151&idx=1&sn=b8fc86d0dd9a3de5b192e4b25c895d6f&chksm=c53c664b4b7b60d788a59ec35b844afd9411e74985fbdb177440cdaccbc5b29bab6b5c24a7e0
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:08:47+08:00
trace_id: 0172ff3a-9faf-4fea-822c-4b5fab584483
content_hash: e313b09ba398080cce3e670fa8b52a68ebff7dc4377625a63ab76a1c4b73974e
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·红队工坊（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-81a3-b404-e5b56ebe732e
ioc: null
---

## 序

sideslip 是来自于 plumotter/sideslip DLL代理shellocde加载器，Windows x64 代理 DLL 形式的 shellcode 加载器。仓库 2026 年 12 月 10 日创建，截至 12 月 11 日 11 star、1 fork、5 次提交、MIT 协议。源码约 2,551 行，分散在 source/ 下的 sideslip.c、stomp.c、telemetry.c、syscalls.S 等文件，外加 build.py、sideslip_codec.py、pe_tamper.py 三个构建脚本。

## 它做的是什么

输入一个原始 shellcode 文件，输出一个 DLL。DLL 默认名 libnettle-8.dll，导出转发给真实库，自身携带加密后的 shellcode，在宿主进程加载时执行。

使用方式：把输出 DLL 改名为 libnettle-8.dll，真实库改名为 libnettle_8.dll，两者放在导入该名字的宿主程序旁边，启动宿主。作者给出的宿主是 FileZilla 的 fzsftp.exe，理由是它导入 libnettle-8.dll。构建本身不负责配好这对文件。

## 技术链

加载器分五个环节，全部是已知技术，作者在 README 中也明确写了这一点。

第一，DLL 侧载加代理。DLL 从 DllMain 启动，解析 ntdll（按哈希名），起一个工作线程，返回 TRUE，宿主继续运行。导出全部转发给真实库，宿主功能不受影响。

第二，导入表干净。导入表只有 KERNEL32 和 msvcrt 两个 DLL、24 个普通函数。敏感 API 包括 fiber 相关和子进程创建相关，全部在运行时按哈希查 ntdll、kernelbase、kernel32 的导出表解析，不经过导入表，不经过被 hook 的导入。

第三，载荷加密加 PE overlay。构建时每份先压缩，再用新生成的 ChaCha20 密钥和 nonce 加密，构建脚本做往返验证。密文放在 PE 最后一个节之后，也就是 overlay 区域，不在任何节的哈希范围内。运行时从 16 字节 trailer 定位胶囊，执行前用 SHA-256 对照写死在二进制里的值校验。

第四，模块践踏。shellcode 复制进一个已签名系统 DLL 的映像映射视图里执行，内置候选列表包括 wintypes.dll。执行页的 backing 文件是微软签名的模块。找不到可用目标时回退到私有分配直接执行 RX，不实现 RWX。

第五，间接系统调用加返回地址欺骗。系统调用经 ntdll 规范导出位置里的 syscall;ret 小工具进入内核，调用指令本身不在加载器的.text 里。被 hook 的 ntdll 存根从磁盘读一份干净镜像恢复。返回地址欺骗用 trampoline 预先压入一串取自 ntdll、kernelbase、kernel32 的 ret 位置，栈回溯在系统调用之上看到的每一跳都是签名模块代码。另有 ETW 事件写入和 AMSI 扫描入口的经典 ret 补丁，以及执行前强制统一 AMSI 状态。作者自述这两处没什么特别。

## 构建

Linux 或 WSL 下需要 cmake、mingw-w64、python3 加 pefile：

```
./build.sh /path/to/payload.bin build/out.dll
```

也支持 build.bat、build.py、make artifact，以及 Docker 构建。验证环境为 Windows 11 x64，Windows 10 作者认为应该支持，未验证。返回地址欺骗假设没有强制 CET。

## 检测角度

这个加载器没有新技术，价值在组合方式。检测可以从五个点入手。

一，代理 DLL 本身。libnettle-8.dll 与 libnettle_8.dll 成对出现，且前者导出转发、后者是真实库，宿主目录下出现这种配对即异常。fzsftp.exe 旁边出现非 FileZilla 签名的 libnettle-8.dll 直接命中。

二，overlay 载荷。DLL 文件末尾在最后一个节之后有额外数据，16 字节 trailer 结构固定，文件大小与节表总和对不上。静态扫描可以直接算这个差值。

三，执行页来源。shellcode 在签名系统模块的映像视图里执行，执行页的 backing 是 wintypes.dll 这类系统模块，但线程起始地址和调用栈不在该模块的正常代码路径上。结合线程创建来源看，比只看内存页属性有效。

四，系统调用来源。syscall 指令在 ntdll 规范导出位置，不在加载器.text。只 hook ntdll 存根入口的方案会被磁盘镜像恢复绕过，检测需要同时看调用栈和返回地址链。

五，行为时序。加载器在 DllMain 里起线程，大量 sleep 拖延，ETW 和 AMSI 入口被 patch。单点都不致命，组合出现时可信度上升。

## 局限

仓库只有 5 次提交，12 月 10 日刚创建，没有 release，没有第三方验证记录。作者自述已对商业杀软验证过，但没有给出引擎名、版本、检出结果。demo 只有一段 gif 和 mp4，没有可复现的测试记录。

技术上，返回地址欺骗在强制 CET 环境下失效，ETW 与 AMSI 的 ret 补丁是公开的已知手法，防御方已有对应检测。模块践踏依赖内置候选列表，目标系统上候选模块不存在或不可写时回退到私有 RX 分配，隐蔽性下降。

只在自己拥有或已获书面授权的系统上测试。加载器本身不是 C2，交付的只是执行 shellcode 的壳。

## 参考链接

仓库：https://github.com/plumotter/sideslip

FileZilla sftp 组件说明见仓库 README，宿主选择与配对文件设置以仓库说明为准。
