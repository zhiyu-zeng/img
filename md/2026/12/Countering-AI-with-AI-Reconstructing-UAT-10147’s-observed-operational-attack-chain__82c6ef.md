---
title: "Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain"
source: https://blog.talosintelligence.com/countering-ai-with-ai-reconstructing-uat-10147s-observed-operational-attack-chain/
source_host: blog.talosintelligence.com
clip_date: 2026-12-06T05:01:16+08:00
trace_id: ad3a9823-8396-4cfe-8973-7859b312c68b
content_hash: 415e06a1def1fc4b19a2e261a339cd4cedc56b17b7160e73c3074e900bcecb52
status: synced
tags:
  - 漏洞分析
  - AI应用
series: null
feed_source: Cisco Talos
ai_summary: Cisco Talos 通过 LLM 辅助取证还原了 UAT-10147 暴露的 C2 服务器，结论是 AI 主要放大了侦察与规模化漏洞测试，真正的入侵成功仍集中在有可靠利用路径的 n-day 漏洞上。
ai_summary_style: key-points
images_status:
  total: 29
  succeeded: 29
  failed_urls: []
notion_page_id: 42d75244-d011-8176-964b-d52886f5c719
ioc:
  cves:
    - CVE-2019-15107
    - CVE-2020-25213
    - CVE-2022-0824
    - CVE-2023-21554
    - CVE-2023-32243
    - CVE-2023-3460
    - CVE-2023-6063
    - CVE-2023-6553
    - CVE-2024-10924
    - CVE-2024-27956
    - CVE-2024-28000
    - CVE-2024-44000
    - CVE-2024-4577
    - CVE-2024-51567
    - CVE-2024-5932
    - CVE-2026-41940
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Cisco Talos 通过 LLM 辅助取证还原了 UAT-10147 暴露的 C2 服务器，结论是 AI 主要放大了侦察与规模化漏洞测试，真正的入侵成功仍集中在有可靠利用路径的 n-day 漏洞上。
> 
> - **数据规模：** 共分析 6,360 个文件（约 15GB），其中 209 个有强 AI 生成迹象；目标清单涉及 656,857 个全球联网系统，高关注目标 20,427 个，扫描重心在亚太（中国、越南、马来西亚、台湾、日本、巴基斯坦、印度、澳大利亚）。
> - **取证方法：** 先用确定性预处理（哈希、时间戳归一化、IOC 去重、脚本与日志关联）把 15GB 压缩成约 1MB 结构化摘要，再交给 LLM 做描述性与诊断性分析；预测性与处方性结论（意图、归因、修复优先级）仍需人工复核，原始文件才是验证基准。
> - **AI 溯源分级：** 代码中残留提示词或模型式解释、会话日志属高强度证据；快速迭代和重复脚手架为中等；纯词法/语法特征（token 分布、AST 规整度）在真实犯罪代码中易被人工改写破坏，不足以单独作为结论。
> - **规模化利用效果：** CyberPanel CVE-2024-51567 测试 13,028 个 IP 仅 24 台确认命令执行；PHP-CGI CVE-2024-4577 抽样 200,000 条（源 486,677 条）仅 18 台返回 php_uname() 结果；cPanel/WHM CVE-2026-41940 靠 AI 改造 POC 成四阶段链，从 31,639 个端点中确认 11 台、后续 8 台。
> - **典型深链：** 越南政府 ArcGIS 服务器经 Nmap 侦察后，15 分钟内连发 4 个 Python 脚本（面扫描→Zip Slip 上传→下载 150+ 文件 Service Definition 泄露用户名/路径/地理数据→用泄露情报做密码喷洒与 FeatureServer SSRF）；RSA-512 分解耗时近十天，最终因 siever 缺少执行权限及核心进程 exit code -9 中断，未产出任何私钥。

-   Cisco Talos analyzed 6,360 files from an exposed UAT-10147 server. The files included target lists, exploit scripts, password dictionaries, execution logs, and web shells.
-   The data included target lists and scanning activity associated with more than 650,000 internet-facing systems worldwide, with much of the activity focused on the Asia-Pacific region. The logs documented extensive scanning, but evidence of successful compromise and persistence was more limited.
-   Talos reconstructed an operation against a Vietnamese government server, tracing the actor’s reconnaissance, credential attacks, and attempts to exploit web applications and.
-   We used scripts to organize about 15GB of data, then used a forensic workflow in combination with large language models (LLMs) to help correlate the results and allow researchers to check the findings against the original files and logs.
-   We also present a real-world case showing the limits of AI-assisted attacks and how the threat actor used AI to support multi-stage intrusion attempts and large-scale scanning.

* * *

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e3cd0532a3f8c5e4.jpg)

