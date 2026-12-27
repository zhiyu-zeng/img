---
title: "Three Obscure Open-Source Flaws: OpenPanel, SeaDoc and Hanko All Shipped a Sandbox Escape, a Prototype Pollution and an Account Takeover"
source: https://garrettstimpson.ca/posts/2026/12/26/openpanel-seadoc-hanko-three-obscure-open-source-critical-flaws/
source_host: garrettstimpson.ca
clip_date: 2026-12-27T08:56:15+08:00
trace_id: f265ae0e-fab1-41cd-9ade-80e19e6772b8
content_hash: 7a80c70f6b97b3f236678d6373e9226c1576b7478feaff2ce08d67ff270cfcb9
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
notion_page_id: 44375244-d011-819f-8d56-cd814ca534c5
ioc:
  cves:
    - CVE-2026-156530
    - CVE-2026-157897
    - CVE-2026-157933
  cwes:
    - CWE-1321
    - CWE-287
    - CWE-94
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Most vulnerability coverage clusters around the same names: Cisco, Fortinet, Ivanti, Microsoft, the appliances on every perimeter. The bugs that sit unpatched longest are rarely those. They are in the self-hosted open-source tools a small team installed once and forgot, the ones with no PSIRT, no KEV deadline, and a fix that ships as a git tag rather than a security bulletin.

The week of December 21, 2026 produced three of those in a row. All three are critical by CVSS. All three are in projects with real installs and no press coverage. All three were fixed by a pull request.

## At a Glance

