---
title: "Detecting OS vulnerabilities: the problems we faced and how we solved them in Kaspersky VM"
source: https://securelist.com/operation-system-vulnerability-management/122477/
source_host: securelist.com
clip_date: 2026-12-24T16:51:35+08:00
trace_id: 8e7b7e93-55ff-4dee-9d7d-0288578924d7
content_hash: ff628fb8b0a2edb4b2284a878b908fcadd8a9f3f4ba9e943b6f4de910d26729c
status: synced
tags: []
series: null
feed_source: Kaspersky Securelist
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44075244-d011-81ea-8813-c43af7561b0a
ioc:
  cves:
    - CVE-2025-21204
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3aba7cd8bf8c3bd3.jpg)

In vulnerability management, you want the most complete software inventory you can get for the system. Different types of software, however, may call for different approaches to detection logic. In this article, we’ll focus on operating systems. The operating system is the foundation of a host’s software stack, so it’s the logical place to start.

At first glance, finding vulnerabilities in an operating system and its components looks almost trivial. For each vulnerability (or group of vulnerabilities covered by a single advisory), you need to:

1.  Pull the vendor’s security advisory
2.  Identify the affected OS version
3.  Retrieve the version installed on the host
4.  Compare the two
5.  List the vulnerabilities that affect the software on the host

In the case of Windows, this model nearly worked. But with minimal detection logic, we suddenly got a suspiciously huge number of identified vulnerabilities. On closer inspection, many turned out to be false positives, some came with no clear remediation guidance, and others had little to do with the host’s actual state. Clearly, just parsing advisories and comparing versions wasn’t enough.

## Detecting Windows vulnerabilities: a model that was almost simple

To detect Windows vulnerabilities, we relied mainly on two data points:

-   The product version
-   The installed KB updates

The base logic went like this: if a host ran an affected OS version and lacked at least one of the updates designed to fix the vulnerability, it was considered applicable. Our main data source was the Microsoft Security Response Center (MSRC).

On paper, it all made sense. The advisory lists the product, the range of affected versions, and the update that fixes the issue. All that’s left is to collect data from the host and check it against the source. But even this fairly straightforward model soon revealed quirks we had to deal with separately.

### Where Windows keeps track of installed KB updates

The first challenge was inventorying the updates installed on the system. As it turned out, Windows has no single location that holds a complete list of updates. Depending on the update type, installation method, and system state, the information could be stored in different places. We ended up pulling data on installed KB updates from just about everywhere we could:

-   The registry
-   The various sources WMI draws on, such as system APIs and third-party applications
-   The local update database and connected servers, accessed through Windows Update API COM objects
-   Event logs and ETL files

Each source only gave part of the picture. Even after combining everything, we still couldn’t be sure we’d caught every update on the system. Nevertheless, the combined results were good enough for real-world detection.

Tracking down update data gets to the heart of a major vulnerability management problem: even accurate vulnerability data is useless if your inventory doesn’t give you a precise enough picture of the system.

### A single KB isn’t enough

Cumulative updates were the next hurdle. If a vendor advisory lists a specific KB as the fix, a system missing that KB isn’t necessarily vulnerable. A newer update can incorporate fixes from an earlier one. Therefore, a check like “The system must have KB1234567 installed” would be incorrect.

The valid logic is closer to this:

```
The system must have KB1234567 installed

or any KB update that includes the fixes from KB1234567
```

To make this work, you need to map each update’s chain of superseding and cumulative updates. We used the Microsoft Update Catalog to map the relationships between KB updates. But this data wasn’t perfect either:

-   Some KB updates, such as KB5121576, had no description page.
-   Some links to related updates were broken.
-   Some pages lacked details needed for vulnerability checks, such as the software version that includes the update.

Parsing the HTML pages was also too slow to run regularly.

As a result, we faced uncertainty on two fronts. For one, we couldn’t guarantee we’d collected every single KB update from the host. For another, we couldn’t always be sure we’d mapped the full chain of related updates. Where the two overlap, you risk a false positive. And once that happens, there’s no fixing it automatically: someone has to manually analyze the specific OS version and update chain.

### Additional remediation steps

Building KB chains wasn’t the only task that required manual analysis. Fixing some vulnerabilities takes more than installing the latest version. For example, remediating CVE-2025-21204 requires creating an `inetpub` folder with the appropriate permissions.

