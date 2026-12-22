---
title: Prove who can reach what
source: https://xbow.com/blog/prove-who-can-reach-what
source_host: xbow.com
clip_date: 2026-12-22T08:38:15+08:00
trace_id: 3215fe3d-196d-49cd-ac96-7d712c6902fb
content_hash: a6edace24cfc463c053189b9b2745dee5cebead354636cf50a1b972fef708485
status: synced
tags: []
series: null
feed_source: XBOW·漏洞利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 43e75244-d011-813a-8a9f-dea06fdb68cd
ioc: null
---

Give XBOW more than one account, and it proves when one user can reach another user's data. Multiple credential sets and IDOR testing are now generally available.

* * *

**The news:** multiple credential sets and insecure direct object reference (IDOR) testing are now generally available (GA) to all XBOW customers, along with four vulnerability classes.

**For your team:** you give XBOW up to five test accounts, and it proves what each one can reach.

## One login is not enough

Your application passed its last pentest. Then a customer emails support with a screenshot of another customer's invoice. They changed one number in the URL.

That request does not look like an attack. It carries no payload, and your application returns no error. The session is valid, and the application does what its code says. The flaw is a missing check: your application did not ask if this user owns that invoice.

A test that signs in with one account has little to compare, because each record the account opens looks like its own. Proof takes two accounts, a record that belongs to one of them, and a request from the other. Skilled testers do this work by hand. It takes time, so it tends to reach the crown jewels and stop there. The rest goes untested.

When one customer reads another customer's data, you have a breach to report.

## You tell XBOW who is who

With [multiple credential sets](https://docs.xbow.com/console/how-to/work-with-multiple-credential-sets/), an assessment uses up to five test accounts. For each one, you write a role description in plain words, such as "Store manager with access to the admin panel and their own personal data." XBOW uses those descriptions to learn who should see what.

XBOW [recommends three accounts](https://docs.xbow.com/console/guidance/protecting-assets#creating-additional-accounts-for-idor-testing) to start:

The primary account decides how much XBOW discovers. An administrator lets XBOW find and attack more pages. A regular user limits discovery, and the findings are closer to what a regular user can exploit. Include one administrator in the set in both cases, so XBOW can identify privileges and create the resources it needs for testing.

Use dedicated test accounts. The first time you add a second account, the Console asks you to confirm that you want to test access between accounts.

Three credential sets on one asset. Each role description tells XBOW what that account should see.

## XBOW attacks from each account

The primary account handles discovery and runs all attack methods. XBOW uses the other accounts to plan and perform [IDOR attacks](https://docs.xbow.com/console/how-to/define-authentication/#add-extra-credentials-for-idor-analysis), and any account can play the attacker or the victim.

XBOW attacks from each account and compares what it reaches. For example, the employee account goes after the store manager's payroll export, and one store manager goes after the other's customer list. When either request succeeds, XBOW has a finding.

XBOW detects cross-user data leaks, privilege escalation and authorization flaws that a test with one account cannot see.

You confirm IDOR testing the first time you add a second credential set.

## The finding comes with proof

An IDOR finding ships with the exploit, the request, the response and the steps to reproduce it. Your developer reruns the request and knows which check to add.

Farzan Karimi, Deputy CISO at Moderna, described what that proof changes: "Before XBOW, we had a huge volume of findings which made remediation difficult. With XBOW, every finding comes with an exploit proof. That tells us exactly what to fix first."

Once your team deploys the fix, run [Verify Fix](https://xbow.com/blog/verify-fix-now-shows-its-work). XBOW retries the original request and variations of it, then records the outcome on the finding.

An IDOR finding with the request, the response and the steps to reproduce it.

## Four vulnerability classes move to GA

The IDOR class is now GA, and three more classes move with it:

XBOW agents confirm findings in these four classes, and each finding ships with its evidence. The [vulnerability classification reference](https://docs.xbow.com/console/reference/vulnerability-classification/) lists the validation method for each class XBOW tests.

## Get started

![Sarah Hyatt](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/633b13ee4a103858.webp)

If you run XBOW, pick the asset that holds the most customer data. Create two more test accounts, [add them as credential sets](https://docs.xbow.com/console/how-to/work-with-multiple-credential-sets/#add-a-credential-set), write a role description for each and start an assessment.

If you're evaluating XBOW, run it beside your current testing and compare what each proves. Start with an asset where one customer must not see another customer's data.

[Get a demo](https://xbow.com/demo)
