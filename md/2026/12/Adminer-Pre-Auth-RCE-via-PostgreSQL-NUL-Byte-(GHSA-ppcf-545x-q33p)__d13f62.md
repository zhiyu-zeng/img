---
title: Adminer Pre-Auth RCE via PostgreSQL NUL Byte (GHSA-ppcf-545x-q33p)
source: https://blog.ostorlab.co/adminer-pre-auth-rce-ghsa-ppcf-545x-q33p.html
source_host: blog.ostorlab.co
clip_date: 2026-12-27T22:21:31+08:00
trace_id: 4dd7861d-dd4b-4370-8a26-684bf8c0f645
content_hash: c1008b29fa5d761563bb8afde882ab4ad6b8e67c588f710dc2a6619e73c75870
status: synced
tags: []
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44375244-d011-8188-95da-c7547084b558
ioc:
  cves: []
  cwes: []
  hashes:
    - 97c850d110c9b3207ccdea5f83c6314f2e4faacff2607e9d9d143ac89a826b70
  domains: []
  tools: []
  techniques: []
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e95c4a75a0ca1daa.png)

## TL;DR

-   A visitor without an account can run code through Adminer's login page with a NUL byte in the database name and libpq options in the username (GHSA-ppcf-545x-q33p). The PDO PostgreSQL driver passes the cut string to libpq.
-   Every release through 6.3.3 is affected when `pdo_pgsql` is loaded, OpenSSL 3.x has engine support and the server can reach an attacker host. The temporary directory must also allow execution.
-   GitHub rates it Critical at CVSS v3.1 9.8. The advisory has a working proof of concept and no reported real-world attacks. No CVE is assigned. It is not in CISA KEV as of 2026-12-26.
-   Upgrade to 6.3.4. The image's `latest` tag still carried 6.3.2 when checked, so a pull alone does not fix it. Build from docker-adminer or mount the 6.3.4 file and recreate the container. "How do I fix it?" covers workarounds.

## Am I affected?

Adminer is exposed if all of these conditions hold.

-   You run Adminer 6.3.3 or earlier, including the 5.x line.
-   PHP loads the `pdo_pgsql` extension.
-   The web server can open an outbound connection to a host the visitor names.
-   The PHP temporary directory is not mounted `noexec`.
-   OpenSSL 3.x with engine support is enabled.

The database you manage does not matter. The `pdo_pgsql` driver is part of the PHP runtime, so a MySQL-only deployment can still load it. The official 6.x Docker image installs `pdo_pgsql` in its Dockerfile. When PHP loads both PostgreSQL drivers, the `?ext=pdo` request parameter selects the PDO branch.

| Branch | Affected versions | Fixed version |
| --- | --- | --- |
| 6.x | Every release through 6.3.3 | 6.3.4 |
| 5.x | Every release through 5.5.1 | No 5.x release; upgrade to 6.3.4 |
| 4.x and earlier | Every release | No fix; upgrade to 6.3.4 |

Adminer is widely deployed through its container image. Docker Hub counted 416,379,462 pulls of `library/adminer` on 2026-12-26. That is a download count, not a count of running copies. The GitHub repository has 8,006 stars and 1,184 forks.

Check the version of every deployed copy, not only the container. Adminer is often saved under another file name.

```bash
grep -o 'VERSION="[0-9.]*"' /var/www/html/adminer.php
grep -n 'const VERSION' adminer/include/version.inc.php
docker exec <container> grep -o 'VERSION="[0-9.]*"' /var/www/html/adminer.php
php -m | grep -i pdo_pgsql
docker exec <container> php -m | grep -i pdo_pgsql
```

A fixed single-file build reports `VERSION="6.3.4"`. A source tree reports `const VERSION = "6.3.4";`. If `pdo_pgsql` is absent, the PDO branch is not reachable. The non-PDO `pgsql` driver has its own NUL check from 6.3.1.

## How do I fix it?

Upgrade to Adminer 6.3.4, released on 2026-12-25. The fix is in the shared PDO wrapper, so it covers every PDO driver.

1.  Replace every single-file deployment. Download the fixed file, check its hash, and move it over the old copy.
    
    `bash curl -fsSL -o adminer-6.3.4.php https://github.com/vrana/adminer/releases/download/v6.3.4/adminer-6.3.4.php sha256sum adminer-6.3.4.php mv adminer-6.3.4.php /var/www/html/adminer.php`
    
    The single-file release has SHA-256 `97c850d110c9b3207ccdea5f83c6314f2e4faacff2607e9d9d143ac89a826b70`. That is the value the docker-adminer build pins for 6.3.4.
    
