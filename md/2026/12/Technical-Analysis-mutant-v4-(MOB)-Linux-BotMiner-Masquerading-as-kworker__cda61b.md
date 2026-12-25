---
title: "Technical Analysis: mutant-v4 (MOB) Linux Bot/Miner Masquerading as kworker"
source: https://mrn1gativ3.github.io/posts/mutant_v4/
source_host: mrn1gativ3.github.io
clip_date: 2026-12-25T10:31:30+08:00
trace_id: 407cbac9-3f0c-4755-8f38-32de16995292
content_hash: df3e9d79b28b15993e66e2dce76ca85d249a40c337721bd1ed8a3a334b9add19
status: synced
tags:
  - Linux安全
  - 恶意样本
series: null
feed_source: MrN1gativ3·Linux恶意软件/堆利用
ai_summary: TL;DR：伪装成 kworker 的 Rust ELF 通过 DNS TXT 接收挖矿任务，并启动 Stratum 与 RandomX 会话。
ai_summary_style: key-points
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 44175244-d011-81b6-8778-f7087feb9303
ioc:
  cves: []
  cwes: []
  hashes:
    - 045c8e9915a79da730d12e5b8e47aac5
    - 9824ec94a85404284edc16aacb3166a3dc840950
    - b6bc761209dd20e2f2e1f1d1e0138d15c50986fc6bfa122eeef5663d8b3e6c9a
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> TL;DR：伪装成 kworker 的 Rust ELF 通过 DNS TXT 接收挖矿任务，并启动 Stratum 与 RandomX 会话。
> 
> - **伪装与持久化：** 进程名伪装为 `kworker/0:1`，原可执行文件被删除后仍在内存运行；安装路径 `/usr/local/bin/kworker` 带 immutable 标志，`/etc/cron.d/kworker` 每 15 分钟以 root 运行，另有锁文件 `/var/tmp/.kworker2.lock`。
> - **网络任务链：** 样本向 `149.245.193.90:53` 发送 `t1.ghost-relay.net` 的 TXT 查询，标签含递增计数和编码数据；收到回答约 1ms 后记录包含钱包字段及 `pool.hashvault.pro:443` 的任务。
> - **挖矿证据：** 后续日志出现 `StratumClient`、`hasher_ok kernel=randomx`、`boot:login_ok`、`boot:login_job_ok`，并观察到解析矿池后与 `139.180.185.71:443` 的 TLS 流量；未证实提交或接受份额。
> - **静态能力线索：** 含 `memfd_create`/`memfd re-exec`、`chattr`、`ld.so.preload`、SSH `authorized_keys`、XMR 钱包及 `xmrig`/`kinsing` 清理字符串，另有 `111.90.143.21:80` 内嵌地址但本次未观察到连接。
> - **运行差异：** root 运行创建了系统/用户级 kworker service 线索及 `systemd-networkd-wait-online-helper.service` 的 wants 符号链接；非 root 因锁文件打开失败但进程仍存活。

```text
Filename:       b6bc761209dd20e2f2e1f1d1e0138d15c50986fc6bfa122eeef5663d8b3e6c9a.elf
SHA-256:        b6bc761209dd20e2f2e1f1d1e0138d15c50986fc6bfa122eeef5663d8b3e6c9a
SHA-1:          9824ec94a85404284edc16aacb3166a3dc840950
MD5:            045c8e9915a79da730d12e5b8e47aac5
Size:           2,717,265 bytes
Source:         MalwareBazaar (no tags listed apart from ELF)
Analysis date:  2026-12-20
```

## Summary

Mutant-v4 (MOB) is a stripped, statically linked Rust x86-64 ELF. The clearest finding came from the network trace: a DNS TXT reply was followed by a logged mining task, RandomX initialization, and TLS traffic to the named pool. The sample reported a successful Stratum login and job receipt. Accepted shares remain unconfirmed.

![Static triage](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/be6bd05435c8d475.png)

## What stood out in this sample

The ELF contains the IP address `111.90.143.21`. The tentative configuration trailer parse pointed to `149.245.193.90`, the destination of the DNS TXT queries in my capture.

The ELF contains a Monero wallet and pool names. I saw no pool connection in the initial capture. The later network trace recorded TLS traffic to an address returned for `pool.hashvault.pro`.

## Malware behavior

![Mutant-v4 unlinks its executable, forks a child that runs as kworker, and branches into persistence, host profiling, and mining task activity after a DNS TXT reply.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/146e7c6ecf1de44f.png)

