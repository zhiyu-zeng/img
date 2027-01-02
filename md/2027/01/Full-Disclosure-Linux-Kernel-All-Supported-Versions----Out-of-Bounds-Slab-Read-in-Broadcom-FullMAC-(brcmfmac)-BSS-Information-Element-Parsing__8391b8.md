---
title: "Full Disclosure: Linux Kernel All Supported Versions -- Out-of-Bounds Slab Read in Broadcom FullMAC (brcmfmac) BSS Information Element Parsing"
source: https://seclists.org/fulldisclosure/2027/Jan/9
source_host: seclists.org
clip_date: 2027-01-03T00:14:21+08:00
trace_id: d9645fe0-f510-48be-804f-628b59d7d866
content_hash: 85fcd599ccf78c1a01c8644ef93657feeaf12d23316e730b33f8200162f6855d
status: synced
tags: []
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44975244-d011-8152-9bca-e40df45d87f1
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- Out-of-Bounds Slab Read in Broadcom FullMAC (brcmfmac) BSS Information Element Parsing

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Sat, 2 Jan 2027 07:59:01 +0000  

* * *

````rust
The Linux kernel's -- versions <=7.4.0, <=7.3.11, <=6.18.71, <=6.12.123, <=6.6.166, and <=6.1.196 -- Broadcom FullMAC 
(`brcmfmac`) wireless driver (`drivers/net/wireless/broadcom/brcm80211/brcmfmac/`) computes the Information Element 
(IE) pointer and byte length for a firmware-supplied Basic Service Set (BSS) record directly from the record's own 
`ie_offset` and `ie_length` fields at three separate call sites -- covering regular Wi-Fi scans 
(`brcmf_inform_single_bss()`), Peer-to-Peer (P2P) common-channel searches (`brcmf_p2p_scan_finding_common_channel()`), 
and Independent BSS (IBSS) queries (`brcmf_inform_ibss()`) -- without validating either field against the record's 
`length` field, despite `struct brcmf_bss_info_le`'s own header comment explicitly stating that callers must check 
`ie_offset` and `length` before accessing IEs.

Impact
A malicious, compromised, or non-compliant `brcmfmac` firmware image -- or a firmware bug triggered by an over-the-air 
access point or P2P peer -- can supply a `struct brcmf_bss_info_le` record whose `ie_offset` and/or `ie_length` point 
outside the record's backing kernel heap allocation.  On the regular scan path (`brcmf_inform_single_bss()`), this 
requires no authentication, association, or pairing and runs whenever a Wi-Fi scan completes; on the P2P common-channel 
search path (`brcmf_p2p_scan_finding_common_channel()`), it is reachable while a P2P action-frame scan is active 
(`BRCMF_P2P_STATUS_FINDING_COMMON_CHANNEL`); and on the IBSS path (`brcmf_inform_ibss()`), it is reachable whenever an 
active IBSS participant queries its BSS information.

Neither `brcmfmac` nor the generic `cfg80211` core bounds `ie_offset` or `ie_length` against the actual BSS record 
size: `cfg80211_get_p2p_attr()` walks the TLV chain across the full caller-supplied `len`, `cfg80211_get_bss_channel()` 
dereferences `ie` immediately, and `cfg80211_inform_single_bss_data()` allocates `sizeof(*ies) + data->ielen` bytes and 
copies `data->ielen` bytes verbatim into `struct cfg80211_bss_ies`.  Depending on heap layout, an out-of-bounds 
`ie_offset`/`ie_length` either faults across an unmapped page boundary -- causing a kernel oops or panic -- or copies 
adjacent kernel heap memory into the BSS's IE buffer and exposes it to local processes querying scan results via 
`NL80211_CMD_GET_SCAN`.

