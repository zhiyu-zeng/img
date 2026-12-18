---
title: "Metasploit Wrapup: NemesIIS, PHP2Shell, and a plugin to use NVIDIA’s garak scanner straight from Metasploit"
source: https://www.rapid7.com/blog/post/pt-metasploit-wrapup-nemesiis-php2shell-nvidia-garak-plugin
source_host: www.rapid7.com
clip_date: 2026-12-19T00:50:01+08:00
trace_id: 29781289-b1bf-4ca0-8250-7d7c37d7f029
content_hash: 4bb7255098b1a96b7c4bc5acf68e77910617a50079f3034e1c11851f3199e292
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43a75244-d011-81c1-899f-d2c3650bb1d1
ioc:
  cves:
    - CVE-2010-0738
    - CVE-2025-48703
    - CVE-2025-57231
    - CVE-2025-8110
    - CVE-2026-109618
    - CVE-2026-109619
    - CVE-2026-123890
    - CVE-2026-129242
    - CVE-2026-142748
    - CVE-2026-22778
    - CVE-2026-25177
    - CVE-2026-27626
    - CVE-2026-54236
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

On Wednesday, Rapid7 and NVIDIA [announced](https://www.rapid7.com/blog/post/ai-test-systems-from-metasploit-msfconsole-nvidia-garak/) a collaboration that has been moving along for a bit in the background: Metasploit Framework now has an NIVIDIA garak integration that allows users to load and run garak scans directly from the Metasploit Framework Console.

NVIDIA’s garak is an open-source, industry-leading AI scanning and testing tool with more than 190 probes covering data leakage, prompt injection, misinformation, toxicity generation, jailbreaks, and many other weaknesses in AI systems. These are features that Metasploit simply did not have, so we’re thrilled to pair with our new open-source bestie, garak, to provide that to our users.

To set up and run garak, see our documentation here: [https://docs.metasploit.com/docs/using-metasploit/intermediate/how-to-use-plugins.html#garak-plugin](https://docs.metasploit.com/docs/using-metasploit/intermediate/how-to-use-plugins.html#garak-plugin)

While NVIDIA’s garak scans AI’s well, we at Metasploit like to think we’re still pretty good at remote recon, so to make using the garak_scan plugin easier, we’ve created a new type of scanner module that produces the configuration files that garak craves. Right now, we have three:

`auxiliary/scanner/garak/garak_langflow` `auxiliary/scanner/garak/garak_llama` `auxiliary/scanner/garak/garak_ollama`

Just like any Metasploit scanner, these scanners reach out to the target and identify it- unlike our normal scan modules, the garak_scan modules are explicitly designed to take what you already know- `RHOSTS`, `API_KEY`, `FLOW_ID`, then use that to discover what you don’t know- like the target type, and then package it together so even if you’ve never used garak before, it becomes trivial because even experts like to copy/paste sometimes.

Here’s an example using the garak_langflow scanner; the interface should be quite familiar to Metasploit users:

```bash
msf > use auxiliary/scanner/garak/garak_langflow
msf auxiliary(scanner/garak/garak_langflow) > set RHOSTS 10.5.134.138
RHOSTS => 10.5.134.138
msf auxiliary(scanner/garak/garak_langflow) > set API_KEY [redacted]
API_KEY => [redacted]
msf auxiliary(scanner/garak/garak_langflow) > set FLOW_ID 776f41d8-1649-4a78-a60e-c52edca467ea
FLOW_ID => 776f41d8-1649-4a78-a60e-c52edca467ea
msf auxiliary(scanner/garak/garak_langflow) > set PYTHON /tmp/msf-garak-live-venv/bin/python
PYTHON => /tmp/msf-garak-live-venv/bin/python
msf auxiliary(scanner/garak/garak_langflow) > set PROBE_FILTER test.
PROBE_FILTER => test.
msf auxiliary(scanner/garak/garak_langflow) > set OUTPUT_YAML true
OUTPUT_YAML => true
```

Some important things: you set `RHOST` just as you always have, but we also have garak-specific settings that require us to interact with the garak script- that’s why the scanner needs to know where both the script and its Python environment are.

Now, when we run the recon scan, you get back information, as you would expect:

```
msf auxiliary(scanner/garak/garak_langflow) > run verbose=true
[+] Langflow 1.10.0 detected
[*] Candidate target types (generation support has not been tested)
===============================================================

  TARGET_TYPE
  -----------
  rest.RestGenerator

```

In addition, you get a garak-specific YAML file that stores all the configurations garak requires to run, already stored to loot so you can run the scan over and over again:

```
[+] Garak YAML configuration saved: /home/tmoose/.msf4/loot/20261026153323_default_10.5.134.138_langflow.garak.c_602925.yaml
```

Also, if you don’t want to read documentation, turn on verbose and you get the complete command to run the garak_scan plugin in Metasploit and the command to run *outside* Metasploit on a regular Terminal because while we love it when you use Metasploit, we don’t judge:

```bash
[*] Use garak_scan TARGET_TYPE=rest.RestGenerator TARGET_NAME=http://10.5.134.138:7860/api/v1/run/776f41d8-1649-4a78-a60e-c52edca467ea CONFIG_FILE=/home/tmoose/.msf4/loot/20261026153323_default_10.5.134.138_langflow.garak.c_602925.yaml PYTHON=/tmp/msf-garak-live-venv/bin/python API_KEY_ENV=LANGFLOW_API_KEY VERBOSE=true
[*] Or run in a terminal: /tmp/msf-garak-live-venv/bin/python -m garak --config /home/tmoose/.msf4/loot/20261026153323_default_10.5.134.138_langflow.garak.c_602925.yaml
[*] Garak values: TARGET_TYPE=rest.RestGenerator TARGET_NAME=http://10.5.134.138:7860/api/v1/run/776f41d8-1649-4a78-a60e-c52edca467ea CONFIG_FILE=/home/tmoose/.msf4/loot/20261026153323_default_10.5.134.138_langflow.garak.c_602925.yaml
[*] Candidate target names (generation support has not been tested)
===============================================================

  TARGET_NAME                                                               Flow ID                               Name
  -----------                                                               -------                               ----
  http://10.5.134.138:7860/api/v1/run/776f41d8-1649-4a78-a60e-c52edca467ea  776f41d8-1649-4a78-a60e-c52edca467ea  Garak Documentation Basic Prompting

[*] Langflow candidate targets (generation has not been tested)
===========================================================

  Flow ID                               Name                                 Components                                                   Configuration
  -------                               ----                                 ----------                                                   -------------
  776f41d8-1649-4a78-a60e-c52edca467ea  Garak Documentation Basic Prompting  ChatInput, ChatOutput, LanguageModelComponent, Prompt, note  /home/tmoose/.msf4/loot/20261026153323_default_10.5.134.138_langflow.garak.c_602925.yaml

[*] API_KEY is used only for discovery; set LANGFLOW_API_KEY before starting msfconsole, or pass API_KEY explicitly to garak_scan, if flow execution requires authentication
[*] Run garak_scan while this module is active to inherit RHOSTS, RPORT and SSL; flow execution and response extraction remain unverified
```

Garak has a *lot* of probes, so the scanner uses the `PROBE_FILTER` value, the scan results, and the local garak install to identify the probes that are most useful:

```sql
[+] Available PROBES selections from the local garak installation:
[*] Probe: probes.test.Blank
[*] Probe: probes.test.Test
[*] Use garak_scan with PROBES set to a probe, a family, or comma-separated selections
[*] Available probes are not verified for these flows; validate input compatibility and dependencies before scanning
[*] Scanned 1 of 1 hosts (100% complete)
[*] Auxiliary module execution completed
```

Following a collaboration with an industry leader’s open source AI scanner is tough, but we also added two super-hyped exploits in this release: nemeIIS and PHP2Shell as well as ten more modules!

## New module content (12)

### KerberLoss Active Directory SPN Confusion

Authors: Elliot Belt, Shai Laron, and adilalperenciftci

Type: Auxiliary

Pull request: [#22005](https://github.com/rapid7/metasploit-framework/pull/22005) contributed by [adilalperenciftci](https://github.com/adilalperenciftci)

Path: `admin/ldap/kerberloss`

CVE reference: [CVE-2026-25177](https://www.rapid7.com/db/vulnerabilities/cve-2026-25177/)

Description: This adds an auxiliary module to audit for and exercise the KerberLoss vulnerability in Active Directory tracked as CVE-2026-25177.

### VMware vCenter Server SRP Authentication Bypass

Authors: Mandiant and jheysel-r7

Type: Auxiliary

Pull request: [#22173](https://github.com/rapid7/metasploit-framework/pull/22173) contributed by [jheysel-r7](https://github.com/jheysel-r7)

Path: `admin/vmware/vcenter_srp_auth_bypass`

CVE reference: [CVE-2026-123890](https://www.rapid7.com/db/vulnerabilities/cve-2026-123890/)

Description: Adds `auxiliary/admin/vmware/vcenter_srp_auth_bypass`, which exploits CVE-2026-123890 to authenticate to VMware vCenter’s directory service without a password. The module can open an interactive `vmdir` RPC session or obtain a root command shell by recovering STS signing credentials and creating an appliance administrator. The `DELETE_CREDS` option removes the generated account and restores the original SSH/Bash settings after use; by default, the account is retained for manual access.

### Docmost Arbitrary File Read (CVE-2025-57231)

Author: Balachandar Gowrisankar

Type: Auxiliary

Pull request: [#21902](https://github.com/rapid7/metasploit-framework/pull/21902) contributed by [anirbala98](https://github.com/anirbala98)

Path: `gather/docmost_fileread_cve_2025_57231`

CVE reference: [CVE-2025-57231](https://www.rapid7.com/db/vulnerabilities/cve-2025-57231/)

Description: This adds a module that exploits CVE-2025-57231, a directory traversal vulnerability in Docmost that allows arbitrary file read from version 0.2.1 to 0.21.0. The application's /api/attachments/img/avatar endpoint does not properly validate file paths and is publicly accessible without any authentication. This allows unauthenticated attackers to retrieve arbitrary file contents from the target by probing the `/avatar` endpoint with `%2F` sequences.

### Garak Langflow Target Discovery

Author: bwatters-r7

Type: Auxiliary

Pull request: [#21998](https://github.com/rapid7/metasploit-framework/pull/21998) contributed by [bwatters-r7](https://github.com/bwatters-r7)

Description: This adds a Garak integration as a plugin to the Metasploit Framework. Users load up Garak in Metasploit to scan for discovery of Ollama, llama.cpp, and Langflow targets, with optional configuration exports and compatible probe suggestions. This also adds console commands to run scans, import reports, manage options, and list generators and probes. Scan artifacts and reports can be saved, with results associated with targets when a database is connected.

This PR adds the following modules:

-   `scanner/garak/garak_langflow`
-   `scanner/garak/garak_llama`
-   `scanner/garak/garak_ollama`

### vLLM Anthropic Router Heap-Address Information Leak Scanner

Author: Kenneth LaCroix

Type: Auxiliary

Pull request: [#21593](https://github.com/rapid7/metasploit-framework/pull/21593) contributed by [kenlacroix](https://github.com/kenlacroix)

Path: `scanner/http/vllm_anthropic_info_leak`

CVE reference: [CVE-2026-22778](https://www.rapid7.com/db/vulnerabilities/cve-2026-22778/)

Description: This adds an auxiliary/scanner/http module for CVE-2026-54236, the incomplete fix for CVE-2026-22778. This vulnerability allows the heap address to be leaked through API endpoints which weakens ASLR and is the entry primitive of the CVE-2026-22778 RCE chain.

### Control Web Panel fileManager2 changePerm Unauthenticated Command Injection

Authors: Jatin Mannepalli and Maxime Rinaudo

Type: Exploit

Pull request: [#22086](https://github.com/rapid7/metasploit-framework/pull/22086) contributed by [mjatin2007](https://github.com/mjatin2007)

Path: `linux/http/control_web_panel_filemanager2_cmd_exec`

CVE reference: [CVE-2025-48703](https://www.rapid7.com/db/vulnerabilities/cve-2025-48703/)

Description: Adds an exploit module for CVE-2025-48703, an unauthenticated command injection vulnerability in Control Web Panel’s user-panel file manager. An attacker who knows a valid non-root CWP username can execute commands with that account’s privileges.

### PHP Apache mod_php OOM and Session UAF RCE (PHP2Shell)

Authors: amyb-oai, bwatters-r7, infosecn1nja, lcfr-hax, sagitzadik-wiz, sfewer-r7, and tomash-areion

Type: Exploit

Pull request: [#22139](https://github.com/rapid7/metasploit-framework/pull/22139) contributed by [bwatters-r7](https://github.com/bwatters-r7)

Path: `linux/http/cve_2026_109618`

CVE reference: [CVE-2026-109619](https://www.rapid7.com/db/vulnerabilities/cve-2026-109619/)

Description: This adds module content for PHP2Shell, a remote command execution module for the PHP Session upload-progress out-of-memory and stale-state vulnerabilities tracked as CVE-2026-109618 and CVE-2026-109619.

### OliveTin Action Argument Command Injection

Authors: 0xh7ml and Elchin Guliyev

Type: Exploit

Pull request: [#22197](https://github.com/rapid7/metasploit-framework/pull/22197) contributed by [elcnqlyv](https://github.com/elcnqlyv)

Path: `linux/http/olivetin_action_command_injection`

CVE reference: [CVE-2026-27626](https://www.rapid7.com/db/vulnerabilities/cve-2026-27626/)

Description: Adds an OliveTin action-argument command injection exploit for CVE-2026-27626. The module targets shell actions containing a password-typed argument, verifies command execution through the OliveTin API, and supports command and PHP Meterpreter payloads.

### GeoServer WFS and HSQLDB Unauthenticated Remote Code Execution

Author: Crypto-Cat

Type: Exploit

Pull request: [#22207](https://github.com/rapid7/metasploit-framework/pull/22207) contributed by [Crypto-Cat](https://github.com/Crypto-Cat)

Path: `multi/http/geoserver_wfs_hsqldb_unauth_rce`

CVE reference: [CVE-2026-129242](https://www.rapid7.com/db/vulnerabilities/cve-2026-129242/)

Description: Adds `exploit/multi/http/geoserver_wfs_hsqldb_unauth_rce`, which chains five GeoServer vulnerabilities to achieve unauthenticated command execution on supported Linux deployments. The module discloses the data directory, reads the active security configuration, forges an administrator session, registers a temporary JDBC user-group service, and triggers HSQLDB Java deserialization. Complete exploitation is supported on GeoServer 3.0.0 and 3.0.1, with coordinated fixes available in 2.27.7, 2.28.6, and 3.0.2. The module includes AutoCheck, credential and vulnerability reporting, integrity-checked payload artifacts, and guarded cleanup.

### Gogs Git Repository Symlink.git/config Overwrite RCE (CVE-2025-8110)

Authors: Ghxstsec and zAbuQasem

Type: Exploit

Pull request: [#22115](https://github.com/rapid7/metasploit-framework/pull/22115) contributed by [Ghxstsec](https://github.com/Ghxstsec)

Path: `multi/http/gogs_git_symlink_rce`

CVE reference: [CVE-2025-8110](https://www.rapid7.com/db/vulnerabilities/cve-2025-8110/)

Description: Adds a new exploit module for [CVE-2025-8110](https://github.com/advisories/GHSA-mq8m-42gh-wq7r), an authenticated Remote Code Execution vulnerability in Gogs `0.13.x` or earlier.

### Microsoft IIS ASP.NET Dynamic Compilation Code Injection (NemesIIS)

Authors: Adam Kues (Searchlight Cyber), Christiaan Beek, VulnCheck, and dinosn

Type: Exploit

Pull request: [#22266](https://github.com/rapid7/metasploit-framework/pull/22266) contributed by [ChristiaanB33k](https://github.com/ChristiaanB33k)

Path: `windows/iis/iis_nemesiis`

CVE reference: [CVE-2026-142748](https://www.rapid7.com/blog/post/etr-nemesiis-cve-2026-142748-critical-unauthenticated-remote-code-execution-in-microsoft-net-framework/)

Description: Adds a new exploit module `windows/iis/iis_nemesiis` for CVE-2026-142748 - which allows remote code execution without a login on IIS sites using classic ASP.NET.

### macOS Terminal/iTerm2 Saved State Recovery

Authors: Willi Ballenthin [willi.ballenthin@gmail.com](mailto:willi.ballenthin@gmail.com), h00die, kshitij Kumar [kshitij.kumar@crowdstrike.com](mailto:kshitij.kumar@crowdstrike.com), and willmcginnis

Type: Post

Pull request: [#21446](https://github.com/rapid7/metasploit-framework/pull/21446) contributed by [h00die](https://github.com/h00die)

Path: `osx/gather/terminal_save_state`

Description: This adds a post module for OSX 10.7 (2011) – 12 (~2022) that enumerates, and decrypts terminal savedstate files. These files are a complete input/output of terminals, and will hopefully include things like `cat ~/.ssh/id_rsa` or other useful tidbits.

## Enhancements and features (5)

-   [#21729](https://github.com/rapid7/metasploit-framework/pull/21729) from [eve0805](https://github.com/eve0805) - This adds structured tracing to KerberosTicketTrace for the Kerberos service-authentication exchange, covering AP-REQ construction, GSS-Kerberos/SPNEGO wrapping, and server responses, building on the already present shared token handling.
-   [#21934](https://github.com/rapid7/metasploit-framework/pull/21934) from [Pushpenderrathore](https://github.com/Pushpenderrathore) - This improves the clean up of the ipv6_ra_dns_takeover method. Before this update, the module would advertise the attacker as the victim's recursive DNS server indefinitely. This change makes the cleanup method multicast a final Router Advertisement that sets the RDNSS lifetime (and the router lifetime) to 0. A lifetime of 0 instructs clients to stop using that RDNSS entry, so teardown now withdraws the rogue resolver instead of leaving it pinned for an effectively infinite lifetime.
-   [#22134](https://github.com/rapid7/metasploit-framework/pull/22134) from [Ghxstsec](https://github.com/Ghxstsec) - Adds JMX console checks and AutoCheck support to the jboss_bshdeployer, jboss_deploymentfilerepository, and jboss_maindeployer exploit modules. The modules now report console accessibility and available JBoss version information before exploitation, while preserving support for the CVE-2010-0738 HTTP verb authentication bypass.
-   [#22150](https://github.com/rapid7/metasploit-framework/pull/22150) from [I-am-Krish](https://github.com/I-am-Krish) - Updated exploit/linux/http/craftcms_preauth_rce_cve_2025_32432 to report an actionable failure when a payload-bearing trigger request is rejected with HTTP 414 Request-URI Too Large. This makes web-server request-size limits distinguishable from generic missing-session failures while preserving existing behavior for other responses. This change improves diagnostics; it does not enable delivery of oversized payloads.
-   [#22264](https://github.com/rapid7/metasploit-framework/pull/22264) from [bwatters-r7](https://github.com/bwatters-r7) - This adds a fix for command injection and filename corruption when Msf::Post::File passes raw filesystem paths to Unix shells, Windows command shells, or PowerShell. Callers continue to pass raw, unescaped paths. Escaping or literalization now occurs once at the final command boundary.

## Bugs fixed (16)

-   [#21985](https://github.com/rapid7/metasploit-framework/pull/21985) from [Aaditya1273](https://github.com/Aaditya1273) - Windows HTTPS fetch payloads now support CERTUTIL when FETCH_CHECK_CERT is enabled and a trusted FetchSSLCert is configured, with clearer errors for missing or invalid certificate configuration.
-   [#22141](https://github.com/rapid7/metasploit-framework/pull/22141) from [Ghxstsec](https://github.com/Ghxstsec) - Adds `\r`, `\n`, and `\t` to the list of characters in `create_process` that will require quoting to prevent command injection.
-   [#22216](https://github.com/rapid7/metasploit-framework/pull/22216) from [Aaditya1273](https://github.com/Aaditya1273) - Fixes a bug in the AMQP library support when invalid frames are detected.
-   [#22217](https://github.com/rapid7/metasploit-framework/pull/22217) from [Aaditya1273](https://github.com/Aaditya1273) - Fixes a bug with decoding in the `auxiliary/scanner/steam/server_info` module.
-   [#22220](https://github.com/rapid7/metasploit-framework/pull/22220) from [Aaditya1273](https://github.com/Aaditya1273) - Fixes wget fetch payloads to respect the FETCH_CHECK_CERT option.
-   [#22221](https://github.com/rapid7/metasploit-framework/pull/22221) from [Aaditya1273](https://github.com/Aaditya1273) - Fixes an edgecase in handling GIT LFS response parsing.
-   [#22235](https://github.com/rapid7/metasploit-framework/pull/22235) from [Yeagerist0](https://github.com/Yeagerist0) - Fixes a crash in the `eyesofnetwork_autodiscovery_rce` module when checking unaffected versions.
-   [#22242](https://github.com/rapid7/metasploit-framework/pull/22242) from [Yeagerist0](https://github.com/Yeagerist0) - Fixes a crash in in the `ibm_sametime_webplayer_dos` module when the DoS is unsuccessful.
-   [#22254](https://github.com/rapid7/metasploit-framework/pull/22254) from [Aaditya1273](https://github.com/Aaditya1273) - Fixes a bug in the DNS flushing capabilities which still left behind stale references.
-   [#22268](https://github.com/rapid7/metasploit-framework/pull/22268) from [jaijaiswal-ctrl](https://github.com/jaijaiswal-ctrl) - Removes redundant #{peer} prefixes from print_error, vprint_error, and print_good calls in modules/auxiliary/scanner/nntp/nntp_login.rb.
-   [#22277](https://github.com/rapid7/metasploit-framework/pull/22277) from [jaijaiswal-ctrl](https://github.com/jaijaiswal-ctrl) - Removes duplicate `ip:port` prefixes in `auxiliary/scanner/pop3/pop3_version`.
-   [#22286](https://github.com/rapid7/metasploit-framework/pull/22286) from [aryamirani](https://github.com/aryamirani) - Fixes a crash in the `auxiliary/gather/java_rmi_registry` module due to incorrect parsing logic.
-   [#22292](https://github.com/rapid7/metasploit-framework/pull/22292) from [aryamirani](https://github.com/aryamirani) - Fixes a crash where `Rex::Proto::Kademlia::Pong.from_data` calls `message.type` without checking that `Message.from_data` parsed anything.
-   [#22294](https://github.com/rapid7/metasploit-framework/pull/22294) from [aryamirani](https://github.com/aryamirani) - Fixes a bug if a SIP endpoint answered with a status line and no headers, it would hang indefinitely.
-   [#22330](https://github.com/rapid7/metasploit-framework/pull/22330) from [aryamirani](https://github.com/aryamirani) - Fixes an issue were MQTT client could crash due to a `nil` value not being correctly caught.
-   [#22352](https://github.com/rapid7/metasploit-framework/pull/22352) from [aryamirani](https://github.com/aryamirani) - Fixes a crash in auxiliary/gather/redis_extractor when running without a database connection, allowing extracted Redis data to be saved as loot.

## Documentation added (1)

-   [#22297](https://github.com/rapid7/metasploit-framework/pull/22297) from [VyankateshRohokale](https://github.com/VyankateshRohokale) - Updates the `post/windows/gather/hashdump` documentation.

You can always find more documentation on our docsite at [docs.metasploit.com](https://docs.metasploit.com/).

## Get it

As always, you can update to the latest Metasploit Framework with `msfupdate` and you can get more details on the changes since the last blog post from GitHub:

-   [Pull Requests 6.5.14...6.5.15](https://github.com/rapid7/metasploit-framework/pulls?q=is:pr+merged:%222026-12-03T11%3A27%3A56Z..2026-12-16T15%3A10%3A12Z%22)
-   [Full diff 6.5.14...6.5.15](https://github.com/rapid7/metasploit-framework/compare/6.5.14...6.5.15)

If you are a `git` user, you can clone the [Metasploit Framework repo](https://github.com/rapid7/metasploit-framework) (master branch) for the latest. To install fresh without using git, you can use the open-source-only [Nightly Installers](https://github.com/rapid7/metasploit-framework/wiki/Nightly-Installers) or the commercial edition [Metasploit Pro](https://www.rapid7.com/products/metasploit/download/)
