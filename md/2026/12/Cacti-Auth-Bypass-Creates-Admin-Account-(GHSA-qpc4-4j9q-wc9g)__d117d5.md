---
title: Cacti Auth Bypass Creates Admin Account (GHSA-qpc4-4j9q-wc9g)
source: https://blog.ostorlab.co/cacti-auth-bypass-ghsa-qpc4-4j9q-wc9g.html
source_host: blog.ostorlab.co
clip_date: 2026-12-29T09:39:40+08:00
trace_id: 0a00d4fb-c95c-4533-b909-d8a2f880aafe
content_hash: a85dd9a10e3c69fd4fd0392db1811482d6cfd78d8b7cc47d9aa122bc79e1cab8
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
notion_page_id: 44575244-d011-8167-852f-f22b1a858c12
ioc:
  cves:
    - CVE-2018-10059
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1328ef5ccda7bfb8.png)

## TL;DR

-   Cacti 1.2.0 through 1.2.31 decide whether a page needs a login from the end of the request path, so on some nginx deployments an unauthenticated visitor reaches `user_admin.php` as `logout.php` (GHSA-qpc4-4j9q-wc9g).
-   Cacti 1.2.0 through 1.2.31 behind nginx and PHP-FPM is exposed when the PHP location has no file-exists check and `cgi.fix_pathinfo` is 1, as on Rocky Linux 9's packaged default server.
-   The GitHub advisory rates it CVSS v3.1 9.8 Critical (8.1 with a high-complexity nginx condition). A public PoC exists; no CVE or fixed release exists, and GHSA-qpc4-4j9q-wc9g is not in the CISA KEV catalog as of 2026-12-28.
-   Add the nginx file check to every PHP location or set `cgi.fix_pathinfo=0`, then remove any administrator account you did not create. See "How do I fix it?".

## Am I affected?

You are exposed if Cacti 1.2.0 through 1.2.31 runs behind nginx with PHP-FPM and nginx forwards a request for a missing PHP path to PHP-FPM instead of returning 404.

-   Cacti is version 1.2.0 through 1.2.31. The latest release, 1.2.31, is affected, and so is the develop branch.
-   nginx passes `.php` requests to PHP-FPM with `fastcgi_split_path_info` and `SCRIPT_FILENAME $document_root$fastcgi_script_name`, and the location has no file-exists check.
-   PHP's `cgi.fix_pathinfo` is 1, the default, so PHP-FPM resolves `/user_admin.php/logout.php/` to `user_admin.php`.
-   The Cacti web root is reachable by the attacker over the network.

The advisory names three exposed configurations. The first is the packaged default server of Rocky Linux 9, whose `php.conf` text also ships with Fedora, CentOS Stream and AlmaLinux. The second is nginx's published PHP example. The third is a server built from Cacti's nginx guide for Rocky Linux 9 or 10, because the packaged default server stays active on the same web root.

The researcher tested Cacti 1.2.31 on Rocky Linux 9 and Cacti 1.2.31 and develop with the CentOS Stream `php.conf`. Fedora, AlmaLinux and Rocky Linux 10 were not run, and neither were plugins or older releases.

The advisory evaluates nginx only. It does not test Apache or other web servers. Its three closed configurations are nginx with a file check, PHP-FPM with `cgi.fix_pathinfo=0`, and the EPEL package 1.2.30-2.el9 with its own nginx file.

Repology lists Cacti in 25 distribution families and 123 package entries, so an affected nginx setup can come from a distribution package rather than a source install.

![Cacti has 123 package entries across 25 distribution families; Alpine has 45, Ubuntu 16 and openSUSE 8](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9319255ca82bf6a2.svg "Figure 1: Package entries for Cacti in Repology, by distribution family. These are package entries, not installations. Source: Repology, checked December 28, 2026")

Figure 1: Package entries for Cacti in Repology, by distribution family. These are package entries, not installations. Source: Repology, checked December 28, 2026

