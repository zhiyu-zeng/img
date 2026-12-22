---
title: reversinglabs
source: https://www.reversinglabs.com/blog/threat-bulletin-attack-script-and-poc-exploit-implementations-for-nodejs-v8-jsonparse-vulnerability
source_host: www.reversinglabs.com
clip_date: 2026-12-22T10:57:14+08:00
trace_id: 5622bfd1-7813-4504-a3dc-0e5f447ed983
content_hash: 27ed0fe8d2ba88197636a15274b32fb1e7e57a5db565eb8ef1f197844e509194
status: synced
tags: []
series: null
feed_source: ReversingLabs·恶意软件研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43e75244-d011-810a-973a-fdad3ec8f576
ioc:
  cves:
    - CVE-2026-143945
  cwes: []
  hashes:
    - ce751ef5ba6731fc8d3ba19079e96bad61c6d14913f02d3af3a503f12fe7a6f3
  domains: []
  tools: []
  techniques: []
---

Highlights

-   **Node.js 26 vulnerability**: CVE-2026-143945, a V8 JSON.parse memory-corruption bug in Node.js 26.0.0–26.15.0, was disclosed on December 17 and fixed in 26.15.1.
-   **Exploit has been weaponized in an attack script**: a Python launcher found on December 20 delivers the RCE chain as JavaScript to apps that run user-supplied code, such as custom-logic and code-sandbox endpoints.
-   **Public PoCs range from crash demos to full RCE**: Three proof of concept repositories appeared within a day of disclosure.

## Summary

[CVE-2026-143945](https://nodejs.org/en/blog/vulnerability/december-2026-json-parse-vulnerability) is a memory-corruption vulnerability in the V8 engine used by Node.js 26.0.0 through 26.15.0 (and 27.0.0 pre-releases up to alpha.0.3.0). It was disclosed on December 17, 2026, and fixed in 26.15.1; Node.js 22 and 24 are not affected. When **JSON.parse** fails on deeply nested input, it leaves the V8 heap in a corrupted state. Later string operations can then return the wrong type of object (a type confusion). At minimum this crashes the process; with careful heap manipulation it can lead to remote code execution. Three public proof-of-concept repositories appeared on GitHub within a day of disclosure: [badrelhouari/cve-2026-143945](https://github.com/badrelhouari/cve-2026-143945) shows only the crash, and [dringrayson/cve-2026-143945](https://github.com/dringrayson/cve-2026-143945) and [scriptssniper/CVE-2026-143945](https://github.com/scriptssniper/CVE-2026-143945) both carry full code-execution chains. None of these PoC implementations have been tested as working by ReversingLabs. On December 20, a Python attack script (SHA-256 **ce751ef5ba6731fc8d3ba19079e96bad61c6d14913f02d3af3a503f12fe7a6f3**) surfaced in ReversingLabs Spectra Intelligence. It ports the scriptssniper chain into a remote launcher aimed at applications that run user-supplied JavaScript, using the bug to escape the sandbox and run arbitrary commands on the server.

## Python Attack Script

The script is a Python 3 command-line launcher built on requests, and was analyzed by ReversingLabs (RL) using static analysis. It embeds three JavaScript payloads and delivers them as source code in the JSON body of an HTTP POST request to a target service, by default **http://<target>:3000/api/process** in the field customLogic, sent alongside "cmd":"id". It first finds a working injection point. It sends **console.log('PROBE_12345')** to the given endpoint, and when that endpoint is **/api/sandbox** also to **/api/process**, **/api/run** and **/api/eval**, trying the fields **customLogic**, **code**, **script**, **payload**, **data** and **body** until the probe string comes back in the response's output value. It then checks what the sandbox exposes (**WebAssembly**, **TextEncoder**, **Symbol.for**, **process**, **require**) and the V8 version. Next it sends a vulnerability probe. This builds a 1,022-segment string, fails **JSON.parse** on ' **\[1,\\n** ' repeated 10,000 times, interns the string with **Symbol.for()**, and checks whether **split('\\n')** returns a 4,096-character string instead of an array, which gives an out-of-bounds read of the V8 heap. The final payload is the scriptssniper exploit chain. It sprays the heap with filler arrays to find known objects, leaks an **ArrayBuffer** backing-store pointer and object maps, and uses a second corrupted **split()** to plant a fake **JSArray**, giving arbitrary memory read and write. It then walks V8 object type IDs from a small WebAssembly function to its jump table. There it overwrites the compiled code with x86-64 shellcode that clears close-on-exec on stdout and stderr and calls **execve("/bin/sh", \["/bin/sh","-c",CMD\])**, then calls the function to run it. The operator's command (**default id; echo RCE_OK**) is spliced into the payload with only backslash and single-quote escaping. Each stage prints **\[MARKER_STAGE_0\]** to **\[MARKER_STAGE_11\]** (or **\[MARKER_FAIL\]**), and the script reads these back from the response to report success. It declares **RCE CONFIRMED** when the output contains **RCE_OK** or **uid=/gid=**, and treats HTTP 500 responses containing V8 **FATAL ERROR** or **Not a native context** as proof of memory corruption. A **\--local-test** mode writes the payload to a temporary **.js** file, runs it with the local node binary, and then deletes it. The following figure shows the attack script as seen in Spectra Analyze using the Preview Sample / Visualization feature.

![Viewing attack script in Spectra Analyze Preview Sample capability.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2e4788f2e7392298.jpg)

*Figure 1: Viewing attack script in Spectra Analyze Preview Sample capability.*

## Conclusion

Organizations running Node.js should upgrade every Node 26 install to 26.15.1 or later, and move any 27.0.0 pre-release past alpha.0.3.0. First, patch any service that runs JavaScript supplied by users or tenants, such as custom-logic, rules-engine, low-code or code-sandbox features. That is exactly what the Python launcher targets, and in-process sandboxes such as vm contexts or V8 isolates give no protection against a bug in V8 itself. Until those services are patched, disable script execution or restrict it to trusted users. Run the workers as an unprivileged user, and where possible block **execve** for them with seccomp or an equivalent policy, so a successful escape can't start a shell. Defenders should be aware that the launcher builds the malicious nested JSON inside the target, so limits on request body size and JSON depth stop the public PoCs, but not this tool. Search existing logs for POSTs to **/api/process**, **/api/sandbox**, **/api/run** or **/api/eval** whose bodies carry JavaScript containing **Symbol.for(** together with **.repeat(** and **JSON.parse(**, or the strings **PROBE_12345** or **\[MARKER_STAGE\_**, and for the User-Agent **cve-2026-143945-poc**. On hosts, alert on a node process spawning **/bin/sh** or another shell, and on repeated crashes of Node 26 processes or V8 **FATAL ERROR** / **Not a native context** messages.

## PoC Repos

[https://github.com/badrelhouari/cve-2026-143945](https://github.com/badrelhouari/cve-2026-143945)

[https://github.com/dringrayson/cve-2026-143945](https://github.com/dringrayson/cve-2026-143945)

[https://github.com/scriptssniper/CVE-2026-143945](https://github.com/scriptssniper/CVE-2026-143945)

## IOCs

### Python Attack Script SHA256

**ce751ef5ba6731fc8d3ba19079e96bad61c6d14913f02d3af3a503f12fe7a6f3**
