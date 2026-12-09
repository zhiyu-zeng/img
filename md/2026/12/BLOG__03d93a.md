---
title: BLOG
source: https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex/
source_host: devco.re
clip_date: 2026-12-09T19:39:20+08:00
trace_id: d20fc20f-d447-4c97-8ef5-f642912d8608
content_hash: be650f724f0179fbf1e2200b43624a64358fadb297a65fde3cdb0397a3cc3899
status: synced
tags:
  - 漏洞分析
  - AI辅助逆向
series: null
feed_source: DEVCORE
ai_summary: 团队用带护栏的 GPT-5.4 挖出两个 WebKit WASM UAF，串成 Safari RCE；因名额与分值，Pwn2Own 现场改打 Edge。
ai_summary_style: key-points
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43175244-d011-815a-9746-fd17f14776bc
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
> 团队用带护栏的 GPT-5.4 挖出两个 WebKit WASM UAF，串成 Safari RCE；因名额与分值，Pwn2Own 现场改打 Edge。
> 
> - **参赛取舍：** 报名 15 个目标仅获 4 个 token；Browser token 选 Edge 全链（17.5 分），放弃 Safari（7.5 分）。
> - **漏洞一：** `WebAssembly.Memory` 的 bounds-checking grow 只更新 `m_memoryHandle` 与 `m_jsizeInBytes`，未更新 `m_data`；残留 `TypedArray` 指向已释放内存，重复触发可控 n×64 KiB。
> - **越界升级：** `ScopedArguments` 的 `ScopeOffset` 在 Primitive Gigacage，而 `JSLexicalEnvironment` 在 `Heap::cellSpace`；篡改 slot 越界后，借 `JSWebAssemblyArray` 构造 addrof/fakeobj。
> - **漏洞二：** DFG 将 `TypedArray.m_vector` 误标为 `ConstantStoragePointer`；热函数循环 20 万次后触发 grow，旧指针形成 UAF。AAR/AAW 沿用 DarkSword 技巧，并 unset `Heap::m_isSafeToCollect` 防 GC 崩溃。
> - **现实修正：** 首个漏洞实为已修复的 CVE-2026-20664 1-day（main branch 不等于 Safari 最新版）；PAC bypass 由人工发现，当时 LLM 未能找出。

[技術專欄](https://devco.re/blog/category/%E6%8A%80%E8%A1%93%E5%B0%88%E6%AC%84) [#Pwn2Own](https://devco.re/blog/tag/Pwn2Own/) [#Safari](https://devco.re/blog/tag/Safari/) [#WebKit](https://devco.re/blog/tag/WebKit/) [#RCE](https://devco.re/blog/tag/RCE/) [#Vulnerability](https://devco.re/blog/tag/Vulnerability/) [#AI](https://devco.re/blog/tag/AI/)

## Pwn2Own Berlin 2026: 我們如何使用 Codex 駭進 Safari 瀏覽器

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/40ae0b9fa744a028.png)

* * *

[English Version](https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex-en/), [中文版本](https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex/)

## 前言

從今年初開始，LLM 在挖掘漏洞與撰寫 exploit 方面的能力有了顯而易見的提升，大幅降低以往 Hacking 所需的時間成本與經驗門檻。從今年 Pwn2Own Berlin 的報名狀況便可看出，因為 Pwn2Own Berlin 在其十九年的歷史中，竟然首次額滿了！？

今年有這麼多隊伍找到漏洞，背後有很多因素，但我個人認為主要是三個原因：

1.  有些目標確實很簡單：只要給 LLM 簡單的一句話，就可以直接找到漏洞，不過在這種情況下，很容易跟其他隊伍找到相同的漏洞。
2.  LLM 可以彌補經驗的落差：有些目標的程式量體非常大，由功能各異的元件組成，且架構也較為複雜，通常需要較多的先備知識與經驗才知道要從哪裡著手。但是 LLM 在這方面可以幫上忙，因為它們瀏覽程式的速度飛快。
3.  很多教科書等級的弱點還大量存在於軟體中，單純是因為還沒有人仔細看過：這些弱點並沒有這麼複雜，它們能夠僥倖地存活到今天，只是因為軟體的複雜度太高，所以還沒有人去仔細審視過這些地方。

