---
title: SOGo File Read in mailcow Exposes Every Mailbox
source: https://blog.ostorlab.co/sogo-file-read-mailcow-every-mailbox.html
source_host: blog.ostorlab.co
clip_date: 2026-12-30T16:05:37+08:00
trace_id: 4780d622-805e-424b-8a5a-2334e78a849a
content_hash: c5581ae5ce8981fcd43b178106fd394ec0eeabd01fdf9c6353e554244675a20a
status: synced
tags:
  - 漏洞分析
  - 安全工具
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: "**TL;DR：** mailcow 2026-12b 修复了 SOGo 资源处理器无需登录的文件读取：构造的资源名会越出 WebServerResources，读到 Dovecot 主凭证，凭此可登录服务器上任意邮箱。"
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44675244-d011-8152-a228-c03f056b870f
ioc:
  cves:
    - CVE-2026-160954
  cwes: []
  hashes:
    - 3f9f2e92f6a50708ab1e357248b5aa71629960b7
    - f096112c0b70acd8b21e2b4fe0e8a8e425ea60ab
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** mailcow 2026-12b 修复了 SOGo 资源处理器无需登录的文件读取：构造的资源名会越出 WebServerResources，读到 Dovecot 主凭证，凭此可登录服务器上任意邮箱。
> 
> - **影响范围：** 所有默认启用 SOGo 的 mailcow 部署（2026-12a 及更早）都受影响；修复镜像是 `sogo:5.12.14-2` 和 `dovecot:2.3.21.1-7`。漏洞版与修复版都显示 SOGo 5.12.14，版本号看不出差别；mailcow 之外的 SOGo 尚无发布版修复，补丁只在 SOPE master 的 3f9f2e92、f096112c 两个提交里。
> - **根因：** `requestHandlerPathArray` 只按 `/` 拆分请求路径，而 GNUstep 路径方法把 `\` 也当分隔符，于是 `..\..\..\etc\sogo\sogo.conf` 仍算单个资源名，`pathForResourceNamed:` 把它解析到资源目录之外；补丁新增 `_isUnsafeResourcePathComponent`，拒绝含 `/`、`\`、`.`、`..` 的组件。
> - **利用链：** 无需账号或会话即可读 SOGo 容器内文件，取到内部 Dovecot 主凭证（如 `/etc/sogo/sieve.creds`），再以 master user 登录 Dovecot 接管任意邮箱；手动设置的 `DOVECOT_MASTER_PASS` 不限于 SOGo 容器，泄露后影响更大。
> - **修复：** 运行 `./update.sh` 升到 2026-12b 并重建 sogo、dovecot 容器后，master 凭证还被限制为仅本机与 SOGo 容器可用；如果无法更新，可设 `SKIP_SOGO=y`（会停用 webmail、CalDAV、CardDAV、ActiveSync）或添加 nginx 规则，拦截 `%5c`、`%00`、`..`、首段 `%2f` 等路径形态，但规则只是过滤，并非修复。
> - **检测与现状：** 查日志中 `/SOGo/WebServerResources/` 下含 `%5c`、`%2f`、`%00`、`%2e` 或 `..` 的请求，并查 Dovecot 中来自 `127.0.0.1`、`::1` 和 SOGo 容器地址之外的 master 登录；项目已称有在野利用报告，但未公布请求内容、PoC 或 IOC，也没有 CVE 或 CVSS 评分，未列入 CISA KEV。

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/193882dfedc8071e.png)

## TL;DR

-   mailcow 2026-12b fixes an unauthenticated file read in SOGo's resource handler. A crafted name escapes WebServerResources and reaches the Dovecot master credential that opens every mailbox. mailcow published it on 2026-12-28.
-   Every mailcow installation with SOGo enabled, the default, is affected. Both vulnerable and fixed builds report SOGo 5.12.14, so the version string does not show the fix. SOGo outside mailcow has no fixed release.
-   No CVE or CVSS score is published; mailcow titles the release "Critical security update". mailcow says it has reports that the bug is already being exploited. It is not in CISA KEV as of 2026-12-29.
-   Update to mailcow 2026-12b and recreate the SOGo and Dovecot containers. Change a manually set `DOVECOT_MASTER_PASS`. If you cannot update, disable SOGo or apply the project's nginx rules; see "How do I fix it?" for what each option misses.

## Am I affected?

You are exposed if a mailcow installation with SOGo enabled answers the web interface and still runs the pre-2026-12b SOGo and Dovecot images.

-   The deployment is mailcow-dockerized, not another SOGo installation. mailcow enables SOGo by default, and the project says all installations with SOGo enabled are affected.
-   The SOGo container runs an image older than 2026-12b. The fixed images are `ghcr.io/mailcow/sogo:5.12.14-2` and `ghcr.io/mailcow/dovecot:2.3.21.1-7`; the previous release, 2026-12a, shipped `5.12.14-1` and `2.3.21.1-6`.
-   The web interface is reachable by the attacker, directly or through a reverse proxy. The file read needs no login.

The warning names no oldest affected version. mailcow's 2026-12 and 2026-12a releases, from 2026-12-16 and 2026-12-17, do not contain the fix, and older installations are covered by the same advice.

| Deployment | Affected | Fixed |
| --- | --- | --- |
| mailcow with SOGo enabled | 2026-12a and earlier | 2026-12b (`sogo:5.12.14-2`, `dovecot:2.3.21.1-7`) |
| mailcow with `SKIP_SOGO=y` | Not exposed through SOGo | No change needed for this flaw |
| SOGo outside mailcow | 5.12.14 and earlier | No release; the fixes are on the SOPE master branch |

A version check inside the container will not show the gap. Both the vulnerable and the patched mailcow images report SOGo 5.12.14; the difference is in the SOPE code and in the Dovecot image.

```bash
cd /opt/mailcow-dockerized
docker compose images sogo-mailcow dovecot-mailcow
docker inspect --format '{{.Config.Image}}' "$(docker compose ps -q sogo-mailcow)"
grep -E '^SKIP_SOGO=' mailcow.conf
```

The `docker compose images` output shows the image tag each container uses. Treat `5.12.14-1` or an older tag as vulnerable, and `5.12.14-2` as the first fixed SOGo image.

## How do I fix it?

Update mailcow to 2026-12b, which rebuilds both containers from images that carry the SOPE patches and restrict the internal master login. Then change a manually set Dovecot master password.

1.  In the mailcow-dockerized directory, run `./update.sh` and let it pull and recreate the containers. The release notes title the update "Critical security update, please update now".
2.  Confirm the running containers use `ghcr.io/mailcow/sogo:5.12.14-2` and `ghcr.io/mailcow/dovecot:2.3.21.1-7`. Pulling an image is not enough; the containers must be recreated.
3.  If `DOVECOT_MASTER_PASS` is set in `mailcow.conf`, change it after the update and apply the change with `docker compose up -d`. A password that mailcow generated itself needs no action, because mailcow generates a new internal credential every time Dovecot restarts.
4.  Keep logs and, if you suspect the file read was used, follow the checks in "How do I check if I was compromised?" before you remove anything.

Outside mailcow there is no packaged release: build SOPE from the master branch or cherry-pick commits 3f9f2e92 and f096112c, then rebuild SOGo against it.

If you cannot update now, mailcow gives two workarounds. Neither fixes SOGo; they remove the path to it or filter the requests.

-   Set `SKIP_SOGO=y` in `mailcow.conf` and run `docker compose up -d`. This turns off webmail, CalDAV, CardDAV and ActiveSync. It removes the exposure, but users lose those services until SOGo is back.
-   Create `data/conf/nginx/site.sogo-workaround.custom` with the project's rules and run `docker compose restart`. The rules block four request shapes: encoded backslashes, encoded null bytes, `..` path segments and an encoded slash in the first segment.

```powershell
if ($request_uri ~* "^[^?]*(\x5c|%5c|%255c|%00)") { return 403; }
if ($request_uri ~* "^[^?]*(/|%2f|%252f)(\.|%2e|%252e){2}(/|%2f|%252f|;|\?|$)") { return 403; }
if ($request_uri ~* "^/*[^/?]*(%2f|%252f)") { return 403; }
```

The nginx rules are a filter in front of a still-vulnerable SOGo. They cover the request shapes the project knows about, not every possible encoding, and they do not repair the master-credential wiring. A manually set `DOVECOT_MASTER_PASS` keeps its wider reach until it is changed.

## What is the root cause?

The SOGo resource handler builds a filesystem path from a request component and never checks that the component is a single file name. A resource name containing backslash-separated `..` segments therefore climbs out of the WebServerResources directory, and the handler returns the file it finds.

SOGo serves static resources through SOPE's `WOResourceRequestHandler`. The handler asks the request for `requestHandlerPathArray`, which splits the path on `/` only. A backslash stays inside one component.

```
// sope-appserver/NGObjWeb/WOResourceRequestHandler.m, SOPE-5.12.14
  if ([handlerPath count] > 1) {
    NSString *lang;
    lang      = [handlerPath objectAtIndex:0];
    lang      = [lang stringByDeletingPathExtension];
    languages = [NSArray arrayWithObject:lang];
    languages = [languages arrayByAddingObjectsFromArray:languages];
    resourceName = [handlerPath objectAtIndex:1];
  }
  else {
    languages    = [_request browserLanguages];
    resourceName = [handlerPath objectAtIndex:0];
  }

  resourcePath = [[app resourceManager]
                       pathForResourceNamed:resourceName
                       inFramework:nil
                       languages:languages];
