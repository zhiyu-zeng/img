---
title: unixODBC 2.3.15pre Stack-Based Buffer Overflow in unixODBC	FILEDSN Processing
source: https://seclists.org/fulldisclosure/2026/Dec/36
source_host: seclists.org
clip_date: 2026-12-17T14:53:30+08:00
trace_id: f455edda-2880-466d-93cb-ffbbebd7196d
content_hash: a443299ae23fcd7344efde50652ea10f1cc2d4d16a97794f32c571dd834c42a1
status: synced
tags:
  - 漏洞分析
  - 安全工具
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: unixODBC 2.3.15pre 的 SQLDriverConnect() 在处理 FILEDSN 连接串时未校验长度，将数据 strcpy 进 2048 字节栈缓冲区，可导致栈溢出乃至任意代码执行。
ai_summary_style: key-points:weak
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43975244-d011-818a-b506-f75c89f5d061
ioc:
  cves: []
  cwes: []
  hashes:
    - 5fbf3abc8312b32fdce408258d2600d38a3bad76
    - bdc1d7ba27eca48615c2a0dd25de151c9cdd1ef0
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> unixODBC 2.3.15pre 的 SQLDriverConnect() 在处理 FILEDSN 连接串时未校验长度，将数据 strcpy 进 2048 字节栈缓冲区，可导致栈溢出乃至任意代码执行。
> 
> - **漏洞位置：** `DriverManager/SQLDriverConnect.c` 第 1084 行，`SQLDriverConnect()` 声明 `SQLCHAR local_conn_str_in[2048]` 后直接 `strcpy` 复制外部 `conn_str_in`，无长度校验。
> - **复现载荷：** `FILEDSN=/tmp/repro.dsn;LONG=` 拼接 2300 个 `A`，触发 ASan 报出 `stack-buffer-overflow`，单次写入 2329 字节（超出缓冲区）。
> - **调用栈证据：** 崩溃点位于 inlined `strcpy`，回溯经 `SQLDriverConnect` → 测试程序 `main`，运行环境为 aarch64 Linux + glibc。
> - **根因判定：** 使用了无边界字符串拷贝，未在复制前比对源长度与目标缓冲区容量。
> - **影响范围：** 栈内存破坏、异常终止、拒绝服务、进程完整性受损，严重时可任意代码执行。
> - **背景信息：** 该披露由研究者 Ron Edgerson 通过 Full Disclosure 邮件列表于 2026-12-15 发布。

## Full Disclosure mailing list archives

## unixODBC 2.3.15pre Stack-Based Buffer Overflow in unixODBC FILEDSN Processing

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Tue, 15 Dec 2026 16:13:02 -0500  

* * *

```sql
*Description*

The information system contains a stack-based buffer overflow vulnerability
within the unixODBC Driver Manager due to insufficient bounds checking
during FILEDSN connection-string processing.

The *SQLDriverConnect()* function performs an unbounded string-copy
operation into a fixed-size stack buffer without validating the length of
the source data against the destination buffer's capacity.
*Vulnerable Code Snippet*

*File:* DriverManager/SQLDriverConnect.c

The affected implementation declares a fixed-size stack buffer and
subsequently populates it using an unbounded string-copy
operation. The system does not adequately validate the connection-string
length against the destination buffer's capacity before copying.

The relevant operations from the supplied source are:

SQLCHAR local_conn_str_in[ 2048 ];

strcpy((char*)local_conn_str_in, (char*)conn_str_in );
conn_str_in = local_conn_str_in;

*Technical Evidence*

Dynamic testing confirmed an out-of-bounds stack write originating from the
connection-string copy operation.

FILEDSN=/tmp/repro.dsn;LONG=" + "A" * 2300

ERROR: AddressSanitizer: stack-buffer-overflow on address 0xffffa4811e10 at
pc 0xaaaae472f6bc bp 0xfffff1918d90 sp 0xfffff1918580
WRITE of size 2329 at 0xffffa4811e10 thread T0
    #0 0xaaaae472f6b8 in strcpy (/tmp/filedsn_probe+0xbf6b8) (BuildId:
5fbf3abc8312b32fdce408258d2600d38a3bad76)
    #1 0xffffa6458174 in SQLDriverConnect
/src/unixODBC/DriverManager/SQLDriverConnect.c:1084:17
    #2 0xaaaae478453c in main /tmp/filedsn_probe.c:23:11
    #3 0xffffa61284c0  (/lib/aarch64-linux-gnu/libc.so.6+0x284c0) (BuildId:
bdc1d7ba27eca48615c2a0dd25de151c9cdd1ef0)
    #4 0xffffa6128594 in __libc_start_main
(/lib/aarch64-linux-gnu/libc.so.6+0x28594) (BuildId:
bdc1d7ba27eca48615c2a0dd25de151c9cdd1ef0)
    #5 0xaaaae46a4f6c in _start (/tmp/filedsn_probe+0x34f6c) (BuildId:
5fbf3abc8312b32fdce408258d2600d38a3bad76)

--snip--
*Root Cause*

Use of an unbounded string-copy operation without validating the
destination buffer's capacity.
*Security Impact*

   - Stack memory corruption.
   - Unexpected application termination.
   - Denial of service.
   - Compromise of process integrity.
   - Arbitrary Code Execution.


Ron Edgerson
Vulnerability Researcher & Exploit Developer

CVE Research | Binary Exploitation | Application & Systems Security
Responsible Disclosure • Proof-of-Concept Development

🌐 https://github.com/ob1sec
🔗 https://www.linkedin.com/in/ronedgerson1
<https://linkedin.com/in/yourhandle>
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/
```