| Branch | Affected versions | Fixed version |
| --- | --- | --- |
| 1.2.x | 1.2.0 through 1.2.31 | No fixed release |
| develop | Current develop | No fixed release |

The advisory's suggested code change is not in a release. Cacti 1.2.31 was published on 2026-06-15, and it remains the latest release as of 2026-12-28.

Read the version file in the Cacti web root. Adjust the path when Cacti is installed elsewhere.

```
cat /usr/share/cacti/include/cacti_version
cat /var/www/html/cacti/include/cacti_version
```

List the nginx PHP locations and look for the file check. A location with `fastcgi_split_path_info` is closed when it also carries an `if (!-f ...)` line or a `try_files $uri =404` line. If neither appears, treat that location as exposed.

```
nginx -T 2>/dev/null | grep -nE 'fastcgi_split_path_info|try_files|if \(!-f'
```

Read the PHP-FPM setting for the pool that serves Cacti. `php-fpm -i` prints the php.ini value, and a `php_admin_value[cgi.fix_pathinfo]` line in the pool file overrides it. Pool files sit under `/etc/php/*/fpm/pool.d/` on Debian and Ubuntu and under `/etc/php-fpm.d/` on the RHEL family. The binary is versioned on many distributions, for example `php-fpm8.4`.

```bash
php-fpm -i 2>/dev/null | grep -i 'cgi.fix_pathinfo'
grep -rn 'fix_pathinfo' /etc/php/*/fpm/pool.d/ /etc/php-fpm.d/ 2>/dev/null
```

A request shaped like the attack shows whether the path is open. A 200 that renders the Cacti user administration means PHP-FPM executed `user_admin.php` without a session. A redirect to the login page or a 404 means nginx or Cacti stopped the request.

```
curl -s -o /dev/null -w '%{http_code}\n' https://cacti.example.com/cacti/user_admin.php/logout.php/
```

## How do I fix it?

No Cacti release fixes GHSA-qpc4-4j9q-wc9g. Close the nginx path now and apply the advisory's code change if you maintain a Cacti fork.

1.  Add the file check to every nginx PHP location that can serve Cacti, including the default server, aliases and shared document roots. The snippet follows the advisory. `fastcgi_pass php-fpm;` stands for the upstream name or socket the server already uses. In a location that uses `alias`, test `$request_filename` instead of `$document_root$fastcgi_script_name` and keep the existing alias-adjusted `SCRIPT_FILENAME` value.

```powershell
location ~ \.(php|phar)(/.*)?$ {
    fastcgi_split_path_info ^(.+\.(?:php|phar))(/.*)$;
    if (!-f $document_root$fastcgi_script_name) { return 404; }
    fastcgi_intercept_errors on;
    fastcgi_index  index.php;
    include        fastcgi_params;
    fastcgi_param  SCRIPT_FILENAME  $document_root$fastcgi_script_name;
    fastcgi_param  PATH_INFO $fastcgi_path_info;
    fastcgi_pass   php-fpm;
}
```

1.  Test and reload nginx. A request with an unknown `Host` header reaches the default server for its port, so a forgotten default site can serve Cacti even when the named site is protected.

```
nginx -t && systemctl reload nginx
```

1.  If you cannot change every nginx location, set `cgi.fix_pathinfo=0` in the PHP-FPM configuration and restart PHP-FPM. This command changes every pool served by every installed PHP version on the host, so test the other applications it serves first. A `php_admin_value[cgi.fix_pathinfo]` line in the pool file overrides php.ini, so set or remove it there as well.

```
# Debian and Ubuntu path; adjust for your distribution
sed -i 's/^;\?cgi\.fix_pathinfo.*/cgi.fix_pathinfo=0/' /etc/php/*/fpm/php.ini
systemctl restart php*-fpm
```

1.  If you build Cacti from source, apply the advisory's `get_current_page()` change so Cacti decides the page from the file that runs. The researcher tested it on 1.2.31: the attack created no account and login, logout and the forced password change still worked.
2.  Remove every administrator account you did not create, and change SNMP community strings that a device page may have exposed.

