---
title: C2PA's eMudhra Moment
source: https://www.da.vidbuchanan.co.uk/blog/c2pa-four.html
source_host: www.da.vidbuchanan.co.uk
clip_date: 2026-12-22T10:31:16+08:00
trace_id: 5dc4d380-3873-4d99-9471-98198f1fc37c
content_hash: e2e4e4cca548295a618df7120ab1a75b75e8a7b69e6b8aeaee3b3edf7c420981
status: synced
tags:
  - 密码学
  - 漏洞分析
series: null
feed_source: David Buchanan·硬件/软件逆向
ai_summary: 用一张仅有私钥“4”的 C2PA 叶子证书，演示出 C2PA 生态缺乏吊销检查、信任模型可被完全绕过的风险。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-8197-b65b-cd0bbec0ebae
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 用一张仅有私钥“4”的 C2PA 叶子证书，演示出 C2PA 生态缺乏吊销检查、信任模型可被完全绕过的风险。
> 
> - **Web PKI 对照：** eMudhra 事件中主流浏览器迅速应用吊销，但该 CA 在推卸责任、拒绝说明失败细节，且大量 TLS 客户端无法及时更新信任库。
> - **现状差距：** C2PA 生态仍处早期，搜索结果中常见的媒体验证工具完全不支持吊销检查。
> - **演示手法：** 用 `openssl cms -verify` 加 `-attime` 参数、并以 Google C2PA root-g3 作 CAfile，验证一段 S/MIME 加密消息的签名，该签名链到官方 C2PA 信任列表中的 Google 根 CA。
> - **前提说明：** 所用的漏洞已公开且不在赏金范围内，作者刻意不展开细节。
> - **风险本质：** 该演示看似只是"叶子证书"而非可信中间证书，但作者可通过未公开方法让 Google 的中间证书为任意叶子密钥签名，从而打破 C2PA 正常签发约束与信任模型。

