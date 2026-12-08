---
title: Apereo CAS Theme Header SpEL Injection RCE, Linked to Three Intrusions
source: https://blog.ostorlab.co/apereo-cas-theme-header-spel-injection-rce.html
source_host: blog.ostorlab.co
clip_date: 2026-12-09T02:33:15+08:00
trace_id: e6faa715-4c36-4d74-af12-6cbbb37f5d06
content_hash: 9970cc9b78867faae31f9616876060c8f65579563cca13b0a666c0b5e6871714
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
notion_page_id: 43075244-d011-81df-9c53-ee73125508a7
ioc:
  cves:
    - CVE-2026-41901
    - CVE-2026-52910
  cwes: []
  hashes:
    - a69d65015a03d12c92875baf311ff000f7937089aeda55165d17fc1208dacc6b
  domains: []
  tools: []
  techniques: []
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1df849cc326e840d.png)

## TL;DR

-   Apereo CAS 7.3.x reads an unauthenticated `theme` header and passes the value into Thymeleaf, where it can run as a Spring Expression Language expression on the CAS server.
-   Every CAS 7.3.x deployment before 7.3.8.3 is exposed when the public login endpoint is reachable. The advisory says the default setup is enough.
-   CrowdStrike assesses the flaw as the likely initial vector in three intrusions from 2026-10-04 to 2026-10-09. No CVE is assigned, and it is not in CISA KEV as of 2026-12-07.
-   Upgrade to 7.3.8.3, restrict egress, and hunt for the published indicators on CAS hosts. "How do I fix it?" has the upgrade and containment steps.

## Am I affected?

You are exposed if all of these hold:

-   The deployment runs Apereo CAS 7.3.x before 7.3.8.3.
-   The public login endpoint accepts requests from untrusted networks.
-   The deployment uses the default theme configuration, which includes the request-header theme resolver. The advisory states: "You are affected if you simply run CAS."

The advisory lists only 7.3.x. It says versions outside that branch that remain in an active maintenance cycle are not affected on a best-effort basis. The project reports the issue fixed in 7.3.8.3, a patch release it describes as a drop-in replacement.

| Branch | Affected versions | Fixed version |
| --- | --- | --- |
| 7.3.x | 7.3.x before 7.3.8.3 | 7.3.8.3 |

Check the version in the overlay, in the built WAR, and in any running container:

```bash
grep '^cas.version' gradle.properties
unzip -l /path/to/cas.war | grep -i 'thymeleaf-3'
docker exec <container> sh -c 'find / -name "thymeleaf-3*.jar" 2>/dev/null'
docker exec <container> sh -c 'find / -name "cas.war" 2>/dev/null'
```

The `unzip -l` command shows the bundled Thymeleaf version. A 7.3.x WAR that bundles `thymeleaf-3.1.3.RELEASE.jar` or `thymeleaf-3.1.4.RELEASE.jar` carries the vulnerable dependency. A WAR at 7.3.8.3 bundles `thymeleaf-3.1.5.RELEASE.jar`.

## How do I fix it?

Upgrade the CAS overlay to 7.3.8.3, rebuild the WAR, and redeploy every node. The advisory documents the overlay change and publishes 7.3.8.3 as the fixed release.

1.  In the CAS overlay, set the version in `gradle.properties`:

`properties cas.version=7.3.8.3`

1.  Rebuild the overlay:

`bash ./gradlew clean build`

1.  Deploy the new WAR to every CAS node. For containers, rebuild or pull the image that contains 7.3.8.3 and recreate the container. Pulling a new image without recreating the container leaves the old process running.
    
2.  Verify the deployed WAR no longer bundles the vulnerable Thymeleaf release:
    

`bash unzip -l /path/to/cas.war | grep -i 'thymeleaf-3'`

The CAS advisory lists no workaround for the injection. Until the upgrade is deployed, apply the containment controls CrowdStrike recommends, and treat them as limits on post-exploitation rather than a fix:

1.  Restrict outbound access from CAS instances with an egress allowlist.
2.  Monitor for anomalous child processes spawned by the Java CAS process.
3.  Run CAS in a minimal container with only the runtime dependencies it needs.
4.  Disable or restrict interpreters such as JShell and Python where operations do not require them.

## What is the root cause?

Apereo CAS resolves the active theme from a request header, and the default resolver returns that header value without validation. The value then becomes part of the Thymeleaf template name that CAS renders.

The default resolver is `RequestHeaderThemeResolver`. Its `resolveThemeName` method reads the configured header and returns it unchanged:

```kotlin
// core: support/cas-server-support-themes-core/src/main/java/org/apereo/cas/services/web/RequestHeaderThemeResolver.java, v7.3.8.2, lines 22-25
public String resolveThemeName(final HttpServletRequest request) {
    val theme = request.getHeader(this.themeHeaderName);
    return StringUtils.defaultIfBlank(theme, getDefaultThemeName());
}
```

Line 23 reads the header named by `themeHeaderName`. Line 24 returns it unless it is blank. There is no allowlist, no length limit, and no escaping of expression syntax.

The header name comes from the theme configuration. `ThemeProperties.paramName` defaults to `theme`:

```
// api: api/cas-server-core-api-configuration-model/src/main/java/org/apereo/cas/configuration/model/support/themes/ThemeProperties.java, v7.3.8.2
private String paramName = "theme";
```

`CasThemesAutoConfiguration` builds the resolver chain with the header resolver enabled:

```
// support/cas-server-support-themes/src/main/java/org/apereo/cas/config/CasThemesAutoConfiguration.java, v7.3.8.2, lines 98-107
val header = new RequestHeaderThemeResolver(casProperties.getObject().getTheme().getParamName());
header.setDefaultThemeName(defaultThemeName);

val chainingThemeResolver = new ChainingThemeResolver();
chainingThemeResolver
    .addResolver(cookieThemeResolver)
    .addResolver(sessionThemeResolver)
    .addResolver(header)
    .addResolver(serviceThemeResolver)
    .addResolver(fixedResolver);
```

Line 98 passes the configured parameter name to the header resolver. Line 105 puts that resolver in the default chain. Because the default parameter name is `theme`, a request header named `theme` selects the theme for the request.

CAS then uses the theme when it resolves the Thymeleaf template. `ThemeFileTemplateResolver` interpolates the raw theme into the template resource name:

```kotlin
// support/cas-server-support-thymeleaf-core/src/main/java/org/apereo/cas/web/view/ThemeFileTemplateResolver.java, v7.3.8.2, lines 40-47
val request = HttpRequestUtils.getHttpServletRequestFromRequestAttributes();
val themeName = this.themeResolver.resolveThemeName(request);

if (StringUtils.isNotBlank(themeName)) {
    val themeTemplate = String.format(resourceName, themeName);
    LOGGER.trace("Computing template resource [{}]...", themeTemplate);
    return super.computeTemplateResource(configuration, ownerTemplate, template,
        themeTemplate, characterEncoding, templateResolutionAttributes);
}
```

Line 41 resolves the theme from the current request. Line 44 inserts it into the resource name with `String.format`, and line 46 uses the result as the template to resolve. The theme value is never checked against a list of known themes before it reaches Thymeleaf.

The CAS advisory describes the rest of the chain: the value "reaches Thymeleaf as part of a view name and can invoke Thymeleaf's Webflow expression parser. This turns a template expression into unrestricted Spring expression evaluation and ultimately command execution with the privileges of the CAS service account."

The expression evaluation itself is the Thymeleaf flaw. The 7.3.8.2 release bundled Thymeleaf 3.1.3.RELEASE, which is affected by GHSA-c9ph-gxww-7744, CVE-2026-41901. That advisory says the library "fails to properly neutralize specific constructs" in restricted-expression contexts, so unsanitized values used in those contexts can reach server-side template injection. The CAS theme header is exactly such an unsanitized value. Thymeleaf 3.1.5 fixes the flaw.