1.  **Masquerade/launch**: process name spoofed as `kworker/0:1`; execution observed in user-session/root context.
2.  **Persistence (observed on host)**: install to `/usr/local/bin/kworker`, cron entry in `/etc/cron.d/kworker`, lockfile in `/var/tmp/.kworker2.lock`, immutable binary flag.
3.  **DNS TXT traffic (observed)**: DNS TXT queries to `t1.ghost-relay.net` (`task` + chunked encoded labels).
4.  **Additional capabilities (static indicators)**: updater/OTA strings, memfd in-memory execution, Stratum mining + embedded XMR wallet, SSH key insertion and miner-killer strings.

The short untraced rerun didn’t recreate the cron entry or the binary. Both paths were opened for creation in the traced run.

## Static analysis

### Binary properties

| Property | Value |
| --- | --- |
| File type | ELF 64-bit LSB PIE executable, x86-64, SYSV |
| Linking | static-pie linked |
| Symbols | Stripped. `.symtab` is absent, and `.dynsym` contains only the unnamed null entry. |
| Entry point | `0x2baf5` |
| Program headers | 9   |
| Section headers | 25  |
| Interpreter / shared-library dependencies | No `PT_INTERP` or `DT_NEEDED` entries |
| Dynamic section | Present, with relocation entries and the PIE flag |
| `GNU_STACK` | RW  |
| Overall entropy | ~6.65 |
| `.rodata` entropy | ~7.63 (high; consistent with embedded/encoded data) |

**Interpretation**

-   **Static PIE**. The dynamic section contains relocation metadata and marks the executable as PIE. The lack of `PT_INTERP` and `DT_NEEDED` entries supports static linking.
-   **High `.rodata` entropy (7.63)**: High entropy in read-only data commonly indicates embedded compressed/encoded blobs, configuration material, certificates, or packed strings. In this sample, that aligns with the presence of protocol/config markers and a large amount of embedded operational strings.

### Embedded strings and capability indicators

The static triage recovered Rust source paths including `src/bin/agent_install.rs`, `src/payload_engine/fileless.rs`, `src/ota_deployer.rs`, `src/ota_receiver.rs`, `src/hpc_worker.rs`, and `src/target_queue.rs`. It also found RandomX references alongside pool and wallet strings. The later trace captured the sample logging RandomX initialization.

#### Identity and masquerade

The binary contains `mutant-v4 1.0.0`, the Rust source path `src/bin/mutant_v4.rs`, and the names `kworker` and `[kworker/0:1]`. The running process used the kernel-worker name, but `/proc/<pid>/exe` pointed to the sample’s user-space ELF.

#### Persistence and updates

The binary references `/etc/cron.d/kworker`, a 15-minute cron schedule, and both system and user paths for `kworker.service`. In the traced run, the sample opened the cron file and created an enablement symlink for a different unit, `systemd-networkd-wait-online-helper.service`.

Embedded updater fragments reference `PS_PAYLOAD_URL` and include checks for a replacement ELF. The runtime evidence in this post does not show an update completing.

#### Execution and stealth indicators

-   `memfd_create`, `memfd re-exec`, `memfd:image` (fileless/in-memory execution indicators)
-   `chattr` / immutable-file handling indicators
-   `ld.so.preload` string present
-   miner-killer/cleanup strings (`xmrig`, `kinsing`, `kdevtmpfsi`, etc.)

`memfd_create` is commonly used to execute payloads from memory without writing a traditional file to disk. The `memfd re-exec` strings suggest the sample may re-launch itself or a component from an in-memory file descriptor. `chattr` /immutable handling aligns with persistence hardening (preventing easy deletion of the dropped binary). The `ld.so.preload` and miner-killer strings indicate host tampering and competitor removal capabilities, which are common in monetization-focused Linux malware.

#### C2 / protocol / telemetry indicators

-   Protocol markers: `MUT4CFG1`, `MOBOK1`, `MOBHELLO1`, `MOBTEL1`, `MOBSCAN1`, `MOBCMD1`
-   Telemetry/OTA markers: `mob/telemetry/v1`, `mob/ota/v1`
-   Ghost relay markers: `ghost connect timeout`, `MOB_GHOST*`, `t1.ghost-relay.net`, `cdn.ghost-relay.net`, `task.t1.ghost-relay.net`
-   Direct endpoint string: `111.90.143.21:80`

The protocol markers suggest command, telemetry, and update functions. The direct IP string is a possible alternate endpoint.

#### Configuration trailer