到這裡就產生了一個疑問：報名人數超過比賽負荷，那麼主辦方 ZDI 是怎麼決定誰能參賽呢？先到先贏？今年 ZDI 在報名階段就透過一連串的問題釐清了所有參賽者的攻擊情境，以及 exploit 最終能達到的效果，並以此來決定誰可以參賽。因為名額有限，ZDI 肯定希望所有上台的隊伍都能夠成功展示最嚴重的漏洞，讓整個比賽熱鬧起來。

所以，雖然我們最終報名了 15 個目標：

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

但因為額滿，且也必須讓大家有平等的機會，所以最終我們只獲得了 4 個 token，只能展示該 token 對應的攻擊：

-   一個 Browser token
    -   能選擇攻擊 Edge 或 Safari
-   一個 OS token
    -   能選擇攻擊 RHEL 或 Windows
-   一個 Exchange token
-   一個 SharePoint token

Browser 中的 Edge exploit 是 Orange Tsai 的 full-chain exploit，如果成功展示能獲得 17.5 分，相較於 Safari 的 7.5 分，相信該怎麼選已經很明顯了，所以我們今年沒有機會在比賽現場展示這一套 Safari 的攻擊。

在這裡必須補充說明，這套攻擊所需漏洞的發現，以及 exploit 的撰寫，都是透過「有」guardrails 的 GPT 5.4 完成的，就像所有人一樣，我們也沒有那些超級聽話的模型可以使用（除了 PAC bypassing 是純人工發現的）。而且就像那句所有人都聽過的金句：

> 「過早優化是所有邪惡的根源」
> 
> — Donald Knuth

沒錯，所以我們也只是把一條很簡單的 prompt 甩到 LLM 臉上，叫它找漏洞，大概就是 `There are critical vulns … Go!`。然後我們就找到第一個可以 exploit 的漏洞了！

## The First Vulnerability: WASM Memory UAF

在 JavaScript 中使用以下程式碼幫 WASM 申請記憶體時：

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

在 JSC 中， `memory` 的對應物件是 `JSWebAssemblyMemory` ，而 backing store 是由 `BufferMemoryHandle` 管理。同時， `JSWebAssemblyMemory` 中還有一個 `ArrayBuffer` 類型的成員，被用來支援 memory view，在上面的例子中就是 `TypedArray` view。彼此的關係如下圖：

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0c3b449a61542212.png)

本次漏洞的關鍵點就是 `ArrayBufferContents` 中的 `m_data` 。

漏洞發生在 JSC 嘗試增加 `memory` 的大小時。總共有兩種方式來增加這段記憶體：signaling grow 和 bounds-checking grow。

在 signaling grow 的情境下，只需要更新記憶體的 size，因為在執行 `new WebAssembly.Memory({ initial: 1, maximum: 2 });` 這段程式碼的時候，雖然初始時只指定了一個 page 的大小，但實際上卻已經分配好了兩個 page 的記憶體，所以整個記憶體不需要搬移，只要把 size 改大來啟用更多記憶體就好了。

另外一個情境是 bounds-checking grow，也就是漏洞發生的地方。在 bounds-checking grow 時，JSC 會分配一個新的 `BufferMemoryHandle` ，該 Handle 指向的 buffer 當然也不同。但 JSC 在這裡卻只更新了 `ArrayBufferContents` 中的 `m_memoryHandle` 與 `m_jsizeInBytes` ，從來沒有更新 `m_data` ，導致 UAF 弱點的發生。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5fe2624683fd03a5.png)

