---
title: Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Authentication Accepts an Unvalidated Controller-Supplied Diffie-Hellman Public Value
source: https://seclists.org/fulldisclosure/2026/Dec/58
source_host: seclists.org
clip_date: 2026-12-22T16:07:24+08:00
trace_id: 1ba86c6b-0d6e-4288-a2fb-a0c53952f47c
content_hash: 8379f736d7446580dd61aa120d86091a780dc58ec6270fcbfd649d99cfb7d594
status: imaged
tags: []
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: null
ioc:
  cves:
    - CVE-2026-146105
  cwes: []
  hashes:
    - 408a9e14b19f44ef1a763548b07eae4fd4dd3525b1595c9d103bca15310baa29
    - 4164d0b03a77689fb85219870dc073c9a9b96c7aac2fed41e4c3943659026730
  domains: []
  tools: []
  techniques: []
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Authentication Accepts an Unvalidated Controller-Supplied Diffie-Hellman Public Value

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Tue, 22 Dec 2026 05:33:54 +0000  

* * *

````rust
The Linux kernel's -- versions <=7.4.0, <=7.3.10, <=6.18.70, <=6.12.123, <=6.6.166, <=6.1.196 -- host-side 
implementation of the NVM Express (NVMe) in-band Diffie-Hellman Hash-based Message Authentication Code Challenge 
Handshake Authentication Protocol (DH-HMAC-CHAP) authentication protocol accepts the Diffie-Hellman (DH) public value 
supplied by the connected controller or fabrics target without validating either its byte length against the negotiated 
group or its numeric range before passing it directly to the shared-secret computation.

Notably, this finding is not tied to CVE-2026-146105 and, as we demonstrate below, continues despite patches made to 
the Linux kernel tied thereto.

Impact
A malicious or compromised NVMe controller, or an NVMe over Fabrics (NVMe-oF) target, can supply a degenerate 
Diffie-Hellman public value -- as little as a single byte with the numeric value of `0` (zero) or `1` (one) -- during 
the DH-HMAC-CHAP challenge exchange and force the host's computed shared secret to collapse to a fixed, entirely 
predictable value (e.g., `peer_public^private mod p = DH_shared_secret` or `(0^x mod p = 0)` and `(1^x mod p = 1)`, 
respectively) regardless of the host's own randomly generated private key.  On 6.1.196, 6.6.166, and 6.12.123 the 
collapsed 256-byte big-endian shared secret is demonstrated below to consist of 255 zero bytes followed by a trailing 
`0x01` byte (`0000..01`), while on 6.18.70, 7.3.10, and 7.4.0 the underlying function was renamed from 
`nvme_auth_gen_shared_secret()` to `nvme_auth_gen_session_key()` and now hashes the raw Diffie-Hellman secret before 
returning it, so the collapsed value is the fixed thirty-two-byte SHA-256 digest of that same `0x000..01` input 
(`408a9e14..310baa29`) rather than the raw integer, remaining just as deterministic and reproducing bit-for-bit 
identically across every trial on both newer versions.  That shared value feeds directly into the protocol's 
channel-binding step -- the Hash-based Message Authentication Code (HMAC) augmented-challenge computation meant to bind 
the authentication exchange to the ephemeral Diffie-Hellman key agreement -- so a peer or attacker who forces this 
degenerate exchange can independently precompute, with no knowledge whatsoever of the host's private key, the exact 
channel-binding value the host will compute, on every one of the tracked versions.  This strips away the ephemeral 
Diffie-Hellman forward-secrecy and key-agreement guarantees of augmented DH-HMAC-CHAP, collapsing the exchange to a 
static constant and reducing its cryptographic strength to that of plain non-Diffie-Hellman HMAC-CHAP.

It should also be noted that NVM Express Base Specification, Revision 2.3, §8.3.5.5.3 specifically requires a host to 
reject a challenge when a non-null DH group has been selected and the supplied DH public value is any of: `0`, `1`, or 
`p - 1`.  This specification requires the host to respond with an `AUTH_Failure2` message, indicate an incorrect 
payload, and disconnect the NVMe over Fabrics connection.  Moreover, this requirement has been in place for years 
across multiple revisions of said specification and predates the Linux implementation thereof.

Testing demonstrated, though it is not included herein simply because this is big enough and it is easy to replicate, 
stands to reason, that this wounds Transport Layer Security (TLS),  particularly since the generated TLS pre-shared key 
(PSK) derives its ephemeral entropy from the DH-HMAC-CHAP session key (`sess_key`) alongside the challenges and 
configured authentication key -- so collapsing `sess_key` to a known constant strips all Diffie-Hellman forward secrecy 
from the resulting TLS PSK, rendering the TLS session key predictable to any party that holds or compromises the static 
authentication secret.

