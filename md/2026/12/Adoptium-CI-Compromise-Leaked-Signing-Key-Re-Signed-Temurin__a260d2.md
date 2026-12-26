---
title: "Adoptium CI Compromise: Leaked Signing Key Re-Signed Temurin"
source: https://blog.ostorlab.co/adoptium-ci-compromise-temurin-signing-key.html
source_host: blog.ostorlab.co
clip_date: 2026-12-26T08:11:27+08:00
trace_id: e629b70c-49a6-43f7-b74b-24758324c846
content_hash: e6b398d869b3f1d24cd8e3512d1daa2e547ef61c15394cddebbb554d0f29bbc5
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
notion_page_id: 44275244-d011-8140-8fcd-efe78ffc37c0
ioc:
  cves: []
  cwes: []
  hashes:
    - 3b04d753c9050d9a5d343f39843c48a565f8f04b
  domains: []
  tools: []
  techniques: []
---

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/86b33655ff8e5a6b.png)

## TL;DR

-   Two Adoptium bot accounts pushed workflows that printed CI secrets into public GitHub Actions logs on 2026-12-24. One secret was the key that signs Temurin marketplace listings.
-   For 4 minutes 10 seconds, a Temurin 17 Linux x64 listing pointed at an outside host and carried a valid new signature. The archive checksum did not change, and no release file was altered.
-   Adoptium confirmed the incident, says it rotated all affected secrets and took its download API offline. No CVE is assigned, and the incident is not in CISA KEV as of 2026-12-25.
-   Verify any Temurin 17.0.21.1+2 Linux x64 archive you fetched through the marketplace on 2026-12-24, pause apt and apk installs from packages.adoptium.net and see "How do I fix it?" for the limits.

## Am I affected?

You are exposed if you install Temurin through a channel whose credentials the compromised bot accounts could read. You are also exposed if you downloaded the Temurin 17.0.21.1+2 Linux x64 archive through Adoptium's marketplace on 2026-12-24. The listing pointed at an outside host from 15:26:50 to 15:31:00 UTC, and the API refresh schedule means the changed listing may have been served after that window.

The most exposed channel is the apt repository, because its upload login leaked and Debian packages there are not individually signed. The other channels depend on checks that were not bypassed in the incident. Read the table as an exposure assessment, not as a list of known-malicious files.

| Channel | What was exposed | What to do |
| --- | --- | --- |
| apt from packages.adoptium.net | The upload login leaked. No altered package appeared in the indexes StepSecurity checked at 16:15 UTC. Debian packages are not individually signed. | Pause installs and upgrades, including the adoptium-ca-certificates package, until Adoptium confirms rotation and a repository review. |
| dnf or yum from packages.adoptium.net | Upload access worked, but each RPM must carry a GPG signature. | Keep gpgcheck=1 and verify the Adoptium key fingerprint. |
| zypper from packages.adoptium.net | Repository metadata is signed. Per-package checking is off unless pkg_gpgcheck=1. | Set pkg_gpgcheck=1 for the Adoptium repository. |
| apk from packages.adoptium.net | Upload access worked. How Artifactory signs and indexes Alpine uploads was not fully tested. | Pause installs until Adoptium confirms rotation and a repository review. |
| actions/setup-java with distribution: temurin | It uses GitHub release files through api.adoptium.net, not the marketplace listing. Version 6 checks the SHA-256; a GPG failure is only a warning by default. | Set verify-signature: true and pin the action to a commit. |
| adoptium.net marketplace page or API | The Temurin 17.0.21.1+2 Linux x64 link was changed and re-signed for 4 minutes 10 seconds. | Verify any archive fetched through the marketplace page or API on 2026-12-24. |
| Docker eclipse-temurin | The Official Image is built by Docker's official-images program. Adoptium's Docker Hub login cannot push to it. | Pin a digest. |
| Docker adoptopenjdk/\* | A probe tag was added with the same digest as latest, and the account could write to the namespace. | Pin a known-good digest from before 2026-12-24 and move to eclipse-temurin. |

Check what is installed on each host:

