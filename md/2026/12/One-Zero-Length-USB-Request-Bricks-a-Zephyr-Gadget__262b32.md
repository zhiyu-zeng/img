---
title: One Zero-Length USB Request Bricks a Zephyr Gadget
source: https://garrettstimpson.ca/posts/2026/12/09/zephyr-usb-null-pointer/
source_host: garrettstimpson.ca
clip_date: 2026-12-09T19:46:04+08:00
trace_id: cdbbafeb-6d10-4736-98a9-a455dbef3eea
content_hash: e5bb919a1a7f144d47e37fffbcdf2e9b409c84fb59e5613e7fae6452849255a3
status: synced
tags: []
series: null
feed_source: Garrett Stimpson
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43175244-d011-8149-a505-e32d06737364
ioc:
  cves:
    - CVE-2026-104931
  cwes: []
  hashes:
    - 7f88f321546bea8cd9f80f7b53303df364b91b85
  domains: []
  tools: []
  techniques: []
---

If you build gadgets with Zephyr RTOS, the most dangerous cable in your desk drawer is the USB one. CVE-2026-104931, fixed in Zephyr 4.5.0 and published December 1, is a NULL pointer dereference in Zephyr’s next-generation USB device stack (`device_next`) that lets any USB host crash or destabilize a device with a single control transfer. No authentication, no data stage, no trickery: just one SETUP packet with `wLength = 0` aimed at the right interface. Outside of the CVE databases, nobody is talking about it.

### The bug, precisely

Since the control-transfer rework in `device_next`, the core control dispatcher `usbd_handle_ctrl_xfer()` in `subsys/usb/device_next/usbd_ch9.c` calls a USB class’s host-to-device (`control_to_dev`) handler with a NULL buffer whenever the control request has no data stage, that is, whenever `wLength == 0`.

That is a perfectly legal thing for a host to do. The USB 9 specification allows control transfers with no data stage. A host, or anything pretending to be a host, can send a class- or vendor-specific OUT request with a zero `wLength` to any interface, and the class driver has to cope with `buf == NULL`.

Several in-tree class drivers did not. They checked the wrong condition:

```c
if (setup->wLength && (buf == NULL)) {
        /* handle the no-buffer case */
        ...
}
```

Read it carefully: the guard only fires when `wLength` is *nonzero* AND the buffer is NULL. When the host sends `wLength == 0`, the first clause is false, the whole guard is skipped, and the handler falls through to code that dereferences `buf->data` and `buf->len` on a NULL pointer.

The affected in-tree handlers, each reachable with one request:

-   `bt_hci_ctd()` in `class/bt_hci.c`, the Bluetooth HCI-over-USB transport
-   `usbd_hid_ctd()` / `handle_set_report()` in `class/usbd_hid.c`, the HID SET_REPORT path (for example keyboards with LED output reports, when the application registers a `set_report` callback)
-   `uvc_control_to_dev()` in `class/usbd_uvc.c`, the UVC SET_CUR path, reaching `uvc_set_vs_probe()`, `uvc_set_vs_commit()` and `uvc_set_vc_ctrl()`
-   `lb_control_to_dev()` in `class/loopback.c`, the loopback test class

The USB host controls every field of the SETUP packet: the request type, the recipient interface, the request code, and `wLength`. So the attack is a one-packet, pre-authentication denial of service against any device running an affected Zephyr build with one of these classes enabled.

### What actually happens on the metal

Two very different outcomes, depending on the SoC:

-   On platforms with null-pointer detection (MPU/DWT null-pointer checking, unmapped low memory, or MMU-based targets), the dereference traps and the device faults, crashes, or resets.
-   On Cortex-M parts *without* null-pointer detection, which is the default configuration, address 0 is typically the vector table. The handler reads a bogus pointer and length from the vector table and passes them onward, for example into the application’s HID `set_report` callback. That is undefined behavior. The in-tree copies happen to stay bounded by their destination buffer sizes, so the practical impact there is denial of service rather than memory corruption, but the class is now executing with attacker influenced pointers read from the vector table. If your application callback trusts that buffer, all bets are off.

