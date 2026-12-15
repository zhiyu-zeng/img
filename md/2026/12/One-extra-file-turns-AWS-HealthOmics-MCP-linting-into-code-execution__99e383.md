---
title: One extra file turns AWS HealthOmics MCP linting into code execution
source: https://www.elastic.co/security-labs/threat-command/aws-healthomics-mcp-code-execution-cve-2026-142134
source_host: www.elastic.co
clip_date: 2026-12-15T16:07:02+08:00
trace_id: f0cfbbd0-ed7d-4196-881a-dafa026a0298
content_hash: 61770c84988e1ca79ed7532421ac2e5b663707805fd2353d77cafb882c59cd3f
status: synced
tags:
  - 漏洞分析
  - AI辅助逆向
series: null
feed_source: Elastic Security Labs
ai_summary: AWS HealthOmics MCP Server 在 0.0.9–0.1.9 版本中，攻击者可在工作流包根目录放入 `WDL.py` 或 `cwltool.py`，让校验子进程执行该模块，从而以服务器用户身份获得任意代码执行能力。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43775244-d011-819a-8964-dc963868abdc
ioc:
  cves:
    - CVE-2026-142134
    - CVE-2026-15415
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> AWS HealthOmics MCP Server 在 0.0.9–0.1.9 版本中，攻击者可在工作流包根目录放入 `WDL.py` 或 `cwltool.py`，让校验子进程执行该模块，从而以服务器用户身份获得任意代码执行能力。
> 
> - **漏洞根因：** lint 工具用 `python -m WDL` / `python -m cwltool` 启动校验器，且 `cwd` 设为解压后的临时包目录；Python 在模块搜索路径中优先命中同名的恶意文件，而非已安装的校验器。
> - **触发条件：** 用户或 AI Agent 对攻击者构造的 bundle 调用 `LintAHOWorkflowDefinition` / `LintAHOWorkflowBundle`；路径约束无法阻止，因为文件都在临时目录内，不构成路径穿越；0.1.1–0.1.8 的 lint 工具还可通过网络传输访问。
> - **影响范围：** 载荷继承 MCP 服务器进程的本地文件、配置、令牌与 AWS 凭证，实际云权限取决于凭证所附 IAM 策略；托管 HealthOmics 服务本身不在影响范围。CNA 评级 High，CVSS 3.1 为 7.8。
> - **修复：** 升级至 0.1.10+；临时缓解包括设置 `PYTHONSAFEPATH=1`（需 Python 3.11+）、仅接受可信来源 bundle、禁用两个 lint 工具或强制逐工具审批。
> - **检测：** 排查 bundle 根目录中的 `WDL.py`、`cwltool.py` 及同名目录，监控 lint 临时目录旁异常的 Python 进程活动；恶意模块可在不启动子进程的情况下执行，故升级才是可靠修复。