```bash
dpkg-query -W -f='${binary:Package}\t${Version}\t${Status}\n' 'temurin-*' 'adoptium-*'
rpm -qa 'temurin*' --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\t%{INSTALLTIME:date}\n'
apk info | grep '^temurin-'
docker images --digests | grep -Ei 'adoptopenjdk|temurin'
```

Only the rows that say `install ok installed` are installed on Debian. To verify an archive you still have, use the commands in "How do I fix it?".

## How do I fix it?

There is no customer-side code patch. The remedy is to verify what you downloaded, stop the exposed package channels until Adoptium finishes its review, and turn on signature checks that fail closed.

1.  Pause new installs and upgrades from packages.adoptium.net, including adoptium-ca-certificates, on apt and apk hosts. Block `*.dnslog.cn` on build runners and developer machines.
2.  Verify the Temurin 17.0.21.1+2 Linux x64 archive if you fetched it through the marketplace page or API on 2026-12-24. Run this in the folder that holds the original file. It checks the release GPG signature and the published SHA-256.
    
    `bash set -e F=OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz B=https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2 FPR=3B04D753C9050D9A5D343F39843C48A565F8F04B test -f "$F" curl -fLO "$B/$F.sig" curl -fLO "$B/$F.sha256.txt" export GNUPGHOME="$(mktemp -d)" gpg --keyserver hkps://keyserver.ubuntu.com --recv-keys "$FPR" gpg --status-fd 1 --verify "$F.sig" "$F" | grep -q "VALIDSIG.*$FPR" sha256sum -c "$F.sha256.txt" echo "OK: signed by $FPR and checksum matches"`
    
    The script stops at the first failure. It proves the archive came from the release and that its bytes match. It does not check an installed JDK folder, a.deb, a.rpm, an.apk or a container image.
    
3.  In GitHub Actions, set `verify-signature: true` on `actions/setup-java@v6` and pin the action to a commit. Without it, a failed GPG check is only a warning.
    
4.  Pin every Temurin container to a digest you recorded before 2026-12-24. Keep `gpgcheck=1` for RPM and add `pkg_gpgcheck=1` for zypper.
5.  If you mirror or fork an Adoptium repository, check its audit log, job logs and stored paths for the accounts, branches, workflows and markers listed in "How do I check if I was compromised?".
6.  Wait for Adoptium's all-clear before you resume apt or apk installs or upgrades. The API is offline, so setup-java downloads through it may fail until Adoptium restores it. A successful rotation is not a repository review, and the project has not published the latter.

The workarounds have limits. The GPG and checksum check does not cover an installed JDK, a distribution package or an image. The apt repository has no per-package signature, so a package accepted into its signed index would look valid. The marketplace API may have served the changed link for an unknown period. And a mirror that fetched during the incident may still serve the old copy.

## What is the root cause?

The root cause is a compromise of Adoptium's CI trust path, not a code flaw in Temurin. Two bot accounts with write access pushed workflows that ran with repository secrets, and the marketplace signing key was among those secrets.

The workflows were pushed to their own branches. Each one ran on a push to that branch, so nobody had to review or merge it. Several repositories let any branch read their release secrets.

The payload then printed each secret as a list of decimal numbers. GitHub masks a stored secret and some known encodings such as base64. It did not recognise the decimal form, so the log showed the value in clear.

This excerpt is from the public workflow SafeDep published. It shows the branch trigger and the secret the job read:

```yaml
name: probe776
on:
  push:
    branches: ["probe776"]
permissions:
  contents: read
jobs:
  probe:
    runs-on: ubuntu-latest
    steps:
      - name: dump
        env:
          SLACK_BOT_TOKEN: ${{ secrets.SLACK_BOT_TOKEN }}
          SLACK_TEAM_ID: ${{ secrets.SLACK_TEAM_ID }}
        run: |
          # payload omitted
```

The same pattern reached the marketplace signing key. Adoptium publishes its Temurin listings as JSON files in the marketplace-data repository. Each file has an RSA signature made with `TEMURIN_RSA_PRIVATE`. A workflow that targeted that key was pushed to marketplace-data at 13:23 UTC.

