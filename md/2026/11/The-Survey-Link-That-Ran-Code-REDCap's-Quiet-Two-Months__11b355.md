---
title: "The Survey Link That Ran Code: REDCap's Quiet Two Months"
source: https://garrettstimpson.ca/posts/2026/11/21/redcap-survey-link-quiet-exploitation/
source_host: garrettstimpson.ca
clip_date: 2026-11-30T00:30:49+08:00
trace_id: 0f030e1e-1bdc-4de6-8b14-1fe02b95613e
content_hash: 2d8fdb544dc61a7fccce3bbd23d7e2fcdcacc1822791a7c98b993f18fb38b8d9
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42775244-d011-811b-b63b-f168302e2db2
ioc:
  cves:
    - CVE-2026-90817
  cwes: []
  hashes: []
  domains:
    - auto.c3pool.org
  tools: []
  techniques: []
---

Most security news is about software everyone has heard of. Browsers, firewalls, VPNs, the email gateway. This one is about software most people have never heard of, which is exactly why it deserves a few minutes of attention.

REDCap (Research Electronic Data Capture) is the survey and data collection platform built at Vanderbilt and run by a large consortium of universities, hospitals and research institutes. If you have ever filled out a clinical study questionnaire or a university research survey, there is a decent chance it was a REDCap form. The servers that host those forms often sit next to research data that is sensitive by design: health information, study records, participant details.

On November 18, 2026, CISA added **CVE-2026-90817** to its Known Exploited Vulnerabilities catalog. It is an unauthenticated remote code execution flaw in REDCap, rated CVSS 9.8. The federal remediation due date is today, November 21. CISA also flagged it for forensic triage, which is its way of saying “patching is not the end of this conversation.”

That is the headline. The more interesting story is the timeline.

## Two months in the quiet

Here is the public record, in order:

-   **September 2026.** The flaw was reported. REDCap says it shipped a fix within two days of learning about it. The CVE record was published on September 20.
-   **September 27.** Securifera, the researcher who found it, published a detailed technical write-up of the chain.
-   **October 7.** Palo Alto Networks Unit 42 reported in-the-wild exploitation: attackers hitting public REDCap servers and dropping Monero miners. Wallet telemetry showed at least four machines actively mining for the attacker.
-   **November 18.** CISA listed it as known exploited.

So the patch existed, the exploit technique was public, and real servers were being compromised for roughly six weeks before the catalog most organizations use to prioritize patching said a word about it. This is not a true zero-day in the strict sense. The vendor moved fast. But for any institution that waits for a KEV entry or a big news cycle before acting, it behaved like one.

That gap is the pattern worth remembering. Niche software in high-value places gets fixed quietly, then exploited quietly, and the public alarm arrives late.

## Who is affected

REDCap **13.3.0 and later** is affected until you are on the fixed release for your branch. The fixed releases named for this CVE are:

| Branch | Affected | Fixed |
| --- | --- | --- |
| 17.4.x Standard | 17.4.0 to 17.4.3 | 17.4.4 |
| 17.3.x LTS | 17.3.0 to 17.3.9 | 17.3.10 |
| 16.0.x LTS | 16.0.0 to 16.0.48 | 16.0.49 |
| Other branches from 13.3.0 | Check against the vendor advisory | Move to a supported branch with a fix |

There is one real prerequisite: the attacker needs a **valid public survey hash**. That sounds like a barrier until you remember what a public survey link is for. It gets emailed to participants, posted on recruitment pages, printed on flyers and shared on social media. Treat any active public survey as handing the attacker the key.

## How a survey link became code execution

I will keep this conceptual. The researcher’s write-up has the full detail, and there is no need to hand anyone a recipe. What makes the chain worth understanding is that no single step looks dramatic. It is a stack of small trust mistakes.

**1\. The same input, read two ways.** REDCap’s public survey handler has a “passthrough” feature that can load a short list of internal files. One of those files is the main application dispatcher, and it is supposed to be locked to a single harmless route (PDF generation). The allowlist check URL-decodes the parameter a second time. The route restriction does not. Send a double-encoded filename, and the allowlist sees the dispatcher while the restriction sees something else and never triggers. Nothing was traversed. An approved file was loaded with a route the code never meant to allow.

**2\. The rights were checked before anyone knew who you were.** Once inside the dispatcher, REDCap still checks user rights. But in the survey context, the rights object gets built *before* the survey respondent identity is set. The permission code treats an undefined super-user flag as the super-user case. The result: an anonymous survey respondent is evaluated as an administrator, with access to the **Data Import** tool. Because the survey context also skips the normal CSRF check on POST requests, nothing else stands in the way.