| CVE | Project | Class | CVSS 3.1 | Fixed In |
| --- | --- | --- | --- | --- |
| CVE-2026-156530 | OpenPanel | Sandbox escape to worker RCE (CWE-94) | 9.9 | 3.38.0 |
| CVE-2026-157897 | SeaDoc sdoc-server | Prototype pollution to SQLi and OS command execution (CWE-1321) | 9.9 | after 3.0.11 (PR #205) |
| CVE-2026-157933 | Hanko | Improper authentication, account takeover (CWE-287) | 9.1 | 3.1.0 |

None of the three is in CISA KEV. None has a published in-the-wild exploitation report. That is the point: these are the ones that get patched late, if at all.

## OpenPanel CVE-2026-156530: the sandbox that trusted its own validator

OpenPanel is an open-source, self-hosted analytics platform, a Mixpanel-style product you run yourself. Its webhook feature lets a project member write a JavaScript template that transforms an event payload before delivery. That template runs in a child process, and a validator is supposed to keep it inside a sandbox.

The advisory, GHSA-8vg5-8rxw-wx38, describes a bypass that chains three gaps in `packages/core/src/shared/js-runtime/validate.ts`:

1.  **The declared-identifier set is not scope-aware.** `collectDeclaredIdentifiers()` walks the whole template and collects every variable and parameter name into one flat set. A parameter of an inner callback, `[0].map((globalThis, Reflect) => 0)`, therefore makes the real global `globalThis` and `Reflect` acceptable everywhere else in the template, including the outer scope where they resolve to the actual globals.
2.  **Any function value can be called under an allowlisted method name.** `validateCall()` checks the name of the called member (`map`, `filter`, `find`), not the value it holds. A built-in that is merely read, such as `Reflect.get`, can be stored on a local object (`o.map = Reflect.get`) and called as `o.map(...)`. Forbidden keys such as `constructor` are only checked on member-expression syntax, so passing `'constr' + 'uctor'` as an argument to `Reflect.get` is not seen.
3.  **The vm global leads back to the host realm.** `sandbox-child.ts` runs `runInNewContext(script, { payloadJson }, { contextCodeGeneration: { strings: false } })`. Under Bun 1.4.4, the context global’s constructor resolves to the host realm’s `Object`, so `globalThis.constructor.constructor` is the host `Function`. `contextCodeGeneration.strings: false` blocks only the context realm’s `Function` and `eval`, not the host one.

The result: a user with project write access can save a webhook template that passes `validate()` and then runs arbitrary host-realm JavaScript when the integration fires. The child runs as the worker’s user, so the template can call `Bun.spawnSync`, write files, and read the worker’s environment from `/proc/<ppid>/environ` - `DATABASE_URL`, the ClickHouse and Redis URLs, the encryption key. The advisory’s proof of concept returns `uid=0(root)` and the worker’s `DATABASE_URL` from a template the validator marked `{"valid":true}`.

The advisory notes this is the same sink as three earlier advisories (GHSA-6f7h-cvp6-w9w5, GHSA-mc99-9jf5-22cq, GHSA-fmf9-23m7-xg84) but a different bypass; those three payload shapes are rejected at HEAD. Fixed in **3.38.0**.

## SeaDoc CVE-2026-157897: prototype pollution that reached the database and the shell

SeaDoc is the document server behind Seafile’s collaborative editing, `sdoc-server`. Its `applyOperations()` function applies Slate editor operations sent by clients over a socket. The operation paths were not validated, so a crafted `set_node` or `insert_node` with a `__proto__` path could write `Object.prototype` keys.

The fix pull requests (haiwen/sdoc-server #204 and #205, merged December 14, 2026) describe the chain and the remediation. Once `Object.prototype` is polluted:

-   **Auth checks can be bypassed.** The server read JWT claims as inherited properties, so a polluted `Object.prototype` could satisfy the `admin`, `file_uuid`, `username`, `permission` and `exp` checks on both HTTP and WebSocket auth.
-   **SQL injection through the MySQL connection.** The CVE record describes injected values reaching the database layer.
-   **OS command execution via Seahub pickle deserialization.** The record names pickle deserialization in Seahub as the final step to command execution.

The fix validates every operation path as an array of non-negative integers, so `__proto__` (or any non-integer) path element can no longer reach Slate. It recursively rejects `__proto__`, `constructor` and `prototype` keys inside node, properties, newProperties and the whole operation, enforces that at three layers (before socket operations are copied or stored, before pending operations are replayed from `sdoc_operation_log`, and at the top of `applyOperations`), reads JWT claims as own properties on a null-prototype frozen payload, and hardens the users-manager maps with null-prototype objects.

The reporter’s scope note matters: the flaw was reported for **sdoc-server 2.0.15 / 3.0.11 with Seafile CE 14.0.12**. The fix merged to the 2.0 branch; anyone on a 3.x build should confirm the equivalent commit is in their tree. CVSS 9.9, CWE-1321, CVSS 4.0 9.4.

## Hanko CVE-2026-157933: the email that was never verified

Hanko is an open-source authentication and passkey platform. Its `LinkAccount()` flow links a third-party OAuth/OIDC identity to an existing Hanko user by email address. The Flow API path skipped the email-verification check.

That single missing check is an account takeover. An unauthenticated attacker signs in at any configured identity provider using an email address they do not own and have not verified - many providers allow an unverified email, or the attacker controls a provider that returns one - and the flow links that identity to the victim’s existing Hanko account and returns a login token for it. No password, no session, no interaction with the victim.

The fix, PR #2885 (“fix: add validation to prevent linking unverified third-party provider emails”), merged September 22, 2026, added the check during account linking so third-party provider emails must be verified. It shipped in **Hanko v3.1.0**, released October 1, 2026. The CVE was assigned and published December 22. CVSS 9.1, CWE-287, CVSS 4.0 9.3.

There is a follow-up worth noting: PR #3193, merged December 11, 2026, is titled “don’t require a verified provider email when connecting from the profile” - a deliberate relaxation for the logged-in profile-connection flow, which is a different path from the unauthenticated Flow API login that CVE-2026-157933 covers. If you are reading the diff, read both.

## What to do

1.  **OpenPanel:** upgrade to 3.38.0 or later. If you cannot, restrict who has project write access, because the exploit needs a saved webhook template. Rotate the worker’s `DATABASE_URL`, ClickHouse and Redis credentials and the encryption key if any untrusted user had write access before the upgrade.
2.  **SeaDoc / Seafile:** confirm your `sdoc-server` build contains the #205 fix (or the 3.x equivalent). Check `sdoc_operation_log` for operations with `__proto__`, `constructor` or `prototype` in a path, and review Seafile admin grants and file access logs for the window before the patch.
3.  **Hanko:** upgrade to 3.1.0 or later. Then audit linked third-party identities for accounts whose provider email was never verified, and review login tokens issued through the Flow API linking path.

None of these will appear on a KEV deadline. They are fixed by a tag, a pull request and a release note. That is exactly why they are still open somewhere.

* * *

*Sources: [OpenPanel advisory GHSA-8vg5-8rxw-wx38](https://github.com/Openpanel-dev/openpanel/security/advisories/GHSA-8vg5-8rxw-wx38), [SeaDoc PR #204](https://github.com/haiwen/sdoc-server/pull/204) and [PR #205](https://github.com/haiwen/sdoc-server/pull/205), [Hanko PR #2885](https://github.com/teamhanko/hanko/pull/2885) and [v3.1.0 release](https://github.com/teamhanko/hanko/releases/tag/backend/v3.1.0), and the NVD records for CVE-2026-156530, CVE-2026-157897 and CVE-2026-157933.*
