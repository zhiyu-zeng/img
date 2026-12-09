---
title: BLOG
source: https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex-en/
source_host: devco.re
clip_date: 2026-12-09T19:40:59+08:00
trace_id: 1406e3fb-d004-413e-b1da-ed19d7424974
content_hash: 40269628d62fc309705455c5bb96347ea40b603b56663ad0ed4901aa3d0ef541
status: synced
tags:
  - 漏洞分析
  - AI辅助逆向
series: null
feed_source: DEVCORE
ai_summary: LLM 已能自动挖洞并写利用，但本文展示的核心漏洞实际是已修复的 1-day（CVE-2026-20664），靠 DFG 变体与人工 PAC 绕过才拿下 Safari。
ai_summary_style: key-points
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43175244-d011-816f-85cc-c801db07c8b6
ioc:
  cves:
    - CVE-2024-27834
    - CVE-2026-20664
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> LLM 已能自动挖洞并写利用，但本文展示的核心漏洞实际是已修复的 1-day（CVE-2026-20664），靠 DFG 变体与人工 PAC 绕过才拿下 Safari。
> 
> - **参赛限制：** 团队备好 15 个目标的利用，最终只获批 4 个 token（浏览器、OS、Exchange、SharePoint）；因 Edge 全链 17.5 分远高于 Safari 的 7.5 分，Safari 利用未能上台演示。
> - **首个漏洞（1-day）：** 触发 bounds-checking grow 时 `ArrayBufferContents` 只更新 `m_memoryHandle`/`m_jsizeInBytes` 而不更新 `m_data`，产生稳定可重复的 WASM 内存 UAF；但实为几个月前已修复的 CVE-2026-20664，被误标为越界写。
> - **逃逸与提权：** 改写 `ScopedArguments` 的 `ScopeOffset` 槽位号越界访问 `Heap::cellSpace`，再用数据与元数据线性排布的 `JSWebAssemblyArray` 构造 addrof/fakeobj。
> - **第二个漏洞（DFG 变体）：** DFG 优化把 TypedArray 的 `m_vector` 误标为 `ConstantStoragePointer`，热函数后再触发 grow 仍用旧地址，形成新的 UAF；热身上下文约 20 万次迭代即可。
> - **AAR/AAW 与 PAC：** 复用 DarkSword 技巧（JSString/StringImpl 读、JSArray named-property Butterfly 写、清 `m_isSafeToCollect` 防 GC 崩溃）；PAC 绕过由 @h3xr4bb1t 受 CVE-2024-27834 启发完成，当时 LLM 仍无法自动发现。

[Tech Editorials](https://devco.re/en/blog/category/Tech%20Editorials) [#Pwn2Own](https://devco.re/en/blog/tag/Pwn2Own/) [#Safari](https://devco.re/en/blog/tag/Safari/) [#WebKit](https://devco.re/en/blog/tag/WebKit/) [#RCE](https://devco.re/en/blog/tag/RCE/) [#Vulnerability](https://devco.re/en/blog/tag/Vulnerability/) [#AI](https://devco.re/en/blog/tag/AI/)

## Pwn2Own Berlin 2026: How Did We Hack WebKit with and without Codex

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/40ae0b9fa744a028.png)

* * *

[English Version](https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex-en/), [中文版本](https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex/)

## Prologue

The LLMs are starting to become good at finding vulnerabilities and writing exploits this year, which lowers the time and experience needed compared to the past. We can see a clue at Pwn2Own Berlin this year. Pwn2Own hit the maximum capacity for the first time in its 19-year history!

There are so many reasons why there are so many people who have exploits for Pwn2Own this year, I think there are mainly three reasons:

1.  Some targets are really easy: you can use LLMs to find vulnerabilities with simply one prompt. But you likely got the same vulnerability as other teams.
2.  LLMs can help narrow the experience gap: some targets are huge, with lots of components, and their architectures are complex. That needs some experience to know where to start. But LLMs can help to some extent, because they read code super fast.
3.  Some “textbook” bugs are still there simply because no one has taken a look: some bugs are not that complex, they were not found just because of the complexity of the software, so people didn’t check those places carefully yet.

So, how did the ZDI decide who can participate in Pwn2Own this year? They did it by clarifying the attack scenario by asking a lot of questions. They want to ensure that if they pick you, you have a good chance of success on stage.

And although we prepared exploits for 15 targets:

-   Web Browser - Microsoft Edge (Chromium) w/ Sandbox Escape
-   Web Browser - Apple Safari w/ Renderer Only
-   Server - Microsoft Exchange
-   Server - Microsoft SharePoint
-   Local Escalation of Privilege - Red Hat Enterprise Linux for Workstations
-   Local Escalation of Privilege - Microsoft Windows 11
-   Local Escalation of Privilege - Apple macOS
-   AI Database - Oracle Autonomous AI Database
-   Coding Agent - Anthropic Claude Code
-   Coding Agent - OpenAI Codex
-   Coding Agent - Cursor
-   Local Inference - Ollama
-   Local Inference - LiteLLM
-   Local Inference - LM Studio
-   NVIDIA - Megatron Bridge

