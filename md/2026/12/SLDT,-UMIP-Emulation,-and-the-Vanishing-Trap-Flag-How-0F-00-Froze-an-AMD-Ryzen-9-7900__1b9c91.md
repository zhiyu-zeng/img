---
title: "SLDT, UMIP Emulation, and the Vanishing Trap Flag: How 0F 00 Froze an AMD Ryzen 9 7900"
source: https://netacoding.com/posts/sldt-umip-tf-loss/
source_host: netacoding.com
clip_date: 2026-12-11T16:18:57+08:00
trace_id: bb80f2b0-daea-4206-aa35-b0dc930ed52d
content_hash: 22ed15a6e340602f4a4052f679aa1a7b88a65664c68bdc4d86970179a5465f4d
status: synced
tags:
  - 内核
  - 漏洞分析
series: null
feed_source: Netacoding·协议/逆向
ai_summary: 一条 sandsifter 指令模糊测试在 AMD Zen 4 上运行：因 SLDT 触发 Linux UMIP 模拟路径疑似丢失单步标志 TF，导致候选字节被当作 root 继续执行，最终主机在内核反复处理 fault 的循环中冻结。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-81dc-ba65-fb40a12c469c
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一条 sandsifter 指令模糊测试在 AMD Zen 4 上运行：因 SLDT 触发 Linux UMIP 模拟路径疑似丢失单步标志 TF，导致候选字节被当作 root 继续执行，最终主机在内核反复处理 fault 的循环中冻结。
> 
> - **触发命令：** 以 root、12 线程运行 `-X 0f01fb -X 0f01c9` 排除 MWAIT/MWAITX，但 `0F 00`（SLDT/VERR/VERW/LAR/LSL）整个指令族未被屏蔽。
> - **内核证据：** journal 记录 60 条 UMIP 日志，全部为 SLDT；前四个两分钟窗口的抑制计数递增到 3820 万，约 32 万次/两分钟，符合 fault→模拟→返回→再 fault 的紧密循环；PID 73141 无法被 SIGKILL 终止，靠重启清除。
> - **数据异常：** `data/sync` 共 22,535,014 行；1,218,733 条 SIGTRAP 行以 4 字节 SLDT 开头却记录长度 8–15；11,780,814 行（52%）落在长度 16 的哨兵值上，且都包含 `0F 05`（SYSCALL）。
> - **四条代码缺陷：** 黑名单比较按 NUL 结尾，遇到 0x00 字节即终止；长度用 `rip - ops` 而非故障地址计算；TUNNEL 模式写 `bytes[15]` 越界；拒绝路径递归无上界。
> - **替代方案：** v2 改为“supervisor—relay—单次 probe”进程隔离，probe 跳转前装 seccomp BPF，只允许 packet page 内的 `write/exit/exit_group/rt_sigreturn`，越界 syscall 直接 `SECCOMP_RET_KILL_PROCESS`。

## The Run

```
sudo ./injector -P1 -t -l 1 -j 12 -X 0f01fb -X 0f01c9 -t -R -0 -s 2650747104
```

AMD Ryzen 9 7900 (family 25h, model 61h, stepping 2 — Zen 4, Raphael). Twelve threads. Root. The `-0` flag tells sandsifter to run candidates as root rather than dropping privileges. The `-X` flags were intended to exclude MWAIT (`0F 01 C9`) and MWAITX (`0F 01 FB`) from the candidate set.

The run started at approximately 17:02. By 17:50 the kernel had produced its last UMIP log entry. At 18:00:29 journald stopped. The reboot completed at 18:03:05.

* * *

## What the Kernel Logged

```
[kernel] umip: injector[73141] ip:... cs:... sp:... error:0
         in arch_x86_64 ... SLDT instruction cannot be used by applications.
```

Sixty of these entries, spread across the window 17:02:01–17:50:57. All name the same instruction: **SLDT**. The first four two-minute windows show suppression counts of 26.7M, 32.1M, 36.4M and 38.2M per window — the kernel rate-limits the message after the first few fires per process. By the fourth window the counter was advancing at roughly **320,000 events per two minutes**, consistent with a tight fault-emulate-resume loop.

UMIP (User Mode Instruction Prevention) is a hardware feature that raises `#GP(0)` when userspace executes SGDT, SIDT, SLDT, SMSW, or STR. Linux enables UMIP on systems that support it and adds a software emulation path: when `do_general_protection` catches a `#GP` from one of these instructions, `fixup_umip_exception` reads the instruction, writes safe zeroed output to the destination, and returns to userspace via `iret`. From the application’s perspective, the instruction “succeeds” silently.

That emulation path is relevant to what happened next.

* * *

## The Output File

`data/sync` — 1,781,295,825 bytes, 22,535,027 lines (22,535,014 data rows after the 13-row header).

Forensic analysis of these rows produced two signals.

### Signal 1 — Length anomaly on SLDT

