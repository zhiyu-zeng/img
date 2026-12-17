---
title: "From one SBOM line to a patch plan: tracing PHP2Shell through VulnCheck Package Intelligence"
source: https://www.vulncheck.com/blog/php2shell-package-intelligence
source_host: www.vulncheck.com
clip_date: 2026-12-17T11:04:34+08:00
trace_id: c469d35a-6f1d-493b-8a5a-c7d81551327c
content_hash: 8919582d9c7cfeacaf60530f3fa2009c7375fa8ed743810eb6089195bdc04e4e
status: synced
tags: []
series: null
feed_source: VulnCheck·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43975244-d011-812f-a783-dc540f9a9530
ioc:
  cves:
    - CVE-2024-11233
    - CVE-2024-11234
    - CVE-2024-11236
    - CVE-2026-109618
    - CVE-2026-109619
    - CVE-2026-35458
    - CVE-2026-40280
    - CVE-2026-40281
    - CVE-2026-42589
    - CVE-2026-46300
  cwes: []
  hashes:
    - 169e734d5ee5053dedae087690e7be60cd8f9c03caa17afbda75df2c6be6ca7a
    - 25c4327fc83053901f6bc3e0adb01280ebdbdcc1
    - 3a9545aeb878e326dbcb426db4768c54497c80eb
    - 56e833b6fd2aa8902c916b6ca1721851d1cbdb55effc3fd9d1d914056d0c5f97
    - 75b03a10e1a40dd751c77c1ce8002163190732f3
    - dbd6364b153336ba1482fa49a7d9661c41a55e61
  domains: []
  tools: []
  techniques: []
---