```

`pathForResourceNamed:` appends the name to the WebServerResources path and checks whether the result exists. On GNUstep, the path methods treat `\` as a separator as well as `/`. A name such as `..\..\..\etc\sogo\sogo.conf` is still one component after the split, but the filesystem lookup resolves it outside the resources directory. The handler then reads the file with `dataWithContentsOfFile:` and returns it.

The same patch set also fixes an off-by-one in `NGUnescapeUrlBuffer`. A string ending in `%` and a single hex digit made the decoder read the terminating NUL and step beyond it. That is a second hardening, not the file-read path. The same commit stops `stringByDecodingBase64` from calling `abort()` when decoded bytes start with a NUL, so Basic credentials such as `AAAA` no longer kill the worker.

mailcow's second layer is the Dovecot master login. SOGo receives an internal master credential so it can run Sieve and synchronisation jobs, and a Dovecot master user can sign in as any mailbox. The 2026-12b update writes that credential into `dovecot-master.passwd` with `allow_nets=127.0.0.1/32,::1/128,<IPV4_NETWORK>.248/32` and accepts it only from localhost and the SOGo container.

## How is it exploited?

1.  The attacker sends an unauthenticated request to SOGo's WebServerResources handler. The resource name carries `..` segments separated by backslashes, encoded where the front end requires it.
2.  `requestHandlerPathArray` splits the request path on `/`, so the backslash-separated sequence remains a single resource name.
3.  `pathForResourceNamed:` appends that name to the WebServerResources directory. GNUstep's path methods treat the backslashes as separators, so the resolved path leaves the directory.
4.  The handler reads the resolved file and returns it in the HTTP response.
5.  The attacker reads a file that contains SOGo's internal Dovecot master credential, such as the Sieve credentials file that mailcow writes for SOGo.
6.  With the master credential, the attacker authenticates to Dovecot as a master user and selects any mailbox on the server.

mailcow says it has reports that the bug is already being exploited, but it has not published the request contents, a proof of concept or indicators of compromise. There is no public exploit code to reproduce here.

## How does the attack flow?

The request never passes a login, and the file it returns holds the credential that turns a web-server file read into access to every mailbox.

## What can an attacker do?

An attacker who reaches the handler can read files inside the SOGo container. In mailcow, the files that matter include the internal Dovecot master credential, and that credential lets the attacker open every mailbox on the server.

-   The attacker needs no account or session. The file read happens before any login.
-   The attacker must reach the SOGo web interface, directly or through the reverse proxy.
-   The impact depends on what the container holds. mailcow says the information in the reachable files can give access to every mailbox; it has not published which files or how many servers were hit.
-   A manually set `DOVECOT_MASTER_PASS` in `mailcow.conf` is not limited to the SOGo container, so a leaked manual password has wider reach than the generated one.

The project has not reported that mail was read, how many servers were attacked, or what the attack requests contained. Those facts are unknown, not established as harmless.

## Why does the fix work?

The fix rejects a resource name or language component that is not a single path component: it refuses `/`, `\`, `.` and `..` before the name reaches `pathForResourceNamed:`.

```objectivec
--- a/sope-appserver/NGObjWeb/WOResourceRequestHandler.m
+++ b/sope-appserver/NGObjWeb/WOResourceRequestHandler.m
@@ -36,6 +36,17 @@
 @end

