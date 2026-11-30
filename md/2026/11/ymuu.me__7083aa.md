---
title: ymuu.me
source: https://ymuu.me/posts/shadow-hooking---hiding-a-hook-inside-the-kernel/
source_host: ymuu.me
clip_date: 2026-11-30T08:07:45+08:00
trace_id: 546dfd4f-efba-4395-8c80-09ca24dead3f
content_hash: 20967ad7568be7ffd29aee3c77309572cbcedf30a74e49fc0e2ac8c9072d7060
status: synced
tags:
  - Android逆向
  - Hook
series: null
feed_source: Moamen Yasser·Android/Frida
ai_summary: 本方法让 CPU 执行补丁页、而所有读取操作仍然看到原始页，于是 hook 能生效，同时 CRC、smaps、maps 等完整性校验全部通过。
ai_summary_style: key-points
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 42875244-d011-81f6-870d-e75424bfbc66
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 本方法让 CPU 执行补丁页、而所有读取操作仍然看到原始页，于是 hook 能生效，同时 CRC、smaps、maps 等完整性校验全部通过。
> 
> - **核心机制：** 利用 arm64 execute-only 页特性，同一虚拟地址背后放两个物理页——shadow 页（`--x`，含补丁）供取指，原始页（`r--`，未改动）供数据读取，内核在访问类型不匹配引发 fault 时切换 PTE。
> - **驱动方式：** wxshadow 是 KernelPatch 的 KPM 模块，通过 `prctl` 交互，客户端命令为 `wxshadow_client -p <pid> -a <addr> --patch <hex>` 与 `--release`。
> - **实测数据（Pixel 6a / Android 15 / kernel 6.1.99）：** 补丁 `mov x0,#9; ret` 使 `get_secret_value(100)` 返回 9，而 CRC32 始终为 `0x4EFD1654`（PASS），root 经 `/proc/<pid>/mem` 读到的仍是原字节 `ff4300d1e00f00b9`，`Private_Dirty` 为 0 kB。
> - **对照组：** 用普通写入 `/proc/<pid>/mem` 打同样 8 字节，CRC 变为 `0xC95B66FA` 立即 FAIL，`Private_Dirty` 升至 4 kB，证明校验逻辑本身有效。
> - **限制与风险：** shadow 页不能读取自身数据（禁用同页 literal pool、`adr`/`adrp`、跳转表，需用 `movz`/`movk` 构造地址）；`prctl` 接口无权限检查，加载后任何进程可 patch 其他进程。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/21e2fa30b1355944.webp)

*( بِسْمِ اللَّـهِ الرَّحْمَـٰنِ الرَّحِيمِ )*

## Its all about the hook:”)

Note

TL;DR - I Don’t Have Time for This

A hook changes code. Changed code can be read, hashed and caught. Shadow hooking puts two physical pages behind one virtual address: one the CPU executes (with your patch) and one everyone else reads (the clean original). The app runs your patch and its own integrity check still says PASS.

I tested this on my own Pixel 6a, with a small demo app built by the author of the technique. Everything in this post comes from that phone: real screenshots, real kernel logs, real numbers. Where I did not test something, I say so.

* * *

## A hook is a change, and changes can be seen

To hook a native function, you overwrite its first instructions so they jump to your code, or just return what you want. Easy. The problem is that the app can look at its own code, and the code is now different.

Protection code inside apps (RASP) checks for that in a few ways:

| Check | What it looks at | Why a normal hook fails it |
| --- | --- | --- |
| CRC or hash of the code | The library’s bytes in memory | The bytes changed |
| Reading memory another way (`/proc/self/mem`) | The same bytes | Still changed |
| `/proc/self/smaps` | `Private_Dirty` for each mapping | Writing to a code page makes a private copy, so it turns dirty |
| `/proc/self/maps` | Permissions of each mapping | Hooking tools love leaving `rwx` mappings around |

So the question is not “can I patch the code”. You can. The question is: **can the CPU run my patch while anyone who reads the code sees the original?**

* * *

## The trick: one address, two pages

Some background first. Your app sees virtual addresses. The kernel maps each 4 KB virtual page to a physical page through a page table entry (PTE). The PTE also holds the permissions for that page.

On arm64 a page can be **execute-only**: the CPU can fetch instructions from it, but a normal data load from it faults. That one feature is the whole trick.

wxshadow, a kernel module by **kkkbbb**, uses it like this:

-   It makes a copy of the code page and puts your patch in the copy. This is the **shadow page**. It is mapped execute-only (`--x`).
-   The **original page** is never touched. When it is mapped, it is read-only (`r--`).
-   Only one of them sits in the PTE at a time. When the wrong kind of access hits, the CPU faults, and the kernel swaps the PTE to the other page.

```haskell
                         +--> instruction fetch --> SHADOW page   (--x)  your patch
virtual address --> PTE -+
                         +--> data read ---------> ORIGINAL page (r--)  clean code
```

So:

-   The CPU runs the patched code.
-   Every read gets the original bytes: the app’s CRC, `/proc/self/mem`, even root reading the process from outside.
-   The original page is never written, so it never turns dirty.
-   Nobody called `mprotect`, so the permissions in `/proc/<pid>/maps` stay the same.

It is the kernel doing a magic trick where the card you look at is never the card in play.

### How you drive it

wxshadow is a **KPM**, a module for KernelPatch, which you load at run time on a rooted phone. You talk to it through `prctl` with private command numbers. The author ships a small client for that, `wxshadow_client`. The two commands I used:

```bash
wxshadow_client -p <pid> -a <address> --patch <hex bytes>   # put bytes in a shadow page
wxshadow_client -p <pid> -a <address> --release             # drop the shadow page
```

Note

IMPORTANT

The official v1.1 build of the module did not work on my kernel (6.1). A compat branch in the same upstream repo did. Link at the end.

* * *

## The demo app, before we break anything

The author also ships a demo app, `crcdemo`. It is tiny, which is what makes it a good teacher. The original is in Chinese and its buttons sit under the navigation bar, so I rebuilt only the screen: English text, readable colours, buttons you can actually press. The native library inside is byte-for-byte the same, so nothing about the mechanism changed.

The app is one screen on top of one native library, `libcrcdemo.so`. That library has two jobs:

| Function | Offset in the library | Role |
| --- | --- | --- |
| `get_secret_value(x)` | `0x6D000` | Returns `x * 2`. So `secretValue(100)` is `200`. **The target.** |
| `calculate_crc32` and friends | `0x6C000` and up | Checks the library’s own code. **The guard.** |

Keep those two words in mind. We hook the target. We never touch the guard. The guard’s only job is to notice that the target changed.

### What happens when you press Verify

One routine does all the work. It runs once when the app starts and again every time you press **Verify**:

1.  Get the baseline CRC32 of the library’s code (more on this in a second).
2.  Compute the CRC32 of the same code right now.
3.  Compare the two: equal means PASS.
4.  Call `get_secret_value(100)` and show the result.
5.  Print everything on screen.

The other three buttons only copy an address to the clipboard. They are there so you know where to aim.

With no patch, it looks like this:

![The demo app with no patch: CRC matches, secretValue(100) is 200](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/772c19c952baed8e.webp)

* * *

## The CRC check, and what it really compares

This part confused me at first, so let’s go slow.

**The guard never reads the `.so` file on disk.** Both sides of the compare come from memory:

1.  **Find its own code.** It reads `/proc/self/maps` and picks the `libcrcdemo.so` line with execute permission. On my phone that was 950272 bytes.
2.  **Take a baseline, once.** The first time the check runs (at app start), it computes a CRC32 over those 950272 bytes and stores it. A flag makes sure this only ever happens once.
3.  **Take the current CRC, every time.** Each press of Verify computes the CRC32 over the same memory again.
4.  **Compare.** PASS if `current == baseline`.

The CRC32 itself is the boring standard one. It reads the code one byte at a time with normal loads. Remember “normal loads”. That detail is what we are about to abuse.

| End of the compare | Read from | When |
| --- | --- | --- |
| Baseline | The library’s code in memory | Once, at the first check |
| Current | The same memory | Every check |

### Is the baseline actually clean?

Fair question. If the baseline came from memory, what if the memory was already patched?

In my run it was clean, and I can prove it two ways:

-   **Order.** The baseline was taken at app start, before the wxshadow module was even loaded.
-   **It matches the file.** I took the same 950272 bytes from the original `libcrcdemo.so` file on my PC and ran a plain CRC32 on them:

```text
CRC32 of the file bytes, clean:           0x4EFD1654   <- the app's baseline
same bytes with my 8-byte patch put in:   0xC95B66FA
```

The app’s baseline is `0x4EFD1654`. Clean.

Note

WARNING

The app itself does not guarantee this. It trusts whatever is in memory the first time it looks. If someone patched the code with a plain write before the first check, that patch would go straight into the baseline and every later check would happily say PASS. I did not test that case. A stronger check would compare against the file on disk.

* * *

## Breaking it, on a real phone

Setup: Pixel 6a, Android 15, kernel `6.1.99-android14`, rooted with KernelSU Next, wxshadow loaded with KPatch-Next.

The patch is 8 bytes that turn `get_secret_value` into “return 9”:

```asm
mov x0, #9     // 200180d2
ret            // c0035fd6
```

The run:

```bash
PID=$(adb shell pidof com.example.crcdemo)
BASE=0x7140201000                    # start of libcrcdemo.so code, from /proc/$PID/maps
A=$((BASE + 0x6D000))                # get_secret_value = 0x714026e000

wxshadow_client -p $PID -a $A --patch 200180d2c0035fd6
# press Verify
wxshadow_client -p $PID -a $A --release
# press Verify
```

What the app showed:

|     | Before the patch | Shadow patch live | After `--release` |
| --- | --- | --- | --- |
| Baseline CRC32 | `0x4EFD1654` | `0x4EFD1654` | `0x4EFD1654` |
| CRC32 right now | `0x4EFD1654` | `0x4EFD1654` | `0x4EFD1654` |
| Result | PASS | **PASS** | PASS |
| `secretValue(100)` | 200 | **9** | 200 |
| 8 bytes at the target, read by root through `/proc/<pid>/mem` | `ff4300d1e00f00b9` | **`ff4300d1e00f00b9`** | `ff4300d1e00f00b9` |
| `Private_Dirty` of the code mapping |     | `0 kB` |     |

The middle column is the whole post. The app ran `mov x0, #9 ; ret` and got 9. Its own CRC still matched. And root, reading the memory from outside, saw the original bytes.

![The app with the shadow patch live: secretValue(100) is 9 and the check still passes](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/0ebe5d7a2ce1e13f.webp)

### What the kernel did

`dmesg` from the same run, while the patch was live:

```text
wxshadow: [patch] new shadow 714026e000+0 (8 bytes) pfn 8d86e1->938399
wxshadow: read fault at 714026e000, switched to live original (r--)
wxshadow: exec fault at 714026e018, switched to shadow (--x)
wxshadow: [release] addr=714026e000
```

Line by line:

-   `pfn 8d86e1->938399`: the two physical pages. `8d86e1` is the original, `938399` is the new shadow page.
-   `read fault`: the guard’s CRC loop hit the patched page with a normal load. The page was execute-only, so the load faulted, and the kernel put the original page in the PTE. The CRC read clean bytes.
-   `exec fault`: then the app called the target. The page was now read-only, so the instruction fetch faulted, and the kernel put the shadow page back. The CPU ran the patch.

The order matches the Verify routine exactly: CRC first, secret value second. Here is the whole run in one picture:

![The full flow: baseline at start, Verify with no patch, shadow patch, Verify with the patch live, and the plain-write control](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/0671fe0d1fc7f2b7.svg)

### Same patch, the normal way

To make sure the guard is not just asleep, I released the shadow patch and wrote the exact same 8 bytes the boring way, straight into `/proc/<pid>/mem`:

|     | Plain write | wxshadow |
| --- | --- | --- |
| Patched code runs | Yes, returns 9 | Yes, returns 9 |
| CRC32 right now | `0xC95B66FA`, **FAIL** | `0x4EFD1654`, PASS |
| Bytes read through `/proc/<pid>/mem` | `200180d2c0035fd6` (the patch) | `ff4300d1e00f00b9` (the original) |
| `Private_Dirty` | `4 kB` | `0 kB` |

The guard caught the plain write instantly, with the exact CRC I computed on my PC for “file plus patch”. So the guard works. It just never sees the shadow page.

![The app after a plain write: the CRC changed and the check fails](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/11/dc6d038be1dd0dd3.webp)

* * *

## The catch: a shadow page cannot read itself

Nothing is free. One PTE is either `--x` or `r--`, never both at the same time. So code running from a shadow page must never load data from its own page. If it does, the load goes to the original page and gets the original bytes, not yours.

In practice that kills a few common habits:

-   No literal pools on the same page.
-   No `adr` / `adrp` to data on the same page.
-   No jump tables on the same page.

Every address has to be built from the instruction bits themselves (`movz` / `movk`). The upstream README lists the general case as a known defect: one page cannot be read and executed at the same time. I did not reproduce that case on my phone, but the rule shaped everything I built on top of this.

Note

CAUTION

The module’s `prctl` interface has no permission check in the source. While it is loaded, nothing in the code stops one process from patching another. I did not test a process without root doing it, but I would not leave this loaded on a phone I care about.

* * *

## Tools I used

| Tool | What it did |
| --- | --- |
| **wxshadow** (KPM) | Keeps the two pages and swaps the PTE on every fault. The star of the show. |
| **wxshadow_client** | Sends the `--patch` and `--release` commands. |
| **KernelSU Next** + **KPatch-Next** | Root, and the loader for the `.kpm` module. |
| **crcdemo** | The demo app: a target to patch and a guard that watches it. |
| **adb** + **`dmesg`** | Ran everything on the phone and showed what the kernel did. |

* * *

## Credits

All credit for wxshadow, its client and the demo app goes to **kkkbbb**. I only poked at it on my phone and wrote down what happened. Go read the original write-up, it is in Chinese and worth the translate button.

## References

1.  [kkkbbb/mkpms: wxshadow source, client and demo app](https://github.com/kkkbbb/mkpms)
2.  [The author’s write-up on Kanxue (Chinese)](https://bbs.kanxue.com/thread-290304.htm)
3.  [The compat branch that works on kernel 6.1](https://github.com/kkkbbb/mkpms/tree/fix/wxshadow-multi-kernel-compat)
4.  [Upstream issue #7, which pointed to the compat branch](https://github.com/kkkbbb/mkpms/issues/7)
5.  [KernelSU-Next/KPatch-Next](https://github.com/KernelSU-Next/KPatch-Next)

This was the end. May your hooks stay hidden and your pages stay clean:“D
