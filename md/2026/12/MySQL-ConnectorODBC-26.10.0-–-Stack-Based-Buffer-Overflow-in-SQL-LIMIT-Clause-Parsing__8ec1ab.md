---
title: MySQL Connector/ODBC 26.10.0 – Stack-Based Buffer Overflow in SQL LIMIT Clause Parsing
source: https://seclists.org/fulldisclosure/2026/Dec/44
source_host: seclists.org
clip_date: 2026-12-17T14:57:19+08:00
trace_id: 8c728359-e2a3-497e-9798-9775bccc77bc
content_hash: cdd826b10715999e233533fa444315571e2d4ea0906b8ebec2f88b638bf2a015
status: synced
tags:
  - 漏洞分析
  - C语言
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: MySQL Connector/ODBC 26.10.0 的 `get_limit_numbers()` 解析 SQL LIMIT 子句时未校验固定 30 字节栈缓冲区边界，超长数字可触发栈溢出导致客户端进程崩溃。
ai_summary_style: key-points:weak
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43975244-d011-8154-ac00-d93d5e415c35
ioc:
  cves: []
  cwes: []
  hashes:
    - 0f5e04cc1b2e5f19eda04f9256f590cbfb24d4f5
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points:weak）**
>
> MySQL Connector/ODBC 26.10.0 的 `get_limit_numbers()` 解析 SQL LIMIT 子句时未校验固定 30 字节栈缓冲区边界，超长数字可触发栈溢出导致客户端进程崩溃。
> 
> - **漏洞定位：** `driver/utility.cc` 的 `get_limit_numbers()` 函数，缓冲区声明于第 3967 行（`char digit_buf[30]`），越界发生在第 3988 行 `digit_buf[index_pos] = '\0'`。
> - **根因：** 数字收集循环 `digit_buf[index_pos] = *query;` 无任何索引上限检查，且未为字符串终止符 `'\0'` 预留 1 字节，属典型 off-by-one；当 LIMIT 数字达到 30 位时写入越界。
> - **POC：** `SELECT value FROM sanitizer_bit LIMIT 999999999999999999999999999999`（30 个 9），在 AArch64 Linux + ASan/UBSan 环境下报 `index 30 out of bounds for type 'char[30]'`，进程终止。
> - **触发路径：** `SQLExecDirect` → `my_SQLExecute` → `do_query` → `scroller_create` → `find_position4limit` → `get_limit_numbers`，影响所有走该驱动的查询执行。
> - **影响：** 栈内存破坏、相邻栈变量被覆盖、应用崩溃（DoS），并可能危及应用程序完整性。
> - **修复方向：** 校验 `index_pos` 小于 29（预留终止符），或改用动态长度缓冲区并在解析时限制数字总长度。

## Full Disclosure mailing list archives

## MySQL Connector/ODBC 26.10.0 – Stack-Based Buffer Overflow in SQL LIMIT Clause Parsing

* * *

*From*: Ron E <ronaldjedgerson () gmail com>  
*Date*: Tue, 15 Dec 2026 22:22:53 -0500  

* * *

```swift
*Description*

The information system contains a stack-based buffer overflow vulnerability
within the MySQL Connector/ODBC driver's *get_limit_numbers()* function due
to insufficient bounds checking during SQL LIMIT clause parsing.

The affected function stores numeric SQL values in a fixed-size stack
buffer without adequately enforcing its allocated capacity. The
implementation also fails to account for string termination when storing
the parsed numeric value.
*Vulnerable Code Snippet*
The supplied source excerpt shows that the numeric parsing implementation
does not adequately enforce the capacity of digit_buf during digit
collection and subsequent string termination.

*Repository:* mysql/mysql-connector-odbc
*Affected file:* driver/utility.cc
*Affected function:* get_limit_numbers()
*Buffer declaration:* Line 3967
*Confirmed out-of-bounds write:* Line 3988

The affected stack buffer is declared as follows:

char digit_buf[30];
int index_pos = 0;

// Collect the LIMIT number
while ((query_end > query) && myodbc_isnum(cs, query, query_end))
{
  digit_buf[index_pos] = *query;  // No bounds check
  ++index_pos;
  ++query;
}

if (!index_pos)
  return query;

digit_buf[index_pos] = '\0';      // Out of bounds when index_pos == 30
*Root Cause*

The vulnerability originates from insufficient array bounds validation
during numeric SQL clause parsing.

The implementation does not consistently validate the destination index
before writing to the stack buffer or reserve sufficient capacity for the
terminating null character.

The confirmed boundary violation is consistent with an off-by-one error.
The surrounding digit-processing logic also requires review for additional
out-of-bounds writes.


*Technical Evidence*

The vulnerability was reproduced using a sanitizer-instrumented MySQL
Connector/ODBC shared library on an AArch64 Linux environment. Both
sanitizer reports identify a memory access immediately beyond the allocated
digit_buf stack variable. The observed violation resulted in termination of
the instrumented process.

SELECT value FROM sanitizer_bit LIMIT 999999999999999999999999999999


/tmp/src/driver/utility.cc:3988:3: runtime error: index 30 out of bounds
for type 'char[30]'
    #0 0xffff9ebac16c in get_limit_numbers(myodbc::CHARSET_INFO*, char
const*, char const*, unsigned long long*, unsigned int*)
/tmp/src/driver/utility.cc:3988:24
    #1 0xffff9ebaca44 in find_position4limit(myodbc::CHARSET_INFO*, char
const*, char const*) /tmp/src/driver/utility.cc:4068:18
    #2 0xffff9eb8e800 in scroller_create(STMT*, char const*, unsigned long)
/tmp/src/driver/my_stmt.cc:587:27
    #3 0xffff9eb2df80 in do_query(STMT*, std::__cxx11::basic_string<char,
std::char_traits<char>, std::allocator<char>>)
/tmp/src/driver/execute.cc:101:7
    #4 0xffff9eb379f0 in my_SQLExecute(STMT*)
/tmp/src/driver/execute.cc:1548:16
    #5 0xffff9ebc12d0 in SQLExecDirect /tmp/src/driver/ansi.cc:297:10
    #6 0xffffa25d5470 in SQLExecDirect
(/lib/aarch64-linux-gnu/libodbc.so.2+0x15470) (BuildId:
0f5e04cc1b2e5f19eda04f9256f590cbfb24d4f5)


SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior
/tmp/src/driver/utility.cc:3988:3
=================================================================
==4330==ERROR: AddressSanitizer: stack-buffer-overflow on address
0xffffa000ca3e at pc 0xffff9ebac11c bp 0xffffe18c7950 sp 0xffffe18c7948
WRITE of size 1 at 0xffffa000ca3e thread T0
    #0 0xffff9ebac118 in get_limit_numbers(myodbc::CHARSET_INFO*, char
const*, char const*, unsigned long long*, unsigned int*)
/tmp/src/driver/utility.cc:3988:24
    #1 0xffff9ebaca44 in find_position4limit(myodbc::CHARSET_INFO*, char
const*, char const*) /tmp/src/driver/utility.cc:4068:18
    #2 0xffff9eb8e800 in scroller_create(STMT*, char const*, unsigned long)
/tmp/src/driver/my_stmt.cc:587:27
*Impact*

The vulnerability may result in:

   - Stack memory corruption within the ODBC client process.
   - Corruption of adjacent stack variables.
   - Unexpected application termination.
   - Denial of service against applications utilizing MySQL Connector/ODBC.
   - Compromise of application integrity.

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