We were only allowed to demonstrate four of them, we got 4 tokens:

-   A registration token for Browser
    -   We can choose to attack Edge or Safari
-   A registration token for OS
    -   We can choose to attack RHEL or Windows
-   A registration token for Exchange
-   A registration token for SharePoint

Since the exploit for Edge is the brilliant full-chain exploit from Orange Tsai, which scores 17.5 points compared to Safari’s 7.5 points, the decision is obvious. Thus, we didn’t have a chance to demonstrate this exploit on stage.

We used GPT 5.4 (with guardrails) to find the vulnerabilities except the PAC bypassing, and just like most people, we don’t have those fancy models willing to do anything for us. And as the old saying goes:

> “Premature optimization is the root of all evil”
> 
> — Donald Knuth

Right, so we just slammed a simple prompt, something like `There are critical vulns … Go!`, to tell the LLM to find a vulnerability. Then we got the first vulnerability to exploit!

## The First Vulnerability: WASM Memory UAF

When we wrote some JavaScript like the following to allocate memory for WASM.

```javascript
// 1. Allocate 1 page (64 KiB) initially, max 2 pages (128 KiB)
const memory = new WebAssembly.Memory({ initial: 1, maximum: 2 });

// 2. Create a TypedArray view over the underlying ArrayBuffer
const uint32View = new Uint32Array(memory.buffer);
const uint8View = new Uint8Array(memory.buffer);

// 3. Write data using the 32-bit view
uint32View[0] = 0x12345678;
uint32View[1] = 42;
```

The corresponding object for `memory` in JSC is `JSWebAssemblyMemory`, the backing store is managed by the `BufferMemoryHandle`. And the `JSWebAssemblyMemory` also has an `ArrayBuffer` member to support the memory view, a `TypedArray` view in this example, in JavaScript. It can be illustrated like this:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0c3b449a61542212.png)

The point of the vulnerability is the `m_data` in `ArrayBufferContents`.

The vulnerability happened when someone tried to grow the size of memory. There are two ways to grow memory: signaling grow and bounds-checking grow.

In signaling grow, only the memory size is updated because the space for that memory was preserved at the beginning when `new WebAssembly.Memory({ initial: 1, maximum: 2 });` was executed, there is no need to move the buffer. It only needs to update the size to enable more memory.

The other mode is bounds-checking grow, which would trigger the vulnerability. In bounds-checking grow, JSC allocates a new `BufferMemoryHandle` that points to a new buffer for memory growth and updates `m_memoryHandle` and `m_jsizeInBytes` in the `ArrayBufferContents`. Right, it never updates `m_data`, which gives us a powerful UAF.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5fe2624683fd03a5.png)

To exploit this UAF, we only need to declare a `TypedArray` view in JS, then any read/write operation on the `TypedArray` would manipulate the freed memory. What’s more, because the memory size has been updated, we can control not only the freed memory itself, but also the next few pages of the freed memory.

The size of a WASM page here is 64 KiB, and because the vulnerability is very stable, we can trigger it multiple times, the actual memory size that we can control is “how many times you trigger the vulnerability” times 64 KiB. And that’s powerful.

### Escaping from Gigacage by ScopedArguments

The next step is to escape the primitive gigacage. The pointers we mentioned are actually not real pointers, they are just offsets in the Gigacage, so we can’t write outside the Gigacage. And most objects in Gigacage are just some data or buffer, there is no metadata used by the JavaScript engine there, so you can’t use them to upgrade your exploitation to gain an addrof or a fakeobj primitive.

There are still some objects in Gigacage that might help us to escape from Gigacage. The `ScopedArguments` is one of them, it’s the implementation of [the arguments object](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Functions/arguments) in JSC. Here is an example of the arguments object:

```javascript
function demo(x) {
    function getX() { return x; }
    // In non-strict mode, mutating the 'arguments' object also updates 
    // the corresponding named parameter ('x' becomes 7)
    arguments[0] = 7;

    // Returns the updated value of 'x'
    return getX();
}

// Passes 1 as the initial value of 'x', which gets overwritten to 7
demo(1); // 7
```

From the JSC aspect, when we access the ‘i’th element of the arguments object in JavaScript, the JSC will look up the `ScopedArgumentsTable` to find the slot number in `ScopeOffset`, let’s assume the slot number is k here. Then JSC uses slot k to access the variable in `JSLexicalEnvironment`. What helps us escape Gigacage is that `ScopeOffset` is in Gigacage, while `JSLexicalEnvironment` is in `Heap::cellSpace`.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2fbab9569fc23bb0.png)

Now, if we can use the UAF vulnerability to overwrite the slot number in `ScopeOffset` to a number larger than the size of the `variables` array in `JSLexicalEnvironment`, we can access those juicy objects in `Heap::cellSpace`.