+static BOOL _isUnsafeResourcePathComponent(NSString *_component) {
+  if ([_component length] == 0)
+    return NO;
+  if ([_component rangeOfString:@"/"].location != NSNotFound)
+    return YES;
+  if ([_component rangeOfString:@"\\"].location != NSNotFound)
+    return YES;
+  return ([_component isEqualToString:@"."]
+          || [_component isEqualToString:@".."]);
+}
+
 @implementation WOResourceRequestHandler
@@ -80,11 +91,19 @@
     languages    = [_request browserLanguages];
     resourceName = [handlerPath objectAtIndex:0];
   }
-  
-  resourcePath = [[app resourceManager]
-                       pathForResourceNamed:resourceName
-                       inFramework:nil
-                       languages:languages];
+
+  /* A resource name (and the language) is a single path component: reject
+     any path separator, '/' or '\' (a separator for GNUstep's path methods),
+     and "." / "..", so that the path can't leave the resource directories. */
+  if (_isUnsafeResourcePathComponent(resourceName)
+      || ([handlerPath count] > 1
+          && _isUnsafeResourcePathComponent([handlerPath objectAtIndex:0])))
+    resourcePath = nil;
+  else
+    resourcePath = [[app resourceManager]
+                         pathForResourceNamed:resourceName
+                         inFramework:nil
+                         languages:languages];
```

The check is complete for this handler: every path from the request to `pathForResourceNamed:` passes through it, and both the resource name and the language component are checked. The second layer is mailcow's Dovecot change. It limits the generated master credential to localhost and the SOGo container. A file read no longer yields a credential that works from an arbitrary host.

The SOGo project has not shipped these patches in a release. Alinto's release list still ends at 5.12.14, from 2026-11-24, so mailcow cherry-picked the SOPE commits. A SOGo deployment outside mailcow has no fixed release to install.

## How do I check if I was compromised?

No indicators of compromise are published for this flaw. The useful checks are the web logs for traversal-shaped requests and the Dovecot logs for master-user logins that did not come from the SOGo container.

-   Search the nginx and SOGo access logs for requests under `/SOGo/WebServerResources/` that contain `%5c`, `%2f`, `%00`, `%2e`, or a `..` segment. Decode the path before you judge it; a hit is a lead, not proof.
-   Search Dovecot logs for master-user logins from addresses other than `127.0.0.1`, `::1` and the SOGo container's address in the mailcow network (`<IPV4_NETWORK>.248`). The generated credential is accepted only from those addresses after 2026-12b, so a successful master login from another container in the internal network is also significant.
-   Check when the files that hold the master credential were last read: `/etc/sogo/sieve.creds` and `/etc/dovecot/dovecot-master.passwd` inside the containers. Access times are often disabled, so an empty result does not clear the server.
-   Review mailcow's web-server logs for a burst of requests to the same resource path with different encodings, and for requests that returned a non-resource file.

The attack reports mailcow cites do not include request contents or victim counts. A failed attempt may leave only a 403 or a 404, and the project's nginx rules return 403 for the shapes they know.

## Timeline

-   2026-12-02: SOPE commit 3f9f2e92 adds the resource name and path check.
-   2026-12-09: SOPE commit f096112c fixes the URL decoder's end-of-string read and the base64 abort.
-   2026-12-16 and 2026-12-17: mailcow releases 2026-12 and 2026-12a without the SOPE fixes.
-   2026-12-28: mailcow releases 2026-12b with the fixes and says it has reports of exploitation.
-   2026-12-29: The Hacker News reports the warning.
-   2026-12-29: No SOGo release contains the patches; 5.12.14 remains the latest.

![The SOPE fixes were public for 26 days before mailcow shipped them](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/564e6ebacbbd73e8.svg "Figure 1: The resource-path check landed on 2026-12-02, the decoder fix on 2026-12-09, and mailcow shipped both in 2026-12b on 2026-12-28. Source: SOPE commits, the mailcow 2026-12b release and The Hacker News, checked December 29, 2026")

Figure 1: The resource-path check landed on 2026-12-02, the decoder fix on 2026-12-09, and mailcow shipped both in 2026-12b on 2026-12-28. Source: SOPE commits, the mailcow 2026-12b release and The Hacker News, checked December 29, 2026

## FAQ

### Is this the same flaw as CVE-2026-160954?

No. [CVE-2026-160954](https://appcards.ostorlab.co/cards/cve/CVE-2026-160954?utm_source=blog&utm_medium=appcards&utm_campaign=sogo-file-read-mailcow-every-mailbox) is the SQL injection in the SOGo login cookie, fixed in 5.12.13. This is a different flaw in the resource handler, and 5.12.14 does not fix it.

### Does upgrading SOGo to 5.12.14 fix it?

No. SOGo 5.12.14, released on 2026-11-24, predates both SOPE fixes. A SOGo deployment outside mailcow has no release with the fix; the patches are on the SOPE master branch.

### Is there a CVE for this flaw?

No. No CVE identifier or CVSS score is published as of 2026-12-29. mailcow calls the release a critical security update, but that is the project's description, not a scored severity.

### Is the flaw exploited in the wild?

mailcow says it has reports that the bug is already being exploited. It has not published the reports, the request contents or indicators of compromise, so the scale is unknown.

### Does SKIP_SOGO=y remove the exposure?

Yes, it turns SOGo off. It also turns off webmail, CalDAV, CardDAV and ActiveSync, so it is a stopgap until 2026-12b is installed.

### Do the nginx rules fully fix it?

No. They block the encodings and path shapes the project knows about, in front of a still-vulnerable SOGo. The fix is the 2026-12b image pair; the rules are for the time before you can update.

## References

-   mailcow, "2026-12b" release, published 2026-12-28 15:11 UTC (checked December 29, 2026): https://github.com/mailcow/mailcow-dockerized/releases/tag/2026-12b
-   mailcow, pull request #7866, "\[SOGo\]\[Dovecot\] Apply SOPE fixes and restrict the internal master login", merged 2026-12-28 (checked December 29, 2026): https://github.com/mailcow/mailcow-dockerized/pull/7866
-   SOPE, commit 3f9f2e92f6a50708ab1e357248b5aa71629960b7, "fix(ui): check the ressource name and path", 2026-12-02 (checked December 29, 2026): https://github.com/Alinto/sope/commit/3f9f2e92f6a50708ab1e357248b5aa71629960b7
-   SOPE, commit f096112c0b70acd8b21e2b4fe0e8a8e425ea60ab, "fix(core): stop URL unescaping at the end of the string and never abort on base64 decoding", 2026-12-09 (checked December 29, 2026): https://github.com/Alinto/sope/commit/f096112c0b70acd8b21e2b4fe0e8a8e425ea60ab
-   SOGo, "SOGo v5.12.14 released", 2026-11-24 (checked December 29, 2026): https://www.sogo.nu/news/2026/sogo-v51214-released.html
-   SOGo, "SOGo v5.12.13 released", 2026-11-04 (checked December 29, 2026): https://www.sogo.nu/news/2026/sogo-v51213-released.html
-   The Hacker News, "mailcow Warns of Attacks Targeting SOGo Flaw That Can Expose Every Mailbox on a Server", 2026-12-29 (checked December 29, 2026): https://thehackernews.com/2026/12/mailcow-warns-of-attacks-targeting-sogo.html
-   Docker Hub, `mailcow/sogo` image, 27,686,945 pulls (checked December 29, 2026): https://hub.docker.com/r/mailcow/sogo
-   GitHub, `mailcow/mailcow-dockerized`, 13,998 stars (checked December 29, 2026): https://github.com/mailcow/mailcow-dockerized
-   CISA Known Exploited Vulnerabilities catalog (checked December 29, 2026): https://www.cisa.gov/known-exploited-vulnerabilities-catalog
