---
title: LiteLLM Proxy Key Theft and Admin Takeover (GHSA-6g5v-v6mm-qqfv)
source: https://blog.ostorlab.co/litellm-proxy-key-theft-ghsa-6g5v-v6mm-qqfv.html
source_host: blog.ostorlab.co
clip_date: 2026-12-20T06:07:50+08:00
trace_id: 7fe70b84-6b34-40b9-9c4f-14cbe2c67b4c
content_hash: 6956da9ec1a8fd5a7de1a612bee59bf518f984b537d1ad727032fe3fe6fcd7e2
status: synced
tags:
  - 漏洞分析
  - AI应用
series: null
feed_source: Ostorlab·漏洞研究
ai_summary: LiteLLM 五个代理漏洞（最高 CVSS 9.9）允许任何合法虚拟 key 诱导代理把提供商 API key 发往攻击者地址并读取主密钥，还可链式提权至 proxy_admin 并在容器内执行命令，需升级到 1.108.33 / 1.112.9 / 1.113.7 / 1.114.1。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43b75244-d011-8138-bb79-ed9744dd73f2
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> LiteLLM 五个代理漏洞（最高 CVSS 9.9）允许任何合法虚拟 key 诱导代理把提供商 API key 发往攻击者地址并读取主密钥，还可链式提权至 proxy_admin 并在容器内执行命令，需升级到 1.108.33 / 1.112.9 / 1.113.7 / 1.114.1。
> 
> - **影响范围：** 受影响版本为低于 1.108.33、1.109.0–1.112.8、1.113.0–1.113.6、1.114.0；1.114.0 本身在受影响区间内，必须再升到 1.114.1。若在已修复版本上把 `general_settings.parse_request_body_like_route` 设为 `false`，漏洞会复现。
> - **根本原因：** 认证层用 Starlette 解析 `Content-Type`，比较时区分大小写；而 `is_form_content_type()` 会先转小写；于是 `Application/X-WWW-Form-Urlencoded; charset=UTF-8` 这类大小写混合且带参数的头部被认证读成空表单，路由处理层却把同一请求体当 JSON 读取，`api_base` 等字段绕过了 key 权限校验。
> - **提权链：** 消费日志把请求字段写入列时不做类型校验（类型混淆），构造的数据可篡改数据库查询、创建 proxy_admin 用户并签发 key；随后创建 custom_code guardrail 逃逸沙箱，以代理进程身份执行命令。触发需配置数据库且保留默认的 spend/error 日志。
> - **修复要点：** 1.114.1 新增 `_is_unparsed_form_label()`，将 Starlette 无法解析的表单媒体类型按二进制体处理，使认证与路由解析一致；`_matches_scalar_type()` 在写库前校验列类型；MCP OAuth 发现端点会拒绝私有、回环与元数据地址且不跟随重定向。
> - **临时缓解与排查：** 无法升级时在反向代理拒绝非小写 Content-Type、设 `disable_spend_logs`/`disable_error_logs: true`、禁用 custom_code guardrail、显式钉住 OAuth MCP 端点（各有代价：拒绝合法大小写混合客户端、丢失日志、需手工维护）。检查 `LiteLLM_UserTable` 的 proxy_admin、`LiteLLM_VerificationToken` 新 key 与 `LiteLLM_SpendLogs` 异常行；若日志见有效 key 发来非小写表单请求，应轮换主密钥及容器内全部提供商密钥。截至 2026-12-18 无 CVE 编号、无公开 PoC 或在野利用报告。

[Deep Dive](https://blog.ostorlab.co/category/deep-dive.html)

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/519a096d6556abc5.png)

## TL;DR

-   LiteLLM published five proxy advisories on 2026-12-18. A caller with any valid virtual key can make the proxy send a provider request to an attacker-controlled address with the provider API key, and can read the proxy's environment, including the master key.
-   The batch also chains any valid key to proxy_admin and command execution in the proxy container, plus an unauthenticated route to that chain. The Critical scores are 9.9 and 9.8.
-   Affected releases are earlier than 1.108.33, 1.109.0 to 1.112.8, 1.113.0 to 1.113.6 and 1.114.0. The fixed releases are 1.108.33, 1.112.9, 1.113.7 and 1.114.1.
-   Upgrade to the fix for your branch. If you cannot, reject non-lowercase Content-Type at the reverse proxy, disable spend and error logs, avoid custom_code guardrails, and pin MCP OAuth endpoints.
-   Not in CISA KEV as of 2026-12-18: no CVE identifier exists for the five advisories, and no public proof of concept or exploitation is reported.