Examples
`struct brcmf_bss_info_le`'s doc comment explicitly requires checking `ie_offset` and `length` before accessing IEs.  
At Site 1, `brcmf_p2p_scan_finding_common_channel()` computes `ie = ((u8 *)bi) + le16_to_cpu(bi->ie_offset)` and passes 
`le32_to_cpu(bi->ie_length)` to `cfg80211_get_p2p_attr()` without reading `bi->length`.  In 
`brcmf_cfg80211_escan_handler()`, that call executes before the handler validates `bi_length != escan_buflen - 
WL_ESCAN_RESULTS_FIXED_SIZE`.  At Site 2, `brcmf_inform_single_bss()` only checks `le32_to_cpu(bi->length) > 
WL_BSS_INFO_MAX` (`2048`) and passes `notify_ie` and `notify_ielen` unchecked to `cfg80211_inform_bss_data()`.  At Site 
3, `brcmf_inform_ibss()` allocates `WL_BSS_INFO_MAX` bytes, issues `BRCMF_C_GET_BSS_INFO`, casts `bi = (struct 
brcmf_bss_info_le *)(buf + 4)`, and uses `bi->ie_offset` and `bi->ie_length` without a `bi->length` check.  Downstream 
in `cfg80211_get_p2p_attr()`, `cfg80211_get_bss_channel()`, and `cfg80211_inform_single_bss_data()`, `cfg80211` reads 
and copies the full caller-provided IE length unconditionally.  Note that line numbers differ between kernel versions, 
but the code of importance does not, so all line numbers are for 7.4.0.

```c
/* BSS info structure
 * Applications MUST CHECK ie_offset field and length field to access IEs and
 * next bss_info structure in a vector (in struct brcmf_scan_results)
 */
struct brcmf_bss_info_le {
        __le32 version;         /* version field */
        __le32 length;          /* byte length of data in this record,
                                 * starting at version and including IEs
                                 */
        u8 BSSID[ETH_ALEN];
        __le16 beacon_period;   /* units are Kusec */
        __le16 capability;      /* Capability information */
        u8 SSID_len;
        u8 SSID[32];
        struct {
                __le32 count;   /* # rates in this set */
                u8 rates[16]; /* rates in 500kbps units w/hi bit set if basic */
        } rateset;              /* supported rates */
        __le16 chanspec;        /* chanspec for bss */
        __le16 atim_window;     /* units are Kusec */
        u8 dtim_period; /* DTIM period */
        __le16 RSSI;            /* receive signal strength (in dBm) */
        s8 phy_noise;           /* noise (in dBm) */

        u8 n_cap;               /* BSS is 802.11N Capable */
        /* 802.11N BSS Capabilities (based on HT_CAP_*): */
        __le32 nbss_cap;
        u8 ctl_ch;              /* 802.11N BSS control channel number */
        __le32 reserved32[1];   /* Reserved for expansion of BSS properties */
        u8 flags;               /* flags */
        u8 reserved[3]; /* Reserved for expansion of BSS properties */
        u8 basic_mcs[BRCMF_MCSSET_LEN]; /* 802.11N BSS required MCS set */

        __le16 ie_offset;       /* offset at which IEs start, from beginning */
        __le32 ie_length;       /* byte length of Information Elements */
        __le16 SNR;             /* average SNR of during frame reception */
        /* Add new fields here */
        /* variable length Information Elements */
};
```
Code from `drivers/net/wireless/broadcom/brcm80211/brcmfmac/fwil_types.h`, lines 310-348, showing `ie_offset` and 
`ie_length` alongside the maintainer requirement to validate them

