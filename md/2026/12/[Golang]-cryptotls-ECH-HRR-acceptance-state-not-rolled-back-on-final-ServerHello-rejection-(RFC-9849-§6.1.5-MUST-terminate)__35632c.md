---
title: "[Golang] crypto/tls: ECH HRR acceptance state not rolled back on final ServerHello rejection (RFC 9849 §6.1.5 MUST terminate)"
source: https://seclists.org/oss-sec/2026/q4/1248
source_host: seclists.org
clip_date: 2026-12-19T08:51:53+08:00
trace_id: b5273669-f3b9-428f-bd09-4cc1f17a5add
content_hash: 1709542ef10ee3ca8500e30a27f96b9f6cf9455e3e56495e0a055e23eeafee85
status: synced
tags: []
series: null
feed_source: oss-security·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43b75244-d011-8113-9df0-c20cb0a73e25
ioc:
  cves:
    - CVE-2025-61730
    - CVE-2026-42505
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## oss-sec mailing list archives

## \[Golang\] crypto/tls: ECH HRR acceptance state not rolled back on final ServerHello rejection (RFC 9849 §6.1.5 MUST terminate)

* * *

*From*: Coia Prant <coiaprant () gmail com>  
*Date*: Sat, 19 Dec 2026 05:44:36 +0800  

* * *

````swift
Man-in-the-middle is harming the Internet again. But let's backtrack a
bit first.

There are two pieces of ECH acceptance state in this path:

1. `processHelloRetryRequest` sets `c.echAccepted = true` when the HRR
carries a valid ECH accept confirmation. It also switches
`c.serverName` to the inner SNI.

2. Later, in `handshake()`, the final `ServerHello` is checked for ECH
accept confirmation again. If that check fails, the code only does:

```go
hs.echContext.echRejected = true
```

It does NOT send an alert, and it does NOT roll back `c.echAccepted`.
The final `ServerHello` rejection is therefore not reflected in the
state used by certificate verification.

`verifyServerCertificate` computes:

```go
echRejected := c.config.EncryptedClientHelloConfigList != nil &&
               !c.echAccepted
```

Because `c.echAccepted` was already set during the HRR path and is
never rolled back, `echRejected` is false, and certificate
verification runs against `c.config.ServerName` (the inner SNI).

An on-path attacker who observes the initial `key_share` can, after
the HRR ECH acceptance, inject their own `key_share` and certificate,
then withhold `CertificateVerify`. The client either stalls silently
if the injected certificate matches the inner SNI, or sends
`alertBadCertificate` if it does not. That difference is an observable
inner SNI oracle.

RFC 9849 Section 10.12.1 explicitly notes that:

````

> ```
> "the attacker can also withhold the CertificateVerify message. In that scenario, a client which first verifies the 
> Certificate would then respond similarly and leak the same information."
> ```

```
The regular mitigation is `ClientHelloInner.random`, but in the
HRR-accepted path the attacker has already taken over the key schedule
via an injected `key_share`, so that binding no longer protects this
verification step.

Unfortunately, the Go maintainers have been somewhat overwhelmed by a
flood of low-quality AI-generated reports, and very accidentally
violated RFC 9849 §6.1.5, giving the Internet Protocol Police
something to do.

Fortunately, the Internet Protocol Police found it and prevented
potential Internet crime.

RFC 9849 Section 6.1.5 says:

```

> ```
> "If the ServerHello does not also indicate ECH acceptance, the client MUST terminate the connection with an 
> 'illegal_parameter' alert."
> ```

````swift
Go does not terminate, does not send `illegal_parameter`, and lets
`c.echAccepted` survive into `verifyServerCertificate`.

To the best of my search, this is not a duplicate of #81494 (opposite
direction: HRR rejected ECH, final ServerHello accepted). Obviously AI
still cannot replace human audit. Nor is it a duplicate of #82974
(Split Mode documentation semantics). The issue here is the
HRR-accepted-then-rejected path, where `c.echAccepted` is not rolled
back and certificate verification still uses the inner SNI.

Relevant code path on current tip:

```go
if subtle.ConstantTimeCompare(acceptConfirmation,
    hs.serverHello.encryptedClientHello) == 1 {
    hello = hs.echContext.innerHello
    c.serverName = c.config.ServerName   // inner SNI
    isInnerHello = true
    c.echAccepted = true                 // set here
}
```

Final `ServerHello` ECH accept confirmation check:

```go
if subtle.ConstantTimeCompare(acceptConfirmation,
    hs.serverHello.random[len(hs.serverHello.random)-8:]) == 1 {
    ...
    c.echAccepted = true
} else {
    hs.echContext.echRejected = true
    // no alert here
    // no c.echAccepted rollback here
}
```

This is the important detail: the final `ServerHello` rejection only
sets `hs.echContext.echRejected`. It does not overwrite
`c.echAccepted` and does not send an alert. Later,
`readServerParameters` sees `hs.echContext.echRejected` and records
`retryConfigs`, but `verifyServerCertificate` still uses
`c.echAccepted`, which remains `true` from the HRR path.

`establishHandshakeKeys` uses `hs.serverHello.serverShare.data`, which
the attacker controls after HRR. `readServerCertificate` reads the
attacker-injected certificate. Then `Conn.verifyServerCertificate`
does:

```go
echRejected := c.config.EncryptedClientHelloConfigList != nil &&
               !c.echAccepted

// echRejected is false because c.echAccepted == true

} else if !c.config.InsecureSkipVerify {
    opts := x509.VerifyOptions{
        DNSName: c.config.ServerName,   // inner SNI
        ...
    }

    chains, err := certs[0].Verify(opts)
    if err != nil {
        c.sendAlert(alertBadCertificate)
        return &CertificateVerificationError{...}
    }
}
```

