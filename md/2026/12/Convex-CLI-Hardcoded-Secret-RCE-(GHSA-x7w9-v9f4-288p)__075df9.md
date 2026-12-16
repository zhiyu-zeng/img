---
title: Convex CLI Hardcoded Secret RCE (GHSA-x7w9-v9f4-288p)
source: https://blog.ostorlab.co/convex-cli-hardcoded-secret-rce-ghsa-x7w9-v9f4-288p.html
source_host: blog.ostorlab.co
clip_date: 2026-12-16T09:44:53+08:00
trace_id: 80f2b02e-52c9-48d6-bfb6-41290b84407c
content_hash: da6c198efb9aa1e0e1a12c5b40e1662efa7bc2ef03217ebd9fc310c21eae320d
status: synced
tags:
  - 漏洞分析
  - 开发工具
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: TL;DR：Convex CLI 1.41.0 之前的本地部署共用同一个硬编码 instance secret，攻击者可据此推导出 admin key，并借恶意网页在开发者机器上执行代码，需升级后运行 `npx convex dev` 重新生成凭据。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43875244-d011-8171-9d38-d3ff9f976d00
ioc:
  cves: []
  cwes: []
  hashes:
    - 4361726e697461732c206c69746572616c6c79206d65616e696e6720226c6974
    - 58a14389d5752cc9c3303f6fe71a1d942453c821
    - be1b92660f78cf0d139e59d3a9b19ec21f29d80e
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> TL;DR：Convex CLI 1.41.0 之前的本地部署共用同一个硬编码 instance secret，攻击者可据此推导出 admin key，并借恶意网页在开发者机器上执行代码，需升级后运行 `npx convex dev` 重新生成凭据。
> 
> - **受影响范围：** 受影响版本为 npm `convex` CLI 1.15.0–1.40.x（仅本地部署），修复版本为 1.41.0；同时满足三个条件时才受影响：本地部署由旧版 CLI 启动、部署处于运行状态、开发者访问攻击者控制的页面。云部署、自托管部署和匿名部署不受影响。
> - **漏洞成因：** 在 `utils.ts`（99–104 行）中，`LOCAL_BACKEND_INSTANCE_SECRET` 是一个公开常量；当 `config.instanceSecret` 为空时，`run.ts` 会把它作为默认值传入。此外，`router.rs` 的 CORS 层使用 `AllowOrigin::mirror_request()`，且 `GET /instance_name` 无需鉴权，因此任何网页都能读取部署名，并访问 `127.0.0.1:3210` 上的认证接口。
> - **利用链：** 页面先读取部署名，再用公开常量生成 admin key（`convex-local-backend keygen admin-key`），通过 `/api/check_admin_key` 校验后推送并运行 Node.js action，从而以开发者权限执行代码。PoC 仅验证到 key 校验通过。
> - **修复动作：** 升级后必须对每个含本地部署的项目执行 `npx convex dev --once --skip-push`；只有它会在 `upgrade.ts` 中替换 secret 与 admin key，`convex env`、`convex run` 等不会。修复提交 `58a14389` 新增 `secrets.ts`，为每个部署生成随机 32 字节 secret，并调用后端 `keygen` 生成 admin key。
> - **检测与遗留：** 检查 `.convex/local/default/config.json`（旧版为 `~/.convex/convex-backend-state/`）的 `instanceSecret` 是否等于 legacy 值或缺失；临时缓解为停止本地部署并改用 `npx convex dev --cloud`，但这不会清除旧 secret。无 CVE、无 KEV 记录、暂无已知在野利用，情况截至 2026-12-15。

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d931fa20bbd861f3.png)

## TL;DR

-   Convex CLI before 1.41.0 used one hardcoded instance secret for every local deployment. An attacker can derive an admin key from it, and a web page can use that key to run code on the developer's machine.
-   You are exposed if a local deployment was last started by a CLI older than 1.41.0 and you visit a page an attacker controls while it runs. Cloud, self-hosted and anonymous deployments are not affected by this flaw.
-   GitHub rates the advisory High and publishes no CVSS score. A proof of concept is public, no exploitation is known, and no CVE is assigned, so the issue cannot be in CISA KEV (catalog 2026.12.11, checked 2026-12-15).
-   Upgrade to `convex@1.41.0` or later, then run `npx convex dev` in every project with a local deployment so the CLI replaces the secret. "How do I fix it?" gives the stop-the-deployment workaround.

