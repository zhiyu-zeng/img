---
title: Post-Quantum Before the Quantum Computer
source: https://www.hacktron.ai/blog/post-quantum
source_host: www.hacktron.ai
clip_date: 2026-12-09T04:27:46+08:00
trace_id: cd3bc5ef-2a8c-46d8-a3be-006134462d29
content_hash: 9668f5b4e145df02f94689d2565ee5fe81a2ae327e461b6c99cf49166192fd4d
status: synced
tags: []
series: null
feed_source: Hacktron·漏洞/利用研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-8126-a34f-c2099fd8c277
ioc: null
---

## TL;DR

-   Anthropic and OpenAI say their unreleased AI models have found weaknesses in some of the cryptography that secures internet traffic.
-   Both companies moved their own post-quantum deadlines to the first half of 2027 and Cloudflare moved its own deadline from 2029 to the end of 2027.
-   Chrome and Edge stop trusting P-256 certificate authority keys on 15 March 2027. Windows stops trusting P-256 root certificates on 23 February 2027.
-   What you can do now: Check which of your certificate chains go through a P-256 certificate authority key, and which connections in your network still use classical key exchange.
-   Replace the affected certificate chains and move to post-quantum key exchange.

On 5 December, [Anthropic and OpenAI](https://www.anthropic.com/news/joint-statement-cryptography) made a joint statement announcing that their unreleased models had found weaknesses in the maths behind some of the cryptography that secures the internet. Although neither company has named the algorithms, [both have moved their own post-quantum deadlines](https://www.securityweek.com/openai-anthropic-confirm-cryptographic-flaws-as-browsers-move-away-from-p-256/) to the first half of 2027. [Cloudflare moved its own deadline](https://blog.cloudflare.com/project-quantum-leap/) from 2029 to the end of 2027. [NSA, CISA, and the Office of the National Cyber Director](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities) have also warned organisations to move to post-quantum cryptography.

For browsers, [Chrome](https://blog.google/security/keeping-https-connections-safe-in-chrome/) and [Edge](https://github.com/TrustedRootProgram/Program-Requirements/blob/main/Announcements.md) stop trusting certificate chains that go through a P-256 certificate authority key on 15 March 2027, and Windows drops P-256 root certificates on 23 February.

Connections are encrypted with symmetric keys, and those keys are agreed and the server is identified with public-key cryptography, which uses one of two kinds of maths: RSA, or elliptic curves such as P-256. The labs haven’t released details on what exactly is affected.

## Before quantum computers

Post-quantum algorithms are built to resist quantum computers, which in theory can break RSA and elliptic curves. NIST [published the replacements in 2024](https://www.nist.gov/news-events/news/2024/08/nist-releases-first-3-finalized-post-quantum-encryption-standards) and the plan was to gradually switch over the next decade.

The big news is that these AI findings point to weaknesses in today’s algorithms, on today’s computers, pre-quantum computing. Although there hasn’t been evidence of a working attack, Mozilla [assumes at least one widely used public-key system](https://www.securityweek.com/openai-anthropic-confirm-cryptographic-flaws-as-browsers-move-away-from-p-256/) may now be within reach of well-funded state attackers.

The exact algorithms are unconfirmed, and the labs have restricted access to the findings because of how easily they could be reused. NSA’s guidance tells agencies to replace every elliptic curve except P-384 and P-521, and the cryptographer [Filippo Valsorda interprets it](https://words.filippo.io/nsa-advisory/) as pointing to P-256 and Curve25519 (X25519 and Ed25519 in settings). [Two people briefed on the findings told the Financial Times](https://decrypt.co/384540/your-coins-are-fine-openai-anthropic-havent-broken-encryption) that RSA-2048 is intact.

And if you have read Anthropic’s 30 November [papers on lattice problems](https://github.com/anthropics/formal-math/tree/main/lattices), the maths behind ML-KEM and ML-DSA are a separate matter. The [Cryptography Incident Review Group](https://cirg.org/statements/1/) found no practical attack on either, and the labs say the new weaknesses don’t affect these standards.

## Check your services

You will need OpenSSL 3.5 or later. On macOS, use Homebrew’s `openssl@3`. Replace `example.com:443` with your host and port, and `-servername` with the name clients use (if it’s different). Run the checks from a machine like your clients since the result is what OpenSSL negotiated.

1.  Find which key exchange the connection uses:

```bash
openssl s_client -connect example.com:443 </dev/null 2>/dev/null | grep -E "Negotiated TLS1.3 group|Peer Temp Key"
```

-   `Negotiated TLS1.3 group: X25519MLKEM768`: post-quantum.
-   `Peer Temp Key: X25519`, P-256 or P-384: classical.

2.  Offer only post-quantum key exchange and see whether the server accepts it:

```bash
openssl s_client -connect example.com:443 -servername example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -E "Negotiated TLS1.3 group|alert"
```

-   `X25519MLKEM768`: yes.
-   An alert, `Negotiated TLS1.3 group: <NULL>` or no output: probably no. Read the error carefully because a wrong host name or an old TLS version will fail in the same way.

3.  If a proxy or load balancer ends TLS, the hop to your backend is a separate connection with its own settings. Run the same two commands from the proxy host against the backend, for example `-connect backend.internal:8443`. That shows what OpenSSL on that host negotiates, which can differ from what the proxy process offers, so check the proxy’s TLS config or the groups in its logs too. If it sends plain HTTP to the backend, there’s no key exchange to check, because that hop isn’t encrypted.
4.  As you go, note each connection’s two ends, its key exchange, whether it accepts `X25519MLKEM768`, and who owns it.

Check your browsers and your own client libraries as well, as they can negotiate something different from OpenSSL.

## Check your certificate chains

This lists the certificates sent by your server. Clients build their own path from them and can end at a root in their own store, so check the root too:

```bash
openssl s_client -connect example.com:443 -servername example.com -showcerts </dev/null 2>/dev/null | grep -E "s:|a:PKEY"
```

The first certificate listed is your server’s and the ones after it are certificate authorities. `EC, (prime256v1)` means P-256.

The dates depend on where in the chain the P-256 key is:

Root CA Intermediate CA Your server's certificate signs signs Windows 23 Feb Chrome, Edge 15 Mar Usually not sent Chrome, Edge 15 Mar No deadline, but move it off P-256 Root CA Windows 23 Feb Chrome and Edge 15 Mar Usually not sent by the server signs Intermediate CA Chrome and Edge 15 Mar signs Your server's certificate No deadline, but move it off P-256

-   If the root uses P-256, Windows stops trusting it on 23 February, and Chrome and Edge on 15 March.
-   If only an intermediate uses P-256, Chrome and Edge stop trusting it on 15 March. Windows doesn’t change.
-   If only your server’s certificate uses P-256, there’s no deadline, but Chrome and Edge strongly recommend moving it off P-256.
-   If nothing you see uses P-256, ask your CA which root your chain ends at, because the server usually doesn’t send it.

Google says [eight CA operators are affected](https://www.securityweek.com/openai-anthropic-confirm-cryptographic-flaws-as-browsers-move-away-from-p-256/), and more than 99% of their certificates expire before March anyway, so for most sites this is a normal renewal under a different CA key.

Test any new chain in Windows, Chrome and Edge.

## Other places to look

SSH:

```bash
ssh -v -o BatchMode=yes user@host exit 2>&1 | grep "kex: algorithm"
```

-   `mlkem768x25519-sha256` or `sntrup761x25519-sha512`: post-quantum.
-   `curve25519-sha256` or `ecdh-sha2-nistp256`: classical. Check the OpenSSH version on both sides, then the settings with `ssh -G host | grep -i kexalgorithms` on the client and `sshd -T | grep -i kexalgorithms` on the server.

Code and configuration:

```bash
git grep -nIiE "secp256r1|prime256v1|P-?256|ES256|RS256|EdDSA|Ed25519|X25519|RSA"
```

Each match is a library call, key, JWT algorithm or setting to add to your list. Run it on your infrastructure configuration too.

## What to do

Start with key exchange, because anything recorded today can be decrypted later once the key exchange is broken. Connections carrying long-lived secrets should move to `X25519MLKEM768` first. It’s a hybrid of X25519 and ML-KEM, and Chrome, Firefox, OpenSSL 3.5 and Go already support it. It doesn’t cover certificates or SSH host keys, which you’ll have to move separately. [73% of human traffic to Cloudflare](https://blog.cloudflare.com/pq-is-still-safe/) already uses it, but that’s browsers talking to Cloudflare. Traffic between your own services will stay classical until you change it.

Firmware will take longest. A device that checks its updates against a key built into the hardware can only switch algorithms if the vendor lets you add or delegate keys. NSA’s advisory [calls for re-signing firmware](https://cyberscoop.com/nsa-post-quantum-cryptography-advisory/), so find out now which of your devices can be re-signed and which will have to be replaced.

Even if this month’s findings come to nothing, [NIST IR 8547](https://csrc.nist.gov/pubs/ir/8547/final) already deprecates RSA, ECDSA, EdDSA and ECDH after 2030 and disallows them after 2035. You’ll need the same list of connections, keys and devices then.