要利用這個 UAF，我們只需要在 JavaScript 中宣告一個 `TypedArray` view 即可，之後所有對於這個 `TypedArray` 的讀寫操作，實際上都是在操作那個已經被釋放的記憶體。而且，因為在 bounds-checking grow 的過程中，記憶體的 size 也被更新了，所以我們實際上除了 freed memory 之外，還能控制位於 freed memory 後方的幾頁記憶體。

上述所提到的「頁」都是指 WASM page，一個 WASM page 的大小是 64 KiB，且因為這個漏洞極度穩定，我們可以重複觸發這個漏洞。因此實際上我們可以控制的記憶體範圍是「觸發漏洞的次數 × 64 KiB」，非常強悍。

### Escaping from Gigacage using ScopedArguments

下一步，是逃離 primitive gigacage。前面我們提到的 pointer 實際上都不是 pointer，那些變數記錄的其實只是 offset，這是一個保護機制，讓我們無法存取 Gigacage 之外的記憶體。而 Gigacage 中的物件大部分都不太有趣，因為它們只是一些 data 而不是 JS 引擎會使用到的 metadata，所以我們無法透過這些物件來升級 exploit 的能力，例如獲得 addrof 或 fakeobj primitive 等更進一步的能力。

但是偶爾還是有漏網之魚，在 Gigacage 中有一個特別的物件叫做 `ScopedArguments` ，它是 JSC 對 [the arguments object](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Functions/arguments) 的實作，以下是 the arguments object 的範例：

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

在 JSC 中，當 JavaScript 存取 arguments object 中的物件時，JSC 會先去 `ScopedArgumentsTable` 查表，找到對應的 `ScopeOffset` 中儲存的 slot number，也就是下圖中的 k。接著 JSC 會去存取 `JSLexicalEnvironment` 中的第 k 個變數，以此來達成 the arguments object 的效果。這其中能幫助我們逃離 Gigacage 的關鍵就在於，雖然 `ScopeOffset` 位於 Primitive Gigacage 之中，但是 `JSLexicalEnvironment` 卻位於 `Heap::cellSpace` 。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2fbab9569fc23bb0.png)

所以，如果我們可以用剛剛發現的 UAF 漏洞來覆寫 `ScopeOffset` 中的 slot number，使這個數字比 `JSLexicalEnvironment` 中 `variables` 的大小還大，那我們就可以覆蓋位於 `Heap::cellSpace` 中其他具有 metadata 的物件，獲得更強大的操作能力。

### The addrof and fakeobj primitives

在可以對 `Heap::cellSpace` 進行操作後，我們透過 `JSWebAssemblyArray` 來構造 addrof 與 fakeobj primitive，因為 `JSWebAssemblyArray` 的 data 與 metadata 在記憶體上是線性的，我們不需要去處理一些複雜的 butterfly 或其他結構，是一個很適合用來 exploit 的物件。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6d1e4ac4caa61948.png)

構造 addrof primitive 的方式如下：

1.  覆寫 `ScopeOffset` 中的 slot number，使得存取 arguments 中的物件時，會越界存取到 `JSWebAssemblyArray` 中的元素，例如我們能使存取 `arguments[0]` 的操作作用在 `JSWebAssemblyArray` 的第零個元素。
2.  將想要洩漏記憶體位置的物件指定給 arguments，例如 `arguments[0] = String("NiNi");`。
3.  `String("NiNi");` 的記憶體位置會被存到 `JSWebAssemblyArray` 中。
4.  將 `JSWebAssemblyArray` 中的第零個以及第一個元素的值組合起來，就是 `String("NiNi")` 的記憶體位置。

而如果把上述的 2～4 步反轉過來，我們就可以得到 fakeobj primitive：把想要偽造的物件放入 `JSWebAssemblyArray` 中，然後透過 arguments object 取出即可： `fakeobj = arguments[i];`。

### Here we go again

一如往常，在 Pwn2Own 正式比賽前總是有很多變數，當我們在最新版本的 Safari 上執行我們的 payload 時，它失敗了。