The candidate `0F 00 04 06` is `SLDT [rsi+rax]`. It is four bytes. When a candidate executes and the probe catches a SIGTRAP, sandsifter measures the instruction length as:

```c
// fault_handler, injector.c ~871
insn_len = regs->rip - (unsigned long)ops;
```

For a correctly trapped SLDT the probe faults at `rip = ops + 4`, yielding `insn_len = 4`. The output file contains **1,218,733 SIGTRAP rows** where the first four bytes are `0F 00 04 06` and the recorded length is **8–15**, not 4.

A length of 8–15 for a 4-byte instruction means `rip` was 4–11 bytes past the end of SLDT when the trap fired. Instructions after SLDT executed before the debug exception arrived.

### Signal 2 — The L=16 sentinel

Sandsifter’s `fault_handler` sets length to the sentinel value 16 when `rip` is at or past the candidate end boundary:

```c
// injector.c 877-878
if (ip_offset > MAX_INSN_LENGTH)
    length = MAX_INSN_LENGTH;  // = 16, used as sentinel
```

**11,780,814 rows** (52% of the output) carry `insn_len = 16`. All of them contain `0F 05` — the SYSCALL encoding — somewhere in the candidate bytes.

Of those L=16 rows, **91% differ only in the 16th byte**. This is a separate sandsifter bug (TUNNEL mode writes `bytes[15]` using an index that can reach 15, one past the 15-byte `MAX_INSN_LENGTH` limit), so the high byte-15 variation is a measurement artifact. But the core fact — that `rip` overran the candidate window in 11.7M cases — is not an artifact.

* * *

## The Hypothesis Chain

Putting the two signals together:

**H1 — TF disappears inside UMIP emulation.** SLDT fires `#GP`. The kernel’s `fixup_umip_exception` handles it. Somewhere in `iret` or the signal path, TF (EFLAGS bit 8, the single-step flag) is cleared. The probe’s signal handler never fires. Execution continues into the bytes that follow SLDT in the candidate buffer.

**H2 — The continuation reaches SYSCALL.** When the candidate buffer contains `0F 05` after the SLDT bytes, that SYSCALL now runs without a trap. The probe process is running as root. `rip` eventually hits the guard page or falls off the buffer end, producing a fault at `rip >= cand_bnd` and triggering the L=16 sentinel.

**H3 — The loop.** The 320k-events-per-2-min suppression rate is consistent with a process stuck in a tight fault → emulate → resume → fault loop. `rip` keeps landing on SLDT equivalents and the kernel keeps emulating. PID 73141 did not respond to `SIGKILL` and had to be taken down by the reboot. No `hung_task` warning appeared in the journal, so the process was not in D-state — the most likely explanation is an undeliverable signal (a `kill()` racing a signal mask or the process being in an uninterruptible region the kernel considers responsive but isn’t handling signals).

H1 is the linchpin. H2 and H3 follow if H1 is true.

* * *

## Why H1 Is Plausible

Linux UMIP emulation works by catching `#GP`, copying register state off the kernel stack, running the emulation, writing the result, and returning via `iret`. The `iret` restores `cs:rip:rflags:ss:rsp` from the exception frame. The `rflags` in that frame should have TF set — it was set before the SLDT.

Three kernel paths can clear TF invisibly:

1.  **`iret` to ring 3 with TF set triggers #DB immediately.** The x86 architecture guarantees this. So the kernel *cannot* clear TF to suppress the trap; the trap fires one instruction after `iret` returns.
    
2.  **MOV SS / POP SS.** Intel SDM §7.3.1.1 and AMD APM §8.1.4: a MOV SS or POP SS instruction at CPL<3 suppresses the debug exception for the immediately following instruction. A MOV SS inside the emulation path could suppress the first trap after return. Sandsifter’s probe sets up the frame with a stack pivot, and the emulation path touches segment registers.
    
3.  **RF (Resume Flag, EFLAGS bit 16).** `iret` sets RF = 0 on return to ring 3. The first instruction after `iret` sees RF=0 and TF=1, so the #DB fires normally. This is not a clearance path.
    

The most likely candidate is a **MOV SS in the kernel’s emulation return path** combined with a window where TF has been set in the copied EFLAGS but RF suppresses the first post-return trap. This is unconfirmed: reproducing it requires running SLDT candidates in a controlled VM with a hardware watchpoint on EFLAGS.TF.

* * *

## The Sandsifter Bugs That Made It Worse

The `-X` flags were meant to blacklist dangerous candidates. They did not work as expected.

**Bug 1 — `has_opcode` treats blacklist entries as NUL-terminated C strings.**

```c
// injector.c 670-687
while (op[j]) {
    if (op[j] != bytes[j]) { match = 0; break; }
    j++;
}
```

