---
title: Running Doom on a Garmin nüvi 1340
source: https://noh.am/en/posts/garmin-4/
source_host: noh.am
clip_date: 2026-12-28T06:26:01+08:00
trace_id: c0560e34-bb29-484e-9138-860ddbb5adb5
content_hash: 5878219c4e948b74f84cb67a74c9ffabba5a830f190bb6417620f6b8fa239d22
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44375244-d011-81de-b4ef-f2d7c773b9a3
ioc: null
---

In [part 3](https://noh.am/en/posts/garmin-3/), the nüvi 1340 played Bad Apple from a single `Ldr.bin`. The next obvious challenge was getting Doom to run on it.

The port itself turned out to be surprisingly straightforward. The first version booted and played, but at barely 2–3 frames per second. It took a bit more work to understand why the processor was so slow and how to fix it.

The solution was to enable two features that Garmin’s original bootloader leaves disabled: the **memory management unit (MMU)** and the **data cache**. With both enabled, Doom went from a slideshow to roughly 50 fps.

## Porting Doom

I used [doomgeneric](https://github.com/ozkl/doomgeneric), a project that makes the original Doom engine portable to different platforms. Instead of rewriting the game, you simply implement a handful of functions that tell it how to interact with the hardware.

In this case, most of the work was already done for Bad Apple:

-   Initialising the framebuffer, display clock and touchscreen.
-   Drawing each frame to the screen.
-   Reading touchscreen input and translating it into keyboard events.
-   Providing a timer so Doom can keep track of time.

The game renders internally at `320x200` using a 256-colour palette. The nüvi’s display is `480x272` and uses RGB565, so each frame needs to be scaled up and converted before being sent to the screen.

I also embedded the shareware `DOOM1.WAD` (about 4 MiB) directly into the executable. This means the entire game is contained in a single `Ldr.bin`, with no additional files to load from the SD card.

The touchscreen acts as a simple controller. I divided it into zones for movement, shooting, opening doors and navigating menus.

![IMG\_2842.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7046e82f947fe52b.jpg)

![IMG\_2842.jpeg](https://noh.am/en/posts/garmin-4/IMG_2842_hu_106ac2576bd2721e.webp "The touchscreen acts as a simple controller for Doom.")

The touchscreen acts as a simple controller for Doom.

The resulting payload is about 4.5 MiB:

```text
% ls -lh Ldr.bin
-rwxr-xr-x  1 noham staff 4.5M Dec 14 16:29 Ldr.bin
```

Everything worked. Unfortunately, it was almost unplayable.

## Why was Doom so slow?

The problem wasn’t really Doom. It was how the processor accessed memory.

The Garmin uses an `ARM926EJ-S` processor. Like most processors, it has a small amount of very fast memory called a **cache**. The cache keeps copies of recently used data close to the processor, so it doesn’t have to fetch everything from the much slower main memory (`SDRAM`).

The original Garmin bootloader leaves the data cache disabled when it hands control over to my program. As a result, practically every read and write has to go directly to `SDRAM`. This is particularly expensive for Doom.

Doom’s renderer constantly reads textures, looks up colours and writes pixels. It does this thousands of times per frame, often accessing the same data repeatedly. Without a cache, the processor spends much of its time waiting for memory rather than actually rendering the game.

The result was around 2–3 fps when standing still, with even worse performance when moving around.

The obvious fix was to enable the data cache. There was just one complication: on this generation of ARM processors, the cache depends on another piece of hardware called the **memory management unit**.

## Enabling the MMU and data cache

The `MMU` (Memory Management Unit) normally handles virtual memory: it translates the addresses used by a program into actual physical memory addresses.

But it does something else important here: it also controls how different parts of memory behave. In particular, it lets us tell the processor which regions should be cached and which should not.

I don’t need virtual memory or separate address spaces for this project. The program already knows where everything lives in physical memory. Instead, I use the `MMU` to create an **identity map**: every address maps to itself.

In other words, nothing moves. The program can keep using exactly the same addresses for its code, stack, data and hardware registers.

The only difference is that I can now assign different memory behaviours to different regions.

The memory map is fairly simple:

| Memory region | Behaviour | Purpose |
| --- | --- | --- |
| `0x00000000–0x03EFFFFF` | Cached | Normal RAM used by Doom |
| `0x03F00000–0x03FFFFFF` | Uncached, buffered | Framebuffer |
| `0x04000000–0xFFFFFFFF` | Uncached | Hardware registers and peripherals |

The first region contains normal RAM, so caching it makes sense. The processor can keep frequently accessed data nearby and avoid repeatedly going to `SDRAM`.

The last region contains hardware registers. These must never be cached: reading a register should always return the current hardware state, not an old value remembered by the processor.

The framebuffer needs special treatment too, which I’ll get to in a moment.

### Why not cache the framebuffer?

The framebuffer is simply a region of memory containing the pixels displayed on the screen. The CPU writes the image there, and the LCD controller continuously reads it to update the display.

The important detail is that the LCD controller accesses memory independently of the CPU, using a mechanism called `DMA` (Direct Memory Access). The problem is that the LCD controller cannot see what’s inside the CPU’s cache. Imagine the CPU draws a new frame but the updated pixels remain in its cache instead of being written back to `SDRAM`. The LCD controller continues reading the old image from `SDRAM`, so the screen displays stale pixels.

This gives the best of both worlds:

-   Doom’s working memory is cached, making rendering much faster.
-   The framebuffer remains directly accessible to the LCD controller.
-   No expensive cache-cleaning operation is needed for every frame.

### The LLM part

I used DeepSeek to help implement the `MMU` and cache initialisation. I provided the processor’s initial state from the RAM dump, the `ARM926EJ-S` technical reference manual, the memory map and the requirement to keep the framebuffer compatible with LCD `DMA`.

It generated most of `mmu_cache.c`, including the memory map, processor instructions and diagnostic checkpoints. I then tested the implementation incrementally on the actual nüvi, checking that the memory layout and framebuffer behaviour were correct.

## The results

With the `MMU` and data cache enabled, the difference was dramatic:

|     | Before | After |
| --- | --- | --- |
| Standing still | ~2–3 fps | **~50 fps** |
| Walking around | Slideshow | **≥ 25 fps** |

The nüvi 1340 can now run Doom at playable frame rates! That concludes this little project, which taught me a lot about low-level reverse engineering:p

The [Doom source code is available on GitHub](https://github.com/NohamR/garmin-nuvi1340-re/tree/main/doom).