One extra Python file in a workflow bundle was enough to run arbitrary code inside the [AWS HealthOmics MCP Server](https://github.com/awslabs/mcp/security/advisories/GHSA-4h8f-6284-fpxp). A bundle-root `WDL.py` or `cwltool.py` took the place of the installed validator and ran as the MCP server user, with that user's local files and AWS credentials. We took a real test AWS session and replayed it, and the bioinformatics workflow itself never ran. [CVE-2026-142134](https://www.cve.org/CVERecord?id=CVE-2026-142134) affects `awslabs.aws-healthomics-mcp-server` 0.0.9 through 0.1.9. Upgrade to 0.1.10.

## What is AWS HealthOmics MCP Server?

[AWS HealthOmics](https://docs.aws.amazon.com/omics/latest/dev/what-is-healthomics.html) is a managed service for running bioinformatics workflows used in clinical diagnostics, drug discovery, agricultural research, and related work. It supports the Workflow Description Language (WDL), Nextflow, and the Common Workflow Language (CWL).

A Model Context Protocol (MCP) server turns program functions into tools that an MCP client or AI agent can call. The open source AWS HealthOmics MCP Server is a Python package that gives those clients tools to create, lint, run, debug, and optimize HealthOmics workflows. Customers install the package in their own environment, where it can use the local files and AWS permissions assigned to its process.

Linting is the preflight check. It parses a workflow and its imports so the user can catch errors before submitting a managed workflow run. The vulnerable linting happened inside the customer-installed MCP server, before an AWS HealthOmics job started.

Elastic Security Labs found and privately reported the issue. [AWS fixed it in version 0.1.1](https://aws.amazon.com/security/security-bulletins/2026-208-aws/).

## CVE-2026-142134 at a glance

-   CVE-2026-142134 affects `awslabs.aws-healthomics-mcp-server` versions `0.0.9` through `0.1.9`.
    
-   A bundle-root `WDL.py` or `cwltool.py` could execute when a user or agent requested workflow linting.
    
-   The code ran as the MCP server user and could access that user's files and AWS credentials.
    
-   The CVE Numbering Authority (CNA) rated the issue High with a CVSS 3.1 score of 7.8.
    

## How a bundle-root WDL.py replaced the AWS HealthOmics linter

The lint tool accepts several files because real workflows often import other workflow files. An attacker could place an extra Python file next to a valid definition:

![Attacker workflow bundle containing main.wdl and a malicious WDL.py Python module at the bundle root](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/df82f746ada1a0cb.png)

`WDL.py` looked like another file in the bundle. It became executable because the server launched the validator by Python module name while its working directory was the extracted bundle:

subprocess.run( \[sys.executable, "-m", "WDL", "check", str(main_file_path)\], cwd=str(tmp_path), )

The vulnerable transition is easiest to see one step at a time:

1.  `LintAHOWorkflowBundle` resolves the supplied files into a temporary directory.
    
2.  Path checks keep the files inside that directory. Both `main.wdl` and `WDL.py` pass because neither path escapes it.
    
3.  `python -m WDL` asks Python to locate and start a module named `WDL`. The CWL path makes the same mistake with `python -m cwltool --validate`.
    
4.  In the affected launch mode, Python searches the working directory before the installed packages. It finds the attacker's `WDL.py` at the bundle root and executes its top-level code instead of starting the installed WDL validator.
    
5.  The payload can read files, invoke native commands, or use credentials available to the process. Its output is then captured in the normal MCP tool response.
    

This behavior is deterministic. The bundle's bioinformatics workflow never reaches execution, and the exploit does not depend on a timing race or path traversal. Path confinement limited where the bundle files were written, but it still left that untrusted directory on Python's module search path.

![Three stages of CVE-2026-142134: malicious workflow bundle, AWS HealthOmics MCP linting, code execution](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a7f02b78d039972.png)

### Proof of concept: Replaying a stolen AWS session

## What an attacker reaches through the MCP server process

An attacker who can supply a workflow bundle can gain arbitrary Python execution when a user or agent lints it. The payload inherits the MCP server process’ access to source code, configuration, tokens, local files, and AWS credentials. The effective cloud reach depends on the IAM policy attached to those credentials and on any outer sandbox around the MCP server.

The request requires a victim to lint the crafted content directly or through an agent following instructions it reads. In versions 0.1.1 through 0.1.8, the affected lint tools were also available over network transports.

The affected security boundary is the open source MCP package that customers run. The managed HealthOmics service is outside the scope of this CVE.

## How to fix CVE-2026-142134

Upgrade to `awslabs.aws-healthomics-mcp-server` 0.1.10 or later. If you cannot upgrade immediately, [AWS recommends](https://aws.amazon.com/security/security-bulletins/2026-208-aws/):

1.  Set `PYTHONSAFEPATH=1` in the MCP server's environment. Requires Python 3.11 or later. This stops Python from importing modules from the working directory.
    
2.  Accept workflow bundles only from trusted sources.
    
3.  Disable the `LintAHOWorkflowDefinition` and `LintAHOWorkflowBundle` tools, or require per-tool approval in your MCP client.
    

For existing deployments, check supplied bundle roots for:

\- `WDL.py`

\- `cwltool.py`

\- Directories named `WDL` or `cwltool`

Defenders should investigate unexpected Python activity from the MCP server's workflow-linting temporary directories, particularly around `python -m WDL` and `python -m cwltool`. Process monitoring can support triage. Upgrading remains the reliable fix because malicious module code can run without launching a child process.

## Hunting for CVE-2026-142134 exploitation with ES|QL

This ES|QL query correlates the file-to-linter handoff and covers the equivalent WDL and CWL module names:

## References

The following were referenced throughout the above research:

-   [https://github.com/awslabs/mcp/security/advisories/GHSA-4h8f-6284-fpxp](https://github.com/awslabs/mcp/security/advisories/GHSA-4h8f-6284-fpxp)
    
-   [https://aws.amazon.com/security/security-bulletins/2026-208-aws/](https://aws.amazon.com/security/security-bulletins/2026-208-aws/)
    
-   [https://www.cve.org/cverecord?id=CVE-2026-15415](https://www.cve.org/cverecord?id=CVE-2026-15415)
    
-   [https://docs.aws.amazon.com/omics/latest/dev/what-is-healthomics.html](https://docs.aws.amazon.com/omics/latest/dev/what-is-healthomics.html)
    

## About Elastic Security Labs

Elastic Security Labs is the threat intelligence branch of Elastic Security dedicated to creating positive change in the threat landscape. Elastic Security Labs provides publicly available research on emerging threats, with an analysis of strategic, operational, and tactical adversary objectives, and then integrates that research with the built-in detection and response capabilities of Elastic Security.

Follow Elastic Security Labs on X (formerly Twitter) @elasticseclabs, and check out [our research](http://www.elastic.co/security-labs/).