To identify these cases, we used an LLM that analyzed the remediation instructions in the original security advisory and tried to determine whether they described optional risk-reduction measures or actions required to fix the vulnerability. When additional steps were mandatory, we had to manually implement a specific check for the vulnerability to make detection more comprehensive and accurate.

### Incomplete or inaccurate MSRC data

Another challenge was that MSRC data was often incomplete or incorrect. For example:

-   The advisory doesn’t specify which version contains the fix.
-   The advisory lists the wrong version for the fix.
-   The advisory misspells the product name.

Unfortunately, these issues are common. Microsoft occasionally corrects individual errors, but its knowledge base still contains a lot of inaccurate and incomplete information. As a result, we have to consult additional sources to find missing information and correct errors. For example, we can look up versions of operating systems and other Microsoft software, such as Microsoft Office and SQL Server, by KB number on support.microsoft.com. We can also find.NET versions on GitHub.

To avoid false positives for products with different marketing version labels, such as Windows 11 22H2 and 23H2, we need to identify the earliest vulnerable version. The advisories didn’t always include this information, so we built our own reference database of versions across different products. Even so, many data errors still require custom logic for individual cases, along with a multilayered filtering and alerting system to flag issues for manual resolution.

### How Microsoft names its products

Normalizing product names was another challenge. We compiled a list of products mentioned in MSRC advisories. We expected the list to be at least reasonably consistent. In practice, different advisories sometimes used different names for the same product. Some advisories listed the edition separately, others specified the installation type or update branch, and others omitted some of those details. It was sometimes difficult to tell whether two different names referred to two different products or were simply variants for the same one.

So we added a separate normalization layer between the MSRC data and our detection logic. We mapped the names from the advisories to our own product model before matching them against inventory data.

Overall, the Windows ecosystem proved relatively straightforward. Even there, identifying vulnerable software versions required a combination of several independent techniques.

### How Kaspersky Vulnerability Management detects Windows vulnerabilities today

After resolving the issues we encountered while developing the Windows detection logic, we arrived at the following workflow, presented below in simplified form:

1.  Collect the operating system version from the host
2.  Collect KB data from multiple sources
3.  Normalize the inventory data
4.  Load the MSRC data
5.  Normalize the product and update data
6.  Build chains of KB updates that fix the vulnerabilities
7.  Compare the host’s OS version and installed updates against those KB chains

Final logic:

```
The host OS is vulnerable if it's running an affected version and none of the fixing KB updates are installed.
```

## Detecting vulnerabilities in Linux

Our original vulnerability detection model stopped working almost as soon as we began developing the detection logic for Linux. With Windows, the mapping is straightforward: a specific OS version is vulnerable, and a specific KB update fixes it. On Linux, an OS vulnerability usually means a kernel vulnerability. The kernel is packaged, and package names and versions vary by distribution, branch, architecture, and vendor update model.

So instead of this simple model:

```
OS version → update
```

we ended up with this:

```
distribution → kernel package → package version → affected version range
```

### Why we didn’t use BDU data for Linux

Linux has no single knowledge base or update source, so we needed the most complete Linux vulnerability data source we could find. One obvious option was the Data Security Threats Database (BDU) maintained by Russia’s FSTEC (Federal Service for Technical and Export Control). But its data wasn’t precise enough to automatically detect vulnerable Linux systems.

