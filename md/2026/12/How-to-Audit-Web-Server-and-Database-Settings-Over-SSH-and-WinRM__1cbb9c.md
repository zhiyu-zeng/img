---
title: How to Audit Web Server and Database Settings Over SSH and WinRM
source: https://blog.ostorlab.co/audit-web-server-and-database-configurations.html
source_host: blog.ostorlab.co
clip_date: 2026-12-12T00:43:45+08:00
trace_id: 532f85dd-5630-4b00-823c-d113b119121c
content_hash: f67e0361e02087e0b3bc00019d7d3404d98e863a295e2d424538c47cccbb9641
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43375244-d011-8160-83dc-d2f2989d5ea6
ioc: null
---

[Product](https://blog.ostorlab.co/category/product.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d33a035449eaface.png)

Auditing running web server and database settings requires logging in over **SSH** on Linux or **WinRM** on Windows to read active server directives and query live database catalogs. External port scans miss services bound to loopback, and package checks ignore live authentication, encryption, and audit rules.

[Watch the video](https://blog.ostorlab.co/static/videos/2026-12-03_host_scan_database_and_web_server_checks/host_scan_launch.mp4).

Auditing a Linux host from start to finding: target 203.0.113.20 in a Host Scan, attach an SSH login and a PostgreSQL Database credential, and inspect the web server and database findings under Vulnerabilities. Demonstration data; 48 seconds.

## Why do external port scans and OS patch checks miss web server and database misconfigurations?

An operating system patch check can pass every package on a Linux or Windows server while the web server or database on that host stays unsafe. Updating kernel packages and locking down `/etc/ssh/sshd_config` does not change how a running service authenticates clients, encrypts connections, or logs access.

Take a Linux server (`db-01` at `203.0.113.20`) with every Ubuntu 24.04 update installed and port 5432 blocked at the firewall. Behind that firewall, **NGINX** on Linux can still list directories over TLS 1.0, and **PostgreSQL** on Linux can still trust passwordless logins in `pg_hba.conf`.

Three blind spots hide these settings during routine assessments:

-   **External scans stop at open ports:** A perimeter scanner cannot reach a database bound to `127.0.0.1` or read `pg_hba_file_rules`, `mysql.user`, and virtual host blocks.
-   **OS checks stop at packages:** Package inventories confirm binary versions, yet they do not dump active web server directives or query running database catalogs.
-   **Shell scripts risk secret exposure:** Passing a database password on a remote command line exposes that secret to process listings and shell logs on the host.

In Ostorlab, [Host Scan database and web server configuration checks](https://blog.ostorlab.co/host-scan-database-and-web-server-checks.html) close these three gaps in one agentless pass. You can also [review the Host Scan setup guide](https://docs.ostorlab.co/tutorials/host_scan.html?utm_source=blog&utm_medium=article&utm_campaign=host-scan-db-web-checks-launch) to configure credentials right away.

## Which running web server and database settings should a host configuration audit check?

A reliable audit reads the effective settings of every running web server and database instance rather than static sample files on disk.

**Host Scan** is Ostorlab's credentialed, agentless scan profile for servers, workstations, and network devices that runs read-only checks over SSH on Linux or WinRM on Windows. It audits four web servers and six database engines on Linux and Windows while running; stopped services are skipped, and every running instance on a multi-instance host is checked.

| Layer | Running software | Platform | How settings are read |
| --- | --- | --- | --- |
| **Web server** | Apache HTTP Server, NGINX, Apache Tomcat | Linux | `apache2ctl` / `httpd` dump, `nginx -T` / `-V`, Tomcat `server.xml` & `web.xml` (`root` over SSH) |
| **Web server** | Microsoft IIS | Windows | Site, pool, SChannel, and HTTP.sys settings over WinRM on Windows (Administrator) |
| **Database** | PostgreSQL, MySQL, MariaDB, Oracle Database, MongoDB | Linux | Read-only SQL queries and MongoDB admin commands over SSH |
| **Database** | Microsoft SQL Server | Linux and Windows | Read-only SQL queries over SSH on Linux or WinRM on Windows |

Across all four web servers and six database engines, **Host Scan** evaluates six configuration categories:

-   **Information disclosure:** Version banners (`ServerTokens`, `server_tokens`, `Server`, `X-Powered-By`), detailed remote errors, and directory listings across all four web servers.
-   **Encryption:** Deprecated SSL and TLS 1.0/1.1 on web servers. Database checks flag unencrypted connections on **PostgreSQL**, **MySQL**, **MariaDB**, and **MongoDB** on Linux, and **Microsoft SQL Server** on Linux and Windows.
-   **Database authentication:** Non-loopback `trust` or `md5` rules in **PostgreSQL** and empty-password remote accounts in **MySQL** and **MariaDB** on Linux. Checks also flag default-password **Oracle Database** accounts and unauthenticated **MongoDB** on Linux, plus enabled `sa` logins in **Microsoft SQL Server** on Linux and Windows.
-   **Web connectors and access:** Unauthenticated AJP connectors and default `SHUTDOWN` commands on **Apache Tomcat** on Linux, plus loose password file permissions on **Apache HTTP Server** and **NGINX** on Linux.
-   **Risky features:** `xp_cmdshell` on **Microsoft SQL Server** on Windows, `local_infile` on **MySQL** and **MariaDB** on Linux, and server-side JavaScript on **MongoDB** on Linux. Web checks flag HTTP `TRACE` on Linux and ASP.NET debug mode or `allowDoubleEscaping` on **Microsoft IIS** on Windows.
-   **Logging and availability:** Disabled logging or auditing on **PostgreSQL**, **Oracle Database**, and **MongoDB** on Linux, and **Microsoft SQL Server** on Linux and Windows. Web checks flag slow timeouts on **Apache HTTP Server** and **NGINX** on Linux.

## How do SSH port forwarding and WinRM script input audit databases without exposing passwords on the host?

Auditing a database safely means authenticating without opening database ports externally or passing passwords on remote command lines. **Host Scan** pairs optional **Database** test credentials with **SSH** on Linux or **Windows** credentials over **WinRM** on Windows.

flowchart TB A\["Host Scan over SSH (Linux) or WinRM (Windows)"\] --> B\["Discover running web servers and database ports"\] B --> C\["Web servers: dump Apache, NGINX, Tomcat, or IIS config"\] B --> D\["Database credential: SSH TCP forward (Linux) or WinRM input (Windows)"\] B --> E\["No Database credential: local OS socket or Windows auth"\] C --> F\["Insecure configuration & Authenticated scan coverage gap"\] D --> F E --> F classDef brand fill:#0b2b36,stroke:#438cb2,color:#ffffff,stroke-width:1px; class A,B,C,D,E,F brand;

With a **Database** test credential attached, **Host Scan** authenticates over the existing host session:

-   **Linux SSH port forward:** The scanner forwards the database TCP port over SSH on the Linux host and connects from its own client. The password travels inside SSH and is never handed to a host program.
-   **Windows WinRM input:** Over WinRM on Windows, a fixed script connects locally to **Microsoft SQL Server** and reads the password from standard input, off command lines.
-   **Clear-text refusal:** The scanner refuses clear-text or weak plugins, including the PostgreSQL `password` method, and uses `SCRAM-SHA-256` (or `SCRAM-SHA-1` pre-4.0) on MongoDB.
-   **No retry or fallback:** Failed forwards or rejected logins appear in **Authenticated scan coverage gap** without retrying or falling back to OS login.

Without a **Database** credential, **Host Scan** uses local OS or Windows authentication where supported:

| Database | Login without Database credential | Requirement |
| --- | --- | --- |
| **PostgreSQL** (Linux) | `psql` peer login over local socket | `root` over SSH |
| **MySQL and MariaDB** (Linux) | `mysql` / `mariadb` over `auth_socket` or `unix_socket` | `root` over SSH; skipped if DB `root` needs a password |
| **Oracle Database** (Linux) | `sqlplus / as sysdba` as instance OS user | `root` over SSH |
| **Microsoft SQL Server** (Windows) | Windows authentication over WinRM on Windows | Windows account with `VIEW ANY DEFINITION` |
| **Microsoft SQL Server** (Linux) | Skipped (no OS-account login) | Attach a **Microsoft SQL Server** **Database** credential |
| **MongoDB** (Linux) | Skipped | Attach a **MongoDB** **Database** credential |

## How do you audit a Linux and Windows server step by step with Host Scan?

To audit `203.0.113.20` (Ubuntu 24.04 on Linux) and `203.0.113.21` (Windows Server 2022) in one pass, follow four steps:

1.  **Grant read-only database permissions.** Prepare a dedicated read-only user for each **Database** credential:
2.  **PostgreSQL:** `pg_read_all_settings`, `SELECT` on `pg_hba_file_rules`, and `EXECUTE` on `pg_hba_file_rules()`.
3.  **MySQL and MariaDB:** `SELECT` on `mysql.user` (`mysql.global_priv` on MariaDB) and `SHOW DATABASES` for `localhost` and `127.0.0.1`.
4.  **Oracle Database:** `CREATE SESSION`, `SELECT_CATALOG_ROLE`, `AUDIT_VIEWER`, and `SELECT` on `CDB_USERS_WITH_DEFPWD`, with the instance in `/etc/oratab` for `lsnrctl status`.
5.  **Microsoft SQL Server:** `VIEW ANY DEFINITION`.
6.  **MongoDB:** `admin` user access to `getCmdLineOpts`, `getParameter`, and `buildInfo`.
7.  **Save Database test credentials.** Under **Scanning > Test Credentials > New Credential > Database**, choose **Database engine** (**PostgreSQL**, **MySQL / MariaDB**, **Oracle Database**, **Microsoft SQL Server**, or **MongoDB**), enter **Username** and **Password**, and save.
8.  **Select Host Scan.** Click **Scan**, choose **Network**, enter `203.0.113.20` and `203.0.113.21` under **Target IPs**, and click **Continue**. Select **Host Scan**, click **Continue**, and pick your on-premises scanner in **Scanner** for private networks.
9.  **Attach credentials and start.** In **Host Credentials**, select your **SSH** and **Windows** credentials plus up to one **Database** credential per engine (or use **Add test credentials**). Review optional **Advanced Settings**, **Custom Checks**, **Tags**, or **Execution window**, check **Scan Settings**, and click **Start scan**.

## How do you interpret configuration findings and coverage gaps?

When the scan reaches `Done`, open **Scans** and switch to **Vulnerabilities**:

| Finding | Risk rating | Meaning |
| --- | --- | --- |
| **Insecure configuration** | **Hardening**, **Low**, **Medium**, or **High** | A running web server, database, OS, or device setting weakens the host (**High** for passwordless or default-password databases); names the setting and fix. |
| **Authenticated scan coverage gap** | **Info** | Lists each skipped server, database, or view and the exact reason. |
| **Authenticated scan could not log in** | **Info** | No attached host credential authenticated to the host. |

-   **Read-only execution:** **Host Scan** runs a fixed allowlist of read-only commands and queries and never interpolates host data into queries. Passwords and hashes are dropped from evidence, and checked directives are kept rather than whole Apache, NGINX, or Tomcat files.
-   **Scope boundaries:** Stopped services and Apache `.htaccess` files are not read. On Windows hosts reached over SMB fallback rather than WinRM on Windows, **Microsoft IIS** and **Microsoft SQL Server** are skipped and listed in **Authenticated scan coverage gap**.

## What prerequisites do you need before auditing hosts?

Check four prerequisites before starting your audit:

-   **Plan coverage:** **Host Scan** is included on paid plans with network scanning, uses no AI provider, and consumes no scan credits.
-   **Linux privilege escalation:** Attach an **SSH** credential with `sudo` to `root` on Linux. `root` is required for web servers and for finding PostgreSQL, MySQL, MariaDB, Oracle, and MongoDB ports on Linux (SQL Server on Linux needs no `root`).
-   **Windows WinRM access:** Attach a **Windows** credential in the local Administrators group over **WinRM** on Windows (TCP ports 5986 or 5985). No database port needs external access.
-   **Linux SSH TCP forwarding:** With a **Database** credential on Linux, `sshd` on the Linux host must allow `AllowTcpForwarding`, and the database must listen on TCP.

## How do you start auditing your web servers and databases?

To audit your Linux and Windows servers in one read-only pass, [start a Host Scan](https://report.ostorlab.co/?utm_source=blog&utm_medium=article&utm_campaign=host-scan-db-web-checks-launch) after saving your host and **Database** credentials under **Scanning > Test Credentials**. For release details and per-engine grants, read our [Host Scan database and web server configuration checks announcement](https://blog.ostorlab.co/host-scan-database-and-web-server-checks.html), [Scan Hosts and Network Devices](https://docs.ostorlab.co/tutorials/host_scan.html?utm_source=blog&utm_medium=article&utm_campaign=host-scan-db-web-checks-launch), and [Manage test credentials](https://docs.ostorlab.co/scan/options/authenticated/test-credentials.html?utm_source=blog&utm_medium=article&utm_campaign=host-scan-db-web-checks-launch).

## Frequently asked questions

### Can you audit databases in Host Scan without storing database passwords?

Yes. Without a **Database** credential, **Host Scan** audits five of the six database engines via OS or Windows logins:

-   **Linux local socket logins:** With `root` over SSH, the scan checks **PostgreSQL** (`psql`), **MySQL** and **MariaDB** (`auth_socket` or `unix_socket`), and **Oracle Database** (`sqlplus / as sysdba`).
-   **Windows authentication:** Over WinRM on Windows, the scan checks **Microsoft SQL Server** when the Windows account holds `VIEW ANY DEFINITION`.
-   **Engines requiring a Database credential:** Attach one for **MongoDB** on Linux, **Microsoft SQL Server** on Linux, and password-protected **MySQL** or **MariaDB** `root` accounts on Linux.

### Do database ports need to be open across the network to the scanner?

No. Database logins reuse the host's SSH session on Linux or WinRM session on Windows:

-   **Linux targets:** With a **Database** credential on Linux, the scanner forwards the database port over SSH (TCP port 22) and connects from its own client.
-   **Windows targets:** Over WinRM on Windows (TCP ports 5986 or 5985), the scan connects locally to **Microsoft SQL Server** on the host.

### Why does Oracle Database discovery on Linux check /etc/oratab and lsnrctl status?

On Linux, **Host Scan** reads `/etc/oratab` to locate Oracle homes and runs `lsnrctl status` read-only to resolve each running instance's TCP listener port before opening the SSH forward.

-   **Missing `/etc/oratab` entry:** An Oracle instance absent from `/etc/oratab` is skipped and recorded in **Authenticated scan coverage gap**.
-   **Missing view privileges:** Missing `SELECT` on a view such as `CDB_USERS_WITH_DEFPWD` is listed in **Authenticated scan coverage gap** while other Oracle checks still run.

### Are stopped web servers, Apache.htaccess files, or Windows hosts over SMB audited?

No. **Host Scan** enforces three runtime scope boundaries:

-   **Stopped services:** Installed web servers and databases that are stopped during the scan are not checked.
-   **Apache `.htaccess` files:** **Host Scan** checks whether `AllowOverride` allows overrides in **Apache HTTP Server** on Linux, while individual `.htaccess` files are not read.
-   **Windows SMB fallback:** **Microsoft IIS** and **Microsoft SQL Server** require WinRM on Windows; over SMB fallback, both are skipped and listed in **Authenticated scan coverage gap**.

Tags:

[Server Hardening](https://blog.ostorlab.co/tag/server-hardening.html), [Database Security](https://blog.ostorlab.co/tag/database-security.html), [Web Server Security](https://blog.ostorlab.co/tag/web-server-security.html), [SSH](https://blog.ostorlab.co/tag/ssh.html), [WinRM](https://blog.ostorlab.co/tag/winrm.html), [Host Scan](https://blog.ostorlab.co/tag/host-scan.html)