此時我才驚覺，我不小心 clone 到了 WebKit GitHub repository 的 main branch 🤡。WebKit 的 main branch 實際上不是 Safari 最新版所使用的程式碼，而且 Safari 的 patch 也不會馬上被合併到 main branch 中。

所以沒錯，我們找到的是幾個月前被修掉的 [CVE-2026-20664](https://support.apple.com/en-hk/126792#:~:text=CVE%2D2026%2D20664) ，是個 1-day。

順帶一提，我們發現這個漏洞被上錯標籤了，它被標示為 out-of-bounds write。而過了一段時間後，Imperva 的 Ron Masas 發了一篇 [部落格文章](https://www.imperva.com/blog/hacking-safari-with-gpt-5-4/) ，說他也發現了這個漏洞，但是他們沒有寫出完整的 exploit，只有用來破壞 cross-origin 而已。

## The Second Vulnerability: WASM Memory UAF again

但我們馬上就找到第二個漏洞了。它是第一個漏洞的變種，雖然前面的漏洞被修掉了，但是在 DFG 中還存在一個類似的漏洞。DFG 是 JSC 中一個用來 optimize 的階段，當一個 function 被執行很多次時，JSC 會想要對這個 function 進行 optimization 來提升程式整體的效率，而 DFG 就是 WebKit 使用 data flow graph IR 來 optimize hot code 的階段。

如我們更早前提到的， `ArrayBuffer` 是為了支援如 `TypedArray` 這樣的 memory view 而存在的。在 `TypedArray` 初始化時，JSC 會將 `ArrayBuffer` 中的 `m_data` 複製到 `TypedArray` 中的 `m_vector` ，因此它們會指向 Gigacage 中的相同位置。

漏洞發生在一個 function 被執行很多次後，JSC 嘗試用 DFG 做 optimization 時。 `TypedArray` 中的 `m_vector` 被錯誤地標記成不會變動的指標 `ConstantStoragePointer` ，所以 DFG 誤以為 `m_vector` 永遠指向相同的記憶體位置。

因此，當我們在 DFG optimization 之後觸發 bounds-checking grow 時，雖然此時的 buffer 已經被搬移到新的記憶體位置上， `m_vector` 還是指向舊位置，導致 UAF 的發生。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1fcd0bdde169816c.png)

漏洞發生在跟第一個漏洞相同的路徑上，所以我們的 exploit 還是有用，我們只需要增加一個一直讀寫 `TypedArray` 的 function，用來觸發 DFG 中有問題的 optimization 就可以再次獲得 addrof 與 fakeobj 了！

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

Shout out to @Sil3nt_root 精彩的 [Analysis of DarkSword](https://github.com/RRR3d/DarkSword) 。即使在獲得 addrof 與 fakeobj 之後，要升級成 arbitrary address read/write 也不是一件簡單的事情，我們這裡直接使用了 DarkSword 中的技巧：

-   Use JSString/StringImpl for arbitrary address reads (AAR).
-   Use a JSArray named-property store through its Butterfly for arbitrary address writes (AAW).
-   Unset `Heap::m_isSafeToCollect` to prevent GC-related crashes.

## Demo

為了控制 Safari 的執行流程，其實我們還需要一個 PAC bypassing 的漏洞，但是這篇文章已經夠長了，推薦直接觀看我們今年在 [POC 研討會的演講錄影](https://youtu.be/qNzEr_LwTM4?si=TIXfeec42OIKx_Am&t=1231) ，來獲得更多我們此處使用的 PAC bypassing 漏洞的資訊。PAC bypassing 的漏洞是由 @h3xr4bb1t 發現的。他受到 Manfred Paul (@\_manfp) 的 CVE-2024-27834 所啟發。當時 LLMs 還無法找出我們使用的 PAC bypassing 手法，非常推薦看看 @h3xr4bb1t 究竟是如何解開這道謎題的。

這是我們的 demo 影片，最終控制了 Safari 的執行流程，並且印出 `/etc/passwd` 的內容（還是在 sandbox 中，不過印出該檔案內容是 Pwn2Own 官方要求的條件）。