2.  For a Composer install, require the fixed version and redeploy.
    
    `bash composer require vrana/adminer:6.3.4`
    
3.  For a source checkout, check out the v6.3.4 tag and rebuild the deployment.
    
    `bash git checkout v6.3.4`
    
4.  For Docker, do not rely on a pull alone. The published `latest` tag still pointed at 6.3.2 on 2026-12-26. Build the fixed image from the docker-adminer repository, which pins 6.3.4, then recreate the container.
    
    `bash git clone https://github.com/TimWolla/docker-adminer.git docker build -t adminer:6.3.4 docker-adminer/6 docker stop adminer && docker rm adminer docker run -d --name adminer -p 8080:8080 adminer:6.3.4`
    
    To use the fixed file with the published image instead, mount it over the image's copy.
    
    `bash docker run -d --name adminer -p 8080:8080 \ -v "$PWD/adminer-6.3.4.php:/var/www/html/adminer.php" adminer`
    
    Carry over any environment variables or options from the old container, such as `-e ADMINER_DEFAULT_SERVER`; the recreated container starts with defaults. The `--name adminer` and `docker stop adminer` commands assume the existing container is named `adminer`.
    
    If the official image has been rebuilt by the time you read this, pull it and recreate the container instead, then check the file version inside the new container.
    
5.  On 5.x, no fixed release exists. Upgrade to 6.3.4. The 5.x line is inside the affected range.
    

If you cannot upgrade, the advisory lists two mitigations that it did not test. Put HTTP authentication in front of the login page, or reject requests whose query string contains `%00`.

Neither is a verified fix, and a proxy that inspects only the query string can miss a NUL in a POST body. The `login-ip` plugin does not stop the attack. The advisory tested it on 6.3.2 with only 127.0.0.1 allowed, and the code still ran.

Reducing the preconditions also lowers exposure. Block outbound connections from the Adminer host to arbitrary servers, and mount the PHP temporary directory `noexec`. These steps remove conditions the attack needs. They do not repair the driver.

## What is the root cause?

Adminer connects to the database before it validates the login. The login handler runs `check_invalid_login()` to enforce the brute-force limit, then calls `Driver::connect()` with the server, user and password from the request. The password is checked after the connection returns.

```php
$connection = '';
if (isset($_GET["username"]) && is_string(get_password())) {
    check_invalid_login($permanent);
    $credentials = adminer()->credentials();
    $connection = Driver::connect($credentials[0], $credentials[1], $credentials[2]);
```

That code is at `adminer/include/auth.inc.php`, lines 248 to 252, at release 6.3.3. `check_invalid_login()` only throttles repeated attempts. It does not verify the password.

The PDO PostgreSQL driver then builds a DSN with the database name inside single quotes. `PgsqlDb::attach()` escapes quotes and backslashes with `addcslashes()`, which leaves a NUL byte untouched.

```php
$db = adminer()->database();
$port = $server["port"];
$host = ($server["host"] ?: $server["socket"]);
$this->string = "pgsql:host='$host'" . ($port ? " port=$port" : "") . " client_encoding=utf8";
$ssl = adminer()->connectSsl();
if (isset($ssl["mode"])) {
    $this->string .= " sslmode=$ssl[mode]";
}
$this->database = ($db != "" ? $db : "postgres");
return $this->dsn("$this->string dbname='" . addcslashes($this->database, "'\\") . "'", $username, $password);
```

That code is at `adminer/drivers/pgsql.inc.php`, lines 173 to 186. Release 6.3.1 added a NUL check to the non-PDO `pgsql` driver, because `pg_connect()` throws on a NUL. The PDO branch has no such check. When PHP loads both drivers, `?ext=pdo` selects the PDO branch.

The shared `PdoDb::dsn()` method passes the string to `new PDO()` without inspecting it.

```php
function dsn(string $dsn, string $username, string $password, array $options = array(), string $class = 'PDO'): string {
    $options[\PDO::ATTR_ERRMODE] = \PDO::ERRMODE_SILENT;
    $options[\PDO::ATTR_STATEMENT_CLASS] = array('Adminer\PdoResult');
    try {
        $this->pdo = new $class($dsn, $username, $password, $options);
```

That code is at `adminer/include/pdo.inc.php`, lines 14 to 18. PHP's PDO copies the DSN up to the first NUL and drops everything after it. The closing quote after the database name is lost. The `pdo_pgsql` driver then appends `user='...'` and `password='...'`. libpq reads the part before the appended `user=` as the database name, and the username text that follows as connection options.

One libpq option, `sslkey`, can name an OpenSSL engine. A value that starts with `/` is loaded as a shared library. Its constructor runs in the PHP process. The database password is never checked before that happens.

