---
title: lwIP Audit Series, Part 2
source: https://xchglabs.com/blog/lwip-nine-more.html
source_host: xchglabs.com
clip_date: 2026-12-29T10:34:41+08:00
trace_id: 84486cb7-0f2d-4a4b-b496-876ff663ca9e
content_hash: 22c894fa5e48f19f08c371a14d81282ab49ad94bb26c4d5ab87df39d8e1b9839
status: synced
tags: []
series: null
feed_source: Xchg Labs·Fuzzing/虚拟化漏洞
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-8161-9299-cd995f68d7ae
ioc:
  cves: []
  cwes:
    - CWE-121
    - CWE-122
    - CWE-125
    - CWE-369
    - CWE-787
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Patch watch scoreboard

| Status | Count | Notes |
| --- | --- | --- |
| Confirmed findings reported | 13  | all reproduced under ASan/UBSan |
| Fixed as of Part 1 | 1   | SMTP AUTH-line overflow ([Part 1](https://xchglabs.com/blog/lwip-smtp-auth-overflow.html)) |
| Fixed since Part 1 | 9   | detailed in this post |
| Total fixed | 10  |     |
| Awaiting an upstream fix | 3   | details withheld until fixes ship |

The upstream project added an AFL++-based CI fuzzing workflow in November 2026. Several of these fixes landed as part of the same hardening wave.

## MQTT client: broker-driven rx_buffer overflow

**Finding #3.** `mqtt_parse_incoming()` in `src/apps/mqtt/mqtt.c` (line 862) writes incoming bytes into `struct mqtt_client::rx_buffer` indexed by `msg_idx`. The inner loop is bounded only by the MQTT remaining-length encoding's continuation bit. A malicious broker sends a single TCP segment beginning with `0x30` followed by an unbounded run of `0x80` bytes; lwIP writes them all into a buffer sized at `MQTT_VAR_HEADER_BUFFER_LEN` (default 128 bytes).

The MQTT specification caps the remaining-length field at four bytes. No enforcement of that cap exists in the lwIP parser.

```c
// src/apps/mqtt/mqtt.c:862 — mqtt_parse_incoming (abridged, 2.2.1)
// Inner loop: each byte with bit 7 set extends the remaining-length.
// msg_idx increments without bound.
client->rx_buffer[client->msg_idx++] = in_byte;  // no bounds check
```

The overflow is heap or BSS depending on the platform's allocation strategy. On FreeRTOS heap_4, the bytes land contiguously into the next allocation's header. On static-pool builds, they overwrite whatever the linker placed after the MQTT client struct.

**Reach:** network, pre-auth, from any MQTT broker the client connects to. CVSS 9.8 Critical.

**Fix:** [`576da61`](https://github.com/lwip-tcpip/lwip/commit/576da61) (November 1, 2026) — "mqtt: fixed heap overflow by unbounded remaining-length."

## PPP VJ compression: pre-validation OOB read

**Finding #5.** `vj_compress_tcp()` in `src/netif/ppp/vj.c` (lines 190–191) computes a TCP header pointer from the IP header-length field (`ilen = IPH_HL(ip)`, range 0–15) and dereferences `TCPH_FLAGS(th)` before validating `np->len >= ilen*4 + sizeof(struct tcp_hdr)` at line 198. A pbuf with `np->tot_len >= 40` but `np->len < ilen*4 + sizeof(tcp_hdr)` causes the dereference to read past the buffer.

```c
// src/netif/ppp/vj.c:190-198 (2.2.1)
th = (struct tcp_hdr *)&((struct vj_u32_t *)ip)[ilen];
if (TCPH_FLAGS(th) & (TCP_SYN | TCP_FIN | TCP_RST | TCP_ACK) != TCP_ACK)
    // ... early return
// line 198: ONLY NOW checks np->len >= ilen * 4 + sizeof(struct tcp_hdr)
if (np->len < ilen * 4 + sizeof(struct tcp_hdr))
    return TYPE_IP;
```

**Reach:** any PPP link that negotiates VJ TCP/IP header compression (dial-up, PPPoE, PPPoL2TP). CVSS 8.1 High.

**Fix:** [`7865437`](https://github.com/lwip-tcpip/lwip/commit/7865437) (October 26, 2026) — "PPP VJ compression: TCP header read before length check." The fix moves the length validation before the pointer dereference.

## PPP MS-CHAP: stack overflow on long secret

**Finding #7.** `ascii2unicode()` and `ChapMS_LANMan()` in `src/netif/ppp/chap_ms.c` (lines 564 and 617) write `secret_len` bytes into stack buffers of 512 bytes (`unicodePassword`) and 256 bytes (`UcasePassword`) respectively, with no upper bound on `secret_len`.

```c
// src/netif/ppp/chap_ms.c:564-569 (2.2.1)
static void ascii2unicode(char secret[], int secret_len,
                          u_char unicodePassword[])
{
    int i;
    for (i = 0; i < secret_len; i++)      // no bound against buffer size
        unicodePassword[i * 2] = (u_char)secret[i];
```

When `secret_len > 256`, the loop overflows the calling function's stack frame. The secret comes from the device's configured PPP credentials.

**Reach:** local/adjacent, through any PPP MS-CHAP/MS-CHAPv2 authentication attempt. CVSS 7.8 High.

**Fix:** [`ae6e9ed`](https://github.com/lwip-tcpip/lwip/commit/ae6e9ed) (November 3, 2026) — "ppp: Add chap_ms length checks from upstream." Adds bounds checks before each copy, clamping to `MAX_NT_PASSWORD`.

## SNMP USM: off-by-one OOB read

**Finding #8.** `usmusertable_get_instance()` in `src/apps/snmp/snmp_snmpv2_usm.c` (line 126) accepts `engineid_len == row_oid_len` (the validator rejects only `engineid_len > row_oid_len`). The subsequent access `row_oid[1 + engineid_len]` then dereferences index `row_oid_len` — one element past the end of the array.

**Reach:** network, from any SNMPv3 GetNext that resolves a USM user-table OID. CVSS 6.5 Medium.

**Fix:** [`053a259`](https://github.com/lwip-tcpip/lwip/commit/053a259) (November 8, 2026) — "snmp: v2 usm: fixed off-by-one OOB read in usmusertable_get_instance." Changes the boundary check from `>` to `>=`.

## SNMP USM: missing bounds in name↔OID conversion

**Finding #9.** `snmp_name_to_oid()` in `src/apps/snmp/snmp_snmpv2_usm.c` (lines 42–58) copies bytes from `name` into `oid[]` in a loop bounded by `len`, with no check that `len` fits the destination. The inverse `snmp_oid_to_name()` copies without NUL-terminating; a downstream `strlen()` walks off the buffer when `len` fills the destination exactly.

**Reach:** network, through SNMP USM user-table operations that construct OIDs from attacker-supplied username strings. CVSS 7.3 High.

**Fix:** [`6a38884`](https://github.com/lwip-tcpip/lwip/commit/6a38884) (November 15, 2026) — "snmp: usm: add bounds check to snmp_name_to_oid / snmp_oid_to_name." Adds destination-size bounds and NUL termination.

## SNMPv3: stack buffer overflow on long EngineID

**Finding #10.** Both `snmpv3_password_to_key_md5()` (line 278) and `snmpv3_password_to_key_sha()` (line 340) in `src/apps/snmp/snmpv3_mbedtls.c` copy `engineLength` bytes from the EngineID buffer into a fixed-size stack buffer (`password_buf`: 64 bytes for MD5, 72 bytes for SHA) with no bound check. `engineLength` is a `u8_t` (range 0–255). The source code at this site contains a pre-existing comment acknowledging the issue.

```c
// src/apps/snmp/snmpv3_mbedtls.c:278 (2.2.1)
// password_buf is 64 bytes; engineLength can be up to 255
MEMCPY(&password_buf[passwordlen], engineID, engineLength);
// ^^^ the lwIP source has a comment here: "FIXME: not safe" 
```

EngineID values arrive over the network during SNMPv3 agent discovery.

**Reach:** network, pre-auth, during SNMPv3 credential bootstrapping. CVSS 9.8 Critical.

**Fix:** [`a5fc032`](https://github.com/lwip-tcpip/lwip/commit/a5fc032) (November 17, 2026) — "snmp: snmpv3_mbedtls: fix stack buffer overflow if engineLength > 32." Clamps `engineLength` before the copy.

## SNMPv3: division by zero on empty password

**Finding #11.** Both key-derivation loops in `snmpv3_mbedtls.c` (lines 264 and 317) compute `password[password_index++ % passwordlen]`. When `passwordlen == 0`, this yields a division by zero — undefined behavior in C, and a CPU trap on most ABIs.

**Reach:** network, from any unauthenticated SNMPv3 client that triggers key derivation for a user with empty credentials. CVSS 7.5 High.

**Fix:** [`cea02ad`](https://github.com/lwip-tcpip/lwip/commit/cea02ad) (November 17, 2026) — "snmp: snmpv3_mbedtls: fix division by zero on empty password." Adds an early return when `passwordlen == 0`.

## SNMP core: OID overflow under LWIP_NOASSERT

**Finding #12.** `snmp_oid_assign()`, `snmp_oid_prefix()`, and `snmp_oid_append()` in `src/apps/snmp/snmp_core.c` (lines 551–615) validate `oid_len` against `SNMP_MAX_OBJ_ID_LEN` using `LWIP_ASSERT`, then `MEMCPY` `oid_len * sizeof(u32_t)` bytes into a fixed 50-element `u32_t id[]` array (200 bytes). `LWIP_NOASSERT` is the production default for embedded builds. When it's defined, the assertion compiles out and `oid_len` (`u8_t`, range 0–255, allowing up to 1020 bytes) is unchecked. Heap buffer overflow.

`LWIP_ASSERT` compiles out in production. The same pattern — bounds checks that only exist under debug builds — recurs across the SNMP subsystem.

**Reach:** network, through SNMP operations that compose OIDs from attacker-influenced lengths. CVSS 8.1 High.

**Fix:** [`78dca75`](https://github.com/lwip-tcpip/lwip/commit/78dca75) (November 17, 2026) — "snmp: fix some oid bounds checks with asserts disabled." Replaces assertion-only bounds checks with unconditional `if` checks that early-return on overflow.

## makefsdata: heap overflow on filename collisions

**Finding #13.** `fix_filename_for_c()` in `src/apps/http/makefsdata/makefsdata.c` (lines 761–782) allocates `malloc(len + 2)` bytes for a sanitized C-identifier filename and writes a 1–3 digit collision counter with `sprintf(&new_name[len], "%d", cnt)`. When `cnt >= 10` (ten or more input filenames sanitize to the same C identifier), `sprintf` writes three or four bytes into a 2-byte tail.

`makefsdata` is the build-time tool that generates lwIP's HTTPD filesystem image from a directory tree. The bug fires on the developer host, not on the lwIP device, but a malicious source tree (a crafted `fs/` directory checked into a repository) yields arbitrary heap corruption in the build process.

**Reach:** local, through a crafted directory tree processed by the build tool. CVSS 5.0 Medium.

**Fix:** [`8e23d65`](https://github.com/lwip-tcpip/lwip/commit/8e23d65) (November 17, 2026) — "makefsdata: prevent heap overflow on long duplicate filenames." Allocates enough space for the counter's maximum decimal representation.

## Patterns across the nine

-   **Deferred validation.** The VJ compression bug dereferences a pointer and then checks whether the buffer is long enough. The MQTT bug writes a byte and then checks whether the index is in range. Both are time-of-check/time-of-use inversions: the access that matters happens before the guard. Three of the nine findings (#3, #5, #8) follow this pattern.
-   **Assert-only bounds.** The SNMP OID functions rely on `LWIP_ASSERT` for their only length validation. That macro compiles to nothing in production builds. Finding #12 is the clearest example, but the pattern appears elsewhere in the SNMP subsystem.
-   **Stack buffers sized for the common case.** The MS-CHAP, SNMPv3 EngineID, and MQTT findings all share the same shape: a fixed-size stack or struct buffer sized for typical input, with no clamp for the attacker-controlled length. The MQTT buffer is 128 bytes, the EngineID buffer is 64, the MS-CHAP buffer is 256. The attacker controls the actual length via a protocol field.
-   **Build tools are attack surface too.** `makefsdata` runs on the developer's host, processes untrusted directory trees, and has a heap overflow. A crafted `fs/` directory in a dependency's repository would fire on `make`.

## What remains

Three of the original thirteen findings are still unpatched in upstream `master`. Details — including affected subsystems and function names — stay withheld until each fix ships. When one lands, it gets its own post.

The upstream project added AFL++ CI fuzzing in November 2026. The wave of fixes that landed in October–November — well beyond our thirteen — shows the fuzzer is already catching bugs. The SNMP subsystem alone received over a dozen hardening commits in three weeks.

## References

| #   | Subsystem | File | Class | CWE | CVSS | Fix commit |
| --- | --- | --- | --- | --- | --- | --- |
| 3   | MQTT | `mqtt.c:862` | Heap overflow | CWE-787 | 9.8 | [`576da61`](https://github.com/lwip-tcpip/lwip/commit/576da61) |
| 5   | PPP VJ | `vj.c:190` | OOB read | CWE-125 | 8.1 | [`7865437`](https://github.com/lwip-tcpip/lwip/commit/7865437) |
| 7   | PPP MS-CHAP | `chap_ms.c:564` | Stack overflow | CWE-121 | 7.8 | [`ae6e9ed`](https://github.com/lwip-tcpip/lwip/commit/ae6e9ed) |
| 8   | SNMP USM | `snmp_snmpv2_usm.c:126` | Off-by-one OOB read | CWE-125 | 6.5 | [`053a259`](https://github.com/lwip-tcpip/lwip/commit/053a259) |
| 9   | SNMP USM | `snmp_snmpv2_usm.c:42` | Missing bounds | CWE-787 | 7.3 | [`6a38884`](https://github.com/lwip-tcpip/lwip/commit/6a38884) |
| 10  | SNMPv3 | `snmpv3_mbedtls.c:278` | Stack overflow | CWE-121 | 9.8 | [`a5fc032`](https://github.com/lwip-tcpip/lwip/commit/a5fc032) |
| 11  | SNMPv3 | `snmpv3_mbedtls.c:264` | Division by zero | CWE-369 | 7.5 | [`cea02ad`](https://github.com/lwip-tcpip/lwip/commit/cea02ad) |
| 12  | SNMP core | `snmp_core.c:551` | Heap overflow | CWE-787 | 8.1 | [`78dca75`](https://github.com/lwip-tcpip/lwip/commit/78dca75) |
| 13  | makefsdata | `makefsdata.c:761` | Heap overflow | CWE-122 | 5.0 | [`8e23d65`](https://github.com/lwip-tcpip/lwip/commit/8e23d65) |

All thirteen findings were reported upstream via Savannah. PoCs and patches were attached to each report.