## Am I affected?

You are affected when a local deployment is running, it was started by a CLI older than 1.41.0, and you visit a page an attacker controls. All three conditions must hold.

-   The project uses a local deployment. Convex documents these as development deployments the CLI runs on the developer's computer, for example with `npx convex dev --local` or `npx convex deployment create local`.
-   That deployment was last started by a `convex` CLI older than 1.41.0. A deployment whose saved configuration still holds the legacy secret, or no secret at all, is in this group.
-   While the deployment runs, the developer visits a page controlled by an attacker. The page must be able to reach the backend port, which is 3210 unless that port is in use.

Convex cloud deployments are not affected. Self-hosted deployments are not affected either, because they use an instance secret the operator generates. Anonymous deployments and agent mode are also outside this flaw: the advisory says they have used a random instance secret since `convex@1.22.0`.

The advisory lists one affected range, `>= 1.15.0, < 1.41.0`. Version 1.15.0 shipped on 2024-08-28 and 1.41.0 on 2026-06-09. The current release is 1.51.2, published on 2026-12-09.

| Install | Affected versions | Fixed version |
| --- | --- | --- |
| npm `convex` CLI, local deployments | 1.15.0 to 1.40.x | 1.41.0 |

npm recorded 2,854,828 downloads of the `convex` package in the week ending 2026-12-13. The convex-backend repository has 12,855 stars and 876 forks as of 2026-12-15.

Check the version installed in the project:

```bash
npm ls convex
npx convex --version
```

With pnpm, or Yarn 1:

```bash
pnpm list convex
yarn list --pattern convex
```

Then check whether the local deployment still uses the legacy secret. The CLI stores the deployment configuration in `.convex/local/default/config.json` in the project. Older installations keep it under `~/.convex/convex-backend-state/`. An `instanceSecret` that equals the legacy value, or is missing, means the deployment used the hardcoded secret:

```lua
python3 - <<'PY'
import glob, json, os

legacy = "4361726e697461732c206c69746572616c6c79206d65616e696e6720226c6974"
paths = [".convex/local/default/config.json"]
paths += glob.glob(os.path.expanduser("~/.convex/convex-backend-state/*/config.json"))
for path in paths:
    if not os.path.exists(path):
        continue
    config = json.load(open(path))
    secret = config.get("instanceSecret")
    state = "legacy secret" if secret in (None, legacy) else "random secret"
    print(path, state, config.get("backendVersion"))
PY
```

A line that ends in `legacy secret` means that deployment was started with the public constant. A line that ends in `random secret` means the CLI already replaced it. A deployment that does not appear has no saved configuration, so start it once with the current CLI before relying on the check.

## How do I fix it?

Upgrade the CLI in every project that uses a local deployment, then run `npx convex dev` so the CLI replaces the deployment's instance secret and admin key and restarts the backend.

1.  Upgrade the package. With npm, run `npm install convex@latest`. With pnpm, run `pnpm add convex@latest`. With Yarn, run `yarn add convex@latest`. With Bun, run `bun add convex@latest`. Version 1.41.0 is the first fixed release. The `@latest` tag currently installs 1.51.2.
2.  In each project with a local deployment, run `npx convex dev --once --skip-push`. The CLI sees the stored legacy secret, generates a random 32-byte secret and a new admin key, saves them, and starts the backend with the new secret.
3.  Re-run the configuration check from "Am I affected?" and confirm the project now reports `random secret`. The old admin key stops working after the restart.

The advisory says other commands that can start a local deployment, such as `npx convex env` or `npx convex run`, keep the old secret. Only `npx convex dev` performs the credential replacement, so run it in every affected project before using the deployment again.

If you cannot upgrade yet, stop the local deployment and switch the project to a cloud development deployment:

1.  Stop `npx convex dev` and any other Convex command that started the local backend. On Convex 1.40.0 and earlier, you can also select a cloud deployment with `npx convex deployment select dev`.
2.  Start a cloud development deployment with `npx convex dev --cloud`.

This workaround covers one project at a time. It does not replace the secret stored by the local deployment. The deployment keeps accepting admin keys made from the old secret whenever it runs, until you upgrade and run `npx convex dev`.

The workaround also does not cover other projects on the same machine. Upgrade and run `npx convex dev` in every project to close the issue.

## What is the root cause?

Convex CLI local deployments are development backends the CLI starts on the developer's machine. The backend derives admin keys from an instance secret the CLI passes at startup. Before 1.41.0 the CLI used one constant for every local deployment, and that constant is in the published npm package.

The constant lives in `npm-packages/convex/src/cli/lib/localDeployment/utils.ts`, at lines 99 to 104, next to an unused random generator:

```javascript
export function generateInstanceSecret(): string {
  return crypto.randomBytes(32).toString("hex");
}

export const LOCAL_BACKEND_INSTANCE_SECRET =
  "4361726e697461732c206c69746572616c6c79206d65616e696e6720226c6974";
```

The CLI passed that constant whenever the saved configuration had no secret of its own, and `deploymentCreate.ts` saved the same constant when it created a local deployment. The fallback is in `npm-packages/convex/src/cli/lib/localDeployment/run.ts` at line 427:

```php
const instanceSecret = config.instanceSecret ?? LOCAL_BACKEND_INSTANCE_SECRET;

const { cleanupHandle } = await runLocalBackend(ctx, {
  binaryPath,
  ports: config.ports,
  deploymentKind,
  deploymentName: args.deploymentName,
  instanceSecret,
  isLatestVersion: true,
});
```

The local backend accepts cross-origin requests from any website, because browsers talk to it directly. In `crates/local_backend/src/router.rs`, the CORS layer at lines 593 to 607 mirrors the request origin and the requested headers:

```rust
pub fn cors() -> CorsLayer {
    CorsLayer::new()
        .allow_headers(AllowHeaders::mirror_request())
        .allow_credentials(true)
        .allow_methods(vec![
            Method::GET,
            Method::POST,
            Method::OPTIONS,
            Method::PATCH,
            Method::DELETE,
            Method::PUT,
        ])
        .allow_origin(AllowOrigin::mirror_request())
        .max_age(Duration::from_secs(86400))
}
```

`AllowOrigin::mirror_request()` returns the request's `Origin` header, so a page on any site can send an authenticated request to `http://127.0.0.1:3210` and read the response. The backend also returns its deployment name to an unauthenticated `GET /instance_name` request. A page therefore has the two inputs it needs: the deployment name from the backend, and the instance secret from the public package source.

## How is it exploited?

The attack runs from a page in the developer's browser to code execution on the developer's machine, in six steps.

1.  A developer starts a local deployment with a CLI older than 1.41.0. The backend listens on `127.0.0.1:3210` and uses the hardcoded secret.
2.  The developer visits a page the attacker controls while the deployment runs.
3.  The page requests `http://127.0.0.1:3210/instance_name`. The backend returns the deployment name, and the permissive CORS layer lets the page read it.
4.  The attacker creates an admin key from the deployment name and the public secret. The advisory uses the local backend binary's `keygen admin-key` subcommand, and any recent backend binary can run it:

`sh convex-local-backend keygen admin-key --instance-name <deployment name> --instance-secret <LOCAL_BACKEND_INSTANCE_SECRET>`

1.  The page sends the admin key to `http://127.0.0.1:3210/api/check_admin_key`. The backend accepts it. This is the proof of concept the advisory publishes, with the placeholder matched to the step numbers in this post:

\`\`\`html

\`\`\`

1.  With the admin key, the page pushes a function to the deployment, including a Node.js action. It then runs that action. Node.js actions of a local deployment run on the developer's machine as the user who started the CLI.

The advisory's proof of concept stops after the backend accepts the key. It does not include the push and run step, which the advisory describes as the impact.

## How does the attack flow?

A malicious page reads an unauthenticated deployment name and turns a public secret into an admin key, which lets it run code on the developer's machine.

flowchart LR A\["Attacker page in the developer's browser"\] --> B\["fetch 127.0.0.1:3210/instance_name"\] B --> C\["Deployment name, no authentication"\] C --> D\["Admin key from the public secret"\] D --> E\["/api/check_admin_key accepts the key"\] E --> F\["Push a Node.js action"\] F --> G\["Code runs as the developer"\]

## What can an attacker do?

An attacker who reaches a legacy local deployment can run a Node.js action on the developer's computer with the developer's user permissions. The action can act as that user on the machine.

The local deployment must be running, it must have been started by a CLI older than 1.41.0, and the developer must visit the attacker's page while it runs. The attacker must target the backend port, 3210 by default. The advisory describes the impact as remote code execution on the developer's machine. It does not demonstrate data theft or a specific post-exploitation action.

## Why does the fix work?

The fix replaces the shared constant with a random secret for each local deployment, and it regenerates credentials for an existing deployment that still uses the legacy value. Without the constant, a web page can no longer compute an admin key.

The fix commit is `58a14389d5752cc9c3303f6fe71a1d942453c821`. It removes the unused random generator from `utils.ts` and adds `secrets.ts`, which generates a random secret and asks the backend binary for the matching admin key:

```javascript
-export function generateInstanceSecret(): string {
-  return crypto.randomBytes(32).toString("hex");
-}
-
 export const LOCAL_BACKEND_INSTANCE_SECRET =
   "4361726e697461732c206c69746572616c6c79206d65616e696e6720226c6974";
```

The constant stays in the source as the legacy value. The fix stops using it for new deployments and regenerates a deployment that still carries it.

```javascript
const instanceSecret = generateInstanceSecret();

await promisify(execFile)(latestBinaryPath, [
  "keygen",
  "admin-key",
  "--instance-name",
  deploymentName,
  "--instance-secret",
  instanceSecret,
]);
```

`upgrade.ts` decides whether a deployment needs new credentials. When the saved secret is the legacy constant, the CLI generates a new secret and admin key before it starts the backend:

```
const { adminKey, instanceSecret } =
  args.existingCredentials === null ||
  args.existingCredentials.instanceSecret ===
    LEGACY_LOCAL_BACKEND_INSTANCE_SECRET
    ? await generateLocalDevSecretsWithLatestBinary(ctx, {
        deploymentName: args.deploymentName,
      })
    : args.existingCredentials;