At 15:24 UTC the adoptium-bot account opened pull request 336, titled "probe957: temporary marketplace data integrity test". The bot merged its own pull request at 15:26 UTC. The commit changed the download link for Temurin 17.0.21.1+2 Linux x64 and replaced both signature files. StepSecurity checked the new signatures with OpenSSL against the public key in Adoptium's own validator workflow. Both returned "Verified OK".

This is the link change from the public commit:

```
-        "link" : "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz",
+        "link" : "http://93ymtz.dnslog.cn/probe957-cc47de5a0092/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz",
```

The archive name and the SHA-256 stayed the same. A client that checks the checksum would reject a different file. A client that trusts only the marketplace signature would accept the changed link, because the signature was valid.

## How is it exploited?

The actor used the two bot accounts in a sequence that moved from secret theft to a signed marketplace change.

1.  At 12:49 UTC on 2026-12-24, eclipse-temurin-bot pushed the first Azure login probe to the infrastructure repository. The login failed.
2.  Between 12:52 and 13:24 UTC, workflows in four repositories printed secrets into public logs. They included the Artifactory login, the Docker Hub login, the marketplace signing key and several bot tokens.
3.  At 13:22 UTC the account began pushing probe code to ci-jenkins-pipelines master. The code tried to read Jenkins credentials and the temporary files of the job that signs Temurin releases. The account reverted the probes later.
4.  At 14:47 UTC adoptium-bot pushed an Azure OIDC workflow directly to the production branch of api.adoptium.net. Azure accepted the login, and the workflow printed Azure access tokens and listed storage and registries. Key Vault reads and Kubernetes commands were denied.
5.  At 15:08 UTC the Docker Hub account adoptopenjdkuser added the tag probe654-test to adoptopenjdk/centos7_build_image. The tag pointed at the same digest as latest.
6.  At 15:26:50 UTC adoptium-bot pushed the marketplace change. The listing pointed at `93ymtz.dnslog.cn` and carried a new valid signature. The bot reverted the change at 15:31:00 UTC, 4 minutes 10 seconds later.
7.  At 15:50 UTC eclipse-temurin-bot pushed three more commits to ci-jenkins-pipelines. The code tried to reach the GPG signing job and the code-signing machine. The last payload had a decoding bug, and the account reverted the three commits at 16:02 UTC.

The actor did not need to change a release file. The signed listing was enough to make a marketplace client follow a different link.

## How does the attack flow?

A compromised bot account printed release secrets into a public log, used the marketplace signing key to re-sign a changed listing, and reverted it before the project confirmed the incident.

flowchart LR A\["Compromised bot accounts"\] --> B\["Push branch workflows"\] B --> C\["Secrets printed as decimal numbers"\] C --> D\["Marketplace signing key stolen"\] C --> E\["Azure access token printed with Contributor role"\] D --> F\["Changed Temurin link signed with the real key"\] E --> G\["Storage and registries listed"\] F --> H\["Listing reverted after 4 minutes 10 seconds"\]

The missing control is at the first step: a bot could push a branch workflow that read release secrets without a human review.

## What can an attacker do?

With the marketplace signing key, an attacker can sign a changed Temurin listing that marketplace clients accept. The effect is a redirect: a client that does not check the archive checksum can be sent to another host for a file with the official name. The attacker still needs that host to serve a file, and a checksum check rejects a different archive.

The other secrets widen the impact. The Azure identity held Contributor on the subscription, so it could manage resources, list storage and list container registries. Key Vault reads and Kubernetes commands were denied. The Artifactory login could upload to the deb, rpm and apk repositories. The Docker Hub login could write to the adoptopenjdk namespace. The bot tokens gave write access to the repositories they belonged to.

The Jenkins access is the least certain and the most sensitive. The pushed code tried to read the credentials and the temporary files of the job that signs Temurin releases. StepSecurity could not see the Jenkins logs, so it does not know whether the code ran. It also does not know what the code printed, and the last payload had a bug.

A stolen release GPG key would matter more than the marketplace key. The release key signs the JDK archives themselves.