## How is it exploited?

An unauthenticated attacker sends one request to the public CAS login endpoint with a crafted `theme` header, and the CAS service account runs the resulting expression.

1.  The attacker sends a request to the login endpoint with a `theme` header whose value contains expression syntax.
2.  `RequestHeaderThemeResolver.resolveThemeName` returns the header value because it only applies `defaultIfBlank`.
3.  CAS inserts the value into the Thymeleaf template name with `String.format`.
4.  Thymeleaf 3.1.3 evaluates the value through its Webflow expression parser, and the restricted-expression mode fails to reject the syntax.
5.  The expression runs as Spring Expression Language with the CAS service account's privileges.
6.  The attacker uses the command execution to start a reverse shell or harvest credentials.

No public proof of concept exists for the CAS issue, and neither Apereo nor CrowdStrike published exploit code. The exact request and payload are not public. These steps follow the advisory's description of the entry point and the Thymeleaf advisory's description of the expression bypass.

## How does the attack flow?

A request header named `theme` becomes part of a Thymeleaf template name, escapes the restricted-expression sandbox, and runs as the CAS service account.

RequestHeaderThemeResolver returns it unchanged

Theme becomes part of the template name, no validation

Thymeleaf 3.1.3 restricted-expression bypass (CVE-2026-41901)

SpEL runs as the CAS service account

Command execution and credential theft

## What can an attacker do?

An unauthenticated network attacker who can reach the login endpoint can run commands as the CAS service account. The advisory says the attack needs no credentials or secrets. It also needs no user interaction. Optional CAS modules are not required, and neither are writable files or outbound connections.

CrowdStrike documented the impact across three intrusions. In the first, against a U.S. logistics company, the actor dumped the LDAP directory and overwrote four account passwords. It also generated SSO tickets for six downstream applications.

In the second, against a multinational insurance company, the actor exfiltrated about 9,000 TOTP seeds from the Oracle multi-factor authentication database. The same theft took Kerberos keytabs and SAML signing keys. It also took OAuth and JWT signing material.

In the third, against a U.S. insurance company, the actor performed Kerberoasting against six service accounts and extracted a LAPS password. It also exfiltrated a wildcard TLS certificate private key.

The actor also attempted a Linux kernel local privilege escalation and container escape with CVE-2026-52910. CrowdStrike found no evidence that the attempt succeeded. The same report says the actor tried to log in to VMware vCenter through its REST API.

The exploitation conditions are the same as the exposure conditions in "Am I affected?". The attacker needs network access to the public login endpoint, and the CAS default theme configuration supplies the rest.

## Why does the fix work?

The only functional change in the fixed release is the Thymeleaf version, and that upgrade removes the expression bypass that the theme header reaches. The 7.3.8.2 to 7.3.8.3 diff contains two changes: the project version and the Thymeleaf pin.

```
# gradle/libs.versions.toml, v7.3.8.3
-thymeleaf = "3.1.3.RELEASE"
+thymeleaf = "3.1.5.RELEASE"

# gradle.properties, v7.3.8.3
-version=7.3.8.2
+version=7.3.8.3
```

Thymeleaf 3.1.5 is the release that fixes GHSA-c9ph-gxww-7744, CVE-2026-41901. That advisory says version 3.1.5 fixes the incomplete neutralization of constructs that escaped restricted-expression contexts. Because CAS passes the raw theme value into Thymeleaf, removing the bypass removes the path from the header to SpEL execution.

The fix is complete for this issue because the advisory designates 7.3.8.3 and the release contains the dependency upgrade. It does not add CAS-side validation of the theme header.

The protection comes from Thymeleaf's expression restrictions, so keep the CAS dependency current. Thymeleaf published further expression-restriction advisories in November 2026 with 3.1.6 and 3.1.7, and CAS deployments should track the current CAS release for those updates.