## Am I affected?

You are exposed if an attacker can reach the LiteLLM proxy API with any valid virtual key, or, on older releases, with no key at all for the unauthenticated route.

All of these conditions must hold for the credential-exposure flaw:

-   The LiteLLM proxy is reachable by the attacker.
-   The attacker holds any valid virtual key, including one limited to a single model or a small budget.
-   The proxy runs a release in one of the affected ranges, or runs a fixed release with `general_settings.parse_request_body_like_route` set to `false`. That setting restores the old parsing and reintroduces the issue.

The escalation chain adds two conditions: the proxy has a database configured, and spend or error logging is left at the default. Without `litellm_settings.max_budget`, the spend-forgery issue writes wrong spend records; a proxy-wide budget is what turns the forged spend into a denial of service. The MCP issue needs an OAuth MCP server registered with discovery and run or compromised by the attacker.

| Branch | Affected versions | Fixed version |
| --- | --- | --- |
| 1.108.x LTS | Earlier than 1.108.33 | 1.108.33 |
| 1.109.x to 1.112.x | 1.109.0 to 1.112.8 | 1.112.9 |
| 1.113.x | 1.113.0 to 1.113.6 | 1.113.7 |
| 1.114.x | 1.114.0 | 1.114.1 |

The unauthenticated route was closed earlier, in 1.108.21 and 1.111.1, and those releases fix only that route. A proxy on 1.108.21 or 1.111.1 is still affected by the other four advisories. A proxy already on 1.114.0 still needs 1.114.1, because 1.114.0 is inside the new affected range.

Check what is installed:

```bash
# Python installs and virtual environments
pip show litellm | grep -E '^Version'

# Docker deployments, inside the running container
docker exec <container> pip show litellm | grep -E '^Version'

# The image tag, to see which release it was built from
docker inspect --format '{{.Config.Image}}' <container>
```

## How do I fix it?

Upgrade to the fixed release for your branch, recreate the container, and confirm the version inside the running process.

```bash
# 1.114.x branch: use the fixed version from the table for other branches
# Python
pip install --upgrade 'litellm>=1.114.1'

# Docker: pull the fixed release, then recreate the container
docker pull ghcr.io/berriai/litellm:v1.114.1
docker stop <container>
docker rm <container>
docker run --name <container> ... ghcr.io/berriai/litellm:v1.114.1
```

1.  Pick the fixed release for your branch from the table in "Am I affected?".
2.  Upgrade every proxy replica, including staging and disaster-recovery deployments.
3.  Recreate each container rather than only pulling the image, so the running process uses the new package.
4.  Confirm `pip show litellm` inside the container reports the fixed version.
5.  Review proxy_admin users, virtual keys, custom_code guardrails and MCP servers for changes you did not make.

The workarounds come from the five advisories and each has a cost:

-   For the credential exposure, reject requests that carry a Content-Type header whose media type is not written in lowercase, at a reverse proxy or load balancer in front of LiteLLM. The rule also rejects valid clients that send a mixed-case media type, since RFC 7231 treats media types as case-insensitive.
-   For the escalation chain, set `disable_spend_logs: true` and `disable_error_logs: true` under `general_settings`, and do not enable the custom_code guardrail. The proxy then stops recording failed requests, and `disable_spend_logs` drops successful per-request spend logs as well. This workaround does not remove a proxy_admin account an attacker already created.
-   For the MCP issue, set each OAuth MCP server's endpoints explicitly instead of relying on discovery, and remove servers you do not run or trust. Pinned endpoints have to be updated by hand whenever the provider moves them.
-   For the spend forgery, disabling error logs closes the path. Without `litellm_settings.max_budget`, the harm is wrong spend records rather than a proxy-wide denial of service.

The reverse-proxy header rule and the logging settings do not fix the code. They reduce reach or remove the first step, and an attacker who already holds a proxy_admin key does not need either flaw.

## What is the root cause?

The root cause is a disagreement between two body parsers inside the proxy: authentication reads a mixed-case form Content-Type with a parameter as an empty form, while the route handler reads the same bytes as JSON, so the fields the key is not allowed to set are never checked.

