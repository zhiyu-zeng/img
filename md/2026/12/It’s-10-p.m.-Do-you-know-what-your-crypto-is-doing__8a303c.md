---
title: It’s 10 p.m. Do you know what your crypto is doing?
source: https://blog.trailofbits.com/2026/12/23/its-10-p.m.-do-you-know-what-your-crypto-is-doing/
source_host: blog.trailofbits.com
clip_date: 2026-12-23T21:07:35+08:00
trace_id: 9b203e55-36fc-4c8d-bbff-56aa3105f8a0
content_hash: 9677ad5654928591834ba9191d2a3478eb42725dc255a36ae651fac308feb4c5
status: synced
tags: []
series: null
feed_source: Trail of Bits
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43f75244-d011-819d-899b-ea990bfd59c1
ioc: null
---

Before you can migrate to post-quantum cryptography, you need to know which cryptographic algorithms your code uses. Today we’re releasing [Cryptogrep](https://github.com/trailofbits/cryptogrep), a static analysis tool that finds and inventories cryptographic use across an entire codebase. It lets you identify use of 256-bit elliptic curve cryptography or non-post-quantum cryptography and builds a CycloneDX inventory for your codebase. Cryptogrep supports 26 libraries across nine languages, including Go, Java, Kotlin, JavaScript, TypeScript, Python, Swift, C, and C++.

![“It’s 10 p.m. Do you know what your crypto is doing?”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6916c96de65cd41a.webp)

## Answering the call to accelerate post-quantum migration

On December 2, the NSA released [new guidance](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/) urging US companies to accelerate their transition to post-quantum cryptography. On December 5, OpenAI and Anthropic released a [joint statement](https://www.anthropic.com/news/joint-statement-cryptography) confirming that both labs had independently identified previously unknown weaknesses in cryptographic algorithms used to secure the internet. Together, they urged developers to migrate to post-quantum primitives that do not share these weaknesses. However, migrating to quantum-safe alternatives is a multi-step process and requires an up-to-date inventory of the cryptographic code running in your systems. Reviewing internal codebases for cryptographic use is time-consuming and error-prone, and determining which algorithms are vulnerable to quantum attackers requires domain-specific expertise.

## Why we made Cryptogrep

We built Cryptogrep to expedite this work. Cryptogrep searches an entire codebase for calls to known cryptographic libraries and accesses to cryptographic variables like keys and domain parameters. It records these and outputs the results to stdout as a report. You can also produce the inventory as JSON (which can be passed to downstream tools and agents), SARIF (for use with GitHub code scanning), or a [CycloneDX](https://cyclonedx.org/) cryptographic bill of materials (CBOM), which represents a point-in-time inventory of all cryptography used in the codebase.

Here is an example of running Cryptogrep to find instances of ChaCha20 and XChaCha20 in the Go implementation of the WireGuard VPN. Cryptogrep attempts to classify each cryptographic use by its algorithm (e.g., AES-256, SHA-256, or ChaCha20-Poly1305) and operation (e.g., encrypt, decrypt, sign, or verify), and also displays the corresponding key size when this is known.

![“Cryptogrep finding uses of ChaCha20 and XChaCha20 in the Go implementation of the WireGuard VPN”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5c1de3e08c2e5bd9.webp)

Figure 1: Cryptogrep finding uses of ChaCha20 and XChaCha20 in the Go implementation of the WireGuard VPN

We can also use Cryptogrep to identify uses of non-post-quantum secure algorithms. WireGuard relies on the X25519 key exchange, which is not post-quantum secure. This is correctly flagged by the [`quantum-vulnerable`](https://github.com/trailofbits/cryptogrep/blob/e68287dd6124a3b94d0c6790c564bccd3c1679f4/policies/quantum-vulnerable.json) policy, which ships with Cryptogrep.

![“quantum-vulnerable flags use of a non-post-quantum-secure algorithm”](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1a4adf385370d6d0.webp)

Figure 2: quantum-vulnerable flags use of a non-post-quantum-secure algorithm

Cryptographic uses where the underlying algorithm is unknown are flagged separately to ensure nothing is missed.

## 26 libraries, nine languages, and counting

Since Cryptogrep recognizes calls, types, and constants defined by commonly used cryptographic libraries, it only works with libraries that have already been cataloged. Today, the tool supports 26 libraries across nine different languages, including the following:

-   **Go:** `crypto`, `x/crypto`, and Tink
    
-   **Java and Kotlin:** JDK (`java.security`, `javax.crypto`, `javax.net.ssl`), Bouncy Castle (including Spongy Castle), Android (Keystore, biometrics, TLS), AndroidX Security, and AndroidX Biometric
    
-   **JavaScript and TypeScript:** Node.js (`crypto`, `tls`), Web Crypto (`crypto.subtle`), jsonwebtoken, and jose
    
-   **Python:** the standard library (`hashlib`, `hmac`, `secrets`, `ssl`), cryptography, and `bcrypt`
    
-   **Swift:** CryptoKit (also swift-crypto’s `Crypto`), Security, CommonCrypto, and CryptoExtras
    
-   **C and C++:** OpenSSL, macOS/iOS CommonCrypto, Security, libsodium, Mbed TLS (including PSA Crypto), Windows CNG, and Windows CryptoAPI
    

We’re planning to extend support for additional languages and libraries over the coming weeks and months.

## Build your cryptographic inventory

Please download [Cryptogrep](https://github.com/trailofbits/cryptogrep), run it on your code, and tell us if it’s useful! If there is a library or language you use that is missing from the list of supported targets above, please open an issue on the Cryptogrep repository.
