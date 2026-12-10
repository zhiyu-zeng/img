---
title: The Certificate that Brought its own Trust to AD FS
source: https://labs.eye.security/the-certificate-that-brought-its-own-trust-to-ad-fs/
source_host: labs.eye.security
clip_date: 2026-12-10T18:36:16+08:00
trace_id: 6893a220-059a-4037-aba5-86b8aa0c488c
content_hash: 78b40297366e98fe07d698d3da3eb4885742090379f29d25f36fdadf82b193e3
status: synced
tags:
  - 漏洞分析
  - 协议分析
series: null
feed_source: Eye Research·漏洞研究/IR
ai_summary: 攻击者把自签名证书连同伪造的证书链缓存属性（property 119）一起提交给 AD FS，AD FS 直接采信了这个缓存结果并签发合法令牌，从而可以免密码、绕过多因素认证（MFA），冒充任意域用户登录 Microsoft 365 或 OWA（CVE-2026-96222，CVSS 7.4，2026-10-13 修复公告）。
ai_summary_style: key-points
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43275244-d011-813b-80f1-c53d7fab8a3a
ioc:
  cves:
    - CVE-2026-96222
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 攻击者把自签名证书连同伪造的证书链缓存属性（property 119）一起提交给 AD FS，AD FS 直接采信了这个缓存结果并签发合法令牌，从而可以免密码、绕过多因素认证（MFA），冒充任意域用户登录 Microsoft 365 或 OWA（CVE-2026-96222，CVSS 7.4，2026-10-13 修复公告）。
> 
> - **入口：** `/adfs/services/trust/13/certificatemixed` 的 WS-Trust 端点只校验 `BinarySecurityToken` 的 `ValueType` 是否标为 X.509v3，随后调用 `new X509Certificate2(rawData)`。
> - **核心缺陷：** 该构造函数除 DER 外还接受 Windows 序列化证书格式（`CertSerializeCertificateStoreElement`），会连同原生证书上下文属性一起还原；这些属性不在签发者签名覆盖范围内。
> - **利用链：** 在 `CERT_SERIAL_CHAIN_PROP_ID`（属性 119）中伪造链缓存，仅要求叶子证书指纹匹配；用攻击者自签叶子证书加上同一个企业根证书两次、全部标记 `CERT_TRUST_IS_PEER_TRUSTED` 即可通过 `CertGetCertificateChain` 与 NTAuth 校验，完全不需要真正的签名。
> - **影响范围：** 映射只需目标用户的 UPN 与 SID；拿到 SAML 断言，或经 `/adfs/ls/` 转 OAuth 换取访问令牌、ID 令牌和刷新令牌，令牌签名均为合法 RS256。证书认证默认开启，并会跳过交互式多因素认证（MFA）流程，且不自动写入 MFA 声明。
> - **修复：** 相关函数禁止携带任何附加证书属性；.NET 侧 `System.Security.Cryptography.Xml` 8.0.5、运行时 8.0.32、SDK 8.0.426。教训是审查反序列化时要问对象能把哪些“调用方可控状态”带进校验逻辑。

We created a self-signed certificate, attached a user identifier to it, and asked Active Directory Federation Services (AD FS) to authenticate it.

Surely, that will not work, right?

But AD FS returned a token, signed with its own legitimate token-signing key. There was no need to forge a signature. We just carefully crafted the packaging. And suddenly we could log in as any domain user to any application that relied on AD FS for authentication.

In other words, if an organization uses AD FS to authenticate users to Microsoft 365 or Outlook Web Access, an attacker was able to sign in as any domain user without using their password and without triggering MFA.

The trick? Alongside the self-signed certificate, we attached a Windows property containing a fabricated certificate-chain validation result. AD FS accepted that result. In other words, the certificate arrived with its own completed background check in hand.