The CVSS 3.1 vector is `AV:P/AC:L/PR:N/UI:N/S:U/C:N/I:N/A:H` (4.6). The `AV:P` (“adjacent, physical”) scoring is generous to the vendor: it assumes the attacker must plug a cable in. But consider what a USB port is in the real world: a charging kiosk, a rental car, a diagnostic fixture, a test rig in a factory, a “trusted” corporate dock, or a malicious cable. The Thunderclap and BadUSB literature spent a decade teaching us that the port is the attack surface. `AV:P` undersells a bug whose only precondition is that your device is plugged into something the attacker controls.

### The fix

Johann Fischer’s fix (commit `7f88f321546bea8cd9f80f7b53303df364b91b85`, merged for Zephyr 4.5.0) is a textbook inversion of the guard. Instead of checking `wLength && buf == NULL`, every handler now explicitly rejects the zero-length case first:

```c
if (setup->wLength == 0) {
        return -ENOTSUP;
}

if (buf == NULL) {
        /* Data OUT can be received */
        return 0;
}
```

The HID handler got the same treatment with the SET_REPORT verification reordered so `verify_set_report()` can no longer be reached with a NULL buffer. Four files, 26 insertions, 7 deletions. Small patch, correct semantics: the class drivers now treat “no data stage” as a request they cannot honor, rather than a case where the laws of C stop applying.

### Why this matters more than the CVSS suggests

`device_next` is the future of Zephyr’s USB support; the legacy stack is on its way out. Zephyr ships inside fitness trackers, industrial sensors, keyboards and other HID gadgets, debug probes, and a long tail of consumer and medical devices. The affected classes are not exotic: Bluetooth-over-USB dongles, HID keyboards with LED reports, and UVC webcams are core use cases.

The realistic attack scenarios are the ones every threat model forgets:

-   A malicious charging station or rental-car USB port sends one request and bricks the device you just plugged in.
-   A “helpful” diagnostic tool at a repair shop or a factory test fixture crashes every unit it touches after a firmware update.
-   An attacker with brief physical access (a hotel room, a shared office, a point-of-sale terminal) triggers a fault loop or a reset, which can be a stepping stone to worse things if your bootloader or fault handler has its own issues.

Denial of service on an embedded device is rarely just inconvenience. For a medical sensor, an industrial controller, or a security key, “the device resets when the host misbehaves” is a safety property, not a bullet point.

### Remediation

-   If you ship a Zephyr device with `device_next` USB, move to Zephyr 4.5.0 or backport commit `7f88f321546be` (the fix is small and clean enough to cherry-pick into most maintenance branches).
-   Audit your own `control_to_dev` handlers for the same inverted guard. The upstream bug was in four classes; your out-of-tree class drivers were written against the same documentation and conventions, and the same `wLength && buf == NULL` pattern is easy to have copied. Grep for it: `setup->wLength && (buf == NULL)` is the smell.
-   Until patched, the only mitigations are physical: treat every USB port as hostile, which is advice that is easy to print and impossible to follow.
-   For detection: a device that faults or resets on receiving a zero-length class-specific OUT control request is the signature. If you have host-side telemetry for your product, a sudden fault storm correlated with USB connection events is the tell.

### References

-   CVE record: CVE-2026-104931 (published 2026-12-01)
-   Fix commit: `7f88f321546bea8cd9f80f7b53303df364b91b85`, “usb: device_next: fix the possible null pointer dereferences”, Johann Fischer, Nordic Semiconductor
-   Advisory: GHSA-3hxv-w767-m933 (Zephyr security advisories)
-   Affected code: `subsys/usb/device_next/class/{bt_hci,loopback,usbd_hid,usbd_uvc}.c` and `subsys/usb/device_next/usbd_ch9.c`