## How is it exploited?

1.  The visitor opens the login page and reads the CSRF token.
2.  The visitor sends a login form with `driver=pgsql`, a `server` value that points to a host they control, a `username` built from libpq options, `db=a`, and any password. Adminer stores the credentials in the session.
3.  The visitor sends a second request to the login page with `ext=pdo`, `pgsql`, the same `username`, and `db=a` followed by a NUL byte in the query string. The body is a shared library larger than 16 KB, so PHP keeps it in an open temporary file.
4.  `Driver::connect()` reaches `PgsqlDb::attach()` with the stored credentials. `addcslashes()` escapes the quote and backslash characters, but the NUL survives.
5.  `PdoDb::dsn()` calls `new PDO()`. PDO truncates the DSN at the NUL, so the closing quote is gone and the appended `user=` value is parsed as options.
6.  libpq reads `sslkey=/proc/self/fd/<n>:k` from the username. OpenSSL loads the uploaded shared library, whose constructor runs as the user that serves Adminer. In the official image that user is `adminer`.

The advisory's proof of concept uses this username value.

```ruby
sslmode=require sslcert=/etc/ssl/certs/ca-certificates.crt sslkey=/proc/self/fd/6:k application_name=z
```

The advisory's test found the file descriptor at 6 in the official image. It was 5 under PHP-FPM and 11 under Apache. A wrong guess returns a different error, and the login limit still allows retries. The proof of concept runs `id`. No attack on a real installation is publicly reported.

## How does the attack flow?

An unauthenticated visitor stages libpq options in the login form, then sends a second request with `ext=pdo` and a NUL byte in the database name. Adminer connects before the password check, PDO cuts the DSN, and OpenSSL loads the attacker's file as a library.

## What can an attacker do?

An attacker who can reach the login page runs commands as the user that serves Adminer. They need no account and no user interaction. The attack needs all of these conditions.

-   PHP loads `pdo_pgsql`.
-   The Adminer host can reach a server the attacker controls.
-   The PHP temporary directory allows execution.
-   OpenSSL 3.x with engine support is enabled.

In the official image, the `adminer` user owns `/var/www/html`. The attacker can replace the Adminer file and capture the database credentials that administrators enter later. They can also read files the web user can read, including configuration and session data. The advisory says no escape to the Docker host was demonstrated.

The published proof of concept ran `id`. The advisory does not show theft of database data, and no real-world attack is reported.

## Why does the fix work?

Release 6.3.4 rejects a DSN that contains a NUL byte before it reaches PDO. Every PDO driver calls `PdoDb::dsn()`, so the check covers every PDO driver, not only PostgreSQL.

```php
function dsn(string $dsn, string $username, string $password, array $options = array(), string $class = 'PDO'): string {
+           if (strpos($dsn, "\0") !== false) {
+               return lang('Invalid credentials.'); // PDO cuts the DSN at NUL, the username appended by PDO_PgSQL would be then parsed as connection options
+           }
            $options[\PDO::ATTR_ERRMODE] = \PDO::ERRMODE_SILENT;
            $options[\PDO::ATTR_STATEMENT_CLASS] = array('Adminer\PdoResult');
```

The DSN is never passed to `new PDO()` with a NUL, so PDO cannot cut it. The closing quote stays in place, and libpq does not read the username as options. The check is complete for this flaw because every PDO driver builds its DSN through this method.

Release 6.3.4 also fixes GHSA-g58q-jvwr-x3pg, a High flaw where importing a database dump could run text from a table row as the administrator's SQL on MySQL and MariaDB. Upgrading covers both.

## How do I check if I was compromised?

Search the access logs and any proxy logs for a request that carries both a NUL byte and `sslkey`.

```
grep -Ei '(%00|\\x00).*sslkey|sslkey.*(%00|\\x00)' /var/log/nginx/access.log
```

Adapt the path to the web server. The advisory says the attack appears as `db=...%00` with `sslkey` in the username. The second request puts both values in the query string, so an access log can show it. The first login POST may put `db` in the body, which many access logs do not record.

Also check the deployed file for changes. A single-file 6.3.4 build has SHA-256 `97c850d110c9b3207ccdea5f83c6314f2e4faacff2607e9d9d143ac89a826b70`. On a 6.3.4 deployment, a hash that differs from that value, with no custom build installed, means the file was modified. A file that reports an older version is unpatched rather than tampered with.

Review outbound connections from the web server to unknown hosts. There are no published indicators beyond the log pattern. A failed attempt may leave no trace.