## How do I check if I was compromised?

CrowdStrike's report gives the following indicators for the campaign, and a CAS host that matches any of them should be treated as compromised. No signature for the exploit request itself is public.

-   C2 server: `84.75.40[.]95`, used on ports 8443 and 8444.
-   Exploit binary: `/tmp/poc` with SHA-256 `a69d65015a03d12c92875baf311ff000f7937089aeda55165d17fc1208dacc6b`, and the log `/tmp/poc.log`.
-   SSH persistence: the key comment `root@blackfyre` in the `tomcat` user's `authorized_keys`.
-   Command token: `KANAL-TEST-blackfyre` in process command lines.

Run these checks on every CAS host:

```bash
grep -R "root@blackfyre" /home/*/.ssh/authorized_keys /root/.ssh/authorized_keys
sha256sum /tmp/poc 2>/dev/null
ls -l /tmp/poc.log 2>/dev/null
ss -tnp | grep '84.75.40.95'
ps -eo pid,ppid,user,args | grep -i '[j]ava.*cas'
ps -eo args | grep -E '[j]shell|[p]ython3'
```

The `ps` checks find the Java CAS process and any JShell or Python process on the host. CrowdStrike recommends monitoring for anomalous child processes of the Java CAS process, because the actor's commands spawned as children of the CAS process.

The theme header is the documented entry point, so review reverse-proxy and CAS access logs for requests to the login endpoint that carry a `theme` header with expression syntax. A hit is a lead to investigate, not proof, because a failed attempt may leave no trace. The report shows the actor checked `/tmp/poc.log` while debugging the kernel exploit, but it found no evidence that the attempt succeeded.

## Timeline

-   2026-04-21: Thymeleaf 3.1.5 is released with the fix for CVE-2026-41901.
-   2026-05-04: The Thymeleaf advisory GHSA-c9ph-gxww-7744 is published.
-   2026-09-04: Anonymous researchers report the CAS theme-header issue to the Apereo CAS project.
-   2026-09-08: CAS 7.3.8.3 is committed, upgrading Thymeleaf from 3.1.3.RELEASE to 3.1.5.RELEASE.
-   2026-10-04 to 2026-10-09: CrowdStrike observes three intrusions that it assesses used the CAS flaw as the likely initial vector.
-   2026-12-07: CrowdStrike publishes its analysis and recommends that Apereo request a CVE.

The Thymeleaf advisory came in May 2026, the CAS fix in September, and the first intrusion 26 days after the fix.

![The Thymeleaf advisory in May 2026, the CAS fix in September, and the first intrusion 26 days later](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/024db267108a0a80.svg "Figure 1: From the Thymeleaf advisory to the CAS patch and the first intrusion. Source: Apereo CAS advisory, Thymeleaf GHSA-c9ph-gxww-7744 and CrowdStrike, checked December 7, 2026.")

Figure 1: From the Thymeleaf advisory to the CAS patch and the first intrusion. Source: Apereo CAS advisory, Thymeleaf GHSA-c9ph-gxww-7744 and CrowdStrike, checked December 7, 2026.

## FAQ

### Is there a CVE for the Apereo CAS issue?

No. The CAS project published a CVE-less advisory, and CrowdStrike says the CAS vulnerability has no assigned CVE and recommended that Apereo request one. The underlying Thymeleaf flaw that the fixed release addresses is CVE-2026-41901.

### Which CAS versions are affected?

CAS 7.3.x before 7.3.8.3 is affected. The advisory lists only 7.3.x and says other versions in an active maintenance cycle are not affected on a best-effort basis. There is no fixed release for a 7.3.x deployment other than 7.3.8.3.

### Was the flaw exploited in the wild?

