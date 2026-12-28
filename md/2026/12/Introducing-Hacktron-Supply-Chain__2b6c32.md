---
title: Introducing Hacktron Supply Chain
source: https://www.hacktron.ai/blog/introducing-supply-chain
source_host: www.hacktron.ai
clip_date: 2026-12-28T16:59:35+08:00
trace_id: 3fc8b332-375e-4528-bca5-b2d57938c755
content_hash: 56c2a0fce17f252bb8c95b6f3ee426da86a7366ab66321b224760446fd41c0b9
status: synced
tags: []
series: null
feed_source: Hacktron·漏洞/利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 44475244-d011-8135-bdd4-f35c896da23b
ioc:
  cves:
    - CVE-2025-55182
    - CVE-2025-66478
    - CVE-2026-140097
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Fix exploitable CVEs in your dependencies.

Your software composition analysis (SCA) tool flags the same vulnerable package version in two repositories. Can an attacker exploit it in both?

Today, we’re introducing Hacktron Supply Chain to answer that question. When a new CVE is published, Hacktron traces how each application uses the package and checks whether an attacker can trigger the vulnerability. You see the exact files and lines behind each result. Select Remediate and Hacktron opens a pull request with the fix.

Here’s the new Supply Chain tab on the dashboard of a demo organisation. Both repositories use Vite 7.3.7, but only the storefront exposes the vulnerable server to the network.

![The Supply Chain tab for a demo organisation. CVE-2026-140097 in Vite is marked Affected in the storefront repository and Not affected in the docs repository.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ed942b7b80763a7a.webp)

The Supply Chain tab for a demo organisation. CVE- 2026- 140097 in Vite is marked Affected in the storefront repository and Not affected in the docs repository.

## See which repositories are affected

Two repositories can use the same vulnerable version when only one of them is exploitable. [React2Shell](https://react.dev/blog/2025/12/03/critical-security-vulnerability-in-react-server-components) ([CVE-2025-55182](https://www.cve.org/CVERecord?id=CVE-2025-55182 "CVE-2025-55182, Critical severity, CVSS 3.1 10.0, Meta")) is a well-known example. It let an unauthenticated attacker run code on the server through React Server Components, and it was rated 10.0, the highest severity score. In [Next.js](https://nextjs.org/blog/CVE-2025-66478), versions 15 and 16 were affected, but only in applications that used the App Router. An application on the same version that used the Pages Router wasn’t affected.

To know which applications to patch first, you had to look at the code as well as the version. Hacktron does that for each repository when a new CVE is published, so your team can start with the ones attackers could exploit.

[CVE-2026-140097](https://github.com/vitejs/vite/security/advisories/GHSA-p4f5-76q4-ffq7) in Vite is a more recent example. It lets an unauthenticated attacker run code through a development server that’s open to the network. It’s fixed in Vite 7.3.8 and is on CISA’s list of known exploited vulnerabilities (KEVs).

In the demo organisation, the storefront and docs repositories both use Vite 7.3.7. The storefront repository sets `server.host` to `true`, so its development server listens on every network interface and Hacktron marks it as Affected. The docs repository only runs its development server on localhost, so it’s marked as Not affected.

Each result lists the files and lines it’s based on:

![The result for CVE-2026-140097 in the storefront repository, with evidence from vite.config.ts line 7, package.json line 7 and package-lock.json line 13906.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f16e4f58c660ad44.webp)

The result for CVE- 2026- 140097 in the storefront repository, with evidence from vite.config.ts line 7, package.json line 7 and package-lock.json line 13906.

## New CVEs are checked for you

Hacktron watches for new CVEs, so your team doesn’t have to. The checks run in CVE watch, a built-in automation that’s on by default. It reads the dependency files in the root folder of each enabled repository and checks them on a schedule:

-   New critical and high-severity CVEs are checked every 6 hours, and so are new CVEs in CISA’s [KEV catalogue](https://www.cisa.gov/known-exploited-vulnerabilities-catalog), regardless of severity.
-   Medium-severity CVEs are checked every week.
-   Low-severity and informational CVEs are off by default. An admin can include them in the weekly checks.

CVE watch looks for CVEs published in the last 3 weeks. Once Hacktron has a result for a package in a repository, it skips repeat checks for that CVE.

If you’re already a customer, your results are in the Supply Chain tab. Open Run history to see the date and result of every check.

![CVE watch run history for the demo organisation, listing each CVE with its status, repository, time, duration and credits spent.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/22ee519b227a0d21.webp)

CVE watch run history for the demo organisation, listing each CVE with its status, repository, time, duration and credits spent.

## From finding to merged fix

When Hacktron finds an exploitable CVE, it creates a finding. Select [Remediate](https://www.hacktron.ai/docs/platform/automations/remediation#remediate-a-finding) to open a pull request with the fix, or ask your coding agent to fix it through [MCP](https://www.hacktron.ai/docs/mcp).

If you’re an admin, you can also [turn on automatic remediation](https://www.hacktron.ai/docs/supply-chain/remediation#turn-on-automatic-remediation) in **CVE watch → Settings**.

![The Actions section in CVE watch settings with Allow automatic remediation switched on.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b17db309f364cc90.webp)

The Actions section in CVE watch settings with Allow automatic remediation switched on.

Use an existing rule or [set up a remediation automation](https://www.hacktron.ai/docs/platform/automations/remediation#run-remediation-automatically) to choose which new findings Hacktron fixes. For example, you can have Hacktron open a pull request for every new critical finding in your storefront repository. Your team reviews and merges each fix.

Once the fix is merged, Hacktron marks the finding as resolved and links the pull request:

![Activity on the storefront finding. Hacktron opened pull request 412 and changed the status from Open to Resolved after it was merged into main.](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ab0fd5514fe14fe2.webp)

Activity on the storefront finding. Hacktron opened pull request 412 and changed the status from Open to Resolved after it was merged into main.

## Get started

Each check uses automation credits. Existing customers have already received $100 in automation credits (10,000 credits). New customers get the same when they start a trial by 31 January 2027.

[Start a trial](https://app.hacktron.ai/auth/signup), [book a demo](https://www.hacktron.ai/contact?for=supply-chain) or [learn more about Supply Chain](https://www.hacktron.ai/products/supply-chain).
