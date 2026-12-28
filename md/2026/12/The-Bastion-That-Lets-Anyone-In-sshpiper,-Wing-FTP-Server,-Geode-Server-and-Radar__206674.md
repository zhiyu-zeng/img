---
title: "The Bastion That Lets Anyone In: sshpiper, Wing FTP Server, Geode Server and Radar"
source: https://garrettstimpson.ca/posts/2026/12/28/sshpiper-wingftp-geode-radar-four-obscure-critical-flaws/
source_host: garrettstimpson.ca
clip_date: 2026-12-28T20:41:34+08:00
trace_id: 207fb56a-1f37-4ad2-b2f9-337aa21e41aa
content_hash: 58cc3688148649e32c654cc8c9c82d0936e78ef43308536cda16b5a90678a7f8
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
notion_page_id: 44475244-d011-818f-9192-eeca30f649e4
ioc:
  cves:
    - CVE-2026-149663
    - CVE-2026-160639
    - CVE-2026-160651
    - CVE-2026-160690
    - CVE-2026-160691
  cwes:
    - CWE-1390
    - CWE-287
    - CWE-346
    - CWE-829
    - CWE-94
  hashes: []
  domains: []
  tools: []
  techniques: []
---

An authentication check that returns `true` is the shortest path to a breach there is. This week’s CVE feed had four of them, and none is in the Known Exploited Vulnerabilities catalog: a Go SSH bastion whose password callback fails open, an FTP server that executes its own session files, a mod-distribution server that treated any GitHub token as proof of who you are, and a Kubernetes dashboard that ran whatever command a Secret told it to run.

All four CVE records were published **December 26-28, 2026**. None is in the CISA Known Exploited Vulnerabilities catalog as of catalog version 2026.12.23 (1,867 entries, zero additions since December 24). None has a public exploitation report. All four are fixed.

## At a Glance

| CVE | Product | Class | CVSS | Fixed In |
| --- | --- | --- | --- | --- |
| **CVE-2026-160651** | sshpiper (kubernetes, yaml plugins) | Improper Authentication (CWE-287) | 10.0 (4.0) | 1.6.4 |
| **CVE-2026-149663** | Wing FTP Server | Code Injection (CWE-94) | 9.4 (4.0) | 8.2.7 |
| **CVE-2026-160690** | Geode Server | Weak Authentication (CWE-1390) | 9.6 (3.1) / 9.4 (4.0) | 0.61.2 |
| **CVE-2026-160691** | Geode Server | Weak Authentication (CWE-1390) | 9.5 (4.0) / 9.0 (3.1) | 0.61.2 |
| **CVE-2026-160639** | Radar | Code Injection (CWE-94), Untrusted Functionality (CWE-829) | 9.4 (4.0) / 9.0 (3.1) | 1.21.5 |

## sshpiper: the password callback that always says yes

sshpiper is a Go SSH bastion: it accepts the connection, picks an upstream host from a pipe definition, and proxies the session. The pipe can carry its own upstream credentials - a private key from a Kubernetes Secret, a password Secret, or a `kubectl exec` bridge into a pod - so the user never needs a shell account on the target.

The bug is in `TestPassword()`, the function that decides whether the password the client just typed is acceptable. In both `plugin/kubernetes` and `plugin/yaml` it is written to allow password passthrough: if no downstream password list is configured, accept whatever the client sent and let the upstream sshd be the judge. That reasoning only holds when the upstream also wants a password. When the pipe supplies its own upstream credentials, there is no upstream password check to fall back on, and the callback still returns `true`:

```go
// plugin/kubernetes/skel.go:162,176
pwdmatched := len(pwds) == 0
...
return pwdmatched, nil // returns true even when to.PrivateKeySecret, to.PasswordSecret, or kubectl_exec_cmd is active

// plugin/yaml/skel.go:169-171
func (s *skelpipePasswordWrapper) TestPassword(conn libplugin.ConnMetadata, password []byte) (bool, error) {
    return true, nil // returns true even when to.PrivateKey or to.PrivateKeyData is set
}
```

A second path in the YAML plugin makes it worse. `SupportPublicKey()` asks whether any of `authorized_keys`, `authorized_keys_data`, `trusted_user_ca_keys` or `trusted_user_ca_keys_data` is populated, and an explicitly empty value - `authorized_keys: ""` or `authorized_keys_data: []` - makes it return false, silently downgrading the pipe to the password wrapper above.

The preconditions are a pipe that configures plugin-managed upstream credentials (`kubectl_exec_cmd: "true"`, `to.private_key_secret`, `to.password_secret`, or `to.private_key*`) while omitting the `from.authorized_keys*` / `htpasswd*` fields, all of which the CRD and JSON schemas permit. The advisory’s proof of concept calls `PasswordCallback` with the username `alice` and the password `wrong-password` and gets back an upstream connection carrying the generated kubesshd private key or the stored Secret.