On October 21st, 2026, PHP published fixes for two bugs, each of which gives an unauthenticated attacker a path to remote code execution. We wrote them up the same day in an in-depth research post, [PHP2Shell Vulnerabilities: CVE-2026-109618 and CVE-2026-109619](https://www.vulncheck.com/blog/php2shell-vulnerabilities). Five days later CISA added both to its Known Exploited Vulnerabilities catalog with a three-day deadline.

That gives a security engineer who owns an [SBOM](https://www.cisa.gov/sbom) a short timeline to answer a few questions. Are we exposed, on which hosts, and what exactly do we install? The answers aren't simple. PHP ships in every Linux distribution, under different package names, with different fix versions, and in some releases only through a paid support channel.

[VulnCheck Package Intelligence](https://www.vulncheck.com/product/package-intelligence), available now, is our package vulnerability API: give it a [package URL (purl)](https://github.com/package-url/purl-spec) or a CVE id, and it tells you which versions are affected and what to install. This post walks those questions through it using one example environment: a container image, two hosts and a sidecar, plus the dependencies they carry. Each step is one API call, and each response hands over the identifier the next call needs. The only identifiers the engineer has to supply come from their own inventory, and the first is a line from a nightly [Syft](https://github.com/anchore/syft) scan of a Laravel container built on `almalinux:9`. The SBOM, generated from the Syft scan, is about 400 lines; the one that matters is the PHP runtime the image installs from [AppStream](https://access.redhat.com/support/policy/updates/rhel-app-streams-life-cycle):

```md
pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9
```

The inventory also lists an Ubuntu 20.04 host on `php7.4`, a Debian 12 host on `php8.2`, and a [Gotenberg](https://gotenberg.dev/) PDF sidecar. The sidecar is built from a vendored copy of Gotenberg's Go source rather than installed as a package, so what the scan holds for it is the hash of every file in that source tree. The frontend's `package-lock.json` is in the same scan. This scenario shows how every API hop below starts from one of those inventory items or from something a previous response returned, and never from an identifier we had to look up elsewhere.

Every response quoted here is from VulnCheck's API, trimmed for length; a line that starts with `// …` marks what was cut and by how much. Each block names the day it was captured. The datasets behind these routes are rebuilt daily, so timestamps and totals such as `last_published`, `package_count` and the canary event counts will have moved by the time you read this; the verdicts and fix versions should not, and hops 1 and 6 name the two cases where today's answer is known to be incomplete.

## The pivot chain: eight hops, one identifier each

![The pivot chain: ten calls through VulnCheck Package Intelligence, each taking the identifier the previous response supplied](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4a22c7cad46b277f.svg)

Each box is one call. The label on each arrow is the identifier the call takes and where it came from, and the line under each route lists the fields that response hands on.

## Hop 0: what the sensors saw

Exploitation did not wait for the fix. [VulnCheck KEV](https://www.vulncheck.com/kev) listed [CVE-2026-109618](https://console.vulncheck.com/cve/CVE-2026-109618) on October 21st, 2026, the day of disclosure, five days before CISA did, and our canaries recorded the first exploitation attempt at 17:24 UTC that same day. AWS's [MadPot report](https://aws.amazon.com/blogs/security/amazon-threat-intelligence-identifies-php2shell-exploitation-prior-to-public-disclosure-in-madpot/), which the KEV record cites, puts exploitation earlier still, before disclosure. So the question was never whether to patch this week. It was which hosts, this morning, and that is what the rest of this post answers. The records behind this paragraph, and the rest of what the sensors saw, are in the closing section.

Takeaway: exploitation was under way before there was anything to patch, so speed decides this one, not severity.

The engineer does not yet know which hosts are affected, only that any host still on an affected build has been exposed since before the fix existed.

## Hop 1: is this version affected?

Start with the host that prompted the question. The Alma 9 image's SBOM line goes to the package lookup as the scanner wrote it, with the qualifiers that matter. (Syft also writes `arch`, `upstream` and the minor release into `distro`; the lookup gives the same answer with them left in, and reports which ones it ignored.)

```md
GET /package-intel/v1/packages?purl=pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9
```

Response, trimmed to the two PHP2Shell CVEs:

```json
// GET /packages?purl=pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9   (captured 2026-12-01)
{
  "_meta": {
    "match": "package",
    "coverage": {
      "ecosystem": "alma",
      "release": "9",
      "covered": true
    },
    "query": {
      "purl_input": "pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9",
      "purl_canonical": "pkg:rpm/alma/php@8.0.30-6.el9_8?distro=alma-9"
    }
  },
  "data": [
    {
      "purl": "pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9",
      "ecosystem_detail": {
        "release": "9",
        "source_package": "php",
        "package_type": "binary"
      },
      "vulnerabilities": [
        {
          "id": "CVE-2026-109618",
          "status": "affected",
          "fixed_version": "8.0.30-8.el9_8.1",
          "affected_range": {
            "introduced": "0",
            "fixed": "8.0.30-8.el9_8.1"
          },
          "source": "alma-errata",
          "remediations": [
            {
              "category": "vendor_fix",
              "version": "8.0.30-8.el9_8.1",
              "advisory": "ALSA-2026:87151",
              "published_at": "2026-10-21"
            }
          ]
        },
        {
          "id": "CVE-2026-109619",
          "status": "affected",
          "fixed_version": "8.0.30-8.el9_8.1"
        }
        // … the rest of that row matches the one above, and 29 more rows follow, all "affected"
      ],
      "upgrade": [
        {
          "version": "8.0.30-8.el9_9.2",
          "entitlement": null,
          "resolves": 17,
          "remaining": 14
        }
      ]
    }
  ]
}
```

The answer is in three fields. `status: affected` for both PHP2Shell CVEs. `fixed_version: 8.0.30-8.el9_8.1`, the build AlmaLinux shipped under `ALSA-2026:87151` on disclosure day. And `upgrade[]`, the single version that clears the most: moving to `8.0.30-8.el9_9.2` resolves 17 of this build's 31 CVEs, and the 14 it leaves have no fix in any PHP 8.0 build on EL9 today.

Two things about how the verdict was reached. `match: package` means this exact build is not a stored document; the verdict comes from AlmaLinux's own range statements for the `php` source package on release 9, which is what `source: alma-errata` says. And the same build under Rocky, Red Hat or Oracle gets the same fix under `RLSA-2026:87151`, `RHSA-2026:87151` and `ELSA-2026-87151`: one advisory number, four vendors, four purl namespaces, one shape.

One limit, stated here because it bites Enterprise Linux hosts specifically. PHP 8.1 to 8.3 on EL9 ship as module streams, and PHP on EL8 ships only as module streams; no range record describes a module stream, so the API cannot decide those builds today, and any answer for a version containing `.module_el9` or `.module_el8` should be read as not covered. AlmaLinux also shipped its own patched build, `8.0.30-8.el9_8.alma.1`, hours before the errata build; no advisory lists it, so the lookup still reads it as affected until the host moves to `8.0.30-8.el9_8.1` or later.

Takeaway: one purl in, one fix version and one advisory out, plus the upgrade that clears most of the rest.

The engineer now knows the Alma image is affected by both CVEs and needs `8.0.30-8.el9_8.1`, the build `ALSA-2026:87151` shipped.

Carried forward: `CVE-2026-109618` for hop 2, and `ecosystem_detail.source_package` plus `release` for hop 5. The batch route in hop 7 echoes each purl as submitted.

## Hop 2: what else does this CVE hit?

Hop 1 answered for one host. The CVE id it returned turns the question around: which packages, in which distributions, does `CVE-2026-109618` hit? That is the reverse lookup, and the other two PHP hosts in the inventory, Ubuntu 20.04 and Debian 12, should be somewhere in its answer.

```md
GET /package-intel/v1/vulnerabilities/CVE-2026-109618/packages?limit=200
```

The response opens with coverage: which ecosystems were searched and how many source packages each one states a range for, collapsed here from one object per ecosystem (`{"ecosystem": "alma", "covered": true, "source_packages": 3}`) to a name and its count:

```json
// GET /vulnerabilities/CVE-2026-109618/packages?limit=200   (captured 2026-11-30)
{
  "total_documents": 84,
  "next_cursor": null,
  "coverage": {
    "covered": [
      "alma(3)",
      "alpine(10)",
      "amazon(7)",
      "astra(3)",
      "azure-linux(2)",
      "chainguard(4)",
      "debian(6)",
      "fedora(1)",
      "nodesource(0)",
      "openeuler(4)",
      "oracle(3)",
      "redhat(3)",
      "rocky(3)",
      "suse(19)",
      "ubuntu(8)",
      "wolfi(4)"
    ],
    "not_covered": [
      "arch",
      "centos",
      "cargo",
      "cocoapods",
      "composer",
      "conan",
      "gem",
      "golang",
      "hackage",
      "hex",
      "maven",
      "npm",
      "nuget",
      "opam",
      "pub",
      "pypi",
      "swift"
    ]
  }
}
```

A selection of the 84 rows, with both of our hosts' lines among them in bold:

| ecosystem/release | name | fixed_version | source |
| --- | --- | --- | --- |
| alma/9 | php | `8.0.30-8.el9_8.1` | alma-errata |
| alma/10 | php | `8.3.36-1.el10_2` | redhat-vex, inherited |
| **debian/12** | **php8.2** | **`8.2.35-1~deb12u1`** | **debian-tracker** |
| debian/13 | php8.4 | `8.4.27-1~deb13u1` | debian-tracker |
| debian/11 | php7.4 | `null` (freexian-elts) | freexian-tracker |
| ubuntu/24.04 | php8.3 | `8.3.6-0ubuntu0.24.04.13` | ubuntu-osv |
| ubuntu/22.04 | php8.1 | `8.1.2-1ubuntu2.28` | ubuntu-osv |
| **ubuntu/20.04** | **php7.4** | **`null` (ubuntu-pro)** | **ubuntu-osv** |
| ubuntu/16.04 | php7.0 | `null` (ubuntu-pro legacy) | ubuntu-osv |
| amazon/2 | php | `null` (won't fix) | amazon-cve |
| amazon/2023 | php8.3 | `8.3.36-1.amzn2023.0.1` | amazon-alas |
| alpine/3.22 | php83 | `8.3.36-r0` | alpine-secdb |
| wolfi/rolling | php-8.3 | `8.3.35-r4` | wolfi-secdb |

Every row also carries its advisory in `remediations[0]`: `ALSA-2026:87151` for Alma 9, `RHSA-2026:87070` for Alma 10, `DLA-4848-1` for Debian 12, `DSA-6574-1` for Debian 13, `ELA-1853-1` for Debian 11, `USN-8948-1` and `USN-8948-2` for Ubuntu, and `ALAS2023-2026-3302` for Amazon Linux 2023. The three `null` rows with an entitlement in brackets have a fix behind it in `remediations[0]`: `7.4.33-1+deb11u14` for Debian 11 under `freexian-elts`, `7.4.3-4ubuntu2.29+esm5` for Ubuntu 20.04 under `ubuntu-pro:esm-infra`, and `7.0.33-0ubuntu0.16.04.16+esm22` for Ubuntu 16.04 under `ubuntu-pro:esm-infra-legacy`. Amazon Linux 2's row reads `no_fix_planned` with `reason: "wont_fix"` for its 5.4 line.

One row, trimmed, the one the next hop pivots on:

```json
// one element of data[]   (captured 2026-11-30)
{
  "ecosystem": "ubuntu",
  "name": "php7.4",
  "purl": "pkg:deb/ubuntu/php7.4?distro=ubuntu-20.04",
  "status": "affected",
  "fixed_version": null,
  "source": "ubuntu-osv",
  "remediations": [
    {
      "category": "vendor_fix",
      "version": "7.4.3-4ubuntu2.29+esm5",
      "entitlement": "ubuntu-pro:esm-infra",
      "advisory": "USN-8948-2",
      "published_at": "2026-10-21"
    }
  ],
  "ecosystem_detail": {
    "release": "20.04",
    "source_package": "php7.4",
    "package_type": "source",
    "binary_count": 37
  }
}
```

The coverage counts add up to 80 because they count one per release and source package. The 84 rows add four more, where one release carries two fix lines for the same source package: Amazon Linux 2's `php` (its 5.4 line with no fix and its 8.2 line), and SUSE 15.4 `php8`, 15.5 `php8` and 15.7 `php7`, each with two fixed versions. A row is never one per version. Add `binary=true` and alma's 3 rows become 75, one each for `php-cli`, `php-fpm`, `php-bcmath` and the rest, each carrying its source package's fix.

The Debian 12 row answers the second host outright: `php8.2` is fixed in `8.2.35-1~deb12u1` from the free archive. The Ubuntu 20.04 row is the one to read twice. `fixed_version` is `null`, yet a `vendor_fix` sits underneath it with a version and an advisory. That pairing means the fix exists and ships in a paid channel, and hop 3 shows how to tell the API "I can install that".

The Alma 10 `php` row reads `inherited_from: "redhat"` with an RHSA advisory. AlmaLinux's errata JSON omits this advisory, though its [OSV](https://osv.dev/) database carries it, so the fix is served from Red Hat's VEX statement and the field says so; the fix version is still the one in AlmaLinux's repository. Where a rebuild has not published its own advisory at all, as Rocky has not for some recent ones, the same field appears for the same reason.

The 17 `not_covered` entries are honest. Fifteen language ecosystems and `arch` have no reverse index yet, and `centos` has no range data. For a covered ecosystem `data[]` holds every package that has a range record, and the module-stream limit from hop 1 applies here too: there is no EL8 row. For an uncovered ecosystem, absence means "not searched".

Takeaway: the same CVE, 84 package rows across 15 distributions, with the fix channel named on every row that has a fix.

The engineer now knows the other two PHP hosts are in scope: the Debian 12 host's fix is `8.2.35-1~deb12u1` in the free archive, and the Ubuntu 20.04 host's fix exists but sits behind `ubuntu-pro:esm-infra`.

Carried forward: `pkg:deb/ubuntu/php7.4?distro=ubuntu-20.04` and the entitlement name for hop 3; the `alma`, `debian` and `ubuntu` ecosystem ids for hop 4.

## Hop 3: the same question, told what you can install

Hop 2 handed over the Ubuntu 20.04 row's purl without a version. Add the version the host reports, `7.4.3-4ubuntu2.29` from `dpkg -l`, and ask the package lookup twice: once as the host is, once declaring that it can install from [Ubuntu Pro](https://ubuntu.com/pro).

```md
GET /package-intel/v1/packages?purl=pkg:deb/ubuntu/php7.4@7.4.3-4ubuntu2.29?distro=ubuntu-20.04
```

and again with the entitlement declared:

```md
GET /package-intel/v1/packages?purl=pkg:deb/ubuntu/php7.4@7.4.3-4ubuntu2.29?distro=ubuntu-20.04&entitlements=ubuntu-pro
```

Without the entitlement, the `data` object trimmed to one vulnerability row:

```json
// GET /packages?purl=pkg:deb/ubuntu/php7.4@7.4.3-4ubuntu2.29?distro=ubuntu-20.04   (captured 2026-11-30)
{
  "vulnerabilities": [
    {
      "id": "CVE-2026-109618",
      "status": "affected",
      "fixed_version": null,
      "remediations": [
        {
          "category": "vendor_fix",
          "version": "7.4.3-4ubuntu2.29+esm5",
          "entitlement": "ubuntu-pro:esm-infra",
          "advisory": "USN-8948-2"
        }
      ]
    }
    // … 42 more rows
  ],
  "upgrade": [
    {
      "version": "7.4.3-4ubuntu2.29+esm6",
      "entitlement": "ubuntu-pro:esm-infra",
      "resolves": 29,
      "remaining": 14
    }
  ]
}
```

With `entitlements=ubuntu-pro`, the same row:

```json
// GET /packages?purl=…&entitlements=ubuntu-pro   (captured 2026-11-30)
{
  "vulnerabilities": [
    {
      "id": "CVE-2026-109618",
      "status": "affected",
      "fixed_version": "7.4.3-4ubuntu2.29+esm5"
    }
    // … remediations and upgrade unchanged from the block above; 42 more rows
  ]
}
```

The remediation did not change between the two answers. What changed is the promise. Without the entitlement, the API will not call the build fixable, because the only fix ships in a channel the host may not have, so `fixed_version` is `null` and the truth sits in `remediations[]`. With `entitlements=ubuntu-pro` declared, the same fix becomes installable and `fixed_version` carries it. Run the host through `apt upgrade` on Pro and look it up again: both PHP2Shell CVEs are gone, 27 others remain, and `upgrade` now points at `+esm6`.

Debian 11 behaves the same way with `entitlements=freexian-elts`: a `null` fix that becomes `7.4.33-1+deb11u14` under `ELA-1853-1` once the Extended LTS subscription is declared.

One practical detail. Percent-encode a purl that contains `+`, as the `+esm5` build does, or the version arrives with a space in it and the API answers 400.

Takeaway: `fixed_version` is a promise about what the host can install, `remediations[]` is the full truth, and `entitlements=` is how the engineer tells the API which promise applies.

The engineer now knows the Ubuntu 20.04 host needs either an Ubuntu Pro subscription for `7.4.3-4ubuntu2.29+esm5` or a rebuild on a release that still gets free fixes.

## Hop 4: what do you cover, and how fresh is it?

Three hosts have verdicts now, and the engineer is about to act on them. Before that, one call says how much to trust each: the ecosystem card, keyed by the id that hop 2's coverage list returned. Alma first.

```md
GET /package-intel/v1/ecosystems/alma
```

The `data` object, exact:

```json
// GET /ecosystems/alma   (captured 2026-11-30)
{
  "id": "alma",
  "kind": "os",
  "purl_types": [
    "rpm"
  ],
  "package_count": 1887,
  "last_published": "2026-11-30T21:25:33.825Z",
  "features": {
    "package_lookup": true,
    "reverse_lookup": true,
    "browse": false
  },
  "releases": [
    {
      "id": "10"
    },
    {
      "id": "8"
    },
    {
      "id": "9"
    }
  ],
  "entitled": true
}
```

Four fields matter. `features` says which lookups answer for this ecosystem today, `releases[]` says which releases the range data covers, `last_published` says when the dataset was last written, and `package_count` sizes it. `features` is a fact about the data, not a roadmap: `browse: false` on alma is why hop 5 will get a 404 there.

The same call for `debian` answers `browse: true` and `last_published: "2026-11-30T18:19:22.457Z"`, and every language card answers `reverse_lookup: false` with no `releases` key, which is why hop 2's coverage listed the languages as not covered. The list form, `GET /package-intel/v1/ecosystems`, returns all 33 cards in one call.

`releases[]` lists release `8` for alma, but the module-stream limit from hop 1 still applies, so `covered: true` on EL8 does not mean a PHP build there was decided.

Takeaway: before trusting a clean answer, read the ecosystem card. It says which lookups answer, which releases, and when the dataset was last written.

The engineer now knows hop 1's verdict on the Alma image rests on data written today for a release the data covers, and that the Debian host's siblings can be browsed while the Alma image's cannot.

## Hop 5: browse the siblings

Hop 2 named one fix for the Debian 12 host, `8.2.35-1~deb12u1`. Browse lists every `php8.2` build Debian 12 has shipped, including the ones after it, so the engineer can see what a later jump would land on before asking the package lookup for its verdict. The `name` and `release` come from hop 1's `ecosystem_detail` for that host. The Alma image cannot take this hop, as its card said. The request answers HTTP 404 and says why:

```json
// GET /ecosystems/alma/packages?name=php&cve=CVE-2026-109618   (captured 2026-11-30)
{
  "error": true,
  "errors": [
    "ecosystem \"alma\" has no dataset to browse yet; GET /ecosystems/alma shows what it answers"
  ]
}
```

So the walk runs on the Debian host's line, `source_package: "php8.2"` and `release: "12"`:

```md
GET /package-intel/v1/ecosystems/debian/packages?name=php8.2&release=12&limit=5
```

Response, first of five documents, with `_meta.next_cursor` present:

```json
// GET /ecosystems/debian/packages?name=php8.2&release=12&limit=5   (captured 2026-11-30)
{
  "_meta": {
    "ecosystem": "debian",
    "total_documents": 5,
    "limit": 5,
    "next_cursor": "WzE3OTYwNjMxNzUyNTEsNjk1MjZd"
  },
  "data": [
    {
      "name": "php8.2",
      "version": "8.2.24-1~deb12u1",
      "purl": [
        "pkg:deb/debian/php8.2@8.2.24-1~deb12u1?distro=debian-12"
      ],
      "cves": [
        "CVE-2024-11233",
        "CVE-2024-11234",
        "CVE-2024-11236"
        // … 49 more CVE ids; the licenses and vulnerabilities keys are dropped
      ],
      "published_date": "2024-11-09T09:36:02Z",
      "_timestamp": "2026-11-30T18:26:14.552Z"
    }
    // … 4 more documents
  ]
}
```

A browse document is the dataset's own record of one version, not a verdict. `cves[]` is a flat list with no status and no fix, and the walk is in write order, so the first document changes each time the dataset is rewritten. A document can list no CVEs for a build that `/packages` calls affected, because the manifest carries only the CVEs a fix in the free archive resolves. An empty list here does not mean a clean host.

Two ways to use the walk. Filter by `cve` and it lists every build whose document names the CVE, binaries included, for example `libapache2-mod-php8.2@8.2.32-1~deb12u1` and `libphp8.2-embed@8.2.32-1~deb12u1`. Or take `purl[0]` of any document straight back into `/packages` for the verdict on that version.

Spelling matters on `release=`. `12` works and `bookworm` returns zero rows, so take the number from `ecosystem_detail.release`. The filter works on Debian, Ubuntu, Alpine and SUSE. On Rocky, Red Hat, Oracle and Amazon it returns zero rows in any spelling today, so filter by `name` and `cve` there.

Takeaway: browse is how the engineer sees what else exists for the package before picking the version to move to. The verdict on that version is one more `/packages` call away.

The engineer now knows which `php8.2` builds exist for the Debian 12 host to move to, and that hop 1's route, not browse, says which of them is clean.

## Hop 6: the sidecar's source tree, through /files and back into /packages

Three PHP hosts are settled. The fourth item in the inventory is the Gotenberg sidecar, and it has no purl, because a from-source build has none; its identifiers are the file hashes from its vendored tree. The file routes exist for that case, and they do not cover the PHP hosts at all. Ask for the Alma image's purl and the page comes back empty, with `_meta.dataset.ecosystems` saying why: the file dataset holds no distro.

```md
GET /package-intel/v1/files?purl=pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9&limit=5
```

```json
// GET /files?purl=pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9&limit=5   (captured 2026-12-01)
{
  "_meta": {
    "total_documents": 0,
    "tiers": [
      "fix-commit",
      "distro-patch"
    ],
    "dataset": {
      "name": "all-tiers",
      "generated_at": "2026-12-01T03:25:52Z",
      "rows": 12063249,
      "ecosystems": [
        "cargo",
        "gem",
        "generic",
        "golang",
        "npm",
        "pypi"
      ]
    }
  },
  "data": []
}
```

So the hop runs on the sidecar, with the SHA-256 of one Go file from the scan output. The engineer never needs to know what the file is.

```md
GET /package-intel/v1/files?hash=56e833b6fd2aa8902c916b6ca1721851d1cbdb55effc3fd9d1d914056d0c5f97
```

Response, with `_meta.dataset` dropped and the first of four matches:

```json
// GET /files?hash=56e833b6fd2aa8902c916b6ca1721851d1cbdb55effc3fd9d1d914056d0c5f97   (captured 2026-11-30)
{
  "_meta": {
    "total_documents": 1,
    "tiers": [
      "fix-commit",
      "distro-patch"
    ]
  },
  "data": [
    {
      "sha256": "56e833b6fd2aa8902c916b6ca1721851d1cbdb55effc3fd9d1d914056d0c5f97",
      "sha1": "75b03a10e1a40dd751c77c1ce8002163190732f3",
      "git_blob_sha1": "25c4327fc83053901f6bc3e0adb01280ebdbdcc1",
      "size": 3734,
      "matched_as": "sha256",
      "matches": [
        {
          "ecosystem": "golang",
          "purl": "pkg:golang/github.com/gotenberg/gotenberg/v8@v8.29.0",
          "path": "pkg/modules/webhook/webhook.go",
          "evidence": {
            "method": "fix-commit",
            "commit": "https://github.com/gotenberg/gotenberg/commit/3f01ca18d3cc21375a1e2da4b5a3f261c8548e47",
            "kind": "source",
            "commit_path": "pkg/modules/webhook/webhook.go",
            "path_match": "exact"
          },
          "vulnerabilities": [
            {
              "id": "CVE-2026-40280",
              "status": "affected",
              "fixed_version": "8.31.0"
            }
          ]
        }
        // … 3 more matches, v8.29.1, v8.30.0 and v8.30.1: same file, same evidence
      ]
    }
  ]
}
```

The same record answers for the Git blob SHA-1, which is what `git hash-object` gives a from-source builder. `evidence` explains the hit: the method, the commit URL, and `path_match: "exact"` for a file that sits where the fix touched it. `matches[]` lists four releases, v8.29.0 through v8.30.1, because the file dataset holds the files a fix commit touched and every release that still carries the pre-fix copy matches: the hash proves the tree contains a vulnerable file and names the commit that fixed it, but it cannot say which release was built. That comes from the engineer's own inventory, the tag the vendored tree was taken from, v8.29.1, and that purl is the identifier for the next call, which is hop 1's route again. All four candidates are affected by the same CVE with the same fix, so the verdict does not depend on the choice; only the full range in the next call does.

```md
GET /package-intel/v1/packages?purl=pkg:golang/github.com/gotenberg/gotenberg/v8@v8.29.1
```

```json
// GET /packages?purl=pkg:golang/github.com/gotenberg/gotenberg/v8@v8.29.1   (captured 2026-11-30)
{
  "_meta": {
    "match": "exact",
    "coverage": {
      "ecosystem": "golang",
      "covered": true
    }
  },
  "data": [
    {
      "purl": "pkg:golang/github.com/gotenberg/gotenberg/v8@v8.29.1",
      "kind": "language",
      "published_at": "2026-03-30T16:14:15Z",
      "vulnerabilities": [
        {
          "id": "CVE-2026-42589",
          "status": "affected",
          "fixed_version": "v8.31.0",
          "source": "golang",
          "remediations": [
            {
              "category": "vendor_fix",
              "version": "v8.31.0"
            }
          ]
        },
        {
          "id": "CVE-2026-40280",
          "status": "affected",
          "fixed_version": "v8.31.0"
        }
        // … the rest of that row matches the one above, and 16 more rows follow, all "affected"
      ],
      "upgrade": [
        {
          "version": "v8.34.0",
          "entitlement": null,
          "resolves": 18,
          "remaining": 0
        }
      ]
    }
  ]
}
```

Read the two answers side by side. The four file records for `v8.29.1` evidence three CVEs and one Go id: `CVE-2026-35458`, `CVE-2026-40280`, `CVE-2026-40281` and `GO-2026-5587`. They do not name the headline VulnCheck KEV entry, `CVE-2026-42589`; no file record for this version carries it today. The package lookup on the same purl lists all 18, `CVE-2026-42589` included, fixed in `v8.31.0`. A file record names what a fix changed; the package lookup names everything in the version's range. Run both.

One detail on ids. `/files` fills `aliases` on its CVE rows, so `CVE-2026-40280` carries `GO-2026-5151`; the `GO-2026-5587` row has none, because that advisory has no CVE. The `/packages` and reverse-lookup rows do not carry aliases today.

Takeaway: a hash from a scan becomes a purl, and the purl becomes the same answer hop 1 gave, with the commit that proves it.

The engineer now knows the Gotenberg sidecar is built from an affected version, `v8.29.1`, and that `v8.31.0` clears the KEV CVE while `v8.34.0` clears all 18.

## Hop 6b: the dependency with no CVE and a malicious flag

The last identifier in the inventory is a line from the frontend's `package-lock.json`, Intercom's messenger client. It goes through the same package lookup as hop 1, and the answer has a shape none of the PHP hosts produced. On April 30th, 2026, [a hijacked release of Intercom's own client library](https://github.com/intercom/intercom-node/security/advisories/GHSA-54pg-9963-v8vg), `intercom-client@7.0.4` on npm, shipped a credential stealer, along with [`intercom/intercom-php@5.0.2` on Packagist](https://www.intercomstatus.com/us-hosting/incidents/01KQFN6VS6ARP1XBR1K1SBYY59) and `lightning` on PyPI, part of the campaign Wiz and Socket track as [Mini Shai-Hulud](https://www.wiz.io/blog/mini-shai-hulud-supply-chain-sap-npm). The library was not written to be malicious; one release of it was taken over.

```md
GET /package-intel/v1/packages?purl=pkg:npm/intercom-client@7.0.4&status=all
```

Response, trimmed:

```json
// GET /packages?purl=pkg:npm/intercom-client@7.0.4&status=all   (captured 2026-12-01)
{
  "_meta": {
    "match": "exact",
    "coverage": {
      "ecosystem": "npm",
      "covered": true
    }
  },
  "data": [
    {
      "purl": "pkg:npm/intercom-client@7.0.4",
      "kind": "language",
      "vulnerabilities": [],
      "reputation": {
        "malicious": {
          "ids": [
            "MAL-2026-3204"
          ],
          "source": "https://github.com/ossf/malicious-packages/blob/main/osv/malicious/npm/intercom-client/MAL-2026-3204.json"
        }
      }
    }
  ]
}
```

`vulnerabilities: []` and `reputation.malicious` on the same record is the whole point. There is no CVE, no fix version and no range; the version itself is the problem. On this npm record the id is an OSV `MAL-` id and `source` is the advisory file. On PyPI the same flag carries a research source and no ids, so read `reputation.malicious` as the signal and the fields inside it as whatever evidence the feed had. The action is "remove it", not "upgrade".

The PHP side of the same incident shows today's limit. `intercom/intercom-php@5.0.2` is a stored composer version with no vulnerabilities and `reputation: null`, although OSV carries `MAL-2026-3637` for exactly that version. The malicious flag covers npm and PyPI today, so a Packagist compromise is invisible to the lookup until the composer feed ingests the malicious-packages source. A version the registry removed before we stored it cannot carry the flag either.

Takeaway: the same `/packages` call answers two different questions, "is this version in a CVE range" and "is this version itself hostile", and the second one needs no CVE at all.

The engineer now knows the lock file has one line to delete, `intercom-client@7.0.4`, and that a Composer dependency from the same incident would have shown nothing.

## Hop 7: the whole SBOM at once

The single lookups above answered one inventory item at a time. In practice the engineer runs them as one request a night. `POST /packages/batch` takes up to 100 purls with one `entitlements` value for all of them; here it carries the three PHP hosts' lines plus two builds that are already fixed, Ubuntu 24.04 and Rocky 10, to show what a clean line looks like next to an affected one.

```md
POST /package-intel/v1/packages/batch
```

with this body:

```json
{
  "purls": [
    "pkg:rpm/almalinux/php@8.0.30-6.el9_8?distro=almalinux-9",
    "pkg:deb/debian/php8.2@8.2.32-1~deb12u1?distro=debian-12",
    "pkg:deb/ubuntu/php7.4@7.4.3-4ubuntu2.29?distro=ubuntu-20.04",
    "pkg:deb/ubuntu/php8.3@8.3.6-0ubuntu0.24.04.13?distro=ubuntu-24.04",
    "pkg:rpm/rocky/php@8.3.36-1.el10_2?distro=rocky-10"
  ],
  "entitlements": "ubuntu-pro"
}
```

`_meta`, without its timestamp:

```json
// POST /packages/batch   (captured 2026-12-01)
{
  "total_submitted": 5,
  "matched": 5,
  "unmatched": [],
  "total_documents": 5
}
```

Per line: Alma 9 returns both CVEs with fix `8.0.30-8.el9_8.1`, identical to hop 1. Debian 12 returns fix `8.2.35-1~deb12u1` and an `upgrade` to `8.2.36-1~deb12u1` that resolves 27 and leaves 0. Ubuntu 20.04 returns fix `7.4.3-4ubuntu2.29+esm5`, because the batch-level `entitlements` applies to every line. Ubuntu 24.04 and Rocky 10 list neither CVE, since those are already fixed builds, with 16 and 25 other affected CVEs remaining.

The sidecar's hashes go through `POST /files/batch` the same way, up to 10,000 at a time:

```md
POST /package-intel/v1/files/batch
{"hashes": ["56e833b6fd2aa8902c916b6ca1721851d1cbdb55effc3fd9d1d914056d0c5f97",
            "25c4327fc83053901f6bc3e0adb01280ebdbdcc1",
            "75b03a10e1a40dd751c77c1ce8002163190732f3",
            "169e734d5ee5053dedae087690e7be60cd8f9c03caa17afbda75df2c6be6ca7a",
            "3a9545aeb878e326dbcb426db4768c54497c80eb",
            "dbd6364b153336ba1482fa49a7d9661c41a55e61"]}
```

`_meta`, trimmed to its counts:

```json
// POST /files/batch   (captured 2026-11-30)
{
  "total_submitted": 6,
  "matched": 6,
  "unmatched": [],
  "total_documents": 2
}
```

Six digests in three spellings, two distinct files, every spelling matched.

Takeaway: the batch routes return the same records as the single lookups, so the chain traced by hand above is the loop the engineer runs nightly.

The engineer now knows the whole environment's answer is one request, and that the batch repeated every verdict the single lookups gave.

## Hop 8: can I trust today's answer?

The nightly batch is only as good as the data behind it, and hop 4 showed freshness one ecosystem at a time. One more call, the only one in the chain that needs no token, shows it for every dataset at once.

```md
GET /package-intel/v1/status        (no token needed)
```

Trimmed to seven datasets, the ones the chain touched. The response's `_meta.timestamp` was `2026-11-30T23:42:12Z`.

```json
// GET /status   (captured 2026-11-30)
{
  "status": "degraded",
  "datasets": [
    {
      "ecosystem": "alma",
      "status": "ok",
      "last_published": "2026-11-30T21:25:33.825Z"
    },
    {
      "ecosystem": "debian",
      "status": "ok",
      "last_published": "2026-11-30T18:19:22.457Z"
    },
    {
      "ecosystem": "ubuntu",
      "status": "ok",
      "last_published": "2026-11-30T18:38:20.24Z"
    },
    {
      "ecosystem": "golang",
      "status": "ok",
      "last_published": "2026-11-30T18:28:03.385Z"
    },
    {
      "ecosystem": "npm",
      "status": "ok",
      "last_published": "2026-11-30T14:57:01.894Z"
    },
    {
      "ecosystem": "files",
      "status": "ok",
      "last_published": "2026-11-30T15:37:30Z"
    },
    {
      "ecosystem": "astra",
      "status": "ok",
      "last_published": "2026-11-28T06:02:44.313Z"
    }
    // … 27 more datasets
  ]
}
```

Every dataset the chain used was written the same day, with one exception. `astra`, which supplied three of hop 2's rows, was last published on November 28th, 2026, and still reads `ok`, because stale starts at seven days. The headline `degraded` comes from one dataset, `centos`, which has no range data and which no hop needed, and one non-ok row degrades the whole product.

Takeaway: the status route is the freshness stamp on everything above it, and it costs nothing to call.

The engineer now knows every verdict on this environment rests on data written the day we asked, because no host in it runs astra.

## What this does not tell you

Package Intelligence returns identity, status and fix. It says which CVEs apply, whether this version is affected, and what to install. It does not say how bad the CVE is or whether anyone is exploiting it. No row above carried a CVSS score or a KEV flag, and that is by design.

That is the job of the rest of the platform, and it is where hop 0's paragraph came from: **[Exploit & Vulnerability Intelligence](https://www.vulncheck.com/product/exploit-intelligence)** for the KEV record, exploit counts and threat actors; [Canary Intelligence](https://www.vulncheck.com/product/canary-intelligence) for the sensor events; [Initial Access Intelligence](https://www.vulncheck.com/product/initial-access-intelligence) for the artifact. The same CVE id hop 1 returned opens every record below, and the pivot runs the other way too: an engineer who starts from a canary flag reaches the same eight hops by the same id. First the timeline as the API states it, in UTC on October 21st, 2026, unless stated:

| When | What | Index |
| --- | --- | --- |
| 03 09 46 | first GitHub PoC repository indexed (128 by December 1st) | `github-exploits` |
| 10 09 48 | VulnCheck exploit record created | `exploits-changelog` |
| 14 17 09 | NVD publishes | `exploits` |
| 14 56 20 | `max_exploit_maturity`: `poc` to `weaponized` | `exploits-changelog` |
| 14 56 20 | `reported_exploited` flips to `true` | `exploits-changelog` |
| 15 11 16 | VulnCheck KEV adds the CVE | `vulncheck-kev` |
| 17 27 55 | `reported_exploited_by_vulncheck_canaries` flips to `true` | `exploits-changelog` |
| 2026-10-22 05 27 17 | Initial Access artifact lands | `initial-access` |
| 2026-10-26 | CISA KEV adds it, due 2026-10-29 | `cisa-kev` |

Every index is one call, `GET /v3/index/<name>?cve=CVE-2026-109618`, and `exploits-changelog` records the KEV and artifact events too. The Initial Access Intelligence artifact holds an exploit, a version scanner, a pcap, and Suricata and Snort rules.

The KEV record carries the dates and the evidence list:

```json
// GET /v3/index/vulncheck-kev?cve=CVE-2026-109618   (captured 2026-12-01)
{
  "vendorProject": "PHP Group",
  "product": "PHP",
  "vulnerabilityName": "PHP Memory Corruption Vulnerability",
  "date_added": "2026-10-21T00:00:00Z",
  "cisa_date_added": "2026-10-26T00:00:00Z",
  "dueDate": "2026-10-29T00:00:00Z",
  "reported_exploited_by_vulncheck_canaries": true,
  "vulncheck_reported_exploitation": [
    {
      "url": "https://api.vulncheck.com/v3/index/vulncheck-canaries?cve=CVE-2026-109618",
      "date_added": "2026-10-21T00:00:00Z"
    },
    {
      "url": "https://aws.amazon.com/blogs/security/amazon-threat-intelligence-identifies-php2shell-exploitation-prior-to-public-disclosure-in-madpot/",
      "date_added": "2026-10-21T00:00:00Z"
    }
    // … 19 more evidence entries
  ]
}
```

The exploit record for the CVE, captured December 1st, 2026, counts 136 exploits and three threat actors, and its [EPSS](https://www.first.org/epss/) score stands at 0.99999.

The earliest canary hit the API holds is the first exploitation attempt, at 17:24 UTC on disclosure day:

```json
// GET /v3/index/ipintel-90d?cve=CVE-2026-109618&sort=_timestamp&order=asc&limit=10   (captured 2026-12-01; the earliest record the API holds)
{
  "ip": "221.14.159.134",
  "port": 42426,
  "asn": "AS4837",
  "country_code": "CN",
  "lastSeen": "2026-10-21T17:24:23.228Z",
  "cve": [
    "CVE-2026-109618"
  ],
  "matches": [
    "VULNCHECK CVE-2026-109618 PHP php2shell Fixed-Size Race Chunk Attempt"
  ],
  "type": {
    "id": "vulncheck-canaries",
    "finding": "access to a potentially vulnerable web application"
  }
}
```

The next nine records, from 20:21 to 21:09 UTC, come from AS9009 in Sweden and AS215925 in the Netherlands and trip three further signatures. Six weeks on, the events have not stopped: early on December 1st, 2026, the `vulncheck-canaries` index held 11,295 events for CVE-2026-109618 and 12,543 for [CVE-2026-109619](https://console.vulncheck.com/cve/CVE-2026-109619), the newest about an hour and a half old. Beyond the sensors, the threat-actor index holds three rows for the CVE, one of them Labyrinth Chollima on CYFIRMA's attribution, and the exploit-chain index holds a chain that pairs both CVEs with [CVE-2026-46300](https://console.vulncheck.com/cve/CVE-2026-46300) for root.

Exploit & Vulnerability Intelligence also carries the severity: a CVSS 4.0 base score of 9.2 from PHP's own assessment and 9.8 on NVD's CVSS 3.1 scale, both critical. The KEV dates, exploit records and threat actors above are its as well. The canary events belong to Canary Intelligence and the artifact to Initial Access Intelligence.

## One SBOM line, eight hops

We started with one line from an SBOM, a security engineer with a short timeline, and three questions: are we exposed, on which hosts, and what exactly do we install. Eight calls later all three are answered, and nothing went into the API that the API or the engineer's own inventory had not already supplied. The Alma image is affected and needs `8.0.30-8.el9_8.1`. The Debian 12 host needs `8.2.35-1~deb12u1` from the free archive. The Ubuntu 20.04 host needs `7.4.3-4ubuntu2.29+esm5`, and an Ubuntu Pro subscription to install it. The Gotenberg sidecar is built from `v8.29.1` and needs `v8.31.0` for the KEV CVE. The lock file has one line to delete. Hop 7 did all of that as one request, and hop 8 said how fresh the answer was.

The pivot is the CVE id every product shares. Put them together and the SBOM line from the top of this post reads: affected, fix `8.0.30-8.el9_8.1`, exploited in the wild since the day it was disclosed. Package Intelligence said which hosts and what to install. Exploit & Vulnerability Intelligence said how bad it is and that it is being exploited. Canary Intelligence said when the first attempt hit a sensor. Initial Access Intelligence said what the exploit looks like on the wire. The research post has the rest of the exploitation story, and our earlier post on [Vulnerability Exchange Formats](https://www.vulncheck.com/blog/vulnerability-exchange-formats) introduces the SBOM, VDR and VEX formats this data travels in.

## Before you try this

-   **Access.** Every route except `/status` and the OpenAPI document needs a VulnCheck token. The lookup routes need the Package Intelligence entitlement. `/ecosystems` answers any valid token and marks each row `entitled`. `/files` and `/files/batch` ship later than the other routes. The specification is `1.0.0-draft.1`. Field names and routes can change before general availability, and the examples above are a snapshot of November 30th, 2026, and December 1st, 2026, not a contract.
-   **CVE ids only.** The reverse lookup answers `422 unsupported vulnerability id "GHSA-w8hw-w9fx-j79w": want a CVE id (CVE-YYYY-NNNN)` for a GHSA id. Send the CVE.
-   **What ships later.** The reverse index for the 15 language ecosystems, which is why hop 2's coverage lists them as not covered, and the file routes, whose dataset today covers `cargo`, `gem`, `generic`, `golang`, `npm` and `pypi` in the `fix-commit` and `distro-patch` tiers.
-   **Browse.** `alma`, `fedora`, `astra` and `nodesource` have `browse: false`. Where `release=` works it takes the number the ecosystem card lists, such as `12`, `20.04`, `3.22` or `15.6`; hop 5 has the per-distro rule.
-   **Freshness.** Read `/status` first. Hop 8 shows the two rows to watch; a third, `arch`, had no `last_published` at all when we looked.