The [eMudhra incident](https://emudhra.we-have-a-problem.com/) has shown how the modern Web PKI ecosystem [reacts](https://bugzilla.mozilla.org/show_bug.cgi?id=2083449) to a CA compromise. All things considered, I think it went smoothly—all the web browsers I use picked up the revocations swiftly. But it has also been a clusterfuck, with eMudhra trying to downplay their responsibilities and refusing to elaborate on how exactly the failure occurred. There's also a long tail of TLS clients that don't have a great way to handle revocations, or are otherwise [not getting their trust stores updated](https://emudhra.we-have-a-problem.com/apple.html) in a timely manner.

## C2PA 现状：无吊销检查

The C2PA ecosystem tries to solve a very similar problem to Web PKI, but it is comparatively in its infancy. The media verification tools you'll find in search result top-spots today don't support revocation-checking at all.

So how would the C2PA ecosystem react to a similar compromise? Let's find out!

|     |     |
| --- | --- |
| ```<br>1<br> 2<br> 3<br> 4<br> 5<br> 6<br> 7<br> 8<br> 9<br>10<br>11<br>12<br>13<br>14<br>15<br>16<br>17<br>18<br>19<br>20<br>21<br>22<br>23<br>24<br>25<br>26<br>27<br>28<br>29<br>30<br>31<br>32<br>33<br>34<br>35<br>36<br>37<br>38<br>39<br>40<br>41<br>42<br>43<br>44<br>45<br>46<br>47<br>48<br>49<br>50<br>51<br>52<br>53<br>54<br>55<br>56<br>57<br>58<br>59<br>60<br>61<br>62<br>63<br>64<br>65<br>66<br>67<br>68<br>69<br>``` | ```swift<br>openssl cms -verify -attime 1793318400 -inform PEM \<br>  -CAfile <(<br>    curl -fsSL "https://pki.goog/c2pa/root-g3.crt" \|<br>    openssl x509 -inform DER<br>  ) \<br>  << EOF<br>-----BEGIN CMS-----<br>MIILJwYJKoZIhvcNAQcCoIILGDCCCxQCAQExDTALBglghkgBZQMEAgEwgf4GCSqG<br>SIb3DQEHAaCB8ASB7XRoZSBsZWFmIGNlcnQncyBwcml2YXRlIGtleSBpcyA0Lg0K<br>DQppLmUuDQoNCi0tLS0tQkVHSU4gUFJJVkFURSBLRVktLS0tLQ0KTUVFQ0FRQXdF<br>d1lIS29aSXpqMENBUVlJS29aSXpqMERBUWNFSnpBbEFnRUJCQ0FBQUFBQUFBQUFB<br>QUFBQUFBQQ0KQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQkE9PQ0KLS0tLS1FTkQg<br>UFJJVkFURSBLRVktLS0tLQ0KDQpJJ20gc3VyZSB0aGlzIGlzIGZpbmUuDQoNCn5y<br>ZXRyMGlkDQoNCqCCCEAwggIuMIIBs6ADAgECAhRRkrgBE4UqJdBnVQbsUbqo8ZzW<br>DzAKBggqhkjOPQQDAzBDMQswCQYDVQQGEwJVUzETMBEGA1UECgwKR29vZ2xlIExM<br>QzEfMB0GA1UEAwwWR29vZ2xlIEMyUEEgUm9vdCBDQSBHMzAgFw0yNTA1MDgyMjMy<br>MjFaGA8yMDUwMDUwODIyMzIyMVowQzELMAkGA1UEBhMCVVMxEzARBgNVBAoMCkdv<br>b2dsZSBMTEMxHzAdBgNVBAMMFkdvb2dsZSBDMlBBIFJvb3QgQ0EgRzMwdjAQBgcq<br>hkjOPQIBBgUrgQQAIgNiAASG/1/+O4pw+l7cWbt4AhIy5LJL60HGfRpgcLzcn6oC<br>wVZEQY32no8384Gii4/Ok4VHG+uVahaYAjenWVfI+DgTd6DtI0KGCilQimKEa7qq<br>WE/ystd/enxuEjkVNDYxoXajZjBkMBIGA1UdEwEB/wQIMAYBAf8CAQIwDgYDVR0P<br>AQH/BAQDAgEGMB8GA1UdIwQYMBaAFJxc2IlTQ+da1YHbA94ZfwQqKi2qMB0GA1Ud<br>DgQWBBScXNiJU0PnWtWB2wPeGX8EKiotqjAKBggqhkjOPQQDAwNpADBmAjEAjJUR<br>7lt1QySToG2ERbL1BIQxvvgE7Irz/ymAxfQ0/AuWjWKQs1jvyi/6TbW9msRlAjEA<br>1D3Wa4NeA+MAwCTMCUqLfZn1UEHfvKdO94pULuh9NbRkV8ghhilZRHX4LibbJGQ5<br>MIIC2zCCAmCgAwIBAgIUT8ox+CYy5uawPWuDq5i51htFNyIwCgYIKoZIzj0EAwMw<br>QzELMAkGA1UEBhMCVVMxEzARBgNVBAoMCkdvb2dsZSBMTEMxHzAdBgNVBAMMFkdv<br>b2dsZSBDMlBBIFJvb3QgQ0EgRzMwHhcNMjUwNzMxMjEzNDQ5WhcNMzAwNzMxMjEz<br>NDQ5WjBOMQswCQYDVQQGEwJVUzETMBEGA1UECgwKR29vZ2xlIExMQzEqMCgGA1UE<br>AwwhR29vZ2xlIEMyUEEgTW9iaWxlIEEgMVAgSUNBIEczIEw0MHYwEAYHKoZIzj0C<br>AQYFK4EEACIDYgAEdzciiVSAygXEOnYGN0w4CgRDWYMqsvolc2lpCyZnyDx5Q2po<br>V0vuiK+ts9r+jhQtTsd1ZMU5Gyx5h5z/vuOwzJcytaIoxjXu9qnrT9zvHb/cnWAb<br>w0yF6OQygtc8XHsfo4IBCDCCAQQwDgYDVR0PAQH/BAQDAgEGMB8GA1UdJQQYMBYG<br>CCsGAQUFBwMEBgorBgEEAYPoXgIBMBIGA1UdEwEB/wQIMAYBAf8CAQAwFwYDVR0g<br>BBAwDjAMBgorBgEEAYPoXgEBMGQGCCsGAQUFBwEBBFgwVjAsBggrBgEFBQcwAoYg<br>aHR0cDovL3BraS5nb29nL2MycGEvcm9vdC1nMy5jcnQwJgYIKwYBBQUHMAGGGmh0<br>dHA6Ly9jMnBhLW9jc3AucGtpLmdvb2cvMB8GA1UdIwQYMBaAFJxc2IlTQ+da1YHb<br>A94ZfwQqKi2qMB0GA1UdDgQWBBRTbbVy6CE+Y6GLWxV8Yf3X3xIxmzAKBggqhkjO<br>PQQDAwNpADBmAjEA+inCNKzYg71/IAwvgTN9KCkYNuBcB1Xhk6gYujZdRzgPHw3o<br>cmWxXH+QFnlYQrcMAjEA6nTiBHlgqcsQAAvFUE/iWvLjjNEfEiQU9kAmdbG77Naf<br>w9UC5rMVEBH+xS2SqWnqMIIDKzCCArKgAwIBAgIUAM211uiU3M/jKFIlebqZ/jDj<br>T40wCgYIKoZIzj0EAwMwTjELMAkGA1UEBhMCVVMxEzARBgNVBAoMCkdvb2dsZSBM<br>TEMxKjAoBgNVBAMMIUdvb2dsZSBDMlBBIE1vYmlsZSBBIDFQIElDQSBHMyBMNDAe<br>Fw0yNjEwMjkxNzEyNDRaFw0yNjExMjgxNzEyNDNaMFoxCzAJBgNVBAYTAlVTMRMw<br>EQYDVQQKEwpHb29nbGUgTExDMR4wHAYDVQQLExVHb29nbGUgUGhvdG9zIEFuZHJv<br>aWQxFjAUBgNVBAMTDUdvb2dsZSBQaG90b3MwWTATBgcqhkjOPQIBBggqhkjOPQMB<br>BwNCAATiU0o1MtCPu6At3mWe5ivQAx/i23hVlu9QkwJEawMIUuDxV1pMYzzHGd/u<br>X9qGLXZO/JbD8w7gBVxCwj8YTtjGo4IBYDCCAVwwDgYDVR0PAQH/BAQDAgbAMB8G<br>A1UdJQQYMBYGCCsGAQUFBwMEBgorBgEEAYPoXgIBMAwGA1UdEwEB/wQCMAAwHQYD<br>VR0OBBYEFIakFPWEVO/LdP6Mb2fIWtP+qgCmMB8GA1UdIwQYMBaAFFNttXLoIT5j<br>oYtbFXxh/dffEjGbMHIGCCsGAQUFBwEBBGYwZDAmBggrBgEFBQcwAYYaaHR0cDov<br>L2MycGEtb2NzcC5wa2kuZ29vZy8wOgYIKwYBBQUHMAKGLmh0dHA6Ly9wa2kuZ29v<br>Zy9jMnBhL21vYmlsZS1hLTFwLWljYS1nMy1sNC5jcnQwFwYDVR0gBBAwDjAMBgor<br>BgEEAYPoXgEBMBkGCSsGAQQBg+heAwQMBgorBgEEAYPoXgMKMDMGCSsGAQQBg+he<br>BAQmDCQwMTk3YWU0ZC01Yzg1LTczOWYtOTFhZS03MGIwNTIzNDI1YTcwCgYIKoZI<br>zj0EAwMDZwAwZAIwRY1wCEyg6Gb/4ASs4/iL0P0FHUzqIRi/R3m720dr422j4xjj<br>GOFt2Jl8Pd26gABTAjA/UklPGjzCLOjPXyoAoYC8NyVTjLvMGuJPrRQyZp6sYhP5<br>kGD4v4pD2J4fTzBl5QExggG5MIIBtQIBATBmME4xCzAJBgNVBAYTAlVTMRMwEQYD<br>VQQKDApHb29nbGUgTExDMSowKAYDVQQDDCFHb29nbGUgQzJQQSBNb2JpbGUgQSAx<br>UCBJQ0EgRzMgTDQCFADNtdbolNzP4yhSJXm6mf4w40+NMAsGCWCGSAFlAwQCAaCB<br>5DAYBgkqhkiG9w0BCQMxCwYJKoZIhvcNAQcBMBwGCSqGSIb3DQEJBTEPFw0yNjEw<br>MjkxODU4MDNaMC8GCSqGSIb3DQEJBDEiBCBr2PQzGjwSYJ7hpRMk65RGHQKfbvMd<br>A3k0o31kdPrbcjB5BgkqhkiG9w0BCQ8xbDBqMAsGCWCGSAFlAwQBKjALBglghkgB<br>ZQMEARYwCwYJYIZIAWUDBAECMAoGCCqGSIb3DQMHMA4GCCqGSIb3DQMCAgIAgDAN<br>BggqhkiG9w0DAgIBQDAHBgUrDgMCBzANBggqhkiG9w0DAgIBKDAKBggqhkjOPQQD<br>AgRIMEYCIQD+Ikz8MzZ1PerfRQniA3xMFIWxVYF8dciJHo0kL1SWdQIhAOWbO2HP<br>93aBMOmUEihsc6Y0cfOSOe254d7ibV4MDzyp<br>-----END CMS-----<br>EOF<br>``` |

> Edit: Added `-attime` since the leaf cert is expired now. I may host a "key faucet" in the future, issuing always-fresh certs.

## 签名链指向 C2PA 信任列表

The above demonstrates a S/MIME encrypted message, with a signature that chains to Google's C2PA root CA, which is in the official [C2PA trust list](https://github.com/c2pa-org/conformance-public/blob/295f13bf4d8f483046f13a32a808a7ca3b1742f9/trust-list/C2PA-TRUST-LIST.pem#L101-L115).

The vulnerabilities I exploited to produce this chain are not eligible for bug bounty rewards, and are in fact already publicly known. But in the spirit of our little experiment I'm not going to elaborate.

### Erm, Actually ☝️🤓

## 反驳：只是叶子证书

The astute observer will note that my demo is "not the same" as the eMudhra compromise, because it's *merely* a leaf cert that has a private key of 4, rather than a trusted intermediate.

I can get Google's intermediate to sign any leaf key I like (via an undisclosed method), and that "4" key is just how I'm proving it.

## 为何打破 C2PA 信任模型

In the context of TLS that's kinda how cert issuance works normally, but it completely breaks the C2PA [trust model](https://spec.c2pa.org/specifications/specifications/2.4/specs/C2PA_Specification.html#_trust_model).