The consequence: an unauthenticated remote attacker who knows or guesses a matching username - including a regex catch-all `.*` - logs in with any password and reaches the upstream hosts or pods with the stored keys, secrets or `pods/exec` access. CVSS 4.0 scores it **10.0**.

The advisory notes the same class of check already exists elsewhere in the codebase: `plugin/docker/docker.go` skips `docker_exec_cmd=true` containers that have no public keys, and `plugin/yaml/skel.go` has a `.Configured()` check for `known_hosts` added in PR #820. The fix is to fail closed in `TestPassword` whenever upstream credentials are plugin-managed, and to use `.Configured()` in `SupportPublicKey()` so an explicitly empty public-key config never downgrades to password mode.

**Fixed in sshpiper 1.6.4** (commit `e23b80e`). The GitHub advisory GHSA-37w2-qqmw-fjcw was published December 11, 2026; the CVE record followed on December 28. If you run sshpiper with the kubernetes or yaml plugin, read the pipe definitions, not just the version number: a pipe that was already misconfigured is the one that matters.

## Wing FTP Server: the session file is code

Wing FTP Server’s web panel keeps each login session in a file written in Lua format. When the panel needs the session back it calls `loadfile()` on that file - which is to say, it executes it. Nothing escapes the values written into the file first, so any data that lands in a session file is run as code.

That alone would be a curiosity if the session files were out of reach. They are not. The session folders can be renamed and replaced by local, unprivileged users, so an attacker holding a regular, non-administrator service account can swap a session folder for one of their own and put a command inside the session file. The next time a logged-in user or an administrator reloads the web panel, the injected command runs with the privileges of the panel - root.

CERT Polska coordinated the disclosure and published the advisory on December 28, 2026, crediting Olek Malinowski. CVSS 4.0 **9.4**, CWE-94, all versions below **8.2.7** affected, fixed in 8.2.7.

The lesson is the one every “the config file is a program” bug teaches: a file format that can express code will eventually be handed attacker-controlled data. Session state should be data - JSON, a database row - and if it must be Lua, it should be serialized and parsed, never loaded.

## Geode Server: any GitHub token is a login

Geode is a mod loader and mod index for Geometry Dash. Its server handles logins, mod submissions and loader releases, and it lets people sign in with GitHub. The endpoint `POST /v1/login/github/token` takes a GitHub access token and returns a Geode authentication token.

The bug is that `get_user()` in `src/auth/github.rs` only asked GitHub who the token belonged to:

```rust
let resp = self.http_client
    .get("https://api.github.com/user")
    .bearer_auth(token)
    .send()
    .await?;
resp.json::<GitHubFetchedUser>().await
```

It checked the user the token was issued to and never checked the token’s audience - which OAuth application it was issued to. GitHub returns the profile for any valid token, including a zero-scope token minted by an attacker-controlled OAuth app that the victim clicked through. So the attacker gets the victim to authorize their app, takes the resulting token, and exchanges it for a Geode token as that user. **CVE-2026-160690**, CVSS 3.1 **9.6**, CVSS 4.0 9.4, CWE-1390 with CWE-346.

The second flaw is the fallback path. When the endpoint cannot determine a user from the submitted token, it treated a GitHub App installation token scoped to a single repository - including a GitHub Actions `GITHUB_TOKEN` - as proof of the repository owner’s identity. Anyone who can run a workflow in a repository the victim owns (a collaborator, or a contributor whose pull requests trigger workflows), anyone holding a leaked repository token, or anyone who can mint a token with a malicious or breached GitHub App the victim installed, can exchange it for a Geode token as the owner. **CVE-2026-160691**, CVSS 4.0 **9.5**, CVSS 3.1 9.0.

Why the scope change in the scoring: Geode accounts are not just logins. Verified developers can publish mod updates without review, index staff can approve them, administrators can publish loader updates that install on launch. A taken-over account is a supply-chain foothold into every user’s game. The advisory’s own timeline is short - found November 25, reported November 26, acknowledged and fixed November 28, advisory published December 4 - and the CVE records were published December 28.

**Fixed in Geode Server 0.61.2** (commit `7aa519a`). Affected ranges: 0.36.0 through 0.61.1 for CVE-2026-160690, 0.39.2 through 0.61.1 for CVE-2026-160691. Reported by ggodpl. If you operate a Geode-compatible server, the fix is to verify the token’s audience against your own OAuth application and to stop treating repository-scoped tokens as user identity.

## Radar: the kubeconfig that runs a command on your laptop

