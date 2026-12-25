---
title: "wolfSSL <= 5.9.4: client certificate authentication bypasses and out-of-bounds writes fixed without CVE; wolfCrypt FIPS 140-3 conformance"
source: https://seclists.org/oss-sec/2026/q4/1329
source_host: seclists.org
clip_date: 2026-12-25T14:42:50+08:00
trace_id: 34449db0-5531-4a43-ab45-c08056467996
content_hash: a9f7cd749566206987e034a5ea48f648f033b2a6de150dec5a52c1ab8aef8e96
status: synced
tags:
  - 漏洞分析
  - 密码学
series: null
feed_source: oss-security·漏洞披露
ai_summary: wolfSSL 修复了客户端证书认证绕过与越界写问题，却没有发布 CVE；其已认证的 FIPS 模块也可能不符合 140-3。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44175244-d011-814f-99e6-fb344729a389
ioc:
  cves:
    - CVE-2026-93304
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> wolfSSL 修复了客户端证书认证绕过与越界写问题，却没有发布 CVE；其已认证的 FIPS 模块也可能不符合 140-3。
> 
> - **无 CVE 政策：** wolfSSL 认为，已在 master 分支修复的问题不算安全事件，也不会回溯发布 CVE；它还要求报告者在修复进入正式发布版前保密。
> - **客户端证书认证绕过：** 可信 CA 证书被加入 SSL_CTX 的信任库（影响 v4.2.0–v5.9.4）；服务器链证书会被自动视为可信 CA（影响 v3.11.0–v5.9.2）；TLS 1.3 会话恢复时跳过 CertificateVerify 检查（影响 v5.2.0–v5.9.2）。三项 CVSS 评分均为 9.1，分别在 5.9.4 和 5.9.6 修复。
> - **越界写：** 当解密结果长于 outLen 时，wc_RsaPrivateDecrypt() 会向输出缓冲区外多写 1 字节（影响 v3.15.7–v5.9.4，在 5.9.0 修复）；wc_Tls13_HKDF_Expand_Label() 在复制 label 时未检查长度，导致栈缓冲区溢出（影响 v5.0.0–v5.5.1，在 5.5.2 修复）。
> - **FIPS 疑似不合规：** 先调用 SetIV、后调用 SetKey 会使随机 IV 被覆盖为全零，违反 SP 800-38D 和 IG C.H 第 2 种情形；wc_HmacFree() 和 wc_AesFree() 不清除密钥，违反 #5041 安全策略 Table 6/9 的零化要求；三份证书对应的已认证模块很可能包含上述代码。
> - **报告者处境：** 报告者无法访问已认证软件包；wolfSSL 以“你没有访问权限”为由关闭工单，并且没有回应 FIPS 方面的质询；CMVP 也未回复。报告者因此建议使用 FIPS 模块的人自行复现并上报。

## oss-sec mailing list archives

## wolfSSL <= 5.9.4: client certificate authentication bypasses and out-of-bounds writes fixed without CVE; wolfCrypt FIPS 140-3 conformance

* * *

*From*: Abhinav Agarwal <abhinavagarwal1996 () gmail com>  
*Date*: Thu, 24 Dec 2026 21:47:42 -0800  

* * *

