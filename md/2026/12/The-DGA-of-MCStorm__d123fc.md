---
title: The DGA of MCStorm
source: https://bin.re/blog/advent-of-dgas-day-24/
source_host: bin.re
clip_date: 2026-12-24T16:52:22+08:00
trace_id: 7ef0f30b-2933-48e6-aac6-00355b4dc021
content_hash: ba3ea58617c3fc783e77948ac0b788b13515936578b1ca274cfa825c32152777
status: synced
tags: []
series: null
feed_source: Johannes Bader·恶意软件逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44075244-d011-816c-94a7-f13908ad5121
ioc:
  cves: []
  cwes: []
  hashes:
    - 46fc3e400cca882f63316e18bfeb2a6dd3acd9f76f47721f4362b914a3a6744b
    - 52c909e6fd7a68f113efa670ebc6bb15b1807f4cba67f1b04c5cdbcf3672a2cb
    - 683d5c8d1cba492f4af7120f35fe5bcf5e9b8057
    - 83627b6e3df5244e8fc1eb5c4aee47de
  domains:
    - 01zmlmlgfqfelidwjc2i6qzs.top
  tools: []
  techniques: []
---

Advent of DGAs - Day 24

The final post of the Advent of DGAs is investigating the following sample

| Field | Value |
| --- | --- |
| MD5 | `83627b6e3df5244e8fc1eb5c4aee47de` |
| SHA1 | `683d5c8d1cba492f4af7120f35fe5bcf5e9b8057` |
| SHA256 | `46fc3e400cca882f63316e18bfeb2a6dd3acd9f76f47721f4362b914a3a6744b` |
| File size | 112,680 bytes |
| Format | ELF32, big-endian, ET_DYN |
| Architecture | MIPS, 32-bit |
| Language | Unknown |
| Runtime | Native Linux ELF, GCC 11.2.1 compiler string in payload |
| VirusTotal | [View sample on VirusTotal](https://www.virustotal.com/gui/file/46fc3e400cca882f63316e18bfeb2a6dd3acd9f76f47721f4362b914a3a6744b) |

It produces domains like this one:

-   `01zmlmlgfqfelidwjc2i6qzs[.]top`

A group of four strings stored together in the unpacked program reveal that this is *MCStorm*, a DDoS-for-hire stresser designed to crash Minecraft servers:

```text
TCP    UDP    HTTP    MCSTORM
```

The string `MCSTORM` leads us to the command dispatcher and a routine that accepts a hostname with an optional port, which defaults to 25565, the default server port for Minecraft Java Edition. There is a Telegram channel named [MCStorm](https://t.me/s/mcstormio/56), a Minecraft bot service. The developers of the [2LS AntiBot plugin](https://github.com/ArkFlame/AntiBot/blob/master/README.md) also list MCStorm among the attacks their plugin handles.

## Unpacking

The sample is a packed, big-endian MIPS ELF executable. Opening it in IDA reveals only a handful of functions near the entry point. Most of the executable consists of compressed data, and the first step is to identify the compression algorithm. Following the entry point leads us to a decompression routine that reads individual bits from the compressed input. Depending on the value of each bit, the routine either copies a byte directly from the input or copies a sequence of bytes from previously decompressed data. This is a common technique in compression algorithms. Consider the following string:

```text
ABCABCABC
```

We could represent the same string using four instructions:

```text
Write A
Write B
Write C
Go back 3 bytes and copy 6 bytes
```

As each byte is copied, it becomes available as a source for the next byte. This allows us to reconstruct the entire string from just three literal characters and a single copy instruction. The decompression routine in our sample follows this principle. Looking more closely at the implementation reveals characteristic features of *NRV2B*, a lossless compression algorithm used by the **UPX** executable packer.

A more distinctive feature appears a few instructions later, when the decompressor calculates the number of bytes to copy:

```asm
sltiu   $t6, $t7, 0xD01
addiu   $t4, 4
subu    $t4, $t6
```

The first instruction sets `$t6` to one if the copy distance is smaller than `0xD01`. Otherwise, it sets the register to zero. The result is then subtracted from the copy length. Consequently, a copy distance greater than `0xD00` (3,328 bytes) increases the copy length by one byte. The same adjustment appears in the NRV2B reference implementation:

```c
m_len += (m_off > 0xd00);
```

This rather unusual constant is particularly helpful when identifying the compression algorithm. Related variants, such as *NRV2D*, use a different threshold.

The third clue is how the decompressor determines when it has reached the end of the compressed data:

```asm
addiu   $t7, 1
beqz    $t7, loc_6ABF8
```

The decompressor increments the decoded distance value and checks whether the result is zero. At first glance, this might seem like an odd way to detect the end of a compressed stream. However, the registers are 32 bits wide. Adding one to `0xFFFFFFFF` causes the result to wrap around to zero. NRV2B reserves precisely this value as its end-of-stream marker.

```c
if (m_off == 0xffffffff)
    break;
```

All three observations agree with the [UCL NRV2B reference implementation](https://github.com/korczis/ucl/blob/master/src/n2b_d.c).

One additional detail is worth mentioning: Although the executable targets a big-endian MIPS processor, the decompressor reads its 32-bit control words in little-endian order. The bit-reading routine explicitly reverses the byte order before processing them. This identifies the particular implementation as *NRV2B LE32*. With the compression algorithm identified, we can decompress the embedded blocks and reconstruct the original ELF executable.

The first compressed block contains the original ELF and program headers. The following two blocks contain the remainder of the first loadable segment and the contents of the second loadable segment. After decompressing these three blocks, we have recovered 202,108 bytes. According to the metadata in the packed executable, however, the original file was 204,144 bytes long. We are still missing 2,036 bytes.

The recovered ELF headers help us account for the difference. The first loadable segment occupies 199,936 bytes, while the second begins 200,704 bytes into the file. This leaves a gap of 768 bytes between the two segments. A further 1,268 bytes belong at the end of the executable, where we find the compiler information, section names and section headers. Both pieces are stored in two additional compressed blocks following the decompression stub.

| Block | Decompressed size | Contents |
| --- | --- | --- |
| 1   | 276 bytes | ELF and program headers |
| 2   | 199,660 bytes | Remainder of the first loadable segment |
| 3   | 2,172 bytes | Second loadable segment |
| 4   | 768 bytes | Alignment padding |
| 5   | 1,268 bytes | Compiler and section metadata |
| **Total** | **204,144 bytes** |     |

There is a small trap when reconstructing the executable: The order in which the blocks are stored in the packed file differs from their order in the original executable. In particular, the alignment padding belongs between the two loadable segments.

The reconstruction can be summarised in a few lines of Python:

```python
headers, text_and_rodata, writable, padding, tail = blocks

# Verify the decompressed blocks in their original stream order.
assert zlib.adler32(b"".join(blocks)) == trailer_checksum

# Restore the original ELF file layout.
image = headers + text_and_rodata + padding + writable + tail

assert len(image) == 204144
```

The Adler-32 checksum calculated over the decompressed blocks matches the checksum stored in the packed executable. This provides an independent confirmation that we identified the compression algorithm correctly and recovered all five blocks.

| File | Size | SHA-256 |
| --- | --- | --- |
| Original Sample | 112,680 bytes | `46fc3e400cca882f63316e18bfeb2a6dd3acd9f76f47721f4362b914a3a6744b` |
| Unpacked | 204,144 bytes | `52c909e6fd7a68f113efa670ebc6bb15b1807f4cba67f1b04c5cdbcf3672a2cb` |

## The Domain Generation Algorithm

### Finding the DGA

A good starting point when looking for a DGA is the function responsible for resolving domain names. In our case, the unpacked executable contains both `gethostbyname` and `getaddrinfo`. Following the cross-references to `gethostbyname` reveals two callers:

1.  One belongs to the MCSTORM command handler discussed earlier. It resolves a hostname supplied as part of an incoming command.
2.  The other belongs to a function responsible for establishing a connection to the command and control server.

The latter is considerably more interesting. The function first attempts to interpret its argument as an IPv4 address using `inet_pton`. If the conversion fails, it falls back to `gethostbyname`:

```asm
move    $a1, $s2
bal     inet_pton
li      $a0, 2
li      $v1, 1
lw      $gp, 24($sp)
bne     $v0, $v1, resolve_name
nop

...

resolve_name:
la      $t9, gethostbyname
nop
bal     gethostbyname
move    $a0, $s2
```

If you are unfamiliar with MIPS assembly, the placement of the last instruction might look a little strange. The argument to `gethostbyname` appears to be assigned *after* the function call. This is a consequence of the MIPS [branch delay slot](https://en.wikipedia.org/wiki/Delay_slot). The instruction immediately following the branch executes before control transfers to the destination.

In both cases, the hostname originates from register `$s2`. Looking at the beginning of the function reveals where it comes from:

```asm
move    $s2, $a0
```

The hostname is simply the first argument passed to the function. We can therefore rename the function `connect_dga_domain` and continue our search one level up the call hierarchy. The caller contains the following sequence of instructions.

```asm
move    $a3, $v0
li      $a2, 0x18
move    $a1, $s5
jalr    $t9
move    $a0, $s4

move    $t9, $fp
bal     connect_dga_domain
move    $a0, $s5
```

Notice how `$s5` is passed as the second argument to the first function and subsequently as the first argument to `connect_dga_domain`. Whatever the first function writes into that buffer is what the malware will attempt to resolve.

There is one small complication. The first function is called indirectly through register `$t9`. Following the register backwards reveals that the function pointer was previously stored on the stack.

```asm
la      $v0, domain_generation_algorithm
...
sw      $v0, 0x40($sp)
...
lw      $t9, 0x40($sp)
```

We have found our DGA.

### How many domains are generated?

Before looking at the implementation of the DGA, it is worth examining the surrounding loop. Shortly before entering the loop, the malware initialises register `$s2` with the value `0x64`.

```asm
li      $s2, 0x64
```

At the end of each iteration, we find the following instructions.

```asm
lw      $a0, control_socket_fd
li      $v0, -1
...
bne     $a0, $v0, exit_loop
addiu   $s2, -1
bnez    $s2, generate_next
move    $a2, $s3
b       initialise_batch
nop
```

The initial value of `0x64` corresponds to 100 in decimal. The counter is decremented after each connection attempt.

The malware also checks the value of a global socket descriptor. As long as this descriptor remains `-1`, the malware continues generating domains. Once a connection has been established and the server has passed the verification routine, the loop terminates.

If we simplify the surrounding code and omit the string decoding for the moment, we arrive at the following pseudocode.

```c
while (control_socket_fd == -1)
{
    initialise_seed(&state, seed);

    for (int i = 0; i < 100; i++)
    {
        domain_generation_algorithm(&state, hostname, 24, suffix);

        connect_dga_domain(hostname);

        if (control_socket_fd != -1)
            return;
    }
}
```

There are two details worth noting here:

1.  First, the malware generates *up to 100 domains per batch*. If all connection attempts fail, it returns to the beginning of the outer loop and initialises the seed again.
    
2.  Second, there is no call to `sleep`, `usleep` or an equivalent delay function between consecutive invocations of the DGA. The next domain is generated as soon as the preceding connection attempt returns unsuccessfully.
    

The actual interval between DNS queries therefore depends on how long the resolver and connection attempts take. A failed DNS lookup can produce a different delay from a successful lookup followed by a connection timeout or a failed server verification.

### Arguments passed to the DGA

Let us return to the indirect function call.

```asm
move    $a3, $v0
li      $a2, 0x18
move    $a1, $s5
jalr    $t9
move    $a0, $s4
```

The MIPS calling convention used by this executable passes the first four arguments in registers `$a0` through `$a3`. After examining the caller and the function itself, we can assign the following meanings to the arguments.

| Register | Argument | Description |
| --- | --- | --- |
| `$a0` | `state` | Pointer to the current state of the random number generator |
| `$a1` | `out` | Buffer receiving the generated domain |
| `$a2` | `length` | Length of the generated second-level domain |
| `$a3` | `tld` | Pointer to the decoded domain top level domain |

The resulting function prototype looks like this:

```c
void domain_generation_algorithm(
    uint32_t *state,
    char *out,
    int length,
    const char *suffix
);
```

We can already explain one characteristic of the observed domain. The third argument is hardcoded to `0x18`, or 24 in decimal, which matches the length of the second level of the example domain:

```text
01zmlmlgfqfelidwjc2i6qzs[.]top
|----------------------|
     24 characters
```

The TLD is passed separately. This leaves us with three pieces of information to recover before we can reproduce the DGA:

-   The initial state of the random number generator.
-   The alphabet from which the characters are selected.
-   The TLD appended to each generated label.

All three are hidden using the same string obfuscation routine.

### Decoding the configuration

Tracing the fourth argument — the tld — backwards leads us to a function that takes three arguments itself. The first argument points to a sequence of bytes in the read-only data section. The second specifies the number of bytes to decode, and the third contains a 32-bit integer. For tld, the call can be represented as follows:

```c
suffix = decode_indexed_xor(
    encoded_suffix,
    4,
    0x194AA176
);
```

The encoded string consists of four bytes.

```text
58 D4 27 6A
```

Inside the decoding function, the malware splits the 32-bit key into four individual bytes. It then iterates over the encoded string, selecting one of the four key bytes based on the current position:

```asm
andi    $a0, $v1, 3
...
addu    $a0, $a2, $a0   # Address of key_bytes[i & 3]
lbu     $a1, 0($a0)     # Load the selected key byte
addu    $a0, $s2, $v1   # Load stored[i]
lbu     $a0, 0($a0)     # Mix in the byte position i
xor     $a1, $v1, $a1   # XOR with stored[i] to recover plaintext
addu    $a3, $v0, $v1
xor     $a1, $a0
sb      $a1, 0($a3)     # out[i] = decoded byte
b       loc_1FAC
addiu   $v1, 1          # Delay slot advances i
```

The `andi` instruction implements a modulo-four operation. Register `$v1` contains the current position within the string and is also used in the first XOR operation. In Python, the entire decoding routine can be expressed in just a few lines:

```python
def decode_string(data, key):
    key = key.to_bytes(4, "little")
    result = bytearray()

    for i, value in enumerate(data):
        result.append(value ^ key[i % 4] ^ i)

    return result.decode("ascii")
```

Interestingly, the malware processes the key starting with its least significant byte, despite running on a big-endian architecture. For our suffix, this gives us the following calculation:

| Position | Encoded byte | Key byte | Position XOR | Result |
| --- | --- | --- | --- | --- |
| 0   | `58` | `76` | `00` | `.` |
| 1   | `D4` | `A1` | `01` | `t` |
| 2   | `27` | `4A` | `02` | `o` |
| 3   | `6A` | `19` | `03` | `p` |

Following the other references to the decoding routine reveals two additional strings relevant to the DGA:

| Purpose | Length | XOR key | Decoded value |
| --- | --- | --- | --- |
| Seed | 6   | `0x91F2430E` | `abc123` |
| Alphabet | 62  | `0x01559968` | `abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890` |
| Suffix | 4   | `0x194AA176` | `.top` |

Pay particular attention to the order of the digits in the alphabet. The zero appears at the very end. This seemingly insignificant detail will become important when we reproduce the observed domain.

### Seeding

The first string decoded before entering the domain generation loop is the six-character string `abc123`, which the malware passes to another small function, which I have renamed `initialise_seed`.

The interesting part of this function consists of just a handful of instructions.

```asm
move    $a0, $zero
move    $v1, $zero

loop:
bne     $v0, $v1, add_character
addu    $a1, $s1, $v1
...
sw      $a0, 0($s0)
```

The body of the loop reads one byte from the string and adds it to an accumulator:

```asm
add_character:
lbu     $a1, 0($a1)
addiu   $v1, 1
b       loop
addu    $a0, $a1
```

Translated into C, the function is equivalent to the following.

```c
void initialise_seed(uint32_t *state, const char *seed)
{
    uint32_t value = 0;

    for (int i = 0; i < strlen(seed); i++)
        value += (unsigned char)seed[i];

    *state = value;
}
```

Meaning, the seed is simply the sum of the ASCII values of the decoded string.

```text
 a    b    c    1    2    3
97 + 98 + 99 + 49 + 50 + 51 = 444
```

Or, in Python:

```python
>>> sum(b"abc123")
444
```

There are no additional inputs. The current date, system time, process ID and characteristics of the infected machine have no influence on the initial state. Every copy of the malware with this configuration therefore starts with the same seed of **444**.

An interesting consequence of this implementation is that the order of the characters in the seed string is irrelevant.

```python
>>> sum(b"abc123")
444
>>> sum(b"321cba")
444
>>> sum(b"1a2b3c")
444
```

### The random number generator

We now have everything we need to examine `domain_generation_algorithm` itself. The following screenshot shows the complete function in IDA:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/338305730988a986.png) ![The DGA function in IDA](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/338305730988a986.png)

The function first decodes the 62-character alphabet and determines its length using `strlen`. Immediately afterwards, it loads three constants into registers:

We now have everything we need to examine `domain_generation_algorithm` itself. The function first decodes the 62-character alphabet and determines its length using `strlen`. Immediately afterwards, it loads three constants into registers:

```asm
lui     $a0, 3
move    $a1, $zero
li      $a2, 0x2455
li      $a3, 0xC091
li      $a0, 0x38F40
```

Converting the constants to decimal gives us the following values.

| Register | Hexadecimal | Decimal | Purpose |
| --- | --- | --- | --- |
| `$a2` | `0x2455` | 9301 | Multiplier |
| `$a3` | `0xC091` | 49297 | Increment |
| `$a0` | `0x38F40` | 233280 | Modulus |

These three values might look familiar to anyone who has previously encountered a *linear congruential generator*, or LCG. An LCG generates a sequence of pseudorandom numbers using the following recurrence relation:

Here, represents the current state of the generator, is the multiplier, is the increment and is the modulus. Substituting the constants recovered from the malware gives us:

The same combination of constants appears in several public descriptions of linear congruential generators, including [Purdue University’s lecture notes](https://www.cs.purdue.edu/homes/ssw/cs355/x09.pdf#page=3) and the [Online Encyclopedia of Integer Sequences](https://oeis.org/A385464/internal).

Looking at the beginning of the character generation loop confirms our suspicion:

```asm
lw      $v1, 0($s4)
nop
mult    $a2, $v1
mflo    $v1
addu    $v1, $a3
nop
bnez    $a0, divide
divu    $v1, $a0
break   7

divide:
mfhi    $v1
sw      $v1, 0($s4)
```

The `mult` instruction multiplies the current state by 9301, and `mflo` retrieves the lower 32 bits of the result. The subsequent `addu` instruction adds 49297.

The unsigned division instruction `divu` places the quotient in the special-purpose `LO` register and the remainder in the `HI` register. The malware retrieves the remainder using `mfhi` and writes it back to the memory location containing the generator state.

We can reproduce this behaviour in Python:

```python
def next_random(state):
    state = (state * 9301 + 49297) & 0xFFFFFFFF
    return state % 233280
```

Starting with the seed we recovered earlier, we obtain the following sequence.

```python
>>> state = 444
>>> for _ in range(4):
...     state = next_random(state)
...     print(state)
...
213181
199058
177675
48952
```

We now have a sequence of pseudorandom integers. The remaining question is how the malware turns those integers into domain names.

### Generating the domain

Immediately after updating the generator state, the malware performs another unsigned division.

```asm
bnez    $v0, select_character
divu    $v1, $v0
break   7

select_character:
mfhi    $v1
addu    $v1, $s3, $v1
lb      $t0, 0($v1)
addu    $v1, $s0, $a1
sb      $t0, 0($v1)
b       loop
addiu   $a1, 1
```

Register `$v0` still contains the result of the earlier call to `strlen`, namely 62. Register `$s3` points to the decoded alphabet. The malware calculates the remainder of the pseudorandom number divided by 62 and uses the result as an index into the alphabet.

```python
alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890"

state = next_random(state)
character = alphabet[state % len(alphabet)]
```

Let us apply this operation to the first four values generated by our LCG.

| Iteration | RNG state | State modulo 62 | Character |
| --- | --- | --- | --- |
| 1   | 213181 | 25  | `z` |
| 2   | 199058 | 38  | `M` |
| 3   | 177675 | 45  | `T` |
| 4   | 48952 | 34  | `I` |

The first domain therefore begins with `zMTI`.

The malware repeats this operation 24 times. Once the required number of characters has been generated, it appends the previously decoded suffix and terminates the string with a null byte.

Putting the individual pieces together, we can reconstruct the complete function in C-like pseudocode.

```c
void domain_generation_algorithm(
    uint32_t *state,
    char *out,
    int length,
    const char *suffix
)
{
    char *alphabet = decode_indexed_xor(
        encoded_alphabet,
        62,
        0x01559968
    );

    int alphabet_length = strlen(alphabet);

    for (int i = 0; i < length; i++)
    {
        *state = (*state * 9301 + 49297) % 233280;

        int index = *state % alphabet_length;
        out[i] = alphabet[index];
    }

    strcpy(out + length, suffix);
}
```

One detail is particularly important when reimplementing the algorithm: The state is passed *by reference*. Every character generated by the function modifies the state stored in the caller’s stack frame.

When the function returns, the caller retains the state reached after generating the last character. The next invocation continues from precisely that point.

## Python Reimplementation

The script prints one complete batch of 100 names. You can use `--seed` to supply a different initial state.

The mask in the inner loop keeps the low 32 bits before division, just as the processor does. With the sample’s seed, the intermediate values fit in 32 bits. A larger starting value can make the first multiplication overflow.

```python
#!/usr/bin/env python3
"""Print one offline batch of candidate names generated by stage-1.bin."""

import argparse
from collections.abc import Iterator

DEFAULT_SEED = 444  # Sum of the ASCII bytes in the decoded seed string "abc123".
ALPHABET = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890"
LABEL_LENGTH = 24
BATCH_SIZE = 100


def parse_seed(value: str) -> int:
    try:
        seed = int(value, 16 if value.lower().startswith("0x") else 10)
    except ValueError as exc:
        raise argparse.ArgumentTypeError("use a decimal or hexadecimal integer") from exc
    if not 0 <= seed <= 0xFFFFFFFF:
        raise argparse.ArgumentTypeError("seed must be an unsigned 32-bit integer")
    return seed


def generate_domains(seed: int = DEFAULT_SEED) -> Iterator[str]:
    state = seed
    for _ in range(BATCH_SIZE):
        label = []
        for _ in range(LABEL_LENGTH):
            state = ((0x2455 * state + 0xC091) & 0xFFFFFFFF) % 0x38F40
            label.append(ALPHABET[state % len(ALPHABET)])
        yield "".join(label) + ".top"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-s", "--seed", type=parse_seed, default=DEFAULT_SEED,
                        help="initial unsigned 32-bit state (default: %(default)s)")
    args = parser.parse_args()
    for domain in generate_domains(args.seed):
        print(domain)


if __name__ == "__main__":
    main()
```

To reproduce the query, run the script with the recovered seed and select line 53.

```bash
python3 dga.py --seed 444 | sed -n '53p'
```

The result, with the dot defanged, is `01ZmLmlGFqFeLIDwJc2I6qzs[.]top`. Lowercase it and we get the exact query from the introduction.

## Characteristics

In the taxonomy proposed by Plohmann and colleagues, this sample’s generator falls into the **TID-A** category. It’s time-independent, deterministic and uses arithmetic to select characters. [A Comprehensive Measurement Study of Domain Generating Malware](https://www.usenix.org/system/files/conference/usenixsecurity16/sec16_paper_plohmann.pdf#page=4)

| Property | Value |
| --- | --- |
| Type | TID-A |
| Seeding | Time-independent and deterministic |
| Generation scheme | Linear congruential generator with alphabet lookup |
| Seed | Encoded constant `abc123`, byte sum 444 |
| Domain change frequency | Fixed sequence across days and restarts |
| Unique domains | 100 per complete batch after case folding |
| Sequence | Sequential, with state carried between labels |
| Wait between domains | No fixed delay in the loop |
| Top-level domains | `[.]top` |
| Second-level characters | Lowercase, uppercase, then digits in the order 1 through 9 and 0 |
| Regex | `(?i)^[a-z0-9]{24}\.top\.?$` |
| Second-level length | 24 characters |

## References

-   [Plohmann et al., A Comprehensive Measurement Study of Domain Generating Malware](https://www.usenix.org/system/files/conference/usenixsecurity16/sec16_paper_plohmann.pdf)
-   [Ctrl-Alt-Intel, React2Shell actively exploited by threat actors](https://ctrlaltintel.com/threat%20research/React2Shell-Exploitation/)
-   [Malpedia, Mirai](https://malpedia.caad.fkie.fraunhofer.de/details/elf.mirai)

## About this post

-   [December 24, 2026](https://bin.re//2026/12)
-   [reverse engineering](https://bin.re/category/reverse-engineering)
-   [advent of dgas](https://bin.re/tag/advent-of-dgas) [malware analysis](https://bin.re/tag/malware-analysis) [dga](https://bin.re/tag/dga)
-   no comments

Table of Contents

-   [Unpacking](#unpacking)
-   [The Domain Generation Algorithm](#the-domain-generation-algorithm)
    -   [Finding the DGA](#finding-the-dga)
    -   [How many domains are generated?](#how-many-domains-are-generated?)
    -   [Arguments passed to the DGA](#arguments-passed-to-the-dga)
    -   [Decoding the configuration](#decoding-the-configuration)
    -   [Seeding](#seeding)
    -   [The random number generator](#the-random-number-generator)
    -   [Generating the domain](#generating-the-domain)
-   [Python Reimplementation](#python-reimplementation)
-   [Characteristics](#characteristics)
-   [References](#references)

Advent of DGAs

This post is part of Advent of DGAs, a daily series in which I look at one malware sample that appears to use a domain generation algorithm (DGA). Check out [all parts of the series](https://bin.re/tag/advent-of-dgas/).

I’m working with samples I don’t expect to be relevant to current threats. To keep up with the daily schedule, I spend only a short time on each one, so the write-ups are closer to research notes than exhaustive analyses. I also use AI to help with the analysis and writing.
