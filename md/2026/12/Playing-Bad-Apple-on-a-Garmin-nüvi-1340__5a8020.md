---
title: Playing Bad Apple on a Garmin nüvi 1340
source: https://noh.am/en/posts/garmin-3/
source_host: noh.am
clip_date: 2026-12-28T06:25:12+08:00
trace_id: c4203bf4-eeb3-40b5-b0c1-65e574ce03a8
content_hash: 347bd5eb43f81c26126158b6f2ae287827b6097336b74ae4d25e12778210b1c0
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44375244-d011-81fe-8635-d21a8ac7f50e
ioc: null
---

In [part 1](https://noh.am/en/posts/garmin/) I unpacked the nüvi 1340 firmware and reversed the SD-card loader so I could run my own ARM code. In [part 2](https://noh.am/en/posts/garmin-2/) I dumped the flash, replaced the boot logo and got a chessboard payload drawing on the panel. That was all groundwork for the obvious question: can it play [Bad Apple](https://rule86.neocities.org/)?

Short answer: yes. Here is how the video and audio got small enough, how the decoder works, and where the code actually came from.

## One file, and it has to fit in RAM

There is no filesystem for my payload and no second binary. In [part 1](https://noh.am/en/posts/garmin/) I reversed how `Ldr.bin` gets executed: the boot block reads `SD:/Garmin/Updater/0972/Ldr.bin` into a RAM buffer, the resident loader checks the buffer range and size, copies the whole file to `0x00060000`, verifies that the halfword at `0x60000 + size - 6` is the `0xA55A` trailer, and branches to `0x60000`. In [part 2](https://noh.am/en/posts/garmin-2/) the chessboard payload confirmed the same base: it was linked at `0x60000` and actually ran there. Everything the player needs (the video decoder, the video and the audio) has to live in that one file.

The 64 MiB of `SDRAM` is not all available to the payload either. [Part 2](https://noh.am/en/posts/garmin-2/) showed where the display buffers sit: the primary framebuffer is at `0x03F80800`, the secondary at `0x03FC0400`, each being `0x3FC00` bytes, so ending exactly at `0x04000000`. The payload starts at `0x60000`, adds its `.bss` on top, and also needs its own stack (for example in the chessboard PoC I had put the stack at `0x00078000`), while Bad Apple gets its own layout above the image. All of this must stay below the frame buffers, so I aimed for a final binary size of less than 15 MiB.

For reference, the final payload looks like this:

```text
% arm-none-eabi-size build/payload.elf
   text    data     bss     dec     hex filename
12129864      16   20556 12150436   b966a4 build/payload.elf
```

The `.bss` holds the 16,320-byte previous-frame buffer, the 4,096-byte pixel-expansion LUT and the usual small statics. The stack top ends up at `0x00C07000`, nowhere near the framebuffer. The final ~12 MiB `Ldr.bin` loads and runs fine from `0x60000`.

## What has to fit

The [source video](https://www.youtube.com/watch?v=FtutLA63Cp8) I used is a `480x360` at 30.005 fps, 219-second MP4 (AV1 encoded video with AAC audio). Since the panel is `480x272` `RGB565`, a raw 1-bit (black and white) frame at 30 fps would be:

```text
480 * 272 / 8 = 16,320 bytes per frame
16,320 * 6,572 frames = 107,255,040 bytes (~102 MiB)
```

That is obviously not fitting in one `Ldr.bin` (and I can’t implement an AV1 decoder for this device), so the video goes through a few lossless stages before it is linked in. Audio gets the same treatment. The whole pipeline looks like this:

![encoding-pipeline.drawio.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b6b4feb1bce364fc.png)

![encoding-pipeline.drawio.png](https://noh.am/en/posts/garmin-3/encoding-pipeline.drawio_hu_aa515992c82ac73c.webp "Video and audio encoding pipeline: both streams end up in .rodata inside a single Ldr.bin")

![badapple-source.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4b8df40139ffab43.jpg)

Video and audio encoding pipeline: both streams end up in.rodata inside a single Ldr.bin

![badapple-source.jpg](https://noh.am/en/posts/garmin-3/badapple-source_hu_7bbccebf8c17696e.webp "A 480x272 frame resized from the source video before thresholding")

A 480x272 frame resized from the source video before thresholding

## Video: 1 bit, deltas, RLE, Huffman

Bad Apple is strictly black and white, so there is no reason to waste memory on grayscale or RGB pixels. I use a 1-bit representation: each pixel takes a single bit, packing eight pixels into each byte. At `480x272`, that brings the raw frame size down to just 16,320 bytes.

That’s still quite a lot when dealing with 6,572 frames. Fortunately, consecutive frames in Bad Apple are highly redundant. Most of the image stays unchanged between frames, so I built a small lossless compression pipeline around that observation.

Each frame goes through three stages:

1.  **[XOR delta encoding](https://en.wikipedia.org/wiki/Delta_encoding)**: The first frame is stored as a keyframe and every subsequent frame is XORed byte-by-byte against the previous one. That way unchanged groups of eight pixels produce a zero byte, while only changed regions generate non-zero data. The static backgrounds and relatively slow motion in Bad Apple make this particularly effective.
    
2.  **[RLE](https://en.wikipedia.org/wiki/Run-length_encoding)**: The resulting byte stream is encoded using a simple run-length scheme. Each control byte describes either a sequence of zeros or a sequence of literal bytes:
    
    -   `0x00–0x7F`: skip the next `N` zero bytes (`N = token + 1`, up to 128).
    -   `0x80–0xFF`: copy the next `N` literal bytes (`N = (token & 0x7F) + 1`, up to 128).
    
    This works especially well on XOR deltas, where large unchanged regions become long runs of zeros.
    
3.  **Canonical static [Huffman coding](https://en.wikipedia.org/wiki/Huffman_coding)**: Finally, a Huffman encoder compresses the RLE token stream. It analyzes the entire video in a first pass, builds a frequency table, and generates a code limited to 15 bits. The second pass encodes the frames using that code. Only the 256 code lengths need to be stored in the file header: because the codes are canonical, the decoder can reconstruct the entire codebook from those lengths alone.
    

The file begins with a short header that contains the information required by the decoding algorithm on the device:

```text
header (280 bytes)
  char   magic[4]      "BAP3"
  uint16 width         480
  uint16 height        272
  uint32 fps_milli     30005
  uint32 frame_count   6572
  uint32 data_offset   280
  uint32 reserved      0
  uint8  code_len[256] Huffman code length per byte symbol (0 = unused)

per frame
  uint8  type          0 = delta, 1 = keyframe
  uint32 size          payload length in bytes
  uint8  payload[size] bit-packed Huffman codes, MSB first
```

Running the encoder on the original video produces:

```text
% python encode_video.py --fps 15
source 30.005 fps, step 2, output 15.002 fps
frame 480x272 = 16320 packed bytes
frames 3286, huffman max code 15 bits, 256 symbols used
round-trip verified at frame 1643 (1073 B, 1762 tokens)
duration 219.03s, payload 5.60 MiB, file 5.61 MiB, avg 1786 B/frame
```

```text
% python3 encode_video.py --fps 30
source 30.005 fps, step 1, output 30.005 fps
frame 480x272 = 16320 packed bytes
frames 6572, huffman max code 15 bits, 256 symbols used
round-trip verified at frame 3286 (842 B, 1155 tokens)
duration 219.03s, payload 9.22 MiB, file 9.25 MiB, avg 1471 B/frame
```

The final video.bin is 9.22 MiB in size, with an average of just 1,471 bytes per frame. This is an improvement of x11 compared to the original 1-bit representation, which was 16,320 bytes in size. This was achieved without using any of the complex encoding techniques employed by video encoders.

In other words, the complete video is compressed to roughly 9% of its uncompressed size, without losing a single pixel.

The full encoder is below:

Click to expand `encode_video.py`

```python
#!/usr/bin/env python3
"""Encode a video into the BAP3 1-bit delta/RLE/Huffman stream used by the payload.

Pipeline per frame: threshold to 1 bpp -> XOR with the previous frame ->
zero/literal RLE -> static Huffman over the RLE token stream.

Format (little-endian):

    header:
        char   magic[4]      "BAP3"
        uint16 width         480
        uint16 height        272
        uint32 fps_milli     frame rate * 1000
        uint32 frame_count
        uint32 data_offset   header size (280)
        uint32 reserved      0
        uint8  code_len[256] Huffman code length per byte symbol (0 = unused)

    per frame:
        uint8  type          0 = delta (XOR with previous frame)
                             1 = keyframe (raw packed frame)
        uint32 size          payload length in bytes
        uint8  payload[size] bit-packed Huffman codes (MSB first)

RLE control byte:
    0x00-0x7F  zero run, length = control + 1
    0x80-0xFF  literal, length = (control & 0x7F) + 1

Only the first frame is a keyframe.  Playback is linear, so later keyframes
would only add bytes; XOR deltas are lossless and do not accumulate error.

The Huffman table is built over the whole stream (two passes) and stored in
the header.  Codes are canonical, so the decoder rebuilds them from the 256
code lengths alone.
"""

import argparse
import heapq
import os
import struct

import cv2
import numpy as np

WIDTH = 480
HEIGHT = 272
HEADER_FMT = "<4sHHIIII"
HEADER_SIZE = struct.calcsize(HEADER_FMT) + 256
FRAME_HDR_FMT = "<BI"
FRAME_HDR_SIZE = struct.calcsize(FRAME_HDR_FMT)
MAX_CODE_LEN = 15


def rle_encode(data):
    """Zero-run / literal RLE (see the format comment above)."""
    out = bytearray()
    i = 0
    n = len(data)

    while i < n:
        if data[i] == 0:
            run = 1
            while i + run < n and data[i + run] == 0 and run < 128:
                run += 1
            if run >= 2:
                out.append(run - 1)
                i += run
                continue

        start = i
        length = 0
        while i < n and length < 128:
            if data[i] == 0 and i + 1 < n and data[i + 1] == 0:
                break
            i += 1
            length += 1

        out.append(0x80 | (length - 1))
        out.extend(data[start:start + length])

    return bytes(out)


def rle_decode(data, expected_len):
    """Reference decoder, used to verify the round trip."""
    out = bytearray()
    i = 0
    while i < len(data) and len(out) < expected_len:
        control = data[i]
        i += 1
        if control < 0x80:
            out.extend(b"\x00" * (control + 1))
        else:
            length = (control & 0x7F) + 1
            out.extend(data[i:i + length])
            i += length
    return bytes(out)


def build_code_lengths(freq):
    """Huffman code lengths for a 256-symbol alphabet, limited to 15 bits."""
    heap = []
    for sym, f in enumerate(freq):
        if f:
            heap.append((f, sym, ("leaf", sym)))
    if not heap:
        return [0] * 256
    if len(heap) == 1:
        lengths = [0] * 256
        lengths[heap[0][1]] = 1
        return lengths

    heapq.heapify(heap)
    order = 256
    while len(heap) > 1:
        f1, _, n1 = heapq.heappop(heap)
        f2, _, n2 = heapq.heappop(heap)
        heapq.heappush(heap, (f1 + f2, order, ("node", n1, n2)))
        order += 1

    lengths = [0] * 256

    def walk(node, depth):
        if node[0] == "leaf":
            lengths[node[1]] = depth
        else:
            walk(node[1], depth + 1)
            walk(node[2], depth + 1)

    walk(heap[0][2], 0)

    # Length-limit by flattening the distribution of the deepest codes.
    if max(lengths) > MAX_CODE_LEN:
        lengths = limit_lengths(freq, MAX_CODE_LEN)

    return lengths


def limit_lengths(freq, max_len):
    """Package-merge style length limiting (simple variant)."""
    symbols = [s for s in range(256) if freq[s]]
    n = len(symbols)
    # Start from a flat distribution and shift probability mass until the
    # Kraft sum fits; then assign lengths by sorted frequency.
    weights = sorted(((freq[s], s) for s in symbols), reverse=True)
    lengths = [0] * 256
    # Initial lengths from the unconstrained tree are not available here, so
    # use a greedy Shannon-style assignment and fix the Kraft sum.
    total = sum(f for f, _ in weights)
    import math
    for i, (f, s) in enumerate(weights):
        l = max(1, min(max_len, int(math.ceil(-math.log2(max(f, 1) / total)))))
        lengths[s] = l
    # Ensure Kraft sum <= 1 by lengthening the least frequent codes.
    while True:
        kraft = sum(2.0 ** -lengths[s] for s in symbols)
        if kraft <= 1.0 + 1e-9:
            break
        for f, s in reversed(weights):
            if lengths[s] < max_len:
                lengths[s] += 1
                break
    # Fill unused capacity to make the code complete where possible.
    return lengths


def canonical_codes(lengths):
    """Map symbol -> (code, length) using canonical assignment."""
    max_len = max(lengths) if any(lengths) else 0
    bl_count = [0] * (max_len + 1)
    for l in lengths:
        if l:
            bl_count[l] += 1

    next_code = [0] * (max_len + 1)
    code = 0
    for bits in range(1, max_len + 1):
        code = (code + bl_count[bits - 1]) << 1
        next_code[bits] = code

    codes = {}
    for sym, l in enumerate(lengths):
        if l:
            codes[sym] = (next_code[l], l)
            next_code[l] += 1
    return codes


class BitWriter:
    def __init__(self):
        self.out = bytearray()
        self.acc = 0
        self.nbits = 0

    def write(self, code, length):
        self.acc = (self.acc << length) | code
        self.nbits += length
        while self.nbits >= 8:
            self.nbits -= 8
            self.out.append((self.acc >> self.nbits) & 0xFF)
        self.acc &= (1 << self.nbits) - 1

    def finish(self):
        if self.nbits:
            self.out.append((self.acc << (8 - self.nbits)) & 0xFF)
            self.acc = 0
            self.nbits = 0
        return bytes(self.out)


def huffman_decode(payload, lengths, expected_len):
    """Reference Huffman + RLE decoder, used to verify the round trip."""
    max_len = max(lengths)
    bl_count = [0] * (max_len + 1)
    for l in lengths:
        if l:
            bl_count[l] += 1
    next_code = [0] * (max_len + 1)
    code = 0
    for bits in range(1, max_len + 1):
        code = (code + bl_count[bits - 1]) << 1
        next_code[bits] = code
    decode = {}
    for sym, l in enumerate(lengths):
        if l:
            decode[(l, next_code[l])] = sym
            next_code[l] += 1

    out = bytearray()
    acc = 0
    nbits = 0
    pos = 0
    while len(out) < expected_len:
        while nbits < max_len and pos < len(payload):
            acc = (acc << 8) | payload[pos]
            pos += 1
            nbits += 8
        found = False
        for l in range(1, min(max_len, nbits) + 1):
            prefix = (acc >> (nbits - l)) & ((1 << l) - 1)
            if (l, prefix) in decode:
                out.append(decode[(l, prefix)])
                nbits -= l
                acc &= (1 << nbits) - 1
                found = True
                break
        if not found:
            break
    return rle_decode(out, expected_len)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("-i", "--input", default="badapple.mp4")
    ap.add_argument("-o", "--output", default="out/video.bin")
    ap.add_argument("--fps", type=float, default=10.0)
    ap.add_argument("--width", type=int, default=WIDTH)
    ap.add_argument("--height", type=int, default=HEIGHT)
    ap.add_argument("--threshold", type=int, default=128)
    args = ap.parse_args()

    cap = cv2.VideoCapture(args.input)
    if not cap.isOpened():
        raise SystemExit(f"cannot open {args.input}")

    source_fps = cap.get(cv2.CAP_PROP_FPS)
    if source_fps <= 0:
        raise SystemExit("invalid source fps")

    frame_step = max(1, round(source_fps / args.fps))
    actual_fps = source_fps / frame_step
    frame_bytes = (args.width * args.height + 7) // 8

    print(f"source {source_fps:.3f} fps, step {frame_step}, output {actual_fps:.3f} fps")
    print(f"frame {args.width}x{args.height} = {frame_bytes} packed bytes")

    # Pass 1: build the RLE streams and the symbol histogram.
    cap.set(cv2.CAP_PROP_POS_FRAMES, 0)
    previous = None
    streams = []
    types = []
    freq = [0] * 256
    source_index = 0
    while True:
        ret, frame = cap.read()
        if not ret:
            break
        if source_index % frame_step:
            source_index += 1
            continue
        source_index += 1

        frame = cv2.resize(frame, (args.width, args.height),
                           interpolation=cv2.INTER_AREA)
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        binary = (gray >= args.threshold).astype(np.uint8)
        packed = np.packbits(binary.reshape(-1), bitorder="big").tobytes()
        assert len(packed) == frame_bytes

        if previous is None:
            raw = packed
            ftype = 1
        else:
            raw = bytes(a ^ b for a, b in zip(packed, previous))
            ftype = 0

        stream = rle_encode(raw)
        for b in stream:
            freq[b] += 1
        streams.append(stream)
        types.append(ftype)
        previous = packed
    cap.release()

    frame_count = len(streams)
    if not frame_count:
        raise SystemExit("no frames decoded")

    lengths = build_code_lengths(freq)
    codes = canonical_codes(lengths)
    max_len = max(lengths)
    print(f"frames {frame_count}, huffman max code {max_len} bits, "
          f"{sum(1 for l in lengths if l)} symbols used")

    # Pass 2: Huffman-encode each frame.
    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    total_payload = 0
    with open(args.output, "wb") as f:
        f.write(struct.pack(HEADER_FMT, b"BAP3", args.width, args.height,
                            round(actual_fps * 1000), frame_count,
                            HEADER_SIZE, 0))
        f.write(bytes(lengths))
        for ftype, stream in zip(types, streams):
            bw = BitWriter()
            for b in stream:
                code, length = codes[b]
                bw.write(code, length)
            payload = bw.finish()
            f.write(struct.pack(FRAME_HDR_FMT, ftype, len(payload)))
            f.write(payload)
            total_payload += len(payload)

    # Verify one middle frame round-trips through the reference decoder.
    mid = frame_count // 2
    with open(args.output, "rb") as f:
        f.seek(HEADER_SIZE)
        for i in range(frame_count):
            ftype, size = struct.unpack(FRAME_HDR_FMT, f.read(FRAME_HDR_SIZE))
            payload = f.read(size)
            if i == mid:
                got = huffman_decode(payload, lengths, frame_bytes)
                want = rle_decode(streams[i], frame_bytes)
                assert got == want, f"round-trip mismatch at frame {i}"
                print(f"round-trip verified at frame {mid} "
                      f"({len(payload)} B, {sum(1 for b in streams[i] if b)} tokens)")

    size = os.path.getsize(args.output)
    duration = frame_count / actual_fps
    print(f"duration {duration:.2f}s, payload {total_payload/1024/1024:.2f} MiB, "
          f"file {size/1024/1024:.2f} MiB, "
          f"avg {total_payload/max(frame_count,1):.0f} B/frame")

    stats = os.path.splitext(args.output)[0] + ".txt"
    with open(stats, "w") as s:
        s.write(f"frames={frame_count}\n")
        s.write(f"fps_milli={round(actual_fps*1000)}\n")
        s.write(f"duration_ms={round(duration*1000)}\n")
        s.write(f"bytes={size}\n")
        s.write(f"avg_frame_bytes={total_payload/max(frame_count,1):.0f}\n")


if __name__ == "__main__":
    main()
```

## Audio: half a byte per sample

The audio comes from the same MP4 as the video. I first extract its soundtrack as mono, 16-bit PCM at 22.05 kHz using `ffmpeg`. The Python encoder then converts it to **4-bit IMA ADPCM**, a simple compression format that stores each sample using just four bits instead of the original sixteen.

That’s a fourfold reduction in size: each sample takes half a byte. For the entire 219-second soundtrack, the result is just 2.3 MiB.

As for the video file, the audio file starts with a small header containing the sample rate, total number of samples, and the initial state needed by the ADPCM decoder:

```text
header (16 bytes)
  char   magic[4]      "BAU1"
  uint32 sample_rate   22050
  uint32 sample_count  4832256
  int16  predictor     initial IMA state
  uint8  index         initial IMA step index (0–88)
  uint8  reserved      0

data                   sample_count nibbles, low nibble first
```

The encoder produces:

```text
% python3 encode_audio.py
4832256 samples at 22050 Hz (219.15s)
ADPCM round-trip SNR 25.0 dB
file 2.30 MiB, 0.500 B/sample
wrote out/audio.bin
```

The full encoder is below:

Click to expand `encode_audio.py`

```python
#!/usr/bin/env python3
"""Encode the movie audio into the BAU1 IMA-ADPCM stream used by the payload.

The payload plays audio at the MSP0 rate (44.117 kHz) and repeats every decoded
sample twice (44.117/22.05 = 2.0008), so the source is encoded at 22.05 kHz
mono.  That is a 0.04% pitch error, inaudible, and still fits the RAM budget.

Format (little-endian):

    char   magic[4]      "BAU1"
    uint32 sample_rate   e.g. 11025
    uint32 sample_count  decoded samples
    int16  predictor     initial IMA state
    uint8  index         initial IMA step index (0..88)
    uint8  reserved      0
    data                 sample_count nibbles, low nibble first

IMA ADPCM (the classic 4-bit variant) is used because it is ~4x smaller than
16-bit PCM and decodes with two small tables.
"""

import argparse
import os
import struct
import subprocess
import sys
import wave

import numpy as np

HEADER_FMT = "<4sIIhBB"
HEADER_SIZE = struct.calcsize(HEADER_FMT)

STEP_TABLE = [
    7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31,
    34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143,
    157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544,
    598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707,
    1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871,
    5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635,
    13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767,
]

INDEX_TABLE = [
    -1, -1, -1, -1, 2, 4, 6, 8,
    -1, -1, -1, -1, 2, 4, 6, 8,
]


def clamp16(v):
    return -32768 if v < -32768 else 32767 if v > 32767 else v


def ima_encode(samples):
    predictor = 0
    index = 0
    out = bytearray()
    low = True
    byte = 0

    for sample in samples:
        step = STEP_TABLE[index]
        diff = int(sample) - predictor

        nibble = 0
        if diff < 0:
            nibble = 8
            diff = -diff
        if diff >= step:
            nibble |= 4
            diff -= step
        if diff >= step >> 1:
            nibble |= 2
            diff -= step >> 1
        if diff >= step >> 2:
            nibble |= 1

        # Decoder-equivalent predictor update (must match the C decoder).
        delta = step >> 3
        if nibble & 4:
            delta += step
        if nibble & 2:
            delta += step >> 1
        if nibble & 1:
            delta += step >> 2
        if nibble & 8:
            predictor -= delta
        else:
            predictor += delta
        predictor = clamp16(predictor)

        index += INDEX_TABLE[nibble]
        index = 0 if index < 0 else 88 if index > 88 else index

        if low:
            byte = nibble
            low = False
        else:
            out.append(byte | (nibble << 4))
            low = True

    if not low:
        out.append(byte)

    return bytes(out)


def ima_decode(data, count):
    """Reference decoder, used to verify the encoder round-trip."""
    predictor = 0
    index = 0
    out = []
    for i in range(count):
        b = data[i >> 1]
        nibble = (b & 0x0F) if (i & 1) == 0 else (b >> 4)
        step = STEP_TABLE[index]
        delta = step >> 3
        if nibble & 4:
            delta += step
        if nibble & 2:
            delta += step >> 1
        if nibble & 1:
            delta += step >> 2
        predictor = clamp16(predictor - delta if nibble & 8 else predictor + delta)
        index += INDEX_TABLE[nibble]
        index = 0 if index < 0 else 88 if index > 88 else index
        out.append(predictor)
    return np.array(out, dtype=np.int16)


def extract_pcm(src, rate, dst):
    cmd = [
        "ffmpeg", "-v", "error", "-y", "-i", src,
        "-vn", "-ac", "1", "-ar", str(rate),
        "-f", "s16le", "-acodec", "pcm_s16le", dst,
    ]
    subprocess.run(cmd, check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("-i", "--input", default="badapple.mp4")
    ap.add_argument("-o", "--output", default="out/audio.bin")
    ap.add_argument("--rate", type=int, default=22050)
    args = ap.parse_args()

    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    pcm_path = os.path.join(os.path.dirname(os.path.abspath(args.output)), "audio.pcm")

    extract_pcm(args.input, args.rate, pcm_path)
    raw = np.fromfile(pcm_path, dtype="<i2")
    samples = raw.astype(np.int32)

    print(f"{len(samples)} samples at {args.rate} Hz "
          f"({len(samples)/args.rate:.2f}s)")

    payload = ima_encode(samples)

    decoded = ima_decode(payload, len(samples))
    err = samples - decoded.astype(np.int32)
    snr = 10.0 * np.log10(np.sum(samples.astype(np.float64) ** 2) /
                          max(np.sum(err.astype(np.float64) ** 2), 1.0))
    print(f"ADPCM round-trip SNR {snr:.1f} dB")

    with open(args.output, "wb") as f:
        f.write(struct.pack(HEADER_FMT, b"BAU1", args.rate, len(samples),
                            0, 0, 0))
        f.write(payload)

    size = os.path.getsize(args.output)
    print(f"file {size/1024/1024:.2f} MiB, {size/len(samples):.3f} B/sample")
    print(f"wrote {args.output}")


if __name__ == "__main__":
    main()
```

Both blobs are linked into the payload as binary objects with `objcopy -I binary` and end up in `.rodata`. The totals are:

| Piece | Bytes |
| --- | --- |
| `video.bin` | 9,703,604 |
| `audio.bin` | 2,416,144 |
| **streams total** | **12,119,748** |
| decoder, headers, padding, trailer | 10,142 |
| **`Ldr.bin`** | **12,129,890** |

## Decoding on the nüvi

With both files encoded, the remaining task is to play them back on the Garmin.

`video.c` handles video decoding. It reads each compressed frame, reverses the Huffman and RLE compression, and reconstructs the original image using the XOR differences between consecutive frames. Unchanged parts of the image are simply left untouched in the framebuffer, while changed pixels are updated. Since the video resolution is exactly `480x272`, it fits the display without any scaling.

`badapple.c` handles playback. It loads the audio and video headers, starts the audio stream, and uses the device’s hardware timer to keep the video running at its original 30 fps.

The audio also needs constant attention. The hardware has a very small output buffer, so the player regularly feeds it more decoded samples while processing video frames and waiting for the next frame deadline. This keeps the sound continuous without interrupting video playback.

Once the video ends, the player displays a final **“THANKS FOR WATCHING:p”** screen.

The complete player source is below:

Click to expand [`badapple.h`](https://github.com/NohamR/garmin-nuvi1340-re/blob/main/badapple/src/badapple.h)

```c
#ifndef BADAPPLE_H
#define BADAPPLE_H

/* Play the embedded Bad Apple video + audio.  Returns 1 if the stream was
 * decoded to the end, 0 if the video blob was unusable. */
int badapple_play(void);

#endif /* BADAPPLE_H */
```

Click to expand [`badapple.c`](https://github.com/NohamR/garmin-nuvi1340-re/blob/main/badapple/src/badapple.c)

```c
/*
 * badapple.c - play the embedded Bad Apple stream.
 *
 * Both blobs are linked in as ELF objects (objcopy -I binary), so the whole
 * player is a single Ldr.bin: decoder + video + audio.
 *
 * A/V sync: the MSP0 sample-rate generator is the real-time master.  Video
 * frames are paced against clock_get_ticks() (MTU1 timer 3, 3.25 MHz) and
 * audio_pump() is called from every wait loop and from inside the decoder, so
 * the 8-deep TX FIFO never underruns.
 */
#include "badapple.h"

#include "audio.h"
#include "clock.h"
#include "fb.h"
#include "video.h"

/* objcopy -I binary symbols (files copied into build/ as *_blob.bin). */
extern const uint8_t _binary_video_blob_bin_start[];
extern const uint8_t _binary_video_blob_bin_end[];
extern const uint8_t _binary_audio_blob_bin_start[];
extern const uint8_t _binary_audio_blob_bin_end[];

#define BAU1_HEADER_SIZE 16u

static inline uint32_t rd32(const uint8_t *p)
{
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) |
           ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

int badapple_play(void)
{
    const uint8_t *vdata = _binary_video_blob_bin_start;
    uint32_t vsize = (uint32_t)(_binary_video_blob_bin_end -
                                _binary_video_blob_bin_start);
    const uint8_t *adata = _binary_audio_blob_bin_start;
    uint32_t asize = (uint32_t)(_binary_audio_blob_bin_end -
                                _binary_audio_blob_bin_start);

    video_t video;
    if (!video_open(&video, vdata, vsize))
        return 0;

    /* Start from black so the skipped (unchanged) groups are already correct. */
    fb_clear(FB_BLACK);

    unsigned ast = audio_init();

    /* BAU1: "BAU1", u32 rate, u32 samples, i16 predictor, u8 index, u8 pad. */
    int have_audio = 0;
    if ((ast & AUDIO_MSP_OK) && asize >= BAU1_HEADER_SIZE &&
        adata[0] == 'B' && adata[1] == 'A' &&
        adata[2] == 'U' && adata[3] == '1') {
        uint32_t samples = rd32(adata + 8);
        int16_t predictor = (int16_t)(adata[12] | ((uint16_t)adata[13] << 8));
        uint8_t index = adata[14];

        if (asize >= BAU1_HEADER_SIZE + (samples + 1u) / 2u) {
            audio_stream_start(adata + BAU1_HEADER_SIZE, samples,
                               predictor, index);
            have_audio = 1;
        }
    }

    /* Frame period in 3.25 MHz ticks (truncation costs < 1 tick per frame). */
    uint32_t period = (uint32_t)(((uint64_t)CLOCK_HZ * 1000u) /
                                 video.fps_milli);
    uint32_t next = clock_get_ticks();

    if (have_audio)
        audio_pump();           /* prime the TX FIFO */

    for (uint32_t i = 0; i < video.frame_count; i++) {
        if (!video_decode_frame(&video))
            break;

        next += period;
        while ((int32_t)(clock_get_ticks() - next) < 0)
            audio_pump();
    }

    /* The audio is a few tens of ms longer than the video; let it finish. */
    if (have_audio) {
        uint32_t limit = clock_get_ticks() + 3u * CLOCK_HZ;
        while (!audio_stream_done() &&
               (int32_t)(clock_get_ticks() - limit) < 0)
            audio_pump();
    }

    audio_shutdown();
    return 1;
}
```

Click to expand [`video.h`](https://github.com/NohamR/garmin-nuvi1340-re/blob/main/badapple/src/video.h)

```c
/*
 * video.h - BAP3 1-bit delta/RLE/Huffman video decoder for the nuvi 1340.
 *
 * The stream is produced by scripts/encode_video.py:
 *
 *   header  "BAP3", u16 width, u16 height, u32 fps_milli, u32 frame_count,
 *           u32 data_offset, u32 reserved, u8 code_len[256]
 *   frame   u8 type, u32 size, payload[size]
 *
 * Each frame expands to width*height/8 packed bytes.  The bytes are XOR
 * deltas against the previous frame (the first frame is a keyframe, which is
 * the same thing with a zero previous frame).  Zero delta bytes are skipped
 * entirely, so only changed 8-pixel groups are written to the framebuffer.
 *
 * The payload is a static Huffman code over the RLE token stream; the RLE is
 *   0x00-0x7F  zero run,  length = token + 1
 *   0x80-0xFF  literal,   length = (token & 0x7F) + 1, followed by literals
 */
#ifndef VIDEO_H
#define VIDEO_H

#include <stdint.h>

typedef struct {
    const uint8_t *data;
    uint32_t size;
    uint32_t pos;             /* next frame header offset                 */
    uint32_t frame_count;
    uint32_t frames_done;
    uint32_t fps_milli;
    uint16_t width;
    uint16_t height;
    uint16_t frame_bytes;

    /* Canonical Huffman decode tables, rebuilt from the 256 code lengths. */
    uint16_t count[16];
    uint16_t first_code[16];
    uint16_t first_index[16];
    uint8_t sym[256];
} video_t;

/* Parse the header and prepare the decoder.  Returns 1 on success. */
int video_open(video_t *v, const uint8_t *data, uint32_t size);

/* Decode the next frame into the framebuffer.  Returns 0 at end of stream or
 * on a malformed frame. */
int video_decode_frame(video_t *v);

#endif /* VIDEO_H */
```

Click to expand [`video.c`](https://github.com/NohamR/garmin-nuvi1340-re/blob/main/badapple/src/video.c)

```c
#include "video.h"

#include "audio.h"
#include "fb.h"

#define BAP3_HEADER_SIZE 280u   /* 24-byte header + 256 code lengths */

/* Previous packed frame; the delta is XORed into this in place. */
static uint8_t prev_frame[FB_WIDTH * FB_HEIGHT / 8u];

/* 8 pixels per packed byte, MSB first, as 16-bit RGB565 black/white. */
static uint16_t expand_lut[256][8];
static int lut_ready;

static inline uint16_t rd16(const uint8_t *p)
{
    return (uint16_t)(p[0] | ((uint16_t)p[1] << 8));
}

static inline uint32_t rd32(const uint8_t *p)
{
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) |
           ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

static void build_lut(void)
{
    if (lut_ready)
        return;
    for (int v = 0; v < 256; v++)
        for (int k = 0; k < 8; k++)
            expand_lut[v][k] = (v & (0x80 >> k)) ? FB_WHITE : FB_BLACK;
    lut_ready = 1;
}

static void build_huffman(video_t *v, const uint8_t *lens)
{
    for (int i = 0; i < 16; i++)
        v->count[i] = 0;
    for (int i = 0; i < 256; i++)
        if (lens[i])
            v->count[lens[i]]++;

    uint16_t code = 0;
    uint16_t index = 0;
    for (int bits = 1; bits <= 15; bits++) {
        v->first_code[bits] = code;
        v->first_index[bits] = index;
        code = (uint16_t)((code + v->count[bits]) << 1);
        index = (uint16_t)(index + v->count[bits]);
    }

    index = 0;
    for (int bits = 1; bits <= 15; bits++)
        for (int s = 0; s < 256; s++)
            if (lens[s] == bits)
                v->sym[index++] = (uint8_t)s;
}

int video_open(video_t *v, const uint8_t *data, uint32_t size)
{
    if (size < BAP3_HEADER_SIZE)
        return 0;
    if (data[0] != 'B' || data[1] != 'A' || data[2] != 'P' || data[3] != '3')
        return 0;

    v->data = data;
    v->size = size;
    v->width = rd16(data + 4);
    v->height = rd16(data + 6);
    v->fps_milli = rd32(data + 8);
    v->frame_count = rd32(data + 12);
    v->pos = rd32(data + 16);
    v->frames_done = 0;

    if (v->width != FB_WIDTH || v->height != FB_HEIGHT)
        return 0;
    if (v->fps_milli == 0 || v->frame_count == 0)
        return 0;
    if (v->pos < BAP3_HEADER_SIZE || v->pos > size)
        return 0;

    v->frame_bytes = (uint16_t)((uint32_t)v->width * v->height / 8u);

    build_huffman(v, data + 24);
    build_lut();

    for (uint32_t i = 0; i < sizeof(prev_frame); i++)
        prev_frame[i] = 0;

    return 1;
}

/* ---- Bit reader / Huffman ------------------------------------------------ */

typedef struct {
    const uint8_t *p;
    const uint8_t *end;
    uint32_t acc;
    int nbits;
} bitreader;

static inline int br_bit(bitreader *br)
{
    if (br->nbits == 0) {
        if (br->p >= br->end)
            return 0;
        br->acc = *br->p++;
        br->nbits = 8;
    }
    br->nbits--;
    return (int)((br->acc >> br->nbits) & 1u);
}

static inline uint8_t huff_decode(const video_t *v, bitreader *br)
{
    int code = 0;
    for (int len = 1; len <= 15; len++) {
        code = (code << 1) | br_bit(br);
        uint16_t cnt = v->count[len];
        if (cnt) {
            int q = code - v->first_code[len];
            if (q >= 0 && q < (int)cnt)
                return v->sym[v->first_index[len] + (uint16_t)q];
        }
    }
    return 0;
}

int video_decode_frame(video_t *v)
{
    if (v->frames_done >= v->frame_count)
        return 0;
    if (v->pos + 5u > v->size)
        return 0;

    const uint8_t *p = v->data + v->pos;
    uint32_t payload = rd32(p + 1);
    if (v->pos + 5u + payload > v->size)
        return 0;

    bitreader br;
    br.p = p + 5;
    br.end = p + 5 + payload;
    br.acc = 0;
    br.nbits = 0;

    volatile uint16_t *fb = fb_buffer();
    uint32_t i = 0;
    uint32_t total = v->frame_bytes;

    while (i < total) {
        uint8_t token = huff_decode(v, &br);

        if (token < 0x80u) {
            /* Unchanged 8-pixel groups: leave the framebuffer as it is. */
            i += (uint32_t)token + 1u;
            if (i > total)
                i = total;
        } else {
            uint32_t n = (uint32_t)(token & 0x7Fu) + 1u;
            if (i + n > total)
                n = total - i;

            volatile uint16_t *dst = fb + (uint32_t)i * 8u;
            while (n--) {
                uint8_t d = huff_decode(v, &br);
                uint8_t px = (uint8_t)(prev_frame[i] ^ d);
                prev_frame[i] = px;

                const uint16_t *e = expand_lut[px];
                dst[0] = e[0];
                dst[1] = e[1];
                dst[2] = e[2];
                dst[3] = e[3];
                dst[4] = e[4];
                dst[5] = e[5];
                dst[6] = e[6];
                dst[7] = e[7];

                i++;
                dst += 8;

                /* The audio FIFO holds only ~8 frames (~181 us), so feed it
                 * from inside the decode loop as well. */
                if ((i & 7u) == 0)
                    audio_pump();
            }
        }
    }

    v->pos += 5u + payload;
    v->frames_done++;
    return 1;
}
```

Click to expand [`main.c`](https://github.com/NohamR/garmin-nuvi1340-re/blob/main/badapple/src/main.c)

```c
/* Garmin nüvi 1340 entry point: Bad Apple video + audio player. */
#include "fb.h"
#include "badapple.h"

void main(void)
{
    if (!fb_init())
        return;

    badapple_play();

    fb_clear(FB_BLACK);
    fb_fill_rect(80, 117, FB_WIDTH - 80*2, 2, FB_RGB(0, 96, 192));
    fb_draw_text(108, 129, "THANKS FOR WATCHING :p", FB_WHITE, 2);
    fb_fill_rect(80, 153, FB_WIDTH - 160, 2, FB_RGB(0, 96, 192));
    fb_draw_text(153, 166, "BAD APPLE ON GARMIN NUVI 1340",
                 FB_RGB(160, 200, 255), 1);
    fb_present();
}
```

Click to expand the [`Makefile`](https://github.com/NohamR/garmin-nuvi1340-re/blob/main/badapple/src/Makefile)

```ruby
# Build Ldr.bin for the Garmin nuvi 1340.
#
#   make                          # build Ldr.bin
#   make SIZE=0x100000            # zero-pad the container to a fixed size
#   make SIZE=0x800000 FILL=ramp  # pad with a verifiable address ramp
#   make sizetest                 # build a ladder of padded images (see below)
#   make CROSS=arm-none-eabi-  V=1
#   make clean
#
# Size limits (see mkldr.sh): the container is refused above MAX_SIZE
# (24,617,932 B) unless FORCE=1, and warned about above WARN_SIZE (7 MiB).

CROSS  ?= arm-none-eabi-
BUILD  := build
OUT    ?= Ldr.bin
SIZE   ?=
FILL   ?= zero
FORCE  ?=
BASE   := 0x60000          # must match link.ld

CC      := $(CROSS)gcc
OBJCOPY := $(CROSS)objcopy

# Player sources live here; the hardware layer is shared with ../../platform.
PLATFORM ?= ../../platform
vpath %.c . $(PLATFORM)
vpath %.S . $(PLATFORM)

SRCS_C := main.c video.c badapple.c fb.c font.c clock.c i2c.c audio.c
SRCS_S := start.S
OBJS   := $(addprefix $(BUILD)/,$(SRCS_C:.c=.o) $(SRCS_S:.S=.o)) \
          $(BUILD)/video_blob.o $(BUILD)/audio_blob.o

# Encoder output, linked into the payload as binary objects.
BLOB_DIR := ../scripts/out

ARCHFLAGS := -mcpu=arm926ej-s -marm
CFLAGS    := $(ARCHFLAGS) -Os -Wall -Wextra -ffreestanding -fno-builtin \
             -fno-stack-protector -fno-exceptions -I. -I$(PLATFORM)
ASFLAGS   := $(ARCHFLAGS) -I. -I$(PLATFORM)
LDFLAGS   := $(ARCHFLAGS) -nostdlib -nostartfiles -T $(PLATFORM)/link.ld \
             -Wl,-Map,$(BUILD)/payload.map
LDLIBS    := -lgcc

# With a fixed SIZE, put .bss and the stack above the padded container.
ifneq ($(strip $(SIZE)),)
CONTAINER_END := $(shell printf '0x%x' $$(( $(BASE) + $(SIZE) )))
LDFLAGS += -Wl,--defsym=__container_end=$(CONTAINER_END)
endif

ifeq ($(V),1)
  Q :=
else
  Q := @
endif

.PHONY: all clean sizetest always
all: $(OUT)

$(BUILD):
	$(Q)mkdir -p $@

# Relink when SIZE changes (the link layout depends on it).
$(BUILD)/params: always | $(BUILD)
	@printf 'SIZE=%s\n' '$(SIZE)' | cmp -s - $@ || printf 'SIZE=%s\n' '$(SIZE)' > $@
always:

$(BUILD)/%.o: %.c | $(BUILD)
	@echo "  CC      $<"
	$(Q)$(CC) $(CFLAGS) -MMD -MP -c $< -o $@

$(BUILD)/%.o: %.S | $(BUILD)
	@echo "  AS      $<"
	$(Q)$(CC) $(ASFLAGS) -MMD -MP -c $< -o $@

# Embedded blobs.  They are copied to build/ first so the generated symbols are
# the short, predictable _binary_video_blob_bin_start/end pair.
$(BUILD)/video_blob.bin: $(BLOB_DIR)/video.bin | $(BUILD)
	$(Q)cp $< $@

$(BUILD)/audio_blob.bin: $(BLOB_DIR)/audio.bin | $(BUILD)
	$(Q)cp $< $@

$(BUILD)/video_blob.o: $(BUILD)/video_blob.bin
	@echo "  BLOB    $<"
	$(Q)cd $(BUILD) && $(OBJCOPY) -I binary -O elf32-littlearm -B arm \
	    --rename-section .data=.rodata,alloc,load,readonly,data,contents \
	    video_blob.bin video_blob.o

$(BUILD)/audio_blob.o: $(BUILD)/audio_blob.bin
	@echo "  BLOB    $<"
	$(Q)cd $(BUILD) && $(OBJCOPY) -I binary -O elf32-littlearm -B arm \
	    --rename-section .data=.rodata,alloc,load,readonly,data,contents \
	    audio_blob.bin audio_blob.o

$(BUILD)/payload.elf: $(OBJS) $(PLATFORM)/link.ld $(BUILD)/params
	@echo "  LD      $@"
	$(Q)$(CC) $(LDFLAGS) $(OBJS) $(LDLIBS) -o $@

$(BUILD)/payload.bin: $(BUILD)/payload.elf
	@echo "  OBJCOPY $@"
	$(Q)$(OBJCOPY) -O binary $< $@

$(OUT): $(BUILD)/payload.bin $(BUILD)/payload.elf $(PLATFORM)/mkldr.sh
	@echo "  MKLDR   $@"
	$(Q)CROSS=$(CROSS) BASE=$(BASE) FILL=$(FILL) FORCE=$(FORCE) \
	    bash $(PLATFORM)/mkldr.sh $(BUILD)/payload.elf $(BUILD)/payload.bin $@ $(SIZE)
	@echo "Deploy as SD:/Garmin/Updater/0972/Ldr.bin (delete last_id.bin)."

# Size ladder: one ramp-filled image per size. Try them one at a time, smallest
# first; the biggest one that boots (and passes the ramp check, see
# snippets/ramp_check.c) is what the loader and heap accept on this unit.
SIZES ?= 0x100000 0x400000 0x700000 0x1000000 0x1700000
sizetest:
	@for s in $(SIZES); do \
	    $(MAKE) --no-print-directory OUT=$(BUILD)/Ldr_$$s.bin SIZE=$$s FILL=ramp \
	        || exit 1; \
	done
	@echo "Images in $(BUILD)/Ldr_<size>.bin - copy ONE to SD:/Garmin/Updater/0972/Ldr.bin"

clean:
	rm -rf $(BUILD) $(OUT)

-include $(OBJS:.o=.d)
```

## Reimplementing the drivers

There is no operating system or software development kit (SDK) to link against here. The stock firmware contains all the hardware setup, meaning that every component that the player interacts with requires its own driver to be reimplemented based on what the stock code does. The two components that matter most for Bad Apple are the display and the sound.

-   **Display:** the PL110 LCD controller at `0x10120000`, the active scanout framebuffer register (`LCDUPBASE` at `0x10120010`), and the `480x272` `RGB565` layout. `fb.c` and `video.c` write `RGB565` pixels into `SDRAM`; the LCD controller scans it out continuously with `DMA`.
-   **Sound:** the `MSP0 I2S` block at `0x101F9000`, the codec on `I2C0` at address `0x46`, the `I2C0` controller at `0x101F8000`, and the speaker amplifier on GPIO 58. `audio.c` brings all of that up, programs the `MSP0` sample-rate generator for 44,117 Hz, and streams IMA ADPCM through the TX FIFO with polled PIO.
-   **Clock and touch:** `MTU1 timer 3` at `0x101E3000` for the 3.25 MHz timebase, plus the `PMIC ADC` /touch controller on `I2C0` at `0x48`.

This was achieved using an LLM (DeepSeek) and IDA Pro MCP (HexRaysSA/ida-mcp) on the stock firmware, with reference to the datasheet. The process involved following the stock display, clock, I2C, touch and audio initialisation code in IDA, and drafting the register-level C code. Each driver was then built and tested incrementally on the nüvi.

## Final result

Here is the video showing Bad Apple being played on the device:

## What’s next

Bad Apple was the warm-up. The real test was getting Doom running on the same hardware, that is [part 4](https://noh.am/en/posts/garmin-4/)!

The [Bad Apple source code is available on GitHub](https://github.com/NohamR/garmin-nuvi1340-re/tree/main/badapple).
