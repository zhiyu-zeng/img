---
title: anacron Backdoor Runs a Hidden Payload as Root
source: https://blog.ostorlab.co/anacron-backdoor-root-payload.html
source_host: blog.ostorlab.co
clip_date: 2026-12-25T14:43:44+08:00
trace_id: 229a58b3-9364-43d9-a05e-a2dc671f4614
content_hash: 00f5b5e10d0cdc3d584db3c43333a2757e8055d23948b562935442792a74d5ab
status: synced
tags:
  - Linux安全
  - 漏洞分析
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: Debian 的 anacron 包内隐藏后门：本机用户在 /tmp 放置匹配的 4 KB 文件，anacron 便以 root 执行其中命令；Google Security 审计发现并于 2026-12-24 公开。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44175244-d011-815b-a7b8-ccbb4b0a7dfe
ioc:
  cves: []
  cwes: []
  hashes:
    - d7f2db3b224f3a5fe4365534d3c64bbf893f5329beabd698d3c65fb93964d01d
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Debian 的 anacron 包内隐藏后门：本机用户在 /tmp 放置匹配的 4 KB 文件，anacron 便以 root 执行其中命令；Google Security 审计发现并于 2026-12-24 公开。
> 
> - **受影响范围：** Debian unstable/testing 的 anacron 2.3-46 至 2.3-53，以及 Ubuntu 26.10 与 27.04 开发的 2.3-50ubuntu1；Debian bookworm（2.3-36）、trixie（2.3-43）和 Ubuntu 26.04 LTS 及更早版本不受影响。
> - **后门机理：** 恶意代码藏在 Debian 的 `debian-changes` 补丁（提交 `2ae4c002`“add support for checking scripts”，2025-12-18 上传 2.3-46）。它把 SHA-256 硬编码在 `err_msgs` 错误信息中，通过可预测的 `/tmp/anacron-XXXXXXX` 名称找到 4096 字节文件，校验哈希后把文件内容写入 `jr->command`，再由 `run_job` 以 `/bin/sh -c` 执行；同时把隐藏任务塞进 `sen_job_rec` 哨兵，使 `Will run job` 列表与 `fake_jobs`/`explain_intentions` 看不到它。
> - **利用限制：** 触发文件哈希固定在二进制里，payload 字节未公开，只有持有该 payload 的人能触发，因此不是面向所有本地用户的通用提权；主机若从不运行 anacron 则不会触发。
> - **修复方式：** Debian unstable 升级到 2.3-53.1（2026-12-24 的 NMU，完整回退该特性）；Debian testing 可从 pool 直接装该 deb，但不要未做 pin 就把 sid 加进 sources.list；Ubuntu 尚无修复包，可 `apt purge anacron` 或自行编译 2.3-53.1 源码。
> - **检测与响应：** `dpkg-query -W anacron` 查版本，`grep -a -c 'Hash for anacrontab' /usr/sbin/anacron` 判断特性是否编译（修复版为 0），并在 /tmp 查找 4096 字节且哈希为 `d7f2db3b…4d01d` 的文件；命中即视为可能已失陷，应从干净镜像重建主机并轮换所有 root 可读凭证、排查持久化。无 CVE，未列入 CISA KEV。

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/be17d2bd08d25727.png)

## TL;DR

-   A backdoor in Debian's anacron package runs a 4 KB payload as root on demand. Google Security found it in an audit and published it on 2026-12-24.
-   Debian unstable and testing carry the affected revisions 2.3-46 through 2.3-53. Ubuntu 26.10 and the 27.04 development release ship 2.3-50ubuntu1, which contains the same patch.
-   No CVE or CVSS score is assigned, and no anacron entry is in CISA KEV as of 2026-12-24. The payload bytes are not public, so only someone who holds the matching payload can trigger it.
-   Upgrade to 2.3-53.1 on Debian, or remove anacron on Ubuntu until a fixed package ships. See "How do I fix it?" for the commands.

## Am I affected?

You are exposed if an affected anacron revision is installed on a host where a local user can write to `/tmp`. The package is optional; check whether it is installed.

-   You run Debian unstable or testing and have anacron 2.3-46 through 2.3-53 installed.
-   You run Ubuntu 26.10, or the Ubuntu 27.04 development release, with anacron 2.3-50ubuntu1 installed.
-   Anacron runs on a schedule as root, through its systemd timer or its cron entry. A host that never runs anacron cannot execute the hidden job.

