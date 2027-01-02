---
title: "oss-sec: Secureboot bypass using shim >=15.7"
source: https://seclists.org/oss-sec/2027/q1/10
source_host: seclists.org
clip_date: 2027-01-02T15:45:54+08:00
trace_id: 3e5e3de1-41ff-45f6-a8a0-3d1d7606ef06
content_hash: 749511d189fc168dff8f98e5c8ade86c4d414fc3fc12edf89718d2c754041d0a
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
notion_page_id: 44975244-d011-8199-b06f-ef2abd6a68eb
ioc: null
---

## oss-sec mailing list archives

## Secureboot bypass using shim >=15.7

* * *

*From*: Radek Pilar <mrkva () mrkva eu>  
*Date*: Sat, 2 Jan 2027 05:22:02 +0100  

* * *

```
Happy new year everyone!
```

shim since version 15.7 can be used to bypass UEFI Secure Boot, assuming attacker has root/Administrator access on system not booted using shim.

```
The issue is quite trivial:
```

0\. Attacker with superuser access sets non-volatile MokListRT EFI variable with their certificate. 1\. efi_main() calls load_unbundled_trust() before calling import_mok_state() 2\. load_unbundled_trust() reads shim_certificate_0.efi from the ESP and verifies it via verify_image() -> check_allowlist(). 3\. check_allowlist() checks the image signature against db, and MokListRT via check_db_cert() / check_db_hash(). But that happens before MokListRT variable gets created/checked in import_mok_state(). 4\. Because of this the signature verification succeeds and the certificate from.db section in shim_certificate_0.efi gets imported. 5\. efi_main deletes planted MokListRT (making it necessary to the set the variable from trusted OS again). 6\. Shim continues the boot and verifies next stage against the certificates/hashes it has (including the certificate loaded from shim_certificate_0.efi). It also might be possible to gain persistence here by writing to MokList, but I haven't verified this. The biggest mitigating factor for this vulnerability is that it needs superuser (root/Administrator) access for OS not booted using shim (because once shim sets MokListRT it cannot get overwritten). This means setups that use their custom Secure Boot keys are mostly not vulnerable (unless they also sign a shim binary) - however setups using standard Microsoft signed keys are.

```
Instructions how to put everything together are on:
https://github.com/Mrkvak/secureboot-bypass/

Regards
Radek Pilar
```

* * *

### Current thread:

-   **Secureboot bypass using shim >=15.7** *Radek Pilar (Jan 01)*