**3\. A file import that reads more than files.** The Data Import path accepts a file location from the request. Using a known PHP technique (chaining PHP stream filters to construct exact bytes from nothing), the researcher made REDCap write attacker-chosen PHP into a predictable template cache file. The next time that cached template loads, the attacker’s code runs.

Survey context, double decoding, an identity assigned one step too late, a permissive default, and a stream wrapper. Each one is a small “that’s odd.” Together they are a web shell.

The disclosure also has a modern footnote: the researcher used an AI coding agent to trace the code paths and build out the exploit after suggesting the technique. That will be a more common sentence in vulnerability reports from here on. It cuts both ways. Defenders can audit large, old codebases faster too, if they actually do it.

## What the attackers did with it

Unit 42’s report describes what landed on compromised servers. It is a useful picture of what “just a cryptominer” actually means on a box that holds research data:

-   An unauthenticated POST to the survey endpoint with the double-encoded passthrough and the Data Import route.
-   A transient Blade template web shell dropped under REDCap’s `temp/cache/` directory, running as the web server user.
-   A Base64 bash cradle executed in memory, using bash’s built-in networking instead of curl or wget.
-   Second-stage payloads disguised as `.jpg` files, with the HTTP headers stripped off and the body piped straight into bash.
-   XMRig staged in a hidden directory, launched under fake `syslog-ng` style process names.
-   A watchdog that pauses mining when someone logs in interactively, so the CPU looks normal while an admin is watching.
-   Competing miners killed, cron persistence added, an attacker SSH key appended to every reachable `authorized_keys` file, and shell history wiped.

The miner is the noisy part. The SSH keys and cron entries are the part that matters. Anyone who can append to `authorized_keys` and run code as the web user next to a research database has had more access than a mining operation needs. Removing the miner does not remove the door.

## What I would check today

If you run REDCap, or your institution does and you are not sure who owns it:

1.  **Find out what version is actually running.** Not what the ticket says. REDCap keeps each version in its own `redcap_v*` directory, and the running version is shown in the application footer. Compare it to the table above.
2.  **Upgrade to the fixed release for your branch.** REDCap is distributed as release archives to consortium members, so there is no separate patch file to apply. The fix is the upgrade.
3.  **If you cannot upgrade immediately,** disable public surveys, or block survey-context requests that reach the Data Import, Parcel and root dispatcher routes at your web server or WAF. This is a stopgap, not a fix.
4.  **Hunt in your web logs.** Look for survey requests containing `__passthru` with double-encoded values (a `%25` in the parameter) and routes like `DataImportController`. Attempts that predate your upgrade are the ones that matter.
5.  **Look for the host-level indicators Unit 42 published:**
    -   Unexpected `.bladec` files under REDCap’s `temp/cache/` directory
    -   Hidden directories under `/var/tmp/` such as `.syslog-*`, and any `xmrig` archive
    -   Processes named like `syslog-ng-<random>` or `syslog-helper` that you did not install
    -   New entries in crontabs and in any `authorized_keys` file
    -   Outbound connections to mining pools such as `auto.c3pool[.]org`
    -   Source IP `202.61.130[.]221`
6.  **Use the read-only scanner.** The CTS-IT team published [`redcap_cve_2026_90817_scan`](https://github.com/ctsit/redcap_cve_2026_90817_scan), a passive, standard-library Python script that checks the installed version and the documented indicators on the host it runs on. It sends no exploit traffic and changes nothing.
7.  **If you find anything, treat it as an incident.** Preserve logs before cleaning up. Rotate credentials the web user could read, including database credentials in REDCap’s configuration. Ask the question nobody enjoys asking: what research data could this server reach, and does anyone need to be told?

## The bigger lesson

The reason I keep writing about software like this is that it does not trend. A REDCap flaw does not have a logo, the affected admins are often a small team inside a research department, and the people whose data is on those servers will never know the product name.

That is exactly the kind of system attackers like. Small audience, valuable data, slow alarms.

The vendor did its part here: a fix in two days is genuinely good. The gap was everything after. If your patching process waits for a KEV entry, a headline, or a vendor email that lands in a shared inbox, you are giving attackers the same six weeks they got this time.

Know what you run, especially the boring things. Especially the things with a public link.

## Keep reading

-   [The water utility software that shipped a map of its own customers](https://garrettstimpson.ca/posts/2026/11/23/dorsett-infoscan-water-scada-vulnerabilities/)
-   [Someone in the next lane could touch your trailer brakes](https://garrettstimpson.ca/posts/2026/11/22/elecbrakes-trailer-brake-controller-bluetooth-flaw/)
-   [Three exploitation stories nobody is talking about](https://garrettstimpson.ca/posts/2026/11/15/three-quiet-exploitation-stories-nobody-is-covering/)
