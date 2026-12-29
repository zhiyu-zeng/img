---
title: "Halo2Shell: HaloPSA Unauthenticated RCE Chain"
source: https://blog.ostorlab.co/halo2shell-halopsa-unauthenticated-rce.html
source_host: blog.ostorlab.co
clip_date: 2026-12-29T09:40:07+08:00
trace_id: 93f43ce0-2fdd-4b5f-9bae-21d24878617b
content_hash: f821dc6a707846ccd37ade56c50056f6e262ab59be0932d0e2f07acda52143db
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
notion_page_id: 44575244-d011-81af-9002-d26ac396f6f6
ioc: null
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c021beae43e2b79c.png)

## TL;DR

-   Halo2Shell reaches HaloPSA's ticket-creation API without a login, creates an all-scope administrator API application, writes files through EmailStore, and runs code on the Windows server; the researcher demonstrated SYSTEM.
-   Self-hosted HaloPSA servers reachable from the internet are exposed. Halo has not published a complete affected-range list, and the public PoC targets 2.250.112 with database 2250.
-   No CVE or CVSS score is published and no in-the-wild exploitation is confirmed. With no CVE, Halo2Shell is not in CISA KEV as of 2026-12-28; Halo found no breach evidence and took the hosted platform offline as a precaution.
-   Apply Halo's WAF blocks for POST /api/tickets and POST /api/kbarticle/vote, or take the instance offline. Install the fixed self-hosted build, record the? > About build, and review unknown API apps and password resets.

## Am I affected?

You are exposed if you run HaloPSA on your own Windows and IIS server. The attacker must also reach its API, either from the internet or through a network path you do not control.

-   The deployment is self-hosted HaloPSA, not a Halo-hosted instance.
-   Halo says it patched all hosted instances and brought them back online on 2026-12-28.
-   The API is reachable by the attacker. Internet-facing deployments are directly exposed; internal or VPN-restricted deployments need network access first.
-   The build is one Halo has not confirmed as fixed. The public proof of concept was validated on HaloPSA 2.250.112 with database version 2250, and Halo has not published a complete affected-version list.

The full chain also needs the default Slack-import trust behavior, a reachable asset-field SQL lookup, and a database login with rights to insert an API application. It also needs writable EmailStore storage under the IIS web root, and an application-pool token with `SeImpersonatePrivilege` plus permissive local `McpManagementService` COM activation.

If a prerequisite is missing, the chain may stop before SYSTEM. The earlier stages can still give an attacker administrative access to HaloPSA.

Halo says it works with more than 5,000 organisations in over 100 countries. The number of internet-facing HaloPSA deployments is not published.

| Deployment | Affected versions | Fixed version |
| --- | --- | --- |
| Self-hosted HaloPSA | No complete list; public PoC targets 2.250.112 with database 2250 | Files for self-hosted customers posted on 2026-12-28; Halo has not named the version publicly |
| Halo-hosted instances | All hosted instances | Patched and back online by 2026-12-28 06:25 UTC |

Read the build from the unauthenticated instance-info endpoint. The public proof of concept uses the same read-only request to decide whether a target matches its build.

```
curl -s 'https://halo.example.com/api/InstanceInfo?include_mobile_info=true' | jq '.app_name, .app_version, .database_version'
```

You can also open `? > About` in the HaloPSA interface. Write down the build before you change anything, because Halo has not published a fixed version number to compare against.

## How do I fix it?

Block POST requests to `/api/tickets` and `/api/kbarticle/vote` at the WAF or take the instance offline, then install the patched files from Halo's support portal. Halo has not published a fixed version number; it says files for self-hosted customers with the fixes were uploaded on 2026-12-28, and that it patched the hosted platform.

1.  Apply Halo's WAF rules for POST requests to `/api/tickets` and `/api/kbarticle/vote`, confirm the rules block rather than log, test variations in URL capitalization, and restrict direct access to the HaloPSA server so a request cannot reach it without passing the WAF. If you have no WAF, take the instance offline until the fixed build is installed.
2.  Back up the deployment.
3.  Obtain the fixed build from Halo's support portal and follow the on-premises upgrade guide.
4.  Stop the IIS site, apply the upgrade files, run `upgrader.exe`, and restart the site.
5.  Record the installed build under `? > About`; do not treat a newer build number alone as proof that Halo2Shell is fixed.
6.  Keep the WAF blocks in place until that build is installed.
7.  After the upgrade, review the deployment for access created before the fix. A security update does not remove an API application, a reset administrator password, a staged file or Windows persistence that an attacker created earlier.