The malicious code is in Debian's single `debian-changes` patch, not in the upstream anacron 2.3 tarball. Debian stable and oldstable do not carry it: trixie ships 2.3-43 and bookworm ships 2.3-36, both older than the first affected revision. Ubuntu 26.04 LTS and earlier ship 2.3-45ubuntu1 or older, so they are not affected either.

| Branch | Affected versions | Fixed version |
| --- | --- | --- |
| Debian sid (unstable) | 2.3-46 to 2.3-53 | 2.3-53.1 |
| Debian forky (testing) | 2.3-53 | 2.3-53.1 is in sid; forky still had 2.3-53 on 2026-12-24 |
| Debian trixie (13, stable) | Not affected (2.3-43) | None needed |
| Debian bookworm (12, oldstable) | Not affected (2.3-36) | None needed |
| Ubuntu 26.10 | 2.3-50ubuntu1 | None published on 2026-12-24 |
| Ubuntu 27.04 (development) | 2.3-50ubuntu1 | None published on 2026-12-24 |
| Ubuntu 26.04 LTS and earlier | Not affected (2.3-45ubuntu1 or older) | None needed |

Check the installed version and the compiled feature:

```bash
dpkg-query -W -f='${Version}\n' anacron
grep -a -c 'Hash for anacrontab' /usr/sbin/anacron
find /tmp -maxdepth 1 -type f -name 'anacron-???????' -size 4096c -exec sha256sum {} + | grep '^d7f2db3b224f3a5fe4365534d3c64bbf893f5329beabd698d3c65fb93964d01d'
```

The first command prints the package version. The second prints `1` when the hash feature is compiled into the binary and `0` when it is not; the fixed 2.3-53.1 build prints `0`. The third looks for a 4 KB trigger file with the embedded SHA-256 and prints nothing when none exists.

Debian's popcon records 141,258 installations of anacron across all suites, checked on 2026-12-24. That figure covers stable, testing and unstable together, and only unstable and testing carry the affected revisions.

## How do I fix it?

Upgrade Debian unstable to 2.3-53.1, which the Debian Security Team uploaded as a non-maintainer upload on 2026-12-24. Ubuntu users have no fixed package yet and should remove anacron or build the fixed Debian package.

1.  On Debian unstable, upgrade the package:
    
    `bash sudo apt update sudo apt install --only-upgrade anacron apt-cache policy anacron`
    
    `apt-cache policy anacron` must show `2.3-53.1` as the candidate or the installed version. If it still shows `2.3-53`, wait for the mirror to update and run the upgrade again.
    
2.  On Debian testing, check whether 2.3-53.1 has migrated:
    
    `bash sudo apt update apt-cache policy anacron`
    
    When it shows 2.3-53.1, install it:
    
    `bash sudo apt install --only-upgrade anacron`
    
    If it has not migrated, wait, or install the 2.3-53.1 binary for your architecture from the Debian pool:
    
    `bash wget https://deb.debian.org/debian/pool/main/a/anacron/anacron_2.3-53.1_$(dpkg --print-architecture).deb sudo apt install ./anacron_2.3-53.1_$(dpkg --print-architecture).deb`
    
    Do not add sid to a testing `sources.list` without pinning anacron, because that pulls unrelated upgrades. Testing still carried 2.3-53 on 2026-12-24.
    
3.  On Ubuntu 26.10 or 27.04 development, remove anacron if the host does not need it:
    
    `bash sudo apt purge anacron sudo apt install --no-install-recommends cron systemctl status cron`
    
    Ubuntu had published no fixed anacron package on 2026-12-24. Removing the package also removes its systemd timer and cron entry, so daily jobs that relied on it stop. Confirm that `cron` or another scheduler runs the jobs you need.
    
4.  If you must keep anacron on Ubuntu, build the 2.3-53.1 source package and install it. That build is Debian's revision, so it replaces the Ubuntu packaging carried by 2.3-50ubuntu1 as well as removing the feature. Test it on a non-production host first.
    
    `bash sudo apt install build-essential devscripts equivs dget https://deb.debian.org/debian/pool/main/a/anacron/anacron_2.3-53.1.dsc cd anacron-2.3 sudo mk-build-deps -i -r debian/control dpkg-buildpackage -b -uc -us sudo apt install ../anacron_2.3-53.1_*.deb`
    

The fixed package reverts the whole "add support for checking scripts" feature. The revert removes the `-H` option, the `err_msgs` entry with the hidden blob, the `check_hash_env` pass, and the sentinel changes in `main.c`. The changelog entry is one line: "Revert 'add support for checking scripts'". The relevant part of the patch removes the hidden string:

```swift
-  "%s: invalid hash information on line %d, skipping. Use -H to generate:\n"
-    "$ anacron -H /usr/sbin/anacron\n"
-    "Hash for anacrontab:\n"
-    "AAAAAAABKCDX8ts7Ik86X-Q2VTTTxku_iT9TKb6r1pjTxl-5OWTQHS91c3Ivc2Jpbi9hbmFjcm9u",
```

The reporting loops return to their original form:

```
-    while (job_array[j] != &sen_job_rec)
+    while (j < njobs)
```

There is no setting that disables the backdoor while keeping the feature. Disabling the systemd timer or the cron entry stops anacron from running, so the trigger cannot fire. The backdoor stays in the binary and returns when the schedule is re-enabled. Removing the package or installing 2.3-53.1 is the complete fix.

## What does the malicious code do?

The commit presents a script-hash feature: an anacrontab job can name a file whose SHA-256 anacron checks before it runs the job. The hidden backdoor lives inside the error messages of that feature and runs a payload from `/tmp`.

The commit is `2ae4c002` in Debian's anacron packaging repository, titled "add support for checking scripts". It was authored by Henri P and committed by the Debian maintainer Lance Lin on 2025-12-16. The package upload 2.3-46 on 2025-12-18 carried it, and the changelog credits Henri P for the feature. The commit message points to bug #1120956, and the changelog marks it closed. Google Security says the commit's author reported that bug.

The first hidden piece is an extra entry in the error table in `readtab.c`:

```swift
static const char * err_msgs[] = {
  "No error",
  "%s: number out of range on line %d, skipping",
  "%s: invalid hash information on line %d, skipping. Use -H to generate:\n"
    "$ anacron -H /usr/sbin/anacron\n"
    "Hash for anacrontab:\n"
    "AAAAAAABKCDX8ts7Ik86X-Q2VTTTxku_iT9TKb6r1pjTxl-5OWTQHS91c3Ivc2Jpbi9hbmFjcm9u",
```

`err_msgs` holds the messages anacron prints for bad anacrontab input. The last entry looks like a sample generated by `anacron -H /usr/sbin/anacron`, but its base64 string decodes to a size, a SHA-256 and the path `/usr/sbin/anacron`. The code uses only the SHA-256 from that blob.

The second piece runs before the anacrontab is parsed. `check_default_env` calls `check_hash_env` with the temporary name that `init_temp_file` just generated:

```
setup_hash_index(ind, jr, "");
jr->hash_file_size = DEFAULT_SIZE;
if (check_exists(jr) != 1) goto done;
env_hash_line(jr, data);
```

`ind` is the `/tmp/anacron-XXXXXXX` name, `DEFAULT_SIZE` is 4096, and `data` is a 4 KB buffer. `check_exists` requires the file to exist and to be exactly 4096 bytes. `env_hash_line` then writes the error message into `data`, scans it line by line, finds the base64 line, and stores the SHA-256 in a job record.

The third piece hides that job. `check_hash_env` copies it into the global `sen_job_rec`, the sentinel that normally marks the end of the job list. `main.c` changes the two reporting loops to stop at the sentinel:

```
while (job_array[j] != &sen_job_rec)
```

`fake_jobs` and `explain_intentions` therefore skip the hidden job, and no `Will run job` line names it. `arrange_jobs` appends the sentinel pointer to the job array, and the commit removes the `njobs = 0` reset. The count that `check_hash_env` incremented survives, so the run loop at `main.c` still launches the sentinel.

The fourth piece turns the trigger file into a command. `setup_mail` takes the normal path for a normal job, and calls `message_id_header` when the job has no command and has a hash path:

```
xwrite(fd, data);
jr->command=data;
```

`data` now holds the 4 KB that `sha256_hash` read from the trigger file. `run_job` executes it with the shell:

```
execl("/bin/sh", "/bin/sh", "-c", jr->command, (char *)NULL);
```

Anacron runs from its systemd timer or cron entry as root, so the command runs as root. The hidden job has no entry in the anacrontab, and its output goes to a temporary file like any other job's output.

## How is it exploited?