```c
bool brcmf_p2p_scan_finding_common_channel(struct brcmf_cfg80211_info *cfg,
                                           struct brcmf_bss_info_le *bi)

{
        struct brcmf_p2p_info *p2p = &cfg->p2p;
        struct afx_hdl *afx_hdl = &p2p->afx_hdl;
        struct brcmu_chan ch;
        u8 *ie;
        s32 err;
        u8 p2p_dev_addr[ETH_ALEN];

        if (!test_bit(BRCMF_P2P_STATUS_FINDING_COMMON_CHANNEL, &p2p->status))
                return false;

        if (bi == NULL) {
                brcmf_dbg(TRACE, "ACTION FRAME SCAN Done\n");
                if (afx_hdl->peer_chan == P2P_INVALID_CHANNEL)
                        complete(&afx_hdl->act_frm_scan);
                return true;
        }

        ie = ((u8 *)bi) + le16_to_cpu(bi->ie_offset);
        memset(p2p_dev_addr, 0, sizeof(p2p_dev_addr));
        err = cfg80211_get_p2p_attr(ie, le32_to_cpu(bi->ie_length),
                                    IEEE80211_P2P_ATTR_DEVICE_INFO,
                                    p2p_dev_addr, sizeof(p2p_dev_addr));
        if (err < 0)
                err = cfg80211_get_p2p_attr(ie, le32_to_cpu(bi->ie_length),
                                            IEEE80211_P2P_ATTR_DEVICE_ID,
                                            p2p_dev_addr, sizeof(p2p_dev_addr));
        if ((err >= 0) &&
            (ether_addr_equal(p2p_dev_addr, afx_hdl->tx_dst_addr))) {
                if (!bi->ctl_ch) {
                        ch.chspec = le16_to_cpu(bi->chanspec);
                        cfg->d11inf.decchspec(&ch);
                        bi->ctl_ch = ch.control_ch_num;
                }
                afx_hdl->peer_chan = bi->ctl_ch;
                brcmf_dbg(TRACE, "ACTION FRAME SCAN : Peer %pM found, channel : %d\n",
                          afx_hdl->tx_dst_addr, afx_hdl->peer_chan);
                complete(&afx_hdl->act_frm_scan);
        }
        return true;
}
```
Snippet from `drivers/net/wireless/broadcom/brcm80211/brcmfmac/p2p.c`, lines 1247-1290, showing unchecked `ie_offset` 
and `ie_length` usage in `brcmf_p2p_scan_finding_common_channel()`

```c
                bss_info_le = &escan_result_le->bss_info_le;

                if (brcmf_p2p_scan_finding_common_channel(cfg, bss_info_le))
                        goto exit;

                if (!cfg->int_escan_map && !cfg->scan_request) {
                        brcmf_dbg(SCAN, "result without cfg80211 request\n");
                        goto exit;
                }

                bi_length = le32_to_cpu(bss_info_le->length);
                if (bi_length != escan_buflen - WL_ESCAN_RESULTS_FIXED_SIZE) {
                        bphy_err(drvr, "Ignoring invalid bss_info length: %d\n",
                                 bi_length);
                        goto exit;
                }
```
Code snippet from `drivers/net/wireless/broadcom/brcm80211/brcmfmac/cfg80211.c`, lines 3723-3734, showing 
`brcmf_p2p_scan_finding_common_channel()` called before `bi_length` is validated

```c
static s32 brcmf_inform_single_bss(struct brcmf_cfg80211_info *cfg,
                                   struct brcmf_bss_info_le *bi)
{
        struct wiphy *wiphy = cfg_to_wiphy(cfg);
        struct brcmf_pub *drvr = cfg->pub;
        /* ... */
        if (le32_to_cpu(bi->length) > WL_BSS_INFO_MAX) {
                bphy_err(drvr, "Bss info is larger than buffer. Discarding\n");
                return -EINVAL;
        }
        /* ... */
        notify_capability = le16_to_cpu(bi->capability);
        notify_interval = le16_to_cpu(bi->beacon_period);
        notify_ie = (u8 *)bi + le16_to_cpu(bi->ie_offset);
        notify_ielen = le32_to_cpu(bi->ie_length);
        /* ... */
        bss = cfg80211_inform_bss_data(wiphy, &bss_data,
                                       CFG80211_BSS_FTYPE_UNKNOWN,
                                       (const u8 *)bi->BSSID,
                                       0, notify_capability,
                                       notify_interval, notify_ie,
                                       notify_ielen, GFP_KERNEL);

        if (!bss)
                return -ENOMEM;

        cfg80211_put_bss(wiphy, bss);

        return 0;
}
```
Snippets from `drivers/net/wireless/broadcom/brcm80211/brcmfmac/cfg80211.c`, lines 3391-3453, showing 
`brcmf_inform_single_bss()` trusting `ie_offset` and `ie_length` without checking `bi->length`