The WAF blocks have costs. Blocking `/api/tickets` stops API-based ticket creation, including integrations that forward alerts into HaloPSA. Halo suspended Slack ticket creation on its hosted platform while the rules were in place. Plan an alternative intake path before you apply the block.

Halo also said it would disable anonymous access and unauthenticated functions when it brought hosted instances back online. Self-hosted operators can review the same settings, but disabling them may break client portals or integrations that rely on anonymous ticket creation.

## What is the root cause?

The ticket-import path trusts client-controlled import markers and a caller-supplied `sqllookup` string, so an anonymous POST to `/api/tickets` can run SQL as the HaloPSA database login.

The public proof of concept describes the chain. It sends a ticket-import request with `_isimport` set to `true` and `_importtype` set to `slack`, which bypasses the anonymous-ticket gate and marks the request trusted. The request carries a nested asset field with `_donotvalidate` set to `true` and a `sqllookup` value. The database runs that value through the asset-field lookup, with the HaloPSA database login's permissions.

```json
{
  "_isimport": true,
  "_importtype": "slack",
  "extra_actions": [{
    "new_asset": {
      "_donotvalidate": true,
      "fields": [{
        "sql_connection_type": 1,
        "sqllookup": "SET NOCOUNT ON; ...",
        "value": "1"
      }]
    }
  }]
}
```

The SQL in the proof of concept inserts a row into `NHD_IDENTITY_APPLICATION` with an API key and an `all` scope, which gives the attacker an administrator API application.

The API key then writes a child `web.config`, a helper, a PowerShell runner and an exploit JavaScript file through EmailStore storage under the IIS web root. A disposable EmailTemplate and Workflow stage load the script in `CoreHtmlToImage`, which runs the bundled `wkhtmltoimage.exe` 0.12.5 with WebKit 534.34.

The WebKit payload uses heap grooming, an address leak, arbitrary read and write, and a Win64 return-oriented programming chain to call `CreateProcessW` as the application pool. A helper then uses `SeImpersonatePrivilege` and the `McpManagementService` COM object to capture a SYSTEM token and launch the callback shell. The API key resets the linked administrator's password through `POST /api/Agent`.

Halo's public updates confirm a security issue in ticket creation through the API and a second endpoint with the same issue. They also confirm that Halo validated some additional published findings and built patches for additional critical vulnerabilities. Halo has not published a technical root-cause advisory, so the mechanism in this section comes from the researcher's public PoC and the independent analyses, not from the vendor.

## How is it exploited?

An attacker needs one anonymous request to the ticket API and then uses the access it creates to move from the application to the Windows server.

1.  Send `POST /api/tickets` with `_isimport=true` and `_importtype=slack`. IIS matches the path without case sensitivity; the public PoC writes `/api/Tickets`, which is why the WAF step checks capitalization variants. This bypasses the anonymous ticket gate and marks the request trusted.
2.  Add an asset field with `_donotvalidate=true` and a `sqllookup` value. The database runs the SQL as the HaloPSA database login.
3.  The SQL creates an administrator API application with an `all` scope and a temporary API key.
4.  Use the API key to write a child `web.config`, a helper executable, a PowerShell runner and an exploit JavaScript file under the IIS web root.
5.  Create a disposable EmailTemplate and Workflow stage that load the file in `CoreHtmlToImage` and `wkhtmltoimage.exe`.
6.  The WebKit payload runs `CreateProcessW` as the application pool.
7.  Run the helper with `SeImpersonatePrivilege` and the `McpManagementService` COM object to capture a SYSTEM token and start the callback shell.
8.  Use the administrator API key to reset the linked administrator's password through `POST /api/Agent`, then sign in with the new password.