If you find a hit, replace Adminer with the clean 6.3.4 file. Rotate every database credential and secret the web user could read. Rebuild the container or host. Patching does not undo a modified file.

## Timeline

-   2026-12-21: The official `library/adminer` image was last rebuilt, with 6.3.2.
-   2026-12-25: Adminer 6.3.4 was released at 10:15 UTC, and GHSA-ppcf-545x-q33p was published at 10:24 UTC.
-   2026-12-25: The docker-adminer build repository was updated to 6.3.4 at 20:58 UTC.
-   2026-12-26: Docker Hub's `latest` tag and the official-images manifest still pointed at 6.3.2.

![Timeline from the last official image build on December 21 to the still-vulnerable latest tag on December 26](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49fa71a92ddd626a.svg "Figure 1: The fix shipped on December 25, but the official image still pointed at 6.3.2 the next day. Source: Docker Hub, GHSA-ppcf-545x-q33p and the docker-adminer commit, checked December 26, 2026")

Figure 1: The fix shipped on December 25, but the official image still pointed at 6.3.2 the next day. Source: Docker Hub, GHSA-ppcf-545x-q33p and the docker-adminer commit, checked December 26, 2026

## FAQ

### Is there a CVE for this flaw?

No. GitHub published GHSA-ppcf-545x-q33p with no CVE identifier as of 2026-12-26. The flaw is not in CISA KEV.

### Does this affect a MySQL-only deployment?

Yes, if `pdo_pgsql` is loaded. The driver belongs to PHP, not to the database you use, and the official 6.x image installs it.

### Can the attacker run code without a valid database?

Yes. The `server` value points to a host the attacker controls, so Adminer connects there before it checks the password.

### Does a strong database password stop the attack?

No. Adminer connects before it validates the password, so the password check happens too late.

### Is the official Docker image fixed?

Not as of 2026-12-26. The `latest` tag still points at 6.3.2, so pulling the image does not install 6.3.4. Mount the 6.3.4 file or rebuild from the docker-adminer Dockerfile, then recreate the container.

### What about Adminer 5.x?

Every 5.x release through 5.5.1 is affected and has no fixed 5.x release. Upgrade to 6.3.4.

## References

-   GitHub Security Advisory, "Anyone who can open the login page can run code on the server (PDO PostgreSQL, NUL byte in db)", GHSA-ppcf-545x-q33p, published December 25, 2026. https://github.com/vrana/adminer/security/advisories/GHSA-ppcf-545x-q33p (checked December 26, 2026)
-   Adminer release v6.3.4, December 25, 2026. https://github.com/vrana/adminer/releases/tag/v6.3.4 (checked December 26, 2026)
-   Adminer compare v6.3.3 to v6.3.4, showing the NUL check in `adminer/include/pdo.inc.php`, release of December 25, 2026. https://github.com/vrana/adminer/compare/v6.3.3...v6.3.4 (checked December 26, 2026)
-   Adminer source at v6.3.3, `adminer/include/auth.inc.php`, lines 248 to 252. https://github.com/vrana/adminer/blob/v6.3.3/adminer/include/auth.inc.php (checked December 26, 2026)
-   Adminer source at v6.3.3, `adminer/drivers/pgsql.inc.php`, lines 173 to 186. https://github.com/vrana/adminer/blob/v6.3.3/adminer/drivers/pgsql.inc.php (checked December 26, 2026)
-   Adminer source at v6.3.3, `adminer/include/pdo.inc.php`, lines 14 to 18. https://github.com/vrana/adminer/blob/v6.3.3/adminer/include/pdo.inc.php (checked December 26, 2026)
-   Docker Hub, `library/adminer` image metadata and tags, checked December 26, 2026. https://hub.docker.com/\_/adminer (checked December 26, 2026)
-   docker-library/official-images, `library/adminer` manifest, checked December 26, 2026. https://github.com/docker-library/official-images/blob/master/library/adminer (checked December 26, 2026)
-   TimWolla/docker-adminer, `6/Dockerfile` and commit 950dac9 that updates it to 6.3.4, December 25, 2026. https://github.com/TimWolla/docker-adminer/blob/master/6/Dockerfile (checked December 26, 2026)
-   The Hacker News, "Adminer Fixes Critical Pre-Auth RCE Flaw, But Official Docker Image Still Ships Vulnerable Version", December 25, 2026. https://thehackernews.com/2026/12/adminer-fixes-critical-pre-auth-rce.html (checked December 26, 2026)
-   CISA Known Exploited Vulnerabilities catalog, checked December 26, 2026. https://www.cisa.gov/known-exploited-vulnerabilities-catalog (checked December 26, 2026)
