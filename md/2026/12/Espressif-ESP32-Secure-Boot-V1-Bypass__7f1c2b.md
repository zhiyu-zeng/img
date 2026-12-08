---
title: "Espressif ESP32: Secure Boot V1 Bypass"
source: https://raelize.com/blog/espressif-esp32-secure-boot-v1-bypass/
source_host: raelize.com
clip_date: 2026-12-09T02:24:19+08:00
trace_id: c1d77890-1c22-4149-a8f9-426d2a253dbd
content_hash: 53900e101573c6b953f0d1d713e0ee13ccb78c8b5cae469e064423b81fad68ac
status: synced
tags: []
series: null
feed_source: Raelize·硬件故障注入
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43075244-d011-81d2-8afb-cf0ea2b45d1d
ioc:
  cves: []
  cwes:
    - CWE-696
  hashes: []
  domains: []
  tools: []
  techniques: []
---

|     |     |
| --- | --- |
| CVE | None |
| Affected | Espressif ESP32 (all revisions) with Secure Boot V1; ESP32 prior to v3.0 is NRND |
| Discovered by | [Raelize](https://raelize.com/) |
| Timeline | Reported to Espressif in November 2026 |
| Severity | High |
| CVSS 3.1 | **6.8** ([`AV:P/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`](https://www.first.org/cvss/calculator/3.1#CVSS:3.1/AV:P/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H)) |
| CWE | [CWE-696](https://cwe.mitre.org/data/definitions/696.html) Incorrect Behavior Order |
| Fixed | The ROM cannot be updated. Espressif recommends Secure Boot V2 (default on ECO3+) and flash encryption (see [Mitigation](#mitigation)). |

## Summary

The ESP32 ROM copies every segment of the 2nd-stage bootloader image to its load address **before** the Secure Boot V1 digest is checked, and validates neither the destination nor the length. An attacker who can write the SPI flash gets an arbitrary write before authentication, which we turn into arbitrary code execution at boot. No knowledge of the Secure Boot key is needed.

All ESP32 revisions (v0, v1 and v3/ECO3) are affected when Secure Boot V1 is used; newer chips (ESP32-S2, -S3, -C series) use Secure Boot V2 and are not vulnerable.

* * *

## Root cause

The function `ets_unpack_flash_code` (`0x40007018`) parses the image header and copies each segment to the load address from that header before the digest is evaluated. Neither the destination nor the length is validated, so the loop is an arbitrary-address, arbitrary-length write with attacker-controlled data.

```c
// ets_unpack_flash_code (0x40007018) — simplified from Ghidra decompilation
seg_count = image_header->segments;       // byte 1, up to 255: NOT validated
for (i = 0; i < seg_count; i++) {
    load_addr = seg_header->load_addr;    // 32-bit, attacker-controlled
    length    = seg_header->length;       // 32-bit, attacker-controlled

    // copies segment data to load_addr — NO bounds check on either field
    memcpy((void *)load_addr, seg_data, length);

    ets_secure_boot_hash(seg_data, length);   // feeds the hash, nothing more
}

if (ets_secure_boot_check_finish() == 1) {    // 0x400075B7: too late
    ets_printf("secure boot check fail");
    return 1;
}
jump(entry_point);
```

We exploited this by loading segments on top of the ROM’s exception handler table (`_xtos_exc_handler_table`) and then triggering a store fault inside the copy loop itself, redirecting execution into our payload before the digest comparison is reached.

* * *

## Proof of concept

A signed bootloader boots normally:

[![A correctly signed ESP32 bootloader passing Secure Boot V1 and booting normally](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1d3d6bc14008faa0.gif)](https://raelize.com/img/esp32/rom/poc-signed-boot.gif)

When the vulnerability is exploited, attacker code runs at boot and `secure boot check fail` never appears:

[![The PoC image running attacker code at boot without triggering the Secure Boot V1 digest check](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/78547eefb5030fe6.gif)](https://raelize.com/img/esp32/rom/poc-bypass.gif)

The exploit achieves code execution during the segment copy loop, before any signature verification takes place.

* * *

## Impact

Complete bypass of Secure Boot V1 on the ESP32: an attacker can run arbitrary code at boot without the Secure Boot key. The code runs in the ROM context before any user code and persists across reboots. All it requires is write access to the SPI flash.

* * *

## Mitigation

The ROM cannot be updated on shipped silicon. Espressif considers ESP32 revisions prior to v3.0 NRND (not recommended for new designs) and recommends Secure Boot V2, which is the default on ECO3 (v3.x) onwards and verifies before copying segments.

On ESP32 v0/v1, enable flash encryption in release mode with the download-mode encryption paths and JTAG disabled; this prevents chosen plaintext reaching flash but does not fix the ROM and does not help when the attacker can write encrypted data.

* * *

## References

-   [ESP32 Secure Boot V1](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/security/secure-boot-v1.html) (ESP-IDF documentation)
-   [ESP32 Technical Reference Manual](https://www.espressif.com/sites/default/files/documentation/esp32_technical_reference_manual_en.pdf)
-   [esp-rom-elfs](https://github.com/espressif/esp-rom-elfs) (ROM ELFs for static analysis)

* * *

Feel free to reach out if you have any questions and/or remarks.

\- Raelize.