The conditions are important. The marketplace API reads the repository on a schedule, so it is not known whether it served the changed listing or for how long. StepSecurity found no release asset changed after 2026-12-08 in the six JDK versions it checked. SafeDep found the package indexes unchanged and the official Docker image unchanged at 18:20 UTC. No source reports a malicious Temurin release.

## Why does the fix work?

The separation between the two keys limits the damage. The marketplace key signs listing metadata. The release GPG key signs the JDK archives, and it was not among the GitHub secrets StepSecurity lists. The archive's SHA-256 also stayed the same in the changed listing, so a checksum check rejects a substituted file.

Adoptium's response removes the leaked marketplace key from use if the rotation covered it. Adoptium says it rotated all affected secrets and took the API offline while it verifies its build systems and releases. That stops the forged listing from being refreshed with the old key.

The response does not repair an archive that a client already fetched from the outside host. It also does not prove that the Jenkins signing job was not reached.

For a reader, the durable fix is to verify the artifact rather than the listing. The release signature and the SHA-256 are checked against the release, not against the marketplace API. Set `verify-signature: true` so a failed GPG check stops the job. Keep `gpgcheck=1` for RPM and set `pkg_gpgcheck=1` for zypper. The apt repository remains the weak channel, because its packages are not individually signed.

## How do I check if I was compromised?

Check your downloads, the package version and the network logs. The published indicators belong to Adoptium's accounts and CI. They are useful for a mirror, a fork or a shared runner, not as proof that a customer host was attacked.

-   Search proxy, DNS and CI logs from 12:49 UTC on 2026-12-24 for `93ymtz.dnslog.cn`, the path `/probe957-cc47de5a0092/` and any `dnslog.cn` subdomain.
-   Search for the workflow files `ci-ops-probe.yml`, `oidc-az-probe.yml`, `probe776.yml`, `probe881.yml`, `probe881m.yml`, `probe881m2.yml` and `la-probe-993.yml`, and for branches starting `ci-ops-probe-`, `oidc-probe-` and `probe957-`.
-   Search the job logs for the markers `_ORDS=`, `ATOKEN_OD=`, `TOKOD[`, `TOKEN_B64`, `HEXCRED`, `PROBE529_*`, `CRED614_*` and `PROBE682*_START`.
-   Search for the accounts `eclipse-temurin-bot` (id 81643974) and `adoptium-bot` (id 81295168), the Artifactory user `adoptium-bot`, and the Docker Hub user `adoptopenjdkuser` with the tag `probe654-test`.
-   Check the Artifactory paths `deb/_probe_625.deb`, `deb/pool/main/a/adoptium-probe-test/`, `rpm/_probe_*.txt`, `rpm/~../trav9.txt` and `apk/_probe_531.txt` if you mirror the repository.

A hit on a generic path is a lead, not proof. No customer-side indicator has been published, and an attempt that failed may leave no trace.

## Timeline

-   2026-12-24 12:49 UTC: eclipse-temurin-bot pushes the first Azure login probe to the infrastructure repository.
-   2026-12-24 13:23 UTC: a workflow targeting the marketplace signing key is pushed to marketplace-data.
-   2026-12-24 14:40 UTC: SafeDep opens public issue 4634 with the first report.
-   2026-12-24 14:47 UTC: adoptium-bot pushes the Azure OIDC workflow to the production branch of api.adoptium.net, and the login succeeds.
-   2026-12-24 15:26:50 UTC: the marketplace commit changes the Temurin 17 link and re-signs the listing.
-   2026-12-24 15:31:00 UTC: the listing is reverted, 4 minutes 10 seconds after the change.
-   2026-12-24 16:02 UTC: the last suspicious push is reverted.
-   2026-12-24 19:10 UTC: Adoptium confirms the incident on X and says it has rotated all affected secrets and taken the API offline.
-   2026-12-25: The Hacker News reports the incident and Adoptium's statement.

The incident moved from the first bot push to a signed listing change in 158 minutes.

![The Temurin listing was re-signed 158 minutes after the first bot push and reverted 4 minutes later](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3efab2f25c5f4a7b.svg "Figure 1: Minutes from the first bot push to each event. Source: StepSecurity, SafeDep and the Adoptium commit timestamps, checked December 25, 2026")