```

The fix takes effect only after the CLI runs the upgrade path. New deployments get a random secret from `deploymentCreate.ts`. An existing deployment keeps the legacy secret until `npx convex dev` starts it and `upgrade.ts` replaces it. That is why the advisory tells users to run `npx convex dev` and why commands such as `npx convex env` or `npx convex run` do not fix an affected project.

## How do I check if I was compromised?

The advisory publishes no indicators of compromise. Its proof of concept stops after `check_admin_key` returns success, so a successful check alone does not show what was pushed to the deployment.

Open the local deployment's dashboard, which [Convex documents](https://docs.convex.dev/cli/local-deployments) as available for local deployments, and review the functions and scheduled jobs for anything you did not deploy. Compare them with the project's `convex/` directory. If you find an unexpected function or action, keep the deployment's data and logs before you rotate the secret, then follow "How do I fix it?" to replace the credentials.

A deployment that was exposed may leave no trace of the key check itself. The absence of unexpected functions is not proof that no page reached the backend, because the attacker could have stopped after validating the key.

## Timeline

-   2024-08-28: `convex` 1.15.0 is published, the first release in the advisory's affected range.
-   2026-06-09: `convex` 1.41.0 and commit `58a14389` are published. New local deployments get a random secret, and `npx convex dev` regenerates the credentials of an existing deployment that uses the legacy secret.
-   2026-12-14: GitHub publishes advisory GHSA-x7w9-v9f4-288p with a proof of concept at 16:17 UTC.

![The fix shipped 188 days before the advisory and 650 days after the first affected release](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0f387b5f09135e50.svg "Figure 1: From the first affected release to the fix and the public advisory. The fix shipped 650 days after 1.15.0 and 188 days before the advisory. Source: npm registry and GHSA-x7w9-v9f4-288p, checked December 15, 2026.")

Figure 1: From the first affected release to the fix and the public advisory. The fix shipped 650 days after 1.15.0 and 188 days before the advisory. Source: npm registry and GHSA-x7w9-v9f4-288p, checked December 15, 2026.

## FAQ

**Is there a CVE?** No. GitHub published GHSA-x7w9-v9f4-288p, and neither the advisory nor the GitHub record names a CVE ID as of 2026-12-15. The record is therefore not in CISA KEV, which lists CVE identifiers only.

**Does this affect Convex cloud or self-hosted deployments?** No. The advisory limits the flaw to local deployments the CLI runs on the developer's machine. Cloud and self-hosted deployments are not affected by this flaw, and anonymous deployments have used a random secret since `convex@1.22.0`.

**I upgraded the package. Is my running deployment fixed?** No. Upgrading installs the fixed CLI, but the saved deployment keeps its old secret until `npx convex dev` runs and replaces it. Other commands that start the deployment keep the old secret too.

**Was the flaw exploited in the wild?** Convex says it is not aware of any exploitation. The advisory was published on 2026-12-14, and no CVE, KEV entry or report of abuse exists as of 2026-12-15.

**How long was the secret public?** The constant is in the published npm package. The advisory lists 1.15.0 through 1.40.x as affected; 1.15.0 shipped on 2024-08-28 and the fixed 1.41.0 on 2026-06-09.

**What happens if I only use cloud deployments?** Nothing for this flaw. The hardcoded secret was used only for local deployments, so a cloud deployment does not expose the cross-origin admin path this advisory describes.

## References

-   GitHub advisory GHSA-x7w9-v9f4-288p, "Convex CLI hardcoded local deployment secret enables code execution via malicious websites" (checked December 15, 2026). https://github.com/advisories/GHSA-x7w9-v9f4-288p
-   Convex fix commit `58a14389d5752cc9c3303f6fe71a1d942453c821`, "cli: Generate local dev admin keys from the CLI" (checked December 15, 2026). https://github.com/convex/convex-backend/commit/58a14389d5752cc9c3303f6fe71a1d942453c821
-   Vulnerable source at `be1b92660f78cf0d139e59d3a9b19ec21f29d80e`: `utils.ts` (checked December 15, 2026). https://github.com/convex/convex-backend/blob/be1b92660f78cf0d139e59d3a9b19ec21f29d80e/npm-packages/convex/src/cli/lib/localDeployment/utils.ts
-   Vulnerable source at `be1b92660f78cf0d139e59d3a9b19ec21f29d80e`: `run.ts` (checked December 15, 2026). https://github.com/convex/convex-backend/blob/be1b92660f78cf0d139e59d3a9b19ec21f29d80e/npm-packages/convex/src/cli/lib/localDeployment/run.ts
-   Vulnerable source at `be1b92660f78cf0d139e59d3a9b19ec21f29d80e`: `router.rs` (checked December 15, 2026). https://github.com/convex/convex-backend/blob/be1b92660f78cf0d139e59d3a9b19ec21f29d80e/crates/local_backend/src/router.rs
-   Convex documentation, "Local deployments" (checked December 15, 2026). https://docs.convex.dev/cli/local-deployments
-   npm registry, `convex` package versions and publication dates (checked December 15, 2026). https://www.npmjs.com/package/convex?activeTab=versions
-   npm downloads API, `convex` weekly downloads for 2026-12-07 to 2026-12-13 (checked December 15, 2026). https://api.npmjs.org/downloads/point/last-week/convex
-   Convex backend repository, 12,855 stars and 876 forks (checked December 15, 2026). https://github.com/convex/convex-backend
-   CISA Known Exploited Vulnerabilities catalog, version 2026.12.11 (checked December 15, 2026). https://www.cisa.gov/known-exploited-vulnerabilities-catalog