The five advisories carry CVSS v3.1 scores from 7.5 to 9.9. Two are Critical: the credential exposure at 9.9 (CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:H) and the unauthenticated route at 9.8.

![The five LiteLLM advisories score from 7.5 to 9.9, with two Critical](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/648e978b7f81e63b.svg "Figure 1: CVSS v3.1 base score for the five LiteLLM proxy advisories published on December 18, 2026. Source: LiteLLM GitHub security advisories, checked December 18, 2026")

Figure 1: CVSS v3.1 base score for the five LiteLLM proxy advisories published on December 18, 2026. Source: LiteLLM GitHub security advisories, checked December 18, 2026

LiteLLM 1.114.0 normalizes the Content-Type header in `is_form_content_type()`:

```python
def _normalize_media_type(content_type: str) -> str:
    """Return the bare media type per RFC 7231: strip params, trim, lowercase."""
    if not content_type:
        return ""
    return content_type.split(";", 1)[0].strip().lower()

def is_form_content_type(content_type: str) -> bool:
    return _normalize_media_type(content_type) in _FORM_CONTENT_TYPES
```

For `Content-Type: Application/X-WWW-Form-Urlencoded; charset=UTF-8`, `_normalize_media_type()` returns the lowercase form type, so `is_form_content_type()` returns `True` and the proxy treats the body as a form. The authentication step then calls Starlette's `request.form()`. Starlette 1.0.1's `_get_form()` compares the parsed media type to the exact lowercase form type:

```python
content_type_header = self.headers.get("Content-Type")
content_type, _ = parse_options_header(content_type_header)
if content_type == b"multipart/form-data":
    ...
elif content_type == b"application/x-www-form-urlencoded":
    ...
else:
    self._form = FormData()
```

When the header carries a parameter and the parser keeps the mixed case, that comparison fails. Starlette returns an empty `FormData` without consuming the body. The route handler then reads the same body as JSON and uses its fields. The checks that reject fields such as a caller-chosen `api_base` ran against an empty body. The advisory also lists reading the proxy's environment variables, including the master key, the database URL and cloud credentials, as an impact of the same bypass, but it does not name the request field that leads there.

The second flaw is a type-confusion path in the spend logs. LiteLLM wrote request fields into spend-log columns without checking that a value matched the column's declared type. A JSON object or array could reach a column typed as a string or number, and LiteLLM says a crafted value could change the database query, create a proxy_admin user and issue a key for it.

A proxy_admin could then create a custom_code guardrail, and the advisory says that code escaped its sandbox and ran as the proxy process. The project does not publish the exact query that consumed the value.

The other three advisories cover the unauthenticated route to the same spend-log step (closed in 1.108.21 and 1.111.1), forged guardrail spend on a failed request, and MCP OAuth discovery endpoints taken from the server's own document without checking where they point.

## How is it exploited?

An attacker with any virtual key sends one request with a mixed-case form Content-Type that carries a parameter, which authentication reads as an empty form and the route reads as JSON, then uses the fields authentication never checked.

1.  The attacker obtains or creates a virtual key. LiteLLM issues virtual keys for callers, and a key limited to one model is enough.
2.  The attacker sends a request with a mixed-case form Content-Type that carries a parameter, for example `Application/X-WWW-Form-Urlencoded; charset=UTF-8`, and a JSON body. Authentication parses an empty form, so the request-body checks reject nothing.
3.  The route handler parses the same body as JSON and accepts fields the key should not control, including the provider request address.
4.  The proxy sends the provider request to the attacker's address with the provider API key configured for that model. The attacker receives the key.
5.  The attacker points the same request at internal hosts the proxy can reach, or reads the proxy's environment variables, including the master key, the database URL and cloud credentials.
6.  Separately, the attacker uses the spend-log type confusion to create a proxy_admin user, then a custom_code guardrail, and runs commands as the proxy process.

No public proof of concept or exploitation report exists for these advisories as of 2026-12-18. The steps describe the paths in the project's advisories, not a working exploit.

## How does the attack flow?

The chain turns a body-parsing disagreement into key theft: a caller sends a body with a mixed-case form Content-Type that carries a parameter, which authentication sees as an empty form and the route sees as JSON, sets a field the key should not control, and the proxy sends its own provider credential to the caller's address.