```c
static s32 brcmf_inform_ibss(struct brcmf_cfg80211_info *cfg,
                             struct net_device *ndev, const u8 *bssid)
{
        /* ... */
        buf = kzalloc(WL_BSS_INFO_MAX, GFP_KERNEL);
        if (buf == NULL) {
                err = -ENOMEM;
                goto CleanUp;
        }

        *(__le32 *)buf = cpu_to_le32(WL_BSS_INFO_MAX);

        err = brcmf_fil_cmd_data_get(netdev_priv(ndev), BRCMF_C_GET_BSS_INFO,
                                     buf, WL_BSS_INFO_MAX);
        if (err) {
                bphy_err(drvr, "WLC_GET_BSS_INFO failed: %d\n", err);
                goto CleanUp;
        }

        bi = (struct brcmf_bss_info_le *)(buf + 4);
        /* ... */
        notify_capability = le16_to_cpu(bi->capability);
        notify_interval = le16_to_cpu(bi->beacon_period);
        notify_ie = (u8 *)bi + le16_to_cpu(bi->ie_offset);
        notify_ielen = le32_to_cpu(bi->ie_length);
        notify_signal = (s16)le16_to_cpu(bi->RSSI) * 100;
        /* ... */
        bss = cfg80211_inform_bss(wiphy, notify_channel,
                                  CFG80211_BSS_FTYPE_UNKNOWN, bssid, 0,
                                  notify_capability, notify_interval,
                                  notify_ie, notify_ielen, notify_signal,
                                  GFP_KERNEL);
```
Snippets from `drivers/net/wireless/broadcom/brcm80211/brcmfmac/cfg80211.c`, lines 3489-3570, showing 
`brcmf_inform_ibss()` omitting all length validation

```c
int cfg80211_get_p2p_attr(const u8 *ies, unsigned int len,
                          enum ieee80211_p2p_attr_id attr,
                          u8 *buf, unsigned int bufsize)
{
        /* walks exactly `len` bytes starting at `ies`, with no way to know the
         * real size of the buffer backing `ies` -- it validates only the
         * internal consistency of the TLV chain within the `len` it is told to
         * trust, which is precisely the attacker-controlled ie_length at Site 1 */
        while (len > 0) {
                unsigned int iedatalen;
                /* ... */
```
Code from `net/wireless/util.c`, lines 2050-2060, showing `cfg80211_get_p2p_attr()` walking `len` bytes unconditionally

```c
static struct ieee80211_channel *
cfg80211_get_bss_channel(struct wiphy *wiphy, const u8 *ie, size_t ielen,
                         struct ieee80211_channel *channel)
{
        /* ... */
        channel_number = cfg80211_get_ies_channel_number(ie, ielen,
                                                          channel->band);
}

/* ... */
ies = kzalloc(sizeof(*ies) + data->ielen, gfp);
/* ... */
memcpy(ies->data, data->ie, data->ielen);
```
Snippets from `net/wireless/scan.c`, lines 2218-2226 and 2420-2426, showing `cfg80211_get_bss_channel()` reading `ie` 
and `cfg80211_inform_single_bss_data()` copying `data->ielen` bytes

Dynamic Testing
To reproduce the scan-path out-of-bounds read on 7.4.0, `CONFIG_WLAN_VENDOR_BROADCOM=y`, `CONFIG_BRCMUTIL=m`, and 
`CONFIG_BRCMFMAC=m` were enabled on a Kernel Address Sanitizer (`CONFIG_KASAN=y`) build and booted under Quick Emulator 
(QEMU).  After loading `brcmutil.ko` and `brcmfmac.ko`, a harness kernel module resolved the non-inlined 
`brcmf_inform_single_bss` symbol via `register_kprobe`, constructed a minimal `struct wiphy` (with an 
`NL80211_BAND_2GHZ` channel-1 entry) and `struct brcmf_cfg80211_info`, allocated a 128-byte `struct brcmf_bss_info_le` 
via `kmalloc()`, set `bi->length = 128`, `bi->ctl_ch = 1`, `bi->ie_offset = 640`, and `bi->ie_length = 64` (placing 
`notify_ie` 512 bytes past the end of the 128-byte slab allocation), and invoked `brcmf_inform_single_bss()` directly.