Blacklist entries are stored as byte arrays. The comparison loop terminates at the first zero byte — which is a valid opcode byte. `-X 0f00` would block every candidate starting with `0F` because the comparison stops at the second byte (which is `0x00` for `0F 00`, but also terminates when it encounters the value `0x00` stored as “end of string”). The specific entries used here (`-X 0f01fb`, `-X 0f01c9`) contained no zero bytes and probably matched correctly — but they only blocked those two MWAIT forms. The entire `0F 00` family (SLDT, VERR, VERW, LAR, LSL) was open.

**Bug 2 — `fault_handler` computes length from `rip`, not from the fault address.**

```c
insn_len = regs->rip - (unsigned long)ops;
```

The comment in the source says “fault address.” The code uses `rip`. These are the same when the instruction faults at its own start (e.g., a #UD). They are different when execution has moved past the faulting instruction — exactly what happens when TF is lost. All 1.2M anomalous SIGTRAP rows were measured with this formula, so the reported lengths (8–15) are `rip - ops`, not actual instruction lengths.

**Bug 3 — TUNNEL mode out-of-bounds write.**

```c
// injector.c 1001-1006, simplified
bytes[tunnel_index] = next_value;  // tunnel_index can reach 15
```

`bytes` holds 15 bytes (indices 0–14). When `tunnel_index` reaches 15, the write is one element past the array. The 91% last-byte variation in L=16 rows is a direct consequence: the byte being varied is `bytes[15]`, which is not part of the candidate but is adjacent to it in memory.

**Bug 4 — Reject recursion.**

```c
// injector.c 1045, 1066, 1086
return move_next_instruction();
```

The rejection path recurses. On a dense blacklist or a long run with many skipped candidates the stack depth is unbounded.

* * *

## What the Run Established

| Observation | Status |
| --- | --- |
| Kernel logged 60 UMIP suppressions, all SLDT | Confirmed from journal |
| 1.2M SIGTRAP rows with SLDT prefix at L=8–15 | Confirmed from data/sync |
| 11.7M rows at L=16 sentinel, all with 0F 05 | Confirmed from data/sync |
| TF cleared inside UMIP emulation path | **Hypothesis**— consistent with data |
| A SYSCALL executed as root | **Hypothesis**— not disproved |
| PID 73141 stuck in fault/emulate/resume loop | **Hypothesis**— consistent with suppression rate |
| `bytes[15]` OOB write in TUNNEL mode | Confirmed from source |
| 0F 00 family was not in the effective blacklist | Confirmed from source |

The machine integrity check (modified file timestamps, cron, sudoers, authorized_keys) was not completed before the reboot. No persistent rootkit-class indicators were found in the checked paths, but the check was incomplete.

* * *

## What We Built Instead

The core problem with sandsifter’s architecture is that fault recovery is in-process. When TF is lost, there is no isolation boundary: the candidate continues executing in the probe’s address space, with its signal handlers and syscall permission level intact.

The replacement tool (v2) uses **per-probe process isolation**:

```
Supervisor (single-threaded, epoll)
 └─ Relay (fork server, one per job slot)
      └─ Probe (single-use: fork → one candidate → one record → _exit)
```

The probe installs a seccomp filter before jumping to the candidate. The filter uses a classic BPF program that checks the instruction pointer against the packet page range: any syscall issued from outside that range kills the process immediately with SIGKILL (not a signal to userspace — `SECCOMP_RET_KILL_PROCESS`). The probe issues no syscall between filter installation and the candidate jump. The only syscalls the filter allows from the image are `write`, `exit`, `exit_group`, and `rt_sigreturn`.

This means a TF-loss event of exactly the type described above has a bounded outcome: the candidate continues into the buffer, possibly reaches `0F 05`, the kernel checks the BPF program, the instruction pointer is in the packet page, and the probe process dies. The supervisor sees a timeout or abnormal relay exit and writes an `INTERNAL` record. The host does not freeze.

The `0F 00` and `0F 01` families are still in the candidate set for the upcoming run. That is the point.

* * *

## Open Questions

Three questions are unresolved and require a controlled VM measurement to answer:

1.  **Which instruction in the kernel’s UMIP return path clears TF?** The MOV SS hypothesis is the most specific candidate. A watchpoint on EFLAGS.TF during `fixup_umip_exception` would pin the exact instruction.
    
2.  **Did a SYSCALL execute with root privileges?** The L=16 / `0F 05` correlation is circumstantial. Without a register snapshot from the fault handler at the time of the syscall, the syscall number and outcome are unknown.
    
3.  **Is the TF loss reproducible on Intel?** UMIP emulation is shared code (arch/x86/kernel/umip.c), but the kernel’s signal frame handling differs between vendors in edge cases. A run on a Skylake-class machine with identical candidates would determine whether this is AMD-specific.
    

The upcoming v2 run will capture a seccomp SIGSYS record for every candidate that attempts a syscall from the packet page — including candidates that would have caused the TF-loss path — without the host being at risk.