Radar is a Kubernetes visibility tool from Skyhook: a kubectl plugin, a CLI and a desktop app. It can also talk to Cluster API management clusters, and when you click Connect on a Cluster API cluster it loads the kubeconfig stored in that cluster’s `<cluster>-kubeconfig` Secret.

A kubeconfig is not passive data. It can carry an `exec` credential plugin or an `auth-provider` block that tells the Kubernetes client to run a command to obtain credentials. Radar used that setting as-is. So a user who can create or edit Secrets in one namespace of the Cluster API management cluster can plant a kubeconfig whose `exec` plugin runs a command, and when the person running Radar clicks Connect, that command runs on their computer, as them, with access to their kubeconfig and cloud credentials.

**CVE-2026-160639**, CVSS 4.0 **9.4**, CVSS 3.1 9.0, CWE-94 and CWE-829. Reported by Fabio Cinicolo (@cxnturi0n) of Argo S.p.A. The GitHub advisory GHSA-h4q4-5hfg-qpqc was published before a CVE existed; the CVE record followed on December 27.

Two scoping notes matter. Radar installed in a cluster with Helm is not affected, and Radar with authentication turned on is not affected - both turn Connect off. The affected surface is the desktop app, the CLI and the kubectl plugin running on a workstation.

**Fixed in Radar 1.21.5** (commit `a45e34f`). Radar now refuses a kubeconfig from a Cluster API Secret if any user or cluster in it runs a command or reads a local file, and reports which setting it found. Kubeconfigs with inline credentials, which Cluster API writes by default, connect as before. The advisory lists affected versions as 1.4.4 to 1.21.1; the NVD record says “1.4.4 before 1.21.5”, so treat anything below 1.21.5 as affected. Workaround until you upgrade: do not click Connect on Cluster API clusters in namespaces where people you do not fully trust can write Secrets.

## What They Have in Common

Four different products, four different languages, one shape: a trust decision made on the wrong evidence.

-   sshpiper asked “did the client supply a password?” when the question was “is this client allowed to use the upstream credentials this pipe holds?”
-   Wing FTP Server asked “is this a session file?” when the question was “is this file data or code?”
-   Geode Server asked “is this a valid GitHub token?” when the question was “was this token issued to us, for this user?”
-   Radar asked “is this a kubeconfig?” when the question was “should this file be allowed to execute anything?”

None is memory corruption. None shows up on a version scanner as a crash. Each is a check that exists, runs, and answers a slightly different question than the one that mattered - which is why they sit in the CVE feed for weeks with no KEV entry and no exploitation report, and why the fix is a version bump plus a look at the configuration that made the bug reachable.

## What Defenders Should Do

-   **sshpiper**: upgrade to 1.6.4. Then audit every Pipe that sets `kubectl_exec_cmd`, `private_key_secret`, `password_secret` or `to.private_key*` and confirm it also sets `from.authorized_keys*` or `htpasswd*`. A pipe with plugin-managed upstream credentials and no downstream auth was an open door.
-   **Wing FTP Server**: upgrade to 8.2.7. Check the web panel’s session directory for unexpected folders or files, and review which accounts have non-administrator access to the host.
-   **Geode Server**: upgrade to 0.61.2. Review the account roster for unexpected staff or verified-developer grants, and check the server’s logs for `/v1/login/github/token` calls that did not come from the legitimate GitHub Actions flow.
-   **Radar**: upgrade to 1.21.5. If you run it against a Cluster API management cluster, check the `<cluster>-kubeconfig` Secrets in namespaces where non-administrators can write, and look for `exec` or `auth-provider` blocks in them.

* * *

*Sources: [sshpiper advisory GHSA-37w2-qqmw-fjcw](https://github.com/tg123/sshpiper/security/advisories/GHSA-37w2-qqmw-fjcw) and [fix commit e23b80e](https://github.com/tg123/sshpiper/commit/e23b80e0001d7cba031dbb84030812e10b845c5f), [CERT Polska: CVE-2026-149663](https://cert.pl/posts/2026/12/CVE-2026-149663), [Geode Server advisory 01](https://github.com/ggodpl/geode-server-security-advisory/blob/main/advisories/01-github-token-audience.md) and [advisory 02](https://github.com/ggodpl/geode-server-security-advisory/blob/main/advisories/02-repo-token-owner-fallback.md), [Radar advisory GHSA-h4q4-5hfg-qpqc](https://github.com/skyhook-io/radar/security/advisories/GHSA-h4q4-5hfg-qpqc), the CVE records for CVE-2026-160651, CVE-2026-149663, CVE-2026-160690, CVE-2026-160691 and CVE-2026-160639, and the CISA KEV catalog (2026.12.23).*