Examples
Sample Code
The controller-supplied Diffie-Hellman value length (`dhvlen`) is bounded only against the fixed-size scratch buffer, 
never against the byte length the negotiated group requires, and the value's numeric content is never range-checked 
before being used to derive the shared secret.

```c
static int nvme_auth_process_dhchap_challenge(struct nvme_ctrl *ctrl,
                                struct nvme_dhchap_queue_context *chap)
{
                struct nvmf_auth_dhchap_challenge_data *data = chap->buf;
                size_t size = sizeof(*data) + data->hl + le16_to_cpu(data->dhvlen);

                if (size > CHAP_BUF_SIZE) {
                                chap->status = NVME_AUTH_DHCHAP_FAILURE_INCORRECT_PAYLOAD;
                                return -EINVAL;
                }
                /* ... */
                if (dhvlen) {
                                chap->ctrl_key = kmalloc(dhvlen, GFP_KERNEL);
                                /* ... */
                                chap->ctrl_key_len = dhvlen;
                                memcpy(chap->ctrl_key, data->cval + chap->hash_len, dhvlen);
                }
                /* ... */
}

/* later, on 6.1.196/6.6.166/6.12.123: */
ret = nvme_auth_gen_shared_secret(chap->dh_tfm,
                                chap->ctrl_key, chap->ctrl_key_len,
                                chap->sess_key, chap->sess_key_len);
```
Code snippet from `drivers/nvme/host/auth.c`, showing `dhvlen` (and the `dhvlen` bytes of public-value data) accepted 
from the controller with only a total-buffer-size check, then used verbatim as the peer public value for shared-secret 
derivation -- this exact shape is current on 6.1.196, 6.6.166, and 6.12.123

On 6.18.70, 7.3.10, and 7.4.0 the same call site instead reaches the renamed, hash-wrapping function, with an identical 
absence of any range or exact-length check on the peer public value itself.

```c
/* later, on 6.18.70/7.3.10/7.4.0: */
ret = nvme_auth_gen_session_key(chap->dh_tfm,
                                chap->ctrl_key, chap->ctrl_key_len,
                                chap->sess_key, chap->sess_key_len, chap->hash_id);

/* drivers/nvme/common/auth.c */
int nvme_auth_gen_session_key(struct crypto_kpp *dh_tfm,
                                const u8 *public_key, size_t public_key_len,
                                u8 *sess_key, size_t sess_key_len, u8 hash_id)
{
                /* ... */
                sg_init_one(&src, public_key, public_key_len);
                kpp_request_set_input(req, &src, public_key_len);
                /* ... computes the raw DH secret via crypto_kpp_compute_shared_secret(),
                * then hashes it with nvme_auth_hash() -- public_key/public_key_len is
                * still used completely unvalidated. */
}
```
Code snippet from `drivers/nvme/host/auth.c` and `drivers/nvme/common/auth.c` of the 7.3.10 source tree (identical in 
6.18.70 and 7.4.0) -- the function was renamed and gained a `hash_id` parameter so it can hash its own output, but 
`public_key` and `public_key_len` are passed to `crypto_kpp_compute_shared_secret()` exactly as unvalidated as the 
older `nvme_auth_gen_shared_secret()` passed it

Dynamic Testing
Degenerate Shared Secret
A module calling the real, exported common-authentication-library functions (`nvme_auth_gen_privkey()` plus 
`nvme_auth_gen_shared_secret()` on 6.1.196/6.6.166/6.12.123, or `nvme_auth_gen_session_key()` on 6.18.70, 7.3.10, and 
7.4.0, all `EXPORT_SYMBOL_GPL` in `drivers/nvme/common/auth.c`) demonstrated that a one-byte, attacker-chosen public 
value of `0x01` collapses the derived shared value to a fixed, predictable result independent of the host's private 
key, across three independent trials with freshly generated host keys, on every version.