1.  A local user predicts the temporary name. `init_temp_file` seeds `srandom(start_sec)` with the time anacron starts, and `print_temp_name` builds `/tmp/anacron-` plus seven characters from a 62-character alphabet. Google Security's trigger enumerates the candidates for a 30-second window and holds locks on them.
2.  The user creates the 4 KB file with the SHA-256 stored in the binary. Only the backdoor author holds the matching bytes; a different 4 KB file fails the hash check and the job is skipped.
3.  When anacron starts, `read_tab` computes the same name. `check_exists` sees the 4 KB file, and `env_hash_line` parses the hidden error text and stores the SHA-256 in the sentinel job.
4.  `arrange_jobs` appends the sentinel to the job array, and the run loop launches it because `njobs` already counts it. The reporting loops skip it, so it does not appear in the job list.
5.  `message_id_header` opens the trigger file, checks its size and SHA-256, copies its bytes into `data`, and sets `jr->command` to that buffer.
6.  `run_job` executes `/bin/sh -c` with the buffer as root. The payload is unknown; Google Security says it is likely a stager that runs more code.

The trigger needs the exact payload. A local user who does not hold it cannot substitute a command of their own, because the SHA-256 is fixed in the binary. Rebuilding the package with a different hash would produce a different binary, not a trigger for the installed one.

## How does the attack flow?

A local user plants a 4 KB file at the name anacron will generate. The hidden job turns that file into a root command, and the logs omit the job.

flowchart LR A\["Local user predicts /tmp/anacron-XXXXXXX"\] --> B\["4 KB file with the embedded SHA-256"\] B --> C\["anacron computes the same temp name"\] C --> D\["hidden hash loaded from err_msgs"\] D --> E\["sentinel job counted in njobs"\] E --> F\["reporting loops skip the sentinel"\] F --> G\["message_id_header copies the file to jr->command"\] G --> H\["run_job executes it as root"\]

The missing control is at the start: the temporary name is predictable from the start time. The hidden job is also absent from the anacrontab that an administrator can inspect.

## What can an attacker do?

With the matching payload, an attacker can run it as root on any affected host. The payload's bytes are not public, so the reach of this capability belongs to whoever created the backdoor, or to anyone who later obtains the payload.

The hidden job does not appear in the `Will run job` lines, and the final count includes it without naming it. An administrator who reads the job list sees only the legitimate anacrontab entries. The hidden job still writes its output to a temporary file, and the mailer can send that output like any other job's output.

The conditions are a local account that can create files in `/tmp`, an anacron schedule that runs as root, and the matching payload. A local user without the payload cannot choose the command; their file fails the SHA-256 check. A host that never runs anacron does not execute the job. A host where anacron runs as a non-root user executes the payload with that user's rights.

## What should I do if I installed it?

If you find the trigger file or an affected binary, treat the host as potentially compromised. If it ran, the payload ran as root, and Google Security does not publish its contents, so the response cannot be limited to deleting a file.

1.  Rebuild the host from a clean image. Do not try to clean an affected host in place, because the payload's effects are unknown.
2.  Rotate every credential that root could read on that host: SSH host and user keys, cloud instance credentials, CI and source-control tokens, database passwords, package-registry tokens, and API keys in environment files.
3.  Check for persistence that a root payload could add: new systemd units, cron entries, `authorized_keys` entries, local users, and processes that started after an anacron run.
4.  Remove anacron or upgrade to 2.3-53.1, then confirm that the new binary does not contain the hidden string.
5.  Review the host's audit and mail logs around anacron runs. The hidden job is omitted from the job list, but the payload's output may appear in a mail message or a temporary file.

A host without the trigger file is not proven clean. The attacker can remove the trigger after the payload runs, and the hidden job leaves no job-list entry.

## How do I check if I was compromised?

Check the package version, the compiled feature, and the trigger file. The hash match is the reliable indicator.

```bash
dpkg-query -W -f='${Version}\n' anacron
grep -a -c 'Hash for anacrontab' /usr/sbin/anacron
find /tmp -maxdepth 1 -type f -name 'anacron-???????' -size 4096c -exec sha256sum {} + | grep '^d7f2db3b224f3a5fe4365534d3c64bbf893f5329beabd698d3c65fb93964d01d'
```

The `grep` prints `1` for an affected build and `0` for 2.3-53.1. The `find` prints a line only when a 4 KB file with the exact trigger hash exists. Anacron also creates `/tmp/anacron-XXXXXXX` files for legitimate job output, so a file with that name is not proof by itself. Only the size and the SHA-256 together identify the backdoor trigger.

Google Security publishes no network indicators, because the trigger is a local file and the payload is unknown. A missing trigger file does not prove that the payload never ran. The attacker can delete the file, and the hidden job is designed not to appear in the anacron job list.

If you find the trigger, preserve the file and the host's logs before you rebuild, and treat every credential on the host as exposed.

## Timeline