### The addrof and fakeobj primitive

We can access objects in `Heap::cellSpace`. Then, we leveraged `JSWebAssemblyArray` to gain the addrof and fakeobj primitive because the data and metadata of `JSWebAssemblyArray` are linear in memory, there is no need to construct an extra butterfly or deal with some complex structure. It’s a good object for exploitation.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6d1e4ac4caa61948.png)

We have an addrof primitive by:

1.  Overwriting the slot number in `ScopeOffset`, so accessing an element in arguments would actually access the element in `JSWebAssemblyArray`. For example, we can make accessing `arguments[0]` point to the element in `JSWebAssemblyArray` with index `0`.
2.  Assigning the object you want to get the address to arguments, like `arguments[0] = String("NiNi");`.
3.  The `JSValue`, which is the address of the string here, of `String("NiNi")` would be stored in the `JSWebAssemblyArray`.
4.  Combining the values of elements at indices 0 and 1 in `JSWebAssemblyArray`, you now get the address of `String("NiNi")`.

And you can also get a fakeobj primitive by reversing steps 2~4: put the object you want to fake in `JSWebAssemblyArray`, then take it out from the argument object like `fakeobj = arguments[i];`.

### Here we go again

As always, we found something weird or unexpected before we had a chance to get on the Pwn2Own stage. When we ran the exploit on the latest version of Safari, it failed.

Then I suddenly realized that I cloned the main branch of the WebKit github repository accidentally 🤡. For those who have never cloned WebKit, the main branch isn’t the code used by the latest Safari, and Safari has lots of patches that won’t be merged into the main branch immediately.

And yes, the vulnerability we found was actually fixed a few months ago, it is [CVE-2026-20664](https://support.apple.com/en-hk/126792#:~:text=CVE%2D2026%2D20664). So what we found was a 1-day.

By the way, we found it was mislabelled as an out-of-bounds write, and Ron Masas of Imperva also found the vulnerability independently. They wrote a [blog](https://www.imperva.com/blog/hacking-safari-with-gpt-5-4/) about it, but only used the vulnerability to defeat cross-origin.

## The Second Vulnerability: WASM Memory UAF again

But we quickly found the second vulnerability. It turned out that although the vulnerability was fixed, a variant still existed in DFG. DFG is an optimization tier of JSC. When a function is hot, meaning it has been executed many times, JSC wants to optimize that piece of code, and the DFG is where WebKit uses data flow graph IR to optimize hot code.

As we mentioned earlier, `ArrayBuffer` exists for memory views like `TypedArray`. During `TypedArray` initialization, JSC copies `m_data` from `ArrayBuffer` to the `TypedArray` ’s `m_vector`. Thus, they point to the same address in Gigacage.

The bug occurs when a function is hot, and JSC tries to optimize it with DFG. The member `m_vector` of `TypedArray` is falsely labeled as `ConstantStoragePointer`, so the DFG thinks `m_vector` always points to the same address.

Thus, if we trigger bounds-checking grow after DFG optimization, the buffer gets a new address. The `m_data` would be updated, since the old vulnerability has been fixed. But because the DFG thought `m_vector` wouldn’t be updated, it still used the old address, causing the UAF.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1fcd0bdde169816c.png)

The vulnerability is on the same path as the first vulnerability, so the exploit still worked. All we need to do is warm up a function that read/write the `TypedArray`, which triggers the buggy optimization in DFG, then we can have the addrof and fakeobj primitives again.

```javascript
function warmUp() {
    for (let i = 0; i < 200_000; i++)       
    {
      // read/write the TypedArray
    }
}

// then make the memory grow here
```

### Arbitrary Address Read/Write

Shout out to @Sil3nt_root for his brilliant [Analysis of DarkSword](https://github.com/RRR3d/DarkSword). It’s not trivial to gain arbitrary address read/write even with addrof and a fakeobj primitive. We just reused the tricks of DarkSword here:

-   Use JSString/StringImpl for arbitrary address reads (AAR).
-   Use a JSArray named-property store through its Butterfly for arbitrary address writes (AAW).
-   Unset `Heap::m_isSafeToCollect` to prevent GC-related crashes.

## Demo

To really control the program counter of Safari, we need PAC bypassing, but we don’t have much space in this article, we suggest you watch the [video of the POC conference](https://youtu.be/qNzEr_LwTM4?si=TIXfeec42OIKx_Am&t=1231) to learn the details of the PAC bypassing we used here, which was found by @h3xr4bb1t. He was inspired by CVE-2024-27834 from Manfred Paul (@\_manfp), and LLMs at the time still couldn’t identify the PAC bypass, so watch the video to see how @h3xr4bb1t solved the puzzle.

Here is the exploit demo where we print the content of `/etc/passwd`. (Still in a sandbox, it’s a requirement for the Pwn2Own event)