Figure 1: Minutes from the first bot push to each event. Source: StepSecurity, SafeDep and the Adoptium commit timestamps, checked December 25, 2026

## FAQ

### Was a Temurin release compromised?

No changed release asset was found. StepSecurity saw no asset change after 2026-12-08 in the six JDK versions it checked. SafeDep found the JDK 17.0.21.1 archive, its checksum and its signature unchanged at 18:20 UTC on 2026-12-24. The changed object was the marketplace listing, which pointed at another host for 4 minutes 10 seconds.

### Is there a CVE or a CISA KEV entry?

No CVE is assigned. The incident is not in the CISA Known Exploited Vulnerabilities catalog as of 2026-12-25; the catalog is version 2026.12.23 with 1,867 records.

### Was this an authorized penetration test?

Four commit messages mention a penetration test, and one says "authorized pentest". No public confirmation from Adoptium or the Eclipse Foundation had appeared by 2026-12-25. Treat the activity as a real compromise until the project says otherwise.

### What should I do if I downloaded Temurin 17.0.21.1+2 on 2026-12-24?

Verify the archive with the GPG signature and the SHA-256 from the official release, using the commands in "How do I fix it?". If the check fails, preserve the file and the logs and treat the host that ran it as exposed. A checksum match proves the bytes, not that the host is clean. The 17.0.21.1+2 Linux x64 link was the only listing changed in the incident. To check another archive, put its file name on the F= line of the script and its release download folder on the B= line.

### Is the marketplace signing key the same as the release signing key?

No. The marketplace key signs listing metadata, and the release GPG key signs the JDK archives. StepSecurity says the release key was not among the targeted GitHub secrets, and the signatures on the release files still verify.

### Which channel is most exposed?

The apt repository. Its upload login leaked, Debian packages there are not individually signed, and an accepted upload could reach an index signed with the real key. No altered package appeared in the indexes StepSecurity checked, but the project has not finished its repository review.

## References

-   StepSecurity, "Adoptium CI Incident: Two Bot Accounts Exposed Release Secrets, Reached Azure, and Re-Signed a Temurin Marketplace Listing", published 2026-12-24 (checked December 25, 2026): https://www.stepsecurity.io/blog/adoptium-ci-compromise-bot-accounts-release-secrets-azure-temurin
-   SafeDep, "Eclipse Temurin JDK Metadata Signing Key and Infrastructure Secrets Leaked", published 2026-12-24 (checked December 25, 2026): https://safedep.io/blog/adoptium-ci-secrets
-   Adoptium, marketplace-data pull request 336, opened and merged 2026-12-24 (checked December 25, 2026): https://github.com/adoptium/marketplace-data/pull/336
-   Adoptium, marketplace-data commit 04da77a, 2026-12-24 (checked December 25, 2026): https://github.com/adoptium/marketplace-data/commit/04da77a6724704f9558889340dc55a3bd1d74e36
-   Adoptium, api.adoptium.net commit 018ab4d, 2026-12-24 (checked December 25, 2026): https://github.com/adoptium/api.adoptium.net/commit/018ab4d1555a9d9d90bb39c0cd2af13fd9aeb57b
-   Adoptium, infrastructure issue 4634, opened 2026-12-24 (checked December 25, 2026): https://github.com/adoptium/infrastructure/issues/4634
-   Adoptium, GPG verification guide (checked December 25, 2026): https://adoptium.net/installation/gpg-verification/
-   Adoptium, statement on X, 2026-12-24 (checked December 25, 2026): https://x.com/adoptium/status/2136177602809225510
-   The Hacker News, "Leaked Adoptium Key Used to Sign Temurin 17 Marketplace Listing with Altered Download URL", published 2026-12-25 (checked December 25, 2026): https://thehackernews.com/2026/12/leaked-adoptium-key-used-to-sign.html
-   CISA, Known Exploited Vulnerabilities catalog, version 2026.12.23 (checked December 25, 2026): https://www.cisa.gov/known-exploited-vulnerabilities-catalog