CrowdStrike assesses that it was the likely initial vector in three intrusions between 2026-10-04 and 2026-10-09. The report says the initial vector was not directly observed, but the commands spawned as children of the Java CAS process and one case re-exploited the same CAS instance. The three intrusions are confirmed; the initial vector is the assessment.

### Is it in CISA KEV?

No. The CAS issue has no CVE, so it cannot appear in the KEV catalog, and the catalog has no Apereo CAS entry as of 2026-12-07. The underlying Thymeleaf CVE-2026-41901 is also not in KEV as of that date.

### Do I need configuration changes after upgrading?

No configuration change is required. The CAS project describes 7.3.8.3 as a drop-in patch release: change `cas.version`, then rebuild and redeploy. Review any custom Java components that overwrite CAS internals, because the advisory warns that such overlays can conflict with upstream changes.

### What if I cannot upgrade immediately?

The CAS advisory lists no workaround. Apply the containment controls in "How do I fix it?" and restrict egress from the CAS host. Also monitor the host for the indicators in "How do I check if I was compromised?". Those controls reduce the impact after exploitation but do not close the injection.

## Find exposed CAS deployments with Ostorlab

Ostorlab's [web application deep scan](https://www.ostorlab.co/product/web_agentic_deep_scan) exercises login surfaces and API endpoints for injection issues. It can inventory the CAS deployments in your estate while you schedule the 7.3.8.3 upgrade, so you know which login endpoints are reachable from the internet.

## References

-   Apereo CAS project, "Apereo CAS project vulnerability disclosure", published 2026-09-08 (checked December 7, 2026): https://apereo.github.io/2026/09/08/vuln/
-   CrowdStrike Counter Adversary Operations, "LLM-Assisted Campaign Against Apereo CAS Demonstrates Iterative AI Capabilities", published 2026-12-07 (checked December 7, 2026): https://www.crowdstrike.com/en-us/blog/crowdstrike-observed-llm-assisted-campaign-against-apereo-cas/
-   GitHub Advisory Database, "Sandboxed Thymeleaf expressions vulnerable to improper recognition of unauthorized syntax patterns", GHSA-c9ph-gxww-7744, published 2026-05-04 (checked December 7, 2026): https://github.com/advisories/GHSA-c9ph-gxww-7744
-   CVE Program, "CVE-2026-41901", published 2026-05-04 (checked December 7, 2026): https://www.cve.org/CVERecord?id=CVE-2026-41901
-   Apereo CAS, release v7.3.8.3, commit "upgrade thymeleaf", 2026-09-08 (checked December 7, 2026): https://github.com/apereo/cas/releases/tag/v7.3.8.3
-   Apereo CAS, source at v7.3.8.2, `RequestHeaderThemeResolver.java` (checked December 7, 2026): https://github.com/apereo/cas/blob/v7.3.8.2/support/cas-server-support-themes-core/src/main/java/org/apereo/cas/services/web/RequestHeaderThemeResolver.java
-   Apereo CAS, source at v7.3.8.2, `ThemeFileTemplateResolver.java` (checked December 7, 2026): https://github.com/apereo/cas/blob/v7.3.8.2/support/cas-server-support-thymeleaf-core/src/main/java/org/apereo/cas/web/view/ThemeFileTemplateResolver.java
-   Apereo CAS, source at v7.3.8.2, `CasThemesAutoConfiguration.java` (checked December 7, 2026): https://github.com/apereo/cas/blob/v7.3.8.2/support/cas-server-support-themes/src/main/java/org/apereo/cas/config/CasThemesAutoConfiguration.java
-   Apereo Foundation, "Central Authentication Service (CAS)" program page (checked December 7, 2026): https://www.apereo.org/programs/software/cas
-   CISA, Known Exploited Vulnerabilities catalog (checked December 7, 2026): https://www.cisa.gov/known-exploited-vulnerabilities-catalog
-   Red Hat, "CVE-2026-52910" (checked December 7, 2026): https://access.redhat.com/security/cve/cve-2026-52910