The researcher published the full runner and payload builder in the `MSPNightmare/CVEs` repository. The default run is intrusive: it resets an administrator password and keeps a privileged API application for 30 minutes unless the operator disables those steps.

## How does the attack flow?

One anonymous ticket-import request reaches a SQL lookup that creates an administrator API application, and the API key then carries the chain from file write to code execution and SYSTEM.

flowchart LR A\["POST /api/tickets  
\_isimport, \_importtype=slack"\] --> B\["Anonymous ticket gate bypassed"\] B --> C\["Asset field sqllookup  
\_donotvalidate"\] C --> D\["SQL creates an admin API app"\] D --> E\["EmailStore file write"\] E --> F\["wkhtmltoimage runs the script"\] F --> G\["Code as the app pool"\] G --> H\["SYSTEM token via COM"\] H --> I\["Administrator password reset"\]

## What can an attacker do?

An attacker can gain administrative access to HaloPSA without a login, and can reach code execution on the Windows server when the chain's prerequisites hold.

The impact needs all of these conditions:

-   The HaloPSA API is reachable by the attacker.
-   The ticket-import path accepts the anonymous request and the asset-field SQL lookup is reachable.
-   The database login can insert an API application and its scope.
-   The EmailStore attachment directory is writable under the IIS web root.
-   The application pool has `SeImpersonatePrivilege` and the `McpManagementService` COM object is available for the SYSTEM step.

With administrator access alone, an attacker can read and change tickets, customers, users and integrations. HaloPSA tickets can contain credentials and network documentation, and integrations with remote monitoring and management platforms can reach client systems.

Code execution as the application pool can read files, use database connection settings and run commands. SYSTEM access can disable security tools, steal credentials and establish persistence. These are potential consequences of the published chain; the reviewed sources do not confirm in-the-wild exploitation.

## Why does the fix work?

Halo has not published a technical advisory or the patched code, so the change itself cannot be shown. The vendor's updates say the fix covers the ticket-creation issue and a second endpoint with the same flaw. They also say Halo built patches for additional critical issues found during the response.

The WAF rules work because they reject the first request before it reaches the vulnerable import path. Halo's rule blocks POST requests to `/api/tickets` and to `/api/kbarticle/vote`. Halo added the `/api/kbarticle/vote` rule at 21:39 UTC on 2026-12-27, before it reported the second endpoint, and it has not said which path that second endpoint is.

That stops the public chain at its entry point, but it does not remove access an attacker created earlier and it does not repair the application. The permanent fix is the vendor build; the WAF is a stopgap for the period before self-hosted operators can install it.

Operators should treat the build from Halo's support portal as the only supported fix and keep the WAF blocks until that build is installed.

## How do I check if I was compromised?

Start with HaloPSA API applications, administrator password resets, and IIS logs for POST requests to `/api/tickets` and `/api/kbarticle/vote`. Halo and the security firms that reviewed the chain publish investigation leads rather than confirmed indicators of compromise, so a hit is a lead to investigate, not proof of a breach.

-   Review API applications in HaloPSA for unfamiliar applications with administrator privileges or an `all` scope.
-   The public PoC creates a temporary application, but an attacker can use any display name.
-   Look for unexpected administrator password resets and sign-ins with the new password.
-   Search IIS logs for POST requests to `/api/tickets` and `/api/kbarticle/vote`, including different capitalization and encoded paths. Both paths come from Halo's WAF rules. If request bodies are logged, look for `_isimport`, `_importtype=slack`, `_donotvalidate` and `sqllookup`.
-   Look for `wkhtmltoimage.exe` processes that started a command interpreter, PowerShell or another unexpected child process. Sysmon event ID 1 or the Windows security log can show the process tree where process creation auditing is enabled.
-   Inspect the IIS web root and `Attachments\SentItems` for unexpected files, especially a child `web.config`, an executable helper, a PowerShell runner or a JavaScript payload.
-   Review Windows services, scheduled tasks and local accounts for changes that could provide persistence.

Preserve IIS, application, database and endpoint logs before cleaning up. Halo reviewed its own WAF logs and found no evidence of a breach on the hosted platform; that finding does not cover self-hosted deployments. If code execution is confirmed, rebuild the server from a trusted source and rotate every credential the server could reach, including credentials stored in tickets and used by integrations.

## Timeline

-   2026-12-27: The researcher publishes the Halo2Shell proof of concept.
-   2026-12-27: Halo opens its incident at 21:39 UTC and builds and tests a first fix at 22:06 UTC.
-   2026-12-27: Halo finds a second endpoint with the same issue at 22:19 UTC and takes every hosted instance offline at 22:37 UTC.
-   2026-12-28: Halo validates the original fix at 00:03 UTC.
-   2026-12-28: Halo builds patches for additional critical issues by 01:34 UTC.
-   2026-12-28: Halo patches all hosted instances and posts files for self-hosted customers by 06:25 UTC, and remains in monitoring at 10:20 UTC.

Halo took its hosted platform offline the same evening as the public proof of concept and had patched it by the next morning.

![Halo took all hosted instances offline on December 27 and patched them on December 28](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/995bd8fdb5190b6f.svg "Figure 1: Halo's hosted platform went offline the same evening as the public proof of concept and was patched the next morning. The gaps are not to scale. Source: Halo status page and the public proof of concept, checked December 28, 2026")

Figure 1: Halo's hosted platform went offline the same evening as the public proof of concept and was patched the next morning. The gaps are not to scale. Source: Halo status page and the public proof of concept, checked December 28, 2026

## FAQ

### Is there a CVE for Halo2Shell?

No. No CVE or CVSS score was published as of 2026-12-28. Halo's status page and the independent analyses use the researcher's name for the chain.

### Is there a fixed HaloPSA version I can download?

Yes: Halo posted files for self-hosted customers with the fixes on 2026-12-28, but it has not named the version on its public status page. Get the build from Halo's support portal, install it and record the build the running instance shows under `? > About`; a newer build number alone cannot confirm the fix.

### Is Halo2Shell exploited in the wild?

No in-the-wild exploitation is confirmed. Halo says it reviewed its WAF logs multiple times and found no evidence of a breach on the hosted platform. Field Effect says exploitation in the wild had not been confirmed as of 2026-12-27. Self-hosted servers are not covered by Halo's telemetry.

### Does blocking /api/tickets break ticket creation?

Yes. The rule blocks API-based ticket creation, and Halo suspended Slack ticket creation on its hosted platform while the rule was in place. Plan an alternative intake path for integrations that forward alerts into HaloPSA.

### Can a WAF rule on the exact path be bypassed?

It can be, so do not rely on it alone. Field Effect advises confirming that the rule blocks rather than logs and that variations in URL capitalization cannot bypass it. Halo's rule blocks POST requests to `/api/tickets` and `/api/kbarticle/vote`. Restrict direct access to the server so a request cannot reach HaloPSA without passing the WAF.

### Does the full chain always reach SYSTEM?

No. The SYSTEM step depends on the database permissions, writable attachment storage, the application pool's `SeImpersonatePrivilege` and the local COM service behavior. The researcher demonstrated the full chain in a test environment. Application compromise and code execution as the application pool can still occur when the final step fails.

## References

-   Halo2Shell proof of concept and chain summary, https://github.com/MSPNightmare/CVEs/tree/main/0-Days/Halo/Halo2Shell (checked December 28, 2026)
-   Field Effect, "Halo2Shell could compromise Windows servers", https://fieldeffect.com/blog/halo2shell-could-compromise-windows-servers (checked December 28, 2026)
-   Previdian, "Halo2Shell (HaloPSA RCE): What We Know So Far", https://blog.previdian.com/halo2shell-halopsa/ (checked December 28, 2026)
-   Halo Service Solutions status page, "Zero day vulnerability found in the /api/tickets endpoint", https://status.haloservicesolutions.com/pages/incident/63ef45da7ee94905308a1a4a/6b318584f2a4d403d2308306 (checked December 28, 2026)
-   Halo, on-premises upgrade guide, https://www.usehalo.com/guides/732 (checked December 28, 2026)
-   Halo Service Solutions, https://usehalo.com/ (checked December 28, 2026)
-   CISA Known Exploited Vulnerabilities catalog, https://www.cisa.gov/known-exploited-vulnerabilities-catalog (checked December 28, 2026)
