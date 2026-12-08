---
title: 【GitHub】Secure your repository in two minutes with gh secure
source: https://blog.github.com/security/secure-your-repository-in-two-minutes-gh-secure/
source_host: blog.github.com
clip_date: 2026-12-09T06:22:25+08:00
trace_id: 3cc132c8-5c0f-43c0-a720-142958ae919f
content_hash: 728bdd4d26c01d763e4cbebe01bf61008e2eeb8d057e938b02fe35d2880c8a96
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43075244-d011-8104-a12f-cbaa507bb7f2
ioc:
  cves:
    - CVE-2024-35181
    - CVE-2024-35182
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Maintainers care about security, but we hear again and again they often aren’t sure where to get started. You shouldn’t need a tour of repository settings to turn on basic security protections. [`gh secure`](https://gh.io/gh-secure), a free GitHub CLI extension from the GitHub Security Lab, checks what’s enabled and helps you configure what’s missing.

## Getting started

With administrator access to a public repository, you can use gh secure to configure these five security features: branch protection, private vulnerability reporting, secret scanning with push protection, Dependabot alerts and security updates, and code scanning with CodeQL.

To get started, install with `gh extension install GitHubSecurityLab/gh-secure` and run `gh secure --yes`

`gh secure` does not change your source code, only the repository settings. Enabling Dependabot, secret scanning, and code scanning will notify you when there are security issues in your codebase that need attention, but will not change your code without your approval.

You can preview every change without applying any by running with the `--dry-run` option.

Earlier this year, GitHub published ["6 security settings every GitHub maintainer should enable this week"](https://blog.github.com/security/6-security-settings-every-github-maintainer-should-enable-this-week/). It's a good list, and `gh secure` covers most of the same ground without the clicking.

The rest of this post goes through the five settings `gh secure` activates, what each one does, and what an attacker can do to your project when it's off.

![A graphic showing the five features enabled by gh secure](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/99941c15ae7629dd.png)

## Branch protection: What it stops

In 2021, an attacker pushed a backdoor into PHP’s source code under the commit message `[skip-ci] Fix typo`. Maintainers caught and reverted it before a release—but the malicious code had already reached the development branch. ([php.watch](https://php.watch/news/2021/03/git-php-net-hack))

You shouldn’t have to watch every push to protect your project. Require a reviewed pull request so someone checks the change before it lands, not after.

If the repo already has active rulesets, `gh secure` warns you before enabling legacy branch protection. It asks rather than quietly stack rules you didn't want.

## Private vulnerability reporting: What it adds

A vulnerability reporter shouldn’t have to open a public issue just to ask where to report a security bug. Private vulnerability reporting (PVR) gives them a confidential channel in your repository, with structured fields for the details, proof of concept, and impact you need to assess it.

With PVR enabled, anyone can file a confidential report on a public repo. No email hunt, no public issue. PVR doesn't only help maintainers by preventing zero-day leaks, but it also helps them receive high-quality information from the reporters thanks to [structured forms](https://github.blog/changelog/2026-10-01-structured-forms-for-private-vulnerability-reports/).

## Secret scanning and push protection: What they block

In Uber’s 2014 breach, an attacker used an access key an engineer had posted publicly on GitHub to reach driver data. A credential in a repository can give someone access well beyond your code. ([FTC press release](https://www.ftc.gov/news-events/press-releases/2018/04/uber-agrees-expanded-settlement-ftc-related-privacy-security))

Push protection blocks pushes containing supported secret types before they land. Secret scanning also checks repository history. If a credential has already leaked, revoke or rotate it; deleting it from the latest commit isn’t enough. `gh secure` will activate the protection for your public repositories, where leaking a secret is more critical. Private repositories aren’t a safe place to store credentials either.

## Dependabot: Alerts and security updates

A fix for the Apache Struts vulnerability used in the notorious Equifax breach was available months before the attack. It hadn’t been applied.

It's the class of failure Dependabot targets: a published advisory, an available fix, and a vulnerable version still in production. Dependabot alerts flag known vulnerabilities in supported dependencies, and security updates can open a pull request with a fix. But maintainers still need to review, test, merge, and actually deploy it.

## Code scanning with CodeQL: What it finds

The GitHub Security Lab team found SQL injection in Meshery using CodeQL's SQL injection query. We sent the advisory on February 12, 2024, and the vulnerabilities were patched on February 18, tracked as CVE-2024-35181 and CVE-2024-35182. ([advisory](https://securitylab.github.com/advisories/GHSL-2024-013_GHSL-2024-014_Meshery))

That's the pattern code scanning targets: a class of bug that a query can recognise, flagged in your project and in your pull requests. It also covers unsafe GitHub Actions workflow patterns, which matters because workflows are code with credentials attached.

Findings show up as alerts. They don't block merges unless you configure that separately.

## Frequently asked questions

### How do I quickly enable all the free security scanning features on my repo?

GitHub Security Lab's `gh secure` extension does it in two commands: `gh extension install GitHubSecurityLab/gh-secure`, then `gh secure`. It walks you through five settings: branch protection, private vulnerability reporting, secret scanning with push protection, Dependabot alerts and security updates, and code scanning with CodeQL. Secret scanning, code scanning and Dependabot are free for public repositories. If you want to see every change before it happens, run `gh secure --yes --dry-run` first.

### How do I set up branch protection rules to prevent insecure merges?

`gh secure` enables branch protection as one of its five settings. Branch protection may require contributors to open pull requests instead of pushing directly to the default branch, and a required review gives a second person the chance to catch a bad commit before it reaches the main branch. If your repo already has active rulesets, `gh secure` asks before enabling legacy branch protection, so you don't end up with overlapping rules.

### What are the best practices for securing an open source project?

Start with the controls that match the failures described above: a second look on changes, a private way for researchers to report bugs, a block on secrets before they land, patched dependencies, and code scanning. Those map to the five settings `gh secure` turns on. It's a starting point, not a full security program. GitHub's list of six settings, linked at the top of this post, also includes adding a `SECURITY.md` file, which `gh secure` doesn't do.

If you find something confusing or missing, open an issue in [GitHubSecurityLab/gh-secure](https://github.com/GitHubSecurityLab/gh-secure).

The post [Secure your repository in two minutes with gh secure](https://blog.github.com/security/secure-your-repository-in-two-minutes-gh-secure/) appeared first on [The GitHub Blog](https://blog.github.com/).