The client then blocks in `readServerCertificate` at
`c.readHandshake(nil)` waiting for `CertificateVerify`. The attacker
withholds it and watches for `alertBadCertificate` vs. silence.

PoC: https://go.dev/play/p/TrSNG78keg4 (Don't DDoS Internet Protocol
Police's Demo Server, This is a criminal act, Thanks.)

Running it produces:

```text
ECHConfig Proof: ServerName: research.cloudflare.com, ECHAccepted: true
MITM Attack: ServerName: research.cloudflare.com, ECHAccepted: true
Error: tls: failed to verify certificate: x509: certificate is valid
for *.gov.cooking, gov.cooking, not research.cloudflare.com
```

In the MITM scenario, `ECHAccepted` is still `true`, `ServerName` is
still the inner SNI (`research.cloudflare.com`), and certificate
verification is performed against the inner SNI.

The cleanest place to close the oracle is the final `ServerHello`
rejection branch in `handshake()`. When the final `ServerHello` fails
the ECH accept confirmation after the HRR already accepted ECH, the
server is contradicting its own earlier acceptance, and the client
should abort instead of silently setting `echRejected`:

```go
if subtle.ConstantTimeCompare(acceptConfirmation,
    hs.serverHello.random[len(hs.serverHello.random)-8:]) == 1 {
    ...
    c.echAccepted = true
} else {
    if c.echAccepted {
        c.sendAlert(alertIllegalParameter)
        return errors.New("tls: server rejected ECH after accepting it
in HelloRetryRequest")
    }
    hs.echContext.echRejected = true
}
```

The ordering matters: the `c.echAccepted` check runs first and
returns, so `hs.echContext.echRejected` is only set on the ordinary
rejection path (no HRR acceptance). In the contradictory
HRR-accepted-then-rejected case, the handshake aborts before
`echRejected` is ever set, and more importantly before `c.echAccepted`
can survive into `verifyServerCertificate`.

The alert type is open for discussion; `alertIllegalParameter` seems
reasonable since the server is violating the HRR accept state, but
`alertHandshakeFailure` or a dedicated path would also work.

This keeps the inner SNI from being used as `DNSName` after a final
`ServerHello` rejection. For the ordinary ECH rejection path (no HRR
acceptance), behavior is unchanged.

Other angles worth considering alongside the fix above: whether
`verifyServerCertificate` should consult `hs.echContext.echRejected`
in addition to `c.echAccepted`, so certificate verification can never
diverge from the final `ServerHello` decision; whether HRR-accepted
ECH should be rebound to the original `ClientHelloInner.random` /
handshake context before using inner SNI for certificate verification;
and whether a post-HRR server `key_share` change should be treated as
incompatible with the ECH acceptance state in this path.

Call stack trace:

```text
crypto/tls.(*clientHandshakeStateTLS13).handshake
    // HRR path already did: c.echAccepted = true,
    // c.serverName = inner SNI
    // final ServerHello accept confirmation fails:
    // hs.echContext.echRejected = true
    // no alert, no c.echAccepted rollback
    crypto/tls.(*clientHandshakeStateTLS13).processHelloRetryRequest
        // c.echAccepted = true, c.serverName = inner SNI
    crypto/tls.(*clientHandshakeStateTLS13).establishHandshakeKeys
        // attacker-controlled key_share
    crypto/tls.(*clientHandshakeStateTLS13).readServerCertificate
        crypto/tls.(*Conn).verifyServerCertificate
            // echRejected == false because c.echAccepted == true
            // x509.VerifyOptions{DNSName: c.config.ServerName}
            // mismatch -> alertBadCertificate
    crypto/tls.(*Conn).readHandshake
        // waits for CertificateVerify, attacker withholds it
```

A member of the Go security team considered this non-security and
suggested opening a public issue. This report focuses on the RFC 9849
§6.1.5 MUST requirement and the resulting implementation deviation.

We have a few options:

1. call on legislators to arrest man-in-the-middle (governments will
obviously not arrest themselves);
2. fix it;
3. decide that this vulnerability does not exist;
4. turn off TLS and bravely use plaintext.

I am inclined to say (2). At minimum, RFC 9849 §6.1.5 already says
MUST, and `c.echAccepted` should not continue to determine the
certificate verification `DNSName` after the final `ServerHello`
rejects ECH.

Thanks to Filippo for the wording this report is modeled on. (from
https://go.dev/issues/84037)

---

Similar Vulnerability: CVE-2025-61730, CVE-2026-42505

Internet Protocol Police has reviewed other SSL/TLS stack are enforced
RFC checks:

- https://github.com/mozilla/nss/blob/8c7bdebef8325c782fc5e1cce9a1940d326f1fb0/lib/ssl/tls13ech.c#L2438
- https://github.com/google/boringssl/blob/main/ssl/tls13_client.cc#L458
- https://github.com/rustls/rustls/blob/f789a3f9098e8692a9aa6bc30daab2f227d9cca3/rustls/src/client/ech.rs#L521
- https://github.com/openssl/openssl/blob/78cbc7a470ca5795eec74f1ab119ec37927165b9/ssl/statem/statem_clnt.c#L2110
- https://github.com/wolfSSL/wolfssl/blob/master/src/tls13.c#L5772
- https://github.com/pion/dtls/blob/v4.0.3/internal/flight/flight13/ech.go#L80

---

See https://github.com/golang/go/issues/84196

````