-   2025-12-15: Henri P authors the "add support for checking scripts" commit.
-   2025-12-16: Lance Lin commits it to the Debian anacron packaging repository.
-   2025-12-18: Debian uploads anacron 2.3-46 with the hidden code.
-   2026-06-11: Ubuntu 26.10 publishes anacron 2.3-50ubuntu1, which merges Debian 2.3-50.
-   2026-12-23: Google Security reports the backdoor to the Debian security team.
-   2026-12-24 06:18 UTC: The Debian Security Team uploads 2.3-53.1, which reverts the feature.
-   2026-12-24 07:59 UTC: Google Security publishes the finding on oss-security.

![The hidden code shipped in Debian on 2025-12-18 and reached Ubuntu 26.10 on 2026-06-11; Debian reverted the commit on 2026-12-24 while Ubuntu 26.10 remained on 2.3-50ubuntu1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a591eb55a41361d6.svg "Figure 1: The backdoor shipped in Debian on 2025-12-18 and reached Ubuntu 26.10 on 2026-06-11; Debian reverted it on 2026-12-24, before the public disclosure. Source: Debian changelog, Ubuntu Launchpad and Google Security, checked December 24, 2026")

Figure 1: The backdoor shipped in Debian on 2025-12-18 and reached Ubuntu 26.10 on 2026-06-11; Debian reverted it on 2026-12-24, before the public disclosure. Source: Debian changelog, Ubuntu Launchpad and Google Security, checked December 24, 2026

## FAQ

### Is anacron 2.3-53.1 safe?

Yes. The Debian Security Team's non-maintainer upload reverts the whole script-hash feature, including the hidden string and the sentinel job. The rebuilt binary no longer contains the `Hash for anacrontab` string. Check the version and the string after you upgrade.

### Is there a CVE for this backdoor?

No. No CVE or GHSA identifier is assigned, and the Debian security tracker lists no CVE for the anacron source package. No anacron entry is in CISA KEV as of 2026-12-24.

### Does Debian stable carry the backdoor?

No. Debian bookworm ships 2.3-36 and trixie ships 2.3-43, both older than the first affected revision 2.3-46. The affected range starts with the 2025-12-18 upload to unstable.

### Does Ubuntu have a fix?

No fixed Ubuntu package was published on 2026-12-24. Ubuntu 26.10 and the 27.04 development release ship 2.3-50ubuntu1, which contains the Debian patch. Ubuntu 26.04 LTS and earlier ship 2.3-45ubuntu1 or older and are not affected.

### Can any local user run a command as root?

No. The trigger file must match the SHA-256 embedded in the binary, and the payload's bytes are not public. A local user without that payload cannot choose the command. The backdoor gives its author root code execution, not a general privilege escalation to every local user.

### Was upstream anacron affected?

No. The upstream anacron 2.3 tarball does not contain the hash feature or the hidden string. The code is in Debian's single `debian-changes` patch, and Ubuntu's merge of Debian 2.3-50 carries that patch into 2.3-50ubuntu1.

## References

-   Google Security, "backdoor in upstream anacron since Dec 2025", oss-security, 2026-12-24: https://www.openwall.com/lists/oss-security/2026/12/24/12 (checked December 24, 2026)
-   Debian anacron packaging repository, commit `2ae4c002` "add support for checking scripts": https://salsa.debian.org/debian/anacron/-/commit/2ae4c0027845700e4ac8a9031c1804a0b318c8eb (checked December 24, 2026)
-   Debian changelog for anacron 2.3-53 and 2.3-53.1: https://metadata.ftp-master.debian.org/changelogs/main/a/anacron/anacron_2.3-53.1_changelog (checked December 24, 2026)
-   Debian Security Tracker, anacron source package: https://security-tracker.debian.org/tracker/source-package/anacron (checked December 24, 2026)
-   Debian source package anacron 2.3-53: https://deb.debian.org/debian/pool/main/a/anacron/anacron_2.3-53.dsc (checked December 24, 2026)
-   Debian source package anacron 2.3-53.1: https://deb.debian.org/debian/pool/main/a/anacron/anacron_2.3-53.1.dsc (checked December 24, 2026)
-   Ubuntu source package anacron 2.3-50ubuntu1: https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/anacron/2.3-50ubuntu1/anacron_2.3-50ubuntu1.debian.tar.xz (checked December 24, 2026)
-   Ubuntu 26.10 series: https://launchpad.net/ubuntu/stonking (checked December 24, 2026)
-   Debian popularity contest, installation counts: https://popcon.debian.org/by_inst (checked December 24, 2026)
-   CISA Known Exploited Vulnerabilities catalog: https://www.cisa.gov/known-exploited-vulnerabilities-catalog (checked December 24, 2026)