In August 2026, Cisco Talos reported on [UAT-10147](https://blog.talosintelligence.com/uat-10147-chinese-speaking-adversary-integrates-agentic-ai-into-post-compromise-operations/) ’s use of AI-assisted tools against web servers. This follow-up examines files from the actor’s exposed server to reconstruct how the group selected targets, tested exploits, and changed its approach. The files document successful actions alongside attempts for which we found no confirmed result. The exposed server stored reconnaissance lists, exploit scripts, public proofs-of-concept, password dictionaries, execution logs, packet captures, web shells, and privilege escalation tools.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a222884c5ad0a4a9.png)

Figure 1. Open directory command-and-control (C2) infrastructure.

The extensive historical logs and files allowed us to reconstruct the UAT-10147’s timeline across each phase of its operations. To analyze this large, open directory C2 infrastructure efficiently, we used LLMs to support the forensic process. We assessed the provenance of 6,360 files and identified more than 200 with strong indications of AI-assisted creation; the remaining files displayed mixed, inconclusive, or potentially AI-assisted characteristics.

|     |     |
| --- | --- |
| Category | Count/Scope |
| Total files | 6,360 |
| AI-assessed created files | 209 |
| Total network targets | 656,857 |
| UAT-10147 h igh-interest targets | 20,427 |

LLMs helped us summarize scripts, link tools to their output logs, and build timelines. Researchers then checked those links against the original evidence. This post focuses on the clearest examples such as large-scale vulnerability testing, WordPress intrusion attempts, an ArcGIS operation, and an unsuccessful RSA key recovery attempt. Given the large volume of files and exploit code, this blog focuses only on the highest-confidence, highest-value attack chains and their most significant findings.

## Forensic analysis of artifacts with LLM agent

Talos analyzed the exposed directory using a hybrid workflow that combined deterministic forensic extraction with AI-assisted semantic analysis and applied the [methodology proposed](https://sol.sbc.org.br/index.php/sbbd/article/view/30700) by researchers at Universidade Federal de Campina Grande to help us automate data analysis. We divided the investigation into descriptive, diagnostic, predictive, and prescriptive tasks of increasing complexity. Before submitting evidence to the LLM, we used deterministic preprocessing to inventory files, calculate hashes, normalize timestamps, deduplicate network indicators, identify proof-of-concept script to output logs relationships, and separate confirmed events from scanner-generated claims. These steps produced a structured summary of about 1MB from roughly 15GB of source data. The summary guided the LLM analysis and the original files remained the reference for validation.

The LLM performed particularly well on descriptive and diagnostic tasks, including summarizing attack coverage, correlating scripts with execution logs, reconstructing timelines, and explaining failures such as unsuccessful authentication, missing callbacks, and incomplete RSA factorization. Predictive and prescriptive conclusions (including assessments of the actor’s intent, probable next actions, AI-assisted authorship, and remediation priorities) required substantially greater human review because they introduced a higher risk of unsupported inference. Following the paper evaluation model, we executed the generated analysis code separately, and assessed each output as correct, incorrect, warning producing, or interrupted. The application demonstrates that an LLM-based workflow can make a large and heterogeneous cybercrime investigation more manageable and reproducible, but its principal benefit lies in accelerating structured description and evidence-based diagnosis, not in replacing forensic validation or independently establishing compromise and attribution.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8c8151a2e73f7478.jpg)

Figure 2. Data analyst open directory workflow.

### AI-assisted authorship assessment

The following is Talos' assessment strategy for indicators of AI-generated or AI-assisted code. It distinguishes direct provenance evidence from indirect code-level indicators. Prior academic studies, including [Bukhari et al. (2023),](https://ldklab.github.io/assets/papers/scored23-aicode.pdf) [Li et al. (2023),](https://arxiv.org/pdf/2306.14397) [Xu et al. (2024)](https://kui-liu.github.io/papers/2024-xu-distinguishing.pdf), and [Nirob et al. (2026)](https://arxiv.org/pdf/2601.19264), on automated program comprehension have explored multiple complementary methodologies to differentiate machine synthesized code from human authored implementations under controlled laboratory conditions:

-   Lexical and syntactic indicators: Token frequency analysis, n-gram distributions, rigid indentation uniformity, and an overreliance on textbook variable naming conventions (e.g., highly descriptive, camel case, or snake case identifiers where a human threat actor would typically use concise or obfuscated abbreviations).
-   Syntactic and structural patterns: Abstract Syntax Trees (AST) parsing representations designed to identify structural over regularity, standard algorithmic boilerplate, and predictable module-level organization characteristic of instruction-tuned LLMs.

While these linguistic and structural metrics provide valuable statistical signals in the synthetic evaluation of benchmarks, their utility degrades rapidly when applied to live cybercrime operations. Our empirical analysis highlights three critical limitations:

1.  Lack of generalization across contexts: Probabilistic classifiers frequently misclassify code when exposed to diverse programming languages, modern language features, specialized exploit libraries, or proprietary domain-specific logic.
2.  Fails under human refactoring: Adversaries rarely deploy raw LLM outputs without modification. Even minimal human involvement (e.g., renaming variables, stripping comments, restructuring execution loops, or integrating generated snippets into legacy codebases) drastically alter token distributions and invalidates AST-based anomaly scores.
3.  High sensitivity to prompt variations: [Commercial and open-source AI code detectors](https://arxiv.org/pdf/2401.03676) have high variance and error rates when subjected to minor prompt perturbations or non-standard system instructions, making them insufficient as conclusive, standalone forensic proof.

We assessed possible AI assistance in the tools using a provenance-first evidence hierarchy. Rather than evaluating isolated code fragments out of context, this approach synthesizes multi-turn prompt logs, active LLM session tokens, precise filesystem timestamps, and fine-grained differential code edits into a unified developmental timeline.

We grouped the observed indicators into the evidence tiers below. These tiers express the strength of evidence for AI assistance.

|     |     |     |
| --- | --- | --- |
| Indicator | Description | Evidence strength |
|     | Residual prompts or model-like explanations in the code | High |
| Model outputs or conversation logs | Can directly link the tools to the LLM | High |
| Rapid script iteration and repeated code scaffolding | Indicates automated generation or modification | Medium |
|     | May originate from AI, but cannot serve as conclusive evidence on its own | Low |

The findings that follow result from our combined forensic and LLM-assisted methodology. By correlating file metadata, timestamps, target lists, Python scripts, retained logs, and artifacts, we reconstructed UAT-10147’s activity as an operational sequence rather than a collection of isolated tools. This analysis revealed a progression from Asia Pacific (APJC), internet-scale service discovery to more selective testing of known vulnerabilities and specific platforms. It also traced separate WordPress campaigns and a multi-phase operation against a Vietnamese government server. The following sections present these connected findings and show how earlier reconnaissance shaped subsequent attack attempts.

## Internet-scale vulnerability exploitation

Analysis of the logs reveals two distinct patterns in UAT-10147’s operations. Broad exposure discovery and opportunistic exploitation campaigns achieved extensive coverage but produced relatively few verified compromises. By contrast, campaigns targeting recently disclosed n-day vulnerabilities resulted in a substantially higher proportion of code execution and post exploitation activity. These findings suggest that an LLM primarily expanded the actor’s capacity to identify and test targets at scale, while successful intrusions remained concentrated around well-understood vulnerabilities with reliable exploitation paths. However, these results do not establish a general limit on LLM capabilities because their effectiveness across other stages of the attack chain may depend on the attacker’s expertise and the quality of the offensive capabilities integrated into the workflow.

UAT-10147's targeting strategy relies on a broad web exploitation surface, and actively seeking vulnerabilities across diverse environments. The tools covered products including WordPress, ThinkPHP, Redis, Webmin, CyberPanel and cPanel, and WHM. While the data we observed indicates the deployment of global mass scanning utilities, UAT-10147 maintains highly strategic objectives for infiltrating public-facing web servers. In addition, the threat actor also uses Shodan to identify servers affected by known n-day vulnerabilities, prioritize specific regions or IP ranges, and conduct automated exploitation. For instance, the threat actor leverages automated scanners for specific vulnerabilities such as the [CVE-2019-15107](https://nvd.nist.gov/vuln/detail/cve-2019-15107) and [CVE-2022-0824](https://nvd.nist.gov/vuln/detail/cve-2022-0824) to indiscriminately identify vulnerable infrastructure worldwide while simultaneously pursuing focused operational goals.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/30c6524184d73b92.png)

Figure 3. Global mass scanning utilities.

UAT-10147 executes extensive mass scanning operations geographically concentrated in the APJC region, with a notable focus on China, Vietnam, Malaysia, Taiwan, Japan, Pakistan, India, Australia, and the broader Southeast Asian region.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f7d6b2a270747750.png)

Figure 4. Mass scanning hundreds of Chinese hosting servers.

### Broad exposure scanning and opportunistic exploitation with limited confirmed outcomes

This campaign covered legacy ThinkPHP and Drupal RCE flaws, exposing environment files and Git repositories, Spring Boot Actuator endpoints, unauthenticated Redis instances, Remote Desktop Protocol (RDP) password guessing, Log4j testing, SMB credential capture infrastructure, SMTP based password reset interception, and the historical PHPStudy backdoor. The threat actor obtained convincing code execution responses from a limited subset of ThinkPHP and Drupal systems and collected sensitive configuration or source code information from exposed web resources, while unauthenticated Redis access was confirmed across a wider set of hosts without corresponding proof that subsequent web shell, SSH key, or scheduled task persistence succeeded.

The RDP password guessing was persistent but produced no verified credentials, and the Log4j, SMB, and SMTP artifacts mainly demonstrated prepared listeners and exploitation intent rather than successful callbacks, captured hashes, intercepted messages, or account takeover. Likewise, the PHPStudy operation reached a geographically broad pool of systems and identified exposed PHP diagnostic pages, but did not confirm execution through the targeted backdoor.

Overall, AI appears to have increased the actor’s operational breadth and speed, allowing one attacker to probe many unrelated technologies and continually regenerate tooling. Our observations suggest that AI-assisted attacks may be particularly effective in supporting reconnaissance, exposure discovery, and information collection through large scale scanning and service exploitation. By contrast, their success in achieving authenticated access, establishing persistence, or fully compromising systems remains limited.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2922019b954aa43f.jpg)