![Smiling purple mascot wearing an X.509 shirt and holding a trusted certificate with a checkmark emblem](https://labs.eye.security/wp-content/uploads/trusted-certificate-comic-01-1024x683.png)

Smiling purple mascot wearing an X.509 shirt and holding a trusted certificate with a checkmark emblem

This became **CVE-2026-96222**. Microsoft published its [advisory](https://github.com/dotnet/runtime/security/advisories/GHSA-vrv5-2jg9-4mmr) on **13 October 2026** and rated the issue High with a CVSS score of 7.4.

## Active Directory (F)FS?!

AD FS is an identity provider. It authenticates users and machines, applies policy, and issues signed tokens that other applications rely on for authenticating users.

For certificate authentication, two checks are performed:

1.  **Does the requester control the private key?**
2.  **Does that key belong to the claimed identity?**

The certificate presented by the client is called the *leaf*. Normally, an issuing CA signs that leaf, and the validator follows issuer signatures up to a root CA that the server trusts. The signatures bind the identity to the public key.

An attacker can satisfy the first check for a key they generated. They should not be able to satisfy the second merely by putting a known username into a self-signed certificate.

AD FS also has another job: mapping the validated certificate to an Active Directory account. Windows supplies that account’s identity and group memberships, and AD FS turns the permitted information into claims that are added to the signed token.

The intended sequence is straightforward:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/774dcd29b181c818.svg)

Our attack replaced the second step in a way we would never have thought possible.

## A certificate with emotional baggage

On an unusually hot late August afternoon we had some AI tokens to burn and tasked some agents with reverse engineering AD FS assemblies and their certificate-handling paths with the goal of finding interesting code paths and potential vulnerabilities. They quickly became bored and moved into native Windows cryptography implementations.

One entry point into AD FS caught our attention. The certificate-based WS-Trust endpoint:

```
/adfs/services/trust/13/certificatemixed
```

WS-Trust lets a client request a security token using a client certificate. The client supplies its certificate inside a SOAP message, in a WS-Security `BinarySecurityToken`. The token’s `ValueType` identifies it as an X.509 v3 certificate.

The relevant `X509SecurityTokenHandler` checks that label and decodes the token. In the decompiled handler, the consequential import is:

```
return new X509SecurityToken(new X509Certificate2(rawData));
```

That looked straightforward until we discovered what `rawData` was allowed to contain.

This constructor was not restricted to DER, the usual binary encoding of an X.509 certificate. It also accepted a **serialized certificate**: an encoded certificate together with native certificate-context properties. Microsoft documents that distinction in the Windows certificate serialization API: [CertSerializeCertificateStoreElement](https://learn.microsoft.com/en-us/windows/win32/api/wincrypt/nf-wincrypt-certserializecertificatestoreelement).

These properties are not X.509 extensions signed by the certificate’s issuer. An extension, such as the list of DNS names a certificate represents for example, is part of the certificate and is covered by its issuer’s signature. A Windows certificate property is extra information kept **alongside** the certificate. It can hold a friendly display name or a previously calculated validation result.

Windows calls the loaded certificate object, together with its associated information, a **certificate context**. The serialized-certificate format saves the certificate and its properties together, so that Windows can restore both when it loads them again.

Now consider how those bytes reach AD FS. The “X.509 v3” label is the **`ValueType` attribute** on the `BinarySecurityToken` XML element in the client’s request.

```xml
<wsse:BinarySecurityToken    ValueType="...#X509v3"    EncodingType="...#Base64Binary">    CERTIFICATE_BYTES_AS_BASE64</wsse:BinarySecurityToken>
```

`ValueType` tells AD FS what kind of token the client claims to be sending. `EncodingType` tells it how to decode the string between the tags.

AD FS checks that `ValueType` contains the expected X.509 identifier. But after decoding the contents, it does **not** check that the bytes contain only a single DER certificate. Instead, it passes them to `X509Certificate2`, the general-purpose certificate loader shown above. That loader recognises the Windows serialized-certificate format and restores its extra properties as well as the certificate.

![Cute purple character wearing an X.509 shirt and backpack, sitting in a box labeled “X.509 certificate.”](https://labs.eye.security/wp-content/uploads/x509-certificate-comic-variation-3-1024x683.png)

Cute purple character wearing an X.509 shirt and backpack, sitting in a box labeled “X.509 certificate.”

Later, AD FS passes the loaded certificate to code named `X509NTAuthChainTrustValidator`. This asks Windows to build the certificate chain and apply **NTAuth policy**, the trust checks used here to decide whether that chain is acceptable for domain authentication.

This code receives the **same certificate object**, including the properties imported from the request. The attacker’s additional information is therefore still attached when Windows decides whether to trust the certificate. The question was now whether any of that information could influence the decision.

## Meet property 119

Certificate properties cover a variety of purposes, from descriptive metadata to cached state. **Property 119**, `CERT_SERIAL_CHAIN_PROP_ID`, quickly caught our attention. It could carry a serialized certificate-chain context, including certificate references and the results of earlier trust evaluation.

Such a chain cache is an entirely reasonable optimisation. Building a chain can involve certificate stores, issuer retrieval, revocation checks, and policy evaluation. Reusing a result avoids repeating that work.

But it certainly did not seem like a good idea that an unauthenticated requestor should have the option to supply such a cache.

Following the code in `crypt32.dll` we discovered that AD FS uses a Windows function called `CertGetCertificateChain` to obtain a certificate chain. But before building that chain, the function can try to restore a saved result from… **property 119**.

This process checks the description in the properties, and if the records match the certificate it is attached to. It also looks up the referenced issuer and root certificates and recreates the certificate chain result in memory. And then it copied the trust-status fields from the supplied properties into the newly created in-memory chain. These fields contain which certificates were trusted and the results of verifying the signatures.

Not that it bothers to check those results.

Nothing in property 119 proved that Windows, or another trusted source, had produced the saved result. There was no digital signature or secret-key authentication check protecting it. It only checked if the leaf’s fingerprint matched. But we controlled the leaf and could calculate its hash ourselves.

The parser required at least three elements. We settled on using the attacker leaf followed by the **same installed enterprise root certificate twice**. Our leaf was not signed by the enterprise root certificate, but we told the parser it was, and that was enough. Marking every element `CERT_TRUST_IS_PEER_TRUSTED` allowed the construction to pass all subsequent checks. It did not care who actually said it was trusted.

## From certificate to domain admin

Passing the chain validator did not let us put arbitrary claims directly into the output. Windows still had to map the certificate to an actual directory account.

Our first successful construction used identity information from a public domain-controller certificate. We generated a different key and a new self-signed leaf, retaining the relevant public account identifiers. With property 119 attached, AD FS mapped it to the Machine account `DC1$` of the Domain Controller and issued a security token for that account.

Then we asked ourselves: do we need a public certificate belonging to the victim at all?

We did not. A new certificate containing the account’s actual **user principal name**, or UPN, and matching SID was sufficient.

There was one further boundary worth checking. After the AD FS trust validation, `KerberosCertificateLogon` passes only `certificate.RawData` into Windows’ `KERB_CERTIFICATE_S4U_LOGON` mechanism. The native properties do not accompany that call. Nevertheless, the mapping succeeded: this later step did not independently undo the earlier acceptance of the self-signed leaf.

Property 119 had already done its job.

Here is a schematic view of the full BinarySecurityToken.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7d8d30504a67abb2.svg)

## Two ways out: SAML and OAuth

### The standalone trust-bypass proof

The active WS-Trust request carried the serialized certificate and a signature made with the attacker’s key. AD FS returned a signed SAML assertion for its selfscope audience.

This establishes the property-119 flaw: even with proof of private-key possession enforced, the attacker can impersonate an account because the certificate’s trust decision is false.

### The OAuth continuation

But we can also send the same property-bearing certificate through a passive WS-Federation-to-OAuth transition. By submitting the certificate to `/adfs/ls/`, we received an authorization code, and could redeem that code at `/adfs/oauth2/token/` using the built-in Token Broker client.

That produced an access token, an ID token, and a refresh token valid for the impersonated user.

The access and ID tokens had valid RS256 signatures under the farm’s signing key. We could request tokens for any configured relying parties such as Exchange OWA and if authentication would be federated through AD FS, also for Microsoft 365.

**The passive transition involved a separate authentication weakness:** it accepted the certificate without requiring client-side proof of possession of its private key. That issue could also be abused by sending it a suitable genuinely issued public certificate. Property 119 removed the need for a genuine certificate at all by also defeating the preceding trust requirement. The two weaknesses chained nicely here, but they were not the same bug.

For a relying application, the key observation is simple: **the resulting token signature is genuine**.

## Reachability

Certificate authentication is an alternative for username authentication and enabled by default on AD FS, even if the browser does not show the option on the login page. It also skips regular MFA as this flow bypasses the normal interactive authentication pipeline. However, it does not add an MFA claim to the resulting token. It is up to individual applications if they enforce a check for this.

## The fine print

To obtain an access token, an attacker would have needed some information from the environment, namely the SID of the user to impersonate and the fingerprint of a trusted certificate. Neither is secret, but they might not be readily available for any internet-exposed AD FS server.

## Patching

For AD FS deployments, apply the applicable updates listed in the [Microsoft Security Update Guide for CVE-2026-96222](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-96222).

The CVE also appears in [Microsoft’s.NET advisory](https://github.com/dotnet/runtime/security/advisories/GHSA-vrv5-2jg9-4mmr), which identifies serialized-certificate acceptance in `KeyInfoX509Data` and lists `System.Security.Cryptography.Xml` **8.0.5** as the fixed package version for affected 8.0 releases.

For.NET 8 applications, Microsoft also directs users to runtime **8.0.32** or SDK **8.0.426**, and requires affected self-contained applications to be rebuilt and redeployed. [Microsoft’s servicing instructions](https://github.com/dotnet/announcements/issues/474).

## Conclusion

Our certificate was correctly validated. The NTAuth policy check was present. Windows account mapping ran, and AD FS signed the resulting tokens correctly.

The mistake happened between those components. A protocol that described a certificate admitted a richer serialized object. That object carried a cached security decision. The native validator consumed the decision without establishing that it came from a trusted source.

Once that happened, the rest of the identity system faithfully processed a false premise.

Microsoft decided to fix the issue by disallowing any attached certificate properties to the relevant functions.

That is the broader lesson of CVE-2026-96222: when reviewing security-sensitive deserialization, do not stop at whether the object can be parsed or whether a validation passes. Ask what state the object can carry into that function, and which parts of that state the caller gets to choose.

The post [The Certificate that Brought its own Trust to AD FS](https://labs.eye.security/the-certificate-that-brought-its-own-trust-to-ad-fs/) appeared first on [Eye Research](https://labs.eye.security/).
