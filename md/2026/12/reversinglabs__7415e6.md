---
title: reversinglabs
source: https://www.reversinglabs.com/blog/threat-hunters-notebook-how-stack-strings-work
source_host: www.reversinglabs.com
clip_date: 2026-12-23T12:47:03+08:00
trace_id: c1a280c4-ed06-48fb-b150-55907d26fb32
content_hash: abd1e3cc6964c1e521c8a3559cfc95e21df5ecbe54018676e1fe7334c733f667
status: synced
tags: []
series: null
feed_source: ReversingLabs·恶意软件研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 20
  succeeded: 20
  failed_urls: []
notion_page_id: 43f75244-d011-8131-a469-d2caa1a9d6e6
ioc:
  cves: []
  cwes: []
  hashes:
    - 0211c040edcbe0bfcc4b021e1a6304c359e46540e2a1ca53e6a30f6e3ed2d52a
  domains: []
  tools: []
  techniques: []
---

## A common defense evasion technique known as “stack strings” obfuscates the characters of a string the malware needs to use. Here’s how it works.

![glasses beard man animated face](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a818803f9d8a95bc.jpg)

Robert Simmons

![Threat Hunters Notebook: How ‘Stack Strings’ Work](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c54b4656e05004b6.jpg)

Highlights

-   **Hiding in plain sight**: Malware authors use "stack strings" to build sensitive text, such as API calls or C2 URLs, character-by-character in memory at runtime, bypassing standard on-disk string detection.
-   **Beyond basic obfuscation**: Attackers complicate analysis by scrambling instruction orders and varying data sizes, a technique observed in threats like ValleyRAT.
-   **Actionable detection**: Threat hunters can uncover these hidden strings by pairing opcode-level YARA rules and decompiler views with runtime memory scanning.

## Introduction

One commonly encountered type of defense evasion found in Windows PE malware samples is known as "stack strings". This technique is a way of obfuscating the characters of a string the malware needs to use, which foils string detection. The basic concept is that each character or group of characters that comprise a string are hard coded one-by-one into many separate instructions. These instructions copy each character into different locations on the stack, so that eventually, when all have been written, a null terminated string forms on the stack. As a result, the final, detectable form of the string exists only in memory during execution rather than in the malware file on disk.

In this blog post, we examine more closely how this evasion technique works, how stack strings can be used in complicated scenarios, and an overview of an in-the-wild example.

## A closer look

The most basic stack string is built from individual bytes moved by hard coded instructions onto the stack in order. The result is a string that can be used as input to subsequent function calls.

![Series of instructions generating a string on the stack](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1e56804c5b755e73.png)

*Figure 1: Series of instructions generating a string on the stack.*