Figure 5. Observed discovery vs. verified compromise.

### Focused n-day exploitation with more actionable outcomes

[**CVE-2024-51567**](https://nvd.nist.gov/vuln/detail/CVE-2024-51567) **(CyberPanel)**

The actor used cyberpanel_exploit.py to test CVE-2024-51567 against 13,028 IP addresses from a [Masscan](https://hackviser.com/tactics/tools/masscan) list with TCP port 8090 open. The script identified candidate CyberPanel installations, retrieved CSRF tokens, and sent command injection payloads in HTTP PUT requests. It also tried POST requests and requests without a token. Finally, the script tested 13,028 endpoints and verified command execution on 24 hosts.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/56b0dbc9b38cefd1.png)

Figure 6. CyberPanel CVE-2024-51567 exploit record.

[**CVE-2024-4577**](https://nvd.nist.gov/vuln/detail/CVE-2024-4577) **(PHP-CGI argument injection)**

The actor used “php_cgi_scan.py” to test 200,000 records selected from 486,677 Masscan results associated with a Chinese hosting provider. All listed systems had TCP port 80 open. The script targeted CVE-2024-4577 in Windows PHP-CGI deployments, using a soft hyphen to inject PHP options and submit a payload in the request body. It tested multiple HTTP and HTTPS paths with 100 concurrent workers. The output file, “php_cgi_output.txt”, recorded 18 systems that returned a randomized marker and php_uname() output, supporting successful PHP code execution.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1b8fc0a479ff792d.png)

Figure 7. PHP-CGI argument injection CVE-2024-4577, AI-generated hallmark.

[**CVE-2026-41940**](https://nvd.nist.gov/vuln/detail/CVE-2026-41940) **(cPanel and WHM authentication bypass)**

UAT-10147 downloaded a recently active exploit from [GitHub](https://github.com/Sachinart/CVE-2026-41940-cpanel-0day) and used AI to modify the proof-of-concept script for mass scanning and assembling a four-stage exploit chain. The modified exploit established a pre-authentication session, attempted to inject privileged attributes into the session data, propagated those attributes to the session cache, and then used the resulting session token to access the protected WHM “/json-api/version” endpoint. Talos also identified multiple execution logs generated by the threat actor during different phases of the operation. These logs cover distinct target sets and post-experiment activities. Collectively, the evidence indicates a structured operational workflow: broad scanning, follow up scanning, targeting specific network segments, and iterative testing and exploitation.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4acb99376e496871.png)

Figure 8. Multiple scan output log files.

We used the output logs to confirm the exploit success confirmation and victimology. The output logs are different. An initial scan run tested 930 unique WHM endpoints with 30 concurrent workers and completed without a positive result. This is likely a satisfaction for the exploit code and its four stages of attack chain. The threat actor subsequently expanded to much larger target populations.

The first mass exploitation log originated from a list of 31,639 unique endpoints and preserved 7,299 unique exploit starts before the recording ended. Eleven endpoints passed the tool's Stage 4 test, each returning HTTP 200 and a response containing a version property from the protected WHM API and a separate retry log recorded 50 completed runs against the same 11 host set and producing 550 exploit executions.

The second mass exploitation log performed a 24,527 host from remaining hosts from the same list and preserved another 2,951 starts. It recorded eight additional confirmations then transitioned from broad discovery to focused exploitation. The actor generated 2,040 address targets set by expanding eight contiguous “/24” networks and including “.1” through “.255” from each network. A command action runs preserved activity against 646 of those addresses and reconfirmed six endpoints are able to be exploited for remote command execution and unauthorized password changing actions.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/28d6373dc48abda1.jpg)

Figure 9. Exploit output log files.

### Targeted WordPress intrusion attempts: Credential and n-day attacks

**Targeting Japanese e-commerce WordPress site**

Talos observed UAT-10147 using multiple n-day exploits or AI-driven Python scripts to massively target WordPress in Asia. First, they focused on attacks against Japanese e-commerce sites running WordPress. Rather than relying on one vulnerability, the threat actor moved through several access strategies such as password guessing, XML-RPC multiple call abuse, WAF evasion attempts, REST API authorization testing, WordPress Pingback SSRF, administrative endpoint discovery, and unauthenticated upload experiments.

The threat actor initially attacked the public storefront over HTTPS. After repeated rate limiting and HTTP 406 responses, the activity shifted toward a separate CMS backend hostname accessed directly over HTTP. Subsequent scripts treated the backend as an alternate route to the same WordPress environment and tested whether it exposed weaker controls than the public site.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c9407b6cb06487e7.jpg)

Figure 10. Two stages in the threat actor's workflow.

**Targeting Vietnamese WordPress site**

In a separate attack, UAT-10147 targeted numerous WordPress domains, with a particular focus on Vietnamese websites, by exploiting known n-day vulnerabilities. The observed exploits are detailed below. The threat actor used ”exploit_lscache.py” and “exploit_noauth.py” to identify and compromise vulnerable sites. The workflow began with the actor using RapidDNS to enumerate domains hosted on a single IP address. These discovered domains were then added to a list of hardcoded target domains. Subsequently, the actor assessed each site for exploitable vulnerabilities to identify opportunities for uploading web shells. Its workflow began with a set of hardcoded target domains.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dad42a0843dcc033.png)

Figure 11. “Exploit_lscache.py” script and target list.

The actor’s Python scripts used public plugin “readme.txt” files and selected WordPress paths as a reconnaissance check list to determine whether the targeted WordPress sites were potentially affected by any of the 12 vulnerabilities covered by the scripts. For five of the listed CVEs, the scripts also contained follow-on exploitation attempts targeting administrative access, file uploading, code execution, and SQL injection. The table below distinguishes the initial checks from the vulnerabilities for which the scripts included attack logic.

|     |     |     |
| --- | --- | --- |
| Reconnaissance item | CVE | Follow-on exploit |
| LiteSpeed Cache Role Simulation | [CVE-2024-28000,](https://nvd.nist.gov/vuln/detail/CVE-2024-28000) LiteSpeed Cache ≤6.3.0.1 | Yes |
| Really Simple Security 2FA authentication bypass | [CVE-2024-10924,](https://nvd.nist.gov/vuln/detail/CVE-2024-10924) versions 9.0.0–9.1.1.1 | Yes |
| Starter Templates | No CVE mapped in this analysis | Not observed |
| GiveWP PHP object injection | [CVE-2024-5932,](https://nvd.nist.gov/vuln/detail/CVE-2024-5932) GiveWP ≤3.14.1 | Not observed |
| Elementor Pro authentication bypass | No CVE mapped in this analysis | Not observed |
| Ultimate Member privilege escalation | [CVE-2023-3460,](https://nvd.nist.gov/vuln/detail/CVE-2023-3460) Ultimate Member <2.6.7, intended mapping only | Not observed |
| Open WordPress registration | Configuration or exposure check | Not observed |
| Accessible WordPress cron | Exposure check | Not observed |
| LiteSpeed debug-log exposure | [CVE-2024-44000,](https://nvd.nist.gov/vuln/detail/CVE-2024-44000) LiteSpeed Cache <6.5.0.1 | Not observed |
| Backup Migration unauthenticated RCE | [CVE-2023-6553,](https://nvd.nist.gov/vuln/detail/CVE-2023-6553) Backup Migration ≤1.3.7 | Yes |
| Essential Addons for Elementor privilege escalation | [CVE-2023-32243,](https://nvd.nist.gov/vuln/detail/cve-2023-32243) versions < 5.7.2 | Not observed |
| WP Automatic SQL injection | [CVE-2024-27956,](https://nvd.nist.gov/vuln/detail/CVE-2024-27956) WP Automatic ≤3.92.0 | Not observed |
| WP Unauthenticated file upload or RCE | [CVE-2020-25213,](https://nvd.nist.gov/vuln/detail/CVE-2020-25213) versions <6.9 | Yes |
| WP Unauthenticated SQL injection | [CVE-2023-6063,](https://nvd.nist.gov/vuln/detail/CVE-2023-6063) versions <1.2.2 | Yes |

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/18c9a142afc0ebf6.png)

Figure 12. LiteSpeed Cache vulnerability check.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9b08e83c14927441.png)

Figure 13. CVE-2023-6063 SQL injection exploit code.

### Vietnam government host with deep attack chain

Talos observed the threat actor executing a structured, multi-phase attack against the aforementioned Vietnamese government server. The targeted system hosted ArcGIS Server, Esri’s software for delivering geographic information system (GIS) resources over the web. ArcGIS Server enables organizations to publish maps, geographic datasets, and spatial analysis tools as services that users can access through web applications, desktop software, and mobile devices. It can operate independently or integrate with an ArcGIS Enterprise portal to support the sharing and management of geospatial content.

The operation commenced with targeted reconnaissance. The first phase is the threat actor mapping the external attack surface using a comprehensive Nmap scan, which revealed open ports for IIS (80 and 443), MSMQ (1801), RPC (2103/2105/2107), and a relocated RDP service (33899).

The following provides a timeline summary of the four-stage intrusion process targeting the ArcGIS platform.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2b1e03fd8595cea1.jpg)

Figure 14. Timeline for UAT-10147 targeting ArcGIS platform.

Leveraging this reconnaissance data to identify exploitable services, UAT-10147 cloned a public proof of concept targeting MSMQ QueueJumper for [CVE-2023-21554](https://nvd.nist.gov/vuln/detail/CVE-2023-21554) and modified the target IP address. Notably, artifacts indicate with high confidence that an LLM was used to interpret the proof of concept and assist in producing the Python scripts, ultimately transmitting three weaponized binary packets to the MSMQ service on TCP port 1801. Following this exploitation attempt, the actor initiated a targeted RDP brute force campaign driven by a custom generated password dictionary. In parallel, Talos observed the threat actor deploying an SMB capture server designed to intercept NTLM hashes from SSRF triggered connections. However, because this specific attack vector failed to successfully compromise the target server, UAT-10147 ultimately abandoned this operational path.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bf65f08bb61d6a89.png)

Figure 15. One of the operational Python scripts.

In the second phase of the campaign, UAT-10147 systematically targeted the victim's web interface infrastructure, specifically focusing on the exam, management, and main entry portals. Recognizing that these interfaces relied on disparate underlying web applications, the threat actor deployed highly tailored attack vectors to achieve compromise or remote shell access:

-   Exam Portal: The actor executed a targeted brute force attack against the OAuth2 “/api/oauth/token endpoint”, iterating through 22 organization specific passwords across four administrative accounts. Notably, they utilized AI to dynamically generate 13 distinct rate limiting strategies designed to bypass existing CAPTCHA mechanisms.
-   Management API Portal: UAT-10147 launched a sophisticated barrage of application layer attacks against this interface. Observed tactics, techniques, and procedures (TTPs) included the evaluation covered several JWT related attacks, including brute forcing testing of 800 candidate secrets against HS256 tokens and signature forgery using the “alg:none” header. It also included SMTP configuration hijacking to intercept password reset tokens and mass assignment attempts to inject “Roles=\['Admin'\]”. Finally, the evaluation included MSSQL xp_cmdshell injections, Newtonsoft.Json TypeNameHandling deserialization attacks, and XML External Entity(XXE) attacks targeting local file disclosure, such as access to “file\[:\]///c\[:\]/windows/win\[.\]ini”.
-   Main Entry Portal: To compromise the primary interface, the actor conducted static analysis of Angular bundles to uncover hardcoded secrets and extracted source maps to recover the underlying TypeScript source code. Following this client-side reconnaissance, they attempted to establish persistent server access by uploading an ASPX web shell via the “/api/file/UploadFile” endpoint.

In the third phase of the attack, the threat actor shifted their focus to the ArcGIS platform. By analyzing file creation times, file names, and script behaviors, we successfully mapped out this AI-assisted attack chain. Forensic evidence from the intrusion window reveals a rapid sequence of events. Four related Python scripts were created or deployed within 15 minutes. The timing, structural similarities, and rapid target specific modifications are consistent with automation or AI-assisted development, although timing evidence alone cannot establish AI involvement.

The first surveyed Portal and Server, the second concentrated on an apparently permissive FeatureServer upload endpoint, the third downloaded two Service Definition packages while testing ways to process uploaded archives, and the fourth reused intelligence exposed by those packages to target named users, workstations, and administrative functions.

**Stage 1: Mapping the ArcGIS attack surface (arcgis_attack.py)**

The script “arcgis_attack.py” is the broadest of the four programs and, based on the file name, we have high confidence this is the first stage attack file. It disables TLS certificate verification and wraps requests with a browser like “User-Agent”. The main routine executes administrative credential checks, Portal content reconnaissance, Services Directory enumeration, account lockout checks, PrintingTools SSRF probes, direct file access tests, Zip Slip uploads, and a collection of additional Portal, DataStore, proxy, and FeatureServer requests.

The code reflects the discovery of the first workflow. Portal sharing APIs are used to enumerate users and content, while Server REST endpoints reveal services and folders. Default or organization of themed credentials are tested against ArcGIS token interfaces. The direct access module requests configuration and directory paths that might disclose internal server state. The other module expands into PublishingTools, DataStore ports, proxy behavior, Portal content uploads, and FeatureServer administration.

The most technically coherent test in this stage targets the PrintingTools geoprocessing service. ArcGIS PrintingTools accepts Web Map JSON and may retrieve the operational layers and basemaps referenced in that document before rendering an image. The script replaces legitimate layer URLs with three paths on ATTACKER_CALLBACK_HOST, then submits the same basic payload through both synchronous execute and asynchronous “submitJob” interfaces. A separate payload references the server's loopback ArcGIS REST interface, testing whether the print worker can cross the public to internal trust boundary.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5d00f097604b1561.png)

Figure 16. PrintingTools SSRF payload code.

**Stage 2: Concentrating on one hosted feature service (arcgis_zipslip_deep.py)**

The second Python script, “arcgis_zipslip_deep.py”, was created three minutes and 14 seconds later and narrows the vulnerability disclosure to:

```
/server/rest/services/Hosted/[Marked]/FeatureServer
```

The program first uploads a benign marker archive and non-ZIP files to determine accepted formats and collect an ArcGIS upload itemID. It then generates 15 traversal variants aimed at likely Windows and ArcGIS locations, including IIS wwwroot, Tomcat web applications, arcgisoutput, arcgisjobs, arcgiscache, arcgissystem, and temporary directories. Every embedded ASPX or JSP file returns to a unique runtime marker. After uploading, the script requests nine candidate public paths and classifies a web shell only if the marker is present in the response.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8fcdab2f148779b5.png)

Figure 17. Zip Slip upload function.

The remainder of the script broadens around the same service. First, it checks service administration methods exposed without authorization. Second, it lists ArcGIS services, Feature Service items, and owners to check any other additional GIS assets and users are available. It also probes common ArcGIS administration and data ports on GIS_BACKEND_IP to check any backing ArcGIS infrastructure directly reachable. Last but not least, it sends attacker URLs to importData and analyze in order to check the portal to retrieve a remote source or process supplied spatial content.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/002901354c9c9f2c.png)

Figure 18. Checking service administration methods.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d22c2b611417ccd5.png)

Figure 19. Lists ArcGIS services.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e0f5af528f0db26b.png)

Figure 20. DataStore direct access.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f1debfbe4343392c.png)

Figure 21. Content importing and using it.

**Stage 3: Confirmed package acquisition amid unconfirmed exploitation (arcgis_phase3.py)**

The third Python script combines nine independent probes. Although they run sequentially, they are not a fully connected exploit chain. A token returned by the credential routine is not passed to later functions,OAuth results are not reused by PublishingTools, and downloaded ArcGIS Service Definition (SD) packages are not programmatically parsed into Stage 4 inputs. The threat actor appears to have reviewed the output manually and created the next script from the findings.

The first function targets two known Portal items. For each item, the script retrieves Portal metadata, requests “/content/items/{itemID}/data”, writes any HTTP 200 response larger than 100 bytes to “/tmp/sd\_<prefix>.sd”, and then requests the item's thumbnail, metadata, and iteminfo.xml. The two files were created 15 and 21 seconds after the script timestamp, with filenames matching the hardcoded item identifiers.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/752bf3dea5cac4af.png)

Figure 22. Service Definition acquisition.

The larger SD archive contains over 150 individual files. Forensic analysis of a separately extracted directory containing the extracted SD contents confirms that the attacker extracted this archive byte-for-byte, leaving only standard operating system metadata and directory indexes behind. This package exposed a wealth of sensitive internal information, which provided the attacker with valuable intelligence. The exposed data includes:

-   User and system details: Windows usernames, workstation names, and publisher information
-   Infrastructure data: Portal URLs, ArcGIS service metadata, and local file paths (including the user's ArcGIS Pro staging directory)
-   GIS assets: Geodatabase and feature class names, database schemas, map documents, and the actual GIS content

The second function uploads a minimal Shapefile ZIP. If ArcGIS returns an “itemID”, the program calls layer 0's applyEdits method to add a point and associate the upload with an existing parent object. The function then uploads a second archive containing data.txt and a traversal entry aimed at IIS wwwroot. It sends the returned item ID to four guessed processing operations: commit, register, publish, and addToDefinition.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e1049d787ec8bb6a.png)

Figure 23. Upload, then register chain.

The third function is a legacy interface enumeration. It will request the configured REST directory names arcgisoutput, arcgisjobs, arcgiscache, arcgissystem, and arcgisuploads, then test output directories associated with named services. This reconnaissance supports the earlier Zip Slip hypothesis by identifying potentially web-accessible landing locations.

The fourth function is named soap_exploitation() and retrieves the server WSDL, checks for GetServiceDescriptions, submits a basic SOAP call for that operation, and requests WSDL documents for three named services. There is no XXE, unsafe deserialization, or state changing SOAP payload in the routine.

The fifth and sixth functions are admin brute force, and OAuth and token manipulation. The credential routine performs low-delay password guessing against Server token endpoints using siteadmin, admin, arcgis, and publisher, with organization-themed and common passwords. The OAuth routine guesses common ArcGIS OAuth client IDs and supplies an attacker-controlled callback URL as the redirect destination, apparently testing whether Portal would accept an unauthorized redirect URI.

The final function requests “System/PublishingTools/GPServer” through raw, encoded, and double-encoded relative paths derived from the hosted FeatureServer URL, and also tests an empty token= parameter.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cbe50d760e499e4a.png)

Figure 24. PublishingTools exploit function.

**Stage 4: Applying intelligence from the SD package (arcgis_phase4.py)**

The fourth Python script shows that the threat actor converted package-derived intelligence into target specific hypotheses rather than continuing with a generic dictionary alone. The script adds “GIS_USER” and “PUBLISHER” to Server and Portal password spraying lists, alongside organization themed, service themed and publisher account patterns. Password candidates combine organization names, publication years, account names, and common defaults.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/90a5cc32e6cc4771.png)

Figure 25. Credential brute force with new usernames and password.

We also observed the threat actor actively weaponizing the intelligence gathered from the SD files. Using the extracted usernames and enumerated passwords, the attacker attempted to reset account passwords and upload attachments to the system. Beyond credential abuse, the scripts aggressively probed the environment for further weaknesses. Specifically, the tools were designed to test multiple attack vectors, including known n-day exploits, internal access exploits, and FeatureServer Data URL SSRF attacks.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c4f72fd18dc75be3.png)

Figure 26. Stage 4 main function.

## RSA-512 factorization and key recovery attempt

Talos also observed UAT-10147 attempting to recover a private key in this campaign. The factorization artifacts indicate a deliberate effort to derive the private key associated with a 512-bit RSA public modulus, rather than an unrelated collection of mathematical tools. The workflow progressed from a custom Python pre-testing script to established factorization software, culminating in a long-running CADO-NFS General Number Field Sieve (GNFS) operation. The objective was clear:

-   “factor_rsa.py” defines the same modulus with public exponent e=65537, and on success it would compute p, q, phi(n), and the private exponent d.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c6a49fcfcfdcb58a.png)

Figure 27. A custom Python pre-testing script “factor_rsa.py”.

Forensic evidence points to a unified, escalating attack chain. Key indicators include the consistent use of the same decimal or hexadecimal modulus across all major tools, alongside tightly correlated execution timestamps. Notably, the automated progression was interrupted when the YAFU tool failed due to the siever binary lacking execute permissions. Together, these artifacts provide medium confidence that the threat actor is utilizing AI to automate this operational chain. The work chain is shown below.

RSA public parameters: n, e=65537

-   factor_rsa.py
    -   Custom Pollard p-1 and ECM-like pre-tests
    -   Success path computes p, q, phi(n), d
-   GMP-ECM
    -   P-1, P+1, and 100 ECM curves at high bounds
-   Msieve
    -   Quadratic sieve started from worktodo.ini
    -   1,917 relation records observed, incomplete
-   YAFU/GNFS
    -   Pretests and polynomial selection
    -   Stopped because the siever lacked execute permission
-   CADO-NFS
    -   Main GNFS effort with resumable database, parameter snapshot, and client logs

While the initial custom script serves as evidence of the threat actor's intent, it lacks the reliability of a mature factoring implementation. Its Pollard's $p-1$ stage 2 and Elliptic Curve Method (ECM)-like logic are suboptimal compared to established standards. To compensate for these deficiencies, the operator transitioned to GMP-ECM; however, execution of $P-1$, $P+1$, and 100 ECM curves concluded without successfully recovering a factor. Subsequent attempts utilizing Msieve yielded only a small, incomplete relation set, and the YAFU tool progressed to the General Number Field Sieve (GNFS) setup phase before terminating due to a missing execute bit on the gnfs-lasieve4I14e binary.

The core of the operation relied on CADO-NFS, which executed for nearly ten days and successfully reached the lattice sieving stage. However, the process failed to advance to the subsequent phases of filtering, merging, linear algebra, square root calculation, or factor recovery.

The exact point of failure is well documented: On May 9, 2026, at 02:31:21, the last lattice sieving subprocess (handling the $q$-range of 12,420,000 to 12,440,000) terminated with exit code “-9”, failing to generate the expected output file. This triggered a FileNotFoundError, leading to a local client crash and subsequent server shutdown. While exit code “-9” strongly indicates a SIGKILL signal, available forensic evidence is insufficient to determine whether this was triggered by the Out-Of-Memory (OOM) killer, manual intervention, or another operating system level mechanism.

![Countering AI with AI: Reconstructing UAT-10147’s observed operational attack chain](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f0d05d0ff0e3c16.png)

Figure 28. Factor recovery failure log.

From an impact perspective, all observed attack attempts were initiated by the threat actor through instructions to the LLM. None succeeded within the scope of the observed dataset; no prime factors, private exponents, private keys, forged signatures, or decrypted materials were recovered. Nevertheless, the residual artifacts including the CADO-NFS database, parameter snapshots, relation files, and client logs constitute a fully resumable attack state.

## Coverage

The following SNORT® rules (SIDs) detect and block this threat:

Snort2:

22063, 22064, 22097, 30790–30793, 50137, 51486–51489, 52123, 55778, 56200–56203, 57241–57246, 57872, 57906–57909, 57931, 57983, 58093, 58094, 58722–58744, 58801, 59298, 59299, 59388, 59416, 59925–59934, 59941, 59947, 59948, 60241, 60242, 60637–60642, 60670–60678, 61042, 61194, 61195, 61501, 61502, 61940, 61941, 62109, 62110, 62241, 62242, 62342, 62496–62501, 62506, 62507, 62623, 62629, 62640, 62834–62836, 62844, 62869–62871, 63403–63406, 63598, 63836, 63940, 63941, 64374, 66532.

Snort3:

22063, 22064, 22097, 30790–30793, 50137, 51486–51489, 52123, 55778, 56200–56203, 57241–57246, 57872, 57906–57909, 57931, 57983, 58093, 58094, 58801, 59298, 59299, 59388, 59416, 59925–59934, 59941, 59947, 59948, 60241, 60242, 60637–60642, 60670–60678, 61042, 61194, 61501, 61502, 61940, 61941, 62109, 62110, 62241, 62242, 62342, 62496, 62497, 62500, 62501, 62506, 62507, 62623, 62629, 62640, 62834–62836, 62844, 62869, 63598, 63836, 63940, 63941, 64374, 66532, 300055–300058, 300061, 300376–300378, 300724, 300803, 300903, 300904.