flowchart LR A\["Any virtual key"\] --> B\["Mixed-case form Content-Type with a parameter"\] B --> C\["Auth reads an empty form"\] C --> D\["Route reads the JSON body"\] D --> E\["Unchecked api_base or environment field"\] E --> F\["Provider key, master key and environment exposed"\] A --> H\["Spend-log type confusion"\] U\["No key, releases before 1.108.21 and 1.111.1"\] --> H H --> I\["proxy_admin user created"\] I --> J\["custom_code guardrail"\] J --> K\["Command execution in proxy container"\]

## What can an attacker do?

An attacker with any virtual key can read the provider API key for a model, the proxy's master key, its database URL and its cloud credentials, and can use the master key for full administrative access. Through the spend-log chain, the attacker can also create a proxy_admin user and run commands inside the LiteLLM container. Through the MCP flaw, an attacker who runs or controls a discovery-based OAuth MCP server can make the proxy send requests to internal or cloud metadata addresses and return the responses, through OAuth routes that need no LiteLLM key.

The conditions are listed in full here. The attacker must reach the proxy and hold a valid virtual key for the credential exposure and the escalation. The unauthenticated route existed only on releases before 1.108.21 and 1.111.1.

The escalation needs a database and default spend or error logging. The spend forgery causes a denial of service only when a proxy-wide `max_budget` is set; without it, the harm is wrong spend records. The MCP issue needs an OAuth MCP server that uses discovery and that the attacker runs or has compromised.

The project says the code execution stays within the LiteLLM container. That limits the blast radius to the container, not to the credentials the container holds. The master key, provider keys and cloud credentials are the impact.

## Why does the fix work?

The fix makes authentication read the body the same way the route handler does, forces spend-log values to the types their columns declare, and checks the MCP OAuth endpoints taken from a server's discovery document.

The body-parsing fix adds an exact-label check in 1.114.1:

```
def _is_unparsed_form_label(content_type: str) -> bool:
    return (
        is_form_content_type(content_type)
        and parse_options_header(content_type)[0] not in _STARLETTE_FORM_MEDIA_TYPES
        and parses_request_body_like_route()
    )
```

A form media type that Starlette will not parse, because its case does not match the canonical lowercase bytes, is now treated as a binary body. The binary reader still parses JSON, so authentication and the route handler see the same fields for the mixed-case body. The setting `general_settings.parse_request_body_like_route` can restore the old behavior, and the advisory says that setting reintroduces the issue.

The spend-log fix checks every value against its column's declared type before writing, in `_matches_scalar_type()`:

```python
def _matches_scalar_type(value: object, column_type: str, optional: bool, containers_only: bool) -> bool:
    if containers_only:
        return not _is_container(value)
    if value is None:
        return optional
    if isinstance(value, bool):
        return column_type == "Boolean"
    if column_type == "Int":
        return isinstance(value, (int, float)) and -(1 << 31) <= value < (1 << 31)
    if column_type == "Float":
        return isfinite(value) if isinstance(value, float) else isinstance(value, int) and -(2**63) <= value < 2**63
    if column_type != "DateTime":
        return column_type == "String" and isinstance(value, str)
    ...
```

The proxy also marks guardrail entries it builds itself, so request JSON cannot construct one, and it passes only plain values to custom_code guardrail code. For OAuth MCP servers that rely on discovery, the proxy now checks the token and registration endpoints when discovery returns them and again before each OAuth request, refuses private, loopback and metadata addresses, and no longer follows redirects on these requests. Endpoints that an administrator sets explicitly are used as written, so pinning them is a workaround for releases without the fix, not a step the upgrade still needs. The advisories do not say whether the fixes remove an administrator account or a key that an attacker already created, so a post-upgrade review matters.

## How do I check if I was compromised?

The advisories publish no indicators of compromise. The requests look like normal proxy traffic, and an attacker who used a valid virtual key left an authenticated request in the logs.

Check the proxy database for accounts, keys and spend rows you did not create:

```sql
-- Proxy administrators
SELECT user_id, user_email, user_role FROM "LiteLLM_UserTable" WHERE user_role = 'proxy_admin';

-- Keys created recently
SELECT token, key_name, user_id, created_at FROM "LiteLLM_VerificationToken" ORDER BY created_at DESC LIMIT 50;

-- Recent spend rows, to check for unexpected values
SELECT request_id, model, spend, "startTime" FROM "LiteLLM_SpendLogs" ORDER BY "startTime" DESC LIMIT 100;
```