The main problem with the BDU was that it did not accurately specify affected versions. A BDU advisory might list a specific Ubuntu version as vulnerable. But the vendor’s original advisory showed that only certain versions of specific kernel packages were affected.  
Consider [BDU:2015-12128](https://bdu.fstec.ru/vul/2015-12128), which lists Ubuntu 15.10 as an affected version. That wording is nearly useless for VM detection. It doesn’t answer the key questions:

-   Which package is vulnerable?
-   Which version contains the fix
-   What should we recommend to users?
-   Does the vulnerability affect the specific kernel running on that system?

Recommending that someone “upgrade to a different version of Ubuntu” doesn’t solve the problem either. Similar entries can also appear for current releases of the distribution. The vulnerability affects a specific kernel, not the operating system as a whole, so it’s the kernel that needs updating. Therefore, we can use this data as a reference, but not as a ready-made basis for automated detection.

For similar reasons, we decided not to use BDU as a source for several other operating systems. Still, the BDU remains valuable to us because it provides the most comprehensive information on Russian software.

### What we count as a Linux vulnerability

Before we get into how vulnerability detection works, we need to agree on the terminology. In [Kaspersky VM](https://www.kaspersky.com/enterprise-security/vulnerability-management?icid=gl_sl_vuln-mng-in-post-lnk_sm-team_5ff736b6775fb751), we define a Linux OS vulnerability as a vulnerability in its main kernel. A system may also contain other vulnerable packages, including older installed kernels. We use our standard vulnerable software detection process for those packages.

When checking the operating system for vulnerabilities, we look at:

-   The name of the main kernel package
-   The installed version of that package

This is the pair we match against kernel vulnerability data.

To make that match, we needed the vendor’s list of vulnerable packages and the affected version ranges. Open Vulnerability and Assessment Language (OVAL) met that need. Most Linux vendors publish their vulnerability data in this format.

### OVAL: ready-to-use detection logic from vendors

By the time we began developing Linux detection logic, we already had experience with OVAL: we had previously used it to [build a module for checking regulatory compliance](https://habr.com/ru/companies/kaspersky/articles/1113108/) in Kaspersky Vulnerability Management. OVAL seemed like the most suitable format for vulnerability data for several reasons. First, the distribution vendor publishes the data directly. Second, OVAL doesn’t just describe the vulnerability. It provides ready-to-use detection logic in the form of:

-   Definitions
-   Tests
-   Objects
-   States
-   Version comparisons
-   Additional applicability conditions

Third, we were familiar with the standard and its data model.

The next steps seemed straightforward: take the OVAL data, extract the package name and vulnerable version range, normalize the data, and use it in our engine. But once again, we found that a shared standard doesn’t guarantee a uniform approach.

### One standard, many implementations

At the time of writing, we supported OVAL data sources for several ecosystems and distributions:

-   RED OS
-   ALT Linux
-   Astra Linux
-   CentOS
-   Debian
-   Ubuntu
-   Red Hat Enterprise Linux (RHEL)
-   Oracle Linux
-   openSUSE
-   SUSE Linux Enterprise Server (SLES)
-   Rocky Linux
-   ROSA Linux

On paper, they all follow the same standard. In practice, though, we had to develop separate static-analysis logic for almost every data source.

OVAL is extensible. Vendors can add their own fields and tags, and they often do. Vendors differ in how they represent even relatively standard data like CVSS scores.

The situation is a little better when it comes to detecting vulnerabilities in installed packages: vendors use the relevant OVAL elements – definitions (rules), tests (conditions), objects, and states (object states) – as intended, and these elements vary only slightly. Even so, vendors still differ in how they structure rules, specify conditions, and use additional attributes.

We ended up with a shared framework and a set of vendor-specific handlers instead of a single universal parser.

### Main problem: OVAL is designed to be executed

OVAL is a language for describing checks intended to run directly on the target system. Kaspersky VM works differently: it separates data collection from vulnerability detection. A lightweight inventory scanner runs on the host. It quickly collects the system information it needs and sends that relatively small amount of data to the server. The server handles the more complex processing and stores the vulnerability database:

```
host inventory

+

normalized vulnerability database

=

detection result
```

This approach keeps the load on endpoints low, reduces the amount of data sent, and lets us update the detection logic centrally. Running the full OVAL evaluation on the host would increase its workload and require us to deploy the OVAL processing logic there as well.

Building our own OVAL engine would be costly. Integrating OpenSCAP, an existing technology for working with OVAL, into a commercial product from a company that specializes in information security would also bring its own technical, licensing, and certification challenges.

That is why we needed static analysis of OVAL data. The challenge is that some Linux vendors define their rules for detecting vulnerable software versions in ways that make it nearly impossible to extract concrete package names through static analysis alone.

### Debian-based systems: where things got even more complicated

The biggest problems arose not with a one operating system, but with the Debian-based ecosystem as a whole. The following posed particular challenges:

-   Debian
-   Ubuntu
-   Astra Linux

For RPM-based distributions, most checks were fairly straightforward: compare the package name and version on the system with the name and versions listed in the vendor’s advisory. In OVAL data for Debian-based systems, kernel package names are often generated dynamically.

### Package not listed in OVAL

In some OVAL files for Ubuntu and Debian, you can’t simply open an object and read the kernel package name. Instead, the rule uses objects of the type `uname_object` to retrieve kernel information from the target system. It then uses variables and regular expressions to process that information and dynamically build the package name.

This works as expected during normal OVAL evaluation: the engine runs the check on the system and gets the result it needs. Static analysis is different. We have to determine the following in advance, without access to the target host:

-   Which package the rule refers to
-   What names the package can have
-   Which kernels the check applies to
-   Which range of versions is considered vulnerable

Sometimes we could derive the name by analyzing the regular expressions and the chain of variables. Other times, we had to research which kernels existed for a particular distribution version, then infer the package name by analogy. In some cases, we used a regular expression directly as part of the software name in our detection model.

### Statuses hidden in comments

Vulnerability statuses added another layer of complexity when we developed detection logic for Ubuntu and Debian. In some sources, we could read the status from a structured field. In others, the statuses appeared only in a comment inside an OVAL tag. In other words, parsing the XML schema isn’t always enough to interpret a check correctly. You also need to know exactly how each vendor populates the relevant fields.

This is one of the clearest examples of the gap between the formal standard and the actual data. Formally, the file is valid. In practice, some of the business logic is encoded in comments, making it harder to automate the extraction and normalization of that logic.

### RPM-based systems can hold surprises too

Detecting vulnerabilities in the RPM-based ecosystem proved easier, but it still presented challenges. One of these challenges was the `modularity_label` parameter.  
Modularity lets you maintain parallel version streams for the same package. For example, a system might not just use `curl`, but specifically curl from a particular module stream. This lets you install and update a specific branch independently of the latest release of the package as a whole.

For vulnerability detection, this adds another dimension to consider. A non-modular package and a modular package can have similar names and versions, but they must be treated as distinct pieces of software. The version string for a modular RPM package often contains the substring `.module`. RPM’s standard version-comparison logic may treat a modular version as newer than its non-modular counterpart.

Suppose there’s a security advisory for a non-modular package:

```
curl 2.0.0
```

But the system has a package from a different stream installed:

```
curl 2.0.0.module.1
```

If the detection logic compares only the name and version, it may conclude that the advisory applies to the installed package. But these are different streams, and each is maintained independently. A vulnerability in one stream may not exist in the other. We encountered this issue in practice, when it led to false positives. To address this issue, we had to distinguish between:

-   Non-modular packages
-   Modular packages
-   Different streams of the same module

There are two main ways to do this. The first is to treat each stream as a separate piece of software and encode the module in the package name, for example, with a colon. The second is to store `modularity_label` as a separate package attribute and use it in the detection logic. You can get the attribute from the package manager. The key is to retain it during inventory collection and normalization. We chose the first approach.

### How we detect vulnerabilities on Linux today

After analyzing and resolving the issues we encountered while developing the detection logic, we arrived at the following Linux workflow, shown here in simplified form:

1.  Collect all packages installed on the system
2.  Separately identify the name and version of the main kernel package
3.  Normalize the inventory data
4.  Download vulnerability data from the vendor in OVAL format
5.  Extract or reconstruct the package names
6.  Determine the ranges of vulnerable versions
7.  Account for distribution- and package manager-specific differences
8.  Normalize the detection database
9.  Check the main kernel package against the version range

Final logic:

```
If the main kernel package matches the package specified in the detection rule and its version falls within the vulnerable range, the host OS is vulnerable.
```

## Conclusion

Detecting vulnerabilities may seem straightforward: get the vendor advisory, collect system data, and compare it with the information in the advisory. In practice, each of these three steps can be tricky.

Different sources use different data models. Vendors interpret the same standard differently. Product names aren’t normalized. Update chains are incomplete. Linux package names may be computed dynamically. Important status information sometimes appears in comments. Standard version comparisons can produce incorrect results if they don’t account for package streams.

Our main takeaway: vulnerability data isn’t ready to use as-is for writing detection rules. You need to examine, verify, and normalize the data before turning it into rules that determine whether a vulnerability applies. A security advisory parser on its own solves only a small part of the problem. Most of the work comes next: reconciling data from different sources, accounting for differences between ecosystems, and handling exceptions you can’t anticipate.

Ultimately, detection quality depends not on how many sources the system uses but on how well it interprets the data they contain.