The three tested configurations block the attack: nginx with the file check, PHP-FPM with `cgi.fix_pathinfo=0`, and the EPEL package 1.2.30-2.el9 with its own nginx file.

Each has limits. The nginx check must cover every server block that can serve Cacti. `cgi.fix_pathinfo=0` changes path resolution for every application in every PHP-FPM pool on the host. The Cacti code flaw stays in place until a fixed release or your own patch, so a later configuration change can reopen the path.

## What is the root cause?

Cacti decides whether a request is the login-exempt logout page from `basename($_SERVER['SCRIPT_NAME'])`, a value that comes from the request path. PHP-FPM runs a different file when the requested path does not exist.

The login gate is in `include/auth.php`. At line 58 of the 1.2.31 release, it returns before the session check when the page name is `logout.php` or `auth_changepassword.php`.

```go
/**
 * The logout page does not require authentication
 * so, short cut the process.
 */
if (get_current_page() == 'logout.php' || get_current_page() == 'auth_changepassword.php') {
    return true;
}
```

`get_current_page()` is in `lib/functions.php`. At line 4080 of the same release, it prefers `$_SERVER['SCRIPT_NAME']` and returns its base name.

```php
function get_current_page($basename = true) {
    if (isset($_SERVER['SCRIPT_NAME']) && $_SERVER['SCRIPT_NAME'] != '') {
        if ($basename) {
            return basename($_SERVER['SCRIPT_NAME']);
        } else {
            return $_SERVER['SCRIPT_NAME'];
        }
    } elseif (isset($_SERVER['SCRIPT_FILENAME']) && $_SERVER['SCRIPT_FILENAME'] != '') {
        if ($basename) {
            return basename($_SERVER['SCRIPT_FILENAME']);
        } else {
            return $_SERVER['SCRIPT_FILENAME'];
        }
    } else {
        cacti_log('ERROR: unable to determine current_page');
    }

    return false;
}
```

For `/cacti/user_admin.php/logout.php/`, PHP-FPM with `cgi.fix_pathinfo=1` walks back from the nonexistent full path to `user_admin.php`, which exists, and executes it. `SCRIPT_NAME` stays the original request path, so `basename()` returns `logout.php`. `auth.php` skips authentication, and `user_admin.php` runs.