`MUT4CFG1` occurs five times in the ELF. The last occurrence is at `0x297578`, exactly where the section header table ends and 217 bytes before the end of the file. A tentative parse of that trailer yielded `149.245.193.90` and `t1.ghost-relay.net`. Both values also appear in the runtime capture below. The IP was the destination of the DNS traffic, and the domain appeared in the TXT queries. The separate `111.90.143.21:80` string did not appear as a connection in that capture.

#### Mining indicators

-   `stratum+ssl://pool.hashvault.pro:443`
-   `stratum+ssl://pool.hashvault.sh:443`
-   RandomX/worker-related strings
-   Embedded XMR wallet:
    -   `49UVLgnvY9UN7pBKdH13YfWaXp7MSesUk6Ryk4Vqj8WTgzdbbKt45C8eH6oXofPRA8iKK7d82DuXDHNPyHg8Zi7EHD7E52B`

The presence of Stratum endpoints, RandomX references, and a hardcoded Monero wallet indicates a cryptomining monetization component. Even when mining traffic is not observed in a short window, these strings are strong evidence of miner capability or an embedded mining module.

#### Host tampering indicators

-   SSH `authorized_keys` -related strings (key insertion capability indicator)

Authorized-keys modification is an account-persistence mechanism that outlives process cleanup if not remediated. Its presence expands the threat model from resource abuse (mining/bot) to potential remote access persistence.

## Dynamic analysis

### Observed live infection state

A running process was observed masquerading as a kernel worker.

#### Process evidence

| Field | Observation |
| --- | --- |
| PID | `5890` (root), state `Ssl`, 3 threads |
| Parent process | `1873` (`/usr/lib/systemd/systemd --user`, user session context) |
| Command line | `kworker/0:1 dd20e2f2e1f1d1e0138d15c50986fc6bfa122eeef5663d8b3e6c9a.elf` |
| Executable | `/home/ted/Desktop/mutent_malware/b6bc7612....elf (deleted)` |
| Working directory | `/home/ted/Desktop/mutent_malware` |
| Environment | `SUDO_USER=ted` and `SUDO_COMMAND=...` indicated a sudo launch from a user session |

**Interpretation**

-   The process name (`kworker/0:1`) is a masquerade, not a real kernel thread. Real kernel threads have different process characteristics and are not userland ELF executables mapped from a desktop path.
-   The `(deleted)` executable path is important: Linux can keep a running binary mapped in memory after its directory entry is removed. This is a common anti-forensics/cleanup behavior that can confuse responders who only look for the original file on disk.
-   The PPID and sudo-related environment variables show the execution chain originated from a user session and escalated to root, which is relevant for reconstructing initial execution.

#### File descriptors and runtime artifacts

| Evidence | Open descriptors |
| --- | --- |
| Network | UDP `*:49323` on FD 0, plus two connected Unix stream sockets on FDs 6 and 7 |
| Lockfile | `/var/tmp/.kworker2.lock` opened for writing on FD 3 |
| Perf and BPF | `perf_event` on FDs 1, 2, and 8, BPF programs on FDs 4 and 10, and a BPF map on FD 9 |

The UDP socket matches the source port in the DNS capture. The perf and BPF descriptors show those interfaces were open. Their purpose remains unknown.

The process was waiting in `hrtimer_nanosleep` when checked, and its `/proc/<pid>/io` counters increased between checks. That fits the periodic activity seen during the capture.

![Selected live process output showing the deleted executable, open descriptors, and sleep state.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aa87a5ec3dcfb0c1.png)

#### Persistence artifacts on disk

| Artifact | Observation |
| --- | --- |
| `/usr/local/bin/kworker` | Root-owned executable. Its SHA-256 matched the sample, and `lsattr` showed the immutable flag. |
| `/etc/cron.d/kworker` | Scheduled the installed binary to run as root every 15 minutes. |
| `/var/tmp/.kworker2.lock` | Present on disk and open for writing by the process. |

The cron file set `SHELL=/bin/sh` and `PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin`. The full cron entry is listed in the IOC table.

The initial capture showed no root user crontab entry and no active `kworker` systemd unit or associated logs. A separate traced run recorded a symlink for a different unit, detailed under **Syscall trace**.

![Selected persistence output showing the cron entry, installed binary hash, and immutable flag.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fc1b1ecd602ec64a.png)

### Network behavior (observed)

While the process was running, I captured repeated DNS TXT queries to the ghost-relay domain.

#### Observed DNS pattern