```ruby
Hi,

This post covers issues I recently reported to wolfSSL:

1. Vulnerabilities that have a public fix but no CVE.
2. Possible FIPS 140-3 non-conformance in validated wolfCrypt modules.

Numbers such as #23154 are wolfSSL Zendesk ticket IDs.


1. Vulnerabilities fixed without a CVE
======================================

wolfSSL does not consider an issue that is already fixed on master to be
a security incident, and does not intend to issue CVEs for such issues:

  "We do not consider this a security incident as this is already fixed.
  Once something is fixed on master, we generally do not issue a CVE for
  the issue if it is found after the fix is public." (#23153)

  "We do not retroactively issue CVEs once fixes are public." (#23141)

wolfSSL asked me to "withhold your findings until the fix makes it into
a release" (#23153). I include technical details for issues with a
released fix and withhold them for the rest (1.3).

Everything described in 1.1 and 1.2 is fixed in v5.9.6. #23140 (AES-GCM
IV replaced by zeros) was also fixed without a CVE; see 2.1.

CVSS 3.1 scores are the ones I proposed to wolfSSL.

1.1  Client certificate authentication bypasses (#23154)
--------------------------------------------------------

I found these three independently and do not claim to be the first.
Reproduced with nginx 1.28.1, an --enable-nginx build and
"ssl_verify_client on".

(A) A CA certificate sent by a client stays trusted

  CVSS:     9.1 (AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N)
  Affected: v4.2.0 to v5.9.4
  Fixed in: v5.9.6, https://github.com/wolfSSL/wolfssl/pull/11110

nginx's verify callback always returns 1, and nginx checks the result
after the handshake. When the callback returns 1 for a chain CA that
failed verification, ProcessPeerCerts() clears the error and adds that
CA to the SSL_CTX trust store. It stays trusted until the worker process
is replaced:
https://github.com/wolfSSL/wolfssl/blob/v5.9.4-stable/src/internal.c#L18855-L18924

The client makes a CA certificate that names the trusted CA as its
issuer; the server sends that name in its CertificateRequest. It
connects once with this CA certificate in the chain, then again with
only its leaf certificate. It needs no certificate or key from the
trusted CA.

  v5.9.4 -> 400, then 200 with $ssl_client_verify = SUCCESS
  v5.9.6 -> 400, then 400

(B) The server's own chain certificates become trusted CAs

  CVSS:     9.1 (AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N)
  Affected: v3.11.0 to v5.9.2
  Fixed in: v5.9.4, https://github.com/wolfSSL/wolfssl/pull/11305

nginx loads the intermediate certificates in its ssl_certificate file
with SSL_CTX_set0_chain(). wolfssl_ctx_add_to_chain() also adds them to
the trust store:

      res = AddCA(ctx->cm, &derBuffer, WOLFSSL_USER_CA,
          GET_VERIFY_SETTING_CTX(ctx));

https://github.com/wolfSSL/wolfssl/blob/v5.9.2-stable/src/ssl_load.c#L4942-L4975

nginx then accepts client certificates from the CA that issued the
server's certificate, even though ssl_client_certificate names a
different CA. A certificate with only the serverAuth purpose is enough.

  v5.9.2 -> 200 with $ssl_client_verify = SUCCESS
  v5.9.4 -> 400

(C) A resumed TLS 1.3 handshake accepts a client certificate without
    CertificateVerify

  CVSS:     9.1 (AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N)
  Affected: v5.2.0 to v5.9.2
  Fixed in: v5.9.4, https://github.com/wolfSSL/wolfssl/pull/11458
            (CVE-2026-93304 covers a different fix in the same PR)

The client connects without a certificate to get a session ticket. It
then resumes and sends another user's public certificate, without
proving that it has the private key. The server accepts the unsolicited
Certificate message:
https://github.com/wolfSSL/wolfssl/blob/v5.9.2-stable/src/tls13.c#L13268-L13286

The check for a missing CertificateVerify is skipped in a PSK handshake:
https://github.com/wolfSSL/wolfssl/blob/v5.9.2-stable/src/tls13.c#L13499-L13555

  v5.9.2 -> 400, then 200 as the other user
  v5.9.4 -> 400, then the handshake fails

1.2  Out-of-bounds writes in wolfCrypt (#23141)
-----------------------------------------------

Both are also present in v5.2.1-stable, the public source for FIPS
certificate #4718.

(A) wc_RsaPrivateDecrypt() writes one byte past the output buffer

  CVSS:     4.8 (AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:L/A:L)
  Affected: v3.15.7 to v5.8.4 (outLen = 0: to v5.9.4)
  Fixed in: v5.9.0
            https://github.com/wolfSSL/wolfssl/commit/23c5678797007ceb6057b90c29dee481eb729e45
            v5.9.6 for outLen = 0, reported by Basavesh Ammanaghatta
            Shivakumar and Swarn Priya
            https://github.com/wolfSSL/wolfssl/commit/f90842bb586a89bd3842c1bcaea218c75b6f8ec1

This happens when the decrypted message is longer than outLen. Anyone
with the public key can create such a ciphertext and choose the byte
that is written. The copy loop stops advancing at outLen but keeps
writing to out[i]:

      out[i] = key->data[j];
      c  = (signed char)ctMaskGTE((int)j, start);
      c &= (signed char)ctMaskLT((int)i, (int)outLen);

https://github.com/wolfSSL/wolfssl/blob/v5.8.4-stable/wolfcrypt/src/rsa.c#L3641-L3648

With a 100-byte message and outLen = 16:

  v5.8.4 -> -131 (RSA_BUFFER_E), out[16] overwritten with the last
            plaintext byte
  v5.9.0 -> -131 (RSA_BUFFER_E), out[16] unchanged

OAEP and unpadded decryption have the same write. I found no affected
path in wolfSSL's TLS or PKCS#7 code.

(B) wc_Tls13_HKDF_Expand_Label() overflows a stack buffer

  CVSS:     none proposed
  Affected: v5.0.0 to v5.5.1
  Fixed in: v5.5.2
            https://github.com/wolfSSL/wolfssl/commit/56d60877497dee04900c57c4f91339b3ded00537

The label is copied into a fixed stack array without a length check:

      byte   data[MAX_TLS13_HKDF_LABEL_SZ];
      ...
      XMEMCPY(&data[idx], label, labelLen);

https://github.com/wolfSSL/wolfssl/blob/v5.2.1-stable/wolfcrypt/src/kdf.c#L435-L451

wolfSSL_export_keying_material() on a TLS 1.3 connection reaches it. RFC
8446 Section 7.1 allows labels up to 249 bytes. With v5.2.1:

  40-byte label  -> 1 (success)
  200-byte label -> AddressSanitizer: stack-buffer-overflow, WRITE of
                    size 200

The application chooses the label. I found no way for a TLS peer to
control it.

1.3  Reports without a released fix
-----------------------------------

Both tickets are closed. At wolfSSL's request, I am withholding the
technical details until the fixes are in a release.

#23153  Certificate verification issue in the OpenSSL compatibility
        layer
  CVSS:     7.5 (AV:N/AC:H/PR:L/UI:N/S:U/C:H/I:H/A:H)
  Affected: v5.9.2, v5.9.4, v5.9.6 and master
  Status:   an open pull request appears to fix it:
            https://github.com/wolfSSL/wolfssl/pull/12041

#23152  Certificate verification issue in the OpenSSL compatibility
        layer
  CVSS:     7.4 (AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:N)
  Affected: v5.9.2, v5.9.4, v5.9.6 and master
  Status:   wolfSSL answered that it is already fixed on master. I found
            no fix there as of 2026-12-24.


2. Possible FIPS 140-3 non-conformance
======================================

2.1  AES-GCM: module-generated IV is replaced by zeros (#23140)
---------------------------------------------------------------

Certificates: #4718 (v5.2.1), #5041 (v5.2.0.1), #5548 (v5.2.3)

If the AES-GCM key is set after wc_AesGcmSetIV(), the random IV that the
module generated is overwritten with zeros. wc_AesGcmEncrypt_ex() then
encrypts under the all-zero IV and returns 0.

Requirement:
- SP 800-38D Section 8: the probability of using the same IV and key for
  two different inputs must not exceed 2^-32.
- FIPS 140-3 IG C.H, scenario 2: an internally generated IV must come
  from an approved DRBG inside the module and be at least 96 bits.
- All three Security Policies claim C.H scenario 2 for internal IVs
  (#4718 and #5548: Section 2.7, item 3a; #5041: page 6, item 3a).
  None of them says that the key must be set before the IV.

Code (v5.2.1-stable, wolfcrypt/src/aes.c):

- wc_AesGcmSetIV() writes the DRBG output to aes->reg and sets
  aes->nonceSz:
  https://github.com/wolfSSL/wolfssl/blob/v5.2.1-stable/wolfcrypt/src/aes.c#L9472-L9507

- wc_AesGcmSetKey() loads a zero IV into aes->reg but leaves
  aes->nonceSz set:

      XMEMSET(iv, 0, AES_BLOCK_SIZE);
      ret = wc_AesSetKey(aes, key, len, iv, AES_ENCRYPTION);

  https://github.com/wolfSSL/wolfssl/blob/v5.2.1-stable/wolfcrypt/src/aes.c#L4639-L4640

- wc_AesGcmEncrypt_ex() checks only that ivOutSz equals aes->nonceSz,
  then encrypts under aes->reg:
  https://github.com/wolfSSL/wolfssl/blob/v5.2.1-stable/wolfcrypt/src/aes.c#L9510-L9544

Result, using the same key in two new Aes objects:

  v5.2.1-stable
    SetKey, SetIV, Encrypt_ex -> 0, two different random IVs
    SetIV, SetKey, Encrypt_ex -> 0, IV 000000000000000000000000 twice

  v5.9.6-stable
    SetIV, SetKey, Encrypt_ex -> 0, two different random IVs

Reusing an IV under one key exposes the XOR of the plaintexts and allows
tag forgery. wolfSSL's own TLS code sets the key first and is not
affected.

Fixed in v5.9.6-stable:
https://github.com/wolfSSL/wolfssl/commit/6ced6dd80175c3ca070bc4a6b06d129ac6653845

Why the validated modules very likely have this:
- All three Security Policies list aes.c inside the module boundary.
- wolfSSL's fips-check.sh takes aes.c from v5.2.1-stable for #4718 and
  from WCv5.0-RC12 for #5041. Both files contain this code:
  https://github.com/wolfSSL/wolfssl/blob/d823fea10ea83e1bdd67f145bfbe6ef9d17cd2f7/fips-check.sh#L160-L243
- For #5548, all six public WCv5.2.3-* tags contain it.
- The fix was committed on 2026-10-23, after all three validations.
- It also reproduces through the FIPS wrappers in wolfSSL's FIPS Ready
  5.2.0 and 5.7.0 bundles.

To test your module: with one key and two new Aes objects, call
wc_AesGcmSetIV(), wc_AesGcmSetKey() and wc_AesGcmEncrypt_ex() in that
order, and compare the two returned IVs.

2.2  HMAC and AES keys are not zeroized by the Free calls (#23142)
------------------------------------------------------------------

Certificate: #5041 (v5.2.0.1)

wc_HmacFree() and wc_AesFree() return without clearing the key.

Requirement:
- The #5041 Security Policy, Section 4.1, Table 6 (Zeroise), says that
  key structures allocated by the caller are "zeroized by the Free call
  corresponding to the allocated structure".
- Table 9 assigns zeroization method Z1, clearing through Free or
  function cleanup, to both the HMAC key and the AES key.

Code (WCv5.0-RC12):

- hmac.c contains no ForceZero() call:
  https://github.com/wolfSSL/wolfssl/blob/WCv5.0-RC12/wolfcrypt/src/hmac.c#L1070-L1151

- wc_AesFree() wipes only aes->devKey, and only in some hardware, async
  and crypto callback builds. It never wipes aes->key:
  https://github.com/wolfSSL/wolfssl/blob/WCv5.0-RC12/wolfcrypt/src/aes.c#L10323-L10370

Result, reading each object back after its Free call:

  v5.2.0-stable and FIPS Ready 5.2.0
    wc_HmacFree() -> key XOR ipad and key XOR opad still present
    wc_AesFree()  -> key and full key schedule still present

  v5.9.6-stable
    both objects are cleared

Fixed in v5.6.4 (HMAC) and v5.7.4 (AES):
https://github.com/wolfSSL/wolfssl/commit/344e1661e18234c9a3c56d7108aad06987b82b5a
https://github.com/wolfSSL/wolfssl/commit/f44d12026ab0f72f8765202064fce3df4bdbe870

Why the validated module very likely has this:
- The Security Policy lists aes.c and hmac.c inside the module boundary.
- fips-check.sh takes both files for #5041 from WCv5.0-RC12, which has
  the code above.
- The public FIPS Ready 5.2.0 wrapper for wc_HmacFree() only forwards
  the call, and there is no wrapper for wc_AesFree().

To test your module: set a known key, call the Free function, then
search the object for the key (AES) or key XOR 0x36 / 0x5c (HMAC).

2.3  wolfSSL's position
-----------------------

I do not have access to the validated packages; fips.c is not public. I
asked wolfSSL whether the validated modules behave this way. They closed
both tickets without answering.

#23142: "I am closing this ticket as you are claiming an issue against a
software package you could not have access to."

#23140: "We do not issue CVEs for issues where the fix is already
public." I asked them to close it if they did not plan to look at the
FIPS question, and they closed it.

2.4  CMVP
---------

I wrote to the CMVP in the past but did not hear back, so I am not
reporting these issues to them.
If you use a FIPS-validated wolfCrypt module, please test it and raise
it as appropriate.

Security Policies:
https://csrc.nist.gov/CSRC/media/projects/cryptographic-module-validation-program/documents/security-policies/140sp4718.pdf
https://csrc.nist.gov/CSRC/media/projects/cryptographic-module-validation-program/documents/security-policies/140sp5041.pdf
https://csrc.nist.gov/CSRC/media/projects/cryptographic-module-validation-program/documents/security-policies/140sp5548.pdf

Best,
Abhinav Agarwal

```