The advisory ties the design to the repair of [CVE-2018-10059](https://appcards.ostorlab.co/cards/cve/CVE-2018-10059?utm_source=blog&utm_medium=appcards&utm_campaign=cacti-auth-bypass-ghsa-qpc4-4j9q-wc9g). That repair moved the page-name source from `PHP_SELF` to `SCRIPT_NAME` to stop a cross-site scripting flaw. `SCRIPT_NAME` can still carry text from the URL, so the new source kept a path-controlled value.

## How is it exploited?

An attacker sends an unauthenticated request whose path ends in `logout.php` but whose earlier segment names the administrative page that should run.

1.  Request `/cacti/user_admin.php/logout.php/` without a session cookie. With the exposed nginx configuration, PHP-FPM runs `user_admin.php` and Cacti sees `logout.php`, so the user list opens.
2.  Submit the new-user form to the same path, then submit the rights form that grants console access, site and device access, and settings and utilities access.
3.  Sign in with the new account and open `user_admin.php`. The account is a normal Cacti user record with administrator rights.
4.  Optionally, request `/cacti/host.php/logout.php/?action=edit&id=1` to read a device record, including its SNMP community string, without creating an account.

The advisory publishes a Docker-based `poc.sh` that runs the attack, a control with the nginx file check, and a fixed copy with the suggested change. The researcher says the vulnerable run created a marker administrator that signed in and opened the user administration.

The same advisory discloses that the researcher used Claude to review the source, write the reproducer and draft the report. The reproducer and its control run were executed in a private lab.

The public proof of concept trims to this request shape. It is not a full working script; the `poc.sh` published with the advisory carries the form fields and tokens.

```
POST /cacti/user_admin.php/logout.php/ HTTP/1.1
Content-Type: application/x-www-form-urlencoded

action=save&save_component_user=1&username=marker&...&policy_graphs=1&policy_trees=1&policy_hosts=1
```

## How does the attack flow?

The request path names a page that needs no login, while PHP-FPM executes the administrative page behind it, so Cacti's login gate never sees the administrative page.

flowchart LR A\["GET or POST  
/cacti/user_admin.php/logout.php/"\] --> B\["nginx forwards to PHP-FPM  
no file check"\] B --> C\["PHP-FPM runs  
user_admin.php"\] A --> D\["Cacti reads SCRIPT_NAME  
basename is logout.php"\] D --> E\["auth.php skips  
the login check"\] C --> F\["user_admin.php runs  
without a session"\] E --> F F --> G\["Attacker creates  
an administrator account"\]

## What can an attacker do?

An attacker without an account can create a permanent administrator of Cacti. That account can see and change every device, user and setting that an administrator can, including deleting devices and users.

The impact needs all of these conditions:

-   Cacti runs an affected version behind nginx with PHP-FPM and no file-exists check, as described in "Am I affected?".
-   The attacker can reach the Cacti web root over the network.
-   The attacker sends the request without a session, which is the normal unauthenticated case.

The advisory does not claim command execution. The demonstrated impact is the administrator account and the ability to read records such as a device with its SNMP community string. The account is an ordinary Cacti user record, so fixing nginx does not remove it. Review the user list and disable or delete accounts you did not create.

## Why does the fix work?

The suggested fix makes Cacti read the page name from `SCRIPT_FILENAME`, the file PHP-FPM actually executes, so `auth.php` sees `user_admin.php` and requires a session.

```bash
diff --git a/lib/functions.php b/lib/functions.php
index 662f2be..932f7d9 100644
--- a/lib/functions.php
+++ b/lib/functions.php
@@ -4078,6 +4078,10 @@ function get_browser_query_string() {
  * @return string  The basename of the current script file
  */
 function get_current_page($basename = true) {
+   if ($basename && !empty($_SERVER['SCRIPT_FILENAME'])) {
+       return basename($_SERVER['SCRIPT_FILENAME']);
+   }
+
    if (isset($_SERVER['SCRIPT_NAME']) && $_SERVER['SCRIPT_NAME'] != '') {
        if ($basename) {
            return basename($_SERVER['SCRIPT_NAME']);
```

The advisory tested the change on 1.2.31. The attack created no account, and login, logout and the forced password change worked. It did not run the change on develop or with plugins.

The nginx file check and `cgi.fix_pathinfo=0` work differently. They stop PHP-FPM from resolving the extra path segment to `user_admin.php`, so the administrative page never runs. Neither is a fix to Cacti: each is a configuration control, and whichever one you rely on must cover every path that can serve the application.

## How do I check if I was compromised?

Start with the Cacti user list and the web server access log. The advisory publishes no indicators of compromise, so a hit is a lead to investigate, not proof of a compromise.

List every Cacti account and look for administrators you did not create. Run the query with the database credentials from `include/config.php`.

```
mysql -u cactiuser -p -N -e 'SELECT id, username, full_name, enabled, lastlogin FROM cacti.user_auth ORDER BY id;'
```

Search the access log for a PHP file followed by another PHP file in the same path. The attack request contains `user_admin.php/logout.php/`, and variants may use another administrative page before `logout.php`.

```
grep -Ei '\.php/[^ ?]*\.php' /var/log/nginx/access.log
```

Then check the same pattern in any reverse-proxy or load-balancer log, because the request may reach Cacti through another hop. A successful attack creates an account and then signs in with it, so compare the account creation time with logins from the same address.

If a `host.php/logout.php/` request appears, treat the SNMP community strings of the devices it named as exposed and rotate them. An attempt that fails before creating an account may leave only the request line, and rotated logs cannot recover it.

## Timeline

-   2026-06-15: Cacti 1.2.31 released, the latest release as of 2026-12-28.
-   2026-12-27: GHSA-qpc4-4j9q-wc9g published at 21:40 UTC with a public proof of concept and a suggested code change.
-   2026-12-28: Public coverage reports the flaw, no CVE is assigned, and no fixed release exists.

## FAQ

### Is there a CVE for this flaw?

No. The GitHub advisory GHSA-qpc4-4j9q-wc9g is the public tracker as of 2026-12-28 and carries no CVE ID. Cacti has not assigned one.

### Is there a fixed Cacti release?

No. Cacti 1.2.31, published on 2026-06-15, is the latest release, and the develop branch still contains the old `get_current_page()` function. The advisory's suggested change is tested but not shipped.

### Does this affect Apache or another web server?

The advisory documents and tests nginx with PHP-FPM. It does not test Apache. The Cacti-side flaw is in the page-name check, so any server that executes `user_admin.php` for a path ending in `logout.php` can expose it. Test your own server configuration rather than assuming it is safe.

### Is the flaw exploited in the wild?

No confirmed attack is reported. The advisory and the public coverage reviewed on 2026-12-28 describe lab reproductions only. GHSA-qpc4-4j9q-wc9g is not in CISA KEV as of 2026-12-28; the catalog is version 2026.12.23 and has no addition after 2026-12-23.

### I applied the nginx file check. Am I safe?

The check closes this request path when it covers every nginx server block that can serve Cacti, including the default server. The Cacti code flaw remains until a fixed release or your own patch, and an administrator account created before the change still works. Review the user list after the change.

### Does cgi.fix_pathinfo=0 break other applications?

It changes path resolution for every application in every PHP-FPM pool on the host, so test the other sites those pools serve. The advisory used it as one of the three configurations that blocked the attack in its lab.

## References

-   GitHub advisory GHSA-qpc4-4j9q-wc9g, "Cacti 1.2.31 and develop: a stranger without a login creates an administrator account (nginx without a file check)", https://github.com/Cacti/cacti/security/advisories/GHSA-qpc4-4j9q-wc9g (checked December 28, 2026)
-   Cacti `include/auth.php` at release/1.2.31, https://github.com/Cacti/cacti/blob/release/1.2.31/include/auth.php (checked December 28, 2026)
-   Cacti `lib/functions.php` at release/1.2.31, https://github.com/Cacti/cacti/blob/release/1.2.31/lib/functions.php (checked December 28, 2026)
-   Cacti releases, https://github.com/Cacti/cacti/releases (checked December 28, 2026)
-   Cacti repository, https://github.com/Cacti/cacti (checked December 28, 2026)
-   Repology package data for Cacti, https://repology.org/project/cacti/versions (checked December 28, 2026)
-   The Hacker News, "Critical Cacti Flaw Lets Attackers Create Admin Accounts Without Logging In on Some Nginx Setups", https://thehackernews.com/2026/12/critical-cacti-flaw-lets-attackers.html (checked December 28, 2026)
-   Cacti nginx installation guide for Enterprise Linux, https://github.com/Cacti/documentation/blob/develop/Install-Under-Enterprise-Linux-LEMP.md (checked December 28, 2026)
-   nginx request processing documentation, https://nginx.org/en/docs/http/request_processing.html (checked December 28, 2026)
-   GitHub advisory GHSA-v3j4-242x-4vhx for CVE-2018-10059, the earlier page-name repair, https://github.com/advisories/GHSA-v3j4-242x-4vhx (checked December 28, 2026)
-   PHP manual, `cgi.fix_pathinfo`, https://www.php.net/manual/en/ini.core.php#ini.cgi.fix-pathinfo (checked December 28, 2026)
-   CISA Known Exploited Vulnerabilities catalog, https://www.cisa.gov/known-exploited-vulnerabilities-catalog (checked December 28, 2026)