```text
F_BRCMBSS: brcmf_inform_single_bss resolved at ffffffffc0205c10
F_BRCMBSS: real kmalloc(128) struct brcmf_bss_info_le at 00000000fc0b4ef8; bi->length=128
  (<= WL_BSS_INFO_MAX=2048, passes the only check); bi->ie_offset=640 -> ie pointer = bi+640,
  which is 512 bytes past the end of the real 128-byte allocation; bi->ie_length=64
F_BRCMBSS: calling the REAL, unmodified brcmf_inform_single_bss() -- expect a KASAN
  slab-out-of-bounds report ...
==================================================================
BUG: KASAN: slab-out-of-bounds in cfg80211_get_ies_channel_number+0x471/0x510
Read of size 1 at addr ff11000003c34d81 by task insmod/100
...
Call Trace:
 cfg80211_get_ies_channel_number+0x471/0x510
 cfg80211_inform_single_bss_data+0x133f/0x2390
 cfg80211_inform_bss_data+0x217/0x31a0
 ...
 brcmf_inform_single_bss+0x345/0x4e0 [brcmfmac]
...
[later in the same run]
BUG: KASAN: slab-out-of-bounds in cfg80211_inform_bss_data+0x244d/0x31a0
  The buggy address is located 2 bytes to the right of
  allocated 128-byte region [ff11000003c34d00, ff11000003c34d80)
...
F_BRCMBSS_DONE: real brcmf_inform_single_bss() returned 0 (check dmesg above for a KASAN
  slab-out-of-bounds BUG report logged during the call)
```
Serial console capture from QEMU on 7.4.0 (`CONFIG_KASAN=y`, `kasan_multi_shot=1`), showing `brcmf_inform_single_bss()` 
triggering live `BUG: KASAN: slab-out-of-bounds` reads inside of `cfg80211_get_ies_channel_number()` and 
`cfg80211_inform_bss_data()`

Recommendation
Introduce a shared validation helper in `drivers/net/wireless/broadcom/brcm80211/brcmfmac/` -- for example, 
`brcmf_bss_info_valid(const struct brcmf_bss_info_le *bi, u32 max_len)` -- and enforce it before computing `(u8 *)bi + 
le16_to_cpu(bi->ie_offset)` across all three call sites:

1. Verify `le32_to_cpu(bi->length) >= sizeof(*bi)` and `le32_to_cpu(bi->length) <= max_len`, passing `WL_BSS_INFO_MAX` 
in `brcmf_inform_single_bss()` and `WL_BSS_INFO_MAX - 4` in `brcmf_inform_ibss()` to account for the 4-byte 
`BRCMF_C_GET_BSS_INFO` reply prefix.
2. Verify `le16_to_cpu(bi->ie_offset) >= sizeof(*bi)` and use an overflow-checked addition -- 
`check_add_overflow((u32)le16_to_cpu(bi->ie_offset), le32_to_cpu(bi->ie_length), &ie_end)` -- to confirm `ie_end <= 
le32_to_cpu(bi->length)`, rejecting malformed records with `-EINVAL` or returning early in 
`brcmf_p2p_scan_finding_common_channel()`.
3. In `brcmf_cfg80211_escan_handler()` (`cfg80211.c`), move the `bi_length != escan_buflen - 
WL_ESCAN_RESULTS_FIXED_SIZE` check ahead of the call to `brcmf_p2p_scan_finding_common_channel()` so that truncated 
escan records are rejected before P2P IE parsing runs.
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