The result may not be immediately obvious when viewing the opcode bytes nor the disassembly, but looking at the original assembly source code used makes it obvious what is being done. The following figure is a screenshot of the original instructions before assembly using [FASM](https://flatassembler.net/).

![Original instructions before assembly using FASM.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3c1cf655ec7bedd3.png)

*Figure 2: Original instructions before assembly using FASM.*

Using a debugger like [x64dbg](https://x64dbg.com/), one can see how these instructions operate in action. Each byte is moved onto the stack in a sequence of locations forming the string **VirtualAlloc**.

![String being written to the stack character by character](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ff84c57172d3764.jpg)

*Figure 3: String being written to the stack character by character.*

## Dissecting the instruction

Zooming in and looking at just the very first instruction, we can see the hexadecimal byte **0x56** representing the ASCII character **V** is moved from an immediate operand to a specific location on the stack.

![Code](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/354e466ddab1107b.png)

In this context the term “immediate” means the source value is hard-coded in the instruction itself rather than a register or a memory location. The address of the destination on the stack is calculated by subtracting **0x74** bytes from the address stored in the base pointer register, **ebp**.

## Dissecting the opcode

The opcode that this instruction assembles down to represents the machine code that the CPU reads and executes. It is composed of a number of different components stored in specific bits and bytes.

![Diagram of the opcode components](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a990858205ca6844.png)

*Figure 4: Diagram of the opcode components.*

The first byte, **0xc6**, is the opcode group. In this case, group 11 is **mov r/m8, imm8**. In plain English, this operation group moves an immediate number that is eight bits in size into a register or memory operand that is also eight bits in size. The second byte, **0x45**, is the **ModR/M** byte and encodes three aspects of the instruction into specific bits. The first is the "mode" that encodes the displacement from the address stored in the register is, itself, an eight bit number or one byte, as opposed to 32 bit displacement which would be stored in four bytes. You will see an example of 32 bit displacement below.

“Displacement” in this sense means the offset or distance in bytes from the address stored in the register. And in the case of stack strings, this is the offset down or up the stack where the data is written to. The next bits are the "reg" part of the **ModR/M** byte and in group 11 opcodes, which stores an extension to the opcode. This opcode group also only has one valid extension, **000**, meaning **mov**, with other values in these bits being invalid. The last three bits of the **ModR/M** byte, "rm," represent the register containing the base address part of the operand, in this case the base pointer, **ebp**. The next byte, **0x8c**, is the signed displacement. This is an eight bit number that represents the offset or distance from the base address stored in the register encoded in the "rm" part of the **ModR/M** byte. Finally, the hexadecimal form of the ASCII letter capital **V** is located in an eight bit immediate source operand as **0x56**.

![Highlighting the differences from the previous opcode](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0e12927423b2f369.png)

*Figure 5: Highlighting the differences from the previous opcode.*

In the figure above we see nearly the same opcode, except that the first bit from the left the **ModR/M** byte is set and the second is not, meaning that the displacement is stored in a 32 bit number. And you can see the specific displacement value stored in four bytes rather than the single byte we saw earlier. In assembly this opcode is the following:

![mov byte](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/76a68c9c80ec00ce.png)

## Observing Variations

When writing detections, it is often beneficial to see what the opcode bytes look like when parts of the assembly instruction are changed. This can be achieved easily by using, for example, the [Python API in a disassembler like Binary Ninja](https://api.binary.ninja/binaryninja.architecture-module.html#binaryninja.architecture.Architecture.assemble) and emitting many different possible variations. A small and not exhaustive example of this is shown here:

```objectivec
template = 'mov {} [{}+{}], 0x56'

instructions = list()
opcodes = list()
for size in data_sizes:
    for displacement in displacements:
        for register in registers:
            if register not in ['esp', 'ebp']:
                continue
            instruction = template.format(size, register, displacement)
            instructions.append(instruction)
            opcode = arch.assemble(instruction).hex()
            opcodes.append(opcode)
```

The output can then be intermingled to make it easy to see how the opcodes change based on the different assembly inputs.

![A series of instructions and opcodes showing multiple types of variation](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/70aab8f43954e922.png)

*Figure 6: A series of instructions and opcodes showing multiple types of variation.*

## Additional Complexities

One of the main additional layers of complexity that an adversary will use on top of what we saw above is to obfuscate the stack string by changing the order of the instructions. As long as the letter and the stack location are the same, the order in which the instructions are executed is not relevant. The resulting string on the stack is correct. In Figure 7, we see the exact same instructions as Figure 1 earlier, just in a different order. The display form of the ASCII immediate source operands have been changed to make it more clear what is happening.

![Stack string “VirtualAlloc,” but out of order](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a055350a08781455.png)

*Figure 7: Stack string “VirtualAlloc,” but out of order.*

The following animation shows this obfuscated stack string in action. Watch “Dump 1” in the lower left corner of the video to really see what is happening.

![The obfuscated stack string in action](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1e6ef7ced10675cb.jpg)

*Figure 8: The obfuscated stack string in action.*

In addition to obfuscation of the order, other aspects of the instruction can be changed. Figure 9 is an example where the size of the immediate source operand is a four byte double word and the displacement of the destination is a 32 bit number. The stack string itself in this case is a wide string which is encoded in two bytes rather than one.

![Stack string encoded as a wide string in double words](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/93d521265d5b9c8b.png)

*Figure 9: Stack string encoded as a wide string in double words.*

And the following is how the output of this small program looks when the stack string is printed to standard output. You can see that **VirtualAlloc** is just as expected.

![Resulting stack string printed on the command line](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3a13bf2a7486091d.png)

*Figure 10: Resulting stack string printed on the command line.*

## In The Wild

There are endless examples of stack strings found in malware samples. Here is one found in a ValleyRAT sample (with hash 0211c040edcbe0bfcc4b021e1a6304c359e46540e2a1ca53e6a30f6e3ed2d52a)that uses double words to store wide strings in the immediate source operands with eight bit displacements. Notice the single characters representing the characters "." and "/," which is very suspicious because these are characters commonly found in URLs.

![ValleyRAT stack string showing characters common in URLs](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9ce6edde3779015e.png)

*Figure 11: ValleyRAT stack string showing characters common in URLs.*

Decompilers, like the one in Binary Ninja, provide a cheat code for viewing a stack string when you view a function in the high level intermediate language and beyond. How the string such as the one above looks on the stack becomes obvious when using this type of analysis tool.

![Deobfuscated stack string in ValleyRAT revealing URL components](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/40a3f522a671ecc3.png)

*Figure 12: Deobfuscated stack string in ValleyRAT revealing URL components.*

The location of this stack string can be found using [capa](https://github.com/mandiant/capa) with the section of its report pertaining to this string shown below.

![Mandiant capa report entry showing a stack string location in ValleyRAT](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6ec7857000e2889c.png)

*Figure 13: Mandiant capa report entry showing a stack string location in ValleyRAT.*

Stack strings are specifically categorized in a few frameworks. In MITRE's Malware Behavior Catalog, the code for stack strings is [B0032.017](https://github.com/MBCProject/mbc-markdown/blob/main/anti-static-analysis/executable-code-obfuscation.md) and is a method of executable code obfuscation with the objective of anti-static analysis as a form of evasion. Similarly, in MITRE's ATT&CK framework, the code for stack strings is [T1027](https://attack.mitre.org/techniques/T1027/), and is a technique for obfuscating files or information which is a type of tactic used for defense evasion.

## Recommendations

To detect and analyze stack strings effectively, threat hunters should combine automated static tooling with targeted memory inspection. Start by running samples through capability-detection frameworks like Mandiant's capa or deobfuscation utilities like FLOSS to flag suspicious basic blocks, and lean on decompiler intermediate languages such as Binary Ninja's HLIL to reconstruct fragmented strings automatically. For proactive hunting across repositories, build custom YARA rules that target the specific 0xc6 and 0xc7 immediate-to-memory mov opcode variations seen in these routines. Finally, because the obfuscated characters must eventually resolve into a contiguous plain-text string in memory to be used by API calls, pair static triage with runtime memory scanning during sandbox detonation or debugging to capture the decoded artifacts cleanly.

## Conclusion

Stack strings remain a durable defense evasion staple because they are trivial for adversaries to implement yet effective at blinding basic static string extraction. While reordering instructions, changing operand sizes, or switching between 8-bit and 32-bit displacements adds complexity, the underlying assembly mechanics remain consistent. Understanding how immediate values are moved onto the stack allows analysts to look past apparent obfuscation and recognize the distinct opcode patterns that identify the technique.