```text
# 6.12.123 (older API, raw DH secret returned directly, showing that we accept 0x00..0001):
NVME_DH_WEAK_KEY trial=0 sess_key_len=256 shared_secret=000000000000..01
NVME_DH_WEAK_KEY trial=1 sess_key_len=256 shared_secret=000000000000..01
NVME_DH_WEAK_KEY trial=2 sess_key_len=256 shared_secret=000000000000..01
NVME_DH_WEAK_KEY_DONE

# 6.18.70, 7.3.10, and 7.4.0 (newer API, DH secret hashed before return -- captured identically on both -- showing the 
result when the peer public is 0x00..0001):
NVME_DH_WEAK_KEY trial=0 sess_key_len=32 shared_secret=408a9e14b19f44ef1a763548b07eae4fd4dd3525b1595c9d103bca15310baa29
NVME_DH_WEAK_KEY trial=1 sess_key_len=32 shared_secret=408a9e14b19f44ef1a763548b07eae4fd4dd3525b1595c9d103bca15310baa29
NVME_DH_WEAK_KEY trial=2 sess_key_len=32 shared_secret=408a9e14b19f44ef1a763548b07eae4fd4dd3525b1595c9d103bca15310baa29
NVME_DH_WEAK_KEY_DONE
```
Sample serial console captures from Quick Emulator (QEMU) boots, showing the real kernel Diffie-Hellman implementation 
producing a fixed, deterministic shared value for a degenerate peer public value of one, on every trial, across all 
tracked versions -- the exact value changed shape between the two API generations (raw big-endian integer versus its 
fixed SHA-256 digest) but the determinism and attacker-predictability the finding depends on did not

Going Further
To establish the practical consequence, not merely the abstract predictability of the shared secret, a second test was 
run that carried the degenerate secret through the real downstream channel-binding computation the host performs 
(`nvme_auth_augmented_challenge()`, also exported from the common library), modelling the host's own computation and an 
attacker who has no access to the host's private key at all -- only to the public challenge bytes and the knowledge 
that they forced the degenerate exchange.

```text
NVME_DH_IMPACT: host_skey==attacker_skey: 1 (both should be the all-0x00..001 degenerate secret)
NVME_DH_IMPACT: host_aug     =4164d0b03a77689fb85219870dc073c9a9b96c7aac2fed41e4c3943659026730
NVME_DH_IMPACT: attacker_aug =4164d0b03a77689fb85219870dc073c9a9b96c7aac2fed41e4c3943659026730
NVME_DH_IMPACT: channel-binding value fully attacker-computable: 1
```
Sample serial console capture showing the host-side and attacker-side thirty-two-byte Hash-based Message Authentication 
Code (HMAC) channel-binding values are bit-for-bit identical, proving the attacker can precompute the exact value the 
host will use to bind the authentication exchange to the Diffie-Hellman step, with zero knowledge of the host's private 
key

Suggested Fix
The host must validate a controller-supplied Diffie-Hellman public value before using it: it must adhere to the NVMe 
specification's structural and semantic requirements -- matching the exact byte length of the negotiated DH group and 
falling strictly within the group's safe numeric range (rejecting values of zero, one, or the group prime minus one, at 
minimum) -- regardless of whether the kernel is operating in Federal Information Processing Standards (FIPS) mode.

More specifically, in `drivers/nvme/host/auth.c`'s `nvme_auth_process_dhchap_challenge()`, after computing `dhvlen`, 
add a check that it equals the exact byte length `crypto_kpp_maxsize(chap->dh_tfm)` returns for the negotiated group, 
rejecting the challenge with `NVME_AUTH_DHCHAP_FAILURE_INCORRECT_PAYLOAD` on mismatch.  Also, add an explicit 
peer-public-key range check (reject `y <= 1` and `y >= p - 1`) unconditionally in `drivers/nvme/common/auth.c`'s 
shared-secret derivation path, rather than relying on the generic software Diffie-Hellman backend's 
`fips_enabled`-gated validation in `crypto/dh.c`, since the Diffie-Hellman implementation does not perform public-key 
validation when FIPS mode is disabled.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````

* * *

### Current thread:

-   [Linux Kernel All Supported Versions -- NVM Express (NVMe) Fibre Channel Host Controller Initialisation Error Path Operates on an Already-Freed Remote Port Reference](https://seclists.org/fulldisclosure/2026/Dec/56) *Daniel Owens via Fulldisclosure (Dec 21)*
    -   [Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Secret Sysfs Attributes Permit a Concurrent-Write Double Free](https://seclists.org/fulldisclosure/2026/Dec/57) *Daniel Owens via Fulldisclosure (Dec 21)*
        -   **Linux Kernel All Supported Versions -- NVM Express (NVMe) DH-HMAC-CHAP Authentication Accepts an Unvalidated Controller-Supplied Diffie-Hellman Public Value** *Daniel Owens via Fulldisclosure (Dec 21)*