-   Resolver/server: `149.245.193.90:53`
-   Source socket observed in process context: UDP `192.168.122.202:49323`
-   Example queries:
    -   `t84ef313e.task.t1.ghost-relay.net.` (TXT)
    -   `1089418072-1-6.<encoded>.t1.ghost-relay.net.` (TXT)
    -   `1089418072-2-6.<encoded>.t1.ghost-relay.net.` (TXT)
    -   `1089418072-3-6.<encoded>.t1.ghost-relay.net.` (TXT)
    -   `1089418072-4-6.<encoded>.t1.ghost-relay.net.` (TXT)
    -   `1089418072-5-6.<encoded>.t1.ghost-relay.net.` (TXT)
    -   `1089418072-6-6.<encoded>.t1.ghost-relay.net.` (TXT)

The sequence continued in later captures with incrementing counters (e.g. `1089418092-...`, `1089418107-...`), consistent with periodic polling.

#### Not observed during the initial capture

-   No direct TCP connection to `111.90.143.21:80`
-   No Stratum connection to `pool.hashvault.pro:443` / `pool.hashvault.sh:443`
-   No `/root/.ssh/authorized_keys` modification observed

**Interpretation**

-   The task label and incrementing counters are consistent with polling. The capture leaves open what the encoded labels contained.
-   The absence of Stratum or direct-IP C2 in the same window does **not** disprove those capabilities. It indicates they were not exercised during that observation period (they may be task-gated, time-gated, or environment-dependent).

![DNS TXT capture](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f341d1889cd05559.png)

### Controlled execution (non-root vs root)

Both launch processes exited with code `0`, logged `step:config`, and unlinked the launched copy. Neither short run recreated `/usr/local/bin/kworker` or `/etc/cron.d/kworker` during the observation window.

| Run | Key stderr messages |
| --- | --- |
| Non-root (UID 1000) | `warn:lock_open_fail path=/var/tmp/.kworker2.lock`, then `AGENT_DL_OK uid=1000 ph_root=` |
| Root (UID 0) | `step:lock`, then `AGENT_DL_OK uid=0 ph_root=` |

The non-root process continued after failing to open the root-owned lockfile. I found surviving `kworker/0:1` processes after the short runs. The syscall trace below shows what a separate root run did.

### Syscall trace

The original process unlinked its own executable, forked PID 8083, and exited. The child ran as `kworker/0:1` and was still making syscalls about 90 seconds later.

The child opened `/usr/local/bin/kworker` and `/etc/cron.d/kworker` with create and truncate flags. The installed binary matched the original sample’s SHA-256, and `lsattr` showed the immutable flag. The trace also recorded writes to `/root/agent_dbg.log` and creation of `/dev/shm/.otas`.

The child opened `/etc/systemd/system/systemd-networkd-wait-online-helper.service` with the same flags. The reload failed, but the subsequent enable step created a symlink in `multi-user.target.wants`. The trace leaves service startup unconfirmed.

The child read CPU, memory, process, and thermal information. The trace shows `[hpc]` log attempts, with no network syscalls in the capture to verify mining activity.

### Network syscall trace

A separate trace showed the sample sending DNS TXT queries directly to `149.245.193.90:53`. Within about 1 ms of receiving a TXT answer for the task subdomain, it logged a command with a wallet field and the `pool.hashvault.pro:443` endpoint, then created a thread. This was the first appearance of the pool and wallet prefix in the captured debug writes. Both were already present in the ELF, so the trace leaves open where the command got those values. The new thread identified itself as a Stratum client and reported initializing a RandomX hasher.

About a second later, the sample resolved the pool hostname and received TLS traffic from `139.180.185.71:443`, one of the returned addresses. Its debug log then recorded `boot:login_ok`, `boot:login_job_ok`, and `boot:session_run`. Together, the network trace and debug log support DNS-delivered mining tasking. The filtered five-second window showed no new executable launch. The capture does not establish whether the client submitted a share or the pool accepted one.

![Terminal excerpt showing the TXT reply, the logged mining command, RandomX initialization, and debug messages reporting a Stratum login and job.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8381254224302625.png)

### VirusTotal sandbox comparison

The VirusTotal behavior report showed the same numbered DNS queries to `t1.ghost-relay.net`. It also listed TCP traffic to `111.90.143.21` on ports `80` and `8099`. That address was present in the ELF, but I didn’t see a connection to it in my capture. The sandbox report doesn’t show what those connections carried.

