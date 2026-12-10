---
title: "Testing ubiquitous binary formats, Part 1: zlib(s)"
source: https://projectzero.google/2026/12/ubiquitous-binary-zlib.html
source_host: projectzero.google
clip_date: 2026-12-11T02:50:38+08:00
trace_id: b05bd7e2-1cd5-4764-a219-f992ff0866bb
content_hash: 5d5d45397325b47a6a2fefcc51720e5822ba53bf5cc61e9b89617438a01f1f0a
status: synced
tags: []
series: null
feed_source: Google Project Zero
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43275244-d011-8134-b5a5-cfc0713d17f6
ioc:
  cves:
    - CVE-2005-1849
    - CVE-2023-4863
    - CVE-2026-28920
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Some of the most ubiquitous attack surfaces are in complex low-level binary parsers - like compression libraries and media decoders - that are tedious to manually audit and test. Over the past few years, I have spent a lot of time manually auditing and using LLMs to audit these codebases. With both of these methods, I noticed that verifying assumptions I had about the codebase (by writing tests or proofs of concept) took an unreasonable amount of time and oftentimes in deep code paths LLMs have trouble verifying vulnerability hypotheses.

These codebases are often dense, and constructing an input that reaches a target branch can take hours and thousands of lines of code. To improve testability, we experimented with using [agents](https://antigravity.google/docs/swarm/) to build two sets of tools for these types of binary targets:

-   Synthesizers for these complex binary formats that can output syntactically valid but semantically invalid bitstreams, and package the synthesizer libraries behind simple APIs.
-   Fuzzers that can decode and lift bitstreams to an intermediate language, that can then be mutated and lowered back into the bitstream, creating output that is syntactically valid and that can be both semantically valid and invalid.

I chose zlib as the first target to showcase this idea, both due to my familiarity with it (I have audited zlib on and off for roughly a decade) and its size and simplicity relative to other targets I also planned on targeting like HEVC and AV1, which we will cover in future blog posts.

**In this post, I introduce ZForge, our first implementation of this synthesizer and IL fuzzing approach, built for zlib. Using ZForge to construct DEFLATE streams I’ll walk through zlib’s decompression internals, examine one of the last security bugs in zlib decompression code (CVE-2005-1849), and detail [CVE-2026-28920](https://project-zero.issues.chromium.org/issues/488250572): an uninitialized memory disclosure we discovered using ZForge in apple-zlib’s inflate implementation that works on Apple devices, including those with Memory Integrity Enforcement (MIE).**

## Zlib(s) introduction

Zlib is a high value target for vulnerability research. The core of zlib decompression, `inflate()`, is roughly two thousand lines of C code. `inflate` is reachable through almost every attack vector imaginable: unsandboxed browser processes, messengers, image libraries, kernels, video codecs, server-side decompression, et cetera. A vulnerability in `inflate` would likely affect almost every internet connected device. Mark Adler’s upstream madler/zlib is still the most widely deployed implementation, but several major platforms maintain heavily modified forks or drop-in replacements. apple-zlib ([apple-oss-distributions/zlib](https://github.com/apple-oss-distributions/zlib)) ships across Apple’s platforms, chromium-zlib ships on both Chromium and Android, and cloudflare-zlib, zlib-ng, and zlib-rs each introduce their own optimizations.

## ZForge: simply generating DEFLATE bitstreams

Inspired by [H26Forge](https://github.com/h26forge/h26forge) (Vasquez et al.), we used long-running LLM swarms to generate ZForge, a synthesizer that could output syntactically valid but semantically invalid DEFLATE bitstreams. The agentic harness to build these tools was simple:

1.  Generate a validator-free encoder and wire it to instrumented harnesses for the target decoders. Instrumentation includes sanitizers like ASAN, UBSAN, and MSAN along with `gcov` and `rr` to verify specific program states.
2.  Generate test cases for obvious invariants and historical bugs mined from git history, checking each one dynamically in the instrumented decoders.
3.  Have graders audit the tests for “cheating” (raw byte patches, direct bitwriter writes, or hardcoded blobs) and implement any missing features properly in the core library.
4.  Repeat until there are no more gaps.

The resulting ZForge library exposes a simple Python API for constructing DEFLATE bitstreams block by block:

```python
from zforge import BackRef, Literal, ZBuilder
# "hello AAAA!"
stream = (
  ZBuilder(fmt="zlib")
  .add_stored_block(b"hello ", final=False)
  .add_fixed_block([Literal(ord("A")), BackRef(3, 1)], final=False)
  .add_dynamic_block(
     [Literal(ord("!"))], 
     final=True
   )
  .build()
)
```

Unlike standard zlib encoders, ZForge does not validate decoder semantics: if a value physically fits in a field’s bit width, ZForge will emit it even when the spec forbids it. For example, zlib’s `CINFO` header field is 4 bits wide, even though RFC 1950 only allows `0..7`, but ZForge will emit `0..15`.

This idea transitions naturally to fuzzing. Inspired by [Fuzzilli](https://github.com/googleprojectzero/fuzzilli), we implemented a lifter that could lift arbitrary bitstreams into an intermediate language, mutate them, and lower them back into syntactically valid bitstreams. The agent loop to build these was also quite simple:

1.  Create an IL for the format based on the encoder and write a corresponding lowerer and lifter (bitstream → IL and back), then add targeted IL mutators and a generator that can generate syntactically valid/semantically invalid bitstreams inside a coverage-guided fuzz loop.
2.  Score round-trip `(lower(lift(x)) == x)` across the bitstreams generated by the synthesizer’s test cases. If the re-encoded bytes differ because the IL intentionally omits low-level encoding details (like padding bits), verify that `lower(lift(x))` still triggers the same behavior as `x` in the instrumented decoder (e.g. triggering the same sanitizer crash or targeted program state under `rr`).
3.  Have agentic graders audit the IL for “cheating” (dumping hard sub-structures into opaque raw byte blobs instead of parsing them) and implement any missing constructs in both the lifter and lowerer.
4.  Repeat until there are no more gaps.

The resulting IL for zlib:

```rust
pub struct DeflateIL {
  pub blocks: Vec<BlockIL>,
  ...    
}

pub struct BlockIL {
  pub bfinal: bool,
  pub content: BlockContent,
}

pub enum BlockContent {
  Stored {
    data: Vec<u8>,
    len_override: Option<u16>,
    nlen_override: Option<u16>,
    // ...align_pad
  },
  FixedHuffman {
    tokens: Vec<TokenIL>,
    has_eob: bool,
  },
  DynamicHuffman {
    lit_len_lengths: Vec<u8>,
    dist_lengths: Vec<u8>,
    cl_lengths: Option<[u8; 19]>,
    hclen: Option<u8>,
    cl_ops: Option<Vec<CodeLengthOp>>,
    tokens: Vec<TokenIL>,
    has_eob: bool,
  }
}

pub enum TokenIL {
  Literal(u8),
  Reference { length: u16, distance: u16 },
  RawReference { /* ...explicit symbol & extra-bit overrides */ },
}

```

While combining these two approaches - using LLMs to audit `apple-zlib,` writing test cases with ZForge, and sharing a corpus of test cases between the auditors and fuzzers - we discovered CVE-2026-28920 in apple-zlib.

## Learning compression engineering with zlib bugs

Upstream zlib hasn’t had a single memory-safety bug in its default `inflate()` path since 2005. zlib’s forks have not seen many bugs in their default `inflate` paths either. The core algorithm behind zlib, DEFLATE ([RFC 1951](https://datatracker.ietf.org/doc/html/rfc1951)), decodes compressed blocks in two steps: a Huffman decoder converts variable-length bit sequences (Huffman codes) into symbols (literals, end-of-block, or length/distance pairs), and LZ77 reconstructs the output bytes from those symbols. `DEFLATE` uses two main symbol alphabets: up to 286 literal/length symbols (`LENS`: literal bytes 0..255, end-of-block 256, and match-length symbols 257..285) and up to 30 distance symbols (`DISTS`, encoding back-reference distances 1..32768), plus a 19-symbol alphabet, `CODES`, which is used to compress the symbol code lengths.

DEFLATE does not encode explicit trees within the bitstream; it encodes a list of per-symbol code lengths (`0..15` bits, where `0` means unused), and canonical Huffman coding derives each symbol’s bit sequence (its code) deterministically:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/39b110b2fe6003cb.png)

At the start of the decoding process, zlib’s `inflate_table()` first creates a 16-entry code length histogram, `count[0..15]`, showing the number of symbols that share the same code length. Using the Kraft-McMillan inequality (each N-bit code takes ½^N of code space), it checks whether those lengths form a valid tree. A complete tree sums to 1 (for example, one 1-bit code and two 2-bit codes is `1/2 + 2 * 1/4 = 1`), an incomplete tree sums to <1 (leaving unused bit patterns) and an oversubscribed tree sums to more than one (asking to fit more codes than can fit at those lengths):

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/13e45f433295c9ce.png)

Decoding a stream one bit at a time is too slow, so `inflate` decodes from lookup tables instead. Because DEFLATE reads bits least-significant-bit first, `inflate_table()` stores codes bit-reversed and duplicates shorter codes into every table entry matching their low bits:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/41940b401779e871.png)

Because codes can be up to 15 bits long, a flat lookup table would need `215 = 32,768` entries per block. Instead, `inflate_table()` packs `LENS` and `DISTS` back-to-back as two-level lookup tables inside `state->codes[ENOUGH]`, a fixed array of 4-byte code structs at the end of the heap-allocated struct `inflate_state`. Codes of `length <= root` (9 bits = 512 entries for `LENS`, 6 bits = 64 entries for `DISTS`) live directly in the root table; any longer code links to a second-level sub-table (by storing the index into the sub-table) sized to the longest code sharing that prefix.

### CVE-2005-1849: “ENOUGH isn’t enough”

Because `LENS` and `DISTS` are packed back-to-back into one fixed-size array (`state->codes[ENOUGH]`), zlib has to pick an array size large enough for the worst-case pair of valid Huffman trees.

To determine the ENOUGH size for zlib 1.1, Mark Adler ran a search on the old table builder and determined it would emit a maximum of `1,004` entries (`850` for `LENS` from a heuristic search, plus `154` for `DISTS` from an exhaustive search). Because this size wasn’t conclusively proven, he picked `1440` as a generous safety margin and saved both numbers in `inftrees.h`:

```cpp
/* zlib 1.2.2 - inftrees.h */
/* Maximum size of dynamic tree.  The maximum found in a long but non-
   exhaustive search was 1004 code structures (850 for length/literals
   and 154 for distances, the latter actually the result of an
   exhaustive search).  The true maximum is not known, but the value
   below is more than safe. */
#define ENOUGH 1440
#define MAXD 154 
```

Then in zlib 1.2.0, Adler rewrote the table builder to be strictly two levels instead of up to three. That made decoding faster, but silently made the old `154` bound for `DISTS` too small: with a 6-bit distance root, reaching a 15-bit code now needed a single 15 - 6 = 9-bit sub-table (`2⁹ = 512` entries), changing the worst-case `DISTS` table size from `154` to `592`.

Adler kept the old `ENOUGH (1440)` and `MAXD (154)` constants unchanged in zlib 1.2.0. Even worse, `inflate_table()` only checked remaining space while building `LENS`, assuming `DISTS` could never exceed `MAXD`:

```c
/* zlib 1.2.2 - inftrees.c (called for LENS at state->codes, then DISTS) */
used = 1U << root;                          /* 512 for LENS and 64 for DISTS */
if (type == LENS && used >= ENOUGH - MAXD)  /* [1] DISTS is not checked */
    return 1;

for (;;) {
    ...
    do {
        fill -= incr;
        next[(huff >> drop) + fill] = this; /* [2] writes OOB at codes[1440..1443] */
    } while (fill != 0);
    ...
    if (len > root && (huff & mask) != low) {
        if (drop == 0) drop = root;
        next += 1U << curr;

        /* look ahead in count[] to pick sub-table width `curr` (up to 15 - root) */
        curr = len - drop;
        left = (int)(1 << curr);
        while (curr + drop < max) {
            left -= count[curr + drop];
            if (left <= 0) break;
            curr++;
            left <<= 1;
        }

        used += 1U << curr;
        if (type == LENS && used >= ENOUGH - MAXD)  /* [3] 852 >= 1440 - 154 -> FALSE */
            return 1;
        ...
    }
}
```

So on worst-case valid trees, `LENS` requires `852` entries (easily below `1440 - 154 = 1286`), and `DISTS` runs unchecked and writes `592` entries right after it. That writes `1,444` entries into a `1,440` -entry array, overflowing `struct inflate_state` on the heap by four 4-byte `code` structs (16 bytes). This bug is fascinating given how close Mark Adler’s guess came, and how Markus Oberhumer - the discoverer of CVE-2005-1849 - found one of the few counterexamples that overflowed the array in such a large search space.

Here’s an example triggering the bug using ZForge:

```python
from zforge import BackRef, Literal, ZBuilder, bits_from_histogram

lit_852  = bits_from_histogram((0, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 229, 49, 1, 1, 2))
dist_592 = bits_from_histogram((0, 1, 1, 1, 1, 0, 0, 1, 9, 9, 1, 1, 1, 1, 1, 2))

poc_2005_1849 = (
    ZBuilder(fmt="raw")
    .add_dynamic_block(
        [Literal(0x41), BackRef(3, 1)],
        lit_lengths=lit_852,
        dist_lengths=dist_592,
        final=True,
    )
    .build()
)
```

In `zlib 1.2.3` (July 18, 2005), Adler increased the size of `ENOUGH` from `1440` to `2048` and `MAXD` from `154` to `592`, and the exact same stream decodes cleanly to `"AAAA"`. These are the constants still used in the Linux kernel’s fork of zlib [today](https://github.com/torvalds/linux/blob/8d7fe9885c62fc9a95bf55d9db244d9672a8aadc/lib/zlib_inflate/inftrees.h#L46-L47).

#### Proving “ENOUGH” is indeed enough

On Christmas morning 2006, Adler emailed zlib-devel under [*Huffman counting breakthrough*](https://madler.net/pipermail/zlib-devel_madler.net/2006-December/000978.html):

*“It suddenly occurred to me today how to do something I’ve been trying to figure out, on and off, for about a decade. I then implemented the idea and it worked. I now know how many possible complete deflate literal/length Huffman codes exist. The answer is 18,418,653,064,601,104.”*

Ten days later, he followed up with [*Enough is enough*](https://madler.net/pipermail/zlib-devel_madler.net/2007-January/000981.html):

*“Yes, the ENOUGH #define in inftrees.h is indeed enough. I finally completed an exhaustive calculation, and through several tricks got the execution time down from 36 years to two and half seconds… As it turns out (interesting only in hindsight), my previous heuristic search in fact found the maximum table entries for the length/literal code, which is 852.”*

By pruning reachable states via dynamic programming and memoizing sub-code states above root + 1 bits (bits within the sub-table) in [examples/enough.c](https://github.com/madler/zlib/blob/master/examples/enough.c), `./enough 286 9 15 (LENS)` proved 852 entries were required, and `./enough 30 6 15 (DISTS)` proved 592 entries were required. Since its inception, `enough.c` has been used to calculate Huffman table sizes for projects like WebP, Brotli, JXL, and Jpegli and is also load bearing in those ubiquitous libraries as detailed in [The WebP 0day](https://blog.isosceles.com/the-webp-0day/) (Hawkes).

### #define PKZIP_BUG_WORKAROUND and defense-in-depth

Once enough.c proved the bounds for 286 literal/length and 30 distance symbols, inftrees.c’s runtime check `((type == LENS && used > ENOUGH_LENS) || (type == DISTS && used > ENOUGH_DISTS))` is supposed to be unreachable, and a defense-in-depth check.

However, while reading enough.c and inflate.c earlier this year, I noticed the compile-time option `#ifndef PKZIP_BUG_WORKAROUND` which is still enabled in some applications like `uz`, `unzip` and `ClamAV` for handling ZIP files that contain DEFLATE streams (ZIP compression method 8):

```c
state->nlen = BITS(5) + 257;
state->ndist = BITS(5) + 1;
...
#ifndef PKZIP_BUG_WORKAROUND
if (state->nlen > 286 || state->ndist > 30) {
    strm->msg = (z_const char *)"too many length or distance symbols";
    state->mode = BAD;
    break;
}
#endif
```

With `PKZIP_BUG_WORKAROUND` defined, `inflate()` permits 288 literal/length and 32 distance symbols, where `enough 288 9 15` and `enough 32 6 15` return 854 and 594 (two more than 852 and 592):

```bash
lit_854  = bits_from_histogram((0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 231, 49, 1, 0, 3, 2))
dist_594 = bits_from_histogram((0, 1, 1, 1, 0, 0, 0, 11, 9, 1, 1, 1, 1, 0, 3, 2))
poc_pkzip = (
    ZBuilder(fmt="raw")
    .add_dynamic_block(
        [Literal(0x41), BackRef(3, 1)],
        lit_lengths=lit_854,
        dist_lengths=dist_594,
        hlit_override=31,   # 288 literal/length symbols (> RFC 1951 max of 286)
        hdist_override=31,  # 32 distance symbols (> RFC 1951 max of 30)
        final=True,
    )
    .build()
)
```

I emailed Mark Adler about this bug in March 2026, and he landed commit [63a623c](https://github.com/madler/zlib/commit/63a623cb69cca9c562cce651c578ad4160c2cf00) the same day:

```cpp
-#define ENOUGH_LENS 852
-#define ENOUGH_DISTS 592
+#ifndef PKZIP_BUG_WORKAROUND
+#  define ENOUGH_LENS 852
+#  define ENOUGH_DISTS 592
+#else
+/* That workaround permits 288 literal/length codes and 32 distance codes. */
+#  define ENOUGH_LENS 854
+#  define ENOUGH_DISTS 594
+#endif
```

Built with `-DPKZIP_BUG_WORKAROUND`, zlib before `63a623c` hits `used > ENOUGH_LENS (854 > 852)` on poc_pkzip and returns `Z_DATA_ERROR` (“invalid literal/lengths set”); after `63a623c`, it decodes to “AAAA”. Because Mark Adler kept that runtime check in inftrees.c and extended it to both `LENS` and `DISTS` after CVE-2005-1849, this bug never became a heap buffer overflow.

If this fixed-size two-level Huffman table looks familiar, `enough.c` and the same lookup-table design sat at the center of the libwebp 0-day ([CVE-2023-4863](https://blog.isosceles.com/the-webp-0day/)) almost two decades later. Successors like libwebp omitted that runtime failsafe and trusted enough.c unconditionally, which is one of the reasons why libwebp’s incomplete-tree bug (CVE-2023-4863) became an in-the-wild heap overflow instead of an error.

### LZ77, the sliding window, and CVE-2026-28920

Huffman table construction is only the first of `inflate` ’s two stages. Once the tables are built, the decoder runs LZ77, expanding literals (`0..255`), end-of-block (`256`), and `(length, distance)` back-references (`length` in `3..258`, `distance` in `1..32768`) that were encoded using the Huffman table into uncompressed bytes.

Because callers invoking `inflate()` often don’t know the decompressed size ahead of time (or avoid buffering the entire output in memory at once), applications normally loop with a fixed-size output buffer (often 4 KB or 16 KB). Once a chunk is returned to the caller, `inflate` still needs up to 32 KB of output to satisfy future back-references. It stores them in a 32 KB ring buffer, `state->window`, tracked by three fields in `struct inflate_state`:

-   `state->wsize`: total size of the window, usually 32,768 bytes ([inflate.c:417](https://github.com/apple-oss-distributions/zlib/blob/06673bf7cb4066003fd14a0b87085c05739fc4ac/zlib/inflate.c#L417)).
-   `state->wnext`: index in state->window where the next byte will be written.
-   `state->whave`: number of valid, initialized bytes currently in the window.

`state->window` is allocated lazily inside [updatewindow()](https://github.com/apple-oss-distributions/zlib/blob/06673bf7cb4066003fd14a0b87085c05739fc4ac/zlib/inflate.c#L408), not in `inflateInit()` (where, in the unusual case where the programmer sets `windowBits=0`, the true window size is not yet known because it [is later decoded](https://github.com/madler/zlib/blob/a28e8d5acad59823917e4e556a87584a803ac15e/inflate.c#L554) from the ZLIB header), when returning from `inflate()` at [inf_leave:](https://github.com/apple-oss-distributions/zlib/blob/06673bf7cb4066003fd14a0b87085c05739fc4ac/zlib/inflate.c#L1301)

```c
if (state->window == Z_NULL) {
    state->window = (unsigned char FAR *)
                    ZALLOC(strm, 1U << state->wbits, sizeof(unsigned char));
    if (state->window == Z_NULL) return 1;
}
```

When a caller passes a 4,096-byte output buffer and `inflate()` returns mid-stream after filling it, `updatewindow()` allocates a full 32,768-byte `state->window` via `ZALLOC` (`malloc` under the hood, not zeroed), copies those 4,096 bytes into `window[0..4096]`, and sets `wsize = 32768`, `whave = 4096`, `wnext = 4096`. The remaining 28,672 bytes are uninitialized heap memory.

#### Root cause in apple-zlib’s AddOn/zopt_inffast.c

When a back-reference on a subsequent `inflate()` call reaches past the bytes written to the current output buffer (`dst_available`) into `state->window` (`win_distance = distance - dst_available`), the decoder must verify `win_distance <= state->whave`, not merely `win_distance <= state->wsize`. The slow-path within apple-zlib, inherited unchanged from upstream zlib, enforces this and fails with “invalid distance too far back”.

```c
void ZLIB_INTERNAL inflate_fast(z_streamp strm, unsigned start) {
  ...
  window   = state->window;
  win_size = state->wsize;
  win_top  = (state->whave >= win_size) && (state->wnext == 0) ? win_size : state->wnext;
  ...
  const uint32_t dst_available = (uint32_t)(dst_buffer - dst_begin);
  if (distance > dst_available)
  {
    const uint32_t win_distance = distance - dst_available;
    uint32_t match_pos = win_top - win_distance;
    // Match starts in [0, win_top)?
    if ((int32_t)match_pos >= 0)
    {
      if (unlikely(match_pos + length > win_top)) goto match_copy_edge_cases;
    } else
    {
      // Match starts in [win_top, win_size)
      match_pos += win_size;
      // Out of window?
      if (unlikely((int32_t)match_pos < (int32_t)win_top))
      {
        strm->msg = (z_const char*)"invalid distance too far back";
        state->mode = BAD;
        break;
      }
    }
    ...
```

In apple-zlib’s optimized fast path, `win_top` marks the end of the newest bytes in `state->window` (when a full circular window wraps `wnext` back to 0, `win_top` is set to `win_size`; when the window is only partially filled, `win_top == state->wnext == state->whave`).

To see what goes wrong, compare what the `else` branch assumes against what actually lives in `state->window` after a 4,096-byte first call:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f963e24f33294bab.png)

Plugging concrete numbers into the wrap check, suppose the 4,096 bytes from the first `inflate()` call now sit in `state->window`. Mid-way through the second `inflate()` call, after writing 1 byte to a fresh output buffer (`win_size = 32768`, `win_top = whave = 4096`, `dst_available = 1`), the decoder encounters a back-reference with `distance = 32768` and `length = 258`:

```c
const uint32_t win_distance = distance - dst_available;   /* 32768 - 1 = 32767 */
uint32_t match_pos = win_top - win_distance;              /* 4096 - 32767 = -28671 (< 0) */
...
match_pos += win_size;                                    /* -28671 + 32768 = 4097 */
if (unlikely((int32_t)match_pos < (int32_t)win_top))      /* 4097 < 4096 -> FALSE! */
```

Substitute `match_pos = win_top - win_distance + win_size` into `match_pos < win_top`, and `win_top` cancels out completely:

```
win_top - win_distance + win_size < win_top   <=>   win_distance > win_size
```

Because `state->whave` is never checked, `4097 < 4096` is false and `inflate_fast` copies 258 uninitialized heap bytes from `window[4097..4354]` straight into the output buffer.

#### Crafting the bitstream

To stay inside `AddOn/zopt_inffast.c` instead of hitting the slow-path `whave` [check](https://github.com/apple-oss-distributions/zlib/blob/06673bf7cb4066003fd14a0b87085c05739fc4ac/zlib/inflate.c#L1192)`,` `inflate()` requires `avail_in >= 25` and `avail_out >= 323` which is a simple constraint to work around. In `ZForge`, the entire reproducer is a single fixed block:

```python
from zforge import BackRef, Literal, ZBuilder

poc_2026_28920 = (
    ZBuilder(fmt="raw")
    .add_fixed_block(
        # Fill Call 1's 4,096 B buffer so updatewindow() allocates the 32 KB window (whave=4096),
        # plus 1 extra literal to park Call 2 in `case LIT:` and enter inflate_fast (not slow path).
        [Literal(ord("1"))] * 4097

        # With distance == win_size (32,768), match_pos = 4096 + dst_available:
        # repeating the same pair walks contiguously across window[4097..7966] (3,870 B).
        + [BackRef(258, 32768)] * 15

        # Pad avail_in >= 25 B (INFLATE_MIN_INPUT) through Pair 15 so inflate_fast runs
        # instead of the slow-path check (20 literals fail).
        + [Literal(ord("2"))] * 21,
        final=True,
    )
    .build()
)
```

Once AddOn/zopt_inffast.c is built under MSan with a 4 KB streaming output buffer, catching the uninitialized read is straightforward; ZForge makes it trivial to go past a crash and shape the back-references into a deterministic, contiguous 3,870-byte leak.

#### Serendipitously sidestepping Apple’s hardened allocators and MIE

apple-zlib’s commit history explains why those uninitialized bytes are not zeroed on modern Apple devices:

1.  In 2015 (zlib-61.20.1), Apple patched zcalloc() in zlib/zutil.c to zero allocations (`/* to prevent use of uninitialized memory, malloc and bzero */`).
2.  In September 2023 (zlib-91), in the same release that introduced AddOn/zopt_inffast.c without a whave check, Apple reverted `zcalloc()` back to upstream’s unzeroed `malloc(items * size)`.
3.  In October 2025 (zlib-100), Apple added a `Z_ALLOC_WRAPPER` toggle in [zlib/zutil.h:252-256](https://github.com/apple-oss-distributions/zlib/blob/06673bf7cb4066003fd14a0b87085c05739fc4ac/zlib/zutil.h#L252-L256) and built with `-DZ_ALLOC_WRAPPER=0`, so `ZALLOC` calls `malloc((size_t)((items) * (size)))` directly. Clang compiles that direct malloc call into malloc_type_malloc using the generic byte-buffer (`unsigned char *` / `char *`) `type_id` under Apple’s typed allocators.

None of Apple’s current heap mitigations stop this leak:

-   `state->window` is a 32 KB allocation; for performance, `xzone_malloc` only applies zero-on-free to smaller size classes and skips 32 KB allocations (see [libmalloc/doc/xzone_malloc.md#zero-on-free](https://github.com/apple-oss-distributions/libmalloc/blob/af3c5dc3a540eeec030930b35b1349f4de400206/doc/xzone_malloc.md#zero-on-free)).
-   Memory Integrity Enforcement (MIE / EMTE) catches out-of-bounds accesses and use-after-free across mismatched tags, but `inflate_fast` is performing an in-bounds read inside its own freshly allocated, validly tagged 32 KB buffer.

#### Triggering the leak remotely in Safari’s NetworkProcess

This gives us a clean uninitialized heap read in apple-zlib, but how do we trigger it remotely on iOS or macOS and read the leaked bytes back?

A practical remote vector is Safari’s WebSocket permessage-deflate implementation ([RFC 7692](https://datatracker.ietf.org/doc/html/rfc7692)). WebSocket decompression runs inside Safari’s NetworkProcess (which holds cross-origin HTTP responses, cookies, and network buffers across tabs) using a 4,096-byte initial output buffer. Unlike cross-origin HTTP responses, the decompressed WebSocket message is delivered directly to attacker-controlled JavaScript:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7b5ffe6e373b35cc.png)

Running this against Safari on macOS 26.3 and an iPhone 17 Pro Max (iOS 26.3, with MIE enabled) leaks 3,870 bytes of `https://abc.xyz` straight into `onmessage`. I reported this issue to Apple in late February 2026. Apple fixed it as CVE-2026-28920 in iOS 26.5 and macOS 26.5 (plus backports to iOS 18.7.9 and older macOS releases) with a one-line change in `AddOn/zopt_inffast.c` (commit [3dbd1140](https://github.com/apple-oss-distributions/zlib/commit/3dbd11404a18ac1d6ed3ca9c1d6a01d049bf8674)):

```c
-            // Out of window?
-            if (unlikely((int32_t)match_pos < (int32_t)win_top))
+            // Out of window, or pointing to uninitialized data?
+            if (unlikely(win_distance > state->whave))
```

## Conclusions

zlib is one of the most ubiquitous attack surfaces on the internet. As models progress, and as we progress with harnessing the models, we should be testing and re-testing zlib and its widely used forks.

In a recent Project Zero [blog post](https://projectzero.google/2026/10/fuzzing-v-AI.html) comparing fuzzing to LLM-powered code review Samuel Groß wrote “For now, this means that the two approaches remain complementary, and specialized fuzzing continues to provide value by finding bugs quickly and identifying certain kinds of issues that are otherwise hard to spot.” With ZForge, we experimented with combining the two: using agents to build the specialized synthesizers for manual and LLM assisted auditing, and fuzzing in parallel.

Generating validator-free synthesizers turned out to be not only useful for generating proofs of concept while doing both manual and LLM-assisted security research, but also for quickly understanding vulnerabilities. We are open-sourcing ZForge and our [DeflateIL fuzzer](https://github.com/googleprojectzero/p0tools/tree/master/zforge) (along with synthesizers and fuzzers targeting other codebases later) as a reference and for others to use, though we also recommend applying the build loop described in this post to generate similar tools for testing other formats.

While zlib is small enough that the right harness and sanitizer already go a long way, the same synthesizer and IL fuzzing loop pays off much more sharply on formats like HEVC and AV1. In future posts, I’ll walk through the bugs we found in more complex binary formats.