Review the custom_code guardrail entries in the proxy configuration for entries you did not add, then review the proxy and reverse-proxy logs for requests with a Content-Type whose media type is not lowercase, for outbound requests to unknown hosts, and for calls to the custom_code guardrail endpoints. If the proxy or reverse-proxy logs show a request with a non-lowercase form Content-Type from a valid key, treat the master key and every provider key held in the container's environment as exposed and rotate them. A single unusual row is a lead to investigate, not proof of compromise, and a failed attempt may leave no trace.

## Timeline

-   2026-12-04 to 2026-12-18: four advisories are under a two-week embargo, with fixes available only in LiteLLM's private registry images.
-   2026-12-18: LiteLLM publishes the five advisories and the public fixed releases 1.108.33, 1.112.9, 1.113.7 and 1.114.1.
-   2026-12-18: no CVE identifier is assigned, and no exploitation or public proof of concept is reported.

## FAQ

### Is there a CVE for these flaws?

No, none of the five advisories carries a CVE identifier as of 2026-12-18. Use the GHSA IDs, led by GHSA-6g5v-v6mm-qqfv for the 9.9 credential exposure.

### Does any valid key really reach the provider key?

Yes, the 9.9 advisory says a caller with any valid virtual key, including a key limited to one model, can point a provider request at an address of their choosing and receive the provider API key configured for that model. The key does not need admin rights.

### Is 1.114.0 fixed?

No, 1.114.0 is inside the new affected range. A proxy already on 1.114.0 still needs 1.114.1.

### Does the unauthenticated route affect every release?

No, the unauthenticated route was closed in 1.108.21 and 1.111.1. Those releases fix only that route, and the other four advisories still apply to them.

### Is it exploited in the wild?

No exploitation is reported as of 2026-12-18. No CVE identifier exists for these advisories, so none can appear in CISA KEV. LiteLLM flaws have been exploited quickly before, so treat the absence of a report as a snapshot, not a guarantee.

### What if I cannot upgrade today?

Reject requests that carry a Content-Type header whose media type is not lowercase at the reverse proxy, disable spend and error logs, avoid custom_code guardrails, and pin every OAuth MCP server's endpoints. Each measure has a cost, and none removes an account an attacker already created.

## Find exposed LiteLLM proxies with Ostorlab

[Ostorlab's attack surface discovery](https://ostorlab.co/product/attacksurface_discovery) inventories the internet-facing services you run, so you can find the LiteLLM proxies that answer from untrusted networks and patch them first. It does not confirm exploitation of these advisories.

## References

-   GHSA-6g5v-v6mm-qqfv, credential exposure: https://github.com/BerriAI/litellm/security/advisories/GHSA-6g5v-v6mm-qqfv (checked December 18, 2026)
-   GHSA-w3rf-r5cc-8jcg, escalation to proxy_admin: https://github.com/BerriAI/litellm/security/advisories/GHSA-w3rf-r5cc-8jcg (checked December 18, 2026)
-   GHSA-pr9m-xfj5-j534, unauthenticated route: https://github.com/BerriAI/litellm/security/advisories/GHSA-pr9m-xfj5-j534 (checked December 18, 2026)
-   GHSA-9wxp-g93x-vmcv, spend forgery: https://github.com/BerriAI/litellm/security/advisories/GHSA-9wxp-g93x-vmcv (checked December 18, 2026)
-   GHSA-p8hg-wgxh-3m7x, MCP OAuth discovery: https://github.com/BerriAI/litellm/security/advisories/GHSA-p8hg-wgxh-3m7x (checked December 18, 2026)
-   LiteLLM 1.114.1 source, `http_parsing_utils.py`: https://github.com/BerriAI/litellm/blob/v1.114.1/litellm/proxy/common_utils/http_parsing_utils.py (checked December 18, 2026)
-   LiteLLM 1.114.1 source, `column_types.py`: https://github.com/BerriAI/litellm/blob/v1.114.1/litellm/proxy/db/column_types.py (checked December 18, 2026)
-   Starlette 1.0.1 source, `requests.py`: https://github.com/encode/starlette/blob/1.0.1/starlette/requests.py (checked December 18, 2026)
-   LiteLLM repository: https://github.com/BerriAI/litellm (checked December 18, 2026)