ThreatFox listed `149.245.193.90:53` as coinminer command-and-control infrastructure on December 14, 2026, six days before my capture. A separate entry from December 18 records a numbered query under `t1.ghost-relay.net` that follows the same pattern I observed. The entries corroborate the endpoint and query pattern. Neither entry identifies this ELF by SHA-256. [ThreatFox IOC 2096883](https://threatfox.abuse.ch/ioc/2096883/) · [ThreatFox IOC 2108852](https://threatfox.abuse.ch/ioc/2108852/)

## Indicators of compromise (IOCs)

| Type | Indicator |
| --- | --- |
| SHA256 | `b6bc761209dd20e2f2e1f1d1e0138d15c50986fc6bfa122eeef5663d8b3e6c9a` |
| SHA1 | `9824ec94a85404284edc16aacb3166a3dc840950` |
| MD5 | `045c8e9915a79da730d12e5b8e47aac5` |
| File path | `/usr/local/bin/kworker` |
| File path | `/etc/cron.d/kworker` |
| File path | `/var/tmp/.kworker2.lock` |
| File path | `/var/tmp/kworker` |
| File path | `/root/agent_dbg.log` |
| File path | `/dev/shm/.otas` |
| File path | `/etc/systemd/system/systemd-networkd-wait-online-helper.service` |
| File path | `/etc/systemd/system/multi-user.target.wants/systemd-networkd-wait-online-helper.service` |
| File path | `/etc/systemd/system/kworker.service` |
| File path | `~/.config/systemd/user/kworker.service` |
| Network | `t1.ghost-relay.net` (observed DNS TXT) |
| Network | `t84ef313e.task.t1.ghost-relay.net` (observed) |
| Network | `149.245.193.90` (DNS server observed) |
| Network | `111.90.143.21:80` |
| Network | `cdn.ghost-relay.net` |
| Network | `stratum+ssl://pool.hashvault.pro:443` |
| Network | `139.180.185.71:443` (TLS traffic after pool.hashvault.pro lookup) |
| Network | `stratum+ssl://pool.hashvault.sh:443` |
| Behavior | Process masquerade: `kworker/0:1` |
| Behavior | Deleted executable still running from memory |
| Behavior | Cron persistence: `*/15 * * * * root /usr/local/bin/kworker >/dev/null 2>&1` |
| Behavior | Immutable installed binary (chattr +i) |
| Behavior | DNS TXT chunked label pattern: `<counter>-<n>-6.<encoded>.t1.ghost-relay.net` |
| Static lead | `/var/tmp/.x/install.log` |
| Static lead | `/var/tmp/.x/installed` |
| Static lead | `MUT4CFG1` |
| Static lead | `MOBOK1` |
| Static lead | `phantom-state/1.4` |
| Runtime log | `thr:enter engine=StratumClient` |
| Runtime log | `thr:stratum_start rpc=149.245.193.90:3333` |
| Runtime log | `hpc:hasher_ok kernel=randomx` |
| Runtime log | `hpc:boot:login_ok` |
| Runtime log | `hpc:boot:login_job_ok` |
| Runtime log | `hpc:boot:session_run` |
| Runtime log | `MESH_PING` |
| Wallet | `49UVLgnvY9UN7pBKdH13YfWaXp7MSesUk6Ryk4Vqj8WTgzdbbKt45C8eH6oXofPRA8iKK7d82DuXDHNPyHg8Zi7EHD7E52B` |

Static leads come from the ELF. Runtime log markers were recorded in `/root/agent_dbg.log` after the TXT reply. The log referenced `149.245.193.90:3333`, but the trace did not establish a connection to that port. Several runtime markers also appear as fragments in the ELF. The trace confirmed creation of `/dev/shm/.otas`, which also appears in the binary.

## MITRE ATT&CK mapping

| Technique | Evidence in this sample |
| --- | --- |
| [T1036.005 Match Legitimate Resource Name or Location](https://attack.mitre.org/techniques/T1036/005/) | A user-space process ran as `kworker/0:1`, mimicking a Linux kernel worker. |
| [T1053.003 Cron](https://attack.mitre.org/techniques/T1053/003/) | `/etc/cron.d/kworker` scheduled the installed binary to run as root every 15 minutes. |
| [T1071.004 DNS](https://attack.mitre.org/techniques/T1071/004/) | The sample sent TXT queries to `149.245.193.90:53` and logged a mining task after a reply. |
| [T1496.001 Compute Hijacking](https://attack.mitre.org/techniques/T1496/001/) | The sample initialized RandomX and reported a Stratum login and job receipt. Accepted shares remain unverified. |
